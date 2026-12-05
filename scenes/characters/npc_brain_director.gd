extends Node
class_name NPCBrainDirector

## V6.7.0 Living Island NPC Brain Director (Metal iOS 60 FPS, 100% Zero-Alloc Steady-State).
## Centralizes:
## 1. Pre-allocated 16m x 16m 2D Spatial Hash Grid (flat PackedInt32Array linked lists, 10 Hz rebuild)
##    for O(1)-neighborhood queries & drop-in grid-accelerated soft NPC separation (3x3 cells).
## 2. World Stimulus Blackboard & 4-Tier Priority Reflex Stack (human latency 0.08-0.45s):
##    - P100 VEHICLE_EVADE: CommanderJeep (+Z fwd) & IslandTraffic (-Z fwd) moving corridors + horn honks
##    - P90  COMBAT_SHELTER & STORM_EMERGENCY (+ Post-Storm Rainbow Sky Viewing)
##    - P80  SPECTACLE_REACT: Bastion-P / S-400 launches & intercepts + low-flying aircraft (<100m, <130m)
##    - P70  PLAYER_SOCIAL & PHOTO_MODE: Camera pose/salute, photo-saved thanks, outfit-aware greetings
## Strict Guardrails: 0 new CharacterBody3D, 0 dynamic lights, 0 per-tick heap allocations,
## 0 Unicode emojis or non-ASCII arrows, full signal disconnect & ref cleanup in _exit_tree().

const CELL_SIZE: float = 16.0
const INV_CELL_SIZE: float = 1.0 / CELL_SIZE
const GRID_MIN_X: float = -352.0
const GRID_MIN_Z: float = -480.0
const GRID_W: int = 48
const GRID_H: int = 40
const GRID_CELLS: int = GRID_W * GRID_H
const MAX_NPCS: int = 128

const BRAIN_TICK_INTERVAL: float = 0.10 # 10 Hz spatial grid + world stimulus blackboard
const NPC_MIN_SEP_DIST: float = 0.72
const NPC_SOFT_SEP_DIST: float = 1.08

const JEEP_HALF_LEN: float = 2.05
const JEEP_HALF_WIDTH: float = 1.05

const VEHICLE_MIN_SPEED_MPS: float = 1.2
const VEHICLE_CORRIDOR_AHEAD_M: float = 14.0
const VEHICLE_CORRIDOR_LAT_MARGIN: float = 1.4
const VEHICLE_CURB_OFFSET_EXTRA: float = 2.3

const MISSILE_REACT_RADIUS_M: float = 260.0
const AIRCRAFT_MAX_ALT_M: float = 100.0
const AIRCRAFT_MIN_ALT_M: float = 7.5
const AIRCRAFT_REACT_RADIUS_M: float = 130.0
const PHOTO_REACT_RADIUS_M: float = 18.0
const PHOTO_MIN_VIEW_DOT: float = 0.35
const GREET_RADIUS_M: float = 8.5

const BARK_VISIBLE_DIST_SQ: float = 34.0 * 34.0
const DEFAULT_RAINBOW_SKY_POS := Vector3(160.0, 95.0, -320.0)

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

# --- Pre-allocated Reusable Scratch Buffers (0 runtime allocs!) ---
var _query_idx_buf: PackedInt32Array = PackedInt32Array()
var _veh_buf: Array[Dictionary] = []

# --- Owned / Bound References (cleared cleanly in _exit_tree -> 0 ObjectDB leaks!) ---
var _npcs: Array[IslandNPC] = []
var _npc_count: int = 0
var _player: Node3D = null
var _jeep: Node3D = null
var _traffic: Node3D = null
var _c295_transport: Node3D = null
var _c295_aewc: Node3D = null
var _casa212: Node3D = null
var _helicopter: Node3D = null
var _dk1_heli: Node3D = null
var _missile_sim: Node = null
var _living_ai: Node = null
var _rainbow_mesh: Node3D = null

var _game_state: Node = null
var _life_events: Node = null
var _interior_mgr: Node = null

