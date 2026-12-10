extends Node3D
class_name CommanderOfficeInterior

## Prestigious Island Commander's Private Office ("Phòng Làm Việc Thủ Trưởng" - building_id: "commander_office")
## V8.5.0 Metal iOS Deep Optimization (14m x 11m x 4.0m):
## - ZERO LightmapGI, ZERO pure-2D SubViewports! 1 primary shadow OmniLight3D + shadowless ceremonial SpotLight3D + warm fill
## - Dignified multi-part sculpted bronze Ho Chi Minh bust on marble/velvet pedestal flanked by crisp vn_flag.png,
##   art_party_flag.png & national_emblem.png
## - Heavy mahogany executive desk with glass overlay, glowing green banker's lamp, red Hotline Vùng 4 phone,
##   open silver laptop, dossiers, live CPU ImageTexture Status Monitor (512x256), plush leather swivel chair & visitor chairs
## - MultiMesh wooden bookshelves packed with colorful military volumes + art_tactical_east_sea_map.png +
##   live East CPU ImageTexture Tactical Archipelago Map (384x384) + sunlit Scenic Coastal Windows!

const ROOM_W: float = 14.0
const ROOM_D: float = 11.0
const ROOM_H: float = 4.00
const SCREEN_REDRAW_INTERVAL: float = 0.20 # 5 Hz pure CPU ImageTexture redraw (0 SubViewports!)
const STATUS_W: int = 512
const STATUS_H: int = 256
const TACMAP_W: int = 384
const TACMAP_H: int = 384
const ISLAND_REF_X: float = 0.0
const ISLAND_REF_Z: float = -240.0
const TACMAP_SCALE_PX: float = 0.086
const _EMPTY_ARR: Array = []
const _EMPTY_DICT: Dictionary = {}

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
	"=": [0x00, 0x00, 0x1F, 0x00, 0x1F, 0x00, 0x00],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
	"°": [0x06, 0x09, 0x06, 0x00, 0x00, 0x00, 0x00],
}

var _building_id: String = "commander_office"
var _building_name: String = "Phòng Làm Việc Thủ Trưởng"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _life_events_ref: Node = null
var _c4isr_net_ref: Node = null
var _marine_base_ref: Node = null
var _atc_ref: Node = null
var _c295_transport_ref: Node = null

# Pure CPU ImageTexture displays (0 SubViewports -> -20..26 MB Metal RT VRAM!)
var _status_bg: Image = null
var _status_img: Image = null
var _status_tex: ImageTexture = null
var _status_screen_mesh: MeshInstance3D = null
var _tacmap_bg: Image = null
var _tacmap_img: Image = null
var _tacmap_tex: ImageTexture = null
var _tacmap_screen_mesh: MeshInstance3D = null
var _family_photo_mesh: MeshInstance3D = null
var _redraw_accum: float = 0.0
var _sweep_angle: float = 0.0
var _live_feed_paused: bool = false

var _m_floor: StandardMaterial3D = null
var _m_carpet: StandardMaterial3D = null
var _m_carpet_gold: StandardMaterial3D = null
var _m_wall_ivory: StandardMaterial3D = null
var _m_panel_wood: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_mahogany: StandardMaterial3D = null
var _m_leather: StandardMaterial3D = null
var _m_marble: StandardMaterial3D = null
var _m_velvet_red: StandardMaterial3D = null
var _m_bronze: StandardMaterial3D = null
var _m_hotline_red: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_cyan_trim: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_banker_green: StandardMaterial3D = null
var _status_scr_mat: StandardMaterial3D = null
var _tacmap_scr_mat: StandardMaterial3D = null
var _family_photo_tex: ImageTexture = null
var _family_photo_mat: StandardMaterial3D = null


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell()
	_build_spawn_and_portals()
	_build_ho_chi_minh_bust_and_flags()
	_build_commander_executive_desk()
	_build_tactical_map_wall()
	_build_bookshelves_and_windows()
	_update_live_screens()
	WorldBuilderUtils.batch_static_meshes(self)


func set_live_feed_paused(paused: bool) -> void:
	if _live_feed_paused == paused:
		return
	_live_feed_paused = paused
	if not paused and is_inside_tree():
		_redraw_accum = 0.0
		_update_live_screens()


func _process(delta: float) -> void:
	if _live_feed_paused:
		return
	_sweep_angle = fposmod(_sweep_angle + delta * 1.15, TAU)
	_redraw_accum += delta
	if _redraw_accum >= SCREEN_REDRAW_INTERVAL:
		_redraw_accum = 0.0
		_update_live_screens()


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
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 3.35))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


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
		"portal:hq_command":
			return {
				"toast": "Di chuyển sang Sảnh Đài Chỉ Huy...",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "hq_command",
			}
		"commander_desk":
			return {
				"toast": "Mở Bảng Quản Lý Đảo & Điều Hành Chỉ Huy Trường Sa...",
				"modal": "commander_ops",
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
	_m_floor = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.94, 0.86, 0.76), Vector3(0.44, 0.44, 0.44), 0.78, 0.56)
	_m_carpet = InteriorVisualUtils.make_fabric_mat(Color(0.64, 0.10, 0.11), 0.92)
	_m_carpet_gold = InteriorVisualUtils.make_fabric_mat(Color(0.90, 0.74, 0.24), 0.78)
	_m_wall_ivory = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.97, 0.94, 0.88), Vector3(0.30, 0.30, 0.30), 0.24, 0.88)
	_m_panel_wood = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.64, 0.48, 0.35), Vector3(0.54, 0.54, 0.54), 0.62, 0.54)
	_m_ceiling = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.95, 0.92), Vector3(0.28, 0.28, 0.28), 0.14, 0.90)
	_m_mahogany = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.52, 0.38), Vector3(0.58, 0.58, 0.58), 0.55, 0.44)
	_m_leather = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.14, 0.11, 0.10), Vector3(1.2, 1.2, 1.2), 0.14, 0.44)
	_m_marble = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.94, 0.93, 0.90), Vector3(0.38, 0.38, 0.38), 0.16, 0.26)
	_m_velvet_red = InteriorVisualUtils.make_fabric_mat(Color(0.62, 0.07, 0.08), 0.90)
	_m_bronze = StandardMaterial3D.new()
	_m_bronze.albedo_color = Color(0.84, 0.65, 0.28)
	_m_bronze.roughness = 0.28
	_m_bronze.metallic = 0.68
	_m_hotline_red = StandardMaterial3D.new()
	_m_hotline_red.albedo_color = Color(0.92, 0.10, 0.09)
	_m_hotline_red.roughness = 0.24
	_m_hotline_red.metallic = 0.12

	_m_led_white = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.97, 0.90), Color(1.0, 0.94, 0.80), 2.3)
	_m_cyan_trim = InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.86, 0.96), Color(0.18, 0.88, 1.0), 1.9)
	_m_banker_green = InteriorVisualUtils.make_emissive_mat(Color(0.12, 0.62, 0.30), Color(0.18, 0.85, 0.40), 2.1)

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.76, 0.92, 0.96, 0.18)
	_m_glass_clear.roughness = 0.06
	_m_glass_clear.metallic = 0.18
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _add_sphere(parent: Node3D, pos: Vector3, rad: float, h: float, mat: Material, cast_shadow: bool = true) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = h
	sm.radial_segments = 18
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
	# Ceremonial warm office lighting (ZERO LightmapGI, ZERO glow, 1 primary shadow light on 512px mobile atlas!)
	var office_env := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.11, 0.10, 0.09),
		Color(0.80, 0.74, 0.65),
		0.32,
		0.40,
		0.10
	)
	if office_env != null and office_env.environment != null:
		office_env.environment.glow_enabled = false

	# 1 Primary Soft-Shadow OmniLight3D over executive desk & room (gets full 512px mobile shadow atlas!)
	InteriorVisualUtils.add_shadow_omni_light(
		self,
		Vector3(0.0, 3.45, -1.35),
		Color(1.0, 0.94, 0.80),
		2.15,
		17.0,
		2.0,
		1.08
	)
	# Ceremonial shadowless SpotLight3D accent on Ho Chi Minh Bust (consolidated to 1 shadow caster!)
	var bust_spot := SpotLight3D.new()
	bust_spot.name = "BustCeremonialSpotFill"
	bust_spot.light_color = Color(1.0, 0.92, 0.72)
	bust_spot.light_energy = 2.35
	bust_spot.spot_range = 8.0
	bust_spot.spot_angle = 46.0
	bust_spot.spot_attenuation = 2.2
	bust_spot.shadow_enabled = false
	add_child(bust_spot)
	bust_spot.look_at_from_position(Vector3(0.0, 3.72, -3.15), Vector3(0.0, 1.95, -4.90), Vector3.UP)
	# 1 Gentle Shadowless Bounce Fill toward South windows & East tactical wall
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(2.2, 3.15, 2.25),
		Color(0.94, 0.96, 1.0),
		0.88,
		15.5,
		1.05
	)

	# Brass-Trimmed Warm Ceiling Fixtures & Architectural Recessed Coffer Panels
	for tx: float in [-3.4, 3.4]:
		for tz: float in [-2.6, 2.2]:
			InteriorVisualUtils.add_box(self, Vector3(tx, ROOM_H - 0.05, tz), Vector3(1.96, 0.08, 0.86), _m_mahogany, false, false)
			InteriorVisualUtils.add_box(self, Vector3(tx, ROOM_H - 0.07, tz), Vector3(1.78, 0.05, 0.68), _m_led_white, false, false)
	InteriorVisualUtils.add_ceiling_fixture(self, Vector3(0.0, ROOM_H, -1.35), Color(1.0, 0.90, 0.68), 0.42, 2.6)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 7.0
	var hd := ROOM_D * 0.5 # 5.5
	var wt := 0.36

	# Sealed Polished Walnut Floor (top strictly Y = 0.0, cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor, true, false, "Floor")
	# Sealed Plaster Ceiling at Y = 4.00
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, false, "Ceiling")
	# Perimeter Mahogany Crown Molding
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.08, -hd + 0.06), Vector3(ROOM_W, 0.16, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.08,  hd - 0.06), Vector3(ROOM_W, 0.16, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.06, ROOM_H - 0.08, 0.0), Vector3(0.12, 0.16, ROOM_D), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.06, ROOM_H - 0.08, 0.0), Vector3(0.12, 0.16, ROOM_D), _m_mahogany, false, false)

	# 4 Sealed Shadow-Casting Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_ivory, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_ivory, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_ivory, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_ivory, true, true, "WallEast")

	# Prestigious Mahogany Wood Paneling + Chair Rail around lower 1.50m
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.75, -hd + 0.035), Vector3(ROOM_W, 1.50, 0.07), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.52, -hd + 0.055), Vector3(ROOM_W, 0.06, 0.10), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.75,  hd - 0.035), Vector3(ROOM_W, 1.50, 0.07), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.52,  hd - 0.055), Vector3(ROOM_W, 0.06, 0.10), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.035, 0.75, 0.0), Vector3(0.07, 1.50, ROOM_D), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.055, 1.52, 0.0), Vector3(0.10, 0.06, ROOM_D), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.035, 0.75, 0.0), Vector3(0.07, 1.50, ROOM_D), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.055, 1.52, 0.0), Vector3(0.10, 0.06, ROOM_D), _m_mahogany, false, false)

	# Crimson Ceremonial Carpet Runner with Woven Gold Borders down the center
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008, 0.85), Vector3(3.65, 0.016, 8.70), _m_carpet, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-1.68, 0.013, 0.85), Vector3(0.11, 0.012, 8.50), _m_carpet_gold, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.68, 0.013, 0.85), Vector3(0.11, 0.012, 8.50), _m_carpet_gold, false, false)


