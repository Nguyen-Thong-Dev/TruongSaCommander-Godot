extends Node3D
class_name HQCommandInterior

## Joint Command HQ Hall ("Sảnh Đài Chỉ Huy Trường Sa" - building_id: "hq_command")
## V8.2.0 Upgrade (Main Hall 24.0m x 16.0m x 5.2m + West Wing Annex 10.0m x 9.5m x 4.2m, Metal iOS):
## - Visual Layer 1/2 Live-Feed Isolation: ZERO WorldEnvironment (exposes get_camera_environment() with glow_enabled=false),
##   all HQ lights strictly light_cull_mask=2, all interior meshes strictly Layer 2, 0 LightmapGI, 0 Emojis
## - Zone 1 (North Wall & NW Ceremonial Wing): Giant 3-Screen Live Tactical Video Wall + Ho Chi Minh Bust Niche
## - Zone 2 (Center): Enlarged 6.2m x 3.7m 3D Truong Sa Archipelago Sandtable + Live MultiMesh LED Pool
## - Zone 3 (South-East): 8-Channel Real-Time Military Security CCTV Wall (VP_Hero 384x216 @ 8/15 Hz +
##   zero-stall CPU sector preview cards + direct live ViewportTexture binding, < 2 MB VRAM, 0 get_image() stalls)
## - Zone 4 (West Wing Annex): Seamless Walkable "Phòng Quân Lực" through 2.70m mahogany archway (Z[+4.35..+7.05]),
##   Live CPU-rasterized Organizational & Rank Board, 4 File Cabinets, Personnel Desk & West Wing South Exterior Door

const ROOM_W: float = 24.0
const ROOM_D: float = 16.0
const ROOM_H: float = 5.20

const WW_MIN_X: float = -22.40
const WW_MAX_X: float = -12.40
const WW_MIN_Z: float = -1.50
const WW_MAX_Z: float = 8.00
const WW_H: float = 4.20
const ARCH_Z_MIN: float = 4.35
const ARCH_Z_MAX: float = 7.05
const ARCH_H: float = 2.95

const SCREEN_W: int = 512
const SCREEN_H: int = 288
const SCREEN_UPDATE_INTERVAL: float = 0.50

const CCTV_HERO_SIZE := Vector2i(384, 216)
const CCTV_THUMB_SIZE := Vector2i(160, 90)
const CCTV_HERO_WALL_INTERVAL: float = 0.125 # 8 Hz on wall
const CCTV_HERO_FULLSCREEN_INTERVAL: float = 1.0 / 15.0 # 15 Hz when fullscreen console open

const PERSONNEL_BOARD_W: int = 512
const PERSONNEL_BOARD_H: int = 256
const PERSONNEL_BOARD_INTERVAL: float = 5.0

const CCTV_CHANNELS: Array[Dictionary] = [
	{
		"id": "CAM-01",
		"name": "Cảng Đón Khách & Phà Express",
		"pos": Vector3(-16.0, 12.5, -52.0),
		"target": Vector3(-56.0, 3.2, -30.0),
	},
	{
		"id": "CAM-02",
		"name": "Cầu Cảng Kỳ Hạm HQ-179",
		"pos": Vector3(398.0, 18.0, 14.0),
		"target": Vector3(430.0, 6.0, 65.0),
	},
	{
		"id": "CAM-03",
		"name": "Doanh Trại Lữ 147 & Nhà Xe KamAZ",
		"pos": Vector3(154.5, 12.5, -180.0),
		"target": Vector3(206.0, 4.0, -212.0),
	},
	{
		"id": "CAM-04",
		"name": "Đường Băng 09/27 & Hầm AEW&C",
		"pos": Vector3(38.0, 18.5, -280.0),
		"target": Vector3(-18.0, 4.0, -332.0),
	},
	{
		"id": "CAM-05",
		"name": "Cột Mốc Chủ Quyền & Quảng Trường",
		"pos": Vector3(26.0, 12.5, -118.0),
		"target": Vector3(0.0, 6.2, -146.0),
	},
	{
		"id": "CAM-06",
		"name": "Nhà Văn Hóa, Trường Học & Dân Cư",
		"pos": Vector3(-134.0, 13.0, -184.0),
		"target": Vector3(-168.0, 3.8, -224.0),
	},
	{
		"id": "CAM-07",
		"name": "Cổng Chính Sở Chỉ Huy",
		"pos": Vector3(-18.0, 10.5, -186.0),
		"target": Vector3(0.0, 5.2, -207.0),
	},
	{
		"id": "CAM-08",
		"name": "Bãi Đáp Trực Thăng & Sân Đỗ C-295",
		"pos": Vector3(110.0, 14.5, -248.0),
		"target": Vector3(142.0, 3.8, -278.0),
	},
]

const VN_LOWER_TO_UPPER: Dictionary = {
	"a": "A", "b": "B", "c": "C", "d": "D", "e": "E", "f": "F", "g": "G", "h": "H",
	"i": "I", "j": "J", "k": "K", "l": "L", "m": "M", "n": "N", "o": "O", "p": "P",
	"q": "Q", "r": "R", "s": "S", "t": "T", "u": "U", "v": "V", "w": "W", "x": "X",
	"y": "Y", "z": "Z",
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

const FONT_5X7: Dictionary = {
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
	"+": [0x00, 0x04, 0x04, 0x1F, 0x04, 0x04, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	"(": [0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02],
	")": [0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08],
	"[": [0x0E, 0x08, 0x08, 0x08, 0x08, 0x08, 0x0E],
	"]": [0x0E, 0x02, 0x02, 0x02, 0x02, 0x02, 0x0E],
	"|": [0x04, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"%": [0x19, 0x1A, 0x02, 0x04, 0x08, 0x0B, 0x13],
	"&": [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
	"!": [0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
	"°": [0x06, 0x09, 0x06, 0x00, 0x00, 0x00, 0x00],
	"'": [0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00],
	"\"": [0x0A, 0x0A, 0x00, 0x00, 0x00, 0x00, 0x00],
	">": [0x10, 0x08, 0x04, 0x02, 0x04, 0x08, 0x10],
	"<": [0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02],
	"=": [0x00, 0x00, 0x1F, 0x00, 0x1F, 0x00, 0x00],
	"#": [0x0A, 0x0A, 0x1F, 0x0A, 0x1F, 0x0A, 0x0A],
	"_": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x1F],
	"?": [0x0E, 0x11, 0x02, 0x04, 0x04, 0x00, 0x04],
}

const SANDTABLE_LED_POOL_SIZE: int = 6

var _building_id: String = "hq_command"
var _building_name: String = "Sảnh Đài Chỉ Huy Trường Sa"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _cmd_mgr: Node = null
var _uav_sys: Node = null
var _surface_fleet: Node = null
var _c4isr_net: Node = null
var _missile_sim: Node = null

var _m_floor_marble: StandardMaterial3D = null
var _m_floor_border: StandardMaterial3D = null
var _m_carpet: StandardMaterial3D = null
var _m_carpet_gold: StandardMaterial3D = null
var _m_wall_cream: StandardMaterial3D = null
var _m_wainscot: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_mahogany: StandardMaterial3D = null
var _m_velvet_red: StandardMaterial3D = null
var _m_marble_white: StandardMaterial3D = null
var _m_bronze: StandardMaterial3D = null
var _m_leather: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_ocean_glow: StandardMaterial3D = null
var _m_reef_glow: StandardMaterial3D = null
var _m_island_green: StandardMaterial3D = null
var _m_sand: StandardMaterial3D = null
var _m_console_dark: StandardMaterial3D = null
var _m_screen_cyan: StandardMaterial3D = null
var _m_screen_emerald: StandardMaterial3D = null
var _m_hotline_red: StandardMaterial3D = null
var _m_server_led_a: StandardMaterial3D = null
var _m_server_led_b: StandardMaterial3D = null

# 3 Giant Live Tactical Video Wall pre-allocated Image / ImageTexture buffers (0 GC churn!)
var _bg_left: Image = null
var _bg_center: Image = null
var _bg_right: Image = null
var _img_left: Image = null
var _img_center: Image = null
var _img_right: Image = null
var _tex_left: ImageTexture = null
var _tex_center: ImageTexture = null
var _tex_right: ImageTexture = null
var _mat_left: StandardMaterial3D = null
var _mat_center: StandardMaterial3D = null
var _mat_right: StandardMaterial3D = null

var _screen_accum: float = 0.0
var _radar_sweep_rad: float = 0.0
var _led_blink_t: float = 0.0
var _pulse_tick: int = 0

## V8.2.0 Visual Layer 1/2 Live Isolation Environment (0 WorldEnvironment, glow_enabled = false!)
var _camera_env: Environment = null
var _is_headless: bool = false
var _live_feed_paused: bool = false
var _in_west_wing: bool = false
var _player_ref: Node3D = null
var _tactical_screen_meshes: Array[MeshInstance3D] = []

## V8.5.0 South-East 8-Channel Real-Time Military Security CCTV Wall (1 Hero SubViewport, 0 get_image() stalls!)
var _vp_hero: SubViewport = null
var _cam_hero: Camera3D = null
var _mat_cctv_hero: StandardMaterial3D = null
var _mesh_cctv_hero: MeshInstance3D = null
var _cctv_thumb_imgs: Array[Image] = []
var _cctv_thumb_texs: Array[ImageTexture] = []
var _cctv_thumb_mats: Array[StandardMaterial3D] = []
var _cctv_thumb_meshes: Array[MeshInstance3D] = []
var _cctv_tile_border_mats: Array[StandardMaterial3D] = []
var _cctv_hero_label: Label3D = null
var _m_cctv_status_led: StandardMaterial3D = null
var _active_cctv_idx: int = 0
var _cctv_yaw_deg: float = 0.0
var _cctv_pitch_deg: float = 0.0
var _cctv_zoom: float = 1.0
var _cctv_fullscreen_active: bool = false
var _cctv_hero_accum: float = 0.0
var _cctv_hero_init_frames: int = 0

## V8.2.0 West Wing "Phòng Quân Lực" Live Organizational & Rank Distribution Board (512x256 CPU ImageTexture)
var _bg_personnel: Image = null
var _img_personnel: Image = null
var _tex_personnel: ImageTexture = null
var _mat_personnel: StandardMaterial3D = null
var _mesh_personnel: MeshInstance3D = null
var _personnel_accum: float = 0.0
var _personnel_sig_connected: bool = false

## V6.3.1 Live 3D Sandtable LED Marker Pool (6 reusable emissive dots, 1 MultiMesh DC, 0 dynamic lights, 0 alloc!)
var _sandtable_led_inst: MultiMeshInstance3D = null
var _sandtable_led_mm: MultiMesh = null
var _sandtable_led_mat: StandardMaterial3D = null
var _led_pos_pool: PackedVector3Array = PackedVector3Array()
var _led_col_pool: PackedColorArray = PackedColorArray()
var _led_active_pool: PackedByteArray = PackedByteArray()
var _led_freq_pool: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	_resolve_world_live_refs()

	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell()
	_build_spawn_and_portals()
	_build_north_tactical_video_wall()
	_build_ceremonial_niche_and_bust()
	_build_3d_archipelago_sandtable()
	_build_wing_workstations_and_seating()
	_build_southeast_cctv_wall_and_console()
	_build_west_wing_personnel_annex()
	_register_hq_activity_slots_and_interactables()

	if _cmd_mgr != null and is_instance_valid(_cmd_mgr) and _cmd_mgr.has_signal("personnel_changed"):
		if not _cmd_mgr.is_connected("personnel_changed", Callable(self, "refresh_personnel_org_board")):
			_cmd_mgr.connect("personnel_changed", Callable(self, "refresh_personnel_org_board"))
			_personnel_sig_connected = true

	_refresh_live_tactical_screens()
	refresh_personnel_org_board()
	_update_cctv_hero_camera()
	if _vp_hero != null and is_instance_valid(_vp_hero):
		_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE

	WorldBuilderUtils.batch_static_meshes(self, 0.0)
	_enforce_layer2_recursive(self)


func _exit_tree() -> void:
	_live_feed_paused = true
	_in_west_wing = false
	_player_ref = null
	_cctv_fullscreen_active = false

	if _personnel_sig_connected and _cmd_mgr != null and is_instance_valid(_cmd_mgr):
		if _cmd_mgr.has_signal("personnel_changed") and _cmd_mgr.is_connected("personnel_changed", Callable(self, "refresh_personnel_org_board")):
			_cmd_mgr.disconnect("personnel_changed", Callable(self, "refresh_personnel_org_board"))
	_personnel_sig_connected = false

	# Full SubViewport & ViewportTexture teardown -> 0 VRAM retention, 0 ObjectDB leaks!
	if _vp_hero != null and is_instance_valid(_vp_hero):
		_vp_hero.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _mat_cctv_hero != null:
		_mat_cctv_hero.albedo_texture = null
		_mat_cctv_hero.emission_texture = null
	if _mesh_cctv_hero != null and is_instance_valid(_mesh_cctv_hero):
		_mesh_cctv_hero.material_override = null
		if _mesh_cctv_hero.mesh is PrimitiveMesh:
			(_mesh_cctv_hero.mesh as PrimitiveMesh).material = null
		_mesh_cctv_hero.mesh = null
	for tmat in _cctv_thumb_mats:
		if tmat != null:
			tmat.albedo_texture = null
			tmat.emission_texture = null
	for tmi in _cctv_thumb_meshes:
		if tmi != null and is_instance_valid(tmi):
			tmi.material_override = null
			if tmi.mesh is PrimitiveMesh:
				(tmi.mesh as PrimitiveMesh).material = null
			tmi.mesh = null
	_cctv_thumb_mats.clear()
	_cctv_thumb_meshes.clear()
	_cctv_thumb_texs.clear()
	_cctv_thumb_imgs.clear()
	_cctv_tile_border_mats.clear()
	_vp_hero = null
	_cam_hero = null
	_mat_cctv_hero = null
	_mesh_cctv_hero = null
	_cctv_hero_label = null
	_m_cctv_status_led = null

	if _mat_personnel != null:
		_mat_personnel.albedo_texture = null
		_mat_personnel.emission_texture = null
	if _mesh_personnel != null and is_instance_valid(_mesh_personnel):
		_mesh_personnel.material_override = null
		if _mesh_personnel.mesh is PrimitiveMesh:
			(_mesh_personnel.mesh as PrimitiveMesh).material = null
		_mesh_personnel.mesh = null
	_mesh_personnel = null
	_mat_personnel = null
	_tex_personnel = null
	_img_personnel = null
	_bg_personnel = null

	if _mat_left != null:
		_mat_left.albedo_texture = null
		_mat_left.emission_texture = null
	if _mat_center != null:
		_mat_center.albedo_texture = null
		_mat_center.emission_texture = null
	if _mat_right != null:
		_mat_right.albedo_texture = null
		_mat_right.emission_texture = null
	for smi in _tactical_screen_meshes:
		if smi != null and is_instance_valid(smi):
			smi.material_override = null
			if smi.mesh is PrimitiveMesh:
				(smi.mesh as PrimitiveMesh).material = null
			smi.mesh = null
	_tactical_screen_meshes.clear()

	if _sandtable_led_inst != null and is_instance_valid(_sandtable_led_inst):
		_sandtable_led_inst.multimesh = null
	_sandtable_led_inst = null
	_sandtable_led_mm = null
	_sandtable_led_mat = null
	_led_pos_pool.clear()
	_led_col_pool.clear()
	_led_active_pool.clear()
	_led_freq_pool.clear()
	_camera_env = null
	_game_state = null
	_cmd_mgr = null
	_uav_sys = null
	_surface_fleet = null
	_c4isr_net = null
	_missile_sim = null
	_bg_left = null
	_bg_center = null
	_bg_right = null
	_img_left = null
	_img_center = null
	_img_right = null
	_tex_left = null
	_tex_center = null
	_tex_right = null
	_mat_left = null
	_mat_center = null
	_mat_right = null
	_m_server_led_a = null
	_m_server_led_b = null
	_spawn_point = null
	_activity_slots.clear()
	_interactables.clear()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.08)
	_radar_sweep_rad = fposmod(_radar_sweep_rad + dt * 1.15, TAU)
	_led_blink_t += dt

	# Check whether player walked behind the solid West Wall into West Wing "Phong Quan Luc" (local x < -12.4)
	_update_west_wing_culling()

	if _in_west_wing:
		_personnel_accum += dt
		if _personnel_accum >= PERSONNEL_BOARD_INTERVAL:
			_personnel_accum = 0.0
			refresh_personnel_org_board()
		return

	# Subtle server rack & CCTV live status LED blink (0 dynamic lights, 0 allocations!)
	if _m_server_led_a != null and _m_server_led_b != null:
		var phase_a := (int(_led_blink_t * 3.0) % 2) == 0
		var phase_b := (int(_led_blink_t * 4.5 + 1.0) % 2) == 0
		_m_server_led_a.emission_energy_multiplier = 2.6 if phase_a else 0.55
		_m_server_led_b.emission_energy_multiplier = 2.4 if phase_b else 0.45
	if _m_cctv_status_led != null:
		_m_cctv_status_led.emission_energy_multiplier = 1.45 + 1.15 * absf(sin(_led_blink_t * 3.6))

	# Zero-alloc live pulse for 6 reusable 3D Sandtable LED target dots (1 DC, 0 dynamic lights!)
	_tick_sandtable_leds()

	# Ultra-lean Hero CCTV SubViewport scheduler (8/15 Hz, 0 get_image() GPU->CPU stalls!)
	_tick_cctv_viewports(dt)

	if not _live_feed_paused and not _cctv_fullscreen_active:
		_screen_accum += dt
		if _screen_accum >= SCREEN_UPDATE_INTERVAL:
			_screen_accum = 0.0
			_pulse_tick += 1
			_refresh_live_tactical_screens()


func _update_west_wing_culling() -> void:
	if _cctv_fullscreen_active:
		if _in_west_wing:
			_in_west_wing = false
			if not _live_feed_paused and is_inside_tree() and _vp_hero != null and is_instance_valid(_vp_hero):
				_update_cctv_hero_camera()
				_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE
		return

	if _player_ref == null or not is_instance_valid(_player_ref):
		var tree := get_tree()
		if tree != null:
			var p := tree.get_first_node_in_group("player")
			if p is Node3D:
				_player_ref = p as Node3D
	if _player_ref == null or not is_instance_valid(_player_ref):
		return

	var local_x := to_local(_player_ref.global_position).x
	var now_west := local_x < WW_MAX_X
	if now_west == _in_west_wing:
		return
	_in_west_wing = now_west
	if _in_west_wing:
		if _vp_hero != null and is_instance_valid(_vp_hero):
			_vp_hero.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_personnel_accum = 0.0
		refresh_personnel_org_board()
	else:
		_cctv_hero_accum = CCTV_HERO_WALL_INTERVAL
		_screen_accum = SCREEN_UPDATE_INTERVAL
		if not _live_feed_paused and is_inside_tree():
			if _vp_hero != null and is_instance_valid(_vp_hero):
				_update_cctv_hero_camera()
				_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE
			_refresh_live_tactical_screens()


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


func is_cctv_fullscreen_active() -> bool:
	return _cctv_fullscreen_active


func set_live_feed_paused(paused: bool) -> void:
	_live_feed_paused = paused
	if paused:
		if _vp_hero != null and is_instance_valid(_vp_hero):
			_vp_hero.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_cctv_hero_accum = CCTV_HERO_WALL_INTERVAL
		_screen_accum = SCREEN_UPDATE_INTERVAL
		if is_inside_tree() and (not _in_west_wing or _cctv_fullscreen_active):
			if _vp_hero != null and is_instance_valid(_vp_hero):
				_update_cctv_hero_camera()
				_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE
			if not _in_west_wing and not _cctv_fullscreen_active:
				_refresh_live_tactical_screens()


# ==============================================================================
# PUBLIC CCTV API (for Wave 2 hq_cctv_overlay.gd & InteriorManager)
# ==============================================================================

func get_cctv_channels() -> Array[Dictionary]:
	return CCTV_CHANNELS


func get_cctv_hero_texture() -> Texture2D:
	if _vp_hero != null and is_instance_valid(_vp_hero):
		return _vp_hero.get_texture()
	return null


func get_active_cctv_index() -> int:
	return _active_cctv_idx


func get_active_cctv_world_pos() -> Vector3:
	if _active_cctv_idx >= 0 and _active_cctv_idx < CCTV_CHANNELS.size():
		return CCTV_CHANNELS[_active_cctv_idx]["pos"] as Vector3
	return Vector3(0.0, 12.0, -150.0)


func select_cctv_channel(idx: int) -> void:
	var n := CCTV_CHANNELS.size()
	if n <= 0:
		return
	var next_idx := posmod(idx, n)
	var changed := (next_idx != _active_cctv_idx)
	_active_cctv_idx = next_idx
	_cctv_yaw_deg = 0.0
	_cctv_pitch_deg = 0.0
	_cctv_zoom = 1.0
	_sync_cctv_wall_selection_visuals()
	_update_cctv_hero_camera()
	if not _live_feed_paused and _vp_hero != null and is_instance_valid(_vp_hero):
		_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE
	if changed and AudioManager != null and AudioManager.has_method("play_cctv_switch"):
		AudioManager.call("play_cctv_switch")


func set_cctv_ptz(yaw_deg: float, pitch_deg: float, zoom_mult: float) -> void:
	_cctv_yaw_deg = clampf(yaw_deg, -45.0, 45.0)
	_cctv_pitch_deg = clampf(pitch_deg, -25.0, 20.0)
	_cctv_zoom = clampf(zoom_mult, 1.0, 4.0)
	_update_cctv_hero_camera()
	if not _live_feed_paused and _vp_hero != null and is_instance_valid(_vp_hero):
		_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE


func set_cctv_fullscreen_active(active: bool) -> void:
	_cctv_fullscreen_active = active
	if active:
		_cctv_hero_accum = CCTV_HERO_FULLSCREEN_INTERVAL
		if not _live_feed_paused and _vp_hero != null and is_instance_valid(_vp_hero):
			_update_cctv_hero_camera()
			_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_cctv_hero_accum = 0.0


func _resolve_world_live_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _uav_sys == null or not is_instance_valid(_uav_sys):
		_uav_sys = tree.get_first_node_in_group("uav_airfield_system")
	if _c4isr_net == null or not is_instance_valid(_c4isr_net):
		_c4isr_net = tree.get_first_node_in_group("airspace_c4isr_network")
	if _missile_sim == null or not is_instance_valid(_missile_sim):
		_missile_sim = tree.get_first_node_in_group("missile_defense_simulator")
	if _surface_fleet == null or not is_instance_valid(_surface_fleet):
		var root_sc := tree.current_scene
		if root_sc != null:
			_surface_fleet = root_sc.get_node_or_null("SurfaceFleet")


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_spawn_transform() -> Transform3D:
	if InteriorManager != null and InteriorManager.pending_spawn_tag == "west_wing":
		InteriorManager.pending_spawn_tag = ""
		return Transform3D(Basis.IDENTITY, Vector3(-14.60, 0.08, 6.40))
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 6.20))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func _get_live_snapshot() -> Dictionary:
	_resolve_world_live_refs()
	var snap: Dictionary = {}
	if _cmd_mgr != null and _cmd_mgr.has_method("get_fleet_snapshot"):
		var raw: Variant = _cmd_mgr.call("get_fleet_snapshot")
		if raw is Dictionary:
			snap = raw as Dictionary
	return snap


func _get_live_uav_telemetry() -> Dictionary:
	_resolve_world_live_refs()
	if _uav_sys != null and is_instance_valid(_uav_sys) and _uav_sys.has_method("get_uav01_telemetry"):
		var raw: Variant = _uav_sys.call("get_uav01_telemetry")
		if raw is Dictionary:
			return raw as Dictionary
	return {
		"active": false,
		"mode": "STANDBY",
		"altitude_m": 0.0,
		"speed_kmh": 0.0,
		"pos": Vector3(-116.0, 2.52, -274.5),
		"status_text": "UAV-01 STANDBY",
	}


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island_west":
			if InteriorManager != null:
				InteriorManager.saved_exterior_pos = Vector3(-14.0, 2.65, -206.6)
				InteriorManager.saved_exterior_yaw = PI
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"exit_to_island":
			if InteriorManager != null:
				InteriorManager.saved_exterior_pos = Vector3(0.0, 2.65, -204.5)
				InteriorManager.saved_exterior_yaw = PI
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"hq_cctv_console":
			return {
				"action": "open_hq_cctv",
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"hq_personnel_desk":
			return {
				"action": "open_personnel_panel",
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"portal:commander_office":
			return {
				"toast": "Vào Phòng Làm Việc Thủ Trưởng...",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "commander_office",
			}
		"inspect_sandtable":
			var c4 := _get_c4isr_snapshot()
			var tr_cnt := int(c4.get("active_track_count", 0))
			var pkt_v: Variant = c4.get("latest_hq_packet", {})
			var pkt_s := ""
			if pkt_v is Dictionary and bool((pkt_v as Dictionary).get("has_packet", false)):
				pkt_s = " | Gói tin Hầm P5: %s (%s)" % [str((pkt_v as Dictionary).get("packet_id", "")), str((pkt_v as Dictionary).get("callsign", ""))]
			return {
				"toast": "Sa bàn 3D Quần đảo Trường Sa LIVE: LED hiển thị thời gian thực C-295 AEW&C 8904, CSB 8002 & %d mục tiêu ADIZ/biển.%s" % [tr_cnt, pkt_s],
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"hq_staff_briefing":
			var snap := _get_live_snapshot()
			var uav := _get_live_uav_telemetry()
			var csb_state := str(snap.get("csb8002_state", "Neo Cầu Cảng 3"))
			var hq571_short := _shorten_hq571_status(str(snap.get("hq561_status", "Hải trình ngoài khơi")))
			var uav_mode := "Tuần tra %dm" % roundi(float(uav.get("altitude_m", 71.0))) if bool(uav.get("active", false)) else "Trực sân đỗ Hangar"
			var dk1_heli_st := str(snap.get("dk1_heli_status", "Đậu Sân Đỗ Tiếp Tế (09:30 / 15:30)"))
			var weather_vi: String = str(_game_state.call("get_weather_label_vi")) if (_game_state != null and _game_state.has_method("get_weather_label_vi")) else "Biển lặng"
			var toast := "[BAN THAM MƯU] CSB 8002: %s | HQ-571: %s | UAV-01: %s | VN-8618: %s | Thời tiết: %s." % [
				csb_state, hq571_short, uav_mode, dk1_heli_st, weather_vi
			]
			return {
				"toast": toast,
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"hq_dk1_radio":
			var snap := _get_live_snapshot()
			var wind_kmh: int = maxi(0, roundi(GameState.wind_speed_kmh)) if GameState != null else 24
			var wind_compass: String = GameState.get_wind_compass_label(GameState.wind_from_deg) if GameState != null else "ĐB"
			var wind_bf: int = clampi(GameState.wind_beaufort_level, 0, 12) if GameState != null else 4
			var wave_m: float = GameState.get_display_wave_height_m() if GameState != null else 1.3
			var weather_vi := str(_game_state.call("get_weather_label_vi")) if (_game_state != null and _game_state.has_method("get_weather_label_vi")) else "Biển lặng"
			var dk1_heli_st := str(snap.get("dk1_heli_status", "Đậu Sân Đỗ Tiếp Tế (09:30 / 15:30)"))
			var delivered := int(snap.get("dk1_heli_supplies_delivered", 0))
			if _game_state != null and _game_state.has_method("add_morale"):
				_game_state.call("add_morale", 2.0)
			var radio_msg := "[RADIO DK1/15] Đại úy Lê Văn Hùng báo cáo: Nhà Giàn DK1/15 an toàn tuyệt đối (5 chiến sĩ)! Gió %s %d km/h (Cấp %d), sóng %.1f m (%s). Trực thăng tiếp tế VN-8618: %s (đã giao %d chuyến). (+5 Thể lực · +2 Quân Dân)" % [
				wind_compass, wind_kmh, wind_bf, wave_m, weather_vi, dk1_heli_st, delivered
			]
			return {
				"toast": radio_msg,
				"modal": "",
				"stamina_delta": 5.0,
				"buff_name": "",
				"portal_target": "",
			}
		"hq_tactical_board":
			return {
				"toast": "[SỞ CHỈ HUY · LINK-T] Mở Bàn Tác Chiến C4ISR — Gói Tin Cảnh Báo Sớm từ Hầm P5.",
				"modal": "hq_c4isr_board",
				"stamina_delta": 0.0,
				"buff_name": "",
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
	_m_floor_marble = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.94, 0.91), Vector3(0.42, 0.42, 0.42), 0.56, 0.34)
	_m_floor_border = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.24, 0.28, 0.34), Vector3(0.50, 0.50, 0.50), 0.30, 0.38)
	_m_carpet = InteriorVisualUtils.make_fabric_mat(Color(0.64, 0.09, 0.10), 0.90)
	_m_carpet_gold = InteriorVisualUtils.make_fabric_mat(Color(0.90, 0.74, 0.24), 0.78)
	_m_wall_cream = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.96, 0.94, 0.89), Vector3(0.28, 0.28, 0.28), 0.20, 0.88)
	_m_wainscot = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.62, 0.46, 0.33), Vector3(0.52, 0.52, 0.52), 0.58, 0.52)
	_m_ceiling = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.97, 0.96, 0.93), Vector3(0.26, 0.26, 0.26), 0.12, 0.90)
	_m_mahogany = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.68, 0.48, 0.34), Vector3(0.56, 0.56, 0.56), 0.52, 0.44)
	_m_velvet_red = InteriorVisualUtils.make_fabric_mat(Color(0.60, 0.07, 0.08), 0.90)
	_m_marble_white = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.94, 0.92), Vector3(0.40, 0.40, 0.40), 0.15, 0.24)
	_m_leather = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.32, 0.19, 0.12), Vector3(1.1, 1.1, 1.1), 0.14, 0.48)
	_m_island_green = InteriorVisualUtils.make_pbr_mat("tropical_grass", Color(0.22, 0.58, 0.28), Vector3(2.2, 2.2, 2.2), 0.25, 0.76)
	_m_sand = InteriorVisualUtils.make_pbr_mat("coral_sand", Color(0.92, 0.84, 0.64), Vector3(2.0, 2.0, 2.0), 0.35, 0.82)
	_m_console_dark = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.18, 0.22, 0.28), Vector3(0.9, 0.9, 0.9), 0.35, 0.54, 0.26)

	_m_bronze = StandardMaterial3D.new()
	_m_bronze.albedo_color = Color(0.85, 0.66, 0.28)
	_m_bronze.roughness = 0.28
	_m_bronze.metallic = 0.68

	_m_hotline_red = StandardMaterial3D.new()
	_m_hotline_red.albedo_color = Color(0.88, 0.10, 0.10)
	_m_hotline_red.roughness = 0.30
	_m_hotline_red.metallic = 0.12

	_m_led_white = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.98, 0.92), Color(1.0, 0.95, 0.84), 2.2)
	_m_screen_cyan = InteriorVisualUtils.make_emissive_mat(Color(0.10, 0.42, 0.56), Color(0.16, 0.78, 0.94), 1.55)
	_m_screen_emerald = InteriorVisualUtils.make_emissive_mat(Color(0.10, 0.42, 0.26), Color(0.16, 0.92, 0.48), 1.55)
	_m_server_led_a = InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.96, 0.42), Color(0.14, 1.0, 0.40), 2.4)
	_m_server_led_b = InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.96, 0.42), Color(0.14, 1.0, 0.40), 1.4)

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.76, 0.94, 0.98, 0.20)
	_m_glass_clear.roughness = 0.06
	_m_glass_clear.metallic = 0.18
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_ocean_glow = StandardMaterial3D.new()
	_m_ocean_glow.albedo_color = Color(0.05, 0.44, 0.58)
	_m_ocean_glow.roughness = 0.16
	_m_ocean_glow.metallic = 0.18
	_m_ocean_glow.emission_enabled = true
	_m_ocean_glow.emission = Color(0.07, 0.68, 0.80)
	_m_ocean_glow.emission_energy_multiplier = 1.25

	_m_reef_glow = StandardMaterial3D.new()
	_m_reef_glow.albedo_color = Color(0.20, 0.80, 0.78)
	_m_reef_glow.roughness = 0.32
	_m_reef_glow.emission_enabled = true
	_m_reef_glow.emission = Color(0.24, 0.90, 0.86)
	_m_reef_glow.emission_energy_multiplier = 0.95