# --- Runtime Blackboard & Timers ---
var _tick_accum: float = 0.0
var _elapsed_t: float = 0.0
var _shelter_refresh_accum: float = 0.0
var _combat_alert_active: bool = false
var _storm_stage: int = 0
var _rainbow_active: bool = false
var _was_photo_mode_open: bool = false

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
	_traffic = null
	_c295_transport = null
	_c295_aewc = null
	_casa212 = null
	_helicopter = null
	_dk1_heli = null
	_missile_sim = null
	_living_ai = null
	_rainbow_mesh = null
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
	_query_idx_buf.clear()
	_slot_cap = 0


# ==============================================================================
# BUFFER ALLOCATION (ONE-TIME ONLY, ZERO ALLOCATIONS DURING GAMEPLAY)
# ==============================================================================
func _ensure_buffers_allocated(min_npcs: int) -> void:
	if _cell_heads.size() != GRID_CELLS:
		_cell_heads.resize(GRID_CELLS)
		_cell_heads.fill(-1)

	if _veh_buf.is_empty():
		for _i in range(4):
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
	_query_idx_buf.resize(_slot_cap)
	for i in range(prev_cap, _slot_cap):
		_npc_next[i] = -1
		_npc_cell[i] = -1
		_npc_greet_cd[i] = 2.0 + float((i * 7) % 5)
		_npc_spectacle_cd[i] = 0.0
		_npc_evade_cd[i] = 0.0
		_npc_photo_active[i] = 0
		_npc_photo_seen[i] = 0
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
	for i in range(_npc_count):
		_npc_greet_cd[i] = 2.0 + float((i * 7) % 6)
		_npc_spectacle_cd[i] = 0.0
		_npc_evade_cd[i] = 0.0
		_npc_photo_active[i] = 0
		_npc_photo_seen[i] = 0
	_rebuild_spatial_grid()


func bind_world_refs(ctx: Dictionary) -> void:
	if ctx.has("player"):
		_player = ctx.get("player") as Node3D
	if ctx.has("jeep"):
		_disconnect_jeep()
		_jeep = ctx.get("jeep") as Node3D
		_connect_jeep()
	if ctx.has("traffic"):
		_disconnect_traffic()
		_traffic = ctx.get("traffic") as Node3D
		_connect_traffic()
	if ctx.has("c295_transport"):
		_c295_transport = ctx.get("c295_transport") as Node3D
	if ctx.has("c295_aewc"):
		_c295_aewc = ctx.get("c295_aewc") as Node3D
	if ctx.has("casa212"):
		_casa212 = ctx.get("casa212") as Node3D
	if ctx.has("helicopter"):
		_helicopter = ctx.get("helicopter") as Node3D
	if ctx.has("dk1_heli"):
		_dk1_heli = ctx.get("dk1_heli") as Node3D
	if ctx.has("missile_sim"):
		_disconnect_missile_sim()
		_missile_sim = ctx.get("missile_sim") as Node
		_connect_missile_sim()
	if ctx.has("living_ai"):
		_living_ai = ctx.get("living_ai") as Node
	if ctx.has("rainbow_mesh"):
		_rainbow_mesh = ctx.get("rainbow_mesh") as Node3D

	if is_inside_tree():
		_ensure_autoloads_connected()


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
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_signal("storm_stage_changed") and not _life_events.is_connected("storm_stage_changed", on_storm_stage_changed):
			_life_events.connect("storm_stage_changed", on_storm_stage_changed)
		if _life_events.has_signal("rainbow_visibility_changed") and not _life_events.is_connected("rainbow_visibility_changed", on_rainbow_visibility_changed):
			_life_events.connect("rainbow_visibility_changed", on_rainbow_visibility_changed)
	_connect_jeep()
	_connect_traffic()
	_connect_missile_sim()


func _connect_jeep() -> void:
	if _jeep != null and is_instance_valid(_jeep):
		if _jeep.has_signal("horn_honked") and not _jeep.is_connected("horn_honked", _on_jeep_horn_honked):
			_jeep.connect("horn_honked", _on_jeep_horn_honked)