func _build_spawn_and_portals() -> void:
	# SpawnPoint faces local -Z straight down red carpet toward Executive Desk & Ho Chi Minh Bust!
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 3.35)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Portal 1: South Exit Door -> East Wing HQ outside ("exit_to_island")
	var exit_d := Node3D.new()
	exit_d.name = "ExitDoor"
	exit_d.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.08)
	add_child(exit_d)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.28, 0.0), Vector3(2.14, 2.56, 0.16), _m_mahogany, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.46, 1.18, -0.05), Vector3(0.88, 2.34, 0.08), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.46, 1.18, -0.05), Vector3(0.88, 2.34, 0.08), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.10, 1.05, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.10, 1.05, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 4.95), 2.6)

	# Portal 2: West Ceremonial Double Doors -> HQ Command Hall ("portal:hq_command")
	var hq_d := Node3D.new()
	hq_d.name = "PortalToHQCommand"
	hq_d.position = Vector3(-ROOM_W * 0.5 + 0.08, 0.0, 1.85)
	add_child(hq_d)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.0, 1.32, 0.0), Vector3(0.16, 2.64, 2.26), _m_mahogany, false, true)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.05, 1.22, -0.50), Vector3(0.08, 2.40, 0.94), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.05, 1.22,  0.50), Vector3(0.08, 2.40, 0.94), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.10, 1.08, -0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.10, 1.08,  0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.08, 2.86, 0.0), Vector3(0.06, 0.28, 1.56), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.11, 2.86, 0.0), Vector3(0.03, 0.20, 1.44), m_gold, false, false)
	_register_interactable("portal:hq_command", "[E] Sang Sảnh Đài Chỉ Huy", Vector3(-6.35, 1.20, 1.85), 2.7)


func _build_sculpted_ho_chi_minh_bust(parent: Node3D, base_y: float, z_ofs: float) -> void:
	# Dignified multi-part smooth bronze bust of President Ho Chi Minh (zero blocky boxes!)
	var bust := Node3D.new()
	bust.name = "HoChiMinhSculptedBust"
	bust.position = Vector3(0.0, base_y, z_ofs)
	parent.add_child(bust)

	# Tapered molded bronze socle base
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.05, 0.0), 0.17, 0.23, 0.10, _m_bronze, false, true, 16)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.13, 0.0), 0.13, 0.16, 0.08, _m_bronze, false, true, 14)
	# Smooth sculpted chest & gently rounded sloping shoulders + khaki tunic collar
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.30, 0.0), 0.22, 0.15, 0.30, _m_bronze, false, true, 16)
	for sx: float in [-1.0, 1.0]:
		var sh := _add_sphere(bust, Vector3(sx * 0.21, 0.35, 0.0), 0.14, 0.24, _m_bronze, true)
		sh.scale = Vector3(1.12, 0.92, 0.78)
	# Stand-up traditional tunic collar & front lapel trim
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.48, 0.0), 0.115, 0.135, 0.08, _m_bronze, false, true, 16)
	# Neck
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.56, 0.0), 0.09, 0.105, 0.12, _m_bronze, false, true, 14)
	# Sculpted noble head with high forehead
	var head := _add_sphere(bust, Vector3(0.0, 0.74, 0.015), 0.155, 0.38, _m_bronze, true)
	head.scale = Vector3(0.95, 1.04, 1.00)
	# Swept hair along temples/back of head
	for sx: float in [-1.0, 1.0]:
		var hair := _add_sphere(bust, Vector3(sx * 0.125, 0.78, -0.025), 0.068, 0.16, _m_bronze, false)
		hair.scale = Vector3(0.65, 1.0, 1.15)
	_add_sphere(bust, Vector3(0.0, 0.80, -0.10), 0.12, 0.20, _m_bronze, false)
	# Subtle brow, nose ridge, mustache & signature flowing tapered beard
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.75, 0.145), Vector3(0.032, 0.075, 0.045), _m_bronze, false, false)
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.67, 0.148), Vector3(0.095, 0.028, 0.035), _m_bronze, false, false)
	var beard := InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.57, 0.125), 0.065, 0.016, 0.16, _m_bronze, false, false, 12)
	beard.rotation.x = 0.18


func _build_ho_chi_minh_bust_and_flags() -> void:
	# North Wall Ceremonial Alcove: Sculpted Ho Chi Minh Bust + National Emblem + VN Flag + Party Flag
	var shrine := Node3D.new()
	shrine.name = "HoChiMinhBustAndFlags"
	shrine.position = Vector3(0.0, 0.0, -4.90)
	add_child(shrine)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Deep pleated crimson velvet backdrop drapery + gilded cornice + warm concealed uplight strip
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 2.02, -0.50), Vector3(5.80, 3.68, 0.10), _m_velvet_red, false, true)
	for pi in range(9):
		var px := -2.56 + float(pi) * 0.64
		InteriorVisualUtils.add_cyl(shrine, Vector3(px, 2.02, -0.44), 0.09, 0.10, 3.60, _m_velvet_red, false, false, 8)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 3.82, -0.44), Vector3(6.00, 0.14, 0.18), m_gold, false, true)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 3.70, -0.36), Vector3(3.40, 0.045, 0.05), _m_led_white, false, false)

	# National Emblem (Quốc Huy Việt Nam) pushed cleanly in front of pleated velvet curtains (curtain front = -0.34 -> frame at -0.27)!
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 3.12, -0.36), Vector3(0.22, 0.22, 0.18), m_gold, false, false)
	InteriorVisualUtils.add_framed_artwork(shrine, Vector3(0.0, 3.12, -0.27), 0.0, Vector2(0.76, 0.76), "national_emblem.png", m_gold, 0.06)

	# Stepped Polished White Marble Pedestal draped with crimson velvet & gold trim
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 0.14, 0.0), Vector3(1.42, 0.28, 1.08), _m_marble, true, true, "BustPedestal")
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 0.86, 0.0), Vector3(0.92, 1.18, 0.72), _m_marble, true, true)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 1.46, 0.0), Vector3(1.06, 0.10, 0.86), _m_velvet_red, false, true)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 1.04, 0.375), Vector3(0.64, 0.84, 0.04), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 0.64, 0.388), Vector3(0.66, 0.06, 0.045), m_gold, false, false)

	# Sculpted Bronze Bust atop pedestal (base at y = 1.51)
	_build_sculpted_ho_chi_minh_bust(shrine, 1.51, 0.0)

	# Flanking Framed/Draped National Flag (Left: vn_flag.png) & Party Flag (Right: art_party_flag.png)
	for side: float in [-1.0, 1.0]:
		var fx: float = side * 2.28
		InteriorVisualUtils.add_cyl(shrine, Vector3(fx, 0.09, -0.10), 0.24, 0.28, 0.18, _m_mahogany, true, true, 14)
		InteriorVisualUtils.add_cyl(shrine, Vector3(fx, 1.74, -0.10), 0.032, 0.042, 3.24, m_gold, false, true, 12)
		InteriorVisualUtils.add_cyl(shrine, Vector3(fx, 3.44, -0.10), 0.01, 0.08, 0.22, m_gold, false, false, 10)
		var tex_path := "vn_flag.png" if side < 0.0 else "interiors/military/art_party_flag.png"
		var flag_x := fx - side * 0.74
		InteriorVisualUtils.add_framed_artwork(shrine, Vector3(flag_x, 2.52, -0.22), 0.0, Vector2(1.24, 0.82), tex_path, m_gold, 0.06)

	# Twin indoor tropical plants framing the ceremonial alcove
	InteriorVisualUtils.add_potted_plant(shrine, Vector3(-3.35, 0.0, -0.05), 0.92)
	InteriorVisualUtils.add_potted_plant(shrine, Vector3( 3.35, 0.0, -0.05), 0.92)


