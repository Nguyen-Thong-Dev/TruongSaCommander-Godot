extends Node

## Wave 6 Living Soul & Civic Events Orchestrator (Autoload: IslandLifeEvents):
## 1. 4-Stage Tropical Storm Response (Warning -> Prep Orders -> Landfall -> Post-Storm Rainbow + Big Reward!)
## 2. HQ-561 Mainland Gifts & Letters Chain (4 heartfelt hand-deliveries: School, 6 Town Families, Fishermen, DK1/15)
## 3. 8 Organic Civic Outreach Situations ("Sổ Dân Vận", incl. dual-choice Offshore Boat Rescue!)
## 4. Relaxing Island Life (Cafe Wonder Clues, Cultural Night Guitar, Pier/Lock Fishing)
## 5. 30-Entry Auto-Unlocking "Nhật Ký Thủ Trưởng" (displayed in Commander Home & Tablet Tab 4!)

signal life_event_announced(msg: String)
signal storm_stage_changed(stage: int, label: String)
signal rainbow_visibility_changed(active: bool)
signal life_data_changed()

const STORM_STAGE_NAMES: PackedStringArray = [
	"Bình yên",
	"Giai đoạn 1: Trạm Khí Tượng Cảnh Báo Bão!",
	"Giai đoạn 2: Toàn Đảo Triển Khai Phòng Chống Bão",
	"Giai đoạn 3: Bão Nhiệt Đới Đổ Bộ Trường Sa!",
	"Giai đoạn 4: Sau Bão Trời Quang · Cầu Vồng Rực Rỡ!",
]

const WONDER_CLUES: PackedStringArray = [
	"[QUÁN NƯỚC] \"Ngư dân Bình Định kể ngoài khơi Tây Bắc (-1275, -1515) có Bãi San Hô Cạn rực rỡ hàng trăm cá rạn!\"",
	"[QUÁN NƯỚC] \"Thuyền trưởng tàu cá nghe tiếng Cá Voi Xanh hát vang vọng ở vùng biển Đông Nam (580, 680)!\"",
	"[QUÁN NƯỚC] \"Trắc thủ Sonar nói sâu -182m tại Rãnh Đại Dương (2260, -2500) có Xác Tàu Cổ phát sáng sinh học!\"",
	"[QUÁN NƯỚC] \"Sau 18h30 tối, Hoa Bàng Vuông trước Nhà Riêng Thủ Trưởng nở rực rỡ thơm ngát cả hiên nhà!\"",
	"[QUÁN NƯỚC] \"Bay EC-225 ra Nhà Giàn DK1/15 (1555, 1315) hoặc ghé Đảo Song Tử Tây (-720, -1650) ngắm Hải đăng 36m đẹp lắm!\"",
]

