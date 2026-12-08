extends CanvasLayer
class_name CommanderTablet

## Wave 4 v8.0.0 `Tablet Thủ Trưởng` (`CommanderTablet.tscn` — 7 Full Apps in 1):
## - Tab 1 (0): Bản Đồ & GPS Hạm Đội (2-finger pinch zoom & pan, live fleet/island/KamAZ-65224/open-ocean map, multi-waypoint routes, Live-Fire overlay, Pin GPS & Fast Travel)
## - Tab 2 (1): Chỉ Huy Đảo & Hạm Đội (5 Garrison Orders + Logistics Warehouse & KamAZ-65224 Dispatch + Fleet Command Formation/ROE/Kilo Depth/Quick-Board + Autonomous Fleet/Aviation Missions)
## - Tab 3 (2): Dân Vận & Đời Sống (Living island civic requests, optional Pin GPS / Dismiss)
## - Tab 4 (3): Hồ Sơ Thủ Trưởng Quốc Thông & Nhật Ký (Commander stats, live 4-person Family Tracker, resources, 7 Wonders, user://photos/ Album, Diary, Save/Load)
## - Tab 5 (4): Cài Đặt (Graphics Mượt/Cao/Tối Đa, Touch Sensitivity, Audio Volume, Time Speed 1x-10x)
## - Tab 6 (5): Tập Trận (Live-Fire Exercise Designer: 4 Scenarios, Target Steppers, 8 Forces, Live BDA Scoreboard, Exercise Camera)
## - Tab 7 (6): Phê Duyệt (`TAB_APPROVALS = 6`: 2-Tier Official Dossiers, Live Urgent Alerts, Category Filters, 1-tap Approve/GPS/Defer)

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

const TAB_APPROVALS: int = 6

const TAB_DEFS: Array[Dictionary] = [
	{"short": "Bản Đồ", "full": "Bản Đồ & GPS", "icon": "map", "tint": Color(0.45, 0.92, 1.0)},
	{"short": "Hạm Đội", "full": "Chỉ Huy & Hạm Đội", "icon": "hq", "tint": Color(1.0, 0.88, 0.40)},
	{"short": "Dân Vận", "full": "Dân Vận", "icon": "clipboard", "tint": Color(0.55, 0.96, 0.78)},
	{"short": "Hồ Sơ", "full": "Hồ Sơ & Nhật Ký", "icon": "home", "tint": Color(1.0, 0.88, 0.48)},
	{"short": "Cài Đặt", "full": "Cài Đặt", "icon": "settings", "tint": Color(0.84, 0.92, 1.0)},
	{"short": "Tập Trận", "full": "Tập Trận", "icon": "missile", "tint": Color(1.0, 0.56, 0.36)},
	{"short": "Phê Duyệt", "full": "Phê Duyệt", "icon": "check", "tint": Color(1.0, 0.76, 0.34)},
]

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
	{"id": "hq", "label": "Sở Chỉ Huy", "icon": "hq", "tint": Color(1.0, 0.88, 0.38)},
	{"id": "marine", "label": "Lữ 147 HQĐB", "icon": "shield", "tint": Color(0.48, 0.96, 0.58)},
	{"id": "radar", "label": "Radar", "icon": "radar", "tint": Color(0.38, 0.92, 1.0)},
	{"id": "uav", "label": "UAV", "icon": "uav", "tint": Color(0.34, 0.98, 0.72)},
	{"id": "sub_crew", "label": "Tàu Ngầm", "icon": "submarine", "tint": Color(0.32, 0.90, 0.98)},
	{"id": "medical", "label": "Quân Y", "icon": "clinic", "tint": Color(0.56, 1.0, 0.82)},
	{"id": "aviation", "label": "Không Quân", "icon": "plane", "tint": Color(0.64, 0.92, 1.0)},
	{"id": "guard", "label": "Vệ Binh", "icon": "star", "tint": Color(1.0, 0.82, 0.44)},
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
]