func _build_commander_executive_desk() -> void:
	var desk := Node3D.new()
	desk.name = "CommanderExecutiveDesk"
	desk.position = Vector3(0.0, 0.0, -2.25)
	add_child(desk)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_laptop_scr := InteriorVisualUtils.make_emissive_mat(Color(0.10, 0.28, 0.44), Color(0.24, 0.68, 0.94), 1.35)

	# Heavy Paneled Executive Mahogany Desk (3.24m x 1.18m x 0.80m) + Clear Glass Top Overlay
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.77, 0.0), Vector3(3.24, 0.08, 1.18), _m_mahogany, true, true, "DeskTop")
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.816, 0.0), Vector3(3.12, 0.014, 1.08), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-1.14, 0.37, 0.0), Vector3(0.84, 0.74, 1.04), _m_mahogany, true, true)
	InteriorVisualUtils.add_box(desk, Vector3( 1.14, 0.37, 0.0), Vector3(0.84, 0.74, 1.04), _m_mahogany, true, true)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.38, 0.44), Vector3(1.54, 0.70, 0.08), _m_panel_wood, true, true)
	# Decorative front gold molding & beveled executive nameplate ("CHỈ HUY TRƯỞNG · QUỐC THÔNG")
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.38, 0.49), Vector3(1.26, 0.48, 0.025), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.865, 0.42), Vector3(0.80, 0.11, 0.09), m_gold, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.865, 0.462), Vector3(0.74, 0.084, 0.014), _m_mahogany, false, false)
	var nameplate_lbl := Label3D.new()
	nameplate_lbl.name = "CommanderNameplateLabel"
	nameplate_lbl.text = "CHỈ HUY TRƯỞNG · QUỐC THÔNG"
	nameplate_lbl.position = Vector3(0.0, 0.866, 0.472)
	nameplate_lbl.font_size = 26
	nameplate_lbl.pixel_size = 0.00145
	nameplate_lbl.outline_size = 4
	nameplate_lbl.modulate = Color(1.0, 0.90, 0.42)
	nameplate_lbl.outline_modulate = Color(0.14, 0.08, 0.03)
	nameplate_lbl.double_sided = false
	nameplate_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	desk.add_child(nameplate_lbl)

	# Small Framed Standing Family Photo on Right-Front Desk Corner (1.36, 0.823, 0.34)
	_build_desk_family_photo(desk, Vector3(1.36, 0.823, 0.34), -0.58, m_gold)
	# Leather desk blotter + stacked operational dossier folders + brass pen holder
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.826, 0.04), Vector3(1.06, 0.015, 0.62), _m_leather, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-0.34, 0.845, 0.08), Vector3(0.32, 0.028, 0.24), m_red, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-0.32, 0.870, 0.06), Vector3(0.30, 0.022, 0.22), m_white, false, false)
	InteriorVisualUtils.add_cyl(desk, Vector3(0.42, 0.89, 0.22), 0.042, 0.045, 0.12, m_gold, false, false, 10)

	# Open Silver Executive Laptop angled gently on desk
	var lap := Node3D.new()
	lap.position = Vector3(0.18, 0.825, -0.04)
	lap.rotation.y = 0.52
	desk.add_child(lap)
	InteriorVisualUtils.add_box(lap, Vector3(0.0, 0.01, 0.0), Vector3(0.36, 0.016, 0.25), m_steel, false, false)
	InteriorVisualUtils.add_box(lap, Vector3(0.0, 0.02, 0.01), Vector3(0.31, 0.006, 0.14), m_dark, false, false)
	var lid := Node3D.new()
	lid.position = Vector3(0.0, 0.018, 0.12)
	lid.rotation.x = -1.92
	lap.add_child(lid)
	InteriorVisualUtils.add_box(lid, Vector3(0.0, 0.0, 0.12), Vector3(0.36, 0.012, 0.24), m_steel, false, false)
	InteriorVisualUtils.add_box(lid, Vector3(0.0, 0.008, 0.12), Vector3(0.32, 0.006, 0.20), m_laptop_scr, false, false)

	# Warm Classic Green Banker's Desk Lamp on Left-Rear corner (-1.34, 0.82, -0.26)
	var blamp := Node3D.new()
	blamp.name = "GreenBankerLamp"
	blamp.position = Vector3(-1.34, 0.82, -0.26)
	blamp.rotation.y = 0.45
	desk.add_child(blamp)
	InteriorVisualUtils.add_cyl(blamp, Vector3(0.0, 0.02, 0.0), 0.095, 0.115, 0.04, m_gold, false, false, 14)
	InteriorVisualUtils.add_cyl(blamp, Vector3(0.0, 0.20, 0.0), 0.016, 0.020, 0.34, m_gold, false, false, 10)
	var shade := InteriorVisualUtils.add_box(blamp, Vector3(0.0, 0.38, 0.03), Vector3(0.28, 0.10, 0.15), _m_banker_green, false, false)
	shade.rotation.x = 0.24
	InteriorVisualUtils.add_box(blamp, Vector3(0.0, 0.34, 0.04), Vector3(0.22, 0.03, 0.08), _m_led_white, false, false)

	# Iconic Bright Red Hotline Phone ("Đường Dây Nóng Vùng 4 Hải Quân") on Left side of desk
	var phone := Node3D.new()
	phone.name = "NavalRegion4Hotline"
	phone.position = Vector3(-1.02, 0.82, 0.20)
	phone.rotation.y = 0.26
	desk.add_child(phone)
	InteriorVisualUtils.add_box(phone, Vector3(0.0, 0.055, 0.0), Vector3(0.26, 0.11, 0.22), _m_hotline_red, false, false)
	InteriorVisualUtils.add_box(phone, Vector3(0.0, 0.135, -0.02), Vector3(0.32, 0.055, 0.075), _m_hotline_red, false, false)
	InteriorVisualUtils.add_cyl(phone, Vector3(-0.14, 0.125, -0.02), 0.045, 0.045, 0.075, _m_hotline_red, false, false, 10).rotation.z = PI * 0.5
	InteriorVisualUtils.add_cyl(phone, Vector3( 0.14, 0.125, -0.02), 0.045, 0.045, 0.075, _m_hotline_red, false, false, 10).rotation.z = PI * 0.5
	InteriorVisualUtils.add_box(phone, Vector3(0.085, 0.115, 0.075), Vector3(0.04, 0.018, 0.04), m_green, false, false)

	# Live Island Status Report Monitor (Pure CPU 512x256 ImageTexture @ 5 Hz, 0 SubViewport -> -10 MB VRAM!)
	_status_bg = _build_status_monitor_bg()
	_status_img = Image.create(STATUS_W, STATUS_H, false, Image.FORMAT_RGBA8)
	_status_img.copy_from(_status_bg)
	_status_tex = ImageTexture.create_from_image(_status_img)

	var mon := Node3D.new()
	mon.name = "IslandStatusMonitor"
	mon.position = Vector3(1.00, 0.82, -0.04)
	mon.rotation.y = -0.45
	desk.add_child(mon)
	InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.025, 0.0), Vector3(0.28, 0.035, 0.22), m_dark, false, false)
	InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.16, -0.04), Vector3(0.07, 0.24, 0.05), m_dark, false, false)
	InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.42, 0.0), Vector3(0.94, 0.52, 0.05), m_dark, false, true)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_color = Color.WHITE
	scr_mat.albedo_texture = _status_tex
	scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_status_scr_mat = scr_mat
	var scr_quad := QuadMesh.new()
	scr_quad.size = Vector2(0.86, 0.44)
	scr_quad.material = scr_mat
	var scr_mi := MeshInstance3D.new()
	scr_mi.name = "IslandStatusScreenQuad"
	scr_mi.set_meta("no_batch", true)
	scr_mi.mesh = scr_quad
	scr_mi.position = Vector3(0.0, 0.42, 0.032)
	scr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon.add_child(scr_mi)
	_status_screen_mesh = scr_mi

	# Plush Leather Executive High-Back Swivel Chair behind desk
	InteriorVisualUtils.add_cyl(desk, Vector3(0.0, 0.24, -0.96), 0.045, 0.34, 0.46, m_dark, true, true, 12)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.52, -0.96), Vector3(0.68, 0.13, 0.64), _m_leather, false, true)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 1.02, -1.24), Vector3(0.66, 0.92, 0.14), _m_leather, false, true)
	for ax: float in [-0.34, 0.34]:
		InteriorVisualUtils.add_box(desk, Vector3(ax, 0.68, -0.96), Vector3(0.07, 0.07, 0.52), _m_mahogany, false, true)

	# 2 Leather Briefing Visitor Armchairs in front of desk
	for side_v: float in [-0.95, 0.95]:
		InteriorVisualUtils.add_box(desk, Vector3(side_v, 0.24, 1.20), Vector3(0.62, 0.46, 0.60), _m_leather, true, true)
		InteriorVisualUtils.add_box(desk, Vector3(side_v, 0.70, 1.46), Vector3(0.62, 0.56, 0.12), _m_leather, false, true)
		for ax: float in [-0.29, 0.29]:
			InteriorVisualUtils.add_box(desk, Vector3(side_v + ax, 0.54, 1.20), Vector3(0.07, 0.07, 0.54), _m_mahogany, false, true)

	_register_interactable("commander_desk", "[E] Mở Quản Lý Đảo (Bàn Chỉ Huy)", Vector3(0.0, 1.05, -1.25), 3.0)
	_register_slot("commander_chair", "sit_chair", Vector3(0.0, 0.0, -3.20), PI, 0.585)
	# Visitor armchair seat cushions sit at Z = -2.25 + 1.20 = -1.05 (clear of backrest at -0.79!)
	_register_slot("briefing_guest_1", "sit_talk", Vector3(-0.95, 0.0, -1.08), 0.0, 0.47)
	_register_slot("briefing_guest_2", "sit_talk", Vector3( 0.95, 0.0, -1.08), 0.0, 0.47)


func _build_tactical_map_wall() -> void:
	# East Wall: Crisp Strategic East Sea Map (North half) + Live CPU 384x384 Tactical Plot (0 SubViewport -> -13 MB VRAM!)
	_tacmap_bg = _build_tacmap_bg()
	_tacmap_img = Image.create(TACMAP_W, TACMAP_H, false, Image.FORMAT_RGBA8)
	_tacmap_img.copy_from(_tacmap_bg)
	_tacmap_tex = ImageTexture.create_from_image(_tacmap_img)

	# Live glowing tactical radar screen (z = +1.45)
	var wall_display := Node3D.new()
	wall_display.name = "GlowingTacticalMapWall"
	wall_display.position = Vector3(ROOM_W * 0.5 - 0.08, 2.12, 1.45)
	wall_display.rotation.y = -PI * 0.5 # Faces -X into office
	add_child(wall_display)

	var m_frame := WorldBuilderUtils.get_mat("navy_steel")
	InteriorVisualUtils.add_box(wall_display, Vector3(0.0, 0.0, -0.05), Vector3(3.10, 2.30, 0.10), m_frame, true, true, "TacticalMapFrame")
	InteriorVisualUtils.add_box(wall_display, Vector3(0.0,  1.17, 0.01), Vector3(3.14, 0.05, 0.05), _m_cyan_trim, false, false)
	InteriorVisualUtils.add_box(wall_display, Vector3(0.0, -1.17, 0.01), Vector3(3.14, 0.05, 0.05), _m_cyan_trim, false, false)

	var map_mat := StandardMaterial3D.new()
	map_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	map_mat.albedo_color = Color.WHITE
	map_mat.albedo_texture = _tacmap_tex
	map_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_tacmap_scr_mat = map_mat
	var map_quad := QuadMesh.new()
	map_quad.size = Vector2(2.88, 2.10)
	map_quad.material = map_mat
	var map_mi := MeshInstance3D.new()
	map_mi.name = "TacticalMapScreenQuad"
	map_mi.set_meta("no_batch", true)
	map_mi.mesh = map_quad
	map_mi.position = Vector3(0.0, 0.0, 0.025)
	map_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_display.add_child(map_mi)
	_tacmap_screen_mesh = map_mi

	# Large Illuminated Strategic East Sea Chart (art_tactical_east_sea_map.png) at z = -2.35
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(ROOM_W * 0.5 - 0.05, 2.15, -2.35),
		-PI * 0.5,
		Vector2(3.60, 1.80),
		"interiors/military/art_tactical_east_sea_map.png",
		WorldBuilderUtils.get_mat("gold"),
		0.22
	)

	# Long Mahogany Briefing Credenza directly under both East Wall displays
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.44, 0.38, -0.45), Vector3(0.70, 0.76, 7.20), _m_mahogany, true, true)
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.44, 0.77, -0.45), Vector3(0.74, 0.04, 7.28), _m_panel_wood, false, false)

	# Dedicated ActivitySlot for Thiếu tá Tham mưu trưởng standing cleanly beside the Tactical Map Wall (zero chair/credenza clip!)
	_register_slot("chief_of_staff_stand", "brief_tactical_map", Vector3(5.05, 0.0, -0.35), -PI * 0.5)


