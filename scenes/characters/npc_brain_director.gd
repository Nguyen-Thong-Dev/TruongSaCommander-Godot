extends Node
class_name NPCBrainDirector

const _SOCIAL_DATA = preload("res://scenes/systems/npc_social_data.gd")
const _SOCIAL_MEMORY = preload("res://scenes/systems/npc_social_memory.gd")

## V13.0.0 Utility AI 2.0 Living Island NPC Brain Director (Metal iOS 30/60 FPS, 100% Zero-Alloc Steady-State).
## Centralizes:
## 1. Pre-allocated 16m x 16m 2D Spatial Hash Grid (flat PackedInt32Array linked lists, 10 Hz rebuild)
##    for O(1)-neighborhood queries & drop-in grid-accelerated soft NPC + pet dog separation (3x3 cells).
## 2. World Stimulus Blackboard & 6-Tier Priority Reflex Stack (human latency 0.08-0.45s):
##    - P100 VEHICLE_EVADE: CommanderJeep (+Z fwd), KamAZ-65224 (+Z fwd), IslandTraffic (-Z fwd),
##         and HospitalAmbulance 115 (-Z fwd, 8-slot _veh_buf) moving corridors + horn honks
##    - P90  COMBAT_SHELTER & STORM_EMERGENCY (+ Post-Storm Rainbow Sky Viewing)
##    - P80  SPECTACLE_REACT: Bastion-P / S-400 launches & intercepts + low-flying aircraft
##         (C-295M, AEW&C, CASA-212, EC-225, VN-8618, Su-30MK2 x2, Ka-27PL, CSB SAR)
##    - P74..78 WORLD_EVENTS: Ambulance 115 emergency dispatch, SAR rescue celebration,
##         Warship/Submarine berth farewell & welcome, Promotion handshake congratulations
##    - P70  PLAYER_SOCIAL & PHOTO_MODE: Camera pose/salute, photo-saved thanks, outfit-aware greetings
##    - P62  WEATHER_SHELTER (Wind >= Beaufort 7 & Rain): Routes free-roaming outdoor civilians
##         toward nearest house porch / shelter with wind_hold_hat / rain_dash_cover / shelter_huddle
## 3. Nonlinear Time-Sliced Utility AI 2.0 (12 NPCs/frame, CCTV-outdoor safe, 6 needs x 5 traits + mood_energy):
##    - 120-Animation Whitelist (including all +25 V10, +5 V12, and +14 V13 animations)
##    - 2-Slot Shared & Solo Outdoor Stone Benches (-0.42m/+0.42m, tea/chess/book/phone) + Polite Commander Yield
##    - 10-Slot 3-Voice Social Clusters (11.0m radius, affinity scoring, rumor propagation, full 3 turns)
##    - 6-Slot Bilateral Paired Everyday Actions (handshake, shoulder pat, press photo, family affection, promotion)
##    - Expanded Coastal/Pier 3/HQ-179 Pier/Air Terminal/Volleyball/Sunset/Bang Vuong Night/Weekend Leisure
##    - Phu Quoc Dog Vang awareness (soft 0.65m evade + crouch petting) & Commander Family warm greetings
##    - Dual Episodic Memory Sync into NPCSocialMemory across all 18 island rumor tags
## Strict Guardrails: 0 new CharacterBody3D, 0 dynamic lights, 0 per-tick heap allocations,
## 0 Unicode emojis, 0 non-ASCII arrows, 0 U+2022 bullets, 100% metric units, full cleanup in _exit_tree().

const CELL_SIZE: float = 16.0
const INV_CELL_SIZE: float = 1.0 / CELL_SIZE
const GRID_MIN_X: float = -352.0
const GRID_MIN_Z: float = -480.0
const GRID_W: int = 52
const GRID_H: int = 44
const GRID_CELLS: int = GRID_W * GRID_H
const MAX_NPCS: int = 192

const BRAIN_TICK_INTERVAL: float = 0.10 # 10 Hz spatial grid + world stimulus blackboard
const NPC_MIN_SEP_DIST: float = 0.72
const NPC_SOFT_SEP_DIST: float = 1.08
const DOG_SEP_DIST: float = 0.65
const DOG_PET_RADIUS_M: float = 5.0
const FAM_GREET_RADIUS_M: float = 6.5
const FAM_OUTING_GREET_RADIUS_M: float = 8.0

const JEEP_HALF_LEN: float = 2.05
const JEEP_HALF_WIDTH: float = 1.05
const KAMAZ_HALF_LEN: float = 3.90
const KAMAZ_HALF_WIDTH: float = 1.35
const AMBULANCE_HALF_LEN: float = 2.725
const AMBULANCE_HALF_WIDTH: float = 1.075

const VEH_BUF_SLOTS: int = 8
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

# V13.0.0 Time-Sliced Utility AI 2.0, 2-Slot Bench Pool, 3-Voice Social Clusters & Bilateral Pairs
const UTILITY_SLICE_SIZE: int = 12 # 12 NPCs/frame -> ~5.0 Hz/NPC at 60 FPS for 144 NPCs (0 alloc!)
const UTILITY_BENCH_SEARCH_M: float = 44.0
const UTILITY_BENCH_PLAYER_RESERVE_M: float = 18.0
const UTILITY_BENCH_PLAYER_EXCLUDE_M: float = 3.5
const UTILITY_BENCH_PLAYER_YIELD_M: float = 2.6
const BENCH_HALF_OFFSET_M: float = 0.42 # Two seated slots along 1.68m stone bench (-0.42m / +0.42m)
const UTILITY_SOCIAL_SEARCH_M: float = 11.0
const UTILITY_SEAWALL_SEARCH_M: float = 42.0
const UTILITY_WATCH_ACTIVITY_M: float = 88.0
const MAX_CLUSTERS: int = 10
const MAX_CLUSTER_MEMBERS: int = 3
const CLUSTER_FLAT_SLOTS: int = MAX_CLUSTERS * MAX_CLUSTER_MEMBERS
const MAX_PAIRS: int = 6
const NUM_UTILITY_CANDS: int = 10
const HYSTERESIS_BONUS: float = 0.10

const VBALL_COURT_CENTER := Vector3(-240.0, 2.52, -203.0)
const C295_STAND1_LOOK := Vector3(90.0, 4.8, -296.0)
const MAINLAND_PORT_CENTER := Vector3(-56.0, 2.85, -36.0)
const MONUMENT_POS := Vector3(0.0, 2.52, -135.0)
const PAGODA_YARD_POS := Vector3(110.5, 2.48, -185.0)
const MARKET_CENTER_POS := Vector3(-86.0, 2.48, -179.0)
const CANTEEN_CENTER_POS := Vector3(-218.5, 2.52, -198.0)
const CULTURAL_PLAZA_POS := Vector3(-218.5, 2.52, -204.0)
const HOSPITAL_CENTER_POS := Vector3(-128.0, 2.48, -164.0)
const GUEST_HOUSE_CENTER_POS := Vector3(-46.0, 2.52, -172.0)
const HQ_PLAZA_CENTER_POS := Vector3(12.0, 2.52, -176.0)

const WEATHER_GALE_BEAUFORT_MIN: int = 7
const WEATHER_SHELTER_REFRESH_SEC: float = 2.0
const LAZY_RETRY_DELAY_SEC: float = 5.0
const SHIP_POLL_INTERVAL_SEC: float = 1.0

enum UtilCat {
	NONE = -1,
	SEAT_SHARED = 0,
	SEAT_SOLO = 1,
	SOCIAL_CLUSTER = 2,
	PAIRED_ACTION = 3,
	SPECTACLE_WATCH = 4,
	WEEKEND_LEISURE = 5,
	TACTICAL_DUTY = 6,
	ISLAND_UPKEEP = 7,
	PET_DOG = 8,
	FAM_WALK_GREET = 9,
}

enum PairKind {
	NONE = 0,
	MIL_HANDSHAKE = 1,
	MIL_SHOULDER_PAT = 2,
	PRESS_PHOTO = 3,
	FAMILY_LOVE = 4,
	PROMO_CONGRATS = 5,
}

# Complete V10 + V13 Animation Whitelist (120 valid HumanoidRigHelper.apply_pose() actions -> 0 idle fallbacks!)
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

const V13_NEW_ANIMATIONS: PackedStringArray = [
	"brief_tactical_map",
	"sing",
	"barista",
	"bed_rest",
	"pour_tea_seated",
	"play_chess_seated",
	"press_camera_shoot",
	"raise_hand_class",
	"check_wristwatch",
	"wipe_brow_heat",
	"yawn_stretch_tired",
	"shoulder_pat_buddy",
	"admire_flower_night",
	"walk_nod_greet",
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
	# V13.0.0 +14 Living Life, Seated Pair & Micro-Interaction Poses
	"brief_tactical_map": true,
	"sing": true,
	"barista": true,
	"bed_rest": true,
	"pour_tea_seated": true,
	"play_chess_seated": true,
	"press_camera_shoot": true,
	"raise_hand_class": true,
	"check_wristwatch": true,
	"wipe_brow_heat": true,
	"yawn_stretch_tired": true,
	"shoulder_pat_buddy": true,
	"admire_flower_night": true,
	"walk_nod_greet": true,
}

# Pre-baked safe coastal seawall, Pier 1, Pier 3 & HQ-179 Pier lookouts (100% clear of roads & water)
const SEAWALL_LOOKOUTS: PackedVector3Array = [
	Vector3(-204.0, 2.65, -135.0), # 0: Fishing Lock Quay West
	Vector3(-178.0, 2.65, -135.0), # 1: Fishing Lock Quay East
	Vector3(-150.0, 2.48, -139.0), # 2: Coastal Promenade West
	Vector3(-110.0, 2.52, -112.0), # 3: South Coastal Sports Park Seawall
	Vector3(-76.0,  2.85, -44.0),  # 4: Mainland Port West Edge
	Vector3(-38.0,  2.85, -44.0),  # 5: Mainland Port East Edge
	Vector3(-16.0,  2.52, -108.0), # 6: Central Plaza South Promenade
	Vector3( 34.0,  2.52, -106.0), # 7: Naval Pier SE Overlook
	Vector3( 88.0,  2.48, -126.0), # 8: SE Coastal Terrace
	Vector3(-212.0, 2.48, -158.0), # 9: Town West Seawall
	Vector3( 56.0,  2.85,  -2.0),  # 10: Pier 1 Naval Quay Overlook (clear harbor view toward Kilo 636 at Finger Pier 2 West)
	Vector3(212.5,  2.95,  42.0),  # 11: Pier 3 West (CSB 8005 Overlook, Z <= +66)
	Vector3(223.5,  2.95,  42.0),  # 12: Pier 3 East (CSB 8002 Overlook, Z <= +66)
	Vector3(218.0,  2.95,  60.0),  # 13: Pier 3 South Tip Overlook (Z <= +66)
	Vector3(382.0,  3.15,   2.2),  # 14: HQ-179 Flagship Pier Approach (X <= +405)
	Vector3(376.0,  3.15,   2.2),  # 15: HQ-179 Flagship Pier East (X <= +405)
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
	Vector3( 0.25, 0.0,  0.97),
	Vector3(-0.60, 0.0,  0.80),
	Vector3( 0.60, 0.0,  0.80),
	Vector3( 0.0,  0.0,  1.0),
	Vector3( 0.85, 0.0,  0.52),
	Vector3( 0.92, 0.0,  0.39),
]

const PORT_WATCH_SPOTS: PackedVector3Array = [
	Vector3(-64.0, 2.85, -39.5),
	Vector3(-52.0, 2.85, -39.5),
	Vector3(-43.0, 2.85, -40.5),
]
# Airport Terminal Forecourt spots (strictly Z >= -260.0, NEVER on runway or apron!)
const AIRFIELD_WATCH_SPOTS: PackedVector3Array = [
	Vector3(48.0,  2.52, -252.0),
	Vector3(62.0,  2.52, -252.0),
	Vector3(70.0,  2.52, -252.0),
	Vector3(82.0,  2.52, -252.0),
	Vector3(100.0, 2.52, -252.0),
]

# Volleyball 3v3 safe sideline spectator spots around VBALL_COURT_CENTER (-240, 2.52, -203)
const VBALL_SPECTATOR_SPOTS: PackedVector3Array = [
	Vector3(-244.5, 2.52, -193.5),
	Vector3(-239.5, 2.52, -193.5),
	Vector3(-234.5, 2.52, -193.5),
	Vector3(-229.5, 2.52, -200.5),
	Vector3(-229.5, 2.52, -205.5),
]

# Real Bang Vuong tree centers (from flora_multimesh.gd & BangVuongMiniGarden) for night flower admiring
const BANG_VUONG_LOOK_SPOTS: PackedVector3Array = [
	Vector3(  86.0, 2.52, -192.0), # Centerpiece Bang Vuong Mini Garden
	Vector3( -61.5, 2.52, -138.0), # SW Plaza Bang Vuong
	Vector3(  65.5, 2.52, -144.5), # SE Plaza Bang Vuong
	Vector3( -42.0, 2.52, -104.5), # South Plaza Bang Vuong
	Vector3(  46.0, 2.52, -106.0), # SE Promenade Bang Vuong
	Vector3(-114.0, 2.48, -206.0), # Town Avenue Bang Vuong
	Vector3(-156.0, 2.48, -184.0), # West Town Bang Vuong
	Vector3(-197.0, 2.48, -164.0), # Fishing Town Bang Vuong
]

# Garden & courtyard upkeep centers for civilian water_garden / sweep_broom
const GARDEN_UPKEEP_SPOTS: PackedVector3Array = [
	Vector3(  86.0, 2.52, -192.0), # Bang Vuong Mini Garden
	Vector3(-114.0, 2.48, -195.0), # Town Garden Strip
	Vector3(-164.0, 2.48, -195.0), # West Town Houses
	Vector3( 104.0, 2.48, -188.0), # Pagoda Courtyard
	Vector3( -44.0, 2.52, -166.0), # Guest House Forecourt
]