const MAP_POIS: Array[Dictionary] = [
	{"id": "home", "icon": "home", "name": "Nhà Gia Đình Thủ Trưởng Quốc Thông", "pos": Vector3(110.2, 2.62, -125.0), "yaw": -PI * 0.5, "col": Color(1.0, 0.86, 0.34), "tp": true},
	{"id": "office", "icon": "hq", "name": "Phòng Làm Việc Thủ Trưởng", "pos": Vector3(14.0, 2.65, -206.6), "yaw": 0.0, "col": Color(1.0, 0.44, 0.38), "tp": true},
	{"id": "plaza", "icon": "flag", "name": "Quảng Trường & Cột Mốc", "pos": Vector3(0.0, 2.65, -126.0), "yaw": 0.0, "col": Color(1.0, 0.32, 0.28), "tp": true},
	{"id": "logistics", "icon": "warehouse", "name": "Kho Hậu Cần & Tiếp Tế Trường Sa", "pos": Vector3(44.0, 2.65, -127.8), "yaw": 0.0, "col": Color(0.96, 0.78, 0.34), "tp": true},
	{"id": "jeep", "icon": "jeep", "name": "Xe Chỉ Huy UAZ-469", "pos": Vector3(108.5, 2.65, -135.2), "yaw": -PI * 0.5, "col": Color(0.76, 0.96, 0.42), "tp": true},
	{"id": "kamaz", "icon": "truck", "name": "Xe Tải KamAZ-65224 6x6", "pos": Vector3(225.65, 2.66, -214.20), "yaw": -PI * 0.5, "col": Color(0.98, 0.76, 0.28), "tp": true},
	{"id": "pier", "icon": "submarine", "name": "Quân Cảng & Kilo 636 HQ-182", "pos": Vector3(58.0, 3.05, 1.5), "yaw": 0.0, "col": Color(0.32, 0.92, 1.0), "tp": true},
	{"id": "csb8002", "icon": "csb", "name": "Tàu CSB 8002", "pos": Vector3(224.0, 2.85, 58.0), "yaw": -PI * 0.5, "col": Color(1.0, 0.56, 0.24), "tp": true},
	{"id": "hq179_pier", "icon": "anchor", "name": "Cầu Cảng Kỳ Hạm HQ-179", "pos": Vector3(416.5, 3.05, 65.0), "yaw": -PI * 0.5, "col": Color(0.42, 0.90, 1.0), "tp": true},
	{"id": "cq", "icon": "boat", "name": "Xuồng Tuần Tra CQ-01", "pos": Vector3(106.0, 3.05, -8.0), "yaw": 0.0, "col": Color(0.38, 0.98, 0.66), "tp": true},
	{"id": "heli", "icon": "helicopter", "name": "Sân Đỗ Trực Thăng EC-225", "pos": Vector3(121.0, 2.75, -260.0), "yaw": -0.82, "col": Color(0.98, 0.72, 0.28), "tp": true},
	{"id": "air_terminal", "icon": "plane", "name": "Nhà Ga Hàng Không Trường Sa", "pos": Vector3(76.0, 2.65, -242.0), "yaw": 0.0, "col": Color(0.36, 0.86, 1.0), "tp": true},
	{"id": "uav", "icon": "uav", "name": "Tiểu Đoàn UAV", "pos": Vector3(-84.0, 2.65, -261.8), "yaw": 0.0, "col": Color(0.28, 0.96, 0.64), "tp": true},
	{"id": "brigade", "icon": "soldier", "name": "Căn Cứ Lữ Đoàn HQĐB 147", "pos": Vector3(196.0, 2.65, -214.0), "yaw": 0.0, "col": Color(0.45, 0.85, 0.42), "tp": true},
	{"id": "bastion_site", "icon": "missile", "name": "Trận Địa Bastion-P", "pos": Vector3(146.0, 2.65, -138.0), "yaw": 0.0, "col": Color(1.0, 0.42, 0.30), "tp": true},
	{"id": "lighthouse", "icon": "lighthouse", "name": "Hải Đăng Trường Sa (Ban Công 30m)", "pos": Vector3(216.0, 2.65, -130.6), "yaw": PI, "col": Color(1.0, 0.88, 0.34), "tp": true},
	{"id": "s400_site", "icon": "radar", "name": "Trận Địa S-400 Tây Bắc", "pos": Vector3(-198.0, 2.65, -280.0), "yaw": 0.0, "col": Color(0.32, 0.88, 1.0), "tp": true},
	{"id": "s400_site_ne", "icon": "radar", "name": "Trận Địa S-400 Đông Bắc", "pos": Vector3(198.0, 2.65, -278.0), "yaw": 0.0, "col": Color(0.32, 0.88, 1.0), "tp": true},
	{"id": "aewc_bunker", "icon": "radar", "name": "Hầm Chỉ Huy Cảnh Báo Sớm AEW&C", "pos": Vector3(-20.0, 2.65, -361.0), "yaw": 0.0, "col": Color(0.24, 0.94, 0.88), "tp": true},
	{"id": "town", "icon": "school", "name": "Trường Tiểu - Trung Học Trường Sa", "pos": Vector3(-142.0, 2.65, -224.5), "yaw": 0.0, "col": Color(0.86, 0.78, 0.98), "tp": true},
	{"id": "clinic", "icon": "clinic", "name": "Trạm Y Tế Quân Dân Y", "pos": Vector3(-134.8, 2.62, -168.0), "yaw": -PI * 0.5, "col": Color(0.46, 0.96, 0.78), "tp": true},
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


class ArchipelagoMapCanvas extends Control:
	signal poi_selected(poi: Dictionary)
	signal fleet_map_tapped(mode: String, world_xz: Vector2)

	const ARCHIPELAGO_LABEL_IDS: Dictionary = {
		"dk1": true,
		"stt": true,
		"sinhton": true,
		"namyet": true,
		"da_lon": true,
		"da_tay": true,
		"an_bang": true,
		"plaza": true,
		"oil_rig": true,
		"fso_tanker": true,
	}

	const ROUTE_COLOR_HQ179 := Color(1.0, 0.86, 0.28)
	const ROUTE_COLOR_CSB8002 := Color(0.28, 0.90, 1.0)
	const ROUTE_COLOR_KILO636 := Color(0.26, 0.98, 0.72)

	var pan_world: Vector2 = Vector2(0.0, -180.0)
	var zoom_px_per_m: float = 0.62 # Island view default (~0.62 px/m); Archipelago view (0.040 px/m, min 0.020)
	var player_pos: Vector3 = Vector3(118.0, 2.95, -118.5)
	var selected_poi: Dictionary = {}
	var tap_mode: String = "personal" # "personal" | "hq179" | "csb8002" | "kilo636" | "fleet"

	var _touches: Dictionary = {} # touch_index -> Vector2
	var _prev_pinch_dist: float = 0.0
	var _mouse_dragging: bool = false
	var _drag_moved_px: float = 0.0
	var _fishing_town_ref: Node = null
	var _fleet_cmd_ref: Node = null
	var _exercise_dir_ref: Node = null
	var _jeep_ref: Node3D = null
	var _kamaz_ref: Node3D = null
	var _psv_ref: Node = null
	var _ellipse_fill: PackedVector2Array = PackedVector2Array()
	var _ellipse_ring: PackedVector2Array = PackedVector2Array()
	var _island_poly: PackedVector2Array = PackedVector2Array()
	var _tri_pts: PackedVector2Array = PackedVector2Array()
	var _diamond_pts: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		_ellipse_fill.resize(20)
		_ellipse_ring.resize(21)
		_island_poly.resize(36)
		_tri_pts.resize(3)
		_diamond_pts.resize(4)

	func _exit_tree() -> void:
		_fishing_town_ref = null
		_fleet_cmd_ref = null
		_exercise_dir_ref = null
		_jeep_ref = null
		_kamaz_ref = null
		_psv_ref = null
		_ellipse_fill.clear()
		_ellipse_ring.clear()
		_island_poly.clear()
		_tri_pts.clear()
		_diamond_pts.clear()

	func set_island_view() -> void:
		pan_world = Vector2(0.0, -185.0)
		zoom_px_per_m = 0.62
		queue_redraw()

	func set_archipelago_view() -> void:
		pan_world = Vector2(150.0, 60.0)
		zoom_px_per_m = 0.036
		queue_redraw()

	func zoom_by(factor: float) -> void:
		zoom_px_per_m = clampf(zoom_px_per_m * factor, 0.020, 1.8)
		queue_redraw()

	func _draw_island_ellipse(center_w: Vector2, rx_m: float, rz_m: float, fill_col: Color, outline_col: Color, min_rx_px: float = 7.0) -> void:
		var sc := _world_to_screen(center_w.x, center_w.y)
		var rx_px := maxf(min_rx_px, rx_m * zoom_px_per_m)
		var aspect := rz_m / maxf(rx_m, 1.0)
		var rz_px := maxf(min_rx_px * aspect, rz_m * zoom_px_per_m)
		if sc.x + rx_px < -24.0 or sc.x - rx_px > size.x + 24.0 or sc.y + rz_px < -24.0 or sc.y - rz_px > size.y + 24.0:
			return
		for k in range(20):
			var a := (float(k) / 20.0) * TAU
			var pt := Vector2(sc.x + cos(a) * rx_px, sc.y + sin(a) * rz_px)
			_ellipse_fill[k] = pt
			_ellipse_ring[k] = pt
		_ellipse_ring[20] = _ellipse_fill[0]
		draw_colored_polygon(_ellipse_fill, fill_col)
		if outline_col.a > 0.01:
			draw_polyline(_ellipse_ring, outline_col, 1.5, true)

	func _world_to_screen(wx: float, wz: float) -> Vector2:
		return size * 0.5 + (Vector2(wx, wz) - pan_world) * zoom_px_per_m

	func _screen_to_world(sp: Vector2) -> Vector2:
		return pan_world + (sp - size * 0.5) / maxf(zoom_px_per_m, 0.001)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_touches.clear()
			_mouse_dragging = false
			_prev_pinch_dist = 0.0
			_drag_moved_px = 0.0

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if event is InputEventScreenTouch:
			var t := event as InputEventScreenTouch
			if t.device == InputEvent.DEVICE_ID_EMULATION:
				return
			var rect := get_global_rect()
			var local_pos := t.position - rect.position
			if t.pressed:
				if not rect.has_point(t.position):
					return
				_touches[t.index] = local_pos
				_drag_moved_px = 0.0
				if _touches.size() == 2:
					var ks := _touches.keys()
					_prev_pinch_dist = (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]] as Vector2)
				get_viewport().set_input_as_handled()
			else:
				if not _touches.has(t.index):
					return
				if _touches.size() == 1 and _drag_moved_px < 14.0:
					_handle_tap(local_pos)
				_touches.erase(t.index)
				_prev_pinch_dist = 0.0
				get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag:
			var d := event as InputEventScreenDrag
			if d.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if not _touches.has(d.index):
				return
			var rect := get_global_rect()
			_touches[d.index] = d.position - rect.position
			_drag_moved_px += d.relative.length()
			if _touches.size() >= 2:
				var ks := _touches.keys()
				var cur_dist := (_touches[ks[0]] as Vector2).distance_to(_touches[ks[1]] as Vector2)
				if _prev_pinch_dist > 10.0 and cur_dist > 10.0:
					zoom_by(cur_dist / _prev_pinch_dist)
				_prev_pinch_dist = cur_dist
			else:
				pan_world -= d.relative / maxf(zoom_px_per_m, 0.001)
				queue_redraw()
			get_viewport().set_input_as_handled()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION or _touches.size() > 0:
				return
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
				zoom_by(1.18)
				accept_event()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
				zoom_by(0.85)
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
			pan_world -= mm.relative / maxf(zoom_px_per_m, 0.001)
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

	func _handle_tap(tap_pos: Vector2) -> void:
		if tap_mode != "personal":
			var tap_world := _screen_to_world(tap_pos)
			fleet_map_tapped.emit(tap_mode, tap_world)
			queue_redraw()
			return
		var best_poi: Dictionary = {}
		var best_d := 36.0
		for poi in MAP_POIS:
			var wp := _get_poi_live_pos(poi)
			var sp := _world_to_screen(wp.x, wp.z)
			var d := sp.distance_to(tap_pos)
			if d < best_d:
				best_d = d
				best_poi = poi
		if best_poi.is_empty():
			var w2 := _screen_to_world(tap_pos)
			best_poi = {
				"id": "custom",
				"icon": "gps",
				"name": "Điểm tọa độ (%.0f, %.0f)" % [w2.x, w2.y],
				"pos": Vector3(w2.x, 3.0, w2.y),
				"yaw": 0.0,
				"tp": false,
			}
		elif str(best_poi.get("id", "")) in ["jeep", "kamaz"]:
			best_poi = best_poi.duplicate()
			best_poi["pos"] = _get_poi_live_pos(best_poi)
			best_poi["yaw"] = _get_poi_live_yaw(best_poi)
		selected_poi = best_poi
		poi_selected.emit(best_poi)
		queue_redraw()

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

	func _draw_dashed_line(a: Vector2, b: Vector2, col: Color, width: float = 2.0, dash_len: float = 8.0, gap_len: float = 5.0) -> void:
		var diff := b - a
		var total := diff.length()
		if total < 1.0:
			return
		# Liang-Barsky clip to visible canvas bounds so zoomed long routes stay fast & never clip prematurely
		var pad := 16.0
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
			draw_line(a + dir * d, a + dir * d_end, col, width, true)
			d += step

	func _draw_dashed_circle(center: Vector2, radius: float, col: Color, width: float = 2.0, dash_count: int = 32) -> void:
		if radius < 2.0:
			return
		var seg_ang := TAU / float(dash_count)
		var arc_span := seg_ang * 0.58
		for i in range(dash_count):
			var a0 := float(i) * seg_ang
			var a1 := a0 + arc_span
			var am := a0 + arc_span * 0.5
			var p0 := center + Vector2(cos(a0) * radius, sin(a0) * radius)
			var pm := center + Vector2(cos(am) * radius, sin(am) * radius)
			var p1 := center + Vector2(cos(a1) * radius, sin(a1) * radius)
			draw_line(p0, pm, col, width, true)
			draw_line(pm, p1, col, width, true)

	func _draw_ship_route(ship_world_xz: Vector2, waypoints_v: Variant, col: Color, font: Font) -> void:
		if not (waypoints_v is Array):
			return
		var wps := waypoints_v as Array
		if wps.is_empty():
			return
		var vis_rect := Rect2(Vector2(-32.0, -32.0), size + Vector2(64.0, 64.0))
		var prev_sc := _world_to_screen(ship_world_xz.x, ship_world_xz.y)
		var wp_idx := 0
		for raw_pt in wps:
			var w2 := _extract_vec2(raw_pt)
			if not w2.is_finite():
				continue
			wp_idx += 1
			var cur_sc := _world_to_screen(w2.x, w2.y)
			var seg_bb := Rect2(
				Vector2(minf(prev_sc.x, cur_sc.x), minf(prev_sc.y, cur_sc.y)),
				Vector2(absf(cur_sc.x - prev_sc.x) + 1.0, absf(cur_sc.y - prev_sc.y) + 1.0)
			)
			if seg_bb.intersects(vis_rect):
				_draw_dashed_line(prev_sc, cur_sc, Color(col.r, col.g, col.b, 0.88), 2.0, 8.0, 5.0)
			if vis_rect.has_point(cur_sc):
				draw_circle(cur_sc, 7.2, Color(0.02, 0.07, 0.14, 0.92))
				draw_arc(cur_sc, 7.2, 0.0, TAU, 16, col, 1.6, true)
				if font != null:
					draw_string(font, cur_sc + Vector2(-3.2, 3.8), str(wp_idx), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
			prev_sc = cur_sc

	func _draw_fleet_routes(snap: Dictionary, hq179_pos: Vector2, csb_pos: Vector2, font: Font) -> void:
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
		if fw.has("kilo636"):
			_draw_ship_route(GameState.sub_pos, fw["kilo636"], ROUTE_COLOR_KILO636, font)
		elif fw.has("ssn189"):
			_draw_ship_route(GameState.sub_pos, fw["ssn189"], ROUTE_COLOR_KILO636, font)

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
		_draw_dashed_circle(z_sc, r_px, Color(1.0, 0.44, 0.20, 0.90), 2.1, 32)
		if font != null:
			var z_lbl := str(bda.get("scenario_label", "VÙNG TẬP TRẬN"))
			var lbl_pos := Vector2(clampf(z_sc.x - 48.0, 6.0, maxf(6.0, size.x - 140.0)), clampf(z_sc.y - r_px - 6.0, 14.0, size.y - 8.0))
			draw_string(font, lbl_pos, "TẬP TRẬN: %s" % z_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.62, 0.34, 0.95))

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
				draw_colored_polygon(_tri_pts, Color(0.96, 0.20, 0.16, 0.92))
				draw_line(_tri_pts[0], _tri_pts[1], Color(1.0, 0.80, 0.56, 0.98), 1.4, true)
				draw_line(_tri_pts[1], _tri_pts[2], Color(1.0, 0.80, 0.56, 0.98), 1.4, true)
				draw_line(_tri_pts[2], _tri_pts[0], Color(1.0, 0.80, 0.56, 0.98), 1.4, true)
			elif kind == "SEA":
				var r := 7.2
				_diamond_pts[0] = tsp + Vector2(0.0, -r)
				_diamond_pts[1] = tsp + Vector2(r, 0.0)
				_diamond_pts[2] = tsp + Vector2(0.0, r)
				_diamond_pts[3] = tsp + Vector2(-r, 0.0)
				draw_colored_polygon(_diamond_pts, Color(0.95, 0.22, 0.18, 0.92))
				draw_line(_diamond_pts[0], _diamond_pts[1], Color(1.0, 0.80, 0.46, 0.98), 1.4, true)
				draw_line(_diamond_pts[1], _diamond_pts[2], Color(1.0, 0.80, 0.46, 0.98), 1.4, true)
				draw_line(_diamond_pts[2], _diamond_pts[3], Color(1.0, 0.80, 0.46, 0.98), 1.4, true)
				draw_line(_diamond_pts[3], _diamond_pts[0], Color(1.0, 0.80, 0.46, 0.98), 1.4, true)
			else:
				# SHORE: Red crosshair square
				var hs := 5.5
				var sq := Rect2(tsp - Vector2(hs, hs), Vector2(hs * 2.0, hs * 2.0))
				draw_rect(sq, Color(0.92, 0.18, 0.14, 0.86))
				draw_rect(sq, Color(1.0, 0.82, 0.48, 0.98), false, 1.4)
				draw_line(tsp + Vector2(-hs - 3.5, 0.0), tsp + Vector2(hs + 3.5, 0.0), Color(1.0, 0.54, 0.34, 0.96), 1.3, true)
				draw_line(tsp + Vector2(0.0, -hs - 3.5), tsp + Vector2(0.0, hs + 3.5), Color(1.0, 0.54, 0.34, 0.96), 1.3, true)
			if font != null and zoom_px_per_m >= 0.032:
				var tname := str(td.get("name", td.get("id", "")))
				if not tname.is_empty():
					draw_string(font, tsp + Vector2(10.0, 4.0), tname, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.72, 0.58, 0.95))

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.09, 0.17))

		# Subtle nautical latitude/longitude grid (scales cleanly down to 0.020 px/m!)
		var step_m := 1000.0 if zoom_px_per_m < 0.06 else (500.0 if zoom_px_per_m < 0.2 else 100.0)
		var tl := _screen_to_world(Vector2.ZERO)
		var br := _screen_to_world(size)
		var gx: float = floorf(tl.x / step_m) * step_m
		while gx <= br.x:
			var sx := _world_to_screen(gx, 0.0).x
			draw_line(Vector2(sx, 0.0), Vector2(sx, size.y), Color(0.10, 0.34, 0.48, 0.25), 1.0)
			gx += step_m
		var gz: float = floorf(tl.y / step_m) * step_m
		while gz <= br.y:
			var sy := _world_to_screen(0.0, gz).y
			draw_line(Vector2(0.0, sy), Vector2(size.x, sy), Color(0.10, 0.34, 0.48, 0.25), 1.0)
			gz += step_m

		# 1. Draw Truong Sa Lon Island Superellipse + Runway
		for i in range(36):
			var ang := (float(i) / 36.0) * TAU
			var sr := OceanPhysics.truong_sa_shore_radius(ang)
			var wx := OceanPhysics.ISLAND_CENTER.x + cos(ang) * sr
			var wz := OceanPhysics.ISLAND_CENTER.y + sin(ang) * sr
			_island_poly[i] = _world_to_screen(wx, wz)
		if _island_poly.size() >= 3:
			draw_colored_polygon(_island_poly, Color(0.18, 0.48, 0.26, 0.85))
			draw_polyline(_island_poly, Color(0.84, 0.78, 0.56, 0.85), 1.8, true)

		var r_a := _world_to_screen(-170.0, -326.0)
		var r_b := _world_to_screen( 170.0, -326.0)
		draw_line(r_a, r_b, Color(0.84, 0.88, 0.92, 0.8), maxf(2.0, 14.0 * zoom_px_per_m))

		# 1B. Relocated Outer Deepwater Frigate Pier (Flagship HQ-179 x=[402..420], z=[-10..150]) & Flagship Approach Trestle ([354..402, -10..4])
		if zoom_px_per_m >= 0.06:
			var tr_tl := _world_to_screen(354.0, -10.0)
			var tr_br := _world_to_screen(402.0, 4.0)
			var tr_rect := Rect2(tr_tl, Vector2(maxf(4.0, tr_br.x - tr_tl.x), maxf(3.0, tr_br.y - tr_tl.y)))
			draw_rect(tr_rect, Color(0.62, 0.68, 0.74, 0.90))
			draw_rect(tr_rect, Color(0.84, 0.90, 0.96, 0.72), false, 1.1)
			var fp_tl := _world_to_screen(402.0, -10.0)
			var fp_br := _world_to_screen(420.0, 150.0)
			var fp_rect := Rect2(fp_tl, Vector2(maxf(3.0, fp_br.x - fp_tl.x), maxf(10.0, fp_br.y - fp_tl.y)))
			draw_rect(fp_rect, Color(0.68, 0.74, 0.80, 0.92))
			draw_rect(fp_rect, Color(0.96, 0.86, 0.42, 0.86), false, 1.4)
			var bcn_sc := _world_to_screen(411.0, 148.5)
			draw_circle(bcn_sc, maxf(2.0, 2.4 * zoom_px_per_m), Color(0.24, 0.96, 0.56, 0.95))

			# Relocated SE Cape Truong Sa Lighthouse tower & golden beacon halo at (216.0, -138.0)
			var lh_sc := _world_to_screen(216.0, -138.0)
			if Rect2(Vector2(-32.0, -32.0), size + Vector2(64.0, 64.0)).has_point(lh_sc):
				var halo_r := maxf(6.5, 11.0 * zoom_px_per_m)
				draw_circle(lh_sc, halo_r, Color(1.0, 0.88, 0.32, 0.22))
				draw_arc(lh_sc, halo_r, 0.0, TAU, 20, Color(1.0, 0.90, 0.42, 0.72), 1.3, true)
				var tower_r := maxf(3.0, 4.0 * zoom_px_per_m)
				draw_circle(lh_sc, tower_r, Color(0.98, 0.96, 0.90, 0.96))
				draw_arc(lh_sc, tower_r, 0.0, TAU, 16, Color(0.88, 0.24, 0.22, 0.95), 1.4, true)

		# 2. Draw All 6 Offshore Island Landmasses/Outlines + Coral Reef & Abyssal Trench Zones
		_draw_island_ellipse(Vector2(-720.0, -1650.0), 92.0, 62.0, Color(0.20, 0.56, 0.32, 0.88), Color(0.82, 0.78, 0.56, 0.85), 7.0)
		_draw_island_ellipse(Vector2(1320.0, 340.0), 78.0, 50.0, Color(0.20, 0.56, 0.32, 0.88), Color(0.82, 0.78, 0.56, 0.85), 6.5)
		_draw_island_ellipse(Vector2(-1350.0, -280.0), 86.0, 56.0, Color(0.20, 0.56, 0.32, 0.88), Color(0.82, 0.78, 0.56, 0.85), 6.8)
		# Dao Da Lon (Rugged Training Island): basalt-olive landmass + tactical amber outline + 30m ridge contour
		_draw_island_ellipse(Vector2(2850.0, -2450.0), 185.0, 135.0, Color(0.38, 0.42, 0.28, 0.90), Color(1.0, 0.58, 0.28, 0.92), 9.5)
		_draw_island_ellipse(Vector2(2868.0, -2465.0), 92.0, 62.0, Color(0.48, 0.44, 0.30, 0.65), Color(0.95, 0.72, 0.42, 0.55), 4.5)
		# Dao Da Tay (Coral Reef Shoal & Sea Outpost): turquoise lagoon halo + emerged white coral sandbar
		_draw_island_ellipse(Vector2(-2950.0, 1450.0), 156.0, 114.0, Color(0.16, 0.76, 0.74, 0.34), Color(0.24, 0.86, 0.84, 0.45), 9.5)
		_draw_island_ellipse(Vector2(-2950.0, 1450.0), 115.0, 82.0, Color(0.72, 0.78, 0.64, 0.88), Color(0.32, 0.96, 0.86, 0.90), 7.2)
		# Dao An Bang (Rocky Crag & Antique Lighthouse): dark coastal crag + warm golden outline
		_draw_island_ellipse(Vector2(3250.0, 2150.0), 98.0, 72.0, Color(0.34, 0.44, 0.32, 0.90), Color(1.0, 0.88, 0.38, 0.92), 7.2)

		var reef_r := maxf(6.5, 82.0 * zoom_px_per_m)
		draw_circle(_world_to_screen(-1275.0, -1515.0), reef_r, Color(0.16, 0.76, 0.74, 0.55))
		var abyss_r := maxf(7.0, 110.0 * zoom_px_per_m)
		draw_circle(_world_to_screen(2260.0, -2500.0), abyss_r, Color(0.32, 0.16, 0.48, 0.65))

		# 3. Live-Fire Exercise Zone Overlay (if active) + Fleet Multi-Waypoint Routes + Personal GPS
		var ex_bda: Dictionary = {}
		var ex_dir := _get_exercise_dir()
		if ex_dir != null and ex_dir.has_method("get_bda_snapshot"):
			var bda_v: Variant = ex_dir.call("get_bda_snapshot")
			if bda_v is Dictionary:
				ex_bda = bda_v as Dictionary
		_draw_exercise_zone(ex_bda, font)

		var snap := IslandCommandManager.get_fleet_snapshot()
		var csb_pos_v: Variant = snap.get("csb8002_pos", Vector2(236.5, 58.0))
		var csb_pos: Vector2 = csb_pos_v as Vector2 if csb_pos_v is Vector2 else Vector2(236.5, 58.0)
		var hq179_pos_v: Variant = snap.get("hq179_pos", Vector2(433.0, 65.0))
		var hq179_pos: Vector2 = hq179_pos_v as Vector2 if hq179_pos_v is Vector2 else Vector2(433.0, 65.0)

		_draw_fleet_routes(snap, hq179_pos, csb_pos, font)

		var p_sc := _world_to_screen(player_pos.x, player_pos.z)
		if GameState.gps_active:
			var g_sc := _world_to_screen(GameState.gps_target.x, GameState.gps_target.z)
			draw_line(p_sc, g_sc, Color(1.0, 0.86, 0.24, 0.88), 2.2, true)
			draw_arc(g_sc, 10.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.28), 2.2, true)

		# 4. Live Fleet & Whale Moving Markers
		var hq179_sc := _world_to_screen(hq179_pos.x, hq179_pos.y)
		if Rect2(Vector2(-32, -32), size + Vector2(64, 64)).has_point(hq179_sc):
			draw_arc(hq179_sc, 13.0, 0.0, TAU, 24, Color(1.0, 0.88, 0.36, 0.52), 1.4, true)
		var live_units := [
			["Kỳ Hạm HQ-179", hq179_pos, Color(1.0, 0.88, 0.36), "ship"],
			["Kilo 636", GameState.sub_pos, Color(0.32, 0.94, 1.0), "submarine"],
			["Tàu CSB 8002", csb_pos, Color(1.0, 0.58, 0.24), "csb"],
			["HQ-377", snap.get("hq377_pos", Vector2(166.5, 52.0)), Color(0.45, 1.0, 0.65), "ship"],
			["HQ-378", snap.get("hq378_pos", Vector2(201.5, 52.0)), Color(0.45, 1.0, 0.65), "ship"],
			["HQ-375 (Ụ nổi)", snap.get("hq375_pos", Vector2(303.0, 58.0)), Color(1.0, 0.88, 0.42), "ship"],
			["HQ-571", snap.get("hq561_pos", Vector2(-66, 760)), Color(1.0, 0.68, 0.34), "ship"],
			["Cá Voi", Vector2(GameState.whale_world_pos.x, GameState.whale_world_pos.z), Color(0.54, 0.84, 1.0), "fish"],
		]
		if bool(snap.get("ka27pl_airborne", false)):
			var kp_v: Variant = snap.get("ka27pl_pos", Vector3(hq179_pos.x, 5.44, hq179_pos.y))
			var kp2 := Vector2((kp_v as Vector3).x, (kp_v as Vector3).z) if kp_v is Vector3 else (kp_v as Vector2 if kp_v is Vector2 else hq179_pos)
			live_units.append(["Ka-27PL ASW", kp2, Color(0.42, 0.98, 0.88), "helicopter"])
		if bool(snap.get("csb_heli_airborne", false)):
			var hp_v: Variant = snap.get("csb_heli_pos", Vector3(csb_pos.x, 4.65, csb_pos.y))
			var hp2 := Vector2((hp_v as Vector3).x, (hp_v as Vector3).z) if hp_v is Vector3 else (hp_v as Vector2 if hp_v is Vector2 else csb_pos)
			live_units.append(["SAR 8002", hp2, Color(1.0, 0.90, 0.34), "helicopter"])
		var dk1_hp_v: Variant = snap.get("dk1_heli_pos", Vector3(156.0, 2.66, -266.0))
		var dk1_hp2 := Vector2((dk1_hp_v as Vector3).x, (dk1_hp_v as Vector3).z) if dk1_hp_v is Vector3 else (dk1_hp_v as Vector2 if dk1_hp_v is Vector2 else Vector2(156.0, -266.0))
		var dk1_airborne := bool(snap.get("dk1_heli_airborne", false))
		var dk1_dest_id := str(snap.get("dk1_heli_dest_id", ""))
		if dk1_dest_id.is_empty():
			var dk1_st_lbl := str(snap.get("dk1_heli_status", ""))
			dk1_dest_id = "oil_rig" if (dk1_st_lbl.contains("ĐẠI HÙNG") or dk1_st_lbl.contains("Giàn")) else "dk1"
		var dk1_to_rig := (dk1_dest_id == "oil_rig")
		var dk1_heli_col := Color(0.36, 0.96, 1.0) if dk1_airborne else Color(0.66, 0.86, 1.0)
		if dk1_airborne:
			var pad_a := _world_to_screen(156.0, -266.0)
			var pad_b := _world_to_screen(220.0, 2600.0) if dk1_to_rig else _world_to_screen(1555.0, 1315.0)
			draw_line(pad_a, pad_b, Color(1.0, 0.72, 0.28, 0.42) if dk1_to_rig else Color(0.36, 0.92, 1.0, 0.34), 1.4, true)
			var dk1_sc := _world_to_screen(dk1_hp2.x, dk1_hp2.y)
			if Rect2(Vector2(-24, -24), size + Vector2(48, 48)).has_point(dk1_sc):
				draw_arc(dk1_sc, 11.0, 0.0, TAU, 20, Color(1.0, 0.88, 0.36, 0.85), 1.6, true)
		live_units.append(["VN-8618 GIÀN" if dk1_to_rig else "VN-8618 DK1", dk1_hp2, dk1_heli_col, "helicopter"])
		if bool(snap.get("c295m_airborne", false)):
			var c295m_v: Variant = snap.get("c295m_pos", Vector3(90.0, 2.585, -296.0))
			var c295m_p2 := Vector2((c295m_v as Vector3).x, (c295m_v as Vector3).z) if c295m_v is Vector3 else Vector2(90.0, -296.0)
			live_units.append(["C295-8901", c295m_p2, Color(0.46, 0.94, 1.0), "plane"])
		if bool(snap.get("c295_aewc_airborne", false)):
			var aewc_v: Variant = snap.get("c295_aewc_pos", Vector3(142.0, 2.585, -296.0))
			var aewc_p2 := Vector2((aewc_v as Vector3).x, (aewc_v as Vector3).z) if aewc_v is Vector3 else Vector2(142.0, -296.0)
			if bool(snap.get("c295_aewc_on_station", false)):
				var aewc_sc := _world_to_screen(aewc_p2.x, aewc_p2.y)
				if Rect2(Vector2(-32, -32), size + Vector2(64, 64)).has_point(aewc_sc):
					draw_arc(aewc_sc, 16.0, 0.0, TAU, 24, Color(0.32, 0.98, 0.74, 0.72), 1.5, true)
			live_units.append(["AEWC-8904", aewc_p2, Color(0.36, 0.98, 0.76), "radar"])
		for u in live_units:
			var up: Vector2 = u[1]
			var sp := _world_to_screen(up.x, up.y)
			if Rect2(Vector2(-20, -20), size + Vector2(40, 40)).has_point(sp):
				var ucol: Color = u[2]
				draw_circle(sp, 7.5, Color(0.02, 0.08, 0.16, 0.88))
				draw_arc(sp, 7.5, 0.0, TAU, 16, ucol, 1.2, true)
				if UIIcons != null:
					draw_texture_rect(UIIcons.get_white_icon(str(u[3])), Rect2(sp - Vector2(6.0, 6.0), Vector2(12.0, 12.0)), false, ucol)
				if font != null:
					draw_string(font, sp + Vector2(10.0, 4.0), str(u[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ucol)

		# 4B. Live 6 Offshore Fishing Boats (4 Day Deep-Sea + 2 Night Squid Boats via group "fishing_lock_and_town")
		if _fishing_town_ref == null or not is_instance_valid(_fishing_town_ref):
			var tree := get_tree()
			if tree != null:
				_fishing_town_ref = tree.get_first_node_in_group("fishing_lock_and_town")
		if _fishing_town_ref != null and _fishing_town_ref.has_method("get_fishing_boats_telemetry"):
			var boats_v: Variant = _fishing_town_ref.call("get_fishing_boats_telemetry")
			if boats_v is Array:
				var vis_rect := Rect2(Vector2(-24.0, -24.0), size + Vector2(48.0, 48.0))
				for b_item in (boats_v as Array):
					if not (b_item is Dictionary):
						continue
					var bd := b_item as Dictionary
					var bpos_v: Variant = bd.get("pos", Vector3.ZERO)
					var bp3: Vector3 = bpos_v as Vector3 if bpos_v is Vector3 else Vector3.ZERO
					var bsp := _world_to_screen(bp3.x, bp3.z)
					if not vis_rect.has_point(bsp):
						continue
					var bname := str(bd.get("name", ""))
					var is_squid := bool(bd.get("is_night_squid", false))
					var at_sea := bool(bd.get("at_sea", false))
					var lights_on := bool(bd.get("lights_on", false))
					var lbl_col := Color(0.42, 0.92, 0.98)
					if is_squid and lights_on:
						# Warm glowing yellow-green marker for active night squid-jigging boats!
						draw_circle(bsp, 10.5, Color(0.82, 1.0, 0.28, 0.24))
						draw_circle(bsp, 6.8, Color(0.86, 1.0, 0.36, 0.52))
						draw_circle(bsp, 3.8, Color(0.95, 1.0, 0.58, 1.0))
						draw_arc(bsp, 6.8, 0.0, TAU, 16, Color(0.86, 1.0, 0.38, 0.96), 1.3, true)
						lbl_col = Color(0.88, 1.0, 0.42)
					else:
						var bcol := Color(0.76, 0.90, 0.44) if is_squid else (Color(0.38, 0.92, 0.98) if at_sea else Color(0.96, 0.78, 0.36))
						lbl_col = bcol
						draw_circle(bsp, 5.8, Color(0.02, 0.08, 0.16, 0.88))
						draw_arc(bsp, 5.8, 0.0, TAU, 14, bcol, 1.2, true)
						if UIIcons != null:
							draw_texture_rect(UIIcons.get_white_icon("boat"), Rect2(bsp - Vector2(5.0, 5.0), Vector2(10.0, 10.0)), false, bcol)
					var show_boat_lbl := (at_sea and zoom_px_per_m >= 0.032) or (not at_sea and zoom_px_per_m >= 0.32)
					if font != null and show_boat_lbl and not bname.is_empty():
						draw_string(font, bsp + Vector2(9.0, 4.0), bname, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, lbl_col)

		# 4C. Live-Fire Exercise Active Tactical Targets (Triangle=AIR, Diamond=SEA, Crosshair Square=SHORE)
		_draw_exercise_targets(ex_bda, font)

		# 4D. Active KamAZ-65224 Logistics Hauling Route Overlay (if hauling mission active)
		if IslandCommandManager != null and IslandCommandManager.has_method("get_active_logistics_mission"):
			var log_m: Dictionary = IslandCommandManager.get_active_logistics_mission()
			if not log_m.is_empty():
				var l_tgt_v: Variant = log_m.get("target_pos")
				if l_tgt_v is Vector3:
					var l_tgt: Vector3 = l_tgt_v as Vector3
					var kamaz_node := _get_live_kamaz()
					var k_pos := kamaz_node.global_position if (kamaz_node != null and kamaz_node.global_position.is_finite()) else Vector3(225.65, 2.66, -214.20)
					var k_sc := _world_to_screen(k_pos.x, k_pos.z)
					var t_sc := _world_to_screen(l_tgt.x, l_tgt.z)
					var route_col := Color(1.0, 0.82, 0.28, 0.90)
					_draw_dashed_line(k_sc, t_sc, route_col, 2.0, 7.0, 5.0)
					draw_arc(t_sc, 11.0, 0.0, TAU, 20, route_col, 2.0, true)

		# 4E. Offshore Oil & Gas Complex (Subsea Pipeline, 500m Rig Safety Ring, Live Gas Flare Dot & PSV Vessel)
		var rig_sc := _world_to_screen(220.0, 2620.0)
		var spm_sc := _world_to_screen(475.0, 2690.0)
		var fso_sc := _world_to_screen(550.0, 2710.0)
		var vis_oil_rect := Rect2(Vector2(-48.0, -48.0), size + Vector2(96.0, 96.0))
		if vis_oil_rect.has_point(rig_sc) or vis_oil_rect.has_point(fso_sc):
			_draw_dashed_line(rig_sc, spm_sc, Color(1.0, 0.68, 0.24, 0.68), 1.6, 6.0, 4.0)
			_draw_dashed_line(spm_sc, fso_sc, Color(0.46, 0.88, 1.0, 0.68), 1.6, 5.0, 4.0)
			if vis_oil_rect.has_point(spm_sc):
				draw_circle(spm_sc, 3.2, Color(1.0, 0.84, 0.26, 0.92))
			var safety_r := 500.0 * zoom_px_per_m
			if safety_r >= 10.0 and vis_oil_rect.has_point(rig_sc):
				_draw_dashed_circle(rig_sc, safety_r, Color(1.0, 0.56, 0.22, 0.36), 1.2, 24)
			# Live Gas Flare status dot at SE Flare Boom tip
			var oil_mgr := get_node_or_null("/root/OilGasManager")
			var flare_lit_now := true
			var blowout_now := false
			var esd_now := false
			if oil_mgr != null:
				esd_now = bool(oil_mgr.get("esd_active")) or bool(oil_mgr.get("rig_evacuated"))
				blowout_now = bool(oil_mgr.get("blowout_alert_active"))
				flare_lit_now = bool(oil_mgr.get("flare_lit")) and not esd_now
			var flare_sc := _world_to_screen(258.0, 2646.0) if zoom_px_per_m >= 0.24 else (rig_sc + Vector2(9.5, -8.5))
			if vis_oil_rect.has_point(flare_sc):
				if blowout_now:
					draw_circle(flare_sc, 8.5, Color(1.0, 0.22, 0.14, 0.32))
					draw_circle(flare_sc, 4.5, Color(1.0, 0.34, 0.18, 0.98))
					draw_arc(flare_sc, 8.5, 0.0, TAU, 16, Color(1.0, 0.44, 0.24, 0.92), 1.4, true)
				elif flare_lit_now:
					draw_circle(flare_sc, 6.2, Color(1.0, 0.62, 0.14, 0.28))
					draw_circle(flare_sc, 3.2, Color(1.0, 0.78, 0.24, 0.98))
				else:
					draw_circle(flare_sc, 3.2, Color(0.38, 0.46, 0.54, 0.92))
					draw_arc(flare_sc, 3.8, 0.0, TAU, 12, Color(0.95, 0.36, 0.30, 0.85) if esd_now else Color(0.62, 0.72, 0.80, 0.78), 1.1, true)

		# Live PSV Supply Vessel ("PSV Trường Sa-09") marker via group "psv_supply_vessel"
		var psv_node := _get_live_psv()
		var psv_wpos := Vector3(391.5, 0.0, 72.0)
		var psv_lbl := "PSV-09"
		var psv_underway := false
		if psv_node != null and psv_node.has_method("get_world_pos"):
			var pv: Variant = psv_node.call("get_world_pos")
			if pv is Vector3 and (pv as Vector3).is_finite():
				psv_wpos = pv as Vector3
			if psv_node.has_method("get_status_label"):
				var st_s := str(psv_node.call("get_status_label"))
				psv_underway = (not st_s.contains("Neo Bến"))
		var psv_sc := _world_to_screen(psv_wpos.x, psv_wpos.z)
		if psv_underway:
			_draw_dashed_line(psv_sc, rig_sc, Color(1.0, 0.68, 0.26, 0.42), 1.4, 6.0, 5.0)
		if Rect2(Vector2(-24.0, -24.0), size + Vector2(48.0, 48.0)).has_point(psv_sc):
			var psv_col := Color(1.0, 0.66, 0.24)
			draw_circle(psv_sc, 7.2, Color(0.02, 0.08, 0.16, 0.90))
			draw_arc(psv_sc, 7.2, 0.0, TAU, 16, psv_col, 1.4, true)
			if UIIcons != null:
				draw_texture_rect(UIIcons.get_white_icon("ship"), Rect2(psv_sc - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), false, psv_col)
			if font != null:
				draw_string(font, psv_sc + Vector2(10.0, 4.0), psv_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, psv_col)

		# 4F. Active C4ISR Oil Rig Intruder Track ("BOGEY-RIG") - Pulsing Red Warning Diamond
		var c4isr_tracks_v: Variant = snap.get("c4isr_tracks", null)
		if not (c4isr_tracks_v is Array):
			var c4_tree := get_tree()
			if c4_tree != null:
				var c4_net := c4_tree.get_first_node_in_group("airspace_c4isr_network")
				if c4_net != null and is_instance_valid(c4_net) and c4_net.has_method("get_active_tracks"):
					c4isr_tracks_v = c4_net.call("get_active_tracks")
		if c4isr_tracks_v is Array:
			var bogey_vis_rect := Rect2(Vector2(-36.0, -36.0), size + Vector2(72.0, 72.0))
			var pulse := 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.008)
			for tr_v in (c4isr_tracks_v as Array):
				if not (tr_v is Dictionary):
					continue
				var tr := tr_v as Dictionary
				if not bool(tr.get("active", true)):
					continue
				var tr_type := str(tr.get("type", tr.get("ttype", "")))
				if tr_type != "BOGEY-RIG":
					continue
				var tr_pos_v: Variant = tr.get("pos", Vector3.ZERO)
				var tr_xz := Vector2((tr_pos_v as Vector3).x, (tr_pos_v as Vector3).z) if tr_pos_v is Vector3 else (tr_pos_v as Vector2 if tr_pos_v is Vector2 else Vector2.ZERO)
				var tr_sc := _world_to_screen(tr_xz.x, tr_xz.y)
				if not bogey_vis_rect.has_point(tr_sc):
					continue
				var outer_r := 11.5 + pulse * 4.5
				var outer_pts := PackedVector2Array([
					tr_sc + Vector2(0.0, -outer_r),
					tr_sc + Vector2(outer_r, 0.0),
					tr_sc + Vector2(0.0, outer_r),
					tr_sc + Vector2(-outer_r, 0.0),
					tr_sc + Vector2(0.0, -outer_r),
				])
				draw_polyline(outer_pts, Color(1.0, 0.24, 0.18, 0.42 + 0.48 * pulse), 1.8, true)
				var inner_r := 8.0
				var inner_pts := PackedVector2Array([
					tr_sc + Vector2(0.0, -inner_r),
					tr_sc + Vector2(inner_r, 0.0),
					tr_sc + Vector2(0.0, inner_r),
					tr_sc + Vector2(-inner_r, 0.0),
				])
				draw_colored_polygon(inner_pts, Color(0.95, 0.14, 0.12, 0.88))
				var inner_outline := PackedVector2Array([
					inner_pts[0], inner_pts[1], inner_pts[2], inner_pts[3], inner_pts[0],
				])
				draw_polyline(inner_outline, Color(1.0, 0.88, 0.36, 0.96), 1.6, true)
				if font != null:
					draw_string(font, tr_sc + Vector2(12.0, 4.0), "BOGEY-RIG", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.34, 0.26, 0.98))

		# 5. Landmark POIs (Vector UIIcons + clean labels; live tracking for CommanderJeep UAZ-469 & KamAZ-65224!)
		for poi in MAP_POIS:
			var pid := str(poi["id"])
			var wp := _get_poi_live_pos(poi)
			var sp := _world_to_screen(wp.x, wp.z)
			if not Rect2(Vector2(-30, -30), size + Vector2(60, 60)).has_point(sp):
				continue
			var is_sel := (not selected_poi.is_empty() and str(selected_poi.get("name", "")) == str(poi["name"]))
			var pcol: Color = poi["col"]
			var rad := 9.0 if is_sel else 7.5
			draw_circle(sp, rad, Color(0.02, 0.08, 0.16, 0.90))
			draw_arc(sp, rad, 0.0, TAU, 18, pcol, 1.4 if is_sel else 1.1, true)
			if pid == "jeep" or pid == "kamaz":
				draw_arc(sp, rad + 3.0, 0.0, TAU, 18, Color(pcol.r, pcol.g, pcol.b, 0.55), 1.3, true)
			if UIIcons != null:
				var isz := 14.0 if is_sel else 12.0
				draw_texture_rect(UIIcons.get_white_icon(str(poi["icon"])), Rect2(sp - Vector2(isz * 0.5, isz * 0.5), Vector2(isz, isz)), false, pcol)
			if is_sel:
				draw_arc(sp, 13.0, 0.0, TAU, 24, Color(1.0, 0.95, 0.45), 2.2, true)
			var skip_dup_ship_lbl := (
				(pid == "csb8002" and csb_pos.distance_to(Vector2(wp.x, wp.z)) < 45.0)
				or (pid == "hq179_pier" and hq179_pos.distance_to(Vector2(wp.x, wp.z)) < 45.0)
			)
			if font != null and not skip_dup_ship_lbl and (zoom_px_per_m > 0.22 or not bool(poi["tp"]) or ARCHIPELAGO_LABEL_IDS.has(pid)):
				draw_string(font, sp + Vector2(11.0, 4.0), str(poi["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.98, 1.0, 0.94))

		# 6. Player Position Marker
		draw_circle(p_sc, 6.5, Color(1.0, 0.98, 0.96))
		draw_arc(p_sc, 9.5, 0.0, TAU, 20, Color(0.28, 0.94, 1.0), 2.2, true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.32, 0.80, 0.96, 0.65), false, 1.6)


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

# Tab 0 Map refs
var _tab_map_vb: VBoxContainer = null
var _btn_map_isl: Button = null
var _btn_map_arch: Button = null
var _btn_map_zin: Button = null
var _btn_map_zout: Button = null
var _lbl_map_hint: Label = null
var _map_target_bar: HFlowContainer = null
var _map_target_btns: Dictionary = {} # mode_id -> Button
var _btn_map_clear_route: Button = null
var _map_tap_mode: String = "personal"
var _map_canvas: ArchipelagoMapCanvas = null
var _lbl_map_sel: Label = null
var _btn_map_pin: Button = null
var _btn_map_clear_pin: Button = null
var _btn_map_tp: Button = null
var _selected_poi: Dictionary = {}

# Tab 1 Command refs
var _tab_cmd_root: Control = null
var _tab_cmd_hb: HBoxContainer = null
var _cmd_left_sc: ScrollContainer = null
var _cmd_right_sc: ScrollContainer = null
var _cmd_left_vb: VBoxContainer = null
var _cmd_right_vb: VBoxContainer = null
var _cmd_single_sc: ScrollContainer = null
var _cmd_single_vb: VBoxContainer = null
var _cmd_is_single_col: bool = false
var _lbl_garrison_status: Label = null
var _lbl_fleet_status: Label = null
var _lbl_fc_summary: Label = null
var _fc_formation_btns: Dictionary = {} # formation_id -> Button
var _fc_roe_btns: Dictionary = {} # roe_id -> Button
var _fc_depth_btns: Dictionary = {} # int(depth_m) -> Button
var _btn_fc_ka27: Button = null
var _btn_fc_sar01: Button = null
var _btn_fc_rth: Button = null
var _fc_board_btns: Array[Button] = []
var _fc_compact_btns: Array[Button] = []
var _lbl_hq179_status: Label = null
var _btn_hq179_ka27_toggle: Button = null
var _btn_hq179_boat_toggle: Button = null
var _last_hq179_ka27_btn_tier: int = -1
var _last_fc_ka27_tier: int = -1
var _lbl_csb8002_status: Label = null
var _btn_csb_heli_toggle: Button = null
var _btn_dk1_heli_sortie: Button = null
var _lbl_c295m_status: Label = null
var _lbl_c295_aewc_status: Label = null
var _btn_c295_aewc_scramble: Button = null
var _btn_c295_aewc_recall: Button = null

# Tab 1 Logistics Warehouse & KamAZ-65224 Dispatch Card refs
var _log_stock_bars: Dictionary = {} # stock_key -> ProgressBar
var _log_stock_pct_lbls: Dictionary = {} # stock_key -> Label
var _lbl_log_route_status: Label = null
var _btn_log_dispatch: Button = null
var _btn_log_pin_gps: Button = null

# Tab 2 Civic & Offshore Oil-Gas Sub-Mode refs (keeps _top_bar strictly at 7 tabs!)
var _tab_civic_root: Control = null
var _civic_mode: String = "civic" # "civic" | "oil_gas"
var _civic_mode_bar: HBoxContainer = null
var _btn_civic_mode_life: Button = null
var _btn_civic_mode_oil: Button = null
var _civic_sc: ScrollContainer = null
var _civic_list_vb: VBoxContainer = null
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

# Tab 3 Profile & Album refs
var _profile_sc: ScrollContainer = null
var _profile_vb: VBoxContainer = null
var _photo_thumb_cache: Dictionary = {} # path -> ImageTexture
var _pending_thumb_loads: Array[Dictionary] = []
var _cmd_refresh_accum: float = 0.0

# Tab 4 Shared SettingsPanelView
var _settings_view: SettingsPanelView = null

# Tab 5 Live-Fire Exercise Designer & BDA refs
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

# Tab 6 Official Approvals (Phê Duyệt) refs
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
var _map_redraw_accum: float = 0.0
var _cmd_tab_dirty: bool = true
var _civic_tab_dirty: bool = true
var _logistics_card_dirty: bool = true
var _suppress_approvals_signal_refresh: bool = false

# Tab 1 Sub-Mode: Quản Lý Quân Lực (48) refs (keeps _top_bar strictly at 7 tabs!)
var _cmd_mode: String = "fleet" # "fleet" | "personnel"
var _cmd_mode_bar: HBoxContainer = null
var _btn_cmd_mode_fleet: Button = null
var _btn_cmd_mode_personnel: Button = null
var _cmd_fleet_container: Control = null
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

var _style_panel: StyleBoxFlat = null
var _style_card: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null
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
var _style_btn_exercise_start: StyleBoxFlat = null
var _style_chip_off: StyleBoxFlat = null
var _style_bda_cell: StyleBoxFlat = null
var _style_approval_urgent_card: StyleBoxFlat = null
var _style_approval_routine_card: StyleBoxFlat = null
var _style_approval_badge_urgent: StyleBoxFlat = null
var _style_approval_badge_routine: StyleBoxFlat = null
var _style_stock_bar_bg: StyleBoxFlat = null
var _style_stock_bar_fill_ok: StyleBoxFlat = null
var _style_stock_bar_fill_warn: StyleBoxFlat = null
var _style_stock_bar_fill_low: StyleBoxFlat = null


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
	if IslandCommandManager != null:
		if not IslandCommandManager.garrison_order_changed.is_connected(_on_garrison_order_changed):
			IslandCommandManager.garrison_order_changed.connect(_on_garrison_order_changed)
		if not IslandCommandManager.fleet_status_changed.is_connected(_refresh_command_tab):
			IslandCommandManager.fleet_status_changed.connect(_refresh_command_tab)
		if not IslandCommandManager.civic_tasks_changed.is_connected(_refresh_civic_tab):
			IslandCommandManager.civic_tasks_changed.connect(_refresh_civic_tab)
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
	_sync_approval_counts_from_manager()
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
	if IslandCommandManager != null:
		if IslandCommandManager.garrison_order_changed.is_connected(_on_garrison_order_changed):
			IslandCommandManager.garrison_order_changed.disconnect(_on_garrison_order_changed)
		if IslandCommandManager.fleet_status_changed.is_connected(_refresh_command_tab):
			IslandCommandManager.fleet_status_changed.disconnect(_refresh_command_tab)
		if IslandCommandManager.civic_tasks_changed.is_connected(_refresh_civic_tab):
			IslandCommandManager.civic_tasks_changed.disconnect(_refresh_civic_tab)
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
	_fleet_cmd_ref = null
	_exercise_dir_ref = null
	_player_ref = null
	_jeep_ref = null
	_kamaz_ref = null
	_living_ai_ref = null
	_map_target_btns.clear()
	_fc_formation_btns.clear()
	_fc_roe_btns.clear()
	_fc_depth_btns.clear()
	_fc_board_btns.clear()
	_fc_compact_btns.clear()
	_ex_scenario_btns.clear()
	_ex_force_btns.clear()
	_approval_filter_btns.clear()
	_personnel_unit_btns.clear()
	_personnel_kpi_lbls.clear()
	_log_stock_bars.clear()
	_log_stock_pct_lbls.clear()
	_oil_well_cell_lbls.clear()
	_pending_thumb_loads.clear()
	_photo_thumb_cache.clear()
	_last_hq179_ka27_btn_tier = -1
	_last_fc_ka27_tier = -1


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


func _on_garrison_order_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_refresh_command_tab()


func _on_life_data_changed() -> void:
	_sync_approval_counts_from_manager()
	if visible and _active_tab == 2:
		if _civic_mode == "oil_gas":
			_refresh_oil_gas_subpage()
		else:
			_refresh_civic_tab()
	elif visible and _active_tab == 3:
		_refresh_profile_tab()
	elif visible and _active_tab == TAB_APPROVALS:
		_refresh_approvals_tab()


func _on_oil_gas_state_changed() -> void:
	if not visible:
		return
	if _active_tab == 2 and _civic_mode == "oil_gas":
		_refresh_oil_gas_subpage()
	elif _active_tab == 0 and _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_approvals_changed(pending_count: int, urgent_count: int) -> void:
	_approval_pending_count = maxi(0, pending_count)
	_approval_urgent_count = maxi(0, urgent_count)
	_update_approval_tab_badge()
	if not _suppress_approvals_signal_refresh and visible and _active_tab == TAB_APPROVALS:
		_refresh_approvals_tab()


func _on_personnel_changed() -> void:
	_sync_personnel_mode_button_count()
	if not visible:
		return
	if _active_tab == 1 and _cmd_mode == "personnel" and not _suppress_personnel_signal_refresh:
		_refresh_personnel_tab()
	elif _active_tab == TAB_APPROVALS and not _suppress_approvals_signal_refresh:
		_refresh_approvals_tab()


func _on_logistics_mission_changed(_state: Dictionary) -> void:
	_refresh_logistics_card()
	if visible and _active_tab == 0 and _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_warehouse_stock_changed(_stock_key: String, _new_value: int) -> void:
	_refresh_logistics_card()


func _sync_approval_counts_from_manager() -> void:
	if IslandCommandManager != null and IslandCommandManager.has_method("get_approval_counts"):
		var cnt_v: Variant = IslandCommandManager.call("get_approval_counts")
		if cnt_v is Dictionary:
			var cnt := cnt_v as Dictionary
			_approval_pending_count = maxi(0, int(cnt.get("pending", 0)))
			_approval_urgent_count = maxi(0, int(cnt.get("urgent", 0)))
	_update_approval_tab_badge()


func _on_commander_stats_changed() -> void:
	if visible and _active_tab == 3:
		_refresh_profile_tab()


func _on_photo_saved(_entry: Dictionary) -> void:
	if visible and _active_tab == 3:
		_refresh_profile_tab()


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


func _make_btn(txt: String, min_sz: Vector2, style: StyleBox = null, col: Color = Color(0.95, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", col)
	var st := style if style != null else _style_btn
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(b, icon_id, 18, icon_tint)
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

	# Header + 6 App Tabs + Close Button (scales cleanly to <= 600px at 812x375 @ 1.30x!)
	_top_bar = HBoxContainer.new()
	_top_bar.add_theme_constant_override("separation", 6)
	_root_vb.add_child(_top_bar)

	for i in range(TAB_DEFS.size()):
		var ti := i
		var td: Dictionary = TAB_DEFS[i]
		var tb := _make_btn(str(td["full"]), Vector2(0, 48), _style_btn, Color(0.95, 0.99, 1.0), str(td["icon"]), td["tint"] as Color)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.clip_text = true
		tb.pressed.connect(func() -> void: select_tab(ti))
		_top_bar.add_child(tb)
		_tab_buttons.append(tb)

	_btn_close = _make_btn("Đóng", Vector2(96, 48), _style_btn_danger, Color(1.0, 0.94, 0.92), "close", Color(1.0, 0.82, 0.78))
	_btn_close.tooltip_text = "Đóng Tablet"
	_btn_close.pressed.connect(close_tablet)
	_top_bar.add_child(_btn_close)

	# Content stack (indices 0..5 preserved, index 6 = TAB_APPROVALS Phê Duyệt!)
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vb.add_child(body)

	_tab_pages.append(_build_tab_map(body))
	_tab_pages.append(_build_tab_command(body))
	_tab_pages.append(_build_tab_civic(body))
	_tab_pages.append(_build_tab_profile(body))
	_tab_pages.append(_build_tab_settings(body))
	_tab_pages.append(_build_tab_exercise(body))
	_tab_pages.append(_build_approvals_tab(body))
	select_tab(0)


# ==============================================================================
# TAB 0 — BẢN ĐỒ & GPS HẠM ĐỘI
# ==============================================================================
func _build_tab_map(parent: Control) -> Control:
	_tab_map_vb = VBoxContainer.new()
	_tab_map_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_map_vb.add_theme_constant_override("separation", 6)
	parent.add_child(_tab_map_vb)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 6)
	_tab_map_vb.add_child(toolbar)

	_btn_map_isl = _make_btn("Đảo Trường Sa", Vector2(132, 42), null, Color(0.95, 0.99, 1.0), "island", Color(0.45, 0.96, 0.65))
	_btn_map_isl.pressed.connect(func() -> void: _map_canvas.set_island_view())
	toolbar.add_child(_btn_map_isl)

	_btn_map_arch = _make_btn("Toàn Quần Đảo", Vector2(136, 42), null, Color(0.95, 0.99, 1.0), "swim", Color(0.45, 0.92, 1.0))
	_btn_map_arch.pressed.connect(func() -> void: _map_canvas.set_archipelago_view())
	toolbar.add_child(_btn_map_arch)

	_btn_map_zin = _make_btn("+", Vector2(44, 42))
	_btn_map_zin.pressed.connect(func() -> void: _map_canvas.zoom_by(1.35))
	toolbar.add_child(_btn_map_zin)

	_btn_map_zout = _make_btn("-", Vector2(44, 42))
	_btn_map_zout.pressed.connect(func() -> void: _map_canvas.zoom_by(0.74))
	toolbar.add_child(_btn_map_zout)

	_lbl_map_hint = Label.new()
	_lbl_map_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_map_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_map_hint.clip_text = true
	_lbl_map_hint.add_theme_font_size_override("font_size", 12)
	_lbl_map_hint.add_theme_color_override("font_color", Color(0.72, 0.90, 0.98))
	_lbl_map_hint.text = "2 ngón thu phóng · Kéo di chuyển · Chọn mục tiêu chạm bên dưới để Ghim GPS hoặc Vẽ Tuyến Hạm Đội"
	toolbar.add_child(_lbl_map_hint)

	# Compact touch-friendly map-tap target selector bar right above ArchipelagoMapCanvas
	_map_target_bar = HFlowContainer.new()
	_map_target_bar.add_theme_constant_override("h_separation", 4)
	_map_target_bar.add_theme_constant_override("v_separation", 4)
	_tab_map_vb.add_child(_map_target_bar)

	for td in MAP_TARGET_DEFS:
		var mode_id := str(td["id"])
		var b_tgt := _make_btn(str(td["label"]), Vector2(0, 38), _style_btn_compact, Color(0.95, 0.99, 1.0), str(td["icon"]), td["tint"] as Color)
		b_tgt.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(b_tgt, str(td["icon"]), 14, td["tint"] as Color)
		b_tgt.add_theme_constant_override("h_separation", 4)
		b_tgt.pressed.connect(func() -> void: _select_map_tap_mode(mode_id))
		_map_target_bar.add_child(b_tgt)
		_map_target_btns[mode_id] = b_tgt

	_btn_map_clear_route = _make_btn("Xóa Tuyến", Vector2(0, 38), _style_btn_compact_danger, Color(1.0, 0.92, 0.90), "close", Color(1.0, 0.68, 0.62))
	_btn_map_clear_route.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(_btn_map_clear_route, "close", 13, Color(1.0, 0.68, 0.62))
	_btn_map_clear_route.add_theme_constant_override("h_separation", 4)
	_btn_map_clear_route.pressed.connect(_on_clear_map_routes)
	_map_target_bar.add_child(_btn_map_clear_route)

	_map_canvas = ArchipelagoMapCanvas.new()
	_map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map_canvas.poi_selected.connect(_on_map_poi_selected)
	_map_canvas.fleet_map_tapped.connect(_on_fleet_map_tapped)
	_tab_map_vb.add_child(_map_canvas)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 6)
	_tab_map_vb.add_child(foot)

	_lbl_map_sel = Label.new()
	_lbl_map_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_map_sel.clip_text = true
	_lbl_map_sel.add_theme_font_size_override("font_size", 13)
	_lbl_map_sel.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	_lbl_map_sel.text = "Chạm vào bất kỳ công trình, đảo vệ tinh hoặc điểm biển trên bản đồ..."
	foot.add_child(_lbl_map_sel)

	_btn_map_pin = _make_btn("Ghim GPS", Vector2(124, 42), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
	_btn_map_pin.disabled = true
	_btn_map_pin.pressed.connect(_on_pin_selected_poi)
	foot.add_child(_btn_map_pin)

	_btn_map_clear_pin = _make_btn("Bỏ Ghim", Vector2(106, 42), null, Color(0.95, 0.99, 1.0), "close", Color(1.0, 0.65, 0.60))
	_btn_map_clear_pin.pressed.connect(func() -> void:
		GameState.clear_gps_pin()
		_map_canvas.queue_redraw()
	)
	foot.add_child(_btn_map_clear_pin)

	_btn_map_tp = _make_btn("Đi Nhanh", Vector2(120, 42), _style_btn_active, Color(0.95, 0.99, 1.0), "bolt", Color(0.45, 0.95, 1.0))
	_btn_map_tp.disabled = true
	_btn_map_tp.pressed.connect(_on_fast_travel_selected_poi)
	foot.add_child(_btn_map_tp)

	_select_map_tap_mode("personal")
	return _tab_map_vb


func _ship_display_name(ship_id: String) -> String:
	match ship_id:
		"hq179": return "HQ-179"
		"csb8002": return "CSB 8002"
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
		var st := _style_btn_compact
		if is_sel:
			match str(k):
				"hq179": st = _style_btn_compact_gold
				"csb8002": st = _style_btn_compact_cyan
				"kilo636": st = _style_btn_compact_emerald
				"fleet": st = _style_btn_compact_gold
				_: st = _style_btn_compact_active
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
	if _lbl_map_sel != null:
		match mode_id:
			"personal":
				_lbl_map_sel.text = "Chế độ Cá Nhân: Chạm điểm trên bản đồ để Ghim GPS hoặc Đi Nhanh."
			"fleet":
				_lbl_map_sel.text = "Chế độ Biên Đội: Chạm mặt biển trên bản đồ để điều toàn Biên đội hành trình."
			_:
				_lbl_map_sel.text = "Chế độ %s: Chạm mặt biển trên bản đồ để thêm tối đa 4 điểm tuyến hành trình." % _ship_display_name(mode_id)


func _on_fleet_map_tapped(mode: String, world_xz: Vector2) -> void:
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	var fcm := _get_fleet_command_manager()
	if fcm == null:
		if _lbl_map_sel != null:
			_lbl_map_sel.text = "Hệ thống điều hành Biên đội chưa sẵn sàng."
		return
	if mode == "fleet":
		if fcm.has_method("command_fleet_waypoint"):
			fcm.call("command_fleet_waypoint", world_xz, false)
		if _lbl_map_sel != null:
			_lbl_map_sel.text = "Biên Đội -> Đặt điểm hành trình (X: %.0f, Z: %.0f)" % [world_xz.x, world_xz.y]
	else:
		var added := false
		if fcm.has_method("add_ship_waypoint"):
			added = bool(fcm.call("add_ship_waypoint", mode, world_xz, false))
		var sname := _ship_display_name(mode)
		if _lbl_map_sel != null:
			if added:
				_lbl_map_sel.text = "%s -> Đã thêm điểm tuyến (X: %.0f, Z: %.0f)" % [sname, world_xz.x, world_xz.y]
			else:
				_lbl_map_sel.text = "%s: Tuyến đã đủ 4 điểm hoặc tọa độ không hợp lệ (X: %.0f, Z: %.0f)" % [sname, world_xz.x, world_xz.y]
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_clear_map_routes() -> void:
	var fcm := _get_fleet_command_manager()
	if fcm == null:
		if _lbl_map_sel != null:
			_lbl_map_sel.text = "Hệ thống điều hành Biên đội chưa sẵn sàng."
		return
	if _map_tap_mode in ["hq179", "csb8002", "kilo636"]:
		if fcm.has_method("clear_ship_waypoints"):
			fcm.call("clear_ship_waypoints", _map_tap_mode)
		if _lbl_map_sel != null:
			_lbl_map_sel.text = "Đã xóa tuyến hành trình của %s." % _ship_display_name(_map_tap_mode)
	else:
		if fcm.has_method("clear_all_waypoints"):
			fcm.call("clear_all_waypoints")
		if _lbl_map_sel != null:
			_lbl_map_sel.text = "Đã xóa toàn bộ tuyến hành trình Biên đội."
	if _map_canvas != null:
		_map_canvas.queue_redraw()


func _on_map_poi_selected(poi: Dictionary) -> void:
	_selected_poi = poi
	var wp: Vector3 = poi["pos"]
	_lbl_map_sel.text = "%s  (X: %.0f, Z: %.0f)" % [str(poi.get("name", "")), wp.x, wp.z]
	_btn_map_pin.disabled = false
	_btn_map_tp.disabled = not bool(poi.get("tp", false))


func _on_pin_selected_poi() -> void:
	if _selected_poi.is_empty():
		return
	var nm := str(_selected_poi["name"])
	var pin_pos := _selected_poi["pos"] as Vector3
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
	if _lbl_map_sel != null and _lbl_map_sel.text.find("Chạy GPS") == -1:
		_lbl_map_sel.text = "Đã ghim GPS: %s" % nm
	_map_canvas.queue_redraw()


func show_map_hint(msg: String) -> void:
	if _lbl_map_sel != null and not msg.is_empty():
		_lbl_map_sel.text = msg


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
# TAB 1 — CHỈ HUY ĐẢO & HẠM ĐỘI (+ SUB-MODE: QUẢN LÝ QUÂN LỰC 48 QUÂN NHÂN)
# ==============================================================================
func _build_tab_command(parent: Control) -> Control:
	_tab_cmd_root = Control.new()
	_tab_cmd_root.name = "TabCommandRoot"
	_tab_cmd_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_tab_cmd_root)

	var cmd_outer_vb := VBoxContainer.new()
	cmd_outer_vb.name = "TabCommandOuterVBox"
	cmd_outer_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cmd_outer_vb.add_theme_constant_override("separation", 6)
	_tab_cmd_root.add_child(cmd_outer_vb)

	# Sleek 2-button Segmented Mode Bar (keeps top bar strictly at 7 tabs!)
	_cmd_mode_bar = HBoxContainer.new()
	_cmd_mode_bar.name = "CommandModeBar"
	_cmd_mode_bar.add_theme_constant_override("separation", 6)
	cmd_outer_vb.add_child(_cmd_mode_bar)

	_btn_cmd_mode_fleet = _make_btn("Chỉ Huy Đảo & Hạm Đội", Vector2(0, 40), _style_btn_compact_active, Color(1.0, 0.96, 0.74), "hq", Color(1.0, 0.88, 0.40))
	_btn_cmd_mode_fleet.name = "BtnCmdModeFleet"
	_btn_cmd_mode_fleet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_cmd_mode_fleet.add_theme_font_size_override("font_size", 13)
	_btn_cmd_mode_fleet.pressed.connect(func() -> void: set_command_mode("fleet"))
	_cmd_mode_bar.add_child(_btn_cmd_mode_fleet)

	_btn_cmd_mode_personnel = _make_btn("Quản Lý Quân Lực (48)", Vector2(0, 40), _style_btn_compact, Color(0.92, 0.97, 1.0), "rank_star", Color(0.98, 0.84, 0.36))
	_btn_cmd_mode_personnel.name = "BtnCmdModePersonnel"
	_btn_cmd_mode_personnel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_cmd_mode_personnel.add_theme_font_size_override("font_size", 13)
	_btn_cmd_mode_personnel.pressed.connect(func() -> void: set_command_mode("personnel"))
	_cmd_mode_bar.add_child(_btn_cmd_mode_personnel)

	var cmd_content_stack := Control.new()
	cmd_content_stack.name = "CommandContentStack"
	cmd_content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cmd_outer_vb.add_child(cmd_content_stack)

	_cmd_fleet_container = Control.new()
	_cmd_fleet_container.name = "CommandFleetContainer"
	_cmd_fleet_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cmd_content_stack.add_child(_cmd_fleet_container)

	_tab_cmd_hb = HBoxContainer.new()
	_tab_cmd_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tab_cmd_hb.add_theme_constant_override("separation", 12)
	_cmd_fleet_container.add_child(_tab_cmd_hb)

	# Unified 1-column ScrollContainer used automatically on narrow/ultra_compact screens (safe_w < 740px)
	_cmd_single_sc = ScrollContainer.new()
	_cmd_single_sc.name = "TabCommandSingleScroll"
	_cmd_single_sc.scroll_deadzone = 18
	_cmd_single_sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cmd_single_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cmd_single_sc.visible = false
	_cmd_fleet_container.add_child(_cmd_single_sc)

	_cmd_single_vb = VBoxContainer.new()
	_cmd_single_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_single_vb.add_theme_constant_override("separation", 10)
	_cmd_single_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	_cmd_single_sc.add_child(_cmd_single_vb)

	# LEFT COLUMN: 5 Garrison Orders on Island
	_cmd_left_sc = ScrollContainer.new()
	_cmd_left_sc.scroll_deadzone = 18
	_cmd_left_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_left_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_cmd_hb.add_child(_cmd_left_sc)

	_cmd_left_vb = VBoxContainer.new()
	_cmd_left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_left_vb.add_theme_constant_override("separation", 7)
	_cmd_left_sc.add_child(_cmd_left_vb)
	var left_vb := _cmd_left_vb

	var h_gar := _wrap_icon_label(UIIcons.make_icon_label("hq", "5 LỆNH CHỈ HUY BỘ ĐỘI TRÊN ĐẢO (Hiệu ứng 3D tức thì)", 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 18))
	left_vb.add_child(h_gar)

	_lbl_garrison_status = Label.new()
	_lbl_garrison_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_garrison_status.add_theme_font_size_override("font_size", 12)
	_lbl_garrison_status.add_theme_color_override("font_color", Color(0.48, 0.96, 0.74))
	left_vb.add_child(_lbl_garrison_status)

	for o in IslandCommandManager.GARRISON_ORDERS:
		var oid: String = str(o["id"])
		var st := _style_btn_danger if oid == "combat_alert" else _style_btn
		var ico_tint := Color(1.0, 0.65, 0.56) if oid == "combat_alert" else Color(1.0, 0.88, 0.44)
		var b := _make_btn("%s\n%s" % [o["title"], o["desc"]], Vector2(0, 56), st, Color(0.95, 0.99, 1.0), str(o["icon"]), ico_tint)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void: IslandCommandManager.issue_garrison_order(oid))
		left_vb.add_child(b)

	var b_norm := _make_btn("Kết thúc lệnh · Trở về lịch sinh hoạt 24h", Vector2(0, 44), _style_card, Color(0.95, 0.99, 1.0), "shield", Color(0.54, 0.94, 0.84))
	b_norm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_norm.pressed.connect(func() -> void: IslandCommandManager.clear_garrison_order())
	left_vb.add_child(b_norm)

	_build_logistics_warehouse_card(left_vb)

	# RIGHT COLUMN: Fleet Command Center + Autonomous Fleet & Aviation Orders
	_cmd_right_sc = ScrollContainer.new()
	_cmd_right_sc.scroll_deadzone = 18
	_cmd_right_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_right_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_cmd_hb.add_child(_cmd_right_sc)

	_cmd_right_vb = VBoxContainer.new()
	_cmd_right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_right_vb.add_theme_constant_override("separation", 7)
	_cmd_right_sc.add_child(_cmd_right_vb)
	var right_vb := _cmd_right_vb

	var h_flt := _wrap_icon_label(UIIcons.make_icon_label("anchor", "ĐIỀU ĐỘNG HẠM ĐỘI & KHÔNG QUÂN TRƯỜNG SA", 14, Color(0.44, 0.92, 1.0), Color(0.44, 0.92, 1.0), 18))
	right_vb.add_child(h_flt)

	_lbl_fleet_status = Label.new()
	_lbl_fleet_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_fleet_status.add_theme_font_size_override("font_size", 13)
	_lbl_fleet_status.add_theme_color_override("font_color", Color(0.76, 0.92, 0.98))
	right_vb.add_child(_lbl_fleet_status)

	_build_fleet_command_card(right_vb)

	_add_fleet_card(right_vb, "submarine", "Tàu Ngầm Kilo 636 HQ-182 Hà Nội (Thuyền phó AI)", [
		["Chỉ Huy Trực Tiếp Kilo 636", "ssn189", "direct_pilot", "helm"],
		["Tuần tra Tuyến Bắc", "ssn189", "north_patrol", "compass"],
		["Cứu hộ ngoài khơi", "ssn189", "rescue", "sos"],
		["Về neo Cầu Cảng 1", "ssn189", "recall", "anchor"],
	])
	_build_hq179_fleet_card(right_vb)
	_build_csb8002_fleet_card(right_vb)
	_add_fleet_card(right_vb, "missile", "Biên Đội Tàu Tên Lửa Molniya 1241.8 (375 · 377 · 378)", [
		["Báo cáo trực chiến", "hq377", "status", "radio"],
	])
	_add_fleet_card(right_vb, "gift", "Tàu Vận Tải & Tiếp Tế HQ-571 Trường Sa", [
		["Gọi chuyến hàng & quà khẩn cấp từ đất liền", "hq561", "urgent_supply", "ship"],
	])
	_add_fleet_card(right_vb, "plane", "Không Quân Hải Quân & Flycam (CASA-212 · EC-225 · VN-8618 · Flycam)", [
		["CASA-212 Trinh sát biển", "casa212", "recon_sortie", "plane"],
		["Chuẩn bị EC-225 đón Thủ Trưởng", "ec225", "standby_commander", "helicopter"],
		["Điều Động Chuyến Bay Tiếp Tế DK1", "dk1_heli", "supply_sortie", "helicopter"],
		["Tung Flycam Cá Nhân (F6)", "flycam", "deploy", "drone"],
	])
	_build_c295m_fleet_card(right_vb)
	_build_c295_aewc_fleet_card(right_vb)

	_apply_scroll_pass_filters(left_vb)
	_apply_scroll_pass_filters(right_vb)
	TouchScrollGuard.install(_cmd_left_sc)
	TouchScrollGuard.refresh_children(_cmd_left_sc)
	TouchScrollGuard.install(_cmd_right_sc)
	TouchScrollGuard.refresh_children(_cmd_right_sc)

	# Build sibling Personnel Management sub-panel inside Tab 1 (hidden until toggled)
	_personnel_panel = Control.new()
	_personnel_panel.name = "PersonnelManagementPanel"
	_personnel_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_personnel_panel.visible = false
	cmd_content_stack.add_child(_personnel_panel)
	_build_personnel_subpanel(_personnel_panel)
	_sync_cmd_mode_visuals()
	return _tab_cmd_root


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

	# 2. Unit Filter Pills in HFlowContainer (matches exact IslandCommandManager unit_id codes)
	var unit_flow := HFlowContainer.new()
	unit_flow.name = "PersonnelUnitFilterFlow"
	unit_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_flow.add_theme_constant_override("h_separation", 5)
	unit_flow.add_theme_constant_override("v_separation", 5)
	_personnel_vb.add_child(unit_flow)

	_personnel_unit_btns.clear()
	for udef in PERSONNEL_UNIT_FILTER_DEFS:
		var uid := str(udef["id"])
		var utint := udef["tint"] as Color
		var ub := _make_btn(str(udef["label"]), Vector2(0, 38), _style_btn_compact, Color(0.94, 0.98, 1.0), str(udef["icon"]), utint)
		ub.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(ub, str(udef["icon"]), 14, utint)
		ub.add_theme_constant_override("h_separation", 4)
		ub.pressed.connect(func() -> void:
			_personnel_unit_filter = uid
			_expanded_post_npc_id = ""
			_refresh_personnel_tab()
		)
		unit_flow.add_child(ub)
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
		select_tab(TAB_APPROVALS)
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
	var norm := "personnel" if mode == "personnel" else "fleet"
	if _cmd_mode == norm:
		if norm == "personnel" and visible and _active_tab == 1:
			_refresh_personnel_tab()
		return
	_cmd_mode = norm
	_expanded_post_npc_id = ""
	_sync_cmd_mode_visuals()
	if _cmd_mode == "personnel":
		_refresh_personnel_tab()
	else:
		_refresh_command_tab()


func open_personnel_tab() -> void:
	_cmd_mode = "personnel"
	_expanded_post_npc_id = ""
	_sync_cmd_mode_visuals()
	open_tablet(1)


func _sync_cmd_mode_visuals() -> void:
	var is_pers := (_cmd_mode == "personnel")
	if _cmd_fleet_container != null:
		_cmd_fleet_container.visible = not is_pers
	if _personnel_panel != null:
		_personnel_panel.visible = is_pers
	if _btn_cmd_mode_fleet != null:
		var st_f := _style_btn_compact_active if not is_pers else _style_btn_compact
		_btn_cmd_mode_fleet.add_theme_stylebox_override("normal", st_f)
		_btn_cmd_mode_fleet.add_theme_stylebox_override("hover", st_f)
		_btn_cmd_mode_fleet.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if not is_pers else Color(0.86, 0.94, 1.0))
	if _btn_cmd_mode_personnel != null:
		var st_p := _style_btn_compact_gold if is_pers else _style_btn_compact
		_btn_cmd_mode_personnel.add_theme_stylebox_override("normal", st_p)
		_btn_cmd_mode_personnel.add_theme_stylebox_override("hover", st_p)
		_btn_cmd_mode_personnel.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_pers else Color(0.86, 0.94, 1.0))
	_sync_personnel_mode_button_count()


