extends CanvasLayer
class_name CommanderTablet

## v12.0.0 `Tablet Thủ Trưởng` (`CommanderTablet.tscn` — 7 Unified Tactical Apps):
## - Tab 0 (`TAB_MAP`): Bản Đồ (100% Metric ECDIS + 3-Tab Right Drawer: Lớp (7) | Tuyến | Hoạt Động)
## - Tab 1 (`TAB_NAVY`): Hải Quân (2 Sub-Modes: Biên Đội & Tàu [0 duplicate buttons] | Tập Trận)
## - Tab 2 (`TAB_AIR`): Không Quân (2 Sub-Modes: Phi Đội & Bay [Su-30MK2, Fixed-Wing, Helis & Flycam] | Điều Phối ATC)
## - Tab 3 (`TAB_ISLAND`): Quản Lý Đảo (4 Sub-Modes: Đảo & Hậu Cần [9 KamAZ Routes] | Dầu Khí | Dân Vận & Bão | Quân Lực 88)
## - Tab 4 (`TAB_MISSIONS`): Nhiệm Vụ (3 Sub-Modes: Tuần Tra | Phê Duyệt [Badge + Urgent Pulse] | Sự Kiện & Lịch Họp T2)
## - Tab 5 (`TAB_PROFILE`): Hồ Sơ (Đại tá Quốc Thông, Stats, Inventory, Save/Load, 4 Outfits, Family of 4 + Phương Anh 5-Chip Wardrobe, 7 Wonders + GPS, 24-Photo Album, 42-Line Diary)
## - Tab 6 (`TAB_SETTINGS`): Cài Đặt (Shared `SettingsPanelView("ingame")` w/ Wind, Beaufort, Wave Override & Pacing)

signal tablet_closed
signal tablet_toggle_requested(tab_idx: int)
signal fast_travel_requested(world_pos: Vector3, yaw_rad: float, label: String)
signal save_requested
signal load_requested
signal outfit_modal_requested
signal direct_command_kilo636_requested
signal flycam_requested
signal aircraft_observer_requested(aircraft_id: String)
signal joystick_customizer_requested
signal return_to_main_menu_requested
signal play_cinematic_intro_requested
signal board_ship_bridge_requested(ship_id: String)
signal exercise_camera_toggle_requested()
signal oil_scada_requested()
signal sail_to_gps_requested(world_xz: Vector2, label: String)
signal ship_action_requested(ship_id: String, action_id: String)
signal sar_camera_requested()
signal sar_self_pilot_requested(target_pos: Vector3, label: String)
signal field_camera_requested()
signal week_skip_requested()
signal family_outing_toggled(active: bool)
signal open_journal_requested(entry: Dictionary)

const TAB_MAP: int = 0
const TAB_NAVY: int = 1
const TAB_AIR: int = 2
const TAB_ISLAND: int = 3
const TAB_MISSIONS: int = 4
const TAB_PROFILE: int = 5
const TAB_SETTINGS: int = 6
const TAB_APPROVALS: int = TAB_MISSIONS

const TAB_DEFS: Array[Dictionary] = [
	{"short": "Bản Đồ", "full": "Bản Đồ", "icon": "map", "tint": Color(0.45, 0.92, 1.0)},
	{"short": "Hải Quân", "full": "Hải Quân", "icon": "anchor", "tint": Color(0.42, 0.90, 1.0)},
	{"short": "Không Quân", "full": "Không Quân", "icon": "fighter", "tint": Color(0.38, 0.96, 1.0)},
	{"short": "Đảo & KT", "full": "Quản Lý Đảo", "icon": "hq", "tint": Color(1.0, 0.88, 0.40)},
	{"short": "Nhiệm Vụ", "full": "Nhiệm Vụ", "icon": "clipboard", "tint": Color(1.0, 0.76, 0.34)},
	{"short": "Hồ Sơ", "full": "Hồ Sơ", "icon": "home", "tint": Color(1.0, 0.88, 0.48)},
	{"short": "Cài Đặt", "full": "Cài Đặt", "icon": "settings", "tint": Color(0.84, 0.92, 1.0)},
]

const WAVE_LEVEL_BEAUFORT_NUMS: PackedInt32Array = [1, 3, 5, 7, 9, 11, 12]

const PHUONG_ANH_WARDROBE_CHIPS: Array[Dictionary] = [
	{"id": "auto", "label": "Tự Động"},
	{"id": "pa_ao_dai", "label": "Áo Dài"},
	{"id": "pa_island_midi", "label": "Đầm Biển"},
	{"id": "pa_home_chef", "label": "Đồ Bếp"},
	{"id": "pa_evening_silk", "label": "Lụa Tối"},
]

static func _clean_zero(v: float) -> float:
	if not is_finite(v) or absf(v) < 0.05:
		return 0.0
	return v

static func _format_metric_dist(dist_m: float) -> String:
	var d := maxf(0.0, dist_m if is_finite(dist_m) else 0.0)
	if d < 1000.0:
		return "%d m" % int(roundf(d))
	return "%.2f km" % (d * 0.001)

static func _read_snap_kmh(snap: Dictionary, key_kmh: String) -> float:
	return _clean_zero(float(snap.get(key_kmh, 0.0)))

const APPROVAL_FILTER_DEFS: Array[Dictionary] = [
	{"id": "all", "label": "Tất Cả", "icon": "clipboard", "tint": Color(0.74, 0.94, 1.0)},
	{"id": "urgent", "label": "Khẩn Cấp", "icon": "warning", "tint": Color(1.0, 0.46, 0.36)},
	{"id": "personnel", "label": "Quân Lực", "icon": "promotion", "tint": Color(0.98, 0.84, 0.36)},
	{"id": "logistics", "label": "Hậu Cần", "icon": "truck", "tint": Color(1.0, 0.82, 0.34)},
	{"id": "military", "label": "Quân Sự", "icon": "radar", "tint": Color(0.36, 0.94, 1.0)},
	{"id": "civic", "label": "Dân Vận", "icon": "heart", "tint": Color(0.52, 0.98, 0.74)},
	{"id": "oil_gas", "label": "Dầu Khí", "icon": "fuel", "tint": Color(1.0, 0.62, 0.24)},
]

const PERSONNEL_UNIT_FILTER_DEFS: Array[Dictionary] = [
	{"id": "all", "label": "Tất Cả", "icon": "soldier", "tint": Color(0.78, 0.96, 1.0)},
	{"id": "eligible", "label": "Đủ ĐK Thăng Hàm", "icon": "promotion", "tint": Color(0.54, 1.0, 0.62)},
	{"id": "hq", "label": "Sở Chỉ Huy", "icon": "hq", "tint": Color(1.0, 0.88, 0.38)},
	{"id": "hq179", "label": "Tàu HQ-179", "icon": "ship", "tint": Color(1.0, 0.86, 0.32)},
	{"id": "coast_guard", "label": "Cảnh Sát Biển", "icon": "csb", "tint": Color(0.28, 0.90, 1.0)},
	{"id": "sub_crew", "label": "Tàu Ngầm", "icon": "submarine", "tint": Color(0.32, 0.90, 0.98)},
	{"id": "aviation", "label": "Không Quân", "icon": "plane", "tint": Color(0.64, 0.92, 1.0)},
	{"id": "marine", "label": "Lữ 147 HQĐB", "icon": "shield", "tint": Color(0.48, 0.96, 0.58)},
	{"id": "radar", "label": "Radar", "icon": "radar", "tint": Color(0.38, 0.92, 1.0)},
	{"id": "uav", "label": "UAV", "icon": "uav", "tint": Color(0.34, 0.98, 0.72)},
	{"id": "medical", "label": "Quân Y", "icon": "clinic", "tint": Color(0.56, 1.0, 0.82)},
	{"id": "guard", "label": "Vệ Binh", "icon": "star", "tint": Color(1.0, 0.82, 0.44)},
]

const KAMAZ_ISLAND_ROUTES: Array[Dictionary] = [
	{"id": "haul_port_to_wh", "label": "Cảng Đất Liền -> Kho", "icon": "port", "tint": Color(0.42, 0.94, 1.0)},
	{"id": "haul_dock_to_b147", "label": "Quân Cảng -> HQĐB 147", "icon": "anchor", "tint": Color(0.54, 0.96, 0.68)},
	{"id": "haul_wh_to_clinic", "label": "Kho -> Bệnh Viện", "icon": "clinic", "tint": Color(0.52, 1.0, 0.80)},
	{"id": "haul_wh_to_school", "label": "Kho -> Trường Học", "icon": "school", "tint": Color(0.84, 0.80, 1.0)},
	{"id": "haul_wh_to_cultural", "label": "Kho -> Nhà Văn Hóa", "icon": "book", "tint": Color(0.96, 0.78, 0.98)},
	{"id": "haul_airlift_to_wh", "label": "Sân Đỗ C-295M -> Kho", "icon": "plane", "tint": Color(0.46, 0.92, 1.0)},
]

const KAMAZ_OIL_ROUTES: Array[Dictionary] = [
	{"id": "haul_oil_depot_to_airfield", "label": "Jet-A1 -> Sân Bay 09/27", "icon": "fuel", "tint": Color(1.0, 0.76, 0.30)},
	{"id": "haul_oil_depot_to_port", "label": "Diesel -> Âu Tàu", "icon": "fuel", "tint": Color(1.0, 0.72, 0.28)},
	{"id": "haul_oil_depot_to_b147", "label": "Dầu DO -> Lữ Đoàn 147", "icon": "fuel", "tint": Color(1.0, 0.82, 0.36)},
]

const WAREHOUSE_STOCK_KEYS: PackedStringArray = [
	"rations",
	"water",
	"fuel",
	"med_supplies",
	"building_mat",
	"school_culture",
]

const MAP_TARGET_DEFS: Array[Dictionary] = [
	{"id": "personal", "label": "Cá Nhân", "icon": "gps", "tint": Color(1.0, 0.90, 0.44)},
	{"id": "hq179", "label": "HQ-179", "icon": "ship", "tint": Color(1.0, 0.86, 0.28)},
	{"id": "csb8002", "label": "CSB 8002", "icon": "csb", "tint": Color(0.28, 0.90, 1.0)},
	{"id": "csb8005", "label": "CSB 8005", "icon": "csb", "tint": Color(1.0, 0.56, 0.24)},
	{"id": "kilo636", "label": "Kilo 636", "icon": "submarine", "tint": Color(0.26, 0.98, 0.72)},
	{"id": "fleet", "label": "Biên Đội", "icon": "anchor", "tint": Color(1.0, 0.78, 0.36)},
]

const FLEET_FORMATION_DEFS: Array[Dictionary] = [
	{"id": "LINE_AHEAD", "label": "Hàng Dọc (220m)"},
	{"id": "ECHELON", "label": "Bậc Thang (180m)"},
	{"id": "ESCORT_FLAGSHIP", "label": "Hộ Tống HQ-179"},
	{"id": "SCREEN_PERIMETER", "label": "Cảnh Giới 3 Hướng"},
]

const FLEET_ROE_DEFS: Array[Dictionary] = [
	{"id": "PEACEFUL", "label": "Hòa Bình"},
	{"id": "TRACK_ONLY", "label": "Bám Mục Tiêu"},
	{"id": "WEAPONS_FREE", "label": "Tự Do Khai Hỏa"},
]

const KILO_DEPTH_DEFS: Array[Dictionary] = [
	{"depth": 0.0, "label": "0m Nổi"},
	{"depth": 18.0, "label": "18m Tiềm Vọng"},
	{"depth": 80.0, "label": "80m Lặn Sâu"},
]

const EXERCISE_SCENARIOS: Array[Dictionary] = [
	{
		"id": "OPEN_SEA_SE",
		"title": "Biển Mở Đông Nam",
		"desc": "Hải chiến mặt biển & phòng không ngoài khơi",
		"icon": "swim",
		"sea": 3, "air": 2, "shore": 0, "moving": true,
	},
	{
		"id": "RUGGED_ISLAND_ASSAULT",
		"title": "Công Phá Đảo Đá Lớn",
		"desc": "Pháo kích mục tiêu bờ & yểm trợ hỏa lực đảo",
		"icon": "island",
		"sea": 1, "air": 2, "shore": 4, "moving": false,
	},
	{
		"id": "NORTH_ADIZ_AIR",
		"title": "Phòng Không Bão Hòa Bắc",
		"desc": "Đánh chặn mục tiêu bay tốc độ cao hướng Bắc",
		"icon": "radar",
		"sea": 0, "air": 6, "shore": 0, "moving": true,
	},
	{
		"id": "JOINT_ALL_ARMS",
		"title": "Hiệp Đồng Toàn Quân",
		"desc": "Tác chiến tổng hợp Biển - Không - Bờ toàn lực lượng",
		"icon": "missile",
		"sea": 3, "air": 4, "shore": 3, "moving": true,
	},
]

const EXERCISE_FORCE_DEFS: Array[Dictionary] = [
	{"id": "hq179", "label": "HQ-179", "icon": "ship", "tint": Color(1.0, 0.88, 0.36)},
	{"id": "csb8002", "label": "CSB 8002", "icon": "csb", "tint": Color(0.32, 0.92, 1.0)},
	{"id": "kilo636", "label": "Kilo 636", "icon": "submarine", "tint": Color(0.26, 0.98, 0.72)},
	{"id": "s400", "label": "S-400", "icon": "radar", "tint": Color(0.42, 0.88, 1.0)},
	{"id": "bastion", "label": "Bastion-P", "icon": "missile", "tint": Color(1.0, 0.56, 0.36)},
	{"id": "aewc", "label": "AEW&C 8904", "icon": "plane", "tint": Color(0.40, 0.98, 0.78)},
	{"id": "uav01", "label": "UAV-01", "icon": "uav", "tint": Color(0.48, 0.96, 0.64)},
	{"id": "ka27pl", "label": "Ka-27PL", "icon": "helicopter", "tint": Color(0.54, 0.94, 1.0)},
	{"id": "su30mk2", "label": "Su-30MK2 (2)", "icon": "fighter", "tint": Color(0.42, 0.94, 1.0)},
]

const PATROL_SECTOR_DEFS: Array[Dictionary] = [
	{"id": "north_adiz", "label": "Bắc ADIZ", "center": Vector2(0.0, -900.0), "radius": 2200.0, "tint": Color(0.32, 0.88, 1.0)},
	{"id": "se_dk1", "label": "Đông Nam DK1", "center": Vector2(1150.0, 950.0), "radius": 1400.0, "tint": Color(0.28, 0.94, 0.68)},
	{"id": "oil_rig", "label": "Đại Hùng-TS", "center": Vector2(220.0, 2250.0), "radius": 1200.0, "tint": Color(1.0, 0.74, 0.26)},
	{"id": "outer_islands", "label": "Đảo Ngoài Khơi", "center": Vector2(1800.0, -400.0), "radius": 2400.0, "tint": Color(0.52, 0.88, 1.0)},
	{"id": "archipelago", "label": "Toàn Quần Đảo", "center": Vector2(0.0, -200.0), "radius": 2600.0, "tint": Color(1.0, 0.56, 0.34)},
]

const PATROL_MISSION_BUTTON_DEFS: Array[Dictionary] = [
	{"type": "CAP_ADIZ", "label": "Tuần Tra Phòng Không CAP", "icon": "fighter", "tint": Color(0.34, 0.90, 1.0), "style": "cyan"},
	{"type": "INTERCEPT_QRA", "label": "Đánh Chặn Mục Tiêu QRA", "icon": "warning", "tint": Color(1.0, 0.60, 0.34), "style": "danger"},
	{"type": "SEA_SOVEREIGNTY", "label": "Tuần Tra Biển (Hải Quân)", "icon": "ship", "tint": Color(0.28, 0.94, 0.72), "style": "emerald"},
	{"type": "RIG_SECURITY", "label": "Bảo Vệ Giàn Đại Hùng", "icon": "oil_rig", "tint": Color(1.0, 0.76, 0.30), "style": "gold"},
	{"type": "RECON_ISR", "label": "Trinh Sát Radar / UAV", "icon": "radar", "tint": Color(0.46, 0.96, 0.84), "style": "active"},
	{"type": "JOINT_AIR_SEA", "label": "Hiệp Đồng Không - Hải Quân", "icon": "patrol", "tint": Color(1.0, 0.88, 0.36), "style": "gold"},
]

const SU30_LOADOUT_TEXT: String = "2xKh-31A · 2xR-77 · 2xR-27 · 2xR-73"
const QRA_LOT_FOCUS_XZ := Vector2(60.0, -374.0)

const MAP_POIS: Array[Dictionary] = [
	{"id": "home", "icon": "home", "name": "Nhà Gia Đình Thủ Trưởng Quốc Thông", "pos": Vector3(110.2, 2.62, -125.0), "yaw": -PI * 0.5, "col": Color(1.0, 0.86, 0.34), "tp": true},
	{"id": "office", "icon": "hq", "name": "Phòng Làm Việc Thủ Trưởng", "pos": Vector3(14.0, 2.65, -206.6), "yaw": 0.0, "col": Color(1.0, 0.44, 0.38), "tp": true},
	{"id": "guest_house", "icon": "home", "name": "Nhà Khách Thủ Đô", "pos": Vector3(-46.0, 2.52, -172.0), "door_pos": Vector3(-31.8, 2.65, -172.0), "tp_pos": Vector3(-31.8, 2.65, -172.0), "yaw": -PI * 0.5, "col": Color(1.0, 0.80, 0.36), "tp": true},
	{"id": "plaza", "icon": "flag", "name": "Quảng Trường & Cột Mốc", "pos": Vector3(0.0, 2.65, -126.0), "yaw": 0.0, "col": Color(1.0, 0.32, 0.28), "tp": true},
	{"id": "logistics", "icon": "warehouse", "name": "Kho Hậu Cần & Tiếp Tế Trường Sa", "pos": Vector3(44.0, 2.65, -127.8), "yaw": 0.0, "col": Color(0.96, 0.78, 0.34), "tp": true},
	{"id": "jeep", "icon": "jeep", "name": "Xe Chỉ Huy UAZ-469", "pos": Vector3(108.5, 2.65, -135.2), "yaw": -PI * 0.5, "col": Color(0.76, 0.96, 0.42), "tp": true},
	{"id": "kamaz", "icon": "truck", "name": "Xe Tải KamAZ-65224 6x6", "pos": Vector3(225.65, 2.66, -214.20), "yaw": -PI * 0.5, "col": Color(0.98, 0.76, 0.28), "tp": true},
	{"id": "pier", "icon": "submarine", "name": "Quân Cảng & Kilo 636 HQ-182", "pos": Vector3(144.2, 3.05, 52.0), "yaw": PI * 0.5, "col": Color(0.32, 0.92, 1.0), "tp": true},
	{"id": "csb8002", "icon": "csb", "name": "Tàu CSB 8002", "pos": Vector3(224.0, 2.85, 58.0), "yaw": -PI * 0.5, "col": Color(0.28, 0.90, 1.0), "tp": true},
	{"id": "csb8005", "icon": "csb", "name": "Tàu CSB 8005 · Damen OPV 1800", "pos": Vector3(211.8, 2.85, 58.0), "yaw": PI * 0.5, "col": Color(1.0, 0.56, 0.24), "tp": true},
	{"id": "hq179_pier", "icon": "anchor", "name": "Cầu Cảng Kỳ Hạm HQ-179", "pos": Vector3(416.5, 3.05, 65.0), "yaw": -PI * 0.5, "col": Color(0.42, 0.90, 1.0), "tp": true},
	{"id": "mainland_pier", "icon": "port", "name": "Cảng Đón Tàu Đất Liền", "pos": Vector3(-60.0, 2.85, -40.0), "tp_pos": Vector3(-56.0, 2.95, -36.5), "yaw": PI, "col": Color(0.36, 0.90, 0.98), "tp": true},
	{"id": "cq", "icon": "boat", "name": "Xuồng Tuần Tra CQ-01", "pos": Vector3(106.0, 3.05, -8.0), "yaw": 0.0, "col": Color(0.38, 0.98, 0.66), "tp": true},
	{"id": "heli", "icon": "helicopter", "name": "Sân Đỗ Trực Thăng EC-225", "pos": Vector3(121.0, 2.75, -260.0), "yaw": -0.82, "col": Color(0.98, 0.72, 0.28), "tp": true},
	{"id": "air_terminal", "icon": "plane", "name": "Nhà Ga Hàng Không Trường Sa", "pos": Vector3(76.0, 2.65, -242.0), "yaw": 0.0, "col": Color(0.36, 0.86, 1.0), "tp": true},
	{"id": "su30_qra", "icon": "fighter", "name": "Sân Đỗ Tiêm Kích QRA (Su-30MK2)", "pos": Vector3(60.0, 2.585, -374.0), "tp_pos": Vector3(60.0, 2.55, -356.0), "yaw": 0.0, "col": Color(0.36, 0.94, 1.0), "tp": true},
	{"id": "uav", "icon": "uav", "name": "Tiểu Đoàn UAV", "pos": Vector3(-84.0, 2.65, -261.8), "yaw": 0.0, "col": Color(0.28, 0.96, 0.64), "tp": true},
	{"id": "brigade", "icon": "soldier", "name": "Căn Cứ Lữ Đoàn HQĐB 147", "pos": Vector3(196.0, 2.65, -214.0), "yaw": 0.0, "col": Color(0.45, 0.85, 0.42), "tp": true},
	{"id": "bastion_site", "icon": "missile", "name": "Trận Địa Bastion-P", "pos": Vector3(146.0, 2.65, -138.0), "yaw": 0.0, "col": Color(1.0, 0.42, 0.30), "tp": true},
	{"id": "lighthouse", "icon": "lighthouse", "name": "Hải Đăng Trường Sa (Ban Công 30m)", "pos": Vector3(216.0, 2.65, -130.6), "yaw": PI, "col": Color(1.0, 0.88, 0.34), "tp": true},
	{"id": "s400_site", "icon": "radar", "name": "Trận Địa S-400 Tây Bắc", "pos": Vector3(-198.0, 2.65, -280.0), "yaw": 0.0, "col": Color(0.32, 0.88, 1.0), "tp": true},
	{"id": "s400_site_ne", "icon": "radar", "name": "Trận Địa S-400 Đông Bắc", "pos": Vector3(198.0, 2.65, -278.0), "yaw": 0.0, "col": Color(0.32, 0.88, 1.0), "tp": true},
	{"id": "aewc_bunker", "icon": "radar", "name": "Hầm Chỉ Huy Cảnh Báo Sớm AEW&C", "pos": Vector3(-20.0, 2.65, -361.0), "yaw": 0.0, "col": Color(0.24, 0.94, 0.88), "tp": true},
	{"id": "town", "icon": "school", "name": "Trường Tiểu - Trung Học Trường Sa", "pos": Vector3(-142.0, 2.65, -224.5), "yaw": 0.0, "col": Color(0.86, 0.78, 0.98), "tp": true},
	{"id": "clinic", "icon": "clinic", "name": "Bệnh Viện Quân Dân Y", "pos": Vector3(-134.8, 2.62, -168.0), "yaw": -PI * 0.5, "col": Color(0.46, 0.96, 0.78), "tp": true},
	{"id": "library_hall", "icon": "book", "name": "Nhà Văn Hóa & Thư Viện Trường Sa", "pos": Vector3(-219.0, 2.65, -212.6), "yaw": 0.0, "col": Color(0.92, 0.74, 0.98), "tp": true},
	{"id": "veg_garden", "icon": "leaf", "name": "Vườn Tăng Gia", "pos": Vector3(-187.0, 2.46, -234.0), "tp_pos": Vector3(-187.0, 2.58, -228.5), "yaw": 0.0, "col": Color(0.42, 0.94, 0.46), "tp": true},
	{"id": "volleyball", "icon": "volleyball", "name": "Sân Bóng Chuyền 3v3 Ven Biển", "pos": Vector3(-240.0, 2.62, -203.0), "yaw": 0.0, "col": Color(0.98, 0.78, 0.28), "tp": true},
	{"id": "open_canteen", "icon": "coffee", "name": "Quán Nước Mở Quân Dân", "pos": Vector3(-218.5, 2.62, -198.0), "yaw": 0.0, "col": Color(0.98, 0.86, 0.42), "tp": true},
	{"id": "market", "icon": "market", "name": "Chợ Thị Trấn Trường Sa", "pos": Vector3(-83.0, 2.55, -189.0), "yaw": 0.0, "col": Color(1.0, 0.72, 0.28), "tp": true},
	{"id": "lock", "icon": "fish", "name": "Âu Tàu Ngư Dân & Trạm Hải Sản", "pos": Vector3(-174.0, 2.80, -120.2), "yaw": PI, "col": Color(0.36, 0.84, 0.96), "tp": true},
	{"id": "dk1", "icon": "dk1", "name": "Nhà Giàn DK1/15 (Ngoài khơi)", "pos": Vector3(1561.0, 17.6, 1320.5), "yaw": 0.7, "col": Color(1.0, 0.76, 0.22), "tp": true},
	{"id": "stt", "icon": "island", "name": "Đảo Song Tử Tây (Hải đăng 36m)", "pos": Vector3(-720.0, 4.0, -1598.0), "yaw": 0.0, "col": Color(0.44, 0.94, 0.62), "tp": true},
	{"id": "sinhton", "icon": "island", "name": "Đảo Sinh Tồn", "pos": Vector3(1320.0, 4.0, 382.0), "yaw": 0.0, "col": Color(0.44, 0.94, 0.62), "tp": true},
	{"id": "namyet", "icon": "island", "name": "Đảo Nam Yết", "pos": Vector3(-1350.0, 4.0, -234.0), "yaw": 0.0, "col": Color(0.44, 0.94, 0.62), "tp": true},
	{"id": "da_lon", "icon": "missile", "name": "Đảo Đá Lớn (Tập Trận)", "pos": Vector3(2734.0, 2.35, -2374.0), "yaw": 0.78, "col": Color(1.0, 0.52, 0.28), "tp": true},
	{"id": "da_tay", "icon": "island", "name": "Đảo Đá Tây (San Hô)", "pos": Vector3(-2950.0, 2.15, 1512.0), "yaw": 0.0, "col": Color(0.28, 0.94, 0.84), "tp": true},
	{"id": "an_bang", "icon": "lighthouse", "name": "Đảo An Bang (Hải Đăng Cổ)", "pos": Vector3(3250.0, 2.10, 2096.0), "yaw": PI, "col": Color(1.0, 0.88, 0.36), "tp": true},
	{"id": "reef", "icon": "swim", "name": "Bãi San Hô Cạn & Cá Rạn", "pos": Vector3(-1275.0, 0.0, -1515.0), "yaw": 0.0, "col": Color(0.24, 0.94, 0.86), "tp": false},
	{"id": "abyss", "icon": "anchor", "name": "Rãnh 250m & Xác Tàu Cổ (-182m)", "pos": Vector3(2260.0, -182.0, -2500.0), "yaw": 0.0, "col": Color(0.86, 0.54, 0.98), "tp": false},
	{"id": "oil_hq", "icon": "fuel", "name": "Trụ Sở Dầu Khí Biển Đông", "pos": Vector3(120.0, 2.40, -215.0), "tp_pos": Vector3(118.0, 2.68, -224.4), "yaw": PI, "col": Color(1.0, 0.66, 0.24), "tp": true},
	{"id": "oil_rig", "icon": "dk1", "name": "Giàn Khoan ĐẠI HÙNG-TS", "pos": Vector3(220.0, 24.58, 2620.0), "tp_pos": Vector3(226.5, 24.65, 2606.0), "yaw": 0.45, "col": Color(1.0, 0.56, 0.20), "tp": true},
	{"id": "fso_tanker", "icon": "ship", "name": "Tàu FSO Trường Sa-01", "pos": Vector3(550.0, 0.0, 2710.0), "yaw": 0.28, "col": Color(0.98, 0.72, 0.30), "tp": false},
]


const MAP_PRESET_DEFS: Array[Dictionary] = [
	{"id": "minimal", "label": "Tối Giản"},
	{"id": "maritime", "label": "Hàng Hải"},
	{"id": "tactical", "label": "Tác Chiến"},
]

const MAP_LAYER_DEFS: Array[Dictionary] = [
	{"id": "layer_navy_ships", "label": "Hải quân & Tàu biển", "icon": "ship", "tint": Color(0.45, 0.92, 1.0)},
	{"id": "layer_fishing", "label": "Đội tàu cá ngư dân (6)", "icon": "fish", "tint": Color(0.78, 0.96, 0.44)},
	{"id": "layer_aviation", "label": "Không quân & UAV-01", "icon": "plane", "tint": Color(0.56, 0.96, 0.84)},
	{"id": "layer_c4isr_radar", "label": "Radar C4ISR & Mục tiêu", "icon": "radar", "tint": Color(1.0, 0.48, 0.36)},
	{"id": "layer_island_pois", "label": "Công trình trên đảo", "icon": "island", "tint": Color(0.48, 0.94, 0.62)},
	{"id": "layer_bathymetry_routes", "label": "Độ sâu & Tuyến an toàn", "icon": "depth", "tint": Color(0.28, 0.88, 0.92)},
	{"id": "tool_ruler_ab", "label": "Thước đo A <-> B", "icon": "compass", "tint": Color(1.0, 0.88, 0.36)},
]

const MAP_ACTIVITY_VESSELS: Array[Dictionary] = [
	{"id": "hq179", "name": "HQ-179", "icon": "ship", "tint": Color(1.0, 0.88, 0.36)},
	{"id": "csb8002", "name": "CSB 8002", "icon": "csb", "tint": Color(0.28, 0.90, 1.0)},
	{"id": "csb8005", "name": "CSB 8005", "icon": "csb", "tint": Color(1.0, 0.56, 0.24)},
	{"id": "kilo636", "name": "Kilo 636", "icon": "submarine", "tint": Color(0.26, 0.98, 0.72)},
	{"id": "cq01", "name": "CQ-01", "icon": "boat", "tint": Color(0.42, 0.98, 0.68)},
	{"id": "hq571", "name": "HQ-571", "icon": "ship", "tint": Color(1.0, 0.68, 0.34)},
	{"id": "express", "name": "Trường Sa Express", "icon": "ship", "tint": Color(0.56, 0.94, 1.0)},
	{"id": "psv09", "name": "PSV-09", "icon": "fuel", "tint": Color(1.0, 0.66, 0.24)},
]

const MAP_ACTIVITY_AIRCRAFT: Array[Dictionary] = [
	{"id": "su30_pair", "unit_id": "su30_1", "name": "Su-30 8581/8582", "icon": "fighter", "tint": Color(0.34, 0.96, 1.0)},
	{"id": "c295m", "unit_id": "c295m", "name": "C-295M 8901", "icon": "plane", "tint": Color(0.52, 0.94, 1.0)},
	{"id": "c295_aewc", "unit_id": "c295_aewc", "name": "AEW&C 8904", "icon": "radar", "tint": Color(0.38, 0.98, 0.76)},
	{"id": "casa212", "unit_id": "casa212", "name": "CASA-212 8981", "icon": "plane", "tint": Color(0.68, 0.92, 1.0)},
]


class ArchipelagoMapCanvas extends Control:
	signal poi_selected(poi: Dictionary)
	signal entity_selected(entity: Dictionary)
	signal fleet_map_tapped(mode: String, world_xz: Vector2)
	signal ruler_updated(has_a: bool, has_b: bool, a_xz: Vector2, b_xz: Vector2)
	signal follow_broken()

	const PAN_X_MIN: float = -4200.0
	const PAN_X_MAX: float = 4200.0
	const PAN_Z_MIN: float = -3400.0
	const PAN_Z_MAX: float = 3400.0
	const ZOOM_MIN: float = 0.018
	const ZOOM_MAX: float = 2.40

	const ARCH_FIT_MIN_X: float = -3450.0
	const ARCH_FIT_MAX_X: float = 3650.0
	const ARCH_FIT_MIN_Z: float = -2850.0
	const ARCH_FIT_MAX_Z: float = 3050.0

	const COAST_VERTS: int = 48
	const ELLIPSE_VERTS: int = 20

	const ROUTE_COLOR_HQ179 := Color(1.0, 0.86, 0.28)
	const ROUTE_COLOR_CSB8002 := Color(0.28, 0.90, 1.0)
	const ROUTE_COLOR_CSB8005 := Color(1.0, 0.56, 0.24)
	const ROUTE_COLOR_KILO636 := Color(0.26, 0.98, 0.72)

	const MAJOR_REGIONAL_POI_LABELS: Dictionary = {
		"air_terminal": "Sân Bay",
		"su30_qra": "QRA Su-30",
		"plaza": "Quảng Trường",
		"pier": "Quân Cảng",
		"mainland_pier": "Cảng Đất Liền",
		"lock": "Âu Tàu",
		"lighthouse": "Hải Đăng",
	}

	const OFFSHORE_POI_IDS: Dictionary = {
		"dk1": true,
		"stt": true,
		"sinhton": true,
		"namyet": true,
		"da_lon": true,
		"da_tay": true,
		"an_bang": true,
		"reef": true,
		"abyss": true,
		"oil_rig": true,
		"fso_tanker": true,
	}

	const SCALE_BAR_STEPS: PackedFloat32Array = [50.0, 100.0, 250.0, 500.0, 1000.0, 2000.0]
	const FLEET_BASE_DRAW_IDS: PackedStringArray = ["hq179", "csb8002", "csb8005", "kilo636", "cq01", "hq571", "express", "psv09", "hq375"]
	const AIR_DRAW_IDS: PackedStringArray = ["su30_1", "su30_2", "c295m", "c295_aewc", "casa212", "ec225", "dk1_heli", "ka27pl", "sar01", "uav01"]

	const NAVAL_PIER_RECTS: Array[Rect2] = [
		Rect2(6.0, -108.0, 16.0, 98.0),    # South Causeway [6..22, -108..-10]
		Rect2(10.0, -10.0, 116.0, 16.0),   # Main Pier 1 [10..126, -10..6]
		Rect2(126.0, -10.0, 124.0, 16.0),  # Link Pier [126..250, -10..6]
		Rect2(142.0, 6.0, 16.0, 94.0),     # Finger 2 [142..158, 6..100]
		Rect2(210.0, 6.0, 16.0, 102.0),    # Finger 3 [210..226, 6..108]
		Rect2(250.0, -14.0, 104.0, 28.0),  # Zone B [250..354, -14..14]
		Rect2(346.0, 14.0, 16.0, 104.0),   # SE Breakwater [346..362, 14..118]
		Rect2(322.0, 110.0, 40.0, 14.0),   # SE Breakwater Tip [322..362, 110..124]
		Rect2(354.0, -10.0, 48.0, 14.0),   # HQ-179 Trestle [354..402, -10..4]
	]
	const NAVAL_DRYDOCK_RECT := Rect2(292.0, 20.0, 22.0, 76.0)      # Floating Drydock 01 [292..314, 20..96]
	const NAVAL_HQ179_PIER_RECT := Rect2(402.0, -10.0, 18.0, 160.0) # HQ-179 Outer Pier [402..420, -10..150]

	const MAINLAND_PIER_RECTS: Array[Rect2] = [
		Rect2(-31.0, -108.0, 14.0, 60.0),  # West Causeway [-31..-17, -108..-48]
		Rect2(-110.0, -48.0, 93.1, 16.0),  # Mainland Pier [-110..-16.9, -48..-32]
		Rect2(-74.0, -56.0, 36.0, 8.0),    # Terminal Apron [-74..-38, -56..-48]
	]
	const MAINLAND_PONTOON_RECT := Rect2(-16.9, -36.5, 7.4, 11.5) # Express Pontoon [-16.9..-9.5, -36.5..-25.0]

	const FISHING_BASIN_RECT := Rect2(-285.0, -118.0, 137.0, 76.0) # Exact 3D dredged basin [-285..-148, -118..-42]
	const FISHING_WALL_RECTS: Array[Rect2] = [
		Rect2(-245.0, -138.0, 97.0, 20.0),  # North Quay [-245..-148, -138..-118]
		Rect2(-279.0, -139.0, 34.0, 12.0),  # NW Horiz [-279..-245, -139..-127]
		Rect2(-291.0, -139.0, 12.0, 48.0),  # NW Vert [-291..-279, -139..-91] (gate open -91..-65)
		Rect2(-291.0, -65.0, 12.0, 17.0),   # SW Vert [-291..-279, -65..-48]
		Rect2(-291.0, -48.0, 149.0, 12.0),  # South Arm [-291..-142, -48..-36]
		Rect2(-154.0, -118.0, 12.0, 70.0),  # East Arm [-154..-142, -118..-48]
		Rect2(-214.0, -118.0, 8.0, 44.0),   # Central Finger [-214..-206, -118..-74]
	]

	const RUNWAY_RECT := Rect2(-170.0, -338.0, 340.0, 24.0)     # Runway 09/27 X[-170..170], Z[-338..-314]
	const QRA_APRON_RECT := Rect2(28.0, -390.5, 62.0, 30.0)     # QRA Lot P-I Apron X[28..90], Z[-390.5..-360.5]
	const QRA_TAXIWAY_RECT := Rect2(52.0, -360.5, 16.0, 22.5)   # North QRA Taxiway X[52..68], Z[-360.5..-338.0]
	const PLAZA_RECT := Rect2(-57.0, -232.0, 114.0, 124.0)      # Central Square X[-57..57], Z[-232..-108]
	const GARDEN_RECT := Rect2(-202.0, -244.0, 30.0, 20.0)      # Plot P-B Vegetable Garden X[-202..-172], Z[-244..-224]
	const OIL_HQ_RECT := Rect2(107.5, -225.2, 25.3, 18.6)       # Oil & Gas HQ X[107.5..132.8], Z[-225.2..-206.6]

	const SAT_ISLANDS_SPEC: Array[Dictionary] = [
		{"id": "stt", "name": "Đảo Song Tử Tây", "center": Vector2(-720.0, -1650.0), "rx": 92.0, "rz": 62.0, "shelf_x": 136.0, "shelf_z": 94.0, "fill": Color(0.20, 0.56, 0.32, 0.90), "out": Color(0.84, 0.80, 0.58, 0.88), "min_rx": 6.5, "lighthouse": true, "peak": false, "lagoon": false},
		{"id": "sinhton", "name": "Đảo Sinh Tồn", "center": Vector2(1320.0, 340.0), "rx": 78.0, "rz": 50.0, "shelf_x": 116.0, "shelf_z": 78.0, "fill": Color(0.20, 0.56, 0.32, 0.90), "out": Color(0.84, 0.80, 0.58, 0.88), "min_rx": 6.0, "lighthouse": false, "peak": false, "lagoon": false},
		{"id": "namyet", "name": "Đảo Nam Yết", "center": Vector2(-1350.0, -280.0), "rx": 86.0, "rz": 56.0, "shelf_x": 126.0, "shelf_z": 86.0, "fill": Color(0.20, 0.56, 0.32, 0.90), "out": Color(0.84, 0.80, 0.58, 0.88), "min_rx": 6.2, "lighthouse": false, "peak": false, "lagoon": false},
		{"id": "da_lon", "name": "Đảo Đá Lớn", "center": Vector2(2850.0, -2450.0), "rx": 185.0, "rz": 135.0, "shelf_x": 238.0, "shelf_z": 176.0, "fill": Color(0.38, 0.42, 0.28, 0.92), "out": Color(1.0, 0.58, 0.28, 0.94), "min_rx": 9.0, "lighthouse": false, "peak": true, "lagoon": false},
		{"id": "da_tay", "name": "Đảo Đá Tây", "center": Vector2(-2950.0, 1450.0), "rx": 115.0, "rz": 82.0, "shelf_x": 195.0, "shelf_z": 144.0, "fill": Color(0.72, 0.78, 0.64, 0.90), "out": Color(0.32, 0.96, 0.86, 0.92), "min_rx": 7.0, "lighthouse": false, "peak": false, "lagoon": true},
		{"id": "an_bang", "name": "Đảo An Bang", "center": Vector2(3250.0, 2150.0), "rx": 98.0, "rz": 72.0, "shelf_x": 144.0, "shelf_z": 106.0, "fill": Color(0.34, 0.44, 0.32, 0.92), "out": Color(1.0, 0.88, 0.38, 0.94), "min_rx": 7.0, "lighthouse": true, "peak": false, "lagoon": false},
	]

	# 7 Independent ECDIS Layer / Tool Flags
	var layer_navy_ships: bool = true
	var layer_fishing: bool = true
	var layer_aviation: bool = false
	var layer_c4isr_radar: bool = false
	var layer_island_pois: bool = true
	var layer_bathymetry_routes: bool = true
	var tool_ruler_ab: bool = false
	var active_preset: String = "maritime"

	var pan_world: Vector2 = Vector2(20.0, -175.0)
	var zoom_px_per_m: float = 0.56
	var player_pos: Vector3 = Vector3(118.0, 2.95, -118.5)
	var player_yaw: float = 0.0
	var has_live_player: bool = false
	var active_vessel_info: Dictionary = {}
	var selected_poi: Dictionary = {}
	var selected_entity: Dictionary = {}
	var tap_mode: String = "personal" # "personal" | "hq179" | "csb8002" | "kilo636" | "fleet"
	var follow_unit_id: String = ""
	var preview_route_world: PackedVector2Array = PackedVector2Array()
	var bottom_hud_lift_px: float = 0.0
	var safe_inset_top: float = 48.0
	var safe_inset_right: float = 12.0
	var safe_inset_bottom: float = 28.0

	# Marine Ruler A <-> B state
	var ruler_has_a: bool = false
	var ruler_has_b: bool = false
	var ruler_a_world: Vector2 = Vector2.ZERO
	var ruler_b_world: Vector2 = Vector2.ZERO

	# Floating overlay exclusions so touches on overlays are NEVER swallowed
	var overlay_controls: Array[Control] = []

	var _touches: Dictionary = {} # touch_index -> Vector2
	var _pinch_active: bool = false
	var _prev_pinch_dist: float = 0.0
	var _prev_pinch_mid: Vector2 = Vector2.ZERO
	var _mouse_dragging: bool = false
	var _drag_moved_px: float = 0.0

	# Cached world/node/icon refs (zero per-frame lookup!)
	var _fishing_town_ref: Node = null
	var _fleet_cmd_ref: Node = null
	var _exercise_dir_ref: Node = null
	var _c4isr_net_ref: Node = null
	var _oil_mgr_ref: Node = null
	var _jeep_ref: Node3D = null
	var _kamaz_ref: Node3D = null
	var _psv_ref: Node = null
	var _patrol_mgr_ref: Node = null
	var _su30_sq_ref: Node = null
	var _sar_mgr_ref: Node = null
	var _ambulance_ref: Node = null
	var _icon_cache: Dictionary = {} # icon_id -> Texture2D

	# Pre-computed static world geometry + cached screen projections
	var _static_world_built: bool = false
	var _screen_cache_dirty: bool = true
	var _cached_pan: Vector2 = Vector2(99999.0, 99999.0)
	var _cached_zoom: float = -1.0
	var _cached_size: Vector2 = Vector2(-1.0, -1.0)
	var _unit_cos: PackedFloat32Array = PackedFloat32Array()
	var _unit_sin: PackedFloat32Array = PackedFloat32Array()
	var _ts_coast_world: PackedVector2Array = PackedVector2Array()
	var _ts_shelf_world: PackedVector2Array = PackedVector2Array()
	var _ts_outer_shelf_world: PackedVector2Array = PackedVector2Array()
	var _ts_coast_sc: PackedVector2Array = PackedVector2Array()
	var _ts_coast_ring_sc: PackedVector2Array = PackedVector2Array()
	var _ts_shelf_sc: PackedVector2Array = PackedVector2Array()
	var _ts_outer_shelf_sc: PackedVector2Array = PackedVector2Array()
	var _mainland_coast_world: PackedVector2Array = PackedVector2Array()
	var _mainland_coast_sc: PackedVector2Array = PackedVector2Array()
	var _mainland_ring_sc: PackedVector2Array = PackedVector2Array()
	var _mainland_lane_world: PackedVector2Array = PackedVector2Array()
	var _dai_hung_shelf_world: PackedVector2Array = PackedVector2Array()
	var _dai_hung_shelf_sc: PackedVector2Array = PackedVector2Array()

	# Pre-allocated reusable drawing scratch buffers (0 per-frame churn)
	var _ellipse_fill: PackedVector2Array = PackedVector2Array()
	var _ellipse_ring: PackedVector2Array = PackedVector2Array()
	var _tri_pts: PackedVector2Array = PackedVector2Array()
	var _tri_ring: PackedVector2Array = PackedVector2Array()
	var _diamond_pts: PackedVector2Array = PackedVector2Array()
	var _diamond_ring: PackedVector2Array = PackedVector2Array()
	var _arrow_pts: PackedVector2Array = PackedVector2Array()
	var _arrow_ring: PackedVector2Array = PackedVector2Array()
	var _aircraft_pts: PackedVector2Array = PackedVector2Array()
	var _fighter_pts: PackedVector2Array = PackedVector2Array()
	var _fighter_ring: PackedVector2Array = PackedVector2Array()
	var _grid_pts: PackedVector2Array = PackedVector2Array()
	var _dash_pts: PackedVector2Array = PackedVector2Array()
	var _placed_label_rects: Array[Rect2] = []
	var _unit_prev_pos: Dictionary = {} # unit_id -> Vector2
	var _unit_est_hdg: Dictionary = {}  # unit_id -> float (deg)
	var _unit_rec_scratch: Dictionary = {}

	func _init() -> void:
		_unit_cos.resize(ELLIPSE_VERTS)
		_unit_sin.resize(ELLIPSE_VERTS)
		for k in range(ELLIPSE_VERTS):
			var a := (float(k) / float(ELLIPSE_VERTS)) * TAU
			_unit_cos[k] = cos(a)
			_unit_sin[k] = sin(a)
		_ellipse_fill.resize(ELLIPSE_VERTS)
		_ellipse_ring.resize(ELLIPSE_VERTS + 1)
		_ts_coast_world.resize(COAST_VERTS)
		_ts_shelf_world.resize(COAST_VERTS)
		_ts_outer_shelf_world.resize(COAST_VERTS)
		_ts_coast_sc.resize(COAST_VERTS)
		_ts_coast_ring_sc.resize(COAST_VERTS + 1)
		_ts_shelf_sc.resize(COAST_VERTS)
		_ts_outer_shelf_sc.resize(COAST_VERTS)
		_tri_pts.resize(3)
		_tri_ring.resize(4)
		_diamond_pts.resize(4)
		_diamond_ring.resize(5)
		_arrow_pts.resize(4)
		_arrow_ring.resize(5)
		_aircraft_pts.resize(6)
		_fighter_pts.resize(10)
		_fighter_ring.resize(11)
		_mainland_coast_world = PackedVector2Array([
			Vector2(-3850.0, -3050.0),
			Vector2(-2550.0, -3050.0),
			Vector2(-2690.0, -2560.0),
			Vector2(-2870.0, -2100.0),
			Vector2(-3040.0, -1690.0),
			Vector2(-3210.0, -1320.0),
			Vector2(-3450.0, -940.0),
			Vector2(-3720.0, -650.0),
			Vector2(-3850.0, -650.0),
		])
		_mainland_coast_sc.resize(_mainland_coast_world.size())
		_mainland_ring_sc.resize(_mainland_coast_world.size() + 1)
		_mainland_lane_world = PackedVector2Array([
			Vector2(-3050.0, -1650.0),
			Vector2(-1750.0, -850.0),
			Vector2(-620.0, -180.0),
			Vector2(-66.0, -32.0),
		])
		_dai_hung_shelf_world.resize(ELLIPSE_VERTS)
		_dai_hung_shelf_sc.resize(ELLIPSE_VERTS)
		var dh_c := Vector2(385.0, 2665.0)
		var dh_ang := atan2(2710.0 - 2620.0, 550.0 - 220.0)
		var ca := cos(dh_ang)
		var sa := sin(dh_ang)
		for k in range(ELLIPSE_VERTS):
			var lx := _unit_cos[k] * 365.0
			var lz := _unit_sin[k] * 210.0
			_dai_hung_shelf_world[k] = Vector2(dh_c.x + lx * ca - lz * sa, dh_c.y + lx * sa + lz * ca)

	func _ready() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		_ensure_static_world_cache()
		_cache_common_icons()
		_oil_mgr_ref = get_node_or_null("/root/OilGasManager")

	func _exit_tree() -> void:
		_fishing_town_ref = null
		_fleet_cmd_ref = null
		_exercise_dir_ref = null
		_c4isr_net_ref = null
		_oil_mgr_ref = null
		_jeep_ref = null
		_kamaz_ref = null
		_psv_ref = null
		_patrol_mgr_ref = null
		_su30_sq_ref = null
		_sar_mgr_ref = null
		_ambulance_ref = null
		overlay_controls.clear()
		_icon_cache.clear()
		_placed_label_rects.clear()
		_unit_prev_pos.clear()
		_unit_est_hdg.clear()
		_unit_rec_scratch.clear()
		_touches.clear()
		_ellipse_fill.clear()
		_ellipse_ring.clear()
		_ts_coast_world.clear()
		_ts_shelf_world.clear()
		_ts_outer_shelf_world.clear()
		_ts_coast_sc.clear()
		_ts_coast_ring_sc.clear()
		_ts_shelf_sc.clear()
		_ts_outer_shelf_sc.clear()
		_mainland_coast_world.clear()
		_mainland_coast_sc.clear()
		_mainland_ring_sc.clear()
		_mainland_lane_world.clear()
		_dai_hung_shelf_world.clear()
		_dai_hung_shelf_sc.clear()
		_tri_pts.clear()
		_tri_ring.clear()
		_diamond_pts.clear()
		_diamond_ring.clear()
		_arrow_pts.clear()
		_arrow_ring.clear()
		_aircraft_pts.clear()
		_fighter_pts.clear()
		_fighter_ring.clear()
		_grid_pts.clear()
		_dash_pts.clear()
		preview_route_world.clear()

	func _ensure_static_world_cache() -> void:
		if _static_world_built:
			return
		if OceanPhysics == null:
			return
		for i in range(COAST_VERTS):
			var ang := (float(i) / float(COAST_VERTS)) * TAU
			var sr := OceanPhysics.truong_sa_shore_radius(ang)
			var ca := cos(ang)
			var sa := sin(ang)
			_ts_coast_world[i] = Vector2(OceanPhysics.ISLAND_CENTER.x + ca * sr, OceanPhysics.ISLAND_CENTER.y + sa * sr)
			_ts_shelf_world[i] = Vector2(OceanPhysics.ISLAND_CENTER.x + ca * sr * 1.12, OceanPhysics.ISLAND_CENTER.y + sa * sr * 1.12)
			_ts_outer_shelf_world[i] = Vector2(OceanPhysics.ISLAND_CENTER.x + ca * sr * 1.45, OceanPhysics.ISLAND_CENTER.y + sa * sr * 1.45)
		_static_world_built = true
		_screen_cache_dirty = true

	func _cache_common_icons() -> void:
		if UIIcons == null:
			return
		var keys := ["ship", "csb", "submarine", "boat", "plane", "fighter", "patrol", "helicopter", "uav", "radar", "lighthouse", "dk1", "island", "port", "anchor", "fuel", "fish", "gps", "home", "hq", "flag", "warehouse", "jeep", "truck", "soldier", "missile", "school", "clinic", "book", "leaf", "volleyball", "coffee", "market", "swim"]
		for k in keys:
			if not _icon_cache.has(k):
				_icon_cache[k] = UIIcons.get_white_icon(k)

	func _get_cached_icon(icon_id: String) -> Texture2D:
		if icon_id.is_empty():
			return null
		if _icon_cache.has(icon_id):
			return _icon_cache[icon_id] as Texture2D
		if UIIcons != null:
			var tex := UIIcons.get_white_icon(icon_id)
			_icon_cache[icon_id] = tex
			return tex
		return null

	func _mark_screen_cache_dirty() -> void:
		_screen_cache_dirty = true

	func _sync_screen_cache_if_needed() -> void:
		_ensure_static_world_cache()
		if not _screen_cache_dirty and _cached_pan == pan_world and absf(_cached_zoom - zoom_px_per_m) < 0.00001 and _cached_size == size:
			return
		_cached_pan = pan_world
		_cached_zoom = zoom_px_per_m
		_cached_size = size
		_screen_cache_dirty = false
		if _static_world_built and _ts_coast_world.size() == COAST_VERTS:
			for i in range(COAST_VERTS):
				var p_c := _world_to_screen(_ts_coast_world[i].x, _ts_coast_world[i].y)
				_ts_coast_sc[i] = p_c
				_ts_coast_ring_sc[i] = p_c
				_ts_shelf_sc[i] = _world_to_screen(_ts_shelf_world[i].x, _ts_shelf_world[i].y)
				_ts_outer_shelf_sc[i] = _world_to_screen(_ts_outer_shelf_world[i].x, _ts_outer_shelf_world[i].y)
			_ts_coast_ring_sc[COAST_VERTS] = _ts_coast_sc[0]
		for i in range(_mainland_coast_world.size()):
			var pm := _world_to_screen(_mainland_coast_world[i].x, _mainland_coast_world[i].y)
			_mainland_coast_sc[i] = pm
			_mainland_ring_sc[i] = pm
		if _mainland_coast_sc.size() > 0:
			_mainland_ring_sc[_mainland_coast_sc.size()] = _mainland_coast_sc[0]
		for i in range(ELLIPSE_VERTS):
			_dai_hung_shelf_sc[i] = _world_to_screen(_dai_hung_shelf_world[i].x, _dai_hung_shelf_world[i].y)

	func _clamp_pan_world(p: Vector2) -> Vector2:
		return Vector2(clampf(p.x, PAN_X_MIN, PAN_X_MAX), clampf(p.y, PAN_Z_MIN, PAN_Z_MAX))

	func register_overlay_control(ctrl: Control) -> void:
		if ctrl != null and not overlay_controls.has(ctrl):
			overlay_controls.append(ctrl)

	func _control_blocks_point(ctrl: Control, global_pos: Vector2) -> bool:
		if ctrl == null or not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
			return false
		if not ctrl.get_global_rect().has_point(global_pos):
			return false
		if ctrl.mouse_filter != Control.MOUSE_FILTER_IGNORE:
			return true
		for ch in ctrl.get_children():
			if ch is Control and _control_blocks_point(ch as Control, global_pos):
				return true
		return false

	func _is_point_over_overlay(global_pos: Vector2) -> bool:
		for ctrl in overlay_controls:
			if _control_blocks_point(ctrl, global_pos):
				return true
		var par := get_parent()
		if par != null:
			var self_idx := get_index()
			var cnt := par.get_child_count()
			for i in range(self_idx + 1, cnt):
				var sib := par.get_child(i)
				if sib is Control and _control_blocks_point(sib as Control, global_pos):
					return true
		return false

	func apply_preset(preset_id: String) -> void:
		var norm := preset_id.strip_edges().to_lower()
		if norm == "minimal" or norm == "toi gian" or norm == "tối giản":
			active_preset = "minimal"
			layer_navy_ships = false
			layer_fishing = false
			layer_aviation = false
			layer_c4isr_radar = false
			layer_island_pois = false
			layer_bathymetry_routes = false
		elif norm == "tactical" or norm == "tac chien" or norm == "tác chiến":
			active_preset = "tactical"
			layer_navy_ships = true
			layer_fishing = false
			layer_aviation = true
			layer_c4isr_radar = true
			layer_island_pois = true
			layer_bathymetry_routes = true
		else:
			active_preset = "maritime"
			layer_navy_ships = true
			layer_fishing = true
			layer_aviation = false
			layer_c4isr_radar = false
			layer_island_pois = true
			layer_bathymetry_routes = true
		queue_redraw()

	func set_live_player_state(pos: Vector3, yaw: float, info: Dictionary = {}) -> void:
		if pos.is_finite():
			player_pos = pos
		if is_finite(yaw):
			player_yaw = yaw
		has_live_player = true
		if not info.is_empty():
			for k in info.keys():
				active_vessel_info[k] = info[k]

	func focus_world_pos(world_xz: Vector2, target_zoom: float = -1.0) -> void:
		pan_world = _clamp_pan_world(world_xz)
		if target_zoom > 0.0:
			zoom_px_per_m = clampf(target_zoom, ZOOM_MIN, ZOOM_MAX)
		_mark_screen_cache_dirty()
		queue_redraw()

	func set_island_view() -> void:
		pan_world = _clamp_pan_world(Vector2(20.0, -175.0))
		zoom_px_per_m = 0.56
		_mark_screen_cache_dirty()
		queue_redraw()

	func set_archipelago_view() -> void:
		var span_x := ARCH_FIT_MAX_X - ARCH_FIT_MIN_X
		var span_z := ARCH_FIT_MAX_Z - ARCH_FIT_MIN_Z
		var center := Vector2((ARCH_FIT_MIN_X + ARCH_FIT_MAX_X) * 0.5, (ARCH_FIT_MIN_Z + ARCH_FIT_MAX_Z) * 0.5)
		var w_tot := size.x if size.x > 64.0 else 960.0
		var h_tot := size.y if size.y > 64.0 else 480.0
		var pad_l := 14.0
		var pad_r := maxf(safe_inset_right, 14.0)
		var pad_t := maxf(safe_inset_top, 46.0)
		var pad_b := maxf(safe_inset_bottom, 24.0)
		var eff_w := maxf(w_tot - pad_l - pad_r, 180.0)
		var eff_h := maxf(h_tot - pad_t - pad_b, 100.0)
		var zx := (eff_w * 0.90) / span_x
		var zy := (eff_h * 0.90) / span_z
		var z_fit := clampf(minf(zx, zy), ZOOM_MIN, ZOOM_MAX)
		zoom_px_per_m = z_fit
		# Shift pan_world so archipelago center lands strictly inside the unobstructed viewport center (clear of top bar & open drawer!)
		var target_screen_c := Vector2(pad_l + eff_w * 0.5, pad_t + eff_h * 0.5)
		var offset_world := (target_screen_c - Vector2(w_tot, h_tot) * 0.5) / maxf(z_fit, 0.001)
		pan_world = _clamp_pan_world(center - offset_world)
		_mark_screen_cache_dirty()
		queue_redraw()

	func zoom_at_screen_point(factor: float, screen_pos: Vector2) -> void:
		var world_before := _screen_to_world(screen_pos)
		zoom_px_per_m = clampf(zoom_px_per_m * factor, ZOOM_MIN, ZOOM_MAX)
		pan_world = _clamp_pan_world(world_before - (screen_pos - size * 0.5) / maxf(zoom_px_per_m, 0.001))
		_mark_screen_cache_dirty()
		queue_redraw()

	func zoom_by(factor: float) -> void:
		zoom_at_screen_point(factor, size * 0.5)

	func clear_ruler() -> void:
		ruler_has_a = false
		ruler_has_b = false
		ruler_updated.emit(false, false, Vector2.ZERO, Vector2.ZERO)
		queue_redraw()

	func _world_to_screen(wx: float, wz: float) -> Vector2:
		return size * 0.5 + (Vector2(wx, wz) - pan_world) * zoom_px_per_m

	func _screen_to_world(sp: Vector2) -> Vector2:
		return pan_world + (sp - size * 0.5) / maxf(zoom_px_per_m, 0.001)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_touches.clear()
			_pinch_active = false
			_mouse_dragging = false
			_prev_pinch_dist = 0.0
			_drag_moved_px = 0.0
		elif what == NOTIFICATION_RESIZED:
			_mark_screen_cache_dirty()

	func _handle_screen_touch(t: InputEventScreenTouch, pos_is_global: bool) -> bool:
		if t.device == InputEvent.DEVICE_ID_EMULATION:
			return false
		var rect := get_global_rect()
		var global_pos := t.position if pos_is_global else (rect.position + t.position)
		var local_pos := (t.position - rect.position) if pos_is_global else t.position
		if t.pressed:
			if not rect.has_point(global_pos):
				return false
			if _is_point_over_overlay(global_pos):
				return false
			_touches[t.index] = local_pos
			if _touches.size() == 1:
				_drag_moved_px = 0.0
			if _touches.size() >= 2:
				_pinch_active = true
				var ks := _touches.keys()
				var p0 := _touches[ks[0]] as Vector2
				var p1 := _touches[ks[1]] as Vector2
				_prev_pinch_dist = p0.distance_to(p1)
				_prev_pinch_mid = (p0 + p1) * 0.5
			return true
		else:
			if not _touches.has(t.index):
				return false
			var should_tap := (not _pinch_active) and (_touches.size() == 1) and (_drag_moved_px < 14.0)
			_touches.erase(t.index)
			if _touches.size() >= 2:
				var ks_rem := _touches.keys()
				var p0_rem := _touches[ks_rem[0]] as Vector2
				var p1_rem := _touches[ks_rem[1]] as Vector2
				_prev_pinch_dist = p0_rem.distance_to(p1_rem)
				_prev_pinch_mid = (p0_rem + p1_rem) * 0.5
			else:
				_prev_pinch_dist = 0.0
			if _touches.is_empty():
				if should_tap:
					_handle_tap(local_pos)
				_pinch_active = false
			return true

	func _handle_screen_drag(d: InputEventScreenDrag, pos_is_global: bool) -> bool:
		if d.device == InputEvent.DEVICE_ID_EMULATION:
			return false
		if not _touches.has(d.index):
			return false
		var rect := get_global_rect()
		var local_pos := (d.position - rect.position) if pos_is_global else d.position
		_touches[d.index] = local_pos
		_drag_moved_px += d.relative.length()
		if _touches.size() >= 2:
			_pinch_active = true
			var ks := _touches.keys()
			var p0 := _touches[ks[0]] as Vector2
			var p1 := _touches[ks[1]] as Vector2
			var cur_dist := p0.distance_to(p1)
			var cur_mid := (p0 + p1) * 0.5
			if _prev_pinch_dist > 10.0 and cur_dist > 10.0:
				var mid_delta := cur_mid - _prev_pinch_mid
				if mid_delta.length_squared() > 0.01:
					pan_world = _clamp_pan_world(pan_world - mid_delta / maxf(zoom_px_per_m, 0.001))
					if not follow_unit_id.is_empty():
						follow_unit_id = ""
						follow_broken.emit()
				zoom_at_screen_point(cur_dist / _prev_pinch_dist, cur_mid)
			_prev_pinch_dist = cur_dist
			_prev_pinch_mid = cur_mid
		else:
			if not follow_unit_id.is_empty() and _drag_moved_px > 6.0:
				follow_unit_id = ""
				follow_broken.emit()
			pan_world = _clamp_pan_world(pan_world - d.relative / maxf(zoom_px_per_m, 0.001))
			_mark_screen_cache_dirty()
			queue_redraw()
		return true

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if event is InputEventScreenTouch:
			if _handle_screen_touch(event as InputEventScreenTouch, true):
				var vp := get_viewport()
				if vp != null:
					vp.set_input_as_handled()
		elif event is InputEventScreenDrag:
			if _handle_screen_drag(event as InputEventScreenDrag, true):
				var vp := get_viewport()
				if vp != null:
					vp.set_input_as_handled()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if _handle_screen_touch(event as InputEventScreenTouch, false):
				accept_event()
			return
		if event is InputEventScreenDrag:
			if _handle_screen_drag(event as InputEventScreenDrag, false):
				accept_event()
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION or _touches.size() > 0:
				return
			var global_pos := get_global_rect().position + mb.position
			if mb.pressed and _is_point_over_overlay(global_pos):
				return
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				zoom_at_screen_point(1.18, mb.position)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				zoom_at_screen_point(0.85, mb.position)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_mouse_dragging = true
					_drag_moved_px = 0.0
				else:
					if _mouse_dragging and _drag_moved_px < 10.0:
						_handle_tap(mb.position)
					_mouse_dragging = false
				accept_event()
		elif event is InputEventMouseMotion and _mouse_dragging:
			var mm := event as InputEventMouseMotion
			if mm.device == InputEvent.DEVICE_ID_EMULATION or _touches.size() > 0:
				return
			_drag_moved_px += mm.relative.length()
			if not follow_unit_id.is_empty() and _drag_moved_px > 6.0:
				follow_unit_id = ""
				follow_broken.emit()
			pan_world = _clamp_pan_world(pan_world - mm.relative / maxf(zoom_px_per_m, 0.001))
			_mark_screen_cache_dirty()
			queue_redraw()
			accept_event()

	func _get_live_jeep() -> Node3D:
		if _jeep_ref != null and is_instance_valid(_jeep_ref):
			return _jeep_ref
		var tree := get_tree()
		if tree != null:
			var cur_scene := tree.current_scene
			if cur_scene != null:
				var jn := cur_scene.get_node_or_null("CommanderJeep") as Node3D
				if jn != null and is_instance_valid(jn):
					_jeep_ref = jn
					return _jeep_ref
			for v in tree.get_nodes_in_group("interactable_vehicles"):
				if v is Node3D and is_instance_valid(v) and (v is CommanderJeep or v.name == "CommanderJeep"):
					_jeep_ref = v as Node3D
					return _jeep_ref
		return null

	func _get_live_kamaz() -> Node3D:
		if _kamaz_ref != null and is_instance_valid(_kamaz_ref):
			return _kamaz_ref
		var tree := get_tree()
		if tree != null:
			var cur_scene := tree.current_scene
			if cur_scene != null:
				var kn := cur_scene.get_node_or_null("KamAZ65224") as Node3D
				if kn != null and is_instance_valid(kn):
					_kamaz_ref = kn
					return _kamaz_ref
			for v in tree.get_nodes_in_group("interactable_vehicles"):
				if v is Node3D and is_instance_valid(v) and (v is KamAZ65224 or v.name == "KamAZ65224"):
					_kamaz_ref = v as Node3D
					return _kamaz_ref
		return null

	func _get_live_psv() -> Node:
		if _psv_ref != null and is_instance_valid(_psv_ref):
			return _psv_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("psv_supply_vessel")
			if n != null and is_instance_valid(n):
				_psv_ref = n
				return _psv_ref
		return null

	func _get_c4isr_net() -> Node:
		if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref):
			return _c4isr_net_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("airspace_c4isr_network")
			if n != null and is_instance_valid(n):
				_c4isr_net_ref = n
				return _c4isr_net_ref
		return null

	func _get_oil_mgr() -> Node:
		if _oil_mgr_ref != null and is_instance_valid(_oil_mgr_ref):
			return _oil_mgr_ref
		_oil_mgr_ref = get_node_or_null("/root/OilGasManager")
		return _oil_mgr_ref

	func _get_fishing_town() -> Node:
		if _fishing_town_ref != null and is_instance_valid(_fishing_town_ref):
			return _fishing_town_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("fishing_lock_and_town")
			if n != null and is_instance_valid(n):
				_fishing_town_ref = n
				return _fishing_town_ref
		return null

	func _get_fleet_cmd() -> Node:
		if _fleet_cmd_ref != null and is_instance_valid(_fleet_cmd_ref):
			return _fleet_cmd_ref
		if IslandCommandManager != null and IslandCommandManager.has_method("get_fleet_command_manager"):
			var fcm_v: Variant = IslandCommandManager.call("get_fleet_command_manager")
			if fcm_v is Node and is_instance_valid(fcm_v as Node):
				_fleet_cmd_ref = fcm_v as Node
				return _fleet_cmd_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("fleet_command_manager")
			if n != null and is_instance_valid(n):
				_fleet_cmd_ref = n
				return _fleet_cmd_ref
		return null

	func _get_exercise_dir() -> Node:
		if _exercise_dir_ref != null and is_instance_valid(_exercise_dir_ref):
			return _exercise_dir_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("live_fire_exercise_director")
			if n != null and is_instance_valid(n):
				_exercise_dir_ref = n
				return _exercise_dir_ref
		return null

	func _get_patrol_mgr() -> Node:
		if _patrol_mgr_ref != null and is_instance_valid(_patrol_mgr_ref):
			return _patrol_mgr_ref
		if IslandCommandManager != null and IslandCommandManager.has_method("get_patrol_manager"):
			var pm_v: Variant = IslandCommandManager.call("get_patrol_manager")
			if pm_v is Node and is_instance_valid(pm_v as Node):
				_patrol_mgr_ref = pm_v as Node
				return _patrol_mgr_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("patrol_mission_manager")
			if n != null and is_instance_valid(n):
				_patrol_mgr_ref = n
				return _patrol_mgr_ref
		return null

	func _get_su30_squadron() -> Node:
		if _su30_sq_ref != null and is_instance_valid(_su30_sq_ref):
			return _su30_sq_ref
		if IslandCommandManager != null and IslandCommandManager.has_method("get_su30_squadron"):
			var sq_v: Variant = IslandCommandManager.call("get_su30_squadron")
			if sq_v is Node and is_instance_valid(sq_v as Node):
				_su30_sq_ref = sq_v as Node
				return _su30_sq_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("su30_squadron")
			if n != null and is_instance_valid(n):
				_su30_sq_ref = n
				return _su30_sq_ref
		return null

	func _get_sar_mgr() -> Node:
		if _sar_mgr_ref != null and is_instance_valid(_sar_mgr_ref):
			return _sar_mgr_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("maritime_sar_manager")
			if n != null and is_instance_valid(n):
				_sar_mgr_ref = n
				return _sar_mgr_ref
		return null

	func _get_ambulance() -> Node:
		if _ambulance_ref != null and is_instance_valid(_ambulance_ref):
			return _ambulance_ref
		var tree := get_tree()
		if tree != null:
			var n := tree.get_first_node_in_group("hospital_ambulance")
			if n != null and is_instance_valid(n):
				_ambulance_ref = n
				return _ambulance_ref
		return null

	func _get_poi_live_pos(poi: Dictionary) -> Vector3:
		var pid := str(poi.get("id", ""))
		if pid == "jeep":
			var jeep := _get_live_jeep()
			if jeep != null and jeep.global_position.is_finite():
				return jeep.global_position
		elif pid == "kamaz":
			var kamaz := _get_live_kamaz()
			if kamaz != null and kamaz.global_position.is_finite():
				return kamaz.global_position
		return poi["pos"] as Vector3

	func _get_poi_live_yaw(poi: Dictionary) -> float:
		var pid := str(poi.get("id", ""))
		if pid == "jeep":
			var jeep := _get_live_jeep()
			if jeep != null and jeep.global_transform.basis.is_finite():
				return jeep.global_rotation.y
		elif pid == "kamaz":
			var kamaz := _get_live_kamaz()
			if kamaz != null and kamaz.global_transform.basis.is_finite():
				return kamaz.global_rotation.y
		return float(poi.get("yaw", 0.0))

	func _estimate_heading(unit_id: String, cur_xz: Vector2, default_hdg: float = 180.0) -> float:
		if _unit_prev_pos.has(unit_id):
			var prev := _unit_prev_pos[unit_id] as Vector2
			var diff := cur_xz - prev
			if diff.length_squared() > 0.09:
				var hdg := fposmod(rad_to_deg(atan2(diff.x, -diff.y)), 360.0)
				_unit_est_hdg[unit_id] = hdg
				_unit_prev_pos[unit_id] = cur_xz
				return hdg
		else:
			_unit_prev_pos[unit_id] = cur_xz
		if _unit_est_hdg.has(unit_id):
			return float(_unit_est_hdg[unit_id])
		return default_hdg

	func _to_xz(v: Variant, fallback: Vector2) -> Vector2:
		if v is Vector2:
			return v as Vector2
		if v is Vector3:
			var v3 := v as Vector3
			return Vector2(v3.x, v3.z)
		return fallback

	func _to_alt(v: Variant) -> float:
		if v is Vector3:
			return maxf(0.0, (v as Vector3).y)
		return 0.0

	func _fill_live_unit_record(unit_id: String, snap: Dictionary, out: Dictionary) -> bool:
		out.clear()
		match unit_id:
			"hq179":
				var p := _to_xz(snap.get("hq179_pos"), Vector2(433.0, 65.0))
				out["kind"] = "vessel"; out["id"] = "hq179"; out["name"] = "Kỳ Hạm HQ-179 Đinh Tiên Hoàng"
				out["short_name"] = "HQ-179"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = CommanderTablet._read_snap_kmh(snap, "hq179_speed_kmh")
				out["heading"] = int(snap.get("hq179_heading", 180)); out["depth"] = 0.0
				out["status"] = str(snap.get("hq179_state", "Neo Cầu Cảng HQ-179")); out["mode"] = str(snap.get("hq179_mode", "manual"))
				out["icon"] = "ship"; out["col"] = Color(1.0, 0.88, 0.36); out["scale_px"] = 10.5
				out["can_rth"] = true; out["can_patrol"] = true; out["can_board"] = true; out["can_follow"] = true; out["tp"] = false
				return true
			"csb8002":
				var p := _to_xz(snap.get("csb8002_pos"), Vector2(236.5, 58.0))
				out["kind"] = "vessel"; out["id"] = "csb8002"; out["name"] = "Tàu CSB 8002 (DN-2000)"
				out["short_name"] = "CSB 8002"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = CommanderTablet._read_snap_kmh(snap, "csb8002_speed_kmh")
				out["heading"] = int(snap.get("csb8002_heading", 180)); out["depth"] = 0.0
				out["status"] = str(snap.get("csb8002_state", "Neo Cầu Cảng 3")); out["mode"] = str(snap.get("csb8002_mode", "standby"))
				out["icon"] = "csb"; out["col"] = Color(0.28, 0.90, 1.0); out["scale_px"] = 9.5
				out["can_rth"] = true; out["can_patrol"] = true; out["can_board"] = true; out["can_follow"] = true; out["tp"] = false
				return true
			"csb8005":
				var p := _to_xz(snap.get("csb8005_pos"), Vector2(199.5, 58.0))
				out["kind"] = "vessel"; out["id"] = "csb8005"; out["name"] = "Tàu CSB 8005 (Damen OPV 1800)"
				out["short_name"] = "CSB 8005"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = CommanderTablet._read_snap_kmh(snap, "csb8005_speed_kmh")
				out["heading"] = int(snap.get("csb8005_heading", 180)); out["depth"] = 0.0
				out["status"] = str(snap.get("csb8005_state", "Neo Cầu Cảng 3 Tây")); out["mode"] = str(snap.get("csb8005_mode", "moored"))
				out["icon"] = "csb"; out["col"] = Color(1.0, 0.56, 0.24); out["scale_px"] = 9.5
				out["can_rth"] = true; out["can_patrol"] = true; out["can_board"] = true; out["can_follow"] = true; out["tp"] = false
				return true
			"kilo636":
				var p := _to_xz(snap.get("ssn189_pos"), GameState.sub_pos if GameState != null else Vector2(133.5, 58.0))
				out["kind"] = "vessel"; out["id"] = "kilo636"; out["name"] = "Tàu Ngầm Kilo 636 HQ-182"
				out["short_name"] = "Kilo 636"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = CommanderTablet._read_snap_kmh(snap, "ssn189_speed_kmh")
				out["heading"] = int(snap.get("ssn189_heading", 180)); out["depth"] = CommanderTablet._clean_zero(float(snap.get("ssn189_depth", 0.0)))
				out["status"] = str(snap.get("ssn189_status", "Neo Cầu Nhánh 2 Tây")); out["mode"] = str(snap.get("ssn189_mode", "moored"))
				out["icon"] = "submarine"; out["col"] = Color(0.26, 0.98, 0.72); out["scale_px"] = 9.5
				out["can_rth"] = true; out["can_patrol"] = true; out["can_board"] = true; out["can_follow"] = true; out["tp"] = false
				return true
			"cq01":
				var p := _to_xz(snap.get("cq01_pos"), GameState.aux_pos if GameState != null else Vector2(106.0, -17.6))
				var kmh := CommanderTablet._read_snap_kmh(snap, "cq01_speed_kmh")
				out["kind"] = "vessel"; out["id"] = "cq01"; out["name"] = "Xuồng Tuần Tra CQ-01"
				out["short_name"] = "CQ-01"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = kmh
				out["heading"] = int(snap.get("cq01_heading", 45)); out["depth"] = 0.0
				out["status"] = "Đang cơ động" if kmh > 0.8 else "Neo Bến Xuồng"; out["mode"] = "active" if kmh > 0.8 else "moored"
				out["icon"] = "boat"; out["col"] = Color(0.38, 0.98, 0.66); out["scale_px"] = 6.8
				out["can_rth"] = true; out["can_patrol"] = false; out["can_board"] = true; out["can_follow"] = true; out["tp"] = false
				return true
			"rhib":
				var p := _to_xz(snap.get("rhib_pos"), _to_xz(snap.get("csb8002_pos"), Vector2(236.5, 58.0)))
				var dep := bool(snap.get("rhib_deployed", false))
				out["kind"] = "vessel"; out["id"] = "rhib"; out["name"] = "Xuồng RHIB CSB 8002-01"
				out["short_name"] = "RHIB-01"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = 0.0
				out["heading"] = int(_estimate_heading("rhib", p, 180.0)); out["depth"] = 0.0
				out["status"] = "Đang hoạt động" if dep else "Trên Cần Cẩu"; out["mode"] = "deployed" if dep else "stowed"
				out["icon"] = "boat"; out["col"] = Color(1.0, 0.68, 0.28); out["scale_px"] = 6.5
				out["can_rth"] = dep; out["can_patrol"] = false; out["can_board"] = dep; out["can_follow"] = dep; out["tp"] = false
				return true
			"rhib8005":
				var p := _to_xz(snap.get("csb8005_rhib_pos"), _to_xz(snap.get("csb8005_pos"), Vector2(199.5, 58.0)))
				var dep := bool(snap.get("csb8005_rhib_deployed", false))
				out["kind"] = "vessel"; out["id"] = "rhib8005"; out["name"] = "Xuồng RHIB CSB 8005-01"
				out["short_name"] = "8005-01"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = 0.0
				out["heading"] = int(_estimate_heading("rhib8005", p, 180.0)); out["depth"] = 0.0
				out["status"] = "Đang hoạt động" if dep else "Trên Cần Cẩu"; out["mode"] = "deployed" if dep else "stowed"
				out["icon"] = "boat"; out["col"] = Color(1.0, 0.56, 0.24); out["scale_px"] = 6.5
				out["can_rth"] = dep; out["can_patrol"] = false; out["can_board"] = dep; out["can_follow"] = dep; out["tp"] = false
				return true
			"hq179_boat":
				var p := _to_xz(snap.get("hq179_boat_pos"), _to_xz(snap.get("hq179_pos"), Vector2(433.0, 65.0)))
				var dep := bool(snap.get("hq179_boat_deployed", false))
				out["kind"] = "vessel"; out["id"] = "hq179_boat"; out["name"] = "Xuồng Tàng Hình HQ-179-01"
				out["short_name"] = "HQ179-01"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = 0.0
				out["heading"] = int(_estimate_heading("hq179_boat", p, 180.0)); out["depth"] = 0.0
				out["status"] = str(snap.get("hq179_boat_label", "Đang hoạt động" if dep else "Trong Khoang")); out["mode"] = "deployed" if dep else "stowed"
				out["icon"] = "boat"; out["col"] = Color(0.98, 0.88, 0.42); out["scale_px"] = 6.5
				out["can_rth"] = dep; out["can_patrol"] = false; out["can_board"] = dep; out["can_follow"] = dep; out["tp"] = false
				return true
			"hq571":
				var p := _to_xz(snap.get("hq561_pos"), Vector2(-66.0, 760.0))
				var st := str(snap.get("hq561_status", "Đang hải trình"))
				var kmh := 0.0 if (st.contains("Neo") or st.contains("Cập") or st.contains("Bến")) else 23.0
				out["kind"] = "vessel"; out["id"] = "hq571"; out["name"] = "Tàu Tiếp Tế HQ-571"
				out["short_name"] = "HQ-571"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = kmh
				out["heading"] = int(_estimate_heading("hq571", p, 0.0)); out["depth"] = 0.0
				out["status"] = st; out["mode"] = "supply"; out["icon"] = "ship"; out["col"] = Color(1.0, 0.68, 0.34); out["scale_px"] = 7.8
				out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"express":
				var p := _to_xz(snap.get("express_pos"), Vector2(-19.5, -22.0))
				var st := str(snap.get("express_status", "Đậu Bến Đông"))
				var kmh := 0.0 if (st.contains("Đậu") or st.contains("Cập") or st.contains("Neo")) else 41.0
				out["kind"] = "vessel"; out["id"] = "express"; out["name"] = "Phà Cao Tốc Trường Sa Express"
				out["short_name"] = "TS Express"; out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = kmh
				out["heading"] = int(_estimate_heading("express", p, 240.0)); out["depth"] = 0.0
				out["status"] = st; out["mode"] = "ferry"; out["icon"] = "ship"; out["col"] = Color(0.56, 0.94, 1.0); out["scale_px"] = 7.8
				out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"psv09":
				var psv_n := _get_live_psv()
				var psv_w := Vector3(391.5, 0.0, 72.0)
				var psv_st := "Neo Bến"
				if psv_n != null and psv_n.has_method("get_world_pos"):
					var pv: Variant = psv_n.call("get_world_pos")
					if pv is Vector3 and (pv as Vector3).is_finite():
						psv_w = pv as Vector3
					if psv_n.has_method("get_status_label"):
						psv_st = str(psv_n.call("get_status_label"))
				var p2 := Vector2(psv_w.x, psv_w.z)
				var kmh := 0.0 if psv_st.contains("Neo") else 25.0
				out["kind"] = "vessel"; out["id"] = "psv09"; out["name"] = "Tàu Dịch Vụ PSV Trường Sa-09"
				out["short_name"] = "PSV-09"; out["pos"] = Vector3(p2.x, 0.0, p2.y); out["speed_kmh"] = kmh
				out["heading"] = int(_estimate_heading("psv09", p2, 180.0)); out["depth"] = 0.0
				out["status"] = psv_st; out["mode"] = "psv"; out["icon"] = "fuel"; out["col"] = Color(1.0, 0.66, 0.24); out["scale_px"] = 7.8
				out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"hq375":
				var p := _to_xz(snap.get("hq375_pos"), Vector2(303.0, 58.0))
				out["kind"] = "vessel"; out["id"] = "hq375"; out["name"] = "Molniya HQ-375 (Ụ nổi 01)"; out["short_name"] = "HQ-375"
				out["pos"] = Vector3(p.x, 0.0, p.y); out["speed_kmh"] = 0.0; out["heading"] = 180; out["depth"] = 0.0
				out["status"] = "Bảo dưỡng trên Ụ nổi"; out["mode"] = "drydock"; out["icon"] = "ship"; out["col"] = Color(1.0, 0.88, 0.42); out["scale_px"] = 6.8
				out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"su30_1":
				var pv1: Variant = snap.get("su30_1_pos", null)
				var alt1 := float(snap.get("su30_1_alt_m", 0.0))
				var kmh1 := CommanderTablet._read_snap_kmh(snap, "su30_1_speed_kmh")
				var ph1 := str(snap.get("su30_1_phase", "Đậu QRA P-I"))
				var air1 := bool(snap.get("su30_1_airborne", false))
				var hdg1_v: Variant = snap.get("su30_1_heading", null)
				var hdg1: int = 155
				if pv1 == null:
					var sq1 := _get_su30_squadron()
					if sq1 != null and sq1.has_method("get_jet_node"):
						var j1_v: Variant = sq1.call("get_jet_node", 0)
						if j1_v is Node and is_instance_valid(j1_v as Node):
							var j1 := j1_v as Node
							if j1.has_method("get_aircraft_world_pos"):
								pv1 = j1.call("get_aircraft_world_pos")
							if j1.has_method("get_altitude_m"):
								alt1 = float(j1.call("get_altitude_m"))
							if j1.has_method("get_airspeed_kmh"):
								kmh1 = CommanderTablet._clean_zero(float(j1.call("get_airspeed_kmh")))
							if j1.has_method("get_flight_phase"):
								ph1 = str(j1.call("get_flight_phase"))
							if j1.has_method("is_airborne"):
								air1 = bool(j1.call("is_airborne"))
							if j1.has_method("get_aircraft_yaw"):
								hdg1_v = fposmod(rad_to_deg(-float(j1.call("get_aircraft_yaw"))), 360.0)
				if pv1 == null:
					pv1 = Vector3(43.0, 2.585, -378.0)
				var p1 := _to_xz(pv1, Vector2(43.0, -378.0))
				if alt1 <= 0.01:
					alt1 = maxf(0.0, _to_alt(pv1) - 2.60)
				kmh1 = CommanderTablet._clean_zero(kmh1)
				if hdg1_v != null:
					hdg1 = int(roundf(fposmod(float(hdg1_v), 360.0))) % 360
				else:
					hdg1 = int(roundf(_estimate_heading("su30_1", p1, 155.0))) % 360
				out["kind"] = "aircraft"; out["id"] = "su30_1"; out["obs_id"] = "su30_1"
				out["name"] = "Tiêm Kích Su-30MK2 8581 (Biên Đội Trưởng)"; out["short_name"] = "Su-30 8581"
				out["pos"] = Vector3(p1.x, maxf(_to_alt(pv1), alt1), p1.y); out["speed_kmh"] = kmh1
				out["heading"] = hdg1; out["alt_m"] = CommanderTablet._clean_zero(alt1)
				out["status"] = ph1; out["is_heli"] = false; out["is_fighter"] = true; out["airborne"] = air1
				out["icon"] = "fighter"; out["col"] = Color(0.28, 0.96, 1.0)
				out["can_observe"] = true; out["can_rth"] = true; out["can_patrol"] = true; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"su30_2":
				var pv2: Variant = snap.get("su30_2_pos", null)
				var alt2 := float(snap.get("su30_2_alt_m", 0.0))
				var kmh2 := CommanderTablet._read_snap_kmh(snap, "su30_2_speed_kmh")
				var ph2 := str(snap.get("su30_2_phase", "Đậu QRA P-I"))
				var air2 := bool(snap.get("su30_2_airborne", false))
				var hdg2_v: Variant = snap.get("su30_2_heading", null)
				var hdg2: int = 205
				if pv2 == null:
					var sq2 := _get_su30_squadron()
					if sq2 != null and sq2.has_method("get_jet_node"):
						var j2_v: Variant = sq2.call("get_jet_node", 1)
						if j2_v is Node and is_instance_valid(j2_v as Node):
							var j2 := j2_v as Node
							if j2.has_method("get_aircraft_world_pos"):
								pv2 = j2.call("get_aircraft_world_pos")
							if j2.has_method("get_altitude_m"):
								alt2 = float(j2.call("get_altitude_m"))
							if j2.has_method("get_airspeed_kmh"):
								kmh2 = CommanderTablet._clean_zero(float(j2.call("get_airspeed_kmh")))
							if j2.has_method("get_flight_phase"):
								ph2 = str(j2.call("get_flight_phase"))
							if j2.has_method("is_airborne"):
								air2 = bool(j2.call("is_airborne"))
							if j2.has_method("get_aircraft_yaw"):
								hdg2_v = fposmod(rad_to_deg(-float(j2.call("get_aircraft_yaw"))), 360.0)
				if pv2 == null:
					pv2 = Vector3(77.0, 2.585, -378.0)
				var p2 := _to_xz(pv2, Vector2(77.0, -378.0))
				if alt2 <= 0.01:
					alt2 = maxf(0.0, _to_alt(pv2) - 2.60)
				kmh2 = CommanderTablet._clean_zero(kmh2)
				if hdg2_v != null:
					hdg2 = int(roundf(fposmod(float(hdg2_v), 360.0))) % 360
				else:
					hdg2 = int(roundf(_estimate_heading("su30_2", p2, 205.0))) % 360
				out["kind"] = "aircraft"; out["id"] = "su30_2"; out["obs_id"] = "su30_2"
				out["name"] = "Tiêm Kích Su-30MK2 8582 (Số 2)"; out["short_name"] = "Su-30 8582"
				out["pos"] = Vector3(p2.x, maxf(_to_alt(pv2), alt2), p2.y); out["speed_kmh"] = kmh2
				out["heading"] = hdg2; out["alt_m"] = CommanderTablet._clean_zero(alt2)
				out["status"] = ph2; out["is_heli"] = false; out["is_fighter"] = true; out["airborne"] = air2
				out["icon"] = "fighter"; out["col"] = Color(1.0, 0.86, 0.32)
				out["can_observe"] = true; out["can_rth"] = true; out["can_patrol"] = true; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"c295m":
				var pv: Variant = snap.get("c295m_pos", Vector3(90.0, 2.585, -296.0))
				var p := _to_xz(pv, Vector2(90.0, -296.0))
				var kmh_m := CommanderTablet._read_snap_kmh(snap, "c295m_speed_kmh")
				out["kind"] = "aircraft"; out["id"] = "c295m"; out["obs_id"] = "c295m"; out["name"] = "C-295M 8901 (Vận tải)"; out["short_name"] = "C-295M"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = kmh_m
				out["heading"] = int(_estimate_heading("c295m", p, 0.0)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("c295m_phase", "Đậu Sân Đỗ S1")); out["is_heli"] = false; out["is_fighter"] = false; out["airborne"] = bool(snap.get("c295m_airborne", false))
				out["icon"] = "plane"; out["col"] = Color(0.46, 0.94, 1.0)
				out["can_observe"] = true; out["can_rth"] = false; out["can_patrol"] = true; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"c295_aewc":
				var pv: Variant = snap.get("c295_aewc_pos", Vector3(142.0, 2.585, -296.0))
				var p := _to_xz(pv, Vector2(142.0, -296.0))
				var kmh_a := CommanderTablet._read_snap_kmh(snap, "c295_aewc_speed_kmh")
				out["kind"] = "aircraft"; out["id"] = "c295_aewc"; out["obs_id"] = "c295_aewc"; out["name"] = "C-295W AEW&C 8904"; out["short_name"] = "AEW&C 8904"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = kmh_a
				out["heading"] = int(_estimate_heading("c295_aewc", p, 0.0)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("c295_aewc_phase", "Trực Chiến Sân Đỗ S2")); out["is_heli"] = false; out["is_fighter"] = false; out["airborne"] = bool(snap.get("c295_aewc_airborne", false))
				out["icon"] = "radar"; out["col"] = Color(0.36, 0.98, 0.76)
				out["can_observe"] = true; out["can_rth"] = false; out["can_patrol"] = true; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"casa212":
				var pv: Variant = snap.get("casa212_pos", Vector3(16.0, 2.57, -294.0))
				var p := _to_xz(pv, Vector2(16.0, -294.0))
				var air := bool(snap.get("casa212_airborne", false))
				var kmh_c := CommanderTablet._read_snap_kmh(snap, "casa212_speed_kmh") if snap.has("casa212_speed_kmh") else (218.0 if air else 0.0)
				out["kind"] = "aircraft"; out["id"] = "casa212"; out["obs_id"] = "casa212"; out["name"] = "CASA-212 8981 (Tuần thám)"; out["short_name"] = "CASA-212"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = kmh_c
				out["heading"] = int(_estimate_heading("casa212", p, 270.0)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("casa212_phase", "Đậu sân đỗ")); out["is_heli"] = false; out["is_fighter"] = false; out["airborne"] = air
				out["icon"] = "plane"; out["col"] = Color(0.64, 0.92, 1.0)
				out["can_observe"] = true; out["can_rth"] = false; out["can_patrol"] = true; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"ec225":
				var pv: Variant = snap.get("ec225_pos", Vector3(128.0, 2.66, -266.0))
				var p := _to_xz(pv, Vector2(128.0, -266.0))
				var air := bool(snap.get("ec225_airborne", false))
				out["kind"] = "aircraft"; out["id"] = "ec225"; out["name"] = "Trực Thăng EC-225"; out["short_name"] = "EC-225"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = 158.0 if air else 0.0
				out["heading"] = int(snap.get("ec225_heading", 45)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("ec225_status", "Sẵn sàng Sân đỗ H")); out["is_heli"] = true; out["is_fighter"] = false; out["airborne"] = air
				out["icon"] = "helicopter"; out["col"] = Color(0.98, 0.78, 0.34)
				out["can_observe"] = false; out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"dk1_heli", "vn8618":
				var pv: Variant = snap.get("dk1_heli_pos", Vector3(156.0, 2.66, -266.0))
				var p := _to_xz(pv, Vector2(156.0, -266.0))
				var air := bool(snap.get("dk1_heli_airborne", false))
				out["kind"] = "aircraft"; out["id"] = "dk1_heli"; out["obs_id"] = "vn8618"; out["name"] = "Trực Thăng VN-8618 (Tiếp tế)"; out["short_name"] = "VN-8618"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = 176.0 if air else 0.0
				out["heading"] = int(_estimate_heading("dk1_heli", p, 135.0)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("dk1_heli_status", "Đậu Sân Đỗ H2")); out["is_heli"] = true; out["is_fighter"] = false; out["airborne"] = air
				out["icon"] = "helicopter"; out["col"] = Color(0.36, 0.96, 1.0)
				out["can_observe"] = true; out["can_rth"] = false; out["can_patrol"] = true; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"ka27pl":
				var pv: Variant = snap.get("ka27pl_pos", Vector3(433.0, 5.44, 105.5))
				var p := _to_xz(pv, Vector2(433.0, 105.5))
				var air := bool(snap.get("ka27pl_airborne", false))
				out["kind"] = "aircraft"; out["id"] = "ka27pl"; out["name"] = "Ka-27PL Săn Ngầm (HQ-179)"; out["short_name"] = "Ka-27PL"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = 152.0 if air else 0.0
				out["heading"] = int(_estimate_heading("ka27pl", p, 180.0)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("ka27pl_status", "Trong Hầm")); out["is_heli"] = true; out["is_fighter"] = false; out["airborne"] = air
				out["icon"] = "helicopter"; out["col"] = Color(0.42, 0.98, 0.88)
				out["can_observe"] = false; out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"sar01":
				var pv: Variant = snap.get("csb_heli_pos", Vector3(236.5, 4.65, 28.5))
				var p := _to_xz(pv, Vector2(236.5, 28.5))
				var air := bool(snap.get("csb_heli_airborne", false))
				out["kind"] = "aircraft"; out["id"] = "sar01"; out["name"] = "SAR-01 (CSB 8002)"; out["short_name"] = "SAR-01"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = 140.0 if air else 0.0
				out["heading"] = int(_estimate_heading("sar01", p, 180.0)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("csb_heli_status", "Đậu Sàn Đáp")); out["is_heli"] = true; out["is_fighter"] = false; out["airborne"] = air
				out["icon"] = "helicopter"; out["col"] = Color(1.0, 0.90, 0.34)
				out["can_observe"] = false; out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
			"uav01":
				var pv: Variant = snap.get("uav01_pos", Vector3(-116.0, 2.52, -274.5))
				var p := _to_xz(pv, Vector2(-116.0, -274.5))
				var act := bool(snap.get("uav01_active", false))
				out["kind"] = "aircraft"; out["id"] = "uav01"; out["name"] = "UAV-01 Trinh Sát Biển"; out["short_name"] = "UAV-01"
				out["pos"] = Vector3(p.x, _to_alt(pv), p.y); out["speed_kmh"] = 126.0 if act else 0.0
				out["heading"] = int(_estimate_heading("uav01", p, 0.0)); out["alt_m"] = CommanderTablet._clean_zero(_to_alt(pv))
				out["status"] = str(snap.get("uav01_status", "STANDBY")); out["is_heli"] = false; out["is_fighter"] = false; out["airborne"] = act
				out["icon"] = "uav"; out["col"] = Color(0.32, 0.98, 0.66)
				out["can_observe"] = false; out["can_rth"] = false; out["can_patrol"] = false; out["can_board"] = false; out["can_follow"] = true; out["tp"] = false
				return true
		return false

	func get_live_unit_record(unit_id: String) -> Dictionary:
		var snap: Dictionary = IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
		var res: Dictionary = {}
		if _fill_live_unit_record(unit_id, snap, res):
			return res
		return {}

	func get_follow_world_xz() -> Vector2:
		if follow_unit_id.is_empty():
			return Vector2.INF
		if follow_unit_id == "player":
			return Vector2(player_pos.x, player_pos.z)
		var rec := get_live_unit_record(follow_unit_id)
		if not rec.is_empty():
			var p3: Vector3 = rec["pos"] as Vector3
			return Vector2(p3.x, p3.z)
		return Vector2.INF

	func _handle_tap(tap_pos: Vector2) -> void:
		var tap_world := _screen_to_world(tap_pos)
		if tool_ruler_ab:
			if not ruler_has_a or (ruler_has_a and ruler_has_b):
				ruler_a_world = tap_world
				ruler_has_a = true
				ruler_has_b = false
			else:
				ruler_b_world = tap_world
				ruler_has_b = true
			ruler_updated.emit(ruler_has_a, ruler_has_b, ruler_a_world, ruler_b_world)
			queue_redraw()
			return
		if tap_mode != "personal":
			fleet_map_tapped.emit(tap_mode, tap_world)
			queue_redraw()
			return

		var hit := _hit_test_screen_pos(tap_pos, tap_world)
		selected_entity = hit
		selected_poi = hit
		poi_selected.emit(hit)
		entity_selected.emit(hit)
		queue_redraw()

	func _hit_test_screen_pos(tap_pos: Vector2, tap_world: Vector2) -> Dictionary:
		var snap: Dictionary = IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
		var active_vid := str(active_vessel_info.get("id", ""))

		# Priority 1: Live Surface Ships, Submarine, Boats & PSV (BEFORE static POIs!)
		var vessel_ids: PackedStringArray = ["hq179", "csb8002", "csb8005", "kilo636", "cq01", "hq571", "express", "psv09", "hq375"]
		if bool(snap.get("rhib_deployed", false)):
			vessel_ids.append("rhib")
		if bool(snap.get("csb8005_rhib_deployed", false)):
			vessel_ids.append("rhib8005")
		if bool(snap.get("hq179_boat_deployed", false)):
			vessel_ids.append("hq179_boat")
		var best_hit: Dictionary = {}
		var best_d: float = 28.0
		for vid in vessel_ids:
			if not layer_navy_ships and vid != active_vid:
				continue
			var rec := get_live_unit_record(vid)
			if rec.is_empty():
				continue
			var p3: Vector3 = rec["pos"] as Vector3
			var sp := _world_to_screen(p3.x, p3.z)
			var d := sp.distance_to(tap_pos)
			if d < best_d:
				best_d = d
				best_hit = rec
		if not best_hit.is_empty():
			return best_hit

		# Priority 2: Live Aviation & UAV-01 (Su-30MK2 8581/8582 prioritized)
		if layer_aviation:
			var air_ids: PackedStringArray = ["su30_1", "su30_2", "c295_aewc", "c295m", "casa212", "ec225", "dk1_heli", "ka27pl", "sar01", "uav01"]
			best_d = 28.0
			for aid in air_ids:
				var rec := get_live_unit_record(aid)
				if rec.is_empty():
					continue
				var p3: Vector3 = rec["pos"] as Vector3
				var sp := _world_to_screen(p3.x, p3.z)
				var d := sp.distance_to(tap_pos)
				if d < best_d:
					best_d = d
					best_hit = rec
			if not best_hit.is_empty():
				return best_hit

		# Priority 3: Live C4ISR Tracks
		if layer_c4isr_radar:
			var tracks_v: Variant = snap.get("c4isr_tracks", null)
			if not (tracks_v is Array):
				var c4 := _get_c4isr_net()
				if c4 != null and c4.has_method("get_active_tracks"):
					tracks_v = c4.call("get_active_tracks")
			if tracks_v is Array:
				best_d = 26.0
				for tr_v in (tracks_v as Array):
					if not (tr_v is Dictionary):
						continue
					var tr := tr_v as Dictionary
					if not bool(tr.get("active", true)) or not bool(tr.get("detected", true)):
						continue
					var xz := _to_xz(tr.get("pos", Vector3.ZERO), Vector2.ZERO)
					var sp := _world_to_screen(xz.x, xz.y)
					var d := sp.distance_to(tap_pos)
					if d < best_d:
						best_d = d
						var tr_type := str(tr.get("type", tr.get("ttype", "TRACK")))
						var tr_name := str(tr.get("callsign", tr.get("id", tr_type)))
						if tr_name.is_empty():
							tr_name = tr_type
						best_hit = {
							"kind": "c4isr",
							"id": str(tr.get("id", tr_type)),
							"name": "%s (%s)" % [tr_name, tr_type],
							"pos": Vector3(xz.x, _to_alt(tr.get("pos", Vector3.ZERO)), xz.y),
							"speed_kmh": CommanderTablet._clean_zero(float(tr.get("speed_mps", 0.0)) * GameState.MPS_TO_KMH),
							"heading": int(roundf(float(tr.get("heading_deg", 0.0)))) % 360,
							"alt_m": CommanderTablet._clean_zero(float(tr.get("alt_m", 0.0))),
							"status": "IFF: %s | Nguồn: %s" % [str(tr.get("iff", "UNKNOWN")), str(tr.get("detected_by", "C4ISR"))],
							"icon": "radar",
							"col": Color(1.0, 0.36, 0.28),
							"can_rth": false, "can_patrol": false, "can_board": false, "can_follow": false, "tp": false,
						}
				if not best_hit.is_empty():
					return best_hit

		# Priority 3B: Live 6 Fishing Boats
		if layer_fishing:
			var ft := _get_fishing_town()
			if ft != null and ft.has_method("get_fishing_boats_telemetry"):
				var boats_v: Variant = ft.call("get_fishing_boats_telemetry")
				if boats_v is Array:
					best_d = 24.0
					for b_v in (boats_v as Array):
						if not (b_v is Dictionary):
							continue
						var bd := b_v as Dictionary
						var bp3: Vector3 = bd.get("pos", Vector3.ZERO) as Vector3
						var sp := _world_to_screen(bp3.x, bp3.z)
						var d := sp.distance_to(tap_pos)
						if d < best_d:
							best_d = d
							var bname := str(bd.get("name", "Tàu Cá Ngư Dân"))
							var at_sea := bool(bd.get("at_sea", false))
							var is_sq := bool(bd.get("is_night_squid", false))
							best_hit = {
								"kind": "fishing",
								"id": bname,
								"name": bname,
								"pos": Vector3(bp3.x, 0.0, bp3.z),
								"speed_kmh": 12.0 if at_sea else 0.0,
								"heading": int(_estimate_heading("fish_" + bname, Vector2(bp3.x, bp3.z), 180.0)),
								"depth": 0.0,
								"status": ("Câu mực đêm ngoài khơi" if is_sq else "Đánh bắt ngoài khơi") if at_sea else "Neo đậu Âu Tàu",
								"icon": "fish",
								"col": Color(0.86, 1.0, 0.36) if is_sq else Color(0.42, 0.92, 0.98),
								"can_rth": false, "can_patrol": false, "can_board": false, "can_follow": false, "tp": false,
							}
					if not best_hit.is_empty():
						return best_hit

		# Priority 4: Offshore Islands, DK1/15, Oil Rig, FSO, Reef, Abyss
		best_d = 32.0
		for poi in MAP_POIS:
			var pid := str(poi["id"])
			if not OFFSHORE_POI_IDS.has(pid):
				continue
			var wp: Vector3 = poi["pos"] as Vector3
			var sp := _world_to_screen(wp.x, wp.z)
			var d := sp.distance_to(tap_pos)
			if d < best_d:
				best_d = d
				best_hit = poi.duplicate()
				best_hit["kind"] = "rig" if pid in ["dk1", "oil_rig", "fso_tanker"] else ("sea" if pid in ["reef", "abyss"] else "island")
		if not best_hit.is_empty():
			return best_hit

		# Priority 5: Truong Sa Island POIs (when visible at zoom >= 0.08 & layer_island_pois enabled)
		if layer_island_pois and zoom_px_per_m >= 0.08:
			best_d = 30.0
			for poi in MAP_POIS:
				var pid := str(poi["id"])
				if OFFSHORE_POI_IDS.has(pid):
					continue
				if zoom_px_per_m < 0.28 and not MAJOR_REGIONAL_POI_LABELS.has(pid):
					continue
				var wp := _get_poi_live_pos(poi)
				var sp := _world_to_screen(wp.x, wp.z)
				var d := sp.distance_to(tap_pos)
				if d < best_d:
					best_d = d
					best_hit = poi.duplicate()
					best_hit["kind"] = "poi"
					if pid == "jeep" or pid == "kamaz":
						best_hit["pos"] = wp
						best_hit["yaw"] = _get_poi_live_yaw(poi)
			if not best_hit.is_empty():
				return best_hit

		# Priority 6: Open Sea / Custom World Point
		return {
			"kind": "sea",
			"id": "custom",
			"icon": "gps",
			"name": "Điểm tọa độ (%.0f, %.0f)" % [tap_world.x, tap_world.y],
			"pos": Vector3(tap_world.x, 0.0, tap_world.y),
			"yaw": 0.0,
			"col": Color(1.0, 0.88, 0.36),
			"tp": false,
		}

	func _extract_vec2(item: Variant) -> Vector2:
		if item is Vector2:
			return item as Vector2
		if item is Vector3:
			var v3 := item as Vector3
			return Vector2(v3.x, v3.z)
		if item is Dictionary:
			var d := item as Dictionary
			if d.has("pos"):
				return _extract_vec2(d["pos"])
			if d.has("x") and d.has("z"):
				return Vector2(float(d["x"]), float(d["z"]))
			if d.has("x") and d.has("y"):
				return Vector2(float(d["x"]), float(d["y"]))
		return Vector2.INF

	func _append_dashed_segment(pts: PackedVector2Array, a: Vector2, b: Vector2, dash_len: float = 8.0, gap_len: float = 5.0) -> void:
		var diff := b - a
		var total := diff.length()
		if total < 1.0:
			return
		var pad := 18.0
		var x_min := -pad
		var y_min := -pad
		var x_max := size.x + pad
		var y_max := size.y + pad
		var t0 := 0.0
		var t1 := 1.0
		var dx := diff.x
		var dy := diff.y
		for edge in range(4):
			var p := 0.0
			var q := 0.0
			match edge:
				0:
					p = -dx
					q = a.x - x_min
				1:
					p = dx
					q = x_max - a.x
				2:
					p = -dy
					q = a.y - y_min
				3:
					p = dy
					q = y_max - a.y
			if absf(p) < 0.0001:
				if q < 0.0:
					return
			else:
				var r := q / p
				if p < 0.0:
					if r > t1:
						return
					if r > t0:
						t0 = r
				else:
					if r < t0:
						return
					if r < t1:
						t1 = r
		var dir := diff / total
		var step := maxf(2.0, dash_len + gap_len)
		var d_start := floorf((t0 * total) / step) * step
		var d_limit := minf(total, t1 * total)
		var d := maxf(0.0, d_start)
		while d < d_limit:
			var d_end := minf(d + dash_len, d_limit)
			pts.append(a + dir * d)
			pts.append(a + dir * d_end)
			d += step

	func _draw_dashed_line(a: Vector2, b: Vector2, col: Color, width: float = 2.0, dash_len: float = 8.0, gap_len: float = 5.0) -> void:
		_dash_pts.clear()
		_append_dashed_segment(_dash_pts, a, b, dash_len, gap_len)
		if _dash_pts.size() >= 2:
			draw_multiline(_dash_pts, col, width, true)

	func _draw_dashed_circle(center: Vector2, radius: float, col: Color, width: float = 1.6, dash_count: int = 36) -> void:
		if radius < 4.0:
			return
		if center.x + radius < -24.0 or center.x - radius > size.x + 24.0 or center.y + radius < -24.0 or center.y - radius > size.y + 24.0:
			return
		_dash_pts.clear()
		var seg_ang := TAU / float(dash_count)
		var arc_span := seg_ang * 0.56
		for i in range(dash_count):
			var a0 := float(i) * seg_ang
			var a1 := a0 + arc_span
			var am := a0 + arc_span * 0.5
			var p0 := center + Vector2(cos(a0) * radius, sin(a0) * radius)
			var pm := center + Vector2(cos(am) * radius, sin(am) * radius)
			var p1 := center + Vector2(cos(a1) * radius, sin(a1) * radius)
			_dash_pts.append(p0)
			_dash_pts.append(pm)
			_dash_pts.append(pm)
			_dash_pts.append(p1)
		if _dash_pts.size() >= 2:
			draw_multiline(_dash_pts, col, width, true)

	func _draw_world_rect(wr: Rect2, fill_col: Color, border_col: Color, border_w: float = 1.1, min_px: float = 2.0) -> void:
		var tl := _world_to_screen(wr.position.x, wr.position.y)
		var br := _world_to_screen(wr.position.x + wr.size.x, wr.position.y + wr.size.y)
		var w := maxf(min_px, br.x - tl.x)
		var h := maxf(min_px, br.y - tl.y)
		if tl.x + w < -16.0 or tl.x > size.x + 16.0 or tl.y + h < -16.0 or tl.y > size.y + 16.0:
			return
		var sr := Rect2(tl, Vector2(w, h))
		draw_rect(sr, fill_col)
		if border_col.a > 0.01:
			draw_rect(sr, border_col, false, border_w)

	func _draw_island_ellipse(center_w: Vector2, rx_m: float, rz_m: float, fill_col: Color, outline_col: Color, min_rx_px: float = 6.5) -> void:
		var sc := _world_to_screen(center_w.x, center_w.y)
		var rx_px := maxf(min_rx_px, rx_m * zoom_px_per_m)
		var aspect := rz_m / maxf(rx_m, 1.0)
		var rz_px := maxf(min_rx_px * aspect, rz_m * zoom_px_per_m)
		if sc.x + rx_px < -24.0 or sc.x - rx_px > size.x + 24.0 or sc.y + rz_px < -24.0 or sc.y - rz_px > size.y + 24.0:
			return
		for k in range(ELLIPSE_VERTS):
			var pt := Vector2(sc.x + _unit_cos[k] * rx_px, sc.y + _unit_sin[k] * rz_px)
			_ellipse_fill[k] = pt
			_ellipse_ring[k] = pt
		_ellipse_ring[ELLIPSE_VERTS] = _ellipse_fill[0]
		if fill_col.a > 0.01:
			draw_colored_polygon(_ellipse_fill, fill_col)
		if outline_col.a > 0.01:
			draw_polyline(_ellipse_ring, outline_col, 1.4, true)

	func _try_draw_label(font: Font, pos: Vector2, text: String, font_size: int, col: Color, force: bool = false) -> bool:
		if font == null or text.is_empty():
			return false
		var est_w := float(text.length()) * float(font_size) * 0.56 + 6.0
		var est_h := float(font_size) + 4.0
		var draw_p := pos
		var rect := Rect2(draw_p.x - 2.0, draw_p.y - float(font_size), est_w, est_h)
		if draw_p.x > size.x + 12.0 or draw_p.x + est_w < -12.0 or draw_p.y < 10.0 or draw_p.y > size.y + 12.0:
			return false
		if not force:
			var blocked := false
			for r in _placed_label_rects:
				if r.intersects(rect):
					blocked = true
					break
			if blocked:
				draw_p = pos + Vector2(-est_w * 0.5, float(font_size) + 10.0)
				rect = Rect2(draw_p.x - 2.0, draw_p.y - float(font_size), est_w, est_h)
				blocked = false
				for r in _placed_label_rects:
					if r.intersects(rect):
						blocked = true
						break
				if blocked:
					return false
		draw_string(font, draw_p + Vector2(1.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.01, 0.04, 0.09, 0.88))
		draw_string(font, draw_p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
		_placed_label_rects.append(rect)
		return true

	func _draw_helipad_h(center_w: Vector2, r_m: float, ring_col: Color) -> void:
		var sc := _world_to_screen(center_w.x, center_w.y)
		var r_px := maxf(5.5, r_m * zoom_px_per_m)
		if sc.x + r_px < -16.0 or sc.x - r_px > size.x + 16.0 or sc.y + r_px < -16.0 or sc.y - r_px > size.y + 16.0:
			return
		draw_circle(sc, r_px, Color(0.14, 0.19, 0.24, 0.88))
		draw_arc(sc, r_px, 0.0, TAU, 16, ring_col, 1.3, true)
		var hs := r_px * 0.45
		_dash_pts.clear()
		_dash_pts.append(sc + Vector2(-hs, -hs))
		_dash_pts.append(sc + Vector2(-hs, hs))
		_dash_pts.append(sc + Vector2(hs, -hs))
		_dash_pts.append(sc + Vector2(hs, hs))
		_dash_pts.append(sc + Vector2(-hs, 0.0))
		_dash_pts.append(sc + Vector2(hs, 0.0))
		draw_multiline(_dash_pts, Color(1.0, 0.94, 0.42, 0.96), 1.4, true)

	func _draw_oriented_hull(world_xz: Vector2, hdg_deg: float, speed_kmh: float, col: Color, scale_px: float, is_selected: bool, label: String, font: Font, is_sub: bool = false) -> void:
		var sp := _world_to_screen(world_xz.x, world_xz.y)
		if sp.x < -40.0 or sp.x > size.x + 40.0 or sp.y < -40.0 or sp.y > size.y + 40.0:
			return
		var rad := deg_to_rad(hdg_deg)
		var fwd := Vector2(sin(rad), -cos(rad))
		var right := Vector2(-fwd.y, fwd.x)

		# 60-second projected COG/SOG vector proportional to speed_kmh
		if speed_kmh >= 0.8:
			var proj_m := (speed_kmh / 3.6) * 60.0
			var vec_px := maxf(14.0, proj_m * zoom_px_per_m)
			var tip_v := sp + fwd * vec_px
			_draw_dashed_line(sp + fwd * scale_px, tip_v, Color(col.r, col.g, col.b, 0.82), 1.5, 5.0, 3.0)
			draw_circle(tip_v, 2.2, col)

		if is_selected:
			draw_arc(sp, scale_px + 5.5, 0.0, TAU, 22, Color(1.0, 0.95, 0.42, 0.96), 2.0, true)

		# Oriented hull chevron / teardrop
		_arrow_pts[0] = sp + fwd * scale_px
		_arrow_pts[1] = sp + right * (scale_px * 0.62) - fwd * (scale_px * 0.65)
		_arrow_pts[2] = sp - fwd * (scale_px * 0.32 if is_sub else scale_px * 0.45)
		_arrow_pts[3] = sp - right * (scale_px * 0.62) - fwd * (scale_px * 0.65)
		for k in range(4):
			_arrow_ring[k] = _arrow_pts[k]
		_arrow_ring[4] = _arrow_pts[0]
		draw_colored_polygon(_arrow_pts, col)
		draw_polyline(_arrow_ring, Color(0.02, 0.06, 0.12, 0.96), 1.3, true)
		if is_sub:
			draw_circle(sp, 2.6, Color(0.02, 0.08, 0.14, 0.95))

		if font != null and not label.is_empty():
			var parked_ts_cluster := (not is_selected and zoom_px_per_m < 0.085 and absf(speed_kmh) < 1.8 and world_xz.distance_to(Vector2(180.0, -40.0)) < 460.0)
			var show_lbl := (not parked_ts_cluster) and (is_selected or zoom_px_per_m >= 0.030 or scale_px >= 9.0)
			if show_lbl:
				var spd_disp := CommanderTablet._clean_zero(speed_kmh)
				var lbl_txt := ("%s %d km/h" % [label, int(roundf(spd_disp))]) if (spd_disp >= 2.0 and zoom_px_per_m >= 0.05) else label
				_try_draw_label(font, sp + Vector2(scale_px + 4.0, 4.0), lbl_txt, 11, col, is_selected)

	func _draw_oriented_aircraft(world_xz: Vector2, hdg_deg: float, speed_kmh: float, col: Color, is_heli: bool, airborne: bool, is_selected: bool, label: String, font: Font, is_fighter: bool = false) -> void:
		var sp := _world_to_screen(world_xz.x, world_xz.y)
		if sp.x < -40.0 or sp.x > size.x + 40.0 or sp.y < -40.0 or sp.y > size.y + 40.0:
			return
		var min_park_zoom := 0.055 if is_fighter else 0.18
		if not airborne and zoom_px_per_m < min_park_zoom and not is_selected:
			return
		var rad := deg_to_rad(hdg_deg)
		var fwd := Vector2(sin(rad), -cos(rad))
		var right := Vector2(-fwd.y, fwd.x)
		var sz := (10.5 if airborne else 7.6) if is_fighter else (9.0 if airborne else 6.5)

		if airborne and speed_kmh >= 10.0:
			var proj_m := (speed_kmh / 3.6) * 60.0
			var vec_px := clampf(proj_m * zoom_px_per_m, 16.0, 96.0)
			_draw_dashed_line(sp + fwd * sz, sp + fwd * vec_px, Color(col.r, col.g, col.b, 0.78), 1.4 if is_fighter else 1.3, 4.0, 3.0)

		if is_selected:
			draw_arc(sp, sz + 6.0, 0.0, TAU, 22, Color(1.0, 0.95, 0.42, 0.96), 2.0, true)

		if is_fighter:
			# Sharp swept delta-wing twin-tail Flanker silhouette (vivid cyan-gold contrast over ocean, zero-alloc)
			_fighter_pts[0] = sp + fwd * (sz * 1.18)
			_fighter_pts[1] = sp + right * (sz * 0.22) + fwd * (sz * 0.40)
			_fighter_pts[2] = sp + right * (sz * 1.02) - fwd * (sz * 0.28)
			_fighter_pts[3] = sp + right * (sz * 0.34) - fwd * (sz * 0.42)
			_fighter_pts[4] = sp + right * (sz * 0.62) - fwd * (sz * 0.96)
			_fighter_pts[5] = sp - fwd * (sz * 0.70)
			_fighter_pts[6] = sp - right * (sz * 0.62) - fwd * (sz * 0.96)
			_fighter_pts[7] = sp - right * (sz * 0.34) - fwd * (sz * 0.42)
			_fighter_pts[8] = sp - right * (sz * 1.02) - fwd * (sz * 0.28)
			_fighter_pts[9] = sp - right * (sz * 0.22) + fwd * (sz * 0.40)
			for k in range(10):
				_fighter_ring[k] = _fighter_pts[k]
			_fighter_ring[10] = _fighter_pts[0]
			draw_colored_polygon(_fighter_pts, col)
			draw_polyline(_fighter_ring, Color(0.02, 0.06, 0.12, 0.96), 1.3, true)
			# Twin vertical tail fins + gold canopy contrast streak
			var accent_col := Color(1.0, 0.92, 0.38, 0.98) if col.b > 0.7 else Color(0.32, 0.96, 1.0, 0.98)
			_dash_pts.clear()
			_dash_pts.append(sp + right * (sz * 0.26) - fwd * (sz * 0.44))
			_dash_pts.append(sp + right * (sz * 0.32) - fwd * (sz * 0.92))
			_dash_pts.append(sp - right * (sz * 0.26) - fwd * (sz * 0.44))
			_dash_pts.append(sp - right * (sz * 0.32) - fwd * (sz * 0.92))
			_dash_pts.append(sp + fwd * (sz * 0.68))
			_dash_pts.append(sp + fwd * (sz * 0.18))
			draw_multiline(_dash_pts, accent_col, 1.5, true)
		elif is_heli:
			draw_circle(sp, sz * 0.65, Color(0.02, 0.08, 0.15, 0.90))
			draw_arc(sp, sz * 0.65, 0.0, TAU, 14, col, 1.4, true)
			_dash_pts.clear()
			var br := sz * 0.95
			_dash_pts.append(sp + (fwd + right).normalized() * br)
			_dash_pts.append(sp - (fwd + right).normalized() * br)
			_dash_pts.append(sp + (fwd - right).normalized() * br)
			_dash_pts.append(sp - (fwd - right).normalized() * br)
			draw_multiline(_dash_pts, col, 1.5, true)
			draw_circle(sp + fwd * (sz * 0.72), 2.0, Color(1.0, 0.96, 0.58))
		else:
			_aircraft_pts[0] = sp + fwd * sz
			_aircraft_pts[1] = sp + right * (sz * 0.95) - fwd * (sz * 0.15)
			_aircraft_pts[2] = sp + right * (sz * 0.25) - fwd * (sz * 0.35)
			_aircraft_pts[3] = sp - fwd * (sz * 0.95)
			_aircraft_pts[4] = sp - right * (sz * 0.25) - fwd * (sz * 0.35)
			_aircraft_pts[5] = sp - right * (sz * 0.95) - fwd * (sz * 0.15)
			draw_colored_polygon(_aircraft_pts, col)
			draw_polyline(_aircraft_pts, Color(0.02, 0.06, 0.12, 0.94), 1.1, true)

		if font != null and not label.is_empty():
			var show_lbl := true
			if is_fighter and not airborne and not is_selected and zoom_px_per_m < 0.085:
				show_lbl = false
			if show_lbl:
				var spd_disp := CommanderTablet._clean_zero(speed_kmh)
				var lbl_txt := ("%s %d km/h" % [label, int(roundf(spd_disp))]) if (is_fighter and airborne and spd_disp >= 2.0) else label
				_try_draw_label(font, sp + Vector2(sz + 4.0, 4.0), lbl_txt, 11, col, is_selected or (is_fighter and airborne))

	func _draw_packed_route(ship_world_xz: Vector2, route_xz: PackedVector2Array, col: Color, dash_len: float = 8.0, gap_len: float = 5.0, start_idx: int = 0) -> void:
		if route_xz.size() <= start_idx:
			return
		_dash_pts.clear()
		var prev_sc := _world_to_screen(ship_world_xz.x, ship_world_xz.y)
		for i in range(start_idx, route_xz.size()):
			var wp := route_xz[i]
			if not wp.is_finite():
				continue
			var cur_sc := _world_to_screen(wp.x, wp.y)
			_append_dashed_segment(_dash_pts, prev_sc, cur_sc, dash_len, gap_len)
			prev_sc = cur_sc
		if _dash_pts.size() >= 2:
			draw_multiline(_dash_pts, col, 2.0, true)
		var vis_rect := Rect2(Vector2(-16.0, -16.0), size + Vector2(32.0, 32.0))
		for i in range(start_idx, route_xz.size()):
			var wp := route_xz[i]
			var cur_sc := _world_to_screen(wp.x, wp.y)
			if vis_rect.has_point(cur_sc):
				var is_last := (i == route_xz.size() - 1)
				draw_circle(cur_sc, 4.2 if is_last else 2.6, col)

	func _draw_ship_route(ship_world_xz: Vector2, waypoints_v: Variant, col: Color, font: Font) -> void:
		if not (waypoints_v is Array):
			return
		var wps := waypoints_v as Array
		if wps.is_empty():
			return
		var vis_rect := Rect2(Vector2(-32.0, -32.0), size + Vector2(64.0, 64.0))
		_dash_pts.clear()
		var prev_sc := _world_to_screen(ship_world_xz.x, ship_world_xz.y)
		for raw_pt in wps:
			var w2 := _extract_vec2(raw_pt)
			if not w2.is_finite():
				continue
			var cur_sc := _world_to_screen(w2.x, w2.y)
			_append_dashed_segment(_dash_pts, prev_sc, cur_sc, 8.0, 5.0)
			prev_sc = cur_sc
		if _dash_pts.size() >= 2:
			draw_multiline(_dash_pts, Color(col.r, col.g, col.b, 0.88), 2.0, true)
		var wp_idx := 0
		for raw_pt in wps:
			var w2 := _extract_vec2(raw_pt)
			if not w2.is_finite():
				continue
			wp_idx += 1
			var cur_sc := _world_to_screen(w2.x, w2.y)
			if vis_rect.has_point(cur_sc):
				draw_circle(cur_sc, 7.0, Color(0.02, 0.07, 0.14, 0.92))
				draw_arc(cur_sc, 7.0, 0.0, TAU, 16, col, 1.6, true)
				if font != null:
					draw_string(font, cur_sc + Vector2(-3.2, 3.8), str(wp_idx), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)

	func _draw_fleet_routes(snap: Dictionary, hq179_pos: Vector2, csb_pos: Vector2, csb5_pos: Vector2, kilo_pos: Vector2, font: Font) -> void:
		# 1. Active autopilot / RTH routes directly from ships
		var active_vid := str(active_vessel_info.get("id", ""))
		if layer_navy_ships or layer_c4isr_radar or active_vid == "hq179":
			var hr_v: Variant = snap.get("hq179_active_route", null)
			if hr_v is PackedVector2Array and not (hr_v as PackedVector2Array).is_empty():
				_draw_packed_route(hq179_pos, hr_v as PackedVector2Array, Color(1.0, 0.86, 0.28, 0.88), 9.0, 4.5)
		if layer_navy_ships or layer_c4isr_radar or active_vid == "csb8002":
			var cr_v: Variant = snap.get("csb8002_active_route", null)
			if cr_v is PackedVector2Array and not (cr_v as PackedVector2Array).is_empty():
				_draw_packed_route(csb_pos, cr_v as PackedVector2Array, Color(0.28, 0.90, 1.0, 0.88), 9.0, 4.5)
		if layer_navy_ships or layer_c4isr_radar or active_vid == "csb8005":
			var cr5_v: Variant = snap.get("csb8005_active_route", null)
			if cr5_v is PackedVector2Array and not (cr5_v as PackedVector2Array).is_empty():
				_draw_packed_route(csb5_pos, cr5_v as PackedVector2Array, Color(1.0, 0.56, 0.24, 0.88), 9.0, 4.5)
		if layer_navy_ships or layer_c4isr_radar or active_vid == "kilo636":
			var sr_v: Variant = snap.get("ssn189_active_route", null)
			if sr_v is PackedVector2Array and not (sr_v as PackedVector2Array).is_empty():
				_draw_packed_route(kilo_pos, sr_v as PackedVector2Array, Color(0.26, 0.98, 0.72, 0.88), 9.0, 4.5)

		# 2. FleetCommandManager multi-waypoint routes
		var fw_v: Variant = snap.get("fleet_waypoints", null)
		if not (fw_v is Dictionary) or (fw_v as Dictionary).is_empty():
			var fcm := _get_fleet_cmd()
			if fcm != null and fcm.has_method("get_fleet_command_state"):
				var st_v: Variant = fcm.call("get_fleet_command_state")
				if st_v is Dictionary:
					var st := st_v as Dictionary
					fw_v = st.get("fleet_waypoints", st.get("waypoints", null))
		if not (fw_v is Dictionary):
			return
		var fw := fw_v as Dictionary
		if fw.has("hq179"):
			_draw_ship_route(hq179_pos, fw["hq179"], ROUTE_COLOR_HQ179, font)
		if fw.has("csb8002"):
			_draw_ship_route(csb_pos, fw["csb8002"], ROUTE_COLOR_CSB8002, font)
		if fw.has("csb8005"):
			_draw_ship_route(csb5_pos, fw["csb8005"], ROUTE_COLOR_CSB8005, font)
		if fw.has("kilo636"):
			_draw_ship_route(kilo_pos, fw["kilo636"], ROUTE_COLOR_KILO636, font)
		elif fw.has("ssn189"):
			_draw_ship_route(kilo_pos, fw["ssn189"], ROUTE_COLOR_KILO636, font)

	func _draw_exercise_zone(bda: Dictionary, font: Font) -> void:
		if bda.is_empty() or not bool(bda.get("active", false)):
			return
		var zc := _extract_vec2(bda.get("zone_center_xz", Vector2.ZERO))
		if not zc.is_finite():
			return
		var z_rad_m := maxf(80.0, float(bda.get("zone_radius_m", 600.0)))
		var z_sc := _world_to_screen(zc.x, zc.y)
		var r_px := maxf(14.0, z_rad_m * zoom_px_per_m)
		if z_sc.x + r_px < -32.0 or z_sc.x - r_px > size.x + 32.0 or z_sc.y + r_px < -32.0 or z_sc.y - r_px > size.y + 32.0:
			return
		draw_circle(z_sc, r_px, Color(1.0, 0.28, 0.16, 0.08))
		_draw_dashed_circle(z_sc, r_px, Color(1.0, 0.44, 0.20, 0.90), 2.0, 32)
		if font != null:
			var z_lbl := str(bda.get("scenario_label", "VÙNG TẬP TRẬN"))
			var lbl_pos := Vector2(clampf(z_sc.x - 48.0, 6.0, maxf(6.0, size.x - 140.0)), clampf(z_sc.y - r_px - 6.0, 48.0, size.y - 8.0))
			_try_draw_label(font, lbl_pos, "TẬP TRẬN: %s" % z_lbl, 11, Color(1.0, 0.62, 0.34, 0.96), true)

	func _draw_exercise_targets(bda: Dictionary, font: Font) -> void:
		if bda.is_empty() or not bool(bda.get("active", false)):
			return
		var targets_v: Variant = bda.get("targets", null)
		if not (targets_v is Array):
			return
		var vis_rect := Rect2(Vector2(-24.0, -24.0), size + Vector2(48.0, 48.0))
		for t_item in (targets_v as Array):
			if not (t_item is Dictionary):
				continue
			var td := t_item as Dictionary
			if not bool(td.get("alive", true)):
				continue
			var tpos := _extract_vec2(td.get("pos", Vector3.ZERO))
			if not tpos.is_finite():
				continue
			var tsp := _world_to_screen(tpos.x, tpos.y)
			if not vis_rect.has_point(tsp):
				continue
			var kind := str(td.get("kind", "SEA")).to_upper()
			if kind == "AIR":
				var r := 7.5
				_tri_pts[0] = tsp + Vector2(0.0, -r)
				_tri_pts[1] = tsp + Vector2(r * 0.90, r * 0.72)
				_tri_pts[2] = tsp + Vector2(-r * 0.90, r * 0.72)
				_tri_ring[0] = _tri_pts[0]
				_tri_ring[1] = _tri_pts[1]
				_tri_ring[2] = _tri_pts[2]
				_tri_ring[3] = _tri_pts[0]
				draw_colored_polygon(_tri_pts, Color(0.96, 0.20, 0.16, 0.92))
				draw_polyline(_tri_ring, Color(1.0, 0.80, 0.56, 0.98), 1.4, true)
			elif kind == "SEA":
				var r := 7.2
				_diamond_pts[0] = tsp + Vector2(0.0, -r)
				_diamond_pts[1] = tsp + Vector2(r, 0.0)
				_diamond_pts[2] = tsp + Vector2(0.0, r)
				_diamond_pts[3] = tsp + Vector2(-r, 0.0)
				for k in range(4):
					_diamond_ring[k] = _diamond_pts[k]
				_diamond_ring[4] = _diamond_pts[0]
				draw_colored_polygon(_diamond_pts, Color(0.95, 0.22, 0.18, 0.92))
				draw_polyline(_diamond_ring, Color(1.0, 0.80, 0.46, 0.98), 1.4, true)
			else:
				var hs := 5.5
				var sq := Rect2(tsp - Vector2(hs, hs), Vector2(hs * 2.0, hs * 2.0))
				draw_rect(sq, Color(0.92, 0.18, 0.14, 0.86))
				draw_rect(sq, Color(1.0, 0.82, 0.48, 0.98), false, 1.4)
				_dash_pts.clear()
				_dash_pts.append(tsp + Vector2(-hs - 3.5, 0.0))
				_dash_pts.append(tsp + Vector2(hs + 3.5, 0.0))
				_dash_pts.append(tsp + Vector2(0.0, -hs - 3.5))
				_dash_pts.append(tsp + Vector2(0.0, hs + 3.5))
				draw_multiline(_dash_pts, Color(1.0, 0.54, 0.34, 0.96), 1.3, true)
			if font != null and zoom_px_per_m >= 0.032:
				var tname := str(td.get("name", td.get("id", "")))
				if not tname.is_empty():
					_try_draw_label(font, tsp + Vector2(10.0, 4.0), tname, 11, Color(1.0, 0.72, 0.58, 0.95))

	func _draw_ruler_overlay(font: Font) -> void:
		if not tool_ruler_ab or not ruler_has_a:
			return
		var sc_a := _world_to_screen(ruler_a_world.x, ruler_a_world.y)
		draw_circle(sc_a, 6.0, Color(0.02, 0.08, 0.16, 0.92))
		draw_arc(sc_a, 6.0, 0.0, TAU, 16, Color(0.28, 0.96, 1.0, 0.98), 2.0, true)
		if font != null:
			draw_string(font, sc_a + Vector2(-3.5, 4.0), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.28, 0.96, 1.0))
		if not ruler_has_b:
			return
		var sc_b := _world_to_screen(ruler_b_world.x, ruler_b_world.y)
		_draw_dashed_line(sc_a, sc_b, Color(0.24, 0.96, 1.0, 0.94), 2.2, 8.0, 5.0)
		draw_circle(sc_b, 6.0, Color(0.02, 0.08, 0.16, 0.92))
		draw_arc(sc_b, 6.0, 0.0, TAU, 16, Color(1.0, 0.88, 0.36, 0.98), 2.0, true)
		if font != null:
			draw_string(font, sc_b + Vector2(-3.5, 4.0), "B", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.88, 0.36))
			var diff := ruler_b_world - ruler_a_world
			var dist_m := diff.length()
			var brg := int(roundf(fposmod(rad_to_deg(atan2(diff.x, -diff.y)), 360.0))) % 360
			var depth_b := CommanderTablet._clean_zero(OceanPhysics.sample_seabed_depth(ruler_b_world.x, ruler_b_world.y) if OceanPhysics != null else 0.0)
			var spd_kmh := CommanderTablet._clean_zero(float(active_vessel_info.get("speed_kmh", 0.0)))
			if spd_kmh < 2.0:
				spd_kmh = maxf(26.0, float(active_vessel_info.get("max_speed_kmh", 30.0)) * 0.65)
			var eta_sec := dist_m / maxf(0.5, spd_kmh / 3.6)
			var eta_str := ("%dp %02ds" % [int(eta_sec) / 60, int(eta_sec) % 60]) if eta_sec < 3600.0 else ("%.1fg" % (eta_sec / 3600.0))
			var line1 := "%s | BRG %03d°" % [CommanderTablet._format_metric_dist(dist_m), brg]
			var line2 := "Sâu B: %.1f m | ETA %s (%d km/h)" % [depth_b, eta_str, int(roundf(spd_kmh))]
			var box_w := maxf(float(line1.length()), float(line2.length())) * 6.4 + 16.0
			var box_h := 36.0
			var mid := (sc_a + sc_b) * 0.5 + Vector2(-box_w * 0.5, -box_h - 8.0)
			mid.x = clampf(mid.x, 8.0, maxf(8.0, size.x - box_w - 8.0))
			mid.y = clampf(mid.y, 48.0, maxf(48.0, size.y - box_h - 12.0))
			var box_r := Rect2(mid, Vector2(box_w, box_h))
			draw_rect(box_r, Color(0.02, 0.07, 0.14, 0.92))
			draw_rect(box_r, Color(0.28, 0.94, 1.0, 0.88), false, 1.4)
			draw_string(font, mid + Vector2(8.0, 14.0), line1, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.38, 0.98, 1.0))
			draw_string(font, mid + Vector2(8.0, 29.0), line2, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.92, 0.56))

	func _draw_compass_scale_weather(font: Font) -> void:
		if font == null or size.x < 180.0 or size.y < 120.0:
			return
		var lift := bottom_hud_lift_px
		var base_y := size.y - 10.0 - lift
		var box_h := 44.0
		var box_y := maxf(52.0, base_y - box_h)

		# Pick clean dynamic metric scale step from SCALE_BAR_STEPS
		var best_step := 250.0
		var best_err := 1e9
		for st in SCALE_BAR_STEPS:
			var px := st * zoom_px_per_m
			var err := absf(px - 88.0)
			if px >= 36.0 and px <= 165.0 and err < best_err:
				best_err = err
				best_step = st
		if best_err >= 1e8:
			best_step = 2000.0 if (2000.0 * zoom_px_per_m < 36.0) else 50.0
		var bar_px := clampf(best_step * zoom_px_per_m, 34.0, 155.0)
		var step_lbl := ("%d km" % int(roundf(best_step * 0.001))) if best_step >= 1000.0 else ("%d m" % int(best_step))

		# Live Wind / Wave readout directly from GameState
		var wind_deg := 45
		var wind_kmh := 24
		var wind_bf := 4
		var wave_m := 1.3
		if GameState != null:
			wind_deg = int(roundf(fposmod(GameState.wind_from_deg, 360.0))) % 360
			wind_kmh = int(roundf(maxf(0.0, GameState.wind_speed_kmh)))
			wind_bf = clampi(GameState.wind_beaufort_level, 0, 12)
			wave_m = CommanderTablet._clean_zero(GameState.get_display_wave_height_m())
		var wx_txt := "Gió %03d° · %d km/h (C%d) | Sóng %.1fm" % [wind_deg, wind_kmh, wind_bf, wave_m]
		var content_w := maxf(bar_px + 54.0, float(wx_txt.length()) * 6.0 + 48.0)
		var pill_r := Rect2(Vector2(8.0, box_y), Vector2(minf(content_w, size.x - 70.0), box_h))
		draw_rect(pill_r, Color(0.02, 0.06, 0.13, 0.82))
		draw_rect(pill_r, Color(0.28, 0.72, 0.88, 0.50), false, 1.0)

		# Mini North Compass Rose
		var cc := Vector2(26.0, box_y + 25.0)
		draw_arc(cc, 10.5, 0.0, TAU, 20, Color(0.36, 0.84, 0.98, 0.76), 1.2, true)
		_tri_pts[0] = cc + Vector2(0.0, -8.5)
		_tri_pts[1] = cc + Vector2(3.2, 1.0)
		_tri_pts[2] = cc + Vector2(-3.2, 1.0)
		draw_colored_polygon(_tri_pts, Color(1.0, 0.36, 0.28, 0.96))
		_tri_pts[0] = cc + Vector2(0.0, 8.0)
		_tri_pts[1] = cc + Vector2(2.8, 1.0)
		_tri_pts[2] = cc + Vector2(-2.8, 1.0)
		draw_colored_polygon(_tri_pts, Color(0.76, 0.88, 0.96, 0.75))
		draw_string(font, cc + Vector2(-3.5, -12.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.92, 0.44))

		# Dynamic Scale Bar
		var sx0 := 46.0
		var sy0 := box_y + 15.0
		var half_bar := bar_px * 0.5
		draw_rect(Rect2(sx0, sy0 - 2.0, half_bar, 4.0), Color(0.88, 0.96, 1.0, 0.92))
		draw_rect(Rect2(sx0 + half_bar, sy0 - 2.0, half_bar, 4.0), Color(0.18, 0.66, 0.86, 0.92))
		draw_rect(Rect2(sx0, sy0 - 2.0, bar_px, 4.0), Color(0.02, 0.06, 0.12, 0.95), false, 1.0)
		draw_string(font, Vector2(sx0 + bar_px + 6.0, sy0 + 4.0), step_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.92, 0.98, 1.0))

		# Weather Readout
		draw_string(font, Vector2(sx0, box_y + 36.0), wx_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.74, 0.92, 0.98))

	func _draw() -> void:
		_sync_screen_cache_if_needed()
		_placed_label_rects.clear()
		var font := ThemeDB.fallback_font
		var vis_rect := Rect2(Vector2(-36.0, -36.0), size + Vector2(72.0, 72.0))

		# 0. Deep South China Sea Background
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.018, 0.078, 0.155))

		# 0B. Batched Lat/Lon Nautical Grid (1 draw_multiline call!)
		var step_m := 1000.0 if zoom_px_per_m < 0.06 else (500.0 if zoom_px_per_m < 0.20 else 100.0)
		var tl := _screen_to_world(Vector2.ZERO)
		var br := _screen_to_world(size)
		_grid_pts.clear()
		var gx: float = floorf(tl.x / step_m) * step_m
		while gx <= br.x:
			var sx := _world_to_screen(gx, 0.0).x
			_grid_pts.append(Vector2(sx, 0.0))
			_grid_pts.append(Vector2(sx, size.y))
			gx += step_m
		var gz: float = floorf(tl.y / step_m) * step_m
		while gz <= br.y:
			var sy := _world_to_screen(0.0, gz).y
			_grid_pts.append(Vector2(0.0, sy))
			_grid_pts.append(Vector2(size.x, sy))
			gz += step_m
		if _grid_pts.size() >= 2:
			draw_multiline(_grid_pts, Color(0.10, 0.34, 0.48, 0.22), 1.0, false)

		# 1. Bathymetry Shelves, Reef, DK1 Shelf, Dai Hung Shelf, Abyssal Trench 250m & Safe Lanes
		if layer_bathymetry_routes:
			# Truong Sa Lon continental shelf + 1.12x turquoise reef shelf
			if _static_world_built and _ts_outer_shelf_sc.size() >= 3:
				draw_colored_polygon(_ts_outer_shelf_sc, Color(0.05, 0.26, 0.38, 0.34))
				draw_colored_polygon(_ts_shelf_sc, Color(0.10, 0.56, 0.62, 0.42))
			# 6 Satellite Island shallow turquoise reef shelves
			for ispec in SAT_ISLANDS_SPEC:
				var ic: Vector2 = ispec["center"] as Vector2
				_draw_island_ellipse(ic, float(ispec["shelf_x"]), float(ispec["shelf_z"]), Color(0.10, 0.54, 0.60, 0.30), Color(0.18, 0.72, 0.78, 0.35), 9.0)
			# Shallow Coral Reef (-1275, -1515) 4.5m red/turquoise shoal
			var reef_sc := _world_to_screen(-1275.0, -1515.0)
			var reef_r := maxf(8.0, 120.0 * zoom_px_per_m)
			if vis_rect.grow(reef_r).has_point(reef_sc):
				draw_circle(reef_sc, reef_r, Color(0.14, 0.72, 0.74, 0.34))
				draw_circle(reef_sc, reef_r * 0.52, Color(0.88, 0.28, 0.24, 0.30))
				_draw_dashed_circle(reef_sc, reef_r, Color(1.0, 0.44, 0.34, 0.72), 1.3, 20)
				if font != null and zoom_px_per_m >= 0.025:
					_try_draw_label(font, reef_sc + Vector2(reef_r + 4.0, 4.0), "Rạn San Hô (4.5m)", 10, Color(0.42, 0.96, 0.92))
			# DK1/15 Continental Shelf (1555, 1315) 24-38m
			var dk_sc := _world_to_screen(1555.0, 1315.0)
			var dk_shelf_r := maxf(10.0, 210.0 * zoom_px_per_m)
			if vis_rect.grow(dk_shelf_r).has_point(dk_sc):
				draw_circle(dk_sc, dk_shelf_r, Color(0.08, 0.42, 0.52, 0.26))
				draw_arc(dk_sc, dk_shelf_r, 0.0, TAU, 24, Color(0.24, 0.74, 0.84, 0.42), 1.1, true)
			# Dai Hung-TS & FSO Shelf (220, 2620)-(550, 2710) 64-72m
			if _dai_hung_shelf_sc.size() >= 3:
				draw_colored_polygon(_dai_hung_shelf_sc, Color(0.06, 0.34, 0.46, 0.26))
			# Deep Trench 250m (2260, -2500) dark bathymetric contours
			var ab_sc := _world_to_screen(2260.0, -2500.0)
			var ab_r := maxf(10.0, 260.0 * zoom_px_per_m)
			if vis_rect.grow(ab_r).has_point(ab_sc):
				draw_circle(ab_sc, ab_r, Color(0.01, 0.03, 0.09, 0.56))
				draw_circle(ab_sc, ab_r * 0.56, Color(0.05, 0.02, 0.14, 0.68))
				draw_arc(ab_sc, ab_r, 0.0, TAU, 24, Color(0.56, 0.40, 0.84, 0.48), 1.1, true)
				draw_arc(ab_sc, ab_r * 0.56, 0.0, TAU, 20, Color(0.76, 0.50, 0.98, 0.62), 1.2, true)
				if font != null and zoom_px_per_m >= 0.025:
					_try_draw_label(font, ab_sc + Vector2(ab_r * 0.62, 4.0), "Vực 250m", 10, Color(0.84, 0.60, 1.0))
			# Safe offshore transit lanes (batched 1 draw_multiline!)
			_dash_pts.clear()
			var p_harbor := _world_to_screen(220.0, 220.0)
			var p_dk1 := _world_to_screen(1510.0, 1315.0)
			var p_rig := _world_to_screen(170.0, 2620.0)
			_append_dashed_segment(_dash_pts, p_harbor, p_dk1, 7.0, 7.0)
			_append_dashed_segment(_dash_pts, p_harbor, p_rig, 7.0, 7.0)
			if _dash_pts.size() >= 2:
				draw_multiline(_dash_pts, Color(0.24, 0.78, 0.84, 0.24), 1.3, true)

		# 1B. Mainland Direction Strip (Cam Ranh / Khanh Hoa, NW ~305 deg) at archipelago zoom (< 0.14)
		if zoom_px_per_m < 0.14:
			if _mainland_coast_sc.size() >= 3:
				draw_colored_polygon(_mainland_coast_sc, Color(0.18, 0.34, 0.24, 0.86))
				draw_polyline(_mainland_ring_sc, Color(0.82, 0.78, 0.58, 0.82), 1.6, true)
			# Supply sea lane from Cam Ranh straight into Mainland Passenger Pier
			_dash_pts.clear()
			for i in range(_mainland_lane_world.size() - 1):
				var la := _world_to_screen(_mainland_lane_world[i].x, _mainland_lane_world[i].y)
				var lb := _world_to_screen(_mainland_lane_world[i + 1].x, _mainland_lane_world[i + 1].y)
				_append_dashed_segment(_dash_pts, la, lb, 8.0, 6.0)
			if _dash_pts.size() >= 2:
				draw_multiline(_dash_pts, Color(0.28, 0.90, 0.94, 0.56), 1.7, true)
			if font != null:
				var ml_sc := _world_to_screen(-3220.0, -1980.0)
				var lbl_x := clampf(ml_sc.x, 12.0, maxf(12.0, size.x - 320.0))
				var lbl_y := clampf(ml_sc.y, 58.0, maxf(58.0, size.y - 68.0))
				_try_draw_label(font, Vector2(lbl_x, lbl_y), "HƯỚNG ĐẤT LIỀN · CAM RANH / KHÁNH HÒA (Vùng 4 HQ · ~460 km)", 11, Color(0.76, 0.96, 0.88), true)

		# 2. Truong Sa Lon Island (Cached 48-vert Coastline + Runway + Helipads + Plaza + P-B Garden + Oil HQ + Lighthouse)
		if _static_world_built and _ts_coast_sc.size() >= 3:
			draw_colored_polygon(_ts_coast_sc, Color(0.18, 0.48, 0.26, 0.90))
			draw_polyline(_ts_coast_ring_sc, Color(0.86, 0.80, 0.58, 0.90), 1.8, true)

		# Runway 09/27 X[-170..170], Z[-338..-314] + centerline + QRA Lot P-I Apron & North Taxiway
		_draw_world_rect(RUNWAY_RECT, Color(0.24, 0.28, 0.32, 0.94), Color(0.84, 0.88, 0.92, 0.86), 1.2, 3.0)
		var rwy_a := _world_to_screen(-164.0, -326.0)
		var rwy_b := _world_to_screen(164.0, -326.0)
		_draw_dashed_line(rwy_a, rwy_b, Color(0.96, 0.98, 1.0, 0.88), maxf(1.0, 1.8 * zoom_px_per_m), 7.0, 5.0)
		if font != null and zoom_px_per_m >= 0.36:
			draw_string(font, _world_to_screen(-166.0, -322.0), "09", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.98, 1.0, 0.90))
			draw_string(font, _world_to_screen(150.0, -322.0), "27", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.95, 0.98, 1.0, 0.90))

		if zoom_px_per_m >= 0.055:
			_draw_world_rect(QRA_TAXIWAY_RECT, Color(0.26, 0.30, 0.34, 0.94), Color(0.96, 0.84, 0.28, 0.78), 1.0, 2.0)
			_draw_dashed_line(_world_to_screen(60.0, -360.5), _world_to_screen(60.0, -338.0), Color(1.0, 0.88, 0.26, 0.88), maxf(1.0, 1.4 * zoom_px_per_m), 4.0, 3.0)
			_draw_world_rect(QRA_APRON_RECT, Color(0.28, 0.33, 0.38, 0.95), Color(1.0, 0.86, 0.24, 0.94), 1.4, 3.0)
			if font != null and zoom_px_per_m >= 0.36:
				draw_string(font, _world_to_screen(34.0, -382.0), "QRA P-I", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.90, 0.36, 0.92))

		if zoom_px_per_m >= 0.08:
			# Central Square, Plot P-B Vegetable Garden, Oil & Gas HQ
			_draw_world_rect(PLAZA_RECT, Color(0.68, 0.64, 0.54, 0.58), Color(0.94, 0.86, 0.62, 0.72), 1.1)
			_draw_world_rect(GARDEN_RECT, Color(0.16, 0.66, 0.28, 0.82), Color(0.46, 0.96, 0.52, 0.86), 1.1)
			if zoom_px_per_m >= 0.35:
				_dash_pts.clear()
				for gx_row in range(1, 4):
					var gz_r := GARDEN_RECT.position.y + float(gx_row) * (GARDEN_RECT.size.y * 0.25)
					_dash_pts.append(_world_to_screen(GARDEN_RECT.position.x + 2.0, gz_r))
					_dash_pts.append(_world_to_screen(GARDEN_RECT.position.x + GARDEN_RECT.size.x - 2.0, gz_r))
				draw_multiline(_dash_pts, Color(0.66, 1.0, 0.62, 0.65), 1.1, false)
			_draw_world_rect(OIL_HQ_RECT, Color(0.84, 0.52, 0.18, 0.78), Color(1.0, 0.78, 0.36, 0.88), 1.2)
			# 2 Helipads H1 (128, -266) & H2 (156, -266)
			_draw_helipad_h(Vector2(128.0, -266.0), 10.5, Color(0.96, 0.82, 0.32, 0.90))
			_draw_helipad_h(Vector2(156.0, -266.0), 10.5, Color(0.36, 0.94, 1.0, 0.90))

		# Lighthouse 30m at (216, -138) with animated rotating golden beam cone
		var lh_sc := _world_to_screen(216.0, -138.0)
		if zoom_px_per_m >= 0.055 and vis_rect.has_point(lh_sc):
			var beam_ang := fmod(float(Time.get_ticks_msec()) * 0.0011, TAU)
			var beam_len := clampf(56.0 * zoom_px_per_m, 14.0, 48.0)
			_tri_pts[0] = lh_sc
			_tri_pts[1] = lh_sc + Vector2(cos(beam_ang - 0.22), sin(beam_ang - 0.22)) * beam_len
			_tri_pts[2] = lh_sc + Vector2(cos(beam_ang + 0.22), sin(beam_ang + 0.22)) * beam_len
			draw_colored_polygon(_tri_pts, Color(1.0, 0.90, 0.36, 0.26))
			var tower_r := maxf(3.0, 4.2 * zoom_px_per_m)
			draw_circle(lh_sc, tower_r + 3.0, Color(1.0, 0.88, 0.32, 0.22))
			draw_circle(lh_sc, tower_r, Color(0.98, 0.96, 0.90, 0.96))
			draw_arc(lh_sc, tower_r, 0.0, TAU, 16, Color(0.90, 0.24, 0.22, 0.96), 1.4, true)

		# 2B. ALL 3 Pier Clusters (zoom >= 0.055, cached world Rect2)
		if zoom_px_per_m >= 0.055:
			# Cluster 3: Au Tau Ngu Dan (dredged basin + seawalls + central finger + Red/Green gate lights)
			_draw_world_rect(FISHING_BASIN_RECT, Color(0.03, 0.20, 0.32, 0.86), Color(0.24, 0.68, 0.82, 0.45), 1.0)
			for wr in FISHING_WALL_RECTS:
				_draw_world_rect(wr, Color(0.58, 0.63, 0.68, 0.92), Color(0.80, 0.86, 0.90, 0.72), 1.0)
			var g_red := _world_to_screen(-285.0, -94.0)
			var g_grn := _world_to_screen(-285.0, -62.0)
			if vis_rect.has_point(g_red):
				draw_circle(g_red, maxf(2.4, 2.8 * zoom_px_per_m), Color(1.0, 0.24, 0.22, 0.96))
			if vis_rect.has_point(g_grn):
				draw_circle(g_grn, maxf(2.4, 2.8 * zoom_px_per_m), Color(0.24, 0.98, 0.52, 0.96))

			# Cluster 2: Cang Don Tau Dat Lien (Mainland Passenger Pier + Express Pontoon + Apron + West Causeway)
			for wr in MAINLAND_PIER_RECTS:
				_draw_world_rect(wr, Color(0.64, 0.70, 0.76, 0.94), Color(0.42, 0.90, 0.98, 0.80), 1.1)
			_draw_world_rect(MAINLAND_PONTOON_RECT, Color(0.32, 0.68, 0.78, 0.94), Color(0.66, 0.96, 1.0, 0.92), 1.2)

			# Cluster 1: Quan Cang Nam (Main Pier 1, Link, Fingers 2/3, Zone B, Drydock, Breakwater, Trestle, HQ-179 Pier)
			for wr in NAVAL_PIER_RECTS:
				_draw_world_rect(wr, Color(0.64, 0.70, 0.76, 0.92), Color(0.86, 0.92, 0.96, 0.72), 1.1)
			_draw_world_rect(NAVAL_DRYDOCK_RECT, Color(0.42, 0.48, 0.54, 0.94), Color(1.0, 0.84, 0.36, 0.86), 1.2)
			_draw_world_rect(NAVAL_HQ179_PIER_RECT, Color(0.70, 0.76, 0.82, 0.94), Color(0.98, 0.86, 0.38, 0.90), 1.4)
			var bcn1 := _world_to_screen(324.0, 117.0)
			var bcn2 := _world_to_screen(411.0, 148.5)
			if vis_rect.has_point(bcn1):
				draw_circle(bcn1, maxf(2.2, 2.6 * zoom_px_per_m), Color(0.24, 0.98, 0.54, 0.96))
			if vis_rect.has_point(bcn2):
				draw_circle(bcn2, maxf(2.2, 2.6 * zoom_px_per_m), Color(0.24, 0.98, 0.54, 0.96))

		# 3. Six Offshore Satellite Islands + DK1/15 + Dai Hung-TS / SPM / FSO
		for ispec in SAT_ISLANDS_SPEC:
			var ic: Vector2 = ispec["center"] as Vector2
			if bool(ispec["lagoon"]):
				# Dao Da Tay coral lagoon 159x113 m
				_draw_island_ellipse(ic, 159.0, 113.0, Color(0.16, 0.78, 0.76, 0.38), Color(0.28, 0.90, 0.88, 0.56), 9.5)
			_draw_island_ellipse(ic, float(ispec["rx"]), float(ispec["rz"]), ispec["fill"] as Color, ispec["out"] as Color, float(ispec["min_rx"]))
			if bool(ispec["peak"]):
				# Dao Da Lon firing range ridge peak
				_draw_island_ellipse(Vector2(2868.0, -2465.0), 92.0, 62.0, Color(0.50, 0.44, 0.30, 0.72), Color(1.0, 0.74, 0.40, 0.65), 4.5)
			var isc := _world_to_screen(ic.x, ic.y)
			if vis_rect.has_point(isc):
				if bool(ispec["lighthouse"]):
					var lh_tex := _get_cached_icon("lighthouse")
					if lh_tex != null:
						draw_texture_rect(lh_tex, Rect2(isc - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), false, Color(1.0, 0.92, 0.42))
				if font != null:
					var rx_off := maxf(float(ispec["min_rx"]), float(ispec["rx"]) * zoom_px_per_m) + 5.0
					_try_draw_label(font, isc + Vector2(rx_off, 4.0), str(ispec["name"]), 11, Color(0.92, 0.98, 0.94))

		# DK1/15 Offshore Rig with Helipad H
		var dk1_sc := _world_to_screen(1555.0, 1315.0)
		if vis_rect.has_point(dk1_sc):
			_draw_helipad_h(Vector2(1555.0, 1315.0), 16.0, Color(1.0, 0.78, 0.24, 0.95))
			if font != null:
				_try_draw_label(font, dk1_sc + Vector2(12.0, 4.0), "Nhà Giàn DK1/15", 11, Color(1.0, 0.84, 0.36))

		# Offshore Oil & Gas Complex (Dai Hung-TS, SPM, FSO, subsea pipeline, 500m ring, live flare)
		var rig_sc := _world_to_screen(220.0, 2620.0)
		var spm_sc := _world_to_screen(475.0, 2690.0)
		var fso_sc := _world_to_screen(550.0, 2710.0)
		var oil_vis := Rect2(Vector2(-48.0, -48.0), size + Vector2(96.0, 96.0))
		if oil_vis.has_point(rig_sc) or oil_vis.has_point(fso_sc):
			_draw_dashed_line(rig_sc, spm_sc, Color(1.0, 0.68, 0.24, 0.72), 1.6, 6.0, 4.0)
			_draw_dashed_line(spm_sc, fso_sc, Color(0.46, 0.88, 1.0, 0.72), 1.6, 5.0, 4.0)
			if oil_vis.has_point(spm_sc):
				draw_circle(spm_sc, 3.4, Color(1.0, 0.84, 0.26, 0.95))
			var safety_r := 500.0 * zoom_px_per_m
			if safety_r >= 10.0 and oil_vis.has_point(rig_sc):
				_draw_dashed_circle(rig_sc, safety_r, Color(1.0, 0.56, 0.22, 0.38), 1.2, 24)
			if oil_vis.has_point(rig_sc):
				var rsq := Rect2(rig_sc - Vector2(6.5, 6.5), Vector2(13.0, 13.0))
				draw_rect(rsq, Color(0.92, 0.48, 0.16, 0.92))
				draw_rect(rsq, Color(1.0, 0.88, 0.42, 0.96), false, 1.5)
				if font != null:
					_try_draw_label(font, rig_sc + Vector2(12.0, 4.0), "Giàn ĐẠI HÙNG-TS", 11, Color(1.0, 0.72, 0.34))
			if oil_vis.has_point(fso_sc):
				var fsq := Rect2(fso_sc - Vector2(7.0, 3.5), Vector2(14.0, 7.0))
				draw_rect(fsq, Color(0.88, 0.62, 0.24, 0.92))
				draw_rect(fsq, Color(1.0, 0.90, 0.56, 0.94), false, 1.2)
				if font != null:
					_try_draw_label(font, fso_sc + Vector2(11.0, 4.0), "FSO Trường Sa-01", 10, Color(0.98, 0.78, 0.42))
			var oil_mgr := _get_oil_mgr()
			var flare_lit_now := true
			var blowout_now := false
			var esd_now := false
			if oil_mgr != null:
				esd_now = bool(oil_mgr.get("esd_active")) or bool(oil_mgr.get("rig_evacuated"))
				blowout_now = bool(oil_mgr.get("blowout_alert_active"))
				flare_lit_now = bool(oil_mgr.get("flare_lit")) and not esd_now
			var flare_sc := _world_to_screen(258.0, 2646.0) if zoom_px_per_m >= 0.24 else (rig_sc + Vector2(9.5, -8.5))
			if oil_vis.has_point(flare_sc):
				if blowout_now:
					draw_circle(flare_sc, 8.5, Color(1.0, 0.22, 0.14, 0.34))
					draw_circle(flare_sc, 4.5, Color(1.0, 0.34, 0.18, 0.98))
				elif flare_lit_now:
					draw_circle(flare_sc, 6.2, Color(1.0, 0.62, 0.14, 0.28))
					draw_circle(flare_sc, 3.2, Color(1.0, 0.78, 0.24, 0.98))
				else:
					draw_circle(flare_sc, 3.2, Color(0.38, 0.46, 0.54, 0.92))

		# 4. Snapshot + C4ISR Radar Rings + Exercise Zone + Routes
		var snap: Dictionary = IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
		var hq179_pos := _to_xz(snap.get("hq179_pos"), Vector2(433.0, 65.0))
		var csb_pos := _to_xz(snap.get("csb8002_pos"), Vector2(236.5, 58.0))
		var csb5_pos := _to_xz(snap.get("csb8005_pos"), Vector2(199.5, 58.0))
		var kilo_pos := _to_xz(snap.get("ssn189_pos"), GameState.sub_pos if GameState != null else Vector2(133.5, 58.0))
		var cq01_pos := _to_xz(snap.get("cq01_pos"), GameState.aux_pos if GameState != null else Vector2(106.0, -17.6))

		if layer_c4isr_radar:
			var isl_sc := _world_to_screen(0.0, -240.0)
			_draw_dashed_circle(isl_sc, 2250.0 * zoom_px_per_m, Color(0.28, 0.88, 1.0, 0.46), 1.4, 48)
			_draw_dashed_circle(isl_sc, 3100.0 * zoom_px_per_m, Color(0.24, 0.74, 0.96, 0.30), 1.2, 56)
			_draw_dashed_circle(_world_to_screen(hq179_pos.x, hq179_pos.y), 3600.0 * zoom_px_per_m, Color(1.0, 0.86, 0.34, 0.36), 1.3, 56)
			if bool(snap.get("c295_aewc_airborne", false)):
				var aewc_xz := _to_xz(snap.get("c295_aewc_pos"), Vector2(142.0, -296.0))
				_draw_dashed_circle(_world_to_screen(aewc_xz.x, aewc_xz.y), 4500.0 * zoom_px_per_m, Color(0.28, 0.98, 0.72, 0.42), 1.4, 64)
			if bool(snap.get("su30_1_airborne", false)):
				var su1_xz := _to_xz(snap.get("su30_1_pos"), Vector2(43.0, -378.0))
				_draw_dashed_circle(_world_to_screen(su1_xz.x, su1_xz.y), 4000.0 * zoom_px_per_m, Color(0.28, 0.94, 1.0, 0.30), 1.2, 56)
			if bool(snap.get("su30_2_airborne", false)):
				var su2_xz := _to_xz(snap.get("su30_2_pos"), Vector2(77.0, -378.0))
				_draw_dashed_circle(_world_to_screen(su2_xz.x, su2_xz.y), 4000.0 * zoom_px_per_m, Color(0.28, 0.94, 1.0, 0.30), 1.2, 56)

		# 4B. Active CAP / Patrol Mission Sector Dashed Circles (zero-alloc)
		var patrol_ov_v: Variant = snap.get("active_patrol_sectors", null)
		if not (patrol_ov_v is Array) or (patrol_ov_v as Array).is_empty():
			var pm_n := _get_patrol_mgr()
			if pm_n != null and pm_n.has_method("get_active_sector_overlays"):
				patrol_ov_v = pm_n.call("get_active_sector_overlays")
		var has_active_patrol := (patrol_ov_v is Array) and not (patrol_ov_v as Array).is_empty()
		if has_active_patrol and (layer_aviation or layer_c4isr_radar or active_preset != "minimal"):
			for ov_item in (patrol_ov_v as Array):
				if not (ov_item is Dictionary):
					continue
				var ov := ov_item as Dictionary
				var ov_c := _extract_vec2(ov.get("center", Vector2.ZERO))
				if not ov_c.is_finite():
					continue
				var ov_r_m := maxf(250.0, float(ov.get("radius", 1400.0)))
				var ov_sc := _world_to_screen(ov_c.x, ov_c.y)
				var ov_r_px := maxf(16.0, ov_r_m * zoom_px_per_m)
				if ov_sc.x + ov_r_px < -32.0 or ov_sc.x - ov_r_px > size.x + 32.0 or ov_sc.y + ov_r_px < -32.0 or ov_sc.y - ov_r_px > size.y + 32.0:
					continue
				var ov_col_v: Variant = ov.get("color", Color(0.28, 0.86, 1.0, 0.86))
				var ov_col: Color = ov_col_v as Color if ov_col_v is Color else Color(0.28, 0.86, 1.0, 0.86)
				draw_circle(ov_sc, ov_r_px, Color(ov_col.r, ov_col.g, ov_col.b, 0.06))
				_draw_dashed_circle(ov_sc, ov_r_px, Color(ov_col.r, ov_col.g, ov_col.b, 0.88), 1.8, 40)
				if font != null:
					var s_title := str(ov.get("short_title", ov.get("mission_type", "TUẦN TRA")))
					var s_lbl := str(ov.get("sector_label", ""))
					var s_pct := clampi(int(roundf(float(ov.get("progress", 0.0)) * 100.0)), 0, 100)
					var tag_txt := ("%s · %s (%d%%)" % [s_title, s_lbl, s_pct]) if not s_lbl.is_empty() else ("%s (%d%%)" % [s_title, s_pct])
					var lbl_p := Vector2(
						clampf(ov_sc.x - 58.0, 8.0, maxf(8.0, size.x - 180.0)),
						clampf(ov_sc.y - ov_r_px - 6.0, 50.0, size.y - 12.0)
					)
					_try_draw_label(font, lbl_p, tag_txt, 11, Color(ov_col.r, ov_col.g, ov_col.b, 0.98), true)

		var ex_bda: Dictionary = {}
		var ex_dir := _get_exercise_dir()
		if ex_dir != null and ex_dir.has_method("get_bda_snapshot"):
			var bda_v: Variant = ex_dir.call("get_bda_snapshot")
			if bda_v is Dictionary:
				ex_bda = bda_v as Dictionary
		if layer_c4isr_radar or bool(ex_bda.get("active", false)):
			_draw_exercise_zone(ex_bda, font)

		_draw_fleet_routes(snap, hq179_pos, csb_pos, csb5_pos, kilo_pos, font)

		# Selected safe-route preview (yellow dashed line via OceanPhysics.build_safe_marine_route, zero-alloc)
		if preview_route_world.size() >= 2:
			_draw_packed_route(preview_route_world[0], preview_route_world, Color(1.0, 0.90, 0.28, 0.94), 8.0, 5.0, 1)

		# Active Personal GPS Pin line + reticle
		var p_sc := _world_to_screen(player_pos.x, player_pos.z)
		if GameState != null and GameState.gps_active:
			var g_sc := _world_to_screen(GameState.gps_target.x, GameState.gps_target.z)
			_draw_dashed_line(p_sc, g_sc, Color(1.0, 0.88, 0.26, 0.82), 1.8, 7.0, 4.0)
			draw_arc(g_sc, 10.5, 0.0, TAU, 24, Color(1.0, 0.90, 0.28, 0.96), 2.1, true)
			draw_circle(g_sc, 3.2, Color(1.0, 0.94, 0.42))

		# Active KamAZ-65224 Logistics Hauling Route Overlay
		if layer_island_pois and IslandCommandManager != null and IslandCommandManager.has_method("get_active_logistics_mission"):
			var log_m: Dictionary = IslandCommandManager.get_active_logistics_mission()
			if not log_m.is_empty():
				var l_tgt_v: Variant = log_m.get("target_pos")
				if l_tgt_v is Vector3:
					var l_tgt := l_tgt_v as Vector3
					var kamaz_node := _get_live_kamaz()
					var k_pos := kamaz_node.global_position if (kamaz_node != null and kamaz_node.global_position.is_finite()) else Vector3(225.65, 2.66, -214.20)
					_draw_dashed_line(_world_to_screen(k_pos.x, k_pos.z), _world_to_screen(l_tgt.x, l_tgt.z), Color(1.0, 0.82, 0.28, 0.86), 1.8, 7.0, 5.0)

		# 5. Truong Sa Island POIs with Strict Zoom LOD + Collision Declutter
		if zoom_px_per_m < 0.08:
			# Archipelago Zoom: hide all 28 small Truong Sa POIs; show ONE crisp island title!
			var ts_lbl_sc := _world_to_screen(0.0, -395.0)
			_try_draw_label(font, ts_lbl_sc + Vector2(-58.0, -4.0), "ĐẢO TRƯỜNG SA LỚN", 12, Color(1.0, 0.94, 0.56), true)
		elif layer_island_pois:
			var is_regional := (zoom_px_per_m < 0.28)
			var sel_id := str(selected_entity.get("id", ""))
			for poi in MAP_POIS:
				var pid := str(poi["id"])
				if OFFSHORE_POI_IDS.has(pid):
					continue
				if is_regional and not MAJOR_REGIONAL_POI_LABELS.has(pid):
					continue
				var wp := _get_poi_live_pos(poi)
				var sp := _world_to_screen(wp.x, wp.z)
				if not vis_rect.has_point(sp):
					continue
				var is_sel := (sel_id == pid and str(selected_entity.get("kind", "")) == "poi")
				var pcol: Color = poi["col"] as Color
				var rad := 8.5 if is_sel else (6.8 if is_regional else 6.2)
				draw_circle(sp, rad, Color(0.02, 0.08, 0.16, 0.88))
				draw_arc(sp, rad, 0.0, TAU, 16, pcol, 1.4 if is_sel else 1.1, true)
				var tex := _get_cached_icon(str(poi["icon"]))
				if tex != null:
					var isz := 13.0 if is_sel else 10.5
					draw_texture_rect(tex, Rect2(sp - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz)), false, pcol)
				if is_sel:
					draw_arc(sp, 12.5, 0.0, TAU, 22, Color(1.0, 0.95, 0.45), 2.0, true)
				# Suppress redundant pier labels when a live ship is berthed right there!
				var skip_dup := (
					(pid == "csb8002" and csb_pos.distance_to(Vector2(wp.x, wp.z)) < 48.0)
					or (pid == "csb8005" and csb5_pos.distance_to(Vector2(wp.x, wp.z)) < 48.0)
					or (pid == "hq179_pier" and hq179_pos.distance_to(Vector2(wp.x, wp.z)) < 48.0)
					or (pid == "pier" and kilo_pos.distance_to(Vector2(wp.x, wp.z)) < 45.0 and not is_regional)
					or (pid == "cq" and cq01_pos.distance_to(Vector2(wp.x, wp.z)) < 32.0)
				)
				if not skip_dup:
					var lbl_txt := str(MAJOR_REGIONAL_POI_LABELS[pid]) if is_regional else str(poi["name"])
					var lbl_off := Vector2(-162.0, -10.0) if pid == "aewc_bunker" else Vector2(rad + 4.0, 4.0)
					_try_draw_label(font, sp + lbl_off, lbl_txt, 11, Color(0.93, 0.97, 1.0, 0.92), is_sel)

		# 6. Live Surface & Subsurface Fleet + Oriented Hulls + 60s COG/SOG Vectors (zero-alloc scratch dict)
		var active_vid := str(active_vessel_info.get("id", ""))
		var sel_uid := str(selected_entity.get("id", ""))
		var sel_kind := str(selected_entity.get("kind", ""))

		for vid in FLEET_BASE_DRAW_IDS:
			if not layer_navy_ships and vid != active_vid:
				continue
			if not _fill_live_unit_record(vid, snap, _unit_rec_scratch):
				continue
			var p3: Vector3 = _unit_rec_scratch["pos"] as Vector3
			var xz := Vector2(p3.x, p3.z)
			var is_sel := (sel_kind == "vessel" and sel_uid == vid)
			if vid == "psv09" and float(_unit_rec_scratch["speed_kmh"]) > 1.0:
				_draw_dashed_line(_world_to_screen(xz.x, xz.y), rig_sc, Color(1.0, 0.68, 0.26, 0.36), 1.2, 6.0, 5.0)
			_draw_oriented_hull(xz, float(_unit_rec_scratch["heading"]), float(_unit_rec_scratch["speed_kmh"]), _unit_rec_scratch["col"] as Color, float(_unit_rec_scratch["scale_px"]), is_sel, str(_unit_rec_scratch["short_name"]), font, vid == "kilo636")

		if bool(snap.get("rhib_deployed", false)) and (layer_navy_ships or active_vid == "rhib"):
			if _fill_live_unit_record("rhib", snap, _unit_rec_scratch):
				var rp3: Vector3 = _unit_rec_scratch["pos"] as Vector3
				_draw_oriented_hull(Vector2(rp3.x, rp3.z), float(_unit_rec_scratch["heading"]), float(_unit_rec_scratch["speed_kmh"]), _unit_rec_scratch["col"] as Color, float(_unit_rec_scratch["scale_px"]), sel_kind == "vessel" and sel_uid == "rhib", str(_unit_rec_scratch["short_name"]), font, false)
		if bool(snap.get("csb8005_rhib_deployed", false)) and (layer_navy_ships or active_vid == "rhib8005"):
			if _fill_live_unit_record("rhib8005", snap, _unit_rec_scratch):
				var rp5: Vector3 = _unit_rec_scratch["pos"] as Vector3
				_draw_oriented_hull(Vector2(rp5.x, rp5.z), float(_unit_rec_scratch["heading"]), float(_unit_rec_scratch["speed_kmh"]), _unit_rec_scratch["col"] as Color, float(_unit_rec_scratch["scale_px"]), sel_kind == "vessel" and sel_uid == "rhib8005", str(_unit_rec_scratch["short_name"]), font, false)
		if bool(snap.get("hq179_boat_deployed", false)) and (layer_navy_ships or active_vid == "hq179_boat"):
			if _fill_live_unit_record("hq179_boat", snap, _unit_rec_scratch):
				var bp3: Vector3 = _unit_rec_scratch["pos"] as Vector3
				_draw_oriented_hull(Vector2(bp3.x, bp3.z), float(_unit_rec_scratch["heading"]), float(_unit_rec_scratch["speed_kmh"]), _unit_rec_scratch["col"] as Color, float(_unit_rec_scratch["scale_px"]), sel_kind == "vessel" and sel_uid == "hq179_boat", str(_unit_rec_scratch["short_name"]), font, false)

		# 6B. Live 6 Fishing Boats (layer_fishing)
		if layer_fishing:
			var ft := _get_fishing_town()
			if ft != null and ft.has_method("get_fishing_boats_telemetry"):
				var boats_v: Variant = ft.call("get_fishing_boats_telemetry")
				if boats_v is Array:
					for b_item in (boats_v as Array):
						if not (b_item is Dictionary):
							continue
						var bd := b_item as Dictionary
						var bp3: Vector3 = bd.get("pos", Vector3.ZERO) as Vector3
						var bsp := _world_to_screen(bp3.x, bp3.z)
						if not vis_rect.has_point(bsp):
							continue
						var bname := str(bd.get("name", ""))
						var is_squid := bool(bd.get("is_night_squid", false))
						var at_sea := bool(bd.get("at_sea", false))
						var lights_on := bool(bd.get("lights_on", false))
						var b_hdg := _estimate_heading("fish_" + bname, Vector2(bp3.x, bp3.z), 180.0)
						var bcol := Color(0.88, 1.0, 0.40) if (is_squid and lights_on) else (Color(0.76, 0.90, 0.44) if is_squid else (Color(0.38, 0.92, 0.98) if at_sea else Color(0.96, 0.78, 0.36)))
						if is_squid and lights_on:
							draw_circle(bsp, 9.5, Color(0.84, 1.0, 0.30, 0.24))
						var show_blbl := (at_sea and zoom_px_per_m >= 0.032) or (not at_sea and zoom_px_per_m >= 0.36)
						_draw_oriented_hull(Vector2(bp3.x, bp3.z), b_hdg, 12.0 if at_sea else 0.0, bcol, 5.5, sel_kind == "fishing" and sel_uid == bname, bname if show_blbl else "", font, false)

		# 7. Live Aviation & UAV-01 (layer_aviation, or highlighted selected/followed/active-patrol aircraft)
		var draw_selected_air := (sel_kind == "aircraft" and not sel_uid.is_empty())
		var draw_followed_air := (not follow_unit_id.is_empty() and AIR_DRAW_IDS.has(follow_unit_id))
		if layer_aviation or draw_selected_air or draw_followed_air or has_active_patrol:
			for aid in AIR_DRAW_IDS:
				var is_sel_air := (sel_kind == "aircraft" and sel_uid == aid)
				var is_fol_air := (follow_unit_id == aid)
				if not layer_aviation and not is_sel_air and not is_fol_air and not has_active_patrol:
					continue
				if not _fill_live_unit_record(aid, snap, _unit_rec_scratch):
					continue
				var airb := bool(_unit_rec_scratch["airborne"])
				if not layer_aviation and not is_sel_air and not is_fol_air and not airb:
					continue
				var p3: Vector3 = _unit_rec_scratch["pos"] as Vector3
				var xz := Vector2(p3.x, p3.z)
				var is_heli := bool(_unit_rec_scratch["is_heli"])
				if aid == "dk1_heli" and airb:
					var to_rig := str(snap.get("dk1_heli_dest_id", "")) == "oil_rig"
					var dest_sc := _world_to_screen(220.0, 2600.0) if to_rig else _world_to_screen(1555.0, 1315.0)
					_draw_dashed_line(_world_to_screen(156.0, -266.0), dest_sc, Color(1.0, 0.72, 0.28, 0.36) if to_rig else Color(0.36, 0.92, 1.0, 0.34), 1.3, 6.0, 5.0)
				_draw_oriented_aircraft(
					xz,
					float(_unit_rec_scratch["heading"]),
					float(_unit_rec_scratch["speed_kmh"]),
					_unit_rec_scratch["col"] as Color,
					is_heli,
					airb,
					is_sel_air,
					str(_unit_rec_scratch["short_name"]),
					font,
					bool(_unit_rec_scratch.get("is_fighter", false))
				)

		# 8. ALL C4ISR Intrusion & Air/Sea/Rig/Civil Tracks (layer_c4isr_radar) + Exercise Targets
		if layer_c4isr_radar:
			var c4isr_tracks_v: Variant = snap.get("c4isr_tracks", null)
			if not (c4isr_tracks_v is Array):
				var c4_net := _get_c4isr_net()
				if c4_net != null and c4_net.has_method("get_active_tracks"):
					c4isr_tracks_v = c4_net.call("get_active_tracks")
			if c4isr_tracks_v is Array:
				var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.008)
				for tr_v in (c4isr_tracks_v as Array):
					if not (tr_v is Dictionary):
						continue
					var tr := tr_v as Dictionary
					if not bool(tr.get("active", true)) or not bool(tr.get("detected", true)):
						continue
					var tr_type := str(tr.get("type", tr.get("ttype", "BOGEY")))
					var tr_xz := _to_xz(tr.get("pos", Vector3.ZERO), Vector2.ZERO)
					var tr_sc := _world_to_screen(tr_xz.x, tr_xz.y)
					if not vis_rect.has_point(tr_sc):
						continue
					var hdg_r := deg_to_rad(float(tr.get("heading_deg", 180.0)))
					var fwd_t := Vector2(sin(hdg_r), -cos(hdg_r))
					if tr_type == "BOGEY-AIR":
						var r := 8.2
						_tri_pts[0] = tr_sc + Vector2(0.0, -r)
						_tri_pts[1] = tr_sc + Vector2(r * 0.92, r * 0.72)
						_tri_pts[2] = tr_sc + Vector2(-r * 0.92, r * 0.72)
						_tri_ring[0] = _tri_pts[0]
						_tri_ring[1] = _tri_pts[1]
						_tri_ring[2] = _tri_pts[2]
						_tri_ring[3] = _tri_pts[0]
						draw_arc(tr_sc, 10.5 + pulse * 3.5, 0.0, TAU, 16, Color(1.0, 0.24, 0.20, 0.45 + 0.45 * pulse), 1.5, true)
						draw_colored_polygon(_tri_pts, Color(0.96, 0.16, 0.14, 0.92))
						draw_polyline(_tri_ring, Color(1.0, 0.86, 0.44, 0.96), 1.4, true)
						draw_line(tr_sc, tr_sc + fwd_t * 16.0, Color(1.0, 0.44, 0.34, 0.90), 1.4, true)
						_try_draw_label(font, tr_sc + Vector2(12.0, 4.0), str(tr.get("id", "BOGEY-AIR")), 11, Color(1.0, 0.44, 0.36), true)
					elif tr_type == "BOGEY-SEA" or tr_type == "BOGEY-RIG":
						var outer_r := 11.0 + pulse * 4.0
						_diamond_ring[0] = tr_sc + Vector2(0.0, -outer_r)
						_diamond_ring[1] = tr_sc + Vector2(outer_r, 0.0)
						_diamond_ring[2] = tr_sc + Vector2(0.0, outer_r)
						_diamond_ring[3] = tr_sc + Vector2(-outer_r, 0.0)
						_diamond_ring[4] = _diamond_ring[0]
						draw_polyline(_diamond_ring, Color(1.0, 0.26, 0.18, 0.42 + 0.48 * pulse), 1.6, true)
						var ir := 7.6
						_diamond_pts[0] = tr_sc + Vector2(0.0, -ir)
						_diamond_pts[1] = tr_sc + Vector2(ir, 0.0)
						_diamond_pts[2] = tr_sc + Vector2(0.0, ir)
						_diamond_pts[3] = tr_sc + Vector2(-ir, 0.0)
						for k in range(4):
							_diamond_ring[k] = _diamond_pts[k]
						_diamond_ring[4] = _diamond_pts[0]
						var bcol := Color(0.95, 0.14, 0.12, 0.90) if tr_type == "BOGEY-RIG" else Color(1.0, 0.42, 0.14, 0.90)
						draw_colored_polygon(_diamond_pts, bcol)
						draw_polyline(_diamond_ring, Color(1.0, 0.88, 0.36, 0.96), 1.4, true)
						draw_line(tr_sc, tr_sc + fwd_t * 14.0, Color(1.0, 0.56, 0.34, 0.88), 1.3, true)
						_try_draw_label(font, tr_sc + Vector2(12.0, 4.0), tr_type, 11, Color(1.0, 0.40, 0.30), true)
					else:
						# CIVIL-UNID or other C4ISR track
						var sq := Rect2(tr_sc - Vector2(6.0, 6.0), Vector2(12.0, 12.0))
						draw_rect(sq, Color(0.18, 0.62, 0.84, 0.84))
						draw_rect(sq, Color(0.98, 0.90, 0.44, 0.95), false, 1.5)
						draw_line(tr_sc, tr_sc + fwd_t * 14.0, Color(0.76, 0.92, 1.0, 0.84), 1.2, true)
						_try_draw_label(font, tr_sc + Vector2(10.0, 4.0), str(tr.get("callsign", tr_type)), 10, Color(0.84, 0.94, 1.0))

		if layer_c4isr_radar or bool(ex_bda.get("active", false)):
			_draw_exercise_targets(ex_bda, font)

		# 8B. Active Maritime SAR SOS Distress Beacon & Hospital Ambulance 115 Marker (always visible when active!)
		var sar_t_s := float(Time.get_ticks_msec()) * 0.001
		var sar_mgr := _get_sar_mgr()
		if sar_mgr != null and sar_mgr.has_method("get_map_marker_info"):
			var sm_v: Variant = sar_mgr.call("get_map_marker_info")
			if sm_v is Dictionary and bool((sm_v as Dictionary).get("active", false)):
				var sm := sm_v as Dictionary
				var sos_xz := _to_xz(sm.get("pos", Vector3.ZERO), Vector2.ZERO)
				var sos_sc := _world_to_screen(sos_xz.x, sos_xz.y)
				if vis_rect.grow(36.0).has_point(sos_sc):
					var wave1 := fposmod(sar_t_s * 0.85, 1.0)
					var wave2 := fposmod(sar_t_s * 0.85 + 0.5, 1.0)
					var blink_sos := 0.55 + 0.45 * sin(sar_t_s * 9.0)
					draw_arc(sos_sc, 9.0 + wave1 * 26.0, 0.0, TAU, 24, Color(1.0, 0.22, 0.16, (1.0 - wave1) * 0.85), 2.0, true)
					draw_arc(sos_sc, 9.0 + wave2 * 26.0, 0.0, TAU, 24, Color(1.0, 0.42, 0.18, (1.0 - wave2) * 0.72), 1.6, true)
					draw_circle(sos_sc, 7.6, Color(1.0, 0.12, 0.10, 0.72 + 0.28 * blink_sos))
					draw_arc(sos_sc, 8.2, 0.0, TAU, 20, Color(1.0, 0.94, 0.62, 0.96), 1.8, true)
					var sos_lbl := str(sm.get("label", "SOS CỨU HỘ"))
					_try_draw_label(font, sos_sc + Vector2(12.0, 4.0), sos_lbl, 11, Color(1.0, 0.36, 0.28), true)

		var amb_node := _get_ambulance()
		if amb_node != null and amb_node.has_method("get_map_marker_info"):
			var am_v: Variant = amb_node.call("get_map_marker_info")
			if am_v is Dictionary and bool((am_v as Dictionary).get("active", false)):
				var am := am_v as Dictionary
				var amb_xz := _to_xz(am.get("pos", Vector3.ZERO), Vector2.ZERO)
				if amb_xz.is_finite():
					var amb_sc := _world_to_screen(amb_xz.x, amb_xz.y)
					if vis_rect.grow(36.0).has_point(amb_sc):
						var flash_red := (int(floorf(sar_t_s * 5.0)) % 2) == 0
						var halo_col := Color(1.0, 0.20, 0.18, 0.90) if flash_red else Color(0.20, 0.68, 1.0, 0.90)
						draw_arc(amb_sc, 10.5, 0.0, TAU, 20, halo_col, 2.2, true)
						draw_circle(amb_sc, 6.2, Color(0.14, 0.78, 0.96, 0.96))
						draw_line(amb_sc + Vector2(-3.5, 0.0), amb_sc + Vector2(3.5, 0.0), Color.WHITE, 1.8, true)
						draw_line(amb_sc + Vector2(0.0, -3.5), amb_sc + Vector2(0.0, 3.5), Color.WHITE, 1.8, true)
						var amb_lbl := str(am.get("label", "Xe Cấp Cứu 115"))
						_try_draw_label(font, amb_sc + Vector2(11.0, 4.0), amb_lbl, 11, Color(0.56, 0.94, 1.0), true)

		# 9. Selected Custom Sea Point Reticle
		if not selected_entity.is_empty() and str(selected_entity.get("kind", "")) == "sea":
			var sp3: Vector3 = selected_entity["pos"] as Vector3
			var sel_sc := _world_to_screen(sp3.x, sp3.z)
			if vis_rect.has_point(sel_sc):
				draw_arc(sel_sc, 10.5, 0.0, TAU, 20, Color(1.0, 0.92, 0.34, 0.96), 2.0, true)
				_dash_pts.clear()
				_dash_pts.append(sel_sc + Vector2(-14.0, 0.0))
				_dash_pts.append(sel_sc + Vector2(-5.0, 0.0))
				_dash_pts.append(sel_sc + Vector2(5.0, 0.0))
				_dash_pts.append(sel_sc + Vector2(14.0, 0.0))
				_dash_pts.append(sel_sc + Vector2(0.0, -14.0))
				_dash_pts.append(sel_sc + Vector2(0.0, -5.0))
				_dash_pts.append(sel_sc + Vector2(0.0, 5.0))
				_dash_pts.append(sel_sc + Vector2(0.0, 14.0))
				draw_multiline(_dash_pts, Color(1.0, 0.92, 0.34, 0.94), 1.6, true)

		# 10. Live Player Yellow Heading Arrow (rotated by live player_yaw!)
		if vis_rect.has_point(p_sc):
			var p_fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
			var p_right := Vector2(-p_fwd.y, p_fwd.x)
			draw_arc(p_sc, 12.5, 0.0, TAU, 22, Color(0.28, 0.94, 1.0, 0.55), 1.6, true)
			_arrow_pts[0] = p_sc + p_fwd * 10.5
			_arrow_pts[1] = p_sc + p_right * 6.8 - p_fwd * 6.2
			_arrow_pts[2] = p_sc - p_fwd * 2.8
			_arrow_pts[3] = p_sc - p_right * 6.8 - p_fwd * 6.2
			for k in range(4):
				_arrow_ring[k] = _arrow_pts[k]
			_arrow_ring[4] = _arrow_pts[0]
			draw_colored_polygon(_arrow_pts, Color(1.0, 0.92, 0.22, 0.98))
			draw_polyline(_arrow_ring, Color(0.02, 0.06, 0.12, 0.98), 1.6, true)

		# 11. Marine Ruler A <-> B Overlay + Bottom-Left Compass/Scale/Weather HUD + Frame Border
		_draw_ruler_overlay(font)
		_draw_compass_scale_weather(font)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.28, 0.78, 0.94, 0.58), false, 1.4)


var _safe_root: Control = null
var _frame: PanelContainer = null
var _root_margin: MarginContainer = null
var _root_vb: VBoxContainer = null
var _top_bar: HBoxContainer = null
var _btn_close: Button = null
var _tab_buttons: Array[Button] = []
var _tab_pages: Array[Control] = []
var _active_tab: int = 0
var _is_ultra_compact: bool = false
var _is_compact_tabs: bool = false
var _hide_tab_icons: bool = false
var _player_ref: Node3D = null
var _jeep_ref: Node3D = null
var _kamaz_ref: Node3D = null
var _living_ai_ref: Node = null
var _fleet_cmd_ref: Node = null
var _exercise_dir_ref: Node = null
var _patrol_mgr_ref: Node = null
var _su30_sq_ref: Node = null
var _atc_ctrl_ref: Node = null
var _c4isr_net_ref: Node = null
var _sar_mgr_ref: Node = null
var _meeting_mgr_ref: Node = null

# Tab 0 ECDIS Map refs (Full-bleed canvas + 3 floating overlays + 3-tab Right Drawer)
var _tab_map_root: Control = null
var _map_canvas: ArchipelagoMapCanvas = null
var _map_top_bar: PanelContainer = null
var _map_top_sc: ScrollContainer = null
var _map_top_hb: HBoxContainer = null
var _btn_map_me: Button = null
var _btn_map_isl: Button = null
var _btn_map_mainland: Button = null
var _btn_map_arch: Button = null
var _btn_map_dk1: Button = null
var _btn_map_rig: Button = null
var _map_focus_btns: Array[Button] = []
var _map_preset_btns: Dictionary = {} # preset_id -> Button
var _btn_map_layers: Button = null
var _map_drawer_panel: PanelContainer = null
var _map_drawer_sc: ScrollContainer = null
var _map_drawer_vb: VBoxContainer = null
var _map_drawer_tab: String = "layers" # "layers" | "routes" | "activity"
var _map_drawer_tab_btns: Dictionary = {} # drawer_tab_id -> Button
var _map_drawer_layers_vb: VBoxContainer = null
var _map_drawer_routes_vb: VBoxContainer = null
var _map_drawer_activity_vb: VBoxContainer = null
var _btn_map_drawer_close: Button = null
var _map_layer_btns: Dictionary = {} # layer_key -> Button
var _map_target_btns: Dictionary = {} # mode_id -> Button
var _btn_map_clear_route: Button = null
var _map_activity_btns: Dictionary = {} # vessel_id -> Button
var _map_air_activity_btns: Dictionary = {} # air_group_id -> Button
var _map_zoom_box: VBoxContainer = null
var _btn_map_zin: Button = null
var _btn_map_zout: Button = null
var _map_hint_pill: PanelContainer = null
var _lbl_map_sel: Label = null
var _map_hint_timer: float = 0.0
var _map_action_card: PanelContainer = null
var _ico_card_target: TextureRect = null
var _lbl_card_title: Label = null
var _badge_card_shallow: PanelContainer = null
var _lbl_card_meta: Label = null
var _btn_card_close: Button = null
var _btn_card_pin: Button = null
var _btn_card_sail: Button = null
var _btn_card_clear_pin: Button = null
var _btn_card_tp: Button = null
var _btn_card_rth: Button = null
var _card_rth_last_is_su: int = -1
var _btn_card_patrol: Button = null
var _btn_card_board: Button = null
var _btn_card_obs_cam: Button = null
var _btn_card_follow: Button = null
var _map_card_btns: Array[Button] = []
var _map_tap_mode: String = "personal"
var _selected_poi: Dictionary = {}
var _map_drawer_user_toggled: bool = false
var _map_last_safe_w: float = 1280.0
var _map_activity_accum: float = 0.0
var _map_redraw_accum: float = 0.0
var _live_player_pos: Vector3 = Vector3(118.0, 2.95, -118.5)
var _live_player_yaw: float = 0.0
var _has_live_player_pos: bool = false
var _active_vessel_info: Dictionary = {}

# Tab 1 Hải Quân refs (2 Sub-Modes: "fleet" Biên Đội & Tàu | "exercise" Tập Trận)
var _tab_navy_root: Control = null
var _navy_mode: String = "fleet" # "fleet" | "exercise"
var _navy_mode_bar: HBoxContainer = null
var _btn_navy_mode_fleet: Button = null
var _btn_navy_mode_exercise: Button = null
var _navy_fleet_container: Control = null
var _navy_hb: HBoxContainer = null
var _navy_left_sc: ScrollContainer = null
var _navy_right_sc: ScrollContainer = null
var _navy_left_vb: VBoxContainer = null
var _navy_right_vb: VBoxContainer = null
var _navy_single_sc: ScrollContainer = null
var _navy_single_vb: VBoxContainer = null
var _navy_is_single_col: bool = false
var _lbl_fleet_status: Label = null
var _lbl_fc_summary: Label = null
var _fc_formation_btns: Dictionary = {} # formation_id -> Button
var _fc_roe_btns: Dictionary = {} # roe_id -> Button
var _fc_depth_btns: Dictionary = {} # int(depth_m) -> Button
var _btn_fc_rth: Button = null
var _fc_compact_btns: Array[Button] = []
var _lbl_hq179_status: Label = null
var _btn_hq179_ka27_toggle: Button = null
var _btn_hq179_boat_toggle: Button = null
var _last_hq179_ka27_btn_tier: int = -1
var _lbl_csb8002_status: Label = null
var _lbl_csb8005_status: Label = null
var _btn_csb_heli_toggle: Button = null
var _lbl_kilo636_status: Label = null
var _navy_refresh_accum: float = 0.0
var _navy_tab_dirty: bool = true

# Tab 1 Sub-Mode 2: Tập Trận (Live-Fire Exercise Designer & BDA)
var _exercise_panel: Control = null
var _exercise_sc: ScrollContainer = null
var _ex_scenario: String = "OPEN_SEA_SE"
var _ex_sea_count: int = 3
var _ex_air_count: int = 2
var _ex_shore_count: int = 0
var _ex_moving_targets: bool = true
var _ex_forces: Dictionary = {
	"hq179": true,
	"csb8002": true,
	"kilo636": true,
	"s400": true,
	"bastion": true,
	"aewc": true,
	"uav01": true,
	"ka27pl": true,
	"su30mk2": true,
}
var _ex_scenario_btns: Dictionary = {} # scenario_id -> Button
var _lbl_ex_sea_val: Label = null
var _lbl_ex_air_val: Label = null
var _lbl_ex_shore_val: Label = null
var _btn_ex_static: Button = null
var _btn_ex_moving: Button = null
var _ex_force_btns: Dictionary = {} # force_id -> Button
var _lbl_ex_bda_header: Label = null
var _lbl_ex_bda_status: Label = null
var _lbl_ex_bda_kills: Label = null
var _lbl_ex_bda_remaining: Label = null
var _lbl_ex_bda_acc: Label = null
var _lbl_ex_bda_score: Label = null
var _lbl_ex_bda_time: Label = null
var _btn_ex_start: Button = null
var _btn_ex_cam: Button = null
var _btn_ex_stop: Button = null
var _ex_refresh_accum: float = 0.0

# Tab 2 Không Quân refs (2 Sub-Modes: "squadron" Phi Đội & Bay | "atc" Điều Phối ATC)
var _tab_air_root: Control = null
var _air_mode: String = "squadron" # "squadron" | "atc"
var _air_mode_bar: HBoxContainer = null
var _btn_air_mode_squadron: Button = null
var _btn_air_mode_atc: Button = null
var _air_squadron_sc: ScrollContainer = null
var _air_squadron_vb: VBoxContainer = null
var _lbl_su30_1_status: Label = null
var _lbl_su30_2_status: Label = null
var _btn_su30_formation: Button = null
var _lbl_air_feedback: Label = null
var _lbl_c295m_status: Label = null
var _lbl_c295_aewc_status: Label = null
var _btn_c295_aewc_scramble: Button = null
var _btn_c295_aewc_recall: Button = null
var _lbl_casa212_status: Label = null
var _lbl_vn8618_status: Label = null
var _btn_dk1_heli_sortie: Button = null
var _btn_oil_heli_crew: Button = null
var _lbl_ec225_status: Label = null
var _air_atc_panel: Control = null
var _air_atc_sc: ScrollContainer = null
var _air_atc_vb: VBoxContainer = null
var _atc_panel_view: Control = null
var _lbl_atc_placeholder: Label = null
var _lbl_atc_toast: Label = null
var _air_refresh_accum: float = 0.0
var _atc_refresh_accum: float = 0.0
var _air_tab_dirty: bool = true

# Tab 3 Quản Lý Đảo refs (4 Sub-Modes: "logistics" | "oil_gas" | "civic" | "personnel")
var _tab_island_root: Control = null
var _island_mode: String = "logistics" # "logistics" | "oil_gas" | "civic" | "personnel"
var _island_mode_bar: HBoxContainer = null
var _btn_isl_mode_logistics: Button = null
var _btn_isl_mode_oil: Button = null
var _btn_isl_mode_civic: Button = null
var _btn_isl_mode_personnel: Button = null
var _island_logistics_container: Control = null
var _isl_hb: HBoxContainer = null
var _isl_left_sc: ScrollContainer = null
var _isl_right_sc: ScrollContainer = null
var _isl_left_vb: VBoxContainer = null
var _isl_right_vb: VBoxContainer = null
var _isl_single_sc: ScrollContainer = null
var _isl_single_vb: VBoxContainer = null
var _isl_is_single_col: bool = false
var _lbl_garrison_status: Label = null
var _log_stock_bars: Dictionary = {} # stock_key -> ProgressBar
var _log_stock_pct_lbls: Dictionary = {} # stock_key -> Label
var _log_route_btns: Dictionary = {} # route_id -> Button
var _lbl_log_route_status: Label = null
var _lbl_log_feedback: Label = null
var _btn_log_dispatch: Button = null
var _btn_log_pin_gps: Button = null
var _logistics_card_dirty: bool = true
var _isl_refresh_accum: float = 0.0

# Tab 3 Sub-Mode 2: Dầu Khí Biển Đông
var _oil_gas_sc: ScrollContainer = null
var _oil_gas_vb: VBoxContainer = null
var _lbl_oil_rig_status: Label = null
var _oil_kpi_grid: GridContainer = null
var _lbl_oil_kpi_bopd: Label = null
var _lbl_oil_kpi_fso: Label = null
var _lbl_oil_kpi_fund: Label = null
var _lbl_oil_kpi_psv: Label = null
var _lbl_oil_kpi_heli: Label = null
var _lbl_oil_kpi_wells: Label = null
var _oil_wells_grid: GridContainer = null
var _oil_well_cell_lbls: Array[Label] = []
var _btn_oil_fso_export: Button = null
var _lbl_oil_feedback: Label = null
var _oil_refresh_accum: float = 0.0

# Tab 3 Sub-Mode 3: Dân Vận & Bão
var _civic_sc: ScrollContainer = null
var _civic_list_vb: VBoxContainer = null
var _civic_tab_dirty: bool = true

# Tab 3 Sub-Mode 4: Quân Lực (88)
var _personnel_panel: Control = null
var _personnel_sc: ScrollContainer = null
var _personnel_vb: VBoxContainer = null
var _personnel_list_vb: VBoxContainer = null
var _personnel_unit_filter: String = "all"
var _personnel_unit_btns: Dictionary = {} # unit_id -> Button
var _personnel_kpi_lbls: Dictionary = {} # kpi_key -> Label
var _pers_feedback_box: PanelContainer = null
var _lbl_pers_feedback: Label = null
var _btn_pers_jump_approvals: Button = null
var _expanded_post_npc_id: String = ""
var _suppress_personnel_signal_refresh: bool = false

# Tab 4 Nhiệm Vụ refs (3 Sub-Modes: "ops" Chiến Dịch 3D | "inbox" Hòm Thư & Duyệt | "stories" 12 Chuỗi Truyện)
var _tab_missions_root: Control = null
var _missions_mode: String = "ops" # "ops" | "inbox" | "stories"
var _explicit_missions_mode_open: bool = false
var _missions_mode_bar: HBoxContainer = null
var _btn_missions_mode_patrol: Button = null
var _btn_missions_mode_approvals: Button = null
var _btn_missions_mode_events: Button = null

# Tab 4 Sub-Mode 1: Chiến Dịch 3D (PhysicalOperationsDirector + Preserved Patrol/SAR/HQ Meeting + Quiet Log)
var _ops_sc: ScrollContainer = null
var _ops_vb: VBoxContainer = null
var _ops_active_card_vb: VBoxContainer = null
var _ops_active_progress_bar: ProgressBar = null
var _ops_active_status_lbl: Label = null
var _ops_catalog_grid: GridContainer = null
var _ops_feedback_lbl: Label = null
var _ops_patrol_toggle_btn: Button = null
var _ops_patrol_host: PanelContainer = null
var _ops_patrol_expanded: bool = false
var _ops_sar_toggle_btn: Button = null
var _ops_sar_expanded: bool = true
var _ops_log_vb: VBoxContainer = null
var _ops_tab_dirty: bool = true
var _ops_refresh_accum: float = 0.0

# Tab 4 Sub-Mode 2 top section: Hòm Thư & Công Văn Hôm Nay (DailyLifeDirector)
var _daily_inbox_card: PanelContainer = null
var _daily_inbox_vb: VBoxContainer = null
var _daily_inbox_feedback_lbl: Label = null
var _daily_inbox_feedback_text: String = ""

# Tab 4 Sub-Mode 3: 12 Chuỗi Truyện (DailyLifeDirector)
var _stories_sc: ScrollContainer = null
var _stories_vb: VBoxContainer = null
var _stories_tab_dirty: bool = true
var _stories_feedback_text: String = ""

# V15.0.0 Director safe refs
var _daily_life_ref: Node = null
var _phys_ops_ref: Node = null

# Tab 4 Sub-Mode 1: Tuần Tra
var _patrol_panel: Control = null
var _patrol_sc: ScrollContainer = null
var _patrol_vb: VBoxContainer = null
var _patrol_kpi_grid: GridContainer = null
var _lbl_patrol_kpi_su30: Label = null
var _lbl_patrol_kpi_active: Label = null
var _lbl_patrol_kpi_fuel: Label = null
var _lbl_patrol_kpi_done: Label = null
var _lbl_patrol_feedback: Label = null
var _patrol_selected_sector: String = "north_adiz"
var _patrol_pair_mode: bool = true
var _patrol_sector_btns: Dictionary = {} # sector_id -> Button
var _patrol_dispatch_btns: Dictionary = {} # mission_type -> Button
var _patrol_active_list_vb: VBoxContainer = null
var _patrol_history_list_vb: VBoxContainer = null
var _patrol_active_card_widgets: Dictionary = {} # mission_id -> {"pb": ProgressBar, "pct": Label, "state": Label}
var _patrol_active_sig: String = "__init__"
var _patrol_history_sig: String = "__init__"
var _patrol_refresh_accum: float = 0.0

# Tab 4 Sub-Mode 2: Phê Duyệt
var _approvals_sc: ScrollContainer = null
var _approvals_vb: VBoxContainer = null
var _approvals_list_vb: VBoxContainer = null
var _lbl_app_pending_val: Label = null
var _lbl_app_urgent_val: Label = null
var _lbl_app_done_val: Label = null
var _lbl_approvals_feedback: Label = null
var _approval_filter: String = "all"
var _approval_filter_btns: Dictionary = {} # filter_id -> Button
var _approval_pending_count: int = 0
var _approval_urgent_count: int = 0
var _urgent_pulse_phase: float = 0.0
var _urgent_pulse_accum: float = 0.0
var _suppress_approvals_signal_refresh: bool = false

# Tab 4 Sub-Mode 3: Sự Kiện
var _events_sc: ScrollContainer = null
var _events_list_vb: VBoxContainer = null
var _events_tab_dirty: bool = true
var _sar_events_refresh_accum: float = 0.0
var _sar_card_timer_lbl: Label = null
var _sar_card_detail_lbl: Label = null
var _sar_card_last_state: int = -1
var _meeting_events_feedback: String = ""

# Tab 5 Hồ Sơ & Album refs
var _profile_sc: ScrollContainer = null
var _profile_vb: VBoxContainer = null
var _pa_outfit_chip_btns: Dictionary = {} # outfit_id -> Button
var _lbl_pa_outfit_status: Label = null
var _photo_thumb_cache: Dictionary = {} # path -> ImageTexture
var _pending_thumb_loads: Array[Dictionary] = []

# Tab 6 Cài Đặt (Shared SettingsPanelView)
var _settings_view: SettingsPanelView = null

var _style_panel: StyleBoxFlat = null
var _style_card: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null
var _style_btn_disabled: StyleBoxFlat = null
var _style_tab_compact: StyleBoxFlat = null
var _style_tab_compact_active: StyleBoxFlat = null
var _style_tab_urgent: StyleBoxFlat = null
var _style_tab_urgent_active: StyleBoxFlat = null
var _style_tab_compact_urgent: StyleBoxFlat = null
var _style_tab_compact_urgent_active: StyleBoxFlat = null
var _style_btn_compact: StyleBoxFlat = null
var _style_btn_compact_active: StyleBoxFlat = null
var _style_btn_compact_gold: StyleBoxFlat = null
var _style_btn_compact_cyan: StyleBoxFlat = null
var _style_btn_compact_emerald: StyleBoxFlat = null
var _style_btn_compact_danger: StyleBoxFlat = null
var _style_btn_compact_disabled: StyleBoxFlat = null
var _style_btn_amber_tactical: StyleBoxFlat = null
var _style_btn_exercise_start: StyleBoxFlat = null
var _style_chip_off: StyleBoxFlat = null
var _style_bda_cell: StyleBoxFlat = null
var _style_approval_urgent_card: StyleBoxFlat = null
var _style_approval_routine_card: StyleBoxFlat = null
var _style_approval_badge_urgent: StyleBoxFlat = null
var _style_approval_badge_routine: StyleBoxFlat = null
var _style_mood_badge_high: StyleBoxFlat = null
var _style_mood_badge_steady: StyleBoxFlat = null
var _style_mood_badge_tired: StyleBoxFlat = null
var _style_stock_bar_bg: StyleBoxFlat = null
var _style_stock_bar_fill_ok: StyleBoxFlat = null
var _style_stock_bar_fill_warn: StyleBoxFlat = null
var _style_stock_bar_fill_low: StyleBoxFlat = null
var _style_ecdis_bar: StyleBoxFlat = null
var _style_ecdis_drawer: StyleBoxFlat = null
var _style_ecdis_card: StyleBoxFlat = null
var _style_ecdis_shallow_badge: StyleBoxFlat = null
var _style_ecdis_btn: StyleBoxFlat = null
var _style_ecdis_btn_active: StyleBoxFlat = null
var _style_ecdis_btn_gold: StyleBoxFlat = null
var _style_ecdis_btn_danger: StyleBoxFlat = null


func _ready() -> void:
	layer = 30
	visible = false
	_init_styles()
	_build_tablet_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	if GameState != null:
		if not GameState.settings_changed.is_connected(_apply_safe_area):
			GameState.settings_changed.connect(_apply_safe_area)
		if not GameState.commander_stats_changed.is_connected(_on_commander_stats_changed):
			GameState.commander_stats_changed.connect(_on_commander_stats_changed)
		if not GameState.photo_saved.is_connected(_on_photo_saved):
			GameState.photo_saved.connect(_on_photo_saved)
		if GameState.has_signal("warehouse_stock_changed") and not GameState.warehouse_stock_changed.is_connected(_on_warehouse_stock_changed):
			GameState.warehouse_stock_changed.connect(_on_warehouse_stock_changed)
		if GameState.has_signal("phuong_anh_outfit_changed") and not GameState.phuong_anh_outfit_changed.is_connected(_on_phuong_anh_outfit_changed):
			GameState.phuong_anh_outfit_changed.connect(_on_phuong_anh_outfit_changed)
		if GameState.has_signal("calendar_date_changed") and not GameState.is_connected("calendar_date_changed", _on_calendar_date_changed):
			GameState.connect("calendar_date_changed", _on_calendar_date_changed)
	if IslandCommandManager != null:
		if not IslandCommandManager.garrison_order_changed.is_connected(_on_garrison_order_changed):
			IslandCommandManager.garrison_order_changed.connect(_on_garrison_order_changed)
		if not IslandCommandManager.fleet_status_changed.is_connected(_on_fleet_status_changed):
			IslandCommandManager.fleet_status_changed.connect(_on_fleet_status_changed)
		if not IslandCommandManager.civic_tasks_changed.is_connected(_on_civic_tasks_changed):
			IslandCommandManager.civic_tasks_changed.connect(_on_civic_tasks_changed)
		if IslandCommandManager.has_signal("approvals_changed") and not IslandCommandManager.approvals_changed.is_connected(_on_approvals_changed):
			IslandCommandManager.approvals_changed.connect(_on_approvals_changed)
		if IslandCommandManager.has_signal("logistics_mission_changed") and not IslandCommandManager.logistics_mission_changed.is_connected(_on_logistics_mission_changed):
			IslandCommandManager.logistics_mission_changed.connect(_on_logistics_mission_changed)
		if IslandCommandManager.has_signal("personnel_changed") and not IslandCommandManager.is_connected("personnel_changed", _on_personnel_changed):
			IslandCommandManager.connect("personnel_changed", _on_personnel_changed)
	if IslandLifeEvents != null:
		if not IslandLifeEvents.life_data_changed.is_connected(_on_life_data_changed):
			IslandLifeEvents.life_data_changed.connect(_on_life_data_changed)
	var oil_mgr := get_node_or_null("/root/OilGasManager")
	if oil_mgr != null and oil_mgr.has_signal("oil_state_changed"):
		if not oil_mgr.is_connected("oil_state_changed", _on_oil_gas_state_changed):
			oil_mgr.connect("oil_state_changed", _on_oil_gas_state_changed)
	_bind_v15_directors()
	_sync_approval_counts_from_manager()
	call_deferred("_bind_sar_manager_if_ready")
	call_deferred("_bind_meeting_manager_if_ready")
	_apply_safe_area()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null:
		if GameState.settings_changed.is_connected(_apply_safe_area):
			GameState.settings_changed.disconnect(_apply_safe_area)
		if GameState.commander_stats_changed.is_connected(_on_commander_stats_changed):
			GameState.commander_stats_changed.disconnect(_on_commander_stats_changed)
		if GameState.photo_saved.is_connected(_on_photo_saved):
			GameState.photo_saved.disconnect(_on_photo_saved)
		if GameState.has_signal("warehouse_stock_changed") and GameState.warehouse_stock_changed.is_connected(_on_warehouse_stock_changed):
			GameState.warehouse_stock_changed.disconnect(_on_warehouse_stock_changed)
		if GameState.has_signal("phuong_anh_outfit_changed") and GameState.phuong_anh_outfit_changed.is_connected(_on_phuong_anh_outfit_changed):
			GameState.phuong_anh_outfit_changed.disconnect(_on_phuong_anh_outfit_changed)
		if GameState.has_signal("calendar_date_changed") and GameState.is_connected("calendar_date_changed", _on_calendar_date_changed):
			GameState.disconnect("calendar_date_changed", _on_calendar_date_changed)
	if IslandCommandManager != null:
		if IslandCommandManager.garrison_order_changed.is_connected(_on_garrison_order_changed):
			IslandCommandManager.garrison_order_changed.disconnect(_on_garrison_order_changed)
		if IslandCommandManager.fleet_status_changed.is_connected(_on_fleet_status_changed):
			IslandCommandManager.fleet_status_changed.disconnect(_on_fleet_status_changed)
		if IslandCommandManager.civic_tasks_changed.is_connected(_on_civic_tasks_changed):
			IslandCommandManager.civic_tasks_changed.disconnect(_on_civic_tasks_changed)
		if IslandCommandManager.has_signal("approvals_changed") and IslandCommandManager.approvals_changed.is_connected(_on_approvals_changed):
			IslandCommandManager.approvals_changed.disconnect(_on_approvals_changed)
		if IslandCommandManager.has_signal("logistics_mission_changed") and IslandCommandManager.logistics_mission_changed.is_connected(_on_logistics_mission_changed):
			IslandCommandManager.logistics_mission_changed.disconnect(_on_logistics_mission_changed)
		if IslandCommandManager.has_signal("personnel_changed") and IslandCommandManager.is_connected("personnel_changed", _on_personnel_changed):
			IslandCommandManager.disconnect("personnel_changed", _on_personnel_changed)
	if IslandLifeEvents != null:
		if IslandLifeEvents.life_data_changed.is_connected(_on_life_data_changed):
			IslandLifeEvents.life_data_changed.disconnect(_on_life_data_changed)
	var oil_mgr := get_node_or_null("/root/OilGasManager")
	if oil_mgr != null and is_instance_valid(oil_mgr) and oil_mgr.has_signal("oil_state_changed"):
		if oil_mgr.is_connected("oil_state_changed", _on_oil_gas_state_changed):
			oil_mgr.disconnect("oil_state_changed", _on_oil_gas_state_changed)
	_unbind_v15_directors()
	if _atc_panel_view != null and is_instance_valid(_atc_panel_view) and _atc_panel_view.has_signal("toast_requested"):
		if _atc_panel_view.is_connected("toast_requested", _on_atc_panel_toast):
			_atc_panel_view.disconnect("toast_requested", _on_atc_panel_toast)
	if _sar_mgr_ref != null and is_instance_valid(_sar_mgr_ref) and _sar_mgr_ref.has_signal("sar_state_changed"):
		if _sar_mgr_ref.is_connected("sar_state_changed", _on_sar_state_changed):
			_sar_mgr_ref.disconnect("sar_state_changed", _on_sar_state_changed)
	if _meeting_mgr_ref != null and is_instance_valid(_meeting_mgr_ref):
		if _meeting_mgr_ref.has_signal("meeting_state_changed") and _meeting_mgr_ref.is_connected("meeting_state_changed", _on_meeting_or_delegation_changed):
			_meeting_mgr_ref.disconnect("meeting_state_changed", _on_meeting_or_delegation_changed)
		if _meeting_mgr_ref.has_signal("delegation_state_changed") and _meeting_mgr_ref.is_connected("delegation_state_changed", _on_meeting_or_delegation_changed):
			_meeting_mgr_ref.disconnect("delegation_state_changed", _on_meeting_or_delegation_changed)
	_fleet_cmd_ref = null
	_exercise_dir_ref = null
	_patrol_mgr_ref = null
	_su30_sq_ref = null
	_atc_ctrl_ref = null
	_c4isr_net_ref = null
	_sar_mgr_ref = null
	_meeting_mgr_ref = null
	_sar_card_timer_lbl = null
	_sar_card_detail_lbl = null
	_ops_sc = null
	_ops_vb = null
	_ops_active_card_vb = null
	_ops_active_progress_bar = null
	_ops_active_status_lbl = null
	_ops_catalog_grid = null
	_ops_feedback_lbl = null
	_ops_patrol_toggle_btn = null
	_ops_patrol_host = null
	_ops_sar_toggle_btn = null
	_ops_log_vb = null
	_daily_inbox_card = null
	_daily_inbox_vb = null
	_daily_inbox_feedback_lbl = null
	_stories_sc = null
	_stories_vb = null
	_daily_life_ref = null
	_phys_ops_ref = null
	_atc_panel_view = null
	_player_ref = null
	_jeep_ref = null
	_kamaz_ref = null
	_living_ai_ref = null
	_map_focus_btns.clear()
	_map_preset_btns.clear()
	_map_drawer_tab_btns.clear()
	_map_layer_btns.clear()
	_map_target_btns.clear()
	_map_activity_btns.clear()
	_map_air_activity_btns.clear()
	_map_card_btns.clear()
	_active_vessel_info.clear()
	_selected_poi.clear()
	_has_live_player_pos = false
	_fc_formation_btns.clear()
	_fc_roe_btns.clear()
	_fc_depth_btns.clear()
	_fc_compact_btns.clear()
	_ex_scenario_btns.clear()
	_ex_force_btns.clear()
	_approval_filter_btns.clear()
	_personnel_unit_btns.clear()
	_personnel_kpi_lbls.clear()
	_patrol_sector_btns.clear()
	_patrol_dispatch_btns.clear()
	_patrol_active_card_widgets.clear()
	_log_stock_bars.clear()
	_log_stock_pct_lbls.clear()
	_log_route_btns.clear()
	_oil_well_cell_lbls.clear()
	_pending_thumb_loads.clear()
	_photo_thumb_cache.clear()
	_pa_outfit_chip_btns.clear()
	_lbl_pa_outfit_status = null
	_tab_buttons.clear()
	_tab_pages.clear()
	_last_hq179_ka27_btn_tier = -1
	_card_rth_last_is_su = -1


func _get_fleet_command_manager() -> Node:
	if _fleet_cmd_ref != null and is_instance_valid(_fleet_cmd_ref):
		return _fleet_cmd_ref
	if IslandCommandManager != null and IslandCommandManager.has_method("get_fleet_command_manager"):
		var fcm_v: Variant = IslandCommandManager.call("get_fleet_command_manager")
		if fcm_v is Node and is_instance_valid(fcm_v as Node):
			_fleet_cmd_ref = fcm_v as Node
			return _fleet_cmd_ref
	var tree := get_tree()
	if tree != null:
		var n := tree.get_first_node_in_group("fleet_command_manager")
		if n != null and is_instance_valid(n):
			_fleet_cmd_ref = n
			return _fleet_cmd_ref
	return null


func _get_exercise_director() -> Node:
	if _exercise_dir_ref != null and is_instance_valid(_exercise_dir_ref):
		return _exercise_dir_ref
	var tree := get_tree()
	if tree != null:
		var n := tree.get_first_node_in_group("live_fire_exercise_director")
		if n != null and is_instance_valid(n):
			_exercise_dir_ref = n
			return _exercise_dir_ref
	return null


func _get_patrol_manager() -> Node:
	if _patrol_mgr_ref != null and is_instance_valid(_patrol_mgr_ref):
		return _patrol_mgr_ref
	if IslandCommandManager != null and IslandCommandManager.has_method("get_patrol_manager"):
		var pm_v: Variant = IslandCommandManager.call("get_patrol_manager")
		if pm_v is Node and is_instance_valid(pm_v as Node):
			_patrol_mgr_ref = pm_v as Node
			return _patrol_mgr_ref
	var tree := get_tree()
	if tree != null:
		var n := tree.get_first_node_in_group("patrol_mission_manager")
		if n != null and is_instance_valid(n):
			_patrol_mgr_ref = n
			return _patrol_mgr_ref
	return null


func _get_su30_squadron() -> Node:
	if _su30_sq_ref != null and is_instance_valid(_su30_sq_ref):
		return _su30_sq_ref
	if IslandCommandManager != null and IslandCommandManager.has_method("get_su30_squadron"):
		var sq_v: Variant = IslandCommandManager.call("get_su30_squadron")
		if sq_v is Node and is_instance_valid(sq_v as Node):
			_su30_sq_ref = sq_v as Node
			return _su30_sq_ref
	var tree := get_tree()
	if tree != null:
		var n := tree.get_first_node_in_group("su30_squadron")
		if n != null and is_instance_valid(n):
			_su30_sq_ref = n
			return _su30_sq_ref
	return null


func _get_atc_controller() -> Node:
	if _atc_ctrl_ref != null and is_instance_valid(_atc_ctrl_ref):
		return _atc_ctrl_ref
	var tree := get_tree()
	if tree != null:
		var n := tree.get_first_node_in_group("airfield_atc_controller")
		if n != null and is_instance_valid(n):
			_atc_ctrl_ref = n
			return _atc_ctrl_ref
	return null


func _get_c4isr_network() -> Node:
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref):
		return _c4isr_net_ref
	var tree := get_tree()
	if tree != null:
		var n := tree.get_first_node_in_group("airspace_c4isr_network")
		if n != null and is_instance_valid(n):
			_c4isr_net_ref = n
			return _c4isr_net_ref
	return null


func _get_sar_manager() -> Node:
	if _sar_mgr_ref != null and is_instance_valid(_sar_mgr_ref):
		return _sar_mgr_ref
	var tree := get_tree()
	if tree != null:
		var n := tree.get_first_node_in_group("maritime_sar_manager")
		if n != null and is_instance_valid(n):
			_sar_mgr_ref = n
			if _sar_mgr_ref.has_signal("sar_state_changed") and not _sar_mgr_ref.is_connected("sar_state_changed", _on_sar_state_changed):
				_sar_mgr_ref.connect("sar_state_changed", _on_sar_state_changed)
			return _sar_mgr_ref
	return null


func _bind_sar_manager_if_ready() -> void:
	_get_sar_manager()


func _get_meeting_manager() -> Node:
	if _meeting_mgr_ref != null and is_instance_valid(_meeting_mgr_ref):
		return _meeting_mgr_ref
	var found: Node = null
	var tree: SceneTree = get_tree()
	if tree != null:
		found = tree.get_first_node_in_group("hq_meeting_manager")
	if found == null:
		var par: Node = get_parent()
		if par != null and is_instance_valid(par):
			if par.has_method("get_meeting_manager"):
				var mv: Variant = par.call("get_meeting_manager")
				if mv is Node and is_instance_valid(mv as Node):
					found = mv as Node
			if found == null:
				found = par.get_node_or_null("HQMeetingManager")
	if found == null and tree != null and tree.current_scene != null:
		var cur_sc: Node = tree.current_scene
		if cur_sc.has_method("get_meeting_manager"):
			var mv2: Variant = cur_sc.call("get_meeting_manager")
			if mv2 is Node and is_instance_valid(mv2 as Node):
				found = mv2 as Node
		if found == null:
			found = cur_sc.get_node_or_null("HQMeetingManager")
	if found != null and is_instance_valid(found):
		_meeting_mgr_ref = found
		if _meeting_mgr_ref.has_signal("meeting_state_changed") and not _meeting_mgr_ref.is_connected("meeting_state_changed", _on_meeting_or_delegation_changed):
			_meeting_mgr_ref.connect("meeting_state_changed", _on_meeting_or_delegation_changed)
		if _meeting_mgr_ref.has_signal("delegation_state_changed") and not _meeting_mgr_ref.is_connected("delegation_state_changed", _on_meeting_or_delegation_changed):
			_meeting_mgr_ref.connect("delegation_state_changed", _on_meeting_or_delegation_changed)
		return _meeting_mgr_ref
	return null


func _bind_meeting_manager_if_ready() -> void:
	_get_meeting_manager()


func _on_meeting_or_delegation_changed(_state: Dictionary) -> void:
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops":
		_refresh_events_subpanel()
	else:
		_events_tab_dirty = true


func _on_calendar_date_changed(_cal: Dictionary) -> void:
	if visible and _active_tab == TAB_PROFILE:
		_refresh_profile_tab()
	elif visible and _active_tab == TAB_MISSIONS:
		if _missions_mode == "ops":
			_refresh_ops_subpanel(true)
		elif _missions_mode == "inbox":
			_refresh_approvals_tab()
		elif _missions_mode == "stories":
			_refresh_stories_subpanel()
	else:
		_events_tab_dirty = true
		_ops_tab_dirty = true
		_stories_tab_dirty = true


func _on_sar_state_changed(_snap: Dictionary) -> void:
	_update_approval_tab_badge()
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops":
		_refresh_events_subpanel()
	else:
		_events_tab_dirty = true
	if visible and _active_tab == TAB_MAP and _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_garrison_order_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_refresh_island_logistics_tab()


func _on_fleet_status_changed() -> void:
	if not visible:
		_navy_tab_dirty = true
		_air_tab_dirty = true
		return
	if _active_tab == TAB_NAVY and _navy_mode == "fleet":
		_refresh_navy_fleet_tab()
	else:
		_navy_tab_dirty = true
	if _active_tab == TAB_AIR and _air_mode == "squadron":
		_refresh_air_squadron_tab()
	else:
		_air_tab_dirty = true
	if _active_tab == TAB_MISSIONS and _missions_mode == "ops" and _ops_patrol_expanded:
		_refresh_patrol_subpanel(false)


func _on_civic_tasks_changed() -> void:
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops":
		_refresh_events_subpanel()
	else:
		_events_tab_dirty = true


func _on_life_data_changed() -> void:
	_sync_approval_counts_from_manager()
	if visible and _active_tab == TAB_ISLAND:
		if _island_mode == "oil_gas":
			_refresh_oil_gas_subpage()
		elif _island_mode == "civic":
			_refresh_civic_tab()
	elif visible and _active_tab == TAB_MISSIONS:
		if _missions_mode == "inbox":
			_refresh_approvals_tab()
		elif _missions_mode == "ops":
			_refresh_events_subpanel()
	elif visible and _active_tab == TAB_PROFILE:
		_refresh_profile_tab()
	else:
		_civic_tab_dirty = true
		_events_tab_dirty = true


func _on_oil_gas_state_changed() -> void:
	if not visible:
		return
	if _active_tab == TAB_ISLAND and _island_mode == "oil_gas":
		_refresh_oil_gas_subpage()
	elif _active_tab == TAB_AIR and _air_mode == "squadron":
		_refresh_air_squadron_tab()
	elif _active_tab == TAB_MAP and _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_approvals_changed(pending_count: int, urgent_count: int) -> void:
	_approval_pending_count = maxi(0, pending_count)
	_approval_urgent_count = maxi(0, urgent_count)
	_update_approval_tab_badge()
	if not _suppress_approvals_signal_refresh and visible and _active_tab == TAB_MISSIONS:
		if _missions_mode == "inbox":
			_refresh_approvals_tab()
		elif _missions_mode == "ops":
			_refresh_events_subpanel()


func _on_personnel_changed() -> void:
	_sync_personnel_mode_button_count()
	if not visible:
		return
	if _active_tab == TAB_ISLAND and _island_mode == "personnel" and not _suppress_personnel_signal_refresh:
		_refresh_personnel_tab()
	elif _active_tab == TAB_MISSIONS and _missions_mode == "inbox" and not _suppress_approvals_signal_refresh:
		_refresh_approvals_tab()


func _on_logistics_mission_changed(_state: Dictionary) -> void:
	_refresh_logistics_card()
	if visible and _active_tab == TAB_MAP and _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_warehouse_stock_changed(_stock_key: String, _new_value: int) -> void:
	_refresh_logistics_card()
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops" and _ops_patrol_expanded:
		_refresh_patrol_subpanel(false)


func _sync_approval_counts_from_manager() -> void:
	if IslandCommandManager != null and IslandCommandManager.has_method("get_approval_counts"):
		var cnt_v: Variant = IslandCommandManager.call("get_approval_counts")
		if cnt_v is Dictionary:
			var cnt := cnt_v as Dictionary
			_approval_pending_count = maxi(0, int(cnt.get("pending", 0)))
			_approval_urgent_count = maxi(0, int(cnt.get("urgent", 0)))
	_update_approval_tab_badge()


func _on_commander_stats_changed() -> void:
	if visible and _active_tab == TAB_PROFILE:
		_refresh_profile_tab()


func _on_photo_saved(_entry: Dictionary) -> void:
	if visible and _active_tab == TAB_PROFILE:
		_refresh_profile_tab()


func _on_phuong_anh_outfit_changed(_outfit_id: String) -> void:
	_sync_pa_outfit_chips()


func _on_pa_outfit_chip_pressed(outfit_id: String) -> void:
	if GameState != null and GameState.has_method("set_phuong_anh_outfit_override"):
		GameState.set_phuong_anh_outfit_override(outfit_id)
	_sync_pa_outfit_chips()


func _sync_pa_outfit_chips() -> void:
	var cur_id := GameState.phuong_anh_outfit_override if GameState != null else "auto"
	if _lbl_pa_outfit_status != null and is_instance_valid(_lbl_pa_outfit_status):
		var cur_lbl := GameState.get_phuong_anh_outfit_label(cur_id) if (GameState != null and GameState.has_method("get_phuong_anh_outfit_label")) else "Tự Động Theo Lịch"
		_lbl_pa_outfit_status.text = "Đổi trang phục Vợ Phương Anh: %s" % cur_lbl
	for oid_v: Variant in _pa_outfit_chip_btns.keys():
		var oid := str(oid_v)
		var btn := _pa_outfit_chip_btns[oid_v] as Button
		if btn == null or not is_instance_valid(btn):
			continue
		var active := (oid == cur_id)
		var st: StyleBox = _style_btn_compact_gold if active else _style_btn_compact
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.62) if active else Color(0.90, 0.96, 1.0))


func _apply_scroll_pass_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if not (ctrl is ScrollBar):
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_apply_scroll_pass_filters(child)


func _detach_scroll_guard(sc: ScrollContainer) -> void:
	if sc == null:
		return
	var g := sc.get_node_or_null("TouchScrollGuard")
	if g != null:
		sc.remove_child(g)
		g.queue_free()


func _init_styles() -> void:
	_style_panel = StyleBoxFlat.new()
	_style_panel.bg_color = Color(0.03, 0.08, 0.15, 0.95)
	_style_panel.border_width_left = 2
	_style_panel.border_width_top = 2
	_style_panel.border_width_right = 2
	_style_panel.border_width_bottom = 2
	_style_panel.border_color = Color(0.32, 0.80, 0.96, 0.82)
	_style_panel.corner_radius_top_left = 18
	_style_panel.corner_radius_top_right = 18
	_style_panel.corner_radius_bottom_right = 18
	_style_panel.corner_radius_bottom_left = 18

	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.05, 0.13, 0.23, 0.88)
	_style_card.border_width_left = 1
	_style_card.border_width_top = 1
	_style_card.border_width_right = 1
	_style_card.border_width_bottom = 1
	_style_card.border_color = Color(0.28, 0.68, 0.86, 0.45)
	_style_card.corner_radius_top_left = 10
	_style_card.corner_radius_top_right = 10
	_style_card.corner_radius_bottom_right = 10
	_style_card.corner_radius_bottom_left = 10
	_style_card.content_margin_left = 12.0
	_style_card.content_margin_top = 8.0
	_style_card.content_margin_right = 12.0
	_style_card.content_margin_bottom = 8.0

	_style_btn = _style_card.duplicate() as StyleBoxFlat
	_style_btn.bg_color = Color(0.06, 0.17, 0.30, 0.92)
	_style_btn.border_color = Color(0.34, 0.84, 0.98, 0.72)

	_style_btn_active = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_active.bg_color = Color(0.12, 0.36, 0.48, 0.98)
	_style_btn_active.border_color = Color(0.96, 0.82, 0.32, 0.95)

	_style_btn_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_gold.bg_color = Color(0.20, 0.15, 0.04, 0.94)
	_style_btn_gold.border_color = Color(0.96, 0.80, 0.28, 0.92)

	_style_btn_danger = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_danger.bg_color = Color(0.36, 0.10, 0.12, 0.94)
	_style_btn_danger.border_color = Color(1.0, 0.48, 0.40, 0.95)

	_style_btn_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_pressed.bg_color = Color(0.18, 0.48, 0.64, 0.98)

	_style_btn_disabled = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_disabled.bg_color = Color(0.06, 0.14, 0.24, 0.88)
	_style_btn_disabled.border_color = Color(0.42, 0.68, 0.84, 0.62)
	_style_btn_disabled.set_border_width_all(1)

	_style_tab_compact = _style_btn.duplicate() as StyleBoxFlat
	_style_tab_compact.set_corner_radius_all(7)
	_style_tab_compact.content_margin_left = 3.0
	_style_tab_compact.content_margin_top = 4.0
	_style_tab_compact.content_margin_right = 3.0
	_style_tab_compact.content_margin_bottom = 4.0

	_style_tab_compact_active = _style_btn_active.duplicate() as StyleBoxFlat
	_style_tab_compact_active.set_corner_radius_all(7)
	_style_tab_compact_active.content_margin_left = 3.0
	_style_tab_compact_active.content_margin_top = 4.0
	_style_tab_compact_active.content_margin_right = 3.0
	_style_tab_compact_active.content_margin_bottom = 4.0

	_style_tab_urgent = _style_btn.duplicate() as StyleBoxFlat
	_style_tab_urgent.bg_color = Color(0.28, 0.08, 0.10, 0.96)
	_style_tab_urgent.border_color = Color(1.0, 0.28, 0.22, 0.96)
	_style_tab_urgent.set_border_width_all(2)

	_style_tab_urgent_active = _style_btn_active.duplicate() as StyleBoxFlat
	_style_tab_urgent_active.bg_color = Color(0.38, 0.12, 0.14, 0.98)
	_style_tab_urgent_active.border_color = Color(1.0, 0.34, 0.24, 1.0)
	_style_tab_urgent_active.set_border_width_all(2)

	_style_tab_compact_urgent = _style_tab_compact.duplicate() as StyleBoxFlat
	_style_tab_compact_urgent.bg_color = Color(0.28, 0.08, 0.10, 0.96)
	_style_tab_compact_urgent.border_color = Color(1.0, 0.28, 0.22, 0.96)
	_style_tab_compact_urgent.set_border_width_all(2)

	_style_tab_compact_urgent_active = _style_tab_compact_active.duplicate() as StyleBoxFlat
	_style_tab_compact_urgent_active.bg_color = Color(0.38, 0.12, 0.14, 0.98)
	_style_tab_compact_urgent_active.border_color = Color(1.0, 0.34, 0.24, 1.0)
	_style_tab_compact_urgent_active.set_border_width_all(2)

	_style_btn_compact = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_compact.set_corner_radius_all(8)
	_style_btn_compact.content_margin_left = 6.0
	_style_btn_compact.content_margin_top = 4.0
	_style_btn_compact.content_margin_right = 6.0
	_style_btn_compact.content_margin_bottom = 4.0

	_style_btn_compact_active = _style_btn_active.duplicate() as StyleBoxFlat
	_style_btn_compact_active.set_corner_radius_all(8)
	_style_btn_compact_active.content_margin_left = 6.0
	_style_btn_compact_active.content_margin_top = 4.0
	_style_btn_compact_active.content_margin_right = 6.0
	_style_btn_compact_active.content_margin_bottom = 4.0

	_style_btn_compact_gold = _style_btn_gold.duplicate() as StyleBoxFlat
	_style_btn_compact_gold.set_corner_radius_all(8)
	_style_btn_compact_gold.content_margin_left = 6.0
	_style_btn_compact_gold.content_margin_top = 4.0
	_style_btn_compact_gold.content_margin_right = 6.0
	_style_btn_compact_gold.content_margin_bottom = 4.0

	_style_btn_compact_cyan = _style_btn_compact_active.duplicate() as StyleBoxFlat
	_style_btn_compact_cyan.bg_color = Color(0.08, 0.30, 0.42, 0.98)
	_style_btn_compact_cyan.border_color = Color(0.28, 0.90, 1.0, 0.96)

	_style_btn_compact_emerald = _style_btn_compact_active.duplicate() as StyleBoxFlat
	_style_btn_compact_emerald.bg_color = Color(0.06, 0.28, 0.22, 0.98)
	_style_btn_compact_emerald.border_color = Color(0.26, 0.98, 0.72, 0.96)

	_style_btn_compact_danger = _style_btn_danger.duplicate() as StyleBoxFlat
	_style_btn_compact_danger.set_corner_radius_all(8)
	_style_btn_compact_danger.content_margin_left = 5.0
	_style_btn_compact_danger.content_margin_top = 4.0
	_style_btn_compact_danger.content_margin_right = 5.0
	_style_btn_compact_danger.content_margin_bottom = 4.0

	_style_btn_compact_disabled = _style_btn_compact.duplicate() as StyleBoxFlat
	_style_btn_compact_disabled.bg_color = Color(0.06, 0.14, 0.24, 0.88)
	_style_btn_compact_disabled.border_color = Color(0.42, 0.68, 0.84, 0.62)
	_style_btn_compact_disabled.set_border_width_all(1)

	_style_btn_amber_tactical = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_amber_tactical.bg_color = Color(0.46, 0.19, 0.04, 0.96)
	_style_btn_amber_tactical.border_color = Color(1.0, 0.68, 0.20, 0.98)
	_style_btn_amber_tactical.set_border_width_all(2)
	_style_btn_amber_tactical.set_corner_radius_all(9)
	_style_btn_amber_tactical.content_margin_left = 8.0
	_style_btn_amber_tactical.content_margin_top = 5.0
	_style_btn_amber_tactical.content_margin_right = 8.0
	_style_btn_amber_tactical.content_margin_bottom = 5.0

	_style_btn_exercise_start = _style_btn_danger.duplicate() as StyleBoxFlat
	_style_btn_exercise_start.bg_color = Color(0.46, 0.11, 0.10, 0.97)
	_style_btn_exercise_start.border_color = Color(1.0, 0.84, 0.28, 0.98)
	_style_btn_exercise_start.set_border_width_all(2)

	_style_chip_off = _style_btn_compact.duplicate() as StyleBoxFlat
	_style_chip_off.bg_color = Color(0.04, 0.09, 0.16, 0.72)
	_style_chip_off.border_color = Color(0.24, 0.44, 0.58, 0.42)

	_style_bda_cell = _style_card.duplicate() as StyleBoxFlat
	_style_bda_cell.bg_color = Color(0.03, 0.09, 0.17, 0.92)
	_style_bda_cell.border_color = Color(0.28, 0.66, 0.84, 0.48)
	_style_bda_cell.set_corner_radius_all(8)
	_style_bda_cell.content_margin_left = 8.0
	_style_bda_cell.content_margin_top = 5.0
	_style_bda_cell.content_margin_right = 8.0
	_style_bda_cell.content_margin_bottom = 5.0

	_style_approval_urgent_card = _style_card.duplicate() as StyleBoxFlat
	_style_approval_urgent_card.bg_color = Color(0.24, 0.06, 0.08, 0.94)
	_style_approval_urgent_card.border_color = Color(1.0, 0.42, 0.24, 0.96)
	_style_approval_urgent_card.set_border_width_all(2)

	_style_approval_routine_card = _style_card.duplicate() as StyleBoxFlat
	_style_approval_routine_card.bg_color = Color(0.05, 0.13, 0.23, 0.92)
	_style_approval_routine_card.border_color = Color(0.34, 0.76, 0.94, 0.62)

	_style_approval_badge_urgent = StyleBoxFlat.new()
	_style_approval_badge_urgent.bg_color = Color(0.74, 0.14, 0.14, 0.96)
	_style_approval_badge_urgent.border_color = Color(1.0, 0.74, 0.34, 0.95)
	_style_approval_badge_urgent.set_border_width_all(1)
	_style_approval_badge_urgent.set_corner_radius_all(6)
	_style_approval_badge_urgent.content_margin_left = 7.0
	_style_approval_badge_urgent.content_margin_top = 2.0
	_style_approval_badge_urgent.content_margin_right = 7.0
	_style_approval_badge_urgent.content_margin_bottom = 2.0

	_style_approval_badge_routine = StyleBoxFlat.new()
	_style_approval_badge_routine.bg_color = Color(0.08, 0.24, 0.36, 0.94)
	_style_approval_badge_routine.border_color = Color(0.42, 0.84, 0.98, 0.75)
	_style_approval_badge_routine.set_border_width_all(1)
	_style_approval_badge_routine.set_corner_radius_all(6)
	_style_approval_badge_routine.content_margin_left = 7.0
	_style_approval_badge_routine.content_margin_top = 2.0
	_style_approval_badge_routine.content_margin_right = 7.0
	_style_approval_badge_routine.content_margin_bottom = 2.0

	_style_mood_badge_high = _style_approval_badge_routine.duplicate() as StyleBoxFlat
	_style_mood_badge_high.bg_color = Color(0.06, 0.25, 0.22, 0.94)
	_style_mood_badge_high.border_color = Color(0.38, 0.94, 0.78, 0.80)
	_style_mood_badge_high.content_margin_top = 1.0
	_style_mood_badge_high.content_margin_bottom = 1.0

	_style_mood_badge_steady = _style_approval_badge_routine.duplicate() as StyleBoxFlat
	_style_mood_badge_steady.bg_color = Color(0.07, 0.20, 0.34, 0.94)
	_style_mood_badge_steady.border_color = Color(0.46, 0.84, 1.0, 0.76)
	_style_mood_badge_steady.content_margin_top = 1.0
	_style_mood_badge_steady.content_margin_bottom = 1.0

	_style_mood_badge_tired = _style_approval_badge_routine.duplicate() as StyleBoxFlat
	_style_mood_badge_tired.bg_color = Color(0.32, 0.16, 0.06, 0.94)
	_style_mood_badge_tired.border_color = Color(1.0, 0.64, 0.28, 0.92)
	_style_mood_badge_tired.content_margin_top = 1.0
	_style_mood_badge_tired.content_margin_bottom = 1.0

	_style_stock_bar_bg = StyleBoxFlat.new()
	_style_stock_bar_bg.bg_color = Color(0.02, 0.06, 0.12, 0.92)
	_style_stock_bar_bg.border_color = Color(0.24, 0.54, 0.72, 0.50)
	_style_stock_bar_bg.set_border_width_all(1)
	_style_stock_bar_bg.set_corner_radius_all(4)

	_style_stock_bar_fill_ok = StyleBoxFlat.new()
	_style_stock_bar_fill_ok.bg_color = Color(0.26, 0.88, 0.62, 0.96)
	_style_stock_bar_fill_ok.set_corner_radius_all(3)

	_style_stock_bar_fill_warn = StyleBoxFlat.new()
	_style_stock_bar_fill_warn.bg_color = Color(0.98, 0.78, 0.24, 0.96)
	_style_stock_bar_fill_warn.set_corner_radius_all(3)

	_style_stock_bar_fill_low = StyleBoxFlat.new()
	_style_stock_bar_fill_low.bg_color = Color(0.96, 0.32, 0.26, 0.96)
	_style_stock_bar_fill_low.set_corner_radius_all(3)

	_style_ecdis_bar = StyleBoxFlat.new()
	_style_ecdis_bar.bg_color = Color(0.02, 0.07, 0.14, 0.88)
	_style_ecdis_bar.border_color = Color(0.32, 0.82, 0.96, 0.58)
	_style_ecdis_bar.set_border_width_all(1)
	_style_ecdis_bar.set_corner_radius_all(9)
	_style_ecdis_bar.content_margin_left = 5.0
	_style_ecdis_bar.content_margin_top = 3.0
	_style_ecdis_bar.content_margin_right = 5.0
	_style_ecdis_bar.content_margin_bottom = 3.0

	_style_ecdis_drawer = StyleBoxFlat.new()
	_style_ecdis_drawer.bg_color = Color(0.02, 0.07, 0.14, 0.90)
	_style_ecdis_drawer.border_color = Color(0.32, 0.82, 0.96, 0.68)
	_style_ecdis_drawer.set_border_width_all(1)
	_style_ecdis_drawer.set_corner_radius_all(10)
	_style_ecdis_drawer.content_margin_left = 8.0
	_style_ecdis_drawer.content_margin_top = 6.0
	_style_ecdis_drawer.content_margin_right = 8.0
	_style_ecdis_drawer.content_margin_bottom = 6.0

	_style_ecdis_card = StyleBoxFlat.new()
	_style_ecdis_card.bg_color = Color(0.02, 0.08, 0.16, 0.92)
	_style_ecdis_card.border_color = Color(0.38, 0.86, 0.98, 0.80)
	_style_ecdis_card.set_border_width_all(2)
	_style_ecdis_card.set_corner_radius_all(11)
	_style_ecdis_card.content_margin_left = 10.0
	_style_ecdis_card.content_margin_top = 6.0
	_style_ecdis_card.content_margin_right = 10.0
	_style_ecdis_card.content_margin_bottom = 6.0

	_style_ecdis_shallow_badge = StyleBoxFlat.new()
	_style_ecdis_shallow_badge.bg_color = Color(0.76, 0.12, 0.12, 0.96)
	_style_ecdis_shallow_badge.border_color = Color(1.0, 0.72, 0.34, 0.96)
	_style_ecdis_shallow_badge.set_border_width_all(1)
	_style_ecdis_shallow_badge.set_corner_radius_all(5)
	_style_ecdis_shallow_badge.content_margin_left = 6.0
	_style_ecdis_shallow_badge.content_margin_top = 2.0
	_style_ecdis_shallow_badge.content_margin_right = 6.0
	_style_ecdis_shallow_badge.content_margin_bottom = 2.0

	_style_ecdis_btn = StyleBoxFlat.new()
	_style_ecdis_btn.bg_color = Color(0.05, 0.15, 0.27, 0.90)
	_style_ecdis_btn.border_color = Color(0.32, 0.80, 0.96, 0.62)
	_style_ecdis_btn.set_border_width_all(1)
	_style_ecdis_btn.set_corner_radius_all(7)
	_style_ecdis_btn.content_margin_left = 6.0
	_style_ecdis_btn.content_margin_top = 3.0
	_style_ecdis_btn.content_margin_right = 6.0
	_style_ecdis_btn.content_margin_bottom = 3.0

	_style_ecdis_btn_active = _style_ecdis_btn.duplicate() as StyleBoxFlat
	_style_ecdis_btn_active.bg_color = Color(0.11, 0.36, 0.50, 0.96)
	_style_ecdis_btn_active.border_color = Color(0.98, 0.84, 0.34, 0.96)

	_style_ecdis_btn_gold = _style_ecdis_btn.duplicate() as StyleBoxFlat
	_style_ecdis_btn_gold.bg_color = Color(0.24, 0.18, 0.04, 0.94)
	_style_ecdis_btn_gold.border_color = Color(1.0, 0.86, 0.34, 0.96)

	_style_ecdis_btn_danger = _style_ecdis_btn.duplicate() as StyleBoxFlat
	_style_ecdis_btn_danger.bg_color = Color(0.40, 0.10, 0.12, 0.94)
	_style_ecdis_btn_danger.border_color = Color(1.0, 0.46, 0.38, 0.96)


func _make_btn(txt: String, min_sz: Vector2, style: StyleBox = null, col: Color = Color(0.95, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_disabled_color", Color(0.76, 0.86, 0.94, 0.88))
	var st := style if style != null else _style_btn
	var is_compact_st: bool = (
		st == _style_btn_compact
		or st == _style_btn_compact_active
		or st == _style_btn_compact_gold
		or st == _style_btn_compact_cyan
		or st == _style_btn_compact_emerald
		or st == _style_btn_compact_danger
	)
	var st_disabled: StyleBox = _style_btn_compact_disabled if is_compact_st else _style_btn_disabled
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if st_disabled != null:
		b.add_theme_stylebox_override("disabled", st_disabled)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(b, icon_id, 18, icon_tint)
		b.add_theme_color_override("icon_disabled_color", Color(0.76, 0.86, 0.94, 0.84))
	b.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return b


func _build_tablet_ui() -> void:
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.01, 0.03, 0.06, 0.64)
	add_child(dimmer)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_safe_root)

	_frame = PanelContainer.new()
	_frame.name = "TabletFrame"
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.offset_left = 8.0
	_frame.offset_top = 4.0
	_frame.offset_right = -8.0
	_frame.offset_bottom = -4.0
	_frame.add_theme_stylebox_override("panel", _style_panel)
	_safe_root.add_child(_frame)

	_root_margin = MarginContainer.new()
	_root_margin.add_theme_constant_override("margin_left", 14)
	_root_margin.add_theme_constant_override("margin_top", 10)
	_root_margin.add_theme_constant_override("margin_right", 14)
	_root_margin.add_theme_constant_override("margin_bottom", 10)
	_frame.add_child(_root_margin)

	_root_vb = VBoxContainer.new()
	_root_vb.add_theme_constant_override("separation", 8)
	_root_margin.add_child(_root_vb)

	# Header + 7 Unified App Tabs + Close Button (scales cleanly to <= 600px at 812x375 @ 1.30x!)
	_top_bar = HBoxContainer.new()
	_top_bar.add_theme_constant_override("separation", 6)
	_root_vb.add_child(_top_bar)

	for i in range(TAB_DEFS.size()):
		var ti := i
		var td: Dictionary = TAB_DEFS[i]
		var tb := _make_btn(str(td["full"]), Vector2(0, 48), _style_btn, Color(0.95, 0.99, 1.0), str(td["icon"]), td["tint"] as Color)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.clip_text = true
		tb.pressed.connect(func() -> void:
			if ti == TAB_MISSIONS:
				if _is_maritime_sar_waiting_dispatch():
					_missions_mode = "ops"
					_ops_sar_expanded = true
					_sync_missions_mode_visuals()
				elif _approval_urgent_count > 0:
					_missions_mode = "inbox"
					_sync_missions_mode_visuals()
			select_tab(ti)
		)
		_top_bar.add_child(tb)
		_tab_buttons.append(tb)

	_btn_close = _make_btn("Đóng", Vector2(96, 48), _style_btn_danger, Color(1.0, 0.94, 0.92), "close", Color(1.0, 0.82, 0.78))
	_btn_close.tooltip_text = "Đóng Tablet"
	_btn_close.pressed.connect(close_tablet)
	_top_bar.add_child(_btn_close)

	# Content stack: 7 Unified Apps (0 Map, 1 Navy, 2 Air, 3 Island, 4 Missions, 5 Profile, 6 Settings)
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vb.add_child(body)

	_tab_pages.append(_build_tab_map(body))
	_tab_pages.append(_build_tab_navy(body))
	_tab_pages.append(_build_tab_air(body))
	_tab_pages.append(_build_tab_island(body))
	_tab_pages.append(_build_tab_missions(body))
	_tab_pages.append(_build_tab_profile(body))
	_tab_pages.append(_build_tab_settings(body))
	select_tab(TAB_MAP)


# ==============================================================================
# TAB 0 - ECDIS HAI DO & GPS HAM DOI (FULL-BLEED + 3 FLOATING OVERLAYS)
# ==============================================================================
func _build_tab_map(parent: Control) -> Control:
	_tab_map_root = Control.new()
	_tab_map_root.name = "TabMapECDISRoot"
	_tab_map_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_map_root.clip_contents = true
	parent.add_child(_tab_map_root)

	# Full-bleed interactive ECDIS chart canvas
	_map_canvas = ArchipelagoMapCanvas.new()
	_map_canvas.name = "ArchipelagoMapCanvas"
	_map_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_canvas.entity_selected.connect(_on_map_entity_selected)
	_map_canvas.fleet_map_tapped.connect(_on_fleet_map_tapped)
	_map_canvas.ruler_updated.connect(_on_map_ruler_updated)
	_map_canvas.follow_broken.connect(_sync_map_follow_buttons)
	_tab_map_root.add_child(_map_canvas)

	# ------------------------------------------------------------------
	# (a) Top Floating Focus & Preset Bar (translucent alpha ~0.88)
	# ------------------------------------------------------------------
	_map_top_bar = PanelContainer.new()
	_map_top_bar.name = "MapTopFloatingBar"
	_map_top_bar.anchor_left = 0.0
	_map_top_bar.anchor_right = 1.0
	_map_top_bar.anchor_top = 0.0
	_map_top_bar.anchor_bottom = 0.0
	_map_top_bar.offset_left = 8.0
	_map_top_bar.offset_top = 6.0
	_map_top_bar.offset_right = -8.0
	_map_top_bar.offset_bottom = 44.0
	_map_top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_top_bar.add_theme_stylebox_override("panel", _style_ecdis_bar)
	_tab_map_root.add_child(_map_top_bar)

	var top_outer := HBoxContainer.new()
	top_outer.add_theme_constant_override("separation", 4)
	top_outer.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_top_bar.add_child(top_outer)

	_map_top_sc = ScrollContainer.new()
	_map_top_sc.name = "MapTopFocusScroll"
	_map_top_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_top_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_top_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_map_top_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_map_top_sc.mouse_filter = Control.MOUSE_FILTER_PASS
	top_outer.add_child(_map_top_sc)

	_map_top_hb = HBoxContainer.new()
	_map_top_hb.add_theme_constant_override("separation", 4)
	_map_top_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_map_top_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	_map_top_sc.add_child(_map_top_hb)

	_map_focus_btns.clear()
	_btn_map_me = _make_btn("Tôi", Vector2(0, 36), _style_ecdis_btn, Color(1.0, 0.94, 0.48), "gps", Color(1.0, 0.90, 0.36))
	_btn_map_me.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_me.pressed.connect(_on_toggle_follow_player)
	_map_top_hb.add_child(_btn_map_me)
	_map_focus_btns.append(_btn_map_me)

	_btn_map_isl = _make_btn("Trường Sa", Vector2(0, 36), _style_ecdis_btn, Color(0.95, 0.99, 1.0))
	_btn_map_isl.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_isl.pressed.connect(func() -> void:
		_clear_map_follow()
		_map_canvas.set_island_view()
	)
	_map_top_hb.add_child(_btn_map_isl)
	_map_focus_btns.append(_btn_map_isl)

	_btn_map_mainland = _make_btn("Cảng Đất Liền", Vector2(0, 36), _style_ecdis_btn, Color(0.76, 0.96, 1.0))
	_btn_map_mainland.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_mainland.pressed.connect(func() -> void:
		_clear_map_follow()
		_map_canvas.focus_world_pos(Vector2(-60.0, -32.0), 1.15)
	)
	_map_top_hb.add_child(_btn_map_mainland)
	_map_focus_btns.append(_btn_map_mainland)

	_btn_map_arch = _make_btn("Quần Đảo", Vector2(0, 36), _style_ecdis_btn, Color(0.95, 0.99, 1.0))
	_btn_map_arch.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_arch.pressed.connect(func() -> void:
		_clear_map_follow()
		_map_canvas.set_archipelago_view()
	)
	_map_top_hb.add_child(_btn_map_arch)
	_map_focus_btns.append(_btn_map_arch)

	_btn_map_dk1 = _make_btn("DK1/15", Vector2(0, 36), _style_ecdis_btn, Color(1.0, 0.88, 0.44))
	_btn_map_dk1.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_dk1.pressed.connect(func() -> void:
		_clear_map_follow()
		_map_canvas.focus_world_pos(Vector2(1555.0, 1315.0), 0.55)
	)
	_map_top_hb.add_child(_btn_map_dk1)
	_map_focus_btns.append(_btn_map_dk1)

	_btn_map_rig = _make_btn("Đại Hùng", Vector2(0, 36), _style_ecdis_btn, Color(1.0, 0.72, 0.36))
	_btn_map_rig.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_rig.pressed.connect(func() -> void:
		_clear_map_follow()
		_map_canvas.focus_world_pos(Vector2(360.0, 2660.0), 0.42)
	)
	_map_top_hb.add_child(_btn_map_rig)
	_map_focus_btns.append(_btn_map_rig)

	var div1 := ColorRect.new()
	div1.custom_minimum_size = Vector2(1.0, 22.0)
	div1.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	div1.color = Color(0.32, 0.78, 0.94, 0.42)
	div1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_top_hb.add_child(div1)

	# 3 Segmented Quick Presets: Toi Gian | Hang Hai (default) | Tac Chien
	_map_preset_btns.clear()
	for pdef in MAP_PRESET_DEFS:
		var pid := str(pdef["id"])
		var bp := _make_btn(str(pdef["label"]), Vector2(0, 36), _style_ecdis_btn, Color(0.92, 0.98, 1.0))
		bp.mouse_filter = Control.MOUSE_FILTER_STOP
		bp.pressed.connect(func() -> void: apply_map_preset(pid))
		_map_top_hb.add_child(bp)
		_map_preset_btns[pid] = bp

	TouchScrollGuard.install(_map_top_sc)
	TouchScrollGuard.refresh_children(_map_top_sc)

	# Pinned strictly outside ScrollContainer at far right so "Lớp" can NEVER clip off-screen on narrow iPhones!
	_btn_map_layers = _make_btn("Lớp", Vector2(0, 36), _style_ecdis_btn_active, Color(0.95, 0.99, 1.0), "map", Color(0.45, 0.94, 1.0))
	_btn_map_layers.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_layers.pressed.connect(func() -> void: _toggle_map_drawer(-1))
	top_outer.add_child(_btn_map_layers)

	# Subtle top-center informational hint pill (MOUSE_FILTER_IGNORE -> never blocks chart!)
	_map_hint_pill = PanelContainer.new()
	_map_hint_pill.name = "MapHintPill"
	_map_hint_pill.anchor_left = 0.5
	_map_hint_pill.anchor_right = 0.5
	_map_hint_pill.anchor_top = 0.0
	_map_hint_pill.anchor_bottom = 0.0
	_map_hint_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_map_hint_pill.offset_top = 48.0
	_map_hint_pill.offset_bottom = 74.0
	_map_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_hint_pill.add_theme_stylebox_override("panel", _style_ecdis_bar)
	_map_hint_pill.visible = false
	_tab_map_root.add_child(_map_hint_pill)

	_lbl_map_sel = Label.new()
	_lbl_map_sel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_map_sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_map_sel.add_theme_font_size_override("font_size", 11)
	_lbl_map_sel.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	_lbl_map_sel.text = ""
	_map_hint_pill.add_child(_lbl_map_sel)

	# ------------------------------------------------------------------
	# (b) Right Floating Drawer: 3 Compact Tabs (Lớp (7) | Tuyến | Hoạt Động)
	# ------------------------------------------------------------------
	_map_drawer_panel = PanelContainer.new()
	_map_drawer_panel.name = "MapLayersDrawer"
	_map_drawer_panel.anchor_left = 1.0
	_map_drawer_panel.anchor_right = 1.0
	_map_drawer_panel.anchor_top = 0.0
	_map_drawer_panel.anchor_bottom = 1.0
	_map_drawer_panel.offset_left = -268.0
	_map_drawer_panel.offset_top = 50.0
	_map_drawer_panel.offset_right = -8.0
	_map_drawer_panel.offset_bottom = -8.0
	_map_drawer_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_drawer_panel.add_theme_stylebox_override("panel", _style_ecdis_drawer)
	_tab_map_root.add_child(_map_drawer_panel)

	var drawer_outer_vb := VBoxContainer.new()
	drawer_outer_vb.add_theme_constant_override("separation", 5)
	drawer_outer_vb.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_drawer_panel.add_child(drawer_outer_vb)

	var drawer_hdr := HBoxContainer.new()
	drawer_hdr.add_theme_constant_override("separation", 4)
	drawer_outer_vb.add_child(drawer_hdr)

	var lbl_dh := Label.new()
	lbl_dh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_dh.text = "HẢI ĐỒ ECDIS"
	lbl_dh.add_theme_font_size_override("font_size", 12)
	lbl_dh.add_theme_color_override("font_color", Color(0.46, 0.94, 1.0))
	drawer_hdr.add_child(lbl_dh)

	_btn_map_drawer_close = _make_btn("X", Vector2(36, 36), _style_ecdis_btn_danger, Color(1.0, 0.92, 0.90))
	_btn_map_drawer_close.add_theme_font_size_override("font_size", 11)
	_btn_map_drawer_close.pressed.connect(func() -> void: _toggle_map_drawer(0))
	drawer_hdr.add_child(_btn_map_drawer_close)

	# Compact 3-tab selector bar: Lớp (7) | Tuyến | Hoạt Động
	var drawer_tabs_hb := HBoxContainer.new()
	drawer_tabs_hb.name = "MapDrawerTabsBar"
	drawer_tabs_hb.add_theme_constant_override("separation", 4)
	drawer_outer_vb.add_child(drawer_tabs_hb)

	_map_drawer_tab_btns.clear()
	for dtdef in [
		{"id": "layers", "label": "Lớp (7)"},
		{"id": "routes", "label": "Tuyến"},
		{"id": "activity", "label": "Hoạt Động"},
	]:
		var dtid := str(dtdef["id"])
		var dtb := _make_btn(str(dtdef["label"]), Vector2(0, 36), _style_ecdis_btn, Color(0.94, 0.99, 1.0))
		dtb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dtb.clip_text = true
		dtb.add_theme_font_size_override("font_size", 11)
		dtb.pressed.connect(func() -> void: _select_map_drawer_tab(dtid))
		drawer_tabs_hb.add_child(dtb)
		_map_drawer_tab_btns[dtid] = dtb

	_map_drawer_sc = ScrollContainer.new()
	_map_drawer_sc.name = "MapDrawerScroll"
	_map_drawer_sc.scroll_deadzone = 18
	_map_drawer_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_drawer_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_drawer_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	drawer_outer_vb.add_child(_map_drawer_sc)

	_map_drawer_vb = VBoxContainer.new()
	_map_drawer_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_drawer_vb.add_theme_constant_override("separation", 5)
	_map_drawer_sc.add_child(_map_drawer_vb)

	# Drawer Tab 1: Lớp (7) — 7 Independent Layer / Tool Toggles
	_map_drawer_layers_vb = VBoxContainer.new()
	_map_drawer_layers_vb.name = "MapDrawerTabLayers"
	_map_drawer_layers_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_drawer_layers_vb.add_theme_constant_override("separation", 5)
	_map_drawer_vb.add_child(_map_drawer_layers_vb)

	_map_layer_btns.clear()
	for ldef in MAP_LAYER_DEFS:
		var lid := str(ldef["id"])
		var ltint: Color = ldef["tint"] as Color
		var lb := _make_btn(str(ldef["label"]), Vector2(0, 36), _style_ecdis_btn, Color(0.94, 0.98, 1.0), str(ldef["icon"]), ltint)
		lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lb.clip_text = true
		lb.add_theme_font_size_override("font_size", 11)
		UIIcons.apply_button_icon(lb, str(ldef["icon"]), 13, ltint)
		lb.add_theme_constant_override("h_separation", 5)
		lb.pressed.connect(func() -> void: _toggle_map_layer(lid))
		_map_drawer_layers_vb.add_child(lb)
		_map_layer_btns[lid] = lb

	# Drawer Tab 2: Tuyến — Sea-Tap Fleet Dispatch Targets + Clear Route
	_map_drawer_routes_vb = VBoxContainer.new()
	_map_drawer_routes_vb.name = "MapDrawerTabRoutes"
	_map_drawer_routes_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_drawer_routes_vb.add_theme_constant_override("separation", 6)
	_map_drawer_routes_vb.visible = false
	_map_drawer_vb.add_child(_map_drawer_routes_vb)

	var lbl_sec_b := Label.new()
	lbl_sec_b.text = "Chọn mục tiêu chạm mặt biển đặt tuyến (tối đa 4 điểm/tàu):"
	lbl_sec_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_sec_b.add_theme_font_size_override("font_size", 11)
	lbl_sec_b.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	_map_drawer_routes_vb.add_child(lbl_sec_b)

	var dispatch_flow := HFlowContainer.new()
	dispatch_flow.add_theme_constant_override("h_separation", 5)
	dispatch_flow.add_theme_constant_override("v_separation", 5)
	_map_drawer_routes_vb.add_child(dispatch_flow)

	_map_target_btns.clear()
	for td in MAP_TARGET_DEFS:
		var mode_id := str(td["id"])
		var b_tgt := _make_btn(str(td["label"]), Vector2(0, 36), _style_ecdis_btn, Color(0.95, 0.99, 1.0), str(td["icon"]), td["tint"] as Color)
		b_tgt.add_theme_font_size_override("font_size", 11)
		UIIcons.apply_button_icon(b_tgt, str(td["icon"]), 13, td["tint"] as Color)
		b_tgt.add_theme_constant_override("h_separation", 4)
		b_tgt.pressed.connect(func() -> void: _select_map_tap_mode(mode_id))
		dispatch_flow.add_child(b_tgt)
		_map_target_btns[mode_id] = b_tgt

	_btn_map_clear_route = _make_btn("Xóa Tuyến", Vector2(0, 36), _style_ecdis_btn_danger, Color(1.0, 0.92, 0.90), "close", Color(1.0, 0.68, 0.62))
	_btn_map_clear_route.add_theme_font_size_override("font_size", 11)
	UIIcons.apply_button_icon(_btn_map_clear_route, "close", 13, Color(1.0, 0.68, 0.62))
	_btn_map_clear_route.add_theme_constant_override("h_separation", 4)
	_btn_map_clear_route.pressed.connect(_on_clear_map_routes)
	dispatch_flow.add_child(_btn_map_clear_route)

	# Drawer Tab 3: Hoạt Động — All 7 Live Ships + 4 Aircraft Groups (zero per-frame node churn!)
	_map_drawer_activity_vb = VBoxContainer.new()
	_map_drawer_activity_vb.name = "MapDrawerTabActivity"
	_map_drawer_activity_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map_drawer_activity_vb.add_theme_constant_override("separation", 5)
	_map_drawer_activity_vb.visible = false
	_map_drawer_vb.add_child(_map_drawer_activity_vb)

	var lbl_sec_c := Label.new()
	lbl_sec_c.text = "HẢI QUÂN & TÀU BIỂN (7)"
	lbl_sec_c.add_theme_font_size_override("font_size", 10)
	lbl_sec_c.add_theme_color_override("font_color", Color(0.48, 0.96, 0.78))
	_map_drawer_activity_vb.add_child(lbl_sec_c)

	_map_activity_btns.clear()
	for vdef in MAP_ACTIVITY_VESSELS:
		var vid := str(vdef["id"])
		var vtint: Color = vdef["tint"] as Color
		var ab := _make_btn("%s | 0.0 km/h" % str(vdef["name"]), Vector2(0, 36), _style_ecdis_btn, Color(0.94, 0.98, 1.0), str(vdef["icon"]), vtint)
		ab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ab.clip_text = true
		ab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		ab.add_theme_font_size_override("font_size", 11)
		UIIcons.apply_button_icon(ab, str(vdef["icon"]), 13, vtint)
		ab.add_theme_constant_override("h_separation", 5)
		ab.pressed.connect(func() -> void: _focus_and_inspect_vessel(vid))
		_map_drawer_activity_vb.add_child(ab)
		_map_activity_btns[vid] = ab

	var lbl_sec_air := Label.new()
	lbl_sec_air.text = "KHÔNG QUÂN (4 NHÓM)"
	lbl_sec_air.add_theme_font_size_override("font_size", 10)
	lbl_sec_air.add_theme_color_override("font_color", Color(0.42, 0.94, 1.0))
	_map_drawer_activity_vb.add_child(lbl_sec_air)

	_map_air_activity_btns.clear()
	for adef in MAP_ACTIVITY_AIRCRAFT:
		var agid := str(adef["id"])
		var atint: Color = adef["tint"] as Color
		var aab := _make_btn("%s | Đậu sân đỗ" % str(adef["name"]), Vector2(0, 36), _style_ecdis_btn, Color(0.94, 0.98, 1.0), str(adef["icon"]), atint)
		aab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		aab.clip_text = true
		aab.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		aab.add_theme_font_size_override("font_size", 11)
		UIIcons.apply_button_icon(aab, str(adef["icon"]), 13, atint)
		aab.add_theme_constant_override("h_separation", 5)
		aab.pressed.connect(func() -> void: _focus_and_inspect_aircraft_group(agid))
		_map_drawer_activity_vb.add_child(aab)
		_map_air_activity_btns[agid] = aab

	_select_map_drawer_tab("layers")
	_apply_scroll_pass_filters(_map_drawer_vb)
	TouchScrollGuard.install(_map_drawer_sc)
	TouchScrollGuard.refresh_children(_map_drawer_sc)

	# ------------------------------------------------------------------
	# Compact Bottom-Right +/- Zoom Controls
	# ------------------------------------------------------------------
	_map_zoom_box = VBoxContainer.new()
	_map_zoom_box.name = "MapZoomControls"
	_map_zoom_box.anchor_left = 1.0
	_map_zoom_box.anchor_right = 1.0
	_map_zoom_box.anchor_top = 1.0
	_map_zoom_box.anchor_bottom = 1.0
	_map_zoom_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_map_zoom_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_map_zoom_box.add_theme_constant_override("separation", 4)
	_map_zoom_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_tab_map_root.add_child(_map_zoom_box)

	_btn_map_zin = _make_btn("+", Vector2(38, 36), _style_ecdis_btn, Color(0.96, 0.99, 1.0))
	_btn_map_zin.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_zin.add_theme_font_size_override("font_size", 16)
	_btn_map_zin.pressed.connect(func() -> void: _map_canvas.zoom_by(1.35))
	_map_zoom_box.add_child(_btn_map_zin)

	_btn_map_zout = _make_btn("-", Vector2(38, 36), _style_ecdis_btn, Color(0.96, 0.99, 1.0))
	_btn_map_zout.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_map_zout.add_theme_font_size_override("font_size", 16)
	_btn_map_zout.pressed.connect(func() -> void: _map_canvas.zoom_by(0.74))
	_map_zoom_box.add_child(_btn_map_zout)

	# ------------------------------------------------------------------
	# (c) Bottom Contextual Floating Action Card (HIDDEN until selection!)
	# ------------------------------------------------------------------
	_map_action_card = PanelContainer.new()
	_map_action_card.name = "MapContextualActionCard"
	_map_action_card.anchor_left = 0.0
	_map_action_card.anchor_right = 1.0
	_map_action_card.anchor_top = 1.0
	_map_action_card.anchor_bottom = 1.0
	_map_action_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_map_action_card.offset_left = 8.0
	_map_action_card.offset_right = -56.0
	_map_action_card.offset_top = -8.0
	_map_action_card.offset_bottom = -8.0
	_map_action_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_action_card.add_theme_stylebox_override("panel", _style_ecdis_card)
	_map_action_card.visible = false
	_tab_map_root.add_child(_map_action_card)

	var card_vb := VBoxContainer.new()
	card_vb.add_theme_constant_override("separation", 5)
	card_vb.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_action_card.add_child(card_vb)

	var card_hdr := HBoxContainer.new()
	card_hdr.add_theme_constant_override("separation", 6)
	card_vb.add_child(card_hdr)

	_ico_card_target = UIIcons.make_icon_rect("gps", 18, Color(1.0, 0.88, 0.36))
	card_hdr.add_child(_ico_card_target)

	_lbl_card_title = Label.new()
	_lbl_card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_card_title.clip_text = true
	_lbl_card_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_card_title.add_theme_font_size_override("font_size", 13)
	_lbl_card_title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56))
	card_hdr.add_child(_lbl_card_title)

	_badge_card_shallow = PanelContainer.new()
	_badge_card_shallow.name = "ShallowWarningBadge"
	_badge_card_shallow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_badge_card_shallow.add_theme_stylebox_override("panel", _style_ecdis_shallow_badge)
	_badge_card_shallow.visible = false
	card_hdr.add_child(_badge_card_shallow)

	var lbl_sh := Label.new()
	lbl_sh.text = "CẢNH BÁO NÔNG"
	lbl_sh.add_theme_font_size_override("font_size", 10)
	lbl_sh.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	_badge_card_shallow.add_child(lbl_sh)

	_btn_card_close = _make_btn("X", Vector2(36, 36), _style_ecdis_btn_danger, Color(1.0, 0.92, 0.90))
	_btn_card_close.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_close.add_theme_font_size_override("font_size", 11)
	_btn_card_close.pressed.connect(_close_map_action_card)
	card_hdr.add_child(_btn_card_close)

	_lbl_card_meta = Label.new()
	_lbl_card_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_card_meta.add_theme_font_size_override("font_size", 11)
	_lbl_card_meta.add_theme_color_override("font_color", Color(0.84, 0.95, 1.0))
	card_vb.add_child(_lbl_card_meta)

	var card_btns := HFlowContainer.new()
	card_btns.add_theme_constant_override("h_separation", 5)
	card_btns.add_theme_constant_override("v_separation", 4)
	card_vb.add_child(card_btns)

	_map_card_btns.clear()
	_btn_card_pin = _make_btn("Ghim GPS", Vector2(0, 36), _style_ecdis_btn_gold, Color(1.0, 0.95, 0.58), "gps", Color(1.0, 0.88, 0.40))
	_btn_card_pin.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_pin.pressed.connect(_on_pin_selected_poi)
	card_btns.add_child(_btn_card_pin)
	_map_card_btns.append(_btn_card_pin)

	_btn_card_sail = _make_btn("Lái Tới Đây", Vector2(0, 36), _style_ecdis_btn_active, Color(0.95, 0.99, 1.0), "helm", Color(0.38, 0.98, 0.78))
	_btn_card_sail.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_sail.pressed.connect(_on_sail_to_selected_target)
	card_btns.add_child(_btn_card_sail)
	_map_card_btns.append(_btn_card_sail)

	_btn_card_clear_pin = _make_btn("Bỏ Ghim", Vector2(0, 36), _style_ecdis_btn, Color(0.95, 0.99, 1.0), "close", Color(1.0, 0.65, 0.60))
	_btn_card_clear_pin.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_clear_pin.pressed.connect(func() -> void:
		if GameState != null:
			GameState.clear_gps_pin()
		_refresh_map_action_card(false)
		if _map_canvas != null:
			_map_canvas.queue_redraw()
	)
	card_btns.add_child(_btn_card_clear_pin)
	_map_card_btns.append(_btn_card_clear_pin)

	_btn_card_tp = _make_btn("Đi Nhanh", Vector2(0, 36), _style_ecdis_btn_active, Color(0.95, 0.99, 1.0), "bolt", Color(0.45, 0.95, 1.0))
	_btn_card_tp.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_tp.pressed.connect(_on_fast_travel_selected_poi)
	card_btns.add_child(_btn_card_tp)
	_map_card_btns.append(_btn_card_tp)

	_btn_card_rth = _make_btn("Tự Vào Cảng", Vector2(0, 36), _style_ecdis_btn_gold, Color(1.0, 0.95, 0.62), "anchor", Color(1.0, 0.86, 0.36))
	_btn_card_rth.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_rth.pressed.connect(func() -> void:
		var sid := str(_selected_poi.get("id", ""))
		if not sid.is_empty():
			_dispatch_ship_action(sid, "rth")
	)
	card_btns.add_child(_btn_card_rth)
	_map_card_btns.append(_btn_card_rth)

	_btn_card_patrol = _make_btn("Tuần Tra", Vector2(0, 36), _style_ecdis_btn_active, Color(0.94, 0.99, 1.0), "compass", Color(0.42, 0.94, 1.0))
	_btn_card_patrol.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_patrol.pressed.connect(func() -> void:
		var sid := str(_selected_poi.get("id", ""))
		if not sid.is_empty():
			_dispatch_ship_action(sid, "patrol")
	)
	card_btns.add_child(_btn_card_patrol)
	_map_card_btns.append(_btn_card_patrol)

	_btn_card_board = _make_btn("Lên Tàu", Vector2(0, 36), _style_ecdis_btn_active, Color(0.56, 1.0, 0.80), "helm", Color(0.46, 0.98, 0.72))
	_btn_card_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_board.pressed.connect(func() -> void:
		var sid := str(_selected_poi.get("id", ""))
		if not sid.is_empty():
			_dispatch_ship_action(sid, "board")
	)
	card_btns.add_child(_btn_card_board)
	_map_card_btns.append(_btn_card_board)

	_btn_card_obs_cam = _make_btn("Xem Camera", Vector2(0, 36), _style_ecdis_btn_active, Color(0.94, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	_btn_card_obs_cam.name = "BtnMapCardObserverCam"
	_btn_card_obs_cam.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_obs_cam.pressed.connect(func() -> void:
		var obs_id := str(_selected_poi.get("obs_id", _selected_poi.get("id", "")))
		if not obs_id.is_empty():
			close_tablet()
			aircraft_observer_requested.emit(obs_id)
	)
	card_btns.add_child(_btn_card_obs_cam)
	_map_card_btns.append(_btn_card_obs_cam)

	_btn_card_follow = _make_btn("Theo Dõi", Vector2(0, 36), _style_ecdis_btn, Color(0.94, 0.98, 1.0), "eye", Color(0.46, 0.94, 1.0))
	_btn_card_follow.mouse_filter = Control.MOUSE_FILTER_STOP
	_btn_card_follow.pressed.connect(_on_toggle_follow_selected_unit)
	card_btns.add_child(_btn_card_follow)
	_map_card_btns.append(_btn_card_follow)

	# Register all floating overlays with map canvas so iOS touches are NEVER swallowed!
	_map_canvas.register_overlay_control(_map_top_bar)
	_map_canvas.register_overlay_control(_map_drawer_panel)
	_map_canvas.register_overlay_control(_map_action_card)
	_map_canvas.register_overlay_control(_map_zoom_box)

	apply_map_preset("maritime")
	_select_map_tap_mode("personal")
	_refresh_map_activity_list()
	_layout_map_floating_overlays()
	return _tab_map_root


func set_live_player_world_pos(pos: Vector3, yaw: float, info: Dictionary = {}) -> void:
	if pos.is_finite():
		_live_player_pos = pos
	if is_finite(yaw):
		_live_player_yaw = yaw
	_has_live_player_pos = true
	if not info.is_empty():
		for k in info.keys():
			_active_vessel_info[k] = info[k]
	if _map_canvas != null:
		_map_canvas.set_live_player_state(_live_player_pos, _live_player_yaw, _active_vessel_info)
		if _map_canvas.follow_unit_id == "player":
			_map_canvas.focus_world_pos(Vector2(_live_player_pos.x, _live_player_pos.z))


func get_active_vessel_draft_m() -> float:
	return float(_active_vessel_info.get("draft_m", 0.0))


func is_depth_shallow_for_active_vessel(depth_m: float) -> bool:
	return depth_m < (get_active_vessel_draft_m() + 1.5)


func apply_map_preset(preset_id: String) -> void:
	if _map_canvas != null:
		_map_canvas.apply_preset(preset_id)
	_sync_map_preset_and_layer_buttons()


func _toggle_map_layer(layer_key: String) -> void:
	if _map_canvas == null:
		return
	match layer_key:
		"layer_navy_ships":
			_map_canvas.layer_navy_ships = not _map_canvas.layer_navy_ships
			_map_canvas.active_preset = "custom"
		"layer_fishing":
			_map_canvas.layer_fishing = not _map_canvas.layer_fishing
			_map_canvas.active_preset = "custom"
		"layer_aviation":
			_map_canvas.layer_aviation = not _map_canvas.layer_aviation
			_map_canvas.active_preset = "custom"
		"layer_c4isr_radar":
			_map_canvas.layer_c4isr_radar = not _map_canvas.layer_c4isr_radar
			_map_canvas.active_preset = "custom"
		"layer_island_pois":
			_map_canvas.layer_island_pois = not _map_canvas.layer_island_pois
			_map_canvas.active_preset = "custom"
		"layer_bathymetry_routes":
			_map_canvas.layer_bathymetry_routes = not _map_canvas.layer_bathymetry_routes
			_map_canvas.active_preset = "custom"
		"tool_ruler_ab":
			_map_canvas.tool_ruler_ab = not _map_canvas.tool_ruler_ab
			if _map_canvas.tool_ruler_ab:
				_map_canvas.clear_ruler()
				show_map_hint("Thước đo A <-> B: Chạm điểm A rồi điểm B trên hải đồ.")
			else:
				_map_canvas.clear_ruler()
				show_map_hint("Đã tắt thước đo A <-> B.")
	_sync_map_preset_and_layer_buttons()
	_map_canvas.queue_redraw()


func _sync_map_preset_and_layer_buttons() -> void:
	if _map_canvas == null:
		return
	for pid in _map_preset_btns.keys():
		var bp := _map_preset_btns[pid] as Button
		if bp == null:
			continue
		var is_on := (_map_canvas.active_preset == str(pid))
		var st := _style_ecdis_btn_active if is_on else _style_ecdis_btn
		bp.add_theme_stylebox_override("normal", st)
		bp.add_theme_stylebox_override("hover", st)
		bp.add_theme_color_override("font_color", Color(1.0, 0.96, 0.64) if is_on else Color(0.88, 0.95, 1.0))
	for ldef in MAP_LAYER_DEFS:
		var lid := str(ldef["id"])
		var lb := _map_layer_btns.get(lid, null) as Button
		if lb == null:
			continue
		var is_on := bool(_map_canvas.get(lid))
		var st := (_style_ecdis_btn_gold if lid == "tool_ruler_ab" else _style_ecdis_btn_active) if is_on else _style_chip_off
		lb.add_theme_stylebox_override("normal", st)
		lb.add_theme_stylebox_override("hover", st)
		lb.text = "%s [%s]" % [str(ldef["label"]), "BẬT" if is_on else "TẮT"]
		lb.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0) if is_on else Color(0.62, 0.74, 0.84))


func _toggle_map_drawer(force_state: int = -1) -> void:
	if _map_drawer_panel == null:
		return
	_map_drawer_user_toggled = true
	if force_state == 0:
		_map_drawer_panel.visible = false
	elif force_state == 1:
		_map_drawer_panel.visible = true
	else:
		_map_drawer_panel.visible = not _map_drawer_panel.visible
	if _map_drawer_panel.visible:
		_refresh_map_activity_list()
	_layout_map_floating_overlays()


func _layout_map_floating_overlays() -> void:
	var drawer_open := (_map_drawer_panel != null and _map_drawer_panel.visible)
	var drawer_w := 234.0 if _is_ultra_compact else (246.0 if _is_compact_tabs else 264.0)
	var top_bar_h := 42.0 if _is_ultra_compact else 46.0
	if _map_top_bar != null:
		_map_top_bar.offset_top = 4.0 if _is_ultra_compact else 6.0
		_map_top_bar.offset_bottom = _map_top_bar.offset_top + top_bar_h
	if _map_hint_pill != null:
		_map_hint_pill.offset_top = (_map_top_bar.offset_bottom + 4.0) if _map_top_bar != null else 46.0
		_map_hint_pill.offset_bottom = _map_hint_pill.offset_top + 24.0
	if _map_drawer_panel != null:
		_map_drawer_panel.offset_left = -(drawer_w + 8.0)
		_map_drawer_panel.offset_right = -8.0
		_map_drawer_panel.offset_top = (_map_top_bar.offset_bottom + 5.0) if _map_top_bar != null else 48.0
		_map_drawer_panel.offset_bottom = -8.0
	if _btn_map_layers != null:
		var lst := _style_ecdis_btn_active if drawer_open else _style_ecdis_btn
		_btn_map_layers.add_theme_stylebox_override("normal", lst)
		_btn_map_layers.add_theme_stylebox_override("hover", lst)
	var card_vis := (_map_action_card != null and _map_action_card.visible)
	var right_reserve := (drawer_w + 16.0) if drawer_open else 8.0
	if _map_zoom_box != null:
		_map_zoom_box.offset_right = -right_reserve
		_map_zoom_box.offset_left = -(right_reserve + (36.0 if _is_ultra_compact else 40.0))
		_map_zoom_box.offset_bottom = -8.0
		_map_zoom_box.offset_top = -8.0
	if _map_action_card != null:
		var card_right := right_reserve + (44.0 if _is_ultra_compact else 48.0)
		_map_action_card.offset_left = 8.0
		_map_action_card.offset_right = -card_right
		_map_action_card.offset_bottom = -8.0
		_map_action_card.offset_top = -8.0
	if _map_canvas != null:
		var dyn_card_h := 0.0
		if card_vis and _map_action_card != null:
			dyn_card_h = maxf(_map_action_card.size.y, _map_action_card.get_combined_minimum_size().y) + 12.0
			dyn_card_h = maxf(dyn_card_h, 88.0 if _is_ultra_compact else 98.0)
		_map_canvas.bottom_hud_lift_px = dyn_card_h
		_map_canvas.safe_inset_top = ((_map_top_bar.offset_bottom + 8.0) if _map_top_bar != null else 50.0)
		_map_canvas.safe_inset_right = (drawer_w + 68.0) if drawer_open else 22.0
		_map_canvas.safe_inset_bottom = maxf(dyn_card_h + 10.0, 28.0)
		_map_canvas.queue_redraw()
		if card_vis:
			call_deferred("_sync_map_action_card_lift")


func _sync_map_action_card_lift() -> void:
	if _map_canvas == null or _map_action_card == null or not _map_action_card.visible:
		return
	var h_actual := maxf(_map_action_card.size.y, _map_action_card.get_combined_minimum_size().y) + 12.0
	if absf(h_actual - _map_canvas.bottom_hud_lift_px) > 2.0:
		_map_canvas.bottom_hud_lift_px = h_actual
		_map_canvas.safe_inset_bottom = maxf(h_actual + 10.0, 28.0)
		_map_canvas.queue_redraw()


func _clear_map_follow() -> void:
	if _map_canvas != null and not _map_canvas.follow_unit_id.is_empty():
		_map_canvas.follow_unit_id = ""
	_sync_map_follow_buttons()


func _sync_map_follow_buttons() -> void:
	var fid := _map_canvas.follow_unit_id if _map_canvas != null else ""
	if _btn_map_me != null:
		var on_me := (fid == "player")
		var st := _style_ecdis_btn_gold if on_me else _style_ecdis_btn
		_btn_map_me.add_theme_stylebox_override("normal", st)
		_btn_map_me.add_theme_stylebox_override("hover", st)
	if _btn_card_follow != null and not _selected_poi.is_empty():
		var sel_id := str(_selected_poi.get("id", ""))
		var on_sel := (not sel_id.is_empty() and fid == sel_id)
		_btn_card_follow.text = "Dừng Theo Dõi" if on_sel else "Theo Dõi"
		var st_f := _style_ecdis_btn_gold if on_sel else _style_ecdis_btn
		_btn_card_follow.add_theme_stylebox_override("normal", st_f)
		_btn_card_follow.add_theme_stylebox_override("hover", st_f)


func _on_toggle_follow_player() -> void:
	if _map_canvas == null:
		return
	var p := _live_player_pos if _has_live_player_pos else _map_canvas.player_pos
	if _map_canvas.follow_unit_id == "player":
		_map_canvas.follow_unit_id = ""
		show_map_hint("Đã tắt chế độ tự bám theo vị trí của bạn.")
	else:
		_map_canvas.follow_unit_id = "player"
		var target_z := maxf(_map_canvas.zoom_px_per_m, 0.45) if _map_canvas.zoom_px_per_m < 0.25 else -1.0
		_map_canvas.focus_world_pos(Vector2(p.x, p.z), target_z)
		show_map_hint("Đang bám theo vị trí hiện tại trên hải đồ.")
	_sync_map_follow_buttons()


func _on_toggle_follow_selected_unit() -> void:
	if _map_canvas == null or _selected_poi.is_empty():
		return
	var sid := str(_selected_poi.get("id", ""))
	if sid.is_empty():
		return
	if _map_canvas.follow_unit_id == sid:
		_map_canvas.follow_unit_id = ""
		show_map_hint("Đã dừng theo dõi %s." % str(_selected_poi.get("name", sid)))
	else:
		_map_canvas.follow_unit_id = sid
		var fpos := _map_canvas.get_follow_world_xz()
		if fpos.is_finite():
			_map_canvas.focus_world_pos(fpos)
		show_map_hint("Đang khóa camera hải đồ theo %s." % str(_selected_poi.get("name", sid)))
	_sync_map_follow_buttons()


func _select_map_drawer_tab(tab_id: String) -> void:
	var norm := "layers"
	if tab_id == "routes" or tab_id == "activity":
		norm = tab_id
	_map_drawer_tab = norm
	if _map_drawer_layers_vb != null:
		_map_drawer_layers_vb.visible = (norm == "layers")
	if _map_drawer_routes_vb != null:
		_map_drawer_routes_vb.visible = (norm == "routes")
	if _map_drawer_activity_vb != null:
		_map_drawer_activity_vb.visible = (norm == "activity")
	for k in _map_drawer_tab_btns.keys():
		var b := _map_drawer_tab_btns[k] as Button
		if b == null:
			continue
		var is_sel := (str(k) == norm)
		var st := _style_ecdis_btn_active if is_sel else _style_ecdis_btn
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.66) if is_sel else Color(0.86, 0.94, 1.0))
	if norm == "activity":
		_refresh_map_activity_list()
	if _map_drawer_sc != null:
		_map_drawer_sc.scroll_vertical = 0
		TouchScrollGuard.refresh_children(_map_drawer_sc)


func _refresh_map_activity_list() -> void:
	if _map_canvas == null:
		return
	for vdef in MAP_ACTIVITY_VESSELS:
		var vid := str(vdef["id"])
		var btn := _map_activity_btns.get(vid, null) as Button
		if btn == null:
			continue
		var rec := _map_canvas.get_live_unit_record(vid)
		if rec.is_empty():
			continue
		var kmh := _clean_zero(float(rec.get("speed_kmh", 0.0)))
		var st_raw := str(rec.get("status", "Neo Cảng"))
		var mode := str(rec.get("mode", "")).to_lower()
		var short_st := st_raw
		if mode == "rth" or mode == "return":
			short_st = "Về Cảng"
		elif mode == "patrol" or mode == "gps":
			short_st = "Tuần tra"
		elif st_raw.contains("Neo") or st_raw.contains("Đậu"):
			short_st = "Neo Cảng"
		elif short_st.length() > 14:
			short_st = short_st.substr(0, 14)
		btn.text = "%s | %.1f km/h | %s" % [str(vdef["name"]), kmh, short_st]

	for adef in MAP_ACTIVITY_AIRCRAFT:
		var agid := str(adef["id"])
		var btn := _map_air_activity_btns.get(agid, null) as Button
		if btn == null:
			continue
		if agid == "su30_pair":
			var r1 := _map_canvas.get_live_unit_record("su30_1")
			var r2 := _map_canvas.get_live_unit_record("su30_2")
			var air1 := bool(r1.get("airborne", false))
			var air2 := bool(r2.get("airborne", false))
			var max_kmh := _clean_zero(maxf(float(r1.get("speed_kmh", 0.0)), float(r2.get("speed_kmh", 0.0))))
			if air1 or air2:
				var fly_cnt := (1 if air1 else 0) + (1 if air2 else 0)
				btn.text = "Su-30 (%d/2 bay) | %d km/h" % [fly_cnt, int(roundf(max_kmh))]
			else:
				btn.text = "Su-30 8581/8582 | Trực QRA"
		else:
			var uid := str(adef["unit_id"])
			var rec := _map_canvas.get_live_unit_record(uid)
			if rec.is_empty():
				continue
			var kmh := _clean_zero(float(rec.get("speed_kmh", 0.0)))
			var air := bool(rec.get("airborne", false))
			if air or kmh >= 2.0:
				btn.text = "%s | %d km/h" % [str(adef["name"]), int(roundf(kmh))]
			else:
				var st_a := str(rec.get("status", "Đậu sân đỗ"))
				if st_a.length() > 14:
					st_a = st_a.substr(0, 14)
				btn.text = "%s | %s" % [str(adef["name"]), st_a]


func _focus_and_inspect_aircraft_group(group_id: String) -> void:
	if _map_canvas == null:
		return
	var target_uid := group_id
	if group_id == "su30_pair":
		var r1 := _map_canvas.get_live_unit_record("su30_1")
		var r2 := _map_canvas.get_live_unit_record("su30_2")
		if bool(r1.get("airborne", false)):
			target_uid = "su30_1"
		elif bool(r2.get("airborne", false)):
			target_uid = "su30_2"
		else:
			target_uid = "su30_1"
	_map_canvas.layer_aviation = true
	_map_canvas.active_preset = "custom"
	_sync_map_preset_and_layer_buttons()
	_focus_and_inspect_vessel(target_uid)


func _focus_and_inspect_vessel(vid: String) -> void:
	if _map_canvas == null:
		return
	var rec := _map_canvas.get_live_unit_record(vid)
	if rec.is_empty():
		return
	_clear_map_follow()
	var p3: Vector3 = rec["pos"] as Vector3
	var z_to := maxf(_map_canvas.zoom_px_per_m, 0.50)
	_map_canvas.focus_world_pos(Vector2(p3.x, p3.z), z_to)
	_map_canvas.selected_entity = rec
	_map_canvas.selected_poi = rec
	_on_map_entity_selected(rec)
	if _map_last_safe_w < 900.0 and _map_drawer_panel != null and _map_drawer_panel.visible:
		_map_drawer_panel.visible = false
		_layout_map_floating_overlays()


func _ship_display_name(ship_id: String) -> String:
	match ship_id:
		"hq179": return "HQ-179"
		"csb8002": return "CSB 8002"
		"csb8005": return "CSB 8005"
		"kilo636": return "Kilo 636"
	return "Biên Đội"


func _select_map_tap_mode(mode_id: String) -> void:
	_map_tap_mode = mode_id
	if _map_canvas != null:
		_map_canvas.tap_mode = mode_id
	for k in _map_target_btns.keys():
		var b := _map_target_btns[k] as Button
		if b == null:
			continue
		var is_sel := (str(k) == mode_id)
		var st := _style_ecdis_btn
		if is_sel:
			match str(k):
				"hq179": st = _style_btn_compact_gold
				"csb8002": st = _style_btn_compact_cyan
				"csb8005": st = _style_btn_compact_gold
				"kilo636": st = _style_btn_compact_emerald
				"fleet": st = _style_btn_compact_gold
				_: st = _style_ecdis_btn_active
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	if mode_id != "personal":
		match mode_id:
			"fleet":
				show_map_hint("Chế độ Biên Đội: Chạm mặt biển để điều toàn Biên đội hành trình.")
			_:
				show_map_hint("Chế độ %s: Chạm mặt biển để thêm tối đa 4 điểm tuyến." % _ship_display_name(mode_id))


func _on_fleet_map_tapped(mode: String, world_xz: Vector2) -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	var fcm := _get_fleet_command_manager()
	if fcm == null:
		show_map_hint("Hệ thống điều hành Biên đội chưa sẵn sàng.")
		return
	if mode == "fleet":
		if fcm.has_method("command_fleet_waypoint"):
			fcm.call("command_fleet_waypoint", world_xz, false)
		show_map_hint("Biên Đội -> Đặt điểm hành trình (X: %.0f, Z: %.0f)" % [world_xz.x, world_xz.y])
	else:
		var added := false
		if fcm.has_method("add_ship_waypoint"):
			added = bool(fcm.call("add_ship_waypoint", mode, world_xz, false))
		var sname := _ship_display_name(mode)
		if added:
			show_map_hint("%s -> Đã thêm điểm tuyến (X: %.0f, Z: %.0f)" % [sname, world_xz.x, world_xz.y])
		else:
			show_map_hint("%s: Tuyến đã đủ 4 điểm hoặc tọa độ không hợp lệ (%.0f, %.0f)" % [sname, world_xz.x, world_xz.y])
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_clear_map_routes() -> void:
	var fcm := _get_fleet_command_manager()
	if fcm == null:
		show_map_hint("Hệ thống điều hành Biên đội chưa sẵn sàng.")
		return
	if _map_tap_mode in ["hq179", "csb8002", "csb8005", "kilo636"]:
		if fcm.has_method("clear_ship_waypoints"):
			fcm.call("clear_ship_waypoints", _map_tap_mode)
		show_map_hint("Đã xóa tuyến hành trình của %s." % _ship_display_name(_map_tap_mode))
	else:
		if fcm.has_method("clear_all_waypoints"):
			fcm.call("clear_all_waypoints")
		show_map_hint("Đã xóa toàn bộ tuyến hành trình Biên đội.")
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_map_ruler_updated(has_a: bool, has_b: bool, a_xz: Vector2, b_xz: Vector2) -> void:
	if has_a and not has_b:
		show_map_hint("Điểm A (%.0f, %.0f) -> Chạm chọn điểm B để đo." % [_clean_zero(a_xz.x), _clean_zero(a_xz.y)])
	elif has_a and has_b:
		var dist_m := a_xz.distance_to(b_xz)
		var brg := int(roundf(fposmod(rad_to_deg(atan2(b_xz.x - a_xz.x, -(b_xz.y - a_xz.y))), 360.0))) % 360
		show_map_hint("A <-> B: %s | BRG %03d°" % [_format_metric_dist(dist_m), brg])


func _format_eta_string(dist_m: float, speed_kmh: float) -> String:
	var mps := maxf(0.5, speed_kmh / 3.6)
	var secs := int(roundf(maxf(0.0, dist_m) / mps))
	if secs < 60:
		return "%ds" % secs
	if secs < 3600:
		return "%dp %02ds" % [secs / 60, secs % 60]
	var hrs := secs / 3600
	var mins := (secs % 3600) / 60
	return "%dg %02dp" % [hrs, mins]


func _on_map_entity_selected(entity: Dictionary) -> void:
	_selected_poi = entity
	_refresh_map_action_card(true)


func _on_map_poi_selected(poi: Dictionary) -> void:
	_on_map_entity_selected(poi)


func _refresh_map_action_card(recompute_route: bool = false) -> void:
	if _map_action_card == null:
		return
	if _selected_poi.is_empty():
		_map_action_card.visible = false
		if _map_canvas != null:
			_map_canvas.preview_route_world.clear()
		_layout_map_floating_overlays()
		return

	var kind := str(_selected_poi.get("kind", "poi"))
	var sid := str(_selected_poi.get("id", ""))
	if kind in ["vessel", "aircraft"] and _map_canvas != null and not sid.is_empty():
		var fresh := _map_canvas.get_live_unit_record(sid)
		if not fresh.is_empty():
			_selected_poi = fresh

	var wp: Vector3 = _selected_poi.get("pos", Vector3.ZERO) as Vector3
	var nm := str(_selected_poi.get("name", "Điểm hải đồ"))
	var ico_id := str(_selected_poi.get("icon", "gps"))
	var tint_v: Variant = _selected_poi.get("col", Color(1.0, 0.88, 0.36))
	var tint: Color = tint_v as Color if tint_v is Color else Color(1.0, 0.88, 0.36)

	var p_pos := _live_player_pos if _has_live_player_pos else (_map_canvas.player_pos if _map_canvas != null else Vector3.ZERO)
	var from_xz := Vector2(p_pos.x, p_pos.z)
	var to_xz := Vector2(wp.x, wp.z)
	var diff := to_xz - from_xz
	var direct_dist_m := diff.length()
	var brg := int(roundf(fposmod(rad_to_deg(atan2(diff.x, -diff.y)), 360.0))) % 360

	if _ico_card_target != null and UIIcons != null:
		UIIcons.set_icon_rect(_ico_card_target, ico_id, tint)
	if _lbl_card_title != null:
		_lbl_card_title.text = nm

	var is_sea_or_poi := (kind == "sea" or kind == "poi")
	var depth_m := OceanPhysics.sample_seabed_depth(wp.x, wp.z) if OceanPhysics != null else 0.0
	var active_draft := get_active_vessel_draft_m()
	var active_can_gps := bool(_active_vessel_info.get("can_gps_sail", false))
	var active_vid := str(_active_vessel_info.get("id", "foot"))

	if is_sea_or_poi:
		var route_dist_m := direct_dist_m
		if recompute_route and _map_canvas != null and OceanPhysics != null and OceanPhysics.has_method("build_safe_marine_route"):
			var is_rhib := (active_vid == "rhib" or active_vid == "hq179_boat")
			var is_small := is_rhib or (active_vid == "cq01")
			var wps_v: Variant = OceanPhysics.build_safe_marine_route(from_xz, to_xz, is_small, is_rhib)
			_map_canvas.preview_route_world.clear()
			_map_canvas.preview_route_world.append(from_xz)
			if wps_v is Array:
				var prev_pt := from_xz
				var total_r := 0.0
				for pt_v in (wps_v as Array):
					if pt_v is Vector2:
						var pt := pt_v as Vector2
						_map_canvas.preview_route_world.append(pt)
						total_r += prev_pt.distance_to(pt)
						prev_pt = pt
				if total_r > 1.0:
					route_dist_m = total_r
		elif not recompute_route and _map_canvas != null and _map_canvas.preview_route_world.size() >= 2:
			var total_r := 0.0
			for i in range(_map_canvas.preview_route_world.size() - 1):
				total_r += _map_canvas.preview_route_world[i].distance_to(_map_canvas.preview_route_world[i + 1])
			if total_r > 1.0:
				route_dist_m = total_r

		var spd_kmh := _clean_zero(float(_active_vessel_info.get("speed_kmh", 0.0)))
		if spd_kmh < 2.0:
			var max_k := float(_active_vessel_info.get("max_speed_kmh", 30.0))
			spd_kmh = maxf(22.0, max_k * 0.65) if active_can_gps else 26.0
		var eta_s := _format_eta_string(route_dist_m, spd_kmh)
		var show_shallow := is_depth_shallow_for_active_vessel(depth_m) and (active_draft > 0.01 or kind == "sea")
		if _badge_card_shallow != null:
			_badge_card_shallow.visible = show_shallow
		if _lbl_card_meta != null:
			_lbl_card_meta.text = "(X: %.0f, Z: %.0f) | Sâu: %.1f m | Cách: %s | BRG %03d° | ETA %s" % [
				_clean_zero(wp.x), _clean_zero(wp.z), _clean_zero(depth_m), _format_metric_dist(route_dist_m), brg, eta_s
			]
	else:
		if recompute_route and _map_canvas != null:
			_map_canvas.preview_route_world.clear()
		if _badge_card_shallow != null:
			_badge_card_shallow.visible = false
		if _lbl_card_meta != null:
			var st_txt := str(_selected_poi.get("status", "Trực chiến"))
			var kmh := _clean_zero(float(_selected_poi.get("speed_kmh", 0.0)))
			var hdg := int(_selected_poi.get("heading", 0)) % 360
			if kind == "vessel":
				var extra_d := (" | Lặn: %.0f m" % _clean_zero(float(_selected_poi.get("depth", 0.0)))) if sid == "kilo636" else ""
				_lbl_card_meta.text = "%s | %.1f km/h | HDG %03d°%s | Cách: %s | BRG %03d°" % [
					st_txt, kmh, hdg, extra_d, _format_metric_dist(direct_dist_m), brg
				]
			elif kind == "aircraft" or kind == "c4isr":
				var alt_m := _clean_zero(float(_selected_poi.get("alt_m", 0.0)))
				_lbl_card_meta.text = "%s | %d km/h | HDG %03d° | Cao: %.0f m | Cách: %s | BRG %03d°" % [
					st_txt, int(roundf(kmh)), hdg, alt_m, _format_metric_dist(direct_dist_m), brg
				]
			elif kind == "fishing":
				_lbl_card_meta.text = "%s | %.1f km/h | HDG %03d° | Cách: %s | BRG %03d°" % [
					st_txt, kmh, hdg, _format_metric_dist(direct_dist_m), brg
				]
			else:
				_lbl_card_meta.text = "(X: %.0f, Z: %.0f) | Sâu ven bờ: %.1f m | Cách: %s | BRG %03d°" % [
					_clean_zero(wp.x), _clean_zero(wp.z), _clean_zero(depth_m), _format_metric_dist(direct_dist_m), brg
				]

	# Configure smart contextual buttons
	if _btn_card_pin != null:
		_btn_card_pin.visible = true
	if _btn_card_sail != null:
		_btn_card_sail.visible = active_can_gps and (is_sea_or_poi or kind == "island" or kind == "rig")
	if _btn_card_clear_pin != null:
		_btn_card_clear_pin.visible = (GameState != null and GameState.gps_active)
	if _btn_card_tp != null:
		_btn_card_tp.visible = bool(_selected_poi.get("tp", false))
	if _btn_card_rth != null:
		_btn_card_rth.visible = bool(_selected_poi.get("can_rth", false))
		var is_su_rth: int = 1 if (sid in ["su30_1", "su30_2"]) else 0
		if is_su_rth != _card_rth_last_is_su:
			_card_rth_last_is_su = is_su_rth
			_btn_card_rth.text = "Hạ Cánh" if is_su_rth == 1 else "Tự Vào Cảng"
			UIIcons.apply_button_icon(_btn_card_rth, "land" if is_su_rth == 1 else "anchor", 14, Color(1.0, 0.86, 0.36))
	if _btn_card_patrol != null:
		_btn_card_patrol.visible = bool(_selected_poi.get("can_patrol", false))
	if _btn_card_board != null:
		_btn_card_board.visible = bool(_selected_poi.get("can_board", false))
	if _btn_card_obs_cam != null:
		_btn_card_obs_cam.visible = bool(_selected_poi.get("can_observe", false))
	if _btn_card_follow != null:
		_btn_card_follow.visible = bool(_selected_poi.get("can_follow", false))

	_map_action_card.visible = true
	_sync_map_follow_buttons()
	_layout_map_floating_overlays()


func _close_map_action_card() -> void:
	_selected_poi = {}
	if _map_canvas != null:
		_map_canvas.selected_poi = {}
		_map_canvas.selected_entity = {}
		_map_canvas.preview_route_world.clear()
	if _map_action_card != null:
		_map_action_card.visible = false
	_layout_map_floating_overlays()


func _dispatch_ship_action(ship_id: String, action_id: String) -> void:
	var sid := ship_id.strip_edges().to_lower()
	var aid := action_id.strip_edges().to_lower()
	if sid.is_empty() or aid.is_empty():
		return
	if sid in ["su30", "su30_1", "su30_2"] and aid in ["patrol", "rth", "return"]:
		var mapped := "patrol" if aid == "patrol" else "return"
		var msg := ""
		if IslandCommandManager != null and IslandCommandManager.has_method("issue_fleet_order"):
			msg = str(IslandCommandManager.issue_fleet_order(sid, mapped))
		if msg.is_empty():
			if mapped == "patrol":
				var res := _dispatch_patrol_mission_direct("CAP_ADIZ", _patrol_selected_sector, sid == "su30")
				msg = str(res.get("toast", ""))
			else:
				var sq := _get_su30_squadron()
				if sq != null and sq.has_method("recall_to_base"):
					sq.call("recall_to_base", false)
					msg = "[SU-30MK2] Đã phát lệnh thu hồi biên đội về hạ cánh sân đỗ QRA P-I."
		show_map_hint(msg if not msg.is_empty() else ("Đã gửi lệnh [%s] cho %s." % [mapped.to_upper(), sid.to_upper()]))
		_refresh_map_action_card(false)
		if _map_canvas != null:
			_map_canvas.queue_redraw()
		return
	if ship_action_requested.get_connections().size() > 0:
		ship_action_requested.emit(sid, aid)
		if aid != "focus":
			show_map_hint("Đã gửi lệnh [%s] cho %s." % [aid.to_upper(), sid.to_upper()])
		return
	# Fallback to IslandCommandManager when no external listener is connected
	if IslandCommandManager != null:
		match aid:
			"rth":
				match sid:
					"hq179": IslandCommandManager.issue_fleet_order("hq179", "return")
					"csb8002": IslandCommandManager.issue_fleet_order("csb8002", "return")
					"csb8005": IslandCommandManager.issue_fleet_order("csb8005", "return")
					"kilo636": IslandCommandManager.issue_fleet_order("ssn189", "recall")
			"patrol":
				match sid:
					"hq179": IslandCommandManager.issue_fleet_order("hq179", "patrol")
					"csb8002": IslandCommandManager.issue_fleet_order("csb8002", "patrol")
					"csb8005": IslandCommandManager.issue_fleet_order("csb8005", "patrol")
					"kilo636": IslandCommandManager.issue_fleet_order("ssn189", "north_patrol")
					"casa212": IslandCommandManager.issue_fleet_order("casa212", "recon_sortie")
					"c295_aewc": IslandCommandManager.issue_fleet_order("c295_aewc", "scramble")
					"c295m": IslandCommandManager.issue_fleet_order("c295m", "supply")
					"dk1_heli": IslandCommandManager.issue_fleet_order("dk1_heli", "supply_sortie")
			"board":
				if sid in ["hq179", "csb8002", "csb8005", "kilo636"]:
					close_tablet()
					board_ship_bridge_requested.emit(sid)
	if aid != "focus":
		show_map_hint("Đã gửi lệnh [%s] cho %s." % [aid.to_upper(), sid.to_upper()])


func _on_sail_to_selected_target() -> void:
	if _selected_poi.is_empty():
		return
	var wp: Vector3 = _selected_poi.get("pos", Vector3.ZERO) as Vector3
	var nm := str(_selected_poi.get("name", "Điểm GPS"))
	var target_xz := Vector2(wp.x, wp.z)
	if sail_to_gps_requested.get_connections().size() == 0 and GameState != null:
		GameState.set_gps_pin(nm, wp, str(_selected_poi.get("icon", "gps")))
	sail_to_gps_requested.emit(target_xz, nm)


func _on_pin_selected_poi() -> void:
	if _selected_poi.is_empty():
		return
	var nm := str(_selected_poi["name"])
	var pin_pos := _selected_poi["door_pos"] as Vector3 if (_selected_poi.has("door_pos") and _selected_poi["door_pos"] is Vector3) else (_selected_poi["pos"] as Vector3)
	var pid := str(_selected_poi.get("id", ""))
	if pid == "jeep":
		var live_jeep := _get_live_jeep()
		if live_jeep != null and live_jeep.global_position.is_finite():
			pin_pos = live_jeep.global_position
			_selected_poi["pos"] = pin_pos
	elif pid == "kamaz":
		var live_kamaz := _get_live_kamaz()
		if live_kamaz != null and live_kamaz.global_position.is_finite():
			pin_pos = live_kamaz.global_position
			_selected_poi["pos"] = pin_pos
	GameState.set_gps_pin(nm, pin_pos, str(_selected_poi.get("icon", "gps")))
	show_map_hint("Đã ghim GPS: %s" % nm)
	_refresh_map_action_card(false)
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func show_map_hint(msg: String) -> void:
	if _lbl_map_sel != null and not msg.is_empty():
		_lbl_map_sel.text = msg
		_map_hint_timer = 4.5
		if _map_hint_pill != null:
			_map_hint_pill.visible = true


func _on_fast_travel_selected_poi() -> void:
	if _selected_poi.is_empty() or not bool(_selected_poi.get("tp", false)):
		return
	var wp: Vector3 = _selected_poi["tp_pos"] as Vector3 if (_selected_poi.has("tp_pos") and _selected_poi["tp_pos"] is Vector3) else (_selected_poi["pos"] as Vector3)
	var yaw: float = float(_selected_poi.get("yaw", 0.0))
	var nm: String = str(_selected_poi.get("name", ""))
	var pid := str(_selected_poi.get("id", ""))
	if pid == "jeep":
		var live_jeep := _get_live_jeep()
		if live_jeep != null and live_jeep.global_position.is_finite():
			if live_jeep.has_method("get_safe_fast_travel_pos"):
				wp = live_jeep.call("get_safe_fast_travel_pos") as Vector3
			else:
				wp = live_jeep.global_position + Vector3(2.4, 0.25, 0.0)
			if not wp.is_finite():
				wp = live_jeep.global_position + Vector3(2.4, 0.25, 0.0)
			var dx_j := live_jeep.global_position.x - wp.x
			var dz_j := live_jeep.global_position.z - wp.z
			if dx_j * dx_j + dz_j * dz_j > 0.04:
				yaw = atan2(-dx_j, -dz_j)
			elif live_jeep.global_transform.basis.is_finite():
				yaw = live_jeep.global_rotation.y
	elif pid == "kamaz":
		var live_kamaz := _get_live_kamaz()
		if live_kamaz != null and live_kamaz.global_position.is_finite():
			if live_kamaz.has_method("get_safe_fast_travel_pos"):
				wp = live_kamaz.call("get_safe_fast_travel_pos") as Vector3
			else:
				wp = live_kamaz.global_position + Vector3(3.2, 0.25, 0.0)
			if not wp.is_finite():
				wp = live_kamaz.global_position + Vector3(3.2, 0.25, 0.0)
			var dx_k := live_kamaz.global_position.x - wp.x
			var dz_k := live_kamaz.global_position.z - wp.z
			if dx_k * dx_k + dz_k * dz_k > 0.04:
				yaw = atan2(-dx_k, -dz_k)
			elif live_kamaz.global_transform.basis.is_finite():
				yaw = live_kamaz.global_rotation.y
	close_tablet()
	fast_travel_requested.emit(wp, yaw, nm)


# ==============================================================================
# TAB 1 — HẢI QUÂN (2 SUB-MODES: BIÊN ĐỘI & TÀU | TẬP TRẬN)
# ==============================================================================
func _build_tab_navy(parent: Control) -> Control:
	_tab_navy_root = Control.new()
	_tab_navy_root.name = "TabNavyRoot"
	_tab_navy_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_tab_navy_root)

	var navy_outer_vb := VBoxContainer.new()
	navy_outer_vb.name = "TabNavyOuterVBox"
	navy_outer_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	navy_outer_vb.add_theme_constant_override("separation", 6)
	_tab_navy_root.add_child(navy_outer_vb)

	# 2-button Segmented Mode Bar: Biên Đội & Tàu | Tập Trận
	_navy_mode_bar = HBoxContainer.new()
	_navy_mode_bar.name = "NavyModeBar"
	_navy_mode_bar.add_theme_constant_override("separation", 6)
	navy_outer_vb.add_child(_navy_mode_bar)

	_btn_navy_mode_fleet = _make_btn("Biên Đội & Tàu", Vector2(0, 40), _style_btn_compact_active, Color(1.0, 0.96, 0.74), "anchor", Color(0.42, 0.92, 1.0))
	_btn_navy_mode_fleet.name = "BtnNavyModeFleet"
	_btn_navy_mode_fleet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_navy_mode_fleet.clip_text = true
	_btn_navy_mode_fleet.add_theme_font_size_override("font_size", 13)
	_btn_navy_mode_fleet.pressed.connect(func() -> void: set_navy_mode("fleet"))
	_navy_mode_bar.add_child(_btn_navy_mode_fleet)

	_btn_navy_mode_exercise = _make_btn("Tập Trận", Vector2(0, 40), _style_btn_compact, Color(0.94, 0.98, 1.0), "missile", Color(1.0, 0.56, 0.36))
	_btn_navy_mode_exercise.name = "BtnNavyModeExercise"
	_btn_navy_mode_exercise.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_navy_mode_exercise.clip_text = true
	_btn_navy_mode_exercise.add_theme_font_size_override("font_size", 13)
	_btn_navy_mode_exercise.pressed.connect(func() -> void: set_navy_mode("exercise"))
	_navy_mode_bar.add_child(_btn_navy_mode_exercise)

	var navy_stack := Control.new()
	navy_stack.name = "NavyContentStack"
	navy_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	navy_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	navy_outer_vb.add_child(navy_stack)

	# Sub-Mode 1: Biên Đội & Tàu (2-column wide / 1-column mobile scroll)
	_navy_fleet_container = Control.new()
	_navy_fleet_container.name = "NavyFleetContainer"
	_navy_fleet_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	navy_stack.add_child(_navy_fleet_container)

	_navy_hb = HBoxContainer.new()
	_navy_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_navy_hb.add_theme_constant_override("separation", 12)
	_navy_fleet_container.add_child(_navy_hb)

	_navy_single_sc = ScrollContainer.new()
	_navy_single_sc.name = "TabNavySingleScroll"
	_navy_single_sc.scroll_deadzone = 18
	_navy_single_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_navy_single_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_navy_single_sc.visible = false
	_navy_fleet_container.add_child(_navy_single_sc)

	_navy_single_vb = VBoxContainer.new()
	_navy_single_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_navy_single_vb.add_theme_constant_override("separation", 8)
	_navy_single_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	_navy_single_sc.add_child(_navy_single_vb)

	# Left Column: Fleet Command Card (4 Formations, 3 ROE, 3 Kilo Depths, Biên Đội Về Cảng)
	_navy_left_sc = ScrollContainer.new()
	_navy_left_sc.scroll_deadzone = 18
	_navy_left_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_navy_left_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_navy_hb.add_child(_navy_left_sc)

	_navy_left_vb = VBoxContainer.new()
	_navy_left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_navy_left_vb.add_theme_constant_override("separation", 8)
	_navy_left_sc.add_child(_navy_left_vb)

	_navy_left_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("anchor", "CHỈ HUY BIÊN ĐỘI HẢI QUÂN TRƯỜNG SA", 14, Color(0.44, 0.92, 1.0), Color(0.44, 0.92, 1.0), 18)))

	_lbl_fleet_status = Label.new()
	_lbl_fleet_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_fleet_status.add_theme_font_size_override("font_size", 12)
	_lbl_fleet_status.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98))
	_navy_left_vb.add_child(_lbl_fleet_status)

	_build_fleet_command_card(_navy_left_vb)

	# Right Column: 5 Compact Vessel Cards (zero duplicate buttons with CardFleetCommand!)
	_navy_right_sc = ScrollContainer.new()
	_navy_right_sc.scroll_deadzone = 18
	_navy_right_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_navy_right_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_navy_hb.add_child(_navy_right_sc)

	_navy_right_vb = VBoxContainer.new()
	_navy_right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_navy_right_vb.add_theme_constant_override("separation", 8)
	_navy_right_sc.add_child(_navy_right_vb)

	_navy_right_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("ship", "6 ĐƠN VỊ TÀU CHIẾN & CẢNH SÁT BIỂN", 14, Color(1.0, 0.88, 0.40), Color(1.0, 0.84, 0.34), 18)))

	_build_hq179_fleet_card(_navy_right_vb)
	_build_csb8002_fleet_card(_navy_right_vb)
	_build_csb8005_fleet_card(_navy_right_vb)
	_build_kilo636_fleet_card(_navy_right_vb)
	_add_fleet_card(_navy_right_vb, "missile", "Tàu Tên Lửa Molniya 1241.8 HQ-375 (Ụ Nổi 01)", [
		["Báo cáo trực chiến", "hq375", "status", "radio"],
	])
	_add_fleet_card(_navy_right_vb, "gift", "Tàu Vận Tải & Tiếp Tế HQ-571 Trường Sa", [
		["Gọi chuyến hàng & quà khẩn cấp từ đất liền", "hq561", "urgent_supply", "ship"],
	])

	_apply_scroll_pass_filters(_navy_left_vb)
	_apply_scroll_pass_filters(_navy_right_vb)
	TouchScrollGuard.install(_navy_left_sc)
	TouchScrollGuard.refresh_children(_navy_left_sc)
	TouchScrollGuard.install(_navy_right_sc)
	TouchScrollGuard.refresh_children(_navy_right_sc)

	# Sub-Mode 2: Tập Trận (Live-Fire Exercise Designer + BDA Scoreboard)
	_exercise_panel = Control.new()
	_exercise_panel.name = "NavyExerciseSubPanel"
	_exercise_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_exercise_panel.visible = false
	navy_stack.add_child(_exercise_panel)
	_build_tab_exercise(_exercise_panel)

	_sync_navy_mode_visuals()
	return _tab_navy_root


func set_navy_mode(mode: String) -> void:
	var norm := "exercise" if mode == "exercise" else "fleet"
	if _navy_mode == norm:
		if visible and _active_tab == TAB_NAVY:
			if norm == "exercise":
				_refresh_exercise_tab()
			else:
				_refresh_navy_fleet_tab()
		return
	_navy_mode = norm
	_sync_navy_mode_visuals()
	if _navy_mode == "exercise":
		_ex_refresh_accum = 0.0
		_refresh_exercise_tab()
	else:
		_navy_refresh_accum = 0.0
		_refresh_navy_fleet_tab()


func open_exercise_tab() -> void:
	_navy_mode = "exercise"
	_sync_navy_mode_visuals()
	open_tablet(TAB_NAVY)


func _sync_navy_mode_visuals() -> void:
	var is_ex := (_navy_mode == "exercise")
	if _navy_fleet_container != null:
		_navy_fleet_container.visible = not is_ex
	if _exercise_panel != null:
		_exercise_panel.visible = is_ex
	if _btn_navy_mode_fleet != null:
		var st_f := _style_btn_compact_active if not is_ex else _style_btn_compact
		_btn_navy_mode_fleet.add_theme_stylebox_override("normal", st_f)
		_btn_navy_mode_fleet.add_theme_stylebox_override("hover", st_f)
		_btn_navy_mode_fleet.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if not is_ex else Color(0.86, 0.94, 1.0))
	if _btn_navy_mode_exercise != null:
		var st_e := _style_btn_amber_tactical if is_ex else _style_btn_compact
		_btn_navy_mode_exercise.add_theme_stylebox_override("normal", st_e)
		_btn_navy_mode_exercise.add_theme_stylebox_override("hover", st_e)
		_btn_navy_mode_exercise.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78) if is_ex else Color(0.86, 0.94, 1.0))


func _set_navy_tab_single_column(single_col: bool) -> void:
	if _navy_left_vb == null or _navy_right_vb == null or _navy_single_vb == null:
		return
	if _navy_is_single_col == single_col:
		return
	_navy_is_single_col = single_col
	if single_col:
		_detach_scroll_guard(_navy_left_sc)
		_detach_scroll_guard(_navy_right_sc)
		if _navy_left_vb.get_parent() != _navy_single_vb:
			_navy_left_vb.reparent(_navy_single_vb, false)
		if _navy_right_vb.get_parent() != _navy_single_vb:
			_navy_right_vb.reparent(_navy_single_vb, false)
		_navy_single_sc.visible = true
		_navy_hb.visible = false
		TouchScrollGuard.install(_navy_single_sc)
		TouchScrollGuard.refresh_children(_navy_single_sc)
	else:
		_detach_scroll_guard(_navy_single_sc)
		if _navy_left_vb.get_parent() != _navy_left_sc:
			_navy_left_vb.reparent(_navy_left_sc, false)
		if _navy_right_vb.get_parent() != _navy_right_sc:
			_navy_right_vb.reparent(_navy_right_sc, false)
		_navy_single_sc.visible = false
		_navy_hb.visible = true
		TouchScrollGuard.install(_navy_left_sc)
		TouchScrollGuard.refresh_children(_navy_left_sc)
		TouchScrollGuard.install(_navy_right_sc)
		TouchScrollGuard.refresh_children(_navy_right_sc)


# ==============================================================================
# TAB 2 — KHÔNG QUÂN (2 SUB-MODES: PHI ĐỘI & BAY | ĐIỀU PHỐI ATC)
# ==============================================================================
func _build_tab_air(parent: Control) -> Control:
	_tab_air_root = Control.new()
	_tab_air_root.name = "TabAirRoot"
	_tab_air_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_tab_air_root)

	var air_outer_vb := VBoxContainer.new()
	air_outer_vb.name = "TabAirOuterVBox"
	air_outer_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	air_outer_vb.add_theme_constant_override("separation", 6)
	_tab_air_root.add_child(air_outer_vb)

	# 2-button Segmented Mode Bar: Phi Đội & Bay | Điều Phối ATC
	_air_mode_bar = HBoxContainer.new()
	_air_mode_bar.name = "AirModeBar"
	_air_mode_bar.add_theme_constant_override("separation", 6)
	air_outer_vb.add_child(_air_mode_bar)

	_btn_air_mode_squadron = _make_btn("Phi Đội & Bay", Vector2(0, 40), _style_btn_compact_cyan, Color(0.95, 1.0, 1.0), "fighter", Color(0.42, 0.96, 1.0))
	_btn_air_mode_squadron.name = "BtnAirModeSquadron"
	_btn_air_mode_squadron.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_air_mode_squadron.clip_text = true
	_btn_air_mode_squadron.add_theme_font_size_override("font_size", 13)
	_btn_air_mode_squadron.pressed.connect(func() -> void: set_air_mode("squadron"))
	_air_mode_bar.add_child(_btn_air_mode_squadron)

	_btn_air_mode_atc = _make_btn("Điều Phối ATC", Vector2(0, 40), _style_btn_compact, Color(0.94, 0.98, 1.0), "radar", Color(1.0, 0.86, 0.36))
	_btn_air_mode_atc.name = "BtnAirModeATC"
	_btn_air_mode_atc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_air_mode_atc.clip_text = true
	_btn_air_mode_atc.add_theme_font_size_override("font_size", 13)
	_btn_air_mode_atc.pressed.connect(func() -> void: set_air_mode("atc"))
	_air_mode_bar.add_child(_btn_air_mode_atc)

	var air_stack := Control.new()
	air_stack.name = "AirContentStack"
	air_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	air_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	air_outer_vb.add_child(air_stack)

	# Sub-Mode 1: Phi Đội & Bay (Su-30MK2 + Fixed-Wing + Helis & Flycam)
	_air_squadron_sc = ScrollContainer.new()
	_air_squadron_sc.name = "AirSquadronScroll"
	_air_squadron_sc.scroll_deadzone = 18
	_air_squadron_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air_squadron_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	air_stack.add_child(_air_squadron_sc)

	_air_squadron_vb = VBoxContainer.new()
	_air_squadron_vb.name = "AirSquadronVBox"
	_air_squadron_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_air_squadron_vb.add_theme_constant_override("separation", 8)
	_air_squadron_sc.add_child(_air_squadron_vb)

	# 1. Su-30MK2 Fighter Squadron Block (QRA Lot P-I)
	var sq_card := PanelContainer.new()
	sq_card.name = "CardSu30Squadron"
	sq_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sq_card.add_theme_stylebox_override("panel", _style_card)
	_air_squadron_vb.add_child(sq_card)

	var sq_vb := VBoxContainer.new()
	sq_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sq_vb.add_theme_constant_override("separation", 6)
	sq_card.add_child(sq_vb)

	sq_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("fighter", "BIÊN ĐỘI TIÊM KÍCH SU-30MK2 · SÂN ĐỖ TRỰC CHIẾN QRA (LÔ P-I)", 13, Color(0.42, 0.94, 1.0), Color(0.42, 0.94, 1.0), 17)))

	var lbl_loadout := Label.new()
	lbl_loadout.text = "Vũ khí chuẩn: %s | Radar Bars N011M (4 km)" % SU30_LOADOUT_TEXT
	lbl_loadout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_loadout.add_theme_font_size_override("font_size", 11)
	lbl_loadout.add_theme_color_override("font_color", Color(0.74, 0.90, 0.98))
	sq_vb.add_child(lbl_loadout)

	_lbl_su30_1_status = _add_su30_jet_status_row(sq_vb, "Su-30MK2 8581 (Biên Đội Trưởng)", "Cam 8581", "su30_1", Color(0.32, 0.96, 1.0))
	_lbl_su30_2_status = _add_su30_jet_status_row(sq_vb, "Su-30MK2 8582 (Số 2)", "Cam 8582", "su30_2", Color(1.0, 0.88, 0.38))

	var scr_flow := HFlowContainer.new()
	scr_flow.name = "Su30QuickScrambleBar"
	scr_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scr_flow.add_theme_constant_override("h_separation", 6)
	scr_flow.add_theme_constant_override("v_separation", 6)
	sq_vb.add_child(scr_flow)

	_btn_su30_formation = _make_btn("Đội Hình: Bay Đôi (2)", Vector2(0, 40), _style_btn_compact_active, Color(1.0, 0.96, 0.72), "fighter", Color(0.46, 0.96, 1.0))
	_btn_su30_formation.name = "BtnSu30FormationToggle"
	_btn_su30_formation.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(_btn_su30_formation, "fighter", 14, Color(0.46, 0.96, 1.0))
	_btn_su30_formation.pressed.connect(func() -> void:
		_patrol_pair_mode = not _patrol_pair_mode
		_sync_su30_formation_button()
	)
	scr_flow.add_child(_btn_su30_formation)

	var b_cap := _make_btn("Cất Cánh CAP", Vector2(0, 40), _style_btn_compact_cyan, Color(0.95, 0.99, 1.0), "fighter", Color(0.42, 0.96, 1.0))
	b_cap.name = "BtnSu30ScrambleCAP"
	b_cap.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(b_cap, "fighter", 14, Color(0.42, 0.96, 1.0))
	b_cap.pressed.connect(func() -> void: _dispatch_su30_from_air_tab("CAP_ADIZ"))
	scr_flow.add_child(b_cap)

	var b_qra := _make_btn("Xuất Kích QRA", Vector2(0, 40), _style_btn_amber_tactical, Color(1.0, 0.95, 0.76), "warning", Color(1.0, 0.82, 0.34))
	b_qra.name = "BtnSu30ScrambleQRA"
	b_qra.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(b_qra, "warning", 14, Color(1.0, 0.82, 0.34))
	b_qra.pressed.connect(func() -> void: _dispatch_su30_from_air_tab("INTERCEPT_QRA"))
	scr_flow.add_child(b_qra)

	var b_rtb := _make_btn("Hạ Cánh", Vector2(0, 40), _style_btn_compact, Color(0.94, 0.98, 1.0), "land", Color(0.76, 0.94, 1.0))
	b_rtb.name = "BtnSu30RecallBase"
	b_rtb.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(b_rtb, "land", 14, Color(0.76, 0.94, 1.0))
	b_rtb.pressed.connect(_on_su30_recall_pressed)
	scr_flow.add_child(b_rtb)

	var b_qra_map := _make_btn("Soi Sân Đỗ QRA", Vector2(0, 40), _style_btn_compact_gold, Color(1.0, 0.96, 0.72), "map", Color(1.0, 0.88, 0.36))
	b_qra_map.name = "BtnFocusQRAApron"
	b_qra_map.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(b_qra_map, "map", 14, Color(1.0, 0.88, 0.36))
	b_qra_map.pressed.connect(_on_focus_qra_apron_pressed)
	scr_flow.add_child(b_qra_map)

	_lbl_air_feedback = Label.new()
	_lbl_air_feedback.name = "LblAirSquadronFeedback"
	_lbl_air_feedback.visible = false
	_lbl_air_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_air_feedback.add_theme_font_size_override("font_size", 12)
	_lbl_air_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	sq_vb.add_child(_lbl_air_feedback)

	# 2. Fixed-Wing Transport, AEW&C & Maritime Patrol (C-295M 8901, C-295 AEW&C 8904, CASA-212 8981)
	_air_squadron_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("plane", "MÁY BAY CÁNH BẰNG (ĐƯỜNG BĂNG 09/27)", 13, Color(0.54, 0.94, 1.0), Color(0.46, 0.92, 1.0), 16)))
	_build_c295m_fleet_card(_air_squadron_vb)
	_build_c295_aewc_fleet_card(_air_squadron_vb)
	_build_casa212_fleet_card(_air_squadron_vb)

	# 3. Helicopters & Personal Flycam (VN-8618 Consolidated, EC-225 & Flycam)
	_air_squadron_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("helicopter", "TRỰC THĂNG HẢI QUÂN & FLYCAM CÁ NHÂN", 13, Color(1.0, 0.88, 0.42), Color(1.0, 0.82, 0.34), 16)))
	_build_vn8618_fleet_card(_air_squadron_vb)
	_build_ec225_flycam_card(_air_squadron_vb)

	_sync_su30_formation_button()
	_apply_scroll_pass_filters(_air_squadron_vb)
	TouchScrollGuard.install(_air_squadron_sc)
	TouchScrollGuard.refresh_children(_air_squadron_sc)

	# Sub-Mode 2: Điều Phối ATC (Shared ATCControlPanelView)
	_air_atc_panel = Control.new()
	_air_atc_panel.name = "AirATCSubPanel"
	_air_atc_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air_atc_panel.visible = false
	air_stack.add_child(_air_atc_panel)
	_build_air_atc_subpanel(_air_atc_panel)

	_sync_air_mode_visuals()
	return _tab_air_root


func _build_air_atc_subpanel(parent: Control) -> void:
	_air_atc_sc = ScrollContainer.new()
	_air_atc_sc.name = "AirATCScroll"
	_air_atc_sc.scroll_deadzone = 18
	_air_atc_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_air_atc_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(_air_atc_sc)

	_air_atc_vb = VBoxContainer.new()
	_air_atc_vb.name = "AirATCVBox"
	_air_atc_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_air_atc_vb.add_theme_constant_override("separation", 6)
	_air_atc_sc.add_child(_air_atc_vb)

	_lbl_atc_toast = Label.new()
	_lbl_atc_toast.name = "LblATCToastBanner"
	_lbl_atc_toast.visible = false
	_lbl_atc_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_atc_toast.add_theme_font_size_override("font_size", 12)
	_lbl_atc_toast.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52))
	_air_atc_vb.add_child(_lbl_atc_toast)

	_lbl_atc_placeholder = Label.new()
	_lbl_atc_placeholder.text = "Đang kết nối bảng điều phối không lưu ATC..."
	_lbl_atc_placeholder.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_atc_placeholder.add_theme_font_size_override("font_size", 12)
	_lbl_atc_placeholder.add_theme_color_override("font_color", Color(0.76, 0.90, 0.98))
	_air_atc_vb.add_child(_lbl_atc_placeholder)

	TouchScrollGuard.install(_air_atc_sc)
	_ensure_atc_panel_mounted()


func _ensure_atc_panel_mounted() -> void:
	if _air_atc_vb == null:
		return
	if _atc_panel_view != null and is_instance_valid(_atc_panel_view):
		var cur_atc := _get_atc_controller()
		if cur_atc != null and _atc_panel_view.get("_atc") != cur_atc and _atc_panel_view.has_method("setup"):
			_atc_panel_view.call("setup", cur_atc, _get_c4isr_network(), _is_ultra_compact)
		return
	if ResourceLoader.exists("res://scenes/ui/atc_control_panel_view.gd"):
		var cls: Variant = load("res://scenes/ui/atc_control_panel_view.gd")
		if cls is GDScript:
			var inst: Variant = (cls as GDScript).new()
			if inst is Control:
				_atc_panel_view = inst as Control
				_atc_panel_view.name = "TabletATCControlPanelView"
				_atc_panel_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if _lbl_atc_placeholder != null:
					_lbl_atc_placeholder.visible = false
				_air_atc_vb.add_child(_atc_panel_view)
				if _atc_panel_view.has_signal("toast_requested") and not _atc_panel_view.is_connected("toast_requested", _on_atc_panel_toast):
					_atc_panel_view.connect("toast_requested", _on_atc_panel_toast)
				if _atc_panel_view.has_method("setup"):
					_atc_panel_view.call("setup", _get_atc_controller(), _get_c4isr_network(), _is_ultra_compact)
				_apply_scroll_pass_filters(_air_atc_vb)
				if _air_atc_sc != null:
					TouchScrollGuard.refresh_children(_air_atc_sc)


func _on_atc_panel_toast(msg: String, _icon_id: String = "radar") -> void:
	if _lbl_atc_toast != null and not msg.is_empty():
		_lbl_atc_toast.text = msg
		_lbl_atc_toast.visible = true


func _refresh_air_atc_panel() -> void:
	_ensure_atc_panel_mounted()
	if _atc_panel_view != null and is_instance_valid(_atc_panel_view):
		if _atc_panel_view.has_method("refresh_panel"):
			_atc_panel_view.call("refresh_panel")


func set_air_mode(mode: String) -> void:
	var norm := "atc" if mode == "atc" else "squadron"
	if _air_mode == norm:
		if visible and _active_tab == TAB_AIR:
			if norm == "atc":
				_refresh_air_atc_panel()
			else:
				_refresh_air_squadron_tab()
		return
	_air_mode = norm
	_sync_air_mode_visuals()
	if _air_mode == "atc":
		_atc_refresh_accum = 0.0
		_refresh_air_atc_panel()
	else:
		_air_refresh_accum = 0.0
		_refresh_air_squadron_tab()


func open_atc_tab() -> void:
	_air_mode = "atc"
	_sync_air_mode_visuals()
	open_tablet(TAB_AIR)


func _sync_air_mode_visuals() -> void:
	var is_atc := (_air_mode == "atc")
	if _air_squadron_sc != null:
		_air_squadron_sc.visible = not is_atc
	if _air_atc_panel != null:
		_air_atc_panel.visible = is_atc
	if _btn_air_mode_squadron != null:
		var st_s := _style_btn_compact_cyan if not is_atc else _style_btn_compact
		_btn_air_mode_squadron.add_theme_stylebox_override("normal", st_s)
		_btn_air_mode_squadron.add_theme_stylebox_override("hover", st_s)
		_btn_air_mode_squadron.add_theme_color_override("font_color", Color(0.95, 1.0, 1.0) if not is_atc else Color(0.86, 0.94, 1.0))
	if _btn_air_mode_atc != null:
		var st_a := _style_btn_compact_gold if is_atc else _style_btn_compact
		_btn_air_mode_atc.add_theme_stylebox_override("normal", st_a)
		_btn_air_mode_atc.add_theme_stylebox_override("hover", st_a)
		_btn_air_mode_atc.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_atc else Color(0.86, 0.94, 1.0))


func _show_air_feedback(msg: String, is_warn: bool = false) -> void:
	if _lbl_air_feedback == null:
		return
	if msg.is_empty():
		_lbl_air_feedback.visible = false
		return
	_lbl_air_feedback.text = msg
	_lbl_air_feedback.add_theme_color_override("font_color", Color(1.0, 0.76, 0.34) if is_warn else Color(0.56, 0.98, 0.78))
	_lbl_air_feedback.visible = true


func _dispatch_su30_from_air_tab(mission_type: String) -> void:
	var res := _dispatch_patrol_mission_direct(mission_type, _patrol_selected_sector, _patrol_pair_mode)
	var ok_r := bool(res.get("ok", false))
	var warn_str := str(res.get("fuel_warning", ""))
	var toast_s := str(res.get("toast", ""))
	if not toast_s.is_empty():
		_show_air_feedback(toast_s, (not ok_r) or (not warn_str.is_empty()))
	_refresh_air_squadron_tab()
	_refresh_patrol_subpanel(true)
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _build_patrol_subpanel(parent: Control, embed_in_scroll: ScrollContainer = null) -> void:
	if embed_in_scroll != null:
		_patrol_sc = embed_in_scroll
		_patrol_vb = VBoxContainer.new()
		_patrol_vb.name = "PatrolMissionsRootVBox"
		_patrol_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_patrol_vb.add_theme_constant_override("separation", 8)
		parent.add_child(_patrol_vb)
	else:
		_patrol_sc = ScrollContainer.new()
		_patrol_sc.name = "PatrolMissionsScroll"
		_patrol_sc.scroll_deadzone = 18
		_patrol_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_patrol_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		parent.add_child(_patrol_sc)

		_patrol_vb = VBoxContainer.new()
		_patrol_vb.name = "PatrolMissionsRootVBox"
		_patrol_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_patrol_vb.add_theme_constant_override("separation", 8)
		_patrol_sc.add_child(_patrol_vb)

	# 1. Compact 4-KPI Strip (Su-30MK2 | Nhiệm Vụ | Kho Jet-A1 | Thành Tích)
	var kpi_card := PanelContainer.new()
	kpi_card.name = "CardAirPatrolKPI"
	kpi_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_card.add_theme_stylebox_override("panel", _style_card)
	_patrol_vb.add_child(kpi_card)

	_patrol_kpi_grid = GridContainer.new()
	_patrol_kpi_grid.columns = 4
	_patrol_kpi_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_patrol_kpi_grid.add_theme_constant_override("h_separation", 6)
	_patrol_kpi_grid.add_theme_constant_override("v_separation", 6)
	kpi_card.add_child(_patrol_kpi_grid)

	_lbl_patrol_kpi_su30 = _make_bda_cell(_patrol_kpi_grid, "Su-30MK2", "2/2 Sẵn Sàng", Color(0.46, 0.98, 0.72))
	_lbl_patrol_kpi_active = _make_bda_cell(_patrol_kpi_grid, "Nhiệm Vụ", "0/3 Đang Chạy", Color(0.46, 0.94, 1.0))
	_lbl_patrol_kpi_fuel = _make_bda_cell(_patrol_kpi_grid, "Kho Jet-A1", "80%", Color(0.46, 0.98, 0.72))
	_lbl_patrol_kpi_done = _make_bda_cell(_patrol_kpi_grid, "Thành Tích", "0 Phi Vụ", Color(1.0, 0.88, 0.36))

	# 2. Tactical Patrol & Field Mission Board (5 Sectors + 6 Air/Naval/Joint Missions; zero duplicate Tab 2 buttons!)
	var board_card := PanelContainer.new()
	board_card.name = "CardPatrolMissionBoard"
	board_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_card.add_theme_stylebox_override("panel", _style_card)
	_patrol_vb.add_child(board_card)

	var board_vb := VBoxContainer.new()
	board_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_vb.add_theme_constant_override("separation", 6)
	board_card.add_child(board_vb)

	board_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("patrol", "BẢNG ĐIỀU PHỐI NHIỆM VỤ TUẦN TRA KHÔNG - HẢI QUÂN", 13, Color(1.0, 0.90, 0.40), Color(1.0, 0.86, 0.36), 17)))

	board_vb.add_child(_make_fc_sublabel("1. Chọn Khu Vực Tuần Tra (5 Khu Vực):", Color(0.70, 0.92, 1.0)))
	var sec_flow := HFlowContainer.new()
	sec_flow.name = "PatrolSectorSelector"
	sec_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_flow.add_theme_constant_override("h_separation", 5)
	sec_flow.add_theme_constant_override("v_separation", 5)
	board_vb.add_child(sec_flow)

	_patrol_sector_btns.clear()
	for sdef in PATROL_SECTOR_DEFS:
		var sid := str(sdef["id"])
		var stint: Color = sdef["tint"] as Color
		var sb := _make_btn(str(sdef["label"]), Vector2(0, 38), _style_btn_compact, Color(0.94, 0.98, 1.0), "compass", stint)
		sb.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(sb, "compass", 13, stint)
		sb.add_theme_constant_override("h_separation", 4)
		sb.pressed.connect(func() -> void:
			_patrol_selected_sector = sid
			_sync_patrol_sector_buttons()
		)
		sec_flow.add_child(sb)
		_patrol_sector_btns[sid] = sb

	board_vb.add_child(_make_fc_sublabel("2. Phát Lệnh Điều Động Tới Khu Vực Đã Chọn (Tối đa 3 nhiệm vụ đồng thời):", Color(0.70, 0.92, 1.0)))
	var disp_flow := HFlowContainer.new()
	disp_flow.name = "PatrolMissionDispatchGrid"
	disp_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	disp_flow.add_theme_constant_override("h_separation", 6)
	disp_flow.add_theme_constant_override("v_separation", 6)
	board_vb.add_child(disp_flow)

	_patrol_dispatch_btns.clear()
	for mdef in PATROL_MISSION_BUTTON_DEFS:
		var mtype := str(mdef["type"])
		var mtint: Color = mdef["tint"] as Color
		var mstyle_k := str(mdef["style"])
		var mstyle: StyleBoxFlat = _style_btn_compact
		match mstyle_k:
			"cyan": mstyle = _style_btn_compact_cyan
			"danger": mstyle = _style_btn_amber_tactical
			"emerald": mstyle = _style_btn_compact_emerald
			"gold": mstyle = _style_btn_compact_gold
			"active": mstyle = _style_btn_compact_active
		var mb := _make_btn(str(mdef["label"]), Vector2(0, 40), mstyle, Color(0.96, 0.99, 1.0), str(mdef["icon"]), mtint)
		mb.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(mb, str(mdef["icon"]), 14, mtint)
		mb.add_theme_constant_override("h_separation", 5)
		mb.pressed.connect(func() -> void: _dispatch_patrol_mission_from_ui(mtype))
		disp_flow.add_child(mb)
		_patrol_dispatch_btns[mtype] = mb

	_lbl_patrol_feedback = Label.new()
	_lbl_patrol_feedback.name = "LblAirPatrolFeedback"
	_lbl_patrol_feedback.visible = false
	_lbl_patrol_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_patrol_feedback.add_theme_font_size_override("font_size", 12)
	_lbl_patrol_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	board_vb.add_child(_lbl_patrol_feedback)

	# 3. Active Missions List (up to 3 live cards, rebuilt ONLY when state/count changes)
	var act_hdr := _wrap_icon_label(UIIcons.make_icon_label("radar", "NHIỆM VỤ ĐANG TRIỂN KHAI (TỐI ĐA 3)", 12, Color(0.46, 0.96, 1.0), Color(0.46, 0.94, 1.0), 15))
	_patrol_vb.add_child(act_hdr)

	_patrol_active_list_vb = VBoxContainer.new()
	_patrol_active_list_vb.name = "PatrolActiveMissionsList"
	_patrol_active_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_patrol_active_list_vb.add_theme_constant_override("separation", 6)
	_patrol_vb.add_child(_patrol_active_list_vb)

	# 4. Recent 8 Completed Sorties Log (rebuilt ONLY when history changes)
	var hist_card := PanelContainer.new()
	hist_card.name = "CardPatrolHistory"
	hist_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hist_card.add_theme_stylebox_override("panel", _style_card)
	_patrol_vb.add_child(hist_card)

	var hist_outer := VBoxContainer.new()
	hist_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hist_outer.add_theme_constant_override("separation", 5)
	hist_card.add_child(hist_outer)

	hist_outer.add_child(_wrap_icon_label(UIIcons.make_icon_label("clipboard", "NHẬT KÝ 8 PHI VỤ / NHIỆM VỤ GẦN NHẤT", 12, Color(0.86, 0.94, 1.0), Color(1.0, 0.86, 0.42), 15)))

	_patrol_history_list_vb = VBoxContainer.new()
	_patrol_history_list_vb.name = "PatrolHistoryList"
	_patrol_history_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_patrol_history_list_vb.add_theme_constant_override("separation", 4)
	hist_outer.add_child(_patrol_history_list_vb)

	_sync_patrol_sector_buttons()
	_apply_scroll_pass_filters(_patrol_vb)
	TouchScrollGuard.install(_patrol_sc)
	TouchScrollGuard.refresh_children(_patrol_sc)


func _add_su30_jet_status_row(parent: VBoxContainer, title_txt: String, cam_btn_txt: String, aircraft_id: String, accent_col: Color) -> Label:
	var row_panel := PanelContainer.new()
	row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_panel.add_theme_stylebox_override("panel", _style_bda_cell)
	parent.add_child(row_panel)

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	row_panel.add_child(hb)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 2)
	hb.add_child(info_vb)

	var l_title := Label.new()
	l_title.text = title_txt
	l_title.clip_text = true
	l_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l_title.add_theme_font_size_override("font_size", 12)
	l_title.add_theme_color_override("font_color", accent_col)
	info_vb.add_child(l_title)

	var l_stat := Label.new()
	l_stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_stat.add_theme_font_size_override("font_size", 11)
	l_stat.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	l_stat.text = "Đậu QRA P-I · Cao 0m · 0 km/h | %s" % SU30_LOADOUT_TEXT
	info_vb.add_child(l_stat)

	var cap_aid := aircraft_id
	var b_cam := _make_btn(cam_btn_txt, Vector2(104, 38), _style_btn_compact_cyan, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	b_cam.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(b_cam, "eye", 14, Color(0.44, 0.98, 0.88))
	b_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit(cap_aid)
	)
	hb.add_child(b_cam)
	return l_stat


func _sync_su30_formation_button() -> void:
	if _btn_su30_formation == null:
		return
	_btn_su30_formation.text = "Đội Hình: Bay Đôi (2)" if _patrol_pair_mode else "Đội Hình: Bay Lẻ (8581)"
	var st := _style_btn_compact_active if _patrol_pair_mode else _style_btn_compact_gold
	_btn_su30_formation.add_theme_stylebox_override("normal", st)
	_btn_su30_formation.add_theme_stylebox_override("hover", st)


func _sync_patrol_sector_buttons() -> void:
	for sdef in PATROL_SECTOR_DEFS:
		var sid := str(sdef["id"])
		var sb := _patrol_sector_btns.get(sid, null) as Button
		if sb == null:
			continue
		var is_sel := (sid == _patrol_selected_sector)
		var st := _style_btn_compact_gold if is_sel else _style_btn_compact
		sb.add_theme_stylebox_override("normal", st)
		sb.add_theme_stylebox_override("hover", st)
		sb.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_sel else Color(0.90, 0.96, 1.0))


func _show_patrol_feedback(msg: String, is_warn: bool = false) -> void:
	if _lbl_patrol_feedback == null:
		return
	if msg.is_empty():
		_lbl_patrol_feedback.visible = false
		return
	_lbl_patrol_feedback.text = msg
	_lbl_patrol_feedback.add_theme_color_override("font_color", Color(1.0, 0.76, 0.34) if is_warn else Color(0.56, 0.98, 0.78))
	_lbl_patrol_feedback.visible = true


func _dispatch_patrol_mission_direct(mission_type: String, sector_id: String, pair_mode: bool) -> Dictionary:
	var pm := _get_patrol_manager()
	if pm != null and pm.has_method("dispatch_mission"):
		var res_v: Variant = pm.call("dispatch_mission", mission_type, sector_id, {"pair_mode": pair_mode})
		if res_v is Dictionary:
			return res_v as Dictionary
	var sq := _get_su30_squadron()
	if sq != null and mission_type in ["CAP_ADIZ", "INTERCEPT_QRA", "RECON_ISR"]:
		var launched := false
		if mission_type == "INTERCEPT_QRA" and sq.has_method("scramble_intercept"):
			launched = bool(sq.call("scramble_intercept", "", pair_mode))
		elif mission_type == "RECON_ISR" and sq.has_method("scramble_recon"):
			launched = bool(sq.call("scramble_recon", sector_id, pair_mode))
		elif sq.has_method("scramble_cap"):
			launched = bool(sq.call("scramble_cap", sector_id, pair_mode))
		return {
			"ok": launched,
			"toast": "[SU-30MK2] Đã phát lệnh xuất kích %s." % mission_type if launched else "[SU-30MK2] Biên đội hiện chưa sẵn sàng xuất kích.",
		}
	return {"ok": false, "toast": "[TUẦN TRA] Trung tâm điều phối nhiệm vụ tuần tra chưa sẵn sàng."}


func _dispatch_patrol_mission_from_ui(mission_type: String) -> void:
	var res := _dispatch_patrol_mission_direct(mission_type, _patrol_selected_sector, _patrol_pair_mode)
	var ok_r := bool(res.get("ok", false))
	var warn_str := str(res.get("fuel_warning", ""))
	var toast_s := str(res.get("toast", ""))
	if not toast_s.is_empty():
		_show_patrol_feedback(toast_s, (not ok_r) or (not warn_str.is_empty()))
	_refresh_patrol_subpanel(true)
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_su30_recall_pressed() -> void:
	var msg := ""
	if IslandCommandManager != null and IslandCommandManager.has_method("issue_fleet_order"):
		msg = str(IslandCommandManager.issue_fleet_order("su30", "return"))
	if msg.is_empty():
		var sq := _get_su30_squadron()
		if sq != null and sq.has_method("recall_to_base"):
			var acted := bool(sq.call("recall_to_base", false))
			msg = "[SU-30MK2] Đã phát lệnh thu hồi biên đội hạ cánh về sân đỗ QRA P-I." if acted else "[SU-30MK2] Biên đội hiện đang đậu hoặc đã ở pha tiếp cận sân đỗ QRA P-I."
		else:
			msg = "[SU-30MK2] Biên đội tiêm kích chưa sẵn sàng nhận lệnh."
	_show_air_feedback(msg, false)
	_show_patrol_feedback(msg, false)
	_refresh_air_squadron_tab()
	_refresh_patrol_subpanel(true)
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_focus_qra_apron_pressed() -> void:
	select_tab(0)
	if _map_canvas != null:
		_clear_map_follow()
		_map_canvas.layer_aviation = true
		_map_canvas.layer_island_pois = true
		_map_canvas.active_preset = "custom"
		_sync_map_preset_and_layer_buttons()
		_map_canvas.focus_world_pos(QRA_LOT_FOCUS_XZ, 1.35)
		show_map_hint("Sân Đỗ Tiêm Kích QRA Su-30MK2 8581/8582 (Lô P-I)")


func _jump_map_to_patrol_mission(mission: Dictionary) -> void:
	var m_short := str(mission.get("short_title", "Tuần Tra"))
	var sec_lbl := str(mission.get("sector_label", ""))
	var sec_center_v: Variant = mission.get("sector_center", Vector2(0.0, -900.0))
	var sec_center: Vector2 = sec_center_v as Vector2 if sec_center_v is Vector2 else Vector2(0.0, -900.0)
	var dom := str(mission.get("domain", "AIR"))
	var uses_su := bool(mission.get("uses_su30", false))
	var assets_v: Variant = mission.get("assets", [])
	var assets: Array = assets_v as Array if assets_v is Array else []

	select_tab(0)
	if _map_canvas == null:
		return
	_map_canvas.layer_c4isr_radar = true
	if dom == "AIR" or dom == "JOINT" or uses_su:
		_map_canvas.layer_aviation = true
	if dom == "SEA" or dom == "JOINT":
		_map_canvas.layer_navy_ships = true
	_map_canvas.active_preset = "custom"
	_sync_map_preset_and_layer_buttons()

	var follow_id := ""
	for a_v in assets:
		var aid := str(a_v)
		var rec := _map_canvas.get_live_unit_record(aid)
		if rec.is_empty():
			continue
		if bool(rec.get("airborne", false)) or float(rec.get("speed_kmh", 0.0)) > 2.0:
			follow_id = aid
			break

	if not follow_id.is_empty():
		_map_canvas.follow_unit_id = follow_id
		var fpos := _map_canvas.get_follow_world_xz()
		if fpos.is_finite():
			_map_canvas.focus_world_pos(fpos, 0.22)
		_sync_map_follow_buttons()
	else:
		_clear_map_follow()
		_map_canvas.focus_world_pos(sec_center, 0.14)
	show_map_hint("Hải đồ: %s · %s" % [m_short, sec_lbl])


func _format_patrol_assets_label(assets_v: Variant, pair_mode: bool) -> String:
	if not (assets_v is Array):
		return "Lực lượng Trường Sa"
	var parts: PackedStringArray = PackedStringArray()
	var has_su1 := false
	var has_su2 := false
	for av in (assets_v as Array):
		var a := str(av)
		if a == "su30_1":
			has_su1 = true
		elif a == "su30_2":
			has_su2 = true
	if has_su1 or has_su2:
		parts.append("Su-30MK2 8581/8582" if (has_su1 and has_su2 and pair_mode) else "Su-30MK2 8581")
	for av in (assets_v as Array):
		match str(av):
			"hq179": parts.append("HQ-179")
			"csb8002": parts.append("CSB 8002")
			"kilo636": parts.append("Kilo 636")
			"c295_aewc": parts.append("AEW&C 8904")
			"uav01": parts.append("UAV-01")
	return " · ".join(parts) if not parts.is_empty() else "Lực lượng Trường Sa"


func _refresh_patrol_subpanel(force_rebuild: bool = false) -> void:
	if _patrol_vb == null:
		return
	var snap: Dictionary = IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
	var pm := _get_patrol_manager()
	var sq := _get_su30_squadron()

	# 1. Read KPIs (in-place label updates, zero card rebuilds)
	var kpis: Dictionary = {}
	if pm != null and pm.has_method("get_summary_kpis"):
		var kv: Variant = pm.call("get_summary_kpis")
		if kv is Dictionary:
			kpis = kv as Dictionary

	var su_ready := int(kpis.get("su30_ready_count", int(snap.get("su30_ready_count", 2))))
	if not kpis.has("su30_ready_count") and not snap.has("su30_ready_count") and sq != null and sq.has_method("is_ready_for_scramble"):
		if bool(sq.call("is_ready_for_scramble", true)):
			su_ready = 2
		elif bool(sq.call("is_ready_for_scramble", false)):
			su_ready = 1
		else:
			su_ready = 0

	var active_missions: Array = []
	if pm != null and pm.has_method("get_active_missions"):
		var am_v: Variant = pm.call("get_active_missions")
		if am_v is Array:
			active_missions = am_v as Array
	elif snap.get("active_patrol_missions") is Array:
		active_missions = snap["active_patrol_missions"] as Array

	var active_cnt := int(kpis.get("active_count", active_missions.size()))
	var max_conc := maxi(1, int(kpis.get("max_concurrent", 3)))
	var done_total := int(kpis.get("completed_total", 0))
	var fuel_pct := int(kpis.get("fuel_stock_pct", 80))
	if GameState != null and GameState.has_method("get_warehouse_stock"):
		fuel_pct = clampi(int(GameState.call("get_warehouse_stock", "fuel")), 0, 100)

	if _lbl_patrol_kpi_su30 != null:
		_lbl_patrol_kpi_su30.text = "%d/2 Sẵn Sàng" % clampi(su_ready, 0, 2)
		_lbl_patrol_kpi_su30.add_theme_color_override("font_color", Color(0.46, 0.98, 0.72) if su_ready >= 2 else Color(1.0, 0.84, 0.34))
	if _lbl_patrol_kpi_active != null:
		_lbl_patrol_kpi_active.text = "%d/%d Đang Chạy" % [active_cnt, max_conc]
		_lbl_patrol_kpi_active.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36) if active_cnt > 0 else Color(0.46, 0.94, 1.0))
	if _lbl_patrol_kpi_fuel != null:
		_lbl_patrol_kpi_fuel.text = "%d%%" % fuel_pct
		var fcol := Color(0.46, 0.98, 0.72) if fuel_pct >= 25 else (Color(1.0, 0.74, 0.28) if fuel_pct >= 15 else Color(1.0, 0.42, 0.34))
		_lbl_patrol_kpi_fuel.add_theme_color_override("font_color", fcol)
	if _lbl_patrol_kpi_done != null:
		_lbl_patrol_kpi_done.text = "%d Phi Vụ" % done_total

	# 2. Rebuild Active Missions cards ONLY when state/count/id signature changes; otherwise update progress bars in-place!
	var active_sig := str(active_missions.size())
	for mv in active_missions:
		if mv is Dictionary:
			var md := mv as Dictionary
			active_sig += "|%s:%s:%s" % [str(md.get("id", "")), str(md.get("state", "")), "W" if not str(md.get("fuel_warning", "")).is_empty() else ""]

	if force_rebuild or active_sig != _patrol_active_sig:
		_patrol_active_sig = active_sig
		_rebuild_patrol_active_cards(active_missions)
	else:
		for mv in active_missions:
			if not (mv is Dictionary):
				continue
			var md := mv as Dictionary
			var mid := str(md.get("id", ""))
			if _patrol_active_card_widgets.has(mid):
				var wd := _patrol_active_card_widgets[mid] as Dictionary
				var pct_f := clampf(float(md.get("progress", 0.0)) * 100.0, 0.0, 100.0)
				var pb := wd.get("pb", null) as ProgressBar
				if pb != null and is_instance_valid(pb):
					pb.value = pct_f
				var l_pct := wd.get("pct", null) as Label
				if l_pct != null and is_instance_valid(l_pct):
					l_pct.text = "%d%%" % int(roundf(pct_f))
				var l_st := wd.get("state", null) as Label
				if l_st != null and is_instance_valid(l_st):
					l_st.text = str(md.get("state_vi", md.get("state", "")))

	# 3. Rebuild Recent 8 Completed Sorties log ONLY when history signature changes!
	var hist_arr: Array = []
	if pm != null and pm.has_method("get_recent_history"):
		var hv: Variant = pm.call("get_recent_history")
		if hv is Array:
			hist_arr = hv as Array
	var hist_sig := str(hist_arr.size())
	if not hist_arr.is_empty():
		var h0: Variant = hist_arr[0]
		if h0 is Dictionary:
			hist_sig += "|%s:%s:%s" % [str((h0 as Dictionary).get("id", "")), str((h0 as Dictionary).get("state", "")), str((h0 as Dictionary).get("ended_time_str", ""))]
	if force_rebuild or hist_sig != _patrol_history_sig:
		_patrol_history_sig = hist_sig
		_rebuild_patrol_history_rows(hist_arr)


func _update_su30_status_label(lbl: Label, jet_idx: int, prefix: String, snap: Dictionary, sq: Node) -> void:
	if lbl == null:
		return
	var ph := str(snap.get(prefix + "_phase", ""))
	var alt_m := float(snap.get(prefix + "_alt_m", 0.0))
	var kmh := _read_snap_kmh(snap, prefix + "_speed_kmh")
	var air := bool(snap.get(prefix + "_airborne", false))
	if ph.is_empty() and sq != null and sq.has_method("get_jet_node"):
		var jv: Variant = sq.call("get_jet_node", jet_idx)
		if jv is Node and is_instance_valid(jv as Node):
			var jn := jv as Node
			if jn.has_method("get_flight_phase"):
				ph = str(jn.call("get_flight_phase"))
			if jn.has_method("get_altitude_m"):
				alt_m = float(jn.call("get_altitude_m"))
			if jn.has_method("get_airspeed_kmh"):
				kmh = _clean_zero(float(jn.call("get_airspeed_kmh")))
			if jn.has_method("is_airborne"):
				air = bool(jn.call("is_airborne"))
	if ph.is_empty():
		ph = "Đậu QRA P-I"
	kmh = _clean_zero(kmh)
	if alt_m < 0.0:
		alt_m = 0.0
	lbl.text = "%s · Cao %dm · %d km/h | %s" % [ph, int(roundf(alt_m)), int(roundf(kmh)), SU30_LOADOUT_TEXT]
	lbl.add_theme_color_override("font_color", Color(0.48, 0.98, 0.78) if air else Color(0.86, 0.95, 1.0))


func _rebuild_patrol_active_cards(active_missions: Array) -> void:
	if _patrol_active_list_vb == null:
		return
	_patrol_active_card_widgets.clear()
	for c in _patrol_active_list_vb.get_children():
		_patrol_active_list_vb.remove_child(c)
		c.queue_free()

	if active_missions.is_empty():
		var emp_card := PanelContainer.new()
		emp_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		emp_card.add_theme_stylebox_override("panel", _style_card)
		_patrol_active_list_vb.add_child(emp_card)
		emp_card.add_child(_wrap_icon_label(UIIcons.make_icon_label(
			"patrol",
			"Chưa có nhiệm vụ tuần tra đang triển khai. Chọn khu vực và phát lệnh điều động phía trên.",
			12,
			Color(0.76, 0.90, 0.98),
			Color(0.46, 0.90, 1.0),
			16
		)))
	else:
		for mv in active_missions:
			if not (mv is Dictionary):
				continue
			var m := mv as Dictionary
			var mid := str(m.get("id", ""))
			var mtitle := str(m.get("title", m.get("short_title", "Nhiệm Vụ Tuần Tra")))
			var mshort := str(m.get("short_title", mtitle))
			var sec_lbl := str(m.get("sector_label", ""))
			var sec_c_v: Variant = m.get("sector_center", Vector2(0.0, -900.0))
			var sec_c: Vector2 = sec_c_v as Vector2 if sec_c_v is Vector2 else Vector2(0.0, -900.0)
			var st_vi := str(m.get("state_vi", m.get("state", "Đang thực thi")))
			var prog_pct := clampf(float(m.get("progress", 0.0)) * 100.0, 0.0, 100.0)
			var p_rew := float(m.get("prestige_reward", 5.0))
			var m_rew := float(m.get("morale_reward", 4.0))
			var f_warn := str(m.get("fuel_warning", ""))
			var force_txt := _format_patrol_assets_label(m.get("assets", []), bool(m.get("pair_mode", true)))
			var dom := str(m.get("domain", "AIR"))
			var ico_id := "fighter" if dom == "AIR" else ("ship" if dom == "SEA" else "patrol")
			var col_v: Variant = m.get("color", Color(0.32, 0.88, 1.0))
			var m_col: Color = col_v as Color if col_v is Color else Color(0.32, 0.88, 1.0)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", _style_approval_routine_card)
			_patrol_active_list_vb.add_child(card)

			var cvb := VBoxContainer.new()
			cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cvb.add_theme_constant_override("separation", 5)
			card.add_child(cvb)

			var hdr := HBoxContainer.new()
			hdr.add_theme_constant_override("separation", 6)
			cvb.add_child(hdr)

			hdr.add_child(_wrap_icon_label(UIIcons.make_icon_label(ico_id, "[%s] %s" % [mid, mtitle], 12, Color(1.0, 0.96, 0.72), m_col, 16)))

			var st_badge := PanelContainer.new()
			st_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			st_badge.add_theme_stylebox_override("panel", _style_approval_badge_routine)
			hdr.add_child(st_badge)

			var l_st := Label.new()
			l_st.text = st_vi
			l_st.add_theme_font_size_override("font_size", 10)
			l_st.add_theme_color_override("font_color", Color(0.86, 0.98, 1.0))
			st_badge.add_child(l_st)

			var l_meta := Label.new()
			l_meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l_meta.add_theme_font_size_override("font_size", 11)
			l_meta.add_theme_color_override("font_color", Color(0.78, 0.92, 0.98))
			l_meta.text = "Khu vực: %s · Lực lượng: %s · Thưởng: +%.0f Uy tín · +%.0f Quân Dân" % [sec_lbl, force_txt, p_rew, m_rew]
			cvb.add_child(l_meta)

			if not f_warn.is_empty():
				var l_fw := Label.new()
				l_fw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l_fw.add_theme_font_size_override("font_size", 11)
				l_fw.add_theme_color_override("font_color", Color(1.0, 0.78, 0.30))
				l_fw.text = f_warn
				cvb.add_child(l_fw)

			var prog_hb := HBoxContainer.new()
			prog_hb.alignment = BoxContainer.ALIGNMENT_CENTER
			prog_hb.add_theme_constant_override("separation", 8)
			cvb.add_child(prog_hb)

			var pb := ProgressBar.new()
			pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pb.custom_minimum_size = Vector2(80.0, 10.0)
			pb.min_value = 0.0
			pb.max_value = 100.0
			pb.value = prog_pct
			pb.show_percentage = false
			pb.add_theme_stylebox_override("background", _style_stock_bar_bg)
			pb.add_theme_stylebox_override("fill", _style_stock_bar_fill_ok)
			prog_hb.add_child(pb)

			var l_pct := Label.new()
			l_pct.text = "%d%%" % int(roundf(prog_pct))
			l_pct.add_theme_font_size_override("font_size", 11)
			l_pct.add_theme_color_override("font_color", Color(0.54, 1.0, 0.76))
			prog_hb.add_child(l_pct)

			_patrol_active_card_widgets[mid] = {"pb": pb, "pct": l_pct, "state": l_st}

			var act_flow := HFlowContainer.new()
			act_flow.add_theme_constant_override("h_separation", 6)
			act_flow.add_theme_constant_override("v_separation", 5)
			cvb.add_child(act_flow)

			var cap_m := m.duplicate()
			var b_map := _make_btn("Hải Đồ", Vector2(0, 38), _style_btn_compact_cyan, Color(0.95, 0.99, 1.0), "map", Color(0.46, 0.94, 1.0))
			b_map.add_theme_font_size_override("font_size", 11)
			UIIcons.apply_button_icon(b_map, "map", 13, Color(0.46, 0.94, 1.0))
			b_map.pressed.connect(func() -> void: _jump_map_to_patrol_mission(cap_m))
			act_flow.add_child(b_map)

			var cap_gps_lbl := "%s · %s" % [mshort, sec_lbl]
			var cap_gps_pos := Vector3(sec_c.x, 2.5, sec_c.y)
			var b_gps := _make_btn("Ghim GPS", Vector2(0, 38), _style_btn_compact_gold, Color(1.0, 0.95, 0.62), "gps", Color(1.0, 0.88, 0.38))
			b_gps.add_theme_font_size_override("font_size", 11)
			UIIcons.apply_button_icon(b_gps, "gps", 13, Color(1.0, 0.88, 0.38))
			b_gps.pressed.connect(func() -> void:
				if GameState != null:
					GameState.set_gps_pin(cap_gps_lbl, cap_gps_pos, "patrol")
				if _map_canvas != null:
					_map_canvas.queue_redraw()
				_show_patrol_feedback("[GPS] Đã ghim tọa độ nhiệm vụ %s (X: %.0f, Z: %.0f)." % [cap_gps_lbl, cap_gps_pos.x, cap_gps_pos.z], false)
			)
			act_flow.add_child(b_gps)

			var cap_mid := mid
			var b_cancel := _make_btn("Thu Hồi", Vector2(0, 38), _style_btn_compact_danger, Color(1.0, 0.92, 0.90), "close", Color(1.0, 0.68, 0.62))
			b_cancel.add_theme_font_size_override("font_size", 11)
			UIIcons.apply_button_icon(b_cancel, "close", 13, Color(1.0, 0.68, 0.62))
			b_cancel.pressed.connect(func() -> void:
				var pm_c := _get_patrol_manager()
				if pm_c != null and pm_c.has_method("cancel_mission"):
					pm_c.call("cancel_mission", cap_mid)
					_show_patrol_feedback("[TUẦN TRA · %s] Đã phát lệnh hủy & thu hồi lực lượng." % cap_mid, false)
				_refresh_patrol_subpanel(true)
				if _map_canvas != null:
					_map_canvas.queue_redraw()
			)
			act_flow.add_child(b_cancel)

	_apply_scroll_pass_filters(_patrol_active_list_vb)
	if _patrol_sc != null:
		TouchScrollGuard.refresh_children(_patrol_sc)


func _rebuild_patrol_history_rows(hist_arr: Array) -> void:
	if _patrol_history_list_vb == null:
		return
	for c in _patrol_history_list_vb.get_children():
		_patrol_history_list_vb.remove_child(c)
		c.queue_free()

	if hist_arr.is_empty():
		var l_emp := Label.new()
		l_emp.text = "Chưa có phi vụ nào hoàn thành trong phiên chỉ huy này."
		l_emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_emp.add_theme_font_size_override("font_size", 11)
		l_emp.add_theme_color_override("font_color", Color(0.68, 0.82, 0.92))
		_patrol_history_list_vb.add_child(l_emp)
	else:
		var max_rows := mini(hist_arr.size(), 8)
		for i in range(max_rows):
			var hv: Variant = hist_arr[i]
			if not (hv is Dictionary):
				continue
			var h := hv as Dictionary
			var hid := str(h.get("id", ""))
			var hshort := str(h.get("short_title", h.get("title", "Phi vụ")))
			var hsec := str(h.get("sector_label", ""))
			var hst := str(h.get("state", "COMPLETED"))
			var hst_vi := str(h.get("state_vi", "Hoàn thành"))
			var t_s := str(h.get("started_time_str", "--:--"))
			var t_e := str(h.get("ended_time_str", "--:--"))
			var p_r := float(h.get("prestige_reward", 0.0))
			var m_r := float(h.get("morale_reward", 0.0))

			var row := Label.new()
			row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_theme_font_size_override("font_size", 11)
			if hst == "COMPLETED":
				row.text = "[%s -> %s] %s · %s (%s) | +%.0f Uy tín · +%.0f QĐ" % [t_s, t_e, hid, hshort, hsec, p_r, m_r]
				row.add_theme_color_override("font_color", Color(0.56, 0.98, 0.76))
			else:
				row.text = "[%s -> %s] %s · %s (%s) | %s" % [t_s, t_e, hid, hshort, hsec, hst_vi]
				row.add_theme_color_override("font_color", Color(0.84, 0.78, 0.62))
			_patrol_history_list_vb.add_child(row)

	_apply_scroll_pass_filters(_patrol_history_list_vb)
	if _patrol_sc != null:
		TouchScrollGuard.refresh_children(_patrol_sc)


func _build_personnel_subpanel(parent: Control) -> void:
	_personnel_sc = ScrollContainer.new()
	_personnel_sc.name = "PersonnelScroll"
	_personnel_sc.scroll_deadzone = 18
	_personnel_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_personnel_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(_personnel_sc)

	_personnel_vb = VBoxContainer.new()
	_personnel_vb.name = "PersonnelRootVBox"
	_personnel_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_personnel_vb.add_theme_constant_override("separation", 8)
	_personnel_sc.add_child(_personnel_vb)

	# 1. KPI Strip Card (Tổng Quân Số · Sĩ Quan · QNCN · HSQ - Chiến Sĩ · Đủ ĐK Thăng Hàm)
	var kpi_card := PanelContainer.new()
	kpi_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_card.add_theme_stylebox_override("panel", _style_card)
	_personnel_vb.add_child(kpi_card)

	var kpi_grid := HBoxContainer.new()
	kpi_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_grid.add_theme_constant_override("separation", 6)
	kpi_card.add_child(kpi_grid)

	_personnel_kpi_lbls.clear()
	var kpi_defs: Array[Dictionary] = [
		{"key": "total", "title": "Tổng Quân Số", "col": Color(0.46, 0.94, 1.0)},
		{"key": "officers", "title": "Sĩ Quan", "col": Color(1.0, 0.88, 0.36)},
		{"key": "qncn", "title": "QNCN", "col": Color(0.46, 0.98, 0.78)},
		{"key": "enlisted", "title": "HSQ - Chiến Sĩ", "col": Color(0.76, 0.92, 1.0)},
		{"key": "eligible", "title": "Đủ ĐK Thăng Hàm", "col": Color(0.54, 1.0, 0.62)},
	]
	for kd in kpi_defs:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel", _style_bda_cell)
		kpi_grid.add_child(cell)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 1)
		cell.add_child(cv)

		var lv := Label.new()
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lv.text = "0"
		lv.add_theme_font_size_override("font_size", 16)
		lv.add_theme_color_override("font_color", kd["col"] as Color)
		cv.add_child(lv)

		var lt := Label.new()
		lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lt.clip_text = true
		lt.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lt.text = str(kd["title"])
		lt.add_theme_font_size_override("font_size", 10)
		lt.add_theme_color_override("font_color", Color(0.78, 0.88, 0.96))
		cv.add_child(lt)

		_personnel_kpi_lbls[str(kd["key"])] = lv

	# 2. Unit Filter Pills in Single-Row Horizontal ScrollContainer (clean swipeable bar on 667x375 & 1280x720)
	var unit_scroll := ScrollContainer.new()
	unit_scroll.name = "PersonnelUnitFilterScroll"
	unit_scroll.scroll_deadzone = 18
	unit_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_scroll.custom_minimum_size = Vector2(0.0, 48.0)
	unit_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	unit_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	unit_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_personnel_vb.add_child(unit_scroll)

	var unit_row := HBoxContainer.new()
	unit_row.name = "PersonnelUnitFilterRow"
	unit_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	unit_row.add_theme_constant_override("separation", 5)
	unit_row.mouse_filter = Control.MOUSE_FILTER_PASS
	unit_scroll.add_child(unit_row)

	_personnel_unit_btns.clear()
	for udef in PERSONNEL_UNIT_FILTER_DEFS:
		var uid := str(udef["id"])
		var utint := udef["tint"] as Color
		var ub := _make_btn(str(udef["label"]), Vector2(0, 38), _style_btn_compact, Color(0.94, 0.98, 1.0), str(udef["icon"]), utint)
		ub.mouse_filter = Control.MOUSE_FILTER_PASS
		ub.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(ub, str(udef["icon"]), 14, utint)
		ub.add_theme_constant_override("h_separation", 4)
		ub.pressed.connect(func() -> void:
			_personnel_unit_filter = uid
			_expanded_post_npc_id = ""
			_refresh_personnel_tab()
		)
		unit_row.add_child(ub)
		_personnel_unit_btns[uid] = ub

	# 3. Inline Feedback Banner (with optional quick jump to Tab 6 Phê Duyệt)
	_pers_feedback_box = PanelContainer.new()
	_pers_feedback_box.name = "PersonnelFeedbackBanner"
	_pers_feedback_box.visible = false
	_pers_feedback_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pers_feedback_box.add_theme_stylebox_override("panel", _style_approval_routine_card)
	_personnel_vb.add_child(_pers_feedback_box)

	var fb_hb := HBoxContainer.new()
	fb_hb.add_theme_constant_override("separation", 8)
	fb_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_pers_feedback_box.add_child(fb_hb)

	_lbl_pers_feedback = Label.new()
	_lbl_pers_feedback.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_pers_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_pers_feedback.add_theme_font_size_override("font_size", 12)
	_lbl_pers_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	fb_hb.add_child(_lbl_pers_feedback)

	_btn_pers_jump_approvals = _make_btn("Mở Tab Phê Duyệt", Vector2(142, 38), _style_btn_compact_gold, Color(1.0, 0.96, 0.72), "promotion", Color(1.0, 0.88, 0.40))
	_btn_pers_jump_approvals.visible = false
	_btn_pers_jump_approvals.add_theme_font_size_override("font_size", 12)
	_btn_pers_jump_approvals.pressed.connect(func() -> void:
		_approval_filter = "personnel"
		_sync_approval_filter_buttons()
		open_approvals_tab()
	)
	fb_hb.add_child(_btn_pers_jump_approvals)

	# 4. Scrollable Soldier Card List
	_personnel_list_vb = VBoxContainer.new()
	_personnel_list_vb.name = "PersonnelCardList"
	_personnel_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_personnel_list_vb.add_theme_constant_override("separation", 7)
	_personnel_vb.add_child(_personnel_list_vb)

	_apply_scroll_pass_filters(_personnel_vb)
	TouchScrollGuard.install(_personnel_sc)
	TouchScrollGuard.refresh_children(_personnel_sc)


func set_command_mode(mode: String) -> void:
	if mode == "personnel":
		set_island_mode("personnel")
		select_tab(TAB_ISLAND)
	elif mode == "air_patrol":
		_ops_patrol_expanded = true
		set_missions_mode("ops")
		select_tab(TAB_MISSIONS)
	else:
		set_navy_mode("fleet")
		select_tab(TAB_NAVY)


func open_air_patrol_tab() -> void:
	_ops_patrol_expanded = true
	_missions_mode = "ops"
	_explicit_missions_mode_open = true
	_sync_missions_mode_visuals()
	open_tablet(TAB_MISSIONS)
	_explicit_missions_mode_open = false


func open_personnel_tab() -> void:
	_island_mode = "personnel"
	_expanded_post_npc_id = ""
	_sync_island_mode_visuals()
	open_tablet(TAB_ISLAND)


func _get_dynamic_personnel_count() -> int:
	if IslandCommandManager != null:
		if IslandCommandManager.has_method("get_personnel_count"):
			var cnt_i: int = int(IslandCommandManager.call("get_personnel_count"))
			if cnt_i > 0:
				return cnt_i
		if IslandCommandManager.has_method("get_personnel_summary"):
			var sum_v: Variant = IslandCommandManager.call("get_personnel_summary")
			if sum_v is Dictionary:
				var t: int = int((sum_v as Dictionary).get("total", 0))
				if t > 0:
					return t
	return 88


func _sync_personnel_mode_button_count() -> void:
	if _btn_isl_mode_personnel == null:
		return
	var total_n: int = _get_dynamic_personnel_count()
	_btn_isl_mode_personnel.text = "Quân Lực (%d)" % total_n


func _sync_personnel_unit_buttons(unit_breakdown: Dictionary, total_cnt: int, eligible_cnt: int = 0) -> void:
	for udef in PERSONNEL_UNIT_FILTER_DEFS:
		var uid := str(udef["id"])
		var ub := _personnel_unit_btns.get(uid, null) as Button
		if ub == null:
			continue
		var cnt := total_cnt if uid == "all" else (eligible_cnt if uid == "eligible" else int(unit_breakdown.get(uid, 0)))
		ub.text = "%s (%d)" % [str(udef["label"]), cnt]
		var is_sel := (uid == _personnel_unit_filter)
		var st := (_style_btn_compact_emerald if uid == "eligible" else _style_btn_compact_gold) if is_sel else _style_btn_compact
		ub.add_theme_stylebox_override("normal", st)
		ub.add_theme_stylebox_override("hover", st)
		ub.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_sel else Color(0.90, 0.96, 1.0))


func _show_personnel_feedback(msg: String, ok: bool = true, show_approvals_jump: bool = false) -> void:
	if _pers_feedback_box == null or _lbl_pers_feedback == null:
		return
	if msg.is_empty():
		_pers_feedback_box.visible = false
		return
	_lbl_pers_feedback.text = msg
	_lbl_pers_feedback.add_theme_color_override("font_color", Color(0.58, 1.0, 0.78) if ok else Color(1.0, 0.72, 0.48))
	if _btn_pers_jump_approvals != null:
		_btn_pers_jump_approvals.visible = show_approvals_jump
	_pers_feedback_box.visible = true


func _refresh_personnel_tab() -> void:
	if _personnel_list_vb == null or _personnel_sc == null:
		return
	var summary: Dictionary = {}
	if IslandCommandManager != null and IslandCommandManager.has_method("get_personnel_summary"):
		var sv: Variant = IslandCommandManager.call("get_personnel_summary")
		if sv is Dictionary:
			summary = sv as Dictionary

	var total_n := int(summary.get("total", 0))
	var officers_n := int(summary.get("officers", 0))
	var qncn_n := int(summary.get("qncn", 0))
	var enlisted_n := int(summary.get("enlisted", 0))
	var eligible_n := int(summary.get("eligible_count", 0))
	var breakdown: Dictionary = summary.get("unit_breakdown", {}) as Dictionary if summary.get("unit_breakdown") is Dictionary else {}

	if _btn_isl_mode_personnel != null:
		var btn_cnt: int = total_n if total_n > 0 else _get_dynamic_personnel_count()
		_btn_isl_mode_personnel.text = "Quân Lực (%d)" % btn_cnt
	if _personnel_kpi_lbls.has("total"):
		(_personnel_kpi_lbls["total"] as Label).text = str(total_n)
	if _personnel_kpi_lbls.has("officers"):
		(_personnel_kpi_lbls["officers"] as Label).text = str(officers_n)
	if _personnel_kpi_lbls.has("qncn"):
		(_personnel_kpi_lbls["qncn"] as Label).text = str(qncn_n)
	if _personnel_kpi_lbls.has("enlisted"):
		(_personnel_kpi_lbls["enlisted"] as Label).text = str(enlisted_n)
	if _personnel_kpi_lbls.has("eligible"):
		var el_lbl := _personnel_kpi_lbls["eligible"] as Label
		el_lbl.text = str(eligible_n)
		el_lbl.add_theme_color_override("font_color", Color(0.54, 1.0, 0.62) if eligible_n > 0 else Color(0.76, 0.88, 0.96))

	_sync_personnel_unit_buttons(breakdown, total_n, eligible_n)

	for c in _personnel_list_vb.get_children():
		_personnel_list_vb.remove_child(c)
		c.queue_free()

	var roster: Array = []
	if IslandCommandManager != null and IslandCommandManager.has_method("get_personnel_roster"):
		var query_filter := "all" if _personnel_unit_filter == "eligible" else _personnel_unit_filter
		var rv: Variant = IslandCommandManager.call("get_personnel_roster", query_filter)
		if rv is Array:
			if _personnel_unit_filter == "eligible":
				for item_v in (rv as Array):
					if item_v is Dictionary and bool((item_v as Dictionary).get("eligible", false)):
						roster.append(item_v)
			else:
				roster = rv as Array

	var assignable_posts: Array = []
	if IslandCommandManager != null and IslandCommandManager.has_method("get_assignable_posts"):
		var pv: Variant = IslandCommandManager.call("get_assignable_posts")
		if pv is Array:
			assignable_posts = pv as Array

	if roster.is_empty():
		var emp_card := PanelContainer.new()
		emp_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		emp_card.add_theme_stylebox_override("panel", _style_card)
		_personnel_list_vb.add_child(emp_card)
		emp_card.add_child(_wrap_icon_label(UIIcons.make_icon_label(
			"soldier",
			"Chưa có quân nhân trong phân khu này hoặc danh sách quân lực đang đồng bộ...",
			13,
			Color(0.80, 0.92, 0.98),
			Color(0.56, 0.90, 1.0),
			17
		)))
	else:
		for entry_v in roster:
			if not (entry_v is Dictionary):
				continue
			var s := entry_v as Dictionary
			var npc_id := str(s.get("npc_id", ""))
			var disp_name := str(s.get("display_name", "Chiến sĩ Trường Sa"))
			var rank_lbl := str(s.get("rank_label", ""))
			var next_rank_lbl := str(s.get("next_rank_label", ""))
			var cap_lbl := str(s.get("rank_cap_label", s.get("max_rank_label", rank_lbl)))
			var is_at_cap := bool(s.get("is_at_rank_cap", bool(s.get("at_max_rank", next_rank_lbl.is_empty()))))
			var at_max := bool(s.get("at_max_rank", next_rank_lbl.is_empty())) or is_at_cap
			var is_qncn := bool(s.get("is_qncn", false))
			var unit_lbl := str(s.get("unit_label", ""))
			var role_title := str(s.get("role_title", ""))
			var post_id := str(s.get("assigned_post_id", "default"))
			var post_lbl := str(s.get("assigned_post_label", "Đơn vị gốc"))
			var live_status_txt := str(s.get("live_status_text", post_lbl)).strip_edges()
			if live_status_txt.is_empty():
				live_status_txt = post_lbl
			var duty_days := int(s.get("duty_days", 1))
			var merit := int(s.get("merit", 0))
			var merit_req := maxi(1, int(s.get("merit_req", 60)))
			var eligible := bool(s.get("eligible", false))
			var has_pending := bool(s.get("has_pending_dossier", false))
			var promo_cnt := int(s.get("promoted_count", 0))
			var wpos: Vector3 = s.get("world_pos", Vector3(0.0, 2.52, -138.0)) as Vector3
			var mood_energy: float = clampf(float(s.get("mood_energy", 0.74)), 0.0, 1.0)
			var mood_lbl: String = str(s.get("mood_label", "")).strip_edges()
			if mood_lbl.is_empty():
				mood_lbl = "Phấn khởi" if mood_energy >= 0.68 else ("Ổn định" if mood_energy >= 0.42 else "Hơi mệt")
			var rapport_val: float = clampf(float(s.get("rapport_value", 22.0)), 0.0, 100.0)
			var rapport_pct: int = clampi(int(round(rapport_val)), 0, 100)
			var rapport_tier_lbl: String = str(s.get("rapport_tier_label", "Mới quen")).strip_edges()
			if rapport_tier_lbl.is_empty():
				rapport_tier_lbl = "Mới quen"
			var trait_lbl: String = str(s.get("trait_label", "Kỷ luật")).strip_edges()
			if trait_lbl.is_empty():
				trait_lbl = "Kỷ luật"

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", _style_approval_routine_card if (eligible or has_pending) else _style_card)
			_personnel_list_vb.add_child(card)

			var cvb := VBoxContainer.new()
			cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cvb.add_theme_constant_override("separation", 5)
			card.add_child(cvb)

			# Header: Rank Star Icon + Display Name + Rank Progression Badge
			var top_row := HBoxContainer.new()
			top_row.add_theme_constant_override("separation", 6)
			cvb.add_child(top_row)

			var star_tint := Color(1.0, 0.86, 0.34) if (int(s.get("rank_index", 0)) >= 5 or is_qncn) else Color(0.54, 0.92, 1.0)
			var title_col := Color(1.0, 0.95, 0.72) if eligible else Color(0.95, 0.99, 1.0)
			var hdr_box := _wrap_icon_label(UIIcons.make_icon_label("rank_star", disp_name, 13, title_col, star_tint, 17))
			top_row.add_child(hdr_box)

			var badge_txt := ""
			if has_pending:
				badge_txt = "CHỜ KÝ THĂNG HÀM"
			elif is_at_cap:
				badge_txt = "ĐẠT TRẦN"
			elif eligible and not next_rank_lbl.is_empty():
				badge_txt = "ĐỦ ĐK: %s -> %s" % [rank_lbl, next_rank_lbl]
			elif not at_max and not next_rank_lbl.is_empty():
				badge_txt = "%s -> %s" % [rank_lbl, next_rank_lbl]
			else:
				badge_txt = "ĐẠT TRẦN"

			var badge_p := PanelContainer.new()
			badge_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			badge_p.add_theme_stylebox_override("panel", _style_approval_badge_routine)
			top_row.add_child(badge_p)

			var badge_l := Label.new()
			badge_l.text = badge_txt
			badge_l.add_theme_font_size_override("font_size", 10)
			badge_l.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42) if (is_at_cap or eligible or has_pending) else Color(0.80, 0.94, 1.0))
			badge_p.add_child(badge_l)

			# Info line: Role · Unit · Rank Cap · Duty Days
			var promo_tag := (" · Đã thăng %d lần" % promo_cnt) if promo_cnt > 0 else ""
			var qncn_tag := " [QNCN]" if is_qncn else ""
			var meta_lbl := Label.new()
			meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			meta_lbl.add_theme_font_size_override("font_size", 11)
			meta_lbl.add_theme_color_override("font_color", Color(0.72, 0.90, 0.98))
			meta_lbl.text = "%s%s · %s · Trần chức vụ: %s · %d ngày công tác%s" % [role_title, qncn_tag, unit_lbl, cap_lbl, duty_days, promo_tag]
			cvb.add_child(meta_lbl)

			# Realtime live duty status line
			var live_lbl := Label.new()
			live_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			live_lbl.add_theme_font_size_override("font_size", 11)
			live_lbl.add_theme_color_override("font_color", Color(0.54, 0.98, 0.84))
			live_lbl.text = "Trạng thái: %s" % live_status_txt
			cvb.add_child(live_lbl)

			# V13.0.0 Mood Badge + Trait & Commander Rapport row (compact on 667x375 & 1280x720)
			var mood_style: StyleBoxFlat = _style_mood_badge_steady
			var mood_col: Color = Color(0.68, 0.92, 1.0)
			if mood_lbl == "Phấn khởi":
				mood_style = _style_mood_badge_high
				mood_col = Color(0.52, 0.98, 0.82)
			elif mood_lbl == "Hơi mệt":
				mood_style = _style_mood_badge_tired
				mood_col = Color(1.0, 0.72, 0.34)

			var social_row := HBoxContainer.new()
			social_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			social_row.alignment = BoxContainer.ALIGNMENT_CENTER
			social_row.add_theme_constant_override("separation", 8)
			cvb.add_child(social_row)

			var mood_badge_p := PanelContainer.new()
			mood_badge_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mood_badge_p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			mood_badge_p.add_theme_stylebox_override("panel", mood_style)
			social_row.add_child(mood_badge_p)

			var mood_badge_l := Label.new()
			mood_badge_l.text = "Tâm trạng: %s" % mood_lbl
			mood_badge_l.add_theme_font_size_override("font_size", 10)
			mood_badge_l.add_theme_color_override("font_color", mood_col)
			mood_badge_p.add_child(mood_badge_l)

			var social_lbl := Label.new()
			social_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			social_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			social_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			social_lbl.add_theme_font_size_override("font_size", 11)
			social_lbl.add_theme_color_override("font_color", Color(0.84, 0.93, 1.0))
			social_lbl.text = "Tính cách: %s · Thân tình: %s (%d%%)" % [trait_lbl, rapport_tier_lbl, rapport_pct]
			social_row.add_child(social_lbl)

			# Merit Progress Bar
			var prog_hb := HBoxContainer.new()
			prog_hb.add_theme_constant_override("separation", 8)
			prog_hb.alignment = BoxContainer.ALIGNMENT_CENTER
			cvb.add_child(prog_hb)

			var l_merit := Label.new()
			l_merit.add_theme_font_size_override("font_size", 11)
			l_merit.add_theme_color_override("font_color", Color(0.56, 1.0, 0.72) if eligible else Color(0.86, 0.94, 1.0))
			l_merit.text = "Thi đua: %d / %d" % [merit, merit_req]
			prog_hb.add_child(l_merit)

			var pb := ProgressBar.new()
			pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pb.custom_minimum_size = Vector2(80.0, 10.0)
			pb.show_percentage = false
			pb.min_value = 0.0
			pb.max_value = float(merit_req)
			pb.value = float(mini(merit, merit_req))
			pb.add_theme_stylebox_override("background", _style_stock_bar_bg)
			pb.add_theme_stylebox_override("fill", _style_stock_bar_fill_ok if eligible else _style_stock_bar_fill_warn)
			prog_hb.add_child(pb)

			# Action Row: [Đề Xuất Thăng Hàm] · [Điều Chuyển] · [Ghim GPS]
			var act_flow := HFlowContainer.new()
			act_flow.add_theme_constant_override("h_separation", 6)
			act_flow.add_theme_constant_override("v_separation", 5)
			cvb.add_child(act_flow)

			var cap_id := npc_id
			var cap_name := disp_name
			var cap_post := post_lbl
			var cap_pos := wpos

			var b_promo: Button
			if has_pending:
				b_promo = _make_btn("Chờ Ký -> Phê Duyệt", Vector2(158, 38), _style_btn_compact_active, Color(1.0, 0.95, 0.66), "promotion", Color(1.0, 0.88, 0.36))
				b_promo.add_theme_font_size_override("font_size", 11)
				b_promo.pressed.connect(func() -> void:
					_approval_filter = "personnel"
					_sync_approval_filter_buttons()
					open_approvals_tab()
				)
			elif at_max:
				b_promo = _make_btn("Đạt Cấp Bậc Trần", Vector2(138, 38), _style_chip_off, Color(0.68, 0.78, 0.86), "rank_star", Color(0.62, 0.72, 0.80))
				b_promo.add_theme_font_size_override("font_size", 11)
				b_promo.add_theme_stylebox_override("disabled", _style_chip_off)
				b_promo.add_theme_color_override("font_disabled_color", Color(0.66, 0.76, 0.84))
				b_promo.disabled = true
			elif eligible:
				b_promo = _make_btn("Đề Xuất Thăng Hàm", Vector2(152, 38), _style_btn_compact_gold, Color(1.0, 0.96, 0.72), "promotion", Color(1.0, 0.88, 0.36))
				b_promo.add_theme_font_size_override("font_size", 11)
				b_promo.pressed.connect(func() -> void:
					if IslandCommandManager == null or not IslandCommandManager.has_method("request_manual_promotion_dossier"):
						return
					_suppress_personnel_signal_refresh = true
					var res: Dictionary = IslandCommandManager.call("request_manual_promotion_dossier", cap_id)
					_suppress_personnel_signal_refresh = false
					var ok_r := bool(res.get("ok", false))
					var already_p := bool(res.get("already_pending", false))
					_show_personnel_feedback(str(res.get("toast", "")), ok_r or already_p, ok_r or already_p)
					_sync_approval_counts_from_manager()
					_refresh_personnel_tab()
				)
			else:
				b_promo = _make_btn("Đề Xuất Thăng Hàm", Vector2(146, 38), _style_chip_off, Color(0.66, 0.76, 0.84), "promotion", Color(0.58, 0.68, 0.76))
				b_promo.add_theme_font_size_override("font_size", 11)
				b_promo.add_theme_stylebox_override("disabled", _style_chip_off)
				b_promo.add_theme_color_override("font_disabled_color", Color(0.62, 0.72, 0.80))
				b_promo.disabled = true
			act_flow.add_child(b_promo)

			var is_post_open := (_expanded_post_npc_id == npc_id)
			var b_move := _make_btn(
				"Đóng Chọn Vị Trí" if is_post_open else "Điều Chuyển",
				Vector2(118, 38),
				_style_btn_compact_cyan if is_post_open else _style_btn_compact,
				Color(0.94, 0.99, 1.0),
				"compass",
				Color(0.46, 0.94, 1.0)
			)
			b_move.add_theme_font_size_override("font_size", 11)
			b_move.pressed.connect(func() -> void:
				_expanded_post_npc_id = "" if (_expanded_post_npc_id == cap_id) else cap_id
				_refresh_personnel_tab()
			)
			act_flow.add_child(b_move)

			var b_gps := _make_btn("Ghim GPS", Vector2(96, 38), _style_btn_compact, Color(1.0, 0.94, 0.60), "gps", Color(1.0, 0.86, 0.36))
			b_gps.add_theme_font_size_override("font_size", 11)
			b_gps.pressed.connect(func() -> void:
				if GameState != null:
					GameState.set_gps_pin("%s (%s)" % [cap_name, cap_post], cap_pos, "soldier")
				if _map_canvas != null:
					_map_canvas.queue_redraw()
				_show_personnel_feedback("[GPS] Đã ghim tọa độ trực tiếp của %s (%s)." % [cap_name, cap_post], true, false)
			)
			act_flow.add_child(b_gps)

			# Inline Compact Duty Post Selector (expanded on [Điều Chuyển] tap)
			if is_post_open and not assignable_posts.is_empty():
				var post_box := PanelContainer.new()
				post_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				post_box.add_theme_stylebox_override("panel", _style_bda_cell)
				cvb.add_child(post_box)

				var pvb := VBoxContainer.new()
				pvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pvb.add_theme_constant_override("separation", 4)
				post_box.add_child(pvb)

				var ph := Label.new()
				ph.text = "Chọn vị trí điều chuyển cho %s:" % disp_name
				ph.add_theme_font_size_override("font_size", 11)
				ph.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))
				pvb.add_child(ph)

				var pflow := HFlowContainer.new()
				pflow.add_theme_constant_override("h_separation", 5)
				pflow.add_theme_constant_override("v_separation", 5)
				pvb.add_child(pflow)

				for post_v in assignable_posts:
					if not (post_v is Dictionary):
						continue
					var pd := post_v as Dictionary
					var pid := str(pd.get("id", ""))
					var plbl := str(pd.get("label", pid))
					var is_cur_p := (pid == post_id)
					var bp := _make_btn(
						plbl,
						Vector2(0, 38),
						_style_btn_compact_emerald if is_cur_p else _style_btn_compact,
						Color(0.92, 1.0, 0.95) if is_cur_p else Color(0.90, 0.96, 1.0),
						"check" if is_cur_p else "gps",
						Color(0.50, 1.0, 0.72) if is_cur_p else Color(0.56, 0.90, 1.0)
					)
					bp.add_theme_font_size_override("font_size", 11)
					var cap_pid := pid
					var cap_plbl := plbl
					bp.pressed.connect(func() -> void:
						if IslandCommandManager == null or not IslandCommandManager.has_method("reassign_soldier_post"):
							return
						_suppress_personnel_signal_refresh = true
						var moved := bool(IslandCommandManager.call("reassign_soldier_post", cap_id, cap_pid))
						_suppress_personnel_signal_refresh = false
						_expanded_post_npc_id = ""
						if moved:
							_show_personnel_feedback("[PHÒNG QUÂN LỰC] Đã điều chuyển %s tới: %s." % [cap_name, cap_plbl], true, false)
						else:
							_show_personnel_feedback("[PHÒNG QUÂN LỰC] Không thể điều chuyển %s lúc này." % cap_name, false, false)
						_refresh_personnel_tab()
					)
					pflow.add_child(bp)

	_apply_scroll_pass_filters(_personnel_vb)
	TouchScrollGuard.refresh_children(_personnel_sc)


func _wrap_icon_label(hb: HBoxContainer) -> HBoxContainer:
	if hb != null:
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if hb.get_child_count() >= 2 and hb.get_child(1) is Label:
			var l := hb.get_child(1) as Label
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return hb


func _make_fc_sublabel(txt: String, col: Color = Color(0.68, 0.88, 0.98)) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", col)
	return l


func _build_fleet_command_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardFleetCommand"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var hdr := _wrap_icon_label(UIIcons.make_icon_label("helm", "BẢNG ĐIỀU KHIỂN BIÊN ĐỘI HẢI QUÂN", 13, Color(1.0, 0.90, 0.40), Color(1.0, 0.86, 0.34), 17))
	vb.add_child(hdr)

	_lbl_fc_summary = Label.new()
	_lbl_fc_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_fc_summary.add_theme_font_size_override("font_size", 12)
	_lbl_fc_summary.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0))
	_lbl_fc_summary.text = "Đội hình: Độc Lập · ROE: Hòa Bình\nKilo 636: 0m Nổi · Tuyến: Biên đội sẵn sàng nhận lệnh"
	vb.add_child(_lbl_fc_summary)

	# 1. 4 Fleet Formations (2x2 Grid)
	vb.add_child(_make_fc_sublabel("4 Đội Hình Biên Đội:"))
	var form_grid := GridContainer.new()
	form_grid.columns = 2
	form_grid.add_theme_constant_override("h_separation", 5)
	form_grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(form_grid)

	for fd in FLEET_FORMATION_DEFS:
		var fid := str(fd["id"])
		var b := _make_btn(str(fd["label"]), Vector2(0, 42), _style_btn_compact, Color(0.95, 0.99, 1.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			var fcm := _get_fleet_command_manager()
			if fcm != null and fcm.has_method("command_formation"):
				fcm.call("command_formation", fid, Vector2.INF)
			_refresh_navy_fleet_tab()
			if _map_canvas != null:
				_map_canvas.queue_redraw()
		)
		form_grid.add_child(b)
		_fc_formation_btns[fid] = b
		_fc_compact_btns.append(b)

	# 2. 3 Rules of Engagement (ROE) (3-col Grid)
	vb.add_child(_make_fc_sublabel("3 Chế Độ Tác Chiến (ROE):"))
	var roe_grid := GridContainer.new()
	roe_grid.columns = 3
	roe_grid.add_theme_constant_override("h_separation", 5)
	roe_grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(roe_grid)

	for rd in FLEET_ROE_DEFS:
		var rid := str(rd["id"])
		var b := _make_btn(str(rd["label"]), Vector2(0, 42), _style_btn_compact, Color(0.95, 0.99, 1.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			var fcm := _get_fleet_command_manager()
			if fcm != null and fcm.has_method("set_roe"):
				fcm.call("set_roe", rid)
			_refresh_navy_fleet_tab()
		)
		roe_grid.add_child(b)
		_fc_roe_btns[rid] = b
		_fc_compact_btns.append(b)

	# 3. Kilo 636 Target Depth (3-col Grid)
	vb.add_child(_make_fc_sublabel("Độ Sâu Kilo 636:"))
	var depth_grid := GridContainer.new()
	depth_grid.columns = 3
	depth_grid.add_theme_constant_override("h_separation", 5)
	depth_grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(depth_grid)

	for dd in KILO_DEPTH_DEFS:
		var dm := float(dd["depth"])
		var b := _make_btn(str(dd["label"]), Vector2(0, 42), _style_btn_compact, Color(0.95, 0.99, 1.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			var fcm := _get_fleet_command_manager()
			if fcm != null and fcm.has_method("set_kilo_target_depth"):
				fcm.call("set_kilo_target_depth", dm)
			_refresh_navy_fleet_tab()
		)
		depth_grid.add_child(b)
		_fc_depth_btns[int(round(dm))] = b
		_fc_compact_btns.append(b)

	# 4. Fleet-Wide Recall (no duplicate Ka-27PL, SAR-01, or Bridge buttons — those live on each vessel card!)
	_btn_fc_rth = _make_btn("Biên Đội Về Cảng", Vector2(0, 44), _style_btn_compact_danger, Color(1.0, 0.94, 0.92), "anchor", Color(1.0, 0.72, 0.62))
	_btn_fc_rth.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fc_rth.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_fc_rth.add_theme_font_size_override("font_size", 13)
	UIIcons.apply_button_icon(_btn_fc_rth, "anchor", 15, Color(1.0, 0.72, 0.62))
	_btn_fc_rth.add_theme_constant_override("h_separation", 5)
	_btn_fc_rth.pressed.connect(func() -> void:
		var fcm := _get_fleet_command_manager()
		if fcm != null and fcm.has_method("command_fleet_return_to_harbor"):
			fcm.call("command_fleet_return_to_harbor")
		_refresh_navy_fleet_tab()
		if _map_canvas != null:
			_map_canvas.queue_redraw()
	)
	vb.add_child(_btn_fc_rth)
	_fc_compact_btns.append(_btn_fc_rth)


func _build_hq179_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardHQ179"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label("ship", "Kỳ Hạm HQ-179 Đinh Tiên Hoàng (Project 22350)", 13, Color(1.0, 0.90, 0.44), Color(1.0, 0.84, 0.34), 17))
	vb.add_child(lbl)

	_lbl_hq179_status = Label.new()
	_lbl_hq179_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_hq179_status.add_theme_font_size_override("font_size", 12)
	_lbl_hq179_status.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_lbl_hq179_status.text = "Trạng thái: Neo Cầu Cảng HQ-179 · HDG 180° · 0.0 km/h | Ka-27PL: Trong Hầm"
	vb.add_child(_lbl_hq179_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var b_bridge := _make_btn("Lên Cầu Lái", Vector2(128, 42), _style_btn_compact_gold, Color(1.0, 0.95, 0.62), "helm", Color(1.0, 0.88, 0.36))
	b_bridge.name = "BtnHQ179Bridge"
	b_bridge.add_theme_font_size_override("font_size", 12)
	b_bridge.pressed.connect(func() -> void:
		close_tablet()
		board_ship_bridge_requested.emit("hq179")
	)
	flow.add_child(b_bridge)

	for a in [
		["Tuần Tra Biển Đông", "hq179", "patrol", _style_btn_compact_active, "compass"],
		["Về Cầu Cảng HQ-179", "hq179", "return", _style_btn_compact, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(140, 42), a[3], Color(0.96, 0.99, 1.0), str(a[4]), Color(1.0, 0.88, 0.46))
		b.add_theme_font_size_override("font_size", 12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void:
			IslandCommandManager.issue_fleet_order(uid, mid)
			_refresh_navy_fleet_tab()
		)
		flow.add_child(b)

	_btn_hq179_ka27_toggle = _make_btn("Ka-27PL Săn Ngầm", Vector2(158, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), "helicopter", Color(0.46, 0.98, 0.90))
	_btn_hq179_ka27_toggle.name = "BtnHQ179Ka27Toggle"
	_btn_hq179_ka27_toggle.add_theme_font_size_override("font_size", 12)
	_btn_hq179_ka27_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_hq179_ka27_toggle.pressed.connect(func() -> void:
		var fcm := _get_fleet_command_manager()
		if fcm != null and fcm.has_method("command_launch_or_recall_heli"):
			fcm.call("command_launch_or_recall_heli", "ka27pl")
		else:
			IslandCommandManager.issue_fleet_order("hq179", "ka27_toggle")
		_refresh_navy_fleet_tab()
	)
	flow.add_child(_btn_hq179_ka27_toggle)

	_btn_hq179_boat_toggle = _make_btn("Hạ/Thu Xuồng HQ-179-01", Vector2(174, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), "boat", Color(0.56, 0.94, 1.0))
	_btn_hq179_boat_toggle.name = "BtnHQ179BoatToggle"
	_btn_hq179_boat_toggle.add_theme_font_size_override("font_size", 12)
	_btn_hq179_boat_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_hq179_boat_toggle.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("hq179", "boat_toggle")
		_refresh_navy_fleet_tab()
	)
	flow.add_child(_btn_hq179_boat_toggle)


func _build_csb8002_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardCSB8002"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label("csb", "Tàu CSB 8002 · DN-2000", 13, Color(0.42, 0.92, 1.0), Color(0.28, 0.90, 1.0), 17))
	vb.add_child(lbl)

	_lbl_csb8002_status = Label.new()
	_lbl_csb8002_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_csb8002_status.add_theme_font_size_override("font_size", 12)
	_lbl_csb8002_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_csb8002_status.text = "Trạng thái: Neo Cầu Cảng 3 · HDG 180° · 0.0 km/h | SAR: Đậu Sàn Đáp"
	vb.add_child(_lbl_csb8002_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var b_bridge := _make_btn("Lên Cầu Lái", Vector2(128, 42), _style_btn_compact_cyan, Color(0.92, 0.99, 1.0), "helm", Color(0.32, 0.92, 1.0))
	b_bridge.name = "BtnCSB8002Bridge"
	b_bridge.add_theme_font_size_override("font_size", 12)
	b_bridge.pressed.connect(func() -> void:
		close_tablet()
		board_ship_bridge_requested.emit("csb8002")
	)
	flow.add_child(b_bridge)

	for a in [
		["Tuần Tra Trường Sa", "csb8002", "patrol", _style_btn_compact, "compass"],
		["Ra DK1/15", "csb8002", "dk1", _style_btn_compact, "dk1"],
		["Cứu Hộ Ngoài Khơi", "csb8002", "rescue", _style_btn_compact_gold, "sos"],
		["Về Cầu Cảng 3", "csb8002", "return", _style_btn_compact, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(126, 42), a[3], Color(0.95, 0.99, 1.0), str(a[4]), Color(0.75, 0.95, 1.0))
		b.add_theme_font_size_override("font_size", 12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void:
			IslandCommandManager.issue_fleet_order(uid, mid)
			_refresh_navy_fleet_tab()
		)
		flow.add_child(b)

	_btn_csb_heli_toggle = _make_btn("SAR-01 Tuần Tra / Về Tàu", Vector2(184, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), "helicopter", Color(1.0, 0.86, 0.42))
	_btn_csb_heli_toggle.name = "BtnCSBHeliToggle"
	_btn_csb_heli_toggle.add_theme_font_size_override("font_size", 12)
	_btn_csb_heli_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_csb_heli_toggle.pressed.connect(func() -> void:
		var fcm := _get_fleet_command_manager()
		if fcm != null and fcm.has_method("command_launch_or_recall_heli"):
			fcm.call("command_launch_or_recall_heli", "sar01")
		else:
			IslandCommandManager.issue_fleet_order("csb8002", "csb_heli_toggle")
		_refresh_navy_fleet_tab()
	)
	flow.add_child(_btn_csb_heli_toggle)


func _build_csb8005_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardCSB8005"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label("csb", "Tàu CSB 8005 · Damen OPV 1800", 13, Color(1.0, 0.72, 0.36), Color(1.0, 0.56, 0.24), 17))
	vb.add_child(lbl)

	_lbl_csb8005_status = Label.new()
	_lbl_csb8005_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_csb8005_status.add_theme_font_size_override("font_size", 12)
	_lbl_csb8005_status.add_theme_color_override("font_color", Color(1.0, 0.86, 0.68))
	_lbl_csb8005_status.text = "Trạng thái: Neo Cầu Cảng 3 Tây · HDG 180° · 0.0 km/h | Sân Đáp Mở EC-225"
	vb.add_child(_lbl_csb8005_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var b_bridge := _make_btn("Lên Cầu Lái", Vector2(128, 42), _style_btn_compact_gold, Color(1.0, 0.96, 0.84), "helm", Color(1.0, 0.76, 0.32))
	b_bridge.name = "BtnCSB8005Bridge"
	b_bridge.add_theme_font_size_override("font_size", 12)
	b_bridge.pressed.connect(func() -> void:
		close_tablet()
		board_ship_bridge_requested.emit("csb8005")
	)
	flow.add_child(b_bridge)

	for a in [
		["Tuần Tra Trường Sa", "csb8005", "patrol", _style_btn_compact, "compass"],
		["Ra DK1/15", "csb8005", "dk1", _style_btn_compact, "dk1"],
		["Cứu Hộ Ngoài Khơi", "csb8005", "rescue", _style_btn_compact_gold, "sos"],
		["Về Cầu Cảng 3 Tây", "csb8005", "return", _style_btn_compact, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(126, 42), a[3], Color(0.95, 0.99, 1.0), str(a[4]), Color(1.0, 0.82, 0.50))
		b.add_theme_font_size_override("font_size", 12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void:
			IslandCommandManager.issue_fleet_order(uid, mid)
			_refresh_navy_fleet_tab()
		)
		flow.add_child(b)


func _build_kilo636_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardKilo636"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label("submarine", "Tàu Ngầm Kilo 636 HQ-182 Hà Nội", 13, Color(0.32, 0.98, 0.74), Color(0.26, 0.98, 0.72), 17))
	vb.add_child(lbl)

	_lbl_kilo636_status = Label.new()
	_lbl_kilo636_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_kilo636_status.add_theme_font_size_override("font_size", 12)
	_lbl_kilo636_status.add_theme_color_override("font_color", Color(0.76, 0.96, 0.90))
	_lbl_kilo636_status.text = "Trạng thái: Neo Cầu Nhánh 2 Tây · HDG 180° · 0.0 km/h · Lặn 0 m"
	vb.add_child(_lbl_kilo636_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var b_board := _make_btn("Chỉ Huy Trực Tiếp Kilo 636", Vector2(182, 42), _style_btn_compact_emerald, Color(0.94, 1.0, 0.96), "helm", Color(0.32, 0.98, 0.74))
	b_board.name = "BtnKilo636DirectBoard"
	b_board.add_theme_font_size_override("font_size", 12)
	b_board.pressed.connect(func() -> void:
		close_tablet()
		direct_command_kilo636_requested.emit()
	)
	flow.add_child(b_board)

	for a in [
		["Tuần Tra Tuyến Bắc", "ssn189", "north_patrol", _style_btn_compact, "compass"],
		["Cứu Hộ Ngoài Khơi", "ssn189", "rescue", _style_btn_compact_gold, "sos"],
		["Về Neo Cầu Nhánh 2 Tây", "ssn189", "recall", _style_btn_compact, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(138, 42), a[3], Color(0.95, 0.99, 1.0), str(a[4]), Color(0.56, 0.96, 0.84))
		b.add_theme_font_size_override("font_size", 12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void:
			IslandCommandManager.issue_fleet_order(uid, mid)
			_refresh_navy_fleet_tab()
		)
		flow.add_child(b)


func _build_c295m_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardC295M"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label("plane", "Vận tải C-295M (8901)", 13, Color(0.48, 0.94, 1.0), Color(0.42, 0.92, 1.0), 17))
	vb.add_child(lbl)

	_lbl_c295m_status = Label.new()
	_lbl_c295m_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_c295m_status.add_theme_font_size_override("font_size", 12)
	_lbl_c295m_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_c295m_status.text = "Trạng thái: Đậu Sân Đỗ S1"
	vb.add_child(_lbl_c295m_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var btn_supply := _make_btn("Bay Tiếp Tế", Vector2(130, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), "plane", Color(0.62, 0.95, 1.0))
	btn_supply.name = "BtnC295MSupply"
	btn_supply.add_theme_font_size_override("font_size", 12)
	btn_supply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_supply.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295m", "supply_flight")
		_refresh_air_squadron_tab()
	)
	flow.add_child(btn_supply)

	var btn_medevac := _make_btn("Cấp Cứu MEDEVAC", Vector2(162, 42), _style_btn_compact_gold, Color(1.0, 0.96, 0.76), "sos", Color(1.0, 0.72, 0.48))
	btn_medevac.name = "BtnC295MMedevac"
	btn_medevac.add_theme_font_size_override("font_size", 12)
	btn_medevac.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_medevac.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295m", "medevac_flight")
		_refresh_air_squadron_tab()
	)
	flow.add_child(btn_medevac)

	var btn_cam := _make_btn("Xem Camera 360°", Vector2(150, 42), _style_btn_compact_cyan, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnC295MCamera"
	btn_cam.add_theme_font_size_override("font_size", 12)
	btn_cam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("c295m")
	)
	flow.add_child(btn_cam)


func _build_c295_aewc_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardC295Aewc"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label("radar", "Cảnh Báo Sớm C-295 AEW&C (8904)", 13, Color(0.44, 0.98, 0.78), Color(0.36, 0.98, 0.72), 17))
	vb.add_child(lbl)

	_lbl_c295_aewc_status = Label.new()
	_lbl_c295_aewc_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_c295_aewc_status.add_theme_font_size_override("font_size", 12)
	_lbl_c295_aewc_status.add_theme_color_override("font_color", Color(0.76, 0.96, 0.90))
	_lbl_c295_aewc_status.text = "Trạng thái: Trực Chiến Sân Đỗ S2 | LINK-T: CHỜ CẤT CÁNH"
	vb.add_child(_lbl_c295_aewc_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	_btn_c295_aewc_scramble = _make_btn("Cất Cánh Cảnh Giới", Vector2(166, 42), _style_btn_compact_gold, Color(1.0, 0.96, 0.76), "radar", Color(0.42, 0.98, 0.82))
	_btn_c295_aewc_scramble.name = "BtnC295AewcScramble"
	_btn_c295_aewc_scramble.add_theme_font_size_override("font_size", 12)
	_btn_c295_aewc_scramble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_c295_aewc_scramble.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295_aewc", "scramble")
		_refresh_air_squadron_tab()
	)
	flow.add_child(_btn_c295_aewc_scramble)

	_btn_c295_aewc_recall = _make_btn("Thu Hồi Sân Đỗ", Vector2(142, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), "land", Color(0.76, 0.94, 1.0))
	_btn_c295_aewc_recall.name = "BtnC295AewcRecall"
	_btn_c295_aewc_recall.add_theme_font_size_override("font_size", 12)
	_btn_c295_aewc_recall.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_c295_aewc_recall.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295_aewc", "recall")
		_refresh_air_squadron_tab()
	)
	flow.add_child(_btn_c295_aewc_recall)

	var btn_cam := _make_btn("Xem Camera 360°", Vector2(150, 42), _style_btn_compact_cyan, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnC295AewcCamera"
	btn_cam.add_theme_font_size_override("font_size", 12)
	btn_cam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("c295_aewc")
	)
	flow.add_child(btn_cam)


func _build_casa212_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardCasa212"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("plane", "Tuần Thám Biển CASA-212 (8981)", 13, Color(0.68, 0.92, 1.0), Color(0.64, 0.92, 1.0), 17)))

	_lbl_casa212_status = Label.new()
	_lbl_casa212_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_casa212_status.add_theme_font_size_override("font_size", 12)
	_lbl_casa212_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_casa212_status.text = "Trạng thái: Đậu sân đỗ"
	vb.add_child(_lbl_casa212_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var btn_recon := _make_btn("CASA-212 Trinh Sát Biển", Vector2(180, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), "plane", Color(0.68, 0.94, 1.0))
	btn_recon.name = "BtnCasa212Recon"
	btn_recon.add_theme_font_size_override("font_size", 12)
	btn_recon.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("casa212", "recon_sortie")
		_refresh_air_squadron_tab()
	)
	flow.add_child(btn_recon)

	var btn_cam := _make_btn("Xem Camera 360°", Vector2(150, 42), _style_btn_compact_cyan, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnCasa212Camera"
	btn_cam.add_theme_font_size_override("font_size", 12)
	btn_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("casa212")
	)
	flow.add_child(btn_cam)


func _build_vn8618_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardVN8618Consolidated"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("helicopter", "Trực Thăng VN-8618 (Tiếp Tế DK1/15 & Thay Ca Giàn Khoan)", 13, Color(0.42, 0.96, 1.0), Color(0.36, 0.96, 1.0), 17)))

	_lbl_vn8618_status = Label.new()
	_lbl_vn8618_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_vn8618_status.add_theme_font_size_override("font_size", 12)
	_lbl_vn8618_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_vn8618_status.text = "Trạng thái: Đậu Sân Đỗ H2 · Đã giao DK1: 0 chuyến"
	vb.add_child(_lbl_vn8618_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	_btn_dk1_heli_sortie = _make_btn("Bay Tiếp Tế DK1/15", Vector2(168, 42), _style_btn_compact_gold, Color(1.0, 0.96, 0.72), "dk1", Color(1.0, 0.88, 0.40))
	_btn_dk1_heli_sortie.name = "BtnDK1ResupplySortie"
	_btn_dk1_heli_sortie.add_theme_font_size_override("font_size", 12)
	_btn_dk1_heli_sortie.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("dk1_heli", "supply_sortie")
		_show_air_feedback("[VN-8618] Đã lệnh trực thăng cất cánh tiếp tế Nhà Giàn DK1/15.", false)
		_refresh_air_squadron_tab()
	)
	flow.add_child(_btn_dk1_heli_sortie)

	_btn_oil_heli_crew = _make_btn("Thay Ca Giàn Đại Hùng", Vector2(178, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), "oil_rig", Color(1.0, 0.74, 0.30))
	_btn_oil_heli_crew.name = "BtnVN8618OilRigCrew"
	_btn_oil_heli_crew.add_theme_font_size_override("font_size", 12)
	_btn_oil_heli_crew.pressed.connect(func() -> void:
		var oil_mgr := get_node_or_null("/root/OilGasManager")
		var dispatched := false
		if oil_mgr != null and oil_mgr.has_method("request_crew_heli_sortie"):
			dispatched = bool(oil_mgr.call("request_crew_heli_sortie", "crew_change"))
		if dispatched:
			_show_air_feedback("[VN-8618] Đã lệnh trực thăng bay thay ca kỹ sư Giàn ĐẠI HÙNG-TS.", false)
		else:
			_show_air_feedback("[VN-8618] VN-8618 đang bận bay hoặc thời tiết bão không cho cất cánh!", true)
		_refresh_air_squadron_tab()
	)
	flow.add_child(_btn_oil_heli_crew)

	var btn_cam := _make_btn("Xem Camera VN-8618", Vector2(166, 42), _style_btn_compact_cyan, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnVN8618Camera"
	btn_cam.add_theme_font_size_override("font_size", 12)
	btn_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("vn8618")
	)
	flow.add_child(btn_cam)


func _build_ec225_flycam_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardEC225Flycam"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("helicopter", "Trực Thăng EC-225 Thủ Trưởng & Flycam Cá Nhân", 13, Color(1.0, 0.88, 0.42), Color(0.98, 0.78, 0.34), 17)))

	_lbl_ec225_status = Label.new()
	_lbl_ec225_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_ec225_status.add_theme_font_size_override("font_size", 12)
	_lbl_ec225_status.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	_lbl_ec225_status.text = "Trạng thái EC-225: Sẵn sàng Sân Đỗ H"
	vb.add_child(_lbl_ec225_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var btn_ec := _make_btn("Chuẩn Bị EC-225 Đón Thủ Trưởng", Vector2(218, 42), _style_btn_compact_gold, Color(1.0, 0.96, 0.72), "helicopter", Color(1.0, 0.86, 0.36))
	btn_ec.name = "BtnEC225Standby"
	btn_ec.add_theme_font_size_override("font_size", 12)
	btn_ec.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("ec225", "standby_commander")
		_refresh_air_squadron_tab()
	)
	flow.add_child(btn_ec)

	var btn_fly := _make_btn("Tung Flycam Cá Nhân (F6)", Vector2(188, 42), _style_btn_compact_active, Color(0.95, 0.99, 1.0), "drone", Color(0.36, 0.98, 0.88))
	btn_fly.name = "BtnTabletFlycam"
	btn_fly.add_theme_font_size_override("font_size", 12)
	btn_fly.pressed.connect(func() -> void:
		close_tablet()
		flycam_requested.emit()
	)
	flow.add_child(btn_fly)


func _add_fleet_card(parent: VBoxContainer, icon_id: String, title: String, actions: Array) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label(icon_id, title, 12, Color(0.96, 0.90, 0.56), Color(0.96, 0.86, 0.42), 16))
	vb.add_child(lbl)

	var is_single := (actions.size() == 1)
	var container: Container = vb if is_single else HFlowContainer.new()
	if not is_single:
		container.add_theme_constant_override("h_separation", 6)
		container.add_theme_constant_override("v_separation", 6)
		vb.add_child(container)

	for a in actions:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var ico: String = str(a[3]) if a.size() > 3 else ""
		var min_w := 0 if is_single else 124
		var b := _make_btn(str(a[0]), Vector2(min_w, 42), _style_btn_compact, Color(0.95, 0.99, 1.0), ico, Color(0.68, 0.94, 1.0))
		b.add_theme_font_size_override("font_size", 12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_single:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: IslandCommandManager.issue_fleet_order(uid, mid))
		container.add_child(b)


func _format_ka27_tablet_status(ka_state: String, ka_airborne: bool) -> String:
	match ka_state:
		"hangar_stowed":
			return "Trong Hầm"
		"deck_spotted_ready":
			return "Đậu Sân Đáp H"
		"taxi_out_to_pad", "taxi_out", "taxi_in_to_hangar", "spool_up", "spool_down", "takeoff", "landing_approach", "landing_descend", "landing":
			return "Đang Chuẩn Bị"
		"asw_patrol", "dipping_sonar", "torpedo_drop":
			return "Đang Tuần Tra"
	if ka_state.begins_with("landing") or ka_state.begins_with("taxi_"):
		return "Đang Chuẩn Bị"
	return "Đang Tuần Tra" if ka_airborne else "Trong Hầm"


func _build_logistics_warehouse_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.name = "CardLogisticsWarehouse"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_theme_constant_override("separation", 6)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(hdr)

	var ico_wh := TextureRect.new()
	ico_wh.texture = UIIcons.get_icon("warehouse", Color(1.0, 0.86, 0.34))
	ico_wh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_wh.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_wh.custom_minimum_size = Vector2(17.0, 17.0)
	ico_wh.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ico_wh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(ico_wh)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "ĐIỀU PHỐI KHO HẬU CẦN & XE TẢI KAMAZ-65224"
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr_lbl.add_theme_font_size_override("font_size", 13)
	hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	hdr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(hdr_lbl)

	var ico_tr := TextureRect.new()
	ico_tr.texture = UIIcons.get_icon("truck", Color(0.46, 0.96, 1.0))
	ico_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico_tr.custom_minimum_size = Vector2(17.0, 17.0)
	ico_tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ico_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_child(ico_tr)

	# Live 6-category stock progress bars
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(grid)

	_log_stock_bars.clear()
	_log_stock_pct_lbls.clear()
	for sk in WAREHOUSE_STOCK_KEYS:
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 2)
		grid.add_child(cell)

		var top_r := HBoxContainer.new()
		top_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(top_r)

		var lbl_name := Label.new()
		lbl_name.text = str(IslandCommandManager.STOCK_LABELS_VI.get(sk, sk))
		lbl_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_name.clip_text = true
		lbl_name.add_theme_font_size_override("font_size", 11)
		lbl_name.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
		top_r.add_child(lbl_name)

		var lbl_pct := Label.new()
		lbl_pct.text = "80%"
		lbl_pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lbl_pct.add_theme_font_size_override("font_size", 11)
		lbl_pct.add_theme_color_override("font_color", Color(0.48, 0.98, 0.72))
		top_r.add_child(lbl_pct)

		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 100.0
		pb.value = 80.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 8)
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pb.add_theme_stylebox_override("background", _style_stock_bar_bg)
		pb.add_theme_stylebox_override("fill", _style_stock_bar_fill_ok)
		cell.add_child(pb)

		_log_stock_bars[sk] = pb
		_log_stock_pct_lbls[sk] = lbl_pct

	_lbl_log_route_status = Label.new()
	_lbl_log_route_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_log_route_status.add_theme_font_size_override("font_size", 12)
	_lbl_log_route_status.add_theme_color_override("font_color", Color(0.76, 0.95, 1.0))
	_lbl_log_route_status.text = "Trạng thái KamAZ-65224: Sẵn sàng nhận lệnh vận chuyển."
	vb.add_child(_lbl_log_route_status)

	var act_flow := HFlowContainer.new()
	act_flow.add_theme_constant_override("h_separation", 6)
	act_flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(act_flow)

	_btn_log_dispatch = _make_btn("Cấp Lệnh Chạy KamAZ", Vector2(168, 42), _style_btn_gold, Color(1.0, 0.95, 0.62), "truck", Color(1.0, 0.88, 0.38))
	_btn_log_dispatch.name = "BtnLogisticsDispatchKamAZ"
	_btn_log_dispatch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_log_dispatch.pressed.connect(func() -> void:
		if IslandCommandManager != null and IslandCommandManager.has_method("start_logistics_mission"):
			var res: Dictionary = IslandCommandManager.start_logistics_mission("")
			if _lbl_log_feedback != null and not str(res.get("toast", "")).is_empty():
				_lbl_log_feedback.text = str(res.get("toast", ""))
				_lbl_log_feedback.visible = true
		_refresh_logistics_card()
		if _map_canvas != null:
			_map_canvas.queue_redraw()
	)
	act_flow.add_child(_btn_log_dispatch)

	_btn_log_pin_gps = _make_btn("Ghim GPS Điểm Hàng", Vector2(156, 42), _style_btn_active, Color(0.95, 0.99, 1.0), "gps", Color(1.0, 0.88, 0.36))
	_btn_log_pin_gps.name = "BtnLogisticsPinGPS"
	_btn_log_pin_gps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_log_pin_gps.pressed.connect(_on_logistics_pin_gps_pressed)
	act_flow.add_child(_btn_log_pin_gps)

	# Unified 9 KamAZ Routes (6 Island Supply + 3 Oil/Gas Fuel Depot)
	_log_route_btns.clear()

	var l_isl_r := Label.new()
	l_isl_r.text = "6 Tuyến Hậu Cần Trên Đảo (Chọn trực tiếp cho KamAZ-65224):"
	l_isl_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_isl_r.add_theme_font_size_override("font_size", 11)
	l_isl_r.add_theme_color_override("font_color", Color(0.72, 0.90, 0.98))
	vb.add_child(l_isl_r)

	var isl_routes_flow := HFlowContainer.new()
	isl_routes_flow.add_theme_constant_override("h_separation", 5)
	isl_routes_flow.add_theme_constant_override("v_separation", 5)
	vb.add_child(isl_routes_flow)

	for rdef in KAMAZ_ISLAND_ROUTES:
		var rid := str(rdef["id"])
		var rlbl := str(rdef["label"])
		var rico := str(rdef["icon"])
		var rtint := rdef["tint"] as Color
		var br := _make_btn(rlbl, Vector2(0, 38), _style_btn_compact, Color(0.94, 0.98, 1.0), rico, rtint)
		br.add_theme_font_size_override("font_size", 11)
		UIIcons.apply_button_icon(br, rico, 14, rtint)
		br.add_theme_constant_override("h_separation", 4)
		br.pressed.connect(func() -> void: _dispatch_kamaz_route(rid, rlbl))
		isl_routes_flow.add_child(br)
		_log_route_btns[rid] = br

	var l_oil_r := Label.new()
	l_oil_r.text = "3 Tuyến Nhiên Liệu Trạm Dầu Khí (Jet-A1 / Âu Tàu / Lữ Đoàn 147):"
	l_oil_r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_oil_r.add_theme_font_size_override("font_size", 11)
	l_oil_r.add_theme_color_override("font_color", Color(1.0, 0.84, 0.44))
	vb.add_child(l_oil_r)

	var oil_routes_flow := HFlowContainer.new()
	oil_routes_flow.add_theme_constant_override("h_separation", 5)
	oil_routes_flow.add_theme_constant_override("v_separation", 5)
	vb.add_child(oil_routes_flow)

	for odef in KAMAZ_OIL_ROUTES:
		var oid := str(odef["id"])
		var olbl := str(odef["label"])
		var oico := str(odef["icon"])
		var otint := odef["tint"] as Color
		var bo := _make_btn(olbl, Vector2(0, 38), _style_btn_compact, Color(1.0, 0.96, 0.86), oico, otint)
		bo.add_theme_font_size_override("font_size", 11)
		UIIcons.apply_button_icon(bo, oico, 14, otint)
		bo.add_theme_constant_override("h_separation", 4)
		bo.pressed.connect(func() -> void: _dispatch_kamaz_route(oid, olbl))
		oil_routes_flow.add_child(bo)
		_log_route_btns[oid] = bo

	_lbl_log_feedback = Label.new()
	_lbl_log_feedback.visible = false
	_lbl_log_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_log_feedback.add_theme_font_size_override("font_size", 11)
	_lbl_log_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	vb.add_child(_lbl_log_feedback)


func _dispatch_kamaz_route(route_id: String, route_label: String) -> void:
	if IslandCommandManager != null and IslandCommandManager.has_method("start_logistics_mission"):
		var res: Dictionary = IslandCommandManager.start_logistics_mission(route_id)
		if _lbl_log_feedback != null:
			_lbl_log_feedback.visible = true
			_lbl_log_feedback.text = str(res.get("toast", "[KAMAZ] Đã giao tuyến: %s." % route_label))
			_lbl_log_feedback.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44) if bool(res.get("ok", true)) else Color(1.0, 0.60, 0.42))
	_refresh_logistics_card()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_logistics_pin_gps_pressed() -> void:
	if IslandCommandManager != null and IslandCommandManager.has_method("get_active_logistics_mission"):
		var active := IslandCommandManager.get_active_logistics_mission()
		if not active.is_empty():
			var tpos_v: Variant = active.get("target_pos")
			if tpos_v is Vector3:
				var stg := str(active.get("stage", "TO_PICKUP"))
				var prefix := "[XẾP HÀNG] " if stg == "TO_PICKUP" else "[DỠ HÀNG] "
				var ico := "truck" if stg == "TO_PICKUP" else "warehouse"
				var tname := str(active.get("target_name", "Kho Hậu Cần"))
				GameState.set_gps_pin(prefix + tname, tpos_v as Vector3, ico)
				if _map_canvas != null:
					_map_canvas.queue_redraw()
				close_tablet()
				return
	var live_kamaz := _get_live_kamaz()
	var kpos := live_kamaz.global_position if (live_kamaz != null and live_kamaz.global_position.is_finite()) else Vector3(225.65, 2.66, -214.20)
	GameState.set_gps_pin("Xe Tải KamAZ-65224 6x6", kpos, "truck")
	if _map_canvas != null:
		_map_canvas.queue_redraw()
	close_tablet()


func _refresh_island_logistics_tab() -> void:
	if not visible or _active_tab != TAB_ISLAND or _island_mode != "logistics":
		_logistics_card_dirty = true
		return
	if _lbl_garrison_status != null and IslandCommandManager != null:
		var t_left := int(ceil(IslandCommandManager.active_garrison_timer))
		var t_tag := (" (còn %ds)" % t_left) if t_left > 0 else ""
		_lbl_garrison_status.text = "Trạng thái bộ đội: %s%s" % [IslandCommandManager.get_garrison_order_label(), t_tag]
	_refresh_logistics_card()


func _refresh_logistics_card() -> void:
	if not visible or _active_tab != TAB_ISLAND or _island_mode != "logistics":
		_logistics_card_dirty = true
		return
	_logistics_card_dirty = false
	if GameState != null and GameState.has_method("get_warehouse_stock_snapshot"):
		var snap: Dictionary = GameState.get_warehouse_stock_snapshot()
		for sk in WAREHOUSE_STOCK_KEYS:
			var val := clampi(int(snap.get(sk, 0)), 0, 100)
			if _log_stock_bars.has(sk):
				var pb := _log_stock_bars[sk] as ProgressBar
				if pb != null:
					pb.value = float(val)
					var fill_st := _style_stock_bar_fill_ok if val >= 60 else (_style_stock_bar_fill_warn if val >= 35 else _style_stock_bar_fill_low)
					if pb.get_theme_stylebox("fill") != fill_st:
						pb.add_theme_stylebox_override("fill", fill_st)
			if _log_stock_pct_lbls.has(sk):
				var pl := _log_stock_pct_lbls[sk] as Label
				if pl != null:
					pl.text = "%d%%" % val
					var pcol := Color(0.48, 0.98, 0.72) if val >= 60 else (Color(1.0, 0.86, 0.36) if val >= 35 else Color(1.0, 0.44, 0.36))
					pl.add_theme_color_override("font_color", pcol)
	if IslandCommandManager == null:
		return
	var active: Dictionary = IslandCommandManager.get_active_logistics_mission() if IslandCommandManager.has_method("get_active_logistics_mission") else {}
	var active_id := str(active.get("id", ""))
	for rid in _log_route_btns.keys():
		var rb := _log_route_btns[rid] as Button
		if rb != null:
			var is_act := (not active_id.is_empty() and str(rid) == active_id)
			var rst := _style_btn_compact_gold if is_act else _style_btn_compact
			rb.add_theme_stylebox_override("normal", rst)
			rb.add_theme_stylebox_override("hover", rst)
	var done_cnt := int(IslandCommandManager.logistics_completed_count)
	if _lbl_log_route_status != null:
		if active.is_empty():
			_lbl_log_route_status.text = "Tuyến KamAZ-65224: Sẵn sàng · Đã hoàn thành: %d chuyến tiếp tế" % done_cnt
			_lbl_log_route_status.add_theme_color_override("font_color", Color(0.76, 0.95, 1.0))
		else:
			var stg := str(active.get("stage", "TO_PICKUP"))
			var stitle := str(active.get("short_title", ""))
			var cargo := str(active.get("cargo_label", ""))
			if stg == "TO_PICKUP":
				_lbl_log_route_status.text = "Đang chạy: %s\nBước 1/2: Tới %s xếp '%s'" % [stitle, str(active.get("pickup_name", "")), cargo]
			else:
				_lbl_log_route_status.text = "Đang chạy: %s\nBước 2/2: Đã xếp '%s' -> Giao tới %s" % [stitle, cargo, str(active.get("dropoff_name", ""))]
			_lbl_log_route_status.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	if _btn_log_dispatch != null:
		_btn_log_dispatch.text = "Đổi Tuyến KamAZ Mới" if not active.is_empty() else "Cấp Lệnh Chạy KamAZ"
	if _btn_log_pin_gps != null:
		if active.is_empty():
			_btn_log_pin_gps.text = "Ghim GPS Xe KamAZ"
		elif str(active.get("stage", "TO_PICKUP")) == "TO_PICKUP":
			_btn_log_pin_gps.text = "Ghim GPS Xếp Hàng"
		else:
			_btn_log_pin_gps.text = "Ghim GPS Dỡ Hàng"


func _refresh_navy_fleet_tab() -> void:
	if not visible or _active_tab != TAB_NAVY or _navy_mode != "fleet":
		_navy_tab_dirty = true
		return
	_navy_tab_dirty = false
	var s := IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
	_refresh_fleet_command_card(s)
	if _lbl_fleet_status != null:
		_lbl_fleet_status.text = "HQ-179: %s  |  CSB 8002: %s  |  CSB 8005: %s\nKilo 636 HQ-182: %s  |  HQ-571: %s" % [
			str(s.get("hq179_state", "Neo Cầu Cảng HQ-179")),
			str(s.get("csb8002_state", "Neo Cầu Cảng 3")),
			str(s.get("csb8005_state", "Neo Cầu Cảng 3 Tây")),
			str(s.get("ssn189_status", "Neo Cầu Cảng 1")),
			str(s.get("hq561_status", "Đang hải trình")),
		]
	var ka_state := str(s.get("ka27pl_state", "hangar_stowed"))
	var ka_airborne := bool(s.get("ka27pl_airborne", false))
	var ka_status_txt := _format_ka27_tablet_status(ka_state, ka_airborne)
	if _lbl_hq179_status != null:
		var hq_kmh := _read_snap_kmh(s, "hq179_speed_kmh")
		_lbl_hq179_status.text = "Trạng thái: %s · HDG %03d° · %.1f km/h | Ka-27PL: %s | Xuồng: %s" % [
			str(s.get("hq179_state", "Neo Cầu Cảng HQ-179")),
			int(s.get("hq179_heading", 180)),
			hq_kmh,
			ka_status_txt,
			str(s.get("hq179_boat_label", "Trong Khoang")),
		]
	if _btn_hq179_ka27_toggle != null:
		var ka_btn_tier := 0
		if ka_state == "hangar_stowed":
			ka_btn_tier = 0
		elif ka_state == "deck_spotted_ready":
			ka_btn_tier = 1
		elif ka_state == "taxi_in_to_hangar" or ka_state.begins_with("landing"):
			ka_btn_tier = 2
		elif ka_airborne or ka_state in ["taxi_out_to_pad", "taxi_out", "spool_up", "spool_down", "takeoff", "asw_patrol", "dipping_sonar", "torpedo_drop"]:
			ka_btn_tier = 3
		if ka_btn_tier != _last_hq179_ka27_btn_tier:
			_last_hq179_ka27_btn_tier = ka_btn_tier
			var k_txt := "Ka-27PL Xuất Kích ASW"
			var k_ico := "helicopter"
			var kst: StyleBoxFlat = _style_btn_compact
			match ka_btn_tier:
				1:
					k_txt = "Ka-27PL Cất Cánh ASW"
					k_ico = "helicopter"
					kst = _style_btn_compact_gold
				2:
					k_txt = "Ka-27PL Đang Thu Hồi"
					k_ico = "land"
					kst = _style_btn_compact_active
				3:
					k_txt = "Thu Hồi Ka-27PL Về Hầm"
					k_ico = "land"
					kst = _style_btn_compact_active
			_btn_hq179_ka27_toggle.text = k_txt
			UIIcons.apply_button_icon(_btn_hq179_ka27_toggle, k_ico, 15, Color(0.46, 0.98, 0.90))
			_btn_hq179_ka27_toggle.add_theme_stylebox_override("normal", kst)
			_btn_hq179_ka27_toggle.add_theme_stylebox_override("hover", kst)
	if _btn_hq179_boat_toggle != null:
		var boat_out := str(s.get("hq179_boat_state", "stowed_in_bay")) != "stowed_in_bay"
		_btn_hq179_boat_toggle.text = "Thu Xuồng HQ-179-01" if boat_out else "Hạ Xuồng HQ-179-01"
		var bst := _style_btn_compact_active if boat_out else _style_btn_compact
		_btn_hq179_boat_toggle.add_theme_stylebox_override("normal", bst)
		_btn_hq179_boat_toggle.add_theme_stylebox_override("hover", bst)
	if _lbl_csb8002_status != null:
		var csb_kmh := _read_snap_kmh(s, "csb8002_speed_kmh")
		_lbl_csb8002_status.text = "Trạng thái: %s · HDG %03d° · %.1f km/h | SAR: %s" % [
			str(s.get("csb8002_state", "Neo Cầu Cảng 3")),
			int(s.get("csb8002_heading", 180)),
			csb_kmh,
			str(s.get("csb_heli_status", "Đậu Sàn Đáp")),
		]
	if _lbl_csb8005_status != null:
		var csb5_kmh := _read_snap_kmh(s, "csb8005_speed_kmh")
		_lbl_csb8005_status.text = "Trạng thái: %s · HDG %03d° · %.1f km/h | Sân Đáp Mở EC-225" % [
			str(s.get("csb8005_state", "Neo Cầu Cảng 3 Tây")),
			int(s.get("csb8005_heading", 180)),
			csb5_kmh,
		]
	if _btn_csb_heli_toggle != null:
		var heli_busy := bool(s.get("csb_heli_airborne", false)) or str(s.get("csb_heli_state", "parked")) == "spool_up"
		_btn_csb_heli_toggle.text = "Thu Hồi SAR-01 Về Tàu" if heli_busy else "SAR-01 Tuần Tra / Về Tàu"
		UIIcons.apply_button_icon(_btn_csb_heli_toggle, "land" if heli_busy else "helicopter", 15, Color(1.0, 0.86, 0.42))
		var hst := _style_btn_compact_active if heli_busy else _style_btn_compact
		_btn_csb_heli_toggle.add_theme_stylebox_override("normal", hst)
		_btn_csb_heli_toggle.add_theme_stylebox_override("hover", hst)
	if _lbl_kilo636_status != null:
		var sub_kmh := _read_snap_kmh(s, "ssn189_speed_kmh")
		var sub_depth := _clean_zero(float(s.get("ssn189_depth", 0.0)))
		_lbl_kilo636_status.text = "Trạng thái: %s · HDG %03d° · %.1f km/h · Lặn %.0f m" % [
			str(s.get("ssn189_status", "Neo Cầu Cảng 1")),
			int(s.get("ssn189_heading", 270)),
			sub_kmh,
			sub_depth,
		]


func _refresh_air_squadron_tab() -> void:
	if not visible or _active_tab != TAB_AIR or _air_mode != "squadron":
		_air_tab_dirty = true
		return
	_air_tab_dirty = false
	var s := IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}
	var sq := _get_su30_squadron()
	_update_su30_status_label(_lbl_su30_1_status, 0, "su30_1", s, sq)
	_update_su30_status_label(_lbl_su30_2_status, 1, "su30_2", s, sq)

	if _lbl_c295m_status != null:
		var c295m_ph := str(s.get("c295m_phase", "Đậu Sân Đỗ S1"))
		var c295m_kmh := _read_snap_kmh(s, "c295m_speed_kmh")
		var c295m_air := bool(s.get("c295m_airborne", false))
		if c295m_air or c295m_kmh > 2.0:
			_lbl_c295m_status.text = "Trạng thái: %s · %d km/h" % [c295m_ph, int(roundf(c295m_kmh))]
		else:
			_lbl_c295m_status.text = "Trạng thái: %s" % c295m_ph

	if _lbl_c295_aewc_status != null:
		var aewc_ph := str(s.get("c295_aewc_phase", "Trực Chiến Sân Đỗ S2"))
		var aewc_on_st := bool(s.get("c295_aewc_on_station", false))
		var aewc_air := bool(s.get("c295_aewc_airborne", false))
		var aewc_kmh := _read_snap_kmh(s, "c295_aewc_speed_kmh")
		var link_t_str := "LINK-T: PHÁT SÓNG TRỰC TUYẾN" if aewc_on_st else ("LINK-T: ĐỒNG BỘ ĐƯỜNG BAY" if aewc_air else "LINK-T: CHỜ CẤT CÁNH")
		if aewc_air or aewc_kmh > 2.0:
			_lbl_c295_aewc_status.text = "Trạng thái: %s · %d km/h | %s" % [aewc_ph, int(roundf(aewc_kmh)), link_t_str]
		else:
			_lbl_c295_aewc_status.text = "Trạng thái: %s | %s" % [aewc_ph, link_t_str]
		_lbl_c295_aewc_status.add_theme_color_override(
			"font_color",
			Color(0.36, 1.0, 0.74) if aewc_on_st else Color(0.76, 0.96, 0.90)
		)
	if _btn_c295_aewc_scramble != null and _btn_c295_aewc_recall != null:
		var aewc_busy := bool(s.get("c295_aewc_airborne", false)) or bool(s.get("c295_aewc_on_station", false))
		var sc_st := _style_btn_compact_active if aewc_busy else _style_btn_compact_gold
		_btn_c295_aewc_scramble.add_theme_stylebox_override("normal", sc_st)
		_btn_c295_aewc_scramble.add_theme_stylebox_override("hover", sc_st)
		var rc_st := _style_btn_compact_gold if aewc_busy else _style_btn_compact
		_btn_c295_aewc_recall.add_theme_stylebox_override("normal", rc_st)
		_btn_c295_aewc_recall.add_theme_stylebox_override("hover", rc_st)

	if _lbl_casa212_status != null:
		var casa_ph := str(s.get("casa212_phase", "Đậu sân đỗ"))
		var casa_air := bool(s.get("casa212_airborne", false))
		var casa_kmh := _read_snap_kmh(s, "casa212_speed_kmh") if s.has("casa212_speed_kmh") else (218.0 if casa_air else 0.0)
		if casa_air or casa_kmh > 2.0:
			_lbl_casa212_status.text = "Trạng thái: %s · %d km/h" % [casa_ph, int(roundf(casa_kmh))]
		else:
			_lbl_casa212_status.text = "Trạng thái: %s" % casa_ph

	if _lbl_vn8618_status != null:
		var dk1_st := str(s.get("dk1_heli_status", "Đậu Sân Đỗ H2"))
		var dk1_del := int(s.get("dk1_heli_supplies_delivered", 0))
		var shifts_n := 0
		var oil_mgr := get_node_or_null("/root/OilGasManager")
		if oil_mgr != null and oil_mgr.has_method("get_snapshot"):
			var os_v: Variant = oil_mgr.call("get_snapshot")
			if os_v is Dictionary:
				shifts_n = int((os_v as Dictionary).get("shift_rotations_completed", 0))
		_lbl_vn8618_status.text = "Trạng thái: %s · Đã giao DK1: %d chuyến · Thay ca Giàn: %d lượt" % [dk1_st, dk1_del, shifts_n]
	if _btn_dk1_heli_sortie != null:
		var dk1_busy := bool(s.get("dk1_heli_airborne", false)) or str(s.get("dk1_heli_phase", "parked_island")) != "parked_island"
		var dst := _style_btn_compact_active if dk1_busy else _style_btn_compact_gold
		_btn_dk1_heli_sortie.add_theme_stylebox_override("normal", dst)
		_btn_dk1_heli_sortie.add_theme_stylebox_override("hover", dst)

	if _lbl_ec225_status != null:
		_lbl_ec225_status.text = "Trạng thái EC-225: %s" % str(s.get("ec225_status", "Sẵn sàng Sân Đỗ H"))


func _refresh_fleet_command_card(s: Dictionary) -> void:
	var f_state: Dictionary = {}
	if not s.has("fleet_formation") or not s.has("fleet_roe"):
		var fcm := _get_fleet_command_manager()
		if fcm != null and fcm.has_method("get_fleet_command_state"):
			var st_v: Variant = fcm.call("get_fleet_command_state")
			if st_v is Dictionary:
				f_state = st_v as Dictionary
	var form_id := str(s.get("fleet_formation", f_state.get("fleet_formation", f_state.get("formation", "NONE"))))
	var form_lbl := str(s.get("fleet_formation_label", f_state.get("fleet_formation_label", f_state.get("formation_label", "Độc Lập"))))
	var roe_id := str(s.get("fleet_roe", f_state.get("fleet_roe", f_state.get("roe", "PEACEFUL"))))
	var roe_lbl := str(s.get("fleet_roe_label", f_state.get("fleet_roe_label", f_state.get("roe_label", roe_id))))
	var kilo_depth := _clean_zero(float(s.get("fleet_kilo_target_depth", f_state.get("fleet_kilo_target_depth", f_state.get("kilo_target_depth", 0.0)))))
	var prog := str(s.get("fleet_progress_summary", f_state.get("fleet_progress_summary", f_state.get("progress_summary", "Sẵn sàng nhận lệnh"))))
	if _lbl_fc_summary != null:
		var depth_tag := "0m Nổi" if kilo_depth < 5.0 else ("18m Tiềm Vọng" if kilo_depth < 40.0 else "%.0fm Lặn Sâu" % kilo_depth)
		_lbl_fc_summary.text = "Đội hình: %s · ROE: %s\nKilo 636: %s · Tuyến: %s" % [form_lbl, roe_lbl, depth_tag, prog]
	for fid in _fc_formation_btns.keys():
		var b := _fc_formation_btns[fid] as Button
		if b != null:
			var st := _style_btn_compact_gold if str(fid) == form_id else _style_btn_compact
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)
	for rid in _fc_roe_btns.keys():
		var b := _fc_roe_btns[rid] as Button
		if b != null:
			var st := _style_btn_compact
			if str(rid) == roe_id:
				st = _style_btn_compact_danger if str(rid) == "WEAPONS_FREE" else (_style_btn_compact_gold if str(rid) == "TRACK_ONLY" else _style_btn_compact_cyan)
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)
	var nearest_depth := 0 if kilo_depth < 9.0 else (18 if kilo_depth < 49.0 else 80)
	for dk in _fc_depth_btns.keys():
		var b := _fc_depth_btns[dk] as Button
		if b != null:
			var st := _style_btn_compact_emerald if int(dk) == nearest_depth else _style_btn_compact
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)


# ==============================================================================
# TAB 3 — QUẢN LÝ ĐẢO (4 SUB-MODES: ĐẢO & HẬU CẦN | DẦU KHÍ | DÂN VẬN & BÃO | QUÂN LỰC 88)
# ==============================================================================
func _build_tab_island(parent: Control) -> Control:
	_tab_island_root = Control.new()
	_tab_island_root.name = "TabIslandRoot"
	_tab_island_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_tab_island_root)

	var isl_outer_vb := VBoxContainer.new()
	isl_outer_vb.name = "TabIslandOuterVBox"
	isl_outer_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	isl_outer_vb.add_theme_constant_override("separation", 6)
	_tab_island_root.add_child(isl_outer_vb)

	# 4-button Segmented Mode Bar: Đảo & Hậu Cần | Dầu Khí | Dân Vận & Bão | Quân Lực (88)
	_island_mode_bar = HBoxContainer.new()
	_island_mode_bar.name = "IslandModeBar"
	_island_mode_bar.add_theme_constant_override("separation", 5)
	isl_outer_vb.add_child(_island_mode_bar)

	_btn_isl_mode_logistics = _make_btn("Đảo & Hậu Cần", Vector2(0, 40), _style_btn_compact_active, Color(1.0, 0.96, 0.74), "warehouse", Color(1.0, 0.88, 0.38))
	_btn_isl_mode_logistics.name = "BtnIslandModeLogistics"
	_btn_isl_mode_logistics.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_isl_mode_logistics.clip_text = true
	_btn_isl_mode_logistics.add_theme_font_size_override("font_size", 12)
	_btn_isl_mode_logistics.pressed.connect(func() -> void: set_island_mode("logistics"))
	_island_mode_bar.add_child(_btn_isl_mode_logistics)

	_btn_isl_mode_oil = _make_btn("Dầu Khí", Vector2(0, 40), _style_btn_compact, Color(0.92, 0.97, 1.0), "fuel", Color(1.0, 0.66, 0.24))
	_btn_isl_mode_oil.name = "BtnIslandModeOilGas"
	_btn_isl_mode_oil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_isl_mode_oil.clip_text = true
	_btn_isl_mode_oil.add_theme_font_size_override("font_size", 12)
	_btn_isl_mode_oil.pressed.connect(func() -> void: set_island_mode("oil_gas"))
	_island_mode_bar.add_child(_btn_isl_mode_oil)

	_btn_isl_mode_civic = _make_btn("Dân Vận & Bão", Vector2(0, 40), _style_btn_compact, Color(0.92, 0.97, 1.0), "heart", Color(0.55, 0.96, 0.78))
	_btn_isl_mode_civic.name = "BtnIslandModeCivic"
	_btn_isl_mode_civic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_isl_mode_civic.clip_text = true
	_btn_isl_mode_civic.add_theme_font_size_override("font_size", 12)
	_btn_isl_mode_civic.pressed.connect(func() -> void: set_island_mode("civic"))
	_island_mode_bar.add_child(_btn_isl_mode_civic)

	_btn_isl_mode_personnel = _make_btn("Quân Lực (%d)" % _get_dynamic_personnel_count(), Vector2(0, 40), _style_btn_compact, Color(0.92, 0.97, 1.0), "rank_star", Color(0.98, 0.84, 0.36))
	_btn_isl_mode_personnel.name = "BtnIslandModePersonnel"
	_btn_isl_mode_personnel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_isl_mode_personnel.clip_text = true
	_btn_isl_mode_personnel.add_theme_font_size_override("font_size", 12)
	_btn_isl_mode_personnel.pressed.connect(func() -> void: set_island_mode("personnel"))
	_island_mode_bar.add_child(_btn_isl_mode_personnel)

	var isl_stack := Control.new()
	isl_stack.name = "IslandContentStack"
	isl_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	isl_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	isl_outer_vb.add_child(isl_stack)

	# Sub-Mode 1: Đảo & Hậu Cần (5 Garrison Commands + 6 Stock Bars + ALL 9 KamAZ Routes)
	_island_logistics_container = Control.new()
	_island_logistics_container.name = "IslandLogisticsContainer"
	_island_logistics_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	isl_stack.add_child(_island_logistics_container)

	_isl_hb = HBoxContainer.new()
	_isl_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_isl_hb.add_theme_constant_override("separation", 12)
	_island_logistics_container.add_child(_isl_hb)

	_isl_single_sc = ScrollContainer.new()
	_isl_single_sc.name = "TabIslandSingleScroll"
	_isl_single_sc.scroll_deadzone = 18
	_isl_single_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_isl_single_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_isl_single_sc.visible = false
	_island_logistics_container.add_child(_isl_single_sc)

	_isl_single_vb = VBoxContainer.new()
	_isl_single_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_isl_single_vb.add_theme_constant_override("separation", 8)
	_isl_single_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	_isl_single_sc.add_child(_isl_single_vb)

	# Left Column: 5 Garrison Orders on Island
	_isl_left_sc = ScrollContainer.new()
	_isl_left_sc.scroll_deadzone = 18
	_isl_left_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_isl_left_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_isl_hb.add_child(_isl_left_sc)

	_isl_left_vb = VBoxContainer.new()
	_isl_left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_isl_left_vb.add_theme_constant_override("separation", 8)
	_isl_left_sc.add_child(_isl_left_vb)

	var h_gar := _wrap_icon_label(UIIcons.make_icon_label("hq", "5 LỆNH CHỈ HUY BỘ ĐỘI TRÊN ĐẢO (Hiệu ứng 3D tức thì)", 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 18))
	_isl_left_vb.add_child(h_gar)

	_lbl_garrison_status = Label.new()
	_lbl_garrison_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_garrison_status.add_theme_font_size_override("font_size", 12)
	_lbl_garrison_status.add_theme_color_override("font_color", Color(0.48, 0.96, 0.74))
	_isl_left_vb.add_child(_lbl_garrison_status)

	if IslandCommandManager != null:
		for o in IslandCommandManager.GARRISON_ORDERS:
			var oid: String = str(o["id"])
			var st := _style_btn_danger if oid == "combat_alert" else _style_btn
			var ico_tint := Color(1.0, 0.65, 0.56) if oid == "combat_alert" else Color(1.0, 0.88, 0.44)
			var b := _make_btn("%s\n%s" % [o["title"], o["desc"]], Vector2(0, 56), st, Color(0.95, 0.99, 1.0), str(o["icon"]), ico_tint)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.pressed.connect(func() -> void: IslandCommandManager.issue_garrison_order(oid))
			_isl_left_vb.add_child(b)

	var b_norm := _make_btn("Kết thúc lệnh · Trở về lịch sinh hoạt 24h", Vector2(0, 44), _style_card, Color(0.95, 0.99, 1.0), "shield", Color(0.54, 0.94, 0.84))
	b_norm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_norm.pressed.connect(func() -> void:
		if IslandCommandManager != null:
			IslandCommandManager.clear_garrison_order()
	)
	_isl_left_vb.add_child(b_norm)

	# Right Column: Logistics Warehouse Stock Bars + Unified 9 KamAZ Routes
	_isl_right_sc = ScrollContainer.new()
	_isl_right_sc.scroll_deadzone = 18
	_isl_right_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_isl_right_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_isl_hb.add_child(_isl_right_sc)

	_isl_right_vb = VBoxContainer.new()
	_isl_right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_isl_right_vb.add_theme_constant_override("separation", 8)
	_isl_right_sc.add_child(_isl_right_vb)

	_build_logistics_warehouse_card(_isl_right_vb)

	_apply_scroll_pass_filters(_isl_left_vb)
	_apply_scroll_pass_filters(_isl_right_vb)
	TouchScrollGuard.install(_isl_left_sc)
	TouchScrollGuard.refresh_children(_isl_left_sc)
	TouchScrollGuard.install(_isl_right_sc)
	TouchScrollGuard.refresh_children(_isl_right_sc)

	# Sub-Mode 2: Dầu Khí Biển Đông
	_build_oil_gas_subpage(isl_stack)

	# Sub-Mode 3: Dân Vận & Bão
	var sc := ScrollContainer.new()
	sc.name = "TabCivicLifeScroll"
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.visible = false
	isl_stack.add_child(sc)
	_civic_sc = sc

	_civic_list_vb = VBoxContainer.new()
	_civic_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_civic_list_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_civic_list_vb)
	TouchScrollGuard.install(sc)

	# Sub-Mode 4: Quân Lực (88)
	_personnel_panel = Control.new()
	_personnel_panel.name = "IslandPersonnelSubPanel"
	_personnel_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_personnel_panel.visible = false
	isl_stack.add_child(_personnel_panel)
	_build_personnel_subpanel(_personnel_panel)

	_sync_personnel_mode_button_count()
	_sync_island_mode_visuals()
	return _tab_island_root


func set_island_mode(mode: String) -> void:
	var norm := "logistics"
	if mode in ["oil_gas", "civic", "personnel"]:
		norm = mode
	if _island_mode == norm:
		if visible and _active_tab == TAB_ISLAND:
			match norm:
				"logistics":
					_refresh_island_logistics_tab()
				"oil_gas":
					_refresh_oil_gas_subpage()
				"civic":
					_refresh_civic_tab()
				"personnel":
					_refresh_personnel_tab()
		return
	_island_mode = norm
	_sync_island_mode_visuals()
	match _island_mode:
		"logistics":
			_isl_refresh_accum = 0.0
			_refresh_island_logistics_tab()
		"oil_gas":
			_oil_refresh_accum = 0.0
			_refresh_oil_gas_subpage()
		"civic":
			_refresh_civic_tab()
		"personnel":
			_refresh_personnel_tab()


func set_civic_mode(mode: String) -> void:
	set_island_mode("oil_gas" if mode == "oil_gas" else "civic")


func open_oil_gas_tab() -> void:
	_island_mode = "oil_gas"
	_sync_island_mode_visuals()
	open_tablet(TAB_ISLAND)


func _sync_island_mode_visuals() -> void:
	var is_log := (_island_mode == "logistics")
	var is_oil := (_island_mode == "oil_gas")
	var is_civ := (_island_mode == "civic")
	var is_per := (_island_mode == "personnel")
	if _island_logistics_container != null:
		_island_logistics_container.visible = is_log
	if _oil_gas_sc != null:
		_oil_gas_sc.visible = is_oil
	if _civic_sc != null:
		_civic_sc.visible = is_civ
	if _personnel_panel != null:
		_personnel_panel.visible = is_per
	if _btn_isl_mode_logistics != null:
		var st_l := _style_btn_compact_active if is_log else _style_btn_compact
		_btn_isl_mode_logistics.add_theme_stylebox_override("normal", st_l)
		_btn_isl_mode_logistics.add_theme_stylebox_override("hover", st_l)
		_btn_isl_mode_logistics.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_log else Color(0.86, 0.94, 1.0))
	if _btn_isl_mode_oil != null:
		var st_o := _style_btn_compact_gold if is_oil else _style_btn_compact
		_btn_isl_mode_oil.add_theme_stylebox_override("normal", st_o)
		_btn_isl_mode_oil.add_theme_stylebox_override("hover", st_o)
		_btn_isl_mode_oil.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_oil else Color(0.86, 0.94, 1.0))
	if _btn_isl_mode_civic != null:
		var st_c := _style_btn_compact_emerald if is_civ else _style_btn_compact
		_btn_isl_mode_civic.add_theme_stylebox_override("normal", st_c)
		_btn_isl_mode_civic.add_theme_stylebox_override("hover", st_c)
		_btn_isl_mode_civic.add_theme_color_override("font_color", Color(0.92, 1.0, 0.94) if is_civ else Color(0.86, 0.94, 1.0))
	if _btn_isl_mode_personnel != null:
		var st_p := _style_btn_compact_gold if is_per else _style_btn_compact
		_btn_isl_mode_personnel.add_theme_stylebox_override("normal", st_p)
		_btn_isl_mode_personnel.add_theme_stylebox_override("hover", st_p)
		_btn_isl_mode_personnel.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_per else Color(0.86, 0.94, 1.0))


func _set_island_tab_single_column(single_col: bool) -> void:
	if _isl_left_vb == null or _isl_right_vb == null or _isl_single_vb == null:
		return
	if _isl_is_single_col == single_col:
		return
	_isl_is_single_col = single_col
	if single_col:
		_detach_scroll_guard(_isl_left_sc)
		_detach_scroll_guard(_isl_right_sc)
		if _isl_left_vb.get_parent() != _isl_single_vb:
			_isl_left_vb.reparent(_isl_single_vb, false)
		if _isl_right_vb.get_parent() != _isl_single_vb:
			_isl_right_vb.reparent(_isl_single_vb, false)
		_isl_single_sc.visible = true
		_isl_hb.visible = false
		TouchScrollGuard.install(_isl_single_sc)
		TouchScrollGuard.refresh_children(_isl_single_sc)
	else:
		_detach_scroll_guard(_isl_single_sc)
		if _isl_left_vb.get_parent() != _isl_left_sc:
			_isl_left_vb.reparent(_isl_left_sc, false)
		if _isl_right_vb.get_parent() != _isl_right_sc:
			_isl_right_vb.reparent(_isl_right_sc, false)
		_isl_single_sc.visible = false
		_isl_hb.visible = true
		TouchScrollGuard.install(_isl_left_sc)
		TouchScrollGuard.refresh_children(_isl_left_sc)
		TouchScrollGuard.install(_isl_right_sc)
		TouchScrollGuard.refresh_children(_isl_right_sc)


func _build_oil_gas_subpage(parent: Control) -> void:
	var sc := ScrollContainer.new()
	sc.name = "TabOilGasScroll"
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.visible = false
	parent.add_child(sc)
	_oil_gas_sc = sc

	_oil_gas_vb = VBoxContainer.new()
	_oil_gas_vb.name = "TabOilGasVBox"
	_oil_gas_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_oil_gas_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_oil_gas_vb)

	# 1. KPI Summary Card (BOPD, FSO %, Quỹ Năng Lượng, PSV, EC-225, Trạng thái 6 giếng)
	var kpi_card := PanelContainer.new()
	kpi_card.name = "CardOilGasKPI"
	kpi_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_card.add_theme_stylebox_override("panel", _style_card)
	_oil_gas_vb.add_child(kpi_card)

	var kpi_vb := VBoxContainer.new()
	kpi_vb.add_theme_constant_override("separation", 6)
	kpi_card.add_child(kpi_vb)

	var hdr := _wrap_icon_label(UIIcons.make_icon_label("fuel", "KHAI THÁC DẦU KHÍ BIỂN ĐÔNG · GIÀN ĐẠI HÙNG-TS & FSO TRƯỜNG SA-01", 13, Color(1.0, 0.84, 0.34), Color(1.0, 0.64, 0.24), 17))
	kpi_vb.add_child(hdr)

	_lbl_oil_rig_status = Label.new()
	_lbl_oil_rig_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_oil_rig_status.add_theme_font_size_override("font_size", 12)
	_lbl_oil_rig_status.add_theme_color_override("font_color", Color(0.52, 0.98, 0.74))
	_lbl_oil_rig_status.text = "Trạng thái giàn: AN TOÀN · Đuốc khí: BẬT · Cấp nhiên liệu đảo: +14/ngày"
	kpi_vb.add_child(_lbl_oil_rig_status)

	_oil_kpi_grid = GridContainer.new()
	_oil_kpi_grid.columns = 3
	_oil_kpi_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_oil_kpi_grid.add_theme_constant_override("h_separation", 6)
	_oil_kpi_grid.add_theme_constant_override("v_separation", 6)
	kpi_vb.add_child(_oil_kpi_grid)

	_lbl_oil_kpi_bopd = _make_bda_cell(_oil_kpi_grid, "Sản lượng (BOPD)", "7,425 BOPD", Color(0.42, 0.95, 1.0))
	_lbl_oil_kpi_fso = _make_bda_cell(_oil_kpi_grid, "Khoang FSO", "38.0% (0 chuyến)", Color(1.0, 0.84, 0.34))
	_lbl_oil_kpi_fund = _make_bda_cell(_oil_kpi_grid, "Quỹ Năng Lượng", "12.5 tỷ VND", Color(0.46, 0.98, 0.72))
	_lbl_oil_kpi_psv = _make_bda_cell(_oil_kpi_grid, "Tàu PSV-09", "Neo Bến Dầu Khí", Color(1.0, 0.72, 0.32))
	_lbl_oil_kpi_heli = _make_bda_cell(_oil_kpi_grid, "VN-8618 Thay Ca", "0 lượt luân chuyển", Color(0.56, 0.94, 1.0))
	_lbl_oil_kpi_wells = _make_bda_cell(_oil_kpi_grid, "Trạng thái 6 giếng", "6/6 Hoạt động", Color(0.46, 0.98, 0.72))

	# 2. Quick Operations & Tactical Actions Card (VN-8618 -> Tab 2 Không Quân; 3 KamAZ fuel routes -> Tab 3 Đảo & Hậu Cần)
	var ops_card := PanelContainer.new()
	ops_card.name = "CardOilGasOps"
	ops_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ops_card.add_theme_stylebox_override("panel", _style_card)
	_oil_gas_vb.add_child(ops_card)

	var ops_vb := VBoxContainer.new()
	ops_vb.add_theme_constant_override("separation", 6)
	ops_card.add_child(ops_vb)

	var ops_hdr := _wrap_icon_label(UIIcons.make_icon_label("chart", "ĐIỀU HÀNH NHANH · SCADA, XUẤT DẦU FSO, TÀU PSV-09 & GPS", 13, Color(0.54, 0.94, 1.0), Color(0.46, 0.92, 1.0), 16))
	ops_vb.add_child(ops_hdr)

	var ops_flow := HFlowContainer.new()
	ops_flow.add_theme_constant_override("h_separation", 6)
	ops_flow.add_theme_constant_override("v_separation", 6)
	ops_vb.add_child(ops_flow)

	var b_scada := _make_btn("Mở Bảng SCADA", Vector2(158, 42), _style_btn_gold, Color(1.0, 0.96, 0.74), "chart", Color(1.0, 0.84, 0.34))
	b_scada.name = "BtnTabOpenSCADA"
	b_scada.pressed.connect(func() -> void:
		close_tablet()
		oil_scada_requested.emit()
	)
	ops_flow.add_child(b_scada)

	_btn_oil_fso_export = _make_btn("Xuất Dầu FSO", Vector2(142, 42), _style_btn_active, Color(0.95, 0.99, 1.0), "ship", Color(1.0, 0.84, 0.36))
	_btn_oil_fso_export.name = "BtnTabFSOExport"
	_btn_oil_fso_export.pressed.connect(func() -> void:
		var oil_mgr := get_node_or_null("/root/OilGasManager")
		if oil_mgr != null and oil_mgr.has_method("start_fso_export"):
			var ok := bool(oil_mgr.call("start_fso_export"))
			if _lbl_oil_feedback != null:
				_lbl_oil_feedback.visible = true
				if ok:
					_lbl_oil_feedback.text = "[FSO] Đã xuất bán dầu thô FSO Trường Sa-01 (+5 Uy tín, +5 Quân Dân, +12 Nhiên liệu kho đảo)!"
					_lbl_oil_feedback.add_theme_color_override("font_color", Color(0.46, 1.0, 0.72))
				else:
					_lbl_oil_feedback.text = "[FSO] Khoang FSO cần đạt tối thiểu 25% trữ lượng trước khi xuất dầu thô."
					_lbl_oil_feedback.add_theme_color_override("font_color", Color(1.0, 0.82, 0.34))
			_refresh_oil_gas_subpage()
	)
	ops_flow.add_child(_btn_oil_fso_export)

	var b_psv := _make_btn("Điều PSV-09", Vector2(128, 42), _style_btn, Color(0.95, 0.99, 1.0), "boat", Color(1.0, 0.68, 0.28))
	b_psv.name = "BtnTabDispatchPSV"
	b_psv.pressed.connect(func() -> void:
		var oil_mgr := get_node_or_null("/root/OilGasManager")
		if oil_mgr != null and oil_mgr.has_method("request_psv_dispatch"):
			oil_mgr.call("request_psv_dispatch")
		if _lbl_oil_feedback != null:
			_lbl_oil_feedback.visible = true
			_lbl_oil_feedback.text = "[PSV-09] Đã lệnh tàu PSV Trường Sa-09 xuất bến vận chuyển vật tư ra Giàn ĐẠI HÙNG-TS."
			_lbl_oil_feedback.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38))
		_refresh_oil_gas_subpage()
	)
	ops_flow.add_child(b_psv)

	var b_gps_rig := _make_btn("Ghim GPS Giàn Khoan", Vector2(174, 42), _style_btn_gold, Color(1.0, 0.94, 0.58), "gps", Color(1.0, 0.86, 0.36))
	b_gps_rig.name = "BtnTabGPSOilRig"
	b_gps_rig.pressed.connect(func() -> void:
		GameState.set_gps_pin("Giàn Khoan ĐẠI HÙNG-TS", Vector3(220.0, 24.50, 2620.0), "fuel")
		close_tablet()
	)
	ops_flow.add_child(b_gps_rig)

	var b_gps_hq := _make_btn("Ghim GPS Trụ Sở Dầu Khí", Vector2(194, 42), _style_btn, Color(0.95, 0.99, 1.0), "gps", Color(1.0, 0.72, 0.30))
	b_gps_hq.name = "BtnTabGPSOilHQ"
	b_gps_hq.pressed.connect(func() -> void:
		GameState.set_gps_pin("Trụ Sở Điều Hành Dầu Khí Biển Đông", Vector3(120.0, 2.40, -215.0), "fuel")
		close_tablet()
	)
	ops_flow.add_child(b_gps_hq)

	_lbl_oil_feedback = Label.new()
	_lbl_oil_feedback.name = "LblOilGasFeedback"
	_lbl_oil_feedback.visible = false
	_lbl_oil_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_oil_feedback.add_theme_font_size_override("font_size", 12)
	_lbl_oil_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	ops_vb.add_child(_lbl_oil_feedback)

	# 3. Live 6-Well Telemetry Overview Card (WELL-01..06)
	var wells_card := PanelContainer.new()
	wells_card.name = "CardOilGasWellsOverview"
	wells_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wells_card.add_theme_stylebox_override("panel", _style_card)
	_oil_gas_vb.add_child(wells_card)

	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 6)
	wells_card.add_child(wvb)

	var whdr := _wrap_icon_label(UIIcons.make_icon_label("radar", "GIÁM SÁT TỨC THÌ 6 GIẾNG KHOAN (Mở Bảng SCADA để chỉnh van choke & ESD)", 12, Color(0.76, 0.92, 1.0), Color(0.46, 0.92, 1.0), 15))
	wvb.add_child(whdr)

	_oil_wells_grid = GridContainer.new()
	_oil_wells_grid.columns = 3
	_oil_wells_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_oil_wells_grid.add_theme_constant_override("h_separation", 6)
	_oil_wells_grid.add_theme_constant_override("v_separation", 6)
	wvb.add_child(_oil_wells_grid)

	_oil_well_cell_lbls.clear()
	for wi: int in range(6):
		var wl := _make_bda_cell(_oil_wells_grid, "WELL-%02d" % (wi + 1), "75% · 1,200 b/d · 2,300 PSI", Color(0.46, 0.98, 0.72))
		wl.add_theme_font_size_override("font_size", 12)
		_oil_well_cell_lbls.append(wl)

	_apply_scroll_pass_filters(_oil_gas_vb)
	TouchScrollGuard.install(sc)
	TouchScrollGuard.refresh_children(sc)


func _fmt_oil_int_comma(v: int) -> String:
	var neg := v < 0
	var s := str(absi(v))
	var n := s.length()
	if n <= 3:
		return ("-" + s) if neg else s
	var out := ""
	var rem := n % 3
	if rem > 0:
		out = s.substr(0, rem)
	var idx := rem
	while idx < n:
		if not out.is_empty():
			out += ","
		out += s.substr(idx, 3)
		idx += 3
	return ("-" + out) if neg else out


func _refresh_oil_gas_subpage() -> void:
	var oil_mgr := get_node_or_null("/root/OilGasManager")
	if oil_mgr == null or not oil_mgr.has_method("get_snapshot"):
		return
	var snap_v: Variant = oil_mgr.call("get_snapshot")
	if not (snap_v is Dictionary):
		return
	var snap := snap_v as Dictionary

	var total_bopd := float(snap.get("daily_bopd_total", 0.0))
	var fso_pct := float(snap.get("fso_cargo_pct", 0.0))
	var fso_off := bool(snap.get("fso_offloading", false))
	var exports_n := int(snap.get("exports_completed", 0))
	var fund_bn := float(snap.get("energy_fund_bn_vnd", 0.0))
	var online_cnt := int(snap.get("online_wells", 0))
	var overp_cnt := int(snap.get("overpressure_wells", 0))
	var esd_on := bool(snap.get("esd_active", false))
	var evac_on := bool(snap.get("rig_evacuated", false))
	var bo_on := bool(snap.get("blowout_alert_active", false))
	var bo_id := str(snap.get("blowout_well_id", ""))
	var flare_on := bool(snap.get("flare_lit", false)) and not (esd_on or evac_on)
	var fuel_feed := int(snap.get("daily_fuel_feed", 0))
	var shifts_n := int(snap.get("shift_rotations_completed", 0))

	var psv_txt := str(snap.get("psv_status", "Neo Bến Dầu Khí"))
	var tree := get_tree()
	if tree != null:
		var psv := tree.get_first_node_in_group("psv_supply_vessel")
		if psv != null and is_instance_valid(psv) and psv.has_method("get_status_label"):
			psv_txt = str(psv.call("get_status_label"))

	if _lbl_oil_rig_status != null:
		var st_str := "AN TOÀN"
		var st_col := Color(0.52, 0.98, 0.74)
		if evac_on:
			st_str = "SƠ TÁN BÃO (ESD KHÓA)"
			st_col = Color(1.0, 0.44, 0.34)
		elif esd_on:
			st_str = "ESD ĐÓNG GIẾNG"
			st_col = Color(1.0, 0.44, 0.34)
		elif bo_on:
			st_str = "BÁO ĐỘNG QUÁ ÁP (%s)" % bo_id
			st_col = Color(1.0, 0.38, 0.28)
		elif overp_cnt > 0:
			st_str = "CẢNH BÁO ÁP CAO (%d giếng)" % overp_cnt
			st_col = Color(1.0, 0.82, 0.30)
		_lbl_oil_rig_status.text = "Trạng thái giàn: %s · Đuốc khí: %s · Cấp nhiên liệu đảo: +%d/ngày" % [
			st_str,
			"BẬT" if flare_on else "TẮT",
			fuel_feed,
		]
		_lbl_oil_rig_status.add_theme_color_override("font_color", st_col)

	if _lbl_oil_kpi_bopd != null:
		_lbl_oil_kpi_bopd.text = "%s BOPD" % _fmt_oil_int_comma(roundi(total_bopd))
	if _lbl_oil_kpi_fso != null:
		_lbl_oil_kpi_fso.text = ("Đang xuất dầu..." if fso_off else "%.1f%% (%d chuyến)" % [fso_pct, exports_n])
	if _lbl_oil_kpi_fund != null:
		_lbl_oil_kpi_fund.text = "%.1f tỷ VND" % fund_bn
	if _lbl_oil_kpi_psv != null:
		_lbl_oil_kpi_psv.text = psv_txt
	if _lbl_oil_kpi_heli != null:
		var heli_phase := ""
		if IslandCommandManager != null:
			var fsnap := IslandCommandManager.get_fleet_snapshot()
			if bool(fsnap.get("dk1_heli_airborne", false)):
				heli_phase = "Đang bay · "
		_lbl_oil_kpi_heli.text = "%s%d ca thay" % [heli_phase, shifts_n]
	if _lbl_oil_kpi_wells != null:
		if esd_on or evac_on:
			_lbl_oil_kpi_wells.text = "0/6 (ESD Đóng)"
			_lbl_oil_kpi_wells.add_theme_color_override("font_color", Color(1.0, 0.44, 0.36))
		elif overp_cnt > 0 or bo_on:
			_lbl_oil_kpi_wells.text = "%d/6 Mở · %d Quá áp" % [online_cnt, maxi(overp_cnt, 1 if bo_on else 0)]
			_lbl_oil_kpi_wells.add_theme_color_override("font_color", Color(1.0, 0.42, 0.30))
		else:
			_lbl_oil_kpi_wells.text = "%d/6 Hoạt động" % online_cnt
			_lbl_oil_kpi_wells.add_theme_color_override("font_color", Color(0.46, 0.98, 0.72))

	if _btn_oil_fso_export != null:
		var can_exp := (fso_pct >= 25.0 and not fso_off)
		_btn_oil_fso_export.text = "Đang Xuất FSO..." if fso_off else "Xuất Dầu FSO (%.0f%%)" % fso_pct
		var est := _style_btn_gold if can_exp else _style_btn
		_btn_oil_fso_export.add_theme_stylebox_override("normal", est)
		_btn_oil_fso_export.add_theme_stylebox_override("hover", est)

	var wells_v: Variant = snap.get("wells", [])
	var wells_arr: Array = wells_v as Array if wells_v is Array else []
	for i: int in range(mini(_oil_well_cell_lbls.size(), wells_arr.size())):
		if not (wells_arr[i] is Dictionary):
			continue
		var w := wells_arr[i] as Dictionary
		var ch := int(w.get("choke_pct", 0))
		var psi := float(w.get("pressure_psi", 1800.0))
		var bopd := float(w.get("output_bopd", 0.0))
		var wst := str(w.get("status", "ONLINE"))
		var wcol := Color(0.46, 0.98, 0.72)
		if wst == "OVERPRESSURE" or psi >= 3000.0:
			wcol = Color(1.0, 0.38, 0.30)
		elif wst == "SHUT_IN" or ch <= 0 or esd_on or evac_on:
			wcol = Color(0.64, 0.74, 0.82)
		elif psi >= 2750.0:
			wcol = Color(1.0, 0.82, 0.30)
		_oil_well_cell_lbls[i].text = "%d%% · %s b/d · %s PSI" % [ch, _fmt_oil_int_comma(roundi(bopd)), _fmt_oil_int_comma(roundi(psi))]
		_oil_well_cell_lbls[i].add_theme_color_override("font_color", wcol)


func _refresh_civic_tab() -> void:
	if _civic_list_vb == null:
		return
	if not visible or _active_tab != TAB_ISLAND or _island_mode != "civic":
		_civic_tab_dirty = true
		return
	_civic_tab_dirty = false
	for c in _civic_list_vb.get_children():
		_civic_list_vb.remove_child(c)
		c.queue_free()

	var ppos := _player_ref.global_position if (_player_ref != null and is_instance_valid(_player_ref)) else Vector3.ZERO

	# ==========================================================================
	# SECTION 1: 4-STAGE TROPICAL STORM RESPONSE EVENT
	# ==========================================================================
	if IslandLifeEvents != null:
		var storm_card := PanelContainer.new()
		storm_card.add_theme_stylebox_override("panel", _style_btn_danger if IslandLifeEvents.storm_stage in [1, 2, 3] else _style_card)
		_civic_list_vb.add_child(storm_card)
		var sv := VBoxContainer.new()
		sv.add_theme_constant_override("separation", 6)
		storm_card.add_child(sv)

		var st_idx := clampi(IslandLifeEvents.storm_stage, 0, IslandLifeEvents.STORM_STAGE_NAMES.size() - 1)
		var s_hdr := _wrap_icon_label(UIIcons.make_icon_label("storm", "SỰ KIỆN ỨNG PHÓ BÃO NHIỆT ĐỚI (4 GIAI ĐOẠN) · %s (Đã vượt bão: %d lần)" % [
			IslandLifeEvents.STORM_STAGE_NAMES[st_idx],
			IslandLifeEvents.storm_completed_count,
		], 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.72, 0.34), 18))
		sv.add_child(s_hdr)

		var s_row := HFlowContainer.new()
		s_row.add_theme_constant_override("h_separation", 8)
		s_row.add_theme_constant_override("v_separation", 6)
		sv.add_child(s_row)

		if IslandLifeEvents.storm_stage == 0 or IslandLifeEvents.storm_stage == 4:
			var b_storm := _make_btn("Diễn Tập Bão Nhiệt Đới (4 Giai Đoạn)", Vector2(280, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "storm", Color(1.0, 0.86, 0.40))
			b_storm.pressed.connect(func() -> void: IslandLifeEvents.start_tropical_storm_event())
			s_row.add_child(b_storm)
		else:
			var b_boats := _make_btn(
				("Đã gọi 4 tàu cá vào Âu Tàu" if IslandLifeEvents.storm_prep_boats else "1. Gọi 4 tàu cá vào Âu Tàu"),
				Vector2(220, 44),
				_style_btn_active if IslandLifeEvents.storm_prep_boats else _style_btn_gold,
				Color(0.95, 0.99, 1.0),
				"check" if IslandLifeEvents.storm_prep_boats else "boat",
				Color(0.45, 0.98, 0.68) if IslandLifeEvents.storm_prep_boats else Color(1.0, 0.90, 0.45)
			)
			b_boats.pressed.connect(func() -> void: IslandLifeEvents.issue_storm_prep_action("shelter_boats"))
			s_row.add_child(b_boats)

			var b_roofs := _make_btn(
				("HQĐB 147 đã chằng mái nhà" if IslandLifeEvents.storm_prep_roofs else "2. Điều HQĐB 147 chằng mái nhà"),
				Vector2(240, 44),
				_style_btn_active if IslandLifeEvents.storm_prep_roofs else _style_btn_gold,
				Color(0.95, 0.99, 1.0),
				"check" if IslandLifeEvents.storm_prep_roofs else "soldier",
				Color(0.45, 0.98, 0.68) if IslandLifeEvents.storm_prep_roofs else Color(1.0, 0.90, 0.45)
			)
			b_roofs.pressed.connect(func() -> void: IslandLifeEvents.issue_storm_prep_action("brace_roofs"))
			s_row.add_child(b_roofs)

			var b_resc := _make_btn(
				("CSB 8002 & SAR đã trực cứu hộ" if IslandLifeEvents.storm_prep_rescue else "3. Cử Tàu CSB 8002 & SAR trực cứu hộ"),
				Vector2(265, 44),
				_style_btn_active if IslandLifeEvents.storm_prep_rescue else _style_btn_gold,
				Color(0.95, 0.99, 1.0),
				"check" if IslandLifeEvents.storm_prep_rescue else "csb",
				Color(0.45, 0.98, 0.68) if IslandLifeEvents.storm_prep_rescue else Color(1.0, 0.90, 0.45)
			)
			b_resc.pressed.connect(func() -> void: IslandLifeEvents.issue_storm_prep_action("rescue_standby"))
			s_row.add_child(b_resc)

			var rig_evac_done: bool = bool(IslandLifeEvents.get("storm_prep_rig_evac"))
			var b_rig_evac := _make_btn(
				("Đã sơ tán & khóa ESD Giàn ĐẠI HÙNG-TS" if rig_evac_done else "4. Sơ tán & Khóa ESD Giàn ĐẠI HÙNG-TS"),
				Vector2(275, 44),
				_style_btn_active if rig_evac_done else _style_btn_gold,
				Color(0.95, 0.99, 1.0),
				"check" if rig_evac_done else "fuel",
				Color(0.45, 0.98, 0.68) if rig_evac_done else Color(1.0, 0.90, 0.45)
			)
			b_rig_evac.pressed.connect(func() -> void: IslandLifeEvents.issue_storm_prep_action("evacuate_oil_rig"))
			s_row.add_child(b_rig_evac)

		# ======================================================================
		# SECTION 2: HQ-571 MAINLAND GIFTS & LETTERS CHAIN (4 PARCELS)
		# ======================================================================
		var g_card := PanelContainer.new()
		g_card.add_theme_stylebox_override("panel", _style_card)
		_civic_list_vb.add_child(g_card)
		var gv := VBoxContainer.new()
		gv.add_theme_constant_override("separation", 6)
		g_card.add_child(gv)

		var g_top := HBoxContainer.new()
		g_top.add_theme_constant_override("separation", 8)
		gv.add_child(g_top)

		var g_hdr := _wrap_icon_label(UIIcons.make_icon_label("gift", "CHUỖI PHÁT 4 KIỆN QUÀ & THƯ ĐẤT LIỀN HQ-571 (%d / 4 đã trao tận tay)" % IslandLifeEvents.get_delivered_gift_count(), 14, Color(0.54, 0.94, 1.0), Color(0.54, 0.94, 1.0), 17))
		g_top.add_child(g_hdr)

		var b_recv := _make_btn("Nhận 4 Kiện Quà HQ-571", Vector2(210, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "gift", Color(1.0, 0.88, 0.42))
		b_recv.pressed.connect(func() -> void: IslandLifeEvents.start_hq561_gift_chain())
		g_top.add_child(b_recv)

		var g_grid := GridContainer.new()
		g_grid.columns = 2
		g_grid.add_theme_constant_override("h_separation", 8)
		g_grid.add_theme_constant_override("v_separation", 6)
		gv.add_child(g_grid)

		for pk in ["school", "town_families", "fishermen_lock", "dk1_platform"]:
			var pd: Dictionary = IslandLifeEvents.gift_parcels[pk]
			var done_g := bool(pd["delivered"])
			var gpos: Vector3 = pd["pos"]
			var g_row := HBoxContainer.new()
			g_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g_grid.add_child(g_row)

			var gcol := Color(0.54, 0.98, 0.68) if done_g else Color(0.95, 0.97, 1.0)
			var gl := _wrap_icon_label(UIIcons.make_icon_label("check" if done_g else "gift", "%s (%s)" % [str(pd["title"]), _format_metric_dist(ppos.distance_to(gpos))], 12, gcol, gcol, 15))
			g_row.add_child(gl)

			if not done_g:
				var gp_title := str(pd["title"])
				var b_gpin := _make_btn("GPS", Vector2(78, 42), _style_btn, Color(0.95, 0.99, 1.0), "gps", Color(1.0, 0.86, 0.36))
				b_gpin.pressed.connect(func() -> void:
					GameState.set_gps_pin(gp_title, gpos, "gift")
					close_tablet()
				)
				g_row.add_child(b_gpin)

		# ======================================================================
		# SECTION 3: SỔ DÂN VẬN (10 ORGANIC CIVIC & CIVIL-MILITARY AVIATION SITUATIONS)
		# ======================================================================
		var total_civic := IslandLifeEvents.get_total_civic_count() if IslandLifeEvents.has_method("get_total_civic_count") else IslandLifeEvents.civic_situations.size()
		var c8_hdr := _wrap_icon_label(UIIcons.make_icon_label("book", "SỔ DÂN VẬN TRƯỜNG SA (%d / %d tình huống đời thường & hàng không)" % [IslandLifeEvents.get_completed_civic_count(), total_civic], 14, Color(1.0, 0.90, 0.42), Color(1.0, 0.90, 0.42), 17))
		_civic_list_vb.add_child(c8_hdr)

		for sit in IslandLifeEvents.civic_situations:
			var sid := str(sit["id"])
			var s_done := bool(sit["done"])
			var spos: Vector3 = sit["pos"]
			var sdist_txt := _format_metric_dist(ppos.distance_to(spos))

			var scard := PanelContainer.new()
			scard.add_theme_stylebox_override("panel", _style_btn_active if s_done else _style_card)
			_civic_list_vb.add_child(scard)

			var srow := HBoxContainer.new()
			srow.add_theme_constant_override("separation", 8)
			scard.add_child(srow)

			var sinfo := VBoxContainer.new()
			sinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			srow.add_child(sinfo)

			var scol := Color(0.54, 0.98, 0.68) if s_done else Color(1.0, 0.94, 0.56)
			var reward_txt := "+4 Uy tín · +5 QĐ"
			if sid == "airlift_mainland_cargo":
				reward_txt = "+5 Uy tín · +6 QĐ"
			elif sid == "air_medevac_emergency":
				reward_txt = "+8 Uy tín · +10 QĐ"
			var urgent_tag := "KHẨN · " if (sid == "air_medevac_emergency" and IslandLifeEvents.has_method("has_active_medevac") and IslandLifeEvents.has_active_medevac()) else ""
			var sl1 := _wrap_icon_label(UIIcons.make_icon_label(
				"check" if s_done else str(sit["icon"]),
				"%s %s" % [sit["title"], "· ĐÃ XONG" if s_done else ("· %sCách %s (%s)" % [urgent_tag, sdist_txt, reward_txt])],
				13, scol, scol, 16
			))
			sinfo.add_child(sl1)

			var sl2 := Label.new()
			sl2.text = str(sit["desc"])
			sl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sl2.add_theme_font_size_override("font_size", 13)
			sinfo.add_child(sl2)

			if not s_done:
				if sid == "boat_rescue_choice":
					var b_self := _make_btn("Đích Thân Cứu", Vector2(130, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "boat", Color(1.0, 0.88, 0.40))
					b_self.pressed.connect(func() -> void:
						GameState.set_gps_pin("Tàu cá hỏng máy QNg-918", spos, "sos")
						close_tablet()
					)
					srow.add_child(b_self)
					var b_fleet := _make_btn("Cử CSB 8002 + SAR", Vector2(154, 44), _style_btn_active, Color(0.95, 0.99, 1.0), "csb", Color(0.55, 0.94, 1.0))
					b_fleet.pressed.connect(func() -> void: IslandLifeEvents.resolve_offshore_boat_rescue(true))
					srow.add_child(b_fleet)
				else:
					var stitle := str(sit["title"])
					var sicon := str(sit["icon"])
					var b_spin := _make_btn("Ghim GPS", Vector2(110, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
					b_spin.pressed.connect(func() -> void:
						GameState.set_gps_pin(stitle, spos, sicon)
						close_tablet()
					)
					srow.add_child(b_spin)

	_apply_scroll_pass_filters(_civic_list_vb)
	if _civic_sc != null:
		TouchScrollGuard.refresh_children(_civic_sc)


# ==============================================================================
# TAB 4 — HỒ SƠ, KHO VẬT TƯ, 7 KỲ QUAN, ALBUM ẢNH & SAVE/LOAD
# ==============================================================================
func _build_tab_profile(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	_profile_sc = sc

	_profile_vb = VBoxContainer.new()
	_profile_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_vb.add_theme_constant_override("separation", 10)
	sc.add_child(_profile_vb)
	TouchScrollGuard.install(sc)
	return sc


func _get_living_island_ai() -> Node:
	if _living_ai_ref != null and is_instance_valid(_living_ai_ref):
		return _living_ai_ref
	if IslandCommandManager != null:
		var lai_v: Variant = IslandCommandManager.get("_living_ai")
		if lai_v is Node and is_instance_valid(lai_v as Node):
			_living_ai_ref = lai_v as Node
			return _living_ai_ref
	var tree := get_tree()
	if tree != null:
		var cur_scene := tree.current_scene
		if cur_scene != null:
			var n := cur_scene.get_node_or_null("LivingIslandAI")
			if n != null and is_instance_valid(n):
				_living_ai_ref = n
				return _living_ai_ref
		var grp_n := tree.get_first_node_in_group("living_island_ai")
		if grp_n != null and is_instance_valid(grp_n):
			_living_ai_ref = grp_n
			return _living_ai_ref
	return null


func _get_commander_family_records() -> Array[Dictionary]:
	var lai := _get_living_island_ai()
	if lai != null and lai.has_method("get_commander_family_live_status"):
		var raw_v: Variant = lai.call("get_commander_family_live_status")
		if raw_v is Array:
			var out: Array[Dictionary] = []
			for item in (raw_v as Array):
				if item is Dictionary:
					out.append(item as Dictionary)
			if not out.is_empty():
				return out
	return [
		{
			"id": "fam_wife",
			"name": GameState.COMMANDER_WIFE if GameState != null else "Phương Anh",
			"relation": "Vợ Thủ Trưởng",
			"activity": "Chăm lo tổ ấm & giao lưu quân dân",
			"location_name": "Nhà Gia Đình Thủ Trưởng Quốc Thông",
			"world_pos": Vector3(110.2, 2.62, -125.0),
			"is_indoors": true,
			"room_id": "commander_home",
		},
		{
			"id": "fam_son",
			"name": GameState.COMMANDER_SON if GameState != null else "Quốc Minh",
			"relation": "Con trai · Lớp 7 THCS",
			"activity": "Học tập & rèn luyện thể thao",
			"location_name": "Trường Tiểu - Trung Học Trường Sa",
			"world_pos": Vector3(-142.0, 2.65, -224.5),
			"is_indoors": true,
			"room_id": "school",
		},
		{
			"id": "fam_daughter",
			"name": GameState.COMMANDER_DAUGHTER if GameState != null else "Minh Anh",
			"relation": "Con gái · Lớp 3 Tiểu học",
			"activity": "Học tập & vui chơi trên đảo",
			"location_name": "Trường Tiểu - Trung Học Trường Sa",
			"world_pos": Vector3(-142.0, 2.65, -224.5),
			"is_indoors": true,
			"room_id": "school",
		},
	]


func _refresh_profile_tab() -> void:
	if _profile_vb == null:
		return
	_pending_thumb_loads.clear()
	_pa_outfit_chip_btns.clear()
	_lbl_pa_outfit_status = null
	for c in _profile_vb.get_children():
		_profile_vb.remove_child(c)
		c.queue_free()

	# Prune stale cached photo thumbnails if album shrank/changed
	var active_paths: Dictionary = {}
	for pe_chk in GameState.photo_album:
		var cp := str(pe_chk.get("path", ""))
		if not cp.is_empty():
			active_paths[cp] = true
	for cached_p in _photo_thumb_cache.keys():
		if not active_paths.has(cached_p):
			_photo_thumb_cache.erase(cached_p)

	var cmd_name := GameState.get_commander_display_name() if GameState.has_method("get_commander_display_name") else "Quốc Thông"
	var cmd_rank_lbl: String = GameState.COMMANDER_RANK_LABEL if GameState != null else "Đại tá"
	var cmd_rank_detail: String = GameState.COMMANDER_RANK_DETAIL if GameState != null else "2 vạch · 4 sao"
	var cal_full_str: String = GameState.get_full_calendar_string() if (GameState != null and GameState.has_method("get_full_calendar_string")) else ("Ngày %d" % GameState.day_count)
	var is_wknd_prof: bool = bool(GameState.call("is_weekend")) if (GameState != null and GameState.has_method("is_weekend")) else false
	var wknd_prof_tag: String = " (Cuối tuần - Lịch sinh hoạt mở)" if is_wknd_prof else ""
	var ppos := _player_ref.global_position if (_player_ref != null and is_instance_valid(_player_ref)) else Vector3(110.2, 2.62, -125.0)

	# 1. Commander Quốc Thông Profile Stats & Save/Load Bar
	var top_card := PanelContainer.new()
	top_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(top_card)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 8)
	top_card.add_child(tv)

	var l_title := _wrap_icon_label(UIIcons.make_icon_label("rank_star", "HỒ SƠ THỦ TRƯỞNG · ĐẠI TÁ %s" % cmd_name.to_upper(), 15, Color(1.0, 0.90, 0.40), Color(1.0, 0.86, 0.34), 20))
	tv.add_child(l_title)

	var rank_badge_card := PanelContainer.new()
	rank_badge_card.add_theme_stylebox_override("panel", _style_approval_routine_card)
	tv.add_child(rank_badge_card)
	rank_badge_card.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"hq",
		"Cấp bậc: %s (%s) · Chỉ Huy Trưởng Đảo Trường Sa Lớn" % [cmd_rank_lbl, cmd_rank_detail],
		12,
		Color(1.0, 0.94, 0.62),
		Color(1.0, 0.88, 0.36),
		16
	)))

	var l_stat := _wrap_icon_label(UIIcons.make_icon_label("clock", "%s · %s%s  |  Thể lực: %d%%  |  Uy tín: %d  |  Quân Dân: %d\nQuân phục: %s" % [
		cal_full_str,
		GameState.get_time_string(),
		wknd_prof_tag,
		int(round(GameState.stamina)), int(round(GameState.prestige)), int(round(GameState.morale)),
		GameState.get_outfit_name(),
	], 13, Color(0.95, 0.98, 1.0), Color(0.46, 0.94, 1.0), 17))
	tv.add_child(l_stat)

	var l_bio := Label.new()
	l_bio.text = "Đại tá %s · Chỉ Huy Trưởng Đảo Trường Sa Lớn · Sinh sống cùng gia đình (vợ Phương Anh, con trai Quốc Minh Lớp 7 THCS, con gái Minh Anh Lớp 3 Tiểu học) tại Nhà Gia Đình Thủ Trưởng (120, -124)." % cmd_name
	l_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_bio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_bio.add_theme_font_size_override("font_size", 12)
	l_bio.add_theme_color_override("font_color", Color(0.82, 0.93, 1.0))
	tv.add_child(l_bio)

	var l_inv := _wrap_icon_label(UIIcons.make_icon_label("gift", "Kho Cá Nhân Đại tá %s:  Hải sản: %d   |   Rau xanh: %d   |   Quà đất liền (tặng DK1): %d   |   Túi quân y: %d" % [
		cmd_name,
		int(GameState.inventory.get("seafood", 0)),
		int(GameState.inventory.get("fresh_veg", 0)),
		int(GameState.inventory.get("mainland_gifts", 0)),
		int(GameState.inventory.get("med_kits", 0)),
	], 12, Color(0.64, 0.96, 0.84), Color(0.64, 0.96, 0.84), 16))
	tv.add_child(l_inv)

	var act_row := HFlowContainer.new()
	act_row.add_theme_constant_override("h_separation", 8)
	act_row.add_theme_constant_override("v_separation", 6)
	tv.add_child(act_row)

	var b_save := _make_btn("Lưu Game", Vector2(128, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "save", Color(1.0, 0.88, 0.42))
	b_save.pressed.connect(func() -> void: save_requested.emit())
	act_row.add_child(b_save)

	var b_load := _make_btn("Tải Save", Vector2(122, 44), _style_btn_active, Color(0.95, 0.99, 1.0), "load", Color(0.54, 0.94, 1.0))
	b_load.pressed.connect(func() -> void: load_requested.emit())
	act_row.add_child(b_load)

	var b_out := _make_btn("Đổi 4 Trang Phục", Vector2(165, 44), null, Color(0.95, 0.99, 1.0), "wardrobe", Color(0.84, 0.94, 1.0))
	b_out.pressed.connect(func() -> void:
		close_tablet()
		outfit_modal_requested.emit()
	)
	act_row.add_child(b_out)

	# 1B. Live 4-Person Family Tracker Card (Thủ Trưởng Quốc Thông · Phương Anh · Quốc Minh · Minh Anh)
	var fam_card := PanelContainer.new()
	fam_card.name = "CardCommanderFamily"
	fam_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(fam_card)

	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 6)
	fam_card.add_child(fvb)

	var f_hdr := _wrap_icon_label(UIIcons.make_icon_label("heart", "GIA ĐÌNH ĐẠI TÁ %s TRÊN ĐẢO TRƯỜNG SA (4 Thành Viên)" % cmd_name.to_upper(), 14, Color(1.0, 0.88, 0.42), Color(1.0, 0.54, 0.62), 18))
	fvb.add_child(f_hdr)

	var f_self := _wrap_icon_label(UIIcons.make_icon_label("hq", "Đại tá %s · Chỉ Huy Trưởng Đảo · Tọa độ hiện tại (X: %.0f, Z: %.0f)" % [cmd_name, _clean_zero(ppos.x), _clean_zero(ppos.z)], 12, Color(0.56, 0.96, 1.0), Color(1.0, 0.86, 0.36), 15))
	fvb.add_child(f_self)

	var fam_records := _get_commander_family_records()
	for rec in fam_records:
		var fid := str(rec.get("id", ""))
		var fname := str(rec.get("name", ""))
		var frel := str(rec.get("relation", ""))
		var fact := str(rec.get("activity", "Sinh hoạt trên đảo"))
		var floc := str(rec.get("location_name", "Đảo Trường Sa Lớn"))
		var findoors := bool(rec.get("is_indoors", false))
		var fpos_v: Variant = rec.get("world_pos", Vector3(110.2, 2.62, -125.0))
		var fpos: Vector3 = fpos_v as Vector3 if fpos_v is Vector3 else Vector3(110.2, 2.62, -125.0)
		var fdist_txt := _format_metric_dist(ppos.distance_to(fpos))

		var mcard := PanelContainer.new()
		mcard.add_theme_stylebox_override("panel", _style_bda_cell)
		fvb.add_child(mcard)

		var mrow := HBoxContainer.new()
		mrow.add_theme_constant_override("separation", 8)
		mcard.add_child(mrow)

		var minfo := VBoxContainer.new()
		minfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		minfo.add_theme_constant_override("separation", 2)
		mrow.add_child(minfo)

		var m_ico := "heart" if fid == "fam_wife" else ("school" if fid in ["fam_son", "fam_daughter"] else "user")
		var m_col := Color(1.0, 0.80, 0.86) if fid == "fam_wife" else (Color(0.56, 0.94, 1.0) if fid == "fam_son" else Color(1.0, 0.92, 0.56))
		var in_tag := "Trong nhà" if findoors else "Ngoài trời"
		var ml1 := _wrap_icon_label(UIIcons.make_icon_label(m_ico, "%s (%s) · %s [%s] · Cách %s" % [fname, frel, floc, in_tag, fdist_txt], 13, m_col, m_col, 15))
		minfo.add_child(ml1)

		var ml2 := Label.new()
		ml2.text = "Hoạt động hiện tại: %s" % fact
		ml2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml2.add_theme_font_size_override("font_size", 12)
		ml2.add_theme_color_override("font_color", Color(0.84, 0.94, 0.98))
		minfo.add_child(ml2)

		var pin_title := "%s (%s)" % [fname, floc]
		var pin_pos := fpos
		var b_fpin := _make_btn("Ghim GPS", Vector2(106, 42), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
		b_fpin.pressed.connect(func() -> void:
			GameState.set_gps_pin(pin_title, pin_pos, "heart")
			if _map_canvas != null:
				_map_canvas.queue_redraw()
			close_tablet()
		)
		mrow.add_child(b_fpin)

		# V10.0.0 Commander Quốc Thông Wardrobe Selector (5 chips for Wife Phương Anh, 2-way synced!)
		if fid == "fam_wife":
			var w_card := PanelContainer.new()
			w_card.name = "PhuongAnhWardrobeCard"
			w_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			w_card.add_theme_stylebox_override("panel", _style_bda_cell)
			fvb.add_child(w_card)

			var w_vb := VBoxContainer.new()
			w_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			w_vb.add_theme_constant_override("separation", 6)
			w_card.add_child(w_vb)

			var cur_pa_lbl := GameState.get_phuong_anh_outfit_label() if (GameState != null and GameState.has_method("get_phuong_anh_outfit_label")) else "Tự Động Theo Lịch"
			var w_hdr := _wrap_icon_label(UIIcons.make_icon_label("wardrobe", "Đổi trang phục Vợ Phương Anh: %s" % cur_pa_lbl, 12, Color(1.0, 0.90, 0.56), Color(1.0, 0.86, 0.36), 15))
			if w_hdr.get_child_count() >= 2 and w_hdr.get_child(1) is Label:
				_lbl_pa_outfit_status = w_hdr.get_child(1) as Label
			w_vb.add_child(w_hdr)

			var w_flow := HFlowContainer.new()
			w_flow.name = "PhuongAnhWardrobeFlow"
			w_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			w_flow.add_theme_constant_override("h_separation", 6)
			w_flow.add_theme_constant_override("v_separation", 6)
			w_vb.add_child(w_flow)

			for chip_def: Dictionary in PHUONG_ANH_WARDROBE_CHIPS:
				var oid := str(chip_def["id"])
				var clbl := str(chip_def["label"])
				var cbtn := _make_btn(clbl, Vector2(0.0, 38.0), _style_btn_compact, Color(0.90, 0.96, 1.0))
				cbtn.name = "BtnTabPaOutfit_" + oid
				cbtn.add_theme_font_size_override("font_size", 12)
				cbtn.pressed.connect(_on_pa_outfit_chip_pressed.bind(oid))
				w_flow.add_child(cbtn)
				_pa_outfit_chip_btns[oid] = cbtn
			_sync_pa_outfit_chips()

	# 2. 7 Wonders of Truong Sa Checklist (+ Ghim GPS button on every Wonder)
	var w_hdr := _wrap_icon_label(UIIcons.make_icon_label("star", "7 KỲ QUAN QUẦN ĐẢO TRƯỜNG SA (%d / 7 đã khám phá qua Máy Ảnh)" % GameState.discovered_wonders.size(), 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 17))
	_profile_vb.add_child(w_hdr)

	var w_grid := GridContainer.new()
	w_grid.columns = 1 if _is_ultra_compact else 2
	w_grid.add_theme_constant_override("h_separation", 8)
	w_grid.add_theme_constant_override("v_separation", 6)
	_profile_vb.add_child(w_grid)

	for w in GameState.WONDERS_CATALOG:
		var got := GameState.discovered_wonders.has(str(w["id"]))
		var wtitle := str(w["title"])
		var wdesc := str(w["desc"])
		var wpos_v: Variant = w.get("pos", Vector3.ZERO)
		var wpos: Vector3 = wpos_v as Vector3 if wpos_v is Vector3 else Vector3.ZERO
		var wdist_txt := _format_metric_dist(ppos.distance_to(wpos))

		var wc := PanelContainer.new()
		wc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wc.add_theme_stylebox_override("panel", _style_btn_active if got else _style_card)
		w_grid.add_child(wc)

		var wrow := HBoxContainer.new()
		wrow.add_theme_constant_override("separation", 6)
		wc.add_child(wrow)

		var wcol := Color(0.54, 0.98, 0.68) if got else Color(0.76, 0.86, 0.94)
		var wl := _wrap_icon_label(UIIcons.make_icon_label("check" if got else "lock", "%s (Cách %s)\n%s" % [wtitle, wdist_txt, wdesc], 12, wcol, wcol, 16))
		wrow.add_child(wl)

		var b_wpin := _make_btn("Ghim GPS", Vector2(96, 38), _style_btn_compact_gold, Color(1.0, 0.94, 0.58), "gps", Color(1.0, 0.88, 0.38))
		b_wpin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b_wpin.add_theme_font_size_override("font_size", 11)
		UIIcons.apply_button_icon(b_wpin, "gps", 14, Color(1.0, 0.88, 0.38))
		b_wpin.pressed.connect(func() -> void:
			GameState.set_gps_pin(wtitle, wpos, "star")
			if _map_canvas != null:
				_map_canvas.queue_redraw()
			close_tablet()
		)
		wrow.add_child(b_wpin)

	# 2B. V15.0.0 Profile Expansions: 4 Clean Cards (Calendar/4 Seasons, Family Outing, 15-Day Journals, 10 Career Milestones)
	_build_profile_v15_cards()

	# 3. Photo Album (real PNG thumbnails from user://photos/)
	var a_hdr := _wrap_icon_label(UIIcons.make_icon_label("photo", "ALBUM ẢNH ĐẠI TÁ %s (%d ảnh đã lưu tại user://photos/)" % [cmd_name.to_upper(), GameState.photo_album.size()], 14, Color(0.54, 0.94, 1.0), Color(0.54, 0.94, 1.0), 17))
	_profile_vb.add_child(a_hdr)

	if GameState.photo_album.is_empty():
		var emp := Label.new()
		emp.text = "Chưa có ảnh chụp nào. Chạm nút Máy Ảnh trên màn hình để lưu lại bình minh, tàu ngầm Kilo 636 HQ-182, CSB 8002 & 7 Kỳ Quan!"
		emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		emp.add_theme_font_size_override("font_size", 12)
		_profile_vb.add_child(emp)
	else:
		var p_flow := HFlowContainer.new()
		p_flow.add_theme_constant_override("h_separation", 8)
		p_flow.add_theme_constant_override("v_separation", 8)
		_profile_vb.add_child(p_flow)
		for i in range(mini(GameState.photo_album.size(), 24)):
			var pe := GameState.photo_album[i]
			var pc := PanelContainer.new()
			pc.add_theme_stylebox_override("panel", _style_card)
			p_flow.add_child(pc)
			var pvb := VBoxContainer.new()
			pc.add_child(pvb)
			var fpath := str(pe.get("path", ""))
			if not fpath.is_empty():
				var tr := TextureRect.new()
				tr.custom_minimum_size = Vector2(176, 99)
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				pvb.add_child(tr)
				if _photo_thumb_cache.has(fpath):
					tr.texture = _photo_thumb_cache[fpath]
				elif FileAccess.file_exists(fpath):
					_pending_thumb_loads.append({"path": fpath, "rect": tr})
			var pl := Label.new()
			var p_time := str(pe.get("time", ""))
			var p_stamp := p_time
			var p_day_v: Variant = pe.get("day", null)
			if p_day_v != null and (p_day_v is int or p_day_v is float) and int(p_day_v) >= 1:
				var p_day_i: int = int(p_day_v)
				var p_cal_s: String = GameState.get_short_calendar_string(p_day_i) if (GameState != null and GameState.has_method("get_short_calendar_string")) else ("Ngày %d" % p_day_i)
				p_stamp = ("%s · %s" % [p_time, p_cal_s]) if not p_time.is_empty() else p_cal_s
			pl.text = ("%s (%s)" % [str(pe.get("title", "Ảnh Trường Sa")), p_stamp]) if not p_stamp.is_empty() else str(pe.get("title", "Ảnh Trường Sa"))
			pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pl.custom_minimum_size = Vector2(176, 0)
			pl.add_theme_font_size_override("font_size", 12)
			pvb.add_child(pl)

	# 4. Commander Diary ("Nhật Ký Thủ Trưởng · Đại tá Quốc Thông")
	var diary_cnt := IslandLifeEvents.unlocked_diary_ids.size() if IslandLifeEvents != null else 0
	var diary_total := IslandLifeEvents.get_total_diary_count() if (IslandLifeEvents != null and IslandLifeEvents.has_method("get_total_diary_count")) else 42
	var d_hdr := _wrap_icon_label(UIIcons.make_icon_label("book", "NHẬT KÝ ĐẠI TÁ %s (%d / %d dòng hải trình · Tự động ghi nhận khi khám phá)" % [cmd_name.to_upper(), diary_cnt, diary_total], 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 17))
	_profile_vb.add_child(d_hdr)

	if IslandLifeEvents != null:
		var d_grid := GridContainer.new()
		d_grid.columns = 2
		d_grid.add_theme_constant_override("h_separation", 8)
		d_grid.add_theme_constant_override("v_separation", 6)
		_profile_vb.add_child(d_grid)
		for d_item in IslandLifeEvents.DIARY_CATALOG:
			var did := str(d_item["id"])
			var unlocked := IslandLifeEvents.unlocked_diary_ids.has(did)
			var dc := PanelContainer.new()
			dc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dc.add_theme_stylebox_override("panel", _style_btn_active if unlocked else _style_card)
			d_grid.add_child(dc)
			var dcol := Color(0.98, 0.96, 0.86) if unlocked else Color(0.58, 0.68, 0.78)
			var dtxt := ("%s\n%s" % [str(d_item["title"]), str(d_item["text"])]) if unlocked else ("%s\n(Chưa mở khóa — hãy tiếp tục khám phá Trường Sa!)" % str(d_item["title"]))
			var dl := _wrap_icon_label(UIIcons.make_icon_label("book" if unlocked else "lock", dtxt, 13, dcol, dcol, 15))
			dc.add_child(dl)

	_apply_scroll_pass_filters(_profile_vb)
	if _profile_sc != null:
		TouchScrollGuard.refresh_children(_profile_sc)


# ==============================================================================
# TAB 5 — CÀI ĐẶT (SHARED SettingsPanelView IN "ingame" MODE)
# ==============================================================================
func _build_tab_settings(parent: Control) -> Control:
	_settings_view = SettingsPanelView.new()
	_settings_view.name = "TabletSettingsPanelView"
	_settings_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_view.setup("ingame")
	_settings_view.joystick_customizer_requested.connect(func() -> void: joystick_customizer_requested.emit())
	_settings_view.return_to_main_menu_requested.connect(func() -> void: return_to_main_menu_requested.emit())
	if _settings_view.has_signal("play_cinematic_intro_requested"):
		_settings_view.play_cinematic_intro_requested.connect(func() -> void: play_cinematic_intro_requested.emit())
	parent.add_child(_settings_view)
	return _settings_view


func _refresh_settings_tab() -> void:
	if _settings_view != null:
		_settings_view.refresh_from_state()


# ==============================================================================
# TAB 5 — TẬP TRẬN (BỘ THIẾT KẾ TÙY CHỈNH TẬP TRẬN BẮN ĐẠN THẬT + BDA)
# ==============================================================================
func _build_tab_exercise(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	_exercise_sc = sc

	var ex_vb := VBoxContainer.new()
	ex_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ex_vb.add_theme_constant_override("separation", 8)
	sc.add_child(ex_vb)

	# 1. Scenario Selector (2x2 Grid)
	var sc_card := PanelContainer.new()
	sc_card.name = "CardExerciseScenario"
	sc_card.add_theme_stylebox_override("panel", _style_card)
	ex_vb.add_child(sc_card)
	var sc_vb := VBoxContainer.new()
	sc_vb.add_theme_constant_override("separation", 6)
	sc_card.add_child(sc_vb)

	sc_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("map", "1. CHỌN KỊCH BẢN VÙNG TẬP TRẬN", 13, Color(1.0, 0.88, 0.36), Color(1.0, 0.84, 0.32), 17)))

	var sc_grid := GridContainer.new()
	sc_grid.columns = 2
	sc_grid.add_theme_constant_override("h_separation", 6)
	sc_grid.add_theme_constant_override("v_separation", 6)
	sc_vb.add_child(sc_grid)

	for sc_def in EXERCISE_SCENARIOS:
		var sid := str(sc_def["id"])
		var b := _make_btn(
			"%s\n%s" % [str(sc_def["title"]), str(sc_def["desc"])],
			Vector2(0, 52),
			_style_btn_compact,
			Color(0.95, 0.99, 1.0),
			str(sc_def["icon"]),
			Color(1.0, 0.84, 0.42)
		)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(b, str(sc_def["icon"]), 16, Color(1.0, 0.84, 0.42))
		b.pressed.connect(func() -> void: _select_exercise_scenario(sid, true))
		sc_grid.add_child(b)
		_ex_scenario_btns[sid] = b

	# 2. Target Count Steppers & Target Motion Toggle
	var tgt_card := PanelContainer.new()
	tgt_card.name = "CardExerciseTargets"
	tgt_card.add_theme_stylebox_override("panel", _style_card)
	ex_vb.add_child(tgt_card)
	var tgt_vb := VBoxContainer.new()
	tgt_vb.add_theme_constant_override("separation", 6)
	tgt_card.add_child(tgt_vb)

	tgt_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("radar", "2. TÙY CHỈNH SỐ MỤC TIÊU & TRẠNG THÁI", 13, Color(0.44, 0.94, 1.0), Color(0.44, 0.94, 1.0), 17)))

	_lbl_ex_sea_val = _add_exercise_stepper_row(tgt_vb, "Mục tiêu Biển (0 - 4)", "ship", Color(1.0, 0.56, 0.36), func() -> void: _adjust_exercise_target("sea", -1), func() -> void: _adjust_exercise_target("sea", 1))
	_lbl_ex_air_val = _add_exercise_stepper_row(tgt_vb, "Mục tiêu Không (0 - 6)", "plane", Color(1.0, 0.48, 0.44), func() -> void: _adjust_exercise_target("air", -1), func() -> void: _adjust_exercise_target("air", 1))
	_lbl_ex_shore_val = _add_exercise_stepper_row(tgt_vb, "Mục tiêu Bờ Đảo Đá Lớn (0 - 4)", "island", Color(1.0, 0.72, 0.34), func() -> void: _adjust_exercise_target("shore", -1), func() -> void: _adjust_exercise_target("shore", 1))

	var move_row := HBoxContainer.new()
	move_row.add_theme_constant_override("separation", 6)
	tgt_vb.add_child(move_row)

	var move_lbl := _wrap_icon_label(UIIcons.make_icon_label("compass", "Trạng thái mục tiêu:", 13, Color(0.86, 0.95, 1.0), Color(0.54, 0.94, 1.0), 15))
	move_row.add_child(move_lbl)

	_btn_ex_static = _make_btn("Cố Định", Vector2(98, 42), _style_btn_compact, Color(0.95, 0.99, 1.0))
	_btn_ex_static.add_theme_font_size_override("font_size", 12)
	_btn_ex_static.pressed.connect(func() -> void:
		_ex_moving_targets = false
		_sync_exercise_controls()
	)
	move_row.add_child(_btn_ex_static)

	_btn_ex_moving = _make_btn("Cơ Động", Vector2(98, 42), _style_btn_compact_active, Color(0.95, 0.99, 1.0))
	_btn_ex_moving.add_theme_font_size_override("font_size", 12)
	_btn_ex_moving.pressed.connect(func() -> void:
		_ex_moving_targets = true
		_sync_exercise_controls()
	)
	move_row.add_child(_btn_ex_moving)

	# 3. Participating Forces (9 Toggle Chips in 3x3 Grid -> 0 horizontal overflow on iPhone!)
	var frc_card := PanelContainer.new()
	frc_card.name = "CardExerciseForces"
	frc_card.add_theme_stylebox_override("panel", _style_card)
	ex_vb.add_child(frc_card)
	var frc_vb := VBoxContainer.new()
	frc_vb.add_theme_constant_override("separation", 6)
	frc_card.add_child(frc_vb)

	frc_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("hq", "3. CHỌN LỰC LƯỢNG THAM GIA (9 Đơn Vị Hiệp Đồng)", 13, Color(0.46, 0.98, 0.72), Color(0.46, 0.98, 0.72), 17)))

	var frc_grid := GridContainer.new()
	frc_grid.columns = 3
	frc_grid.add_theme_constant_override("h_separation", 6)
	frc_grid.add_theme_constant_override("v_separation", 6)
	frc_vb.add_child(frc_grid)

	for fdef in EXERCISE_FORCE_DEFS:
		var fid := str(fdef["id"])
		var ftint := fdef["tint"] as Color
		var chip := _make_btn(str(fdef["label"]), Vector2(0, 42), _style_btn_compact_active, Color(0.95, 0.99, 1.0), str(fdef["icon"]), ftint)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.clip_text = true
		chip.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(chip, str(fdef["icon"]), 14, ftint)
		chip.add_theme_constant_override("h_separation", 4)
		chip.pressed.connect(func() -> void:
			_ex_forces[fid] = not bool(_ex_forces.get(fid, true))
			_sync_exercise_controls()
		)
		frc_grid.add_child(chip)
		_ex_force_btns[fid] = chip

	# 4. Live Battle Damage Assessment (BDA) Scoreboard
	var bda_card := PanelContainer.new()
	bda_card.name = "CardExerciseBDA"
	bda_card.add_theme_stylebox_override("panel", _style_card)
	ex_vb.add_child(bda_card)
	var bda_vb := VBoxContainer.new()
	bda_vb.add_theme_constant_override("separation", 6)
	bda_card.add_child(bda_vb)

	var bda_hdr_box := UIIcons.make_icon_label("chart", "4. BẢNG CHẤM ĐIỂM BDA TRỰC TIẾP", 13, Color(1.0, 0.88, 0.36), Color(1.0, 0.84, 0.32), 17)
	_lbl_ex_bda_header = bda_hdr_box.get_child(1) as Label
	_lbl_ex_bda_header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bda_vb.add_child(bda_hdr_box)

	var bda_grid := GridContainer.new()
	bda_grid.columns = 3
	bda_grid.add_theme_constant_override("h_separation", 6)
	bda_grid.add_theme_constant_override("v_separation", 6)
	bda_vb.add_child(bda_grid)

	_lbl_ex_bda_status = _make_bda_cell(bda_grid, "Trạng thái", "Sẵn sàng", Color(0.56, 0.94, 1.0))
	_lbl_ex_bda_kills = _make_bda_cell(bda_grid, "Đã hạ / Tổng", "0 / 0", Color(1.0, 0.90, 0.44))
	_lbl_ex_bda_remaining = _make_bda_cell(bda_grid, "Còn lại", "0", Color(1.0, 0.62, 0.46))
	_lbl_ex_bda_acc = _make_bda_cell(bda_grid, "Độ chính xác", "0%", Color(0.46, 0.98, 0.74))
	_lbl_ex_bda_score = _make_bda_cell(bda_grid, "Điểm BDA", "0", Color(1.0, 0.92, 0.46))
	_lbl_ex_bda_time = _make_bda_cell(bda_grid, "Thời gian", "00:00", Color(0.84, 0.95, 1.0))

	# 5. Large Exercise Execution Controls (>= 46px height)
	var act_card := PanelContainer.new()
	act_card.name = "CardExerciseActions"
	act_card.add_theme_stylebox_override("panel", _style_card)
	ex_vb.add_child(act_card)
	var act_vb := VBoxContainer.new()
	act_vb.add_theme_constant_override("separation", 6)
	act_card.add_child(act_vb)

	_btn_ex_start = _make_btn("BẮT ĐẦU TẬP TRẬN BẮN ĐẠN THẬT", Vector2(0, 48), _style_btn_exercise_start, Color(1.0, 0.96, 0.80), "missile", Color(1.0, 0.86, 0.34))
	_btn_ex_start.name = "BtnExerciseStart"
	_btn_ex_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ex_start.pressed.connect(_on_exercise_start_pressed)
	act_vb.add_child(_btn_ex_start)

	var act_row2 := HBoxContainer.new()
	act_row2.add_theme_constant_override("separation", 8)
	act_vb.add_child(act_row2)

	_btn_ex_cam = _make_btn("XEM CAMERA TẬP TRẬN", Vector2(0, 46), _style_btn_gold, Color(1.0, 0.96, 0.74), "eye", Color(0.45, 0.96, 1.0))
	_btn_ex_cam.name = "BtnExerciseCamera"
	_btn_ex_cam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ex_cam.add_theme_stylebox_override("disabled", _style_chip_off)
	_btn_ex_cam.add_theme_color_override("font_disabled_color", Color(0.54, 0.64, 0.74, 0.75))
	_btn_ex_cam.disabled = true
	_btn_ex_cam.pressed.connect(func() -> void:
		var dir := _get_exercise_director()
		var is_ex_active := false
		if dir != null and dir.has_method("get_bda_snapshot"):
			var bv: Variant = dir.call("get_bda_snapshot")
			if bv is Dictionary:
				is_ex_active = bool((bv as Dictionary).get("active", false))
		if not is_ex_active:
			_refresh_exercise_bda_only()
			return
		close_tablet()
		exercise_camera_toggle_requested.emit()
	)
	act_row2.add_child(_btn_ex_cam)

	_btn_ex_stop = _make_btn("KẾT THÚC & DỌN BÃI", Vector2(0, 46), _style_btn_danger, Color(1.0, 0.92, 0.90), "close", Color(1.0, 0.68, 0.62))
	_btn_ex_stop.name = "BtnExerciseStop"
	_btn_ex_stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ex_stop.pressed.connect(_on_exercise_stop_pressed)
	act_row2.add_child(_btn_ex_stop)

	_apply_scroll_pass_filters(ex_vb)
	TouchScrollGuard.install(sc)
	TouchScrollGuard.refresh_children(sc)
	_sync_exercise_controls()
	return sc


func _add_exercise_stepper_row(parent: VBoxContainer, label_txt: String, icon_id: String, tint: Color, on_dec: Callable, on_inc: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var lbl_box := _wrap_icon_label(UIIcons.make_icon_label(icon_id, label_txt, 13, Color(0.92, 0.97, 1.0), tint, 15))
	row.add_child(lbl_box)

	var b_dec := _make_btn("-", Vector2(44, 42), _style_btn_compact, Color(0.96, 0.99, 1.0))
	b_dec.add_theme_font_size_override("font_size", 16)
	b_dec.pressed.connect(on_dec)
	row.add_child(b_dec)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(36, 36)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 15)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	val_lbl.text = "0"
	row.add_child(val_lbl)

	var b_inc := _make_btn("+", Vector2(44, 42), _style_btn_compact, Color(0.96, 0.99, 1.0))
	b_inc.add_theme_font_size_override("font_size", 16)
	b_inc.pressed.connect(on_inc)
	row.add_child(b_inc)
	return val_lbl


func _make_bda_cell(parent: GridContainer, caption: String, init_val: String, val_col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", _style_bda_cell)
	parent.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	pc.add_child(vb)

	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", Color(0.66, 0.84, 0.94))
	vb.add_child(cap)

	var val := Label.new()
	val.text = init_val
	val.clip_text = true
	val.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	val.add_theme_font_size_override("font_size", 14)
	val.add_theme_color_override("font_color", val_col)
	vb.add_child(val)
	return val


func _select_exercise_scenario(scenario_id: String, apply_preset: bool) -> void:
	_ex_scenario = scenario_id
	if apply_preset:
		for sc_def in EXERCISE_SCENARIOS:
			if str(sc_def["id"]) == scenario_id:
				_ex_sea_count = clampi(int(sc_def["sea"]), 0, 4)
				_ex_air_count = clampi(int(sc_def["air"]), 0, 6)
				_ex_shore_count = clampi(int(sc_def["shore"]), 0, 4)
				_ex_moving_targets = bool(sc_def["moving"])
				break
	_sync_exercise_controls()


func _adjust_exercise_target(kind: String, delta_n: int) -> void:
	match kind:
		"sea":
			_ex_sea_count = clampi(_ex_sea_count + delta_n, 0, 4)
		"air":
			_ex_air_count = clampi(_ex_air_count + delta_n, 0, 6)
		"shore":
			_ex_shore_count = clampi(_ex_shore_count + delta_n, 0, 4)
	_sync_exercise_controls()


func _sync_exercise_controls() -> void:
	for sid in _ex_scenario_btns.keys():
		var b := _ex_scenario_btns[sid] as Button
		if b != null:
			var st := _style_btn_compact_gold if str(sid) == _ex_scenario else _style_btn_compact
			b.add_theme_stylebox_override("normal", st)
			b.add_theme_stylebox_override("hover", st)
	if _lbl_ex_sea_val != null:
		_lbl_ex_sea_val.text = str(_ex_sea_count)
	if _lbl_ex_air_val != null:
		_lbl_ex_air_val.text = str(_ex_air_count)
	if _lbl_ex_shore_val != null:
		_lbl_ex_shore_val.text = str(_ex_shore_count)
	if _btn_ex_static != null and _btn_ex_moving != null:
		var st_static := _style_btn_compact_active if not _ex_moving_targets else _style_btn_compact
		var st_moving := _style_btn_compact_gold if _ex_moving_targets else _style_btn_compact
		_btn_ex_static.add_theme_stylebox_override("normal", st_static)
		_btn_ex_static.add_theme_stylebox_override("hover", st_static)
		_btn_ex_moving.add_theme_stylebox_override("normal", st_moving)
		_btn_ex_moving.add_theme_stylebox_override("hover", st_moving)
	for fid in _ex_force_btns.keys():
		var chip := _ex_force_btns[fid] as Button
		if chip != null:
			var enabled := bool(_ex_forces.get(fid, true))
			var st := _style_btn_compact_active if enabled else _style_chip_off
			chip.add_theme_stylebox_override("normal", st)
			chip.add_theme_stylebox_override("hover", st)
			chip.add_theme_color_override("font_color", Color(0.96, 1.0, 0.98) if enabled else Color(0.52, 0.64, 0.74))


func _on_exercise_start_pressed() -> void:
	var dir := _get_exercise_director()
	if dir == null or not dir.has_method("start_exercise"):
		if _lbl_ex_bda_status != null:
			_lbl_ex_bda_status.text = "Chưa kết nối"
			_lbl_ex_bda_status.add_theme_color_override("font_color", Color(1.0, 0.56, 0.44))
		return
	if _ex_sea_count + _ex_air_count + _ex_shore_count <= 0:
		if _lbl_ex_bda_status != null:
			_lbl_ex_bda_status.text = "Chọn >= 1 mục tiêu"
			_lbl_ex_bda_status.add_theme_color_override("font_color", Color(1.0, 0.74, 0.36))
		return
	var cfg := {
		"scenario": _ex_scenario,
		"sea_count": _ex_sea_count,
		"air_count": _ex_air_count,
		"shore_count": _ex_shore_count,
		"moving_targets": _ex_moving_targets,
		"forces": _ex_forces.duplicate(),
	}
	dir.call("start_exercise", cfg)
	_refresh_exercise_bda_only()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_exercise_stop_pressed() -> void:
	var dir := _get_exercise_director()
	if dir != null and dir.has_method("stop_and_cleanup_exercise"):
		dir.call("stop_and_cleanup_exercise")
	_refresh_exercise_bda_only()
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _refresh_exercise_tab() -> void:
	_sync_exercise_controls()
	_refresh_exercise_bda_only()
	if _exercise_sc != null:
		TouchScrollGuard.refresh_children(_exercise_sc)


func _refresh_exercise_bda_only() -> void:
	var dir := _get_exercise_director()
	var bda: Dictionary = {}
	if dir != null and dir.has_method("get_bda_snapshot"):
		var bv: Variant = dir.call("get_bda_snapshot")
		if bv is Dictionary:
			bda = bv as Dictionary
	var active := bool(bda.get("active", false))
	var sc_lbl := str(bda.get("scenario_label", ""))
	var total_t := int(bda.get("total_targets", 0))
	var destroyed_t := int(bda.get("destroyed", 0))
	var rem_t := int(bda.get("remaining", 0))
	var shots := int(bda.get("shots_fired", 0))
	var hits := int(bda.get("hits", 0))
	var acc := float(bda.get("accuracy_pct", 0.0))
	var score := int(bda.get("score", 0))
	var elapsed := maxf(0.0, float(bda.get("elapsed_sec", 0.0)))
	var total_sec := int(floorf(elapsed))
	var mins := int(floorf(float(total_sec) / 60.0))
	var secs := total_sec % 60

	if _lbl_ex_bda_header != null:
		if active and not sc_lbl.is_empty():
			_lbl_ex_bda_header.text = "4. BẢNG CHẤM ĐIỂM BDA TRỰC TIẾP · %s" % sc_lbl
		else:
			_lbl_ex_bda_header.text = "4. BẢNG CHẤM ĐIỂM BDA TRỰC TIẾP"
	if _lbl_ex_bda_status != null:
		if active:
			_lbl_ex_bda_status.text = "Đang Tập Trận"
			_lbl_ex_bda_status.add_theme_color_override("font_color", Color(1.0, 0.54, 0.34))
		elif total_t > 0 and rem_t <= 0 and destroyed_t >= total_t:
			_lbl_ex_bda_status.text = "Hoàn Thành"
			_lbl_ex_bda_status.add_theme_color_override("font_color", Color(0.42, 1.0, 0.68))
		else:
			_lbl_ex_bda_status.text = "Sẵn sàng"
			_lbl_ex_bda_status.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))
	if _lbl_ex_bda_kills != null:
		_lbl_ex_bda_kills.text = "%d / %d" % [destroyed_t, total_t]
	if _lbl_ex_bda_remaining != null:
		_lbl_ex_bda_remaining.text = str(rem_t)
	if _lbl_ex_bda_acc != null:
		_lbl_ex_bda_acc.text = ("%.0f%% (%d/%d)" % [acc, hits, shots]) if shots > 0 else ("%.0f%%" % acc)
	if _lbl_ex_bda_score != null:
		_lbl_ex_bda_score.text = str(score)
	if _lbl_ex_bda_time != null:
		_lbl_ex_bda_time.text = "%02d:%02d" % [mins, secs]
	if _btn_ex_start != null:
		_btn_ex_start.text = "TÁI KHỞI ĐỘNG TẬP TRẬN BẮN ĐẠN THẬT" if active else "BẮT ĐẦU TẬP TRẬN BẮN ĐẠN THẬT"
	if _btn_ex_cam != null:
		_btn_ex_cam.disabled = not active
		var cst := _style_btn_active if active else _style_chip_off
		_btn_ex_cam.add_theme_stylebox_override("normal", cst)
		_btn_ex_cam.add_theme_stylebox_override("hover", cst)


# ==============================================================================
# TAB 4 (TAB_MISSIONS = 4) — NHIỆM VỤ (3 SUB-MODES: CHIẾN DỊCH 3D | HÒM THƯ & DUYỆT | 12 CHUỖI TRUYỆN)
# ==============================================================================
func _build_tab_missions(parent: Control) -> Control:
	_tab_missions_root = Control.new()
	_tab_missions_root.name = "TabMissionsRoot"
	_tab_missions_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_tab_missions_root)

	var outer_vb := VBoxContainer.new()
	outer_vb.name = "TabMissionsOuterVBox"
	outer_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_vb.add_theme_constant_override("separation", 6)
	_tab_missions_root.add_child(outer_vb)

	# 3-button Segmented Mode Bar: Chiến Dịch 3D | Hòm Thư & Duyệt | 12 Chuỗi Truyện
	_missions_mode_bar = HBoxContainer.new()
	_missions_mode_bar.name = "MissionsModeBar"
	_missions_mode_bar.add_theme_constant_override("separation", 6)
	outer_vb.add_child(_missions_mode_bar)

	_btn_missions_mode_patrol = _make_btn("Chiến Dịch 3D", Vector2(0, 40), _style_btn_compact_active, Color(1.0, 0.96, 0.74), "patrol", Color(0.38, 0.94, 1.0))
	_btn_missions_mode_patrol.name = "BtnMissionsModeOps"
	_btn_missions_mode_patrol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_missions_mode_patrol.clip_text = true
	_btn_missions_mode_patrol.add_theme_font_size_override("font_size", 13)
	_btn_missions_mode_patrol.pressed.connect(func() -> void: set_missions_mode("ops"))
	_missions_mode_bar.add_child(_btn_missions_mode_patrol)

	_btn_missions_mode_approvals = _make_btn("Hòm Thư & Duyệt", Vector2(0, 40), _style_btn_compact, Color(0.95, 0.99, 1.0), "check", Color(1.0, 0.80, 0.34))
	_btn_missions_mode_approvals.name = "BtnMissionsModeInbox"
	_btn_missions_mode_approvals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_missions_mode_approvals.clip_text = true
	_btn_missions_mode_approvals.add_theme_font_size_override("font_size", 13)
	_btn_missions_mode_approvals.pressed.connect(func() -> void: set_missions_mode("inbox"))
	_missions_mode_bar.add_child(_btn_missions_mode_approvals)

	_btn_missions_mode_events = _make_btn("12 Chuỗi Truyện", Vector2(0, 40), _style_btn_compact, Color(0.95, 0.99, 1.0), "book", Color(0.56, 0.96, 0.78))
	_btn_missions_mode_events.name = "BtnMissionsModeStories"
	_btn_missions_mode_events.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_missions_mode_events.clip_text = true
	_btn_missions_mode_events.add_theme_font_size_override("font_size", 13)
	_btn_missions_mode_events.pressed.connect(func() -> void: set_missions_mode("stories"))
	_missions_mode_bar.add_child(_btn_missions_mode_events)

	var m_stack := Control.new()
	m_stack.name = "MissionsContentStack"
	m_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_vb.add_child(m_stack)

	# Sub-Mode 1: Chiến Dịch 3D (12 Physical Ops + Preserved Patrol, LiveFire, SAR 24/7, HQ Meeting + Quiet Command Log)
	_build_ops_subpanel(m_stack)

	# Sub-Mode 2: Hòm Thư & Duyệt (DailyLifeDirector Inbox + Preserved IslandCommandManager Promotions & Tier 1/2 Dossiers)
	_build_approvals_subpanel(m_stack)

	# Sub-Mode 3: 12 Chuỗi Truyện (DailyLifeDirector Living Story Arcs)
	_build_stories_subpanel(m_stack)

	_sync_missions_mode_visuals()
	return _tab_missions_root


func _normalize_missions_mode(mode: String) -> String:
	var m: String = mode.strip_edges().to_lower()
	match m:
		"inbox", "approvals":
			return "inbox"
		"stories", "story", "arcs":
			return "stories"
		_:
			return "ops"


func set_missions_mode(mode: String) -> void:
	var norm: String = _normalize_missions_mode(mode)
	if mode == "patrol":
		_ops_patrol_expanded = true
	elif mode == "events":
		_ops_sar_expanded = true
	if _missions_mode == norm:
		if visible and _active_tab == TAB_MISSIONS:
			match norm:
				"ops":
					_refresh_ops_subpanel(true)
				"inbox":
					_refresh_approvals_tab()
				"stories":
					_refresh_stories_subpanel()
		return
	_missions_mode = norm
	_sync_missions_mode_visuals()
	match _missions_mode:
		"ops":
			_ops_refresh_accum = 0.0
			_patrol_refresh_accum = 0.0
			_refresh_ops_subpanel(true)
		"inbox":
			_refresh_approvals_tab()
		"stories":
			_refresh_stories_subpanel()


func open_approvals_tab() -> void:
	_missions_mode = "inbox"
	_explicit_missions_mode_open = true
	_sync_missions_mode_visuals()
	open_tablet(TAB_MISSIONS)
	_explicit_missions_mode_open = false


func open_to_tab_mode(tab_idx: int, sub_mode: String = "") -> void:
	if tab_idx == TAB_MISSIONS and not sub_mode.strip_edges().is_empty():
		_missions_mode = _normalize_missions_mode(sub_mode)
		if sub_mode == "patrol":
			_ops_patrol_expanded = true
		elif sub_mode == "events":
			_ops_sar_expanded = true
		_explicit_missions_mode_open = true
		_sync_missions_mode_visuals()
	open_tablet(tab_idx)
	_explicit_missions_mode_open = false


func _sync_missions_mode_visuals() -> void:
	var is_ops := (_missions_mode == "ops")
	var is_inbox := (_missions_mode == "inbox")
	var is_stories := (_missions_mode == "stories")
	if _ops_sc != null:
		_ops_sc.visible = is_ops
	if _approvals_sc != null:
		_approvals_sc.visible = is_inbox
	if _stories_sc != null:
		_stories_sc.visible = is_stories
	var sar_urg := _is_maritime_sar_waiting_dispatch()
	var dld := _get_daily_life_director()
	var unread_inbox: int = int(dld.call("get_unread_inbox_count")) if (dld != null and dld.has_method("get_unread_inbox_count")) else 0
	var inbox_total: int = _approval_pending_count + unread_inbox
	if _btn_missions_mode_patrol != null:
		var po := _get_phys_ops_director()
		var op_act: bool = bool(po.call("is_operation_active")) if (po != null and po.has_method("is_operation_active")) else false
		var ops_base: String = "Chiến Dịch" if _is_ultra_compact else "Chiến Dịch 3D"
		_btn_missions_mode_patrol.text = ("%s (1)" % ops_base) if (op_act or _is_maritime_sar_active()) else ops_base
		var st_p := _style_btn_compact_danger if (sar_urg and is_ops) else (_style_btn_compact_cyan if is_ops else (_style_tab_compact_urgent if sar_urg else _style_btn_compact))
		_btn_missions_mode_patrol.add_theme_stylebox_override("normal", st_p)
		_btn_missions_mode_patrol.add_theme_stylebox_override("hover", st_p)
		_btn_missions_mode_patrol.add_theme_color_override("font_color", Color(1.0, 0.92, 0.80) if sar_urg else (Color(0.92, 0.99, 1.0) if is_ops else Color(0.86, 0.94, 1.0)))
	if _btn_missions_mode_approvals != null:
		var inbox_base: String = "Hòm Thư" if _is_ultra_compact else "Hòm Thư & Duyệt"
		_btn_missions_mode_approvals.text = ("%s (%d)" % [inbox_base, inbox_total]) if inbox_total > 0 else inbox_base
		var st_a := _style_btn_compact_danger if (_approval_urgent_count > 0 and is_inbox) else (_style_btn_compact_gold if is_inbox else (_style_tab_compact_urgent if _approval_urgent_count > 0 else _style_btn_compact))
		_btn_missions_mode_approvals.add_theme_stylebox_override("normal", st_a)
		_btn_missions_mode_approvals.add_theme_stylebox_override("hover", st_a)
		_btn_missions_mode_approvals.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72) if (is_inbox or inbox_total > 0) else Color(0.86, 0.94, 1.0))
	if _btn_missions_mode_events != null:
		_btn_missions_mode_events.text = "Truyện" if _is_ultra_compact else "12 Chuỗi Truyện"
		var st_e := _style_btn_compact_emerald if is_stories else _style_btn_compact
		_btn_missions_mode_events.add_theme_stylebox_override("normal", st_e)
		_btn_missions_mode_events.add_theme_stylebox_override("hover", st_e)
		_btn_missions_mode_events.add_theme_color_override("font_color", Color(0.92, 1.0, 0.94) if is_stories else Color(0.86, 0.94, 1.0))


func _build_approvals_subpanel(parent: Control) -> void:
	var sc := ScrollContainer.new()
	sc.name = "TabApprovalsScroll"
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.visible = false
	parent.add_child(sc)
	_approvals_sc = sc

	_approvals_vb = VBoxContainer.new()
	_approvals_vb.name = "TabApprovalsVBox"
	_approvals_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_approvals_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_approvals_vb)

	# 0. V15.0.0 Top Section: Hòm Thư & Công Văn Hôm Nay (DailyLifeDirector)
	_daily_inbox_card = PanelContainer.new()
	_daily_inbox_card.name = "CardDailyInboxV15"
	_daily_inbox_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_inbox_card.add_theme_stylebox_override("panel", _style_card)
	_approvals_vb.add_child(_daily_inbox_card)

	_daily_inbox_vb = VBoxContainer.new()
	_daily_inbox_vb.name = "DailyInboxVBox"
	_daily_inbox_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_daily_inbox_vb.add_theme_constant_override("separation", 6)
	_daily_inbox_card.add_child(_daily_inbox_vb)

	# 1. Top KPI Summary Bar: Chờ duyệt / Khẩn cấp / Đã duyệt (Preserved IslandCommandManager Promotions & Tier 1/2!)
	var kpi_card := PanelContainer.new()
	kpi_card.name = "CardApprovalsKPI"
	kpi_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_card.add_theme_stylebox_override("panel", _style_card)
	_approvals_vb.add_child(kpi_card)

	var kpi_vb := VBoxContainer.new()
	kpi_vb.add_theme_constant_override("separation", 6)
	kpi_card.add_child(kpi_vb)

	var kpi_hdr := _wrap_icon_label(UIIcons.make_icon_label("check", "BÀN KÝ DUYỆT CÔNG VĂN & CHỈ THỊ KHẨN · ĐẠI TÁ QUỐC THÔNG", 13, Color(1.0, 0.90, 0.40), Color(1.0, 0.80, 0.34), 17))
	kpi_vb.add_child(kpi_hdr)

	var kpi_grid := GridContainer.new()
	kpi_grid.columns = 3
	kpi_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_grid.add_theme_constant_override("h_separation", 6)
	kpi_grid.add_theme_constant_override("v_separation", 6)
	kpi_vb.add_child(kpi_grid)

	_lbl_app_pending_val = _make_bda_cell(kpi_grid, "Chờ duyệt", "0", Color(1.0, 0.90, 0.42))
	_lbl_app_urgent_val = _make_bda_cell(kpi_grid, "Khẩn cấp", "0", Color(1.0, 0.44, 0.36))
	_lbl_app_done_val = _make_bda_cell(kpi_grid, "Đã duyệt", "0", Color(0.46, 0.98, 0.72))

	# 2. Category Filter Pills: 7 filters
	var filter_flow := HFlowContainer.new()
	filter_flow.name = "ApprovalsFilterBar"
	filter_flow.add_theme_constant_override("h_separation", 6)
	filter_flow.add_theme_constant_override("v_separation", 5)
	_approvals_vb.add_child(filter_flow)

	_approval_filter_btns.clear()
	for fdef in APPROVAL_FILTER_DEFS:
		var fid := str(fdef["id"])
		var ftint := fdef["tint"] as Color
		var fb := _make_btn(str(fdef["label"]), Vector2(0, 40), _style_btn_compact, Color(0.95, 0.99, 1.0), str(fdef["icon"]), ftint)
		fb.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(fb, str(fdef["icon"]), 14, ftint)
		fb.add_theme_constant_override("h_separation", 4)
		fb.pressed.connect(func() -> void: _select_approval_filter(fid))
		filter_flow.add_child(fb)
		_approval_filter_btns[fid] = fb

	# 3. Live action feedback banner (hidden until user approves/pins/defers)
	_lbl_approvals_feedback = Label.new()
	_lbl_approvals_feedback.visible = false
	_lbl_approvals_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_approvals_feedback.add_theme_font_size_override("font_size", 12)
	_lbl_approvals_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	_approvals_vb.add_child(_lbl_approvals_feedback)

	# 4. Priority Dossier Card List (rebuilt dynamically on change)
	_approvals_list_vb = VBoxContainer.new()
	_approvals_list_vb.name = "ApprovalsDossierList"
	_approvals_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_approvals_list_vb.add_theme_constant_override("separation", 8)
	_approvals_vb.add_child(_approvals_list_vb)

	_apply_scroll_pass_filters(_approvals_vb)
	TouchScrollGuard.install(sc)
	TouchScrollGuard.refresh_children(sc)
	_sync_approval_filter_buttons()


func _build_events_subpanel(parent: Control, embed_in_scroll: ScrollContainer = null) -> void:
	if embed_in_scroll != null:
		_events_sc = embed_in_scroll
		_events_list_vb = VBoxContainer.new()
		_events_list_vb.name = "TabEventsListVBox"
		_events_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_events_list_vb.add_theme_constant_override("separation", 8)
		parent.add_child(_events_list_vb)
		return
	var sc := ScrollContainer.new()
	sc.name = "TabEventsScroll"
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.visible = false
	parent.add_child(sc)
	_events_sc = sc

	_events_list_vb = VBoxContainer.new()
	_events_list_vb.name = "TabEventsListVBox"
	_events_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_events_list_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_events_list_vb)
	TouchScrollGuard.install(sc)


func _refresh_events_subpanel() -> void:
	if _events_list_vb == null:
		return
	if not visible or _active_tab != TAB_MISSIONS or _missions_mode != "ops":
		_events_tab_dirty = true
		return
	_events_tab_dirty = false
	_sar_card_timer_lbl = null
	_sar_card_detail_lbl = null
	for c in _events_list_vb.get_children():
		_events_list_vb.remove_child(c)
		c.queue_free()

	var ppos := _player_ref.global_position if (_player_ref != null and is_instance_valid(_player_ref)) else Vector3.ZERO

	# Section 0: Random Maritime SAR 24/7 Mission Card (v11.0.0)
	_build_maritime_sar_events_card(ppos)

	# Section 0B: HQ Level-2 Meeting Schedule & Mainland Delegation Card (v12.0.0)
	_build_hq_meeting_events_card(ppos)

	# Section 1: Active Island Urgent Events
	var urg_hdr := _wrap_icon_label(UIIcons.make_icon_label("warning", "SỰ KIỆN KHẨN CẤP TRÊN ĐẢO & VÙNG BIỂN TRƯỜNG SA", 13, Color(1.0, 0.56, 0.38), Color(1.0, 0.44, 0.32), 16))
	_events_list_vb.add_child(urg_hdr)

	var urgent_count_shown := 0
	if IslandLifeEvents != null and IslandLifeEvents.storm_stage in [1, 2, 3]:
		urgent_count_shown += 1
		var st_idx := clampi(IslandLifeEvents.storm_stage, 0, IslandLifeEvents.STORM_STAGE_NAMES.size() - 1)
		var scard := PanelContainer.new()
		scard.add_theme_stylebox_override("panel", _style_approval_urgent_card)
		_events_list_vb.add_child(scard)
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 8)
		scard.add_child(srow)
		var sinfo := VBoxContainer.new()
		sinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		srow.add_child(sinfo)
		sinfo.add_child(_wrap_icon_label(UIIcons.make_icon_label("storm", "BÃO NHIỆT ĐỚI ĐANG HOẠT ĐỘNG · %s" % IslandLifeEvents.STORM_STAGE_NAMES[st_idx], 13, Color(1.0, 0.90, 0.54), Color(1.0, 0.64, 0.32), 16)))
		var sl_desc := Label.new()
		sl_desc.text = "Kiểm tra ngay 4 lệnh phòng chống bão (Âu Tàu, HQĐB 147, CSB 8002, Giàn ĐẠI HÙNG-TS)."
		sl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl_desc.add_theme_font_size_override("font_size", 12)
		sinfo.add_child(sl_desc)
		var b_go_storm := _make_btn("Mở Ứng Phó Bão", Vector2(140, 42), _style_btn_gold, Color(1.0, 0.94, 0.56), "storm", Color(1.0, 0.86, 0.38))
		b_go_storm.pressed.connect(func() -> void:
			_island_mode = "civic"
			_sync_island_mode_visuals()
			select_tab(TAB_ISLAND)
		)
		srow.add_child(b_go_storm)

	if IslandCommandManager != null and IslandCommandManager.has_method("get_pending_approvals"):
		var all_d: Array[Dictionary] = IslandCommandManager.get_pending_approvals()
		for d in all_d:
			var is_urg := bool(d.get("urgent", false)) or int(d.get("tier", 2)) == 1
			if not is_urg:
				continue
			urgent_count_shown += 1
			var ucard := PanelContainer.new()
			ucard.add_theme_stylebox_override("panel", _style_approval_urgent_card)
			_events_list_vb.add_child(ucard)
			var urow := HBoxContainer.new()
			urow.add_theme_constant_override("separation", 8)
			ucard.add_child(urow)
			var uinfo := VBoxContainer.new()
			uinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			urow.add_child(uinfo)
			var uico := str(d.get("icon", "warning"))
			uinfo.add_child(_wrap_icon_label(UIIcons.make_icon_label(uico, str(d.get("title", "Sự kiện khẩn")), 13, Color(1.0, 0.92, 0.62), Color(1.0, 0.52, 0.34), 16)))
			var udesc := Label.new()
			udesc.text = str(d.get("summary", ""))
			udesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			udesc.add_theme_font_size_override("font_size", 12)
			uinfo.add_child(udesc)

			var ubtns := HFlowContainer.new()
			ubtns.add_theme_constant_override("h_separation", 6)
			ubtns.add_theme_constant_override("v_separation", 5)
			uinfo.add_child(ubtns)

			var gps_i := _resolve_dossier_gps_target(d)
			if bool(gps_i.get("has_pos", false)):
				var gpos: Vector3 = gps_i["pos"] as Vector3
				var glbl := str(gps_i["label"])
				var gico := str(gps_i["icon"])
				var b_ugps := _make_btn("Ghim GPS (%s)" % _format_metric_dist(ppos.distance_to(gpos)), Vector2(128, 38), _style_btn_compact_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.38))
				b_ugps.add_theme_font_size_override("font_size", 11)
				b_ugps.pressed.connect(func() -> void:
					GameState.set_gps_pin(glbl, gpos, gico)
					if _map_canvas != null:
						_map_canvas.queue_redraw()
					close_tablet()
				)
				ubtns.add_child(b_ugps)

			var b_to_app := _make_btn("Xử Lý Tại Hòm Thư & Duyệt", Vector2(168, 38), _style_btn_compact_active, Color(0.95, 0.99, 1.0), "check", Color(0.48, 1.0, 0.72))
			b_to_app.add_theme_font_size_override("font_size", 11)
			b_to_app.pressed.connect(func() -> void: set_missions_mode("inbox"))
			ubtns.add_child(b_to_app)

	var sar_active_now := _is_maritime_sar_active()
	if urgent_count_shown == 0 and not sar_active_now:
		var calm_card := PanelContainer.new()
		calm_card.add_theme_stylebox_override("panel", _style_card)
		_events_list_vb.add_child(calm_card)
		calm_card.add_child(_wrap_icon_label(UIIcons.make_icon_label("check", "Hiện không có tình huống khẩn cấp nào trên đảo. Vùng trời và vùng biển Trường Sa đang yên bình!", 12, Color(0.56, 0.98, 0.76), Color(0.46, 0.98, 0.72), 16)))
	elif urgent_count_shown == 0 and sar_active_now:
		var sar_note := PanelContainer.new()
		sar_note.add_theme_stylebox_override("panel", _style_card)
		_events_list_vb.add_child(sar_note)
		sar_note.add_child(_wrap_icon_label(UIIcons.make_icon_label("sos", "Các khu vực trên đảo ổn định — toàn đảo đang tập trung xử lý ca Cứu Hộ Biển SOS khẩn cấp ở trên!", 12, Color(1.0, 0.88, 0.56), Color(1.0, 0.54, 0.28), 16)))

	# Section 2: Expanded Civic Petitions (6 IslandCommandManager.civic_tasks)
	var pet_hdr := _wrap_icon_label(UIIcons.make_icon_label("clipboard", "THỈNH NGUYỆN MỞ RỘNG (Tự do chọn Ghim GPS hoặc Bỏ qua)", 13, Color(0.76, 0.92, 0.98), Color(0.76, 0.92, 0.98), 16))
	_events_list_vb.add_child(pet_hdr)

	var pet_shown := 0
	if IslandCommandManager != null:
		for task in IslandCommandManager.civic_tasks:
			var status: String = str(task.get("status", "active"))
			if status == "dismissed":
				continue
			pet_shown += 1
			var tid: String = str(task["id"])
			var tpos: Vector3 = task["pos"]
			var dist_txt := _format_metric_dist(ppos.distance_to(tpos))

			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _style_btn_active if status == "done" else _style_card)
			_events_list_vb.add_child(card)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			card.add_child(row)

			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(info)

			var badge := " · ĐÃ XONG" if status == "done" else (" · Cách %s · %s" % [dist_txt, str(task["reward"])])
			var tcol := Color(0.54, 0.98, 0.68) if status == "done" else Color(1.0, 0.94, 0.54)
			var l1 := _wrap_icon_label(UIIcons.make_icon_label("check" if status == "done" else str(task["icon"]), "%s%s" % [str(task["title"]), badge], 13, tcol, tcol, 16))
			info.add_child(l1)

			var l2 := Label.new()
			l2.text = "Từ: %s — %s" % [str(task["giver"]), str(task["desc"])]
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l2.add_theme_font_size_override("font_size", 12)
			info.add_child(l2)

			if status != "done":
				var b_pin := _make_btn("Ghim GPS", Vector2(106, 42), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
				b_pin.pressed.connect(func() -> void:
					IslandCommandManager.pin_civic_task(tid)
					close_tablet()
				)
				row.add_child(b_pin)

				var b_skip := _make_btn("Bỏ qua", Vector2(78, 42))
				b_skip.pressed.connect(func() -> void: IslandCommandManager.dismiss_civic_task(tid))
				row.add_child(b_skip)

	if pet_shown == 0:
		var emp_p := Label.new()
		emp_p.text = "Đã xử lý hoặc bỏ qua toàn bộ thỉnh nguyện mở rộng."
		emp_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp_p.add_theme_font_size_override("font_size", 12)
		emp_p.add_theme_color_override("font_color", Color(0.72, 0.86, 0.94))
		_events_list_vb.add_child(emp_p)

	_apply_scroll_pass_filters(_events_list_vb)
	if _events_sc != null:
		TouchScrollGuard.refresh_children(_events_sc)


func _is_maritime_sar_active() -> bool:
	var sar_mgr := _get_sar_manager()
	if sar_mgr != null and sar_mgr.has_method("is_mission_active"):
		return bool(sar_mgr.call("is_mission_active"))
	return false


func _is_maritime_sar_waiting_dispatch() -> bool:
	var sar_mgr := _get_sar_manager()
	if sar_mgr != null and sar_mgr.has_method("is_waiting_dispatch"):
		return bool(sar_mgr.call("is_waiting_dispatch"))
	return false


func _build_maritime_sar_events_card(_ppos: Vector3) -> void:
	var sar_mgr := _get_sar_manager()
	var snap: Dictionary = {}
	if sar_mgr != null and sar_mgr.has_method("get_sar_ui_snapshot"):
		var sv: Variant = sar_mgr.call("get_sar_ui_snapshot")
		if sv is Dictionary:
			snap = sv as Dictionary

	var is_active := bool(snap.get("active", false))
	var state_i := int(snap.get("state", 0))
	var completed_n := int(snap.get("completed_count", 0))
	_sar_card_last_state = state_i

	var card := PanelContainer.new()
	card.name = "CardMaritimeSar247"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_approval_urgent_card if is_active else _style_card)
	_events_list_vb.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	if not is_active:
		vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
			"sos",
			"CỨU HỘ BIỂN NGẪU NHIÊN (SAR 24/7)",
			13,
			Color(0.46, 0.96, 1.0),
			Color(1.0, 0.52, 0.24),
			17
		)))
		var idle_lbl := Label.new()
		idle_lbl.text = "Trạng thái: TRỰC SẴN SÀNG 24/7 · Lực lượng EC-225, VN-8618, CSB 8002, CSB 8005 & Xe Cấp Cứu 115 đang ứng trực. Đã cứu hộ thành công: %d ca." % completed_n
		idle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		idle_lbl.add_theme_font_size_override("font_size", 12)
		idle_lbl.add_theme_color_override("font_color", Color(0.84, 0.95, 1.0))
		vb.add_child(idle_lbl)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 8)
		vb.add_child(btn_row)

		var b_trig := _make_btn("Kích hoạt Cứu hộ Biển", Vector2(210, 42), _style_btn_gold, Color(1.0, 0.95, 0.62), "sos", Color(1.0, 0.48, 0.24))
		b_trig.name = "BtnTriggerMaritimeSar"
		b_trig.add_theme_font_size_override("font_size", 12)
		b_trig.pressed.connect(func() -> void:
			var sm := _get_sar_manager()
			if sm != null and sm.has_method("trigger_manual_sar_mission"):
				sm.call("trigger_manual_sar_mission")
				_refresh_events_subpanel()
				if _map_canvas != null:
					_map_canvas.queue_redraw()
		)
		btn_row.add_child(b_trig)
		return

	# Active SOS Mission (either Waiting Dispatch or Rescue/Ambulance In Progress)
	var seq_n := int(snap.get("mission_seq", 1))
	var v_name := str(snap.get("name", "Ngư dân gặp nạn"))
	var vessel_name := str(snap.get("vessel_name", "Tàu cá"))
	var prov := str(snap.get("province", "Biển Đông"))
	var v_cnt := int(snap.get("victim_count", 1))
	var incident := str(snap.get("incident", ""))
	var tgt_xz: Vector2 = snap.get("target_xz", Vector2.ZERO) as Vector2
	var tgt_pos: Vector3 = snap.get("target_pos", Vector3(tgt_xz.x, 0.5, tgt_xz.y)) as Vector3
	var dist_txt := str(snap.get("distance_text", _format_metric_dist(tgt_xz.length())))
	var step_idx := int(snap.get("step_idx", 0))
	var unit_lbl := str(snap.get("rescue_unit_label", ""))

	var hdr_txt := (
		"CỨU HỘ BIỂN NGẪU NHIÊN (SAR 24/7) · SOS #%d CHỜ LỆNH" % seq_n
		if state_i == 1 else
		"CỨU HỘ BIỂN NGẪU NHIÊN (SAR 24/7) · ĐANG CỨU HỘ #%d" % seq_n
	)
	vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"sos",
		hdr_txt,
		13,
		Color(1.0, 0.90, 0.48),
		Color(1.0, 0.34, 0.24),
		17
	)))

	var vic_lbl := Label.new()
	vic_lbl.text = "Ngư dân: %s (%d người · %s · %s) - %s" % [v_name, v_cnt, vessel_name, prov, incident]
	vic_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vic_lbl.add_theme_font_size_override("font_size", 12)
	vic_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	vb.add_child(vic_lbl)

	_sar_card_timer_lbl = Label.new()
	_sar_card_timer_lbl.name = "LblMaritimeSarTelemetry"
	_sar_card_timer_lbl.text = _format_sar_telemetry_line(snap)
	_sar_card_timer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sar_card_timer_lbl.add_theme_font_size_override("font_size", 12)
	_sar_card_timer_lbl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.38))
	vb.add_child(_sar_card_timer_lbl)

	if state_i == 1:
		# Waiting Dispatch: 4 clear force dispatch buttons with ETA + Self-Pilot + Camera
		var opts: Array = []
		if sar_mgr != null and sar_mgr.has_method("get_dispatch_options"):
			var ov: Variant = sar_mgr.call("get_dispatch_options")
			if ov is Array:
				opts = ov as Array

		var grid := GridContainer.new()
		grid.name = "SarDispatchGrid"
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		vb.add_child(grid)

		for item: Variant in opts:
			if not (item is Dictionary):
				continue
			var od := item as Dictionary
			var aid := str(od.get("id", ""))
			var blbl := str(od.get("button_label", aid))
			var is_rdy := bool(od.get("ready", false))
			var eta_s := str(od.get("eta_text", "--:--"))
			var odist := str(od.get("distance_text", dist_txt))
			var rsn := str(od.get("reason", "Bận"))
			var is_heli := (aid == "ec225" or aid == "vn8618")
			var btn_txt := ("%s · %s · ETA %s" % [blbl, odist, eta_s]) if is_rdy else ("%s (%s)" % [blbl, rsn])
			var b_st := _style_btn_compact_cyan if (is_rdy and is_heli) else (_style_btn_compact_emerald if is_rdy else _style_btn_compact)
			var b_ico := "helicopter" if is_heli else "csb"
			var b_tint := Color(0.46, 0.95, 1.0) if is_heli else Color(0.46, 0.98, 0.74)
			var fb := _make_btn(btn_txt, Vector2(0, 44), b_st, Color(0.96, 0.99, 1.0), b_ico, b_tint)
			fb.name = "BtnSarDispatch_%s" % aid
			fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fb.clip_text = true
			fb.add_theme_font_size_override("font_size", 11)
			fb.disabled = not is_rdy
			fb.pressed.connect(func() -> void:
				var sm := _get_sar_manager()
				if sm != null and sm.has_method("dispatch_asset"):
					sm.call("dispatch_asset", aid)
					_refresh_events_subpanel()
					if _map_canvas != null:
						_map_canvas.queue_redraw()
			)
			grid.add_child(fb)

		var extra_hb := HFlowContainer.new()
		extra_hb.add_theme_constant_override("h_separation", 6)
		extra_hb.add_theme_constant_override("v_separation", 6)
		vb.add_child(extra_hb)

		var b_self := _make_btn("Tự lái đi cứu", Vector2(152, 42), _style_btn_gold, Color(1.0, 0.95, 0.62), "gps", Color(1.0, 0.88, 0.40))
		b_self.name = "BtnSarSelfPilot"
		b_self.add_theme_font_size_override("font_size", 12)
		b_self.pressed.connect(func() -> void:
			close_tablet()
			sar_self_pilot_requested.emit(tgt_pos, "SOS CỨU HỘ · %s" % v_name)
		)
		extra_hb.add_child(b_self)

		var b_cam_wait := _make_btn("Camera 360° Theo Dõi", Vector2(180, 42), _style_btn_compact_active, Color(0.95, 0.99, 1.0), "eye", Color(0.46, 0.96, 1.0))
		b_cam_wait.name = "BtnSarTrackCamera"
		b_cam_wait.add_theme_font_size_override("font_size", 12)
		b_cam_wait.pressed.connect(func() -> void:
			close_tablet()
			sar_camera_requested.emit()
		)
		extra_hb.add_child(b_cam_wait)

		var b_map_wait := _make_btn("Xem Trên Hải Đồ", Vector2(148, 42), _style_btn_compact, Color(0.92, 0.98, 1.0), "map", Color(0.45, 0.92, 1.0))
		b_map_wait.add_theme_font_size_override("font_size", 12)
		b_map_wait.pressed.connect(func() -> void:
			select_tab(TAB_MAP)
			if _map_canvas != null:
				_map_canvas.focus_world_pos(tgt_xz, 0.16)
				_map_canvas.queue_redraw()
		)
		extra_hb.add_child(b_map_wait)
	else:
		# In Progress / Ambulance Transfer: 5-step progress bar + live detail + 360 Camera CTA
		_sar_card_detail_lbl = Label.new()
		_sar_card_detail_lbl.name = "LblMaritimeSarDetail"
		var unit_prefix := ("[%s] " % unit_lbl) if not unit_lbl.is_empty() else ""
		_sar_card_detail_lbl.text = "%s%s" % [unit_prefix, str(snap.get("stage_detail", "Đang triển khai cứu hộ..."))]
		_sar_card_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sar_card_detail_lbl.add_theme_font_size_override("font_size", 12)
		_sar_card_detail_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.84))
		vb.add_child(_sar_card_detail_lbl)

		# 5-Step Progress Strip (strictly ASCII arrows ->)
		var step_flow := HFlowContainer.new()
		step_flow.name = "SarFiveStepBar"
		step_flow.add_theme_constant_override("h_separation", 4)
		step_flow.add_theme_constant_override("v_separation", 4)
		vb.add_child(step_flow)

		var step_names: PackedStringArray = PackedStringArray([
			"Tiếp cận",
			"Cẩu/Vớt",
			"Về đảo",
			"Xe Cấp Cứu đón",
			"Nhập Bệnh Viện",
		])
		for si: int in range(step_names.size()):
			var pill := PanelContainer.new()
			var p_st := _style_btn_compact_emerald if si < step_idx else (_style_btn_compact_gold if si == step_idx else _style_chip_off)
			pill.add_theme_stylebox_override("panel", p_st)
			var sl := Label.new()
			sl.text = "%d. %s" % [si + 1, step_names[si]]
			sl.add_theme_font_size_override("font_size", 11)
			sl.add_theme_color_override(
				"font_color",
				Color(0.72, 1.0, 0.80) if si < step_idx else (Color(1.0, 0.96, 0.64) if si == step_idx else Color(0.68, 0.78, 0.86))
			)
			pill.add_child(sl)
			step_flow.add_child(pill)
			if si < step_names.size() - 1:
				var arr := Label.new()
				arr.text = "->"
				arr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				arr.add_theme_font_size_override("font_size", 11)
				arr.add_theme_color_override("font_color", Color(0.68, 0.88, 0.98))
				step_flow.add_child(arr)

		var act_hb := HFlowContainer.new()
		act_hb.add_theme_constant_override("h_separation", 8)
		act_hb.add_theme_constant_override("v_separation", 6)
		vb.add_child(act_hb)

		var b_cam := _make_btn("Camera 360° Theo Dõi", Vector2(204, 44), _style_btn_gold, Color(1.0, 0.96, 0.68), "eye", Color(0.46, 0.96, 1.0))
		b_cam.name = "BtnSarTrackCamera"
		b_cam.add_theme_font_size_override("font_size", 12)
		b_cam.pressed.connect(func() -> void:
			close_tablet()
			sar_camera_requested.emit()
		)
		act_hb.add_child(b_cam)

		var b_map := _make_btn("Xem Trên Hải Đồ", Vector2(154, 44), _style_btn_compact, Color(0.92, 0.98, 1.0), "map", Color(0.45, 0.92, 1.0))
		b_map.add_theme_font_size_override("font_size", 12)
		b_map.pressed.connect(func() -> void:
			select_tab(TAB_MAP)
			if _map_canvas != null:
				_map_canvas.focus_world_pos(tgt_xz, 0.16)
				_map_canvas.queue_redraw()
		)
		act_hb.add_child(b_map)


func _format_meeting_hour_hm(hour_f: float) -> String:
	var wrapped: float = fposmod(hour_f, 24.0)
	var total_min: int = int(roundf(wrapped * 60.0)) % (24 * 60)
	var hh: int = int(total_min / 60)
	var mm: int = total_min % 60
	return "%02d:%02d" % [hh, mm]


func _build_hq_meeting_events_card(_ppos: Vector3) -> void:
	if _events_list_vb == null:
		return
	var mgr: Node = _get_meeting_manager()
	var mstate: Dictionary = {}
	if mgr != null and mgr.has_method("get_meeting_state"):
		var sv: Variant = mgr.call("get_meeting_state")
		if sv is Dictionary:
			mstate = sv as Dictionary
	var dstate: Dictionary = {}
	if mgr != null and mgr.has_method("get_delegation_state"):
		var dv: Variant = mgr.call("get_delegation_state")
		if dv is Dictionary:
			dstate = dv as Dictionary
	var sched_arr: Array = []
	if mgr != null and mgr.has_method("get_upcoming_schedule"):
		var scv: Variant = mgr.call("get_upcoming_schedule", 3)
		if scv is Array:
			sched_arr = scv as Array

	var m_active: bool = bool(mstate.get("active", false))
	var m_remind: bool = bool(mstate.get("reminding", false))
	var d_active: bool = bool(dstate.get("active", false))

	var card := PanelContainer.new()
	card.name = "CardHQMeetingSchedule"
	card.add_theme_stylebox_override("panel", _style_approval_urgent_card if (m_active or d_active) else _style_card)
	_events_list_vb.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var hdr_col: Color = Color(1.0, 0.92, 0.52) if (m_active or d_active) else Color(0.56, 0.94, 1.0)
	vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"hq",
		"LỊCH HỌP SỞ CHỈ HUY & ĐÓN ĐOÀN ĐẤT LIỀN",
		13,
		hdr_col,
		Color(1.0, 0.86, 0.36),
		17
	)))

	# 1. Today's calendar & current meeting state
	var cal_full: String = GameState.get_full_calendar_string() if (GameState != null and GameState.has_method("get_full_calendar_string")) else "Thứ 2, 04/05/2026 (Ngày 1)"
	var is_wknd_ev: bool = bool(GameState.call("is_weekend")) if (GameState != null and GameState.has_method("is_weekend")) else false
	var wknd_ev_tag: String = " (Cuối tuần - Lịch sinh hoạt mở)" if is_wknd_ev else ""
	var time_now: String = GameState.get_time_string() if (GameState != null and GameState.has_method("get_time_string")) else "06:30"
	var today_lbl := Label.new()
	today_lbl.name = "LblHQMeetingToday"
	today_lbl.text = "Hôm nay: %s · %s%s" % [cal_full, time_now, wknd_ev_tag]
	today_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	today_lbl.add_theme_font_size_override("font_size", 12)
	today_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.76) if is_wknd_ev else Color(0.94, 0.98, 1.0))
	vb.add_child(today_lbl)

	var status_lbl := Label.new()
	status_lbl.name = "LblHQMeetingStatus"
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.add_theme_font_size_override("font_size", 12)
	if m_active:
		var m_title: String = str(mstate.get("title", "Họp Sở Chỉ Huy"))
		var sh: String = _format_meeting_hour_hm(float(mstate.get("start_hour", 7.5)))
		var eh: String = _format_meeting_hour_hm(float(mstate.get("end_hour", 8.5)))
		var att_v: Variant = mstate.get("attendees", [])
		var att_n: int = (att_v as Array).size() if att_v is Array else 0
		status_lbl.text = "ĐANG HỌP TẦNG 2: %s (%s - %s) · %d đại biểu đã tập hợp. Ghé ghế Chủ tọa Phòng Họp T2 [E] để chủ trì!" % [m_title, sh, eh, att_n]
		status_lbl.add_theme_color_override("font_color", Color(0.54, 1.0, 0.78))
	elif m_remind:
		var m_short: String = str(mstate.get("short_title", "Họp Giao Ban"))
		var sh2: String = _format_meeting_hour_hm(float(mstate.get("start_hour", 7.5)))
		var eh2: String = _format_meeting_hour_hm(float(mstate.get("end_hour", 8.5)))
		var att_v2: Variant = mstate.get("attendees", [])
		var att_n2: int = (att_v2 as Array).size() if att_v2 is Array else 0
		status_lbl.text = "SẮP ĐẾN GIỜ HỌP: %s (%s - %s) · %d đại biểu đang cơ động về Phòng Họp Tầng 2." % [m_short, sh2, eh2, att_n2]
		status_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	else:
		var tot_done: int = int(mstate.get("meetings_concluded_total", 0))
		status_lbl.text = "Phòng Họp Tầng 2 hiện trống (đã chủ trì %d phiên). Có thể triệu tập họp đột xuất ngay bằng 3 nút bên dưới." % tot_done
		status_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
	vb.add_child(status_lbl)

	# Active tactical buffs from concluded meetings
	var buffs_v: Variant = mstate.get("active_buffs", {})
	var buffs_dict: Dictionary = buffs_v as Dictionary if buffs_v is Dictionary else {}
	var buff_lbl := Label.new()
	buff_lbl.name = "LblHQMeetingBuffs"
	buff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buff_lbl.add_theme_font_size_override("font_size", 11)
	if not buffs_dict.is_empty():
		var buff_parts: PackedStringArray = PackedStringArray()
		for bk_v: Variant in buffs_dict.keys():
			var bv: Variant = buffs_dict[bk_v]
			if bv is Dictionary:
				var bd: Dictionary = bv as Dictionary
				buff_parts.append("%s (đến Ngày %d)" % [str(bd.get("label", bk_v)), int(bd.get("expires_day", 1))])
		buff_lbl.text = "Buff Nghị quyết đang hiệu lực: %s" % " | ".join(buff_parts)
		buff_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.82))
	else:
		buff_lbl.text = "Buff Nghị quyết: Chưa kích hoạt (chủ trì Họp Sở Chỉ Huy Tầng 2 để ban hành chỉ đạo)."
		buff_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.90))
	vb.add_child(buff_lbl)

	if not _meeting_events_feedback.is_empty():
		var fb_lbl := Label.new()
		fb_lbl.name = "LblHQMeetingFeedback"
		fb_lbl.text = _meeting_events_feedback
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb_lbl.add_theme_font_size_override("font_size", 11)
		fb_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46))
		vb.add_child(fb_lbl)

	# 2. GPS & 3 Quick Summon Buttons (HFlowContainer wraps cleanly on 667x375 & 1280x720)
	var btn_flow := HFlowContainer.new()
	btn_flow.name = "HQMeetingActionFlow"
	btn_flow.add_theme_constant_override("h_separation", 6)
	btn_flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(btn_flow)

	var b_gps_hq := _make_btn("Ghim GPS Phòng Họp T2", Vector2(174, 40), _style_btn_gold, Color(1.0, 0.96, 0.70), "gps", Color(1.0, 0.88, 0.36))
	b_gps_hq.name = "BtnGpsHQMeetingRoom"
	b_gps_hq.add_theme_font_size_override("font_size", 11)
	b_gps_hq.pressed.connect(func() -> void:
		if GameState != null and GameState.has_method("set_gps_pin"):
			GameState.set_gps_pin("Phòng Họp T2 · Sở Chỉ Huy", Vector3(0.0, 2.52, -207.2), "hq")
		if _map_canvas != null:
			_map_canvas.queue_redraw()
		close_tablet()
	)
	btn_flow.add_child(b_gps_hq)

	var summon_specs: Array[Dictionary] = [
		{"id": "daily_briefing", "label": "Triệu Tập Giao Ban", "name": "BtnSummonDailyBriefing", "w": 144.0, "style": _style_btn_compact_cyan, "tint": Color(0.46, 0.94, 1.0)},
		{"id": "party_committee", "label": "Đảng Ủy", "name": "BtnSummonPartyCommittee", "w": 96.0, "style": _style_btn_compact_emerald, "tint": Color(0.50, 1.0, 0.76)},
		{"id": "joint_ops_briefing", "label": "Hiệp Đồng", "name": "BtnSummonJointOps", "w": 106.0, "style": _style_btn_compact_gold, "tint": Color(1.0, 0.88, 0.38)},
	]
	for sp: Dictionary in summon_specs:
		var m_id: String = str(sp["id"])
		var b_sum := _make_btn(
			str(sp["label"]),
			Vector2(float(sp["w"]), 40),
			sp["style"] as StyleBoxFlat,
			Color(0.96, 0.99, 1.0),
			"hq",
			sp["tint"] as Color
		)
		b_sum.name = str(sp["name"])
		b_sum.add_theme_font_size_override("font_size", 11)
		b_sum.pressed.connect(func() -> void:
			var mm: Node = _get_meeting_manager()
			if mm != null and mm.has_method("summon_manual_meeting"):
				var res_v: Variant = mm.call("summon_manual_meeting", m_id)
				if res_v is Dictionary:
					var rd: Dictionary = res_v as Dictionary
					_meeting_events_feedback = str(rd.get("toast", ""))
				_refresh_events_subpanel()
		)
		btn_flow.add_child(b_sum)

	# 3. Upcoming 3-day schedule compact box
	if not sched_arr.is_empty():
		var sc_box := PanelContainer.new()
		sc_box.name = "HQUpcomingScheduleBox"
		sc_box.add_theme_stylebox_override("panel", _style_bda_cell)
		vb.add_child(sc_box)
		var sc_vb := VBoxContainer.new()
		sc_vb.add_theme_constant_override("separation", 3)
		sc_box.add_child(sc_vb)

		var sc_hdr := Label.new()
		sc_hdr.text = "LỊCH CÔNG TÁC 3 NGÀY SẮP TỚI"
		sc_hdr.add_theme_font_size_override("font_size", 11)
		sc_hdr.add_theme_color_override("font_color", Color(0.56, 0.92, 1.0))
		sc_vb.add_child(sc_hdr)

		for day_v: Variant in sched_arr:
			if not (day_v is Dictionary):
				continue
			var day_d: Dictionary = day_v as Dictionary
			var day_prefix: String = "Hôm nay · " if bool(day_d.get("is_today", false)) else ""
			var day_short: String = str(day_d.get("display_short", "T2 · 04/05"))
			var evs_v: Variant = day_d.get("events", [])
			var evs: Array = evs_v as Array if evs_v is Array else []
			var parts: PackedStringArray = PackedStringArray()
			for ev_v: Variant in evs:
				if not (ev_v is Dictionary):
					continue
				var ev: Dictionary = ev_v as Dictionary
				var done_tag: String = " [XONG]" if bool(ev.get("done", false)) else ""
				parts.append("%s %s%s" % [str(ev.get("time_label", "")), str(ev.get("short_title", "")), done_tag])
			var line_txt: String = "%s%s: %s" % [
				day_prefix,
				day_short,
				" | ".join(parts) if not parts.is_empty() else "Không có lịch định kỳ (họp đột xuất khi cần)",
			]
			var dl := Label.new()
			dl.text = line_txt
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			dl.add_theme_font_size_override("font_size", 11)
			dl.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0) if bool(day_d.get("is_today", false)) else Color(0.78, 0.88, 0.95))
			sc_vb.add_child(dl)

	# 4. Mainland Delegation status & GPS to Nhà Khách Thủ Đô
	var del_box := PanelContainer.new()
	del_box.name = "MainlandDelegationBox"
	del_box.add_theme_stylebox_override("panel", _style_bda_cell)
	vb.add_child(del_box)
	var del_vb := VBoxContainer.new()
	del_vb.add_theme_constant_override("separation", 5)
	del_box.add_child(del_vb)

	var del_hdr_txt: String = "ĐOÀN CÔNG TÁC ĐẤT LIỀN · ĐANG THĂM ĐẢO" if d_active else "ĐOÀN CÔNG TÁC ĐẤT LIỀN · NHÀ KHÁCH THỦ ĐÔ"
	del_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"home",
		del_hdr_txt,
		12,
		Color(1.0, 0.92, 0.50) if d_active else Color(0.70, 0.92, 1.0),
		Color(1.0, 0.84, 0.36),
		15
	)))

	var del_desc := Label.new()
	del_desc.name = "LblMainlandDelegationStatus"
	del_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	del_desc.add_theme_font_size_override("font_size", 11)
	if d_active:
		del_desc.text = "%s · Trưởng đoàn: %s · Phương tiện: %s.\n%s" % [
			str(dstate.get("title", "Đoàn Công Tác Trung Ương")),
			str(dstate.get("leader_name", "Đ/c Trưởng đoàn")),
			str(dstate.get("transport_label", "Tàu HQ-571 / Chuyên cơ C-295M")),
			str(dstate.get("location_hint", "Phòng Tiếp Khách Tầng 1 · Nhà Khách Thủ Đô")),
		]
		del_desc.add_theme_color_override("font_color", Color(0.62, 1.0, 0.82))
	elif bool(dstate.get("received_today", false)):
		del_desc.text = "Hôm nay đã đón tiếp trọng thị %s (tổng %d đoàn đã đón). Đoàn đang tham quan đảo và nghỉ ngơi tại Nhà Khách Thủ Đô." % [
			str(dstate.get("title", "Đoàn Công Tác Đất Liền")),
			int(dstate.get("total_received", 1)),
		]
		del_desc.add_theme_color_override("font_color", Color(0.74, 0.96, 0.84))
	else:
		del_desc.text = "Chưa có đoàn mới cập đảo. Lịch đón đoàn định kỳ: Thứ 3 & Thứ 6 (08:30 - 16:30) hoặc khi tàu HQ-571 / chuyên cơ C-295M cập đảo."
		del_desc.add_theme_color_override("font_color", Color(0.76, 0.86, 0.94))
	del_vb.add_child(del_desc)

	var del_btn_flow := HFlowContainer.new()
	del_btn_flow.add_theme_constant_override("h_separation", 6)
	del_btn_flow.add_theme_constant_override("v_separation", 4)
	del_vb.add_child(del_btn_flow)

	var b_gps_gh := _make_btn(
		"Ghim GPS Nhà Khách Thủ Đô",
		Vector2(198, 40),
		_style_btn_gold if d_active else _style_btn_compact_cyan,
		Color(1.0, 0.96, 0.72) if d_active else Color(0.92, 0.98, 1.0),
		"gps",
		Color(1.0, 0.88, 0.36) if d_active else Color(0.46, 0.94, 1.0)
	)
	b_gps_gh.name = "BtnGpsGuestHouse"
	b_gps_gh.add_theme_font_size_override("font_size", 11)
	b_gps_gh.pressed.connect(func() -> void:
		if GameState != null and GameState.has_method("set_gps_pin"):
			GameState.set_gps_pin("Nhà Khách Thủ Đô", Vector3(-31.8, 2.65, -172.0), "home")
		if _map_canvas != null:
			_map_canvas.queue_redraw()
		close_tablet()
	)
	del_btn_flow.add_child(b_gps_gh)


func _format_sar_telemetry_line(snap: Dictionary) -> String:
	var tgt_xz: Vector2 = snap.get("target_xz", Vector2.ZERO) as Vector2
	var dist_txt := str(snap.get("distance_text", _format_metric_dist(tgt_xz.length())))
	var wind_kmh := float(snap.get("wind_kmh", 24.0))
	var wind_bft := int(snap.get("wind_beaufort", 4))
	var rem_txt := str(snap.get("remaining_text", "10:00"))
	var exp_note := " (Quá hạn ưu tiên)" if bool(snap.get("priority_expired", false)) else ""
	return "Tọa độ: (%.0f, %.0f) · Cách %s · Gió %.0f km/h (Cấp %d) · Đồng hồ ưu tiên: %s%s" % [
		tgt_xz.x,
		tgt_xz.y,
		dist_txt,
		wind_kmh,
		wind_bft,
		rem_txt,
		exp_note,
	]


func _tick_sar_events_card_1hz() -> void:
	var sar_mgr := _get_sar_manager()
	if sar_mgr == null or not sar_mgr.has_method("get_sar_ui_snapshot"):
		return
	var sv: Variant = sar_mgr.call("get_sar_ui_snapshot")
	if not (sv is Dictionary):
		return
	var snap := sv as Dictionary
	var st_now := int(snap.get("state", 0))
	if st_now != _sar_card_last_state:
		_refresh_events_subpanel()
		return
	if st_now == 0:
		return
	if _sar_card_timer_lbl != null and is_instance_valid(_sar_card_timer_lbl):
		_sar_card_timer_lbl.text = _format_sar_telemetry_line(snap)
	if _sar_card_detail_lbl != null and is_instance_valid(_sar_card_detail_lbl):
		var unit_lbl := str(snap.get("rescue_unit_label", ""))
		var unit_prefix := ("[%s] " % unit_lbl) if not unit_lbl.is_empty() else ""
		_sar_card_detail_lbl.text = "%s%s" % [unit_prefix, str(snap.get("stage_detail", ""))]


func _select_approval_filter(filter_id: String) -> void:
	_approval_filter = filter_id
	_sync_approval_filter_buttons()
	_refresh_approvals_tab()


func _sync_approval_filter_buttons() -> void:
	for fid in _approval_filter_btns.keys():
		var fb := _approval_filter_btns[fid] as Button
		if fb == null:
			continue
		var is_sel := (str(fid) == _approval_filter)
		var st := _style_btn_compact
		if is_sel:
			if str(fid) == "urgent":
				st = _style_btn_compact_danger
			elif str(fid) == "personnel" or str(fid) == "logistics" or str(fid) == "oil_gas":
				st = _style_btn_compact_gold
			elif str(fid) == "military":
				st = _style_btn_compact_cyan
			elif str(fid) == "civic":
				st = _style_btn_compact_emerald
			else:
				st = _style_btn_compact_active
		fb.add_theme_stylebox_override("normal", st)
		fb.add_theme_stylebox_override("hover", st)


func _dossier_matches_filter(d: Dictionary, filter_id: String) -> bool:
	if filter_id == "all":
		return true
	var is_urg := bool(d.get("urgent", false)) or int(d.get("tier", 2)) == 1
	var cat := str(d.get("category", "")).to_lower()
	var did := str(d.get("id", "")).to_lower()
	var meta_v: Variant = d.get("meta")
	var meta: Dictionary = meta_v as Dictionary if meta_v is Dictionary else {}
	var ttype := str(meta.get("track_type", meta.get("ttype", d.get("ttype", "")))).to_upper()
	var is_rig_urgent := (
		did in ["urgent_oil_blowout", "urgent_oil_medevac", "urgent_storm_rig_evac"]
		or (did == "urgent_c4isr" and ttype == "BOGEY-RIG")
	)
	if filter_id == "urgent":
		return is_urg or is_rig_urgent
	match filter_id:
		"personnel":
			return cat == "personnel"
		"logistics":
			return cat in ["logistics", "fishing_lock", "infra"]
		"military":
			return cat in ["c4isr", "defense"] or did in ["urgent_storm_brace_roofs", "urgent_storm_rescue_standby"]
		"civic":
			return cat in ["medevac", "storm", "rescue", "clinic", "berth", "fishing_lock"]
		"oil_gas":
			return cat in ["oil_gas", "offshore_energy", "fso_offload", "rig_emergency"] or is_rig_urgent
	return true


func _resolve_dossier_gps_target(d: Dictionary) -> Dictionary:
	var meta_v: Variant = d.get("meta")
	var meta: Dictionary = meta_v as Dictionary if meta_v is Dictionary else {}
	var did := str(d.get("id", ""))
	var cat := str(d.get("category", "")).to_lower()
	var kind := str(meta.get("kind", cat)).to_lower()
	var ttype := str(meta.get("track_type", meta.get("ttype", d.get("ttype", "")))).to_upper()

	if meta.has("pos") and meta["pos"] is Vector3:
		return {
			"has_pos": true,
			"pos": meta["pos"] as Vector3,
			"label": str(d.get("title", "Mục tiêu công văn")),
			"icon": str(d.get("icon", "gps")),
		}

	if kind == "logistics_dispatch" and IslandCommandManager != null:
		var route_id := str(meta.get("route_id", ""))
		for m: Dictionary in IslandCommandManager.LOGISTICS_MISSIONS:
			if str(m.get("id", "")) == route_id:
				return {
					"has_pos": true,
					"pos": m["pickup_pos"] as Vector3,
					"label": "[XẾP HÀNG] %s" % str(m.get("pickup_name", "Kho Hậu Cần")),
					"icon": "truck",
				}
		return {
			"has_pos": true,
			"pos": Vector3(44.8, 2.52, -124.0),
			"label": "Kho Hậu Cần & Tiếp Tế Trường Sa",
			"icon": "warehouse",
		}

	match did:
		"urgent_medevac":
			return {"has_pos": true, "pos": Vector3(76.0, 2.65, -242.0), "label": "Nhà Ga Hàng Không · MEDEVAC C-295M", "icon": "sos"}
		"urgent_c4isr":
			if ttype == "BOGEY-RIG":
				return {"has_pos": true, "pos": Vector3(220.0, 24.50, 2620.0), "label": "Giàn Khoan ĐẠI HÙNG-TS · Báo Động BOGEY-RIG", "icon": "radar"}
			return {"has_pos": true, "pos": Vector3(-20.0, 2.65, -361.0), "label": "Hầm Chỉ Huy Cảnh Báo Sớm AEW&C (P5)", "icon": "radar"}
		"urgent_oil_blowout":
			return {"has_pos": true, "pos": Vector3(220.0, 24.50, 2620.0), "label": "Giàn Khoan ĐẠI HÙNG-TS · Sự Cố Quá Áp BOP", "icon": "warning"}
		"urgent_oil_medevac":
			return {"has_pos": true, "pos": Vector3(220.0, 24.50, 2620.0), "label": "Giàn Khoan ĐẠI HÙNG-TS · Cấp Cứu Kỹ Sư", "icon": "sos"}
		"urgent_storm_rig_evac":
			return {"has_pos": true, "pos": Vector3(220.0, 24.50, 2620.0), "label": "Giàn Khoan ĐẠI HÙNG-TS · Sơ Tán Bão", "icon": "storm"}
		"urgent_storm_shelter_boats":
			return {"has_pos": true, "pos": Vector3(-174.0, 2.80, -120.2), "label": "Âu Tàu Ngư Dân Tránh Bão", "icon": "storm"}
		"urgent_storm_brace_roofs":
			return {"has_pos": true, "pos": Vector3(-142.0, 2.65, -210.4), "label": "Thị Trấn Trường Sa · Chằng Chống Bão", "icon": "shield"}
		"urgent_storm_rescue_standby":
			return {"has_pos": true, "pos": Vector3(224.0, 2.85, 58.0), "label": "Tàu CSB 8002 · Ứng Trực Cứu Hộ Bão", "icon": "csb"}
		"urgent_offshore_rescue":
			return {"has_pos": true, "pos": Vector3(-480.0, 0.0, 140.0), "label": "Cứu Hộ Tàu Cá QNg-918", "icon": "sos"}

	match kind:
		"lock_ice_fuel", "fishing_lock":
			return {"has_pos": true, "pos": Vector3(-204.0, 2.65, -124.0), "label": "Trạm Đá Lạnh & Dầu Âu Tàu", "icon": "fuel"}
		"berth_clearance", "berth":
			return {"has_pos": true, "pos": Vector3(-174.0, 2.80, -120.2), "label": "Âu Tàu Ngư Dân Trường Sa", "icon": "fish"}
		"b147_drill_recon", "defense":
			return {"has_pos": true, "pos": Vector3(196.0, 2.65, -214.0), "label": "Căn Cứ Lữ Đoàn HQĐB 147", "icon": "radar"}
		"clinic_outreach", "clinic":
			return {"has_pos": true, "pos": Vector3(-134.8, 2.62, -168.0), "label": "Bệnh Viện Quân Dân Y", "icon": "clinic"}
		"infra_maintenance", "infra":
			return {"has_pos": true, "pos": Vector3(216.0, 2.65, -130.6), "label": "Hải Đăng Trường Sa 30m", "icon": "lighthouse"}
		"oil_hq", "oil_gas", "oil_fuel_subsidy_transfer":
			return {"has_pos": true, "pos": Vector3(120.0, 2.40, -215.0), "label": "Trụ Sở Điều Hành Dầu Khí Biển Đông", "icon": "fuel"}
		"oil_rig", "offshore_energy", "rig_emergency", "oil_rig_crew_rotation", "oil_bop_maintenance":
			return {"has_pos": true, "pos": Vector3(220.0, 24.50, 2620.0), "label": "Giàn Khoan ĐẠI HÙNG-TS", "icon": "fuel"}
		"fso_tanker", "fso_offload", "oil_fso_export_clearance":
			return {"has_pos": true, "pos": Vector3(550.0, 0.0, 2710.0), "label": "Tàu FSO Trường Sa-01", "icon": "ship"}

	return {"has_pos": false}


func _update_approval_tab_badge() -> void:
	var sar_wait := _is_maritime_sar_waiting_dispatch()
	var dld := _get_daily_life_director()
	var unread_inbox: int = int(dld.call("get_unread_inbox_count")) if (dld != null and dld.has_method("get_unread_inbox_count")) else 0
	var total_tab_badge := _approval_pending_count + unread_inbox + (1 if sar_wait else 0)
	if _tab_buttons.size() > TAB_MISSIONS:
		var tb := _tab_buttons[TAB_MISSIONS]
		if tb != null:
			if total_tab_badge > 0:
				tb.text = ("N.Vụ (%d)" if _is_ultra_compact else "Nhiệm Vụ (%d)") % total_tab_badge
			else:
				tb.text = "Nhiệm Vụ"
			if not _hide_tab_icons:
				var ico_sz := 12 if (_is_ultra_compact or _is_compact_tabs) else 17
				if _approval_urgent_count > 0 or sar_wait:
					UIIcons.apply_button_icon(tb, "warning", ico_sz, Color(1.0, 0.44, 0.36))
				else:
					UIIcons.apply_button_icon(tb, "clipboard", ico_sz, Color(1.0, 0.76, 0.34))
				tb.add_theme_constant_override("h_separation", 2 if _is_ultra_compact else (3 if _is_compact_tabs else 6))
			else:
				tb.icon = null
	if _btn_missions_mode_approvals != null:
		if not _hide_tab_icons:
			var m_ico_sz := 12 if _is_ultra_compact else 15
			UIIcons.apply_button_icon(
				_btn_missions_mode_approvals,
				"warning" if _approval_urgent_count > 0 else "check",
				m_ico_sz,
				Color(1.0, 0.46, 0.36) if _approval_urgent_count > 0 else Color(1.0, 0.80, 0.34)
			)
		else:
			_btn_missions_mode_approvals.icon = null
	_sync_missions_mode_visuals()
	_update_tab_button_styles()


func _refresh_approvals_tab() -> void:
	if _approvals_list_vb == null:
		return
	_refresh_daily_inbox_section()

	# Sync KPI counters live from IslandCommandManager
	var pending_n := 0
	var urgent_n := 0
	var done_n := 0
	if IslandCommandManager != null:
		if IslandCommandManager.has_method("get_approval_counts"):
			var cnt_v: Variant = IslandCommandManager.call("get_approval_counts")
			if cnt_v is Dictionary:
				var cnt := cnt_v as Dictionary
				pending_n = maxi(0, int(cnt.get("pending", 0)))
				urgent_n = maxi(0, int(cnt.get("urgent", 0)))
		done_n = maxi(0, int(IslandCommandManager.approvals_completed_count))
	_approval_pending_count = pending_n
	_approval_urgent_count = urgent_n
	_update_approval_tab_badge()

	if _lbl_app_pending_val != null:
		_lbl_app_pending_val.text = str(pending_n)
	if _lbl_app_urgent_val != null:
		_lbl_app_urgent_val.text = str(urgent_n)
		_lbl_app_urgent_val.add_theme_color_override(
			"font_color",
			Color(1.0, 0.38, 0.30) if urgent_n > 0 else Color(0.54, 0.94, 0.76)
		)
	if _lbl_app_done_val != null:
		_lbl_app_done_val.text = str(done_n)

	# Rebuild dossier card list cleanly
	for c in _approvals_list_vb.get_children():
		_approvals_list_vb.remove_child(c)
		c.queue_free()

	var all_dossiers: Array[Dictionary] = []
	if IslandCommandManager != null and IslandCommandManager.has_method("get_pending_approvals"):
		all_dossiers = IslandCommandManager.get_pending_approvals()

	var filtered: Array[Dictionary] = []
	# Ensure Tier 1 Urgent dossiers stay strictly pinned at top
	for d in all_dossiers:
		if (bool(d.get("urgent", false)) or int(d.get("tier", 2)) == 1) and _dossier_matches_filter(d, _approval_filter):
			filtered.append(d)
	for d in all_dossiers:
		if not (bool(d.get("urgent", false)) or int(d.get("tier", 2)) == 1) and _dossier_matches_filter(d, _approval_filter):
			filtered.append(d)

	if filtered.is_empty():
		var emp_card := PanelContainer.new()
		emp_card.add_theme_stylebox_override("panel", _style_card)
		_approvals_list_vb.add_child(emp_card)
		var emp_lbl := _wrap_icon_label(UIIcons.make_icon_label(
			"check",
			"Không có công văn chờ duyệt trong nhóm này. Các đơn vị trên Đảo Trường Sa đang duy trì trạng thái trực ban & sinh hoạt ổn định!",
			13,
			Color(0.56, 0.98, 0.76),
			Color(0.46, 0.98, 0.72),
			18
		))
		emp_card.add_child(emp_lbl)
	else:
		var has_urgent_hdr := false
		var has_routine_hdr := false
		for d in filtered:
			var did := str(d.get("id", ""))
			var is_urg := bool(d.get("urgent", false)) or int(d.get("tier", 2)) == 1
			if is_urg and not has_urgent_hdr:
				has_urgent_hdr = true
				var uh := _wrap_icon_label(UIIcons.make_icon_label("warning", "TẦNG 1 · BÁO CÁO KHẨN CẤP (ƯU TIÊN XỬ LÝ NGAY)", 12, Color(1.0, 0.54, 0.38), Color(1.0, 0.42, 0.30), 15))
				_approvals_list_vb.add_child(uh)
			elif not is_urg and not has_routine_hdr:
				has_routine_hdr = true
				var rh := _wrap_icon_label(UIIcons.make_icon_label("clipboard", "TẦNG 2 · CÔNG VĂN ĐIỀU HÀNH THƯỜNG KỲ", 12, Color(0.56, 0.92, 1.0), Color(0.46, 0.88, 1.0), 15))
				_approvals_list_vb.add_child(rh)

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", _style_approval_urgent_card if is_urg else _style_approval_routine_card)
			_approvals_list_vb.add_child(card)

			var cvb := VBoxContainer.new()
			cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cvb.add_theme_constant_override("separation", 5)
			card.add_child(cvb)

			var top_row := HBoxContainer.new()
			top_row.add_theme_constant_override("separation", 6)
			cvb.add_child(top_row)

			var ico_id := str(d.get("icon", "warning" if is_urg else "clipboard"))
			var title_col := Color(1.0, 0.92, 0.62) if is_urg else Color(0.95, 0.99, 1.0)
			var ico_col := Color(1.0, 0.56, 0.34) if is_urg else Color(0.48, 0.92, 1.0)
			var t_box := _wrap_icon_label(UIIcons.make_icon_label(ico_id, str(d.get("title", "Công văn")), 13, title_col, ico_col, 17))
			top_row.add_child(t_box)

			var badge_panel := PanelContainer.new()
			badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			badge_panel.add_theme_stylebox_override("panel", _style_approval_badge_urgent if is_urg else _style_approval_badge_routine)
			top_row.add_child(badge_panel)

			var badge_lbl := Label.new()
			badge_lbl.text = str(d.get("badge", "KHẨN CẤP" if is_urg else "THƯỜNG KỲ"))
			badge_lbl.add_theme_font_size_override("font_size", 10)
			badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84) if is_urg else Color(0.84, 0.96, 1.0))
			badge_panel.add_child(badge_lbl)

			var sender_txt := str(d.get("sender", ""))
			if not sender_txt.is_empty():
				var l_snd := Label.new()
				l_snd.text = "Đơn vị trình: %s" % sender_txt
				l_snd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l_snd.add_theme_font_size_override("font_size", 11)
				l_snd.add_theme_color_override("font_color", Color(1.0, 0.78, 0.64) if is_urg else Color(0.64, 0.88, 0.98))
				cvb.add_child(l_snd)

			var l_sum := Label.new()
			l_sum.text = str(d.get("summary", ""))
			l_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l_sum.add_theme_font_size_override("font_size", 12)
			l_sum.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
			cvb.add_child(l_sum)

			var btn_flow := HFlowContainer.new()
			btn_flow.add_theme_constant_override("h_separation", 6)
			btn_flow.add_theme_constant_override("v_separation", 6)
			cvb.add_child(btn_flow)

			var actions_v: Variant = d.get("actions", [])
			var actions_arr: Array = actions_v as Array if actions_v is Array else []
			var primary_act_id := "approve"
			var primary_lbl := str(d.get("approve_label", "Phê Duyệt"))
			if not actions_arr.is_empty() and actions_arr[0] is Dictionary:
				var a0 := actions_arr[0] as Dictionary
				primary_act_id = str(a0.get("id", "approve"))
				if not str(a0.get("label", "")).is_empty():
					primary_lbl = str(a0.get("label", primary_lbl))

			var is_primary_su30 := (primary_act_id == "scramble_su30")
			var approve_btn_txt := "Xuất Kích Su-30MK2" if is_primary_su30 else ("Phê Duyệt" if primary_lbl == "Phê Duyệt" else ("Phê Duyệt · %s" % primary_lbl))
			var b_app := _make_btn(
				approve_btn_txt,
				Vector2(154 if is_primary_su30 else 142, 42),
				_style_btn_amber_tactical if is_primary_su30 else (_style_btn_gold if is_urg else _style_btn_active),
				Color(1.0, 0.96, 0.76) if (is_urg or is_primary_su30) else Color(0.95, 0.99, 1.0),
				"fighter" if is_primary_su30 else "check",
				Color(1.0, 0.84, 0.36) if is_primary_su30 else Color(0.48, 1.0, 0.72)
			)
			b_app.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var cap_did := did
			var cap_act := primary_act_id
			b_app.pressed.connect(func() -> void:
				_suppress_approvals_signal_refresh = true
				var res: Dictionary = IslandCommandManager.approve_dossier(cap_did, cap_act)
				_suppress_approvals_signal_refresh = false
				var toast_str := str(res.get("toast", ""))
				if _lbl_approvals_feedback != null and not toast_str.is_empty():
					_lbl_approvals_feedback.text = toast_str
					_lbl_approvals_feedback.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78) if bool(res.get("ok", true)) else Color(1.0, 0.64, 0.44))
					_lbl_approvals_feedback.visible = true
				_refresh_approvals_tab()
				_refresh_logistics_card()
				if is_primary_su30:
					_refresh_patrol_subpanel(true)
					_refresh_air_squadron_tab()
					if _map_canvas != null:
						_map_canvas.queue_redraw()
			)
			btn_flow.add_child(b_app)

			var has_self_gps_action := false
			var has_su30_scramble_btn := is_primary_su30
			# Optional secondary tactical actions (skip legacy "reject"/"defer" duplicates — single clean Hoãn button below!)
			if actions_arr.size() > 1:
				for ai in range(1, actions_arr.size()):
					if not (actions_arr[ai] is Dictionary):
						continue
					var a_extra := actions_arr[ai] as Dictionary
					var extra_id := str(a_extra.get("id", ""))
					if extra_id.is_empty() or extra_id in ["reject", "defer"]:
						continue
					var is_self_act := (extra_id == "self")
					var is_su30_act := (extra_id == "scramble_su30")
					if is_self_act:
						has_self_gps_action = true
					if is_su30_act:
						has_su30_scramble_btn = true
					var extra_lbl := "Xuất Kích Su-30MK2" if is_su30_act else str(a_extra.get("label", extra_id))
					var ex_min_sz := Vector2(154, 42) if is_su30_act else (Vector2(142, 42) if is_self_act else Vector2(130, 42))
					var ex_style := _style_btn_amber_tactical if is_su30_act else (_style_btn_gold if is_self_act else _style_btn)
					var ex_col := Color(1.0, 0.96, 0.76) if is_su30_act else (Color(1.0, 0.94, 0.56) if is_self_act else Color(0.94, 0.98, 1.0))
					var ex_ico := "fighter" if is_su30_act else ("gps" if is_self_act else "radar")
					var ex_ico_col := Color(1.0, 0.84, 0.36) if is_su30_act else (Color(1.0, 0.88, 0.40) if is_self_act else Color(0.46, 0.94, 1.0))
					var b_ex := _make_btn(
						extra_lbl,
						ex_min_sz,
						ex_style,
						ex_col,
						ex_ico,
						ex_ico_col
					)
					b_ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					var cap_extra := extra_id
					b_ex.pressed.connect(func() -> void:
						_suppress_approvals_signal_refresh = true
						var res_e: Dictionary = IslandCommandManager.approve_dossier(cap_did, cap_extra)
						_suppress_approvals_signal_refresh = false
						if (is_self_act or is_su30_act) and _map_canvas != null:
							_map_canvas.queue_redraw()
						var t_e := str(res_e.get("toast", ""))
						if _lbl_approvals_feedback != null and not t_e.is_empty():
							_lbl_approvals_feedback.text = t_e
							_lbl_approvals_feedback.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38) if (is_self_act or is_su30_act) else Color(0.56, 0.98, 0.78))
							_lbl_approvals_feedback.visible = true
						_refresh_approvals_tab()
						if is_su30_act:
							_refresh_patrol_subpanel(true)
							_refresh_air_squadron_tab()
					)
					btn_flow.add_child(b_ex)

			# Fallback flag check if urgent_c4isr offers scramble_su30 via boolean meta/field without actions_arr entry
			var d_meta_v: Variant = d.get("meta")
			var d_meta: Dictionary = d_meta_v as Dictionary if d_meta_v is Dictionary else {}
			var offers_su30_flag := (
				did == "urgent_c4isr"
				and not has_su30_scramble_btn
				and (bool(d.get("can_scramble_su30", false)) or bool(d.get("scramble_su30", false)) or bool(d_meta.get("can_scramble_su30", false)) or bool(d_meta.get("scramble_su30", false)))
			)
			if offers_su30_flag:
				var b_su30_flag := _make_btn("Xuất Kích Su-30MK2", Vector2(154, 42), _style_btn_amber_tactical, Color(1.0, 0.96, 0.76), "fighter", Color(1.0, 0.84, 0.36))
				b_su30_flag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				b_su30_flag.pressed.connect(func() -> void:
					_suppress_approvals_signal_refresh = true
					var res_f: Dictionary = IslandCommandManager.approve_dossier(cap_did, "scramble_su30")
					_suppress_approvals_signal_refresh = false
					var t_f := str(res_f.get("toast", ""))
					if _lbl_approvals_feedback != null and not t_f.is_empty():
						_lbl_approvals_feedback.text = t_f
						_lbl_approvals_feedback.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
						_lbl_approvals_feedback.visible = true
					_refresh_approvals_tab()
					_refresh_patrol_subpanel(true)
					_refresh_air_squadron_tab()
					if _map_canvas != null:
						_map_canvas.queue_redraw()
				)
				btn_flow.add_child(b_su30_flag)

			# [Ghim GPS] when dossier resolves to a world coordinate (skip duplicate when explicit "self" GPS action is already shown)
			var gps_info := _resolve_dossier_gps_target(d)
			if not has_self_gps_action and bool(gps_info.get("has_pos", false)):
				var g_pos: Vector3 = gps_info["pos"] as Vector3
				var g_lbl: String = str(gps_info["label"])
				var g_ico: String = str(gps_info["icon"])
				var b_gps := _make_btn("Ghim GPS", Vector2(106, 42), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
				b_gps.pressed.connect(func() -> void:
					if cap_did == "urgent_offshore_rescue":
						_suppress_approvals_signal_refresh = true
						var res_s: Dictionary = IslandCommandManager.approve_dossier("urgent_offshore_rescue", "self")
						_suppress_approvals_signal_refresh = false
						if _map_canvas != null:
							_map_canvas.queue_redraw()
						var t_s := str(res_s.get("toast", ""))
						if _lbl_approvals_feedback != null and not t_s.is_empty():
							_lbl_approvals_feedback.text = t_s
							_lbl_approvals_feedback.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
							_lbl_approvals_feedback.visible = true
						_refresh_approvals_tab()
						return
					GameState.set_gps_pin(g_lbl, g_pos, g_ico)
					if _map_canvas != null:
						_map_canvas.queue_redraw()
					if _lbl_approvals_feedback != null:
						_lbl_approvals_feedback.text = "[GPS] Đã ghim tọa độ: %s (X: %.0f, Z: %.0f)" % [g_lbl, _clean_zero(g_pos.x), _clean_zero(g_pos.z)]
						_lbl_approvals_feedback.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
						_lbl_approvals_feedback.visible = true
				)
				btn_flow.add_child(b_gps)

			# Single clean [Hoãn] / [Hoãn (1 ngày)] defer button (no duplicate reject/defer!)
			var def_lbl := str(d.get("defer_label", "Hoãn"))
			if def_lbl.is_empty():
				def_lbl = "Hoãn"
			var b_def := _make_btn(def_lbl, Vector2(124 if def_lbl.length() > 6 else 86, 42), _style_btn, Color(0.88, 0.94, 0.98), "clock", Color(0.76, 0.88, 0.96))
			b_def.pressed.connect(func() -> void:
				_suppress_approvals_signal_refresh = true
				var res_d: Dictionary = IslandCommandManager.defer_dossier(cap_did)
				_suppress_approvals_signal_refresh = false
				var t_d := str(res_d.get("toast", ""))
				if _lbl_approvals_feedback != null and not t_d.is_empty():
					_lbl_approvals_feedback.text = t_d
					_lbl_approvals_feedback.add_theme_color_override("font_color", Color(0.84, 0.92, 0.98))
					_lbl_approvals_feedback.visible = true
				_refresh_approvals_tab()
			)
			btn_flow.add_child(b_def)

	_apply_scroll_pass_filters(_approvals_list_vb)
	if _approvals_sc != null:
		TouchScrollGuard.refresh_children(_approvals_sc)


func bind_player(player: Node3D) -> void:
	_player_ref = player


func bind_jeep(jeep: Node3D) -> void:
	_jeep_ref = jeep
	if _map_canvas != null:
		_map_canvas._jeep_ref = jeep


func bind_kamaz(truck: Node3D) -> void:
	_kamaz_ref = truck
	if _map_canvas != null:
		_map_canvas._kamaz_ref = truck


func _get_live_kamaz() -> Node3D:
	if _kamaz_ref != null and is_instance_valid(_kamaz_ref):
		if _map_canvas != null and _map_canvas._kamaz_ref != _kamaz_ref:
			_map_canvas._kamaz_ref = _kamaz_ref
		return _kamaz_ref
	if _map_canvas != null:
		var found := _map_canvas._get_live_kamaz()
		if found != null:
			_kamaz_ref = found
			return _kamaz_ref
	var tree := get_tree()
	if tree != null:
		var cur_scene := tree.current_scene
		if cur_scene != null:
			var kn := cur_scene.get_node_or_null("KamAZ65224") as Node3D
			if kn != null and is_instance_valid(kn):
				bind_kamaz(kn)
				return _kamaz_ref
		for v in tree.get_nodes_in_group("interactable_vehicles"):
			if v is Node3D and is_instance_valid(v) and (v is KamAZ65224 or v.name == "KamAZ65224"):
				bind_kamaz(v as Node3D)
				return _kamaz_ref
	return null


func _get_live_jeep() -> Node3D:
	if _jeep_ref != null and is_instance_valid(_jeep_ref):
		if _map_canvas != null and _map_canvas._jeep_ref != _jeep_ref:
			_map_canvas._jeep_ref = _jeep_ref
		return _jeep_ref
	if _map_canvas != null:
		var found := _map_canvas._get_live_jeep()
		if found != null:
			_jeep_ref = found
			return _jeep_ref
	var tree := get_tree()
	if tree != null:
		var cur_scene := tree.current_scene
		if cur_scene != null:
			var jn := cur_scene.get_node_or_null("CommanderJeep") as Node3D
			if jn != null and is_instance_valid(jn):
				bind_jeep(jn)
				return _jeep_ref
		for v in tree.get_nodes_in_group("interactable_vehicles"):
			if v is Node3D and is_instance_valid(v) and (v is CommanderJeep or v.name == "CommanderJeep"):
				bind_jeep(v as Node3D)
				return _jeep_ref
	return null


func open_tablet(tab_idx: int = 0) -> void:
	if GameState.title_screen_open or GameState.cinematic_playing:
		return
	visible = true
	GameState.tablet_open = true
	GameState.release_mouse_capture()
	_navy_refresh_accum = 0.0
	_air_refresh_accum = 0.0
	_atc_refresh_accum = 0.0
	_isl_refresh_accum = 0.0
	_oil_refresh_accum = 0.0
	_patrol_refresh_accum = 0.0
	_ex_refresh_accum = 0.0
	_map_redraw_accum = 0.0
	_urgent_pulse_accum = 0.0
	_sync_approval_counts_from_manager()
	if tab_idx == TAB_MISSIONS and not _explicit_missions_mode_open and _is_maritime_sar_waiting_dispatch():
		_missions_mode = "ops"
		_ops_sar_expanded = true
	select_tab(tab_idx)


func close_tablet() -> void:
	if not visible:
		return
	visible = false
	GameState.tablet_open = false
	_pending_thumb_loads.clear()
	tablet_closed.emit()


func is_tablet_open() -> bool:
	return visible


func _update_tab_button_styles() -> void:
	var use_compact_style := _is_ultra_compact or _is_compact_tabs
	for i in range(_tab_buttons.size()):
		var tb := _tab_buttons[i]
		if tb == null:
			continue
		var is_sel := (i == _active_tab)
		var is_urgent_tab := (i == TAB_MISSIONS and (_approval_urgent_count > 0 or _is_maritime_sar_waiting_dispatch()))
		var st: StyleBoxFlat
		if is_urgent_tab:
			if use_compact_style:
				st = _style_tab_compact_urgent_active if is_sel else _style_tab_compact_urgent
			else:
				st = _style_tab_urgent_active if is_sel else _style_tab_urgent
		elif use_compact_style:
			st = _style_tab_compact_active if is_sel else _style_tab_compact
		else:
			st = _style_btn_active if is_sel else _style_btn
		tb.add_theme_stylebox_override("normal", st)
		tb.add_theme_stylebox_override("hover", st)
		if is_urgent_tab:
			tb.add_theme_color_override("font_color", Color(1.0, 0.90, 0.86))
		elif i == TAB_MISSIONS and _approval_pending_count > 0:
			tb.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
		else:
			tb.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))


func select_tab(idx: int) -> void:
	var prev_tab := _active_tab
	_active_tab = clampi(idx, 0, _tab_pages.size() - 1)
	if _active_tab == TAB_MISSIONS and prev_tab != TAB_MISSIONS and not _explicit_missions_mode_open and _is_maritime_sar_waiting_dispatch():
		_missions_mode = "ops"
		_ops_sar_expanded = true
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
	_update_tab_button_styles()
	match _active_tab:
		TAB_MAP:
			_map_redraw_accum = 0.0
			_map_activity_accum = 0.0
			if _map_canvas != null:
				if _has_live_player_pos:
					_map_canvas.set_live_player_state(_live_player_pos, _live_player_yaw, _active_vessel_info)
				elif _player_ref != null and is_instance_valid(_player_ref):
					_map_canvas.player_pos = _player_ref.global_position
					_map_canvas.player_yaw = _player_ref.rotation.y
				if _jeep_ref != null and is_instance_valid(_jeep_ref):
					_map_canvas._jeep_ref = _jeep_ref
				if _kamaz_ref != null and is_instance_valid(_kamaz_ref):
					_map_canvas._kamaz_ref = _kamaz_ref
				_refresh_map_activity_list()
				if _map_action_card != null and _map_action_card.visible and not _selected_poi.is_empty():
					_refresh_map_action_card(false)
				_map_canvas.queue_redraw()
		TAB_NAVY:
			_navy_refresh_accum = 0.0
			_ex_refresh_accum = 0.0
			_sync_navy_mode_visuals()
			if _navy_mode == "exercise":
				_refresh_exercise_tab()
			else:
				_refresh_navy_fleet_tab()
		TAB_AIR:
			_air_refresh_accum = 0.0
			_atc_refresh_accum = 0.0
			_sync_air_mode_visuals()
			if _air_mode == "atc":
				_refresh_air_atc_panel()
			else:
				_refresh_air_squadron_tab()
		TAB_ISLAND:
			_isl_refresh_accum = 0.0
			_oil_refresh_accum = 0.0
			_sync_island_mode_visuals()
			match _island_mode:
				"oil_gas":
					_refresh_oil_gas_subpage()
				"civic":
					_refresh_civic_tab()
				"personnel":
					_refresh_personnel_tab()
				_:
					_refresh_island_logistics_tab()
		TAB_MISSIONS:
			_ops_refresh_accum = 0.0
			_patrol_refresh_accum = 0.0
			_sync_missions_mode_visuals()
			match _missions_mode:
				"inbox":
					_refresh_approvals_tab()
				"stories":
					_refresh_stories_subpanel()
				_:
					_refresh_ops_subpanel(true)
		TAB_PROFILE:
			_refresh_profile_tab()
		TAB_SETTINGS:
			_refresh_settings_tab()


func _process(delta: float) -> void:
	if not visible:
		return
	# Zero-allocation 10 Hz pulsing red border highlight on Tab 4 (Nhiệm Vụ) whenever urgent_count > 0 or SOS waiting
	if _approval_urgent_count > 0 or _is_maritime_sar_waiting_dispatch():
		_urgent_pulse_accum += delta
		if _urgent_pulse_accum >= 0.10:
			_urgent_pulse_phase = fmod(_urgent_pulse_phase + _urgent_pulse_accum * 4.5, TAU)
			_urgent_pulse_accum = 0.0
			var pulse_t := 0.5 + 0.5 * sin(_urgent_pulse_phase)
			var pulse_col := Color(
				lerpf(0.76, 1.0, pulse_t),
				lerpf(0.16, 0.40, pulse_t),
				lerpf(0.14, 0.24, pulse_t),
				lerpf(0.78, 1.0, pulse_t)
			)
			if _style_tab_urgent != null:
				_style_tab_urgent.border_color = pulse_col
			if _style_tab_urgent_active != null:
				_style_tab_urgent_active.border_color = pulse_col
			if _style_tab_compact_urgent != null:
				_style_tab_compact_urgent.border_color = pulse_col
			if _style_tab_compact_urgent_active != null:
				_style_tab_compact_urgent_active.border_color = pulse_col
	if _active_tab == TAB_MAP and _map_canvas != null:
		if _map_hint_timer > 0.0:
			_map_hint_timer -= delta
			if _map_hint_timer <= 0.0 and _map_hint_pill != null:
				_map_hint_pill.visible = false
		_map_redraw_accum += delta
		if _map_redraw_accum >= 0.10:
			_map_redraw_accum = 0.0
			if not _has_live_player_pos and _player_ref != null and is_instance_valid(_player_ref):
				_map_canvas.player_pos = _player_ref.global_position
				_map_canvas.player_yaw = _player_ref.rotation.y
			if not _map_canvas.follow_unit_id.is_empty():
				var fpos := _map_canvas.get_follow_world_xz()
				if fpos.is_finite():
					_map_canvas.focus_world_pos(fpos)
			_map_canvas.queue_redraw()
		_map_activity_accum += delta
		if _map_activity_accum >= 0.50:
			_map_activity_accum = 0.0
			if _map_drawer_panel != null and _map_drawer_panel.visible and _map_drawer_tab == "activity":
				_refresh_map_activity_list()
			if _map_action_card != null and _map_action_card.visible and not _selected_poi.is_empty():
				var skind := str(_selected_poi.get("kind", ""))
				if skind in ["vessel", "aircraft", "fishing", "c4isr"]:
					_refresh_map_action_card(false)
	elif _active_tab == TAB_NAVY:
		if _navy_mode == "exercise":
			_ex_refresh_accum += delta
			if _ex_refresh_accum >= 0.50:
				_ex_refresh_accum = 0.0
				_refresh_exercise_bda_only()
		else:
			if _navy_tab_dirty:
				_navy_refresh_accum = 0.0
				_refresh_navy_fleet_tab()
			else:
				_navy_refresh_accum += delta
				if _navy_refresh_accum >= 1.0:
					_navy_refresh_accum = 0.0
					_refresh_navy_fleet_tab()
	elif _active_tab == TAB_AIR:
		if _air_mode == "atc":
			_atc_refresh_accum += delta
			if _atc_refresh_accum >= 0.50:
				_atc_refresh_accum = 0.0
				_refresh_air_atc_panel()
		else:
			if _air_tab_dirty:
				_air_refresh_accum = 0.0
				_refresh_air_squadron_tab()
			else:
				_air_refresh_accum += delta
				if _air_refresh_accum >= 1.0:
					_air_refresh_accum = 0.0
					_refresh_air_squadron_tab()
	elif _active_tab == TAB_ISLAND:
		if _island_mode == "logistics":
			if _logistics_card_dirty:
				_isl_refresh_accum = 0.0
				_refresh_island_logistics_tab()
			else:
				_isl_refresh_accum += delta
				if _isl_refresh_accum >= 1.0:
					_isl_refresh_accum = 0.0
					_refresh_island_logistics_tab()
		elif _island_mode == "oil_gas":
			_oil_refresh_accum += delta
			if _oil_refresh_accum >= 1.0:
				_oil_refresh_accum = 0.0
				_refresh_oil_gas_subpage()
		elif _island_mode == "civic" and _civic_tab_dirty:
			_refresh_civic_tab()
	elif _active_tab == TAB_MISSIONS:
		if _missions_mode == "ops":
			if _ops_tab_dirty:
				_ops_refresh_accum = 0.0
				_refresh_ops_subpanel(true)
			else:
				_ops_refresh_accum += delta
				if _ops_refresh_accum >= 0.50:
					_ops_refresh_accum = 0.0
					_sync_ops_active_telemetry_inplace()
					if _ops_patrol_expanded:
						_refresh_patrol_subpanel(false)
			if _events_tab_dirty:
				_sar_events_refresh_accum = 0.0
				_refresh_events_subpanel()
			else:
				_sar_events_refresh_accum += delta
				if _sar_events_refresh_accum >= 1.0:
					_sar_events_refresh_accum = 0.0
					_tick_sar_events_card_1hz()
		elif _missions_mode == "stories" and _stories_tab_dirty:
			_refresh_stories_subpanel()
	elif _active_tab == TAB_PROFILE and not _pending_thumb_loads.is_empty():
		var item: Dictionary = _pending_thumb_loads.pop_front()
		var fpath: String = str(item.get("path", ""))
		var tr = item.get("rect", null)
		if tr != null and is_instance_valid(tr) and not fpath.is_empty():
			if _photo_thumb_cache.has(fpath):
				(tr as TextureRect).texture = _photo_thumb_cache[fpath]
			elif FileAccess.file_exists(fpath):
				var img := Image.load_from_file(fpath)
				if img != null:
					img.resize(176, 99, Image.INTERPOLATE_BILINEAR)
					var tex := ImageTexture.create_from_image(img)
					_photo_thumb_cache[fpath] = tex
					(tr as TextureRect).texture = tex


func _unhandled_key_input(event: InputEvent) -> void:
	if GameState.title_screen_open or GameState.cinematic_playing or InteriorManager.is_transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE and visible:
			close_tablet()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_M or event.keycode == KEY_TAB:
			if visible:
				close_tablet()
				get_viewport().set_input_as_handled()
			elif not GameState.modal_open and not GameState.aircraft_observer_open and not GameState.photo_mode_open and not GameState.minigame_active and not InteriorManager.is_external_uav_pilot_view_active():
				tablet_toggle_requested.emit(0 if event.keycode == KEY_M else 1)
				get_viewport().set_input_as_handled()


func _apply_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, 12.0)
	var safe_w := maxf(320.0, vp_size.x - _safe_root.offset_left + _safe_root.offset_right)
	var safe_h := maxf(220.0, vp_size.y - _safe_root.offset_top + _safe_root.offset_bottom)
	if _frame != null:
		# Strictly clamp TabletFrame within safe_h - 24px (12px safe_root top+bottom) so 1.30x UI scale never clips!
		_frame.offset_left = 4.0
		_frame.offset_top = 0.0
		_frame.offset_right = -4.0
		_frame.offset_bottom = 0.0

	var prev_ultra_compact := _is_ultra_compact
	var ultra_compact := safe_w < 740.0 or safe_h < 340.0
	var compact_tabs := safe_w < 1260.0
	var hide_tab_icons := safe_w < 640.0
	_is_ultra_compact = ultra_compact
	_is_compact_tabs = compact_tabs
	_hide_tab_icons = hide_tab_icons

	if _root_margin != null:
		var mh := 8 if ultra_compact else 14
		var mv := 6 if ultra_compact else 10
		_root_margin.add_theme_constant_override("margin_left", mh)
		_root_margin.add_theme_constant_override("margin_right", mh)
		_root_margin.add_theme_constant_override("margin_top", mv)
		_root_margin.add_theme_constant_override("margin_bottom", mv)
	if _root_vb != null:
		_root_vb.add_theme_constant_override("separation", 5 if ultra_compact else 8)
	if _top_bar != null:
		_top_bar.add_theme_constant_override("separation", 3 if ultra_compact else (4 if compact_tabs else 6))

	# All 7 tabs + Close [X] strictly fit in 1 crisp single row across 560..1259px & >= 1260px (0px clipping / overflow!)
	var ultra_tab_fs := 10 if safe_w < 680.0 else 11
	var compact_tab_fs := 11 if safe_w < 860.0 else 12
	for i in range(mini(_tab_buttons.size(), TAB_DEFS.size())):
		var tb := _tab_buttons[i]
		if tb == null:
			continue
		var td: Dictionary = TAB_DEFS[i]
		if i != TAB_MISSIONS:
			tb.text = str(td["short"]) if compact_tabs else str(td["full"])
		tb.clip_text = compact_tabs
		if ultra_compact:
			tb.custom_minimum_size = Vector2(0, 38)
			tb.add_theme_font_size_override("font_size", ultra_tab_fs)
			if hide_tab_icons:
				tb.icon = null
			else:
				UIIcons.apply_button_icon(tb, str(td["icon"]), 12, td["tint"] as Color)
				tb.add_theme_constant_override("h_separation", 2)
		elif compact_tabs:
			tb.custom_minimum_size = Vector2(0, 44)
			tb.add_theme_font_size_override("font_size", compact_tab_fs)
			UIIcons.apply_button_icon(tb, str(td["icon"]), 12 if safe_w < 860.0 else 14, td["tint"] as Color)
			tb.add_theme_constant_override("h_separation", 3)
		else:
			tb.custom_minimum_size = Vector2(0, 48)
			tb.add_theme_font_size_override("font_size", 13)
			UIIcons.apply_button_icon(tb, str(td["icon"]), 17, td["tint"] as Color)
			tb.add_theme_constant_override("h_separation", 6)
	_update_approval_tab_badge()

	if _btn_close != null:
		if ultra_compact:
			_btn_close.text = ""
			_btn_close.custom_minimum_size = Vector2(38, 38)
			UIIcons.apply_button_icon(_btn_close, "close", 15, Color(1.0, 0.84, 0.80))
			_btn_close.add_theme_stylebox_override("normal", _style_btn_compact_danger)
			_btn_close.add_theme_stylebox_override("hover", _style_btn_compact_danger)
		elif compact_tabs:
			_btn_close.text = "Đóng"
			_btn_close.custom_minimum_size = Vector2(68, 44)
			_btn_close.add_theme_font_size_override("font_size", compact_tab_fs)
			UIIcons.apply_button_icon(_btn_close, "close", 13, Color(1.0, 0.82, 0.78))
			_btn_close.add_theme_stylebox_override("normal", _style_btn_compact_danger)
			_btn_close.add_theme_stylebox_override("hover", _style_btn_compact_danger)
		else:
			_btn_close.text = "Đóng"
			_btn_close.custom_minimum_size = Vector2(90, 48)
			_btn_close.add_theme_font_size_override("font_size", 13)
			UIIcons.apply_button_icon(_btn_close, "close", 17, Color(1.0, 0.82, 0.78))
			_btn_close.add_theme_stylebox_override("normal", _style_btn_danger)
			_btn_close.add_theme_stylebox_override("hover", _style_btn_danger)

	# Responsive Tab 0 Full-Bleed ECDIS floating overlays (iPhone 812x375 & Desktop 1280x720, touch >= 36px)
	_map_last_safe_w = safe_w
	if not _map_drawer_user_toggled and _map_drawer_panel != null:
		_map_drawer_panel.visible = (safe_w >= 900.0)
	var top_fs := 10 if safe_w < 780.0 else (11 if compact_tabs else 12)
	var top_btn_h := 36 if compact_tabs else 38
	if _map_top_hb != null:
		_map_top_hb.add_theme_constant_override("separation", 3 if ultra_compact else (4 if compact_tabs else 5))
	if _btn_map_isl != null:
		_btn_map_isl.text = "TS" if safe_w < 740.0 else "Trường Sa"
	if _btn_map_mainland != null:
		_btn_map_mainland.text = "Đất Liền" if safe_w < 840.0 else "Cảng Đất Liền"
	if _btn_map_arch != null:
		_btn_map_arch.text = "Q.Đảo" if safe_w < 740.0 else "Quần Đảo"
	if _btn_map_dk1 != null:
		_btn_map_dk1.text = "DK1" if safe_w < 740.0 else "DK1/15"
	if _btn_map_rig != null:
		_btn_map_rig.text = "Đ.Hùng" if safe_w < 740.0 else "Đại Hùng"
	for fb in _map_focus_btns:
		if fb != null:
			fb.custom_minimum_size = Vector2(0, top_btn_h)
			fb.add_theme_font_size_override("font_size", top_fs)
	for pid in _map_preset_btns.keys():
		var pb := _map_preset_btns[pid] as Button
		if pb != null:
			pb.custom_minimum_size = Vector2(0, top_btn_h)
			pb.add_theme_font_size_override("font_size", top_fs)
	if _btn_map_layers != null:
		_btn_map_layers.custom_minimum_size = Vector2(0, top_btn_h)
		_btn_map_layers.add_theme_font_size_override("font_size", top_fs)
		if safe_w < 700.0:
			_btn_map_layers.icon = null
		else:
			UIIcons.apply_button_icon(_btn_map_layers, "map", 12 if compact_tabs else 14, Color(0.45, 0.94, 1.0))
	if _btn_map_me != null:
		if safe_w < 700.0:
			_btn_map_me.icon = null
		else:
			UIIcons.apply_button_icon(_btn_map_me, "gps", 12 if compact_tabs else 14, Color(1.0, 0.90, 0.36))
	if _btn_map_zin != null:
		_btn_map_zin.custom_minimum_size = Vector2(36, 36) if ultra_compact else Vector2(40, 38)
	if _btn_map_zout != null:
		_btn_map_zout.custom_minimum_size = Vector2(36, 36) if ultra_compact else Vector2(40, 38)
	for cb in _map_card_btns:
		if cb != null:
			cb.custom_minimum_size = Vector2(0, 36 if ultra_compact else 38)
			cb.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	if _lbl_card_title != null:
		_lbl_card_title.add_theme_font_size_override("font_size", 12 if ultra_compact else 13)
	if _lbl_card_meta != null:
		_lbl_card_meta.add_theme_font_size_override("font_size", 10 if ultra_compact else 11)
	_layout_map_floating_overlays()

	# Responsive Tab 1 Hải Quân (2-col -> 1-col scroll when safe_w < 740) & Tập Trận typography
	_set_navy_tab_single_column(safe_w < 740.0)
	if _navy_hb != null:
		_navy_hb.add_theme_constant_override("separation", 8 if ultra_compact else 12)
	var mode_h := 38 if ultra_compact else 40
	var mode_fs := 11 if ultra_compact else 13
	var mode_ico := 12 if ultra_compact else 15
	if _navy_mode_bar != null:
		_navy_mode_bar.add_theme_constant_override("separation", 4 if ultra_compact else 6)
	if _btn_navy_mode_fleet != null:
		_btn_navy_mode_fleet.text = "Biên Đội" if ultra_compact else "Biên Đội & Tàu"
		_btn_navy_mode_fleet.custom_minimum_size = Vector2(0, mode_h)
		_btn_navy_mode_fleet.add_theme_font_size_override("font_size", mode_fs)
	if _btn_navy_mode_exercise != null:
		_btn_navy_mode_exercise.text = "Tập Trận"
		_btn_navy_mode_exercise.custom_minimum_size = Vector2(0, mode_h)
		_btn_navy_mode_exercise.add_theme_font_size_override("font_size", mode_fs)
	var fc_fs := 11 if ultra_compact else 12
	for fb in _fc_compact_btns:
		if fb != null:
			fb.add_theme_font_size_override("font_size", fc_fs)
	for fid in _ex_force_btns.keys():
		var chip := _ex_force_btns[fid] as Button
		if chip != null:
			chip.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	if _btn_ex_cam != null:
		_btn_ex_cam.add_theme_font_size_override("font_size", 12 if ultra_compact else 14)
	if _btn_ex_stop != null:
		_btn_ex_stop.add_theme_font_size_override("font_size", 12 if ultra_compact else 14)

	# Responsive Tab 2 Không Quân & embedded ATCControlPanelView
	if _air_mode_bar != null:
		_air_mode_bar.add_theme_constant_override("separation", 4 if ultra_compact else 6)
	if _btn_air_mode_squadron != null:
		_btn_air_mode_squadron.text = "Phi Đội" if ultra_compact else "Phi Đội & Bay"
		_btn_air_mode_squadron.custom_minimum_size = Vector2(0, mode_h)
		_btn_air_mode_squadron.add_theme_font_size_override("font_size", mode_fs)
	if _btn_air_mode_atc != null:
		_btn_air_mode_atc.text = "ATC" if ultra_compact else "Điều Phối ATC"
		_btn_air_mode_atc.custom_minimum_size = Vector2(0, mode_h)
		_btn_air_mode_atc.add_theme_font_size_override("font_size", mode_fs)
	if _atc_panel_view != null and is_instance_valid(_atc_panel_view) and _atc_panel_view.has_method("setup"):
		if ultra_compact != prev_ultra_compact:
			_atc_panel_view.call("setup", _get_atc_controller(), _get_c4isr_network(), ultra_compact)

	# Responsive Tab 3 Quản Lý Đảo (4 Sub-Modes + 1-column mobile logistics folding)
	_set_island_tab_single_column(safe_w < 740.0)
	if _isl_hb != null:
		_isl_hb.add_theme_constant_override("separation", 8 if ultra_compact else 12)
	if _island_mode_bar != null:
		_island_mode_bar.add_theme_constant_override("separation", 3 if ultra_compact else 5)
	var isl_fs := 10 if safe_w < 680.0 else (11 if ultra_compact else 12)
	if _btn_isl_mode_logistics != null:
		_btn_isl_mode_logistics.text = "Đảo & Kho" if ultra_compact else "Đảo & Hậu Cần"
		_btn_isl_mode_logistics.custom_minimum_size = Vector2(0, mode_h)
		_btn_isl_mode_logistics.add_theme_font_size_override("font_size", isl_fs)
		if hide_tab_icons:
			_btn_isl_mode_logistics.icon = null
		else:
			UIIcons.apply_button_icon(_btn_isl_mode_logistics, "warehouse", mode_ico, Color(1.0, 0.88, 0.38))
	if _btn_isl_mode_oil != null:
		_btn_isl_mode_oil.text = "Dầu Khí"
		_btn_isl_mode_oil.custom_minimum_size = Vector2(0, mode_h)
		_btn_isl_mode_oil.add_theme_font_size_override("font_size", isl_fs)
		if hide_tab_icons:
			_btn_isl_mode_oil.icon = null
		else:
			UIIcons.apply_button_icon(_btn_isl_mode_oil, "fuel", mode_ico, Color(1.0, 0.66, 0.24))
	if _btn_isl_mode_civic != null:
		_btn_isl_mode_civic.text = "Dân Vận" if ultra_compact else "Dân Vận & Bão"
		_btn_isl_mode_civic.custom_minimum_size = Vector2(0, mode_h)
		_btn_isl_mode_civic.add_theme_font_size_override("font_size", isl_fs)
		if hide_tab_icons:
			_btn_isl_mode_civic.icon = null
		else:
			UIIcons.apply_button_icon(_btn_isl_mode_civic, "heart", mode_ico, Color(0.55, 0.96, 0.78))
	if _btn_isl_mode_personnel != null:
		_sync_personnel_mode_button_count()
		_btn_isl_mode_personnel.custom_minimum_size = Vector2(0, mode_h)
		_btn_isl_mode_personnel.add_theme_font_size_override("font_size", isl_fs)
		if hide_tab_icons:
			_btn_isl_mode_personnel.icon = null
		else:
			UIIcons.apply_button_icon(_btn_isl_mode_personnel, "rank_star", mode_ico, Color(0.98, 0.84, 0.36))
	for rid in _log_route_btns.keys():
		var rb := _log_route_btns[rid] as Button
		if rb != null:
			rb.custom_minimum_size = Vector2(0, 38)
			rb.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	if _oil_kpi_grid != null:
		_oil_kpi_grid.columns = 2 if ultra_compact else 3
	if _oil_wells_grid != null:
		_oil_wells_grid.columns = 2 if ultra_compact else 3
	for puid in _personnel_unit_btns.keys():
		var pub := _personnel_unit_btns[puid] as Button
		if pub != null:
			pub.custom_minimum_size = Vector2(0, 38)
			pub.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)

	# Responsive Tab 4 Nhiệm Vụ (Chiến Dịch 3D | Hòm Thư & Duyệt | 12 Chuỗi Truyện)
	if _missions_mode_bar != null:
		_missions_mode_bar.add_theme_constant_override("separation", 4 if ultra_compact else 6)
	if _btn_missions_mode_patrol != null:
		_btn_missions_mode_patrol.custom_minimum_size = Vector2(0, mode_h)
		_btn_missions_mode_patrol.add_theme_font_size_override("font_size", mode_fs)
	if _btn_missions_mode_approvals != null:
		_btn_missions_mode_approvals.custom_minimum_size = Vector2(0, mode_h)
		_btn_missions_mode_approvals.add_theme_font_size_override("font_size", mode_fs)
	if _btn_missions_mode_events != null:
		_btn_missions_mode_events.custom_minimum_size = Vector2(0, mode_h)
		_btn_missions_mode_events.add_theme_font_size_override("font_size", mode_fs)
	if _ops_catalog_grid != null:
		_ops_catalog_grid.columns = 1 if ultra_compact else 2
	_sync_missions_mode_visuals()
	if _patrol_kpi_grid != null:
		_patrol_kpi_grid.columns = 2 if ultra_compact else 4
	for psid in _patrol_sector_btns.keys():
		var psb := _patrol_sector_btns[psid] as Button
		if psb != null:
			psb.custom_minimum_size = Vector2(0, 38)
			psb.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	for pmid in _patrol_dispatch_btns.keys():
		var pmb := _patrol_dispatch_btns[pmid] as Button
		if pmb != null:
			pmb.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
			pmb.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	for afid in _approval_filter_btns.keys():
		var afb := _approval_filter_btns[afid] as Button
		if afb != null:
			afb.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
			afb.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)


# ==============================================================================
# V15.0.0 TAB 4 (CHIẾN DỊCH 3D | HÒM THƯ & DUYỆT | 12 CHUỖI TRUYỆN) & TAB 5 EXPANSIONS
# ==============================================================================
func _get_daily_life_director() -> Node:
	if _daily_life_ref != null and is_instance_valid(_daily_life_ref):
		return _daily_life_ref
	var n: Node = get_node_or_null("/root/DailyLifeDirector")
	if n != null and is_instance_valid(n):
		_daily_life_ref = n
	return _daily_life_ref


func _get_phys_ops_director() -> Node:
	if _phys_ops_ref != null and is_instance_valid(_phys_ops_ref):
		return _phys_ops_ref
	var n: Node = get_node_or_null("/root/PhysicalOperationsDirector")
	if n != null and is_instance_valid(n):
		_phys_ops_ref = n
	return _phys_ops_ref


func _bind_v15_directors() -> void:
	var dld := _get_daily_life_director()
	if dld != null:
		if dld.has_signal("inbox_updated") and not dld.is_connected("inbox_updated", _on_v15_inbox_updated):
			dld.connect("inbox_updated", _on_v15_inbox_updated)
		if dld.has_signal("story_arc_updated") and not dld.is_connected("story_arc_updated", _on_v15_story_updated):
			dld.connect("story_arc_updated", _on_v15_story_updated)
		if dld.has_signal("family_outing_changed") and not dld.is_connected("family_outing_changed", _on_v15_profile_changed):
			dld.connect("family_outing_changed", _on_v15_profile_changed)
		if dld.has_signal("day_journal_saved") and not dld.is_connected("day_journal_saved", _on_v15_profile_changed):
			dld.connect("day_journal_saved", _on_v15_profile_changed)
		if dld.has_signal("milestone_unlocked") and not dld.is_connected("milestone_unlocked", _on_v15_profile_changed):
			dld.connect("milestone_unlocked", _on_v15_profile_changed)
		if dld.has_signal("command_log_added") and not dld.is_connected("command_log_added", _on_v15_command_log_added):
			dld.connect("command_log_added", _on_v15_command_log_added)
	var po := _get_phys_ops_director()
	if po != null:
		if po.has_signal("operation_started") and not po.is_connected("operation_started", _on_v15_op_changed):
			po.connect("operation_started", _on_v15_op_changed)
		if po.has_signal("operation_stage_changed") and not po.is_connected("operation_stage_changed", _on_v15_op_changed):
			po.connect("operation_stage_changed", _on_v15_op_changed)
		if po.has_signal("operation_progress_updated") and not po.is_connected("operation_progress_updated", _on_v15_op_progress):
			po.connect("operation_progress_updated", _on_v15_op_progress)
		if po.has_signal("operation_completed") and not po.is_connected("operation_completed", _on_v15_op_finished):
			po.connect("operation_completed", _on_v15_op_finished)
		if po.has_signal("operation_cancelled") and not po.is_connected("operation_cancelled", _on_v15_op_cancelled):
			po.connect("operation_cancelled", _on_v15_op_cancelled)


func _unbind_v15_directors() -> void:
	var dld: Node = _daily_life_ref if (_daily_life_ref != null and is_instance_valid(_daily_life_ref)) else get_node_or_null("/root/DailyLifeDirector")
	if dld != null and is_instance_valid(dld):
		if dld.has_signal("inbox_updated") and dld.is_connected("inbox_updated", _on_v15_inbox_updated):
			dld.disconnect("inbox_updated", _on_v15_inbox_updated)
		if dld.has_signal("story_arc_updated") and dld.is_connected("story_arc_updated", _on_v15_story_updated):
			dld.disconnect("story_arc_updated", _on_v15_story_updated)
		if dld.has_signal("family_outing_changed") and dld.is_connected("family_outing_changed", _on_v15_profile_changed):
			dld.disconnect("family_outing_changed", _on_v15_profile_changed)
		if dld.has_signal("day_journal_saved") and dld.is_connected("day_journal_saved", _on_v15_profile_changed):
			dld.disconnect("day_journal_saved", _on_v15_profile_changed)
		if dld.has_signal("milestone_unlocked") and dld.is_connected("milestone_unlocked", _on_v15_profile_changed):
			dld.disconnect("milestone_unlocked", _on_v15_profile_changed)
		if dld.has_signal("command_log_added") and dld.is_connected("command_log_added", _on_v15_command_log_added):
			dld.disconnect("command_log_added", _on_v15_command_log_added)
	var po: Node = _phys_ops_ref if (_phys_ops_ref != null and is_instance_valid(_phys_ops_ref)) else get_node_or_null("/root/PhysicalOperationsDirector")
	if po != null and is_instance_valid(po):
		if po.has_signal("operation_started") and po.is_connected("operation_started", _on_v15_op_changed):
			po.disconnect("operation_started", _on_v15_op_changed)
		if po.has_signal("operation_stage_changed") and po.is_connected("operation_stage_changed", _on_v15_op_changed):
			po.disconnect("operation_stage_changed", _on_v15_op_changed)
		if po.has_signal("operation_progress_updated") and po.is_connected("operation_progress_updated", _on_v15_op_progress):
			po.disconnect("operation_progress_updated", _on_v15_op_progress)
		if po.has_signal("operation_completed") and po.is_connected("operation_completed", _on_v15_op_finished):
			po.disconnect("operation_completed", _on_v15_op_finished)
		if po.has_signal("operation_cancelled") and po.is_connected("operation_cancelled", _on_v15_op_cancelled):
			po.disconnect("operation_cancelled", _on_v15_op_cancelled)


func _on_v15_inbox_updated() -> void:
	_update_approval_tab_badge()
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "inbox":
		_refresh_daily_inbox_section()


func _on_v15_story_updated(_arc_id: String, _state: Dictionary) -> void:
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "stories":
		_refresh_stories_subpanel()
	else:
		_stories_tab_dirty = true


func _on_v15_profile_changed(_arg: Variant = null) -> void:
	if visible and _active_tab == TAB_PROFILE:
		_refresh_profile_tab()


func _on_v15_command_log_added(_entry: Dictionary) -> void:
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops":
		_refresh_quiet_command_log()
	else:
		_ops_tab_dirty = true


func _on_v15_op_changed(_op_id: String, _stage: int, _info: Dictionary) -> void:
	_sync_missions_mode_visuals()
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops":
		_refresh_ops_subpanel(true)
	else:
		_ops_tab_dirty = true


func _on_v15_op_progress(_op_id: String, progress_pct: float, status_text: String) -> void:
	if not visible or _active_tab != TAB_MISSIONS or _missions_mode != "ops":
		return
	if _ops_active_progress_bar != null and is_instance_valid(_ops_active_progress_bar):
		_ops_active_progress_bar.value = clampf(progress_pct, 0.0, 100.0)
	if _ops_active_status_lbl != null and is_instance_valid(_ops_active_status_lbl) and not status_text.is_empty():
		_ops_active_status_lbl.text = "%s (%.0f%%)" % [status_text, clampf(progress_pct, 0.0, 100.0)]


func _on_v15_op_finished(_op_id: String, _result: Dictionary) -> void:
	_sync_missions_mode_visuals()
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops":
		_refresh_ops_subpanel(true)
	else:
		_ops_tab_dirty = true
	if visible and _active_tab == TAB_PROFILE:
		_refresh_profile_tab()


func _on_v15_op_cancelled(_op_id: String) -> void:
	_sync_missions_mode_visuals()
	if visible and _active_tab == TAB_MISSIONS and _missions_mode == "ops":
		_refresh_ops_subpanel(true)
	else:
		_ops_tab_dirty = true


func _icon_for_op_category(cat: String) -> String:
	match cat.strip_edges().to_lower():
		"combat":
			return "fighter"
		"maritime":
			return "csb"
		"rescue":
			return "sos"
		"oil_gas":
			return "oil_rig"
		"aviation":
			return "plane"
		"civic":
			return "heart"
		"garrison":
			return "shield"
		_:
			return "patrol"


func _build_ops_subpanel(parent: Control) -> void:
	_ops_sc = ScrollContainer.new()
	_ops_sc.name = "TabOpsScroll"
	_ops_sc.scroll_deadzone = 18
	_ops_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ops_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(_ops_sc)

	_ops_vb = VBoxContainer.new()
	_ops_vb.name = "TabOpsVBox"
	_ops_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_vb.add_theme_constant_override("separation", 8)
	_ops_sc.add_child(_ops_vb)

	# 1. Top Card: Active 3D Operation
	var active_card := PanelContainer.new()
	active_card.name = "CardActivePhysicalOp"
	active_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	active_card.add_theme_stylebox_override("panel", _style_approval_routine_card)
	_ops_vb.add_child(active_card)

	_ops_active_card_vb = VBoxContainer.new()
	_ops_active_card_vb.name = "ActivePhysicalOpVBox"
	_ops_active_card_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_active_card_vb.add_theme_constant_override("separation", 6)
	active_card.add_child(_ops_active_card_vb)

	_ops_feedback_lbl = Label.new()
	_ops_feedback_lbl.name = "LblOpsFeedback"
	_ops_feedback_lbl.visible = false
	_ops_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ops_feedback_lbl.add_theme_font_size_override("font_size", 12)
	_ops_feedback_lbl.add_theme_color_override("font_color", Color(0.56, 0.98, 0.78))
	_ops_vb.add_child(_ops_feedback_lbl)

	# 2. Middle Section: 12 Physical 3D Operations Catalog
	var cat_card := PanelContainer.new()
	cat_card.name = "CardPhysicalOpsCatalog"
	cat_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_card.add_theme_stylebox_override("panel", _style_card)
	_ops_vb.add_child(cat_card)

	var cat_vb := VBoxContainer.new()
	cat_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cat_vb.add_theme_constant_override("separation", 6)
	cat_card.add_child(cat_vb)

	cat_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"patrol",
		"12 CHIẾN DỊCH THỰC ĐỊA 3D TRƯỜNG SA (4 Giai Đoạn Thực Địa + Camera 360)",
		13,
		Color(1.0, 0.90, 0.42),
		Color(0.42, 0.94, 1.0),
		17
	)))

	_ops_catalog_grid = GridContainer.new()
	_ops_catalog_grid.name = "PhysicalOpsCatalogGrid"
	_ops_catalog_grid.columns = 1 if _is_ultra_compact else 2
	_ops_catalog_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_catalog_grid.add_theme_constant_override("h_separation", 8)
	_ops_catalog_grid.add_theme_constant_override("v_separation", 6)
	cat_vb.add_child(_ops_catalog_grid)

	# 3. Preserved v14 Quick Operations Strip (Patrol, LiveFire, SAR 24/7, HQ Floor 2 Meeting)
	var legacy_card := PanelContainer.new()
	legacy_card.name = "CardLegacyOpsQuickBar"
	legacy_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legacy_card.add_theme_stylebox_override("panel", _style_card)
	_ops_vb.add_child(legacy_card)

	var lvb := VBoxContainer.new()
	lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lvb.add_theme_constant_override("separation", 6)
	legacy_card.add_child(lvb)

	lvb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"radar",
		"ĐIỀU PHỐI TUẦN TRA, TẬP TRẬN BDA, CỨU HỘ SAR 24/7 & HỌP SỞ CHỈ HUY TẦNG 2",
		12,
		Color(0.68, 0.94, 1.0),
		Color(0.46, 0.94, 1.0),
		15
	)))

	var qflow := HFlowContainer.new()
	qflow.add_theme_constant_override("h_separation", 6)
	qflow.add_theme_constant_override("v_separation", 6)
	lvb.add_child(qflow)

	var b_livefire := _make_btn("Mở Tập Trận Bắn Đạn Thật", Vector2(182, 40), _style_btn_compact_gold, Color(1.0, 0.95, 0.64), "missile", Color(1.0, 0.62, 0.28))
	b_livefire.add_theme_font_size_override("font_size", 12)
	b_livefire.pressed.connect(func() -> void:
		set_navy_mode("exercise")
		select_tab(TAB_NAVY)
	)
	qflow.add_child(b_livefire)

	_ops_patrol_toggle_btn = _make_btn("Bảng Tuần Tra Không - Hải Quân", Vector2(214, 40), _style_btn_compact_cyan, Color(0.92, 0.99, 1.0), "fighter", Color(0.42, 0.94, 1.0))
	_ops_patrol_toggle_btn.add_theme_font_size_override("font_size", 12)
	_ops_patrol_toggle_btn.pressed.connect(func() -> void:
		_ops_patrol_expanded = not _ops_patrol_expanded
		if _ops_patrol_host != null:
			_ops_patrol_host.visible = _ops_patrol_expanded
		if _ops_patrol_expanded:
			_refresh_patrol_subpanel(true)
		if _ops_sc != null:
			TouchScrollGuard.refresh_children(_ops_sc)
	)
	qflow.add_child(_ops_patrol_toggle_btn)

	_ops_sar_toggle_btn = _make_btn("SAR 24/7 & Lịch Họp Tầng 2", Vector2(190, 40), _style_btn_compact_emerald, Color(0.92, 1.0, 0.94), "sos", Color(1.0, 0.54, 0.28))
	_ops_sar_toggle_btn.add_theme_font_size_override("font_size", 12)
	_ops_sar_toggle_btn.pressed.connect(func() -> void:
		_ops_sar_expanded = not _ops_sar_expanded
		if _events_list_vb != null:
			_events_list_vb.visible = _ops_sar_expanded
		if _ops_sar_expanded:
			_refresh_events_subpanel()
		if _ops_sc != null:
			TouchScrollGuard.refresh_children(_ops_sc)
	)
	qflow.add_child(_ops_sar_toggle_btn)

	# Embedded Patrol Board (no nested ScrollContainer!)
	_ops_patrol_host = PanelContainer.new()
	_ops_patrol_host.name = "EmbeddedPatrolHost"
	_ops_patrol_host.visible = _ops_patrol_expanded
	_ops_patrol_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_patrol_host.add_theme_stylebox_override("panel", _style_bda_cell)
	_ops_vb.add_child(_ops_patrol_host)
	_patrol_panel = _ops_patrol_host
	_build_patrol_subpanel(_ops_patrol_host, _ops_sc)

	# Embedded SAR 24/7 + HQ Floor 2 Meeting + Civic Petitions (shares _ops_sc!)
	_build_events_subpanel(_ops_vb, _ops_sc)
	if _events_list_vb != null:
		_events_list_vb.visible = _ops_sar_expanded

	# 4. Bottom Compact Card: Nhật Ký Tác Chiến Yên Tĩnh (15 lines from DailyLifeDirector)
	var log_card := PanelContainer.new()
	log_card.name = "CardQuietCommandLog"
	log_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_card.add_theme_stylebox_override("panel", _style_card)
	_ops_vb.add_child(log_card)

	var log_outer := VBoxContainer.new()
	log_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_outer.add_theme_constant_override("separation", 5)
	log_card.add_child(log_outer)

	log_outer.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"clipboard",
		"NHẬT KÝ TÁC CHIẾN YÊN TĨNH (15 Dòng Gần Nhất)",
		12,
		Color(0.86, 0.94, 1.0),
		Color(0.46, 0.94, 1.0),
		15
	)))

	_ops_log_vb = VBoxContainer.new()
	_ops_log_vb.name = "QuietCommandLogList"
	_ops_log_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ops_log_vb.add_theme_constant_override("separation", 3)
	log_outer.add_child(_ops_log_vb)

	_apply_scroll_pass_filters(_ops_vb)
	TouchScrollGuard.install(_ops_sc)
	TouchScrollGuard.refresh_children(_ops_sc)


func _refresh_ops_subpanel(force_rebuild: bool = false) -> void:
	if _ops_vb == null:
		return
	if not visible or _active_tab != TAB_MISSIONS or _missions_mode != "ops":
		_ops_tab_dirty = true
		return
	_ops_tab_dirty = false
	_refresh_active_op_card()
	if force_rebuild:
		_refresh_ops_catalog()
	if _ops_patrol_host != null:
		_ops_patrol_host.visible = _ops_patrol_expanded
	if _ops_patrol_expanded:
		_refresh_patrol_subpanel(force_rebuild)
	if _events_list_vb != null:
		_events_list_vb.visible = _ops_sar_expanded or _is_maritime_sar_active()
		if _events_list_vb.visible:
			_refresh_events_subpanel()
	_refresh_quiet_command_log()
	var dld := _get_daily_life_director()
	if dld != null and dld.has_method("mark_command_log_read"):
		dld.call("mark_command_log_read")
	_apply_scroll_pass_filters(_ops_vb)
	if _ops_sc != null:
		TouchScrollGuard.refresh_children(_ops_sc)


func _sync_ops_active_telemetry_inplace() -> void:
	var po := _get_phys_ops_director()
	if po == null or not po.has_method("get_active_operation"):
		return
	var act_v: Variant = po.call("get_active_operation")
	if not (act_v is Dictionary):
		return
	var act: Dictionary = act_v as Dictionary
	if not bool(act.get("active", false)):
		return
	var pct: float = clampf(float(act.get("progress_pct", 0.0)), 0.0, 100.0)
	var st_txt: String = str(act.get("status_text", ""))
	if _ops_active_progress_bar != null and is_instance_valid(_ops_active_progress_bar):
		_ops_active_progress_bar.value = pct
	if _ops_active_status_lbl != null and is_instance_valid(_ops_active_status_lbl):
		_ops_active_status_lbl.text = "%s (%.0f%%)" % [st_txt, pct]


func _refresh_active_op_card() -> void:
	if _ops_active_card_vb == null:
		return
	_ops_active_progress_bar = null
	_ops_active_status_lbl = null
	for c in _ops_active_card_vb.get_children():
		_ops_active_card_vb.remove_child(c)
		c.queue_free()

	var po := _get_phys_ops_director()
	var act: Dictionary = {}
	var total_done: int = 0
	if po != null:
		if po.has_method("get_active_operation"):
			var av: Variant = po.call("get_active_operation")
			if av is Dictionary:
				act = av as Dictionary
		if po.has_method("get_completed_count"):
			total_done = int(po.call("get_completed_count", ""))

	var is_act: bool = bool(act.get("active", false))
	if not is_act:
		_ops_active_card_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
			"shield",
			"CHIẾN DỊCH 3D ĐANG CHẠY: CHƯA TRIỂN KHAI (Đã hoàn thành: %d chiến dịch)" % total_done,
			13,
			Color(0.56, 0.96, 0.84),
			Color(0.46, 0.96, 1.0),
			17
		)))
		var idle_l := Label.new()
		idle_l.text = "Chọn 1 trong 12 Chiến Dịch Thực Địa 3D bên dưới để phê duyệt phương án, điều lực lượng xuất kích thực địa và quan sát trực tiếp bằng Camera Hiện Trường 360 độ."
		idle_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		idle_l.add_theme_font_size_override("font_size", 12)
		idle_l.add_theme_color_override("font_color", Color(0.84, 0.94, 0.98))
		_ops_active_card_vb.add_child(idle_l)
		return

	var op_title: String = str(act.get("title", "Chiến Dịch 3D"))
	var stage_i: int = int(act.get("stage", 1))
	var pct: float = clampf(float(act.get("progress_pct", 0.0)), 0.0, 100.0)
	var status_txt: String = str(act.get("status_text", "Đang triển khai..."))
	var forces_txt: String = str(act.get("forces_text", ""))
	var loc_lbl: String = str(act.get("location_label", op_title))
	var loc_v: Variant = act.get("location_pos", Vector3.ZERO)
	var loc_pos: Vector3 = loc_v as Vector3 if loc_v is Vector3 else Vector3.ZERO
	var supports_manual: bool = false
	if po != null and po.has_method("get_operation_spec"):
		var sp_v: Variant = po.call("get_operation_spec", str(act.get("op_id", "")))
		if sp_v is Dictionary:
			supports_manual = bool((sp_v as Dictionary).get("supports_manual", false))

	_ops_active_card_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		_icon_for_op_category(str(act.get("category", ""))),
		"ĐANG TRIỂN KHAI: %s" % op_title.to_upper(),
		13,
		Color(1.0, 0.92, 0.48),
		Color(1.0, 0.84, 0.34),
		17
	)))

	# 4-Stage Progress Bar (strictly ASCII ->, HFlowContainer wraps cleanly on 667x375!)
	var stage_flow := HFlowContainer.new()
	stage_flow.name = "PhysicalOpFourStageBar"
	stage_flow.add_theme_constant_override("h_separation", 4)
	stage_flow.add_theme_constant_override("v_separation", 4)
	_ops_active_card_vb.add_child(stage_flow)

	var stage_names: PackedStringArray = PackedStringArray([
		"1. Kế hoạch",
		"2. Xuất kích",
		"3. Thực địa 3D",
		"4. Tổng kết",
	])
	for si: int in range(stage_names.size()):
		var st_num: int = si + 1
		var pill := PanelContainer.new()
		var pst := _style_btn_compact_emerald if st_num < stage_i else (_style_btn_compact_gold if st_num == stage_i else _style_chip_off)
		pill.add_theme_stylebox_override("panel", pst)
		var sl := Label.new()
		sl.text = stage_names[si]
		sl.add_theme_font_size_override("font_size", 11)
		sl.add_theme_color_override(
			"font_color",
			Color(0.72, 1.0, 0.80) if st_num < stage_i else (Color(1.0, 0.96, 0.64) if st_num == stage_i else Color(0.68, 0.78, 0.86))
		)
		pill.add_child(sl)
		stage_flow.add_child(pill)
		if si < stage_names.size() - 1:
			var arr := Label.new()
			arr.text = "->"
			arr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			arr.add_theme_font_size_override("font_size", 11)
			arr.add_theme_color_override("font_color", Color(0.68, 0.88, 0.98))
			stage_flow.add_child(arr)

	_ops_active_progress_bar = ProgressBar.new()
	_ops_active_progress_bar.min_value = 0.0
	_ops_active_progress_bar.max_value = 100.0
	_ops_active_progress_bar.value = pct
	_ops_active_progress_bar.show_percentage = false
	_ops_active_progress_bar.custom_minimum_size = Vector2(0, 12)
	_ops_active_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _style_stock_bar_bg != null:
		_ops_active_progress_bar.add_theme_stylebox_override("background", _style_stock_bar_bg)
	if _style_stock_bar_fill_ok != null:
		_ops_active_progress_bar.add_theme_stylebox_override("fill", _style_stock_bar_fill_ok)
	_ops_active_card_vb.add_child(_ops_active_progress_bar)

	_ops_active_status_lbl = Label.new()
	_ops_active_status_lbl.text = "%s (%.0f%%)" % [status_txt, pct]
	_ops_active_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ops_active_status_lbl.add_theme_font_size_override("font_size", 12)
	_ops_active_status_lbl.add_theme_color_override("font_color", Color(0.66, 0.98, 0.88))
	_ops_active_card_vb.add_child(_ops_active_status_lbl)

	if not forces_txt.is_empty():
		var lf := Label.new()
		lf.text = "Lực lượng: %s | Khu vực: %s" % [forces_txt, loc_lbl]
		lf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lf.add_theme_font_size_override("font_size", 11)
		lf.add_theme_color_override("font_color", Color(0.80, 0.92, 0.98))
		_ops_active_card_vb.add_child(lf)

	var act_row := HFlowContainer.new()
	act_row.add_theme_constant_override("h_separation", 6)
	act_row.add_theme_constant_override("v_separation", 6)
	_ops_active_card_vb.add_child(act_row)

	if stage_i == 1:
		var b_app := _make_btn("Duyệt Kế Hoạch", Vector2(150, 42), _style_btn_gold, Color(1.0, 0.96, 0.70), "check", Color(0.52, 1.0, 0.76))
		b_app.name = "BtnApprovePhysicalOp"
		b_app.add_theme_font_size_override("font_size", 12)
		b_app.pressed.connect(func() -> void:
			var p2 := _get_phys_ops_director()
			if p2 != null and p2.has_method("approve_active_operation"):
				p2.call("approve_active_operation", "command")
				_refresh_ops_subpanel(true)
		)
		act_row.add_child(b_app)

		if supports_manual:
			var b_man := _make_btn("Duyệt (Tự Lái)", Vector2(138, 42), _style_btn_compact_cyan, Color(0.92, 0.99, 1.0), "play", Color(0.46, 0.96, 1.0))
			b_man.add_theme_font_size_override("font_size", 12)
			b_man.pressed.connect(func() -> void:
				var p3 := _get_phys_ops_director()
				if p3 != null and p3.has_method("approve_active_operation"):
					p3.call("approve_active_operation", "manual")
					_refresh_ops_subpanel(true)
			)
			act_row.add_child(b_man)
	elif stage_i == 2 or stage_i == 3:
		var b_cam := _make_btn("Xem Camera Hiện Trường", Vector2(196, 42), _style_btn_gold, Color(1.0, 0.96, 0.70), "eye", Color(0.46, 0.96, 1.0))
		b_cam.name = "BtnViewFieldOpCamera"
		b_cam.add_theme_font_size_override("font_size", 12)
		b_cam.pressed.connect(func() -> void:
			close_tablet()
			field_camera_requested.emit()
		)
		act_row.add_child(b_cam)

	var cap_loc_lbl: String = loc_lbl
	var cap_loc_pos: Vector3 = loc_pos
	var b_gps := _make_btn("Ghim GPS", Vector2(108, 42), _style_btn_compact_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.38))
	b_gps.add_theme_font_size_override("font_size", 12)
	b_gps.pressed.connect(func() -> void:
		if GameState != null and GameState.has_method("set_gps_pin"):
			GameState.set_gps_pin(cap_loc_lbl, cap_loc_pos, "patrol")
		if _map_canvas != null:
			_map_canvas.queue_redraw()
		close_tablet()
	)
	act_row.add_child(b_gps)

	var b_cancel := _make_btn("Hủy", Vector2(82, 42), _style_btn_compact_danger, Color(1.0, 0.88, 0.84), "close", Color(1.0, 0.62, 0.56))
	b_cancel.add_theme_font_size_override("font_size", 12)
	b_cancel.pressed.connect(func() -> void:
		var p4 := _get_phys_ops_director()
		if p4 != null and p4.has_method("cancel_active_operation"):
			p4.call("cancel_active_operation", "Chỉ Huy Trưởng hủy chiến dịch")
			_refresh_ops_subpanel(true)
	)
	act_row.add_child(b_cancel)


func _refresh_ops_catalog() -> void:
	if _ops_catalog_grid == null:
		return
	for c in _ops_catalog_grid.get_children():
		_ops_catalog_grid.remove_child(c)
		c.queue_free()

	var po := _get_phys_ops_director()
	if po == null or not po.has_method("get_operation_catalog"):
		var no_l := Label.new()
		no_l.text = "Đang kết nối trung tâm điều hành 12 Chiến Dịch 3D..."
		no_l.add_theme_font_size_override("font_size", 12)
		_ops_catalog_grid.add_child(no_l)
		return

	var has_active_op: bool = bool(po.call("is_operation_active")) if po.has_method("is_operation_active") else false
	var cat_v: Variant = po.call("get_operation_catalog")
	if not (cat_v is Array):
		return
	for item_v: Variant in (cat_v as Array):
		if not (item_v is Dictionary):
			continue
		var spec: Dictionary = item_v as Dictionary
		var op_id: String = str(spec.get("id", ""))
		var op_title: String = str(spec.get("title", op_id))
		var op_sum: String = str(spec.get("summary", ""))
		var op_cat: String = str(spec.get("category", ""))
		var done_cnt: int = int(spec.get("completed_count", 0))
		var is_this_active: bool = bool(spec.get("is_active", false))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _style_approval_routine_card if is_this_active else _style_bda_cell)
		_ops_catalog_grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var hdr_col: Color = Color(1.0, 0.92, 0.50) if is_this_active else Color(0.94, 0.98, 1.0)
		cvb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
			_icon_for_op_category(op_cat),
			op_title,
			12,
			hdr_col,
			Color(0.46, 0.94, 1.0),
			15
		)))

		var l_sum := Label.new()
		l_sum.text = op_sum
		l_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_sum.add_theme_font_size_override("font_size", 11)
		l_sum.add_theme_color_override("font_color", Color(0.78, 0.90, 0.96))
		cvb.add_child(l_sum)

		var foot := HBoxContainer.new()
		foot.add_theme_constant_override("separation", 6)
		cvb.add_child(foot)

		var l_cnt := Label.new()
		l_cnt.text = "Hoàn thành: %d" % done_cnt
		l_cnt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_cnt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l_cnt.add_theme_font_size_override("font_size", 11)
		l_cnt.add_theme_color_override("font_color", Color(0.56, 0.96, 0.78) if done_cnt > 0 else Color(0.68, 0.80, 0.88))
		foot.add_child(l_cnt)

		var btn_txt: String = "Đang Chạy" if is_this_active else "Triển Khai Ngay"
		var b_go := _make_btn(btn_txt, Vector2(126, 38), _style_btn_compact_gold if not has_active_op else _style_btn_compact, Color(1.0, 0.96, 0.68) if not has_active_op else Color(0.76, 0.86, 0.94, 0.88), "play", Color(1.0, 0.88, 0.40))
		b_go.add_theme_font_size_override("font_size", 11)
		b_go.disabled = has_active_op
		var cap_oid: String = op_id
		var cap_otitle: String = op_title
		b_go.pressed.connect(func() -> void:
			var p2 := _get_phys_ops_director()
			if p2 != null and p2.has_method("start_operation"):
				var rv: Variant = p2.call("start_operation", cap_oid, true, "command", false)
				if _ops_feedback_lbl != null:
					var ok_b: bool = (rv is Dictionary and bool((rv as Dictionary).get("ok", false)))
					_ops_feedback_lbl.text = ("[CHIẾN DỊCH] Đã lập phương án %s - nhấn Duyệt Kế Hoạch ở trên để xuất kích!" % cap_otitle) if ok_b else "Hiện đang có chiến dịch khác hoạt động."
					_ops_feedback_lbl.visible = true
				_refresh_ops_subpanel(true)
		)
		foot.add_child(b_go)


func _refresh_quiet_command_log() -> void:
	if _ops_log_vb == null:
		return
	for c in _ops_log_vb.get_children():
		_ops_log_vb.remove_child(c)
		c.queue_free()

	var dld := _get_daily_life_director()
	var logs: Array = []
	if dld != null and dld.has_method("get_command_log"):
		var lv: Variant = dld.call("get_command_log", 15)
		if lv is Array:
			logs = lv as Array
	if logs.is_empty():
		var emp := Label.new()
		emp.text = "Chưa có dòng nhật ký tác chiến nào. Các thông báo thường lệ sẽ được lưu yên tĩnh tại đây."
		emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp.add_theme_font_size_override("font_size", 11)
		emp.add_theme_color_override("font_color", Color(0.70, 0.84, 0.92))
		_ops_log_vb.add_child(emp)
		return

	for raw_v: Variant in logs:
		if not (raw_v is Dictionary):
			continue
		var lg: Dictionary = raw_v as Dictionary
		var is_unr: bool = bool(lg.get("unread", false))
		var ll := Label.new()
		ll.text = "[N%d %s] %s" % [int(lg.get("day", 1)), str(lg.get("time", "06:45")), str(lg.get("message", ""))]
		ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ll.add_theme_font_size_override("font_size", 11)
		ll.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56) if is_unr else Color(0.80, 0.91, 0.97))
		_ops_log_vb.add_child(ll)


func _try_pin_npc_gps_from_tablet(npc_id: String, sender_name: String) -> bool:
	var clean_id: String = npc_id.strip_edges()
	if clean_id.is_empty() or GameState == null or not GameState.has_method("set_gps_pin"):
		return false
	var lai := _get_living_island_ai()
	if lai != null and lai.has_method("get_npc_by_id"):
		var nv: Variant = lai.call("get_npc_by_id", clean_id)
		if nv is Node3D and is_instance_valid(nv as Node3D):
			var n3: Node3D = nv as Node3D
			GameState.set_gps_pin("Gặp %s" % (sender_name if not sender_name.is_empty() else clean_id), n3.global_position, "gps")
			if _map_canvas != null:
				_map_canvas.queue_redraw()
			return true
	return false


func _refresh_daily_inbox_section() -> void:
	if _daily_inbox_vb == null:
		return
	for c in _daily_inbox_vb.get_children():
		_daily_inbox_vb.remove_child(c)
		c.queue_free()

	var dld := _get_daily_life_director()
	var items: Array[Dictionary] = []
	if dld != null:
		var raw_v: Variant = dld.call("get_daily_inbox", false) if dld.has_method("get_daily_inbox") else (dld.call("get_inbox_items", false) if dld.has_method("get_inbox_items") else [])
		if raw_v is Array:
			for it: Variant in (raw_v as Array):
				if it is Dictionary:
					items.append(it as Dictionary)

	_daily_inbox_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"clipboard",
		"HÒM THƯ & CÔNG VĂN HÔM NAY (%d chờ xử lý)" % items.size(),
		13,
		Color(1.0, 0.90, 0.44),
		Color(1.0, 0.84, 0.34),
		17
	)))

	_daily_inbox_feedback_lbl = Label.new()
	_daily_inbox_feedback_lbl.visible = not _daily_inbox_feedback_text.is_empty()
	_daily_inbox_feedback_lbl.text = _daily_inbox_feedback_text
	_daily_inbox_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_daily_inbox_feedback_lbl.add_theme_font_size_override("font_size", 12)
	_daily_inbox_feedback_lbl.add_theme_color_override("font_color", Color(0.56, 1.0, 0.78))
	_daily_inbox_vb.add_child(_daily_inbox_feedback_lbl)

	if items.is_empty():
		var emp := Label.new()
		emp.text = "Hòm thư hôm nay đã được xử lý gọn gàng! Tiếp tục xem các hồ sơ thăng hàm & công văn điều hành cấp 2 ở bên dưới."
		emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		emp.add_theme_font_size_override("font_size", 12)
		emp.add_theme_color_override("font_color", Color(0.68, 0.94, 0.82))
		_daily_inbox_vb.add_child(emp)
		return

	for item: Dictionary in items:
		var iid: String = str(item.get("id", ""))
		var kind_s: String = str(item.get("kind", "dossier"))
		var tag_vi: String = "[THƯ ĐẤT LIỀN]" if kind_s == "letter" else ("[HỒI BÁO]" if kind_s == "followup" else "[CÔNG VĂN]")
		var sender: String = str(item.get("sender_name", "Đơn vị đảo"))
		var role_s: String = str(item.get("sender_role", ""))
		var npc_id: String = str(item.get("npc_id", ""))
		var awaiting: bool = bool(item.get("awaiting_meeting", false))

		var icard := PanelContainer.new()
		icard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		icard.add_theme_stylebox_override("panel", _style_approval_routine_card if awaiting else _style_bda_cell)
		_daily_inbox_vb.add_child(icard)

		var ivb := VBoxContainer.new()
		ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ivb.add_theme_constant_override("separation", 4)
		icard.add_child(ivb)

		var l_t := Label.new()
		l_t.text = "%s %s" % [tag_vi, str(item.get("title", "Công văn"))]
		l_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_t.add_theme_font_size_override("font_size", 13)
		l_t.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
		ivb.add_child(l_t)

		var l_s := Label.new()
		l_s.text = "Từ: %s%s" % [sender, (" - " + role_s) if not role_s.is_empty() else ""]
		l_s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_s.add_theme_font_size_override("font_size", 11)
		l_s.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
		ivb.add_child(l_s)

		var l_b := Label.new()
		l_b.text = str(item.get("body", ""))
		l_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_b.add_theme_font_size_override("font_size", 12)
		l_b.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
		ivb.add_child(l_b)

		var brow := HFlowContainer.new()
		brow.add_theme_constant_override("h_separation", 6)
		brow.add_theme_constant_override("v_separation", 6)
		ivb.add_child(brow)

		var cap_iid: String = iid
		var cap_npc: String = npc_id
		var cap_sender: String = sender
		if awaiting:
			var l_wait := Label.new()
			l_wait.text = "Đang hẹn gặp trực tiếp %s trên đảo (nhấn [E] để hoàn tất nhận 2x Gắn bó)." % sender
			l_wait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l_wait.add_theme_font_size_override("font_size", 11)
			l_wait.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
			ivb.add_child(l_wait)

			var b_pin := _make_btn("Ghim GPS Gặp", Vector2(130, 38), _style_btn_compact_gold, Color(1.0, 0.95, 0.62), "gps", Color(1.0, 0.88, 0.40))
			b_pin.add_theme_font_size_override("font_size", 11)
			b_pin.pressed.connect(func() -> void:
				_try_pin_npc_gps_from_tablet(cap_npc, cap_sender)
				close_tablet()
			)
			brow.add_child(b_pin)

			var b_quick := _make_btn("Ký Duyệt Nhanh", Vector2(132, 38), _style_btn_compact, Color(0.90, 0.96, 1.0), "check", Color(0.54, 1.0, 0.78))
			b_quick.add_theme_font_size_override("font_size", 11)
			b_quick.pressed.connect(func() -> void: _resolve_tablet_daily_inbox(cap_iid, "approve", cap_npc, cap_sender))
			brow.add_child(b_quick)
		else:
			var b_app := _make_btn("Ký Duyệt", Vector2(106, 38), _style_btn_compact_gold, Color(1.0, 0.96, 0.70), "check", Color(0.52, 1.0, 0.76))
			b_app.add_theme_font_size_override("font_size", 11)
			b_app.pressed.connect(func() -> void: _resolve_tablet_daily_inbox(cap_iid, "approve", cap_npc, cap_sender))
			brow.add_child(b_app)

			var b_del := _make_btn("Giao Phó CHT", Vector2(124, 38), _style_btn_compact, Color(0.92, 0.98, 1.0), "clipboard", Color(0.56, 0.94, 1.0))
			b_del.add_theme_font_size_override("font_size", 11)
			b_del.pressed.connect(func() -> void: _resolve_tablet_daily_inbox(cap_iid, "delegate", cap_npc, cap_sender))
			brow.add_child(b_del)

			var b_meet := _make_btn("Gặp Trực Tiếp x2", Vector2(144, 38), _style_btn_compact_emerald, Color(0.94, 1.0, 0.94), "gps", Color(1.0, 0.88, 0.40))
			b_meet.add_theme_font_size_override("font_size", 11)
			b_meet.pressed.connect(func() -> void: _resolve_tablet_daily_inbox(cap_iid, "meet_npc", cap_npc, cap_sender))
			brow.add_child(b_meet)


func _resolve_tablet_daily_inbox(item_id: String, action: String, npc_id: String, sender_name: String) -> void:
	var dld := _get_daily_life_director()
	if dld == null or not dld.has_method("resolve_inbox_item"):
		return
	var rv: Variant = dld.call("resolve_inbox_item", item_id, action)
	if rv is Dictionary:
		var rd: Dictionary = rv as Dictionary
		var rtxt: String = str(rd.get("result_text", "Đã xử lý công văn."))
		if action == "meet_npc":
			var pinned: bool = _try_pin_npc_gps_from_tablet(npc_id, sender_name)
			_daily_inbox_feedback_text = "[HÒM THƯ] %s%s" % [rtxt, " (Đã ghim GPS trên bản đồ!)" if pinned else ""]
		else:
			_daily_inbox_feedback_text = "[KÝ DUYỆT] %s" % rtxt
	_update_approval_tab_badge()
	_refresh_daily_inbox_section()
	if _approvals_vb != null:
		_apply_scroll_pass_filters(_approvals_vb)
	if _approvals_sc != null:
		TouchScrollGuard.refresh_children(_approvals_sc)


func _build_stories_subpanel(parent: Control) -> void:
	_stories_sc = ScrollContainer.new()
	_stories_sc.name = "TabStoriesScroll"
	_stories_sc.scroll_deadzone = 18
	_stories_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stories_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_stories_sc.visible = false
	parent.add_child(_stories_sc)

	_stories_vb = VBoxContainer.new()
	_stories_vb.name = "TabStoriesVBox"
	_stories_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stories_vb.add_theme_constant_override("separation", 8)
	_stories_sc.add_child(_stories_vb)
	TouchScrollGuard.install(_stories_sc)


func _refresh_stories_subpanel() -> void:
	if _stories_vb == null:
		return
	if not visible or _active_tab != TAB_MISSIONS or _missions_mode != "stories":
		_stories_tab_dirty = true
		return
	_stories_tab_dirty = false

	for c in _stories_vb.get_children():
		_stories_vb.remove_child(c)
		c.queue_free()

	var dld := _get_daily_life_director()
	if dld == null:
		var l_na := Label.new()
		l_na.text = "Đang khởi tạo hệ thống 12 Chuỗi Truyện Trường Sa..."
		l_na.add_theme_font_size_override("font_size", 12)
		_stories_vb.add_child(l_na)
		return

	var theme: Dictionary = {}
	if dld.has_method("get_today_theme"):
		var tv: Variant = dld.call("get_today_theme")
		if tv is Dictionary:
			theme = tv as Dictionary

	var all_arcs: Array[Dictionary] = []
	var completed_arcs: int = 0
	if dld.has_method("get_all_story_arc_summaries"):
		var av: Variant = dld.call("get_all_story_arc_summaries")
		if av is Array:
			for raw: Variant in (av as Array):
				if raw is Dictionary:
					var ad: Dictionary = raw as Dictionary
					all_arcs.append(ad)
					if str(ad.get("status", "")) == "completed":
						completed_arcs += 1

	var active_arcs: Array[Dictionary] = []
	if dld.has_method("get_active_story_arcs"):
		var acv: Variant = dld.call("get_active_story_arcs")
		if acv is Array:
			for raw2: Variant in (acv as Array):
				if raw2 is Dictionary:
					active_arcs.append(raw2 as Dictionary)

	# 1. Top Card: Today's Island Theme + X/12 Story Completion Summary
	var top_card := PanelContainer.new()
	top_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_card.add_theme_stylebox_override("panel", _style_card)
	_stories_vb.add_child(top_card)
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 5)
	top_card.add_child(tvb)

	tvb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"sun",
		"DIỆN MẠO ĐẢO HÔM NAY: %s" % str(theme.get("title", "Ngày mới bình yên")),
		13,
		Color(1.0, 0.90, 0.44),
		Color(1.0, 0.86, 0.36),
		17
	)))

	var l_th_sum := Label.new()
	l_th_sum.text = str(theme.get("summary", "Quân dân Đảo Trường Sa Lớn duy trì nhịp sống bình yên và sẵn sàng chiến đấu."))
	l_th_sum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_th_sum.add_theme_font_size_override("font_size", 12)
	l_th_sum.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	tvb.add_child(l_th_sum)

	var total_arc_n: int = maxi(12, all_arcs.size())
	var l_prog := Label.new()
	l_prog.text = "Hoàn thành %d/%d Chuỗi Truyện | Không giới hạn thời gian - mọi chương đều kiên nhẫn chờ Chỉ Huy Trưởng." % [completed_arcs, total_arc_n]
	l_prog.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_prog.add_theme_font_size_override("font_size", 12)
	l_prog.add_theme_color_override("font_color", Color(0.56, 0.98, 0.80))
	tvb.add_child(l_prog)

	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = float(total_arc_n)
	pb.value = float(completed_arcs)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 10)
	if _style_stock_bar_bg != null:
		pb.add_theme_stylebox_override("background", _style_stock_bar_bg)
	if _style_stock_bar_fill_ok != null:
		pb.add_theme_stylebox_override("fill", _style_stock_bar_fill_ok)
	tvb.add_child(pb)

	if not _stories_feedback_text.is_empty():
		var l_fb := Label.new()
		l_fb.text = _stories_feedback_text
		l_fb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_fb.add_theme_font_size_override("font_size", 12)
		l_fb.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
		_stories_vb.add_child(l_fb)

	# 2. Active 1-2 Story Arc Detail Cards (with live choice buttons!)
	_stories_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"book",
		"CHUỖI TRUYỆN ĐANG DIỄN RA (%d)" % active_arcs.size(),
		13,
		Color(0.56, 0.96, 1.0),
		Color(0.46, 0.94, 1.0),
		16
	)))

	if active_arcs.is_empty():
		var done_card := PanelContainer.new()
		done_card.add_theme_stylebox_override("panel", _style_card)
		_stories_vb.add_child(done_card)
		done_card.add_child(_wrap_icon_label(UIIcons.make_icon_label("check", "Chúc mừng Thủ trưởng đã hoàn thành trọn vẹn toàn bộ 12 Chuỗi Truyện Trường Sa!", 12, Color(0.56, 1.0, 0.78), Color(0.46, 1.0, 0.72), 16)))
	else:
		for arc: Dictionary in active_arcs:
			var aid: String = str(arc.get("id", ""))
			var cat_s: String = str(arc.get("category", "community"))
			var cat_vi: String = "Gia Đình" if cat_s == "family" else ("Biển Khơi & Dầu Khí" if cat_s == "maritime" else "Đồng Đội & Dân Đảo")
			var ch_idx: int = int(arc.get("chapter_idx", 0))
			var ch_cnt: int = maxi(1, int(arc.get("chapter_count", 4)))
			var ready_now: bool = bool(arc.get("ready_today", false))

			var acard := PanelContainer.new()
			acard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			acard.add_theme_stylebox_override("panel", _style_approval_routine_card if ready_now else _style_card)
			_stories_vb.add_child(acard)

			var avb := VBoxContainer.new()
			avb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			avb.add_theme_constant_override("separation", 6)
			acard.add_child(avb)

			var a_ico: String = "heart" if cat_s == "family" else ("anchor" if cat_s == "maritime" else "book")
			avb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
				a_ico,
				"[%s] %s (Chương %d/%d)" % [cat_vi, str(arc.get("title", aid)), mini(ch_idx + 1, ch_cnt), ch_cnt],
				13,
				Color(1.0, 0.92, 0.54) if ready_now else Color(0.84, 0.94, 1.0),
				Color(1.0, 0.78, 0.42),
				16
			)))

			var ch_v: Variant = arc.get("current_chapter", {})
			var ch: Dictionary = ch_v as Dictionary if ch_v is Dictionary else {}
			if ready_now and not ch.is_empty():
				var l_ch_t := Label.new()
				l_ch_t.text = "%s - Người trao đổi: %s" % [str(ch.get("title", "")), str(ch.get("speaker", "Đồng đội"))]
				l_ch_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l_ch_t.add_theme_font_size_override("font_size", 12)
				l_ch_t.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
				avb.add_child(l_ch_t)

				var l_nar := Label.new()
				l_nar.text = str(ch.get("narrative", ""))
				l_nar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l_nar.add_theme_font_size_override("font_size", 12)
				l_nar.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0))
				avb.add_child(l_nar)

				var choices_v: Variant = ch.get("choices", [])
				var choices: Array = choices_v as Array if choices_v is Array else []
				for ci: int in range(choices.size()):
					if not (choices[ci] is Dictionary):
						continue
					var ch_opt: Dictionary = choices[ci] as Dictionary
					var b_ch := _make_btn(
						"%d. %s" % [ci + 1, str(ch_opt.get("label", "Tiếp tục"))],
						Vector2(0, 42),
						_style_btn_compact_gold if ci == 0 else _style_btn_compact_cyan,
						Color(1.0, 0.96, 0.72) if ci == 0 else Color(0.92, 0.99, 1.0),
						"check",
						Color(1.0, 0.88, 0.38)
					)
					b_ch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					b_ch.alignment = HORIZONTAL_ALIGNMENT_LEFT
					b_ch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					b_ch.add_theme_font_size_override("font_size", 12)
					var cap_aid: String = aid
					var cap_ci: int = ci
					b_ch.pressed.connect(func() -> void:
						var d2 := _get_daily_life_director()
						if d2 != null and d2.has_method("advance_story_arc_choice"):
							var rv: Variant = d2.call("advance_story_arc_choice", cap_aid, cap_ci)
							if rv is Dictionary:
								var rd: Dictionary = rv as Dictionary
								var out_t: String = str(rd.get("outcome_text", ""))
								var trig_op: String = str(rd.get("trigger_op_id", ""))
								_stories_feedback_text = "[TRUYỆN] %s%s" % [out_t, (" -> Đã mở Chiến Dịch 3D liên kết!" if not trig_op.is_empty() else "")]
							_refresh_stories_subpanel()
					)
					avb.add_child(b_ch)
			else:
				var days_rem: int = maxi(1, int(arc.get("days_remaining", 1)))
				var unlock_d: int = int(arc.get("unlock_day", 1))
				var l_wait := Label.new()
				l_wait.text = "Chương tiếp theo sẽ tự mở sau %d ngày (Ngày %d). Không có áp lực hạn chót." % [days_rem, unlock_d]
				l_wait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l_wait.add_theme_font_size_override("font_size", 12)
				l_wait.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
				avb.add_child(l_wait)
				var last_o: String = str(arc.get("last_outcome", "")).strip_edges()
				if not last_o.is_empty():
					var l_lo := Label.new()
					l_lo.text = "Diễn biến gần nhất: %s" % last_o
					l_lo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					l_lo.add_theme_font_size_override("font_size", 11)
					l_lo.add_theme_color_override("font_color", Color(0.64, 0.94, 0.82))
					avb.add_child(l_lo)

	# 3. Compact 12-Arc Overview Grouped into 3 Categories
	var groups: Array[Dictionary] = [
		{"key": "family", "label": "NHÓM 1: GIA ĐÌNH ĐẠI TÁ QUỐC THÔNG", "icon": "heart", "tint": Color(1.0, 0.62, 0.72)},
		{"key": "community", "label": "NHÓM 2: ĐỒNG ĐỘI & NHÂN DÂN TRƯỜNG SA", "icon": "soldier", "tint": Color(0.54, 0.98, 0.78)},
		{"key": "maritime", "label": "NHÓM 3: BIỂN KHƠI & DẦU KHÍ BIỂN ĐÔNG", "icon": "anchor", "tint": Color(0.46, 0.94, 1.0)},
	]
	for grp: Dictionary in groups:
		var gkey: String = str(grp["key"])
		_stories_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
			str(grp["icon"]),
			str(grp["label"]),
			12,
			grp["tint"] as Color,
			grp["tint"] as Color,
			15
		)))
		var ggrid := GridContainer.new()
		ggrid.columns = 1 if _is_ultra_compact else 2
		ggrid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ggrid.add_theme_constant_override("h_separation", 8)
		ggrid.add_theme_constant_override("v_separation", 6)
		_stories_vb.add_child(ggrid)
		for a: Dictionary in all_arcs:
			if str(a.get("category", "")) != gkey:
				continue
			var st_s: String = str(a.get("status", "locked"))
			var st_badge: String = "[HOÀN THÀNH]" if st_s == "completed" else ("[ĐANG MỞ Ch.%d/%d]" % [mini(int(a.get("chapter_idx", 0)) + 1, maxi(1, int(a.get("chapter_count", 4)))), maxi(1, int(a.get("chapter_count", 4)))] if st_s == "active" else ("[CHỜ MỞ]" if st_s == "waiting" else "[CHƯA MỞ]"))
			var st_col: Color = Color(0.54, 1.0, 0.74) if st_s == "completed" else (Color(1.0, 0.90, 0.44) if st_s == "active" else (Color(0.56, 0.92, 1.0) if st_s == "waiting" else Color(0.68, 0.78, 0.86)))
			var oc := PanelContainer.new()
			oc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			oc.add_theme_stylebox_override("panel", _style_btn_active if st_s == "completed" else _style_bda_cell)
			ggrid.add_child(oc)
			var ovb := VBoxContainer.new()
			ovb.add_theme_constant_override("separation", 3)
			oc.add_child(ovb)
			var ol1 := Label.new()
			ol1.text = "%s %s" % [st_badge, str(a.get("title", ""))]
			ol1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ol1.add_theme_font_size_override("font_size", 12)
			ol1.add_theme_color_override("font_color", st_col)
			ovb.add_child(ol1)
			var ol2 := Label.new()
			ol2.text = str(a.get("summary", ""))
			ol2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ol2.add_theme_font_size_override("font_size", 11)
			ol2.add_theme_color_override("font_color", Color(0.78, 0.88, 0.95))
			ovb.add_child(ol2)

	_apply_scroll_pass_filters(_stories_vb)
	if _stories_sc != null:
		TouchScrollGuard.refresh_children(_stories_sc)


func _build_profile_v15_cards() -> void:
	if _profile_vb == null:
		return
	var dld := _get_daily_life_director()

	# CARD 1: Lịch Năm 365 Ngày & 4 Mùa Trường Sa + Countdown 4 Lễ Hội / Sinh Nhật + Tổng Kết Tuần (+7 Ngày)
	var cal_card := PanelContainer.new()
	cal_card.name = "CardProfileCalendarSeasons"
	cal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(cal_card)
	var cal_vb := VBoxContainer.new()
	cal_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cal_vb.add_theme_constant_override("separation", 6)
	cal_card.add_child(cal_vb)

	cal_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"sun",
		"LỊCH NĂM 365 NGÀY & 4 MÙA TRƯỜNG SA",
		14,
		Color(1.0, 0.90, 0.42),
		Color(1.0, 0.86, 0.36),
		17
	)))

	var date_full: String = GameState.get_full_calendar_string() if (GameState != null and GameState.has_method("get_full_calendar_string")) else ("Ngày %d" % GameState.day_count)
	var season: Dictionary = {}
	if GameState != null and GameState.has_method("get_season_info"):
		var sv: Variant = GameState.call("get_season_info")
		if sv is Dictionary:
			season = sv as Dictionary
	var today_hol: Dictionary = {}
	if GameState != null and GameState.has_method("get_holiday_for_day"):
		var hv: Variant = GameState.call("get_holiday_for_day")
		if hv is Dictionary:
			today_hol = hv as Dictionary

	var l_cal_now := Label.new()
	l_cal_now.text = "Hôm nay: %s | %s\n%s" % [
		date_full,
		str(season.get("name", "Mùa Khô Nắng Vàng")),
		str(season.get("summary", "Biển êm nắng trong, tầm nhìn xa tốt.")),
	]
	l_cal_now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_cal_now.add_theme_font_size_override("font_size", 12)
	l_cal_now.add_theme_color_override("font_color", Color(0.92, 0.97, 1.0))
	cal_vb.add_child(l_cal_now)

	if not today_hol.is_empty():
		var l_thol := Label.new()
		l_thol.text = "Dịp đặc biệt hôm nay: %s" % str(today_hol.get("title", ""))
		l_thol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_thol.add_theme_font_size_override("font_size", 12)
		l_thol.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
		cal_vb.add_child(l_thol)

	var upcoming: Array = []
	if GameState != null and GameState.has_method("get_upcoming_holidays"):
		var uv: Variant = GameState.call("get_upcoming_holidays", 4)
		if uv is Array:
			upcoming = uv as Array
	if not upcoming.is_empty():
		var up_box := PanelContainer.new()
		up_box.add_theme_stylebox_override("panel", _style_bda_cell)
		cal_vb.add_child(up_box)
		var up_vb := VBoxContainer.new()
		up_vb.add_theme_constant_override("separation", 3)
		up_box.add_child(up_vb)
		var uhdr := Label.new()
		uhdr.text = "4 DỊP LỄ HỘI & SINH NHẬT SẮP TỚI:"
		uhdr.add_theme_font_size_override("font_size", 11)
		uhdr.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))
		up_vb.add_child(uhdr)
		for h_v: Variant in upcoming:
			if not (h_v is Dictionary):
				continue
			var h: Dictionary = h_v as Dictionary
			var hl := Label.new()
			hl.text = "- %s (%s) - còn %d ngày" % [
				str(h.get("title", "Ngày lễ")),
				str(h.get("date_short", "")),
				maxi(1, int(h.get("days_until", 1))),
			]
			hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hl.add_theme_font_size_override("font_size", 11)
			hl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.70) if bool(h.get("is_major", false)) else Color(0.84, 0.94, 0.98))
			up_vb.add_child(hl)

	var wk_row := HFlowContainer.new()
	wk_row.add_theme_constant_override("h_separation", 8)
	wk_row.add_theme_constant_override("v_separation", 6)
	cal_vb.add_child(wk_row)

	var b_week := _make_btn("Tổng Kết Tuần (+7 Ngày)", Vector2(204, 42), _style_btn_gold, Color(1.0, 0.96, 0.68), "fast_forward", Color(1.0, 0.88, 0.36))
	b_week.name = "BtnProfileWeekSkip"
	b_week.add_theme_font_size_override("font_size", 12)
	b_week.pressed.connect(func() -> void:
		week_skip_requested.emit()
		call_deferred("_refresh_profile_tab")
	)
	wk_row.add_child(b_week)

	var l_wk_note := Label.new()
	l_wk_note.text = "Tự động dừng sớm nếu gặp ngày lễ lớn hoặc sinh nhật trong 7 ngày tới."
	l_wk_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_wk_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_wk_note.add_theme_font_size_override("font_size", 11)
	l_wk_note.add_theme_color_override("font_color", Color(0.74, 0.88, 0.96))
	cal_vb.add_child(l_wk_note)

	# CARD 2: Sinh Hoạt Gia Đình Cuối Tuần (Cả Nhà Cùng Đi Dạo Đảo)
	var out_card := PanelContainer.new()
	out_card.name = "CardProfileFamilyOuting"
	out_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(out_card)
	var out_vb := VBoxContainer.new()
	out_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out_vb.add_theme_constant_override("separation", 6)
	out_card.add_child(out_vb)

	out_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"heart",
		"SINH HOẠT GIA ĐÌNH CUỐI TUẦN - CẢ NHÀ CÙNG ĐI DẠO ĐẢO",
		14,
		Color(1.0, 0.82, 0.88),
		Color(1.0, 0.56, 0.66),
		17
	)))

	var outing_active: bool = bool(dld.call("is_family_outing_active")) if (dld != null and dld.has_method("is_family_outing_active")) else false
	var elig: Dictionary = {"allowed": false, "reason": "Chỉ mở vào Thứ 7, Chủ Nhật hoặc dịp lễ/sinh nhật gia đình (07:00 - 17:30, trời đẹp)."}
	if dld != null and dld.has_method("can_start_family_outing"):
		var ev: Variant = dld.call("can_start_family_outing")
		if ev is Dictionary:
			elig = ev as Dictionary
	var can_start: bool = bool(elig.get("allowed", false))
	var reason_txt: String = str(elig.get("reason", ""))

	var l_out_desc := Label.new()
	l_out_desc.text = ("Đang dạo đảo cùng Phương Anh, Quốc Minh, Minh Anh và chú Vàng!" if outing_active else reason_txt)
	l_out_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_out_desc.add_theme_font_size_override("font_size", 12)
	l_out_desc.add_theme_color_override("font_color", Color(0.56, 1.0, 0.80) if (outing_active or can_start) else Color(0.78, 0.88, 0.95))
	out_vb.add_child(l_out_desc)

	var b_outing := _make_btn(
		"Kết Thúc Đi Dạo" if outing_active else "Cả Nhà Cùng Đi Dạo Đảo",
		Vector2(214, 42),
		_style_btn_danger if outing_active else (_style_btn_gold if can_start else _style_btn_compact),
		Color(1.0, 0.94, 0.92) if outing_active else (Color(1.0, 0.96, 0.68) if can_start else Color(0.76, 0.86, 0.94, 0.88)),
		"walk",
		Color(1.0, 0.86, 0.44)
	)
	b_outing.name = "BtnProfileFamilyOutingToggle"
	b_outing.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b_outing.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_outing.disabled = (not outing_active) and (not can_start)
	b_outing.add_theme_font_size_override("font_size", 12)
	var next_active: bool = not outing_active
	b_outing.pressed.connect(func() -> void:
		family_outing_toggled.emit(next_active)
		if next_active:
			close_tablet()
		else:
			call_deferred("_refresh_profile_tab")
	)
	out_vb.add_child(b_outing)

	# CARD 3: Nhật Ký 15 Ngày Gần Nhất (tapping emits open_journal_requested(entry))
	var jn_card := PanelContainer.new()
	jn_card.name = "CardProfileRecentJournals"
	jn_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jn_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(jn_card)
	var jn_vb := VBoxContainer.new()
	jn_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jn_vb.add_theme_constant_override("separation", 5)
	jn_card.add_child(jn_vb)

	var journals: Array = []
	if dld != null and dld.has_method("get_recent_journals"):
		var jv: Variant = dld.call("get_recent_journals", 15)
		if jv is Array:
			journals = jv as Array

	jn_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"book",
		"NHẬT KÝ 15 NGÀY GẦN NHẤT (%d ngày đã lưu)" % journals.size(),
		14,
		Color(0.56, 0.96, 1.0),
		Color(0.46, 0.94, 1.0),
		17
	)))

	if journals.is_empty():
		var l_jemp := Label.new()
		l_jemp.text = "Chưa có nhật ký cuối ngày. Nghỉ qua đêm tại Nhà Công Vụ hoặc tàu để lưu lại dấu ấn mỗi ngày chỉ huy!"
		l_jemp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l_jemp.add_theme_font_size_override("font_size", 12)
		l_jemp.add_theme_color_override("font_color", Color(0.76, 0.88, 0.96))
		jn_vb.add_child(l_jemp)
	else:
		for raw_j: Variant in journals:
			if not (raw_j is Dictionary):
				continue
			var jent: Dictionary = raw_j as Dictionary
			var j_day: int = int(jent.get("day_count", 1))
			var j_short: String = str(jent.get("date_short", "Ngày %d" % j_day))
			var j_th: String = str(jent.get("theme_title", "Nhật ký công tác"))
			var b_j := _make_btn(
				"Ngày %d (%s) - %s" % [j_day, j_short, j_th],
				Vector2(0, 40),
				_style_btn_compact,
				Color(0.92, 0.98, 1.0),
				"book",
				Color(1.0, 0.88, 0.42)
			)
			b_j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b_j.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b_j.clip_text = true
			b_j.add_theme_font_size_override("font_size", 12)
			var cap_entry: Dictionary = jent.duplicate(true)
			b_j.pressed.connect(func() -> void:
				close_tablet()
				open_journal_requested.emit(cap_entry)
			)
			jn_vb.add_child(b_j)

	# CARD 4: 10 Cột Mốc Nhiệm Kỳ (ProgressBar X/10 + compact grid)
	var ms_card := PanelContainer.new()
	ms_card.name = "CardProfileCareerMilestones"
	ms_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ms_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(ms_card)
	var ms_vb := VBoxContainer.new()
	ms_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ms_vb.add_theme_constant_override("separation", 6)
	ms_card.add_child(ms_vb)

	var milestones: Array = []
	var ms_unlocked: int = 0
	if dld != null and dld.has_method("get_career_milestones"):
		var mv: Variant = dld.call("get_career_milestones")
		if mv is Array:
			milestones = mv as Array
			for raw_m: Variant in milestones:
				if raw_m is Dictionary and bool((raw_m as Dictionary).get("unlocked", false)):
					ms_unlocked += 1

	var ms_total: int = maxi(10, milestones.size())
	ms_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label(
		"trophy",
		"10 CỘT MỐC NHIỆM KỲ ĐẠI TÁ QUỐC THÔNG (%d / %d)" % [ms_unlocked, ms_total],
		14,
		Color(1.0, 0.90, 0.40),
		Color(1.0, 0.86, 0.34),
		17
	)))

	var ms_pb := ProgressBar.new()
	ms_pb.min_value = 0.0
	ms_pb.max_value = float(ms_total)
	ms_pb.value = float(ms_unlocked)
	ms_pb.show_percentage = false
	ms_pb.custom_minimum_size = Vector2(0, 12)
	if _style_stock_bar_bg != null:
		ms_pb.add_theme_stylebox_override("background", _style_stock_bar_bg)
	if _style_stock_bar_fill_ok != null:
		ms_pb.add_theme_stylebox_override("fill", _style_stock_bar_fill_ok)
	ms_vb.add_child(ms_pb)

	var ms_grid := GridContainer.new()
	ms_grid.columns = 1 if _is_ultra_compact else 2
	ms_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ms_grid.add_theme_constant_override("h_separation", 8)
	ms_grid.add_theme_constant_override("v_separation", 6)
	ms_vb.add_child(ms_grid)

	for raw_m: Variant in milestones:
		if not (raw_m is Dictionary):
			continue
		var m: Dictionary = raw_m as Dictionary
		var got_m: bool = bool(m.get("unlocked", false))
		var cur_v: int = int(m.get("current_val", 0))
		var tgt_v: int = maxi(1, int(m.get("target_val", 1)))
		var mc := PanelContainer.new()
		mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mc.add_theme_stylebox_override("panel", _style_btn_active if got_m else _style_bda_cell)
		ms_grid.add_child(mc)
		var mcol: Color = Color(0.56, 1.0, 0.74) if got_m else Color(0.78, 0.88, 0.96)
		var mtxt: String = "%s (%d/%d)\n%s" % [str(m.get("title", "")), mini(cur_v, tgt_v), tgt_v, str(m.get("desc", ""))]
		mc.add_child(_wrap_icon_label(UIIcons.make_icon_label("check" if got_m else "lock", mtxt, 11, mcol, mcol, 15)))