# Warship / Submarine berth reference coordinates (0=HQ-179, 1=CSB 8002, 2=CSB 8005, 3=Kilo 636 Finger Pier 2 West)
const VESSEL_BERTH_POS: PackedVector3Array = [
	Vector3(383.8, 3.15,   2.8),
	Vector3(223.5, 2.95,  54.0),
	Vector3(212.5, 2.95,  54.0),
	Vector3(144.2, 2.85,  52.0),
]
const VESSEL_LABELS: PackedStringArray = [
	"Kỳ Hạm HQ-179",
	"Tàu CSB 8002",
	"Tàu CSB 8005",
	"Tàu ngầm Kilo 636",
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

# 2-Slot Shared Stone Bench Banter Pools (Tea / Chess / Chat)
const BARK_BENCH_TEA_1: PackedStringArray = [
	"Ngồi làm chén trà nóng cho ấm người rồi hẵng đi tiếp nhé!",
	"Gió biển Trường Sa mát rượi, làm ly trà ngồi nghỉ chân thật dễ chịu!",
]
const BARK_BENCH_TEA_2: PackedStringArray = [
	"Trà pha thơm quá, ngồi hóng gió Trường Sa thế này quên hết mệt luôn!",
	"Cảm ơn bạn nhé, có người ngồi uống trà chuyện trò vui hẳn lên!",
]
const BARK_BENCH_CHESS_1: PackedStringArray = [
	"Ván cờ tướng này tôi đi Pháo đầu trước nhé, cẩn thận đấy!",
	"Nước Mã này giữ trung lộ chặt lắm, bạn tính phá thế nào đây?",
]
const BARK_BENCH_CHESS_2: PackedStringArray = [
	"Khoan đã để tôi lên Tượng phòng thủ, ván này đánh tới cùng luôn!",
	"Chiếu bí chưa dễ đâu nhé, tôi còn đôi Xe sẵn sàng phản công đấy!",
]
const BARK_BENCH_CHAT_1: PackedStringArray = [
	"Ngồi ghế đá ngắm mây trời Trường Sa thế này thấy bình yên thật!",
	"Hôm nay công việc trên đảo chạy đều tay quá bạn nhỉ!",
]
const BARK_BENCH_CHAT_2: PackedStringArray = [
	"Đúng rồi, đảo mình ngày càng khang trang, bà con ai cũng phấn khởi!",
	"Ừ, nghỉ chân vài phút rồi lại tiếp tục nhiệm vụ cho thật khỏe!",
]

# Bilateral Paired Everyday Action Pools
const BARK_PAIR_HANDSHAKE_1: PackedStringArray = [
	"Chúc đồng chí ca trực mới vững tay súng, hoàn thành xuất sắc nhiệm vụ!",
	"Bắt tay cái nào đồng chí, hôm nay anh em phối hợp rất nhịp nhàng!",
]
const BARK_PAIR_HANDSHAKE_2: PackedStringArray = [
	"Cảm ơn đồng chí! Đơn vị luôn giữ vững kỷ luật và cảnh giác cao!",
	"Nhất trí luôn đồng chí, chúc anh em mình sức khỏe dồi dào!",
]
const BARK_PAIR_PAT_1: PackedStringArray = [
	"Hôm nay đồng chí làm tốt lắm, cố gắng phát huy tinh thần nhé!",
	"Đừng lo, anh em mình luôn sát cánh bên nhau giữ vững biển đảo!",
]
const BARK_PAIR_PAT_2: PackedStringArray = [
	"Cảm ơn đồng chí đã động viên, tôi thấy thêm bao nhiêu động lực!",
	"Có đồng đội tin tưởng thế này thì nhiệm vụ nào cũng hoàn thành tốt!",
]
const BARK_PAIR_PRESS_1: PackedStringArray = [
	"Mời mọi người giữ nguyên nụ cười nhé, tôi ghi lại tấm ảnh Trường Sa thật đẹp!",
	"Góc nắng biển đẹp quá, xin phép chụp một kiểu kỷ niệm gửi về đất liền nhé!",
]
const BARK_PAIR_PRESS_2: PackedStringArray = [
	"Nhà báo chụp đẹp gửi về đất liền cho bà con xem đảo mình khang trang nhé!",
	"Cảm ơn nhà báo! Chụp xong nhớ cho anh em xem lại với nhé!",
]
const BARK_PAIR_FAM_WIFE: PackedStringArray = [
	"Con hôm nay học bài có chăm không, nhớ uống nước nhiều khi chơi ngoài trời nhé!",
	"Lát nữa cả nhà mình cùng chờ bố Quốc Thông về ăn cơm tối nhé con!",
]
const BARK_PAIR_FAM_KID: PackedStringArray = [
	"Dạ vâng mẹ Phương Anh ơi, con luôn ngoan để bố mẹ vui lòng ạ!",
	"Con thích đi dạo gió biển cùng mẹ nhất trên đời luôn ạ!",
]

# Pet Dog Vang & Family Greeting Pools
const BARK_DOG_PET: PackedStringArray = [
	"Vàng ngoan quá, chú chó Phú Quốc của Thủ Trưởng lanh lợi thật đấy!",
	"Nào Vàng ơi, lại đây vỗ đầu cái nào, canh nhà giỏi quá!",
	"Bộ lông vàng xoáy lưng của Vàng trông oai phong ghê!",
]
const BARK_GREET_WIFE: PackedStringArray = [
	"Chào chị Phương Anh ạ! Hôm nay trời mát chị đi dạo thích quá!",
	"Chào chị Phương Anh, chúc gia đình Thủ Trưởng luôn mạnh khỏe hạnh phúc ạ!",
]
const BARK_GREET_SON: PackedStringArray = [
	"Chào cháu Quốc Minh nhé! Chiều nay có ra sân đánh bóng chuyền không cháu?",
	"Quốc Minh đi học về ngoan quá, cố gắng học giỏi nhé cháu!",
]
const BARK_GREET_DAUGHTER: PackedStringArray = [
	"Chào bé Minh Anh nhé! Hôm nay ở lớp có vui không cháu?",
	"Bé Minh Anh dễ thương quá, đi dạo nhớ cẩn thận nhé cháu!",
]
const BARK_OUTING_GREET_MIL: PackedStringArray = [
	"Chào Thủ Trưởng và gia đình đi dạo cuối tuần vui vẻ ạ!",
	"Chúc gia đình Thủ Trưởng ngày nghỉ thật ấm áp bên nhau ạ!",
	"Nghiêm! Chào Thủ Trưởng, chị Phương Anh cùng hai cháu đi dạo đảo ạ!",
]
const BARK_OUTING_GREET_CIV: PackedStringArray = [
	"Chào gia đình Thủ Trưởng Quốc Thông đi dạo đảo! Cả nhà đẹp đôi quá ạ!",
	"Chào anh chị Thủ Trưởng và hai bé đi chơi cuối tuần vui vẻ nhé!",
	"Hôm nay trời đẹp, chúc cả gia đình Thủ Trưởng dạo đảo thật vui ạ!",
]
const BARK_OUTING_GREET_CHILD: PackedStringArray = [
	"Cháu chào chú Thủ Trưởng, cô Phương Anh cùng anh Minh và bạn Minh Anh ạ!",
]
const BARK_OUTING_GREET_MONK: PackedStringArray = [
	"A Di Đà Phật! Chúc gia đình Thủ Trưởng ngày nghỉ dạo đảo thật an lành hạnh phúc!",
]
const BARK_CIVIC_ACTION_CHAT: PackedStringArray = [
	"Chiến dịch Hành quân Dân vận hôm nay quân dân chung tay dọn đảo sạch đẹp quá!",
	"Các chú Lữ đoàn 147 vừa phụ bà con tưới vườn rau lại giúp kiểm tra Âu Tàu, ấm tình thật!",
]
const BARK_CULTURAL_NIGHT_CHEER: PackedStringArray = [
	"Đêm văn nghệ quân dân Trường Sa tối nay rộn ràng quá, vỗ tay cổ vũ thôi!",
	"Tiếng đàn guitar và tiếng hát vang khắp khu Tây, tinh thần đảo mình tuyệt vời quá!",
]
const DEFAULT_OP_RUMOR_HUBS: PackedStringArray = [
	"cmd_cos", "cmd_pol", "cmd_ops", "civ_1", "fish_1", "cafe_owner", "lib_guitar", "med_doc",
]

# Spectacle & Leisure Barks
const BARK_VBALL_CHEER: PackedStringArray = [
	"Đập bóng đẹp quá! Cố lên cả hai đội ơi!",
	"Cứu bóng hay thật sự! Hoan hô sân bóng chuyền Trường Sa!",
]
const BARK_GUITAR_CHEER: PackedStringArray = [
	"Đàn guitar hay quá! Hát thêm bài về biển đảo đi bạn ơi!",
	"Buổi tối nghe tiếng đàn bên gió biển Trường Sa ấm lòng thật!",
]
const BARK_BANG_VUONG: PackedStringArray = [
	"Hoa Bàng Vuông đêm nay bung nở tinh khôi, hương thơm dịu quá!",
	"Mỗi tối hoa Bàng Vuông nở rộ nhìn đẹp như sao giữa biển trời!",
]
const BARK_SUNSET: PackedStringArray = [
	"Hoàng hôn Trường Sa nhuộm vàng cả mặt biển đẹp đến nao lòng!",
	"Đứng bờ kè ngắm mặt trời lặn ngoài khơi thấy bình yên thật sự!",
]

# Fallback 5 Topic-Paired 3-Voice Vietnamese Social Cluster Banks (used only if NPCSocialData returns empty)
const CL_T0_TURN1: PackedStringArray = [
	"Gió biển hôm nay thổi mát rượi, sóng ngoài khơi nhìn êm quá bạn nhỉ!",
	"Mùa này nắng Trường Sa rực rỡ nhưng chiều xuống gió biển dịu hẳn!",
]
const CL_T0_TURN2: PackedStringArray = [
	"Đúng rồi, nắng đẹp trời trong thế này ra dạo bờ kè thích thật đấy!",
	"Công nhận, cây Bàng Vuông với Phong Ba xanh um nên đứng dưới bóng mát lắm!",
]
const CL_T0_TURN3: PackedStringArray = [
	"Tranh thủ hóng gió một chút rồi lát về lo công việc chiều nhé mọi người!",
	"Có anh em chuyện trò thế này thấy đời sống trên đảo lúc nào cũng ấm áp!",
]

const CL_T1_TURN1: PackedStringArray = [
	"Nghe tin tàu HQ-571 chuyến này chở nhiều rau quả tươi và thư tay đất liền lắm!",
	"Mỗi lần thấy tàu vận tải HQ-571 kéo còi cập cảng là cả đảo lại rộn ràng hẳn lên!",
]
const CL_T1_TURN2: PackedStringArray = [
	"Thế hả, lát nữa ra cầu cảng đón tàu xem có bưu kiện từ gia đình gửi ra không!",
	"Đúng thật, tình cảm hậu phương đất liền gửi ra tiếp thêm bao nhiêu sức mạnh!",
]
const CL_T1_TURN3: PackedStringArray = [
	"Nhất định rồi, tối nay có rau tươi đất liền nấu bữa cơm ngon phải biết!",
	"Quân dân trên đảo ai cũng quý từng lá thư tay từ hậu phương gửi ra!",
]

const CL_T2_TURN1: PackedStringArray = [
	"Hôm nay máy bay C-295M 8901 bay qua đường băng 09/27 nghe tiếng động cơ khí thế quá!",
	"Bạn đã xem máy bay C-295M mở cửa khoang sau bốc hàng ở sân đỗ Stand 1 chưa?",
]
const CL_T2_TURN2: PackedStringArray = [
	"Có cầu hàng không C-295M nối đất liền, hàng tiếp tế với y tế khẩn cấp nhanh gọn hẳn!",
	"Rồi nhé, anh em kỹ thuật với xe dẫn đường làm việc nhịp nhàng chuyên nghiệp lắm!",
]
const CL_T2_TURN3: PackedStringArray = [
	"Nhìn sân bay Trường Sa hoạt động ngày đêm thấy đảo mình hiện đại quá!",
	"Chúc các tổ bay lúc nào cũng cất hạ cánh an toàn tuyệt đối!",
]

const CL_T3_TURN1: PackedStringArray = [
	"Chiều nay 16h30 ra sân thị trấn cổ vũ trận bóng chuyền 3v3 đèn pha nhé!",
	"Sân bóng chuyền ven biển chiều tối nào cũng đông vui nhất đảo luôn ấy!",
]
const CL_T3_TURN2: PackedStringArray = [
	"Nhất định rồi, mấy anh Lữ đoàn 147 với anh em ngư dân đập bóng căng lắm!",
	"Ừ, vừa hóng gió biển mát vừa reo hò cổ vũ xong ai cũng thấy khỏe khoắn hẳn!",
]
const CL_T3_TURN3: PackedStringArray = [
	"Hẹn mọi người ở ghế đá ven sân bóng chiều nay nhé, mang thêm nước mát!",
	"Chiều nay đội nào thắng cũng vui, tinh thần đoàn kết quân dân là nhất!",
]

const CL_T4_TURN1: PackedStringArray = [
	"Tối qua bạn gọi điện về đất liền thăm nhà chưa, ngoài ấy mọi người khỏe cả chứ?",
	"Sống ở Trường Sa xa quê nhưng có bà con và đồng đội quây quần thấy ấm lòng thật!",
]
const CL_T4_TURN2: PackedStringArray = [
	"Cảm ơn bạn, mình mới gọi về xong - nghe kể đảo mình khang trang mà gia đình mừng lắm!",
	"Chuẩn luôn, tối cuối tuần lại tụ tập Nhà Văn Hóa nghe đàn guitar hát về đất liền nhé!",
]
const CL_T4_TURN3: PackedStringArray = [
	"Mọi người ở nhà yên tâm là anh em ngoài này mạnh khỏe và đoàn kết lắm!",
	"Cuối tuần nhớ mang đàn ra quán nước giao lưu văn nghệ cho vui nhé!",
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
const BARK_EVADE_AMBULANCE: PackedStringArray = [
	"Khẩn cấp! Nhường đường cho Xe Cấp Cứu 115 ngay!",
	"Xe Cấp Cứu 115 hú còi tới kìa, dạt sát lề đường ngay!",
	"Nhanh lên bà con, mở thoáng đường cho Xe Cấp Cứu 115 đi qua!",
]
const BARK_AMBULANCE_ALERT: PackedStringArray = [
	"Xe Cấp Cứu 115 vừa xuất kích khẩn cấp, cầu mong bà con gặp nạn bình an!",
	"Nghe còi Xe 115 kìa, chắc có ca cứu hộ biển vừa cập đảo rồi!",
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
const BARK_AIRCRAFT_KA27: PackedStringArray = [
	"Trực thăng săn ngầm Ka-27PL cất cánh từ Kỳ Hạm HQ-179 kìa!",
	"Cánh quạt đồng trục Ka-27PL bay tuần tra uy lực quá!",
]
const BARK_AIRCRAFT_CSB_SAR: PackedStringArray = [
	"Trực thăng cứu hộ trên tàu CSB 8002 đang bay tuần tra kìa!",
	"Kíp bay SAR CSB 8002 bay đẹp quá!",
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

# --- Per-NPC Flat Cooldown, Need, Trait & Intent Tables ---
var _npc_greet_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_spectacle_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_evade_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_photo_active: PackedByteArray = PackedByteArray()
var _npc_photo_seen: PackedByteArray = PackedByteArray()
var _npc_seat_idx: PackedInt32Array = PackedInt32Array()
var _npc_seat_subslot: PackedInt32Array = PackedInt32Array()
var _npc_seat_want_pose: PackedStringArray = PackedStringArray()
var _npc_cluster_id: PackedInt32Array = PackedInt32Array()
var _npc_pair_id: PackedInt32Array = PackedInt32Array()
var _npc_utility_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_last_util_t: PackedFloat32Array = PackedFloat32Array()

# V13.0.0 Utility AI 2.0 Flat Per-NPC Buffers
var _npc_need_duty: PackedFloat32Array = PackedFloat32Array()
var _npc_last_action_cat: PackedInt32Array = PackedInt32Array()
var _npc_dog_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_fam_greet_cd: PackedFloat32Array = PackedFloat32Array()
var _npc_intent_text: PackedStringArray = PackedStringArray()
var _npc_trait_extro: PackedFloat32Array = PackedFloat32Array()
var _npc_trait_disc: PackedFloat32Array = PackedFloat32Array()
var _npc_trait_curio: PackedFloat32Array = PackedFloat32Array()
var _npc_trait_warm: PackedFloat32Array = PackedFloat32Array()
var _npc_trait_vital: PackedFloat32Array = PackedFloat32Array()
var _npc_profile_synced: PackedByteArray = PackedByteArray()
var _npc_last_synced_mood: PackedFloat32Array = PackedFloat32Array()

var _npc_id_to_idx: Dictionary = {}
var _fam_wife_idx: int = -1
var _fam_son_idx: int = -1
var _fam_daughter_idx: int = -1
var _vis1_idx: int = -1

# --- Cached 2-Slot Outdoor Bench Pool (discovered ONCE from "sittable_anchors", 0 per-frame scans!) ---
var _seats_discovered: bool = false
var _seat_count: int = 0
var _seat_pos: PackedVector3Array = PackedVector3Array()
var _seat_yaw: PackedFloat32Array = PackedFloat32Array()
var _seat_height: PackedFloat32Array = PackedFloat32Array()
var _seat_occ_a: Array[IslandNPC] = []
var _seat_occ_b: Array[IslandNPC] = []
var _seat_occ_a_i: PackedInt32Array = PackedInt32Array()
var _seat_occ_b_i: PackedInt32Array = PackedInt32Array()
var _seat_pair_mode: PackedInt32Array = PackedInt32Array() # 0=solo, 1=tea, 2=chess, 3=chat
var _seat_pair_chat_t: PackedFloat32Array = PackedFloat32Array()
var _seat_pair_turn: PackedByteArray = PackedByteArray()

# --- Fixed 2-3 NPC 3-Voice Social Cluster Pool (MAX_CLUSTERS = 10, flat typed arrays, 0 alloc!) ---
var _cl_active: PackedByteArray = PackedByteArray()
var _cl_topic: PackedInt32Array = PackedInt32Array()
var _cl_variant: PackedInt32Array = PackedInt32Array()
var _cl_timer: PackedFloat32Array = PackedFloat32Array()
var _cl_member_cnt: PackedInt32Array = PackedInt32Array()
var _cl_center: PackedVector3Array = PackedVector3Array()
var _cl_turn1_spoken: PackedByteArray = PackedByteArray()
var _cl_turn2_spoken: PackedByteArray = PackedByteArray()
var _cl_turn3_spoken: PackedByteArray = PackedByteArray()
var _cl_line1: PackedStringArray = PackedStringArray()
var _cl_line2: PackedStringArray = PackedStringArray()
var _cl_line3: PackedStringArray = PackedStringArray()
var _cl_rumor_tag: PackedStringArray = PackedStringArray()
var _cl_members: PackedInt32Array = PackedInt32Array()
var _cl_member_pos: PackedVector3Array = PackedVector3Array()
var _cl_listener_buf_1: Array = [""]
var _cl_listener_buf_2: Array = ["", ""]

# --- Fixed Bilateral Paired Everyday Action Pool (MAX_PAIRS = 6, flat typed arrays, 0 alloc!) ---
var _pair_active: PackedByteArray = PackedByteArray()
var _pair_kind: PackedInt32Array = PackedInt32Array()
var _pair_a: PackedInt32Array = PackedInt32Array()
var _pair_b: PackedInt32Array = PackedInt32Array()
var _pair_timer: PackedFloat32Array = PackedFloat32Array()
var _pair_spoken: PackedByteArray = PackedByteArray()
var _pair_pos_a: PackedVector3Array = PackedVector3Array()
var _pair_pos_b: PackedVector3Array = PackedVector3Array()
var _pair_line1: PackedStringArray = PackedStringArray()
var _pair_line2: PackedStringArray = PackedStringArray()

# --- Evening Guitar Circle Lightweight Tracker (0 alloc!) ---
var _guitar_host_idx: int = -1
var _guitar_timer: float = 0.0
var _guitar_pos: Vector3 = CULTURAL_PLAZA_POS

# --- Pre-allocated Reusable Scratch Buffers (0 runtime allocs!) ---
var _query_idx_buf: PackedInt32Array = PackedInt32Array()
var _veh_buf: Array[Dictionary] = []
var _cand_scores: PackedFloat32Array = PackedFloat32Array()
var _cand_order: PackedInt32Array = PackedInt32Array()

# --- Owned / Bound References (cleared cleanly in _exit_tree -> 0 ObjectDB leaks!) ---
var _npcs: Array[IslandNPC] = []
var _npc_count: int = 0
var _player: Node3D = null
var _jeep: Node3D = null
var _kamaz: Node3D = null
var _traffic: Node3D = null
var _hospital_ambulance: Node3D = null
var _c295_transport: Node3D = null
var _c295_aewc: Node3D = null
var _casa212: Node3D = null
var _helicopter: Node3D = null
var _dk1_heli: Node3D = null
var _su30_1: Node3D = null
var _su30_2: Node3D = null
var _ka27pl: Node3D = null
var _csb_sar: Node3D = null
var _hq179: Node3D = null
var _csb8002: Node3D = null
var _csb8005: Node3D = null
var _ssn189: Node3D = null
var _missile_sim: Node = null
var _living_ai: Node = null
var _rainbow_mesh: Node3D = null
var _surface_fleet: Node3D = null
var _sar_mgr: Node = null
var _meeting_mgr: Node = null
var _live_fire_director: Node = null
var _social_memory: _SOCIAL_MEMORY = null
var _pet_dog: IslandPetDog = null

var _game_state: Node = null
var _life_events: Node = null
var _interior_mgr: Node = null
var _cmd_mgr: Node = null
var _phys_ops: Node = null

# --- Hard-Cached Lazy Lookup Gates (at most 1 initial scan + 1 single retry after 5.0s -> 0 steady-state scans!) ---
var _su30_lookup_done: bool = false
var _su30_retry_done: bool = false
var _su30_retry_timer: float = 0.0
var _lazy_world_lookup_done: bool = false
var _lazy_world_retry_done: bool = false
var _lazy_world_retry_timer: float = 0.0

# --- Runtime Blackboard & Timers ---
var _tick_accum: float = 0.0
var _elapsed_t: float = 0.0
var _shelter_refresh_accum: float = 0.0
var _combat_alert_active: bool = false
var _garrison_order: String = ""
var _family_outing_active: bool = false
var _active_phys_op_id: String = ""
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
var _ship_poll_accum: float = 0.0
var _ship_docked_state: PackedInt32Array = PackedInt32Array()
var _utility_cursor: int = 0
var _prev_c295_phase: int = -1
var _last_c295_arrival_mem_t: float = -999.0
var _prev_vball_active: bool = false
var _last_vball_mem_t: float = -999.0
var _cluster_topic_cycle: int = 0

var _cached_dog_pos: Vector3 = Vector3.INF
var _cached_time_period: String = "morning"
var _cached_is_weekend: bool = false
var _cached_hour: float = 6.75
var _cached_sunset_f: float = 0.0
var _cached_bloom_f: float = 0.0
var _amb_prev_pos: Vector3 = Vector3.ZERO
var _amb_has_prev_pos: bool = false
var _prev_meetings_concluded_total: int = -1
var _prev_delegation_active: bool = false
var _prev_delegation_total_received: int = -1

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
	_hospital_ambulance = null
	_c295_transport = null
	_c295_aewc = null
	_casa212 = null
	_helicopter = null
	_dk1_heli = null
	_su30_1 = null
	_su30_2 = null
	_ka27pl = null
	_csb_sar = null
	_hq179 = null
	_csb8002 = null
	_csb8005 = null
	_ssn189 = null
	_missile_sim = null
	_living_ai = null
	_rainbow_mesh = null
	_surface_fleet = null
	_sar_mgr = null
	_meeting_mgr = null
	_live_fire_director = null
	_social_memory = null
	_pet_dog = null
	_game_state = null
	_life_events = null
	_interior_mgr = null
	_cmd_mgr = null
	_phys_ops = null
	_family_outing_active = false
	_active_phys_op_id = ""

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
	_npc_seat_subslot.clear()
	_npc_seat_want_pose.clear()
	_npc_cluster_id.clear()
	_npc_pair_id.clear()
	_npc_utility_cd.clear()
	_npc_last_util_t.clear()
	_npc_need_duty.clear()
	_npc_last_action_cat.clear()
	_npc_dog_cd.clear()
	_npc_fam_greet_cd.clear()
	_npc_intent_text.clear()
	_npc_trait_extro.clear()
	_npc_trait_disc.clear()
	_npc_trait_curio.clear()
	_npc_trait_warm.clear()
	_npc_trait_vital.clear()
	_npc_profile_synced.clear()
	_npc_last_synced_mood.clear()
	_npc_id_to_idx.clear()
	_query_idx_buf.clear()
	_cand_scores.clear()
	_cand_order.clear()
	_ship_docked_state.clear()

	_seat_pos.clear()
	_seat_yaw.clear()
	_seat_height.clear()
	_seat_occ_a.clear()
	_seat_occ_b.clear()
	_seat_occ_a_i.clear()
	_seat_occ_b_i.clear()
	_seat_pair_mode.clear()
	_seat_pair_chat_t.clear()
	_seat_pair_turn.clear()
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
	_cl_turn3_spoken.clear()
	_cl_line1.clear()
	_cl_line2.clear()
	_cl_line3.clear()
	_cl_rumor_tag.clear()
	_cl_members.clear()
	_cl_member_pos.clear()
	_cl_listener_buf_1.clear()
	_cl_listener_buf_2.clear()

	_pair_active.clear()
	_pair_kind.clear()
	_pair_a.clear()
	_pair_b.clear()
	_pair_timer.clear()
	_pair_spoken.clear()
	_pair_pos_a.clear()
	_pair_pos_b.clear()
	_pair_line1.clear()
	_pair_line2.clear()

	_fam_wife_idx = -1
	_fam_son_idx = -1
	_fam_daughter_idx = -1
	_vis1_idx = -1
	_guitar_host_idx = -1
	_guitar_timer = 0.0
	_slot_cap = 0


# ==============================================================================
# BUFFER ALLOCATION (ONE-TIME ONLY, ZERO ALLOCATIONS DURING GAMEPLAY)
# ==============================================================================
func _ensure_buffers_allocated(min_npcs: int) -> void:
	if _cell_heads.size() != GRID_CELLS:
		_cell_heads.resize(GRID_CELLS)
		_cell_heads.fill(-1)

	if _ship_docked_state.size() != 4:
		_ship_docked_state.resize(4)
		_ship_docked_state.fill(-1)

	if _cand_scores.size() != NUM_UTILITY_CANDS:
		_cand_scores.resize(NUM_UTILITY_CANDS)
		_cand_scores.fill(0.0)
		_cand_order.resize(NUM_UTILITY_CANDS)
		for ci in range(NUM_UTILITY_CANDS):
			_cand_order[ci] = ci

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
		_cl_turn3_spoken.resize(MAX_CLUSTERS)
		_cl_turn3_spoken.fill(0)
		_cl_line1.resize(MAX_CLUSTERS)
		_cl_line2.resize(MAX_CLUSTERS)
		_cl_line3.resize(MAX_CLUSTERS)
		_cl_rumor_tag.resize(MAX_CLUSTERS)
		_cl_members.resize(CLUSTER_FLAT_SLOTS)
		_cl_members.fill(-1)
		_cl_member_pos.resize(CLUSTER_FLAT_SLOTS)

	if _cl_listener_buf_1.size() != 1:
		_cl_listener_buf_1 = [""]
	if _cl_listener_buf_2.size() != 2:
		_cl_listener_buf_2 = ["", ""]

	if _pair_active.size() != MAX_PAIRS:
		_pair_active.resize(MAX_PAIRS)
		_pair_active.fill(0)
		_pair_kind.resize(MAX_PAIRS)
		_pair_kind.fill(0)
		_pair_a.resize(MAX_PAIRS)
		_pair_a.fill(-1)
		_pair_b.resize(MAX_PAIRS)
		_pair_b.fill(-1)
		_pair_timer.resize(MAX_PAIRS)
		_pair_timer.fill(0.0)
		_pair_spoken.resize(MAX_PAIRS)
		_pair_spoken.fill(0)
		_pair_pos_a.resize(MAX_PAIRS)
		_pair_pos_b.resize(MAX_PAIRS)
		_pair_line1.resize(MAX_PAIRS)
		_pair_line2.resize(MAX_PAIRS)

	if _veh_buf.size() < VEH_BUF_SLOTS:
		for _i in range(_veh_buf.size(), VEH_BUF_SLOTS):
			_veh_buf.append({
				"pos": Vector3.ZERO,
				"fwd": Vector3(0.0, 0.0, -1.0),
				"speed": 0.0,
				"half_len": 3.8,
				"half_width": 1.3,
				"is_jeep": false,
				"is_ambulance": false,
			})

	var want_cap: int = maxi(MAX_NPCS, min_npcs)
	if _slot_cap >= want_cap:
		return
	var prev_cap: int = _slot_cap
	_slot_cap = want_cap
	_npc_next.resize(_slot_cap)
	_npc_cell.resize(_slot_cap)
	_npc_greet_cd.resize(_slot_cap)
	_npc_spectacle_cd.resize(_slot_cap)
	_npc_evade_cd.resize(_slot_cap)
	_npc_photo_active.resize(_slot_cap)
	_npc_photo_seen.resize(_slot_cap)
	_npc_seat_idx.resize(_slot_cap)
	_npc_seat_subslot.resize(_slot_cap)
	_npc_seat_want_pose.resize(_slot_cap)
	_npc_cluster_id.resize(_slot_cap)
	_npc_pair_id.resize(_slot_cap)
	_npc_utility_cd.resize(_slot_cap)
	_npc_last_util_t.resize(_slot_cap)
	_npc_need_duty.resize(_slot_cap)
	_npc_last_action_cat.resize(_slot_cap)
	_npc_dog_cd.resize(_slot_cap)
	_npc_fam_greet_cd.resize(_slot_cap)
	_npc_intent_text.resize(_slot_cap)
	_npc_trait_extro.resize(_slot_cap)
	_npc_trait_disc.resize(_slot_cap)
	_npc_trait_curio.resize(_slot_cap)
	_npc_trait_warm.resize(_slot_cap)
	_npc_trait_vital.resize(_slot_cap)
	_npc_profile_synced.resize(_slot_cap)
	_npc_last_synced_mood.resize(_slot_cap)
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
		_npc_seat_subslot[i] = -1
		_npc_seat_want_pose[i] = ""
		_npc_cluster_id[i] = -1
		_npc_pair_id[i] = -1
		_npc_utility_cd[i] = 1.5 + float((i * 11) % 7)
		_npc_last_util_t[i] = 0.0
		_npc_need_duty[i] = 0.30 + float((i * 5) % 25) * 0.01
		_npc_last_action_cat[i] = UtilCat.NONE
		_npc_dog_cd[i] = float((i * 3) % 8)
		_npc_fam_greet_cd[i] = float((i * 5) % 10)
		_npc_intent_text[i] = ""
		_npc_trait_extro[i] = 0.55
		_npc_trait_disc[i] = 0.55
		_npc_trait_curio[i] = 0.55
		_npc_trait_warm[i] = 0.55
		_npc_trait_vital[i] = 0.55
		_npc_profile_synced[i] = 0
		_npc_last_synced_mood[i] = 0.74
		_query_idx_buf[i] = -1


# ==============================================================================
# PUBLIC LIFECYCLE, INTENT GETTERS & WORLD BINDING API
# ==============================================================================
func setup(npcs_ref: Array[IslandNPC], player_ref: Node3D) -> void:
	_npcs = npcs_ref
	if player_ref != null:
		_player = player_ref
	_npc_count = _npcs.size()
	_ensure_buffers_allocated(maxi(MAX_NPCS, _npc_count))
	for s in range(_seat_count):
		_seat_occ_a[s] = null
		_seat_occ_b[s] = null
		_seat_occ_a_i[s] = -1
		_seat_occ_b_i[s] = -1
		_seat_pair_mode[s] = 0
		_seat_pair_chat_t[s] = 0.0
		_seat_pair_turn[s] = 0
	_cl_active.fill(0)
	_cl_members.fill(-1)
	_pair_active.fill(0)
	_pair_a.fill(-1)
	_pair_b.fill(-1)
	_guitar_host_idx = -1
	_guitar_timer = 0.0

	_npc_id_to_idx.clear()
	_fam_wife_idx = -1
	_fam_son_idx = -1
	_fam_daughter_idx = -1
	_vis1_idx = -1

	for i in range(_npc_count):
		_npc_greet_cd[i] = 2.0 + float((i * 7) % 6)
		_npc_spectacle_cd[i] = 0.0
		_npc_evade_cd[i] = 0.0
		_npc_photo_active[i] = 0
		_npc_photo_seen[i] = 0
		_npc_seat_idx[i] = -1
		_npc_seat_subslot[i] = -1
		_npc_seat_want_pose[i] = ""
		_npc_cluster_id[i] = -1
		_npc_pair_id[i] = -1
		_npc_utility_cd[i] = 1.5 + float((i * 11) % 7)
		_npc_last_util_t[i] = _elapsed_t
		_npc_need_duty[i] = 0.30 + float((i * 5) % 25) * 0.01
		_npc_last_action_cat[i] = UtilCat.NONE
		_npc_dog_cd[i] = float((i * 3) % 8)
		_npc_fam_greet_cd[i] = float((i * 5) % 10)
		_npc_intent_text[i] = ""
		_npc_profile_synced[i] = 0

		var npc: IslandNPC = _npcs[i]
		if npc != null and is_instance_valid(npc):
			var nid: String = npc.npc_id
			if not nid.is_empty():
				_npc_id_to_idx[nid] = i
				if nid == "fam_wife":
					_fam_wife_idx = i
				elif nid == "fam_son":
					_fam_son_idx = i
				elif nid == "fam_daughter":
					_fam_daughter_idx = i
				elif nid == "vis_1":
					_vis1_idx = i
			_sync_npc_profile_and_traits(i, npc)

	_utility_cursor = 0
	_discover_outdoor_seats_once()
	_rebuild_spatial_grid()


func setup_world_refs(refs: Dictionary) -> void:
	bind_world_refs(refs)


func bind_world_refs(ctx: Dictionary) -> void:
	if ctx.has("player"):
		_player = ctx.get("player") as Node3D
	if ctx.has("jeep"):
		_disconnect_jeep()
		_jeep = ctx.get("jeep") as Node3D
		_connect_jeep()
	if ctx.has("kamaz") or ctx.has("kamaz_truck"):
		_disconnect_kamaz()
		var k_v: Variant = ctx.get("kamaz_truck") if ctx.has("kamaz_truck") else ctx.get("kamaz")
		_kamaz = k_v as Node3D
		_connect_kamaz()
	if ctx.has("traffic"):
		_disconnect_traffic()
		_traffic = ctx.get("traffic") as Node3D
		_connect_traffic()
	if ctx.has("ambulance") or ctx.has("hospital_ambulance"):
		_disconnect_ambulance()
		var a_v: Variant = ctx.get("ambulance") if ctx.has("ambulance") else ctx.get("hospital_ambulance")
		_hospital_ambulance = a_v as Node3D
		_amb_has_prev_pos = false
		_connect_ambulance()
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
		var sq: Node = ctx.get("su30_squadron") as Node
		if sq != null and is_instance_valid(sq) and sq.has_method("get_jet_node"):
			if _su30_1 == null:
				_su30_1 = sq.call("get_jet_node", 0) as Node3D
			if _su30_2 == null:
				_su30_2 = sq.call("get_jet_node", 1) as Node3D
	if _su30_1 != null and _su30_2 != null:
		_su30_lookup_done = true
		_su30_retry_done = true
	if ctx.has("hq179"):
		_hq179 = ctx.get("hq179") as Node3D
	if ctx.has("csb8002"):
		_csb8002 = ctx.get("csb8002") as Node3D
	if ctx.has("csb8005"):
		_csb8005 = ctx.get("csb8005") as Node3D
	if ctx.has("ssn189"):
		_ssn189 = ctx.get("ssn189") as Node3D
	if ctx.has("ka27pl"):
		_ka27pl = ctx.get("ka27pl") as Node3D
	if ctx.has("csb_sar"):
		_csb_sar = ctx.get("csb_sar") as Node3D
	if _ka27pl == null and _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_ka27_heli"):
		_ka27pl = _hq179.call("get_ka27_heli") as Node3D
	if _csb_sar == null and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("get_sar_heli"):
		_csb_sar = _csb8002.call("get_sar_heli") as Node3D
	if ctx.has("missile_sim"):
		_disconnect_missile_sim()
		_missile_sim = ctx.get("missile_sim") as Node
		_connect_missile_sim()
	if ctx.has("sar_mgr") or ctx.has("maritime_sar_mgr") or ctx.has("maritime_sar_manager"):
		_disconnect_sar_mgr()
		var s_v: Variant = ctx.get("sar_mgr") if ctx.has("sar_mgr") else (ctx.get("maritime_sar_mgr") if ctx.has("maritime_sar_mgr") else ctx.get("maritime_sar_manager"))
		_sar_mgr = s_v as Node
		_connect_sar_mgr()
	if ctx.has("meeting_mgr") or ctx.has("hq_meeting_mgr") or ctx.has("hq_meeting_manager"):
		_disconnect_meeting_mgr()
		var m_v: Variant = ctx.get("meeting_mgr") if ctx.has("meeting_mgr") else (ctx.get("hq_meeting_mgr") if ctx.has("hq_meeting_mgr") else ctx.get("hq_meeting_manager"))
		_meeting_mgr = m_v as Node
		_connect_meeting_mgr()
	if ctx.has("live_fire_director") or ctx.has("live_fire_exercise_director"):
		_disconnect_live_fire()
		var lf_v: Variant = ctx.get("live_fire_director") if ctx.has("live_fire_director") else ctx.get("live_fire_exercise_director")
		_live_fire_director = lf_v as Node
		_connect_live_fire()
	if ctx.has("social_memory") or ctx.has("npc_social_memory"):
		var sm_v: Variant = ctx.get("social_memory") if ctx.has("social_memory") else ctx.get("npc_social_memory")
		if sm_v is _SOCIAL_MEMORY:
			_social_memory = sm_v as _SOCIAL_MEMORY
			_resync_all_npc_profiles()
	if ctx.has("pet_dog") or ctx.has("outdoor_pet_dog"):
		var pd_v: Variant = ctx.get("pet_dog") if ctx.has("pet_dog") else ctx.get("outdoor_pet_dog")
		if pd_v is IslandPetDog:
			_pet_dog = pd_v as IslandPetDog
	if ctx.has("living_ai"):
		_living_ai = ctx.get("living_ai") as Node
	if ctx.has("rainbow_mesh"):
		_rainbow_mesh = ctx.get("rainbow_mesh") as Node3D
	if ctx.has("surface_fleet"):
		_surface_fleet = ctx.get("surface_fleet") as Node3D

	if is_inside_tree():
		_ensure_autoloads_connected()


func get_npc_intent_text(npc_id_or_idx: Variant) -> String:
	if npc_id_or_idx is int:
		return get_npc_intent_by_index(int(npc_id_or_idx))
	if npc_id_or_idx is String:
		return get_npc_intent_by_id(str(npc_id_or_idx))
	return ""


func get_npc_intent_by_index(idx: int) -> String:
	if idx < 0 or idx >= _npc_intent_text.size():
		return ""
	return _npc_intent_text[idx]


func get_npc_intent_by_id(npc_id: String) -> String:
	var idx: int = _find_npc_idx_by_id(npc_id)
	if idx < 0:
		return ""
	return get_npc_intent_by_index(idx)


func get_social_memory() -> _SOCIAL_MEMORY:
	return _social_memory


func _find_npc_idx_by_id(npc_id: String) -> int:
	if npc_id.is_empty():
		return -1
	if _npc_id_to_idx.has(npc_id):
		var idx: int = int(_npc_id_to_idx[npc_id])
		if idx >= 0 and idx < _npc_count and _npcs[idx] != null and is_instance_valid(_npcs[idx]) and _npcs[idx].npc_id == npc_id:
			return idx
	for i in range(_npc_count):
		var n: IslandNPC = _npcs[i]
		if n != null and is_instance_valid(n) and n.npc_id == npc_id:
			_npc_id_to_idx[npc_id] = i
			return i
	return -1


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
		_cl_turn3_spoken[cid] = 0
		_cl_line1[cid] = ""
		_cl_line2[cid] = ""
		_cl_line3[cid] = ""
		_cl_rumor_tag[cid] = ""
	_cl_members.fill(-1)

	for pid in range(MAX_PAIRS):
		if _pair_active[pid] != 0:
			_dissolve_pair(pid, false)
		_pair_active[pid] = 0
		_pair_kind[pid] = PairKind.NONE
		_pair_a[pid] = -1
		_pair_b[pid] = -1
		_pair_timer[pid] = 0.0
		_pair_spoken[pid] = 0
	_guitar_host_idx = -1
	_guitar_timer = 0.0

	for s in range(_seat_count):
		var occ_a: IslandNPC = _seat_occ_a[s]
		var occ_b: IslandNPC = _seat_occ_b[s]
		_release_seat_subslot(s, 0)
		_release_seat_subslot(s, 1)
		if occ_a != null and is_instance_valid(occ_a):
			occ_a.clear_brain_reflex("utility_seat")
		if occ_b != null and is_instance_valid(occ_b):
			occ_b.clear_brain_reflex("utility_seat")

	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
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
		_npc_seat_subslot[i] = -1
		_npc_seat_want_pose[i] = ""
		_npc_cluster_id[i] = -1
		_npc_pair_id[i] = -1
		_npc_utility_cd[i] = 1.5 + float((i * 11) % 7)
		_npc_last_util_t[i] = _elapsed_t
		_npc_need_duty[i] = 0.30 + float((i * 5) % 25) * 0.01
		_npc_last_action_cat[i] = UtilCat.NONE
		_npc_dog_cd[i] = float((i * 3) % 8)
		_npc_fam_greet_cd[i] = float((i * 5) % 10)
		_npc_intent_text[i] = ""
		_npc_profile_synced[i] = 0

	_tick_accum = 0.0
	_shelter_refresh_accum = 0.0
	_weather_shelter_accum = 0.0
	_weather_shelter_active = false
	_weather_is_gale = false
	_weather_beaufort = 2
	_global_weather_bark_cd = 0.0
	_weather_sync_accum = 0.0
	_ship_poll_accum = 0.0
	_ship_docked_state.fill(-1)
	_combat_alert_active = false
	_garrison_order = ""
	_family_outing_active = false
	_active_phys_op_id = ""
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
	_su30_lookup_done = (_su30_1 != null and _su30_2 != null)
	_su30_retry_done = _su30_lookup_done
	_su30_retry_timer = 0.0
	_lazy_world_lookup_done = false
	_lazy_world_retry_done = false
	_lazy_world_retry_timer = 0.0
	_cached_dog_pos = Vector3.INF
	_amb_has_prev_pos = false
	_prev_meetings_concluded_total = 0
	_prev_delegation_active = false
	_prev_delegation_total_received = 0
	if _meeting_mgr != null and is_instance_valid(_meeting_mgr):
		if _meeting_mgr.has_method("get_meeting_state"):
			var mst_v: Variant = _meeting_mgr.call("get_meeting_state")
			if mst_v is Dictionary:
				_prev_meetings_concluded_total = int((mst_v as Dictionary).get("meetings_concluded_total", 0))
		if _meeting_mgr.has_method("get_delegation_state"):
			var dst_v: Variant = _meeting_mgr.call("get_delegation_state")
			if dst_v is Dictionary:
				_prev_delegation_active = bool((dst_v as Dictionary).get("active", false))
				_prev_delegation_total_received = int((dst_v as Dictionary).get("total_received", 0))
	_last_rainbow_trigger_t = -10.0

	_resync_all_npc_profiles()
	_refresh_weather_wet_cache()
	_refresh_clock_period_cache()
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
			_npc_seat_subslot[i] = -1
			_npc_seat_want_pose[i] = ""
			_npc_cluster_id[i] = -1
			_npc_pair_id[i] = -1
			_npc_intent_text[i] = ""
		var npc: IslandNPC = _npcs[i]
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
	if _cmd_mgr == null:
		_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	if _phys_ops == null:
		_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")

	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_signal("photo_saved") and not _game_state.is_connected("photo_saved", _on_photo_saved):
			_game_state.connect("photo_saved", _on_photo_saved)
		if _game_state.has_signal("weather_changed") and not _game_state.is_connected("weather_changed", _on_weather_changed):
			_game_state.connect("weather_changed", _on_weather_changed)
		_refresh_weather_wet_cache()
		_refresh_clock_period_cache()
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_signal("storm_stage_changed") and not _life_events.is_connected("storm_stage_changed", on_storm_stage_changed):
			_life_events.connect("storm_stage_changed", on_storm_stage_changed)
		if _life_events.has_signal("rainbow_visibility_changed") and not _life_events.is_connected("rainbow_visibility_changed", on_rainbow_visibility_changed):
			_life_events.connect("rainbow_visibility_changed", on_rainbow_visibility_changed)
	if _cmd_mgr != null and is_instance_valid(_cmd_mgr):
		if _cmd_mgr.has_signal("soldier_promoted") and not _cmd_mgr.is_connected("soldier_promoted", _on_soldier_promoted):
			_cmd_mgr.connect("soldier_promoted", _on_soldier_promoted)
	if _phys_ops != null and is_instance_valid(_phys_ops):
		if _phys_ops.has_signal("operation_state_changed") and not _phys_ops.is_connected("operation_state_changed", _on_physical_operation_state_changed):
			_phys_ops.connect("operation_state_changed", _on_physical_operation_state_changed)
		if _phys_ops.has_signal("operation_completed") and not _phys_ops.is_connected("operation_completed", _on_physical_operation_completed):
			_phys_ops.connect("operation_completed", _on_physical_operation_completed)

	_connect_jeep()
	_connect_kamaz()
	_connect_traffic()
	_connect_ambulance()
	_connect_missile_sim()
	_connect_c295()
	_connect_sar_mgr()
	_connect_meeting_mgr()
	_connect_live_fire()

	_resolve_lazy_world_refs_once()


func _resolve_lazy_world_refs_once() -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var root_sc: Node = tree.current_scene

	if root_sc != null:
		if _surface_fleet == null:
			_surface_fleet = root_sc.get_node_or_null("SurfaceFleet") as Node3D
		if _kamaz == null:
			_kamaz = root_sc.get_node_or_null("KamAZ65224") as Node3D
			_connect_kamaz()
		if _csb8002 == null:
			_csb8002 = root_sc.get_node_or_null("CSB8002Vessel") as Node3D

	if _hospital_ambulance == null:
		var amb_n: Node = tree.get_first_node_in_group("hospital_ambulance")
		if amb_n == null and root_sc != null:
			amb_n = root_sc.get_node_or_null("HospitalAmbulance")
		if amb_n is Node3D:
			_hospital_ambulance = amb_n as Node3D
			_connect_ambulance()

	if _sar_mgr == null:
		var sar_n: Node = tree.get_first_node_in_group("maritime_sar_manager")
		if sar_n == null and root_sc != null:
			sar_n = root_sc.get_node_or_null("MaritimeSarManager")
		if sar_n != null:
			_sar_mgr = sar_n
			_connect_sar_mgr()

	if _meeting_mgr == null:
		var meet_n: Node = tree.get_first_node_in_group("hq_meeting_manager")
		if meet_n == null and root_sc != null:
			meet_n = root_sc.get_node_or_null("HQMeetingManager")
		if meet_n != null:
			_meeting_mgr = meet_n
			_connect_meeting_mgr()

	if _live_fire_director == null:
		var lf_n: Node = tree.get_first_node_in_group("live_fire_exercise_director")
		if lf_n != null:
			_live_fire_director = lf_n
			_connect_live_fire()

	if _social_memory == null:
		var sm_n: Node = tree.get_first_node_in_group("npc_social_memory")
		if sm_n is _SOCIAL_MEMORY:
			_social_memory = sm_n as _SOCIAL_MEMORY
			_resync_all_npc_profiles()

	if _pet_dog == null:
		var dogs: Array[Node] = tree.get_nodes_in_group("island_pet_dogs")
		for dn in dogs:
			if dn is IslandPetDog and is_instance_valid(dn):
				var dog: IslandPetDog = dn as IslandPetDog
				if dog.get_world_pos_if_outdoor_visible().is_finite() or str(dog.get("_mode")) == "outdoor":
					_pet_dog = dog
					break

	if _hq179 == null:
		var hq_n: Node = tree.get_first_node_in_group("hq179_vessel")
		if hq_n is Node3D:
			_hq179 = hq_n as Node3D
	if _csb8005 == null:
		var c5_n: Node = tree.get_first_node_in_group("csb8005_vessel")
		if c5_n is Node3D:
			_csb8005 = c5_n as Node3D
	if _ssn189 == null:
		var sub_n: Node = tree.get_first_node_in_group("ssn189_submarine")
		if sub_n is Node3D:
			_ssn189 = sub_n as Node3D
	if _ka27pl == null:
		var ka_n: Node = tree.get_first_node_in_group("ka27pl_ship_heli")
		if ka_n == null and _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_ka27_heli"):
			ka_n = _hq179.call("get_ka27_heli") as Node
		if ka_n is Node3D:
			_ka27pl = ka_n as Node3D
	if _csb_sar == null:
		var cs_n: Node = tree.get_first_node_in_group("csb_sar_heli")
		if cs_n == null and _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("get_sar_heli"):
			cs_n = _csb8002.call("get_sar_heli") as Node
		if cs_n is Node3D:
			_csb_sar = cs_n as Node3D


func _has_missing_lazy_world_refs() -> bool:
	return (
		_hospital_ambulance == null
		or _sar_mgr == null
		or _meeting_mgr == null
		or _live_fire_director == null
		or _social_memory == null
		or _pet_dog == null
		or _hq179 == null
		or _csb8002 == null
		or _csb8005 == null
		or _ssn189 == null
		or _ka27pl == null
		or _csb_sar == null
		or _kamaz == null
	)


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


func _connect_ambulance() -> void:
	if _hospital_ambulance != null and is_instance_valid(_hospital_ambulance):
		if _hospital_ambulance.has_signal("ambulance_status_changed") and not _hospital_ambulance.is_connected("ambulance_status_changed", _on_ambulance_status_changed):
			_hospital_ambulance.connect("ambulance_status_changed", _on_ambulance_status_changed)


func _disconnect_ambulance() -> void:
	if _hospital_ambulance != null and is_instance_valid(_hospital_ambulance):
		if _hospital_ambulance.has_signal("ambulance_status_changed") and _hospital_ambulance.is_connected("ambulance_status_changed", _on_ambulance_status_changed):
			_hospital_ambulance.disconnect("ambulance_status_changed", _on_ambulance_status_changed)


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


func _connect_sar_mgr() -> void:
	if _sar_mgr != null and is_instance_valid(_sar_mgr):
		if _sar_mgr.has_signal("sar_mission_completed") and not _sar_mgr.is_connected("sar_mission_completed", _on_sar_mission_completed):
			_sar_mgr.connect("sar_mission_completed", _on_sar_mission_completed)


func _disconnect_sar_mgr() -> void:
	if _sar_mgr != null and is_instance_valid(_sar_mgr):
		if _sar_mgr.has_signal("sar_mission_completed") and _sar_mgr.is_connected("sar_mission_completed", _on_sar_mission_completed):
			_sar_mgr.disconnect("sar_mission_completed", _on_sar_mission_completed)


func _connect_meeting_mgr() -> void:
	if _meeting_mgr != null and is_instance_valid(_meeting_mgr):
		if _meeting_mgr.has_signal("meeting_state_changed") and not _meeting_mgr.is_connected("meeting_state_changed", _on_meeting_state_changed):
			_meeting_mgr.connect("meeting_state_changed", _on_meeting_state_changed)
		if _meeting_mgr.has_signal("delegation_state_changed") and not _meeting_mgr.is_connected("delegation_state_changed", _on_delegation_state_changed):
			_meeting_mgr.connect("delegation_state_changed", _on_delegation_state_changed)
		if _meeting_mgr.has_method("get_meeting_state"):
			var st_v: Variant = _meeting_mgr.call("get_meeting_state")
			if st_v is Dictionary:
				_prev_meetings_concluded_total = int((st_v as Dictionary).get("meetings_concluded_total", 0))
		if _meeting_mgr.has_method("get_delegation_state"):
			var dg_v: Variant = _meeting_mgr.call("get_delegation_state")
			if dg_v is Dictionary:
				var dg_d: Dictionary = dg_v as Dictionary
				_prev_delegation_active = bool(dg_d.get("active", false))
				_prev_delegation_total_received = int(dg_d.get("total_received", 0))


func _disconnect_meeting_mgr() -> void:
	if _meeting_mgr != null and is_instance_valid(_meeting_mgr):
		if _meeting_mgr.has_signal("meeting_state_changed") and _meeting_mgr.is_connected("meeting_state_changed", _on_meeting_state_changed):
			_meeting_mgr.disconnect("meeting_state_changed", _on_meeting_state_changed)
		if _meeting_mgr.has_signal("delegation_state_changed") and _meeting_mgr.is_connected("delegation_state_changed", _on_delegation_state_changed):
			_meeting_mgr.disconnect("delegation_state_changed", _on_delegation_state_changed)


func _connect_live_fire() -> void:
	if _live_fire_director != null and is_instance_valid(_live_fire_director):
		if _live_fire_director.has_signal("exercise_state_changed") and not _live_fire_director.is_connected("exercise_state_changed", _on_live_fire_exercise_state_changed):
			_live_fire_director.connect("exercise_state_changed", _on_live_fire_exercise_state_changed)


func _disconnect_live_fire() -> void:
	if _live_fire_director != null and is_instance_valid(_live_fire_director):
		if _live_fire_director.has_signal("exercise_state_changed") and _live_fire_director.is_connected("exercise_state_changed", _on_live_fire_exercise_state_changed):
			_live_fire_director.disconnect("exercise_state_changed", _on_live_fire_exercise_state_changed)


func _disconnect_all_signals() -> void:
	_disconnect_jeep()
	_disconnect_kamaz()
	_disconnect_traffic()
	_disconnect_ambulance()
	_disconnect_missile_sim()
	_disconnect_c295()
	_disconnect_sar_mgr()
	_disconnect_meeting_mgr()
	_disconnect_live_fire()
	if _cmd_mgr != null and is_instance_valid(_cmd_mgr):
		if _cmd_mgr.has_signal("soldier_promoted") and _cmd_mgr.is_connected("soldier_promoted", _on_soldier_promoted):
			_cmd_mgr.disconnect("soldier_promoted", _on_soldier_promoted)
	if _phys_ops != null and is_instance_valid(_phys_ops):
		if _phys_ops.has_signal("operation_state_changed") and _phys_ops.is_connected("operation_state_changed", _on_physical_operation_state_changed):
			_phys_ops.disconnect("operation_state_changed", _on_physical_operation_state_changed)
		if _phys_ops.has_signal("operation_completed") and _phys_ops.is_connected("operation_completed", _on_physical_operation_completed):
			_phys_ops.disconnect("operation_completed", _on_physical_operation_completed)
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
# NPCSOCIALMEMORY PROFILE, TRAIT & DUAL MEMORY SYNC (ZERO-ALLOC STEADY-STATE)
# ==============================================================================
func _resync_all_npc_profiles() -> void:
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if _npc_count > _slot_cap:
		_ensure_buffers_allocated(_npc_count)
	for i in range(_npc_count):
		_npc_profile_synced[i] = 0
		var npc: IslandNPC = _npcs[i]
		if npc != null and is_instance_valid(npc):
			_sync_npc_profile_and_traits(i, npc)


func _sync_npc_profile_and_traits(idx: int, npc: IslandNPC) -> void:
	if idx < 0 or idx >= _slot_cap or npc == null or not is_instance_valid(npc):
		return
	var traits: Dictionary = {}
	if _social_memory != null and is_instance_valid(_social_memory):
		_social_memory.register_npc_profile(
			npc.npc_id,
			npc.faction_group,
			npc.home_building,
			npc.assigned_vehicle_id,
			npc.is_military,
			npc.is_child,
			npc.body_type
		)
		traits = _social_memory.get_traits(npc.npc_id)
		var mem_mood: float = _social_memory.get_mood_energy(npc.npc_id)
		npc.mood_energy = clampf(mem_mood, 0.15, 1.0)
		_npc_last_synced_mood[idx] = npc.mood_energy
		_npc_profile_synced[idx] = 1
	else:
		traits = _SOCIAL_DATA.get_traits_for_npc(
			npc.npc_id,
			npc.faction_group,
			npc.is_military,
			npc.is_child,
			npc.body_type
		)
		_npc_last_synced_mood[idx] = npc.mood_energy
	_npc_trait_extro[idx] = clampf(float(traits.get("extroversion", 0.55)), 0.10, 1.0)
	_npc_trait_disc[idx] = clampf(float(traits.get("discipline", 0.55)), 0.10, 1.0)
	_npc_trait_curio[idx] = clampf(float(traits.get("curiosity", 0.55)), 0.10, 1.0)
	_npc_trait_warm[idx] = clampf(float(traits.get("warmth", 0.55)), 0.10, 1.0)
	_npc_trait_vital[idx] = clampf(float(traits.get("vitality", 0.55)), 0.10, 1.0)


func _record_npc_memory(npc: IslandNPC, tag: String, subject: String, mood_delta: float = 0.0) -> void:
	if npc == null or not is_instance_valid(npc) or tag.is_empty():
		return
	npc.record_episodic_event(tag, mood_delta)
	if _social_memory != null and is_instance_valid(_social_memory):
		_social_memory.record_memory(npc.npc_id, tag, subject, _elapsed_t, 0, "")
		_social_memory.set_mood_energy(npc.npc_id, npc.mood_energy)


func _get_pair_affinity(id_a: String, id_b: String) -> float:
	if _social_memory != null and is_instance_valid(_social_memory):
		return _social_memory.get_pair_affinity(id_a, id_b)
	return 0.35


func _record_pair_interaction_safe(id_a: String, id_b: String, delta: float = 0.04) -> void:
	if _social_memory != null and is_instance_valid(_social_memory):
		_social_memory.record_pair_interaction(id_a, id_b, delta)


# ==============================================================================
# 16m x 16m SPATIAL HASH GRID (ZERO-ALLOC REBUILD, QUERY & 3x3 + DOG SEPARATION)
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
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.crew_duty_state == 2 or not npc.visible or not npc.is_physically_outdoors():
			continue
		var pos: Vector3 = npc.global_position
		var cx: int = clampi(int(floorf((pos.x - GRID_MIN_X) * INV_CELL_SIZE)), 0, GRID_W - 1)
		var cz: int = clampi(int(floorf((pos.z - GRID_MIN_Z) * INV_CELL_SIZE)), 0, GRID_H - 1)
		var cell_idx: int = cz * GRID_W + cx
		_npc_next[i] = _cell_heads[cell_idx]
		_cell_heads[cell_idx] = i
		_npc_cell[i] = cell_idx


func query_nearby_npcs(pos_xz: Vector2, radius: float, out_buf: Array[IslandNPC]) -> int:
	if _npc_count <= 0 or radius <= 0.0:
		return 0
	var raw_min_cx: int = int(floorf((pos_xz.x - radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_max_cx: int = int(floorf((pos_xz.x + radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_min_cz: int = int(floorf((pos_xz.y - radius - GRID_MIN_Z) * INV_CELL_SIZE))
	var raw_max_cz: int = int(floorf((pos_xz.y + radius - GRID_MIN_Z) * INV_CELL_SIZE))
	if raw_max_cx < 0 or raw_min_cx >= GRID_W or raw_max_cz < 0 or raw_min_cz >= GRID_H:
		return 0

	var min_cx: int = maxi(0, raw_min_cx)
	var max_cx: int = mini(GRID_W - 1, raw_max_cx)
	var min_cz: int = maxi(0, raw_min_cz)
	var max_cz: int = mini(GRID_H - 1, raw_max_cz)
	var r2: float = radius * radius
	var cap: int = out_buf.size()
	var found: int = 0

	for cz in range(min_cz, max_cz + 1):
		var row_base: int = cz * GRID_W
		for cx in range(min_cx, max_cx + 1):
			var idx: int = _cell_heads[row_base + cx]
			while idx != -1:
				var npc: IslandNPC = _npcs[idx]
				idx = _npc_next[idx]
				if npc == null or not is_instance_valid(npc):
					continue
				var dx: float = npc.global_position.x - pos_xz.x
				var dz: float = npc.global_position.z - pos_xz.y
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
	var raw_min_cx: int = int(floorf((pos_xz.x - radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_max_cx: int = int(floorf((pos_xz.x + radius - GRID_MIN_X) * INV_CELL_SIZE))
	var raw_min_cz: int = int(floorf((pos_xz.y - radius - GRID_MIN_Z) * INV_CELL_SIZE))
	var raw_max_cz: int = int(floorf((pos_xz.y + radius - GRID_MIN_Z) * INV_CELL_SIZE))
	if raw_max_cx < 0 or raw_min_cx >= GRID_W or raw_max_cz < 0 or raw_min_cz >= GRID_H:
		return 0

	var min_cx: int = maxi(0, raw_min_cx)
	var max_cx: int = mini(GRID_W - 1, raw_max_cx)
	var min_cz: int = maxi(0, raw_min_cz)
	var max_cz: int = mini(GRID_H - 1, raw_max_cz)
	var r2: float = radius * radius
	var cap: int = out_indices.size()
	var found: int = 0

	for cz in range(min_cz, max_cz + 1):
		var row_base: int = cz * GRID_W
		for cx in range(min_cx, max_cx + 1):
			var idx: int = _cell_heads[row_base + cx]
			while idx != -1:
				var cur_i: int = idx
				idx = _npc_next[idx]
				var npc: IslandNPC = _npcs[cur_i]
				if npc == null or not is_instance_valid(npc):
					continue
				var dx: float = npc.global_position.x - pos_xz.x
				var dz: float = npc.global_position.z - pos_xz.y
				if dx * dx + dz * dz <= r2:
					if found < cap:
						out_indices[found] = cur_i
						found += 1
	return found


func compute_grid_separation(npc: IslandNPC) -> Vector2:
	# Drop-in replacement for IslandNPC._compute_soft_npc_separation() using 3x3 grid cells + Vang soft evade!
	var sep: Vector2 = Vector2.ZERO
	if npc == null or _npc_count <= 0:
		return sep
	var my_x: float = npc.global_position.x
	var my_z: float = npc.global_position.z
	var cx: int = int(floorf((my_x - GRID_MIN_X) * INV_CELL_SIZE))
	var cz: int = int(floorf((my_z - GRID_MIN_Z) * INV_CELL_SIZE))
	var min_cx: int = maxi(0, cx - 1)
	var max_cx: int = mini(GRID_W - 1, cx + 1)
	var min_cz: int = maxi(0, cz - 1)
	var max_cz: int = mini(GRID_H - 1, cz + 1)
	if min_cx <= max_cx and min_cz <= max_cz:
		var soft_r2: float = NPC_SOFT_SEP_DIST * NPC_SOFT_SEP_DIST
		var npc_seed: int = npc._rng_seed
		for gz in range(min_cz, max_cz + 1):
			var row_base: int = gz * GRID_W
			for gx in range(min_cx, max_cx + 1):
				var idx: int = _cell_heads[row_base + gx]
				while idx != -1:
					var cur_i: int = idx
					idx = _npc_next[idx]
					var other: IslandNPC = _npcs[cur_i]
					if other == npc or other == null or not is_instance_valid(other):
						continue
					if not other._is_visible_context or other._staged_indoors or other._lod_tier >= 2:
						continue
					var dx: float = my_x - other.global_position.x
					var dz: float = my_z - other.global_position.z
					var d2: float = dx * dx + dz * dz
					if d2 >= soft_r2:
						continue
					if d2 < 0.0004:
						var ang: float = float((npc_seed * 47 + cur_i * 29) % 360) * (PI / 180.0)
						sep.x += cos(ang) * 2.2
						sep.y += sin(ang) * 2.2
						continue
					var d: float = sqrt(d2)
					var inv_d: float = 1.0 / d
					var nx: float = dx * inv_d
					var nz: float = dz * inv_d
					var push: float = 0.0
					if d < NPC_MIN_SEP_DIST:
						push = ((NPC_MIN_SEP_DIST - d) / NPC_MIN_SEP_DIST) * 2.6 + 0.55
					else:
						push = ((NPC_SOFT_SEP_DIST - d) / (NPC_SOFT_SEP_DIST - NPC_MIN_SEP_DIST)) * 0.45
					sep.x += nx * push + nz * (push * 0.28)
					sep.y += nz * push - nx * (push * 0.28)

	# Soft 0.65m separation around Phu Quoc dog Vang when outdoors & visible (0 heap alloc!)
	if _cached_dog_pos.is_finite() and absf(npc.global_position.y - _cached_dog_pos.y) < 1.8:
		var ddx: float = my_x - _cached_dog_pos.x
		var ddz: float = my_z - _cached_dog_pos.z
		var dd2: float = ddx * ddx + ddz * ddz
		if dd2 < DOG_SEP_DIST * DOG_SEP_DIST and dd2 > 0.0004:
			var dd: float = sqrt(dd2)
			var dog_push: float = ((DOG_SEP_DIST - dd) / DOG_SEP_DIST) * 1.45 + 0.25
			sep.x += (ddx / dd) * dog_push
			sep.y += (ddz / dd) * dog_push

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
	var prev_adverse: bool = _weather_is_wet or _weather_is_gale
	_refresh_weather_wet_cache()
	if weather_name == "rain" or weather_name == "storm":
		_weather_is_wet = true
	if (_weather_is_wet or _weather_is_gale) and not prev_adverse:
		clear_all_utility_behaviors()
		_weather_shelter_accum = WEATHER_SHELTER_REFRESH_SEC


func _refresh_weather_wet_cache() -> void:
	if _game_state != null and is_instance_valid(_game_state):
		var w_v: Variant = _game_state.get("weather")
		var r_v: Variant = _game_state.get("rain_factor")
		var rain_f: float = float(r_v) if r_v != null else 0.0
		var bf_v: Variant = _game_state.get("wind_beaufort_level")
		_weather_beaufort = int(bf_v) if bf_v != null else 2
		_weather_is_wet = (str(w_v) == "rain" or str(w_v) == "storm" or rain_f > 0.35)
		_weather_is_gale = (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN)
	else:
		_weather_is_wet = false
		_weather_is_gale = false
		_weather_beaufort = 2


func _refresh_clock_period_cache() -> void:
	if GameState != null and is_instance_valid(GameState):
		_cached_hour = GameState.time_of_day
		_cached_time_period = GameState.get_time_period_id(_cached_hour)
		_cached_is_weekend = GameState.is_weekend()
		_cached_sunset_f = GameState.sunset_factor
		_cached_bloom_f = GameState.bang_vuong_bloom
	else:
		_cached_hour = 8.0
		_cached_time_period = "morning"
		_cached_is_weekend = false
		_cached_sunset_f = 0.0
		_cached_bloom_f = 0.0


func _is_cinematic_playing() -> bool:
	return _game_state != null and bool(_game_state.get("cinematic_playing"))


func _is_title_screen_open() -> bool:
	return _game_state != null and bool(_game_state.get("title_screen_open"))


func _is_cctv_outdoor_active() -> bool:
	return (
		_interior_mgr != null
		and is_instance_valid(_interior_mgr)
		and _interior_mgr.has_method("is_cctv_outdoor_view_active")
		and bool(_interior_mgr.call("is_cctv_outdoor_view_active"))
	)


# ==============================================================================
# MAIN TICK: TIME-SLICED UTILITY AI 2.0 (12 NPCS/SLICE) + 10 Hz BRAIN
# ==============================================================================
func _process(delta: float) -> void:
	if delta <= 0.00001:
		return
	var dt: float = minf(delta, 0.10)
	_elapsed_t += dt

	var is_cin: bool = _is_cinematic_playing()
	if is_cin:
		if not _was_cinematic_playing:
			on_cinematic_started()
	else:
		_was_cinematic_playing = false
		# Time-sliced Utility AI 2.0 runs 12 NPCs per frame (0 heap allocs, CCTV-outdoor safe!)
		_tick_utility_slice()

	_tick_accum += dt
	if _tick_accum < BRAIN_TICK_INTERVAL:
		return
	var step_dt: float = _tick_accum
	_tick_accum = 0.0
	_tick_brain(step_dt)


func _tick_brain(step_dt: float) -> void:
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if _npc_count > _slot_cap:
		_ensure_buffers_allocated(_npc_count)
	var cctv_out: bool = _is_cctv_outdoor_active()
	if _is_player_strictly_indoors() and not cctv_out:
		var photo_open_in: bool = _game_state != null and bool(_game_state.get("photo_mode_open"))
		if photo_open_in or _was_photo_mode_open:
			_tick_photo_mode()
		return
	if not _seats_discovered:
		_discover_outdoor_seats_once()

	# Single delayed 5.0s retry for dynamically spawned MainWorld refs (stops permanently after 1 retry!)
	if not _lazy_world_lookup_done:
		_lazy_world_lookup_done = true
		_resolve_lazy_world_refs_once()
		if not _has_missing_lazy_world_refs():
			_lazy_world_retry_done = true
	elif not _lazy_world_retry_done:
		_lazy_world_retry_timer += step_dt
		if _lazy_world_retry_timer >= LAZY_RETRY_DELAY_SEC:
			_lazy_world_retry_done = true
			_resolve_lazy_world_refs_once()

	# Refresh cached period / weekend / sunset / bloom & Vang outdoor pos (0 alloc)
	_refresh_clock_period_cache()
	_refresh_pet_dog_cache()
	if _living_ai != null and is_instance_valid(_living_ai) and _living_ai.has_method("is_family_outing_mode"):
		_family_outing_active = bool(_living_ai.call("is_family_outing_mode"))

	# Decay global & per-NPC cooldowns (flat arrays, zero allocations)
	if _global_greet_cd > 0.0:
		_global_greet_cd = maxf(0.0, _global_greet_cd - step_dt)
	if _global_evade_bark_cd > 0.0:
		_global_evade_bark_cd = maxf(0.0, _global_evade_bark_cd - step_dt)
	if _global_aircraft_bark_cd > 0.0:
		_global_aircraft_bark_cd = maxf(0.0, _global_aircraft_bark_cd - step_dt)
	if _global_weather_bark_cd > 0.0:
		_global_weather_bark_cd = maxf(0.0, _global_weather_bark_cd - step_dt)
	if _guitar_timer > 0.0:
		_guitar_timer = maxf(0.0, _guitar_timer - step_dt)
		if _guitar_timer <= 0.0:
			_guitar_host_idx = -1
	if not _su30_retry_done and _su30_lookup_done:
		_su30_retry_timer += step_dt

	for i in range(_npc_count):
		if _npc_greet_cd[i] > 0.0:
			_npc_greet_cd[i] = maxf(0.0, _npc_greet_cd[i] - step_dt)
		if _npc_spectacle_cd[i] > 0.0:
			_npc_spectacle_cd[i] = maxf(0.0, _npc_spectacle_cd[i] - step_dt)
		if _npc_evade_cd[i] > 0.0:
			_npc_evade_cd[i] = maxf(0.0, _npc_evade_cd[i] - step_dt)
		if _npc_dog_cd[i] > 0.0:
			_npc_dog_cd[i] = maxf(0.0, _npc_dog_cd[i] - step_dt)
		if _npc_fam_greet_cd[i] > 0.0:
			_npc_fam_greet_cd[i] = maxf(0.0, _npc_fam_greet_cd[i] - step_dt)

	# Low-rate weather wet/gale sync (1.0 Hz, 0 allocations)
	_weather_sync_accum += step_dt
	if _weather_sync_accum >= 1.0:
		_weather_sync_accum = 0.0
		var prev_adverse: bool = _weather_is_wet or _weather_is_gale
		_refresh_weather_wet_cache()
		if (_weather_is_wet or _weather_is_gale) and not prev_adverse:
			clear_all_utility_behaviors()
			_weather_shelter_accum = WEATHER_SHELTER_REFRESH_SEC

	# 1. Rebuild 16m x 16m spatial grid for all physically outdoor NPCs
	_rebuild_spatial_grid()

	# 2. P100: Moving vehicles corridor evasion (IslandTraffic, Jeep, KamAZ-65224, Ambulance 115)
	_tick_vehicle_evasion(step_dt)

	var is_cinematic: bool = _is_cinematic_playing()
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

	# 3b. P62: Rain & Strong Wind (>= Beaufort 7) civilian porch/shelter coordination
	_tick_weather_shelter(step_dt)

	# 4. P80: Live missile sky tracking + low-flying aircraft spectacle + episodic & ship berth detectors
	if _active_missile_watch_timer > 0.0:
		_active_missile_watch_timer = maxf(0.0, _active_missile_watch_timer - step_dt)
		_tick_active_missile_gaze()
	_tick_low_flying_aircraft()
	_tick_world_episodic_detectors()
	_tick_ship_berth_events(step_dt)

	# 5. P70: Photo Mode posing & Natural Commander Greeting (disabled while Main Menu is open)
	_tick_photo_mode()
	if not _is_title_screen_open():
		_tick_commander_greeting()

	# 6. P36-P45 Maintenance: 2-Slot Shared Benches, 3-Voice Social Clusters & Bilateral Pairs
	_tick_seat_reservations(step_dt)
	_tick_social_clusters(step_dt)
	_tick_paired_actions(step_dt)


func _refresh_pet_dog_cache() -> void:
	_cached_dog_pos = Vector3.INF
	if _pet_dog != null and is_instance_valid(_pet_dog):
		_cached_dog_pos = _pet_dog.get_world_pos_if_outdoor_visible()


# ==============================================================================
# P100: VEHICLE EVASION & HORN REACTIONS (JEEP/KAMAZ +Z, TRAFFIC/AMBULANCE -Z)
# ==============================================================================
func _tick_vehicle_evasion(step_dt: float) -> void:
	var veh_count: int = 0

	# Collect active IslandTraffic vehicles (local -Z forward, written into pre-allocated _veh_buf!)
	if _traffic != null and is_instance_valid(_traffic) and _traffic.has_method("get_active_vehicles_kinematics"):
		veh_count = int(_traffic.call("get_active_vehicles_kinematics", _veh_buf))
		if veh_count > 3:
			veh_count = 3
		for ti in range(veh_count):
			_veh_buf[ti]["is_jeep"] = false
			_veh_buf[ti]["is_ambulance"] = false

	# Append CommanderJeep into remaining pre-allocated slot (LOCAL +Z IS FORWARD!)
	if veh_count < _veh_buf.size() and _jeep != null and is_instance_valid(_jeep) and _jeep.visible and _jeep.is_inside_tree():
		var j_fwd: Vector3 = _jeep.global_transform.basis.z
		j_fwd.y = 0.0
		var jf_sq: float = j_fwd.length_squared()
		if jf_sq > 0.0001:
			j_fwd /= sqrt(jf_sq)
		else:
			j_fwd = Vector3(0.0, 0.0, 1.0)
		var j_vel: Vector3 = Vector3.ZERO
		if _jeep is RigidBody3D:
			j_vel = (_jeep as RigidBody3D).linear_velocity
		var j_spd: float = sqrt(j_vel.x * j_vel.x + j_vel.z * j_vel.z)
		var travel_fwd: Vector3 = j_fwd
		if j_spd > 0.6 and (j_vel.x * j_fwd.x + j_vel.z * j_fwd.z) < -0.5:
			travel_fwd = -j_fwd
		var j_slot: Dictionary = _veh_buf[veh_count]
		j_slot["pos"] = _jeep.global_position
		j_slot["fwd"] = travel_fwd
		j_slot["speed"] = j_spd
		j_slot["half_len"] = JEEP_HALF_LEN
		j_slot["half_width"] = JEEP_HALF_WIDTH
		j_slot["is_jeep"] = true
		j_slot["is_ambulance"] = false
		veh_count += 1

	# Append KamAZ-65224 (LOCAL +Z FORWARD!)
	if veh_count < _veh_buf.size() and _kamaz != null and is_instance_valid(_kamaz) and _kamaz.visible and _kamaz.is_inside_tree():
		var k_fwd: Vector3 = _kamaz.global_transform.basis.z
		k_fwd.y = 0.0
		var kf_sq: float = k_fwd.length_squared()
		if kf_sq > 0.0001:
			k_fwd /= sqrt(kf_sq)
		else:
			k_fwd = Vector3(0.0, 0.0, 1.0)
		var k_vel: Vector3 = Vector3.ZERO
		if _kamaz is RigidBody3D:
			k_vel = (_kamaz as RigidBody3D).linear_velocity
		var k_spd: float = sqrt(k_vel.x * k_vel.x + k_vel.z * k_vel.z)
		var k_travel_fwd: Vector3 = k_fwd
		if k_spd > 0.6 and (k_vel.x * k_fwd.x + k_vel.z * k_fwd.z) < -0.5:
			k_travel_fwd = -k_fwd
		var k_slot: Dictionary = _veh_buf[veh_count]
		k_slot["pos"] = _kamaz.global_position
		k_slot["fwd"] = k_travel_fwd
		k_slot["speed"] = k_spd
		k_slot["half_len"] = KAMAZ_HALF_LEN
		k_slot["half_width"] = KAMAZ_HALF_WIDTH
		k_slot["is_jeep"] = false
		k_slot["is_ambulance"] = false
		veh_count += 1

	# Append HospitalAmbulance 115 (LOCAL -Z FORWARD! Computes real speed & travel direction)
	if veh_count < _veh_buf.size() and _hospital_ambulance != null and is_instance_valid(_hospital_ambulance) and _hospital_ambulance.visible and _hospital_ambulance.is_inside_tree():
		var amb_pos: Vector3 = _hospital_ambulance.global_position
		var amb_fwd: Vector3 = -_hospital_ambulance.global_transform.basis.z
		amb_fwd.y = 0.0
		var af_sq: float = amb_fwd.length_squared()
		if af_sq > 0.0001:
			amb_fwd /= sqrt(af_sq)
		else:
			amb_fwd = Vector3(-1.0, 0.0, 0.0)
		var amb_spd: float = 0.0
		if _hospital_ambulance is HospitalAmbulance:
			var amb_typed: HospitalAmbulance = _hospital_ambulance as HospitalAmbulance
			amb_spd = absf(amb_typed._cur_speed_mps)
			if amb_typed._is_reversing:
				amb_fwd = -amb_fwd
		elif _amb_has_prev_pos and step_dt > 0.001:
			var d_amb: Vector3 = amb_pos - _amb_prev_pos
			d_amb.y = 0.0
			amb_spd = d_amb.length() / step_dt
			if amb_spd > 0.5:
				amb_fwd = d_amb.normalized()
		_amb_prev_pos = amb_pos
		_amb_has_prev_pos = true

		var a_slot: Dictionary = _veh_buf[veh_count]
		a_slot["pos"] = amb_pos
		a_slot["fwd"] = amb_fwd
		a_slot["speed"] = amb_spd
		a_slot["half_len"] = AMBULANCE_HALF_LEN
		a_slot["half_width"] = AMBULANCE_HALF_WIDTH
		a_slot["is_jeep"] = false
		a_slot["is_ambulance"] = true
		veh_count += 1

	var ref_pos: Vector3 = _get_observer_pos()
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
		var is_amb: bool = bool(v["is_ambulance"])
		_trigger_corridor_evade(v_pos, v_fwd, half_len, half_w, is_jeep, is_amb, false, ref_pos)


func _trigger_corridor_evade(
	v_pos: Vector3,
	v_fwd: Vector3,
	half_len: float,
	half_w: float,
	is_jeep: bool,
	is_ambulance: bool,
	is_horn: bool,
	ref_pos: Vector3
) -> void:
	var ahead_reach: float = VEHICLE_CORRIDOR_AHEAD_M + (3.0 if is_ambulance else (2.0 if is_horn else 0.0))
	var lat_limit: float = half_w + (2.4 if (is_horn or is_ambulance) else VEHICLE_CORRIDOR_LAT_MARGIN)
	var query_cx: float = v_pos.x + v_fwd.x * (half_len + ahead_reach * 0.45)
	var query_cz: float = v_pos.z + v_fwd.z * (half_len + ahead_reach * 0.45)
	var query_r: float = ahead_reach * 0.60 + half_len + lat_limit
	var found: int = _query_nearby_indices(Vector2(query_cx, query_cz), query_r, _query_idx_buf)
	if found <= 0:
		return

	var right_x: float = -v_fwd.z
	var right_z: float = v_fwd.x
	var barks_used: int = 0
	var allow_barks: bool = not _is_cinematic_playing() and not _is_title_screen_open()

	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		if not is_horn and _npc_evade_cd[idx] > 0.0:
			continue
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked():
			continue
		var npos: Vector3 = npc.global_position
		if absf(npos.y - v_pos.y) > 3.5:
			continue
		var dx: float = npos.x - v_pos.x
		var dz: float = npos.z - v_pos.z
		var ahead_dist: float = dx * v_fwd.x + dz * v_fwd.z
		var bumper_dist: float = ahead_dist - half_len
		if bumper_dist < -1.2 or bumper_dist > ahead_reach:
			continue
		var lat: float = dx * right_x + dz * right_z
		if absf(lat) >= lat_limit:
			continue

		var curb_pos: Vector3 = _compute_curb_sidestep_pos(npc, v_pos, v_fwd, right_x, right_z, ahead_dist, half_len, half_w, lat)
		var bark: String = ""
		if allow_barks and barks_used < 2 and (_global_evade_bark_cd <= 0.0 or is_horn or is_ambulance):
			if npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
				bark = _pick_evade_bark(npc, is_jeep, is_ambulance)
				barks_used += 1
				_global_evade_bark_cd = 3.2

		var delay: float = _human_delay(npc._rng_seed, 1) * (0.40 if is_ambulance else (0.45 if is_horn else 0.55))
		var applied: bool = npc.apply_brain_reflex("vehicle_evade", 100, 3.6, curb_pos, v_pos, "dodge_sidestep", bark, delay)
		if applied:
			_npc_evade_cd[idx] = 2.6
			if is_ambulance:
				_npc_intent_text[idx] = "Đang nhường đường Xe Cấp Cứu 115"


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
	var side: float = 1.0 if lat >= 0.0 else -1.0
	if absf(lat) < 0.25:
		side = 1.0 if (npc._rng_seed % 2 == 0) else -1.0
	var curb_lat: float = half_w + VEHICLE_CURB_OFFSET_EXTRA
	var along: float = clampf(ahead_dist + 0.5, -half_len, half_len + VEHICLE_CORRIDOR_AHEAD_M)
	var base_x: float = v_pos.x + v_fwd.x * along
	var base_z: float = v_pos.z + v_fwd.z * along
	var ny: float = npc.global_position.y

	var raw_a := Vector3(base_x + right_x * (side * curb_lat), ny, base_z + right_z * (side * curb_lat))
	var snapped_a: Vector3 = npc.snap_point_to_navmesh(raw_a)
	var lat_a: float = absf((snapped_a.x - v_pos.x) * right_x + (snapped_a.z - v_pos.z) * right_z)
	if lat_a >= half_w + 1.15:
		return snapped_a

	# Primary side blocked by wall/curb/seawall -> check opposite sidewalk cleanly
	var raw_b := Vector3(base_x - right_x * (side * curb_lat), ny, base_z - right_z * (side * curb_lat))
	var snapped_b: Vector3 = npc.snap_point_to_navmesh(raw_b)
	var lat_b: float = absf((snapped_b.x - v_pos.x) * right_x + (snapped_b.z - v_pos.z) * right_z)
	return snapped_b if lat_b > lat_a else snapped_a


func _on_jeep_horn_honked(world_pos: Vector3, radius: float) -> void:
	if _npc_count <= 0 or _is_cinematic_playing() or _is_title_screen_open():
		return
	var j_fwd: Vector3 = Vector3(0.0, 0.0, 1.0)
	if _jeep != null and is_instance_valid(_jeep):
		j_fwd = _jeep.global_transform.basis.z
		j_fwd.y = 0.0
		var jf_sq: float = j_fwd.length_squared()
		if jf_sq > 0.0001:
			j_fwd /= sqrt(jf_sq)
		else:
			j_fwd = Vector3(0.0, 0.0, 1.0)
		if _jeep is RigidBody3D:
			var j_vel: Vector3 = (_jeep as RigidBody3D).linear_velocity
			var j_spd: float = sqrt(j_vel.x * j_vel.x + j_vel.z * j_vel.z)
			if j_spd > 0.6 and (j_vel.x * j_fwd.x + j_vel.z * j_fwd.z) < -0.5:
				j_fwd = -j_fwd

	var ref_pos: Vector3 = _get_observer_pos()
	_trigger_corridor_evade(world_pos, j_fwd, JEEP_HALF_LEN, JEEP_HALF_WIDTH, true, false, true, ref_pos)

	var eff_r: float = maxf(radius, 15.0)
	var found: int = _query_nearby_indices(Vector2(world_pos.x, world_pos.z), eff_r, _query_idx_buf)
	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked():
			continue
		if npc.get_reflex_mode() == "vehicle_evade" and npc.get_reflex_priority() >= 100:
			continue
		var pose: String = "salute_relax" if npc.is_military else ("wife_greet_warm" if npc.npc_id == "fam_wife" else "wave")
		var delay: float = _human_delay(npc._rng_seed, 11) * 0.65
		npc.apply_brain_reflex("vehicle_evade", 85, 3.0, Vector3.INF, world_pos, pose, "", delay, "none" if not npc.is_military else "")


func _on_kamaz_horn_honked(world_pos: Vector3, _radius: float) -> void:
	if _npc_count <= 0 or _is_cinematic_playing() or _is_title_screen_open():
		return
	var k_fwd: Vector3 = Vector3(0.0, 0.0, 1.0)
	if _kamaz != null and is_instance_valid(_kamaz):
		k_fwd = _kamaz.global_transform.basis.z
		k_fwd.y = 0.0
		var kf_sq: float = k_fwd.length_squared()
		if kf_sq > 0.0001:
			k_fwd /= sqrt(kf_sq)
		else:
			k_fwd = Vector3(0.0, 0.0, 1.0)
		if _kamaz is RigidBody3D:
			var k_vel: Vector3 = (_kamaz as RigidBody3D).linear_velocity
			var k_spd: float = sqrt(k_vel.x * k_vel.x + k_vel.z * k_vel.z)
			if k_spd > 0.6 and (k_vel.x * k_fwd.x + k_vel.z * k_fwd.z) < -0.5:
				k_fwd = -k_fwd
	var ref_pos: Vector3 = _get_observer_pos()
	_trigger_corridor_evade(world_pos, k_fwd, KAMAZ_HALF_LEN, KAMAZ_HALF_WIDTH, false, false, true, ref_pos)


func _on_traffic_horn_honked(world_pos: Vector3, fwd_dir: Vector3, half_width: float, _speed_mps: float) -> void:
	if _npc_count <= 0 or _is_cinematic_playing():
		return
	var f: Vector3 = Vector3(fwd_dir.x, 0.0, fwd_dir.z)
	var fsq: float = f.length_squared()
	if fsq > 0.0001:
		f /= sqrt(fsq)
	else:
		f = Vector3(0.0, 0.0, -1.0)
	var ref_pos: Vector3 = _get_observer_pos()
	_trigger_corridor_evade(world_pos, f, 3.85, maxf(half_width, 1.2), false, false, true, ref_pos)


# ==============================================================================
# V13.0.0 SIX WORLD AWARENESS & REFLEX GROUPS (AMBULANCE, SAR, HQ, PROMO, SHIPS, EXERCISE)
# ==============================================================================
func _on_ambulance_status_changed(state_name: String, _message: String) -> void:
	if _is_cinematic_playing() or _npc_count <= 0:
		return
	if state_name != "en_route_pickup" and state_name != "returning_to_hospital":
		return
	var amb_pos: Vector3 = _hospital_ambulance.global_position if (_hospital_ambulance != null and is_instance_valid(_hospital_ambulance)) else HOSPITAL_CENTER_POS
	var found: int = _query_nearby_indices(Vector2(amb_pos.x, amb_pos.z), 30.0, _query_idx_buf)
	if found <= 0:
		return
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open()
	var barks_used: int = 0
	var subj: String = "Xe Cấp Cứu 115 xuất kích" if state_name == "en_route_pickup" else "Xe Cấp Cứu 115 đưa ngư dân về Bệnh viện"
	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc):
			continue
		_record_npc_memory(npc, "ambulance_emergency", subj, -0.02)
		if npc.is_busy_locked() or npc.get_reflex_priority() >= 76:
			continue
		var bark: String = ""
		if allow_barks and barks_used < 2 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			bark = _pick_from_pool(BARK_AMBULANCE_ALERT, npc._rng_seed)
			barks_used += 1
		var pose: String = "arms_crossed_brief" if npc.is_military else "stand"
		var delay: float = _human_delay(npc._rng_seed, 31) * 0.5
		if npc.apply_brain_reflex("ambulance_alert", 76, 4.2, Vector3.INF, amb_pos + Vector3(0.0, 1.4, 0.0), pose, bark, delay):
			npc.set_gaze_override(amb_pos + Vector3(0.0, 1.4, 0.0), 4.2, 76)
			_npc_intent_text[idx] = "Đang dõi theo Xe Cấp Cứu 115"


func _on_sar_mission_completed(result: Dictionary) -> void:
	if _is_cinematic_playing() or _npc_count <= 0:
		return
	if not bool(result.get("ok", false)):
		return
	var unit_id: String = str(result.get("rescue_unit_id", result.get("rescue_unit", ""))).strip_edges().to_lower()
	var unit_lbl: String = str(result.get("rescue_unit_label", "Lực lượng SAR Trường Sa"))
	var unit_lbl_lo: String = unit_lbl.to_lower()
	var reward_cg: bool = (unit_id.contains("csb") or unit_id.contains("coast") or unit_lbl_lo.contains("csb") or unit_lbl_lo.contains("cảnh sát biển"))
	var reward_av: bool = (unit_id.contains("ec225") or unit_id.contains("vn8618") or unit_id.contains("heli") or unit_id.contains("air") or unit_lbl_lo.contains("ec-225") or unit_lbl_lo.contains("vn-8618") or unit_lbl_lo.contains("trực thăng"))
	if not reward_cg and not reward_av:
		reward_cg = true
		reward_av = true
	var sm_ok: bool = (_social_memory != null and is_instance_valid(_social_memory))
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open()
	var barks_used: int = 0
	var hosp_r2: float = 65.0 * 65.0

	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if sm_ok:
			var fg: String = npc.faction_group
			if fg == "medical" or (reward_cg and fg == "coast_guard") or (reward_av and fg == "aviation"):
				_social_memory.add_commander_rapport(npc.npc_id, 6.0)
		if _is_crew_deployed_or_scrambling(npc):
			continue
		var npos: Vector3 = npc.global_position
		var near_port: bool = (npos.z > -115.0)
		var near_air: bool = (npos.z < -225.0)
		var dx_h: float = npos.x - HOSPITAL_CENTER_POS.x
		var dz_h: float = npos.z - HOSPITAL_CENTER_POS.z
		var near_hosp: bool = (dx_h * dx_h + dz_h * dz_h <= hosp_r2) or (npc.goal_building_id == "medical_clinic")
		if not (near_port or near_air or near_hosp):
			continue

		_record_npc_memory(npc, "sar_rescue_success", unit_lbl, 0.14)
		if not npc.is_physically_outdoors() or npc.is_busy_locked() or _is_fixed_post_npc(npc):
			continue
		if npc.get_reflex_priority() >= 78:
			continue
		var bark: String = ""
		if allow_barks and barks_used < 3 and npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			bark = "Hoan hô %s đã cứu ngư dân an toàn về Bệnh viện đảo!" % unit_lbl
			barks_used += 1
		var delay: float = _human_delay(npc._rng_seed, 32)
		if npc.apply_brain_reflex("sar_celebrate", 78, 5.2, Vector3.INF, Vector3.INF, "cheer_clap", bark, delay, "none"):
			_npc_intent_text[i] = "Đang hoan hô lực lượng cứu hộ SAR"


func _on_meeting_state_changed(state: Dictionary) -> void:
	var cur_total: int = int(state.get("meetings_concluded_total", _prev_meetings_concluded_total))
	if bool(state.get("from_save_load", false)):
		_prev_meetings_concluded_total = cur_total
		return
	var was_prev: int = _prev_meetings_concluded_total
	_prev_meetings_concluded_total = cur_total
	if was_prev < 0 or cur_total <= was_prev:
		return
	if _is_cinematic_playing() or _npc_count <= 0:
		return
	var title_s: String = str(state.get("last_concluded_short_title", "")).strip_edges()
	if title_s.is_empty():
		title_s = str(state.get("short_title", "")).strip_edges()
	if title_s.is_empty():
		title_s = "Họp Giao Ban Sở Chỉ Huy"
	var sm_ok: bool = (_social_memory != null and is_instance_valid(_social_memory))
	var hq_r2: float = 70.0 * 70.0
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		var is_hq_staff: bool = (npc.faction_group == "hq" or npc.work_building == "hq_command" or npc.goal_building_id == "hq_command")
		if not is_hq_staff and npc.is_military:
			var dx: float = npc.global_position.x - HQ_PLAZA_CENTER_POS.x
			var dz: float = npc.global_position.z - HQ_PLAZA_CENTER_POS.z
			is_hq_staff = (dx * dx + dz * dz <= hq_r2)
		if is_hq_staff:
			_record_npc_memory(npc, "hq_meeting_concluded", title_s, 0.08)
			if sm_ok:
				_social_memory.add_commander_rapport(npc.npc_id, 5.0)


func _on_delegation_state_changed(state: Dictionary) -> void:
	var cur_act: bool = bool(state.get("active", false))
	var cur_received_total: int = int(state.get("total_received", _prev_delegation_total_received))
	if bool(state.get("from_save_load", false)):
		_prev_delegation_active = cur_act
		_prev_delegation_total_received = cur_received_total
		return
	var was_act: bool = _prev_delegation_active
	var was_received_total: int = _prev_delegation_total_received
	_prev_delegation_active = cur_act
	_prev_delegation_total_received = cur_received_total
	if _is_cinematic_playing() or _npc_count <= 0:
		return
	var title_s: String = str(state.get("title", "Đoàn Công Tác Đất Liền"))
	if was_received_total >= 0 and cur_received_total > was_received_total:
		var sm_ok: bool = (_social_memory != null and is_instance_valid(_social_memory))
		for i in range(_npc_count):
			var npc: IslandNPC = _npcs[i]
			if npc == null or not is_instance_valid(npc):
				continue
			if npc.faction_group == "hq" or npc.npc_id.begins_with("vis_"):
				_record_npc_memory(npc, "delegation_arrived", title_s, 0.10)
				if sm_ok:
					_social_memory.add_commander_rapport(npc.npc_id, 5.0)
		return
	if not cur_act or was_act:
		return
	var gh_r2: float = 95.0 * 95.0
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		var dx: float = npc.global_position.x - GUEST_HOUSE_CENTER_POS.x
		var dz: float = npc.global_position.z - GUEST_HOUSE_CENTER_POS.z
		if (dx * dx + dz * dz <= gh_r2) or npc.faction_group == "visitor" or npc.faction_group == "cultural":
			_record_npc_memory(npc, "delegation_arrived", title_s, 0.10)


func _on_soldier_promoted(npc_id: String, new_rank_label: String, display_name: String) -> void:
	if _is_cinematic_playing() or _npc_count <= 0:
		return
	var subj: String = ("%s (%s)" % [display_name, new_rank_label]) if not new_rank_label.is_empty() else display_name
	var promo_idx: int = _find_npc_idx_by_id(npc_id)
	var center_pos: Vector3 = HQ_PLAZA_CENTER_POS
	var promo_npc: IslandNPC = null
	if promo_idx >= 0 and promo_idx < _npc_count:
		promo_npc = _npcs[promo_idx]
		if promo_npc != null and is_instance_valid(promo_npc):
			center_pos = promo_npc.global_position
			promo_npc.mood_energy = 0.98
			_record_npc_memory(promo_npc, "promotion_celebrated", subj, 0.25)

	var found: int = _query_nearby_indices(Vector2(center_pos.x, center_pos.z), 30.0, _query_idx_buf)
	var best_buddy_idx: int = -1
	var best_d2: float = 30.0 * 30.0
	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		if idx == promo_idx:
			continue
		var comrade: IslandNPC = _npcs[idx]
		if comrade == null or not is_instance_valid(comrade) or _is_crew_deployed_or_scrambling(comrade):
			continue
		if comrade.is_military:
			_record_npc_memory(comrade, "promotion_celebrated", subj, 0.14)
			if promo_npc != null and promo_npc.is_physically_outdoors() and not promo_npc.is_busy_locked():
				if comrade.is_physically_outdoors() and not comrade.is_busy_locked() and not _is_fixed_post_npc(comrade):
					if comrade.get_reflex_priority() < 75 and _npc_pair_id[idx] < 0 and _npc_cluster_id[idx] < 0:
						var d2: float = comrade.global_position.distance_squared_to(center_pos)
						if d2 < best_d2:
							best_d2 = d2
							best_buddy_idx = idx

	# Nearest free comrade runs over to shake hands & congratulate promoted soldier!
	if promo_idx >= 0 and best_buddy_idx >= 0 and promo_npc != null and promo_npc.is_physically_outdoors():
		if _npc_pair_id[promo_idx] < 0 and promo_npc.get_reflex_priority() < 75:
			_start_bilateral_pair(
				best_buddy_idx,
				promo_idx,
				PairKind.PROMO_CONGRATS,
				"Chúc mừng đồng chí lên quân hàm mới!",
				"Cảm ơn đồng chí! Tôi sẽ cố gắng hoàn thành xuất sắc mọi nhiệm vụ!",
				75
			)


func _on_live_fire_exercise_state_changed(active: bool) -> void:
	if not active or _is_cinematic_playing() or _npc_count <= 0:
		return
	var scen_lbl: String = "Diễn Tập Bắn Đạn Thật Liên Quân"
	var zone_xz: Vector2 = Vector2(1150.0, 920.0)
	if _live_fire_director != null and is_instance_valid(_live_fire_director):
		var lbl_v: Variant = _live_fire_director.get("_scenario_label")
		if lbl_v != null and not str(lbl_v).is_empty():
			scen_lbl = str(lbl_v)
		var z_v: Variant = _live_fire_director.get("_zone_center_xz")
		if z_v is Vector2:
			zone_xz = z_v as Vector2
	var look_pt := Vector3(zone_xz.x, 18.0, zone_xz.y)
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc):
			continue
		if npc.is_physically_outdoors() or npc.is_military:
			_record_npc_memory(npc, "live_fire_exercise", scen_lbl, 0.08)
		if npc.is_physically_outdoors() and not npc.is_busy_locked() and not _is_fixed_post_npc(npc) and npc.get_reflex_priority() < 60:
			if npc.global_position.z > -145.0 or npc.global_position.x > 160.0:
				var pose: String = "binocular_sweep" if (npc.is_military and (npc._rng_seed % 2 == 0)) else "arms_crossed_brief"
				var prop: String = "binoculars" if pose == "binocular_sweep" else "none"
				npc.set_gaze_override(look_pt, 5.5, 60)
				if npc.apply_brain_reflex("exercise_watch", 60, 5.5, Vector3.INF, look_pt, pose, "", _human_delay(npc._rng_seed, 33), prop):
					_npc_intent_text[i] = "Đang dõi theo cuộc diễn tập bắn đạn thật"


func _tick_ship_berth_events(step_dt: float) -> void:
	_ship_poll_accum += step_dt
	if _ship_poll_accum < SHIP_POLL_INTERVAL_SEC:
		return
	_ship_poll_accum = 0.0
	if _is_cinematic_playing() or _npc_count <= 0:
		return

	_poll_single_ship_berth(0, _hq179)
	_poll_single_ship_berth(1, _csb8002)
	_poll_single_ship_berth(2, _csb8005)
	_poll_single_ship_berth(3, _ssn189)


func _poll_single_ship_berth(ship_slot: int, vessel: Node3D) -> void:
	if vessel == null or not is_instance_valid(vessel):
		return
	var is_docked: bool = true
	match ship_slot:
		0: # HQ-179
			if vessel.has_method("is_berthed_at_home_pier"):
				is_docked = bool(vessel.call("is_berthed_at_home_pier"))
			else:
				is_docked = bool(vessel.get("_is_moored_at_berth"))
		1: # CSB 8002
			var moored_v: Variant = vessel.get("_is_moored_at_berth")
			is_docked = bool(moored_v) if moored_v != null else true
		2: # CSB 8005
			if vessel.has_method("is_moored"):
				is_docked = bool(vessel.call("is_moored"))
			else:
				is_docked = true
		3: # Kilo 636
			if vessel.has_method("is_moored_at_berth"):
				is_docked = bool(vessel.call("is_moored_at_berth"))
			else:
				is_docked = true

	var cur_i: int = 1 if is_docked else 0
	var prev_i: int = _ship_docked_state[ship_slot]
	_ship_docked_state[ship_slot] = cur_i
	if prev_i < 0 or prev_i == cur_i:
		return

	var departed: bool = (prev_i == 1 and cur_i == 0)
	var v_lbl: String = VESSEL_LABELS[ship_slot]
	var subj: String = ("%s xuất kích tuần tra" % v_lbl) if departed else ("%s hoàn thành hải trình cập cảng" % v_lbl)
	var berth_pt: Vector3 = VESSEL_BERTH_POS[ship_slot]
	var look_pt: Vector3 = Vector3(vessel.global_position.x, maxf(vessel.global_position.y + 4.5, 5.5), vessel.global_position.z)

	var found: int = _query_nearby_indices(Vector2(berth_pt.x, berth_pt.z), 125.0, _query_idx_buf)
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open()
	var waved_cnt: int = 0
	var barks_used: int = 0
	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc):
			continue
		_record_npc_memory(npc, "ship_departed_docked", subj, 0.10)
		if waved_cnt >= 6 or npc.is_busy_locked() or _is_fixed_post_npc(npc) or npc.get_reflex_priority() >= 74:
			continue
		var bark: String = ""
		if allow_barks and barks_used < 2 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if departed:
				bark = "Chúc %s lên đường tuần tra bình an, hoàn thành xuất sắc nhiệm vụ!" % v_lbl
			else:
				bark = "Chào đón %s hoàn thành hải trình cập cảng Trường Sa an toàn!" % v_lbl
			barks_used += 1
		var pose: String = "salute_relax" if (npc.is_military and (npc._rng_seed % 2 == 0)) else "wave"
		var delay: float = _human_delay(npc._rng_seed, 34 + ship_slot)
		if npc.apply_brain_reflex("ship_salute", 74, 4.8, Vector3.INF, look_pt, pose, bark, delay, "none" if not npc.is_military else ""):
			npc.set_gaze_override(look_pt, 4.8, 74)
			_npc_intent_text[idx] = "Đang vẫy chào tàu Hải quân"
			waved_cnt += 1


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
			var npc: IslandNPC = _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("combat_shelter")
				npc.compute_duty_lock()
		return
	if _is_cinematic_playing():
		return

	clear_all_utility_behaviors()
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open()
	var barks_used: int = 0
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc):
			continue
		_record_npc_memory(npc, "combat_alert", "Báo động chiến đấu toàn đảo", -0.04)
		npc.compute_duty_lock()
		if npc.is_military or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		var shelter_pos: Vector3 = npc.get_nearest_shelter_pos()
		var bark: String = ""
		if allow_barks and barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			bark = _pick_from_pool(BARK_COMBAT_SHELTER_CHILD if npc.is_child else BARK_COMBAT_SHELTER_CIV, npc._rng_seed)
			barks_used += 1
		var delay: float = _human_delay(npc._rng_seed, 2)
		if npc.apply_brain_reflex("combat_shelter", 90, 45.0, shelter_pos, Vector3.INF, "shelter_huddle", bark, delay):
			_npc_intent_text[i] = "Đang cơ động vào khu trú ẩn an toàn"


func on_storm_stage_changed(stage: int, _label: String) -> void:
	_storm_stage = stage
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return

	if stage <= 0:
		_storm_memory_recorded = false
		for i in range(_npc_count):
			var npc: IslandNPC = _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		return
	if _is_cinematic_playing():
		return

	if stage == 4:
		_storm_memory_recorded = false
		for i in range(_npc_count):
			var npc: IslandNPC = _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		_trigger_rainbow_viewing()
		return

	clear_all_utility_behaviors()
	var record_storm_now: bool = not _storm_memory_recorded
	if record_storm_now:
		_storm_memory_recorded = true
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open()
	var barks_used: int = 0
	var prio: int = 90 if stage == 1 else 92
	var dur: float = 40.0 if stage == 1 else 36.0
	var salt: int = 3 if stage == 1 else 4

	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc):
			continue
		if record_storm_now:
			_record_npc_memory(npc, "storm", "Bão lớn Biển Đông", -0.06)
		if not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		if _is_fixed_post_npc(npc):
			continue
		var shelter_pos: Vector3 = npc.get_nearest_shelter_pos()
		var bark: String = ""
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
		var delay: float = _human_delay(npc._rng_seed, salt)
		var dx_s: float = npc.global_position.x - shelter_pos.x
		var dz_s: float = npc.global_position.z - shelter_pos.z
		var at_porch: bool = (dx_s * dx_s + dz_s * dz_s <= 2.25)
		var storm_pose: String = "shelter_huddle"
		if stage == 1:
			if at_porch:
				storm_pose = "wind_hold_hat" if (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN and (npc._rng_seed % 2 == 0)) else "shelter_huddle"
			else:
				storm_pose = "wind_hold_hat" if (_weather_beaufort >= WEATHER_GALE_BEAUFORT_MIN or npc.is_military) else "rain_dash_cover"
		if npc.apply_brain_reflex("storm_shelter", prio, dur, shelter_pos, Vector3.INF, storm_pose, bark, delay, "none", 0.0):
			_npc_intent_text[i] = "Đang tìm mái hiên tránh bão"


func on_rainbow_visibility_changed(active: bool) -> void:
	_rainbow_active = active
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if active:
		if _is_cinematic_playing():
			return
		for i in range(_npc_count):
			var npc: IslandNPC = _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		_trigger_rainbow_viewing()
	else:
		for i in range(_npc_count):
			var npc: IslandNPC = _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("rainbow_view")


func _trigger_rainbow_viewing() -> void:
	if _is_cinematic_playing():
		return
	if _elapsed_t - _last_rainbow_trigger_t < 2.0 and _last_rainbow_trigger_t >= 0.0:
		return
	_last_rainbow_trigger_t = _elapsed_t

	var rainbow_pos: Vector3 = _get_rainbow_look_pos()
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open()
	var barks_used: int = 0

	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors():
			continue
		_record_npc_memory(npc, "rainbow", "Cầu vồng bảy sắc sau bão", 0.16)
		if npc.is_busy_locked() or _is_fixed_post_npc(npc):
			continue
		if npc.get_reflex_priority() > 82:
			continue
		var pose: String = "point_sky" if (npc.is_child or (not npc.is_military and (npc._rng_seed % 2 == 0))) else "cheer_clap"
		var bark: String = ""
		if allow_barks and barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if npc.is_child:
				bark = _pick_from_pool(BARK_RAINBOW_CHILD, npc._rng_seed)
			elif npc.is_military:
				bark = _pick_from_pool(BARK_RAINBOW_MIL, npc._rng_seed)
			else:
				bark = _pick_from_pool(BARK_RAINBOW_CIV, npc._rng_seed)
			barks_used += 1
		var delay: float = _human_delay(npc._rng_seed, 5)
		if npc.apply_brain_reflex("rainbow_view", 82, 8.5, Vector3.INF, rainbow_pos, pose, bark, delay):
			npc.set_gaze_override(rainbow_pos, 8.5, 82)
			_npc_intent_text[i] = "Đang ngắm cầu vồng sau cơn bão"


func _get_rainbow_look_pos() -> Vector3:
	if _rainbow_mesh != null and is_instance_valid(_rainbow_mesh):
		var rp: Vector3 = _rainbow_mesh.global_position
		if rp.y < 0.0:
			return rp + Vector3(0.0, 444.0, 0.0)
		return rp + Vector3(0.0, 65.0, 0.0)
	return DEFAULT_RAINBOW_SKY_POS


func _refresh_active_emergency_shelters() -> void:
	var need_storm: bool = (_storm_stage == 1 or _storm_stage == 2 or _storm_stage == 3)
	var storm_prio: int = 90 if _storm_stage == 1 else 92
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		var cur_prio: int = npc.get_reflex_priority()
		if need_storm and not _is_fixed_post_npc(npc):
			if cur_prio < storm_prio or npc.get_reflex_mode() == "storm_shelter":
				var shelter_pos: Vector3 = npc.get_nearest_shelter_pos()
				var dx_s: float = npc.global_position.x - shelter_pos.x
				var dz_s: float = npc.global_position.z - shelter_pos.z
				var at_porch: bool = (dx_s * dx_s + dz_s * dz_s <= 2.25)
				var storm_pose: String = "shelter_huddle"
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
	var emergency_owns: bool = _combat_alert_active or (_storm_stage >= 1 and _storm_stage <= 3)
	var need_weather_shelter: bool = (not emergency_owns) and (_weather_is_wet or _weather_is_gale)
	if not need_weather_shelter:
		if _weather_shelter_active:
			_weather_shelter_active = false
			_weather_shelter_accum = 0.0
			for i in range(_npc_count):
				var npc: IslandNPC = _npcs[i]
				if npc != null and is_instance_valid(npc) and npc.get_reflex_mode() == "weather_shelter":
					npc.clear_brain_reflex("weather_shelter")
		return

	_weather_shelter_accum += step_dt
	var just_triggered: bool = not _weather_shelter_active
	if not just_triggered and _weather_shelter_accum < WEATHER_SHELTER_REFRESH_SEC:
		return
	_weather_shelter_accum = 0.0
	_weather_shelter_active = true

	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open() and (_global_weather_bark_cd <= 0.0)
	var barks_used: int = 0
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.is_military or _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		if _is_fixed_post_npc(npc) or npc.goal_mode == "volleyball" or npc.goal_mode == "offshore" or npc._in_family_scene:
			continue
		if npc.faction_group == "market_vendor" or npc.npc_id == "cafe_owner" or npc.body_type == "monk_elder":
			continue
		if is_duty_order_locked_for_npc(npc):
			continue
		if npc.get_reflex_priority() > 62:
			continue

		var shelter_pos: Vector3 = npc.get_nearest_shelter_pos()
		var dx_s: float = npc.global_position.x - shelter_pos.x
		var dz_s: float = npc.global_position.z - shelter_pos.z
		var at_porch: bool = (dx_s * dx_s + dz_s * dz_s <= 2.25)

		var w_pose: String = "shelter_huddle"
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

		var bark: String = ""
		if allow_barks and barks_used < 2 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			bark = _pick_from_pool(BARK_WIND_GALE_CIV if _weather_is_gale else BARK_RAIN_SHELTER_CIV, npc._rng_seed)
			barks_used += 1
			_global_weather_bark_cd = 14.0
		var delay: float = _human_delay(npc._rng_seed, 21) if just_triggered else 0.0
		if npc.apply_brain_reflex("weather_shelter", 62, 8.5, shelter_pos, Vector3.INF, sanitize_animation_name(w_pose), bark, delay, "none", 0.0):
			_npc_intent_text[i] = "Đang tìm mái hiên tránh mưa gió"


# ==============================================================================
# P80: SPECTACLE REACTIONS (MISSILES & LOW-FLYING AIRCRAFT + SHIP HELIS)
# ==============================================================================
func on_missile_launched(system_type: String, site_id: String, missile_idx: int) -> void:
	if _is_cinematic_playing():
		return
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return

	var site_v: Variant = SITE_LAUNCH_SKY_POS.get(site_id, Vector3(0.0, 95.0, -220.0))
	var launch_sky_pos: Vector3 = site_v as Vector3 if site_v is Vector3 else Vector3(0.0, 95.0, -220.0)
	var live_pos: Vector3 = _try_read_active_missile_pos(missile_idx)
	if live_pos != Vector3.INF:
		launch_sky_pos = Vector3(live_pos.x, maxf(live_pos.y + 52.0, 68.0), live_pos.z)

	_active_missile_watch_timer = 7.5
	_active_missile_idx = missile_idx
	_active_missile_look_pos = launch_sky_pos
	_last_missile_site_pos = launch_sky_pos
	_has_last_missile_site = true

	var found: int = _query_nearby_indices(Vector2(launch_sky_pos.x, launch_sky_pos.z), MISSILE_REACT_RADIUS_M, _query_idx_buf)
	if found <= 0:
		return

	var ref_pos: Vector3 = _get_observer_pos()
	var is_bastion: bool = (system_type == "bastion")
	var allow_barks: bool = not _is_title_screen_open()
	var barks_used: int = 0
	var m_subj: String = "Tên lửa Bastion-P" if is_bastion else "Tên lửa phòng không S-400"

	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc):
			continue
		_record_npc_memory(npc, "missile_launch", m_subj, 0.08)
		if npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() > 80:
			continue
		var pose: String = "point_sky" if (npc.is_child or (npc._rng_seed % 3 == 0)) else "watch_sky"
		var bark: String = ""
		if allow_barks and barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if is_bastion:
				bark = _pick_from_pool(BARK_MISSILE_LAUNCH_BASTION_MIL if npc.is_military else BARK_MISSILE_LAUNCH_BASTION_CIV, npc._rng_seed)
			else:
				bark = _pick_from_pool(BARK_MISSILE_LAUNCH_S400_MIL if npc.is_military else BARK_MISSILE_LAUNCH_S400_CIV, npc._rng_seed)
			barks_used += 1
		var delay: float = _human_delay(npc._rng_seed, 6)
		if npc.apply_brain_reflex("spectacle_missile", 80, 6.5, Vector3.INF, launch_sky_pos, pose, bark, delay):
			npc.set_gaze_override(launch_sky_pos, 6.5, 80)
			_npc_intent_text[idx] = "Đang dõi theo tên lửa rời bệ phóng"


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

	var ref_pos: Vector3 = _get_observer_pos()
	var pose: String = "cheer_clap" if hit_target else "watch_sky"
	var allow_barks: bool = not _is_title_screen_open()
	var barks_used: int = 0
	var max_r2: float = MISSILE_REACT_RADIUS_M * MISSILE_REACT_RADIUS_M
	var m_subj: String = "Bastion-P diệt mục tiêu" if (system_type == "bastion" and hit_target) else ("S-400 đánh chặn trúng đích" if hit_target else "Tên lửa diễn tập")

	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc) or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() > 81:
			continue

		var npos: Vector3 = npc.global_position
		var dx_imp: float = npos.x - impact_pos.x
		var dz_imp: float = npos.z - impact_pos.z
		var in_range: bool = (dx_imp * dx_imp + dz_imp * dz_imp <= max_r2)
		if not in_range and npc.get_reflex_mode() == "spectacle_missile":
			in_range = true
		if not in_range and _has_last_missile_site:
			var dx_s: float = npos.x - _last_missile_site_pos.x
			var dz_s: float = npos.z - _last_missile_site_pos.z
			in_range = (dx_s * dx_s + dz_s * dz_s <= max_r2)
		if not in_range:
			continue

		_record_npc_memory(npc, "missile_launch", m_subj, 0.10 if hit_target else 0.02)
		var bark: String = ""
		if allow_barks and barks_used < 3 and npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			if not hit_target:
				bark = _pick_from_pool(BARK_MISSILE_MISS, npc._rng_seed)
			elif system_type == "bastion":
				bark = _pick_from_pool(BARK_MISSILE_HIT_BASTION, npc._rng_seed)
			else:
				bark = _pick_from_pool(BARK_MISSILE_HIT_S400, npc._rng_seed)
			barks_used += 1
		var delay: float = _human_delay(npc._rng_seed, 7)
		if npc.apply_brain_reflex("spectacle_missile", 81, 5.5, Vector3.INF, look_pt, pose, bark, delay):
			npc.set_gaze_override(look_pt, 5.5, 81)


func _tick_active_missile_gaze() -> void:
	var live_pos: Vector3 = _try_read_active_missile_pos(_active_missile_idx)
	if live_pos == Vector3.INF:
		return
	_active_missile_look_pos = live_pos
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc != null and is_instance_valid(npc) and npc.get_reflex_mode() == "spectacle_missile":
			npc.set_gaze_override(live_pos, 0.35, 80)


func _try_read_active_missile_pos(missile_idx: int) -> Vector3:
	if missile_idx < 0 or _missile_sim == null or not is_instance_valid(_missile_sim):
		return Vector3.INF
	if _missile_sim is MissileDefenseSimulator:
		var sim: MissileDefenseSimulator = _missile_sim as MissileDefenseSimulator
		if missile_idx < sim._missiles.size():
			var m: Dictionary = sim._missiles[missile_idx]
			if bool(m.get("active", false)):
				var p_v: Variant = m.get("pos", Vector3.INF)
				if p_v is Vector3:
					return p_v as Vector3
	return Vector3.INF


func _tick_low_flying_aircraft() -> void:
	var ref_pos: Vector3 = _get_observer_pos()

	# 1. C-295M 8901 Transport
	if _c295_transport != null and is_instance_valid(_c295_transport):
		var c295m: C295TransportAviation = _c295_transport as C295TransportAviation
		var pos_m: Vector3 = c295m.get_aircraft_world_pos() if c295m != null else _c295_transport.global_position
		var air_m: bool = c295m.is_airborne() if c295m != null else (pos_m.y > AIRCRAFT_MIN_ALT_M)
		if air_m and pos_m.y > AIRCRAFT_MIN_ALT_M and pos_m.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_m, BARK_AIRCRAFT_C295M, ref_pos)

	# 2. C-295 AEW&C 8904
	if _c295_aewc != null and is_instance_valid(_c295_aewc):
		var aewc: C295AewcAviation = _c295_aewc as C295AewcAviation
		var pos_a: Vector3 = aewc.get_aircraft_world_pos() if aewc != null else _c295_aewc.global_position
		var air_a: bool = aewc.is_airborne() if aewc != null else (pos_a.y > AIRCRAFT_MIN_ALT_M)
		if air_a and pos_a.y > AIRCRAFT_MIN_ALT_M and pos_a.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_a, BARK_AIRCRAFT_AEWC, ref_pos)

	# 3. CASA-212 8981
	if _casa212 != null and is_instance_valid(_casa212):
		var casa: Casa212Aviation = _casa212 as Casa212Aviation
		var pos_c: Vector3 = casa.get_aircraft_world_pos() if casa != null else _casa212.global_position
		if pos_c.y > AIRCRAFT_MIN_ALT_M and pos_c.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_c, BARK_AIRCRAFT_CASA, ref_pos)

	# 4. EC-225 Super Puma
	if _helicopter != null and is_instance_valid(_helicopter):
		var pos_h: Vector3 = _helicopter.global_position
		if pos_h.y > AIRCRAFT_MIN_ALT_M and pos_h.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_h, BARK_AIRCRAFT_EC225, ref_pos)

	# 5. DK1 Resupply Helicopter VN-8618
	if _dk1_heli != null and is_instance_valid(_dk1_heli):
		var dk1h: DK1ResupplyHeli = _dk1_heli as DK1ResupplyHeli
		var pos_d: Vector3 = _dk1_heli.global_position
		var air_d: bool = dk1h.is_airborne() if dk1h != null else (pos_d.y > AIRCRAFT_MIN_ALT_M)
		if air_d and pos_d.y > AIRCRAFT_MIN_ALT_M and pos_d.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_d, BARK_AIRCRAFT_VN8618, ref_pos)

	# 6 & 7. Su-30MK2 QRA Fighters (8581 & 8582) - hard-cached (max 1 retry after 5.0s, NEVER scan every 2s!)
	var need_su30: bool = (_su30_1 == null or not is_instance_valid(_su30_1) or _su30_2 == null or not is_instance_valid(_su30_2))
	if need_su30:
		if not _su30_lookup_done:
			_su30_lookup_done = true
			_su30_retry_timer = 0.0
			_resolve_su30_group_fallback()
			if _su30_1 != null and _su30_2 != null:
				_su30_retry_done = true
		elif not _su30_retry_done and _su30_retry_timer >= LAZY_RETRY_DELAY_SEC:
			_su30_retry_done = true
			_resolve_su30_group_fallback()
	_check_su30_jet_spectacle(_su30_1, ref_pos)
	_check_su30_jet_spectacle(_su30_2, ref_pos)

	# 8. Embarked Ka-27PL ASW Helicopter (HQ-179)
	if _ka27pl != null and is_instance_valid(_ka27pl):
		var pos_k: Vector3 = _ka27pl.global_position
		var air_k: bool = bool(_ka27pl.call("is_airborne")) if _ka27pl.has_method("is_airborne") else (pos_k.y > AIRCRAFT_MIN_ALT_M)
		if air_k and pos_k.y > AIRCRAFT_MIN_ALT_M and pos_k.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_k, BARK_AIRCRAFT_KA27, ref_pos)

	# 9. Embarked CSB 8002 SAR Helicopter
	if _csb_sar != null and is_instance_valid(_csb_sar):
		var pos_s: Vector3 = _csb_sar.global_position
		var air_s: bool = bool(_csb_sar.call("is_airborne")) if _csb_sar.has_method("is_airborne") else (pos_s.y > AIRCRAFT_MIN_ALT_M)
		if air_s and pos_s.y > AIRCRAFT_MIN_ALT_M and pos_s.y < AIRCRAFT_MAX_ALT_M:
			_react_npcs_to_aircraft(pos_s, BARK_AIRCRAFT_CSB_SAR, ref_pos)


