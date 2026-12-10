extends RefCounted
class_name NPCSocialData

## V13.0.0 NPC Social Personality, 3-Voice Cluster Scripts, Indoor Seated Chats,
## Encourage Replies & Rumor Reporting Database (100% Vietnamese, zero emoji, strict typing)

const RAPPORT_TIER_LABELS: PackedStringArray = [
	"Mới quen",
	"Gắn bó",
	"Tin cậy",
	"Thân tình",
]

const MILITARY_GROUPS: PackedStringArray = [
	"hq",
	"military",
	"hq179",
	"coast_guard",
	"sub_crew",
	"aviation",
	"marine",
	"radar",
	"uav",
	"uav_battalion",
	"medical",
	"guard",
	"hq_guard",
	"airfield_guard",
]

const CIVILIAN_GROUPS: PackedStringArray = [
	"civilian",
	"family",
	"market_vendor",
	"cultural",
	"fisherman",
	"oil_gas",
	"visitor",
	"commander_family",
]

## 52 topic-tagged 3-voice cluster conversations covering every island unit, civilian role,
## time period (dawn/morning/noon/afternoon/sunset/evening/night) and weekend leisure.
## Strict rules: NEVER use "Báo cáo Thủ Trưởng!" between peers; strict period & group guards.
const CLUSTER_TOPICS: Array[Dictionary] = [
	# --- HQ / MILITARY COMMAND (4) ---
	{
		"id": "hq_dawn_brief",
		"groups": ["hq", "military"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng nay gió Đông Bắc dịu nhẹ, anh em chuẩn bị sổ trực giao ban sớm cho gọn nhé.",
			"Tôi vừa đối chiếu lại tọa độ các tàu ngoài Quân Cảng với trực ban radar rồi, rõ nét từng vị trí.",
			"Tốt quá, lát xong giao ban mình sang kiểm tra kho hậu cần một vòng luôn.",
		],
	},
	{
		"id": "hq_noon_log",
		"groups": ["hq", "military"],
		"periods": ["noon"],
		"lines": [
			"Giữa trưa nắng gắt mà đài vô tuyến với Nhà Giàn DK1/15 vẫn trong veo nhỉ.",
			"Ừ, anh em thông tin vừa bảo dưỡng ăng-ten đầu tuần nên tín hiệu ổn định hẳn.",
			"Tranh thủ ăn cơm trưa rồi nghỉ lưng chút để chiều còn họp hiệp đồng với các đơn vị.",
		],
	},
	{
		"id": "hq_afternoon_review",
		"groups": ["hq", "military"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Chiều nay nắng dịu xuống nhìn toàn đảo Trường Sa Lớn gọn gàng, ngăn nắp hẳn ra.",
			"Các ban đều hoàn thành chỉ tiêu tuần tra với kiểm kê kho sớm hơn dự kiến đấy.",
			"Hoàng hôn đẹp thế này, lát hết ca trực anh em mình ra sân xem bóng chuyền cổ vũ luôn.",
		],
	},
	{
		"id": "hq_evening_watch",
		"groups": ["hq", "military"],
		"periods": ["evening", "night"],
		"lines": [
			"Đêm xuống gió biển mát rượi, đèn Sở Chỉ Huy sáng trưng mà vẫn yên tĩnh lạ thường.",
			"Ca trực đêm nay có hai đồng chí bám màn hình tác chiến liên tục, cứ yên tâm bàn giao nhé.",
			"Để tôi pha ấm trà nóng mang lên phòng trực cho anh em tỉnh táo suốt đêm.",
		],
	},

	# --- FLEET: HQ-179 / COAST GUARD / SUB CREW (5) ---
	{
		"id": "fleet_morning_pier",
		"groups": ["hq179", "coast_guard", "sub_crew"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng nay nước Quân Cảng trong xanh thấy rõ đáy, kiểm tra thân vỏ tàu thuận lợi thật.",
			"Bên kíp máy của tôi vừa chạy thử vòng tua nhẹ, tiếng động cơ êm ru không một nhịp lệch.",
			"Chuẩn bị dây neo với hải đồ sẵn sàng hết đi, có lệnh tuần tra là xuất bến ngay trong 10 phút.",
		],
	},
	{
		"id": "fleet_noon_deck",
		"groups": ["hq179", "coast_guard", "sub_crew"],
		"periods": ["noon"],
		"lines": [
			"Trưa nắng mặt boong thép hắt hơi nóng ghê, anh em nhớ uống đủ nước điện giải nhé.",
			"Trong khoang điều hòa mát nhưng ra kiểm tra pháo với vòi rồng một lúc là ướt đẫm lưng áo.",
			"Xong lượt kiểm tra này vào nhà ăn làm bát canh chua cá biển là tỉnh người ngay.",
		],
	},
	{
		"id": "fleet_afternoon_patrol",
		"groups": ["hq179", "coast_guard", "sub_crew"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Chiều nay sóng ngoài cửa biển tầm 1 đến 2 mét, tầm nhìn xa hơn 10 km, quá đẹp để cơ động.",
			"Mỗi lần tàu rẽ sóng ngang qua Đảo Đá Lớn thấy bà con ngư dân vẫy cờ mà ấm lòng lắm.",
			"Tàu ta giữ vững tuyến tuần tra thế này, bà con yên tâm bám biển dài ngày rồi.",
		],
	},
	{
		"id": "fleet_night_harbor",
		"groups": ["hq179", "coast_guard", "sub_crew"],
		"periods": ["evening", "night"],
		"lines": [
			"Đèn hàng hải trên cầu cảng phản chiếu xuống mặt nước đêm nhìn yên bình quá đồng chí ạ.",
			"Kíp trực đêm trên tàu vẫn canh radar mặt biển và thủy âm 24/24 không rời mắt phút nào.",
			"Trực xong ca này về bờ làm cốc nước chè xanh rồi ngủ một giấc sâu cho khỏe.",
		],
	},
	{
		"id": "fleet_weekend_shore",
		"groups": ["hq179", "coast_guard", "sub_crew"],
		"periods": ["morning", "afternoon", "sunset"],
		"weekend_only": true,
		"lines": [
			"Cuối tuần được ca nghỉ lên bờ đi dạo một vòng thị trấn thấy thư thái hẳn ra.",
			"Mấy anh em tàu mình hẹn chiều ra sân giao lưu bóng chuyền với Lữ 147 đấy.",
			"Nhớ ghé quán nước làm ly chanh muối đá, cả tuần lênh đênh ngoài khơi giờ mới ngồi tán gẫu thoải mái.",
		],
	},

	# --- AVIATION (4) ---
	{
		"id": "aviation_morning_preflight",
		"groups": ["aviation"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng nay gió ngang đường băng 09/27 nhẹ dưới 20 km/h, điều kiện cất cánh lý tưởng quá.",
			"Tổ kỹ thuật vừa kiểm tra xong dầu thủy lực và cánh quạt, thông số nào cũng xanh 100%.",
			"Chốc nữa nhận khí tượng từ Tháp ATC xong là tổ bay sẵn sàng trực chiến ngay.",
		],
	},
	{
		"id": "aviation_noon_apron",
		"groups": ["aviation"],
		"periods": ["noon"],
		"lines": [
			"Bê tông sân đỗ buổi trưa nắng hắt lên rát mặt thật, kiểm tra lốp xong vào bóng râm nghỉ chút đi.",
			"Tổ nạp nhiên liệu và xe cứu hỏa sân bay trực ngay đầu sân đỗ, kỷ luật rất chặt chẽ.",
			"Uống chai nước mát rồi rà lại đường bay tuần tra ADIZ chiều nay cho thật khớp nhé.",
		],
	},
	{
		"id": "aviation_sunset_debrief",
		"groups": ["aviation"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Chiều nay mây chân trời tản cao, bay qua vùng biển Trường Sa nhìn xuống đẹp như tranh vẽ.",
			"Chuyến bay C-295M tuần này mang đủ thư tay với báo mới từ đất liền ra cho cả đảo đấy.",
			"Hạ cánh an toàn rồi tổng kết rút kinh nghiệm nhanh, tối anh em sang Nhà Văn Hóa nghe đàn.",
		],
	},
	{
		"id": "aviation_night_lights",
		"groups": ["aviation"],
		"periods": ["evening", "night"],
		"lines": [
			"Dải đèn đường băng 09/27 và đèn góc hạ cánh PAPI ban đêm lên sáng rõ từng mét một.",
			"Kíp trực QRA đêm nay vẫn giữ chế độ sẵn sàng xuất kích cao nhất, không để bất ngờ trên không.",
			"Ngồi trực nghe tiếng sóng vỗ ngoài kè Bắc mà thấy vùng trời đảo mình bình yên thật.",
		],
	},

	# --- MARINE BRIGADE 147 & GUARDS (4) ---
	{
		"id": "marine_morning_drill",
		"groups": ["marine", "guard"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng nay chạy đủ một vòng đường chạy bộ ven biển 1.05 km thấy người khỏe khoắn hẳn lên.",
			"Gió biển sớm mát rượi, chạy đều bước theo đội hình mà không thấy hụt hơi tí nào.",
			"Về doanh trại ăn sáng xong là ra thao trường kiểm tra khí tài với anh em trung đội nhé.",
		],
	},
	{
		"id": "marine_noon_shade",
		"groups": ["marine", "guard"],
		"periods": ["noon"],
		"lines": [
			"Trưa nay nắng đứng bóng trên sân thao trường, anh em lau súng xong nhớ vào mái hiên nghỉ nhé.",
			"Vừa đổi gác ở cổng về, đứng nắng hai tiếng mà mồ hôi ướt sạch vai áo nhưng vẫn giữ đúng tác phong.",
			"Làm ca nước vối mát rồi chợp mắt trưa một chút cho chiều còn tập cơ động.",
		],
	},
	{
		"id": "marine_afternoon_sport",
		"groups": ["marine", "guard"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Chiều nay nắng xiên đẹp rồi, đội mình chia quân ra sân bóng chuyền khu Tây dợt vài séc nhé.",
			"Đừng coi thường đội dân quân với anh em tàu CSB nhé, hôm qua họ chắn bóng rát lắm đấy.",
			"Thế mới vui! Ra sân hò hét một trận cho mồ hôi ra hết rồi tắm biển mát rượi.",
		],
	},
	{
		"id": "marine_night_sentry",
		"groups": ["marine", "guard"],
		"periods": ["evening", "night"],
		"lines": [
			"Ca gác đêm quanh Cột Mốc Chủ Quyền với trận địa yên ắng, đèn trụ chiếu sáng rõ cả lối đi.",
			"Anh em đổi gác đúng giờ từng phút, kiểm tra khóa cổng với sổ trực đầy đủ cả rồi.",
			"Đêm Trường Sa nhiều sao thế này, đứng gác thấy tự hào lắm đồng chí ạ.",
		],
	},

	# --- RADAR & UAV BATTALION (3) ---
	{
		"id": "radar_day_sweep",
		"groups": ["radar", "uav"],
		"periods": ["dawn", "morning", "afternoon"],
		"lines": [
			"Màn hình radar hôm nay sạch nhiễu, bắt mục tiêu tầm xa ngoài khơi rõ mồn một.",
			"Bên tổ UAV cũng vừa hiệu chuẩn lại đường truyền quang điện tử, hình ảnh gửi về sắc nét lắm.",
			"Mình đồng bộ dữ liệu sang Sở Chỉ Huy liên tục thế này là không lọt mục tiêu nào đâu.",
		],
	},
	{
		"id": "radar_noon_cooling",
		"groups": ["radar", "uav"],
		"periods": ["noon"],
		"lines": [
			"Trưa nắng ngoài trời nóng nhưng máy lạnh phòng khí tài vẫn giữ nhiệt độ ổn định cho đài radar.",
			"Cứ mỗi hai tiếng tôi lại ghi nhiệt độ bộ phát với kiểm tra nguồn dự phòng cho chắc ăn.",
			"Cẩn thận vậy là chuẩn nhất, khí tài giữa biển mặn phải chăm từng chi tiết nhỏ.",
		],
	},
	{
		"id": "radar_night_shift",
		"groups": ["radar", "uav"],
		"periods": ["sunset", "evening", "night"],
		"lines": [
			"Đêm xuống cánh radar quay đều nhịp trên nền trời sao nhìn uy nghiêm thật đấy.",
			"Ca trực khuya có bình cà phê phin nhỏ giọt, anh em thay nhau mắt không rời màn hình.",
			"Biển trời đêm nay tĩnh lặng, chỉ có vài tàu cá ngư dân ta đang sáng đèn câu mực thôi.",
		],
	},

	# --- MEDICAL CLINIC (3) ---
	{
		"id": "medical_morning_rounds",
		"groups": ["medical"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng nay mấy bà con thị trấn với chiến sĩ ra đo huyết áp sớm đều có chỉ số rất tốt.",
			"Tủ thuốc quân y vừa bổ sung đủ bông băng, dịch truyền với thuốc hạ sốt cho cả tháng rồi.",
			"Lát nữa mình kiểm tra luôn cáng cấp cứu với xe 115 để sẵn sàng khi có ca khẩn ngoài biển.",
		],
	},
	{
		"id": "medical_noon_hydration",
		"groups": ["medical"],
		"periods": ["noon", "afternoon"],
		"lines": [
			"Nắng trưa ngoài đảo khá gắt, hôm nay nhớ nhắc anh em thao trường với các cháu nhỏ uống nhiều nước.",
			"Đúng rồi, tôi vừa gửi thêm mấy hộp oresol sang bếp ăn với trường học cho mọi người dùng.",
			"Phòng bệnh chủ động từ những việc nhỏ thế này là quân dân cả đảo khỏe mạnh quanh năm.",
		],
	},
	{
		"id": "medical_night_duty",
		"groups": ["medical"],
		"periods": ["sunset", "evening", "night"],
		"lines": [
			"Ca trực đêm Bệnh viện Quân Dân Y đèn sáng suốt, máy siêu âm với bộ đàm cứu hộ mở sẵn 24/7.",
			"Tàu cá ngoài khơi có ai bị ốm hay chấn thương gọi về là tổ quân y mình sẵn sàng đón ngay.",
			"Nghe tiếng sóng đêm êm thế này mong cả đảo và bà con ngư dân đều bình an vô sự.",
		],
	},

	# --- FISHERMEN (4) ---
	{
		"id": "fisherman_dawn_nets",
		"groups": ["fisherman"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng sớm gió nhẹ, trời hửng nắng vàng thế này ra khơi thả lưới là trúng luồng cá lớn rồi.",
			"Tàu tôi vừa nhận đủ nước ngọt với đá cây trong Âu Tàu, máy nổ giòn tan sẵn sàng nhổ neo.",
			"Có các chú bộ đội với tàu Cảnh sát biển trực quanh đây, bà con mình bám biển vững tâm lắm.",
		],
	},
	{
		"id": "fisherman_noon_lock",
		"groups": ["fisherman"],
		"periods": ["noon"],
		"lines": [
			"Trưa nắng gắt rồi, neo tàu trong Âu Tàu tránh nắng nghỉ trưa cho mát cái đã ông ơi.",
			"Nước trong Âu Tàu êm ru không một ngọn sóng lớn, sửa lại mấy mắt lưới rách tiện quá.",
			"Vừa lấy xong dầu diesel giá đất liền ngoài trạm, đỡ bao nhiêu chi phí cho chuyến biển này.",
		],
	},
	{
		"id": "fisherman_sunset_catch",
		"groups": ["fisherman"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Chiều nay nắng hoàng hôn đỏ rực mặt biển, mẻ cá mú với cá ngừ mới kéo lên tươi rói luôn.",
			"Lát ghé chợ thị trấn để lại ít cá tươi cho bà con với bếp ăn đơn vị nấu canh chua nhé.",
			"Ở Trường Sa này quân với dân như người một nhà, chia sẻ nhau từng con cá tươi mới quý.",
		],
	},
	{
		"id": "fisherman_night_squid",
		"groups": ["fisherman"],
		"periods": ["evening", "night"],
		"lines": [
			"Đêm nay trăng thanh gió mát, mấy tàu mực ngoài kia bật dàn đèn sáng rực cả một góc biển.",
			"Ngồi trên cầu Âu Tàu uống ngụm trà nóng nhìn đèn Hải Đăng Trường Sa quét vòng thấy yên tâm lạ.",
			"Nghỉ sớm giữ sức mai lại vươn khơi sớm nhé các anh em thuyền viên.",
		],
	},

	# --- OIL & GAS (3) ---
	{
		"id": "oil_gas_morning_scada",
		"groups": ["oil_gas"],
		"periods": ["dawn", "morning", "afternoon"],
		"lines": [
			"Sáng nay tín hiệu SCADA từ 6 giếng ngoài Giàn Đại Hùng-TS gửi về đều tăm tắp, áp suất chuẩn.",
			"Tàu dịch vụ PSV Trường Sa-09 cũng đã cập bến bốc vật tư, sẵn sàng chuyến tiếp tế ra giàn.",
			"Mình giữ sản lượng ổn định thế này là đảo lúc nào cũng dư dả dầu DO dự trữ.",
		],
	},
	{
		"id": "oil_gas_noon_hse",
		"groups": ["oil_gas"],
		"periods": ["noon"],
		"lines": [
			"Trưa nắng kiểm tra trạm cấp nhiên liệu xong nhớ rà lại đồng hồ áp suất và van khóa an toàn nhé.",
			"Quy trình an toàn HSE trên bờ cũng nghiêm ngặt y hệt ngoài giàn khoan, không bỏ sót bước nào.",
			"Nghỉ trưa ăn cơm xong chiều mình họp nhanh lịch đổi ca trực thăng VN-8618 cho tổ kỹ sư.",
		],
	},
	{
		"id": "oil_gas_evening_horizon",
		"groups": ["oil_gas"],
		"periods": ["sunset", "evening", "night"],
		"lines": [
			"Hoàng hôn xuống nhìn xa về phía Nam thấy ánh đèn Giàn Đại Hùng-TS lấp lánh trên mặt biển.",
			"Anh em kỹ sư ca đêm ngoài giàn giờ này cũng đang bám phòng điều khiển CCR vất vả lắm.",
			"Gửi lời thăm qua bộ đàm rồi về nghỉ, mai lại bắt nhịp công việc mới thật hăng say.",
		],
	},

	# --- SCHOOL & CHILDREN (5) ---
	{
		"id": "school_morning_class",
		"groups": ["school", "child"],
		"periods": ["dawn", "morning"],
		"weekday_only": true,
		"lines": [
			"Sáng nay đi học gió biển mát quá, tụi mình đến sớm ôn bài địa lý Biển Đông nhé!",
			"Hôm qua cô giáo dặn mang vở vẽ tranh Hải Đăng Trường Sa với tàu chiến của các chú bộ đội đấy.",
			"Nhanh chân lên kẻo trống vào lớp rồi, sáng nay lớp mình có tiết hát về đảo xa vui lắm!",
		],
	},
	{
		"id": "school_noon_recess",
		"groups": ["school", "child"],
		"periods": ["noon"],
		"lines": [
			"Trưa nắng quá, tụi mình ngồi dưới tán cây bàng vuông mát rượi ôn bài rồi về ăn cơm nhé!",
			"Hôm nay bài toán của cậu làm xong chưa, chiều nay tụi mình chỉ nhau mấy câu khó nha.",
			"Xong ngay ấy mà, ăn cơm trưa ngủ ngoan chiều ra sân chơi bóng cho khỏe.",
		],
	},
	{
		"id": "school_afternoon_play",
		"groups": ["school", "child"],
		"periods": ["afternoon", "sunset"],
		"weekday_only": true,
		"lines": [
			"Tan học rồi, chiều nay gió mát tụi mình ra gần sân bóng chuyền xem các chú thi đấu nhé!",
			"Nhìn kìa, ngoài biển có chim hải âu bay lượn gần cầu cảng đẹp quá trời luôn!",
			"Chơi một lúc thôi rồi về nhà giúp bố mẹ tưới rau và làm bài tập buổi tối nha.",
		],
	},
	{
		"id": "school_evening_stars",
		"groups": ["school", "child"],
		"periods": ["evening", "night"],
		"weekday_only": true,
		"lines": [
			"Bầu trời tối ở Trường Sa nhiều sao sáng lấp lánh quá, nhìn rõ cả tia đèn Hải Đăng quay tròn kìa!",
			"Tối nay làm xong bài tập rồi được bố mẹ kể chuyện các chú bộ đội giữ đảo thích lắm.",
			"Về nhà sớm đi ngủ đúng giờ để sáng mai dậy sớm đi học không bị buồn ngủ nhé.",
		],
	},
	{
		"id": "school_weekend_fun",
		"groups": ["school", "child"],
		"periods": ["dawn", "morning", "afternoon", "sunset"],
		"weekend_only": true,
		"lines": [
			"Cuối tuần được nghỉ chơi thích quá, tụi mình rủ nhau chạy nhảy quanh quảng trường và công viên biển nhé!",
			"Nhìn kìa, gió mát quá trời, đàn chim hải âu bay lượn gần bờ kè đẹp mê luôn!",
			"Chơi thả ga dưới tán Bàng Vuông rồi chiều ra sân cổ vũ các chú bộ đội đá bóng với đánh bóng chuyền nha!",
		],
	},

	# --- VISITORS / DELEGATION (3) ---
	{
		"id": "visitor_morning_tour",
		"groups": ["visitor"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Ra tận Đảo Trường Sa Lớn mới thấy đảo khang trang, xanh mát và sạch đẹp ngoài sức tưởng tượng.",
			"Sáng nay đoàn mình ghé chụp ảnh lưu niệm tại Cột Mốc Chủ Quyền rồi thăm trường học với bệnh xá nhé.",
			"Ghi chép thật kỹ từng câu chuyện đời thường ở đây về đất liền kể lại cho bà con nghe.",
		],
	},
	{
		"id": "visitor_afternoon_interview",
		"groups": ["visitor"],
		"periods": ["noon", "afternoon", "sunset"],
		"lines": [
			"Gặp các chiến sĩ trẻ trên đảo ai cũng rắn rỏi, nụ cười tươi rói dù nắng gió quanh năm.",
			"Chiều nay nắng vàng chiếu lên ngọn Hải Đăng 30 mét chụp góc nào cũng đẹp đến nao lòng.",
			"Chuyến công tác Trường Sa lần này chắc chắn là kỷ niệm không bao giờ quên trong đời.",
		],
	},
	{
		"id": "visitor_evening_guesthouse",
		"groups": ["visitor"],
		"periods": ["evening", "night"],
		"lines": [
			"Nhà Khách Thủ Đô trên đảo đón tiếp chu đáo quá, tối ngồi nghe sóng vỗ mà lòng bồi hồi.",
			"Lát nữa đoàn mình ra Nhà Văn Hóa giao lưu văn nghệ với quân dân đảo cho thật ấm tình.",
			"Mai nhớ dậy sớm đón bình minh ở mũi Hải Đăng trước khi tiếp tục lịch làm việc nhé.",
		],
	},

	# --- COMMANDER FAMILY (4) ---
	{
		"id": "cmdfam_morning_home",
		"groups": ["commander_family"],
		"periods": ["dawn", "morning"],
		"weekday_only": true,
		"lines": [
			"Sáng nay gió biển thổi qua hiên nhà mát rượi, hai con chuẩn bị sách vở đầy đủ chưa nào?",
			"Con xếp gọn sách vở với bình nước rồi mẹ ơi, nhìn ra Quân Cảng thấy tàu của bố đẹp quá!",
			"Hai anh em đi học ngoan nhé, trưa về mẹ nấu món cá biển kho tộ cả nhà cùng thích.",
		],
	},
	{
		"id": "cmdfam_weekend_home",
		"groups": ["commander_family"],
		"periods": ["dawn", "morning", "afternoon", "sunset"],
		"weekend_only": true,
		"lines": [
			"Cuối tuần trời nắng đẹp và biển êm quá, mẹ con mình cùng đi dạo ven bờ biển hóng gió mát nhé!",
			"Thích quá mẹ Phương Anh ơi! Hai anh em Quốc Minh với Minh Anh ghé thăm vườn Bàng Vuông rồi ngắm tàu ngoài cảng luôn nhé!",
			"Ừ, cuối tuần cứ thong thả nghỉ ngơi vui vẻ bên nhau, lát nữa cả nhà làm bữa cơm biển thật ngon!",
		],
	},
	{
		"id": "cmdfam_afternoon_porch",
		"groups": ["commander_family"],
		"periods": ["noon", "afternoon", "sunset"],
		"lines": [
			"Chiều nắng dịu rồi, cả nhà ra chăm mấy chậu hoa trước sân cho xanh tốt nhé.",
			"Bố Quốc Thông cả ngày đi kiểm tra khắp đảo vất vả, tối nay nhà mình làm bữa cơm thật ấm cúng.",
			"Chú chó Vàng cứ quấn quanh chân mừng rỡ kìa, chắc nó cũng ngóng bố sắp về đấy!",
		],
	},
	{
		"id": "cmdfam_evening_tea",
		"groups": ["commander_family"],
		"periods": ["evening", "night"],
		"lines": [
			"Tối nay hoa Bàng Vuông ngoài sân nở trắng muốt, mùi hương dịu nhẹ bay vào tận phòng khách.",
			"Hai con học bài xong sớm rồi ngồi uống nước ấm trò chuyện cùng bố mẹ một lát nhé.",
			"Ở giữa trùng khơi mà có gia đình quây quần bên nhau thế này thật hạnh phúc biết bao.",
		],
	},

	# --- CIVILIAN / FAMILY / MARKET / CULTURAL (5) ---
	{
		"id": "civ_morning_garden",
		"groups": ["civilian", "family", "market_vendor", "cultural"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng sớm ra vườn tưới mấy luống rau cải với mồng tơi thấy xanh non mơn mởn thích mắt quá!",
			"Ngoài chợ thị trấn hôm nay bà con ngư dân mới đem vào mẻ cá tươi, mua về kho tiêu là nhất.",
			"Chăm vườn sạch đẹp thế này cả khu dân cư lúc nào cũng mát mẻ, rộn tiếng cười.",
		],
	},
	{
		"id": "civ_noon_canteen",
		"groups": ["civilian", "family", "market_vendor", "cultural"],
		"periods": ["noon"],
		"lines": [
			"Trưa nắng đỉnh đầu rồi, ghé quán nước làm cốc nước chanh đá giải nhiệt cái đã bà con ơi.",
			"Quán mở hướng gió biển mát rượi, ngồi nghỉ trưa nói chuyện hàng xóm vui hẳn lên.",
			"Ăn cơm xong nghỉ lưng một chút để chiều mát còn ra sân cổ vũ bóng chuyền nhé.",
		],
	},
	{
		"id": "civ_sunset_breeze",
		"groups": ["civilian", "family", "market_vendor", "cultural"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Chiều Trường Sa gió lồng lộng, ánh nắng vàng nhuộm đỏ cả mặt biển đẹp quá chị ơi!",
			"Giờ này mấy nhà trong thị trấn bắt đầu thơm mùi cơm chiều, tụi nhỏ đi học về ríu rít cả đường.",
			"Lát ăn cơm sớm rồi cả nhà mình tản bộ ra quảng trường hóng gió biển nhé.",
		],
	},
	{
		"id": "civ_evening_guitar",
		"groups": ["civilian", "family", "market_vendor", "cultural"],
		"periods": ["evening", "night"],
		"lines": [
			"Tối nay tiếng đàn guitar ngoài Nhà Văn Hóa vang lên mộc mạc mà nghe ấm áp cả đảo.",
			"Hoa Bàng Vuông đêm nở bung trắng tinh, đi dạo ngang qua thơm dịu dễ chịu vô cùng.",
			"Quân dân cùng quây quần ca hát buổi tối thế này làm vơi hết nỗi nhớ đất liền.",
		],
	},
	{
		"id": "civ_weekend_market",
		"groups": ["civilian", "family", "market_vendor", "cultural"],
		"periods": ["morning", "afternoon", "sunset"],
		"weekend_only": true,
		"lines": [
			"Cuối tuần thị trấn đông vui hẳn lên, anh em bộ đội với bà con gặp nhau hỏi thăm rôm rả.",
			"Mấy bác còn mang cần ra bờ kè câu cá thư giãn, không khí cuối tuần thanh bình quá.",
			"Chiều nay tụ họp làm nồi cháo cá tươi đãi hàng xóm với anh em chiến sĩ cho vui nhà nhé.",
		],
	},

	# --- MONK / PAGODA (3) ---
	{
		"id": "monk_morning_bell",
		"groups": ["monk"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Tiếng chuông chùa sớm hòa cùng tiếng sóng biển Trường Sa nghe thật thanh tịnh, an yên.",
			"Sáng nay sương biển tan nhanh, nắng sớm dịu nhẹ chiếu lên mái chùa thật đẹp thưa thầy.",
			"Nguyện cầu cho mưa thuận gió hòa, tàu thuyền bà con ngư dân ra khơi luôn bình an trở về.",
		],
	},
	{
		"id": "monk_noon_courtyard",
		"groups": ["monk"],
		"periods": ["noon", "afternoon"],
		"lines": [
			"Giữa trưa nắng ngoài sân mà dưới tán cây bàng vuông trước chùa vẫn râm mát, tĩnh lặng.",
			"Mỗi lần ghé chùa thắp nén hương, lòng người giữa biển khơi thấy nhẹ nhàng và vững chãi hẳn.",
			"Giữ tâm an thì dẫu sóng gió ngoài khơi có lớn đến đâu lòng ta vẫn vững như đá đảo.",
		],
	},
	{
		"id": "monk_evening_incense",
		"groups": ["monk"],
		"periods": ["sunset", "evening", "night"],
		"lines": [
			"Hoàng hôn buông xuống, mùi trầm hương thoang thoảng quyện với hương hoa Bàng Vuông đêm thật dịu.",
			"Đêm yên ả thế này nghe tiếng gió biển rì rào mà thấy biết ơn các anh linh và chiến sĩ giữ đảo.",
			"Chúc bà con và các chú bộ đội một đêm an lành, mạnh khỏe nơi đầu sóng ngọn gió.",
		],
	},

	# --- MIXED MILITARY-CIVILIAN & SHARED ISLAND LIFE (11) ---
	{
		"id": "mil_any_morning",
		"groups": ["military_any"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Sáng nay trời trong gió nhẹ, toàn đảo bắt nhịp ngày trực mới rất khí thế nhé đồng chí.",
			"Các đơn vị hiệp đồng chặt chẽ từ mặt biển lên tới bầu trời, anh em ai cũng vững tay nghề.",
			"Cố gắng hoàn thành xuất sắc mọi chỉ tiêu trong ngày để giữ vững truyền thống Trường Sa!",
		],
	},
	{
		"id": "mil_any_noon",
		"groups": ["military_any"],
		"periods": ["noon"],
		"lines": [
			"Nắng trưa Biển Đông rực rỡ thật, xong ca trực nhớ bổ sung nước với nghỉ trưa cho lại sức.",
			"Hôm nay bếp đơn vị có rau cải xanh mới hái trong vườn tăng gia với cá biển kho ngon lắm.",
			"Ăn ngon ngủ đủ thì chiều nay huấn luyện hay trực ban đều tỉnh táo 100%.",
		],
	},
	{
		"id": "mil_any_afternoon",
		"groups": ["military_any"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Chiều nay gió biển thổi mát rượi, nhìn lá cờ Tổ quốc tung bay trên nền trời hoàng hôn tự hào quá.",
			"Hết giờ huấn luyện anh em các đơn vị lại tụ họp thể thao, gắn kết như anh em ruột thịt.",
			"Cố gắng giữ tinh thần lạc quan thế này, thử thách nào giữa trùng khơi mình cũng vượt qua.",
		],
	},
	{
		"id": "mil_any_night",
		"groups": ["military_any"],
		"periods": ["evening", "night"],
		"lines": [
			"Đêm Trường Sa sáng ánh đèn cảng và ngọn Hải Đăng, anh em trực đêm giữ vững cảnh giác nhé.",
			"Ca trực đêm tuy vất vả nhưng nhìn khu dân cư yên giấc ngủ ngon là thấy mọi công sức xứng đáng.",
			"Lát đổi ca nhớ uống cốc nước ấm rồi nghỉ ngơi cho lại sức nhé đồng chí.",
		],
	},
	{
		"id": "mixed_morning_pride",
		"groups": ["mixed_adult"],
		"periods": ["dawn", "morning"],
		"lines": [
			"Chào buổi sáng nhé! Sáng nay không khí trên đảo trong lành, nhìn biển xanh ngắt đẹp quá.",
			"Đúng đấy, đi dạo qua Cột Mốc Chủ Quyền buổi sáng lúc nào cũng thấy tràn đầy năng lượng.",
			"Chúc mọi người một ngày làm việc thuận lợi, quân dân Trường Sa luôn đồng lòng!",
		],
	},
	{
		"id": "mixed_noon_tea",
		"groups": ["mixed_adult"],
		"periods": ["noon"],
		"lines": [
			"Nắng trưa nay khá gắt, đứng vào bóng râm uống ngụm nước mát trò chuyện chút cho đỡ mệt.",
			"Mấy hàng cây phong ba với bàng vuông trên đảo lớn nhanh thật, che mát cả lối đi.",
			"Nghỉ trưa một chút rồi chiều mát lại tiếp tục công việc, giữ gìn sức khỏe là trên hết.",
		],
	},
	{
		"id": "mixed_sunset_seawall",
		"groups": ["mixed_adult"],
		"periods": ["afternoon", "sunset"],
		"lines": [
			"Hoàng hôn trên bờ kè Trường Sa hôm nay nhuộm vàng cả mặt sóng, đẹp chẳng kém tranh vẽ.",
			"Giờ này đứng hóng gió biển nhìn tàu thuyền neo đậu trong Quân Cảng thấy lòng bình yên lạ.",
			"Cuộc sống ngoài đảo xa tuy giản dị nhưng tình quân dân lúc nào cũng nồng ấm thế này đây.",
		],
	},
	{
		"id": "mixed_evening_bangvuong",
		"groups": ["mixed_adult"],
		"periods": ["evening", "night"],
		"lines": [
			"Tối nay hoa Bàng Vuông nở rộ trắng xóa dưới ánh đèn đường, hương thơm thoang thoảng dễ chịu thật.",
			"Ở đất liền ít khi được ngắm loài hoa kiên cường chỉ bung nở về đêm như ngoài Trường Sa.",
			"Đi dạo hóng gió thêm lát nữa rồi về nghỉ sớm, mai lại đón bình minh thật đẹp trên biển.",
		],
	},
	{
		"id": "mixed_weekend_fishing",
		"groups": ["mixed_adult"],
		"periods": ["morning", "afternoon", "sunset"],
		"weekend_only": true,
		"lines": [
			"Cuối tuần biển êm thế này ra bờ kè ngồi câu cá giải trí đúng là nhất rồi!",
			"Lúc nãy tôi thấy mấy anh em giật lên hai con cá mú to lắm, tối nay có nồi lẩu ngọt nước.",
			"Cuối tuần trên đảo cứ vui vẻ, đầm ấm thế này ai cũng thấy gắn bó như quê hương thứ hai.",
		],
	},
	{
		"id": "mixed_weekend_evening",
		"groups": ["mixed_adult"],
		"periods": ["evening", "night"],
		"weekend_only": true,
		"lines": [
			"Tối cuối tuần ở đảo rộn ràng tiếng đàn hát, ai nấy đều tươi cười thư giãn sau cả tuần công tác.",
			"Ngồi nhâm nhi chén trà nóng nghe anh em hát những bài ca về biển đảo mà thấy xúc động thật.",
			"Cứ giữ nếp sinh hoạt cuối tuần vui tươi thế này tinh thần quân dân lúc nào cũng lên cao.",
		],
	},
	{
		"id": "mixed_school_community",
		"groups": ["school", "child", "civilian", "family", "commander_family"],
		"periods": ["dawn", "morning", "noon", "afternoon", "sunset", "evening", "night"],
		"lines": [
			"Các cháu học sinh trên đảo ngoan quá, gặp người lớn hay chú bộ đội đều lễ phép chào hỏi.",
			"Ở Trường Sa tụi nhỏ được cả đảo yêu thương, vừa học giỏi vừa biết yêu biển trời quê hương.",
			"Chăm chỉ học tốt nhé các cháu, tương lai lớn lên lại góp sức xây dựng biển đảo giàu đẹp!",
		],
	},
]


