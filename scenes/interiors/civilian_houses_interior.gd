extends Node3D
class_name CivilianHousesInterior

## V7.9.2 Wave 2 — Bright Cozy Walkable Civilian Interiors for "Trường Sa: Thủ Trưởng Đảo" (Godot 4.7.2 Metal iOS 30/60 FPS)
## Supports 12 configurable building variants via configure_variant(building_id):
##   - "guest_house"         : Legacy fallback (v12.0.0 uses dedicated 2-story GuestHouseInterior.tscn)
##   - "civilian_house_1..11": 11 distinct bright tropical Vietnamese family homes (11m x 9m x 3.4m)
##
## Features:
##   - Bright airy sunlit ambient (0.64 neutral-white) + warm-white LED ceiling lights + unshadowed soft fill (Metal 30/60 FPS)
##   - 11 unique clean pastel wall palettes & alternating architectural layouts for every island household
##   - Sunlit ocean-view coastal windows with pastel cream/sky-blue curtains + luminous sky-blue daylight glass frames
##   - Cozy lived-in family life: bright fabric sofa set, tropical fruit platter & porcelain teapot, modern coastal VTV1 TV,
##     gently oscillating standing fan, lush potted houseplants, family bookcase, warm framed family photos & kids' toy/drawing corner!
##   - Compact tasteful wall-mounted light-wood ancestral shelf ONLY in elder-family homes (#3, #5, #8, #11), ZERO dark altars or red embers!
##
## Shared Interior Room Contract:
##   get_building_id(), get_building_name(), configure_variant(id),
##   get_spawn_transform(), get_activity_slots(), get_interactables(),
##   trigger_room_interact(action_id).

const DEFAULT_VARIANT: String = "guest_house"
const TV_VIEW_W: int = 256
const TV_VIEW_H: int = 160
const TV_REFRESH_INTERVAL: float = 1.0 # 1 Hz pure CPU ImageTexture broadcast (0 SubViewport -> -13 MB VRAM!)

const TV_TICKER_LINES: Array[String] = [
	"THỜI SỰ VTV1 · TRƯỜNG SA VỮNG CHẮC",
	"TÀU HQ-571 CẬP CẢNG ĐẤT LIỀN AN TOÀN",
	"QUÂN DÂN TRÊN ĐẢO ĐOÀN KẾT, PHẤN KHỞI",
	"VƯƠN KHƠI BÁM BIỂN GIỮ VỮNG CHỦ QUYỀN",
]

const TV_VN_LOWER_TO_UPPER: Dictionary = {
	"a": "A", "b": "B", "c": "C", "d": "D", "e": "E", "f": "F", "g": "G", "h": "H", "i": "I",
	"j": "J", "k": "K", "l": "L", "m": "M", "n": "N", "o": "O", "p": "P", "q": "Q", "r": "R",
	"s": "S", "t": "T", "u": "U", "v": "V", "w": "W", "x": "X", "y": "Y", "z": "Z",
	"á": "Á", "à": "À", "ả": "Ả", "ã": "Ã", "ạ": "Ạ",
	"ă": "Ă", "ắ": "Ắ", "ằ": "Ằ", "ẳ": "Ẳ", "ẵ": "Ẵ", "ặ": "Ặ",
	"â": "Â", "ấ": "Ấ", "ầ": "Ầ", "ẩ": "Ẩ", "ẫ": "Ẫ", "ậ": "Ậ",
	"đ": "Đ",
	"é": "É", "è": "È", "ẻ": "Ẻ", "ẽ": "Ẽ", "ẹ": "Ẹ",
	"ê": "Ê", "ế": "Ế", "ề": "Ề", "ể": "Ể", "ễ": "Ễ", "ệ": "Ệ",
	"í": "Í", "ì": "Ì", "ỉ": "Ỉ", "ĩ": "Ĩ", "ị": "Ị",
	"ó": "Ó", "ò": "Ò", "ỏ": "Ỏ", "õ": "Õ", "ọ": "Ọ",
	"ô": "Ô", "ố": "Ố", "ồ": "Ồ", "ổ": "Ổ", "ỗ": "Ỗ", "ộ": "Ộ",
	"ơ": "Ơ", "ớ": "Ớ", "ờ": "Ờ", "ở": "Ở", "ỡ": "Ỡ", "ợ": "Ợ",
	"ú": "Ú", "ù": "Ù", "ủ": "Ủ", "ũ": "Ũ", "ụ": "Ụ",
	"ư": "Ư", "ứ": "Ứ", "ừ": "Ừ", "ử": "Ử", "ữ": "Ữ", "ự": "Ự",
	"ý": "Ý", "ỳ": "Ỳ", "ỷ": "Ỷ", "ỹ": "Ỹ", "ỵ": "Ỵ",
}

const TV_VN_DECOMP: Dictionary = {
	"Á": ["A", 0, 1], "À": ["A", 0, 2], "Ả": ["A", 0, 3], "Ã": ["A", 0, 4], "Ạ": ["A", 0, 5],
	"Ă": ["A", 3, 0], "Ắ": ["A", 3, 1], "Ằ": ["A", 3, 2], "Ẳ": ["A", 3, 3], "Ẵ": ["A", 3, 4], "Ặ": ["A", 3, 5],
	"Â": ["A", 2, 0], "Ấ": ["A", 2, 1], "Ầ": ["A", 2, 2], "Ẩ": ["A", 2, 3], "Ẫ": ["A", 2, 4], "Ậ": ["A", 2, 5],
	"Đ": ["D", 1, 0],
	"É": ["E", 0, 1], "È": ["E", 0, 2], "Ẻ": ["E", 0, 3], "Ẽ": ["E", 0, 4], "Ẹ": ["E", 0, 5],
	"Ê": ["E", 2, 0], "Ế": ["E", 2, 1], "Ề": ["E", 2, 2], "Ể": ["E", 2, 3], "Ễ": ["E", 2, 4], "Ệ": ["E", 2, 5],
	"Í": ["I", 0, 1], "Ì": ["I", 0, 2], "Ỉ": ["I", 0, 3], "Ĩ": ["I", 0, 4], "Ị": ["I", 0, 5],
	"Ó": ["O", 0, 1], "Ò": ["O", 0, 2], "Ỏ": ["O", 0, 3], "Õ": ["O", 0, 4], "Ọ": ["O", 0, 5],
	"Ô": ["O", 2, 0], "Ố": ["O", 2, 1], "Ồ": ["O", 2, 2], "Ổ": ["O", 2, 3], "Ỗ": ["O", 2, 4], "Ộ": ["O", 2, 5],
	"Ơ": ["O", 4, 0], "Ớ": ["O", 4, 1], "Ờ": ["O", 4, 2], "Ở": ["O", 4, 3], "Ỡ": ["O", 4, 4], "Ợ": ["O", 4, 5],
	"Ú": ["U", 0, 1], "Ù": ["U", 0, 2], "Ủ": ["U", 0, 3], "Ũ": ["U", 0, 4], "Ụ": ["U", 0, 5],
	"Ư": ["U", 4, 0], "Ứ": ["U", 4, 1], "Ừ": ["U", 4, 2], "Ử": ["U", 4, 3], "Ữ": ["U", 4, 4], "Ự": ["U", 4, 5],
	"Ý": ["Y", 0, 1], "Ỳ": ["Y", 0, 2], "Ỷ": ["Y", 0, 3], "Ỹ": ["Y", 0, 4], "Ỵ": ["Y", 0, 5],
}

