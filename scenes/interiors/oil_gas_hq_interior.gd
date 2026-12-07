extends Node3D
class_name OilGasHQInterior

## Offshore Oil & Gas Operations HQ Interior ("Trụ Sở Điều Hành Dầu Khí Biển Đông" - building_id: "oil_gas_hq")
## V8.4.0 Wave 1 (20.0m x 14.0m x 3.6m, Metal iOS 30/60 FPS, <= 25 DC, ZERO WorldEnvironment, ZERO SubViewport):
## - Standard InteriorManager isolation at Y = -180m (exposes get_camera_environment() with glow_enabled = false)
## - Max 4 shadowless OmniLight3D across 4 zones (shadow_enabled = false), cast_shadow = OFF on all meshes/props
## - Compact 4-Zone Open-Plan Petroleum Operations HQ:
##   1) Reception Lobby & Illuminated Glass-Topped 3D Offshore Rig + Subsea Reservoir Sandtable (X[-3..+3], Z[+1.5..+6.5])
##   2) Central SCADA Operations Room (X[-9.5..-1.5], Z[-6.5..+1.0]) with Curved 512x256 CPU ImageTexture SCADA Wall @ 2 Hz
##   3) Geology & Core-Sample Lab (X[+1.5..+9.5], Z[-6.5..-0.5]) with Nam Con Son Basin Seismic Chart & MultiMesh Rock Cores
##   4) Branch Director's Office (X[+3.5..+9.5], Z[+0.5..+6.5]) with Semi-Glass Partition, Teak Desk & Offshore Block Map
## - 9 NPC Activity Slots (strictly seat_height = 0.46 for seated chairs, 0.0 for standing slots) + 5 [E] Interactables
## - Full resource/texture/material teardown in _exit_tree() -> 0 ObjectDB leaks

const ROOM_W: float = 20.0
const ROOM_D: float = 14.0
const ROOM_H: float = 3.60

const SPAWN_POS := Vector3(0.0, 0.0, 5.40)
const EXIT_DOOR_POS := Vector3(0.0, 1.15, 6.75)

const SCADA_W: int = 512
const SCADA_H: int = 256
const SCADA_UPDATE_INTERVAL: float = 0.50 # 2 Hz live refresh

const GEO_W: int = 512
const GEO_H: int = 256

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
	">": [0x10, 0x08, 0x04, 0x02, 0x04, 0x08, 0x10],
	"<": [0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02],
	"=": [0x00, 0x00, 0x1F, 0x00, 0x1F, 0x00, 0x00],
	"#": [0x0A, 0x0A, 0x1F, 0x0A, 0x1F, 0x0A, 0x0A],
	"_": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x1F],
}

var _building_id: String = "oil_gas_hq"
var _building_name: String = "Trụ Sở Điều Hành Dầu Khí Biển Đông"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _camera_env: Environment = null

var _game_state: Node = null
var _cmd_mgr: Node = null
var _oil_mgr: Node = null
var _oil_sig_connected: bool = false

# Tracked owned resources for leak-free _exit_tree() teardown (0 ObjectDB leaks!)
var _owned_materials: Array[Material] = []
var _owned_textures: Array[Texture2D] = []
var _custom_meshes: Array[MeshInstance3D] = []

# Strictly 14 shared static materials (uniform cast_shadow=OFF -> 14 batched DCs!)
var _m_floor_lobby: StandardMaterial3D = null
var _m_floor_tech: StandardMaterial3D = null
var _m_wall_white: StandardMaterial3D = null
var _m_navy_steel: StandardMaterial3D = null
var _m_brushed_steel: StandardMaterial3D = null
var _m_orange_accent: StandardMaterial3D = null
var _m_wood_teak: StandardMaterial3D = null
var _m_dark_charcoal: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_glow_cyan: StandardMaterial3D = null
var _m_glow_amber: StandardMaterial3D = null
var _m_flare_glow: StandardMaterial3D = null
var _m_exit_green: StandardMaterial3D = null
var _m_red_accent: StandardMaterial3D = null

# Pure CPU 512x256 Live Curved SCADA Wall Display (0 SubViewport, 1 DC!)
var _scada_bg: Image = null
var _scada_img: Image = null
var _scada_tex: ImageTexture = null
var _scada_mat: StandardMaterial3D = null
var _scada_mesh: MeshInstance3D = null

# Pure CPU 512x256 Static Geological Seismic Chart (0 SubViewport, 1 DC!)
var _geo_tex: ImageTexture = null
var _geo_mat: StandardMaterial3D = null
var _geo_mesh: MeshInstance3D = null

# Offshore Block Wall Map (reuses cached art_tactical_east_sea_map.png -> 0 extra VRAM, 1 DC!)
var _blockmap_mat: StandardMaterial3D = null
var _blockmap_mesh: MeshInstance3D = null

# Core-sample MultiMesh (1 DC!)
var _core_samples_mm: MultiMeshInstance3D = null

# Zero-alloc 2 Hz update state
var _scada_accum: float = 0.0
var _scada_dirty: bool = false
var _pulse_tick: int = 0
var _default_wells: Array[Dictionary] = []

# Per-visit inspection reward guards
var _sandtable_rewarded: bool = false
var _geology_rewarded: bool = false
var _director_rewarded: bool = false


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	_oil_mgr = get_node_or_null("/root/OilGasManager")
	_init_default_wells()

	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell_and_ceiling()
	_build_spawn_and_south_entrance()
	_build_zone1_reception_and_rig_sandtable()
	_build_zone2_scada_operations_room()
	_build_zone3_geology_and_core_lab()
	_build_zone4_director_office()
	_register_slots_and_interactables()

	if _oil_mgr != null and is_instance_valid(_oil_mgr) and _oil_mgr.has_signal("oil_state_changed"):
		if not _oil_mgr.is_connected("oil_state_changed", _on_oil_state_changed):
			_oil_mgr.connect("oil_state_changed", _on_oil_state_changed)
			_oil_sig_connected = true

	_render_scada_wall()

	# Batch all static meshes by Material (all cast_shadow = OFF -> strictly <= 20 DC total!)
	WorldBuilderUtils.batch_static_meshes(self, 0.0)


func _exit_tree() -> void:
	if _oil_sig_connected and _oil_mgr != null and is_instance_valid(_oil_mgr):
		if _oil_mgr.has_signal("oil_state_changed") and _oil_mgr.is_connected("oil_state_changed", _on_oil_state_changed):
			_oil_mgr.disconnect("oil_state_changed", _on_oil_state_changed)
	_oil_sig_connected = false

	for mi: MeshInstance3D in _custom_meshes:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			if mi.mesh is PrimitiveMesh:
				(mi.mesh as PrimitiveMesh).material = null
			mi.mesh = null
	_custom_meshes.clear()

	if _core_samples_mm != null and is_instance_valid(_core_samples_mm):
		_core_samples_mm.multimesh = null
	_core_samples_mm = null

	if _scada_mat != null:
		_scada_mat.albedo_texture = null
		_scada_mat.emission_texture = null
	if _geo_mat != null:
		_geo_mat.albedo_texture = null
		_geo_mat.emission_texture = null
	if _blockmap_mat != null:
		_blockmap_mat.albedo_texture = null
		_blockmap_mat.emission_texture = null

	for mat: Material in _owned_materials:
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_owned_materials.clear()
	_owned_textures.clear()
	_activity_slots.clear()
	_interactables.clear()
	_default_wells.clear()

	_scada_bg = null
	_scada_img = null
	_scada_tex = null
	_scada_mat = null
	_scada_mesh = null
	_geo_tex = null
	_geo_mat = null
	_geo_mesh = null
	_blockmap_mat = null
	_blockmap_mesh = null
	_camera_env = null

	_m_floor_lobby = null
	_m_floor_tech = null
	_m_wall_white = null
	_m_navy_steel = null
	_m_brushed_steel = null
	_m_orange_accent = null
	_m_wood_teak = null
	_m_dark_charcoal = null
	_m_glass_clear = null
	_m_led_white = null
	_m_glow_cyan = null
	_m_glow_amber = null
	_m_flare_glow = null
	_m_exit_green = null
	_m_red_accent = null

	_spawn_point = null
	_game_state = null
	_cmd_mgr = null
	_oil_mgr = null


func _process(delta: float) -> void:
	var dt := minf(delta, 0.08)
	_scada_accum += dt
	if _scada_accum < SCADA_UPDATE_INTERVAL and not _scada_dirty:
		return
	if _scada_accum >= SCADA_UPDATE_INTERVAL:
		_scada_accum = 0.0
		_pulse_tick += 1
	_scada_dirty = false

	if _oil_mgr == null or not is_instance_valid(_oil_mgr):
		_oil_mgr = get_node_or_null("/root/OilGasManager")
	_render_scada_wall()


func _on_oil_state_changed() -> void:
	_scada_dirty = true


# ==============================================================================
# SHARED INTERIOR ROOM CONTRACT (100% COMPATIBLE WITH InteriorManager)
# ==============================================================================
func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, SPAWN_POS)


func get_spawn_point() -> Vector3:
	return SPAWN_POS