func _disconnect_jeep() -> void:
	if _jeep != null and is_instance_valid(_jeep):
		if _jeep.has_signal("horn_honked") and _jeep.is_connected("horn_honked", _on_jeep_horn_honked):
			_jeep.disconnect("horn_honked", _on_jeep_horn_honked)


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


func _disconnect_all_signals() -> void:
	_disconnect_jeep()
	_disconnect_traffic()
	_disconnect_missile_sim()
	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_signal("photo_saved") and _game_state.is_connected("photo_saved", _on_photo_saved):
			_game_state.disconnect("photo_saved", _on_photo_saved)
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_signal("storm_stage_changed") and _life_events.is_connected("storm_stage_changed", on_storm_stage_changed):
			_life_events.disconnect("storm_stage_changed", on_storm_stage_changed)
		if _life_events.has_signal("rainbow_visibility_changed") and _life_events.is_connected("rainbow_visibility_changed", on_rainbow_visibility_changed):
			_life_events.disconnect("rainbow_visibility_changed", on_rainbow_visibility_changed)


# ==============================================================================
# 16m x 16m SPATIAL HASH GRID (ZERO-ALLOC REBUILD, QUERY & 3x3 SEPARATION)
# ==============================================================================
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
		if not npc.is_physically_outdoors():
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


# ==============================================================================
# MAIN 10 Hz BRAIN TICK (ZERO RUNTIME ALLOCATIONS)
# ==============================================================================
func _process(delta: float) -> void:
	if delta <= 0.00001:
		return
	var dt := minf(delta, 0.10)
	_elapsed_t += dt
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

	# Decay global & per-NPC cooldowns (flat arrays, zero allocations)
	if _global_greet_cd > 0.0:
		_global_greet_cd = maxf(0.0, _global_greet_cd - step_dt)
	if _global_evade_bark_cd > 0.0:
		_global_evade_bark_cd = maxf(0.0, _global_evade_bark_cd - step_dt)
	if _global_aircraft_bark_cd > 0.0:
		_global_aircraft_bark_cd = maxf(0.0, _global_aircraft_bark_cd - step_dt)
	for i in range(_npc_count):
		if _npc_greet_cd[i] > 0.0:
			_npc_greet_cd[i] = maxf(0.0, _npc_greet_cd[i] - step_dt)
		if _npc_spectacle_cd[i] > 0.0:
			_npc_spectacle_cd[i] = maxf(0.0, _npc_spectacle_cd[i] - step_dt)
		if _npc_evade_cd[i] > 0.0:
			_npc_evade_cd[i] = maxf(0.0, _npc_evade_cd[i] - step_dt)

	# 1. Rebuild 16m x 16m spatial grid for all physically outdoor NPCs
	_rebuild_spatial_grid()

	# 2. P100: Moving vehicles corridor evasion (CommanderJeep +Z & IslandTraffic -Z)
	_tick_vehicle_evasion()

	# 3. P90: Keep active combat/storm shelters maintained while alerts persist
	if _combat_alert_active or _storm_stage == 1 or _storm_stage == 2 or _storm_stage == 3:
		_shelter_refresh_accum += step_dt
		if _shelter_refresh_accum >= 2.5:
			_shelter_refresh_accum = 0.0
			_refresh_active_emergency_shelters()
	else:
		_shelter_refresh_accum = 0.0

	# 4. P80: Live missile sky tracking + low-flying aircraft spectacle reactions
	if _active_missile_watch_timer > 0.0:
		_active_missile_watch_timer = maxf(0.0, _active_missile_watch_timer - step_dt)
		_tick_active_missile_gaze()
	_tick_low_flying_aircraft()

	# 5. P70: Photo Mode posing & Natural Commander Greeting
	var is_cinematic := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	if not is_cinematic:
		_tick_photo_mode()
		_tick_commander_greeting()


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

	for fi in range(found):
		var idx := _query_idx_buf[fi]
		if not is_horn and _npc_evade_cd[idx] > 0.0:
			continue
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or npc.is_busy_locked():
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
		if barks_used < 2 and (_global_evade_bark_cd <= 0.0 or is_horn):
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
	if _npc_count <= 0:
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

	var ref_pos := _get_observer_pos()
	# 1. Road corridor NPCs immediately sidestep to the curb (P100)
	_trigger_corridor_evade(world_pos, j_fwd, JEEP_HALF_LEN, JEEP_HALF_WIDTH, true, true, ref_pos)

	# 2. Sidewalk bystanders within horn radius turn to face & salute/wave at CommanderJeep
	var eff_r := maxf(radius, 15.0)
	var found := _query_nearby_indices(Vector2(world_pos.x, world_pos.z), eff_r, _query_idx_buf)
	for fi in range(found):
		var idx := _query_idx_buf[fi]
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or npc.is_busy_locked():
			continue
		if npc.get_reflex_mode() == "vehicle_evade" and npc.get_reflex_priority() >= 100:
			continue
		var pose := "salute" if npc.is_military else "wave"
		var delay := _human_delay(npc._rng_seed, 11) * 0.65
		npc.apply_brain_reflex("vehicle_evade", 85, 3.0, Vector3.INF, world_pos, pose, "", delay)