const TV_FONT_5X7: Dictionary = {
	"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
	"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
	"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
	"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
	"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
	"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
	"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"J": [0x07, 0x02, 0x02, 0x02, 0x12, 0x12, 0x0C],
	"K": [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
	"L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
	"M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
	"N": [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
	"O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
	"Q": [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
	"R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
	"S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
	"T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
	"W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
	"X": [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
	"Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
	"Z": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
	"0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
	"1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"2": [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
	"3": [0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E],
	"4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
	"5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
	"6": [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
	"7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
	"8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
	"9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
	":": [0x00, 0x04, 0x04, 0x00, 0x04, 0x04, 0x00],
	".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
	",": [0x00, 0x00, 0x00, 0x00, 0x04, 0x04, 0x08],
	"-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	"&": [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
	">": [0x10, 0x08, 0x04, 0x02, 0x04, 0x08, 0x10],
	"!": [0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04],
}

const HOUSE_PROFILES: Dictionary = {
	"civilian_house_1": {
		"name": "Nhà Dân Thị Trấn Số 1 (Gia đình Anh Minh)",
		"palette_label": "warm_cream",
		"wall": Color(0.98, 0.95, 0.88),
		"dado": Color(0.91, 0.86, 0.76),
		"floor": Color(0.98, 0.95, 0.90),
		"wood": Color(0.84, 0.68, 0.50),
		"fabric": Color(0.24, 0.58, 0.78),
		"bedspread": Color(0.32, 0.68, 0.82),
		"curtain": Color(0.86, 0.94, 0.99),
		"elder_shelf": false,
		"mirror": 1.0,
		"meal_dish": "cá thu kho tộ, canh chua cá biển, rau muống xào tỏi & cơm trắng dẻo thơm",
		"greeting": "Vợ chồng Anh Minh niềm nở mời Thủ Trưởng ngồi vào mâm cơm ấm cúng giữa biển khơi!",
	},
	"civilian_house_2": {
		"name": "Nhà Dân Thị Trấn Số 2 (Gia đình Chị Lan)",
		"palette_label": "soft_mint_green",
		"wall": Color(0.87, 0.96, 0.90),
		"dado": Color(0.75, 0.90, 0.81),
		"floor": Color(0.96, 0.98, 0.95),
		"wood": Color(0.86, 0.72, 0.54),
		"fabric": Color(0.90, 0.64, 0.24),
		"bedspread": Color(0.34, 0.72, 0.58),
		"curtain": Color(0.97, 0.95, 0.89),
		"elder_shelf": false,
		"mirror": -1.0,
		"meal_dish": "cá hồng hấp gừng, cá kho tộ, dưa giá muối & canh chua cá biển",
		"greeting": "Chị Lan bưng mâm cơm nóng hổi lên bàn, cả nhà rộn ràng hỏi thăm tình hình trực chiến trên đảo!",
	},
	"civilian_house_3": {
		"name": "Nhà Dân Thị Trấn Số 3 (Gia đình Chú Hải)",
		"palette_label": "butter_yellow",
		"wall": Color(0.98, 0.95, 0.79),
		"dado": Color(0.92, 0.87, 0.67),
		"floor": Color(0.98, 0.96, 0.90),
		"wood": Color(0.82, 0.66, 0.48),
		"fabric": Color(0.24, 0.50, 0.76),
		"bedspread": Color(0.30, 0.56, 0.80),
		"curtain": Color(0.85, 0.93, 0.99),
		"elder_shelf": true,
		"mirror": 1.0,
		"meal_dish": "mực nang xào hành cần, cá nục kho tiêu, canh chua & rau cải vườn đảo",
		"greeting": "Chú Hải vừa đi biển về, phấn khởi mời Thủ Trưởng thưởng thức đặc sản tươi ngon của ngư trường Trường Sa!",
	},
	"civilian_house_4": {
		"name": "Nhà Dân Thị Trấn Số 4 (Gia đình Cô Hoa)",
		"palette_label": "pale_coastal_sky",
		"wall": Color(0.85, 0.93, 0.98),
		"dado": Color(0.73, 0.86, 0.95),
		"floor": Color(0.95, 0.97, 0.99),
		"wood": Color(0.86, 0.70, 0.52),
		"fabric": Color(0.88, 0.44, 0.48),
		"bedspread": Color(0.92, 0.58, 0.54),
		"curtain": Color(0.98, 0.96, 0.90),
		"elder_shelf": false,
		"mirror": -1.0,
		"meal_dish": "cá mú nấu ngót, cá kho tộ, đậu phụ rán giòn & rau muống dầm sấu",
		"greeting": "Cô Hoa múc thêm bát canh nóng, gửi lời chúc sức khỏe tới toàn thể cán bộ chiến sĩ trên đảo!",
	},
	"civilian_house_5": {
		"name": "Nhà Dân Thị Trấn Số 5 (Gia đình Anh Tuấn)",
		"palette_label": "warm_peach_ivory",
		"wall": Color(0.98, 0.90, 0.84),
		"dado": Color(0.92, 0.81, 0.73),
		"floor": Color(0.98, 0.95, 0.91),
		"wood": Color(0.83, 0.67, 0.50),
		"fabric": Color(0.28, 0.64, 0.48),
		"bedspread": Color(0.88, 0.68, 0.34),
		"curtain": Color(0.86, 0.94, 0.98),
		"elder_shelf": true,
		"mirror": 1.0,
		"meal_dish": "cá bóp kho riềng, canh chua cá biển, trứng rán hành & cơm trắng nóng",
		"greeting": "Gia đình Anh Tuấn vui mừng đón Thủ Trưởng ghé thăm, tiếng cười nói ấm áp vang khắp gian nhà!",
	},
	"civilian_house_6": {
		"name": "Nhà Dân Thị Trấn Số 6 (Gia đình Chú Sơn)",
		"palette_label": "light_sage_cream",
		"wall": Color(0.90, 0.94, 0.86),
		"dado": Color(0.79, 0.87, 0.75),
		"floor": Color(0.96, 0.98, 0.95),
		"wood": Color(0.85, 0.70, 0.52),
		"fabric": Color(0.88, 0.56, 0.28),
		"bedspread": Color(0.32, 0.64, 0.66),
		"curtain": Color(0.97, 0.95, 0.89),
		"elder_shelf": false,
		"mirror": -1.0,
		"meal_dish": "cá chim nướng muối ớt, cá kho tộ, canh cải xanh & cơm nóng thơm lừng",
		"greeting": "Chú Sơn rót chén trà nóng, kể chuyện bám biển giữ ngư trường trong bữa cơm thân mật quân dân!",
	},
	"civilian_house_7": {
		"name": "Nhà Dân Thị Trấn Số 7 (Gia đình Anh Dũng)",
		"palette_label": "soft_coral_sand",
		"wall": Color(0.98, 0.92, 0.86),
		"dado": Color(0.92, 0.82, 0.72),
		"floor": Color(0.98, 0.96, 0.92),
		"wood": Color(0.82, 0.65, 0.46),
		"fabric": Color(0.18, 0.56, 0.66),
		"bedspread": Color(0.86, 0.48, 0.36),
		"curtain": Color(0.96, 0.94, 0.88),
		"elder_shelf": false,
		"mirror": 1.0,
		"meal_dish": "cá cam hấp xì dầu, mực rim me, canh bí đỏ & cơm trắng nóng dẻo",
		"greeting": "Vợ chồng Anh Dũng tất bật dọn mâm cơm chiều, ríu rít mời Thủ Trưởng thưởng thức món biển mới đánh bắt!",
	},
	"civilian_house_8": {
		"name": "Nhà Dân Thị Trấn Số 8 (Gia đình Cô Mai)",
		"palette_label": "pale_lavender_mist",
		"wall": Color(0.93, 0.91, 0.97),
		"dado": Color(0.84, 0.80, 0.92),
		"floor": Color(0.97, 0.96, 0.99),
		"wood": Color(0.84, 0.69, 0.52),
		"fabric": Color(0.86, 0.66, 0.26),
		"bedspread": Color(0.48, 0.44, 0.72),
		"curtain": Color(0.97, 0.96, 0.92),
		"elder_shelf": true,
		"mirror": -1.0,
		"meal_dish": "cá bạc má kho cà chua, canh rau đay cua biển, cà pháo muối & cơm nóng",
		"greeting": "Cô Mai niềm nở pha bình trà nhài thơm ngát, mời Thủ Trưởng dùng bữa cơm gia đình ấm áp tình đảo xa!",
	},
	"civilian_house_9": {
		"name": "Nhà Dân Thị Trấn Số 9 (Gia đình Chú Bình)",
		"palette_label": "seafoam_breeze",
		"wall": Color(0.86, 0.95, 0.93),
		"dado": Color(0.72, 0.88, 0.86),
		"floor": Color(0.95, 0.98, 0.97),
		"wood": Color(0.80, 0.64, 0.48),
		"fabric": Color(0.86, 0.46, 0.26),
		"bedspread": Color(0.22, 0.62, 0.68),
		"curtain": Color(0.96, 0.95, 0.90),
		"elder_shelf": false,
		"mirror": 1.0,
		"meal_dish": "cá trích nướng than hoa, gỏi cá biển cuốn bánh tráng, canh chua & rau sống vườn đảo",
		"greeting": "Chú Bình vừa vá xong tay lưới, vui vẻ mời Thủ Trưởng ngồi vào bàn kể chuyện mùa biển lặng Trường Sa!",
	},
	"civilian_house_10": {
		"name": "Nhà Dân Thị Trấn Số 10 (Gia đình Chị Thảo)",
		"palette_label": "sunlit_apricot",
		"wall": Color(0.99, 0.94, 0.82),
		"dado": Color(0.94, 0.85, 0.66),
		"floor": Color(0.98, 0.96, 0.91),
		"wood": Color(0.86, 0.70, 0.50),
		"fabric": Color(0.22, 0.46, 0.74),
		"bedspread": Color(0.36, 0.72, 0.56),
		"curtain": Color(0.88, 0.94, 0.99),
		"elder_shelf": false,
		"mirror": -1.0,
		"meal_dish": "tôm biển rim mặn ngọt, cá đối kho dưa cải, canh mồng tơi & cơm trắng",
		"greeting": "Chị Thảo cùng các con nhỏ rộn ràng đón Thủ Trưởng ghé thăm, căn nhà ngập tràn tiếng cười quân dân!",
	},
	"civilian_house_11": {
		"name": "Nhà Dân Thị Trấn Số 11 (Gia đình Bác Phúc)",
		"palette_label": "warm_shell_cream",
		"wall": Color(0.96, 0.93, 0.87),
		"dado": Color(0.86, 0.82, 0.72),
		"floor": Color(0.97, 0.95, 0.91),
		"wood": Color(0.78, 0.61, 0.44),
		"fabric": Color(0.24, 0.58, 0.44),
		"bedspread": Color(0.88, 0.66, 0.28),
		"curtain": Color(0.86, 0.93, 0.98),
		"elder_shelf": true,
		"mirror": 1.0,
		"meal_dish": "cá chẽm kho nghệ, canh chua đầu cá, rau lang luộc chấm mắm tỏi & cơm dẻo",
		"greeting": "Bác Phúc xúc động mời Thủ Trưởng chén trà nóng và mâm cơm đầm ấm, gửi trọn niềm tin vào bộ đội đảo!",
	},
}

var _building_id: String = DEFAULT_VARIANT
var _built_variant_id: String = ""
var _building_name: String = "Nhà Khách Thủ Đô"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _game_state: Node = null

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _local_mats: Dictionary = {}

# Animated elements (zero per-frame allocations in _process!)
var _ceiling_fans: Array[Node3D] = []
var _standing_fan_heads: Array[Node3D] = []
var _standing_fan_rotors: Array[Node3D] = []
var _tv_bg: Image = null
var _tv_img: Image = null
var _tv_tex: ImageTexture = null
var _tv_mat: StandardMaterial3D = null
var _tv_screen_mesh: MeshInstance3D = null
var _tv_accum: float = 0.0
var _tv_tick_step: int = 0
var _live_feed_paused: bool = false
var _anim_time: float = 0.0


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR ROOM CONTRACT
# ==============================================================================
func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	if _built_variant_id.is_empty():
		_build_current_variant()
	_request_tv_redraw(true)


func set_live_feed_paused(paused: bool) -> void:
	if _live_feed_paused == paused:
		return
	_live_feed_paused = paused
	if not paused and is_inside_tree():
		_tv_accum = 0.0
		_request_tv_redraw(true)


func _release_tv_and_material_resources() -> void:
	if _tv_screen_mesh != null and is_instance_valid(_tv_screen_mesh):
		_tv_screen_mesh.material_override = null
		if _tv_screen_mesh.mesh is PrimitiveMesh:
			(_tv_screen_mesh.mesh as PrimitiveMesh).material = null
		_tv_screen_mesh.mesh = null
	_tv_screen_mesh = null
	if _tv_mat != null:
		_tv_mat.albedo_texture = null
		_tv_mat.emission_texture = null
	_tv_mat = null
	_tv_bg = null
	_tv_img = null
	_tv_tex = null
	_tv_accum = 0.0
	_tv_tick_step = 0
	for k in _local_mats.keys():
		var lm_v: Variant = _local_mats[k]
		if lm_v is StandardMaterial3D:
			var lsm := lm_v as StandardMaterial3D
			lsm.albedo_texture = null
			lsm.normal_texture = null
			lsm.roughness_texture = null
			lsm.emission_texture = null
	_local_mats.clear()


func _exit_tree() -> void:
	_release_tv_and_material_resources()
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()
	_standing_fan_heads.clear()
	_standing_fan_rotors.clear()
	_room_root = null
	_spawn_point = null
	_game_state = null


func _process(delta: float) -> void:
	_anim_time += delta

	for fan: Node3D in _ceiling_fans:
		if is_instance_valid(fan):
			fan.rotation.y += delta * 4.4

	var osc_yaw := sin(_anim_time * 0.85) * 0.55
	for head: Node3D in _standing_fan_heads:
		if is_instance_valid(head):
			head.rotation.y = osc_yaw

	for rotor: Node3D in _standing_fan_rotors:
		if is_instance_valid(rotor):
			rotor.rotation.z += delta * 11.5

	if not _live_feed_paused and _tv_tex != null and _tv_img != null and _tv_bg != null:
		_tv_accum += delta
		if _tv_accum >= TV_REFRESH_INTERVAL:
			_tv_accum = 0.0
			_tv_tick_step += 1
			_request_tv_redraw(false)


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	var norm := _normalize_variant_id(building_id)
	_building_id = norm
	if _built_variant_id == norm and _room_root != null:
		return
	_build_current_variant()


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 2.55))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func trigger_room_interact(action_id: String) -> Dictionary:
	var result: Dictionary = {
		"toast": "",
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}

	match action_id:
		"exit_to_island":
			result["toast"] = "Bước ra khỏi %s, trở về Đảo Trường Sa Lớn." % _building_name
			result["portal_target"] = "exit_to_island"
		"guest_register":
			result["toast"] = "Đã ký sổ lưu niệm Nhà Khách Thủ Đô: Chào mừng các đoàn công tác đất liền ra thăm Trường Sa!"
		"brew_tea":
			result["toast"] = "Thưởng thức chén trà sen Tây Hồ ấm nồng cùng đoàn đại biểu đất liền (+30 Thể lực)."
			result["stamina_delta"] = 30.0
			result["buff_name"] = "Tinh thần thư thái"
		"sleep_bed":
			result["toast"] = "Nghỉ ngơi tại phòng khách Nhà Khách Thủ Đô — chọn khung giờ nghỉ."
			result["modal"] = "sleep_picker"
		"wardrobe_4_outfits":
			result["toast"] = "Mở tủ trang phục — chọn giữa 4 bộ quân phục & thường phục Thủ Trưởng."
			result["modal"] = "outfit_picker"
		"family_meal", "eat_family_meal":
			var prof: Dictionary = HOUSE_PROFILES.get(_building_id, HOUSE_PROFILES["civilian_house_1"])
			var dish: String = String(prof["meal_dish"])
			var greet: String = String(prof["greeting"])
			result["toast"] = "%s Mâm cơm có %s (+35 Thể lực)." % [greet, dish]
			result["stamina_delta"] = 35.0
			result["buff_name"] = "Ấm tình quân dân"
		_:
			result["toast"] = "Đã kiểm tra khu vực %s." % _building_name

	return result


# ==============================================================================
# VARIANT ORCHESTRATION & CLEAN TEARDOWN (ZERO LightmapGI!)
# ==============================================================================
func _normalize_variant_id(raw_id: String) -> String:
	var lower := raw_id.strip_edges().to_lower()
	if lower == "guest_house":
		return "guest_house"
	if HOUSE_PROFILES.has(lower):
		return lower
	if lower.begins_with("civilian_house"):
		return "civilian_house_1"
	return DEFAULT_VARIANT


func _clear_previous_room() -> void:
	_release_tv_and_material_resources()
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()
	_standing_fan_heads.clear()
	_standing_fan_rotors.clear()

	if _room_root != null:
		if _room_root.get_parent() == self:
			remove_child(_room_root)
		_room_root.queue_free()
		_room_root = null


func _ensure_spawn_marker() -> void:
	if _spawn_point == null:
		_spawn_point = get_node_or_null("SpawnPoint") as Marker3D
	if _spawn_point == null:
		_spawn_point = Marker3D.new()
		_spawn_point.name = "SpawnPoint"
		add_child(_spawn_point)


func _build_current_variant() -> void:
	_clear_previous_room()
	_ensure_spawn_marker()

	_room_root = Node3D.new()
	_room_root.name = "RoomContent"
	add_child(_room_root)

	if _building_id == "guest_house":
		_building_name = "Nhà Khách Thủ Đô"
		_build_guest_house()
	else:
		var prof: Dictionary = HOUSE_PROFILES.get(_building_id, HOUSE_PROFILES["civilian_house_1"])
		_building_name = String(prof["name"])
		_build_civilian_house(prof)

	_built_variant_id = _building_id
	WorldBuilderUtils.batch_static_meshes(_room_root, 0.0)
	if is_inside_tree():
		_game_state = get_node_or_null("/root/GameState")
		_request_tv_redraw(true)


func _request_tv_redraw(_force_now: bool) -> void:
	if _tv_tex == null or _tv_img == null or _tv_bg == null:
		return
	_tv_img.copy_from(_tv_bg)

	var clock_str := "06:45"
	var weather_key := "calm"
	var wind_bf := 4
	var wind_kmh_i := 24
	var wind_compass := "ĐB"
	var wave_m := 1.3
	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_method("get_time_string"):
			clock_str = str(_game_state.call("get_time_string"))
		weather_key = String(_game_state.get("weather"))
	if GameState != null:
		wind_bf = clampi(GameState.wind_beaufort_level, 0, 12)
		wind_kmh_i = maxi(0, roundi(GameState.wind_speed_kmh))
		wind_compass = GameState.get_wind_compass_label(GameState.wind_from_deg)
		wave_m = GameState.get_display_wave_height_m()

	var temp_c := 29
	var weather_line := "NẮNG ẤM · BIỂN ÊM"
	if weather_key == "storm" or wind_bf >= 9:
		temp_c = 25
		weather_line = "MƯA BÃO · GIÓ LỚN" if weather_key == "storm" else "BIỂN ĐỘNG MẠNH"
	elif weather_key == "rain":
		temp_c = 27
		weather_line = "MƯA RÀO NHIỆT ĐỚI"
	elif wind_bf >= 7:
		temp_c = 28
		weather_line = "GIÓ MẠNH · SÓNG LỚN"
	var temp_line := "%dC · GIÓ %s CẤP %d" % [temp_c, wind_compass, wind_bf]
	var sea_line := "%dKM/H · SÓNG %.1fM" % [wind_kmh_i, wave_m]

	# Pulsing red LIVE indicator dot & top-right broadcast clock
	var live_col := Color(1.0, 0.24, 0.18, 1.0) if (_tv_tick_step & 1) == 0 else Color(0.55, 0.12, 0.10, 1.0)
	_tv_fill_circle(_tv_img, 66, 12, 3, live_col)
	_tv_draw_text_5x7(_tv_img, clock_str, 218, 9, Color(1.0, 0.92, 0.50, 1.0))

	# Expanding radar/weather pulse ring around Truong Sa Lon on East Sea map card
	var pulse_r := 7 + (_tv_tick_step % 4) * 5
	var pulse_col := Color(1.0, 0.92, 0.42, 1.0) if (_tv_tick_step % 4) < 2 else Color(0.65, 0.86, 0.98, 1.0)
	_tv_draw_circle_outline(_tv_img, 63, 76, pulse_r, pulse_col)
	_tv_fill_circle(_tv_img, 63, 76, 4, Color(0.95, 0.24, 0.18, 1.0))
	_tv_fill_circle(_tv_img, 63, 76, 2, Color(1.0, 0.94, 0.32, 1.0))
	_tv_draw_text_5x7(_tv_img, temp_line, 10, 118, Color(0.82, 0.98, 0.94, 1.0))

	# Right news card dynamic weather, wind/wave & broadcast timestamp
	_tv_draw_text_5x7(_tv_img, weather_line, 132, 68, Color(1.0, 0.94, 0.56, 1.0))
	_tv_draw_text_5x7(_tv_img, sea_line, 130, 99, Color(0.88, 0.96, 0.98, 1.0))
	_tv_draw_text_5x7(_tv_img, "PHÁT SÓNG: " + clock_str, 132, 114, Color(0.84, 0.92, 0.98, 1.0))

	# Bottom red-gold news ticker rotating crisp headlines every 4s (0 string concat!)
	var line_idx := (_tv_tick_step >> 2) % TV_TICKER_LINES.size()
	_tv_draw_text_5x7(_tv_img, TV_TICKER_LINES[line_idx], 10, 144, Color(1.0, 0.98, 0.92, 1.0))

	_tv_tex.update(_tv_img)


# ==============================================================================
# VARIANT 1: NHA KHACH THU DO ("guest_house", 16m x 12m x 3.8m)
# ==============================================================================
func _build_guest_house() -> void:
	var room_w := 16.0
	var room_d := 12.0
	var room_h := 3.8
	var hw := room_w * 0.5
	var hd := room_d * 0.5

	var gh_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.74, 0.84, 0.92),
		Color(0.96, 0.96, 0.95),
		0.62,
		0.32,
		0.06
	)
	if gh_env != null and gh_env.environment != null:
		gh_env.environment.ambient_light_energy = 0.62
		gh_env.environment.ambient_light_color = Color(0.96, 0.96, 0.95)
		gh_env.environment.glow_enabled = false

	# 100% PBR Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.90, 0.82), Vector3(0.54, 0.54, 0.54), 0.52, 0.52)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.96, 0.93, 0.86), Vector3(0.36, 0.36, 0.36), 0.30, 0.90)
	var m_dado := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.82, 0.64, 0.48), Vector3(0.50, 0.50, 0.50), 0.45, 0.68)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.95, 0.91), Vector3(0.30, 0.30, 0.30), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.54, 0.40), Vector3(0.55, 0.55, 0.55), 0.55, 0.58)
	var m_wood_light := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.86, 0.68, 0.50), Vector3(0.55, 0.55, 0.55), 0.48, 0.62)
	var m_granite := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.36, 0.34, 0.32), Vector3(0.70, 0.70, 0.70), 0.30, 0.32, 0.08)
	var m_carpet := InteriorVisualUtils.make_fabric_mat(Color(0.66, 0.12, 0.14), 0.92)
	var m_rug := InteriorVisualUtils.make_fabric_mat(Color(0.78, 0.68, 0.52), 0.94)
	var m_cushion := InteriorVisualUtils.make_fabric_mat(Color(0.72, 0.18, 0.16), 0.88)
	var m_pillow_accent := InteriorVisualUtils.make_fabric_mat(Color(0.90, 0.76, 0.38), 0.88)
	var m_linen := InteriorVisualUtils.make_fabric_mat(Color(0.95, 0.96, 0.97), 0.86)
	var m_runner_navy := InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.30, 0.52), 0.86)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_porcelain := _gloss_mat("gh_porcelain", Color(0.95, 0.97, 0.99), 0.18, 0.05)
	var m_mirror := _gloss_mat("gh_mirror", Color(0.72, 0.84, 0.90), 0.06, 0.72)
	var m_glass_top := _transparent_mat("gh_glass", Color(0.78, 0.90, 0.94, 0.30), 0.08)
	var m_lamp_warm := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.86), Color(1.0, 0.88, 0.62), 2.3)
	var m_bloom_red := _gloss_mat("gh_bloom_red", Color(0.86, 0.18, 0.22), 0.62, 0.0)
	var m_bloom_gold := _gloss_mat("gh_bloom_gold", Color(0.96, 0.78, 0.18), 0.58, 0.0)
	var m_leaf_accent := _gloss_mat("gh_leaf_accent", Color(0.18, 0.48, 0.22), 0.68, 0.0)

	# 1. Sealed Room Shell + Wooden Wainscot & Ceiling Beams (floor/ceiling cast_shadow=false, walls cast_shadow=true)
	_build_room_shell(room_w, room_d, room_h, m_floor, m_wall, m_ceil, m_wood)
	_add_box(Vector3(0.0, 0.46, -hd + 0.025), Vector3(room_w - 0.1, 0.92, 0.05), m_dado, false, false)
	_add_box(Vector3(-hw + 0.025, 0.46, 0.0), Vector3(0.05, 0.92, room_d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.025, 0.46, 0.0), Vector3(0.05, 0.92, room_d - 0.1), m_dado, false, false)
	for bz: float in [-3.4, 0.0, 3.4]:
		_add_box(Vector3(0.0, room_h - 0.10, bz), Vector3(room_w - 0.2, 0.18, 0.20), m_wood, false, false)

	# Ceremonial crimson woven entrance carpet with golden border trim
	_add_box(Vector3(0.0, 0.010, 1.35), Vector3(2.30, 0.020, 8.2), m_carpet, false, false)
	_add_box(Vector3(-1.12, 0.013, 1.35), Vector3(0.07, 0.020, 8.2), m_gold, false, false)
	_add_box(Vector3( 1.12, 0.013, 1.35), Vector3(0.07, 0.020, 8.2), m_gold, false, false)

	# Live Scenic Coastal Windows (West wall +X inward -> rot_y = +PI*0.5; East wall -X inward -> rot_y = -PI*0.5)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.15, -3.15), PI * 0.5, 1.95, 1.42,
		Color(0.88, 0.80, 0.66), 0, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.15, 0.80), PI * 0.5, 2.25, 1.42,
		Color(0.88, 0.80, 0.66), 1, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, -3.85), -PI * 0.5, 2.00, 1.42,
		Color(0.86, 0.82, 0.72), 1, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, 2.65), -PI * 0.5, 2.00, 1.42,
		Color(0.86, 0.82, 0.72), 0, true, true, true, m_wood
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North into lobby!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.15))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.75, 2.30, m_wood, m_gold)

	# 3. North Reception Desk & Ceremonial Wall ("guest_register")
	var desk_z := -3.85
	_add_box(Vector3(0.0, 0.52, desk_z), Vector3(4.8, 1.04, 0.82), m_wood, true, true)
	_add_box(Vector3(0.0, 1.06, desk_z), Vector3(5.05, 0.07, 0.96), m_granite, false, true)
	# Decorative front carved paneling & brass accent rails
	_add_box(Vector3(0.0, 0.54, desk_z + 0.425), Vector3(4.35, 0.68, 0.03), m_wood_light, false, false)
	_add_box(Vector3(0.0, 0.88, desk_z + 0.435), Vector3(4.45, 0.06, 0.03), m_gold, false, false)
	_add_box(Vector3(0.0, 0.16, desk_z + 0.435), Vector3(4.45, 0.06, 0.03), m_gold, false, false)
	# Side counter wings
	_add_box(Vector3(-2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.10), m_wood, true, true)
	_add_box(Vector3( 2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.10), m_wood, true, true)
	# Open crimson leather guestbook, brass pen, polished reception bell, mini flag & lotus vase
	_add_box(Vector3(-0.38, 1.12, desk_z + 0.10), Vector3(0.58, 0.04, 0.40), m_carpet, false, false)
	_add_box(Vector3(-0.38, 1.148, desk_z + 0.10), Vector3(0.52, 0.02, 0.34), m_linen, false, false)
	_add_box(Vector3( 0.04, 1.12, desk_z + 0.16), Vector3(0.04, 0.02, 0.18), m_gold, false, false)
	_add_cylinder(Vector3(0.55, 1.125, desk_z + 0.14), 0.065, 0.085, 0.06, m_gold, false, false)
	_add_cylinder(Vector3(0.55, 1.165, desk_z + 0.14), 0.022, 0.022, 0.025, m_steel, false, false)
	_add_cylinder(Vector3(1.50, 1.24, desk_z - 0.10), 0.014, 0.014, 0.34, m_gold, false, false)
	_add_box(Vector3(1.62, 1.35, desk_z - 0.10), Vector3(0.24, 0.15, 0.02), m_carpet, false, false)
	_add_box(Vector3(1.62, 1.35, desk_z - 0.086), Vector3(0.06, 0.06, 0.01), m_gold, false, false)
	# Ceramic lotus bouquet on West side of reception counter
	_build_flower_vase(Vector3(-1.75, 1.095, desk_z - 0.08), m_porcelain, m_bloom_red, m_bloom_gold, m_leaf_accent)
	# Receptionist chair behind desk
	_build_chair(Vector3(0.0, 0.0, desk_z - 0.95), PI, m_wood, m_cushion)

	# Ceremonial North Wall Artwork: Portrait of Ho Chi Minh + Nha Khach Thu Do header + Truong Sa Art
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 2.08, -hd + 0.03), 0.0, Vector2(0.96, 1.20),
		"interiors/civilian/portrait_bac_ho.png", m_gold, 0.08
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 3.22, -hd + 0.03), 0.0, Vector2(2.60, 0.65),
		"signs/sign_guest_house.png", m_gold, 0.06
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(-3.85, 2.15, -hd + 0.03), 0.0, Vector2(2.10, 1.05),
		"street/poster_truong_sa_1.png", m_wood, 0.05
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(3.85, 2.15, -hd + 0.03), 0.0, Vector2(2.10, 1.05),
		"street/poster_truong_sa_2.png", m_wood, 0.05
	)

	_register_interactable("guest_register", "[E] Ký Sổ Lưu Niệm Đoàn Công Tác Đất Liền", Vector3(0.0, 1.10, desk_z + 0.25), 2.8)
	_register_activity_slot("reception", "sit_chair", Vector3(0.0, 0.0, -4.76), PI, 0.47)

	# 4. West Wing: Reception Tea Lounge ("brew_tea", stamina_delta = 30.0)
	var tea_pos := Vector3(-4.90, 0.0, 0.80)
	# Woven lounge rug grounding the salon
	_add_box(tea_pos + Vector3(-0.35, 0.009, 0.0), Vector3(3.75, 0.018, 4.70), m_rug, false, false)
	_build_sofa(Vector3(-6.65, 0.0, 0.80), PI * 0.5, 2.50, m_wood, m_cushion, m_pillow_accent)
	_build_armchair(Vector3(-4.85, 0.0, -1.28), 0.0, m_wood, m_cushion, m_pillow_accent)
	_build_armchair(Vector3(-4.85, 0.0,  2.88), PI, m_wood, m_cushion, m_pillow_accent)

	# Carved glass-top coffee table with Lotus Tea Set
	_add_box(tea_pos + Vector3(0.0, 0.45, 0.0), Vector3(1.18, 0.07, 1.68), m_wood, true, true)
	_add_box(tea_pos + Vector3(0.0, 0.492, 0.0), Vector3(0.96, 0.018, 1.44), m_glass_top, false, false)
	_add_box(tea_pos + Vector3(0.0, 0.16, 0.0), Vector3(0.92, 0.04, 1.38), m_wood_light, false, false)
	for lx: float in [-0.50, 0.50]:
		for lz: float in [-0.74, 0.74]:
			_add_box(tea_pos + Vector3(lx, 0.22, lz), Vector3(0.08, 0.44, 0.08), m_wood, false, true)
	# Crimson lacquer tray + sculpted lotus teapot + 4 porcelain cups + lotus tea canister
	_add_box(tea_pos + Vector3(0.0, 0.515, 0.0), Vector3(0.64, 0.03, 0.84), m_carpet, false, false)
	_build_teapot(tea_pos + Vector3(-0.08, 0.53, -0.02), m_porcelain, m_gold)
	for cup_off: Vector3 in [
		Vector3(0.16, 0.555, -0.22),
		Vector3(0.16, 0.555, -0.04),
		Vector3(0.16, 0.555,  0.14),
		Vector3(-0.10, 0.555, 0.24),
	]:
		_add_cylinder(tea_pos + cup_off + Vector3(0.0, -0.02, 0.0), 0.048, 0.042, 0.012, m_porcelain, false, false)
		_add_cylinder(tea_pos + cup_off, 0.036, 0.028, 0.055, m_porcelain, false, false)
	_add_cylinder(tea_pos + Vector3(-0.14, 0.59, -0.28), 0.045, 0.045, 0.12, m_gold, false, false)

	# Real Alpha-Cutout Tropical Indoor Plants in corners!
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-7.10, 0.0, 4.85), 1.15)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-7.10, 0.0, -4.95), 1.15)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(2.85, 0.0, 4.95), 1.05)

	_register_interactable("brew_tea", "[E] Pha Trà Sen Tây Hồ tiếp đoàn (+30 Thể lực)", tea_pos + Vector3(0.0, 0.75, 0.0), 2.8)
	_register_activity_slot("sit_tea", "drink_tea", Vector3(-6.50, 0.0, 0.80), -PI * 0.5, 0.535)

	# 5. East Wing: 2 Guest Sleeping Alcoves + Tall Wardrobe ("sleep_bed", "wardrobe_4_outfits")
	# Carved slatted mahogany screen divider between Alcove 1 & Alcove 2
	_add_box(Vector3(3.15, 1.45, -0.70), Vector3(0.24, 2.90, 0.16), m_wood, true, true)
	_add_box(Vector3(3.15, 1.45, -1.35), Vector3(0.20, 2.90, 0.14), m_wood, true, true)
	_add_box(Vector3(3.15, 1.45, -0.05), Vector3(0.20, 2.90, 0.14), m_wood, true, true)
	for sy: float in [0.45, 0.95, 1.45, 1.95, 2.45]:
		_add_box(Vector3(3.15, sy, -0.70), Vector3(0.10, 0.06, 1.32), m_gold, false, false)

	# Alcove 1 (NE) Guest Bed + Nightstand
	_build_bed(Vector3(6.20, 0.0, -4.00), -PI * 0.5, 1.55, 2.15, m_wood, m_linen, m_carpet, m_pillow_accent, false)
	_build_nightstand(Vector3(7.15, 0.0, -2.55), m_wood, m_wood_light, m_gold, m_lamp_warm)
	_register_activity_slot("sleep_1", "sleep", Vector3(6.20, 0.56, -4.00), PI * 0.5)

	# Alcove 2 (SE) Guest Bed + Nightstand
	_build_bed(Vector3(6.20, 0.0, 2.60), -PI * 0.5, 1.55, 2.15, m_wood, m_linen, m_runner_navy, m_pillow_accent, false)
	_build_nightstand(Vector3(7.15, 0.0, 1.15), m_wood, m_wood_light, m_gold, m_lamp_warm)
	_register_activity_slot("sleep_2", "sleep", Vector3(6.20, 0.56, 2.60), PI * 0.5)
	_register_interactable("sleep_bed", "[E] Nghỉ ngơi tại Phòng Khách (Chọn giờ ngủ)", Vector3(5.35, 0.80, 2.60), 3.0)

	# Tall Mahogany Wardrobe with Recessed Panels, Full-Length Mirror & Crown Molding
	var ward_pos := Vector3(7.35, 0.0, -0.70)
	_add_box(ward_pos + Vector3(0.0, 1.12, 0.0), Vector3(0.76, 2.24, 1.88), m_wood, true, true)
	_add_box(ward_pos + Vector3(-0.02, 2.27, 0.0), Vector3(0.84, 0.08, 1.98), m_wood_light, false, true)
	_add_box(ward_pos + Vector3(-0.39, 1.18, -0.45), Vector3(0.04, 1.82, 0.76), m_wood_light, false, false)
	_add_box(ward_pos + Vector3(-0.39, 1.18,  0.45), Vector3(0.04, 1.82, 0.76), m_mirror, false, false)
	_add_box(ward_pos + Vector3(-0.41, 1.12, -0.08), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_add_box(ward_pos + Vector3(-0.41, 1.12,  0.08), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_register_interactable("wardrobe_4_outfits", "[E] Mở Tủ Trang Phục (4 Bộ Quân Phục & Thường Phục)", ward_pos + Vector3(-0.55, 1.10, 0.0), 2.7)

	# 6. Spinning 3-Blade Ceiling Fan + Warm-White LED Fixtures + Soft Unshadowed Fill Lights (Metal 60 FPS!)
	_register_activity_slot("lounge_stand", "idle", Vector3(-2.35, 0.0, 0.80), -PI * 0.5, 0.0)
	var fan_rotor := InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, room_h, 0.20), m_wood, m_gold)
	_ceiling_fans.append(fan_rotor)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-3.6, room_h,  0.20), Color(0.99, 0.98, 0.94), 0.36, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 3.6, room_h, -0.20), Color(0.99, 0.98, 0.94), 0.36, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 0.0, room_h, -3.40), Color(0.99, 0.98, 0.94), 0.30, 2.0)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-3.4, room_h - 0.55,  0.25), Color(0.99, 0.98, 0.94), 1.30, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 3.4, room_h - 0.55, -0.35), Color(0.99, 0.98, 0.94), 1.30, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.20,  1.85), Color(0.96, 0.97, 0.99), 0.55, 15.0, 1.05)


