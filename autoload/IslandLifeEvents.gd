extends Node

## Wave 6 Living Soul & Civic Events Orchestrator (Autoload: IslandLifeEvents):
## 1. 4-Stage Tropical Storm Response (Warning -> Prep Orders -> Landfall -> Post-Storm Rainbow + Big Reward!)
## 2. HQ-571 Mainland Gifts & Letters Chain (4 heartfelt hand-deliveries: School, 11 Town Families, Fishermen, DK1/15)
## 3. 10 Organic Civic Outreach & Civil-Military Aviation Situations ("Sổ Dân Vận", incl. C-295M Airlift & MEDEVAC!)
## 4. Relaxing Island Life (Cafe Wonder Clues, Cultural Night Guitar, Pier/Lock Fishing)
## 5. 42-Entry Auto-Unlocking "Nhật Ký Thủ Trưởng" (displayed in Commander Home & Tablet Tab 5, incl. Oil & Gas, Su-30MK2, Maritime SAR 115 & HQ Conferences!)

signal life_event_announced(msg: String)
signal storm_stage_changed(stage: int, label: String)
signal rainbow_visibility_changed(active: bool)
signal life_data_changed()
signal airlift_cargo_delivered(delivery_count: int, is_medevac: bool)
signal medevac_stage_changed(stage: int, stage_name: String)
signal medevac_dispatch_requested(source_room: String)

enum MedevacStage {
	IDLE = 0,
	WAITING_TRANSFER = 1,
	AIRBORNE_COMPLETE = 2,
}

const MEDEVAC_STAGE_NAMES: PackedStringArray = [
	"idle",
	"waiting_transfer",
	"airborne_complete",
]

const MEDEVAC_STAGE_LABELS_VI: PackedStringArray = [
	"Bình thường (Trực sẵn sàng MEDEVAC 24/7)",
	"Chờ xác nhận chuyển tuyến MEDEVAC (Bệnh Viện Quân Dân Y -> Nhà Ga C-295M)",
	"C-295M 8901 đã xuất kích chuyển bệnh nhân về đất liền",
]

const MEDEVAC_CASES: Array[Dictionary] = [
	{"patient": "Ngư dân Nguyễn Văn Hải (Tàu cá QNg-91824)", "condition": "chấn thương nặng ngoài khơi"},
	{"patient": "Ngư dân Trần Quốc Tuấn (Tàu cá BĐ-94218)", "condition": "viêm ruột thừa cấp trên biển"},
	{"patient": "Ngư dân Lê Văn Phước (Tàu cá KH-90156)", "condition": "tai biến giảm áp lặn sâu"},
]

const OIL_MEDEVAC_CASES: Array[Dictionary] = [
	{"patient": "KS. Đặng Văn Khải (Giàn Đại Hùng-TS)", "condition": "chấn thương sàn khoan cần đưa gấp về Bệnh Xá"},
	{"patient": "KS. Nguyễn Minh Tuấn (Giàn Đại Hùng-TS)", "condition": "bỏng hơi áp suất cao tại tầng công nghệ"},
	{"patient": "KS. Trần Quang Vũ (Giàn Đại Hùng-TS)", "condition": "ngất do sốc nhiệt buồng tua-bin giàn khoan"},
]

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
	"[QUÁN NƯỚC] \"Sau 18h30 tối, Hoa Bàng Vuông trước Nhà Công Vụ Thủ Trưởng Quốc Thông nở rực rỡ thơm ngát cả hiên nhà!\"",
	"[QUÁN NƯỚC] \"Bay EC-225 ra Nhà Giàn DK1/15 (1555, 1315) hoặc ghé Đảo Song Tử Tây (-720, -1650) ngắm Hải đăng 36m đẹp lắm!\"",
]

