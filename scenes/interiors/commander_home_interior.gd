extends Node3D
class_name CommanderHomeInterior

## Walkable Sunlit 4-Person Naval Commander Family Home Interior
## ("Nha Cong Vu Chi Huy Truong Quoc Thong" - building_id: "commander_home")
## V7.9.2 Overhaul (22.0m x 16.0m x 3.80m, Metal iOS 30/60 FPS, ~20-24 DC):
## - Preserves Layer 1/2 Live Port View (384x216 @ 7.5 Hz SubViewport, 0 WorldEnvironment, 0 LightmapGI)
## - 1 primary soft-shadow OmniLight3D + 3 shadowless bounce fill lights strictly on light_cull_mask = 2
## - 6 Complete Family Zones with >= 2.2m Central Hallway & 1.8m open doorways:
##     1. Living Room & Sea Veranda (X[-5.5..+5.5], Z[+0.5..+7.8]): sofa + tea table, live VTV1 TV,
##        Trophy Cabinet (Kilo 636 miniature), Family Photo Frame & Mainland Letters
##     2. Kitchen & 4-Seat Family Dining (X[-10.8..-5.8], Z[-2.5..+7.5]): L-counter, induction stove,
##        family fridge, 4-chair teak dining table with island meal
##     3. Master Bedroom - Quoc Thong & Phuong Anh (X[+3.2..+10.8], Z[-7.8..-0.2]): king double bed,
##        vanity dresser & mirror, 4-Outfit Naval Wardrobe
##     4. Kids Bedroom & Study - Quoc Minh & Minh Anh (X[-10.8..-3.2], Z[-7.8..-2.6]): 2 kids beds,
##        double study desk, bookshelf, desktop globe & warship model
##     5. Home Study Office (X[+5.8..+10.8], Z[+0.5..+7.5]): half-glass partition, ocean-view desk,
##        Truong Sa nautical chart & bookcase
##     6. Bathroom & Laundry (X[-2.8..+2.8], Z[-7.8..-3.0]): ceramic tiles, double vanity sink,
##        glass shower stall & front-loading washing machine
## - Static meshes batched via WorldBuilderUtils.batch_static_meshes(self, 0.0) while preserving Layer 2!

const ROOM_W: float = 22.0
const ROOM_D: float = 16.0
const ROOM_H: float = 3.80
const DEFAULT_KITCHEN_PROMPT: String = "[E] Nấu cá tươi & rau đảo (Buff)"

const PORT_VIEW_SIZE := Vector2i(384, 216)
const PORT_VIEW_REFRESH_INTERVAL: float = 1.0 / 7.5 # 7.5 Hz Metal mobile throttle (was 15 Hz)
const PORT_CAM_BASE_POS := Vector3(123.0, 4.85, -116.2)
const PORT_CAM_BASE_TARGET := Vector3(105.0, 1.5, 40.0)
const PORT_PARALLAX_MAX_M: float = 0.90

const TV_VIEW_W: int = 256
const TV_VIEW_H: int = 160
const TV_REFRESH_INTERVAL: float = 1.0 # 1 Hz pure CPU ImageTexture broadcast (0 SubViewport -> -13 MB VRAM!)

const TV_TICKER_LINES: Array[String] = [
	"THỜI SỰ VTV1 · TRƯỜNG SA VỮNG CHẮC",
	"HQ-179 & KILO 636 SẴN SÀNG CHIẾN ĐẤU",
	"QUÂN DÂN TRƯỜNG SA ĐOÀN KẾT, ĐẦM ẤM",
	"HQ-571 & C-295M ĐẢM BẢO TIẾP TẾ ĐẢO",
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

const FAMILY_LETTERS: Array[String] = [
	"[THƯ GIA ĐÌNH] Phương Anh nhắn: 'Chiều nay em nấu canh chua cá mú và rau muống đảo, xong ca trực anh về sớm ăn cơm với hai con nhé!' (+15 Thể lực, +2 Quân Dân)",
	"[ẢNH GIA ĐÌNH] Quốc Minh khoe mô hình tàu hộ vệ vẽ tặng bố Quốc Thông nhân dịp kỷ niệm ngày ra nhận nhiệm vụ tại Đảo Trường Sa Lớn! (+15 Thể lực, +2 Quân Dân)",
	"[THƯ GIA ĐÌNH] Minh Anh viết bài thơ nhỏ trên góc ảnh: 'Bố em đứng gác giữa biển xanh · Chiều về cả nhà nghe sóng hát an lành.' (+15 Thể lực, +2 Quân Dân)",
]


var _building_id: String = "commander_home"
var _building_name: String = "Nhà Công Vụ Chỉ Huy Trưởng · Quốc Thông"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _ceiling_fan_rotors: Array[Node3D] = []
var _animated_doors: Array[Node3D] = []
var _camera_env: Environment = null
var _family_letter_idx: int = 0

# Live Naval Port-View SubViewport & Layer 1 Camera3D (384x216 @ 7.5 Hz, smooth parallax)
var _port_vp: SubViewport = null
var _port_cam: Camera3D = null
var _port_window_mat: StandardMaterial3D = null
var _south_window_meshes: Array[MeshInstance3D] = []
var _port_vp_accum: float = 0.0
var _port_vp_init_frames: int = 0
var _live_feed_paused: bool = false
var _sleep_feed_paused: bool = false
var _player_ref: Node3D = null
var _parallax_cur: Vector2 = Vector2.ZERO
var _indoor_pet_dog: Node3D = null

# Bedroom sleep lighting dimmer refs (Layer 2 interior lights + bedside lamp emissive)
var _l_living: OmniLight3D = null
var _l_master: OmniLight3D = null
var _l_west: OmniLight3D = null
var _l_bath_study: OmniLight3D = null
var _m_bedroom_lamp_glow: StandardMaterial3D = null

# Pure CPU 256x160 ImageTexture for Living Room VTV1 Smart TV (1 Hz, 0 SubViewport, reuses Image buffer!)
var _tv_bg: Image = null
var _tv_img: Image = null
var _tv_tex: ImageTexture = null
var _tv_screen_mat: StandardMaterial3D = null
var _tv_screen_mesh: MeshInstance3D = null
var _tv_accum: float = 0.0
var _tv_tick_step: int = 0
var _tv_game_state: Node = null

# Procedural Family Photo Texture (256x160 CPU ImageTexture, freed cleanly in _exit_tree)
var _family_photo_tex: ImageTexture = null
var _family_photo_mat: StandardMaterial3D = null
var _family_photo_mesh: MeshInstance3D = null

# V15.0.0 Holiday Birthday Cake & Fresh Flower Vase on Dining Table (<= 2 MeshInstance3D, 0 dynamic lights, hidden on normal days = 0 DC)
var _birthday_cake_group: Node3D = null
var _birthday_cake_mesh: MeshInstance3D = null
var _birthday_flames_mesh: MeshInstance3D = null
var _birthday_cake_mat: StandardMaterial3D = null
var _birthday_flames_mat: StandardMaterial3D = null

# Shared Disciplined Interior PBR Palette (~16-18 batched materials -> ~20-24 DC total!)
var _m_floor_wood: StandardMaterial3D = null
var _m_wall_cream: StandardMaterial3D = null
var _m_wood_mahogany: StandardMaterial3D = null
var _m_granite: StandardMaterial3D = null
var _m_tile_bath: StandardMaterial3D = null
var _m_sofa_fabric: StandardMaterial3D = null
var _m_cushion_cream: StandardMaterial3D = null
var _m_cushion_gold: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_lamp_glow: StandardMaterial3D = null
var _m_rug_art: StandardMaterial3D = null
var _m_chart_map: StandardMaterial3D = null
var _m_vn_map: StandardMaterial3D = null
var _m_white: Material = null
var _m_gold: Material = null
var _m_steel: Material = null
var _m_red: Material = null
var _m_green: Material = null


func _ready() -> void:
	_tv_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_lighting_and_environment()
	_build_port_view_subviewport()
	_build_room_shell_and_partitions()
	_build_spawn_and_exit()
	_build_zone1_living_room_and_veranda()
	_build_zone2_kitchen_and_family_dining()
	_build_zone3_master_bedroom()
	_build_zone4_kids_bedroom_and_study()
	_build_zone5_home_study_office()
	_build_zone6_bathroom_and_laundry()
	_build_indoor_pet_corner()
	_build_panoramic_windows_and_decor()
	WorldBuilderUtils.batch_static_meshes(self, 0.0)
	_build_birthday_cake_and_vase()
	_spawn_indoor_pet_dog()
	_enforce_layer2_recursive(self)
	if _tv_game_state != null:
		if _tv_game_state.has_signal("calendar_date_changed") and not _tv_game_state.is_connected("calendar_date_changed", _on_home_calendar_date_changed):
			_tv_game_state.connect("calendar_date_changed", _on_home_calendar_date_changed)
		if _tv_game_state.has_signal("day_changed") and not _tv_game_state.is_connected("day_changed", _on_home_day_changed):
			_tv_game_state.connect("day_changed", _on_home_day_changed)
	refresh_home_holiday_decor()
	_trigger_port_view_refresh(true)
	_trigger_tv_refresh(true)


func _exit_tree() -> void:
	_live_feed_paused = true
	_sleep_feed_paused = false
	set_bedroom_sleep_lighting(0.0)
	if _port_vp != null and is_instance_valid(_port_vp):
		_port_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _port_window_mat != null:
		_port_window_mat.albedo_texture = null
		_port_window_mat.emission_texture = null
	for mi in _south_window_meshes:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			if mi.mesh is PrimitiveMesh:
				(mi.mesh as PrimitiveMesh).material = null
			elif mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_surface_count() > 0:
				(mi.mesh as ArrayMesh).surface_set_material(0, null)
			mi.mesh = null
	_south_window_meshes.clear()
	_port_window_mat = null
	_port_vp = null
	_port_cam = null

	if _tv_screen_mat != null:
		_tv_screen_mat.albedo_texture = null
		_tv_screen_mat.emission_texture = null
	if _tv_screen_mesh != null and is_instance_valid(_tv_screen_mesh):
		_tv_screen_mesh.material_override = null
		if _tv_screen_mesh.mesh is PrimitiveMesh:
			(_tv_screen_mesh.mesh as PrimitiveMesh).material = null
		_tv_screen_mesh.mesh = null
	_tv_screen_mesh = null
	_tv_screen_mat = null
	_tv_tex = null
	_tv_img = null
	_tv_bg = null
	if _tv_game_state != null and is_instance_valid(_tv_game_state):
		if _tv_game_state.has_signal("calendar_date_changed") and _tv_game_state.is_connected("calendar_date_changed", _on_home_calendar_date_changed):
			_tv_game_state.disconnect("calendar_date_changed", _on_home_calendar_date_changed)
		if _tv_game_state.has_signal("day_changed") and _tv_game_state.is_connected("day_changed", _on_home_day_changed):
			_tv_game_state.disconnect("day_changed", _on_home_day_changed)
	_tv_game_state = null

	if _birthday_cake_mesh != null and is_instance_valid(_birthday_cake_mesh):
		_birthday_cake_mesh.material_override = null
		_birthday_cake_mesh.mesh = null
	_birthday_cake_mesh = null
	if _birthday_flames_mesh != null and is_instance_valid(_birthday_flames_mesh):
		_birthday_flames_mesh.material_override = null
		_birthday_flames_mesh.mesh = null
	_birthday_flames_mesh = null
	_birthday_cake_mat = null
	_birthday_flames_mat = null
	_birthday_cake_group = null

	if _family_photo_mat != null:
		_family_photo_mat.albedo_texture = null
		_family_photo_mat.emission_texture = null
	if _family_photo_mesh != null and is_instance_valid(_family_photo_mesh):
		_family_photo_mesh.material_override = null
		if _family_photo_mesh.mesh is PrimitiveMesh:
			(_family_photo_mesh.mesh as PrimitiveMesh).material = null
		_family_photo_mesh.mesh = null
	_family_photo_mesh = null
	_family_photo_mat = null
	_family_photo_tex = null

	for sm in [_m_floor_wood, _m_wall_cream, _m_wood_mahogany, _m_granite, _m_tile_bath, _m_sofa_fabric, _m_cushion_cream, _m_cushion_gold, _m_rug_art, _m_chart_map, _m_vn_map]:
		if sm != null:
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null

	_camera_env = null
	_player_ref = null
	_indoor_pet_dog = null
	_l_living = null
	_l_master = null
	_l_west = null
	_l_bath_study = null
	_m_bedroom_lamp_glow = null
	_ceiling_fan_rotors.clear()
	_animated_doors.clear()
	_spawn_point = null
	_activity_slots.clear()
	_interactables.clear()
	_m_floor_wood = null
	_m_wall_cream = null
	_m_wood_mahogany = null
	_m_granite = null
	_m_tile_bath = null
	_m_sofa_fabric = null
	_m_cushion_cream = null
	_m_cushion_gold = null
	_m_glass_clear = null
	_m_lamp_glow = null
	_m_rug_art = null
	_m_chart_map = null
	_m_vn_map = null
	_m_white = null
	_m_gold = null
	_m_steel = null
	_m_red = null
	_m_green = null


func _is_port_feed_paused() -> bool:
	return _live_feed_paused or _sleep_feed_paused


func set_live_feed_paused(paused: bool) -> void:
	_live_feed_paused = paused
	if _is_port_feed_paused():
		if _port_vp != null and is_instance_valid(_port_vp):
			_port_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_port_vp_accum = PORT_VIEW_REFRESH_INTERVAL
		if is_inside_tree():
			_trigger_port_view_refresh(false)


func _process(delta: float) -> void:
	for rotor in _ceiling_fan_rotors:
		if rotor != null and is_instance_valid(rotor):
			rotor.rotation.y = fposmod(rotor.rotation.y + delta * 2.15, TAU)

	if _is_port_feed_paused():
		return

	var room_local_pos := _get_commander_room_local_pos()

	if _port_vp != null and is_instance_valid(_port_vp) and _port_cam != null and is_instance_valid(_port_cam):
		update_port_view_parallax(room_local_pos, false, delta)
		_port_vp_accum += delta
		if _port_vp_init_frames < 3 or _port_vp_accum >= PORT_VIEW_REFRESH_INTERVAL:
			_port_vp_accum = 0.0
			if _port_vp_init_frames < 3:
				_port_vp_init_frames += 1
			_trigger_port_view_refresh(false)

	if _tv_tex != null and _tv_img != null and _tv_bg != null:
		_tv_accum += delta
		if _tv_accum >= TV_REFRESH_INTERVAL:
			_tv_accum -= TV_REFRESH_INTERVAL
			if _tv_accum > TV_REFRESH_INTERVAL:
				_tv_accum = 0.0
			_tv_tick_step += 1
			_trigger_tv_refresh(false)


func _enforce_layer2_recursive(node: Node) -> void:
	if node == null or not is_instance_valid(node) or node is SubViewport:
		return
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = 2
	if node is Light3D:
		(node as Light3D).light_cull_mask = 2
	for c: Node in node.get_children():
		_enforce_layer2_recursive(c)


func get_camera_environment() -> Environment:
	return _camera_env


func get_port_view_viewport() -> SubViewport:
	return _port_vp


func get_port_view_camera() -> Camera3D:
	return _port_cam


func get_south_window_meshes() -> Array[MeshInstance3D]:
	return _south_window_meshes


func get_indoor_pet_dog() -> Node:
	return _indoor_pet_dog


func set_bedroom_sleep_lighting(dim_ratio: float) -> void:
	var d := clampf(dim_ratio, 0.0, 1.0)
	if _l_master != null and is_instance_valid(_l_master):
		_l_master.light_energy = lerpf(1.80, 0.42, d)
		_l_master.light_color = Color(1.0, 0.89, 0.72).lerp(Color(0.68, 0.78, 0.96), d * 0.65)
	if _l_living != null and is_instance_valid(_l_living):
		_l_living.light_energy = lerpf(2.15, 0.52, d)
	if _l_west != null and is_instance_valid(_l_west):
		_l_west.light_energy = lerpf(1.25, 0.30, d)
	if _l_bath_study != null and is_instance_valid(_l_bath_study):
		_l_bath_study.light_energy = lerpf(1.00, 0.24, d)
	if _m_bedroom_lamp_glow != null:
		_m_bedroom_lamp_glow.emission_energy_multiplier = lerpf(2.40, 0.42, d)
		_m_bedroom_lamp_glow.emission = Color(1.0, 0.84, 0.54).lerp(Color(1.0, 0.68, 0.34), d)
	if _camera_env != null:
		_camera_env.ambient_light_color = Color(0.88, 0.83, 0.74).lerp(Color(0.32, 0.42, 0.64), d)
		_camera_env.ambient_light_energy = lerpf(0.38, 0.22, d)
	var want_sleep_pause := (d > 0.05)
	if want_sleep_pause != _sleep_feed_paused:
		_sleep_feed_paused = want_sleep_pause
		if _is_port_feed_paused():
			if _port_vp != null and is_instance_valid(_port_vp):
				_port_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		elif is_inside_tree():
			_port_vp_accum = PORT_VIEW_REFRESH_INTERVAL
			_trigger_port_view_refresh(false)


func _get_commander_room_local_pos() -> Vector3:
	if _player_ref == null or not is_instance_valid(_player_ref):
		var tree := get_tree()
		if tree != null:
			var p := tree.get_first_node_in_group("player")
			if p is Node3D:
				_player_ref = p as Node3D
	if _player_ref != null and is_instance_valid(_player_ref):
		return to_local(_player_ref.global_position)
	return Vector3.ZERO


func update_port_view_parallax(room_local_pos: Vector3, immediate: bool = false, delta: float = 0.016) -> void:
	if _port_cam == null or not is_instance_valid(_port_cam):
		return
	var target_x := clampf(room_local_pos.x / (ROOM_W * 0.5), -1.0, 1.0) * PORT_PARALLAX_MAX_M
	var target_z := clampf(room_local_pos.z / (ROOM_D * 0.5), -1.0, 1.0) * PORT_PARALLAX_MAX_M
	var target_par := Vector2(target_x, target_z)
	if immediate:
		_parallax_cur = target_par
	else:
		_parallax_cur = _parallax_cur.lerp(target_par, clampf(delta * 5.5, 0.0, 1.0))

	# Keep exterior camera strictly South of veranda columns & rafters (z >= -116.40) with smooth +/-0.9m parallax!
	var cam_z_ofs := clampf(_parallax_cur.y, -0.20, PORT_PARALLAX_MAX_M)
	var cam_pos := PORT_CAM_BASE_POS + Vector3(_parallax_cur.x, 0.0, cam_z_ofs)
	cam_pos.z = maxf(cam_pos.z, -116.40)
	var look_target := PORT_CAM_BASE_TARGET + Vector3(-_parallax_cur.x * 12.0, 0.0, -_parallax_cur.y * 6.0)
	_port_cam.cull_mask = 1
	_port_cam.global_transform = Transform3D(Basis.IDENTITY, cam_pos).looking_at(look_target, Vector3.UP)


func _trigger_port_view_refresh(force_base_pose: bool) -> void:
	if _is_port_feed_paused():
		return
	if _port_vp == null or not is_instance_valid(_port_vp):
		return
	if force_base_pose and _port_cam != null and is_instance_valid(_port_cam):
		_port_cam.cull_mask = 1
		_port_cam.global_transform = Transform3D(Basis.IDENTITY, PORT_CAM_BASE_POS).looking_at(PORT_CAM_BASE_TARGET, Vector3.UP)
	_port_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _trigger_tv_refresh(_force_now: bool) -> void:
	if _tv_tex == null or _tv_img == null or _tv_bg == null:
		return
	_tv_img.copy_from(_tv_bg)

	var clock_str := "09:30"
	var weather_key := "calm"
	var wind_bf := 4
	var wind_kmh_i := 24
	var wind_compass := "ĐB"
	var wave_m := 1.3
	var gs := _tv_game_state
	if gs != null and is_instance_valid(gs):
		if gs.has_method("get_time_string"):
			clock_str = str(gs.call("get_time_string"))
		weather_key = String(gs.get("weather"))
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
	_img_fill_circle(_tv_img, 66, 12, 3, live_col)
	_tv_draw_text_5x7(_tv_img, clock_str, 218, 9, Color(1.0, 0.92, 0.50, 1.0))

	# Expanding radar/weather pulse ring around Truong Sa Lon on East Sea map card
	var pulse_r := 7 + (_tv_tick_step % 4) * 5
	var pulse_col := Color(1.0, 0.92, 0.42, 1.0) if (_tv_tick_step % 4) < 2 else Color(0.65, 0.86, 0.98, 1.0)
	_tv_draw_circle_outline(_tv_img, 63, 76, pulse_r, pulse_col)
	_img_fill_circle(_tv_img, 63, 76, 4, Color(0.95, 0.24, 0.18, 1.0))
	_img_fill_circle(_tv_img, 63, 76, 2, Color(1.0, 0.94, 0.32, 1.0))
	_tv_draw_text_5x7(_tv_img, temp_line, 10, 118, Color(0.82, 0.98, 0.94, 1.0))

	# Right news card dynamic weather, wind/wave & broadcast timestamp
	_tv_draw_text_5x7(_tv_img, weather_line, 132, 68, Color(1.0, 0.94, 0.56, 1.0))
	_tv_draw_text_5x7(_tv_img, sea_line, 130, 99, Color(0.88, 0.96, 0.98, 1.0))
	_tv_draw_text_5x7(_tv_img, "PHÁT SÓNG: " + clock_str, 132, 114, Color(0.84, 0.92, 0.98, 1.0))

	# Bottom red-gold news ticker rotating crisp headlines every 4s (0 string concat!)
	var line_idx := (_tv_tick_step >> 2) % TV_TICKER_LINES.size()
	_tv_draw_text_5x7(_tv_img, TV_TICKER_LINES[line_idx], 10, 144, Color(1.0, 0.98, 0.92, 1.0))

	_tv_tex.update(_tv_img)


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis(Vector3.UP, 0.08), Vector3(0.0, 0.08, 5.85))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	_refresh_kitchen_prompt()
	return _interactables