static func _det_hash(text: String) -> int:
	var h: int = 2166136261
	var n: int = text.length()
	for i: int in range(n):
		h = int((h ^ text.unicode_at(i)) * 16777619) & 0x7FFFFFFF
	return absi(h)


static func _canon_group(raw_group: String) -> String:
	var g: String = raw_group.strip_edges().to_lower()
	match g:
		"military", "hq", "hq_command":
			return "hq"
		"hq179", "hq_179", "frigate":
			return "hq179"
		"coast_guard", "csb", "csb8002", "csb8005":
			return "coast_guard"
		"sub_crew", "sub", "submarine":
			return "sub_crew"
		"aviation", "air", "pilot":
			return "aviation"
		"marine", "b147", "brigade_147":
			return "marine"
		"radar":
			return "radar"
		"uav", "uav_battalion":
			return "uav"
		"medical", "clinic":
			return "medical"
		"guard", "guards", "hq_guard", "airfield_guard":
			return "guard"
		"fisherman", "fishing":
			return "fisherman"
		"oil_gas", "oil_rig":
			return "oil_gas"
		"school", "student":
			return "school"
		"child", "kid":
			return "child"
		"visitor", "delegation", "press":
			return "visitor"
		"monk", "pagoda_monk", "pagoda":
			return "monk"
		"commander_family":
			return "commander_family"
		"family", "market_vendor", "cultural", "civilian":
			return "civilian"
		_:
			return g