func _build_bookshelves_and_windows() -> void:
	# West Wall North Section: Twin Tall Mahogany Bookshelves packed with MultiMesh colorful military books!
	var rec := Node3D.new()
	rec.name = "ArchiveBookshelves"
	add_child(rec)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var book_transforms: Array[Transform3D] = []
	var book_colors: PackedColorArray = PackedColorArray()
	var palette: Array[Color] = [
		Color(0.68, 0.14, 0.14), Color(0.14, 0.30, 0.52),
		Color(0.18, 0.44, 0.24), Color(0.78, 0.58, 0.18),
		Color(0.42, 0.22, 0.16), Color(0.24, 0.38, 0.46),
	]

	for shelf_z: float in [-3.45, -1.20]:
		# Mahogany open-front bookcase shell (back, top, sides, 4 shelves)
		InteriorVisualUtils.add_box(rec, Vector3(-6.78, 1.28, shelf_z), Vector3(0.16, 2.56, 1.92), _m_mahogany, true, true, "MilitaryArchiveShelf")
		InteriorVisualUtils.add_box(rec, Vector3(-6.54, 0.08, shelf_z), Vector3(0.64, 0.16, 1.92), _m_mahogany, true, true)
		InteriorVisualUtils.add_box(rec, Vector3(-6.54, 2.52, shelf_z), Vector3(0.68, 0.12, 1.98), _m_mahogany, false, true)
		for sz: float in [-0.92, 0.92]:
			InteriorVisualUtils.add_box(rec, Vector3(-6.54, 1.28, shelf_z + sz), Vector3(0.62, 2.48, 0.08), _m_mahogany, true, true)
		for si in range(4):
			var sy := 0.52 + float(si) * 0.48
			InteriorVisualUtils.add_box(rec, Vector3(-6.54, sy, shelf_z), Vector3(0.56, 0.04, 1.80), _m_panel_wood, false, false)
			for bi in range(13):
				var bz := shelf_z - 0.78 + float(bi) * 0.13
				var bh := 0.28 + float((si * 7 + bi * 3) % 5) * 0.025
				var bw := 0.075 + float((si + bi) % 3) * 0.015
				var bt := Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, bh, bw)), Vector3(-6.48, sy + 0.02 + bh * 0.5, bz))
				book_transforms.append(bt)
				book_colors.append(palette[(si * 5 + bi * 2) % palette.size()])

	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3.ONE
	var b_mat := StandardMaterial3D.new()
	b_mat.vertex_color_use_as_albedo = true
	b_mat.roughness = 0.72
	b_mesh.material = b_mat
	WorldBuilderUtils.create_multimesh(rec, "MilitaryBooksMM", b_mesh, book_transforms, false, 0.0, book_colors)

	# Framed Truong Sa Sunrise Painting on South-West wall beside HQ portal
	InteriorVisualUtils.add_framed_artwork(
		rec,
		Vector3(-ROOM_W * 0.5 + 0.06, 2.25, 4.10),
		PI * 0.5,
		Vector2(1.90, 0.96),
		"interiors/military/art_truong_sa_sunrise.png",
		m_gold,
		0.08
	)

	# Two Grand Live Coastal Scenic Windows on South Wall flanking Main Exit Door!
	for wx: float in [-4.35, 4.35]:
		InteriorVisualUtils.add_scenic_window(
			rec,
			Vector3(wx, 2.15, ROOM_D * 0.5),
			PI,
			2.35,
			1.58,
			Color(0.88, 0.84, 0.76),
			0,
			true,
			true,
			true,
			_m_mahogany
		)


