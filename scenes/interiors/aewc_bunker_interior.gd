extends Node3D
class_name AEWCBunkerInterior

## Early Warning & Air Defense C4ISR Command Bunker Interior
## ("Hầm Chỉ Huy Cảnh Báo Sớm & Phòng Không" - building_id: "aewc_bunker")
## V6.3.0 Wave 4 (24.0m x 16.0m x 5.6m, Metal iOS 60 FPS, ZERO LightmapGI, ZERO SubViewport, ZERO Emojis):
## - Standard InteriorManager isolation (Y = -180m stage -> 0 outdoor Draw Calls)
## - 2-Tier Command Architecture:
##   * Upper South Command Mezzanine (Z in [+3.4..+7.8], floor top Y = 1.60m) with monumental 1.2m-thick
##     recessed Steel Blast Door, central Commander Overlook Desk & steel-and-transparent-glass balustrade
##   * 2 Smooth Walkable Flank Staircases (West X = -9.6, East X = +9.6; 23.96 deg flush inclined ramp
##     colliders <= 25 deg, 10 illuminated treads with glowing cyan safety nosing, zero lip!)
##   * Sunken Ops Pit (Z in [-7.8..+3.4], floor top Y = 0.0m) with anti-static raised tiles, recessed
##     cyan-emerald LED floor runner strips, arched concrete bunker ribs, overhead galvanized steel
##     ventilation ducts, West/East blinking encrypted server racks & East emergency blast escape hatch (EXIT)
##   * 6 Specialist Ops Consoles in 2 ergonomic curved rows facing the North C4ISR wall + 6 NPC ActivitySlots
## - Giant 3-Panel Curved C4ISR Video Wall (North Wall Z ~ -7.28, wings angled +-16 deg):
##   * 3 x 512x288 RGBA8 CPU ImageTexture @ 2 Hz (1.77 MB VRAM, 0 SubViewport, zero-alloc _process())
##   * Left: LINK-T C-295 AEW&C 8904 & UAV-01 live datalink telemetry + EL/W-2090 sweep gauge
##   * Center: Live Truong Sa Air-Sea COP (360 radar sweep, ATC friendly fleet, surface/sub fleet,
##     MissileDefense targets & Wave 5 airspace_c4isr_network hook!)
##   * Right: S-400 NW / S-400 NE / Bastion-P SE live readiness, ATC 09/27 airspace mode & HQ Relay status
## - Strict Lighting Budget: 0 LightmapGI, 2 unshadowed OmniLight3D + 1 focused soft-shadow SpotLight3D
## - 5 [E] Interactable Stations + Full resource/texture/material cleanup in _exit_tree() -> 0 ObjectDB leaks!

const ROOM_W: float = 24.0
const ROOM_D: float = 16.0
const ROOM_H: float = 5.60
const WALL_T: float = 0.44

const MEZZ_Y: float = 1.60
const MEZZ_Z_MIN: float = 3.40
const SPAWN_POS := Vector3(0.0, 1.68, 5.45)

const SCREEN_W: int = 512
const SCREEN_H: int = 288
const SCREEN_UPDATE_INTERVAL: float = 0.50 # 2 Hz live refresh

const ATLAS_W: int = 512
const ATLAS_H: int = 256

