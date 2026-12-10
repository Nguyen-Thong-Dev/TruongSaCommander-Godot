extends Node
class_name NPCBrainDirector

## V10.0.0 Living Island NPC Brain Director (Metal iOS 30/60 FPS, 100% Zero-Alloc Steady-State).
## Centralizes:
## 1. Pre-allocated 16m x 16m 2D Spatial Hash Grid (flat PackedInt32Array linked lists, 10 Hz rebuild)
##    for O(1)-neighborhood queries & drop-in grid-accelerated soft NPC separation (3x3 cells).
## 2. World Stimulus Blackboard & 5-Tier Priority Reflex Stack (human latency 0.08-0.45s):
##    - P100 VEHICLE_EVADE: CommanderJeep (+Z fwd) & IslandTraffic (-Z fwd) moving corridors + horn honks
##    - P90  COMBAT_SHELTER & STORM_EMERGENCY (+ Post-Storm Rainbow Sky Viewing)
##    - P80  SPECTACLE_REACT: Bastion-P / S-400 launches & intercepts + low-flying aircraft (<100m, <145m)
##    - P70  PLAYER_SOCIAL & PHOTO_MODE: Camera pose/salute, photo-saved thanks, outfit-aware greetings
##    - P62  WEATHER_SHELTER (v9.0.0 Wind >= Beaufort 7 & Rain): Routes free-roaming outdoor civilians
##           toward nearest house porch / shelter with wind_hold_hat / rain_dash_cover / shelter_huddle
## 3. Time-Sliced Utility AI (10 NPCs/frame ~7 Hz/NPC, priority 36..42, strict duty_lock guardrails):
##    - Complete ~100-Animation Whitelist (including all +25 V10 animations -> ZERO fallback to idle!)
##    - 25+ Outdoor Bench Reservations (sit_chair -> sit_idle_relaxed) + Polite Commander Seat Yield
##    - 2-3 NPC 2-Turn Topic-Paired Conversational Clusters (MAX_CLUSTERS=6 flat pool, exact gaze lock)
##    - Contextual V10 Micro-Actions (Monument Selfie, Pagoda Incense, Midday Fan, Market/Canteen/Mil)
##    - 7-Tag Episodic Memory Recording across world events -> contextual [E] reactions
## Strict Guardrails: 0 new CharacterBody3D, 0 dynamic lights, 0 per-tick heap allocations,
## 0 Unicode emojis or non-ASCII arrows, full signal disconnect & ref cleanup in _exit_tree().

const CELL_SIZE: float = 16.0
const INV_CELL_SIZE: float = 1.0 / CELL_SIZE
const GRID_MIN_X: float = -352.0
const GRID_MIN_Z: float = -480.0
const GRID_W: int = 48
const GRID_H: int = 40
const GRID_CELLS: int = GRID_W * GRID_H
const MAX_NPCS: int = 192

const BRAIN_TICK_INTERVAL: float = 0.10 # 10 Hz spatial grid + world stimulus blackboard
const NPC_MIN_SEP_DIST: float = 0.72
const NPC_SOFT_SEP_DIST: float = 1.08

const JEEP_HALF_LEN: float = 2.05
const JEEP_HALF_WIDTH: float = 1.05
const KAMAZ_HALF_LEN: float = 3.90
const KAMAZ_HALF_WIDTH: float = 1.35

const VEHICLE_MIN_SPEED_MPS: float = 1.2
const VEHICLE_CORRIDOR_AHEAD_M: float = 14.0
const VEHICLE_CORRIDOR_LAT_MARGIN: float = 1.4
const VEHICLE_CURB_OFFSET_EXTRA: float = 2.3

const MISSILE_REACT_RADIUS_M: float = 260.0
const AIRCRAFT_MAX_ALT_M: float = 100.0
const SU30_SPECTACLE_MAX_ALT_M: float = 145.0
const AIRCRAFT_MIN_ALT_M: float = 7.5
const AIRCRAFT_REACT_RADIUS_M: float = 130.0
const PHOTO_REACT_RADIUS_M: float = 18.0
const PHOTO_MIN_VIEW_DOT: float = 0.35
const GREET_RADIUS_M: float = 8.5

const BARK_VISIBLE_DIST_SQ: float = 34.0 * 34.0
const DEFAULT_RAINBOW_SKY_POS := Vector3(160.0, 95.0, -320.0)

# V12.0.0 Time-Sliced Utility AI, Bench Pool & 2-Turn Social Cluster Constants
const UTILITY_SLICE_SIZE: int = 12 # 12 NPCs/frame -> ~5.0 Hz/NPC at 60 FPS for 144 NPCs (0 alloc!)
const UTILITY_BENCH_SEARCH_M: float = 42.0
const UTILITY_BENCH_PLAYER_RESERVE_M: float = 18.0
const UTILITY_BENCH_PLAYER_EXCLUDE_M: float = 3.5
const UTILITY_BENCH_PLAYER_YIELD_M: float = 2.6
const UTILITY_SOCIAL_SEARCH_M: float = 9.0
const UTILITY_SEAWALL_SEARCH_M: float = 38.0
const UTILITY_WATCH_ACTIVITY_M: float = 85.0
const MAX_CLUSTERS: int = 6
const MAX_CLUSTER_MEMBERS: int = 3
const CLUSTER_FLAT_SLOTS: int = MAX_CLUSTERS * MAX_CLUSTER_MEMBERS
const VBALL_COURT_CENTER := Vector3(-240.0, 2.52, -203.0)
const C295_STAND1_LOOK := Vector3(90.0, 4.8, -296.0)
const MAINLAND_PORT_CENTER := Vector3(-56.0, 2.85, -36.0)
const MONUMENT_POS := Vector3(0.0, 2.52, -135.0)
const PAGODA_YARD_POS := Vector3(110.5, 2.48, -185.0)
const MARKET_CENTER_POS := Vector3(-86.0, 2.48, -179.0)
const CANTEEN_CENTER_POS := Vector3(-218.5, 2.52, -198.0)

const WEATHER_GALE_BEAUFORT_MIN: int = 7
const WEATHER_SHELTER_REFRESH_SEC: float = 2.0

# Complete V10 Animation Whitelist (~100 valid HumanoidRigHelper.apply_pose() actions -> 0 erroneous idle fallbacks!)
const V10_NEW_ANIMATIONS: PackedStringArray = [
	"market_bargain",
	"hand_over_bag",
	"crouch_sort_produce",
	"mend_fishing_net",
	"carry_meal_tray",
	"canteen_laugh_pat",
	"hand_fan_heat",
	"hold_child_hand",
	"monument_selfie",
	"elder_taichi",
	"incense_bow",
	"laundry_hang",
	"radio_shoulder_check",
	"read_tactical_map",
	"squad_morning_jog",
	"pull_mooring_line",
	"rifle_guard_shift",
	"arms_crossed_brief",
	"binocular_sweep",
	"salute_relax",
	"wind_hold_hat",
	"rain_dash_cover",
	"wife_greet_warm",
	"wife_tie_apron",
	"sit_idle_relaxed",
]

const ANIMATION_WHITELIST: Dictionary = {
	# Core Locomotion & Base Stances
	"idle": true,
	"stand": true,
	"guard_stand": true,
	"walk": true,
	"run": true,
	"jog": true,
	"march": true,
	"jump": true,
	"fall": true,
	"swim_tread": true,
	"swim_stroke": true,
	# Social, Ceremony & Seated
	"salute": true,
	"wave": true,
	"sit_chair": true,
	"sit_talk": true,
	"sit_phone": true,
	"steer_wheel": true,
	"drink_tea": true,
	"type_radar": true,
	"type_console": true,
	"read_book": true,
	"read_book_2hand": true,
	"study_class": true,
	"study_write": true,
	"eat_meal": true,
	"sit_watch_tv": true,
	"sleep_lie": true,
	# Commander Family & Intimate Moments
	"sleep_cuddle_husband": true,
	"sleep_cuddle_wife": true,
	"kiss_forehead_giver": true,
	"kiss_forehead_receiver": true,
	"hug_wife_giver": true,
	"hug_wife_receiver": true,
	"pat_head_son": true,
	"pat_head_daughter": true,
	"pat_head_receive": true,
	"hug_kid_giver": true,
	"hug_kid_receiver": true,
	"pet_dog_crouch": true,
	# Island Work, Medical, Cultural & Training
	"play_guitar": true,
	"meditate_pray": true,
	"cook_stir": true,
	"cook_stir_2hand": true,
	"sort_fish": true,
	"sort_mail": true,
	"water_garden": true,
	"repair_weld": true,
	"examine_med": true,
	"doctor_exam": true,
	"inspect_cargo": true,
	"inspect_sandtable": true,
	"sweep_broom": true,
	"fish_cast_reel": true,
	"chalk_teach": true,
	"binoculars_look": true,
	"marshall_dual_wave": true,
	"pull_up": true,
	"pull_up_high": true,
	"parallel_dips": true,
	"pushup": true,
	"climb_obstacle": true,
	"volleyball_play": true,
	"volleyball_dig": true,
	"volleyball_set": true,
	"kid_play_bounce": true,
	# Brain Director Reflex & Micro-Animations
	"talk_pair": true,
	"patrol_talk": true,
	"listen_nod": true,
	"watch_sky": true,
	"point_sky": true,
	"dodge_sidestep": true,
	"photo_pose": true,
	"check_phone": true,
	"stretch_relax": true,
	"shelter_huddle": true,
	"cheer_clap": true,
	# V10 +25 Vietnamese Coastal Life, Military Duty, Family & Weather Animations
	"market_bargain": true,
	"hand_over_bag": true,
	"crouch_sort_produce": true,
	"mend_fishing_net": true,
	"carry_meal_tray": true,
	"canteen_laugh_pat": true,
	"hand_fan_heat": true,
	"hold_child_hand": true,
	"monument_selfie": true,
	"elder_taichi": true,
	"incense_bow": true,
	"laundry_hang": true,
	"radio_shoulder_check": true,
	"read_tactical_map": true,
	"squad_morning_jog": true,
	"pull_mooring_line": true,
	"rifle_guard_shift": true,
	"arms_crossed_brief": true,
	"binocular_sweep": true,
	"salute_relax": true,
	"wind_hold_hat": true,
	"rain_dash_cover": true,
	"wife_greet_warm": true,
	"wife_tie_apron": true,
	"sit_idle_relaxed": true,
	# V12.0.0 Bilateral Handshake Poses
	"handshake_giver": true,
	"handshake_receiver": true,
	"handshake_bow_seated": true,
	"sit_handshake": true,
	"bed_handshake": true,
}

# Pre-baked safe coastal seawall lookouts (100% clear of roads & water) + matching outward sea gaze vectors
const SEAWALL_LOOKOUTS: PackedVector3Array = [
	Vector3(-204.0, 2.65, -135.0), # Fishing Lock Quay West
	Vector3(-178.0, 2.65, -135.0), # Fishing Lock Quay East
	Vector3(-150.0, 2.48, -139.0), # Coastal Promenade West (South of Kamaz lane)
	Vector3(-110.0, 2.52, -112.0), # South Coastal Sports Park Seawall
	Vector3(-76.0,  2.85, -44.0),  # Mainland Port West Edge
	Vector3(-38.0,  2.85, -44.0),  # Mainland Port East Edge
	Vector3(-16.0,  2.52, -108.0), # Central Plaza South Promenade
	Vector3( 34.0,  2.52, -102.0), # Naval Pier SE Overlook
	Vector3( 88.0,  2.48, -126.0), # SE Coastal Terrace
	Vector3(-212.0, 2.48, -158.0), # Town West Seawall
]
const SEAWALL_LOOK_DIRS: PackedVector3Array = [
	Vector3( 0.0,  0.0,  1.0),
	Vector3( 0.0,  0.0,  1.0),
	Vector3( 0.0,  0.0,  1.0),
	Vector3( 0.0,  0.0,  1.0),
	Vector3(-0.35, 0.0,  0.94),
	Vector3( 0.35, 0.0,  0.94),
	Vector3( 0.0,  0.0,  1.0),
	Vector3( 0.45, 0.0,  0.89),
	Vector3( 0.25, 0.0,  0.97),
	Vector3(-1.0,  0.0,  0.0),
]

const PORT_WATCH_SPOTS: PackedVector3Array = [
	Vector3(-64.0, 2.85, -39.5),
	Vector3(-52.0, 2.85, -39.5),
	Vector3(-43.0, 2.85, -40.5),
]
const AIRFIELD_WATCH_SPOTS: PackedVector3Array = [
	Vector3(62.0, 2.52, -252.0),
	Vector3(70.0, 2.52, -252.0),
	Vector3(82.0, 2.52, -252.0),
]

const BARK_SEAT_YIELD_MIL: PackedStringArray = [
	"Kính mời Thủ Trưởng ngồi ạ!",
	"Báo cáo, mời Thủ Trưởng ngồi nghỉ chân ạ!",
]
const BARK_SEAT_YIELD_CIV: PackedStringArray = [
	"Mời Thủ Trưởng ngồi nghỉ chân ạ!",
	"Chào Thủ Trưởng, mời Thủ Trưởng ngồi hóng gió biển ạ!",
]
const BARK_SEAT_YIELD_FAMILY_WIFE: PackedStringArray = [
	"Anh Quốc Thông ngồi đây nghỉ chân cùng em đi anh ơi!",
	"Anh Quốc Thông mới đi tuần về à? Ngồi đây hóng gió biển cho mát nhé anh!",
]
const BARK_SEAT_YIELD_FAMILY_KIDS: PackedStringArray = [
	"Bố ơi! Bố ngồi đây nghỉ chân với con đi ạ!",
	"Bố Quốc Thông ngồi đây hóng gió biển cho đỡ mệt bố nhé!",
]

# 5 Topic-Paired 2-Turn Vietnamese Social Cluster Banks (Turn-1 Statement <-> Exact Matching Turn-2 Reply)
const CL_T0_TURN1: PackedStringArray = [
	"Gió biển hôm nay thổi mát rượi, sóng ngoài khơi nhìn êm quá bạn nhỉ!",
	"Mùa này nắng Trường Sa rực rỡ nhưng chiều xuống gió biển dịu hẳn!",
]
const CL_T0_TURN2: PackedStringArray = [
	"Đúng rồi, nắng đẹp trời trong thế này ra dạo bờ kè thích thật đấy!",
	"Công nhận, cây Bàng Vuông với Phong Ba xanh um nên đứng dưới bóng mát lắm!",
]

const CL_T1_TURN1: PackedStringArray = [
	"Nghe tin tàu HQ-571 chuyến này chở nhiều rau quả tươi và thư tay đất liền lắm!",
	"Mỗi lần thấy tàu vận tải HQ-571 kéo còi cập cảng là cả đảo lại rộn ràng hẳn lên!",
]
const CL_T1_TURN2: PackedStringArray = [
	"Thế hả, lát nữa ra cầu cảng đón tàu xem có bưu kiện từ gia đình gửi ra không!",
	"Đúng thật, tình cảm hậu phương đất liền gửi ra tiếp thêm bao nhiêu sức mạnh!",
]

const CL_T2_TURN1: PackedStringArray = [
	"Hôm nay máy bay C-295M 8901 bay qua đường băng 09/27 nghe tiếng động cơ khí thế quá!",
	"Bạn đã xem máy bay C-295M mở cửa khoang sau bốc hàng ở sân đỗ Stand 1 chưa?",
]
const CL_T2_TURN2: PackedStringArray = [
	"Có cầu hàng không C-295M nối đất liền, hàng tiếp tế với y tế khẩn cấp nhanh gọn hẳn!",
	"Rồi nhé, anh em kỹ thuật với xe dẫn đường làm việc nhịp nhàng chuyên nghiệp lắm!",
]

const CL_T3_TURN1: PackedStringArray = [
	"Chiều nay 16h30 ra sân thị trấn cổ vũ trận bóng chuyền 3v3 đèn pha nhé!",
	"Sân bóng chuyền ven biển chiều tối nào cũng đông vui nhất đảo luôn ấy!",
]
const CL_T3_TURN2: PackedStringArray = [
	"Nhất định rồi, mấy anh Lữ đoàn 147 với anh em ngư dân đập bóng căng lắm!",
	"Ừ, vừa hóng gió biển mát vừa reo hò cổ vũ xong ai cũng thấy khỏe khoắn hẳn!",
]

const CL_T4_TURN1: PackedStringArray = [
	"Tối qua bạn gọi điện về đất liền thăm nhà chưa, ngoài ấy mọi người khỏe cả chứ?",
	"Sống ở Trường Sa xa quê nhưng có bà con và đồng đội quây quần thấy ấm lòng thật!",
]
const CL_T4_TURN2: PackedStringArray = [
	"Cảm ơn bạn, mình mới gọi về xong — nghe kể đảo mình khang trang mà gia đình mừng lắm!",
	"Chuẩn luôn, tối cuối tuần lại tụ tập Nhà Văn Hóa nghe đàn guitar hát về đất liền nhé!",
]

# Launch site elevated sky targets for missile launches
const SITE_LAUNCH_SKY_POS: Dictionary = {
	"bastion_se": Vector3(178.0, 74.0, -133.5),
	"s400_nw": Vector3(-231.0, 96.0, -282.0),
	"s400_ne": Vector3(231.0, 96.0, -280.0),
}

# Pre-allocated Vietnamese bark pools (0 runtime string allocations!)
const BARK_EVADE_JEEP_MIL: PackedStringArray = [
	"Nhường đường xe Thủ Trưởng ạ!",
	"Báo cáo, nhường đường xe Chỉ Huy!",
	"Xe Thủ Trưởng tới, né sang lề ngay!",
]
const BARK_EVADE_JEEP_CIV: PackedStringArray = [
	"Tránh sang lề nhường xe Thủ Trưởng nhé!",
	"Xe Thủ Trưởng tới, bước lên vỉa hè nào!",
	"Chào Thủ Trưởng, bà con nhường đường ạ!",
]
const BARK_EVADE_JEEP_FAMILY_WIFE: PackedStringArray = [
	"Anh Quốc Thông lái xe cẩn thận nhé, em tránh sang lề đây!",
	"Anh ơi đi xe chậm thôi nhé, em nhường đường cho xe anh đây!",
]
const BARK_EVADE_JEEP_FAMILY_KIDS: PackedStringArray = [
	"Bố ơi lái xe cẩn thận nhé, con né sang vỉa hè đây!",
	"Xe Jeep của bố kìa! Con tránh sang lề ngay bố ơi!",
]
const BARK_EVADE_TRAFFIC_MIL: PackedStringArray = [
	"Nhường đường xe quân sự!",
	"Xe vận tải đang tới, né sang lề!",
	"Cẩn thận xe công vụ đi qua!",
]
const BARK_EVADE_TRAFFIC_CIV: PackedStringArray = [
	"Xe tới kìa, bước lên lề đường nhé!",
	"Cẩn thận xe quân sự đang chạy qua!",
	"Nhường đường cho xe chở hàng nào!",
]

const BARK_COMBAT_SHELTER_CIV: PackedStringArray = [
	"Báo động chiến đấu! Bà con mau vào nơi trú ẩn an toàn!",
	"Khẩn cấp! Mọi người nhanh chóng vào dưới mái che tránh ngay!",
	"Bộ đội vào vị trí chiến đấu rồi, bà con vào khu an toàn thôi!",
]
const BARK_COMBAT_SHELTER_CHILD: PackedStringArray = [
	"Còi báo động vang rồi! Cháu chạy vào chỗ trú ẩn ngay!",
	"Nhanh lên các bạn ơi, vào mái hiên trú an toàn nào!",
]

const BARK_STORM_STAGE1_MIL: PackedStringArray = [
	"Cảnh báo bão cấp mạnh! Kiểm tra chằng chống ngay!",
	"Gió giật tăng dần rồi, khẩn trương đưa trang bị vào mái che!",
]
const BARK_STORM_STAGE1_CIV: PackedStringArray = [
	"Trạm khí tượng báo bão! Mau thu dọn đồ vào hiên nhà thôi!",
	"Gió biển nổi lớn quá, bà con nhanh tay tránh bão nhé!",
]
const BARK_STORM_STAGE1_CHILD: PackedStringArray = [
	"Bão sắp tới rồi, cháu chạy nhanh về dưới hiên nhà đây!",
]
const BARK_STORM_HOLD: PackedStringArray = [
	"Sóng gió lên cao rồi, đứng sát dưới mái hiên cho an toàn!",
	"Bão đổ bộ mạnh quá! Cứ giữ vững chỗ trú chờ bão tan!",
	"Mưa rào trắng trời rồi, bà con yên tâm trú dưới mái nhé!",
]
const BARK_WIND_GALE_CIV: PackedStringArray = [
	"Gió biển thổi mạnh cấp 7 rồi, giữ chặt nón kẻo bay!",
	"Gió giật ngoài khơi lớn quá, mau về dưới mái hiên thôi!",
	"Gió Trường Sa lên mạnh lắm, bà con né vào hiên nhà cho an toàn!",
]
const BARK_RAIN_SHELTER_CIV: PackedStringArray = [
	"Trời đổ mưa rồi! Mau chạy vào mái hiên trú cho khỏi ướt!",
	"Mưa biển kéo tới nhanh quá, bà con chạy vào hiên nhà tránh mưa nhé!",
	"Hạt mưa nặng quá, về mái hiên chờ ngớt mưa thôi nào!",
]