static func _is_military_canon(g: String) -> bool:
	return (
		g == "hq"
		or g == "military"
		or g == "hq179"
		or g == "coast_guard"
		or g == "sub_crew"
		or g == "aviation"
		or g == "marine"
		or g == "radar"
		or g == "uav"
		or g == "medical"
		or g == "guard"
	)


static func get_rapport_tier_index(val: float) -> int:
	if val < 25.0:
		return 0
	if val < 55.0:
		return 1
	if val < 85.0:
		return 2
	return 3


static func get_rapport_tier_label(val: float) -> String:
	var idx: int = get_rapport_tier_index(val)
	return RAPPORT_TIER_LABELS[idx]


static func get_mood_label(mood: float) -> String:
	if mood >= 0.68:
		return "Phấn khởi"
	if mood >= 0.42:
		return "Ổn định"
	return "Hơi mệt"


static func get_traits_for_npc(
	npc_id: String,
	faction_group: String,
	is_military: bool,
	is_child: bool,
	body_type: String
) -> Dictionary:
	var cid: String = npc_id.strip_edges()
	var cg: String = _canon_group(faction_group)
	var bt: String = body_type.strip_edges().to_lower()
	var h0: int = _det_hash(cid + "|t0")
	var h1: int = _det_hash(cid + "|t1")
	var h2: int = _det_hash(cid + "|t2")
	var h3: int = _det_hash(cid + "|t3")
	var h4: int = _det_hash(cid + "|t4")

	var j0: float = (float(h0 % 201) / 1000.0) - 0.10
	var j1: float = (float(h1 % 201) / 1000.0) - 0.10
	var j2: float = (float(h2 % 201) / 1000.0) - 0.10
	var j3: float = (float(h3 % 201) / 1000.0) - 0.10
	var j4: float = (float(h4 % 201) / 1000.0) - 0.10

	var ext: float = 0.56 + j0
	var dis: float = (0.76 if is_military else 0.52) + j1
	var cur: float = 0.56 + j2
	var war: float = 0.64 + j3
	var vit: float = (0.72 if is_military else 0.62) + j4
	var forced_label: String = ""

	if is_child or cg == "child" or bt == "child" or cid.begins_with("stu_") or cid.begins_with("mstu_"):
		ext = 0.76 + j0
		dis = 0.48 + j1
		cur = 0.84 + j2
		war = 0.78 + j3
		vit = 0.88 + j4
	elif cg == "hq":
		ext = 0.64 + j0
		dis = 0.84 + j1
		cur = 0.66 + j2
		war = 0.72 + j3
		vit = 0.70 + j4
	elif cg == "aviation" or cid.begins_with("pil_"):
		ext = 0.62 + j0
		dis = 0.88 + j1 * 0.6
		cur = 0.68 + j2
		war = 0.64 + j3
		vit = 0.86 + j4 * 0.6
	elif cg == "fisherman" or cid.begins_with("fish_"):
		ext = 0.86 + j0 * 0.7
		dis = 0.58 + j1
		cur = 0.64 + j2
		war = 0.80 + j3 * 0.6
		vit = 0.86 + j4 * 0.7
	elif cg == "marine" or cg == "guard":
		ext = 0.62 + j0
		dis = 0.86 + j1 * 0.7
		cur = 0.54 + j2
		war = 0.66 + j3
		vit = 0.86 + j4 * 0.6
	elif cg == "hq179" or cg == "coast_guard" or cg == "sub_crew":
		ext = 0.66 + j0
		dis = 0.84 + j1 * 0.7
		cur = 0.66 + j2
		war = 0.72 + j3
		vit = 0.80 + j4 * 0.7
	elif cg == "radar" or cg == "uav":
		ext = 0.46 + j0
		dis = 0.84 + j1 * 0.7
		cur = 0.80 + j2 * 0.7
		war = 0.60 + j3
		vit = 0.66 + j4
	elif cg == "medical":
		ext = 0.66 + j0
		dis = 0.78 + j1
		cur = 0.72 + j2
		war = 0.88 + j3 * 0.6
		vit = 0.70 + j4
	elif cg == "oil_gas":
		ext = 0.60 + j0
		dis = 0.80 + j1
		cur = 0.78 + j2
		war = 0.64 + j3
		vit = 0.76 + j4
	elif cg == "visitor":
		ext = 0.78 + j0
		dis = 0.58 + j1
		cur = 0.88 + j2 * 0.6
		war = 0.74 + j3
		vit = 0.72 + j4
	elif cg == "school":
		ext = 0.68 + j0
		dis = 0.72 + j1
		cur = 0.76 + j2
		war = 0.86 + j3 * 0.6
		vit = 0.72 + j4
	elif cg == "commander_family":
		ext = 0.76 + j0 * 0.5
		dis = 0.72 + j1 * 0.5
		cur = 0.76 + j2 * 0.5
		war = 0.90 + j3 * 0.4
		vit = 0.82 + j4 * 0.5
	elif cg == "monk" or bt == "monk_elder":
		ext = 0.34 + j0 * 0.4
		dis = 0.86 + j1 * 0.4
		cur = 0.58 + j2 * 0.5
		war = 0.92 + j3 * 0.4
		vit = 0.54 + j4 * 0.5
		forced_label = "Trầm tĩnh"
	elif faction_group == "market_vendor" or faction_group == "cultural":
		ext = 0.84 + j0 * 0.6
		dis = 0.56 + j1
		cur = 0.70 + j2
		war = 0.82 + j3 * 0.6
		vit = 0.78 + j4
	else:
		ext = 0.66 + j0
		dis = 0.56 + j1
		cur = 0.60 + j2
		war = 0.76 + j3
		vit = 0.66 + j4

	# Signature named island characters
	match cid:
		"cmd_pol":
			ext = 0.86
			dis = 0.84
			cur = 0.70
			war = 0.94
			vit = 0.76
			forced_label = "Ấm áp"
		"cmd_cos":
			ext = 0.58
			dis = 0.96
			cur = 0.72
			war = 0.68
			vit = 0.80
			forced_label = "Kỷ luật"
		"vis_1":
			ext = 0.82
			dis = 0.64
			cur = 0.96
			war = 0.76
			vit = 0.78
			forced_label = "Hiếu kỳ"
		"fam_wife":
			ext = 0.76
			dis = 0.74
			cur = 0.72
			war = 0.96
			vit = 0.80
			forced_label = "Ấm áp"
		"fam_son":
			ext = 0.82
			dis = 0.68
			cur = 0.86
			war = 0.82
			vit = 0.94
			forced_label = "Năng động"
		"fam_daughter":
			ext = 0.86
			dis = 0.62
			cur = 0.88
			war = 0.88
			vit = 0.94
			forced_label = "Năng động"
		"pagoda_monk":
			ext = 0.34
			dis = 0.86
			cur = 0.58
			war = 0.92
			vit = 0.54
			forced_label = "Trầm tĩnh"

	ext = clampf(snappedf(ext, 0.01), 0.20, 1.00)
	dis = clampf(snappedf(dis, 0.01), 0.20, 1.00)
	cur = clampf(snappedf(cur, 0.01), 0.20, 1.00)
	war = clampf(snappedf(war, 0.01), 0.20, 1.00)
	vit = clampf(snappedf(vit, 0.01), 0.20, 1.00)

	var label: String = forced_label
	if label.is_empty():
		if ext <= 0.44 and vit <= 0.68 and dis < 0.86:
			label = "Trầm tĩnh"
		else:
			var best_val: float = ext
			label = "Hướng ngoại"
			if dis > best_val:
				best_val = dis
				label = "Kỷ luật"
			if cur > best_val:
				best_val = cur
				label = "Hiếu kỳ"
			if war > best_val:
				best_val = war
				label = "Ấm áp"
			if vit > best_val:
				label = "Năng động"

	return {
		"extroversion": ext,
		"discipline": dis,
		"curiosity": cur,
		"warmth": war,
		"vitality": vit,
		"label": label,
	}