# ==============================================================================
# VARIANTS 2..12: 11 NHA DAN THI TRAN ("civilian_house_1..11", 11m x 9m x 3.4m)
# ==============================================================================
func _build_civilian_house(prof: Dictionary) -> void:
	var room_w := 11.0
	var room_d := 9.0
	var room_h := 3.4
	var hw := room_w * 0.5
	var hd := room_d * 0.5
	var m: float = float(prof["mirror"])  # +1.0 or -1.0 for architectural variation

	var wall_col: Color = prof["wall"]
	var dado_col: Color = prof["dado"]
	var floor_col: Color = prof["floor"]
	var wood_col: Color = prof["wood"]
	var fab_col: Color = prof["fabric"]
	var bed_col: Color = prof["bedspread"]
	var curt_col: Color = prof["curtain"]

	var house_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.76, 0.87, 0.95),
		Color(0.95, 0.96, 0.98),
		0.64,
		0.28,
		0.05
	)
	if house_env != null and house_env.environment != null:
		house_env.environment.ambient_light_energy = 0.64
		house_env.environment.ambient_light_color = Color(0.95, 0.96, 0.98)
		house_env.environment.glow_enabled = false

	# 100% PBR Bright Tropical Island Home Materials (Classic Vietnamese Gach Bong Floral Floor!)
	var m_floor := _make_vietnam_tile_hoa_mat(floor_col, 0.625)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", wall_col, Vector3(0.38, 0.38, 0.38), 0.24, 0.88)
	var m_dado := InteriorVisualUtils.make_pbr_mat("stucco_white", dado_col, Vector3(0.42, 0.42, 0.42), 0.20, 0.78)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.98, 0.98, 0.97), Vector3(0.32, 0.32, 0.32), 0.14, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", wood_col, Vector3(0.55, 0.55, 0.55), 0.46, 0.56)
	var m_wood_l := InteriorVisualUtils.make_pbr_mat("wood_deck", wood_col.lightened(0.18), Vector3(0.55, 0.55, 0.55), 0.40, 0.60)
	var m_fab := InteriorVisualUtils.make_fabric_mat(fab_col, 0.86)
	var m_pillow_acc := InteriorVisualUtils.make_fabric_mat(Color(0.98, 0.90, 0.62), 0.86)
	var m_rug := InteriorVisualUtils.make_fabric_mat(dado_col.lerp(Color(0.94, 0.92, 0.86), 0.52), 0.92)
	var m_bed := InteriorVisualUtils.make_fabric_mat(bed_col, 0.86)
	var m_linen := InteriorVisualUtils.make_fabric_mat(Color(0.97, 0.98, 0.99), 0.86)
	var m_cabinet_w := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.97, 0.97, 0.96), Vector3(0.50, 0.50, 0.50), 0.14, 0.48)
	var m_kitchen_tile := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.94, 0.98, 0.98), Vector3(0.85, 0.85, 0.85), 0.30, 0.32)
	var m_granite := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.56, 0.60, 0.64), Vector3(0.68, 0.68, 0.68), 0.26, 0.30, 0.06)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_black := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.22, 0.25, 0.29), Vector3(0.60, 0.60, 0.60), 0.22, 0.42, 0.22)
	var m_porcelain := _gloss_mat("ch_porcelain", Color(0.97, 0.98, 0.99), 0.18, 0.04)
	var m_glass_top := _transparent_mat("ch_glass", Color(0.80, 0.92, 0.96, 0.28), 0.08)
	var m_net_sheer := _transparent_mat("ch_net", Color(0.97, 0.99, 1.0, 0.26), 0.84)
	var m_lamp_warm := InteriorVisualUtils.make_emissive_mat(Color(0.99, 0.98, 0.94), Color(0.99, 0.98, 0.92), 1.9)
	var m_window_daylight := InteriorVisualUtils.make_emissive_mat(Color(0.76, 0.91, 0.99), Color(0.74, 0.90, 1.0), 0.72)
	var m_led_green := InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.96, 0.44), Color(0.18, 1.0, 0.40), 1.8)

	# Appetizing Vietnamese culinary & tropical fruit materials
	var m_claypot := _gloss_mat("ch_claypot", Color(0.52, 0.24, 0.14), 0.65, 0.0)
	var m_ca_kho := _gloss_mat("ch_ca_kho", Color(0.58, 0.24, 0.08), 0.22, 0.0)
	var m_canh_chua := _gloss_mat("ch_canh_chua", Color(0.94, 0.68, 0.24), 0.18, 0.0)
	var m_rice := _gloss_mat("ch_rice", Color(0.99, 0.98, 0.96), 0.74, 0.0)
	var m_veg := _gloss_mat("ch_veg", Color(0.20, 0.62, 0.26), 0.42, 0.0)
	var m_chili := _gloss_mat("ch_chili", Color(0.90, 0.18, 0.16), 0.34, 0.0)
	var m_fish_sauce := _gloss_mat("ch_nuoc_mam", Color(0.76, 0.32, 0.10), 0.16, 0.0)
	var m_steam := _transparent_mat("ch_steam", Color(0.97, 0.99, 1.0, 0.22), 0.90)
	var m_bloom_red := _gloss_mat("ch_bloom_red", Color(0.90, 0.24, 0.32), 0.56, 0.0)
	var m_bloom_yel := _gloss_mat("ch_bloom_yel", Color(0.98, 0.82, 0.22), 0.52, 0.0)
	var m_fruit_orange := _gloss_mat("ch_fruit_orange", Color(0.98, 0.56, 0.14), 0.38, 0.0)
	var m_fruit_magenta := _gloss_mat("ch_fruit_magenta", Color(0.90, 0.18, 0.44), 0.40, 0.0)
	var m_pastel_sky := _gloss_mat("ch_pastel_sky", Color(0.46, 0.78, 0.96), 0.44, 0.0)
	var m_pastel_mint := _gloss_mat("ch_pastel_mint", Color(0.44, 0.84, 0.66), 0.46, 0.0)

	# 1. Sealed Room Shell + Bright Painted Dado + Light Coastal Wood Trim
	_build_room_shell(room_w, room_d, room_h, m_floor, m_wall, m_ceil, m_wood_l)
	_add_box(Vector3(0.0, 0.52, -hd + 0.022), Vector3(room_w - 0.1, 1.04, 0.044), m_dado, false, false)
	_add_box(Vector3(-hw + 0.022, 0.52, 0.0), Vector3(0.044, 1.04, room_d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.022, 0.52, 0.0), Vector3(0.044, 1.04, room_d - 0.1), m_dado, false, false)
	# Light oak dado chair rail molding
	_add_box(Vector3(0.0, 1.05, -hd + 0.04), Vector3(room_w - 0.1, 0.05, 0.04), m_wood_l, false, false)
	_add_box(Vector3(-hw + 0.04, 1.05, 0.0), Vector3(0.04, 0.05, room_d - 0.1), m_wood_l, false, false)
	_add_box(Vector3( hw - 0.04, 1.05, 0.0), Vector3(0.04, 0.05, room_d - 0.1), m_wood_l, false, false)
	for bz: float in [-2.2, 2.2]:
		_add_box(Vector3(0.0, room_h - 0.08, bz), Vector3(room_w - 0.1, 0.12, 0.14), m_wood_l, false, false)

	# Live Sunlit Ocean-View Coastal Windows with Pastel Cream/Sky-Blue Curtains + Luminous Sky Glass Frame!
	var liv_wall_x := (-hw + 0.02) * m
	var liv_win_rot := PI * 0.5 if m > 0.0 else -PI * 0.5
	var bed_wall_x := (hw - 0.02) * m
	var bed_win_rot := -PI * 0.5 if m > 0.0 else PI * 0.5

	# Living-room sunlit ocean-view window above bright sofa
	_build_sunlit_ocean_window(Vector3(liv_wall_x, 1.98, 0.55), liv_win_rot, 1.90, 1.32, curt_col, 1, true, m_wood_l, m_window_daylight)
	# Bedroom ocean-view window with fresh pastel curtains
	_build_sunlit_ocean_window(Vector3(bed_wall_x, 1.98, 2.55), bed_win_rot, 1.68, 1.26, curt_col, 0, true, m_wood_l, m_window_daylight)
	# Kitchen harbor-view coastal window (no curtains near stove!)
	_build_sunlit_ocean_window(Vector3(bed_wall_x, 2.02, -2.85), bed_win_rot, 1.52, 1.14, curt_col, 2, false, m_wood_l, m_window_daylight)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North into sunlit living room!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.95))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.35, 2.20, m_wood_l, m_gold)

	# 3. Cozy North Wall Centerpiece: Sunlit Ocean-View Picture Window + Family Bookcase + Warm Framed Family Photos!
	#    (ZERO dark standing altars, ZERO glowing red incense sticks, ZERO glowing candles!)
	var focal_x := -0.35 * m
	_build_sunlit_ocean_window(Vector3(focal_x, 2.16, -hd + 0.02), 0.0, 1.72, 1.16, curt_col, 0, true, m_wood_l, m_window_daylight)
	_build_family_bookcase(
		Vector3(focal_x, 0.0, -hd + 0.28),
		m_wood_l, m_cabinet_w, m_fab, m_pastel_sky, m_pastel_mint, m_bloom_yel, m_fruit_orange, m_porcelain, m_veg
	)
	# Warm framed family & coastal island memories gallery flanking the sunlit window
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(focal_x - 1.52 * m, 2.02, -hd + 0.03), 0.0, Vector2(0.76, 0.56),
		"interiors/military/art_truong_sa_sunrise.png", m_wood_l, 0.06
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(focal_x + 1.52 * m, 2.02, -hd + 0.03), 0.0, Vector2(0.76, 0.56),
		"street/poster_truong_sa_1.png", m_wood_l, 0.05
	)

	# 4 elder-family houses (house 3 Chu Hai, house 5 Anh Tuan, house 8 Co Mai & house 11 Bac Phuc) get a compact, tasteful wall-mounted light-wood ancestral shelf!
	if bool(prof.get("elder_shelf", false)):
		_build_elder_wall_shelf(
			Vector3((-hw + 0.01) * m, 2.15, -2.95),
			liv_win_rot,
			m_wood_l, m_porcelain, m_bloom_yel, m_veg, m_gold
		)

	# 4. Phong Khach: Bright Fabric Sofa Set + Glass Tea Table with Tropical Fruit Platter & Porcelain Teapot
	var sofa_x := -4.75 * m
	var sofa_yaw := PI * 0.5 if m > 0.0 else -PI * 0.5
	var tbl_x := -3.55 * m
	# Fresh coastal woven living-room rug under salon
	_add_box(Vector3(-4.05 * m, 0.008, 0.55), Vector3(2.45, 0.016, 3.25), m_rug, false, false)
	_build_sofa(Vector3(sofa_x, 0.0, 0.55), sofa_yaw, 2.08, m_wood_l, m_fab, m_pillow_acc)
	# Light-oak glass-top tea table
	_add_box(Vector3(tbl_x, 0.45, 0.55), Vector3(0.78, 0.065, 1.26), m_wood_l, true, false)
	_add_box(Vector3(tbl_x, 0.488, 0.55), Vector3(0.62, 0.016, 1.06), m_glass_top, false, false)
	_add_box(Vector3(tbl_x, 0.16, 0.55), Vector3(0.62, 0.035, 1.06), m_wood_l, false, false)
	for lx: float in [-0.32, 0.32]:
		for lz: float in [-0.54, 0.54]:
			_add_box(Vector3(tbl_x + lx, 0.22, 0.55 + lz), Vector3(0.06, 0.44, 0.06), m_wood, false, false)
	# Porcelain teapot, 3 tea cups & colorful tropical fruit platter on tea table!
	_build_teapot(Vector3(tbl_x, 0.50, 0.26), m_porcelain, m_gold)
	for cx_off: float in [-0.14, 0.0, 0.14]:
		_add_cylinder(Vector3(tbl_x + cx_off, 0.525, 0.48), 0.03, 0.024, 0.052, m_porcelain, false, false)
	_build_fruit_platter(
		Vector3(tbl_x, 0.505, 0.84),
		m_wood_l, m_veg, m_bloom_yel, m_fruit_orange, m_fruit_magenta
	)
	_build_armchair(Vector3(tbl_x, 0.0, -0.78), 0.0, m_wood_l, m_fab, m_pillow_acc)
	_build_armchair(Vector3(tbl_x, 0.0,  1.88), PI, m_wood_l, m_fab, m_pillow_acc)
	_register_activity_slot("watch_tv", "sit_chair", Vector3(tbl_x, 0.0, 1.82), 0.0, 0.535)

	# Gently Rotating Coastal Standing Fan beside Living & Dining zone (animated in _process!)
	_build_standing_fan(Vector3(-2.15 * m, 0.0, 2.35), 0.42 * m, m_cabinet_w, m_steel, m_pastel_sky)

	# Classic Vietnamese Tear-Off Wall Calendar ("LỊCH TRƯỜNG SA") + Warm Family Photo on Living Wall
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3((-hw + 0.03) * m, 1.86, -1.42), liv_win_rot, Vector2(0.60, 0.76),
		"interiors/civilian/truong_sa_calendar.png", m_wood_l, 0.05
	)
	# Lush potted indoor houseplants brightening corners!
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-4.85 * m, 0.0, -3.55), 0.96)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 1.25 * m, 0.0,  3.65), 0.86)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-1.68 * m, 0.0, -3.82), 0.80)

	# 5. Live Bright Coastal VTV1 Smart TV (512x320, 10 Hz) on Light-Oak Console + Stereo Speakers
	var tv_x := -3.45 * m
	var tv_z := -hd + 0.46
	_add_box(Vector3(tv_x, 0.32, tv_z), Vector3(1.66, 0.64, 0.46), m_wood_l, true, false)
	_add_box(Vector3(tv_x, 0.655, tv_z), Vector3(1.74, 0.04, 0.50), m_cabinet_w, false, false)
	# Drawer fronts & brass pulls on TV console
	_add_box(Vector3(tv_x - 0.40, 0.30, tv_z + 0.235), Vector3(0.66, 0.44, 0.02), m_cabinet_w, false, false)
	_add_box(Vector3(tv_x + 0.40, 0.30, tv_z + 0.235), Vector3(0.66, 0.44, 0.02), m_cabinet_w, false, false)
	_add_box(Vector3(tv_x - 0.40, 0.34, tv_z + 0.25), Vector3(0.14, 0.03, 0.02), m_gold, false, false)
	_add_box(Vector3(tv_x + 0.40, 0.34, tv_z + 0.25), Vector3(0.14, 0.03, 0.02), m_gold, false, false)
	# Set-top satellite receiver with green LED + twin sleek bookshelf speakers
	_add_box(Vector3(tv_x - 0.42 * m, 0.705, tv_z + 0.08), Vector3(0.32, 0.06, 0.20), m_black, false, false)
	_add_box(Vector3(tv_x - 0.30 * m, 0.705, tv_z + 0.185), Vector3(0.03, 0.015, 0.01), m_led_green, false, false)
	for sp_x: float in [-0.74, 0.74]:
		_add_box(Vector3(tv_x + sp_x, 0.86, tv_z + 0.04), Vector3(0.18, 0.36, 0.20), m_black, false, false)
		var woofer := _add_cylinder(Vector3(tv_x + sp_x, 0.80, tv_z + 0.145), 0.055, 0.055, 0.012, m_steel, false, false)
		woofer.rotation.x = PI * 0.5
		var tweeter := _add_cylinder(Vector3(tv_x + sp_x, 0.94, tv_z + 0.145), 0.032, 0.032, 0.012, m_gold, false, false)
		tweeter.rotation.x = PI * 0.5
	# Modern slim flat-screen TV bezel & live coastal VTV1 screen
	_add_box(Vector3(tv_x, 0.76, tv_z), Vector3(0.24, 0.20, 0.09), m_black, false, false)
	_add_box(Vector3(tv_x, 1.24, tv_z), Vector3(1.42, 0.86, 0.07), m_black, false, false)
	_build_vtv1_screen(Vector3(tv_x, 1.24, tv_z + 0.044), Vector2(1.32, 0.76))

	# 6. Ban An Gia Dinh with Appetizing Detailed Vietnamese Meal ("family_meal", +35 stamina)
	var dine_pos := Vector3(1.45 * m, 0.0, -1.55)
	_add_box(dine_pos + Vector3(0.0, 0.73, 0.0), Vector3(1.46, 0.06, 1.04), m_wood_l, true, true)
	_add_box(dine_pos + Vector3(0.0, 0.766, 0.0), Vector3(1.16, 0.012, 0.44), m_fab, false, false)
	for lx: float in [-0.62, 0.62]:
		for lz: float in [-0.42, 0.42]:
			_add_box(dine_pos + Vector3(lx, 0.36, lz), Vector3(0.07, 0.72, 0.07), m_wood, false, true)
	# 4 slatted wooden dining chairs around table
	_build_chair(dine_pos + Vector3(-0.38, 0.0, -0.70), PI, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3( 0.38, 0.0, -0.70), PI, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3(-0.38, 0.0,  0.70), 0.0, m_wood, m_wood_l)
	_build_chair(dine_pos + Vector3( 0.38, 0.0,  0.70), 0.0, m_wood, m_wood_l)

	# Detailed Appetizing Vietnamese Family Meal Spread!
	var table_y := 0.772
	# Brushed stainless family tray center mat
	_add_cylinder(dine_pos + Vector3(0.0, table_y + 0.012, 0.0), 0.44, 0.42, 0.022, m_steel, false, false)
	# (a) Clay pot of braised fish (Ca Kho To) w/ caramelized fish steaks, chili & scallions
	var clay_p := dine_pos + Vector3(0.18, table_y + 0.024, -0.10)
	_add_cylinder(clay_p + Vector3(0.0, 0.05, 0.0), 0.125, 0.095, 0.10, m_claypot, false, false)
	_add_cylinder(clay_p + Vector3(0.0, 0.092, 0.0), 0.112, 0.112, 0.016, m_ca_kho, false, false)
	_add_box(clay_p + Vector3(-0.02, 0.105, 0.01), Vector3(0.07, 0.024, 0.045), m_ca_kho, false, false)
	_add_box(clay_p + Vector3( 0.03, 0.104, -0.02), Vector3(0.06, 0.022, 0.04), m_ca_kho, false, false)
	_add_box(clay_p + Vector3( 0.02, 0.116, 0.02), Vector3(0.022, 0.008, 0.012), m_chili, false, false)
	_add_box(clay_p + Vector3(-0.03, 0.116, -0.02), Vector3(0.025, 0.008, 0.018), m_veg, false, false)
	# (b) Large porcelain bowl of Sour Fish Soup (Canh Chua Ca Bien) w/ tomato & herbs
	var soup_p := dine_pos + Vector3(0.0, table_y + 0.024, 0.15)
	_add_cylinder(soup_p + Vector3(0.0, 0.048, 0.0), 0.135, 0.088, 0.096, m_porcelain, false, false)
	_add_cylinder(soup_p + Vector3(0.0, 0.086, 0.0), 0.122, 0.122, 0.012, m_canh_chua, false, false)
	_add_box(soup_p + Vector3(-0.04, 0.096, 0.01), Vector3(0.045, 0.014, 0.030), m_chili, false, false)
	_add_box(soup_p + Vector3( 0.03, 0.096, -0.02), Vector3(0.042, 0.016, 0.032), m_rice, false, false)
	_add_box(soup_p + Vector3( 0.01, 0.098, 0.03), Vector3(0.038, 0.010, 0.028), m_veg, false, false)
	# (c) Steaming white rice pot (Noi Com Trang) + fluffy mounded rice + soft steam wisps
	var rice_p := dine_pos + Vector3(-0.20, table_y + 0.024, -0.07)
	_add_cylinder(rice_p + Vector3(0.0, 0.068, 0.0), 0.115, 0.105, 0.136, m_porcelain, false, false)
	_add_sphere(rice_p + Vector3(0.0, 0.128, 0.0), 0.095, m_rice)
	_add_cylinder(rice_p + Vector3(-0.02, 0.25, 0.0), 0.035, 0.018, 0.16, m_steam, false, false)
	_add_cylinder(rice_p + Vector3( 0.03, 0.29, 0.01), 0.042, 0.020, 0.18, m_steam, false, false)
	# (d) Side plate of stir-fried sea spinach (Rau Muong Xao) + chili fish-sauce dipping bowl!
	var veg_p := dine_pos + Vector3(-0.22, table_y + 0.024, 0.18)
	_add_cylinder(veg_p + Vector3(0.0, 0.016, 0.0), 0.105, 0.085, 0.026, m_porcelain, false, false)
	_add_sphere(veg_p + Vector3(0.0, 0.036, 0.0), 0.068, m_veg)
	var dip_p := dine_pos + Vector3(0.02, table_y + 0.024, -0.02)
	_add_cylinder(dip_p + Vector3(0.0, 0.018, 0.0), 0.046, 0.032, 0.034, m_porcelain, false, false)
	_add_cylinder(dip_p + Vector3(0.0, 0.032, 0.0), 0.040, 0.040, 0.008, m_fish_sauce, false, false)
	_add_box(dip_p + Vector3(0.008, 0.038, 0.0), Vector3(0.014, 0.005, 0.014), m_chili, false, false)
	# (e) 4 Porcelain Rice Bowls + Twin Wooden Chopsticks at each seat!
	for b_off: Vector3 in [
		Vector3(-0.38, table_y + 0.030,  0.34),
		Vector3( 0.38, table_y + 0.030,  0.34),
		Vector3(-0.38, table_y + 0.030, -0.34),
		Vector3( 0.38, table_y + 0.030, -0.34),
	]:
		_add_cylinder(dine_pos + b_off, 0.062, 0.038, 0.058, m_porcelain, false, false)
		_add_cylinder(dine_pos + b_off + Vector3(0.0, 0.018, 0.0), 0.054, 0.054, 0.012, m_rice, false, false)
		# Twin chopsticks resting beside each bowl
		_add_box(dine_pos + b_off + Vector3(0.095, -0.022, 0.0), Vector3(0.007, 0.007, 0.21), m_wood, false, false)
		_add_box(dine_pos + b_off + Vector3(0.112, -0.022, 0.0), Vector3(0.007, 0.007, 0.21), m_wood, false, false)

	_register_interactable("family_meal", "[E] Thăm hỏi & Dùng bữa cùng gia đình (+35 Thể lực)", dine_pos + Vector3(0.0, 0.90, 0.0), 2.7)
	_register_activity_slot("eat_dinner", "eat_meal", dine_pos + Vector3(-0.38, 0.0, 0.70), 0.0, 0.47)
	_register_activity_slot("eat_dinner_2", "eat_meal", dine_pos + Vector3(0.38, 0.0, 0.70), 0.0, 0.47)

	# 7. Compact Island Kitchen Counter, Tiled Backsplash, Gas Stove & Fridge (NE/NW corner)
	var k_wall_x := (hw - 0.42) * m
	_add_box(Vector3(4.05 * m, 0.42, -hd + 0.42), Vector3(2.65, 0.84, 0.68), m_cabinet_w, true, true)
	_add_box(Vector3(4.05 * m, 0.86, -hd + 0.42), Vector3(2.70, 0.05, 0.72), m_granite, false, false)
	_add_box(Vector3(4.05 * m, 1.24, -hd + 0.045), Vector3(2.68, 0.72, 0.03), m_kitchen_tile, false, false)
	_add_box(Vector3(k_wall_x, 0.42, -2.95), Vector3(0.68, 0.84, 2.20), m_cabinet_w, true, true)
	_add_box(Vector3(k_wall_x, 0.86, -2.95), Vector3(0.72, 0.05, 2.24), m_granite, false, false)
	# Twin-burner stainless gas stove + cooking pot + tea kettle
	_add_box(Vector3(k_wall_x, 0.93, -3.25), Vector3(0.46, 0.10, 0.74), m_steel, false, false)
	_add_cylinder(Vector3(k_wall_x, 0.99, -3.44), 0.11, 0.11, 0.02, m_black, false, false)
	_add_cylinder(Vector3(k_wall_x, 1.07, -3.04), 0.12, 0.12, 0.14, m_steel, false, false)
	_add_cylinder(Vector3(k_wall_x, 1.08, -3.44), 0.08, 0.10, 0.13, m_steel, false, false)
	# Kitchen sink, curved faucet & wall wooden cabinets
	_add_box(Vector3(3.65 * m, 0.89, -hd + 0.42), Vector3(0.62, 0.03, 0.44), m_steel, false, false)
	_add_cylinder(Vector3(3.65 * m, 1.04, -hd + 0.22), 0.015, 0.018, 0.28, m_steel, false, false)
	_add_box(Vector3(3.65 * m, 1.18, -hd + 0.30), Vector3(0.03, 0.03, 0.16), m_steel, false, false)
	_add_box(Vector3(4.05 * m, 1.92, -hd + 0.25), Vector3(2.24, 0.68, 0.38), m_wood_l, false, true)
	# Compact coastal refrigerator with chrome handles
	_add_box(Vector3((hw - 0.45) * m, 0.78, -1.42), Vector3(0.66, 1.56, 0.66), m_cabinet_w, true, true)
	_add_box(Vector3((hw - 0.80) * m, 1.15, -1.20), Vector3(0.03, 0.34, 0.04), m_steel, false, false)
	_add_box(Vector3((hw - 0.80) * m, 0.66, -1.20), Vector3(0.03, 0.34, 0.04), m_steel, false, false)
	_register_activity_slot("cook", "cook", Vector3(3.95 * m, 0.0, -3.15), -PI * 0.5 if m > 0.0 else PI * 0.5)

	# 8. Cozy Bedroom Nook + Wardrobe + Slatted Divider (SE/SW corner)
	var bed_pos := Vector3(4.15 * m, 0.0, 2.55)
	var bed_yaw := -PI * 0.5 if m > 0.0 else PI * 0.5
	_build_bed(bed_pos, bed_yaw, 1.55, 2.05, m_wood, m_linen, m_bed, m_pillow_acc, true, m_net_sheer)
	# Decorative slatted wooden bedroom partition (wide > 2.4m walk-in clearance!)
	_add_box(Vector3(4.35 * m, 1.35, 0.45), Vector3(2.00, 2.70, 0.12), m_wood, true, true)
	for slx: float in [-0.70, -0.35, 0.0, 0.35, 0.70]:
		_add_box(Vector3((4.35 + slx) * m, 1.85, 0.45), Vector3(0.08, 1.20, 0.15), m_wood_l, false, false)
	# Compact family wooden wardrobe on South wall beside bedroom
	var fam_ward := Vector3(2.35 * m, 0.0, hd - 0.38)
	_add_box(fam_ward + Vector3(0.0, 1.04, 0.0), Vector3(1.18, 2.08, 0.58), m_wood, true, true)
	_add_box(fam_ward + Vector3(-0.28, 1.06, -0.30), Vector3(0.48, 1.72, 0.03), m_wood_l, false, false)
	_add_box(fam_ward + Vector3( 0.28, 1.06, -0.30), Vector3(0.48, 1.72, 0.03), m_wood_l, false, false)
	_add_box(fam_ward + Vector3(-0.05, 1.04, -0.32), Vector3(0.03, 0.18, 0.03), m_gold, false, false)
	_add_box(fam_ward + Vector3( 0.05, 1.04, -0.32), Vector3(0.03, 0.18, 0.03), m_gold, false, false)
	_register_activity_slot("sleep", "sleep", Vector3(4.15 * m, 0.56, 2.55), -bed_yaw)

	# 9. Goc Hoc Tap Tre Em (Children's Wooden Study Desk, Glowing Lamp, Open Notebooks & Bookshelf)
	var desk_pos := Vector3(-3.85 * m, 0.0, hd - 0.52)
	_add_box(desk_pos + Vector3(0.0, 0.71, 0.0), Vector3(1.36, 0.06, 0.64), m_wood_l, true, true)
	_add_box(desk_pos + Vector3(-0.42 * m, 0.40, 0.0), Vector3(0.42, 0.58, 0.56), m_wood, true, true)
	for lx: float in [-0.60, 0.60]:
		for lz: float in [-0.25, 0.25]:
			_add_box(desk_pos + Vector3(lx, 0.35, lz), Vector3(0.06, 0.70, 0.06), m_wood, false, true)
	_build_chair(desk_pos + Vector3(0.10 * m, 0.0, -0.58), PI, m_wood, m_wood_l)
	# Open notebooks, textbook stack, pen cup with pencils & warm glowing gooseneck study lamp
	_add_box(desk_pos + Vector3( 0.04 * m, 0.752, -0.02), Vector3(0.38, 0.018, 0.26), m_linen, false, false)
	_add_box(desk_pos + Vector3(-0.36 * m, 0.770,  0.08), Vector3(0.24, 0.045, 0.18), m_fab, false, false)
	_add_box(desk_pos + Vector3(-0.36 * m, 0.812,  0.08), Vector3(0.22, 0.040, 0.16), m_bed, false, false)
	_add_box(desk_pos + Vector3(-0.36 * m, 0.850,  0.08), Vector3(0.20, 0.036, 0.15), m_gold, false, false)
	# Pen cup + pencils
	_add_cylinder(desk_pos + Vector3(-0.14 * m, 0.79, 0.16), 0.036, 0.032, 0.10, m_porcelain, false, false)
	_add_cylinder(desk_pos + Vector3(-0.15 * m, 0.85, 0.16), 0.006, 0.006, 0.14, m_chili, false, false)
	_add_cylinder(desk_pos + Vector3(-0.13 * m, 0.85, 0.15), 0.006, 0.006, 0.14, m_bloom_yel, false, false)
	# Warm glowing study lamp
	_add_cylinder(desk_pos + Vector3(0.46 * m, 0.76, 0.14), 0.075, 0.085, 0.035, m_steel, false, false)
	_add_cylinder(desk_pos + Vector3(0.46 * m, 0.94, 0.14), 0.014, 0.014, 0.34, m_steel, false, false)
	_add_cylinder(desk_pos + Vector3(0.40 * m, 1.10, 0.08), 0.068, 0.115, 0.13, m_lamp_warm, false, false)
	# Wall study bookshelf above desk
	_add_box(Vector3(-3.85 * m, 1.66, hd - 0.16), Vector3(1.30, 0.05, 0.25), m_wood_l, false, false)
	var b_mats: Array[Material] = [m_fab, m_bed, m_gold, m_wood, m_linen]
	for bi in range(7):
		var bx := -4.32 + float(bi) * 0.14
		var bh := 0.20 + float(bi % 3) * 0.03
		_add_box(Vector3(bx * m, 1.69 + bh * 0.5, hd - 0.17), Vector3(0.09, bh, 0.17), b_mats[bi % b_mats.size()], false, false)
	_register_activity_slot("study", "study_class", desk_pos + Vector3(0.10 * m, 0.0, -0.58), PI, 0.47)
	# Extra lively family slots for room-local indoor walking (preserved AFTER all Wave 1 slots!)
	_register_activity_slot("sofa_tea", "drink_tea", Vector3(sofa_x + 0.14 * m, 0.0, 0.55), -sofa_yaw, 0.535)
	_register_activity_slot("bookcase_browse", "idle", Vector3(focal_x, 0.0, -hd + 1.15), 0.0, 0.0)

	# Colorful Kids' Drawing & Toy Corner beside the study desk!
	_build_kids_toy_corner(
		Vector3(-2.15 * m, 0.0, hd - 0.85),
		Vector3(-3.85 * m, 2.34, hd - 0.04),
		m_wood_l, m_linen, m_bloom_red, m_bloom_yel, m_pastel_sky, m_pastel_mint, m_fruit_orange
	)

	# 10. Merged 1-DC Spinning Ceiling Fan + Bright Warm-White LED Ceiling Lights + Soft Unshadowed Fill (Metal 30/60 FPS!)
	var fan_rotor := _build_batched_ceiling_fan(Vector3(0.0, room_h, 0.10), m_wood_l, m_steel)
	_ceiling_fans.append(fan_rotor)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-1.4 * m, room_h, -0.8), Color(0.99, 0.98, 0.94), 0.32, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 2.8 * m, room_h,  1.6), Color(0.99, 0.98, 0.94), 0.30, 2.1)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-2.4 * m, room_h,  1.8), Color(0.99, 0.98, 0.94), 0.28, 2.0)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-1.2 * m, room_h - 0.48, -0.35), Color(0.99, 0.98, 0.94), 1.25, 14.5, 1.04)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 2.8 * m, room_h - 0.48,  1.10), Color(0.99, 0.98, 0.94), 1.05, 12.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-2.6 * m, 2.25,  1.85), Color(0.95, 0.97, 1.00), 0.62, 12.0, 1.05)