func _resolve_su30_group_fallback() -> void:
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var sq: Node = tree.get_first_node_in_group("su30_squadron")
	if sq != null and is_instance_valid(sq) and sq.has_method("get_jet_node"):
		if _su30_1 == null or not is_instance_valid(_su30_1):
			_su30_1 = sq.call("get_jet_node", 0) as Node3D
		if _su30_2 == null or not is_instance_valid(_su30_2):
			_su30_2 = sq.call("get_jet_node", 1) as Node3D
		return
	var fighters: Array[Node] = tree.get_nodes_in_group("su30_fighter")
	for f in fighters:
		if f is Node3D and is_instance_valid(f):
			var fn: Node3D = f as Node3D
			var aid: String = str(fn.get("aircraft_id"))
			if aid == "su30_1" and (_su30_1 == null or not is_instance_valid(_su30_1)):
				_su30_1 = fn
			elif aid == "su30_2" and (_su30_2 == null or not is_instance_valid(_su30_2)):
				_su30_2 = fn


func _check_su30_jet_spectacle(jet: Node3D, ref_pos: Vector3) -> void:
	if jet == null or not is_instance_valid(jet):
		return
	var pos_j: Vector3 = jet.global_position
	if jet.has_method("get_aircraft_world_pos"):
		var pj_v: Variant = jet.call("get_aircraft_world_pos")
		if pj_v is Vector3:
			pos_j = pj_v as Vector3
	var air_j: bool = bool(jet.call("is_airborne")) if jet.has_method("is_airborne") else (pos_j.y > AIRCRAFT_MIN_ALT_M)
	var alt_j: float = float(jet.call("get_altitude_m")) if jet.has_method("get_altitude_m") else maxf(pos_j.y - 2.6, 0.0)
	if air_j and pos_j.y > AIRCRAFT_MIN_ALT_M and alt_j < SU30_SPECTACLE_MAX_ALT_M:
		_react_npcs_to_aircraft(pos_j, BARK_AIRCRAFT_SU30, ref_pos)