const VN_LOWER_TO_UPPER: Dictionary = {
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

# Zero-alloc Vietnamese diacritic lookup: [base_char, mod_code, tone_code]
# mod_code: 0=none, 1=bar(D), 2=circ(^), 3=breve(u), 4=horn(o/u)
# tone_code: 0=none, 1=acute, 2=grave, 3=hook, 4=tilde, 5=dot
const VN_DECOMP: Dictionary = {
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
	"=": [0x00, 0x00, 0x1F, 0x00, 0x1F, 0x00, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	"(": [0x02, 0x04, 0x08, 0x08, 0x08, 0x04, 0x02],
	")": [0x08, 0x04, 0x02, 0x02, 0x02, 0x04, 0x08],
	"[": [0x0E, 0x08, 0x08, 0x08, 0x08, 0x08, 0x0E],
	"]": [0x0E, 0x02, 0x02, 0x02, 0x02, 0x02, 0x0E],
	"|": [0x04, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"%": [0x19, 0x1A, 0x02, 0x04, 0x08, 0x0B, 0x13],
	"&": [0x0C, 0x12, 0x14, 0x08, 0x15, 0x12, 0x0D],
	"!": [0x04, 0x04, 0x04, 0x04, 0x04, 0x00, 0x04],
	"?": [0x0E, 0x11, 0x02, 0x04, 0x04, 0x00, 0x04],
	"#": [0x0A, 0x0A, 0x1F, 0x0A, 0x1F, 0x0A, 0x0A],
	"_": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x1F],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
	"°": [0x06, 0x09, 0x06, 0x00, 0x00, 0x00, 0x00],
	"'": [0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00],
	"\"": [0x0A, 0x0A, 0x00, 0x00, 0x00, 0x00, 0x00],
	">": [0x10, 0x08, 0x04, 0x02, 0x04, 0x08, 0x10],
	"<": [0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02],
}

## 6 Specialist Console definitions:
## [slot_name, atlas_cell_idx, desk_pos, rot_y, screen_accent_idx]
const CONSOLE_DEFS: Array[Array] = [
	["aewc_link_1", 0, Vector3(-4.40, 0.0, -3.05), -0.18, 0],
	["aewc_radar_2", 1, Vector3(0.00, 0.0, -3.45), 0.00, 1],
	["aewc_iff_3", 2, Vector3(4.40, 0.0, -3.05), 0.18, 0],
	["aewc_sam_4", 3, Vector3(-4.60, 0.0, 0.35), -0.14, 2],
	["aewc_atc_5", 4, Vector3(0.00, 0.0, -0.05), 0.00, 1],
	["aewc_hq_relay_6", 5, Vector3(4.60, 0.0, 0.35), 0.14, 0],
]

var _building_id: String = "aewc_bunker"
var _building_name: String = "Hầm Chỉ Huy Cảnh Báo Sớm & Phòng Không"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _cmd_mgr: Node = null
var _audio_mgr: Node = null
var _atc_ref: Node = null
var _aewc_ref: Node = null
var _uav_ref: Node = null
var _defense_sim_ref: Node = null
var _c4isr_net_ref: Node = null

## Owned resources explicitly released in _exit_tree() -> 0 ObjectDB leaks!
var _owned_materials: Array[Material] = []
var _owned_textures: Array[Texture2D] = []

var _m_floor_pit: StandardMaterial3D = null
var _m_floor_mezz: StandardMaterial3D = null
var _m_floor_trim: StandardMaterial3D = null
var _m_concrete_wall: StandardMaterial3D = null
var _m_concrete_rib: StandardMaterial3D = null
var _m_ceiling_dark: StandardMaterial3D = null
var _m_steel_dark: StandardMaterial3D = null
var _m_steel_brushed: StandardMaterial3D = null
var _m_duct_galv: StandardMaterial3D = null
var _m_blast_olive: StandardMaterial3D = null
var _m_hazard_yellow: StandardMaterial3D = null
var _m_hazard_black: StandardMaterial3D = null
var _m_console_body: StandardMaterial3D = null
var _m_console_top: StandardMaterial3D = null
var _m_leather_dark: StandardMaterial3D = null
var _m_cable_yellow: StandardMaterial3D = null
var _m_hotline_red: StandardMaterial3D = null
var _m_gold_trim: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null

var _m_led_cyan: StandardMaterial3D = null
var _m_led_emerald: StandardMaterial3D = null
var _m_led_ceiling: StandardMaterial3D = null
var _m_screen_cyan: StandardMaterial3D = null
var _m_screen_emerald: StandardMaterial3D = null
var _m_screen_amber: StandardMaterial3D = null
var _m_server_led_a: StandardMaterial3D = null
var _m_server_led_b: StandardMaterial3D = null
var _m_server_led_c: StandardMaterial3D = null
var _m_exit_glow: StandardMaterial3D = null
var _m_beacon_status: StandardMaterial3D = null

## Single shared procedural Vietnamese signage atlas (512x256 RGBA8 = 0.52 MB VRAM, 1 Draw Call!)
var _sign_tex: ImageTexture = null
var _sign_mat: StandardMaterial3D = null
var _sign_st: SurfaceTool = null

## 3 Giant Curved Live C4ISR Video Wall pre-allocated CPU Image / ImageTexture buffers (1.77 MB VRAM!)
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

var _hq_packets_sent: int = 0
var _last_packet_id: String = ""
var _last_hq_sync_time: String = "--:--"
var _hq_sync_rewarded: bool = false
var _sam_handoff_count: int = 0
var _last_sam_handoff_time: String = "--:--"
var _last_aewc_cmd_time: String = "--:--"


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_resolve_live_world_refs()

	_init_materials()
	_build_sign_atlas()
	_setup_lighting_and_environment()

	_sign_st = SurfaceTool.new()
	_sign_st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_room_shell_and_arches()
	_build_upper_mezzanine_and_blast_door()
	_build_flank_staircases()
	_build_curved_c4isr_video_wall()
	_build_six_specialist_consoles()
	_build_server_alcoves_and_emergency_hatch()
	_finalize_signage_atlas_mesh()
	_register_slots_and_interactables()

	_refresh_live_c4isr_screens()
	WorldBuilderUtils.batch_static_meshes(self, 0.0)


func _exit_tree() -> void:
	if _mat_left != null:
		_mat_left.albedo_texture = null
		_mat_left.emission_texture = null
	if _mat_center != null:
		_mat_center.albedo_texture = null
		_mat_center.emission_texture = null
	if _mat_right != null:
		_mat_right.albedo_texture = null
		_mat_right.emission_texture = null
	if _sign_mat != null:
		_sign_mat.albedo_texture = null

	for mat: Material in _owned_materials:
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_owned_materials.clear()
	_owned_textures.clear()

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
	_sign_tex = null
	_sign_mat = null
	_sign_st = null

	_m_floor_pit = null
	_m_floor_mezz = null
	_m_floor_trim = null
	_m_concrete_wall = null
	_m_concrete_rib = null
	_m_ceiling_dark = null
	_m_steel_dark = null
	_m_steel_brushed = null
	_m_duct_galv = null
	_m_blast_olive = null
	_m_hazard_yellow = null
	_m_hazard_black = null
	_m_console_body = null
	_m_console_top = null
	_m_leather_dark = null
	_m_cable_yellow = null
	_m_hotline_red = null
	_m_gold_trim = null
	_m_glass_clear = null
	_m_led_cyan = null
	_m_led_emerald = null
	_m_led_ceiling = null
	_m_screen_cyan = null
	_m_screen_emerald = null
	_m_screen_amber = null
	_m_server_led_a = null
	_m_server_led_b = null
	_m_server_led_c = null
	_m_exit_glow = null
	_m_beacon_status = null

	_game_state = null
	_cmd_mgr = null
	_audio_mgr = null
	_atc_ref = null
	_aewc_ref = null
	_uav_ref = null
	_defense_sim_ref = null
	_c4isr_net_ref = null
	_spawn_point = null
	_activity_slots.clear()
	_interactables.clear()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.08)
	var boost := 1.85 if (_game_state != null and float(_game_state.get("radar_long_scan_timer")) > 0.0) else 1.15
	_radar_sweep_rad = fposmod(_radar_sweep_rad + dt * boost, TAU)
	_led_blink_t += dt

	# Zero-alloc server rack & blast door status LED pulse (0 dynamic lights!)
	if _m_server_led_a != null and _m_server_led_b != null and _m_server_led_c != null:
		var pa := (int(_led_blink_t * 3.2) % 2) == 0
		var pb := (int(_led_blink_t * 4.7 + 1.0) % 2) == 0
		var pc := (int(_led_blink_t * 2.1) % 3) == 0
		_m_server_led_a.emission_energy_multiplier = 2.6 if pa else 0.55
		_m_server_led_b.emission_energy_multiplier = 2.4 if pb else 0.48
		_m_server_led_c.emission_energy_multiplier = 2.5 if pc else 0.60
	if _m_beacon_status != null:
		_m_beacon_status.emission_energy_multiplier = 1.65 + 0.85 * sin(_led_blink_t * 3.5)

	_screen_accum += dt
	if _screen_accum >= SCREEN_UPDATE_INTERVAL:
		_screen_accum = 0.0
		_pulse_tick += 1
		_refresh_live_c4isr_screens()


# ==============================================================================
# SHARED INTERIOR ROOM CONTRACT (MANDATORY)
# ==============================================================================

func configure_variant(id: String) -> void:
	if not id.is_empty():
		_building_id = id


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, SPAWN_POS)


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island":
			return {
				"toast": "Rời Hầm Chỉ Huy Cảnh Báo Sớm & Phòng Không ra Cao nguyên Bờ Bắc.",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"aewc_scramble_console":
			return _handle_aewc_scramble_console()
		"aewc_push_hq_console":
			return _handle_push_hq_console()
		"aewc_sam_handoff_console":
			return _handle_sam_handoff_console()
		"aewc_atc_airspace_console":
			return _handle_atc_airspace_console()
		_:
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


# ==============================================================================
# 5 [E] INTERACTABLE STATION HANDLERS
# ==============================================================================

func _handle_aewc_scramble_console() -> Dictionary:
	_resolve_live_world_refs()
	var clock_str := _get_clock_str()
	_last_aewc_cmd_time = clock_str

	var storm_hold := (_get_atc_mode_short() == "HOÃN BÃO")
	var aewc_found := (_aewc_ref != null and is_instance_valid(_aewc_ref))
	var toast := ""

	if aewc_found:
		var on_st := bool(_aewc_ref.call("is_on_station")) if _aewc_ref.has_method("is_on_station") else false
		var airborne := bool(_aewc_ref.call("is_airborne")) if _aewc_ref.has_method("is_airborne") else false
		var tel := _get_aewc_telemetry()
		var phase_vi := str(tel.get("phase_vi", "Trực chiến Nhà vòm S2"))
		var alt_m := roundi(float(tel.get("alt_m", 0.0)))

		if on_st or airborne:
			if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
				_game_state.call("trigger_radar_long_scan", 60.0)
			_play_radar_chime()
			toast = "[HẦM C4ISR] C-295 AEW&C 8904 đang trên không (%s · %dm · LINK-T)! Quét tầm xa 4.500m (2x Radar đảo)." % [phase_vi, alt_m]
		else:
			var launched := bool(_aewc_ref.call("scramble_aewc", false)) if _aewc_ref.has_method("scramble_aewc") else false
			if launched:
				_play_radar_chime()
				toast = "[HẦM C4ISR] XUẤT KÍCH KHẨN C-295 AEW&C 8904 từ Nhà vòm S2! Bay lên 260m mở rộng tầm phát hiện gấp đôi (4.500m LINK-T)."
			elif storm_hold:
				toast = "[HẦM C4ISR] Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ) -> Giữ C-295 AEW&C 8904 trong Nhà vòm S2, cảnh giới bằng Radar mặt đất!"
			else:
				if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
					_game_state.call("trigger_radar_long_scan", 60.0)
				_play_radar_chime()
				toast = "[HẦM C4ISR] C-295 AEW&C 8904: %s -> Kích hoạt quét radar tăng cường 60s." % phase_vi
	else:
		if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
			_game_state.call("trigger_radar_long_scan", 60.0)
		_play_radar_chime()
		toast = "[HẦM C4ISR] Đã truyền lệnh sẵn sàng xuất kích C-295 AEW&C 8904 & kích hoạt quét radar cảnh báo sớm 60s!"

	# Live Wave 5 C4ISR Network: if no tracks currently active, trigger an organic ADIZ/Sea target drill!
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("get_active_tracks"):
		var cur_tr: Variant = _c4isr_net_ref.call("get_active_tracks")
		if cur_tr is Array and (cur_tr as Array).is_empty() and _c4isr_net_ref.has_method("trigger_adiz_drill"):
			var dr: Dictionary = _c4isr_net_ref.call("trigger_adiz_drill", "", false) as Dictionary
			if bool(dr.get("ok", false)):
				toast += " | " + str(dr.get("toast", ""))

	_refresh_live_c4isr_screens()
	return {
		"action": "aewc_scramble_toggle",
		"toast": toast,
		"modal": "",
		"stamina_delta": 0.0,
		"prestige_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_push_hq_console() -> Dictionary:
	_resolve_live_world_refs()
	_last_hq_sync_time = _get_clock_str()

	var p_delta := 0.0
	var bonus_tag := ""
	if not _hq_sync_rewarded:
		_hq_sync_rewarded = true
		p_delta = 2.0
		bonus_tag = " (+2 Uy tín)"

	# Wave 5 AirspaceC4ISRNetwork full pipeline: classify IFF -> push PKT-XXXX -> HQ!
	var net_tracks := 0
	var pkt_id := ""
	var pkt_toast := ""
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref):
		var cls_tid := ""
		if _c4isr_net_ref.has_method("classify_track_at_bunker"):
			var cls_v: Variant = _c4isr_net_ref.call("classify_track_at_bunker", "", "")
			if cls_v is Dictionary and bool((cls_v as Dictionary).get("ok", false)):
				cls_tid = str((cls_v as Dictionary).get("track_id", ""))
		var push_v: Variant = null
		if _c4isr_net_ref.has_method("push_intel_packet_to_hq"):
			push_v = _c4isr_net_ref.call("push_intel_packet_to_hq", cls_tid, true)
		elif _c4isr_net_ref.has_method("push_c4isr_picture_to_hq"):
			push_v = _c4isr_net_ref.call("push_c4isr_picture_to_hq")
		if push_v is Dictionary:
			var push_d := push_v as Dictionary
			pkt_id = str(push_d.get("packet_id", ""))
			pkt_toast = str(push_d.get("toast", ""))
		if _c4isr_net_ref.has_method("get_hq_packets_sent"):
			_hq_packets_sent = int(_c4isr_net_ref.call("get_hq_packets_sent"))
		if _c4isr_net_ref.has_method("get_active_tracks"):
			var tv: Variant = _c4isr_net_ref.call("get_active_tracks")
			if tv is Array:
				net_tracks = (tv as Array).size()
	else:
		_hq_packets_sent += 1
		pkt_id = "PKT-%04d" % (1000 + _hq_packets_sent)

	if not pkt_id.is_empty():
		_last_packet_id = pkt_id

	var aewc_tel := _get_aewc_telemetry()
	var link_lbl := str(aewc_tel.get("datalink_status", "STANDBY"))
	var air_total := _get_atc_fleet_count()
	var mode_short := _get_atc_mode_short()

	_play_radar_chime()
	_refresh_live_c4isr_screens()

	var toast := ""
	if not pkt_toast.is_empty():
		toast = "%s | %d tàu bay ta · %d mục tiêu C4ISR · KP: %s.%s" % [
			pkt_toast, maxi(air_total, 4), net_tracks, mode_short, bonus_tag
		]
	else:
		toast = "[KÊNH MÃ HÓA HQ] %s ĐÃ GỬI VỀ HQ (%s)! Nguồn: %s | %d tàu bay IFF | %d mục tiêu | KP: %s.%s" % [
			_last_packet_id, _last_hq_sync_time, link_lbl, maxi(air_total, 4), net_tracks, mode_short, bonus_tag
		]
	return {
		"action": "aewc_push_hq",
		"toast": toast,
		"modal": "",
		"stamina_delta": 0.0,
		"prestige_delta": p_delta,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_sam_handoff_console() -> Dictionary:
	_resolve_live_world_refs()
	_sam_handoff_count += 1
	_last_sam_handoff_time = _get_clock_str()

	var c4_summary := ""
	var handled_by_c4 := false
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("handoff_to_sam_batteries"):
		var ho_v: Variant = _c4isr_net_ref.call("handoff_to_sam_batteries", false)
		if ho_v is Dictionary:
			handled_by_c4 = bool((ho_v as Dictionary).get("ok", false))
			c4_summary = str((ho_v as Dictionary).get("summary", ""))

	var elevated_newly := 0
	var s400_nw_ammo := 8
	var s400_ne_ammo := 8
	var bastion_ammo := 4
	var locked_note := ""

	if _defense_sim_ref != null and is_instance_valid(_defense_sim_ref):
		if not handled_by_c4:
			for sid: String in ["s400_nw", "s400_ne", "bastion_se"]:
				var req_elev := false
				if _defense_sim_ref.has_method("is_site_elevated_requested"):
					req_elev = bool(_defense_sim_ref.call("is_site_elevated_requested", sid))
				if not req_elev and _defense_sim_ref.has_method("elevate_site"):
					_defense_sim_ref.call("elevate_site", sid, true)
					elevated_newly += 1

		if _defense_sim_ref.has_method("get_telemetry_snapshot"):
			var snap_v: Variant = _defense_sim_ref.call("get_telemetry_snapshot")
			if snap_v is Dictionary:
				var snap := snap_v as Dictionary
				s400_nw_ammo = int(snap.get("ammo_s400_nw", 8))
				s400_ne_ammo = int(snap.get("ammo_s400_ne", 8))
				bastion_ammo = int(snap.get("ammo_bastion", 4))
				if not handled_by_c4:
					if int(snap.get("drone_state", 0)) == 1 and _defense_sim_ref.has_method("lock_s400_target_drone"):
						if bool(_defense_sim_ref.call("lock_s400_target_drone")):
							locked_note = " Đã khóa chặt mục tiêu bay cho S-400!"
					if int(snap.get("barge_state", 0)) != 0 and _defense_sim_ref.has_method("lock_bastion_to_barge"):
						if bool(_defense_sim_ref.call("lock_bastion_to_barge")):
							locked_note += " Đã khóa mục tiêu mặt biển cho Bastion-P!"

	_play_radar_chime()
	_refresh_live_c4isr_screens()

	var core_msg := c4_summary if not c4_summary.is_empty() else ("Đã nâng thẳng bệ phóng 90° cho %d trận địa!" % elevated_newly if elevated_newly > 0 else "Cả 3 trận địa đang ở trạng thái trực phóng 90°!")
	var toast := "[CHUYỂN GIAO HỎA LỰC #%d] %s | S-400 TB (%d/8), S-400 ĐB (%d/8), Bastion-P ĐN (%d/4).%s" % [
		_sam_handoff_count, core_msg, s400_nw_ammo, s400_ne_ammo, bastion_ammo, locked_note
	]
	return {
		"action": "aewc_sam_handoff",
		"toast": toast,
		"modal": "",
		"stamina_delta": 0.0,
		"prestige_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_atc_airspace_console() -> Dictionary:
	_resolve_live_world_refs()

	# Priority safety action: if an unverified CIVIL-UNID transit flight is active, verify IFF -> GREEN SAFE first!
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("verify_civil_track_atc"):
		var ver_v: Variant = _c4isr_net_ref.call("verify_civil_track_atc", "", false)
		if ver_v is Dictionary and bool((ver_v as Dictionary).get("ok", false)):
			_play_radar_chime()
			_refresh_live_c4isr_screens()
			return {
				"action": "aewc_atc_airspace_toggle",
				"toast": str((ver_v as Dictionary).get("toast", "")),
				"modal": "",
				"stamina_delta": 0.0,
				"prestige_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}

	var mode_short := "DÂN SỰ - QS"
	var mode_label := "Dân Sự - Quân Sự"
	var rwy_status := "TRỐNG · THÔNG THOÁNG"
	var w_dir := _get_atc_wind_dir()
	var w_kmh := _get_atc_wind_kmh()

	if _atc_ref != null and is_instance_valid(_atc_ref):
		if _atc_ref.has_method("toggle_civil_military_mode"):
			_atc_ref.call("toggle_civil_military_mode", false)
		mode_short = _get_atc_mode_short()
		if _atc_ref.has_method("get_airspace_mode_label_vi"):
			mode_label = str(_atc_ref.call("get_airspace_mode_label_vi"))
		rwy_status = _get_atc_rwy_status()
		w_dir = _get_atc_wind_dir()
		w_kmh = _get_atc_wind_kmh()

	_play_radar_chime()
	_refresh_live_c4isr_screens()

	var toast := ""
	if mode_short == "HOÃN BÃO":
		toast = "[HIỆP ĐỒNG ATC 09/27] Không phận đang TẠM HOÃN DO BÃO (gió %03d°/%02d km/h)! Đã lưu chế độ chờ sau bão -> ĐB 09/27: %s." % [w_dir, w_kmh, rwy_status]
	elif mode_short == "PHONG TỎA QS":
		toast = "[HIỆP ĐỒNG ATC 09/27] Đã chuyển không phận -> PHONG TỎA QUÂN SỰ (%s)! Ưu tiên tuyệt đối C-295 AEW&C, tiêm kích/trinh sát & phòng không S-400 (ĐB 09/27: %s)." % [mode_label, rwy_status]
	else:
		toast = "[HIỆP ĐỒNG ATC 09/27] Đã mở lại không phận -> DÂN SỰ - QUÂN SỰ (%s)! Khôi phục hành lang vận tải tiếp tế C-295M & VN-8618 (ĐB 09/27: %s)." % [mode_label, rwy_status]

	return {
		"action": "aewc_atc_airspace_toggle",
		"toast": toast,
		"modal": "",
		"stamina_delta": 0.0,
		"prestige_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


# ==============================================================================
# LIVE WORLD REFERENCE & TELEMETRY HELPERS
# ==============================================================================

func _resolve_live_world_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	if _aewc_ref == null or not is_instance_valid(_aewc_ref):
		_aewc_ref = tree.get_first_node_in_group("c295_aewc")
	if _uav_ref == null or not is_instance_valid(_uav_ref):
		_uav_ref = tree.get_first_node_in_group("uav_airfield_system")
	if _defense_sim_ref == null or not is_instance_valid(_defense_sim_ref):
		_defense_sim_ref = tree.get_first_node_in_group("missile_defense_simulator")
	if _c4isr_net_ref == null or not is_instance_valid(_c4isr_net_ref):
		_c4isr_net_ref = tree.get_first_node_in_group("airspace_c4isr_network")


func _play_radar_chime() -> void:
	if _audio_mgr != null and is_instance_valid(_audio_mgr) and _audio_mgr.has_method("play_radar_lock_tone"):
		_audio_mgr.call("play_radar_lock_tone")


func _get_clock_str() -> String:
	if _game_state != null and _game_state.has_method("get_time_string"):
		return str(_game_state.call("get_time_string"))
	return "06:45"


func _get_aewc_telemetry() -> Dictionary:
	if _aewc_ref != null and is_instance_valid(_aewc_ref) and _aewc_ref.has_method("get_aewc_telemetry"):
		var raw: Variant = _aewc_ref.call("get_aewc_telemetry")
		if raw is Dictionary:
			return raw as Dictionary
	return {
		"callsign": "C-295 AEW&C 8904",
		"pos": Vector3(142.0, 2.585, -296.0),
		"alt_m": 0.0,
		"speed_kmh": 0.0,
		"on_station": false,
		"datalink_status": "STANDBY",
		"scan_radius_m": 4500.0,
		"sweep_deg": fposmod(rad_to_deg(_radar_sweep_rad), 360.0),
		"phase_vi": "Trực chiến Nhà vòm S2",
	}


func _get_uav_telemetry() -> Dictionary:
	if _uav_ref != null and is_instance_valid(_uav_ref) and _uav_ref.has_method("get_uav01_telemetry"):
		var raw: Variant = _uav_ref.call("get_uav01_telemetry")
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


func _get_fleet_snapshot() -> Dictionary:
	if _cmd_mgr != null and _cmd_mgr.has_method("get_fleet_snapshot"):
		var raw: Variant = _cmd_mgr.call("get_fleet_snapshot")
		if raw is Dictionary:
			return raw as Dictionary
	return {}


func _get_defense_snapshot() -> Dictionary:
	if _defense_sim_ref != null and is_instance_valid(_defense_sim_ref) and _defense_sim_ref.has_method("get_telemetry_snapshot"):
		var raw: Variant = _defense_sim_ref.call("get_telemetry_snapshot")
		if raw is Dictionary:
			return raw as Dictionary
	return {
		"active": false,
		"ammo_s400_nw": 8,
		"ammo_s400_ne": 8,
		"ammo_bastion": 4,
		"elev_s400_nw": 0.0,
		"elev_s400_ne": 0.0,
		"elev_bastion": 0.0,
		"drone_state": 0,
		"barge_state": 0,
	}


func _get_atc_fleet_count() -> int:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_fleet_count"):
		return int(_atc_ref.call("get_fleet_count"))
	return 0


func _get_atc_mode_short() -> String:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_airspace_mode_short_vi"):
		return str(_atc_ref.call("get_airspace_mode_short_vi"))
	return "DÂN SỰ - QS"


func _get_atc_rwy_status() -> String:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_runway_status_vi"):
		return str(_atc_ref.call("get_runway_status_vi"))
	return "TRỐNG · THÔNG THOÁNG"


func _get_atc_wind_dir() -> int:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_wind_dir_deg"):
		return int(_atc_ref.call("get_wind_dir_deg"))
	if _game_state != null:
		var wd_v: Variant = _game_state.get("wind_from_deg")
		if wd_v is float or wd_v is int:
			return int(roundf(fposmod(float(wd_v), 360.0)))
	return 45


func _get_atc_wind_kmh() -> int:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_wind_kmh"):
		return maxi(0, roundi(float(_atc_ref.call("get_wind_kmh"))))
	if _game_state != null:
		var wk_v: Variant = _game_state.get("wind_speed_kmh")
		if wk_v is float or wk_v is int:
			return maxi(0, roundi(float(wk_v)))
	return 24


func _get_atc_qnh() -> int:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_qnh_hpa"):
		return int(_atc_ref.call("get_qnh_hpa"))
	return 1013


# ==============================================================================
# MATERIALS & LIGHTING (ZERO LightmapGI, 2 OmniLight3D + 1 SpotLight3D)
# ==============================================================================

func _track_mat(m: StandardMaterial3D) -> StandardMaterial3D:
	_owned_materials.append(m)
	return m


func _make_solid_mat(col: Color, rough: float = 0.68, metal: float = 0.0, spec: float = 0.22) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	return _track_mat(m)


func _init_materials() -> void:
	_m_floor_pit = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.14, 0.18, 0.23), Vector3(0.55, 0.55, 0.55), 0.34, 0.48))
	_m_floor_mezz = _track_mat(InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.22, 0.27, 0.33), Vector3(0.48, 0.48, 0.48), 0.32, 0.42))
	_m_floor_trim = _make_solid_mat(Color(0.52, 0.58, 0.65), 0.36, 0.58, 0.28)
	_m_concrete_wall = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.27, 0.31, 0.36), Vector3(0.30, 0.30, 0.30), 0.44, 0.86))
	_m_concrete_rib = _track_mat(InteriorVisualUtils.make_pbr_mat("pier_concrete", Color(0.20, 0.24, 0.29), Vector3(0.32, 0.32, 0.32), 0.48, 0.84))
	_m_ceiling_dark = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.16, 0.20, 0.25), Vector3(0.28, 0.28, 0.28), 0.30, 0.88))
	_m_steel_dark = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.18, 0.23), Vector3(0.70, 0.70, 0.70), 0.30, 0.50, 0.34))
	_m_steel_brushed = _make_solid_mat(Color(0.66, 0.72, 0.78), 0.32, 0.64, 0.30)
	_m_duct_galv = _make_solid_mat(Color(0.54, 0.59, 0.64), 0.40, 0.58, 0.28)
	_m_blast_olive = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.24, 0.31, 0.26), Vector3(0.55, 0.55, 0.55), 0.36, 0.58, 0.32))
	_m_hazard_yellow = _make_solid_mat(Color(0.92, 0.74, 0.12), 0.44, 0.05, 0.22)
	_m_hazard_black = _make_solid_mat(Color(0.10, 0.11, 0.13), 0.56, 0.08, 0.18)
	_m_console_body = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.18, 0.22, 0.28), Vector3(0.80, 0.80, 0.80), 0.28, 0.48, 0.28))
	_m_console_top = _make_solid_mat(Color(0.24, 0.29, 0.36), 0.36, 0.24, 0.24)
	_m_leather_dark = _track_mat(InteriorVisualUtils.make_fabric_mat(Color(0.14, 0.16, 0.20), 0.78))
	_m_cable_yellow = _make_solid_mat(Color(0.88, 0.68, 0.14), 0.48, 0.04, 0.18)
	_m_hotline_red = _make_solid_mat(Color(0.86, 0.12, 0.12), 0.30, 0.12, 0.24)
	_m_gold_trim = _make_solid_mat(Color(0.88, 0.72, 0.26), 0.30, 0.64, 0.28)

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.56, 0.86, 0.96, 0.22)
	_m_glass_clear.roughness = 0.08
	_m_glass_clear.metallic = 0.14
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_glass_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	_track_mat(_m_glass_clear)

	_m_led_cyan = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.20, 0.88, 0.98), Color(0.14, 0.88, 1.0), 2.10))
	_m_led_emerald = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.92, 0.56), Color(0.14, 0.96, 0.52), 2.00))
	_m_led_ceiling = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.90, 0.96, 1.0), Color(0.82, 0.94, 1.0), 2.25))
	_m_screen_cyan = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.08, 0.38, 0.52), Color(0.12, 0.78, 0.96), 1.45))
	_m_screen_emerald = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.08, 0.38, 0.24), Color(0.14, 0.88, 0.48), 1.45))
	_m_screen_amber = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.42, 0.28, 0.08), Color(0.96, 0.64, 0.14), 1.40))
	_m_server_led_a = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.16, 0.96, 0.48), Color(0.14, 1.0, 0.46), 2.40))
	_m_server_led_b = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.86, 1.0), Color(0.14, 0.88, 1.0), 1.80))
	_m_server_led_c = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.72, 0.18), Color(1.0, 0.72, 0.14), 1.90))
	_m_exit_glow = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.12, 0.92, 0.36), Color(0.10, 1.0, 0.38), 2.35))
	_m_beacon_status = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.16, 0.92, 0.52), Color(0.14, 0.98, 0.50), 2.00))