# ==============================================================================
# V3.0 WAVE 2 COZY FAMILY HOME PROP BUILDERS (cast_shadow = OFF on small props!)
# ==============================================================================
func _build_sunlit_ocean_window(
	pos: Vector3,
	rot_y: float,
	width: float,
	height: float,
	curt_col: Color,
	view_variant: int,
	with_curtains: bool,
	m_frame: Material,
	m_daylight_glass: Material
) -> void:
	var win := InteriorVisualUtils.add_scenic_window(
		_room_root, pos, rot_y, width, height, curt_col, view_variant, true, with_curtains, true, m_frame
	)
	# Crisp soft sky-blue luminous perimeter glass trim radiating bright daylight into the home
	_add_box_to(win, Vector3(0.0, height * 0.5 - 0.015, 0.06), Vector3(width - 0.04, 0.032, 0.02), m_daylight_glass, false, false)
	_add_box_to(win, Vector3(0.0, -height * 0.5 + 0.015, 0.06), Vector3(width - 0.04, 0.032, 0.02), m_daylight_glass, false, false)
	_add_box_to(win, Vector3(-width * 0.5 + 0.015, 0.0, 0.06), Vector3(0.032, height - 0.04, 0.02), m_daylight_glass, false, false)
	_add_box_to(win, Vector3( width * 0.5 - 0.015, 0.0, 0.06), Vector3(0.032, height - 0.04, 0.02), m_daylight_glass, false, false)