## 42-Entry Nhật Ký Thủ Trưởng catalog (unlocked dynamically by gameplay + milestones!)
const DIARY_CATALOG: Array[Dictionary] = [
	{"id": "d01", "title": "01. Bình Minh Đầu Tiên Trên Hiên Nhà Gia Đình Quốc Thông", "text": "06:45 sáng, Chỉ Huy Trưởng Quốc Thông cùng vợ Phương Anh và hai con Quốc Minh, Minh Anh đứng trên hiên gỗ Nhà Công Vụ nhìn ra tàu ngầm Kilo 636 HQ-182 Hà Nội neo uy nghi giữa nắng vàng Trường Sa."},
	{"id": "d02", "title": "02. Lễ Chào Cờ Dưới Cột Mốc Chủ Quyền", "text": "Toàn quân dân trang nghiêm chào Quốc kỳ giữa gió biển. Lời thề giữ biển khắc sâu trong tim mỗi người lính đảo."},
	{"id": "d03", "title": "03. Chén Trà Sen Sáng Cùng Tham Mưu Trưởng", "text": "Bàn tác chiến sáng rực bản đồ quần đảo. Mọi đơn vị báo cáo duy trì SSCĐ cấp 1 an toàn tuyệt đối."},
	{"id": "d04", "title": "04. Còi Xe Jeep UAZ-469 Trên Đường Ven Đảo", "text": "Vòng quanh đảo kiểm tra các phân khu, đi đến đâu bộ đội cũng đứng nghiêm chào, bà con vẫy tay cười rạng rỡ."},
	{"id": "d05", "title": "05. Khám Bệnh Cho Ngư Dân Bị Sốt Tại Bệnh Xá", "text": "Cùng Bác sĩ Phước và Y tá Nhung truyền nước, hạ sốt kịp thời cho ngư dân Quảng Ngãi vào tránh gió."},
	{"id": "d06", "title": "06. Đảm Bảo Nguồn Điện Mặt Trời & Nước Ngọt RO", "text": "Kiểm tra dàn pin mặt trời và hệ thống lọc nước biển RO — mạch sống xanh giúp cả thị trấn và vườn rau luôn đủ nước."},
	{"id": "d07", "title": "07. Tiết Kể Chuyện Biển Đảo Ở Trường Tiểu - Trung Học Trường Sa", "text": "Ánh mắt trong veo của Quốc Minh, Minh Anh và các em học sinh Trường Tiểu - Trung Học Trường Sa khi nghe kể về lịch sử Hoàng Sa - Trường Sa và tàu ngầm Kilo 636 Hà Nội."},
	{"id": "d08", "title": "08. Tiếp Tế Đá Lạnh & Dầu Diesel Tại Âu Tàu", "text": "Những mẻ đá cây và nước ngọt miễn phí giúp tàu cá bà con yên tâm vươn khơi bám biển dài ngày."},
	{"id": "d09", "title": "09. Kiểm Tra Ngọn Hải Đăng 30m Trước Đêm Giông", "text": "Đèn pha Hải đăng quay đều 360 độ xuyên màn đêm, là điểm tựa vững chãi dẫn đường cho mọi con tàu về bến."},
	{"id": "d10", "title": "10. Nén Hương Bình An Tại Chùa Trường Sa Lớn", "text": "Tiếng chuông chùa ngân vang giữa sóng biển. Cầu cho quốc thái dân an, sóng yên biển lặng, mọi chuyến hải trình bình an."},
	{"id": "d11", "title": "11. Bữa Cơm Liên Hoan Hải Sản & Rau Xanh Đảo", "text": "Cá tươi Âu tàu kho tộ do Phương Anh nấu cùng rau cải xanh mướt hái tận vườn — cả nhà Quốc Thông, Quốc Minh, Minh Anh quây quần ấm áp tình quân dân đảo xa."},
	{"id": "d12", "title": "12. Cứu Hộ Tàu Cá Hỏng Máy Giữa Trùng Khơi", "text": "Không để bất kỳ ngư dân nào đơn độc giữa đại dương. Tàu cá đã được lai dắt an toàn về Âu tàu Trường Sa!"},
	{"id": "d13", "title": "13. Chuyến Tàu HQ-571 Mang Quà & Thư Đất Liền", "text": "Còi tàu HQ-571 vang lên từ chân trời mang theo hàng trăm lá thư tay từ ông bà đất liền gửi thăm gia đình Quốc Thông - Phương Anh, sách mới cho Quốc Minh và Minh Anh cùng tình cảm nồng hậu gửi quân dân Trường Sa."},
	{"id": "d14", "title": "14. Trao Quà & Sách Vở Tận Tay Trường Tiểu - Trung Học Trường Sa", "text": "Tiếng cười reo vang của Quốc Minh, Minh Anh và các em học sinh Trường Tiểu - Trung Học Trường Sa khi ôm bộ sách truyện và bút màu mới gửi ra từ Hà Nội và TP.HCM."},
	{"id": "d15", "title": "15. Thăm Hỏi & Tặng Quà 11 Hộ Dân Thị Trấn", "text": "Tình quân dân cá nước bền chặt trong từng ngôi nhà mái ngói đỏ giữa Trường Sa Lớn."},
	{"id": "d16", "title": "16. Gửi Quà Động Viên Ngư Dân Âu Tàu", "text": "Bà con ngư dân xúc động nhận lá cờ Tổ quốc mới và hộp thuốc y tế trước chuyến đánh bắt xa bờ."},
	{"id": "d17", "title": "17. Vượt Sóng Ra Nhà Giàn DK1/15 Trao Quà", "text": "Bắt tay 5 chiến sĩ kiên cường trên sàn thép DK1/15: 'Còn người, còn Nhà Giàn!' — khoảnh khắc không thể nào quên."},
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
	{"id": "d30", "title": "30. Kỷ Niệm Chương Chỉ Huy Trưởng Quốc Thông", "text": "Ghi dấu hành trình gắn bó trọn vẹn của Chỉ Huy Trưởng Quốc Thông cùng gia đình Phương Anh, Quốc Minh và Minh Anh nơi đầu sóng ngọn gió — Trường Sa mãi là quê hương thân thương trong trái tim mỗi người Việt Nam!"},
	{"id": "d31", "title": "31. Cầu Hàng Không C-295M Chở Quà & Báo Xuân Đất Liền", "text": "Cánh quạt đôi C-295M 8901 hạ cánh êm ái xuống Đường băng 09/27 Trường Sa, mang theo nhu yếu phẩm, thuốc men và những số báo xuân ấm áp từ đất liền."},
	{"id": "d32", "title": "32. Chuyến Bay Cấp Cứu Đường Không MEDEVAC Giữa Trùng Khơi", "text": "Hiệp đồng thần tốc giữa Bệnh Viện Quân Dân Y, Nhà Ga Hàng Không và kíp bay C-295M 8901 đưa ngư dân gặp nạn về đất liền điều trị kịp thời — mệnh lệnh từ trái tim người lính đảo!"},
	{"id": "d33", "title": "33. Chuyến Xuất Bán Dầu Thô Đầu Tiên Từ FSO Trường Sa-01", "text": "Lô dầu thô đầu tiên từ Cụm Giàn Đại Hùng-TS qua tàu kho nổi FSO Trường Sa-01 được xuất bán thành công, đóng góp nguồn lực năng lượng và tiếp thêm nhiên liệu ổn định cho toàn đảo Trường Sa Lớn!"},
	{"id": "d34", "title": "34. Khống Chế Thành Công Sự Cố Áp Suất Giàn Đại Hùng-TS", "text": "Phối hợp chặt chẽ giữa Phòng SCADA, đội kỹ sư HSE và hệ thống van chống phun trào BOP đã kịp thời khống chế áp suất đầu giếng, bảo vệ an toàn tuyệt đối cho Giàn Đại Hùng-TS và môi trường Biển Đông!"},
	{"id": "d35", "title": "35. Lệnh Khóa ESD & Sơ Tán An Toàn Kíp Kỹ Sư Trước Bão Lớn", "text": "Trước cơn sóng dữ Biển Đông, lệnh khóa khẩn cấp ESD và chuyến bay sơ tán khẩn cấp đưa toàn bộ kỹ sư từ Giàn Đại Hùng-TS về Đảo Trường Sa Lớn an toàn tuyệt đối — tính mạng con người là trên hết!"},
	{"id": "d36", "title": "36. Hổ Mang Chúa Su-30MK2 Cất Cánh Từ Trường Sa", "text": "Từ Sân đỗ Trực chiến QRA Lô P-I phía Bắc đường băng 09/27, cặp tiêm kích đa năng Su-30MK2 số hiệu 8581 và 8582 rền vang hai động cơ đốt tăng lực AL-31FP lao vút lên bầu trời xanh Trường Sa, mở rộng lưới radar Bars N011M bảo vệ vững chắc vùng trời Tổ quốc!"},
	{"id": "d37", "title": "37. Hiệp Đồng Tuần Tra Không - Hải Quân Toàn Quần Đảo", "text": "Biên đội tiêm kích Su-30MK2 gầm vang trên không hiệp đồng chặt chẽ cùng Kỳ Hạm HQ-179 Đinh Tiên Hoàng, Tàu CSB 8002 và Tàu Ngầm Kilo 636 HQ-182 rẽ sóng tuần tra khắp quần đảo Trường Sa - thế trận phòng thủ liên hoàn vững như bàn thạch nơi đầu sóng ngọn gió!"},
	{"id": "d38", "title": "38. Cứu Hộ Ngư Dân Biển Xa · Hợp Đồng Quân - Dân Y 115", "text": "Giữa sóng gió trùng khơi Trường Sa, lực lượng Trực thăng SAR và Tàu Cảnh Sát Biển kịp thời cẩu vớt ngư dân gặp nạn, bàn giao thẳng cho Xe Cấp Cứu 115 đưa về Bệnh Viện Quân Dân Y Trường Sa điều trị an toàn - không để bất kỳ ngư dân nào bị bỏ lại trên biển!"},
	{"id": "d39", "title": "39. Chủ Trì Họp Giao Ban Tại Phòng Họp Tầng 2 Sở Chỉ Huy", "text": "Đại tá Quốc Thông chủ trì phiên Họp Giao Ban Đảo tại Phòng Họp Tầng 2 Sở Chỉ Huy, nắm chắc tình hình khí tượng, dự trữ hậu cần, cứu hộ SAR và ban hành chỉ đạo điều hành toàn đảo."},
	{"id": "d40", "title": "40. Chủ Trì Hội Nghị Đảng Ủy / Sinh Hoạt Cấp Ủy Trường Sa", "text": "Hội Nghị Đảng Ủy Trường Sa họp nghiêm túc tại Phòng Họp Tầng 2 Sở Chỉ Huy, thống nhất Nghị quyết thi đua quyết thắng, chăm lo đời sống 11 hộ dân Thị trấn và bồi dưỡng đội ngũ cán bộ chiến sĩ."},
	{"id": "d41", "title": "41. Chủ Trì Họp Hiệp Đồng Tác Chiến Hải - Không Quân", "text": "14 chỉ huy Kỳ Hạm HQ-179, Tàu Ngầm Kilo 636, CSB 8002, CSB 8005, Su-30MK2 và các ban ngành hội tụ tại Phòng Họp Tầng 2 thống nhất phương án hiệp đồng bảo vệ vững chắc vùng biển trời Trường Sa."},
	{"id": "d42", "title": "42. Đón Tiếp Đoàn Công Tác Đất Liền Tại Nhà Khách Thủ Đô", "text": "Tại Phòng Tiếp Khách Tầng 1 Nhà Khách Thủ Đô, Đại tá Quốc Thông đón tiếp trọng thị đoàn công tác từ đất liền ra thăm Trường Sa, thắt chặt tình cảm thiêng liêng giữa đất liền và đảo xa."},
]