func _on_traffic_horn_honked(world_pos: Vector3, fwd_dir: Vector3, half_width: float, _speed_mps: float) -> void:
	if _npc_count <= 0:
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
		return

	var ref_pos := _get_observer_pos()
	var barks_used := 0
	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.is_military or not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		var shelter_pos := npc.get_nearest_shelter_pos()
		var bark := ""
		if barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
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
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		return

	if stage == 4:
		for i in range(_npc_count):
			var npc := _npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex("storm_shelter")
		_trigger_rainbow_viewing()
		return

	var ref_pos := _get_observer_pos()
	var barks_used := 0
	var prio := 90 if stage == 1 else 92
	var dur := 40.0 if stage == 1 else 36.0
	var salt := 3 if stage == 1 else 4

	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		if _is_fixed_post_npc(npc):
			continue
		var shelter_pos := npc.get_nearest_shelter_pos()
		var bark := ""
		if barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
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
		npc.apply_brain_reflex("storm_shelter", prio, dur, shelter_pos, Vector3.INF, "shelter_huddle", bark, delay)


func on_rainbow_visibility_changed(active: bool) -> void:
	_rainbow_active = active
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return
	if active:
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
	# Debounce when rainbow_visibility_changed(true) and storm_stage_changed(4) fire back-to-back
	if _elapsed_t - _last_rainbow_trigger_t < 2.0 and _last_rainbow_trigger_t >= 0.0:
		return
	_last_rainbow_trigger_t = _elapsed_t

	var rainbow_pos := _get_rainbow_look_pos()
	var ref_pos := _get_observer_pos()
	var barks_used := 0

	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if not npc.is_physically_outdoors() or npc.is_busy_locked() or _is_fixed_post_npc(npc):
			continue
		if npc.get_reflex_priority() > 82:
			continue
		var pose := "point_sky" if (npc.is_child or (not npc.is_military and (npc._rng_seed % 2 == 0))) else "cheer_clap"
		var bark := ""
		if barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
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
		if not npc.is_physically_outdoors() or npc.is_busy_locked():
			continue
		var cur_prio := npc.get_reflex_priority()
		if need_storm and not _is_fixed_post_npc(npc):
			if cur_prio < storm_prio or npc.get_reflex_mode() == "storm_shelter":
				npc.apply_brain_reflex("storm_shelter", storm_prio, 12.0, npc.get_nearest_shelter_pos(), Vector3.INF, "shelter_huddle", "", 0.0)
		elif _combat_alert_active and not npc.is_military:
			if cur_prio < 90 or npc.get_reflex_mode() == "combat_shelter":
				npc.apply_brain_reflex("combat_shelter", 90, 12.0, npc.get_nearest_shelter_pos(), Vector3.INF, "shelter_huddle", "", 0.0)