func _setup_lighting_and_environment() -> void:
	# Hardened Underground C4ISR Bunker atmosphere (0 LightmapGI, <= 2 OmniLight3D + 1 SpotLight3D!)
	var env_node := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.03, 0.06, 0.10),
		Color(0.68, 0.82, 0.94),
		0.40,
		0.36,
		0.06
	)
	if env_node != null and env_node.environment != null:
		env_node.environment.ambient_light_energy = 0.42

	# Light 1 (SpotLight3D): Focused soft-shadow pool over Commander Mezzanine & Overlook Desk
	InteriorVisualUtils.add_shadow_spot_light(
		self,
		Vector3(0.0, 5.20, 4.35),
		Vector3(0.0, 1.90, 4.00),
		Color(0.86, 0.96, 1.0),
		3.20,
		12.0,
		60.0,
		2.0
	)
	# Light 2 (OmniLight3D #1, shadow_enabled = false): Cool tactical cyan-steel fill over Sunken Ops Pit
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 4.55, -2.40),
		Color(0.66, 0.88, 1.0),
		1.70,
		23.0,
		1.04
	)
	# Light 3 (OmniLight3D #2, shadow_enabled = false): Soft overhead fill over Mezzanine, Blast Door & Stairs
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 4.65, 5.30),
		Color(0.86, 0.92, 0.98),
		1.25,
		18.5,
		1.08
	)


# ==============================================================================
# 1. SINGLE PROCEDURAL VIETNAMESE SIGNAGE ATLAS (512x256 = 0.52 MB, 1 DC!)
# ==============================================================================

func _build_sign_atlas() -> void:
	var img := Image.create(ATLAS_W, ATLAS_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.04, 0.10, 0.16, 1.0))

	# Cell A (0, 0, 512, 64): North Wall C4ISR Main Header Banner
	img.fill_rect(Rect2i(0, 0, 512, 64), Color(0.04, 0.12, 0.20, 1.0))
	img.fill_rect(Rect2i(0, 0, 512, 4), Color(0.18, 0.84, 0.98, 1.0))
	img.fill_rect(Rect2i(0, 60, 512, 4), Color(0.92, 0.76, 0.24, 1.0))
	_draw_text_5x7_centered(img, "HẦM CHỈ HUY CẢNH BÁO SỚM & PHÒNG KHÔNG", 256, 13, 2, Color(0.96, 0.98, 1.0, 1.0))
	_draw_text_5x7_centered(img, "TRUNG TÂM C4ISR TRƯỜNG SA · LINK-T · S-400 · ATC 09/27", 256, 40, 1, Color(0.46, 0.94, 1.0, 1.0))

	# Cell B (0, 64, 384, 64): South Blast Door Header Plaque
	img.fill_rect(Rect2i(0, 64, 384, 64), Color(0.16, 0.14, 0.08, 1.0))
	img.fill_rect(Rect2i(0, 64, 384, 5), Color(0.94, 0.74, 0.12, 1.0))
	img.fill_rect(Rect2i(0, 123, 384, 5), Color(0.94, 0.74, 0.12, 1.0))
	_draw_text_5x7_centered(img, "CỬA THÉP CHỐNG BOM - KHU TUYỆT MẬT", 192, 78, 1, Color(1.0, 0.88, 0.30, 1.0))
	_draw_text_5x7_centered(img, "HẦM C4ISR PHÒNG KHÔNG · CẤP BẢO VỆ CẤP 1", 192, 100, 1, Color(0.92, 0.94, 0.96, 1.0))

	# Cell C (384, 64, 128, 64): Emergency Escape Hatch EXIT Sign
	img.fill_rect(Rect2i(384, 64, 128, 64), Color(0.04, 0.42, 0.18, 1.0))
	_draw_rect_outline(img, 387, 67, 122, 58, Color(0.54, 1.0, 0.68, 1.0))
	_draw_text_5x7_centered(img, "EXIT", 448, 76, 3, Color(0.96, 1.0, 0.96, 1.0))
	_draw_text_5x7_centered(img, "THOÁT HIỂM", 448, 108, 1, Color(0.76, 1.0, 0.84, 1.0))

	# Row 2 (y = 128..191): Desk Plates 1..4 (each 128x64)
	_paint_atlas_plate(img, 0, 128, "01 · LINK-T", "AEW&C 8904", Color(0.16, 0.84, 1.0, 1.0))
	_paint_atlas_plate(img, 128, 128, "02 · RADAR", "QUÉT 360", Color(0.22, 0.96, 0.62, 1.0))
	_paint_atlas_plate(img, 256, 128, "03 · IFF", "KHÔNG PHẬN", Color(0.26, 0.88, 1.0, 1.0))
	_paint_atlas_plate(img, 384, 128, "04 · S-400", "BASTION-P", Color(1.0, 0.66, 0.18, 1.0))

	# Row 3 (y = 192..255): Desk Plates 5..6 + Commander Overlook + Server Alcove (each 128x64)
	_paint_atlas_plate(img, 0, 192, "05 · ATC", "ĐB 09/27", Color(0.26, 0.96, 0.66, 1.0))
	_paint_atlas_plate(img, 128, 192, "06 · HQ", "TRUYỀN TIN", Color(0.32, 0.86, 1.0, 1.0))
	_paint_atlas_plate(img, 256, 192, "CHỈ HUY", "TỔNG HỢP HQ", Color(0.98, 0.82, 0.26, 1.0))
	_paint_atlas_plate(img, 384, 192, "MÁY CHỦ", "MÃ HÓA AES", Color(0.20, 0.94, 0.56, 1.0))

	_sign_tex = ImageTexture.create_from_image(img)
	_owned_textures.append(_sign_tex)

	_sign_mat = StandardMaterial3D.new()
	_sign_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sign_mat.albedo_color = Color.WHITE
	_sign_mat.albedo_texture = _sign_tex
	_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_track_mat(_sign_mat)


func _paint_atlas_plate(img: Image, x0: int, y0: int, line1: String, line2: String, accent: Color) -> void:
	img.fill_rect(Rect2i(x0 + 1, y0 + 1, 126, 62), Color(0.04, 0.10, 0.16, 1.0))
	img.fill_rect(Rect2i(x0 + 1, y0 + 1, 126, 4), accent)
	img.fill_rect(Rect2i(x0 + 1, y0 + 59, 126, 4), accent)
	_draw_text_5x7_centered(img, line1, x0 + 64, y0 + 16, 1, Color(0.96, 0.98, 1.0, 1.0))
	_draw_text_5x7_centered(img, line2, x0 + 64, y0 + 36, 1, accent)


func _add_atlas_quad(center: Vector3, rot_y: float, panel_size: Vector2, uv_rect_px: Rect2i, tilt_x: float = 0.0) -> void:
	if _sign_st == null:
		return
	var u0 := float(uv_rect_px.position.x) / float(ATLAS_W)
	var v0 := float(uv_rect_px.position.y) / float(ATLAS_H)
	var u1 := float(uv_rect_px.position.x + uv_rect_px.size.x) / float(ATLAS_W)
	var v1 := float(uv_rect_px.position.y + uv_rect_px.size.y) / float(ATLAS_H)

	var basis := Basis(Vector3.UP, rot_y) * Basis(Vector3.RIGHT, tilt_x)
	var hw := panel_size.x * 0.5
	var hh := panel_size.y * 0.5
	var nrm := basis * Vector3(0.0, 0.0, 1.0)

	# Quad facing local +Z (CW front face)
	var p_tl := center + basis * Vector3(-hw, hh, 0.0)
	var p_tr := center + basis * Vector3(hw, hh, 0.0)
	var p_br := center + basis * Vector3(hw, -hh, 0.0)
	var p_bl := center + basis * Vector3(-hw, -hh, 0.0)

	_sign_st.set_normal(nrm)
	_sign_st.set_uv(Vector2(u0, v0))
	_sign_st.add_vertex(p_tl)
	_sign_st.set_normal(nrm)
	_sign_st.set_uv(Vector2(u1, v0))
	_sign_st.add_vertex(p_tr)
	_sign_st.set_normal(nrm)
	_sign_st.set_uv(Vector2(u1, v1))
	_sign_st.add_vertex(p_br)

	_sign_st.set_normal(nrm)
	_sign_st.set_uv(Vector2(u0, v0))
	_sign_st.add_vertex(p_tl)
	_sign_st.set_normal(nrm)
	_sign_st.set_uv(Vector2(u1, v1))
	_sign_st.add_vertex(p_br)
	_sign_st.set_normal(nrm)
	_sign_st.set_uv(Vector2(u0, v1))
	_sign_st.add_vertex(p_bl)


func _finalize_signage_atlas_mesh() -> void:
	if _sign_st == null:
		return
	var mesh := _sign_st.commit()
	_sign_st = null
	if mesh == null:
		return
	mesh.surface_set_material(0, _sign_mat)
	var mi := MeshInstance3D.new()
	mi.name = "BunkerSignageAtlas"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	add_child(mi)


# ==============================================================================
# 2. ROOM SHELL, ARCHED CONCRETE BUNKER RIBS, VENTILATION DUCTS & FLOOR LEDs
# ==============================================================================

func _build_room_shell_and_arches() -> void:
	var shell := Node3D.new()
	shell.name = "BunkerShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 12.0
	var hd := ROOM_D * 0.5 # 8.0
	var wt := WALL_T

	# Sunken Ops Pit Anti-Static Floor Slab (top strictly Y = 0.0, with collider)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.22, 0.0), Vector3(ROOM_W + wt * 2.0, 0.44, ROOM_D + wt * 2.0), _m_floor_pit, true, false, "OpsPitFloor")

	# Raised anti-static floor grid seam lines & recessed cyan-emerald LED floor runner strips (0 dynamic lights!)
	for gx: float in [-8.2, -5.8, -2.4, 2.4, 5.8, 8.2]:
		InteriorVisualUtils.add_box(shell, Vector3(gx, 0.005, -2.20), Vector3(0.04, 0.010, 10.60), _m_floor_trim, false, false)
	for gz: float in [-6.4, -4.4, -1.6, 1.8]:
		InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.005, gz), Vector3(17.60, 0.010, 0.04), _m_floor_trim, false, false)

	# Glowing cyan-emerald floor walkway guide runners leading from West/East stairs into Ops Pit & Video Wall
	InteriorVisualUtils.add_box(shell, Vector3(-7.60, 0.008, -2.40), Vector3(0.08, 0.012, 8.40), _m_led_cyan, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(7.60, 0.008, -2.40), Vector3(0.08, 0.012, 8.40), _m_led_cyan, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008, -5.35), Vector3(15.20, 0.012, 0.08), _m_led_emerald, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008, 2.45), Vector3(15.20, 0.012, 0.08), _m_led_cyan, false, false)

	# Sealed Reinforced Concrete Ceiling Slab (bottom Y = 5.60, with collider)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.22, 0.0), Vector3(ROOM_W + wt * 2.0, 0.44, ROOM_D + wt * 2.0), _m_ceiling_dark, true, false, "BunkerCeiling")

	# 4 Sealed Reinforced Concrete Perimeter Walls (with colliders)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_concrete_wall, true, false, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_concrete_wall, true, false, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_concrete_wall, true, false, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3(hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_concrete_wall, true, false, "WallEast")

	# Dark Naval Steel Lower Dado Wainscoting along perimeter walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.55, -hd + 0.03), Vector3(ROOM_W, 1.10, 0.06), _m_steel_dark, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.03, 0.55, 0.0), Vector3(0.06, 1.10, ROOM_D), _m_steel_dark, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(hw - 0.03, 0.55, 0.0), Vector3(0.06, 1.10, ROOM_D), _m_steel_dark, false, false)

	# 6 Arched Reinforced Concrete Bunker Portal Ribs spanning West-to-East
	for rz: float in [-6.80, -3.80, -0.80, 2.20, 5.20, 7.45]:
		# Overhead concrete vault rib
		InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.18, rz), Vector3(ROOM_W - 0.20, 0.36, 0.42), _m_concrete_rib, false, false)
		# Vertical reinforced wall piers & 45-deg vaulted concrete haunches on West & East walls
		for side: float in [-1.0, 1.0]:
			InteriorVisualUtils.add_box(shell, Vector3(side * (hw - 0.20), ROOM_H * 0.5, rz), Vector3(0.40, ROOM_H, 0.44), _m_concrete_rib, false, false)
			var haunch := InteriorVisualUtils.add_box(shell, Vector3(side * (hw - 0.78), ROOM_H - 0.72, rz), Vector3(1.48, 0.38, 0.40), _m_concrete_rib, false, false)
			haunch.rotation.z = side * (PI * 0.25)

	# 2 Parallel Overhead Galvanized Steel Ventilation Ducts running North-South (X = -5.4, +5.4, Y = 4.92)
	for dx: float in [-5.40, 5.40]:
		InteriorVisualUtils.add_box(shell, Vector3(dx, 4.92, 0.0), Vector3(0.76, 0.48, ROOM_D - 1.2), _m_duct_galv, false, false)
		for fz: float in [-6.2, -3.2, -0.2, 2.8, 5.8]:
			InteriorVisualUtils.add_box(shell, Vector3(dx, 4.92, fz), Vector3(0.84, 0.56, 0.09), _m_steel_brushed, false, false)
			# Ceiling suspension hanger rods
			InteriorVisualUtils.add_box(shell, Vector3(dx - 0.34, 5.34, fz), Vector3(0.04, 0.44, 0.04), _m_steel_dark, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(dx + 0.34, 5.34, fz), Vector3(0.04, 0.44, 0.04), _m_steel_dark, false, false)
			# Ventilation diffuser grilles on underside
			InteriorVisualUtils.add_box(shell, Vector3(dx, 4.67, fz + 1.1), Vector3(0.54, 0.03, 0.42), _m_steel_dark, false, false)

	# Recessed Linear Ceiling LED Light Troughs (0 extra lights!)
	for lx: float in [-8.20, -2.40, 2.40, 8.20]:
		for lz: float in [-5.30, -2.30, 0.70, 3.70, 6.20]:
			InteriorVisualUtils.add_box(shell, Vector3(lx, ROOM_H - 0.05, lz), Vector3(0.30, 0.08, 1.95), _m_steel_dark, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(lx, ROOM_H - 0.09, lz), Vector3(0.18, 0.03, 1.82), _m_led_ceiling, false, false)


# ==============================================================================
# 3. UPPER SOUTH COMMAND MEZZANINE, COMMANDER DESK, GLASS BALUSTRADE & BLAST DOOR
# ==============================================================================