func _build_family_bookcase(
	pos: Vector3,
	m_wood_l: Material,
	m_cabinet_w: Material,
	m_b1: Material,
	m_b2: Material,
	m_b3: Material,
	m_b4: Material,
	m_b5: Material,
	m_porcelain: Material,
	m_leaf: Material
) -> void:
	var bc := Node3D.new()
	bc.name = "FamilyBookcase"
	bc.position = pos
	_room_root.add_child(bc)

	# Low bright oak & white family bookcase (1.62m wide x 1.10m tall x 0.36m deep — clear beneath sunlit window!)
	_add_box_to(bc, Vector3(0.0, 0.55, -0.15), Vector3(1.62, 1.10, 0.04), m_cabinet_w, true, false)
	_add_box_to(bc, Vector3(-0.79, 0.55, 0.0), Vector3(0.05, 1.10, 0.36), m_wood_l, false, false)
	_add_box_to(bc, Vector3( 0.79, 0.55, 0.0), Vector3(0.05, 1.10, 0.36), m_wood_l, false, false)
	for sy: float in [0.06, 0.40, 0.74, 1.09]:
		_add_box_to(bc, Vector3(0.0, sy, 0.0), Vector3(1.64, 0.045, 0.38), m_wood_l, false, false)
	# Colorful books neatly arranged on lower & middle shelves
	var mats: Array[Material] = [m_b1, m_b2, m_b3, m_b4, m_b5, m_porcelain]
	for shelf_i in range(2):
		var base_y := 0.425 if shelf_i == 0 else 0.765
		for bi in range(11):
			var bx := -0.64 + float(bi) * 0.125
			var bh := 0.18 + float((bi + shelf_i * 2) % 3) * 0.032
			_add_box_to(bc, Vector3(bx, base_y + bh * 0.5, 0.02), Vector3(0.085, bh, 0.18), mats[(bi + shelf_i * 3) % mats.size()], false, false)
	# Bright coral keepsake bowl, framed mini family photo & potted mini fern on top of bookcase!
	_add_box_to(bc, Vector3(-0.46, 1.24, -0.02), Vector3(0.24, 0.28, 0.03), m_wood_l, false, false)
	_add_box_to(bc, Vector3(-0.46, 1.24,  0.00), Vector3(0.18, 0.22, 0.015), m_b2, false, false)
	_add_box_to(bc, Vector3( 0.00, 1.18,  0.02), Vector3(0.28, 0.14, 0.16), m_porcelain, false, false)
	_add_box_to(bc, Vector3( 0.48, 1.20,  0.00), Vector3(0.18, 0.18, 0.18), m_porcelain, false, false)
	_add_box_to(bc, Vector3( 0.48, 1.34,  0.00), Vector3(0.26, 0.14, 0.26), m_leaf, false, false)