## 30-Entry Nhật Ký Thủ Trưởng catalog (unlocked dynamically by gameplay + milestones!)
const DIARY_CATALOG: Array[Dictionary] = [
	{"id": "d01", "title": "01. Bình Minh Đầu Tiên Trên Hiên Nhà Thủ Trưởng", "text": "06:45 sáng, đứng từ hiên gỗ hướng biển nhìn ra tàu ngầm Kilo 636 HQ-182 Hà Nội neo uy nghi giữa nắng vàng Trường Sa."},
	{"id": "d02", "title": "02. Lễ Chào Cờ Dưới Cột Mốc Chủ Quyền", "text": "Toàn quân dân trang nghiêm chào Quốc kỳ giữa gió biển. Lời thề giữ biển khắc sâu trong tim mỗi người lính đảo."},
	{"id": "d03", "title": "03. Chén Trà Sen Sáng Cùng Tham Mưu Trưởng", "text": "Bàn tác chiến sáng rực bản đồ quần đảo. Mọi đơn vị báo cáo duy trì SSCĐ cấp 1 an toàn tuyệt đối."},
	{"id": "d04", "title": "04. Còi Xe Jeep UAZ-469 Trên Đường Ven Đảo", "text": "Vòng quanh đảo kiểm tra các phân khu, đi đến đâu bộ đội cũng đứng nghiêm chào, bà con vẫy tay cười rạng rỡ."},
	{"id": "d05", "title": "05. Khám Bệnh Cho Ngư Dân Bị Sốt Tại Bệnh Xá", "text": "Cùng Bác sĩ Phước và Y tá Nhung truyền nước, hạ sốt kịp thời cho ngư dân Quảng Ngãi vào tránh gió."},
	{"id": "d06", "title": "06. Đảm Bảo Nguồn Điện Mặt Trời & Nước Ngọt RO", "text": "Kiểm tra dàn pin mặt trời và hệ thống lọc nước biển RO — mạch sống xanh giúp cả thị trấn và vườn rau luôn đủ nước."},
	{"id": "d07", "title": "07. Tiết Kể Chuyện Biển Đảo Ở Trường Tiểu Học", "text": "Ánh mắt trong veo của 6 em học sinh Trường Sa khi nghe kể về lịch sử Hoàng Sa – Trường Sa và tàu ngầm Kilo 636 Hà Nội."},
	{"id": "d08", "title": "08. Tiếp Tế Đá Lạnh & Dầu Diesel Tại Âu Tàu", "text": "Những mẻ đá cây và nước ngọt miễn phí giúp tàu cá bà con yên tâm vươn khơi bám biển dài ngày."},
	{"id": "d09", "title": "09. Kiểm Tra Ngọn Hải Đăng 30m Trước Đêm Giông", "text": "Đèn pha Hải đăng quay đều 360 độ xuyên màn đêm, là điểm tựa vững chãi dẫn đường cho mọi con tàu về bến."},
	{"id": "d10", "title": "10. Nén Hương Bình An Tại Chùa Trường Sa Lớn", "text": "Tiếng chuông chùa ngân vang giữa sóng biển. Cầu cho quốc thái dân an, sóng yên biển lặng, mọi chuyến hải trình bình an."},
	{"id": "d11", "title": "11. Bữa Cơm Liên Hoan Hải Sản & Rau Xanh Đảo", "text": "Cá tươi Âu tàu kho tộ cùng rau cải xanh mướt hái tận vườn — hương vị mộc mạc mà ấm áp tình đồng đội."},
	{"id": "d12", "title": "12. Cứu Hộ Tàu Cá Hỏng Máy Giữa Trùng Khơi", "text": "Không để bất kỳ ngư dân nào đơn độc giữa đại dương. Tàu cá đã được lai dắt an toàn về Âu tàu Trường Sa!"},
	{"id": "d13", "title": "13. Chuyến Tàu HQ-571 Mang Quà & Thư Đất Liền", "text": "Còi tàu HQ-571 vang lên từ chân trời mang theo hàng trăm lá thư tay và tình cảm nồng hậu từ đất liền."},
	{"id": "d14", "title": "14. Trao Quà & Sách Vở Tận Tay Trường Tiểu Học", "text": "Tiếng cười reo vang của các cháu nhỏ khi ôm bộ sách truyện và bút màu mới gửi ra từ Hà Nội và TP.HCM."},
	{"id": "d15", "title": "15. Thăm Hỏi & Tặng Quà 6 Hộ Dân Thị Trấn", "text": "Tình quân dân cá nước bền chặt trong từng ngôi nhà mái ngói đỏ giữa Trường Sa Lớn."},
	{"id": "d16", "title": "16. Gửi Quà Động Viên Ngư Dân Âu Tàu", "text": "Bà con ngư dân xúc động nhận lá cờ Tổ quốc mới và hộp thuốc y tế trước chuyến đánh bắt xa bờ."},
	{"id": "d17", "title": "17. Vượt Sóng Ra Nhà Giàn DK1/15 Trao Quà", "text": "Bắt tay 3 chiến sĩ kiên cường trên sàn thép DK1/15: 'Còn người, còn Nhà Giàn!' — khoảnh khắc không thể nào quên."},
	{"id": "d18", "title": "18. Cảnh Báo Bão Nhiệt Đới Từ Trạm Khí Tượng", "text": "Áp suất giảm nhanh, gió biển nổi cấp mạnh. Toàn đảo lập tức bước vào phương án phòng chống bão khẩn cấp."},
	{"id": "d19", "title": "19. Gọi 4 Tàu Cá Vào Âu Tàu & Chằng Chống Nhà Dân", "text": "Bốn con tàu cá nối đuôi nhau vào Âu tàu an toàn, bộ đội Lữ đoàn 147 giúp từng hộ dân gia cố mái nhà."},
	{"id": "d20", "title": "20. Bão Tan · Cầu Vồng Rực Rỡ Bắt Ngang Trường Sa", "text": "Đứng vững qua tâm bão không một thiệt hại. Cầu vồng 7 sắc hiện lên rực rỡ báo hiệu ngày mới bình yên!"},
	{"id": "d21", "title": "21. Đêm Văn Nghệ Guitar Ấm Áp Tại Nhà Văn Hóa", "text": "Tiếng đàn guitar mộc mạc cùng lời ca Nơi Đảo Xa gắn kết cán bộ, chiến sĩ, bà con và đoàn khách đất liền."},
	{"id": "d22", "title": "22. Ly Trà Đá Quán Nước & Manh Mối Kỳ Quan", "text": "Ngồi quán nước bình dị nghe ngư dân kể chuyện về bãi san hô, tiếng hát cá voi và xác tàu cổ dưới rãnh sâu."},
	{"id": "d23", "title": "23. Buổi Câu Cá Thư Giãn Bên Cầu Cảng", "text": "Gió chiều mát lành, cần câu rung mạnh kéo lên chú cá mú tươi rói giữa làn nước trong vắt nhìn tận đáy."},
	{"id": "d24", "title": "24. Trận Bóng Chuyền 3v3 Sôi Nổi Chiều Đảo", "text": "Tiếng hò reo của các em nhỏ và những pha đập bóng đẹp mắt rèn luyện thể lực dẻo dai của lính đảo."},
	{"id": "d25", "title": "25. Báo Động SSCĐ · S-400 & Bastion-P Dựng Thẳng 90°", "text": "Đội hình phòng không và tên lửa bờ hiệp đồng tác chiến chính xác từng giây, giữ vững vùng trời vùng biển."},
	{"id": "d26", "title": "26. Hải Trình Chỉ Huy Tàu Ngầm Kilo 636 HQ-182 Hà Nội", "text": "Tự tay cầm lái con tàu ngầm điện-diesel Kilo 636 uy lực lặn êm rẽ sóng Biển Đông, hoặc tin tưởng giao quyền cho Thuyền phó AI."},
	{"id": "d27", "title": "27. Lặn Sâu -182m Khám Phá Xác Tàu Cổ Rãnh Đại Dương", "text": "Chùm đèn pha xuyên màn nước đen kịt hé lộ con tàu cổ huyền bí giữa rãnh sâu 250m."},
	{"id": "d28", "title": "28. Tiếng Hát Cá Voi Xanh Vang Vọng Trên Màn Sonar", "text": "Gã khổng lồ hiền hòa của đại dương trồi lên phun nước trắng xóa bên mạn tàu giữa nắng mai."},
	{"id": "d29", "title": "29. Chuyến Bay Trực Thăng EC-225 Qua Các Đảo Vệ Tinh", "text": "Nhìn từ trên cao, Song Tử Tây, Sinh Tồn, Nam Yết và Trường Sa Lớn như chuỗi ngọc xanh của Tổ quốc."},
	{"id": "d30", "title": "30. Kỷ Niệm Chương Chỉ Huy Trưởng Trường Sa", "text": "Ghi dấu hành trình gắn bó trọn vẹn với biển đảo quê hương — Trường Sa mãi trong trái tim mỗi người Việt Nam!"},
]