func _build_upper_mezzanine_and_blast_door() -> void:
	var mezz := Node3D.new()
	mezz.name = "UpperCommandMezzanine"
	add_child(mezz)

	# SpawnPoint on Upper South Command Mezzanine facing North (-Z) overlooking entire C4ISR pit & 3-screen wall
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = SPAWN_POS
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	# Mezzanine Floor Deck Slab: Z in [+3.40 .. +8.00], top strictly Y = 1.60m (with collider!)
	var deck_d := ROOM_D * 0.5 - MEZZ_Z_MIN # 4.60
	var deck_cz := MEZZ_Z_MIN + deck_d * 0.5 # +5.70
	InteriorVisualUtils.add_box(mezz, Vector3(0.0, MEZZ_Y - 0.14, deck_cz), Vector3(ROOM_W, 0.28, deck_d), _m_floor_mezz, true, false, "MezzanineDeck")

	# Enclosed under-mezzanine armored tactical equipment bulkhead (Z in [+3.50 .. +8.00], Y in [0.0 .. 1.32])
	InteriorVisualUtils.add_box(mezz, Vector3(0.0, 0.66, 5.75), Vector3(ROOM_W, 1.32, 4.50), _m_steel_dark, true, false, "MezzanineUnderBulkhead")
	# Front structural fascia beam + glowing cyan under-mezzanine LED strip + louver vent panels
	InteriorVisualUtils.add_box(mezz, Vector3(0.0, MEZZ_Y - 0.14, MEZZ_Z_MIN + 0.04), Vector3(ROOM_W, 0.28, 0.10), _m_steel_brushed, false, false)
	InteriorVisualUtils.add_box(mezz, Vector3(0.0, 1.31, MEZZ_Z_MIN + 0.08), Vector3(17.20, 0.04, 0.05), _m_led_cyan, false, false)
	for vx: float in [-6.8, -3.4, 0.0, 3.4, 6.8]:
		InteriorVisualUtils.add_box(mezz, Vector3(vx, 0.66, MEZZ_Z_MIN + 0.09), Vector3(2.40, 0.92, 0.06), _m_console_body, false, false)
		for sl: int in range(4):
			InteriorVisualUtils.add_box(mezz, Vector3(vx, 0.36 + float(sl) * 0.20, MEZZ_Z_MIN + 0.05), Vector3(2.10, 0.05, 0.04), _m_hazard_black, false, false)

	# Mezzanine Deck Glowing Walkway Runner Strips toward West & East Staircases (Y = 1.608)
	InteriorVisualUtils.add_box(mezz, Vector3(0.0, MEZZ_Y + 0.008, 5.55), Vector3(19.20, 0.012, 0.08), _m_led_cyan, false, false)
	InteriorVisualUtils.add_box(mezz, Vector3(-9.60, MEZZ_Y + 0.008, 4.50), Vector3(0.08, 0.012, 2.10), _m_led_emerald, false, false)
	InteriorVisualUtils.add_box(mezz, Vector3(9.60, MEZZ_Y + 0.008, 4.50), Vector3(0.08, 0.012, 2.10), _m_led_emerald, false, false)

	# ------------------------------------------------------------------
	# SLEEK STEEL & TRANSPARENT-GLASS SAFETY BALUSTRADE (Z = +3.46)
	# Leaves West stair opening X[-10.50..-8.70] and East stair opening X[+8.70..+10.50] 100% OPEN!
	# ------------------------------------------------------------------
	var rail_z := MEZZ_Z_MIN + 0.06 # +3.46
	var rail_h := 1.04
	# Center span X in [-8.66 .. +8.66] (width = 17.32m)
	InteriorVisualUtils.add_box(mezz, Vector3(0.0, MEZZ_Y + rail_h, rail_z), Vector3(17.36, 0.055, 0.08), _m_steel_brushed, false, false)
	InteriorVisualUtils.add_box(mezz, Vector3(0.0, MEZZ_Y + 0.06, rail_z), Vector3(17.36, 0.10, 0.07), _m_steel_dark, false, false)
	# Invisible safety guard collider along center balustrade (prevents falling over overlook)
	var guard_body := StaticBody3D.new()
	guard_body.name = "MezzanineGuardCollider"
	guard_body.position = Vector3(0.0, MEZZ_Y + 0.56, rail_z)
	guard_body.collision_layer = 1
	guard_body.collision_mask = 0
	var guard_col := CollisionShape3D.new()
	var guard_shape := BoxShape3D.new()
	guard_shape.size = Vector3(17.36, 1.12, 0.14)
	guard_col.shape = guard_shape
	guard_body.add_child(guard_col)
	mezz.add_child(guard_body)

	# Vertical brushed titanium balusters + 1 continuous sleek transparent glass balustrade panel (no_batch = true, only 1 DC!)
	var post_xs: Array[float] = [-8.66, -6.93, -5.20, -3.46, -1.73, 0.0, 1.73, 3.46, 5.20, 6.93, 8.66]
	for pi: int in range(post_xs.size()):
		var px: float = post_xs[pi]
		InteriorVisualUtils.add_box(mezz, Vector3(px, MEZZ_Y + rail_h * 0.5, rail_z), Vector3(0.055, rail_h, 0.055), _m_steel_brushed, false, false)
	var gp_center := InteriorVisualUtils.add_box(mezz, Vector3(0.0, MEZZ_Y + 0.55, rail_z), Vector3(17.26, 0.86, 0.02), _m_glass_clear, false, false)
	gp_center.set_meta("no_batch", true)

	# Outer wing guard rails between outer edge of stairs (X = +-10.54) and walls (X = +-11.96)
	for side: float in [-1.0, 1.0]:
		var wx := side * 11.25
		InteriorVisualUtils.add_box(mezz, Vector3(wx, MEZZ_Y + rail_h, rail_z), Vector3(1.42, 0.055, 0.08), _m_steel_brushed, true, false)
		InteriorVisualUtils.add_box(mezz, Vector3(side * 10.56, MEZZ_Y + rail_h * 0.5, rail_z), Vector3(0.055, rail_h, 0.055), _m_steel_brushed, false, false)
		var wg := InteriorVisualUtils.add_box(mezz, Vector3(wx, MEZZ_Y + 0.55, rail_z), Vector3(1.32, 0.86, 0.02), _m_glass_clear, false, false)
		wg.set_meta("no_batch", true)

	# ------------------------------------------------------------------
	# CENTRAL COMMANDER OVERLOOK DESK (X = 0.0, Z = +3.96, Y = 1.60)
	# ------------------------------------------------------------------
	var desk := Node3D.new()
	desk.name = "CommanderOverlookDesk"
	desk.position = Vector3(0.0, MEZZ_Y, 3.98)
	mezz.add_child(desk)

	# Main sculpted military command console body (with collider, low profile so view stays open!)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.44, 0.0), Vector3(3.60, 0.88, 0.80), _m_console_body, true, true, "CommanderDeskBody")
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.90, 0.02), Vector3(3.74, 0.06, 0.88), _m_console_top, false, true)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.935, -0.39), Vector3(3.64, 0.03, 0.04), _m_led_cyan, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.10, 0.41), Vector3(3.50, 0.035, 0.04), _m_led_emerald, false, false)

	# Recessed glowing tactical C4ISR tabletop map display + glass cover (no_batch = true)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.945, -0.02), Vector3(1.56, 0.025, 0.56), _m_screen_cyan, false, false)
	var d_glass := InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.968, -0.02), Vector3(1.62, 0.016, 0.60), _m_glass_clear, false, false)
	d_glass.set_meta("no_batch", true)

	# Left & Right compact angled Commander status screens
	for side: float in [-1.0, 1.0]:
		var mon_piv := Node3D.new()
		mon_piv.position = Vector3(side * 1.24, 1.08, -0.14)
		mon_piv.rotation = Vector3(-0.34, side * 0.22, 0.0)
		desk.add_child(mon_piv)
		InteriorVisualUtils.add_box(mon_piv, Vector3.ZERO, Vector3(0.68, 0.34, 0.04), _m_steel_dark, false, false)
		InteriorVisualUtils.add_box(mon_piv, Vector3(0.0, 0.0, 0.026), Vector3(0.62, 0.28, 0.012), _m_screen_emerald if side > 0.0 else _m_screen_cyan, false, false)

	# Priority Red Encrypted HQ Hotline Phone & status keypad on Commander Desk
	InteriorVisualUtils.add_box(desk, Vector3(1.52, 0.98, 0.18), Vector3(0.22, 0.09, 0.24), _m_hotline_red, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(1.52, 1.04, 0.18), Vector3(0.08, 0.045, 0.26), _m_hotline_red, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-1.46, 0.955, 0.18), Vector3(0.36, 0.04, 0.22), _m_steel_dark, false, false)

	# Crisp desk nameplate from signage atlas facing South (+Z) toward Commander
	_add_atlas_quad(Vector3(0.0, MEZZ_Y + 0.62, 4.395), 0.0, Vector2(0.84, 0.32), Rect2i(256, 192, 128, 64))

	# ------------------------------------------------------------------
	# MONUMENTAL 1.2m-THICK RECESSED STEEL BLAST DOOR (South Wall Z = +7.80)
	# ------------------------------------------------------------------
	var bd := Node3D.new()
	bd.name = "SouthSteelBlastDoor"
	bd.position = Vector3(0.0, MEZZ_Y, ROOM_D * 0.5) # (0, 1.60, +8.00)
	mezz.add_child(bd)

	# Heavy 1.2m-deep reinforced armored concrete portal cheeks & header lintel (Z from -1.16 to +0.04 local -> world +6.84..+8.04)
	InteriorVisualUtils.add_box(bd, Vector3(-2.10, 1.65, -0.58), Vector3(0.84, 3.30, 1.20), _m_concrete_rib, true, true, "BlastCheekW")
	InteriorVisualUtils.add_box(bd, Vector3(2.10, 1.65, -0.58), Vector3(0.84, 3.30, 1.20), _m_concrete_rib, true, true, "BlastCheekE")
	InteriorVisualUtils.add_box(bd, Vector3(0.0, 3.36, -0.58), Vector3(5.04, 0.68, 1.20), _m_concrete_rib, false, false)

	# Twin thick armored olive-steel blast door leaves recessed inside the 1.2m portal
	InteriorVisualUtils.add_box(bd, Vector3(-0.82, 1.48, -0.24), Vector3(1.56, 2.94, 0.28), _m_blast_olive, true, true, "BlastLeafW")
	InteriorVisualUtils.add_box(bd, Vector3(0.82, 1.48, -0.24), Vector3(1.56, 2.94, 0.28), _m_blast_olive, true, true, "BlastLeafE")
	# Armored vertical seam ribs & horizontal hydraulic locking bars
	InteriorVisualUtils.add_box(bd, Vector3(0.0, 1.48, -0.39), Vector3(0.14, 2.92, 0.08), _m_steel_dark, false, false)
	for by: float in [0.68, 1.52, 2.36]:
		InteriorVisualUtils.add_box(bd, Vector3(0.0, by, -0.40), Vector3(2.96, 0.10, 0.08), _m_steel_brushed, false, false)
	# Heavy submarine-style manual blast locking handwheel on right leaf
	var wheel := InteriorVisualUtils.add_cyl(bd, Vector3(0.56, 1.48, -0.46), 0.28, 0.28, 0.06, _m_steel_brushed, false, false, 14)
	wheel.rotation.x = PI * 0.5
	InteriorVisualUtils.add_box(bd, Vector3(0.56, 1.48, -0.49), Vector3(0.52, 0.045, 0.04), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(bd, Vector3(0.56, 1.48, -0.49), Vector3(0.045, 0.52, 0.04), _m_hazard_yellow, false, false)

	# Yellow-black industrial hazard chevron bars flanking the blast door jambs & floor threshold
	for side: float in [-1.0, 1.0]:
		for hi: int in range(8):
			var mat_h := _m_hazard_yellow if (hi % 2 == 0) else _m_hazard_black
			InteriorVisualUtils.add_box(bd, Vector3(side * 1.68, 0.20 + float(hi) * 0.36, -1.16), Vector3(0.14, 0.34, 0.06), mat_h, false, false)
	for ti: int in range(10):
		var mat_t := _m_hazard_yellow if (ti % 2 == 0) else _m_hazard_black
		InteriorVisualUtils.add_box(bd, Vector3(-1.44 + float(ti) * 0.32, 0.012, -1.18), Vector3(0.30, 0.016, 0.22), mat_t, false, false)

	# Pulsing pressure seal status beacon above blast door (0 dynamic lights!)
	InteriorVisualUtils.add_cyl(bd, Vector3(0.0, 3.04, -1.18), 0.09, 0.11, 0.14, _m_beacon_status, false, false, 10)
	# Blast Door Caution Header Plaque facing North (-Z, rot_y = PI)
	_add_atlas_quad(Vector3(0.0, MEZZ_Y + 3.38, ROOM_D * 0.5 - 1.19), PI, Vector2(3.10, 0.52), Rect2i(0, 64, 384, 64))

	# Dignified National Flag & East Sea Tactical Chart framed on South Mezzanine walls flanking Blast Door
	InteriorVisualUtils.add_framed_artwork(mezz, Vector3(-5.80, MEZZ_Y + 2.05, ROOM_D * 0.5 - 0.08), PI, Vector2(2.30, 1.45), "vn_flag.png", _m_gold_trim, 0.10)
	InteriorVisualUtils.add_framed_artwork(mezz, Vector3(5.80, MEZZ_Y + 2.05, ROOM_D * 0.5 - 0.08), PI, Vector2(2.50, 1.45), "interiors/military/art_tactical_east_sea_map.png", _m_steel_brushed, 0.12)


# ==============================================================================
# 4. TWO SMOOTH WALKABLE FLANK STAIRCASES (WEST X = -9.60, EAST X = +9.60)
#    Flush Inclined Ramp Collider = 23.96 deg (<= 25 deg), 10 LED-Nosed Treads, ZERO LIP!
# ==============================================================================

func _build_flank_staircases() -> void:
	var stairs_root := Node3D.new()
	stairs_root.name = "MezzanineFlankStaircases"
	add_child(stairs_root)

	var z_top := MEZZ_Z_MIN # +3.40
	var run_len := 3.60
	var z_bot := z_top - run_len # -0.20
	var rise_h := MEZZ_Y # 1.60
	var stair_w := 1.80
	var theta := atan2(rise_h, run_len) # 23.96 deg (0.41822 rad <= 25 deg!)
	var ramp_len := sqrt(run_len * run_len + rise_h * rise_h) # 3.93954m
	var ramp_thick := 0.24
	var mid_y := rise_h * 0.5 # 0.80
	var mid_z := (z_top + z_bot) * 0.5 # +1.60

	# Exact box center so top plane passes through (z_bot, 0.0) and (z_top, 1.60) with ZERO lip!
	var ramp_cy := mid_y - cos(theta) * (ramp_thick * 0.5)
	var ramp_cz := mid_z + sin(theta) * (ramp_thick * 0.5)

	var num_steps := 10
	var step_rise := rise_h / float(num_steps) # 0.16m
	var step_run := run_len / float(num_steps) # 0.36m

	for sx: float in [-9.60, 9.60]:
		var snode := Node3D.new()
		snode.name = "StaircaseWest" if sx < 0.0 else "StaircaseEast"
		stairs_root.add_child(snode)

		# 1. Flush Smooth Inclined Ramp Collider (NO visual mesh on collider; visual treads sit seamlessly on top!)
		var ramp_body := StaticBody3D.new()
		ramp_body.name = "SmoothRampCollider"
		ramp_body.position = Vector3(sx, ramp_cy, ramp_cz)
		ramp_body.rotation.x = -theta
		ramp_body.collision_layer = 1
		ramp_body.collision_mask = 0
		var rcol := CollisionShape3D.new()
		var rshape := BoxShape3D.new()
		rshape.size = Vector3(stair_w, ramp_thick, ramp_len + 0.16)
		rcol.shape = rshape
		ramp_body.add_child(rcol)
		snode.add_child(ramp_body)

		# 2. Structural Sloped Steel Under-Stringers (visual only, flush under treads)
		for side: float in [-1.0, 1.0]:
			var st_x := sx + side * (stair_w * 0.5 + 0.04)
			var stringer := InteriorVisualUtils.add_box(snode, Vector3(st_x, ramp_cy - 0.02, ramp_cz), Vector3(0.08, 0.28, ramp_len + 0.10), _m_steel_dark, false, false)
			stringer.rotation.x = -theta
			# Sloped brushed titanium handrail + transparent glass infill panel (no_batch = true!)
			var hrail := InteriorVisualUtils.add_box(snode, Vector3(st_x, mid_y + 0.96, mid_z), Vector3(0.055, 0.055, ramp_len + 0.10), _m_steel_brushed, false, false)
			hrail.rotation.x = -theta
			var sglass := InteriorVisualUtils.add_box(snode, Vector3(st_x, mid_y + 0.50, mid_z), Vector3(0.02, 0.72, ramp_len - 0.12), _m_glass_clear, false, false)
			sglass.rotation.x = -theta
			sglass.set_meta("no_batch", true)
			# Newel posts at bottom, middle & top
			InteriorVisualUtils.add_box(snode, Vector3(st_x, 0.50, z_bot + 0.04), Vector3(0.06, 1.00, 0.06), _m_steel_brushed, false, false)
			InteriorVisualUtils.add_box(snode, Vector3(st_x, mid_y + 0.50, mid_z), Vector3(0.05, 1.00, 0.05), _m_steel_brushed, false, false)
			InteriorVisualUtils.add_box(snode, Vector3(st_x, rise_h + 0.50, z_top - 0.04), Vector3(0.06, 1.00, 0.06), _m_steel_brushed, false, false)

			# Slim sloped side guard collider so player stays smoothly inside the stair flight
			var rail_body := StaticBody3D.new()
			rail_body.position = Vector3(st_x, mid_y + 0.52, mid_z)
			rail_body.rotation.x = -theta
			rail_body.collision_layer = 1
			rail_body.collision_mask = 0
			var rail_col := CollisionShape3D.new()
			var rail_shape := BoxShape3D.new()
			rail_shape.size = Vector3(0.09, 1.04, ramp_len)
			rail_col.shape = rail_shape
			rail_body.add_child(rail_col)
			snode.add_child(rail_body)

		# 3. 10 Crisp Illuminated Visual Treads (with_collider = false -> zero snagging!)
		for si: int in range(num_steps):
			var tz := z_bot + (float(si) + 0.5) * step_run
			var tread_top_y := (float(si) + 0.55) * step_rise
			var tread_h := minf(tread_top_y, 0.22)
			InteriorVisualUtils.add_box(snode, Vector3(sx, tread_top_y - tread_h * 0.5, tz), Vector3(stair_w, tread_h, step_run + 0.02), _m_floor_mezz, false, false)
			# Glowing cyan safety nosing LED strip on front edge of every step!
			InteriorVisualUtils.add_box(snode, Vector3(sx, tread_top_y + 0.006, tz - step_run * 0.46), Vector3(stair_w - 0.12, 0.016, 0.032), _m_led_cyan, false, false)


# ==============================================================================
# 5. GIANT 3-PANEL CURVED C4ISR VIDEO WALL (NORTH WALL Z ~ -7.28, WINGS +-16 DEG)
#    3 x 512x288 RGBA8 CPU ImageTexture @ 2 Hz (1.77 MB VRAM, 0 SubViewport!)
# ==============================================================================

func _build_curved_c4isr_video_wall() -> void:
	var wall := Node3D.new()
	wall.name = "CurvedC4ISRVideoWall"
	add_child(wall)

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
	_owned_textures.append(_tex_left)
	_owned_textures.append(_tex_center)
	_owned_textures.append(_tex_right)

	_mat_left = _make_live_screen_mat(_tex_left)
	_mat_center = _make_live_screen_mat(_tex_center)
	_mat_right = _make_live_screen_mat(_tex_right)

	# Center Giant Screen (exact 16:9 -> 5.86m x 3.30m @ Z = -7.28, Y = 2.78)
	_mount_curved_panel_bay(wall, "LiveScreenCenterCOP", Vector3(0.0, 2.78, -7.28), 0.0, Vector2(5.86, 3.30), _mat_center, true)

	# Left Wing Panel (+16 deg inward toward room center: X = -5.60, Z = -6.57, Y = 2.68, 5.16m x 2.90m)
	var wing_angle := deg_to_rad(16.0)
	_mount_curved_panel_bay(wall, "LiveScreenLeftLinkT", Vector3(-5.60, 2.68, -6.57), wing_angle, Vector2(5.16, 2.90), _mat_left, false)

	# Right Wing Panel (-16 deg inward toward room center: X = +5.60, Z = -6.57, Y = 2.68, 5.16m x 2.90m)
	_mount_curved_panel_bay(wall, "LiveScreenRightSAMHQ", Vector3(5.60, 2.68, -6.57), -wing_angle, Vector2(5.16, 2.90), _mat_right, false)

	# Vertical brushed steel hinge mullions seamlessly joining Center & Wing panels
	for side: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_box(wall, Vector3(side * 3.06, 2.72, -7.26), Vector3(0.24, 3.68, 0.30), _m_steel_dark, false, false)
		InteriorVisualUtils.add_box(wall, Vector3(side * 3.06, 2.72, -7.10), Vector3(0.04, 3.46, 0.04), _m_led_cyan, false, false)

	# Monumental Overhead Bunker Banner & Vietnam National Emblem crowning Center Video Wall
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 4.86, -7.30), Vector3(7.40, 0.72, 0.24), _m_steel_dark, false, false)
	InteriorVisualUtils.add_box(wall, Vector3(0.0, 4.50, -7.16), Vector3(7.44, 0.04, 0.06), _m_led_cyan, false, false)
	_add_atlas_quad(Vector3(0.0, 4.86, -7.17), 0.0, Vector2(5.70, 0.64), Rect2i(0, 0, 512, 64))
	InteriorVisualUtils.add_framed_artwork(wall, Vector3(-3.36, 4.86, -7.18), 0.0, Vector2(0.56, 0.56), "national_emblem.png", _m_gold_trim, 0.14)
	InteriorVisualUtils.add_framed_artwork(wall, Vector3(3.36, 4.86, -7.18), 0.0, Vector2(0.56, 0.56), "national_emblem.png", _m_gold_trim, 0.14)