const BARK_RAINBOW_CHILD: PackedStringArray = [
	"A! Cầu vồng bảy sắc đẹp quá trời luôn!",
	"Nhìn lên trời kìa! Cầu vồng khổng lồ trên đảo mình đẹp quá!",
]
const BARK_RAINBOW_CIV: PackedStringArray = [
	"Bão tan rồi! Cầu vồng bắc ngang Trường Sa rực rỡ quá!",
	"Trời quang mây tạnh, đảo mình qua bão an toàn tuyệt đối rồi!",
]
const BARK_RAINBOW_MIL: PackedStringArray = [
	"Qua bão an toàn! Cầu vồng trên biển Trường Sa hùng vĩ quá!",
	"Nắng lên rồi, cầu vồng đẹp quá các đồng chí ơi!",
]

const BARK_MISSILE_LAUNCH_BASTION_MIL: PackedStringArray = [
	"Tên lửa Bastion-P phóng lạnh uy lực quá!",
	"P-800 Oniks rời ống phóng xuất sắc!",
]
const BARK_MISSILE_LAUNCH_BASTION_CIV: PackedStringArray = [
	"Oa! Tên lửa bờ bay vút lên trời kìa!",
	"Hùng tráng quá! Lá chắn thép bảo vệ biển đảo!",
]
const BARK_MISSILE_LAUNCH_S400_MIL: PackedStringArray = [
	"S-400 khai hỏa đánh chặn mục tiêu trên không!",
	"48N6E3 phóng thẳng đứng chuẩn xác quá!",
]
const BARK_MISSILE_LAUNCH_S400_CIV: PackedStringArray = [
	"Nhìn kìa! Tên lửa phòng không S-400 phóng vút lên mây!",
	"Oai hùng quá, bầu trời Trường Sa bất khả xâm phạm!",
]

const BARK_MISSILE_HIT_S400: PackedStringArray = [
	"Đánh chặn trúng đích rồi! Hoan hô bộ đội Phòng không Trường Sa!",
	"Trúng mục tiêu trên không! Tuyệt vời quá các chiến sĩ ơi!",
	"Hoan hô S-400! Quá chuẩn xác!",
]
const BARK_MISSILE_HIT_BASTION: PackedStringArray = [
	"Trúng mục tiêu ngoài khơi! Hoan hô tên lửa bờ Bastion-P!",
	"Cột nước dựng cao quá! Bách phát bách trúng!",
	"Hoan hô các chiến sĩ tên lửa Hải quân!",
]
const BARK_MISSILE_MISS: PackedStringArray = [
	"Tên lửa tự hủy an toàn trên biển rồi!",
]

const BARK_AIRCRAFT_C295M: PackedStringArray = [
	"Máy bay C-295M tiếp tế đất liền bay qua kìa!",
	"Nhìn kìa, C-295M 8901 mang quà từ đất liền ra đảo!",
]
const BARK_AIRCRAFT_AEWC: PackedStringArray = [
	"Máy bay cảnh báo sớm C-295 AEW&C xuất kích tuần tra!",
	"AEW&C 8904 canh giữ bầu trời Trường Sa oai phong quá!",
]
const BARK_AIRCRAFT_CASA: PackedStringArray = [
	"CASA-212 tuần thám biển đảo đang bay qua đầu kìa!",
	"Máy bay tuần tra CASA-212 bay đẹp quá!",
]
const BARK_AIRCRAFT_EC225: PackedStringArray = [
	"Trực thăng EC-225 bay ngang Trường Sa đẹp quá!",
	"Nghe tiếng cánh quạt EC-225 là thấy khí thế hẳn!",
]
const BARK_AIRCRAFT_VN8618: PackedStringArray = [
	"Trực thăng VN-8618 đang bay tiếp tế Nhà Giàn DK1/15 kìa!",
	"Chúc kíp bay VN-8618 hoàn thành nhiệm vụ an toàn!",
]
const BARK_AIRCRAFT_SU30: PackedStringArray = [
	"Tiêm kích Su-30MK2 cất cánh rồi!",
	"Tiêm kích Su-30MK2 cất cánh rồi! Hổ Mang Chúa oai phong quá!",
]

const BARK_PHOTO_THANKS_MIL: PackedStringArray = [
	"Cảm ơn Thủ Trưởng chụp tặng anh em tấm ảnh kỷ niệm đẹp quá!",
	"Tuyệt quá Thủ Trưởng ơi, bức ảnh Trường Sa thật tự hào!",
]
const BARK_PHOTO_THANKS_CIV: PackedStringArray = [
	"Cảm ơn Thủ Trưởng! Tấm hình kỷ niệm Trường Sa đẹp quá chừng!",
	"Đẹp quá Thủ Trưởng ơi, chụp xong nhớ lưu vào Album nhé!",
]
const BARK_PHOTO_THANKS_CHILD: PackedStringArray = [
	"Cháu cảm ơn chú Thủ Trưởng chụp ảnh đẹp quá ạ!",
]
const BARK_PHOTO_THANKS_FAMILY_WIFE: PackedStringArray = [
	"Cảm ơn anh Quốc Thông! Ảnh gia đình mình giữa Trường Sa đẹp quá anh ơi!",
	"Anh chụp khéo quá, tối về nhà cho hai con xem ngay nhé anh!",
]
const BARK_PHOTO_THANKS_FAMILY_KIDS: PackedStringArray = [
	"Con cảm ơn bố chụp ảnh đẹp quá bố ơi!",
	"Oa bố chụp ảnh xịn quá, lưu vào Album gia đình mình nhé bố!",
]

# Outfit-aware natural Commander greetings (0=ceremonial white, 1=khaki, 2=marine camo, 3=casual)
const BARK_GREET_OUTFIT0_MIL: PackedStringArray = [
	"Báo cáo Thủ Trưởng! Bộ lễ phục trắng Hải quân trang nghiêm quá!",
	"Nghiêm! Chào Thủ Trưởng mặc lễ phục trắng đi kiểm tra đảo!",
]
const BARK_GREET_OUTFIT0_CIV: PackedStringArray = [
	"Chào Thủ Trưởng! Hôm nay Thủ Trưởng mặc lễ phục trắng oai phong quá!",
	"Kính chào Thủ Trưởng! Bộ lễ phục trắng nổi bật giữa nắng biển quá!",
]
const BARK_GREET_OUTFIT0_CHILD: PackedStringArray = [
	"Cháu chào chú Thủ Trưởng mặc áo trắng đẹp như sĩ quan Hải quân ạ!",
]

const BARK_GREET_OUTFIT1_MIL: PackedStringArray = [
	"Báo cáo Thủ Trưởng! Chúc Thủ Trưởng buổi đi thị sát thật hiệu quả!",
	"Nghiêm! Đơn vị chào Thủ Trưởng đi công tác địa bàn!",
]
const BARK_GREET_OUTFIT1_CIV: PackedStringArray = [
	"Chào anh Thủ Trưởng đi thị sát! Hôm nay nắng biển đẹp quá!",
	"Chào Thủ Trưởng! Bà con rất phấn khởi thấy Thủ Trưởng đi thăm đảo!",
]
const BARK_GREET_OUTFIT1_CHILD: PackedStringArray = [
	"Cháu chào chú Thủ Trưởng ạ! Chú đi thăm các chú bộ đội ạ?",
]

const BARK_GREET_OUTFIT2_MIL: PackedStringArray = [
	"Báo cáo Thủ Trưởng! Bộ rằn ri HQĐB sẵn sàng ra thao trường cùng anh em ạ!",
	"Chào Thủ Trưởng! Mặc dã chiến rằn ri khí thế chiến đấu quá!",
]
const BARK_GREET_OUTFIT2_CIV: PackedStringArray = [
	"Chào Thủ Trưởng! Mặc đồ rằn ri ra kiểm tra trận địa trông khỏe khoắn quá!",
]
const BARK_GREET_OUTFIT2_CHILD: PackedStringArray = [
	"Oa! Chú Thủ Trưởng mặc áo rằn ri giống các chú đặc công biển quá!",
]

const BARK_GREET_OUTFIT3_MIL: PackedStringArray = [
	"Chào Thủ Trưởng! Giờ nghỉ Thủ Trưởng đi dạo hóng gió biển mát quá ạ!",
	"Chúc Thủ Trưởng buổi dạo đảo thư giãn thật thoải mái!",
]
const BARK_GREET_OUTFIT3_CIV: PackedStringArray = [
	"Chào anh Thủ Trưởng mặc thường phục đi dạo! Ghé uống ly trà đá nhé!",
	"Chào Thủ Trưởng! Chiều nay gió biển mát, Thủ Trưởng dạo đảo vui vẻ ạ!",
]
const BARK_GREET_OUTFIT3_CHILD: PackedStringArray = [
	"Cháu chào chú Thủ Trưởng đi dạo mát ạ!",
]

const BARK_GREET_MONK: PackedStringArray = [
	"A Di Đà Phật! Chào Thủ Trưởng, chúc quân dân toàn đảo bình an!",
]
const BARK_GREET_FAMILY_WIFE_O0: PackedStringArray = [
	"Anh Quốc Thông hôm nay mặc lễ phục trắng bảnh quá! Nhớ giữ gìn sức khỏe nhé anh!",
	"Anh ơi đi kiểm tra đảo về sớm ăn cơm cùng ba mẹ con nhé!",
]
const BARK_GREET_FAMILY_WIFE_O1: PackedStringArray = [
	"Anh Quốc Thông đi thị sát có mệt không anh? Về nhà em pha trà nóng cho nhé!",
	"Anh ơi đi thăm đơn vị xong ghé sân bóng chuyền xem Quốc Minh đánh bóng nha!",
]
const BARK_GREET_FAMILY_WIFE_O2: PackedStringArray = [
	"Anh Quốc Thông mặc rằn ri ra thao trường khí thế quá! Nhớ uống đủ nước nhé anh!",
	"Anh ơi mặc đồ dã chiến đi tập với bộ đội cẩn thận nắng gió nha anh!",
]
const BARK_GREET_FAMILY_WIFE_O3: PackedStringArray = [
	"Anh Quốc Thông đi dạo hóng gió biển với em và hai con nhé!",
	"Chiều nay gió biển mát quá anh ơi, mình ghé Quán Nước Mở làm ly trà đá nha!",
]
const BARK_GREET_FAMILY_SON: PackedStringArray = [
	"Bố ơi! Hôm nay trên lớp THCS con vừa được điểm 10 môn Địa lý Biển Đảo đấy ạ!",
	"Bố ơi chiều 16h30 bố nhớ ra sân thị trấn xem con đánh bóng chuyền 3v3 nhé!",
	"Chào bố! Bố đi thị sát xong nhớ về ăn cơm tối cùng mẹ và hai anh em nhé bố!",
]
const BARK_GREET_FAMILY_DAUGHTER: PackedStringArray = [
	"Bố ơi! Hôm nay ở lớp con được cô khen viết chữ đẹp lắm ạ!",
	"Bố ơi chiều nay bố đi dạo bờ biển với mẹ và hai anh em nhé!",
	"A bố Quốc Thông kìa! Bố đi làm có mệt không bố ơi?",
]

# --- Spatial Hash Grid (100% flat pre-allocated PackedInt32Array, zero heap allocs!) ---
var _cell_heads: PackedInt32Array = PackedInt32Array()
var _npc_next: PackedInt32Array = PackedInt32Array()
var _npc_cell: PackedInt32Array = PackedInt32Array()
var _slot_cap: int = 0

# --- Per-NPC Flat Cooldown & State Tables ---
var _npc_greet_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_spectacle_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_evade_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_photo_active: PackedByteArray = PackedByteArray()
var _npc_photo_seen: PackedByteArray = PackedByteArray()
var _npc_seat_idx: PackedInt32Array = PackedInt32Array()
var _npc_cluster_id: PackedInt32Array = PackedInt32Array()
var _npc_utility_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_last_util_t: PackedFloat32Array = PackedFloat32Array()

# --- Cached Outdoor Bench Pool (discovered ONCE from "sittable_anchors", 0 per-frame scans!) ---
var _seats_discovered: bool = false
var _seat_count: int = 0
var _seat_pos: PackedVector3Array = PackedVector3Array()
var _seat_yaw: PackedFloat32Array = PackedFloat32Array()
var _seat_height: PackedFloat32Array = PackedFloat32Array()
var _seat_occupants: Array[IslandNPC] = []
var _seat_occ_npc_i: PackedInt32Array = PackedInt32Array()

# --- Fixed 2-3 NPC Social Cluster Pool (MAX_CLUSTERS = 6, flat typed arrays, 0 alloc!) ---
var _cl_active: PackedByteArray = PackedByteArray()
var _cl_topic: PackedInt32Array = PackedInt32Array()
var _cl_variant: PackedInt32Array = PackedInt32Array()
var _cl_timer: PackedFloat32Array = PackedFloat32Array()
var _cl_member_cnt: PackedInt32Array = PackedInt32Array()
var _cl_center: PackedVector3Array = PackedVector3Array()
var _cl_turn1_spoken: PackedByteArray = PackedByteArray()
var _cl_turn2_spoken: PackedByteArray = PackedByteArray()
var _cl_members: PackedInt32Array = PackedInt32Array()
var _cl_member_pos: PackedVector3Array = PackedVector3Array()

# --- Pre-allocated Reusable Scratch Buffers (0 runtime allocs!) ---
var _query_idx_buf: PackedInt32Array = PackedInt32Array()
var _veh_buf: Array[Dictionary] = []

# --- Owned / Bound References (cleared cleanly in _exit_tree -> 0 ObjectDB leaks!) ---
var _npcs: Array[IslandNPC] = []
var _npc_count: int = 0
var _player: Node3D = null
var _jeep: Node3D = null
var _kamaz: Node3D = null
var _traffic: Node3D = null
var _c295_transport: Node3D = null
var _c295_aewc: Node3D = null
var _casa212: Node3D = null
var _helicopter: Node3D = null
var _dk1_heli: Node3D = null
var _su30_1: Node3D = null
var _su30_2: Node3D = null
var _su30_lookup_cd: float = 0.0
var _missile_sim: Node = null
var _living_ai: Node = null
var _rainbow_mesh: Node3D = null
var _surface_fleet: Node3D = null

var _game_state: Node = null
var _life_events: Node = null
var _interior_mgr: Node = null

# --- Runtime Blackboard & Timers ---
var _tick_accum: float = 0.0
var _elapsed_t: float = 0.0
var _shelter_refresh_accum: float = 0.0
var _combat_alert_active: bool = false
var _garrison_order: String = ""
var _storm_stage: int = 0
var _storm_memory_recorded: bool = false
var _rainbow_active: bool = false
var _was_photo_mode_open: bool = false
var _was_cinematic_playing: bool = false
var _weather_is_wet: bool = false
var _weather_is_gale: bool = false
var _weather_beaufort: int = 2
var _weather_shelter_active: bool = false
var _weather_shelter_accum: float = 0.0
var _global_weather_bark_cd: float = 0.0
var _weather_sync_accum: float = 0.0
var _utility_cursor: int = 0
var _prev_c295_phase: int = -1
var _last_c295_arrival_mem_t: float = -999.0
var _prev_vball_active: bool = false
var _last_vball_mem_t: float = -999.0
var _cluster_topic_cycle: int = 0

var _active_missile_watch_timer: float = 0.0
var _active_missile_idx: int = -1
var _active_missile_look_pos: Vector3 = Vector3(0.0, 95.0, -220.0)
var _last_missile_site_pos: Vector3 = Vector3.ZERO
var _has_last_missile_site: bool = false

var _global_greet_cd: float = 3.0
var _global_evade_bark_cd: float = 0.0
var _global_aircraft_bark_cd: float = 0.0
var _last_rainbow_trigger_t: float = -10.0
var _bark_cycle: int = 0


func _init() -> void:
	_ensure_buffers_allocated(MAX_NPCS)


func _ready() -> void:
	_ensure_buffers_allocated(maxi(MAX_NPCS, _npcs.size()))
	_ensure_autoloads_connected()
	_discover_outdoor_seats_once()
	if not _npcs.is_empty():
		_rebuild_spatial_grid()


func _exit_tree() -> void:
	_disconnect_all_signals()
	# Detach without mutating caller's LivingIslandAI.npcs array
	var empty_npcs: Array[IslandNPC] = []
	_npcs = empty_npcs
	_npc_count = 0

	_player = null
	_jeep = null
	_kamaz = null
	_traffic = null
	_c295_transport = null
	_c295_aewc = null
	_casa212 = null
	_helicopter = null
	_dk1_heli = null
	_su30_1 = null
	_su30_2 = null
	_su30_lookup_cd = 0.0
	_missile_sim = null
	_living_ai = null
	_rainbow_mesh = null
	_surface_fleet = null
	_game_state = null
	_life_events = null
	_interior_mgr = null

	_veh_buf.clear()
	_cell_heads.clear()
	_npc_next.clear()
	_npc_cell.clear()
	_npc_greet_cd.clear()
	_npc_spectacle_cd.clear()
	_npc_evade_cd.clear()
	_npc_photo_active.clear()
	_npc_photo_seen.clear()
	_npc_seat_idx.clear()
	_npc_cluster_id.clear()
	_npc_utility_cd.clear()
	_npc_last_util_t.clear()
	_query_idx_buf.clear()

	_seat_pos.clear()
	_seat_yaw.clear()
	_seat_height.clear()
	_seat_occupants.clear()
	_seat_occ_npc_i.clear()
	_seat_count = 0
	_seats_discovered = false

	_cl_active.clear()
	_cl_topic.clear()
	_cl_variant.clear()
	_cl_timer.clear()
	_cl_member_cnt.clear()
	_cl_center.clear()
	_cl_turn1_spoken.clear()
	_cl_turn2_spoken.clear()
	_cl_members.clear()
	_cl_member_pos.clear()
	_slot_cap = 0


# ==============================================================================
# BUFFER ALLOCATION (ONE-TIME ONLY, ZERO ALLOCATIONS DURING GAMEPLAY)
# ==============================================================================
func _ensure_buffers_allocated(min_npcs: int) -> void:
	if _cell_heads.size() != GRID_CELLS:
		_cell_heads.resize(GRID_CELLS)
		_cell_heads.fill(-1)

	if _cl_active.size() != MAX_CLUSTERS:
		_cl_active.resize(MAX_CLUSTERS)
		_cl_active.fill(0)
		_cl_topic.resize(MAX_CLUSTERS)
		_cl_topic.fill(0)
		_cl_variant.resize(MAX_CLUSTERS)
		_cl_variant.fill(0)
		_cl_timer.resize(MAX_CLUSTERS)
		_cl_timer.fill(0.0)
		_cl_member_cnt.resize(MAX_CLUSTERS)
		_cl_member_cnt.fill(0)
		_cl_center.resize(MAX_CLUSTERS)
		_cl_turn1_spoken.resize(MAX_CLUSTERS)
		_cl_turn1_spoken.fill(0)
		_cl_turn2_spoken.resize(MAX_CLUSTERS)
		_cl_turn2_spoken.fill(0)
		_cl_members.resize(CLUSTER_FLAT_SLOTS)
		_cl_members.fill(-1)
		_cl_member_pos.resize(CLUSTER_FLAT_SLOTS)

	if _veh_buf.is_empty():
		for _i in range(5):
			_veh_buf.append({
				"pos": Vector3.ZERO,
				"fwd": Vector3(0.0, 0.0, -1.0),
				"speed": 0.0,
				"half_len": 3.8,
				"half_width": 1.3,
				"is_jeep": false,
			})

	var want_cap := maxi(MAX_NPCS, min_npcs)
	if _slot_cap >= want_cap:
		return
	var prev_cap := _slot_cap
	_slot_cap = want_cap
	_npc_next.resize(_slot_cap)
	_npc_cell.resize(_slot_cap)
	_npc_greet_cd.resize(_slot_cap)
	_npc_spectacle_cd.resize(_slot_cap)
	_npc_evade_cd.resize(_slot_cap)
	_npc_photo_active.resize(_slot_cap)
	_npc_photo_seen.resize(_slot_cap)
	_npc_seat_idx.resize(_slot_cap)
	_npc_cluster_id.resize(_slot_cap)
	_npc_utility_cd.resize(_slot_cap)
	_npc_last_util_t.resize(_slot_cap)
	_query_idx_buf.resize(_slot_cap)
	for i in range(prev_cap, _slot_cap):
		_npc_next[i] = -1
		_npc_cell[i] = -1
		_npc_greet_cd[i] = 2.0 + float((i * 7) % 5)
		_npc_spectacle_cd[i] = 0.0
		_npc_evade_cd[i] = 0.0
		_npc_photo_active[i] = 0
		_npc_photo_seen[i] = 0
		_npc_seat_idx[i] = -1
		_npc_cluster_id[i] = -1
		_npc_utility_cd[i] = 1.5 + float((i * 11) % 7)
		_npc_last_util_t[i] = 0.0
		_query_idx_buf[i] = -1