func _add_sphere(parent: Node3D, pos: Vector3, rad: float, h: float, mat: Material, cast_shadow: bool = true) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = h
	sm.radial_segments = 16
	sm.rings = 10
	sm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.position = pos
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mi)
	return mi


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
	# Clean Layer 2 Camera3D Environment (ZERO WorldEnvironment node so Layer 1 island/ocean/sky stay live for CCTV!
	# glow_enabled = false avoids 5-mip RGBA16F blur allocation on iOS Metal!)
	var cam_env := Environment.new()
	cam_env.background_mode = Environment.BG_COLOR
	cam_env.background_color = Color(0.14, 0.18, 0.22)
	cam_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam_env.ambient_light_color = Color(0.95, 0.95, 0.93)
	cam_env.ambient_light_energy = 0.56
	cam_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam_env.tonemap_exposure = 1.05
	cam_env.tonemap_white = 6.0
	cam_env.glow_enabled = false
	_camera_env = cam_env

	# Light 1: Soft-shadow Overhead SpotLight3D illuminating the enlarged 3D Truong Sa Sandtable (strictly Layer 2!)
	var l_spot := InteriorVisualUtils.add_shadow_spot_light(
		self,
		Vector3(0.0, 4.92, -0.35),
		Vector3(0.0, 0.94, -0.35),
		Color(0.96, 0.99, 1.0),
		2.60,
		10.5,
		62.0,
		2.0
	)
	l_spot.light_cull_mask = 2
	# Light 2: Unshadowed fill illuminating North Video Wall & NW Ceremonial Niche (strictly Layer 2!)
	var l_north := InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(-1.2, 4.40, -4.40),
		Color(0.99, 0.97, 0.92),
		1.45,
		22.5,
		1.02
	)
	l_north.light_cull_mask = 2
	# Light 3: Unshadowed fill illuminating South Entry, CCTV Wall & East/West Tactical Workstations (strictly Layer 2!)
	var l_south := InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(1.2, 4.35, 3.80),
		Color(0.98, 0.97, 0.94),
		1.30,
		22.5,
		1.02
	)
	l_south.light_cull_mask = 2
	# Light 4: Unshadowed Layer-2 fill OmniLight3D illuminating West Wing "Phòng Quân Lực"
	var l_west_wing := InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(-17.40, 3.65, 3.20),
		Color(0.99, 0.97, 0.92),
		1.38,
		16.0,
		1.04
	)
	l_west_wing.shadow_enabled = false
	l_west_wing.light_cull_mask = 2

	# Coffered Architectural Ceiling Beams & Recessed Warm LED Strips (0 extra lights!)
	for bx: float in [-8.0, -4.0, 4.0, 8.0]:
		InteriorVisualUtils.add_box(self, Vector3(bx, ROOM_H - 0.14, 0.0), Vector3(0.28, 0.28, ROOM_D), _m_mahogany, false, false)
	for bz: float in [-4.0, 0.0, 4.0]:
		InteriorVisualUtils.add_box(self, Vector3(0.0, ROOM_H - 0.14, bz), Vector3(ROOM_W, 0.28, 0.28), _m_mahogany, false, false)
	for cx: float in [-9.8, -6.0, 0.0, 6.0, 9.8]:
		for cz: float in [-5.8, -2.0, 2.0, 5.8]:
			if is_equal_approx(cx, 0.0) and absf(cz) < 2.5:
				continue
			InteriorVisualUtils.add_box(self, Vector3(cx, ROOM_H - 0.05, cz), Vector3(2.20, 0.06, 0.88), _m_mahogany, false, false)
			InteriorVisualUtils.add_box(self, Vector3(cx, ROOM_H - 0.07, cz), Vector3(2.00, 0.04, 0.70), _m_led_white, false, false)
	# Centered cleanly inside the North-center coffer bay (X[-3.86..+3.86], Z[-3.86..-0.14]) with zero beam clipping!
	InteriorVisualUtils.add_ceiling_fixture(self, Vector3(0.0, ROOM_H, -2.0), Color(0.96, 0.98, 1.0), 0.64, 2.8)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 12.0
	var hd := ROOM_D * 0.5 # 8.0
	var wt := 0.40
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Sealed Polished Marble Floor (top strictly Y = 0.0, cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_marble, true, false, "Floor")
	# Perimeter dark-slate decorative border inlay
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.006, -hd + 0.62), Vector3(ROOM_W - 0.5, 0.012, 0.52), _m_floor_border, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.006,  hd - 0.62), Vector3(ROOM_W - 0.5, 0.012, 0.52), _m_floor_border, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.62, 0.006, 0.0), Vector3(0.52, 0.012, ROOM_D - 1.5), _m_floor_border, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.62, 0.006, 0.0), Vector3(0.52, 0.012, ROOM_D - 1.5), _m_floor_border, false, false)

	# Ceremonial crimson entrance carpet runner from South Doors (z=+7.8) straight to Sandtable (z=+1.6)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008, 4.70), Vector3(3.10, 0.014, 6.20), _m_carpet, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-1.42, 0.012, 4.70), Vector3(0.10, 0.010, 6.06), _m_carpet_gold, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.42, 0.012, 4.70), Vector3(0.10, 0.010, 6.06), _m_carpet_gold, false, false)

	# Sealed Ceiling at Y = 5.20 + Mahogany Crown Molding
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, false, "Ceiling")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.10, -hd + 0.07), Vector3(ROOM_W, 0.20, 0.14), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.10,  hd - 0.07), Vector3(ROOM_W, 0.20, 0.14), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.07, ROOM_H - 0.10, 0.0), Vector3(0.14, 0.20, ROOM_D), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.07, ROOM_H - 0.10, 0.0), Vector3(0.14, 0.20, ROOM_D), _m_mahogany, false, false)

	# 4 Sealed Perimeter Walls (WallWest split cleanly around 2.70m mahogany archway Z[+4.35..+7.05], Y[0..2.95]!)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallSouth")
	# WallWest North Segment: Z in [-8.40 .. +4.35] (length 12.75m, center -2.025)
	var ww_n_len := ARCH_Z_MIN - (-hd - wt)
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, (-hd - wt + ARCH_Z_MIN) * 0.5), Vector3(wt, ROOM_H, ww_n_len), _m_wall_cream, true, true, "WallWest_North")
	# WallWest South Segment: Z in [+7.05 .. +8.40] (length 1.35m, center +7.725)
	var ww_s_len := (hd + wt) - ARCH_Z_MAX
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, (ARCH_Z_MAX + hd + wt) * 0.5), Vector3(wt, ROOM_H, ww_s_len), _m_wall_cream, true, true, "WallWest_South")
	# WallWest Archway Header Transom: Z in [+4.35 .. +7.05], Y in [2.95 .. 5.20]
	var arch_w := ARCH_Z_MAX - ARCH_Z_MIN
	var arch_zc := (ARCH_Z_MIN + ARCH_Z_MAX) * 0.5
	var arch_top_h := ROOM_H - ARCH_H
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ARCH_H + arch_top_h * 0.5, arch_zc), Vector3(wt, arch_top_h, arch_w), _m_wall_cream, true, true, "WallWest_ArchHeader")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, true, "WallEast")

	# Mahogany Double Archway Casing, Floor Brass Threshold & Overhead Sign "PHÒNG QUÂN LỰC"
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ARCH_H * 0.5, ARCH_Z_MIN + 0.05), Vector3(wt + 0.10, ARCH_H, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ARCH_H * 0.5, ARCH_Z_MAX - 0.05), Vector3(wt + 0.10, ARCH_H, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ARCH_H + 0.08, arch_zc), Vector3(wt + 0.12, 0.16, arch_w + 0.24), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, 0.006, arch_zc), Vector3(wt + 0.06, 0.012, arch_w - 0.10), m_gold, false, false)
	# Overhead crimson-gold plaque facing Main Hall (+X)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.04, 3.36, arch_zc), Vector3(0.05, 0.44, 2.38), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.02, 3.36, arch_zc), Vector3(0.04, 0.50, 2.46), m_gold, false, false)
	var arch_lbl_east := Label3D.new()
	arch_lbl_east.name = "WestWingArchSignMainHall"
	arch_lbl_east.position = Vector3(-hw + 0.085, 3.36, arch_zc)
	arch_lbl_east.rotation.y = PI * 0.5
	arch_lbl_east.text = "PHÒNG QUÂN LỰC"
	arch_lbl_east.font_size = 28
	arch_lbl_east.pixel_size = 0.0030
	arch_lbl_east.outline_size = 6
	arch_lbl_east.modulate = Color(1.0, 0.88, 0.32)
	arch_lbl_east.outline_modulate = Color(0.24, 0.04, 0.04)
	arch_lbl_east.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arch_lbl_east.set_meta("no_batch", true)
	shell.add_child(arch_lbl_east)
	# Overhead crimson-gold plaque facing West Wing (-X)
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt - 0.04, 3.36, arch_zc), Vector3(0.05, 0.40, 2.26), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt - 0.02, 3.36, arch_zc), Vector3(0.04, 0.46, 2.34), m_gold, false, false)
	var arch_lbl_west := Label3D.new()
	arch_lbl_west.name = "WestWingArchSignAnnex"
	arch_lbl_west.position = Vector3(-hw - wt - 0.085, 3.36, arch_zc)
	arch_lbl_west.rotation.y = -PI * 0.5
	arch_lbl_west.text = "SẢNH ĐÀI CHỈ HUY"
	arch_lbl_west.font_size = 24
	arch_lbl_west.pixel_size = 0.0028
	arch_lbl_west.outline_size = 5
	arch_lbl_west.modulate = Color(1.0, 0.88, 0.32)
	arch_lbl_west.outline_modulate = Color(0.24, 0.04, 0.04)
	arch_lbl_west.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arch_lbl_west.set_meta("no_batch", true)
	shell.add_child(arch_lbl_west)

	# Warm Mahogany Wainscoting (split around West Wall archway!) + Architectural Marble Pilasters with Gold Capitals
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.72, -hd + 0.035), Vector3(ROOM_W, 1.44, 0.07), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.72,  hd - 0.035), Vector3(ROOM_W, 1.44, 0.07), _m_wainscot, false, false)
	var w_wain_n := ARCH_Z_MIN - (-hd)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.035, 0.72, (-hd + ARCH_Z_MIN) * 0.5), Vector3(0.07, 1.44, w_wain_n), _m_wainscot, false, false)
	var w_wain_s := hd - ARCH_Z_MAX
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.035, 0.72, (ARCH_Z_MAX + hd) * 0.5), Vector3(0.07, 1.44, w_wain_s), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.035, 0.72, 0.0), Vector3(0.07, 1.44, ROOM_D), _m_wainscot, false, false)
	for px: float in [-hw + 0.24, hw - 0.24]:
		# Shift East wall middle pilaster to z=+1.32 so it sits cleanly between East Sea Map (z<=+1.015) and Commander Office doorway (z>=+1.61)!
		var mid_pz: float = 1.32 if px > 0.0 else -0.40
		for pz: float in [-7.60, mid_pz, 7.60]:
			InteriorVisualUtils.add_box(shell, Vector3(px, ROOM_H * 0.5, pz), Vector3(0.44, ROOM_H, 0.44), _m_marble_white, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(px, ROOM_H - 0.24, pz), Vector3(0.50, 0.14, 0.50), m_gold, false, false)