static func _pick_rumor_3voice_script(
	rumor_tag: String,
	rumor_subject: String,
	rumor_source: String,
	has_child_or_monk: bool,
	seed_val: int
) -> Array[String]:
	var tag: String = rumor_tag.strip_edges().to_lower()
	var subj: String = rumor_subject.strip_edges()
	var src: String = rumor_source.strip_edges()
	var lead_prefix: String = ("Nghe %s kể lại: " % src) if not src.is_empty() else ""
	var alt: bool = (absi(seed_val) % 2) == 1

	match tag:
		"sar_rescue_success":
			var s_lbl: String = subj if not subj.is_empty() else "lực lượng cứu hộ Trường Sa"
			if alt:
				return [
					"%sChuyến cứu hộ của %s vừa hoàn thành xuất sắc, đưa bà con vào bờ an toàn rồi!" % [lead_prefix, s_lbl],
					"Tuyệt vời quá! Sóng biển ngoài khơi lớn vậy mà anh em xử lý quá bản lĩnh.",
					"Nghe tin mọi người bình an là cả đảo ai nấy đều nhẹ lòng và tự hào lắm.",
				]
			return [
				"%sNghe tin %s vừa cứu nạn thành công ngoài khơi, đưa người gặp nạn về bờ kịp thời đấy!" % [lead_prefix, s_lbl],
				"Đúng là điểm tựa vững chắc cho bà con ngư dân giữa Biển Đông.",
				"Lát nữa cả nhà nhớ gửi lời hỏi thăm động viên anh em tổ cứu hộ nhé!",
			]
		"hq_meeting_concluded":
			var m_lbl: String = subj if not subj.is_empty() else "cuộc họp giao ban Sở Chỉ Huy"
			if has_child_or_monk:
				return [
					"%sTrên Sở Chỉ Huy vừa họp xong %s, nghe nói có nhiều kế hoạch chăm lo đời sống cả đảo." % [lead_prefix, m_lbl],
					"Thật đáng mừng, mọi người ai cũng đoàn kết đồng lòng giữ gìn đảo bình yên.",
					"Mong cho mọi công việc trên đảo tuần này đều suôn sẻ, thuận lợi.",
				]
			return [
				"%sSở Chỉ Huy vừa kết luận %s rồi, có nhiều chỉ đạo thiết thực cho toàn đảo đấy." % [lead_prefix, m_lbl],
				"Anh em các đơn vị nắm tinh thần nghị quyết rất nhanh, triển khai ngay trong ngày.",
				"Có kế hoạch rõ ràng thế này thì từ hậu cần đến trực chiến đều nhịp nhàng hẳn lên.",
			]
		"delegation_arrived":
			var d_lbl: String = subj if not subj.is_empty() else "Đoàn Công tác Đất liền"
			return [
				"%s%s vừa cập đảo thăm quân dân mình, mang theo biết bao tình cảm và quà đất liền!" % [lead_prefix, d_lbl],
				"Thảo nào khu Quảng trường với Nhà Khách Thủ Đô hôm nay rộn ràng cờ hoa hẳn lên.",
				"Lát nữa đoàn đi thăm bà con thị trấn, mình chuẩn bị tiếp đón thật nồng hậu nhé!",
			]
		"promotion_celebrated":
			var p_lbl: String = subj if not subj.is_empty() else "đồng chí trên đảo"
			return [
				"%sTin vui nhé! Thủ trưởng vừa ký quyết định thăng quân hàm mới cho %s đấy!" % [lead_prefix, p_lbl],
				"Xứng đáng quá đi chứ! Ngày nào cũng cần mẫn, gương mẫu hết lòng vì nhiệm vụ.",
				"Lát gặp phải bắt tay chúc mừng thật nồng nhiệt để chia vui cùng đồng chí ấy mới được!",
			]
		"ship_departed_docked":
			var sh_lbl: String = subj if not subj.is_empty() else "tàu chiến của đảo"
			if alt:
				return [
					"%sLúc nãy ngoài cầu cảng thấy %s vừa cơ động rất hoành tráng luôn!" % [lead_prefix, sh_lbl],
					"Nhìn mũi tàu rẽ sóng trắng xóa giữa biển xanh mà thấy oai phong thật sự.",
					"Chúc kíp tàu hải trình thuận buồm xuôi gió, hoàn thành tốt nhiệm vụ bảo vệ biển đảo!",
				]
			return [
				"%sNgoài Quân Cảng vừa thấy %s di chuyển cập rời bến nhịp nhàng lắm!" % [lead_prefix, sh_lbl],
				"Kíp thủy thủ điều khiển chuẩn xác từng mét một, đứng trên bờ nhìn mà mê.",
				"Biển đảo mình có những con tàu vững vàng thế này ai cũng yên tâm gắn bó.",
			]
		"live_fire_exercise":
			var ex_lbl: String = subj if not subj.is_empty() else "đợt diễn tập hiệp đồng bắn đạn thật"
			if has_child_or_monk:
				return [
					"%sNgoài khơi xa vừa có %s của các chú bộ đội, nghe tiếng rền vang mạnh mẽ lắm!" % [lead_prefix, ex_lbl],
					"Các chú luyện tập chăm chỉ như vậy để bảo vệ biển trời đảo mình luôn bình yên đấy.",
					"Mọi người trên bờ đều an toàn, cứ yên tâm sinh hoạt bình thường nhé.",
				]
			return [
				"%sNgoài khơi vừa triển khai %s, phối hợp giữa tàu chiến với không quân cực kỳ bài bản!" % [lead_prefix, ex_lbl],
				"Đúng là luyện giỏi rèn nghiêm, mục tiêu giả định bị khóa gọn ngay từ loạt đầu.",
				"Nhìn sức mạnh hiệp đồng của đơn vị mình mà tinh thần anh em lên cao ngùn ngụt!",
			]
		"ambulance_emergency":
			var amb_lbl: String = subj if not subj.is_empty() else "Xe cấp cứu 115"
			return [
				"%sVừa thấy %s bật còi ưu tiên chạy gấp trên đường đảo, mọi người nhớ nhường lối thông thoáng nhé!" % [lead_prefix, amb_lbl],
				"Bệnh viện Quân Dân Y phản ứng nhanh thật, chỉ vài chục giây là xe đã xuất kích ngay.",
				"Mong sao ca cấp cứu được xử lý kịp thời, người bệnh sớm bình phục hoàn toàn.",
			]
		"weekend_leisure":
			var wk_lbl: String = subj if not subj.is_empty() else "không khí cuối tuần Trường Sa"
			return [
				"%sCuối tuần rồi, %s hôm nay thư thái quá, người câu cá người đánh bóng chuyền rôm rả." % [lead_prefix, wk_lbl],
				"Cả tuần làm việc nghiêm túc rồi, Thứ Bảy Chủ Nhật quây quần thế này nạp lại đầy năng lượng.",
				"Chiều mát hẹn nhau ra bờ kè hóng gió uống trà với bà con cho thật vui nhé!",
			]
		"sunset_golden":
			var sun_lbl: String = subj if not subj.is_empty() else "hoàng hôn rực rỡ trên mặt biển"
			return [
				"%sChiều nay %s nhuộm vàng cả bầu trời Trường Sa, đứng ngắm mãi không chán mắt." % [lead_prefix, sun_lbl],
				"Ánh nắng xiên qua cột cờ với ngọn Hải Đăng nhìn đẹp đến lặng người đi ấy.",
				"Những khoảnh khắc hoàng hôn thế này làm ai sống trên đảo cũng yêu Trường Sa hơn bội phần.",
			]
		"bang_vuong_bloom":
			var bv_lbl: String = subj if not subj.is_empty() else "dàn hoa Bàng Vuông nở đêm"
			return [
				"%sTối nay %s bung cánh trắng muốt, nhụy tím hồng tỏa hương thơm khắp cả góc sân!" % [lead_prefix, bv_lbl],
				"Loài hoa này lạ thật, càng gió mặn càng nở đẹp rực rỡ suốt đêm tới tận bình minh.",
				"Chốc nữa tản bộ thêm một vòng ngắm hoa cho thỏa thích trước khi về nghỉ nhé.",
			]
		"dog_walk_seen":
			var dog_lbl: String = subj if not subj.is_empty() else "chú chó Phú Quốc Vàng"
			return [
				"%sLúc nãy vừa gặp %s chạy lon ton vẫy đuôi quanh sân, nhìn khôn và quấn người lắm!" % [lead_prefix, dog_lbl],
				"Chú Vàng ở nhà Thủ trưởng quen hết mặt bà con với chiến sĩ trên đảo mình rồi đấy.",
				"Hễ thấy nó xoáy lưng chạy tới chào là ai cũng bật cười vui vẻ cả buổi.",
			]
		"combat_alert":
			var al_lbl: String = subj if not subj.is_empty() else "lệnh báo động sẵn sàng chiến đấu"
			if has_child_or_monk:
				return [
					"%sLúc nãy nghe còi %s vang khắp đảo, các chú bộ đội cơ động nhanh thoăn thoắt!" % [lead_prefix, al_lbl],
					"Mọi người đều bình tĩnh giữ trật tự theo hướng dẫn, thấy các chú vững vàng nên yên tâm lắm.",
					"Cầu mong biển trời Trường Sa lúc nào cũng giữ vững bình yên, ổn định.",
				]
			return [
				"%sĐợt %s vừa rồi toàn đảo vào vị trí chiến đấu chỉ trong tích tắc, kỷ luật rất chặt!" % [lead_prefix, al_lbl],
				"Từ trận địa tên lửa đến đội hình Lữ 147 đều khớp lệnh 100%, không hề chậm một nhịp.",
				"Thường xuyên rèn phản ứng nhanh như vậy thì tình huống nào anh em mình cũng làm chủ được.",
			]
		"storm":
			var st_lbl: String = subj if not subj.is_empty() else "cơn bão gió lớn ngoài Biển Đông"
			return [
				"%sĐợt %s vừa rồi gió giật mạnh nhưng toàn đảo chằng chống kỹ nên mọi thứ vẫn vững vàng." % [lead_prefix, st_lbl],
				"Các tàu cá vào hết Âu Tàu tránh trú an toàn, không có thiệt hại nào đáng kể cả.",
				"Qua cơn mưa bão trời lại quang mây tạnh, mình kiểm tra lại vườn rau với mái hiên nhé.",
			]
		"rainbow":
			var rb_lbl: String = subj if not subj.is_empty() else "cầu vồng rực rỡ sau cơn mưa"
			return [
				"%sLúc nãy mọi người có thấy %s vắt ngang bầu trời Trường Sa không, đẹp tuyệt vời luôn!" % [lead_prefix, rb_lbl],
				"Có chứ! Bảy sắc rõ nét ngay phía trên Quân Cảng, ai đi ngang cũng dừng lại ngắm.",
				"Sau cơn mưa rào mà hiện cầu vồng thế này báo hiệu biển trời sắp êm ả dài ngày đấy!",
			]
		"missile_launch":
			var ms_lbl: String = subj if not subj.is_empty() else "loạt phóng tên lửa huấn luyện"
			if has_child_or_monk:
				return [
					"%sLúc nãy thấy vệt khói trắng vút cao lên trời trong %s, nhìn hùng tráng thật!" % [lead_prefix, ms_lbl],
					"Lưới phòng thủ trên đảo vững chắc như vậy nên bà con sinh sống yên tâm vô cùng.",
					"Chúc các chú bộ đội trận địa luôn mạnh khỏe, chắc tay bảo vệ bầu trời biển đảo.",
				]
			return [
				"%sĐợt %s vừa rồi quầng sáng bùng lên uy lực quá, bám bắt mục tiêu chuẩn xác tuyệt đối!" % [lead_prefix, ms_lbl],
				"Khẩu đội trận địa thao tác dứt khoát từng giây, phối hợp radar cực kỳ ăn ý.",
				"Vùng trời và vùng biển Trường Sa có lá chắn thép này thì vững như bàn thạch rồi.",
			]
		"photo_taken":
			var ph_lbl: String = subj if not subj.is_empty() else "những bức ảnh kỷ niệm đẹp trên đảo"
			return [
				"%sVừa thấy Thủ trưởng giơ máy ảnh ghi lại %s ngay gần đây đấy!" % [lead_prefix, ph_lbl],
				"Khung cảnh đảo mình hôm nay ánh sáng đẹp thế này lên ảnh chắc chắn ấn tượng lắm.",
				"Có thêm nhiều tấm hình đẹp về đời sống quân dân Trường Sa để lưu vào album kỷ niệm rồi.",
			]
		"c295_arrival":
			var c295_lbl: String = subj if not subj.is_empty() else "máy bay vận tải C-295M 8901"
			return [
				"%sNghe tiếng động cơ cánh quạt vang trời là biết ngay %s vừa hạ cánh xuống đường băng 09/27!" % [lead_prefix, c295_lbl],
				"Mỗi chuyến bay ra đảo mang theo nhu yếu phẩm, thuốc men và bao nhiêu thư từ đất liền đấy.",
				"Cầu hàng không duy trì đều đặn thế này giúp đảo mình gần đất liền hơn biết bao nhiêu!",
			]
		"volleyball":
			var vb_lbl: String = subj if not subj.is_empty() else "trận bóng chuyền 3v3 sân khu Tây"
			return [
				"%sHôm nay %s kịch tính quá, mấy pha đập bóng trên lưới làm khán giả vỗ tay rần rần!" % [lead_prefix, vb_lbl],
				"Không khí thể thao chiều Trường Sa lúc nào cũng sôi nổi, xóa tan hết mệt nhọc cả ngày.",
				"Bữa sau anh em mình lập thêm đội ra giao lưu vài séc cho vui nhé!",
			]
		_:
			var g_lbl: String = subj if not subj.is_empty() else "chuyện mới trên Đảo Trường Sa Lớn"
			return [
				"%sNghe nói trên đảo vừa có %s, mọi người quanh đây đang bàn tán vui lắm." % [lead_prefix, g_lbl],
				"Đảo mình ngày nào cũng có chuyện sống động, quân với dân lúc nào cũng gắn bó.",
				"Lát xong việc mình đi một vòng xem tình hình cho rõ hơn nhé!",
			]