func get_exit_door_pos() -> Vector3:
	return EXIT_DOOR_POS


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func get_camera_environment() -> Environment:
	return _camera_env


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func handle_interact(action_id: String, _player: Node = null) -> Dictionary:
	return trigger_room_interact(action_id)


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island", "exit_door":
			return {
				"toast": "Bước ra khỏi Trụ Sở Điều Hành Dầu Khí Biển Đông, trở lại Đảo Trường Sa Lớn.",
				"modal": "",
				"action": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"open_oil_scada_terminal", "oil_scada_terminal":
			return _handle_scada_terminal()
		"oil_hq_sandtable":
			return _handle_sandtable_inspect()
		"oil_hq_geology":
			return _handle_geology_inspect()
		"oil_hq_director_desk":
			return _handle_director_desk()
		_:
			return {
				"toast": "Đã kiểm tra khu vực %s." % _building_name,
				"modal": "",
				"action": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _init_default_wells() -> void:
	_default_wells.clear()
	for i in range(6):
		_default_wells.append({
			"id": "WELL-%02d" % (i + 1),
			"name": "Giếng %02d" % (i + 1),
			"choke_pct": 75,
			"pressure_psi": 2280.0 + float(i) * 45.0,
			"temp_c": 82.0 + float(i) * 2.5,
			"output_bopd": 1070.0 + float((i % 3) * 60),
			"status": "ONLINE",
		})


func _read_live_oil_state() -> Dictionary:
	var wells: Array = _default_wells
	var daily_bopd: float = 6780.0
	var fso_pct: float = 38.0
	var fso_offloading: bool = false
	var exports_done: int = 0
	var energy_fund: float = 12.5
	var esd_active: bool = false
	var flare_lit: bool = true
	var blowout_active: bool = false
	var psv_status: String = "Neo Bến Dầu Khí"
	var heli_status: String = "Trực Sân Đỗ"

	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		var snap: Dictionary = {}
		if _oil_mgr.has_method("get_snapshot"):
			var raw_v: Variant = _oil_mgr.call("get_snapshot")
			if raw_v is Dictionary:
				snap = raw_v as Dictionary

		var w_v: Variant = _oil_mgr.get("wells")
		if not (w_v is Array) or (w_v as Array).is_empty():
			w_v = snap.get("wells", _default_wells)
		if w_v is Array and not (w_v as Array).is_empty():
			wells = w_v as Array

		var bopd_v: Variant = _oil_mgr.get("daily_bopd_total")
		daily_bopd = float(bopd_v) if bopd_v != null else float(snap.get("daily_bopd_total", daily_bopd))

		var fso_v: Variant = _oil_mgr.get("fso_cargo_pct")
		fso_pct = float(fso_v) if fso_v != null else float(snap.get("fso_cargo_pct", fso_pct))

		var off_v: Variant = _oil_mgr.get("fso_offloading")
		fso_offloading = bool(off_v) if off_v != null else bool(snap.get("fso_offloading", fso_offloading))

		var exp_v: Variant = _oil_mgr.get("exports_completed")
		exports_done = int(exp_v) if exp_v != null else int(snap.get("exports_completed", exports_done))

		var fund_v: Variant = _oil_mgr.get("energy_fund_bn_vnd")
		energy_fund = float(fund_v) if fund_v != null else float(snap.get("energy_fund_bn_vnd", energy_fund))

		var esd_v: Variant = _oil_mgr.get("esd_active")
		esd_active = bool(esd_v) if esd_v != null else bool(snap.get("esd_active", esd_active))

		var flr_v: Variant = _oil_mgr.get("flare_lit")
		flare_lit = bool(flr_v) if flr_v != null else bool(snap.get("flare_lit", flare_lit))

		var blo_v: Variant = _oil_mgr.get("blowout_alert_active")
		blowout_active = bool(blo_v) if blo_v != null else bool(snap.get("blowout_alert_active", blowout_active))

		var psv_v: Variant = _oil_mgr.get("psv_status")
		if psv_v != null and not str(psv_v).is_empty():
			psv_status = str(psv_v)
		elif snap.has("psv_status") and not str(snap["psv_status"]).is_empty():
			psv_status = str(snap["psv_status"])

		if snap.has("heli_status") and not str(snap["heli_status"]).is_empty():
			heli_status = str(snap["heli_status"])

	if heli_status == "Trực Sân Đỗ" and _cmd_mgr != null and is_instance_valid(_cmd_mgr) and _cmd_mgr.has_method("get_fleet_snapshot"):
		var fs_v: Variant = _cmd_mgr.call("get_fleet_snapshot")
		if fs_v is Dictionary:
			var hs := str((fs_v as Dictionary).get("dk1_heli_status", ""))
			if not hs.is_empty():
				heli_status = hs

	var online_cnt: int = 0
	var over_cnt: int = 0
	var avg_psi: float = 0.0
	var max_temp: float = 0.0
	for i in range(wells.size()):
		var w: Variant = wells[i]
		if not (w is Dictionary):
			continue
		var wd := w as Dictionary
		var st_s := str(wd.get("status", "ONLINE"))
		if st_s == "ONLINE":
			online_cnt += 1
		elif st_s == "OVERPRESSURE":
			online_cnt += 1
			over_cnt += 1
		avg_psi += float(wd.get("pressure_psi", 2300.0))
		max_temp = maxf(max_temp, float(wd.get("temp_c", 82.0)))
	if wells.size() > 0:
		avg_psi /= float(wells.size())

	return {
		"wells": wells,
		"daily_bopd_total": daily_bopd,
		"fso_cargo_pct": fso_pct,
		"fso_offloading": fso_offloading,
		"exports_completed": exports_done,
		"energy_fund_bn_vnd": energy_fund,
		"esd_active": esd_active,
		"flare_lit": flare_lit,
		"blowout_alert_active": blowout_active,
		"psv_status": psv_status,
		"heli_status": heli_status,
		"online_cnt": online_cnt,
		"over_cnt": over_cnt,
		"avg_psi": avg_psi,
		"max_temp": max_temp,
	}


func _handle_scada_terminal() -> Dictionary:
	var st := _read_live_oil_state()
	var mode_vi := "ESD KHẨN CẤP" if bool(st["esd_active"]) else ("CẢNH BÁO PHUN TRÀO" if bool(st["blowout_alert_active"]) else "VẬN HÀNH BÌNH THƯỜNG")
	return {
		"action": "open_oil_scada_terminal",
		"room_action": "open_oil_scada_terminal",
		"toast": "[SCADA ĐẠI HÙNG-TS] Trạng thái: %s | %d/6 giếng khai thác | Sản lượng: %d BOPD | Kho FSO: %.1f%%." % [
			mode_vi, int(st["online_cnt"]), roundi(float(st["daily_bopd_total"])), float(st["fso_cargo_pct"])
		],
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_sandtable_inspect() -> Dictionary:
	var st := _read_live_oil_state()
	var p_delta := 0.0
	var bonus := ""
	if not _sandtable_rewarded:
		_sandtable_rewarded = true
		p_delta = 1.0
		bonus = " (+1 Uy tín)"
	var flare_vi := "Cháy ổn định" if bool(st["flare_lit"]) else "Đã dập tắt"
	var fso_vi := "Đang xuất dầu thô" if bool(st["fso_offloading"]) else ("%.1f%% sức chứa" % float(st["fso_cargo_pct"]))
	var esd_vi := " [ESD ĐANG KÍCH HOẠT]" if bool(st["esd_active"]) else (" [CẢNH BÁO PHUN TRÀO!]" if bool(st["blowout_alert_active"]) else "")
	_render_scada_wall()
	return {
		"toast": "[SA BÀN 3D ĐẠI HÙNG-TS]%s 6 giếng Lô 05-1A (%d hoạt động): %d BOPD | Đuốc giàn: %s | Kho nổi FSO Trường Sa-01: %s | Tàu PSV: %s.%s" % [
			esd_vi, int(st["online_cnt"]), roundi(float(st["daily_bopd_total"])), flare_vi, fso_vi, str(st["psv_status"]), bonus
		],
		"modal": "",
		"action": "",
		"stamina_delta": 0.0,
		"prestige_delta": p_delta,
		"morale_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_geology_inspect() -> Dictionary:
	var st := _read_live_oil_state()
	var p_delta := 0.0
	var bonus := ""
	if not _geology_rewarded:
		_geology_rewarded = true
		p_delta = 1.0
		bonus = " (+1 Uy tín)"
	var stress_vi := "CẢNH BÁO QUÁ ÁP TẠI %d GIẾNG - CẦN GIẢM VAN!" % int(st["over_cnt"]) if int(st["over_cnt"]) > 0 else "Áp suất tầng chứa Miocene/Oligocene ổn định 100%"
	return {
		"toast": "[PHÒNG ĐỊA CHẤT · BỂ NAM CÔN SƠN] Mẫu lõi cát kết độ rỗng 22.4%% (độ sâu -2.850m) | Áp suất TB: %.0f PSI | Nhiệt đỉnh: %.1f C | %s.%s" % [
			float(st["avg_psi"]), float(st["max_temp"]), stress_vi, bonus
		],
		"modal": "",
		"action": "",
		"stamina_delta": 3.0,
		"prestige_delta": p_delta,
		"morale_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_director_desk() -> Dictionary:
	var st := _read_live_oil_state()
	var p_delta := 0.0
	var m_delta := 0.0
	var bonus := ""
	if not _director_rewarded:
		_director_rewarded = true
		p_delta = 1.0
		m_delta = 1.0
		bonus = " (+1 Uy tín · +1 Quân Dân)"
	return {
		"action": "open_oil_gas_tablet",
		"toast": "[GIÁM ĐỐC CHI NHÁNH DẦU KHÍ] Sản lượng: %d BOPD | Kho FSO: %.1f%% | Đã xuất khẩu: %d chuyến dầu thô | Quỹ Năng Lượng Trường Sa: %.1f tỷ VNĐ.%s" % [
			roundi(float(st["daily_bopd_total"])), float(st["fso_cargo_pct"]), int(st["exports_completed"]), float(st["energy_fund_bn_vnd"]), bonus
		],
		"modal": "",
		"stamina_delta": 0.0,
		"prestige_delta": p_delta,
		"morale_delta": m_delta,
		"buff_name": "",
		"portal_target": "",
	}


# ==============================================================================
# MATERIALS, LIGHTING & ZERO-WorldEnvironment CAMERA ENVIRONMENT
# ==============================================================================
func _track_mat(m: StandardMaterial3D) -> StandardMaterial3D:
	_owned_materials.append(m)
	return m


func _add_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = false,
	node_name: String = ""
) -> Node3D:
	return InteriorVisualUtils.add_box(parent, pos, size, mat, with_collider, false, node_name)


func _add_cyl(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	radial_segs: int = 12
) -> Node3D:
	return InteriorVisualUtils.add_cyl(parent, pos, top_r, bot_r, height, mat, with_collider, false, radial_segs)


func _init_materials() -> void:
	_m_floor_lobby = _track_mat(InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.90, 0.92, 0.94), Vector3(0.42, 0.42, 0.42), 0.34, 0.36))
	_m_floor_tech = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.22, 0.27, 0.33), Vector3(0.55, 0.55, 0.55), 0.32, 0.42))
	_m_wall_white = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.94, 0.95, 0.96), Vector3(0.30, 0.30, 0.30), 0.16, 0.86))
	_m_navy_steel = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.11, 0.24, 0.42), Vector3(0.55, 0.55, 0.55), 0.28, 0.38, 0.42))
	_m_brushed_steel = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.76, 0.80, 0.85), Vector3(0.60, 0.60, 0.60), 0.20, 0.28, 0.72))
	_m_orange_accent = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.94, 0.42, 0.08), Vector3(0.50, 0.50, 0.50), 0.18, 0.36, 0.14))
	_m_wood_teak = _track_mat(InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.68, 0.46, 0.28), Vector3(0.50, 0.50, 0.50), 0.52, 0.44))
	_m_dark_charcoal = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.15, 0.18, 0.22), Vector3(0.65, 0.65, 0.65), 0.24, 0.44, 0.34))

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.66, 0.86, 0.96, 0.22)
	_m_glass_clear.roughness = 0.08
	_m_glass_clear.metallic = 0.14
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_track_mat(_m_glass_clear)

	_m_led_white = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.97, 0.99, 1.0), Color(0.95, 0.98, 1.0), 2.1))
	_m_glow_cyan = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.12, 0.78, 0.92), Color(0.16, 0.88, 1.0), 1.65))
	_m_glow_amber = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.88, 0.56, 0.14), Color(0.96, 0.64, 0.18), 1.35))
	_m_flare_glow = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.62, 0.14), Color(1.0, 0.54, 0.08), 2.8))
	_m_exit_green = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.38), Color(0.14, 0.96, 0.44), 1.9))

	_m_red_accent = StandardMaterial3D.new()
	_m_red_accent.albedo_color = Color(0.86, 0.16, 0.14)
	_m_red_accent.roughness = 0.30
	_m_red_accent.metallic = 0.16
	_track_mat(_m_red_accent)