func _react_npcs_to_aircraft(ac_pos: Vector3, bark_pool: PackedStringArray, ref_pos: Vector3) -> void:
	var found: int = _query_nearby_indices(Vector2(ac_pos.x, ac_pos.z), AIRCRAFT_REACT_RADIUS_M, _query_idx_buf)
	if found <= 0:
		return
	var allow_barks: bool = not _is_cinematic_playing() and not _is_title_screen_open()
	var barks_used: int = 0
	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		if _npc_spectacle_cd[idx] > 0.0:
			continue
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked() or _is_fixed_post_npc(npc):
			continue
		if npc.get_reflex_priority() >= 80:
			continue
		var pose: String = "point_sky" if (npc.is_child or (npc._rng_seed % 3 == 0)) else "watch_sky"
		var bark: String = ""
		if allow_barks and barks_used < 2 and _global_aircraft_bark_cd <= 0.0:
			if npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
				bark = _pick_from_pool(bark_pool, npc._rng_seed)
				barks_used += 1
				_global_aircraft_bark_cd = 10.0
		var delay: float = _human_delay(npc._rng_seed, 8)
		if npc.apply_brain_reflex("spectacle_aircraft", 80, 4.8, Vector3.INF, ac_pos, pose, bark, delay):
			npc.set_gaze_override(ac_pos, 4.8, 80)
			_npc_spectacle_cd[idx] = 35.0 + float(npc._rng_seed % 14)
			_npc_intent_text[idx] = "Đang ngước nhìn máy bay bay qua đảo"