# --- 4-Stage Tropical Storm State ---
var storm_stage: int = 0 # 0=idle, 1=warning, 2=preparing, 3=landfall, 4=rainbow
var storm_timer: float = 0.0
var storm_prep_boats: bool = false
var storm_prep_roofs: bool = false
var storm_prep_rescue: bool = false
var storm_completed_count: int = 0

# --- HQ-561 4-Parcel Mainland Gift Chain ---
var gift_chain_active: bool = false
var gift_parcels: Dictionary = {
	"school": {"title": "Quà & Sách Trường Tiểu Học", "pos": Vector3(-142.0, 2.65, -230.0), "delivered": false, "thanks": "Thầy Khôi & 6 cháu học sinh reo vui: 'Cháu cảm ơn bác Thủ Trưởng và các cô chú đất liền gửi sách vở đẹp quá!'"},
	"town_families": {"title": "Thư & Quà 6 Hộ Dân Thị Trấn", "pos": Vector3(-124.0, 2.62, -210.4), "delivered": false, "thanks": "Anh Minh & Chị Lan xúc động: 'Nhận thư nhà từ đất liền mà rưng rưng nước mắt, cảm ơn Thủ Trưởng mang tận cửa!'"},
	"fishermen_lock": {"title": "Cờ Tổ Quốc & Thuốc Ngư Dân Âu Tàu", "pos": Vector3(-174.0, 2.80, -120.2), "delivered": false, "thanks": "Thuyền trưởng Huỳnh Văn Ba nắm chặt tay: 'Có lá cờ mới và hộp thuốc Thủ Trưởng trao, tàu tôi vững tâm vươn khơi!'"},
	"dk1_platform": {"title": "Quà & Thư Chiến Sĩ Nhà Giàn DK1/15", "pos": Vector3(1555.0, 12.02, 1321.5), "delivered": false, "thanks": "Đại úy Lê Văn Hùng (DK1/15) nghiêm chào: 'Nhận quà Thủ Trưởng vượt sóng mang ra, anh em Nhà Giàn ấm lòng vô cùng!'"},
}