func _setup_lighting_and_environment() -> void:
	# ZERO WorldEnvironment node! Expose clean Camera3D Environment with glow_enabled = false (iOS Metal VRAM safe!)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.12, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.90, 0.94, 0.98)
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = false
	_camera_env = env

	# Strictly 4 shadowless OmniLight3D across the 4 operational zones (shadow_enabled = false!)
	InteriorVisualUtils.add_fill_omni_light(self, Vector3(0.0, 3.22, 3.60), Color(1.0, 0.96, 0.90), 1.35, 12.0, 1.04)
	InteriorVisualUtils.add_fill_omni_light(self, Vector3(-5.50, 3.20, -2.80), Color(0.84, 0.95, 1.0), 1.28, 12.0, 1.04)
	InteriorVisualUtils.add_fill_omni_light(self, Vector3(5.60, 3.22, -3.50), Color(0.95, 0.98, 1.0), 1.32, 11.5, 1.04)
	InteriorVisualUtils.add_fill_omni_light(self, Vector3(6.60, 3.22, 3.60), Color(1.0, 0.93, 0.82), 1.32, 11.0, 1.04)


# ==============================================================================
# 1. OPEN-PLAN BUILDING SHELL (20.0m x 14.0m x 3.6m), ZONE FLOORING & CEILING
# ==============================================================================
func _build_room_shell_and_ceiling() -> void:
	var hw := ROOM_W * 0.5 # 10.0
	var hd := ROOM_D * 0.5 # 7.0
	var wt := 0.40

	# Sealed Structural Floor (top Y = 0.0), Ceiling (Y = 3.60) & 4 Perimeter Walls
	_add_box(self, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_lobby, true, "Floor")
	_add_box(self, Vector3(0.0, ROOM_H + 0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_wall_white, true, "Ceiling")
	_add_box(self, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_white, true, "WallNorth")
	_add_box(self, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_white, true, "WallSouth")
	_add_box(self, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_white, true, "WallWest")
	_add_box(self, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_white, true, "WallEast")

	# Zone Floor Inlays: Dark Technical Raised-Floor in SCADA Room & Warm Teak Parquet in Director's Office
	_add_box(self, Vector3(-5.65, 0.005, -2.85), Vector3(8.50, 0.010, 8.00), _m_floor_tech, false)
	_add_box(self, Vector3(-1.42, 0.008, -2.85), Vector3(0.08, 0.012, 8.00), _m_glow_cyan, false)
	_add_box(self, Vector3(-5.65, 0.008,  1.12), Vector3(8.54, 0.012, 0.08), _m_glow_cyan, false)
	_add_box(self, Vector3( 6.72, 0.005,  3.72), Vector3(6.40, 0.010, 6.40), _m_wood_teak, false)

	# Lobby Sandtable Court Border Inlay
	_add_box(self, Vector3(0.0, 0.006, 1.35), Vector3(5.60, 0.010, 0.10), _m_navy_steel, false)
	_add_box(self, Vector3(0.0, 0.006, 4.90), Vector3(5.60, 0.010, 0.10), _m_navy_steel, false)

	# Lower Maritime-Navy Wall Dado & Energy-Orange Corporate Stripe (Y = 0.0..1.08m)
	_add_box(self, Vector3(0.0, 0.52, -hd + 0.025), Vector3(ROOM_W - 0.1, 1.04, 0.05), _m_navy_steel, false)
	_add_box(self, Vector3(0.0, 1.06, -hd + 0.032), Vector3(ROOM_W - 0.1, 0.06, 0.06), _m_orange_accent, false)
	_add_box(self, Vector3(-hw + 0.025, 0.52, 0.0), Vector3(0.05, 1.04, ROOM_D - 0.1), _m_navy_steel, false)
	_add_box(self, Vector3(-hw + 0.032, 1.06, 0.0), Vector3(0.06, 0.06, ROOM_D - 0.1), _m_orange_accent, false)
	_add_box(self, Vector3( hw - 0.025, 0.52, 0.0), Vector3(0.05, 1.04, ROOM_D - 0.1), _m_navy_steel, false)
	_add_box(self, Vector3( hw - 0.032, 1.06, 0.0), Vector3(0.06, 0.06, ROOM_D - 0.1), _m_orange_accent, false)
	# South dado split around glass exit door opening X[-1.43..+1.43] so door leaves stay cleanly visible
	_add_box(self, Vector3(-5.69, 0.52,  hd - 0.025), Vector3(8.52, 1.04, 0.05), _m_navy_steel, false)
	_add_box(self, Vector3( 5.69, 0.52,  hd - 0.025), Vector3(8.52, 1.04, 0.05), _m_navy_steel, false)
	_add_box(self, Vector3(-5.69, 1.06,  hd - 0.032), Vector3(8.52, 0.06, 0.06), _m_orange_accent, false)
	_add_box(self, Vector3( 5.69, 1.06,  hd - 0.032), Vector3(8.52, 0.06, 0.06), _m_orange_accent, false)

	# Structural Architectural Columns Framing Central North-South Gallery (X = +-1.45, Z = -6.70)
	for cx: float in [-1.45, 1.45]:
		_add_box(self, Vector3(cx, ROOM_H * 0.5, -6.75), Vector3(0.32, ROOM_H, 0.36), _m_navy_steel, true)
		_add_box(self, Vector3(cx, ROOM_H * 0.5, -6.56), Vector3(0.08, ROOM_H - 0.2, 0.04), _m_orange_accent, false)

	# Modern Acoustic Ceiling Grid Beams & Recessed Emissive LED Troffers (0 extra lights!)
	for bx: float in [-6.5, -1.5, 3.5, 8.0]:
		_add_box(self, Vector3(bx, ROOM_H - 0.09, 0.0), Vector3(0.18, 0.18, ROOM_D), _m_navy_steel, false)
	for bz: float in [-3.5, 0.5, 4.2]:
		_add_box(self, Vector3(0.0, ROOM_H - 0.08, bz), Vector3(ROOM_W, 0.18, 0.18), _m_navy_steel, false)

	var led_coords: Array[Vector2] = [
		Vector2(-5.5, -4.6), Vector2(-5.5, -1.4),
		Vector2(0.0, -3.0), Vector2(0.0, 3.1),
		Vector2(5.6, -4.6), Vector2(5.6, -1.8),
		Vector2(6.6, 2.6), Vector2(6.6, 5.0),
		Vector2(-5.5, 4.0),
	]
	for lp: Vector2 in led_coords:
		_add_box(self, Vector3(lp.x, ROOM_H - 0.04, lp.y), Vector3(1.90, 0.06, 0.52), _m_dark_charcoal, false)
		_add_box(self, Vector3(lp.x, ROOM_H - 0.06, lp.y), Vector3(1.76, 0.03, 0.38), _m_led_white, false)

	# Twin South Coastal Daylight Windows Merged into 1 Shared Scenic Shader Mesh (1 DC!)
	_build_merged_south_windows()


func _build_merged_south_windows() -> void:
	var hd := ROOM_D * 0.5
	var win_xs: Array[float] = [-6.00, 6.80]
	var win_w := 3.40
	var win_h := 1.48
	var win_y := 2.08
	var win_z := hd - 0.06

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for wx: float in win_xs:
		# Recessed window framing (batched into _m_brushed_steel)
		_add_box(self, Vector3(wx, win_y + win_h * 0.5 + 0.05, win_z - 0.04), Vector3(win_w + 0.18, 0.10, 0.14), _m_brushed_steel, false)
		_add_box(self, Vector3(wx, win_y - win_h * 0.5 - 0.05, win_z - 0.05), Vector3(win_w + 0.24, 0.10, 0.18), _m_brushed_steel, false)
		_add_box(self, Vector3(wx - win_w * 0.5 - 0.05, win_y, win_z - 0.04), Vector3(0.10, win_h, 0.14), _m_brushed_steel, false)
		_add_box(self, Vector3(wx + win_w * 0.5 + 0.05, win_y, win_z - 0.04), Vector3(0.10, win_h, 0.14), _m_brushed_steel, false)
		_add_box(self, Vector3(wx, win_y, win_z - 0.04), Vector3(0.05, win_h, 0.06), _m_brushed_steel, false)

		# Quad facing -Z into the room
		var x0 := wx + win_w * 0.5
		var x1 := wx - win_w * 0.5
		var y0 := win_y + win_h * 0.5
		var y1 := win_y - win_h * 0.5
		var p00 := Vector3(x0, y0, win_z)
		var p10 := Vector3(x1, y0, win_z)
		var p01 := Vector3(x0, y1, win_z)
		var p11 := Vector3(x1, y1, win_z)

		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(p00)
		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p10)
		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(p11)

		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(p00)
		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(p11)
		st.set_normal(Vector3(0.0, 0.0, -1.0))
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(p01)

	var wmesh := st.commit()
	wmesh.surface_set_material(0, InteriorVisualUtils.get_scenic_window_mat(0))
	var wmi := MeshInstance3D.new()
	wmi.name = "MergedScenicWindows"
	wmi.set_meta("no_batch", true)
	wmi.mesh = wmesh
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wmi)
	_custom_meshes.append(wmi)


func _build_spawn_and_south_entrance() -> void:
	# SpawnPoint at (0.0, 0.0, 5.4) facing -Z directly toward 3D Rig Sandtable & SCADA Wall!
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = SPAWN_POS
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	var hd := ROOM_D * 0.5
	# Modern Glass & Navy-Aluminum Double Entrance Door at Z = +6.88 (3 perimeter frame jambs/header + center mullion)
	_add_box(self, Vector3(0.0, 2.655, hd - 0.08), Vector3(2.86, 0.21, 0.16), _m_navy_steel, false, "ExitDoorFrame")
	_add_box(self, Vector3(-1.355, 1.275, hd - 0.08), Vector3(0.15, 2.55, 0.16), _m_navy_steel, false)
	_add_box(self, Vector3( 1.355, 1.275, hd - 0.08), Vector3(0.15, 2.55, 0.16), _m_navy_steel, false)
	_add_box(self, Vector3(0.0, 1.275, hd - 0.08), Vector3(0.08, 2.55, 0.16), _m_navy_steel, false)
	_add_box(self, Vector3(-0.66, 1.30, hd - 0.12), Vector3(1.22, 2.50, 0.06), _m_glass_clear, false)
	_add_box(self, Vector3( 0.66, 1.30, hd - 0.12), Vector3(1.22, 2.50, 0.06), _m_glass_clear, false)
	_add_box(self, Vector3(-0.66, 0.42, hd - 0.13), Vector3(1.24, 0.72, 0.07), _m_navy_steel, false)
	_add_box(self, Vector3( 0.66, 0.42, hd - 0.13), Vector3(1.24, 0.72, 0.07), _m_navy_steel, false)
	# Vertical brushed stainless pull handles & glowing green EXIT sign above entrance
	_add_box(self, Vector3(-0.14, 1.15, hd - 0.18), Vector3(0.05, 0.64, 0.06), _m_brushed_steel, false)
	_add_box(self, Vector3( 0.14, 1.15, hd - 0.18), Vector3(0.05, 0.64, 0.06), _m_brushed_steel, false)
	_add_box(self, Vector3(0.0, 2.98, hd - 0.10), Vector3(0.92, 0.22, 0.08), _m_dark_charcoal, false)
	_add_box(self, Vector3(0.0, 2.98, hd - 0.14), Vector3(0.78, 0.14, 0.03), _m_exit_green, false)