# --- 4-Stage Tropical Storm State ---
var storm_stage: int = 0 # 0=idle, 1=warning, 2=preparing, 3=landfall, 4=rainbow
var storm_timer: float = 0.0
var storm_prep_boats: bool = false
var storm_prep_roofs: bool = false
var storm_prep_rescue: bool = false
var storm_prep_rig_evac: bool = false
var storm_completed_count: int = 0

# --- V8.4.0 Offshore Oil Rig Emergencies State ---
const OIL_MEDEVAC_INITIAL_DELAY_SEC: float = 420.0
const OIL_MEDEVAC_REPEAT_INTERVAL_SEC: float = 600.0

var oil_medevac_active: bool = false
var oil_medevac_case_title: String = ""
var oil_medevac_completed_count: int = 0
var oil_medevac_dispatched: bool = false
var _oil_medevac_case_idx: int = 0
var _oil_emergency_cooldown: float = OIL_MEDEVAC_INITIAL_DELAY_SEC
var _oil_emergency_cycle: int = 0
var _oil_blowout_was_active: bool = false
var _standalone_rig_evac_rewarded_day: int = -1

# --- HQ-561 4-Parcel Mainland Gift Chain ---
var gift_chain_active: bool = false
var gift_parcels: Dictionary = {
	"school": {"title": "Quà & Sách Trường Tiểu - Trung Học Trường Sa", "pos": Vector3(-142.0, 2.65, -230.0), "delivered": false, "thanks": "Cô Thư, Thầy Quân cùng các em học sinh reo vui — Quốc Minh và Minh Anh chạy lại ôm Bố Quốc Thông: 'Cảm ơn Bố và các cô chú đất liền gửi sách vở đẹp quá!'"},
	"town_families": {"title": "Thư & Quà 11 Hộ Dân Thị Trấn", "pos": Vector3(-124.0, 2.62, -210.4), "delivered": false, "thanks": "Anh Minh & Chị Lan xúc động: 'Nhận thư nhà từ đất liền mà rưng rưng nước mắt, cảm ơn Thủ Trưởng mang tận cửa!'"},
	"fishermen_lock": {"title": "Cờ Tổ Quốc & Thuốc Ngư Dân Âu Tàu", "pos": Vector3(-174.0, 2.80, -120.2), "delivered": false, "thanks": "Thuyền trưởng Huỳnh Văn Ba nắm chặt tay: 'Có lá cờ mới và hộp thuốc Thủ Trưởng trao, tàu tôi vững tâm vươn khơi!'"},
	"dk1_platform": {"title": "Quà & Thư Chiến Sĩ Nhà Giàn DK1/15", "pos": Vector3(1555.0, 12.02, 1321.5), "delivered": false, "thanks": "Đại úy Lê Văn Hùng (DK1/15) nghiêm chào: 'Nhận quà Thủ Trưởng vượt sóng mang ra, anh em Nhà Giàn ấm lòng vô cùng!'"},
}

# --- 10 Organic Civic Outreach & Civil-Military Aviation Situations ("Sổ Dân Vận") ---
var civic_situations: Array[Dictionary] = [
	{"id": "fever_fisherman", "icon": "clinic", "title": "1. Khám cho ngư dân bị sốt cùng Bác sĩ", "pos": Vector3(-134.8, 2.62, -168.0), "done": false, "diary": "d05", "desc": "Ghé Bệnh Viện Quân Dân Y (-132, -168) thăm hỏi ngư dân bị sốt và hỗ trợ Bác sĩ Phước cấp thuốc."},
	{"id": "solar_ro_check", "icon": "sun", "title": "2. Kiểm tra sự cố Trạm Điện Mặt Trời / Lọc RO", "pos": Vector3(-242.0, 2.52, -246.0), "done": false, "diary": "d06", "desc": "Tới khu Điện Mặt Trời & Lọc RO Tây Bắc (-242, -246) kiểm tra áp suất lọc nước ngọt cho Thị trấn."},
	{"id": "school_story", "icon": "school", "title": "3. Kể chuyện biển đảo tại Trường Tiểu - Trung Học Trường Sa", "pos": Vector3(-142.0, 2.65, -230.0), "done": false, "diary": "d07", "desc": "Ghé Trường Tiểu - Trung Học Trường Sa (-142, -232) giao lưu kể chuyện chủ quyền cùng thầy cô, hai bé Quốc Minh - Minh Anh và các em học sinh."},
	{"id": "ice_fuel_lock", "icon": "fuel", "title": "4. Cấp đá lạnh & dầu diesel tại Âu Tàu", "pos": Vector3(-204.0, 2.65, -124.0), "done": false, "diary": "d08", "desc": "Tới Trạm Đá Lạnh & Dầu Âu Tàu (-204, -128) duyệt lệnh cấp đá miễn phí cho tàu cá."},
	{"id": "lighthouse_check", "icon": "lighthouse", "title": "5. Kiểm tra đèn Hải Đăng 30m trước đêm giông", "pos": Vector3(216.0, 2.55, -133.0), "done": false, "diary": "d09", "desc": "Tới chân Hải Đăng Trường Sa tại Mũi Đông Nam (216, -138) kiểm tra trục xoay và nguồn điện dự phòng."},
	{"id": "pagoda_incense", "icon": "pagoda", "title": "6. Dâng hương cầu bình an tại Chùa Trường Sa", "pos": Vector3(114.0, 2.55, -184.0), "done": false, "diary": "d10", "desc": "Ghé Chùa Trường Sa Lớn (118, -192) dâng hương cùng Thầy Thích Minh Tâm cầu bình an cho đảo."},
	{"id": "seafood_feast", "icon": "cook", "title": "7. Mua hải sản Âu Tàu + hái rau nấu liên hoan", "pos": Vector3(-187.0, 2.50, -228.5), "done": false, "diary": "d11", "desc": "Thu hoạch rau xanh tại Khu Vườn Tăng Gia Thị Trấn Tây (-187, -234) hoặc nấu cá tươi trong Bếp Nhà Riêng tổ chức liên hoan quân dân."},
	{"id": "boat_rescue_choice", "icon": "sos", "title": "8. Tàu cá hỏng máy ngoài khơi (-480, 140)", "pos": Vector3(-480.0, 0.0, 140.0), "done": false, "diary": "d12", "desc": "Tàu cá QNg-918 báo hỏng máy! Chọn đích thân lái CSB 8002 / CQ-01 ra cứu HOẶC ra lệnh cử Tàu CSB 8002 & Trực Thăng SAR đi cứu!"},
	{"id": "airlift_mainland_cargo", "icon": "plane", "title": "9. Đón chuyến bay C-295M tiếp tế đất liền", "pos": Vector3(76.0, 2.65, -242.0), "done": false, "diary": "d31", "desc": "Đón chuyến bay C-295M chở nhu yếu phẩm, thuốc men & báo xuân từ đất liền hạ cánh giao hàng tại Stand 1 (Nhà Ga Hàng Không)."},
	{"id": "air_medevac_emergency", "icon": "sos", "title": "10. Cấp cứu đường không MEDEVAC C-295M", "pos": Vector3(-134.8, 2.62, -168.0), "done": false, "diary": "d32", "desc": "Cấp cứu đường không MEDEVAC: Chuyển ngư dân gặp nạn từ Bệnh Viện Quân Dân Y (-135, -168) ra Nhà Ga Hàng Không lên C-295M về đất liền."},
]