func _mount_curved_panel_bay(
	parent: Node3D,
	screen_name: String,
	center_pos: Vector3,
	rot_y: float,
	screen_sz: Vector2,
	mat: StandardMaterial3D,
	is_center: bool
) -> void:
	var bay := Node3D.new()
	bay.name = screen_name + "_Bay"
	bay.position = Vector3(center_pos.x, 0.0, center_pos.z)
	bay.rotation.y = rot_y
	parent.add_child(bay)

	var sy := center_pos.y
	# Heavy matte-black steel monitor chassis backing & top/bottom trim bars
	InteriorVisualUtils.add_box(bay, Vector3(0.0, sy, -0.14), Vector3(screen_sz.x + 0.28, screen_sz.y + 0.26, 0.22), _m_steel_dark, false, false)
	InteriorVisualUtils.add_box(bay, Vector3(0.0, sy + screen_sz.y * 0.5 + 0.10, -0.02), Vector3(screen_sz.x + 0.24, 0.04, 0.06), _m_led_emerald if is_center else _m_led_cyan, false, false)
	# Heavy low equipment credenza plinth underneath video wall (with collider)
	InteriorVisualUtils.add_box(bay, Vector3(0.0, 0.44, 0.16), Vector3(screen_sz.x + 0.16, 0.88, 0.72), _m_console_body, true, false, screen_name + "_Plinth")
	InteriorVisualUtils.add_box(bay, Vector3(0.0, 0.89, 0.16), Vector3(screen_sz.x + 0.20, 0.04, 0.76), _m_steel_brushed, false, false)

	# Live CPU ImageTexture screen quad (no_batch = true, cast_shadow = OFF!)
	var qm := QuadMesh.new()
	qm.size = screen_sz
	qm.material = mat
	var mi := MeshInstance3D.new()
	mi.name = screen_name
	mi.mesh = qm
	mi.position = Vector3(0.0, sy, 0.005)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	bay.add_child(mi)


func _make_live_screen_mat(tex: ImageTexture) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.96, 0.98, 1.0)
	m.albedo_texture = tex
	m.roughness = 0.22
	m.metallic_specular = 0.20
	m.emission_enabled = true
	m.emission_texture = tex
	m.emission_energy_multiplier = 0.96
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	return _track_mat(m)


# ==============================================================================
# 6. SIX SPECIALIST OPS CONSOLES (2 CURVED ROWS IN SUNKEN OPS PIT)
# ==============================================================================

func _build_six_specialist_consoles() -> void:
	var ops_root := Node3D.new()
	ops_root.name = "SpecialistOpsConsoles"
	add_child(ops_root)

	for ci: int in range(CONSOLE_DEFS.size()):
		var cfg: Array = CONSOLE_DEFS[ci]
		var slot_name: String = str(cfg[0])
		var plate_idx: int = int(cfg[1])
		var desk_pos: Vector3 = cfg[2] as Vector3
		var rot_y: float = float(cfg[3])
		var accent_idx: int = int(cfg[4])
		_build_single_specialist_console(ops_root, slot_name, plate_idx, desk_pos, rot_y, accent_idx)


func _build_single_specialist_console(
	parent: Node3D,
	slot_name: String,
	plate_idx: int,
	desk_pos: Vector3,
	rot_y: float,
	accent_idx: int
) -> void:
	var cnode := Node3D.new()
	cnode.name = "Console_" + slot_name
	cnode.position = desk_pos
	cnode.rotation.y = rot_y
	parent.add_child(cnode)

	var scr_mat := _m_screen_cyan if accent_idx == 0 else (_m_screen_emerald if accent_idx == 1 else _m_screen_amber)
	var led_mat := _m_led_cyan if accent_idx == 0 else (_m_led_emerald if accent_idx == 1 else _m_server_led_c)

	# Armored naval-steel desk structure (width 2.48m, depth 0.88m, top Y = 0.78m, with collider!)
	InteriorVisualUtils.add_box(cnode, Vector3(0.0, 0.38, -0.04), Vector3(2.44, 0.76, 0.82), _m_console_body, true, true, "DeskCollider_" + slot_name)
	InteriorVisualUtils.add_box(cnode, Vector3(0.0, 0.77, 0.0), Vector3(2.54, 0.05, 0.90), _m_console_top, false, true)
	# Under-desk cyan/emerald accent LED bar on front modesty panel facing North (-Z)
	InteriorVisualUtils.add_box(cnode, Vector3(0.0, 0.66, -0.46), Vector3(2.36, 0.03, 0.03), led_mat, false, false)

	# Raised rear monitor riser deck (Y = 0.79..0.90)
	InteriorVisualUtils.add_box(cnode, Vector3(0.0, 0.84, -0.26), Vector3(2.34, 0.10, 0.30), _m_steel_dark, false, false)

	# Dual angled glowing tactical monitors (left & right angled inward toward operator!)
	for side: float in [-1.0, 1.0]:
		var mx := side * 0.56
		# Monitor stand neck
		InteriorVisualUtils.add_box(cnode, Vector3(mx, 0.96, -0.28), Vector3(0.07, 0.18, 0.06), _m_steel_brushed, false, false)
		# Monitor pivot for exact bezel/screen normal clearance (0 z-fighting!)
		var mpiv := Node3D.new()
		mpiv.position = Vector3(mx, 1.12, -0.24)
		mpiv.rotation = Vector3(-0.10, -side * 0.18, 0.0)
		cnode.add_child(mpiv)
		InteriorVisualUtils.add_box(mpiv, Vector3.ZERO, Vector3(0.76, 0.42, 0.045), _m_steel_dark, false, true)
		InteriorVisualUtils.add_box(mpiv, Vector3(0.0, 0.0, 0.029), Vector3(0.70, 0.36, 0.012), scr_mat, false, false)

	# Mechanical backlit keyboard, tactical trackball & red/green button deck
	InteriorVisualUtils.add_box(cnode, Vector3(-0.08, 0.81, 0.16), Vector3(0.56, 0.03, 0.20), _m_steel_dark, false, false)
	InteriorVisualUtils.add_box(cnode, Vector3(-0.08, 0.828, 0.16), Vector3(0.50, 0.008, 0.14), led_mat, false, false)
	InteriorVisualUtils.add_box(cnode, Vector3(0.36, 0.815, 0.16), Vector3(0.16, 0.035, 0.18), _m_steel_dark, false, false)
	InteriorVisualUtils.add_cyl(cnode, Vector3(0.36, 0.84, 0.16), 0.032, 0.036, 0.035, _m_steel_brushed, false, false, 8)
	# Military Comms Headset on right desk stand
	InteriorVisualUtils.add_cyl(cnode, Vector3(0.96, 0.89, 0.06), 0.02, 0.05, 0.20, _m_steel_brushed, false, false, 8)
	InteriorVisualUtils.add_box(cnode, Vector3(0.96, 1.00, 0.06), Vector3(0.16, 0.035, 0.04), _m_steel_dark, false, false)
	InteriorVisualUtils.add_cyl(cnode, Vector3(0.88, 0.94, 0.06), 0.045, 0.045, 0.04, _m_leather_dark, false, false, 8)
	InteriorVisualUtils.add_cyl(cnode, Vector3(1.04, 0.94, 0.06), 0.045, 0.045, 0.04, _m_leather_dark, false, false, 8)

	# Ergonomic Swivel Chair at local (0, 0, +0.78) - NO collider so seated NPC never jitters!
	var ch_z := 0.78
	InteriorVisualUtils.add_cyl(cnode, Vector3(0.0, 0.05, ch_z), 0.28, 0.30, 0.06, _m_steel_dark, false, false, 10)
	InteriorVisualUtils.add_cyl(cnode, Vector3(0.0, 0.26, ch_z), 0.04, 0.045, 0.38, _m_steel_brushed, false, false, 8)
	InteriorVisualUtils.add_box(cnode, Vector3(0.0, 0.46, ch_z), Vector3(0.50, 0.07, 0.48), _m_leather_dark, false, true)
	InteriorVisualUtils.add_box(cnode, Vector3(0.0, 0.76, ch_z + 0.22), Vector3(0.46, 0.54, 0.07), _m_leather_dark, false, true)
	for side: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_box(cnode, Vector3(side * 0.26, 0.62, ch_z), Vector3(0.045, 0.04, 0.36), _m_steel_dark, false, false)

	# Desk Plate from shared signage atlas (mounted on North-facing console front & rear riser strip!)
	var u_col := plate_idx % 4
	var u_row := 2 + int(plate_idx / 4)
	var uv_px := Rect2i(u_col * 128, u_row * 64, 128, 64)
	var plate_world_front := desk_pos + Basis(Vector3.UP, rot_y) * Vector3(0.0, 0.46, -0.465)
	_add_atlas_quad(plate_world_front, rot_y + PI, Vector2(0.74, 0.28), uv_px)
	var plate_world_back := desk_pos + Basis(Vector3.UP, rot_y) * Vector3(0.0, 1.02, -0.09)
	_add_atlas_quad(plate_world_back, rot_y, Vector2(0.52, 0.20), uv_px, -0.20)


# ==============================================================================
# 7. WEST & EAST ENCRYPTED SERVER ALCOVES & AUXILIARY EMERGENCY BLAST ESCAPE HATCH
# ==============================================================================

func _build_server_alcoves_and_emergency_hatch() -> void:
	var srv := Node3D.new()
	srv.name = "ServerAlcovesAndEscapeHatch"
	add_child(srv)

	# West Encrypted C4ISR Server Alcove (3 tall racks along X = -11.35, Z = -5.20, -3.70, -2.20)
	for idx: int in range(3):
		var rz := -5.20 + float(idx) * 1.48
		_build_server_rack(srv, Vector3(-11.35, 0.0, rz), PI * 0.5, idx)
	InteriorVisualUtils.add_box(srv, Vector3(-11.93, 2.74, -3.72), Vector3(0.08, 0.54, 1.52), _m_steel_dark, false, false)
	_add_atlas_quad(Vector3(-11.88, 2.74, -3.72), PI * 0.5, Vector2(1.45, 0.48), Rect2i(384, 192, 128, 64))

	# East Encrypted Relay Server Alcove (2 tall racks along X = +11.35, Z = -5.20, -3.70)
	for idx2: int in range(2):
		var rz2 := -5.20 + float(idx2) * 1.48
		_build_server_rack(srv, Vector3(11.35, 0.0, rz2), -PI * 0.5, idx2 + 3)

	# Overhead Armored Yellow Fiber-Optic Cable Trays connecting Server Alcoves to Video Wall & Ducts
	for side: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_box(srv, Vector3(side * 11.20, 2.55, -3.90), Vector3(0.32, 0.12, 4.40), _m_cable_yellow, false, false)
		InteriorVisualUtils.add_box(srv, Vector3(side * 11.20, 3.65, -5.80), Vector3(0.18, 2.20, 0.28), _m_cable_yellow, false, false)
		InteriorVisualUtils.add_box(srv, Vector3(side * 8.40, 4.72, -5.80), Vector3(5.60, 0.14, 0.28), _m_cable_yellow, false, false)

	# ------------------------------------------------------------------
	# EAST WALL AUXILIARY EMERGENCY BLAST ESCAPE HATCH + GLOWING GREEN EXIT SIGN
	# Placed at X = +11.82, Z = -1.55 (clearly visible from Sunken Pit & East Stairs!)
	# ------------------------------------------------------------------
	var hatch := Node3D.new()
	hatch.name = "EmergencyEscapeHatch"
	hatch.position = Vector3(ROOM_W * 0.5 - 0.16, 0.0, -1.55)
	hatch.rotation.y = -PI * 0.5
	srv.add_child(hatch)

	# Reinforced steel hatch coaming frame & armored blast escape door leaf
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 1.16, -0.02), Vector3(1.56, 2.32, 0.24), _m_steel_dark, true, false, "EscapeHatchFrame")
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 1.12, 0.08), Vector3(1.22, 2.02, 0.12), _m_blast_olive, false, false)
	# Hazard stripes along left & right edges of escape hatch
	for side: float in [-1.0, 1.0]:
		for hi: int in range(6):
			var hm := _m_hazard_yellow if (hi % 2 == 0) else _m_hazard_black
			InteriorVisualUtils.add_box(hatch, Vector3(side * 0.70, 0.22 + float(hi) * 0.36, 0.12), Vector3(0.10, 0.34, 0.04), hm, false, false)
	# Central submarine-style quick-release wheel
	var hwheel := InteriorVisualUtils.add_cyl(hatch, Vector3(0.0, 1.12, 0.20), 0.24, 0.24, 0.05, _m_steel_brushed, false, false, 12)
	hwheel.rotation.x = PI * 0.5
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 1.12, 0.23), Vector3(0.44, 0.04, 0.03), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 1.12, 0.23), Vector3(0.04, 0.44, 0.03), _m_hazard_yellow, false, false)

	# Glowing Green Illuminated EXIT Sign Box directly above Escape Hatch (0 dynamic lights!)
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 2.58, 0.08), Vector3(0.98, 0.42, 0.14), _m_steel_dark, false, false)
	InteriorVisualUtils.add_box(hatch, Vector3(0.0, 2.35, 0.10), Vector3(0.92, 0.04, 0.05), _m_exit_glow, false, false)
	_add_atlas_quad(Vector3(ROOM_W * 0.5 - 0.322, 2.58, -1.55), -PI * 0.5, Vector2(0.88, 0.34), Rect2i(384, 64, 128, 64))