func _build_desk_family_photo(parent: Node3D, base_pos: Vector3, rot_y: float, m_gold: Material) -> void:
	# Small Standing Framed Coastal Family Photo on Commander's Executive Desk Corner (CPU ImageTexture, 0 SubViewport)
	var holder := Node3D.new()
	holder.name = "DeskFamilyPhoto"
	holder.position = base_pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	# Tilted standing picture frame + thin mahogany easel prop leg
	var frame := Node3D.new()
	frame.position = Vector3(0.0, 0.138, 0.0)
	frame.rotation.x = -0.18
	holder.add_child(frame)

	var fw := 0.22
	var fh := 0.27
	InteriorVisualUtils.add_box(frame, Vector3(0.0, 0.0, -0.008), Vector3(fw, fh, 0.014), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(frame, Vector3(0.0,  fh * 0.5 - 0.009, 0.004), Vector3(fw + 0.008, 0.018, 0.014), m_gold, false, false)
	InteriorVisualUtils.add_box(frame, Vector3(0.0, -fh * 0.5 + 0.009, 0.004), Vector3(fw + 0.008, 0.018, 0.014), m_gold, false, false)
	InteriorVisualUtils.add_box(frame, Vector3(-fw * 0.5 + 0.009, 0.0, 0.004), Vector3(0.018, fh, 0.014), m_gold, false, false)
	InteriorVisualUtils.add_box(frame, Vector3( fw * 0.5 - 0.009, 0.0, 0.004), Vector3(0.018, fh, 0.014), m_gold, false, false)

	var leg := InteriorVisualUtils.add_box(holder, Vector3(0.0, 0.095, -0.055), Vector3(0.045, 0.20, 0.012), _m_mahogany, false, false)
	leg.rotation.x = 0.36

	_family_photo_tex = _create_family_photo_texture()
	_family_photo_mat = StandardMaterial3D.new()
	_family_photo_mat.albedo_color = Color(0.98, 0.98, 0.98)
	_family_photo_mat.albedo_texture = _family_photo_tex
	_family_photo_mat.roughness = 0.28
	_family_photo_mat.emission_enabled = true
	_family_photo_mat.emission_texture = _family_photo_tex
	_family_photo_mat.emission_energy_multiplier = 0.14
	_family_photo_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	var qm := QuadMesh.new()
	qm.size = Vector2(fw - 0.036, fh - 0.036)
	qm.material = _family_photo_mat
	var pmi := MeshInstance3D.new()
	pmi.name = "DeskFamilyPhotoQuad"
	pmi.set_meta("no_batch", true)
	pmi.mesh = qm
	pmi.position = Vector3(0.0, 0.0, 0.008)
	pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.add_child(pmi)
	_family_photo_mesh = pmi


func _create_family_photo_texture() -> ImageTexture:
	# Pure CPU 192x240 Warm Coastal Family Portrait (0 SubViewport!)
	var pw := 192
	var ph := 240
	var img := Image.create(pw, ph, false, Image.FORMAT_RGBA8)
	# Crisp ivory archival photo mat border
	img.fill(Color(0.97, 0.95, 0.90, 1.0))
	var pad := 12
	var ix0 := pad
	var iy0 := pad
	var iw := pw - pad * 2
	var ih := ph - pad * 2 - 8

	# Warm golden-hour sky gradient + turquoise ocean + coral sand beach
	for py in range(iy0, iy0 + ih):
		var t := float(py - iy0) / float(ih)
		var col: Color
		if t < 0.46:
			col = Color(0.38, 0.68, 0.94, 1.0).lerp(Color(1.0, 0.84, 0.56, 1.0), t / 0.46)
		elif t < 0.68:
			col = Color(0.14, 0.52, 0.72, 1.0).lerp(Color(0.26, 0.72, 0.82, 1.0), (t - 0.46) / 0.22)
		else:
			col = Color(0.92, 0.84, 0.66, 1.0).lerp(Color(0.84, 0.74, 0.54, 1.0), (t - 0.68) / 0.32)
		img.fill_rect(Rect2i(ix0, py, iw, 1), col)

	# Glowing sunset sun + soft sea shimmer
	_photo_fill_circle(img, 142, 62, 16, Color(1.0, 0.94, 0.66, 1.0))
	img.fill_rect(Rect2i(126, 114, 32, 3), Color(1.0, 0.92, 0.64, 1.0))
	img.fill_rect(Rect2i(132, 124, 22, 2), Color(1.0, 0.90, 0.60, 1.0))

	# Warm portrait silhouettes of Commander Quoc Thong (white naval tunic), wife (soft pink ao dai) & 2 smiling children
	var c_skin := Color(0.92, 0.74, 0.60, 1.0)
	var c_hair := Color(0.14, 0.11, 0.10, 1.0)
	var c_white := Color(0.96, 0.97, 0.99, 1.0)
	var c_navy := Color(0.12, 0.22, 0.40, 1.0)
	var c_aodai := Color(0.88, 0.36, 0.44, 1.0)
	var c_kid1 := Color(0.24, 0.60, 0.88, 1.0)
	var c_kid2 := Color(0.95, 0.76, 0.24, 1.0)
	var c_gold := Color(0.96, 0.80, 0.20, 1.0)

	# Commander (Left-center)
	img.fill_rect(Rect2i(50, 128, 30, 44), c_white)
	img.fill_rect(Rect2i(54, 172, 22, 40), c_navy)
	img.fill_rect(Rect2i(50, 128, 8, 5), c_gold)
	img.fill_rect(Rect2i(72, 128, 8, 5), c_gold)
	_photo_fill_circle(img, 65, 112, 12, c_skin)
	img.fill_rect(Rect2i(53, 98, 24, 8), c_white)
	img.fill_rect(Rect2i(54, 105, 22, 3), c_navy)

	# Spouse in Ao Dai (Right-center)
	img.fill_rect(Rect2i(110, 134, 26, 62), c_aodai)
	img.fill_rect(Rect2i(114, 196, 18, 16), c_white)
	_photo_fill_circle(img, 123, 118, 11, c_skin)
	_photo_fill_circle(img, 123, 114, 11, c_hair)
	_photo_fill_circle(img, 123, 119, 9, c_skin)

	# Two happy children standing in front holding hands
	img.fill_rect(Rect2i(78, 164, 18, 28), c_kid1)
	img.fill_rect(Rect2i(80, 192, 14, 20), c_navy)
	_photo_fill_circle(img, 87, 152, 9, c_skin)
	img.fill_rect(Rect2i(79, 143, 16, 6), c_hair)

	img.fill_rect(Rect2i(98, 170, 16, 26), c_kid2)
	img.fill_rect(Rect2i(100, 196, 12, 16), c_white)
	_photo_fill_circle(img, 106, 158, 8, c_skin)
	img.fill_rect(Rect2i(98, 150, 16, 6), c_hair)

	# Subtle warm gold inner mat hairline
	img.fill_rect(Rect2i(ix0, iy0, iw, 2), c_gold)
	img.fill_rect(Rect2i(ix0, iy0 + ih - 2, iw, 2), c_gold)
	img.fill_rect(Rect2i(ix0, iy0, 2, ih), c_gold)
	img.fill_rect(Rect2i(ix0 + iw - 2, iy0, 2, ih), c_gold)
	return ImageTexture.create_from_image(img)


static func _photo_fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var r2 := r * r
	for dy in range(-r, r + 1):
		var py := cy + dy
		if py < 0 or py >= h:
			continue
		for dx in range(-r, r + 1):
			var px := cx + dx
			if px >= 0 and px < w and (dx * dx + dy * dy <= r2):
				img.set_pixel(px, py, col)


func _exit_tree() -> void:
	for smi: MeshInstance3D in [_status_screen_mesh, _tacmap_screen_mesh, _family_photo_mesh]:
		if smi != null and is_instance_valid(smi):
			smi.material_override = null
			if smi.mesh is PrimitiveMesh:
				(smi.mesh as PrimitiveMesh).material = null
			smi.mesh = null
	_status_screen_mesh = null
	_tacmap_screen_mesh = null
	_family_photo_mesh = null
	for mat: StandardMaterial3D in [
		_status_scr_mat, _tacmap_scr_mat, _family_photo_mat,
		_m_floor, _m_carpet, _m_carpet_gold, _m_wall_ivory, _m_panel_wood,
		_m_ceiling, _m_mahogany, _m_leather, _m_marble, _m_velvet_red,
		_m_bronze, _m_hotline_red, _m_led_white, _m_cyan_trim, _m_glass_clear, _m_banker_green,
	]:
		if mat != null:
			mat.albedo_texture = null
			mat.normal_texture = null
			mat.roughness_texture = null
			mat.emission_texture = null
	_status_scr_mat = null
	_tacmap_scr_mat = null
	_status_bg = null
	_status_img = null
	_status_tex = null
	_tacmap_bg = null
	_tacmap_img = null
	_tacmap_tex = null
	_family_photo_tex = null
	_family_photo_mat = null
	_c4isr_net_ref = null
	_marine_base_ref = null
	_atc_ref = null
	_c295_transport_ref = null
	_life_events_ref = null
	_game_state = null
	_spawn_point = null
	_m_floor = null
	_m_carpet = null
	_m_carpet_gold = null
	_m_wall_ivory = null
	_m_panel_wood = null
	_m_ceiling = null
	_m_mahogany = null
	_m_leather = null
	_m_marble = null
	_m_velvet_red = null
	_m_bronze = null
	_m_hotline_red = null
	_m_led_white = null
	_m_cyan_trim = null
	_m_glass_clear = null
	_m_banker_green = null
	_activity_slots.clear()
	_interactables.clear()


func _resolve_world_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _c4isr_net_ref == null or not is_instance_valid(_c4isr_net_ref):
		_c4isr_net_ref = tree.get_first_node_in_group("airspace_c4isr_network")
	if _marine_base_ref == null or not is_instance_valid(_marine_base_ref):
		_marine_base_ref = tree.get_first_node_in_group("marine_base_defense")
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	if _c295_transport_ref == null or not is_instance_valid(_c295_transport_ref):
		_c295_transport_ref = tree.get_first_node_in_group("c295_transport")
	if _life_events_ref == null or not is_instance_valid(_life_events_ref):
		_life_events_ref = get_node_or_null("/root/IslandLifeEvents")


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


func _update_live_screens() -> void:
	_resolve_world_refs()

	var clock_s := "06:45"
	var day_n := 1
	var weather_s := "Biển lặng"
	var wind_dir := _get_atc_wind_dir()
	var wind_kmh := _get_atc_wind_kmh()
	var wind_bf: int = clampi(GameState.wind_beaufort_level, 0, 12) if GameState != null else 4
	var wind_compass: String = GameState.get_wind_compass_label(float(wind_dir)) if GameState != null else "ĐB"
	var wave_v := 1.3
	var kilo_pos := Vector2(133.5, 58.0)
	var kilo_depth := 0.0

	if _game_state != null:
		if _game_state.has_method("get_time_string"):
			clock_s = str(_game_state.call("get_time_string"))
		if _game_state.has_method("get_weather_label_vi"):
			weather_s = str(_game_state.call("get_weather_label_vi"))
		day_n = int(_game_state.get("day_count"))
		var sp_v: Variant = _game_state.get("sub_pos")
		if sp_v is Vector2:
			kilo_pos = sp_v as Vector2
		kilo_depth = maxf(0.0, float(_game_state.get("sub_depth")))
	if GameState != null:
		wave_v = GameState.get_display_wave_height_m()

	# 1. Read live C4ISR snapshot by reference (zero-alloc)
	var f_units: Array = _EMPTY_ARR
	var c4_tracks: Array = _EMPTY_ARR
	var msl_pos: Array = _EMPTY_ARR
	var c4_pkt_id := ""
	var c4_alert := 0
	var c4_hostile := 0
	var c4_unknown := 0
	var c4_civil := 0
	var sens_km := 2.25
	var aewc_on_st := false
	var aewc_air := false
	var aewc_alt := 0
	var aewc_link := "STANDBY"
	var atc_short := "DÂN SỰ - QS"
	var rwy_status := "TRỐNG"
	var csb_pos := Vector2(236.5, 58.0)
	var csb_kmh := 0.0
	var c295m_phase := "Đậu Sân Đỗ S1"
	var elev_nw := 0
	var elev_ne := 0
	var elev_bs := 0
	var ammo_nw := 8
	var ammo_ne := 8
	var ammo_bs := 4
	var msl_cnt := 0

	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("get_c4isr_snapshot"):
		var c4_v: Variant = _c4isr_net_ref.call("get_c4isr_snapshot")
		if c4_v is Dictionary:
			var c4 := c4_v as Dictionary
			var fv: Variant = c4.get("friendly_units", _EMPTY_ARR)
			if fv is Array:
				f_units = fv as Array
			var tv: Variant = c4.get("active_tracks", _EMPTY_ARR)
			if tv is Array:
				c4_tracks = tv as Array
			c4_alert = int(c4.get("alert_level", 0))
			c4_hostile = int(c4.get("hostile_count", 0))
			c4_unknown = int(c4.get("unknown_count", 0))
			c4_civil = int(c4.get("civil_safe_count", 0))
			sens_km = float(c4.get("sensor_range_m", 2250.0)) / 1000.0
			aewc_on_st = bool(c4.get("aewc_on_station", false))
			aewc_air = bool(c4.get("aewc_airborne", false))
			aewc_alt = roundi(float(c4.get("aewc_alt_m", 0.0)))
			aewc_link = str(c4.get("aewc_link_status", "STANDBY"))
			atc_short = str(c4.get("atc_mode_short", atc_short))
			rwy_status = str(c4.get("runway_status", rwy_status))

			var pv: Variant = c4.get("latest_hq_packet", _EMPTY_DICT)
			if pv is Dictionary and bool((pv as Dictionary).get("has_packet", false)):
				c4_pkt_id = str((pv as Dictionary).get("packet_id", ""))

			var dv: Variant = c4.get("defense_status", _EMPTY_DICT)
			if dv is Dictionary:
				var def_d := dv as Dictionary
				elev_nw = roundi(float(def_d.get("elev_s400_nw", 0.0)))
				elev_ne = roundi(float(def_d.get("elev_s400_ne", 0.0)))
				elev_bs = roundi(float(def_d.get("elev_bastion", 0.0)))
				ammo_nw = int(def_d.get("ammo_s400_nw", 8))
				ammo_ne = int(def_d.get("ammo_s400_ne", 8))
				ammo_bs = int(def_d.get("ammo_bastion", 4))
				msl_cnt = int(def_d.get("active_missile_count", 0))
				var mv: Variant = def_d.get("active_missiles_pos", _EMPTY_ARR)
				if mv is Array:
					msl_pos = mv as Array

			for ui: int in range(f_units.size()):
				var uv: Variant = f_units[ui]
				if not (uv is Dictionary):
					continue
				var u := uv as Dictionary
				var uid := str(u.get("id", ""))
				if uid == "csb8002":
					var cp: Vector3 = u.get("pos", Vector3(236.5, 0.0, 58.0)) as Vector3
					csb_pos = Vector2(cp.x, cp.z)
					csb_kmh = float(u.get("speed_kmh", 0.0))
				elif uid == "kilo636":
					var kp: Vector3 = u.get("pos", Vector3(kilo_pos.x, 0.0, kilo_pos.y)) as Vector3
					kilo_pos = Vector2(kp.x, kp.z)
				elif uid == "c295m":
					var st_m := str(u.get("status", ""))
					if not st_m.is_empty():
						c295m_phase = st_m

	# 2. Poll MarineBaseAndDefense directly for live combat alert & hydraulic launcher elevation
	var marine_alert := false
	if _marine_base_ref != null and is_instance_valid(_marine_base_ref):
		if _marine_base_ref.has_method("is_combat_alert_active"):
			marine_alert = bool(_marine_base_ref.call("is_combat_alert_active"))
		if _marine_base_ref.has_method("get_site_elevation_deg"):
			elev_nw = maxi(elev_nw, roundi(float(_marine_base_ref.call("get_site_elevation_deg", "s400_nw"))))
			elev_ne = maxi(elev_ne, roundi(float(_marine_base_ref.call("get_site_elevation_deg", "s400_ne"))))
			elev_bs = maxi(elev_bs, roundi(float(_marine_base_ref.call("get_site_elevation_deg", "bastion_se"))))

	# 3. Poll AirfieldATCController directly for live fleet airborne count, runway, wind & C-295M phase
	var atc_air_cnt := 0
	var atc_flt_cnt := 0
	if _atc_ref != null and is_instance_valid(_atc_ref):
		if _atc_ref.has_method("get_airspace_mode_short_vi"):
			atc_short = str(_atc_ref.call("get_airspace_mode_short_vi"))
		if _atc_ref.has_method("get_runway_status_vi"):
			rwy_status = str(_atc_ref.call("get_runway_status_vi"))
		wind_dir = _get_atc_wind_dir()
		wind_kmh = _get_atc_wind_kmh()
		if GameState != null:
			wind_compass = GameState.get_wind_compass_label(float(wind_dir))
		if _atc_ref.has_method("get_fleet_count") and _atc_ref.has_method("get_fleet_record_at"):
			atc_flt_cnt = int(_atc_ref.call("get_fleet_count"))
			for fi: int in range(atc_flt_cnt):
				var rec_v: Variant = _atc_ref.call("get_fleet_record_at", fi)
				if rec_v is Dictionary:
					var rec := rec_v as Dictionary
					if bool(rec.get("active", false)):
						atc_air_cnt += 1
					if str(rec.get("id", "")) == "c295m":
						var ph_v := str(rec.get("phase_vi", ""))
						if not ph_v.is_empty():
							c295m_phase = ph_v

	# 4. Optional live C-295M delivery/flight count & phase
	var c295m_flights := -1
	if _c295_transport_ref != null and is_instance_valid(_c295_transport_ref):
		if _c295_transport_ref.has_method("get_flight_phase"):
			c295m_phase = str(_c295_transport_ref.call("get_flight_phase"))
		if _c295_transport_ref.has_method("get_completed_flights_count"):
			c295m_flights = int(_c295_transport_ref.call("get_completed_flights_count"))
		elif _c295_transport_ref.has_method("get_deliveries_count"):
			c295m_flights = int(_c295_transport_ref.call("get_deliveries_count"))
	if c295m_flights < 0 and _life_events_ref != null and is_instance_valid(_life_events_ref) and _life_events_ref.has_method("get_airlift_delivery_count"):
		c295m_flights = int(_life_events_ref.call("get_airlift_delivery_count"))

	if _status_tex != null and _status_img != null and _status_bg != null:
		_render_status_monitor_cpu(
			clock_s, day_n, weather_s, wind_dir, wind_compass, wind_kmh, wind_bf, wave_v, c4_pkt_id,
			c4_tracks.size(), c4_hostile, c4_unknown, c4_civil, c4_alert, marine_alert,
			sens_km, c295m_phase, c295m_flights, atc_air_cnt, maxi(atc_flt_cnt, 6),
			atc_short, rwy_status, aewc_link, aewc_air, aewc_alt,
			csb_pos, csb_kmh, kilo_pos, kilo_depth,
			elev_nw, elev_ne, elev_bs, ammo_nw, ammo_ne, ammo_bs, msl_cnt
		)

	if _tacmap_tex != null and _tacmap_img != null and _tacmap_bg != null:
		_render_tacmap_cpu(
			clock_s, weather_s, f_units, c4_tracks, msl_pos, sens_km,
			aewc_on_st, aewc_air, aewc_link, c4_alert, marine_alert,
			c4_pkt_id, elev_nw, elev_ne, elev_bs
		)


# ==============================================================================
# PURE CPU IMAGETEXTURE STATUS MONITOR (512x256) & TACTICAL MAP (384x384)
# (0 SubViewports, 0 Per-Frame Allocations -> -23 MB Metal RT VRAM!)
# ==============================================================================
func _build_status_monitor_bg() -> Image:
	var img := Image.create(STATUS_W, STATUS_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.07, 0.13, 1.0))
	img.fill_rect(Rect2i(14, 60, STATUS_W - 28, 1), Color(0.16, 0.46, 0.64, 1.0))
	return img