# --- 8 Organic Civic Outreach Situations ("Sổ Dân Vận") ---
var civic_situations: Array[Dictionary] = [
	{"id": "fever_fisherman", "icon": "clinic", "title": "1. Khám cho ngư dân bị sốt cùng Bác sĩ", "pos": Vector3(-134.8, 2.62, -168.0), "done": false, "diary": "d05", "desc": "Ghé Trạm Y Tế (-132, -168) thăm hỏi ngư dân bị sốt và hỗ trợ Bác sĩ Phước cấp thuốc."},
	{"id": "solar_ro_check", "icon": "sun", "title": "2. Kiểm tra sự cố Trạm Điện Mặt Trời / Lọc RO", "pos": Vector3(-242.0, 2.52, -246.0), "done": false, "diary": "d06", "desc": "Tới khu Điện Mặt Trời & Lọc RO Tây Bắc (-242, -246) kiểm tra áp suất lọc nước ngọt cho Thị trấn."},
	{"id": "school_story", "icon": "school", "title": "3. Kể chuyện biển đảo tại Trường Tiểu Học", "pos": Vector3(-142.0, 2.65, -230.0), "done": false, "diary": "d07", "desc": "Ghé Trường Tiểu Học Trường Sa (-142, -232) giao lưu kể chuyện chủ quyền cùng 6 em nhỏ."},
	{"id": "ice_fuel_lock", "icon": "fuel", "title": "4. Cấp đá lạnh & dầu diesel tại Âu Tàu", "pos": Vector3(-204.0, 2.65, -124.0), "done": false, "diary": "d08", "desc": "Tới Trạm Đá Lạnh & Dầu Âu Tàu (-204, -128) duyệt lệnh cấp đá miễn phí cho tàu cá."},
	{"id": "lighthouse_check", "icon": "lighthouse", "title": "5. Kiểm tra đèn Hải Đăng 30m trước đêm giông", "pos": Vector3(86.0, 2.55, -184.0), "done": false, "diary": "d09", "desc": "Tới chân Hải Đăng Trường Sa (86, -192) kiểm tra trục xoay và nguồn điện dự phòng."},
	{"id": "pagoda_incense", "icon": "pagoda", "title": "6. Dâng hương cầu bình an tại Chùa Trường Sa", "pos": Vector3(114.0, 2.55, -184.0), "done": false, "diary": "d10", "desc": "Ghé Chùa Trường Sa Lớn (118, -192) dâng hương cùng Thầy Thích Minh Tâm cầu bình an cho đảo."},
	{"id": "seafood_feast", "icon": "cook", "title": "7. Mua hải sản Âu Tàu + hái rau nấu liên hoan", "pos": Vector3(-94.0, 2.50, -244.0), "done": false, "diary": "d11", "desc": "Thu hoạch rau xanh (-94, -246) hoặc nấu cá tươi trong Bếp Nhà Riêng tổ chức liên hoan quân dân."},
	{"id": "boat_rescue_choice", "icon": "sos", "title": "8. Tàu cá hỏng máy ngoài khơi (-480, 140)", "pos": Vector3(-480.0, 0.0, 140.0), "done": false, "diary": "d12", "desc": "Tàu cá QNg-918 báo hỏng máy! Chọn đích thân lái CSB 8002 / CQ-01 ra cứu HOẶC ra lệnh cử Tàu CSB 8002 & Trực Thăng SAR đi cứu!"},
]

var unlocked_diary_ids: Array[String] = ["d01"]
var fish_caught_count: int = 0
var caught_fish_bag: Array = [] # Array of {"species": String, "weight": float, "spot_id": String, "day": int}
var _clue_idx: int = 0

var _fishing_town: Node = null
var _rainbow_timer: float = 0.0
var _last_flag_bugle_day: int = -1
var _last_gift_pickup_day: int = -1


func _ready() -> void:
	GameState.wonder_discovered.connect(_on_wonder_unlocked)


func register_fishing_town(node: Node) -> void:
	_fishing_town = node