func _build_spawn_and_portals() -> void:
	# SpawnPoint looks straight -Z down ceremonial runner over 3D Sandtable to Giant 3-Screen Video Wall!
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 6.20)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Portal 1: Grand South Exit Doors ("exit_to_island")
	var exit_d := Node3D.new()
	exit_d.name = "ExitDoor"
	exit_d.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.08)
	add_child(exit_d)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.48, 0.0), Vector3(2.84, 2.96, 0.16), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.62, 1.36, -0.05), Vector3(1.18, 2.70, 0.08), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.62, 1.36, -0.05), Vector3(1.18, 2.70, 0.08), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.12, 1.18, -0.11), Vector3(0.06, 0.28, 0.06), m_gold, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.12, 1.18, -0.11), Vector3(0.06, 0.28, 0.06), m_gold, false, false)
	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.20, 7.20), 3.0)

	# Portal 2: East Ceremonial Doors -> Commander's Office ("portal:commander_office")
	var off_d := Node3D.new()
	off_d.name = "PortalToCommanderOffice"
	off_d.position = Vector3(ROOM_W * 0.5 - 0.08, 0.0, 2.80)
	add_child(off_d)
	InteriorVisualUtils.add_box(off_d, Vector3(0.0, 1.40, 0.0), Vector3(0.16, 2.80, 2.38), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.05, 1.30, -0.52), Vector3(0.08, 2.56, 1.00), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.05, 1.30,  0.52), Vector3(0.08, 2.56, 1.00), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.11, 1.15, -0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.11, 1.15,  0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.08, 3.02, 0.0), Vector3(0.06, 0.30, 1.98), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.11, 3.02, 0.0), Vector3(0.03, 0.20, 1.84), m_gold, false, false)
	_register_interactable("portal:commander_office", "[E] Vào Phòng Làm Việc Thủ Trưởng", Vector3(11.15, 1.20, 2.80), 3.0)


# ==============================================================================
# ZONE 1A: GIANT 3-SCREEN LIVE TACTICAL VIDEO WALL (NORTH WALL)
# ==============================================================================

func _build_north_tactical_video_wall() -> void:
	var wall := Node3D.new()
	wall.name = "NorthTacticalVideoWall"
	wall.position = Vector3(0.0, 0.0, -ROOM_D * 0.5 + 0.16)
	add_child(wall)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Architectural dark-navy video wall chassis + brushed brass cornice + low tactical plinth
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 2.75, 0.02), Vector3(17.6, 3.38, 0.18), _m_console_dark, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 4.48, 0.08), Vector3(17.8, 0.14, 0.24), m_gold, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 1.02, 0.08), Vector3(17.8, 0.14, 0.24), m_gold, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 0.52, 0.24), Vector3(17.4, 1.00, 0.52), _m_mahogany, true, false, "VideoWallCredenza")
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 4.35, 0.18), Vector3(17.2, 0.04, 0.06), _m_led_white, false, false)

	# Centered high Vietnam National Emblem crowning the Tactical Video Wall
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 4.82, 0.08), Vector3(3.40, 0.52, 0.10), _m_velvet_red, false, false)
	InteriorVisualUtils.add_framed_artwork(wall, Vector3(0.0, 4.78, 0.16), 0.0, Vector2(0.76, 0.76), "national_emblem.png", m_gold, 0.12)

	# Pre-allocate 3 static background templates + 3 live dynamic Images & ImageTextures (0 GC churn!)
	_bg_left = _build_left_screen_template()
	_bg_center = _build_center_screen_template()
	_bg_right = _build_right_screen_template()

	_img_left = Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	_img_center = Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	_img_right = Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	_img_left.blit_rect(_bg_left, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)
	_img_center.blit_rect(_bg_center, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)
	_img_right.blit_rect(_bg_right, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)

	_tex_left = ImageTexture.create_from_image(_img_left)
	_tex_center = ImageTexture.create_from_image(_img_center)
	_tex_right = ImageTexture.create_from_image(_img_right)

	_mat_left = _make_live_screen_mat(_tex_left)
	_mat_center = _make_live_screen_mat(_tex_center)
	_mat_right = _make_live_screen_mat(_tex_right)

	_mount_video_screen(wall, "LiveScreenFleet", Vector3(-5.85, 2.75, 0.14), Vector2(5.15, 2.74), _mat_left)
	_mount_video_screen(wall, "LiveScreenAirOps", Vector3(0.00, 2.75, 0.14), Vector2(5.85, 2.94), _mat_center)
	_mount_video_screen(wall, "LiveScreenIslandInfo", Vector3(5.85, 2.75, 0.14), Vector2(5.15, 2.74), _mat_right)


func _make_live_screen_mat(tex: ImageTexture) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.98, 1.0)
	m.albedo_texture = tex
	m.roughness = 0.24
	m.metallic_specular = 0.22
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.92
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	return m


func _mount_video_screen(parent: Node3D, node_name: String, pos: Vector3, sz: Vector2, mat: StandardMaterial3D) -> void:
	var qm := QuadMesh.new()
	qm.size = sz
	qm.material = mat
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = qm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	parent.add_child(mi)
	_tactical_screen_meshes.append(mi)


# ==============================================================================
# ZONE 1B: DIGNIFIED CEREMONIAL NICHE (NORTH-WEST CEREMONIAL WING)
# ==============================================================================

func _build_sculpted_ho_chi_minh_bust(parent: Node3D, base_y: float, z_ofs: float) -> void:
	var bust := Node3D.new()
	bust.name = "HoChiMinhSculptedBust"
	bust.position = Vector3(0.0, base_y, z_ofs)
	parent.add_child(bust)

	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.055, 0.0), 0.18, 0.25, 0.11, _m_bronze, false, false, 14)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.14, 0.0), 0.14, 0.17, 0.08, _m_bronze, false, false, 12)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.32, 0.0), 0.24, 0.16, 0.32, _m_bronze, false, false, 14)
	for sx: float in [-1.0, 1.0]:
		var sh := _add_sphere(bust, Vector3(sx * 0.23, 0.37, 0.0), 0.15, 0.26, _m_bronze, false)
		sh.scale = Vector3(1.14, 0.92, 0.78)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.51, 0.0), 0.12, 0.14, 0.085, _m_bronze, false, false, 14)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.60, 0.0), 0.095, 0.11, 0.13, _m_bronze, false, false, 12)
	var head := _add_sphere(bust, Vector3(0.0, 0.79, 0.015), 0.165, 0.40, _m_bronze, false)
	head.scale = Vector3(0.95, 1.04, 1.00)
	for sx: float in [-1.0, 1.0]:
		var hair := _add_sphere(bust, Vector3(sx * 0.135, 0.83, -0.025), 0.072, 0.17, _m_bronze, false)
		hair.scale = Vector3(0.65, 1.0, 1.15)
	_add_sphere(bust, Vector3(0.0, 0.85, -0.105), 0.13, 0.21, _m_bronze, false)
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.80, 0.155), Vector3(0.034, 0.08, 0.048), _m_bronze, false, false)
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.72, 0.158), Vector3(0.10, 0.03, 0.038), _m_bronze, false, false)
	var beard := InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.61, 0.132), 0.068, 0.018, 0.17, _m_bronze, false, false, 10)
	beard.rotation.x = 0.18


func _build_ceremonial_niche_and_bust() -> void:
	# Dignified Ceremonial Alcove along West Ceremonial Wing (x = -11.15, z = -4.15, facing East +X!)
	var stg := Node3D.new()
	stg.name = "HQCeremonialNiche"
	stg.position = Vector3(-ROOM_W * 0.5 + 0.85, 0.0, -4.15)
	stg.rotation.y = PI * 0.5
	add_child(stg)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Ceremonial crimson-carpeted dais with brass nosing trim
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.11, 0.12), Vector3(5.60, 0.22, 1.56), _m_carpet, true, false, "CeremonialDais")
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.22, 0.90), Vector3(5.64, 0.03, 0.06), m_gold, false, false)
	# Pleated crimson velvet wall backdrop + gold cornice + warm uplight bar
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 2.48, -0.74), Vector3(5.40, 4.44, 0.10), _m_velvet_red, false, false)
	for pi: int in range(9):
		var px := -2.40 + float(pi) * 0.60
		InteriorVisualUtils.add_cyl(stg, Vector3(px, 2.48, -0.68), 0.09, 0.10, 4.36, _m_velvet_red, false, false, 8)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 4.62, -0.66), Vector3(5.60, 0.20, 0.18), m_gold, false, false)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 4.48, -0.58), Vector3(3.80, 0.05, 0.06), _m_led_white, false, false)

	# Centered National Emblem above the bronze Ho Chi Minh Bust
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 3.68, -0.58), Vector3(0.24, 0.24, 0.18), m_gold, false, false)
	InteriorVisualUtils.add_framed_artwork(stg, Vector3(0.0, 3.68, -0.49), 0.0, Vector2(0.84, 0.84), "national_emblem.png", m_gold, 0.08)

	# Stepped Marble Pedestal & Sculpted Bronze Ho Chi Minh Bust
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.34, -0.08), Vector3(1.32, 0.24, 0.96), _m_marble_white, true, false)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 1.00, -0.08), Vector3(0.92, 1.12, 0.72), _m_marble_white, true, false)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 1.59, -0.08), Vector3(1.04, 0.10, 0.84), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 1.16, 0.295), Vector3(0.62, 0.84, 0.04), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.74, 0.308), Vector3(0.64, 0.06, 0.045), m_gold, false, false)
	_build_sculpted_ho_chi_minh_bust(stg, 1.64, -0.08)

	# Flanking National Flag (Left: vn_flag.png) & Party Flag (Right: art_party_flag.png) on golden standards
	for side: float in [-1.0, 1.0]:
		var fx: float = side * 2.18
		InteriorVisualUtils.add_cyl(stg, Vector3(fx, 0.31, -0.18), 0.22, 0.26, 0.18, _m_mahogany, false, false, 12)
		InteriorVisualUtils.add_cyl(stg, Vector3(fx, 2.08, -0.18), 0.034, 0.044, 3.48, m_gold, false, false, 10)
		InteriorVisualUtils.add_cyl(stg, Vector3(fx, 3.88, -0.18), 0.01, 0.08, 0.22, m_gold, false, false, 8)
		var tex_path := "vn_flag.png" if side < 0.0 else "interiors/military/art_party_flag.png"
		var flag_x := fx - side * 0.76
		InteriorVisualUtils.add_framed_artwork(stg, Vector3(flag_x, 2.86, -0.40), 0.0, Vector2(1.26, 0.84), tex_path, m_gold, 0.06)

	# Potted tropical plants flanking the ceremonial niche
	InteriorVisualUtils.add_potted_plant(stg, Vector3(-3.10, 0.0, 0.32), 1.05)
	InteriorVisualUtils.add_potted_plant(stg, Vector3( 3.10, 0.0, 0.32), 1.05)


# ==============================================================================
# ZONE 2: ENLARGED 3D TRUONG SA ARCHIPELAGO SANDTABLE (6.2m x 3.7m)
# ==============================================================================

func _build_3d_archipelago_sandtable() -> void:
	var st := Node3D.new()
	st.name = "TruongSa3DSandtable"
	st.position = Vector3(0.0, 0.0, -0.35)
	add_child(st)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_rwy := WorldBuilderUtils.get_mat("runway_asphalt")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_beacon := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.72), Color(1.0, 0.90, 0.45), 2.8)
	var m_sub := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.12, 0.15, 0.19), Vector3(2.0, 2.0, 2.0), 0.35, 0.38, 0.40)
	var m_ship := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.68, 0.74, 0.80), Vector3(2.0, 2.0, 2.0), 0.30, 0.40, 0.30)

	# Carved Mahogany Pedestal & Enlarged Relief Basin (6.20m x 3.70m, deck top y = 0.94m)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.39, 0.0), Vector3(5.32, 0.78, 2.92), _m_mahogany, true, true, "SandtableBase")
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.86, 0.0), Vector3(6.20, 0.18, 3.70), _m_mahogany, true, true, "SandtableRim")
	# Brushed brass perimeter bezel & low museum glass guard
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.96, -1.80), Vector3(6.24, 0.05, 0.10), m_gold, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.96,  1.80), Vector3(6.24, 0.05, 0.10), m_gold, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-3.05, 0.96, 0.0), Vector3(0.10, 0.05, 3.74), m_gold, false, false)
	InteriorVisualUtils.add_box(st, Vector3( 3.05, 0.96, 0.0), Vector3(0.10, 0.05, 3.74), m_gold, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 1.06, -1.77), Vector3(6.02, 0.16, 0.02), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 1.06,  1.77), Vector3(6.02, 0.16, 0.02), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-3.02, 1.06, 0.0), Vector3(0.02, 0.16, 3.52), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(st, Vector3( 3.02, 1.06, 0.0), Vector3(0.02, 0.16, 3.52), _m_glass_clear, false, false)

	# Illuminated Bathymetric Turquoise Ocean Relief Bed (y = 0.945m)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.945, 0.0), Vector3(5.84, 0.04, 3.34), _m_ocean_glow, false, false)

	# 1. Central Hero Mound: Đảo Trường Sa Lớn with Runway 09/27, 3-Story HQ, Lighthouse, Pier & Flag
	InteriorVisualUtils.add_cyl(st, Vector3(-0.28, 0.975, 0.12), 0.90, 1.10, 0.03, _m_reef_glow, false, false, 20)
	InteriorVisualUtils.add_cyl(st, Vector3(-0.28, 1.005, 0.12), 0.68, 0.78, 0.06, _m_sand, false, false, 18)
	InteriorVisualUtils.add_cyl(st, Vector3(-0.28, 1.045, 0.12), 0.54, 0.64, 0.04, _m_island_green, false, false, 18)
	InteriorVisualUtils.add_box(st, Vector3(-0.28, 1.072, -0.06), Vector3(0.82, 0.015, 0.12), m_rwy, false, false)
	InteriorVisualUtils.add_box(st, Vector3( 0.12, 1.025,  0.60), Vector3(0.52, 0.03, 0.09), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-0.28, 1.095,  0.14), Vector3(0.18, 0.07, 0.10), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-0.28, 1.138,  0.14), Vector3(0.12, 0.035, 0.09), m_red, false, false)
	# V7.1.1 Miniature Lighthouse relocated to the SE coastal cape rim overlooking the Naval Pier
	InteriorVisualUtils.add_cyl(st, Vector3( 0.14, 1.14,   0.38), 0.024, 0.036, 0.19, m_white, false, false, 10)
	InteriorVisualUtils.add_cyl(st, Vector3( 0.14, 1.24,   0.38), 0.026, 0.026, 0.035, m_beacon, false, false, 10)
	InteriorVisualUtils.add_cyl(st, Vector3(-0.38, 1.16,   0.24), 0.012, 0.012, 0.24, m_gold, false, false, 8)
	InteriorVisualUtils.add_box(st, Vector3(-0.31, 1.25,   0.24), Vector3(0.11, 0.07, 0.015), m_red, false, false)

	# 2. Surrounding Trường Sa Archipelago Islands & Atolls
	var atolls: Array[Array] = [
		[Vector3(-2.12, 0.975, -1.04), 0.45, 0.26], # Song Tu Tay (NW)
		[Vector3(-1.12, 0.975, -0.74), 0.37, 0.22], # Nam Yet
		[Vector3(-0.18, 0.975, -1.02), 0.33, 0.20], # Son Ca
		[Vector3( 0.96, 0.975, -0.72), 0.42, 0.24], # Sinh Ton
		[Vector3( 1.72, 0.975, -0.10), 0.35, 0.20], # Truong Sa Dong
		[Vector3(-1.82, 0.975,  0.90), 0.31, 0.17], # An Bang
		[Vector3( 0.84, 0.975,  0.96), 0.33, 0.19], # Da Tay / Da Lat
	]
	for at: Array in atolls:
		var pos: Vector3 = at[0]
		var r_reef: float = float(at[1])
		var r_land: float = float(at[2])
		InteriorVisualUtils.add_cyl(st, pos, r_reef, r_reef * 1.12, 0.025, _m_reef_glow, false, false, 14)
		InteriorVisualUtils.add_cyl(st, pos + Vector3(0.0, 0.03, 0.0), r_land, r_land * 1.15, 0.045, _m_island_green, false, false, 12)
		InteriorVisualUtils.add_cyl(st, pos + Vector3(0.0, 0.09, 0.0), 0.012, 0.012, 0.09, m_red, false, false, 6)

	# 3. Offshore DK1/15 Steel Platform Model in SE Corner
	var dk := Vector3(2.18, 0.98, 1.04)
	for lx: float in [-0.08, 0.08]:
		for lz: float in [-0.08, 0.08]:
			InteriorVisualUtils.add_cyl(st, dk + Vector3(lx, 0.06, lz), 0.014, 0.014, 0.12, m_steel, false, false, 6)
	InteriorVisualUtils.add_box(st, dk + Vector3(0.0, 0.12, 0.0), Vector3(0.22, 0.04, 0.22), m_steel, false, false)
	InteriorVisualUtils.add_box(st, dk + Vector3(0.0, 0.16, 0.0), Vector3(0.18, 0.03, 0.18), m_gold, false, false)

	# 4. Sculpted Miniature Naval Fleet Silhouettes (HQ-182, CSB 8002, CSB 8005, Molniya 375, HQ-571, CQ-01)
	var mini_sub := InteriorVisualUtils.add_cyl(st, Vector3(0.06, 0.995, 0.88), 0.034, 0.034, 0.34, m_sub, false, false, 10)
	mini_sub.rotation.z = PI * 0.5
	InteriorVisualUtils.add_box(st, Vector3(0.10, 1.035, 0.88), Vector3(0.075, 0.052, 0.028), m_sub, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.95, 0.995, 0.42), Vector3(0.38, 0.05, 0.078), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.92, 1.040, 0.42), Vector3(0.14, 0.05, 0.052), m_red, false, false)
	InteriorVisualUtils.add_box(st, Vector3(1.56, 0.992, 0.64), Vector3(0.24, 0.042, 0.056), m_ship, false, false)
	InteriorVisualUtils.add_box(st, Vector3(1.54, 1.028, 0.64), Vector3(0.09, 0.040, 0.042), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-1.32, 0.998, 0.46), Vector3(0.32, 0.054, 0.080), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-1.38, 1.040, 0.46), Vector3(0.10, 0.046, 0.062), m_red, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.36, 0.990, 0.56), Vector3(0.13, 0.032, 0.044), WorldBuilderUtils.get_mat("beacon_green"), false, false)

	# 5. Live 3D Sandtable LED Marker Pool (6 reusable emissive dots, 1 MultiMesh DC, 0 dynamic lights, 0 alloc!)
	_build_sandtable_led_pool(st)


func _build_sandtable_led_pool(sandtable_root: Node3D) -> void:
	_led_pos_pool.resize(SANDTABLE_LED_POOL_SIZE)
	_led_col_pool.resize(SANDTABLE_LED_POOL_SIZE)
	_led_active_pool.resize(SANDTABLE_LED_POOL_SIZE)
	_led_freq_pool.resize(SANDTABLE_LED_POOL_SIZE)
	for i: int in range(SANDTABLE_LED_POOL_SIZE):
		_led_pos_pool[i] = Vector3(0.0, 1.08, 0.0)
		_led_col_pool[i] = Color(0.25, 1.0, 1.0, 1.0)
		_led_active_pool[i] = 0
		_led_freq_pool[i] = 3.2

	var led_sphere := SphereMesh.new()
	led_sphere.radius = 0.036
	led_sphere.height = 0.072
	led_sphere.radial_segments = 10
	led_sphere.rings = 6

	_sandtable_led_mat = StandardMaterial3D.new()
	_sandtable_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sandtable_led_mat.vertex_color_use_as_albedo = true
	_sandtable_led_mat.albedo_color = Color.WHITE
	led_sphere.material = _sandtable_led_mat

	_sandtable_led_mm = MultiMesh.new()
	_sandtable_led_mm.transform_format = MultiMesh.TRANSFORM_3D
	_sandtable_led_mm.use_colors = true
	_sandtable_led_mm.instance_count = SANDTABLE_LED_POOL_SIZE
	_sandtable_led_mm.mesh = led_sphere
	for i: int in range(SANDTABLE_LED_POOL_SIZE):
		_sandtable_led_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, 1.05, 0.0)))
		_sandtable_led_mm.set_instance_color(i, Color(0.04, 0.88, 1.0, 1.0))

	_sandtable_led_inst = MultiMeshInstance3D.new()
	_sandtable_led_inst.name = "SandtableLiveLEDMarkers"
	_sandtable_led_inst.multimesh = _sandtable_led_mm
	_sandtable_led_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sandtable_led_inst.set_meta("no_batch", true)
	sandtable_root.add_child(_sandtable_led_inst)