func _render_status_monitor_cpu(
	clock_str: String, day_num: int, weather_vi: String, wind_dir: int, wind_compass: String, wind_kmh: int, wind_bf: int, wave_val: float,
	c4_pkt_id: String, c4_track_cnt: int, c4_hostile_cnt: int, c4_unknown_cnt: int, c4_civil_cnt: int,
	c4_alert_lvl: int, marine_alert_active: bool, sensor_range_km: float,
	c295m_phase: String, c295m_flights: int, atc_airborne_cnt: int, atc_fleet_cnt: int,
	atc_mode_short: String, runway_status: String, aewc_link_status: String, aewc_airborne: bool, aewc_alt_m: int,
	csb_pos: Vector2, csb_kmh: float, kilo_pos: Vector2, kilo_depth_m: float,
	elev_s400_nw: int, elev_s400_ne: int, elev_bastion: int,
	ammo_s400_nw: int, ammo_s400_ne: int, ammo_bastion: int, active_missile_cnt: int
) -> void:
	_status_img.copy_from(_status_bg)
	var is_red_alert := (c4_alert_lvl >= 2 or marine_alert_active)
	var is_yellow_alert := (not is_red_alert and c4_alert_lvl == 1)
	var blink_on := (int(_sweep_angle * 2.4) % 2 == 0)

	var frame_col := Color(1.0, 0.28, 0.22, 1.0) if is_red_alert else (Color(1.0, 0.80, 0.22, 1.0) if is_yellow_alert else Color(0.14, 0.60, 0.82, 1.0))
	_draw_rect_outline(_status_img, 4, 4, STATUS_W - 8, STATUS_H - 8, frame_col, 2)

	# Header Bar
	var hdr_bg := Color(0.68, 0.10, 0.10, 1.0) if is_red_alert else (Color(0.46, 0.30, 0.06, 1.0) if is_yellow_alert else Color(0.48, 0.10, 0.12, 1.0))
	_status_img.fill_rect(Rect2i(8, 8, STATUS_W - 16, 26), hdr_bg)
	_draw_text_5x7(_status_img, "CHI HUY TRUONG DAO TRUONG SA [C4ISR LIVE]", 14, 17, 1, Color(1.0, 0.93, 0.56, 1.0))
	_draw_text_5x7(_status_img, "%s | NGAY %d" % [clock_str, day_num], STATUS_W - 122, 17, 1, Color(0.55, 0.96, 1.0, 1.0))

	# Row 1: SSCD Alert Status + Active Packet
	var led_col := Color(1.0, 0.24, 0.18, 1.0) if (is_red_alert and blink_on) else (Color(0.75, 0.16, 0.14, 1.0) if is_red_alert else (Color(1.0, 0.84, 0.22, 1.0) if is_yellow_alert else (Color(0.24, 1.0, 0.52, 1.0) if blink_on else Color(0.14, 0.82, 0.40, 1.0))))
	_photo_fill_circle(_status_img, 20, 48, 5, led_col)
	var sscd_txt := ""
	var sscd_col := Color(0.34, 1.0, 0.58, 1.0)
	if is_red_alert:
		sscd_col = Color(1.0, 0.42, 0.34, 1.0)
		var pkt_tag := c4_pkt_id if not c4_pkt_id.is_empty() else "ADIZ ALERT"
		if c4_hostile_cnt > 0:
			sscd_txt = "SSCD BAO DONG DO: %d MUC TIEU XAM NHAP | %s" % [c4_hostile_cnt, pkt_tag]
		else:
			sscd_txt = "SSCD BAO DONG CHIEN DAU: TEN LUA SAN SANG | %s" % pkt_tag
	elif is_yellow_alert:
		sscd_col = Color(1.0, 0.86, 0.30, 1.0)
		var pkt_tag_y := c4_pkt_id if not c4_pkt_id.is_empty() else "KIEM TRA IFF"
		sscd_txt = "SSCD CANH GIOI VANG: %d CHUA XAC MINH | %s" % [c4_unknown_cnt, pkt_tag_y]
	else:
		sscd_txt = "SSCD TRUC BINH THUONG | %s | SONG %.1fM" % [weather_vi.to_upper(), wave_val]
	_draw_text_5x7(_status_img, sscd_txt.left(76), 32, 45, 1, sscd_col)

	# Row 2: Live ADIZ / Sea Intruder Summary
	var trk_txt := ""
	var trk_col := Color(0.78, 0.96, 1.0, 1.0)
	if c4_track_cnt > 0:
		trk_col = Color(1.0, 0.54, 0.36, 1.0) if c4_hostile_cnt > 0 else (Color(1.0, 0.86, 0.36, 1.0) if c4_unknown_cnt > 0 else Color(0.42, 1.0, 0.66, 1.0))
		trk_txt = "ADIZ/BIEN: %d MUC TIEU (%d DO/%d VANG/%d XANH) | QUET %.1fKM" % [
			c4_track_cnt, c4_hostile_cnt, c4_unknown_cnt, c4_civil_cnt, sensor_range_km
		]
	else:
		trk_txt = "ADIZ/BIEN: 0 MUC TIEU LA | QUET %.1fKM | ATC: %s" % [sensor_range_km, atc_mode_short]
	_draw_text_5x7(_status_img, trk_txt.left(78), 16, 69, 1, trk_col)

	# Row 3: Live C-295M 8901 Phase & Airfield Flight Count
	var flt_tag := "%d CHUYEN | %d/%d BAY" % [c295m_flights, atc_airborne_cnt, atc_fleet_cnt] if c295m_flights >= 0 else "BAY: %d/%d (%s)" % [atc_airborne_cnt, atc_fleet_cnt, atc_mode_short]
	_draw_text_5x7(_status_img, ("C-295M 8901    : %s | %s" % [c295m_phase.left(20), flt_tag]).left(78), 16, 90, 1, Color(0.62, 0.94, 1.0, 1.0))

	# Row 4: Live C-295 AEW&C 8904 LINK-T Status
	var aewc_col := Color(0.24, 0.98, 1.0, 1.0) if (aewc_link_status == "LINK-T ACTIVE" or aewc_airborne) else Color(0.66, 0.82, 0.90, 1.0)
	var aewc_alt_s := "CAO %dM" % aewc_alt_m if aewc_airborne else "TRUC S2"
	_draw_text_5x7(_status_img, ("C-295 AEW&C    : %s | %s | QUET %.1fKM" % [aewc_link_status, aewc_alt_s, sensor_range_km]).left(78), 16, 111, 1, aewc_col)

	# Row 5: Live CSB 8002 Coordinates
	var csb_st := "%.1f KM/H" % csb_kmh if csb_kmh > 0.1 else ("TUAN TRA" if csb_pos.distance_to(Vector2(236.5, 58.0)) > 25.0 else "NEO CAU 3")
	_draw_text_5x7(_status_img, "CSB 8002       : X=%6.0f  Z=%6.0f | %s" % [csb_pos.x, csb_pos.y, csb_st], 16, 132, 1, Color(0.38, 0.90, 1.0, 1.0))

	# Row 6: Live Kilo 636 HQ-182 Coordinates & Depth
	var depth_s := "LAN -%.0fM" % kilo_depth_m if kilo_depth_m > 1.0 else "NOI MAT BIEN"
	_draw_text_5x7(_status_img, "KILO 636 HQ-182: X=%6.0f  Z=%6.0f | %s" % [kilo_pos.x, kilo_pos.y, depth_s], 16, 153, 1, Color(0.36, 0.98, 0.80, 1.0))

	# Row 7: Real Missile Launcher Readiness (S-400 NW/NE & Bastion-P SE)
	var sam_hot := (elev_s400_nw >= 45 or elev_s400_ne >= 45 or elev_bastion >= 45 or active_missile_cnt > 0)
	var sam_col := Color(1.0, 0.56, 0.28, 1.0) if sam_hot else Color(1.0, 0.84, 0.40, 1.0)
	var sam_txt := "S-400 TB:%2d°(%d/8) DB:%2d°(%d/8) | BASTION:%2d°(%d/4)" % [
		elev_s400_nw, ammo_s400_nw, elev_s400_ne, ammo_s400_ne, elev_bastion, ammo_bastion
	]
	if active_missile_cnt > 0:
		sam_txt += " | MSL:%d" % active_missile_cnt
	_draw_text_5x7(_status_img, sam_txt.left(78), 16, 174, 1, sam_col)

	# Row 8: Live Runway & Meteorology Telemetry
	_draw_text_5x7(_status_img, ("DB 09/27: %s | GIO %03d° %s %d KM/H C%d | SONG %.1fM" % [runway_status.left(14), wind_dir, wind_compass, wind_kmh, wind_bf, wave_val]).left(78), 16, 195, 1, Color(0.80, 0.92, 0.98, 1.0))

	# Animated Link-T Signal Equalizer Bars
	var eq_col := Color(1.0, 0.38, 0.26, 1.0) if is_red_alert else (Color(1.0, 0.80, 0.24, 1.0) if is_yellow_alert else Color(0.14, 0.76, 0.92, 1.0))
	for i in range(28):
		var bar_h := int(round(5.0 + absf(sin(_sweep_angle * 3.5 + float(i) * 0.45)) * 14.0))
		_status_img.fill_rect(Rect2i(16 + i * 17, STATUS_H - 12 - bar_h, 11, bar_h), eq_col)

	_status_tex.update(_status_img)


