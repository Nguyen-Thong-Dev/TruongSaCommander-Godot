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
		"icon": "🚨",
		"title": "Báo Động SSCĐ Toàn Đảo",
		"desc": "Hú còi báo động, S-400 & Bastion-P dựng thẳng 90° bật đèn đỏ, HQĐB 147 chạy vào công sự, BTR/Kamaz tăng tốc.",
		"duration": 48.0,
	},
	{
		"id": "flag_parade",
		"icon": "🇻🇳",
		"title": "Tập Hợp Chào Cờ / Duyệt Binh",
		"desc": "Toàn thể sĩ quan & chiến sĩ tập hợp đội hình chỉnh tề tại Quảng trường Cột Mốc Chủ Quyền.",
		"duration": 60.0,
	},
	{
		"id": "brigade_training",
		"icon": "🪖",
		"title": "Huấn Luyện Lữ Đoàn 147",
		"desc": "Vượt bãi vật cản, chạy vũ trang quanh đường băng 1.05km và diễn tập cơ động xe thiết giáp BTR-60PB.",
		"duration": 65.0,
	},
	{
		"id": "civic_outreach",
		"icon": "🤝",
		"title": "Hành Quân Dân Vận",
		"desc": "Bộ đội tỏa sang Thị trấn, Vườn rau & Âu Tàu sửa lưới, tưới rau, giúp đỡ bà con và ngư dân.",
		"duration": 65.0,
	},
	{
		"id": "cultural_sports",
		"icon": "🎸",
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
		"icon": "🛰️",
		"title": "Thăm & Tặng Quà Chiến Sĩ Nhà Giàn DK1/15",
		"giver": "Đại úy Lê Văn Hùng (Nhà Giàn DK1/15)",
		"desc": "Bay trực thăng EC-225 hoặc chạy xuồng CQ-01 ra DK1/15 (1555, 1315) trò chuyện & trao quà đất liền cho 3 chiến sĩ.",
		"pos": Vector3(1555.0, 12.0, 1315.0),
		"reward": "+8⭐ +8❤️",
		"status": "active",
	},
	{
		"id": "fishermen_lock",
		"icon": "🐟",
		"title": "Thăm Hỏi & Hỗ Trợ Ngư Dân Âu Tàu",
		"giver": "Thuyền trưởng Huỳnh Văn Ba (Bình Định)",
		"desc": "Ghé Âu Tàu (-184, -124) kiểm tra nước ngọt, đá lạnh và động viên bà con ngư dân chuẩn bị vươn khơi.",
		"pos": Vector3(-184.0, 2.65, -124.0),
		"reward": "+4⭐ +6❤️",
		"status": "active",
	},
	{
		"id": "inspect_defense",
		"icon": "🎯",
		"title": "Kiểm Tra SSCĐ Trận Địa S-400 & Bastion-P",
		"giver": "Thiếu tá Nguyễn Quang Hùng (Tham mưu trưởng)",
		"desc": "Kiểm tra trực tiếp trận địa phòng không S-400 Tây Bắc (-203, -285) hoặc phát lệnh huấn luyện Lữ đoàn 147.",
		"pos": Vector3(-203.4, 2.48, -285.5),
		"reward": "+6⭐ +3❤️",
		"status": "active",
	},
	{
		"id": "visit_school_clinic",
		"icon": "🏫",
		"title": "Thăm Lớp Học Tiểu Học & Trạm Y Tế Quân Dân Y",
		"giver": "Thầy giáo Trần Minh Khôi & Bác sĩ Phước",
		"desc": "Ghé thăm lớp học các em nhỏ Trường Sa (-142, -230) và kiểm tra thuốc men tại Trạm Y tế.",
		"pos": Vector3(-142.0, 2.65, -230.0),
		"reward": "+4⭐ +6❤️",
		"status": "active",
	},
	{
		"id": "photo_coral_whale",
		"icon": "📷",
		"title": "Chụp Ảnh Kỳ Quan Bãi San Hô & Cá Voi Xanh",
		"giver": "Nhà báo Trần Thanh Tùng (Đoàn Công tác)",
		"desc": "Mở Máy Ảnh (📷) lưu lại khoảnh khắc Bãi San Hô Cạn (-1275, -1515) hoặc Cá Voi Xanh ngoài khơi.",
		"pos": Vector3(-1275.0, 0.0, -1515.0),
		"reward": "+6⭐ +5❤️",
		"status": "active",
	},
	{
		"id": "explore_abyss_wreck",
		"icon": "⚓",
		"title": "Lặn SSN-189 Thám Hiểm Xác Tàu Cổ -182m",
		"giver": "Tổ Trinh Sát Thủy Âm SSN-189",
		"desc": "Trực tiếp lái tàu ngầm SSN-189 tới Rãnh Đại Dương (2260, -182, -2500), lặn sâu bật đèn pha khám phá xác tàu cổ.",
		"pos": Vector3(2260.0, -182.0, -2500.0),
		"reward": "+9⭐ +5❤️",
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
var _last_urgent_supply_day: int = -1


func register_world_units(
	marine_base: MarineBaseAndDefense,
	living_ai: LivingIslandAI,
	island_traffic: IslandTraffic,
	ssn189: SSN189Submarine,
	surface_fleet: SurfaceFleet,
	casa212: Casa212Aviation,
	ec225: HelicopterEC225
) -> void:
	_marine_base = marine_base
	_living_ai = living_ai
	_island_traffic = island_traffic
	_ssn189 = ssn189
	_surface_fleet = surface_fleet
	_casa212 = casa212
	_ec225 = ec225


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
			msg = "🚨 BÁO ĐỘNG SSCĐ: Còi hú toàn đảo! S-400 & Bastion-P dựng thẳng 90°, HQĐB 147 cơ động vào công sự!"
		"flag_parade":
			active_garrison_order = "flag_parade"
			active_garrison_timer = 60.0
			if _living_ai != null:
				_living_ai.set_garrison_order("flag_parade", 60.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.0)
			GameState.add_prestige(4.0)
			GameState.add_morale(3.0)
			GameState.set_gps_pin("Quảng Trường Chào Cờ", Vector3(0.0, 2.52, -130.0), "🇻🇳")
			msg = "🇻🇳 LỆNH TẬP HỢP DUYỆT BINH: Toàn quân tập hợp đội hình tại Quảng trường Cột Mốc Chủ Quyền!"
		"brigade_training":
			active_garrison_order = "brigade_training"
			active_garrison_timer = 65.0
			if _living_ai != null:
				_living_ai.set_garrison_order("brigade_training", 65.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.45)
			GameState.add_prestige(3.0)
			complete_civic_task("inspect_defense")
			msg = "🪖 HUẤN LUYỆN LỮ ĐOÀN 147: Chạy vũ trang 1.05km quanh đường băng, vượt vật cản & diễn tập BTR-60PB!"
		"civic_outreach":
			active_garrison_order = "civic_outreach"
			active_garrison_timer = 65.0
			if _living_ai != null:
				_living_ai.set_garrison_order("civic_outreach", 65.0)
			if _island_traffic != null:
				_island_traffic.set_speed_multiplier(1.0)
			GameState.add_morale(5.0)
			GameState.add_prestige(3.0)
			msg = "🤝 HÀNH QUÂN DÂN VẬN: Bộ đội tỏa sang Thị trấn, Vườn rau & Âu Tàu giúp dân, hỗ trợ ngư dân!"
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
				GameState.set_gps_pin("Sân Bóng Chuyền 3v3", Vector3(-16.0, 2.52, -153.0), "🏐")
				msg = "🏐 GIAO LƯU THỂ THAO: Mở trận Bóng chuyền 3v3 sôi nổi tại Sân trung tâm Quảng trường!"
			else:
				GameState.set_gps_pin("Nhà Văn Hóa · Đêm Guitar", Vector3(-206.4, 2.52, -218.0), "🎸")
				msg = "🎸 ĐÊM VĂN NGHỆ TRƯỜNG SA: Ban nhạc Guitar & quân dân hội tụ tại Nhà Văn Hóa!"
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
			return "%s %s" % [o["icon"], o["title"]]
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
						msg = "⚓ SSN-189 Bạch Đằng: Thuyền phó kéo còi rời cảng đi tuần tra Tuyến Bắc & sẽ tự quay về neo (68, 18)!"
					"rescue":
						_ssn189.start_rescue_mission()
						GameState.add_morale(3.0)
						msg = "🛟 SSN-189 Bạch Đằng: Xuất kích cứu hộ ngư dân ngoài khơi & tự quay về cầu cảng!"
					_:
						_ssn189.recall_to_berth()
						msg = "⚓ SSN-189 Bạch Đằng: Đang thu hồi về neo cầu cảng Quân Cảng (68, 18)."
		"hq015", "csb8002":
			# V4.0 Wave 2: Legacy HQ-015 orders & Wave 4 CSB-8002 hook safely route to SSN-189 Bach Dang until CSB-8002 enters service!
			if _surface_fleet != null and _surface_fleet.has_method("set_csb8002_mode"):
				_surface_fleet.call("set_csb8002_mode", mission_id)
				msg = "🚢 CSB 8002: Triển khai nhiệm vụ %s!" % mission_id
			elif _ssn189 != null:
				match mission_id:
					"escort_fishermen", "rescue":
						_ssn189.start_rescue_mission()
						GameState.add_morale(3.0)
						msg = "⚓ SSN-189 Bạch Đằng: Xuất kích hộ tống & cứu hộ ngư dân ngoài khơi Tây Nam!"
					"sinhton_patrol", "intercept", "patrol":
						_ssn189.start_north_patrol()
						if mission_id == "intercept":
							GameState.add_prestige(2.0)
						msg = "⚓ SSN-189 Bạch Đằng: Xuất kích tuần tra bảo vệ vùng biển Quần đảo Trường Sa!"
					_:
						_ssn189.recall_to_berth()
						msg = "⚓ SSN-189 Bạch Đằng: Quay về neo đậu tại Cầu Cảng 1 Quân Cảng Trường Sa."
		"hq377":
			# V4.0 Wave 2: Molniya 1241.8 Squadron (HQ-377, HQ-378) moored at Finger Piers 2 & 3; HQ-375 in Floating Drydock
			if mission_id == "dk1_patrol" and _ssn189 != null:
				_ssn189.start_north_patrol()
				msg = "⚓ Biên đội Molniya 377/378 trực chiến tại Cầu 2-3; Tàu Ngầm SSN-189 xuất kích tuần tra thay thế!"
			else:
				msg = "⚓ Biên đội Molniya 1241.8 (HQ-377 Cầu 2 · HQ-378 Cầu 3 · HQ-375 Ụ Nổi) giữ vững trạng thái sẵn sàng chiến đấu!"
		"hq561":
			if _surface_fleet != null:
				_surface_fleet.call_hq561_urgent_supply()
				if _last_urgent_supply_day != GameState.day_count:
					_last_urgent_supply_day = GameState.day_count
					GameState.add_inventory("fresh_veg", 4)
					GameState.add_morale(5.0)
					msg = "📦 Tàu HQ-561: Đã gọi chuyến tiếp tế khẩn cấp cập Cảng Đất Liền (+4 Rau xanh, +5❤️)! Thủ Trưởng có thể nhận 4 kiện Quà Đất Liền tại Cảng hoặc Tab Dân Vận."
				else:
					msg = "📦 Tàu HQ-561 đang triển khai chuyến tiếp tế khẩn cấp hôm nay về Cảng Đất Liền!"
		"casa212":
			if _casa212 != null:
				_casa212.force_recon_sortie()
				play_sonar_ping()
				msg = "✈️ CASA-212: Cất cánh bay trinh sát Đường băng 09, quét Radar toàn bộ mục tiêu biển (60s)!"
		"ec225":
			if _ec225 != null:
				_ec225.prepare_for_commander()
				GameState.set_gps_pin("Sân Đỗ Trực Thăng EC-225", Vector3(128.0, 2.7, -266.0), "🚁")
				msg = "🚁 Trực thăng EC-225: Khởi động cánh quạt sẵn sàng đón Thủ Trưởng tại Sân đỗ H (128, -266)!"

	fleet_status_changed.emit()
	if not msg.is_empty():
		command_announced.emit(msg)
	return msg


func get_fleet_snapshot() -> Dictionary:
	var fleet_pos := _surface_fleet.get_fleet_world_positions() if _surface_fleet != null else {}
	var sub_tel := _ssn189.get_sub_telemetry_dict() if _ssn189 != null else {}
	return {
		"ssn189_status": str(sub_tel.get("mission_label", "Neo Quân Cảng (68, 18)")),
		"ssn189_autopilot": bool(sub_tel.get("autopilot_active", false)),
		"csb8002_mode": str(fleet_pos.get("csb8002_mode", "standby")),
		"csb8002_pos": fleet_pos.get("csb8002", Vector2(236.5, 58.0)),
		"hq377_pos": fleet_pos.get("hq377", Vector2(166.5, 52.0)),
		"hq378_pos": fleet_pos.get("hq378", Vector2(201.5, 52.0)),
		"hq375_pos": fleet_pos.get("hq375", Vector2(303.0, 58.0)),
		"hq561_status": _surface_fleet.get_hq561_status() if _surface_fleet != null else "Đang hải trình",
		"hq561_pos": fleet_pos.get("hq561", Vector2(-66.0, 760.0)),
		"casa212_phase": _casa212.get_flight_phase() if _casa212 != null else "Đậu sân đỗ",
		"casa212_pos": _casa212.get_aircraft_world_pos() if _casa212 != null else Vector3(16.0, 2.57, -294.0),
		"ec225_status": _ec225.get_status_label() if _ec225 != null else "Sẵn sàng tại Sân đỗ H",
		"ec225_pos": _ec225.global_position if _ec225 != null else Vector3(128.0, 2.66, -266.0),
		"alert_active": _marine_base != null and _marine_base.is_combat_alert_active(),
	}


# ==============================================================================
# CIVIC REQUESTS & LIVING ISLAND TASKS (TAB 3)
# ==============================================================================
func pin_civic_task(task_id: String) -> void:
	for t in civic_tasks:
		if str(t["id"]) == task_id:
			t["status"] = "active"
			GameState.set_gps_pin(str(t["title"]), t["pos"] as Vector3, str(t["icon"]))
			command_announced.emit("📍 Đã ghim GPS dẫn đường tới: %s" % t["title"])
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
			command_announced.emit("✅ Hoàn thành công tác: %s (%s)!" % [t["title"], t["reward"]])
			civic_tasks_changed.emit()
			return true
	return false