func _build_server_rack(parent: Node3D, pos: Vector3, rot_y: float, seed_idx: int) -> void:
	var rack := Node3D.new()
	rack.position = pos
	rack.rotation.y = rot_y
	parent.add_child(rack)

	# Tall 2.28m matte-black C4ISR server cabinet (with collider)
	InteriorVisualUtils.add_box(rack, Vector3(0.0, 1.14, 0.0), Vector3(1.06, 2.28, 0.86), _m_steel_dark, true, false)
	InteriorVisualUtils.add_box(rack, Vector3(0.0, 1.14, 0.435), Vector3(0.94, 2.12, 0.03), _m_hazard_black, false, false)

	# 7 Server Blade Units with blinking emerald/cyan/amber status LED bars (0 dynamic lights!)
	for bi: int in range(7):
		var by := 0.28 + float(bi) * 0.28
		InteriorVisualUtils.add_box(rack, Vector3(0.0, by, 0.455), Vector3(0.84, 0.18, 0.025), _m_console_body, false, false)
		var lmat: StandardMaterial3D = _m_server_led_a
		var mod_v := (bi + seed_idx) % 3
		if mod_v == 1:
			lmat = _m_server_led_b
		elif mod_v == 2:
			lmat = _m_server_led_c
		InteriorVisualUtils.add_box(rack, Vector3(-0.24, by + 0.03, 0.472), Vector3(0.28, 0.028, 0.015), lmat, false, false)
		InteriorVisualUtils.add_box(rack, Vector3(0.24, by - 0.02, 0.472), Vector3(0.20, 0.024, 0.015), _m_server_led_a if mod_v != 0 else _m_server_led_b, false, false)


# ==============================================================================
# 8. MANDATORY 6 NPC ACTIVITY SLOTS & 5 [E] INTERACTABLE STATIONS
# ==============================================================================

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


func _register_slots_and_interactables() -> void:
	# 6 Mandatory Seated Specialist NPC ActivitySlots (exact schema matching HQCommandInterior / AirTerminalInterior)
	for ci: int in range(CONSOLE_DEFS.size()):
		var cfg: Array = CONSOLE_DEFS[ci]
		var slot_name: String = str(cfg[0])
		var desk_pos: Vector3 = cfg[2] as Vector3
		var rot_y: float = float(cfg[3])
		var chair_pos := desk_pos + Basis(Vector3.UP, rot_y) * Vector3(0.0, 0.0, 0.78)
		_register_slot(slot_name, "type_console", chair_pos, rot_y, 0.48)

	# 5 Mandatory [E] Interactable Stations
	# Note: Mezzanine anchors use Y = 2.65 (abs(1.60 - 2.65) = 1.05 <= 2.5 on Mezzanine;
	# abs(0.0 - 2.65) = 2.65 > 2.5 in Sunken Pit -> ZERO cross-tier prompt bleed!)
	_register_interactable(
		"aewc_scramble_console",
		"[E] Điều Lệnh C-295 AEW&C (8904) / Quét ADIZ",
		Vector3(-4.40, 0.95, -2.30),
		2.55
	)
	_register_interactable(
		"aewc_push_hq_console",
		"[E] Phân Loại IFF & Đẩy Gói Tin Về Sở Chỉ Huy (HQ)",
		Vector3(0.0, 2.65, 4.10),
		2.45
	)
	_register_interactable(
		"aewc_sam_handoff_console",
		"[E] Chuyển Giao Tham Số Cho S-400 / Bastion-P",
		Vector3(-4.60, 0.95, 1.05),
		2.55
	)
	_register_interactable(
		"aewc_atc_airspace_console",
		"[E] Hiệp Đồng ATC (Xác Minh Dân Sự / Đóng-Mở Không Phận)",
		Vector3(0.0, 0.95, 0.65),
		2.55
	)
	_register_interactable(
		"exit_to_island",
		"[E] Mở Cửa Thép Blast Door Ra Ngoài Đảo",
		Vector3(0.0, 2.65, 7.50),
		1.95
	)


# ==============================================================================
# 9. LIVE 3-PANEL C4ISR CPU SCREEN TEMPLATES & 2 Hz REFRESH (0 SubViewport!)
# ==============================================================================

func _build_left_screen_template() -> Image:
	var img := Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.06, 0.11, 1.0))

	# Subtle technical grid
	var c_grid := Color(0.05, 0.16, 0.24, 1.0)
	for gx: int in range(32, SCREEN_W, 48):
		img.fill_rect(Rect2i(gx, 36, 1, SCREEN_H - 64), c_grid)
	for gy: int in range(56, SCREEN_H - 28, 36):
		img.fill_rect(Rect2i(8, gy, SCREEN_W - 16, 1), c_grid)

	# Header bar
	img.fill_rect(Rect2i(0, 0, SCREEN_W, 34), Color(0.04, 0.16, 0.28, 1.0))
	img.fill_rect(Rect2i(0, 34, SCREEN_W, 2), Color(0.18, 0.84, 1.0, 1.0))
	_draw_text_5x7(img, "LINK-T: C-295 AEW&C 8904 & UAV-01", 12, 12, 1, Color(0.56, 0.96, 1.0, 1.0))

	# EL/W-2090 Rotodome Mini Sweep Gauge frame on upper-right (cx = 420, cy = 108, r = 46)
	var gcx := 420
	var gcy := 108
	_draw_circle_outline(img, gcx, gcy, 46, Color(0.14, 0.56, 0.72, 1.0))
	_draw_circle_outline(img, gcx, gcy, 30, Color(0.08, 0.34, 0.46, 1.0))
	_draw_circle_outline(img, gcx, gcy, 14, Color(0.08, 0.34, 0.46, 1.0))
	img.fill_rect(Rect2i(gcx - 48, gcy, 96, 1), Color(0.08, 0.34, 0.46, 1.0))
	img.fill_rect(Rect2i(gcx, gcy - 48, 1, 96), Color(0.08, 0.34, 0.46, 1.0))
	_draw_text_5x7(img, "EL/W-2090", 390, 44, 1, Color(0.46, 0.88, 0.98, 1.0))

	# Section divider separating AEW&C 8904 (top) and UAV-01 (bottom)
	img.fill_rect(Rect2i(10, 178, SCREEN_W - 20, 2), Color(0.14, 0.52, 0.72, 1.0))
	_draw_text_5x7(img, "TRINH SÁT KHÔNG NGƯỜI LÁI: UAV-01", 14, 188, 1, Color(0.44, 0.96, 0.74, 1.0))

	# Footer bar & border
	img.fill_rect(Rect2i(0, SCREEN_H - 26, SCREEN_W, 26), Color(0.03, 0.11, 0.19, 1.0))
	_draw_rect_outline(img, 2, 2, SCREEN_W - 4, SCREEN_H - 4, Color(0.16, 0.68, 0.90, 1.0))
	return img


func _build_center_screen_template() -> Image:
	var img := Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.015, 0.065, 0.075, 1.0))

	var cx := 256
	var cy := 150
	var c_ring := Color(0.07, 0.34, 0.28, 1.0)
	for r: int in [30, 60, 90, 114]:
		_draw_circle_outline(img, cx, cy, r, c_ring)
	img.fill_rect(Rect2i(cx - 122, cy, 244, 1), c_ring)
	img.fill_rect(Rect2i(cx, cy - 114, 1, 228), c_ring)

	# Azimuth ticks
	_draw_text_5x7(img, "000", cx - 8, 38, 1, Color(0.28, 0.72, 0.58, 1.0))
	_draw_text_5x7(img, "090", cx + 118, cy - 3, 1, Color(0.28, 0.72, 0.58, 1.0))
	_draw_text_5x7(img, "270", cx - 138, cy - 3, 1, Color(0.28, 0.72, 0.58, 1.0))

	# Truong Sa Lon island silhouette + Runway 09/27 bright strip
	_draw_filled_circle(img, cx, cy, 11, Color(0.12, 0.44, 0.24, 1.0))
	_draw_circle_outline(img, cx, cy, 13, Color(0.24, 0.78, 0.54, 1.0))
	img.fill_rect(Rect2i(cx - 14, cy - 6, 28, 3), Color(0.94, 0.94, 0.78, 1.0))

	# S-400 NW, S-400 NE & Bastion-P SE fixed defense nodes + engagement envelopes
	_draw_cop_site_marker(img, cx - 20, cy - 12, Color(1.0, 0.46, 0.24, 1.0), 42)
	_draw_cop_site_marker(img, cx + 20, cy - 12, Color(1.0, 0.46, 0.24, 1.0), 42)
	_draw_cop_site_marker(img, cx + 16, cy + 10, Color(1.0, 0.72, 0.20, 1.0), 34)

	# Reference offshore markers: Song Tu Tay NW & DK1/15 SE
	_draw_filled_circle(img, 178, 72, 4, Color(0.18, 0.56, 0.34, 1.0))
	_draw_text_5x7(img, "SONG TỬ TÂY", 104, 68, 1, Color(0.56, 0.84, 0.74, 1.0))
	img.fill_rect(Rect2i(392, 224, 8, 8), Color(1.0, 0.78, 0.22, 1.0))
	_draw_text_5x7(img, "DK1/15", 404, 224, 1, Color(1.0, 0.84, 0.36, 1.0))

	# Header & footer
	img.fill_rect(Rect2i(0, 0, SCREEN_W, 34), Color(0.03, 0.16, 0.16, 1.0))
	img.fill_rect(Rect2i(0, 34, SCREEN_W, 2), Color(0.20, 0.96, 0.66, 1.0))
	_draw_text_5x7(img, "BẢN ĐỒ KHÔNG - BIỂN TỔNG HỢP (LIVE COP)", 12, 12, 1, Color(0.46, 1.0, 0.78, 1.0))
	img.fill_rect(Rect2i(0, SCREEN_H - 26, SCREEN_W, 26), Color(0.02, 0.11, 0.13, 1.0))
	_draw_rect_outline(img, 2, 2, SCREEN_W - 4, SCREEN_H - 4, Color(0.18, 0.86, 0.62, 1.0))
	return img


func _build_right_screen_template() -> Image:
	var img := Image.create(SCREEN_W, SCREEN_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.025, 0.06, 0.11, 1.0))

	# Header bar (crimson-navy Air Defense Fire & HQ Relay)
	img.fill_rect(Rect2i(0, 0, SCREEN_W, 34), Color(0.36, 0.09, 0.12, 1.0))
	img.fill_rect(Rect2i(0, 34, SCREEN_W, 2), Color(0.96, 0.76, 0.22, 1.0))
	_draw_text_5x7(img, "HỎA LỰC PHÒNG KHÔNG & KÊNH SỞ CHỈ HUY (HQ)", 12, 12, 1, Color(1.0, 0.92, 0.58, 1.0))

	# Section dividers: SAM sites (40..146), ATC 09/27 (148..208), HQ Relay (210..286)
	img.fill_rect(Rect2i(10, 146, SCREEN_W - 20, 2), Color(0.22, 0.44, 0.62, 1.0))
	img.fill_rect(Rect2i(10, 208, SCREEN_W - 20, 2), Color(0.22, 0.44, 0.62, 1.0))

	_draw_text_5x7(img, "HIỆP ĐỒNG KHÔNG LƯU ATC 09/27", 14, 154, 1, Color(0.48, 0.94, 1.0, 1.0))
	_draw_text_5x7(img, "KÊNH TRUYỀN DỮ LIỆU VỀ SỞ CHỈ HUY (HQ)", 14, 215, 1, Color(1.0, 0.86, 0.36, 1.0))

	_draw_rect_outline(img, 2, 2, SCREEN_W - 4, SCREEN_H - 4, Color(0.76, 0.56, 0.20, 1.0))
	return img


func _draw_cop_site_marker(img: Image, px: int, py: int, col: Color, ring_r: int) -> void:
	img.fill_rect(Rect2i(px - 2, py - 2, 5, 5), col)
	_draw_circle_outline(img, px, py, ring_r, Color(col.r * 0.35, col.g * 0.35, col.b * 0.35, 1.0))


func _world_to_cop_px(wx: float, wz: float) -> Vector2i:
	# Maps Truong Sa (0, -240) -> (256, 152); 3500m Northern ADIZ -> y=50 (cleanly below "000" & top badges!)
	var px := 256.0 + wx * 0.044
	var py := 152.0 + (wz + 240.0) * 0.029
	return Vector2i(clampi(roundi(px), 24, SCREEN_W - 28), clampi(roundi(py), 50, SCREEN_H - 36))


