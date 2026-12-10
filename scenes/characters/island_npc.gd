extends CharacterBody3D
class_name IslandNPC

const _SOCIAL_DATA = preload("res://scenes/systems/npc_social_data.gd")
const _SOCIAL_MEMORY = preload("res://scenes/systems/npc_social_memory.gd")

## V10.0.0 Lifelike Island NPC (`IslandNPC.tscn`):
## - CharacterBody3D on Jolt Physics Layer 4 (bit 8), colliding cleanly with World(1) + Player/Vehicles(2) + NPCs(4)
## - Moves via velocity + move_and_slide() with NavigationAgent3D RVO + multi-directional soft separation & Player yield
## - Supports all 5 25-bone smooth-skinned GLB variants (male_adult, female_adult, phuong_anh, child, monk_elder)
## - Dynamic Wardrobe System (Phương Anh 4-outfit auto/override + apron/sunhat/straw bag, Red/Blue Volleyball, Kids school/casual)
## - Exact dynamic seat_height sitting poses (NEVER stands up inside chairs on reactions/alt_activity!)
## - Smooth < 6m (±75°) Head Look-At, Auto-Blink & Contextual Face Expressions, v9.0.0 Wind/Rain Reactions & 3-Tier Metal iOS LOD

const LOD0_DIST_SQ: float = 22.0 * 22.0 # < 22m: 60 Hz full 25 bones + Slerp + blink/expr + <6m Look-At
const LOD1_DIST_SQ: float = 55.0 * 55.0 # 22..55m: 15 Hz Slerp, Look-At disabled
const LOD_CULL_DIST_SQ: float = 185.0 * 185.0 # > 185m: hidden 2 Hz logic
const LOD_CULL_AERIAL_DIST_SQ: float = 240.0 * 240.0
const NPC_VISIBILITY_RANGE_END: float = 240.0
const RVO_MAX_DIST_SQ: float = 42.0 * 42.0
const RVO_STATIONARY_DIST_SQ: float = 14.0 * 14.0
const KINEMATIC_LOD_DIST_SQ: float = 55.0 * 55.0
const KINEMATIC_STEP_INTERVAL: float = 1.0 / 15.0 # 15 Hz kinematic NavMesh step beyond 55m
const FRUSTUM_CULL_MIN_DIST_SQ: float = 6.0 * 6.0
const BUBBLE_DIST_SQ: float = 22.0 * 22.0
const GAZE_DIST_SQ: float = 6.0 * 6.0 # < 6m smooth Head Look-At toward Commander Quốc Thông
const GAZE_MAX_CONE_RAD: float = 1.30899694 # +/-75 degrees front visual cone
const INTERACT_RADIUS: float = 3.2
const LOD1_ANIM_INTERVAL: float = 1.0 / 15.0 # 15 Hz at LOD1 (22..55m)
const LOD2_ANIM_INTERVAL: float = 1.0 / 5.0 # 5 Hz at LOD2 (> 55m visible, skips face u_blink updates)
const LOD2_LOGIC_INTERVAL: float = 0.50 # 2 Hz when culled (> 185m)
const BLINK_DURATION_SEC: float = 0.14
const BLINK_INTERVAL_MIN: float = 3.2
const BLINK_INTERVAL_MAX: float = 6.5
const PAGODA_POS_XZ := Vector2(113.5, -190.0)
const MONUMENT_POS_XZ := Vector2(0.0, -138.0)
const PAGODA_RADIUS_SQ: float = 26.0 * 26.0
const MONUMENT_RADIUS_SQ: float = 36.0 * 36.0
const NPC_GRAVITY: float = 18.0
const NPC_MIN_SEP_DIST: float = 0.72
const NPC_SOFT_SEP_DIST: float = 1.08
const INDOOR_WALK_SPEED: float = 1.05
const INDOOR_CHAT_DIST_SQ: float = 2.2 * 2.2
const INDOOR_SEATED_CHAT_DIST_SQ: float = 3.8 * 3.8
const INDOOR_TURN2_DELAY_SEC: float = 3.2
const RAPPORT_COOLDOWN_SEC: float = 120.0
const HQ_OFFICE_OWNER_MAP: Dictionary = {
	"office_pol_1": "cmd_pol",
	"office_pol_2": "cmd_dpol",
	"office_cos_1": "cmd_cos",
	"office_ops_1": "cmd_pol_chief",
	"office_ops_2": "cmd_ops",
	"office_log_1": "cmd_dlog",
	"office_log_2": "cmd_log",
	"office_c4isr_1": "hq_c4isr",
}
const CLINIC_DOC_ROUND_LINES: PackedStringArray = [
	"Huyết áp và nhịp tim hôm nay ổn định rồi, anh chị cứ nghỉ ngơi yên tâm nhé!",
	"Vết thương tiến triển rất tốt, nhớ uống đủ nước ấm và nghỉ điều độ nhé!",
	"Đo thân nhiệt bình thường rồi, nghỉ thêm chút nữa là khỏe hẳn ngay thôi!",
]
const CLINIC_NURSE_ROUND_LINES: PackedStringArray = [
	"Để tôi kiểm tra lại dây truyền dịch và đo nhiệt độ cho anh chị nhé!",
	"Cữ thuốc mới đã chuẩn bị sẵn rồi, uống ấm bụng rồi nằm nghỉ thêm chút nha!",
	"Tôi thay băng và kê lại gối cho thoải mái, có khó chịu cứ gọi điều dưỡng ngay nhé!",
]
const CLINIC_PATIENT_REPLY_LINES: PackedStringArray = [
	"Cảm ơn bác sĩ và cô điều dưỡng tận tình chăm sóc, tôi thấy người nhẹ nhõm hẳn rồi!",
	"Dạ vâng, có Bệnh viện Quân Dân Y trên đảo thế này bà con yên tâm lắm ạ!",
	"Nghe bác sĩ báo tin tốt tôi mừng quá, cảm ơn đội ngũ quân y Trường Sa nhiều lắm!",
]
const SCHOOL_PRI_QUESTIONS: PackedStringArray = [
	"Em nào cho cô biết ngọn Hải Đăng Trường Sa có tác dụng gì với tàu thuyền ban đêm?",
	"Đố cả lớp, loài hoa nào trên đảo mình chỉ bung nở trắng muốt vào buổi tối?",
	"Các em nhắc lại giúp cô tọa độ thiêng liêng khắc trên Cột Mốc Chủ Quyền nào?",
]
const SCHOOL_PRI_ANSWERS: PackedStringArray = [
	"Thưa cô, đèn Hải Đăng chiếu sáng dẫn đường giúp tàu cá bà con về Âu Tàu an toàn ạ!",
	"Thưa cô, đó là hoa Bàng Vuông có nhụy tím hồng và hương thơm dịu ạ!",
	"Thưa cô, 8 độ 38 phút 30 giây Bắc, 111 độ 55 phút 55 giây Đông ạ!",
]
const SCHOOL_MS_QUESTIONS: PackedStringArray = [
	"Bạn nào nêu nhanh vai trò của quần đảo Trường Sa đối với tuyến hàng hải Biển Đông?",
	"Em hãy cho biết lực lượng nào phối hợp trực cứu hộ cứu nạn 24/7 quanh đảo mình?",
	"Trong bài Địa lý hôm nay, hệ thống điện mặt trời và lọc nước RO giúp ích gì cho thị trấn?",
]
const SCHOOL_MS_ANSWERS: PackedStringArray = [
	"Thưa thầy, Trường Sa nằm trên tuyến hàng hải huyết mạch và giữ vị trí chiến lược về quốc phòng - kinh tế biển ạ!",
	"Thưa thầy, đó là biên đội CSB 8002, CSB 8005, trực thăng EC-225 và Bệnh viện Quân Dân Y ạ!",
	"Thưa thầy, giúp đảo chủ động 100% nguồn điện sạch và nước ngọt sinh hoạt quanh năm giữa biển khơi ạ!",
]
const BRIGADE_WEST_GATE_PODIUM := Vector3(151.05, 2.78, -198.35)
const OUTDOOR_CANTEEN_CENTER := Vector3(-218.5, 2.52, -198.0)
const OUTDOOR_CANTEEN_STAND_FALLBACK := Vector3(-223.4, 2.52, -193.4)
const OUTDOOR_CANTEEN_SEATS: Array[Dictionary] = [
	{"pos": Vector3(-221.82, 2.52, -200.10), "yaw": PI * 0.50},
	{"pos": Vector3(-222.70, 2.52, -199.28), "yaw": PI * 0.28},
	{"pos": Vector3(-221.82, 2.52, -195.80), "yaw": PI * 0.50},
	{"pos": Vector3(-222.70, 2.52, -196.62), "yaw": PI * 0.72},
	{"pos": Vector3(-218.90, 2.52, -196.62), "yaw": PI * 0.68},
	{"pos": Vector3(-218.90, 2.52, -194.98), "yaw": PI * 0.32},
	{"pos": Vector3(-215.10, 2.52, -196.62), "yaw": PI * 0.68},
	{"pos": Vector3(-215.10, 2.52, -194.98), "yaw": PI * 0.32},
	{"pos": Vector3(-222.70, 2.52, -200.92), "yaw": PI * 0.70},
	{"pos": Vector3(-218.02, 2.52, -195.80), "yaw": PI * 0.50},
]

const INDOOR_FAMILY_CHAT_LINES: PackedStringArray = [
	"Nước trà vừa pha thơm lắm, ngồi xuống nghỉ tay chút đi!",
	"Hôm nay gió biển thổi vào cửa sổ mát rượi cả nhà!",
	"Chiều nay nhà mình làm thêm nồi canh chua cá biển nóng nhé!",
	"Thủ Trưởng vừa ghé thăm bà con, ai nấy đều phấn khởi lắm!",
	"Ngoài vườn rau cải xanh mơn mởn rồi, tối nay hái vào luộc thôi!",
	"Các cháu học hành chăm ngoan, nhà cửa lúc nào cũng rộn tiếng cười!",
]

const INDOOR_COMMANDER_FAMILY_CHAT_LINES: PackedStringArray = [
	"Nước trà sen vừa pha thơm lắm, ngồi xuống nghỉ tay chút chờ Anh Quốc Thông về nhé!",
	"Hôm nay gió biển thổi vào cửa sổ mát rượi, nhìn ra Quân Cảng thấy rõ tàu của Anh Quốc Thông luôn!",
	"Chiều nay nhà mình làm thêm nồi canh chua cá mú nóng đãi Anh Quốc Thông nhé!",
	"Anh Quốc Thông bận rộn cả ngày, tối nay cả nhà quây quần trò chuyện thật vui nhé!",
	"Ngoài vườn hoa Bàng Vuông nở thơm quá, lát cả nhà ra hóng gió cùng Anh Quốc Thông nhé!",
]

const INDOOR_COMMANDER_KIDS_CHAT_LINES: PackedStringArray = [
	"Hôm nay ở trường vui lắm, lát kể cho Bố Quốc Thông nghe nha!",
	"Mẹ Phương Anh nấu canh chua cá mú thơm quá, sắp đến giờ Bố về ăn cơm rồi!",
	"Làm xong bài tập rồi tối nay hai anh em mình xem thời sự cùng Bố và mẹ nhé!",
	"Nhìn qua cửa sổ thấy tàu chiến ngoài Quân Cảng của Bố oai ghê!",
]

const INDOOR_WORK_CHAT_LINES: PackedStringArray = [
	"Ca trực hôm nay mọi thông số đều ổn định 100% nhé đồng chí!",
	"Để tôi kiểm tra lại sổ trực và bảng phân công cho thật chuẩn!",
	"Cà phê phin mới nhỏ giọt xong đây, làm một ngụm cho tỉnh táo nào!",
	"Tàu đất liền HQ-571 chuyến này mang nhiều nhu yếu phẩm và thư tay lắm!",
	"Báo cáo trực ban đã cập nhật đầy đủ để trình Thủ Trưởng kiểm tra!",
	"Mọi trang thiết bị trong phòng đều hoạt động trơn tru, yên tâm nhé!",
]

const PROMO_THANK_YOU_PREFIX := "Báo cáo Thủ trưởng! Tôi vô cùng vinh dự được Thủ trưởng ký quyết định thăng quân hàm "

# Identity & profile (configured by LivingIslandAI before/at spawn)
var npc_id: String = ""
var display_name: String = "Chiến sĩ Hải quân"
var role_title: String = "Chiến sĩ"
var faction_group: String = "military" # military | marine | radar | aviation | fisherman | medical | school | civilian | visitor | cultural | sub_crew | oil_gas
var is_military: bool = true
var is_child: bool = false
var is_student: bool = false
var school_level: String = "" # "" | "primary" | "middle"
var body_type: String = "male_adult"
var home_building: String = "marine_barracks"
var work_building: String = "hq_command"
var preferred_slot: String = ""
var appearance_spec: Dictionary = {}
var _base_appearance_spec: Dictionary = {}
var school_appearance_spec: Dictionary = {}
var casual_appearance_spec: Dictionary = {}
var _active_outfit_mode: String = "default"
var _active_outfit_sig: String = ""
var _dyn_outfit_id: String = ""
var _dyn_hat_on: bool = false
var _dyn_bag_on: bool = false
var _dyn_apron_on: bool = false
var _dyn_vball_team: int = -1
var _outfit_sync_accum: float = 0.0
var _gait_style: String = ""
var _blink_rng_step: int = 1
var _blink_timer: float = 3.6
var _blink_elapsed: float = -1.0
var _blink_value: float = 0.0
var _last_pushed_blink: float = -1.0
var _last_pushed_expr: int = -1
var dialogue_pool: PackedStringArray = PackedStringArray()
var area_report: String = ""

# V8.2.0 Structured Military Personnel & Promotion State (synced with IslandCommandManager)
var base_name: String = ""
var title_prefix: String = ""
var rank_code: String = ""
var is_qncn: bool = false
var assigned_post_id: String = ""
var promoted_count: int = 0

# V12.0.0 Vehicle-Synchronized Crew Duty State (zero-alloc)
const CREW_ASHORE_FREE: int = 0
const CREW_SCRAMBLE_TO_VEHICLE: int = 1
const CREW_BOARDED_ON_DUTY: int = 2
const CREW_DISEMBARKING: int = 3
var assigned_vehicle_id: String = ""
var crew_duty_state: int = 0 # 0=ASHORE_FREE, 1=SCRAMBLE_TO_VEHICLE, 2=BOARDED_ON_DUTY, 3=DISEMBARKING
var _boarded_vehicle_ref: Node3D = null

# Live schedule goal state (updated by LivingIslandAI when time phase / shift changes)
var goal_mode: String = "outdoor_spot" # outdoor_spot | outdoor_loop | indoor | offshore | volleyball
var goal_building_id: String = ""
var goal_slot_name: String = ""
var goal_activity: String = "idle"
var goal_alt_activity: String = "idle"
var goal_prop: String = "none"
var goal_alt_prop: String = "none"
var goal_pos: Vector3 = Vector3.ZERO
var goal_yaw: float = 0.0
var goal_move_anim: String = "walk"
var goal_move_speed: float = 2.4
var goal_patrol_radius: float = 2.2
var goal_loop_points: PackedVector3Array = PackedVector3Array()
var goal_loop_index: int = 0
var volleyball_team: int = -1 # 0 = West team, 1 = East team, -1 = not playing
var volleyball_slot_idx: int = -1

# Runtime state (zero per-frame heap allocations!)
var _rig: Dictionary = {}
var _visual_root: Node3D = null
var _nav_agent: NavigationAgent3D = null
var _bubble_label: Label3D = null
var _body_collider: CollisionShape3D = null
var _nav_map: RID = RID()

var _lod_tier: int = 0
var _staged_indoors: bool = false
var _is_visible_context: bool = true
var _saved_outdoor_pos: Vector3 = Vector3.ZERO
var _saved_outdoor_yaw: float = 0.0

# Real Door-Walking Transition State: 0 = outdoor, 1 = walking_to_door, 2 = inside_building
var _indoor_state: int = 0
var _last_door_pos: Vector3 = Vector3.ZERO
var _door_pause_timer: float = 0.0
var _door_walk_timeout: float = 0.0

var _anim_phase: float = 0.0
var _anim_accum: float = 0.0
var _move_accum: float = 0.0
var _lod0_pose_accum: float = 0.0
var _logic_accum: float = 0.0
var _npc_id_hash: int = 0
var _current_anim: String = "idle"
var _current_prop: String = "none"

var _micro_timer: float = 10.0
var _micro_stage: int = 0
var _micro_subtarget: Vector3 = Vector3.ZERO
var _using_micro_subtarget: bool = false

var _reaction_timer: float = 0.0
var _reaction_anim: String = ""
var _reaction_yaw: float = 0.0
var _pair_timer: float = 0.0
var _pair_yaw: float = 0.0
var _pair_is_listener: bool = false
var _bubble_timer: float = 0.0

var _vball_jump_t: float = 0.0
var _vball_jumping: bool = false
var _look_yaw_cur: float = 0.0
var _look_pitch_cur: float = 0.0
var _encouraged_day: int = -1
var _dialogue_cursor: int = 0

var _safe_velocity: Vector3 = Vector3.ZERO
var _has_safe_vel: bool = false
var _moving_speed: float = 0.0
var _cached_horiz_vel: Vector2 = Vector2.ZERO
var _is_phys_stationary: bool = true
var _wall_stuck_timer: float = 0.0
var _wall_stuck_count: int = 0
var _player_ref: Node3D = null
var _peer_npcs: Array[IslandNPC] = []
var _rng_seed: int = 1
var _current_seat_height: float = 0.46
var _current_slot_is_seated: bool = false

# V8.2.0 Family Cutscene Pose Override State (for FamilyLifeDirector)
var _in_family_scene: bool = false
var _family_scene_pose: String = ""
var _family_scene_saved_pos: Vector3 = Vector3.ZERO
var _family_scene_saved_yaw: float = 0.0
var _family_scene_saved_anim: String = "idle"
var _family_scene_saved_prop: String = "none"
var _family_scene_saved_seated: bool = false
var _family_scene_saved_seat_h: float = 0.46
var _family_scene_saved_staged: bool = false
var _family_scene_saved_vis: bool = true

# V15.0.0 Weekend Family Outing follow & Inbox direct-meeting cache (zero per-frame alloc!)
var _family_outing_follow: bool = false
var _family_outing_offset: Vector3 = Vector3.ZERO
var _family_outing_target_pos: Vector3 = Vector3.ZERO
var _family_outing_face_yaw: float = 0.0
var _family_outing_leader_speed: float = 0.0
var _family_outing_has_target: bool = false
var _family_outing_repath_accum: float = 0.0
var _last_inbox_meeting_result: Dictionary = {}

# V3.0 Wave 2 — Room-Local Indoor Walking & Living AI State (zero per-frame heap allocations!)
var _indoor_room_ref: Node3D = null
var _indoor_slots_cache: Array = []
var _indoor_current_slot_name: String = ""
var _indoor_target_slot_name: String = ""
var _indoor_slot_activity: String = ""
var _indoor_slot_alt_activity: String = ""
var _indoor_slot_prop: String = "none"
var _indoor_slot_alt_prop: String = "none"
var _indoor_slot_yaw: float = 0.0
var _indoor_move_state: int = 0 # 0 = at_slot, 1 = standing_up, 2 = walking_to_center, 3 = walking_to_slot
var _indoor_dwell_timer: float = 22.0
var _indoor_stand_timer: float = 0.0
var _indoor_cycle_count: int = 0
var _indoor_waypoint_pos: Vector3 = Vector3.ZERO
var _indoor_target_pos: Vector3 = Vector3.ZERO
var _indoor_target_yaw: float = 0.0
var _indoor_target_seat_height: float = 0.46
var _indoor_target_is_seated: bool = false
var _indoor_target_activity: String = "idle"
var _indoor_target_alt_activity: String = "idle"
var _indoor_target_prop: String = "none"
var _indoor_target_alt_prop: String = "none"
var _indoor_use_center_wp: bool = false
var _indoor_chat_cooldown: float = 10.0
var _indoor_chat_check_accum: float = 0.0
var _indoor_reply_timer: float = 0.0
var _indoor_reply_line: String = ""
var _indoor_reply_partner_pos: Vector3 = Vector3.ZERO
var _indoor_reply_partner_eye_h: float = 1.56
var _indoor_reply_anim: String = ""
var _indoor_reply_allow_bed: bool = false
var _indoor_special_chat_cd: float = 10.0
var _indoor_qa_seq: int = 0
var _indoor_pose_override_timer: float = 0.0
var _indoor_pose_override_anim: String = ""
var _indoor_intent_text: String = ""
var _indoor_walk_elapsed: float = 0.0
var _indoor_departing: bool = false
var _indoor_depart_timer: float = 0.0
var _indoor_depart_target: Vector3 = Vector3.ZERO
var _indoor_depart_building_id: String = ""
const MAX_INDOOR_WPS: int = 20
var _indoor_wp_list: PackedVector3Array = PackedVector3Array()
var _indoor_wp_count: int = 0
var _indoor_wp_idx: int = 0

# V3.0 Wave 4 — Weather-Reactive NPC State (Umbrella / Military Poncho / Shelter-Seeking AI)
var _uses_rain_poncho: bool = false
var _umbrella_color_idx: int = 0
var _weather_want_gear: String = "none"
var _weather_active_gear: String = "none"
var _weather_gear_delay: float = 0.0
var _weather_shelter_active: bool = false
var _weather_shelter_pos: Vector3 = Vector3.ZERO
var _weather_shelter_yaw: float = 0.0
var _weather_speed_mult: float = 1.0

# V6.7.0 World-Reactive Brain Director, Dynamic Multi-Target Gaze & Priority Reflex State (zero per-frame heap allocs!)
var _brain_director: NPCBrainDirector = null
var _frame_cam_pos: Vector3 = Vector3.ZERO
var _frame_cam_fwd: Vector3 = Vector3.ZERO
var _frame_cam_is_aerial: bool = false
var _frame_cam_is_indoors: bool = false
var _frame_cam_valid: bool = false
var _frame_cam_frame_id: int = -1

# V8.5.0 OPT-2: Shared static CapsuleShape3Ds for child/teen/adult NPCs (freed cleanly via clear_shared_shapes())
static var _shared_child_capsule: CapsuleShape3D = null
static var _shared_teen_capsule: CapsuleShape3D = null
static var _shared_adult_capsule: CapsuleShape3D = null


static func clear_shared_shapes() -> void:
	_shared_child_capsule = null
	_shared_teen_capsule = null
	_shared_adult_capsule = null
var _gaze_override_pos: Vector3 = Vector3.ZERO
var _gaze_override_timer: float = 0.0
var _gaze_override_priority: int = 0
var _reflex_mode: String = ""
var _reflex_priority: int = 0
var _reflex_timer: float = 0.0
var _reflex_delay: float = 0.0
var _reflex_target_pos: Vector3 = Vector3.ZERO
var _reflex_has_target: bool = false
var _reflex_look_pos: Vector3 = Vector3.ZERO
var _reflex_has_look: bool = false
var _reflex_pose: String = ""
var _reflex_bark: String = ""
var _reflex_arrived: bool = false
var _reflex_move_elapsed: float = 0.0
var _reflex_bark_shown: bool = false
var _reflex_prop: String = ""
var _reflex_seat_height: float = 0.0
var _reflex_seated: bool = false
var _reflex_want_seat: bool = false
var _reflex_seat_pos: Vector3 = Vector3.ZERO
var _reflex_seat_yaw: float = 0.0

# V6.8.0 Utility AI Needs, Strict Duty Lock & Episodic Memory (100% scalar, 0 per-frame heap allocs!)
var need_rest: float = 0.30
var need_social: float = 0.35
var need_refreshment: float = 0.30
var need_curiosity: float = 0.30
var duty_lock: float = 0.0

var last_event_tag: String = ""
var last_event_t: float = -999.0
var last_player_greet_t: float = -999.0
var mood_energy: float = 0.75
var _last_synced_sleep_mood: float = -1.0
var _was_sleeping_indoors: bool = false
var _last_event_spoken_t: float = -999.0
var _last_interact_rapport_t: float = -999.0
var _last_news_rapport_t: float = -999.0
var _last_greet_mem_tag: String = ""
var _last_greet_mem_t: float = -999.0

const RAIN_SHELTER_EAVES_CIVILIAN: Array[Vector3] = [
	Vector3(-30.5, 2.52, -172.0),  # Guest House porch
	Vector3(-218.5, 2.52, -198.0), # Open-Air Military-Civilian Canteen roof
	Vector3(-142.0, 2.52, -230.6), # School front eave
	Vector3(-219.0, 2.52, -212.6), # Cultural Hall veranda
	Vector3(-135.2, 2.48, -168.0), # Clinic front porch
	Vector3(-124.0, 2.48, -160.8), # Clinic Emergency Ambulance Canopy
	Vector3(-104.0, 2.48, -209.5), # House 1 eave
	Vector3(-124.0, 2.48, -209.5), # House 2 eave
	Vector3(-168.0, 2.48, -209.5), # House 3 eave
	Vector3(-104.0, 2.48, -180.5), # House 4 eave
	Vector3(-168.0, 2.48, -180.5), # House 5 eave
	Vector3(-192.5, 2.48, -196.0), # House 6 eave
	Vector3(-210.4, 2.48, -172.0), # House 7 eave
	Vector3(-188.0, 2.48, -179.6), # House 8 eave
	Vector3(-188.0, 2.48, -210.4), # House 9 eave
	Vector3(-124.0, 2.48, -133.6), # House 10 eave
	Vector3(-104.0, 2.48, -133.6), # House 11 eave
	Vector3(110.2, 2.62, -125.0),  # Commander Residence veranda
	Vector3(-56.0, 2.85, -35.5),   # Mainland Terminal veranda
	Vector3(-32.5, 2.85, -43.4),   # Mainland Port Waiting Pavilion
	Vector3(-174.0, 2.65, -120.0), # Seafood House awning
	Vector3(-83.0, 2.48, -179.0),  # Truong Sa Town Market Hall roof
	Vector3(0.0, 2.52, -203.5),    # HQ Command portico
	Vector3(118.0, 2.48, -223.2),  # Oil & Gas Operations HQ North porch
]

const RAIN_SHELTER_EAVES_MILITARY: Array[Vector3] = [
	Vector3(0.0, 2.52, -203.5),    # HQ Command portico
	Vector3(14.0, 2.52, -205.5),   # Commander Office wing
	Vector3(44.0, 2.52, -127.8),   # Logistics Warehouse eave
	Vector3(196.0, 2.65, -215.8),  # Marine Barracks veranda
	Vector3(-64.0, 2.52, -216.2),  # Radar Ops doorway
	Vector3(-84.0, 2.52, -261.5),  # UAV Ops front eave
	Vector3(-146.0, 2.52, -261.5), # UAV Barracks veranda
	Vector3(-116.0, 2.52, -276.0), # UAV Maintenance Hangar cover
]


func _ready() -> void:
	add_to_group("island_npcs")
	# Jolt Physics Layer Architecture: Layer 4 (bit 8) = NPCs; collide with World(1) + Player/Vehicles(2) + NPCs(8)
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = 0.35
	slide_on_ceiling = false

	_visual_root = get_node_or_null("VisualRoot") as Node3D
	_nav_agent = get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	_bubble_label = get_node_or_null("SpeechBubble") as Label3D
	_body_collider = get_node_or_null("CollisionShape3D") as CollisionShape3D

	if _body_collider == null:
		_body_collider = CollisionShape3D.new()
		_body_collider.name = "CollisionShape3D"
		add_child(_body_collider)

	# Unscaled direct-child CapsuleShape3D (NEVER under scaled _visual_root!) — shared static shapes for child/teen/adult
	var is_teen_body := (body_type == "teen_male" or body_type == "teen_female")
	if body_type == "child":
		if _shared_child_capsule == null:
			_shared_child_capsule = CapsuleShape3D.new()
			_shared_child_capsule.radius = 0.26
			_shared_child_capsule.height = 1.24
		_body_collider.shape = _shared_child_capsule
		_body_collider.position = Vector3(0.0, 0.62, 0.0)
	elif is_teen_body:
		if _shared_teen_capsule == null:
			_shared_teen_capsule = CapsuleShape3D.new()
			_shared_teen_capsule.radius = 0.29
			_shared_teen_capsule.height = 1.50
		_body_collider.shape = _shared_teen_capsule
		_body_collider.position = Vector3(0.0, 0.75, 0.0)
	else:
		if _body_collider.shape == null:
			if _shared_adult_capsule == null:
				_shared_adult_capsule = CapsuleShape3D.new()
				_shared_adult_capsule.radius = 0.32
				_shared_adult_capsule.height = 1.72
			_body_collider.shape = _shared_adult_capsule
		_body_collider.position = Vector3(0.0, 0.86, 0.0)

	if _visual_root == null:
		_visual_root = Node3D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

	if _nav_agent == null:
		_nav_agent = NavigationAgent3D.new()
		_nav_agent.name = "NavigationAgent3D"
		add_child(_nav_agent)

	_nav_agent.avoidance_enabled = true
	_nav_agent.radius = 0.34 if body_type == "child" else (0.38 if is_teen_body else 0.42)
	_nav_agent.height = 1.25 if body_type == "child" else (1.52 if is_teen_body else 1.75)
	_nav_agent.path_desired_distance = 0.48
	_nav_agent.target_desired_distance = 0.50
	_nav_agent.neighbor_distance = 4.6
	_nav_agent.max_neighbors = 6
	_nav_agent.time_horizon_agents = 1.0
	_nav_agent.time_horizon_obstacles = 0.9
	_nav_agent.max_speed = 5.2
	_nav_agent.avoidance_priority = 0.45 + float(_rng_seed % 5) * 0.06
	if not _nav_agent.velocity_computed.is_connected(_on_velocity_computed):
		_nav_agent.velocity_computed.connect(_on_velocity_computed)

	if _bubble_label == null:
		_bubble_label = Label3D.new()
		_bubble_label.name = "SpeechBubble"
		add_child(_bubble_label)
	_bubble_label.position = Vector3(0.0, 1.54 if body_type == "child" else (1.84 if is_teen_body else 2.08), 0.0)
	_bubble_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble_label.font_size = 20
	_bubble_label.pixel_size = 0.0026
	_bubble_label.outline_size = 6
	_bubble_label.modulate = Color(0.98, 0.99, 1.0, 1.0)
	_bubble_label.outline_modulate = Color(0.03, 0.09, 0.16, 0.96)
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.width = 420.0
	_bubble_label.visible = false
	_bubble_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Build smooth-skinned 25-bone Skeleton3D humanoid rig (cast_shadow = false for Metal 30/60 FPS Rule #1!)
	_npc_id_hash = absi(npc_id.hash())

	if _base_appearance_spec.is_empty() and not appearance_spec.is_empty():
		_base_appearance_spec = appearance_spec.duplicate(true)

	var rig_btype := body_type
	if npc_id == "fam_wife" and HumanoidRigHelper.RIG_PATHS.has("phuong_anh"):
		rig_btype = "phuong_anh"
		body_type = "phuong_anh"
	_rig = HumanoidRigHelper.build_character_rig(_visual_root, false, rig_btype)
	_gait_style = _resolve_npc_gait_style()
	if not _rig.is_empty():
		_rig["is_military"] = is_military
		_rig["idle_variant"] = _npc_id_hash % 5
		_rig["is_indoors"] = false
		if not _gait_style.is_empty():
			HumanoidRigHelper.set_gait_style(_rig, _gait_style)
	# Subtle natural individual height variation (+/-3%; Phuong Anh & Child GLBs preserve exact hero proportions!)
	var h_var := 1.0 if (npc_id == "fam_wife" or body_type == "phuong_anh") else (0.97 + float(_rng_seed % 7) * 0.010)
	_visual_root.scale = Vector3(h_var, h_var, h_var)

	if npc_id == "fam_wife":
		if GameState != null and GameState.has_signal("phuong_anh_outfit_changed"):
			if not GameState.phuong_anh_outfit_changed.is_connected(_on_phuong_anh_outfit_changed):
				GameState.phuong_anh_outfit_changed.connect(_on_phuong_anh_outfit_changed)
		sync_dynamic_outfit(GameState.time_of_day if GameState != null else 6.75, _get_effective_outfit_activity(), is_physically_outdoors())
	else:
		if not appearance_spec.is_empty():
			HumanoidRigHelper.apply_appearance(_rig, appearance_spec)
		if is_student:
			sync_student_outfit_and_backpack(GameState.time_of_day if GameState != null else 6.75)

	# V3.0 Wave 4: Pre-attach hidden 3D umbrella or military olive rain poncho once at spawn (0 runtime allocs!)
	# Weather changes are dispatched once centrally by LivingIslandAI._on_weather_changed (no duplicate signal!).
	_uses_rain_poncho = is_military or faction_group in ["military", "marine", "radar", "aviation", "sub_crew", "uav", "airfield_guard", "uav_battalion", "hq179", "coast_guard"]
	_umbrella_color_idx = _npc_id_hash % HumanoidRigHelper.UMBRELLA_COLORS.size()
	HumanoidRigHelper.prebuild_weather_gear(_rig, _umbrella_color_idx, _uses_rain_poncho)
	_enforce_npc_visual_hygiene()
	if GameState != null and (GameState.weather == "rain" or GameState.weather == "storm"):
		on_weather_changed(GameState.weather, true)

	_anim_phase = float(_rng_seed % 100) * 0.17
	_anim_accum = float(_npc_id_hash % 5) * (LOD1_ANIM_INTERVAL * 0.2)
	_outfit_sync_accum = float(_npc_id_hash % 10) * 0.1
	_blink_rng_step = absi(_rng_seed * 9176 + _npc_id_hash + 137)
	_blink_timer = 0.4 + fposmod(float(_rng_seed * 73 + (_npc_id_hash % 97)) * 0.11, 5.8)
	_blink_elapsed = -1.0
	_blink_value = 0.0
	_last_pushed_blink = -1.0
	_last_pushed_expr = -1
	_micro_timer = 7.0 + float(_rng_seed % 9)
	need_rest = 0.15 + float((_rng_seed * 13 + 7) % 51) * 0.01
	need_social = 0.15 + float((_rng_seed * 29 + 19) % 51) * 0.01
	need_refreshment = 0.15 + float((_rng_seed * 43 + 31) % 51) * 0.01
	need_curiosity = 0.15 + float((_rng_seed * 59 + 11) % 51) * 0.01
	mood_energy = clampf(0.62 + float((_rng_seed * 17) % 27) * 0.01, 0.55, 0.90)
	duty_lock = compute_duty_lock()
	_saved_outdoor_pos = global_position
	_saved_outdoor_yaw = rotation.y
	_last_door_pos = global_position
	_nav_map = get_world_3d().navigation_map if get_world_3d() != null else RID()
	_indoor_wp_list.resize(MAX_INDOOR_WPS)
	_indoor_wp_count = 0
	_indoor_wp_idx = 0


func _exit_tree() -> void:
	if GameState != null and GameState.has_signal("phuong_anh_outfit_changed"):
		if GameState.phuong_anh_outfit_changed.is_connected(_on_phuong_anh_outfit_changed):
			GameState.phuong_anh_outfit_changed.disconnect(_on_phuong_anh_outfit_changed)
	_brain_director = null
	_player_ref = null
	_boarded_vehicle_ref = null
	_peer_npcs.clear()
	_indoor_room_ref = null
	_indoor_slots_cache.clear()
	_indoor_wp_list.clear()
	_indoor_wp_count = 0
	_indoor_wp_idx = 0
	_indoor_reply_timer = 0.0
	_indoor_reply_line = ""
	_indoor_reply_anim = ""
	_indoor_reply_allow_bed = false
	_indoor_pose_override_timer = 0.0
	_indoor_pose_override_anim = ""
	_last_greet_mem_tag = ""
	_last_greet_mem_t = -999.0
	_was_sleeping_indoors = false
	_last_synced_sleep_mood = -1.0
	_indoor_intent_text = ""
	_family_outing_follow = false
	_family_outing_offset = Vector3.ZERO
	_family_outing_has_target = false
	_family_outing_leader_speed = 0.0
	_family_outing_repath_accum = 0.0
	_last_inbox_meeting_result.clear()


func _enforce_npc_visual_hygiene() -> void:
	if _visual_root == null:
		return
	var stack: Array[Node] = [_visual_root]
	var use_layer2 := _staged_indoors and InteriorManager != null and InteriorManager.has_method("is_live_layer_isolation_active") and bool(InteriorManager.call("is_live_layer_isolation_active"))
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is GeometryInstance3D:
			var gi := cur as GeometryInstance3D
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if gi.visibility_range_end <= 0.0 or gi.visibility_range_end > NPC_VISIBILITY_RANGE_END:
				gi.visibility_range_end = NPC_VISIBILITY_RANGE_END
			gi.visibility_range_end_margin = minf(18.0, gi.visibility_range_end * 0.25)
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		if use_layer2 and cur is VisualInstance3D:
			(cur as VisualInstance3D).layers = 2
		for ch in cur.get_children():
			stack.push_back(ch)


func _resolve_npc_gait_style() -> String:
	if body_type == "child" or is_child:
		return "child"
	var fstyle := str(appearance_spec.get("face_style", ""))
	if body_type == "monk_elder" or fstyle.begins_with("elder_"):
		return "elder"
	if body_type == "phuong_anh" or body_type == "female_adult" or body_type == "teen_female":
		return "female"
	if is_military:
		return "military"
	return ""


func _sync_rig_indoor_flag() -> void:
	if not _rig.is_empty():
		_rig["is_indoors"] = _staged_indoors or (_indoor_state == 2)


func _apply_npc_visibility_range(node: Node, max_dist: float) -> void:
	if node == null:
		return
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is GeometryInstance3D:
			var gi := cur as GeometryInstance3D
			if gi.visibility_range_end <= 0.0 or gi.visibility_range_end > max_dist:
				gi.visibility_range_end = max_dist
			gi.visibility_range_end_margin = minf(18.0, gi.visibility_range_end * 0.25)
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for ch in cur.get_children():
			stack.push_back(ch)


func _set_visual_layer_recursive(node: Node, layer_mask: int) -> void:
	if node == null:
		return
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is VisualInstance3D:
			(cur as VisualInstance3D).layers = layer_mask
		for ch in cur.get_children():
			stack.push_back(ch)


func _on_weather_changed(weather_name: String) -> void:
	on_weather_changed(weather_name, false)


func is_physically_outdoors() -> bool:
	if crew_duty_state == CREW_BOARDED_ON_DUTY or not visible:
		return false
	if _staged_indoors or _indoor_state == 2 or goal_mode == "offshore":
		return false
	return _is_visible_context


func is_fixed_guard_post() -> bool:
	if npc_id == "gate_guard_1" or npc_id == "gate_guard_2" or npc_id == "hq_guard_1" or npc_id == "hq_guard_2":
		return true
	return is_military and goal_prop == "rifle" and goal_mode == "outdoor_spot"


func _is_exact_podium_post(pos: Vector3) -> bool:
	if npc_id == "hq_guard_1" or npc_id == "hq_guard_2":
		return true
	return pos.distance_squared_to(BRIGADE_WEST_GATE_PODIUM) < 0.25


func _is_outdoor_canteen_seat(pos: Vector3) -> bool:
	var dx := pos.x - OUTDOOR_CANTEEN_CENTER.x
	var dz := pos.z - OUTDOOR_CANTEEN_CENTER.z
	return (dx * dx + dz * dz) <= 10.0 * 10.0


func _try_yield_occupied_canteen_seat() -> bool:
	if _player_ref == null or not is_instance_valid(_player_ref) or InteriorManager.is_inside_interior:
		return false
	if not _is_outdoor_canteen_seat(goal_pos):
		return false
	if not bool(_player_ref.get("is_sitting_chill")):
		return false
	var ppos := _player_ref.global_position
	if absf(ppos.y - goal_pos.y) >= 1.8:
		return false
	var pdx := ppos.x - goal_pos.x
	var pdz := ppos.z - goal_pos.z
	if pdx * pdx + pdz * pdz > 0.85 * 0.85:
		return false

	# Commander is sitting within 0.85m of our scheduled canteen seat -> yield cleanly to nearest adjacent open seat!
	var best_idx := -1
	var best_d2 := 1e12
	for s_idx in range(OUTDOOR_CANTEEN_SEATS.size()):
		var seat_dict: Dictionary = OUTDOOR_CANTEEN_SEATS[s_idx]
		var spos: Vector3 = seat_dict["pos"] as Vector3
		var spx := spos.x - ppos.x
		var spz := spos.z - ppos.z
		if spx * spx + spz * spz < 1.15 * 1.15:
			continue
		var occupied := false
		for pi in range(_peer_npcs.size()):
			var peer := _peer_npcs[pi]
			if peer == self or peer == null or not is_instance_valid(peer):
				continue
			if peer._staged_indoors or peer._indoor_state != 0:
				continue
			var n_dx := peer.global_position.x - spos.x
			var n_dz := peer.global_position.z - spos.z
			if n_dx * n_dx + n_dz * n_dz < 0.78 * 0.78:
				occupied = true
				break
			if peer.goal_mode == "outdoor_spot" and peer._current_slot_is_seated:
				var g_dx := peer.goal_pos.x - spos.x
				var g_dz := peer.goal_pos.z - spos.z
				if g_dx * g_dx + g_dz * g_dz < 0.78 * 0.78:
					occupied = true
					break
		if occupied:
			continue
		var adx := spos.x - goal_pos.x
		var adz := spos.z - goal_pos.z
		var ad2 := adx * adx + adz * adz
		if ad2 < best_d2:
			best_d2 = ad2
			best_idx = s_idx

	if best_idx >= 0:
		var chosen: Dictionary = OUTDOOR_CANTEEN_SEATS[best_idx]
		var cpos: Vector3 = chosen["pos"] as Vector3
		var cyaw: float = float(chosen["yaw"])
		goal_pos = cpos
		goal_yaw = cyaw
		_saved_outdoor_pos = cpos
		_saved_outdoor_yaw = cyaw
		_current_slot_is_seated = true
		_current_seat_height = 0.46
	else:
		var stand_pos := _snap_to_navmesh(OUTDOOR_CANTEEN_STAND_FALLBACK)
		goal_pos = stand_pos
		goal_yaw = atan2(-(OUTDOOR_CANTEEN_CENTER.x - stand_pos.x), -(OUTDOOR_CANTEEN_CENTER.z - stand_pos.z))
		_saved_outdoor_pos = goal_pos
		_saved_outdoor_yaw = goal_yaw
		goal_activity = "idle"
		goal_alt_activity = "patrol_talk"
		_current_slot_is_seated = false
		_current_seat_height = 0.46

	_is_phys_stationary = false
	_using_micro_subtarget = false
	if _nav_agent != null:
		_nav_agent.target_position = goal_pos
	return true


func on_weather_changed(weather_name: String, immediate: bool = false) -> void:
	var is_rainy := (weather_name == "rain" or weather_name == "storm")
	var strictly_indoors := (crew_duty_state == CREW_BOARDED_ON_DUTY) or _staged_indoors or (goal_mode == "indoor" and _indoor_state == 2) or goal_mode == "offshore"
	if strictly_indoors:
		_weather_want_gear = "none"
		_weather_gear_delay = 0.0
		_weather_shelter_active = false
		_weather_speed_mult = 1.0
		_set_active_weather_gear("none")
		return

	if is_rainy:
		if get_reflex_priority() > 0 and get_reflex_priority() <= 50:
			clear_brain_reflex()
		_weather_want_gear = "poncho" if _uses_rain_poncho else "umbrella"
		_weather_gear_delay = 0.0 if immediate else (0.5 + fposmod(float(_rng_seed * 37 + 11), 30.0) * 0.10)
		if immediate:
			_set_active_weather_gear(_weather_want_gear)
		if is_fixed_guard_post() or crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE:
			# Gate guards, rifle sentries & scrambling crews never stop for rain shelter!
			_weather_shelter_active = false
			_weather_speed_mult = 1.0
		else:
			_pick_nearest_rain_shelter()
			_weather_shelter_active = true
			_weather_speed_mult = 1.45
			if _nav_agent != null and _indoor_state != 1 and not (_is_reflex_active() and _reflex_has_target):
				_nav_agent.target_position = _weather_shelter_pos
	else:
		_weather_want_gear = "none"
		_weather_gear_delay = 0.0 if immediate else (1.0 + fposmod(float(_rng_seed * 29 + 7), 30.0) * 0.10)
		if immediate:
			_set_active_weather_gear("none")
		_weather_shelter_active = false
		_weather_speed_mult = 1.0
		if _nav_agent != null and not (_is_reflex_active() and _reflex_has_target):
			_nav_agent.target_position = goal_pos
	if npc_id == "fam_wife" and GameState != null:
		sync_dynamic_outfit(GameState.time_of_day, _get_effective_outfit_activity(), is_physically_outdoors())


func _set_active_weather_gear(mode: String) -> void:
	if _weather_active_gear == mode:
		return
	_weather_active_gear = mode
	HumanoidRigHelper.set_weather_gear(_rig, mode)


func get_nearest_shelter_pos() -> Vector3:
	var list: Array[Vector3] = RAIN_SHELTER_EAVES_MILITARY if _uses_rain_poncho else RAIN_SHELTER_EAVES_CIVILIAN
	var best_pt := list[0]
	var best_d2 := INF
	var px := global_position.x
	var pz := global_position.z
	for i in range(list.size()):
		var pt := list[i]
		var dx := pt.x - px
		var dz := pt.z - pz
		var d2 := dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best_pt = pt
	# Spread NPCs gently along the eave so they don't stack on one pixel
	var spread_x := (float(_rng_seed % 5) - 2.0) * 0.72
	var spread_z := (float((_rng_seed / 5) % 3) - 1.0) * 0.45
	return _snap_to_navmesh(best_pt + Vector3(spread_x, 0.0, spread_z))


func _pick_nearest_rain_shelter() -> void:
	var px := global_position.x
	var pz := global_position.z
	_weather_shelter_pos = get_nearest_shelter_pos()
	_weather_shelter_yaw = atan2(-(px - _weather_shelter_pos.x), -(pz - _weather_shelter_pos.z))


func _tick_weather_gear(delta: float) -> void:
	# STRICT RULE: NEVER hold an open umbrella or wear outdoor rain poncho inside any interior!
	if _staged_indoors or (goal_mode == "indoor" and _indoor_state == 2) or goal_mode == "offshore":
		if _weather_active_gear != "none":
			_set_active_weather_gear("none")
		return
	var is_rainy := GameState != null and (GameState.weather == "rain" or GameState.weather == "storm")
	if is_rainy and is_fixed_guard_post() and _weather_shelter_active:
		_weather_shelter_active = false
		_weather_speed_mult = 1.0
		if _nav_agent != null and _indoor_state == 0:
			_nav_agent.target_position = goal_pos
	var desired := ("poncho" if _uses_rain_poncho else "umbrella") if is_rainy else "none"
	if desired != _weather_want_gear:
		on_weather_changed(GameState.weather if GameState != null else "calm", false)
	if _weather_active_gear != _weather_want_gear:
		_weather_gear_delay -= delta
		if _weather_gear_delay <= 0.0:
			_set_active_weather_gear(_weather_want_gear)


func set_peer_npcs_ref(peers: Array[IslandNPC]) -> void:
	_peer_npcs = peers


func set_brain_director(dir: NPCBrainDirector) -> void:
	_brain_director = dir


func set_frame_camera_cache(cam_pos: Vector3, cam_fwd: Vector3, is_aerial: bool, is_indoors: bool) -> void:
	_frame_cam_pos = cam_pos
	_frame_cam_fwd = cam_fwd
	_frame_cam_is_aerial = is_aerial
	_frame_cam_is_indoors = is_indoors
	_frame_cam_valid = true
	_frame_cam_frame_id = Engine.get_process_frames()


func snap_point_to_navmesh(raw_pos: Vector3) -> Vector3:
	return _snap_to_navmesh(raw_pos)


func refresh_context_visibility() -> void:
	_frame_cam_valid = false
	_apply_context_visibility(_staged_indoors)


func set_gaze_override(world_pos: Vector3, duration: float, priority: int = 50) -> void:
	if duration <= 0.0 or not world_pos.is_finite():
		return
	if _gaze_override_timer > 0.0 and _gaze_override_priority > priority:
		return
	_gaze_override_pos = world_pos
	_gaze_override_timer = duration
	_gaze_override_priority = priority


func get_reflex_priority() -> int:
	return _reflex_priority if (_reflex_timer > 0.0 or _reflex_delay > 0.0) else 0


func get_reflex_mode() -> String:
	return _reflex_mode if (_reflex_timer > 0.0 or _reflex_delay > 0.0) else ""


func is_busy_locked() -> bool:
	if _family_outing_follow:
		return true
	if crew_duty_state == CREW_BOARDED_ON_DUTY or crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE:
		return true
	if _staged_indoors or _indoor_state != 0:
		return true
	if _is_bed_lying_pose(goal_activity) or _current_slot_is_seated:
		return true
	if _is_exact_exercise_station(goal_activity) or _is_exact_exercise_station(_current_anim):
		return true
	if goal_mode == "volleyball" or is_fixed_guard_post() or _is_exact_podium_post(goal_pos):
		return true
	return false


func record_episodic_event(tag: String, mood_delta: float = 0.0) -> void:
	if tag.is_empty():
		return
	var now_sec := float(Time.get_ticks_msec()) * 0.001
	last_event_tag = tag
	last_event_t = now_sec
	mood_energy = clampf(mood_energy + mood_delta, 0.15, 1.0)


func compute_duty_lock() -> float:
	if is_busy_locked():
		duty_lock = 1.0
		return 1.0
	if goal_mode != "outdoor_spot":
		duty_lock = 1.0
		return 1.0
	if is_fixed_guard_post() or _is_exact_podium_post(goal_pos):
		duty_lock = 1.0
		return 1.0
	if (
		faction_group == "airfield_guard"
		or faction_group == "hq_guard"
		or faction_group == "radar"
		or faction_group == "uav"
	):
		duty_lock = 1.0
		return 1.0
	if faction_group == "uav_battalion":
		if npc_id == "uav_crew_1":
			# Allow uav_crew_1 to participate in Utility AI 2.0 when ashore away from UAV Ops / Barracks gates!
			var dx_u1: float = goal_pos.x + 84.0
			var dz_u1: float = goal_pos.z + 261.8
			var dx_u2: float = goal_pos.x + 146.0
			var dz_u2: float = goal_pos.z + 261.8
			if (dx_u1 * dx_u1 + dz_u1 * dz_u1 <= 14.0 * 14.0) or (dx_u2 * dx_u2 + dz_u2 * dz_u2 <= 14.0 * 14.0):
				duty_lock = 1.0
				return 1.0
		else:
			duty_lock = 1.0
			return 1.0
	if faction_group == "sub_crew":
		# Unlock off-watch submariners when ashore away from Finger Pier 2 West / hatch so they join Utility AI 2.0!
		var sub_door_pos: Vector3 = _get_building_return_pos("submarine_interior", Vector3(144.2, 2.85, 52.0))
		var dx_s1: float = goal_pos.x - sub_door_pos.x
		var dz_s1: float = goal_pos.z - sub_door_pos.z
		var dx_s2: float = goal_pos.x - 144.2
		var dz_s2: float = goal_pos.z - 52.0
		if (dx_s1 * dx_s1 + dz_s1 * dz_s1 <= 14.0 * 14.0) or (dx_s2 * dx_s2 + dz_s2 * dz_s2 <= 14.0 * 14.0):
			duty_lock = 1.0
			return 1.0
	if (
		npc_id == "gate_guard_1"
		or npc_id == "gate_guard_2"
		or npc_id == "hq_guard_1"
		or npc_id == "hq_guard_2"
		or npc_id == "hq_guard_3"
		or npc_id == "hq_guard_4"
	):
		duty_lock = 1.0
		return 1.0
	# Lock fixed service/performance/emergency roles so Utility AI never pulls them off station!
	if npc_id == "cafe_owner":
		var dx_cf: float = goal_pos.x - OUTDOOR_CANTEEN_CENTER.x
		var dz_cf: float = goal_pos.z - OUTDOOR_CANTEEN_CENTER.z
		var at_canteen_bar: bool = (dx_cf * dx_cf + dz_cf * dz_cf <= 12.0 * 12.0)
		if (
			goal_activity == "cook_stir_2hand"
			or goal_activity == "carry_meal_tray"
			or goal_activity == "barista"
			or goal_alt_activity == "carry_meal_tray"
			or at_canteen_bar
		):
			duty_lock = 1.0
			return 1.0
	if npc_id == "lib_guitar" and (goal_activity == "play_guitar" or _current_anim == "play_guitar"):
		duty_lock = 1.0
		return 1.0
	if npc_id == "med_medic" and goal_activity == "inspect_cargo":
		var dx_mc: float = goal_pos.x + 124.0
		var dz_mc: float = goal_pos.z + 160.8
		if dx_mc * dx_mc + dz_mc * dz_mc <= 22.0 * 22.0:
			duty_lock = 1.0
			return 1.0
	if (
		goal_building_id == "radar_ops"
		or goal_building_id == "s400_ops_nw"
		or goal_building_id == "s400_ops_ne"
		or goal_building_id == "bastion_ops"
		or goal_building_id == "aewc_bunker"
		or goal_building_id == "uav_ops"
	):
		duty_lock = 1.0
		return 1.0
	if goal_prop == "rifle" or goal_activity == "salute" or goal_activity == "climb_obstacle" or goal_activity == "repair_weld":
		duty_lock = 1.0
		return 1.0
	if goal_activity == "meditate_pray" and goal_patrol_radius <= 0.15:
		duty_lock = 1.0
		return 1.0
	if faction_group == "market_vendor" and (goal_activity == "sort_fish" or goal_activity == "cook_stir"):
		duty_lock = 1.0
		return 1.0
	if faction_group == "marine" and GameState != null and GameState.time_of_day >= 13.5 and GameState.time_of_day < 14.85:
		duty_lock = 1.0
		return 1.0
	# Lock night-shift officers (22:00..05:00) on flightline/apron or naval pier watch!
	if is_military and GameState != null:
		var hr_lock: float = GameState.time_of_day
		if hr_lock >= 22.0 or hr_lock < 5.0:
			var on_night_watch_zone: bool = (
				goal_pos.z <= -245.0
				or goal_pos.z >= 10.0
				or goal_pos.x >= 340.0
				or faction_group == "aviation"
				or faction_group == "coast_guard"
				or faction_group == "hq179"
			)
			if on_night_watch_zone:
				duty_lock = 1.0
				return 1.0
	if _brain_director != null and is_instance_valid(_brain_director):
		if _brain_director.is_duty_order_locked_for_npc(self):
			duty_lock = 1.0
			return 1.0
		duty_lock = 0.0
		return 0.0
	var p_node := get_parent()
	if p_node != null:
		if p_node.has_method("is_combat_alert_active") and bool(p_node.call("is_combat_alert_active")):
			duty_lock = 1.0
			return 1.0
		if p_node.has_method("get_active_garrison_order"):
			var g_ord := str(p_node.call("get_active_garrison_order"))
			if g_ord == "combat_alert" or g_ord == "flag_parade" or (g_ord == "brigade_training" and is_military):
				duty_lock = 1.0
				return 1.0
	duty_lock = 0.0
	return 0.0


func _is_reflex_seat_pose(pose_name: String) -> bool:
	if HumanoidRigHelper.is_seated_activity(pose_name):
		return true
	return (
		pose_name == "drink_tea"
		or pose_name == "sit_talk"
		or pose_name == "sit_chair"
		or pose_name == "sit_idle_relaxed"
		or pose_name == "pour_tea_seated"
		or pose_name == "play_chess_seated"
		or pose_name == "raise_hand_class"
		or pose_name == "read_book"
		or pose_name == "read_book_2hand"
		or pose_name == "check_phone"
		or pose_name == "sit_phone"
		or pose_name == "study_write"
	)


func _lock_onto_reflex_seat() -> void:
	if not _reflex_want_seat:
		return
	_reflex_arrived = true
	_reflex_seated = true
	global_position = _reflex_seat_pos
	rotation.y = _reflex_seat_yaw
	velocity = Vector3.ZERO
	_cached_horiz_vel = Vector2.ZERO
	_moving_speed = 0.0
	_is_phys_stationary = true
	_wall_stuck_timer = 0.0
	_wall_stuck_count = 0
	if _nav_agent != null and _nav_agent.avoidance_enabled:
		_nav_agent.set_velocity(Vector3.ZERO)
	_sync_collider_enabled()


func _stand_up_from_reflex_seat() -> void:
	if not _reflex_seated:
		return
	var fwd_x := -sin(_reflex_seat_yaw)
	var fwd_z := -cos(_reflex_seat_yaw)
	var stand_raw := Vector3(_reflex_seat_pos.x + fwd_x * 0.78, _reflex_seat_pos.y, _reflex_seat_pos.z + fwd_z * 0.78)
	var stand_safe := _snap_to_navmesh(stand_raw)
	if stand_safe.y < 2.22:
		stand_safe.y = maxf(_reflex_seat_pos.y, 2.48)
	global_position = stand_safe
	velocity = Vector3.ZERO
	_cached_horiz_vel = Vector2.ZERO
	_moving_speed = 0.0
	_is_phys_stationary = true
	_reflex_seated = false
	_reflex_want_seat = false
	_reflex_seat_height = 0.0
	_sync_collider_enabled()


func _is_reflex_active() -> bool:
	return _reflex_timer > 0.0 and _reflex_delay <= 0.0


func _is_reflex_blocked(mode: String, priority: int) -> bool:
	if mode.is_empty():
		return true
	if crew_duty_state == CREW_BOARDED_ON_DUTY or crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE:
		return true
	if _is_bed_lying_pose(goal_activity) or (_staged_indoors and _is_bed_lying_pose(_indoor_slot_activity)):
		return true
	if _is_exact_exercise_station(_current_anim) or _is_exact_exercise_station(goal_activity):
		return true
	if _staged_indoors:
		if mode != "photo_mode":
			return true
	else:
		if not _is_visible_context:
			return true
		if goal_mode == "offshore" or (goal_mode == "indoor" and _indoor_state == 2):
			return true
		if _indoor_state == 1 and priority < 90:
			return true
		if goal_mode == "volleyball" and priority < 100:
			return true
		if (mode == "vehicle_evade" or mode == "combat_shelter" or mode == "storm_shelter") and (is_fixed_guard_post() or _is_exact_podium_post(goal_pos) or _current_slot_is_seated or goal_mode == "volleyball"):
			return true
	if (_reflex_timer > 0.0 or _reflex_delay > 0.0) and _reflex_mode != mode and _reflex_priority > priority:
		return true
	return false


func apply_brain_reflex(
	mode: String,
	priority: int,
	duration: float,
	target_pos: Vector3 = Vector3.INF,
	look_pos: Vector3 = Vector3.INF,
	pose_name: String = "",
	bark_text: String = "",
	delay_sec: float = 0.0,
	prop_override: String = "",
	seat_height_override: float = 0.0
) -> bool:
	if _is_reflex_blocked(mode, priority):
		return false

	var allow_target := target_pos.is_finite() and not _staged_indoors and not _current_slot_is_seated and not is_fixed_guard_post() and not _is_exact_podium_post(goal_pos) and goal_mode != "volleyball"
	var want_seat := allow_target and seat_height_override > 0.05 and _is_reflex_seat_pose(pose_name)
	var same_mode_active := (_reflex_mode == mode) and (_reflex_timer > 0.0 or _reflex_delay > 0.0)
	if same_mode_active:
		_reflex_priority = maxi(_reflex_priority, priority)
		_reflex_timer = maxf(_reflex_timer, maxf(duration, 0.1))
		if look_pos.is_finite():
			_reflex_has_look = true
			_reflex_look_pos = look_pos
		if not pose_name.is_empty():
			_reflex_pose = pose_name
		if not prop_override.is_empty():
			_reflex_prop = prop_override
		if allow_target:
			if want_seat:
				_reflex_want_seat = true
				_reflex_seat_height = seat_height_override
				_reflex_seat_pos = target_pos
				if look_pos.is_finite():
					var ldx_s := look_pos.x - target_pos.x
					var ldz_s := look_pos.z - target_pos.z
					if ldx_s * ldx_s + ldz_s * ldz_s > 0.0004:
						_reflex_seat_yaw = atan2(-ldx_s, -ldz_s)
				var sfwd_x := -sin(_reflex_seat_yaw)
				var sfwd_z := -cos(_reflex_seat_yaw)
				var app_raw := Vector3(target_pos.x + sfwd_x * 0.75, target_pos.y, target_pos.z + sfwd_z * 0.75)
				var app_snap := _snap_to_navmesh(app_raw)
				_reflex_has_target = true
				_reflex_target_pos = app_snap
				if not _reflex_seated:
					var dxa := app_snap.x - global_position.x
					var dza := app_snap.z - global_position.z
					var dxs := _reflex_seat_pos.x - global_position.x
					var dzs := _reflex_seat_pos.z - global_position.z
					if (dxa * dxa + dza * dza <= 0.85 * 0.85) or (dxs * dxs + dzs * dzs <= 1.25 * 1.25):
						_lock_onto_reflex_seat()
					else:
						_reflex_arrived = false
						if _reflex_delay <= 0.0 and _nav_agent != null:
							_nav_agent.target_position = app_snap
			else:
				var snapped_t := _snap_to_navmesh(target_pos)
				if (not _reflex_has_target) or _reflex_target_pos.distance_squared_to(snapped_t) > 1.44 or _reflex_move_elapsed < 0.15:
					_reflex_has_target = true
					_reflex_target_pos = snapped_t
					if mode == "vehicle_evade":
						_reflex_move_elapsed = 0.0
						_wall_stuck_timer = 0.0
					var dx_c := snapped_t.x - global_position.x
					var dz_c := snapped_t.z - global_position.z
					var arr_c := 0.24 if mode == "utility_social" else 0.75
					_reflex_arrived = (dx_c * dx_c + dz_c * dz_c <= arr_c * arr_c)
					if not _reflex_arrived and _reflex_delay <= 0.0 and _nav_agent != null:
						_nav_agent.target_position = snapped_t
		if not bark_text.is_empty() and bark_text != _reflex_bark:
			_reflex_bark = bark_text
			if _reflex_delay <= 0.0:
				_reflex_bark_shown = true
				show_speech_bubble(_reflex_bark, minf(maxf(_reflex_timer, 2.8), 4.6))
		return true

	# Switching reflex modes: cleanly stand up off any utility bench & release reservation before installing new reflex!
	var prev_mode_was_seat := (_reflex_mode == "utility_seat") or _reflex_seated
	if _reflex_seated:
		_stand_up_from_reflex_seat()
	if prev_mode_was_seat and _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.release_npc_seat(self)

	_reflex_mode = mode
	_reflex_priority = priority
	_reflex_timer = maxf(duration, 0.1)
	_reflex_delay = maxf(delay_sec, 0.0)
	_reflex_has_target = allow_target
	_reflex_has_look = look_pos.is_finite()
	_reflex_look_pos = look_pos if _reflex_has_look else Vector3.ZERO
	_reflex_pose = pose_name
	_reflex_bark = bark_text
	_reflex_prop = prop_override
	_reflex_want_seat = want_seat
	_reflex_seat_height = seat_height_override if want_seat else 0.0
	_reflex_seated = false
	if want_seat:
		_reflex_seat_pos = target_pos
		if look_pos.is_finite():
			var ldx_n := look_pos.x - target_pos.x
			var ldz_n := look_pos.z - target_pos.z
			if ldx_n * ldx_n + ldz_n * ldz_n > 0.0004:
				_reflex_seat_yaw = atan2(-ldx_n, -ldz_n)
			else:
				_reflex_seat_yaw = rotation.y
		else:
			_reflex_seat_yaw = rotation.y
		var nfwd_x := -sin(_reflex_seat_yaw)
		var nfwd_z := -cos(_reflex_seat_yaw)
		_reflex_target_pos = Vector3(target_pos.x + nfwd_x * 0.75, target_pos.y, target_pos.z + nfwd_z * 0.75)
	else:
		_reflex_seat_pos = Vector3.ZERO
		_reflex_seat_yaw = 0.0
		_reflex_target_pos = target_pos if allow_target else Vector3.ZERO
	_reflex_arrived = not allow_target
	_reflex_move_elapsed = 0.0
	_reflex_bark_shown = false

	if _reflex_delay <= 0.0:
		_activate_pending_reflex()
	return true


func _activate_pending_reflex() -> void:
	_reflex_delay = 0.0
	_using_micro_subtarget = false
	_pair_timer = 0.0
	if _reflex_priority >= 90:
		_reaction_timer = 0.0
	if _reflex_has_target:
		_reflex_target_pos = _snap_to_navmesh(_reflex_target_pos)
		var dx_a := _reflex_target_pos.x - global_position.x
		var dz_a := _reflex_target_pos.z - global_position.z
		if _reflex_want_seat:
			var dx_s := _reflex_seat_pos.x - global_position.x
			var dz_s := _reflex_seat_pos.z - global_position.z
			if (dx_a * dx_a + dz_a * dz_a <= 0.85 * 0.85) or (dx_s * dx_s + dz_s * dz_s <= 1.25 * 1.25):
				_lock_onto_reflex_seat()
			else:
				_reflex_arrived = false
				if _nav_agent != null:
					_nav_agent.target_position = _reflex_target_pos
		else:
			var arr_a := 0.24 if _reflex_mode == "utility_social" else 0.75
			_reflex_arrived = (dx_a * dx_a + dz_a * dz_a <= arr_a * arr_a)
			if not _reflex_arrived and _nav_agent != null:
				_nav_agent.target_position = _reflex_target_pos
	else:
		_reflex_arrived = true
	if not _reflex_bark.is_empty() and not _reflex_bark_shown:
		_reflex_bark_shown = true
		show_speech_bubble(_reflex_bark, minf(maxf(_reflex_timer, 2.8), 4.6))


func clear_brain_reflex(mode: String = "") -> void:
	if _reflex_mode.is_empty() and _reflex_timer <= 0.0 and _reflex_delay <= 0.0 and not _reflex_seated:
		return
	if not mode.is_empty() and _reflex_mode != mode:
		return
	var was_seat_mode := (_reflex_mode == "utility_seat") or _reflex_seated
	if _reflex_seated:
		_stand_up_from_reflex_seat()
	_reflex_mode = ""
	_reflex_priority = 0
	_reflex_timer = 0.0
	_reflex_delay = 0.0
	_reflex_target_pos = Vector3.ZERO
	_reflex_has_target = false
	_reflex_look_pos = Vector3.ZERO
	_reflex_has_look = false
	_reflex_pose = ""
	_reflex_bark = ""
	_reflex_prop = ""
	_reflex_seat_height = 0.0
	_reflex_seated = false
	_reflex_want_seat = false
	_reflex_seat_pos = Vector3.ZERO
	_reflex_seat_yaw = 0.0
	_reflex_arrived = false
	_reflex_move_elapsed = 0.0
	_reflex_bark_shown = false
	if was_seat_mode and _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.release_npc_seat(self)
	if _nav_agent != null and not _staged_indoors:
		var restore_pos := _weather_shelter_pos if (_weather_shelter_active and _indoor_state != 1) else goal_pos
		_nav_agent.target_position = restore_pos


func swap_appearance(new_spec: Dictionary) -> void:
	if new_spec.is_empty():
		return
	appearance_spec = new_spec.duplicate(true)
	if not _rig.is_empty():
		HumanoidRigHelper.apply_appearance(_rig, appearance_spec)
		_enforce_npc_visual_hygiene()
		_last_pushed_blink = -1.0
		_last_pushed_expr = -1


func reset_personnel_runtime_state() -> void:
	rank_code = ""
	assigned_post_id = ""
	promoted_count = 0
	reset_family_outing_state()
	_last_inbox_meeting_result.clear()
	if crew_duty_state == CREW_BOARDED_ON_DUTY:
		collision_layer = 8
		visible = true
	crew_duty_state = CREW_ASHORE_FREE
	_boarded_vehicle_ref = null
	var cleaned := PackedStringArray()
	for existing_ln in dialogue_pool:
		if existing_ln.begins_with(PROMO_THANK_YOU_PREFIX):
			continue
		cleaned.append(existing_ln)
	dialogue_pool = cleaned
	_dialogue_cursor = _rng_seed % maxi(1, dialogue_pool.size())


## V15.0.0 Weekend "Ca Nha Cung Di Dao Dao" zero-alloc outdoor follow mode
func set_family_outing_follow(active: bool, offset_local: Vector3 = Vector3.ZERO) -> void:
	if active:
		_family_outing_follow = true
		_family_outing_offset = offset_local
		_family_outing_has_target = false
		_family_outing_leader_speed = 0.0
		_family_outing_repath_accum = 0.0
		clear_brain_reflex()
		_indoor_departing = false
		_indoor_depart_timer = 0.0
		_indoor_depart_building_id = ""
		_indoor_state = 0
		_current_slot_is_seated = false
		_current_seat_height = 0.46
		_weather_shelter_active = false
		_using_micro_subtarget = false
		_wall_stuck_timer = 0.0
		_wall_stuck_count = 0
		if _staged_indoors:
			_staged_indoors = false
			_reset_indoor_walk_state()
			if InteriorManager != null and InteriorManager.has_method("unregister_live_layer_npc"):
				InteriorManager.call("unregister_live_layer_npc", self)
			else:
				_set_visual_layer_recursive(self, 1)
		goal_mode = "outdoor_spot"
		goal_building_id = ""
		goal_activity = "wife_greet_warm" if npc_id == "fam_wife" else "idle"
		goal_alt_activity = "wife_greet_warm" if npc_id == "fam_wife" else "wave"
		goal_prop = "none"
		goal_alt_prop = "none"
		goal_move_anim = "walk"
		goal_move_speed = 2.85
		goal_patrol_radius = 0.0
		_apply_context_visibility(false)
		duty_lock = compute_duty_lock()
		_sync_rig_indoor_flag()
		if GameState != null:
			sync_dynamic_outfit(GameState.time_of_day, goal_activity, true)
			if is_student:
				sync_student_outfit_and_backpack(GameState.time_of_day)
	else:
		reset_family_outing_state()


func is_family_outing_follow() -> bool:
	return _family_outing_follow


func set_family_outing_target(world_pos: Vector3, face_yaw: float, leader_speed: float = 0.0) -> void:
	_family_outing_target_pos = world_pos
	_family_outing_face_yaw = face_yaw
	_family_outing_leader_speed = maxf(0.0, leader_speed)
	_family_outing_has_target = true


func reset_family_outing_state() -> void:
	_family_outing_follow = false
	_family_outing_offset = Vector3.ZERO
	_family_outing_target_pos = Vector3.ZERO
	_family_outing_face_yaw = 0.0
	_family_outing_leader_speed = 0.0
	_family_outing_has_target = false
	_family_outing_repath_accum = 0.0
	duty_lock = compute_duty_lock()


# ==============================================================================
# V12.0.0 CREW BOARDING / SCRAMBLE / DISEMBARK & LIVE GPS / STATUS API
# ==============================================================================
static func _get_vehicle_display_name(vid: String) -> String:
	match vid:
		"hq179":
			return "Tàu Hộ vệ HQ-179"
		"csb8002":
			return "Tàu CSB 8002"
		"csb8005":
			return "Tàu CSB 8005"
		"ssn189":
			return "Tàu ngầm Kilo 636 HQ-182"
		"ec225":
			return "Trực thăng EC-225"
		"vn8618":
			return "Trực thăng VN-8618"
		"su30_8581":
			return "Tiêm kích Su-30MK2 8581"
		"su30_8582":
			return "Tiêm kích Su-30MK2 8582"
		"c295m":
			return "Máy bay C-295M 8901"
		"c295_aewc":
			return "Máy bay AEW&C 8904"
		"casa212":
			return "Máy bay CASA-212"
		"ka27pl":
			return "Trực thăng Ka-27PL 7543"
		"csb_sar":
			return "Trực thăng CSB SAR-01"
		"ambulance_115":
			return "Xe Cấp Cứu 115"
		_:
			return "phương tiện trực chiến"


static func _get_building_display_name(bldg_id: String) -> String:
	match bldg_id:
		"hq_command", "commander_office":
			return "Sở Chỉ Huy Đảo"
		"guest_house":
			return "Nhà Khách Quân Đội"
		"medical_clinic":
			return "Bệnh Viện Quân Dân Y"
		"logistics_warehouse":
			return "Kho Hậu Cần - Kỹ Thuật"
		"submarine_interior":
			return "Khoang Tàu ngầm HQ-182"
		"hq179_interior":
			return "Khoang Tàu HQ-179"
		"marine_barracks":
			return "Doanh Trại Lữ Đoàn 147"
		"radar_ops":
			return "Trạm Radar 11"
		"uav_ops":
			return "Trung tâm UAV"
		"air_terminal":
			return "Nhà Ga Hàng Không"
		"aewc_bunker":
			return "Hầm Chỉ Huy AEW&C"
		"bastion_ops":
			return "Hầm Tên Lửa Bastion-P"
		"s400_ops_nw", "s400_ops_ne":
			return "Hầm Tên Lửa S-400"
		"meteo_station":
			return "Trạm Khí Tượng"
		"lighthouse_tower":
			return "Hải Đăng Trường Sa"
		"library_hall":
			return "Nhà Văn Hóa"
		"oil_gas_hq":
			return "Trụ Sở Dầu Khí Biển Đông"
		"school":
			return "Trường Tiểu - Trung Học Trường Sa"
		"mainland_terminal":
			return "Nhà Chờ Cảng Đất Liền"
		"commander_home":
			return "Nhà Gia Đình Thủ Trưởng"
		_:
			return "Đơn vị trên đảo"


func _is_boarded_staged_in_active_submarine() -> bool:
	return (
		crew_duty_state == CREW_BOARDED_ON_DUTY
		and assigned_vehicle_id == "ssn189"
		and _staged_indoors
		and goal_building_id == "submarine_interior"
		and _indoor_room_ref != null
		and is_instance_valid(_indoor_room_ref)
	)


func _apply_underway_sub_station_goal() -> void:
	goal_mode = "indoor"
	goal_building_id = "submarine_interior"
	match npc_id:
		"sub_1":
			goal_slot_name = "torpedo_bay"
			goal_activity = "inspect_cargo"
			goal_alt_activity = "patrol_talk"
			goal_prop = "clipboard"
			goal_alt_prop = "wrench"
		"sub_2":
			goal_slot_name = "sub_cic_helm"
			goal_activity = "type_console"
			goal_alt_activity = "sit_talk"
			goal_prop = "none"
			goal_alt_prop = "none"
		"sub_3":
			goal_slot_name = "sub_cic_sonar"
			goal_activity = "type_console"
			goal_alt_activity = "sit_talk"
			goal_prop = "none"
			goal_alt_prop = "clipboard"
		"sub_4":
			goal_slot_name = "sub_galley_cook"
			goal_activity = "cook_stir_2hand"
			goal_alt_activity = "cook_stir_2hand"
			goal_prop = "cooking_pan"
			goal_alt_prop = "cooking_pan"
		"sub_6":
			goal_slot_name = "sub_cic_periscope"
			goal_activity = "inspect_cargo"
			goal_alt_activity = "patrol_talk"
			goal_prop = "clipboard"
			goal_alt_prop = "clipboard"
		_:
			goal_slot_name = "sub_reactor_watch"
			goal_activity = "inspect_cargo"
			goal_alt_activity = "patrol_talk"
			goal_prop = "clipboard"
			goal_alt_prop = "wrench"


func enter_boarded_on_duty(vehicle_ref: Node3D = null) -> void:
	clear_brain_reflex()
	clear_speech_bubble()
	_reaction_timer = 0.0
	_pair_timer = 0.0
	_gaze_override_timer = 0.0
	_gaze_override_priority = 0
	_indoor_departing = false
	_indoor_depart_timer = 0.0
	_indoor_depart_building_id = ""
	if _staged_indoors:
		_staged_indoors = false
		_reset_indoor_walk_state()
		if InteriorManager != null and InteriorManager.has_method("unregister_live_layer_npc"):
			InteriorManager.call("unregister_live_layer_npc", self)
		else:
			_set_visual_layer_recursive(self, 1)
	_current_slot_is_seated = false
	_indoor_state = 0
	_weather_shelter_active = false
	_set_active_weather_gear("none")
	crew_duty_state = CREW_BOARDED_ON_DUTY
	_boarded_vehicle_ref = vehicle_ref
	velocity = Vector3.ZERO
	_cached_horiz_vel = Vector2.ZERO
	_moving_speed = 0.0
	_is_phys_stationary = true
	_is_visible_context = false
	_lod_tier = 3
	visible = false
	if _visual_root != null:
		_visual_root.visible = false
	if _bubble_label != null:
		_bubble_label.visible = false
	collision_layer = 0
	if _body_collider != null:
		_body_collider.disabled = true
	if _nav_agent != null:
		_nav_agent.avoidance_enabled = false
		_has_safe_vel = false
	duty_lock = 1.0
	set_physics_process(false)
	if (
		assigned_vehicle_id == "ssn189"
		and InteriorManager != null
		and InteriorManager.is_inside_interior
		and InteriorManager.current_building_id == "submarine_interior"
		and InteriorManager.current_room != null
	):
		on_interior_context_changed("submarine_interior", [], InteriorManager.current_room)


func exit_boarded_disembark(spawn_pos: Vector3, yaw: float = 0.0) -> void:
	var was_boarded := (crew_duty_state == CREW_BOARDED_ON_DUTY)
	crew_duty_state = CREW_DISEMBARKING
	_boarded_vehicle_ref = null
	collision_layer = 8
	visible = true
	if _staged_indoors:
		_staged_indoors = false
		_reset_indoor_walk_state()
		if InteriorManager != null and InteriorManager.has_method("unregister_live_layer_npc"):
			InteriorManager.call("unregister_live_layer_npc", self)
		else:
			_set_visual_layer_recursive(self, 1)
	if was_boarded or global_position.y < 2.0 or global_position.distance_squared_to(spawn_pos) > 400.0:
		var safe_pos := _snap_to_navmesh(spawn_pos)
		global_position = safe_pos
		rotation.y = yaw
		_saved_outdoor_pos = safe_pos
		_saved_outdoor_yaw = yaw
		_last_door_pos = safe_pos
	_staged_indoors = false
	_indoor_state = 0
	_indoor_departing = false
	_indoor_depart_timer = 0.0
	_current_slot_is_seated = false
	velocity = Vector3.ZERO
	_cached_horiz_vel = Vector2.ZERO
	_moving_speed = 0.0
	_is_phys_stationary = true
	_apply_context_visibility(false)
	duty_lock = compute_duty_lock()


func get_live_duty_status_text() -> String:
	var veh_lbl := _get_vehicle_display_name(assigned_vehicle_id)
	if crew_duty_state == CREW_BOARDED_ON_DUTY:
		return "Đang trực chiến trên %s" % veh_lbl
	if crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE:
		return "Đang cơ động ra %s" % veh_lbl
	if crew_duty_state == CREW_DISEMBARKING:
		return "Vừa rời %s về nghỉ ngơi" % veh_lbl
	if goal_building_id == "hq_command" and (goal_slot_name.begins_with("meeting_chair_") or _indoor_current_slot_name.begins_with("meeting_chair_")):
		return "Đang dự giao ban Tầng 2 · Sở Chỉ Huy"
	if goal_mode == "indoor":
		var b_lbl := _get_building_display_name(goal_building_id)
		if _indoor_state == 1:
			return "Đang di chuyển tới %s" % b_lbl
		if _is_bed_lying_pose(goal_activity) or (_staged_indoors and _is_bed_lying_pose(_indoor_slot_activity)):
			return "Đang nghỉ ngơi tại %s" % b_lbl
		return "Đang trực tại %s" % b_lbl
	if goal_mode == "offshore":
		return "Đang làm nhiệm vụ ngoài khơi"
	if goal_mode == "volleyball":
		return "Đang giao lưu bóng chuyền 3v3"
	if is_fixed_guard_post():
		return "Đang trực gác tại chốt"
	if goal_move_anim == "squad_morning_jog":
		return "Đang rèn luyện thể lực buổi sáng"
	if not assigned_vehicle_id.is_empty():
		return "Đang trực dự bị bờ · %s" % veh_lbl
	return "Đang thực hiện nhiệm vụ trên đảo"


func get_gps_world_position() -> Vector3:
	if crew_duty_state == CREW_BOARDED_ON_DUTY and _boarded_vehicle_ref != null and is_instance_valid(_boarded_vehicle_ref):
		if _boarded_vehicle_ref.has_method("get_aircraft_world_pos"):
			var ac_v: Variant = _boarded_vehicle_ref.call("get_aircraft_world_pos")
			if ac_v is Vector3:
				var ac_p := ac_v as Vector3
				if ac_p.is_finite():
					return ac_p
		var vp := _boarded_vehicle_ref.global_position
		if vp.is_finite():
			return vp
	if _staged_indoors or (goal_mode == "indoor" and _indoor_state == 2):
		var fb := _saved_outdoor_pos if (_saved_outdoor_pos.is_finite() and _saved_outdoor_pos.y > -50.0) else _last_door_pos
		return _get_building_return_pos(goal_building_id, fb)
	if global_position.is_finite() and global_position.y > -50.0:
		return global_position
	return _saved_outdoor_pos


func apply_rank_update(new_rank_code: String, new_rank_label: String, new_role_title: String = "") -> void:
	if new_rank_code.is_empty():
		return
	var should_add_promo_line := (promoted_count > 0)

	rank_code = new_rank_code

	var clean_prefix := title_prefix.strip_edges()
	var clean_rank := new_rank_label.strip_edges()
	var clean_base := base_name.strip_edges()
	if not clean_base.is_empty() and not clean_rank.is_empty():
		if not clean_prefix.is_empty():
			if clean_rank.begins_with(clean_prefix):
				clean_prefix = ""
			elif clean_base.begins_with(clean_prefix):
				clean_base = clean_base.trim_prefix(clean_prefix).strip_edges()
		if clean_base.begins_with(clean_rank + " "):
			clean_base = clean_base.trim_prefix(clean_rank + " ").strip_edges()
		var qncn_tag := ""
		if is_qncn and not clean_rank.contains("QNCN") and not clean_base.begins_with("QNCN "):
			qncn_tag = "QNCN"
		var parts := PackedStringArray()
		if not clean_prefix.is_empty():
			parts.append(clean_prefix)
		parts.append(clean_rank)
		if not qncn_tag.is_empty():
			parts.append(qncn_tag)
		parts.append(clean_base)
		display_name = " ".join(parts)

	if not new_role_title.is_empty():
		role_title = new_role_title

	var cur_spec_rank := str(_base_appearance_spec.get("rank_code", appearance_spec.get("rank_code", "")))
	var cur_spec_qncn := bool(_base_appearance_spec.get("is_qncn", appearance_spec.get("is_qncn", false)))
	if cur_spec_rank != new_rank_code or cur_spec_qncn != is_qncn:
		if not _base_appearance_spec.is_empty():
			_base_appearance_spec["rank_code"] = new_rank_code
			_base_appearance_spec["is_qncn"] = is_qncn
		if _dyn_vball_team < 0:
			var updated_spec: Dictionary = appearance_spec.duplicate(true)
			updated_spec["rank_code"] = new_rank_code
			updated_spec["is_qncn"] = is_qncn
			swap_appearance(updated_spec)

	if should_add_promo_line and not clean_rank.is_empty():
		var promo_rank_str := ("%s QNCN" % clean_rank) if (is_qncn and not clean_rank.contains("QNCN")) else clean_rank
		var promo_line := "%s%s — xin hứa quyết tâm hoàn thành xuất sắc mọi nhiệm vụ bảo vệ Trường Sa!" % [PROMO_THANK_YOU_PREFIX, promo_rank_str]
		var rebuilt := PackedStringArray()
		rebuilt.append(promo_line)
		for existing_ln in dialogue_pool:
			if existing_ln.begins_with(PROMO_THANK_YOU_PREFIX):
				continue
			rebuilt.append(existing_ln)
		dialogue_pool = rebuilt
		_dialogue_cursor = 0
	else:
		var cleaned := PackedStringArray()
		var removed_any := false
		for existing_ln in dialogue_pool:
			if existing_ln.begins_with(PROMO_THANK_YOU_PREFIX):
				removed_any = true
				continue
			cleaned.append(existing_ln)
		if removed_any:
			dialogue_pool = cleaned
			_dialogue_cursor = _rng_seed % maxi(1, dialogue_pool.size())


func _get_family_scene_local_seat_height(pose_name: String) -> float:
	var scale_y := _visual_root.scale.y if _visual_root != null else 1.0
	if pose_name == "eat_meal":
		return 0.47 / maxf(scale_y, 0.5)
	if pose_name == "sit_watch_tv" or pose_name == "sit_talk" or pose_name == "sit_chair" or pose_name == "drink_tea":
		var seat_h := 0.535 if goal_building_id == "commander_home" else _current_seat_height
		return seat_h / maxf(scale_y, 0.5)
	return _get_local_seat_height()


func enter_family_scene_pose(world_pos: Vector3, yaw: float, pose_name: String) -> void:
	if not _in_family_scene:
		_family_scene_saved_pos = global_position
		_family_scene_saved_yaw = rotation.y
		_family_scene_saved_anim = _current_anim
		_family_scene_saved_prop = _current_prop
		_family_scene_saved_seated = _current_slot_is_seated
		_family_scene_saved_seat_h = _current_seat_height
		_family_scene_saved_staged = _staged_indoors
		_family_scene_saved_vis = _visual_root.visible if _visual_root != null else visible
	_in_family_scene = true
	_family_scene_pose = pose_name if not pose_name.is_empty() else "idle"

	clear_brain_reflex()
	clear_speech_bubble()
	_reaction_timer = 0.0
	_pair_timer = 0.0
	_gaze_override_timer = 0.0
	_gaze_override_priority = 0
	_indoor_departing = false
	_indoor_move_state = 0
	_moving_speed = 0.0
	velocity = Vector3.ZERO
	_cached_horiz_vel = Vector2.ZERO
	_is_phys_stationary = true

	if _nav_agent != null:
		_nav_agent.avoidance_enabled = false
		_has_safe_vel = false
	if _body_collider != null:
		_body_collider.disabled = true

	global_position = world_pos
	rotation.y = yaw
	visible = true
	if _visual_root != null:
		_visual_root.visible = true
		if InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.has_method("is_live_layer_isolation_active") and bool(InteriorManager.call("is_live_layer_isolation_active")):
			_set_visual_layer_recursive(_visual_root, 2)
	_set_active_weather_gear("none")
	_set_prop_safe("none")
	_current_anim = _family_scene_pose
	sync_dynamic_outfit(GameState.time_of_day if GameState != null else 19.0, _family_scene_pose, not _staged_indoors)
	if not _rig.is_empty():
		var f_seat_h := _get_family_scene_local_seat_height(_family_scene_pose)
		HumanoidRigHelper.apply_pose(_rig, _family_scene_pose, _anim_phase, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, f_seat_h, 0.016)
		_update_face_expression(0.016, _family_scene_pose, true, 0.0)
	set_physics_process(true)


func exit_family_scene_pose() -> void:
	if not _in_family_scene:
		return
	_in_family_scene = false
	_family_scene_pose = ""
	_current_slot_is_seated = _family_scene_saved_seated
	_current_seat_height = _family_scene_saved_seat_h
	_current_anim = _family_scene_saved_anim
	_set_prop_safe(_family_scene_saved_prop)
	if _staged_indoors:
		global_position = _family_scene_saved_pos
		rotation.y = _family_scene_saved_yaw
	_apply_context_visibility(_staged_indoors)
	_sync_collider_enabled()
	if _nav_agent != null:
		_nav_agent.avoidance_enabled = (not _staged_indoors and _lod_tier == 0)
	sync_dynamic_outfit(GameState.time_of_day if GameState != null else 19.0, _get_effective_outfit_activity(), is_physically_outdoors())


func force_stage_indoors_for_activity(
	building_id: String,
	room_node: Node3D,
	activity_slots: Array,
	slot_name: String,
	act: String,
	alt_act: String,
	prop: String
) -> bool:
	if building_id.is_empty() or room_node == null or not is_instance_valid(room_node):
		return false
	clear_brain_reflex()
	clear_speech_bubble()
	_indoor_departing = false
	_indoor_depart_timer = 0.0
	_indoor_depart_building_id = ""
	if not _staged_indoors:
		var door_fb := _get_building_return_pos(building_id, global_position)
		_saved_outdoor_pos = _snap_to_navmesh(door_fb) if _indoor_state == 2 else global_position
		_saved_outdoor_yaw = rotation.y
		_last_door_pos = door_fb
	goal_mode = "indoor"
	goal_building_id = building_id
	goal_slot_name = slot_name
	goal_activity = act
	goal_alt_activity = alt_act
	goal_prop = prop
	goal_alt_prop = prop
	_staged_indoors = true
	_indoor_state = 2
	velocity = Vector3.ZERO
	_cached_horiz_vel = Vector2.ZERO
	_is_phys_stationary = true
	_reset_indoor_walk_state()
	_indoor_room_ref = room_node
	if activity_slots.is_empty() and room_node.has_method("get_activity_slots"):
		_indoor_slots_cache = room_node.call("get_activity_slots")
	else:
		_indoor_slots_cache = activity_slots
	_place_at_interior_slot(_indoor_slots_cache, room_node)
	_apply_context_visibility(true)
	if InteriorManager != null and InteriorManager.has_method("is_live_layer_isolation_active") and bool(InteriorManager.call("is_live_layer_isolation_active")):
		if InteriorManager.has_method("register_live_layer_npc"):
			InteriorManager.call("register_live_layer_npc", self)
		else:
			_set_visual_layer_recursive(self, 2)
	_set_active_weather_gear("none")
	_sync_rig_indoor_flag()
	_current_anim = _sanitize_seated_anim(_indoor_slot_activity)
	_set_prop_safe(_indoor_slot_prop)
	sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, _current_anim, false)
	if is_student:
		sync_student_outfit_and_backpack(GameState.time_of_day)
	if not _rig.is_empty():
		var eff_seat_h := _get_local_seat_height()
		HumanoidRigHelper.apply_pose(_rig, _current_anim, _anim_phase, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, eff_seat_h)
	_sync_collider_enabled()
	return true


func _get_effective_outfit_activity() -> String:
	if _in_family_scene and not _family_scene_pose.is_empty():
		return _family_scene_pose
	if _staged_indoors and not _indoor_slot_activity.is_empty():
		return _indoor_slot_activity
	if not _current_anim.is_empty() and _current_anim != "idle":
		return _current_anim
	return goal_activity


func _on_phuong_anh_outfit_changed(_outfit_id: String) -> void:
	if npc_id != "fam_wife" or _rig.is_empty():
		return
	var hr := GameState.time_of_day if GameState != null else 8.0
	sync_dynamic_outfit(hr, _get_effective_outfit_activity(), is_physically_outdoors())


func _build_phuong_anh_outfit_spec(outfit_id: String, show_sun_hat: bool, show_straw_bag: bool, show_apron: bool) -> Dictionary:
	match outfit_id:
		"pa_ao_dai":
			return {
				"face_style": "phuong_anh",
				"skin_tone": "phuong_anh",
				"uniform_style": "pa_ao_dai",
				"shirt": Color(0.98, 0.99, 1.0),
				"trousers": Color(0.95, 0.97, 0.99),
				"shoes": Color(0.86, 0.78, 0.70),
				"hair": Color(0.08, 0.07, 0.07),
				"accent": Color(0.92, 0.80, 0.42),
				"short_sleeves": false,
				"shorts": false,
				"gear": "pa_ao_dai",
				"hair_style": "pa_flowing_wave",
				"hat": "none",
				"hat_color": Color.WHITE,
				"straw_bag": false,
				"apron_visible": false,
				"gait_style": "female",
			}
		"pa_island_midi":
			return {
				"face_style": "phuong_anh",
				"skin_tone": "phuong_anh",
				"uniform_style": "pa_island_midi",
				"shirt": Color(0.98, 0.99, 1.0),
				"trousers": Color(0.92, 0.95, 0.98),
				"shoes": Color(0.74, 0.56, 0.38),
				"hair": Color(0.08, 0.07, 0.07),
				"accent": Color(0.90, 0.76, 0.48),
				"short_sleeves": true,
				"shorts": true,
				"gear": "pa_island_midi",
				"hair_style": "pa_flowing_wave",
				"hat": "sun_hat_wide" if show_sun_hat else "none",
				"hat_color": Color(0.92, 0.84, 0.66),
				"straw_bag": show_straw_bag,
				"apron_visible": false,
				"gait_style": "female",
			}
		"pa_home_chef":
			return {
				"face_style": "phuong_anh",
				"skin_tone": "phuong_anh",
				"uniform_style": "pa_home_chef",
				"shirt": Color(0.98, 0.98, 0.98),
				"trousers": Color(0.30, 0.35, 0.44),
				"shoes": Color(0.84, 0.80, 0.76),
				"hair": Color(0.08, 0.07, 0.07),
				"accent": Color(0.88, 0.62, 0.48),
				"short_sleeves": true,
				"shorts": false,
				"gear": "pa_home_chef",
				"hair_style": "pa_updo_bun",
				"hat": "none",
				"hat_color": Color.WHITE,
				"straw_bag": false,
				"apron_visible": show_apron,
				"gait_style": "female",
			}
		_:
			# pa_evening_silk
			return {
				"face_style": "phuong_anh",
				"skin_tone": "phuong_anh",
				"uniform_style": "pa_evening_silk",
				"shirt": Color(0.98, 0.98, 1.0),
				"trousers": Color(0.76, 0.70, 0.88),
				"shoes": Color(0.86, 0.82, 0.88),
				"hair": Color(0.08, 0.07, 0.07),
				"accent": Color(0.86, 0.78, 0.94),
				"short_sleeves": false,
				"shorts": false,
				"gear": "none",
				"hair_style": "pa_flowing_wave",
				"hat": "none",
				"hat_color": Color.WHITE,
				"straw_bag": false,
				"apron_visible": false,
				"gait_style": "female",
			}


func _build_volleyball_appearance_spec(team: int) -> Dictionary:
	var src: Dictionary = _base_appearance_spec if not _base_appearance_spec.is_empty() else appearance_spec
	var is_red := (team == 0)
	var out: Dictionary = {
		"face_style": str(src.get("face_style", "")),
		"skin_tone": str(src.get("skin_tone", "medium")),
		"uniform_style": "civ_volleyball_red" if is_red else "civ_volleyball_blue",
		"shirt": Color(0.98, 0.98, 0.98),
		"trousers": Color(0.14, 0.18, 0.28) if is_red else Color(0.10, 0.16, 0.26),
		"shoes": Color(0.92, 0.94, 0.96),
		"hair": src.get("hair", Color(0.08, 0.07, 0.07)),
		"accent": Color(0.90, 0.22, 0.24) if is_red else Color(0.20, 0.48, 0.86),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
		"hat_color": Color.WHITE,
		"hair_style": str(src.get("hair_style", "")),
		"gear": "none",
		"rank_code": "",
		"is_qncn": false,
		"gait_style": _gait_style,
	}
	return out


func sync_dynamic_outfit(hour: float, activity: String, is_outdoors: bool) -> void:
	if _rig.is_empty():
		return

	# 1. Wife Phương Anh (4-outfit Commander override + dynamic time/activity/location + apron/sunhat/straw bag!)
	if npc_id == "fam_wife":
		var override_id := GameState.phuong_anh_outfit_override if GameState != null else "auto"
		var chosen_outfit := "pa_island_midi"
		if override_id != "auto" and GameState != null and GameState.PHUONG_ANH_OUTFIT_IDS.has(override_id):
			chosen_outfit = override_id
		else:
			if _is_bed_lying_pose(activity) or activity == "sleep_cuddle_wife":
				chosen_outfit = "pa_evening_silk"
			else:
				var dx_p := global_position.x - PAGODA_POS_XZ.x
				var dz_p := global_position.z - PAGODA_POS_XZ.y
				var near_pagoda := is_outdoors and (dx_p * dx_p + dz_p * dz_p <= PAGODA_RADIUS_SQ)
				var dx_m := global_position.x - MONUMENT_POS_XZ.x
				var dz_m := global_position.z - MONUMENT_POS_XZ.y
				var near_monument := is_outdoors and (dx_m * dx_m + dz_m * dz_m <= MONUMENT_RADIUS_SQ)
				var is_ceremony := (IslandCommandManager != null and IslandCommandManager.active_garrison_order == "flag_parade") or activity == "incense_bow"
				if near_pagoda or near_monument or is_ceremony or (hour >= 6.0 and hour < 7.5):
					chosen_outfit = "pa_ao_dai"
				elif (hour >= 11.25 and hour < 13.5) or (hour >= 18.5 and hour < 21.0):
					chosen_outfit = "pa_home_chef"
				elif (not is_outdoors) and (activity.begins_with("cook_stir") or activity == "wife_tie_apron") and hour >= 17.5 and hour < 21.0:
					chosen_outfit = "pa_home_chef"
				elif hour >= 7.5 and hour < 18.5:
					chosen_outfit = "pa_island_midi"
				else:
					chosen_outfit = "pa_evening_silk"

		var is_sunny_calm := (GameState == null) or (GameState.weather == "calm" and GameState.rain_factor < 0.1 and GameState.storm_factor < 0.1)
		var show_sun_hat := (chosen_outfit == "pa_island_midi") and is_outdoors and is_sunny_calm and (hour >= 9.5 and hour <= 15.0)
		var show_straw_bag := (chosen_outfit == "pa_island_midi") and is_outdoors
		var is_cooking_act := activity.begins_with("cook_stir") or activity == "wife_tie_apron" or (_staged_indoors and _indoor_current_slot_name == "cook" and activity != "eat_meal" and activity != "sit_talk")
		var is_eating_or_rest := (
			activity == "eat_meal"
			or activity == "sit_talk"
			or activity == "sit_watch_tv"
			or activity == "sit_chair"
			or activity == "drink_tea"
			or activity == "sit_idle_relaxed"
			or _is_bed_lying_pose(activity)
			or activity == "sleep_cuddle_wife"
		)
		var show_apron := false
		if chosen_outfit == "pa_home_chef":
			if override_id == "pa_home_chef":
				show_apron = is_cooking_act or (not is_eating_or_rest)
			else:
				show_apron = is_cooking_act and (not is_eating_or_rest)

		# Fast zero-alloc early-out when outfit + accessories are unchanged!
		if chosen_outfit == _dyn_outfit_id and show_sun_hat == _dyn_hat_on and show_straw_bag == _dyn_bag_on and show_apron == _dyn_apron_on:
			return

		var base_changed := (chosen_outfit != _dyn_outfit_id)
		var hat_changed := (show_sun_hat != _dyn_hat_on)
		var bag_changed := (show_straw_bag != _dyn_bag_on)
		var apron_changed := (show_apron != _dyn_apron_on)
		_dyn_outfit_id = chosen_outfit
		_dyn_hat_on = show_sun_hat
		_dyn_bag_on = show_straw_bag
		_dyn_apron_on = show_apron
		_active_outfit_mode = chosen_outfit
		_active_outfit_sig = "pa_%s_%d_%d_%d" % [chosen_outfit, 1 if show_sun_hat else 0, 1 if show_straw_bag else 0, 1 if show_apron else 0]

		if base_changed:
			swap_appearance(_build_phuong_anh_outfit_spec(chosen_outfit, show_sun_hat, show_straw_bag, show_apron))
			HumanoidRigHelper.set_apron_visible(_rig, show_apron)
			HumanoidRigHelper.set_straw_bag_visible(_rig, show_straw_bag)
			if show_apron or show_straw_bag:
				_enforce_npc_visual_hygiene()
		else:
			# Zero-rebuild live accessory toggles on same outfit!
			var need_hygiene := false
			if apron_changed:
				HumanoidRigHelper.set_apron_visible(_rig, show_apron)
				if show_apron:
					need_hygiene = true
			if bag_changed:
				HumanoidRigHelper.set_straw_bag_visible(_rig, show_straw_bag)
				if show_straw_bag:
					need_hygiene = true
			if hat_changed:
				HumanoidRigHelper.set_hat_override(_rig, "sun_hat_wide" if show_sun_hat else "none", Color(0.92, 0.84, 0.66))
				need_hygiene = true
			if need_hygiene:
				_enforce_npc_visual_hygiene()
		return

	# 2. Volleyball Players (16:30-19:30 or active volleyball mode -> Red Team / Navy Blue Team jersey; includes fam_son!)
	var in_vball_play := (
		volleyball_team >= 0
		and (goal_mode == "volleyball" or activity.begins_with("volleyball_"))
		and ((hour >= 16.5 and hour < 19.5) or goal_mode == "volleyball")
	)
	if in_vball_play:
		var vb_key := "vball_red" if volleyball_team == 0 else "vball_blue"
		if _dyn_outfit_id == vb_key and _dyn_vball_team == volleyball_team:
			return
		_dyn_outfit_id = vb_key
		_dyn_vball_team = volleyball_team
		_active_outfit_mode = vb_key
		_active_outfit_sig = vb_key
		swap_appearance(_build_volleyball_appearance_spec(volleyball_team))
		return

	# 3. 2 Commander Kids (fam_son Quốc Minh & fam_daughter Minh Anh) + all island students
	if is_student:
		if not school_appearance_spec.is_empty() and not casual_appearance_spec.is_empty():
			var is_wknd: bool = (GameState != null and GameState.is_weekend())
			var in_school_hours: bool = (hour >= 6.25 and hour < 11.50) and not is_wknd
			var stu_key := "school" if in_school_hours else "casual"
			if _dyn_outfit_id == stu_key and _dyn_vball_team < 0 and _active_outfit_mode == stu_key:
				return
			_dyn_outfit_id = stu_key
			_dyn_vball_team = -1
			_active_outfit_mode = stu_key
			_active_outfit_sig = "stu_" + stu_key
			swap_appearance(school_appearance_spec if in_school_hours else casual_appearance_spec)
		elif _dyn_vball_team >= 0 and not _base_appearance_spec.is_empty():
			_dyn_outfit_id = "base"
			_dyn_vball_team = -1
			_active_outfit_mode = "default"
			_active_outfit_sig = "base"
			swap_appearance(_base_appearance_spec)
		return

	# 4. Restore original outfit for non-student volleyball players once match ends!
	if _dyn_vball_team >= 0:
		_dyn_vball_team = -1
		_dyn_outfit_id = "base"
		_active_outfit_mode = "default"
		_active_outfit_sig = "base"
		if not _base_appearance_spec.is_empty():
			swap_appearance(_base_appearance_spec)


func sync_student_outfit_and_backpack(hour: float) -> void:
	if not is_student or _rig.is_empty():
		return
	var is_outdoors_now := (not _staged_indoors) and (goal_mode != "offshore") and not (goal_mode == "indoor" and _indoor_state == 2)
	sync_dynamic_outfit(hour, _get_effective_outfit_activity(), is_outdoors_now)

	# 3D Backpack ONLY outdoors during weekday commute to school (06:15-07:10) or walking home (11:15-11:45)!
	var is_wknd_bp: bool = (GameState != null and GameState.is_weekend())
	var allow_bp: bool = (not is_wknd_bp) and HumanoidRigHelper.should_child_wear_backpack(hour, is_outdoors_now)
	HumanoidRigHelper.set_backpack_visible(_rig, allow_bp)


func configure_profile(profile: Dictionary, player_ref: Node3D, seed_val: int) -> void:
	npc_id = str(profile.get("id", "npc_%d" % seed_val))
	_npc_id_hash = absi(npc_id.hash())
	name = "NPC_" + npc_id
	display_name = str(profile.get("name", "Chiến sĩ"))
	role_title = str(profile.get("role", "Cán bộ"))
	faction_group = str(profile.get("group", "military"))
	is_military = bool(profile.get("military", true))
	is_child = bool(profile.get("child", false))
	is_student = bool(profile.get("is_student", is_child))
	school_level = str(profile.get("school_level", "primary" if is_child else ""))
	home_building = str(profile.get("home", "marine_barracks"))
	work_building = str(profile.get("work", "hq_command"))
	preferred_slot = str(profile.get("slot", ""))
	base_name = str(profile.get("base_name", ""))
	title_prefix = str(profile.get("title_prefix", ""))
	rank_code = str(profile.get("rank_code", ""))
	is_qncn = bool(profile.get("is_qncn", false))
	assigned_post_id = str(profile.get("assigned_post_id", ""))
	assigned_vehicle_id = str(profile.get("assigned_vehicle_id", ""))
	crew_duty_state = CREW_ASHORE_FREE
	_boarded_vehicle_ref = null
	promoted_count = int(profile.get("promoted_count", 0))
	var raw_app: Dictionary = profile.get("appearance", {})
	appearance_spec = raw_app.duplicate(true)
	if not rank_code.is_empty():
		appearance_spec["rank_code"] = rank_code
		appearance_spec["is_qncn"] = is_qncn
	_base_appearance_spec = appearance_spec.duplicate(true)
	var raw_sch: Dictionary = profile.get("school_appearance", raw_app if is_student else {})
	school_appearance_spec = raw_sch.duplicate(true) if not raw_sch.is_empty() else {}
	var raw_cas: Dictionary = profile.get("casual_appearance", {})
	casual_appearance_spec = raw_cas.duplicate(true) if not raw_cas.is_empty() else {}
	# V10 Fresh Casual Homewear Upgrade for Commander's 2 Kids (compatible with legacy & Wave 3 profiles!)
	if npc_id == "fam_son" and not casual_appearance_spec.is_empty():
		var son_u := str(casual_appearance_spec.get("uniform_style", ""))
		if son_u == "sailor_stripe" or son_u == "casual_polo" or son_u.is_empty():
			casual_appearance_spec["uniform_style"] = "civ_coastal_stripe"
			casual_appearance_spec["shirt"] = Color(0.96, 0.98, 1.0)
			casual_appearance_spec["short_sleeves"] = true
			casual_appearance_spec["shorts"] = true
	elif npc_id == "fam_daughter" and not casual_appearance_spec.is_empty():
		var dau_u := str(casual_appearance_spec.get("uniform_style", ""))
		if dau_u == "casual_polo" or dau_u.is_empty():
			casual_appearance_spec["uniform_style"] = "civ_collar_blouse"
			casual_appearance_spec["shirt"] = Color(0.98, 0.84, 0.90)
			casual_appearance_spec["short_sleeves"] = true
			casual_appearance_spec["shorts"] = true
	_active_outfit_mode = "default"
	_active_outfit_sig = ""
	_dyn_outfit_id = ""
	_dyn_vball_team = -1
	body_type = str(profile.get("body_type", appearance_spec.get("body_type", "child" if is_child else "male_adult")))
	if npc_id == "fam_wife":
		body_type = "phuong_anh"
	dialogue_pool = profile.get("dialogues", PackedStringArray())
	area_report = str(profile.get("area_report", ""))
	_player_ref = player_ref
	_rng_seed = seed_val
	_dialogue_cursor = seed_val % maxi(1, dialogue_pool.size())


func set_schedule_goal(goal: Dictionary, immediate_snap: bool = false) -> void:
	# V15.0.0 Guardrail: while Family Outing is active, NEVER push the 3 family NPCs into any interior!
	if _family_outing_follow and not immediate_snap:
		var req_mode := str(goal.get("mode", "outdoor_spot"))
		if req_mode == "indoor" or req_mode == "offshore":
			duty_lock = compute_duty_lock()
			return

	var prev_mode := goal_mode
	var prev_indoor_state := _indoor_state
	var prev_building_id := goal_building_id
	var prev_door_pos := _last_door_pos

	goal_mode = str(goal.get("mode", "outdoor_spot"))
	goal_building_id = str(goal.get("building_id", ""))
	goal_slot_name = str(goal.get("slot_name", preferred_slot))
	goal_activity = str(goal.get("activity", "idle"))
	goal_alt_activity = str(goal.get("alt_activity", goal_activity))
	goal_prop = str(goal.get("prop", "none"))
	goal_alt_prop = str(goal.get("alt_prop", goal_prop))
	goal_pos = goal.get("pos", global_position)
	goal_yaw = float(goal.get("yaw", 0.0))
	goal_move_anim = str(goal.get("move_anim", "walk"))
	goal_move_speed = float(goal.get("speed", 2.4))
	if _nav_agent != null:
		_nav_agent.path_desired_distance = 0.85 if goal_move_anim == "run" else 0.48
	goal_patrol_radius = float(goal.get("patrol_radius", 2.0))
	goal_loop_points = goal.get("loop_points", PackedVector3Array())
	volleyball_team = int(goal.get("volleyball_team", -1))
	volleyball_slot_idx = int(goal.get("volleyball_slot", -1))

	_using_micro_subtarget = false
	_micro_stage = 0
	_micro_timer = 8.5 + float((_rng_seed + int(GameState.time_of_day * 10.0)) % 8)
	_wall_stuck_timer = 0.0
	_wall_stuck_count = 0

	if goal_mode == "outdoor_loop" and not goal_loop_points.is_empty():
		goal_loop_index = _rng_seed % goal_loop_points.size()
		goal_pos = goal_loop_points[goal_loop_index]

	# Snap goal position onto baked NavMesh cleanly when on island (skip submarine crew, offshore, exact exercise, outdoor tea stools & exact sentry podiums!)
	var goal_seat_h := float(goal.get("seat_height", 0.0))
	var is_outdoor_seat := (goal_mode == "outdoor_spot") and (goal_seat_h > 0.05)
	var is_podium_post := (goal_mode == "outdoor_spot") and _is_exact_podium_post(goal_pos)
	if goal_mode != "offshore" and goal_building_id != "submarine_interior" and not (goal_mode == "outdoor_spot" and _is_exact_exercise_station(goal_activity)) and not is_outdoor_seat and not is_podium_post:
		goal_pos = _snap_to_navmesh(goal_pos)

	if not _staged_indoors and is_outdoor_seat:
		if _try_yield_occupied_canteen_seat():
			is_outdoor_seat = _current_slot_is_seated

	if not _staged_indoors:
		_current_slot_is_seated = is_outdoor_seat
		_current_seat_height = goal_seat_h if is_outdoor_seat else 0.46

	# Clear any low-priority Utility AI reflex (priority <= 50) on schedule change so NPC obeys 24h phase immediately!
	if get_reflex_priority() > 0 and get_reflex_priority() <= 50:
		clear_brain_reflex()

	# Keep active family cutscene pose undisturbed until FamilyLifeDirector finishes!
	if _in_family_scene:
		duty_lock = compute_duty_lock()
		return

	# Keep boarded crew strictly hidden & physics-off until vehicle returns & calls exit_boarded_disembark()!
	if crew_duty_state == CREW_BOARDED_ON_DUTY:
		_indoor_departing = false
		_indoor_depart_timer = 0.0
		_indoor_state = 0
		_is_visible_context = false
		visible = false
		if _visual_root != null:
			_visual_root.visible = false
		collision_layer = 0
		if _body_collider != null:
			_body_collider.disabled = true
		duty_lock = 1.0
		set_physics_process(false)
		return

	if _staged_indoors:
		var cur_bldg := InteriorManager.current_building_id if (InteriorManager != null and InteriorManager.is_inside_interior) else prev_building_id
		var cur_door := _get_building_return_pos(cur_bldg, prev_door_pos if prev_door_pos.length_squared() > 1.0 else _last_door_pos)
		if immediate_snap:
			_indoor_departing = false
			_indoor_depart_timer = 0.0
			_indoor_depart_building_id = ""
			_saved_outdoor_pos = goal_pos
			_saved_outdoor_yaw = goal_yaw
			_last_door_pos = goal_pos
			_indoor_state = 2 if goal_mode == "indoor" else 0
		else:
			var staying_here := (goal_mode == "indoor" and not cur_bldg.is_empty() and goal_building_id == cur_bldg)
			if staying_here:
				_indoor_departing = false
				_indoor_depart_timer = 0.0
				_indoor_depart_building_id = ""
				_saved_outdoor_pos = _snap_to_navmesh(cur_door)
				_saved_outdoor_yaw = goal_yaw
				_last_door_pos = cur_door
				_indoor_state = 2
			else:
				# Seamless Indoor -> Outdoor transition: preserve building exterior return door (NO 200m ghost teleport!),
				# say brief farewell & step out the exit door to walk naturally across the island!
				var safe_exit_door := _snap_to_navmesh(cur_door)
				_saved_outdoor_pos = safe_exit_door
				_saved_outdoor_yaw = goal_yaw
				if goal_mode == "indoor":
					_indoor_state = 1
					_door_pause_timer = 0.0
					var dep_dist := Vector2(goal_pos.x - safe_exit_door.x, goal_pos.z - safe_exit_door.z).length()
					_door_walk_timeout = clampf(dep_dist / maxf(goal_move_speed, 1.5) * 1.45 + 15.0, 45.0, 210.0)
					_last_door_pos = goal_pos
				else:
					_indoor_state = 0
					_last_door_pos = safe_exit_door
				_indoor_departing = true
				_indoor_depart_building_id = cur_bldg
				_current_slot_is_seated = false
				_indoor_move_state = 0
				_indoor_wp_count = 0
				_indoor_wp_idx = 0
				var is_scramble_dep := (crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE)
				var dep_spd: float = 2.45 if is_scramble_dep else INDOOR_WALK_SPEED
				_indoor_slot_activity = "run" if is_scramble_dep else "walk"
				_indoor_slot_alt_activity = _indoor_slot_activity
				_indoor_slot_prop = "none"
				_indoor_slot_alt_prop = "none"
				set_physics_process(true)
				if _indoor_room_ref != null and is_instance_valid(_indoor_room_ref):
					_indoor_depart_target = _get_room_exit_world_pos(_indoor_room_ref)
					var depart_len := _build_indoor_departure_waypoints(cur_bldg, _indoor_room_ref, _indoor_depart_target)
					_indoor_depart_timer = clampf(depart_len / dep_spd + 2.5, 2.8, 38.0)
				else:
					_indoor_depart_target = global_position
					_indoor_depart_timer = 2.6
				var farewell := _pick_indoor_depart_farewell()
				if not farewell.is_empty():
					show_speech_bubble(farewell, 2.5)
		duty_lock = compute_duty_lock()
		_sync_rig_indoor_flag()
		sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, _get_effective_outfit_activity(), is_physically_outdoors())
		if is_student:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		return

	if immediate_snap or goal_building_id == "submarine_interior":
		clear_brain_reflex()
		_indoor_departing = false
		_indoor_depart_timer = 0.0
		_indoor_depart_building_id = ""
		_reaction_timer = 0.0
		_pair_timer = 0.0
		_bubble_timer = 0.0
		_door_pause_timer = 0.0
		_door_walk_timeout = 0.0
		if _bubble_label != null:
			_bubble_label.visible = false
		global_position = goal_pos
		velocity = Vector3.ZERO
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		rotation.y = goal_yaw
		_saved_outdoor_pos = goal_pos
		_saved_outdoor_yaw = goal_yaw
		_last_door_pos = goal_pos
		_indoor_state = 2 if goal_mode == "indoor" else 0
		if _nav_agent != null and goal_mode != "indoor" and goal_mode != "offshore":
			_nav_agent.target_position = goal_pos
		_apply_context_visibility(false)
		duty_lock = compute_duty_lock()
		_sync_rig_indoor_flag()
		sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, goal_activity, is_physically_outdoors())
		if is_student:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		return

	# REAL DOOR-WALKING TRANSITIONS (ZERO MID-AIR VANISHING OR POP-IN!)
	if goal_mode == "indoor":
		_last_door_pos = goal_pos
		var same_building := (not prev_building_id.is_empty() and prev_building_id == goal_building_id)
		if (prev_indoor_state == 2 and same_building) or prev_mode == "offshore" or InteriorManager.is_inside_interior:
			# Already inside THIS same building or player isn't watching outdoors -> directly inside
			clear_brain_reflex()
			_indoor_state = 2
			global_position = goal_pos
			velocity = Vector3.ZERO
			_cached_horiz_vel = Vector2.ZERO
			_is_phys_stationary = true
			_apply_context_visibility(false)
		else:
			# Switching from a DIFFERENT building (e.g., 11:30 students leaving school -> civilian_house_1..6):
			# step out of the old building's exterior door first and walk outdoors across the island!
			if prev_indoor_state == 2 and prev_door_pos.length_squared() > 1.0:
				global_position = _snap_to_navmesh(prev_door_pos)
				velocity = Vector3.ZERO
			_indoor_state = 1
			_door_pause_timer = 0.0
			var walk_dist := Vector2(goal_pos.x - global_position.x, goal_pos.z - global_position.z).length()
			_door_walk_timeout = clampf(walk_dist / maxf(goal_move_speed, 1.5) * 1.45 + 15.0, 45.0, 210.0)
			if _nav_agent != null and not (_is_reflex_active() and _reflex_has_target):
				_nav_agent.max_speed = maxf(goal_move_speed, 2.2)
				_nav_agent.target_position = goal_pos
			_apply_context_visibility(false)
	elif goal_mode == "offshore":
		clear_brain_reflex()
		_indoor_state = 0
		velocity = Vector3.ZERO
		_apply_context_visibility(false)
	else:
		# Transitioning BACK outdoors -> spawn cleanly right at the building's exterior door and walk out!
		if prev_indoor_state == 2 and prev_door_pos.length_squared() > 1.0:
			global_position = _snap_to_navmesh(prev_door_pos)
			velocity = Vector3.ZERO
		_indoor_state = 0
		_door_pause_timer = 0.0
		if _nav_agent != null and not (_is_reflex_active() and _reflex_has_target):
			_nav_agent.max_speed = maxf(goal_move_speed, 1.8)
			_nav_agent.target_position = goal_pos
		_apply_context_visibility(false)
	if goal_mode == "indoor" and _indoor_state == 1 and crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE:
		_indoor_state = 0
	# If a soldier rotates onto a fixed guard post or scrambles to a vehicle during rain, immediately release shelter override!
	if (is_fixed_guard_post() or crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE) and _weather_shelter_active:
		_weather_shelter_active = false
		_weather_speed_mult = 1.0
		if _nav_agent != null and _indoor_state == 0 and not (_is_reflex_active() and _reflex_has_target):
			_nav_agent.target_position = goal_pos
	duty_lock = compute_duty_lock()
	_sync_rig_indoor_flag()
	sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, goal_activity, is_physically_outdoors())
	if is_student:
		sync_student_outfit_and_backpack(GameState.time_of_day)


func _get_building_return_pos(building_id: String, fallback: Vector3) -> Vector3:
	if not building_id.is_empty() and InteriorManager != null and InteriorManager.has_method("get_door_by_id"):
		var d: Dictionary = InteriorManager.call("get_door_by_id", building_id)
		if not d.is_empty() and d.has("return_pos"):
			return d["return_pos"] as Vector3
	return fallback


func _get_room_exit_world_pos(room_node: Node3D) -> Vector3:
	if room_node == null or not is_instance_valid(room_node):
		return global_position
	var floor_y := room_node.global_position.y
	if room_node.has_method("get_interactables"):
		var inters: Variant = room_node.call("get_interactables")
		if inters is Array:
			for item in (inters as Array):
				if item is Dictionary:
					var aid := str((item as Dictionary).get("id", ""))
					if aid == "exit_to_island" or aid == "exit_door":
						var anode := (item as Dictionary).get("node") as Node3D
						if anode != null and is_instance_valid(anode):
							return Vector3(anode.global_position.x, floor_y, anode.global_position.z)
	if room_node.has_method("get_spawn_transform"):
		var st: Transform3D = room_node.call("get_spawn_transform") as Transform3D
		var wp := room_node.global_transform * st.origin
		return Vector3(wp.x, floor_y, wp.z)
	return Vector3(room_node.global_position.x, floor_y, room_node.global_position.z + 2.5)


func _pick_indoor_depart_farewell() -> String:
	if npc_id == "fam_wife":
		if goal_mode == "indoor" and goal_building_id == "medical_clinic":
			return "Anh Quốc Thông ở nhà nhé, em ghé Bệnh Viện Quân Dân Y thăm bà con một lát!"
		return "Anh Quốc Thông ơi, em ra ngoài một lát rồi về nấu cơm nhé!"
	if npc_id == "fam_son":
		if goal_mode == "indoor" and goal_building_id == "school":
			return "Con chào bố Quốc Thông, con đi học lớp 7 đây ạ!"
		return "Bố ơi con ra ngoài chơi thể thao với mẹ và em một lát nhé!"
	if npc_id == "fam_daughter":
		if goal_mode == "indoor" and goal_building_id == "school":
			return "Bố ơi con đi học đây ạ!"
		return "Bố ơi con ra ngoài chơi với mẹ và anh Quốc Minh nhé!"
	if faction_group == "medical":
		return "Tôi ra sảnh cấp cứu bên ngoài kiểm tra một lát nhé!"
	if is_military:
		return "Tôi xin phép ra ngoài làm nhiệm vụ ngay!"
	return "Tôi xin phép ra ngoài một lát nhé!"


func _finish_indoor_departure() -> void:
	_indoor_departing = false
	_indoor_depart_timer = 0.0
	_indoor_depart_building_id = ""
	if _staged_indoors:
		_staged_indoors = false
		_reset_indoor_walk_state()
		_current_slot_is_seated = false
		_current_seat_height = 0.46
		global_position = _saved_outdoor_pos
		velocity = Vector3.ZERO
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		rotation.y = _saved_outdoor_yaw
		if _nav_agent != null and goal_mode != "offshore" and (goal_mode != "indoor" or _indoor_state == 1):
			_nav_agent.max_speed = maxf(goal_move_speed, 2.0)
			_nav_agent.target_position = goal_pos
	if InteriorManager != null and InteriorManager.has_method("unregister_live_layer_npc"):
		InteriorManager.call("unregister_live_layer_npc", self)
	else:
		_set_visual_layer_recursive(self, 1)
	_apply_context_visibility(false)
	duty_lock = compute_duty_lock()
	_sync_rig_indoor_flag()
	sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, _get_effective_outfit_activity(), is_physically_outdoors())
	if is_student:
		sync_student_outfit_and_backpack(GameState.time_of_day)


func _snap_to_navmesh(raw_pos: Vector3) -> Vector3:
	if not _nav_map.is_valid():
		var w3d := get_world_3d()
		if w3d != null:
			_nav_map = w3d.navigation_map
	if not _nav_map.is_valid() or NavigationServer3D.map_get_iteration_id(_nav_map) == 0:
		return raw_pos
	var closest := NavigationServer3D.map_get_closest_point(_nav_map, raw_pos)
	if closest.length_squared() < 0.001 and raw_pos.length_squared() > 1.0:
		return raw_pos
	if Vector2(closest.x - raw_pos.x, closest.z - raw_pos.z).length() > 24.0:
		return raw_pos
	# Guard against ever snapping below island seawall elevation into water!
	if closest.y < 2.22:
		closest.y = maxf(raw_pos.y, 2.48)
	return closest


## Called automatically by InteriorManager.sync_npcs_for_building() whenever player enters/transfers/exits!
func on_interior_context_changed(building_id: String, activity_slots: Array, room_node: Node3D) -> void:
	_frame_cam_valid = false
	var is_sub_underway_stage := (
		crew_duty_state == CREW_BOARDED_ON_DUTY
		and assigned_vehicle_id == "ssn189"
		and building_id == "submarine_interior"
		and room_node != null
	)
	if crew_duty_state == CREW_BOARDED_ON_DUTY and not is_sub_underway_stage:
		if _staged_indoors:
			_staged_indoors = false
			_reset_indoor_walk_state()
			_current_slot_is_seated = false
			_current_seat_height = 0.46
			global_position = _saved_outdoor_pos
			velocity = Vector3.ZERO
			rotation.y = _saved_outdoor_yaw
			if InteriorManager != null and InteriorManager.has_method("unregister_live_layer_npc"):
				InteriorManager.call("unregister_live_layer_npc", self)
			else:
				_set_visual_layer_recursive(self, 1)
		_staged_indoors = false
		_indoor_state = 0
		_is_visible_context = false
		_lod_tier = 3
		visible = false
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		collision_layer = 0
		if _body_collider != null:
			_body_collider.disabled = true
		set_physics_process(false)
		return
	if _in_family_scene:
		if building_id.is_empty() or room_node == null:
			_in_family_scene = false
			_family_scene_pose = ""
		else:
			return
	# Preserve active natural indoor departure farewell + walk toward room exit door while player stays inside the same room!
	if _staged_indoors and _indoor_departing and not building_id.is_empty() and _indoor_depart_building_id == building_id:
		return

	clear_brain_reflex()
	_gaze_override_timer = 0.0
	_gaze_override_priority = 0
	_reaction_timer = 0.0
	_pair_timer = 0.0
	_bubble_timer = 0.0
	if _bubble_label != null:
		_bubble_label.visible = false
	if building_id.is_empty() or room_node == null:
		_indoor_departing = false
		_indoor_depart_timer = 0.0
		_indoor_depart_building_id = ""
		if _staged_indoors:
			_staged_indoors = false
			_reset_indoor_walk_state()
			_current_slot_is_seated = false
			_current_seat_height = 0.46
			global_position = _saved_outdoor_pos
			velocity = Vector3.ZERO
			rotation.y = _saved_outdoor_yaw
			if InteriorManager != null and InteriorManager.has_method("unregister_live_layer_npc"):
				InteriorManager.call("unregister_live_layer_npc", self)
		if _nav_agent != null and goal_mode != "offshore" and (goal_mode != "indoor" or _indoor_state == 1):
			_nav_agent.max_speed = maxf(goal_move_speed, 2.0)
			_nav_agent.target_position = goal_pos
		_apply_context_visibility(false)
		duty_lock = compute_duty_lock()
		_sync_rig_indoor_flag()
		sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, _get_effective_outfit_activity(), is_physically_outdoors())
		if is_student:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		return

	# Check whether this NPC belongs inside the currently entered building right now
	if is_sub_underway_stage:
		_apply_underway_sub_station_goal()
	var can_stage_here := (not _family_outing_follow) and (is_sub_underway_stage or (goal_mode == "indoor" and goal_building_id == building_id))
	var needs_anti_ghost := (
		building_id == "commander_home"
		or (
			faction_group == "commander_family"
			and (building_id == "school" or building_id == "medical_clinic" or building_id == "library_hall")
		)
	)
	var commuting_family_home := (
		building_id == "commander_home"
		and faction_group == "commander_family"
		and _indoor_state == 1
	)
	if can_stage_here and needs_anti_ghost and not commuting_family_home:
		# Prevent 200m ghost teleport: ONLY stage indoors if already inside (_indoor_state == 2),
		# already staged here, OR physically within < 12m of the building door!
		var bldg_door := _get_building_return_pos(building_id, goal_pos)
		var near_bldg := (global_position.distance_squared_to(bldg_door) < 12.0 * 12.0) or (global_position.distance_squared_to(goal_pos) < 12.0 * 12.0)
		if not _staged_indoors and _indoor_state != 2 and not near_bldg:
			can_stage_here = false

	if can_stage_here:
		_indoor_departing = false
		_indoor_depart_timer = 0.0
		_indoor_depart_building_id = ""
		if not _staged_indoors:
			var door_fb := _get_building_return_pos(building_id, global_position)
			_saved_outdoor_pos = _snap_to_navmesh(door_fb) if (_indoor_state == 2 or commuting_family_home) else global_position
			_saved_outdoor_yaw = rotation.y
			_last_door_pos = door_fb
		_staged_indoors = true
		_indoor_state = 2
		if is_sub_underway_stage:
			visible = true
			collision_layer = 8
		velocity = Vector3.ZERO
		_reset_indoor_walk_state()
		_indoor_room_ref = room_node
		if activity_slots.is_empty() and room_node.has_method("get_activity_slots"):
			_indoor_slots_cache = room_node.call("get_activity_slots")
		else:
			_indoor_slots_cache = activity_slots
		_place_at_interior_slot(_indoor_slots_cache, room_node)
		_apply_context_visibility(true)
		if InteriorManager != null and InteriorManager.has_method("is_live_layer_isolation_active") and bool(InteriorManager.call("is_live_layer_isolation_active")):
			if InteriorManager.has_method("register_live_layer_npc"):
				InteriorManager.call("register_live_layer_npc", self)
			else:
				_set_visual_layer_recursive(self, 2)
		_set_active_weather_gear("none")
		_sync_rig_indoor_flag()
		_current_anim = _sanitize_seated_anim(_indoor_slot_activity)
		_set_prop_safe(_indoor_slot_prop)
		sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, _current_anim, false)
		if is_student:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		var eff_seat_h := _get_local_seat_height()
		HumanoidRigHelper.apply_pose(_rig, _current_anim, _anim_phase, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, eff_seat_h)
		_sync_collider_enabled()
	else:
		_indoor_departing = false
		_indoor_depart_timer = 0.0
		_indoor_depart_building_id = ""
		if _staged_indoors:
			_staged_indoors = false
			_reset_indoor_walk_state()
			_current_slot_is_seated = false
			_current_seat_height = 0.46
			global_position = _saved_outdoor_pos
			velocity = Vector3.ZERO
			rotation.y = _saved_outdoor_yaw
			if InteriorManager != null and InteriorManager.has_method("unregister_live_layer_npc"):
				InteriorManager.call("unregister_live_layer_npc", self)
			if _nav_agent != null and goal_mode != "offshore" and (goal_mode != "indoor" or _indoor_state == 1):
				_nav_agent.max_speed = maxf(goal_move_speed, 2.0)
				_nav_agent.target_position = goal_pos
		_apply_context_visibility(false)
		_sync_rig_indoor_flag()
		sync_dynamic_outfit(GameState.time_of_day if GameState != null else 8.0, _get_effective_outfit_activity(), is_physically_outdoors())
		if is_student:
			sync_student_outfit_and_backpack(GameState.time_of_day)


func _reset_indoor_walk_state() -> void:
	_indoor_room_ref = null
	_indoor_slots_cache = []
	_indoor_current_slot_name = ""
	_indoor_target_slot_name = ""
	_indoor_slot_activity = goal_activity
	_indoor_slot_alt_activity = goal_alt_activity
	_indoor_slot_prop = goal_prop
	_indoor_slot_alt_prop = goal_alt_prop
	_indoor_slot_yaw = 0.0
	_indoor_move_state = 0
	_indoor_dwell_timer = 18.0 + float((_rng_seed * 7) % 15)
	_indoor_stand_timer = 0.0
	_indoor_cycle_count = 0
	_indoor_use_center_wp = false
	_indoor_chat_cooldown = 6.0 + float(_rng_seed % 9)
	_indoor_chat_check_accum = 0.0
	_indoor_reply_timer = 0.0
	_indoor_reply_line = ""
	_indoor_reply_anim = ""
	_indoor_reply_allow_bed = false
	_indoor_special_chat_cd = 7.0 + float(_rng_seed % 7)
	_indoor_pose_override_timer = 0.0
	_indoor_pose_override_anim = ""
	if _was_sleeping_indoors:
		_was_sleeping_indoors = false
		if absf(mood_energy - _last_synced_sleep_mood) > 0.001:
			var sm_flush: _SOCIAL_MEMORY = _get_social_memory()
			if sm_flush != null:
				sm_flush.set_mood_energy(npc_id, mood_energy)
	_last_synced_sleep_mood = -1.0
	_indoor_intent_text = ""
	_indoor_walk_elapsed = 0.0
	_indoor_wp_count = 0
	_indoor_wp_idx = 0
	_moving_speed = 0.0


func _get_local_seat_height() -> float:
	var scale_y := _visual_root.scale.y if _visual_root != null else 1.0
	var world_h := _reflex_seat_height if (_reflex_seated and _reflex_seat_height > 0.05) else _current_seat_height
	return world_h / maxf(scale_y, 0.5)


func _sanitize_seated_anim(anim_name: String) -> String:
	# Bidirectional contract: seated slots MUST stay seated; standing/bed slots MUST NEVER sit on invisible chairs!
	if _current_slot_is_seated:
		if HumanoidRigHelper.is_seated_activity(anim_name):
			return anim_name
		return "sit_talk"
	if HumanoidRigHelper.is_seated_activity(anim_name):
		return "patrol_talk"
	return anim_name


func _is_indoor_slot_claimed(slot_name: String) -> bool:
	if slot_name.is_empty():
		return false
	for i in range(_peer_npcs.size()):
		var peer := _peer_npcs[i]
		if peer == null or peer == self or not peer._staged_indoors or peer._indoor_departing:
			continue
		if peer._indoor_current_slot_name == slot_name or peer._indoor_target_slot_name == slot_name:
			return true
	return false


func _is_bed_lying_pose(anim_name: String) -> bool:
	return anim_name == "sleep_lie" or anim_name == "bed_rest"


func _is_bed_or_bunk_slot(slot_name: String, slot_act: String) -> bool:
	return (
		_is_bed_lying_pose(slot_act)
		or slot_act == "sleep"
		or slot_act == "barracks_rest"
		or slot_name.begins_with("officer_bed_")
		or slot_name.begins_with("vip_bed_")
		or slot_name.begins_with("bunk_")
		or slot_name.begins_with("uav_bunk_")
		or slot_name.begins_with("sleep")
		or slot_name.begins_with("ward_bed_")
		or slot_name == "bed_1"
		or slot_name == "bed_2"
		or slot_name == "exam_patient"
	)


func _is_dining_slot(slot_name: String, slot_act: String) -> bool:
	return (
		slot_act == "eat_meal"
		or slot_name.begins_with("dining_")
		or slot_name.begins_with("eat_dinner")
		or slot_name == "sub_galley_mess"
	)


func _extract_slot_world_pose(entry: Dictionary, room_node: Node3D) -> Dictionary:
	var slot_pos := room_node.global_position + Vector3(0.0, 0.02, 0.0)
	var slot_yaw := 0.0
	var m := entry.get("marker") as Marker3D
	if m != null and is_instance_valid(m):
		slot_pos = m.global_position
		slot_yaw = m.global_rotation.y
	elif entry.has("transform"):
		var xform: Transform3D = room_node.global_transform * (entry["transform"] as Transform3D)
		slot_pos = xform.origin
		slot_yaw = xform.basis.get_euler().y
	return {"pos": slot_pos, "yaw": slot_yaw}


func _place_at_interior_slot(activity_slots: Array, room_node: Node3D) -> void:
	var chosen_slot: Dictionary = {}
	var used_fallback_slot := false
	var same_slot_count := 0
	var wants_sleep := _is_bed_lying_pose(goal_activity) or _is_bed_or_bunk_slot(goal_slot_name, goal_activity)
	var cur_hr := GameState.time_of_day if GameState != null else 12.0
	var is_night_hr := (cur_hr >= 21.5 or cur_hr < 5.25)

	# 1. Exact preferred slot name match (prefer unclaimed & obey P.201-P.204 HQ room-owner locks!)
	for entry in activity_slots:
		if str(entry.get("name", "")) == goal_slot_name:
			var hq_owner_ok: bool = true
			if goal_building_id == "hq_command" and HQ_OFFICE_OWNER_MAP.has(goal_slot_name):
				hq_owner_ok = (str(HQ_OFFICE_OWNER_MAP[goal_slot_name]) == npc_id)
			if hq_owner_ok and not _is_indoor_slot_claimed(goal_slot_name):
				chosen_slot = entry
			break

	# 2a. If sleeping and preferred bed is already claimed, find another unclaimed bed/bunk first!
	if chosen_slot.is_empty() and wants_sleep and not activity_slots.is_empty():
		var bed_start := _rng_seed % activity_slots.size()
		for off in range(activity_slots.size()):
			var b_entry: Dictionary = activity_slots[(bed_start + off) % activity_slots.size()]
			var b_name := str(b_entry.get("name", ""))
			var b_act := str(b_entry.get("activity", ""))
			if _is_indoor_slot_claimed(b_name):
				continue
			if (
				b_name.begins_with("officer_bed_")
				or b_name.begins_with("bunk_")
				or b_name.begins_with("uav_bunk_")
				or b_name == "sleep"
				or b_act == "barracks_rest"
			):
				if b_name != "vip_bed_1":
					chosen_slot = b_entry
					used_fallback_slot = false
					break

	# 2b. If preferred slot is occupied (or all beds are full), pick an unclaimed non-bed compatible slot!
	# Guardrail: NEVER assign a sleeping NPC (sleep_lie) onto a dining_* / eat_meal slot at night!
	if chosen_slot.is_empty() and not activity_slots.is_empty():
		var start_idx := _rng_seed % activity_slots.size()
		var forbid_dining := wants_sleep or (is_night_hr and goal_activity != "eat_meal")
		for off in range(activity_slots.size()):
			var entry: Dictionary = activity_slots[(start_idx + off) % activity_slots.size()]
			var sname := str(entry.get("name", ""))
			var sact := str(entry.get("activity", ""))
			if _is_indoor_slot_claimed(sname):
				continue
			if forbid_dining and _is_dining_slot(sname, sact):
				continue
			if _is_slot_allowed_for_npc(entry, room_node):
				chosen_slot = entry
				used_fallback_slot = true
				break
		if chosen_slot.is_empty() and not wants_sleep:
			for off in range(activity_slots.size()):
				var entry2: Dictionary = activity_slots[(start_idx + off) % activity_slots.size()]
				var sname2 := str(entry2.get("name", ""))
				if _is_indoor_slot_claimed(sname2):
					continue
				if _is_slot_allowed_for_npc(entry2, room_node):
					chosen_slot = entry2
					used_fallback_slot = true
					break

	# 3. Last-resort fallback: NEVER double-stack 2 NPCs onto an occupied bed or push sleepers onto dining tables!
	if chosen_slot.is_empty() and wants_sleep and not activity_slots.is_empty():
		var start_s := _rng_seed % activity_slots.size()
		for off in range(activity_slots.size()):
			var s_entry: Dictionary = activity_slots[(start_s + off) % activity_slots.size()]
			var s_name := str(s_entry.get("name", ""))
			var s_act := str(s_entry.get("activity", ""))
			if _is_bed_or_bunk_slot(s_name, s_act) or _is_dining_slot(s_name, s_act):
				continue
			if _is_slot_allowed_for_npc(s_entry, room_node):
				chosen_slot = s_entry
				used_fallback_slot = true
				break
	if chosen_slot.is_empty() and not wants_sleep:
		for entry in activity_slots:
			if str(entry.get("name", "")) == goal_slot_name:
				chosen_slot = entry
				break
	if chosen_slot.is_empty() and not wants_sleep and not activity_slots.is_empty():
		for entry in activity_slots:
			if str(entry.get("activity", "")) == goal_activity:
				chosen_slot = entry
				used_fallback_slot = true
				break
	if chosen_slot.is_empty() and not wants_sleep and not activity_slots.is_empty():
		chosen_slot = activity_slots[_rng_seed % activity_slots.size()]
		used_fallback_slot = true

	var slot_pos := room_node.global_transform * _get_room_clearance_local_pos()
	slot_pos.y = room_node.global_position.y + 0.02
	var slot_yaw := 0.0
	var slot_seat_h := 0.0
	var slot_default_act := ""
	var chosen_name := ""
	if not chosen_slot.is_empty():
		chosen_name = str(chosen_slot.get("name", ""))
		slot_seat_h = float(chosen_slot.get("seat_height", 0.0))
		slot_default_act = str(chosen_slot.get("activity", ""))
		var pose_info := _extract_slot_world_pose(chosen_slot, room_node)
		slot_pos = pose_info["pos"]
		slot_yaw = float(pose_info["yaw"])
	else:
		used_fallback_slot = true

	for i in range(_peer_npcs.size()):
		var onpc := _peer_npcs[i]
		if onpc == self or onpc == null:
			continue
		if onpc._staged_indoors and onpc.global_position.distance_squared_to(slot_pos) < 0.40:
			same_slot_count += 1

	_indoor_current_slot_name = chosen_name
	_indoor_slot_yaw = slot_yaw
	var chosen_is_bed := _is_bed_or_bunk_slot(chosen_name, slot_default_act) or ((not used_fallback_slot) and _is_bed_lying_pose(goal_activity))
	_current_slot_is_seated = (not chosen_is_bed) and (slot_seat_h > 0.05)
	_current_seat_height = slot_seat_h if _current_slot_is_seated else 0.46
	if used_fallback_slot:
		if chosen_slot.is_empty():
			_indoor_slot_activity = "patrol_talk"
			_indoor_slot_alt_activity = "idle"
			_indoor_slot_prop = "open_book" if is_military else "none"
			_indoor_slot_alt_prop = "none"
		else:
			var resolved := _resolve_indoor_slot_activity_and_prop(chosen_name, slot_default_act, _current_slot_is_seated)
			_indoor_slot_activity = str(resolved["act"])
			_indoor_slot_alt_activity = str(resolved["alt_act"])
			_indoor_slot_prop = str(resolved["prop"])
			_indoor_slot_alt_prop = str(resolved["alt_prop"])
	else:
		_indoor_slot_activity = _sanitize_seated_anim(goal_activity)
		_indoor_slot_alt_activity = _sanitize_seated_anim(goal_alt_activity)
		_indoor_slot_prop = goal_prop
		_indoor_slot_alt_prop = goal_alt_prop

	if same_slot_count > 0:
		var side_sign := 1.0 if (same_slot_count % 2 == 1) else -1.0
		var ring := float((same_slot_count + 1) / 2)
		var right_v := Vector3(cos(slot_yaw), 0.0, -sin(slot_yaw))
		slot_pos += right_v * (side_sign * 0.78 * ring)

	global_position = slot_pos
	rotation.y = slot_yaw
	_indoor_dwell_timer = 18.0 + float((_rng_seed * 7 + same_slot_count * 3) % 15)
	_indoor_special_chat_cd = 2.5 if (goal_building_id == "medical_clinic" and (chosen_name == "ward_check_1" or chosen_name == "ward_check_2" or chosen_name == "iv_check")) else (7.0 + float(_rng_seed % 7))
	_indoor_intent_text = _build_indoor_intent_text(chosen_name, _indoor_slot_activity)


func _is_exact_exercise_station(act: String) -> bool:
	return act == "pull_up" or act == "pull_up_high" or act == "parallel_dips" or act == "pushup"


func _is_bar_exercise_anim(act: String) -> bool:
	return act == "pull_up" or act == "pull_up_high" or act == "parallel_dips"


func _sync_collider_enabled() -> void:
	if _body_collider == null:
		return
	var vis := (_visual_root != null and _visual_root.visible)
	var indoor_moving := _staged_indoors and (_indoor_move_state != 0 or _indoor_departing)
	var disable_col := (not vis) or _in_family_scene or _is_bed_lying_pose(_current_anim) or _is_bar_exercise_anim(_current_anim) or (goal_mode == "volleyball") or indoor_moving or _reflex_seated
	if _body_collider.disabled != disable_col:
		_body_collider.disabled = disable_col


func _apply_context_visibility(staged_in_active_room: bool) -> void:
	_sync_rig_indoor_flag()
	var boarded_in_active_sub: bool = staged_in_active_room and _is_boarded_staged_in_active_submarine()
	if crew_duty_state == CREW_BOARDED_ON_DUTY and not boarded_in_active_sub:
		_is_visible_context = false
		_lod_tier = 3
		visible = false
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		collision_layer = 0
		if _body_collider != null:
			_body_collider.disabled = true
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		set_physics_process(false)
		return
	if staged_in_active_room:
		if boarded_in_active_sub:
			visible = true
			collision_layer = 8
		_is_visible_context = true
		_lod_tier = 0
		if _visual_root != null:
			_visual_root.visible = true
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		_sync_collider_enabled()
		set_physics_process(true)
		return

	var is_cctv_view := InteriorManager != null and InteriorManager.is_cctv_outdoor_view_active()
	var hide_for_interior := InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active() and not is_cctv_view
	if hide_for_interior:
		if get_reflex_priority() > 0 and get_reflex_priority() <= 50:
			clear_brain_reflex()
		_is_visible_context = false
		_lod_tier = 3
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		_sync_collider_enabled()
		set_physics_process(false)
		return

	# Player is outdoors (or in external UAV/missile/aircraft live view) -> show outdoor NPCs AND NPCs walking to a building door (_indoor_state == 1)!
	var outdoors_now := (goal_mode != "offshore") and not (goal_mode == "indoor" and _indoor_state == 2)
	_is_visible_context = outdoors_now
	if not outdoors_now:
		if get_reflex_priority() > 0 and get_reflex_priority() <= 50:
			clear_brain_reflex()
		_lod_tier = 3
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		_sync_collider_enabled()
		set_physics_process(false)
	else:
		_sync_collider_enabled()
		set_physics_process(true)


func _sync_rvo_avoidance(dist_sq: float) -> void:
	if _nav_agent == null:
		return
	var want_avoid: bool = (_lod_tier < 2) and (dist_sq <= RVO_MAX_DIST_SQ) and ((not _is_phys_stationary) or (dist_sq <= RVO_STATIONARY_DIST_SQ))
	if _nav_agent.avoidance_enabled != want_avoid:
		_nav_agent.avoidance_enabled = want_avoid
		if not want_avoid:
			_has_safe_vel = false


func _on_velocity_computed(safe_vel: Vector3) -> void:
	_safe_velocity = safe_vel
	_has_safe_vel = true


func _tick_dynamic_outfit(delta: float) -> void:
	if npc_id != "fam_wife" and (not is_student) and volleyball_team < 0 and _dyn_vball_team < 0:
		return
	_outfit_sync_accum += delta
	if _outfit_sync_accum < 1.0:
		return
	_outfit_sync_accum = 0.0
	if GameState != null:
		sync_dynamic_outfit(GameState.time_of_day, _get_effective_outfit_activity(), is_physically_outdoors())


func _physics_process(delta: float) -> void:
	if crew_duty_state == CREW_BOARDED_ON_DUTY and not _is_boarded_staged_in_active_submarine():
		set_physics_process(false)
		return
	if _in_family_scene:
		_moving_speed = 0.0
		velocity = Vector3.ZERO
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		_anim_phase += delta * 1.35
		if not _rig.is_empty():
			var f_seat_h := _get_family_scene_local_seat_height(_family_scene_pose)
			HumanoidRigHelper.apply_pose(
				_rig,
				_family_scene_pose,
				_anim_phase,
				0.0,
				clampf(delta * 10.0, 0.0, 1.0),
				0.0,
				0.0,
				0.0,
				0.0,
				f_seat_h,
				delta
			)
			_update_face_expression(delta, _family_scene_pose, true, 0.0)
		return

	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and _bubble_label != null:
			_bubble_label.visible = false

	if _gaze_override_timer > 0.0:
		_gaze_override_timer -= delta
		if _gaze_override_timer <= 0.0:
			_gaze_override_timer = 0.0
			_gaze_override_priority = 0

	if _reflex_delay > 0.0:
		_reflex_delay -= delta
		if _reflex_delay <= 0.0:
			_activate_pending_reflex()
	elif _reflex_timer > 0.0:
		_reflex_timer -= delta
		if _reflex_timer <= 0.0:
			clear_brain_reflex()

	if _reaction_timer > 0.0:
		_reaction_timer -= delta
	if _pair_timer > 0.0:
		_pair_timer -= delta

	if _vball_jumping:
		_vball_jump_t += delta / 0.62
		if _vball_jump_t >= 1.0:
			_vball_jump_t = 0.0
			_vball_jumping = false

	# Case 1: Staged inside the active walkable interior room with the player
	if _staged_indoors:
		if _weather_active_gear != "none":
			_set_active_weather_gear("none")
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		_tick_dynamic_outfit(delta)
		_update_staged_indoor(delta)
		return

	# Case 2: Player is indoors (and NOT in external UAV/Drone or HQ CCTV live view) OR NPC is inside building / offshore -> sleep physics!
	var use_cam_cache := _frame_cam_valid and (Engine.get_process_frames() - _frame_cam_frame_id) <= 2
	var is_cctv_view := false
	var hide_for_interior := false
	if use_cam_cache:
		hide_for_interior = _frame_cam_is_indoors
	else:
		is_cctv_view = InteriorManager != null and InteriorManager.is_cctv_outdoor_view_active()
		hide_for_interior = InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active() and not is_cctv_view
	if hide_for_interior or goal_mode == "offshore" or (goal_mode == "indoor" and _indoor_state == 2):
		if get_reflex_priority() > 0 and get_reflex_priority() <= 50:
			clear_brain_reflex()
		_lod_tier = 3
		_is_visible_context = false
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		if _visual_root != null and _visual_root.visible:
			_visual_root.visible = false
		if _bubble_label != null and _bubble_label.visible:
			_bubble_label.visible = false
		if _nav_agent != null and _nav_agent.avoidance_enabled:
			_nav_agent.avoidance_enabled = false
			_has_safe_vel = false
		_sync_collider_enabled()
		set_physics_process(false)
		return

	# Case 3: Active camera (or Live CCTV outdoor camera) & NPC are outdoors -> 3-Tier Metal iOS LOD (<22m / 22..55m / >55m; culled >185m / 240m aerial!)
	_is_visible_context = true
	var has_player := _player_ref != null and is_instance_valid(_player_ref)
	var ref_pos: Vector3
	var cam_fwd: Vector3
	var is_aerial: bool
	if use_cam_cache:
		ref_pos = _frame_cam_pos
		cam_fwd = _frame_cam_fwd
		is_aerial = _frame_cam_is_aerial
	else:
		var cam := get_viewport().get_camera_3d()
		if is_cctv_view:
			ref_pos = InteriorManager.get_cctv_camera_world_pos()
			cam_fwd = Vector3.ZERO
		elif cam != null and is_instance_valid(cam):
			ref_pos = cam.global_position
			cam_fwd = -cam.global_transform.basis.z
		elif has_player:
			ref_pos = _player_ref.global_position
			cam_fwd = Vector3.ZERO
		else:
			ref_pos = global_position
			cam_fwd = Vector3.ZERO
		is_aerial = ref_pos.y > 18.0
	var dist_sq := global_position.distance_squared_to(ref_pos)
	var player_dist_sq := global_position.distance_squared_to(_player_ref.global_position) if has_player else dist_sq

	var cull_limit_sq := LOD_CULL_AERIAL_DIST_SQ if is_aerial else LOD_CULL_DIST_SQ
	var new_tier := 0
	if dist_sq > cull_limit_sq:
		new_tier = 3
	elif dist_sq > LOD1_DIST_SQ:
		new_tier = 2
	elif dist_sq > LOD0_DIST_SQ:
		new_tier = 1
	else:
		new_tier = 0

	var became_visible := false
	if new_tier != _lod_tier:
		became_visible = (_lod_tier == 3 and new_tier < 3)
		_lod_tier = new_tier
		_move_accum = 0.0
		_lod0_pose_accum = 0.0
		_anim_accum = 0.0
		if _lod_tier >= 1:
			_look_yaw_cur = 0.0
			_look_pitch_cur = 0.0
		if _visual_root != null:
			_visual_root.visible = (_lod_tier < 3)
		_sync_rvo_avoidance(dist_sq)
		if _bubble_label != null and _lod_tier > 0:
			_bubble_label.visible = false
		_sync_collider_enabled()
	elif _lod_tier < 3 and _visual_root != null and not _visual_root.visible:
		became_visible = true
		_visual_root.visible = true
		_sync_rvo_avoidance(dist_sq)
		_sync_collider_enabled()

	if _lod_tier == 3:
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		_logic_accum += delta
		if _logic_accum < LOD2_LOGIC_INTERVAL:
			return
		var step_dt := _logic_accum
		_logic_accum = 0.0
		_tick_outdoor_movement(step_dt, false, delta)
		return

	# Weather gear & dynamic wardrobe sync for visible outdoor NPCs (skip when culled > 185m)
	_tick_weather_gear(delta)
	_tick_dynamic_outfit(delta)

	if _bubble_label != null and _bubble_timer > 0.0:
		var suppress_bubble := GameState != null and (GameState.cinematic_playing or GameState.title_screen_open)
		_bubble_label.visible = (not suppress_bubble) and (player_dist_sq <= BUBBLE_DIST_SQ)

	var is_behind_cam := (not became_visible) and (dist_sq > FRUSTUM_CULL_MIN_DIST_SQ) and (cam_fwd.length_squared() > 0.5) and ((global_position - ref_pos).dot(cam_fwd) < -2.5)

	# 3-Tier Metal iOS LOD:
	# - LOD0 (< 22m): 60 Hz full 25 bones + Slerp + auto-blink + expressions + <6m (±75°) Head Look-At
	# - LOD1 (22m..55m): 15 Hz Slerp, Look-At disabled
	# - LOD2 (> 55m visible): 5 Hz pose, skip face shader u_blink updates, 15 Hz kinematic NavMesh step
	var moving_reflex := _is_reflex_active() and _reflex_has_target and not _reflex_arrived
	_move_accum += delta
	if _lod_tier == 0:
		_lod0_pose_accum += delta
		var step_dt0 := minf(_move_accum, 0.10)
		var pose_dt0 := minf(_lod0_pose_accum, 0.10)
		_move_accum = 0.0
		_lod0_pose_accum = 0.0
		_tick_outdoor_movement(step_dt0, true, delta)
		_sync_rvo_avoidance(dist_sq)
		if _indoor_state == 0:
			_tick_micro_actions(step_dt0)
		if not is_behind_cam:
			_advance_and_apply_pose(pose_dt0, player_dist_sq, false)
	elif _lod_tier == 1:
		_anim_accum += delta
		if not became_visible and _anim_accum < LOD1_ANIM_INTERVAL:
			if not _is_phys_stationary and (moving_reflex or (_reaction_timer <= 0.0 and _pair_timer <= 0.0)):
				_apply_character_slide(_cached_horiz_vel, delta)
			return
		var step_dt1 := minf(_move_accum, 0.14)
		var pose_dt1 := minf(_anim_accum, 0.14)
		_move_accum = 0.0
		_anim_accum = 0.0
		_tick_outdoor_movement(step_dt1, true, delta)
		_sync_rvo_avoidance(dist_sq)
		if _indoor_state == 0:
			_tick_micro_actions(step_dt1)
		if not is_behind_cam:
			_advance_and_apply_pose(pose_dt1, player_dist_sq, false)
	else:
		# LOD2 (> 55m..185m visible): 15 Hz kinematic NavMesh step + 5 Hz pose (skip face u_blink updates!)
		_anim_accum += delta
		if became_visible or _move_accum >= KINEMATIC_STEP_INTERVAL:
			var step_dt_far := minf(_move_accum, 0.14)
			_move_accum = 0.0
			_tick_outdoor_movement(step_dt_far, false, -1.0)
			_sync_rvo_avoidance(dist_sq)
			if _indoor_state == 0:
				_tick_micro_actions(step_dt_far)
		if became_visible or _anim_accum >= LOD2_ANIM_INTERVAL:
			var pose_dt_far := minf(_anim_accum, 0.25)
			_anim_accum = 0.0
			if not is_behind_cam:
				_advance_and_apply_pose(pose_dt_far, player_dist_sq, true)


func _update_staged_indoor(delta: float) -> void:
	var dist_sq := 999.0
	if _player_ref != null and is_instance_valid(_player_ref):
		dist_sq = global_position.distance_squared_to(_player_ref.global_position)

	var suppress_in_bubble := GameState != null and (GameState.cinematic_playing or GameState.title_screen_open)

	# Tick indoor pose override (e.g., student raise_hand_class during class Q&A) & delayed Turn 2 replies!
	if _indoor_pose_override_timer > 0.0:
		_indoor_pose_override_timer = maxf(0.0, _indoor_pose_override_timer - delta)
		if _indoor_pose_override_timer <= 0.0:
			_indoor_pose_override_anim = ""
	if _indoor_reply_timer > 0.0:
		_tick_delayed_indoor_reply(delta)

	# Seamless Indoor Departure: say brief farewell & walk cleanly through hallways to room exit door!
	if _indoor_departing:
		_indoor_depart_timer -= delta
		var reached_exit := false
		if _indoor_wp_idx < _indoor_wp_count:
			if _step_indoor_walk_toward(_indoor_wp_list[_indoor_wp_idx], delta, 0.34):
				_indoor_wp_idx += 1
		else:
			reached_exit = _step_indoor_walk_toward(_indoor_depart_target, delta, 0.45)
		if reached_exit or _indoor_depart_timer <= 0.0:
			_finish_indoor_departure()
			return
		if _bubble_label != null:
			_bubble_label.visible = (_bubble_timer > 0.0) and not suppress_in_bubble
		_advance_and_apply_pose(delta, dist_sq)
		_sync_collider_enabled()
		return

	# State 1: Smoothly stand up from chair BEFORE walking away!
	if _indoor_move_state == 1:
		_moving_speed = 0.0
		_indoor_stand_timer -= delta
		if _indoor_stand_timer <= 0.0:
			_indoor_walk_elapsed = 0.0
			_indoor_move_state = 2 if (_indoor_use_center_wp or _indoor_wp_count > 0) else 3
		if _bubble_label != null:
			_bubble_label.visible = (_bubble_timer > 0.0) and not suppress_in_bubble
		_advance_and_apply_pose(delta, dist_sq)
		_sync_collider_enabled()
		return

	# State 2 (routing via hallway/clearance waypoints) & State 3 (walking smoothly to target slot at 1.05 m/s)
	if _indoor_move_state == 2 or _indoor_move_state == 3:
		if _is_reflex_active():
			_moving_speed = 0.0
			if _reflex_has_look:
				var rdx_in := _reflex_look_pos.x - global_position.x
				var rdz_in := _reflex_look_pos.z - global_position.z
				if rdx_in * rdx_in + rdz_in * rdz_in > 0.04:
					rotation.y = lerp_angle(rotation.y, atan2(-rdx_in, -rdz_in), clampf(delta * 8.0, 0.0, 1.0))
		elif _reaction_timer > 0.0:
			_moving_speed = 0.0
			rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(delta * 8.0, 0.0, 1.0))
		else:
			_indoor_walk_elapsed += delta
			var dest := _indoor_target_pos
			var arrive_tol := 0.10
			if _indoor_move_state == 2:
				if _indoor_wp_idx < _indoor_wp_count:
					dest = _indoor_wp_list[_indoor_wp_idx]
					arrive_tol = 0.32
				else:
					dest = _indoor_waypoint_pos
					arrive_tol = 0.36
			var arrived := _step_indoor_walk_toward(dest, delta, arrive_tol)
			if arrived or _indoor_walk_elapsed > 38.0:
				if _indoor_move_state == 2 and _indoor_walk_elapsed <= 38.0:
					if _indoor_wp_idx < _indoor_wp_count:
						_indoor_wp_idx += 1
						if _indoor_wp_idx >= _indoor_wp_count:
							_indoor_move_state = 3
					else:
						_indoor_move_state = 3
				else:
					# Clean arrival at new slot -> sync seat_height, seated flag, activity & yaw!
					global_position = _indoor_target_pos
					_indoor_current_slot_name = _indoor_target_slot_name
					_indoor_target_slot_name = ""
					_current_slot_is_seated = _indoor_target_is_seated
					_current_seat_height = _indoor_target_seat_height if _indoor_target_seat_height > 0.05 else 0.46
					_indoor_slot_activity = _indoor_target_activity
					_indoor_slot_alt_activity = _indoor_target_alt_activity
					_indoor_slot_prop = _indoor_target_prop
					_indoor_slot_alt_prop = _indoor_target_alt_prop
					_indoor_slot_yaw = _indoor_target_yaw
					_indoor_move_state = 0
					_indoor_wp_count = 0
					_indoor_wp_idx = 0
					_moving_speed = 0.0
					_indoor_cycle_count += 1
					_indoor_dwell_timer = 18.0 + float((_rng_seed * 13 + _indoor_cycle_count * 7) % 15)
					_indoor_intent_text = _build_indoor_intent_text(_indoor_current_slot_name, _indoor_slot_activity)
					if goal_building_id == "medical_clinic" and (_indoor_current_slot_name == "ward_check_1" or _indoor_current_slot_name == "ward_check_2" or _indoor_current_slot_name == "iv_check"):
						_indoor_special_chat_cd = 1.8
					if npc_id == "fam_wife" and GameState != null:
						sync_dynamic_outfit(GameState.time_of_day, _indoor_slot_activity, false)
		if _bubble_label != null:
			_bubble_label.visible = (_bubble_timer > 0.0) and not suppress_in_bubble
		_advance_and_apply_pose(delta, dist_sq)
		_sync_collider_enabled()
		return

	# State 0: Dwelling naturally at current indoor slot (Indoor Utility AI 2.0)
	_moving_speed = 0.0
	var is_sleeping := (_is_bed_lying_pose(_indoor_slot_activity) or _is_bed_lying_pose(goal_activity))
	var is_seated_here := _current_slot_is_seated
	_tick_indoor_needs_drift(delta, is_sleeping, is_seated_here)
	if _is_reflex_active():
		if not is_sleeping and not is_seated_here and _reflex_has_look:
			var rdx0 := _reflex_look_pos.x - global_position.x
			var rdz0 := _reflex_look_pos.z - global_position.z
			if rdx0 * rdx0 + rdz0 * rdz0 > 0.04:
				rotation.y = lerp_angle(rotation.y, atan2(-rdx0, -rdz0), clampf(delta * 8.0, 0.0, 1.0))
	elif _reaction_timer > 0.0:
		if not is_sleeping and not is_seated_here:
			rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(delta * 8.0, 0.0, 1.0))
	elif _pair_timer > 0.0:
		if not is_sleeping and not is_seated_here:
			rotation.y = lerp_angle(rotation.y, _pair_yaw, clampf(delta * 6.0, 0.0, 1.0))
	else:
		rotation.y = lerp_angle(rotation.y, _indoor_slot_yaw, clampf(delta * 6.5, 0.0, 1.0))
		_micro_timer -= delta
		if _micro_timer <= 0.0:
			_micro_stage = (_micro_stage + 1) % 2
			_micro_timer = 10.0 + float((_rng_seed + _micro_stage * 3) % 7)

		# Medical Clinic Ward Rounds (doctors/nurses look toward bedridden patients & run 2-way checkup chat!)
		if goal_building_id == "medical_clinic" and not is_sleeping:
			_try_medical_ward_round_interaction(delta, dist_sq)

		# School Class Interactive Q&A (teachers ask questions every 16-26s -> student raises hand raise_hand_class & answers!)
		if goal_building_id == "school" and not is_sleeping:
			_try_school_class_qa(delta, dist_sq)

		# V13.0.0 Unlocked Seated & Standing Indoor 2-Turn Pair Chats within 3.8m (same floor!)
		if _indoor_chat_cooldown > 0.0:
			_indoor_chat_cooldown = maxf(0.0, _indoor_chat_cooldown - delta)
		var is_bed_slot: bool = _is_bed_or_bunk_slot(_indoor_current_slot_name, _indoor_slot_activity)
		var skip_class_chatter: bool = (goal_building_id == "school" and is_student)
		if not is_sleeping and not is_bed_slot and not skip_class_chatter and _indoor_reply_timer <= 0.0 and _indoor_chat_cooldown <= 0.0:
			_indoor_chat_check_accum += delta
			if _indoor_chat_check_accum >= 1.5:
				_indoor_chat_check_accum = 0.0
				_try_spontaneous_indoor_pair_chat(dist_sq)

		# 18-32s Room-Local Utility AI 2.0 Cycle: non-pinned NPCs score & walk to best unoccupied ActivitySlot!
		if not is_sleeping and not _is_indoor_role_pinned() and _indoor_slots_cache.size() >= 2:
			_indoor_dwell_timer -= delta
			if _indoor_dwell_timer <= 0.0:
				if not _begin_indoor_slot_transition():
					_indoor_dwell_timer = 8.0 + float((_rng_seed + _indoor_cycle_count) % 6)

	if _bubble_label != null:
		_bubble_label.visible = (_bubble_timer > 0.0) and not suppress_in_bubble
	_advance_and_apply_pose(delta, dist_sq)
	_sync_collider_enabled()


func _step_indoor_walk_toward(dest: Vector3, delta: float, arrive_radius: float) -> bool:
	var dx := dest.x - global_position.x
	var dz := dest.z - global_position.z
	var dist := sqrt(dx * dx + dz * dz)
	if dist <= arrive_radius:
		_moving_speed = 0.0
		return true

	var walk_spd: float = 2.45 if (_indoor_departing and crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE) else INDOOR_WALK_SPEED
	var inv_d := 1.0 / maxf(dist, 0.0001)
	var vx := dx * inv_d * walk_spd
	var vz := dz * inv_d * walk_spd

	# Gentle indoor politeness around Thủ Trưởng (curve cleanly, never walk through Player!)
	if _player_ref != null and is_instance_valid(_player_ref):
		var px := global_position.x - _player_ref.global_position.x
		var pz := global_position.z - _player_ref.global_position.z
		var dp2 := px * px + pz * pz
		if dp2 < 1.10 * 1.10 and dp2 > 0.0004:
			var dp := sqrt(dp2)
			var away_x := px / dp
			var away_z := pz / dp
			var approach := -(vx * away_x + vz * away_z)
			if approach > 0.0:
				vx += away_x * approach
				vz += away_z * approach
				# Slight side-step around Thủ Trưởng
				vx += away_z * 0.62
				vz -= away_x * 0.62
			if dp < 0.72:
				vx += away_x * (0.72 - dp) * 1.8
				vz += away_z * (0.72 - dp) * 1.8

	var spd := sqrt(vx * vx + vz * vz)
	if spd > walk_spd:
		var scale_v := walk_spd / spd
		vx *= scale_v
		vz *= scale_v
		spd = walk_spd

	var step_dist := spd * delta
	var dy_step := dest.y - global_position.y
	if step_dist >= dist:
		global_position.x = dest.x
		global_position.z = dest.z
		global_position.y = dest.y
		_moving_speed = spd
		return true

	global_position.x += vx * delta
	global_position.z += vz * delta
	if absf(dy_step) > 0.04:
		# Exact linear ramp elevation coupling along 2-story U-staircase flights (0 floating / 0 sinking!)
		var step_frac := clampf(step_dist / maxf(dist, 0.001), 0.0, 1.0)
		global_position.y = lerpf(global_position.y, dest.y, step_frac)
	else:
		global_position.y = lerpf(global_position.y, dest.y, clampf(delta * 8.0, 0.0, 1.0))
	_moving_speed = spd
	if spd > 0.12:
		var move_yaw := atan2(-vx, -vz)
		rotation.y = lerp_angle(rotation.y, move_yaw, clampf(delta * 7.5, 0.0, 1.0))
	return false


func _is_indoor_role_pinned() -> bool:
	if _is_bed_lying_pose(goal_activity) or _is_bed_lying_pose(_indoor_slot_activity):
		return true
	if _indoor_current_slot_name.begins_with("ward_bed_") or goal_slot_name.begins_with("ward_bed_"):
		return true
	if (_indoor_current_slot_name == "exam_patient" or goal_slot_name == "exam_patient") and faction_group != "medical":
		return true
	if _indoor_current_slot_name == "bed_2" or goal_slot_name == "bed_2":
		return true
	if (_indoor_current_slot_name == "bed_1" or goal_slot_name == "bed_1") and faction_group != "medical":
		return true
	if goal_building_id == "submarine_interior" and (
		goal_slot_name == "sub_cic_helm"
		or (crew_duty_state == CREW_BOARDED_ON_DUTY and (goal_slot_name == "sub_cic_sonar" or goal_slot_name == "sub_cic_periscope"))
	):
		return true
	if goal_building_id == "school" and is_student and (goal_activity == "study_class" or goal_activity == "study_write"):
		return true
	if _indoor_current_slot_name.begins_with("officer_bed_") or goal_slot_name.begins_with("officer_bed_") or _indoor_current_slot_name.begins_with("vip_bed_") or goal_slot_name.begins_with("vip_bed_"):
		return true
	if goal_building_id == "hq_command":
		if npc_id == "hq_personnel" or goal_slot_name == "hq_personnel_slot":
			return true
		if _indoor_current_slot_name.begins_with("meeting_chair_") or goal_slot_name.begins_with("meeting_chair_"):
			return true
	if goal_building_id == "guest_house":
		if _indoor_current_slot_name.begins_with("delegation_") or goal_slot_name.begins_with("delegation_"):
			return true
	if goal_building_id == "commander_home":
		if goal_slot_name == "study_son" or goal_slot_name == "study_daughter":
			return true
		if goal_activity == "eat_meal" and goal_slot_name.begins_with("dining_"):
			return true
		if goal_activity == "sit_watch_tv":
			return true
	if goal_building_id == "library_hall" and (goal_slot_name == "stage_guitar" or goal_slot_name == "stage_singer"):
		return true
	return false


func _is_slot_allowed_for_npc(entry: Dictionary, room_node: Node3D) -> bool:
	var sname := str(entry.get("name", ""))
	var sact := str(entry.get("activity", ""))
	if sname.is_empty():
		return false
	# Never auto-walk into sleeping beds/bunks or inpatient ward beds during awake room-local activity!
	if _is_bed_or_bunk_slot(sname, sact):
		return false

	var pose_info := _extract_slot_world_pose(entry, room_node)
	var spos: Vector3 = pose_info["pos"]
	var floor_y := room_node.global_position.y
	# Stay on walkable floor plane(s) — allow Floor 2 for 2-story hq_command (Y=4.80) & guest_house (Y=4.20)!
	var on_floor1 := absf(spos.y - floor_y) <= 0.22
	var on_floor2 := false
	if goal_building_id == "hq_command":
		on_floor2 = absf(spos.y - (floor_y + 4.80)) <= 0.22
	elif goal_building_id == "guest_house":
		on_floor2 = absf(spos.y - (floor_y + 4.20)) <= 0.22
	if not on_floor1 and not on_floor2:
		return false

	# Never walk onto a chair/spot where Thủ Trưởng is sitting or standing right now!
	if _player_ref != null and is_instance_valid(_player_ref):
		var dxp := spos.x - _player_ref.global_position.x
		var dzp := spos.z - _player_ref.global_position.z
		var dyp := absf(spos.y - _player_ref.global_position.y)
		if dyp < 1.8 and dxp * dxp + dzp * dzp < 0.90 * 0.90:
			return false

	match goal_building_id:
		"hq_command":
			if sname == "commander_chair" or sname.begins_with("meeting_chair_"):
				return false
			if sname == "hq_personnel_slot":
				return npc_id == "hq_personnel"
			# V13.0.0 Strict P.201-P.204 HQ Officer Room-Owner Lock!
			if HQ_OFFICE_OWNER_MAP.has(sname):
				return str(HQ_OFFICE_OWNER_MAP[sname]) == npc_id
			return true
		"marine_barracks", "uav_barracks":
			# Lock barracks duty_desk strictly to the soldier currently assigned duty_desk!
			if sname == "duty_desk" or sname == "uav_duty_desk":
				return goal_slot_name == sname
			return true
		"guest_house":
			if sname.begins_with("delegation_"):
				return faction_group == "visitor"
			if sname == "reception":
				return faction_group == "civilian" or npc_id == "term_1" or npc_id == "term_2"
			if sname.begins_with("dining_"):
				var gh_hr: float = GameState.time_of_day if GameState != null else 12.0
				var gh_meal_ok: bool = (gh_hr >= 5.5 and gh_hr < 8.25) or (gh_hr >= 11.25 and gh_hr < 13.75) or (gh_hr >= 17.5 and gh_hr < 20.75)
				if not gh_meal_ok and goal_activity != "eat_meal":
					return false
			return true
		"commander_home":
			# Keep Living Room + Kitchen/Dining open zone roaming partition-safe (never cross Kids/Master walls or take Commander's seat!)
			if sname == "sit_tea" or sname == "dining_commander" or sname == "read_diary" or sname == "study_son" or sname == "study_daughter":
				return false
			var ch_hr: float = GameState.time_of_day if GameState != null else 12.0
			if sname == "cook" and (ch_hr >= 20.5 or ch_hr < 5.0):
				return false
			if sname.begins_with("dining_"):
				var ch_meal_ok: bool = (ch_hr >= 5.5 and ch_hr < 8.25) or (ch_hr >= 11.25 and ch_hr < 13.75) or (ch_hr >= 17.5 and ch_hr < 20.75)
				if not ch_meal_ok and goal_activity != "eat_meal":
					return false
			if npc_id == "fam_wife":
				return sname == "cook" or sname == "sofa_wife" or sname == "armchair" or sname == "dining_wife"
			if npc_id == "fam_son":
				return sname == "sofa_kid" or sname == "armchair" or sname == "dining_son"
			if npc_id == "fam_daughter":
				return sname == "armchair" or sname == "sofa_kid" or sname == "dining_daughter"
			return sname == "armchair" or sname == "sofa_kid"
		"medical_clinic":
			if faction_group == "medical":
				if npc_id == "med_doc" or npc_id == "med_doc_2":
					return sname == "doctor_desk" or sname == "ultrasound_op" or sname == "ward_check_1" or sname == "ward_check_2" or sname == "cabinet_check" or sname == "iv_check"
				if npc_id == "med_nurse" or npc_id == "med_nurse_2":
					return sname == "triage_desk" or sname == "pharmacy" or sname == "cabinet_check" or sname == "ward_check_1" or sname == "ward_check_2" or sname == "iv_check"
				if npc_id == "med_medic":
					return sname == "stretcher_prep" or sname == "triage_desk" or sname == "iv_check" or sname == "ward_check_2" or sname == "pharmacy"
				return sname == "doctor_desk" or sname == "ultrasound_op" or sname == "triage_desk" or sname == "pharmacy" or sname == "cabinet_check" or sname == "ward_check_1" or sname == "ward_check_2" or sname == "iv_check" or sname == "stretcher_prep"
			if is_military and (assigned_post_id == "post_clinic" or npc_id == "csb8002_med" or npc_id == "csb8005_med"):
				return sname == "triage_desk" or sname == "pharmacy" or sname == "stretcher_prep" or sname == "cabinet_check" or sname == "iv_check" or sname == "ward_check_1" or sname == "ward_check_2"
			return sname.begins_with("wait_chair_")
		"school":
			if npc_id == "sch_teacher":
				return sname == "teacher" or sname == "aisle_check"
			if npc_id == "sch_teacher_2":
				return sname == "ms_teacher" or sname == "aisle_check"
			if school_level == "middle":
				return sname.begins_with("ms_desk_")
			if school_level == "primary" or is_child:
				return sname.begins_with("pri_desk_")
			return sname.begins_with("pri_desk_") or sname.begins_with("ms_desk_")
		"logistics_warehouse":
			return sname == "logistics_desk" or sname == "crate_check_1" or sname == "crate_check_2" or sname == "forklift_bay"
		"oil_gas_hq":
			if sname == "og_director_desk":
				return npc_id == "og_director"
			return (
				sname == "og_scada_1"
				or sname == "og_scada_2"
				or sname == "og_geology_desk"
				or sname == "og_admin_desk"
				or sname == "og_sandtable_n"
				or sname == "og_sandtable_w"
				or sname == "og_core_rack"
				or sname == "og_scada_wall"
			)
		"mainland_terminal":
			if npc_id == "term_1" or npc_id == "term_2":
				return sname == "ticket_desk" or sname == "postal_sort" or sname == "board_check"
			return sname.begins_with("wait_") or sname == "board_check"
		"library_hall":
			if sname == "stage_guitar" or sname == "stage_singer":
				return false
			return true
		"submarine_interior":
			# Keep Kilo 636 crew strictly within their own watertight compartment (never walk through bulkheads!)
			if sname == "sub_cic_helm":
				return false
			if npc_id == "sub_4" and sname == "sub_galley_mess":
				return false
			var cur_lz := room_node.to_local(global_position).z
			var tgt_lz := room_node.to_local(spos).z
			return _get_sub_compartment_idx(cur_lz) == _get_sub_compartment_idx(tgt_lz)
		_:
			if goal_building_id.begins_with("civilian_house_"):
				if sname == "study" and not is_student:
					return false
				var civ_hr: float = GameState.time_of_day if GameState != null else 12.0
				if sname == "cook" and (civ_hr >= 20.5 or civ_hr < 5.0):
					return false
				if sname == "eat_dinner" or sname == "eat_dinner_2":
					var civ_meal_ok: bool = (civ_hr >= 5.5 and civ_hr < 8.25) or (civ_hr >= 11.25 and civ_hr < 13.75) or (civ_hr >= 17.5 and civ_hr < 20.75)
					if not civ_meal_ok and goal_activity != "eat_meal":
						return false
				return true
			return true


func _resolve_indoor_slot_activity_and_prop(slot_name: String, raw_act: String, is_seated: bool) -> Dictionary:
	var act := raw_act
	var alt_act := raw_act
	var prop := "none"
	var alt_prop := "none"

	if slot_name == "bookcase_browse" or slot_name == "bookshelf_browse" or slot_name == "showcase_view":
		act = "patrol_talk"
		alt_act = "idle"
		prop = "open_book"
		alt_prop = "book"
	elif slot_name == "briefing_1" or slot_name == "chief_of_staff_stand" or slot_name == "sandtable_west" or slot_name == "sandtable_east" or slot_name == "plotting_west" or slot_name == "plotting_east" or slot_name == "chart_inspect" or slot_name == "uav_map_table":
		act = "brief_tactical_map" if is_military else "inspect_sandtable"
		alt_act = "inspect_sandtable" if is_military else "patrol_talk"
		prop = "none" if act == "brief_tactical_map" else "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "ops_console" or slot_name == "barometer_check" or slot_name == "rifle_rack_check":
		act = "inspect_cargo"
		alt_act = "patrol_talk"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "roster_board" or slot_name == "status_board" or slot_name == "roster_check" or slot_name == "board_check":
		act = "patrol_talk"
		alt_act = "idle"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "cabinet_check" or slot_name == "ward_check" or slot_name == "ward_check_1" or slot_name == "ward_check_2" or slot_name == "ultrasound_op" or slot_name == "iv_check" or slot_name == "stretcher_prep":
		var is_doctor := (npc_id == "med_doc" or npc_id == "med_doc_2")
		act = "doctor_exam" if is_doctor else "inspect_cargo"
		alt_act = "patrol_talk"
		prop = "stethoscope" if is_doctor else "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "triage_desk":
		act = "type_console"
		alt_act = "sit_talk"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "logistics_desk" or slot_name == "hq_personnel_slot":
		act = "type_console"
		alt_act = "sit_talk"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "crate_check_1" or slot_name == "crate_check_2" or slot_name == "forklift_bay":
		act = "inspect_cargo"
		alt_act = "patrol_talk"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "og_director_desk":
		act = "read_book_2hand"
		alt_act = "sit_talk"
		prop = "open_book"
		alt_prop = "clipboard"
	elif slot_name == "og_scada_1" or slot_name == "og_scada_2":
		act = "type_console"
		alt_act = "sit_talk"
		prop = "none"
		alt_prop = "rugged_tablet"
	elif slot_name == "og_geology_desk" or slot_name == "og_admin_desk":
		act = "type_console"
		alt_act = "sit_talk"
		prop = "none"
		alt_prop = "clipboard"
	elif slot_name == "og_sandtable_n" or slot_name == "og_sandtable_w":
		act = "inspect_sandtable"
		alt_act = "patrol_talk"
		prop = "rugged_tablet"
		alt_prop = "clipboard"
	elif slot_name == "og_core_rack":
		act = "examine_med"
		alt_act = "inspect_cargo"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "og_scada_wall":
		act = "patrol_talk"
		alt_act = "inspect_cargo"
		prop = "walkie_talkie"
		alt_prop = "rugged_tablet"
	elif slot_name == "sofa_wife" or slot_name == "sofa_kid" or slot_name == "armchair":
		act = "drink_tea" if npc_id == "fam_wife" else "sit_talk"
		alt_act = "sit_chair"
		prop = "tea_cup" if npc_id == "fam_wife" else "none"
		alt_prop = prop
	elif slot_name.begins_with("dining_"):
		act = "eat_meal"
		alt_act = "sit_talk"
		prop = "none"
		alt_prop = "none"
	elif slot_name == "study_son" or slot_name == "study_daughter":
		act = "study_write"
		alt_act = "read_book_2hand"
		prop = "pen"
		alt_prop = "open_book"
	elif slot_name == "torpedo_bay" or slot_name == "sub_torpedo_port" or slot_name == "sub_torpedo_stbd" or slot_name == "sub_reactor_watch" or slot_name == "sub_diesel_stbd":
		act = "inspect_cargo"
		alt_act = "patrol_talk"
		prop = "clipboard"
		alt_prop = "wrench"
	elif slot_name == "sub_cic_chart" or slot_name == "sub_cic_periscope" or slot_name == "sub_switchboard_check":
		act = "inspect_sandtable" if slot_name == "sub_cic_chart" else "inspect_cargo"
		alt_act = "patrol_talk"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "sub_galley_cook":
		act = "cook_stir_2hand"
		alt_act = "cook_stir_2hand"
		prop = "cooking_pan"
		alt_prop = "cooking_pan"
	elif slot_name == "sub_galley_prep" or slot_name == "sub_galley_serve":
		act = "patrol_talk"
		alt_act = "idle"
		prop = "tea_cup"
		alt_prop = "clipboard"
	elif slot_name.begins_with("officer_desk_") or slot_name == "uav_desk_study":
		act = "read_book_2hand"
		alt_act = "sit_talk"
		prop = "open_book"
		alt_prop = "clipboard"
	elif slot_name.begins_with("lounge_") or slot_name.begins_with("uav_tea_"):
		act = "read_book_2hand" if _is_bed_lying_pose(goal_activity) else "drink_tea"
		alt_act = "sit_talk"
		prop = "open_book" if _is_bed_lying_pose(goal_activity) else "tea_cup"
		alt_prop = "tea_cup"
	elif slot_name == "uav_board_inspect":
		act = "patrol_talk"
		alt_act = "idle"
		prop = "clipboard"
		alt_prop = "clipboard"
	elif slot_name == "tea_table_stand" or slot_name == "lounge_stand" or slot_name == "window_observe" or slot_name == "desk_log":
		act = "idle"
		alt_act = "patrol_talk"
		prop = "tea_cup" if slot_name == "tea_table_stand" else ("clipboard" if is_military else "none")
		alt_prop = prop
	else:
		match raw_act:
			"cook":
				act = "cook_stir_2hand"
				alt_act = "idle"
				prop = "cooking_pan"
				alt_prop = "tea_cup"
			"pharmacy":
				act = "inspect_cargo"
				alt_act = "patrol_talk"
				prop = "clipboard"
				alt_prop = "clipboard"
			"postal_sort":
				act = "sort_mail"
				alt_act = "patrol_talk"
				prop = "mail_stamp"
				alt_prop = "clipboard"
			"weigh_fish", "sort_fish":
				act = "sort_fish"
				alt_act = "patrol_talk"
				prop = "fish_tray"
				alt_prop = "clipboard"
			"teach":
				act = "chalk_teach"
				alt_act = "talk_pair"
				prop = "chalk"
				alt_prop = "open_book"
			"drink_tea":
				act = "drink_tea"
				alt_act = "sit_talk"
				prop = "tea_cup"
				alt_prop = "tea_cup"
			"eat_meal":
				act = "eat_meal"
				alt_act = "sit_talk"
				prop = "none"
				alt_prop = "none"
			"study_class", "study_write":
				act = "study_write"
				alt_act = "read_book_2hand"
				prop = "pen"
				alt_prop = "open_book"
			"read_book", "read_book_2hand":
				act = "read_book_2hand"
				alt_act = "sit_talk"
				prop = "stethoscope" if ((npc_id == "med_doc" or npc_id == "med_doc_2") and slot_name == "doctor_desk") else "open_book"
				alt_prop = "clipboard" if (npc_id == "med_doc" or npc_id == "med_doc_2") else "open_book"
			"type_console", "type_radar":
				act = "type_console"
				alt_act = "sit_talk"
				prop = "none"
				alt_prop = "clipboard"
			"sit_watch_tv":
				act = "sit_watch_tv"
				alt_act = "sit_talk"
				prop = "tea_cup" if npc_id == "fam_wife" else "none"
				alt_prop = prop
			"sit_chair", "sit_talk":
				act = raw_act
				alt_act = "sit_talk" if raw_act == "sit_chair" else "sit_chair"
				prop = "clipboard" if is_military else "none"
				alt_prop = prop
			"brief_tactical_map":
				act = "brief_tactical_map"
				alt_act = "inspect_sandtable"
				prop = "none"
				alt_prop = "clipboard"
			"bed_rest":
				act = "bed_rest"
				alt_act = "bed_rest"
				prop = "none"
				alt_prop = "none"
			"barista":
				act = "barista"
				alt_act = "cook_stir_2hand"
				prop = "tea_cup"
				alt_prop = "tea_cup"
			"sing":
				act = "sing"
				alt_act = "wave"
				prop = "none"
				alt_prop = "none"
			_:
				if is_seated:
					act = "sit_talk"
					alt_act = "sit_chair"
				else:
					act = "idle"
					alt_act = "patrol_talk"

	# Bidirectional seated contract: never stand in a seated slot OR sit on an invisible chair!
	if is_seated:
		if not HumanoidRigHelper.is_seated_activity(act):
			act = "sit_talk"
		if not HumanoidRigHelper.is_seated_activity(alt_act):
			alt_act = "sit_chair"
	else:
		if HumanoidRigHelper.is_seated_activity(act):
			act = "patrol_talk"
		if HumanoidRigHelper.is_seated_activity(alt_act):
			alt_act = "idle"

	return {"act": act, "alt_act": alt_act, "prop": prop, "alt_prop": alt_prop}


func _get_sub_compartment_idx(local_z: float) -> int:
	if local_z > 15.5:
		return 1
	if local_z > 4.5:
		return 2
	if local_z > -5.5:
		return 3
	if local_z > -15.5:
		return 4
	return 5


func _get_room_clearance_local_pos() -> Vector3:
	match goal_building_id:
		"submarine_interior":
			var sub_z := 0.0
			if _indoor_room_ref != null and is_instance_valid(_indoor_room_ref):
				sub_z = _indoor_room_ref.to_local(global_position).z
			return Vector3(0.0, 0.0, sub_z) # Center aisle strictly inside own watertight compartment!
		"hq_command":
			return Vector3(0.0, 0.0, 3.35) # Wide open walkway south of 3D Sandtable!
		"radar_ops":
			return Vector3(0.0, 0.0, 2.35) # Wide open walkway south of Central Plotting Station!
		"marine_barracks":
			return Vector3(0.0, 0.0, 0.0)
		"meteo_station":
			return Vector3(0.0, 0.0, 0.30)
		"guest_house":
			return Vector3(0.0, 0.0, 0.80)
		"medical_clinic":
			return Vector3(0.0, 0.0, 0.35)
		"seafood_house":
			return Vector3(0.45, 0.0, 0.55)
		"mainland_terminal":
			return Vector3(0.0, 0.0, 0.30)
		"library_hall":
			return Vector3(0.0, 0.0, 0.35)
		"school":
			return Vector3(0.0, 0.0, 0.20)
		"commander_home":
			return Vector3(-4.2, 0.0, 1.40) # Wide open walkway between Living Room & Kitchen/Dining (0 walls!)
		"logistics_warehouse":
			return Vector3(0.0, 0.0, 0.50) # Wide open center cargo aisle between pallet racks!
		"oil_gas_hq":
			return Vector3(0.0, 0.0, 0.20) # Open central gallery clearing Sandtable & Director Office partition!
		_:
			if goal_building_id.begins_with("civilian_house_"):
				return Vector3(0.0, 0.0, 0.85)
			return Vector3(0.0, 0.0, 0.55)


func _push_indoor_wp_local(room_node: Node3D, local_pt: Vector3, floor_y: float) -> void:
	if _indoor_wp_count >= MAX_INDOOR_WPS:
		return
	if _indoor_wp_list.size() < MAX_INDOOR_WPS:
		_indoor_wp_list.resize(MAX_INDOOR_WPS)
	var wp := room_node.global_transform * local_pt
	wp.y = floor_y + local_pt.y
	if _indoor_wp_count > 0:
		var prev := _indoor_wp_list[_indoor_wp_count - 1]
		var dxp := wp.x - prev.x
		var dzp := wp.z - prev.z
		if dxp * dxp + dzp * dzp < 0.25 * 0.25 and absf(wp.y - prev.y) < 0.25:
			return
	else:
		var dxc := wp.x - global_position.x
		var dzc := wp.z - global_position.z
		if dxc * dxc + dzc * dzc < 0.25 * 0.25 and absf(wp.y - global_position.y) < 0.25:
			return
	_indoor_wp_list[_indoor_wp_count] = wp
	_indoor_wp_count += 1


func _push_hq_f2_room_exit_wps(room_node: Node3D, cur_local: Vector3, slot_name: String, floor_y: float) -> void:
	var f2 := 4.80
	if cur_local.x < -9.4 or slot_name == "office_pol_1" or slot_name == "office_pol_2" or slot_name == "office_cos_1":
		var dz_w := -0.30 if (cur_local.z < 2.2 or slot_name == "office_pol_1" or slot_name == "office_pol_2") else 5.10
		_push_indoor_wp_local(room_node, Vector3(-10.80, f2, dz_w), floor_y)
		_push_indoor_wp_local(room_node, Vector3(-8.30, f2, dz_w), floor_y)
		_push_indoor_wp_local(room_node, Vector3(-8.30, f2, -5.60), floor_y)
	elif cur_local.x > 9.4 or slot_name.begins_with("office_ops_") or slot_name.begins_with("office_log_") or slot_name == "office_c4isr_1":
		var dz_e := -0.30 if (cur_local.z < 2.2 or slot_name.begins_with("office_ops_")) else 5.10
		_push_indoor_wp_local(room_node, Vector3(10.80, f2, dz_e), floor_y)
		_push_indoor_wp_local(room_node, Vector3(8.30, f2, dz_e), floor_y)
		_push_indoor_wp_local(room_node, Vector3(8.30, f2, -5.60), floor_y)
	elif cur_local.z > -3.1 or slot_name.begins_with("meeting_chair_"):
		if cur_local.z > 2.2:
			var side_x := -5.00 if cur_local.x < 0.0 else 5.00
			_push_indoor_wp_local(room_node, Vector3(side_x, f2, 3.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(side_x, f2, -1.25), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, -1.65), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, -3.00), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, -5.60), floor_y)


func _push_hq_f2_room_enter_wps(room_node: Node3D, tgt_local: Vector3, slot_name: String, floor_y: float) -> void:
	var f2 := 4.80
	if tgt_local.x < -9.4 or slot_name == "office_pol_1" or slot_name == "office_pol_2" or slot_name == "office_cos_1":
		var dz_w := -0.30 if (tgt_local.z < 2.2 or slot_name == "office_pol_1" or slot_name == "office_pol_2") else 5.10
		_push_indoor_wp_local(room_node, Vector3(-8.30, f2, -5.60), floor_y)
		_push_indoor_wp_local(room_node, Vector3(-8.30, f2, dz_w), floor_y)
		_push_indoor_wp_local(room_node, Vector3(-10.80, f2, dz_w), floor_y)
	elif tgt_local.x > 9.4 or slot_name.begins_with("office_ops_") or slot_name.begins_with("office_log_") or slot_name == "office_c4isr_1":
		var dz_e := -0.30 if (tgt_local.z < 2.2 or slot_name.begins_with("office_ops_")) else 5.10
		_push_indoor_wp_local(room_node, Vector3(8.30, f2, -5.60), floor_y)
		_push_indoor_wp_local(room_node, Vector3(8.30, f2, dz_e), floor_y)
		_push_indoor_wp_local(room_node, Vector3(10.80, f2, dz_e), floor_y)
	elif tgt_local.z > -3.1 or slot_name.begins_with("meeting_chair_"):
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, -5.60), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, -3.00), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, -1.65), floor_y)
		if tgt_local.z > 2.2:
			var side_x := -5.00 if tgt_local.x < 0.0 else 5.00
			_push_indoor_wp_local(room_node, Vector3(side_x, f2, -1.25), floor_y)
			_push_indoor_wp_local(room_node, Vector3(side_x, f2, 3.85), floor_y)


func _push_hq_stair_ascend_wps(room_node: Node3D, floor_y: float) -> void:
	# Exact Grand U-Stairwell (hq_command_interior.gd): Archway (9.80,-8.00) -> Flight 1 -> Half-Landing (Y=2.40) -> Flight 2 -> Top (Y=4.80)
	_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, -5.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, -8.00), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.20, 0.0, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.45, 0.0, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.95, 2.40, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.00, 2.40, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.00, 2.40, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.95, 2.40, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.45, 4.80, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.70, 4.80, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.70, 4.80, -5.60), floor_y)


func _push_hq_stair_descend_wps(room_node: Node3D, floor_y: float) -> void:
	_push_indoor_wp_local(room_node, Vector3(10.70, 4.80, -5.60), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.70, 4.80, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.45, 4.80, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.95, 2.40, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.00, 2.40, -12.90), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.00, 2.40, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.95, 2.40, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.45, 0.0, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.20, 0.0, -9.80), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, -8.00), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, -5.80), floor_y)


func _push_gh_f2_room_exit_wps(room_node: Node3D, cur_local: Vector3, floor_y: float) -> void:
	var f2 := 4.20
	if cur_local.x < -2.1:
		var dz_w := -5.00 if cur_local.z < -2.5 else (0.00 if cur_local.z < 2.5 else 5.00)
		_push_indoor_wp_local(room_node, Vector3(-3.30, f2, dz_w), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, dz_w), floor_y)
	elif cur_local.x > 2.1:
		var dz_e := -0.85 if cur_local.z < 2.0 else 4.65
		_push_indoor_wp_local(room_node, Vector3(3.30, f2, dz_e), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, dz_e), floor_y)


func _push_gh_f2_room_enter_wps(room_node: Node3D, tgt_local: Vector3, floor_y: float) -> void:
	var f2 := 4.20
	if tgt_local.x < -2.1:
		var dz_w := -5.00 if tgt_local.z < -2.5 else (0.00 if tgt_local.z < 2.5 else 5.00)
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, dz_w), floor_y)
		_push_indoor_wp_local(room_node, Vector3(-3.30, f2, dz_w), floor_y)
	elif tgt_local.x > 2.1:
		var dz_e := -0.85 if tgt_local.z < 2.0 else 4.65
		_push_indoor_wp_local(room_node, Vector3(0.0, f2, dz_e), floor_y)
		_push_indoor_wp_local(room_node, Vector3(3.30, f2, dz_e), floor_y)


func _push_gh_stair_ascend_wps(room_node: Node3D, floor_y: float) -> void:
	# Exact NE U-Staircase (guest_house_interior.gd): Flight 1 (+X, Z=-4.30) -> East Half-Landing (Y=2.10) -> Flight 2 (-X, Z=-6.50, Y=4.20)
	_push_indoor_wp_local(room_node, Vector3(3.60, 0.0, -4.30), floor_y)
	_push_indoor_wp_local(room_node, Vector3(4.45, 0.0, -4.30), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.35, 2.10, -4.30), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.15, 2.10, -4.30), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.15, 2.10, -6.50), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.35, 2.10, -6.50), floor_y)
	_push_indoor_wp_local(room_node, Vector3(4.45, 4.20, -6.50), floor_y)
	_push_indoor_wp_local(room_node, Vector3(0.0, 4.20, -6.50), floor_y)


func _push_gh_stair_descend_wps(room_node: Node3D, floor_y: float) -> void:
	_push_indoor_wp_local(room_node, Vector3(0.0, 4.20, -6.50), floor_y)
	_push_indoor_wp_local(room_node, Vector3(4.45, 4.20, -6.50), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.35, 2.10, -6.50), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.15, 2.10, -6.50), floor_y)
	_push_indoor_wp_local(room_node, Vector3(10.15, 2.10, -4.30), floor_y)
	_push_indoor_wp_local(room_node, Vector3(9.35, 2.10, -4.30), floor_y)
	_push_indoor_wp_local(room_node, Vector3(4.45, 0.0, -4.30), floor_y)
	_push_indoor_wp_local(room_node, Vector3(3.60, 0.0, -4.30), floor_y)


func _build_indoor_slot_waypoints(
	bldg_id: String,
	from_slot: String,
	to_slot: String,
	cur_local: Vector3,
	tgt_local: Vector3,
	room_node: Node3D,
	floor_y: float
) -> bool:
	_indoor_wp_count = 0
	_indoor_wp_idx = 0
	if bldg_id == "medical_clinic":
		# Route cleanly out of partition-walled bays onto central X=0 corridor, then into target bay!
		if from_slot == "pharmacy" or from_slot == "cabinet_check" or (cur_local.x < -1.8 and cur_local.z < -2.3):
			_push_indoor_wp_local(room_node, Vector3(-1.45, 0.0, -4.45), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -4.45), floor_y)
		elif from_slot == "doctor_desk" or (cur_local.x < -4.4 and cur_local.z >= -2.3 and cur_local.z < 1.7):
			_push_indoor_wp_local(room_node, Vector3(-4.95, 0.0, 1.30), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.55, 0.0, 1.55), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.55), floor_y)
		elif from_slot == "ultrasound_op":
			_push_indoor_wp_local(room_node, Vector3(-1.40, 0.0, -0.55), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -0.55), floor_y)
		elif from_slot == "triage_desk":
			_push_indoor_wp_local(room_node, Vector3(-1.55, 0.0, 1.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.85), floor_y)
		elif from_slot.begins_with("wait_chair_") or (cur_local.x < -1.8 and cur_local.z >= 3.2):
			_push_indoor_wp_local(room_node, Vector3(cur_local.x, 0.0, 4.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.50, 0.0, 4.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 4.15), floor_y)
		elif from_slot == "ward_check_1":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -4.15), floor_y)
		elif from_slot == "ward_check_2":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -1.45), floor_y)
		elif from_slot == "iv_check":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.65), floor_y)
		elif from_slot == "stretcher_prep":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 2.65), floor_y)

		if to_slot == "pharmacy" or to_slot == "cabinet_check":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -4.45), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.45, 0.0, -4.45), floor_y)
		elif to_slot == "doctor_desk":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.55), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.55, 0.0, 1.55), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.95, 0.0, 1.30), floor_y)
		elif to_slot == "ultrasound_op":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -0.55), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.40, 0.0, -0.55), floor_y)
		elif to_slot == "triage_desk":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.55, 0.0, 1.85), floor_y)
		elif to_slot.begins_with("wait_chair_"):
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 4.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.50, 0.0, 4.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(tgt_local.x, 0.0, 4.15), floor_y)
		elif to_slot == "ward_check_1":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -4.15), floor_y)
		elif to_slot == "ward_check_2":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -1.45), floor_y)
		elif to_slot == "iv_check":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.65), floor_y)
		elif to_slot == "stretcher_prep":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 2.65), floor_y)
		return _indoor_wp_count > 0

	if bldg_id == "school":
		# Route cleanly around WingFrontDivider (X=0, Z[-5.70..-2.23]) via open cross-aisle Z = -2.05!
		if from_slot == "teacher" or (cur_local.x < -0.5 and cur_local.z < -2.2):
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, -2.05), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -2.05), floor_y)
		elif from_slot == "ms_teacher" or (cur_local.x > 0.5 and cur_local.z < -2.2):
			_push_indoor_wp_local(room_node, Vector3(4.35, 0.0, -2.05), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -2.05), floor_y)

		if to_slot == "teacher":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -2.05), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, -2.05), floor_y)
		elif to_slot == "ms_teacher":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -2.05), floor_y)
			_push_indoor_wp_local(room_node, Vector3(4.35, 0.0, -2.05), floor_y)
		elif to_slot == "aisle_check":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -2.05), floor_y)
		return _indoor_wp_count > 0

	if bldg_id == "commander_home":
		# Route around MainSofa, TeaTable, Armchair & FamilyDiningTable via open Living/Kitchen spine!
		if from_slot == "sofa_wife":
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 3.65), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
		elif from_slot == "sofa_kid":
			_push_indoor_wp_local(room_node, Vector3(1.65, 0.0, 3.65), floor_y)
			_push_indoor_wp_local(room_node, Vector3(1.65, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
		elif from_slot == "armchair":
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 2.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
		elif from_slot == "cook":
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, -0.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
		elif from_slot == "dining_wife" or from_slot == "dining_son":
			_push_indoor_wp_local(room_node, Vector3(-6.60, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
		elif from_slot == "dining_daughter":
			_push_indoor_wp_local(room_node, Vector3(-6.60, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)

		if to_slot == "sofa_wife":
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 3.65), floor_y)
		elif to_slot == "sofa_kid":
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(1.65, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(1.65, 0.0, 3.65), floor_y)
		elif to_slot == "armchair":
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 2.85), floor_y)
		elif to_slot == "cook":
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, -0.80), floor_y)
		elif to_slot == "dining_wife" or to_slot == "dining_son":
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-6.60, 0.0, 2.80), floor_y)
		elif to_slot == "dining_daughter":
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-6.60, 0.0, 5.85), floor_y)
		return _indoor_wp_count > 0

	if bldg_id == "hq_command":
		# V12.0.0 Full 2-Story Navigation: F1 Main Hall / West Wing (-12,5.70) / East Wing (+12,2.80) <-> U-Stairwell <-> F2 Corridor / Meeting Hall / P.201..204!
		var from_f2 := (cur_local.y > 2.4)
		var to_f2 := (tgt_local.y > 2.4)
		var from_west := (not from_f2) and ((cur_local.x < -12.2) or (from_slot == "hq_personnel_slot"))
		var to_west := (not to_f2) and ((tgt_local.x < -12.2) or (to_slot == "hq_personnel_slot"))
		var from_east := (not from_f2) and (cur_local.x > 12.2)
		var to_east := (not to_f2) and (tgt_local.x > 12.2)

		if from_f2:
			_push_hq_f2_room_exit_wps(room_node, cur_local, from_slot, floor_y)
			if not to_f2:
				_push_hq_stair_descend_wps(room_node, floor_y)
				if to_west:
					_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 3.35), floor_y)
					_push_indoor_wp_local(room_node, Vector3(-12.0, 0.0, 5.70), floor_y)
					_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 5.70), floor_y)
					if to_slot == "hq_personnel_slot" or tgt_local.z < 2.2:
						_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 0.75), floor_y)
				elif to_east:
					_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, 2.80), floor_y)
					_push_indoor_wp_local(room_node, Vector3(12.0, 0.0, 2.80), floor_y)
					_push_indoor_wp_local(room_node, Vector3(14.00, 0.0, 2.80), floor_y)
				else:
					_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 3.35), floor_y)
			else:
				_push_hq_f2_room_enter_wps(room_node, tgt_local, to_slot, floor_y)
			return _indoor_wp_count > 0

		# Starting on Floor 1:
		if from_west and (not to_west or to_f2):
			if from_slot == "hq_personnel_slot" or cur_local.z < 2.2:
				_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 0.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 5.70), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-12.0, 0.0, 5.70), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 3.35), floor_y)
		elif from_east and (not to_east or to_f2):
			_push_indoor_wp_local(room_node, Vector3(14.00, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(12.0, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, 2.80), floor_y)

		if to_f2:
			_push_hq_stair_ascend_wps(room_node, floor_y)
			_push_hq_f2_room_enter_wps(room_node, tgt_local, to_slot, floor_y)
		elif to_west and not from_west:
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 3.35), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-12.0, 0.0, 5.70), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 5.70), floor_y)
			if to_slot == "hq_personnel_slot" or tgt_local.z < 2.2:
				_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 0.75), floor_y)
		elif to_east and not from_east:
			_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(12.0, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(14.00, 0.0, 2.80), floor_y)
		return _indoor_wp_count > 0

	if bldg_id == "guest_house":
		# V12.0.0 Full 2-Story Navigation: F1 Lobby/Reception/Dining <-> NE U-Staircase <-> F2 Central Corridor / P.201..204 / VIP Suite!
		var gh_from_f2 := (cur_local.y > 2.1)
		var gh_to_f2 := (tgt_local.y > 2.1)
		if gh_from_f2:
			_push_gh_f2_room_exit_wps(room_node, cur_local, floor_y)
			if not gh_to_f2:
				_push_gh_stair_descend_wps(room_node, floor_y)
				_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 0.80), floor_y)
			else:
				_push_gh_f2_room_enter_wps(room_node, tgt_local, floor_y)
			return _indoor_wp_count > 0
		if gh_to_f2:
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 0.80), floor_y)
			_push_gh_stair_ascend_wps(room_node, floor_y)
			_push_gh_f2_room_enter_wps(room_node, tgt_local, floor_y)
			return _indoor_wp_count > 0
		return false

	if bldg_id == "oil_gas_hq":
		# Route cleanly around DirectorExecutiveDesk, SCADA consoles, Director West doorway (X=3.50, Z=2.25) & Lobby Sandtable!
		var from_dir := (from_slot == "og_director_desk") or (cur_local.x > 3.55 and cur_local.z > 0.55)
		var to_dir := (to_slot == "og_director_desk") or (tgt_local.x > 3.55 and tgt_local.z > 0.55)
		var from_scada_wall := (from_slot == "og_scada_wall") or (cur_local.x < -3.0 and cur_local.z < -3.8)
		var to_scada_wall := (to_slot == "og_scada_wall") or (tgt_local.x < -3.0 and tgt_local.z < -3.8)
		if from_scada_wall and not to_scada_wall:
			_push_indoor_wp_local(room_node, Vector3(-2.50, 0.0, -4.20), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.50, 0.0, -2.18), floor_y)
		if from_dir and not to_dir:
			if from_slot == "og_director_desk" or cur_local.x > 6.40:
				_push_indoor_wp_local(room_node, Vector3(8.22, 0.0, 1.95), floor_y)
			_push_indoor_wp_local(room_node, Vector3(5.20, 0.0, 2.25), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 2.25), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 0.20), floor_y)
		elif (not from_dir) and to_dir:
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 0.20), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 2.25), floor_y)
			_push_indoor_wp_local(room_node, Vector3(5.20, 0.0, 2.25), floor_y)
			_push_indoor_wp_local(room_node, Vector3(8.22, 0.0, 1.95), floor_y)
		elif cur_local.z < 1.2 and tgt_local.z > 4.2:
			_push_indoor_wp_local(room_node, Vector3(-2.45, 0.0, 0.40), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.45, 0.0, 4.95), floor_y)
		elif cur_local.z > 4.2 and tgt_local.z < 1.2:
			_push_indoor_wp_local(room_node, Vector3(-2.45, 0.0, 4.95), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.45, 0.0, 0.40), floor_y)
		if to_scada_wall and not from_scada_wall:
			_push_indoor_wp_local(room_node, Vector3(-2.50, 0.0, -2.18), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.50, 0.0, -4.20), floor_y)
		return _indoor_wp_count > 0

	return false


func _build_indoor_departure_waypoints(bldg_id: String, room_node: Node3D, exit_world: Vector3) -> float:
	_indoor_wp_count = 0
	_indoor_wp_idx = 0
	var floor_y := room_node.global_position.y
	var cur_local := room_node.to_local(global_position)
	if bldg_id == "commander_home":
		# Route family cleanly through bedroom/study doorways & hallways to South Exit Door (NEVER through walls!)
		if cur_local.z < -2.40 and cur_local.x < 2.8:
			# Kids Bedroom -> Kids Doorway (-5.30, -2.60) -> West Spine -> South Hall -> Exit Door
			_push_indoor_wp_local(room_node, Vector3(-5.30, 0.0, -3.20), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-5.30, 0.0, -1.20), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
		elif cur_local.x > 2.8 and cur_local.z < -0.10:
			# Master Bedroom -> Master Doorway (+3.00, -1.50) -> East Spine (clear of TrophyCabinet & Sofa) -> Exit Door
			_push_indoor_wp_local(room_node, Vector3(4.20, 0.0, -1.50), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.30, 0.0, -1.50), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.30, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
		elif cur_local.x > 5.4 and cur_local.z >= -0.10:
			# Home Study -> Study Doorway (+5.60, +1.00) -> East Spine -> Exit Door
			_push_indoor_wp_local(room_node, Vector3(6.20, 0.0, 1.20), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 1.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
		elif _indoor_current_slot_name == "sofa_wife" or (cur_local.x >= -2.1 and cur_local.x <= 0.1 and cur_local.z > 3.5 and cur_local.z < 5.2):
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 3.65), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.35, 0.0, 4.35), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
		elif _indoor_current_slot_name == "sofa_kid" or (cur_local.x > 0.1 and cur_local.x <= 2.1 and cur_local.z > 3.5 and cur_local.z < 5.2):
			_push_indoor_wp_local(room_node, Vector3(1.65, 0.0, 3.65), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 4.35), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
		elif _indoor_current_slot_name == "armchair" or (cur_local.x >= -3.3 and cur_local.x <= -2.1 and cur_local.z >= 2.2 and cur_local.z <= 3.5):
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 2.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.68, 0.0, 3.65), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.35, 0.0, 4.35), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-2.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
		elif cur_local.x < -5.2:
			if cur_local.z < 2.2:
				_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, -0.80), floor_y)
			elif cur_local.z < 4.4:
				_push_indoor_wp_local(room_node, Vector3(-6.60, 0.0, 2.80), floor_y)
				_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 2.80), floor_y)
			else:
				_push_indoor_wp_local(room_node, Vector3(-6.60, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
		elif cur_local.z < 5.2:
			if cur_local.x < 0.0:
				_push_indoor_wp_local(room_node, Vector3(-4.35, 0.0, 5.85), floor_y)
			else:
				_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 5.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.25), floor_y)
	elif bldg_id == "medical_clinic":
		if _indoor_current_slot_name == "pharmacy" or _indoor_current_slot_name == "cabinet_check" or (cur_local.x < -1.8 and cur_local.z < -2.3):
			_push_indoor_wp_local(room_node, Vector3(-1.45, 0.0, -4.45), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -4.45), floor_y)
		elif _indoor_current_slot_name == "doctor_desk" or (cur_local.x < -4.4 and cur_local.z >= -2.3 and cur_local.z < 1.7):
			_push_indoor_wp_local(room_node, Vector3(-4.95, 0.0, 1.30), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.55, 0.0, 1.55), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.55), floor_y)
		elif _indoor_current_slot_name == "ultrasound_op":
			_push_indoor_wp_local(room_node, Vector3(-1.40, 0.0, -0.55), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -0.55), floor_y)
		elif _indoor_current_slot_name == "triage_desk":
			_push_indoor_wp_local(room_node, Vector3(-1.55, 0.0, 1.85), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.85), floor_y)
		elif _indoor_current_slot_name.begins_with("wait_chair_") or (cur_local.x < -1.8 and cur_local.z >= 3.2):
			_push_indoor_wp_local(room_node, Vector3(cur_local.x, 0.0, 4.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-1.50, 0.0, 4.15), floor_y)
		elif _indoor_current_slot_name == "ward_bed_1":
			_push_indoor_wp_local(room_node, Vector3(4.35, 0.0, -4.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -4.15), floor_y)
		elif _indoor_current_slot_name == "ward_check_1":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -4.15), floor_y)
		elif _indoor_current_slot_name == "ward_check_2" or _indoor_current_slot_name == "ward_bed_2":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -1.45), floor_y)
		elif _indoor_current_slot_name == "iv_check":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 1.65), floor_y)
		elif _indoor_current_slot_name == "stretcher_prep":
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 2.65), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 4.65), floor_y)
	elif bldg_id == "school":
		if cur_local.z < -2.2:
			_push_indoor_wp_local(room_node, Vector3(cur_local.x, 0.0, -2.05), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, -2.05), floor_y)
		elif (
			_indoor_current_slot_name == "pri_desk_1"
			or _indoor_current_slot_name == "pri_desk_2"
			or _indoor_current_slot_name == "pri_desk_5"
			or _indoor_current_slot_name == "pri_desk_6"
			or _indoor_current_slot_name.begins_with("pri_desk_")
			or _indoor_current_slot_name.begins_with("ms_desk_")
		):
			var aisle_z := clampf(cur_local.z + 0.45, -1.60, 4.20)
			_push_indoor_wp_local(room_node, Vector3(cur_local.x, 0.0, aisle_z), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, aisle_z), floor_y)
		elif absf(cur_local.x) > 1.2:
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, clampf(cur_local.z, -2.05, 4.0)), floor_y)
		_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 4.20), floor_y)
	elif bldg_id == "hq_command":
		if cur_local.y > 2.4:
			_push_hq_f2_room_exit_wps(room_node, cur_local, _indoor_current_slot_name, floor_y)
			_push_hq_stair_descend_wps(room_node, floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 3.35), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 6.40), floor_y)
		elif cur_local.x < -12.2 or _indoor_current_slot_name == "hq_personnel_slot":
			if cur_local.z < 2.2 or _indoor_current_slot_name == "hq_personnel_slot":
				_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 0.75), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-14.60, 0.0, 5.70), floor_y)
			_push_indoor_wp_local(room_node, Vector3(-12.0, 0.0, 5.70), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 3.35), floor_y)
		elif cur_local.x > 12.2:
			_push_indoor_wp_local(room_node, Vector3(14.00, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(12.0, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(9.80, 0.0, 2.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 3.35), floor_y)
	elif bldg_id == "guest_house":
		if cur_local.y > 2.1:
			_push_gh_f2_room_exit_wps(room_node, cur_local, floor_y)
			_push_gh_stair_descend_wps(room_node, floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 0.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 5.80), floor_y)
		else:
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 0.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 5.80), floor_y)
	elif bldg_id == "oil_gas_hq":
		if cur_local.x > 3.55 and cur_local.z > 0.55:
			if cur_local.x > 6.40 or _indoor_current_slot_name == "og_director_desk":
				_push_indoor_wp_local(room_node, Vector3(8.22, 0.0, 1.95), floor_y)
			_push_indoor_wp_local(room_node, Vector3(5.20, 0.0, 2.25), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 2.25), floor_y)
			_push_indoor_wp_local(room_node, Vector3(2.35, 0.0, 5.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 5.80), floor_y)
		elif cur_local.z < 1.80:
			if _indoor_current_slot_name == "og_scada_wall" or (cur_local.x < -3.0 and cur_local.z < -3.8):
				_push_indoor_wp_local(room_node, Vector3(-2.50, 0.0, -4.20), floor_y)
				_push_indoor_wp_local(room_node, Vector3(-2.50, 0.0, -2.18), floor_y)
			var side_x := 2.35 if cur_local.x >= 0.0 else -2.45
			_push_indoor_wp_local(room_node, Vector3(side_x, 0.0, 0.80), floor_y)
			_push_indoor_wp_local(room_node, Vector3(side_x, 0.0, 5.15), floor_y)
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 5.80), floor_y)
		elif cur_local.z < 5.00:
			_push_indoor_wp_local(room_node, Vector3(0.0, 0.0, 5.80), floor_y)

	var total_len := 0.0
	var prev_pt := global_position
	for wi in range(_indoor_wp_count):
		var wp := _indoor_wp_list[wi]
		total_len += Vector2(wp.x - prev_pt.x, wp.z - prev_pt.z).length()
		prev_pt = wp
	total_len += Vector2(exit_world.x - prev_pt.x, exit_world.z - prev_pt.z).length()
	return total_len


func _tick_indoor_needs_drift(delta: float, is_sleeping: bool, is_seated: bool) -> void:
	if is_sleeping:
		need_rest = maxf(0.05, need_rest - delta * 0.012)
		mood_energy = minf(1.0, mood_energy + delta * 0.004)
		if not _was_sleeping_indoors:
			_was_sleeping_indoors = true
			_last_synced_sleep_mood = mood_energy
		if absf(mood_energy - _last_synced_sleep_mood) >= 0.02 or (mood_energy >= 0.999 and _last_synced_sleep_mood < 0.999):
			_last_synced_sleep_mood = mood_energy
			var sm_sleep: _SOCIAL_MEMORY = _get_social_memory()
			if sm_sleep != null:
				sm_sleep.set_mood_energy(npc_id, mood_energy)
		return
	if _was_sleeping_indoors:
		_was_sleeping_indoors = false
		if absf(mood_energy - _last_synced_sleep_mood) > 0.001:
			_last_synced_sleep_mood = mood_energy
			var sm_wake: _SOCIAL_MEMORY = _get_social_memory()
			if sm_wake != null:
				sm_wake.set_mood_energy(npc_id, mood_energy)
	if is_seated:
		need_rest = maxf(0.08, need_rest - delta * 0.006)
	else:
		need_rest = minf(1.0, need_rest + delta * 0.004)
	if _indoor_slot_activity == "drink_tea" or _indoor_slot_activity == "eat_meal" or _indoor_slot_activity == "pour_tea_seated":
		need_refreshment = maxf(0.06, need_refreshment - delta * 0.012)
	else:
		need_refreshment = minf(1.0, need_refreshment + delta * 0.003)
	if _indoor_slot_activity == "read_book_2hand" or _indoor_slot_activity == "brief_tactical_map" or _indoor_slot_activity == "inspect_sandtable":
		need_curiosity = maxf(0.08, need_curiosity - delta * 0.008)
	else:
		need_curiosity = minf(1.0, need_curiosity + delta * 0.0025)
	if _pair_timer > 0.0:
		need_social = maxf(0.06, need_social - delta * 0.015)
	else:
		need_social = minf(1.0, need_social + delta * 0.003)


func _schedule_delayed_indoor_reply(
	line: String,
	delay_sec: float,
	partner_pos: Vector3,
	partner_eye_h: float,
	pose_anim: String = "",
	allow_bed: bool = false
) -> void:
	if line.is_empty():
		return
	_indoor_reply_line = line
	_indoor_reply_timer = maxf(0.25, delay_sec)
	_indoor_reply_partner_pos = partner_pos
	_indoor_reply_partner_eye_h = partner_eye_h
	_indoor_reply_anim = pose_anim
	_indoor_reply_allow_bed = allow_bed


func _tick_delayed_indoor_reply(delta: float) -> void:
	_indoor_reply_timer -= delta
	if _indoor_reply_timer > 0.0:
		return
	_indoor_reply_timer = 0.0
	var line_to_say: String = _indoor_reply_line
	var p_pos: Vector3 = _indoor_reply_partner_pos
	var p_eye: float = _indoor_reply_partner_eye_h
	var pose_opt: String = _indoor_reply_anim
	var allow_bed: bool = _indoor_reply_allow_bed
	_indoor_reply_line = ""
	_indoor_reply_anim = ""
	_indoor_reply_allow_bed = false
	if line_to_say.is_empty() or not _staged_indoors or _indoor_departing or _reaction_timer > 0.0:
		return
	var is_bed_now: bool = _is_bed_lying_pose(_indoor_slot_activity) or _is_bed_lying_pose(goal_activity)
	if is_bed_now and not allow_bed:
		return
	if not is_bed_now:
		_pair_is_listener = false
		_pair_timer = maxf(_pair_timer, 3.6)
		set_gaze_override(Vector3(p_pos.x, p_pos.y + p_eye, p_pos.z), 3.6, 48)
		if not pose_opt.is_empty():
			_indoor_pose_override_anim = pose_opt
			_indoor_pose_override_timer = maxf(_indoor_pose_override_timer, 3.4)
	show_speech_bubble(line_to_say, 3.8)


func _build_indoor_intent_text(slot_name: String, act_name: String) -> String:
	if _is_bed_lying_pose(act_name):
		if goal_building_id == "medical_clinic":
			return "Đang nằm điều trị tại Bệnh viện Quân Dân Y"
		return "Đang nghỉ ngơi tại %s" % _get_building_display_name(goal_building_id)
	if goal_building_id == "hq_command":
		if slot_name.begins_with("meeting_chair_"):
			return "Đang họp giao ban Tầng 2 Sở Chỉ Huy"
		if act_name == "brief_tactical_map" or act_name == "inspect_sandtable":
			return "Đang duyệt bản đồ tác chiến bên sa bàn Sở Chỉ Huy"
		if slot_name.begins_with("office_"):
			return "Đang xử lý văn bản công tác tại phòng làm việc Tầng 2"
		if slot_name == "hq_personnel_slot":
			return "Đang rà soát hồ sơ quân lực toàn đảo"
		return "Đang trực ban tác chiến tại Sở Chỉ Huy"
	if goal_building_id == "medical_clinic":
		if slot_name == "ward_check_1" or slot_name == "ward_check_2" or slot_name == "iv_check":
			return "Đang thăm khám bệnh nhân tại phòng điều trị"
		if faction_group == "medical":
			return "Đang trực y tế tại Bệnh viện Quân Dân Y"
		return "Đang chờ khám sức khỏe tại Bệnh viện Quân Dân Y"
	if goal_building_id == "school":
		if npc_id == "sch_teacher" or npc_id == "sch_teacher_2":
			return "Đang giảng bài cho học sinh Trường Sa"
		return "Đang học bài trên lớp"
	if act_name == "cook_stir_2hand" or act_name == "cook_stir" or slot_name == "cook":
		return "Đang chuẩn bị bữa cơm nóng trong bếp"
	if act_name == "eat_meal" or slot_name.begins_with("dining_") or slot_name.begins_with("eat_dinner"):
		return "Đang dùng bữa tại %s" % _get_building_display_name(goal_building_id)
	if act_name == "sit_watch_tv" or slot_name == "watch_tv":
		return "Đang xem thời sự cùng mọi người trong nhà"
	if act_name == "drink_tea" or slot_name.contains("tea") or slot_name.begins_with("lounge_") or slot_name.contains("sofa"):
		return "Đang thưởng trà và trò chuyện trong nhà"
	if act_name == "read_book_2hand" or act_name == "read_book" or slot_name.contains("book"):
		return "Đang đọc sách báo và nghiên cứu tài liệu"
	if act_name == "type_console" or act_name == "type_radar":
		return "Đang theo dõi màn hình trực tại %s" % _get_building_display_name(goal_building_id)
	if act_name == "play_guitar":
		return "Đang chơi đàn guitar giao lưu tại Nhà Văn Hóa"
	return "Đang sinh hoạt tại %s" % _get_building_display_name(goal_building_id)


func _score_indoor_slot_candidate(
	cand: Dictionary,
	room_node: Node3D,
	hr: float,
	period_id: String,
	traits: Dictionary
) -> float:
	var sname: String = str(cand.get("name", ""))
	var sact: String = str(cand.get("activity", ""))
	var seat_h: float = float(cand.get("seat_height", 0.0))
	var is_seated: bool = (seat_h > 0.05)
	var ext: float = float(traits.get("extroversion", 0.55))
	var dis: float = float(traits.get("discipline", 0.55))
	var cur: float = float(traits.get("curiosity", 0.55))
	var war: float = float(traits.get("warmth", 0.60))
	var vit: float = float(traits.get("vitality", 0.60))

	var score: float = 1.0 + float(absi(_rng_seed + _indoor_cycle_count * 11 + sname.hash()) % 17) * 0.015

	# 1. Rest & Energy scoring (tired NPCs strongly prefer seated sofas/armchairs/chairs!)
	if is_seated:
		score += need_rest * 1.15 + (1.0 - mood_energy) * 0.65
		if sname.contains("sofa") or sname == "armchair" or sname.begins_with("lounge_") or sname == "watch_tv":
			score += 0.55 if (need_rest >= 0.55 or mood_energy < 0.48) else 0.15
	else:
		if need_rest >= 0.62 or mood_energy < 0.45:
			score -= 0.55
		elif vit >= 0.72:
			score += 0.25

	# 2. Refreshment scoring (tea/dining slots)
	if sact == "drink_tea" or sname.contains("tea") or sname.begins_with("lounge_") or sname.begins_with("uav_tea_") or sname.begins_with("dining_") or sname.begins_with("eat_dinner"):
		score += need_refreshment * 0.90

	# 3. Social proximity scoring (gravitate toward occupied neighboring seats within 3.8m on same floor!)
	var pose_info: Dictionary = _extract_slot_world_pose(cand, room_node)
	var spos: Vector3 = pose_info["pos"] as Vector3
	var has_near_peer: bool = false
	for pi: int in range(_peer_npcs.size()):
		var peer: IslandNPC = _peer_npcs[pi]
		if peer == null or peer == self or not peer._staged_indoors or peer._indoor_departing:
			continue
		if absf(peer.global_position.y - spos.y) > 1.6:
			continue
		var pdx: float = peer.global_position.x - spos.x
		var pdz: float = peer.global_position.z - spos.z
		var pd2: float = pdx * pdx + pdz * pdz
		if pd2 >= 0.36 and pd2 <= INDOOR_SEATED_CHAT_DIST_SQ:
			has_near_peer = true
			break
	if has_near_peer:
		score += need_social * 0.75 + ext * 0.40 + war * 0.25
	if sact == "sit_talk" or sname.contains("sofa") or sname == "armchair" or sname.begins_with("lounge_"):
		score += need_social * 0.40

	# 4. Curiosity scoring (books, maps, boards, sandtables)
	if (
		sname.contains("book")
		or sname == "showcase_view"
		or sname.contains("board")
		or sname.contains("sandtable")
		or sname.contains("plotting")
		or sname == "briefing_1"
		or sname == "chief_of_staff_stand"
		or sname == "uav_map_table"
		or sname == "og_core_rack"
	):
		score += need_curiosity * 0.85 + cur * 0.45

	# 5. Discipline & Duty scoring (work consoles, tactical maps, medical ward rounds, office owners)
	if sact == "type_console" or sact == "examine_med" or sact == "brief_tactical_map" or sname.begins_with("ward_check_") or sname == "iv_check" or sname.begins_with("crate_check_") or sname.begins_with("office_"):
		score += dis * 0.55
	if goal_building_id == "hq_command":
		if HQ_OFFICE_OWNER_MAP.has(sname) and str(HQ_OFFICE_OWNER_MAP[sname]) == npc_id:
			score += 0.55
		elif is_military and (sname == "briefing_1" or sname == "chief_of_staff_stand"):
			score += 0.45
	if goal_building_id == "medical_clinic" and faction_group == "medical":
		if sname == "ward_check_1" or sname == "ward_check_2" or sname == "iv_check":
			score += 0.90

	# 6. Time-of-day preferences for homes & guest house
	if goal_building_id == "commander_home" or goal_building_id.begins_with("civilian_house_") or goal_building_id == "guest_house":
		var is_meal_win: bool = (hr >= 5.5 and hr < 8.25) or (hr >= 11.25 and hr < 13.75) or (hr >= 17.5 and hr < 20.5)
		var is_cook_win: bool = (hr >= 5.25 and hr < 7.0) or (hr >= 10.75 and hr < 12.75) or (hr >= 17.0 and hr < 19.75)
		if period_id == "dawn" or period_id == "morning":
			if sname == "sofa_tea" or sname == "bookcase_browse" or sname == "armchair" or sname == "sofa_wife" or sname.begins_with("lounge_"):
				score += 0.85
			elif sname == "watch_tv":
				score -= 0.35
		elif period_id == "noon":
			if is_meal_win and (sname.begins_with("dining_") or sname.begins_with("eat_dinner")):
				score += 1.15
			elif is_cook_win and sname == "cook":
				score += 0.90
		elif period_id == "sunset" or period_id == "evening":
			if is_meal_win and (sname.begins_with("dining_") or sname.begins_with("eat_dinner")):
				score += 1.10
			elif is_cook_win and sname == "cook":
				score += 0.85
			elif sname == "watch_tv" or sname.contains("sofa") or sname == "armchair":
				score += 1.00
		elif period_id == "night":
			if sname.contains("sofa") or sname == "armchair" or sname == "watch_tv" or sname.begins_with("lounge_"):
				score += 0.70

	return score


func _try_medical_ward_round_interaction(delta: float, player_dist_sq: float) -> void:
	if npc_id != "med_doc" and npc_id != "med_doc_2" and npc_id != "med_nurse" and npc_id != "med_nurse_2":
		return
	if _indoor_current_slot_name != "ward_check_1" and _indoor_current_slot_name != "ward_check_2" and _indoor_current_slot_name != "iv_check":
		return

	var target_bed: String = ""
	if _indoor_current_slot_name == "ward_check_1":
		target_bed = "ward_bed_1"
	elif _indoor_current_slot_name == "ward_check_2":
		target_bed = "ward_bed_2"

	var patient: IslandNPC = null
	var best_d2: float = 4.2 * 4.2
	for i: int in range(_peer_npcs.size()):
		var peer: IslandNPC = _peer_npcs[i]
		if peer == null or peer == self or not peer._staged_indoors or peer._indoor_departing:
			continue
		if peer.faction_group == "medical":
			continue
		var is_pat_bed: bool = (
			peer._indoor_current_slot_name.begins_with("ward_bed_")
			or peer._indoor_current_slot_name == "exam_patient"
			or _is_bed_lying_pose(peer._indoor_slot_activity)
		)
		if not is_pat_bed:
			continue
		var dx: float = peer.global_position.x - global_position.x
		var dz: float = peer.global_position.z - global_position.z
		var d2: float = dx * dx + dz * dz
		if not target_bed.is_empty() and peer._indoor_current_slot_name == target_bed and d2 <= 5.0 * 5.0:
			patient = peer
			break
		if d2 < best_d2:
			best_d2 = d2
			patient = peer

	if patient == null:
		return

	# Actively face and gaze down toward the bedridden patient!
	var ldx: float = patient.global_position.x - global_position.x
	var ldz: float = patient.global_position.z - global_position.z
	if ldx * ldx + ldz * ldz > 0.04:
		_indoor_slot_yaw = atan2(-ldx, -ldz)
		rotation.y = lerp_angle(rotation.y, _indoor_slot_yaw, clampf(delta * 5.5, 0.0, 1.0))
	set_gaze_override(Vector3(patient.global_position.x, patient.global_position.y + 0.72, patient.global_position.z), 1.2, 46)

	_indoor_special_chat_cd = maxf(0.0, _indoor_special_chat_cd - delta)
	if _indoor_special_chat_cd > 0.0 or _reaction_timer > 0.0 or _bubble_timer > 0.0 or patient._indoor_reply_timer > 0.0 or patient._bubble_timer > 0.0:
		return
	if player_dist_sq > 18.0 * 18.0:
		_indoor_special_chat_cd = 6.0
		return

	_indoor_qa_seq += 1
	var is_doc: bool = (npc_id == "med_doc" or npc_id == "med_doc_2")
	var staff_pool: PackedStringArray = CLINIC_DOC_ROUND_LINES if is_doc else CLINIC_NURSE_ROUND_LINES
	var staff_line: String = staff_pool[absi(_rng_seed + _indoor_qa_seq) % staff_pool.size()]
	var pat_line: String = CLINIC_PATIENT_REPLY_LINES[absi(patient._rng_seed + _indoor_qa_seq) % CLINIC_PATIENT_REPLY_LINES.size()]
	show_speech_bubble(staff_line, 4.4)
	patient._schedule_delayed_indoor_reply(pat_line, INDOOR_TURN2_DELAY_SEC, global_position, 1.58, "", true)
	_indoor_special_chat_cd = 20.0 + float((_rng_seed + _indoor_qa_seq * 3) % 9)


func _try_school_class_qa(delta: float, player_dist_sq: float) -> void:
	if npc_id != "sch_teacher" and npc_id != "sch_teacher_2":
		return
	if GameState != null and GameState.is_weekend():
		return
	_indoor_special_chat_cd = maxf(0.0, _indoor_special_chat_cd - delta)
	if _indoor_special_chat_cd > 0.0 or _reaction_timer > 0.0 or _bubble_timer > 0.0:
		return

	var want_middle: bool = (npc_id == "sch_teacher_2")
	var students: Array[IslandNPC] = []
	for i: int in range(_peer_npcs.size()):
		var peer: IslandNPC = _peer_npcs[i]
		if peer == null or peer == self or not peer._staged_indoors or peer._indoor_departing:
			continue
		if not peer.is_student or not peer._current_slot_is_seated or peer._indoor_move_state != 0:
			continue
		if peer._reaction_timer > 0.0 or peer._indoor_reply_timer > 0.0:
			continue
		var is_ms_desk: bool = peer._indoor_current_slot_name.begins_with("ms_desk_") or peer.school_level == "middle"
		if want_middle != is_ms_desk:
			continue
		students.append(peer)

	if students.is_empty():
		_indoor_special_chat_cd = 10.0
		return

	_indoor_qa_seq += 1
	var student: IslandNPC = students[absi(_rng_seed + _indoor_qa_seq) % students.size()]
	if player_dist_sq <= 20.0 * 20.0:
		var q_pool: PackedStringArray = SCHOOL_MS_QUESTIONS if want_middle else SCHOOL_PRI_QUESTIONS
		var a_pool: PackedStringArray = SCHOOL_MS_ANSWERS if want_middle else SCHOOL_PRI_ANSWERS
		var q_idx: int = absi(_rng_seed + _indoor_qa_seq) % q_pool.size()
		var q_line: String = q_pool[q_idx]
		var a_line: String = a_pool[q_idx % a_pool.size()]
		var stu_eye_h: float = 1.05 if student.body_type == "child" else 1.32
		set_gaze_override(Vector3(student.global_position.x, student.global_position.y + stu_eye_h, student.global_position.z), 5.0, 48)
		show_speech_bubble(q_line, 4.6)
		student._indoor_pose_override_anim = "raise_hand_class"
		student._indoor_pose_override_timer = 6.4
		student.set_gaze_override(Vector3(global_position.x, global_position.y + 1.56, global_position.z), 6.2, 48)
		student._schedule_delayed_indoor_reply(a_line, INDOOR_TURN2_DELAY_SEC, global_position, 1.56, "raise_hand_class", false)

	_indoor_special_chat_cd = 16.0 + float(absi(_rng_seed + _indoor_qa_seq * 5) % 11)


func _begin_indoor_slot_transition() -> bool:
	if _indoor_room_ref == null or not is_instance_valid(_indoor_room_ref) or _indoor_slots_cache.is_empty():
		return false

	var hr: float = GameState.time_of_day if GameState != null else 12.0
	var period_id: String = GameState.get_time_period_id(hr) if GameState != null else "morning"
	var sm: _SOCIAL_MEMORY = _get_social_memory()
	var traits: Dictionary = sm.get_traits(npc_id) if sm != null else _SOCIAL_DATA.get_traits_for_npc(npc_id, faction_group, is_military, is_child, body_type)

	var slot_count: int = _indoor_slots_cache.size()
	var start_idx: int = (_rng_seed + _indoor_cycle_count * 3 + 1) % slot_count
	var chosen: Dictionary = {}
	var best_score: float = -1e9
	for off: int in range(slot_count):
		var cand: Dictionary = _indoor_slots_cache[(start_idx + off) % slot_count]
		var cname: String = str(cand.get("name", ""))
		if cname == _indoor_current_slot_name:
			continue
		if _is_indoor_slot_claimed(cname):
			continue
		if not _is_slot_allowed_for_npc(cand, _indoor_room_ref):
			continue
		var sc: float = _score_indoor_slot_candidate(cand, _indoor_room_ref, hr, period_id, traits)
		if sc > best_score:
			best_score = sc
			chosen = cand

	if chosen.is_empty():
		return false

	var target_name: String = str(chosen.get("name", ""))
	var target_seat_h: float = float(chosen.get("seat_height", 0.0))
	var target_raw_act: String = str(chosen.get("activity", ""))
	var target_is_seated: bool = (target_seat_h > 0.05)
	var pose_info: Dictionary = _extract_slot_world_pose(chosen, _indoor_room_ref)
	var target_pos: Vector3 = pose_info["pos"] as Vector3
	var target_yaw: float = float(pose_info["yaw"])
	var resolved: Dictionary = _resolve_indoor_slot_activity_and_prop(target_name, target_raw_act, target_is_seated)

	_indoor_target_slot_name = target_name
	_indoor_target_pos = target_pos
	_indoor_target_yaw = target_yaw
	_indoor_target_seat_height = target_seat_h if target_seat_h > 0.05 else 0.46
	_indoor_target_is_seated = target_is_seated
	_indoor_target_activity = str(resolved["act"])
	_indoor_target_alt_activity = str(resolved["alt_act"])
	_indoor_target_prop = str(resolved["prop"])
	_indoor_target_alt_prop = str(resolved["alt_prop"])

	# Route via room-specific hallway waypoints (Hospital/School/Commander Home) or room-center clearance waypoint!
	var center_local: Vector3 = _get_room_clearance_local_pos()
	var center_world: Vector3 = _indoor_room_ref.global_transform * center_local
	center_world.y = target_pos.y
	_indoor_waypoint_pos = center_world

	var cur_local: Vector3 = _indoor_room_ref.to_local(global_position)
	var tgt_local: Vector3 = _indoor_room_ref.to_local(target_pos)
	var has_hallway_wps: bool = _build_indoor_slot_waypoints(
		goal_building_id, _indoor_current_slot_name, target_name, cur_local, tgt_local, _indoor_room_ref, _indoor_room_ref.global_position.y
	)
	var flat_dist: float = Vector2(target_pos.x - global_position.x, target_pos.z - global_position.z).length()
	var opposite_sides: bool = (cur_local.x * tgt_local.x < -0.6) or (cur_local.z * tgt_local.z < -0.6)
	_indoor_use_center_wp = has_hallway_wps or ((flat_dist > 2.4 or opposite_sides) and (global_position.distance_to(center_world) > 0.85))
	_indoor_walk_elapsed = 0.0

	# Stand up smoothly before walking if currently seated!
	if _current_slot_is_seated:
		_current_slot_is_seated = false
		_indoor_stand_timer = 0.45
		_indoor_move_state = 1
	else:
		_indoor_move_state = 2 if _indoor_use_center_wp else 3
	return true


func _get_hq_office_room_id(slot_name: String) -> String:
	if slot_name.begins_with("office_pol_"):
		return "p201"
	if slot_name.begins_with("office_cos_"):
		return "p202"
	if slot_name.begins_with("office_ops_"):
		return "p203"
	if slot_name.begins_with("office_log_") or slot_name.begins_with("office_c4isr_"):
		return "p204"
	return ""


func _try_spontaneous_indoor_pair_chat(player_dist_sq: float) -> void:
	var my_hq_room: String = _get_hq_office_room_id(_indoor_current_slot_name) if goal_building_id == "hq_command" else ""
	for i: int in range(_peer_npcs.size()):
		var peer: IslandNPC = _peer_npcs[i]
		if peer == null or peer == self or not peer._staged_indoors or peer._indoor_departing:
			continue
		if peer._indoor_move_state != 0:
			continue
		if _is_bed_lying_pose(peer._indoor_slot_activity) or peer._is_bed_or_bunk_slot(peer._indoor_current_slot_name, peer._indoor_slot_activity):
			continue
		if peer._reaction_timer > 0.0 or peer._pair_timer > 0.0 or peer._indoor_reply_timer > 0.0:
			continue
		if peer._indoor_chat_cooldown > 0.0:
			continue
		if goal_building_id == "school" and (is_student or peer.is_student):
			continue
		# Same floor check (critical for 2-story hq_command & guest_house!)
		if absf(global_position.y - peer.global_position.y) > 1.6:
			continue
		# BUG-14: Zero-cost partition check between HQ Floor 2 offices (P.201..P.204, e.g. P.203 office_ops_* vs P.204 office_log_*)!
		if goal_building_id == "hq_command":
			var peer_hq_room: String = _get_hq_office_room_id(peer._indoor_current_slot_name)
			if not my_hq_room.is_empty() and not peer_hq_room.is_empty() and my_hq_room != peer_hq_room:
				continue
		var dx: float = global_position.x - peer.global_position.x
		var dz: float = global_position.z - peer.global_position.z
		var d2: float = dx * dx + dz * dz
		if d2 < 0.25 or d2 > INDOOR_SEATED_CHAT_DIST_SQ:
			continue
		# BUG-14: Line-of-sight Jolt raycast at head height (mask = 1 static walls only, runs only after distance/cooldown filters)
		var w3d := get_world_3d()
		if w3d != null:
			var rq := PhysicsRayQueryParameters3D.create(
				global_position + Vector3(0.0, 1.35, 0.0),
				peer.global_position + Vector3(0.0, 1.35, 0.0),
				1
			)
			var hit := w3d.direct_space_state.intersect_ray(rq)
			if not hit.is_empty():
				continue

		# Found a nearby seated or standing indoor partner within 3.8m -> 2-turn rhythmic chat + rumor propagation!
		var sm: _SOCIAL_MEMORY = _get_social_memory()
		var now_t: float = _get_social_now_t()
		var rumor_tag: String = ""
		var rumor_subject: String = ""
		if sm != null:
			var prop_mem: Dictionary = sm.try_propagate_rumor(npc_id, [peer.npc_id], now_t, display_name)
			if prop_mem.is_empty():
				prop_mem = sm.try_propagate_rumor(peer.npc_id, [npc_id], now_t, peer.display_name)
			if not prop_mem.is_empty():
				rumor_tag = str(prop_mem.get("tag", ""))
				rumor_subject = str(prop_mem.get("subject", ""))
			else:
				var fresh_m: Dictionary = sm.get_freshest_memory(npc_id, now_t, 480.0)
				if not fresh_m.is_empty():
					rumor_tag = str(fresh_m.get("tag", ""))
					rumor_subject = str(fresh_m.get("subject", ""))
			sm.record_pair_interaction(npc_id, peer.npc_id, 0.04)

		var line1: String = ""
		var line2: String = ""
		if player_dist_sq <= 16.0 * 16.0:
			var period_id: String = GameState.get_time_period_id() if GameState != null else "morning"
			var seed_v: int = _rng_seed + _indoor_cycle_count * 13 + i * 7 + int(now_t * 0.2)
			var chat_lines: Array[String] = _SOCIAL_DATA.pick_indoor_seated_chat(
				goal_building_id,
				period_id,
				faction_group,
				peer.faction_group,
				rumor_tag,
				rumor_subject,
				seed_v
			)
			if chat_lines.size() >= 1:
				line1 = chat_lines[0]
			if chat_lines.size() >= 2:
				line2 = chat_lines[1]

		var peer_eye_h: float = 1.10 if peer.body_type == "child" else (1.38 if (peer.body_type == "teen_male" or peer.body_type == "teen_female") else 1.58)
		var my_eye_h: float = 1.10 if body_type == "child" else (1.38 if (body_type == "teen_male" or body_type == "teen_female") else 1.58)
		start_pair_conversation(peer.global_position, line1, 6.8, peer_eye_h)
		peer.start_pair_conversation(global_position, "", 6.8, my_eye_h)
		if not line2.is_empty():
			peer._schedule_delayed_indoor_reply(line2, INDOOR_TURN2_DELAY_SEC, global_position, my_eye_h, "", false)

		need_social = maxf(0.08, need_social - 0.30)
		peer.need_social = maxf(0.08, peer.need_social - 0.30)
		mood_energy = minf(1.0, mood_energy + 0.04)
		peer.mood_energy = minf(1.0, peer.mood_energy + 0.04)
		if sm != null:
			sm.set_mood_energy(npc_id, mood_energy)
			sm.set_mood_energy(peer.npc_id, peer.mood_energy)

		var cd: float = 22.0 + float((_rng_seed + i * 3) % 11)
		_indoor_chat_cooldown = cd
		peer._indoor_chat_cooldown = cd
		return


func _compute_soft_npc_separation() -> Vector2:
	if _brain_director != null and is_instance_valid(_brain_director):
		return _brain_director.compute_grid_separation(self)
	# Fallback zero-allocation multi-directional soft separation (min_dist = 0.72m) between nearby visible outdoor NPCs
	var sep := Vector2.ZERO
	var count := _peer_npcs.size()
	if count == 0:
		return sep
	var my_x := global_position.x
	var my_z := global_position.z
	var soft_r2 := NPC_SOFT_SEP_DIST * NPC_SOFT_SEP_DIST
	for i in range(count):
		var other := _peer_npcs[i]
		if other == self or other == null or not other._is_visible_context or other._staged_indoors or other._lod_tier >= 2:
			continue
		var dx := my_x - other.global_position.x
		var dz := my_z - other.global_position.z
		var d2 := dx * dx + dz * dz
		if d2 >= soft_r2:
			continue
		if d2 < 0.0004:
			var ang := float((_rng_seed * 47 + i * 29) % 360) * (PI / 180.0)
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
		# Slight right-hand tangential slide so oncoming NPCs pass gracefully instead of deadlocking head-on
		sep.x += nx * push + nz * (push * 0.28)
		sep.y += nz * push - nx * (push * 0.28)
	if sep.length_squared() > 9.0:
		sep = sep.normalized() * 3.0
	return sep


func _apply_character_slide(horiz_vel: Vector2, delta: float) -> void:
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.y
	if is_on_floor():
		velocity.y = -0.35
	else:
		velocity.y = maxf(velocity.y - NPC_GRAVITY * delta, -12.0)
	move_and_slide()
	# Emergency seawall water guard ONLY (never overrides normal ground/collision!)
	if global_position.y < 2.15:
		var safe_pt := _snap_to_navmesh(global_position)
		if safe_pt.y >= 2.22:
			global_position = safe_pt + Vector3(0.0, 0.05, 0.0)
			velocity.y = 0.0


func _tick_outdoor_movement(delta: float, use_rvo: bool, phys_delta: float = -1.0) -> void:
	# V6.7.0 Priority Brain Reflex Movement & Holding (NEVER mutates goal_pos / goal_mode / goal_activity!)
	if _is_reflex_active():
		if _reflex_has_target and not _reflex_arrived:
			_reflex_move_elapsed += delta
			var is_utility_walk := (_reflex_mode == "utility_seat" or _reflex_mode == "utility_social" or _reflex_mode == "utility_micro" or _reflex_mode == "seat_yield")
			var max_move_t := 3.0 if _reflex_mode == "vehicle_evade" else (12.0 if (_reflex_mode == "combat_shelter" or _reflex_mode == "storm_shelter") else (22.0 if _reflex_mode == "utility_seat" else (14.0 if is_utility_walk else 8.0)))
			var dx_r := _reflex_target_pos.x - global_position.x
			var dz_r := _reflex_target_pos.z - global_position.z
			var dist_r := sqrt(dx_r * dx_r + dz_r * dz_r)
			var arrive_thresh := 0.24 if _reflex_mode == "utility_social" else (0.85 if is_utility_walk else 0.75)
			var close_to_seat := false
			if _reflex_want_seat:
				var dxs_w := _reflex_seat_pos.x - global_position.x
				var dzs_w := _reflex_seat_pos.z - global_position.z
				close_to_seat = (dxs_w * dxs_w + dzs_w * dzs_w <= 1.35 * 1.35)
			if dist_r <= arrive_thresh or close_to_seat:
				if _reflex_want_seat:
					_lock_onto_reflex_seat()
				else:
					_reflex_arrived = true
					_moving_speed = 0.0
					velocity = Vector3.ZERO
					_cached_horiz_vel = Vector2.ZERO
					_is_phys_stationary = true
					_wall_stuck_timer = 0.0
					_wall_stuck_count = 0
					if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
						_nav_agent.set_velocity(Vector3.ZERO)
			elif _reflex_move_elapsed >= max_move_t:
				# Never sit in thin air if bench walk timed out far from anchor!
				if _reflex_want_seat:
					clear_brain_reflex()
					return
				_reflex_arrived = true
				_moving_speed = 0.0
				velocity = Vector3.ZERO
				_cached_horiz_vel = Vector2.ZERO
				_is_phys_stationary = true
				_wall_stuck_timer = 0.0
				_wall_stuck_count = 0
				if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
					_nav_agent.set_velocity(Vector3.ZERO)
			else:
				var reflex_spd := 4.2 if _reflex_mode == "vehicle_evade" else (3.8 if (_reflex_mode == "combat_shelter" or _reflex_mode == "storm_shelter") else (2.15 if is_utility_walk else 3.2))
				var r_step := Vector3(dx_r, 0.0, dz_r)
				var direct_social_finish := (_reflex_mode == "utility_social" and dist_r <= 1.35)
				if _nav_agent != null and not (_reflex_mode == "vehicle_evade" and dist_r <= 4.0) and not direct_social_finish:
					if _nav_agent.target_position.distance_squared_to(_reflex_target_pos) > 0.25:
						_nav_agent.target_position = _reflex_target_pos
					var next_r := _nav_agent.get_next_path_position()
					var nav_step := Vector3(next_r.x - global_position.x, 0.0, next_r.z - global_position.z)
					if nav_step.length_squared() >= 0.01:
						r_step = nav_step
				var desired_r_dir := r_step.normalized()
				var r_spd := minf(reflex_spd, dist_r / maxf(delta, 0.016))
				var desired_r_vel := desired_r_dir * r_spd
				if not use_rvo:
					_cached_horiz_vel = Vector2.ZERO
					_is_phys_stationary = true
					global_position = _snap_to_navmesh(global_position + desired_r_vel * delta)
					_moving_speed = Vector2(desired_r_vel.x, desired_r_vel.z).length()
					if _moving_speed > 0.14:
						rotation.y = lerp_angle(rotation.y, atan2(-desired_r_vel.x, -desired_r_vel.z), clampf(delta * 9.0, 0.0, 1.0))
					return
				var final_r_vel := desired_r_vel
				if _reflex_mode != "vehicle_evade" and not direct_social_finish and _nav_agent != null and _nav_agent.avoidance_enabled:
					_nav_agent.max_speed = maxf(reflex_spd, 2.0)
					_nav_agent.set_velocity(desired_r_vel)
					if _has_safe_vel:
						final_r_vel = Vector3(_safe_velocity.x, 0.0, _safe_velocity.z)
				var move_r_2d := Vector2(final_r_vel.x, final_r_vel.z) + _compute_soft_npc_separation()
				var max_rv := maxf(reflex_spd * 1.15, 2.6)
				if move_r_2d.length_squared() > max_rv * max_rv:
					move_r_2d = move_r_2d.normalized() * max_rv
				_cached_horiz_vel = move_r_2d
				_is_phys_stationary = (move_r_2d.length_squared() < 0.0004 and is_on_floor())
				if not _is_phys_stationary:
					var slide_r_dt := phys_delta if phys_delta > 0.0 else minf(delta, 0.05)
					_apply_character_slide(_cached_horiz_vel, slide_r_dt)
					var real_rv := get_real_velocity()
					_moving_speed = Vector2(real_rv.x, real_rv.z).length()
					if _moving_speed > 0.16:
						rotation.y = lerp_angle(rotation.y, atan2(-real_rv.x, -real_rv.z), clampf(delta * 10.0, 0.0, 1.0))
				else:
					velocity = Vector3.ZERO
					_moving_speed = 0.0
				# Zero-alloc anti-stall guard during reflex move so NPC never stalls against curbs/walls
				if _moving_speed < 0.18:
					_wall_stuck_timer += delta
					if _reflex_mode == "vehicle_evade" and _wall_stuck_timer > 0.85:
						_reflex_arrived = true
						_wall_stuck_timer = 0.0
						_cached_horiz_vel = Vector2.ZERO
						_is_phys_stationary = true
					elif _wall_stuck_timer > 1.6:
						_wall_stuck_timer = 0.0
						var safe_r := _snap_to_navmesh(global_position)
						var r_pdx := safe_r.x - global_position.x
						var r_pdz := safe_r.z - global_position.z
						var r_plen := sqrt(r_pdx * r_pdx + r_pdz * r_pdz)
						if r_plen > 0.04:
							var r_pstep := minf(r_plen, 0.45)
							global_position.x += (r_pdx / r_plen) * r_pstep
							global_position.z += (r_pdz / r_plen) * r_pstep
							if safe_r.y >= 2.22:
								global_position.y = maxf(global_position.y, safe_r.y)
						elif dist_r <= (0.55 if _reflex_mode == "utility_social" else 2.4):
							if _reflex_want_seat:
								var dxs_st := _reflex_seat_pos.x - global_position.x
								var dzs_st := _reflex_seat_pos.z - global_position.z
								if dxs_st * dxs_st + dzs_st * dzs_st <= 2.2 * 2.2:
									_lock_onto_reflex_seat()
								else:
									clear_brain_reflex()
									return
							else:
								_reflex_arrived = true
						elif _nav_agent != null:
							_has_safe_vel = false
							_nav_agent.target_position = _reflex_target_pos
				else:
					_wall_stuck_timer = 0.0
				return

		# BUG-02: Allow walk_nod_greet passing greeting to keep walking smoothly without braking!
		if _reflex_pose == "walk_nod_greet" and not _reflex_seated:
			pass
		else:
			# Reflex arrived (or look-in-place reflex): hold pose & face _reflex_look_pos cleanly
			_moving_speed = 0.0
			velocity = Vector3.ZERO
			_cached_horiz_vel = Vector2.ZERO
			_is_phys_stationary = true
			_wall_stuck_timer = 0.0
			if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
				_nav_agent.set_velocity(Vector3.ZERO)
			if _reflex_seated:
				global_position = _reflex_seat_pos
				rotation.y = _reflex_seat_yaw
			elif _is_exact_podium_post(goal_pos):
				global_position = goal_pos
				rotation.y = goal_yaw
			elif _reflex_has_look and not _current_slot_is_seated:
				var ldx := _reflex_look_pos.x - global_position.x
				var ldz := _reflex_look_pos.z - global_position.z
				if ldx * ldx + ldz * ldz > 0.04:
					rotation.y = lerp_angle(rotation.y, atan2(-ldx, -ldz), clampf(delta * 8.0, 0.0, 1.0))
			return

	# Handle door entry arrival pause cleanly before stepping inside building!
	if _indoor_state == 1:
		_door_walk_timeout -= delta
		var d_door := Vector2(goal_pos.x - global_position.x, goal_pos.z - global_position.z).length()
		if d_door <= 1.55 or _door_walk_timeout <= 0.0:
			_moving_speed = 0.0
			velocity = Vector3.ZERO
			_cached_horiz_vel = Vector2.ZERO
			_is_phys_stationary = true
			if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
				_nav_agent.set_velocity(Vector3.ZERO)
			_door_pause_timer += delta
			if _door_pause_timer >= 0.40 or _door_walk_timeout <= 0.0:
				_indoor_state = 2
				global_position = goal_pos
				_set_active_weather_gear("none")
				_sync_rig_indoor_flag()
				if InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == goal_building_id and InteriorManager.current_room != null:
					on_interior_context_changed(InteriorManager.current_building_id, [], InteriorManager.current_room)
				else:
					_apply_context_visibility(false)
					if GameState != null:
						sync_dynamic_outfit(GameState.time_of_day, goal_activity, false)
				if is_student:
					sync_student_outfit_and_backpack(GameState.time_of_day)
			return

	if _reaction_timer > 0.0 or _pair_timer > 0.0:
		_moving_speed = 0.0
		velocity = Vector3.ZERO
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		_wall_stuck_timer = 0.0
		if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
			_nav_agent.set_velocity(Vector3.ZERO)
		var look_yaw := _reaction_yaw if _reaction_timer > 0.0 else _pair_yaw
		rotation.y = lerp_angle(rotation.y, look_yaw, clampf(delta * 7.5, 0.0, 1.0))
		return

	if _nav_agent == null:
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		return

	# V15.0.0 Weekend Family Outing zero-alloc formation follow (always outdoors, safe NavMesh/ground Y!)
	if _family_outing_follow:
		var leader_n: Node3D = _player_ref
		var raw_fo_target: Vector3 = _family_outing_target_pos
		var fo_face_yaw: float = _family_outing_face_yaw
		if not _family_outing_has_target and leader_n != null and is_instance_valid(leader_n):
			var lfwd: Vector3 = -leader_n.global_transform.basis.z
			lfwd.y = 0.0
			lfwd = lfwd.normalized() if lfwd.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
			var lrgt: Vector3 = leader_n.global_transform.basis.x
			lrgt.y = 0.0
			lrgt = lrgt.normalized() if lrgt.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)
			raw_fo_target = leader_n.global_position + lrgt * _family_outing_offset.x + (-lfwd) * _family_outing_offset.z
			fo_face_yaw = atan2(-lfwd.x, -lfwd.z)
		elif not _family_outing_has_target:
			raw_fo_target = goal_pos
			fo_face_yaw = goal_yaw

		_family_outing_repath_accum += delta
		var fo_target: Vector3 = raw_fo_target
		if _family_outing_repath_accum >= 0.18 or _nav_agent.target_position.distance_squared_to(raw_fo_target) > 0.45:
			_family_outing_repath_accum = 0.0
			fo_target = _snap_to_navmesh(raw_fo_target)
			goal_pos = fo_target
			_nav_agent.target_position = fo_target
		else:
			fo_target = goal_pos

		var fo_dx: float = fo_target.x - global_position.x
		var fo_dz: float = fo_target.z - global_position.z
		var fo_dist: float = sqrt(fo_dx * fo_dx + fo_dz * fo_dz)
		if fo_dist > 36.0 and leader_n != null and is_instance_valid(leader_n) and leader_n.visible:
			var safe_catch: Vector3 = _snap_to_navmesh(raw_fo_target)
			if safe_catch.y >= 2.22:
				global_position = safe_catch
				velocity = Vector3.ZERO
				_cached_horiz_vel = Vector2.ZERO
				_moving_speed = 0.0
				rotation.y = fo_face_yaw
				return

		if fo_dist <= 0.65:
			_moving_speed = 0.0
			velocity = Vector3.ZERO
			_cached_horiz_vel = Vector2.ZERO
			_is_phys_stationary = true
			_wall_stuck_timer = 0.0
			_wall_stuck_count = 0
			if use_rvo and _nav_agent.avoidance_enabled:
				_nav_agent.set_velocity(Vector3.ZERO)
			var idle_yaw: float = fo_face_yaw
			if leader_n != null and is_instance_valid(leader_n):
				var pdx_f: float = leader_n.global_position.x - global_position.x
				var pdz_f: float = leader_n.global_position.z - global_position.z
				if pdx_f * pdx_f + pdz_f * pdz_f > 0.25:
					idle_yaw = atan2(-pdx_f, -pdz_f)
			rotation.y = lerp_angle(rotation.y, idle_yaw, clampf(delta * 5.5, 0.0, 1.0))
			return

		var fo_step := Vector3(fo_dx, 0.0, fo_dz)
		if fo_dist > 2.6:
			var next_fo := _nav_agent.get_next_path_position()
			var nav_fo := Vector3(next_fo.x - global_position.x, 0.0, next_fo.z - global_position.z)
			if nav_fo.length_squared() >= 0.01:
				fo_step = nav_fo
		var fo_dir := fo_step.normalized()
		var base_fo_spd: float = maxf(2.55, _family_outing_leader_speed + 0.35)
		if fo_dist > 8.5:
			base_fo_spd = 4.65
		elif fo_dist > 3.8:
			base_fo_spd = 3.75
		var fo_spd: float = minf(base_fo_spd, fo_dist / maxf(delta, 0.016))
		var fo_vel := fo_dir * fo_spd
		if not use_rvo:
			_cached_horiz_vel = Vector2.ZERO
			_is_phys_stationary = true
			global_position = _snap_to_navmesh(global_position + fo_vel * delta)
			_moving_speed = Vector2(fo_vel.x, fo_vel.z).length()
			if _moving_speed > 0.14:
				rotation.y = lerp_angle(rotation.y, atan2(-fo_vel.x, -fo_vel.z), clampf(delta * 8.0, 0.0, 1.0))
			return
		var fo_move_2d := Vector2(fo_vel.x, fo_vel.z) + _compute_soft_npc_separation()
		if leader_n != null and is_instance_valid(leader_n):
			var lp_dx: float = global_position.x - leader_n.global_position.x
			var lp_dz: float = global_position.z - leader_n.global_position.z
			var lp_d2: float = lp_dx * lp_dx + lp_dz * lp_dz
			if lp_d2 < 1.05 * 1.05 and lp_d2 > 0.0004:
				var lp_d: float = sqrt(lp_d2)
				fo_move_2d += Vector2(lp_dx / lp_d, lp_dz / lp_d) * ((1.05 - lp_d) * 2.2)
		var max_fo_v: float = maxf(base_fo_spd * 1.15, 2.8)
		if fo_move_2d.length_squared() > max_fo_v * max_fo_v:
			fo_move_2d = fo_move_2d.normalized() * max_fo_v
		_cached_horiz_vel = fo_move_2d
		_is_phys_stationary = (fo_move_2d.length_squared() < 0.0004 and is_on_floor())
		if not _is_phys_stationary:
			var slide_fo_dt := phys_delta if phys_delta > 0.0 else minf(delta, 0.05)
			_apply_character_slide(_cached_horiz_vel, slide_fo_dt)
			if global_position.y < 2.22:
				var clamped_fo := _snap_to_navmesh(global_position)
				global_position.y = maxf(clamped_fo.y, 2.48)
			var real_fo_v := get_real_velocity()
			_moving_speed = Vector2(real_fo_v.x, real_fo_v.z).length()
			if _moving_speed > 0.16:
				rotation.y = lerp_angle(rotation.y, atan2(-real_fo_v.x, -real_fo_v.z), clampf(delta * 8.5, 0.0, 1.0))
		else:
			velocity = Vector3.ZERO
			_moving_speed = 0.0
		return

	var shelter_override := _weather_shelter_active and _indoor_state != 1
	var target_now := _weather_shelter_pos if shelter_override else (_micro_subtarget if _using_micro_subtarget else goal_pos)
	var dx_t := target_now.x - global_position.x
	var dz_t := target_now.z - global_position.z
	var dist_t := sqrt(dx_t * dx_t + dz_t * dz_t)

	# Continuous loop (e.g. 1.05km morning/afternoon jogging track or patrol loop) — pause loop while sheltering from rain
	if not shelter_override and goal_mode == "outdoor_loop" and not goal_loop_points.is_empty():
		var loop_adv_r := 2.2 if goal_move_anim == "run" else 0.70
		if dist_t < loop_adv_r:
			goal_loop_index = (goal_loop_index + 1) % goal_loop_points.size()
			goal_pos = _snap_to_navmesh(goal_loop_points[goal_loop_index])
			_nav_agent.target_position = goal_pos
			_wall_stuck_timer = 0.0
			_wall_stuck_count = 0
			target_now = goal_pos
			dx_t = target_now.x - global_position.x
			dz_t = target_now.z - global_position.z
			dist_t = sqrt(dx_t * dx_t + dz_t * dz_t)

	var is_exact_exercise := (not shelter_override) and (goal_mode == "outdoor_spot") and _is_exact_exercise_station(goal_activity)
	var is_exact_seat := (not shelter_override) and (goal_mode == "outdoor_spot") and HumanoidRigHelper.is_seated_activity(goal_activity)
	var is_exact_podium := (not shelter_override) and (goal_mode == "outdoor_spot") and _is_exact_podium_post(goal_pos)
	var arrive_r := 1.05 if (is_exact_exercise or is_exact_seat or is_exact_podium) else (0.55 if (not shelter_override and goal_mode == "outdoor_loop") else 0.85)

	# Polite stationary Player yield (< 1.25m) at outdoor_spot: step aside ~0.8m & face Thu Truong instead of blocking rigidly!
	if use_rvo and goal_mode == "outdoor_spot" and not is_exact_exercise and not is_exact_seat and not is_exact_podium and not is_fixed_guard_post() and _player_ref != null and is_instance_valid(_player_ref) and not InteriorManager.is_inside_interior:
		var py_dy := absf(global_position.y - _player_ref.global_position.y)
		if py_dy < 1.8:
			var py_dx := global_position.x - _player_ref.global_position.x
			var py_dz := global_position.z - _player_ref.global_position.z
			var py_d2 := py_dx * py_dx + py_dz * py_dz
			if dist_t <= 1.85 and py_d2 < 1.25 * 1.25 and py_d2 > 0.0004:
				var py_d := sqrt(py_d2)
				var away_x := py_dx / py_d
				var away_z := py_dz / py_d
				var side_sign := 1.0 if ((_rng_seed % 2) == 0) else -1.0
				var step_x := away_x * 0.78 + (-away_z * side_sign) * 0.62
				var step_z := away_z * 0.78 + (away_x * side_sign) * 0.62
				var probe_safe := _snap_to_navmesh(Vector3(global_position.x + step_x * 0.80, global_position.y, global_position.z + step_z * 0.80))
				if probe_safe.y < 2.22 or probe_safe.distance_squared_to(global_position) < 0.09:
					step_x = away_x * 0.78 - (-away_z * side_sign) * 0.62
					step_z = away_z * 0.78 - (away_x * side_sign) * 0.62
				var yield_spd := clampf((1.25 - py_d) * 2.6 + 0.55, 0.65, 1.85)
				_cached_horiz_vel = Vector2(step_x * yield_spd, step_z * yield_spd)
				_is_phys_stationary = false
				_wall_stuck_timer = 0.0
				if _using_micro_subtarget:
					_using_micro_subtarget = false
				if _nav_agent.avoidance_enabled:
					_nav_agent.set_velocity(Vector3.ZERO)
				var slide_y_dt := phys_delta if phys_delta > 0.0 else minf(delta, 0.05)
				_apply_character_slide(_cached_horiz_vel, slide_y_dt)
				var real_yv := get_real_velocity()
				_moving_speed = Vector2(real_yv.x, real_yv.z).length()
				rotation.y = lerp_angle(rotation.y, atan2(py_dx, py_dz), clampf(delta * 6.5, 0.0, 1.0))
				return
			# Hold respectfully at 1.25..1.95m while Thu Truong occupies our exact outdoor_spot (zero orbiting/jitter!)
			if dist_t > arrive_r and dist_t <= 1.95 and py_d2 >= 1.25 * 1.25:
				var td_x := target_now.x - _player_ref.global_position.x
				var td_z := target_now.z - _player_ref.global_position.z
				if td_x * td_x + td_z * td_z < 1.35 * 1.35:
					_moving_speed = 0.0
					velocity = Vector3.ZERO
					_cached_horiz_vel = Vector2.ZERO
					_is_phys_stationary = true
					_wall_stuck_timer = 0.0
					if _nav_agent.avoidance_enabled:
						_nav_agent.set_velocity(Vector3.ZERO)
					rotation.y = lerp_angle(rotation.y, atan2(py_dx, py_dz), clampf(delta * 5.5, 0.0, 1.0))
					return

	if is_exact_seat and dist_t <= 2.4:
		if _try_yield_occupied_canteen_seat():
			target_now = goal_pos
			dx_t = target_now.x - global_position.x
			dz_t = target_now.z - global_position.z
			dist_t = sqrt(dx_t * dx_t + dz_t * dz_t)
			is_exact_seat = _current_slot_is_seated
			arrive_r = 1.05 if (is_exact_exercise or is_exact_seat or is_exact_podium) else (0.55 if (not shelter_override and goal_mode == "outdoor_loop") else 0.85)

	if dist_t <= arrive_r:
		_moving_speed = 0.0
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		_wall_stuck_timer = 0.0
		_wall_stuck_count = 0
		if _using_micro_subtarget:
			_using_micro_subtarget = false
		if use_rvo and _nav_agent.avoidance_enabled:
			_nav_agent.set_velocity(Vector3.ZERO)
		if is_exact_exercise or is_exact_seat or is_exact_podium:
			# Millimeter-exact station / outdoor stool / sentry podium lock (no NavMesh drift, sink, float or soft separation push!)
			global_position = goal_pos
			rotation.y = goal_yaw
			velocity = Vector3.ZERO
			return
		# Stationary arrived NPC: completely skip separation & move_and_slide()!
		velocity = Vector3.ZERO
		var stand_yaw := _weather_shelter_yaw if shelter_override else goal_yaw
		rotation.y = lerp_angle(rotation.y, stand_yaw, clampf(delta * 5.0, 0.0, 1.0))
		return

	if _nav_agent.target_position.distance_squared_to(target_now) > 0.25:
		_nav_agent.target_position = target_now

	var next_pt := _nav_agent.get_next_path_position()
	var step_vec := Vector3(next_pt.x - global_position.x, 0.0, next_pt.z - global_position.z)
	if step_vec.length_squared() < 0.01:
		step_vec = Vector3(dx_t, 0.0, dz_t)

	var desired_dir := step_vec.normalized()
	var rain_dash_boost := 1.0
	if (
		GameState != null
		and (GameState.weather == "rain" or GameState.weather == "storm" or GameState.rain_factor > 0.35)
		and _weather_active_gear != "umbrella"
		and not is_fixed_guard_post()
		and goal_mode != "volleyball"
	):
		rain_dash_boost = 1.35
	var eff_move_spd := goal_move_speed * maxf(_weather_speed_mult, rain_dash_boost)
	var spd := minf(eff_move_spd, dist_t / maxf(delta, 0.016))
	var desired_vel := desired_dir * spd

	# Far-away LOD2 (> 185m / 240m aerial, hidden & collider disabled): advance lightweight NavMesh simulation at 2 Hz
	if not use_rvo:
		_cached_horiz_vel = Vector2.ZERO
		_is_phys_stationary = true
		var far_candidate := global_position + desired_vel * delta
		global_position = _snap_to_navmesh(far_candidate)
		_moving_speed = Vector2(desired_vel.x, desired_vel.z).length()
		if _moving_speed > 0.14:
			rotation.y = lerp_angle(rotation.y, atan2(-desired_vel.x, -desired_vel.z), clampf(delta * 7.5, 0.0, 1.0))
		return

	var final_vel := desired_vel
	if _nav_agent.avoidance_enabled:
		_nav_agent.max_speed = maxf(eff_move_spd, 1.5)
		_nav_agent.set_velocity(desired_vel)
		if _has_safe_vel:
			# Respect RVO safe velocity cleanly (NO wall/player-penetrating 0.45 override!)
			final_vel = Vector3(_safe_velocity.x, 0.0, _safe_velocity.z)

	var move_2d := Vector2(final_vel.x, final_vel.z)
	# Multi-directional soft NPC separation (min_dist = 0.72m)
	move_2d += _compute_soft_npc_separation()

	# Polite yielding & steering around Thủ Trưởng (< 5m curve around; < 1.45m never walk into Player's face!)
	var near_player_yield := false
	var yaw_to_player := rotation.y
	if _player_ref != null and is_instance_valid(_player_ref) and not InteriorManager.is_inside_interior:
		var p_dx := global_position.x - _player_ref.global_position.x
		var p_dz := global_position.z - _player_ref.global_position.z
		var dp2 := p_dx * p_dx + p_dz * p_dz
		if dp2 < 25.0 and dp2 > 0.0004:
			var dp := sqrt(dp2)
			var away_dir := Vector2(p_dx / dp, p_dz / dp)
			var to_p_dir := -away_dir
			yaw_to_player = atan2(-to_p_dir.x, -to_p_dir.y)
			var approach := move_2d.dot(to_p_dir)
			if dp < 1.45:
				near_player_yield = true
				# Strip inward velocity toward Thủ Trưởng and step smoothly to the side
				if approach > 0.0:
					move_2d -= to_p_dir * approach
				var side_dir := Vector2(away_dir.y, -away_dir.x)
				if move_2d.dot(side_dir) < 0.0:
					side_dir = -side_dir
				if dp < 1.05:
					move_2d += away_dir * ((1.05 - dp) * 2.2) + side_dir * 0.85
				else:
					move_2d += side_dir * 0.65
			elif dp < 4.8 and approach > 0.20:
				# Gentle early detour curve around Thủ Trưởng
				var side_dir := Vector2(away_dir.y, -away_dir.x)
				var steer_w := ((4.8 - dp) / 3.35) * minf(approach, 1.8) * 0.72
				move_2d += side_dir * steer_w

	var max_v := maxf(eff_move_spd * 1.15, 2.2)
	if move_2d.length_squared() > max_v * max_v:
		move_2d = move_2d.normalized() * max_v

	_cached_horiz_vel = move_2d
	_is_phys_stationary = (move_2d.length_squared() < 0.0004 and is_on_floor())

	# Move physically via Jolt CharacterBody3D velocity + move_and_slide() at 60 Hz (ZERO ghosting/clipping/slowdown!)
	if not _is_phys_stationary:
		var slide_dt := phys_delta if phys_delta > 0.0 else minf(delta, 0.05)
		_apply_character_slide(_cached_horiz_vel, slide_dt)
		var real_v := get_real_velocity()
		_moving_speed = Vector2(real_v.x, real_v.z).length()
		if _moving_speed > 0.16:
			var move_yaw := atan2(-real_v.x, -real_v.z)
			rotation.y = lerp_angle(rotation.y, move_yaw, clampf(delta * 7.5, 0.0, 1.0))
		elif near_player_yield:
			# Face Thủ Trưởng politely while yielding instead of staring at a wall
			rotation.y = lerp_angle(rotation.y, yaw_to_player, clampf(delta * 5.0, 0.0, 1.0))
	else:
		velocity = Vector3.ZERO
		_moving_speed = 0.0
		if near_player_yield:
			rotation.y = lerp_angle(rotation.y, yaw_to_player, clampf(delta * 5.0, 0.0, 1.0))

	# Zero-allocation wall-stuck recovery: if stalled (> 1.8s at < 0.18 m/s while dist_t > arrive_r and not yielding),
	# pull back onto NavMesh (or sidestep +/-0.35m L/R if already on NavMesh) & force path recalculation;
	# skip jammed outdoor_loop/micro waypoint on 2nd stall, or cleanly complete nearby arrival on 3rd stall!
	if not near_player_yield and _moving_speed < 0.18:
		_wall_stuck_timer += delta
		if _wall_stuck_timer > 1.8:
			_wall_stuck_timer = 0.0
			_wall_stuck_count += 1
			var safe_nav := _snap_to_navmesh(global_position)
			var pull_dx := safe_nav.x - global_position.x
			var pull_dz := safe_nav.z - global_position.z
			var pull_len := sqrt(pull_dx * pull_dx + pull_dz * pull_dz)
			if pull_len > 0.04:
				var pull_step := minf(pull_len, 0.45)
				global_position.x += (pull_dx / pull_len) * pull_step
				global_position.z += (pull_dz / pull_len) * pull_step
				if safe_nav.y >= 2.22:
					global_position.y = maxf(global_position.y, safe_nav.y)
			else:
				# Already on NavMesh but pinched by a corner/doorframe/prop -> alternating perpendicular +/-0.35m sidestep (zero-alloc)
				var side_sign := 1.0 if ((_wall_stuck_count % 2) == 1) else -1.0
				var dir_x := desired_dir.x
				var dir_z := desired_dir.z
				if dir_x * dir_x + dir_z * dir_z < 0.01:
					dir_x = -sin(rotation.y)
					dir_z = -cos(rotation.y)
				var probe_pos := Vector3(
					global_position.x + (-dir_z * side_sign) * 0.35,
					global_position.y,
					global_position.z + (dir_x * side_sign) * 0.35
				)
				var side_nav := _snap_to_navmesh(probe_pos)
				var side_dx := side_nav.x - global_position.x
				var side_dz := side_nav.z - global_position.z
				var side_len := sqrt(side_dx * side_dx + side_dz * side_dz)
				if side_len > 0.02:
					var side_step := minf(side_len, 0.35)
					global_position.x += (side_dx / side_len) * side_step
					global_position.z += (side_dz / side_len) * side_step
					if side_nav.y >= 2.22:
						global_position.y = maxf(global_position.y, side_nav.y)
			if _wall_stuck_count >= 2 and not shelter_override and goal_mode == "outdoor_loop" and not goal_loop_points.is_empty():
				goal_loop_index = (goal_loop_index + 1) % goal_loop_points.size()
				goal_pos = _snap_to_navmesh(goal_loop_points[goal_loop_index])
				target_now = goal_pos
				_wall_stuck_count = 0
			elif _wall_stuck_count >= 2 and _using_micro_subtarget:
				_using_micro_subtarget = false
				target_now = goal_pos
				_wall_stuck_count = 0
			elif _wall_stuck_count >= 3 and _indoor_state == 1 and dist_t <= 3.0:
				_indoor_state = 2
				global_position = goal_pos
				_moving_speed = 0.0
				velocity = Vector3.ZERO
				_cached_horiz_vel = Vector2.ZERO
				_is_phys_stationary = true
				_wall_stuck_count = 0
				_set_active_weather_gear("none")
				_sync_rig_indoor_flag()
				if InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == goal_building_id and InteriorManager.current_room != null:
					on_interior_context_changed(InteriorManager.current_building_id, [], InteriorManager.current_room)
				else:
					_apply_context_visibility(false)
					if GameState != null:
						sync_dynamic_outfit(GameState.time_of_day, goal_activity, false)
				if is_student:
					sync_student_outfit_and_backpack(GameState.time_of_day)
				return
			elif _wall_stuck_count >= 3 and not shelter_override and goal_mode == "outdoor_spot" and dist_t <= 2.4:
				global_position = goal_pos
				rotation.y = goal_yaw
				_moving_speed = 0.0
				velocity = Vector3.ZERO
				_cached_horiz_vel = Vector2.ZERO
				_is_phys_stationary = true
				_wall_stuck_count = 0
				if use_rvo and _nav_agent.avoidance_enabled:
					_nav_agent.set_velocity(Vector3.ZERO)
				return
			_has_safe_vel = false
			_nav_agent.target_position = target_now + Vector3(0.0, 0.02, 0.0)
			_nav_agent.target_position = target_now
	else:
		_wall_stuck_timer = 0.0
		if _moving_speed >= 0.18:
			_wall_stuck_count = 0


func _tick_micro_actions(delta: float) -> void:
	if _is_reflex_active() or _reflex_delay > 0.0 or _reaction_timer > 0.0 or _pair_timer > 0.0 or _moving_speed > 0.25:
		return
	if goal_mode == "outdoor_loop" or goal_mode == "volleyball":
		return
	if goal_activity == "salute" or _is_exact_exercise_station(goal_activity) or _is_exact_podium_post(goal_pos) or goal_activity == "meditate_pray" or goal_activity == "climb_obstacle":
		return

	_micro_timer -= delta
	if _micro_timer > 0.0:
		return

	_micro_stage = (_micro_stage + 1) % 3
	_micro_timer = 10.5 + float((_rng_seed + _micro_stage * 5) % 8)

	# Purposeful short stroll within patrol radius ONLY if patrol_radius > 1.2m (no jitter spinning!)
	if _micro_stage == 2 and goal_patrol_radius > 1.2:
		var ang := float((_rng_seed * 37 + int(Time.get_ticks_msec() / 2000)) % 360) * PI / 180.0
		var r := clampf(goal_patrol_radius * 0.65, 1.1, 2.8)
		var probe := goal_pos + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var snapped := _snap_to_navmesh(probe)
		if snapped.distance_to(goal_pos) <= goal_patrol_radius + 0.8 and snapped.distance_to(global_position) > 1.0:
			_micro_subtarget = snapped
			_using_micro_subtarget = true
			if _nav_agent != null:
				_nav_agent.target_position = snapped


func _next_blink_interval() -> float:
	_blink_rng_step = (_blink_rng_step * 1103515245 + 12345 + _rng_seed) & 0x7fffffff
	return lerpf(BLINK_INTERVAL_MIN, BLINK_INTERVAL_MAX, float(_blink_rng_step % 1000) * 0.001)


func _is_eyes_closed_pose(anim_name: String) -> bool:
	return (
		anim_name == "sleep_lie"
		or anim_name == "sleep_cuddle_wife"
		or anim_name == "sleep_cuddle_husband"
		or anim_name == "meditate_pray"
	)


func _compute_expression_mode(anim_name: String, player_dist_sq: float) -> int:
	if _in_family_scene or _family_outing_follow:
		return 1
	var is_combat_alert := (
		(_brain_director != null and _brain_director._combat_alert_active)
		or (IslandCommandManager != null and IslandCommandManager.active_garrison_order == "combat_alert")
		or _reflex_mode == "combat_shelter"
	)
	var is_severe_storm := (GameState != null and GameState.wind_beaufort_level >= 9)
	if is_combat_alert or is_severe_storm:
		return 2
	if (
		_reaction_timer > 0.0
		or _pair_timer > 0.0
		or _bubble_timer > 0.0
		or anim_name == "wave"
		or anim_name == "talk_pair"
		or anim_name == "listen_nod"
		or anim_name == "sit_talk"
		or anim_name == "wife_greet_warm"
		or anim_name == "canteen_laugh_pat"
		or anim_name == "cheer_clap"
		or anim_name == "photo_pose"
		or anim_name == "monument_selfie"
		or anim_name == "market_bargain"
		or anim_name == "hand_over_bag"
		or anim_name == "hug_wife_receiver"
		or anim_name == "kiss_forehead_receiver"
		or anim_name == "pat_head_receive"
		or anim_name == "hug_kid_receiver"
		or anim_name == "handshake_giver"
		or anim_name == "handshake_receiver"
		or anim_name == "handshake_bow_seated"
		or anim_name == "sit_handshake"
		or anim_name == "bed_handshake"
		or anim_name == "pour_tea_seated"
		or anim_name == "play_chess_seated"
		or anim_name == "sing"
		or anim_name == "shoulder_pat_buddy"
		or anim_name == "admire_flower_night"
		or anim_name == "walk_nod_greet"
	):
		return 1
	if npc_id == "fam_wife" or npc_id == "fam_son" or npc_id == "fam_daughter":
		if player_dist_sq <= 64.0 or anim_name == "eat_meal" or anim_name == "drink_tea" or anim_name == "sit_watch_tv" or anim_name == "wife_tie_apron":
			return 1
	if not _is_eyes_closed_pose(anim_name):
		if mood_energy < 0.35:
			return 2
		if mood_energy >= 0.72:
			return 1
	return 0


func _update_face_expression(delta: float, anim_name: String, allow_blink_update: bool, player_dist_sq: float) -> void:
	if not allow_blink_update or _rig.is_empty():
		return
	if _is_eyes_closed_pose(anim_name):
		_blink_value = 1.0
		_blink_elapsed = -1.0
	else:
		if _blink_elapsed >= 0.0:
			_blink_elapsed += delta
			if _blink_elapsed >= BLINK_DURATION_SEC:
				_blink_elapsed = -1.0
				_blink_value = 0.0
				_blink_timer = _next_blink_interval()
			else:
				var half_dur := BLINK_DURATION_SEC * 0.5
				var u := 1.0 - absf(_blink_elapsed - half_dur) / half_dur
				_blink_value = clampf(u * u * (3.0 - 2.0 * u), 0.0, 1.0)
		else:
			_blink_value = 0.0
			_blink_timer -= delta
			if _blink_timer <= 0.0:
				_blink_elapsed = 0.0

	var expr_mode := _compute_expression_mode(anim_name, player_dist_sq)
	if absf(_blink_value - _last_pushed_blink) > 0.005 or expr_mode != _last_pushed_expr:
		_last_pushed_blink = _blink_value
		_last_pushed_expr = expr_mode
		HumanoidRigHelper.set_face_expression(_rig, _blink_value, expr_mode)


func _compute_dynamic_gaze(delta: float, dist_sq: float) -> void:
	var target_yaw := 0.0
	var target_pitch := 0.0
	if not _is_eyes_closed_pose(_current_anim) and not _is_exact_exercise_station(_current_anim):
		var eye_h := 1.10 if body_type == "child" else (1.38 if (body_type == "teen_male" or body_type == "teen_female") else (1.47 if body_type == "phuong_anh" else 1.58))
		var use_override := false
		var use_reflex_look := _is_reflex_active() and _reflex_has_look and not (_reflex_seated and _gaze_override_timer <= 0.0)
		var look_tgt := Vector3.ZERO
		if use_reflex_look and _gaze_override_timer > 0.0:
			use_override = true
			look_tgt = _gaze_override_pos if _gaze_override_priority > _reflex_priority else _reflex_look_pos
		elif use_reflex_look:
			use_override = true
			look_tgt = _reflex_look_pos
		elif _gaze_override_timer > 0.0:
			use_override = true
			look_tgt = _gaze_override_pos

		if use_override:
			var dx := look_tgt.x - global_position.x
			var dy := look_tgt.y - (global_position.y + eye_h)
			var dz := look_tgt.z - global_position.z
			var horiz := sqrt(dx * dx + dz * dz)
			if horiz > 0.25 or absf(dy) > 0.25:
				var world_yaw := atan2(-dx, -dz)
				var rel_yaw := wrapf(world_yaw - rotation.y, -PI, PI)
				if use_reflex_look or absf(rel_yaw) <= 2.1 or dy > 8.0:
					target_yaw = clampf(rel_yaw, -0.733, 0.733)
					target_pitch = clampf(atan2(dy, maxf(horiz, 0.25)), -0.35, 0.65)
		elif dist_sq <= GAZE_DIST_SQ and _player_ref != null and is_instance_valid(_player_ref):
			var dx_p := _player_ref.global_position.x - global_position.x
			var dy_p := (_player_ref.global_position.y + 1.56) - (global_position.y + eye_h)
			var dz_p := _player_ref.global_position.z - global_position.z
			var horiz_p := sqrt(dx_p * dx_p + dz_p * dz_p)
			if horiz_p > 0.35:
				var world_yaw_p := atan2(-dx_p, -dz_p)
				var rel_yaw_p := wrapf(world_yaw_p - rotation.y, -PI, PI)
				# Smooth Head Look-At toward Commander Quốc Thông strictly within front +/-75 degrees (< 6m)!
				if absf(rel_yaw_p) <= GAZE_MAX_CONE_RAD:
					target_yaw = clampf(rel_yaw_p, -0.733, 0.733)
					target_pitch = clampf(atan2(dy_p, horiz_p), -0.26, 0.26)
	_look_yaw_cur = lerpf(_look_yaw_cur, target_yaw, clampf(delta * 6.5, 0.0, 1.0))
	_look_pitch_cur = lerpf(_look_pitch_cur, target_pitch, clampf(delta * 6.5, 0.0, 1.0))


func _advance_and_apply_pose(delta: float, dist_sq: float, is_lod_far: bool = false) -> void:
	if _rig.is_empty():
		return

	var base_anim := _indoor_slot_activity if (_staged_indoors and not _indoor_slot_activity.is_empty()) else goal_activity
	var base_alt_anim := _indoor_slot_alt_activity if (_staged_indoors and not _indoor_slot_alt_activity.is_empty()) else goal_alt_activity
	var base_prop := _indoor_slot_prop if _staged_indoors else goal_prop
	var base_alt_prop := _indoor_slot_alt_prop if _staged_indoors else goal_alt_prop

	var target_anim := base_anim
	var target_prop := base_prop
	var move_ratio := 0.0
	var stride_coupled := false
	var at_outdoor_seat := (not _staged_indoors) and _current_slot_is_seated and (_indoor_state == 0) and (not _weather_shelter_active) and (_moving_speed <= 0.22) and (global_position.distance_squared_to(goal_pos) <= 1.25 * 1.25)
	var seated_now := (_staged_indoors and _current_slot_is_seated) or at_outdoor_seat

	if _is_reflex_active() and not _is_bed_lying_pose(base_anim):
		if _reflex_has_target and not _reflex_arrived:
			if _reflex_mode == "vehicle_evade":
				target_anim = "dodge_sidestep"
			elif (_reflex_mode == "weather_shelter" or _reflex_mode == "storm_shelter") and (_reflex_pose == "rain_dash_cover" or _reflex_pose == "wind_hold_hat"):
				target_anim = _reflex_pose
			elif _reflex_mode == "combat_shelter" or _reflex_mode == "storm_shelter":
				target_anim = "run"
			else:
				target_anim = "run" if _moving_speed > 2.6 else "walk"
			if target_anim == "rain_dash_cover" or target_anim == "wind_hold_hat":
				target_prop = goal_prop if goal_prop == "rifle" else "none"
			else:
				target_prop = goal_prop if (goal_prop == "rifle" or goal_prop == "fish_tray" or goal_prop == "clipboard") else "none"
			stride_coupled = (_moving_speed > 0.22)
		elif _reflex_seated:
			# Utility bench sitting: exact seated skeleton pose + optional coffee_cup / smartphone prop!
			if _reflex_pose == "check_phone" or _reflex_pose == "sit_phone":
				target_anim = "sit_phone"
				target_prop = _reflex_prop if not _reflex_prop.is_empty() else "smartphone"
			elif HumanoidRigHelper.is_seated_activity(_reflex_pose):
				target_anim = _reflex_pose
				if not _reflex_prop.is_empty():
					target_prop = _reflex_prop
				elif target_anim == "drink_tea":
					target_prop = "coffee_cup"
				else:
					target_prop = "none"
			else:
				target_anim = "sit_chair"
				target_prop = _reflex_prop if not _reflex_prop.is_empty() else "none"
		elif seated_now:
			target_anim = "sit_talk"
			target_prop = base_prop
		elif _reflex_mode == "vehicle_evade":
			# Once safely at curb, switch cleanly from dodge_sidestep to salute (military) or warm greet / wave (civilian)!
			target_anim = "salute" if is_military else ("wife_greet_warm" if npc_id == "fam_wife" else "wave")
			target_prop = base_prop if base_prop == "rifle" else "none"
		else:
			target_anim = _reflex_pose if not _reflex_pose.is_empty() else ("salute" if is_military else "idle")
			if target_anim == "walk_nod_greet":
				stride_coupled = true
			if (_reflex_mode == "weather_shelter" or _reflex_mode == "storm_shelter") and target_anim == "rain_dash_cover":
				target_anim = "shelter_huddle"
			if not _reflex_prop.is_empty():
				target_prop = _reflex_prop
			elif target_anim == "check_phone":
				target_prop = "smartphone"
			elif (
				target_anim == "salute"
				or target_anim == "salute_relax"
				or target_anim == "wave"
				or target_anim == "wife_greet_warm"
				or target_anim == "wife_tie_apron"
				or target_anim == "photo_pose"
				or target_anim == "cheer_clap"
				or target_anim == "point_sky"
				or target_anim == "watch_sky"
				or target_anim == "shelter_huddle"
				or target_anim == "stretch_relax"
				or target_anim == "wind_hold_hat"
				or target_anim == "rain_dash_cover"
				or target_anim == "hand_fan_heat"
				or target_anim == "canteen_laugh_pat"
				or target_anim == "arms_crossed_brief"
			):
				target_prop = base_prop if base_prop == "rifle" else "none"
			else:
				target_prop = base_prop
	elif _staged_indoors and _indoor_move_state == 1:
		target_anim = "idle"
		target_prop = "none"
	elif _staged_indoors and _moving_speed > 0.15:
		target_anim = "run" if (_indoor_departing and crew_duty_state == CREW_SCRAMBLE_TO_VEHICLE and _moving_speed > 1.8) else "walk"
		if base_prop == "clipboard" or base_prop == "book" or base_prop == "fish_tray" or base_prop == "stethoscope" or base_prop == "tea_cup":
			target_prop = base_prop
		else:
			target_prop = "none"
		stride_coupled = true
	elif _indoor_state == 1 and _moving_speed > 0.20:
		target_anim = goal_move_anim
		target_prop = goal_prop if (goal_prop == "rifle" or goal_prop == "fish_tray" or goal_prop == "clipboard") else "none"
		stride_coupled = true
	elif _reaction_timer > 0.0:
		if _reaction_anim == "bed_handshake":
			target_anim = "bed_handshake"
			target_prop = "none"
		elif _is_bed_lying_pose(base_anim):
			target_anim = base_anim
			target_prop = base_prop
		elif _reaction_anim == "sit_handshake" or _reaction_anim == "handshake_bow_seated":
			target_anim = _reaction_anim
			target_prop = "none"
		elif seated_now:
			target_anim = "sit_talk"
			target_prop = base_prop
		else:
			target_anim = _reaction_anim
			# Keep rifle prop during salute so HumanoidRigHelper auto-slings it cleanly onto back!
			if (
				_reaction_anim == "salute"
				or _reaction_anim == "salute_relax"
				or _reaction_anim == "wave"
				or _reaction_anim == "wife_greet_warm"
				or _reaction_anim == "wind_hold_hat"
				or _reaction_anim == "rain_dash_cover"
				or _reaction_anim == "hand_fan_heat"
				or _reaction_anim == "canteen_laugh_pat"
				or _reaction_anim == "handshake_giver"
				or _reaction_anim == "handshake_receiver"
			) and base_prop != "rifle":
				target_prop = "none"
			else:
				target_prop = base_prop
	elif _staged_indoors and _indoor_move_state == 0 and _indoor_pose_override_timer > 0.0 and not _indoor_pose_override_anim.is_empty() and not _is_bed_lying_pose(base_anim):
		target_anim = _indoor_pose_override_anim
		target_prop = "none" if _indoor_pose_override_anim == "raise_hand_class" else base_prop
	elif _pair_timer > 0.0 and not _is_bed_lying_pose(base_anim):
		target_anim = "sit_talk" if seated_now else ("listen_nod" if _pair_is_listener else "talk_pair")
		target_prop = base_prop
	elif _moving_speed > 0.22:
		target_anim = ("run" if _moving_speed > 3.25 else "walk") if _family_outing_follow else goal_move_anim
		target_prop = "none" if _family_outing_follow else (goal_prop if (goal_prop == "rifle" or goal_prop == "fish_tray" or goal_prop == "clipboard" or goal_prop == "watering_can" or goal_prop == "broom" or goal_prop == "fishing_rod") else "none")
		stride_coupled = true
	else:
		if _micro_stage == 1 and base_alt_anim != base_anim:
			target_anim = base_alt_anim
			target_prop = base_alt_prop

	if _vball_jumping and goal_mode == "volleyball":
		target_anim = "volleyball_play"

	if seated_now:
		target_anim = _sanitize_seated_anim(target_anim)
	elif not _reflex_seated and not stride_coupled and HumanoidRigHelper.is_seated_activity(target_anim):
		target_anim = "patrol_talk"

	# v9.0.0 Wind (>= Beaufort 6 -> wind_hold_hat) & Rain (walking without umbrella -> rain_dash_cover)
	# Strictly outdoors on free walk/idle only (NEVER overrides volleyball/sitting/sleeping/guards/exercises/reflexes!)
	var is_outdoors_free := (
		not _staged_indoors
		and _indoor_state != 2
		and goal_mode != "offshore"
		and goal_mode != "volleyball"
		and not _in_family_scene
		and not seated_now
		and not _reflex_seated
		and not _is_reflex_active()
		and _reaction_timer <= 0.0
		and _pair_timer <= 0.0
		and not is_fixed_guard_post()
		and not _is_exact_podium_post(goal_pos)
		and not _is_exact_exercise_station(target_anim)
		and not _is_bar_exercise_anim(target_anim)
		and not _is_eyes_closed_pose(target_anim)
		and not _is_bed_lying_pose(target_anim)
		and target_prop != "rifle"
		and target_prop != "fish_tray"
	)
	if is_outdoors_free and GameState != null:
		var is_raining_now := (GameState.weather == "rain" or GameState.weather == "storm" or GameState.rain_factor > 0.35)
		if is_raining_now and _weather_active_gear != "umbrella" and _moving_speed > 0.25 and (target_anim == "walk" or target_anim == "jog" or target_anim == "run"):
			target_anim = "rain_dash_cover"
			target_prop = "none"
			stride_coupled = true
		elif GameState.wind_beaufort_level >= 6 and _weather_active_gear != "umbrella" and (target_anim == "idle" or target_anim == "walk"):
			target_anim = "wind_hold_hat"
			target_prop = "none"
			stride_coupled = (_moving_speed > 0.22)

	if appearance_spec.get("gear", "") == "vendor_apron":
		var show_apron_now := (not _is_bed_lying_pose(target_anim)) and (_weather_active_gear != "poncho")
		var gear_h := _rig.get("uniform_gear_holder") as Node3D
		if gear_h != null and gear_h.visible != show_apron_now:
			gear_h.visible = show_apron_now
		if str(_rig.get("active_proc_hips_gear", "")) == "vendor_apron_skirt":
			var hips_gear_h := _rig.get("hips_gear_holder") as Node3D
			if hips_gear_h != null and hips_gear_h.visible != show_apron_now:
				hips_gear_h.visible = show_apron_now

	var prev_bar_ex := _is_bar_exercise_anim(_current_anim)
	_current_anim = target_anim
	if prev_bar_ex != _is_bar_exercise_anim(_current_anim):
		_sync_collider_enabled()
	_set_prop_safe(target_prop)

	if stride_coupled:
		var is_run := (target_anim == "run" or target_anim == "jog" or target_anim == "squad_morning_jog")
		var is_rain_dash := (target_anim == "rain_dash_cover")
		var is_dodge := (target_anim == "dodge_sidestep")
		var is_march := (target_anim == "march")
		var base_stride := 1.04 if is_run else (0.94 if is_rain_dash else (0.85 if is_dodge else (0.76 if is_march else 0.68)))
		if body_type == "child":
			base_stride *= 0.72
		elif body_type == "teen_male" or body_type == "teen_female":
			base_stride *= 0.88
		var ref_spd := INDOOR_WALK_SPEED if _staged_indoors else maxf(goal_move_speed, 1.8)
		move_ratio = clampf(_moving_speed / ref_spd, 0.0, 1.0)
		# EXACT velocity-coupled stride radians -> 0% foot skating!
		_anim_phase += (_moving_speed / base_stride) * PI * delta
	else:
		var phase_speed := 1.6
		match target_anim:
			"pull_up", "pull_up_high": phase_speed = 1.25
			"parallel_dips": phase_speed = 1.35
			"pushup": phase_speed = 2.6
			"climb_obstacle": phase_speed = 3.2
			"volleyball_play", "volleyball_dig", "volleyball_set": phase_speed = 2.8
			"kid_play_bounce": phase_speed = 2.9
			"play_guitar": phase_speed = 2.6
			"repair_weld": phase_speed = 3.0
			"cook_stir", "cook_stir_2hand", "sort_fish", "sort_mail", "sweep_broom", "mend_fishing_net", "crouch_sort_produce", "laundry_hang", "pull_mooring_line": phase_speed = 2.4
			"type_radar", "type_console", "study_class", "study_write": phase_speed = 2.8
			"chalk_teach": phase_speed = 2.2
			"doctor_exam", "inspect_cargo", "inspect_sandtable", "binoculars_look", "binocular_sweep", "fish_cast_reel", "read_tactical_map", "radio_shoulder_check", "brief_tactical_map", "press_camera_shoot", "check_wristwatch", "admire_flower_night": phase_speed = 1.65
			"sit_talk", "listen_nod", "sit_phone", "read_book_2hand", "market_bargain", "hand_over_bag", "canteen_laugh_pat", "wife_greet_warm", "wife_tie_apron", "raise_hand_class", "pour_tea_seated", "play_chess_seated", "shoulder_pat_buddy", "walk_nod_greet": phase_speed = 1.8
			"barista", "sing", "wipe_brow_heat": phase_speed = 2.2
			"sit_watch_tv", "sit_idle_relaxed", "elder_taichi", "incense_bow", "yawn_stretch_tired": phase_speed = 1.25
			"cheer_clap", "hand_fan_heat": phase_speed = 3.4
			"dodge_sidestep", "rain_dash_cover": phase_speed = 3.2
			"photo_pose", "monument_selfie", "check_phone", "stretch_relax", "shelter_huddle", "wind_hold_hat": phase_speed = 1.8
			"watch_sky", "point_sky", "arms_crossed_brief", "salute_relax", "rifle_guard_shift", "carry_meal_tray", "hold_child_hand": phase_speed = 1.6
			"meditate_pray", "sleep_lie", "bed_rest": phase_speed = 1.0
			_: phase_speed = 1.6
		_anim_phase += delta * phase_speed

	# LOD0 (< 22m) & staged indoors: full smooth Head Look-At (< 6m, +/-75 deg); LOD1/LOD2: Look-At disabled!
	var allow_look_at := _staged_indoors or (_lod_tier == 0 and not is_lod_far)
	if allow_look_at:
		_compute_dynamic_gaze(delta, dist_sq)
	else:
		_look_yaw_cur = 0.0
		_look_pitch_cur = 0.0

	# Auto-blink & expressions active at LOD0/LOD1/indoors; skipped completely at LOD2 (> 55m) for Metal GPU savings!
	var allow_face_update := _staged_indoors or (_lod_tier < 2 and not is_lod_far)
	_update_face_expression(delta, _current_anim, allow_face_update, dist_sq)

	var jt := _vball_jump_t if _vball_jumping else 0.0
	var eff_seat_h := _get_local_seat_height()
	if _is_bar_exercise_anim(_current_anim):
		var scale_y := _visual_root.scale.y if _visual_root != null else 1.0
		var world_bar_h := 2.30 if _current_anim == "pull_up_high" else (1.38 if _current_anim == "parallel_dips" else 2.10)
		eff_seat_h = world_bar_h / maxf(scale_y, 0.5)
	HumanoidRigHelper.apply_pose(
		_rig,
		_current_anim,
		_anim_phase,
		move_ratio,
		clampf(delta * 12.0, 0.0, 1.0),
		jt,
		_look_yaw_cur,
		_look_pitch_cur,
		0.0,
		eff_seat_h,
		delta,
		is_lod_far
	)


func _set_prop_safe(prop_id: String) -> void:
	if prop_id == _current_prop:
		return
	_current_prop = prop_id
	if not _rig.is_empty():
		HumanoidRigHelper.set_prop(_rig, prop_id)
		_apply_npc_visibility_range(_rig.get("prop_holder") as Node, NPC_VISIBILITY_RANGE_END)
		_apply_npc_visibility_range(_rig.get("prop_l_holder") as Node, NPC_VISIBILITY_RANGE_END)
		_apply_npc_visibility_range(_rig.get("chest_prop_holder") as Node, NPC_VISIBILITY_RANGE_END)
		_apply_npc_visibility_range(_rig.get("rifle_guard_holder") as Node, NPC_VISIBILITY_RANGE_END)
		_apply_npc_visibility_range(_rig.get("rifle_sling_holder") as Node, NPC_VISIBILITY_RANGE_END)


func clear_speech_bubble() -> void:
	_bubble_timer = 0.0
	if _bubble_label != null and is_instance_valid(_bubble_label):
		_bubble_label.visible = false


func clear_episodic_memory() -> void:
	last_event_tag = ""
	last_event_t = -999.0
	last_player_greet_t = -999.0
	_last_event_spoken_t = -999.0
	_last_interact_rapport_t = -999.0
	_last_news_rapport_t = -999.0
	_last_greet_mem_tag = ""
	_last_greet_mem_t = -999.0
	_indoor_reply_timer = 0.0
	_indoor_reply_line = ""
	_indoor_reply_anim = ""
	_indoor_reply_allow_bed = false
	_indoor_pose_override_timer = 0.0
	_indoor_pose_override_anim = ""
	mood_energy = 0.75
	_last_synced_sleep_mood = -1.0
	_was_sleeping_indoors = false
	need_rest = 0.30
	need_social = 0.35
	need_refreshment = 0.30
	need_curiosity = 0.30


func show_speech_bubble(text: String, duration: float = 4.8) -> void:
	if _bubble_label == null or text.is_empty():
		return
	if GameState != null and (GameState.cinematic_playing or GameState.title_screen_open):
		return
	_bubble_label.text = "%s:\n\"%s\"" % [display_name, text]
	_bubble_timer = duration
	if _staged_indoors:
		_bubble_label.visible = true
	elif _lod_tier == 0 and _visual_root != null and _visual_root.visible:
		if _player_ref == null or global_position.distance_squared_to(_player_ref.global_position) <= BUBBLE_DIST_SQ:
			_bubble_label.visible = true


func start_pair_conversation(partner_pos: Vector3, line: String, duration: float = 5.5, partner_eye_h: float = 1.56) -> void:
	if _is_reflex_active() or _reflex_delay > 0.0 or _reaction_timer > 0.0 or _moving_speed > 0.35 or _indoor_state == 1 or (_staged_indoors and _indoor_move_state != 0) or _is_exact_exercise_station(_current_anim):
		return
	var dir := partner_pos - global_position
	_pair_yaw = atan2(-dir.x, -dir.z)
	_pair_timer = duration
	_pair_is_listener = line.is_empty()
	set_gaze_override(Vector3(partner_pos.x, partner_pos.y + partner_eye_h, partner_pos.z), duration, 48)
	if not line.is_empty():
		show_speech_bubble(line, duration - 0.3)


func trigger_volleyball_jump(ball_target_pos: Vector3) -> void:
	var dir := ball_target_pos - global_position
	goal_yaw = atan2(-dir.x, -dir.z)
	_vball_jumping = true
	_vball_jump_t = 0.01


## Wave 2 + V6.7.0 Commander Jeep Horn Hook (< 15m): brisk lateral curb sidestep first, NEVER freeze in the road!
func on_commander_horn(world_pos: Vector3, radius: float) -> void:
	if _staged_indoors or InteriorManager.is_inside_interior or not _is_visible_context or _indoor_state != 0 or _is_bar_exercise_anim(_current_anim):
		return
	var d2 := global_position.distance_squared_to(world_pos)
	if d2 > radius * radius:
		return
	if _is_exact_podium_post(goal_pos) or _current_slot_is_seated or goal_mode == "volleyball" or is_fixed_guard_post():
		var dir := world_pos - global_position
		_reaction_yaw = atan2(-dir.x, -dir.z)
		_reaction_anim = "salute" if is_military else ("wife_greet_warm" if npc_id == "fam_wife" else "wave")
		_reaction_timer = 3.2
		if d2 < 9.0 * 9.0 or (_rng_seed % 4 == 0) or faction_group == "commander_family":
			if faction_group == "commander_family":
				if npc_id == "fam_wife":
					show_speech_bubble("Anh Quốc Thông đi công tác lái xe cẩn thận nhé!", 3.6)
				else:
					show_speech_bubble("Bố Quốc Thông ơi! Bố đi làm nhớ về sớm với nhà mình nhé!", 3.6)
			elif is_military:
				show_speech_bubble("Báo cáo Thủ Trưởng! Chúc chuyến công tác an toàn!", 3.6)
			else:
				show_speech_bubble("Chào anh Thủ Trưởng! Đường đảo nay sạch đẹp quá!", 3.6)
		return
	# Preserve exact perpendicular curb target if NPCBrainDirector already initiated vehicle_evade on this horn!
	if _reflex_mode == "vehicle_evade" and (_brain_director != null or _reflex_delay > 0.0 or _reflex_move_elapsed < 0.25):
		return
	var away_x := global_position.x - world_pos.x
	var away_z := global_position.z - world_pos.z
	var away_len := sqrt(away_x * away_x + away_z * away_z)
	if away_len < 0.05:
		away_x = -sin(rotation.y)
		away_z = -cos(rotation.y)
		away_len = 1.0
	away_x /= away_len
	away_z /= away_len
	var pref_sign := 1.0 if ((_rng_seed % 2) == 0) else -1.0
	var side_x := -away_z * pref_sign
	var side_z := away_x * pref_sign
	var dodge_dist := 2.6 + float(_rng_seed % 5) * 0.10
	var dir_x := away_x * 0.42 + side_x * 0.91
	var dir_z := away_z * 0.42 + side_z * 0.91
	var dn := sqrt(dir_x * dir_x + dir_z * dir_z)
	dir_x /= dn
	dir_z /= dn
	var curb_pos := _snap_to_navmesh(Vector3(global_position.x + dir_x * dodge_dist, global_position.y, global_position.z + dir_z * dodge_dist))
	if curb_pos.distance_squared_to(global_position) < 1.0:
		var alt_x := away_x * 0.42 - side_x * 0.91
		var alt_z := away_z * 0.42 - side_z * 0.91
		var an := sqrt(alt_x * alt_x + alt_z * alt_z)
		curb_pos = _snap_to_navmesh(Vector3(global_position.x + (alt_x / an) * dodge_dist, global_position.y, global_position.z + (alt_z / an) * dodge_dist))
	var bark := ""
	if d2 < 9.0 * 9.0 or (_rng_seed % 4 == 0):
		if faction_group == "commander_family":
			bark = "Anh Quốc Thông chạy xe cẩn thận nhé!" if npc_id == "fam_wife" else "Bố ơi! Con đứng gọn lên lề đường rồi ạ!"
		elif is_military:
			bark = "Báo cáo Thủ Trưởng! Em nhường đường ngay ạ!"
		else:
			bark = "Ấy, xe Thủ Trưởng tới! Em tránh sang lề ngay!"
	var delay := 0.08 + float(_rng_seed % 7) * 0.045
	apply_brain_reflex("vehicle_evade", 100, 3.6, curb_pos, world_pos, "dodge_sidestep", bark, delay)


## Wave 4 Commander Salute (`F`) Hook (< 18m)
func on_commander_salute(world_pos: Vector3, radius: float) -> void:
	if not is_talkable_in_current_context() or _is_bar_exercise_anim(_current_anim) or get_reflex_priority() >= 90:
		return
	var d2 := global_position.distance_squared_to(world_pos)
	if d2 > radius * radius:
		return
	last_player_greet_t = float(Time.get_ticks_msec()) * 0.001
	if _reflex_seated:
		set_gaze_override(world_pos + Vector3(0.0, 1.56, 0.0), 2.8, 65)
		if d2 < 6.5 * 6.5 and (_rng_seed % 3 == 0 or faction_group == "commander_family"):
			if faction_group == "commander_family":
				if npc_id == "fam_wife":
					show_speech_bubble("Anh Quốc Thông ngồi nghỉ cùng em một chút cho đỡ mệt nhé!", 3.6)
				else:
					show_speech_bubble("Bố ơi! Con chào bố Quốc Thông ạ!", 3.4)
			else:
				show_speech_bubble("Chào Thủ Trưởng ạ!" if not is_military else "Báo cáo chào Thủ Trưởng!", 3.2)
		return
	var dir := world_pos - global_position
	_reaction_yaw = atan2(-dir.x, -dir.z)
	_reaction_anim = "salute" if is_military else ("wife_greet_warm" if npc_id == "fam_wife" else "wave")
	_reaction_timer = 2.6
	if d2 < 6.5 * 6.5 and (_rng_seed % 3 == 0 or faction_group == "commander_family"):
		if faction_group == "commander_family":
			if npc_id == "fam_wife":
				show_speech_bubble("Anh Quốc Thông đi công tác thuận lợi nhé, tối về sớm với mẹ con em!", 3.6)
			else:
				show_speech_bubble("Bố ơi! Con chào bố ạ!", 3.4)
		elif is_military:
			show_speech_bubble("Nghiêm! Chào Thủ Trưởng!", 3.2)
		else:
			show_speech_bubble("Chào anh Thủ Trưởng ạ!", 3.2)


func is_talkable_in_current_context() -> bool:
	if not visible:
		return false
	if crew_duty_state == CREW_BOARDED_ON_DUTY and not _is_boarded_staged_in_active_submarine():
		return false
	if InteriorManager.is_inside_interior:
		return _staged_indoors and _visual_root != null and _visual_root.visible
	return (not _staged_indoors) and _is_visible_context and _visual_root != null and _visual_root.visible


func get_interact_world_pos() -> Vector3:
	var h_ofs := 0.85 if body_type == "child" else (0.92 if (body_type == "teen_male" or body_type == "teen_female") else 1.0)
	return global_position + Vector3(0.0, h_ofs, 0.0)


func get_interact_radius() -> float:
	return INTERACT_RADIUS


func get_interact_prompt() -> String:
	return "[E] Trò chuyện: %s (%s)" % [display_name, role_title]


func _get_social_memory() -> _SOCIAL_MEMORY:
	if _brain_director != null and is_instance_valid(_brain_director):
		var sm_b: _SOCIAL_MEMORY = _brain_director.get_social_memory()
		if sm_b != null and is_instance_valid(sm_b):
			return sm_b
	var tree: SceneTree = get_tree()
	if tree != null:
		var found: Node = tree.get_first_node_in_group("npc_social_memory")
		if found is _SOCIAL_MEMORY and is_instance_valid(found):
			return found as _SOCIAL_MEMORY
	return null


func _get_social_now_t() -> float:
	if _brain_director != null and is_instance_valid(_brain_director):
		return _brain_director._elapsed_t
	return float(Time.get_ticks_msec()) * 0.001


func _format_memory_for_commander_dialogue(mem: Dictionary) -> String:
	var report: String = _SOCIAL_DATA.format_rumor_report_for_commander(mem)
	if report.is_empty():
		return ""
	if faction_group == "commander_family":
		if npc_id == "fam_wife":
			if report.begins_with("Thủ trưởng ơi, tôi vừa"):
				return "Anh Quốc Thông ơi, em vừa" + report.trim_prefix("Thủ trưởng ơi, tôi vừa")
			if report.begins_with("Tôi vừa nghe"):
				return "Anh Quốc Thông ơi, em vừa nghe" + report.trim_prefix("Tôi vừa nghe")
			return "Anh Quốc Thông ơi! " + report
		else:
			if report.begins_with("Thủ trưởng ơi, tôi vừa"):
				return "Bố ơi, con vừa" + report.trim_prefix("Thủ trưởng ơi, tôi vừa")
			if report.begins_with("Tôi vừa nghe"):
				return "Bố ơi, con vừa nghe" + report.trim_prefix("Tôi vừa nghe")
			return "Bố ơi! " + report
	elif is_child:
		if report.begins_with("Thủ trưởng ơi, tôi vừa"):
			return "Chú Thủ trưởng ơi, cháu vừa" + report.trim_prefix("Thủ trưởng ơi, tôi vừa")
		if report.begins_with("Tôi vừa nghe"):
			return "Chú Thủ trưởng ơi, cháu vừa nghe" + report.trim_prefix("Tôi vừa nghe")
		return "Chú Thủ trưởng ơi, " + report
	elif is_student:
		if report.begins_with("Thủ trưởng ơi, tôi vừa"):
			return "Thủ trưởng ơi, em vừa" + report.trim_prefix("Thủ trưởng ơi, tôi vừa")
		if report.begins_with("Tôi vừa nghe"):
			return "Thủ trưởng ơi, em vừa nghe" + report.trim_prefix("Tôi vừa nghe")
		return "Thủ trưởng ơi, " + report
	elif body_type == "monk_elder":
		if report.begins_with("Thủ trưởng ơi, tôi vừa"):
			return "A Di Đà Phật, Thủ trưởng ơi, thầy vừa" + report.trim_prefix("Thủ trưởng ơi, tôi vừa")
		if report.begins_with("Tôi vừa nghe"):
			return "A Di Đà Phật, nhà chùa vừa nghe" + report.trim_prefix("Tôi vừa nghe")
		return "A Di Đà Phật, " + report
	return report


func _get_default_rapport_fallback() -> float:
	if faction_group == "commander_family" or npc_id == "fam_wife" or npc_id == "fam_son" or npc_id == "fam_daughter":
		return 92.0
	if faction_group == "military" or faction_group == "hq":
		return 48.0
	if is_military:
		return 22.0
	return 18.0


func _get_fallback_intent_label() -> String:
	if _staged_indoors:
		if not _indoor_intent_text.is_empty():
			return _indoor_intent_text
		return _build_indoor_intent_text(_indoor_current_slot_name, _indoor_slot_activity)
	if is_military:
		return get_live_duty_status_text()
	if faction_group == "commander_family":
		if GameState != null and GameState.is_weekend():
			return "Đang vui chơi cuối tuần trên đảo"
		return "Đang sinh hoạt cùng gia đình trên đảo"
	if faction_group == "market_vendor":
		return "Đang bán hàng phục vụ quân dân tại Chợ Thị Trấn"
	if faction_group == "fisherman":
		return "Đang chuẩn bị ngư cụ tại Âu Tàu Trường Sa"
	if faction_group == "oil_gas":
		return "Đang theo dõi vận hành cụm dầu khí Đại Hùng-TS"
	if faction_group == "school":
		if is_student:
			return "Đang vui chơi cuối tuần trên đảo" if (GameState != null and GameState.is_weekend()) else "Đang học tập và sinh hoạt tại Trường Sa"
		return "Đang công tác tại Trường Tiểu - Trung Học Trường Sa"
	if body_type == "monk_elder":
		return "Đang tụng kinh cầu bình an tại Chùa Trường Sa"
	if faction_group == "visitor":
		return "Đang tham quan và ghi chép đời sống quân dân đảo"
	return "Đang sinh hoạt tại thị trấn Trường Sa"


func get_dialogue_status_summary() -> Dictionary:
	var sm: _SOCIAL_MEMORY = _get_social_memory()
	var now_t: float = _get_social_now_t()
	var m_energy: float = clampf(mood_energy, 0.0, 1.0)
	var traits: Dictionary = {}
	var rap_val: float = _get_default_rapport_fallback()
	var rap_lbl: String = _SOCIAL_DATA.get_rapport_tier_label(rap_val)
	var has_news: bool = false

	if sm != null:
		m_energy = clampf(sm.get_mood_energy(npc_id), 0.0, 1.0)
		mood_energy = clampf(m_energy, 0.15, 1.0)
		traits = sm.get_traits(npc_id)
		rap_val = sm.get_commander_rapport(npc_id)
		rap_lbl = sm.get_rapport_tier_label(npc_id)
		var fresh_mem: Dictionary = sm.get_freshest_memory(npc_id, now_t, 720.0, true)
		has_news = (not fresh_mem.is_empty()) and not bool(fresh_mem.get("spoken_to_cmd", false))
	else:
		traits = _SOCIAL_DATA.get_traits_for_npc(npc_id, faction_group, is_military, is_child, body_type)
		var ticks_s: float = float(Time.get_ticks_msec()) * 0.001
		has_news = (not last_event_tag.is_empty()) and ((ticks_s - last_event_t) <= 720.0)

	var intent_lbl: String = ""
	if _staged_indoors:
		intent_lbl = _indoor_intent_text if not _indoor_intent_text.is_empty() else _build_indoor_intent_text(_indoor_current_slot_name, _indoor_slot_activity)
	elif _brain_director != null and is_instance_valid(_brain_director):
		intent_lbl = _brain_director.get_npc_intent_by_id(npc_id)
	if intent_lbl.is_empty():
		intent_lbl = _get_fallback_intent_label()

	return {
		"mood_label": _SOCIAL_DATA.get_mood_label(m_energy),
		"mood_energy": m_energy,
		"trait_label": str(traits.get("label", "Ấm áp")),
		"rapport_label": rap_lbl,
		"rapport_value": rap_val,
		"intent_label": intent_lbl,
		"has_island_news": has_news,
	}


func ask_island_news() -> Dictionary:
	_reaction_anim = "sit_talk" if _current_slot_is_seated else "patrol_talk"
	_reaction_timer = 4.2
	var sm: _SOCIAL_MEMORY = _get_social_memory()
	var now_t: float = _get_social_now_t()
	var ticks_s: float = float(Time.get_ticks_msec()) * 0.001

	if sm != null:
		var mem: Dictionary = sm.get_freshest_memory(npc_id, now_t, 720.0, true)
		if not mem.is_empty() and not bool(mem.get("spoken_to_cmd", false)):
			var mtag: String = str(mem.get("tag", ""))
			sm.mark_memory_spoken_to_commander(npc_id, mtag)
			_last_greet_mem_tag = mtag
			_last_greet_mem_t = float(mem.get("time_t", now_t))
			var speech_news: String = _format_memory_for_commander_dialogue(mem)
			if speech_news.is_empty():
				speech_news = _pick_episodic_memory_line(mtag)
			var hop: int = int(mem.get("hop", 0))
			var src_hint: String = str(mem.get("source_hint", "")).strip_edges()
			var badge: String = "Tận mắt chứng kiến" if hop <= 0 else ("Nghe %s kể lại" % (src_hint if not src_hint.is_empty() else "anh em trên đảo"))
			var rap_delta: float = 0.0
			if (ticks_s - _last_news_rapport_t) >= RAPPORT_COOLDOWN_SEC:
				_last_news_rapport_t = ticks_s
				sm.add_commander_rapport(npc_id, 2.0)
				rap_delta = 2.0
			show_speech_bubble(speech_news, 5.2)
			return {
				"speech": speech_news,
				"source_badge": badge,
				"rapport_delta": rap_delta,
				"has_news": true,
			}
	elif not last_event_tag.is_empty() and (ticks_s - last_event_t) <= 720.0:
		var syn_mem: Dictionary = {"tag": last_event_tag, "subject": "", "hop": 0, "source_hint": ""}
		var syn_speech: String = _format_memory_for_commander_dialogue(syn_mem)
		if syn_speech.is_empty():
			syn_speech = _pick_episodic_memory_line(last_event_tag)
		if not syn_speech.is_empty():
			show_speech_bubble(syn_speech, 5.2)
			return {
				"speech": syn_speech,
				"source_badge": "Tận mắt chứng kiến",
				"rapport_delta": 0.0,
				"has_news": true,
			}

	# Natural island-life tidbit when no fresh special event news is cached!
	var is_wknd: bool = (GameState != null and GameState.is_weekend())
	var weather_now: String = GameState.weather if GameState != null else "calm"
	var period_now: String = GameState.get_time_period_id() if GameState != null else "morning"
	var tidbit: String = ""
	if weather_now == "storm":
		tidbit = "Hiện ngoài khơi gió bão đang mạnh, các tàu cá đã neo an toàn trong Âu Tàu và toàn đảo giữ liên lạc thông suốt!"
	elif weather_now == "rain":
		tidbit = "Đảo đang có mưa rào mát dịu, bể nước ngọt với vườn rau tăng gia được tưới mát xanh mơn mởn luôn!"
	elif is_wknd:
		if npc_id == "fam_wife":
			tidbit = "Anh Quốc Thông ơi, cuối tuần rồi nên hai con được nghỉ học vui lắm, bà con với anh em bộ đội cũng ra bờ kè câu cá và tụm quán nước rôm rả!"
		elif npc_id == "fam_son" or npc_id == "fam_daughter":
			tidbit = "Bố ơi! Con được nghỉ học cuối tuần thích lắm, lát bố đi dạo bờ kè và ra Quán Nước nghe các chú đàn guitar với mẹ con mình nhé!"
		elif is_child:
			tidbit = "Chú Thủ trưởng ơi! Hôm nay cuối tuần cháu được nghỉ học vui chơi khắp quảng trường, chiều còn được nghe các chú đàn guitar ở Quán Nước Quân Dân nữa ạ!"
		elif body_type == "monk_elder":
			tidbit = "A Di Đà Phật! Cuối tuần bà con và các cháu nhỏ được nghỉ ngơi vui tươi, quân dân sum vầy bên bờ biển thật an lạc!"
		else:
			tidbit = "Hôm nay cuối tuần nên các cháu học sinh được nghỉ học vui chơi khắp quảng trường, chiều còn có tiếng đàn guitar ở Quán Nước Quân Dân!"
	elif period_now == "evening" or period_now == "night":
		tidbit = "Tối nay biển lặng, hoa Bàng Vuông bung nở thơm dịu và đèn Hải Đăng Trường Sa quét sáng rõ cả vùng biển quanh đảo!"
	elif period_now == "sunset":
		tidbit = "Hoàng hôn hôm nay nhuộm vàng cả Quân Cảng, ngoài sân bóng chuyền khu Tây anh em quân dân đang cổ vũ rất sôi nổi!"
	else:
		tidbit = "Hôm nay đảo Trường Sa Lớn bình yên lắm, tàu HQ-179, CSB 8002, CSB 8005 và tàu cá ngư dân trong Âu Tàu đều vận hành nhịp nhàng!"

	if faction_group == "commander_family":
		var prefix_f: String = "Anh Quốc Thông ơi, " if npc_id == "fam_wife" else "Bố ơi, "
		if not tidbit.begins_with("Anh Quốc Thông ơi") and not tidbit.begins_with("Bố ơi"):
			tidbit = prefix_f + tidbit.substr(0, 1).to_lower() + tidbit.substr(1)
	elif is_child:
		if not tidbit.begins_with("Chú Thủ trưởng ơi") and not tidbit.begins_with("Chú ơi"):
			tidbit = "Chú Thủ trưởng ơi, " + tidbit.substr(0, 1).to_lower() + tidbit.substr(1)
	elif body_type == "monk_elder":
		if not tidbit.begins_with("A Di Đà Phật"):
			tidbit = "A Di Đà Phật, " + tidbit.substr(0, 1).to_lower() + tidbit.substr(1)
	var fb_rap_delta: float = 0.0
	if sm != null and (ticks_s - _last_news_rapport_t) >= RAPPORT_COOLDOWN_SEC:
		_last_news_rapport_t = ticks_s
		sm.add_commander_rapport(npc_id, 2.0)
		fb_rap_delta = 2.0
	show_speech_bubble(tidbit, 5.0)
	return {
		"speech": tidbit,
		"source_badge": "Tin sinh hoạt đảo",
		"rapport_delta": fb_rap_delta,
		"has_news": false,
	}


func interact_with_commander(player_pos: Vector3) -> String:
	if get_reflex_priority() < 90:
		clear_brain_reflex()
	_last_inbox_meeting_result.clear()
	var ticks_s: float = float(Time.get_ticks_msec()) * 0.001
	last_player_greet_t = ticks_s
	var sm: _SOCIAL_MEMORY = _get_social_memory()
	var dir := player_pos - global_position
	_reaction_yaw = atan2(-dir.x, -dir.z)

	# V15.0.0 Direct 3D NPC Meeting for Command Inbox Dossiers ("awaiting_meeting" -> 2x Rapport + salute/handshake!)
	var dl: Node = get_node_or_null("/root/DailyLifeDirector")
	if dl != null and dl.has_method("try_complete_npc_meeting_for_inbox"):
		var rap_before: float = sm.get_commander_rapport(npc_id) if sm != null else -1.0
		var meet_v: Variant = dl.call("try_complete_npc_meeting_for_inbox", npc_id)
		if meet_v is Dictionary and not (meet_v as Dictionary).is_empty():
			var meet_res: Dictionary = meet_v as Dictionary
			if bool(meet_res.get("completed", meet_res.get("ok", false))):
				_last_inbox_meeting_result = meet_res
				if sm != null:
					var rap_after: float = sm.get_commander_rapport(npc_id)
					var rap_bonus: float = float(meet_res.get("rapport_bonus", 7.0))
					if rap_bonus > 0.0 and rap_before >= 0.0 and rap_before < 99.9 and (rap_after - rap_before) < 0.01:
						sm.add_commander_rapport(npc_id, rap_bonus)
					mood_energy = clampf(sm.get_mood_energy(npc_id) + 0.14, 0.15, 1.0)
					sm.set_mood_energy(npc_id, mood_energy)
				else:
					mood_energy = clampf(mood_energy + 0.14, 0.15, 1.0)
				var base_meet_anim: String = _indoor_slot_activity if (_staged_indoors and not _indoor_slot_activity.is_empty()) else goal_activity
				if _is_bed_lying_pose(base_meet_anim):
					_reaction_anim = "bed_handshake"
				elif _current_slot_is_seated:
					_reaction_anim = "sit_handshake"
				elif is_military:
					_reaction_anim = "salute"
				elif npc_id == "fam_wife":
					_reaction_anim = "wife_greet_warm"
				else:
					_reaction_anim = "handshake_giver"
				_reaction_timer = 4.6
				_update_face_expression(0.016, _reaction_anim, true, 0.0)
				var meet_line: String = str(meet_res.get("dialogue", "")).strip_edges()
				if meet_line.is_empty():
					meet_line = "Báo cáo Thủ Trưởng, chúng tôi đã nắm rõ chỉ đạo trực tiếp và sẽ triển khai ngay!"
				show_speech_bubble(meet_line, 6.0)
				return meet_line

	if sm != null:
		mood_energy = clampf(sm.get_mood_energy(npc_id), 0.15, 1.0)
		if (ticks_s - _last_interact_rapport_t) >= RAPPORT_COOLDOWN_SEC:
			_last_interact_rapport_t = ticks_s
			sm.add_commander_rapport(npc_id, 3.0)
	_reaction_anim = "salute" if is_military else ("wife_greet_warm" if npc_id == "fam_wife" else "wave")
	_reaction_timer = 4.2
	_update_face_expression(0.016, _reaction_anim, true, 0.0)
	var line := _pick_contextual_dialogue()
	show_speech_bubble(line, 5.5)
	return line


func _build_holiday_birthday_prefix() -> String:
	if GameState == null or not GameState.has_method("get_holiday_for_day"):
		return ""
	var hol_v: Variant = GameState.call("get_holiday_for_day")
	if not (hol_v is Dictionary) or (hol_v as Dictionary).is_empty():
		return ""
	var hol: Dictionary = hol_v as Dictionary
	var hid: String = str(hol.get("id", "")).strip_edges()
	var h_npc: String = str(hol.get("npc_id", "")).strip_edges()
	var is_major: bool = bool(hol.get("is_major", false)) or hid.begins_with("tet_")
	var is_teacher: bool = (npc_id == "sch_teacher" or npc_id == "sch_teacher_2")
	var is_monk: bool = (body_type == "monk_elder")
	var is_island_kid: bool = (is_child and faction_group != "commander_family")
	var is_teen_stu: bool = (is_student and not is_child and not is_teacher and faction_group != "commander_family")

	# 1. THIS NPC's own birthday or family anniversary!
	if not h_npc.is_empty() and h_npc == npc_id:
		if npc_id == "fam_daughter":
			return "Bố ơi! Hôm nay sinh nhật con gái Minh Anh đấy ạ, tối nay cả nhà mình cùng thổi nến cắt bánh kem bố nhé!"
		if npc_id == "fam_son":
			return "Bố ơi! Hôm nay sinh nhật con trai Quốc Minh ạ, con hứa tuổi mới sẽ học giỏi và rèn luyện thật khỏe!"
		if npc_id == "fam_wife":
			if hid == "wedding_anniversary":
				return "Anh Quốc Thông ơi, hôm nay là kỷ niệm ngày cưới của vợ chồng mình đấy! Cảm ơn anh luôn thương yêu em và hai con nơi đảo xa!"
			return "Anh Quốc Thông nhớ sinh nhật em hôm nay làm em vui quá! Tối nay cả nhà mình cắt bánh kem và uống trà sen anh nhé!"
		if npc_id == "sch_teacher":
			return "Cảm ơn Thủ Trưởng Quốc Thông đã chúc mừng sinh nhật tôi hôm nay ạ! Các em nhỏ và bé Minh Anh vừa tặng hoa giấy làm tôi xúc động quá!"
		if is_military:
			return "Báo cáo Thủ Trưởng! Cảm ơn Thủ Trưởng đã nhớ ngày sinh nhật của tôi hôm nay - đây là nguồn động viên rất lớn cho đơn vị!"
		return "Cảm ơn Thủ Trưởng đã chúc mừng sinh nhật tôi hôm nay, thật ấm tình quân dân nơi đảo xa!"

	# 2. Commander family reacting to another family member's birthday / anniversary
	if faction_group == "commander_family" and (hid == "bday_minh_anh" or hid == "bday_quoc_minh" or hid == "bday_phuong_anh" or hid == "wedding_anniversary"):
		var h_short: String = str(hol.get("short_title", hol.get("title", "ngày vui gia đình")))
		if npc_id == "fam_wife":
			return "Anh Quốc Thông ơi, hôm nay là %s của nhà mình đấy, tối nay anh về sớm thổi nến cùng cả nhà nhé!" % h_short
		return "Bố ơi! Hôm nay là %s của nhà mình, tối nay bố về sớm ăn bánh kem với mẹ và hai con nhé!" % h_short

	if not is_major:
		return ""

	# 3. Major Island & National Holidays (strictly preserving Vietnamese pronouns for kids, family, teachers & monk!)
	match hid:
		"tet_day_1", "tet_day_2", "tet_day_3":
			if npc_id == "fam_wife":
				return "Chúc mừng năm mới anh Quốc Thông! Một mùa Xuân Trường Sa thật bình yên và ấm áp bên gia đình mình!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Chúc mừng năm mới bố Quốc Thông ạ! Con chúc bố luôn mạnh khỏe và vui vẻ bên mẹ con mình!"
			if is_island_kid:
				return "Cháu chúc chú Thủ Trưởng năm mới mạnh khỏe, vui vẻ và thật nhiều may mắn ạ!"
			if is_monk:
				return "A Di Đà Phật! Đầu Xuân năm mới, nhà chùa chúc Thủ Trưởng và quân dân Trường Sa vạn sự an khang!"
			if is_teacher:
				return "Chúc mừng năm mới Thủ Trưởng Quốc Thông! Thầy cô và học sinh nhà trường chúc Thủ Trưởng cùng gia đình Xuân mới bình an!"
			if is_teen_stu:
				return "Em chúc mừng năm mới Thủ Trưởng ạ! Xuân trên đảo Trường Sa năm nay rực rỡ và ấm áp quá!"
			if is_military:
				return "Chúc mừng năm mới Thủ Trưởng! Toàn đơn vị đón Xuân mới vui tươi, an toàn và sẵn sàng chiến đấu cao!"
			return "Chúc mừng năm mới Thủ Trưởng Quốc Thông! Bà con thị trấn đón Tết Trường Sa ấm cúng và phấn khởi lắm ạ!"
		"navy_day":
			if npc_id == "fam_wife":
				return "Chúc mừng Ngày Thành lập Hải quân 07/05 anh Quốc Thông nhé! Em và hai con luôn tự hào về anh!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Chúc mừng Ngày Hải quân 07/05 của bố Quốc Thông ạ! Con tự hào về bố và các chú bộ đội lắm!"
			if is_island_kid:
				return "Cháu chúc mừng Ngày Hải quân 07/05 chú Thủ Trưởng và các chú bộ đội đảo mình ạ!"
			if is_monk:
				return "A Di Đà Phật! Kỷ niệm Ngày Hải quân 07/05, cầu chúc các chiến sĩ vững tay súng bảo vệ biển trời Tổ quốc!"
			if is_teacher:
				return "Chúc mừng Ngày Thành lập Hải quân Nhân dân Việt Nam 07/05 Thủ Trưởng Quốc Thông! Nhà trường hôm nay tổ chức kể chuyện truyền thống cho các em!"
			if is_teen_stu:
				return "Em chúc mừng Ngày Hải quân 07/05 Thủ Trưởng ạ! Cờ hội hôm nay bay rực rỡ khắp quảng trường!"
			if is_military:
				return "Chúc mừng Ngày truyền thống Hải quân Nhân dân Việt Nam 07/05 Thủ Trưởng! Khí thế thi đua toàn đảo đang lên rất cao!"
			return "Chúc mừng Ngày Hải quân 07/05 Thủ Trưởng Quốc Thông! Bà con thị trấn treo cờ rực rỡ mừng ngày lễ lớn!"
		"national_day":
			if npc_id == "fam_wife":
				return "Mừng Quốc khánh 02/09 anh Quốc Thông ơi! Tối nay cả nhà mình cùng xem pháo hoa trên bầu trời Trường Sa nhé!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Bố ơi, mừng Quốc khánh 02/09! Tối nay bố cho con xem pháo hoa rực rỡ trên quảng trường bố nhé!"
			if is_island_kid:
				return "Chú Thủ Trưởng ơi, hôm nay Quốc khánh 02/09 cờ đỏ sao vàng đẹp quá, tối cháu háo hức chờ xem pháo hoa ạ!"
			if is_monk:
				return "A Di Đà Phật! Kính mừng Quốc khánh 02/09, nguyện cầu đất nước thái bình và biển đảo trường tồn!"
			if is_teacher:
				return "Kính chúc Thủ Trưởng ngày Quốc khánh 02/09 trang trọng và ý nghĩa! Cờ hoa khắp đảo hôm nay đẹp quá!"
			if is_teen_stu:
				return "Em chào Thủ Trưởng nhân ngày Quốc khánh 02/09 ạ! Tối nay chúng em háo hức đón xem pháo hoa lắm!"
			if is_military:
				return "Chúc mừng Quốc khánh 02/09 Thủ Trưởng! Toàn đảo rực rỡ cờ đỏ sao vàng, trực chiến nghiêm và tinh thần phấn khởi!"
			return "Chúc mừng Quốc khánh 02/09 Thủ Trưởng! Bà con ai cũng háo hức chờ màn pháo hoa tối nay trên đảo!"
		"mid_autumn_festival":
			if npc_id == "fam_wife":
				return "Anh Quốc Thông ơi, Trung Thu trăng rằm trên đảo sáng trong quá, đèn lồng thắp sáng rực rỡ cả thị trấn!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Bố ơi! Tết Trung Thu hôm nay đèn lồng đẹp quá, tối nay bố rước đèn phá cỗ cùng mẹ con mình nhé!"
			if is_island_kid:
				return "Chú Thủ Trưởng ơi! Hôm nay Tết Trung Thu cháu được rước đèn lồng ông sao và phá cỗ vui quá trời ạ!"
			if is_monk:
				return "A Di Đà Phật! Đêm hội Trăng Rằm Trung Thu an lành, tiếng cười trẻ thơ vang vọng khắp đảo thật hoan hỷ!"
			if is_teacher:
				return "Chúc Thủ Trưởng Đêm Hội Trăng Rằm Trung Thu ấm áp! Các em học sinh hôm nay chuẩn bị đèn lồng rất đẹp ạ!"
			if is_teen_stu:
				return "Em chúc Thủ Trưởng Trung Thu vui vẻ ạ! Đèn lồng đỏ vàng tối nay lung linh khắp đảo!"
			if is_military:
				return "Chúc Thủ Trưởng và gia đình Đêm Hội Trung Thu đầm ấm! Anh em đơn vị cũng đã trang trí đèn lồng cho các cháu nhỏ!"
			return "Chúc Thủ Trưởng và gia đình Tết Trung Thu đoàn viên ấm áp! Đèn lồng đêm nay thắp sáng cả khu dân cư!"
		"vietnamese_teachers_day":
			if npc_id == "sch_teacher_2":
				return "Cảm ơn Thủ Trưởng Quốc Thông nhân Ngày Nhà giáo Việt Nam 20/11! Em Quốc Minh và các em THCS hôm nay gửi lời chúc làm thầy trò rất xúc động ạ!"
			if npc_id == "sch_teacher":
				return "Cảm ơn Thủ Trưởng Quốc Thông nhân Ngày Nhà giáo 20/11! Bé Minh Anh và các em Tiểu học tặng hoa làm tôi hạnh phúc lắm ạ!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Bố ơi, hôm nay Ngày Nhà giáo 20/11, con vừa chúc mừng cô Thư và thầy Quân ở trường đấy ạ!"
			if is_island_kid:
				return "Chú Thủ Trưởng ơi, hôm nay 20/11 cháu vừa tặng hoa chúc mừng cô giáo Thư và thầy Quân ạ!"
			if is_monk:
				return "A Di Đà Phật! Kỷ niệm Ngày Nhà giáo 20/11, thật trân quý tấm lòng các thầy cô gieo chữ nơi đảo xa!"
			if is_military:
				return "Chào Thủ Trưởng nhân ngày 20/11! Đơn vị đã gửi bó hoa tươi chúc mừng các thầy cô Trường Tiểu - Trung Học Trường Sa!"
			return "Chào Thủ Trưởng ngày 20/11! Bà con thị trấn hôm nay đến thăm và tri ân cô Thư, thầy Quân rất ấm tình!"
		"vpa_founding_day":
			if npc_id == "fam_wife":
				return "Chúc mừng Ngày Thành lập Quân đội 22/12 anh Quốc Thông nhé! Tự hào lắm người lính Trường Sa!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Chúc mừng Ngày Quân đội 22/12 của bố Quốc Thông ạ!"
			if is_island_kid:
				return "Cháu chúc mừng Ngày Quân đội 22/12 chú Thủ Trưởng và các chú bộ đội ạ!"
			if is_monk:
				return "A Di Đà Phật! Mừng Ngày Thành lập QĐNDVN 22/12, chúc toàn quân vững chí bền lòng!"
			if is_military:
				return "Chúc mừng Ngày Thành lập Quân đội Nhân dân Việt Nam 22/12 Thủ Trưởng! Tinh thần quân dân trên đảo vô cùng sôi nổi!"
			return "Chúc mừng Ngày Quân đội 22/12 Thủ Trưởng Quốc Thông! Bà con thị trấn luôn sát cánh cùng các chiến sĩ!"
		"childrens_day":
			if npc_id == "fam_wife":
				return "Anh Quốc Thông ơi, hôm nay Quốc tế Thiếu nhi 01/06 hai con vui lắm, tối nay cả nhà tổ chức liên hoan nhỏ nhé!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Bố ơi! Hôm nay Quốc tế Thiếu nhi 01/06 vui quá, con cảm ơn bố mẹ luôn thương yêu con!"
			if is_island_kid:
				return "Chú Thủ Trưởng ơi, hôm nay mùng 1 tháng 6 cháu vui quá, được chơi trò chơi và nhận quà đất liền ạ!"
			if is_teacher:
				return "Chào Thủ Trưởng ngày Quốc tế Thiếu nhi 01/06! Hôm nay các em học sinh trên đảo vui như ngày hội ạ!"
			if is_military:
				return "Chào Thủ Trưởng nhân ngày Quốc tế Thiếu nhi 01/06! Anh em đã chuẩn bị nhiều phần quà tặng các cháu nhỏ trên đảo!"
			return "Chào Thủ Trưởng ngày 01/06! Không khí vui tươi của các cháu nhỏ làm cả đảo rộn ràng hẳn lên!"
		"vietnamese_womens_day":
			if npc_id == "fam_wife":
				return "Cảm ơn anh Quốc Thông nhân ngày Phụ nữ Việt Nam 20/10 nhé! Ở Trường Sa có anh và hai con là món quà lớn nhất của em!"
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Bố ơi, hôm nay 20/10 con vừa chúc mừng mẹ Phương Anh và cô giáo Thư đấy ạ!"
			if is_island_kid:
				return "Chú Thủ Trưởng ơi, hôm nay 20/10 cháu vừa vẽ thiệp tặng mẹ và cô giáo Thư ạ!"
			if is_teacher:
				return "Cảm ơn Thủ Trưởng nhân ngày Phụ nữ Việt Nam 20/10! Hôm nay không khí trên đảo thật ấm áp ạ!"
			if is_military:
				return "Chào Thủ Trưởng nhân ngày 20/10! Đơn vị đã gửi lời chúc tốt đẹp tới chị Phương Anh, các nữ quân y và chị em trên đảo!"
			return "Chào Thủ Trưởng ngày 20/10! Chị em phụ nữ thị trấn hôm nay vui tươi và phấn khởi lắm ạ!"
		"ho_chi_minh_birthday", "war_invalids_martyrs_day":
			var h_title_n: String = str(hol.get("short_title", hol.get("title", "ngày lễ trọng đại")))
			if npc_id == "fam_wife":
				return "Anh Quốc Thông ơi, hôm nay %s, không khí toàn đảo thật trang nghiêm và đầy tự hào anh ạ!" % h_title_n
			if npc_id == "fam_son" or npc_id == "fam_daughter":
				return "Bố ơi, hôm nay %s, ở trường con cùng các bạn nghe kể chuyện về biển đảo trang nghiêm lắm ạ!" % h_title_n
			if is_island_kid:
				return "Cháu chào chú Thủ Trưởng ạ! Hôm nay %s, cháu cùng các bạn học tập thật chăm ngoan ạ!" % h_title_n
			if is_monk:
				return "A Di Đà Phật! Hôm nay %s, nhà chùa đã thắp hương cầu nguyện bình an và tưởng nhớ công ơn các bậc tiền nhân!" % h_title_n
			if is_military:
				return "Báo cáo Thủ Trưởng! Nhân dịp %s, toàn đơn vị duy trì nghiêm kỷ luật và dâng hương tưởng niệm trang trọng!" % h_title_n
			return "Chào Thủ Trưởng nhân dịp %s! Quân dân toàn đảo hôm nay đều hướng lòng thành kính và thi đua công tác tốt!" % h_title_n
		_:
			return ""


func get_dialogue_data(player_pos: Vector3) -> Dictionary:
	var line := interact_with_commander(player_pos)
	var had_inbox_meeting: bool = not _last_inbox_meeting_result.is_empty()
	if not had_inbox_meeting:
		var hol_prefix: String = _build_holiday_birthday_prefix()
		if not hol_prefix.is_empty() and not line.begins_with(hol_prefix):
			line = hol_prefix + " " + line
			show_speech_bubble(line, 5.8)
	return {
		"npc": self,
		"name": display_name,
		"role": role_title,
		"speech": line,
		"is_military": is_military,
		"can_boost": (_encouraged_day != GameState.day_count),
		"inbox_meeting_completed": had_inbox_meeting,
		"inbox_meeting": _last_inbox_meeting_result,
	}


func respond_encourage() -> Dictionary:
	_reaction_anim = "salute" if is_military else ("wife_greet_warm" if npc_id == "fam_wife" else "wave")
	_reaction_timer = 3.6
	var awarded: bool = false
	var merit_awarded: bool = false
	var sm: _SOCIAL_MEMORY = _get_social_memory()
	if _encouraged_day != GameState.day_count:
		_encouraged_day = GameState.day_count
		GameState.add_prestige(1.0)
		GameState.add_morale(2.0)
		awarded = true
		mood_energy = clampf(mood_energy + 0.25, 0.15, 1.0)
		if sm != null:
			sm.add_commander_rapport(npc_id, 8.0)
			sm.set_mood_energy(npc_id, mood_energy)
		if is_military and IslandCommandManager != null and IslandCommandManager.has_method("record_soldier_merit"):
			IslandCommandManager.call("record_soldier_merit", npc_id, 12, "Thủ trưởng thăm hỏi động viên")
			merit_awarded = true
	else:
		mood_energy = clampf(mood_energy + 0.08, 0.15, 1.0)
		if sm != null:
			sm.set_mood_energy(npc_id, mood_energy)

	var rap_val: float = sm.get_commander_rapport(npc_id) if sm != null else _get_default_rapport_fallback()
	var rap_tier: int = _SOCIAL_DATA.get_rapport_tier_index(rap_val)
	var enc_group: String = "monk" if body_type == "monk_elder" else faction_group
	var enc_seed: int = _rng_seed + (GameState.day_count if GameState != null else 1) * 7 + _dialogue_cursor
	var reply: String = _SOCIAL_DATA.pick_encourage_reply(enc_group, rap_tier, enc_seed, display_name)
	if npc_id == "fam_son" or npc_id == "fam_daughter":
		reply = reply.replace("Anh Quốc Thông", "Bố Quốc Thông")
		reply = reply.replace("cùng vợ con", "cùng cả nhà mình")
		reply = reply.replace("Hai con lúc nào cũng nhắc bố và tự hào kể về bố với các bạn đấy.", "Con lúc nào cũng tự hào kể về bố với các bạn ở trường đấy!")
		reply = reply.replace("về anh!", "về bố!")
		reply = reply.replace("anh hỏi thăm", "bố hỏi thăm")
		reply = reply.replace("Có anh ở bên", "Có bố ở bên")
		reply = reply.replace("Cảm ơn anh", "Con cảm ơn bố")
		reply = reply.replace("cùng anh!", "cùng bố!")

	_update_face_expression(0.016, _reaction_anim, true, 0.0)
	show_speech_bubble(reply, 4.8)
	var toast_txt: String = "[QUÂN DÂN] %s mỉm cười chào Thủ Trưởng!" % display_name
	if awarded:
		if merit_awarded:
			toast_txt = "[QUÂN DÂN] +1 Uy tín | +2 Tinh thần | +12 Thành tích | +8 Thân tình - %s phấn khởi cảm ơn Thủ Trưởng!" % display_name
		else:
			toast_txt = "[QUÂN DÂN] +1 Uy tín | +2 Tinh thần | +8 Thân tình - %s phấn khởi cảm ơn Thủ Trưởng!" % display_name
	return {
		"reply": reply,
		"awarded": awarded,
		"toast": toast_txt,
	}


func respond_area_report() -> String:
	_reaction_anim = "patrol_talk"
	_reaction_timer = 4.2
	var hr_str := GameState.get_time_string()
	var w_vi := "Biển êm, tầm nhìn tốt" if GameState.weather == "calm" else ("Mưa biển rải rác" if GameState.weather == "rain" else "Gió giông mạnh cấp 7-8")
	var rep := area_report
	if rep.is_empty():
		match faction_group:
			"hq179":
				rep = "Báo cáo lúc %s: Kỳ hạm HQ-179 Đinh Tiên Hoàng ổn định 100%%, tổ hợp Poliment AESA, 48 ống VLS & trực thăng Ka-27PL sẵn sàng chiến đấu!" % hr_str
			"coast_guard":
				rep = "Báo cáo lúc %s: Biên đội Cảnh sát biển CSB 8002 & CSB 8005 duy trì trực thực thi pháp luật và tìm kiếm cứu nạn 24/7 (%s)!" % [hr_str, w_vi]
			"sub_crew":
				rep = "Báo cáo lúc %s: Tàu ngầm Kilo 636 HQ-182 Hà Nội ổn định 100%%, 2 máy phát Diesel-Điện & giàn ắc quy 98.4%%, 6 ống phóng 533mm & tên lửa Klub-S sẵn sàng chiến đấu!" % hr_str
			"marine":
				rep = "Báo cáo lúc %s: Trận địa Lữ đoàn HQĐB 147 bảo đảm 100%% quân số trực, tổ hợp S-400 & Bastion-P sẵn sàng chiến đấu!" % hr_str
			"radar":
				rep = "Báo cáo lúc %s: Trạm Radar 11 bắt mục tiêu ổn định bán kính 300km, vùng biển Trường Sa hoàn toàn yên bình (%s)." % [hr_str, w_vi]
			"medical":
				rep = "Báo cáo lúc %s: Bệnh Viện Quân Dân Y Trường Sa đủ cơ số thuốc men, sẵn sàng cấp cứu SAR và chăm sóc sức khỏe quân dân!" % hr_str
			"commander_family":
				if npc_id == "fam_wife":
					rep = "Anh Quốc Thông yên tâm công tác nhé (%s): Cả nhà mình đều khỏe, Quốc Minh và Minh Anh ngoan ngoãn lắm, cơm canh nóng hổi luôn sẵn sàng chờ anh về!" % hr_str
				elif npc_id == "fam_son":
					rep = "Báo cáo bố Quốc Thông lúc %s: Con học xong bài lớp 7 rồi, chiều nay bố rảnh nhớ ra sân bóng chuyền cổ vũ con với các chú Lữ đoàn 147 nhé bố ơi!" % hr_str
				else:
					rep = "Báo cáo bố ơi lúc %s: Con làm xong bài Tập đọc rồi, con với mẹ luôn chờ bố về ăn cơm tối ạ!" % hr_str
			"school":
				rep = "Báo cáo lúc %s: Trường Tiểu - Trung Học Trường Sa duy trì sỹ số 100%%, cả khối Tiểu học và THCS học tập sôi nổi, ngoan ngoãn!" % hr_str
			"fisherman":
				rep = "Báo cáo Thủ Trưởng lúc %s: Âu tàu Trường Sa đón tàu cá tránh gió an toàn, nước ngọt và đá lạnh đầy đủ (%s)." % [hr_str, w_vi]
			"aviation":
				rep = "Báo cáo lúc %s: Đường băng 09/27 sạch thoáng, trực thăng EC-225 và máy bay CASA-212 đạt chuẩn kỹ thuật bay (%s)." % [hr_str, w_vi]
			"cultural":
				rep = "Báo cáo lúc %s: Khu vực Chùa Trường Sa Lớn & Nhà Văn Hóa khang trang, quân dân phấn khởi chuẩn bị giao lưu tối nay!" % hr_str
			"market_vendor":
				rep = "Báo cáo Thủ Trưởng lúc %s: Chợ Thị Trấn Trường Sa sáng chiều nhộn nhịp, hải sản Âu Tàu, rau xanh vườn đảo và nhu yếu phẩm đất liền luôn đầy đủ (%s)!" % [hr_str, w_vi]
			"oil_gas":
				var ogm_rep := get_node_or_null("/root/OilGasManager")
				if ogm_rep != null and ogm_rep.has_method("get_snapshot"):
					var og_s: Dictionary = ogm_rep.call("get_snapshot") as Dictionary
					var og_bopd := roundi(float(og_s.get("daily_bopd_total", 0.0)))
					var og_fso := float(og_s.get("fso_cargo_pct", 0.0))
					var og_on := int(og_s.get("online_wells", 0))
					rep = "Báo cáo Thủ Trưởng lúc %s: Giàn ĐẠI HÙNG-TS đang khai thác %d/6 giếng đạt %d BOPD, kho nổi FSO Trường Sa-01 đạt %.1f%% (%s)!" % [hr_str, og_on, og_bopd, og_fso, w_vi]
				else:
					rep = "Báo cáo Thủ Trưởng lúc %s: Chi nhánh Dầu khí Biển Đông duy trì trực SCADA 24/7 kết nối trực tiếp giàn ĐẠI HÙNG-TS (%s)!" % [hr_str, w_vi]
			_:
				rep = "Báo cáo Thủ Trưởng lúc %s: Khu vực dân cư & điện mặt trời, nước ngọt RO hoạt động thông suốt (%s)!" % [hr_str, w_vi]
	else:
		rep = "[%s · %s] %s" % [hr_str, w_vi, rep]
	show_speech_bubble(rep, 5.4)
	return rep


func _pick_episodic_memory_line(tag: String) -> String:
	var is_monk := (body_type == "monk_elder")
	var is_kid := is_child or (body_type == "child")
	match tag:
		"c295_arrival":
			if is_kid:
				return "Chú Thủ Trưởng ơi! Máy bay C-295M 8901 vừa hạ cánh mang nhiều sách vở và quà đất liền lắm ạ!"
			if is_monk:
				return "A Di Đà Phật! Chuyến bay C-295M từ đất liền vừa đáp an toàn, thật ấm tình hậu phương gửi ra đảo!"
			if is_military:
				return "Báo cáo Thủ Trưởng! Máy bay vận tải C-295M 8901 vừa tiếp đất chuẩn xác trên đường băng 09/27, hàng tiếp tế đã vào Stand 1!"
			return "Vui quá Thủ Trưởng ơi! Máy bay C-295M 8901 vừa hạ cánh chở thư từ và quà đất liền ra cho quân dân đảo!"
		"missile_launch":
			if is_kid:
				return "Oa chú Thủ Trưởng ơi! Lúc nãy cháu nhìn thấy tên lửa bay vút lên trời sáng rực, oai phong quá trời luôn!"
			if is_monk:
				return "A Di Đà Phật! Uy lực tên lửa bảo vệ biển trời Trường Sa thật vững vàng, lòng dân thêm an yên!"
			if is_military:
				return "Báo cáo Thủ Trưởng! Quả đạn tên lửa vừa rời bệ chuẩn xác tuyệt đối — tinh thần bộ đội phòng không và bờ biển lên rất cao!"
			return "Lúc nãy nghe tiếng tên lửa phóng vút lên mây mà bà con ai cũng vỗ tay tự hào, đảo mình vững như bàn thạch Thủ Trưởng ạ!"
		"rainbow":
			if is_kid:
				return "Chú Thủ Trưởng có thấy cầu vồng bảy sắc khổng lồ vừa bắc ngang đảo mình không ạ? Đẹp như tranh vẽ luôn!"
			if is_monk:
				return "A Di Đà Phật! Sau cơn mưa giông, cầu vồng hiện lên rực rỡ trên biển Trường Sa là điềm lành quốc thái dân an!"
			if is_military:
				return "Báo cáo Thủ Trưởng! Sau bão trời quang, cầu vồng bắc ngang Trường Sa rực rỡ quá — toàn đảo vượt bão an toàn 100%!"
			return "Bão vừa tan đã thấy cầu vồng bảy sắc rực trời, bà con ai cũng ra sân ngắm mà lòng nhẹ nhõm quá Thủ Trưởng ơi!"
		"storm":
			if is_kid:
				return "Lúc nãy gió bão thổi ù ù sợ lắm chú Thủ Trưởng ơi, nhưng cháu chạy ngay vào dưới mái hiên trú an toàn rồi ạ!"
			if is_monk:
				return "A Di Đà Phật! Gió bão Trường Sa dữ dội thật, thầy luôn niệm kinh cầu bình an cho các chiến sĩ bám chốt ngoài trời!"
			if is_military:
				return "Báo cáo Thủ Trưởng! Cơn bão vừa rồi gió giật mạnh nhưng đơn vị đã chằng chống vũ khí, doanh trại và bám trụ an toàn tuyệt đối!"
			return "Cơn bão gió vừa rồi lớn quá Thủ Trưởng ạ, may nhờ có mái hiên kiên cố và bộ đội hỗ trợ chằng chống nên nhà cửa yên ổn hết!"
		"photo_taken":
			if is_kid:
				return "Cháu cảm ơn chú Thủ Trưởng vừa chụp tặng cháu tấm ảnh kỷ niệm đẹp quá ạ! Cháu cười tươi nhất đảo luôn!"
			if is_monk:
				return "A Di Đà Phật! Cảm ơn Thủ Trưởng lưu lại bức hình thanh tịnh nơi Trường Sa Lớn làm kỷ niệm quý báu!"
			if is_military:
				return "Cảm ơn Thủ Trưởng vừa chụp tấm ảnh kỷ niệm rất oai nghiêm cùng anh em đơn vị — thật tự hào người lính Trường Sa!"
			return "Cảm ơn Thủ Trưởng vừa chụp hình kỷ niệm với bà con nhé! Tấm ảnh Trường Sa xanh mát này quý lắm ạ!"
		"combat_alert":
			if is_kid:
				return "Lúc nãy nghe còi báo động chiến đấu cháu ngoan ngoãn vào nơi trú ẩn ngay, các chú bộ đội bảo vệ đảo giỏi quá ạ!"
			if is_monk:
				return "A Di Đà Phật! Thấy các chiến sĩ cơ động thần tốc khi có báo động, bà con trên đảo càng thêm vững tâm tin tưởng!"
			if is_military:
				return "Báo cáo Thủ Trưởng! Toàn đơn vị vừa cơ động vào vị trí chiến đấu thần tốc theo lệnh báo động, sẵn sàng chiến đấu 100%!"
			return "Nghe còi báo động chiến đấu là bà con vào ngay khu trú ẩn an toàn — thấy bộ đội phản ứng nhanh thế này dân yên tâm lắm!"
		"volleyball":
			if is_kid:
				return "Chú Thủ Trưởng ơi! Trận bóng chuyền 3v3 chiều nay các chú bộ đội đập bóng nhảy cao siêu đỉnh, cháu cổ vũ khản cả giọng!"
			if is_monk:
				return "A Di Đà Phật! Tiếng reo hò trên sân bóng chuyền ven biển thật vui tươi, tình quân dân trên đảo ngày càng gắn bó!"
			if is_military:
				return "Báo cáo Thủ Trưởng! Trận bóng chuyền 3v3 ven biển sôi nổi quá, anh em rèn thể lực xong tinh thần càng thêm sung mãn!"
			return "Chiều nay sân bóng chuyền ven biển đông vui như hội Thủ Trưởng ơi, quân dân cổ vũ rộn ràng cả một góc đảo!"
	return ""


func _pick_commander_family_dialogue(hr: float, weather: String) -> String:
	var p := global_position
	var near_market := Vector2(p.x + 83.0, p.z + 179.0).length_squared() < 26.0 * 26.0
	var near_vball := Vector2(p.x + 240.0, p.z + 203.0).length_squared() < 32.0 * 32.0
	var near_canteen := Vector2(p.x + 218.5, p.z + 198.0).length_squared() < 24.0 * 24.0
	var near_clinic := Vector2(p.x + 134.8, p.z + 168.0).length_squared() < 24.0 * 24.0

	if npc_id == "fam_wife":
		if weather == "storm" or weather == "rain":
			return "Anh ơi ngoài trời mưa gió rồi, anh Quốc Thông mặc áo mưa cẩn thận giữ gìn sức khỏe nhé!"
		if _staged_indoors and goal_building_id == "commander_home":
			if _indoor_current_slot_name == "cook" or (hr >= 5.5 and hr < 6.85) or (hr >= 11.25 and hr < 13.25) or (hr >= 17.75 and hr < 19.5):
				return "Anh Quốc Thông về đúng lúc lắm! Em nấu xong canh chua cá mú với rau vườn đảo nóng hổi rồi, cả nhà mình ăn cơm nhé!"
			if hr >= 19.5 and hr < 21.75:
				return "Anh Quốc Thông ngồi cạnh em và hai con xem thời sự VTV1 nhé, cún Vàng cũng cuộn tròn dưới thảm rồi!"
			if hr >= 21.75 or hr < 5.5:
				return "Khuya rồi anh ơi, anh Quốc Thông đi nghỉ sớm mai còn ra kiểm tra các đơn vị nhé!"
			return "Anh Quốc Thông ơi, nhà mình lúc nào cũng gọn gàng ấm cúng chờ anh đi công tác về!"
		if _staged_indoors and goal_building_id == "library_hall":
			return "Anh Quốc Thông cũng ghé Nhà Văn Hóa nghe đàn guitar cùng mẹ con em à? Không khí ấm áp quá anh ơi!"
		if _staged_indoors and goal_building_id == "medical_clinic":
			return "Anh ơi em ghé thăm hỏi các y bác sĩ và bà con ở Bệnh Viện Quân Dân Y, ai cũng khen bệnh viện mình nay khang trang tận tình quá!"
		if near_market:
			return "Anh ơi em vừa chọn được mớ cá thu tươi Âu Tàu với rau xanh vườn đảo, trưa nay anh Quốc Thông nhớ về ăn cơm với mẹ con nhé!"
		if near_vball:
			return "Anh Quốc Thông ra cổ vũ con trai Quốc Minh đánh bóng chuyền cùng hai mẹ con kìa, vui quá anh ơi!"
		if near_canteen:
			return "Anh Quốc Thông ghé Quán Nước ngồi hóng gió biển với mẹ con em làm ly trà đá mát lạnh nhé!"
		if near_clinic:
			return "Anh ơi em vừa ghé hỏi thăm tình hình các bác sĩ Bệnh Viện Quân Dân Y và bà con thị trấn, mọi người đều gửi lời hỏi thăm anh Quốc Thông!"
		return "Anh Quốc Thông đi thị sát đấy à? Em vừa đi thăm hỏi bà con thị trấn, ai cũng phấn khởi lắm anh ơi!"

	if npc_id == "fam_son":
		if weather == "storm":
			return "Bố ơi gió bão to quá, con đưa em Minh Anh vào nhà an toàn cùng mẹ Phương Anh rồi bố yên tâm công tác nhé!"
		if _staged_indoors and goal_building_id == "school":
			return "Bố ơi! Con đang học lớp 7 môn Địa lý Biển Đảo của thầy Quân, thầy vừa khen con vẽ sơ đồ quần đảo Trường Sa đẹp lắm ạ!"
		if _staged_indoors and goal_building_id == "commander_home":
			if _indoor_current_slot_name == "study_son" or (hr >= 13.25 and hr < 14.5):
				return "Bố ơi, con đang làm bài tập Toán với ngắm mô hình tàu hộ vệ HQ-179 trên bàn học đây ạ!"
			if (hr >= 6.25 and hr < 6.85) or (hr >= 11.75 and hr < 13.25) or (hr >= 18.5 and hr < 19.5):
				return "Bố ơi vào bàn ăn cơm cùng mẹ Phương Anh và hai con đi ạ, hôm nay mẹ kho cá biển thơm lắm!"
			if hr >= 19.5 and hr < 21.75:
				return "Bố ơi ngồi xem Thời sự VTV1 cùng mẹ và hai con đi ạ, cún Vàng đang nằm ngoan dưới thảm kia kìa!"
			if hr >= 21.75 or hr < 5.5:
				return "Con chúc bố Quốc Thông ngủ ngon ạ, mai con dậy sớm chào cờ cùng bố nhé!"
			return "Bố ơi! Hôm nay bố có cho con ra xem các chú luyện tập trên tàu HQ-179 không bố?"
		if _staged_indoors and goal_building_id == "library_hall":
			return "Bố ơi tối nay chú Đạt đánh đàn guitar hát về Trường Sa hay quá, cả nhà mình cùng nghe nhé bố!"
		if near_vball:
			return "Bố ơi! Bố nhìn con đánh bóng chuyền với các chú Lữ đoàn 147 có oai không bố?"
		if near_canteen:
			return "Bố ơi đánh bóng xong ra Quán Nước uống trà đá với mẹ và em Minh Anh mát quá bố ơi!"
		if hr >= 6.25 and hr < 7.0:
			return "Bố ơi! Sáng nay chào cờ bên Cột Mốc Chủ Quyền cùng bố con thấy tự hào lắm ạ!"
		return "Bố ơi! Bố đi kiểm tra đơn vị về nhớ ghé chơi với con và em Minh Anh nhé!"

	# fam_daughter (Minh Anh)
	if weather == "storm":
		return "Bố ơi ngoài trời gió mạnh quá, con ngoan ngoãn ở cạnh mẹ với anh Quốc Minh rồi, bố đi làm nhớ cẩn thận nhé!"
	if _staged_indoors and goal_building_id == "school":
		return "Bố ơi! Hôm nay ở lớp Tiểu học con được điểm 10 môn Tập đọc đấy, lát về con khoe vở với bố Quốc Thông nhé!"
	if _staged_indoors and goal_building_id == "commander_home":
		if _indoor_current_slot_name == "study_daughter" or (hr >= 13.25 and hr < 14.5):
			return "Bố ơi con đang tập viết bài thơ tặng bố bên bàn học chung với anh Quốc Minh đây ạ!"
		if (hr >= 6.25 and hr < 6.85) or (hr >= 11.75 and hr < 13.25) or (hr >= 18.5 and hr < 19.5):
			return "Bố ơi con đói bụng rồi, bố ngồi vào bàn ăn cơm mẹ Phương Anh nấu cùng con đi bố!"
		if hr >= 19.5 and hr < 21.75:
			return "Bố ơi ngồi phòng khách xem TV cùng mẹ với anh Quốc Minh và cún Vàng đi bố!"
		if hr >= 21.75 or hr < 5.5:
			return "Con chúc bố ngủ ngon ạ!"
		return "Bố ơi! Nhà mình nhìn ra Quân Cảng thấy cả tàu chiến to đẹp quá bố ạ!"
	if _staged_indoors and goal_building_id == "library_hall":
		return "Bố ơi ở Nhà Văn Hóa các cô chú hát hay quá, bố ngồi cạnh con nghe nhé!"
	if near_vball:
		return "Bố ơi! Con với mẹ đang cổ vũ anh Quốc Minh đánh bóng chuyền, anh Minh chơi giỏi lắm bố ơi!"
	if near_canteen:
		return "Bố ơi ngồi Quán Nước với mẹ con thích lắm, gió biển thổi mát rượi luôn!"
	return "Bố ơi nắm tay con đi dạo hóng gió biển với mẹ Phương Anh và anh Minh nhé!"


func _pick_contextual_dialogue() -> String:
	var hr: float = GameState.time_of_day
	var weather: String = GameState.weather

	# V13.0.0 Check 4-event NPCSocialMemory FIRST for ALL 144 NPCs INCLUDING commander_family!
	var sm: _SOCIAL_MEMORY = _get_social_memory()
	var now_t: float = _get_social_now_t()
	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	if sm != null:
		var fresh_mem: Dictionary = sm.get_freshest_memory(npc_id, now_t, 720.0, true)
		if not fresh_mem.is_empty() and not bool(fresh_mem.get("spoken_to_cmd", false)):
			var mtag: String = str(fresh_mem.get("tag", ""))
			var mem_t: float = float(fresh_mem.get("time_t", -999.0))
			var already_greeted: bool = (mtag == _last_greet_mem_tag) and (absf(mem_t - _last_greet_mem_t) <= 1.0)
			if not already_greeted:
				var mem_speech: String = _format_memory_for_commander_dialogue(fresh_mem)
				if mem_speech.is_empty():
					mem_speech = _pick_episodic_memory_line(mtag)
				if not mem_speech.is_empty():
					# Reserve sm.mark_memory_spoken_to_commander() strictly for ask_island_news() so [E] HUD keeps has_island_news == true!
					_last_greet_mem_tag = mtag
					_last_greet_mem_t = mem_t
					_last_event_spoken_t = now_sec
					return mem_speech

	if not last_event_tag.is_empty() and (now_sec - last_event_t) <= 180.0 and _last_event_spoken_t < last_event_t:
		var mem_line: String = _pick_episodic_memory_line(last_event_tag)
		if not mem_line.is_empty():
			if faction_group == "commander_family":
				var fam_mem: Dictionary = {"tag": last_event_tag, "subject": "", "hop": 0, "source_hint": ""}
				var fam_fmt: String = _format_memory_for_commander_dialogue(fam_mem)
				if not fam_fmt.is_empty():
					mem_line = fam_fmt
			_last_event_spoken_t = now_sec
			return mem_line

	if faction_group == "commander_family":
		# Alternate warm time/location-aware family line with curated personal lines on repeated talks!
		var use_ctx := (_dialogue_cursor % 2 == 0) or dialogue_pool.is_empty()
		_dialogue_cursor += 1
		if use_ctx:
			return _pick_commander_family_dialogue(hr, weather)
		return dialogue_pool[(_dialogue_cursor / 2) % dialogue_pool.size()]

	if weather == "storm":
		if is_military:
			return "Báo cáo Thủ Trưởng, gió bão cấp mạnh nhưng đơn vị vẫn bám trận địa 100% quân số!"
		if body_type == "child":
			return "Chú Thủ Trưởng ơi, ngoài trời mưa gió to quá, bố mẹ dặn cháu ở trong nhà!"
		return "Thủ Trưởng đi kiểm tra nhớ cẩn thận gió lớn nhé, bà con đã chằng chống nhà cửa xong rồi!"

	if weather == "rain":
		if is_military:
			return "Báo cáo Thủ trưởng, trời đổ mưa rào nhưng ca trực và vũ khí trang bị vẫn đảm bảo khô ráo an toàn!"
		return "Mưa biển mát quá Thủ Trưởng ơi, bể nước ngọt và vườn rau xanh lại đầy nước rồi!"

	if not dialogue_pool.is_empty():
		var idx := _dialogue_cursor % dialogue_pool.size()
		_dialogue_cursor += 1
		return dialogue_pool[idx]

	if hr >= 5.25 and hr < 7.0:
		return "Chào buổi sáng Thủ Trưởng! Bình minh Trường Sa hôm nay trong trẻo quá!"
	if hr >= 18.25 and hr < 21.5:
		return "Buổi tối gió biển mát lành, mời Thủ Trưởng ghé Nhà Văn Hóa nghe anh em đàn guitar nhé!"
	if hr >= 21.5 or hr < 5.25:
		if is_military:
			return "Báo cáo Thủ Trưởng, ca gác đêm bình yên, toàn đảo trực sẵn sàng chiến đấu cấp 1!"
		return "Chúc Thủ Trưởng buổi tối an lành!"
	return "Chúc Thủ Trưởng một ngày công tác thật nhiều sức khỏe!"