func _world_to_sandtable_local(wx: float, wz: float, alt_m: float, is_air: bool, is_sea_vessel: bool = false) -> Vector3:
	# Maps Truong Sa (0, -240) -> (-0.28, ..., +0.12), spanning +-3000m neatly inside 5.84m x 3.34m basin!
	var sx := clampf(-0.28 + wx * 0.00090, -2.78, 2.78)
	var sz := clampf(0.12 + (wz + 240.0) * 0.00050, -1.54, 1.54)
	var rel_isl := Vector2(sx - (-0.28), sz - 0.12)
	var dist_isl := rel_isl.length()

	# Keep surface ships outside oversized miniature central island mound (r=0.64m) into glowing turquoise harbor water!
	if is_sea_vessel and dist_isl < 0.78:
		var dir_out := rel_isl.normalized() if dist_isl > 0.01 else Vector2(0.75, 0.66).normalized()
		sx = clampf(-0.28 + dir_out.x * 0.80, -2.78, 2.78)
		sz = clampf(0.12 + dir_out.y * 0.80, -1.54, 1.54)
		dist_isl = 0.80

	var sy: float
	if is_air:
		sy = 1.20 + clampf(alt_m / 360.0, 0.0, 1.0) * 0.16
	elif dist_isl < 0.70:
		# Parked aircraft over central island runway clears grass mound (1.065m) & runway strip (1.080m)!
		sy = 1.135
	else:
		sy = 1.055
	return Vector3(sx, sy, sz)


func _sync_sandtable_led_targets(c4: Dictionary, csb_pos: Vector2) -> void:
	if _led_active_pool.size() < SANDTABLE_LED_POOL_SIZE:
		return
	for i: int in range(SANDTABLE_LED_POOL_SIZE):
		_led_active_pool[i] = 0

	# Prefer live CSB 8002 coordinate from C4ISR friendly pool if available
	var live_csb := csb_pos
	var fu_v: Variant = c4.get("friendly_units", [])
	if fu_v is Array and (fu_v as Array).size() > 6:
		var u6: Variant = (fu_v as Array)[6]
		if u6 is Dictionary and (u6 as Dictionary).get("pos") is Vector3:
			var cp3 := (u6 as Dictionary)["pos"] as Vector3
			live_csb = Vector2(cp3.x, cp3.z)

	# Slot 0: Live C-295 AEW&C 8904 (vivid electric cyan LED!)
	var aewc_pos: Vector3 = c4.get("aewc_pos", Vector3(142.0, 2.585, -296.0)) as Vector3
	var aewc_alt: float = float(c4.get("aewc_alt_m", 0.0))
	var aewc_air: bool = bool(c4.get("aewc_airborne", false)) or aewc_alt > 6.0
	_led_pos_pool[0] = _world_to_sandtable_local(aewc_pos.x, aewc_pos.z, aewc_alt, aewc_air, false)
	_led_col_pool[0] = Color(0.04, 0.90, 1.0, 1.0) if bool(c4.get("aewc_on_station", false)) else Color(0.08, 0.72, 0.96, 1.0)
	_led_freq_pool[0] = 3.6 if aewc_air else 1.8
	_led_active_pool[0] = 1

	# Slot 1: Live CSB 8002 Coast Guard flagship (vivid naval azure blue LED in harbor/ocean!)
	_led_pos_pool[1] = _world_to_sandtable_local(live_csb.x, live_csb.y, 0.0, false, true)
	_led_col_pool[1] = Color(0.14, 0.50, 1.0, 1.0)
	_led_freq_pool[1] = 2.4
	_led_active_pool[1] = 1

	# Slots 2..5: Up to 4 live C4ISR dynamic tracks (vivid AgX-safe Red / Amber / Emerald!)
	var tracks_v: Variant = c4.get("active_tracks", [])
	if tracks_v is Array:
		var tracks := tracks_v as Array
		var slot_i := 2
		for ti: int in range(tracks.size()):
			if slot_i >= SANDTABLE_LED_POOL_SIZE:
				break
			var tv: Variant = tracks[ti]
			if not (tv is Dictionary):
				continue
			var tr := tv as Dictionary
			var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
			var dom: String = str(tr.get("domain", "AIR"))
			var iff_s: String = str(tr.get("iff", "UNKNOWN"))
			_led_pos_pool[slot_i] = _world_to_sandtable_local(tp.x, tp.z, float(tr.get("alt_m", tp.y)), dom == "AIR", dom == "SEA")
			if iff_s == "HOSTILE":
				_led_col_pool[slot_i] = Color(1.0, 0.06, 0.04, 1.0)
				_led_freq_pool[slot_i] = 7.5
			elif iff_s == "CIVIL_SAFE":
				_led_col_pool[slot_i] = Color(0.06, 0.94, 0.32, 1.0)
				_led_freq_pool[slot_i] = 2.6
			else:
				_led_col_pool[slot_i] = Color(1.0, 0.64, 0.02, 1.0)
				_led_freq_pool[slot_i] = 5.4
			_led_active_pool[slot_i] = 1
			slot_i += 1


func _tick_sandtable_leds() -> void:
	if _sandtable_led_mm == null or _led_active_pool.size() < SANDTABLE_LED_POOL_SIZE:
		return
	for i: int in range(SANDTABLE_LED_POOL_SIZE):
		if _led_active_pool[i] == 0:
			_sandtable_led_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0.0, 1.05, 0.0)))
			continue
		var wave := 0.5 + 0.5 * sin(_led_blink_t * _led_freq_pool[i] + float(i) * 1.1)
		var sc := 0.80 + wave * 0.48
		# Controlled gain (0.76..1.18) preserves vivid saturated Red/Amber/Cyan under AgX tonemapper!
		var gain := 0.76 + wave * 0.42
		var bc := _led_col_pool[i]
		_sandtable_led_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), _led_pos_pool[i]))
		_sandtable_led_mm.set_instance_color(i, Color(bc.r * gain, bc.g * gain, bc.b * gain, 1.0))


# ==============================================================================
# ZONE 3: SENIOR BRIEFING CHAIRS, 4 WING WORKSTATIONS, WINDOWS & ARTWORK
# ==============================================================================

func _add_leather_chair(pos: Vector3, rot_y: float) -> void:
	# Exact seat top Y = 0.50m matching seat_height = 0.50!
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = rot_y
	add_child(ch)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.25, 0.0), Vector3(0.62, 0.50, 0.58), _m_leather, true, false)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.76, 0.24), Vector3(0.62, 0.58, 0.12), _m_leather, false, false)
	for ax: float in [-0.29, 0.29]:
		InteriorVisualUtils.add_box(ch, Vector3(ax, 0.58, 0.0), Vector3(0.07, 0.07, 0.50), _m_mahogany, false, false)


func _build_wing_workstations_and_seating() -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_inox := WorldBuilderUtils.get_mat("stainless")
	var m_beacon_r := WorldBuilderUtils.get_mat("beacon_red")
	var m_beacon_g := WorldBuilderUtils.get_mat("beacon_green")
	var m_beacon_w := WorldBuilderUtils.get_mat("beacon_white")

	# Senior Command Briefing Armchairs flanking the 3D Sandtable (keeps (0, 0, 3.35) 100% open!)
	var briefing_chairs: Array[Array] = [
		[Vector3(-4.25, 0.0, -0.35), -PI * 0.5],
		[Vector3( 4.25, 0.0, -0.35),  PI * 0.5],
		[Vector3(-1.70, 0.0,  2.40),  0.0],
		[Vector3( 1.70, 0.0,  2.40),  0.0],
	]
	for cs: Array in briefing_chairs:
		_add_leather_chair(cs[0] as Vector3, float(cs[1]))

	# ------------------------------------------------------------------
	# WEST WING WORKSTATION 1A: Fleet Operations Console (x = -10.55, z = +0.55)
	# ------------------------------------------------------------------
	var ws_fleet := Node3D.new()
	ws_fleet.name = "FleetOpsWorkstation"
	ws_fleet.position = Vector3(-10.55, 0.0, 0.55)
	add_child(ws_fleet)
	InteriorVisualUtils.add_box(ws_fleet, Vector3(0.0, 0.40, 0.0), Vector3(1.12, 0.80, 2.25), _m_console_dark, true, false)
	InteriorVisualUtils.add_box(ws_fleet, Vector3(0.0, 0.82, 0.0), Vector3(1.18, 0.05, 2.32), _m_mahogany, false, false)
	# Dual fleet tracking monitors + keyboard
	for mz: float in [-0.46, 0.46]:
		InteriorVisualUtils.add_box(ws_fleet, Vector3(-0.22, 1.12, mz), Vector3(0.07, 0.44, 0.72), _m_console_dark, false, false)
		InteriorVisualUtils.add_box(ws_fleet, Vector3(-0.18, 1.12, mz), Vector3(0.02, 0.38, 0.66), _m_screen_cyan, false, false)
		InteriorVisualUtils.add_box(ws_fleet, Vector3(-0.22, 0.88, mz), Vector3(0.14, 0.08, 0.16), m_steel, false, false)
	InteriorVisualUtils.add_box(ws_fleet, Vector3(0.24, 0.86, 0.0), Vector3(0.24, 0.03, 0.58), m_steel, false, false)
	_add_leather_chair(Vector3(-9.25, 0.0, 0.55), PI * 0.5)

	# ------------------------------------------------------------------
	# WEST WING WORKSTATION 1B: Fleet & DK1 HF/VHF Radio Station (x = -10.55, z = +3.10)
	# ------------------------------------------------------------------
	var ws_radio := Node3D.new()
	ws_radio.name = "DK1RadioWorkstation"
	ws_radio.position = Vector3(-10.55, 0.0, 3.10)
	add_child(ws_radio)
	InteriorVisualUtils.add_box(ws_radio, Vector3(0.0, 0.40, 0.0), Vector3(1.12, 0.80, 2.28), _m_console_dark, true, false)
	InteriorVisualUtils.add_box(ws_radio, Vector3(0.0, 0.82, 0.0), Vector3(1.18, 0.05, 2.34), _m_mahogany, false, false)
	# Stacked HF/VHF military transceivers with tuning dials
	InteriorVisualUtils.add_box(ws_radio, Vector3(-0.20, 1.08, -0.58), Vector3(0.46, 0.48, 0.76), m_steel, false, false)
	for dy: float in [0.96, 1.18]:
		for dz: float in [-0.80, -0.60, -0.40]:
			var dial := InteriorVisualUtils.add_cyl(ws_radio, Vector3(0.04, dy, dz), 0.032, 0.032, 0.03, m_inox, false, false, 8)
			dial.rotation.z = PI * 0.5
	# Dual illuminated waveform displays
	for wz: float in [0.18, 0.76]:
		InteriorVisualUtils.add_box(ws_radio, Vector3(-0.24, 1.14, wz), Vector3(0.08, 0.36, 0.48), _m_console_dark, false, false)
		InteriorVisualUtils.add_box(ws_radio, Vector3(-0.19, 1.14, wz), Vector3(0.02, 0.30, 0.42), _m_screen_emerald, false, false)
	# Gooseneck desk microphone + signal lamp indicator panel
	InteriorVisualUtils.add_box(ws_radio, Vector3(0.24, 0.87, -0.18), Vector3(0.14, 0.05, 0.16), m_steel, false, false)
	var mic_stem := InteriorVisualUtils.add_cyl(ws_radio, Vector3(0.24, 1.03, -0.18), 0.012, 0.014, 0.28, m_inox, false, false, 6)
	mic_stem.rotation.z = -0.32
	InteriorVisualUtils.add_cyl(ws_radio, Vector3(0.30, 1.15, -0.18), 0.024, 0.020, 0.05, _m_console_dark, false, false, 8)
	# Signal lamp panel (Green / Amber / Red)
	InteriorVisualUtils.add_box(ws_radio, Vector3(-0.12, 1.44, -0.58), Vector3(0.10, 0.16, 0.62), _m_console_dark, false, false)
	InteriorVisualUtils.add_box(ws_radio, Vector3(-0.06, 1.44, -0.76), Vector3(0.03, 0.07, 0.10), m_beacon_g, false, false)
	InteriorVisualUtils.add_box(ws_radio, Vector3(-0.06, 1.44, -0.58), Vector3(0.03, 0.07, 0.10), m_beacon_w, false, false)
	InteriorVisualUtils.add_box(ws_radio, Vector3(-0.06, 1.44, -0.40), Vector3(0.03, 0.07, 0.10), m_beacon_r, false, false)
	_add_leather_chair(Vector3(-9.25, 0.0, 3.10), PI * 0.5)

	# (AirspaceUAVWorkstation at Z=+5.65 retired in v8.2.0 to open the 2.70m mahogany archway into West Wing Phòng Quân Lực!)

	# ------------------------------------------------------------------
	# EAST WING WORKSTATION 3: Cipher & Server Rack Station (x = +10.75, z = -4.45)
	# ------------------------------------------------------------------
	var ws_cipher := Node3D.new()
	ws_cipher.name = "CipherServerStation"
	ws_cipher.position = Vector3(10.75, 0.0, -4.45)
	add_child(ws_cipher)
	# 2 Tall Matte-Navy Server Racks with blinking green LED strips!
	for rz: float in [-0.72, 0.46]:
		InteriorVisualUtils.add_box(ws_cipher, Vector3(0.15, 1.20, rz), Vector3(0.86, 2.40, 0.94), _m_console_dark, true, false)
		InteriorVisualUtils.add_box(ws_cipher, Vector3(-0.30, 1.20, rz), Vector3(0.04, 2.24, 0.82), m_steel, false, false)
		for row_i: int in range(6):
			var ly := 0.42 + float(row_i) * 0.32
			var led_mi := MeshInstance3D.new()
			var lbm := BoxMesh.new()
			lbm.size = Vector3(0.025, 0.032, 0.54)
			lbm.material = _m_server_led_a if ((row_i + (0 if rz < 0.0 else 1)) % 2 == 0) else _m_server_led_b
			led_mi.mesh = lbm
			led_mi.position = Vector3(-0.33, ly, rz)
			led_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			led_mi.set_meta("no_batch", true)
			ws_cipher.add_child(led_mi)
	# Tactical Order Printer Desk beside the server racks
	InteriorVisualUtils.add_box(ws_cipher, Vector3(0.05, 0.40, 1.66), Vector3(0.96, 0.80, 1.12), _m_mahogany, true, false)
	InteriorVisualUtils.add_box(ws_cipher, Vector3(0.02, 0.98, 1.66), Vector3(0.56, 0.34, 0.62), m_white, false, false)
	InteriorVisualUtils.add_box(ws_cipher, Vector3(-0.28, 0.94, 1.66), Vector3(0.16, 0.03, 0.42), m_white, false, false)
	InteriorVisualUtils.add_box(ws_cipher, Vector3(-0.18, 1.16, 1.66), Vector3(0.24, 0.02, 0.36), _m_screen_emerald, false, false)

	# ------------------------------------------------------------------
	# EAST WING WORKSTATION 4: Logistics & Civil Affairs Desk (x = +10.35, z = -0.85)
	# ------------------------------------------------------------------
	var ws_log := Node3D.new()
	ws_log.name = "LogisticsCivilDesk"
	ws_log.position = Vector3(10.35, 0.0, -0.85)
	add_child(ws_log)
	InteriorVisualUtils.add_box(ws_log, Vector3(0.0, 0.40, 0.0), Vector3(1.24, 0.80, 2.75), _m_mahogany, true, false)
	InteriorVisualUtils.add_box(ws_log, Vector3(0.0, 0.82, 0.0), Vector3(1.32, 0.06, 2.84), _m_mahogany, false, false)
	# Island map spread + rolled charts + open duty logbook
	InteriorVisualUtils.add_box(ws_log, Vector3(-0.08, 0.86, -0.58), Vector3(0.84, 0.015, 1.05), m_white, false, false)
	InteriorVisualUtils.add_box(ws_log, Vector3(-0.08, 0.872, -0.58), Vector3(0.76, 0.008, 0.94), _m_ocean_glow, false, false)
	InteriorVisualUtils.add_box(ws_log, Vector3(-0.16, 0.87, 0.36), Vector3(0.38, 0.035, 0.52), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(ws_log, Vector3(-0.16, 0.892, 0.36), Vector3(0.32, 0.012, 0.46), m_white, false, false)
	# Secure Red Hotline Phone
	InteriorVisualUtils.add_box(ws_log, Vector3(0.24, 0.90, 0.88), Vector3(0.24, 0.11, 0.24), _m_hotline_red, false, false)
	InteriorVisualUtils.add_box(ws_log, Vector3(0.24, 0.97, 0.88), Vector3(0.08, 0.05, 0.26), _m_hotline_red, false, false)
	# Vietnamese Tea Service Tray (brass tray, ceramic teapot & 3 teacups for HQ Aide!)
	InteriorVisualUtils.add_box(ws_log, Vector3(-0.20, 0.865, 1.04), Vector3(0.42, 0.025, 0.42), m_gold, false, false)
	InteriorVisualUtils.add_cyl(ws_log, Vector3(-0.22, 0.95, 1.04), 0.07, 0.09, 0.14, m_white, false, false, 10)
	for tz: float in [0.90, 1.04, 1.18]:
		InteriorVisualUtils.add_cyl(ws_log, Vector3(-0.08, 0.91, tz), 0.035, 0.030, 0.06, m_white, false, false, 8)

	# Framed Strategic East Sea Map & Truong Sa Sunrise Artwork on East Wall above Logistics Desk & South Wall
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(ROOM_W * 0.5 - 0.06, 2.75, -0.85),
		-PI * 0.5,
		Vector2(3.60, 1.80),
		"interiors/military/art_tactical_east_sea_map.png",
		m_gold,
		0.14
	)
	# Framed Truong Sa Sunrise Artwork centered cleanly at Z=+2.15 (Z[+0.55..+3.75] clears archway at Z=+4.35!)
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(-ROOM_W * 0.5 + 0.06, 2.85, 2.15),
		PI * 0.5,
		Vector2(3.20, 1.60),
		"interiors/military/art_truong_sa_sunrise.png",
		m_gold,
		0.08
	)

	# Grand Live Scenic Coastal Windows on South-West Bay & East-South Bay!
	# (South-East Scenic Window at (+6.40, 2.60, +8.0) removed to mount the 8-Channel Military Security CCTV Wall!)
	InteriorVisualUtils.add_scenic_window(
		self,
		Vector3(-6.40, 2.60, ROOM_D * 0.5),
		PI,
		3.20,
		1.95,
		Color(0.68, 0.14, 0.14),
		0,
		true,
		true,
		true,
		_m_mahogany
	)
	InteriorVisualUtils.add_scenic_window(
		self,
		Vector3(ROOM_W * 0.5, 2.60, 5.75),
		-PI * 0.5,
		2.60,
		1.80,
		Color(0.68, 0.14, 0.14),
		2,
		true,
		true,
		true,
		_m_mahogany
	)

	# Potted indoor tropical greenery flanking South entrance doors & East/West corners
	InteriorVisualUtils.add_potted_plant(self, Vector3(-2.35, 0.0, ROOM_D * 0.5 - 0.90), 1.02)
	InteriorVisualUtils.add_potted_plant(self, Vector3( 2.35, 0.0, ROOM_D * 0.5 - 0.90), 1.02)
	InteriorVisualUtils.add_potted_plant(self, Vector3( 9.45, 0.0, -7.05), 1.05)


# ==============================================================================
# ZONE 3B: SOUTH-EAST 8-CHANNEL REAL-TIME MILITARY SECURITY CCTV WALL & CONSOLE
# ==============================================================================