# --- Civil-Military Aviation Events State (C-295M Airlift & MEDEVAC) ---
var airlift_delivery_count: int = 0
var medevac_stage: int = MedevacStage.IDLE
var medevac_completed_count: int = 0
var medevac_case_index: int = 0
var medevac_patient_label: String = ""
var medevac_confirmed_source: String = ""
var _last_medevac_auto_day: int = -1
var _last_medevac_drill_day: int = -1

var unlocked_diary_ids: Array[String] = ["d01"]
var fish_caught_count: int = 0
var caught_fish_bag: Array = [] # Array of {"species": String, "weight": float, "spot_id": String, "day": int}
var _clue_idx: int = 0

var _fishing_town: Node = null
var _rainbow_timer: float = 0.0
var _last_flag_bugle_day: int = -1
var _last_gift_pickup_day: int = -1
var _active_sar_patient: Dictionary = {}


func _ready() -> void:
	if GameState != null and not GameState.wonder_discovered.is_connected(_on_wonder_unlocked):
		GameState.wonder_discovered.connect(_on_wonder_unlocked)
	_connect_oil_gas_signals()


func _exit_tree() -> void:
	if GameState != null and GameState.wonder_discovered.is_connected(_on_wonder_unlocked):
		GameState.wonder_discovered.disconnect(_on_wonder_unlocked)
	_disconnect_oil_gas_signals()
	_active_sar_patient.clear()
	_fishing_town = null


func _connect_oil_gas_signals() -> void:
	if OilGasManager == null:
		return
	if OilGasManager.has_signal("fso_export_completed") and not OilGasManager.is_connected("fso_export_completed", _on_fso_export_completed):
		OilGasManager.connect("fso_export_completed", _on_fso_export_completed)
	if OilGasManager.has_signal("blowout_alert_changed") and not OilGasManager.is_connected("blowout_alert_changed", _on_blowout_alert_changed):
		OilGasManager.connect("blowout_alert_changed", _on_blowout_alert_changed)


func _disconnect_oil_gas_signals() -> void:
	if OilGasManager == null:
		return
	if OilGasManager.has_signal("fso_export_completed") and OilGasManager.is_connected("fso_export_completed", _on_fso_export_completed):
		OilGasManager.disconnect("fso_export_completed", _on_fso_export_completed)
	if OilGasManager.has_signal("blowout_alert_changed") and OilGasManager.is_connected("blowout_alert_changed", _on_blowout_alert_changed):
		OilGasManager.disconnect("blowout_alert_changed", _on_blowout_alert_changed)


func _on_fso_export_completed(bn_vnd: float, total_exports: int) -> void:
	unlock_diary("d33")
	life_event_announced.emit("[DẦU KHÍ] FSO Trường Sa-01 hoàn tất chuyến xuất bán dầu thô #%d (+%.1f tỷ VNĐ, +12 Nhiên liệu kho đảo)!" % [total_exports, bn_vnd])
	life_data_changed.emit()


func _on_blowout_alert_changed(active: bool, well_id: String) -> void:
	if active:
		_oil_blowout_was_active = true
		life_event_announced.emit("[CẢNH BÁO DẦU KHÍ] Áp suất đầu giếng %s trên Giàn Đại Hùng-TS vượt ngưỡng nguy hiểm! Mở Tablet -> Chỉ Huy để khóa BOP/ESD hoặc trực tiếp xử lý tại CCR!" % well_id)
	elif _oil_blowout_was_active:
		_oil_blowout_was_active = false
		unlock_diary("d34")
		life_event_announced.emit("[DẦU KHÍ] Đã khống chế an toàn sự cố áp suất giếng %s trên Giàn Đại Hùng-TS!" % well_id)
	life_data_changed.emit()


func register_fishing_town(node: Node) -> void:
	_fishing_town = node


func _process(delta: float) -> void:
	# Freeze daily auto-events & storm progression while the real-time AAA cinematic intro is playing
	if GameState != null and GameState.cinematic_playing:
		return
	# Tick active Maritime SAR patient recovery timer in medical_clinic Bed 1 (zero-alloc)
	if not _active_sar_patient.is_empty():
		var sar_paused := (GameState != null and (GameState.title_screen_open or GameState.time_paused))
		if not sar_paused:
			var rem_s: float = float(_active_sar_patient.get("remaining_sec", 0.0)) - minf(delta, 0.25)
			if rem_s <= 0.0:
				_active_sar_patient.clear()
				life_data_changed.emit()
			else:
				_active_sar_patient["remaining_sec"] = rem_s
	# Zero-allocation steady-state clock checks
	if GameState != null:
		# Play Morning Flag Ceremony Bugle automatically at 06:15 once per in-game day!
		if GameState.time_of_day >= 6.25 and GameState.time_of_day < 6.32 and _last_flag_bugle_day != GameState.day_count:
			_last_flag_bugle_day = GameState.day_count
			unlock_diary("d02")
			if AudioManager != null:
				AudioManager.play_flag_bugle()
			life_event_announced.emit("[CHỈ HUY] 06:15 — Tiếng kèn Chào Cờ sáng vang lên trên Quảng trường Cột Mốc Chủ Quyền!")

		# Organic daily Civil-Military MEDEVAC alert window around 10:15 (respects pacing mode & global gate)
		if (
			storm_stage == 0
			and medevac_stage == MedevacStage.IDLE
			and GameState.time_of_day >= 10.25
			and GameState.time_of_day < 10.40
			and _last_medevac_auto_day != GameState.day_count
			and GameState.event_pacing_mode != "relaxed"
		):
			if is_air_medevac_completed():
				_last_medevac_auto_day = GameState.day_count
			elif GameState.can_trigger_major_event():
				_last_medevac_auto_day = GameState.day_count
				start_or_trigger_medevac_event(true)
				GameState.mark_major_event_triggered()

	if storm_stage == 0:
		# Organic Offshore Oil Rig MEDEVAC Clock (420s initial, 600s * pacing scale; NEVER forces rig blowouts!)
		if (
			GameState != null
			and not GameState.title_screen_open
			and not GameState.cinematic_playing
			and not GameState.time_paused
			and not oil_medevac_active
			and OilGasManager != null
			and not bool(OilGasManager.get("esd_active"))
			and not bool(OilGasManager.get("rig_evacuated"))
			and not bool(OilGasManager.get("blowout_alert_active"))
		):
			_oil_emergency_cooldown -= delta
			if _oil_emergency_cooldown <= 0.0:
				if GameState.can_trigger_major_event():
					_oil_emergency_cooldown = OIL_MEDEVAC_REPEAT_INTERVAL_SEC * GameState.get_pacing_interval_scale()
					trigger_oil_medevac()
					GameState.mark_major_event_triggered()
					_oil_emergency_cycle += 1
				else:
					_oil_emergency_cooldown = 30.0
		return

	storm_timer -= delta
	if storm_stage == 1:
		# Stage 1 Warning -> transitions to Stage 2 once all 4 preps finish or timer expires
		if storm_prep_boats and storm_prep_roofs and storm_prep_rescue and storm_prep_rig_evac:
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
	storm_prep_rig_evac = (OilGasManager != null and is_instance_valid(OilGasManager) and bool(OilGasManager.get("rig_evacuated")))
	unlock_diary("d18")
	_enter_storm_stage(1)
	return "[THỜI TIẾT] TRẠM KHÍ TƯỢNG BÁO BÃO KHẨN: Bão nhiệt đới hướng vào Trường Sa! Hãy mở Tablet -> Dân Vận / Chỉ Huy để triển khai 4 lệnh ứng phó (gồm Sơ tán Giàn Đại Hùng-TS)!"