func _process(delta: float) -> void:
	# Play Morning Flag Ceremony Bugle automatically at 06:15 once per in-game day!
	if GameState.time_of_day >= 6.25 and GameState.time_of_day < 6.32 and _last_flag_bugle_day != GameState.day_count:
		_last_flag_bugle_day = GameState.day_count
		unlock_diary("d02")
		if AudioManager != null:
			AudioManager.play_flag_bugle()
		life_event_announced.emit("[CHỈ HUY] 06:15 — Tiếng kèn Chào Cờ sáng vang lên trên Quảng trường Cột Mốc Chủ Quyền!")

	if storm_stage == 0:
		return

	storm_timer -= delta
	if storm_stage == 1:
		# Stage 1 Warning -> transitions to Stage 2 once at least 1 prep starts or timer expires
		if storm_prep_boats and storm_prep_roofs and storm_prep_rescue:
			_enter_storm_stage(2)
		elif storm_timer <= 0.0:
			_enter_storm_stage(2)
	elif storm_stage == 2:
		if storm_timer <= 0.0:
			_enter_storm_stage(3)
	elif storm_stage == 3:
		if storm_timer <= 0.0:
			_enter_storm_stage(4)
	elif storm_stage == 4:
		_rainbow_timer -= delta
		if _rainbow_timer <= 0.0 or storm_timer <= 0.0:
			storm_stage = 0
			rainbow_visibility_changed.emit(false)
			if _fishing_town != null and _fishing_town.has_method("set_storm_shelter_active"):
				_fishing_town.call("set_storm_shelter_active", false)
			storm_stage_changed.emit(0, STORM_STAGE_NAMES[0])
			life_data_changed.emit()


# ==============================================================================
# 1. 4-STAGE TROPICAL STORM EVENT
# ==============================================================================
func start_tropical_storm_event() -> String:
	if storm_stage > 0 and storm_stage < 4:
		return "Sự kiện Ứng Phó Bão Nhiệt Đới đang diễn ra (%s)!" % STORM_STAGE_NAMES[storm_stage]
	storm_prep_boats = false
	storm_prep_roofs = false
	storm_prep_rescue = false
	unlock_diary("d18")
	_enter_storm_stage(1)
	return "[THỜI TIẾT] TRẠM KHÍ TƯỢNG BÁO BÃO KHẨN: Bão nhiệt đới hướng vào Trường Sa! Hãy mở Tablet -> Dân Vận để triển khai 3 lệnh ứng phó!"


func _enter_storm_stage(st: int) -> void:
	storm_stage = st
	match st:
		1:
			storm_timer = 35.0
			GameState.set_weather("rain", false)
			if AudioManager != null:
				AudioManager.play_ship_horn()
			life_event_announced.emit("[THỜI TIẾT] GIAI ĐOẠN 1/4 — CẢNH BÁO BÃO: Gọi 4 tàu cá vào Âu Tàu, điều HQĐB 147 chằng mái nhà & cử tàu trực cứu hộ!")
		2:
			storm_timer = 14.0
			GameState.set_weather("rain", false)
			life_event_announced.emit("[THỜI TIẾT] GIAI ĐOẠN 2/4 — CHUẨN BỊ ĐÓN BÃO: Gió giật mạnh dần, Hải đăng bật sáng, tàu cá nối đuôi nhau vào Âu Tàu!")
		3:
			storm_timer = 26.0
			GameState.set_weather("storm", false)
			life_event_announced.emit("[THỜI TIẾT] GIAI ĐOẠN 3/4 — BÃO LỚN ĐỔ BỘ: Mưa rào nặng hạt, sóng cao 2m, gió rít dữ dội — Hải đăng xuyên màn mưa bảo vệ đảo!")
		4:
			storm_timer = 38.0
			_rainbow_timer = 38.0
			storm_completed_count += 1
			GameState.set_weather("calm", false)
			rainbow_visibility_changed.emit(true)
			var bonus_ok := storm_prep_boats and storm_prep_roofs and storm_prep_rescue
			var p_add := 12.0 if bonus_ok else 7.0
			var m_add := 15.0 if bonus_ok else 9.0
			GameState.add_prestige(p_add)
			GameState.add_morale(m_add)
			unlock_diary("d20")
			life_event_announced.emit("[THỜI TIẾT] GIAI ĐOẠN 4/4 — BÃO TAN CẦU VỒNG RỰC RỠ! Toàn đảo an toàn tuyệt đối (+%.0f Uy tín, +%.0f Tình Quân Dân)!" % [p_add, m_add])
	storm_stage_changed.emit(storm_stage, STORM_STAGE_NAMES[clampi(storm_stage, 0, STORM_STAGE_NAMES.size() - 1)])
	life_data_changed.emit()