static func _topic_matches_groups(
	topic_groups: Array,
	canon_list: Array[String],
	has_monk: bool,
	has_school_or_child: bool
) -> int:
	if has_monk:
		if topic_groups.has("monk"):
			return 40
		return -1
	if has_school_or_child:
		if topic_groups.has("school") or topic_groups.has("child"):
			var all_school: bool = true
			for g: String in canon_list:
				if g != "school" and g != "child":
					all_school = false
					break
			if all_school and topic_groups.size() <= 2:
				return 40
			return 25
		return -1

	if canon_list.is_empty():
		return 10 if topic_groups.has("mixed_adult") else -1

	var all_direct: bool = true
	for g: String in canon_list:
		var ok: bool = topic_groups.has(g)
		if not ok and g == "hq" and topic_groups.has("military"):
			ok = true
		if not ok:
			all_direct = false
			break
	if all_direct:
		return 35

	var all_mil: bool = true
	for g: String in canon_list:
		if not _is_military_canon(g):
			all_mil = false
			break
	if all_mil and topic_groups.has("military_any"):
		return 20

	var all_civ: bool = true
	for g: String in canon_list:
		if _is_military_canon(g) or g == "monk" or g == "school" or g == "child":
			all_civ = false
			break
	if all_civ and (topic_groups.has("civilian") or topic_groups.has("family") or topic_groups.has("mixed_adult")):
		return 18 if topic_groups.has("civilian") else 12

	if topic_groups.has("mixed_adult"):
		return 10

	return -1


static func pick_3voice_cluster_script(
	group_a: String,
	group_b: String,
	group_c: String,
	time_period: String,
	is_weekend: bool,
	rumor_tag: String = "",
	rumor_subject: String = "",
	rumor_source: String = "",
	seed_val: int = 0
) -> Array[String]:
	var norm_period: String = time_period.strip_edges().to_lower()
	if norm_period.is_empty():
		norm_period = "morning"

	var raw_groups: Array[String] = [group_a, group_b, group_c]
	var canon_list: Array[String] = []
	var has_monk: bool = false
	var has_school_or_child: bool = false
	for rg: String in raw_groups:
		var cg: String = _canon_group(rg)
		if cg.is_empty():
			continue
		if cg == "monk":
			has_monk = true
		if cg == "school" or cg == "child":
			has_school_or_child = true
		if not canon_list.has(cg):
			canon_list.append(cg)

	var clean_rumor: String = rumor_tag.strip_edges()
	if not clean_rumor.is_empty():
		return _pick_rumor_3voice_script(
			clean_rumor,
			rumor_subject,
			rumor_source,
			has_monk or has_school_or_child,
			seed_val
		)

	var best_score: int = -1
	var best_indices: Array[int] = []

	for i: int in range(CLUSTER_TOPICS.size()):
		var t: Dictionary = CLUSTER_TOPICS[i]
		var wk_only: bool = bool(t.get("weekend_only", false))
		if wk_only and not is_weekend:
			continue
		var wd_only: bool = bool(t.get("weekday_only", false))
		if wd_only and is_weekend:
			continue
		var periods_v: Variant = t.get("periods")
		if not (periods_v is Array):
			continue
		var periods: Array = periods_v as Array
		if not periods.has(norm_period):
			continue
		var tgroups_v: Variant = t.get("groups")
		if not (tgroups_v is Array):
			continue
		var score: int = _topic_matches_groups(tgroups_v as Array, canon_list, has_monk, has_school_or_child)
		if score < 0:
			continue
		if wk_only and is_weekend:
			score += 8
		if score > best_score:
			best_score = score
			best_indices.clear()
			best_indices.append(i)
		elif score == best_score:
			best_indices.append(i)

	if not best_indices.is_empty():
		var pick_idx: int = best_indices[absi(seed_val) % best_indices.size()]
		var chosen: Dictionary = CLUSTER_TOPICS[pick_idx]
		var lines_v: Variant = chosen.get("lines")
		if lines_v is Array and (lines_v as Array).size() >= 3:
			var raw_lines: Array = lines_v as Array
			return [str(raw_lines[0]), str(raw_lines[1]), str(raw_lines[2])]

	# Period-safe & group-safe fallback (guarantees 3 natural lines even on unexpected inputs)
	if has_monk:
		return [
			"Gió biển Trường Sa hôm nay hiền hòa, nghe tiếng sóng vỗ lòng người thật thanh thản.",
			"Đúng vậy thưa thầy, đứng trên mảnh đất thiêng liêng này thấy tâm an lành lạ thường.",
			"Nguyện cầu cho mọi người trên đảo và các chuyến tàu ngoài khơi luôn bình an.",
		]
	if has_school_or_child:
		if is_weekend:
			return [
				"Cuối tuần trên Đảo Trường Sa Lớn mát mẻ quá, tụi mình cùng nhau ra quảng trường vui chơi nhé!",
				"Ừ, được nghỉ cuối tuần vui ghê, lát ra bờ kè ngắm chim hải âu và nghe các chú đàn hát nha!",
				"Chơi ngoan rồi về phụ bố mẹ chăm cây hoa Bàng Vuông trước sân nhé!",
			]
		return [
			"Hôm nay trời Trường Sa mát mẻ quá, học xong tụi mình cùng ôn bài cho thật tốt nhé!",
			"Ừ, ở đảo mình bạn nào cũng chăm ngoan và quý mến nhau lắm.",
			"Cố gắng học giỏi để bố mẹ và thầy cô vui lòng nha!",
		]
	if norm_period == "evening" or norm_period == "night":
		return [
			"Đêm trên đảo gió biển mát dịu, ánh đèn Hải Đăng quét sáng cả một vùng trời.",
			"Không khí buổi tối yên bình thế này giúp mọi người thư giãn sau cả ngày bận rộn.",
			"Trò chuyện thêm lát nữa rồi về nghỉ sớm giữ sức cho ngày mai nhé.",
		]
	return [
		"Hôm nay thời tiết trên Đảo Trường Sa Lớn dễ chịu quá, gió biển thổi mát rượi.",
		"Quân dân trên đảo ai cũng giữ nếp sinh hoạt ngăn nắp, gặp nhau lúc nào cũng tươi cười.",
		"Chúc mọi người một ngày làm việc thuận lợi và nhiều niềm vui nhé!",
	]