func _enter_storm_stage(st: int) -> void:
	storm_stage = st
	match st:
		1:
			storm_prep_rig_evac = (OilGasManager != null and is_instance_valid(OilGasManager) and bool(OilGasManager.get("rig_evacuated")))
			storm_timer = 35.0
			GameState.set_weather("rain", false)
			if AudioManager != null:
				AudioManager.play_ship_horn()
			life_event_announced.emit("[THỜI TIẾT] GIAI ĐOẠN 1/4 — CẢNH BÁO BÃO: Gọi 4 tàu cá vào Âu Tàu, HQĐB 147 chằng mái nhà, cử CSB 8002 cứu hộ & Sơ tán Giàn Đại Hùng-TS!")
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
			if storm_prep_rig_evac:
				p_add += 4.0
				m_add += 4.0
			GameState.add_prestige(p_add)
			GameState.add_morale(m_add)
			unlock_diary("d20")
			var rig_tag := " (bao gồm thưởng an toàn Giàn Đại Hùng-TS)" if storm_prep_rig_evac else ""
			life_event_announced.emit("[THỜI TIẾT] GIAI ĐOẠN 4/4 — BÃO TAN CẦU VỒNG RỰC RỠ! Toàn đảo an toàn tuyệt đối%s (+%.0f Uy tín, +%.0f Tình Quân Dân)!" % [rig_tag, p_add, m_add])
	storm_stage_changed.emit(storm_stage, STORM_STAGE_NAMES[clampi(storm_stage, 0, STORM_STAGE_NAMES.size() - 1)])
	life_data_changed.emit()


func issue_storm_prep_action(prep_id: String) -> String:
	if storm_stage == 0 and prep_id != "evacuate_oil_rig":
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
			msg = "[CHỈ HUY] Đã điều Lữ đoàn HQĐB 147 tỏa sang Thị trấn giúp 11 hộ dân chằng chống mái nhà!"
		"rescue_standby":
			storm_prep_rescue = true
			IslandCommandManager.issue_fleet_order("csb8002", "rescue")
			IslandCommandManager.issue_fleet_order("csb8002", "csb_heli_patrol")
			msg = "[CỨU HỘ] Đã cử Tàu Cảnh Sát Biển CSB 8002 & Trực Thăng SAR xuất kích ứng trực cứu hộ vùng biển Trường Sa!"
		"evacuate_oil_rig":
			var was_done := storm_prep_rig_evac
			storm_prep_rig_evac = true
			if OilGasManager != null:
				OilGasManager.set("rig_evacuated", true)
				if OilGasManager.has_method("trigger_esd_shut_in"):
					OilGasManager.call("trigger_esd_shut_in", true)
				if OilGasManager.has_method("request_crew_heli_sortie"):
					OilGasManager.call("request_crew_heli_sortie", "storm_evac")
			if IslandCommandManager != null and IslandCommandManager.has_method("issue_fleet_order"):
				IslandCommandManager.call("issue_fleet_order", "csb8002", "rescue")
			unlock_diary("d35")
			if storm_stage == 0 and not was_done:
				var cur_day := GameState.day_count if GameState != null else 1
				if _standalone_rig_evac_rewarded_day != cur_day:
					_standalone_rig_evac_rewarded_day = cur_day
					if GameState != null:
						GameState.add_prestige(4.0)
						GameState.add_morale(4.0)
				msg = "[DẦU KHÍ · BÃO] Đã kích hoạt khóa khẩn cấp ESD, sơ tán kíp kỹ sư Giàn Đại Hùng-TS bằng trực thăng VN-8618 & điều CSB 8002 ứng trực biển động (+4 Uy tín · +4 QĐ)!"
			else:
				msg = "[DẦU KHÍ · BÃO] Đã khóa khẩn cấp ESD Giàn Đại Hùng-TS, điều trực thăng VN-8618 sơ tán toàn bộ kỹ sư & cử CSB 8002 ứng trực bảo vệ giàn!"
	if storm_prep_boats and storm_prep_roofs and storm_prep_rescue:
		unlock_diary("d19")
		if storm_stage == 1 and storm_prep_rig_evac:
			_enter_storm_stage(2)
	life_data_changed.emit()
	if not msg.is_empty():
		life_event_announced.emit(msg)
	return msg


func get_storm_prep_summary() -> Dictionary:
	return {
		"storm_stage": storm_stage,
		"storm_prep_boats": storm_prep_boats,
		"storm_prep_roofs": storm_prep_roofs,
		"storm_prep_rescue": storm_prep_rescue,
		"storm_prep_rig_evac": storm_prep_rig_evac,
		"completed_count": int(storm_prep_boats) + int(storm_prep_roofs) + int(storm_prep_rescue) + int(storm_prep_rig_evac),
		"total_count": 4,
	}


# ==============================================================================
# 1B. V8.4.0 OFFSHORE OIL RIG MEDEVAC EMERGENCY
# ==============================================================================
func trigger_oil_medevac(custom_title: String = "") -> Dictionary:
	if oil_medevac_active:
		return {
			"ok": true,
			"already_active": true,
			"case_title": oil_medevac_case_title,
			"toast": "[CẤP CỨU GIÀN KHOAN] Đang chờ triển khai cấp cứu: %s!" % oil_medevac_case_title,
		}
	if not custom_title.strip_edges().is_empty():
		oil_medevac_case_title = custom_title.strip_edges()
	else:
		var c: Dictionary = OIL_MEDEVAC_CASES[_oil_medevac_case_idx % OIL_MEDEVAC_CASES.size()]
		oil_medevac_case_title = "%s - %s" % [str(c["patient"]), str(c["condition"])]
	oil_medevac_active = true
	oil_medevac_dispatched = false
	var msg := "[CẤP CỨU GIÀN KHOAN] %s! Mở Tablet -> Chỉ Huy để điều trực thăng VN-8618 hoặc đích thân lái EC-225 ra Giàn Đại Hùng-TS!" % oil_medevac_case_title
	medevac_stage_changed.emit(MedevacStage.WAITING_TRANSFER, "oil_rig_medevac")
	life_event_announced.emit(msg)
	life_data_changed.emit()
	return {
		"ok": true,
		"already_active": false,
		"case_title": oil_medevac_case_title,
		"toast": msg,
	}


func mark_oil_medevac_dispatched() -> void:
	oil_medevac_dispatched = true
	life_data_changed.emit()