# ==============================================================================
# 2. ZONE 1: RECEPTION LOBBY & 3D OFFSHORE RIG + SUBSEA RESERVOIR SANDTABLE
# ==============================================================================
func _build_zone1_reception_and_rig_sandtable() -> void:
	# Centerpiece: Illuminated Glass-Topped 3D Rig + Subsea Reservoir Sandtable (X[-1.6..+1.6], Z[+2.25..+3.95])
	var st_root := Node3D.new()
	st_root.name = "OffshoreRigSandtable"
	st_root.position = Vector3(0.0, 0.0, 3.10)
	add_child(st_root)

	# Heavy navy-steel & teak architectural base plinth + solid collider
	_add_box(st_root, Vector3(0.0, 0.11, 0.0), Vector3(3.16, 0.22, 1.66), _m_navy_steel, true, "SandtableBase")
	_add_box(st_root, Vector3(0.0, 0.48, 0.0), Vector3(2.96, 0.52, 1.48), _m_dark_charcoal, true)
	# Glowing cyan rim collar & teak handrail bumper around display table
	_add_box(st_root, Vector3(0.0, 0.76, 0.0), Vector3(3.24, 0.06, 1.74), _m_wood_teak, false)
	_add_box(st_root, Vector3(0.0, 0.72, 0.84), Vector3(3.18, 0.03, 0.04), _m_glow_cyan, false)
	_add_box(st_root, Vector3(0.0, 0.72, -0.84), Vector3(3.18, 0.03, 0.04), _m_glow_cyan, false)

	# Subsea Geological Oil-Bearing Strata Cutaway visible on South & North flanks (Y = 0.24..0.70)
	for sz_side: float in [-0.75, 0.75]:
		# Deep basement granite layer
		_add_box(st_root, Vector3(0.0, 0.30, sz_side), Vector3(2.74, 0.11, 0.04), _m_navy_steel, false)
		# Illuminated amber Miocene/Oligocene oil-bearing reservoir anticline (no vertical overlap!)
		_add_box(st_root, Vector3(-0.35, 0.42, sz_side), Vector3(1.65, 0.12, 0.05), _m_glow_amber, false)
		_add_box(st_root, Vector3(-0.55, 0.525, sz_side), Vector3(0.95, 0.08, 0.05), _m_orange_accent, false)
		# Marine shale seal & seabed coral layer
		_add_box(st_root, Vector3(0.0, 0.62, sz_side), Vector3(2.74, 0.09, 0.04), _m_brushed_steel, false)
		# Vertical red-orange drill conductor casing descending into reservoir trap
		_add_box(st_root, Vector3(-0.68, 0.54, sz_side + (0.015 if sz_side > 0.0 else -0.015)), Vector3(0.04, 0.38, 0.03), _m_red_accent, false)

	# Glowing Ocean Surface Plate atop Sandtable (Y = 0.79)
	_add_box(st_root, Vector3(0.0, 0.80, 0.0), Vector3(2.96, 0.03, 1.48), _m_glow_cyan, false)

	# 3D Miniature Offshore Rig "DAI HUNG-TS" at (-0.68, 0.81, 0.0)
	var rig := Vector3(-0.68, 0.81, 0.0)
	for lx: float in [-0.22, 0.22]:
		for lz: float in [-0.18, 0.18]:
			_add_cyl(st_root, rig + Vector3(lx, 0.16, lz), 0.024, 0.030, 0.32, _m_orange_accent, false, 8)
	# 2-tier steel platform deck + living quarters module + helideck
	_add_box(st_root, rig + Vector3(0.0, 0.24, 0.0), Vector3(0.62, 0.05, 0.48), _m_navy_steel, false)
	_add_box(st_root, rig + Vector3(0.0, 0.32, 0.0), Vector3(0.56, 0.04, 0.44), _m_brushed_steel, false)
	_add_box(st_root, rig + Vector3(-0.16, 0.41, -0.08), Vector3(0.22, 0.14, 0.22), _m_wall_white, false)
	_add_cyl(st_root, rig + Vector3(-0.24, 0.49, 0.12), 0.12, 0.12, 0.02, _m_exit_green, false, 12)
	# Tall tapered drilling derrick tower + crown block
	_add_cyl(st_root, rig + Vector3(0.06, 0.56, 0.0), 0.028, 0.075, 0.46, _m_brushed_steel, false, 8)
	_add_box(st_root, rig + Vector3(0.06, 0.80, 0.0), Vector3(0.08, 0.04, 0.08), _m_orange_accent, false)
	# Angled flare boom + live-pulsing flare tip (_m_flare_glow!)
	var boom := _add_box(st_root, rig + Vector3(0.38, 0.44, -0.14), Vector3(0.46, 0.024, 0.024), _m_orange_accent, false)
	boom.rotation.z = 0.34
	boom.rotation.y = 0.26
	_add_cyl(st_root, rig + Vector3(0.58, 0.53, -0.20), 0.012, 0.040, 0.09, _m_flare_glow, false, 8)

	# Subsea Export Pipeline & Yellow-Orange SPM Mooring Buoy connecting Rig to FSO Tanker
	_add_box(st_root, Vector3(-0.12, 0.825, 0.12), Vector3(1.12, 0.024, 0.028), _m_orange_accent, false)
	_add_cyl(st_root, Vector3(0.44, 0.84, 0.12), 0.065, 0.065, 0.06, _m_orange_accent, false, 10)
	_add_box(st_root, Vector3(0.64, 0.83, 0.06), Vector3(0.42, 0.020, 0.022), _m_glow_amber, false)

	# 3D Miniature FSO Tanker "FSO Truong Sa-01" at (+0.96, 0.82, -0.02)
	var fso := Vector3(0.96, 0.82, -0.02)
	_add_box(st_root, fso + Vector3(0.0, 0.055, 0.0), Vector3(0.76, 0.09, 0.24), _m_navy_steel, false)
	_add_box(st_root, fso + Vector3(0.0, 0.018, 0.0), Vector3(0.78, 0.028, 0.25), _m_red_accent, false)
	_add_box(st_root, fso + Vector3(0.30, 0.14, 0.0), Vector3(0.14, 0.11, 0.20), _m_wall_white, false)
	_add_box(st_root, fso + Vector3(0.32, 0.22, 0.0), Vector3(0.05, 0.06, 0.05), _m_orange_accent, false)
	_add_box(st_root, fso + Vector3(-0.10, 0.11, 0.0), Vector3(0.38, 0.024, 0.08), _m_brushed_steel, false)

	# Illuminated Transparent Glass Hood Covering the 3D Rig & FSO Display (Y = 0.80..1.72)
	_add_box(st_root, Vector3(0.0, 1.26, 0.76), Vector3(3.04, 0.92, 0.025), _m_glass_clear, false)
	_add_box(st_root, Vector3(0.0, 1.26, -0.76), Vector3(3.04, 0.92, 0.025), _m_glass_clear, false)
	_add_box(st_root, Vector3(-1.52, 1.26, 0.0), Vector3(0.025, 0.92, 1.52), _m_glass_clear, false)
	_add_box(st_root, Vector3( 1.52, 1.26, 0.0), Vector3(0.025, 0.92, 1.52), _m_glass_clear, false)
	_add_box(st_root, Vector3(0.0, 1.72, 0.0), Vector3(3.08, 0.025, 1.56), _m_glass_clear, false)
	for cx: float in [-1.52, 1.52]:
		for cz: float in [-0.76, 0.76]:
			_add_box(st_root, Vector3(cx, 1.26, cz), Vector3(0.045, 0.94, 0.045), _m_brushed_steel, false)

	# Reception / Admin Desk (SW Lobby flank, X = -4.40, Z = +4.95) + Seated Chair for "og_admin_desk"
	var adm := Vector3(-4.40, 0.0, 4.95)
	_add_box(self, adm + Vector3(0.0, 0.39, 0.0), Vector3(2.00, 0.78, 0.80), _m_navy_steel, true, "AdminReceptionDesk")
	_add_box(self, adm + Vector3(0.0, 0.80, 0.0), Vector3(2.08, 0.05, 0.88), _m_wood_teak, false)
	_add_box(self, adm + Vector3(0.0, 0.42, -0.41), Vector3(1.88, 0.08, 0.03), _m_orange_accent, false)
	# Monitor, brushed-steel neck stand, visitor logbook & desk flag
	_add_box(self, adm + Vector3(-0.36, 0.85, 0.06), Vector3(0.08, 0.06, 0.08), _m_brushed_steel, false)
	_add_box(self, adm + Vector3(-0.36, 1.02, 0.06), Vector3(0.48, 0.32, 0.04), _m_dark_charcoal, false)
	_add_box(self, adm + Vector3(-0.36, 1.02, 0.085), Vector3(0.42, 0.26, 0.015), _m_glow_cyan, false)
	_add_box(self, adm + Vector3( 0.42, 0.84, -0.08), Vector3(0.38, 0.04, 0.28), _m_wall_white, false)
	_build_office_chair(Vector3(-4.40, 0.0, 5.82), 0.0)

	# SW Reception Lounge Sofa & Coffee Table (X[-9.1..-6.9], Z[+4.1..+6.2])
	_add_box(self, Vector3(-8.00, 0.24, 5.75), Vector3(2.20, 0.44, 0.86), _m_dark_charcoal, true, "ReceptionSofa")
	_add_box(self, Vector3(-8.00, 0.64, 6.08), Vector3(2.20, 0.44, 0.20), _m_navy_steel, false)
	_add_box(self, Vector3(-8.00, 0.22, 4.45), Vector3(1.20, 0.44, 0.64), _m_wood_teak, true, "ReceptionCoffeeTable")
	_add_box(self, Vector3(-8.00, 0.46, 4.45), Vector3(0.46, 0.03, 0.32), _m_orange_accent, false)