# ==============================================================================
# PUBLIC LIFECYCLE & WORLD BINDING API
# ==============================================================================
func setup(npcs_ref: Array[IslandNPC], player_ref: Node3D) -> void:
	_npcs = npcs_ref
	if player_ref != null:
		_player = player_ref
	_npc_count = _npcs.size()
	_ensure_buffers_allocated(maxi(MAX_NPCS, _npc_count))
	for s in range(_seat_count):
		_seat_occupants[s] = null
		_seat_occ_npc_i[s] = -1
	_cl_active.fill(0)
	_cl_members.fill(-1)
	for i in range(_npc_count):
		_npc_greet_cd[i] = 2.0 + float((i * 7) % 6)
		_npc_spectacle_cd[i] = 0.0
		_npc_evade_cd[i] = 0.0
		_npc_photo_active[i] = 0
		_npc_photo_seen[i] = 0
		_npc_seat_idx[i] = -1
		_npc_cluster_id[i] = -1
		_npc_utility_cd[i] = 1.5 + float((i * 11) % 7)
		_npc_last_util_t[i] = _elapsed_t
	_utility_cursor = 0
	_discover_outdoor_seats_once()
	_rebuild_spatial_grid()


func bind_world_refs(ctx: Dictionary) -> void:
	if ctx.has("player"):
		_player = ctx.get("player") as Node3D
	if ctx.has("jeep"):
		_disconnect_jeep()
		_jeep = ctx.get("jeep") as Node3D
		_connect_jeep()
	if ctx.has("kamaz") or ctx.has("kamaz_truck"):
		_disconnect_kamaz()
		_kamaz = (ctx.get("kamaz_truck") if ctx.has("kamaz_truck") else ctx.get("kamaz")) as Node3D
		_connect_kamaz()
	if ctx.has("traffic"):
		_disconnect_traffic()
		_traffic = ctx.get("traffic") as Node3D
		_connect_traffic()
	if ctx.has("c295_transport"):
		_disconnect_c295()
		_c295_transport = ctx.get("c295_transport") as Node3D
		_connect_c295()
	if ctx.has("c295_aewc"):
		_c295_aewc = ctx.get("c295_aewc") as Node3D
	if ctx.has("casa212"):
		_casa212 = ctx.get("casa212") as Node3D
	if ctx.has("helicopter"):
		_helicopter = ctx.get("helicopter") as Node3D
	if ctx.has("dk1_heli"):
		_dk1_heli = ctx.get("dk1_heli") as Node3D
	if ctx.has("su30_1"):
		_su30_1 = ctx.get("su30_1") as Node3D
	if ctx.has("su30_2"):
		_su30_2 = ctx.get("su30_2") as Node3D
	if ctx.has("su30_squadron"):
		var sq := ctx.get("su30_squadron") as Node
		if sq != null and is_instance_valid(sq) and sq.has_method("get_jet_node"):
			if _su30_1 == null:
				_su30_1 = sq.call("get_jet_node", 0) as Node3D
			if _su30_2 == null:
				_su30_2 = sq.call("get_jet_node", 1) as Node3D
	if ctx.has("missile_sim"):
		_disconnect_missile_sim()
		_missile_sim = ctx.get("missile_sim") as Node
		_connect_missile_sim()
	if ctx.has("living_ai"):
		_living_ai = ctx.get("living_ai") as Node
	if ctx.has("rainbow_mesh"):
		_rainbow_mesh = ctx.get("rainbow_mesh") as Node3D
	if ctx.has("surface_fleet"):
		_surface_fleet = ctx.get("surface_fleet") as Node3D

	if is_inside_tree():
		_ensure_autoloads_connected()


func reset_for_session() -> void:
	_npc_count = _npcs.size()
	if _npc_count > _slot_cap:
		_ensure_buffers_allocated(_npc_count)
	for cid in range(MAX_CLUSTERS):
		if _cl_active[cid] != 0:
			_dissolve_cluster(cid, false)
		_cl_active[cid] = 0
		_cl_member_cnt[cid] = 0
		_cl_timer[cid] = 0.0
		_cl_turn1_spoken[cid] = 0
		_cl_turn2_spoken[cid] = 0
	_cl_members.fill(-1)

	for s in range(_seat_count):
		var occ := _seat_occupants[s]
		_release_seat_slot(s)
		if occ != null and is_instance_valid(occ):
			occ.clear_brain_reflex("utility_seat")

	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc != null and is_instance_valid(npc):
			npc.clear_brain_reflex()
			npc.clear_speech_bubble()
			npc.clear_episodic_memory()
			npc._gaze_override_timer = 0.0
			npc._gaze_override_priority = 0
			npc._reaction_timer = 0.0
			npc._reaction_anim = ""
			npc._pair_timer = 0.0
			npc._encouraged_day = -1

	for i in range(_slot_cap):
		_npc_greet_cd[i] = 2.0 + float((i * 7) % 6)
		_npc_spectacle_cd[i] = 0.0
		_npc_evade_cd[i] = 0.0
		_npc_photo_active[i] = 0
		_npc_photo_seen[i] = 0
		_npc_seat_idx[i] = -1
		_npc_cluster_id[i] = -1
		_npc_utility_cd[i] = 1.5 + float((i * 11) % 7)
		_npc_last_util_t[i] = _elapsed_t

	_tick_accum = 0.0
	_shelter_refresh_accum = 0.0
	_weather_shelter_accum = 0.0
	_weather_shelter_active = false
	_weather_is_gale = false
	_weather_beaufort = 2
	_global_weather_bark_cd = 0.0
	_weather_sync_accum = 0.0
	_combat_alert_active = false
	_garrison_order = ""
	_storm_stage = 0
	_storm_memory_recorded = false
	_rainbow_active = false
	_was_photo_mode_open = false
	_was_cinematic_playing = _is_cinematic_playing()
	_utility_cursor = 0
	_prev_c295_phase = -1
	_last_c295_arrival_mem_t = -999.0
	_prev_vball_active = false
	_last_vball_mem_t = -999.0
	_active_missile_watch_timer = 0.0
	_active_missile_idx = -1
	_has_last_missile_site = false
	_global_greet_cd = 3.0
	_global_evade_bark_cd = 0.0
	_global_aircraft_bark_cd = 0.0
	_su30_lookup_cd = 0.0
	_last_rainbow_trigger_t = -10.0

	_refresh_weather_wet_cache()
	_rebuild_spatial_grid()


func on_cinematic_started() -> void:
	_was_cinematic_playing = true
	_npc_count = _npcs.size()
	clear_all_utility_behaviors()
	for i in range(_npc_count):
		if i < _slot_cap:
			_npc_photo_active[i] = 0
			_npc_photo_seen[i] = 0
			_npc_seat_idx[i] = -1
			_npc_cluster_id[i] = -1
		var npc := _npcs[i]
		if npc != null and is_instance_valid(npc):
			npc.clear_brain_reflex()
			npc.clear_speech_bubble()
			npc._gaze_override_timer = 0.0
			npc._gaze_override_priority = 0
			npc._reaction_timer = 0.0
			npc._reaction_anim = ""
			npc._pair_timer = 0.0
	_was_photo_mode_open = false
	_active_missile_watch_timer = 0.0
	_active_missile_idx = -1


func _ensure_autoloads_connected() -> void:
	if not is_inside_tree():
		return
	if _game_state == null:
		_game_state = get_node_or_null("/root/GameState")
	if _life_events == null:
		_life_events = get_node_or_null("/root/IslandLifeEvents")
	if _interior_mgr == null:
		_interior_mgr = get_node_or_null("/root/InteriorManager")

	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_signal("photo_saved") and not _game_state.is_connected("photo_saved", _on_photo_saved):
			_game_state.connect("photo_saved", _on_photo_saved)
		if _game_state.has_signal("weather_changed") and not _game_state.is_connected("weather_changed", _on_weather_changed):
			_game_state.connect("weather_changed", _on_weather_changed)
		_refresh_weather_wet_cache()
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_signal("storm_stage_changed") and not _life_events.is_connected("storm_stage_changed", on_storm_stage_changed):
			_life_events.connect("storm_stage_changed", on_storm_stage_changed)
		if _life_events.has_signal("rainbow_visibility_changed") and not _life_events.is_connected("rainbow_visibility_changed", on_rainbow_visibility_changed):
			_life_events.connect("rainbow_visibility_changed", on_rainbow_visibility_changed)
	_connect_jeep()
	_connect_kamaz()
	_connect_traffic()
	_connect_missile_sim()
	_connect_c295()
	var root_sc := get_tree().current_scene
	if root_sc != null:
		if _surface_fleet == null:
			_surface_fleet = root_sc.get_node_or_null("SurfaceFleet") as Node3D
		if _kamaz == null:
			_kamaz = root_sc.get_node_or_null("KamAZ65224") as Node3D
			_connect_kamaz()


func _connect_jeep() -> void:
	if _jeep != null and is_instance_valid(_jeep):
		if _jeep.has_signal("horn_honked") and not _jeep.is_connected("horn_honked", _on_jeep_horn_honked):
			_jeep.connect("horn_honked", _on_jeep_horn_honked)


func _disconnect_jeep() -> void:
	if _jeep != null and is_instance_valid(_jeep):
		if _jeep.has_signal("horn_honked") and _jeep.is_connected("horn_honked", _on_jeep_horn_honked):
			_jeep.disconnect("horn_honked", _on_jeep_horn_honked)


func _connect_kamaz() -> void:
	if _kamaz != null and is_instance_valid(_kamaz):
		if _kamaz.has_signal("horn_honked") and not _kamaz.is_connected("horn_honked", _on_kamaz_horn_honked):
			_kamaz.connect("horn_honked", _on_kamaz_horn_honked)


func _disconnect_kamaz() -> void:
	if _kamaz != null and is_instance_valid(_kamaz):
		if _kamaz.has_signal("horn_honked") and _kamaz.is_connected("horn_honked", _on_kamaz_horn_honked):
			_kamaz.disconnect("horn_honked", _on_kamaz_horn_honked)


func _connect_traffic() -> void:
	if _traffic != null and is_instance_valid(_traffic):
		if _traffic.has_signal("traffic_horn_honked") and not _traffic.is_connected("traffic_horn_honked", _on_traffic_horn_honked):
			_traffic.connect("traffic_horn_honked", _on_traffic_horn_honked)


func _disconnect_traffic() -> void:
	if _traffic != null and is_instance_valid(_traffic):
		if _traffic.has_signal("traffic_horn_honked") and _traffic.is_connected("traffic_horn_honked", _on_traffic_horn_honked):
			_traffic.disconnect("traffic_horn_honked", _on_traffic_horn_honked)


func _connect_missile_sim() -> void:
	if _missile_sim != null and is_instance_valid(_missile_sim):
		if _missile_sim.has_signal("missile_launched") and not _missile_sim.is_connected("missile_launched", on_missile_launched):
			_missile_sim.connect("missile_launched", on_missile_launched)
		if _missile_sim.has_signal("missile_impacted") and not _missile_sim.is_connected("missile_impacted", on_missile_impacted):
			_missile_sim.connect("missile_impacted", on_missile_impacted)


func _disconnect_missile_sim() -> void:
	if _missile_sim != null and is_instance_valid(_missile_sim):
		if _missile_sim.has_signal("missile_launched") and _missile_sim.is_connected("missile_launched", on_missile_launched):
			_missile_sim.disconnect("missile_launched", on_missile_launched)
		if _missile_sim.has_signal("missile_impacted") and _missile_sim.is_connected("missile_impacted", on_missile_impacted):
			_missile_sim.disconnect("missile_impacted", on_missile_impacted)


func _connect_c295() -> void:
	if _c295_transport != null and is_instance_valid(_c295_transport):
		if _c295_transport.has_signal("cargo_delivered") and not _c295_transport.is_connected("cargo_delivered", _on_c295_cargo_delivered):
			_c295_transport.connect("cargo_delivered", _on_c295_cargo_delivered)


func _disconnect_c295() -> void:
	if _c295_transport != null and is_instance_valid(_c295_transport):
		if _c295_transport.has_signal("cargo_delivered") and _c295_transport.is_connected("cargo_delivered", _on_c295_cargo_delivered):
			_c295_transport.disconnect("cargo_delivered", _on_c295_cargo_delivered)


func _disconnect_all_signals() -> void:
	_disconnect_jeep()
	_disconnect_kamaz()
	_disconnect_traffic()
	_disconnect_missile_sim()
	_disconnect_c295()
	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_signal("photo_saved") and _game_state.is_connected("photo_saved", _on_photo_saved):
			_game_state.disconnect("photo_saved", _on_photo_saved)
		if _game_state.has_signal("weather_changed") and _game_state.is_connected("weather_changed", _on_weather_changed):
			_game_state.disconnect("weather_changed", _on_weather_changed)
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_signal("storm_stage_changed") and _life_events.is_connected("storm_stage_changed", on_storm_stage_changed):
			_life_events.disconnect("storm_stage_changed", on_storm_stage_changed)
		if _life_events.has_signal("rainbow_visibility_changed") and _life_events.is_connected("rainbow_visibility_changed", on_rainbow_visibility_changed):
			_life_events.disconnect("rainbow_visibility_changed", on_rainbow_visibility_changed)


# ==============================================================================
# 16m x 16m SPATIAL HASH GRID (ZERO-ALLOC REBUILD, QUERY & 3x3 SEPARATION)
# ==============================================================================
static func _is_crew_deployed_or_scrambling(npc: IslandNPC) -> bool:
	return npc.crew_duty_state == 1 or npc.crew_duty_state == 2


func _rebuild_spatial_grid() -> void:
	_cell_heads.fill(-1)
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if _npc_count > _slot_cap:
		_ensure_buffers_allocated(_npc_count)

	for i in range(_npc_count):
		_npc_next[i] = -1
		_npc_cell[i] = -1
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.crew_duty_state == 2 or not npc.visible or not npc.is_physically_outdoors():
			continue
		var pos := npc.global_position
		var cx := clampi(int(floorf((pos.x - GRID_MIN_X) * INV_CELL_SIZE)), 0, GRID_W - 1)
		var cz := clampi(int(floorf((pos.z - GRID_MIN_Z) * INV_CELL_SIZE)), 0, GRID_H - 1)
		var cell_idx := cz * GRID_W + cx
		_npc_next[i] = _cell_heads[cell_idx]
		_cell_heads[cell_idx] = i
		_npc_cell[i] = cell_idx