func resolve_oil_medevac(by_heli: bool = true) -> Dictionary:
	if not oil_medevac_active:
		return {
			"ok": false,
			"already_resolved": true,
			"case_title": oil_medevac_case_title,
			"toast": "",
		}
	var resolved_title := oil_medevac_case_title
	oil_medevac_active = false
	oil_medevac_dispatched = false
	oil_medevac_completed_count += 1
	_oil_medevac_case_idx += 1
	var p_delta := 6.0 if by_heli else 8.0
	var m_delta := 8.0 if by_heli else 10.0
	if GameState != null:
		GameState.add_prestige(p_delta)
		GameState.add_morale(m_delta)
	var msg := ""
	if by_heli:
		msg = "[CẤP CỨU GIÀN KHOAN] Trực thăng hải quân VN-8618 đã hoàn tất cấp cứu (%s) về Bệnh Xá Trường Sa an toàn (+%.0f Uy tín · +%.0f Quân Dân)!" % [resolved_title, p_delta, m_delta]
	else:
		msg = "[CẤP CỨU GIÀN KHOAN] Thủ Trưởng đích thân lái trực thăng EC-225 đón cấp cứu an toàn (%s) (+%.0f Uy tín · +%.0f Quân Dân)!" % [resolved_title, p_delta, m_delta]
	medevac_stage_changed.emit(MedevacStage.AIRBORNE_COMPLETE, "oil_rig_medevac_resolved")
	life_event_announced.emit(msg)
	life_data_changed.emit()
	return {
		"ok": true,
		"already_resolved": false,
		"by_heli": by_heli,
		"dispatched_sortie": false,
		"case_title": resolved_title,
		"prestige_delta": p_delta,
		"morale_delta": m_delta,
		"toast": msg,
	}


func reset_for_new_game() -> void:
	import_save_dict({})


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


func get_total_civic_count() -> int:
	return civic_situations.size()


func get_total_diary_count() -> int:
	return DIARY_CATALOG.size()


func _find_civic_situation(sit_id: String) -> Dictionary:
	for s in civic_situations:
		if str(s["id"]) == sit_id:
			return s
	return {}


# ==============================================================================
# 3B. CIVIL-MILITARY AVIATION EVENTS (C-295M AIRLIFT CARGO & AIR MEDEVAC)
# ==============================================================================
func is_airlift_cargo_completed() -> bool:
	var s := _find_civic_situation("airlift_mainland_cargo")
	return not s.is_empty() and bool(s.get("done", false))


func get_airlift_delivery_count() -> int:
	return airlift_delivery_count


func notify_c295_cargo_delivered(is_medevac: bool = false) -> bool:
	airlift_delivery_count += 1
	var s := _find_civic_situation("airlift_mainland_cargo")
	if s.is_empty() or bool(s.get("done", false)):
		airlift_cargo_delivered.emit(airlift_delivery_count, is_medevac)
		life_data_changed.emit()
		return false

	s["done"] = true
	if GameState != null:
		GameState.add_inventory("mainland_gifts", 2)
		GameState.add_inventory("fresh_veg", 2)
		GameState.add_inventory("med_kits", 2)
		GameState.add_prestige(5.0)
		GameState.add_morale(6.0)
		if GameState.gps_active and GameState.gps_label == str(s["title"]):
			GameState.clear_gps_pin()
	unlock_diary("d31")
	var msg := "[CẦU HÀNG KHÔNG] Đón chuyến bay C-295M 8901 hạ cánh Đường băng 09/27 giao nhu yếu phẩm, thuốc men & báo xuân từ đất liền tại Stand 1! (+2 Quà/Báo xuân, +2 Rau xanh, +2 Túi y tế, +5 Uy tín, +6 Quân Dân)"
	airlift_cargo_delivered.emit(airlift_delivery_count, is_medevac)
	life_event_announced.emit(msg)
	life_data_changed.emit()
	return true


func complete_airlift_cargo() -> bool:
	return notify_c295_cargo_delivered(false)


func has_active_medevac() -> bool:
	return medevac_stage == MedevacStage.WAITING_TRANSFER


func get_medevac_stage() -> int:
	return medevac_stage


func get_medevac_stage_name() -> String:
	return MEDEVAC_STAGE_NAMES[clampi(medevac_stage, 0, MEDEVAC_STAGE_NAMES.size() - 1)]


func get_medevac_stage_label_vi() -> String:
	return MEDEVAC_STAGE_LABELS_VI[clampi(medevac_stage, 0, MEDEVAC_STAGE_LABELS_VI.size() - 1)]


func is_air_medevac_completed() -> bool:
	var s := _find_civic_situation("air_medevac_emergency")
	return not s.is_empty() and bool(s.get("done", false))


func get_medevac_patient_label() -> String:
	if not medevac_patient_label.is_empty():
		return medevac_patient_label
	var c: Dictionary = MEDEVAC_CASES[medevac_case_index % MEDEVAC_CASES.size()]
	return "%s (%s)" % [str(c["patient"]), str(c["condition"])]


func start_or_trigger_medevac_event(is_organic: bool = false) -> Dictionary:
	if medevac_stage == MedevacStage.WAITING_TRANSFER:
		var active_msg := "[MEDEVAC KHẨN] Đang chờ xác nhận chuyển tuyến %s từ Bệnh Viện Quân Dân Y ra Nhà Ga Hàng Không lên C-295M 8901!" % get_medevac_patient_label()
		return {
			"ok": true,
			"already_active": true,
			"stage": medevac_stage,
			"stage_name": get_medevac_stage_name(),
			"patient": get_medevac_patient_label(),
			"toast": active_msg,
		}

	var c: Dictionary = MEDEVAC_CASES[medevac_case_index % MEDEVAC_CASES.size()]
	medevac_patient_label = "%s (%s)" % [str(c["patient"]), str(c["condition"])]
	medevac_stage = MedevacStage.WAITING_TRANSFER
	medevac_confirmed_source = ""
	if is_organic and GameState != null:
		_last_medevac_auto_day = GameState.day_count

	var msg := "[MEDEVAC KHẨN] Bệnh Viện Quân Dân Y tiếp nhận %s! Thủ Trưởng hãy vào Bệnh Viện Quân Dân Y hoặc Nhà Ga Hàng Không xác nhận chuyển cấp cứu đường không lên C-295M 8901!" % medevac_patient_label
	medevac_stage_changed.emit(medevac_stage, get_medevac_stage_name())
	life_event_announced.emit(msg)
	life_data_changed.emit()
	return {
		"ok": true,
		"already_active": false,
		"stage": medevac_stage,
		"stage_name": get_medevac_stage_name(),
		"patient": medevac_patient_label,
		"toast": msg,
	}