func _sync_personnel_mode_button_count() -> void:
	if _btn_cmd_mode_personnel == null:
		return
	var total_n := 48
	if IslandCommandManager != null and IslandCommandManager.has_method("get_personnel_summary"):
		var sum_v: Variant = IslandCommandManager.call("get_personnel_summary")
		if sum_v is Dictionary:
			var t := int((sum_v as Dictionary).get("total", 0))
			if t > 0:
				total_n = t
	_btn_cmd_mode_personnel.text = "Quản Lý Quân Lực (%d)" % total_n


func _sync_personnel_unit_buttons(unit_breakdown: Dictionary, total_cnt: int) -> void:
	for udef in PERSONNEL_UNIT_FILTER_DEFS:
		var uid := str(udef["id"])
		var ub := _personnel_unit_btns.get(uid, null) as Button
		if ub == null:
			continue
		var cnt := total_cnt if uid == "all" else int(unit_breakdown.get(uid, 0))
		ub.text = "%s (%d)" % [str(udef["label"]), cnt]
		var is_sel := (uid == _personnel_unit_filter)
		var st := _style_btn_compact_gold if is_sel else _style_btn_compact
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

	if _btn_cmd_mode_personnel != null:
		_btn_cmd_mode_personnel.text = "Quản Lý Quân Lực (%d)" % (total_n if total_n > 0 else 48)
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

	_sync_personnel_unit_buttons(breakdown, total_n)

	for c in _personnel_list_vb.get_children():
		_personnel_list_vb.remove_child(c)
		c.queue_free()

	var roster: Array = []
	if IslandCommandManager != null and IslandCommandManager.has_method("get_personnel_roster"):
		var rv: Variant = IslandCommandManager.call("get_personnel_roster", _personnel_unit_filter)
		if rv is Array:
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
			var at_max := bool(s.get("at_max_rank", next_rank_lbl.is_empty()))
			var is_qncn := bool(s.get("is_qncn", false))
			var unit_lbl := str(s.get("unit_label", ""))
			var role_title := str(s.get("role_title", ""))
			var post_id := str(s.get("assigned_post_id", "default"))
			var post_lbl := str(s.get("assigned_post_label", "Đơn vị gốc"))
			var duty_days := int(s.get("duty_days", 1))
			var merit := int(s.get("merit", 0))
			var merit_req := maxi(1, int(s.get("merit_req", 60)))
			var eligible := bool(s.get("eligible", false))
			var has_pending := bool(s.get("has_pending_dossier", false))
			var promo_cnt := int(s.get("promoted_count", 0))
			var wpos: Vector3 = s.get("world_pos", Vector3(0.0, 2.52, -138.0)) as Vector3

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
			elif eligible and not next_rank_lbl.is_empty():
				badge_txt = "ĐỦ ĐK: %s -> %s" % [rank_lbl, next_rank_lbl]
			elif not at_max and not next_rank_lbl.is_empty():
				badge_txt = "%s -> %s" % [rank_lbl, next_rank_lbl]
			else:
				badge_txt = "%s (TRẦN)" % rank_lbl

			var badge_p := PanelContainer.new()
			badge_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			badge_p.add_theme_stylebox_override("panel", _style_approval_badge_routine)
			top_row.add_child(badge_p)

			var badge_l := Label.new()
			badge_l.text = badge_txt
			badge_l.add_theme_font_size_override("font_size", 10)
			badge_l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44) if (eligible or has_pending) else Color(0.80, 0.94, 1.0))
			badge_p.add_child(badge_l)

			# Info line: Role · Unit · Live Post · Duty Days
			var promo_tag := (" · Đã thăng %d lần" % promo_cnt) if promo_cnt > 0 else ""
			var qncn_tag := " [QNCN]" if is_qncn else ""
			var meta_lbl := Label.new()
			meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			meta_lbl.add_theme_font_size_override("font_size", 11)
			meta_lbl.add_theme_color_override("font_color", Color(0.72, 0.90, 0.98))
			meta_lbl.text = "%s%s · %s · Trực tại: %s · %d ngày công tác%s" % [role_title, qncn_tag, unit_lbl, post_lbl, duty_days, promo_tag]
			cvb.add_child(meta_lbl)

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
				b_promo = _make_btn("Chờ Ký -> Tab Phê Duyệt", Vector2(158, 38), _style_btn_compact_active, Color(1.0, 0.95, 0.66), "promotion", Color(1.0, 0.88, 0.36))
				b_promo.add_theme_font_size_override("font_size", 11)
				b_promo.pressed.connect(func() -> void:
					_approval_filter = "personnel"
					_sync_approval_filter_buttons()
					select_tab(TAB_APPROVALS)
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


func _set_cmd_tab_single_column(single_col: bool) -> void:
	if _cmd_left_vb == null or _cmd_right_vb == null or _cmd_single_vb == null:
		return
	if _cmd_is_single_col == single_col:
		return
	_cmd_is_single_col = single_col
	if single_col:
		_detach_scroll_guard(_cmd_left_sc)
		_detach_scroll_guard(_cmd_right_sc)
		if _cmd_left_vb.get_parent() != _cmd_single_vb:
			_cmd_left_vb.reparent(_cmd_single_vb, false)
		if _cmd_right_vb.get_parent() != _cmd_single_vb:
			_cmd_right_vb.reparent(_cmd_single_vb, false)
		_cmd_single_sc.visible = true
		_tab_cmd_hb.visible = false
		TouchScrollGuard.install(_cmd_single_sc)
		TouchScrollGuard.refresh_children(_cmd_single_sc)
	else:
		_detach_scroll_guard(_cmd_single_sc)
		if _cmd_left_vb.get_parent() != _cmd_left_sc:
			_cmd_left_vb.reparent(_cmd_left_sc, false)
		if _cmd_right_vb.get_parent() != _cmd_right_sc:
			_cmd_right_vb.reparent(_cmd_right_sc, false)
		_cmd_single_sc.visible = false
		_tab_cmd_hb.visible = true
		TouchScrollGuard.install(_cmd_left_sc)
		TouchScrollGuard.refresh_children(_cmd_left_sc)
		TouchScrollGuard.install(_cmd_right_sc)
		TouchScrollGuard.refresh_children(_cmd_right_sc)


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
		var b := _make_btn(str(fd["label"]), Vector2(0, 44), _style_btn_compact, Color(0.95, 0.99, 1.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			var fcm := _get_fleet_command_manager()
			if fcm != null and fcm.has_method("command_formation"):
				fcm.call("command_formation", fid, Vector2.INF)
			_refresh_command_tab()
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
		var b := _make_btn(str(rd["label"]), Vector2(0, 44), _style_btn_compact, Color(0.95, 0.99, 1.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			var fcm := _get_fleet_command_manager()
			if fcm != null and fcm.has_method("set_roe"):
				fcm.call("set_roe", rid)
			_refresh_command_tab()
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
			_refresh_command_tab()
		)
		depth_grid.add_child(b)
		_fc_depth_btns[int(round(dm))] = b
		_fc_compact_btns.append(b)

	# 4. Naval Aviation & Fleet Recall (3-col Grid)
	vb.add_child(_make_fc_sublabel("Không Quân / Thu Hồi Biên Đội:"))
	var air_grid := GridContainer.new()
	air_grid.columns = 3
	air_grid.add_theme_constant_override("h_separation", 5)
	air_grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(air_grid)

	_btn_fc_ka27 = _make_btn("Ka-27PL", Vector2(0, 44), _style_btn_compact, Color(0.95, 0.99, 1.0), "helicopter", Color(0.46, 0.98, 0.90))
	_btn_fc_ka27.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fc_ka27.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_fc_ka27.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(_btn_fc_ka27, "helicopter", 14, Color(0.46, 0.98, 0.90))
	_btn_fc_ka27.add_theme_constant_override("h_separation", 4)
	_btn_fc_ka27.pressed.connect(func() -> void:
		var fcm := _get_fleet_command_manager()
		if fcm != null and fcm.has_method("command_launch_or_recall_heli"):
			fcm.call("command_launch_or_recall_heli", "ka27pl")
		else:
			IslandCommandManager.issue_fleet_order("hq179", "ka27_toggle")
		_refresh_command_tab()
	)
	air_grid.add_child(_btn_fc_ka27)
	_fc_compact_btns.append(_btn_fc_ka27)

	_btn_fc_sar01 = _make_btn("SAR-01", Vector2(0, 44), _style_btn_compact, Color(0.95, 0.99, 1.0), "helicopter", Color(1.0, 0.88, 0.42))
	_btn_fc_sar01.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fc_sar01.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_fc_sar01.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(_btn_fc_sar01, "helicopter", 14, Color(1.0, 0.88, 0.42))
	_btn_fc_sar01.add_theme_constant_override("h_separation", 4)
	_btn_fc_sar01.pressed.connect(func() -> void:
		var fcm := _get_fleet_command_manager()
		if fcm != null and fcm.has_method("command_launch_or_recall_heli"):
			fcm.call("command_launch_or_recall_heli", "sar01")
		else:
			IslandCommandManager.issue_fleet_order("csb8002", "csb_heli_toggle")
		_refresh_command_tab()
	)
	air_grid.add_child(_btn_fc_sar01)
	_fc_compact_btns.append(_btn_fc_sar01)

	_btn_fc_rth = _make_btn("Biên Đội Về Cảng", Vector2(0, 44), _style_btn_compact_danger, Color(1.0, 0.94, 0.92), "anchor", Color(1.0, 0.72, 0.62))
	_btn_fc_rth.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fc_rth.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_fc_rth.add_theme_font_size_override("font_size", 12)
	UIIcons.apply_button_icon(_btn_fc_rth, "anchor", 14, Color(1.0, 0.72, 0.62))
	_btn_fc_rth.add_theme_constant_override("h_separation", 4)
	_btn_fc_rth.pressed.connect(func() -> void:
		var fcm := _get_fleet_command_manager()
		if fcm != null and fcm.has_method("command_fleet_return_to_harbor"):
			fcm.call("command_fleet_return_to_harbor")
		_refresh_command_tab()
		if _map_canvas != null:
			_map_canvas.queue_redraw()
	)
	air_grid.add_child(_btn_fc_rth)
	_fc_compact_btns.append(_btn_fc_rth)

	# 5. Quick-Board Bridge Row ("Lên Cầu Lái Ngay")
	vb.add_child(_make_fc_sublabel("Lên Cầu Lái Ngay:", Color(1.0, 0.90, 0.46)))
	var board_grid := GridContainer.new()
	board_grid.columns = 3
	board_grid.add_theme_constant_override("h_separation", 5)
	board_grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(board_grid)

	for bd in [
		["HQ-179", "hq179", "ship", _style_btn_compact_gold, Color(1.0, 0.94, 0.56), Color(1.0, 0.86, 0.28)],
		["CSB 8002", "csb8002", "csb", _style_btn_compact_cyan, Color(0.92, 0.99, 1.0), Color(0.28, 0.90, 1.0)],
		["Kilo 636", "kilo636", "submarine", _style_btn_compact_emerald, Color(0.92, 1.0, 0.96), Color(0.26, 0.98, 0.72)],
	]:
		var sid := str(bd[1])
		var bb := _make_btn(str(bd[0]), Vector2(0, 44), bd[3], bd[4] as Color, str(bd[2]), bd[5] as Color)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bb.add_theme_font_size_override("font_size", 12)
		UIIcons.apply_button_icon(bb, str(bd[2]), 14, bd[5] as Color)
		bb.add_theme_constant_override("h_separation", 4)
		bb.pressed.connect(func() -> void:
			close_tablet()
			board_ship_bridge_requested.emit(sid)
		)
		board_grid.add_child(bb)
		_fc_board_btns.append(bb)
		_fc_compact_btns.append(bb)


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
	_lbl_hq179_status.add_theme_font_size_override("font_size", 13)
	_lbl_hq179_status.add_theme_color_override("font_color", Color(0.84, 0.96, 1.0))
	_lbl_hq179_status.text = "Trạng thái: Neo Cầu Cảng HQ-179 · HDG 180° · 0.0 kt | Ka-27PL: Trong Hầm"
	vb.add_child(_lbl_hq179_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	for a in [
		["Tuần Tra Biển Đông", "hq179", "patrol", _style_btn_gold, "compass"],
		["Về Cầu Cảng HQ-179", "hq179", "return", _style_btn, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(146, 44), a[3], Color(0.96, 0.99, 1.0), str(a[4]), Color(1.0, 0.88, 0.46))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void:
			IslandCommandManager.issue_fleet_order(uid, mid)
			_refresh_command_tab()
		)
		flow.add_child(b)

	_btn_hq179_ka27_toggle = _make_btn("Ka-27PL Săn Ngầm", Vector2(168, 44), _style_btn, Color(0.95, 0.99, 1.0), "helicopter", Color(0.46, 0.98, 0.90))
	_btn_hq179_ka27_toggle.name = "BtnHQ179Ka27Toggle"
	_btn_hq179_ka27_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_hq179_ka27_toggle.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("hq179", "ka27_toggle")
		_refresh_command_tab()
	)
	flow.add_child(_btn_hq179_ka27_toggle)

	_btn_hq179_boat_toggle = _make_btn("Hạ/Thu Xuồng HQ-179-01", Vector2(182, 44), _style_btn, Color(0.95, 0.99, 1.0), "boat", Color(0.56, 0.94, 1.0))
	_btn_hq179_boat_toggle.name = "BtnHQ179BoatToggle"
	_btn_hq179_boat_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_hq179_boat_toggle.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("hq179", "boat_toggle")
		_refresh_command_tab()
	)
	flow.add_child(_btn_hq179_boat_toggle)


func _build_csb8002_fleet_card(parent: VBoxContainer) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	parent.add_child(card)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	var lbl := _wrap_icon_label(UIIcons.make_icon_label("csb", "Tàu CSB 8002 · DN-2000", 13, Color(1.0, 0.78, 0.42), Color(1.0, 0.72, 0.34), 17))
	vb.add_child(lbl)

	_lbl_csb8002_status = Label.new()
	_lbl_csb8002_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_csb8002_status.add_theme_font_size_override("font_size", 13)
	_lbl_csb8002_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_csb8002_status.text = "Trạng thái: Neo Cầu Cảng 3 · HDG 180° · 0.0 kt | SAR: Đậu Sàn Đáp"
	vb.add_child(_lbl_csb8002_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	for a in [
		["Tuần Tra Trường Sa", "csb8002", "patrol", _style_btn, "compass"],
		["Ra DK1/15", "csb8002", "dk1", _style_btn, "dk1"],
		["Cứu Hộ Ngoài Khơi", "csb8002", "rescue", _style_btn_gold, "sos"],
		["Về Cầu Cảng 3", "csb8002", "return", _style_btn, "anchor"],
	]:
		var uid: String = str(a[1])
		var mid: String = str(a[2])
		var b := _make_btn(str(a[0]), Vector2(128, 44), a[3], Color(0.95, 0.99, 1.0), str(a[4]), Color(0.75, 0.95, 1.0))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func() -> void: IslandCommandManager.issue_fleet_order(uid, mid))
		flow.add_child(b)

	_btn_csb_heli_toggle = _make_btn("Trực Thăng SAR Tuần Tra/Về Tàu", Vector2(204, 44), _style_btn, Color(0.95, 0.99, 1.0), "helicopter", Color(1.0, 0.86, 0.42))
	_btn_csb_heli_toggle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_csb_heli_toggle.pressed.connect(func() -> void: IslandCommandManager.issue_fleet_order("csb8002", "csb_heli_toggle"))
	flow.add_child(_btn_csb_heli_toggle)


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
	_lbl_c295m_status.add_theme_font_size_override("font_size", 13)
	_lbl_c295m_status.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_c295m_status.text = "Trạng thái: Đậu Sân Đỗ S1"
	vb.add_child(_lbl_c295m_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	var btn_supply := _make_btn("Bay Tiếp Tế", Vector2(134, 48), _style_btn, Color(0.95, 0.99, 1.0), "plane", Color(0.62, 0.95, 1.0))
	btn_supply.name = "BtnC295MSupply"
	btn_supply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_supply.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295m", "supply_flight")
		_refresh_command_tab()
	)
	flow.add_child(btn_supply)

	var btn_medevac := _make_btn("Cấp Cứu MEDEVAC", Vector2(170, 48), _style_btn_gold, Color(1.0, 0.96, 0.76), "sos", Color(1.0, 0.72, 0.48))
	btn_medevac.name = "BtnC295MMedevac"
	btn_medevac.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_medevac.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295m", "medevac_flight")
		_refresh_command_tab()
	)
	flow.add_child(btn_medevac)

	var btn_cam := _make_btn("Xem Camera", Vector2(138, 48), _style_btn_active, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnC295MCamera"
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
	_lbl_c295_aewc_status.add_theme_font_size_override("font_size", 13)
	_lbl_c295_aewc_status.add_theme_color_override("font_color", Color(0.76, 0.96, 0.90))
	_lbl_c295_aewc_status.text = "Trạng thái: Trực Chiến Sân Đỗ S2 | LINK-T: CHỜ CẤT CÁNH"
	vb.add_child(_lbl_c295_aewc_status)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(flow)

	_btn_c295_aewc_scramble = _make_btn("Cất Cánh Cảnh Giới", Vector2(174, 48), _style_btn_gold, Color(1.0, 0.96, 0.76), "radar", Color(0.42, 0.98, 0.82))
	_btn_c295_aewc_scramble.name = "BtnC295AewcScramble"
	_btn_c295_aewc_scramble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_c295_aewc_scramble.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295_aewc", "scramble")
		_refresh_command_tab()
	)
	flow.add_child(_btn_c295_aewc_scramble)

	_btn_c295_aewc_recall = _make_btn("Thu Hồi Sân Đỗ", Vector2(150, 48), _style_btn, Color(0.95, 0.99, 1.0), "land", Color(0.76, 0.94, 1.0))
	_btn_c295_aewc_recall.name = "BtnC295AewcRecall"
	_btn_c295_aewc_recall.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_c295_aewc_recall.pressed.connect(func() -> void:
		IslandCommandManager.issue_fleet_order("c295_aewc", "recall")
		_refresh_command_tab()
	)
	flow.add_child(_btn_c295_aewc_recall)

	var btn_cam := _make_btn("Xem Camera", Vector2(138, 48), _style_btn_active, Color(0.95, 0.99, 1.0), "eye", Color(0.44, 0.98, 0.88))
	btn_cam.name = "BtnC295AewcCamera"
	btn_cam.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_cam.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("c295_aewc")
	)
	flow.add_child(btn_cam)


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
		var is_direct_kilo := (uid == "ssn189" and mid == "direct_pilot")
		var is_flycam := (uid == "flycam" and mid == "deploy")
		var is_dk1_heli := (uid == "dk1_heli" and mid == "supply_sortie")
		var b_style := _style_btn_gold if (is_direct_kilo or is_dk1_heli) else (_style_btn_active if is_flycam else null)
		var b_col := Color(1.0, 0.96, 0.72) if (is_direct_kilo or is_dk1_heli) else Color(0.95, 0.99, 1.0)
		var b_tint := Color(1.0, 0.90, 0.44) if is_direct_kilo else (Color(0.42, 0.96, 1.0) if is_dk1_heli else (Color(0.36, 0.98, 0.88) if is_flycam else Color(0.68, 0.94, 1.0)))
		var min_w := 0 if is_single else (204 if is_dk1_heli else (196 if is_flycam else (186 if is_direct_kilo else 118)))
		var b := _make_btn(str(a[0]), Vector2(min_w, 44), b_style, b_col, ico, b_tint)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_single:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if is_direct_kilo:
			b.pressed.connect(func() -> void:
				close_tablet()
				direct_command_kilo636_requested.emit()
			)
		elif is_flycam:
			b.name = "BtnTabletFlycam"
			b.pressed.connect(func() -> void:
				close_tablet()
				flycam_requested.emit()
			)
		elif is_dk1_heli:
			b.name = "BtnDK1ResupplySortie"
			_btn_dk1_heli_sortie = b
			b.pressed.connect(func() -> void:
				IslandCommandManager.issue_fleet_order("dk1_heli", "supply_sortie")
				_refresh_command_tab()
			)
		else:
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

	_btn_log_dispatch = _make_btn("Cấp Lệnh Chạy KamAZ", Vector2(168, 44), _style_btn_gold, Color(1.0, 0.95, 0.62), "truck", Color(1.0, 0.88, 0.38))
	_btn_log_dispatch.name = "BtnLogisticsDispatchKamAZ"
	_btn_log_dispatch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_log_dispatch.pressed.connect(func() -> void:
		if IslandCommandManager != null and IslandCommandManager.has_method("start_logistics_mission"):
			IslandCommandManager.start_logistics_mission("")
		_refresh_logistics_card()
		if _map_canvas != null:
			_map_canvas.queue_redraw()
	)
	act_flow.add_child(_btn_log_dispatch)

	_btn_log_pin_gps = _make_btn("Ghim GPS Điểm Hàng", Vector2(156, 44), _style_btn_active, Color(0.95, 0.99, 1.0), "gps", Color(1.0, 0.88, 0.36))
	_btn_log_pin_gps.name = "BtnLogisticsPinGPS"
	_btn_log_pin_gps.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_log_pin_gps.pressed.connect(_on_logistics_pin_gps_pressed)
	act_flow.add_child(_btn_log_pin_gps)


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


func _refresh_logistics_card() -> void:
	if not visible or _active_tab != 1 or _cmd_mode != "fleet":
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


func _refresh_command_tab() -> void:
	if not visible or _active_tab != 1:
		_cmd_tab_dirty = true
		return
	_sync_personnel_mode_button_count()
	if _cmd_mode == "personnel":
		_cmd_tab_dirty = true
		return
	_cmd_tab_dirty = false
	if _lbl_garrison_status != null:
		var t_left := int(ceil(IslandCommandManager.active_garrison_timer))
		var t_tag := (" (còn %ds)" % t_left) if t_left > 0 else ""
		_lbl_garrison_status.text = "Trạng thái bộ đội: %s%s" % [IslandCommandManager.get_garrison_order_label(), t_tag]
	_refresh_logistics_card()
	var s := IslandCommandManager.get_fleet_snapshot()
	_refresh_fleet_command_card(s)
	if _lbl_fleet_status != null:
		var dk1_status := str(s.get("dk1_heli_status", "Đậu Sân Đỗ Tiếp Tế"))
		var dk1_delivered := int(s.get("dk1_heli_supplies_delivered", 0))
		_lbl_fleet_status.text = "Kilo 636 HQ-182: %s  |  CSB 8002: %s\nCASA-212: %s  |  EC-225: %s\nVN-8618 (Tiếp tế DK1): %s · Đã giao: %d chuyến" % [
			s.get("ssn189_status", ""),
			s.get("csb8002_state", "Neo Cầu Cảng 3"),
			s.get("casa212_phase", ""),
			s.get("ec225_status", ""),
			dk1_status,
			dk1_delivered,
		]
	if _btn_dk1_heli_sortie != null:
		var dk1_busy := bool(s.get("dk1_heli_airborne", false)) or str(s.get("dk1_heli_phase", "parked_island")) != "parked_island"
		var dst := _style_btn_active if dk1_busy else _style_btn_gold
		_btn_dk1_heli_sortie.add_theme_stylebox_override("normal", dst)
		_btn_dk1_heli_sortie.add_theme_stylebox_override("hover", dst)
	var ka_state := str(s.get("ka27pl_state", "hangar_stowed"))
	var ka_airborne := bool(s.get("ka27pl_airborne", false))
	var ka_status_txt := _format_ka27_tablet_status(ka_state, ka_airborne)
	if _lbl_hq179_status != null:
		_lbl_hq179_status.text = "Trạng thái: %s · HDG %03d° · %.1f kt | Ka-27PL: %s | Xuồng: %s" % [
			str(s.get("hq179_state", "Neo Cầu Cảng HQ-179")),
			int(s.get("hq179_heading", 180)),
			float(s.get("hq179_knots", 0.0)),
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
			var kst: StyleBoxFlat = _style_btn
			match ka_btn_tier:
				1:
					k_txt = "Ka-27PL Cất Cánh ASW"
					k_ico = "helicopter"
					kst = _style_btn_gold
				2:
					k_txt = "Ka-27PL Đang Thu Hồi"
					k_ico = "land"
					kst = _style_btn_active
				3:
					k_txt = "Thu Hồi Ka-27PL Về Hầm"
					k_ico = "land"
					kst = _style_btn_active
			_btn_hq179_ka27_toggle.text = k_txt
			UIIcons.apply_button_icon(_btn_hq179_ka27_toggle, k_ico, 17, Color(0.46, 0.98, 0.90))
			_btn_hq179_ka27_toggle.add_theme_stylebox_override("normal", kst)
			_btn_hq179_ka27_toggle.add_theme_stylebox_override("hover", kst)
	if _btn_hq179_boat_toggle != null:
		var boat_out := str(s.get("hq179_boat_state", "stowed_in_bay")) != "stowed_in_bay"
		_btn_hq179_boat_toggle.text = "Thu Xuồng HQ-179-01" if boat_out else "Hạ Xuồng HQ-179-01"
		var bst := _style_btn_active if boat_out else _style_btn
		_btn_hq179_boat_toggle.add_theme_stylebox_override("normal", bst)
		_btn_hq179_boat_toggle.add_theme_stylebox_override("hover", bst)
	if _lbl_csb8002_status != null:
		_lbl_csb8002_status.text = "Trạng thái: %s · HDG %03d° · %.1f kt | SAR: %s" % [
			str(s.get("csb8002_state", "Neo Cầu Cảng 3")),
			int(s.get("csb8002_heading", 180)),
			float(s.get("csb8002_knots", 0.0)),
			str(s.get("csb_heli_status", "Đậu Sàn Đáp")),
		]
	if _btn_csb_heli_toggle != null:
		var heli_busy := bool(s.get("csb_heli_airborne", false)) or str(s.get("csb_heli_state", "parked")) == "spool_up"
		_btn_csb_heli_toggle.text = "Thu Hồi Trực Thăng SAR Về Tàu" if heli_busy else "Trực Thăng SAR Tuần Tra/Về Tàu"
		UIIcons.apply_button_icon(_btn_csb_heli_toggle, "land" if heli_busy else "helicopter", 17, Color(1.0, 0.86, 0.42))
		var hst := _style_btn_active if heli_busy else _style_btn
		_btn_csb_heli_toggle.add_theme_stylebox_override("normal", hst)
		_btn_csb_heli_toggle.add_theme_stylebox_override("hover", hst)
	if _lbl_c295m_status != null:
		var c295m_ph := str(s.get("c295m_phase", "Đậu Sân Đỗ S1"))
		var c295m_kt := float(s.get("c295m_knots", 0.0))
		var c295m_air := bool(s.get("c295m_airborne", false))
		if c295m_air or c295m_kt > 1.0:
			_lbl_c295m_status.text = "Trạng thái: %s · %.0f kt" % [c295m_ph, c295m_kt]
		else:
			_lbl_c295m_status.text = "Trạng thái: %s" % c295m_ph
	if _lbl_c295_aewc_status != null:
		var aewc_ph := str(s.get("c295_aewc_phase", "Trực Chiến Sân Đỗ S2"))
		var aewc_on_st := bool(s.get("c295_aewc_on_station", false))
		var aewc_air := bool(s.get("c295_aewc_airborne", false))
		var aewc_kt := float(s.get("c295_aewc_knots", 0.0))
		var link_t_str := "LINK-T: PHÁT SÓNG TRỰC TUYẾN" if aewc_on_st else ("LINK-T: ĐỒNG BỘ ĐƯỜNG BAY" if aewc_air else "LINK-T: CHỜ CẤT CÁNH")
		if aewc_air or aewc_kt > 1.0:
			_lbl_c295_aewc_status.text = "Trạng thái: %s · %.0f kt | %s" % [aewc_ph, aewc_kt, link_t_str]
		else:
			_lbl_c295_aewc_status.text = "Trạng thái: %s | %s" % [aewc_ph, link_t_str]
		_lbl_c295_aewc_status.add_theme_color_override(
			"font_color",
			Color(0.36, 1.0, 0.74) if aewc_on_st else Color(0.76, 0.96, 0.90)
		)
	if _btn_c295_aewc_scramble != null and _btn_c295_aewc_recall != null:
		var aewc_busy := bool(s.get("c295_aewc_airborne", false)) or bool(s.get("c295_aewc_on_station", false))
		var sc_st := _style_btn_active if aewc_busy else _style_btn_gold
		_btn_c295_aewc_scramble.add_theme_stylebox_override("normal", sc_st)
		_btn_c295_aewc_scramble.add_theme_stylebox_override("hover", sc_st)
		var rc_st := _style_btn_gold if aewc_busy else _style_btn
		_btn_c295_aewc_recall.add_theme_stylebox_override("normal", rc_st)
		_btn_c295_aewc_recall.add_theme_stylebox_override("hover", rc_st)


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
	var kilo_depth := float(s.get("fleet_kilo_target_depth", f_state.get("fleet_kilo_target_depth", f_state.get("kilo_target_depth", 0.0))))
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
	if _btn_fc_ka27 != null:
		var ka_st := str(s.get("ka27pl_state", "hangar_stowed"))
		var ka_air := bool(s.get("ka27pl_airborne", false))
		var fc_tier := 0
		if ka_st == "hangar_stowed":
			fc_tier = 0
		elif ka_st == "deck_spotted_ready":
			fc_tier = 1
		elif ka_st in ["asw_patrol", "dipping_sonar", "torpedo_drop"]:
			fc_tier = 3
		elif ka_st in ["taxi_out_to_pad", "taxi_out", "taxi_in_to_hangar", "spool_up", "spool_down", "takeoff", "landing_approach", "landing_descend", "landing"] or ka_st.begins_with("landing") or ka_st.begins_with("taxi_"):
			fc_tier = 2
		elif ka_air:
			fc_tier = 3
		if fc_tier != _last_fc_ka27_tier:
			_last_fc_ka27_tier = fc_tier
			var fc_txt := "Ka-27PL · Trong Hầm"
			var kst: StyleBoxFlat = _style_btn_compact
			match fc_tier:
				1:
					fc_txt = "Ka-27PL · Sân Đáp H"
					kst = _style_btn_compact_gold
				2:
					fc_txt = "Ka-27PL · Chuẩn Bị"
					kst = _style_btn_compact_cyan
				3:
					fc_txt = "Ka-27PL · Tuần Tra"
					kst = _style_btn_compact_active
			_btn_fc_ka27.text = fc_txt
			_btn_fc_ka27.add_theme_stylebox_override("normal", kst)
			_btn_fc_ka27.add_theme_stylebox_override("hover", kst)
	if _btn_fc_sar01 != null:
		var sar_busy := bool(s.get("csb_heli_airborne", false)) or str(s.get("csb_heli_state", "parked")) == "spool_up"
		var sst := _style_btn_compact_active if sar_busy else _style_btn_compact
		_btn_fc_sar01.add_theme_stylebox_override("normal", sst)
		_btn_fc_sar01.add_theme_stylebox_override("hover", sst)


# ==============================================================================
# TAB 2 — DÂN VẬN & ĐỜI SỐNG (+ SUB-MODE: DẦU KHÍ BIỂN ĐÔNG)
# ==============================================================================
func _build_tab_civic(parent: Control) -> Control:
	_tab_civic_root = Control.new()
	_tab_civic_root.name = "TabCivicRoot"
	_tab_civic_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(_tab_civic_root)

	var civic_outer_vb := VBoxContainer.new()
	civic_outer_vb.name = "TabCivicOuterVBox"
	civic_outer_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	civic_outer_vb.add_theme_constant_override("separation", 6)
	_tab_civic_root.add_child(civic_outer_vb)

	# Sleek 2-button Segmented Mode Bar mirroring Tab 1 (_cmd_mode_bar) — keeps top bar strictly at 7 tabs!
	_civic_mode_bar = HBoxContainer.new()
	_civic_mode_bar.name = "CivicModeBar"
	_civic_mode_bar.add_theme_constant_override("separation", 6)
	civic_outer_vb.add_child(_civic_mode_bar)

	_btn_civic_mode_life = _make_btn("Dân Vận & Đời Sống", Vector2(0, 40), _style_btn_compact_active, Color(1.0, 0.96, 0.74), "clipboard", Color(0.55, 0.96, 0.78))
	_btn_civic_mode_life.name = "BtnCivicModeLife"
	_btn_civic_mode_life.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_civic_mode_life.clip_text = true
	_btn_civic_mode_life.add_theme_font_size_override("font_size", 13)
	_btn_civic_mode_life.pressed.connect(func() -> void: set_civic_mode("civic"))
	_civic_mode_bar.add_child(_btn_civic_mode_life)

	_btn_civic_mode_oil = _make_btn("Dầu Khí Biển Đông", Vector2(0, 40), _style_btn_compact, Color(0.92, 0.97, 1.0), "fuel", Color(1.0, 0.66, 0.24))
	_btn_civic_mode_oil.name = "BtnCivicModeOilGas"
	_btn_civic_mode_oil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_civic_mode_oil.clip_text = true
	_btn_civic_mode_oil.add_theme_font_size_override("font_size", 13)
	_btn_civic_mode_oil.pressed.connect(func() -> void: set_civic_mode("oil_gas"))
	_civic_mode_bar.add_child(_btn_civic_mode_oil)

	var civic_content_stack := Control.new()
	civic_content_stack.name = "CivicContentStack"
	civic_content_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	civic_content_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	civic_outer_vb.add_child(civic_content_stack)

	var sc := ScrollContainer.new()
	sc.name = "TabCivicLifeScroll"
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	civic_content_stack.add_child(sc)
	_civic_sc = sc

	_civic_list_vb = VBoxContainer.new()
	_civic_list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_civic_list_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_civic_list_vb)
	TouchScrollGuard.install(sc)

	_build_oil_gas_subpage(civic_content_stack)
	_sync_civic_mode_visuals()
	return _tab_civic_root


func set_civic_mode(mode: String) -> void:
	var norm := "oil_gas" if mode == "oil_gas" else "civic"
	if _civic_mode == norm:
		if norm == "oil_gas" and visible and _active_tab == 2:
			_refresh_oil_gas_subpage()
		return
	_civic_mode = norm
	_sync_civic_mode_visuals()
	if _civic_mode == "oil_gas":
		_refresh_oil_gas_subpage()
	else:
		_refresh_civic_tab()


func open_oil_gas_tab() -> void:
	_civic_mode = "oil_gas"
	_sync_civic_mode_visuals()
	open_tablet(2)


func _sync_civic_mode_visuals() -> void:
	var is_oil := (_civic_mode == "oil_gas")
	if _civic_sc != null:
		_civic_sc.visible = not is_oil
	if _oil_gas_sc != null:
		_oil_gas_sc.visible = is_oil
	if _btn_civic_mode_life != null:
		var st_l := _style_btn_compact_active if not is_oil else _style_btn_compact
		_btn_civic_mode_life.add_theme_stylebox_override("normal", st_l)
		_btn_civic_mode_life.add_theme_stylebox_override("hover", st_l)
		_btn_civic_mode_life.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if not is_oil else Color(0.86, 0.94, 1.0))
	if _btn_civic_mode_oil != null:
		var st_o := _style_btn_compact_gold if is_oil else _style_btn_compact
		_btn_civic_mode_oil.add_theme_stylebox_override("normal", st_o)
		_btn_civic_mode_oil.add_theme_stylebox_override("hover", st_o)
		_btn_civic_mode_oil.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if is_oil else Color(0.86, 0.94, 1.0))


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
	_lbl_oil_kpi_heli = _make_bda_cell(_oil_kpi_grid, "EC-225 Thay Ca", "0 lượt luân chuyển", Color(0.56, 0.94, 1.0))
	_lbl_oil_kpi_wells = _make_bda_cell(_oil_kpi_grid, "Trạng thái 6 giếng", "6/6 Hoạt động", Color(0.46, 0.98, 0.72))

	# 2. Quick Operations & Tactical Actions Card
	var ops_card := PanelContainer.new()
	ops_card.name = "CardOilGasOps"
	ops_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ops_card.add_theme_stylebox_override("panel", _style_card)
	_oil_gas_vb.add_child(ops_card)

	var ops_vb := VBoxContainer.new()
	ops_vb.add_theme_constant_override("separation", 6)
	ops_card.add_child(ops_vb)

	var ops_hdr := _wrap_icon_label(UIIcons.make_icon_label("chart", "ĐIỀU HÀNH NHANH · SCADA, XUẤT DẦU FSO, HẬU CẦN & GIÁM SÁT BAY", 13, Color(0.54, 0.94, 1.0), Color(0.46, 0.92, 1.0), 16))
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

	var b_psv := _make_btn("Điều PSV", Vector2(120, 42), _style_btn, Color(0.95, 0.99, 1.0), "boat", Color(1.0, 0.68, 0.28))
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

	var b_heli := _make_btn("Gọi EC-225 Thay Ca", Vector2(168, 42), _style_btn, Color(0.95, 0.99, 1.0), "helicopter", Color(0.46, 0.94, 1.0))
	b_heli.name = "BtnTabHeliCrew"
	b_heli.pressed.connect(func() -> void:
		var oil_mgr := get_node_or_null("/root/OilGasManager")
		var dispatched := false
		if oil_mgr != null and oil_mgr.has_method("request_crew_heli_sortie"):
			dispatched = bool(oil_mgr.call("request_crew_heli_sortie", "crew_change"))
		if _lbl_oil_feedback != null:
			_lbl_oil_feedback.visible = true
			if dispatched:
				_lbl_oil_feedback.text = "[VN-8618] Đã lệnh trực thăng EC-225 cất cánh bay thay ca kỹ sư Giàn ĐẠI HÙNG-TS."
				_lbl_oil_feedback.add_theme_color_override("font_color", Color(0.52, 0.96, 1.0))
			else:
				_lbl_oil_feedback.text = "[VN-8618] VN-8618 đang bận bay hoặc bị bão giữ chân!"
				_lbl_oil_feedback.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
		_refresh_oil_gas_subpage()
	)
	ops_flow.add_child(b_heli)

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

	var b_cam_vn := _make_btn("Camera Quan Sát VN-8618", Vector2(198, 42), _style_btn_active, Color(0.95, 0.99, 1.0), "camera", Color(0.48, 0.95, 1.0))
	b_cam_vn.name = "BtnTabObsVN8618"
	b_cam_vn.pressed.connect(func() -> void:
		close_tablet()
		aircraft_observer_requested.emit("vn8618")
	)
	ops_flow.add_child(b_cam_vn)

	var fuel_routes := [
		["BtnTabKamAZAirfield", "KamAZ Jet-A1 Sân Bay", "haul_oil_depot_to_airfield", 172.0],
		["BtnTabKamAZPort", "KamAZ Diesel Âu Tàu", "haul_oil_depot_to_port", 168.0],
		["BtnTabKamAZB147", "KamAZ Lữ Đoàn 147", "haul_oil_depot_to_b147", 162.0],
	]
	for fr in fuel_routes:
		var fr_name: String = str(fr[0])
		var fr_lbl: String = str(fr[1])
		var fr_id: String = str(fr[2])
		var fr_w: float = float(fr[3])
		var b_fuel := _make_btn(fr_lbl, Vector2(fr_w, 42), _style_btn, Color(0.96, 0.99, 1.0), "truck", Color(1.0, 0.76, 0.30))
		b_fuel.name = fr_name
		b_fuel.pressed.connect(func() -> void:
			if IslandCommandManager != null and IslandCommandManager.has_method("start_logistics_mission"):
				var res: Dictionary = IslandCommandManager.start_logistics_mission(fr_id)
				if _lbl_oil_feedback != null:
					_lbl_oil_feedback.visible = true
					_lbl_oil_feedback.text = str(res.get("toast", "[KAMAZ] Đã giao tuyến vận tải nhiên liệu: %s." % fr_lbl))
					_lbl_oil_feedback.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
		)
		ops_flow.add_child(b_fuel)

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
	if not visible or _active_tab != 2 or _civic_mode != "civic":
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
		# SECTION 2: HQ-561 MAINLAND GIFTS & LETTERS CHAIN (4 PARCELS)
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
			var gl := _wrap_icon_label(UIIcons.make_icon_label("check" if done_g else "gift", "%s (%dm)" % [str(pd["title"]), int(round(ppos.distance_to(gpos)))], 12, gcol, gcol, 15))
			g_row.add_child(gl)

			if not done_g:
				var gp_title := str(pd["title"])
				var b_gpin := _make_btn("GPS", Vector2(78, 44), _style_btn, Color(0.95, 0.99, 1.0), "gps", Color(1.0, 0.86, 0.36))
				b_gpin.pressed.connect(func() -> void:
					GameState.set_gps_pin(gp_title, gpos, "gift")
					close_tablet()
				)
				g_row.add_child(b_gpin)

		# ======================================================================
		# SECTION 3: SỔ DÂN VẬN (ORGANIC CIVIC & CIVIL-MILITARY AVIATION SITUATIONS)
		# ======================================================================
		var total_civic := IslandLifeEvents.get_total_civic_count() if IslandLifeEvents.has_method("get_total_civic_count") else IslandLifeEvents.civic_situations.size()
		var c8_hdr := _wrap_icon_label(UIIcons.make_icon_label("book", "SỔ DÂN VẬN TRƯỜNG SA (%d / %d tình huống đời thường & hàng không)" % [IslandLifeEvents.get_completed_civic_count(), total_civic], 14, Color(1.0, 0.90, 0.42), Color(1.0, 0.90, 0.42), 17))
		_civic_list_vb.add_child(c8_hdr)

		for sit in IslandLifeEvents.civic_situations:
			var sid := str(sit["id"])
			var s_done := bool(sit["done"])
			var spos: Vector3 = sit["pos"]
			var sdist := int(round(ppos.distance_to(spos)))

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
				"%s %s" % [sit["title"], "· ĐÃ XONG" if s_done else ("· %sCách %dm (%s)" % [urgent_tag, sdist, reward_txt])],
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

	# ==========================================================================
	# SECTION 4: ADDITIONAL OPEN-WORLD THỈNH NGUYỆN
	# ==========================================================================
	var hdr := _wrap_icon_label(UIIcons.make_icon_label("clipboard", "THỈNH NGUYỆN MỞ RỘNG (Tự do chọn ghim GPS hoặc bỏ qua)", 13, Color(0.76, 0.92, 0.98), Color(0.76, 0.92, 0.98), 16))
	_civic_list_vb.add_child(hdr)

	for task in IslandCommandManager.civic_tasks:
		var status: String = str(task.get("status", "active"))
		if status == "dismissed":
			continue
		var tid: String = str(task["id"])
		var tpos: Vector3 = task["pos"]
		var dist := int(round(ppos.distance_to(tpos)))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _style_card)
		_civic_list_vb.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)

		var badge := " · ĐÃ XONG" if status == "done" else (" · Cách %dm · %s" % [dist, task["reward"]])
		var tcol := Color(0.54, 0.98, 0.68) if status == "done" else Color(1.0, 0.94, 0.54)
		var l1 := _wrap_icon_label(UIIcons.make_icon_label("check" if status == "done" else str(task["icon"]), "%s%s" % [task["title"], badge], 14, tcol, tcol, 16))
		info.add_child(l1)

		var l2 := Label.new()
		l2.text = "Từ: %s — %s" % [task["giver"], task["desc"]]
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l2.add_theme_font_size_override("font_size", 12)
		info.add_child(l2)

		if status != "done":
			var b_pin := _make_btn("Ghim GPS", Vector2(114, 44), _style_btn_gold, Color(1.0, 0.94, 0.56), "gps", Color(1.0, 0.88, 0.40))
			b_pin.pressed.connect(func() -> void: IslandCommandManager.pin_civic_task(tid))
			row.add_child(b_pin)

			var b_skip := _make_btn("Bỏ qua", Vector2(78, 44))
			b_skip.pressed.connect(func() -> void: IslandCommandManager.dismiss_civic_task(tid))
			row.add_child(b_skip)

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
	var ppos := _player_ref.global_position if (_player_ref != null and is_instance_valid(_player_ref)) else Vector3(110.2, 2.62, -125.0)

	# 1. Commander Quốc Thông Profile Stats & Save/Load Bar
	var top_card := PanelContainer.new()
	top_card.add_theme_stylebox_override("panel", _style_card)
	_profile_vb.add_child(top_card)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 8)
	top_card.add_child(tv)

	var l_stat := _wrap_icon_label(UIIcons.make_icon_label("hq", "HỒ SƠ THỦ TRƯỞNG %s · Ngày %d (%s)  |  Thể lực: %d%%  |  Uy tín: %d  |  Quân Dân: %d\nQuân phục: %s" % [
		cmd_name.to_upper(),
		GameState.day_count, GameState.get_time_string(),
		int(round(GameState.stamina)), int(round(GameState.prestige)), int(round(GameState.morale)),
		GameState.get_outfit_name(),
	], 13, Color(0.95, 0.98, 1.0), Color(1.0, 0.88, 0.36), 20))
	tv.add_child(l_stat)

	var l_bio := Label.new()
	l_bio.text = "Chỉ Huy Trưởng Đảo Trường Sa Lớn (%s) · Sinh sống cùng gia đình (vợ Phương Anh, con trai Quốc Minh Lớp 7 THCS, con gái Minh Anh Lớp 3 Tiểu học) tại Nhà Gia Đình Thủ Trưởng (120, -124)." % cmd_name
	l_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l_bio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_bio.add_theme_font_size_override("font_size", 12)
	l_bio.add_theme_color_override("font_color", Color(0.82, 0.93, 1.0))
	tv.add_child(l_bio)

	var l_inv := _wrap_icon_label(UIIcons.make_icon_label("gift", "Kho Cá Nhân Thủ Trưởng %s:  Hải sản: %d   |   Rau xanh: %d   |   Quà đất liền (tặng DK1): %d   |   Túi quân y: %d" % [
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

	var f_hdr := _wrap_icon_label(UIIcons.make_icon_label("heart", "GIA ĐÌNH THỦ TRƯỞNG %s TRÊN ĐẢO TRƯỜNG SA (4 Thành Viên)" % cmd_name.to_upper(), 14, Color(1.0, 0.88, 0.42), Color(1.0, 0.54, 0.62), 18))
	fvb.add_child(f_hdr)

	var f_self := _wrap_icon_label(UIIcons.make_icon_label("hq", "Thủ Trưởng %s · Chỉ Huy Trưởng Đảo · Tọa độ hiện tại (X: %.0f, Z: %.0f)" % [cmd_name, ppos.x, ppos.z], 12, Color(0.56, 0.96, 1.0), Color(1.0, 0.86, 0.36), 15))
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
		var fdist := int(round(ppos.distance_to(fpos)))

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
		var ml1 := _wrap_icon_label(UIIcons.make_icon_label(m_ico, "%s (%s) · %s [%s] · Cách %dm" % [fname, frel, floc, in_tag, fdist], 13, m_col, m_col, 15))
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

	# 2. 7 Wonders of Truong Sa Checklist
	var w_hdr := _wrap_icon_label(UIIcons.make_icon_label("star", "7 KỲ QUAN QUẦN ĐẢO TRƯỜNG SA (%d / 7 đã khám phá qua Máy Ảnh)" % GameState.discovered_wonders.size(), 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 17))
	_profile_vb.add_child(w_hdr)

	var w_grid := GridContainer.new()
	w_grid.columns = 2
	w_grid.add_theme_constant_override("h_separation", 8)
	w_grid.add_theme_constant_override("v_separation", 6)
	_profile_vb.add_child(w_grid)

	for w in GameState.WONDERS_CATALOG:
		var got := GameState.discovered_wonders.has(str(w["id"]))
		var wc := PanelContainer.new()
		wc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wc.add_theme_stylebox_override("panel", _style_btn_active if got else _style_card)
		w_grid.add_child(wc)
		var wcol := Color(0.54, 0.98, 0.68) if got else Color(0.76, 0.86, 0.94)
		var wl := _wrap_icon_label(UIIcons.make_icon_label("check" if got else "lock", "%s\n%s" % [w["title"], w["desc"]], 13, wcol, wcol, 16))
		wc.add_child(wl)

	# 3. Photo Album (real PNG thumbnails from user://photos/)
	var a_hdr := _wrap_icon_label(UIIcons.make_icon_label("photo", "ALBUM ẢNH THỦ TRƯỞNG %s (%d ảnh đã lưu tại user://photos/)" % [cmd_name.to_upper(), GameState.photo_album.size()], 14, Color(0.54, 0.94, 1.0), Color(0.54, 0.94, 1.0), 17))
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
			pl.text = "%s (%s)" % [str(pe.get("title", "Ảnh Trường Sa")), str(pe.get("time", ""))]
			pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pl.custom_minimum_size = Vector2(176, 0)
			pl.add_theme_font_size_override("font_size", 12)
			pvb.add_child(pl)

	# 4. Commander Diary ("Nhật Ký Thủ Trưởng Quốc Thông")
	var diary_cnt := IslandLifeEvents.unlocked_diary_ids.size() if IslandLifeEvents != null else 0
	var diary_total := IslandLifeEvents.get_total_diary_count() if (IslandLifeEvents != null and IslandLifeEvents.has_method("get_total_diary_count")) else 32
	var d_hdr := _wrap_icon_label(UIIcons.make_icon_label("book", "NHẬT KÝ THỦ TRƯỞNG %s (%d / %d dòng hải trình · Tự động ghi nhận khi khám phá)" % [cmd_name.to_upper(), diary_cnt, diary_total], 14, Color(1.0, 0.88, 0.36), Color(1.0, 0.88, 0.36), 17))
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

	# 3. Participating Forces (8 Toggle Chips in 4x2 Grid)
	var frc_card := PanelContainer.new()
	frc_card.name = "CardExerciseForces"
	frc_card.add_theme_stylebox_override("panel", _style_card)
	ex_vb.add_child(frc_card)
	var frc_vb := VBoxContainer.new()
	frc_vb.add_theme_constant_override("separation", 6)
	frc_card.add_child(frc_vb)

	frc_vb.add_child(_wrap_icon_label(UIIcons.make_icon_label("hq", "3. CHỌN LỰC LƯỢNG THAM GIA (8 Đơn Vị Hiệp Đồng)", 13, Color(0.46, 0.98, 0.72), Color(0.46, 0.98, 0.72), 17)))

	var frc_grid := GridContainer.new()
	frc_grid.columns = 4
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
# TAB 6 (TAB_APPROVALS = 6) — PHÊ DUYỆT CÔNG VĂN & MỆNH LỆNH KHẨN CẤP
# ==============================================================================
func _build_approvals_tab(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.name = "TabApprovalsScroll"
	sc.scroll_deadzone = 18
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	_approvals_sc = sc

	_approvals_vb = VBoxContainer.new()
	_approvals_vb.name = "TabApprovalsVBox"
	_approvals_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_approvals_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_approvals_vb)

	# 1. Top KPI Summary Bar: Chờ duyệt / Khẩn cấp / Đã duyệt
	var kpi_card := PanelContainer.new()
	kpi_card.name = "CardApprovalsKPI"
	kpi_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kpi_card.add_theme_stylebox_override("panel", _style_card)
	_approvals_vb.add_child(kpi_card)

	var kpi_vb := VBoxContainer.new()
	kpi_vb.add_theme_constant_override("separation", 6)
	kpi_card.add_child(kpi_vb)

	var kpi_hdr := _wrap_icon_label(UIIcons.make_icon_label("check", "BÀN KÝ DUYỆT CÔNG VĂN & CHỈ THỊ KHẨN · THỦ TRƯỞNG QUỐC THÔNG", 13, Color(1.0, 0.90, 0.40), Color(1.0, 0.80, 0.34), 17))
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

	# 2. Category Filter Pills: Tất Cả / Khẩn Cấp / Hậu Cần / Quân Sự / Dân Vận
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
	return sc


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
			return {"has_pos": true, "pos": Vector3(-134.8, 2.62, -168.0), "label": "Trạm Y Tế Quân Dân Y", "icon": "clinic"}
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
	if _tab_buttons.size() <= TAB_APPROVALS:
		return
	var tb := _tab_buttons[TAB_APPROVALS]
	if tb == null:
		return
	if _approval_pending_count > 0:
		tb.text = "Duyệt (%d)" % _approval_pending_count
	else:
		tb.text = "Phê Duyệt"
	if not _hide_tab_icons:
		var ico_sz := 12 if (_is_ultra_compact or _is_compact_tabs) else 17
		if _approval_urgent_count > 0:
			UIIcons.apply_button_icon(tb, "warning", ico_sz, Color(1.0, 0.44, 0.36))
		else:
			UIIcons.apply_button_icon(tb, "check", ico_sz, Color(1.0, 0.76, 0.34))
		tb.add_theme_constant_override("h_separation", 2 if _is_ultra_compact else (3 if _is_compact_tabs else 6))
	else:
		tb.icon = null
	_update_tab_button_styles()


func _refresh_approvals_tab() -> void:
	if _approvals_list_vb == null:
		return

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

			var approve_btn_txt := "Phê Duyệt" if primary_lbl == "Phê Duyệt" else ("Phê Duyệt · %s" % primary_lbl)
			var b_app := _make_btn(
				approve_btn_txt,
				Vector2(142, 42),
				_style_btn_gold if is_urg else _style_btn_active,
				Color(1.0, 0.97, 0.76) if is_urg else Color(0.95, 0.99, 1.0),
				"check",
				Color(0.48, 1.0, 0.72)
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
			)
			btn_flow.add_child(b_app)

			var has_self_gps_action := false
			# Optional secondary tactical action (e.g. C4ISR Scramble AEW&C / Bastion-P handoff / QNg-918 self-drive GPS rescue)
			if actions_arr.size() > 1:
				for ai in range(1, actions_arr.size()):
					if not (actions_arr[ai] is Dictionary):
						continue
					var a_extra := actions_arr[ai] as Dictionary
					var extra_id := str(a_extra.get("id", ""))
					if extra_id.is_empty():
						continue
					var is_self_act := (extra_id == "self")
					var is_reject_act := (extra_id == "reject")
					if is_self_act:
						has_self_gps_action = true
					var extra_lbl := str(a_extra.get("label", extra_id))
					var ex_min_sz := Vector2(142, 42) if is_self_act else (Vector2(118, 42) if is_reject_act else Vector2(130, 42))
					var ex_style := _style_btn_gold if is_self_act else (_style_btn_compact_danger if is_reject_act else _style_btn)
					var ex_col := Color(1.0, 0.94, 0.56) if is_self_act else (Color(1.0, 0.90, 0.88) if is_reject_act else Color(0.94, 0.98, 1.0))
					var ex_ico := "gps" if is_self_act else ("close" if is_reject_act else "radar")
					var ex_ico_col := Color(1.0, 0.88, 0.40) if is_self_act else (Color(1.0, 0.72, 0.66) if is_reject_act else Color(0.46, 0.94, 1.0))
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
						if is_self_act and _map_canvas != null:
							_map_canvas.queue_redraw()
						var t_e := str(res_e.get("toast", ""))
						if _lbl_approvals_feedback != null and not t_e.is_empty():
							_lbl_approvals_feedback.text = t_e
							_lbl_approvals_feedback.add_theme_color_override("font_color", Color(1.0, 0.74, 0.54) if is_reject_act else (Color(1.0, 0.92, 0.48) if is_self_act else Color(0.56, 0.98, 0.78)))
							_lbl_approvals_feedback.visible = true
						_refresh_approvals_tab()
					)
					btn_flow.add_child(b_ex)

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
						_lbl_approvals_feedback.text = "[GPS] Đã ghim tọa độ: %s (X: %.0f, Z: %.0f)" % [g_lbl, g_pos.x, g_pos.z]
						_lbl_approvals_feedback.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
						_lbl_approvals_feedback.visible = true
				)
				btn_flow.add_child(b_gps)

			# [Hoãn] defer dossier
			var b_def := _make_btn("Hoãn", Vector2(82, 42), _style_btn, Color(0.88, 0.94, 0.98), "clock", Color(0.76, 0.88, 0.96))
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
	_cmd_refresh_accum = 0.0
	_ex_refresh_accum = 0.0
	_map_redraw_accum = 0.0
	_urgent_pulse_accum = 0.0
	_sync_approval_counts_from_manager()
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
		var is_urgent_tab := (i == TAB_APPROVALS and _approval_urgent_count > 0)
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
		elif i == TAB_APPROVALS and _approval_pending_count > 0:
			tb.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
		else:
			tb.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))