func issue_storm_prep_action(prep_id: String) -> String:
	if storm_stage == 0:
		start_tropical_storm_event()
	var msg := ""
	match prep_id:
		"shelter_boats":
			storm_prep_boats = true
			if _fishing_town != null and _fishing_town.has_method("set_storm_shelter_active"):
				_fishing_town.call("set_storm_shelter_active", true)
			if AudioManager != null:
				AudioManager.play_ship_horn()
			msg = "[HẠM ĐỘI] Đã gọi toàn bộ 4 tàu cá vào Âu Tàu Trường Sa neo đậu tránh bão an toàn!"
		"brace_roofs":
			storm_prep_roofs = true
			IslandCommandManager.issue_garrison_order("civic_outreach")
			msg = "[CHỈ HUY] Đã điều Lữ đoàn HQĐB 147 tỏa sang Thị trấn giúp 6 hộ dân chằng chống mái nhà!"
		"rescue_standby":
			storm_prep_rescue = true
			IslandCommandManager.issue_fleet_order("csb8002", "rescue")
			IslandCommandManager.issue_fleet_order("csb8002", "csb_heli_patrol")
			msg = "[CỨU HỘ] Đã cử Tàu Cảnh Sát Biển CSB 8002 & Trực Thăng SAR xuất kích ứng trực cứu hộ vùng biển Trường Sa!"
	if storm_prep_boats and storm_prep_roofs and storm_prep_rescue:
		unlock_diary("d19")
		if storm_stage == 1:
			_enter_storm_stage(2)
	life_data_changed.emit()
	if not msg.is_empty():
		life_event_announced.emit(msg)
	return msg


# ==============================================================================
# 2. HQ-561 MAINLAND GIFTS & LETTERS CHAIN (4 PARCELS)
# ==============================================================================
func start_hq561_gift_chain() -> String:
	if _last_gift_pickup_day == GameState.day_count:
		var cd_msg := "[DÂN VẬN] Hôm nay Thủ Trưởng đã tiếp nhận đủ 4 kiện quà HQ-571 rồi! Hãy trao tận tay bà con & chiến sĩ hoặc chờ chuyến tàu ngày mai."
		life_event_announced.emit(cd_msg)
		return cd_msg
	if IslandCommandManager != null and not IslandCommandManager.is_hq561_available_for_gifts():
		var wait_msg := "[HẠM ĐỘI] Tàu tiếp tế HQ-571 hiện đang ngoài khơi! Hãy chờ tàu cập Cảng Đất Liền (08:30–11:30 / 15:00–18:00) hoặc mở Tablet -> Chỉ Huy gọi chuyến tiếp tế khẩn cấp."
		life_event_announced.emit(wait_msg)
		return wait_msg
	_last_gift_pickup_day = GameState.day_count
	gift_chain_active = true
	for k in gift_parcels.keys():
		gift_parcels[k]["delivered"] = false
	GameState.add_inventory("mainland_gifts", 4)
	unlock_diary("d13")
	if AudioManager != null:
		AudioManager.play_ship_horn()
	var msg := "[DÂN VẬN] Đã tiếp nhận 4 kiện Quà & Thư Đất Liền từ tàu HQ-571! Hãy vào phòng tương tác hoặc trò chuyện trao tận tay Trường Học, Thị Trấn, Âu Tàu và DK1/15!"
	life_event_announced.emit(msg)
	life_data_changed.emit()
	return msg


func deliver_gift_parcel(parcel_key: String) -> String:
	if not gift_parcels.has(parcel_key):
		return ""
	var p: Dictionary = gift_parcels[parcel_key]
	if bool(p["delivered"]):
		return ""
	if int(GameState.inventory.get("mainland_gifts", 0)) <= 0:
		return ""
	p["delivered"] = true
	GameState.add_inventory("mainland_gifts", -1)
	gift_chain_active = (get_delivered_gift_count() < gift_parcels.size())
	GameState.add_prestige(4.0)
	GameState.add_morale(5.0)
	match parcel_key:
		"school": unlock_diary("d14")
		"town_families": unlock_diary("d15")
		"fishermen_lock": unlock_diary("d16")
		"dk1_platform": unlock_diary("d17")
	var msg := "[QUÀ ĐẤT LIỀN] " + str(p["thanks"]) + " (+4 Uy tín · +5 QĐ)"
	life_event_announced.emit(msg)
	life_data_changed.emit()
	return msg


func get_delivered_gift_count() -> int:
	var c := 0
	for k in gift_parcels.keys():
		if bool(gift_parcels[k]["delivered"]):
			c += 1
	return c


# ==============================================================================
# 3. 8 ORGANIC CIVIC OUTREACH SITUATIONS ("SỔ DÂN VẬN")
# ==============================================================================
func complete_civic_situation(sit_id: String, custom_msg: String = "") -> bool:
	for s in civic_situations:
		if str(s["id"]) == sit_id:
			if bool(s["done"]):
				return false
			s["done"] = true
			GameState.add_prestige(4.0)
			GameState.add_morale(5.0)
			unlock_diary(str(s["diary"]))
			var msg := custom_msg if not custom_msg.is_empty() else ("[DÂN VẬN] Hoàn thành: %s (+4 Uy tín · +5 QĐ)!" % s["title"])
			life_event_announced.emit(msg)
			life_data_changed.emit()
			return true
	return false