func _build_southeast_cctv_wall_and_console() -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_inox := WorldBuilderUtils.get_mat("stainless")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_beacon_r := WorldBuilderUtils.get_mat("beacon_red")
	var m_beacon_g := WorldBuilderUtils.get_mat("beacon_green")
	var m_beacon_w := WorldBuilderUtils.get_mat("beacon_white")

	# 1. Single Ultra-Lean 3D Hero SubViewport (< 2.0 MB VRAM, Visual Layer 1, 0 shadows/MSAA/occlusion, 0 get_image()!)
	var vp_h := SubViewport.new()
	vp_h.name = "CCTVHeroViewport"
	vp_h.size = CCTV_HERO_SIZE
	vp_h.own_world_3d = false
	vp_h.transparent_bg = false
	vp_h.msaa_3d = Viewport.MSAA_DISABLED
	vp_h.msaa_2d = Viewport.MSAA_DISABLED
	vp_h.positional_shadow_atlas_size = 0
	vp_h.use_occlusion_culling = false
	vp_h.mesh_lod_threshold = 4.0
	vp_h.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp_h.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp_h)
	_vp_hero = vp_h

	var cam_h := Camera3D.new()
	cam_h.name = "CCTVHeroCamera"
	cam_h.cull_mask = 1
	cam_h.fov = 60.0
	cam_h.near = 0.5
	cam_h.far = 480.0
	cam_h.current = true
	vp_h.add_child(cam_h)
	_cam_hero = cam_h

	# 2. Matte Dark-Gunmetal Video Wall Chassis flush against South Wall: X[+3.80..+10.20], Y[1.05..4.35], Z=+7.82
	# Rotated PI around Y so local +Z faces Room -Z (into Main Hall) and UVs/Labels read left-to-right!
	var wall := Node3D.new()
	wall.name = "SouthEastCCTVVideoWall"
	wall.position = Vector3(7.00, 0.0, 7.82)
	wall.rotation.y = PI
	add_child(wall)

	# Main gunmetal chassis (6.40m wide x 3.30m tall x 0.24m deep -> Z in [7.70..7.94]) + steel trim + lower cable plinth
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 2.70, 0.0), Vector3(6.40, 3.30, 0.24), _m_console_dark, true, false, "CCTVChassis")
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 0.52, -0.02), Vector3(6.24, 1.04, 0.22), m_steel, true, false, "CCTVWallPlinth")
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 4.38, 0.04), Vector3(6.48, 0.08, 0.28), m_gold, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 1.02, 0.04), Vector3(6.48, 0.08, 0.28), m_gold, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(-3.21, 2.70, 0.03), Vector3(0.06, 3.36, 0.26), m_steel, false, false)
	InteriorVisualUtils.add_box(wall, Vector3( 3.21, 2.70, 0.03), Vector3(0.06, 3.36, 0.26), m_steel, false, false)

	# Header Banner: "HỆ THỐNG GIÁM SÁT AN NINH QUÂN SỰ · TRƯỜNG SA CCTV 24/7"
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 4.08, 0.130), Vector3(6.22, 0.34, 0.03), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 3.90, 0.135), Vector3(6.22, 0.03, 0.02), m_gold, false, false)
	var hdr := Label3D.new()
	hdr.name = "CCTVWallHeaderLabel"
	hdr.position = Vector3(0.08, 4.08, 0.155)
	hdr.text = "HỆ THỐNG GIÁM SÁT AN NINH QUÂN SỰ · TRƯỜNG SA CCTV 24/7"
	hdr.font_size = 24
	hdr.pixel_size = 0.0028
	hdr.outline_size = 5
	hdr.modulate = Color(1.0, 0.90, 0.36)
	hdr.outline_modulate = Color(0.16, 0.03, 0.03)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hdr.set_meta("no_batch", true)
	wall.add_child(hdr)

	_m_cctv_status_led = InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.46), Color(0.16, 1.0, 0.42), 2.2)
	var led_bm := BoxMesh.new()
	led_bm.size = Vector3(0.11, 0.07, 0.025)
	led_bm.material = _m_cctv_status_led
	var led_mi := MeshInstance3D.new()
	led_mi.name = "CCTVLiveStatusLED"
	led_mi.mesh = led_bm
	led_mi.position = Vector3(-2.96, 4.08, 0.148)
	led_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	led_mi.set_meta("no_batch", true)
	wall.add_child(led_mi)

	# 3. Center Hero Live Screen (2.60m x 1.46m at world (7.00, 2.75, +7.68) = local (0.0, 2.75, +0.14))
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 2.75, 0.124), Vector3(2.70, 1.56, 0.014), _m_screen_cyan, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 2.75, 0.132), Vector3(2.64, 1.50, 0.010), m_dark, false, false)

	_mat_cctv_hero = StandardMaterial3D.new()
	_mat_cctv_hero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cctv_hero.albedo_color = Color(1.0, 1.0, 1.0)
	_mat_cctv_hero.albedo_texture = _vp_hero.get_texture()
	_mat_cctv_hero.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	var hero_qm := QuadMesh.new()
	hero_qm.size = Vector2(2.60, 1.46)
	hero_qm.material = _mat_cctv_hero
	var hero_mi := MeshInstance3D.new()
	hero_mi.name = "CCTVHeroLiveScreen"
	hero_mi.mesh = hero_qm
	hero_mi.position = Vector3(0.0, 2.75, 0.140)
	hero_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero_mi.set_meta("no_batch", true)
	wall.add_child(hero_mi)
	_mesh_cctv_hero = hero_mi

	# Active Hero Channel Caption & Operator Prompt Bar below Hero screen
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 1.66, 0.128), Vector3(2.70, 0.34, 0.022), m_dark, false, false)
	var h_lbl := Label3D.new()
	h_lbl.name = "CCTVHeroChannelLabel"
	h_lbl.position = Vector3(0.0, 1.72, 0.146)
	h_lbl.font_size = 20
	h_lbl.pixel_size = 0.0023
	h_lbl.outline_size = 4
	h_lbl.modulate = Color(0.42, 0.96, 1.0)
	h_lbl.outline_modulate = Color(0.02, 0.06, 0.10)
	h_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h_lbl.set_meta("no_batch", true)
	wall.add_child(h_lbl)
	_cctv_hero_label = h_lbl

	var sub_lbl := Label3D.new()
	sub_lbl.name = "CCTVHeroSubLabel"
	sub_lbl.position = Vector3(0.0, 1.54, 0.146)
	sub_lbl.text = "[E] MỞ BẢNG ĐIỀU KHIỂN CAMERA · PTZ · ZOOM 4X"
	sub_lbl.font_size = 16
	sub_lbl.pixel_size = 0.0020
	sub_lbl.outline_size = 3
	sub_lbl.modulate = Color(0.86, 0.94, 0.88)
	sub_lbl.outline_modulate = Color(0.02, 0.05, 0.08)
	sub_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sub_lbl.set_meta("no_batch", true)
	wall.add_child(sub_lbl)

	# 4. 8 Surrounding Live Channel Tiles (4 Left 2x2 + 4 Right 2x2 around Hero, pre-allocated 160x90 ImageTextures!)
	# Strict non-overlapping layout flush inside 6.40m chassis X[-3.20..+3.20]:
	# Left 2x2: cols -2.68, -1.80 | Right 2x2: cols +1.80, +2.68 | Rows: Y=3.24 (top), Y=2.34 (bottom)
	var tile_coords: Array[Vector2] = [
		Vector2(-2.68, 3.24), # CAM-01
		Vector2(-1.80, 3.24), # CAM-02
		Vector2(-2.68, 2.34), # CAM-03
		Vector2(-1.80, 2.34), # CAM-04
		Vector2( 1.80, 3.24), # CAM-05
		Vector2( 2.68, 3.24), # CAM-06
		Vector2( 1.80, 2.34), # CAM-07
		Vector2( 2.68, 2.34), # CAM-08
	]
	var tile_sz := Vector2(0.82, 0.46)

	for ci: int in range(CCTV_CHANNELS.size()):
		var ch: Dictionary = CCTV_CHANNELS[ci]
		var tc: Vector2 = tile_coords[ci]

		var ph_img := _build_cctv_status_tile_image(ch)
		var ph_tex := ImageTexture.create_from_image(ph_img)
		_cctv_thumb_imgs.append(ph_img)
		_cctv_thumb_texs.append(ph_tex)

		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.16, 0.22, 0.28)
		bmat.roughness = 0.45
		bmat.emission_enabled = true
		bmat.emission = Color(0.16, 0.88, 1.0)
		bmat.emission_energy_multiplier = 0.0
		_cctv_tile_border_mats.append(bmat)

		var border_bm := BoxMesh.new()
		border_bm.size = Vector3(tile_sz.x + 0.05, tile_sz.y + 0.05, 0.016)
		border_bm.material = bmat
		var border_mi := MeshInstance3D.new()
		border_mi.name = "CCTVTileBorder_%d" % (ci + 1)
		border_mi.mesh = border_bm
		border_mi.position = Vector3(tc.x, tc.y, 0.130)
		border_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		border_mi.set_meta("no_batch", true)
		wall.add_child(border_mi)

		var tmat := StandardMaterial3D.new()
		tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tmat.albedo_color = Color(1.0, 1.0, 1.0)
		tmat.albedo_texture = ph_tex
		tmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		_cctv_thumb_mats.append(tmat)

		var tqm := QuadMesh.new()
		tqm.size = tile_sz
		tqm.material = tmat
		var tmi := MeshInstance3D.new()
		tmi.name = "CCTVTileScreen_%d" % (ci + 1)
		tmi.mesh = tqm
		tmi.position = Vector3(tc.x, tc.y, 0.142)
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tmi.set_meta("no_batch", true)
		wall.add_child(tmi)
		_cctv_thumb_meshes.append(tmi)

		var tlbl := Label3D.new()
		tlbl.name = "CCTVTileTag_%d" % (ci + 1)
		tlbl.position = Vector3(tc.x, tc.y - 0.30, 0.146)
		tlbl.text = str(ch["id"])
		tlbl.font_size = 16
		tlbl.pixel_size = 0.0020
		tlbl.outline_size = 3
		tlbl.modulate = Color(0.84, 0.96, 1.0)
		tlbl.outline_modulate = Color(0.02, 0.05, 0.08)
		tlbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tlbl.set_meta("no_batch", true)
		wall.add_child(tlbl)

	_sync_cctv_wall_selection_visuals()

	# 5. Slanted Security Operator Console Desk centered at (7.00, 0.0, +5.80) (3.60m x 0.85m, facing CCTV wall!)
	var desk := Node3D.new()
	desk.name = "CCTVSecurityConsoleDesk"
	desk.position = Vector3(7.00, 0.0, 5.80)
	desk.rotation.y = PI # Local -Z faces South CCTV Wall; local +Z faces North operator standing at Z=+5.15!
	add_child(desk)

	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.40, 0.0), Vector3(3.60, 0.80, 0.85), _m_console_dark, true, false, "CCTVConsoleBase")
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.82, 0.04), Vector3(3.68, 0.06, 0.92), _m_mahogany, false, false)
	# Slanted operator instrument bridge angled toward operator (+Z)
	var slant := InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.94, -0.14), Vector3(3.48, 0.07, 0.44), m_steel, false, false)
	slant.rotation.x = 0.26
	# Dual keyboards, PTZ camera joystick, alarm switch & status LED strips
	for kx: float in [-0.88, 0.88]:
		var kb := InteriorVisualUtils.add_box(desk, Vector3(kx, 0.875, 0.22), Vector3(0.86, 0.032, 0.26), m_dark, false, false)
		kb.rotation.x = 0.08
		var mscr := InteriorVisualUtils.add_box(desk, Vector3(kx, 0.985, -0.15), Vector3(0.76, 0.024, 0.20), _m_screen_cyan if kx < 0.0 else _m_screen_emerald, false, false)
		mscr.rotation.x = 0.26
	# Center PTZ camera controller joystick & channel selector bank
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.875, 0.16), Vector3(0.46, 0.045, 0.30), m_dark, false, false)
	InteriorVisualUtils.add_cyl(desk, Vector3(0.10, 0.98, 0.16), 0.022, 0.030, 0.18, m_inox, false, false, 8)
	InteriorVisualUtils.add_cyl(desk, Vector3(0.10, 1.08, 0.16), 0.036, 0.030, 0.055, m_dark, false, false, 8)
	InteriorVisualUtils.add_box(desk, Vector3(-0.12, 0.905, 0.16), Vector3(0.14, 0.02, 0.18), m_beacon_g, false, false)
	# Status LED array along upper slanted console ridge
	for li: int in range(6):
		var lx := -1.35 + float(li) * 0.54
		var lmat: Material = m_beacon_g if (li % 3 == 0) else (m_beacon_w if (li % 3 == 1) else m_beacon_r)
		InteriorVisualUtils.add_box(desk, Vector3(lx, 1.02, -0.28), Vector3(0.14, 0.035, 0.04), lmat, false, false)


func _position_cctv_camera(cam: Camera3D, ch_idx: int, yaw_deg: float, pitch_deg: float, zoom_mult: float) -> void:
	if cam == null or not is_instance_valid(cam):
		return
	var n := CCTV_CHANNELS.size()
	if n <= 0:
		return
	var ci := posmod(ch_idx, n)
	var ch: Dictionary = CCTV_CHANNELS[ci]
	var pos: Vector3 = ch["pos"] as Vector3
	var target: Vector3 = ch["target"] as Vector3
	var base_basis := Transform3D(Basis.IDENTITY, pos).looking_at(target, Vector3.UP).basis
	var yaw_rad := deg_to_rad(clampf(yaw_deg, -45.0, 45.0))
	var pitch_rad := deg_to_rad(clampf(pitch_deg, -25.0, 20.0))
	var final_basis := (Basis(Vector3.UP, -yaw_rad) * base_basis * Basis(Vector3.RIGHT, pitch_rad)).orthonormalized()
	cam.cull_mask = 1
	cam.global_transform = Transform3D(final_basis, pos)
	cam.fov = 60.0 / clampf(zoom_mult, 1.0, 4.0)


func _update_cctv_hero_camera() -> void:
	_position_cctv_camera(_cam_hero, _active_cctv_idx, _cctv_yaw_deg, _cctv_pitch_deg, _cctv_zoom)


func _build_cctv_status_tile_image(ch: Dictionary) -> Image:
	var w := CCTV_THUMB_SIZE.x
	var h := CCTV_THUMB_SIZE.y
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.025, 0.070, 0.105, 1.0))
	# Subtle night-vision/surveillance scanline & tactical grid
	for gy in range(18, h - 14, 16):
		img.fill_rect(Rect2i(4, gy, w - 8, 1), Color(0.05, 0.15, 0.21, 1.0))
	for gx in range(28, w - 12, 32):
		img.fill_rect(Rect2i(gx, 16, 1, h - 30), Color(0.05, 0.15, 0.21, 1.0))
	# Header bar with camera ID & REC indicator
	img.fill_rect(Rect2i(0, 0, w, 16), Color(0.05, 0.16, 0.24, 1.0))
	_draw_filled_circle(img, 10, 8, 3, Color(0.22, 1.0, 0.48, 1.0))
	_draw_text(img, str(ch["id"]), 18, 4, 1, Color(0.42, 0.96, 1.0, 1.0))
	_draw_text(img, "REC 24/7", w - 54, 4, 1, Color(0.32, 1.0, 0.56, 1.0))
	# Center subtle surveillance reticle
	var cx := w / 2
	var cy := h / 2 + 2
	_draw_circle_outline(img, cx, cy, 18, Color(0.14, 0.52, 0.64, 1.0))
	img.fill_rect(Rect2i(cx - 24, cy, 10, 1), Color(0.18, 0.68, 0.80, 1.0))
	img.fill_rect(Rect2i(cx + 14, cy, 10, 1), Color(0.18, 0.68, 0.80, 1.0))
	# Sector name & coordinates
	var sec_short := str(ch["name"]).left(22)
	_draw_text(img, sec_short, 8, 28, 1, Color(0.92, 0.98, 1.0, 1.0))
	var pos: Vector3 = ch["pos"] as Vector3
	_draw_text(img, "X:%d Z:%d" % [roundi(pos.x), roundi(pos.z)], 8, h - 22, 1, Color(0.60, 0.86, 0.92, 1.0))
	_draw_text(img, "TRUC BAN", w - 54, h - 22, 1, Color(1.0, 0.86, 0.34, 1.0))
	_draw_rect_outline(img, 1, 1, w - 2, h - 2, Color(0.14, 0.56, 0.70, 1.0))
	return img


func _sync_cctv_wall_selection_visuals() -> void:
	var hero_tex: Texture2D = _vp_hero.get_texture() if (_vp_hero != null and is_instance_valid(_vp_hero)) else null
	for i: int in range(_cctv_tile_border_mats.size()):
		var bmat := _cctv_tile_border_mats[i]
		if bmat != null:
			if i == _active_cctv_idx:
				bmat.albedo_color = Color(0.28, 0.94, 1.0)
				bmat.emission = Color(0.20, 0.92, 1.0)
				bmat.emission_energy_multiplier = 2.0
			else:
				bmat.albedo_color = Color(0.16, 0.22, 0.28)
				bmat.emission_energy_multiplier = 0.0
		if i < _cctv_thumb_mats.size() and _cctv_thumb_mats[i] != null:
			if i == _active_cctv_idx and hero_tex != null:
				_cctv_thumb_mats[i].albedo_texture = hero_tex
			elif i < _cctv_thumb_texs.size():
				_cctv_thumb_mats[i].albedo_texture = _cctv_thumb_texs[i]
	if _cctv_hero_label != null and is_instance_valid(_cctv_hero_label) and _active_cctv_idx < CCTV_CHANNELS.size():
		var ch: Dictionary = CCTV_CHANNELS[_active_cctv_idx]
		_cctv_hero_label.text = "%s · %s · LIVE 24/7" % [str(ch["id"]), _vn_to_upper(str(ch["name"]))]


func _tick_cctv_viewports(dt: float) -> void:
	if _live_feed_paused or not is_inside_tree():
		return
	if _in_west_wing and not _cctv_fullscreen_active:
		return
	if _vp_hero != null and is_instance_valid(_vp_hero):
		var hero_interval := CCTV_HERO_FULLSCREEN_INTERVAL if _cctv_fullscreen_active else CCTV_HERO_WALL_INTERVAL
		_cctv_hero_accum += dt
		if _cctv_hero_init_frames < 2 or _cctv_hero_accum >= hero_interval:
			_cctv_hero_accum = 0.0
			if _cctv_hero_init_frames < 2:
				_cctv_hero_init_frames += 1
			_update_cctv_hero_camera()
			_vp_hero.render_target_update_mode = SubViewport.UPDATE_ONCE


# ==============================================================================
# ZONE 4: SEAMLESS WALKABLE WEST WING ANNEX - "PHÒNG QUÂN LỰC"
# ==============================================================================