# ==============================================================================
# 3. ZONE 2: CENTRAL SCADA OPERATIONS ROOM (X[-9.5..-1.5], Z[-6.5..+1.0])
# ==============================================================================
func _build_zone2_scada_operations_room() -> void:
	# Curved SCADA Video Wall Chassis along North-West Wall (X = -5.50, Z = -6.54)
	var wall_center := Vector3(-5.50, 0.0, -6.54)
	_add_box(self, wall_center + Vector3(0.0, 0.55, 0.0), Vector3(6.24, 1.10, 0.64), _m_dark_charcoal, true, "SCADAWallCredenza")
	_add_box(self, wall_center + Vector3(0.0, 2.26, -0.22), Vector3(6.20, 2.34, 0.14), _m_dark_charcoal, false)
	_add_box(self, wall_center + Vector3(0.0, 1.12, 0.29), Vector3(6.28, 0.05, 0.08), _m_orange_accent, false)
	_add_box(self, wall_center + Vector3(0.0, 3.44, 0.18), Vector3(6.28, 0.10, 0.34), _m_navy_steel, false)
	_add_box(self, wall_center + Vector3(0.0, 3.38, 0.33), Vector3(6.14, 0.035, 0.05), _m_glow_cyan, false)

	# Pre-allocate Pure CPU 512x256 SCADA Image & ImageTexture (0 SubViewport!)
	_scada_bg = _build_scada_template()
	_scada_img = Image.create(SCADA_W, SCADA_H, false, Image.FORMAT_RGBA8)
	_scada_img.copy_from(_scada_bg)
	_scada_tex = ImageTexture.create_from_image(_scada_img)
	_owned_textures.append(_scada_tex)

	_scada_mat = StandardMaterial3D.new()
	_scada_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_scada_mat.albedo_color = Color.WHITE
	_scada_mat.albedo_texture = _scada_tex
	_scada_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_track_mat(_scada_mat)

	# Smooth 6-Segment Curved SCADA Wall Screen ArrayMesh (1 DC, cast_shadow = OFF!)
	var smesh := _build_curved_screen_mesh(5.80, 2.12, 0.26, 6)
	smesh.surface_set_material(0, _scada_mat)
	var smi := MeshInstance3D.new()
	smi.name = "CurvedSCADAWallDisplay"
	smi.set_meta("no_batch", true)
	smi.mesh = smesh
	smi.position = Vector3(-5.50, 2.26, -6.38)
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smi)
	_scada_mesh = smi
	_custom_meshes.append(smi)

	# Twin Ergonomic Operator Consoles with Dual Monitors + Swivel Chairs ("og_scada_1", "og_scada_2")
	_build_scada_console(Vector3(-6.85, 0.0, -3.15), -0.06, "SCADAConsole_1")
	_build_scada_console(Vector3(-4.15, 0.0, -3.15),  0.06, "SCADAConsole_2")
	_build_office_chair(Vector3(-6.85, 0.0, -2.18), 0.0)
	_build_office_chair(Vector3(-4.15, 0.0, -2.18), 0.0)

	# Encrypted Telemetry & RTU Server Rack against West Wall (X = -9.50, Z = -3.40)
	var srv := Vector3(-9.50, 0.0, -3.40)
	_add_box(self, srv + Vector3(0.0, 1.15, 0.0), Vector3(0.76, 2.30, 1.80), _m_dark_charcoal, true, "SCADAServerRack")
	_add_box(self, srv + Vector3(0.39, 1.85, -0.45), Vector3(0.03, 0.06, 0.64), _m_exit_green, false)
	_add_box(self, srv + Vector3(0.39, 1.65, -0.45), Vector3(0.03, 0.06, 0.64), _m_glow_cyan, false)
	_add_box(self, srv + Vector3(0.39, 1.45,  0.45), Vector3(0.03, 0.06, 0.64), _m_glow_amber, false)
	_add_box(self, srv + Vector3(0.39, 1.25,  0.45), Vector3(0.03, 0.06, 0.64), _m_exit_green, false)


func _build_scada_console(pos: Vector3, yaw: float, node_name: String) -> void:
	var c := Node3D.new()
	c.name = node_name
	c.position = pos
	c.rotation.y = yaw
	add_child(c)

	_add_box(c, Vector3(0.0, 0.39, 0.0), Vector3(1.90, 0.78, 0.86), _m_navy_steel, true)
	_add_box(c, Vector3(0.0, 0.80, 0.0), Vector3(1.96, 0.05, 0.92), _m_dark_charcoal, false)
	_add_box(c, Vector3(0.0, 0.83, 0.36), Vector3(1.88, 0.025, 0.06), _m_orange_accent, false)
	# Twin angled desktop SCADA monitors facing +Z toward seated operator
	for mx: float in [-0.46, 0.46]:
		var mon := Node3D.new()
		mon.position = Vector3(mx, 1.06, -0.20)
		mon.rotation.y = -0.14 if mx > 0.0 else 0.14
		c.add_child(mon)
		_add_box(mon, Vector3(0.0, -0.18, 0.0), Vector3(0.08, 0.16, 0.08), _m_brushed_steel, false)
		_add_box(mon, Vector3(0.0, 0.0, 0.0), Vector3(0.68, 0.42, 0.045), _m_dark_charcoal, false)
		_add_box(mon, Vector3(0.0, 0.0, 0.028), Vector3(0.62, 0.36, 0.015), _m_glow_cyan if mx < 0.0 else _m_glow_amber, false)
	# Keyboard deck + protected red ESD emergency mushroom switch
	_add_box(c, Vector3(-0.18, 0.84, 0.16), Vector3(0.56, 0.03, 0.22), _m_brushed_steel, false)
	_add_box(c, Vector3( 0.62, 0.86, 0.14), Vector3(0.18, 0.08, 0.18), _m_orange_accent, false)
	_add_cyl(c, Vector3( 0.62, 0.92, 0.14), 0.048, 0.048, 0.05, _m_red_accent, false, 10)


func _build_curved_screen_mesh(width: float, height: float, bow_depth: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_w := width * 0.5
	var half_h := height * 0.5
	for i in range(segs):
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var t0 := u0 * 2.0 - 1.0 # -1 .. +1
		var t1 := u1 * 2.0 - 1.0
		var x0 := t0 * half_w
		var x1 := t1 * half_w
		var z0 := t0 * t0 * bow_depth
		var z1 := t1 * t1 * bow_depth
		var n0 := Vector3(-t0 * 0.24, 0.0, 1.0).normalized()
		var n1 := Vector3(-t1 * 0.24, 0.0, 1.0).normalized()

		var p00 := Vector3(x0,  half_h, z0)
		var p10 := Vector3(x1,  half_h, z1)
		var p01 := Vector3(x0, -half_h, z0)
		var p11 := Vector3(x1, -half_h, z1)

		st.set_normal(n0)
		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(p00)
		st.set_normal(n1)
		st.set_uv(Vector2(u1, 0.0))
		st.add_vertex(p10)
		st.set_normal(n1)
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(p11)

		st.set_normal(n0)
		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(p00)
		st.set_normal(n1)
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(p11)
		st.set_normal(n0)
		st.set_uv(Vector2(u0, 1.0))
		st.add_vertex(p01)
	return st.commit()


# ==============================================================================
# 4. ZONE 3: GEOLOGY & CORE-SAMPLE LAB (X[+1.5..+9.5], Z[-6.5..-0.5])
# ==============================================================================
func _build_zone3_geology_and_core_lab() -> void:
	# North-East Wall: Illuminated Nam Con Son Basin Geological Seismic Chart (512x256 CPU ImageTexture, 1 DC!)
	var chart_pos := Vector3(5.50, 2.24, -6.86)
	_add_box(self, Vector3(5.50, 0.42, -6.58), Vector3(3.60, 0.84, 0.52), _m_navy_steel, true, "GeologyCredenza")
	_add_box(self, Vector3(5.50, 0.85, -6.58), Vector3(3.66, 0.04, 0.56), _m_brushed_steel, false)
	_add_box(self, chart_pos + Vector3(0.0, 0.0, -0.02), Vector3(3.72, 1.90, 0.08), _m_dark_charcoal, false)
	_add_box(self, chart_pos + Vector3(0.0,  0.97, 0.01), Vector3(3.76, 0.05, 0.10), _m_orange_accent, false)
	_add_box(self, chart_pos + Vector3(0.0, -0.97, 0.01), Vector3(3.76, 0.05, 0.10), _m_brushed_steel, false)

	var geo_img := _build_geology_seismic_chart_image()
	_geo_tex = ImageTexture.create_from_image(geo_img)
	_owned_textures.append(_geo_tex)

	_geo_mat = StandardMaterial3D.new()
	_geo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_geo_mat.albedo_color = Color.WHITE
	_geo_mat.albedo_texture = _geo_tex
	_geo_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_track_mat(_geo_mat)

	var gq := QuadMesh.new()
	gq.size = Vector2(3.52, 1.74)
	gq.material = _geo_mat
	var gmi := MeshInstance3D.new()
	gmi.name = "NamConSonSeismicChart"
	gmi.set_meta("no_batch", true)
	gmi.mesh = gq
	gmi.position = chart_pos + Vector3(0.0, 0.0, 0.04)
	gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gmi)
	_geo_mesh = gmi
	_custom_meshes.append(gmi)

	# Microscope & Core-Analysis Workbench (Center of Lab, X = +4.65, Z = -3.65) + Chair ("og_geology_desk")
	var bench := Vector3(4.65, 0.0, -3.65)
	_add_box(self, bench + Vector3(0.0, 0.42, 0.0), Vector3(2.40, 0.84, 0.96), _m_navy_steel, true, "GeologyLabBench")
	_add_box(self, bench + Vector3(0.0, 0.86, 0.0), Vector3(2.48, 0.05, 1.04), _m_brushed_steel, false)
	# Twin laboratory microscopes + core-analysis specimen tray + porosity analyzer screen
	for mx: float in [-0.68, 0.08]:
		var ms := bench + Vector3(mx, 0.885, -0.05)
		_add_box(self, ms + Vector3(0.0, 0.025, 0.0), Vector3(0.22, 0.05, 0.28), _m_dark_charcoal, false)
		_add_box(self, ms + Vector3(0.0, 0.16, -0.08), Vector3(0.06, 0.24, 0.07), _m_wall_white, false)
		var tube := _add_cyl(self, ms + Vector3(0.0, 0.26, 0.02), 0.022, 0.026, 0.22, _m_brushed_steel, false, 10)
		tube.rotation.x = 0.42
		_add_box(self, ms + Vector3(0.0, 0.11, 0.03), Vector3(0.14, 0.02, 0.14), _m_glow_cyan, false)
	# Digital analyzer terminal on East end of bench
	_add_box(self, bench + Vector3(0.84, 1.06, -0.14), Vector3(0.46, 0.34, 0.05), _m_dark_charcoal, false)
	_add_box(self, bench + Vector3(0.84, 1.06, -0.11), Vector3(0.40, 0.28, 0.015), _m_glow_amber, false)
	_build_office_chair(Vector3(4.65, 0.0, -2.62), 0.0)

	# Steel Core-Sample Racks along East Wall (X = +9.18, Z = -4.65 & -2.35) + MultiMesh Cylindrical Rock Cores (1 DC!)
	var core_xforms: Array[Transform3D] = []
	var core_cols := PackedColorArray()
	var strata_palette: Array[Color] = [
		Color(0.76, 0.62, 0.38), # Miocene oil sandstone
		Color(0.32, 0.35, 0.40), # Marine caprock shale
		Color(0.84, 0.78, 0.62), # Porous carbonate limestone
		Color(0.48, 0.38, 0.30), # Oligocene dark siltstone
		Color(0.58, 0.56, 0.54), # Fractured granite basement
		Color(0.92, 0.56, 0.18), # Oil-stained core sample
	]

	for rack_idx in range(2):
		var rz: float = -4.65 if rack_idx == 0 else -2.35
		var rc := Vector3(9.18, 0.0, rz)
		# Physics collider for rack bay
		var rb := StaticBody3D.new()
		rb.name = "CoreSampleRackCollider_%d" % rack_idx
		rb.position = rc + Vector3(0.0, 1.05, 0.0)
		rb.collision_layer = 1
		rb.collision_mask = 0
		var rcs := CollisionShape3D.new()
		var rbs := BoxShape3D.new()
		rbs.size = Vector3(0.76, 2.10, 1.80)
		rcs.shape = rbs
		rb.add_child(rcs)
		add_child(rb)

		# 4 Brushed steel uprights + 3 horizontal specimen shelves + orange depth-index rail
		for ux: float in [-0.34, 0.34]:
			for uz: float in [-0.84, 0.84]:
				_add_box(self, rc + Vector3(ux, 1.05, uz), Vector3(0.06, 2.10, 0.06), _m_brushed_steel, false)
		for tier_i in range(3):
			var ty: float = 0.42 + float(tier_i) * 0.62
			_add_box(self, rc + Vector3(0.0, ty, 0.0), Vector3(0.70, 0.04, 1.76), _m_navy_steel, false)
			_add_box(self, rc + Vector3(-0.35, ty, 0.0), Vector3(0.03, 0.05, 1.76), _m_orange_accent, false)
			# 5 cylindrical geological rock cores lying horizontally on each shelf
			for ci in range(5):
				var cz := rz - 0.64 + float(ci) * 0.32
				var core_basis := Basis(Vector3.FORWARD, PI * 0.5).scaled_local(Vector3(0.11, 0.54, 0.11))
				core_xforms.append(Transform3D(core_basis, Vector3(9.14, ty + 0.075, cz)))
				core_cols.append(strata_palette[(rack_idx * 5 + tier_i * 3 + ci) % strata_palette.size()])

	# Plus 3 core specimens placed on the geology microscope bench for inspection!
	for bi in range(3):
		var b_basis := Basis(Vector3.FORWARD, PI * 0.5).scaled_local(Vector3(0.09, 0.36, 0.09))
		core_xforms.append(Transform3D(b_basis, bench + Vector3(-0.30 + float(bi) * 0.36, 0.93, 0.24)))
		core_cols.append(strata_palette[(bi * 2) % strata_palette.size()])

	_create_core_samples_multimesh(core_xforms, core_cols)