func resolve_offshore_boat_rescue(mode_or_fleet: Variant = false) -> String:
	if mode_or_fleet is String:
		var mode_s := (mode_or_fleet as String).to_lower()
		if mode_s == "csb8002" or mode_s == "csb_heli":
			var completed := complete_civic_situation(
				"boat_rescue_choice",
				"[CỨU HỘ] Tàu Cảnh Sát Biển CSB 8002 & Trực Thăng SAR đã cứu hộ thành công tàu cá QNg-918 ngoài khơi! (+5 Uy tín · +6 QĐ)"
			)
			if completed:
				GameState.add_prestige(1.0)
				GameState.add_morale(1.0)
			return "Tàu CSB 8002 & Trực Thăng SAR đã hoàn thành cứu hộ tàu cá ngoài khơi!"
		elif mode_s == "fleet" or mode_s == "order" or mode_s == "true":
			mode_or_fleet = true
		else:
			mode_or_fleet = false

	var by_fleet_order := bool(mode_or_fleet)
	if by_fleet_order:
		IslandCommandManager.issue_fleet_order("csb8002", "rescue")
		IslandCommandManager.issue_fleet_order("csb8002", "csb_heli_rescue")
		complete_civic_situation(
			"boat_rescue_choice",
			"[CỨU HỘ] Thủ Trưởng ra lệnh cử Tàu CSB 8002 & Trực Thăng SAR xuất kích cứu hộ thành công tàu cá QNg-918 ngoài khơi! (+4 Uy tín · +5 QĐ)"
		)
		return "Đã cử Tàu CSB 8002 & Trực Thăng SAR xuất kích cứu hộ tàu cá hỏng máy!"
	else:
		var completed_self := complete_civic_situation(
			"boat_rescue_choice",
			"[CỨU HỘ] Thủ Trưởng đích thân lái tàu vượt sóng cứu hộ thành công ngư dân QNg-918! (+6 Uy tín · +7 QĐ)"
		)
		if completed_self:
			GameState.add_prestige(2.0)
			GameState.add_morale(2.0)
		return "Thủ Trưởng đích thân cứu hộ thành công tàu cá ngoài khơi!"


func get_completed_civic_count() -> int:
	var c := 0
	for s in civic_situations:
		if bool(s["done"]):
			c += 1
	return c


# ==============================================================================
# 4. RELAXING ISLAND LIFE: CAFE CLUES, GUITAR NIGHT, PIER FISHING
# ==============================================================================
func get_next_cafe_wonder_clue() -> String:
	unlock_diary("d22")
	var line := WONDER_CLUES[_clue_idx % WONDER_CLUES.size()]
	_clue_idx += 1
	return line


func add_caught_fish(species: String, weight: float, spot_id: String = "") -> void:
	var clean_species := species.strip_edges()
	if clean_species.is_empty():
		clean_species = "Cá Hồng Trường Sa"
	var clean_weight := maxf(snappedf(weight, 0.01), 0.1)
	var cur_day := GameState.day_count if GameState != null else 1
	caught_fish_bag.append({
		"species": clean_species,
		"weight": clean_weight,
		"spot_id": spot_id,
		"day": cur_day,
	})
	fish_caught_count += 1
	if GameState != null:
		GameState.add_inventory("seafood", 1)
	unlock_diary("d23")
	life_data_changed.emit()


func has_caught_fish() -> bool:
	return not caught_fish_bag.is_empty()


func get_caught_fish_list() -> Array:
	return caught_fish_bag.duplicate(true)


func get_latest_caught_fish() -> Dictionary:
	if caught_fish_bag.is_empty():
		return {}
	var last_v: Variant = caught_fish_bag[caught_fish_bag.size() - 1]
	return (last_v as Dictionary).duplicate(true) if last_v is Dictionary else {}


func consume_latest_caught_fish() -> Dictionary:
	if caught_fish_bag.is_empty():
		return {}
	var popped_v: Variant = caught_fish_bag.pop_back()
	var popped: Dictionary = (popped_v as Dictionary).duplicate(true) if popped_v is Dictionary else {}
	if GameState != null and int(GameState.inventory.get("seafood", 0)) > 0:
		GameState.add_inventory("seafood", -1)
	life_data_changed.emit()
	return popped