# ==============================================================================
# P70: PHOTO MODE POSING & NATURAL COMMANDER GREETING
# ==============================================================================
func _tick_photo_mode() -> void:
	var photo_open: bool = (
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
					var npc: IslandNPC = _npcs[i]
					if npc != null and is_instance_valid(npc):
						npc.clear_brain_reflex("photo_mode")
		return

	_was_photo_mode_open = true
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam == null or not is_instance_valid(cam):
		return

	var cam_pos: Vector3 = cam.global_position
	var cam_fwd: Vector3 = -cam.global_transform.basis.z
	var cam_fwd_len_sq: float = cam_fwd.length_squared()
	if cam_fwd_len_sq < 0.0001:
		return
	cam_fwd /= sqrt(cam_fwd_len_sq)

	for i in range(_npc_count):
		_npc_photo_seen[i] = 0

	var in_interior: bool = _is_player_strictly_indoors()
	var max_r2: float = PHOTO_REACT_RADIUS_M * PHOTO_REACT_RADIUS_M

	if in_interior:
		for i in range(_npc_count):
			var npc: IslandNPC = _npcs[i]
			if npc == null or not is_instance_valid(npc):
				continue
			if not npc._staged_indoors or not npc._is_visible_context:
				continue
			_try_apply_photo_pose(i, npc, cam_pos, cam_fwd, max_r2)
	else:
		var found: int = _query_nearby_indices(Vector2(cam_pos.x, cam_pos.z), PHOTO_REACT_RADIUS_M, _query_idx_buf)
		for fi in range(found):
			var idx: int = _query_idx_buf[fi]
			var npc: IslandNPC = _npcs[idx]
			if npc == null or not is_instance_valid(npc):
				continue
			_try_apply_photo_pose(idx, npc, cam_pos, cam_fwd, max_r2)

	for i in range(_npc_count):
		if _npc_photo_active[i] != 0 and _npc_photo_seen[i] == 0:
			_npc_photo_active[i] = 0
			var npc: IslandNPC = _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("photo_mode")


func _try_apply_photo_pose(idx: int, npc: IslandNPC, cam_pos: Vector3, cam_fwd: Vector3, max_r2: float) -> void:
	if _is_crew_deployed_or_scrambling(npc):
		return
	if npc.get_reflex_priority() > 72:
		return
	if npc.goal_mode == "volleyball":
		return
	if (
		npc.goal_activity == "sleep_lie"
		or npc.goal_activity == "bed_rest"
		or (npc._staged_indoors and (npc._indoor_slot_activity == "sleep_lie" or npc._indoor_slot_activity == "bed_rest"))
		or npc._current_anim == "sleep_lie"
		or npc._current_anim == "bed_rest"
	):
		return
	if not npc._staged_indoors and npc._indoor_state != 0:
		return
	var eye_y: float = 1.05 if npc.is_child else (1.36 if (npc.body_type == "teen_male" or npc.body_type == "teen_female") else 1.45)
	var target_eye: Vector3 = npc.global_position + Vector3(0.0, eye_y, 0.0)
	var to_npc: Vector3 = target_eye - cam_pos
	var d2: float = to_npc.length_squared()
	if d2 > max_r2 or d2 < 0.04:
		return
	var inv_d: float = 1.0 / sqrt(d2)
	var view_dot: float = (to_npc.x * cam_fwd.x + to_npc.y * cam_fwd.y + to_npc.z * cam_fwd.z) * inv_d
	if view_dot <= PHOTO_MIN_VIEW_DOT:
		return

	var already_posing: bool = (_npc_photo_active[idx] != 0)
	var pose: String = "salute" if npc.is_military else "photo_pose"
	var delay: float = 0.0 if already_posing else (_human_delay(npc._rng_seed, 9) * 0.55)
	if npc.apply_brain_reflex("photo_mode", 72, 2.2, Vector3.INF, cam_pos, pose, "", delay):
		npc.set_gaze_override(cam_pos, 2.2, 72)
		_npc_photo_active[idx] = 1
		_npc_photo_seen[idx] = 1


func _on_photo_saved(_entry: Dictionary) -> void:
	if _npc_count <= 0 or _is_cinematic_playing() or _is_title_screen_open():
		return
	var vp: Viewport = get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var ref_pos: Vector3 = cam.global_position if (cam != null and is_instance_valid(cam)) else _get_observer_pos()
	var max_r2: float = PHOTO_REACT_RADIUS_M * PHOTO_REACT_RADIUS_M
	var sm_ok: bool = (_social_memory != null and is_instance_valid(_social_memory))

	var best1_idx: int = -1
	var best1_d2: float = 1e12
	var best2_idx: int = -1
	var best2_d2: float = 1e12
	var best3_idx: int = -1
	var best3_d2: float = 1e12
	var best4_idx: int = -1
	var best4_d2: float = 1e12
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		var d2: float = npc.global_position.distance_squared_to(ref_pos)
		var was_posing: bool = (_npc_photo_active[i] != 0 or npc.get_reflex_mode() == "photo_mode")
		if was_posing or (npc.is_talkable_in_current_context() and d2 <= 12.0 * 12.0):
			_record_npc_memory(npc, "photo_taken", "Ảnh kỷ niệm cùng Thủ Trưởng", 0.12)
		if not was_posing or d2 > max_r2:
			continue
		if d2 < best1_d2:
			best4_idx = best3_idx
			best4_d2 = best3_d2
			best3_idx = best2_idx
			best3_d2 = best2_d2
			best2_idx = best1_idx
			best2_d2 = best1_d2
			best1_idx = i
			best1_d2 = d2
		elif d2 < best2_d2:
			best4_idx = best3_idx
			best4_d2 = best3_d2
			best3_idx = best2_idx
			best3_d2 = best2_d2
			best2_idx = i
			best2_d2 = d2
		elif d2 < best3_d2:
			best4_idx = best3_idx
			best4_d2 = best3_d2
			best3_idx = i
			best3_d2 = d2
		elif d2 < best4_d2:
			best4_idx = i
			best4_d2 = d2

	if sm_ok:
		if best1_idx >= 0:
			_social_memory.add_commander_rapport(_npcs[best1_idx].npc_id, 5.0)
		if best2_idx >= 0:
			_social_memory.add_commander_rapport(_npcs[best2_idx].npc_id, 5.0)
		if best3_idx >= 0:
			_social_memory.add_commander_rapport(_npcs[best3_idx].npc_id, 5.0)
		if best4_idx >= 0:
			_social_memory.add_commander_rapport(_npcs[best4_idx].npc_id, 5.0)

	if best1_idx >= 0:
		_show_photo_thanks(_npcs[best1_idx])
	if best2_idx >= 0 and best2_d2 <= 14.0 * 14.0:
		_show_photo_thanks(_npcs[best2_idx])


func _show_photo_thanks(npc: IslandNPC) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	var line: String = ""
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

	var ppos: Vector3 = _player.global_position
	var found: int = _query_nearby_indices(Vector2(ppos.x, ppos.z), GREET_RADIUS_M, _query_idx_buf)
	if found <= 0:
		return

	var best_idx: int = -1
	var best_d2: float = GREET_RADIUS_M * GREET_RADIUS_M
	for fi in range(found):
		var idx: int = _query_idx_buf[fi]
		if _npc_greet_cd[idx] > 0.0:
			continue
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc) or _is_crew_deployed_or_scrambling(npc) or npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() >= 70:
			continue
		if npc.faction_group == "airfield_guard" or npc.npc_id == "hq_guard_1" or npc.npc_id == "hq_guard_2":
			continue
		var d2: float = npc.global_position.distance_squared_to(ppos)
		if d2 < best_d2:
			best_d2 = d2
			best_idx = idx

	if best_idx < 0:
		return

	var chosen: IslandNPC = _npcs[best_idx]
	var outfit_idx: int = int(_game_state.get("current_outfit")) if _game_state != null else 0
	var greet_line: String = _pick_outfit_greeting(chosen, outfit_idx)
	var pose: String = "wave"
	if chosen.npc_id == "fam_wife":
		pose = "wife_greet_warm"
	elif chosen.is_military:
		pose = "salute" if (outfit_idx == 0 or _combat_alert_active or _garrison_order == "flag_parade") else "salute_relax"
	var greet_prop: String = "" if chosen.is_military else "none"
	var delay: float = _human_delay(chosen._rng_seed, 10)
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
	var h: int = absi((rng_seed * 37 + salt * 17) % 38)
	return 0.08 + float(h) * 0.01 # [0.08, 0.45] seconds


func _pick_from_pool(pool: PackedStringArray, seed_val: int) -> String:
	var sz: int = pool.size()
	if sz <= 0:
		return ""
	_bark_cycle = (_bark_cycle + 1) & 0x7FFFFFFF
	return pool[absi(seed_val + _bark_cycle) % sz]


func _pick_evade_bark(npc: IslandNPC, is_jeep: bool, is_ambulance: bool) -> String:
	if is_ambulance:
		return _pick_from_pool(BARK_EVADE_AMBULANCE, npc._rng_seed)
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
	return npc.is_fixed_guard_post()


func _is_player_strictly_indoors() -> bool:
	if _interior_mgr == null or not is_instance_valid(_interior_mgr):
		return false
	if not bool(_interior_mgr.get("is_inside_interior")):
		return false
	if _interior_mgr.has_method("is_external_uav_pilot_view_active") and bool(_interior_mgr.call("is_external_uav_pilot_view_active")):
		return false
	return true


func _get_observer_pos() -> Vector3:
	var vp: Viewport = get_viewport()
	if vp != null:
		var cam: Camera3D = vp.get_camera_3d()
		if cam != null and is_instance_valid(cam):
			return cam.global_position
	if _player != null and is_instance_valid(_player):
		return _player.global_position
	return Vector3.ZERO


static func _npc_eye_pos(npc: IslandNPC) -> Vector3:
	var eye_y: float = 1.08 if npc.is_child else (1.38 if (npc.body_type == "teen_male" or npc.body_type == "teen_female") else 1.56)
	return npc.global_position + Vector3(0.0, eye_y, 0.0)


# ==============================================================================
# DUTY LOCK SYNC, 2-SLOT OUTDOOR BENCH DISCOVERY & POLITE COMMANDER YIELD
# ==============================================================================
func set_garrison_order_state(order_id: String, combat_active: bool) -> void:
	_garrison_order = order_id
	_combat_alert_active = combat_active or (order_id == "combat_alert")
	if _combat_alert_active or order_id == "flag_parade":
		clear_all_utility_behaviors()


func set_family_outing_active(active: bool) -> void:
	_family_outing_active = active


func set_active_physical_op_id(op_id: String) -> void:
	_active_phys_op_id = op_id.strip_edges()


func _on_physical_operation_state_changed(op_id: String, active: bool, stage: int) -> void:
	var cid: String = op_id.strip_edges()
	if active and stage >= 2:
		_active_phys_op_id = cid
	elif (not active) and (_active_phys_op_id == cid or cid.is_empty()):
		_active_phys_op_id = ""


func _on_physical_operation_completed(op_id: String, result: Dictionary) -> void:
	var cid: String = op_id.strip_edges()
	if _active_phys_op_id == cid:
		_active_phys_op_id = ""
	if cid.is_empty():
		return
	var title: String = str(result.get("title", cid)).strip_edges()
	var v_tag: String = "op_victory_" + cid
	var v_subj: String = "Chiến dịch %s vừa hoàn thành xuất sắc" % title

	# Seed hop-0 witnesses (rapport_npcs + hub officers/civilians) and propagate rumor waves (hop <= 3!)
	var seed_ids := PackedStringArray()
	var rap_v: Variant = result.get("rapport_npcs", [])
	if rap_v is Array:
		for raw_id: Variant in (rap_v as Array):
			var rid: String = str(raw_id).strip_edges()
			if not rid.is_empty() and not seed_ids.has(rid):
				seed_ids.append(rid)
	for h_id: String in DEFAULT_OP_RUMOR_HUBS:
		if not seed_ids.has(h_id):
			seed_ids.append(h_id)

	var sm_ok: bool = (_social_memory != null and is_instance_valid(_social_memory))
	if sm_ok:
		_social_memory.broadcast_memory_to_npcs(seed_ids, v_tag, v_subj, _elapsed_t, 0, "Sở Chỉ Huy Trường Sa")

	for si in range(seed_ids.size()):
		var s_idx: int = _find_npc_idx_by_id(seed_ids[si])
		if s_idx >= 0 and s_idx < _npc_count:
			var sn: IslandNPC = _npcs[s_idx]
			if sn != null and is_instance_valid(sn):
				sn.record_episodic_event(v_tag, 0.08)
				if sm_ok:
					_social_memory.set_mood_energy(sn.npc_id, sn.mood_energy)
					if s_idx < _slot_cap:
						_npc_last_synced_mood[s_idx] = sn.mood_energy

	# Propagate 2 controlled waves across nearby outdoor peers (hop 1 -> hop 2, strictly <= MAX_RUMOR_HOP 3!)
	if sm_ok and _npc_count > 0:
		var wave1_listeners := PackedStringArray()
		for si in range(seed_ids.size()):
			var s_idx: int = _find_npc_idx_by_id(seed_ids[si])
			if s_idx < 0 or s_idx >= _npc_count:
				continue
			var spk: IslandNPC = _npcs[s_idx]
			if spk == null or not is_instance_valid(spk):
				continue
			var npos: Vector3 = spk.global_position
			var found: int = _query_nearby_indices(Vector2(npos.x, npos.z), 28.0, _query_idx_buf)
			var batch := PackedStringArray()
			for fi in range(found):
				var oi: int = _query_idx_buf[fi]
				if oi == s_idx or oi < 0 or oi >= _npc_count:
					continue
				var peer: IslandNPC = _npcs[oi]
				if peer != null and is_instance_valid(peer) and not seed_ids.has(peer.npc_id) and batch.size() < 4:
					batch.append(peer.npc_id)
					if wave1_listeners.size() < 12 and not wave1_listeners.has(peer.npc_id):
						wave1_listeners.append(peer.npc_id)
			if not batch.is_empty():
				_social_memory.try_propagate_rumor(spk.npc_id, batch, _elapsed_t, spk.display_name)
		for wi in range(wave1_listeners.size()):
			var w_idx: int = _find_npc_idx_by_id(wave1_listeners[wi])
			if w_idx < 0 or w_idx >= _npc_count:
				continue
			var wspk: IslandNPC = _npcs[w_idx]
			if wspk == null or not is_instance_valid(wspk):
				continue
			var wpos: Vector3 = wspk.global_position
			var wfound: int = _query_nearby_indices(Vector2(wpos.x, wpos.z), 22.0, _query_idx_buf)
			var wbatch := PackedStringArray()
			for wfi in range(wfound):
				var woi: int = _query_idx_buf[wfi]
				if woi == w_idx or woi < 0 or woi >= _npc_count:
					continue
				var wpeer: IslandNPC = _npcs[woi]
				if wpeer != null and is_instance_valid(wpeer) and wbatch.size() < 3:
					wbatch.append(wpeer.npc_id)
			if not wbatch.is_empty():
				_social_memory.try_propagate_rumor(wspk.npc_id, wbatch, _elapsed_t, wspk.display_name)


func is_duty_order_locked_for_npc(npc: IslandNPC) -> bool:
	if npc != null and is_instance_valid(npc) and _is_crew_deployed_or_scrambling(npc):
		return true
	if _combat_alert_active or _garrison_order == "combat_alert" or _garrison_order == "flag_parade":
		return true
	if _garrison_order == "brigade_training" and npc != null and npc.is_military:
		return true
	if npc != null and is_instance_valid(npc):
		var ga: String = npc.goal_activity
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
	for pid in range(MAX_PAIRS):
		if _pair_active[pid] != 0:
			_dissolve_pair(pid, false)
	_guitar_host_idx = -1
	_guitar_timer = 0.0
	for s in range(_seat_count):
		var occ_a: IslandNPC = _seat_occ_a[s]
		var occ_b: IslandNPC = _seat_occ_b[s]
		if occ_a != null:
			_release_seat_subslot(s, 0)
			if is_instance_valid(occ_a) and occ_a.get_reflex_mode() == "utility_seat":
				occ_a.clear_brain_reflex("utility_seat")
		if occ_b != null:
			_release_seat_subslot(s, 1)
			if is_instance_valid(occ_b) and occ_b.get_reflex_mode() == "utility_seat":
				occ_b.clear_brain_reflex("utility_seat")
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc != null and is_instance_valid(npc):
			var p: int = npc.get_reflex_priority()
			if p > 0 and p <= 50:
				npc.clear_brain_reflex()
				_npc_intent_text[i] = ""


func _discover_outdoor_seats_once() -> void:
	if _seats_discovered or not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	# Pin immediately on first scan EVEN IF empty (Audit v12 Fix #2 -> 0 repeated 10 Hz scans!)
	_seats_discovered = true
	_seat_pos.clear()
	_seat_yaw.clear()
	_seat_height.clear()
	_seat_occ_a.clear()
	_seat_occ_b.clear()
	_seat_occ_a_i.clear()
	_seat_occ_b_i.clear()
	_seat_pair_mode.clear()
	_seat_pair_chat_t.clear()
	_seat_pair_turn.clear()

	var anchors: Array[Node] = tree.get_nodes_in_group("sittable_anchors")
	if anchors.is_empty():
		_seat_count = 0
		return

	for i in range(anchors.size()):
		var node: Node = anchors[i]
		if node == null or not is_instance_valid(node) or not (node is Node3D):
			continue
		var n3: Node3D = node as Node3D
		var spos_v: Variant = n3.get_meta("seat_pos", n3.global_position)
		var spos: Vector3 = spos_v as Vector3 if spos_v is Vector3 else n3.global_position
		if spos.y < -10.0 or spos.y > 12.0:
			continue
		var stype: String = str(n3.get_meta("seat_type", "stone_bench"))
		# Expanded V13 island bounds: covers Pier 3 (Z <= 68), HQ-179 Pier (X <= 410), Air Terminal Forecourt (Z >= -262)
		# while still excluding DK1 offshore platform, oil rig, market tea stools & canteen chairs!
		if (
			stype == "dk1_tea_bench"
			or stype == "market_tea_stool"
			or stype == "canteen_chair"
			or stype == "rig_bench"
			or spos.x < -340.0
			or spos.x > 410.0
			or spos.z < -262.0
			or spos.z > 68.0
		):
			continue
		var syaw: float = float(n3.get_meta("yaw", n3.global_rotation.y))
		var sh: float = float(n3.get_meta("seat_height", 0.49))
		if sh <= 0.05:
			sh = 0.49
		_seat_pos.append(spos)
		_seat_yaw.append(syaw)
		_seat_height.append(sh)
		_seat_occ_a.append(null)
		_seat_occ_b.append(null)
		_seat_occ_a_i.append(-1)
		_seat_occ_b_i.append(-1)
		_seat_pair_mode.append(0)
		_seat_pair_chat_t.append(0.0)
		_seat_pair_turn.append(0)
	_seat_count = _seat_pos.size()


func release_npc_seat(npc: IslandNPC) -> void:
	if npc == null or _seat_count <= 0:
		return
	for s in range(_seat_count):
		if _seat_occ_a[s] == npc:
			_release_seat_subslot(s, 0)
			return
		if _seat_occ_b[s] == npc:
			_release_seat_subslot(s, 1)
			return


func _release_seat_subslot(seat_idx: int, subslot: int) -> void:
	if seat_idx < 0 or seat_idx >= _seat_count:
		return
	if subslot == 0:
		var npc_i: int = _seat_occ_a_i[seat_idx]
		if npc_i >= 0 and npc_i < _slot_cap and _npc_seat_idx[npc_i] == seat_idx:
			_npc_seat_idx[npc_i] = -1
			_npc_seat_subslot[npc_i] = -1
			_npc_seat_want_pose[npc_i] = ""
		_seat_occ_a[seat_idx] = null
		_seat_occ_a_i[seat_idx] = -1
	else:
		var npc_i: int = _seat_occ_b_i[seat_idx]
		if npc_i >= 0 and npc_i < _slot_cap and _npc_seat_idx[npc_i] == seat_idx:
			_npc_seat_idx[npc_i] = -1
			_npc_seat_subslot[npc_i] = -1
			_npc_seat_want_pose[npc_i] = ""
		_seat_occ_b[seat_idx] = null
		_seat_occ_b_i[seat_idx] = -1
	if _seat_occ_a[seat_idx] == null or _seat_occ_b[seat_idx] == null:
		_seat_pair_mode[seat_idx] = 0
		_seat_pair_chat_t[seat_idx] = 0.0
		_seat_pair_turn[seat_idx] = 0


func _compute_bench_subslot_pos(seat_idx: int, subslot: int) -> Vector3:
	var spos: Vector3 = _seat_pos[seat_idx]
	var syaw: float = _seat_yaw[seat_idx]
	var bench_rx: float = cos(syaw)
	var bench_rz: float = -sin(syaw)
	var lat: float = -BENCH_HALF_OFFSET_M if subslot == 0 else BENCH_HALF_OFFSET_M
	return Vector3(spos.x + bench_rx * lat, spos.y, spos.z + bench_rz * lat)


func _compute_bench_look_pt(seat_idx: int, subslot: int, turn_inward: bool) -> Vector3:
	var slot_pos: Vector3 = _compute_bench_subslot_pos(seat_idx, subslot)
	var syaw: float = _seat_yaw[seat_idx]
	var eff_yaw: float = syaw
	if turn_inward:
		# Slot A (-0.42m left) rotates slightly right (-0.24 rad); Slot B (+0.42m right) rotates slightly left (+0.24 rad)
		eff_yaw = syaw + (-0.24 if subslot == 0 else 0.24)
	return slot_pos + Vector3(-sin(eff_yaw) * 4.0, 1.35, -cos(eff_yaw) * 4.0)