func _create_core_samples_multimesh(xforms: Array[Transform3D], colors: PackedColorArray) -> void:
	if xforms.is_empty():
		return
	var cm := CylinderMesh.new()
	cm.top_radius = 0.50
	cm.bottom_radius = 0.50
	cm.height = 1.0
	cm.radial_segments = 10

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.78
	mat.metallic = 0.05
	_track_mat(mat)
	cm.material = mat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = cm
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "CoreSamplesMM"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_core_samples_mm = mmi


# ==============================================================================
# 5. ZONE 4: BRANCH DIRECTOR'S OFFICE (X[+3.5..+9.5], Z[+0.5..+6.5])
# ==============================================================================
func _build_zone4_director_office() -> void:
	# Semi-Glass Architectural Partition separating Zone 4 from Geology Lab (Z=+0.50) and Lobby (X=+3.50)
	# North Glass Partition (Z = +0.50, X[+3.43..+10.00] capping corner cleanly without 7cm overlap)
	_add_box(self, Vector3(6.715, 0.52, 0.50), Vector3(6.57, 1.04, 0.14), _m_navy_steel, true, "DirectorWallNorthDado")
	_add_box(self, Vector3(6.71, 1.06, 0.50), Vector3(6.58, 0.05, 0.16), _m_wood_teak, false)
	_add_box(self, Vector3(6.75, 2.08, 0.50), Vector3(6.40, 2.00, 0.04), _m_glass_clear, true)
	_add_box(self, Vector3(6.715, 3.34, 0.50), Vector3(6.57, 0.52, 0.14), _m_navy_steel, false)
	for mx: float in [5.10, 6.75, 8.40]:
		_add_box(self, Vector3(mx, 2.08, 0.50), Vector3(0.07, 2.04, 0.10), _m_brushed_steel, false)

	# West Glass Partition (X = +3.50, Z[+0.57..+7.00]) with Wide 2.0m Open Walkable Doorway at Z[+1.25..+3.25]!
	# North stub Z[+0.57..+1.21] (trimmed 7cm at corner & flush to doorway post, with matching teak dado rail!)
	_add_box(self, Vector3(3.50, 0.52, 0.89), Vector3(0.14, 1.04, 0.64), _m_navy_steel, true, "DirectorWallWestN")
	_add_box(self, Vector3(3.50, 1.06, 0.895), Vector3(0.16, 0.05, 0.63), _m_wood_teak, false)
	_add_box(self, Vector3(3.50, 2.08, 0.89), Vector3(0.04, 2.00, 0.64), _m_glass_clear, true)
	_add_box(self, Vector3(3.50, 3.34, 0.89), Vector3(0.14, 0.52, 0.64), _m_navy_steel, false)
	# South glass wall Z[+3.25..+7.00]
	_add_box(self, Vector3(3.50, 0.52, 5.125), Vector3(0.14, 1.04, 3.75), _m_navy_steel, true, "DirectorWallWestS")
	_add_box(self, Vector3(3.50, 1.06, 5.125), Vector3(0.16, 0.05, 3.75), _m_wood_teak, false)
	_add_box(self, Vector3(3.50, 2.08, 5.125), Vector3(0.04, 2.00, 3.68), _m_glass_clear, true)
	_add_box(self, Vector3(3.50, 3.34, 5.125), Vector3(0.14, 0.52, 3.75), _m_navy_steel, false)
	_add_box(self, Vector3(3.50, 2.08, 5.12), Vector3(0.10, 2.04, 0.07), _m_brushed_steel, false)
	# Doorway framing posts & transom header (Z[+1.25..+3.25], open floor-to-2.55m!)
	_add_box(self, Vector3(3.50, 1.28, 1.25), Vector3(0.16, 2.56, 0.08), _m_brushed_steel, false)
	_add_box(self, Vector3(3.50, 1.28, 3.25), Vector3(0.16, 2.56, 0.08), _m_brushed_steel, false)
	_add_box(self, Vector3(3.50, 3.08, 2.25), Vector3(0.14, 1.04, 2.08), _m_navy_steel, false)
	_add_box(self, Vector3(3.42, 2.68, 2.25), Vector3(0.04, 0.16, 1.56), _m_orange_accent, false)

	# Executive Teak Desk (X = +7.10, Z = +3.65, facing West -X toward office doorway)
	var desk := Vector3(7.10, 0.0, 3.65)
	_add_box(self, desk + Vector3(0.0, 0.39, 0.0), Vector3(1.10, 0.78, 2.30), _m_wood_teak, true, "DirectorExecutiveDesk")
	_add_box(self, desk + Vector3(0.0, 0.80, 0.0), Vector3(1.18, 0.05, 2.38), _m_wood_teak, false)
	_add_box(self, desk + Vector3(-0.56, 0.42, 0.0), Vector3(0.04, 0.64, 2.10), _m_navy_steel, false)
	_add_box(self, desk + Vector3(-0.58, 0.72, 0.0), Vector3(0.03, 0.04, 2.10), _m_orange_accent, false)
	# Desk leather blotter, laptop, red executive hotline phone, stacked Export Contract Folders
	_add_box(self, desk + Vector3(-0.08, 0.835, 0.0), Vector3(0.62, 0.015, 0.96), _m_dark_charcoal, false)
	_add_box(self, desk + Vector3(-0.18, 0.96, -0.42), Vector3(0.04, 0.24, 0.36), _m_dark_charcoal, false)
	_add_box(self, desk + Vector3(-0.15, 0.96, -0.42), Vector3(0.015, 0.20, 0.32), _m_glow_cyan, false)
	_add_box(self, desk + Vector3(-0.05, 0.84, -0.42), Vector3(0.24, 0.02, 0.36), _m_brushed_steel, false)
	_add_box(self, desk + Vector3( 0.16, 0.88, -0.86), Vector3(0.20, 0.10, 0.22), _m_red_accent, false)
	# Export Contract Folders stack ("HOP DONG XUAT KHAU DAU THO")
	_add_box(self, desk + Vector3(-0.04, 0.845, 0.68), Vector3(0.32, 0.04, 0.42), _m_navy_steel, false)
	_add_box(self, desk + Vector3(-0.06, 0.885, 0.66), Vector3(0.30, 0.04, 0.40), _m_orange_accent, false)
	_add_box(self, desk + Vector3(-0.05, 0.925, 0.68), Vector3(0.28, 0.03, 0.38), _m_wall_white, false)
	# Executive swivel chair behind desk for "og_director_desk" (facing West -X -> rot_y = PI * 0.5)
	_build_office_chair(Vector3(8.22, 0.0, 3.65), PI * 0.5)
	# Twin visitor chairs facing East (+X -> rot_y = -PI * 0.5)
	_build_office_chair(Vector3(5.68, 0.0, 3.00), -PI * 0.5)
	_build_office_chair(Vector3(5.68, 0.0, 4.30), -PI * 0.5)

	# South Executive Credenza & Contract Archive Cabinet (X = +6.80, Z = +6.52)
	_add_box(self, Vector3(6.80, 0.48, 6.52), Vector3(3.20, 0.96, 0.58), _m_wood_teak, true, "DirectorCredenza")
	_add_box(self, Vector3(6.80, 0.98, 6.52), Vector3(3.26, 0.04, 0.62), _m_navy_steel, false)
	for bi in range(4):
		var bx := 5.65 + float(bi) * 0.62
		_add_box(self, Vector3(bx, 1.14, 6.52), Vector3(0.42, 0.28, 0.28), _m_navy_steel if bi % 2 == 0 else _m_orange_accent, false)

	# East Wall Offshore Block Map (X = +9.88, Z = +3.65, facing -X, reusing cached art_tactical_east_sea_map.png -> 0 extra VRAM!)
	var map_pos := Vector3(9.88, 2.22, 3.65)
	_add_box(self, map_pos + Vector3(0.02, 0.0, 0.0), Vector3(0.08, 1.72, 2.96), _m_wood_teak, false)
	_add_box(self, map_pos + Vector3(0.01, 0.88, 0.0), Vector3(0.10, 0.05, 3.00), _m_orange_accent, false)

	var map_tex := WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")
	_blockmap_mat = StandardMaterial3D.new()
	_blockmap_mat.albedo_color = Color(0.95, 0.96, 0.98)
	_blockmap_mat.albedo_texture = map_tex
	_blockmap_mat.roughness = 0.42
	if map_tex != null:
		_blockmap_mat.emission_enabled = true
		_blockmap_mat.emission_texture = map_tex
		_blockmap_mat.emission_energy_multiplier = 0.14
	_track_mat(_blockmap_mat)

	var mq := QuadMesh.new()
	mq.size = Vector2(2.78, 1.56)
	mq.material = _blockmap_mat
	var mmi := MeshInstance3D.new()
	mmi.name = "OffshoreBlockWallMap"
	mmi.set_meta("no_batch", true)
	mmi.mesh = mq
	mmi.position = map_pos + Vector3(-0.035, 0.0, 0.0)
	mmi.rotation.y = -PI * 0.5
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_blockmap_mesh = mmi
	_custom_meshes.append(mmi)