func _build_west_wing_personnel_annex() -> void:
	var annex := Node3D.new()
	annex.name = "WestWingPersonnelRoom"
	add_child(annex)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_inox := WorldBuilderUtils.get_mat("stainless")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")

	var ww_w := WW_MAX_X - WW_MIN_X # 10.0m (X in [-22.40 .. -12.40])
	var ww_d := WW_MAX_Z - WW_MIN_Z # 9.5m  (Z in [-1.50 .. +8.00])
	var ww_xc := (WW_MIN_X + WW_MAX_X) * 0.5 # -17.40
	var ww_zc := (WW_MIN_Z + WW_MAX_Z) * 0.5 # +3.25
	var wt := 0.40

	# 1. Sealed Marble Floor, Ceiling & Walls: +X edge strictly ends at X_max = WW_MAX_X (-12.40) so NEVER coplanar with Main Hall WallWest (-12.00) or Floor/WallSouth!
	var ww_shell_w := ww_w + wt # 10.40m spanning X in [-22.80 .. -12.40]
	var ww_shell_xc := (WW_MIN_X - wt + WW_MAX_X) * 0.5 # -17.60
	InteriorVisualUtils.add_box(annex, Vector3(ww_shell_xc, -0.20, ww_zc), Vector3(ww_shell_w, 0.40, ww_d + wt * 2.0), _m_floor_marble, true, false, "WW_Floor")
	InteriorVisualUtils.add_box(annex, Vector3(ww_shell_xc, WW_H + 0.18, ww_zc), Vector3(ww_shell_w, 0.36, ww_d + wt * 2.0), _m_ceiling, true, false, "WW_Ceiling")

	# Perimeter dark-slate floor border inlay + non-overlapping ceremonial runner from South West-Wing door (-14.60, +7.60) to archway threshold (-12.43)
	InteriorVisualUtils.add_box(annex, Vector3(ww_xc, 0.006, WW_MIN_Z + 0.55), Vector3(ww_w - 0.5, 0.012, 0.42), _m_floor_border, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(ww_xc, 0.006, WW_MAX_Z - 0.55), Vector3(ww_w - 0.5, 0.012, 0.42), _m_floor_border, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(WW_MIN_X + 0.55, 0.006, ww_zc), Vector3(0.42, 0.012, ww_d - 1.2), _m_floor_border, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(-14.60, 0.008, 5.70), Vector3(2.20, 0.014, 4.10), _m_carpet, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(-12.965, 0.008, 5.70), Vector3(1.07, 0.014, 2.20), _m_carpet, false, false)

	# 3 Exterior Perimeter Walls (East boundary X = -12.40 butts flush against shared WallWest with 2.70m archway!)
	InteriorVisualUtils.add_box(annex, Vector3(ww_shell_xc, WW_H * 0.5, WW_MIN_Z - wt * 0.5), Vector3(ww_shell_w, WW_H, wt), _m_wall_cream, true, false, "WW_WallNorth")
	InteriorVisualUtils.add_box(annex, Vector3(ww_shell_xc, WW_H * 0.5, WW_MAX_Z + wt * 0.5), Vector3(ww_shell_w, WW_H, wt), _m_wall_cream, true, false, "WW_WallSouth")
	InteriorVisualUtils.add_box(annex, Vector3(WW_MIN_X - wt * 0.5, WW_H * 0.5, ww_zc), Vector3(wt, WW_H, ww_d + wt * 2.0), _m_wall_cream, true, false, "WW_WallWest")

	# Mahogany Crown Molding, Recessed Ceiling LED Strips (0 extra lights!) & Wainscoting
	InteriorVisualUtils.add_box(annex, Vector3(ww_xc, WW_H - 0.08, WW_MIN_Z + 0.06), Vector3(ww_w, 0.16, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(ww_xc, WW_H - 0.08, WW_MAX_Z - 0.06), Vector3(ww_w, 0.16, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(WW_MIN_X + 0.06, WW_H - 0.08, ww_zc), Vector3(0.12, 0.16, ww_d), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(WW_MAX_X - 0.06, WW_H - 0.08, ww_zc), Vector3(0.12, 0.16, ww_d), _m_mahogany, false, false)
	for lx: float in [-19.60, -15.20]:
		for lz: float in [0.85, 5.45]:
			InteriorVisualUtils.add_box(annex, Vector3(lx, WW_H - 0.04, lz), Vector3(2.20, 0.05, 0.72), _m_mahogany, false, false)
			InteriorVisualUtils.add_box(annex, Vector3(lx, WW_H - 0.06, lz), Vector3(2.00, 0.035, 0.56), _m_led_white, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(ww_xc, 0.68, WW_MIN_Z + 0.035), Vector3(ww_w, 1.36, 0.07), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(ww_xc, 0.68, WW_MAX_Z - 0.035), Vector3(ww_w, 1.36, 0.07), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(WW_MIN_X + 0.035, 0.68, ww_zc), Vector3(0.07, 1.36, ww_d), _m_wainscot, false, false)
	# East wall wainscoting inside West Wing (split cleanly around archway Z[+4.35..+7.05]!)
	var east_wain_n := ARCH_Z_MIN - WW_MIN_Z
	InteriorVisualUtils.add_box(annex, Vector3(WW_MAX_X - 0.035, 0.68, (WW_MIN_Z + ARCH_Z_MIN) * 0.5), Vector3(0.07, 1.36, east_wain_n), _m_wainscot, false, false)
	var east_wain_s := WW_MAX_Z - ARCH_Z_MAX
	InteriorVisualUtils.add_box(annex, Vector3(WW_MAX_X - 0.035, 0.68, (ARCH_Z_MAX + WW_MAX_Z) * 0.5), Vector3(0.07, 1.36, east_wain_s), _m_wainscot, false, false)

	# 2. South Scenic Window (-19.50, 2.25, +8.0) & West Wing South Exterior Door (-14.60, 0.0, +7.92)
	InteriorVisualUtils.add_scenic_window(
		annex,
		Vector3(-19.50, 2.25, WW_MAX_Z),
		PI,
		2.60,
		1.65,
		Color(0.68, 0.14, 0.14),
		1,
		true,
		true,
		true,
		_m_mahogany
	)

	var ww_exit := Node3D.new()
	ww_exit.name = "WestWingSouthExitDoor"
	ww_exit.position = Vector3(-14.60, 0.0, WW_MAX_Z - 0.08)
	annex.add_child(ww_exit)
	InteriorVisualUtils.add_box(ww_exit, Vector3(0.0, 1.40, 0.0), Vector3(2.20, 2.80, 0.16), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(ww_exit, Vector3(-0.48, 1.30, -0.05), Vector3(0.92, 2.56, 0.08), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(ww_exit, Vector3( 0.48, 1.30, -0.05), Vector3(0.92, 2.56, 0.08), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(ww_exit, Vector3(-0.10, 1.14, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(ww_exit, Vector3( 0.10, 1.14, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(ww_exit, Vector3(0.0, 2.98, -0.06), Vector3(1.68, 0.24, 0.05), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(ww_exit, Vector3(0.0, 2.98, -0.04), Vector3(1.74, 0.28, 0.04), m_gold, false, false)
	var exit_lbl := Label3D.new()
	exit_lbl.name = "WestWingExitDoorSign"
	exit_lbl.position = Vector3(0.0, 2.98, -0.105)
	exit_lbl.rotation.y = PI
	exit_lbl.text = "LỐI RA CÁNH TÂY"
	exit_lbl.font_size = 18
	exit_lbl.pixel_size = 0.0024
	exit_lbl.outline_size = 4
	exit_lbl.modulate = Color(1.0, 0.90, 0.34)
	exit_lbl.outline_modulate = Color(0.24, 0.04, 0.04)
	exit_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	exit_lbl.set_meta("no_batch", true)
	ww_exit.add_child(exit_lbl)

	# 3. North Wall Illuminated "Bảng Sơ Đồ Tổ Chức & Biên Chế Quân Số Đảo Trường Sa" (5.4m x 2.1m at (-17.40, 2.45, -1.34))
	InteriorVisualUtils.add_box(annex, Vector3(-17.40, 2.45, -1.43), Vector3(5.64, 2.32, 0.10), _m_console_dark, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(-17.40, 3.63, -1.38), Vector3(5.72, 0.09, 0.14), m_gold, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(-17.40, 1.27, -1.38), Vector3(5.72, 0.09, 0.14), m_gold, false, false)
	InteriorVisualUtils.add_box(annex, Vector3(-17.40, 3.54, -1.33), Vector3(5.34, 0.03, 0.04), _m_led_white, false, false)

	_bg_personnel = _build_personnel_board_template()
	_img_personnel = Image.create(PERSONNEL_BOARD_W, PERSONNEL_BOARD_H, false, Image.FORMAT_RGBA8)
	_img_personnel.blit_rect(_bg_personnel, Rect2i(0, 0, PERSONNEL_BOARD_W, PERSONNEL_BOARD_H), Vector2i.ZERO)
	_tex_personnel = ImageTexture.create_from_image(_img_personnel)
	_mat_personnel = _make_live_screen_mat(_tex_personnel)

	var p_qm := QuadMesh.new()
	p_qm.size = Vector2(5.40, 2.10)
	p_qm.material = _mat_personnel
	var p_mi := MeshInstance3D.new()
	p_mi.name = "PersonnelOrgChartBoard"
	p_mi.mesh = p_qm
	p_mi.position = Vector3(-17.40, 2.45, -1.34)
	p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p_mi.set_meta("no_batch", true)
	annex.add_child(p_mi)
	_mesh_personnel = p_mi

	# 4. West Wall (X = -22.05): 4 Steel/Mahogany "Tủ Hồ Sơ Cán Bộ - Chiến Sĩ" with Brass Label Plates
	var cab_zs: Array[float] = [-0.20, 1.50, 3.20, 4.90]
	var cab_tags: Array[String] = ["HỒ SƠ SĨ QUAN", "HỒ SƠ QNCN", "HỒ SƠ HSQ - CS", "QUYẾT ĐỊNH THĂNG HÀM"]
	for ci: int in range(cab_zs.size()):
		var cz: float = cab_zs[ci]
		var cab := Node3D.new()
		cab.name = "PersonnelFileCabinet_%d" % (ci + 1)
		cab.position = Vector3(-22.05, 0.0, cz)
		annex.add_child(cab)
		InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.10, 0.0), Vector3(0.64, 2.20, 1.32), m_steel, true, false)
		InteriorVisualUtils.add_box(cab, Vector3(0.02, 2.22, 0.0), Vector3(0.68, 0.06, 1.38), _m_mahogany, false, false)
		# 4 recessed drawer panels + stainless pull handles
		for dr: int in range(4):
			var dy := 0.30 + float(dr) * 0.46
			InteriorVisualUtils.add_box(cab, Vector3(0.325, dy, 0.0), Vector3(0.03, 0.40, 1.18), _m_wainscot if (ci % 2 == 0) else _m_console_dark, false, false)
			InteriorVisualUtils.add_box(cab, Vector3(0.355, dy + 0.02, 0.0), Vector3(0.03, 0.035, 0.24), m_inox, false, false)
			InteriorVisualUtils.add_box(cab, Vector3(0.348, dy + 0.11, 0.0), Vector3(0.015, 0.06, 0.18), m_gold, false, false)
		# Top brass category label plate
		InteriorVisualUtils.add_box(cab, Vector3(0.335, 2.04, 0.0), Vector3(0.025, 0.14, 0.88), m_gold, false, false)
		var clbl := Label3D.new()
		clbl.position = Vector3(0.358, 2.04, 0.0)
		clbl.rotation.y = PI * 0.5
		clbl.text = cab_tags[ci]
		clbl.font_size = 14
		clbl.pixel_size = 0.0019
		clbl.outline_size = 2
		clbl.modulate = Color(0.14, 0.06, 0.04)
		clbl.outline_modulate = Color(0.98, 0.86, 0.36)
		clbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clbl.set_meta("no_batch", true)
		cab.add_child(clbl)

	# 5. Center-North "Bàn Làm Việc Phòng Quân Lực" (-17.40, 0.0, +1.85) (2.60m x 1.10m) + Executive & 2 Visitor Chairs
	var pdesk := Node3D.new()
	pdesk.name = "PersonnelAdminDesk"
	pdesk.position = Vector3(-17.40, 0.0, 1.85)
	annex.add_child(pdesk)
	InteriorVisualUtils.add_box(pdesk, Vector3(-0.96, 0.39, 0.0), Vector3(0.62, 0.78, 1.02), _m_mahogany, true, false)
	InteriorVisualUtils.add_box(pdesk, Vector3( 0.96, 0.39, 0.0), Vector3(0.62, 0.78, 1.02), _m_mahogany, true, false)
	InteriorVisualUtils.add_box(pdesk, Vector3(0.0, 0.42, 0.44), Vector3(1.36, 0.72, 0.08), _m_wainscot, true, false)
	InteriorVisualUtils.add_box(pdesk, Vector3(0.0, 0.81, 0.0), Vector3(2.60, 0.06, 1.10), _m_mahogany, true, false, "PersonnelDeskTop")
	# Dual monitors angled toward officer seated on North side (Z = +0.75 facing South +Z)
	for mx: float in [-0.46, 0.38]:
		var mon := Node3D.new()
		mon.position = Vector3(mx, 1.10, 0.22)
		mon.rotation.y = PI + (0.14 if mx < 0.0 else -0.14)
		pdesk.add_child(mon)
		InteriorVisualUtils.add_box(mon, Vector3(0.0, -0.22, -0.02), Vector3(0.10, 0.14, 0.10), m_steel, false, false)
		InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.0, 0.0), Vector3(0.68, 0.42, 0.05), _m_console_dark, false, false)
		InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.0, 0.030), Vector3(0.62, 0.36, 0.015), _m_screen_cyan if mx < 0.0 else _m_screen_emerald, false, false)
	# Keyboard facing North toward officer
	InteriorVisualUtils.add_box(pdesk, Vector3(-0.04, 0.855, -0.24), Vector3(0.56, 0.025, 0.20), m_dark, false, false)
	# Red-bound Personnel Roster Ledger (Sổ Quân Số) + Brass Official Stamp Box + Secure Desk Telephone
	InteriorVisualUtils.add_box(pdesk, Vector3(-0.96, 0.86, -0.14), Vector3(0.36, 0.042, 0.46), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(pdesk, Vector3(-0.96, 0.885, -0.14), Vector3(0.30, 0.012, 0.40), m_white, false, false)
	InteriorVisualUtils.add_box(pdesk, Vector3(0.92, 0.875, -0.22), Vector3(0.18, 0.07, 0.14), m_gold, false, false)
	InteriorVisualUtils.add_cyl(pdesk, Vector3(0.76, 0.89, -0.20), 0.026, 0.032, 0.09, _m_velvet_red, false, false, 8)
	InteriorVisualUtils.add_box(pdesk, Vector3(1.02, 0.89, 0.24), Vector3(0.22, 0.09, 0.22), m_dark, false, false)
	InteriorVisualUtils.add_box(pdesk, Vector3(1.02, 0.95, 0.24), Vector3(0.07, 0.045, 0.24), _m_hotline_red, false, false)
	# Brass desk nameplate facing visitors (+Z)
	InteriorVisualUtils.add_box(pdesk, Vector3(0.0, 0.885, 0.46), Vector3(0.72, 0.11, 0.06), m_gold, false, false)

	# Officer chair (North of desk at (-17.40, 0.0, +0.75) facing South +Z -> rot_y = PI) + 2 Visitor chairs (facing North -Z -> rot_y = 0.0)
	_add_leather_chair(Vector3(-17.40, 0.0, 0.75), PI)
	_add_leather_chair(Vector3(-18.30, 0.0, 3.10), 0.0)
	_add_leather_chair(Vector3(-16.50, 0.0, 3.10), 0.0)

	# Framed National Flag accent on East wall of West Wing + Potted Greenery
	InteriorVisualUtils.add_framed_artwork(annex, Vector3(WW_MAX_X - 0.06, 2.55, 1.40), -PI * 0.5, Vector2(2.40, 1.50), "vn_flag.png", m_gold, 0.08)
	InteriorVisualUtils.add_potted_plant(annex, Vector3(-16.25, 0.0, 7.20), 0.96)
	InteriorVisualUtils.add_potted_plant(annex, Vector3(-21.25, 0.0, -0.75), 0.96)


func _build_personnel_board_template() -> Image:
	var img := Image.create(PERSONNEL_BOARD_W, PERSONNEL_BOARD_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.04, 0.09, 0.15, 1.0))
	img.fill_rect(Rect2i(0, 0, PERSONNEL_BOARD_W, 34), Color(0.58, 0.09, 0.10, 1.0))
	img.fill_rect(Rect2i(0, 34, PERSONNEL_BOARD_W, 3), Color(0.96, 0.80, 0.24, 1.0))
	_draw_text(img, "SƠ ĐỒ TỔ CHỨC & BIÊN CHẾ QUÂN SỐ TRƯỜNG SA", 16, 12, 2, Color(1.0, 0.92, 0.54, 1.0))
	# Column split: Left = Unit Headcounts (X[12..282]), Right = Rank Distribution (X[294..500])
	img.fill_rect(Rect2i(286, 44, 2, PERSONNEL_BOARD_H - 76), Color(0.22, 0.54, 0.72, 1.0))
	img.fill_rect(Rect2i(10, PERSONNEL_BOARD_H - 28, PERSONNEL_BOARD_W - 20, 1), Color(0.86, 0.70, 0.24, 1.0))
	_draw_rect_outline(img, 2, 2, PERSONNEL_BOARD_W - 4, PERSONNEL_BOARD_H - 4, Color(0.92, 0.76, 0.24, 1.0))
	return img


func refresh_personnel_org_board() -> void:
	if _img_personnel == null or _bg_personnel == null or _tex_personnel == null:
		return
	_img_personnel.blit_rect(_bg_personnel, Rect2i(0, 0, PERSONNEL_BOARD_W, PERSONNEL_BOARD_H), Vector2i.ZERO)

	var total_mil := 0
	var total_civ := 0
	var cnt_hq := 0
	var cnt_marine := 0
	var cnt_air_rad := 0
	var cnt_navy := 0
	var cnt_med_log := 0

	var r_field := 0  # Tá (Thiếu tá -> Đại tá)
	var r_comp := 0   # Úy (Thiếu úy -> Đại úy)
	var r_nco := 0    # Hạ sĩ quan (Hạ sĩ -> Thượng sĩ)
	var r_sold := 0   # Chiến sĩ (Binh nhì / Binh nhất)

	var tree := get_tree()
	if tree != null:
		for npc in tree.get_nodes_in_group("island_npcs"):
			if npc != null and is_instance_valid(npc) and not bool(npc.get("is_military")):
				total_civ += 1

	# Primary canonical source: IslandCommandManager.get_personnel_summary() (exact 48 managed island troops matching Tablet!)
	var used_mgr_summary := false
	if _cmd_mgr != null and is_instance_valid(_cmd_mgr) and _cmd_mgr.has_method("get_personnel_summary"):
		var raw_sum: Variant = _cmd_mgr.call("get_personnel_summary")
		if raw_sum is Dictionary:
			var sm := raw_sum as Dictionary
			var sm_total := int(sm.get("total", 0))
			if sm_total > 0:
				used_mgr_summary = true
				total_mil = sm_total
				r_field = int(sm.get("field_officers", 0))
				r_comp = int(sm.get("company_officers", 0))
				r_nco = int(sm.get("ncos", 0))
				r_sold = int(sm.get("soldiers", 0))
				var ub_v: Variant = sm.get("unit_breakdown", {})
				if ub_v is Dictionary:
					var ub := ub_v as Dictionary
					cnt_hq = int(ub.get("hq", 0)) + int(ub.get("guard", 0))
					cnt_marine = int(ub.get("marine", 0))
					cnt_air_rad = int(ub.get("radar", 0)) + int(ub.get("uav", 0)) + int(ub.get("aviation", 0))
					cnt_med_log = int(ub.get("medical", 0))
					cnt_navy = maxi(0, total_mil - (cnt_hq + cnt_marine + cnt_air_rad + cnt_med_log))

	if not used_mgr_summary and tree != null:
		var npcs := tree.get_nodes_in_group("island_npcs")
		for npc in npcs:
			if npc == null or not is_instance_valid(npc) or not bool(npc.get("is_military")):
				continue
			var grp := str(npc.get("faction_group"))
			var nname := str(npc.get("display_name"))
			var nrole := str(npc.get("role_title"))
			var rcode := str(npc.get("rank_code")) if npc.get("rank_code") != null else ""
			total_mil += 1
			if grp in ["hq_guard", "military"] or nrole.contains("Sở Chỉ Huy") or nrole.contains("Tham mưu") or nrole.contains("Chính"):
				cnt_hq += 1
			elif grp == "marine" or nrole.contains("HQĐB") or nrole.contains("147"):
				cnt_marine += 1
			elif grp in ["radar", "aviation", "uav"] or nrole.contains("Radar") or nrole.contains("UAV") or nrole.contains("Không"):
				cnt_air_rad += 1
			elif grp in ["medical"] or nrole.contains("Quân y") or nrole.contains("Hậu cần") or nrole.contains("Bác sĩ"):
				cnt_med_log += 1
			else:
				cnt_navy += 1

			if rcode in ["thieu_ta", "trung_ta", "thuong_ta", "dai_ta"] or nname.contains("tá") or nname.contains("Tá") or nname.contains("tướng") or nname.contains("Tướng"):
				r_field += 1
			elif rcode in ["thieu_uy", "trung_uy", "thuong_uy", "dai_uy"] or nname.contains("úy") or nname.contains("Úy") or nname.contains("uý") or nname.contains("Uý"):
				r_comp += 1
			elif rcode in ["ha_si", "trung_si", "thuong_si"] or nname.contains("sĩ") or nname.contains("Sĩ"):
				r_nco += 1
			else:
				r_sold += 1

	if total_mil <= 0:
		# Verified 48-troop managed island garrison baseline before world NPCs register
		cnt_hq = 10
		cnt_marine = 14
		cnt_air_rad = 10
		cnt_navy = 6
		cnt_med_log = 8
		total_mil = 48
		r_field = 6
		r_comp = 16
		r_nco = 16
		r_sold = 10
	if total_civ <= 0:
		total_civ = 47

	# Left Column: Unit Headcounts
	_draw_text(_img_personnel, "BIÊN CHẾ CÁC ĐƠN VỊ", 14, 46, 2, Color(0.46, 0.96, 1.0, 1.0))
	var units: Array[Array] = [
		["SỞ CHỈ HUY & VỆ BINH", cnt_hq, Color(1.0, 0.88, 0.36, 1.0)],
		["LỮ ĐOÀN HQĐB 147", cnt_marine, Color(0.40, 0.96, 0.56, 1.0)],
		["PK-KQ · RADAR · UAV", cnt_air_rad, Color(0.42, 0.92, 1.0, 1.0)],
		["HẢI QUÂN · TÀU NGẦM", cnt_navy, Color(0.56, 0.84, 1.0, 1.0)],
		["QUÂN Y · HẬU CẦN", cnt_med_log, Color(0.86, 0.94, 0.78, 1.0)],
	]
	for ui: int in range(units.size()):
		var uy := 72 + ui * 29
		var u_lbl := str(units[ui][0])
		var u_cnt := int(units[ui][1])
		var u_col: Color = units[ui][2] as Color
		_draw_text(_img_personnel, u_lbl, 14, uy, 1, Color(0.90, 0.96, 1.0, 1.0))
		_draw_text(_img_personnel, "%02d" % u_cnt, 250, uy, 1, u_col)
		var bar_w := clampi(u_cnt * 11, 12, 224)
		_img_personnel.fill_rect(Rect2i(14, uy + 11, 226, 7), Color(0.08, 0.16, 0.24, 1.0))
		_img_personnel.fill_rect(Rect2i(14, uy + 11, bar_w, 7), u_col)

	# Right Column: Rank Distribution
	_draw_text(_img_personnel, "CƠ CẤU CẤP BẬC", 298, 46, 2, Color(1.0, 0.86, 0.36, 1.0))
	var ranks: Array[Array] = [
		["CẤP TÁ", r_field, Color(1.0, 0.84, 0.24, 1.0)],
		["CẤP ÚY", r_comp, Color(0.42, 0.94, 1.0, 1.0)],
		["HẠ SĨ QUAN", r_nco, Color(0.38, 0.96, 0.56, 1.0)],
		["CHIẾN SĨ", r_sold, Color(0.82, 0.90, 1.0, 1.0)],
	]
	for ri: int in range(ranks.size()):
		var ry := 76 + ri * 34
		var r_lbl := str(ranks[ri][0])
		var r_cnt := int(ranks[ri][1])
		var r_col: Color = ranks[ri][2] as Color
		_draw_text(_img_personnel, "%s: %02d" % [r_lbl, r_cnt], 298, ry, 1, r_col)
		var rbar := clampi(r_cnt * 8, 10, 192)
		_img_personnel.fill_rect(Rect2i(298, ry + 12, 194, 9), Color(0.08, 0.16, 0.24, 1.0))
		_img_personnel.fill_rect(Rect2i(298, ry + 12, rbar, 9), r_col)

	var footer := "QUÂN SỐ: %d QUÂN NHÂN (+24 KÍP TÀU/ĐÀI) | %d DÂN CƯ · SSCĐ 100%%" % [total_mil, total_civ]
	_draw_text(_img_personnel, footer, 14, PERSONNEL_BOARD_H - 19, 1, Color(1.0, 0.92, 0.54, 1.0))
	_tex_personnel.update(_img_personnel)


func _register_hq_activity_slots_and_interactables() -> void:
	# Primary Named ActivitySlots matching living_island_ai.gd 1:1 (exact seat_height = 0.50 or 0.0!)
	# 1. Tham Mưu Trưởng (cmd_cos) standing/briefing at the North rim of the 3D Sandtable
	_register_slot("briefing_1", "examine_med", Vector3(0.0, 0.0, -2.78), PI, 0.0)
	# 2. Chính Trị Viên (cmd_pol) seated at East Command Briefing chair facing Sandtable
	_register_slot("briefing_2", "sit_talk", Vector3(4.22, 0.0, -0.35), PI * 0.5, 0.50)
	# 3. Sĩ Quan Trực Hạm Đội (cmd_ops) seated typing at Fleet Ops Console
	_register_slot("briefing_3", "type_console", Vector3(-9.25, 0.0, 0.55), PI * 0.5, 0.50)
	# 4. Sĩ Quan Phòng Quân Lực (West Wing Annex) seated at Personnel Admin Desk facing South (+Z -> rot_y = PI!)
	_register_slot("hq_personnel_slot", "type_console", Vector3(-17.40, 0.0, 0.75), PI, 0.50)
	# 5. Chiến Sĩ Thông Tin Điện Đài (hq_comms) seated operating HF/VHF DK1 Radio Station
	_register_slot("hq_radio_slot", "type_console", Vector3(-9.25, 0.0, 3.10), PI * 0.5, 0.50)
	# 6. Chiến Sĩ Văn Thư / Phục Vụ (hq_aide) standing at Logistics Desk & Tea Service
	_register_slot("hq_aide_slot", "patrol_talk", Vector3(8.95, 0.0, -0.85), -PI * 0.5, 0.0)

	# Overflow briefing chairs for visiting officers / cmd_log (strictly after primary 6!)
	_register_slot("briefing_west", "sit_talk", Vector3(-4.22, 0.0, -0.35), -PI * 0.5, 0.50)
	_register_slot("briefing_south_l", "sit_talk", Vector3(-1.70, 0.0, 2.38), 0.0, 0.50)
	_register_slot("briefing_south_r", "sit_talk", Vector3( 1.70, 0.0, 2.38), 0.0, 0.50)

	# Room Activity Interactables (in addition to Main Hall exit_to_island & portal:commander_office!)
	_register_interactable("inspect_sandtable", "[E] Quan sát Sa bàn 3D Quần đảo Trường Sa", Vector3(0.0, 1.05, -0.35), 4.4)
	_register_interactable("hq_staff_briefing", "[E] Nghe Báo Cáo Tổng Hợp Từ Ban Tham Mưu", Vector3(0.0, 1.15, -2.75), 3.0)
	_register_interactable("hq_dk1_radio", "[E] Liên Lạc Radio Nhà Giàn DK1/15", Vector3(-8.65, 1.15, 3.10), 3.2)
	_register_interactable("hq_tactical_board", "[E] Bàn Tác Chiến C4ISR (Gói Tin Hầm P5 & Phát Lệnh)", Vector3(0.0, 1.35, -5.85), 3.6)
	_register_interactable("hq_cctv_console", "[E] Mở Bảng Điều Khiển Camera An Ninh 24/7", Vector3(7.00, 1.15, 5.15), 3.0)
	_register_interactable("hq_personnel_desk", "[E] Bàn Phòng Quân Lực - Quản Lý Quân Số & Thăng Hàm", Vector3(-17.40, 1.15, 2.65), 3.0)
	_register_interactable("exit_to_island_west", "[E] Ra Ngoài Đảo (Cánh Tây Sở Chỉ Huy)", Vector3(-14.60, 1.20, 7.20), 3.0)


# ==============================================================================
# LIVE 3-SCREEN TACTICAL VIDEO WALL RASTERIZER (0.5s TICK, ZERO GC CHURN, 0 EMOJIS)
# ==============================================================================

func _build_left_screen_template() -> Image:
	var img := Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.07, 0.13, 1.0))
	# Subtle maritime lat/lon chart grid
	var c_grid := Color(0.06, 0.20, 0.30, 1.0)
	for gx: int in range(32, SCREEN_W, 48):
		img.fill_rect(Rect2i(gx, 36, 1, SCREEN_H - 64), c_grid)
	for gy: int in range(60, SCREEN_H - 28, 40):
		img.fill_rect(Rect2i(8, gy, SCREEN_W - 16, 1), c_grid)
	# Dashed golden sovereignty maritime boundary frame
	var c_bound := Color(0.86, 0.68, 0.20, 1.0)
	for x: int in range(28, SCREEN_W - 28, 16):
		img.fill_rect(Rect2i(x, 46, 9, 2), c_bound)
		img.fill_rect(Rect2i(x, SCREEN_H - 36, 9, 2), c_bound)
	for y: int in range(46, SCREEN_H - 36, 16):
		img.fill_rect(Rect2i(28, y, 2, 9), c_bound)
		img.fill_rect(Rect2i(SCREEN_W - 30, y, 2, 9), c_bound)
	# Static Truong Sa Archipelago islands + DK1/15 marker
	_draw_filled_circle(img, 240, 146, 14, Color(0.14, 0.56, 0.32, 1.0))
	_draw_circle_outline(img, 240, 146, 20, Color(0.24, 0.86, 0.72, 1.0))
	_draw_text(img, "TRƯỜNG SA LỚN", 196, 118, 1, Color(0.96, 0.94, 0.64, 1.0))
	# Satellite islands (Song Tu Tay NW, Nam Yet W, Sinh Ton E)
	_draw_filled_circle(img, 148, 72, 6, Color(0.18, 0.62, 0.36, 1.0))
	_draw_text(img, "SONG TỬ TÂY", 86, 56, 1, Color(0.68, 0.90, 0.82, 1.0))
	_draw_filled_circle(img, 96, 134, 6, Color(0.18, 0.62, 0.36, 1.0))
	_draw_text(img, "NAM YẾT", 58, 118, 1, Color(0.68, 0.90, 0.82, 1.0))
	_draw_filled_circle(img, 386, 170, 6, Color(0.18, 0.62, 0.36, 1.0))
	_draw_text(img, "SINH TỒN", 362, 154, 1, Color(0.68, 0.90, 0.82, 1.0))
	# DK1/15 offshore platform SE
	img.fill_rect(Rect2i(412, 224, 12, 12), Color(0.96, 0.72, 0.16, 1.0))
	_draw_circle_outline(img, 418, 230, 11, Color(1.0, 0.84, 0.34, 1.0))
	_draw_text(img, "DK1/15", 398, 208, 1, Color(1.0, 0.86, 0.38, 1.0))
	# Header & border
	img.fill_rect(Rect2i(0, 0, SCREEN_W, 34), Color(0.05, 0.17, 0.29, 1.0))
	img.fill_rect(Rect2i(0, 34, SCREEN_W, 2), Color(0.18, 0.78, 0.96, 1.0))
	_draw_text(img, "HẢI ĐỒ BIÊN ĐỘI THỰC - TRƯỜNG SA", 16, 12, 2, Color(0.48, 0.96, 1.0, 1.0))
	img.fill_rect(Rect2i(0, SCREEN_H - 26, SCREEN_W, 26), Color(0.04, 0.12, 0.21, 1.0))
	_draw_rect_outline(img, 2, 2, SCREEN_W - 4, SCREEN_H - 4, Color(0.16, 0.68, 0.88, 1.0))
	return img


func _build_center_screen_template() -> Image:
	var img := Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.08, 0.09, 1.0))
	var cx := 256
	var cy := 162
	# Polar radar range rings (y in 66..258 -> 100% clear below y=38..56 LINK-T banner & above footer!)
	var c_ring := Color(0.08, 0.34, 0.28, 1.0)
	for r: int in [26, 52, 76, 96]:
		_draw_circle_outline(img, cx, cy, r, c_ring)
	img.fill_rect(Rect2i(cx - 100, cy, 200, 1), c_ring)
	img.fill_rect(Rect2i(cx, cy - 96, 1, 192), c_ring)
	# Truong Sa Lon center icon + Runway 09/27 bar
	_draw_filled_circle(img, cx, cy, 9, Color(0.14, 0.48, 0.26, 1.0))
	img.fill_rect(Rect2i(cx - 12, cy - 5, 24, 3), Color(0.92, 0.92, 0.78, 1.0))
	# 3 Fixed Strategic Missile Defense Batteries (S-400 NW/NE, Bastion-P SE)
	_draw_missile_site(img, cx - 22, cy - 12, "S-400 TB", Color(1.0, 0.42, 0.24, 1.0))
	_draw_missile_site(img, cx + 22, cy - 12, "S-400 ĐB", Color(1.0, 0.42, 0.24, 1.0))
	_draw_missile_site(img, cx + 18, cy + 12, "BASTION-P", Color(1.0, 0.66, 0.20, 1.0))
	# DK1/15 air corridor target dot SE
	img.fill_rect(Rect2i(400, 224, 8, 8), Color(1.0, 0.78, 0.22, 1.0))
	_draw_text(img, "DK1/15", 412, 224, 1, Color(1.0, 0.84, 0.34, 1.0))
	# Header bar & frame
	img.fill_rect(Rect2i(0, 0, SCREEN_W, 34), Color(0.04, 0.16, 0.18, 1.0))
	img.fill_rect(Rect2i(0, 34, SCREEN_W, 2), Color(0.22, 0.94, 0.64, 1.0))
	_draw_text(img, "BẢN ĐỒ TÁC CHIẾN & KHÔNG PHẬN", 14, 12, 2, Color(0.42, 1.0, 0.74, 1.0))
	img.fill_rect(Rect2i(0, SCREEN_H - 26, SCREEN_W, 26), Color(0.03, 0.12, 0.14, 1.0))
	_draw_rect_outline(img, 2, 2, SCREEN_W - 4, SCREEN_H - 4, Color(0.18, 0.82, 0.60, 1.0))
	return img