func _tick_seat_reservations(step_dt: float) -> void:
	if _seat_count <= 0:
		return
	var title_open: bool = _is_title_screen_open()
	var check_player: bool = (not title_open and _player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos: Vector3 = _player.global_position if check_player else Vector3.ZERO
	var yield_r2: float = UTILITY_BENCH_PLAYER_YIELD_M * UTILITY_BENCH_PLAYER_YIELD_M
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_cinematic_playing() and not title_open

	for s in range(_seat_count):
		_validate_seat_subslot(s, 0)
		_validate_seat_subslot(s, 1)

		var occ_a: IslandNPC = _seat_occ_a[s]
		var occ_b: IslandNPC = _seat_occ_b[s]
		if occ_a == null and occ_b == null:
			continue

		# Polite Commander Seat Yield for both slots
		if check_player:
			var spos: Vector3 = _seat_pos[s]
			if absf(ppos.y - spos.y) < 2.2:
				var dx: float = ppos.x - spos.x
				var dz: float = ppos.z - spos.z
				if dx * dx + dz * dz < yield_r2:
					var had_a: bool = (_seat_occ_a[s] != null)
					if occ_a != null:
						_yield_seat_occupant(s, 0, occ_a, ppos, dx, dz, true)
					if occ_b != null:
						_yield_seat_occupant(s, 1, occ_b, ppos, dx, dz, not had_a)
					continue

		# Paired 2-NPC Bench Interaction (Tea / Chess / Chat once BOTH occupants are seated!)
		if occ_a != null and occ_b != null and occ_a._reflex_seated and occ_b._reflex_seated:
			var pmode: int = _seat_pair_mode[s]
			if pmode == 0:
				if occ_a.is_child or occ_b.is_child:
					pmode = 3
				else:
					var m_roll: int = absi(occ_a._rng_seed + occ_b._rng_seed + int(_elapsed_t)) % 3
					pmode = 1 if m_roll == 0 else (2 if m_roll == 1 else 3)
				_seat_pair_mode[s] = pmode
				_seat_pair_chat_t[s] = 0.0
				_seat_pair_turn[s] = 0
				if pmode == 1:
					occ_a._reflex_pose = "pour_tea_seated"
					occ_a._reflex_prop = "tea_cup"
					occ_b._reflex_pose = "drink_tea"
					occ_b._reflex_prop = "tea_cup"
					if _seat_occ_a_i[s] >= 0:
						_npc_intent_text[_seat_occ_a_i[s]] = "Đang rót trà trò chuyện trên ghế đá"
					if _seat_occ_b_i[s] >= 0:
						_npc_intent_text[_seat_occ_b_i[s]] = "Đang uống trà trò chuyện trên ghế đá"
				elif pmode == 2:
					occ_a._reflex_pose = "play_chess_seated"
					occ_a._reflex_prop = "none"
					occ_b._reflex_pose = "play_chess_seated"
					occ_b._reflex_prop = "none"
					if _seat_occ_a_i[s] >= 0:
						_npc_intent_text[_seat_occ_a_i[s]] = "Đang đánh cờ tướng trên ghế đá"
					if _seat_occ_b_i[s] >= 0:
						_npc_intent_text[_seat_occ_b_i[s]] = "Đang đánh cờ tướng trên ghế đá"
				else:
					occ_a._reflex_pose = "sit_talk"
					occ_a._reflex_prop = "none"
					occ_b._reflex_pose = "sit_talk"
					occ_b._reflex_prop = "none"
					if _seat_occ_a_i[s] >= 0:
						_npc_intent_text[_seat_occ_a_i[s]] = "Đang trò chuyện thư giãn trên ghế đá"
					if _seat_occ_b_i[s] >= 0:
						_npc_intent_text[_seat_occ_b_i[s]] = "Đang trò chuyện thư giãn trên ghế đá"
				_record_pair_interaction_safe(occ_a.npc_id, occ_b.npc_id, 0.05)
				if _social_memory != null and is_instance_valid(_social_memory):
					_cl_listener_buf_1[0] = occ_b.npc_id
					var bench_rumor: Dictionary = _social_memory.try_propagate_rumor(occ_a.npc_id, _cl_listener_buf_1, _elapsed_t, occ_a.display_name)
					if bench_rumor.is_empty():
						_cl_listener_buf_1[0] = occ_a.npc_id
						_social_memory.try_propagate_rumor(occ_b.npc_id, _cl_listener_buf_1, _elapsed_t, occ_b.display_name)

			# Mutual seated gaze + 2-way Vietnamese bench chat
			_seat_pair_chat_t[s] += step_dt
			var a_eye: Vector3 = _npc_eye_pos(occ_a)
			var b_eye: Vector3 = _npc_eye_pos(occ_b)
			occ_a.set_gaze_override(b_eye, 0.6, 43)
			occ_b.set_gaze_override(a_eye, 0.6, 43)

			var turn: int = _seat_pair_turn[s]
			if turn == 0 and _seat_pair_chat_t[s] >= 1.2:
				_seat_pair_turn[s] = 1
				if allow_barks and occ_a.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					var pool1: PackedStringArray = BARK_BENCH_TEA_1 if pmode == 1 else (BARK_BENCH_CHESS_1 if pmode == 2 else BARK_BENCH_CHAT_1)
					occ_a.show_speech_bubble(_pick_from_pool(pool1, occ_a._rng_seed), 3.4)
			elif turn == 1 and _seat_pair_chat_t[s] >= 5.0:
				_seat_pair_turn[s] = 2
				if allow_barks and occ_b.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					var pool2: PackedStringArray = BARK_BENCH_TEA_2 if pmode == 1 else (BARK_BENCH_CHESS_2 if pmode == 2 else BARK_BENCH_CHAT_2)
					occ_b.show_speech_bubble(_pick_from_pool(pool2, occ_b._rng_seed), 3.4)


func _validate_seat_subslot(seat_idx: int, subslot: int) -> void:
	var occ: IslandNPC = _seat_occ_a[seat_idx] if subslot == 0 else _seat_occ_b[seat_idx]
	if occ == null:
		return
	var npc_i: int = _seat_occ_a_i[seat_idx] if subslot == 0 else _seat_occ_b_i[seat_idx]
	if not is_instance_valid(occ) or _is_crew_deployed_or_scrambling(occ) or not occ.is_physically_outdoors() or occ.get_reflex_mode() != "utility_seat" or occ.duty_lock >= 0.5:
		_release_seat_subslot(seat_idx, subslot)
		if is_instance_valid(occ):
			occ.clear_brain_reflex("utility_seat")
		return
	if occ._reflex_seated and npc_i >= 0 and npc_i < _slot_cap:
		var want_p: String = _npc_seat_want_pose[npc_i]
		if not want_p.is_empty():
			occ._reflex_pose = want_p
			_npc_seat_want_pose[npc_i] = ""
		elif occ._reflex_pose == "sit_chair" and (occ._reflex_prop.is_empty() or occ._reflex_prop == "none"):
			occ._reflex_pose = "sit_idle_relaxed"


func _yield_seat_occupant(seat_idx: int, subslot: int, occ: IslandNPC, ppos: Vector3, dx: float, dz: float, allow_bark: bool = true) -> void:
	var npc_i: int = _seat_occ_a_i[seat_idx] if subslot == 0 else _seat_occ_b_i[seat_idx]
	var spos: Vector3 = _compute_bench_subslot_pos(seat_idx, subslot)
	var was_close: bool = occ._reflex_seated or occ.global_position.distance_squared_to(spos) <= 9.0
	var syaw: float = _seat_yaw[seat_idx]
	_release_seat_subslot(seat_idx, subslot)
	occ.clear_brain_reflex("utility_seat")
	if npc_i >= 0 and npc_i < _slot_cap:
		_npc_utility_cd[npc_i] = 20.0
		_npc_intent_text[npc_i] = ""
	if not was_close:
		return
	var fwd_x: float = -sin(syaw)
	var fwd_z: float = -cos(syaw)
	var bench_rx: float = cos(syaw)
	var bench_rz: float = -sin(syaw)
	var player_lat: float = dx * bench_rx + dz * bench_rz
	var side_sign: float = (-1.0 if subslot == 0 else 1.0)
	if absf(player_lat) > 0.25 and ((player_lat > 0.0 and side_sign > 0.0) or (player_lat < 0.0 and side_sign < 0.0)):
		side_sign = -side_sign
	var lat_dist: float = 1.65
	var clear_raw := Vector3(spos.x + fwd_x * 1.15 + bench_rx * (side_sign * lat_dist), spos.y, spos.z + fwd_z * 1.15 + bench_rz * (side_sign * lat_dist))
	var clear_pos: Vector3 = occ.snap_point_to_navmesh(clear_raw)
	if Vector2(clear_pos.x - ppos.x, clear_pos.z - ppos.z).length_squared() < 1.25 * 1.25:
		var alt_raw := Vector3(spos.x + fwd_x * 1.15 - bench_rx * (side_sign * lat_dist), spos.y, spos.z + fwd_z * 1.15 - bench_rz * (side_sign * lat_dist))
		var alt_pos: Vector3 = occ.snap_point_to_navmesh(alt_raw)
		if Vector2(alt_pos.x - ppos.x, alt_pos.z - ppos.z).length_squared() > Vector2(clear_pos.x - ppos.x, clear_pos.z - ppos.z).length_squared():
			clear_pos = alt_pos
	var bark: String = ""
	if allow_bark:
		if occ.faction_group == "commander_family":
			bark = _pick_from_pool(BARK_SEAT_YIELD_FAMILY_WIFE if occ.npc_id == "fam_wife" else BARK_SEAT_YIELD_FAMILY_KIDS, occ._rng_seed)
		else:
			bark = _pick_from_pool(BARK_SEAT_YIELD_MIL if occ.is_military else BARK_SEAT_YIELD_CIV, occ._rng_seed)
	var pose: String = "salute_relax" if occ.is_military else ("wife_greet_warm" if occ.npc_id == "fam_wife" else "wave")
	occ.apply_brain_reflex("seat_yield", 55, 2.8, clear_pos, ppos, sanitize_animation_name(pose), bark, 0.0, "" if occ.is_military else "none")
	occ.set_gaze_override(ppos + Vector3(0.0, 1.56, 0.0), 2.8, 56)


func _find_best_shared_bench(npc_idx: int, npc: IslandNPC, max_dist: float) -> Vector2i:
	# Returns Vector2i(seat_idx, free_subslot) where the OTHER subslot already holds a compatible partner!
	if _seat_count <= 0:
		return Vector2i(-1, -1)
	var npc_pos: Vector3 = npc.global_position
	var check_player: bool = (_player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos: Vector3 = _player.global_position if check_player else Vector3.ZERO
	var excl_r2: float = UTILITY_BENCH_PLAYER_EXCLUDE_M * UTILITY_BENCH_PLAYER_EXCLUDE_M
	var max_d2: float = max_dist * max_dist

	var best_s: int = -1
	var best_sub: int = -1
	var best_val: float = -1e9

	for s in range(_seat_count):
		var a_occ: IslandNPC = _seat_occ_a[s]
		var b_occ: IslandNPC = _seat_occ_b[s]
		if (a_occ == null and b_occ == null) or (a_occ != null and b_occ != null):
			continue
		var partner: IslandNPC = a_occ if a_occ != null else b_occ
		var free_sub: int = 1 if a_occ != null else 0
		if partner == null or not is_instance_valid(partner) or partner == npc:
			continue
		var sp: Vector3 = _seat_pos[s]
		var dx: float = sp.x - npc_pos.x
		var dz: float = sp.z - npc_pos.z
		var d2: float = dx * dx + dz * dz
		if d2 > max_d2:
			continue
		if check_player:
			var dxp: float = sp.x - ppos.x
			var dzp: float = sp.z - ppos.z
			if dxp * dxp + dzp * dzp < excl_r2:
				continue
		var aff: float = _get_pair_affinity(npc.npc_id, partner.npc_id)
		var same_grp: bool = (npc.faction_group == partner.faction_group or (npc.is_military == partner.is_military))
		if aff < 0.30 and not same_grp:
			continue
		var prox: float = clampf(1.0 - sqrt(d2) / max_dist, 0.0, 1.0)
		var score: float = aff * 0.70 + prox * 0.45 + (0.20 if same_grp else 0.0)
		if score > best_val:
			best_val = score
			best_s = s
			best_sub = free_sub
	return Vector2i(best_s, best_sub)


func _find_best_free_seat(npc_idx: int, npc_pos: Vector3, max_dist: float) -> int:
	if _seat_count <= 0:
		return -1
	var check_player: bool = (_player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos: Vector3 = _player.global_position if check_player else Vector3.ZERO
	var excl_r2: float = UTILITY_BENCH_PLAYER_EXCLUDE_M * UTILITY_BENCH_PLAYER_EXCLUDE_M
	var near_r2: float = UTILITY_BENCH_PLAYER_RESERVE_M * UTILITY_BENCH_PLAYER_RESERVE_M
	var max_d2: float = max_dist * max_dist

	var free_near_player: int = 0
	if check_player:
		for s in range(_seat_count):
			if _seat_occ_a[s] != null or _seat_occ_b[s] != null:
				continue
			var sp: Vector3 = _seat_pos[s]
			var dxp: float = sp.x - ppos.x
			var dzp: float = sp.z - ppos.z
			if dxp * dxp + dzp * dzp <= near_r2:
				free_near_player += 1

	var best_s: int = -1
	var best_score: float = 1e12
	var start_s: int = (npc_idx * 3) % _seat_count
	for off in range(_seat_count):
		var s: int = (start_s + off) % _seat_count
		if _seat_occ_a[s] != null or _seat_occ_b[s] != null:
			continue
		var sp: Vector3 = _seat_pos[s]
		var dx: float = sp.x - npc_pos.x
		var dz: float = sp.z - npc_pos.z
		var d2: float = dx * dx + dz * dz
		if d2 > max_d2:
			continue
		if check_player:
			var dxp: float = sp.x - ppos.x
			var dzp: float = sp.z - ppos.z
			var dp2: float = dxp * dxp + dzp * dzp
			if dp2 < excl_r2:
				continue
			if dp2 <= near_r2 and free_near_player <= 1:
				continue
		var near_occ: int = _query_nearby_indices(Vector2(sp.x, sp.z), 0.90, _query_idx_buf)
		var seat_crowded: bool = false
		for ni in range(near_occ):
			var oi: int = _query_idx_buf[ni]
			if oi != npc_idx:
				seat_crowded = true
				break
		if seat_crowded:
			continue
		var jitter: float = float((npc_idx * 17 + s * 13) % 7) * 4.0
		var score: float = d2 + jitter
		if score < best_score:
			best_score = score
			best_s = s
	return best_s


# ==============================================================================
# V13.0.0 NONLINEAR UTILITY AI 2.0 (12 NPCS/SLICE, 6 NEEDS x 5 TRAITS + MOOD, 0 ALLOC)
# ==============================================================================
static func _curve_pow(x: float, exp_p: float) -> float:
	return pow(clampf(x, 0.0, 1.0), exp_p)


static func _curve_s(x: float, lo: float, hi: float) -> float:
	return smoothstep(lo, hi, clampf(x, 0.0, 1.0))


func _tick_utility_slice() -> void:
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if _npc_count > _slot_cap:
		_ensure_buffers_allocated(_npc_count)

	# CCTV 8-Channel Fix: DO NOT freeze Utility AI when Commander watches outdoor CCTV!
	var cctv_out: bool = _is_cctv_outdoor_active()
	if _is_player_strictly_indoors() and not cctv_out:
		return

	var block_actions: bool = _combat_alert_active or _weather_is_wet or _weather_is_gale or (_storm_stage >= 1 and _storm_stage <= 3)
	if not block_actions and _game_state != null:
		if bool(_game_state.get("cinematic_playing")) or bool(_game_state.get("photo_mode_open")):
			block_actions = true

	var period: String = _cached_time_period
	var is_wknd: bool = _cached_is_weekend
	var is_noon: bool = (period == "noon")
	var is_evening: bool = (period == "evening" or period == "sunset")
	var is_night: bool = (period == "night")
	var is_morning: bool = (period == "dawn" or period == "morning")
	var sm_valid: bool = (_social_memory != null and is_instance_valid(_social_memory))

	var slice_n: int = mini(UTILITY_SLICE_SIZE, _npc_count)
	for _k in range(slice_n):
		var idx: int = _utility_cursor
		_utility_cursor = (_utility_cursor + 1) % _npc_count
		var npc: IslandNPC = _npcs[idx]
		if npc == null or not is_instance_valid(npc):
			continue
		if _is_crew_deployed_or_scrambling(npc):
			continue

		if sm_valid and _npc_profile_synced[idx] == 0:
			_sync_npc_profile_and_traits(idx, npc)

		var dt_slice: float = clampf(_elapsed_t - _npc_last_util_t[idx], 0.0, 0.50)
		_npc_last_util_t[idx] = _elapsed_t
		if _npc_utility_cd[idx] > 0.0:
			_npc_utility_cd[idx] = maxf(0.0, _npc_utility_cd[idx] - dt_slice)

		# Pull external mood boosts (e.g., Commander encourage/promotion) from NPCSocialMemory
		if sm_valid:
			var ext_mood: float = _social_memory.get_mood_energy(npc.npc_id)
			if absf(ext_mood - _npc_last_synced_mood[idx]) > 0.025:
				npc.mood_energy = clampf(ext_mood, 0.15, 1.0)
				_npc_last_synced_mood[idx] = npc.mood_energy

		if not npc.is_physically_outdoors():
			npc.need_rest = maxf(0.08, npc.need_rest - dt_slice * 0.015)
			_npc_need_duty[idx] = maxf(0.08, _npc_need_duty[idx] - dt_slice * 0.010)
			continue

		npc.compute_duty_lock()

		# Satisfy active utility needs smoothly
		var rmode: String = npc.get_reflex_mode()
		if rmode == "utility_seat":
			if npc._reflex_seated:
				npc.need_rest = maxf(0.05, npc.need_rest - dt_slice * 0.036)
				npc.need_refreshment = maxf(0.05, npc.need_refreshment - dt_slice * 0.032)
				if _npc_seat_idx[idx] >= 0 and _npc_seat_idx[idx] < _seat_count and _seat_pair_mode[_npc_seat_idx[idx]] > 0:
					npc.need_social = maxf(0.05, npc.need_social - dt_slice * 0.028)
				npc.mood_energy = minf(1.0, npc.mood_energy + dt_slice * 0.012)
				_sync_mood_to_memory_if_changed(idx, npc, sm_valid)
			continue
		elif rmode == "utility_social" or rmode == "utility_pair":
			npc.need_social = maxf(0.05, npc.need_social - dt_slice * 0.038)
			npc.mood_energy = minf(1.0, npc.mood_energy + dt_slice * 0.010)
			_sync_mood_to_memory_if_changed(idx, npc, sm_valid)
			continue
		elif rmode == "utility_micro":
			npc.need_curiosity = maxf(0.05, npc.need_curiosity - dt_slice * 0.034)
			npc.need_rest = maxf(0.05, npc.need_rest - dt_slice * 0.018)
			_npc_need_duty[idx] = maxf(0.05, _npc_need_duty[idx] - dt_slice * 0.025)
			npc.mood_energy = minf(1.0, npc.mood_energy + dt_slice * 0.008)
			_sync_mood_to_memory_if_changed(idx, npc, sm_valid)
			continue

		if rmode.is_empty():
			_npc_intent_text[idx] = ""

		# Advance 6 scalar needs dynamically by time period, weekend, weather & traits (0 alloc!)
		var rest_rate: float = 0.0062 if (is_noon or is_night) else (0.0036 if is_morning else 0.0046)
		var soc_rate: float = 0.0065 if (is_evening or is_wknd) else 0.0046
		var ref_rate: float = 0.0064 if is_noon else 0.0038
		var cur_rate: float = 0.0056 if (is_evening or is_wknd) else 0.0042
		var duty_rate: float = (0.0058 if npc.is_military else 0.0038) * (0.55 if is_wknd else 1.0)
		if is_night:
			duty_rate *= 0.45

		npc.need_rest = minf(1.0, npc.need_rest + dt_slice * rest_rate)
		npc.need_social = minf(1.0, npc.need_social + dt_slice * soc_rate)
		npc.need_refreshment = minf(1.0, npc.need_refreshment + dt_slice * ref_rate)
		npc.need_curiosity = minf(1.0, npc.need_curiosity + dt_slice * cur_rate)
		_npc_need_duty[idx] = minf(1.0, _npc_need_duty[idx] + dt_slice * duty_rate)

		# Live mood_energy equilibrium influenced by weather, fatigue, weekend & vitality
		var target_mood: float = 0.78 if is_wknd else 0.74
		if _weather_is_wet or _weather_is_gale:
			target_mood -= 0.14
		if npc.need_rest > 0.78:
			target_mood -= 0.12
		if npc.need_social < 0.35:
			target_mood += 0.06
		target_mood = clampf(target_mood + (_npc_trait_vital[idx] - 0.55) * 0.12, 0.25, 0.96)
		npc.mood_energy = lerpf(npc.mood_energy, target_mood, clampf(dt_slice * 0.006, 0.0, 0.10))
		_sync_mood_to_memory_if_changed(idx, npc, sm_valid)

		# Strict Duty Lock & Reflex Guardrails: sentries/operators/busy/alerted NPCs NEVER leave post!
		if block_actions or npc.duty_lock >= 0.5 or npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() >= 35 or npc._reaction_timer > 0.0 or npc._pair_timer > 0.0:
			continue
		if _npc_utility_cd[idx] > 0.0 or _npc_seat_idx[idx] >= 0 or _npc_cluster_id[idx] >= 0 or _npc_pair_id[idx] >= 0:
			continue

		# Read cached 5 personality traits (0 alloc!)
		var t_ext: float = _npc_trait_extro[idx]
		var t_disc: float = _npc_trait_disc[idx]
		var t_cur: float = _npc_trait_curio[idx]
		var t_warm: float = _npc_trait_warm[idx]
		var t_vit: float = _npc_trait_vital[idx]
		var mood: float = npc.mood_energy
		var mood_up: float = 0.78 + mood * 0.38
		var mood_tired: float = 1.25 - mood * 0.45
		var last_cat: int = _npc_last_action_cat[idx]

		# Nonlinear Utility AI 2.0 Scoring across 10 outdoor action candidates!
		# 0. Shared 2-Seat Bench (joining an occupied bench)
		var s0: float = (_curve_s(npc.need_social, 0.25, 0.85) * 0.62 + _curve_pow(maxf(npc.need_rest, npc.need_refreshment), 1.35) * 0.48)
		s0 *= (0.72 + (t_ext * 0.5 + t_warm * 0.5) * 0.56) * mood_up * (1.14 if is_evening or is_wknd else 1.0)
		if npc.is_child:
			s0 *= 0.65

		# 1. Solo Bench (book / tea / coffee / smartphone / relax)
		var s1: float = _curve_pow(maxf(npc.need_rest, npc.need_refreshment), 1.30) * 0.96
		s1 *= (0.76 + (1.0 - t_ext * 0.4 + t_cur * 0.3) * 0.40) * mood_tired * (1.20 if is_noon else 1.0)
		if npc.is_child:
			s1 *= 0.72

		# 2. 3-Voice Social Cluster + Rumor Propagation
		var s2: float = _curve_s(npc.need_social, 0.22, 0.82) * 1.04
		s2 *= (0.70 + t_ext * 0.62) * mood_up * (1.15 if (is_evening or is_wknd) else 1.0)

		# 3. Bilateral Paired Everyday Action (handshake / shoulder pat / vis_1 press photo / family affection)
		var s3: float = (_curve_s(npc.need_social, 0.28, 0.85) * 0.65 + _curve_pow(t_warm, 1.1) * 0.38)
		s3 *= (0.74 + t_warm * 0.52) * mood_up
		if npc.npc_id == "vis_1" or npc.faction_group == "commander_family":
			s3 *= 1.32

		# 4. Seaside, Warships, Sunset, Night Bang Vuong Bloom & Volleyball 3v3 Spectator
		var s4: float = _curve_pow(npc.need_curiosity, 1.25) * 0.96
		s4 *= (0.74 + t_cur * 0.54) * mood_up
		if _cached_sunset_f > 0.35 or (_cached_bloom_f > 0.35 and _cached_hour >= 18.5 and _cached_hour < 22.2) or _prev_vball_active:
			s4 *= 1.28

		# 5. Weekend & Evening Leisure (fishing / guitar circle / kid bounce / morning taichi)
		var s5: float = (_curve_s(npc.need_curiosity, 0.20, 0.85) * 0.50 + _curve_pow(1.0 - npc.need_rest * 0.5, 1.2) * 0.42)
		s5 *= (0.72 + t_vit * 0.56) * mood_up * (1.36 if is_wknd else (1.18 if is_evening or is_morning else 0.78))

		# 6. Military Tactical & Discipline Micro-Checks
		var s6: float = 0.0
		if npc.is_military:
			s6 = _curve_pow(_npc_need_duty[idx], 1.20) * 1.02 * (0.72 + t_disc * 0.60) * (0.75 if is_wknd else 1.10)

		# 7. Civilian Care, Tropical Heat & Island Upkeep Micro-Actions
		var s7: float = 0.0
		if not npc.is_military:
			var upkeep_drive: float = maxf(_npc_need_duty[idx], npc.need_curiosity * 0.85)
			if is_noon or (is_night and npc.need_rest > 0.72):
				upkeep_drive = maxf(upkeep_drive, npc.need_rest)
			s7 = _curve_pow(upkeep_drive, 1.22) * 0.96 * (0.74 + (t_disc * 0.5 + t_cur * 0.5) * 0.50) * (1.22 if is_noon else 1.0)
		elif is_night and npc.need_rest > 0.72:
			s7 = _curve_s(npc.need_rest, 0.68, 0.95) * 0.88 * mood_tired

		# 8. Interact with Phu Quoc Dog Vang (< 5.0m, warmth > 0.55)
		var s8: float = 0.0
		if _cached_dog_pos.is_finite() and _npc_dog_cd[idx] <= 0.0 and t_warm > 0.55:
			var ddx: float = npc.global_position.x - _cached_dog_pos.x
			var ddz: float = npc.global_position.z - _cached_dog_pos.z
			if ddx * ddx + ddz * ddz <= DOG_PET_RADIUS_M * DOG_PET_RADIUS_M:
				s8 = 1.25 * (0.75 + t_warm * 0.45) * mood_up

		# 9. Polite Greeting to Phuong Anh / 2 Kids (< 6.5m; < 8.0m during Family Outing!) or Walk-by Nod Greet
		var s9: float = 0.0
		if _npc_fam_greet_cd[idx] <= 0.0:
			if _is_near_commander_family(idx, npc.global_position):
				if _family_outing_active:
					s9 = 1.46 * (0.78 + t_warm * 0.42) * mood_up
				else:
					s9 = 1.18 * (0.75 + t_warm * 0.40) * mood_up
			elif t_ext > 0.52 and npc.need_social > 0.40:
				s9 = _curve_s(npc.need_social, 0.35, 0.88) * 0.68 * (0.76 + t_warm * 0.44)

		# V15.0.0 Utility AI 2.0 Crowd Synergy during Op #12 (Volleyball/Cultural) & Op #8 (Civic Action) — strictly OUTDOORS!
		if _active_phys_op_id == "op_volleyball_cultural":
			if _cached_hour < 19.5:
				s4 *= 1.48
				s2 *= 1.24
			else:
				s5 *= 1.52
				s2 *= 1.26
		elif _active_phys_op_id == "op_civic_action":
			s2 *= 1.34
			if not npc.is_military:
				s7 *= 1.38

		_cand_scores[0] = s0 + (HYSTERESIS_BONUS if last_cat == 0 else 0.0)
		_cand_scores[1] = s1 + (HYSTERESIS_BONUS if last_cat == 1 else 0.0)
		_cand_scores[2] = s2 + (HYSTERESIS_BONUS if last_cat == 2 else 0.0)
		_cand_scores[3] = s3 + (HYSTERESIS_BONUS if last_cat == 3 else 0.0)
		_cand_scores[4] = s4 + (HYSTERESIS_BONUS if last_cat == 4 else 0.0)
		_cand_scores[5] = s5 + (HYSTERESIS_BONUS if last_cat == 5 else 0.0)
		_cand_scores[6] = s6 + (HYSTERESIS_BONUS if last_cat == 6 else 0.0)
		_cand_scores[7] = s7 + (HYSTERESIS_BONUS if last_cat == 7 else 0.0)
		_cand_scores[8] = s8 + (HYSTERESIS_BONUS if last_cat == 8 else 0.0)
		_cand_scores[9] = s9 + (HYSTERESIS_BONUS if last_cat == 9 else 0.0)

		# Zero-alloc top-3 candidate selection from _cand_scores[0..9]
		var top0: int = -1
		var top1: int = -1
		var top2: int = -1
		var v0: float = 0.48
		var v1: float = 0.44
		var v2: float = 0.40
		for ci in range(NUM_UTILITY_CANDS):
			var sc: float = _cand_scores[ci]
			if sc > v0:
				top2 = top1
				v2 = v1
				top1 = top0
				v1 = v0
				top0 = ci
				v0 = sc
			elif sc > v1:
				top2 = top1
				v2 = v1
				top1 = ci
				v1 = sc
			elif sc > v2:
				top2 = ci
				v2 = sc

		if top0 < 0:
			continue

		var started: bool = _execute_utility_candidate(top0, idx, npc)
		if not started and top1 >= 0:
			started = _execute_utility_candidate(top1, idx, npc)
		if not started and top2 >= 0:
			started = _execute_utility_candidate(top2, idx, npc)

		if not started:
			_npc_utility_cd[idx] = 5.5


func _sync_mood_to_memory_if_changed(idx: int, npc: IslandNPC, sm_valid: bool) -> void:
	if not sm_valid:
		return
	if absf(npc.mood_energy - _npc_last_synced_mood[idx]) >= 0.015:
		_social_memory.set_mood_energy(npc.npc_id, npc.mood_energy)
		_npc_last_synced_mood[idx] = npc.mood_energy


func _execute_utility_candidate(cat: int, idx: int, npc: IslandNPC) -> bool:
	var ok: bool = false
	match cat:
		UtilCat.SEAT_SHARED:
			ok = _try_start_utility_seat_shared(idx, npc)
		UtilCat.SEAT_SOLO:
			ok = _try_start_utility_seat_solo(idx, npc)
		UtilCat.SOCIAL_CLUSTER:
			ok = _try_form_social_cluster(idx)
		UtilCat.PAIRED_ACTION:
			ok = _try_start_paired_everyday_action(idx, npc)
		UtilCat.SPECTACLE_WATCH:
			ok = _try_start_seaside_and_spectacle_watch(idx, npc)
		UtilCat.WEEKEND_LEISURE:
			ok = _try_start_weekend_and_evening_leisure(idx, npc)
		UtilCat.TACTICAL_DUTY:
			ok = _try_start_tactical_military_micro(idx, npc)
		UtilCat.ISLAND_UPKEEP:
			ok = _try_start_civilian_upkeep_micro(idx, npc)
		UtilCat.PET_DOG:
			ok = _try_start_pet_dog_interact(idx, npc)
		UtilCat.FAM_WALK_GREET:
			ok = _try_start_family_or_walk_greet(idx, npc)
	if ok:
		_npc_last_action_cat[idx] = cat
	return ok


# ==============================================================================
# CANDIDATE 0 & 1: 2-SLOT SHARED & SOLO OUTDOOR STONE BENCHES
# ==============================================================================
func _try_start_utility_seat_shared(idx: int, npc: IslandNPC) -> bool:
	if _seat_count <= 0:
		return false
	var pick: Vector2i = _find_best_shared_bench(idx, npc, UTILITY_BENCH_SEARCH_M)
	if pick.x < 0 or pick.y < 0:
		return false
	var seat_idx: int = pick.x
	var subslot: int = pick.y
	var slot_pos: Vector3 = _compute_bench_subslot_pos(seat_idx, subslot)
	var look_pt: Vector3 = _compute_bench_look_pt(seat_idx, subslot, true)
	var sh: float = _seat_height[seat_idx]

	var partner_sub: int = 1 - subslot
	var partner: IslandNPC = _seat_occ_a[seat_idx] if partner_sub == 0 else _seat_occ_b[seat_idx]
	var any_child: bool = npc.is_child or (partner != null and is_instance_valid(partner) and partner.is_child)
	var want_tea: bool = (not any_child) and (npc.need_refreshment >= 0.45 or ((npc._rng_seed + int(_elapsed_t)) % 3) == 0)
	var init_pose: String = "drink_tea" if want_tea else "sit_talk"
	var prop: String = "tea_cup" if want_tea else "none"
	var want_pose: String = "sit_talk" if any_child else ("pour_tea_seated" if want_tea else ("play_chess_seated" if ((npc._rng_seed % 2) == 0) else "sit_talk"))

	var walk_dist: float = Vector2(slot_pos.x - npc.global_position.x, slot_pos.z - npc.global_position.z).length()
	var dwell_sec: float = 18.0 + float((npc._rng_seed * 7 + int(_elapsed_t)) % 12)
	var total_dur: float = dwell_sec + walk_dist * 0.52 + 2.5
	var delay: float = _human_delay(npc._rng_seed, 12) * 0.45
	if npc.apply_brain_reflex("utility_seat", 40, total_dur, slot_pos, look_pt, init_pose, "", delay, prop, sh):
		if subslot == 0:
			_seat_occ_a[seat_idx] = npc
			_seat_occ_a_i[seat_idx] = idx
		else:
			_seat_occ_b[seat_idx] = npc
			_seat_occ_b_i[seat_idx] = idx
		_npc_seat_idx[idx] = seat_idx
		_npc_seat_subslot[idx] = subslot
		_npc_seat_want_pose[idx] = want_pose
		_npc_utility_cd[idx] = total_dur + 12.0 + float(npc._rng_seed % 10)
		_npc_intent_text[idx] = "Đang ngồi trò chuyện thư giãn trên ghế đá" if any_child else ("Đang rủ đồng đội uống trà trên ghế đá" if want_tea else "Đang ngồi chơi cờ trò chuyện trên ghế đá")
		# Extend partner's remaining timer slightly so the pair enjoys a full shared moment!
		if partner != null and is_instance_valid(partner) and partner.get_reflex_mode() == "utility_seat":
			partner._reflex_timer = maxf(partner._reflex_timer, 14.0)
		return true
	return false


func _try_start_utility_seat_solo(idx: int, npc: IslandNPC) -> bool:
	if _seat_count <= 0:
		return false
	var seat_idx: int = _find_best_free_seat(idx, npc.global_position, UTILITY_BENCH_SEARCH_M)
	if seat_idx < 0:
		return false

	var subslot: int = (npc._rng_seed & 1)
	var slot_pos: Vector3 = _compute_bench_subslot_pos(seat_idx, subslot)
	var look_pt: Vector3 = _compute_bench_look_pt(seat_idx, subslot, false)
	var sh: float = _seat_height[seat_idx]

	var pose: String = "sit_chair"
	var prop: String = "none"
	var want_pose: String = ""
	var intent: String = "Đang ngồi nghỉ chân trên ghế đá"
	var is_monk: bool = (npc.body_type == "monk_elder")
	var roll: int = absi(npc._rng_seed + int(_elapsed_t * 0.5)) % 5

	if npc.is_child:
		pose = "sit_talk" if (roll % 2 == 0) else "sit_chair"
		intent = "Đang ngồi hóng gió nghỉ chân"
	elif is_monk:
		pose = "drink_tea" if npc.need_refreshment >= npc.need_rest else "read_book_2hand"
		prop = "tea_cup" if pose == "drink_tea" else "open_book"
		intent = "Đang thưởng trà tĩnh tâm trên ghế đá" if pose == "drink_tea" else "Đang đọc kinh sách trên ghế đá"
	elif roll == 0 or (_npc_trait_curio[idx] > 0.65 and roll <= 1):
		pose = "read_book_2hand"
		prop = "open_book"
		intent = "Đang đọc sách trên ghế đá"
	elif npc.need_refreshment >= npc.need_rest or roll == 1:
		pose = "drink_tea"
		prop = "tea_cup" if (npc._rng_seed % 2 == 0) else "coffee_cup"
		intent = "Đang uống trà nghỉ chân trên ghế đá" if prop == "tea_cup" else "Đang thưởng thức cà phê trên ghế đá"
	elif roll == 2:
		pose = "check_phone"
		prop = "smartphone"
		intent = "Đang nhắn tin về đất liền trên ghế đá"
	else:
		pose = "sit_chair"
		want_pose = "sit_idle_relaxed"
		prop = "none"
		intent = "Đang hóng gió biển nghỉ chân trên ghế đá"

	var walk_dist: float = Vector2(slot_pos.x - npc.global_position.x, slot_pos.z - npc.global_position.z).length()
	var dwell_sec: float = 16.0 + float((npc._rng_seed * 7 + int(_elapsed_t)) % 13)
	var total_dur: float = dwell_sec + walk_dist * 0.52 + 2.5
	var delay: float = _human_delay(npc._rng_seed, 12) * 0.5
	if npc.apply_brain_reflex("utility_seat", 40, total_dur, slot_pos, look_pt, pose, "", delay, prop, sh):
		if subslot == 0:
			_seat_occ_a[seat_idx] = npc
			_seat_occ_a_i[seat_idx] = idx
		else:
			_seat_occ_b[seat_idx] = npc
			_seat_occ_b_i[seat_idx] = idx
		_npc_seat_idx[idx] = seat_idx
		_npc_seat_subslot[idx] = subslot
		_npc_seat_want_pose[idx] = want_pose
		_npc_utility_cd[idx] = total_dur + 12.0 + float(npc._rng_seed % 10)
		_npc_intent_text[idx] = intent
		return true
	return false


# ==============================================================================
# CANDIDATE 3: BILATERAL PAIRED EVERYDAY ACTIONS (MAX_PAIRS = 6, ZERO ALLOC)
# ==============================================================================
func _try_start_paired_everyday_action(idx: int, npc: IslandNPC) -> bool:
	var npos: Vector3 = npc.global_position
	var found: int = _query_nearby_indices(Vector2(npos.x, npos.z), 10.0, _query_idx_buf)
	if found < 2:
		return false

	# Priority A: Commander Family autonomous warm moments (fam_wife <-> fam_son / fam_daughter)
	if npc.npc_id == "fam_wife" or npc.npc_id == "fam_son" or npc.npc_id == "fam_daughter":
		var target_i: int = -1
		if npc.npc_id == "fam_wife":
			target_i = _find_free_pair_partner_among(idx, _fam_son_idx, _fam_daughter_idx, npos, 10.0)
			if target_i >= 0:
				return _start_bilateral_pair(
					idx,
					target_i,
					PairKind.FAMILY_LOVE,
					_pick_from_pool(BARK_PAIR_FAM_WIFE, npc._rng_seed),
					_pick_from_pool(BARK_PAIR_FAM_KID, _npcs[target_i]._rng_seed),
					43
				)
		elif _fam_wife_idx >= 0:
			target_i = _find_free_pair_partner_among(idx, _fam_wife_idx, -1, npos, 10.0)
			if target_i >= 0:
				return _start_bilateral_pair(
					target_i,
					idx,
					PairKind.FAMILY_LOVE,
					_pick_from_pool(BARK_PAIR_FAM_WIFE, _npcs[target_i]._rng_seed),
					_pick_from_pool(BARK_PAIR_FAM_KID, npc._rng_seed),
					43
				)

	# Priority B: Journalist vis_1 photographing a nearby civilian / visitor / off-duty soldier
	if npc.npc_id == "vis_1":
		var subj_idx: int = _find_best_pair_partner(idx, npc, found, false, true)
		if subj_idx >= 0:
			return _start_bilateral_pair(
				idx,
				subj_idx,
				PairKind.PRESS_PHOTO,
				_pick_from_pool(BARK_PAIR_PRESS_1, npc._rng_seed),
				_pick_from_pool(BARK_PAIR_PRESS_2, _npcs[subj_idx]._rng_seed),
				42
			)

	# Priority C: Military <-> Military shift handshake or buddy shoulder pat
	if npc.is_military:
		var mil_b: int = _find_best_pair_partner(idx, npc, found, true, false)
		if mil_b >= 0:
			var do_handshake: bool = ((npc._rng_seed + int(_elapsed_t)) % 2 == 0)
			var pkind: int = PairKind.MIL_HANDSHAKE if do_handshake else PairKind.MIL_SHOULDER_PAT
			var l1: String = _pick_from_pool(BARK_PAIR_HANDSHAKE_1 if do_handshake else BARK_PAIR_PAT_1, npc._rng_seed)
			var l2: String = _pick_from_pool(BARK_PAIR_HANDSHAKE_2 if do_handshake else BARK_PAIR_PAT_2, _npcs[mil_b]._rng_seed)
			return _start_bilateral_pair(idx, mil_b, pkind, l1, l2, 42)
	return false


func _find_free_pair_partner_among(self_idx: int, cand_a: int, cand_b: int, origin: Vector3, max_r: float) -> int:
	var r2: float = max_r * max_r
	var best_i: int = -1
	var best_d2: float = r2
	for pass_k in range(2):
		var ci: int = cand_a if pass_k == 0 else cand_b
		if ci < 0 or ci == self_idx or ci >= _npc_count:
			continue
		if _npc_pair_id[ci] >= 0 or _npc_cluster_id[ci] >= 0 or _npc_seat_idx[ci] >= 0:
			continue
		var other: IslandNPC = _npcs[ci]
		if other == null or not is_instance_valid(other) or not other.is_physically_outdoors() or other.is_busy_locked():
			continue
		if other.compute_duty_lock() >= 0.5 or other.get_reflex_priority() >= 38:
			continue
		var d2: float = other.global_position.distance_squared_to(origin)
		if d2 < best_d2:
			best_d2 = d2
			best_i = ci
	return best_i


func _find_best_pair_partner(self_idx: int, npc: IslandNPC, found: int, require_mil: bool, allow_any_photo: bool) -> int:
	var npos: Vector3 = npc.global_position
	var best_i: int = -1
	var best_sc: float = -1.0
	for fi in range(found):
		var oi: int = _query_idx_buf[fi]
		if oi == self_idx or oi < 0 or oi >= _npc_count:
			continue
		if _npc_pair_id[oi] >= 0 or _npc_cluster_id[oi] >= 0 or _npc_seat_idx[oi] >= 0 or _npc_utility_cd[oi] > 0.0:
			continue
		var other: IslandNPC = _npcs[oi]
		if other == null or not is_instance_valid(other) or _is_crew_deployed_or_scrambling(other) or not other.is_physically_outdoors():
			continue
		if absf(other.global_position.y - npos.y) > 1.6:
			continue
		if other.compute_duty_lock() >= 0.5 or other.is_busy_locked() or other.get_reflex_priority() >= 35:
			continue
		if require_mil and not other.is_military:
			continue
		if not allow_any_photo and other.is_child:
			continue
		var d2: float = other.global_position.distance_squared_to(npos)
		if d2 < 0.70 * 0.70 or d2 > 9.5 * 9.5:
			continue
		var aff: float = _get_pair_affinity(npc.npc_id, other.npc_id)
		var sc: float = aff * 0.70 + other.need_social * 0.40 + (1.0 - sqrt(d2) / 9.5) * 0.30
		if sc > best_sc:
			best_sc = sc
			best_i = oi
	return best_i


func _start_bilateral_pair(idx_a: int, idx_b: int, kind: int, line1: String, line2: String, prio: int) -> bool:
	var pid: int = -1
	for p in range(MAX_PAIRS):
		if _pair_active[p] == 0:
			pid = p
			break
	if pid < 0:
		return false
	if idx_a < 0 or idx_a >= _npc_count or idx_b < 0 or idx_b >= _npc_count or idx_a == idx_b:
		return false
	var npc_a: IslandNPC = _npcs[idx_a]
	var npc_b: IslandNPC = _npcs[idx_b]
	if npc_a == null or npc_b == null or not is_instance_valid(npc_a) or not is_instance_valid(npc_b):
		return false

	var pos_a: Vector3 = npc_a.global_position
	var pos_b: Vector3 = npc_b.global_position
	var mid: Vector3 = _nudge_clear_of_roads((pos_a + pos_b) * 0.5)
	if kind == PairKind.PROMO_CONGRATS:
		mid = _nudge_clear_of_roads(pos_b)
	mid = npc_a.snap_point_to_navmesh(mid)
	if mid.y < 2.22 or not _is_clear_of_roads(mid):
		return false

	var dir: Vector3 = pos_b - pos_a
	dir.y = 0.0
	if dir.length_squared() < 0.01:
		dir = Vector3(1.0, 0.0, 0.0)
	else:
		dir = dir.normalized()

	var half_sep: float = 0.45
	if kind == PairKind.PRESS_PHOTO:
		half_sep = 1.22
	elif kind == PairKind.MIL_SHOULDER_PAT:
		half_sep = 0.38
	elif kind == PairKind.FAMILY_LOVE:
		half_sep = 0.42
	var spot_a: Vector3 = npc_a.snap_point_to_navmesh(mid - dir * half_sep)
	var spot_b: Vector3 = npc_b.snap_point_to_navmesh(mid + dir * half_sep)

	var ok_a: bool = npc_a.apply_brain_reflex("utility_pair", prio, 14.0, spot_a, spot_b, "stand", "", 0.08, "none")
	var ok_b: bool = npc_b.apply_brain_reflex("utility_pair", prio, 14.0, spot_b, spot_a, "stand", "", 0.12, "none")
	if not (ok_a and ok_b):
		if npc_a.get_reflex_mode() == "utility_pair":
			npc_a.clear_brain_reflex("utility_pair")
		if npc_b.get_reflex_mode() == "utility_pair":
			npc_b.clear_brain_reflex("utility_pair")
		return false

	_pair_active[pid] = 1
	_pair_kind[pid] = kind
	_pair_a[pid] = idx_a
	_pair_b[pid] = idx_b
	_pair_timer[pid] = 0.0
	_pair_spoken[pid] = 0
	_pair_pos_a[pid] = spot_a
	_pair_pos_b[pid] = spot_b
	_pair_line1[pid] = line1
	_pair_line2[pid] = line2
	_npc_pair_id[idx_a] = pid
	_npc_pair_id[idx_b] = pid
	_npc_utility_cd[idx_a] = 24.0
	_npc_utility_cd[idx_b] = 24.0

	match kind:
		PairKind.MIL_HANDSHAKE:
			_npc_intent_text[idx_a] = "Đang bắt tay động viên đồng đội"
			_npc_intent_text[idx_b] = "Đang bắt tay động viên đồng đội"
		PairKind.MIL_SHOULDER_PAT:
			_npc_intent_text[idx_a] = "Đang vỗ vai động viên đồng đội"
			_npc_intent_text[idx_b] = "Đang trò chuyện cùng đồng đội"
		PairKind.PRESS_PHOTO:
			_npc_intent_text[idx_a] = "Đang tác nghiệp chụp ảnh trên đảo"
			_npc_intent_text[idx_b] = "Đang chụp ảnh kỷ niệm Trường Sa"
		PairKind.FAMILY_LOVE:
			_npc_intent_text[idx_a] = "Đang âu yếm trò chuyện cùng con"
			_npc_intent_text[idx_b] = "Đang quây quần bên mẹ Phương Anh"
		PairKind.PROMO_CONGRATS:
			_npc_intent_text[idx_a] = "Đang chúc mừng đồng chí thăng quân hàm"
			_npc_intent_text[idx_b] = "Đang nhận lời chúc mừng thăng quân hàm"
	return true


func _tick_paired_actions(step_dt: float) -> void:
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_cinematic_playing() and not _is_title_screen_open()
	for pid in range(MAX_PAIRS):
		var st: int = _pair_active[pid]
		if st == 0:
			continue
		var ia: int = _pair_a[pid]
		var ib: int = _pair_b[pid]
		if ia < 0 or ia >= _npc_count or ib < 0 or ib >= _npc_count:
			_dissolve_pair(pid, false)
			continue
		var npc_a: IslandNPC = _npcs[ia]
		var npc_b: IslandNPC = _npcs[ib]
		if npc_a == null or npc_b == null or not is_instance_valid(npc_a) or not is_instance_valid(npc_b):
			_dissolve_pair(pid, false)
			continue
		if _is_crew_deployed_or_scrambling(npc_a) or _is_crew_deployed_or_scrambling(npc_b):
			_dissolve_pair(pid, false)
			continue
		if npc_a.get_reflex_mode() != "utility_pair" or npc_b.get_reflex_mode() != "utility_pair":
			_dissolve_pair(pid, false)
			continue

		_pair_timer[pid] += step_dt
		var kind: int = _pair_kind[pid]

		if st == 1:
			var sp_a: Vector3 = _pair_pos_a[pid]
			var sp_b: Vector3 = _pair_pos_b[pid]
			var is_contact_pair: bool = (kind == PairKind.MIL_HANDSHAKE or kind == PairKind.MIL_SHOULDER_PAT or kind == PairKind.PROMO_CONGRATS)
			var tol: float = 0.18 if is_contact_pair else 0.42
			var tol_sq: float = tol * tol
			var da_x: float = sp_a.x - npc_a.global_position.x
			var da_z: float = sp_a.z - npc_a.global_position.z
			var da_sq: float = da_x * da_x + da_z * da_z
			var db_x: float = sp_b.x - npc_b.global_position.x
			var db_z: float = sp_b.z - npc_b.global_position.z
			var db_sq: float = db_x * db_x + db_z * db_z
			if is_contact_pair:
				if npc_a._reflex_arrived and da_sq > tol_sq and da_sq <= 1.25 * 1.25:
					var da_len: float = sqrt(da_sq)
					var step_a: float = minf(da_len, 2.2 * step_dt)
					var next_a := Vector3(npc_a.global_position.x + (da_x / da_len) * step_a, sp_a.y, npc_a.global_position.z + (da_z / da_len) * step_a)
					npc_a.global_position = npc_a.snap_point_to_navmesh(next_a)
					npc_a.rotation.y = atan2(-da_x, -da_z)
					da_x = sp_a.x - npc_a.global_position.x
					da_z = sp_a.z - npc_a.global_position.z
					da_sq = da_x * da_x + da_z * da_z
				if npc_b._reflex_arrived and db_sq > tol_sq and db_sq <= 1.25 * 1.25:
					var db_len: float = sqrt(db_sq)
					var step_b: float = minf(db_len, 2.2 * step_dt)
					var next_b := Vector3(npc_b.global_position.x + (db_x / db_len) * step_b, sp_b.y, npc_b.global_position.z + (db_z / db_len) * step_b)
					npc_b.global_position = npc_b.snap_point_to_navmesh(next_b)
					npc_b.rotation.y = atan2(-db_x, -db_z)
					db_x = sp_b.x - npc_b.global_position.x
					db_z = sp_b.z - npc_b.global_position.z
					db_sq = db_x * db_x + db_z * db_z
			var arr_a: bool = (da_sq <= tol_sq) if is_contact_pair else (npc_a._reflex_arrived or da_sq <= tol_sq)
			var arr_b: bool = (db_sq <= tol_sq) if is_contact_pair else (npc_b._reflex_arrived or db_sq <= tol_sq)
			if arr_a and arr_b:
				npc_a._reflex_arrived = true
				npc_b._reflex_arrived = true
				npc_a.velocity = Vector3.ZERO
				npc_b.velocity = Vector3.ZERO
				_pair_active[pid] = 2
				_pair_timer[pid] = 0.0
				_pair_spoken[pid] = 0
				var pose_a: String = "handshake_giver"
				var pose_b: String = "handshake_receiver"
				var prop_a: String = "none"
				match kind:
					PairKind.MIL_SHOULDER_PAT:
						pose_a = "shoulder_pat_buddy"
						pose_b = "salute_relax"
					PairKind.PRESS_PHOTO:
						pose_a = "press_camera_shoot"
						pose_b = "salute_relax" if npc_b.is_military else "photo_pose"
						prop_a = "camera_dslr"
					PairKind.FAMILY_LOVE:
						var do_hug: bool = ((int(_elapsed_t) + npc_b._rng_seed) % 2 == 0)
						if do_hug:
							pose_a = "hug_kid_giver"
							pose_b = "hug_kid_receiver"
						else:
							pose_a = "pat_head_son" if npc_b.npc_id == "fam_son" else "pat_head_daughter"
							pose_b = "pat_head_receive"
				var prio_p: int = 75 if kind == PairKind.PROMO_CONGRATS else 43
				var a_eye: Vector3 = _npc_eye_pos(npc_a)
				var b_eye: Vector3 = _npc_eye_pos(npc_b)
				npc_a.apply_brain_reflex("utility_pair", prio_p, 6.8, Vector3.INF, b_eye, sanitize_animation_name(pose_a), "", 0.0, prop_a)
				npc_b.apply_brain_reflex("utility_pair", prio_p, 6.8, Vector3.INF, a_eye, sanitize_animation_name(pose_b), "", 0.0, "none")
				npc_a.set_gaze_override(b_eye, 6.4, prio_p + 1)
				npc_b.set_gaze_override(a_eye, 6.4, prio_p + 1)
				if allow_barks and not _pair_line1[pid].is_empty() and npc_a.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					npc_a.show_speech_bubble(_pair_line1[pid], 3.2)
				_pair_spoken[pid] = 1
			elif _pair_timer[pid] >= 8.5:
				_dissolve_pair(pid, false)
		elif st == 2:
			if _pair_spoken[pid] == 1 and _pair_timer[pid] >= 3.0:
				_pair_spoken[pid] = 2
				if allow_barks and not _pair_line2[pid].is_empty() and npc_b.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					npc_b.show_speech_bubble(_pair_line2[pid], 3.2)
			if _pair_timer[pid] >= 6.4:
				_dissolve_pair(pid, true)


func _dissolve_pair(pid: int, completed: bool) -> void:
	if pid < 0 or pid >= MAX_PAIRS or _pair_active[pid] == 0:
		return
	var ia: int = _pair_a[pid]
	var ib: int = _pair_b[pid]
	var npc_a: IslandNPC = _npcs[ia] if (ia >= 0 and ia < _npc_count) else null
	var npc_b: IslandNPC = _npcs[ib] if (ib >= 0 and ib < _npc_count) else null
	if completed and npc_a != null and npc_b != null and is_instance_valid(npc_a) and is_instance_valid(npc_b):
		_record_pair_interaction_safe(npc_a.npc_id, npc_b.npc_id, 0.06)
		npc_a.need_social = maxf(0.05, npc_a.need_social - 0.45)
		npc_b.need_social = maxf(0.05, npc_b.need_social - 0.45)
		npc_a.mood_energy = minf(1.0, npc_a.mood_energy + 0.07)
		npc_b.mood_energy = minf(1.0, npc_b.mood_energy + 0.07)
		if _social_memory != null and is_instance_valid(_social_memory):
			_social_memory.set_mood_energy(npc_a.npc_id, npc_a.mood_energy)
			_social_memory.set_mood_energy(npc_b.npc_id, npc_b.mood_energy)
			if ia >= 0 and ia < _slot_cap:
				_npc_last_synced_mood[ia] = npc_a.mood_energy
			if ib >= 0 and ib < _slot_cap:
				_npc_last_synced_mood[ib] = npc_b.mood_energy
	if ia >= 0 and ia < _slot_cap:
		if _npc_pair_id[ia] == pid:
			_npc_pair_id[ia] = -1
		_npc_intent_text[ia] = ""
	if ib >= 0 and ib < _slot_cap:
		if _npc_pair_id[ib] == pid:
			_npc_pair_id[ib] = -1
		_npc_intent_text[ib] = ""
	if npc_a != null and is_instance_valid(npc_a) and npc_a.get_reflex_mode() == "utility_pair":
		npc_a.clear_brain_reflex("utility_pair")
	if npc_b != null and is_instance_valid(npc_b) and npc_b.get_reflex_mode() == "utility_pair":
		npc_b.clear_brain_reflex("utility_pair")
	_pair_active[pid] = 0
	_pair_kind[pid] = PairKind.NONE
	_pair_a[pid] = -1
	_pair_b[pid] = -1
	_pair_timer[pid] = 0.0
	_pair_spoken[pid] = 0


# ==============================================================================
# CANDIDATE 4: SEA, WARSHIPS, SUNSET, NIGHT BANG VUONG & VOLLEYBALL SPECTATOR
# ==============================================================================
func _try_start_seaside_and_spectacle_watch(idx: int, npc: IslandNPC) -> bool:
	var npos: Vector3 = npc.global_position
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open() and not _is_cinematic_playing()

	# 4a. Night Bang Vuong Flower Admiring (18:30-22:00 when bang_vuong_bloom > 0.35!)
	if _cached_bloom_f > 0.35 and _cached_hour >= 18.5 and _cached_hour < 22.2 and not npc.is_child:
		var best_bi: int = -1
		var best_bd2: float = 44.0 * 44.0
		for bi in range(BANG_VUONG_LOOK_SPOTS.size()):
			var tp: Vector3 = BANG_VUONG_LOOK_SPOTS[bi]
			var dx: float = tp.x - npos.x
			var dz: float = tp.z - npos.z
			var d2: float = dx * dx + dz * dz
			if d2 < best_bd2:
				best_bd2 = d2
				best_bi = bi
		if best_bi >= 0:
			var tree_p: Vector3 = BANG_VUONG_LOOK_SPOTS[best_bi]
			var ang: float = float((npc._rng_seed * 41) % 360) * (PI / 180.0)
			var stand_raw := Vector3(tree_p.x + cos(ang) * 2.55, tree_p.y, tree_p.z + sin(ang) * 2.55)
			var stand_p: Vector3 = npc.snap_point_to_navmesh(stand_raw)
			var look_fl: Vector3 = tree_p + Vector3(0.0, 2.35, 0.0)
			var wd: float = Vector2(stand_p.x - npos.x, stand_p.z - npos.z).length()
			var dur_bv: float = 9.5 + float(npc._rng_seed % 5) + wd * 0.50
			var bark_bv: String = ""
			if allow_barks and (npc._rng_seed % 3 == 0) and stand_p.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
				bark_bv = _pick_from_pool(BARK_BANG_VUONG, npc._rng_seed)
			if npc.apply_brain_reflex("utility_micro", 38, dur_bv, stand_p, look_fl, "admire_flower_night", bark_bv, _human_delay(npc._rng_seed, 28) * 0.5, "none"):
				npc.set_gaze_override(look_fl, dur_bv, 39)
				_record_npc_memory(npc, "bang_vuong_bloom", "Hoa Bàng Vuông nở đêm Trường Sa", 0.06)
				_npc_utility_cd[idx] = dur_bv + 18.0
				_npc_intent_text[idx] = "Đang thưởng hương hoa Bàng Vuông nở đêm"
				return true

	# 4b. Volleyball 3v3 Active Match Spectator (attracts nearby free outdoor NPCs to cheer_clap!)
	if _prev_vball_active or (_active_phys_op_id == "op_volleyball_cultural" and _cached_hour < 19.5):
		var d_vb_sq: float = Vector2(npos.x - VBALL_COURT_CENTER.x, npos.z - VBALL_COURT_CENTER.z).length_squared()
		var vb_max_r: float = 95.0 if _active_phys_op_id == "op_volleyball_cultural" else 75.0
		if d_vb_sq <= vb_max_r * vb_max_r:
			var spot_v: Vector3 = _pick_spread_watch_spot(VBALL_SPECTATOR_SPOTS, idx, npc)
			var look_vb: Vector3 = VBALL_COURT_CENTER + Vector3(0.0, 1.8, 0.0)
			var wd_v: float = Vector2(spot_v.x - npos.x, spot_v.z - npos.z).length()
			var dur_v: float = 12.0 + float(npc._rng_seed % 6) + wd_v * 0.50
			var bark_v: String = ""
			if allow_barks and (npc._rng_seed % 3 == 0) and spot_v.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
				bark_v = _pick_from_pool(BARK_VBALL_CHEER, npc._rng_seed)
			if npc.apply_brain_reflex("utility_micro", 38, dur_v, spot_v, look_vb, "cheer_clap", bark_v, _human_delay(npc._rng_seed, 29) * 0.5, "none"):
				npc.set_gaze_override(look_vb, dur_v, 39)
				_npc_utility_cd[idx] = dur_v + 14.0
				_npc_intent_text[idx] = "Đang cổ vũ trận bóng chuyền 3v3"
				return true

	# 4c. Watch HQ-571 at Mainland Port (horizontal gaze + stand/arms_crossed_brief/binocular_sweep - NEVER watch_sky!)
	if _is_hq571_near_port():
		var d_port_sq: float = Vector2(npos.x - MAINLAND_PORT_CENTER.x, npos.z - MAINLAND_PORT_CENTER.z).length_squared()
		if d_port_sq <= UTILITY_WATCH_ACTIVITY_M * UTILITY_WATCH_ACTIVITY_M:
			var spot_p: Vector3 = _pick_spread_watch_spot(PORT_WATCH_SPOTS, idx, npc)
			var ship_xz: Vector2 = _get_hq571_pos_xz()
			var look_ship := Vector3(ship_xz.x, 4.2, ship_xz.y)
			var w_dist_p: float = Vector2(spot_p.x - npos.x, spot_p.z - npos.z).length()
			var dur_p: float = 10.5 + float(npc._rng_seed % 5) + w_dist_p * 0.50
			var sp_pose: String = "binocular_sweep" if (npc.is_military and (npc._rng_seed % 2 == 0)) else ("arms_crossed_brief" if npc.is_military else "stand")
			var sp_prop: String = "binoculars" if sp_pose == "binocular_sweep" else "none"
			if npc.apply_brain_reflex("utility_micro", 36, dur_p, spot_p, look_ship, sp_pose, "", _human_delay(npc._rng_seed, 14) * 0.5, sp_prop):
				npc.set_gaze_override(look_ship, dur_p, 38)
				_npc_utility_cd[idx] = dur_p + 14.0
				_npc_intent_text[idx] = "Đang ngắm tàu vận tải HQ-571 tại cầu cảng"
				return true

	# 4d. Watch C-295M at Stand 1 from Airport Terminal Forecourt (strictly Z >= -260!)
	if _is_c295_at_stand1():
		var d_air_sq: float = Vector2(npos.x - C295_STAND1_LOOK.x, npos.z - C295_STAND1_LOOK.z).length_squared()
		if d_air_sq <= UTILITY_WATCH_ACTIVITY_M * UTILITY_WATCH_ACTIVITY_M:
			var spot_a: Vector3 = _pick_spread_watch_spot(AIRFIELD_WATCH_SPOTS, idx, npc)
			var w_dist_a: float = Vector2(spot_a.x - npos.x, spot_a.z - npos.z).length()
			var dur_a: float = 10.5 + float(npc._rng_seed % 5) + w_dist_a * 0.50
			var air_pose: String = "arms_crossed_brief" if npc.is_military else "stand"
			if npc.apply_brain_reflex("utility_micro", 36, dur_a, spot_a, C295_STAND1_LOOK, air_pose, "", _human_delay(npc._rng_seed, 15) * 0.5, "none"):
				npc.set_gaze_override(C295_STAND1_LOOK, dur_a, 38)
				_npc_utility_cd[idx] = dur_a + 14.0
				_npc_intent_text[idx] = "Đang quan sát máy bay C-295M tại sân đỗ"
				return true

	# 4e. Admire Sea / Warships / Golden Sunset from expanded seawall, Pier 3 & HQ-179 Pier lookouts
	var best_li: int = -1
	var best_d2: float = UTILITY_SEAWALL_SEARCH_M * UTILITY_SEAWALL_SEARCH_M
	var check_p: bool = (_player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos: Vector3 = _player.global_position if check_p else Vector3.ZERO
	for li in range(SEAWALL_LOOKOUTS.size()):
		var lp: Vector3 = SEAWALL_LOOKOUTS[li]
		var dx: float = lp.x - npos.x
		var dz: float = lp.z - npos.z
		var d2: float = dx * dx + dz * dz
		if d2 > best_d2:
			continue
		if check_p:
			var dpx: float = lp.x - ppos.x
			var dpz: float = lp.z - ppos.z
			if dpx * dpx + dpz * dpz < 2.6 * 2.6:
				continue
		best_d2 = d2
		best_li = li
	if best_li >= 0:
		var lpos: Vector3 = SEAWALL_LOOKOUTS[best_li]
		var ldir: Vector3 = SEAWALL_LOOK_DIRS[best_li]
		var lat_off: float = (float(npc._rng_seed % 5) - 2.0) * 0.65
		var target_sea: Vector3 = npc.snap_point_to_navmesh(Vector3(lpos.x - ldir.z * lat_off, lpos.y, lpos.z + ldir.x * lat_off))
		# Eye-level / ship-level horizontal gaze (NEVER watch_sky for low ships or horizon!)
		var look_sea: Vector3 = target_sea + ldir * 32.0 + Vector3(0.0, 1.8, 0.0)
		var walk_d: float = sqrt(best_d2)
		var dur_sea: float = 9.5 + float(npc._rng_seed % 5) + walk_d * 0.50
		var sea_pose: String = "stand"
		var sea_prop: String = "none"
		if npc.is_military and (npc._rng_seed % 2 == 0):
			sea_pose = "binocular_sweep"
			sea_prop = "binoculars"
		elif npc.is_military:
			sea_pose = "arms_crossed_brief"
		elif (npc._rng_seed % 2) == 1:
			sea_pose = "stretch_relax"
		var is_sunset: bool = (_cached_sunset_f > 0.35)
		var bark_s: String = ""
		if is_sunset and allow_barks and (npc._rng_seed % 4 == 0) and target_sea.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
			bark_s = _pick_from_pool(BARK_SUNSET, npc._rng_seed)
		if npc.apply_brain_reflex("utility_micro", 36, dur_sea, target_sea, look_sea, sanitize_animation_name(sea_pose), bark_s, _human_delay(npc._rng_seed, 16) * 0.5, sea_prop, 0.0):
			npc.set_gaze_override(look_sea, dur_sea, 38)
			_npc_utility_cd[idx] = dur_sea + 14.0
			if is_sunset:
				_record_npc_memory(npc, "sunset_golden", "Hoàng hôn rực rỡ trên bờ kè Trường Sa", 0.07)
				_npc_intent_text[idx] = "Đang ngắm hoàng hôn trên bờ kè"
			elif best_li >= 10:
				_npc_intent_text[idx] = "Đang ngắm tàu chiến tại quân cảng"
			else:
				_npc_intent_text[idx] = "Đang ngắm biển hóng gió Trường Sa"
			return true
	return false


# ==============================================================================
# CANDIDATE 5: WEEKEND & EVENING LEISURE (FISHING, GUITAR CIRCLE, KIDS, TAICHI)
# ==============================================================================
func _try_start_weekend_and_evening_leisure(idx: int, npc: IslandNPC) -> bool:
	var npos: Vector3 = npc.global_position
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open() and not _is_cinematic_playing()

	# 5a. Kids bouncing volleyball in courtyard / plaza
	if npc.is_child:
		if npc.apply_brain_reflex("utility_micro", 36, 7.5, Vector3.INF, Vector3.INF, "kid_play_bounce", "", _human_delay(npc._rng_seed, 35) * 0.4, "volleyball", 0.0):
			npc.need_curiosity = maxf(0.10, npc.need_curiosity - 0.30)
			_npc_utility_cd[idx] = 16.0 + float(npc._rng_seed % 8)
			_npc_intent_text[idx] = "Đang chơi tâng bóng cùng các bạn"
			return true
		return false

	# 5b. Early morning tai chi (dawn / early morning, civilians & elders)
	if not npc.is_military and _cached_hour >= 5.25 and _cached_hour < 8.25 and (npc.body_type == "monk_elder" or (npc._rng_seed % 3 == 0)):
		if npc.apply_brain_reflex("utility_micro", 36, 10.0, Vector3.INF, Vector3.INF, "elder_taichi", "", _human_delay(npc._rng_seed, 36) * 0.4, "none", 0.0):
			npc.need_rest = maxf(0.10, npc.need_rest - 0.25)
			_npc_utility_cd[idx] = 22.0 + float(npc._rng_seed % 10)
			_npc_intent_text[idx] = "Đang tập dưỡng sinh đón bình minh"
			return true

	# 5c. Evening Guitar Circle & Op #12 Cultural Night Outdoor Audience near Cultural Plaza (17:30-21:30, strictly OUTDOORS!)
	if _cached_hour >= 17.5 and _cached_hour < 21.5:
		var d_cult_sq: float = Vector2(npos.x - CULTURAL_PLAZA_POS.x, npos.z - CULTURAL_PLAZA_POS.z).length_squared()
		var cult_r: float = 75.0 if _active_phys_op_id == "op_volleyball_cultural" else 55.0
		if d_cult_sq <= cult_r * cult_r:
			# Join existing guitarist as cheering/singing listener!
			if _guitar_host_idx >= 0 and _guitar_host_idx != idx and _guitar_timer > 4.0 and _guitar_host_idx < _npc_count:
				var host: IslandNPC = _npcs[_guitar_host_idx]
				if host != null and is_instance_valid(host) and host.get_reflex_mode() == "utility_micro":
					var ang_l: float = float((npc._rng_seed * 53) % 360) * (PI / 180.0)
					var stand_l: Vector3 = npc.snap_point_to_navmesh(_guitar_pos + Vector3(cos(ang_l) * 2.15, 0.0, sin(ang_l) * 2.15))
					var look_h: Vector3 = _npc_eye_pos(host)
					var listen_pose: String = "sing" if ((npc._rng_seed % 2) == 0) else "cheer_clap"
					var bark_g: String = ""
					if allow_barks and (npc._rng_seed % 3 == 0) and stand_l.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
						bark_g = _pick_from_pool(BARK_CULTURAL_NIGHT_CHEER if _active_phys_op_id == "op_volleyball_cultural" else BARK_GUITAR_CHEER, npc._rng_seed)
					var dur_l: float = minf(_guitar_timer, 12.0)
					if npc.apply_brain_reflex("utility_micro", 38, dur_l, stand_l, look_h, listen_pose, bark_g, _human_delay(npc._rng_seed, 37) * 0.4, "none"):
						npc.set_gaze_override(look_h, dur_l, 39)
						_npc_utility_cd[idx] = dur_l + 16.0
						_npc_intent_text[idx] = "Đang nghe đàn guitar giao lưu buổi tối"
						return true
			# Or become the guitarist (or gather outdoors at Cultural Plaza during Op #12)!
			elif _guitar_host_idx < 0 and npc.body_type != "monk_elder":
				var g_spot: Vector3 = npc.snap_point_to_navmesh(CULTURAL_PLAZA_POS + Vector3(0.8, 0.0, 1.2))
				var wd_g: float = Vector2(g_spot.x - npos.x, g_spot.z - npos.z).length()
				var dur_g: float = 18.0 + wd_g * 0.50
				if npc.apply_brain_reflex("utility_micro", 38, dur_g, g_spot, CANTEEN_CENTER_POS + Vector3(0.0, 1.4, 0.0), "play_guitar", "", _human_delay(npc._rng_seed, 38) * 0.4, "guitar"):
					_guitar_host_idx = idx
					_guitar_timer = dur_g
					_guitar_pos = g_spot
					if _cached_is_weekend or _active_phys_op_id == "op_volleyball_cultural":
						_record_npc_memory(npc, "weekend_leisure", "Đêm văn nghệ đàn guitar quân dân Trường Sa", 0.10)
					_npc_utility_cd[idx] = dur_g + 25.0
					_npc_intent_text[idx] = "Đang đàn guitar giao lưu buổi tối"
					return true
			elif _active_phys_op_id == "op_volleyball_cultural":
				var ang_c: float = float((npc._rng_seed * 47) % 360) * (PI / 180.0)
				var stand_c: Vector3 = npc.snap_point_to_navmesh(CULTURAL_PLAZA_POS + Vector3(cos(ang_c) * 3.4, 0.0, sin(ang_c) * 3.4))
				var look_c: Vector3 = CULTURAL_PLAZA_POS + Vector3(0.0, 1.6, 0.0)
				var bark_c: String = ""
				if allow_barks and (npc._rng_seed % 3 == 0) and stand_c.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					bark_c = _pick_from_pool(BARK_CULTURAL_NIGHT_CHEER, npc._rng_seed)
				var dur_c: float = 11.0 + float(npc._rng_seed % 5)
				if npc.apply_brain_reflex("utility_micro", 38, dur_c, stand_c, look_c, "cheer_clap", bark_c, _human_delay(npc._rng_seed, 37) * 0.4, "none"):
					npc.set_gaze_override(look_c, dur_c, 39)
					_npc_utility_cd[idx] = dur_c + 14.0
					_npc_intent_text[idx] = "Đang cổ vũ Đêm Văn Nghệ Quân Dân"
					return true

	# 5d. Coastal Seawall Fishing (strongly boosted Sat-Sun, or fishermen / off-duty relax!)
	if npc.body_type != "monk_elder" and (_cached_is_weekend or npc.faction_group == "fisherman" or (not npc.is_military and _cached_hour >= 15.0 and _cached_hour < 18.5)):
		var best_fi: int = -1
		var best_fd2: float = 48.0 * 48.0
		for li in range(mini(10, SEAWALL_LOOKOUTS.size())):
			var lp: Vector3 = SEAWALL_LOOKOUTS[li]
			var dx: float = lp.x - npos.x
			var dz: float = lp.z - npos.z
			var d2: float = dx * dx + dz * dz
			if d2 < best_fd2:
				best_fd2 = d2
				best_fi = li
		if best_fi >= 0:
			var fpos: Vector3 = SEAWALL_LOOKOUTS[best_fi]
			var fdir: Vector3 = SEAWALL_LOOK_DIRS[best_fi]
			var lat_f: float = (float(npc._rng_seed % 5) - 2.0) * 0.70
			var stand_f: Vector3 = npc.snap_point_to_navmesh(Vector3(fpos.x - fdir.z * lat_f, fpos.y, fpos.z + fdir.x * lat_f))
			var look_f: Vector3 = stand_f + fdir * 16.0
			var wd_f: float = sqrt(best_fd2)
			var dur_f: float = 15.0 + float(npc._rng_seed % 8) + wd_f * 0.50
			if npc.apply_brain_reflex("utility_micro", 37, dur_f, stand_f, look_f, "fish_cast_reel", "", _human_delay(npc._rng_seed, 39) * 0.5, "fishing_rod"):
				npc.set_gaze_override(look_f, dur_f, 38)
				if _cached_is_weekend:
					_record_npc_memory(npc, "weekend_leisure", "Câu cá thư giãn bờ kè cuối tuần", 0.08)
				_npc_utility_cd[idx] = dur_f + 22.0
				_npc_intent_text[idx] = "Đang câu cá thư giãn cuối tuần" if _cached_is_weekend else "Đang câu cá thư giãn bên bờ kè"
				return true

	return false


# ==============================================================================
# CANDIDATE 6 & 7: MILITARY TACTICAL CHECKS & CIVILIAN UPKEEP / TROPICAL MICRO
# ==============================================================================
func _try_start_tactical_military_micro(idx: int, npc: IslandNPC) -> bool:
	if not npc.is_military:
		return false
	var pick: int = absi(npc._rng_seed + int(_elapsed_t * 0.25)) % 4
	var pose: String = "radio_shoulder_check"
	var prop: String = "none"
	var intent: String = "Đang kiểm tra liên lạc bộ đàm"
	match pick:
		0:
			pose = "radio_shoulder_check"
			prop = "none"
			intent = "Đang kiểm tra liên lạc bộ đàm"
		1:
			pose = "read_tactical_map"
			prop = "rugged_tablet" if (npc._rng_seed % 2 == 0) else "clipboard"
			intent = "Đang xem bản đồ tác chiến"
		2:
			pose = "check_wristwatch"
			prop = "none"
			intent = "Đang kiểm tra giờ đổi ca trực"
		_:
			pose = "brief_tactical_map"
			prop = "none"
			intent = "Đang rà soát phương án tác chiến"
	if npc.apply_brain_reflex("utility_micro", 36, 5.4, Vector3.INF, Vector3.INF, pose, "", _human_delay(npc._rng_seed, 27) * 0.4, prop, 0.0):
		_npc_need_duty[idx] = maxf(0.10, _npc_need_duty[idx] - 0.30)
		npc.need_curiosity = maxf(0.10, npc.need_curiosity - 0.16)
		_npc_utility_cd[idx] = 17.0 + float(npc._rng_seed % 8)
		_npc_intent_text[idx] = intent
		return true
	return false


func _try_start_civilian_upkeep_micro(idx: int, npc: IslandNPC) -> bool:
	var npos: Vector3 = npc.global_position
	var roll: int = absi(npc._rng_seed + int(_elapsed_t * 0.5)) % 5
	var hr: float = _cached_hour

	# 7a. Late evening / night tired stretch & yawn when need_rest > 0.72
	if (hr >= 20.5 or hr < 5.5) and npc.need_rest > 0.72:
		if npc.apply_brain_reflex("utility_micro", 36, 4.8, Vector3.INF, Vector3.INF, "yawn_stretch_tired", "", _human_delay(npc._rng_seed, 40) * 0.4, "none", 0.0):
			npc.need_rest = maxf(0.15, npc.need_rest - 0.24)
			_npc_utility_cd[idx] = 18.0 + float(npc._rng_seed % 8)
			_npc_intent_text[idx] = "Đang vươn vai thư giãn cuối ngày"
			return true

	if npc.is_military:
		return false

	# 7b. Midday tropical heat (11:15-14:30) -> wipe_brow_heat / hand_fan_heat
	if not npc.is_child and hr >= 11.25 and hr < 14.5 and roll <= 1:
		var heat_pose: String = "wipe_brow_heat" if ((npc._rng_seed + int(_elapsed_t)) % 2 == 0) else "hand_fan_heat"
		if npc.apply_brain_reflex("utility_micro", 36, 5.2, Vector3.INF, Vector3.INF, heat_pose, "", _human_delay(npc._rng_seed, 22) * 0.4, "none", 0.0):
			npc.need_rest = maxf(0.10, npc.need_rest - 0.18)
			_npc_utility_cd[idx] = 16.0 + float(npc._rng_seed % 8)
			_npc_intent_text[idx] = "Đang lau mồ hôi giữa nắng trưa" if heat_pose == "wipe_brow_heat" else "Đang quạt mát giữa trưa nắng"
			return true

	# 7c. Near Sovereignty Monument (< 24m) -> souvenir selfie!
	if not npc.is_child and roll == 0:
		var d_mon_sq: float = Vector2(npos.x - MONUMENT_POS.x, npos.z - MONUMENT_POS.z).length_squared()
		if d_mon_sq <= 24.0 * 24.0 and d_mon_sq >= 4.0 * 4.0:
			if npc.apply_brain_reflex("utility_micro", 36, 5.6, Vector3.INF, MONUMENT_POS + Vector3(0.0, 2.2, 0.0), "monument_selfie", "", _human_delay(npc._rng_seed, 23) * 0.4, "smartphone", 0.0):
				npc.set_gaze_override(MONUMENT_POS + Vector3(0.0, 2.2, 0.0), 5.6, 38)
				npc.need_curiosity = maxf(0.10, npc.need_curiosity - 0.28)
				_npc_utility_cd[idx] = 22.0 + float(npc._rng_seed % 9)
				_npc_intent_text[idx] = "Đang chụp ảnh lưu niệm tại Cột Mốc Chủ Quyền"
				return true

	# 7d. Near Chua Truong Sa Lon (< 22m) -> reverent incense bow
	if not npc.is_child and roll <= 1:
		var d_pag_sq: float = Vector2(npos.x - PAGODA_YARD_POS.x, npos.z - PAGODA_YARD_POS.z).length_squared()
		if d_pag_sq <= 22.0 * 22.0:
			if npc.apply_brain_reflex("utility_micro", 36, 5.4, Vector3.INF, PAGODA_YARD_POS + Vector3(0.0, 1.8, -6.0), "incense_bow", "", _human_delay(npc._rng_seed, 24) * 0.4, "none", 0.0):
				npc.need_rest = maxf(0.10, npc.need_rest - 0.22)
				_npc_utility_cd[idx] = 22.0 + float(npc._rng_seed % 9)
				_npc_intent_text[idx] = "Đang dâng hương cầu bình an tại Chùa Trường Sa"
				return true

	# 7e. Garden & Town Upkeep: water_garden (watering_can) or sweep_broom (broom)
	if not npc.is_child and npc.body_type != "monk_elder" and hr >= 6.0 and hr < 17.5 and roll == 2:
		var near_garden: bool = false
		for gi in range(GARDEN_UPKEEP_SPOTS.size()):
			var gp: Vector3 = GARDEN_UPKEEP_SPOTS[gi]
			if Vector2(npos.x - gp.x, npos.z - gp.z).length_squared() <= 26.0 * 26.0:
				near_garden = true
				break
		if near_garden:
			var do_water: bool = ((npc._rng_seed % 2) == 0)
			var up_pose: String = "water_garden" if do_water else "sweep_broom"
			var up_prop: String = "watering_can" if do_water else "broom"
			if npc.apply_brain_reflex("utility_micro", 36, 6.8, Vector3.INF, Vector3.INF, up_pose, "", _human_delay(npc._rng_seed, 41) * 0.4, up_prop, 0.0):
				_npc_need_duty[idx] = maxf(0.10, _npc_need_duty[idx] - 0.34)
				_npc_utility_cd[idx] = 20.0 + float(npc._rng_seed % 10)
				_npc_intent_text[idx] = "Đang tưới vườn cây xanh trên đảo" if do_water else "Đang quét dọn đường đảo sạch đẹp"
				return true

	# 7f. Near Open-Air Canteen (16:30-21:00) or Town Market (07:00-11:30)
	if not npc.is_child and hr >= 16.5 and hr < 21.0 and roll <= 2:
		if Vector2(npos.x - CANTEEN_CENTER_POS.x, npos.z - CANTEEN_CENTER_POS.z).length_squared() <= 22.0 * 22.0:
			if npc.apply_brain_reflex("utility_micro", 36, 4.8, Vector3.INF, CANTEEN_CENTER_POS + Vector3(0.0, 1.5, 0.0), "canteen_laugh_pat", "", _human_delay(npc._rng_seed, 25) * 0.4, "none", 0.0):
				npc.need_social = maxf(0.10, npc.need_social - 0.24)
				_npc_utility_cd[idx] = 17.0 + float(npc._rng_seed % 8)
				_npc_intent_text[idx] = "Đang vui vẻ trò chuyện tại Quán Nước Mở"
				return true

	if not npc.is_child and hr >= 7.0 and hr < 11.5 and roll <= 2:
		if Vector2(npos.x - MARKET_CENTER_POS.x, npos.z - MARKET_CENTER_POS.z).length_squared() <= 22.0 * 22.0:
			var mkt_pose: String = "market_bargain" if ((npc._rng_seed + int(_elapsed_t)) % 2 == 0) else "hand_over_bag"
			if npc.apply_brain_reflex("utility_micro", 36, 4.8, Vector3.INF, MARKET_CENTER_POS + Vector3(0.0, 1.4, 0.0), mkt_pose, "", _human_delay(npc._rng_seed, 26) * 0.4, "none", 0.0):
				npc.need_social = maxf(0.10, npc.need_social - 0.22)
				_npc_utility_cd[idx] = 16.0 + float(npc._rng_seed % 8)
				_npc_intent_text[idx] = "Đang mua sắm trò chuyện tại chợ thị trấn"
				return true

	# 7g. Fallback natural stretch_relax or check_phone
	if roll == 3 or npc.is_child or npc.body_type == "monk_elder":
		if npc.apply_brain_reflex("utility_micro", 36, 4.2, Vector3.INF, Vector3.INF, "stretch_relax", "", _human_delay(npc._rng_seed, 17) * 0.4, "none", 0.0):
			npc.need_rest = maxf(0.10, npc.need_rest - 0.22)
			_npc_utility_cd[idx] = 16.0 + float(npc._rng_seed % 8)
			_npc_intent_text[idx] = "Đang vươn vai thư giãn hóng gió biển"
			return true

	if npc.apply_brain_reflex("utility_micro", 36, 5.5, Vector3.INF, Vector3.INF, "check_phone", "", _human_delay(npc._rng_seed, 18) * 0.4, "smartphone", 0.0):
		npc.need_curiosity = maxf(0.10, npc.need_curiosity - 0.26)
		_npc_utility_cd[idx] = 18.0 + float(npc._rng_seed % 8)
		_npc_intent_text[idx] = "Đang xem tin nhắn từ gia đình đất liền"
		return true
	return false


# ==============================================================================
# CANDIDATE 8: INTERACTING WITH PHU QUOC DOG VANG (< 5.0m, warmth > 0.55)
# ==============================================================================
func _try_start_pet_dog_interact(idx: int, npc: IslandNPC) -> bool:
	if not _cached_dog_pos.is_finite() or _pet_dog == null or not is_instance_valid(_pet_dog):
		return false
	if _npc_dog_cd[idx] > 0.0 or _npc_trait_warm[idx] <= 0.55:
		return false
	var npos: Vector3 = npc.global_position
	var d_vec: Vector3 = _cached_dog_pos - npos
	d_vec.y = 0.0
	var d2: float = d_vec.length_squared()
	if d2 > DOG_PET_RADIUS_M * DOG_PET_RADIUS_M:
		return false

	var target_pt: Vector3 = Vector3.INF
	if d2 > 1.85 * 1.85:
		var dir_d: Vector3 = d_vec.normalized()
		target_pt = npc.snap_point_to_navmesh(_cached_dog_pos - dir_d * 1.05)

	var look_dog: Vector3 = _cached_dog_pos + Vector3(0.0, 0.48, 0.0)
	var ref_pos: Vector3 = _get_observer_pos()
	var bark: String = ""
	if not _is_title_screen_open() and not _is_cinematic_playing() and npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
		bark = _pick_from_pool(BARK_DOG_PET, npc._rng_seed)

	var dur_d: float = 4.6 if target_pt == Vector3.INF else 6.4
	if npc.apply_brain_reflex("utility_micro", 44, dur_d, target_pt, look_dog, "pet_dog_crouch", bark, _human_delay(npc._rng_seed, 42) * 0.4, "none"):
		npc.set_gaze_override(look_dog, dur_d, 45)
		_pet_dog.react_to_npc_pet(npos)
		_record_npc_memory(npc, "dog_walk_seen", "Chú chó Phú Quốc Vàng", 0.09)
		_npc_dog_cd[idx] = 65.0 + float(npc._rng_seed % 20)
		_npc_utility_cd[idx] = dur_d + 14.0
		_npc_intent_text[idx] = "Đang vuốt ve chú chó Vàng"
		return true
	return false


# ==============================================================================
# CANDIDATE 9: COMMANDER FAMILY GREETINGS (< 6.5m) & WALK-BY NOD GREET
# ==============================================================================
func _is_near_commander_family(self_idx: int, pos: Vector3) -> bool:
	if self_idx == _fam_wife_idx or self_idx == _fam_son_idx or self_idx == _fam_daughter_idx:
		return false
	var eff_r: float = FAM_OUTING_GREET_RADIUS_M if _family_outing_active else FAM_GREET_RADIUS_M
	var r2: float = eff_r * eff_r
	for k in range(3):
		var fi: int = _fam_wife_idx if k == 0 else (_fam_son_idx if k == 1 else _fam_daughter_idx)
		if fi < 0 or fi >= _npc_count:
			continue
		var fn: IslandNPC = _npcs[fi]
		if fn != null and is_instance_valid(fn) and fn.is_physically_outdoors():
			if fn.global_position.distance_squared_to(pos) <= r2:
				return true
	return false


func _try_start_family_or_walk_greet(idx: int, npc: IslandNPC) -> bool:
	if _npc_fam_greet_cd[idx] > 0.0:
		return false
	var npos: Vector3 = npc.global_position
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_barks: bool = not _is_title_screen_open() and not _is_cinematic_playing()

	var is_walking_now: bool = (
		npc.is_physically_outdoors()
		and not npc._is_phys_stationary
		and (npc._moving_speed > 0.35 or npc._cached_horiz_vel.length_squared() > 0.35 * 0.35)
	)

	# 9a. Polite warm greeting to Phuong Anh / Quoc Minh / Minh Anh (< 6.5m; < 8.0m during Family Outing, CD >= 45s!)
	if npc.faction_group != "commander_family":
		var eff_r: float = FAM_OUTING_GREET_RADIUS_M if _family_outing_active else FAM_GREET_RADIUS_M
		var r2: float = eff_r * eff_r
		var best_f: IslandNPC = null
		var best_fd2: float = r2
		for k in range(3):
			var fi: int = _fam_wife_idx if k == 0 else (_fam_son_idx if k == 1 else _fam_daughter_idx)
			if fi < 0 or fi >= _npc_count:
				continue
			var fn: IslandNPC = _npcs[fi]
			if fn != null and is_instance_valid(fn) and fn.is_physically_outdoors():
				var d2: float = fn.global_position.distance_squared_to(npos)
				if d2 <= best_fd2:
					best_fd2 = d2
					best_f = fn
		if best_f != null:
			var bark: String = ""
			if allow_barks and npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
				if _family_outing_active:
					if npc.body_type == "monk_elder":
						bark = _pick_from_pool(BARK_OUTING_GREET_MONK, npc._rng_seed)
					elif npc.is_child:
						bark = _pick_from_pool(BARK_OUTING_GREET_CHILD, npc._rng_seed)
					elif npc.is_military:
						bark = _pick_from_pool(BARK_OUTING_GREET_MIL, npc._rng_seed)
					else:
						bark = _pick_from_pool(BARK_OUTING_GREET_CIV, npc._rng_seed)
				elif best_f.npc_id == "fam_wife":
					bark = _pick_from_pool(BARK_GREET_WIFE, npc._rng_seed)
				elif best_f.npc_id == "fam_son":
					bark = _pick_from_pool(BARK_GREET_SON, npc._rng_seed)
				else:
					bark = _pick_from_pool(BARK_GREET_DAUGHTER, npc._rng_seed)
			var g_pose: String = "walk_nod_greet" if is_walking_now else ("salute_relax" if npc.is_military else "wave")
			var look_f: Vector3 = _npc_eye_pos(best_f)
			if npc.apply_brain_reflex("utility_micro", 44, 2.8, Vector3.INF, look_f, g_pose, bark, _human_delay(npc._rng_seed, 43) * 0.4, "none" if not npc.is_military else ""):
				npc.set_gaze_override(look_f, 2.8, 45)
				_npc_fam_greet_cd[idx] = (48.0 if _family_outing_active else 45.0) + float(npc._rng_seed % 14)
				_npc_utility_cd[idx] = 9.0
				_npc_intent_text[idx] = "Đang vẫy chào gia đình Thủ Trưởng đi dạo đảo" if _family_outing_active else "Đang chào hỏi gia đình Thủ Trưởng"
				return true

	# 9b. Friendly passing walk_nod_greet (strictly while moving!) or stationary nod/wave with a familiar peer (< 4.8m)
	var found: int = _query_nearby_indices(Vector2(npos.x, npos.z), 4.8, _query_idx_buf)
	for fi in range(found):
		var oi: int = _query_idx_buf[fi]
		if oi == idx or oi < 0 or oi >= _npc_count:
			continue
		var peer: IslandNPC = _npcs[oi]
		if peer == null or not is_instance_valid(peer) or not peer.is_physically_outdoors():
			continue
		var aff: float = _get_pair_affinity(npc.npc_id, peer.npc_id)
		if aff < 0.48:
			continue
		var look_p: Vector3 = _npc_eye_pos(peer)
		var peer_pose: String = "walk_nod_greet" if is_walking_now else ("listen_nod" if (npc.is_military or (npc._rng_seed % 2 == 0)) else "wave")
		if npc.apply_brain_reflex("utility_micro", 37, 2.2, Vector3.INF, look_p, peer_pose, "", 0.08, "none" if not npc.is_military else ""):
			npc.set_gaze_override(look_p, 2.2, 38)
			_npc_fam_greet_cd[idx] = 35.0 + float(npc._rng_seed % 10)
			_npc_utility_cd[idx] = 8.0
			_npc_intent_text[idx] = "Đang gật đầu chào người quen"
			return true
	return false


func _pick_spread_watch_spot(spots: PackedVector3Array, npc_idx: int, npc: IslandNPC) -> Vector3:
	var n_spots: int = spots.size()
	if n_spots <= 0:
		return npc.global_position
	var start_i: int = absi(npc._rng_seed) % n_spots
	var check_p: bool = (_player != null and is_instance_valid(_player) and not _is_player_strictly_indoors())
	var ppos: Vector3 = _player.global_position if check_p else Vector3.ZERO
	var best_i: int = start_i
	var best_occ: int = 999
	for off in range(n_spots):
		var si: int = (start_i + off) % n_spots
		var sp: Vector3 = spots[si]
		var occ: int = 0
		var near_n: int = _query_nearby_indices(Vector2(sp.x, sp.z), 1.65, _query_idx_buf)
		for ni in range(near_n):
			if _query_idx_buf[ni] != npc_idx:
				occ += 1
		if check_p:
			var dpx: float = sp.x - ppos.x
			var dpz: float = sp.z - ppos.z
			if dpx * dpx + dpz * dpz < 2.2 * 2.2:
				occ += 3
		if occ < best_occ:
			best_occ = occ
			best_i = si
			if occ == 0:
				break
	var base_sp: Vector3 = spots[best_i]
	var lat_x: float = (float(npc._rng_seed % 5) - 2.0) * 0.65
	if best_occ > 0:
		var push_sign: float = 1.0 if ((npc._rng_seed + best_occ) % 2 == 0) else -1.0
		lat_x = clampf(lat_x + push_sign * (0.85 * float(mini(best_occ, 2))), -2.4, 2.4)
	return npc.snap_point_to_navmesh(Vector3(base_sp.x + lat_x, base_sp.y, base_sp.z))


# ==============================================================================
# CANDIDATE 2: 3-VOICE SOCIAL CLUSTERS & RUMOR PROPAGATION (MAX_CLUSTERS=10, 0 ALLOC)
# ==============================================================================
func _try_form_social_cluster(seed_idx: int) -> bool:
	var cid: int = -1
	for c in range(MAX_CLUSTERS):
		if _cl_active[c] == 0:
			cid = c
			break
	if cid < 0:
		return false

	var npc_a: IslandNPC = _npcs[seed_idx]
	if npc_a == null or not is_instance_valid(npc_a):
		return false
	var pos_a: Vector3 = npc_a.global_position
	var found: int = _query_nearby_indices(Vector2(pos_a.x, pos_a.z), UTILITY_SOCIAL_SEARCH_M, _query_idx_buf)
	if found < 2:
		return false

	var idx_b: int = -1
	var best_b_score: float = -1.0
	var idx_c: int = -1
	var best_c_score: float = -1.0

	for fi in range(found):
		var oi: int = _query_idx_buf[fi]
		if oi == seed_idx or oi < 0 or oi >= _npc_count:
			continue
		if _npc_cluster_id[oi] >= 0 or _npc_seat_idx[oi] >= 0 or _npc_pair_id[oi] >= 0 or _npc_utility_cd[oi] > 0.0:
			continue
		var other: IslandNPC = _npcs[oi]
		if other == null or not is_instance_valid(other) or _is_crew_deployed_or_scrambling(other) or not other.is_physically_outdoors():
			continue
		if absf(other.global_position.y - pos_a.y) > 1.8:
			continue
		if other.compute_duty_lock() >= 0.5 or other.is_busy_locked():
			continue
		if other.get_reflex_priority() >= 35 or other._reaction_timer > 0.0 or other._pair_timer > 0.0:
			continue
		var d2: float = other.global_position.distance_squared_to(pos_a)
		if d2 < 0.85 * 0.85 or d2 > UTILITY_SOCIAL_SEARCH_M * UTILITY_SOCIAL_SEARCH_M:
			continue
		var aff: float = _get_pair_affinity(npc_a.npc_id, other.npc_id)
		var prox: float = clampf(1.0 - sqrt(d2) / UTILITY_SOCIAL_SEARCH_M, 0.0, 1.0)
		var p_score: float = aff * 0.65 + other.need_social * 0.55 + prox * 0.35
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

	var npc_b: IslandNPC = _npcs[idx_b]
	var npc_c: IslandNPC = _npcs[idx_c] if idx_c >= 0 else null
	var m_cnt: int = 3 if npc_c != null else 2

	# Compute meeting center snapped to NavMesh, clear of vehicle roads, runway & player!
	var raw_center: Vector3 = (pos_a + npc_b.global_position + npc_c.global_position) / 3.0 if m_cnt == 3 else (pos_a + npc_b.global_position) * 0.5
	raw_center = _nudge_clear_of_roads(raw_center)
	var center: Vector3 = npc_a.snap_point_to_navmesh(raw_center)
	if center.y < 2.22 or not _is_clear_of_roads(center):
		return false
	if _player != null and is_instance_valid(_player) and not _is_player_strictly_indoors():
		var dpx: float = center.x - _player.global_position.x
		var dpz: float = center.z - _player.global_position.z
		if dpx * dpx + dpz * dpz < 2.4 * 2.4:
			return false

	var ring_r: float = 0.95 if m_cnt == 3 else 0.84
	var base_ang: float = atan2(pos_a.z - center.z, pos_a.x - center.x)
	var step_ang: float = TAU / float(m_cnt)
	var flat_base: int = cid * MAX_CLUSTER_MEMBERS

	_cl_members[flat_base + 0] = seed_idx
	_cl_members[flat_base + 1] = idx_b
	_cl_members[flat_base + 2] = idx_c

	var applied_all: bool = true
	for mi in range(m_cnt):
		var m_idx: int = _cl_members[flat_base + mi]
		var m_npc: IslandNPC = _npcs[m_idx]
		var ang: float = base_ang + float(mi) * step_ang
		var raw_spot := Vector3(center.x + cos(ang) * ring_r, center.y, center.z + sin(ang) * ring_r)
		var spot: Vector3 = m_npc.snap_point_to_navmesh(raw_spot)
		_cl_member_pos[flat_base + mi] = spot
		var delay: float = _human_delay(m_npc._rng_seed, 19 + mi) * 0.45
		if not m_npc.apply_brain_reflex("utility_social", 42, 20.5, spot, center, "listen_nod", "", delay):
			applied_all = false
			break

	if not applied_all:
		for mi in range(m_cnt):
			var m_idx: int = _cl_members[flat_base + mi]
			if m_idx >= 0 and m_idx < _npc_count:
				var mn: IslandNPC = _npcs[m_idx]
				if mn != null and is_instance_valid(mn) and mn.get_reflex_mode() == "utility_social":
					mn.clear_brain_reflex("utility_social")
			_cl_members[flat_base + mi] = -1
		return false

	# Rumor propagation + 3-voice script generation via NPCSocialMemory & NPCSocialData!
	var rumor_tag: String = ""
	var rumor_subject: String = ""
	var rumor_source: String = ""
	if _social_memory != null and is_instance_valid(_social_memory):
		var prop_mem: Dictionary = {}
		var rumor_speaker_slot: int = 0
		if m_cnt == 3:
			_cl_listener_buf_2[0] = npc_b.npc_id
			_cl_listener_buf_2[1] = npc_c.npc_id
			prop_mem = _social_memory.try_propagate_rumor(npc_a.npc_id, _cl_listener_buf_2, _elapsed_t, npc_a.display_name)
			if prop_mem.is_empty():
				_cl_listener_buf_2[0] = npc_a.npc_id
				_cl_listener_buf_2[1] = npc_c.npc_id
				prop_mem = _social_memory.try_propagate_rumor(npc_b.npc_id, _cl_listener_buf_2, _elapsed_t, npc_b.display_name)
				if not prop_mem.is_empty():
					rumor_speaker_slot = 1
			if prop_mem.is_empty():
				_cl_listener_buf_2[0] = npc_a.npc_id
				_cl_listener_buf_2[1] = npc_b.npc_id
				prop_mem = _social_memory.try_propagate_rumor(npc_c.npc_id, _cl_listener_buf_2, _elapsed_t, npc_c.display_name)
				if not prop_mem.is_empty():
					rumor_speaker_slot = 2
		else:
			_cl_listener_buf_1[0] = npc_b.npc_id
			prop_mem = _social_memory.try_propagate_rumor(npc_a.npc_id, _cl_listener_buf_1, _elapsed_t, npc_a.display_name)
			if prop_mem.is_empty():
				_cl_listener_buf_1[0] = npc_a.npc_id
				prop_mem = _social_memory.try_propagate_rumor(npc_b.npc_id, _cl_listener_buf_1, _elapsed_t, npc_b.display_name)
				if not prop_mem.is_empty():
					rumor_speaker_slot = 1
		if not prop_mem.is_empty():
			rumor_tag = str(prop_mem.get("tag", ""))
			rumor_subject = str(prop_mem.get("subject", ""))
			rumor_source = str(prop_mem.get("source_hint", ""))
		else:
			var fresh: Dictionary = _social_memory.get_freshest_memory(npc_a.npc_id, _elapsed_t, 480.0)
			if fresh.is_empty():
				fresh = _social_memory.get_freshest_memory(npc_b.npc_id, _elapsed_t, 480.0)
				if not fresh.is_empty():
					rumor_speaker_slot = 1
			if fresh.is_empty() and m_cnt == 3 and npc_c != null:
				fresh = _social_memory.get_freshest_memory(npc_c.npc_id, _elapsed_t, 480.0)
				if not fresh.is_empty():
					rumor_speaker_slot = 2
			if not fresh.is_empty():
				rumor_tag = str(fresh.get("tag", ""))
				rumor_subject = str(fresh.get("subject", ""))
				rumor_source = str(fresh.get("source_hint", ""))

		# Ensure the real rumor bearer always stands in Turn-1 speaker slot 0 (swap both member & spot!)
		if not rumor_tag.is_empty() and rumor_speaker_slot > 0 and rumor_speaker_slot < m_cnt:
			var tmp_idx: int = _cl_members[flat_base + 0]
			_cl_members[flat_base + 0] = _cl_members[flat_base + rumor_speaker_slot]
			_cl_members[flat_base + rumor_speaker_slot] = tmp_idx
			var tmp_pos: Vector3 = _cl_member_pos[flat_base + 0]
			_cl_member_pos[flat_base + 0] = _cl_member_pos[flat_base + rumor_speaker_slot]
			_cl_member_pos[flat_base + rumor_speaker_slot] = tmp_pos
			npc_a = _npcs[_cl_members[flat_base + 0]]
			npc_b = _npcs[_cl_members[flat_base + 1]]
			npc_c = _npcs[_cl_members[flat_base + 2]] if m_cnt >= 3 else null

	var all_cmd_family: bool = (
		npc_a.faction_group == "commander_family"
		and npc_b.faction_group == "commander_family"
		and (npc_c == null or npc_c.faction_group == "commander_family")
	)
	var grp_a: String = _resolve_cluster_script_group(npc_a, all_cmd_family)
	var grp_b: String = _resolve_cluster_script_group(npc_b, all_cmd_family)
	var grp_c: String = _resolve_cluster_script_group(npc_c, all_cmd_family) if npc_c != null else grp_a
	_cluster_topic_cycle = (_cluster_topic_cycle + 1) & 0x7FFFFFFF
	var script_seed: int = npc_a._rng_seed + _cluster_topic_cycle * 7
	var lines: Array[String] = _SOCIAL_DATA.pick_3voice_cluster_script(
		grp_a,
		grp_b,
		grp_c,
		_cached_time_period,
		_cached_is_weekend,
		rumor_tag,
		rumor_subject,
		rumor_source,
		script_seed
	)

	var has_cmd_family: bool = (
		npc_a.faction_group == "commander_family"
		or npc_b.faction_group == "commander_family"
		or (npc_c != null and npc_c.faction_group == "commander_family")
	)
	var topic: int = _cluster_topic_cycle % (4 if has_cmd_family else 5)
	if _is_hq571_near_port() and (_cluster_topic_cycle % 3 == 0):
		topic = 1
	elif _is_c295_at_stand1() and (_cluster_topic_cycle % 3 == 1):
		topic = 2
	elif _prev_vball_active and (_cluster_topic_cycle % 2 == 0):
		topic = 3
	if has_cmd_family and topic == 4:
		topic = 0

	var variant: int = (npc_a._rng_seed + _cluster_topic_cycle) % 2
	_cl_active[cid] = 1 # walking_in
	_cl_topic[cid] = topic
	_cl_variant[cid] = variant
	_cl_timer[cid] = 0.0
	_cl_member_cnt[cid] = m_cnt
	_cl_center[cid] = center
	_cl_turn1_spoken[cid] = 0
	_cl_turn2_spoken[cid] = 0
	_cl_turn3_spoken[cid] = 0
	_cl_rumor_tag[cid] = rumor_tag
	_cl_line1[cid] = lines[0] if lines.size() >= 1 and not lines[0].is_empty() else _get_cluster_fallback_line(topic, variant, 1)
	_cl_line2[cid] = lines[1] if lines.size() >= 2 and not lines[1].is_empty() else _get_cluster_fallback_line(topic, variant, 2)
	_cl_line3[cid] = lines[2] if lines.size() >= 3 and not lines[2].is_empty() else _get_cluster_fallback_line(topic, variant, 3)

	# V15.0.0 Op #8 Civic Action & Op #12 Volleyball/Cultural outdoor event chatter (adult non-family clusters)
	var no_kids_or_monk: bool = (
		not has_cmd_family
		and not npc_a.is_child and not npc_b.is_child and (npc_c == null or not npc_c.is_child)
		and npc_a.body_type != "monk_elder" and npc_b.body_type != "monk_elder" and (npc_c == null or npc_c.body_type != "monk_elder")
	)
	if rumor_tag.is_empty() and no_kids_or_monk:
		if _active_phys_op_id == "op_civic_action":
			_cl_line1[cid] = _pick_from_pool(BARK_CIVIC_ACTION_CHAT, script_seed)
			_cl_line2[cid] = "Quân với dân đồng lòng thế này thì khu thị trấn và vườn tăng gia ngày càng xanh đẹp!"
			_cl_line3[cid] = "Xong việc mình sang phụ thêm một tay cho kịp tiến độ buổi chiều nhé!"
		elif _active_phys_op_id == "op_volleyball_cultural":
			if _cached_hour >= 17.5:
				_cl_line1[cid] = _pick_from_pool(BARK_CULTURAL_NIGHT_CHEER, script_seed)
				_cl_line2[cid] = "Nghe chú Đạt đệm guitar với anh em hát về biển đảo nghe đã tai quá!"
				_cl_line3[cid] = "Đêm văn nghệ quân dân thế này gắn kết tình cảm cả đảo thật tuyệt!"
			else:
				_cl_line1[cid] = _pick_from_pool(BARK_VBALL_CHEER, script_seed)
				_cl_line2[cid] = "Giải bóng chuyền 3v3 hôm nay đội nào cũng đánh nhiệt huyết quá trời!"
				_cl_line3[cid] = "Lát mình tiến lại sát sân cổ vũ thêm cho không khí càng sôi động!"

	var cl_intent: String = "Đang bàn chuyện tin mới trên đảo" if not rumor_tag.is_empty() else ("Đang rủ đồng đội chuyện trò" if npc_a.is_military else "Đang trò chuyện cùng bà con")
	for mi in range(m_cnt):
		var m_idx: int = _cl_members[flat_base + mi]
		_npc_cluster_id[m_idx] = cid
		_npc_utility_cd[m_idx] = 24.0 + float(mi * 2)
		_npc_intent_text[m_idx] = cl_intent
	return true


static func _resolve_cluster_script_group(npc: IslandNPC, all_cmd_family: bool) -> String:
	if npc == null:
		return "civilian"
	if npc.body_type == "monk_elder":
		return "monk"
	if npc.is_child and not all_cmd_family:
		return "school"
	return npc.faction_group


func _tick_social_clusters(step_dt: float) -> void:
	var ref_pos: Vector3 = _get_observer_pos()
	var allow_cluster_bubbles: bool = not _is_cinematic_playing() and not _is_title_screen_open()
	var cl_hr: float = _cached_hour

	for cid in range(MAX_CLUSTERS):
		var state: int = _cl_active[cid]
		if state == 0:
			continue
		var m_cnt: int = _cl_member_cnt[cid]
		var flat_base: int = cid * MAX_CLUSTER_MEMBERS
		var valid: bool = (m_cnt >= 2)
		var all_arrived: bool = true

		for mi in range(m_cnt):
			var m_idx: int = _cl_members[flat_base + mi]
			if m_idx < 0 or m_idx >= _npc_count:
				valid = false
				break
			var mn: IslandNPC = _npcs[m_idx]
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
					var sp: Vector3 = _cl_member_pos[flat_base + mi]
					var dx: float = mn.global_position.x - sp.x
					var dz: float = mn.global_position.z - sp.z
					if dx * dx + dz * dz > 0.38 * 0.38:
						all_arrived = false

		if not valid:
			_dissolve_cluster(cid, false)
			continue

		_cl_timer[cid] += step_dt

		if state == 1:
			if all_arrived:
				for mi_s in range(m_cnt):
					var mn_s: IslandNPC = _npcs[_cl_members[flat_base + mi_s]]
					mn_s._reflex_arrived = true
					mn_s._moving_speed = 0.0
					mn_s.velocity = Vector3.ZERO
					mn_s._cached_horiz_vel = Vector2.ZERO
					mn_s._is_phys_stationary = true
				_cl_active[cid] = 2
				_cl_timer[cid] = 0.0
				_cl_turn1_spoken[cid] = 0
				_cl_turn2_spoken[cid] = 0
				_cl_turn3_spoken[cid] = 0
			elif _cl_timer[cid] >= 9.5:
				_dissolve_cluster(cid, false)
			continue

		var npc_a: IslandNPC = _npcs[_cl_members[flat_base + 0]]
		var npc_b: IslandNPC = _npcs[_cl_members[flat_base + 1]]
		var npc_c: IslandNPC = _npcs[_cl_members[flat_base + 2]] if m_cnt >= 3 else null
		var a_eye: Vector3 = _npc_eye_pos(npc_a)
		var b_eye: Vector3 = _npc_eye_pos(npc_b)
		var c_eye: Vector3 = _npc_eye_pos(npc_c) if npc_c != null else b_eye

		var cl_center: Vector3 = _cl_center[cid]
		var cl_near_canteen: bool = (cl_hr >= 16.5 and cl_hr < 21.0 and Vector2(cl_center.x - CANTEEN_CENTER_POS.x, cl_center.z - CANTEEN_CENTER_POS.z).length_squared() <= 24.0 * 24.0)
		var cl_near_market: bool = (cl_hr >= 7.0 and cl_hr < 11.5 and Vector2(cl_center.x - MARKET_CENTER_POS.x, cl_center.z - MARKET_CENTER_POS.z).length_squared() <= 24.0 * 24.0)
		var cl_all_mil: bool = (npc_a.is_military and npc_b.is_military)
		var speak_pose_1: String = "canteen_laugh_pat" if cl_near_canteen else ("market_bargain" if (cl_near_market and not cl_all_mil) else "talk_pair")
		var listen_pose_1: String = "arms_crossed_brief" if cl_all_mil else ("hand_over_bag" if (cl_near_market and not cl_all_mil) else "listen_nod")

		if state == 2:
			# Turn 1 (0.0 .. 3.6s): Member A speaks Turn-1; B (and C) listen & gaze straight at A!
			if _cl_turn1_spoken[cid] == 0:
				_cl_turn1_spoken[cid] = 1
				var line1: String = _cl_line1[cid]
				npc_a.apply_brain_reflex("utility_social", 42, 12.0, Vector3.INF, b_eye, sanitize_animation_name(speak_pose_1), "", 0.0, "none")
				npc_a.set_gaze_override(b_eye, 3.6, 44)
				if allow_cluster_bubbles and npc_a.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					npc_a.show_speech_bubble(line1, 3.4)
				npc_b.apply_brain_reflex("utility_social", 42, 12.0, Vector3.INF, a_eye, sanitize_animation_name(listen_pose_1), "", 0.0, "none")
				npc_b.set_gaze_override(a_eye, 3.6, 44)
				if npc_c != null:
					npc_c.apply_brain_reflex("utility_social", 42, 12.0, Vector3.INF, a_eye, "listen_nod", "", 0.0, "none")
					npc_c.set_gaze_override(a_eye, 3.6, 44)
			if _cl_timer[cid] >= 3.6:
				_cl_active[cid] = 3
		elif state == 3:
			# Turn 2 (3.6 .. 7.2s): Member B responds to A; A (and C) listen & gaze at B!
			if _cl_turn2_spoken[cid] == 0:
				_cl_turn2_spoken[cid] = 1
				var line2: String = _cl_line2[cid]
				npc_b.apply_brain_reflex("utility_social", 42, 8.0, Vector3.INF, a_eye, sanitize_animation_name(speak_pose_1), "", 0.0, "none")
				npc_b.set_gaze_override(a_eye, 3.6, 44)
				if allow_cluster_bubbles and npc_b.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
					npc_b.show_speech_bubble(line2, 3.4)
				npc_a.apply_brain_reflex("utility_social", 42, 8.0, Vector3.INF, b_eye, sanitize_animation_name(listen_pose_1), "", 0.0, "none")
				npc_a.set_gaze_override(b_eye, 3.6, 44)
				if npc_c != null:
					npc_c.apply_brain_reflex("utility_social", 42, 8.0, Vector3.INF, b_eye, "listen_nod", "", 0.0, "none")
					npc_c.set_gaze_override(b_eye, 3.6, 44)
			if _cl_timer[cid] >= 7.2:
				_cl_active[cid] = 4
		elif state == 4:
			# Turn 3 (7.2 .. 10.8s): FULL 3RD VOICE! Member C (or A in 2-member cluster) delivers Turn-3!
			if _cl_turn3_spoken[cid] == 0:
				_cl_turn3_spoken[cid] = 1
				var line3: String = _cl_line3[cid]
				if npc_c != null:
					var c_look: Vector3 = (a_eye + b_eye) * 0.5
					npc_c.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, c_look, sanitize_animation_name(speak_pose_1), "", 0.0, "none")
					npc_c.set_gaze_override(c_look, 3.6, 44)
					if allow_cluster_bubbles and npc_c.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
						npc_c.show_speech_bubble(line3, 3.4)
					npc_a.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, c_eye, sanitize_animation_name(listen_pose_1), "", 0.0, "none")
					npc_a.set_gaze_override(c_eye, 3.6, 44)
					npc_b.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, c_eye, sanitize_animation_name(listen_pose_1), "", 0.0, "none")
					npc_b.set_gaze_override(c_eye, 3.6, 44)
				else:
					npc_a.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, b_eye, sanitize_animation_name(speak_pose_1), "", 0.0, "none")
					npc_a.set_gaze_override(b_eye, 3.6, 44)
					if allow_cluster_bubbles and npc_a.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
						npc_a.show_speech_bubble(line3, 3.4)
					npc_b.apply_brain_reflex("utility_social", 42, 4.0, Vector3.INF, a_eye, sanitize_animation_name(listen_pose_1), "", 0.0, "none")
					npc_b.set_gaze_override(a_eye, 3.6, 44)
			if _cl_timer[cid] >= 10.8:
				_dissolve_cluster(cid, true)