func _build_office_chair(pos: Vector3, yaw: float) -> void:
	# Seat top strictly Y = 0.46m (matches seat_height = 0.46 exactly!); local -Z is forward, +Z is backrest!
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = yaw
	add_child(ch)

	_add_cyl(ch, Vector3(0.0, 0.03, 0.0), 0.26, 0.28, 0.06, _m_brushed_steel, false, 10)
	_add_cyl(ch, Vector3(0.0, 0.23, 0.0), 0.032, 0.038, 0.36, _m_brushed_steel, false, 8)
	_add_box(ch, Vector3(0.0, 0.43, 0.0), Vector3(0.48, 0.06, 0.46), _m_dark_charcoal, false)
	_add_box(ch, Vector3(0.0, 0.78, 0.21), Vector3(0.46, 0.64, 0.06), _m_navy_steel, false)
	for ax: float in [-0.24, 0.24]:
		_add_box(ch, Vector3(ax, 0.58, 0.02), Vector3(0.045, 0.045, 0.34), _m_brushed_steel, false)


# ==============================================================================
# 6. 9 NPC ACTIVITY SLOTS & 5 INTERACTABLE STATIONS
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
		"position": pos,
		"yaw": rot_y,
		"seat_height": seat_height,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float, room_action: String = "") -> void:
	var anchor := Marker3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
		"room_action": room_action if not room_action.is_empty() else action_id,
	})


func _register_slots_and_interactables() -> void:
	# Strictly 5 seated slots (seat_height = 0.46 ONLY on chairs!) + 4 standing slots (seat_height = 0.0!)
	_register_slot("og_director_desk", "read_book", Vector3(8.22, 0.0, 3.65), PI * 0.5, 0.46)
	_register_slot("og_scada_1", "type_console", Vector3(-6.85, 0.0, -2.18), 0.0, 0.46)
	_register_slot("og_scada_2", "type_console", Vector3(-4.15, 0.0, -2.18), 0.0, 0.46)
	_register_slot("og_geology_desk", "type_console", Vector3(4.65, 0.0, -2.62), 0.0, 0.46)
	_register_slot("og_admin_desk", "type_console", Vector3(-4.40, 0.0, 5.82), 0.0, 0.46)

	_register_slot("og_sandtable_n", "patrol_talk", Vector3(0.0, 0.0, 1.55), PI, 0.0)
	_register_slot("og_sandtable_w", "patrol_talk", Vector3(-2.35, 0.0, 3.10), -PI * 0.5, 0.0)
	_register_slot("og_core_rack", "examine_med", Vector3(7.85, 0.0, -3.50), -PI * 0.5, 0.0)
	_register_slot("og_scada_wall", "patrol_talk", Vector3(-5.50, 0.0, -4.75), 0.0, 0.0)

	# 5 Mandatory [E] Interactables
	_register_interactable(
		"exit_to_island",
		"[E] Ra Ngoài Đảo Trường Sa Lớn",
		EXIT_DOOR_POS,
		2.4,
		"exit_to_island"
	)
	_register_interactable(
		"open_oil_scada_terminal",
		"[E] Mở Bàn Điều Khiển SCADA Giàn Khoan ĐẠI HÙNG-TS",
		Vector3(-5.50, 1.05, -2.15),
		3.2,
		"open_oil_scada_terminal"
	)
	_register_interactable(
		"oil_hq_sandtable",
		"[E] Quan Sát Sa Bàn 3D Giàn Khoan ĐẠI HÙNG-TS & Bể Dầu Nam Côn Sơn",
		Vector3(0.0, 1.05, 3.10),
		3.2,
		"oil_hq_sandtable"
	)
	_register_interactable(
		"oil_hq_geology",
		"[E] Kiểm Tra Mẫu Lõi Địa Chất & Địa Chấn Bể Nam Côn Sơn",
		Vector3(5.60, 1.05, -3.50),
		3.2,
		"oil_hq_geology"
	)
	_register_interactable(
		"oil_hq_director_desk",
		"[E] Bàn Giám Đốc Chi Nhánh · Hồ Sơ Xuất Khẩu Dầu Thô & Quỹ Năng Lượng",
		Vector3(6.55, 1.05, 3.65),
		2.6,
		"oil_hq_director_desk"
	)


# ==============================================================================
# 7. PURE CPU 512x256 LIVE SCADA DISPLAY (@ 2 Hz) & SEISMIC GEOLOGY CHART
# ==============================================================================
func _build_scada_template() -> Image:
	var img := Image.create(SCADA_W, SCADA_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.024, 0.054, 0.102, 1.0))

	# Top Header Bar
	img.fill_rect(Rect2i(0, 0, SCADA_W, 30), Color(0.055, 0.145, 0.275, 1.0))
	img.fill_rect(Rect2i(0, 0, SCADA_W, 2), Color(0.96, 0.50, 0.12, 1.0))
	img.fill_rect(Rect2i(0, 29, SCADA_W, 2), Color(0.18, 0.78, 0.94, 1.0))
	_draw_text_5x7(img, "SCADA GIÀN KHOAN ĐẠI HÙNG-TS · LÔ 05-1A", 10, 11, 1, Color(1.0, 0.92, 0.44, 1.0))

	# Left Panel: 6-Well Production & Choke Telemetry Box
	img.fill_rect(Rect2i(8, 38, 294, 184), Color(0.036, 0.082, 0.148, 1.0))
	_draw_rect_outline(img, 8, 38, 294, 184, Color(0.14, 0.44, 0.64, 1.0))
	img.fill_rect(Rect2i(9, 39, 292, 17), Color(0.070, 0.165, 0.295, 1.0))
	_draw_text_5x7(img, "6 GIẾNG KHAI THÁC (VAN · ÁP SUẤT · BOPD)", 14, 44, 1, Color(0.72, 0.92, 1.0, 1.0))

	# Right Top Box: Total Production & FSO Tanker Fill
	img.fill_rect(Rect2i(310, 38, 194, 102), Color(0.036, 0.082, 0.148, 1.0))
	_draw_rect_outline(img, 310, 38, 194, 102, Color(0.14, 0.44, 0.64, 1.0))
	img.fill_rect(Rect2i(311, 39, 192, 17), Color(0.070, 0.165, 0.295, 1.0))
	_draw_text_5x7(img, "TỔNG SẢN LƯỢNG & KHO FSO", 316, 44, 1, Color(0.72, 0.92, 1.0, 1.0))

	# Right Bottom Box: Offshore Logistics (PSV & EC-225)
	img.fill_rect(Rect2i(310, 146, 194, 76), Color(0.036, 0.082, 0.148, 1.0))
	_draw_rect_outline(img, 310, 146, 194, 76, Color(0.14, 0.44, 0.64, 1.0))
	img.fill_rect(Rect2i(311, 147, 192, 17), Color(0.070, 0.165, 0.295, 1.0))
	_draw_text_5x7(img, "HẬU CẦN BIỂN · PSV & EC-225", 316, 152, 1, Color(0.72, 0.92, 1.0, 1.0))

	# Footer Bar
	img.fill_rect(Rect2i(0, 228, SCADA_W, 28), Color(0.050, 0.122, 0.224, 1.0))
	img.fill_rect(Rect2i(0, 228, SCADA_W, 1), Color(0.96, 0.50, 0.12, 1.0))
	_draw_text_5x7(img, "[E] MỞ BÀN SCADA · ĐIỀU TIẾT VAN · ESD · XUẤT DẦU FSO", 12, 239, 1, Color(0.56, 0.92, 1.0, 1.0))
	_draw_rect_outline(img, 0, 0, SCADA_W, SCADA_H, Color(0.20, 0.48, 0.68, 1.0))
	return img