func query_nearby_npcs(pos_xz: Vector2, radius: float, out_buf: Array[IslandNPC]) -> int:
	if _npc_count <= 0 or radius <= 0.0:
		return 0
	var raw_min_cx := int(floorf((pos_xz.x - radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_max_cx := int(floorf((pos_xz.x + radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_min_cz := int(floorf((pos_xz.y - radius - GRID_MIN_Z) * INV_CELL_SIZE))
	var raw_max_cz := int(floorf((pos_xz.y + radius - GRID_MIN_Z) * INV_CELL_SIZE))
	if raw_max_cx < 0 or raw_min_cx >= GRID_W or raw_max_cz < 0 or raw_min_cz >= GRID_H:
		return 0

	var min_cx := maxi(0, raw_min_cx)
	var max_cx := mini(GRID_W - 1, raw_max_cx)
	var min_cz := maxi(0, raw_min_cz)
	var max_cz := mini(GRID_H - 1, raw_max_cz)
	var r2 := radius * radius
	var cap := out_buf.size()
	var found := 0

	for cz in range(min_cz, max_cz + 1):
		var row_base := cz * GRID_W
		for cx in range(min_cx, max_cx + 1):
			var idx := _cell_heads[row_base + cx]
			while idx != -1:
				var npc := _npcs[idx]
				idx = _npc_next[idx]
				if npc == null or not is_instance_valid(npc):
					continue
				var dx := npc.global_position.x - pos_xz.x
				var dz := npc.global_position.z - pos_xz.y
				if dx * dx + dz * dz <= r2:
					if found < cap:
						out_buf[found] = npc
					else:
						out_buf.append(npc)
						cap += 1
					found += 1
	return found


func _query_nearby_indices(pos_xz: Vector2, radius: float, out_indices: PackedInt32Array) -> int:
	if _npc_count <= 0 or radius <= 0.0:
		return 0
	var raw_min_cx := int(floorf((pos_xz.x - radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_max_cx := int(floorf((pos_xz.x + radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_min_cz := int(floorf((pos_xz.y - radius - GRID_MIN_Z) * INV_CELL_SIZE))
	var raw_max_cz := int(floorf((pos_xz.y + radius - GRID_MIN_Z) * INV_CELL_SIZE))
	if raw_max_cx < 0 or raw_min_cx >= GRID_W or raw_max_cz < 0 or raw_min_cz >= GRID_H:
		return 0

	var min_cx := maxi(0, raw_min_cx)
	var max_cx := mini(GRID_W - 1, raw_max_cx)
	var min_cz := maxi(0, raw_min_cz)
	var max_cz := mini(GRID_H - 1, raw_max_cz)
	var r2 := radius * radius
	var cap := out_indices.size()
	var found := 0

	for cz in range(min_cz, max_cz + 1):
		var row_base := cz * GRID_W
		for cx in range(min_cx, max_cx + 1):
			var idx := _cell_heads[row_base + cx]
			while idx != -1:
				var cur_i := idx
				idx = _npc_next[idx]
				var npc := _npcs[cur_i]
				if npc == null or not is_instance_valid(npc):
					continue
				var dx := npc.global_position.x - pos_xz.x
				var dz := npc.global_position.z - pos_xz.y
				if dx * dx + dz * dz <= r2:
					if found < cap:
						out_indices[found] = cur_i
						found += 1
	return found


func compute_grid_separation(npc: IslandNPC) -> Vector2:
	# Exact drop-in replacement for IslandNPC._compute_soft_npc_separation() using 3x3 grid cells!
	var sep := Vector2.ZERO
	if npc == null or _npc_count <= 0:
		return sep
	var my_x := npc.global_position.x
	var my_z := npc.global_position.z
	var cx := int(floorf((my_x - GRID_MIN_X) * INV_CELL_SIZE))
	var cz := int(floorf((my_z - GRID_MIN_Z) * INV_CELL_SIZE))
	var min_cx := maxi(0, cx - 1)
	var max_cx := mini(GRID_W - 1, cx + 1)
	var min_cz := maxi(0, cz - 1)
	var max_cz := mini(GRID_H - 1, cz + 1)
	if min_cx > max_cx or min_cz > max_cz:
		return sep

	var soft_r2 := NPC_SOFT_SEP_DIST * NPC_SOFT_SEP_DIST
	var npc_seed: int = npc._rng_seed
	for gz in range(min_cz, max_cz + 1):
		var row_base := gz * GRID_W
		for gx in range(min_cx, max_cx + 1):
			var idx := _cell_heads[row_base + gx]
			while idx != -1:
				var cur_i := idx
				idx = _npc_next[idx]
				var other := _npcs[cur_i]
				if other == npc or other == null or not is_instance_valid(other):
					continue
				if not other._is_visible_context or other._staged_indoors or other._lod_tier >= 2:
					continue
				var dx := my_x - other.global_position.x
				var dz := my_z - other.global_position.z
				var d2 := dx * dx + dz * dz
				if d2 >= soft_r2:
					continue
				if d2 < 0.0004:
					var ang := float((npc_seed * 47 + cur_i * 29) % 360) * (PI / 180.0)
					sep.x += cos(ang) * 2.2
					sep.y += sin(ang) * 2.2
					continue
				var d := sqrt(d2)
				var inv_d := 1.0 / d
				var nx := dx * inv_d
				var nz := dz * inv_d
				var push := 0.0
				if d < NPC_MIN_SEP_DIST:
					push = ((NPC_MIN_SEP_DIST - d) / NPC_MIN_SEP_DIST) * 2.6 + 0.55
				else:
					push = ((NPC_SOFT_SEP_DIST - d) / (NPC_SOFT_SEP_DIST - NPC_MIN_SEP_DIST)) * 0.45
				# Slight right-hand tangential slide so oncoming NPCs pass gracefully instead of deadlocking
				sep.x += nx * push + nz * (push * 0.28)
				sep.y += nz * push - nx * (push * 0.28)
	if sep.length_squared() > 9.0:
		sep = sep.normalized() * 3.0
	return sep


static func is_animation_whitelisted(anim_name: String) -> bool:
	return ANIMATION_WHITELIST.has(anim_name)


static func sanitize_animation_name(anim_name: String, is_seated: bool = false) -> String:
	if ANIMATION_WHITELIST.has(anim_name):
		return anim_name
	return "sit_idle_relaxed" if is_seated else "idle"


func _on_weather_changed(weather_name: String) -> void:
	var prev_adverse := _weather_is_wet or _weather_is_gale
	_refresh_weather_wet_cache()
	if weather_name == "rain" or weather_name == "storm":
		_weather_is_wet = true
	if (_weather_is_wet or _weather_is_gale) and not prev_adverse:
		clear_all_utility_behaviors()
		_weather_shelter_accum = WEATHER_SHELTER_REFRESH_SEC


func _refresh_weather_wet_cache() -> void:
	if _game_state != null and is_instance_valid(_game_state):
		var w_v: Variant = _game_state.get("weather")
		var rain_f: float = float(_game_state.get("rain_factor")) if _game_state.get("rain_factor") != null else 0.0
		var bf_v: Variant = _game_state.get("wind_beaufort_level")
		_weather_beaufort = int(bf_v) if bf_v != null else 2
		_weather_is_wet = (w_v == "rain" or w_v == "storm" or rain_f > 0.35)
		_weather_is_gale = (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN)
	else:
		_weather_is_wet = false
		_weather_is_gale = false
		_weather_beaufort = 2


func _is_cinematic_playing() -> bool:
	return _game_state != null and bool(_game_state.get("cinematic_playing"))


func _is_title_screen_open() -> bool:
	return _game_state != null and bool(_game_state.get("title_screen_open"))


# ==============================================================================
# MAIN TICK: TIME-SLICED UTILITY AI (EVERY FRAME, 10 NPCS/SLICE) + 10 Hz BRAIN
# ==============================================================================
func _process(delta: float) -> void:
	if delta <= 0.00001:
		return
	var dt := minf(delta, 0.10)
	_elapsed_t += dt

	var is_cin := _is_cinematic_playing()
	if is_cin:
		if not _was_cinematic_playing:
			on_cinematic_started()
	else:
		_was_cinematic_playing = false
		# Time-sliced Utility AI runs 10 NPCs per frame (~7.1 Hz/NPC at 60 FPS, 0 heap allocs!)
		_tick_utility_slice()

	_tick_accum += dt
	if _tick_accum < BRAIN_TICK_INTERVAL:
		return
	var step_dt := _tick_accum
	_tick_accum = 0.0
	_tick_brain(step_dt)


func _tick_brain(step_dt: float) -> void:
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if _npc_count > _slot_cap:
		_ensure_buffers_allocated(_npc_count)
	var cctv_outdoor := (
		InteriorManager != null
		and InteriorManager.has_method("is_cctv_outdoor_view_active")
		and bool(InteriorManager.call("is_cctv_outdoor_view_active"))
	)
	if _is_player_strictly_indoors() and not cctv_outdoor:
		var photo_open_in := _game_state != null and bool(_game_state.get("photo_mode_open"))
		if photo_open_in or _was_photo_mode_open:
			_tick_photo_mode()
		return
	if not _seats_discovered:
		_discover_outdoor_seats_once()

	# Decay global & per-NPC cooldowns (flat arrays, zero allocations)
	if _global_greet_cd > 0.0:
		_global_greet_cd = maxf(0.0, _global_greet_cd - step_dt)
	if _global_evade_bark_cd > 0.0:
		_global_evade_bark_cd = maxf(0.0, _global_evade_bark_cd - step_dt)
	if _global_aircraft_bark_cd > 0.0:
		_global_aircraft_bark_cd = maxf(0.0, _global_aircraft_bark_cd - step_dt)
	if _global_weather_bark_cd > 0.0:
		_global_weather_bark_cd = maxf(0.0, _global_weather_bark_cd - step_dt)
	if _su30_lookup_cd > 0.0:
		_su30_lookup_cd = maxf(0.0, _su30_lookup_cd - step_dt)
	for i in range(_npc_count):
		if _npc_greet_cd[i] > 0.0:
			_npc_greet_cd[i] = maxf(0.0, _npc_greet_cd[i] - step_dt)
		if _npc_spectacle_cd[i] > 0.0:
			_npc_spectacle_cd[i] = maxf(0.0, _npc_spectacle_cd[i] - step_dt)
		if _npc_evade_cd[i] > 0.0:
			_npc_evade_cd[i] = maxf(0.0, _npc_evade_cd[i] - step_dt)

	# Low-rate weather wet/gale sync (1.0 Hz, 0 allocations) in addition to weather_changed signal
	_weather_sync_accum += step_dt
	if _weather_sync_accum >= 1.0:
		_weather_sync_accum = 0.0
		var prev_adverse := _weather_is_wet or _weather_is_gale
		_refresh_weather_wet_cache()
		if (_weather_is_wet or _weather_is_gale) and not prev_adverse:
			clear_all_utility_behaviors()
			_weather_shelter_accum = WEATHER_SHELTER_REFRESH_SEC

	# 1. Rebuild 16m x 16m spatial grid for all physically outdoor NPCs
	_rebuild_spatial_grid()

	# 2. P100: Moving vehicles corridor evasion (CommanderJeep +Z & IslandTraffic -Z)
	_tick_vehicle_evasion()

	var is_cinematic := _is_cinematic_playing()
	if is_cinematic:
		if not _was_cinematic_playing:
			on_cinematic_started()
		return

	# 3. P90: Keep active combat/storm shelters maintained while alerts persist
	if _combat_alert_active or _storm_stage == 1 or _storm_stage == 2 or _storm_stage == 3:
		_shelter_refresh_accum += step_dt
		if _shelter_refresh_accum >= 2.5:
			_shelter_refresh_accum = 0.0
			_refresh_active_emergency_shelters()
	else:
		_shelter_refresh_accum = 0.0

	# 3b. P62: v9.0.0 Rain & Strong Wind (>= Beaufort 7) civilian porch/shelter coordination
	_tick_weather_shelter(step_dt)

	# 4. P80: Live missile sky tracking + low-flying aircraft spectacle reactions + episodic event detectors
	if _active_missile_watch_timer > 0.0:
		_active_missile_watch_timer = maxf(0.0, _active_missile_watch_timer - step_dt)
		_tick_active_missile_gaze()
	_tick_low_flying_aircraft()
	_tick_world_episodic_detectors()

	# 5. P70: Photo Mode posing & Natural Commander Greeting (disabled while Main Menu is open)
	_tick_photo_mode()
	if not _is_title_screen_open():
		_tick_commander_greeting()

	# 6. P36-P42 Maintenance: Bench reservations (Polite Commander Yield) & 2-Turn Social Clusters
	_tick_seat_reservations()
	_tick_social_clusters(step_dt)


# ==============================================================================
# P100: VEHICLE EVASION & HORN REACTIONS (JEEP +Z FWD, TRAFFIC -Z FWD)
# ==============================================================================
func _tick_vehicle_evasion() -> void:
	var veh_count := 0

	# Collect active IslandTraffic vehicles (local -Z forward, written into pre-allocated _veh_buf!)
	if _traffic != null and is_instance_valid(_traffic) and _traffic.has_method("get_active_vehicles_kinematics"):
		veh_count = int(_traffic.call("get_active_vehicles_kinematics", _veh_buf))
		if veh_count > 3:
			veh_count = 3
		for ti in range(veh_count):
			_veh_buf[ti]["is_jeep"] = false

	# Append CommanderJeep into remaining pre-allocated slot (LOCAL +Z IS FORWARD!)
	if veh_count < _veh_buf.size() and _jeep != null and is_instance_valid(_jeep) and _jeep.visible and _jeep.is_inside_tree():
		var j_fwd := _jeep.global_transform.basis.z
		j_fwd.y = 0.0
		var jf_sq := j_fwd.length_squared()
		if jf_sq > 0.0001:
			j_fwd /= sqrt(jf_sq)
		else:
			j_fwd = Vector3(0.0, 0.0, 1.0)
		var j_vel := Vector3.ZERO
		if _jeep is RigidBody3D:
			j_vel = (_jeep as RigidBody3D).linear_velocity
		var j_spd := sqrt(j_vel.x * j_vel.x + j_vel.z * j_vel.z)
		var travel_fwd := j_fwd
		if j_spd > 0.6 and (j_vel.x * j_fwd.x + j_vel.z * j_fwd.z) < -0.5:
			travel_fwd = -j_fwd
		var j_slot: Dictionary = _veh_buf[veh_count]
		j_slot["pos"] = _jeep.global_position
		j_slot["fwd"] = travel_fwd
		j_slot["speed"] = j_spd
		j_slot["half_len"] = JEEP_HALF_LEN
		j_slot["half_width"] = JEEP_HALF_WIDTH
		j_slot["is_jeep"] = true
		veh_count += 1

	# Lazily discover KamAZ-65224 if added after NPCBrainDirector._ready(), then append into _veh_buf (LOCAL +Z FORWARD!)
	if _kamaz == null and is_inside_tree():
		var root_sc := get_tree().current_scene
		if root_sc != null:
			_kamaz = root_sc.get_node_or_null("KamAZ65224") as Node3D
			_connect_kamaz()
	if veh_count < _veh_buf.size() and _kamaz != null and is_instance_valid(_kamaz) and _kamaz.visible and _kamaz.is_inside_tree():
		var k_fwd := _kamaz.global_transform.basis.z
		k_fwd.y = 0.0
		var kf_sq := k_fwd.length_squared()
		if kf_sq > 0.0001:
			k_fwd /= sqrt(kf_sq)
		else:
			k_fwd = Vector3(0.0, 0.0, 1.0)
		var k_vel := Vector3.ZERO
		if _kamaz is RigidBody3D:
			k_vel = (_kamaz as RigidBody3D).linear_velocity
		var k_spd := sqrt(k_vel.x * k_vel.x + k_vel.z * k_vel.z)
		var k_travel_fwd := k_fwd
		if k_spd > 0.6 and (k_vel.x * k_fwd.x + k_vel.z * k_fwd.z) < -0.5:
			k_travel_fwd = -k_fwd
		var k_slot: Dictionary = _veh_buf[veh_count]
		k_slot["pos"] = _kamaz.global_position
		k_slot["fwd"] = k_travel_fwd
		k_slot["speed"] = k_spd
		k_slot["half_len"] = KAMAZ_HALF_LEN
		k_slot["half_width"] = KAMAZ_HALF_WIDTH
		k_slot["is_jeep"] = false
		veh_count += 1

	var ref_pos := _get_observer_pos()
	for vi in range(veh_count):
		var v: Dictionary = _veh_buf[vi]
		var spd: float = float(v["speed"])
		if spd <= VEHICLE_MIN_SPEED_MPS:
			continue
		var v_pos: Vector3 = v["pos"] as Vector3
		var v_fwd: Vector3 = v["fwd"] as Vector3
		var half_len: float = float(v["half_len"])
		var half_w: float = float(v["half_width"])
		var is_jeep: bool = bool(v["is_jeep"])
		_trigger_corridor_evade(v_pos, v_fwd, half_len, half_w, is_jeep, false, ref_pos)


func _trigger_corridor_evade(
	v_pos: Vector3,
	v_fwd: Vector3,
	half_len: float,
	half_w: float,
	is_jeep: bool,
	is_horn: bool,
	ref_pos: Vector3
) -> void:
	var ahead_reach := VEHICLE_CORRIDOR_AHEAD_M + (2.0 if is_horn else 0.0)
	var lat_limit := half_w + (2.2 if is_horn else VEHICLE_CORRIDOR_LAT_MARGIN)
	var query_cx := v_pos.x + v_fwd.x * (half_len + ahead_reach * 0.45)
	var query_cz := v_pos.z + v_fwd.z * (half_len + ahead_reach * 0.45)
	var query_r := ahead_reach * 0.60 + half_len + lat_limit
	var found := _query_nearby_indices(Vector2(query_cx, query_cz), query_r, _query_idx_buf)
	if found <= 0:
		return

	var right_x := -v_fwd.z
	var right_z := v_fwd.x
	var barks_used := 0
	var allow_barks := not _is_cinematic_playing() and not _is_title_screen_open()

	for fi in range(found):
		var idx := _query_idx_buf[fi]
		if not is_horn and _npc_evade_cd[idx] > 0.0:
			continue
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked():
			continue
		var npos := npc.global_position
		if absf(npos.y - v_pos.y) > 3.5:
			continue
		var dx := npos.x - v_pos.x
		var dz := npos.z - v_pos.z
		var ahead_dist := dx * v_fwd.x + dz * v_fwd.z
		var bumper_dist := ahead_dist - half_len
		if bumper_dist < -1.2 or bumper_dist > ahead_reach:
			continue
		var lat := dx * right_x + dz * right_z
		if absf(lat) >= lat_limit:
			continue

		var curb_pos := _compute_curb_sidestep_pos(npc, v_pos, v_fwd, right_x, right_z, ahead_dist, half_len, half_w, lat)
		var bark := ""
		if allow_barks and barks_used < 2 and (_global_evade_bark_cd <= 0.0 or is_horn):
			if npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
				bark = _pick_evade_bark(npc, is_jeep)
				barks_used += 1
				_global_evade_bark_cd = 3.2

		var delay := _human_delay(npc._rng_seed, 1) * (0.45 if is_horn else 0.55)
		var applied := npc.apply_brain_reflex("vehicle_evade", 100, 3.6, curb_pos, v_pos, "dodge_sidestep", bark, delay)
		if applied:
			_npc_evade_cd[idx] = 2.6


func _compute_curb_sidestep_pos(
	npc: IslandNPC,
	v_pos: Vector3,
	v_fwd: Vector3,
	right_x: float,
	right_z: float,
	ahead_dist: float,
	half_len: float,
	half_w: float,
	lat: float
) -> Vector3:
	var side := 1.0 if lat >= 0.0 else -1.0
	if absf(lat) < 0.25:
		side = 1.0 if (npc._rng_seed % 2 == 0) else -1.0
	var curb_lat := half_w + VEHICLE_CURB_OFFSET_EXTRA
	var along := clampf(ahead_dist + 0.5, -half_len, half_len + VEHICLE_CORRIDOR_AHEAD_M)
	var base_x := v_pos.x + v_fwd.x * along
	var base_z := v_pos.z + v_fwd.z * along
	var ny := npc.global_position.y

	var raw_a := Vector3(base_x + right_x * (side * curb_lat), ny, base_z + right_z * (side * curb_lat))
	var snapped_a := npc.snap_point_to_navmesh(raw_a)
	var lat_a := absf((snapped_a.x - v_pos.x) * right_x + (snapped_a.z - v_pos.z) * right_z)
	if lat_a >= half_w + 1.15:
		return snapped_a

	# Primary side blocked by wall/curb/seawall -> check opposite sidewalk cleanly
	var raw_b := Vector3(base_x - right_x * (side * curb_lat), ny, base_z - right_z * (side * curb_lat))
	var snapped_b := npc.snap_point_to_navmesh(raw_b)
	var lat_b := absf((snapped_b.x - v_pos.x) * right_x + (snapped_b.z - v_pos.z) * right_z)
	return snapped_b if lat_b > lat_a else snapped_a


func _on_jeep_horn_honked(world_pos: Vector3, radius: float) -> void:
	if _npc_count <= 0 or _is_cinematic_playing() or _is_title_screen_open():
		return
	var j_fwd := Vector3(0.0, 0.0, 1.0)
	if _jeep != null and is_instance_valid(_jeep):
		j_fwd = _jeep.global_transform.basis.z
		j_fwd.y = 0.0
		var jf_sq := j_fwd.length_squared()
		if jf_sq > 0.0001:
			j_fwd /= sqrt(jf_sq)
		else:
			j_fwd = Vector3(0.0, 0.0, 1.0)
		if _jeep is RigidBody3D:
			var j_vel := (_jeep as RigidBody3D).linear_velocity
			var j_spd := sqrt(j_vel.x * j_vel.x + j_vel.z * j_vel.z)
			if j_spd > 0.6 and (j_vel.x * j_fwd.x + j_vel.z * j_fwd.z) < -0.5:
				j_fwd = -j_fwd

	var ref_pos := _get_observer_pos()
	# 1. Road corridor NPCs immediately sidestep to the curb (P100)
	_trigger_corridor_evade(world_pos, j_fwd, JEEP_HALF_LEN, JEEP_HALF_WIDTH, true, true, ref_pos)

	# 2. Sidewalk bystanders within horn radius turn to face & salute/wave at CommanderJeep
	var eff_r := maxf(radius, 15.0)
	var found := _query_nearby_indices(Vector2(world_pos.x, world_pos.z), eff_r, _query_idx_buf)
	for fi in range(found):
		var idx := _query_idx_buf[fi]
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked():
			continue
		if npc.get_reflex_mode() == "vehicle_evade" and npc.get_reflex_priority() >= 100:
			continue
		var pose := "salute_relax" if npc.is_military else ("wife_greet_warm" if npc.npc_id == "fam_wife" else "wave")
		var delay := _human_delay(npc._rng_seed, 11) * 0.65
		npc.apply_brain_reflex("vehicle_evade", 85, 3.0, Vector3.INF, world_pos, pose, "", delay, "none" if not npc.is_military else "")


func _on_kamaz_horn_honked(world_pos: Vector3, _radius: float) -> void:
	if _npc_count <= 0 or _is_cinematic_playing() or _is_title_screen_open():
		return
	var k_fwd := Vector3(0.0, 0.0, 1.0)
	if _kamaz != null and is_instance_valid(_kamaz):
		k_fwd = _kamaz.global_transform.basis.z
		k_fwd.y = 0.0
		var kf_sq := k_fwd.length_squared()
		if kf_sq > 0.0001:
			k_fwd /= sqrt(kf_sq)
		else:
			k_fwd = Vector3(0.0, 0.0, 1.0)
		if _kamaz is RigidBody3D:
			var k_vel := (_kamaz as RigidBody3D).linear_velocity
			var k_spd := sqrt(k_vel.x * k_vel.x + k_vel.z * k_vel.z)
			if k_spd > 0.6 and (k_vel.x * k_fwd.x + k_vel.z * k_fwd.z) < -0.5:
				k_fwd = -k_fwd
	var ref_pos := _get_observer_pos()
	# Heavy 6x6 truck horn: clear full KamAZ corridor via P100 curb sidestep instead of saluting in the road!
	_trigger_corridor_evade(world_pos, k_fwd, KAMAZ_HALF_LEN, KAMAZ_HALF_WIDTH, false, true, ref_pos)


func _on_traffic_horn_honked(world_pos: Vector3, fwd_dir: Vector3, half_width: float, _speed_mps: float) -> void:
	if _npc_count <= 0 or _is_cinematic_playing():
		return
	var f := Vector3(fwd_dir.x, 0.0, fwd_dir.z)
	var fsq := f.length_squared()
	if fsq > 0.0001:
		f /= sqrt(fsq)
	else:
		f = Vector3(0.0, 0.0, -1.0)
	var ref_pos := _get_observer_pos()
	_trigger_corridor_evade(world_pos, f, 3.85, maxf(half_width, 1.2), false, true, ref_pos)


# ==============================================================================
# P90: COMBAT SHELTER, STORM EMERGENCY & POST-STORM RAINBOW VIEWING
# ==============================================================================
func on_combat_alert_changed(active: bool) -> void:
	_combat_alert_active = active
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return

	if not active:
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("combat_shelter")
				npc.compute_duty_lock()
		return
	if _is_cinematic_playing():
		return

	clear_all_utility_behaviors()
	var ref_pos := _get_observer_pos()
	var allow_barks := not _is_title_screen_open()
	var barks_used := 0
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc):
			continue
		npc.record_episodic_event("combat_alert", -0.04)
		npc.compute_duty_lock()
		if npc.is_military or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		var shelter_pos := npc.get_nearest_shelter_pos()
		var bark := ""
		if allow_barks and barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			bark = _pick_from_pool(BARK_COMBAT_SHELTER_CHILD if npc.is_child else BARK_COMBAT_SHELTER_CIV, npc._rng_seed)
			barks_used += 1
		var delay := _human_delay(npc._rng_seed, 2)
		npc.apply_brain_reflex("combat_shelter", 90, 45.0, shelter_pos, Vector3.INF, "shelter_huddle", bark, delay)


func on_storm_stage_changed(stage: int, _label: String) -> void:
	_storm_stage = stage
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return

	if stage <= 0:
		_storm_memory_recorded = false
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		return
	if _is_cinematic_playing():
		return

	if stage == 4:
		_storm_memory_recorded = false
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		_trigger_rainbow_viewing()
		return

	clear_all_utility_behaviors()
	var record_storm_now := not _storm_memory_recorded
	if record_storm_now:
		_storm_memory_recorded = true
	var ref_pos := _get_observer_pos()
	var allow_barks := not _is_title_screen_open()
	var barks_used := 0
	var prio := 90 if stage == 1 else 92
	var dur := 40.0 if stage == 1 else 36.0
	var salt := 3 if stage == 1 else 4

	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc):
			continue
		if record_storm_now:
			npc.record_episodic_event("storm", -0.06)
		if not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		if _is_fixed_post_npc(npc):
			continue
		var shelter_pos := npc.get_nearest_shelter_pos()
		var bark := ""
		if allow_barks and barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if stage == 1:
				if npc.is_child:
					bark = _pick_from_pool(BARK_STORM_STAGE1_CHILD, npc._rng_seed)
				elif npc.is_military:
					bark = _pick_from_pool(BARK_STORM_STAGE1_MIL, npc._rng_seed)
				else:
					bark = _pick_from_pool(BARK_STORM_STAGE1_CIV, npc._rng_seed)
			else:
				bark = _pick_from_pool(BARK_STORM_HOLD, npc._rng_seed + stage)
			barks_used += 1
		var delay := _human_delay(npc._rng_seed, salt)
		var dx_s := npc.global_position.x - shelter_pos.x
		var dz_s := npc.global_position.z - shelter_pos.z
		var at_porch := (dx_s * dx_s + dz_s * dz_s <= 2.25)
		var storm_pose := "shelter_huddle"
		if stage == 1:
			if at_porch:
				storm_pose = "wind_hold_hat" if (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN and (npc._rng_seed % 2 == 0)) else "shelter_huddle"
			else:
				storm_pose = "wind_hold_hat" if (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN or npc.is_military) else "rain_dash_cover"
		npc.apply_brain_reflex("storm_shelter", prio, dur, shelter_pos, Vector3.INF, storm_pose, bark, delay, "none", 0.0)


func on_rainbow_visibility_changed(active: bool) -> void:
	_rainbow_active = active
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if active:
		if _is_cinematic_playing():
			return
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		_trigger_rainbow_viewing()
	else:
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("rainbow_view")


func _trigger_rainbow_viewing() -> void:
	if _is_cinematic_playing():
		return
	# Debounce when rainbow_visibility_changed(true) and storm_stage_changed(4) fire back-to-back
	if _elapsed_t - _last_rainbow_trigger_t < 2.0 and _last_rainbow_trigger_t >= 0.0:
		return
	_last_rainbow_trigger_t = _elapsed_t

	var rainbow_pos := _get_rainbow_look_pos()
	var ref_pos := _get_observer_pos()
	var allow_barks := not _is_title_screen_open()
	var barks_used := 0

	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors():
			continue
		npc.record_episodic_event("rainbow", 0.16)
		if npc.is_busy_locked() or _is_fixed_post_npc(npc):
			continue
		if npc.get_reflex_priority() > 82:
			continue
		var pose := "point_sky" if (npc.is_child or (not npc.is_military and (npc._rng_seed % 2 == 0))) else "cheer_clap"
		var bark := ""
		if allow_barks and barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if npc.is_child:
				bark = _pick_from_pool(BARK_RAINBOW_CHILD, npc._rng_seed)
			elif npc.is_military:
				bark = _pick_from_pool(BARK_RAINBOW_MIL, npc._rng_seed)
			else:
				bark = _pick_from_pool(BARK_RAINBOW_CIV, npc._rng_seed)
			barks_used += 1
		var delay := _human_delay(npc._rng_seed, 5)
		if npc.apply_brain_reflex("rainbow_view", 82, 8.5, Vector3.INF, rainbow_pos, pose, bark, delay):
			npc.set_gaze_override(rainbow_pos, 8.5, 82)


func _get_rainbow_look_pos() -> Vector3:
	if _rainbow_mesh != null and is_instance_valid(_rainbow_mesh):
		var rp := _rainbow_mesh.global_position
		# MainWorld PostStormRainbow sits at Y=-90 with arch radius ~444m -> sky apex at Y=+354m
		if rp.y < 0.0:
			return rp + Vector3(0.0, 444.0, 0.0)
		return rp + Vector3(0.0, 65.0, 0.0)
	return DEFAULT_RAINBOW_SKY_POS


func _refresh_active_emergency_shelters() -> void:
	var need_storm := (_storm_stage == 1 or _storm_stage == 2 or _storm_stage == 3)
	var storm_prio := 90 if _storm_stage == 1 else 92
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		var cur_prio := npc.get_reflex_priority()
		if need_storm and not _is_fixed_post_npc(npc):
			if cur_prio < storm_prio or npc.get_reflex_mode() == "storm_shelter":
				var shelter_pos := npc.get_nearest_shelter_pos()
				var dx_s := npc.global_position.x - shelter_pos.x
				var dz_s := npc.global_position.z - shelter_pos.z
				var at_porch := (dx_s * dx_s + dz_s * dz_s <= 2.25)
				var storm_pose := "shelter_huddle"
				if _storm_stage == 1:
					if at_porch:
						storm_pose = "wind_hold_hat" if (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN and (npc._rng_seed % 2 == 0)) else "shelter_huddle"
					else:
						storm_pose = "wind_hold_hat" if (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN or npc.is_military) else "rain_dash_cover"
				npc.apply_brain_reflex("storm_shelter", storm_prio, 12.0, shelter_pos, Vector3.INF, storm_pose, "", 0.0, "none", 0.0)
		elif _combat_alert_active and not npc.is_military:
			if cur_prio < 90 or npc.get_reflex_mode() == "combat_shelter":
				npc.apply_brain_reflex("combat_shelter", 90, 12.0, npc.get_nearest_shelter_pos(), Vector3.INF, "shelter_huddle", "", 0.0, "none", 0.0)


func _tick_weather_shelter(step_dt: float) -> void:
	# P62 Weather Shelter Coordinator (v9.0.0 Rain & Strong Wind >= Beaufort 7):
	# Routes free-roaming outdoor civilians toward house porches / shelters using wind_hold_hat / rain_dash_cover
	# WITHOUT interrupting military guards, fixed sentries, covered market vendors, or core scripted duties!
	var emergency_owns := _combat_alert_active or (_storm_stage >= 1 and _storm_stage <= 3)
	var need_weather_shelter := (not emergency_owns) and (_weather_is_wet or _weather_is_gale)
	if not need_weather_shelter:
		if _weather_shelter_active:
			_weather_shelter_active = false
			_weather_shelter_accum = 0.0
			for i in range(_npc_count):
				var npc := _npcs[i]
				if npc != null and is_instance_valid(npc) and npc.get_reflex_mode() == "weather_shelter":
					npc.clear_brain_reflex("weather_shelter")
		return

	_weather_shelter_accum += step_dt
	var just_triggered := not _weather_shelter_active
	if not just_triggered and _weather_shelter_accum < WEATHER_SHELTER_REFRESH_SEC:
		return
	_weather_shelter_accum = 0.0
	_weather_shelter_active = true

	var ref_pos := _get_observer_pos()
	var allow_barks := not _is_title_screen_open() and (_global_weather_bark_cd <= 0.0)
	var barks_used := 0
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.is_military or _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		if _is_fixed_post_npc(npc) or npc.goal_mode == "volleyball" or npc.goal_mode == "offshore" or npc._in_family_scene:
			continue
		# Preserve covered market vendors, open-air canteen host, pagoda monk & core scripted duties!
		if npc.faction_group == "market_vendor" or npc.npc_id == "cafe_owner" or npc.body_type == "monk_elder":
			continue
		if is_duty_order_locked_for_npc(npc):
			continue
		if npc.get_reflex_priority() > 62:
			continue

		var shelter_pos := npc.get_nearest_shelter_pos()
		var dx_s := npc.global_position.x - shelter_pos.x
		var dz_s := npc.global_position.z - shelter_pos.z
		var at_porch := (dx_s * dx_s + dz_s * dz_s <= 2.25)

		var w_pose := "shelter_huddle"
		if at_porch:
			if _weather_is_gale and not _weather_is_wet:
				w_pose = "wind_hold_hat" if (npc._rng_seed % 2 == 0) else "shelter_huddle"
			elif _weather_is_gale and _weather_is_wet:
				w_pose = "wind_hold_hat" if (npc._rng_seed % 3 == 0) else "shelter_huddle"
			else:
				w_pose = "shelter_huddle"
		else:
			if _weather_is_wet and not _weather_is_gale:
				w_pose = "rain_dash_cover"
			elif _weather_is_wet and _weather_is_gale:
				w_pose = "wind_hold_hat" if (npc._rng_seed % 2 == 0) else "rain_dash_cover"
			else:
				w_pose = "wind_hold_hat"

		var bark := ""
		if allow_barks and barks_used < 2 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			bark = _pick_from_pool(BARK_WIND_GALE_CIV if _weather_is_gale else BARK_RAIN_SHELTER_CIV, npc._rng_seed)
			barks_used += 1
			_global_weather_bark_cd = 14.0
		var delay := _human_delay(npc._rng_seed, 21) if just_triggered else 0.0
		npc.apply_brain_reflex("weather_shelter", 62, 8.5, shelter_pos, Vector3.INF, sanitize_animation_name(w_pose), bark, delay, "none", 0.0)


# ==============================================================================
# P80: SPECTACLE REACTIONS (MISSILES & LOW-FLYING AIRCRAFT)
# ==============================================================================
func on_missile_launched(system_type: String, site_id: String, missile_idx: int) -> void:
	if _is_cinematic_playing():
		return
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return

	var launch_sky_pos := SITE_LAUNCH_SKY_POS.get(site_id, Vector3(0.0, 95.0, -220.0)) as Vector3
	var live_pos := _try_read_active_missile_pos(missile_idx)
	if live_pos != Vector3.INF:
		launch_sky_pos = Vector3(live_pos.x, maxf(live_pos.y + 52.0, 68.0), live_pos.z)

	_active_missile_watch_timer = 7.5
	_active_missile_idx = missile_idx
	_active_missile_look_pos = launch_sky_pos
	_last_missile_site_pos = launch_sky_pos
	_has_last_missile_site = true

	var found := _query_nearby_indices(Vector2(launch_sky_pos.x, launch_sky_pos.z), MISSILE_REACT_RADIUS_M, _query_idx_buf)
	if found <= 0:
		return

	var ref_pos := _get_observer_pos()
	var is_bastion := (system_type == "bastion")
	var allow_barks := not _is_title_screen_open()
	var barks_used := 0

	for fi in range(found):
		var idx := _query_idx_buf[fi]
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc):
			continue
		npc.record_episodic_event("missile_launch", 0.08)
		if npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() > 80:
			continue
		var pose := "point_sky" if (npc.is_child or (npc._rng_seed % 3 == 0)) else "watch_sky"
		var bark := ""
		if allow_barks and barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if is_bastion:
				bark = _pick_from_pool(BARK_MISSILE_LAUNCH_BASTION_MIL if npc.is_military else BARK_MISSILE_LAUNCH_BASTION_CIV, npc._rng_seed)
			else:
				bark = _pick_from_pool(BARK_MISSILE_LAUNCH_S400_MIL if npc.is_military else BARK_MISSILE_LAUNCH_S400_CIV, npc._rng_seed)
			barks_used += 1
		var delay := _human_delay(npc._rng_seed, 6)
		if npc.apply_brain_reflex("spectacle_missile", 80, 6.5, Vector3.INF, launch_sky_pos, pose, bark, delay):
			npc.set_gaze_override(launch_sky_pos, 6.5, 80)


func on_missile_impacted(system_type: String, hit_target: bool, impact_pos: Vector3, _summary: String) -> void:
	_active_missile_watch_timer = 0.0
	_active_missile_idx = -1
	if _is_cinematic_playing():
		return
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return

	var look_pt := Vector3(impact_pos.x, maxf(impact_pos.y, 42.0), impact_pos.z)
	if system_type == "bastion":
		look_pt.y = maxf(impact_pos.y + 38.0, 42.0)

	var ref_pos := _get_observer_pos()
	var pose := "cheer_clap" if hit_target else "watch_sky"
	var allow_barks := not _is_title_screen_open()
	var barks_used := 0
	var max_r2 := MISSILE_REACT_RADIUS_M * MISSILE_REACT_RADIUS_M

	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() > 81:
			continue

		var npos := npc.global_position
		var dx_imp := npos.x - impact_pos.x
		var dz_imp := npos.z - impact_pos.z
		var in_range := (dx_imp * dx_imp + dz_imp * dz_imp <= max_r2)
		if not in_range and npc.get_reflex_mode() == "spectacle_missile":
			in_range = true
		if not in_range and _has_last_missile_site:
			var dx_s := npos.x - _last_missile_site_pos.x
			var dz_s := npos.z - _last_missile_site_pos.z
			in_range = (dx_s * dx_s + dz_s * dz_s <= max_r2)
		if not in_range:
			continue

		npc.record_episodic_event("missile_launch", 0.10 if hit_target else 0.02)
		var bark := ""
		if allow_barks and barks_used < 3 and npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if not hit_target:
				bark = _pick_from_pool(BARK_MISSILE_MISS, npc._rng_seed)
			elif system_type == "bastion":
				bark = _pick_from_pool(BARK_MISSILE_HIT_BASTION, npc._rng_seed)
			else:
				bark = _pick_from_pool(BARK_MISSILE_HIT_S400, npc._rng_seed)
			barks_used += 1
		var delay := _human_delay(npc._rng_seed, 7)
		if npc.apply_brain_reflex("spectacle_missile", 81, 5.5, Vector3.INF, look_pt, pose, bark, delay):
			npc.set_gaze_override(look_pt, 5.5, 81)


func _tick_active_missile_gaze() -> void:
	var live_pos := _try_read_active_missile_pos(_active_missile_idx)
	if live_pos == Vector3.INF:
		return
	_active_missile_look_pos = live_pos
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc != null and is_instance_valid(npc) and npc.get_reflex_mode() == "spectacle_missile":
			npc.set_gaze_override(live_pos, 0.35, 80)


func _try_read_active_missile_pos(missile_idx: int) -> Vector3:
	if missile_idx < 0 or _missile_sim == null or not is_instance_valid(_missile_sim):
		return Vector3.INF
	if _missile_sim is MissileDefenseSimulator:
		var sim := _missile_sim as MissileDefenseSimulator
		if missile_idx < sim._missiles.size():
			var m: Dictionary = sim._missiles[missile_idx]
			if bool(m.get("active", false)):
				return m.get("pos", Vector3.INF) as Vector3
	return Vector3.INF


func _tick_low_flying_aircraft() -> void:
	var ref_pos := _get_observer_pos()

	# 1. C-295M 8901 Transport
	if _c295_transport != null and is_instance_valid(_c295_transport):
		var c295m := _c295_transport as C295TransportAviation
		var pos_m := c295m.get_aircraft_world_pos() if c295m != null else _c295_transport.global_position
		var air_m := c295m.is_airborne() if c295m != null else (pos_m.y > AIRCRAFT_MIN_ALT_M)
		if air_m and pos_m.y > AIRCRAFT_MIN_ALT_M and pos_m.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_m, BARK_AIRCRAFT_C295M, ref_pos)

	# 2. C-295 AEW&C 8904
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		var aewc := _c295_aewc as C295AewcAviation
		var pos_a := aewc.get_aircraft_world_pos() if aewc != null else _c295_aewc.global_position
		var air_a := aewc.is_airborne() if aewc != null else (pos_a.y > AIRCRAFT_MIN_ALT_M)
		if air_a and pos_a.y > AIRCRAFT_MIN_ALT_M and pos_a.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_a, BARK_AIRCRAFT_AEWC, ref_pos)

	# 3. CASA-212 8981
	if _casa212 != null and is_instance_valid(_casa212):
		var casa := _casa212 as Casa212Aviation
		var pos_c := casa.get_aircraft_world_pos() if casa != null else _casa212.global_position
		if pos_c.y > AIRCRAFT_MIN_ALT_M and pos_c.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_c, BARK_AIRCRAFT_CASA, ref_pos)

	# 4. EC-225 Super Puma
	if _helicopter != null and is_instance_valid(_helicopter):
		var pos_h := _helicopter.global_position
		if pos_h.y > AIRCRAFT_MIN_ALT_M and pos_h.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_h, BARK_AIRCRAFT_EC225, ref_pos)

	# 5. DK1 Resupply Helicopter VN-8618
	if _dk1_heli != null and is_instance_valid(_dk1_heli):
		var dk1h := _dk1_heli as DK1ResupplyHeli
		var pos_d := _dk1_heli.global_position
		var air_d := dk1h.is_airborne() if dk1h != null else (pos_d.y > AIRCRAFT_MIN_ALT_M)
		if air_d and pos_d.y > AIRCRAFT_MIN_ALT_M and pos_d.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_d, BARK_AIRCRAFT_VN8618, ref_pos)

	# 6 & 7. Su-30MK2 QRA Fighters (8581 & 8582) low-altitude takeoff/landing spectacle (< 145.0m)
	var need_su30 := (_su30_1 == null or not is_instance_valid(_su30_1) or _su30_2 == null or not is_instance_valid(_su30_2))
	if need_su30 and _su30_lookup_cd <= 0.0:
		_su30_lookup_cd = 2.0
		_resolve_su30_group_fallback()
	_check_su30_jet_spectacle(_su30_1, ref_pos)
	_check_su30_jet_spectacle(_su30_2, ref_pos)


func _resolve_su30_group_fallback() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var sq := tree.get_first_node_in_group("su30_squadron")
	if sq != null and is_instance_valid(sq) and sq.has_method("get_jet_node"):
		if _su30_1 == null or not is_instance_valid(_su30_1):
			_su30_1 = sq.call("get_jet_node", 0) as Node3D
		if _su30_2 == null or not is_instance_valid(_su30_2):
			_su30_2 = sq.call("get_jet_node", 1) as Node3D
		return
	var fighters := tree.get_nodes_in_group("su30_fighter")
	for f in fighters:
		if f is Node3D and is_instance_valid(f):
			var fn := f as Node3D
			var aid := str(fn.get("aircraft_id"))
			if aid == "su30_1" and (_su30_1 == null or not is_instance_valid(_su30_1)):
				_su30_1 = fn
			elif aid == "su30_2" and (_su30_2 == null or not is_instance_valid(_su30_2)):
				_su30_2 = fn


func _check_su30_jet_spectacle(jet: Node3D, ref_pos: Vector3) -> void:
	if jet == null or not is_instance_valid(jet):
		return
	var pos_j: Vector3 = jet.call("get_aircraft_world_pos") as Vector3 if jet.has_method("get_aircraft_world_pos") else jet.global_position
	var air_j: bool = bool(jet.call("is_airborne")) if jet.has_method("is_airborne") else (pos_j.y > AIRCRAFT_MIN_ALT_M)
	var alt_j: float = float(jet.call("get_altitude_m")) if jet.has_method("get_altitude_m") else maxf(pos_j.y - 2.6, 0.0)
	if air_j and pos_j.y > AIRCRAFT_MIN_ALT_M and alt_j < SU30_SPECTACLE_MAX_ALT_M:
		_react_npcs_to_aircraft(pos_j, BARK_AIRCRAFT_SU30, ref_pos)


func _react_npcs_to_aircraft(ac_pos: Vector3, bark_pool: PackedStringArray, ref_pos: Vector3) -> void:
	var found := _query_nearby_indices(Vector2(ac_pos.x, ac_pos.z), AIRCRAFT_REACT_RADIUS_M, _query_idx_buf)
	if found <= 0:
		return
	var allow_barks := not _is_cinematic_playing() and not _is_title_screen_open()
	var barks_used := 0
	for fi in range(found):
		var idx := _query_idx_buf[fi]
		if _npc_spectacle_cd[idx] > 0.0:
			continue
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked() or _is_fixed_post_npc(npc):
			continue
		if npc.get_reflex_priority() >= 80:
			continue
		var pose := "point_sky" if (npc.is_child or (npc._rng_seed % 3 == 0)) else "watch_sky"
		var bark := ""
		if allow_barks and barks_used < 2 and _global_aircraft_bark_cd <= 0.0:
			if npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
				bark = _pick_from_pool(bark_pool, npc._rng_seed)
				barks_used += 1
				_global_aircraft_bark_cd = 10.0
		var delay := _human_delay(npc._rng_seed, 8)
		if npc.apply_brain_reflex("spectacle_aircraft", 80, 4.8, Vector3.INF, ac_pos, pose, bark, delay):
			npc.set_gaze_override(ac_pos, 4.8, 80)
			_npc_spectacle_cd[idx] = 35.0 + float(npc._rng_seed % 14)


# ==============================================================================
# P70: PHOTO MODE POSING & NATURAL COMMANDER GREETING
# ==============================================================================
func _tick_photo_mode() -> void:
	var photo_open := (
		_game_state != null
		and bool(_game_state.get("photo_mode_open"))
		and not _is_cinematic_playing()
		and not _is_title_screen_open()
	)
	if not photo_open:
		if _was_photo_mode_open:
			_was_photo_mode_open = false
			for i in range(_npc_count):
				if _npc_photo_active[i] != 0:
					_npc_photo_active[i] = 0
					var npc := _npcs[i]
					if npc != null and is_instance_valid(npc):
						npc.clear_brain_reflex("photo_mode")
		return

	_was_photo_mode_open = true
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam == null or not is_instance_valid(cam):
		return

	var cam_pos := cam.global_position
	var cam_fwd := -cam.global_transform.basis.z
	var cam_fwd_len_sq := cam_fwd.length_squared()
	if cam_fwd_len_sq < 0.0001:
		return
	cam_fwd /= sqrt(cam_fwd_len_sq)

	for i in range(_npc_count):
		_npc_photo_seen[i] = 0

	var in_interior := _is_player_strictly_indoors()
	var max_r2 := PHOTO_REACT_RADIUS_M * PHOTO_REACT_RADIUS_M

	if in_interior:
		# Scan NPCs staged in the current walkable interior room
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc == null or not is_instance_valid(npc):
				continue
			if not npc._staged_indoors or not npc._is_visible_context:
				continue
			_try_apply_photo_pose(i, npc, cam_pos, cam_fwd, max_r2)
	else:
		# Fast outdoor 16m grid query within 18m of camera
		var found := _query_nearby_indices(Vector2(cam_pos.x, cam_pos.z), PHOTO_REACT_RADIUS_M, _query_idx_buf)
		for fi in range(found):
			var idx := _query_idx_buf[fi]
			var npc := _npcs[idx]
			if npc == null or not is_instance_valid(npc):
				continue
			_try_apply_photo_pose(idx, npc, cam_pos, cam_fwd, max_r2)

	# Cleanly release any NPC that moved out of the camera's photo cone
	for i in range(_npc_count):
		if _npc_photo_active[i] != 0 and _npc_photo_seen[i] == 0:
			_npc_photo_active[i] = 0
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("photo_mode")


func _try_apply_photo_pose(idx: int, npc: IslandNPC, cam_pos: Vector3, cam_fwd: Vector3, max_r2: float) -> void:
	if _is_crew_deployed_or_scrambling(npc):
		return
	if npc.get_reflex_priority() > 72:
		return
	if npc.goal_mode == "volleyball":
		return
	if npc.goal_activity == "sleep_lie" or (npc._staged_indoors and npc._indoor_slot_activity == "sleep_lie"):
		return
	if not npc._staged_indoors and npc._indoor_state != 0:
		return
	var eye_y := 1.05 if npc.is_child else (1.36 if (npc.body_type == "teen_male" or npc.body_type == "teen_female") else 1.45)
	var target_eye := npc.global_position + Vector3(0.0, eye_y, 0.0)
	var to_npc := target_eye - cam_pos
	var d2 := to_npc.length_squared()
	if d2 > max_r2 or d2 < 0.04:
		return
	var inv_d := 1.0 / sqrt(d2)
	var view_dot := (to_npc.x * cam_fwd.x + to_npc.y * cam_fwd.y + to_npc.z * cam_fwd.z) * inv_d
	if view_dot <= PHOTO_MIN_VIEW_DOT:
		return

	var already_posing := (_npc_photo_active[idx] != 0)
	var pose := "salute" if npc.is_military else "photo_pose"
	var delay := 0.0 if already_posing else (_human_delay(npc._rng_seed, 9) * 0.55)
	if npc.apply_brain_reflex("photo_mode", 72, 2.2, Vector3.INF, cam_pos, pose, "", delay):
		npc.set_gaze_override(cam_pos, 2.2, 72)
		_npc_photo_active[idx] = 1
		_npc_photo_seen[idx] = 1


func _on_photo_saved(_entry: Dictionary) -> void:
	if _npc_count <= 0 or _is_cinematic_playing() or _is_title_screen_open():
		return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var ref_pos := cam.global_position if (cam != null and is_instance_valid(cam)) else _get_observer_pos()

	# Zero-alloc selection of the 2 closest posing NPCs
	var best1_idx := -1
	var best1_d2 := 1e12
	var best2_idx := -1
	var best2_d2 := 1e12
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		var d2 := npc.global_position.distance_squared_to(ref_pos)
		var was_posing := (_npc_photo_active[i] != 0 or npc.get_reflex_mode() == "photo_mode")
		if was_posing or (npc.is_talkable_in_current_context() and d2 <= 12.0 * 12.0):
			npc.record_episodic_event("photo_taken", 0.12)
		if not was_posing:
			continue
		if d2 < best1_d2:
			best2_idx = best1_idx
			best2_d2 = best1_d2
			best1_idx = i
			best1_d2 = d2
		elif d2 < best2_d2:
			best2_idx = i
			best2_d2 = d2

	if best1_idx >= 0:
		_show_photo_thanks(_npcs[best1_idx])
	if best2_idx >= 0 and best2_d2 <= 14.0 * 14.0:
		_show_photo_thanks(_npcs[best2_idx])


func _show_photo_thanks(npc: IslandNPC) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	var line := ""
	if npc.faction_group == "commander_family":
		if npc.npc_id == "fam_wife":
			line = _pick_from_pool(BARK_PHOTO_THANKS_FAMILY_WIFE, npc._rng_seed)
		else:
			line = _pick_from_pool(BARK_PHOTO_THANKS_FAMILY_KIDS, npc._rng_seed)
	elif npc.is_child:
		line = _pick_from_pool(BARK_PHOTO_THANKS_CHILD, npc._rng_seed)
	elif npc.is_military:
		line = _pick_from_pool(BARK_PHOTO_THANKS_MIL, npc._rng_seed)
	else:
		line = _pick_from_pool(BARK_PHOTO_THANKS_CIV, npc._rng_seed)
	npc.show_speech_bubble(line, 4.2)


func _tick_commander_greeting() -> void:
	if _global_greet_cd > 0.0 or _is_cinematic_playing() or _is_title_screen_open() or _is_player_strictly_indoors():
		return
	if _player == null or not is_instance_valid(_player):
		return
	if _game_state != null and bool(_game_state.get("photo_mode_open")):
		return
	if _is_player_strictly_indoors():
		return

	var ppos := _player.global_position
	var found := _query_nearby_indices(Vector2(ppos.x, ppos.z), GREET_RADIUS_M, _query_idx_buf)
	if found <= 0:
		return

	var best_idx := -1
	var best_d2 := GREET_RADIUS_M * GREET_RADIUS_M
	for fi in range(found):
		var idx := _query_idx_buf[fi]
		if _npc_greet_cd[idx] > 0.0:
			continue
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() >= 70:
			continue
		# Gate guards already have dedicated 16m gate-salute tracking in LivingIslandAI
		if npc.faction_group == "airfield_guard" or npc.npc_id == "hq_guard_1" or npc.npc_id == "hq_guard_2":
			continue
		var d2 := npc.global_position.distance_squared_to(ppos)
		if d2 < best_d2:
			best_d2 = d2
			best_idx = idx

	if best_idx < 0:
		return

	var chosen := _npcs[best_idx]
	var outfit_idx := int(_game_state.get("current_outfit")) if _game_state != null else 0
	var greet_line := _pick_outfit_greeting(chosen, outfit_idx)
	var pose := "wave"
	if chosen.npc_id == "fam_wife":
		pose = "wife_greet_warm"
	elif chosen.is_military:
		pose = "salute" if (outfit_idx == 0 or _combat_alert_active or _garrison_order == "flag_parade") else "salute_relax"
	var greet_prop := "" if chosen.is_military else "none"
	var delay := _human_delay(chosen._rng_seed, 10)
	if chosen.apply_brain_reflex("player_greet", 70, 3.2, Vector3.INF, ppos, sanitize_animation_name(pose), greet_line, delay, greet_prop):
		chosen.set_gaze_override(ppos + Vector3(0.0, 1.56, 0.0), 3.2, 70)
		chosen.last_player_greet_t = float(Time.get_ticks_msec()) * 0.001
		if chosen.faction_group == "commander_family":
			_npc_greet_cd[best_idx] = 32.0 + float((chosen._rng_seed * 11 + int(_elapsed_t)) % 18)
		else:
			_npc_greet_cd[best_idx] = 45.0 + float((chosen._rng_seed * 13 + int(_elapsed_t)) % 46)
		_global_greet_cd = 5.5


# ==============================================================================
# ZERO-ALLOC HELPERS & BARK SELECTORS
# ==============================================================================
func _human_delay(rng_seed: int, salt: int = 0) -> float:
	var h := absi((rng_seed * 37 + salt * 17) % 38)
	return 0.08 + float(h) * 0.01 # [0.08, 0.45] seconds


func _pick_from_pool(pool: PackedStringArray, seed_val: int) -> String:
	var sz := pool.size()
	if sz <= 0:
		return ""
	_bark_cycle = (_bark_cycle + 1) & 0x7FFFFFFF
	return pool[absi(seed_val + _bark_cycle) % sz]


func _pick_evade_bark(npc: IslandNPC, is_jeep: bool) -> String:
	if is_jeep:
		if npc.faction_group == "commander_family":
			if npc.npc_id == "fam_wife":
				return _pick_from_pool(BARK_EVADE_JEEP_FAMILY_WIFE, npc._rng_seed)
			return _pick_from_pool(BARK_EVADE_JEEP_FAMILY_KIDS, npc._rng_seed)
		return _pick_from_pool(BARK_EVADE_JEEP_MIL if npc.is_military else BARK_EVADE_JEEP_CIV, npc._rng_seed)
	return _pick_from_pool(BARK_EVADE_TRAFFIC_MIL if npc.is_military else BARK_EVADE_TRAFFIC_CIV, npc._rng_seed)


func _pick_outfit_greeting(npc: IslandNPC, outfit_idx: int) -> String:
	if npc.faction_group == "commander_family":
		if npc.npc_id == "fam_wife":
			match outfit_idx:
				0: return _pick_from_pool(BARK_GREET_FAMILY_WIFE_O0, npc._rng_seed)
				1: return _pick_from_pool(BARK_GREET_FAMILY_WIFE_O1, npc._rng_seed)
				2: return _pick_from_pool(BARK_GREET_FAMILY_WIFE_O2, npc._rng_seed)
				_: return _pick_from_pool(BARK_GREET_FAMILY_WIFE_O3, npc._rng_seed)
		elif npc.npc_id == "fam_son":
			return _pick_from_pool(BARK_GREET_FAMILY_SON, npc._rng_seed)
		return _pick_from_pool(BARK_GREET_FAMILY_DAUGHTER, npc._rng_seed)
	if npc.body_type == "monk_elder":
		return _pick_from_pool(BARK_GREET_MONK, npc._rng_seed)
	match outfit_idx:
		0:
			if npc.is_child:
				return _pick_from_pool(BARK_GREET_OUTFIT0_CHILD, npc._rng_seed)
			return _pick_from_pool(BARK_GREET_OUTFIT0_MIL if npc.is_military else BARK_GREET_OUTFIT0_CIV, npc._rng_seed)
		1:
			if npc.is_child:
				return _pick_from_pool(BARK_GREET_OUTFIT1_CHILD, npc._rng_seed)
			return _pick_from_pool(BARK_GREET_OUTFIT1_MIL if npc.is_military else BARK_GREET_OUTFIT1_CIV, npc._rng_seed)
		2:
			if npc.is_child:
				return _pick_from_pool(BARK_GREET_OUTFIT2_CHILD, npc._rng_seed)
			return _pick_from_pool(BARK_GREET_OUTFIT2_MIL if npc.is_military else BARK_GREET_OUTFIT2_CIV, npc._rng_seed)
		_:
			if npc.is_child:
				return _pick_from_pool(BARK_GREET_OUTFIT3_CHILD, npc._rng_seed)
			return _pick_from_pool(BARK_GREET_OUTFIT3_MIL if npc.is_military else BARK_GREET_OUTFIT3_CIV, npc._rng_seed)


func _is_fixed_post_npc(npc: IslandNPC) -> bool:
	return npc.has_method("is_fixed_guard_post") and bool(npc.call("is_fixed_guard_post"))


func _is_player_strictly_indoors() -> bool:
	if _interior_mgr == null or not is_instance_valid(_interior_mgr):
		return false
	if not bool(_interior_mgr.get("is_inside_interior")):
		return false
	if _interior_mgr.has_method("is_external_uav_pilot_view_active") and bool(_interior_mgr.call("is_external_uav_pilot_view_active")):
		return false
	return true


func _get_observer_pos() -> Vector3:
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null and is_instance_valid(cam):
			return cam.global_position
	if _player != null and is_instance_valid(_player):
		return _player.global_position
	return Vector3.ZERO


# ==============================================================================
# V6.8.0 DUTY LOCK SYNC, OUTDOOR BENCH DISCOVERY & POLITE COMMANDER YIELD
# ==============================================================================
func set_garrison_order_state(order_id: String, combat_active: bool) -> void:
	_garrison_order = order_id
	_combat_alert_active = combat_active or (order_id == "combat_alert")
	if _combat_alert_active or order_id == "flag_parade":
		clear_all_utility_behaviors()


func is_duty_order_locked_for_npc(npc: IslandNPC) -> bool:
	if npc != null and is_instance_valid(npc) and _is_crew_deployed_or_scrambling(npc):
		return true
	if _combat_alert_active or _garrison_order == "combat_alert" or _garrison_order == "flag_parade":
		return true
	if _garrison_order == "brigade_training" and npc != null and npc.is_military:
		return true
	if npc != null and is_instance_valid(npc):
		# Protect V10 scripted island duties & micro-performances from Utility AI theft!
		var ga := npc.goal_activity
		if (
			ga == "crouch_sort_produce"
			or ga == "mend_fishing_net"
			or ga == "pull_mooring_line"
			or ga == "rifle_guard_shift"
			or ga == "binocular_sweep"
			or ga == "elder_taichi"
			or ga == "incense_bow"
			or ga == "squad_morning_jog"
			or ga == "wife_tie_apron"
			or ga == "laundry_hang"
			or ga == "hold_child_hand"
			or npc.goal_move_anim == "squad_morning_jog"
		):
			return true
		if npc.faction_group == "market_vendor" and (ga == "market_bargain" or ga == "hand_over_bag"):
			return true
	return false


func clear_all_utility_behaviors() -> void:
	for cid in range(MAX_CLUSTERS):
		if _cl_active[cid] != 0:
			_dissolve_cluster(cid, false)
	for s in range(_seat_count):
		if _seat_occupants[s] != null:
			var occ := _seat_occupants[s]
			_release_seat_slot(s)
			if is_instance_valid(occ) and occ.get_reflex_mode() == "utility_seat":
				occ.clear_brain_reflex("utility_seat")
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc != null and is_instance_valid(npc):
			var p := npc.get_reflex_priority()
			if p > 0 and p <= 50:
				npc.clear_brain_reflex()


func _discover_outdoor_seats_once() -> void:
	if _seats_discovered or not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var anchors := tree.get_nodes_in_group("sittable_anchors")
	if anchors.is_empty():
		return
	_seats_discovered = true
	_seat_pos.clear()
	_seat_yaw.clear()
	_seat_height.clear()
	_seat_occupants.clear()
	_seat_occ_npc_i.clear()

	for i in range(anchors.size()):
		var node := anchors[i]
		if node == null or not is_instance_valid(node) or not (node is Node3D):
			continue
		var n3 := node as Node3D
		var spos: Vector3 = n3.get_meta("seat_pos", n3.global_position)
		# Skip indoor seats (Y < -10m) and offshore DK1 platform seats!
		if spos.y < -10.0 or spos.y > 12.0:
			continue
		var stype: String = str(n3.get_meta("seat_type", "stone_bench"))
		# Skip offshore DK1 bench, Market Tea Stools, and scheduled Open-Air Canteen chairs
		# (canteen chairs are managed by LivingIslandAI + Commander sit anchors; prevents double-booking!)
		if stype == "dk1_tea_bench" or stype == "market_tea_stool" or stype == "canteen_chair" or spos.x < -340.0 or spos.x > 340.0 or spos.z < -460.0 or spos.z > 40.0:
			continue
		var syaw: float = float(n3.get_meta("yaw", n3.global_rotation.y))
		var sh: float = float(n3.get_meta("seat_height", 0.49))
		if sh <= 0.05:
			sh = 0.49
		_seat_pos.append(spos)
		_seat_yaw.append(syaw)
		_seat_height.append(sh)
		_seat_occupants.append(null)
		_seat_occ_npc_i.append(-1)
	_seat_count = _seat_pos.size()


func release_npc_seat(npc: IslandNPC) -> void:
	if npc == null or _seat_count <= 0:
		return
	for s in range(_seat_count):
		if _seat_occupants[s] == npc:
			_release_seat_slot(s)
			return


func _release_seat_slot(seat_idx: int) -> void:
	if seat_idx < 0 or seat_idx >= _seat_count:
		return
	var npc_i := _seat_occ_npc_i[seat_idx]
	if npc_i >= 0 and npc_i < _slot_cap and _npc_seat_idx[npc_i] == seat_idx:
		_npc_seat_idx[npc_i] = -1
	_seat_occupants[seat_idx] = null
	_seat_occ_npc_i[seat_idx] = -1


func _tick_seat_reservations() -> void:
	if _seat_count <= 0:
		return
	var title_open := _is_title_screen_open()
	var check_player := (not title_open and _player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos := _player.global_position if check_player else Vector3.ZERO
	var yield_r2 := UTILITY_BENCH_PLAYER_YIELD_M * UTILITY_BENCH_PLAYER_YIELD_M

	for s in range(_seat_count):
		var occ := _seat_occupants[s]
		if occ == null:
			continue
		var npc_i := _seat_occ_npc_i[s]
		if not is_instance_valid(occ) or _is_crew_deployed_or_scrambling(occ) or not occ.is_physically_outdoors() or occ.get_reflex_mode() != "utility_seat" or occ.duty_lock >= 0.5:
			_release_seat_slot(s)
			if is_instance_valid(occ):
				occ.clear_brain_reflex("utility_seat")
			continue
		# Smooth seated micro-transition: once locked onto bench with plain sit_chair, relax naturally into sit_idle_relaxed!
		if occ._reflex_seated and occ._reflex_pose == "sit_chair" and (occ._reflex_prop.is_empty() or occ._reflex_prop == "none"):
			occ._reflex_pose = "sit_idle_relaxed"
		if check_player:
			var spos := _seat_pos[s]
			if absf(ppos.y - spos.y) < 2.2:
				var dx := ppos.x - spos.x
				var dz := ppos.z - spos.z
				if dx * dx + dz * dz < yield_r2:
					var was_close := occ._reflex_seated or occ.global_position.distance_squared_to(spos) <= 9.0
					var syaw := _seat_yaw[s]
					_release_seat_slot(s)
					occ.clear_brain_reflex("utility_seat")
					if npc_i >= 0 and npc_i < _slot_cap:
						_npc_utility_cd[npc_i] = 20.0
					if was_close:
						var fwd_x := -sin(syaw)
						var fwd_z := -cos(syaw)
						var bench_rx := cos(syaw)
						var bench_rz := -sin(syaw)
						var player_lat := dx * bench_rx + dz * bench_rz
						var side_sign := (-1.0 if player_lat > 0.0 else 1.0) if absf(player_lat) > 0.15 else (1.0 if ((occ._rng_seed % 2) == 0) else -1.0)
						var lat_dist := 1.10 + 0.65
						var clear_raw := Vector3(spos.x + fwd_x * 1.15 + bench_rx * (side_sign * lat_dist), spos.y, spos.z + fwd_z * 1.15 + bench_rz * (side_sign * lat_dist))
						var clear_pos := occ.snap_point_to_navmesh(clear_raw)
						if Vector2(clear_pos.x - ppos.x, clear_pos.z - ppos.z).length_squared() < 1.25 * 1.25:
							var alt_raw := Vector3(spos.x + fwd_x * 1.15 - bench_rx * (side_sign * lat_dist), spos.y, spos.z + fwd_z * 1.15 - bench_rz * (side_sign * lat_dist))
							var alt_pos := occ.snap_point_to_navmesh(alt_raw)
							if Vector2(alt_pos.x - ppos.x, alt_pos.z - ppos.z).length_squared() > Vector2(clear_pos.x - ppos.x, clear_pos.z - ppos.z).length_squared():
								clear_pos = alt_pos
						var bark := ""
						if occ.faction_group == "commander_family":
							bark = _pick_from_pool(BARK_SEAT_YIELD_FAMILY_WIFE if occ.npc_id == "fam_wife" else BARK_SEAT_YIELD_FAMILY_KIDS, occ._rng_seed)
						else:
							bark = _pick_from_pool(BARK_SEAT_YIELD_MIL if occ.is_military else BARK_SEAT_YIELD_CIV, occ._rng_seed)
						var pose := "salute_relax" if occ.is_military else ("wife_greet_warm" if occ.npc_id == "fam_wife" else "wave")
						occ.apply_brain_reflex("seat_yield", 55, 2.8, clear_pos, ppos, sanitize_animation_name(pose), bark, 0.0, "" if occ.is_military else "none")
						occ.set_gaze_override(ppos + Vector3(0.0, 1.56, 0.0), 2.8, 56)


func _find_best_free_seat(npc_idx: int, npc_pos: Vector3, max_dist: float) -> int:
	if _seat_count <= 0:
		return -1
	var check_player := (_player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos := _player.global_position if check_player else Vector3.ZERO
	var excl_r2 := UTILITY_BENCH_PLAYER_EXCLUDE_M * UTILITY_BENCH_PLAYER_EXCLUDE_M
	var near_r2 := UTILITY_BENCH_PLAYER_RESERVE_M * UTILITY_BENCH_PLAYER_RESERVE_M
	var max_d2 := max_dist * max_dist

	var free_near_player := 0
	if check_player:
		for s in range(_seat_count):
			if _seat_occupants[s] != null:
				continue
			var sp := _seat_pos[s]
			var dxp := sp.x - ppos.x
			var dzp := sp.z - ppos.z
			if dxp * dxp + dzp * dzp <= near_r2:
				free_near_player += 1

	var best_s := -1
	var best_score := 1e12
	var start_s := (npc_idx * 3) % _seat_count
	for off in range(_seat_count):
		var s := (start_s + off) % _seat_count
		if _seat_occupants[s] != null:
			continue
		var sp := _seat_pos[s]
		var dx := sp.x - npc_pos.x
		var dz := sp.z - npc_pos.z
		var d2 := dx * dx + dz * dz
		if d2 > max_d2:
			continue
		if check_player:
			var dxp := sp.x - ppos.x
			var dzp := sp.z - ppos.z
			var dp2 := dxp * dxp + dzp * dzp
			if dp2 < excl_r2:
				continue
			if dp2 <= near_r2 and free_near_player <= 1:
				continue
		# Avoid seats already physically occupied by a non-utility NPC within 0.85m
		var near_occ := _query_nearby_indices(Vector2(sp.x, sp.z), 0.90, _query_idx_buf)
		var seat_crowded := false
		for ni in range(near_occ):
			var oi := _query_idx_buf[ni]
			if oi != npc_idx:
				seat_crowded = true
				break
		if seat_crowded:
			continue
		# Slight deterministic spread so neighbors diversify across nearby benches
		var jitter := float((npc_idx * 17 + s * 13) % 7) * 4.0
		var score := d2 + jitter
		if score < best_score:
			best_score = score
			best_s = s
	return best_s


# ==============================================================================
# V6.8.0 TIME-SLICED UTILITY AI (10 NPCS/FRAME ~7.1 Hz/NPC, ZERO ALLOC)
# ==============================================================================
func _tick_utility_slice() -> void:
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if _npc_count > _slot_cap:
		_ensure_buffers_allocated(_npc_count)
	if _is_player_strictly_indoors():
		return

	var block_actions := _combat_alert_active or _weather_is_wet or _weather_is_gale or (_storm_stage >= 1 and _storm_stage <= 3)
	if not block_actions and _game_state != null:
		if bool(_game_state.get("cinematic_playing")) or bool(_game_state.get("photo_mode_open")):
			block_actions = true

	var slice_n := mini(UTILITY_SLICE_SIZE, _npc_count)
	for _k in range(slice_n):
		var idx := _utility_cursor
		_utility_cursor = (_utility_cursor + 1) % _npc_count
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc):
			continue
		var dt_slice := clampf(_elapsed_t - _npc_last_util_t[idx], 0.0, 0.50)
		_npc_last_util_t[idx] = _elapsed_t
		if _npc_utility_cd[idx] > 0.0:
			_npc_utility_cd[idx] = maxf(0.0, _npc_utility_cd[idx] - dt_slice)

		if not npc.is_physically_outdoors():
			npc.need_rest = maxf(0.08, npc.need_rest - dt_slice * 0.015)
			continue

		npc.compute_duty_lock()

		var rmode := npc.get_reflex_mode()
		if rmode == "utility_seat":
			if npc._reflex_seated:
				npc.need_rest = maxf(0.05, npc.need_rest - dt_slice * 0.032)
				npc.need_refreshment = maxf(0.05, npc.need_refreshment - dt_slice * 0.028)
				npc.mood_energy = minf(1.0, npc.mood_energy + dt_slice * 0.008)
			continue
		elif rmode == "utility_social":
			npc.need_social = maxf(0.05, npc.need_social - dt_slice * 0.035)
			continue
		elif rmode == "utility_micro":
			npc.need_curiosity = maxf(0.05, npc.need_curiosity - dt_slice * 0.034)
			npc.need_rest = maxf(0.05, npc.need_rest - dt_slice * 0.016)
			continue

		# Advance scalar needs smoothly (pure scalar math, 0 alloc!)
		npc.need_rest = minf(1.0, npc.need_rest + dt_slice * 0.0042)
		npc.need_social = minf(1.0, npc.need_social + dt_slice * 0.0048)
		npc.need_refreshment = minf(1.0, npc.need_refreshment + dt_slice * 0.0038)
		npc.need_curiosity = minf(1.0, npc.need_curiosity + dt_slice * 0.0044)
		npc.mood_energy = lerpf(npc.mood_energy, 0.76, clampf(dt_slice * 0.004, 0.0, 0.1))

		# Strict Duty Lock & Reflex Guardrails: sentries/operators/busy/alerted NPCs NEVER leave post!
		if block_actions or npc.duty_lock >= 0.5 or npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() >= 35 or npc._reaction_timer > 0.0 or npc._pair_timer > 0.0:
			continue
		if _npc_utility_cd[idx] > 0.0 or _npc_seat_idx[idx] >= 0 or _npc_cluster_id[idx] >= 0:
			continue

		# Score 3 Utility Candidates (pure scalar math, 0 heap allocs!)
		var s_seat := maxf(npc.need_rest, npc.need_refreshment) * 1.04 + (0.06 if not npc.is_child else -0.06)
		var s_social := npc.need_social * 1.08 + (0.05 if npc.is_child else 0.0)
		var s_micro := npc.need_curiosity * 1.02 + npc.need_rest * 0.15

		var best_s := maxf(s_seat, maxf(s_social, s_micro))
		if best_s < 0.52:
			continue

		var started := false
		if s_social >= s_seat and s_social >= s_micro:
			started = _try_form_social_cluster(idx)
			if not started and s_seat >= s_micro:
				started = _try_start_utility_seat(idx, npc)
			if not started:
				started = _try_start_utility_micro(idx, npc)
		elif s_seat >= s_micro:
			started = _try_start_utility_seat(idx, npc)
			if not started and s_social >= s_micro:
				started = _try_form_social_cluster(idx)
			if not started:
				started = _try_start_utility_micro(idx, npc)
		else:
			started = _try_start_utility_micro(idx, npc)
			if not started and s_seat >= s_social:
				started = _try_start_utility_seat(idx, npc)
			if not started:
				started = _try_form_social_cluster(idx)

		if not started:
			_npc_utility_cd[idx] = 6.0


func _try_start_utility_seat(idx: int, npc: IslandNPC) -> bool:
	if _seat_count <= 0:
		return false
	var seat_idx := _find_best_free_seat(idx, npc.global_position, UTILITY_BENCH_SEARCH_M)
	if seat_idx < 0:
		return false

	var spos := _seat_pos[seat_idx]
	var syaw := _seat_yaw[seat_idx]
	var sh := _seat_height[seat_idx]
	var look_pt := spos + Vector3(-sin(syaw) * 4.0, 1.35, -cos(syaw) * 4.0)

	var pose := "sit_chair"
	var prop := "none"
	var is_monk := (npc.body_type == "monk_elder")
	if npc.is_child:
		pose = "sit_talk" if ((npc._rng_seed + int(_elapsed_t)) % 2 == 0) else "sit_chair"
		prop = "none"
	elif is_monk:
		pose = "drink_tea" if npc.need_refreshment >= npc.need_rest else "sit_chair"
		prop = "coffee_cup" if pose == "drink_tea" else "none"
	elif npc.need_refreshment >= npc.need_rest:
		pose = "drink_tea"
		prop = "coffee_cup"
	elif ((npc._rng_seed + int(_elapsed_t)) % 3) == 0:
		pose = "check_phone"
		prop = "smartphone"
	else:
		pose = "sit_talk" if (npc._rng_seed % 2 == 0) else "sit_chair"
		prop = "none"

	var walk_dist := Vector2(spos.x - npc.global_position.x, spos.z - npc.global_position.z).length()
	var dwell_sec := 16.0 + float((npc._rng_seed * 7 + int(_elapsed_t)) % 13) # 16..28s
	var total_dur := dwell_sec + walk_dist * 0.52 + 2.5
	var delay := _human_delay(npc._rng_seed, 12) * 0.5
	if npc.apply_brain_reflex("utility_seat", 40, total_dur, spos, look_pt, pose, "", delay, prop, sh):
		_seat_occupants[seat_idx] = npc
		_seat_occ_npc_i[seat_idx] = idx
		_npc_seat_idx[idx] = seat_idx
		_npc_utility_cd[idx] = total_dur + 12.0 + float(npc._rng_seed % 10)
		return true
	return false


func _try_start_utility_micro(idx: int, npc: IslandNPC) -> bool:
	var npos := npc.global_position
	var roll := absi(npc._rng_seed + int(_elapsed_t * 0.5)) % 4
	var hr := float(_game_state.get("time_of_day")) if (_game_state != null and _game_state.get("time_of_day") != null) else 12.0

	# 0. V10 Contextual Micro-Transitions (Zero-Alloc, Zone & Time-of-Day Aware -> ZERO fallback to static idle!)
	if not npc.is_child:
		# 0a. Midday tropical heat (11:30-14:00) -> outdoor adult civilians fan themselves naturally
		if not npc.is_military and hr >= 11.5 and hr < 14.0 and roll <= 1:
			if npc.apply_brain_reflex("utility_micro", 36, 5.2, Vector3.INF, Vector3.INF, "hand_fan_heat", "", _human_delay(npc._rng_seed, 22) * 0.4, "none", 0.0):
				npc.need_rest = maxf(0.10, npc.need_rest - 0.18)
				_npc_utility_cd[idx] = 16.0 + float(npc._rng_seed % 8)
				return true
		# 0b. Near Sovereignty Monument (< 24m) -> visitors & civilians snap a souvenir selfie!
		if not npc.is_military and roll == 0:
			var d_mon_sq := Vector2(npos.x - MONUMENT_POS.x, npos.z - MONUMENT_POS.z).length_squared()
			if d_mon_sq <= 24.0 * 24.0 and d_mon_sq >= 4.0 * 4.0:
				if npc.apply_brain_reflex("utility_micro", 36, 5.6, Vector3.INF, MONUMENT_POS + Vector3(0.0, 2.2, 0.0), "monument_selfie", "", _human_delay(npc._rng_seed, 23) * 0.4, "smartphone", 0.0):
					npc.set_gaze_override(MONUMENT_POS + Vector3(0.0, 2.2, 0.0), 5.6, 38)
					npc.need_curiosity = maxf(0.10, npc.need_curiosity - 0.28)
					_npc_utility_cd[idx] = 22.0 + float(npc._rng_seed % 9)
					return true
		# 0c. Near Chua Truong Sa Lon (< 22m) -> reverent incense bow
		if not npc.is_military and roll <= 1:
			var d_pag_sq := Vector2(npos.x - PAGODA_YARD_POS.x, npos.z - PAGODA_YARD_POS.z).length_squared()
			if d_pag_sq <= 22.0 * 22.0:
				if npc.apply_brain_reflex("utility_micro", 36, 5.4, Vector3.INF, PAGODA_YARD_POS + Vector3(0.0, 1.8, -6.0), "incense_bow", "", _human_delay(npc._rng_seed, 24) * 0.4, "none", 0.0):
					npc.need_rest = maxf(0.10, npc.need_rest - 0.22)
					_npc_utility_cd[idx] = 22.0 + float(npc._rng_seed % 9)
					return true
		# 0d. Near Open-Air Canteen (< 22m, 16:30-21:00) -> convivial canteen_laugh_pat!
		if hr >= 16.5 and hr < 21.0 and roll <= 1:
			var d_can_sq := Vector2(npos.x - CANTEEN_CENTER_POS.x, npos.z - CANTEEN_CENTER_POS.z).length_squared()
			if d_can_sq <= 22.0 * 22.0:
				if npc.apply_brain_reflex("utility_micro", 36, 4.8, Vector3.INF, CANTEEN_CENTER_POS + Vector3(0.0, 1.5, 0.0), "canteen_laugh_pat", "", _human_delay(npc._rng_seed, 25) * 0.4, "none", 0.0):
					npc.need_social = maxf(0.10, npc.need_social - 0.24)
					_npc_utility_cd[idx] = 17.0 + float(npc._rng_seed % 8)
					return true
		# 0e. Near Town Market (< 22m, 07:00-11:30) -> lively market_bargain / hand_over_bag!
		if not npc.is_military and hr >= 7.0 and hr < 11.5 and roll <= 1:
			var d_mkt_sq := Vector2(npos.x - MARKET_CENTER_POS.x, npos.z - MARKET_CENTER_POS.z).length_squared()
			if d_mkt_sq <= 22.0 * 22.0:
				var mkt_pose := "market_bargain" if ((npc._rng_seed + int(_elapsed_t)) % 2 == 0) else "hand_over_bag"
				if npc.apply_brain_reflex("utility_micro", 36, 4.8, Vector3.INF, MARKET_CENTER_POS + Vector3(0.0, 1.4, 0.0), mkt_pose, "", _human_delay(npc._rng_seed, 26) * 0.4, "none", 0.0):
					npc.need_social = maxf(0.10, npc.need_social - 0.22)
					_npc_utility_cd[idx] = 16.0 + float(npc._rng_seed % 8)
					return true
		# 0f. Off-duty Outdoor Military Micro-Checks (radio_shoulder_check / read_tactical_map / arms_crossed_brief)
		if npc.is_military and roll >= 2:
			var mil_pick := absi(npc._rng_seed + int(_elapsed_t * 0.25)) % 3
			var mil_pose := "radio_shoulder_check" if mil_pick == 0 else ("read_tactical_map" if mil_pick == 1 else "arms_crossed_brief")
			var mil_prop := "clipboard" if mil_pick == 1 else "none"
			if npc.apply_brain_reflex("utility_micro", 36, 5.2, Vector3.INF, Vector3.INF, mil_pose, "", _human_delay(npc._rng_seed, 27) * 0.4, mil_prop, 0.0):
				npc.need_curiosity = maxf(0.10, npc.need_curiosity - 0.20)
				_npc_utility_cd[idx] = 17.0 + float(npc._rng_seed % 8)
				return true

	# 1. Watch live island activity (HQ-571 at Mainland Port or C-295M at Stand 1) when within < 85m
	if roll == 0 or npc.need_curiosity >= 0.72:
		if _is_hq571_near_port():
			var d_port_sq := Vector2(npos.x - MAINLAND_PORT_CENTER.x, npos.z - MAINLAND_PORT_CENTER.z).length_squared()
			if d_port_sq <= UTILITY_WATCH_ACTIVITY_M * UTILITY_WATCH_ACTIVITY_M:
				var spot_p := _pick_spread_watch_spot(PORT_WATCH_SPOTS, idx, npc)
				var ship_xz := _get_hq571_pos_xz()
				var look_ship := Vector3(ship_xz.x, 5.5, ship_xz.y)
				var w_dist_p := Vector2(spot_p.x - npos.x, spot_p.z - npos.z).length()
				var dur_p := 10.5 + float(npc._rng_seed % 5) + w_dist_p * 0.50
				if npc.apply_brain_reflex("utility_micro", 36, dur_p, spot_p, look_ship, "watch_sky", "", _human_delay(npc._rng_seed, 14) * 0.5):
					npc.set_gaze_override(look_ship, dur_p, 38)
					_npc_utility_cd[idx] = dur_p + 14.0
					return true
		if _is_c295_at_stand1():
			var d_air_sq := Vector2(npos.x - C295_STAND1_LOOK.x, npos.z - C295_STAND1_LOOK.z).length_squared()
			if d_air_sq <= UTILITY_WATCH_ACTIVITY_M * UTILITY_WATCH_ACTIVITY_M:
				var spot_a := _pick_spread_watch_spot(AIRFIELD_WATCH_SPOTS, idx, npc)
				var w_dist_a := Vector2(spot_a.x - npos.x, spot_a.z - npos.z).length()
				var dur_a := 10.5 + float(npc._rng_seed % 5) + w_dist_a * 0.50
				if npc.apply_brain_reflex("utility_micro", 36, dur_a, spot_a, C295_STAND1_LOOK, "watch_sky", "", _human_delay(npc._rng_seed, 15) * 0.5):
					npc.set_gaze_override(C295_STAND1_LOOK, dur_a, 38)
					_npc_utility_cd[idx] = dur_a + 14.0
					return true

	# 2. Admire sea from nearest pre-baked coastal seawall lookout (< 38m)
	if roll <= 1:
		var best_li := -1
		var best_d2 := UTILITY_SEAWALL_SEARCH_M * UTILITY_SEAWALL_SEARCH_M
		var check_p := (_player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
		var ppos := _player.global_position if check_p else Vector3.ZERO
		for li in range(SEAWALL_LOOKOUTS.size()):
			var lp := SEAWALL_LOOKOUTS[li]
			var dx := lp.x - npos.x
			var dz := lp.z - npos.z
			var d2 := dx * dx + dz * dz
			if d2 > best_d2:
				continue
			if check_p:
				var dpx := lp.x - ppos.x
				var dpz := lp.z - ppos.z
				if dpx * dpx + dpz * dpz < 2.6 * 2.6:
					continue
			best_d2 = d2
			best_li = li
		if best_li >= 0:
			var lpos := SEAWALL_LOOKOUTS[best_li]
			var ldir := SEAWALL_LOOK_DIRS[best_li]
			# Subtle deterministic lateral offset so 2 NPCs admiring the sea stand side by side
			var lat_off := (float(npc._rng_seed % 5) - 2.0) * 0.65
			var target_sea := Vector3(lpos.x - ldir.z * lat_off, lpos.y, lpos.z + ldir.x * lat_off)
			var look_sea := target_sea + ldir * 28.0 + Vector3(0.0, 2.2, 0.0)
			var walk_d := sqrt(best_d2)
			var dur_sea := 9.5 + float(npc._rng_seed % 5) + walk_d * 0.50
			var sea_pose := "watch_sky"
			var sea_prop := "none"
			if npc.is_military and (npc._rng_seed % 2 == 0):
				sea_pose = "binocular_sweep"
				sea_prop = "binoculars"
			elif npc.is_military:
				sea_pose = "arms_crossed_brief"
			elif npc._rng_seed % 2 == 1:
				sea_pose = "stretch_relax"
			if npc.apply_brain_reflex("utility_micro", 36, dur_sea, target_sea, look_sea, sanitize_animation_name(sea_pose), "", _human_delay(npc._rng_seed, 16) * 0.5, sea_prop, 0.0):
				npc.set_gaze_override(look_sea, dur_sea, 38)
				_npc_utility_cd[idx] = dur_sea + 14.0
				return true

	# 3. In-place stretch_relax (4.0s)
	if roll == 2 or npc.is_child or npc.body_type == "monk_elder" or (roll != 3 and npc.need_rest >= npc.need_curiosity):
		if npc.apply_brain_reflex("utility_micro", 36, 4.0, Vector3.INF, Vector3.INF, "stretch_relax", "", _human_delay(npc._rng_seed, 17) * 0.4, "none", 0.0):
			npc.need_rest = maxf(0.10, npc.need_rest - 0.22)
			_npc_utility_cd[idx] = 16.0 + float(npc._rng_seed % 8)
			return true

	# 4. In-place check_phone with smartphone prop (5.5s, adults only)
	if npc.apply_brain_reflex("utility_micro", 36, 5.5, Vector3.INF, Vector3.INF, "check_phone", "", _human_delay(npc._rng_seed, 18) * 0.4, "smartphone", 0.0):
		npc.need_curiosity = maxf(0.10, npc.need_curiosity - 0.26)
		_npc_utility_cd[idx] = 18.0 + float(npc._rng_seed % 8)
		return true
	return false


func _pick_spread_watch_spot(spots: PackedVector3Array, npc_idx: int, npc: IslandNPC) -> Vector3:
	var n_spots := spots.size()
	if n_spots <= 0:
		return npc.global_position
	var start_i := absi(npc._rng_seed) % n_spots
	var check_p := (_player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos := _player.global_position if check_p else Vector3.ZERO
	var best_i := start_i
	var best_occ := 999
	for off in range(n_spots):
		var si := (start_i + off) % n_spots
		var sp := spots[si]
		var occ := 0
		var near_n := _query_nearby_indices(Vector2(sp.x, sp.z), 1.65, _query_idx_buf)
		for ni in range(near_n):
			if _query_idx_buf[ni] != npc_idx:
				occ += 1
		if check_p:
			var dpx := sp.x - ppos.x
			var dpz := sp.z - ppos.z
			if dpx * dpx + dpz * dpz < 2.2 * 2.2:
				occ += 3
		if occ < best_occ:
			best_occ = occ
			best_i = si
			if occ == 0:
				break
	var base_sp := spots[best_i]
	var lat_x := (float(npc._rng_seed % 5) - 2.0) * 0.65
	if best_occ > 0:
		var push_sign := 1.0 if ((npc._rng_seed + best_occ) % 2 == 0) else -1.0
		lat_x = clampf(lat_x + push_sign * (0.85 * float(mini(best_occ, 2))), -2.4, 2.4)
	return npc.snap_point_to_navmesh(Vector3(base_sp.x + lat_x, base_sp.y, base_sp.z))


# ==============================================================================
# V6.8.0 2-3 NPC 2-TURN CONVERSATIONAL CLUSTERS (MAX_CLUSTERS=6, ZERO ALLOC)
# ==============================================================================
func _try_form_social_cluster(seed_idx: int) -> bool:
	var cid := -1
	for c in range(MAX_CLUSTERS):
		if _cl_active[c] == 0:
			cid = c
			break
	if cid < 0:
		return false

	var npc_a := _npcs[seed_idx]
	if npc_a == null or not is_instance_valid(npc_a):
		return false
	var pos_a := npc_a.global_position
	var found := _query_nearby_indices(Vector2(pos_a.x, pos_a.z), UTILITY_SOCIAL_SEARCH_M, _query_idx_buf)
	if found < 2:
		return false

	var idx_b := -1
	var best_b_score := -1.0
	var idx_c := -1
	var best_c_score := -1.0

	for fi in range(found):
		var oi := _query_idx_buf[fi]
		if oi == seed_idx or oi < 0 or oi >= _npc_count:
			continue
		if _npc_cluster_id[oi] >= 0 or _npc_seat_idx[oi] >= 0 or _npc_utility_cd[oi] > 0.0:
			continue
		var other := _npcs[oi]
		if other == null or not is_instance_valid(other) or _is_crew_deployed_or_scrambling(other) or not other.is_physically_outdoors():
			continue
		if absf(other.global_position.y - pos_a.y) > 1.8:
			continue
		if other.compute_duty_lock() >= 0.5 or other.is_busy_locked():
			continue
		if other.get_reflex_priority() >= 35 or other._reaction_timer > 0.0 or other._pair_timer > 0.0:
			continue
		var d2 := other.global_position.distance_squared_to(pos_a)
		if d2 < 0.85 * 0.85 or d2 > UTILITY_SOCIAL_SEARCH_M * UTILITY_SOCIAL_SEARCH_M:
			continue
		var p_score := other.need_social + (1.0 - sqrt(d2) / UTILITY_SOCIAL_SEARCH_M) * 0.45
		if p_score > best_b_score:
			idx_c = idx_b
			best_c_score = best_b_score
			idx_b = oi
			best_b_score = p_score
		elif p_score > best_c_score:
			idx_c = oi
			best_c_score = p_score

	if idx_b < 0:
		return false

	var npc_b := _npcs[idx_b]
	var npc_c: IslandNPC = _npcs[idx_c] if idx_c >= 0 else null
	var m_cnt := 3 if npc_c != null else 2

	# Compute meeting center snapped to NavMesh, clear of vehicle roads & player!
	var raw_center := (pos_a + npc_b.global_position + npc_c.global_position) / 3.0 if m_cnt == 3 else (pos_a + npc_b.global_position) * 0.5
	raw_center = _nudge_clear_of_roads(raw_center)
	var center := npc_a.snap_point_to_navmesh(raw_center)
	if center.y < 2.22 or not _is_clear_of_roads(center):
		return false
	if _player != null and is_instance_valid(_player) and not _is_player_strictly_indoors():
		var dpx := center.x - _player.global_position.x
		var dpz := center.z - _player.global_position.z
		if dpx * dpx + dpz * dpz < 2.4 * 2.4:
			return false

	# Arrange 2-3 members cleanly on a 1.5-2.0m circle facing center (radius 0.84m for 2 -> 1.68m; 0.95m for 3 -> 1.65m chord)
	var ring_r := 0.95 if m_cnt == 3 else 0.84
	var base_ang := atan2(pos_a.z - center.z, pos_a.x - center.x)
	var step_ang := TAU / float(m_cnt)
	var flat_base := cid * MAX_CLUSTER_MEMBERS

	_cl_members[flat_base + 0] = seed_idx
	_cl_members[flat_base + 1] = idx_b
	_cl_members[flat_base + 2] = idx_c

	var applied_all := true
	for mi in range(m_cnt):
		var m_idx := _cl_members[flat_base + mi]
		var m_npc := _npcs[m_idx]
		var ang := base_ang + float(mi) * step_ang
		var raw_spot := Vector3(center.x + cos(ang) * ring_r, center.y, center.z + sin(ang) * ring_r)
		var spot := m_npc.snap_point_to_navmesh(raw_spot)
		_cl_member_pos[flat_base + mi] = spot
		var delay := _human_delay(m_npc._rng_seed, 19 + mi) * 0.45
		if not m_npc.apply_brain_reflex("utility_social", 42, 16.0, spot, center, "listen_nod", "", delay):
			applied_all = false
			break

	if not applied_all:
		for mi in range(m_cnt):
			var m_idx := _cl_members[flat_base + mi]
			if m_idx >= 0 and m_idx < _npc_count:
				var mn := _npcs[m_idx]
				if mn != null and is_instance_valid(mn) and mn.get_reflex_mode() == "utility_social":
					mn.clear_brain_reflex("utility_social")
			_cl_members[flat_base + mi] = -1
		return false

	# Choose contextual topic (0=weather, 1=HQ-571, 2=C-295M, 3=volleyball, 4=mainland family)
	# Exclude commander_family from Topic 4 (calling mainland family — Commander Quoc Thong's family lives on Truong Sa!)
	var has_cmd_family := (
		npc_a.faction_group == "commander_family"
		or npc_b.faction_group == "commander_family"
		or (npc_c != null and npc_c.faction_group == "commander_family")
	)
	_cluster_topic_cycle = (_cluster_topic_cycle + 1) & 0x7FFFFFFF
	var topic := _cluster_topic_cycle % (4 if has_cmd_family else 5)
	if _is_hq571_near_port() and (_cluster_topic_cycle % 3 == 0):
		topic = 1
	elif _is_c295_at_stand1() and (_cluster_topic_cycle % 3 == 1):
		topic = 2
	elif _prev_vball_active and (_cluster_topic_cycle % 2 == 0):
		topic = 3
	if has_cmd_family and topic == 4:
		topic = 0

	_cl_active[cid] = 1 # walking_in
	_cl_topic[cid] = topic
	_cl_variant[cid] = (npc_a._rng_seed + _cluster_topic_cycle) % 2
	_cl_timer[cid] = 0.0
	_cl_member_cnt[cid] = m_cnt
	_cl_center[cid] = center
	_cl_turn1_spoken[cid] = 0
	_cl_turn2_spoken[cid] = 0
	for mi in range(m_cnt):
		var m_idx := _cl_members[flat_base + mi]
		_npc_cluster_id[m_idx] = cid
		_npc_utility_cd[m_idx] = 22.0 + float(mi * 2)
	return true


func _tick_social_clusters(step_dt: float) -> void:
	var ref_pos := _get_observer_pos()
	for cid in range(MAX_CLUSTERS):
		var state := _cl_active[cid]
		if state == 0:
			continue
		var m_cnt := _cl_member_cnt[cid]
		var flat_base := cid * MAX_CLUSTER_MEMBERS
		var valid := (m_cnt >= 2)
		var all_arrived := true

		for mi in range(m_cnt):
			var m_idx := _cl_members[flat_base + mi]
			if m_idx < 0 or m_idx >= _npc_count:
				valid = false
				break
			var mn := _npcs[m_idx]
			if mn == null or not is_instance_valid(mn) or _is_crew_deployed_or_scrambling(mn) or not mn.is_physically_outdoors() or mn.duty_lock >= 0.5:
				valid = false
				break
			if mn.get_reflex_mode() != "utility_social":
				valid = false
				break
			if state == 1:
				if mn._reflex_delay > 0.0:
					all_arrived = false
				elif not mn._reflex_arrived:
					var sp := _cl_member_pos[flat_base + mi]
					var dx := mn.global_position.x - sp.x
					var dz := mn.global_position.z - sp.z
					if dx * dx + dz * dz > 0.36 * 0.36:
						all_arrived = false

		if not valid:
			_dissolve_cluster(cid, false)
			continue

		_cl_timer[cid] += step_dt

		if state == 1:
			if all_arrived:
				for mi_s in range(m_cnt):
					var mn_s := _npcs[_cl_members[flat_base + mi_s]]
					mn_s._reflex_arrived = true
					mn_s._moving_speed = 0.0
					mn_s.velocity = Vector3.ZERO
					mn_s._cached_horiz_vel = Vector2.ZERO
					mn_s._is_phys_stationary = true
				_cl_active[cid] = 2
				_cl_timer[cid] = 0.0
				_cl_turn1_spoken[cid] = 0
				_cl_turn2_spoken[cid] = 0
			elif _cl_timer[cid] >= 9.0:
				_dissolve_cluster(cid, false)
			continue

		var npc_a := _npcs[_cl_members[flat_base + 0]]
		var npc_b := _npcs[_cl_members[flat_base + 1]]
		var npc_c: IslandNPC = _npcs[_cl_members[flat_base + 2]] if m_cnt >= 3 else null
		var a_eye_y := 1.08 if npc_a.is_child else (1.38 if (npc_a.body_type == "teen_male" or npc_a.body_type == "teen_female") else 1.56)
		var b_eye_y := 1.08 if npc_b.is_child else (1.38 if (npc_b.body_type == "teen_male" or npc_b.body_type == "teen_female") else 1.56)
		var a_eye := npc_a.global_position + Vector3(0.0, a_eye_y, 0.0)
		var b_eye := npc_b.global_position + Vector3(0.0, b_eye_y, 0.0)

		var allow_cluster_bubbles := not _is_cinematic_playing() and not _is_title_screen_open()
		var cl_center := _cl_center[cid]
		var cl_hr := float(_game_state.get("time_of_day")) if (_game_state != null and _game_state.get("time_of_day") != null) else 12.0
		var cl_near_canteen := (cl_hr >= 16.5 and cl_hr < 21.0 and Vector2(cl_center.x - CANTEEN_CENTER_POS.x, cl_center.z - CANTEEN_CENTER_POS.z).length_squared() <= 24.0 * 24.0)
		var cl_near_market := (cl_hr >= 7.0 and cl_hr < 11.5 and Vector2(cl_center.x - MARKET_CENTER_POS.x, cl_center.z - MARKET_CENTER_POS.z).length_squared() <= 24.0 * 24.0)
		var cl_all_mil := (npc_a.is_military and npc_b.is_military)
		var speak_pose_1 := "canteen_laugh_pat" if cl_near_canteen else ("market_bargain" if (cl_near_market and not cl_all_mil) else "talk_pair")
		var listen_pose_1 := "arms_crossed_brief" if cl_all_mil else ("hand_over_bag" if (cl_near_market and not cl_all_mil) else "listen_nod")
		if state == 2:
			# Turn 1 (0.0 .. 3.6s): Member A speaks Turn-1; B (and C) listen & gaze straight at A!
			if _cl_turn1_spoken[cid] == 0:
				_cl_turn1_spoken[cid] = 1
				var line1 := _get_cluster_line(_cl_topic[cid], _cl_variant[cid], true)
				npc_a.apply_brain_reflex("utility_social", 42, 8.2, Vector3.INF, b_eye, sanitize_animation_name(speak_pose_1), "", 0.0, "none")
				npc_a.set_gaze_override(b_eye, 3.6, 44)
				if allow_cluster_bubbles and npc_a.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					npc_a.show_speech_bubble(line1, 3.4)
				npc_b.apply_brain_reflex("utility_social", 42, 8.2, Vector3.INF, a_eye, sanitize_animation_name(listen_pose_1), "", 0.0, "none")
				npc_b.set_gaze_override(a_eye, 3.6, 44)
				if npc_c != null:
					npc_c.apply_brain_reflex("utility_social", 42, 8.2, Vector3.INF, a_eye, "listen_nod", "", 0.0, "none")
					npc_c.set_gaze_override(a_eye, 3.6, 44)
			if _cl_timer[cid] >= 3.8:
				_cl_active[cid] = 3
		elif state == 3:
			# Turn 2 (3.8 .. 7.4s): Member B looks straight at A & speaks exact matching Turn-2 answer; A (and C) listen & gaze at B!
			if _cl_turn2_spoken[cid] == 0:
				_cl_turn2_spoken[cid] = 1
				var line2 := _get_cluster_line(_cl_topic[cid], _cl_variant[cid], false)
				npc_b.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, a_eye, sanitize_animation_name(speak_pose_1), "", 0.0, "none")
				npc_b.set_gaze_override(a_eye, 3.6, 44)
				if allow_cluster_bubbles and npc_b.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					npc_b.show_speech_bubble(line2, 3.4)
				npc_a.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, b_eye, sanitize_animation_name(listen_pose_1), "", 0.0, "none")
				npc_a.set_gaze_override(b_eye, 3.6, 44)
				if npc_c != null:
					npc_c.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, b_eye, "listen_nod", "", 0.0, "none")
					npc_c.set_gaze_override(b_eye, 3.6, 44)
			if _cl_timer[cid] >= 7.4:
				_dissolve_cluster(cid, true)


func _dissolve_cluster(cid: int, completed: bool) -> void:
	if cid < 0 or cid >= MAX_CLUSTERS or _cl_active[cid] == 0:
		return
	var m_cnt := _cl_member_cnt[cid]
	var flat_base := cid * MAX_CLUSTER_MEMBERS
	for mi in range(MAX_CLUSTER_MEMBERS):
		var m_idx := _cl_members[flat_base + mi]
		_cl_members[flat_base + mi] = -1
		if mi < m_cnt and m_idx >= 0 and m_idx < _slot_cap:
			if _npc_cluster_id[m_idx] == cid:
				_npc_cluster_id[m_idx] = -1
			if m_idx < _npc_count:
				var mn := _npcs[m_idx]
				if mn != null and is_instance_valid(mn):
					if completed:
						mn.need_social = maxf(0.05, mn.need_social - 0.52)
						mn.mood_energy = minf(1.0, mn.mood_energy + 0.06)
					if mn.get_reflex_mode() == "utility_social":
						mn.clear_brain_reflex("utility_social")
					_npc_utility_cd[m_idx] = 20.0 + float((mn._rng_seed + mi * 3) % 11)
	_cl_active[cid] = 0
	_cl_member_cnt[cid] = 0
	_cl_timer[cid] = 0.0
	_cl_turn1_spoken[cid] = 0
	_cl_turn2_spoken[cid] = 0


func _get_cluster_line(topic: int, variant: int, is_turn1: bool) -> String:
	var v := absi(variant) % 2
	match topic:
		0:
			return CL_T0_TURN1[v] if is_turn1 else CL_T0_TURN2[v]
		1:
			return CL_T1_TURN1[v] if is_turn1 else CL_T1_TURN2[v]
		2:
			return CL_T2_TURN1[v] if is_turn1 else CL_T2_TURN2[v]
		3:
			return CL_T3_TURN1[v] if is_turn1 else CL_T3_TURN2[v]
		_:
			return CL_T4_TURN1[v] if is_turn1 else CL_T4_TURN2[v]


func _is_clear_of_roads(pt: Vector3) -> bool:
	# Keep social clusters clear of active Kamaz/BTR vehicle lanes & airfield apron/runway
	if pt.z < -250.0:
		return false
	if absf(pt.z + 196.0) < 3.4 and pt.x > -148.0 and pt.x < 30.0:
		return false
	if absf(pt.x + 142.0) < 3.4 and pt.z > -200.0 and pt.z < -142.0:
		return false
	if absf(pt.z + 146.0) < 3.4 and pt.x > -146.0 and pt.x < -88.0:
		return false
	if pt.x > 6.5 and pt.x < 21.5 and pt.z > -112.0 and pt.z < -22.0:
		return false
	if absf(pt.x - 143.0) < 3.4 and pt.z > -232.0 and pt.z < -160.0:
		return false
	return true


func _nudge_clear_of_roads(pt: Vector3) -> Vector3:
	var out := pt
	if absf(out.z + 196.0) < 3.4 and out.x > -148.0 and out.x < 30.0:
		out.z = -191.8 if out.z >= -196.0 else -200.2
	if absf(out.x + 142.0) < 3.4 and out.z > -200.0 and out.z < -142.0:
		out.x = -137.8 if out.x >= -142.0 else -146.2
	if absf(out.z + 146.0) < 3.4 and out.x > -146.0 and out.x < -88.0:
		out.z = -141.6 if out.z >= -146.0 else -150.4
	if out.x > 6.5 and out.x < 21.5 and out.z > -112.0 and out.z < -22.0:
		out.x = 23.0 if out.x >= 14.0 else 5.0
	if absf(out.x - 143.0) < 3.4 and out.z > -232.0 and out.z < -160.0:
		out.x = 138.6
	return out


# ==============================================================================
# V6.8.0 EPISODIC MEMORY WORLD DETECTORS (C-295M ARRIVAL, VOLLEYBALL, HQ-571)
# ==============================================================================
func _on_c295_cargo_delivered(_is_medevac: bool) -> void:
	if _is_cinematic_playing():
		return
	_record_c295_arrival_memory()


func _record_c295_arrival_memory() -> void:
	if _is_cinematic_playing():
		return
	if _elapsed_t - _last_c295_arrival_mem_t < 60.0:
		return
	_last_c295_arrival_mem_t = _elapsed_t
	_npc_count = _npcs.size()
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc != null and is_instance_valid(npc):
			if npc.is_physically_outdoors() or npc.goal_building_id == "air_terminal":
				npc.record_episodic_event("c295_arrival", 0.10)


func on_volleyball_state_changed(active: bool) -> void:
	_prev_vball_active = active
	if active and not _is_cinematic_playing():
		_record_volleyball_memory()


func _record_volleyball_memory() -> void:
	if _is_cinematic_playing():
		return
	if _elapsed_t - _last_vball_mem_t < 120.0:
		return
	_last_vball_mem_t = _elapsed_t
	_npc_count = _npcs.size()
	var r2 := 95.0 * 95.0
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.goal_mode == "volleyball":
			npc.record_episodic_event("volleyball", 0.12)
		elif npc.is_physically_outdoors():
			var dx := npc.global_position.x - VBALL_COURT_CENTER.x
			var dz := npc.global_position.z - VBALL_COURT_CENTER.z
			if dx * dx + dz * dz <= r2:
				npc.record_episodic_event("volleyball", 0.10)


func _tick_world_episodic_detectors() -> void:
	# 1. C-295M 8901 landing / arrival phase transition (LANDING_ROLLOUT = 7, CARGO_DELIVERED = 9)
	if _c295_transport != null and is_instance_valid(_c295_transport):
		var c295m := _c295_transport as C295TransportAviation
		var ph := int(c295m._phase) if c295m != null else -1
		if ph != _prev_c295_phase:
			if _prev_c295_phase >= 0 and (ph == 7 or ph == 9):
				_record_c295_arrival_memory()
			_prev_c295_phase = ph

	# 2. Active 3v3 Volleyball match detection via LivingIslandAI getter
	if _living_ai != null and is_instance_valid(_living_ai):
		var lai := _living_ai as LivingIslandAI
		if lai != null:
			var vb := lai.is_volleyball_active()
			if vb and (not _prev_vball_active or (_elapsed_t - _last_vball_mem_t) >= 120.0):
				_record_volleyball_memory()
			_prev_vball_active = vb


func _is_c295_at_stand1() -> bool:
	if _c295_transport == null or not is_instance_valid(_c295_transport):
		return false
	var c295m := _c295_transport as C295TransportAviation
	if c295m == null:
		return false
	# PARKED_STAND1(0), TAXI_IN_STAND1(8), CARGO_DELIVERED(9)
	var ph := int(c295m._phase)
	return ph == 0 or ph == 8 or ph == 9


func _is_hq571_near_port() -> bool:
	if _surface_fleet == null or not is_instance_valid(_surface_fleet):
		return false
	var sf := _surface_fleet as SurfaceFleet
	if sf == null:
		return false
	var ph := sf._hq561_phase
	if ph == "berthed" or ph == "berthing_lateral" or ph == "channel_approach":
		return true
	var p2 := sf.get_hq561_pos_xz()
	return p2.y < 140.0


func _get_hq571_pos_xz() -> Vector2:
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		var sf := _surface_fleet as SurfaceFleet
		if sf != null:
			return sf.get_hq561_pos_xz()
	return Vector2(-66.0, -24.8)