func _build_tacmap_bg() -> Image:
	var img := Image.create(TACMAP_W, TACMAP_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.07, 0.12, 1.0))
	var cx := TACMAP_W >> 1
	var cy := int(round(float(TACMAP_H) * 0.51))

	# Coordinate grid
	var grid_col := Color(0.05, 0.16, 0.24, 1.0)
	for gx in range(0, TACMAP_W, 24):
		img.fill_rect(Rect2i(gx, 30, 1, TACMAP_H - 52), grid_col)
	for gy in range(30, TACMAP_H - 22, 24):
		img.fill_rect(Rect2i(0, gy, TACMAP_W, 1), grid_col)

	# 4 Range rings centered on Truong Sa Lon
	var ring_col := Color(0.09, 0.38, 0.52, 1.0)
	for rr: int in [38, 76, 114, 152]:
		_draw_circle_outline(img, cx, cy, rr, ring_col)

	# Truong Sa Lon filled island ellipse + outline
	var rx := int(round(304.0 * TACMAP_SCALE_PX))
	var rz := int(round(172.0 * TACMAP_SCALE_PX))
	var fill_c := Color(0.10, 0.38, 0.26, 1.0)
	var edge_c := Color(0.32, 0.95, 0.62, 1.0)
	var rx2 := float(rx * rx)
	var rz2 := float(rz * rz)
	for dy in range(-rz, rz + 1):
		for dx in range(-rx, rx + 1):
			var d := (float(dx * dx) / rx2) + (float(dy * dy) / rz2)
			if d <= 1.0:
				_put_px(img, cx + dx, cy + dy, edge_c if d >= 0.84 else fill_c)

	# Runway 09/27 & Main Naval Pier
	var rwy_a := _world_to_tacmap(-170.0, -326.0, cx, cy)
	var rwy_b := _world_to_tacmap( 170.0, -326.0, cx, cy)
	_draw_line_px(img, rwy_a.x, rwy_a.y, rwy_b.x, rwy_b.y, Color(0.95, 0.95, 0.85, 1.0), 2)
	var pier_a := _world_to_tacmap(10.0, -2.0, cx, cy)
	var pier_b := _world_to_tacmap(224.0, -2.0, cx, cy)
	_draw_line_px(img, pier_a.x, pier_a.y, pier_b.x, pier_b.y, Color(0.82, 0.88, 0.94, 1.0), 2)
	_draw_text_5x7(img, "TRUONG SA LON", cx - 38, cy - 3, 1, Color(0.96, 0.98, 0.82, 1.0))
	return img


static func _world_to_tacmap(wx: float, wz: float, cx: int, cy: int) -> Vector2i:
	return Vector2i(
		cx + int(round((wx - ISLAND_REF_X) * TACMAP_SCALE_PX)),
		cy + int(round((wz - ISLAND_REF_Z) * TACMAP_SCALE_PX))
	)


static func _clamp_to_ring(pt: Vector2i, cx: int, cy: int, max_r: float) -> Vector2i:
	var rel := Vector2(float(pt.x - cx), float(pt.y - cy))
	var dist := rel.length()
	if dist > max_r:
		var clamped := rel * (max_r / dist)
		return Vector2i(cx + int(round(clamped.x)), cy + int(round(clamped.y)))
	return pt