func select_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, _tab_pages.size() - 1)
	for i in range(_tab_pages.size()):
		_tab_pages[i].visible = (i == _active_tab)
	_update_tab_button_styles()
	match _active_tab:
		0:
			_map_redraw_accum = 0.0
			if _map_canvas != null:
				if _player_ref != null and is_instance_valid(_player_ref):
					_map_canvas.player_pos = _player_ref.global_position
				if _jeep_ref != null and is_instance_valid(_jeep_ref):
					_map_canvas._jeep_ref = _jeep_ref
				if _kamaz_ref != null and is_instance_valid(_kamaz_ref):
					_map_canvas._kamaz_ref = _kamaz_ref
				_map_canvas.queue_redraw()
		1:
			_cmd_refresh_accum = 0.0
			_sync_cmd_mode_visuals()
			if _cmd_mode == "personnel":
				_refresh_personnel_tab()
			else:
				_refresh_command_tab()
		2:
			_oil_refresh_accum = 0.0
			_sync_civic_mode_visuals()
			if _civic_mode == "oil_gas":
				_refresh_oil_gas_subpage()
			else:
				_refresh_civic_tab()
		3: _refresh_profile_tab()
		4: _refresh_settings_tab()
		5:
			_ex_refresh_accum = 0.0
			_refresh_exercise_tab()
		TAB_APPROVALS:
			_refresh_approvals_tab()