func _dissolve_cluster(cid: int, completed: bool) -> void:
	if cid < 0 or cid >= MAX_CLUSTERS or _cl_active[cid] == 0:
		return
	var m_cnt: int = _cl_member_cnt[cid]
	var flat_base: int = cid * MAX_CLUSTER_MEMBERS

	# Record pair affinity growth for EVERY pair in the completed cluster!
	if completed and _social_memory != null and is_instance_valid(_social_memory):
		var i0: int = _cl_members[flat_base + 0]
		var i1: int = _cl_members[flat_base + 1]
		var i2: int = _cl_members[flat_base + 2]
		var n0: IslandNPC = _npcs[i0] if (i0 >= 0 and i0 < _npc_count) else null
		var n1: IslandNPC = _npcs[i1] if (i1 >= 0 and i1 < _npc_count) else null
		var n2: IslandNPC = _npcs[i2] if (m_cnt >= 3 and i2 >= 0 and i2 < _npc_count) else null
		if n0 != null and n1 != null and is_instance_valid(n0) and is_instance_valid(n1):
			_social_memory.record_pair_interaction(n0.npc_id, n1.npc_id, 0.04)
		if n0 != null and n2 != null and is_instance_valid(n0) and is_instance_valid(n2):
			_social_memory.record_pair_interaction(n0.npc_id, n2.npc_id, 0.04)
		if n1 != null and n2 != null and is_instance_valid(n1) and is_instance_valid(n2):
			_social_memory.record_pair_interaction(n1.npc_id, n2.npc_id, 0.04)

	for mi in range(MAX_CLUSTER_MEMBERS):
		var m_idx: int = _cl_members[flat_base + mi]
		_cl_members[flat_base + mi] = -1
		if mi < m_cnt and m_idx >= 0 and m_idx < _slot_cap:
			if _npc_cluster_id[m_idx] == cid:
				_npc_cluster_id[m_idx] = -1
			_npc_intent_text[m_idx] = ""
			if m_idx < _npc_count:
				var mn: IslandNPC = _npcs[m_idx]
				if mn != null and is_instance_valid(mn):
					if completed:
						mn.need_social = maxf(0.05, mn.need_social - 0.56)
						mn.mood_energy = minf(1.0, mn.mood_energy + 0.07)
						if _social_memory != null and is_instance_valid(_social_memory):
							_social_memory.set_mood_energy(mn.npc_id, mn.mood_energy)
							_npc_last_synced_mood[m_idx] = mn.mood_energy
					if mn.get_reflex_mode() == "utility_social":
						mn.clear_brain_reflex("utility_social")
					_npc_utility_cd[m_idx] = 20.0 + float((mn._rng_seed + mi * 3) % 11)
	_cl_active[cid] = 0
	_cl_member_cnt[cid] = 0
	_cl_timer[cid] = 0.0
	_cl_turn1_spoken[cid] = 0
	_cl_turn2_spoken[cid] = 0
	_cl_turn3_spoken[cid] = 0
	_cl_line1[cid] = ""
	_cl_line2[cid] = ""
	_cl_line3[cid] = ""
	_cl_rumor_tag[cid] = ""