func _build_elder_wall_shelf(
	pos: Vector3,
	rot_y: float,
	m_wood_l: Material,
	m_porcelain: Material,
	m_bloom: Material,
	m_leaf: Material,
	m_gold: Material
) -> void:
	# Compact, tasteful wall-mounted light-wood ancestral shelf (Y = 2.15m, width = 0.85m, ZERO glowing red embers/flames!)
	var shelf := Node3D.new()
	shelf.name = "ElderWallShelf"
	shelf.position = pos
	shelf.rotation.y = rot_y
	_room_root.add_child(shelf)

	_add_box_to(shelf, Vector3(0.0, 0.0, 0.10), Vector3(0.85, 0.045, 0.26), m_wood_l, false, false)
	_add_box_to(shelf, Vector3(-0.34, -0.10, 0.08), Vector3(0.045, 0.18, 0.20), m_wood_l, false, false)
	_add_box_to(shelf, Vector3( 0.34, -0.10, 0.08), Vector3(0.045, 0.18, 0.20), m_wood_l, false, false)
	# Subtle light-wood framed keepsake plaque & two tidy porcelain flower vases (NO incense, NO candles!)
	_add_box_to(shelf, Vector3(0.0, 0.24, 0.02), Vector3(0.32, 0.38, 0.03), m_wood_l, false, false)
	_add_box_to(shelf, Vector3(0.0, 0.24, 0.038), Vector3(0.24, 0.30, 0.012), m_gold, false, false)
	for sx: float in [-0.28, 0.28]:
		InteriorVisualUtils.add_cyl(shelf, Vector3(sx, 0.11, 0.10), 0.032, 0.046, 0.16, m_porcelain, false, false, 10)
		_add_box_to(shelf, Vector3(sx, 0.22, 0.10), Vector3(0.07, 0.06, 0.07), m_leaf, false, false)
		_add_box_to(shelf, Vector3(sx, 0.26, 0.10), Vector3(0.055, 0.05, 0.055), m_bloom, false, false)


func _build_fruit_platter(
	pos: Vector3,
	m_tray: Material,
	m_green: Material,
	m_yellow: Material,
	m_orange: Material,
	m_magenta: Material
) -> void:
	# Colorful Vietnamese tropical fruit platter (pomelo, mango, dragon fruit & tangerines!)
	_add_cylinder(pos + Vector3(0.0, 0.012, 0.0), 0.18, 0.15, 0.022, m_tray, false, false)
	_add_sphere(pos + Vector3(-0.05, 0.075, -0.03), 0.060, m_green, false)    # Pomelo (buoi)
	_add_sphere(pos + Vector3( 0.06, 0.068, -0.02), 0.052, m_magenta, false)  # Dragon fruit (thanh long)
	_add_sphere(pos + Vector3( 0.00, 0.062,  0.06), 0.048, m_yellow, false)   # Mango (xoai)
	_add_sphere(pos + Vector3(-0.07, 0.054,  0.06), 0.036, m_orange, false)   # Tangerine (quyt)
	_add_sphere(pos + Vector3( 0.08, 0.054,  0.06), 0.036, m_orange, false)   # Tangerine


func _build_standing_fan(pos: Vector3, base_yaw: float, m_white: Material, m_steel: Material, m_blade: Material) -> void:
	# Gently oscillating coastal standing pedestal fan (animated smoothly in _process, cast_shadow = OFF!)
	var fan := Node3D.new()
	fan.name = "StandingFan"
	fan.set_meta("no_batch", true)
	fan.position = pos
	fan.rotation.y = base_yaw
	_room_root.add_child(fan)

	InteriorVisualUtils.add_cyl(fan, Vector3(0.0, 0.025, 0.0), 0.20, 0.23, 0.05, m_white, false, false, 14)
	InteriorVisualUtils.add_cyl(fan, Vector3(0.0, 0.56, 0.0), 0.018, 0.024, 1.06, m_steel, false, false, 10)
	_add_box_to(fan, Vector3(0.0, 0.68, 0.035), Vector3(0.06, 0.14, 0.04), m_blade, false, false)

	var osc_head := Node3D.new()
	osc_head.name = "StandingFanHead"
	osc_head.position = Vector3(0.0, 1.14, 0.0)
	fan.add_child(osc_head)
	_standing_fan_heads.append(osc_head)

	# Motor housing + protective wire ring cage
	var motor := InteriorVisualUtils.add_cyl(osc_head, Vector3(0.0, 0.0, -0.05), 0.065, 0.060, 0.14, m_white, false, false, 12)
	motor.rotation.x = PI * 0.5
	var rim := TorusMesh.new()
	rim.inner_radius = 0.21
	rim.outer_radius = 0.23
	rim.rings = 16
	rim.ring_segments = 8
	rim.material = m_steel
	var rim_mi := MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.position = Vector3(0.0, 0.0, 0.06)
	rim_mi.rotation.x = PI * 0.5
	rim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	osc_head.add_child(rim_mi)

	# Spinning 3-blade rotor
	var rotor := Node3D.new()
	rotor.name = "StandingFanRotor"
	rotor.position = Vector3(0.0, 0.0, 0.055)
	osc_head.add_child(rotor)
	_standing_fan_rotors.append(rotor)

	var hub := InteriorVisualUtils.add_cyl(rotor, Vector3.ZERO, 0.042, 0.042, 0.04, m_white, false, false, 10)
	hub.rotation.x = PI * 0.5
	for bi in range(3):
		var arm := Node3D.new()
		arm.rotation.z = float(bi) * (TAU / 3.0)
		rotor.add_child(arm)
		var bl := _add_box_to(arm, Vector3(0.0, 0.115, 0.0), Vector3(0.065, 0.165, 0.010), m_blade, false, false)
		bl.rotation.y = 0.25