func confirm_medevac_transfer(source_room: String = "medical_clinic") -> Dictionary:
	var clean_source := source_room.strip_edges().to_lower()
	if clean_source.is_empty():
		clean_source = "medical_clinic"
	var room_vi_map: Dictionary = {
		"air_terminal": "Nhà Ga Hàng Không Trường Sa",
		"medical_clinic": "Bệnh Viện Quân Dân Y",
		"tablet": "Tablet Thủ Trưởng",
	}
	var room_vi: String = str(room_vi_map.get(clean_source, "Bệnh Viện Quân Dân Y"))

	if medevac_patient_label.is_empty():
		var c: Dictionary = MEDEVAC_CASES[medevac_case_index % MEDEVAC_CASES.size()]
		medevac_patient_label = "%s (%s)" % [str(c["patient"]), str(c["condition"])]
	var patient_str := medevac_patient_label

	var s := _find_civic_situation("air_medevac_emergency")
	var first_completion := (not s.is_empty() and not bool(s.get("done", false)))
	var was_waiting := (medevac_stage == MedevacStage.WAITING_TRANSFER)

	medevac_stage = MedevacStage.AIRBORNE_COMPLETE
	medevac_confirmed_source = clean_source
	medevac_completed_count += 1
	medevac_case_index += 1

	var p_delta := 0.0
	var m_delta := 0.0
	var msg := ""
	var is_drill := false

	if first_completion:
		s["done"] = true
		p_delta = 8.0
		m_delta = 10.0
		if GameState != null:
			GameState.add_prestige(p_delta)
			GameState.add_morale(m_delta)
			if GameState.gps_active and GameState.gps_label == str(s["title"]):
				GameState.clear_gps_pin()
		unlock_diary("d32")
		msg = "[MEDEVAC] Đã xác nhận tại %s: Chuyển khẩn %s ra Nhà Ga Hàng Không lên C-295M 8901 cất cánh về đất liền! (+8 Uy tín · +10 Quân Dân)" % [
			room_vi,
			patient_str,
		]
	else:
		is_drill = not was_waiting
		var cur_day := GameState.day_count if GameState != null else 1
		if _last_medevac_drill_day != cur_day:
			_last_medevac_drill_day = cur_day
			p_delta = 2.0 if was_waiting else 1.0
			m_delta = 3.0 if was_waiting else 2.0
			if GameState != null:
				GameState.add_prestige(p_delta)
				GameState.add_morale(m_delta)
		var bonus_tag := (" (+%.0f Uy tín · +%.0f Quân Dân)" % [p_delta, m_delta]) if (p_delta > 0.0 or m_delta > 0.0) else ""
		if was_waiting:
			msg = "[MEDEVAC] Đã xác nhận tại %s: Chuyển tuyến %s ra Nhà Ga Hàng Không -> C-295M 8901 cất cánh cấp cứu về đất liền!%s" % [
				room_vi,
				patient_str,
				bonus_tag,
			]
		else:
			msg = "[MEDEVAC] Đã kích hoạt hành lang cấp cứu đường không tại %s: Diễn tập chuyển tuyến %s <-> Nhà Ga Hàng Không & điều động C-295M 8901!%s" % [
				room_vi,
				patient_str,
				bonus_tag,
			]

	medevac_stage_changed.emit(medevac_stage, get_medevac_stage_name())
	medevac_dispatch_requested.emit(clean_source)
	life_event_announced.emit(msg)
	life_data_changed.emit()

	return {
		"ok": true,
		"completed": first_completion,
		"dispatched": true,
		"is_drill": is_drill,
		"stage": medevac_stage,
		"stage_name": get_medevac_stage_name(),
		"source_room": clean_source,
		"patient": patient_str,
		"prestige_delta": p_delta,
		"morale_delta": m_delta,
		"toast": msg,
	}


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
# 4B. MARITIME SAR HOSPITAL PATIENT RECORD (v11.0.0 — Bed 1 in medical_clinic)
# ==============================================================================
func set_active_sar_patient(victim_info: Dictionary, rescue_unit_label: String = "", duration_sec: float = 300.0) -> void:
	var unit_lbl := rescue_unit_label.strip_edges()
	if unit_lbl.is_empty():
		unit_lbl = str(victim_info.get("rescue_unit_label", "Lực lượng SAR Trường Sa")).strip_edges()
	if unit_lbl.is_empty():
		unit_lbl = "Lực lượng SAR Trường Sa"
	var p_name := str(victim_info.get("name", "Ngư dân gặp nạn")).strip_edges()
	if p_name.is_empty():
		p_name = "Ngư dân gặp nạn"
	var v_name := str(victim_info.get("vessel_name", "Tàu cá Trường Sa")).strip_edges()
	if v_name.is_empty():
		v_name = "Tàu cá Trường Sa"
	var prov := str(victim_info.get("province", "Khánh Hòa")).strip_edges()
	if prov.is_empty():
		prov = "Khánh Hòa"
	_active_sar_patient = {
		"active": true,
		"name": p_name,
		"vessel_name": v_name,
		"province": prov,
		"rescue_unit_id": str(victim_info.get("rescue_unit_id", "")),
		"rescue_unit_label": unit_lbl,
		"victim_count": maxi(1, int(victim_info.get("victim_count", 1))),
		"appearance_seed": maxi(1, int(victim_info.get("appearance_seed", 14001))),
		"visited": false,
		"remaining_sec": maxf(1.0, duration_sec),
	}
	life_data_changed.emit()


func get_active_sar_patient() -> Dictionary:
	if _active_sar_patient.is_empty():
		return {}
	if not bool(_active_sar_patient.get("active", false)) or float(_active_sar_patient.get("remaining_sec", 0.0)) <= 0.0:
		_active_sar_patient.clear()
		return {}
	return _active_sar_patient.duplicate(true)


func mark_sar_patient_visited() -> bool:
	if _active_sar_patient.is_empty():
		return false
	if not bool(_active_sar_patient.get("active", false)) or float(_active_sar_patient.get("remaining_sec", 0.0)) <= 0.0:
		_active_sar_patient.clear()
		return false
	if bool(_active_sar_patient.get("visited", false)):
		return false
	_active_sar_patient["visited"] = true
	life_data_changed.emit()
	return true


func clear_active_sar_patient() -> void:
	if _active_sar_patient.is_empty():
		return
	_active_sar_patient.clear()
	life_data_changed.emit()


# ==============================================================================
# 5. 42-ENTRY NHẬT KÝ THỦ TRƯỞNG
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


func unlock_diary_entry(diary_id: String) -> void:
	unlock_diary(diary_id)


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
		"storm_stage": storm_stage,
		"storm_timer": snappedf(storm_timer, 0.1),
		"rainbow_timer": snappedf(_rainbow_timer, 0.1),
		"storm_prep_boats": storm_prep_boats,
		"storm_prep_roofs": storm_prep_roofs,
		"storm_prep_rescue": storm_prep_rescue,
		"storm_prep_rig_evac": storm_prep_rig_evac,
		"storm_completed_count": storm_completed_count,
		"gift_chain_active": gift_chain_active,
		"last_gift_pickup_day": _last_gift_pickup_day,
		"gifts_done": gifts_done,
		"civic_done": civ_done,
		"unlocked_diary_ids": unlocked_diary_ids.duplicate(),
		"fish_caught_count": fish_caught_count,
		"caught_fish_bag": caught_fish_bag.duplicate(true),
		"airlift_delivery_count": airlift_delivery_count,
		"medevac_stage": medevac_stage,
		"medevac_completed_count": medevac_completed_count,
		"medevac_case_index": medevac_case_index,
		"medevac_patient_label": medevac_patient_label,
		"medevac_confirmed_source": medevac_confirmed_source,
		"last_medevac_auto_day": _last_medevac_auto_day,
		"last_medevac_drill_day": _last_medevac_drill_day,
		"oil_medevac_active": oil_medevac_active,
		"oil_medevac_case_title": oil_medevac_case_title,
		"oil_medevac_dispatched": oil_medevac_dispatched,
		"oil_medevac_completed_count": oil_medevac_completed_count,
		"standalone_rig_evac_rewarded_day": _standalone_rig_evac_rewarded_day,
		"active_sar_patient": _active_sar_patient.duplicate(true) if not _active_sar_patient.is_empty() else {},
	}