func _refresh_kitchen_prompt() -> void:
	var prompt_text := DEFAULT_KITCHEN_PROMPT
	var ile := get_node_or_null("/root/IslandLifeEvents")
	if ile != null and ile.has_method("has_caught_fish") and bool(ile.call("has_caught_fish")):
		var fish: Dictionary = ile.call("get_latest_caught_fish") as Dictionary
		var sp := str(fish.get("species", "Cá Biển Trường Sa"))
		var wt := float(fish.get("weight", 1.0))
		prompt_text = "[E] Nấu Món Cá Tươi Vừa Câu (%s %.1fkg)" % [sp, wt]
	for i in range(_interactables.size()):
		if str(_interactables[i].get("id", "")) == "cook_meal":
			_interactables[i]["prompt"] = prompt_text
			break


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island":
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"brew_tea":
			return {
				"toast": "Pha ấm trà sen nóng hương biển Trường Sa · Thư thái tinh thần (+35 Thể lực)!",
				"modal": "",
				"stamina_delta": 35.0,
				"buff_name": "",
				"portal_target": "",
			}
		"trophy_cabinet":
			return {
				"toast": "Mở Tủ Kỷ Vật Thủ Trưởng & Nhật Ký Hải Trình Trường Sa...",
				"modal": "trophy_diary",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"family_photo_letter":
			var msg := FAMILY_LETTERS[_family_letter_idx % FAMILY_LETTERS.size()]
			_family_letter_idx = (_family_letter_idx + 1) % FAMILY_LETTERS.size()
			var ile_f := get_node_or_null("/root/IslandLifeEvents")
			if ile_f != null and ile_f.has_method("unlock_diary"):
				ile_f.call("unlock_diary", "d03")
			return {
				"toast": msg,
				"modal": "",
				"stamina_delta": 15.0,
				"morale_delta": 2.0,
				"buff_name": "",
				"portal_target": "",
			}
		"commander_family_meal":
			return {
				"action": "family_dinner_scene",
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"home_study_brief", "read_diary":
			var ile_s := get_node_or_null("/root/IslandLifeEvents")
			if ile_s != null and ile_s.has_method("unlock_diary"):
				ile_s.call("unlock_diary", "d03")
			return {
				"toast": "[PHÒNG ĐỌC SÁCH] Chỉ Huy Trưởng Quốc Thông rà soát hải đồ Quần Đảo Trường Sa, lịch trực hạm đội & ghi sổ công tác! (+15 Thể lực, +1 Uy Tín)",
				"modal": "",
				"stamina_delta": 15.0,
				"prestige_delta": 1.0,
				"buff_name": "",
				"portal_target": "",
			}
		"kids_study_desk":
			return {
				"toast": "[GÓC HỌC TẬP] Quốc Minh đang vẽ sơ đồ tàu chiến bên mô hình hộ vệ hạm, còn Minh Anh nắn nót tập viết về Trường Sa! (+10 Thể lực, +2 Quân Dân)",
				"modal": "",
				"stamina_delta": 10.0,
				"morale_delta": 2.0,
				"buff_name": "",
				"portal_target": "",
			}
		"sleep_bed":
			return {
				"toast": "Chọn khung giờ nghỉ ngơi tại Nhà Công Vụ Chỉ Huy Trưởng...",
				"modal": "sleep_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"wardrobe_4_outfits":
			return {
				"toast": "Mở Tủ 4 Trang Phục Hải Quân Chỉ Huy Trưởng...",
				"modal": "outfit_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"cook_meal":
			var ile := get_node_or_null("/root/IslandLifeEvents")
			if ile != null and ile.has_method("has_caught_fish") and bool(ile.call("has_caught_fish")):
				var fish: Dictionary = ile.call("consume_latest_caught_fish") as Dictionary
				var sp := str(fish.get("species", "Cá Biển Trường Sa"))
				var wt := float(fish.get("weight", 1.0))
				var gs := get_node_or_null("/root/GameState")
				if gs != null:
					if gs.has_method("set_stamina"):
						gs.call("set_stamina", 100.0)
					if gs.has_method("add_morale"):
						gs.call("add_morale", 6.0)
					if gs.has_method("add_prestige"):
						gs.call("add_prestige", 2.0)
				if ile.has_method("unlock_diary"):
					ile.call("unlock_diary", "d11")
				_refresh_kitchen_prompt()
				return {
					"toast": "[BẾP NHÀ RIÊNG] Chỉ Huy Trưởng nấu món %s (%.1fkg) vừa câu thơm lừng căn bếp! (Thể lực 100%%, +6 Quân Dân, +2 Uy Tín)" % [sp, wt],
					"modal": "",
					"stamina_delta": 0.0,
					"cooked_caught_fish": true,
					"buff_name": "Hải Sản Trường Sa Tươi Sống (+20% Thể lực)",
					"portal_target": "",
				}
			return {
				"toast": "Nấu nồi canh chua cá biển tươi & rau xanh Trường Sa thơm lừng! (+45 Thể lực)",
				"modal": "",
				"stamina_delta": 45.0,
				"buff_name": "Bữa ăn Trường Sa (+15% Tốc độ & Thể lực)",
				"portal_target": "",
			}
		_:
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _init_materials() -> void:
	# Disciplined shared material palette so WorldBuilderUtils.batch_static_meshes(self, 0.0) keeps interior ~20-24 DC!
	_m_floor_wood = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.96, 0.90, 0.80), Vector3(0.42, 0.42, 0.42), 0.72, 0.66)
	_m_wall_cream = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.98, 0.95, 0.89), Vector3(0.32, 0.32, 0.32), 0.22, 0.88)
	_m_wood_mahogany = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.68, 0.49, 0.35), Vector3(0.56, 0.56, 0.56), 0.58, 0.50)
	_m_granite = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.22, 0.24, 0.27), Vector3(0.85, 0.85, 0.85), 0.22, 0.28, 0.14)
	_m_tile_bath = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.92, 0.95, 0.96), Vector3(0.62, 0.62, 0.62), 0.58, 0.38)

	_m_sofa_fabric = InteriorVisualUtils.make_fabric_mat(Color(0.14, 0.28, 0.45), 0.88)
	_m_cushion_cream = InteriorVisualUtils.make_fabric_mat(Color(0.94, 0.91, 0.84), 0.90)
	_m_cushion_gold = InteriorVisualUtils.make_fabric_mat(Color(0.84, 0.64, 0.30), 0.88)

	_m_rug_art = StandardMaterial3D.new()
	_m_rug_art.albedo_color = Color(0.96, 0.95, 0.93)
	_m_rug_art.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_rug_pattern.png")
	_m_rug_art.roughness = 0.94
	_m_rug_art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.76, 0.92, 0.98, 0.22)
	_m_glass_clear.roughness = 0.06
	_m_glass_clear.metallic = 0.16
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_lamp_glow = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.86), Color(1.0, 0.84, 0.54), 2.4)
	_m_bedroom_lamp_glow = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.86), Color(1.0, 0.84, 0.54), 2.4)

	_m_chart_map = StandardMaterial3D.new()
	_m_chart_map.albedo_color = Color(0.95, 0.96, 0.96)
	_m_chart_map.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")
	_m_chart_map.roughness = 0.42
	_m_chart_map.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	_m_vn_map = StandardMaterial3D.new()
	_m_vn_map.albedo_color = Color(0.96, 0.96, 0.95)
	_m_vn_map.albedo_texture = WorldBuilderUtils.load_tex("interiors/civilian/school_vietnam_map.png")
	_m_vn_map.roughness = 0.44
	_m_vn_map.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	_m_white = WorldBuilderUtils.get_mat("white_paint")
	_m_gold = WorldBuilderUtils.get_mat("gold")
	_m_steel = WorldBuilderUtils.get_mat("stainless")
	_m_red = WorldBuilderUtils.get_mat("red_crimson")
	_m_green = WorldBuilderUtils.get_mat("crop_green")


func _add_rug_box(parent: Node3D, pos: Vector3, size_xz: Vector2) -> void:
	# Thin BoxMesh so all 3 woven rugs auto-batch into 1 single Draw Call!
	InteriorVisualUtils.add_box(parent, Vector3(pos.x, 0.008, pos.z), Vector3(size_xz.x, 0.014, size_xz.y), _m_rug_art, false, false)


func _add_ceiling_lamp(parent: Node3D, pos: Vector3, radius: float = 0.32) -> void:
	# Reuses shared _m_gold & _m_lamp_glow -> +0 extra Draw Calls after batching!
	InteriorVisualUtils.add_cyl(parent, pos + Vector3(0.0, -0.025, 0.0), radius * 1.08, radius * 1.02, 0.05, _m_gold, false, false, 14)
	InteriorVisualUtils.add_cyl(parent, pos + Vector3(0.0, -0.068, 0.0), radius * 0.90, radius * 0.80, 0.06, _m_lamp_glow, false, false, 14)


func _add_batched_ceiling_fan(parent: Node3D, pos: Vector3) -> Node3D:
	# Static mount stays in room batch; spinning rotor is pre-batched into 1 single DC & marked no_batch = true!
	InteriorVisualUtils.add_cyl(parent, pos + Vector3(0.0, -0.03, 0.0), 0.11, 0.09, 0.06, _m_steel, false, false, 10)
	InteriorVisualUtils.add_cyl(parent, pos + Vector3(0.0, -0.22, 0.0), 0.024, 0.024, 0.36, _m_steel, false, false, 8)

	var rotor := Node3D.new()
	rotor.name = "CeilingFanRotor"
	rotor.position = pos + Vector3(0.0, -0.40, 0.0)
	parent.add_child(rotor)
	InteriorVisualUtils.add_cyl(rotor, Vector3.ZERO, 0.14, 0.15, 0.10, _m_wood_mahogany, false, false, 12)
	for bi in range(3):
		var ang := float(bi) * (TAU / 3.0)
		var arm := Node3D.new()
		arm.rotation.y = ang
		rotor.add_child(arm)
		var blade := InteriorVisualUtils.add_box(arm, Vector3(0.0, 0.0, 0.50), Vector3(0.15, 0.018, 0.78), _m_wood_mahogany, false, false)
		blade.rotation.z = 0.08
	WorldBuilderUtils.batch_static_meshes(rotor, 0.0)
	rotor.set_meta("no_batch", true)
	_ceiling_fan_rotors.append(rotor)
	return rotor


func _add_framed_map(parent: Node3D, pos: Vector3, rot_y: float, panel_size: Vector2, map_mat: Material) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)
	var fw := 0.055
	InteriorVisualUtils.add_box(holder, Vector3(0.0,  panel_size.y * 0.5 + fw * 0.5, 0.02), Vector3(panel_size.x + fw * 2.0, fw, 0.04), _m_gold, false, false)
	InteriorVisualUtils.add_box(holder, Vector3(0.0, -panel_size.y * 0.5 - fw * 0.5, 0.02), Vector3(panel_size.x + fw * 2.0, fw, 0.04), _m_gold, false, false)
	InteriorVisualUtils.add_box(holder, Vector3(-panel_size.x * 0.5 - fw * 0.5, 0.0, 0.02), Vector3(fw, panel_size.y, 0.04), _m_gold, false, false)
	InteriorVisualUtils.add_box(holder, Vector3( panel_size.x * 0.5 + fw * 0.5, 0.0, 0.02), Vector3(fw, panel_size.y, 0.04), _m_gold, false, false)
	var qm := QuadMesh.new()
	qm.size = panel_size
	qm.material = map_mat
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.position = Vector3(0.0, 0.0, 0.026)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mi)


func _add_potted_indoor_plant(parent: Node3D, pos: Vector3, s: float = 1.0) -> void:
	# Reuses shared _m_wood_mahogany, _m_granite, _m_green -> +0 extra Draw Calls after batching!
	var p := Node3D.new()
	p.position = pos
	p.scale = Vector3.ONE * s
	parent.add_child(p)
	InteriorVisualUtils.add_cyl(p, Vector3(0.0, 0.22, 0.0), 0.23, 0.16, 0.44, _m_wood_mahogany, true, true, 10)
	InteriorVisualUtils.add_cyl(p, Vector3(0.0, 0.43, 0.0), 0.20, 0.20, 0.02, _m_granite, false, false, 8)
	InteriorVisualUtils.add_cyl(p, Vector3(0.0, 0.62, 0.0), 0.025, 0.038, 0.38, _m_wood_mahogany, false, false, 6)
	for li in range(5):
		var a := float(li) * (TAU / 5.0)
		var lf := InteriorVisualUtils.add_box(p, Vector3(cos(a) * 0.18, 0.86 + float(li % 2) * 0.12, sin(a) * 0.18), Vector3(0.28, 0.04, 0.18), _m_green, false, false)
		lf.rotation = Vector3(0.32 * sin(a), a, 0.32 * cos(a))


func _add_open_interior_door(parent: Node3D, hinge_pos: Vector3, open_yaw: float, leaf_w: float = 1.05, leaf_h: float = 2.26) -> void:
	# Marked no_batch = true as an animated/interactive interior door pivot (swung wide open so zero walkway block!)
	var pivot := Node3D.new()
	pivot.name = "InteriorDoorPivot"
	pivot.position = hinge_pos
	pivot.rotation.y = open_yaw
	pivot.set_meta("no_batch", true)
	parent.add_child(pivot)
	InteriorVisualUtils.add_box(pivot, Vector3(leaf_w * 0.5, leaf_h * 0.5, 0.0), Vector3(leaf_w, leaf_h, 0.05), _m_wood_mahogany, false, false)
	_animated_doors.append(pivot)


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float, seat_height: float = 0.0) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	add_child(m)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"marker": m,
		"transform": m.transform,
		"seat_height": seat_height,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> Node3D:
	var anchor := Marker3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})
	return anchor