func _refresh_live_c4isr_screens() -> void:
	if _img_left == null or _img_center == null or _img_right == null:
		return
	_resolve_live_world_refs()

	var clock_str := _get_clock_str()
	var day_num := int(_game_state.get("day_count")) if _game_state != null else 1
	var wave_m := float(_game_state.get("wave_height")) if _game_state != null else 0.62
	var weather_vi := str(_game_state.call("get_weather_label_vi")) if (_game_state != null and _game_state.has_method("get_weather_label_vi")) else "Biển lặng"
	var long_scan := (_game_state != null and float(_game_state.get("radar_long_scan_timer")) > 0.0)

	var aewc := _get_aewc_telemetry()
	var uav := _get_uav_telemetry()
	var fleet := _get_fleet_snapshot()
	var def_snap := _get_defense_snapshot()
	var c4_snap: Dictionary = {}
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("get_c4isr_snapshot"):
		var raw_c4: Variant = _c4isr_net_ref.call("get_c4isr_snapshot")
		if raw_c4 is Dictionary:
			c4_snap = raw_c4 as Dictionary
	var c4_pkt: Dictionary = c4_snap.get("latest_hq_packet", {}) as Dictionary if c4_snap.get("latest_hq_packet") is Dictionary else {}
	var c4_def: Dictionary = c4_snap.get("defense_status", {}) as Dictionary if c4_snap.get("defense_status") is Dictionary else {}
	if not c4_snap.is_empty():
		_hq_packets_sent = int(c4_snap.get("hq_packets_sent", _hq_packets_sent))
		var net_pid := str(c4_pkt.get("packet_id", ""))
		if not net_pid.is_empty():
			_last_packet_id = net_pid
			_last_hq_sync_time = str(c4_pkt.get("time_str", _last_hq_sync_time))
		var net_ho := int(c4_def.get("sam_handoff_count", 0))
		if net_ho > _sam_handoff_count:
			_sam_handoff_count = net_ho
			_last_sam_handoff_time = str(c4_def.get("last_sam_handoff_time", _last_sam_handoff_time))

	var mode_short := _get_atc_mode_short()
	var rwy_status := _get_atc_rwy_status()
	var w_dir := _get_atc_wind_dir()
	var w_kmh := _get_atc_wind_kmh()
	var qnh := _get_atc_qnh()

	# ------------------------------------------------------------------
	# 1. LEFT PANEL: LINK-T: C-295 AEW&C 8904 & UAV-01
	# ------------------------------------------------------------------
	_img_left.blit_rect(_bg_left, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)

	var aewc_on_st := bool(aewc.get("on_station", false))
	var aewc_alt := roundi(float(aewc.get("alt_m", 0.0)))
	var aewc_kmh := 0
	if aewc.has("speed_kmh"):
		aewc_kmh = roundi(float(aewc.get("speed_kmh", 0.0)))
	elif _aewc_ref != null and is_instance_valid(_aewc_ref) and _aewc_ref.has_method("get_airspeed_kmh"):
		aewc_kmh = roundi(float(_aewc_ref.call("get_airspeed_kmh")))
	elif _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_fleet_count") and _atc_ref.has_method("get_fleet_record_at"):
		var fcnt := int(_atc_ref.call("get_fleet_count"))
		for fi_w: int in range(fcnt):
			var f_rec_v: Variant = _atc_ref.call("get_fleet_record_at", fi_w)
			if f_rec_v is Dictionary and str((f_rec_v as Dictionary).get("id", "")) == "c295_aewc":
				aewc_kmh = roundi(float((f_rec_v as Dictionary).get("speed_kmh", 0.0)))
				break
	var aewc_scan := roundi(float(aewc.get("scan_radius_m", 4500.0)))
	var aewc_sweep := float(aewc.get("sweep_deg", 0.0))
	var aewc_phase := str(aewc.get("phase_vi", "Trực chiến Nhà vòm S2"))
	var aewc_link := str(aewc.get("datalink_status", "STANDBY"))

	# Top-right LINK-T status badge
	var badge_bg := Color(0.08, 0.44, 0.24, 1.0) if aewc_on_st else (Color(0.46, 0.30, 0.06, 1.0) if aewc_alt > 3 else Color(0.16, 0.24, 0.34, 1.0))
	var badge_fg := Color(0.42, 1.0, 0.66, 1.0) if aewc_on_st else (Color(1.0, 0.86, 0.36, 1.0) if aewc_alt > 3 else Color(0.76, 0.86, 0.94, 1.0))
	var badge_txt := "LINK-T ACTIVE" if aewc_on_st else ("QRA AIRBORNE" if aewc_alt > 3 else "LINK-T STANDBY")
	_img_left.fill_rect(Rect2i(368, 6, 134, 22), badge_bg)
	_draw_text_5x7_centered(_img_left, badge_txt, 435, 13, 1, badge_fg)

	# AEW&C Live Telemetry text block (left side)
	_draw_text_5x7(_img_left, "C-295 AEW&C 8904 · " + aewc_link, 14, 46, 1, Color(0.44, 0.96, 1.0, 1.0))
	_draw_text_5x7(_img_left, "PHA: " + aewc_phase.left(34), 14, 66, 1, Color(0.92, 0.96, 1.0, 1.0))
	_draw_text_5x7(_img_left, "ĐỘ CAO: %dM / 260M | TỐC ĐỘ: %d KM/H" % [aewc_alt, aewc_kmh], 14, 86, 1, Color(0.76, 0.96, 0.88, 1.0))
	_draw_text_5x7(_img_left, "QUỸ ĐẠO: R=1450M | QUÉT: %dM" % aewc_scan, 14, 106, 1, Color(0.68, 0.92, 1.0, 1.0))

	# Signal strength segmented bar (live oscillation around 96% active / 78% climb / 42% ground standby)
	var sig_pct := (95 + (_pulse_tick % 5)) if aewc_on_st else ((74 + (_pulse_tick % 8)) if aewc_alt > 3 else (40 + (_pulse_tick % 4)))
	_draw_text_5x7(_img_left, "TÍN HIỆU LINK-T: %d%% | MÃ HÓA AES" % sig_pct, 14, 128, 1, Color(0.94, 0.92, 0.62, 1.0))
	var filled_segs := clampi(roundi(float(sig_pct) / 5.0), 1, 20)
	for si: int in range(20):
		var sc := Color(0.18, 0.94, 0.62, 1.0) if (si < filled_segs and aewc_on_st) else (Color(0.20, 0.82, 0.98, 1.0) if si < filled_segs else Color(0.08, 0.18, 0.26, 1.0))
		_img_left.fill_rect(Rect2i(14 + si * 15, 144, 11, 14), sc)
	if long_scan:
		_draw_text_5x7(_img_left, "CHẾ ĐỘ QUÉT CƯỜNG ĐỘ CAO (60S)", 14, 164, 1, Color(1.0, 0.86, 0.28, 1.0))
	else:
		_draw_text_5x7(_img_left, "LỆNH GẦN NHẤT: " + _last_aewc_cmd_time + " | TRỰC 08H / 15H", 14, 164, 1, Color(0.60, 0.82, 0.92, 1.0))

	# Live EL/W-2090 Rotodome Sweep Gauge needle (cx = 420, cy = 108)
	var gcx := 420
	var gcy := 108
	var srad := deg_to_rad(aewc_sweep) if (aewc_on_st or aewc_alt > 3) else _radar_sweep_rad
	for ti: int in range(4):
		var ang := srad - float(ti) * 0.12
		var gx := gcx + roundi(cos(ang) * 43.0)
		var gy := gcy + roundi(sin(ang) * 43.0)
		var gc := Color(0.32, 1.0, 0.86, 1.0) if ti == 0 else Color(0.10, 0.56 - float(ti) * 0.10, 0.62, 1.0)
		_draw_line(_img_left, gcx, gcy, gx, gy, gc)
	_draw_filled_circle(_img_left, gcx, gcy, 3, Color(0.38, 1.0, 0.88, 1.0))
	_draw_text_5x7_centered(_img_left, "QUÉT %03d°" % (roundi(rad_to_deg(srad)) % 360), gcx, 162, 1, Color(0.46, 0.96, 1.0, 1.0))

	# Lower section: UAV-01 Live Telemetry
	var uav_act := bool(uav.get("active", false))
	var uav_mode := str(uav.get("mode", "STANDBY"))
	var uav_alt := roundi(float(uav.get("altitude_m", 0.0)))
	var uav_spd := roundi(float(uav.get("speed_kmh", 0.0)))
	var uav_pos: Vector3 = uav.get("pos", Vector3(-116.0, 2.52, -274.5)) as Vector3
	var u_bg := Color(0.08, 0.42, 0.22, 1.0) if uav_act else Color(0.16, 0.22, 0.30, 1.0)
	var u_fg := Color(0.44, 1.0, 0.64, 1.0) if uav_act else Color(0.74, 0.84, 0.92, 1.0)
	_img_left.fill_rect(Rect2i(412, 184, 86, 18), u_bg)
	_draw_text_5x7_centered(_img_left, "UAV LIVE" if uav_act else "STANDBY", 455, 189, 1, u_fg)

	_draw_text_5x7(_img_left, "CHẾ ĐỘ: %s | ĐỘ CAO: %dM | TỐC ĐỘ: %d KM/H" % [uav_mode, uav_alt, uav_spd], 14, 210, 1, Color(0.88, 0.96, 1.0, 1.0))
	var uav_tags := int(c4_snap.get("uav_tags_count", 0))
	_draw_text_5x7(_img_left, "TỌA ĐỘ: X=%d Z=%d | EO/IR TAG: %d | %s" % [roundi(uav_pos.x), roundi(uav_pos.z), uav_tags, "LIVE" if uav_act else "CHỜ"], 14, 230, 1, Color(0.68, 0.94, 0.86, 1.0))

	# Footer bar
	var adv_rng := float(c4_snap.get("sensor_range_m", 2250.0)) / 1000.0
	_draw_text_5x7(_img_left, "GIỜ %s | NGÀY %d | TẦM QUÉT: %.1fKM (%s)" % [clock_str, day_num, adv_rng, "2X AEW&C" if aewc_on_st else "RADAR ĐẢO"], 14, SCREEN_H - 17, 1, Color(0.68, 0.92, 1.0, 1.0))
	_tex_left.update(_img_left)

	# ------------------------------------------------------------------
	# 2. CENTER PANEL: BẢN ĐỒ KHÔNG - BIỂN TỔNG HỢP (LIVE COP)
	# ------------------------------------------------------------------
	_img_center.blit_rect(_bg_center, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)

	var rcx := 256
	var rcy := 150

	# Draw AEW&C 1,450m patrol orbit dashed ring when on station
	if aewc_on_st:
		_draw_circle_outline(_img_center, rcx, rcy, 88, Color(0.20, 0.78, 0.94, 1.0))

	# Rotating 360-deg emerald radar sweep beam (brighter during long scan!)
	for ti2: int in range(5):
		var a2 := _radar_sweep_rad - float(ti2) * 0.075
		var ex := rcx + roundi(cos(a2) * 112.0)
		var ey := rcy + roundi(sin(a2) * 112.0)
		var b_col := Color(0.42, 1.0, 0.76, 1.0) if ti2 == 0 else Color(0.10, 0.54 - float(ti2) * 0.09, 0.36, 1.0)
		if long_scan and ti2 == 0:
			b_col = Color(0.64, 1.0, 0.96, 1.0)
		_draw_line(_img_center, rcx, rcy, ex, ey, b_col)

	# Live Surface & Submarine Fleet (from IslandCommandManager & GameState)
	var ship_count := 0
	var sub_pos: Vector2 = _game_state.get("sub_pos") if (_game_state != null and _game_state.get("sub_pos") is Vector2) else Vector2(133.5, 58.0)
	var sub_px := _world_to_cop_px(sub_pos.x, sub_pos.y)
	_draw_filled_circle(_img_center, sub_px.x, sub_px.y, 3, Color(0.22, 0.92, 1.0, 1.0))
	_draw_text_5x7(_img_center, "HQ-182", clampi(sub_px.x - 36, 14, SCREEN_W - 64), clampi(sub_px.y + 6, 42, SCREEN_H - 38), 1, Color(0.36, 0.94, 1.0, 1.0))
	ship_count += 1

	var csb_pos: Vector2 = fleet.get("csb8002_pos", Vector2(236.5, 58.0)) as Vector2
	var csb_px := _world_to_cop_px(csb_pos.x, csb_pos.y)
	_img_center.fill_rect(Rect2i(csb_px.x - 3, csb_px.y - 3, 7, 7), Color(0.94, 0.98, 1.0, 1.0))
	_img_center.fill_rect(Rect2i(csb_px.x - 1, csb_px.y - 1, 3, 3), Color(0.16, 0.54, 0.98, 1.0))
	_draw_text_5x7(_img_center, "CSB8002", clampi(csb_px.x + 6, 14, SCREEN_W - 64), clampi(csb_px.y - 4, 42, SCREEN_H - 38), 1, Color(0.84, 0.94, 1.0, 1.0))
	ship_count += 1

	var hq571_pos: Vector2 = fleet.get("hq561_pos", Vector2(-66.0, 760.0)) as Vector2
	var h571_px := _world_to_cop_px(hq571_pos.x, hq571_pos.y)
	_img_center.fill_rect(Rect2i(h571_px.x - 3, h571_px.y - 2, 7, 5), Color(1.0, 0.68, 0.24, 1.0))
	_draw_text_5x7(_img_center, "HQ-571", clampi(h571_px.x + 6, 14, SCREEN_W - 60), clampi(h571_px.y - 3, 42, SCREEN_H - 38), 1, Color(1.0, 0.80, 0.42, 1.0))
	ship_count += 1

	# Live Friendly Aircraft from AirfieldATCController (zero-alloc indexed loop!)
	var air_count := _get_atc_fleet_count()
	var plotted_aewc := false
	if air_count > 0:
		for fi: int in range(air_count):
			var rec: Dictionary = _atc_ref.call("get_fleet_record_at", fi) as Dictionary
			if rec.is_empty():
				continue
			var aid := str(rec.get("id", ""))
			var scs := str(rec.get("short_callsign", aid.to_upper())).left(10)
			var apos: Vector3 = rec.get("pos", Vector3.ZERO) as Vector3
			var active_air := bool(rec.get("active", false))
			var apx := _world_to_cop_px(apos.x, apos.z)

			if aid == "c295_aewc":
				plotted_aewc = true
				_draw_diamond(_img_center, apx.x, apx.y, 5, Color(0.28, 0.96, 1.0, 1.0))
				if aewc_on_st and (_pulse_tick % 2) == 0:
					_draw_circle_outline(_img_center, apx.x, apx.y, 10, Color(0.32, 1.0, 1.0, 1.0))
				_draw_text_5x7(_img_center, "AEW&C", clampi(apx.x + 8, 14, SCREEN_W - 56), clampi(apx.y - 8, 42, SCREEN_H - 38), 1, Color(0.38, 0.98, 1.0, 1.0))
			else:
				var acol := Color(0.36, 1.0, 0.58, 1.0) if active_air else Color(0.56, 0.80, 0.72, 1.0)
				if aid == "vn8618" or aid == "ec225":
					acol = Color(1.0, 0.86, 0.28, 1.0) if active_air else Color(0.84, 0.74, 0.36, 1.0)
				_img_center.fill_rect(Rect2i(apx.x - 2, apx.y - 2, 5, 5), acol)
				if active_air:
					_draw_circle_outline(_img_center, apx.x, apx.y, 6, acol)
				var y_off := -12 if (fi % 2 == 0) else 6
				_draw_text_5x7(_img_center, scs, clampi(apx.x + 6, 14, SCREEN_W - 68), clampi(apx.y + y_off, 42, SCREEN_H - 38), 1, acol)
	else:
		air_count = 4

	if not plotted_aewc:
		var aw_pos: Vector3 = aewc.get("pos", Vector3(142.0, 2.585, -296.0)) as Vector3
		var aw_px := _world_to_cop_px(aw_pos.x, aw_pos.z)
		_draw_diamond(_img_center, aw_px.x, aw_px.y, 5, Color(0.28, 0.96, 1.0, 1.0))
		_draw_text_5x7(_img_center, "AEW&C", clampi(aw_px.x + 8, 14, SCREEN_W - 56), clampi(aw_px.y - 8, 42, SCREEN_H - 38), 1, Color(0.38, 0.98, 1.0, 1.0))

	# Live MissileDefenseSimulator Standalone Exercise Targets (skipped when already unified with a C4ISR track!)
	var unknown_count := 0
	var s400_c4_owned := bool(c4_def.get("c4isr_s400_assigned", false))
	var bast_c4_owned := bool(c4_def.get("c4isr_bastion_assigned", false))
	if not c4_def.is_empty():
		if bool(c4_def.get("drone_active", false)) and not s400_c4_owned:
			var dpos: Vector3 = c4_def.get("drone_pos", Vector3(0.0, 160.0, -900.0)) as Vector3
			var dpx := _world_to_cop_px(dpos.x, dpos.z)
			_draw_diamond(_img_center, dpx.x, dpx.y, 5, Color(1.0, 0.34, 0.24, 1.0))
			_draw_text_5x7(_img_center, "BIA BAY", clampi(dpx.x + 7, 14, SCREEN_W - 64), clampi(dpx.y - 4, 50, SCREEN_H - 38), 1, Color(1.0, 0.44, 0.34, 1.0))
			unknown_count += 1
		if bool(c4_def.get("barge_active", false)) and not bast_c4_owned:
			var bpos: Vector3 = c4_def.get("barge_pos", Vector3(680.0, 0.0, -160.0)) as Vector3
			var bpx := _world_to_cop_px(bpos.x, bpos.z)
			_draw_diamond(_img_center, bpx.x, bpx.y, 4, Color(1.0, 0.56, 0.20, 1.0))
			_draw_text_5x7(_img_center, "BIA TÀU", clampi(bpx.x + 7, 14, SCREEN_W - 64), clampi(bpx.y + 4, 50, SCREEN_H - 38), 1, Color(1.0, 0.66, 0.30, 1.0))
			unknown_count += 1
	elif _defense_sim_ref != null and is_instance_valid(_defense_sim_ref) and _defense_sim_ref.has_method("get_radar_snapshot"):
		var rsnap_v: Variant = _defense_sim_ref.call("get_radar_snapshot")
		if rsnap_v is Dictionary:
			var rsnap := rsnap_v as Dictionary
			if bool(rsnap.get("drone_active", false)):
				var dpos2: Vector3 = rsnap.get("drone_pos", Vector3(0.0, 160.0, -900.0)) as Vector3
				var dpx2 := _world_to_cop_px(dpos2.x, dpos2.z)
				_draw_diamond(_img_center, dpx2.x, dpx2.y, 5, Color(1.0, 0.34, 0.24, 1.0))
				_draw_text_5x7(_img_center, "BIA BAY", clampi(dpx2.x + 7, 14, SCREEN_W - 64), clampi(dpx2.y - 4, 50, SCREEN_H - 38), 1, Color(1.0, 0.44, 0.34, 1.0))
				unknown_count += 1
			if bool(rsnap.get("barge_active", false)):
				var bpos2: Vector3 = rsnap.get("barge_pos", Vector3(680.0, 0.0, -160.0)) as Vector3
				var bpx2 := _world_to_cop_px(bpos2.x, bpos2.z)
				_draw_diamond(_img_center, bpx2.x, bpx2.y, 4, Color(1.0, 0.56, 0.20, 1.0))
				_draw_text_5x7(_img_center, "BIA TÀU", clampi(bpx2.x + 7, 14, SCREEN_W - 64), clampi(bpx2.y + 4, 50, SCREEN_H - 38), 1, Color(1.0, 0.66, 0.30, 1.0))
				unknown_count += 1

	# Wave 5 AirspaceC4ISRNetwork Live Track Feed (IFF colors + Heading Vector + Stage!)
	var c4_tracks_v: Variant = c4_snap.get("active_tracks", [])
	if c4_tracks_v is Array:
		var tracks := c4_tracks_v as Array
		for tr_v: Variant in tracks:
			if not (tr_v is Dictionary):
				continue
			var tr := tr_v as Dictionary
			var tpos_v: Variant = tr.get("pos", Vector3.ZERO) as Variant
			var tpos := Vector3.ZERO
			if tpos_v is Vector3:
				tpos = tpos_v as Vector3
			elif tpos_v is Vector2:
				var tp2 := tpos_v as Vector2
				tpos = Vector3(tp2.x, 0.0, tp2.y)
			var tpx := _world_to_cop_px(tpos.x, tpos.z)
			# Keep tracks outside the top-left summary badge (x < 150, y < 86) cleanly legible
			if tpx.x < 152 and tpx.y < 86:
				tpx.y = 88
			var iff_str := str(tr.get("iff", "UNKNOWN")).to_upper()
			var is_safe := (iff_str == "FRIENDLY" or iff_str == "TA" or iff_str == "CIVIL_SAFE")
			var is_hostile := (iff_str == "HOSTILE")
			var tcol := Color(0.32, 1.0, 0.58, 1.0) if is_safe else (Color(1.0, 0.24, 0.20, 1.0) if is_hostile else Color(1.0, 0.80, 0.22, 1.0))
			if not is_safe:
				unknown_count += 1
			_draw_diamond(_img_center, tpx.x, tpx.y, 5, tcol)
			var h_rad := deg_to_rad(float(tr.get("heading_deg", 180.0)))
			_draw_line(_img_center, tpx.x, tpx.y, tpx.x + roundi(sin(h_rad) * 14.0), tpx.y - roundi(cos(h_rad) * 14.0), tcol)
			if not is_safe and (_pulse_tick % 2) == 0:
				_draw_circle_outline(_img_center, tpx.x, tpx.y, 9, tcol)
			var stg := str(tr.get("stage", ""))
			var p_tag := "P4" if stg == "ASSIGNED_TO_ACTION" else ("P3" if stg == "TRANSMITTED_TO_HQ" else ("P2" if stg == "CLASSIFIED_AT_BUNKER" else "P1"))
			var tlbl := "%s %s" % [str(tr.get("callsign", tr.get("id", "TRK"))).left(9), p_tag]
			_draw_text_5x7(_img_center, tlbl, clampi(tpx.x + 8, 14, SCREEN_W - 86), clampi(tpx.y - 4, 50, SCREEN_H - 38), 1, tcol)

	# Live Flying Missiles from C4ISR Snapshot
	var ms_pos_v: Variant = c4_def.get("active_missiles_pos", [])
	if ms_pos_v is Array:
		for mp_v: Variant in (ms_pos_v as Array):
			if mp_v is Vector3:
				var mp3 := mp_v as Vector3
				var mpx := _world_to_cop_px(mp3.x, mp3.z)
				_draw_filled_circle(_img_center, mpx.x, mpx.y, 3, Color(1.0, 0.94, 0.36, 1.0))
				_draw_circle_outline(_img_center, mpx.x, mpx.y, 6, Color(1.0, 0.42, 0.16, 1.0))

	# Top-left COP Track Summary Badge
	_img_center.fill_rect(Rect2i(10, 42, 134, 38), Color(0.03, 0.14, 0.16, 1.0))
	_draw_rect_outline(_img_center, 10, 42, 134, 38, Color(0.18, 0.68, 0.56, 1.0))
	_draw_text_5x7(_img_center, "TA: %d BAY / %d TÀU" % [air_count, ship_count], 16, 48, 1, Color(0.54, 1.0, 0.78, 1.0))
	var unk_col := Color(1.0, 0.36, 0.30, 1.0) if (unknown_count > 0 and (_pulse_tick % 2) == 0) else (Color(1.0, 0.74, 0.32, 1.0) if unknown_count > 0 else Color(0.56, 0.90, 0.82, 1.0))
	_draw_text_5x7(_img_center, "MỤC TIÊU LẠ: %d" % unknown_count, 16, 64, 1, unk_col)

	# Top-right Sensor Envelope Badge
	var env_bg := Color(0.06, 0.34, 0.24, 1.0) if aewc_on_st else Color(0.06, 0.20, 0.30, 1.0)
	_img_center.fill_rect(Rect2i(364, 42, 138, 22), env_bg)
	_draw_text_5x7_centered(_img_center, "AEW&C 4.5KM LIVE" if aewc_on_st else "RADAR ĐẢO 2.25KM", 433, 49, 1, Color(0.46, 1.0, 0.84, 1.0) if aewc_on_st else Color(0.62, 0.92, 1.0, 1.0))

	# Footer bar
	var cop_bar := "TRƯỜNG SA | GIÓ %03d°/%02d KM/H | SÓNG %.1fM | %s" % [w_dir, w_kmh, wave_m, weather_vi.left(12)]
	_draw_text_5x7(_img_center, cop_bar, 12, SCREEN_H - 17, 1, Color(0.72, 0.96, 0.86, 1.0))
	_tex_center.update(_img_center)

	# ------------------------------------------------------------------
	# 3. RIGHT PANEL: HỎA LỰC PHÒNG KHÔNG & KÊNH SỞ CHỈ HUY (HQ)
	# ------------------------------------------------------------------
	_img_right.blit_rect(_bg_right, Rect2i(0, 0, SCREEN_W, SCREEN_H), Vector2i.ZERO)

	# 3 Missile Batteries Live Readiness Rows
	var req_nw := bool(c4_def.get("elev_req_s400_nw", false))
	var req_ne := bool(c4_def.get("elev_req_s400_ne", false))
	var req_ba := bool(c4_def.get("elev_req_bastion", false))
	_draw_sam_battery_row(_img_right, 44, "S-400 TÂY BẮC", float(def_snap.get("elev_s400_nw", 0.0)), int(def_snap.get("ammo_s400_nw", 8)), 8, req_nw)
	_draw_sam_battery_row(_img_right, 72, "S-400 ĐÔNG BẮC", float(def_snap.get("elev_s400_ne", 0.0)), int(def_snap.get("ammo_s400_ne", 8)), 8, req_ne)
	_draw_sam_battery_row(_img_right, 100, "BASTION-P ĐN", float(def_snap.get("elev_bastion", 0.0)), int(def_snap.get("ammo_bastion", 4)), 4, req_ba)

	var ho_txt := "THAM SỐ BẮN: ĐÃ CẤP (#%d · %s)" % [_sam_handoff_count, _last_sam_handoff_time] if _sam_handoff_count > 0 else "THAM SỐ BẮN: SẴN SÀNG CHUYỂN GIAO [E]"
	_draw_text_5x7(_img_right, ho_txt, 14, 129, 1, Color(0.46, 1.0, 0.72, 1.0) if _sam_handoff_count > 0 else Color(0.78, 0.90, 0.98, 1.0))

	# ATC 09/27 Airspace Mode & Runway Status
	var m_bg := Color(0.08, 0.42, 0.22, 1.0)
	var m_fg := Color(0.46, 1.0, 0.68, 1.0)
	if mode_short == "PHONG TỎA QS":
		m_bg = Color(0.58, 0.14, 0.12, 1.0)
		m_fg = Color(1.0, 0.88, 0.46, 1.0)
	elif mode_short == "HOÃN BÃO":
		m_bg = Color(0.74, 0.10, 0.10, 1.0) if (_pulse_tick % 2) == 0 else Color(0.44, 0.08, 0.08, 1.0)
		m_fg = Color(1.0, 0.94, 0.62, 1.0)
	_img_right.fill_rect(Rect2i(364, 151, 134, 18), m_bg)
	_draw_text_5x7_centered(_img_right, mode_short, 431, 156, 1, m_fg)

	_draw_text_5x7(_img_right, "ĐB 09/27: " + rwy_status.left(34), 14, 174, 1, Color(0.90, 0.96, 1.0, 1.0))
	_draw_text_5x7(_img_right, "GIÓ %03d°/%02d KM/H | QNH %d HPA | %s" % [w_dir, w_kmh, qnh, clock_str], 14, 192, 1, Color(0.68, 0.90, 1.0, 1.0))

	# HQ Command Relay Telemetry & Live Equalizer (real PKT-XXXX from AirspaceC4ISRNetwork!)
	var has_pkt := not _last_packet_id.is_empty()
	var hq_state := "%s ĐÃ GỬI VỀ HQ" % _last_packet_id if has_pkt else "CHỜ PHÂN LOẠI & ĐẨY TIN [E]"
	var hq_col := Color(0.42, 1.0, 0.66, 1.0) if has_pkt else Color(0.48, 0.92, 1.0, 1.0)
	var pkt_cs := str(c4_pkt.get("callsign", "")).left(10)
	var pkt_note := (" | MỤC TIÊU: " + pkt_cs) if not pkt_cs.is_empty() else (" | ĐỒNG BỘ: " + _last_hq_sync_time)
	_draw_text_5x7(_img_right, "GÓI TIN HQ: %03d%s" % [_hq_packets_sent, pkt_note], 14, 232, 1, Color(0.92, 0.96, 1.0, 1.0))
	_draw_text_5x7(_img_right, hq_state + " | P5 -> HQ", 14, 248, 1, hq_col)

	# Animated encrypted uplink pulse bars along bottom
	for bi: int in range(28):
		var bar_h := 4 + int(absf(sin(float(_pulse_tick) * 0.72 + float(bi) * 0.42)) * 13.0)
		var bar_c := Color(0.20, 0.94, 0.64, 1.0) if _hq_packets_sent > 0 else Color(0.18, 0.76, 0.96, 1.0)
		_img_right.fill_rect(Rect2i(14 + bi * 17, SCREEN_H - 6 - bar_h, 11, bar_h), bar_c)
	_tex_right.update(_img_right)