func _process(delta: float) -> void:
	if not visible:
		return
	# Zero-allocation 10 Hz pulsing red border highlight on Tab 6 whenever urgent_count > 0
	if _approval_urgent_count > 0:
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
	if _active_tab == 0 and _map_canvas != null:
		_map_redraw_accum += delta
		if _map_redraw_accum >= 0.10:
			_map_redraw_accum = 0.0
			if _player_ref != null and is_instance_valid(_player_ref):
				_map_canvas.player_pos = _player_ref.global_position
			_map_canvas.queue_redraw()
	elif _active_tab == 1:
		if _cmd_mode == "fleet":
			if _cmd_tab_dirty:
				_cmd_refresh_accum = 0.0
				_refresh_command_tab()
			elif _logistics_card_dirty:
				_refresh_logistics_card()
			else:
				_cmd_refresh_accum += delta
				if _cmd_refresh_accum >= 1.0:
					_cmd_refresh_accum = 0.0
					_refresh_command_tab()
	elif _active_tab == 2:
		if _civic_mode == "oil_gas":
			_oil_refresh_accum += delta
			if _oil_refresh_accum >= 1.0:
				_oil_refresh_accum = 0.0
				_refresh_oil_gas_subpage()
		elif _civic_tab_dirty:
			_refresh_civic_tab()
	elif _active_tab == 3 and not _pending_thumb_loads.is_empty():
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
	elif _active_tab == 5:
		_ex_refresh_accum += delta
		if _ex_refresh_accum >= 0.5:
			_ex_refresh_accum = 0.0
			_refresh_exercise_bda_only()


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
		if i != TAB_APPROVALS:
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
			_btn_close.custom_minimum_size = Vector2(36, 38)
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

	# Responsive Tab 0 Map bars so ArchipelagoMapCanvas keeps generous height at 812x375 @ 1.30x
	if _tab_map_vb != null:
		_tab_map_vb.add_theme_constant_override("separation", 4 if ultra_compact else 6)
	if _btn_map_isl != null:
		_btn_map_isl.text = "Trường Sa" if ultra_compact else "Đảo Trường Sa"
		_btn_map_isl.custom_minimum_size = Vector2(102, 38) if ultra_compact else Vector2(132, 42)
		_btn_map_isl.add_theme_font_size_override("font_size", 12 if ultra_compact else 14)
		var ist := _style_btn_compact if ultra_compact else _style_btn
		_btn_map_isl.add_theme_stylebox_override("normal", ist)
		_btn_map_isl.add_theme_stylebox_override("hover", ist)
	if _btn_map_arch != null:
		_btn_map_arch.text = "Quần Đảo" if ultra_compact else "Toàn Quần Đảo"
		_btn_map_arch.custom_minimum_size = Vector2(104, 38) if ultra_compact else Vector2(136, 42)
		_btn_map_arch.add_theme_font_size_override("font_size", 12 if ultra_compact else 14)
		var ast := _style_btn_compact if ultra_compact else _style_btn
		_btn_map_arch.add_theme_stylebox_override("normal", ast)
		_btn_map_arch.add_theme_stylebox_override("hover", ast)
	if _btn_map_zin != null:
		_btn_map_zin.custom_minimum_size = Vector2(38, 38) if ultra_compact else Vector2(44, 42)
	if _btn_map_zout != null:
		_btn_map_zout.custom_minimum_size = Vector2(38, 38) if ultra_compact else Vector2(44, 42)
	if _lbl_map_hint != null:
		_lbl_map_hint.visible = not ultra_compact
	for k in _map_target_btns.keys():
		var mb := _map_target_btns[k] as Button
		if mb != null:
			mb.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
			mb.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	if _btn_map_clear_route != null:
		_btn_map_clear_route.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
		_btn_map_clear_route.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	if _btn_map_pin != null:
		_btn_map_pin.custom_minimum_size = Vector2(92, 38) if ultra_compact else Vector2(124, 42)
		_btn_map_pin.add_theme_font_size_override("font_size", 12 if ultra_compact else 14)
		var pst := _style_btn_compact_gold if ultra_compact else _style_btn_gold
		_btn_map_pin.add_theme_stylebox_override("normal", pst)
		_btn_map_pin.add_theme_stylebox_override("hover", pst)
	if _btn_map_clear_pin != null:
		_btn_map_clear_pin.custom_minimum_size = Vector2(78, 38) if ultra_compact else Vector2(106, 42)
		_btn_map_clear_pin.add_theme_font_size_override("font_size", 12 if ultra_compact else 14)
		var cst := _style_btn_compact if ultra_compact else _style_btn
		_btn_map_clear_pin.add_theme_stylebox_override("normal", cst)
		_btn_map_clear_pin.add_theme_stylebox_override("hover", cst)
	if _btn_map_tp != null:
		_btn_map_tp.custom_minimum_size = Vector2(88, 38) if ultra_compact else Vector2(120, 42)
		_btn_map_tp.add_theme_font_size_override("font_size", 12 if ultra_compact else 14)
		var tst := _style_btn_compact_active if ultra_compact else _style_btn_active
		_btn_map_tp.add_theme_stylebox_override("normal", tst)
		_btn_map_tp.add_theme_stylebox_override("hover", tst)

	# Responsive Tab 1 Fleet Command (1-column vertical scroll when safe_w < 740) & Tab 5 Exercise button typography
	_set_cmd_tab_single_column(safe_w < 740.0)
	if _tab_cmd_hb != null:
		_tab_cmd_hb.add_theme_constant_override("separation", 8 if ultra_compact else 12)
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
	for afid in _approval_filter_btns.keys():
		var afb := _approval_filter_btns[afid] as Button
		if afb != null:
			afb.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
			afb.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
	if _btn_cmd_mode_fleet != null:
		_btn_cmd_mode_fleet.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
		_btn_cmd_mode_fleet.add_theme_font_size_override("font_size", 11 if ultra_compact else 13)
	if _btn_cmd_mode_personnel != null:
		_btn_cmd_mode_personnel.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
		_btn_cmd_mode_personnel.add_theme_font_size_override("font_size", 11 if ultra_compact else 13)
	if _civic_mode_bar != null:
		_civic_mode_bar.add_theme_constant_override("separation", 4 if ultra_compact else 6)
	if _btn_civic_mode_life != null:
		_btn_civic_mode_life.text = "Dân Vận" if ultra_compact else "Dân Vận & Đời Sống"
		_btn_civic_mode_life.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
		_btn_civic_mode_life.add_theme_font_size_override("font_size", 11 if ultra_compact else 13)
	if _btn_civic_mode_oil != null:
		_btn_civic_mode_oil.text = "Dầu Khí" if ultra_compact else "Dầu Khí Biển Đông"
		_btn_civic_mode_oil.custom_minimum_size = Vector2(0, 38 if ultra_compact else 40)
		_btn_civic_mode_oil.add_theme_font_size_override("font_size", 11 if ultra_compact else 13)
	if _oil_kpi_grid != null:
		_oil_kpi_grid.columns = 2 if ultra_compact else 3
	if _oil_wells_grid != null:
		_oil_wells_grid.columns = 2 if ultra_compact else 3
	for puid in _personnel_unit_btns.keys():
		var pub := _personnel_unit_btns[puid] as Button
		if pub != null:
			pub.custom_minimum_size = Vector2(0, 38)
			pub.add_theme_font_size_override("font_size", 11 if ultra_compact else 12)