static func _pick_indoor_rumor_2voice(
	building_id: String,
	rumor_tag: String,
	rumor_subject: String
) -> Array[String]:
	var tag: String = rumor_tag.strip_edges().to_lower()
	var subj: String = rumor_subject.strip_edges()
	var bid: String = building_id.strip_edges().to_lower()
	var is_home: bool = bid == "commander_home" or bid.begins_with("civilian_house") or bid == "guest_house"
	var is_school: bool = bid == "school"

	match tag:
		"sar_rescue_success":
			var s_lbl: String = subj if not subj.is_empty() else "đội cứu hộ biển Trường Sa"
			return [
				"Vừa nghe tin %s cứu nạn thành công đưa bà con vào bờ an toàn rồi đấy!" % s_lbl,
				"Mừng quá! Ngồi trong nhà nghe tin bình an mà thấy ấm lòng hẳn lên.",
			]
		"hq_meeting_concluded":
			var m_lbl: String = subj if not subj.is_empty() else "cuộc họp giao ban Sở Chỉ Huy"
			return [
				"Trên Sở Chỉ Huy vừa kết thúc %s với nhiều chỉ đạo sát thực tế lắm." % m_lbl,
				"Vậy là các ban ngành cứ thế triển khai đồng bộ, hiệu quả sẽ tăng rõ rệt.",
			]
		"delegation_arrived":
			var d_lbl: String = subj if not subj.is_empty() else "Đoàn Công tác Đất liền"
			return [
				"Nghe tin %s vừa ra thăm đảo, mang theo nhiều quà và thư từ đất liền lắm!" % d_lbl,
				"Thật ấm áp, mỗi lần đón đoàn từ đất liền ra là cả đảo rộn ràng hẳn lên.",
			]
		"promotion_celebrated":
			var p_lbl: String = subj if not subj.is_empty() else "đồng chí trong đơn vị"
			return [
				"Chúc mừng %s vừa được Thủ trưởng ký quyết định thăng quân hàm mới nhé!" % p_lbl,
				"Tin vui đáng tự hào thật, công sức rèn luyện bấy lâu nay đã được ghi nhận xứng đáng.",
			]
		"ship_departed_docked":
			var sh_lbl: String = subj if not subj.is_empty() else "tàu ngoài Quân Cảng"
			return [
				"Lúc nãy nhìn qua cửa sổ thấy %s cơ động ngoài cầu cảng đẹp mắt lắm." % sh_lbl,
				"Chúc anh em thủy thủ hải trình thuận lợi, hoàn thành xuất sắc chuyến trực biển.",
			]
		"live_fire_exercise":
			var ex_lbl: String = subj if not subj.is_empty() else "buổi diễn tập ngoài khơi"
			if is_school:
				return [
					"Ngoài biển xa các chú bộ đội đang tổ chức %s để luyện tập bảo vệ đảo đấy." % ex_lbl,
					"Tụi mình cứ ngồi trong lớp học bài thật ngoan nhé!",
				]
			return [
				"Đợt %s ngoài khơi hôm nay hiệp đồng chặt chẽ, uy lực thật sự!" % ex_lbl,
				"Quân mình rèn luyện tinh nhuệ thế này thì vùng biển đảo lúc nào cũng vững chắc.",
			]
		"ambulance_emergency":
			var amb_lbl: String = subj if not subj.is_empty() else "Xe cấp cứu 115"
			return [
				"Vừa nghe tiếng %s xuất kích ngoài đường, mong người bệnh được cấp cứu kịp thời." % amb_lbl,
				"Các y bác sĩ Bệnh viện Quân Dân Y tay nghề vững lắm, chắc chắn sẽ xử lý ổn thỏa.",
			]
		"storm":
			var st_lbl: String = subj if not subj.is_empty() else "đợt gió bão ngoài biển"
			return [
				"Ngoài trời vừa qua %s, ngồi trong phòng kín gió uống chén trà nóng yên tâm hẳn." % st_lbl,
				"Cửa sổ với mái nhà trên đảo gia cố chắc chắn cả rồi, không phải lo đâu.",
			]
		"rainbow":
			var rb_lbl: String = subj if not subj.is_empty() else "cầu vồng bảy sắc"
			return [
				"Vừa nãy ngoài trời hiện %s đẹp quá, nhìn qua cửa sổ rõ mồn một luôn!" % rb_lbl,
				"Cầu vồng sau mưa báo hiệu biển sắp lặng, thời tiết đẹp trở lại rồi.",
			]
		"c295_arrival":
			var c_lbl: String = subj if not subj.is_empty() else "chuyến bay C-295M"
			return [
				"Vừa nghe tiếng %s hạ cánh xuống sân bay rồi, chắc lát nữa có thư báo đất liền về!" % c_lbl,
				"Có chuyến bay tiếp tế đều đặn thế này, sinh hoạt ngoài đảo đủ đầy như đất liền.",
			]
		"bang_vuong_bloom":
			return [
				"Ngoài sân hoa Bàng Vuông đêm nay nở thơm dịu bay vào tận trong phòng luôn.",
				"Hương hoa Bàng Vuông Trường Sa dịu nhẹ thế này ngồi thưởng trà thật thư thái.",
			]
		"dog_walk_seen":
			return [
				"Lúc nãy thấy chú chó Phú Quốc Vàng chạy qua ngoài sân vẫy đuôi đáng yêu lắm.",
				"Chú Vàng khôn lắm, lúc nào cũng quấn quýt chào hỏi mọi người trên đảo.",
			]
		_:
			var g_lbl: String = subj if not subj.is_empty() else "tin mới trên đảo"
			if is_home:
				return [
					"Nghe nói ngoài đảo vừa có %s, bà con ai cũng vui vẻ nhắc tới." % g_lbl,
					"Ngồi uống chén nước trà kể chuyện đảo xa nghe ấm cúng hẳn lên.",
				]
			return [
				"Tôi vừa nghe anh em nhắc tới %s ngoài kia, tinh thần mọi người phấn khởi lắm." % g_lbl,
				"Tốt quá, công việc trong phòng mình cũng xong gọn gàng rồi.",
			]


static func pick_indoor_seated_chat(
	building_id: String,
	time_period: String,
	group_a: String = "",
	group_b: String = "",
	rumor_tag: String = "",
	rumor_subject: String = "",
	seed_val: int = 0
) -> Array[String]:
	var bid: String = building_id.strip_edges().to_lower()
	var norm_period: String = time_period.strip_edges().to_lower()
	var is_night: bool = (norm_period == "evening" or norm_period == "night")
	var clean_rumor: String = rumor_tag.strip_edges()
	if not clean_rumor.is_empty():
		return _pick_indoor_rumor_2voice(bid, clean_rumor, rumor_subject)

	var mix_seed: int = absi(seed_val + _det_hash(bid + "|" + group_a + "|" + group_b))
	var alt: bool = (mix_seed % 2) == 1

	if bid == "hq_command" or bid == "commander_office" or bid == "radar_ops" or bid == "aewc_bunker" or bid == "uav_ops":
		if is_night:
			return [
				"Ca trực đêm nay các bảng thông số tác chiến đều ổn định 100%, tín hiệu liên lạc rất rõ.",
				"Để tôi rà lại sổ trực ban lần nữa rồi pha ấm trà nóng cho anh em giữ tỉnh táo.",
			]
		if alt:
			return [
				"Bản đồ hiệp đồng các tàu và trận địa hôm nay đã đồng bộ đầy đủ lên màn hình lớn rồi.",
				"Chuẩn rồi, lát nữa họp giao ban báo cáo Thủ trưởng sẽ rất gọn gàng, mạch lạc.",
			]
		return [
			"Các công điện từ Bộ Tư lệnh Vùng 4 và Nhà Giàn DK1/15 đã được cập nhật vào sổ trực.",
			"Tuyệt vời, mọi đầu mối liên lạc thông suốt thế này chỉ huy rất chủ động.",
		]

	if bid == "guest_house":
		if is_night:
			return [
				"Phòng ốc Nhà Khách Thủ Đô thoáng mát, đêm nghe tiếng sóng rì rào ngoài xa dễ chịu quá.",
				"Đúng vậy, sáng mai đoàn mình dậy sớm uống trà rồi đi thăm các đơn vị trên đảo tiếp nhé.",
			]
		if alt:
			return [
				"Chuyến ra thăm Trường Sa lần này được tiếp đón chu đáo như ở chính ngôi nhà mình vậy.",
				"Để tôi ghi nốt mấy dòng cảm tưởng vào sổ lưu niệm trước khi ra Cột Mốc Chủ Quyền.",
			]
		return [
			"Chén trà nóng ở phòng khách thơm quá, ngồi nghỉ chân nghe kể chuyện đảo xa thật ấm lòng.",
			"Lát nữa đoàn mình ghé thăm trường học với bệnh xá tặng thêm sách vở cho các cháu nhé.",
		]

	if bid == "medical_clinic":
		if is_night:
			return [
				"Ca trực đêm Bệnh viện Quân Dân Y mọi giường bệnh đều yên ổn, thiết bị cấp cứu sẵn sàng.",
				"Tốt rồi, mình kiểm tra lại bộ đàm kênh cứu hộ biển để hễ có tin gọi là phản ứng ngay.",
			]
		if alt:
			return [
				"Hồ sơ khám sức khỏe định kỳ của bà con thị trấn và chiến sĩ hôm nay đều rất khả quan.",
				"Nhớ sắp xếp lại tủ thuốc dự phòng và vật tư y tế cho gọn gàng trước giờ đổi ca nhé.",
			]
		return [
			"Máy siêu âm với bộ dụng cụ sơ cứu trên xe 115 vừa kiểm chuẩn xong, hoạt động êm ru.",
			"Yên tâm rồi, quân dân đảo với ngư dân ngoài khơi có chỗ dựa y tế vững chắc.",
		]

	if bid == "school":
		if is_night:
			return [
				"Lớp học buổi tối sắp xếp bàn ghế ngay ngắn, bảng đen lau sạch sẵn cho ngày mai rồi.",
				"Các em học sinh trên đảo chăm ngoan lắm, ngày nào lên lớp cũng hào hứng phát biểu.",
			]
		if alt:
			return [
				"Hôm nay bài học về quần đảo Trường Sa hay quá, lát mình cùng ôn lại bản đồ nhé!",
				"Ừ, mình vẽ xong bức tranh ngọn Hải Đăng với tàu Hải quân rồi, đẹp lắm đấy!",
			]
		return [
			"Ngồi ngay ngắn mở vở ghi chép cẩn thận nha, tiết này có nhiều kiến thức thú vị lắm.",
			"Dạ vâng, tụi em làm xong bài tập về nhà đầy đủ cả rồi ạ!",
		]

	if bid == "marine_barracks":
		if is_night:
			return [
				"Nội vụ trong phòng gọn gàng vuông vức rồi, trước giờ ngủ tranh thủ viết vài dòng thư về nhà.",
				"Gửi lời hỏi thăm gia đình nhé, ngủ sớm mai còn dậy tập thể dục chạy vòng đường băng.",
			]
		if alt:
			return [
				"Hôm nay bài tập vượt vật cản cả tiểu đội đều đạt thời gian tốt hơn tuần trước đấy.",
				"Nghỉ tay uống nước chè xanh rồi kiểm tra lại quân trang cho buổi huấn luyện chiều nay.",
			]
		return [
			"Ngồi nghỉ trong doanh trại mát hẳn, lau sạch mồ hôi rồi cùng đọc báo Hải quân mới ra nhé.",
			"Tờ báo mới có bài viết về Lữ 147 với đảo mình đấy, đọc thấy phấn khởi thật!",
		]

	if bid == "uav_barracks":
		if is_night:
			return [
				"Bộ pin dự phòng và bộ điều khiển UAV đã sạc đầy 100%, sẵn sàng cho ca trinh sát sáng mai.",
				"Kiểm tra nhật ký bay xong hết rồi, nghỉ ngơi sớm giữ mắt tinh cho ca trực tới nhé.",
			]
		return [
			"Dữ liệu đường bay trinh sát biển hôm nay nét căng, gió trên cao ổn định nên máy bay giữ hướng tốt.",
			"Tổ kỹ thuật mình bảo trì kỹ từng cánh quạt thế này nên chuyến bay nào cũng an toàn tuyệt đối.",
		]

	if bid == "commander_home":
		if is_night:
			return [
				"Buổi tối cả nhà quây quần uống trà sen ngắm đèn Quân Cảng qua cửa sổ thật ấm cúng.",
				"Hai con học bài xong sớm rồi, chờ bố nghỉ ngơi một chút cả nhà cùng trò chuyện nhé.",
			]
		if alt:
			return [
				"Gió biển thổi qua cửa sổ phòng khách mát rượi, nhìn ra thấy rõ cả các con tàu ngoài cảng.",
				"Hôm nay nấu nồi canh chua cá biển nóng hổi với đĩa rau vườn nhà, cả nhà ăn ngon miệng lắm.",
			]
		return [
			"Bình hoa đặt trên bàn phòng khách tươi quá, nhà cửa lúc nào cũng ấm áp tiếng cười.",
			"Mọi người cứ ăn cơm ngon, giữ sức khỏe để bố yên tâm lo việc chung ngoài đảo nhé.",
		]

	if bid.begins_with("civilian_house"):
		if is_night:
			return [
				"Tối nay gió mát, cả nhà ăn cơm xong ngồi uống nước trà xem thời sự đất liền thật vui.",
				"Các cháu học bài ngoan rồi đi ngủ sớm, mai lại một ngày mới tràn đầy năng lượng.",
			]
		if alt:
			return [
				"Nước trà vừa pha thơm quá, ngồi nghỉ tay chút rồi chiều ra vườn hái rau nấu canh nhé.",
				"Rau cải tuần này xanh non, thêm mấy con cá tươi bà con ngư dân mới mang vào là hết ý.",
			]
		return [
			"Nhà cửa trên đảo khang trang, điện mặt trời với nước ngọt RO đầy đủ quanh năm thật mừng.",
			"Quân dân hòa thuận giúp đỡ nhau từng chút một, sống ở Trường Sa thấy ấm tình lắm.",
		]

	if bid == "submarine_interior":
		if is_night:
			return [
				"Trong khoang tàu ngầm Kilo 636 yên tĩnh tuyệt đối, các chỉ số ắc-quy và không khí chuẩn 100%.",
				"Kíp trực đêm giữ kỷ luật im lặng hoàn hảo, sẵn sàng thực hiện mệnh lệnh bất cứ lúc nào.",
			]
		return [
			"Ngồi khoang chỉ huy kiểm tra biểu đồ thủy âm thấy vùng biển quanh đảo rất rõ nét.",
			"Các van lặn và hệ thống cân bằng tàu vừa kiểm tra lại xong, hoạt động chính xác tuyệt đối.",
		]

	if bid == "hq179_interior":
		if is_night:
			return [
				"Trong khoang Kỳ hạm HQ-179 đèn trực sáng rõ, bảng trạng thái 48 ống VLS đều báo xanh.",
				"Phòng máy CODAG chạy kiểm tra êm mượt, kíp trực đêm luôn duy trì chế độ sẵn sàng cao nhất.",
			]
		return [
			"Bốn bàn điều khiển radar Poliment AESA trong phòng CIC đang đồng bộ mượt với Sở Chỉ Huy đảo.",
			"Kíp trực vũ khí và cơ điện phối hợp nhịp nhàng lắm, chỉ cần có lệnh là triển khai ngay.",
		]

	if bid == "oil_gas_hq":
		if is_night:
			return [
				"Màn hình SCADA ca đêm hiển thị lưu lượng 6 giếng Đại Hùng-TS và mức tàu kho FSO rất ổn định.",
				"Kỹ sư ngoài giàn vừa báo an toàn HSE 100%, mình ghi nhận đầy đủ vào nhật ký điều hành rồi.",
			]
		return [
			"Dữ liệu địa chất và sản lượng khai thác hôm nay đạt chỉ tiêu cao, đủ cấp bù dầu DO cho toàn đảo.",
			"Lát nữa mình rà lại lịch chạy tàu dịch vụ PSV Trường Sa-09 với trực thăng đổi ca nhé.",
		]

	# Fallback for other interiors (library_hall, logistics_warehouse, air_terminal, mainland_terminal, lighthouse_tower)
	if is_night:
		return [
			"Buổi tối trong phòng yên tĩnh, công việc trực hôm nay đều đã kiểm tra gọn gàng cả rồi.",
			"Làm ngụm nước ấm rồi giữ sức cho ca sau nhé, đêm Trường Sa êm ả thật.",
		]
	return [
		"Công việc trong ngày tiến triển trôi chảy, mọi giấy tờ và trang thiết bị đều ngăn nắp.",
		"Ngồi nghỉ tay uống ngụm trà mát một chút rồi mình tiếp tục công việc nhé.",
	]