func _draw_sam_battery_row(img: Image, y0: int, site_label: String, elev_deg: float, ammo: int, max_ammo: int, elev_req: bool = false) -> void:
	_draw_text_5x7(img, site_label, 14, y0 + 4, 1, Color(0.94, 0.96, 1.0, 1.0))
	var ready := elev_deg >= 84.0
	var elevating := (not ready) and (elev_deg > 5.0 or elev_req)
	var st_bg := Color(0.08, 0.44, 0.22, 1.0) if ready else (Color(0.52, 0.34, 0.06, 1.0) if elevating else Color(0.12, 0.24, 0.36, 1.0))
	var st_fg := Color(0.46, 1.0, 0.66, 1.0) if ready else (Color(1.0, 0.86, 0.36, 1.0) if elevating else Color(0.68, 0.90, 1.0, 1.0))
	var st_txt := "SSCĐ 90°" if ready else (("NÂNG %02d°" % maxi(roundi(elev_deg), 1)) if elevating else "TRỰC CHỜ")

	img.fill_rect(Rect2i(184, y0, 92, 18), st_bg)
	_draw_text_5x7_centered(img, st_txt, 230, y0 + 5, 1, st_fg)

	# Visual missile tube pips + count
	var pip_x := 288
	var pip_w := 10 if max_ammo >= 8 else 22
	var pip_step := 14 if max_ammo >= 8 else 28
	for pi: int in range(max_ammo):
		var pcol := Color(0.98, 0.74, 0.18, 1.0) if pi < ammo else Color(0.14, 0.18, 0.24, 1.0)
		img.fill_rect(Rect2i(pip_x + pi * pip_step, y0 + 3, pip_w, 12), pcol)
	_draw_text_5x7(img, "%d/%d ĐẠN" % [ammo, max_ammo], 412, y0 + 5, 1, Color(0.96, 0.88, 0.56, 1.0))


# ==============================================================================
# 10. FAST ZERO-ALLOC 5x7 VIETNAMESE BITMAP RASTERIZER & PRIMITIVES (0 EMOJI!)
# ==============================================================================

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


static func _measure_text_5x7(raw_text: String, sc: int) -> int:
	var total := 0
	var n := raw_text.length()
	for i: int in range(n):
		var ch := raw_text.substr(i, 1)
		total += (4 * sc) if ch == " " else (6 * sc)
	return maxi(0, total - sc)


static func _draw_text_5x7_centered(img: Image, raw_text: String, center_x: int, y0: int, sc: int, col: Color) -> void:
	var tw := _measure_text_5x7(raw_text, sc)
	_draw_text_5x7(img, raw_text, center_x - (tw >> 1), y0, sc, col)


static func _draw_text_5x7(img: Image, raw_text: String, x0: int, y0: int, sc: int, col: Color) -> void:
	var cx := x0
	var adv := 6 * sc
	var n := raw_text.length()
	for i: int in range(n):
		var ch := raw_text.substr(i, 1)
		if ch == " ":
			cx += 4 * sc
			continue
		var up_ch: String = str(VN_LOWER_TO_UPPER.get(ch, ch))
		var base_ch := up_ch
		var mod := 0
		var tone := 0
		var dec_v: Variant = VN_DECOMP.get(up_ch, null)
		if dec_v is Array:
			var dec := dec_v as Array
			base_ch = str(dec[0])
			mod = int(dec[1])
			tone = int(dec[2])

		var rows_v: Variant = FONT_5X7.get(base_ch, null)
		if rows_v is Array:
			var rows := rows_v as Array
			for r: int in range(7):
				var bits: int = int(rows[r])
				if bits == 0:
					continue
				for c: int in range(5):
					if (bits & (1 << (4 - c))) != 0:
						_put_block(img, cx + c * sc, y0 + r * sc, sc, col)

		var tone_y := y0 - 2 * sc
		if mod == 1:
			for bi: int in range(4):
				_put_block(img, cx + (bi - 1) * sc, y0 + 3 * sc, sc, col)
		elif mod == 2:
			_put_block(img, cx + 1 * sc, y0 - 1 * sc, sc, col)
			_put_block(img, cx + 2 * sc, y0 - 2 * sc, sc, col)
			_put_block(img, cx + 3 * sc, y0 - 1 * sc, sc, col)
			tone_y = y0 - 3 * sc
		elif mod == 3:
			_put_block(img, cx + 1 * sc, y0 - 2 * sc, sc, col)
			_put_block(img, cx + 2 * sc, y0 - 1 * sc, sc, col)
			_put_block(img, cx + 3 * sc, y0 - 2 * sc, sc, col)
			tone_y = y0 - 3 * sc
		elif mod == 4:
			_put_block(img, cx + 5 * sc, y0, sc, col)
			_put_block(img, cx + 5 * sc, y0 + sc, sc, col)

		if tone == 1:
			_put_block(img, cx + 3 * sc, tone_y, sc, col)
			_put_block(img, cx + 4 * sc, tone_y - sc, sc, col)
		elif tone == 2:
			_put_block(img, cx + 1 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 2 * sc, tone_y, sc, col)
		elif tone == 3:
			_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 3 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 2 * sc, tone_y, sc, col)
		elif tone == 4:
			_put_block(img, cx + 1 * sc, tone_y, sc, col)
			_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 3 * sc, tone_y, sc, col)
		elif tone == 5:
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
	img.fill_rect(Rect2i(x, y, w, 1), col)
	img.fill_rect(Rect2i(x, y + h - 1, w, 1), col)
	img.fill_rect(Rect2i(x, y, 1, h), col)
	img.fill_rect(Rect2i(x + w - 1, y, 1, h), col)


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