func _setup_lighting_and_environment() -> void:
	# Clean Interior Camera3D Environment (NO WorldEnvironment node so Layer 1 outdoor Truong Sa sky stays live!)
	var cam_env := Environment.new()
	cam_env.background_mode = Environment.BG_COLOR
	cam_env.background_color = Color(0.14, 0.12, 0.10)
	cam_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam_env.ambient_light_color = Color(0.88, 0.83, 0.74)
	cam_env.ambient_light_energy = 0.38
	cam_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam_env.tonemap_exposure = 1.06
	cam_env.tonemap_white = 6.0
	cam_env.glow_enabled = false
	if RenderingServer.get_current_rendering_method() != "mobile":
		cam_env.ssao_enabled = true
		cam_env.ssao_radius = 0.85
		cam_env.ssao_intensity = 1.10
	_camera_env = cam_env

	# Strictly 1 Primary Soft-Shadow OmniLight3D + 3 Shadowless Fill Bounce Lights (2x sharper 512px mobile shadow atlas!)
	_l_living = InteriorVisualUtils.add_shadow_omni_light(
		self, Vector3(-0.20, 3.25, 3.10), Color(1.0, 0.93, 0.79), 2.15, 19.0, 2.2, 1.06
	)
	_l_master = InteriorVisualUtils.add_fill_omni_light(
		self, Vector3(6.80, 3.25, -4.10), Color(1.0, 0.89, 0.72), 1.80, 16.5, 1.08
	)
	_l_master.shadow_enabled = false
	_l_west = InteriorVisualUtils.add_fill_omni_light(
		self, Vector3(-7.60, 3.20, -4.20), Color(0.98, 0.96, 0.90), 1.25, 16.0, 1.04
	)
	_l_bath_study = InteriorVisualUtils.add_fill_omni_light(
		self, Vector3(3.20, 3.20, 3.20), Color(0.97, 0.96, 0.92), 1.00, 14.5, 1.05
	)
	for fl: OmniLight3D in [_l_living, _l_master, _l_west, _l_bath_study]:
		fl.light_cull_mask = 2

	# Warm Flush Ceiling Fixtures across all 6 zones + 2 Pre-Batched Spinning Ceiling Fans
	_add_ceiling_lamp(self, Vector3(-8.35, ROOM_H,  4.45), 0.34) # Dining
	_add_ceiling_lamp(self, Vector3(-8.50, ROOM_H, -0.60), 0.28) # Kitchen
	_add_ceiling_lamp(self, Vector3( 0.00, ROOM_H, -1.20), 0.30) # Central Hallway
	_add_ceiling_lamp(self, Vector3(-7.00, ROOM_H, -5.30), 0.32) # Kids Bedroom
	_add_ceiling_lamp(self, Vector3( 0.00, ROOM_H, -5.40), 0.28) # Bathroom
	_add_ceiling_lamp(self, Vector3( 8.35, ROOM_H,  4.20), 0.32) # Home Study Office
	_add_batched_ceiling_fan(self, Vector3(-0.20, ROOM_H, 3.10))
	_add_batched_ceiling_fan(self, Vector3( 7.20, ROOM_H, -4.20))


func _build_port_view_subviewport() -> void:
	# Lightweight 384x216 SubViewport sharing main World3D (own_world_3d = false) capturing REAL Naval Port on Layer 1!
	var vp := SubViewport.new()
	vp.name = "CommanderHomePortViewport"
	vp.size = PORT_VIEW_SIZE
	vp.own_world_3d = false
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.msaa_2d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.mesh_lod_threshold = 3.0
	vp.use_occlusion_culling = false
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	_port_vp = vp

	var cam := Camera3D.new()
	cam.name = "PortViewCamera"
	cam.cull_mask = 1 # Visual Layer 1 ONLY (island, Gerstner ocean, Kilo 636 HQ-182, CQ-01, CSB 8002, live sky!)
	cam.fov = 58.0
	cam.near = 0.25
	cam.far = 4500.0
	cam.current = true
	cam.transform = Transform3D(Basis.IDENTITY, PORT_CAM_BASE_POS).looking_at(PORT_CAM_BASE_TARGET, Vector3.UP)
	vp.add_child(cam)
	_port_cam = cam

	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.albedo_color = Color(0.95, 0.985, 1.0)
	wmat.albedo_texture = vp.get_texture()
	wmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_port_window_mat = wmat


func _build_room_shell_and_partitions() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShellAndPartitions"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 11.0
	var hd := ROOM_D * 0.5 # 8.0
	var wt := 0.36
	var pt := 0.20

	# Sealed Teak Floor (top strictly Y = 0.0, cast_shadow = OFF) & Crisp White Plaster Ceiling (Y = 3.80)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_wood, true, false, "Floor")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_white, true, false, "Ceiling")

	# Exposed Mahogany Ceiling Beams & Perimeter Crown Molding
	for bx: float in [-8.2, -3.0, 3.0, 8.2]:
		InteriorVisualUtils.add_box(shell, Vector3(bx, ROOM_H - 0.10, 0.0), Vector3(0.22, 0.20, ROOM_D), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.06, -hd + 0.05), Vector3(ROOM_W, 0.12, 0.10), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.06,  hd - 0.05), Vector3(ROOM_W, 0.12, 0.10), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.05, ROOM_H - 0.06, 0.0), Vector3(0.10, 0.12, ROOM_D), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.05, ROOM_H - 0.06, 0.0), Vector3(0.10, 0.12, ROOM_D), _m_wood_mahogany, false, true)

	# 4 Sealed Shadow-Casting Outer Perimeter Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, true, "WallEast")

	# Lower Mahogany Wainscoting around perimeter
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.48, -hd + 0.025), Vector3(ROOM_W, 0.96, 0.05), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.48,  hd - 0.025), Vector3(ROOM_W, 0.96, 0.05), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.025, 0.48, 0.0), Vector3(0.05, 0.96, ROOM_D), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.025, 0.48, 0.0), Vector3(0.05, 0.96, ROOM_D), _m_wood_mahogany, false, true)

	# --- INTERNAL PARTITIONS (All doorways >= 1.80m wide; Central Hallway Z[-2.6..+0.7] = 3.30m wide!) ---
	# 1. Kids Bedroom East / Bathroom West Wall: X = -3.0, Z in [-8.0..-2.6]
	InteriorVisualUtils.add_box(shell, Vector3(-3.00, ROOM_H * 0.5, -5.30), Vector3(pt, ROOM_H, 5.40), _m_wall_cream, true, true, "PartKidsBath")

	# 2. Kids Bedroom South Wall: Z = -2.60, X[-11.0..-6.2] & X[-4.4..-3.0] -> Open 1.80m doorway X[-6.2..-4.4]!
	InteriorVisualUtils.add_box(shell, Vector3(-8.60, ROOM_H * 0.5, -2.60), Vector3(4.80, ROOM_H, pt), _m_wall_cream, true, true, "PartKidsSouthW")
	InteriorVisualUtils.add_box(shell, Vector3(-3.70, ROOM_H * 0.5, -2.60), Vector3(1.40, ROOM_H, pt), _m_wall_cream, true, true, "PartKidsSouthE")
	InteriorVisualUtils.add_box(shell, Vector3(-5.30, 3.12, -2.60), Vector3(1.80, 1.36, pt), _m_wall_cream, false, true)
	_add_open_interior_door(shell, Vector3(-6.15, 0.0, -2.72), 1.48, 1.05, 2.28)

	# 3. Bathroom South Wall: Z = -2.80, X[-3.0..-0.9] & X[+0.9..+3.0] -> Open 1.80m doorway X[-0.9..+0.9]!
	InteriorVisualUtils.add_box(shell, Vector3(-1.95, ROOM_H * 0.5, -2.80), Vector3(2.10, ROOM_H, pt), _m_wall_cream, true, true, "PartBathSouthW")
	InteriorVisualUtils.add_box(shell, Vector3( 1.95, ROOM_H * 0.5, -2.80), Vector3(2.10, ROOM_H, pt), _m_wall_cream, true, true, "PartBathSouthE")
	InteriorVisualUtils.add_box(shell, Vector3( 0.00, 3.12, -2.80), Vector3(1.80, 1.36, pt), _m_wall_cream, false, true)

	# 4. Master Bedroom West Wall: X = +3.0, Z[-8.0..-2.4] & Z[-0.6..-0.1] -> Open 1.80m doorway Z[-2.4..-0.6]!
	InteriorVisualUtils.add_box(shell, Vector3(3.00, ROOM_H * 0.5, -5.20), Vector3(pt, ROOM_H, 5.60), _m_wall_cream, true, true, "PartMasterWestN")
	InteriorVisualUtils.add_box(shell, Vector3(3.00, ROOM_H * 0.5, -0.35), Vector3(pt, ROOM_H, 0.50), _m_wall_cream, true, true, "PartMasterWestS")
	InteriorVisualUtils.add_box(shell, Vector3(3.00, 3.12, -1.50), Vector3(pt, 1.36, 1.80), _m_wall_cream, false, true)
	_add_open_interior_door(shell, Vector3(3.12, 0.0, -2.35), 1.40, 1.05, 2.28)

	# 5. Master Bedroom South Wall (also North wall of Trophy alcove & Home Study Office): Z = -0.10, X[+3.0..+11.0]
	InteriorVisualUtils.add_box(shell, Vector3(7.00, ROOM_H * 0.5, -0.10), Vector3(8.00, ROOM_H, pt), _m_wall_cream, true, true, "PartMasterSouth")

	# 6. Home Study Office West Half-Glass Partition: X = +5.60, Z[+2.0..+8.0] (Open 2.10m entry Z[-0.1..+2.0]!)
	InteriorVisualUtils.add_box(shell, Vector3(5.60, 0.48, 5.00), Vector3(0.18, 0.96, 6.00), _m_wood_mahogany, true, true, "StudyKneeWall")
	InteriorVisualUtils.add_box(shell, Vector3(5.60, 3.38, 5.00), Vector3(0.18, 0.84, 6.00), _m_wall_cream, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(5.60, 1.96, 5.00), Vector3(0.04, 1.98, 5.88), _m_glass_clear, true, false, "StudyGlassPartition")
	for mz: float in [2.04, 3.50, 5.00, 6.50, 7.94]:
		InteriorVisualUtils.add_box(shell, Vector3(5.60, 1.96, mz), Vector3(0.12, 2.02, 0.10), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(5.60, 0.98, 5.00), Vector3(0.22, 0.06, 6.04), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(5.60, 2.96, 5.00), Vector3(0.22, 0.08, 6.04), _m_wood_mahogany, false, true)