func import_save_dict(d: Dictionary) -> void:
	# Snapshot incoming arrays before any in-place clear (100% safe even if caller passed aliased references)
	var raw_dids_v: Variant = d.get("unlocked_diary_ids", ["d01"])
	var dids_copy: Array = (raw_dids_v as Array).duplicate() if raw_dids_v is Array else ["d01"]
	var raw_bag_v: Variant = d.get("caught_fish_bag", [])
	var bag_copy: Array = (raw_bag_v as Array).duplicate(true) if raw_bag_v is Array else []

	# Always cleanly clear transient storm / rainbow / persisted state before restoring save!
	storm_stage = 0
	storm_timer = 0.0
	_rainbow_timer = 0.0
	storm_prep_boats = false
	storm_prep_roofs = false
	storm_prep_rescue = false
	storm_prep_rig_evac = false
	storm_completed_count = 0
	oil_medevac_active = false
	oil_medevac_case_title = ""
	oil_medevac_completed_count = 0
	oil_medevac_dispatched = false
	_oil_medevac_case_idx = 0
	_oil_emergency_cooldown = OIL_MEDEVAC_INITIAL_DELAY_SEC
	_oil_emergency_cycle = 0
	_oil_blowout_was_active = false
	_standalone_rig_evac_rewarded_day = -1
	gift_chain_active = false
	_last_gift_pickup_day = -1
	_last_flag_bugle_day = -1
	_clue_idx = 0
	fish_caught_count = 0
	rainbow_visibility_changed.emit(false)
	storm_stage_changed.emit(0, STORM_STAGE_NAMES[0])
	if _fishing_town != null and _fishing_town.has_method("set_storm_shelter_active"):
		_fishing_town.call("set_storm_shelter_active", false)

	airlift_delivery_count = 0
	medevac_stage = MedevacStage.IDLE
	medevac_completed_count = 0
	medevac_case_index = 0
	medevac_patient_label = ""
	medevac_confirmed_source = ""
	_last_medevac_auto_day = -1
	_last_medevac_drill_day = -1
	_active_sar_patient.clear()

	caught_fish_bag.clear()
	for k in gift_parcels.keys():
		gift_parcels[k]["delivered"] = false
	for s in civic_situations:
		s["done"] = false
	unlocked_diary_ids.clear()

	if d.is_empty():
		unlocked_diary_ids.append("d01")
		medevac_stage_changed.emit(medevac_stage, get_medevac_stage_name())
		life_data_changed.emit()
		return

	storm_completed_count = int(d.get("storm_completed_count", 0))
	storm_stage = clampi(int(d.get("storm_stage", 0)), 0, 4)
	storm_timer = maxf(0.0, float(d.get("storm_timer", 0.0)))
	_rainbow_timer = maxf(0.0, float(d.get("rainbow_timer", storm_timer if storm_stage == 4 else 0.0)))
	storm_prep_boats = bool(d.get("storm_prep_boats", false))
	storm_prep_roofs = bool(d.get("storm_prep_roofs", false))
	storm_prep_rescue = bool(d.get("storm_prep_rescue", false))
	storm_prep_rig_evac = bool(d.get("storm_prep_rig_evac", false))
	if storm_stage > 0:
		if storm_timer <= 0.1:
			storm_timer = 12.0
		if storm_stage == 4 and _rainbow_timer <= 0.1:
			_rainbow_timer = storm_timer
		storm_stage_changed.emit(storm_stage, STORM_STAGE_NAMES[storm_stage])
		if storm_stage == 4:
			rainbow_visibility_changed.emit(true)
		if storm_prep_boats and _fishing_town != null and _fishing_town.has_method("set_storm_shelter_active"):
			_fishing_town.call("set_storm_shelter_active", true)
	else:
		# Only reset lingering event-storm weather if a storm event was previously active and expired;
		# do NOT clobber the player's manually saved "storm" weather from Settings!
		if storm_timer > 0.0 and GameState != null and str(GameState.weather).to_lower() == "storm":
			GameState.set_weather("calm", true)
	gift_chain_active = bool(d.get("gift_chain_active", false))
	_last_gift_pickup_day = int(d.get("last_gift_pickup_day", -1))
	fish_caught_count = int(d.get("fish_caught_count", 0))
	airlift_delivery_count = maxi(0, int(d.get("airlift_delivery_count", 0)))
	medevac_stage = clampi(int(d.get("medevac_stage", MedevacStage.IDLE)), MedevacStage.IDLE, MedevacStage.AIRBORNE_COMPLETE)
	medevac_completed_count = maxi(0, int(d.get("medevac_completed_count", 0)))
	medevac_case_index = maxi(0, int(d.get("medevac_case_index", 0)))
	medevac_patient_label = str(d.get("medevac_patient_label", ""))
	medevac_confirmed_source = str(d.get("medevac_confirmed_source", ""))
	_last_medevac_auto_day = int(d.get("last_medevac_auto_day", -1))
	_last_medevac_drill_day = int(d.get("last_medevac_drill_day", -1))
	oil_medevac_active = bool(d.get("oil_medevac_active", false))
	oil_medevac_case_title = str(d.get("oil_medevac_case_title", ""))
	# VN-8618 always boots parked after reload; reset dispatched flag so urgent MEDEVAC can be re-dispatched cleanly without softlocking offshore emergencies!
	oil_medevac_dispatched = false
	if oil_medevac_active and oil_medevac_case_title.strip_edges().is_empty():
		var om_c: Dictionary = OIL_MEDEVAC_CASES[_oil_medevac_case_idx % OIL_MEDEVAC_CASES.size()]
		oil_medevac_case_title = "%s - %s" % [str(om_c["patient"]), str(om_c["condition"])]
	oil_medevac_completed_count = maxi(0, int(d.get("oil_medevac_completed_count", 0)))
	_standalone_rig_evac_rewarded_day = int(d.get("standalone_rig_evac_rewarded_day", -1))
	var raw_sar_p: Variant = d.get("active_sar_patient", {})
	if raw_sar_p is Dictionary and not (raw_sar_p as Dictionary).is_empty():
		var spd := raw_sar_p as Dictionary
		var rem_restored := float(spd.get("remaining_sec", 0.0))
		if bool(spd.get("active", false)) and rem_restored > 0.5:
			_active_sar_patient = {
				"active": true,
				"name": str(spd.get("name", "Ngư dân gặp nạn")),
				"vessel_name": str(spd.get("vessel_name", "Tàu cá Trường Sa")),
				"province": str(spd.get("province", "Khánh Hòa")),
				"rescue_unit_id": str(spd.get("rescue_unit_id", "")),
				"rescue_unit_label": str(spd.get("rescue_unit_label", "Lực lượng SAR Trường Sa")),
				"victim_count": maxi(1, int(spd.get("victim_count", 1))),
				"appearance_seed": maxi(1, int(spd.get("appearance_seed", 14001))),
				"visited": bool(spd.get("visited", false)),
				"remaining_sec": rem_restored,
			}
	for item in bag_copy:
		if item is Dictionary:
			var fd := item as Dictionary
			caught_fish_bag.append({
				"species": str(fd.get("species", "Cá Hồng Trường Sa")),
				"weight": maxf(snappedf(float(fd.get("weight", 1.2)), 0.01), 0.1),
				"spot_id": str(fd.get("spot_id", "")),
				"day": int(fd.get("day", 1)),
			})
	var gdone_v: Variant = d.get("gifts_done", [])
	if gdone_v is Array:
		var gdone := gdone_v as Array
		for k in gift_parcels.keys():
			gift_parcels[k]["delivered"] = gdone.has(k)
	var cdone_v: Variant = d.get("civic_done", [])
	if cdone_v is Array:
		var cdone := cdone_v as Array
		for s in civic_situations:
			s["done"] = cdone.has(str(s["id"]))
	for di in dids_copy:
		var did_s := str(di)
		if not did_s.is_empty() and not unlocked_diary_ids.has(did_s):
			unlocked_diary_ids.append(did_s)
	if unlocked_diary_ids.is_empty():
		unlocked_diary_ids.append("d01")
	medevac_stage_changed.emit(medevac_stage, get_medevac_stage_name())
	life_data_changed.emit()