func _render_scada_wall() -> void:
	if _scada_img == null or _scada_bg == null or _scada_tex == null:
		return
	_scada_img.copy_from(_scada_bg)
	var st := _read_live_oil_state()

	var esd_on: bool = bool(st["esd_active"])
	var blo_on: bool = bool(st["blowout_alert_active"])
	var flare_on: bool = bool(st["flare_lit"])
	var fso_off: bool = bool(st["fso_offloading"])
	var blink := (_pulse_tick % 2) == 0

	# Sync miniature sandtable rig flare glow dynamically (0 allocations!)
	if _m_flare_glow != null:
		if esd_on or not flare_on:
			_m_flare_glow.emission_energy_multiplier = 0.08
		elif blo_on:
			_m_flare_glow.emission_energy_multiplier = 4.5 if blink else 2.2
		else:
			_m_flare_glow.emission_energy_multiplier = 2.9 if blink else 2.4

	var c_white := Color(0.94, 0.97, 1.0, 1.0)
	var c_cyan := Color(0.28, 0.92, 1.0, 1.0)
	var c_green := Color(0.22, 0.96, 0.48, 1.0)
	var c_gold := Color(1.0, 0.84, 0.26, 1.0)
	var c_orange := Color(1.0, 0.52, 0.16, 1.0)
	var c_red := Color(1.0, 0.26, 0.22, 1.0)
	var c_slate := Color(0.46, 0.56, 0.66, 1.0)

	# Header Live Status Badge + Clock
	var badge_col := c_red if (esd_on or blo_on) else c_green
	var badge_bg := Color(0.48, 0.08, 0.08, 1.0) if (esd_on or blo_on) else Color(0.06, 0.28, 0.16, 1.0)
	var badge_txt := "ESD KHẨN" if esd_on else ("PHUN TRÀO!" if blo_on else "TRỰC LIVE")
	if (esd_on or blo_on) and not blink:
		badge_bg = Color(0.26, 0.05, 0.06, 1.0)
	_scada_img.fill_rect(Rect2i(346, 6, 86, 18), badge_bg)
	_draw_text_5x7(_scada_img, badge_txt, 352, 11, 1, badge_col)

	var clock_s := "08:00"
	if _game_state != null and is_instance_valid(_game_state) and _game_state.has_method("get_clock_string"):
		clock_s = str(_game_state.call("get_clock_string"))
	_draw_text_5x7(_scada_img, clock_s, 444, 11, 1, c_cyan)

	# 6-Well Live Telemetry Rows & Output Bars
	var wells: Array = st["wells"] as Array
	var max_rows := mini(wells.size(), 6)
	for wi in range(max_rows):
		var wv: Variant = wells[wi]
		if not (wv is Dictionary):
			continue
		var wd := wv as Dictionary
		var wid := str(wd.get("id", "WELL-%02d" % (wi + 1)))
		var choke := clampi(int(wd.get("choke_pct", 75)), 0, 100)
		var psi := roundi(float(wd.get("pressure_psi", 2300.0)))
		var bopd := roundi(float(wd.get("output_bopd", 1050.0)))
		var wst := str(wd.get("status", "ONLINE"))

		var ry := 62 + wi * 26
		var row_bg := Color(0.050, 0.106, 0.188, 1.0) if (wi % 2 == 0) else Color(0.038, 0.082, 0.148, 1.0)
		_scada_img.fill_rect(Rect2i(12, ry - 3, 286, 22), row_bg)

		var bar_col := c_green
		if wst == "SHUT_IN" or choke <= 0 or esd_on:
			bar_col = c_slate
		elif wst == "OVERPRESSURE" or psi >= 3050:
			bar_col = c_red if blink else c_orange
		elif choke >= 95:
			bar_col = c_gold

		_draw_text_5x7(_scada_img, wid, 16, ry + 3, 1, c_white)

		# Horizontal well output bar (max 1850 BOPD -> 108px wide)
		var bar_x := 68
		var bar_w := 102
		_scada_img.fill_rect(Rect2i(bar_x, ry + 2, bar_w, 10), Color(0.08, 0.14, 0.22, 1.0))
		var fill_ratio := clampf(float(bopd) / 1850.0, 0.0, 1.0)
		var fill_px := int(round(fill_ratio * float(bar_w)))
		if fill_px > 0:
			_scada_img.fill_rect(Rect2i(bar_x, ry + 2, fill_px, 10), bar_col)
		_draw_rect_outline(_scada_img, bar_x, ry + 2, bar_w, 10, Color(0.18, 0.36, 0.52, 1.0))

		_draw_text_5x7(_scada_img, "%3d%% %4dP %4d" % [choke, psi, bopd], 176, ry + 3, 1, bar_col if wst != "ONLINE" else c_gold)

	# Right Top Box: Total BOPD + Flare + FSO Fill Gauge
	var total_bopd := roundi(float(st["daily_bopd_total"]))
	_draw_text_5x7(_scada_img, "BOPD: %d" % total_bopd, 318, 63, 2, c_gold if not esd_on else c_red)
	var flr_s := "ĐUỐC: CHÁY" if (flare_on and not esd_on) else "ĐUỐC: TẮT"
	_draw_text_5x7(_scada_img, "%s | %d/6 GIẾNG" % [flr_s, int(st["online_cnt"])], 318, 84, 1, c_orange if (flare_on and not esd_on) else c_slate)

	var fso_pct := clampf(float(st["fso_cargo_pct"]), 0.0, 100.0)
	var fso_lbl := "FSO: %.1f%% %s" % [fso_pct, "(XUẤT)" if fso_off else ""]
	_draw_text_5x7(_scada_img, fso_lbl, 318, 100, 1, c_cyan if not fso_off else c_green)
	_scada_img.fill_rect(Rect2i(318, 112, 178, 10), Color(0.08, 0.14, 0.22, 1.0))
	var fso_px := int(round((fso_pct / 100.0) * 178.0))
	if fso_px > 0:
		var fso_col := c_green if fso_off else (c_gold if fso_pct >= 80.0 else c_cyan)
		_scada_img.fill_rect(Rect2i(318, 112, fso_px, 10), fso_col)
	_draw_rect_outline(_scada_img, 318, 112, 178, 10, Color(0.22, 0.48, 0.66, 1.0))
	_draw_text_5x7(_scada_img, "XUẤT: %d | QUỸ: %.1f TỶ" % [int(st["exports_completed"]), float(st["energy_fund_bn_vnd"])], 318, 127, 1, c_white)

	# Right Bottom Box: PSV & EC-225 Status
	var psv_s := str(st["psv_status"]).left(22)
	var hel_s := str(st["heli_status"]).left(19)
	_draw_text_5x7(_scada_img, "PSV: %s" % psv_s, 318, 172, 1, c_cyan)
	_draw_text_5x7(_scada_img, "EC-225: %s" % hel_s, 318, 190, 1, c_green)
	_draw_text_5x7(_scada_img, "MỎ ĐẠI HÙNG · NAM CÔN SƠN", 318, 207, 1, c_gold)

	_scada_tex.update(_scada_img)


func _build_geology_seismic_chart_image() -> Image:
	var img := Image.create(GEO_W, GEO_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.032, 0.068, 0.118, 1.0))

	# Header
	img.fill_rect(Rect2i(0, 0, GEO_W, 28), Color(0.065, 0.155, 0.275, 1.0))
	img.fill_rect(Rect2i(0, 27, GEO_W, 2), Color(0.96, 0.50, 0.12, 1.0))
	_draw_text_5x7(img, "MẶT CẮT ĐỊA CHẤN BỂ NAM CÔN SƠN · MỎ ĐẠI HÙNG-TS", 12, 10, 1, Color(1.0, 0.92, 0.44, 1.0))

	# Geological cross-section seismic horizons (X in 44..496, Y in 42..214)
	for x in range(44, 496):
		var nx := float(x - 44) / 452.0
		var anticline := exp(-pow((nx - 0.50) * 3.8, 2.0)) * 38.0
		var y_sea := 56
		var y_plio := int(round(92.0 - anticline * 0.35 + sin(nx * 14.0) * 2.0))
		var y_mio := int(round(132.0 - anticline * 0.85 + cos(nx * 11.0) * 2.5))
		var y_oil_bot := int(round(142.0 - anticline * 0.25))
		var y_oligo := int(round(176.0 - anticline * 0.55 + sin(nx * 9.0) * 2.0))

		for y in range(42, 214):
			var col := Color(0.06, 0.24, 0.42, 1.0) # Water column
			if y >= y_sea and y < y_plio:
				col = Color(0.24, 0.34, 0.44, 1.0) # Pliocene mudstone
			elif y >= y_plio and y < y_mio:
				col = Color(0.32, 0.36, 0.42, 1.0) # Shale caprock
			elif y >= y_mio and y < y_oligo:
				if y < y_oil_bot and nx > 0.24 and nx < 0.76:
					col = Color(0.92, 0.54, 0.14, 1.0) # Oil-bearing Miocene anticline trap!
				else:
					col = Color(0.68, 0.58, 0.36, 1.0) # Miocene sandstone
			elif y >= y_oligo:
				col = Color(0.26, 0.24, 0.28, 1.0) # Fractured granite basement
			# Subtle seismic reflector line texture
			if absi(y - y_sea) <= 1 or y == y_plio or absi(y - y_mio) <= 1 or y == y_oligo:
				col = col.lightened(0.28)
			img.set_pixel(x, y, col)

	# 6 Production Wellbore Trajectories radiating from Rig center (x=270, y=44) into Miocene oil trap
	var well_targets: Array[int] = [178, 216, 252, 288, 324, 362]
	for wi in range(well_targets.size()):
		var tx: int = well_targets[wi]
		for step in range(46):
			var t := float(step) / 45.0
			var wx := int(round(lerpf(270.0, float(tx), t * t)))
			var wy := int(round(lerpf(44.0, 128.0, t)))
			_put_px(img, wx, wy, Color(0.24, 0.98, 1.0, 1.0))
			_put_px(img, wx + 1, wy, Color(0.24, 0.98, 1.0, 1.0))

	# Depth Scale Labels (Left Margin)
	_draw_text_5x7(img, "0M", 12, 46, 1, Color(0.70, 0.88, 1.0, 1.0))
	_draw_text_5x7(img, "-1KM", 8, 92, 1, Color(0.70, 0.88, 1.0, 1.0))
	_draw_text_5x7(img, "-2KM", 8, 134, 1, Color(1.0, 0.84, 0.34, 1.0))
	_draw_text_5x7(img, "-3KM", 8, 182, 1, Color(0.74, 0.78, 0.86, 1.0))

	# Legend Footer
	img.fill_rect(Rect2i(0, 222, GEO_W, 34), Color(0.048, 0.112, 0.205, 1.0))
	_draw_text_5x7(img, "VỈA DẦU MIOCENE (-2.850M) · ĐỘ RỖNG 22.4% · 6 GIẾNG KHOAN", 14, 236, 1, Color(1.0, 0.86, 0.38, 1.0))
	_draw_rect_outline(img, 44, 42, 452, 172, Color(0.22, 0.56, 0.76, 1.0))
	_draw_rect_outline(img, 0, 0, GEO_W, GEO_H, Color(0.18, 0.44, 0.64, 1.0))
	return img


# ==============================================================================
# 8. ZERO-ALLOC 5x7 VIETNAMESE BITMAP RASTERIZER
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
	for dy in range(sc):
		var py := y + dy
		if py < 0 or py >= h:
			continue
		for dx in range(sc):
			var px := x + dx
			if px >= 0 and px < w:
				img.set_pixel(px, py, col)


static func _draw_text_5x7(img: Image, raw_text: String, x0: int, y0: int, sc: int, col: Color) -> void:
	var cx := x0
	var adv := 6 * sc
	var n := raw_text.length()
	for i in range(n):
		var ch := raw_text.substr(i, 1)
		if ch == " ":
			cx += 4 * sc
			continue
		var up_ch := str(VN_LOWER_TO_UPPER.get(ch, ch))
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
			for r in range(7):
				var bits: int = int(rows[r])
				if bits == 0:
					continue
				for c in range(5):
					if (bits & (1 << (4 - c))) != 0:
						_put_block(img, cx + c * sc, y0 + r * sc, sc, col)

		var tone_y := y0 - 2 * sc
		if mod == 1:
			for bi in range(4):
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


static func _draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, 1), col)
	img.fill_rect(Rect2i(x, y + h - 1, w, 1), col)
	img.fill_rect(Rect2i(x, y, 1, h), col)
	img.fill_rect(Rect2i(x + w - 1, y, 1, h), col)