func _build_right_screen_template() -> Image:
	var img := Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.03, 0.08, 0.14, 1.0))
	img.fill_rect(Rect2i(0, 0, SCREEN_W, 34), Color(0.56, 0.10, 0.10, 1.0))
	img.fill_rect(Rect2i(0, 34, SCREEN_W, 2), Color(0.96, 0.80, 0.24, 1.0))
	_draw_text(img, "THÔNG TIN ĐẢO & QUÂN DÂN", 18, 12, 2, Color(1.0, 0.92, 0.56, 1.0))
	# Subtle section divider lines matched to enlarged sc=2 typography [M11]
	for dy: int in [96, 152, 208, 246]:
		img.fill_rect(Rect2i(14, dy, SCREEN_W - 28, 1), Color(0.14, 0.36, 0.52, 1.0))
	_draw_rect_outline(img, 2, 2, SCREEN_W - 4, SCREEN_H - 4, Color(0.20, 0.62, 0.84, 1.0))
	return img


func _draw_missile_site(img: Image, px: int, py: int, label: String, col: Color) -> void:
	img.fill_rect(Rect2i(px - 3, py - 3, 7, 7), col)
	_draw_circle_outline(img, px, py, 16, Color(col.r, col.g, col.b, 0.45))
	var lx := px - 56 if px < 256 else px + 10
	_draw_text(img, label, lx, py - 4, 1, col)


func _world_to_fleet_px(wx: float, wz: float) -> Vector2i:
	# Maps Truong Sa (0, -180) -> (240, 146) and DK1/15 (1555, 1315) -> (418, 230)
	var px := 240.0 + wx * 0.114
	var py := 146.0 + (wz + 180.0) * 0.056
	return Vector2i(clampi(roundi(px), 38, SCREEN_W - 42), clampi(roundi(py), 52, SCREEN_H - 36))


func _world_to_radar_px(wx: float, wz: float) -> Vector2i:
	# Maps Truong Sa (0, -240) -> (256, 162); northern ADIZ 3400m -> y=66 (100% below LINK-T banner y=38..56!)
	var px := 256.0 + wx * 0.044
	var py := 162.0 + (wz + 240.0) * 0.0285
	return Vector2i(clampi(roundi(px), 24, SCREEN_W - 28), clampi(roundi(py), 66, SCREEN_H - 34))


func _get_c4isr_snapshot() -> Dictionary:
	_resolve_world_live_refs()
	if _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("get_c4isr_snapshot"):
		var raw: Variant = _c4isr_net.call("get_c4isr_snapshot")
		if raw is Dictionary:
			return raw as Dictionary
	return {}