static func pick_encourage_reply(
	faction_group: String,
	rapport_tier: int,
	seed_val: int = 0,
	npc_name: String = ""
) -> String:
	var tier: int = clampi(rapport_tier, 0, 3)
	var cg: String = _canon_group(faction_group)
	var clean_name: String = npc_name.strip_edges()
	if clean_name.contains("Thích Minh Tâm"):
		cg = "monk"
	var alt: bool = (absi(seed_val) % 2) == 1

	match cg:
		"hq":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã quan tâm! Ban Tham mưu sẽ duy trì chế độ trực ban và hiệp đồng chính xác từng phút."
				1:
					return "Thủ trưởng động viên làm anh em Sở Chỉ Huy thêm vững tay làm việc. Mọi báo cáo tác chiến đều đã sẵn sàng!"
				2:
					return (
						"Có Thủ trưởng sát sao từng kế hoạch thế này, anh em Sở Chỉ Huy làm việc rất tự tin và ăn ý!"
						if not alt else
						"Cảm ơn Thủ trưởng! Nhờ sự tin tưởng của Thủ trưởng mà công việc điều phối toàn đảo lúc nào cũng thông suốt."
					)
				_:
					return "Thủ trưởng cứ yên tâm giao phó! Kề vai sát cánh cùng Thủ trưởng giữ vững Trường Sa là niềm vinh dự lớn nhất của chúng tôi."
		"hq179":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã ghé thăm! Kíp tàu Kỳ hạm HQ-179 luôn sẵn sàng xuất kích bảo vệ chủ quyền."
				1:
					return "Được Thủ trưởng động viên, toàn thể thủy thủ HQ-179 thêm khí thế, máy móc và vũ khí luôn báo xanh 100%!"
				2:
					return "Nghe lời thăm hỏi của Thủ trưởng mà anh em HQ-179 ấm lòng lắm! Dù sóng cấp 12 chúng tôi vẫn giữ vững tay lái."
				_:
					return "Kíp Kỳ hạm HQ-179 luôn coi Thủ trưởng như người anh cả trên biển. Bất cứ hải trình nào, tàu cũng sẵn sàng ra khơi cùng Thủ trưởng!"
		"coast_guard":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã động viên! Lực lượng Cảnh sát biển luôn kiên quyết thực thi pháp luật và bảo vệ ngư dân."
				1:
					return "Anh em tàu CSB rất phấn khởi khi Thủ trưởng ghé thăm! Cứ có tín hiệu cứu hộ là tàu lên đường ngay."
				2:
					return "Lời động viên của Thủ trưởng tiếp thêm sức mạnh lớn cho kíp tàu chúng tôi mỗi lần vượt sóng gió cứu nạn ngoài khơi!"
				_:
					return "Được Thủ trưởng tin yêu như anh em ruột thịt thế này, cả kíp CSB nguyện dốc trọn tâm huyết giữ bình yên ngư trường Trường Sa!"
		"sub_crew":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng quan tâm! Thủy thủ đoàn Kilo 636 HQ-182 luôn giữ kỷ luật thép và sẵn sàng lặn sâu làm nhiệm vụ."
				1:
					return "Thủ trưởng thăm hỏi làm anh em tàu ngầm phấn chấn hẳn lên! Mọi hệ thống thủy âm và động lực đều đạt trạng thái hoàn hảo."
				2:
					return "Hoạt động thầm lặng dưới lòng biển sâu nhưng luôn có Thủ trưởng dõi theo động viên, anh em Kilo 636 vững tin tuyệt đối!"
				_:
					return "Với thủy thủ đoàn Kilo 636, sự gắn bó của Thủ trưởng là nguồn sức mạnh quý giá nhất giữa trùng khơi sâu thẳm!"
		"aviation":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng! Phi đội Không quân Trường Sa luôn duy trì trạng thái sẵn sàng cất cánh làm chủ bầu trời."
				1:
					return "Lời động viên của Thủ trưởng giúp tổ bay thêm tỉnh táo và quyết tâm trong từng chuyến tuần tra ADIZ và tiếp tế!"
				2:
					return "Mỗi lần cất cánh nhìn xuống đảo thấy Thủ trưởng dõi theo, anh em phi công chúng tôi đều bay vững tay hơn bội phần!"
				_:
					return "Thủ trưởng yên tâm! Bầu trời Trường Sa có anh em phi đội chúng tôi kề vai sát cánh bảo vệ, mọi chuyến bay sẽ luôn an toàn thắng lợi!"
		"marine":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã thăm hỏi! Chiến sĩ Lữ đoàn HQĐB 147 luôn sẵn sàng nhận và hoàn thành mọi nhiệm vụ."
				1:
					return "Được Thủ trưởng trực tiếp động viên, cả trung đội huấn luyện hăng say hẳn lên, mồ hôi thao trường hóa thành sức mạnh!"
				2:
					return "Anh em Lữ 147 ai cũng quý tác phong gần gũi của Thủ trưởng! Có lệnh cơ động là chúng tôi có mặt ngay lập tức."
				_:
					return "Thủ trưởng lúc nào cũng thương chiến sĩ như con em trong nhà! Lữ đoàn 147 quyết tâm bảo vệ từng tấc đất đảo Trường Sa!"
		"radar":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng! Trạm Radar luôn duy trì mắt thần quét 24/24, không để sót bất kỳ mục tiêu nào."
				1:
					return "Thủ trưởng ghé thăm làm kíp trực radar tỉnh táo và vui lắm! Màn hình theo dõi vùng trời biển đang sạch nét 100%."
				2:
					return "Dù trực đêm khuya hay nắng gắt, nghe lời hỏi thăm chân tình của Thủ trưởng là anh em trạm radar quên hết mệt nhọc!"
				_:
					return "Đài mắt thần Trường Sa luôn đồng hành sát cánh cùng Thủ trưởng! Cảm ơn Thủ trưởng đã luôn thấu hiểu và chăm lo cho anh em."
		"uav":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng! Tiểu đoàn UAV luôn giữ sẵn sàng trinh sát tầm xa, truyền hình ảnh rõ nét về Sở Chỉ Huy."
				1:
					return "Được Thủ trưởng động viên, tổ kỹ thuật và điều khiển UAV càng thêm quyết tâm làm chủ khí tài công nghệ cao!"
				2:
					return "Nhờ sự tin tưởng của Thủ trưởng, anh em UAV tự tin mở rộng các tuyến bay giám sát an toàn tuyệt đối ngoài khơi!"
				_:
					return "Thủ trưởng luôn động viên đúng lúc nhất! Toàn Tiểu đoàn UAV coi đây là động lực để hoàn thành xuất sắc mọi chuyến bay."
		"medical":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã quan tâm! Bệnh viện Quân Dân Y luôn trực 24/7 chăm lo sức khỏe quân dân và ngư dân."
				1:
					return "Thủ trưởng ghé thăm hỏi làm đội ngũ y bác sĩ chúng tôi vui lắm! Thuốc men và trang thiết bị cấp cứu đều sẵn sàng."
				2:
					return "Thủ trưởng luôn đặt sức khỏe bộ đội và bà con lên hàng đầu, điều đó tiếp thêm rất nhiều nhiệt huyết cho y bác sĩ đảo xa!"
				_:
					return "Tình cảm ấm áp của Thủ trưởng là liều thuốc tinh thần quý nhất với đội ngũ Quân Dân Y! Chúng tôi luôn hết lòng vì cả đảo."
		"guard":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng! Đội Vệ binh luôn giữ nghiêm tác phong, bảo đảm an ninh an toàn tuyệt đối từng vị trí gác."
				1:
					return "Được Thủ trưởng hỏi thăm giữa ca gác, anh em vệ binh thấy mát lòng và đứng gác càng thêm vững chãi!"
				2:
					return "Thủ trưởng nhớ thăm anh em ở từng chốt gác nắng gió thế này khiến chiến sĩ vệ binh ai cũng xúc động và tự hào!"
				_:
					return "Thủ trưởng cứ yên tâm công tác! Còn anh em vệ binh chúng tôi ở đây thì cổng đảo và Cột Mốc Chủ Quyền luôn trang nghiêm vững chắc."
		"fisherman":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã hỏi thăm bà con ngư dân! Ra Trường Sa được hỗ trợ nước ngọt và tránh trú bão, chúng tôi quý lắm."
				1:
					return "Nghe Thủ trưởng động viên mà ngư dân mình ấm dạ quá! Chuyến biển này nhất định vươn khơi đánh bắt thắng lợi."
				2:
					return "Thủ trưởng gần gũi với bà con ngư dân thật sự! Mỗi lần tàu về Âu Tàu gặp Thủ trưởng là thấy như về tới nhà mình."
				_:
					return "Thủ trưởng ơi, với anh em thuyền cá chúng tôi, Thủ trưởng như người thân ruột thịt giữa biển khơi! Cảm ơn đảo mình nhiều lắm!"
		"oil_gas":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã quan tâm! Đội ngũ kỹ sư Dầu khí Biển Đông luôn đặt an toàn HSE và ổn định sản lượng lên hàng đầu."
				1:
					return "Thủ trưởng động viên làm anh em kỹ sư bờ và ngoài Giàn Đại Hùng-TS thêm hào hứng, bảo đảm nguồn dầu DO liên tục cho đảo!"
				2:
					return "Sự phối hợp chặt chẽ và tin cậy của Thủ trưởng giúp cụm dầu khí ngoài khơi vận hành an toàn, hiệu quả vượt mong đợi!"
				_:
					return "Anh em dầu khí rất trân quý tình cảm gắn bó của Thủ trưởng! Chúng tôi sẽ luôn sát cánh giữ vững nguồn năng lượng cho Trường Sa."
		"school", "child":
			if cg != "child" and clean_name.begins_with("Thầy "):
				match tier:
					0:
						return "Cảm ơn Thủ trưởng đã quan tâm động viên! Thầy trò trường Trường Sa luôn nỗ lực dạy tốt, học tốt để xứng đáng với niềm tin của quân và dân trên đảo!"
					1:
						return "Được Thủ trưởng ghé thăm động viên, thầy trò khối lớp chúng tôi ai cũng phấn khởi và hăng hái thi đua dạy tốt học tốt hơn ạ!"
					2:
						return "Thủ trưởng lúc nào cũng thương yêu quan tâm tới mái trường giữa biển khơi, thầy trò chúng tôi thấy ấm áp và tự hào vô cùng!"
					_:
						return "Với thầy trò Trường Sa, Thủ trưởng như người anh cả luôn che chở cho thế hệ tương lai trên đảo! Thầy trò chúng tôi cảm ơn Thủ trưởng nhiều lắm!"
			elif cg != "child" and clean_name.begins_with("Cô "):
				match tier:
					0:
						return "Em cảm ơn Thủ trưởng ạ! Cô trò Trường Tiểu - Trung Học Trường Sa sẽ cố gắng dạy tốt, học thật chăm ngoan!"
					1:
						return "Được Thủ trưởng ghé thăm động viên, cô trò lớp học ai cũng vui tươi và hăng hái thi đua học giỏi hơn ạ!"
					2:
						return "Thủ trưởng lúc nào cũng thương yêu quan tâm tới các em nhỏ trên đảo, cô trò chúng em thấy ấm áp vô cùng!"
					_:
						return "Với cô trò Trường Sa, Thủ trưởng như người cha hiền luôn che chở cho mái trường giữa biển khơi! Cô trò chúng em cảm ơn Thủ trưởng nhiều lắm!"
			else:
				match tier:
					0:
						return "Cháu cảm ơn Thủ trưởng ạ! Chúng cháu hứa sẽ chăm ngoan học giỏi để sau này góp sức xây dựng Trường Sa!"
					1:
						return "Được chú Thủ trưởng ghé thăm động viên, cháu và các bạn trong lớp vui lắm, chúng cháu sẽ thi đua giành nhiều điểm 10 ạ!"
					2:
						return "Chú Thủ trưởng lúc nào cũng quan tâm thương yêu học sinh trên đảo, cháu quý chú và các chú bộ đội nhiều lắm ạ!"
					_:
						return "Với chúng cháu, chú Thủ trưởng như người thân trong nhà luôn che chở cho đảo mình! Cháu cảm ơn chú Thủ trưởng nhiều lắm ạ!"
		"visitor":
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã dành thời gian thăm hỏi đoàn công tác! Không khí trên đảo thật trang nghiêm và thân thiện."
				1:
					return "Sự đón tiếp chu đáo của Thủ trưởng và quân dân Trường Sa để lại ấn tượng sâu sắc trong lòng cả đoàn công tác!"
				2:
					return "Trò chuyện cùng Thủ trưởng giúp chúng tôi hiểu sâu hơn bao hy sinh thầm lặng của quân dân đảo xa, thật đáng trân trọng!"
				_:
					return "Cảm ơn tình cảm nồng hậu như người nhà của Thủ trưởng! Về đất liền chúng tôi nhất định sẽ lan tỏa trọn vẹn hình ảnh đẹp về Trường Sa."
		"monk":
			match tier:
				0:
					return "A Di Đà Phật, cảm ơn Thủ trưởng đã ghé thăm chùa! Chúc Thủ trưởng thân tâm an lạc, hoàn thành tốt trọng trách."
				1:
					return "Tấm lòng vì dân vì nước của Thủ trưởng thật đáng quý! Nguyện cầu biển trời Trường Sa mãi bình an, mưa thuận gió hòa."
				2:
					return "Mỗi lần Thủ trưởng ghé thăm trò chuyện đều mang lại sự ấm áp cho cửa chùa. Chúc Thủ trưởng và gia đình luôn mạnh khỏe, bình yên."
				_:
					return "Nhân duyên gặp gỡ giữa trùng khơi thật sâu nặng. Chúc Đại tá Quốc Thông mãi giữ vững tâm sáng, che chở bình yên cho quân dân Trường Sa."
		"commander_family":
			match tier:
				0:
					return "Anh Quốc Thông bận việc đảo cả ngày rồi, nhớ giữ gìn sức khỏe và ăn uống đúng bữa nhé!"
				1:
					return "Cả nhà mình luôn tự hào về anh! Lúc nào rảnh nhớ về sớm ăn bữa cơm nóng cùng vợ con nhé."
				2:
					return "Nghe anh hỏi thăm là mọi mệt mỏi tan biến hết! Hai con lúc nào cũng nhắc bố và tự hào kể về bố với các bạn đấy."
				_:
					return (
						"Có anh ở bên làm chỗ dựa vững chắc thế này, dẫu ở đảo xa cả nhà mình vẫn thấy hạnh phúc trọn vẹn nhất!"
						if not alt else
						"Cảm ơn anh lúc nào cũng thương yêu chăm chút cho gia đình dù công việc bộn bề! Cả nhà mãi yêu và đồng hành cùng anh!"
					)
		_:
			match tier:
				0:
					return "Cảm ơn Thủ trưởng đã hỏi thăm bà con! Cuộc sống ở Thị trấn Trường Sa hôm nay yên bình và đầy đủ lắm ạ."
				1:
					return "Thủ trưởng bận rộn mà vẫn ghé động viên từng nhà, bà con thị trấn ai nấy đều phấn khởi lắm!"
				2:
					return (
						"Ở Trường Sa có Thủ trưởng gần dân, hiểu dân thế này nên bà con yên tâm gắn bó xây dựng đảo xanh sạch đẹp!"
						if not alt else
						"Nghe lời thăm hỏi ấm áp của Thủ trưởng là bà con thấy vui cả ngày! Chúc Thủ trưởng luôn thật nhiều sức khỏe."
					)
				_:
					return "Thủ trưởng ơi, bà con thị trấn coi Thủ trưởng như người thân ruột thịt trong gia đình rồi! Quân dân đảo mình mãi một lòng!"