func _build_spawn_and_exit() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 5.85)
	_spawn_point.rotation = Vector3(0.0, 0.08, 0.0)
	add_child(_spawn_point)

	# South Double Coastal Villa Exit Door ("exit_to_island") at (0.0, 0.0, +7.94)
	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.06)
	add_child(door)

	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.26, 0.0), Vector3(2.04, 2.52, 0.14), _m_white, false, false)
	InteriorVisualUtils.add_box(door, Vector3(-0.45, 1.14, -0.04), Vector3(0.86, 2.26, 0.08), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(door, Vector3( 0.45, 1.14, -0.04), Vector3(0.86, 2.26, 0.08), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(door, Vector3(-0.45, 1.58, -0.08), Vector3(0.54, 0.76, 0.03), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(door, Vector3( 0.45, 1.58, -0.08), Vector3(0.54, 0.76, 0.03), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(door, Vector3(-0.10, 1.04, -0.10), Vector3(0.045, 0.22, 0.045), _m_gold, false, false)
	InteriorVisualUtils.add_box(door, Vector3( 0.10, 1.04, -0.10), Vector3(0.045, 0.22, 0.045), _m_gold, false, false)
	InteriorVisualUtils.add_box(door, Vector3(0.0, 0.014, -0.62), Vector3(1.56, 0.026, 0.80), _m_floor_wood, false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 7.35), 2.6)


func _build_zone1_living_room_and_veranda() -> void:
	# Zone 1: Living Room & Sea Veranda (X[-5.5..+5.5], Z[+0.5..+7.8])
	var living := Node3D.new()
	living.name = "Zone1_LivingRoom"
	add_child(living)

	# Woven patterned living-room rug
	_add_rug_box(living, Vector3(-0.35, 0.0, 3.30), Vector2(5.80, 4.40))

	# Sculpted Teak 3-Seat Sofa at (-0.20, 0.0, +4.35) facing North (-Z) toward VTV1 TV!
	var sx := -0.20
	var sz := 4.35
	InteriorVisualUtils.add_box(living, Vector3(sx, 0.30, sz), Vector3(3.04, 0.18, 0.94), _m_wood_mahogany, true, true, "MainSofa")
	for lx: float in [-1.40, 0.0, 1.40]:
		for lz: float in [-0.38, 0.38]:
			InteriorVisualUtils.add_box(living, Vector3(sx + lx, 0.11, sz + lz), Vector3(0.09, 0.22, 0.09), _m_wood_mahogany, false, true)
	for ax: float in [-1.44, 1.44]:
		InteriorVisualUtils.add_box(living, Vector3(sx + ax, 0.56, sz), Vector3(0.16, 0.44, 0.96), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(living, Vector3(sx, 0.82, sz + 0.41), Vector3(3.04, 0.74, 0.14), _m_wood_mahogany, false, true)
	for ci in range(3):
		var cx := sx - 0.92 + float(ci) * 0.92
		InteriorVisualUtils.add_box(living, Vector3(cx, 0.47, sz - 0.06), Vector3(0.86, 0.18, 0.74), _m_sofa_fabric, false, false)
		InteriorVisualUtils.add_box(living, Vector3(cx, 0.84, sz + 0.25), Vector3(0.85, 0.54, 0.16), _m_sofa_fabric, false, false)
	var pil_l := InteriorVisualUtils.add_box(living, Vector3(sx - 1.12, 0.74, sz + 0.08), Vector3(0.40, 0.36, 0.14), _m_cushion_cream, false, false)
	pil_l.rotation = Vector3(-0.18, 0.24, 0.08)
	var pil_r := InteriorVisualUtils.add_box(living, Vector3(sx + 1.12, 0.74, sz + 0.08), Vector3(0.40, 0.36, 0.14), _m_cushion_gold, false, false)
	pil_r.rotation = Vector3(-0.18, -0.24, -0.08)

	# Matching Sculpted Teak Armchair on West side of rug (-2.75, 0.0, +2.85) facing East (+X)
	InteriorVisualUtils.add_box(living, Vector3(-2.75, 0.30, 2.85), Vector3(0.94, 0.18, 1.08), _m_wood_mahogany, true, true, "Armchair")
	for sz_a: float in [-0.47, 0.47]:
		InteriorVisualUtils.add_box(living, Vector3(-2.75, 0.56, 2.85 + sz_a), Vector3(0.94, 0.44, 0.14), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(living, Vector3(-2.70, 0.47, 2.85), Vector3(0.76, 0.18, 0.80), _m_sofa_fabric, false, false)
	InteriorVisualUtils.add_box(living, Vector3(-3.16, 0.82, 2.85), Vector3(0.14, 0.72, 1.08), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(living, Vector3(-3.00, 0.82, 2.85), Vector3(0.16, 0.52, 0.78), _m_sofa_fabric, false, false)
	InteriorVisualUtils.add_box(living, Vector3(-2.86, 0.72, 2.85), Vector3(0.14, 0.34, 0.38), _m_cushion_cream, false, false)

	# Glass-Top Teak Coffee Table & Lotus Tea Set at (-0.20, 0.0, +2.85)
	InteriorVisualUtils.add_box(living, Vector3(sx, 0.46, 2.85), Vector3(1.72, 0.07, 0.98), _m_wood_mahogany, true, true, "TeaTable")
	InteriorVisualUtils.add_box(living, Vector3(sx, 0.50, 2.85), Vector3(1.48, 0.02, 0.76), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(living, Vector3(sx, 0.18, 2.85), Vector3(1.48, 0.04, 0.76), _m_floor_wood, false, false)
	for lx: float in [-0.76, 0.76]:
		for lz: float in [-0.40, 0.40]:
			InteriorVisualUtils.add_box(living, Vector3(sx + lx, 0.22, 2.85 + lz), Vector3(0.085, 0.44, 0.085), _m_wood_mahogany, false, true)
	# Tea tray, porcelain teapot, 4 teacups & fruit bowl
	InteriorVisualUtils.add_box(living, Vector3(sx - 0.12, 0.525, 2.85), Vector3(0.74, 0.03, 0.48), _m_floor_wood, false, false)
	InteriorVisualUtils.add_cyl(living, Vector3(sx - 0.22, 0.62, 2.83), 0.085, 0.115, 0.16, _m_white, false, false, 12)
	InteriorVisualUtils.add_cyl(living, Vector3(sx - 0.22, 0.71, 2.83), 0.045, 0.050, 0.03, _m_gold, false, false, 8)
	InteriorVisualUtils.add_cyl(living, Vector3(sx + 0.06, 0.61, 2.75), 0.055, 0.055, 0.15, _m_red, false, false, 10)
	for cup_ofs: Vector2 in [Vector2(-0.30, 0.14), Vector2(-0.15, 0.15), Vector2(0.0, 0.14), Vector2(0.14, 0.10)]:
		InteriorVisualUtils.add_cyl(living, Vector3(sx + cup_ofs.x, 0.575, 2.85 + cup_ofs.y), 0.034, 0.028, 0.065, _m_white, false, false, 8)
	InteriorVisualUtils.add_cyl(living, Vector3(sx + 0.52, 0.53, 2.87), 0.16, 0.11, 0.03, _m_white, false, false, 12)
	InteriorVisualUtils.add_cyl(living, Vector3(sx + 0.49, 0.57, 2.85), 0.045, 0.048, 0.055, _m_green, false, false, 8)
	InteriorVisualUtils.add_cyl(living, Vector3(sx + 0.56, 0.57, 2.90), 0.042, 0.046, 0.055, _m_gold, false, false, 8)

	# Low Teak TV Console + Pure CPU VTV1 HD Smart TV against PartBathSouthE right of Bathroom doorway (X=+1.75, Z=-2.44)
	# Strictly clear of Bathroom doorway X[-0.90..+0.90] & Master Bedroom doorway X=+3.00, facing South (+Z) toward Sofa!
	var tv_x := 1.75
	var tv_z := -2.44
	InteriorVisualUtils.add_box(living, Vector3(tv_x, 0.28, tv_z), Vector3(1.62, 0.56, 0.44), _m_wood_mahogany, true, true, "TVConsole")
	InteriorVisualUtils.add_box(living, Vector3(tv_x, 0.58, tv_z), Vector3(1.68, 0.05, 0.48), _m_floor_wood, false, false)
	for dx_t: float in [-0.52, 0.0, 0.52]:
		InteriorVisualUtils.add_box(living, Vector3(tv_x + dx_t, 0.34, tv_z + 0.23), Vector3(0.14, 0.03, 0.03), _m_gold, false, false)
	# TV stand base flush on console top (Y=0.605), neck & slim bezel lowered uniformly by -0.055m
	InteriorVisualUtils.add_box(living, Vector3(tv_x, 0.625, tv_z), Vector3(0.44, 0.04, 0.22), _m_granite, false, false)
	InteriorVisualUtils.add_box(living, Vector3(tv_x, 0.725, tv_z), Vector3(0.14, 0.20, 0.08), _m_granite, false, false)
	InteriorVisualUtils.add_box(living, Vector3(tv_x, 1.165, tv_z), Vector3(1.48, 0.88, 0.06), _m_granite, false, false)
	_build_vtv1_tv_screen(living, Vector3(tv_x, 1.165, tv_z + 0.04), Vector2(1.40, 0.80))

	# Trophy Cabinet ("Tu Ky Vat Thu Truong") against Master South Wall (X=+4.25, Z=+0.38, facing South +Z)
	_build_trophy_cabinet(living, Vector3(4.25, 0.0, 0.38))

	# Grand Family Photo Frame ("Quoc Thong · Phuong Anh · Quoc Minh · Minh Anh") on Hallway Focal Wall (-1.95, ..., -2.68)
	_build_family_photo_feature_wall(living, Vector3(-1.95, 0.0, -2.68))

	# Living Room Slots & Interactables (preserves sit_tea for SitChillController!)
	_register_interactable("brew_tea", "[E] Uống trà sen & Trò chuyện cùng Phương Anh", Vector3(sx, 0.65, 2.85), 2.6)
	_register_slot("sit_tea", "drink_tea", Vector3(sx, 0.0, 4.18), 0.0, 0.535)
	_register_slot("sofa_wife", "sit_talk", Vector3(sx - 0.92, 0.0, 4.18), 0.0, 0.535)
	_register_slot("sofa_kid", "sit_chair", Vector3(sx + 0.92, 0.0, 4.18), 0.0, 0.535)
	_register_slot("armchair", "sit_talk", Vector3(-2.60, 0.0, 2.85), -PI * 0.5, 0.535)


func _build_vtv1_tv_screen(parent: Node3D, pos: Vector3, screen_size: Vector2) -> void:
	# Pure CPU 256x160 ImageTexture VTV1 Bien Dao screen (0 SubViewport -> reclaims ~13 MB Metal VRAM!)
	_tv_bg = _build_vtv1_template_image()
	_tv_img = Image.create(TV_VIEW_W, TV_VIEW_H, false, Image.FORMAT_RGBA8)
	_tv_img.copy_from(_tv_bg)
	_tv_tex = ImageTexture.create_from_image(_tv_img)

	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color.WHITE
	smat.albedo_texture = _tv_tex
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_tv_screen_mat = smat

	var qm := QuadMesh.new()
	qm.size = screen_size
	qm.material = smat
	var mi := MeshInstance3D.new()
	mi.name = "VTV1ScreenMesh"
	mi.mesh = qm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	parent.add_child(mi)
	_tv_screen_mesh = mi


func _build_vtv1_template_image() -> Image:
	var img := Image.create(TV_VIEW_W, TV_VIEW_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.065, 0.175, 0.325, 1.0))
	# Top VTV1 HD header bar
	img.fill_rect(Rect2i(0, 0, TV_VIEW_W, 24), Color(0.042, 0.112, 0.225, 1.0))
	img.fill_rect(Rect2i(6, 4, 50, 16), Color(0.84, 0.10, 0.12, 1.0))
	_tv_draw_text_5x7(img, "VTV1 HD", 10, 9, Color(1.0, 1.0, 1.0, 1.0))
	_tv_draw_text_5x7(img, "TRỰC TIẾP", 74, 9, Color(0.95, 0.97, 1.0, 1.0))

	# Left East Sea & Truong Sa forecast graphic panel
	img.fill_rect(Rect2i(6, 28, 114, 102), Color(0.095, 0.295, 0.505, 1.0))
	_tv_draw_rect_outline(img, 6, 28, 114, 102, Color(0.42, 0.74, 0.96, 1.0))
	for gx in [36, 63, 90]:
		img.fill_rect(Rect2i(gx, 46, 1, 56), Color(0.14, 0.38, 0.60, 1.0))
	for gy in [58, 76, 94]:
		img.fill_rect(Rect2i(12, gy, 102, 1), Color(0.14, 0.38, 0.60, 1.0))
	# Distant Spratly islets accents
	_img_fill_circle(img, 42, 66, 2, Color(0.45, 0.88, 0.72, 1.0))
	_img_fill_circle(img, 84, 64, 2, Color(0.45, 0.88, 0.72, 1.0))
	_img_fill_circle(img, 78, 90, 2, Color(0.45, 0.88, 0.72, 1.0))
	_tv_draw_text_5x7(img, "BIỂN ĐÔNG · TS", 14, 34, Color(0.94, 0.99, 1.0, 1.0))
	_tv_draw_text_5x7(img, "TRƯỜNG SA LỚN", 24, 105, Color(1.0, 0.95, 0.58, 1.0))

	# Right Broadcast News Studio card
	img.fill_rect(Rect2i(126, 28, 124, 102), Color(0.115, 0.325, 0.545, 1.0))
	img.fill_rect(Rect2i(126, 28, 124, 18), Color(0.82, 0.14, 0.16, 1.0))
	_tv_draw_rect_outline(img, 126, 28, 124, 102, Color(0.42, 0.74, 0.96, 1.0))
	_tv_draw_text_5x7(img, "BẢN TIN BIỂN ĐẢO", 136, 34, Color(1.0, 0.96, 0.84, 1.0))
	_tv_draw_text_5x7(img, "ĐẢO TRƯỜNG SA LỚN:", 132, 53, Color(0.80, 0.94, 1.0, 1.0))
	_tv_draw_text_5x7(img, "QUÂN DÂN VỮNG BỀN", 132, 84, Color(0.66, 0.96, 0.78, 1.0))

	# Bottom red-gold news ticker strip
	img.fill_rect(Rect2i(0, 134, TV_VIEW_W, 2), Color(1.0, 0.86, 0.22, 1.0))
	img.fill_rect(Rect2i(0, 136, TV_VIEW_W, 24), Color(0.76, 0.09, 0.11, 1.0))
	return img


static func _tv_put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _tv_draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, 1), col)
	img.fill_rect(Rect2i(x, y + h - 1, w, 1), col)
	img.fill_rect(Rect2i(x, y, 1, h), col)
	img.fill_rect(Rect2i(x + w - 1, y, 1, h), col)


static func _tv_draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var steps := 24
	for i in range(steps):
		var a := float(i) * (TAU / float(steps))
		var px := cx + int(round(cos(a) * float(r)))
		var py := cy + int(round(sin(a) * float(r)))
		_tv_put_px(img, px, py, col)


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


func _build_trophy_cabinet(parent: Node3D, cab_pos: Vector3) -> void:
	var cab := Node3D.new()
	cab.name = "CommanderTrophyCabinet"
	cab.position = cab_pos
	parent.add_child(cab)

	InteriorVisualUtils.add_box(cab, Vector3(0.0, 0.36, 0.0), Vector3(2.24, 0.72, 0.70), _m_wood_mahogany, true, true, "TrophyCabinetBase")
	for dx: float in [-0.72, 0.0, 0.72]:
		InteriorVisualUtils.add_box(cab, Vector3(dx, 0.42, 0.365), Vector3(0.14, 0.03, 0.03), _m_gold, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.56, -0.32), Vector3(2.24, 1.68, 0.07), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(cab, Vector3(-1.08, 1.56, 0.0), Vector3(0.08, 1.68, 0.68), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(cab, Vector3( 1.08, 1.56, 0.0), Vector3(0.08, 1.68, 0.68), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 2.38, 0.0), Vector3(2.36, 0.12, 0.76), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.38, 0.0), Vector3(2.08, 0.035, 0.58), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 2.28, 0.04), Vector3(1.96, 0.04, 0.08), _m_lamp_glow, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.56, 0.33), Vector3(2.08, 1.58, 0.025), _m_glass_clear, false, false)

	# Centerpiece: Scaled-Down Kilo 636 (HQ-182) Submarine Miniature (~1.05m) on Brass Plinth
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.435, 0.02), Vector3(1.16, 0.07, 0.32), _m_floor_wood, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.435, 0.185), Vector3(0.42, 0.05, 0.02), _m_gold, false, false)
	for px: float in [-0.30, 0.30]:
		InteriorVisualUtils.add_box(cab, Vector3(px, 1.53, 0.02), Vector3(0.05, 0.14, 0.12), _m_gold, false, false)
	var mini := Kilo636Builder.spawn_trophy_miniature(cab, Vector3(0.0, 1.58, 0.02), -PI * 0.5, 1.05)
	if mini != null:
		mini.set_meta("no_batch", true)

	# Brass Cup, Mainland Letters & Naval Medal Case on lower display deck
	InteriorVisualUtils.add_cyl(cab, Vector3(-0.74, 0.90, 0.04), 0.085, 0.05, 0.24, _m_gold, false, false, 10)
	InteriorVisualUtils.add_cyl(cab, Vector3(-0.74, 0.76, 0.04), 0.105, 0.115, 0.06, _m_wood_mahogany, false, true, 10)
	for li in range(4):
		InteriorVisualUtils.add_box(cab, Vector3(0.70, 0.75 + float(li) * 0.03, 0.04), Vector3(0.30, 0.024, 0.20), _m_white, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.70, 0.82, 0.04), Vector3(0.04, 0.14, 0.21), _m_red, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.05, 0.77, 0.06), Vector3(0.34, 0.07, 0.40), _m_red, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.05, 0.81, 0.06), Vector3(0.12, 0.015, 0.12), _m_gold, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.74, 1.84, -0.14), Vector3(0.38, 0.28, 0.06), _m_red, false, false)
	InteriorVisualUtils.add_cyl(cab, Vector3(0.74, 1.84, -0.09), 0.075, 0.075, 0.03, _m_gold, false, false, 10)

	_register_interactable("trophy_cabinet", "[E] Xem Tủ Kỷ Vật & Nhật Ký", cab_pos + Vector3(0.0, 1.25, 0.72), 2.7)


func _build_family_photo_texture() -> ImageTexture:
	# Crisp 256x160 CPU-painted sunlit coastal portrait of Quoc Thong, Phuong Anh, Quoc Minh & Minh Anh (160 KB VRAM!)
	var w := 256
	var h := 160
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Warm Truong Sa tropical sky & turquoise ocean horizon + golden sandy beach
	for y in range(h):
		var t := float(y) / float(h)
		var col: Color
		if t < 0.56:
			col = Color(0.28, 0.62, 0.90).lerp(Color(0.86, 0.93, 0.98), t / 0.56)
		elif t < 0.74:
			col = Color(0.09, 0.44, 0.68).lerp(Color(0.18, 0.62, 0.76), (t - 0.56) / 0.18)
		else:
			col = Color(0.88, 0.80, 0.64).lerp(Color(0.78, 0.68, 0.52), (t - 0.74) / 0.26)
		for x in range(w):
			img.set_pixel(x, y, col)
	# Golden morning sun & distant sovereignty stele silhouette
	_img_fill_circle(img, 212, 34, 15, Color(1.0, 0.94, 0.66))
	_img_fill_rect(img, 24, 62, 10, 32, Color(0.90, 0.88, 0.84))
	_img_fill_rect(img, 26, 56, 6, 6, Color(0.84, 0.16, 0.14))

	# 4 Family Figures standing together on Truong Sa beach:
	# 1. Quoc Thong (tall, ceremonial white naval uniform + gold epaulettes + peaked cap)
	_img_draw_person(img, 86, 146, 56, 22, Color(0.95, 0.96, 0.98), Color(0.12, 0.22, 0.38), Color(0.92, 0.76, 0.62), Color(0.10, 0.10, 0.12), true)
	# 2. Phuong Anh (graceful pearl-cyan Vietnamese ao dai)
	_img_draw_person(img, 128, 146, 50, 19, Color(0.34, 0.68, 0.82), Color(0.94, 0.96, 0.98), Color(0.94, 0.80, 0.68), Color(0.08, 0.07, 0.08), false)
	# 3. Quoc Minh (older son, naval blue-white striped shirt)
	_img_draw_person(img, 164, 148, 38, 15, Color(0.18, 0.42, 0.72), Color(0.22, 0.28, 0.36), Color(0.93, 0.78, 0.64), Color(0.10, 0.09, 0.09), false)
	# 4. Minh Anh (younger daughter, sunny yellow coastal dress)
	_img_draw_person(img, 192, 150, 31, 13, Color(0.96, 0.76, 0.24), Color(0.96, 0.76, 0.24), Color(0.95, 0.80, 0.68), Color(0.09, 0.08, 0.08), false)

	# Crisp inner cream mat border
	for x in range(w):
		for b in range(6):
			img.set_pixel(x, b, Color(0.96, 0.93, 0.86))
			img.set_pixel(x, h - 1 - b, Color(0.96, 0.93, 0.86))
	for y in range(h):
		for b in range(6):
			img.set_pixel(b, y, Color(0.96, 0.93, 0.86))
			img.set_pixel(w - 1 - b, y, Color(0.96, 0.93, 0.86))

	return ImageTexture.create_from_image(img)


func _img_fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for y in range(maxi(y0, 0), mini(y0 + rh, h)):
		for x in range(maxi(x0, 0), mini(x0 + rw, w)):
			img.set_pixel(x, y, col)


func _img_fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var r2 := r * r
	for y in range(maxi(cy - r, 0), mini(cy + r + 1, h)):
		for x in range(maxi(cx - r, 0), mini(cx + r + 1, w)):
			var dx := x - cx
			var dy := y - cy
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, col)


func _img_draw_person(
	img: Image,
	cx: int,
	foot_y: int,
	body_h: int,
	body_w: int,
	top_col: Color,
	bot_col: Color,
	skin_col: Color,
	hair_col: Color,
	has_officer_cap: bool
) -> void:
	var half_w := body_w >> 1
	var legs_h := int(float(body_h) * 0.44)
	var torso_h := body_h - legs_h
	var waist_y := foot_y - legs_h
	var sh_y := waist_y - torso_h
	var head_r := maxi(int(float(body_w) * 0.38), 5)
	_img_fill_rect(img, cx - half_w + 2, waist_y, body_w - 4, legs_h, bot_col)
	_img_fill_rect(img, cx - half_w, sh_y, body_w, torso_h, top_col)
	_img_fill_circle(img, cx, sh_y - head_r - 1, head_r, skin_col)
	_img_fill_rect(img, cx - head_r, sh_y - head_r * 2 - 2, head_r * 2, head_r - 1, hair_col)
	if has_officer_cap:
		_img_fill_rect(img, cx - half_w, sh_y, 5, 3, Color(0.92, 0.76, 0.22))
		_img_fill_rect(img, cx + half_w - 5, sh_y, 5, 3, Color(0.92, 0.76, 0.22))
		_img_fill_rect(img, cx - head_r - 2, sh_y - head_r * 2 - 4, head_r * 2 + 4, 4, Color(0.96, 0.97, 0.99))
		_img_fill_rect(img, cx - head_r, sh_y - head_r * 2, head_r * 2, 2, Color(0.12, 0.16, 0.22))