func perform_pier_fishing() -> String:
	var catches: PackedStringArray = PackedStringArray(["Cá Ngừ Đại Dương", "Cá Mú Đỏ Trường Sa", "Mực Lá Tươi", "Cá Hồng Biển Đông"])
	var catch_name: String = catches[(fish_caught_count + int(Time.get_ticks_msec() / 100)) % catches.size()]
	add_caught_fish(catch_name, 1.5, "fishing_naval_pier")
	GameState.add_stamina(12.0)
	GameState.add_morale(2.0)
	var msg := "[CÂU CÁ] Câu cá thành công: Kéo lên 1 con %s tươi rói (+1 Hải sản, +12 Thể lực)!" % catch_name
	life_event_announced.emit(msg)
	return msg


# ==============================================================================
# 5. 30-ENTRY NHẬT KÝ THỦ TRƯỞNG
# ==============================================================================
func unlock_diary(diary_id: String) -> void:
	if diary_id.is_empty() or unlocked_diary_ids.has(diary_id):
		return
	unlocked_diary_ids.append(diary_id)
	# Also mirror onto GameState.trophies_log so Commander Home Trophy Cabinet displays every unlocked memory!
	for d in DIARY_CATALOG:
		if str(d["id"]) == diary_id:
			GameState.add_trophy_entry("Nhật Ký Thủ Trưởng", str(d["title"]), str(d["text"]))
			break
	if unlocked_diary_ids.size() >= 12 and not unlocked_diary_ids.has("d30"):
		unlocked_diary_ids.append("d30")
		GameState.add_trophy_entry("Nhật Ký Thủ Trưởng", str(DIARY_CATALOG[29]["title"]), str(DIARY_CATALOG[29]["text"]))
	life_data_changed.emit()


func _on_wonder_unlocked(wid: String, _title: String) -> void:
	match wid:
		"abyss_wreck": unlock_diary("d27")
		"blue_whale": unlock_diary("d28")
		"satellite_islands": unlock_diary("d29")
		"dk1_platform": unlock_diary("d17")


func export_save_dict() -> Dictionary:
	var gifts_done: Array[String] = []
	for k in gift_parcels.keys():
		if bool(gift_parcels[k]["delivered"]):
			gifts_done.append(str(k))
	var civ_done: Array[String] = []
	for s in civic_situations:
		if bool(s["done"]):
			civ_done.append(str(s["id"]))
	return {
		"storm_completed_count": storm_completed_count,
		"gift_chain_active": gift_chain_active,
		"last_gift_pickup_day": _last_gift_pickup_day,
		"gifts_done": gifts_done,
		"civic_done": civ_done,
		"unlocked_diary_ids": unlocked_diary_ids,
		"fish_caught_count": fish_caught_count,
		"caught_fish_bag": caught_fish_bag.duplicate(true),
	}


func import_save_dict(d: Dictionary) -> void:
	# Always cleanly clear transient storm / rainbow state before restoring save!
	storm_stage = 0
	storm_timer = 0.0
	_rainbow_timer = 0.0
	storm_prep_boats = false
	storm_prep_roofs = false
	storm_prep_rescue = false
	rainbow_visibility_changed.emit(false)
	storm_stage_changed.emit(0, STORM_STAGE_NAMES[0])
	if _fishing_town != null and _fishing_town.has_method("set_storm_shelter_active"):
		_fishing_town.call("set_storm_shelter_active", false)

	caught_fish_bag.clear()
	if d.is_empty():
		life_data_changed.emit()
		return
	storm_completed_count = int(d.get("storm_completed_count", 0))
	gift_chain_active = bool(d.get("gift_chain_active", false))
	_last_gift_pickup_day = int(d.get("last_gift_pickup_day", -1))
	fish_caught_count = int(d.get("fish_caught_count", 0))
	var bag_v: Variant = d.get("caught_fish_bag", [])
	if bag_v is Array:
		for item in bag_v:
			if item is Dictionary:
				var fd := item as Dictionary
				caught_fish_bag.append({
					"species": str(fd.get("species", "Cá Hồng Trường Sa")),
					"weight": maxf(snappedf(float(fd.get("weight", 1.2)), 0.01), 0.1),
					"spot_id": str(fd.get("spot_id", "")),
					"day": int(fd.get("day", 1)),
				})
	var gdone: Array = d.get("gifts_done", [])
	for k in gift_parcels.keys():
		gift_parcels[k]["delivered"] = gdone.has(k)
	var cdone: Array = d.get("civic_done", [])
	for s in civic_situations:
		s["done"] = cdone.has(str(s["id"]))
	unlocked_diary_ids.clear()
	var dids: Array = d.get("unlocked_diary_ids", ["d01"])
	for di in dids:
		unlocked_diary_ids.append(str(di))
	if unlocked_diary_ids.is_empty():
		unlocked_diary_ids.append("d01")
	life_data_changed.emit()