func _render_tacmap_cpu(
	clock_str: String, weather_vi: String, friendly_units: Array, c4_tracks: Array, active_missiles: Array,
	sensor_range_km: float, aewc_on_station: bool, aewc_airborne: bool, aewc_link_status: String,
	alert_level: int, marine_alert_active: bool, c4_pkt_id: String,
	elev_s400_nw: int, elev_s400_ne: int, elev_bastion: int
) -> void:
	_tacmap_img.copy_from(_tacmap_bg)
	var cx := TACMAP_W >> 1
	var cy := int(round(float(TACMAP_H) * 0.51))
	var max_r := 152.0
	var is_red_alert := (alert_level >= 2 or marine_alert_active)
	var is_yellow_alert := (not is_red_alert and alert_level == 1)

	if aewc_on_station or aewc_airborne:
		_draw_circle_outline(_tacmap_img, cx, cy, 150, Color(0.20, 0.94, 1.0, 1.0))

	# Rotating radar sweep beam + faded trail
	for ti in range(5):
		var a := _sweep_angle - float(ti) * 0.065
		var f := (1.0 - float(ti) / 5.0) * 0.45
		var scol := Color(0.05 + 0.14 * f, 0.18 + 0.62 * f, 0.22 + 0.58 * f, 1.0)
		_draw_line_px(_tacmap_img, cx, cy, cx + int(round(cos(a) * max_r)), cy + int(round(sin(a) * max_r)), scol, 1)
	_draw_line_px(_tacmap_img, cx, cy, cx + int(round(cos(_sweep_angle) * max_r)), cy + int(round(sin(_sweep_angle) * max_r)), Color(0.45, 1.0, 0.94, 1.0), 2)

	# Live Missile Defense Sites (S-400 NW / NE & Bastion-P SE)
	var nw_pt := _world_to_tacmap(-221.0, -280.0, cx, cy)
	var ne_pt := _world_to_tacmap( 221.0, -278.0, cx, cy)
	var bs_pt := _world_to_tacmap( 169.0, -134.0, cx, cy)
	_tacmap_img.fill_rect(Rect2i(nw_pt.x - 2, nw_pt.y - 2, 5, 5), Color(1.0, 0.32, 0.22, 1.0) if elev_s400_nw >= 45 else Color(1.0, 0.80, 0.26, 1.0))
	_tacmap_img.fill_rect(Rect2i(ne_pt.x - 2, ne_pt.y - 2, 5, 5), Color(1.0, 0.32, 0.22, 1.0) if elev_s400_ne >= 45 else Color(1.0, 0.80, 0.26, 1.0))
	_tacmap_img.fill_rect(Rect2i(bs_pt.x - 2, bs_pt.y - 2, 5, 5), Color(1.0, 0.32, 0.22, 1.0) if elev_bastion >= 45 else Color(1.0, 0.80, 0.26, 1.0))

	# 1. Friendly aircraft & ships
	for ui: int in range(friendly_units.size()):
		var uv: Variant = friendly_units[ui]
		if not (uv is Dictionary):
			continue
		var u := uv as Dictionary
		var uid := str(u.get("id", ""))
		var dom := str(u.get("domain", "SEA"))
		var short_nm := str(u.get("short_name", uid.to_upper()))
		var upos: Vector3 = u.get("pos", Vector3.ZERO) as Vector3
		var u_active := bool(u.get("active", false))
		var pt := _clamp_to_ring(_world_to_tacmap(upos.x, upos.z, cx, cy), cx, cy, max_r - 7.0)

		if dom == "AIR":
			var is_aewc := (uid == "c295_aewc")
			var is_c295 := (uid == "c295m")
			var is_casa := (uid == "casa212")
			var is_uav := (uid == "uav01")
			var is_vn := (uid == "vn8618")
			var acol := Color(0.18, 0.98, 1.0, 1.0) if is_aewc else (Color(0.56, 0.96, 1.0, 1.0) if is_c295 else (Color(0.32, 1.0, 0.56, 1.0) if is_uav else (Color(1.0, 0.86, 0.34, 1.0) if is_vn else Color(0.46, 0.94, 0.72, 1.0))))
			_draw_tri_px(_tacmap_img, pt.x, pt.y, 4 if u_active else 3, acol)
			if is_aewc and (aewc_on_station or u_active):
				_draw_circle_outline(_tacmap_img, pt.x, pt.y, 9 + int(round(sin(_sweep_angle * 3.0) * 1.5)), Color(0.24, 1.0, 1.0, 1.0))
			if u_active:
				var lx_a := pt.x + 6 if pt.x < TACMAP_W - 58 else pt.x - 46
				_draw_text_5x7(_tacmap_img, short_nm.left(8), lx_a, clampi(pt.y - 3, 34, TACMAP_H - 30), 1, acol)
			elif is_aewc:
				_draw_text_5x7(_tacmap_img, "AEW&C", pt.x + 6, pt.y - 12, 1, acol)
			elif is_c295:
				_draw_text_5x7(_tacmap_img, "C-295M", pt.x - 10, pt.y - 20, 1, acol)
			elif is_uav:
				_draw_text_5x7(_tacmap_img, "UAV-01", pt.x - 38, pt.y - 10, 1, acol)
			elif is_casa:
				_draw_text_5x7(_tacmap_img, "CASA", pt.x - 30, pt.y - 18, 1, acol)
			elif is_vn:
				_draw_text_5x7(_tacmap_img, "VN-8618", pt.x + 8, pt.y - 3, 1, acol)
		elif dom == "SUB":
			var scol := Color(0.22, 0.96, 1.0, 1.0)
			_draw_diamond_px(_tacmap_img, pt.x, pt.y, 4, scol)
			_draw_circle_outline(_tacmap_img, pt.x, pt.y, 8, scol)
			_draw_text_5x7(_tacmap_img, "HQ-182", pt.x - 40, pt.y + 8, 1, scol)
		else:
			if uid == "csb8002":
				var csb_col := Color(0.30, 0.88, 1.0, 1.0)
				_tacmap_img.fill_rect(Rect2i(pt.x - 3, pt.y - 3, 7, 7), csb_col)
				_draw_circle_outline(_tacmap_img, pt.x, pt.y, 7, csb_col)
				_draw_text_5x7(_tacmap_img, "CSB 8002", pt.x + 8, pt.y - 3, 1, csb_col)
			elif uid == "hq571":
				var col571 := Color(1.0, 0.84, 0.34, 1.0)
				_photo_fill_circle(_tacmap_img, pt.x, pt.y, 3, col571)
				_draw_text_5x7(_tacmap_img, "HQ-571", pt.x + 7, pt.y - 3, 1, col571)
			else:
				_photo_fill_circle(_tacmap_img, pt.x, pt.y, 2, Color(0.34, 0.96, 0.60, 1.0))

	# 2. Live C4ISR dynamic ADIZ / Sea tracks
	var t_cnt := c4_tracks.size()
	for ti: int in range(t_cnt):
		var tr_v: Variant = c4_tracks[ti]
		if not (tr_v is Dictionary):
			continue
		var tr := tr_v as Dictionary
		var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
		var tpt := _clamp_to_ring(_world_to_tacmap(tp.x, tp.z, cx, cy), cx, cy, max_r - 8.0)
		var iff_s := str(tr.get("iff", "UNKNOWN"))
		var tcol := Color(1.0, 0.26, 0.20, 1.0) if iff_s == "HOSTILE" else (Color(0.30, 1.0, 0.56, 1.0) if iff_s == "CIVIL_SAFE" else Color(1.0, 0.82, 0.20, 1.0))
		var hdg_rad := deg_to_rad(float(tr.get("heading_deg", 180.0)))
		_draw_line_px(_tacmap_img, tpt.x, tpt.y, tpt.x + int(round(sin(hdg_rad) * 11.0)), tpt.y - int(round(cos(hdg_rad) * 11.0)), tcol, 1)
		_draw_diamond_px(_tacmap_img, tpt.x, tpt.y, 4, tcol)
		var ring_r := (8 + int(round(sin(_sweep_angle * 5.0) * 2.0))) if iff_s == "HOSTILE" else 7
		_draw_circle_outline(_tacmap_img, tpt.x, tpt.y, ring_r, tcol)
		var rng_km := float(tr.get("range_m", 0.0)) / 1000.0
		var tlbl := "%s %.1fK" % [str(tr.get("callsign", "TRK")).left(7), rng_km]
		var lx_t := tpt.x + 8 if tpt.x < TACMAP_W - 82 else tpt.x - 74
		_draw_text_5x7(_tacmap_img, tlbl, lx_t, clampi(tpt.y - 3, 34, TACMAP_H - 30), 1, tcol)

	# 3. Active Missiles
	for mi: int in range(active_missiles.size()):
		var mv: Variant = active_missiles[mi]
		if not (mv is Vector3):
			continue
		var mp := mv as Vector3
		var mpt := _clamp_to_ring(_world_to_tacmap(mp.x, mp.z, cx, cy), cx, cy, max_r - 8.0)
		_photo_fill_circle(_tacmap_img, mpt.x, mpt.y, 3, Color(1.0, 0.90, 0.34, 1.0))
		_draw_circle_outline(_tacmap_img, mpt.x, mpt.y, 6, Color(1.0, 0.40, 0.14, 1.0))
		_draw_text_5x7(_tacmap_img, "MSL", mpt.x + 6, mpt.y - 3, 1, Color(1.0, 0.50, 0.20, 1.0))

	# Header & Footer
	var hdr_c := Color(0.28, 0.06, 0.06, 1.0) if is_red_alert else (Color(0.22, 0.16, 0.04, 1.0) if is_yellow_alert else Color(0.04, 0.14, 0.24, 1.0))
	_tacmap_img.fill_rect(Rect2i(0, 0, TACMAP_W, 28), hdr_c)
	_draw_text_5x7(_tacmap_img, "BAN DO TAC CHIEN C4ISR TRUONG SA", 10, 11, 1, Color(0.45, 0.96, 1.0, 1.0))
	var badge_txt := c4_pkt_id if not c4_pkt_id.is_empty() else ("BAO DONG" if is_red_alert else ("CANH GIOI" if is_yellow_alert else "TRUC SSC"))
	var badge_col := Color(1.0, 0.40, 0.32, 1.0) if is_red_alert else (Color(1.0, 0.86, 0.30, 1.0) if is_yellow_alert else Color(0.36, 1.0, 0.60, 1.0))
	_draw_text_5x7(_tacmap_img, badge_txt.left(12), TACMAP_W - 76, 11, 1, badge_col)

	_tacmap_img.fill_rect(Rect2i(0, TACMAP_H - 22, TACMAP_W, 22), Color(0.04, 0.12, 0.20, 1.0))
	var ftr := "UTC+7 %s | %.1fKM | %s | MT:%d" % [clock_str, sensor_range_km, aewc_link_status.left(13), t_cnt]
	_draw_text_5x7(_tacmap_img, ftr.left(61), 10, TACMAP_H - 14, 1, Color(0.76, 0.92, 0.98, 1.0))
	var rim_col := Color(1.0, 0.32, 0.24, 1.0) if is_red_alert else (Color(1.0, 0.82, 0.26, 1.0) if is_yellow_alert else Color(0.16, 0.78, 0.94, 1.0))
	_draw_rect_outline(_tacmap_img, 1, 1, TACMAP_W - 2, TACMAP_H - 2, rim_col, 2)

	_tacmap_tex.update(_tacmap_img)


static func _put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color, thick: int = 1) -> void:
	img.fill_rect(Rect2i(x, y, w, thick), col)
	img.fill_rect(Rect2i(x, y + h - thick, w, thick), col)
	img.fill_rect(Rect2i(x, y, thick, h), col)
	img.fill_rect(Rect2i(x + w - thick, y, thick, h), col)


static func _draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	if r <= 0:
		return
	var steps := clampi(r * 4, 24, 140)
	for i in range(steps):
		var a := float(i) * (TAU / float(steps))
		_put_px(img, cx + int(round(cos(a) * float(r))), cy + int(round(sin(a) * float(r))), col)


static func _draw_diamond_px(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var span := r - absi(dy)
		for dx in range(-span, span + 1):
			_put_px(img, cx + dx, cy + dy, col)


static func _draw_tri_px(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	for dy in range(-r, r + 1):
		var span := int(round(float(dy + r) * 0.52))
		for dx in range(-span, span + 1):
			_put_px(img, cx + dx, cy + dy, col)


static func _draw_line_px(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int = 1) -> void:
	var dx := absi(x1 - x0)
	var dy := absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx - dy
	var cx := x0
	var cy := y0
	var steps := 0
	var max_steps := dx + dy + 2
	while steps < max_steps:
		_put_px(img, cx, cy, col)
		if thick > 1:
			_put_px(img, cx + 1, cy, col)
			_put_px(img, cx, cy + 1, col)
		if cx == x1 and cy == y1:
			break
		var e2 := err * 2
		if e2 > -dy:
			err -= dy
			cx += sx
		if e2 < dx:
			err += dx
			cy += sy
		steps += 1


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
						if sc <= 1:
							_put_px(img, cx + c, y0 + r, col)
						else:
							img.fill_rect(Rect2i(cx + c * sc, y0 + r * sc, sc, sc), col)

		var tone_y := y0 - 2 * sc
		if mod == 1:
			for bi in range(4):
				_put_px(img, cx + (bi - 1) * sc, y0 + 3 * sc, col)
		elif mod == 2:
			_put_px(img, cx + 1 * sc, y0 - 1 * sc, col)
			_put_px(img, cx + 2 * sc, y0 - 2 * sc, col)
			_put_px(img, cx + 3 * sc, y0 - 1 * sc, col)
			tone_y = y0 - 3 * sc
		elif mod == 3:
			_put_px(img, cx + 1 * sc, y0 - 2 * sc, col)
			_put_px(img, cx + 2 * sc, y0 - 1 * sc, col)
			_put_px(img, cx + 3 * sc, y0 - 2 * sc, col)
			tone_y = y0 - 3 * sc
		elif mod == 4:
			_put_px(img, cx + 5 * sc, y0, col)
			_put_px(img, cx + 5 * sc, y0 + sc, col)

		if tone == 1:
			_put_px(img, cx + 3 * sc, tone_y, col)
			_put_px(img, cx + 4 * sc, tone_y - sc, col)
		elif tone == 2:
			_put_px(img, cx + 1 * sc, tone_y - sc, col)
			_put_px(img, cx + 2 * sc, tone_y, col)
		elif tone == 3:
			_put_px(img, cx + 2 * sc, tone_y - sc, col)
			_put_px(img, cx + 3 * sc, tone_y - sc, col)
			_put_px(img, cx + 2 * sc, tone_y, col)
		elif tone == 4:
			_put_px(img, cx + 1 * sc, tone_y, col)
			_put_px(img, cx + 2 * sc, tone_y - sc, col)
			_put_px(img, cx + 3 * sc, tone_y, col)
		elif tone == 5:
			_put_px(img, cx + 2 * sc, y0 + 8 * sc, col)
		cx += adv