func _build_kids_toy_corner(
	rug_pos: Vector3,
	wall_art_pos: Vector3,
	m_wood_l: Material,
	m_white: Material,
	m_red: Material,
	m_yellow: Material,
	m_sky: Material,
	m_mint: Material,
	m_orange: Material
) -> void:
	# Bright pastel kids' play mat + wooden toy blocks + miniature coastal sailboat + wall kids' drawings!
	var m_play_rug := InteriorVisualUtils.make_fabric_mat(Color(0.96, 0.90, 0.66), 0.92)
	_add_box(rug_pos + Vector3(0.0, 0.008, 0.0), Vector3(1.18, 0.016, 0.92), m_play_rug, false, false)
	# Stacked colorful wooden blocks
	_add_box(rug_pos + Vector3(-0.28, 0.065,  0.14), Vector3(0.11, 0.11, 0.11), m_red, false, false)
	_add_box(rug_pos + Vector3(-0.15, 0.065,  0.16), Vector3(0.11, 0.11, 0.11), m_sky, false, false)
	_add_box(rug_pos + Vector3(-0.22, 0.170,  0.15), Vector3(0.10, 0.10, 0.10), m_yellow, false, false)
	_add_box(rug_pos + Vector3(-0.34, 0.055, -0.02), Vector3(0.09, 0.09, 0.09), m_mint, false, false)
	# Miniature wooden sailboat toy
	_add_box(rug_pos + Vector3(0.20, 0.055, 0.04), Vector3(0.28, 0.07, 0.12), m_wood_l, false, false)
	_add_cylinder(rug_pos + Vector3(0.20, 0.18, 0.04), 0.008, 0.008, 0.22, m_wood_l, false, false)
	_add_box(rug_pos + Vector3(0.24, 0.20, 0.04), Vector3(0.12, 0.14, 0.012), m_white, false, false)
	# Pastel crayon & drawing pad on floor mat
	_add_box(rug_pos + Vector3(0.02, 0.022, -0.18), Vector3(0.32, 0.012, 0.22), m_white, false, false)
	_add_box(rug_pos + Vector3(-0.16, 0.028, -0.22), Vector3(0.09, 0.022, 0.06), m_orange, false, false)
	# Colorful pinned kids' drawings gallery board on South wall above study desk (faces -Z into room!)
	_add_box(wall_art_pos, Vector3(1.24, 0.62, 0.03), m_wood_l, false, false)
	var art_cols: Array[Material] = [m_sky, m_mint, m_yellow]
	for di in range(3):
		var dx := -0.36 + float(di) * 0.36
		_add_box(wall_art_pos + Vector3(dx, 0.0, -0.02), Vector3(0.28, 0.40, 0.012), m_white, false, false)
		_add_box(wall_art_pos + Vector3(dx, 0.04, -0.028), Vector3(0.22, 0.22, 0.008), art_cols[di], false, false)
		_add_box(wall_art_pos + Vector3(dx, -0.10, -0.028), Vector3(0.18, 0.06, 0.008), m_red if di == 0 else m_orange, false, false)


# ==============================================================================
# PURE CPU 256x160 IMAGETEXTURE VTV1 TV BUILDER (0 SubViewport -> -13 MB VRAM!)
# ==============================================================================
func _build_vtv1_screen(pos: Vector3, screen_size: Vector2) -> void:
	_tv_bg = _build_vtv1_template_image()
	_tv_img = Image.create(TV_VIEW_W, TV_VIEW_H, false, Image.FORMAT_RGBA8)
	_tv_img.copy_from(_tv_bg)
	_tv_tex = ImageTexture.create_from_image(_tv_img)

	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color.WHITE
	smat.albedo_texture = _tv_tex
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_tv_mat = smat

	var qm := QuadMesh.new()
	qm.size = screen_size
	qm.material = smat

	var mi := MeshInstance3D.new()
	mi.name = "VTV1ScreenMesh"
	mi.set_meta("no_batch", true)
	mi.mesh = qm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mi)
	_tv_screen_mesh = mi


func _build_vtv1_template_image() -> Image:
	var img := Image.create(TV_VIEW_W, TV_VIEW_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.085, 0.255, 0.455, 1.0))
	# Top VTV1 HD header bar
	img.fill_rect(Rect2i(0, 0, TV_VIEW_W, 24), Color(0.060, 0.195, 0.385, 1.0))
	img.fill_rect(Rect2i(6, 4, 50, 16), Color(0.84, 0.10, 0.12, 1.0))
	_tv_draw_text_5x7(img, "VTV1 HD", 10, 9, Color(1.0, 1.0, 1.0, 1.0))
	_tv_draw_text_5x7(img, "TRỰC TIẾP", 74, 9, Color(0.95, 0.97, 1.0, 1.0))

	# Left East Sea & Truong Sa forecast graphic panel
	img.fill_rect(Rect2i(6, 28, 114, 102), Color(0.095, 0.345, 0.565, 1.0))
	_tv_draw_rect_outline(img, 6, 28, 114, 102, Color(0.46, 0.78, 0.98, 1.0))
	for gx: int in [36, 63, 90]:
		img.fill_rect(Rect2i(gx, 46, 1, 56), Color(0.15, 0.42, 0.64, 1.0))
	for gy: int in [58, 76, 94]:
		img.fill_rect(Rect2i(12, gy, 102, 1), Color(0.15, 0.42, 0.64, 1.0))
	_tv_fill_circle(img, 42, 66, 2, Color(0.45, 0.88, 0.72, 1.0))
	_tv_fill_circle(img, 84, 64, 2, Color(0.45, 0.88, 0.72, 1.0))
	_tv_fill_circle(img, 78, 90, 2, Color(0.45, 0.88, 0.72, 1.0))
	_tv_draw_text_5x7(img, "DỰ BÁO BIỂN ĐÔNG", 12, 34, Color(0.94, 0.99, 1.0, 1.0))
	_tv_draw_text_5x7(img, "TRƯỜNG SA LỚN", 24, 105, Color(1.0, 0.95, 0.58, 1.0))

	# Right Broadcast News Studio card
	img.fill_rect(Rect2i(126, 28, 124, 102), Color(0.115, 0.335, 0.555, 1.0))
	img.fill_rect(Rect2i(126, 28, 124, 18), Color(0.82, 0.14, 0.16, 1.0))
	_tv_draw_rect_outline(img, 126, 28, 124, 102, Color(0.46, 0.78, 0.98, 1.0))
	_tv_draw_text_5x7(img, "BẢN TIN BIỂN ĐẢO", 136, 34, Color(1.0, 0.96, 0.84, 1.0))
	_tv_draw_text_5x7(img, "TRƯỜNG SA HÔM NAY:", 132, 53, Color(0.80, 0.94, 1.0, 1.0))
	_tv_draw_text_5x7(img, "QUÂN DÂN VỮNG BỀN", 132, 84, Color(0.66, 0.96, 0.78, 1.0))

	# Bottom red-gold news ticker strip
	img.fill_rect(Rect2i(0, 134, TV_VIEW_W, 2), Color(1.0, 0.86, 0.22, 1.0))
	img.fill_rect(Rect2i(0, 136, TV_VIEW_W, 24), Color(0.76, 0.09, 0.11, 1.0))
	return img


static func _tv_put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _tv_fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_tv_put_px(img, cx + dx, cy + dy, col)


static func _tv_draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, 1), col)
	img.fill_rect(Rect2i(x, y + h - 1, w, 1), col)
	img.fill_rect(Rect2i(x, y, 1, h), col)
	img.fill_rect(Rect2i(x + w - 1, y, 1, h), col)


static func _tv_draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var steps := 24
	for i in range(steps):
		var a := float(i) * (TAU / float(steps))
		_tv_put_px(img, cx + int(round(cos(a) * float(r))), cy + int(round(sin(a) * float(r))), col)


static func _tv_draw_text_5x7(img: Image, raw_text: String, x0: int, y0: int, col: Color) -> void:
	var cx := x0
	var n := raw_text.length()
	for i in range(n):
		var ch := raw_text.substr(i, 1)
		if ch == " ":
			cx += 4
			continue
		var up_ch := str(TV_VN_LOWER_TO_UPPER.get(ch, ch))
		var base_ch := up_ch
		var mod := 0
		var tone := 0
		var dec_v: Variant = TV_VN_DECOMP.get(up_ch, null)
		if dec_v is Array:
			var dec := dec_v as Array
			base_ch = str(dec[0])
			mod = int(dec[1])
			tone = int(dec[2])

		var rows_v: Variant = TV_FONT_5X7.get(base_ch, null)
		if rows_v is Array:
			var rows := rows_v as Array
			for r in range(7):
				var bits: int = int(rows[r])
				if bits == 0:
					continue
				for c in range(5):
					if (bits & (1 << (4 - c))) != 0:
						_tv_put_px(img, cx + c, y0 + r, col)

		var tone_y := y0 - 2
		if mod == 1:
			for bi in range(4):
				_tv_put_px(img, cx + bi - 1, y0 + 3, col)
		elif mod == 2:
			_tv_put_px(img, cx + 1, y0 - 1, col)
			_tv_put_px(img, cx + 2, y0 - 2, col)
			_tv_put_px(img, cx + 3, y0 - 1, col)
			tone_y = y0 - 3
		elif mod == 3:
			_tv_put_px(img, cx + 1, y0 - 2, col)
			_tv_put_px(img, cx + 2, y0 - 1, col)
			_tv_put_px(img, cx + 3, y0 - 2, col)
			tone_y = y0 - 3
		elif mod == 4:
			_tv_put_px(img, cx + 5, y0, col)
			_tv_put_px(img, cx + 5, y0 + 1, col)

		if tone == 1:
			_tv_put_px(img, cx + 3, tone_y, col)
			_tv_put_px(img, cx + 4, tone_y - 1, col)
		elif tone == 2:
			_tv_put_px(img, cx + 1, tone_y - 1, col)
			_tv_put_px(img, cx + 2, tone_y, col)
		elif tone == 3:
			_tv_put_px(img, cx + 2, tone_y - 1, col)
			_tv_put_px(img, cx + 3, tone_y - 1, col)
			_tv_put_px(img, cx + 2, tone_y, col)
		elif tone == 4:
			_tv_put_px(img, cx + 1, tone_y, col)
			_tv_put_px(img, cx + 2, tone_y - 1, col)
			_tv_put_px(img, cx + 3, tone_y, col)
		elif tone == 5:
			_tv_put_px(img, cx + 2, y0 + 8, col)
		cx += 6


func _build_batched_ceiling_fan(pos: Vector3, m_blade: Material, m_metal: Material) -> Node3D:
	# Static mount & downrod batch into m_metal (0 extra DC); hub + 3 blades merge into 1-DC ArrayMesh (no_batch=true)
	_add_cylinder(pos + Vector3(0.0, -0.03, 0.0), 0.10, 0.08, 0.06, m_metal, false, false)
	_add_cylinder(pos + Vector3(0.0, -0.22, 0.0), 0.022, 0.022, 0.36, m_metal, false, false)
	var rotor := Node3D.new()
	rotor.name = "BatchedFanRotor"
	rotor.set_meta("no_batch", true)
	rotor.position = pos + Vector3(0.0, -0.40, 0.0)
	_room_root.add_child(rotor)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_append_box(st, Transform3D.IDENTITY, Vector3(0.24, 0.09, 0.24))
	for bi in range(3):
		var ang := float(bi) * (TAU / 3.0)
		var b_xf := Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.FORWARD, 0.08), Vector3(sin(ang) * 0.46, 0.0, cos(ang) * 0.46))
		_st_append_box(st, b_xf, Vector3(0.14, 0.016, 0.72))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, m_blade)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(mi)
	return rotor


static func _st_append_box(st: SurfaceTool, xf: Transform3D, sz: Vector3) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var faces: Array = [
		[Vector3(-hx, -hy,  hz), Vector3( hx, -hy,  hz), Vector3( hx,  hy,  hz), Vector3(-hx,  hy,  hz)],
		[Vector3( hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3(-hx,  hy, -hz), Vector3( hx,  hy, -hz)],
		[Vector3( hx, -hy,  hz), Vector3( hx, -hy, -hz), Vector3( hx,  hy, -hz), Vector3( hx,  hy,  hz)],
		[Vector3(-hx, -hy, -hz), Vector3(-hx, -hy,  hz), Vector3(-hx,  hy,  hz), Vector3(-hx,  hy, -hz)],
		[Vector3(-hx,  hy,  hz), Vector3( hx,  hy,  hz), Vector3( hx,  hy, -hz), Vector3(-hx,  hy, -hz)],
		[Vector3(-hx, -hy, -hz), Vector3( hx, -hy, -hz), Vector3( hx, -hy,  hz), Vector3(-hx, -hy,  hz)],
	]
	for f in faces:
		var v0: Vector3 = xf * (f[0] as Vector3)
		var v1: Vector3 = xf * (f[1] as Vector3)
		var v2: Vector3 = xf * (f[2] as Vector3)
		var v3: Vector3 = xf * (f[3] as Vector3)
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v3)