func _get_cluster_fallback_line(topic: int, variant: int, turn_num: int) -> String:
	var v: int = absi(variant) % 2
	match topic:
		0:
			return CL_T0_TURN1[v] if turn_num == 1 else (CL_T0_TURN2[v] if turn_num == 2 else CL_T0_TURN3[v])
		1:
			return CL_T1_TURN1[v] if turn_num == 1 else (CL_T1_TURN2[v] if turn_num == 2 else CL_T1_TURN3[v])
		2:
			return CL_T2_TURN1[v] if turn_num == 1 else (CL_T2_TURN2[v] if turn_num == 2 else CL_T2_TURN3[v])
		3:
			return CL_T3_TURN1[v] if turn_num == 1 else (CL_T3_TURN2[v] if turn_num == 2 else CL_T3_TURN3[v])
		_:
			return CL_T4_TURN1[v] if turn_num == 1 else (CL_T4_TURN2[v] if turn_num == 2 else CL_T4_TURN3[v])


func _is_clear_of_roads(pt: Vector3) -> bool:
	# Keep social clusters & pairs strictly clear of airfield runway/apron (Z < -258), Ambulance 115 corridor & active vehicle lanes
	if pt.z < -258.0:
		return false
	if absf(pt.z + 256.8) < 2.2 and pt.x >= -130.0 and pt.x <= 150.0:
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
	var out: Vector3 = pt
	if out.z < -258.0:
		out.z = -253.8
	if absf(out.z + 256.8) < 2.2 and out.x >= -130.0 and out.x <= 150.0:
		out.z = -253.8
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
# EPISODIC MEMORY WORLD DETECTORS (C-295M ARRIVAL, VOLLEYBALL, HQ-571)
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
		var npc: IslandNPC = _npcs[i]
		if npc != null and is_instance_valid(npc):
			if npc.is_physically_outdoors() or npc.goal_building_id == "air_terminal":
				_record_npc_memory(npc, "c295_arrival", "Chuyên cơ C-295M 8901 hạ cánh tiếp tế", 0.10)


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
	var r2: float = 95.0 * 95.0
	for i in range(_npc_count):
		var npc: IslandNPC = _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.goal_mode == "volleyball":
			_record_npc_memory(npc, "volleyball", "Trận bóng chuyền 3v3 sân thị trấn", 0.12)
		elif npc.is_physically_outdoors():
			var dx: float = npc.global_position.x - VBALL_COURT_CENTER.x
			var dz: float = npc.global_position.z - VBALL_COURT_CENTER.z
			if dx * dx + dz * dz <= r2:
				_record_npc_memory(npc, "volleyball", "Trận bóng chuyền 3v3 sân thị trấn", 0.10)


func _tick_world_episodic_detectors() -> void:
	# 1. C-295M 8901 landing / arrival phase transition (LANDING_ROLLOUT = 7, CARGO_DELIVERED = 9)
	if _c295_transport != null and is_instance_valid(_c295_transport):
		var c295m: C295TransportAviation = _c295_transport as C295TransportAviation
		var ph: int = int(c295m._phase) if c295m != null else -1
		if ph != _prev_c295_phase:
			if _prev_c295_phase >= 0 and (ph == 7 or ph == 9):
				_record_c295_arrival_memory()
			_prev_c295_phase = ph

	# 2. Active 3v3 Volleyball match detection via LivingIslandAI getter
	if _living_ai != null and is_instance_valid(_living_ai):
		var lai: LivingIslandAI = _living_ai as LivingIslandAI
		if lai != null:
			var vb: bool = lai.is_volleyball_active()
			if vb and (not _prev_vball_active or (_elapsed_t - _last_vball_mem_t) >= 120.0):
				_record_volleyball_memory()
			_prev_vball_active = vb


func _is_c295_at_stand1() -> bool:
	if _c295_transport == null or not is_instance_valid(_c295_transport):
		return false
	var c295m: C295TransportAviation = _c295_transport as C295TransportAviation
	if c295m == null:
		return false
	var ph: int = int(c295m._phase)
	return ph == 0 or ph == 8 or ph == 9


func _is_hq571_near_port() -> bool:
	if _surface_fleet == null or not is_instance_valid(_surface_fleet):
		return false
	var sf: SurfaceFleet = _surface_fleet as SurfaceFleet
	if sf == null:
		return false
	var ph: String = sf._hq561_phase
	if ph == "berthed" or ph == "berthing_lateral" or ph == "channel_approach":
		return true
	var p2: Vector2 = sf.get_hq561_pos_xz()
	return p2.y < 140.0


func _get_hq571_pos_xz() -> Vector2:
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		var sf: SurfaceFleet = _surface_fleet as SurfaceFleet
		if sf != null:
			return sf.get_hq561_pos_xz()
	return Vector2(-66.0, -24.8)
