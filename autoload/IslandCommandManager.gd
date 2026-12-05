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
		"desc": "Kiểm tra trực tiếp trận địa phòng không S-400 Tây Bắc (-203, -285) hoặc phát lệnh huấn luyện Lữ đoàn 147.",
		"pos": Vector3(-203.4, 2.48, -285.5),
		"reward": "+6 Uy tín · +3 QĐ",
		"status": "active",
	},
	{
		"id": "visit_school_clinic",
		"icon": "school",
		"title": "Thăm Lớp Học Tiểu Học & Trạm Y Tế Quân Dân Y",
		"giver": "Thầy giáo Trần Minh Khôi & Bác sĩ Phước",
		"desc": "Ghé thăm lớp học các em nhỏ Trường Sa (-142, -230) và kiểm tra thuốc men tại Trạm Y tế.",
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
var _empty_wp_hq179: Array[Vector2] = []
var _empty_wp_csb8002: Array[Vector2] = []
var _empty_wp_kilo636: Array[Vector2] = []
var _empty_fleet_waypoints: Dictionary = {}
var _last_urgent_supply_day: int = -1


func _ready() -> void:
	_empty_fleet_waypoints = {
		"hq179": _empty_wp_hq179,
		"csb8002": _empty_wp_csb8002,
		"kilo636": _empty_wp_kilo636,
	}


func _exit_tree() -> void:
	if _fleet_cmd_mgr != null and is_instance_valid(_fleet_cmd_mgr):
		if _fleet_cmd_mgr.has_signal("fleet_command_changed") and _fleet_cmd_mgr.is_connected("fleet_command_changed", _on_fleet_command_changed):
			_fleet_cmd_mgr.disconnect("fleet_command_changed", _on_fleet_command_changed)
	_fleet_cmd_mgr = null
	_empty_wp_hq179.clear()
	_empty_wp_csb8002.clear()
	_empty_wp_kilo636.clear()
	_empty_fleet_waypoints.clear()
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
				GameState.set_gps_pin("Sân Bóng Chuyền 3v3", Vector3(-116.0, 2.52, -125.0), "volleyball")
				msg = "[CHỈ HUY] GIAO LƯU THỂ THAO: Mở trận Bóng chuyền 3v3 sôi nổi tại Công viên Thể thao Ven Biển Nam!"
			else:
				GameState.set_gps_pin("Nhà Văn Hóa · Đêm Guitar", Vector3(-206.4, 2.52, -218.0), "guitar")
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
						msg = "[KỲ HẠM HQ-179] HQ-179 Đinh Tiên Hoàng đang cơ động quay về cập Cầu Cảng Kỳ Hạm (392, 62)!"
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
				_casa212.force_recon_sortie()
				play_sonar_ping()
				msg = "[KHÔNG QUÂN] CASA-212: Cất cánh bay trinh sát Đường băng 09, quét Radar toàn bộ mục tiêu biển (60s)!"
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

	var hq179_pos: Vector2 = Vector2(392.0, 62.0)
	var hq179_heading: int = 180
	var hq179_knots: float = 0.0
	var hq179_mode: String = "manual"
	var hq179_state: String = "Neo Cầu Cảng HQ-179"
	var hq179_boat_state: String = "stowed_in_bay"
	var hq179_boat_label: String = "Trong Khoang"
	var ka27pl_pos: Vector3 = Vector3(392.0, 5.44, 102.5)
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