# ==============================================================================
# P80: SPECTACLE REACTIONS (MISSILES & LOW-FLYING AIRCRAFT)
# ==============================================================================
func on_missile_launched(system_type: String, site_id: String, missile_idx: int) -> void:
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
	var barks_used := 0

	for fi in range(found):
		var idx := _query_idx_buf[fi]
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or npc.is_busy_locked():
			continue
		if npc.get_reflex_priority() > 80:
			continue
		var pose := "point_sky" if (npc.is_child or (npc._rng_seed % 3 == 0)) else "watch_sky"
		var bark := ""
		if barks_used < 3 and npc.global_position.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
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
	_npc_count = _npcs.size()
	if _npc_count <= 0:
		return

	var look_pt := Vector3(impact_pos.x, maxf(impact_pos.y, 42.0), impact_pos.z)
	if system_type == "bastion":
		look_pt.y = maxf(impact_pos.y + 38.0, 42.0)

	var ref_pos := _get_observer_pos()
	var pose := "cheer_clap" if hit_target else "watch_sky"
	var barks_used := 0
	var max_r2 := MISSILE_REACT_RADIUS_M * MISSILE_REACT_RADIUS_M

	for i in range(_npc_count):
		var npc := _npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		if not npc.is_physically_outdoors() or npc.is_busy_locked():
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

		var bark := ""
		if barks_used < 3 and npos.distance_squared_to(ref_pos) <= BARK_VISIBLE_DIST_SQ:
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


func _react_npcs_to_aircraft(ac_pos: Vector3, bark_pool: PackedStringArray, ref_pos: Vector3) -> void:
	var found := _query_nearby_indices(Vector2(ac_pos.x, ac_pos.z), AIRCRAFT_REACT_RADIUS_M, _query_idx_buf)
	if found <= 0:
		return
	var barks_used := 0
	for fi in range(found):
		var idx := _query_idx_buf[fi]
		if _npc_spectacle_cd[idx] > 0.0:
			continue
		var npc := _npcs[idx]
		if npc == null or not is_instance_valid(npc) or npc.is_busy_locked() or _is_fixed_post_npc(npc):
			continue
		if npc.get_reflex_priority() >= 80:
			continue
		var pose := "point_sky" if (npc.is_child or (npc._rng_seed % 3 == 0)) else "watch_sky"
		var bark := ""
		if barks_used < 2 and _global_aircraft_bark_cd <= 0.0:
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
	var photo_open := (_game_state != null and bool(_game_state.get("photo_mode_open")))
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
	if npc.is_busy_locked() or npc.get_reflex_priority() > 72:
		return
	var target_eye := npc.global_position + Vector3(0.0, 1.05 if npc.is_child else 1.45, 0.0)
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
	if _npc_count <= 0:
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
		if _npc_photo_active[i] == 0 and npc.get_reflex_mode() != "photo_mode":
			continue
		var d2 := npc.global_position.distance_squared_to(ref_pos)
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
	if npc.is_child:
		line = _pick_from_pool(BARK_PHOTO_THANKS_CHILD, npc._rng_seed)
	elif npc.is_military:
		line = _pick_from_pool(BARK_PHOTO_THANKS_MIL, npc._rng_seed)
	else:
		line = _pick_from_pool(BARK_PHOTO_THANKS_CIV, npc._rng_seed)
	npc.show_speech_bubble(line, 4.2)


func _tick_commander_greeting() -> void:
	if _global_greet_cd > 0.0:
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
		if npc == null or not is_instance_valid(npc) or npc.is_busy_locked():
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
	var pose := "salute" if chosen.is_military else "wave"
	var delay := _human_delay(chosen._rng_seed, 10)
	if chosen.apply_brain_reflex("player_greet", 70, 3.2, Vector3.INF, ppos, pose, greet_line, delay):
		chosen.set_gaze_override(ppos + Vector3(0.0, 1.56, 0.0), 3.2, 70)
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
		return _pick_from_pool(BARK_EVADE_JEEP_MIL if npc.is_military else BARK_EVADE_JEEP_CIV, npc._rng_seed)
	return _pick_from_pool(BARK_EVADE_TRAFFIC_MIL if npc.is_military else BARK_EVADE_TRAFFIC_CIV, npc._rng_seed)


func _pick_outfit_greeting(npc: IslandNPC, outfit_idx: int) -> String:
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