func _refresh_live_tactical_screens() -> void:
	if _img_left == null or _img_center == null or _img_right == null:
		return
	var snap := _get_live_snapshot()
	var uav := _get_live_uav_telemetry()
	var c4 := _get_c4isr_snapshot()
	var def_st: Dictionary = c4.get("defense_status", {}) as Dictionary if c4.get("defense_status") is Dictionary else {}
	var latest_pkt: Dictionary = c4.get("latest_hq_packet", {}) as Dictionary if c4.get("latest_hq_packet") is Dictionary else {}
	var c4_tracks: Array = c4.get("active_tracks", []) as Array if c4.get("active_tracks") is Array else []
	var c4_banner: bool = bool(c4.get("hq_banner_active", false))
	var pkt_id: String = str(latest_pkt.get("packet_id", ""))
	var pkt_callsign: String = str(latest_pkt.get("callsign", ""))
	var hq_pkts_sent: int = int(c4.get("hq_packets_sent", 0))
	var atc_short: String = str(c4.get("atc_mode_short", "DÂN SỰ - QS"))

	var clock_str := str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"
	var day_num := int(_game_state.get("day_count")) if _game_state != null else 1
	var weather_vi := str(_game_state.call("get_weather_label_vi")) if (_game_state != null and _game_state.has_method("get_weather_label_vi")) else "Biển lặng"
	var wind_kmh: int = maxi(0, roundi(GameState.wind_speed_kmh)) if GameState != null else 24
	var wind_compass: String = GameState.get_wind_compass_label(GameState.wind_from_deg) if GameState != null else "ĐB"
	var wind_bf: int = clampi(GameState.wind_beaufort_level, 0, 12) if GameState != null else 4
	var wave_m: float = GameState.get_display_wave_height_m() if GameState != null else 1.3
	var sub_pos: Vector2 = _game_state.get("sub_pos") if (_game_state != null and _game_state.get("sub_pos") is Vector2) else Vector2(68.0, 16.5)

	var csb_pos: Vector2 = snap.get("csb8002_pos", Vector2(236.5, 58.0)) as Vector2
	var csb_state: String = str(snap.get("csb8002_state", "Neo Cầu Cảng 3"))
	var hq571_pos: Vector2 = snap.get("hq561_pos", Vector2(-66.0, 560.0)) as Vector2
	var hq571_status: String = str(snap.get("hq561_status", "Hải trình ngoài khơi"))
	if _surface_fleet != null and is_instance_valid(_surface_fleet):
		if _surface_fleet.has_method("get_fleet_world_positions"):
			var fpos_v: Variant = _surface_fleet.call("get_fleet_world_positions")
			if fpos_v is Dictionary and (fpos_v as Dictionary).has("hq561"):
				hq571_pos = (fpos_v as Dictionary)["hq561"] as Vector2
		if _surface_fleet.has_method("get_hq561_status"):
			hq571_status = str(_surface_fleet.call("get_hq561_status"))
	var csb8005_pos: Vector2 = snap.get("csb8005_pos", Vector2(199.5, 58.0)) as Vector2
	var hq375_pos: Vector2 = snap.get("hq375_pos", Vector2(303.0, 58.0)) as Vector2

	var casa_pos: Vector3 = snap.get("casa212_pos", Vector3(16.0, 2.57, -294.0)) as Vector3
	var alert_active: bool = bool(snap.get("alert_active", false)) or int(c4.get("hostile_count", 0)) > 0

	var dk1_heli_pos: Vector3 = snap.get("dk1_heli_pos", Vector3(156.0, 2.66, -266.0)) as Vector3
	var dk1_heli_airborne: bool = bool(snap.get("dk1_heli_airborne", false))
	var dk1_heli_delivered: int = int(snap.get("dk1_heli_supplies_delivered", 0))

	var c295m_pos: Vector3 = snap.get("c295m_pos", Vector3(90.0, 2.585, -296.0)) as Vector3
	var c295m_air: bool = bool(snap.get("c295m_airborne", false))
	var aewc_pos: Vector3 = c4.get("aewc_pos", snap.get("c295_aewc_pos", Vector3(142.0, 2.585, -296.0))) as Vector3
	var aewc_on_st: bool = bool(c4.get("aewc_on_station", snap.get("c295_aewc_on_station", false)))
	var aewc_air: bool = bool(c4.get("aewc_airborne", snap.get("c295_aewc_airborne", false)))

	var uav_pos: Vector3 = uav.get("pos", Vector3(-116.0, 2.52, -274.5)) as Vector3
	var uav_active: bool = bool(uav.get("active", false))
	var uav_alt: int = roundi(float(uav.get("altitude_m", 0.0)))

	# Sync live 3D Sandtable LED markers from C4ISR snapshot (0 alloc!)
	_sync_sandtable_led_targets(c4, csb_pos)

	# ------------------------------------------------------------------
	# 1. LEFT SCREEN: HẢI ĐỒ BIÊN ĐỘI THỰC + MỤC TIÊU BIỂN C4ISR
	# ------------------------------------------------------------------
	_img_left.blit_rect(_bg_left, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)
	for fb: Vector2 in [Vector2(-240.0, -40.0), Vector2(-420.0, 120.0), Vector2(-320.0, 260.0)]:
		var fpx := _world_to_fleet_px(fb.x, fb.y)
		_img_left.fill_rect(Rect2i(fpx.x - 2, fpx.y - 2, 5, 5), Color(0.96, 0.86, 0.44, 1.0))
	_draw_text(_img_left, "TÀU CÁ", 140, 174, 1, Color(0.94, 0.84, 0.46, 1.0))

	var mpx := _world_to_fleet_px(hq375_pos.x, hq375_pos.y)
	_img_left.fill_rect(Rect2i(mpx.x - 2, mpx.y - 2, 5, 5), Color(0.32, 0.96, 0.56, 1.0))
	_draw_text(_img_left, "HQ-375", mpx.x + 8, mpx.y - 10, 1, Color(0.42, 0.98, 0.62, 1.0))

	var csb5_px := _world_to_fleet_px(csb8005_pos.x, csb8005_pos.y)
	_img_left.fill_rect(Rect2i(csb5_px.x - 4, csb5_px.y - 4, 9, 9), Color(0.96, 0.98, 1.0, 1.0))
	_img_left.fill_rect(Rect2i(csb5_px.x - 2, csb5_px.y - 2, 5, 5), Color(0.18, 0.68, 0.96, 1.0))
	_draw_text(_img_left, "CSB 8005", csb5_px.x - 54, csb5_px.y - 12, 1, Color(0.76, 0.96, 1.0, 1.0))

	var sub_px := _world_to_fleet_px(sub_pos.x, sub_pos.y)
	_draw_filled_circle(_img_left, sub_px.x, sub_px.y, 4, Color(0.18, 0.94, 1.0, 1.0))
	if (_pulse_tick % 2) == 0:
		_draw_circle_outline(_img_left, sub_px.x, sub_px.y, 8, Color(0.24, 0.96, 1.0, 1.0))
	_draw_text(_img_left, "HQ-182", sub_px.x - 42, sub_px.y + 8, 1, Color(0.36, 0.96, 1.0, 1.0))

	var csb_px := _world_to_fleet_px(csb_pos.x, csb_pos.y)
	_img_left.fill_rect(Rect2i(csb_px.x - 4, csb_px.y - 4, 9, 9), Color(0.96, 0.98, 1.0, 1.0))
	_img_left.fill_rect(Rect2i(csb_px.x - 2, csb_px.y - 2, 5, 5), Color(0.16, 0.52, 0.96, 1.0))
	_draw_text(_img_left, "CSB 8002", csb_px.x + 8, csb_px.y + 2, 1, Color(0.84, 0.94, 1.0, 1.0))

	var hq571_px := _world_to_fleet_px(hq571_pos.x, hq571_pos.y)
	_img_left.fill_rect(Rect2i(hq571_px.x - 4, hq571_px.y - 3, 9, 7), Color(1.0, 0.62, 0.24, 1.0))
	_draw_text(_img_left, "HQ-571", hq571_px.x + 8, hq571_px.y - 3, 1, Color(1.0, 0.78, 0.42, 1.0))

	# Plot live C4ISR Sea Targets (BOGEY-SEA) with heading vector
	for tr_v: Variant in c4_tracks:
		if not (tr_v is Dictionary):
			continue
		var tr := tr_v as Dictionary
		if str(tr.get("domain", "")) != "SEA":
			continue
		var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
		var tpx := _world_to_fleet_px(tp.x, tp.z)
		var iff_s := str(tr.get("iff", "UNKNOWN"))
		var scol := Color(1.0, 0.28, 0.22, 1.0) if iff_s == "HOSTILE" else (Color(0.32, 1.0, 0.58, 1.0) if iff_s == "CIVIL_SAFE" else Color(1.0, 0.78, 0.22, 1.0))
		_draw_diamond(_img_left, tpx.x, tpx.y, 5, scol)
		if iff_s != "CIVIL_SAFE" and (_pulse_tick % 2) == 0:
			_draw_circle_outline(_img_left, tpx.x, tpx.y, 9, scol)
		var h_rad := deg_to_rad(float(tr.get("heading_deg", 0.0)))
		_draw_line(_img_left, tpx.x, tpx.y, tpx.x + roundi(sin(h_rad) * 14.0), tpx.y - roundi(cos(h_rad) * 14.0), scol)
		_draw_text(_img_left, str(tr.get("callsign", "SEA")).left(9), clampi(tpx.x + 8, 34, SCREEN_W - 84), clampi(tpx.y - 10, 48, SCREEN_H - 40), 1, scol)

	var fleet_bar := "CSB 8002: %s | HQ-571: %s" % [csb_state.left(18), _shorten_hq571_status(hq571_status).left(22)]
	_draw_text(_img_left, fleet_bar, 12, SCREEN_H - 18, 1, Color(0.76, 0.94, 1.0, 1.0))
	_tex_left.update(_img_left)

	# ------------------------------------------------------------------
	# 2. CENTER SCREEN: BẢN ĐỒ TÁC CHIẾN, KHÔNG PHẬN & LINK-T HẦM P5 -> HQ
	# ------------------------------------------------------------------
	_img_center.blit_rect(_bg_center, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)
	# Draw Prominent LINK-T Banner FIRST inside reserved top strip (y=38..56) so ZERO radar contacts are obscured!
	if c4_banner and not pkt_id.is_empty():
		var flash := (_pulse_tick % 2) == 0
		var b_bg := Color(0.68, 0.14, 0.10, 1.0) if (alert_active and flash) else Color(0.08, 0.34, 0.44, 1.0)
		var b_fg := Color(1.0, 0.96, 0.62, 1.0) if alert_active else Color(0.56, 1.0, 0.92, 1.0)
		_img_center.fill_rect(Rect2i(8, 38, SCREEN_W - 16, 18), b_bg)
		_draw_rect_outline(_img_center, 8, 38, SCREEN_W - 16, 18, b_fg)
		_draw_text(_img_center, "[LINK-T HẦM CẢNH BÁO SỚM -> HQ: ĐÃ NHẬN GÓI TIN]", 16, 43, 1, b_fg)
		_draw_text(_img_center, pkt_id, 446, 43, 1, Color(1.0, 0.92, 0.34, 1.0))
	elif alert_active:
		var flash2 := (_pulse_tick % 2) == 0
		_img_center.fill_rect(Rect2i(14, 38, 210, 18), Color(0.78, 0.12, 0.12, 1.0) if flash2 else Color(0.48, 0.08, 0.08, 1.0))
		_draw_text(_img_center, "BÁO ĐỘNG SSCĐ CẤP 1!", 22, 43, 1, Color(1.0, 0.96, 0.68, 1.0))
	else:
		_img_center.fill_rect(Rect2i(14, 38, 252, 18), Color(0.06, 0.28, 0.22, 1.0))
		_draw_text(_img_center, "LINK-T HẦM P5 -> HQ: TRỰC CẢNH GIỚI", 22, 43, 1, Color(0.48, 1.0, 0.78, 1.0))

	var rcx := 256
	var rcy := 162
	if aewc_on_st:
		_draw_circle_outline(_img_center, rcx, rcy, 88, Color(0.18, 0.76, 0.94, 1.0))
	for ti: int in range(4):
		var a := _radar_sweep_rad - float(ti) * 0.08
		var ex := rcx + roundi(cos(a) * 95.0)
		var ey := rcy + roundi(sin(a) * 95.0)
		var b_col := Color(0.32, 1.0, 0.68, 1.0) if ti == 0 else Color(0.10, 0.48 - float(ti) * 0.08, 0.34, 1.0)
		_draw_line(_img_center, rcx, rcy, ex, ey, b_col)

	# Live C-295 AEW&C 8904 Track (Cyan Diamond + Pulse Ring)
	var aewc_px := _world_to_radar_px(aewc_pos.x, aewc_pos.z)
	var aewc_col := Color(0.30, 0.98, 1.0, 1.0) if (aewc_on_st or aewc_air) else Color(0.42, 0.76, 0.86, 1.0)
	_draw_diamond(_img_center, aewc_px.x, aewc_px.y, 4, aewc_col)
	if aewc_on_st and (_pulse_tick % 2) == 0:
		_draw_circle_outline(_img_center, aewc_px.x, aewc_px.y, 9, Color(0.36, 1.0, 1.0, 1.0))
	if aewc_on_st or aewc_air:
		_draw_text(_img_center, "AEW&C", clampi(aewc_px.x + 8, 16, SCREEN_W - 60), clampi(aewc_px.y - 8, 64, SCREEN_H - 42), 1, aewc_col)

	# Live C-295M 8901 Transport Track
	var c295_px := _world_to_radar_px(c295m_pos.x, c295m_pos.z)
	var c295_col := Color(0.46, 0.96, 1.0, 1.0) if c295m_air else Color(0.56, 0.78, 0.86, 1.0)
	_img_center.fill_rect(Rect2i(c295_px.x - 2, c295_px.y - 2, 5, 5), c295_col)
	if c295m_air:
		_draw_text(_img_center, "C-295M", clampi(c295_px.x + 7, 16, SCREEN_W - 64), clampi(c295_px.y + 5, 64, SCREEN_H - 42), 1, c295_col)

	# Live UAV-01 Track
	var uav_px := _world_to_radar_px(uav_pos.x, uav_pos.z)
	var uav_col := Color(0.32, 1.0, 0.56, 1.0) if uav_active else Color(0.58, 0.72, 0.66, 1.0)
	_draw_filled_circle(_img_center, uav_px.x, uav_px.y, 3, uav_col)
	if uav_active:
		_draw_circle_outline(_img_center, uav_px.x, uav_px.y, 6, uav_col)
		_draw_text(_img_center, "UAV %dM" % uav_alt, clampi(uav_px.x - 42, 16, SCREEN_W - 88), clampi(uav_px.y - 22, 64, SCREEN_H - 42), 1, uav_col)

	# Live CASA-212 & VN-8618 Tracks (only label when airborne so central island stays crystal clear!)
	var casa_px := _world_to_radar_px(casa_pos.x, casa_pos.z)
	_img_center.fill_rect(Rect2i(casa_px.x - 2, casa_px.y - 2, 4, 4), Color(0.40, 0.90, 1.0, 1.0))
	if casa_pos.y > 10.0:
		_draw_text(_img_center, "CASA", clampi(casa_px.x - 32, 16, SCREEN_W - 56), clampi(casa_px.y + 6, 64, SCREEN_H - 42), 1, Color(0.56, 0.94, 1.0, 1.0))

	var heli_px := _world_to_radar_px(dk1_heli_pos.x, dk1_heli_pos.z)
	var heli_col := Color(1.0, 0.86, 0.24, 1.0) if dk1_heli_airborne else Color(0.86, 0.72, 0.34, 1.0)
	_draw_filled_circle(_img_center, heli_px.x, heli_px.y, 2, heli_col)
	if dk1_heli_airborne:
		_draw_text(_img_center, "VN-8618", clampi(heli_px.x + 7, 16, SCREEN_W - 68), clampi(heli_px.y + 4, 64, SCREEN_H - 42), 1, heli_col)

	# Live C4ISR ADIZ & Sea Intruder Tracks (Yellow UNKNOWN / Red HOSTILE / Green CIVIL_SAFE + Heading Vector!)
	for tr_v: Variant in c4_tracks:
		if not (tr_v is Dictionary):
			continue
		var tr := tr_v as Dictionary
		var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
		var tpx := _world_to_radar_px(tp.x, tp.z)
		var iff_s := str(tr.get("iff", "UNKNOWN"))
		var tcol := Color(1.0, 0.24, 0.20, 1.0) if iff_s == "HOSTILE" else (Color(0.28, 1.0, 0.56, 1.0) if iff_s == "CIVIL_SAFE" else Color(1.0, 0.80, 0.20, 1.0))
		_draw_diamond(_img_center, tpx.x, tpx.y, 5, tcol)
		if iff_s != "CIVIL_SAFE" and (_pulse_tick % 2) == 0:
			_draw_circle_outline(_img_center, tpx.x, tpx.y, 9, tcol)
		var h_rad := deg_to_rad(float(tr.get("heading_deg", 180.0)))
		_draw_line(_img_center, tpx.x, tpx.y, tpx.x + roundi(sin(h_rad) * 16.0), tpx.y - roundi(cos(h_rad) * 16.0), tcol)
		var tag_txt := str(tr.get("callsign", "TRK")).left(9)
		_draw_text(_img_center, tag_txt, clampi(tpx.x + 8, 16, SCREEN_W - 72), clampi(tpx.y - 4, 64, SCREEN_H - 42), 1, tcol)

	# Live Flying Missiles (S-400 48N6E3 / Bastion-P P-800 Oniks!)
	var ms_list_v: Variant = def_st.get("active_missiles_pos", [])
	var ms_cnt := 0
	if ms_list_v is Array:
		var ms_list := ms_list_v as Array
		ms_cnt = ms_list.size()
		for mp_v: Variant in ms_list:
			if mp_v is Vector3:
				var mp3 := mp_v as Vector3
				var mpx := _world_to_radar_px(mp3.x, mp3.z)
				_draw_filled_circle(_img_center, mpx.x, mpx.y, 3, Color(1.0, 0.94, 0.36, 1.0))
				_draw_circle_outline(_img_center, mpx.x, mpx.y, 6, Color(1.0, 0.44, 0.16, 1.0))
				_draw_text(_img_center, "MSL", clampi(mpx.x + 7, 16, SCREEN_W - 44), clampi(mpx.y - 4, 64, SCREEN_H - 42), 1, Color(1.0, 0.82, 0.32, 1.0))

	# Live Launcher Readiness & Active Missiles Footer
	var s400_nw_el := roundi(float(def_st.get("elev_s400_nw", 0.0)))
	var s400_ne_el := roundi(float(def_st.get("elev_s400_ne", 0.0)))
	var bast_el := roundi(float(def_st.get("elev_bastion", 0.0)))
	var s400_max_el := maxi(s400_nw_el, s400_ne_el)
	var msl_tag := " | BAY: %d QUẢ!" % ms_cnt if ms_cnt > 0 else ""
	var air_bar := "S-400:%d° BASTION:%d° | MỤC TIÊU:%d | ATC:%s%s" % [s400_max_el, bast_el, c4_tracks.size(), atc_short.left(12), msl_tag]
	_draw_text(_img_center, air_bar, 10, SCREEN_H - 18, 1, Color(1.0, 0.88, 0.38, 1.0) if ms_cnt > 0 else Color(0.74, 0.96, 0.84, 1.0))
	_tex_center.update(_img_center)

	# ------------------------------------------------------------------
	# 3. RIGHT SCREEN: THÔNG TIN ĐẢO, QUÂN DÂN & TRẠNG THÁI C4ISR HQ
	# ------------------------------------------------------------------
	_img_right.blit_rect(_bg_right, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)
	_draw_text(_img_right, "GIỜ %s | NGÀY %d · %s" % [clock_str, day_num, weather_vi.left(10)], 16, 46, 2, Color(0.46, 0.96, 1.0, 1.0))
	_draw_text(_img_right, "GIÓ %s %d KM/H CẤP %d · SÓNG %.1fM" % [wind_compass, wind_kmh, wind_bf, wave_m], 16, 74, 2, Color(0.90, 0.96, 1.0, 1.0))

	var sscd_col := Color(1.0, 0.36, 0.30, 1.0) if alert_active else Color(0.36, 1.0, 0.58, 1.0)
	var c4_line := "LINK-T: %s (%s)" % [pkt_id, pkt_callsign.left(10)] if not pkt_id.is_empty() else "SSCĐ: 100% · LINK-T TRỰC 24/7"
	_draw_text(_img_right, c4_line, 16, 104, 2, Color(1.0, 0.88, 0.34, 1.0) if not pkt_id.is_empty() else sscd_col)
	_draw_text(_img_right, "MỤC TIÊU: %d · GÓI TIN HQ: %d" % [c4_tracks.size(), hq_pkts_sent], 16, 132, 2, Color(0.48, 0.98, 0.84, 1.0))

	_draw_text(_img_right, "S-400:%d° · BASTION:%d° · DK1 OK" % [s400_max_el, bast_el], 16, 160, 2, Color(1.0, 0.84, 0.38, 1.0))
	_draw_text(_img_right, "AEW&C · C295M · CSB8002 · HQ182", 16, 188, 2, Color(0.72, 0.94, 1.0, 1.0))

	_draw_text(_img_right, "VN8618: %d · ATC: %s" % [dk1_heli_delivered, atc_short], 16, 218, 2, Color(0.72, 0.98, 0.78, 1.0))

	for bi: int in range(28):
		var bar_h := 5 + int(absf(sin(float(_pulse_tick) * 0.65 + float(bi) * 0.45)) * 18.0)
		var bar_c := Color(1.0, 0.42, 0.24, 1.0) if alert_active else Color(0.16, 0.78, 0.94, 1.0)
		_img_right.fill_rect(Rect2i(18 + bi * 17, SCREEN_H - 8 - bar_h, 11, bar_h), bar_c)
	_tex_right.update(_img_right)


static func _shorten_hq571_status(full_st: String) -> String:
	if full_st.contains("đang neo"):
		return "Đang cập Cảng Đất Liền"
	if full_st.contains("chân vịt"):
		return "Đang cập mạn Cảng Đất Liền"
	if full_st.contains("tiến vào luồng"):
		return "Đang vào luồng Cảng Đất Liền"
	if full_st.contains("đang rời"):
		return "Đang rời Cảng Đất Liền"
	return "Hải trình ngoài khơi (08:30 / 15:00)"


# ==============================================================================
# FAST ZERO-ALLOC 5x7 VIETNAMESE BITMAP RASTERIZER FOR LIVE VIDEO SCREENS
# ==============================================================================

static func _vn_to_upper(s: String) -> String:
	var out := ""
	for i: int in range(s.length()):
		var ch := s.substr(i, 1)
		out += str(VN_LOWER_TO_UPPER.get(ch, ch))
	return out


static func _decompose_vn_upper(ch: String) -> Array:
	match ch:
		"Á": return ["A", "", "acute"]
		"À": return ["A", "", "grave"]
		"Ả": return ["A", "", "hook"]
		"Ã": return ["A", "", "tilde"]
		"Ạ": return ["A", "", "dot"]
		"Ă": return ["A", "breve", ""]
		"Ắ": return ["A", "breve", "acute"]
		"Ằ": return ["A", "breve", "grave"]
		"Ẳ": return ["A", "breve", "hook"]
		"Ẵ": return ["A", "breve", "tilde"]
		"Ặ": return ["A", "breve", "dot"]
		"Â": return ["A", "circ", ""]
		"Ấ": return ["A", "circ", "acute"]
		"Ầ": return ["A", "circ", "grave"]
		"Ẩ": return ["A", "circ", "hook"]
		"Ẫ": return ["A", "circ", "tilde"]
		"Ậ": return ["A", "circ", "dot"]
		"Đ": return ["D", "bar", ""]
		"É": return ["E", "", "acute"]
		"È": return ["E", "", "grave"]
		"Ẻ": return ["E", "", "hook"]
		"Ẽ": return ["E", "", "tilde"]
		"Ẹ": return ["E", "", "dot"]
		"Ê": return ["E", "circ", ""]
		"Ế": return ["E", "circ", "acute"]
		"Ề": return ["E", "circ", "grave"]
		"Ể": return ["E", "circ", "hook"]
		"Ễ": return ["E", "circ", "tilde"]
		"Ệ": return ["E", "circ", "dot"]
		"Í": return ["I", "", "acute"]
		"Ì": return ["I", "", "grave"]
		"Ỉ": return ["I", "", "hook"]
		"Ĩ": return ["I", "", "tilde"]
		"Ị": return ["I", "", "dot"]
		"Ó": return ["O", "", "acute"]
		"Ò": return ["O", "", "grave"]
		"Ỏ": return ["O", "", "hook"]
		"Õ": return ["O", "", "tilde"]
		"Ọ": return ["O", "", "dot"]
		"Ô": return ["O", "circ", ""]
		"Ố": return ["O", "circ", "acute"]
		"Ồ": return ["O", "circ", "grave"]
		"Ổ": return ["O", "circ", "hook"]
		"Ỗ": return ["O", "circ", "tilde"]
		"Ộ": return ["O", "circ", "dot"]
		"Ơ": return ["O", "horn", ""]
		"Ớ": return ["O", "horn", "acute"]
		"Ờ": return ["O", "horn", "grave"]
		"Ở": return ["O", "horn", "hook"]
		"Ỡ": return ["O", "horn", "tilde"]
		"Ợ": return ["O", "horn", "dot"]
		"Ú": return ["U", "", "acute"]
		"Ù": return ["U", "", "grave"]
		"Ủ": return ["U", "", "hook"]
		"Ũ": return ["U", "", "tilde"]
		"Ụ": return ["U", "", "dot"]
		"Ư": return ["U", "horn", ""]
		"Ứ": return ["U", "horn", "acute"]
		"Ừ": return ["U", "horn", "grave"]
		"Ử": return ["U", "horn", "hook"]
		"Ữ": return ["U", "horn", "tilde"]
		"Ự": return ["U", "horn", "dot"]
		"Ý": return ["Y", "", "acute"]
		"Ỳ": return ["Y", "", "grave"]
		"Ỷ": return ["Y", "", "hook"]
		"Ỹ": return ["Y", "", "tilde"]
		"Ỵ": return ["Y", "", "dot"]
		_: return [ch, "", ""]


static func _put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _put_block(img: Image, x: int, y: int, sc: int, col: Color) -> void:
	if sc <= 1:
		_put_px(img, x, y, col)
		return
	var w := img.get_width()
	var h := img.get_height()
	for dy: int in range(sc):
		var py := y + dy
		if py < 0 or py >= h:
			continue
		for dx: int in range(sc):
			var px := x + dx
			if px >= 0 and px < w:
				img.set_pixel(px, py, col)


static func _draw_text(img: Image, raw_text: String, x0: int, y0: int, sc: int, col: Color) -> void:
	var txt := _vn_to_upper(raw_text)
	var cx := x0
	var adv := 6 * sc
	for i: int in range(txt.length()):
		var ch := txt.substr(i, 1)
		if ch == " ":
			cx += 4 * sc
			continue
		var info := _decompose_vn_upper(ch)
		var base_ch: String = str(info[0])
		var mod: String = str(info[1])
		var tone: String = str(info[2])

		var rows_v: Variant = FONT_5X7.get(base_ch, null)
		if rows_v is Array:
			var rows: Array = rows_v as Array
			for r: int in range(7):
				var bits: int = int(rows[r])
				if bits == 0:
					continue
				for c: int in range(5):
					if (bits & (1 << (4 - c))) != 0:
						_put_block(img, cx + c * sc, y0 + r * sc, sc, col)

		var tone_y := y0 - 2 * sc
		if mod == "bar":
			for bi: int in range(4):
				_put_block(img, cx + (bi - 1) * sc, y0 + 3 * sc, sc, col)
		elif mod == "circ":
			_put_block(img, cx + 1 * sc, y0 - 1 * sc, sc, col)
			_put_block(img, cx + 2 * sc, y0 - 2 * sc, sc, col)
			_put_block(img, cx + 3 * sc, y0 - 1 * sc, sc, col)
			tone_y = y0 - 3 * sc
		elif mod == "breve":
			_put_block(img, cx + 1 * sc, y0 - 2 * sc, sc, col)
			_put_block(img, cx + 2 * sc, y0 - 1 * sc, sc, col)
			_put_block(img, cx + 3 * sc, y0 - 2 * sc, sc, col)
			tone_y = y0 - 3 * sc
		elif mod == "horn":
			_put_block(img, cx + 5 * sc, y0, sc, col)
			_put_block(img, cx + 5 * sc, y0 + sc, sc, col)

		if tone == "acute":
			_put_block(img, cx + 3 * sc, tone_y, sc, col)
			_put_block(img, cx + 4 * sc, tone_y - sc, sc, col)
		elif tone == "grave":
			_put_block(img, cx + 1 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 2 * sc, tone_y, sc, col)
		elif tone == "hook":
			_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 3 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 2 * sc, tone_y, sc, col)
		elif tone == "tilde":
			_put_block(img, cx + 1 * sc, tone_y, sc, col)
			_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 3 * sc, tone_y, sc, col)
		elif tone == "dot":
			_put_block(img, cx + 2 * sc, y0 + 8 * sc, sc, col)

		cx += adv


static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var dx := absi(x1 - x0)
	var sx := 1 if x0 < x1 else -1
	var dy := -absi(y1 - y0)
	var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	var cx := x0
	var cy := y0
	while true:
		_put_px(img, cx, cy, col)
		if cx == x1 and cy == y1:
			break
		var e2 := 2 * err
		if e2 >= dy:
			err += dy
			cx += sx
		if e2 <= dx:
			err += dx
			cy += sy


static func _draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, 2), col)
	img.fill_rect(Rect2i(x, y + h - 2, w, 2), col)
	img.fill_rect(Rect2i(x, y, 2, h), col)
	img.fill_rect(Rect2i(x + w - 2, y, 2, h), col)


static func _draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var x := r
	var y := 0
	var err := 1 - x
	while x >= y:
		_put_px(img, cx + x, cy + y, col)
		_put_px(img, cx + y, cy + x, col)
		_put_px(img, cx - y, cy + x, col)
		_put_px(img, cx - x, cy + y, col)
		_put_px(img, cx - x, cy - y, col)
		_put_px(img, cx - y, cy - x, col)
		_put_px(img, cx + y, cy - x, col)
		_put_px(img, cx + x, cy - y, col)
		y += 1
		if err < 0:
			err += 2 * y + 1
		else:
			x -= 1
			err += 2 * (y - x) + 1


static func _draw_filled_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_put_px(img, cx + dx, cy + dy, col)


static func _draw_diamond(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy: int in range(-r, r + 1):
		var span := r - absi(dy)
		for dx: int in range(-span, span + 1):
			_put_px(img, cx + dx, cy + dy, col)