static func format_rumor_report_for_commander(mem: Dictionary) -> String:
	if mem.is_empty():
		return ""
	var tag: String = str(mem.get("tag", "")).strip_edges().to_lower()
	if tag.is_empty():
		return ""
	var subj: String = str(mem.get("subject", "")).strip_edges()
	var hop: int = int(mem.get("hop", 0))
	var src: String = str(mem.get("source_hint", "")).strip_edges()
	if src.is_empty():
		src = "anh em trên đảo"

	var body: String = ""
	match tag:
		"sar_rescue_success":
			var s_lbl: String = subj if not subj.is_empty() else "lực lượng cứu hộ Trường Sa"
			body = "%s vừa hoàn thành xuất sắc chuyến cứu nạn trên biển, đưa bà con vào bờ an toàn!" % s_lbl
		"hq_meeting_concluded":
			var m_lbl: String = subj if not subj.is_empty() else "cuộc họp tại Sở Chỉ Huy"
			body = "%s vừa kết thúc rất thành công, tinh thần anh em các đơn vị phấn khởi lắm!" % m_lbl
		"delegation_arrived":
			var d_lbl: String = subj if not subj.is_empty() else "Đoàn Công tác Đất liền"
			body = "%s vừa cập đảo thăm quân dân, mang theo rất nhiều tình cảm từ đất liền!" % d_lbl
		"promotion_celebrated":
			var p_lbl: String = subj if not subj.is_empty() else "một đồng chí trên đảo"
			body = "%s vừa được thăng quân hàm mới, anh em ai cũng tới bắt tay chúc mừng rộn ràng!" % p_lbl
		"ship_departed_docked":
			var sh_lbl: String = subj if not subj.is_empty() else "tàu ngoài Quân Cảng"
			body = "%s vừa cơ động rời cập cầu cảng rất đẹp mắt và chuẩn xác!" % sh_lbl
		"live_fire_exercise":
			var ex_lbl: String = subj if not subj.is_empty() else "đợt diễn tập bắn đạn thật ngoài khơi"
			body = "%s diễn ra cực kỳ uy lực, hiệp đồng các lực lượng nhịp nhàng lắm!" % ex_lbl
		"ambulance_emergency":
			var amb_lbl: String = subj if not subj.is_empty() else "Xe cấp cứu 115"
			body = "%s vừa bật còi ưu tiên xuất kích làm nhiệm vụ khẩn cấp!" % amb_lbl
		"weekend_leisure":
			var wk_lbl: String = subj if not subj.is_empty() else "bà con và chiến sĩ thư giãn cuối tuần"
			body = "%s bên bờ kè và sân thể thao rộn rã tiếng cười, không khí vui tươi lắm!" % wk_lbl
		"sunset_golden":
			var sun_lbl: String = subj if not subj.is_empty() else "cảnh hoàng hôn vàng rực trên mặt biển"
			body = "%s hôm nay đẹp tuyệt vời, nhiều anh em dừng lại ngắm mãi!" % sun_lbl
		"bang_vuong_bloom":
			var bv_lbl: String = subj if not subj.is_empty() else "hoa Bàng Vuông đêm"
			body = "%s nở bung trắng muốt, tỏa hương thơm dịu khắp lối đi!" % bv_lbl
		"dog_walk_seen":
			var dog_lbl: String = subj if not subj.is_empty() else "chú chó Phú Quốc Vàng"
			body = "%s chạy lon ton vẫy đuôi chào mọi người quanh sân nhìn đáng yêu lắm!" % dog_lbl
		"combat_alert":
			var al_lbl: String = subj if not subj.is_empty() else "đợt báo động sẵn sàng chiến đấu toàn đảo"
			body = "%s vừa rồi toàn thể đơn vị cơ động vào vị trí rất nhanh và nghiêm túc!" % al_lbl
		"storm":
			var st_lbl: String = subj if not subj.is_empty() else "đợt gió bão mạnh ngoài khơi"
			body = "%s tuy gió rít dữ dội nhưng toàn đảo và Âu Tàu đều đứng vững an toàn!" % st_lbl
		"rainbow":
			var rb_lbl: String = subj if not subj.is_empty() else "cầu vồng bảy sắc rực rỡ"
			body = "%s vừa hiện lên vắt ngang bầu trời Trường Sa sau cơn mưa, đẹp lắm!" % rb_lbl
		"missile_launch":
			var ms_lbl: String = subj if not subj.is_empty() else "loạt phóng tên lửa huấn luyện"
			body = "%s vút lên trời cao đầy uy lực khiến ai đứng xem cũng vô cùng tự hào!" % ms_lbl
		"photo_taken":
			var ph_lbl: String = subj if not subj.is_empty() else "khung cảnh đẹp của đảo vừa được chụp lại"
			body = "%s lên hình chắc chắn sẽ là kỷ niệm tuyệt đẹp của Trường Sa!" % ph_lbl
		"c295_arrival":
			var c_lbl: String = subj if not subj.is_empty() else "máy bay vận tải C-295M"
			body = "%s vừa hạ cánh êm ái xuống đường băng 09/27 mang hàng tiếp tế từ đất liền ra!" % c_lbl
		"volleyball":
			var vb_lbl: String = subj if not subj.is_empty() else "trận bóng chuyền 3v3 khu Tây"
			body = "%s diễn ra cực kỳ sôi nổi, tiếng cổ vũ vang cả khu thị trấn!" % vb_lbl
		_:
			var g_lbl: String = subj if not subj.is_empty() else "sự kiện mới trên đảo"
			body = "%s vừa diễn ra khiến mọi người quanh đây bàn luận rất sôi nổi!" % g_lbl

	if hop <= 0:
		return "Thủ trưởng ơi, tôi vừa tận mắt thấy %s" % body
	return "Tôi vừa nghe %s kể lại %s" % [src, body]