func _build_family_photo_feature_wall(parent: Node3D, base_pos: Vector3) -> void:
	# Wall-mounted Family Photo Gallery Frame + Mainland Letters Console Table on Hallway Focal Wall (facing South +Z)
	var fw_root := Node3D.new()
	fw_root.name = "FamilyPhotoGalleryWall"
	fw_root.position = base_pos
	parent.add_child(fw_root)

	# Warm golden picture lamp bar above portrait
	InteriorVisualUtils.add_box(fw_root, Vector3(0.0, 2.52, 0.14), Vector3(1.10, 0.04, 0.14), _m_gold, false, false)
	InteriorVisualUtils.add_box(fw_root, Vector3(0.0, 2.49, 0.16), Vector3(0.98, 0.025, 0.06), _m_lamp_glow, false, false)

	# Ornate Gold & Mahogany Frame (1.52m x 0.96m) centered at Y = 1.92
	var pw := 1.44
	var ph := 0.90
	var py := 1.92
	InteriorVisualUtils.add_box(fw_root, Vector3(0.0, py, 0.02), Vector3(pw + 0.14, ph + 0.14, 0.04), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(fw_root, Vector3(0.0, py + ph * 0.5 + 0.03, 0.045), Vector3(pw + 0.08, 0.05, 0.04), _m_gold, false, false)
	InteriorVisualUtils.add_box(fw_root, Vector3(0.0, py - ph * 0.5 - 0.03, 0.045), Vector3(pw + 0.08, 0.05, 0.04), _m_gold, false, false)
	InteriorVisualUtils.add_box(fw_root, Vector3(-pw * 0.5 - 0.03, py, 0.045), Vector3(0.05, ph, 0.04), _m_gold, false, false)
	InteriorVisualUtils.add_box(fw_root, Vector3( pw * 0.5 + 0.03, py, 0.045), Vector3(0.05, ph, 0.04), _m_gold, false, false)

	_family_photo_tex = _build_family_photo_texture()
	_family_photo_mat = StandardMaterial3D.new()
	_family_photo_mat.albedo_color = Color(0.98, 0.98, 0.97)
	_family_photo_mat.albedo_texture = _family_photo_tex
	_family_photo_mat.roughness = 0.36
	_family_photo_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var pqm := QuadMesh.new()
	pqm.size = Vector2(pw, ph)
	pqm.material = _family_photo_mat
	var pmi := MeshInstance3D.new()
	pmi.name = "FamilyPhotoCanvasMesh"
	pmi.mesh = pqm
	pmi.position = Vector3(0.0, py, 0.048)
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pmi.set_meta("no_batch", true)
	fw_root.add_child(pmi)
	_family_photo_mesh = pmi

	# Crisp Brass Nameplate + Label3D beneath family portrait
	InteriorVisualUtils.add_box(fw_root, Vector3(0.0, 1.32, 0.03), Vector3(1.56, 0.16, 0.03), _m_wood_mahogany, false, false)
	var lbl := Label3D.new()
	lbl.name = "FamilyPhotoNameplate"
	lbl.text = "Quốc Thông · Phương Anh · Quốc Minh · Minh Anh"
	lbl.position = Vector3(0.0, 1.32, 0.058)
	lbl.font_size = 24
	lbl.pixel_size = 0.0020
	lbl.outline_size = 4
	lbl.modulate = Color(1.0, 0.94, 0.48)
	lbl.outline_modulate = Color(0.08, 0.05, 0.03, 0.92)
	lbl.shaded = false
	lbl.double_sided = false
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fw_root.add_child(lbl)

	# Slender Teak Letter Console Table beneath photo (0.36m deep -> keeps 2.8m wide hallway clear!)
	InteriorVisualUtils.add_box(fw_root, Vector3(0.0, 0.78, 0.22), Vector3(1.58, 0.06, 0.36), _m_wood_mahogany, true, true, "FamilyLetterConsole")
	for lx: float in [-0.70, 0.70]:
		InteriorVisualUtils.add_box(fw_root, Vector3(lx, 0.38, 0.22), Vector3(0.06, 0.76, 0.30), _m_wood_mahogany, false, true)
	# Stack of handwritten family letters + flower vase
	for li in range(3):
		InteriorVisualUtils.add_box(fw_root, Vector3(-0.34, 0.83 + float(li) * 0.022, 0.22), Vector3(0.28, 0.018, 0.20), _m_white, false, false)
	InteriorVisualUtils.add_box(fw_root, Vector3(-0.34, 0.86, 0.22), Vector3(0.035, 0.08, 0.21), _m_red, false, false)
	InteriorVisualUtils.add_cyl(fw_root, Vector3(0.42, 0.94, 0.22), 0.07, 0.09, 0.24, _m_white, false, false, 10)
	InteriorVisualUtils.add_cyl(fw_root, Vector3(0.42, 1.12, 0.22), 0.14, 0.06, 0.16, _m_green, false, false, 8)

	_register_interactable("family_photo_letter", "[E] Đọc Thư & Xem Ảnh Gia Đình", base_pos + Vector3(0.0, 1.35, 0.88), 2.7)


func _build_zone2_kitchen_and_family_dining() -> void:
	# Zone 2: Kitchen & 4-Seat Family Dining (X[-10.8..-5.8], Z[-2.5..+7.5])
	var kit := Node3D.new()
	kit.name = "Zone2_KitchenAndDining"
	add_child(kit)

	# Ceramic tiled kitchen floor & glossy tiled backsplash flush into NW corner (0cm wall/corner gap!)
	InteriorVisualUtils.add_box(kit, Vector3(-8.49, 0.010, -0.375), Vector3(4.98, 0.020, 4.25), _m_tile_bath, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-8.63, 1.38, -2.48), Vector3(4.66, 0.92, 0.04), _m_tile_bath, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-10.94, 1.38, -0.425), Vector3(0.04, 0.92, 4.15), _m_tile_bath, false, false)

	# L-Shaped Lower Teak Cabinetry & Dark Granite Countertop (height 0.90m, sealed flush into NW corner, 0cm gap!)
	InteriorVisualUtils.add_box(kit, Vector3(-8.765, 0.44, -2.08), Vector3(2.57, 0.88, 0.84), _m_floor_wood, true, false, "KitchenCounterN")
	InteriorVisualUtils.add_box(kit, Vector3(-8.73, 0.91, -2.07), Vector3(2.58, 0.06, 0.90), _m_granite, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-10.50, 0.44, -0.375), Vector3(0.90, 0.88, 4.25), _m_floor_wood, true, false, "KitchenCounterW")
	InteriorVisualUtils.add_box(kit, Vector3(-10.49, 0.91, -0.365), Vector3(0.94, 0.06, 4.31), _m_granite, false, false)
	for kx: float in [-9.40, -8.80, -8.20]:
		InteriorVisualUtils.add_box(kit, Vector3(kx, 0.66, -1.645), Vector3(0.14, 0.025, 0.03), _m_gold, false, false)

	# Upper Wall-Mounted Cabinets + Under-Cabinet LED Task Strip
	InteriorVisualUtils.add_box(kit, Vector3(-8.80, 2.30, -2.28), Vector3(2.52, 0.84, 0.42), _m_floor_wood, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-8.80, 1.86, -2.18), Vector3(2.30, 0.025, 0.05), _m_lamp_glow, false, false)

	# Double-Door Family Refrigerator at (-6.98, 0.0, -2.04) — safely West of Kids Bedroom door (X[-6.2..-4.4])!
	InteriorVisualUtils.add_box(kit, Vector3(-6.98, 0.98, -2.04), Vector3(0.88, 1.96, 0.78), _m_white, true, false, "FamilyFridge")
	InteriorVisualUtils.add_box(kit, Vector3(-6.98, 1.38, -1.64), Vector3(0.86, 0.03, 0.03), _m_granite, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-6.98, 0.98, -1.64), Vector3(0.03, 1.88, 0.03), _m_granite, false, false)
	for fh: float in [-7.08, -6.88]:
		InteriorVisualUtils.add_box(kit, Vector3(fh, 1.16, -1.62), Vector3(0.03, 0.36, 0.04), _m_steel, false, false)
		InteriorVisualUtils.add_box(kit, Vector3(fh, 1.56, -1.62), Vector3(0.03, 0.24, 0.04), _m_steel, false, false)
	# Kids colorful fridge magnets
	InteriorVisualUtils.add_box(kit, Vector3(-7.22, 1.62, -1.635), Vector3(0.10, 0.12, 0.015), _m_red, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-6.74, 1.68, -1.635), Vector3(0.12, 0.10, 0.015), _m_gold, false, false)

	# Recessed Stainless Sink & Gooseneck Faucet on West Counter
	InteriorVisualUtils.add_box(kit, Vector3(-10.42, 0.945, -1.15), Vector3(0.56, 0.02, 0.76), _m_steel, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-10.42, 0.938, -1.15), Vector3(0.44, 0.03, 0.64), _m_granite, false, false)
	InteriorVisualUtils.add_cyl(kit, Vector3(-10.72, 1.12, -1.15), 0.018, 0.022, 0.34, _m_steel, false, false, 8)
	var f_arc := InteriorVisualUtils.add_cyl(kit, Vector3(-10.62, 1.28, -1.15), 0.016, 0.016, 0.22, _m_steel, false, false, 8)
	f_arc.rotation.z = PI * 0.5

	# 2-Burner Induction Cooktop + Stainless Soup Pot & Frying Pan on North Counter
	InteriorVisualUtils.add_box(kit, Vector3(-8.80, 0.955, -2.04), Vector3(0.96, 0.04, 0.58), _m_granite, false, false)
	InteriorVisualUtils.add_cyl(kit, Vector3(-9.04, 1.09, -2.04), 0.16, 0.15, 0.22, _m_steel, false, false, 12)
	InteriorVisualUtils.add_cyl(kit, Vector3(-9.04, 1.21, -2.04), 0.165, 0.165, 0.025, _m_steel, false, false, 12)
	InteriorVisualUtils.add_cyl(kit, Vector3(-8.54, 1.02, -2.04), 0.15, 0.13, 0.065, _m_granite, false, false, 12)

	# Cutting Board, Fresh Island Fish & Green Vegetables Basket on West Counter
	InteriorVisualUtils.add_box(kit, Vector3(-10.40, 0.955, 0.95), Vector3(0.36, 0.03, 0.48), _m_floor_wood, false, false)
	InteriorVisualUtils.add_cyl(kit, Vector3(-10.40, 1.04, 0.15), 0.26, 0.20, 0.18, _m_floor_wood, false, false, 10)
	for vi in range(3):
		InteriorVisualUtils.add_cyl(kit, Vector3(-10.42 + float(vi) * 0.05, 1.15, 0.10 + float(vi - 1) * 0.08), 0.08, 0.09, 0.12, _m_green, false, false, 8)
	InteriorVisualUtils.add_cyl(kit, Vector3(-10.40, 0.96, -0.45), 0.18, 0.14, 0.03, _m_white, false, false, 10)
	var fish := InteriorVisualUtils.add_cyl(kit, Vector3(-10.40, 1.01, -0.45), 0.04, 0.06, 0.30, _m_steel, false, false, 8)
	fish.rotation.x = PI * 0.5

	_register_interactable("cook_meal", DEFAULT_KITCHEN_PROMPT, Vector3(-8.80, 1.05, -1.15), 2.7)
	_register_slot("cook", "cook", Vector3(-8.80, 0.0, -1.15), 0.0)

	# --- 4-Seat Teak Family Dining Table (X = -8.35, Z = +4.45) overlooking South Port-View Window! ---
	var dx := -8.35
	var dz := 4.45
	InteriorVisualUtils.add_box(kit, Vector3(dx, 0.76, dz), Vector3(1.94, 0.07, 1.14), _m_wood_mahogany, true, true, "FamilyDiningTable")
	for tlx: float in [-0.84, 0.84]:
		for tlz: float in [-0.46, 0.46]:
			InteriorVisualUtils.add_box(kit, Vector3(dx + tlx, 0.37, dz + tlz), Vector3(0.085, 0.74, 0.085), _m_wood_mahogany, false, true)

	# Rich Vietnamese Family Meal Spread resting flush on table top Y = 0.795 (all shared materials -> +0 DC, +0 MB!):
	# 1. Steaming Sour Fish Soup Bowl ("Canh chua ca bien") at table center
	var ty := 0.795
	InteriorVisualUtils.add_cyl(kit, Vector3(dx, ty + 0.068, dz), 0.19, 0.14, 0.135, _m_white, false, false, 12)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx, ty + 0.122, dz), 0.165, 0.165, 0.018, _m_cushion_gold, false, false, 10)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx - 0.045, ty + 0.134, dz + 0.025), 0.036, 0.036, 0.014, _m_red, false, false, 8)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.045, ty + 0.134, dz - 0.030), 0.032, 0.032, 0.014, _m_green, false, false, 8)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.010, ty + 0.134, dz + 0.045), 0.028, 0.028, 0.014, _m_green, false, false, 8)
	# Ladle rests cleanly on SE (+X/+Z) bowl rim leaning away from North (-Z) birthday cake spot!
	var soup_ladle := InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.096, ty + 0.157, dz + 0.167), 0.009, 0.010, 0.22, _m_steel, false, false, 6)
	soup_ladle.rotation = Vector3(0.71, 0.52, 0.0)

	# 2. Ceramic Clay-Pot Braised Fish ("Ca kho to") on East center
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.37, ty + 0.056, dz + 0.05), 0.150, 0.128, 0.112, _m_wood_mahogany, false, false, 12)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.37, ty + 0.110, dz + 0.05), 0.158, 0.150, 0.018, _m_granite, false, false, 12)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.37, ty + 0.105, dz + 0.05), 0.132, 0.132, 0.020, _m_cushion_gold, false, false, 10)
	InteriorVisualUtils.add_box(kit, Vector3(dx + 0.34, ty + 0.120, dz + 0.03), Vector3(0.085, 0.022, 0.052), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(dx + 0.41, ty + 0.120, dz + 0.07), Vector3(0.078, 0.022, 0.048), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.38, ty + 0.132, dz + 0.04), 0.018, 0.018, 0.010, _m_red, false, false, 6)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.35, ty + 0.132, dz + 0.07), 0.022, 0.022, 0.010, _m_green, false, false, 6)

	# 3. Stir-Fried Morning Glory ("Rau muong xao toi") on West center
	InteriorVisualUtils.add_cyl(kit, Vector3(dx - 0.38, ty + 0.018, dz - 0.04), 0.185, 0.140, 0.036, _m_white, false, false, 12)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx - 0.38, ty + 0.052, dz - 0.04), 0.135, 0.148, 0.045, _m_green, false, false, 10)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx - 0.39, ty + 0.076, dz - 0.03), 0.085, 0.105, 0.026, _m_green, false, false, 8)
	InteriorVisualUtils.add_box(kit, Vector3(dx - 0.35, ty + 0.088, dz - 0.05), Vector3(0.028, 0.012, 0.022), _m_cushion_cream, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(dx - 0.41, ty + 0.086, dz - 0.02), Vector3(0.024, 0.012, 0.020), _m_cushion_cream, false, false)

	# 4. Small Fish Sauce Dipping Bowl ("Nuoc mam ot") & Iced Tea Pitcher
	InteriorVisualUtils.add_cyl(kit, Vector3(dx - 0.02, ty + 0.017, dz + 0.25), 0.056, 0.040, 0.034, _m_white, false, false, 10)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx - 0.02, ty + 0.030, dz + 0.25), 0.044, 0.044, 0.008, _m_cushion_gold, false, false, 8)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx - 0.02, ty + 0.035, dz + 0.25), 0.012, 0.012, 0.006, _m_red, false, false, 6)
	InteriorVisualUtils.add_cyl(kit, Vector3(dx + 0.72, ty + 0.102, dz - 0.24), 0.065, 0.080, 0.20, _m_glass_clear, false, false, 10)

	# 5. 4 Neat Rice Bowls + Fluffed White Rice + Chopsticks ("Dua") for the 4-person family
	for b_pt: Vector2 in [Vector2(-0.50, -0.36), Vector2(0.50, -0.36), Vector2(-0.50, 0.36), Vector2(0.50, 0.36)]:
		var bx_r := dx + b_pt.x
		var bz_r := dz + b_pt.y
		InteriorVisualUtils.add_cyl(kit, Vector3(bx_r, ty + 0.033, bz_r), 0.075, 0.048, 0.066, _m_white, false, false, 10)
		InteriorVisualUtils.add_cyl(kit, Vector3(bx_r, ty + 0.062, bz_r), 0.056, 0.068, 0.026, _m_cushion_cream, false, false, 8)
		# Porcelain chopstick rest + twin mahogany chopsticks beside each bowl
		var cs_side := 1.0 if b_pt.y > 0.0 else -1.0
		var cx_st := bx_r + cs_side * 0.125
		InteriorVisualUtils.add_box(kit, Vector3(cx_st, ty + 0.008, bz_r), Vector3(0.042, 0.014, 0.018), _m_white, false, false)
		InteriorVisualUtils.add_box(kit, Vector3(cx_st - 0.008, ty + 0.018, bz_r), Vector3(0.008, 0.008, 0.21), _m_wood_mahogany, false, false)
		InteriorVisualUtils.add_box(kit, Vector3(cx_st + 0.008, ty + 0.018, bz_r), Vector3(0.008, 0.008, 0.21), _m_wood_mahogany, false, false)

	# 4 Matching Teak Dining Chairs (North pair facing South, South pair facing North)
	var chair_specs: Array[Array] = [
		[Vector3(dx - 0.50, 0.0, dz - 0.88), PI],
		[Vector3(dx + 0.50, 0.0, dz - 0.88), PI],
		[Vector3(dx - 0.50, 0.0, dz + 0.88), 0.0],
		[Vector3(dx + 0.50, 0.0, dz + 0.88), 0.0],
	]
	for cs in chair_specs:
		_add_teak_chair(kit, cs[0] as Vector3, float(cs[1]), 0.47)

	# 3 Family Dining NPC Slots + 4th Commander Chair Slot + Family Dinner Scene Interactable
	_register_slot("dining_wife", "eat_meal", Vector3(dx - 0.50, 0.0, dz - 0.85), PI, 0.47)
	_register_slot("dining_son", "eat_meal", Vector3(dx + 0.50, 0.0, dz - 0.85), PI, 0.47)
	_register_slot("dining_daughter", "eat_meal", Vector3(dx + 0.50, 0.0, dz + 0.85), 0.0, 0.47)
	_register_slot("dining_commander", "eat_meal", Vector3(-8.85, 0.0, 5.30), 0.0, 0.47)
	_register_interactable("commander_family_meal", "[E] Quây quần Bữa Cơm Gia Đình", Vector3(dx, 0.85, dz), 2.7)