# ==============================================================================
# SHARED ARCHITECTURAL & SCULPTED FURNITURE PRIMITIVES (Real Soft Shadows!)
# ==============================================================================
func _build_room_shell(
	w: float,
	d: float,
	h: float,
	m_floor: Material,
	m_wall: Material,
	m_ceil: Material,
	m_trim: Material
) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var wall_t := 0.50
	var floor_t := 0.50

	# Floor strictly top at Y = 0.0 (cast_shadow = false on floor & ceiling, true on walls)
	_add_box(Vector3(0.0, -floor_t * 0.5, 0.0), Vector3(w + 1.0, floor_t, d + 1.0), m_floor, true, false, "Floor")
	_add_box(Vector3(0.0, h + 0.22, 0.0), Vector3(w + 1.0, 0.44, d + 1.0), m_ceil, true, false, "Ceiling")
	_add_box(Vector3(0.0, h * 0.5, -hd - wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallNorth")
	_add_box(Vector3(0.0, h * 0.5,  hd + wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallSouth")
	_add_box(Vector3(-hw - wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallWest")
	_add_box(Vector3( hw + wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallEast")

	# Wooden baseboards (phao chan tuong) & ceiling crown molding
	_add_box(Vector3(0.0, 0.065, -hd + 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(0.0, 0.065,  hd - 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(-hw + 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)

	_add_box(Vector3(0.0, h - 0.06, -hd + 0.045), Vector3(w, 0.12, 0.09), m_trim, false, false)
	_add_box(Vector3(0.0, h - 0.06,  hd - 0.045), Vector3(w, 0.12, 0.09), m_trim, false, false)
	_add_box(Vector3(-hw + 0.045, h - 0.06, 0.0), Vector3(0.09, 0.12, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.045, h - 0.06, 0.0), Vector3(0.09, 0.12, d), m_trim, false, false)


func _build_exit_door(pos: Vector3, door_w: float, door_h: float, m_wood: Material, m_brass: Material) -> void:
	var m_exit_sign := InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.40), 2.0)
	var m_mat := InteriorVisualUtils.make_fabric_mat(Color(0.46, 0.30, 0.18), 0.95)
	var m_panel := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.64, 0.42, 0.26), Vector3(0.6, 0.6, 0.6), 0.45, 0.62)

	# Molded wooden door frame, paneled door leaf & brass hardware
	_add_box(pos + Vector3(0.0, door_h * 0.5, 0.0), Vector3(door_w + 0.20, door_h + 0.12, 0.14), m_wood, false, true, "ExitDoorFrame")
	_add_box(pos + Vector3(0.0, door_h * 0.5, -0.045), Vector3(door_w - 0.08, door_h - 0.08, 0.06), m_wood, false, false)
	_add_box(pos + Vector3(0.0, door_h * 0.72, -0.08), Vector3(door_w * 0.66, door_h * 0.34, 0.02), m_panel, false, false)
	_add_box(pos + Vector3(0.0, door_h * 0.28, -0.08), Vector3(door_w * 0.66, door_h * 0.34, 0.02), m_panel, false, false)
	_add_box(pos + Vector3(door_w * 0.34, 1.05, -0.10), Vector3(0.045, 0.20, 0.06), m_brass, false, false)
	_add_box(pos + Vector3(0.0, 0.012, -0.50), Vector3(door_w * 0.80, 0.024, 0.56), m_mat, false, false)
	_add_box(pos + Vector3(0.0, door_h + 0.24, -0.05), Vector3(0.56, 0.17, 0.06), m_exit_sign, false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", pos + Vector3(0.0, 1.15, -0.35), 2.5)


func _build_sofa(pos: Vector3, yaw: float, length: float, m_wood: Material, m_cushion: Material, m_pillow: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	# Sculpted Vietnamese salon wooden frame (raised on legs for crisp floor shadow!)
	_add_box_to(n, Vector3(0.0, 0.34, 0.0), Vector3(length, 0.14, 0.78), m_wood, true, true)
	for lx: float in [-length * 0.46, length * 0.46]:
		for lz: float in [-0.34, 0.34]:
			_add_box_to(n, Vector3(lx, 0.15, lz), Vector3(0.08, 0.30, 0.08), m_wood, false, true)
	# Plush fabric seat cushion & backrest cushions
	_add_box_to(n, Vector3(0.0, 0.47, 0.04), Vector3(length - 0.18, 0.13, 0.64), m_cushion, false, true)
	_add_box_to(n, Vector3(0.0, 0.72, -0.25), Vector3(length - 0.22, 0.38, 0.14), m_cushion, false, true)
	# Carved mahogany top crest rail & slatted backrest
	_add_box_to(n, Vector3(0.0, 0.95, -0.34), Vector3(length, 0.10, 0.10), m_wood, false, true)
	_add_box_to(n, Vector3(0.0, 0.66, -0.34), Vector3(length - 0.12, 0.50, 0.07), m_wood, false, true)
	# Carved curved wooden armrests
	_add_box_to(n, Vector3(-length * 0.5 + 0.06, 0.58, 0.0), Vector3(0.12, 0.36, 0.78), m_wood, false, true)
	_add_box_to(n, Vector3( length * 0.5 - 0.06, 0.58, 0.0), Vector3(0.12, 0.36, 0.78), m_wood, false, true)
	# Decorative fabric throw pillows at corners
	if length >= 1.6:
		for px: float in [-length * 0.36, length * 0.36]:
			var pil := _add_box_to(n, Vector3(px, 0.64, -0.06), Vector3(0.32, 0.28, 0.12), m_pillow, false, false)
			pil.rotation.y = 0.22 if px < 0.0 else -0.22
	else:
		_add_box_to(n, Vector3(0.0, 0.62, -0.10), Vector3(0.32, 0.24, 0.11), m_pillow, false, false)


func _build_armchair(pos: Vector3, yaw: float, m_wood: Material, m_cushion: Material, m_pillow: Material) -> void:
	_build_sofa(pos, yaw, 0.88, m_wood, m_cushion, m_pillow)


func _build_chair(pos: Vector3, yaw: float, m_wood: Material, m_seat: Material) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	_add_box_to(n, Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.06, 0.46), m_seat, false, true)
	# Backrest uprights + top rail + vertical slats
	_add_box_to(n, Vector3(-0.19, 0.74, 0.20), Vector3(0.05, 0.58, 0.05), m_wood, false, true)
	_add_box_to(n, Vector3( 0.19, 0.74, 0.20), Vector3(0.05, 0.58, 0.05), m_wood, false, true)
	_add_box_to(n, Vector3( 0.00, 0.99, 0.20), Vector3(0.44, 0.08, 0.05), m_wood, false, true)
	_add_box_to(n, Vector3( 0.00, 0.72, 0.20), Vector3(0.18, 0.42, 0.03), m_wood, false, false)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			_add_box_to(n, Vector3(lx, 0.22, lz), Vector3(0.05, 0.44, 0.05), m_wood, false, true)


func _build_bed(
	pos: Vector3,
	yaw: float,
	bed_w: float,
	bed_l: float,
	m_wood: Material,
	m_linen: Material,
	m_runner: Material,
	m_pillow_acc: Material,
	with_mosquito_net: bool,
	m_net: Material = null
) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	# Wooden bed frame raised on legs + plush mattress
	_add_box_to(n, Vector3(0.0, 0.26, 0.0), Vector3(bed_w, 0.24, bed_l), m_wood, true, true)
	for lx: float in [-bed_w * 0.45, bed_w * 0.45]:
		for lz: float in [-bed_l * 0.45, bed_l * 0.45]:
			_add_box_to(n, Vector3(lx, 0.08, lz), Vector3(0.09, 0.16, 0.09), m_wood, false, true)
	_add_box_to(n, Vector3(0.0, 0.48, 0.0), Vector3(bed_w - 0.08, 0.22, bed_l - 0.08), m_linen, false, true)
	# Patterned folded fabric bedspread & accent throw trim
	_add_box_to(n, Vector3(0.0, 0.60, bed_l * 0.16), Vector3(bed_w - 0.05, 0.055, bed_l * 0.58), m_runner, false, true)
	_add_box_to(n, Vector3(0.0, 0.615, -bed_l * 0.10), Vector3(bed_w - 0.04, 0.04, 0.20), m_pillow_acc, false, false)
	# Carved wooden headboard, footboard & plump pillows
	_add_box_to(n, Vector3(0.0, 0.72, -bed_l * 0.5 + 0.05), Vector3(bed_w + 0.04, 0.96, 0.10), m_wood, false, true)
	_add_box_to(n, Vector3(0.0, 0.36,  bed_l * 0.5 - 0.04), Vector3(bed_w + 0.02, 0.44, 0.08), m_wood, false, true)
	_add_box_to(n, Vector3(-bed_w * 0.24, 0.64, -bed_l * 0.34), Vector3(0.52, 0.13, 0.34), m_linen, false, false)
	_add_box_to(n, Vector3( bed_w * 0.24, 0.64, -bed_l * 0.34), Vector3(0.52, 0.13, 0.34), m_linen, false, false)
	_add_box_to(n, Vector3( 0.00, 0.65, -bed_l * 0.20), Vector3(0.46, 0.11, 0.20), m_pillow_acc, false, false)

	if with_mosquito_net:
		var post_h := 2.05
		for px: float in [-bed_w * 0.48, bed_w * 0.48]:
			for pz: float in [-bed_l * 0.48, bed_l * 0.48]:
				_add_box_to(n, Vector3(px, post_h * 0.5, pz), Vector3(0.055, post_h, 0.055), m_wood, false, false)
		_add_box_to(n, Vector3(0.0, post_h, -bed_l * 0.48), Vector3(bed_w, 0.05, 0.05), m_wood, false, false)
		_add_box_to(n, Vector3(0.0, post_h,  bed_l * 0.48), Vector3(bed_w, 0.05, 0.05), m_wood, false, false)
		_add_box_to(n, Vector3(-bed_w * 0.48, post_h, 0.0), Vector3(0.05, 0.05, bed_l), m_wood, false, false)
		_add_box_to(n, Vector3( bed_w * 0.48, post_h, 0.0), Vector3(0.05, 0.05, bed_l), m_wood, false, false)
		if m_net != null:
			_add_box_to(n, Vector3(0.0, post_h - 0.03, 0.0), Vector3(bed_w - 0.06, 0.03, bed_l - 0.06), m_net, false, false)
			_add_box_to(n, Vector3(0.0, 1.32, -bed_l * 0.46), Vector3(bed_w - 0.08, 1.38, 0.03), m_net, false, false)
			_add_box_to(n, Vector3(bed_w * 0.46, 1.32, 0.0), Vector3(0.03, 1.38, bed_l - 0.08), m_net, false, false)


func _build_nightstand(pos: Vector3, m_wood: Material, m_drawer: Material, m_gold: Material, m_lamp: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.28, 0.0), Vector3(0.52, 0.56, 0.52), m_wood, true, true)
	_add_box(pos + Vector3(-0.265, 0.36, 0.0), Vector3(0.02, 0.16, 0.40), m_drawer, false, false)
	_add_box(pos + Vector3(-0.28, 0.36, 0.0), Vector3(0.02, 0.03, 0.08), m_gold, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.65, 0.0), 0.05, 0.075, 0.18, m_gold, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.80, 0.0), 0.11, 0.16, 0.18, m_lamp, false, false)


func _build_teapot(pos: Vector3, m_porcelain: Material, m_gold: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.07, 0.0), 0.072, 0.095, 0.13, m_porcelain, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.145, 0.0), 0.048, 0.066, 0.025, m_gold, false, false)
	var spout := _add_cylinder(pos + Vector3(0.095, 0.085, 0.0), 0.012, 0.022, 0.095, m_porcelain, false, false)
	spout.rotation.z = -0.82
	_add_box(pos + Vector3(-0.09, 0.08, 0.0), Vector3(0.05, 0.09, 0.022), m_porcelain, false, false)


func _build_flower_vase(pos: Vector3, m_vase: Material, m_b1: Material, m_b2: Material, m_leaf: Material) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.09, 0.0), 0.042, 0.068, 0.18, m_vase, false, false)
	_add_cylinder(pos + Vector3(0.0, 0.21, 0.0), 0.052, 0.036, 0.07, m_vase, false, false)
	_add_sphere(pos + Vector3(0.0, 0.28, 0.0), 0.065, m_leaf)
	_add_sphere(pos + Vector3(-0.045, 0.34,  0.02), 0.036, m_b1)
	_add_sphere(pos + Vector3( 0.045, 0.35, -0.02), 0.036, m_b2)
	_add_sphere(pos + Vector3( 0.005, 0.38,  0.01), 0.040, m_b1)


func _register_activity_slot(slot_name: String, activity: String, pos: Vector3, yaw: float, seat_height: float = 0.0) -> void:
	var marker := Marker3D.new()
	marker.name = "ActivitySlot_" + slot_name
	marker.position = pos
	marker.rotation.y = yaw
	_room_root.add_child(marker)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"marker": marker,
		"transform": marker.transform,
		"seat_height": seat_height,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> void:
	var anchor := Node3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	_room_root.add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})


# ==============================================================================
# LOW-LEVEL PBR MATERIAL & GEOMETRY HELPERS
# ==============================================================================
func _make_vietnam_tile_hoa_mat(tint: Color, tile_uv: float = 0.625) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	var alb := WorldBuilderUtils.load_tex("interiors/civilian/vietnam_tile_hoa.png")
	if alb != null:
		m.albedo_texture = alb
	else:
		m.albedo_texture = WorldBuilderUtils.load_tex("tile_floor_vn_albedo.png")
	var nrm := WorldBuilderUtils.load_tex("tile_floor_vn_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.55
	var rgh := WorldBuilderUtils.load_tex("tile_floor_vn_rough.png")
	if rgh != null:
		m.roughness_texture = rgh
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.roughness = 0.60
	else:
		m.roughness = 0.48
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(tile_uv, tile_uv, tile_uv)
	m.uv1_triplanar_sharpness = 4.5
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _gloss_mat(key: String, col: Color, rough: float = 0.45, metal: float = 0.0) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_local_mats[key] = m
	return m


func _transparent_mat(key: String, col: Color, rough: float = 0.25) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_local_mats[key] = m
	return m


func _add_box(
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	node_name: String = ""
) -> Node3D:
	return InteriorVisualUtils.add_box(_room_root, pos, size, mat, with_collider, cast_shadow, node_name)


func _add_box_to(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	node_name: String = ""
) -> Node3D:
	return InteriorVisualUtils.add_box(parent, pos, size, mat, with_collider, cast_shadow, node_name)


func _add_cylinder(
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	cast_shadow: bool = false
) -> Node3D:
	return InteriorVisualUtils.add_cyl(_room_root, pos, top_r, bot_r, height, mat, with_collider, cast_shadow, 12)


func _add_sphere(pos: Vector3, radius: float, mat: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.position = pos
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	_room_root.add_child(mi)
	return mi