func _add_teak_chair(parent: Node3D, pos: Vector3, rot_y: float, seat_h: float = 0.47) -> void:
	# Local -Z is forward (facing direction of seated character!)
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = rot_y
	parent.add_child(ch)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, seat_h - 0.03, 0.0), Vector3(0.48, 0.06, 0.46), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, seat_h + 0.015, 0.0), Vector3(0.42, 0.04, 0.40), _m_cushion_cream, false, false)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, seat_h + 0.28, 0.21), Vector3(0.48, 0.54, 0.05), _m_wood_mahogany, false, true)
	for lx: float in [-0.20, 0.20]:
		for lz: float in [-0.19, 0.19]:
			InteriorVisualUtils.add_box(ch, Vector3(lx, (seat_h - 0.03) * 0.5, lz), Vector3(0.05, seat_h - 0.03, 0.05), _m_wood_mahogany, false, true)


func _build_zone3_master_bedroom() -> void:
	# Zone 3: Master Bedroom - Quoc Thong & Phuong Anh (X[+3.2..+10.8], Z[-7.8..-0.2])
	var master := Node3D.new()
	master.name = "Zone3_MasterBedroom"
	add_child(master)

	_add_rug_box(master, Vector3(7.65, 0.0, -4.35), Vector2(4.40, 3.80))

	# King-Size Teak Double Bed against East Wall (center (+9.65, 0.0, -4.35), 2.34m x 2.14m)
	var bx := 9.65
	var bz := -4.35
	InteriorVisualUtils.add_box(master, Vector3(bx, 0.25, bz), Vector3(2.34, 0.42, 2.14), _m_wood_mahogany, true, true, "MasterDoubleBed")
	InteriorVisualUtils.add_box(master, Vector3(bx + 1.15, 0.86, bz), Vector3(0.14, 1.32, 2.22), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(master, Vector3(bx - 1.14, 0.44, bz), Vector3(0.10, 0.56, 2.18), _m_wood_mahogany, false, true)
	# Mattress, crisp white sheets, navy quilt, gold bolster & twin pillow pairs
	InteriorVisualUtils.add_box(master, Vector3(bx - 0.02, 0.56, bz), Vector3(2.18, 0.24, 2.00), _m_cushion_cream, false, false)
	InteriorVisualUtils.add_box(master, Vector3(bx - 0.36, 0.70, bz), Vector3(1.48, 0.09, 2.04), _m_sofa_fabric, false, false)
	InteriorVisualUtils.add_box(master, Vector3(bx + 0.42, 0.71, bz), Vector3(0.22, 0.08, 2.04), _m_cushion_cream, false, false)
	InteriorVisualUtils.add_box(master, Vector3(bx + 0.78, 0.75, bz - 0.52), Vector3(0.46, 0.16, 0.74), _m_white, false, false)
	InteriorVisualUtils.add_box(master, Vector3(bx + 0.78, 0.75, bz + 0.52), Vector3(0.46, 0.16, 0.74), _m_white, false, false)
	InteriorVisualUtils.add_box(master, Vector3(bx + 0.54, 0.74, bz), Vector3(0.22, 0.14, 0.78), _m_cushion_gold, false, false)

	# Twin Nightstands & Warm Emissive Bedside Reading Lamps (dimmable via set_bedroom_sleep_lighting!)
	for nz: float in [bz - 1.50, bz + 1.50]:
		InteriorVisualUtils.add_box(master, Vector3(10.48, 0.30, nz), Vector3(0.56, 0.60, 0.56), _m_wood_mahogany, true, true)
		InteriorVisualUtils.add_box(master, Vector3(10.19, 0.38, nz), Vector3(0.03, 0.03, 0.12), _m_gold, false, false)
		InteriorVisualUtils.add_cyl(master, Vector3(10.48, 0.72, nz), 0.055, 0.085, 0.24, _m_gold, false, false, 10)
		InteriorVisualUtils.add_cyl(master, Vector3(10.48, 0.93, nz), 0.13, 0.20, 0.24, _m_bedroom_lamp_glow, false, false, 12)

	# Phuong Anh's Vanity Dresser, Backlit Mirror & Upholstered Stool against North Wall (+6.20, 0.0, -7.45)
	InteriorVisualUtils.add_box(master, Vector3(6.20, 0.38, -7.45), Vector3(1.50, 0.76, 0.54), _m_wood_mahogany, true, true, "VanityDresser")
	for vx: float in [5.78, 6.20, 6.62]:
		InteriorVisualUtils.add_box(master, Vector3(vx, 0.58, -7.16), Vector3(0.12, 0.03, 0.03), _m_gold, false, false)
	# Framed vanity mirror + jewelry box + lamp
	InteriorVisualUtils.add_box(master, Vector3(6.20, 1.48, -7.70), Vector3(1.16, 1.06, 0.05), _m_gold, false, false)
	InteriorVisualUtils.add_box(master, Vector3(6.20, 1.48, -7.67), Vector3(1.04, 0.94, 0.03), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(master, Vector3(6.20, 2.04, -7.68), Vector3(0.92, 0.03, 0.06), _m_bedroom_lamp_glow, false, false)
	InteriorVisualUtils.add_box(master, Vector3(5.68, 0.82, -7.42), Vector3(0.24, 0.10, 0.18), _m_red, false, false)
	InteriorVisualUtils.add_cyl(master, Vector3(6.68, 0.85, -7.42), 0.035, 0.045, 0.14, _m_gold, false, false, 8)
	# Padded vanity stool
	InteriorVisualUtils.add_box(master, Vector3(6.20, 0.24, -6.68), Vector3(0.46, 0.44, 0.40), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(master, Vector3(6.20, 0.48, -6.68), Vector3(0.44, 0.08, 0.38), _m_cushion_cream, false, false)

	# 4-Outfit Naval Wardrobe along Master South Wall (center (+6.85, 0.0, -0.62), facing North -Z)
	var ward := Node3D.new()
	ward.name = "Wardrobe4Outfits"
	ward.position = Vector3(6.85, 0.0, -0.62)
	ward.rotation.y = -PI * 0.5 # Local -X front face now faces North (-Z) into Master Bedroom!
	master.add_child(ward)

	InteriorVisualUtils.add_box(ward, Vector3(0.24, 1.18, 0.0), Vector3(0.32, 2.36, 2.34), _m_wood_mahogany, true, true, "WardrobeBody")
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 0.12, 0.0), Vector3(0.72, 0.24, 2.34), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 2.32, 0.0), Vector3(0.76, 0.14, 2.40), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 1.22, -1.14), Vector3(0.72, 2.22, 0.08), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 1.22,  1.14), Vector3(0.72, 2.22, 0.08), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(ward, Vector3(0.06, 1.24, 0.0), Vector3(0.04, 2.02, 2.18), _m_floor_wood, false, false)
	InteriorVisualUtils.add_box(ward, Vector3(-0.18, 2.22, 0.0), Vector3(0.06, 0.03, 2.00), _m_lamp_glow, false, false)
	var rod := InteriorVisualUtils.add_cyl(ward, Vector3(-0.16, 1.98, 0.0), 0.016, 0.016, 2.18, _m_steel, false, false, 8)
	rod.rotation.x = PI * 0.5

	# 4 Hanging Naval Outfits inside recessed cabinet (Ceremonial White, Khaki Gold, Camo Green, Striped Navy)
	var outfit_mats: Array[Material] = [_m_white, _m_cushion_gold, _m_green, _m_sofa_fabric]
	for oi in range(4):
		var oz := -0.78 + float(oi) * 0.52
		InteriorVisualUtils.add_box(ward, Vector3(-0.16, 1.92, oz), Vector3(0.03, 0.035, 0.36), _m_gold, false, false)
		InteriorVisualUtils.add_box(ward, Vector3(-0.16, 1.54, oz), Vector3(0.14, 0.70, 0.34), outfit_mats[oi], false, false)
		InteriorVisualUtils.add_box(ward, Vector3(-0.16, 0.96, oz), Vector3(0.11, 0.46, 0.26), _m_sofa_fabric if oi == 0 else outfit_mats[oi], false, false)
		if oi <= 1:
			InteriorVisualUtils.add_box(ward, Vector3(-0.22, 1.85, oz - 0.11), Vector3(0.05, 0.03, 0.09), _m_gold, false, false)
			InteriorVisualUtils.add_box(ward, Vector3(-0.22, 1.85, oz + 0.11), Vector3(0.05, 0.03, 0.09), _m_gold, false, false)

	# Outer 2 doors closed, center 2 doors gently ajar revealing uniforms!
	InteriorVisualUtils.add_box(ward, Vector3(-0.44, 1.24, -0.84), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.47, 1.18, -0.62), Vector3(0.035, 0.22, 0.035), _m_gold, false, false)
	InteriorVisualUtils.add_box(ward, Vector3(-0.44, 1.24,  0.84), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.47, 1.18,  0.62), Vector3(0.035, 0.22, 0.035), _m_gold, false, false)
	var d_cn := Node3D.new()
	d_cn.position = Vector3(-0.44, 1.24, -0.56)
	d_cn.rotation.y = -0.58
	ward.add_child(d_cn)
	InteriorVisualUtils.add_box(d_cn, Vector3(0.0, 0.0, 0.27), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(d_cn, Vector3(-0.035, -0.06, 0.46), Vector3(0.035, 0.22, 0.035), _m_gold, false, false)
	var d_cs := Node3D.new()
	d_cs.position = Vector3(-0.44, 1.24, 0.56)
	d_cs.rotation.y = 0.52
	ward.add_child(d_cs)
	InteriorVisualUtils.add_box(d_cs, Vector3(0.0, 0.0, -0.27), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(d_cs, Vector3(-0.035, -0.06, -0.46), Vector3(0.035, 0.22, 0.035), _m_gold, false, false)

	_register_interactable("sleep_bed", "[E] Nghỉ ngơi (Chọn 5 khung giờ)", Vector3(8.40, 0.85, -4.35), 2.9)
	_register_interactable("wardrobe_4_outfits", "[E] Thay Trang Phục (4 bộ)", Vector3(6.85, 1.20, -1.52), 2.7)
	_register_slot("sleep", "sleep", Vector3(9.50, 0.58, -4.85), PI * 0.5)
	_register_slot("sleep_wife", "sleep", Vector3(9.50, 0.58, -3.85), PI * 0.5)


func _build_zone4_kids_bedroom_and_study() -> void:
	# Zone 4: Kids Bedroom & Study - Quoc Minh & Minh Anh (X[-10.8..-3.2], Z[-7.8..-2.6])
	var kids := Node3D.new()
	kids.name = "Zone4_KidsBedroomAndStudy"
	add_child(kids)

	_add_rug_box(kids, Vector3(-6.80, 0.0, -5.20), Vector2(3.60, 3.00))

	# Bed 1 (Quoc Minh - Naval Blue Quilt) against West Wall (-9.55, 0.0, -6.60)
	_add_kids_single_bed(kids, Vector3(-9.55, 0.0, -6.60), _m_sofa_fabric, "KidsBedSon")
	# Bed 2 (Minh Anh - Warm Gold Quilt) against West Wall (-9.55, 0.0, -4.40)
	_add_kids_single_bed(kids, Vector3(-9.55, 0.0, -4.40), _m_cushion_gold, "KidsBedDaughter")
	# Shared Nightstand + Warm Bedside Lamp between the 2 kids beds
	InteriorVisualUtils.add_box(kids, Vector3(-10.24, 0.28, -5.50), Vector3(0.52, 0.56, 0.52), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_cyl(kids, Vector3(-10.24, 0.68, -5.50), 0.05, 0.075, 0.22, _m_gold, false, false, 8)
	InteriorVisualUtils.add_cyl(kids, Vector3(-10.24, 0.86, -5.50), 0.11, 0.16, 0.20, _m_lamp_glow, false, false, 10)

	# Double Study Desk against North Wall (-5.65, 0.0, -7.56, width 2.66m) for Quoc Minh & Minh Anh!
	var desk_x := -5.65
	var desk_z := -7.56
	InteriorVisualUtils.add_box(kids, Vector3(desk_x, 0.74, desk_z), Vector3(2.66, 0.06, 0.72), _m_floor_wood, true, false, "KidsDoubleStudyDesk")
	InteriorVisualUtils.add_box(kids, Vector3(desk_x - 1.24, 0.36, desk_z), Vector3(0.14, 0.72, 0.68), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(kids, Vector3(desk_x, 0.36, desk_z), Vector3(0.40, 0.72, 0.64), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(kids, Vector3(desk_x + 1.24, 0.36, desk_z), Vector3(0.14, 0.72, 0.68), _m_wood_mahogany, false, true)
	# Two matching kids study chairs facing North desk
	_add_teak_chair(kids, Vector3(desk_x - 0.62, 0.0, -6.82), 0.0, 0.45)
	_add_teak_chair(kids, Vector3(desk_x + 0.62, 0.0, -6.82), 0.0, 0.45)

	# Open notebooks, warm study lamp, Desktop Globe & Miniature Warship Model on Double Study Desk!
	InteriorVisualUtils.add_box(kids, Vector3(desk_x - 0.64, 0.785, desk_z + 0.08), Vector3(0.40, 0.025, 0.28), _m_white, false, false)
	InteriorVisualUtils.add_box(kids, Vector3(desk_x + 0.62, 0.785, desk_z + 0.08), Vector3(0.40, 0.025, 0.28), _m_white, false, false)
	InteriorVisualUtils.add_cyl(kids, Vector3(desk_x, 0.94, desk_z - 0.20), 0.02, 0.04, 0.34, _m_gold, false, false, 8)
	InteriorVisualUtils.add_cyl(kids, Vector3(desk_x, 1.12, desk_z - 0.14), 0.08, 0.13, 0.14, _m_lamp_glow, false, false, 10)

	# Sculpted Desktop Globe on Minh Anh's side (right end of desk)
	var gl_pos := Vector3(desk_x + 1.04, 0.77, desk_z - 0.10)
	InteriorVisualUtils.add_cyl(kids, gl_pos + Vector3(0.0, 0.03, 0.0), 0.075, 0.09, 0.06, _m_wood_mahogany, false, true, 10)
	InteriorVisualUtils.add_cyl(kids, gl_pos + Vector3(0.0, 0.14, 0.0), 0.015, 0.015, 0.22, _m_gold, false, false, 8)
	var globe_sp := MeshInstance3D.new()
	var gs := SphereMesh.new()
	gs.radius = 0.13
	gs.height = 0.26
	gs.radial_segments = 14
	gs.rings = 10
	gs.material = _m_sofa_fabric
	globe_sp.mesh = gs
	globe_sp.position = gl_pos + Vector3(0.0, 0.26, 0.0)
	globe_sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kids.add_child(globe_sp)
	InteriorVisualUtils.add_box(kids, gl_pos + Vector3(0.06, 0.28, 0.10), Vector3(0.09, 0.07, 0.05), _m_green, false, false)

	# Miniature Naval Frigate Warship Model on Quoc Minh's side (left end of desk)!
	var ws_pos := Vector3(desk_x - 0.92, 0.77, desk_z - 0.12)
	InteriorVisualUtils.add_box(kids, ws_pos + Vector3(0.0, 0.025, 0.0), Vector3(0.62, 0.05, 0.18), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(kids, ws_pos + Vector3(0.0, 0.10, 0.0), Vector3(0.56, 0.08, 0.11), _m_steel, false, false)
	InteriorVisualUtils.add_box(kids, ws_pos + Vector3(-0.04, 0.18, 0.0), Vector3(0.24, 0.09, 0.085), _m_steel, false, false)
	InteriorVisualUtils.add_box(kids, ws_pos + Vector3(0.02, 0.26, 0.0), Vector3(0.06, 0.12, 0.05), _m_steel, false, false)
	InteriorVisualUtils.add_cyl(kids, ws_pos + Vector3(0.02, 0.34, 0.0), 0.008, 0.014, 0.10, _m_gold, false, false, 6)
	InteriorVisualUtils.add_box(kids, ws_pos + Vector3(-0.20, 0.15, 0.0), Vector3(0.06, 0.04, 0.04), _m_granite, false, false)

	# Framed Vietnam Sea-Island Map above double study desk
	_add_framed_map(kids, Vector3(desk_x, 1.92, -7.94), 0.0, Vector2(1.56, 1.02), _m_vn_map)

	# Kids Tall Bookshelf against East Kids Wall (-3.42, 0.0, -5.25) stocked with colorful textbooks
	InteriorVisualUtils.add_box(kids, Vector3(-3.42, 1.04, -5.25), Vector3(0.44, 2.08, 1.82), _m_wood_mahogany, true, true, "KidsBookshelf")
	var book_mats: Array[Material] = [_m_red, _m_sofa_fabric, _m_cushion_gold, _m_green, _m_white]
	for sh_i in range(4):
		var sy := 0.42 + float(sh_i) * 0.44
		InteriorVisualUtils.add_box(kids, Vector3(-3.46, sy, -5.25), Vector3(0.40, 0.04, 1.70), _m_floor_wood, false, false)
		for bi in range(6):
			var bz := -5.92 + float(bi) * 0.25
			InteriorVisualUtils.add_box(kids, Vector3(-3.48, sy + 0.15, bz), Vector3(0.22, 0.24, 0.14), book_mats[(sh_i + bi) % book_mats.size()], false, false)

	_register_slot("sleep_son", "sleep", Vector3(-9.45, 0.56, -6.60), -PI * 0.5)
	_register_slot("sleep_daughter", "sleep", Vector3(-9.45, 0.56, -4.40), -PI * 0.5)
	_register_slot("study_son", "study_class", Vector3(desk_x - 0.62, 0.0, -6.82), 0.0, 0.45)
	_register_slot("study_daughter", "study_class", Vector3(desk_x + 0.62, 0.0, -6.82), 0.0, 0.45)
	_register_interactable("kids_study_desk", "[E] Kèm Quốc Minh & Minh Anh học bài", Vector3(desk_x, 0.90, -6.48), 2.5)


func _add_kids_single_bed(parent: Node3D, pos: Vector3, quilt_mat: Material, node_name: String) -> void:
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 0.24, 0.0), Vector3(2.08, 0.40, 1.12), _m_wood_mahogany, true, true, node_name)
	InteriorVisualUtils.add_box(parent, pos + Vector3(-1.02, 0.68, 0.0), Vector3(0.10, 0.96, 1.18), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(parent, pos + Vector3( 1.02, 0.40, 0.0), Vector3(0.08, 0.48, 1.16), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.02, 0.52, 0.0), Vector3(1.94, 0.20, 1.02), _m_cushion_cream, false, false)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.28, 0.64, 0.0), Vector3(1.36, 0.08, 1.06), quilt_mat, false, false)
	InteriorVisualUtils.add_box(parent, pos + Vector3(-0.68, 0.67, 0.0), Vector3(0.42, 0.14, 0.66), _m_white, false, false)


func _build_zone5_home_study_office() -> void:
	# Zone 5: Home Study Office (X[+5.8..+10.8], Z[+0.5..+7.5]) — Half-Glass Partition + Ocean-View Desk + Truong Sa Chart!
	var study := Node3D.new()
	study.name = "Zone5_HomeStudyOffice"
	add_child(study)

	# Executive Ocean-View Teak Desk (+8.35, 0.0, +4.95) facing South toward Live Port-View Window!
	var sx := 8.35
	var sz := 4.95
	InteriorVisualUtils.add_box(study, Vector3(sx, 0.78, sz), Vector3(1.94, 0.08, 0.96), _m_wood_mahogany, true, true, "StudyOceanDesk")
	InteriorVisualUtils.add_box(study, Vector3(sx - 0.74, 0.37, sz), Vector3(0.44, 0.74, 0.86), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(study, Vector3(sx + 0.74, 0.37, sz), Vector3(0.44, 0.74, 0.86), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(study, Vector3(sx, 0.42, sz + 0.40), Vector3(1.10, 0.66, 0.06), _m_wood_mahogany, false, true)

	# Desk Truong Sa Nautical Chart spread flat + Brass Banker Desk Lamp + Diary + Radio Handset
	var dq := QuadMesh.new()
	dq.size = Vector2(0.86, 0.56)
	dq.material = _m_chart_map
	var dmi := MeshInstance3D.new()
	dmi.mesh = dq
	dmi.position = Vector3(sx - 0.08, 0.826, sz)
	dmi.rotation.x = -PI * 0.5
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	study.add_child(dmi)
	InteriorVisualUtils.add_box(study, Vector3(sx + 0.56, 0.84, sz - 0.08), Vector3(0.32, 0.05, 0.42), _m_red, false, false)
	InteriorVisualUtils.add_cyl(study, Vector3(sx - 0.72, 0.96, sz + 0.22), 0.03, 0.06, 0.28, _m_gold, false, false, 8)
	InteriorVisualUtils.add_box(study, Vector3(sx - 0.72, 1.12, sz + 0.16), Vector3(0.24, 0.10, 0.14), _m_lamp_glow, false, false)
	InteriorVisualUtils.add_box(study, Vector3(sx + 0.72, 0.86, sz + 0.24), Vector3(0.20, 0.08, 0.14), _m_granite, false, false)

	# Executive Study Chair behind desk facing South (+Z) out to Naval Harbor!
	_add_teak_chair(study, Vector3(sx, 0.0, 3.95), PI, 0.50)

	# Large Framed Truong Sa Nautical Chart on North Study Wall (+8.35, 1.98, +0.04)
	_add_framed_map(study, Vector3(sx, 1.98, 0.04), 0.0, Vector2(2.10, 1.24), _m_chart_map)

	# Tall Naval Reference Bookcase against East Study Wall (+10.56, 0.0, +2.65)
	InteriorVisualUtils.add_box(study, Vector3(10.56, 1.12, 2.65), Vector3(0.46, 2.24, 2.16), _m_wood_mahogany, true, true, "StudyBookcase")
	var binder_mats: Array[Material] = [_m_sofa_fabric, _m_red, _m_cushion_gold, _m_white]
	for si in range(4):
		var sy := 0.44 + float(si) * 0.46
		InteriorVisualUtils.add_box(study, Vector3(10.52, sy, 2.65), Vector3(0.42, 0.04, 2.04), _m_floor_wood, false, false)
		for bi in range(7):
			InteriorVisualUtils.add_box(study, Vector3(10.50, sy + 0.16, 1.85 + float(bi) * 0.26), Vector3(0.24, 0.26, 0.16), binder_mats[(si + bi) % binder_mats.size()], false, false)

	_register_slot("read_diary", "read_diary", Vector3(sx, 0.0, 3.95), PI, 0.50)
	_register_interactable("home_study_brief", "[E] Xem Hải Đồ Trường Sa & Nhật Ký Công Tác", Vector3(sx, 0.95, 4.35), 2.7)


func _build_zone6_bathroom_and_laundry() -> void:
	# Zone 6: Bathroom & Laundry (X[-2.8..+2.8], Z[-7.8..-3.0])
	var bath := Node3D.new()
	bath.name = "Zone6_BathroomAndLaundry"
	add_child(bath)

	# Ceramic tiled floor & 1.80m tiled wet-zone walls
	InteriorVisualUtils.add_box(bath, Vector3(0.0, 0.012, -5.40), Vector3(5.80, 0.022, 5.00), _m_tile_bath, false, false)
	InteriorVisualUtils.add_box(bath, Vector3(0.0, 0.92, -7.88), Vector3(5.80, 1.84, 0.04), _m_tile_bath, false, false)
	InteriorVisualUtils.add_box(bath, Vector3(-2.86, 0.92, -5.40), Vector3(0.04, 1.84, 5.00), _m_tile_bath, false, false)
	InteriorVisualUtils.add_box(bath, Vector3( 2.86, 0.92, -5.40), Vector3(0.04, 1.84, 5.00), _m_tile_bath, false, false)

	# Double Vanity Sink & Wide Backlit Mirror along West Wall (-2.42, 0.0, -5.45)
	InteriorVisualUtils.add_box(bath, Vector3(-2.42, 0.42, -5.45), Vector3(0.68, 0.84, 2.20), _m_wood_mahogany, true, true, "BathDoubleVanity")
	InteriorVisualUtils.add_box(bath, Vector3(-2.42, 0.86, -5.45), Vector3(0.74, 0.06, 2.26), _m_granite, false, false)
	for sz_b: float in [-5.98, -4.92]:
		InteriorVisualUtils.add_cyl(bath, Vector3(-2.36, 0.92, sz_b), 0.24, 0.20, 0.09, _m_white, false, false, 12)
		InteriorVisualUtils.add_cyl(bath, Vector3(-2.68, 1.02, sz_b), 0.018, 0.022, 0.22, _m_steel, false, false, 8)
	# Backlit Bathroom Mirror + Rolled Towels
	InteriorVisualUtils.add_box(bath, Vector3(-2.82, 1.62, -5.45), Vector3(0.05, 1.02, 2.08), _m_steel, false, false)
	InteriorVisualUtils.add_box(bath, Vector3(-2.79, 1.62, -5.45), Vector3(0.03, 0.92, 1.98), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(bath, Vector3(-2.80, 2.16, -5.45), Vector3(0.06, 0.04, 1.88), _m_lamp_glow, false, false)
	InteriorVisualUtils.add_box(bath, Vector3(-2.36, 0.93, -5.45), Vector3(0.22, 0.10, 0.30), _m_cushion_cream, false, false)

	# Walk-In Glass Shower Stall in NE Bathroom corner (X[+0.85..+2.80], Z[-7.80..-5.85])
	InteriorVisualUtils.add_box(bath, Vector3(1.82, 0.06, -6.82), Vector3(1.94, 0.10, 1.94), _m_white, false, false)
	InteriorVisualUtils.add_box(bath, Vector3(1.82, 1.16, -5.85), Vector3(1.92, 2.14, 0.04), _m_glass_clear, true, false, "ShowerGlassS")
	InteriorVisualUtils.add_box(bath, Vector3(0.86, 1.16, -7.22), Vector3(0.04, 2.14, 1.12), _m_glass_clear, true, false, "ShowerGlassW")
	InteriorVisualUtils.add_box(bath, Vector3(1.82, 2.24, -5.85), Vector3(1.96, 0.05, 0.06), _m_steel, false, false)
	# Chrome rainfall shower column, wall-mount brackets, horizontal chrome arm & overhead head on East shower wall
	InteriorVisualUtils.add_cyl(bath, Vector3(2.74, 1.572, -6.82), 0.018, 0.018, 1.375, _m_steel, false, false, 8)
	var shower_arm: Node3D = InteriorVisualUtils.add_cyl(bath, Vector3(2.61, 2.245, -6.82), 0.016, 0.016, 0.28, _m_steel, false, false, 8)
	shower_arm.rotation.z = PI * 0.5
	for br_y: float in [0.92, 1.78]:
		var wall_br: Node3D = InteriorVisualUtils.add_cyl(bath, Vector3(2.79, br_y, -6.82), 0.016, 0.016, 0.12, _m_steel, false, false, 8)
		wall_br.rotation.z = PI * 0.5
	InteriorVisualUtils.add_cyl(bath, Vector3(2.48, 2.22, -6.82), 0.14, 0.12, 0.04, _m_steel, false, false, 12)

	# Front-Loading Washing Machine & Laundry Shelf in SE Bathroom corner (+2.24, 0.0, -3.95)
	InteriorVisualUtils.add_box(bath, Vector3(2.24, 0.45, -3.95), Vector3(0.72, 0.90, 0.72), _m_white, true, false, "WashingMachine")
	var drum := InteriorVisualUtils.add_cyl(bath, Vector3(1.86, 0.44, -3.95), 0.22, 0.22, 0.05, _m_granite, false, false, 14)
	drum.rotation.z = PI * 0.5
	var rim := InteriorVisualUtils.add_cyl(bath, Vector3(1.87, 0.44, -3.95), 0.26, 0.26, 0.03, _m_steel, false, false, 14)
	rim.rotation.z = PI * 0.5
	# Laundry basket on top + detergent shelf flush against East tile wall (X_max = 2.84, center X = 2.68) with wall brackets
	InteriorVisualUtils.add_box(bath, Vector3(2.24, 1.04, -3.95), Vector3(0.46, 0.26, 0.42), _m_cushion_cream, false, false)
	InteriorVisualUtils.add_box(bath, Vector3(2.68, 1.62, -3.95), Vector3(0.32, 0.04, 0.96), _m_floor_wood, false, false)
	for br_z: float in [-4.25, -3.65]:
		InteriorVisualUtils.add_box(bath, Vector3(2.73, 1.54, br_z), Vector3(0.22, 0.12, 0.03), _m_steel, false, false)
	InteriorVisualUtils.add_cyl(bath, Vector3(2.68, 1.76, -3.72), 0.065, 0.075, 0.24, _m_sofa_fabric, false, false, 8)
	InteriorVisualUtils.add_cyl(bath, Vector3(2.68, 1.75, -4.16), 0.06, 0.07, 0.22, _m_cushion_gold, false, false, 8)

	# Porcelain Toilet tucked in NW Bathroom corner (-0.65, 0.0, -7.25)
	InteriorVisualUtils.add_box(bath, Vector3(-0.65, 0.56, -7.62), Vector3(0.44, 0.62, 0.22), _m_white, true, false, "BathToilet")
	InteriorVisualUtils.add_cyl(bath, Vector3(-0.65, 0.24, -7.28), 0.22, 0.17, 0.42, _m_white, false, false, 12)


func _build_indoor_pet_corner() -> void:
	# Cozy woven pet cushion & stainless food/water bowls for Phu Quoc Dog "Vang" at (3.80, 0.0, 6.20)
	# Clear of Exit Door (0.0, 7.94), Living Sofa (-0.20, 4.35), Potted Plant (4.95, 7.15) & Study Glass (X=5.60)!
	# All static parts use shared palette materials -> auto-batched (+0 extra DC)!
	var pet := Node3D.new()
	pet.name = "IndoorPetCorner"
	pet.position = Vector3(3.80, 0.0, 6.20)
	add_child(pet)

	# Woven rattan-mahogany pet basket base & soft raised bolster rim (low front step facing -Z living room)
	InteriorVisualUtils.add_box(pet, Vector3(0.0, 0.012, 0.0), Vector3(0.94, 0.024, 0.74), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(pet, Vector3(0.0, 0.024, 0.0), Vector3(0.80, 0.030, 0.60), _m_cushion_cream, false, false)
	# Soft padded gold-fabric bolsters along South, West & East edges + low stepped North entrance lip
	InteriorVisualUtils.add_box(pet, Vector3( 0.00, 0.072,  0.32), Vector3(0.92, 0.12, 0.11), _m_cushion_gold, false, false)
	InteriorVisualUtils.add_box(pet, Vector3(-0.42, 0.072,  0.00), Vector3(0.11, 0.12, 0.72), _m_cushion_gold, false, false)
	InteriorVisualUtils.add_box(pet, Vector3( 0.42, 0.072,  0.00), Vector3(0.11, 0.12, 0.72), _m_cushion_gold, false, false)
	InteriorVisualUtils.add_box(pet, Vector3( 0.00, 0.044, -0.32), Vector3(0.76, 0.065, 0.09), _m_cushion_gold, false, false)

	# Compact wooden feeding mat + stainless food & water bowls beside cushion at local (+0.72, 0.0, 0.0)
	InteriorVisualUtils.add_box(pet, Vector3(0.72, 0.011, 0.0), Vector3(0.26, 0.022, 0.54), _m_floor_wood, false, false)
	InteriorVisualUtils.add_cyl(pet, Vector3(0.72, 0.056, -0.15), 0.095, 0.112, 0.068, _m_steel, false, false, 12)
	InteriorVisualUtils.add_cyl(pet, Vector3(0.72, 0.080, -0.15), 0.076, 0.084, 0.024, _m_wood_mahogany, false, false, 10)
	InteriorVisualUtils.add_cyl(pet, Vector3(0.72, 0.056,  0.15), 0.095, 0.112, 0.068, _m_steel, false, false, 12)
	InteriorVisualUtils.add_cyl(pet, Vector3(0.72, 0.078,  0.15), 0.084, 0.084, 0.012, _m_sofa_fabric, false, false, 10)


func _spawn_indoor_pet_dog() -> void:
	if not ResourceLoader.exists("res://scenes/characters/island_pet_dog.gd"):
		return
	var dog_script := load("res://scenes/characters/island_pet_dog.gd") as Script
	if dog_script == null:
		return
	var dog_node: Node = dog_script.new()
	if dog_node == null or not (dog_node is Node3D):
		return
	dog_node.name = "PhuQuocDogIndoor"
	dog_node.set_meta("no_batch", true)
	add_child(dog_node)
	_indoor_pet_dog = dog_node as Node3D
	if dog_node.has_method("setup"):
		dog_node.call(
			"setup",
			"indoor",
			Vector3(3.80, 0.0, 6.20),
			Vector3(-6.8, 0.0, -2.0),
			Vector3(4.8, 0.0, 6.8),
			2
		)
	if dog_node.has_method("set_visual_layer_recursive"):
		dog_node.call("set_visual_layer_recursive", 2)
	else:
		_enforce_layer2_recursive(dog_node)


func _build_panoramic_windows_and_decor() -> void:
	var decor := Node3D.new()
	decor.name = "CoastalWindowsAndDecor"
	add_child(decor)

	var hw := ROOM_W * 0.5
	var hd := ROOM_D * 0.5

	# 4 Panoramic South Live Port-View Windows (Dining, Living W, Living E, Home Study)
	# All 4 live ocean panes are merged into 1 single ArrayMesh (no_batch = true -> 1 DC total for live port view!)
	var south_specs: Array[Array] = [
		[Vector3(-8.30, 1.96, hd), 2.70, 1.62], # Zone 2 Family Dining Sea View
		[Vector3(-3.25, 1.96, hd), 2.90, 1.68], # Zone 1 Living Room West Sea View
		[Vector3( 3.25, 1.96, hd), 2.90, 1.68], # Zone 1 Living Room East Sea View
		[Vector3( 8.35, 1.96, hd), 2.70, 1.62], # Zone 5 Home Study Ocean View
	]
	var port_st := SurfaceTool.new()
	port_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sp in south_specs:
		var wpos: Vector3 = sp[0]
		var ww: float = float(sp[1])
		var wh: float = float(sp[2])
		_add_window_frame_and_curtains(decor, wpos, PI, ww, wh)
		# Quad facing -Z (North INTO room), upright UV (u: 0..1 left-to-right, v: 0..1 top-to-bottom)
		var pz := wpos.z - 0.04
		var x0 := wpos.x - ww * 0.5
		var x1 := wpos.x + ww * 0.5
		var y0 := wpos.y - wh * 0.5
		var y1 := wpos.y + wh * 0.5
		var n_in := Vector3(0.0, 0.0, -1.0)
		port_st.set_normal(n_in); port_st.set_uv(Vector2(1.0, 0.0)); port_st.add_vertex(Vector3(x0, y1, pz))
		port_st.set_normal(n_in); port_st.set_uv(Vector2(0.0, 1.0)); port_st.add_vertex(Vector3(x1, y0, pz))
		port_st.set_normal(n_in); port_st.set_uv(Vector2(0.0, 0.0)); port_st.add_vertex(Vector3(x1, y1, pz))
		port_st.set_normal(n_in); port_st.set_uv(Vector2(1.0, 0.0)); port_st.add_vertex(Vector3(x0, y1, pz))
		port_st.set_normal(n_in); port_st.set_uv(Vector2(1.0, 1.0)); port_st.add_vertex(Vector3(x0, y0, pz))
		port_st.set_normal(n_in); port_st.set_uv(Vector2(0.0, 1.0)); port_st.add_vertex(Vector3(x1, y0, pz))

	var port_mesh := port_st.commit()
	port_mesh.surface_set_material(0, _port_window_mat)
	var port_mi := MeshInstance3D.new()
	port_mi.name = "PortViewSouthPanes"
	port_mi.mesh = port_mesh
	port_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	port_mi.set_meta("no_batch", true)
	decor.add_child(port_mi)
	_south_window_meshes.append(port_mi)

	# 2 Side Scenic Coastal Windows (West Kids Bedroom & East Master Bedroom) merged into 1 single Shader ArrayMesh (1 DC!)
	var side_st := SurfaceTool.new()
	side_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side_specs: Array[Array] = [
		[Vector3(-hw, 1.96, -5.50),  PI * 0.5, 1.90, 1.46, 1.24], # West Kids Room (faces +X, curtains hemmed above Y=1.22m clear of headboards)
		[Vector3( hw, 1.96, -2.10), -PI * 0.5, 1.90, 1.46, -1000.0], # East Master Room (faces -X)
	]
	for ssp in side_specs:
		var spos: Vector3 = ssp[0]
		var srot: float = float(ssp[1])
		var sw: float = float(ssp[2])
		var sh: float = float(ssp[3])
		var hem_min_y: float = float(ssp[4])
		_add_window_frame_and_curtains(decor, spos, srot, sw, sh, hem_min_y)
		var xf := Transform3D(Basis(Vector3.UP, srot), spos)
		var n_dir := xf.basis * Vector3(0.0, 0.0, 1.0)
		var p_tl := xf * Vector3(-sw * 0.5,  sh * 0.5, 0.04)
		var p_tr := xf * Vector3( sw * 0.5,  sh * 0.5, 0.04)
		var p_br := xf * Vector3( sw * 0.5, -sh * 0.5, 0.04)
		var p_bl := xf * Vector3(-sw * 0.5, -sh * 0.5, 0.04)
		side_st.set_normal(n_dir); side_st.set_uv(Vector2(0.0, 0.0)); side_st.add_vertex(p_tl)
		side_st.set_normal(n_dir); side_st.set_uv(Vector2(1.0, 0.0)); side_st.add_vertex(p_tr)
		side_st.set_normal(n_dir); side_st.set_uv(Vector2(1.0, 1.0)); side_st.add_vertex(p_br)
		side_st.set_normal(n_dir); side_st.set_uv(Vector2(0.0, 0.0)); side_st.add_vertex(p_tl)
		side_st.set_normal(n_dir); side_st.set_uv(Vector2(1.0, 1.0)); side_st.add_vertex(p_br)
		side_st.set_normal(n_dir); side_st.set_uv(Vector2(0.0, 1.0)); side_st.add_vertex(p_bl)

	var side_mesh := side_st.commit()
	side_mesh.surface_set_material(0, InteriorVisualUtils.get_scenic_window_mat(0))
	var side_mi := MeshInstance3D.new()
	side_mi.name = "ScenicSideWindowPanes"
	side_mi.mesh = side_mesh
	side_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	side_mi.set_meta("no_batch", true)
	decor.add_child(side_mi)

	# Brass Naval Bulkhead Wall Clock on Hallway East Wall (+2.88, 2.48, -0.35)
	var clk := InteriorVisualUtils.add_cyl(decor, Vector3(2.86, 2.48, -0.35), 0.24, 0.24, 0.06, _m_gold, false, false, 16)
	clk.rotation.z = PI * 0.5
	var clk_face := InteriorVisualUtils.add_cyl(decor, Vector3(2.83, 2.48, -0.35), 0.20, 0.20, 0.02, _m_white, false, false, 16)
	clk_face.rotation.z = PI * 0.5

	# Potted Tropical Indoor Plants (reusing shared palette -> +0 extra DC!)
	_add_potted_indoor_plant(decor, Vector3(-5.15, 0.0, 7.15), 1.05)
	_add_potted_indoor_plant(decor, Vector3( 4.95, 0.0, 7.15), 1.00)
	_add_potted_indoor_plant(decor, Vector3( 3.75, 0.0, -7.25), 0.92)


func _add_window_frame_and_curtains(parent: Node3D, pos: Vector3, rot_y: float, width: float, height: float, curtain_min_y: float = -1000.0) -> void:
	# Reuses shared _m_wood_mahogany, _m_white, _m_steel, _m_gold, _m_cushion_cream -> 0 extra material buckets!
	var win := Node3D.new()
	win.position = pos
	win.rotation.y = rot_y
	parent.add_child(win)

	var depth := 0.18
	var fw := 0.10
	InteriorVisualUtils.add_box(win, Vector3(0.0,  height * 0.5 + fw * 0.5, depth * 0.5), Vector3(width + fw * 2.0 + 0.08, fw, depth), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(win, Vector3(0.0, -height * 0.5 - fw * 0.5, depth * 0.65), Vector3(width + fw * 2.0 + 0.18, fw * 1.15, depth + 0.12), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(win, Vector3(-width * 0.5 - fw * 0.5, 0.0, depth * 0.5), Vector3(fw, height, depth), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(win, Vector3( width * 0.5 + fw * 0.5, 0.0, depth * 0.5), Vector3(fw, height, depth), _m_wood_mahogany, false, true)
	# Crisp white coastal storm muntin bars
	InteriorVisualUtils.add_box(win, Vector3(0.0, 0.0, 0.095), Vector3(0.045, height, 0.045), _m_white, false, false)
	InteriorVisualUtils.add_box(win, Vector3(0.0, height * 0.18, 0.095), Vector3(width, 0.04, 0.045), _m_white, false, false)
	# Curtain rod + draped cream fabric curtains
	var rod_y := height * 0.5 + fw + 0.14
	var rod_len := width + 0.70
	var rod := InteriorVisualUtils.add_cyl(win, Vector3(0.0, rod_y, depth + 0.06), 0.018, 0.018, rod_len, _m_steel, false, false, 8)
	rod.rotation.z = PI * 0.5
	var curt_top_world_y := pos.y + rod_y - 0.03
	var curt_h := height + 0.52
	if curtain_min_y > -100.0:
		curt_h = minf(curt_h, maxf(0.40, curt_top_world_y - curtain_min_y))
	for sx: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_cyl(win, Vector3(sx * (rod_len * 0.5 + 0.03), rod_y, depth + 0.06), 0.035, 0.035, 0.07, _m_gold, false, false, 8)
		var curt_w := clampf(width * 0.15, 0.24, 0.42)
		var cx := sx * (width * 0.5 + curt_w * 0.30)
		for pi in range(2):
			var px := cx + (float(pi) - 0.5) * (curt_w * 0.42)
			InteriorVisualUtils.add_cyl(win, Vector3(px, rod_y - curt_h * 0.5 - 0.03, depth + 0.07), curt_w * 0.24, curt_w * 0.28, curt_h, _m_cushion_cream, false, false, 8)


func _on_home_calendar_date_changed(_date_dict: Dictionary) -> void:
	refresh_home_holiday_decor()


func _on_home_day_changed(_day_number: int) -> void:
	refresh_home_holiday_decor()


func refresh_home_holiday_decor() -> void:
	var show_cake: bool = false
	var gs := _tv_game_state
	if gs == null or not is_instance_valid(gs):
		gs = get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("get_holiday_for_day"):
		var hv: Variant = gs.call("get_holiday_for_day")
		if hv is Dictionary:
			show_cake = bool((hv as Dictionary).get("has_cake", false))
	if _birthday_cake_group != null and is_instance_valid(_birthday_cake_group):
		_birthday_cake_group.visible = show_cake


func _build_birthday_cake_and_vase() -> void:
	# V15.0.0 Dining Table Birthday Cake + Fresh Flower Vase at exact dining center (-8.35, 0.80, 4.45)
	# Strictly <= 2 MeshInstance3D, 0 dynamic lights, cast_shadow = OFF, default visible = false (0 DC on normal days!)
	var grp := Node3D.new()
	grp.name = "DiningBirthdayCakeGroup"
	grp.position = Vector3(-8.35, 0.80, 4.45)
	grp.visible = false
	grp.set_meta("no_batch", true)
	add_child(grp)
	_birthday_cake_group = grp

	# Mesh 1: 2-tier cream-strawberry birthday cake + 3 candle sticks + festive fresh flower vase
	var st_cake := SurfaceTool.new()
	st_cake.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 2-Tier Cream-Strawberry Cake positioned cleanly on North table half (table Z in [-0.57..+0.57]):
	# Center Z = -0.43, plate r_top = 0.138 -> North rim Z = -0.568 (inside -0.570 edge), South rim Z = -0.292 (>= 10.2 cm clear of center soup bowl rim Z = -0.190!).
	var cake_c := Vector3(0.0, 0.0, -0.43)
	var col_plate := Color(0.97, 0.96, 0.93, 1.0)
	var col_gold := Color(0.92, 0.75, 0.24, 1.0)
	var col_cream := Color(0.99, 0.94, 0.86, 1.0)
	var col_pink := Color(0.96, 0.62, 0.72, 1.0)
	var col_berry := Color(0.86, 0.14, 0.18, 1.0)
	var col_leaf := Color(0.20, 0.62, 0.28, 1.0)

	# Porcelain plate with gilded rim
	_cake_add_cyl(st_cake, cake_c + Vector3(0.0, 0.007, 0.0), 0.138, 0.124, 0.014, 14, col_plate)
	_cake_add_cyl(st_cake, cake_c + Vector3(0.0, 0.015, 0.0), 0.135, 0.135, 0.005, 14, col_gold)

	# Tier 1: vanilla cream sponge + strawberry frosting collar + 8 red strawberries
	_cake_add_cyl(st_cake, cake_c + Vector3(0.0, 0.060, 0.0), 0.118, 0.122, 0.088, 14, col_cream)
	_cake_add_cyl(st_cake, cake_c + Vector3(0.0, 0.104, 0.0), 0.122, 0.120, 0.014, 14, col_pink)
	for si in range(8):
		var a: float = float(si) * (TAU / 8.0)
		var bp := cake_c + Vector3(cos(a) * 0.098, 0.119, sin(a) * 0.098)
		_cake_add_cyl(st_cake, bp, 0.010, 0.014, 0.022, 6, col_berry)

	# Tier 2: upper cream tier + pink piping ring + 6 small strawberries
	_cake_add_cyl(st_cake, cake_c + Vector3(0.0, 0.146, 0.0), 0.080, 0.084, 0.072, 12, col_cream)
	_cake_add_cyl(st_cake, cake_c + Vector3(0.0, 0.183, 0.0), 0.084, 0.082, 0.012, 12, col_pink)
	for si2 in range(6):
		var a2: float = float(si2) * (TAU / 6.0) + 0.30
		var bp2 := cake_c + Vector3(cos(a2) * 0.064, 0.196, sin(a2) * 0.064)
		_cake_add_cyl(st_cake, bp2, 0.008, 0.012, 0.018, 6, col_berry)

	# 3 festive birthday candle sticks on top of Tier 2
	var candle_offsets: Array[Vector3] = [
		Vector3(-0.028, 0.189,  0.014),
		Vector3( 0.000, 0.189, -0.022),
		Vector3( 0.028, 0.189,  0.014),
	]
	var candle_cols: Array[Color] = [
		Color(0.95, 0.38, 0.56, 1.0),
		Color(0.98, 0.84, 0.24, 1.0),
		Color(0.32, 0.72, 0.96, 1.0),
	]
	for ci in range(3):
		var cbase := cake_c + candle_offsets[ci]
		_cake_add_cyl(st_cake, cbase + Vector3(0.0, 0.028, 0.0), 0.0075, 0.0085, 0.056, 8, candle_cols[ci])

	# Festive Fresh Flower Vase on open West surface of dining table (-0.72, 0.0, 0.02)
	var vase_c := Vector3(-0.72, 0.0, 0.02)
	var col_vase := Color(0.84, 0.94, 0.96, 1.0)
	var col_vase_band := Color(0.18, 0.52, 0.74, 1.0)
	_cake_add_cyl(st_cake, vase_c + Vector3(0.0, 0.045, 0.0), 0.068, 0.052, 0.090, 12, col_vase)
	_cake_add_cyl(st_cake, vase_c + Vector3(0.0, 0.112, 0.0), 0.042, 0.068, 0.046, 12, col_vase_band)
	_cake_add_cyl(st_cake, vase_c + Vector3(0.0, 0.160, 0.0), 0.056, 0.040, 0.052, 12, col_vase)

	# Fresh bouquet: green foliage crown + 7 festive red/gold/pink blossoms
	var bloom_specs: Array[Array] = [
		[Vector3( 0.00, 0.275,  0.00), Color(0.92, 0.18, 0.24, 1.0), 0.032],
		[Vector3(-0.05, 0.250,  0.03), Color(0.98, 0.80, 0.22, 1.0), 0.028],
		[Vector3( 0.05, 0.252,  0.03), Color(0.98, 0.56, 0.72, 1.0), 0.028],
		[Vector3(-0.04, 0.255, -0.04), Color(0.98, 0.56, 0.72, 1.0), 0.027],
		[Vector3( 0.04, 0.250, -0.04), Color(0.98, 0.80, 0.22, 1.0), 0.027],
		[Vector3( 0.00, 0.232,  0.06), Color(0.92, 0.18, 0.24, 1.0), 0.025],
		[Vector3( 0.00, 0.232, -0.06), Color(0.98, 0.94, 0.88, 1.0), 0.025],
	]
	for lf_i in range(6):
		var la: float = float(lf_i) * (TAU / 6.0)
		var lpos := vase_c + Vector3(cos(la) * 0.058, 0.205, sin(la) * 0.058)
		_cake_add_cyl(st_cake, lpos, 0.028, 0.012, 0.040, 6, col_leaf)
	for bs: Array in bloom_specs:
		var b_ofs: Vector3 = bs[0] as Vector3
		var b_col: Color = bs[1] as Color
		var b_rad: float = float(bs[2])
		_cake_add_cyl(st_cake, vase_c + Vector3(b_ofs.x * 0.65, 0.200, b_ofs.z * 0.65), 0.005, 0.006, 0.085, 5, col_leaf)
		_cake_add_cyl(st_cake, vase_c + b_ofs, b_rad * 0.82, b_rad, b_rad * 1.15, 7, b_col)

	st_cake.generate_normals()
	var cake_mesh := st_cake.commit()
	_birthday_cake_mat = StandardMaterial3D.new()
	_birthday_cake_mat.vertex_color_use_as_albedo = true
	_birthday_cake_mat.albedo_color = Color.WHITE
	_birthday_cake_mat.roughness = 0.46
	_birthday_cake_mat.metallic = 0.04
	_birthday_cake_mat.metallic_specular = 0.24

	var cake_mi := MeshInstance3D.new()
	cake_mi.name = "BirthdayCakeAndVaseMesh"
	cake_mi.mesh = cake_mesh
	cake_mi.material_override = _birthday_cake_mat
	cake_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cake_mi.layers = 2
	cake_mi.set_meta("no_batch", true)
	grp.add_child(cake_mi)
	_birthday_cake_mesh = cake_mi

	# Mesh 2: 3 small warm unshaded emissive candle flames (0 dynamic lights!)
	var st_flames := SurfaceTool.new()
	st_flames.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_flame_core := Color(1.45, 1.32, 0.85, 1.0)
	var col_flame_outer := Color(1.38, 0.72, 0.22, 1.0)
	for ci in range(3):
		var fpos := cake_c + candle_offsets[ci] + Vector3(0.0, 0.066, 0.0)
		_cake_add_cyl(st_flames, fpos, 0.002, 0.011, 0.026, 6, col_flame_outer)
		_cake_add_cyl(st_flames, fpos + Vector3(0.0, -0.003, 0.0), 0.001, 0.006, 0.016, 6, col_flame_core)

	var flames_mesh := st_flames.commit()
	_birthday_flames_mat = StandardMaterial3D.new()
	_birthday_flames_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_birthday_flames_mat.vertex_color_use_as_albedo = true
	_birthday_flames_mat.albedo_color = Color.WHITE
	_birthday_flames_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var flames_mi := MeshInstance3D.new()
	flames_mi.name = "BirthdayCandleFlamesMesh"
	flames_mi.mesh = flames_mesh
	flames_mi.material_override = _birthday_flames_mat
	flames_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flames_mi.layers = 2
	flames_mi.set_meta("no_batch", true)
	grp.add_child(flames_mi)
	_birthday_flames_mesh = flames_mi


static func _cake_add_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_top: float,
	r_bot: float,
	height: float,
	sides: int,
	col: Color
) -> void:
	var hy: float = height * 0.5
	var top_c := center + Vector3(0.0,  hy, 0.0)
	var bot_c := center + Vector3(0.0, -hy, 0.0)
	for i in range(sides):
		var a0: float = float(i) * (TAU / float(sides))
		var a1: float = float(i + 1) * (TAU / float(sides))
		var t0 := Vector3(center.x + cos(a0) * r_top, center.y + hy, center.z + sin(a0) * r_top)
		var t1 := Vector3(center.x + cos(a1) * r_top, center.y + hy, center.z + sin(a1) * r_top)
		var b0 := Vector3(center.x + cos(a0) * r_bot, center.y - hy, center.z + sin(a0) * r_bot)
		var b1 := Vector3(center.x + cos(a1) * r_bot, center.y - hy, center.z + sin(a1) * r_bot)
		st.set_color(col); st.add_vertex(t0)
		st.set_color(col); st.add_vertex(t1)
		st.set_color(col); st.add_vertex(b1)
		st.set_color(col); st.add_vertex(t0)
		st.set_color(col); st.add_vertex(b1)
		st.set_color(col); st.add_vertex(b0)
		st.set_color(col); st.add_vertex(top_c)
		st.set_color(col); st.add_vertex(t1)
		st.set_color(col); st.add_vertex(t0)
		st.set_color(col); st.add_vertex(bot_c)
		st.set_color(col); st.add_vertex(b0)
		st.set_color(col); st.add_vertex(b1)
