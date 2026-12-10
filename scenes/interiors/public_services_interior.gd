extends Node3D
class_name PublicServicesInterior

## V7.9.2 Wave 2 — Walkable Public Service Interiors for "Truong Sa: Chi Huy Truong" (Godot 4.7.2 Metal iOS 30/60 FPS)
## Supports 6 configurable building variants via configure_variant(building_id):
##   - "medical_clinic"    : Tram Y Te Quan Dan Y (16m x 12m x 3.8m) — 5 Zones: Reception/Triage, Pharmacy + Vaccine Fridge, Exam + Portable Ultrasound, 3-Bed Inpatient Ward + Live 512x320 CPU ECG (0 SubViewport) + Crash Cart/O2, MEDEVAC Stretcher Bay
##   - "school"            : Truong Tieu Hoc & THCS Truong Sa (16m x 11.5m x 3.8m) — Dual Wings: West Primary (4 double desks = 8 seats, Co Thu podium) & East Middle School (3 large double desks = 6 seats, Thay Quan podium, Spratly Map & Solar System Board)
##   - "library_hall"      : Nha Van Hoa & Thu Vien (16m x 12m x 4.2m) — MultiMesh bookshelves, Tradition showcase, Crimson Stage + SpotLight3D + sculpted Guitar
##   - "mainland_terminal" : Nha Ga Cang Khach & Buu Cuc (16m x 10m x 4.0m) — Panoramic harbor windows, Glass ticket/post counters, parcels, Live HQ-571 & C-295M LED
##   - "town_cafe"         : Quan Nuoc & Tap Hoa Quan Dan (11m x 9m x 3.4m) — Gach Bong tile, Coffee Phin, Menu board, MultiMesh groceries, warm lanterns
##   - "seafood_house"     : Tram Thu Mua Hai San Au Tau (13m x 9m x 3.8m) — Wet-sheen floor, stainless sorting tables, MultiMesh tuna & squid crates, scales, nets
##
## Shared Interior Room Contract:
##   get_building_id(), get_building_name(), configure_variant(id),
##   get_spawn_transform(), get_activity_slots(), get_interactables(),
##   trigger_room_interact(action_id).

const DEFAULT_VARIANT: String = "medical_clinic"

const VALID_VARIANTS: Dictionary = {
	"medical_clinic": "Bệnh Viện Quân Dân Y Trường Sa",
	"school": "Trường Tiểu Học & THCS Trường Sa",
	"library_hall": "Nhà Văn Hóa & Thư Viện Trường Sa",
	"mainland_terminal": "Nhà Ga Cảng Khách & Bưu Cục Đất Liền",
	"town_cafe": "Quán Nước & Tạp Hóa Quân Dân",
	"seafood_house": "Trạm Thu Mua Hải Sản Âu Tàu",
}

const ECG_W: int = 512
const ECG_H: int = 320
const ECG_UPDATE_INTERVAL: float = 0.125 # ~8 Hz zero-alloc CPU ECG sweep (0 SubViewport)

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
	"^": [0x04, 0x0A, 0x11, 0x00, 0x00, 0x00, 0x00],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
	"°": [0x06, 0x09, 0x06, 0x00, 0x00, 0x00, 0x00],
	">": [0x10, 0x08, 0x04, 0x02, 0x04, 0x08, 0x10],
	"<": [0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02],
}

var _building_id: String = DEFAULT_VARIANT
var _built_variant_id: String = ""
var _building_name: String = "Bệnh Viện Quân Dân Y Trường Sa"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _game_state: Node = null
var _atc_ref: Node = null
var _c295_ref: Node = null
var _life_events: Node = null
var _last_medevac_stage_prompt: int = -1

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _local_mats: Dictionary = {}
var _owned_materials: Array[Material] = []
var _owned_textures: Array[Texture2D] = []
var _owned_screen_meshes: Array[MeshInstance3D] = []

# Animated elements (zero allocations in _process!)
var _ceiling_fans: Array[Node3D] = []
var _steam_puffs: Array[Dictionary] = []
var _globe_rotor: Node3D = null
var _anim_time: float = 0.0

# Pure CPU ImageTexture Live 512x320 ECG Monitor (0 SubViewport, 0 per-frame allocations!)
var _ecg_bg: Image = null
var _ecg_img: Image = null
var _ecg_tex: ImageTexture = null
var _ecg_mat: StandardMaterial3D = null
var _ecg_accum: float = 0.0

# Pure CPU ImageTexture Live 512x256 Mainland Port HQ-571 & C-295M LED Board (0 SubViewport -> -13 MB VRAM!)
const FERRY_LED_W: int = 512
const FERRY_LED_H: int = 256
const FERRY_LED_INTERVAL: float = 0.35 # ~3 Hz live schedule & ATC board update
var _ferry_led_bg: Image = null
var _ferry_led_img: Image = null
var _ferry_led_tex: ImageTexture = null
var _ferry_led_mat: StandardMaterial3D = null
var _ferry_led_accum: float = 0.0
var _live_feed_paused: bool = false

# V11.0.0: Live SAR Rescued Fisherman Patient on Inpatient Bed 1 (1 Hz safe IslandLifeEvents sync, 0 per-frame allocs!)
class _SARPatientBedActor extends Node3D:
	var is_sar_patient: bool = true
	var is_bed_patient: bool = true
	var is_military: bool = false
	var body_type: String = "male_adult"
	var display_name: String = "Ngư dân cứu hộ"
	var _rig: Dictionary = {}
	var _current_anim: String = "sleep_lie"
	var _anim_phase: float = 0.0
	var _in_family_scene: bool = false
	var _family_scene_pose: String = "sleep_lie"

	func enter_family_scene_pose(_world_pos: Vector3, _yaw: float, pose_name: String) -> void:
		_in_family_scene = true
		_family_scene_pose = pose_name if not pose_name.is_empty() else "bed_handshake"
		_current_anim = _family_scene_pose
		_anim_phase = 0.0
		if not _rig.is_empty():
			HumanoidRigHelper.apply_pose(_rig, _family_scene_pose, 0.0, 0.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.46, 0.016)
			HumanoidRigHelper.set_face_expression(_rig, 0.0, 1)

	func exit_family_scene_pose() -> void:
		_in_family_scene = false
		_family_scene_pose = "sleep_lie"
		_current_anim = "sleep_lie"
		if not _rig.is_empty():
			HumanoidRigHelper.set_face_expression(_rig, 0.0, 0)
			HumanoidRigHelper.apply_pose(_rig, "sleep_lie", 0.0, 0.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.46, 0.016)


const SAR_PATIENT_POLL_INTERVAL: float = 1.0
const WARD_BED_1_POS := Vector3(6.05, 0.60, -4.15)
const WARD_BED_3_POS := Vector3(6.05, 0.60,  1.25)
var _sar_patient_root: Node3D = null
var _sar_patient_actor: _SARPatientBedActor = null
var _sar_patient_rig: Dictionary = {}
var _sar_iv_drop: MeshInstance3D = null
var _sar_visit_anchor: Marker3D = null
var _sar_visit_entry: Dictionary = {}
var _sar_patient_active: bool = false
var _sar_patient_info: Dictionary = {}
var _sar_patient_visited_local: bool = false
var _sar_patient_last_key: String = ""
var _sar_patient_last_rem_sec: float = -1.0
var _sar_patient_applied_seed: int = -1
var _sar_patient_poll_accum: float = 0.0
var _sar_patient_pose_accum: float = 0.0
var _family_director_ref: Node = null
var _sar_handshake_was_playing: bool = false


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR ROOM CONTRACT
# ==============================================================================
func _ready() -> void:
	_resolve_world_service_refs()
	if _built_variant_id.is_empty():
		_build_current_variant()
	if _building_id == "medical_clinic":
		_sync_sar_patient_state(true)
	if _ecg_tex != null:
		_render_ecg_live()
	_refresh_all_viewports(true)


func set_live_feed_paused(paused: bool) -> void:
	if _live_feed_paused == paused:
		return
	_live_feed_paused = paused
	if not paused and is_inside_tree():
		_ecg_accum = 0.0
		_ferry_led_accum = 0.0
		_refresh_all_viewports(true)


func _exit_tree() -> void:
	_release_owned_resources()
	_ceiling_fans.clear()
	_steam_puffs.clear()
	_activity_slots.clear()
	_interactables.clear()
	_local_mats.clear()
	_globe_rotor = null
	_room_root = null
	_spawn_point = null
	if _sar_patient_actor != null and is_instance_valid(_sar_patient_actor):
		_sar_patient_actor._rig.clear()
	_sar_patient_actor = null
	_sar_patient_root = null
	_sar_patient_rig.clear()
	_sar_iv_drop = null
	_sar_visit_anchor = null
	_sar_visit_entry.clear()
	_sar_patient_active = false
	_sar_patient_info.clear()
	_sar_patient_visited_local = false
	_sar_patient_last_key = ""
	_sar_patient_last_rem_sec = -1.0
	_sar_patient_applied_seed = -1
	_family_director_ref = null
	_sar_handshake_was_playing = false
	_game_state = null
	_atc_ref = null
	_c295_ref = null
	_life_events = null
	_last_medevac_stage_prompt = -1


func _release_owned_resources() -> void:
	for smi: MeshInstance3D in _owned_screen_meshes:
		if smi != null and is_instance_valid(smi):
			smi.material_override = null
			if smi.mesh is PrimitiveMesh:
				(smi.mesh as PrimitiveMesh).material = null
			elif smi.mesh is ArrayMesh and (smi.mesh as ArrayMesh).get_surface_count() > 0:
				(smi.mesh as ArrayMesh).surface_set_material(0, null)
			smi.mesh = null
	_owned_screen_meshes.clear()

	if _ecg_mat != null:
		_ecg_mat.albedo_texture = null
		_ecg_mat.emission_texture = null
	if _ferry_led_mat != null:
		_ferry_led_mat.albedo_texture = null
		_ferry_led_mat.emission_texture = null
	for mat: Material in _owned_materials:
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	for k in _local_mats.keys():
		var lm_v: Variant = _local_mats[k]
		if lm_v is StandardMaterial3D:
			var lsm := lm_v as StandardMaterial3D
			lsm.albedo_texture = null
			lsm.normal_texture = null
			lsm.roughness_texture = null
			lsm.emission_texture = null
	_owned_materials.clear()
	_owned_textures.clear()
	_ecg_bg = null
	_ecg_img = null
	_ecg_tex = null
	_ecg_mat = null
	_ecg_accum = 0.0
	_ferry_led_bg = null
	_ferry_led_img = null
	_ferry_led_tex = null
	_ferry_led_mat = null
	_ferry_led_accum = 0.0


func _resolve_world_service_refs() -> void:
	var tree: SceneTree = get_tree() if is_inside_tree() else (Engine.get_main_loop() as SceneTree)
	if tree == null:
		return
	var root_n := tree.root
	if root_n != null:
		if _game_state == null or not is_instance_valid(_game_state):
			_game_state = root_n.get_node_or_null("GameState")
		if _life_events == null or not is_instance_valid(_life_events):
			_life_events = root_n.get_node_or_null("IslandLifeEvents")
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	if _c295_ref == null or not is_instance_valid(_c295_ref):
		_c295_ref = tree.get_first_node_in_group("c295_transport")


func _process(delta: float) -> void:
	_anim_time += delta

	for fan: Node3D in _ceiling_fans:
		if is_instance_valid(fan):
			fan.rotation.y += delta * 4.2

	if _globe_rotor != null and is_instance_valid(_globe_rotor):
		_globe_rotor.rotation.y += delta * 0.78

	# Lightweight rising coffee/tea steam puffs in town_cafe (zero particles, zero allocations!)
	for si in range(_steam_puffs.size()):
		var puff: Dictionary = _steam_puffs[si]
		var node := puff["node"] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var phase: float = fposmod(_anim_time * float(puff["speed"]) + float(puff["phase"]), 1.0)
		var base_p: Vector3 = puff["base_pos"]
		var drift_x: float = sin(_anim_time * 2.2 + float(puff["phase"]) * TAU) * 0.018 * phase
		var drift_z: float = cos(_anim_time * 1.9 + float(puff["phase"]) * TAU) * 0.014 * phase
		node.position = Vector3(base_p.x + drift_x, base_p.y + phase * 0.22, base_p.z + drift_z)
		var sc: float = sin(phase * PI) * 1.15
		node.scale = Vector3(maxf(sc, 0.05), maxf(sc * 1.25, 0.05), maxf(sc, 0.05))

	# Live CPU ImageTexture 512x320 ECG Monitor (~8 Hz, 0 SubViewport, 0 per-frame allocations!)
	if not _live_feed_paused and _ecg_tex != null and _ecg_img != null and _ecg_bg != null:
		_ecg_accum += delta
		if _ecg_accum >= ECG_UPDATE_INTERVAL:
			_ecg_accum = 0.0
			_render_ecg_live()

	# V11.0.0: 1 Hz SAR Inpatient sync + gentle breathing & saline drip animation on Bed 1 (0 allocs!)
	if _building_id == "medical_clinic":
		_sar_patient_poll_accum += delta
		if _sar_patient_poll_accum >= SAR_PATIENT_POLL_INTERVAL:
			_sar_patient_poll_accum = 0.0
			_sync_sar_patient_state(false)
		if _sar_patient_active:
			if _sar_iv_drop != null and is_instance_valid(_sar_iv_drop):
				var dp := fposmod(_anim_time * 0.82, 1.0)
				_sar_iv_drop.position.y = lerpf(1.615, 1.505, dp * dp)
			if not _sar_patient_rig.is_empty():
				var fam_playing: bool = _is_family_director_playing()
				var actor_in_scene: bool = (
					_sar_patient_actor != null
					and is_instance_valid(_sar_patient_actor)
					and _sar_patient_actor._in_family_scene
				)
				if fam_playing or actor_in_scene:
					_sar_handshake_was_playing = true
					if actor_in_scene:
						_sar_patient_actor._anim_phase += delta
						HumanoidRigHelper.apply_pose(
							_sar_patient_rig,
							_sar_patient_actor._family_scene_pose,
							_sar_patient_actor._anim_phase,
							0.0,
							clampf(delta * 10.0, 0.0, 1.0),
							0.0,
							0.0,
							0.0,
							0.0,
							0.46,
							delta
						)
				else:
					if _sar_handshake_was_playing:
						_sar_handshake_was_playing = false
						_sar_patient_pose_accum = 0.0
						HumanoidRigHelper.set_face_expression(_sar_patient_rig, 0.0, 0)
						HumanoidRigHelper.apply_pose(_sar_patient_rig, "sleep_lie", _anim_time, 0.0, 0.35, 0.0, 0.0, 0.0, 0.0, 0.46, delta)
					else:
						_sar_patient_pose_accum += delta
						if _sar_patient_pose_accum >= 0.10:
							var pdt := _sar_patient_pose_accum
							_sar_patient_pose_accum = 0.0
							HumanoidRigHelper.apply_pose(_sar_patient_rig, "sleep_lie", _anim_time, 0.0, 0.25, 0.0, 0.0, 0.0, 0.0, 0.46, pdt)

	# Live CPU ImageTexture 512x256 Mainland Port HQ-571 & C-295M LED Board (~3 Hz, 0 SubViewport!)
	if not _live_feed_paused and _ferry_led_tex != null and _ferry_led_img != null and _ferry_led_bg != null:
		_ferry_led_accum += delta
		if _ferry_led_accum >= FERRY_LED_INTERVAL:
			_ferry_led_accum = 0.0
			_render_ferry_led_live()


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
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 2.8))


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
			result["toast"] = "Bước ra khỏi %s, trở lại Đảo Trường Sa Lớn." % _building_name
			result["portal_target"] = "exit_to_island"
		"medical_checkup":
			result["toast"] = "Bác sĩ Quân Dân Y đã khám tổng quát: Nhịp tim 72 BPM, huyết áp 118/76 ổn định! Hồi phục 100% Thể lực."
			result["stamina_delta"] = 100.0
			result["buff_name"] = "Sức khỏe dồi dào"
		"ultrasound_exam":
			result["toast"] = "[SIÊU ÂM DI ĐỘNG] Kiểm tra máy siêu âm 3.5 MHz & bàn khám: đầu dò ổn định, hình ảnh sắc nét, sẵn sàng cấp cứu ngư dân & chiến sĩ!"
			result["stamina_delta"] = 10.0
		"medevac_air_transfer", "confirm_medevac_transfer":
			return _handle_medevac_air_transfer()
		"visit_sar_patient":
			return _handle_visit_sar_patient()
		"inspect_class":
			result["toast"] = "Thăm Khối Tiểu Học (Cô giáo Nguyễn Minh Thư): 8 em nhỏ đồng thanh chào Thủ Trưởng và đọc bài 'Em yêu biển đảo quê hương'!"
		"inspect_ms_class":
			result["toast"] = "Thăm Khối THCS (Thầy Quân): Các em học sinh lớp 6-9 đang học Địa lý Quần đảo Trường Sa & Hệ Mặt Trời vô cùng hào hứng!"
			result["morale_delta"] = 2.0
		"play_guitar":
			result["action"] = "start_guitar_minigame"
			result["stage_world_pos"] = to_global(Vector3(0.0, 0.45, -3.55))
			result["stage_yaw"] = PI
			result["room_root"] = self
		"read_archive":
			result["toast"] = "Đọc Hồ sơ Truyền thống Trường Sa: Lịch sử bảo vệ chủ quyền Hoàng Sa – Trường Sa và những tấm gương anh hùng Hải quân Nhân dân Việt Nam."
		"check_ferry":
			result["toast"] = _build_ferry_status_toast()
		"drink_cafe":
			result["toast"] = "Thưởng thức ly cà phê phin đá đậm đà tại Quán Nước Quân Dân, trò chuyện thân mật cùng cán bộ & bà con thị trấn (+30 Thể lực)."
			result["stamina_delta"] = 30.0
			result["buff_name"] = "Tỉnh táo sảng khoái"
		"inspect_seafood":
			result["toast"] = "Sản lượng Âu tàu hôm nay đạt 920 kg hải sản tươi sống; đã cấp đầy đủ đá lạnh và nước ngọt miễn phí cho các tàu cá KH-901, BD-942, QNg-918!"
		_:
			result["toast"] = "Đã kiểm tra khu vực %s." % _building_name

	return result


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func _handle_medevac_air_transfer() -> Dictionary:
	_resolve_world_service_refs()
	var result: Dictionary = {
		"toast": "",
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}

	var toast_msg := ""
	var dispatched_via_signal := false
	if _life_events != null and is_instance_valid(_life_events) and _life_events.has_method("confirm_medevac_transfer"):
		dispatched_via_signal = not _life_events.get_signal_connection_list("medevac_dispatch_requested").is_empty()
		var ev_res_v: Variant = _life_events.call("confirm_medevac_transfer", "medical_clinic")
		if ev_res_v is Dictionary:
			var ev_res := ev_res_v as Dictionary
			toast_msg = str(ev_res.get("toast", ""))
			result["medevac_confirmed"] = bool(ev_res.get("ok", true))
			result["medevac_completed"] = bool(ev_res.get("completed", false))
			result["medevac_stage"] = int(ev_res.get("stage", 2))

	# Fallback direct dispatch to C-295M 8901 if still parked at Stand 1 (e.g. if main_world has not connected medevac_dispatch_requested yet)
	var storm_f := float(_game_state.get("storm_factor")) if _game_state != null else (GameState.storm_factor if GameState != null else 0.0)
	var storm_hold := (
		storm_f > 0.60
		or (
			_atc_ref != null
			and is_instance_valid(_atc_ref)
			and _atc_ref.has_method("get_airspace_mode_short_vi")
			and str(_atc_ref.call("get_airspace_mode_short_vi")) == "HOÃN BÃO"
		)
	)
	var c295_phase := ""
	if _c295_ref != null and is_instance_valid(_c295_ref):
		var c295_phase_id_v: Variant = _c295_ref.get("_phase")
		var c295_parked := (c295_phase_id_v is int and int(c295_phase_id_v) == 0)
		if (not dispatched_via_signal or c295_parked) and not storm_hold:
			if _c295_ref.has_method("dispatch_medevac_flight"):
				_c295_ref.call("dispatch_medevac_flight", false)
			elif _c295_ref.has_method("dispatch_supply_flight"):
				_c295_ref.call("dispatch_supply_flight", true, false)
		if _c295_ref.has_method("get_flight_phase"):
			c295_phase = str(_c295_ref.call("get_flight_phase"))

	if toast_msg.is_empty():
		toast_msg = "[MEDEVAC] Bệnh Viện Quân Dân Y Trường Sa đã xác nhận lệnh chuyển tuyến cấp cứu đường không ra Nhà Ga Hàng Không lên C-295M 8901!"
	if storm_hold:
		toast_msg += " (ĐB 09/27 đang HOÃN BÃO -> kíp bay C-295M trực cất cánh ngay khi tâm bão giảm)"
	elif not c295_phase.is_empty():
		toast_msg += " | C-295M 8901: %s." % c295_phase

	_update_medevac_prompt(true)
	_refresh_all_viewports(true)
	result["toast"] = toast_msg
	return result


func _update_medevac_prompt(force: bool = false) -> void:
	if _building_id != "medical_clinic":
		return
	var stage_code := 0
	var done_once := false
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_method("get_medevac_stage"):
			stage_code = int(_life_events.call("get_medevac_stage"))
		if _life_events.has_method("is_air_medevac_completed"):
			done_once = bool(_life_events.call("is_air_medevac_completed"))
	var key := stage_code * 2 + (1 if done_once else 0)
	if not force and key == _last_medevac_stage_prompt:
		return
	_last_medevac_stage_prompt = key

	var next_prompt := "[E] Xác Nhận Chuyển Tuyến Cấp Cứu Đường Không MEDEVAC -> C-295M"
	if stage_code == 1:
		next_prompt = "[E] KHẨN: Xác Nhận Chuyển Ngư Dân MEDEVAC Ra Nhà Ga -> C-295M 8901"
	elif done_once:
		next_prompt = "[E] Kích Hoạt Diễn Tập / Chuyển Tuyến MEDEVAC (C-295M 8901)"

	for item: Dictionary in _interactables:
		if str(item.get("id", "")) == "medevac_air_transfer":
			item["prompt"] = next_prompt
			break


func _build_sar_patient_bed1(m_blanket: Material, m_glass: Material) -> void:
	# Rescued fisherman resting on Inpatient Bed 1 (ward_bed_1 @ (6.05, 0.60, -4.15)),
	# toggled live from IslandLifeEvents.get_active_sar_patient() (hidden cleanly when inactive!).
	_sar_patient_root = Node3D.new()
	_sar_patient_root.name = "SARPatientBed1"
	_sar_patient_root.set_meta("no_batch", true)
	_sar_patient_root.visible = false
	_room_root.add_child(_sar_patient_root)

	_sar_patient_actor = _SARPatientBedActor.new()
	_sar_patient_actor.name = "SARPatientBed1Actor"
	# Shifted +0.18m East toward pillow (6.23 vs 6.05) so feet stay >= 0.14m inside Bed 1 footboard (X=5.17)!
	_sar_patient_actor.position = Vector3(6.23, 0.60, -4.15)
	_sar_patient_actor.rotation.y = PI * 0.5 # Head resting cleanly on East pillow (6.87, 0.655, -4.15), legs extending West
	_sar_patient_root.add_child(_sar_patient_actor)

	_sar_patient_rig = HumanoidRigHelper.build_character_rig(_sar_patient_actor, false, "male_adult")
	_sar_patient_actor._rig = _sar_patient_rig
	_sar_patient_applied_seed = -1
	if not _sar_patient_rig.is_empty():
		var init_app: Dictionary = VehicleCrewVisualMount._build_deterministic_seed_appearance(14001, {"sar_swimmer": false})
		init_app["hat"] = "none"
		init_app["gear"] = "none"
		init_app["shoes"] = Color(0.84, 0.88, 0.90)
		HumanoidRigHelper.apply_appearance(_sar_patient_rig, init_app)
		_apply_sar_patient_bed1_hygiene()
		HumanoidRigHelper.apply_pose(_sar_patient_rig, "sleep_lie", 0.0, 0.0, 1.0, 0.0, 0.0)

	# Draped teal-blue medical recovery blanket (+0.04m raised top, snug chest-to-ankle coverage -> 0mm belt/knee/shoe clip!)
	var blank_mesh := BoxMesh.new()
	blank_mesh.size = Vector3(1.22, 0.21, 0.76)
	blank_mesh.material = m_blanket
	var blank_mi := MeshInstance3D.new()
	blank_mi.name = "SARPatientBlanket"
	blank_mi.mesh = blank_mesh
	blank_mi.position = Vector3(5.97, 0.775, -4.15)
	blank_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sar_patient_root.add_child(blank_mi)
	_owned_screen_meshes.append(blank_mi)

	# Gently dripping saline droplet inside Bed 1 IV stand drip chamber at (7.12, 1.56, -4.93)
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.011
	drop_mesh.height = 0.022
	drop_mesh.radial_segments = 8
	drop_mesh.rings = 4
	drop_mesh.material = m_glass
	_sar_iv_drop = MeshInstance3D.new()
	_sar_iv_drop.name = "SARPatientIVDripDrop"
	_sar_iv_drop.mesh = drop_mesh
	_sar_iv_drop.position = Vector3(7.12, 1.58, -4.93)
	_sar_iv_drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sar_patient_root.add_child(_sar_iv_drop)
	_owned_screen_meshes.append(_sar_iv_drop)

	# Dynamic interaction anchor beside Bed 1 (added to _interactables ONLY while SAR patient is active!)
	_sar_visit_anchor = Marker3D.new()
	_sar_visit_anchor.name = "Interact_visit_sar_patient"
	_sar_visit_anchor.position = Vector3(4.55, 0.95, -4.15)
	_room_root.add_child(_sar_visit_anchor)
	_sar_visit_entry = {
		"id": "visit_sar_patient",
		"prompt": "[E] Thăm hỏi ngư dân vừa cứu hộ",
		"node": _sar_visit_anchor,
		"radius": 2.6,
	}


func _apply_sar_patient_bed1_hygiene() -> void:
	if _sar_patient_rig.is_empty():
		return
	var bm := _sar_patient_rig.get("body_mesh") as MeshInstance3D
	if bm != null and is_instance_valid(bm):
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _sar_patient_actor != null and is_instance_valid(_sar_patient_actor):
		_disable_subtree_shadows(_sar_patient_actor)
	# Collapse protruding shoe tips cleanly into ankles under the medical blanket (0mm poke-through, 0 discard!)
	var skel := _sar_patient_rig.get("skeleton") as Skeleton3D
	var bone_ids: PackedInt32Array = _sar_patient_rig.get("bone_ids", PackedInt32Array())
	if skel != null and bone_ids.size() > HumanoidRigHelper.BoneSlot.TOE_R:
		for slot_id: int in [
			HumanoidRigHelper.BoneSlot.FOOT_L,
			HumanoidRigHelper.BoneSlot.FOOT_R,
		]:
			var bid := bone_ids[slot_id]
			if bid >= 0:
				skel.set_bone_pose_scale(bid, Vector3(0.18, 0.18, 0.18))
		for slot_id: int in [
			HumanoidRigHelper.BoneSlot.TOE_L,
			HumanoidRigHelper.BoneSlot.TOE_R,
		]:
			var bid := bone_ids[slot_id]
			if bid >= 0:
				skel.set_bone_pose_scale(bid, Vector3(0.01, 0.01, 0.01))


func _disable_subtree_shadows(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_subtree_shadows(child)


func _fetch_active_sar_patient_safe() -> Dictionary:
	_resolve_world_service_refs()
	if _life_events != null and is_instance_valid(_life_events) and _life_events.has_method("get_active_sar_patient"):
		var raw_v: Variant = _life_events.call("get_active_sar_patient")
		if raw_v is Dictionary:
			var d := raw_v as Dictionary
			if bool(d.get("active", false)):
				return d
	return {}


func sync_sar_patient_now() -> void:
	_sync_sar_patient_state(true)


func _sync_sar_patient_state(force: bool = false) -> void:
	if _building_id != "medical_clinic":
		return
	var info := _fetch_active_sar_patient_safe()
	var is_active := not info.is_empty()
	if not is_active:
		_sar_patient_visited_local = false
		_sar_patient_last_rem_sec = -1.0

	var pname := str(info.get("name", ""))
	var unit_id := str(info.get("rescue_unit_id", ""))
	var case_seq := int(info.get("mission_seq", info.get("seq", 0)))
	var rem_sec := float(info.get("remaining_sec", 0.0))
	var prev_seq := int(_sar_patient_info.get("mission_seq", _sar_patient_info.get("seq", 0)))
	var prev_case_id := "%d|%s|%s" % [prev_seq, str(_sar_patient_info.get("name", "")), str(_sar_patient_info.get("rescue_unit_id", ""))]
	var next_case_id := "%d|%s|%s" % [case_seq, pname, unit_id]
	var is_new_case := is_active and (
		(not _sar_patient_active)
		or (next_case_id != prev_case_id)
		or (_sar_patient_last_rem_sec >= 0.0 and rem_sec > _sar_patient_last_rem_sec + 5.0)
	)
	if is_new_case:
		_sar_patient_visited_local = bool(info.get("visited", false))
	if is_active:
		_sar_patient_last_rem_sec = rem_sec

	var seed_val: int = maxi(1, int(info.get("appearance_seed", 14001)))
	var is_visited := bool(info.get("visited", false)) or _sar_patient_visited_local
	var sig_key := "%d|%d|%s|%s|%d|%d" % [1 if is_active else 0, case_seq, pname, unit_id, 1 if is_visited else 0, seed_val]
	if not force and sig_key == _sar_patient_last_key and (not is_active or seed_val == _sar_patient_applied_seed):
		return

	_sar_patient_last_key = sig_key
	_sar_patient_active = is_active
	_sar_patient_info = info

	if is_active and seed_val != _sar_patient_applied_seed and not _sar_patient_rig.is_empty():
		var app_dict: Dictionary = VehicleCrewVisualMount._build_deterministic_seed_appearance(seed_val, {"sar_swimmer": false})
		app_dict["hat"] = "none"
		app_dict["gear"] = "none"
		app_dict["shoes"] = Color(0.84, 0.88, 0.90)
		HumanoidRigHelper.apply_appearance(_sar_patient_rig, app_dict)
		_apply_sar_patient_bed1_hygiene()
		_sar_patient_applied_seed = seed_val

	if _sar_patient_root != null and is_instance_valid(_sar_patient_root):
		_sar_patient_root.visible = is_active

	# Redirect LivingIslandAI "ward_bed_1" slot (used 24/7 by fish_6/fish_7) to unoccupied Bed 3 while SAR patient
	# occupies Bed 1, and restore Bed 1 cleanly when discharged -> 0 NPC overlap on Bed 1!
	_redirect_ward_bed1_slot(is_active)

	# Add/remove Bed 1 interactable cleanly so Bed 1 stays empty & uncluttered when no patient is admitted!
	var existing_idx := -1
	for i in range(_interactables.size()):
		if str(_interactables[i].get("id", "")) == "visit_sar_patient":
			existing_idx = i
			break
	if is_active and _sar_visit_anchor != null and is_instance_valid(_sar_visit_anchor):
		var display_name := pname if not pname.is_empty() else "vừa cứu hộ"
		_sar_visit_entry["prompt"] = (
			"[E] Thăm hỏi ngư dân %s (Đang hồi phục ổn định)" % display_name
			if is_visited
			else "[E] Thăm hỏi ngư dân vừa cứu hộ"
		)
		if existing_idx < 0:
			_interactables.append(_sar_visit_entry)
		else:
			_interactables[existing_idx] = _sar_visit_entry
	elif existing_idx >= 0:
		_interactables.remove_at(existing_idx)

	if _ecg_tex != null and _ecg_img != null and _ecg_bg != null:
		_render_ecg_live()


func _redirect_ward_bed1_slot(redirect_to_bed3: bool) -> void:
	var target_pos := WARD_BED_3_POS if redirect_to_bed3 else WARD_BED_1_POS
	for i in range(_activity_slots.size()):
		var slot: Dictionary = _activity_slots[i]
		if str(slot.get("name", "")) == "ward_bed_1":
			var mk := slot.get("marker") as Marker3D
			if mk != null and is_instance_valid(mk):
				mk.position = target_pos
				slot["transform"] = mk.transform
			else:
				slot["transform"] = Transform3D(Basis(Vector3.UP, PI * 0.5), target_pos)
			break


func _format_rescue_unit_label(info: Dictionary) -> String:
	var lbl := str(info.get("rescue_unit_label", "")).strip_edges()
	if not lbl.is_empty():
		return lbl
	var uid := str(info.get("rescue_unit_id", "")).strip_edges().to_lower()
	match uid:
		"ec225", "ec225_pad":
			return "Trực thăng EC-225"
		"vn8618", "vn8618_pad":
			return "Trực thăng VN-8618"
		"csb8002", "pier3_csb8002":
			return "Tàu CSB 8002"
		"csb8005", "pier3_csb8005":
			return "Tàu CSB 8005"
		_:
			return "lực lượng tìm kiếm cứu nạn Trường Sa"


func _handle_visit_sar_patient() -> Dictionary:
	var result: Dictionary = {
		"toast": "",
		"modal": "",
		"stamina_delta": 0.0,
		"morale_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}
	var info := _fetch_active_sar_patient_safe()
	if info.is_empty():
		_sync_sar_patient_state(true)
		result["toast"] = "Giường 1 hiện đã trống — ngư dân đã bình phục xuất viện an toàn."
		return result

	var pname := str(info.get("name", "Ngư dân")).strip_edges()
	var vessel := str(info.get("vessel_name", "")).strip_edges()
	var province := str(info.get("province", "")).strip_edges()
	var unit_lbl := _format_rescue_unit_label(info)
	var vessel_lbl := vessel if (vessel.begins_with("Tàu") or vessel.begins_with("tàu")) else ("Tàu %s" % vessel)
	var suffix := ""
	if not vessel.is_empty() and not province.is_empty():
		suffix = " (%s · %s)" % [vessel_lbl, province]
	elif not vessel.is_empty():
		suffix = " (%s)" % vessel_lbl
	elif not province.is_empty():
		suffix = " (%s)" % province

	var already_visited := bool(info.get("visited", false)) or _sar_patient_visited_local
	var reply_line := ""
	if not already_visited:
		_sar_patient_visited_local = true
		if _life_events != null and is_instance_valid(_life_events) and _life_events.has_method("mark_sar_patient_visited"):
			_life_events.call("mark_sar_patient_visited")
		result["morale_delta"] = 10.0
		reply_line = "Cảm ơn %s cùng đội ngũ quân y Trường Sa đã kịp thời cứu sống tôi giữa biển khơi!" % unit_lbl
		result["toast"] = "[BỆNH VIỆN QUÂN DÂN Y] Ngư dân %s%s xúc động nắm tay Thủ Trưởng: '%s' (+10 Tình Quân Dân)" % [pname, suffix, reply_line]
	else:
		reply_line = "Cảm ơn Thủ Trưởng đã ân cần thăm hỏi! Tôi đang hồi phục ổn định nhờ đội ngũ quân y trên đảo."
		result["toast"] = "[BỆNH VIỆN QUÂN DÂN Y] Ngư dân %s%s đang nghỉ ngơi hồi phục ổn định (76 BPM) sau khi được %s đưa về cấp cứu kịp thời." % [pname, suffix, unit_lbl]

	_sync_sar_patient_state(true)
	if _sar_patient_root != null and is_instance_valid(_sar_patient_root) and _sar_patient_root.visible:
		_trigger_sar_patient_handshake(pname, reply_line)
	return result


func _resolve_family_director() -> Node:
	if _family_director_ref != null and is_instance_valid(_family_director_ref):
		return _family_director_ref
	var tree: SceneTree = get_tree() if is_inside_tree() else (Engine.get_main_loop() as SceneTree)
	if tree == null or tree.root == null:
		return null
	var cur_scene: Node = tree.current_scene
	if cur_scene != null and is_instance_valid(cur_scene) and cur_scene.has_method("get_family_director"):
		var fd_v: Variant = cur_scene.call("get_family_director")
		if fd_v is Node and is_instance_valid(fd_v as Node):
			_family_director_ref = fd_v as Node
			return _family_director_ref
	var found: Node = tree.root.find_child("FamilyLifeDirector", true, false)
	if found != null and is_instance_valid(found):
		_family_director_ref = found
		return _family_director_ref
	return null


func _is_family_director_playing() -> bool:
	var director: Node = _resolve_family_director()
	if director == null or not is_instance_valid(director):
		return false
	var playing_v: Variant = director.get("is_playing")
	return playing_v is bool and bool(playing_v)


func _trigger_sar_patient_handshake(patient_name: String, reply_line: String) -> bool:
	var target_node: Node3D = _sar_patient_actor if (_sar_patient_actor != null and is_instance_valid(_sar_patient_actor)) else _sar_patient_root
	if target_node == null or not is_instance_valid(target_node):
		return false
	if _sar_patient_actor != null and is_instance_valid(_sar_patient_actor):
		var clean_nm := patient_name.strip_edges()
		if not clean_nm.is_empty():
			var has_prefix := clean_nm.begins_with("Ngư dân") or clean_nm.begins_with("ngư dân")
			_sar_patient_actor.display_name = clean_nm if has_prefix else ("Ngư dân %s" % clean_nm)
	var tree: SceneTree = get_tree() if is_inside_tree() else (Engine.get_main_loop() as SceneTree)
	if tree != null and tree.current_scene != null and is_instance_valid(tree.current_scene):
		if tree.current_scene.has_method("play_sar_patient_handshake"):
			var ok_mw: Variant = tree.current_scene.call("play_sar_patient_handshake", target_node, reply_line)
			if ok_mw is bool and bool(ok_mw):
				_sar_handshake_was_playing = true
				return true
	var director: Node = _resolve_family_director()
	if director != null and is_instance_valid(director) and director.has_method("play_handshake_scene"):
		var ok_fd: Variant = director.call("play_handshake_scene", target_node, reply_line)
		if ok_fd is bool and bool(ok_fd):
			_sar_handshake_was_playing = true
			return true
	return false


func _build_ferry_status_toast() -> String:
	_resolve_world_service_refs()
	var h: float = float(_game_state.time_of_day) if _game_state != null else 6.75
	var clock: String = String(_game_state.get_time_string()) if _game_state != null else "06:45"
	var ferry_line := ""
	if (h >= 8.50 and h <= 11.50) or (h >= 15.00 and h <= 18.00):
		ferry_line = "Lịch tàu HQ-571 (%s): Tàu ĐANG CẬP CẢNG ĐẤT LIỀN! Đã chuyển túi thư từ đảo về đất liền thành công." % clock
	elif (h >= 7.833 and h < 8.50) or (h >= 14.333 and h < 15.00):
		ferry_line = "Lịch tàu HQ-571 (%s): Tàu ĐANG TIẾN VÀO CẦU CẢNG! Bưu cục đã đóng gói xong bưu phẩm gửi đất liền." % clock
	elif h < 8.50:
		ferry_line = "Lịch tàu HQ-571 (%s): Chuyến sáng cập cảng lúc 08:30 (chuyến chiều 15:00). Đã gửi thư vào hòm thư Bưu cục Trường Sa!" % clock
	elif h < 15.00:
		ferry_line = "Lịch tàu HQ-571 (%s): Chuyến chiều cập cảng lúc 15:00. Đã niêm phong thư gửi về đất liền!" % clock
	else:
		ferry_line = "Lịch tàu HQ-571 (%s): Chuyến kế tiếp cập cảng lúc 08:30 sáng mai. Đã gửi thư tại Bưu cục Trường Sa!" % clock

	var c295_phase := "Đậu Sân Đỗ S1"
	var rwy_str := "TRỐNG"
	if _atc_ref != null and is_instance_valid(_atc_ref):
		if _atc_ref.has_method("get_fleet_count") and _atc_ref.has_method("get_fleet_record_at"):
			var cnt := int(_atc_ref.call("get_fleet_count"))
			for i in range(cnt):
				var rec_v: Variant = _atc_ref.call("get_fleet_record_at", i)
				if rec_v is Dictionary and str((rec_v as Dictionary).get("id", "")) == "c295m":
					c295_phase = str((rec_v as Dictionary).get("phase_vi", c295_phase))
					break
		if _atc_ref.has_method("get_runway_status_vi"):
			rwy_str = str(_atc_ref.call("get_runway_status_vi"))
	return "%s | C-295M 8901: %s (ĐB 09/27: %s)" % [ferry_line, c295_phase, rwy_str]


# ==============================================================================
# VARIANT ORCHESTRATION & CLEAN TEARDOWN (ZERO LightmapGI!)
# ==============================================================================
func _normalize_variant_id(raw_id: String) -> String:
	var lower := raw_id.strip_edges().to_lower()
	if VALID_VARIANTS.has(lower):
		return lower
	return DEFAULT_VARIANT


func _clear_previous_room() -> void:
	_release_owned_resources()
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()
	_steam_puffs.clear()
	_local_mats.clear()
	_globe_rotor = null
	_last_medevac_stage_prompt = -1
	if _sar_patient_actor != null and is_instance_valid(_sar_patient_actor):
		_sar_patient_actor._rig.clear()
	_sar_patient_actor = null
	_sar_patient_root = null
	_sar_patient_rig.clear()
	_sar_iv_drop = null
	_sar_visit_anchor = null
	_sar_visit_entry.clear()
	_sar_patient_active = false
	_sar_patient_info.clear()
	_sar_patient_visited_local = false
	_sar_patient_last_key = ""
	_sar_patient_last_rem_sec = -1.0
	_sar_patient_applied_seed = -1
	_sar_patient_poll_accum = 0.0
	_sar_patient_pose_accum = 0.0
	_sar_handshake_was_playing = false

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

	_building_name = String(VALID_VARIANTS.get(_building_id, VALID_VARIANTS[DEFAULT_VARIANT]))

	match _building_id:
		"medical_clinic":
			_build_medical_clinic()
		"school":
			_build_school()
		"library_hall":
			_build_library_hall()
		"mainland_terminal":
			_build_mainland_terminal()
		"town_cafe":
			_build_town_cafe()
		"seafood_house":
			_build_seafood_house()
		_:
			_build_medical_clinic()

	_built_variant_id = _building_id
	WorldBuilderUtils.batch_static_meshes(_room_root, 0.0)
	_resolve_world_service_refs()
	if _building_id == "medical_clinic":
		_sync_sar_patient_state(true)
	if is_inside_tree():
		_update_medevac_prompt(true)
		_refresh_all_viewports(true)


func _build_ferry_led_board_bg() -> Image:
	var img := Image.create(FERRY_LED_W, FERRY_LED_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.03, 0.05, 0.09, 1.0))
	img.fill_rect(Rect2i(0, 0, FERRY_LED_W, 40), Color(0.07, 0.18, 0.38, 1.0))
	img.fill_rect(Rect2i(0, 40, FERRY_LED_W, 3), Color(0.98, 0.78, 0.18, 1.0))
	_draw_text_5x7(img, "CẢNG ĐẤT LIỀN · HQ-571 & C-295M", 12, 16, 1, Color(1.0, 0.92, 0.35, 1.0))

	# Column headers
	var hdr_col := Color(0.68, 0.80, 0.94, 1.0)
	_draw_text_5x7(img, "CHUYẾN / TÀU BAY", 14, 50, 1, hdr_col)
	_draw_text_5x7(img, "LỊCH / TỐC ĐỘ", 146, 50, 1, hdr_col)
	_draw_text_5x7(img, "TUYẾN / VỊ TRÍ", 254, 50, 1, hdr_col)
	_draw_text_5x7(img, "TRẠNG THÁI", 364, 50, 1, hdr_col)
	img.fill_rect(Rect2i(12, 62, FERRY_LED_W - 24, 2), Color(0.22, 0.36, 0.52, 1.0))

	# Row 1 & Row 2 static cards
	img.fill_rect(Rect2i(12, 68, FERRY_LED_W - 24, 34), Color(0.06, 0.10, 0.16, 1.0))
	_draw_text_5x7(img, "HQ-571A", 20, 82, 1, Color(1.0, 0.94, 0.62, 1.0))
	_draw_text_5x7(img, "08:30 - 11:30", 146, 82, 1, Color(0.95, 0.98, 1.0, 1.0))
	_draw_text_5x7(img, "CAM RANH", 254, 82, 1, Color(0.78, 0.92, 1.0, 1.0))

	img.fill_rect(Rect2i(12, 108, FERRY_LED_W - 24, 34), Color(0.06, 0.10, 0.16, 1.0))
	_draw_text_5x7(img, "HQ-571B", 20, 122, 1, Color(1.0, 0.94, 0.62, 1.0))
	_draw_text_5x7(img, "15:00 - 18:00", 146, 122, 1, Color(0.95, 0.98, 1.0, 1.0))
	_draw_text_5x7(img, "ĐẤT LIỀN", 254, 122, 1, Color(0.78, 0.92, 1.0, 1.0))

	# Row 4 runway strip backdrop + footer backdrop
	img.fill_rect(Rect2i(12, 188, FERRY_LED_W - 24, 26), Color(0.04, 0.09, 0.15, 1.0))
	img.fill_rect(Rect2i(0, FERRY_LED_H - 34, FERRY_LED_W, 34), Color(0.08, 0.14, 0.24, 1.0))
	return img


func _get_atc_wind_dir() -> int:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_wind_dir_deg"):
		return int(_atc_ref.call("get_wind_dir_deg"))
	if _game_state != null and is_instance_valid(_game_state):
		var wd_v: Variant = _game_state.get("wind_from_deg")
		if wd_v is float or wd_v is int:
			return int(roundf(fposmod(float(wd_v), 360.0)))
	return 45


func _get_atc_wind_kmh() -> int:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_wind_kmh"):
		return maxi(0, roundi(float(_atc_ref.call("get_wind_kmh"))))
	if _game_state != null and is_instance_valid(_game_state):
		var wk_v: Variant = _game_state.get("wind_speed_kmh")
		if wk_v is float or wk_v is int:
			return maxi(0, roundi(float(wk_v)))
	return 24


func _render_ferry_led_live() -> void:
	if _ferry_led_tex == null or _ferry_led_img == null or _ferry_led_bg == null:
		return
	_resolve_world_service_refs()
	_ferry_led_img.copy_from(_ferry_led_bg)

	var blink_on := (int(floor(_anim_time * 2.0)) % 2 == 0)
	var clock_str := "06:45"
	var weather_vi := "Biển lặng"
	var time_hours := 6.75
	if _game_state != null and is_instance_valid(_game_state):
		time_hours = float(_game_state.time_of_day)
		clock_str = String(_game_state.get_time_string())
		weather_vi = String(_game_state.get_weather_label_vi())

	var c295_schedule := "07:30 / 14:30"
	var c295_stand := "STAND-1"
	var c295_status := "SẴN SÀNG"
	var c295_phase_short := "Đậu Sân Đỗ S1"
	var c295_color_tag := "green"
	var c295_medevac := false
	var rwy_status_str := "TRỐNG"
	var airspace_mode_str := "DÂN SỰ - QS"
	var metar_wind_str := "GIÓ %03d°/%02d KM/H" % [_get_atc_wind_dir(), _get_atc_wind_kmh()]
	var rwy_busy_or_hold := false

	if _atc_ref != null and is_instance_valid(_atc_ref):
		if _atc_ref.has_method("get_fleet_count") and _atc_ref.has_method("get_fleet_record_at"):
			var fleet_cnt := int(_atc_ref.call("get_fleet_count"))
			for i in range(fleet_cnt):
				var rec_v: Variant = _atc_ref.call("get_fleet_record_at", i)
				if not (rec_v is Dictionary):
					continue
				var rec := rec_v as Dictionary
				if str(rec.get("id", "")) != "c295m":
					continue
				c295_stand = str(rec.get("stand_id", "STAND-1"))
				var spd_kmh := float(rec.get("speed_kmh", 0.0))
				if spd_kmh > 8.0:
					c295_schedule = "%d KM/H" % int(round(spd_kmh))
				else:
					c295_schedule = "07:30 / 14:30"
				var ph_vi := str(rec.get("phase_vi", "Đậu Sân Đỗ S1"))
				c295_phase_short = _shorten_c295_phase(ph_vi)
				var st_short := str(rec.get("status_short", "SẴN SÀNG"))
				if st_short == "BỐC DỠ DK1":
					st_short = "BỐC DỠ S1"
				c295_status = st_short
				c295_color_tag = str(rec.get("color_tag", "green"))
				break

		if _atc_ref.has_method("get_airspace_mode_short_vi"):
			airspace_mode_str = str(_atc_ref.call("get_airspace_mode_short_vi"))
		metar_wind_str = "GIÓ %03d°/%02d KM/H" % [_get_atc_wind_dir(), _get_atc_wind_kmh()]
		var rwy_busy := bool(_atc_ref.call("is_runway_busy")) if _atc_ref.has_method("is_runway_busy") else false
		var locked_v: Variant = _atc_ref.get("runway_locked_by")
		var locked_by := str(locked_v) if locked_v != null else ""
		rwy_busy_or_hold = rwy_busy or airspace_mode_str == "HOÃN BÃO"
		if airspace_mode_str == "HOÃN BÃO":
			rwy_status_str = "HOÃN BÃO"
			if c295_stand == "STAND-1":
				c295_status = "HOÃN BÃO"
				c295_color_tag = "amber"
		elif rwy_busy and not locked_by.is_empty():
			rwy_status_str = "BẬN: " + (locked_by.substr(0, 12) if locked_by.length() > 12 else locked_by)
		else:
			rwy_status_str = "TRỐNG"

	if _c295_ref != null and is_instance_valid(_c295_ref):
		if _c295_ref.has_method("is_medevac_mission") and bool(_c295_ref.call("is_medevac_mission")):
			c295_medevac = true
			c295_status = "MEDEVAC KHẨN" if blink_on else "CẤP CỨU BAY"
			c295_color_tag = "red"
		elif _atc_ref == null and _c295_ref.has_method("get_flight_phase"):
			var ph_fb := str(_c295_ref.call("get_flight_phase"))
			c295_phase_short = _shorten_c295_phase(ph_fb)

	# Header live clock (scale 2)
	_draw_text_5x7(_ferry_led_img, clock_str, FERRY_LED_W - 72, 13, 2, Color(0.32, 1.0, 0.62, 1.0))

	# HQ-571 AM / PM status
	var am_status := "CHỜ CẬP BẾN"
	var am_col := Color(0.55, 0.85, 1.0, 1.0)
	if time_hours >= 7.833 and time_hours < 8.50:
		am_status = "ĐANG VÀO CẢNG" if blink_on else "TIẾP CẬN CẦU"
		am_col = Color(1.0, 0.84, 0.22, 1.0)
	elif time_hours >= 8.50 and time_hours <= 11.50:
		am_status = "ĐÃ CẬP CẦU CẢNG"
		am_col = Color(0.22, 1.0, 0.48, 1.0)
	elif time_hours > 11.50 and time_hours <= 12.25:
		am_status = "ĐANG RỜI CẢNG"
		am_col = Color(1.0, 0.54, 0.24, 1.0)
	elif time_hours > 12.25:
		am_status = "ĐÃ HOÀN THÀNH"
		am_col = Color(0.56, 0.64, 0.72, 1.0)
	_draw_text_5x7(_ferry_led_img, am_status, 364, 82, 1, am_col)

	var pm_status := "CHỜ CẬP BẾN"
	var pm_col := Color(0.55, 0.85, 1.0, 1.0)
	if time_hours >= 14.333 and time_hours < 15.00:
		pm_status = "ĐANG VÀO CẢNG" if blink_on else "TIẾP CẬN CẦU"
		pm_col = Color(1.0, 0.84, 0.22, 1.0)
	elif time_hours >= 15.00 and time_hours <= 18.00:
		pm_status = "ĐÃ CẬP CẦU CẢNG"
		pm_col = Color(0.22, 1.0, 0.48, 1.0)
	elif time_hours > 18.00 and time_hours <= 18.75:
		pm_status = "ĐANG RỜI CẢNG"
		pm_col = Color(1.0, 0.54, 0.24, 1.0)
	elif time_hours > 18.75:
		pm_status = "ĐÃ HOÀN THÀNH"
		pm_col = Color(0.56, 0.64, 0.72, 1.0)
	_draw_text_5x7(_ferry_led_img, pm_status, 364, 122, 1, pm_col)

	# Row 3: Live C-295M 8901 Airlift & MEDEVAC Flight
	var c295_col := Color(0.26, 1.0, 0.54, 1.0)
	if c295_color_tag == "red":
		c295_col = Color(1.0, 0.34, 0.28, 1.0) if blink_on else Color(1.0, 0.78, 0.26, 1.0)
	elif c295_color_tag == "amber":
		c295_col = Color(1.0, 0.84, 0.24, 1.0)
	elif c295_color_tag == "cyan":
		c295_col = Color(0.36, 0.94, 1.0, 1.0)
	var row3_bg := Color(0.18, 0.06, 0.08, 1.0) if c295_medevac else Color(0.05, 0.13, 0.21, 1.0)
	var row3_accent := Color(1.0, 0.32, 0.26, 1.0) if c295_medevac else Color(0.32, 0.90, 1.0, 1.0)
	_ferry_led_img.fill_rect(Rect2i(12, 148, FERRY_LED_W - 24, 34), row3_bg)
	_ferry_led_img.fill_rect(Rect2i(12, 148, 4, 34), row3_accent)
	_draw_text_5x7(_ferry_led_img, "C-295M 8901", 22, 162, 1, Color(1.0, 0.86, 0.44, 1.0) if c295_medevac else Color(0.42, 0.94, 1.0, 1.0))
	_draw_text_5x7(_ferry_led_img, c295_schedule.left(15), 146, 162, 1, Color(0.95, 0.98, 1.0, 1.0))
	_draw_text_5x7(_ferry_led_img, c295_stand.left(14), 254, 162, 1, Color(0.78, 0.94, 1.0, 1.0))
	_draw_text_5x7(_ferry_led_img, c295_status.left(20), 364, 162, 1, c295_col)

	# Row 4: Runway 09/27 & METAR Strip
	var rwy_dot_col := Color(1.0, 0.68, 0.20, 1.0) if rwy_busy_or_hold else Color(0.24, 0.98, 0.52, 1.0)
	if airspace_mode_str == "HOÃN BÃO":
		rwy_dot_col = Color(1.0, 0.28, 0.24, 1.0) if blink_on else Color(0.55, 0.14, 0.12, 1.0)
	_draw_filled_circle(_ferry_led_img, 24, 201, 4, rwy_dot_col)
	var rwy_line := "SÂN BAY 09/27: %s · %s · %s" % [rwy_status_str, airspace_mode_str, metar_wind_str]
	_draw_text_5x7(_ferry_led_img, rwy_line.left(76), 34, 198, 1, Color(0.84, 0.95, 1.0, 1.0))

	# Footer status bar
	var dot_col := Color(0.24, 1.0, 0.48, 1.0) if blink_on else Color(0.12, 0.45, 0.24, 1.0)
	_draw_filled_circle(_ferry_led_img, 22, FERRY_LED_H - 17, 4, dot_col)
	var ftr_line := "BƯU CỤC ĐẤT LIỀN · %s · C-295M: %s" % [weather_vi.to_upper(), c295_phase_short.to_upper()]
	_draw_text_5x7(_ferry_led_img, ftr_line.left(76), 34, FERRY_LED_H - 20, 1, Color(0.88, 0.95, 1.0, 1.0))

	_ferry_led_tex.update(_ferry_led_img)


func _shorten_c295_phase(raw_phase: String) -> String:
	var p := raw_phase.strip_edges()
	var paren_idx := p.find(" (")
	if paren_idx > 0:
		p = p.substr(0, paren_idx)
	if p.length() > 28:
		p = p.substr(0, 28)
	return p if not p.is_empty() else "Đậu Sân Đỗ S1"


func _refresh_all_viewports(_force_now: bool) -> void:
	if _ecg_tex != null and _ecg_img != null and _ecg_bg != null:
		_render_ecg_live()
	if _ferry_led_tex != null and _ferry_led_img != null and _ferry_led_bg != null:
		_render_ferry_led_live()


# ==============================================================================
# VARIANT 1: TRAM Y TE QUAN DAN Y ("medical_clinic", 16m x 12m x 3.8m)
# 5 Lively Clinical Zones + Live 512x320 CPU ECG (0 SubViewport) + ~20 DC Batched
# ==============================================================================
func _build_medical_clinic() -> void:
	var w := 16.0
	var d := 12.0
	var h := 3.8
	var hw := w * 0.5
	var hd := d * 0.5

	var mc_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.76, 0.87, 0.90),
		Color(0.95, 0.98, 0.99),
		0.64,
		0.24,
		0.05
	)
	if mc_env != null and mc_env.environment != null:
		mc_env.environment.ambient_light_energy = 0.64
		mc_env.environment.ambient_light_color = Color(0.95, 0.98, 0.99)

	# Tight 12-material PBR palette (all props cast_shadow=false with shadowless fill -> ~20 DC total after batching!)
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.98, 0.98), Vector3(0.62, 0.62, 0.62), 0.36, 0.28)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.94, 0.97, 0.97), Vector3(0.36, 0.36, 0.36), 0.18, 0.88)
	var m_dado := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.62, 0.84, 0.82), Vector3(0.85, 0.85, 0.85), 0.32, 0.34)
	var m_cabinet := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.93, 0.96, 0.97), Vector3(0.55, 0.55, 0.55), 0.14, 0.40)
	var m_oak := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.78, 0.60, 0.42), Vector3(0.55, 0.55, 0.55), 0.40, 0.56)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_dark := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.18, 0.22, 0.26), Vector3(0.60, 0.60, 0.60), 0.24, 0.44, 0.22)
	var m_blanket := InteriorVisualUtils.make_fabric_mat(Color(0.30, 0.66, 0.84), 0.86)
	var m_curtain := _transparent_mat("mc_curtain_green", Color(0.60, 0.88, 0.74, 0.84), 0.88)
	var m_glass := _transparent_mat("mc_glass", Color(0.80, 0.94, 0.98, 0.34), 0.10)
	var m_red := _gloss_mat("mc_red", Color(0.84, 0.14, 0.14), 0.40, 0.0)
	var m_teal := _gloss_mat("mc_teal", Color(0.14, 0.58, 0.56), 0.36, 0.12)
	var m_led := InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.99, 1.0), Color(0.92, 0.98, 1.0), 2.1)
	var m_sheet := InteriorVisualUtils.make_fabric_mat(Color(0.97, 0.99, 1.0), 0.86)

	# 1. Sealed Clinical Room Shell (16m x 12m x 3.8m) + Mint Tile Dado + North Red Cross & Signboard
	_build_room_shell(w, d, h, m_floor, m_wall, m_wall, m_steel)
	_add_box(Vector3(0.0, 0.58, -hd + 0.025), Vector3(w - 0.1, 1.16, 0.05), m_dado, false, false)
	_add_box(Vector3(-hw + 0.025, 0.58, 0.0), Vector3(0.05, 1.16, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.025, 0.58, 0.0), Vector3(0.05, 1.16, d - 0.1), m_dado, false, false)
	# Crisp Red Medical Cross + Clinic Header Sign on North Wall Center (clear central corridor sightline!)
	_add_box(Vector3(0.0, 2.02, -hd + 0.05), Vector3(0.82, 0.26, 0.04), m_red, false, false)
	_add_box(Vector3(0.0, 2.02, -hd + 0.05), Vector3(0.26, 0.82, 0.04), m_red, false, false)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 3.06, -hd + 0.03), 0.0, Vector2(2.80, 0.70),
		"signs/sign_medical_clinic.png", m_steel, 0.06
	)
	# Subtle teal floor corridor guide strips framing wide central boulevard (X in [-1.5..+1.5])
	_add_box(Vector3(-1.45, 0.006, 0.10), Vector3(0.10, 0.012, 10.6), m_teal, false, false)
	_add_box(Vector3( 1.45, 0.006, 0.10), Vector3(0.10, 0.012, 10.6), m_teal, false, false)

	# 2 Wide Coastal Scenic Windows (West Exam/Lobby + East Inpatient Ward, no extra sunbeam DC bloat)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.15, 0.20), PI * 0.5, 2.60, 1.36,
		Color(0.82, 0.93, 0.90), 0, false, false, true, m_steel
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, -1.45), -PI * 0.5, 3.10, 1.36,
		Color(0.84, 0.94, 0.92), 1, false, false, true, m_steel
	)

	# Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight down central corridor!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.95))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.85, 2.30, m_cabinet, m_steel)

	# ==========================================================================
	# ZONE 1: RECEPTION & WAITING LOBBY (SW: triage_desk, wait_chair_1..3)
	# ==========================================================================
	var rec_pos := Vector3(-4.15, 0.0, 2.75)
	_add_box(rec_pos + Vector3(0.0, 0.52, 0.0), Vector3(2.85, 1.04, 0.72), m_cabinet, true, false)
	_add_box(rec_pos + Vector3(0.0, 1.06, 0.0), Vector3(2.96, 0.06, 0.84), m_oak, false, false)
	_add_box(rec_pos + Vector3(-1.38, 0.52, -0.62), Vector3(0.24, 1.04, 0.92), m_cabinet, true, false)
	# Front triage red-cross badge, intake monitor, clipboard & sanitizer on reception desk
	_add_box(rec_pos + Vector3(0.0, 0.62, 0.375), Vector3(0.26, 0.08, 0.02), m_red, false, false)
	_add_box(rec_pos + Vector3(0.0, 0.62, 0.375), Vector3(0.08, 0.26, 0.02), m_red, false, false)
	_add_box(rec_pos + Vector3(-0.75, 1.28, -0.06), Vector3(0.46, 0.30, 0.04), m_dark, false, false)
	_add_box(rec_pos + Vector3(-0.75, 1.12, -0.06), Vector3(0.08, 0.08, 0.08), m_steel, false, false)
	_add_box(rec_pos + Vector3( 0.25, 1.11,  0.04), Vector3(0.36, 0.025, 0.26), m_sheet, false, false)
	_add_cylinder(rec_pos + Vector3(0.95, 1.17, 0.04), 0.035, 0.042, 0.16, m_glass, false, false)
	_build_chair(rec_pos + Vector3(0.0, 0.0, -0.70), PI, m_steel, m_blanket, false)
	_register_activity_slot("triage_desk", "sit_chair", rec_pos + Vector3(0.0, 0.0, -0.70), PI, 0.47)

	# Waiting Lobby Seating Row (3 waiting chairs + magazine side table)
	var wait_xs: Array[float] = [-6.10, -4.85, -3.60]
	for wi in range(wait_xs.size()):
		var wx: float = wait_xs[wi]
		_build_chair(Vector3(wx, 0.0, 4.95), 0.0, m_steel, m_blanket, false)
		_register_activity_slot("wait_chair_%d" % (wi + 1), "sit_chair", Vector3(wx, 0.0, 4.95), 0.0, 0.47)
	# Compact waiting coffee/magazine table & patient health board
	_add_box(Vector3(-7.05, 0.44, 4.95), Vector3(0.62, 0.05, 0.62), m_oak, true, false)
	for lx: float in [-0.24, 0.24]:
		for lz: float in [-0.24, 0.24]:
			_add_box(Vector3(-7.05 + lx, 0.22, 4.95 + lz), Vector3(0.04, 0.44, 0.04), m_steel, false, false)
	_add_box(Vector3(-7.05, 0.48, 4.92), Vector3(0.28, 0.025, 0.22), m_sheet, false, false)
	_add_box(Vector3(-7.00, 0.505, 4.98), Vector3(0.24, 0.02, 0.18), m_teal, false, false)

	# ==========================================================================
	# ZONE 2: PHARMACY COUNTER & VACCINE REFRIGERATOR (NW: pharmacy, cabinet_check)
	# ==========================================================================
	_add_box(Vector3(-5.05, 0.50, -3.15), Vector3(3.80, 1.00, 0.72), m_cabinet, true, false)
	_add_box(Vector3(-5.05, 1.02, -3.15), Vector3(3.92, 0.05, 0.82), m_dado, false, false)
	# First-aid box, prescription clipboard & dispensing bottles on pharmacy counter
	_add_box(Vector3(-5.70, 1.14, -3.05), Vector3(0.46, 0.18, 0.24), m_cabinet, false, false)
	_add_box(Vector3(-5.70, 1.14, -2.92), Vector3(0.14, 0.04, 0.01), m_red, false, false)
	_add_box(Vector3(-5.70, 1.14, -2.92), Vector3(0.04, 0.14, 0.01), m_red, false, false)
	_add_box(Vector3(-4.30, 1.07, -3.06), Vector3(0.32, 0.02, 0.24), m_oak, false, false)
	_add_cylinder(Vector3(-3.75, 1.13, -3.05), 0.035, 0.042, 0.16, m_glass, false, false)

	# Tall Glass-Front Aluminum Pharmacy Cabinet along NW North wall
	var cab_x := -5.45
	var cab_z := -hd + 0.34
	_add_box(Vector3(cab_x, 0.32, cab_z), Vector3(3.75, 0.64, 0.50), m_cabinet, true, false)
	_add_box(Vector3(cab_x, 1.54, cab_z - 0.22), Vector3(3.75, 1.84, 0.06), m_cabinet, true, false)
	_add_box(Vector3(cab_x - 1.84, 1.54, cab_z), Vector3(0.07, 1.84, 0.50), m_steel, false, false)
	_add_box(Vector3(cab_x + 1.84, 1.54, cab_z), Vector3(0.07, 1.84, 0.50), m_steel, false, false)
	_add_box(Vector3(cab_x, 2.48, cab_z), Vector3(3.80, 0.08, 0.54), m_steel, false, false)
	for sy: float in [0.96, 1.38, 1.80, 2.22]:
		_add_box(Vector3(cab_x, sy - 0.14, cab_z), Vector3(3.64, 0.03, 0.44), m_steel, false, false)
	_add_box(Vector3(cab_x, 2.41, cab_z + 0.08), Vector3(3.48, 0.025, 0.06), m_led, false, false)
	_add_box(Vector3(cab_x, 1.56, cab_z + 0.24), Vector3(3.64, 1.80, 0.02), m_glass, false, false)
	_add_box(Vector3(cab_x, 1.56, cab_z + 0.25), Vector3(0.04, 1.80, 0.03), m_steel, false, false)

	# Medical Vaccine Refrigerator (2C-8C cold-chain storage) right beside Pharmacy Cabinet!
	_build_vaccine_fridge(Vector3(-2.65, 0.0, -hd + 0.44), m_cabinet, m_teal, m_steel, m_glass, m_led, m_red)

	# MultiMesh #1: Medicine Boxes + MultiMesh #2: Medicine & Vaccine Bottles (100+ items in 2 draw calls!)
	var box_xforms: Array[Transform3D] = []
	var box_cols := PackedColorArray()
	var bot_xforms: Array[Transform3D] = []
	var bot_cols := PackedColorArray()
	var med_palette: Array[Color] = [
		Color(0.20, 0.58, 0.88), Color(0.90, 0.26, 0.24), Color(0.22, 0.72, 0.46),
		Color(0.96, 0.76, 0.20), Color(0.95, 0.96, 0.98), Color(0.62, 0.36, 0.78),
		Color(0.94, 0.52, 0.22),
	]
	for si in range(4):
		var shelf_y := 0.835 + float(si) * 0.42
		for mi in range(12):
			var mx := cab_x - 1.64 + float(mi) * 0.295
			var col: Color = med_palette[(si * 5 + mi * 3) % med_palette.size()]
			if (si + mi) % 2 == 0:
				var bh := 0.13 + float((mi + si) % 3) * 0.035
				var bw := 0.14 + float(mi % 2) * 0.04
				box_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(bw, bh, 0.14)), Vector3(mx, shelf_y + bh * 0.5, cab_z + 0.02)))
				box_cols.append(col)
			else:
				var th := 0.14 + float(mi % 3) * 0.028
				var br := 0.038 + float(si % 2) * 0.008
				bot_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(br * 2.0, th, br * 2.0)), Vector3(mx, shelf_y + th * 0.5, cab_z + 0.02)))
				bot_cols.append(col)
				bot_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(br * 1.9, th * 0.92, br * 1.9)), Vector3(mx + 0.05, shelf_y + th * 0.46, cab_z - 0.10)))
				bot_cols.append(med_palette[(si * 3 + mi + 2) % med_palette.size()])
	# Add chilled vaccine vials inside the Vaccine Refrigerator shelves (0 extra DCs!)
	for vsi in range(3):
		var vy := 0.92 + float(vsi) * 0.34
		for vi in range(5):
			var vx := -2.65 - 0.24 + float(vi) * 0.12
			bot_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.055, 0.11, 0.055)), Vector3(vx, vy + 0.055, -hd + 0.52)))
			bot_cols.append(Color(0.30, 0.82, 0.96) if vi % 2 == 0 else Color(0.96, 0.98, 1.0))
	_create_colored_box_multimesh("PharmacyMedBoxesMM", box_xforms, box_cols, 0.48)
	_create_colored_cyl_multimesh("PharmacyMedBottlesMM", bot_xforms, bot_cols, 0.24)
	_register_activity_slot("pharmacy", "pharmacy", Vector3(-5.10, 0.0, -4.45), PI)
	_register_activity_slot("cabinet_check", "pharmacy", Vector3(-2.65, 0.0, -4.45), 0.0)

	# ==========================================================================
	# ZONE 3: EXAMINATION ROOM — PORTABLE ULTRASOUND + EXAM TABLE + DOCTOR DESK
	# (doctor_desk, ultrasound_op, exam_patient)
	# ==========================================================================
	# Clean clinical half-height frosted partition framing the Examination Room (wide 2.2m open corridor entry!)
	_add_box(Vector3(-5.95, 0.60, -2.18), Vector3(3.85, 1.20, 0.10), m_cabinet, true, false)
	_add_box(Vector3(-5.95, 1.56, -2.18), Vector3(3.80, 0.72, 0.03), m_glass, false, false)
	_add_box(Vector3(-5.95, 1.94, -2.18), Vector3(3.88, 0.05, 0.08), m_steel, false, false)

	# Doctor's Consultation Desk ("medical_checkup")
	var doc_pos := Vector3(-6.15, 0.0, -0.82)
	_add_box(doc_pos + Vector3(0.0, 0.74, 0.0), Vector3(1.88, 0.07, 0.88), m_oak, true, false)
	_add_box(doc_pos + Vector3(-0.74, 0.37, 0.0), Vector3(0.32, 0.74, 0.80), m_cabinet, true, false)
	_add_box(doc_pos + Vector3( 0.74, 0.37, 0.0), Vector3(0.32, 0.74, 0.80), m_cabinet, true, false)
	_add_box(doc_pos + Vector3(0.38, 0.80, -0.12), Vector3(0.38, 0.03, 0.26), m_sheet, false, false)
	_add_box(doc_pos + Vector3(-0.40, 0.94, -0.20), Vector3(0.44, 0.28, 0.04), m_dark, false, false)
	_add_box(doc_pos + Vector3(-0.40, 0.79, -0.20), Vector3(0.10, 0.08, 0.08), m_steel, false, false)
	_add_cylinder(doc_pos + Vector3(0.10, 0.795, 0.18), 0.10, 0.085, 0.035, m_steel, false, false)
	# Sculpted Stethoscope on Doctor's desk
	_add_cylinder(doc_pos + Vector3(0.08, 0.818, 0.18), 0.028, 0.028, 0.015, m_steel, false, false)
	_add_box(doc_pos + Vector3(0.18, 0.785, 0.24), Vector3(0.20, 0.012, 0.018), m_dark, false, false)
	_add_box(doc_pos + Vector3(0.28, 0.785, 0.16), Vector3(0.018, 0.012, 0.18), m_dark, false, false)
	_build_chair(doc_pos + Vector3(0.0, 0.0, 0.85), 0.0, m_steel, m_blanket, false)
	_build_stool(doc_pos + Vector3(0.0, 0.0, -0.78), m_steel, m_blanket, false)

	_register_interactable(
		"medical_checkup",
		"[E] Khám Sức Khỏe Quân Dân Y (Hồi 100% Thể lực)",
		doc_pos + Vector3(0.45, 0.95, 0.15),
		3.0
	)
	_register_activity_slot("doctor_desk", "read_book", doc_pos + Vector3(0.0, 0.0, 0.85), 0.0, 0.47)

	# Clinical Exam Table (mattress top strictly Y = 0.60, East pillow +X -> rot_y = +PI*0.5)
	_build_exam_table(Vector3(-3.35, 0.0, 0.55), m_steel, m_blanket, m_sheet)
	_register_activity_slot("exam_patient", "bed_rest", Vector3(-3.45, 0.60, 0.55), PI * 0.5)

	# Portable Ultrasound Machine on wheeled cart directly North of Exam Table (0 SubViewport, CPU 256x192 screen!)
	_build_ultrasound_machine(Vector3(-3.35, 0.0, -1.25), m_cabinet, m_dark, m_steel, m_teal, m_led)
	_register_activity_slot("ultrasound_op", "examine_med", Vector3(-3.15, 0.0, -0.55), 0.0)
	_register_interactable(
		"ultrasound_exam",
		"[E] Kiểm Tra Máy Siêu Âm Di Động 3.5 MHz & Bàn Khám",
		Vector3(-3.35, 1.02, -1.05),
		2.6
	)

	# ==========================================================================
	# ZONE 4: 3-BED INPATIENT WARD + 3 IV STANDS + LIVE 512x320 CPU ECG + CRASH CART/O2
	# (ward_bed_1..3 @ Y=0.60, ward_check_1, ward_check_2, iv_check, medevac_air_transfer)
	# ==========================================================================
	var ward_zs: Array[float] = [-4.15, -1.45, 1.25]
	for bi in range(ward_zs.size()):
		var bz: float = ward_zs[bi]
		_build_hospital_bed(Vector3(6.15, 0.0, bz), m_steel, m_sheet, m_blanket, false)
		_build_iv_drip_stand(Vector3(7.24, 0.0, bz - 0.78), m_steel, m_glass, false)
		_register_activity_slot("ward_bed_%d" % (bi + 1), "bed_rest", Vector3(6.05, 0.60, bz), PI * 0.5)

	# V11.0.0: Dynamic Rescued Fisherman SAR Patient resting on Bed 1 (shown only while active in IslandLifeEvents!)
	_build_sar_patient_bed1(m_blanket, m_glass)

	# Overhead stainless privacy curtain tracks & pleated light-green curtains separating the 3 beds (non-colliding!)
	for cz: float in [-2.80, -0.10]:
		_add_box(Vector3(6.15, 2.90, cz), Vector3(3.30, 0.05, 0.05), m_steel, false, false)
		for px: float in [-1.35, -0.90, -0.45, 0.0, 0.45, 0.90, 1.35]:
			_add_cylinder(Vector3(6.15 + px, 1.76, cz + (0.04 if absf(px) > 0.5 else -0.02)), 0.22, 0.24, 2.24, m_curtain, false, false)

	# Rolling Clinical Cart with PURE CPU 512x320 Live ECG Monitor (0 SubViewport!) + MEDEVAC Hotline
	var ecg_stand := Node3D.new()
	ecg_stand.name = "ECGMonitorStand"
	ecg_stand.position = Vector3(3.25, 0.0, -2.75)
	ecg_stand.rotation.y = -0.58
	_room_root.add_child(ecg_stand)
	_add_box_to(ecg_stand, Vector3(0.0, 0.56, 0.0), Vector3(0.58, 1.12, 0.44), m_cabinet, true, false)
	_add_box_to(ecg_stand, Vector3(0.0, 1.38, 0.0), Vector3(0.80, 0.54, 0.16), m_dark, false, false)
	# MEDEVAC red-cross clipboard & VHF aviation hotline handset on cart shelf
	_add_box_to(ecg_stand, Vector3(-0.14, 1.135, 0.16), Vector3(0.24, 0.025, 0.16), m_red, false, false)
	_add_box_to(ecg_stand, Vector3(-0.14, 1.150, 0.16), Vector3(0.10, 0.008, 0.03), m_cabinet, false, false)
	_add_box_to(ecg_stand, Vector3(-0.14, 1.150, 0.16), Vector3(0.03, 0.008, 0.10), m_cabinet, false, false)
	_add_box_to(ecg_stand, Vector3( 0.18, 1.160, 0.15), Vector3(0.10, 0.075, 0.09), m_dark, false, false)
	_add_cylinder_to(ecg_stand, Vector3(0.20, 1.245, 0.14), 0.008, 0.008, 0.14, m_steel, false, false)
	_build_cpu_ecg_screen(ecg_stand, Vector2(0.72, 0.46), Vector3(0.0, 1.38, 0.09))

	_register_interactable(
		"medevac_air_transfer",
		"[E] Xác Nhận Chuyển Tuyến Cấp Cứu Đường Không MEDEVAC -> C-295M",
		Vector3(3.25, 1.10, -2.75),
		3.2
	)
	_update_medevac_prompt(true)

	# Emergency Crash Cart + Defibrillator + Twin Teal Medical Oxygen Tanks
	_build_crash_cart_and_o2(Vector3(3.30, 0.0, 0.15), m_red, m_cabinet, m_steel, m_dark, m_teal, m_led)

	# Ward nursing/rounds activity slots
	_register_activity_slot("ward_check_1", "examine_med", Vector3(4.35, 0.0, -4.15), -PI * 0.5)
	_register_activity_slot("ward_check_2", "examine_med", Vector3(4.35, 0.0, -1.45), -PI * 0.5)
	_register_activity_slot("iv_check", "examine_med", Vector3(4.50, 0.0, 1.25), -PI * 0.5)
	_build_duty_roster_board(Vector3(3.65, 2.15, -hd + 0.05), 0.0, 1.85, 1.08, m_steel, m_cabinet, m_teal, m_red)

	# ==========================================================================
	# ZONE 5: MEDEVAC STRETCHER BAY (SE: stretcher_prep)
	# ==========================================================================
	# High-visibility clinical transfer bay border right beside South Exit Door for rapid C-295M rollout!
	_add_box(Vector3(5.25, 0.006, 3.05), Vector3(4.30, 0.012, 0.09), m_red, false, false)
	_add_box(Vector3(5.25, 0.006, 5.55), Vector3(4.30, 0.012, 0.09), m_red, false, false)
	_add_box(Vector3(3.15, 0.006, 4.30), Vector3(0.09, 0.012, 2.58), m_red, false, false)
	_add_box(Vector3(7.35, 0.006, 4.30), Vector3(0.09, 0.012, 2.58), m_red, false, false)
	_build_medevac_stretcher(Vector3(5.25, 0.0, 4.35), m_steel, m_red, m_blanket, m_dark, m_teal)
	# Wall-mounted Emergency Trauma Supply Box on SE East wall
	_add_box(Vector3(hw - 0.16, 1.55, 4.35), Vector3(0.24, 0.72, 0.96), m_cabinet, false, false)
	_add_box(Vector3(hw - 0.29, 1.55, 4.35), Vector3(0.02, 0.24, 0.08), m_red, false, false)
	_add_box(Vector3(hw - 0.29, 1.55, 4.35), Vector3(0.02, 0.08, 0.24), m_red, false, false)
	_register_activity_slot("stretcher_prep", "examine_med", Vector3(5.25, 0.0, 3.25), PI)

	# 2 Shared-material Tropical Potted Plants (only 2 DCs total across room!)
	_build_shared_potted_plant(Vector3(-2.15, 0.0, 5.15), 0.92, m_oak)
	_build_shared_potted_plant(Vector3( 2.15, 0.0, 5.15), 0.92, m_oak)

	# 2 Merged-Blade Ceiling Fans (strictly 1 DC each, no_batch=true on rotor!) + Clean Clinical LED Panels + Shadowless Daylight Fill
	_ceiling_fans.append(_build_batched_ceiling_fan(Vector3(-4.10, h, -0.35), m_cabinet, m_steel))
	_ceiling_fans.append(_build_batched_ceiling_fan(Vector3( 4.10, h, -0.35), m_cabinet, m_steel))
	for lx: float in [-4.2, 0.0, 4.2]:
		_add_box(Vector3(lx, h - 0.04, -3.15), Vector3(1.25, 0.05, 0.32), m_led, false, false)
		_add_box(Vector3(lx, h - 0.04,  2.85), Vector3(1.25, 0.05, 0.32), m_led, false, false)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-4.2, h - 0.48, -0.75), Color(0.96, 0.99, 1.0), 1.24, 16.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 4.2, h - 0.48, -0.75), Color(0.96, 0.99, 1.0), 1.24, 16.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.35,  3.10), Color(0.95, 0.98, 1.0), 0.68, 15.0, 1.05)


# ==============================================================================
# VARIANT 2: TRUONG TIEU HOC & THCS TRUONG SA ("school", 16m x 11.5m x 3.8m)
# West Wing: Khoi Tieu Hoc (8 seats, Co Thu) | East Wing: Khoi THCS (6 seats, Thay Quan)
# ==============================================================================
func _build_school() -> void:
	var w := 16.0
	var d := 11.5
	var h := 3.8
	var hw := w * 0.5
	var hd := d * 0.5

	var sc_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.78, 0.88, 0.95),
		Color(0.98, 0.97, 0.92),
		0.64,
		0.26,
		0.05
	)
	if sc_env != null and sc_env.environment != null:
		sc_env.environment.ambient_light_energy = 0.64
		sc_env.environment.ambient_light_color = Color(0.98, 0.97, 0.92)

	# Tight 11-material Classroom PBR Palette (all props cast_shadow=false -> ~18 DC after batching!)
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.92, 0.88, 0.78), Vector3(0.56, 0.56, 0.56), 0.44, 0.52)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.97, 0.94, 0.85), Vector3(0.38, 0.38, 0.38), 0.24, 0.90)
	var m_dado := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.74, 0.87, 0.94), Vector3(0.42, 0.42, 0.42), 0.20, 0.78)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.88, 0.70, 0.48), Vector3(0.55, 0.55, 0.55), 0.44, 0.58)
	var m_wood_d := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.54, 0.38), Vector3(0.55, 0.55, 0.55), 0.48, 0.56)
	var m_steel := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.36, 0.42, 0.48), Vector3(0.60, 0.60, 0.60), 0.26, 0.45, 0.35)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_paper := InteriorVisualUtils.make_fabric_mat(Color(0.96, 0.97, 0.98), 0.85)
	var m_red := _gloss_mat("sc_red", Color(0.84, 0.18, 0.18), 0.52, 0.0)
	var m_blue := _gloss_mat("sc_blue", Color(0.16, 0.48, 0.80), 0.42, 0.0)
	var m_green := _gloss_mat("sc_green", Color(0.24, 0.62, 0.28), 0.62, 0.0)
	var m_yellow := _gloss_mat("sc_yellow", Color(0.94, 0.80, 0.24), 0.54, 0.0)

	# 1. Sealed Dual-Wing Classroom Shell (16m x 11.5m x 3.8m) + Sky-Blue Dado
	_build_room_shell(w, d, h, m_floor, m_wall, m_wall, m_wood_d)
	_add_box(Vector3(0.0, 0.52, -hd + 0.022), Vector3(w - 0.1, 1.04, 0.044), m_dado, false, false)
	_add_box(Vector3(-hw + 0.022, 0.52, 0.0), Vector3(0.044, 1.04, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.022, 0.52, 0.0), Vector3(0.044, 1.04, d - 0.1), m_dado, false, false)

	# Architectural Open-Arch Center Wing Divider separating North Front Teaching Zones (leaves central corridor Z in [-2.2..+5.5] 100% unobstructed!)
	_add_box(Vector3(0.0, 1.35, -4.05), Vector3(0.18, 2.70, 3.30), m_wall, true, false, "WingFrontDivider")
	_add_box(Vector3(0.0, 0.52, -4.05), Vector3(0.22, 1.04, 3.30), m_dado, false, false)
	_add_box(Vector3(0.0, 1.90, -2.35), Vector3(0.24, 3.80, 0.24), m_wood_d, true, false)
	_add_box(Vector3(0.0, h - 0.18, 0.0), Vector3(0.24, 0.36, d - 0.1), m_wood_d, false, false)

	# Sunlit Coastal Windows (West Primary Wing + East Middle School Wing)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.02, 0.25), PI * 0.5, 2.60, 1.36,
		Color(0.84, 0.92, 0.96), 1, false, false, true, m_wood_d
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.02, 1.85), -PI * 0.5, 2.40, 1.36,
		Color(0.84, 0.92, 0.96), 0, false, false, true, m_wood_d
	)

	# Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight down central corridor!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.85))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.65, 2.25, m_wood_d, m_gold)

	# Shared Bac Ho Portrait material (1 DC for both wings!)
	var bac_ho_tex := WorldBuilderUtils.load_tex("interiors/civilian/portrait_bac_ho.png")
	var m_bac_ho := StandardMaterial3D.new()
	m_bac_ho.albedo_color = Color(0.95, 0.95, 0.95)
	m_bac_ho.albedo_texture = bac_ho_tex
	m_bac_ho.roughness = 0.42
	if bac_ho_tex != null:
		m_bac_ho.emission_enabled = true
		m_bac_ho.emission_texture = bac_ho_tex
		m_bac_ho.emission_energy_multiplier = 0.08
	_owned_materials.append(m_bac_ho)

	# ==========================================================================
	# WEST WING — KHOI TIEU HOC (PRIMARY: 4 double desks = 8 seats pri_desk_1..8, Co Thu teacher podium)
	# ==========================================================================
	# Green Chalkboard "LỚP TIỂU HỌC" (CPU ImageTexture, 0 SubViewport) + chalk tray + chalk & duster
	_add_cpu_framed_board(
		Vector3(-4.15, 1.68, -hd + 0.04),
		0.0,
		Vector2(3.30, 1.48),
		_create_chalkboard_texture("LỚP TIỂU HỌC", [
			"TUẦN 12 · TẬP ĐỌC: EM YÊU BIỂN ĐẢO QUÊ HƯƠNG",
			"TOÁN: 45 + 38 = 83    |    120 - 45 = 75",
			"CÔ GIÁO NGUYỄN MINH THƯ: GIỮ VỞ SẠCH · YÊU TRƯỜNG SA!",
		]),
		m_wood_d
	)
	_add_box(Vector3(-4.15, 0.90, -hd + 0.14), Vector3(3.40, 0.06, 0.16), m_wood, false, false)
	for cx_c: float in [-4.85, -4.68, -3.55]:
		_add_box(Vector3(cx_c, 0.945, -hd + 0.15), Vector3(0.085, 0.018, 0.018), m_paper, false, false)
	_add_box(Vector3(-3.38, 0.945, -hd + 0.15), Vector3(0.08, 0.018, 0.018), m_yellow, false, false)
	_add_box(Vector3(-5.25, 0.955, -hd + 0.15), Vector3(0.18, 0.048, 0.065), m_wood_d, false, false)

	# Portrait of Bac Ho above Primary chalkboard + "5 Dieu Bac Ho Day" on NW wall
	_add_shared_framed_panel(Vector3(-4.15, 3.06, -hd + 0.04), 0.0, Vector2(0.66, 0.82), m_bac_ho, m_gold)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(-6.85, 1.98, -hd + 0.04), 0.0, Vector2(1.26, 1.58),
		"interiors/civilian/school_5_dieu_bac_ho.png", m_gold, 0.07
	)

	# Co Thu Teacher Podium & Desk with Spinning 3D Globe ("teacher", "inspect_class")
	_add_box(Vector3(-4.20, 0.08, -4.15), Vector3(4.60, 0.16, 1.55), m_wood, true, false, "PrimaryTeacherPodium")
	var p_tdesk := Vector3(-2.70, 0.16, -3.95)
	_add_box(p_tdesk + Vector3(0.0, 0.39, 0.0), Vector3(1.42, 0.78, 0.68), m_wood_d, true, false)
	_add_box(p_tdesk + Vector3(0.0, 0.79, 0.0), Vector3(1.50, 0.05, 0.74), m_wood, false, false)
	_add_box(p_tdesk + Vector3(-0.34, 0.84, 0.04), Vector3(0.34, 0.05, 0.24), m_red, false, false)
	_add_box(p_tdesk + Vector3(-0.34, 0.87, 0.04), Vector3(0.30, 0.02, 0.20), m_paper, false, false)
	_add_cylinder(p_tdesk + Vector3(-0.02, 0.825, 0.14), 0.008, 0.006, 0.56, m_wood_d, false, false).rotation.z = PI * 0.5
	_build_chair(p_tdesk + Vector3(0.0, 0.0, -0.64), PI, m_wood_d, m_wood, false)

	# Spinning 3D Desktop Globe on Co Thu's Desk (strict no_batch on rotor!)
	var globe_base := p_tdesk + Vector3(0.42, 0.82, 0.04)
	_add_cylinder(globe_base + Vector3(0.0, 0.025, 0.0), 0.085, 0.105, 0.05, m_wood_d, false, false)
	_add_cylinder(globe_base + Vector3(0.0, 0.12, 0.0), 0.015, 0.015, 0.16, m_gold, false, false)
	_add_box(globe_base + Vector3(-0.145, 0.30, 0.0), Vector3(0.016, 0.30, 0.016), m_gold, false, false)
	var g_pivot := Node3D.new()
	g_pivot.name = "DesktopGlobeRotor"
	g_pivot.set_meta("no_batch", true)
	g_pivot.position = globe_base + Vector3(0.0, 0.30, 0.0)
	g_pivot.rotation.z = 0.38
	_room_root.add_child(g_pivot)
	var sm := SphereMesh.new()
	sm.radius = 0.14
	sm.height = 0.28
	sm.radial_segments = 14
	sm.rings = 8
	sm.material = m_blue
	var g_mi := MeshInstance3D.new()
	g_mi.mesh = sm
	g_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g_pivot.add_child(g_mi)
	var g_land := _build_merged_box_mesh([
		[Vector3(0.105, 0.05, 0.04), Vector3(0.08, 0.09, 0.06)],
		[Vector3(-0.105, -0.02, 0.06), Vector3(0.08, 0.09, 0.06)],
		[Vector3(0.02, 0.04, -0.115), Vector3(0.08, 0.09, 0.06)],
		[Vector3(0.06, -0.08, 0.085), Vector3(0.08, 0.09, 0.06)],
	], m_green)
	var gl_mi := MeshInstance3D.new()
	gl_mi.mesh = g_land
	gl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g_pivot.add_child(gl_mi)
	_globe_rotor = g_pivot

	_register_activity_slot("teacher", "teach", Vector3(-4.35, 0.16, -3.95), PI)
	_register_interactable("inspect_class", "[E] Thăm Lớp Tiểu Học (Cô giáo Nguyễn Minh Thư) & Trò Chuyện Cùng Các Em Nhỏ", Vector3(-2.15, 1.05, -3.45), 3.4)

	# 4 Double Primary Desks = 8 Student Seats (pri_desk_1..8) in 2 columns x 2 rows
	var book_mats: Array[Material] = [m_red, m_blue, m_green, m_yellow]
	var pri_cols: Array[float] = [-6.05, -2.85]
	var pri_rows: Array[float] = [-1.25, 0.95]
	var pri_seat_idx := 1
	var pri_desk_n := 0
	for rz: float in pri_rows:
		for cx: float in pri_cols:
			_build_student_desk_pair_sized(
				Vector3(cx, 0.0, rz),
				1.56, 0.48, 0.68, 0.42,
				m_wood, m_wood_d, m_steel, m_paper,
				book_mats[pri_desk_n % book_mats.size()],
				book_mats[(pri_desk_n + 1) % book_mats.size()]
			)
			_register_activity_slot("pri_desk_%d" % pri_seat_idx, "study_class", Vector3(cx - 0.38, 0.0, rz + 0.45), 0.0, 0.445)
			pri_seat_idx += 1
			_register_activity_slot("pri_desk_%d" % pri_seat_idx, "study_class", Vector3(cx + 0.38, 0.0, rz + 0.45), 0.0, 0.445)
			pri_seat_idx += 1
			pri_desk_n += 1

	# ==========================================================================
	# EAST WING — KHOI TRUNG HOC CO SO (MIDDLE SCHOOL: 3 large double desks = 6 seats ms_desk_1..6, Thay Quan ms_teacher)
	# ==========================================================================
	# Green Chalkboard "LỚP TRUNG HỌC CƠ SỞ" (CPU ImageTexture, 0 SubViewport) + chalk tray
	_add_cpu_framed_board(
		Vector3(4.15, 1.68, -hd + 0.04),
		0.0,
		Vector2(3.30, 1.48),
		_create_chalkboard_texture("LỚP TRUNG HỌC CƠ SỞ", [
			"ĐỊA LÝ 8: CHỦ QUYỀN QUẦN ĐẢO HOÀNG SA - TRƯỜNG SA",
			"TOÁN 9: A^2 + B^2 = C^2  |  KHOA HỌC: HỆ MẶT TRỜI",
			"THẦY QUÂN: HỌC TỐT KHOA HỌC · VỮNG BƯỚC TƯƠNG LAI!",
		]),
		m_wood_d
	)
	_add_box(Vector3(4.15, 0.90, -hd + 0.14), Vector3(3.40, 0.06, 0.16), m_wood, false, false)
	for cx_m: float in [3.45, 3.62, 4.75]:
		_add_box(Vector3(cx_m, 0.945, -hd + 0.15), Vector3(0.085, 0.018, 0.018), m_paper, false, false)
	_add_box(Vector3(4.92, 0.945, -hd + 0.15), Vector3(0.08, 0.018, 0.018), m_yellow, false, false)
	_add_box(Vector3(3.05, 0.955, -hd + 0.15), Vector3(0.18, 0.048, 0.065), m_wood_d, false, false)

	# Portrait of Bac Ho above Middle School chalkboard + Spratly Sea-Island Map (NE North wall)
	_add_shared_framed_panel(Vector3(4.15, 3.06, -hd + 0.04), 0.0, Vector2(0.66, 0.82), m_bac_ho, m_gold)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(6.85, 1.98, -hd + 0.04), 0.0, Vector2(1.30, 1.92),
		"interiors/civilian/school_vietnam_map.png", m_wood_d, 0.06
	)

	# Solar System Educational Board on East Wall of Middle School Wing (512x256 CPU ImageTexture!)
	_add_cpu_framed_board(
		Vector3(hw - 0.04, 2.02, -1.65),
		-PI * 0.5,
		Vector2(2.45, 1.24),
		_create_solar_system_texture(),
		m_wood_d
	)

	# Thay Quan Teacher Podium & Desk ("ms_teacher", "inspect_ms_class")
	_add_box(Vector3(4.20, 0.08, -4.15), Vector3(4.60, 0.16, 1.55), m_wood, true, false, "MiddleSchoolTeacherPodium")
	var m_tdesk := Vector3(2.70, 0.16, -3.95)
	_add_box(m_tdesk + Vector3(0.0, 0.39, 0.0), Vector3(1.46, 0.78, 0.70), m_wood_d, true, false)
	_add_box(m_tdesk + Vector3(0.0, 0.79, 0.0), Vector3(1.54, 0.05, 0.76), m_wood, false, false)
	# Geometry triangle set-square, science textbooks & wooden pointer on Thay Quan's desk
	_add_box(m_tdesk + Vector3(-0.36, 0.84, 0.04), Vector3(0.36, 0.05, 0.25), m_blue, false, false)
	_add_box(m_tdesk + Vector3(-0.36, 0.875, 0.04), Vector3(0.32, 0.025, 0.21), m_paper, false, false)
	_add_box(m_tdesk + Vector3( 0.28, 0.83, -0.02), Vector3(0.32, 0.02, 0.20), m_yellow, false, false)
	_add_cylinder(m_tdesk + Vector3(0.52, 0.90, -0.08), 0.045, 0.065, 0.16, m_blue, false, false)
	_add_cylinder(m_tdesk + Vector3(-0.02, 0.825, 0.16), 0.008, 0.006, 0.58, m_wood_d, false, false).rotation.z = PI * 0.5
	_build_chair(m_tdesk + Vector3(0.0, 0.0, -0.66), PI, m_wood_d, m_wood, false)

	_register_activity_slot("ms_teacher", "teach", Vector3(4.35, 0.16, -3.95), PI)
	_register_interactable("inspect_ms_class", "[E] Thăm Lớp THCS (Thầy Quân) & Xem Bản Đồ Biển Đảo - Hệ Mặt Trời", Vector3(2.85, 1.05, -3.45), 3.2)

	# 3 Larger Middle-School Double Desks = 6 Seats (ms_desk_1..6) in 3 spacious rows
	var ms_rows: Array[float] = [-1.35, 0.55, 2.45]
	var ms_seat_idx := 1
	for ri in range(ms_rows.size()):
		var rz: float = ms_rows[ri]
		_build_student_desk_pair_sized(
			Vector3(4.35, 0.0, rz),
			2.04, 0.56, 0.73, 0.44,
			m_wood, m_wood_d, m_steel, m_paper,
			book_mats[(ri + 1) % book_mats.size()],
			book_mats[(ri + 2) % book_mats.size()]
		)
		_register_activity_slot("ms_desk_%d" % ms_seat_idx, "study_class", Vector3(4.35 - 0.52, 0.0, rz + 0.48), 0.0, 0.465)
		ms_seat_idx += 1
		_register_activity_slot("ms_desk_%d" % ms_seat_idx, "study_class", Vector3(4.35 + 0.52, 0.0, rz + 0.48), 0.0, 0.465)
		ms_seat_idx += 1

	# Classroom Duty-Roster Board + Potted Greenery + Central Hallway Patrol Slot
	_build_duty_roster_board(Vector3(-4.45, 2.02, hd - 0.05), PI, 1.95, 1.10, m_wood_d, m_paper, m_blue, m_red)
	_build_shared_potted_plant(Vector3(-7.05, 0.0, 4.75), 0.92, m_wood_d)
	_build_shared_potted_plant(Vector3( 7.05, 0.0, 4.75), 0.92, m_wood_d)
	_register_activity_slot("aisle_check", "teach", Vector3(0.0, 0.0, 0.20), PI)

	# 2 Merged-Blade Ceiling Fans (1 DC each, no_batch=true on rotor!) + Warm-White LED Fixtures + Bright Fill Lights
	_ceiling_fans.append(_build_batched_ceiling_fan(Vector3(-4.35, h, 0.05), m_wood_d, m_steel))
	_ceiling_fans.append(_build_batched_ceiling_fan(Vector3( 4.35, h, 0.25), m_wood_d, m_steel))
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-4.35, h, -2.55), Color(0.99, 0.98, 0.94), 0.30, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 4.35, h, -2.55), Color(0.99, 0.98, 0.94), 0.30, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 0.00, h,  2.75), Color(0.99, 0.98, 0.94), 0.30, 2.1)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-4.35, h - 0.52, -0.55), Color(0.99, 0.98, 0.94), 1.28, 16.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 4.35, h - 0.52, -0.55), Color(0.99, 0.98, 0.94), 1.28, 16.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.00, 2.35,  2.85), Color(0.97, 0.98, 0.96), 0.66, 15.0, 1.05)


# ==============================================================================
# VARIANT 3: NHA VAN HOA & THU VIEN ("library_hall", 16m x 12m x 4.2m)
# ==============================================================================
func _build_library_hall() -> void:
	var w := 16.0
	var d := 12.0
	var h := 4.2
	var hw := w * 0.5
	var hd := d * 0.5

	var lh_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.72, 0.78, 0.84),
		Color(0.96, 0.94, 0.90),
		0.58,
		0.32,
		0.06
	)
	if lh_env != null and lh_env.environment != null:
		lh_env.environment.ambient_light_energy = 0.58
		lh_env.environment.ambient_light_color = Color(0.96, 0.94, 0.90)

	# 100% PBR Warm Cultural Hall Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.84, 0.66, 0.48), Vector3(0.42, 0.42, 0.42), 0.50, 0.52)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.95, 0.91, 0.83), Vector3(0.36, 0.36, 0.36), 0.28, 0.90)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.95, 0.90), Vector3(0.30, 0.30, 0.30), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.70, 0.52, 0.38), Vector3(0.55, 0.55, 0.55), 0.55, 0.56)
	var m_wood_l := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.84, 0.64, 0.44), Vector3(0.55, 0.55, 0.55), 0.46, 0.58)
	var m_velvet := InteriorVisualUtils.make_fabric_mat(Color(0.64, 0.09, 0.11), 0.92)
	var m_stage_carpet := InteriorVisualUtils.make_fabric_mat(Color(0.58, 0.10, 0.12), 0.94)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_black := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.15, 0.18), Vector3(0.60, 0.60, 0.60), 0.28, 0.50, 0.20)
	var m_spruce := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.92, 0.68, 0.36), Vector3(0.80, 0.80, 0.80), 0.35, 0.36)
	var m_rosewood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.56, 0.36, 0.24), Vector3(0.70, 0.70, 0.70), 0.40, 0.42)
	var m_glass := _transparent_mat("lh_glass", Color(0.76, 0.90, 0.96, 0.26), 0.08)
	var m_navy := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.18, 0.32, 0.50), Vector3(0.50, 0.50, 0.50), 0.35, 0.52, 0.25)
	var m_white := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.96, 0.95), Vector3(0.50, 0.50, 0.50), 0.18, 0.65)
	var m_lamp := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.95, 0.82), Color(1.0, 0.86, 0.58), 2.5)
	var m_banker_lamp := InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.78, 0.42), Color(0.38, 0.92, 0.54), 1.8)

	# 1. Sealed Hall Shell + Acoustic Timber Ceiling Beams
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood)
	for bz: float in [-3.2, 0.2, 3.4]:
		_add_box(Vector3(0.0, h - 0.11, bz), Vector3(w - 0.2, 0.20, 0.22), m_wood, false, false)

	# Coastal Scenic Windows in reading & showcase bays (clear of bookshelves & stage!)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.25, 4.75), PI * 0.5, 1.65, 1.42,
		Color(0.72, 0.18, 0.18), 0, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.25, -1.65), -PI * 0.5, 1.75, 1.42,
		Color(0.72, 0.18, 0.18), 2, true, true, true, m_wood
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight toward Stage!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.10))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.85, 2.35, m_wood, m_gold)

	# 3. North End: Raised Crimson-Carpeted Cultural Performance Stage (San Khau Dem Van Nghe)
	var stage_h := 0.45
	_add_box(Vector3(0.0, stage_h * 0.5, -4.15), Vector3(11.4, stage_h, 3.30), m_wood, true, true, "CulturalStage")
	_add_box(Vector3(0.0, stage_h + 0.012, -4.15), Vector3(11.15, 0.024, 3.12), m_stage_carpet, false, false)
	_add_box(Vector3(0.0, stage_h - 0.03, -2.49), Vector3(11.42, 0.06, 0.05), m_gold, false, false)
	# 2 wide walkable front steps centered at X = 0
	_add_box(Vector3(0.0, 0.15, -2.18), Vector3(3.2, 0.30, 0.38), m_wood, true, true)
	_add_box(Vector3(0.0, 0.306, -2.18), Vector3(3.0, 0.014, 0.34), m_stage_carpet, false, false)
	_add_box(Vector3(0.0, 0.075, -1.84), Vector3(3.2, 0.15, 0.34), m_wood, true, true)
	_add_box(Vector3(0.0, 0.156, -1.84), Vector3(3.0, 0.014, 0.30), m_stage_carpet, false, false)

	# Pleated Crimson Velvet Backdrop & Side Wing Curtains + Gold Valance + Ceremonial Portrait & Header
	_add_box(Vector3(0.0, stage_h + 1.80, -hd + 0.18), Vector3(11.2, 3.60, 0.14), m_velvet, false, true)
	for px: float in [-5.2, -3.9, -2.6, -1.3, 0.0, 1.3, 2.6, 3.9, 5.2]:
		_add_cylinder(Vector3(px, stage_h + 1.80, -hd + 0.28), 0.16, 0.18, 3.56, m_velvet, false, true)
	# Framed side proscenium velvet wing drapes
	for wx: float in [-5.35, 5.35]:
		for pi in range(3):
			_add_cylinder(Vector3(wx + float(pi - 1) * 0.22, stage_h + 1.75, -2.68), 0.14, 0.16, 3.45, m_velvet, false, true)
	_add_box(Vector3(0.0, stage_h + 3.45, -2.68), Vector3(11.4, 0.48, 0.18), m_velvet, false, false)
	_add_box(Vector3(0.0, stage_h + 3.22, -2.62), Vector3(11.4, 0.08, 0.12), m_gold, false, false)
	# Ceremonial Bac Ho Portrait & Cultural Hall Banner positioned +0.14m forward of velvet pleats (ZERO clipping!)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, stage_h + 1.85, -hd + 0.52), 0.0, Vector2(0.92, 1.15),
		"interiors/civilian/portrait_bac_ho.png", m_gold, 0.12
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, stage_h + 2.86, -hd + 0.52), 0.0, Vector2(3.00, 0.75),
		"signs/sign_cultural_hall.png", m_gold, 0.08
	)

	# Warm Stage Footlights & Twin Black PA Concert Speakers
	for fx: float in [-4.0, -2.4, -0.8, 0.8, 2.4, 4.0]:
		_add_box(Vector3(fx, stage_h + 0.04, -2.58), Vector3(0.24, 0.07, 0.10), m_lamp, false, false)
	for sx: float in [-4.75, 4.75]:
		_add_box(Vector3(sx, stage_h + 0.58, -3.15), Vector3(0.60, 1.16, 0.50), m_black, true, true)
		_add_cylinder(Vector3(sx, stage_h + 0.40, -2.89), 0.20, 0.20, 0.03, m_steel, false, false).rotation.x = PI * 0.5
		_add_cylinder(Vector3(sx, stage_h + 0.86, -2.89), 0.14, 0.14, 0.03, m_steel, false, false).rotation.x = PI * 0.5

	# Standing Vocal Microphone on Tripod Stand (stage_singer)
	var mic_pos := Vector3(0.75, stage_h, -3.55)
	for li in range(3):
		var a := float(li) * (TAU / 3.0)
		var leg := _add_cylinder(mic_pos + Vector3(cos(a) * 0.14, 0.09, sin(a) * 0.14), 0.012, 0.014, 0.30, m_black, false, false)
		leg.rotation = Vector3(sin(a) * 0.78, 0.0, -cos(a) * 0.78)
	_add_cylinder(mic_pos + Vector3(0.0, 0.80, 0.0), 0.016, 0.020, 1.48, m_steel, false, true)
	var mic_boom := _add_cylinder(mic_pos + Vector3(0.0, 1.54, 0.14), 0.011, 0.011, 0.44, m_steel, false, false)
	mic_boom.rotation.x = 1.15
	_add_cylinder(mic_pos + Vector3(0.0, 1.62, 0.30), 0.038, 0.028, 0.095, m_black, false, false)
	_add_sphere(mic_pos + Vector3(0.0, 1.665, 0.32), 0.036, m_steel)

	# Detailed Sculpted Acoustic Wooden Guitar on A-Frame Stand + Musician Stool ("play_guitar")
	var gtr_pos := Vector3(-1.35, stage_h, -3.65)
	_build_acoustic_guitar(gtr_pos, m_spruce, m_rosewood, m_black, m_steel, m_gold)
	_build_stool(Vector3(-1.85, stage_h, -4.05), m_wood, m_wood_l)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.35, 0.0, -2.05), 0.92)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 2.35, 0.0, -2.05), 0.92)

	_register_interactable("play_guitar", "[E] Biểu Diễn Guitar Đêm Văn Nghệ", gtr_pos + Vector3(0.0, 0.65, 0.15), 2.9)
	_register_activity_slot("stage_guitar", "play_guitar", Vector3(-1.35, stage_h, -4.15), PI)
	_register_activity_slot("stage_singer", "sing", Vector3(0.75, stage_h, -4.10), PI)

	# 4. Audience Seating Rows (wide 2.6m central aisle from SpawnPoint to stage!)
	for row_z: float in [-0.55, 1.25]:
		for side: float in [-1.0, 1.0]:
			for ci in range(3):
				var cx := side * (1.75 + float(ci) * 0.92)
				_build_chair(Vector3(cx, 0.0, row_z), 0.0, m_wood, m_velvet)
	_register_activity_slot("audience_1", "sit_chair", Vector3(-2.67, 0.0, -0.55), 0.0, 0.47)
	_register_activity_slot("audience_2", "sit_chair", Vector3( 2.67, 0.0, -0.55), 0.0, 0.47)
	_register_activity_slot("audience_3", "sit_chair", Vector3(-2.67, 0.0,  1.25), 0.0, 0.47)
	_register_activity_slot("audience_4", "sit_chair", Vector3( 2.67, 0.0,  1.25), 0.0, 0.47)

	# 5. West Wall: Tall Wooden Bookshelves Packed Full of Multi-Colored Books (MultiMesh!) + Reading Table
	var book_xforms: Array[Transform3D] = []
	var book_colors := PackedColorArray()
	var spine_palette: Array[Color] = [
		Color(0.78, 0.18, 0.16), Color(0.16, 0.36, 0.68), Color(0.18, 0.56, 0.32),
		Color(0.88, 0.68, 0.18), Color(0.56, 0.24, 0.52), Color(0.86, 0.44, 0.16),
		Color(0.92, 0.90, 0.82), Color(0.14, 0.54, 0.56), Color(0.42, 0.24, 0.16),
	]
	var shelf_zs: Array[float] = [-1.45, 0.85, 3.15]
	for si in range(shelf_zs.size()):
		var sz: float = shelf_zs[si]
		_add_box(Vector3(-hw + 0.34, 1.28, sz), Vector3(0.56, 2.56, 2.08), m_wood, true, true)
		_add_box(Vector3(-hw + 0.36, 2.59, sz), Vector3(0.62, 0.07, 2.16), m_wood_l, false, true)
		for row_i in range(5):
			var by := 0.34 + float(row_i) * 0.46
			_add_box(Vector3(-hw + 0.38, by - 0.16, sz), Vector3(0.50, 0.036, 1.96), m_wood_l, false, false)
			for bi in range(12):
				var bz := sz - 0.86 + float(bi) * 0.156
				var bh := 0.22 + float((si * 7 + row_i * 3 + bi) % 4) * 0.032
				var bt := 0.08 + float((bi + row_i) % 3) * 0.025
				var tilt := 0.14 if (bi == 11 and (row_i + si) % 2 == 0) else 0.0
				var b_basis := Basis(Vector3.RIGHT, tilt).scaled(Vector3(0.26, bh, bt))
				book_xforms.append(Transform3D(b_basis, Vector3(-hw + 0.48, by - 0.14 + bh * 0.5, bz)))
				book_colors.append(spine_palette[(si * 5 + row_i * 3 + bi) % spine_palette.size()])
	_create_colored_box_multimesh("LibraryBooksMultiMesh", book_xforms, book_colors, 0.62)

	# Reading Table near bookshelves w/ open book & classic banker's reading lamp
	var read_pos := Vector3(-5.85, 0.0, 2.95)
	_add_box(read_pos + Vector3(0.0, 0.74, 0.0), Vector3(1.58, 0.06, 0.94), m_wood_l, true, true)
	for lx: float in [-0.68, 0.68]:
		for lz: float in [-0.38, 0.38]:
			_add_box(read_pos + Vector3(lx, 0.37, lz), Vector3(0.07, 0.74, 0.07), m_wood, false, true)
	_add_box(read_pos + Vector3(-0.22, 0.785, 0.02), Vector3(0.42, 0.03, 0.30), m_white, false, false)
	_add_cylinder(read_pos + Vector3(0.46, 0.79, -0.18), 0.07, 0.08, 0.035, m_gold, false, false)
	_add_cylinder(read_pos + Vector3(0.46, 0.94, -0.18), 0.014, 0.014, 0.28, m_gold, false, false)
	_add_box(read_pos + Vector3(0.42, 1.07, -0.16), Vector3(0.22, 0.09, 0.12), m_banker_lamp, false, false)
	_build_chair(read_pos + Vector3(0.0, 0.0, -0.78), PI, m_wood, m_wood_l)
	_build_chair(read_pos + Vector3(0.0, 0.0,  0.78), 0.0, m_wood, m_wood_l)
	_register_activity_slot("reading_table", "read_book", read_pos + Vector3(0.0, 0.0, -0.78), PI, 0.47)

	# 6. East Wall: Glass Truong Sa Tradition Display Showcase ("read_archive")
	var sc1 := Vector3(hw - 0.65, 0.0, 0.25)
	var sc2 := Vector3(hw - 0.65, 0.0, 2.85)
	for scp: Vector3 in [sc1, sc2]:
		_add_box(scp + Vector3(0.0, 0.44, 0.0), Vector3(0.92, 0.88, 2.06), m_wood, true, true)
		_add_box(scp + Vector3(0.0, 1.48, 0.0), Vector3(0.86, 1.18, 1.98), m_glass, false, false)
		_add_box(scp + Vector3(0.0, 2.10, 0.0), Vector3(0.96, 0.08, 2.10), m_wood, false, true)
		_add_box(scp + Vector3(0.0, 2.04, 0.0), Vector3(0.68, 0.03, 1.72), m_lamp, false, false)
	# Artifacts in Showcase 1: Miniature Truong Sa Sovereignty Marker & Brass Naval Bell
	_add_box(sc1 + Vector3(0.0, 1.24, -0.45), Vector3(0.24, 0.68, 0.24), m_white, false, false)
	_add_box(sc1 + Vector3(0.0, 1.62, -0.45), Vector3(0.14, 0.14, 0.14), m_gold, false, false)
	_add_cylinder(sc1 + Vector3(0.0, 1.12, 0.42), 0.10, 0.18, 0.32, m_gold, false, false)
	# Artifacts in Showcase 2: Miniature Naval Ship Model & Framed Truong Sa Art above
	_add_box(sc2 + Vector3(0.0, 1.04, 0.0), Vector3(0.22, 0.14, 1.20), m_navy, false, false)
	_add_box(sc2 + Vector3(0.0, 1.20, -0.10), Vector3(0.16, 0.22, 0.42), m_white, false, false)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(hw - 0.03, 2.86, 0.25), -PI * 0.5, Vector2(2.00, 1.00),
		"street/poster_truong_sa_1.png", m_gold, 0.06
	)
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(hw - 0.03, 2.86, 2.85), -PI * 0.5, Vector2(2.00, 1.00),
		"street/poster_truong_sa_2.png", m_gold, 0.06
	)

	_register_interactable("read_archive", "[E] Đọc Hồ Sơ Truyền Thống Trường Sa", Vector3(hw - 1.25, 1.15, 1.55), 2.9)
	# Extra standing cultural hall slots + Event Duty Board + reading nook potted greenery
	_register_activity_slot("bookshelf_browse", "examine_med", Vector3(-6.45, 0.0, 0.85), PI * 0.5, 0.0)
	_register_activity_slot("showcase_view", "idle", Vector3(hw - 1.75, 0.0, 1.55), -PI * 0.5, 0.0)
	_build_duty_roster_board(Vector3(4.15, 2.08, hd - 0.05), PI, 1.95, 1.12, m_wood, m_white, m_velvet, m_gold)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-6.75, 0.0, 4.95), 0.92)

	# 7. Spinning Ceiling Fan + Warm Stage Spotlight + Bright Unshadowed Hall Fill Lights!
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, h, 1.25), m_wood, m_gold))
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(-4.2, h, 1.4), Color(0.99, 0.98, 0.94), 0.34, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3( 4.2, h, 1.4), Color(0.99, 0.98, 0.94), 0.34, 2.2)

	# Dramatic warm theatrical stage spotlight casting crisp guitar & microphone focus!
	InteriorVisualUtils.add_shadow_spot_light(
		_room_root,
		Vector3(0.0, h - 0.25, -1.65),
		Vector3(-0.30, stage_h + 0.10, -3.90),
		Color(1.0, 0.94, 0.78),
		2.8,
		12.0,
		58.0,
		2.0
	)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, h - 0.58, 1.35), Color(0.99, 0.97, 0.92), 1.30, 16.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-4.2, 2.35, 1.65), Color(0.97, 0.96, 0.93), 0.68, 14.0, 1.05)


# ==============================================================================
# VARIANT 4: NHA GA CANG KHACH & BUU CUC ("mainland_terminal", 16m x 10m x 4.0m)
# ==============================================================================
func _build_mainland_terminal() -> void:
	var w := 16.0
	var d := 10.0
	var h := 4.0
	var hw := w * 0.5
	var hd := d * 0.5

	var mt_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.76, 0.86, 0.94),
		Color(0.94, 0.97, 1.0),
		0.62,
		0.26,
		0.05
	)
	if mt_env != null and mt_env.environment != null:
		mt_env.environment.ambient_light_energy = 0.62
		mt_env.environment.ambient_light_color = Color(0.94, 0.97, 1.0)

	# 100% PBR Modern Maritime Terminal Materials
	var m_floor := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.88, 0.91, 0.93), Vector3(0.52, 0.52, 0.52), 0.44, 0.38)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.94, 0.96, 0.98), Vector3(0.36, 0.36, 0.36), 0.20, 0.86)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.97, 0.98), Vector3(0.30, 0.30, 0.30), 0.14, 0.92)
	var m_navy := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.16, 0.34, 0.56), Vector3(0.48, 0.48, 0.48), 0.30, 0.48, 0.20)
	var m_post_yel := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.96, 0.76, 0.14), Vector3(0.55, 0.55, 0.55), 0.20, 0.46)
	var m_white := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.97, 0.98), Vector3(0.50, 0.50, 0.50), 0.16, 0.52)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_parcel := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.76, 0.58, 0.38), Vector3(0.80, 0.80, 0.80), 0.45, 0.86)
	var m_tape := _gloss_mat("mt_tape", Color(0.94, 0.86, 0.62), 0.45, 0.0)
	var m_red := _gloss_mat("mt_red", Color(0.80, 0.18, 0.18), 0.48, 0.0)
	var m_dark := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.17, 0.22), Vector3(0.60, 0.60, 0.60), 0.26, 0.42, 0.22)
	var m_glass := _transparent_mat("mt_glass", Color(0.80, 0.94, 0.98, 0.24), 0.08)
	var m_bench_pad := InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.32, 0.54), 0.82)
	var m_led := InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.98, 1.0), Color(0.94, 0.98, 1.0), 2.1)

	# 1. Sealed Terminal Shell + Maritime Walkway Runner + Overhead Steel Beams
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_navy)
	_add_box(Vector3(0.0, 0.010, 0.2), Vector3(2.8, 0.020, d - 1.2), m_navy, false, false)
	for bz: float in [-2.4, 0.6, 3.2]:
		_add_box(Vector3(0.0, h - 0.12, bz), Vector3(w - 0.2, 0.20, 0.18), m_steel, false, false)

	# Big Panoramic Harbor-View Sea Windows (view_variant = 2, harbor horizon!)
	for wz: float in [-1.05, 2.05]:
		InteriorVisualUtils.add_scenic_window(
			_room_root, Vector3(-hw + 0.02, 2.08, wz), PI * 0.5, 2.55, 1.62,
			Color(0.85, 0.92, 0.98), 2, true, false, true, m_navy
		)
		InteriorVisualUtils.add_scenic_window(
			_room_root, Vector3(hw - 0.02, 2.08, wz), -PI * 0.5, 2.55, 1.62,
			Color(0.85, 0.92, 0.98), 2, true, false, true, m_navy
		)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight toward Mainland Port LED Board!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 2.05))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 2.10, 2.40, m_navy, m_steel)

	# 3. Live Digital HQ-571 & C-295M LED Board (North Center Wall, Pure CPU 512x256 ImageTexture @ 3 Hz, 0 SubViewport!)
	_add_box(Vector3(0.0, 2.82, -hd + 0.08), Vector3(4.20, 1.62, 0.14), m_dark, false, true)
	_build_ferry_led_screen(
		_room_root,
		"MainlandPortLEDBoard",
		Vector2(4.02, 1.44),
		Vector3(0.0, 2.82, -hd + 0.165),
		0.0
	)

	# 4. NW Ferry Ticket Counter with Glass Service Partition ("check_ferry")
	_add_box(Vector3(-4.0, 0.52, -3.25), Vector3(5.6, 1.04, 0.80), m_navy, true, true)
	_add_box(Vector3(-4.0, 1.06, -3.25), Vector3(5.8, 0.06, 0.92), m_white, false, true)
	# Tempered glass customer service partition with stainless posts & service pass-through
	_add_box(Vector3(-4.0, 1.56, -2.92), Vector3(5.4, 0.86, 0.025), m_glass, false, false)
	for post_x: float in [-6.7, -4.0, -1.3]:
		_add_cylinder(Vector3(post_x, 1.54, -2.92), 0.025, 0.025, 0.92, m_steel, false, false)
	_add_box(Vector3(-4.0, 2.00, -2.92), Vector3(5.6, 0.05, 0.06), m_steel, false, false)
	# Ticket computer monitor & brochure stand behind glass
	_add_box(Vector3(-4.65, 1.32, -3.32), Vector3(0.50, 0.34, 0.05), m_dark, false, false)
	_add_box(Vector3(-3.15, 1.16, -3.28), Vector3(0.44, 0.14, 0.28), m_post_yel, false, false)
	_build_chair(Vector3(-4.0, 0.0, -4.15), PI, m_steel, m_bench_pad)

	_register_interactable("check_ferry", "[E] Xem Lịch Tàu HQ-571 · Chuyến Bay C-295M & Gửi Thư", Vector3(-2.6, 1.10, -2.80), 3.0)
	_register_activity_slot("ticket_desk", "type_console", Vector3(-4.0, 0.0, -4.11), PI, 0.47)

	# 5. NE Truong Sa Post Office Counter w/ Glass Partition, Parcel Scales & Stacked Mainland Boxes!
	_add_box(Vector3(4.2, 0.52, -3.25), Vector3(5.4, 1.04, 0.80), m_post_yel, true, true)
	_add_box(Vector3(4.2, 1.06, -3.25), Vector3(5.6, 0.06, 0.92), m_navy, false, true)
	_add_box(Vector3(4.2, 1.56, -2.92), Vector3(5.2, 0.86, 0.025), m_glass, false, false)
	for post_x: float in [1.6, 4.2, 6.8]:
		_add_cylinder(Vector3(post_x, 1.54, -2.92), 0.025, 0.025, 0.92, m_steel, false, false)
	_add_box(Vector3(4.2, 2.00, -2.92), Vector3(5.4, 0.05, 0.06), m_steel, false, false)
	# Digital parcel scale on post counter
	_add_box(Vector3(2.55, 1.14, -3.25), Vector3(0.46, 0.10, 0.42), m_steel, false, false)
	_add_box(Vector3(2.55, 1.28, -3.44), Vector3(0.24, 0.18, 0.04), m_dark, false, false)
	# Iconic Golden-Yellow Truong Sa Mailbox in front right
	_add_box(Vector3(6.85, 0.68, -2.55), Vector3(0.56, 1.36, 0.48), m_post_yel, true, true)
	_add_box(Vector3(6.85, 1.38, -2.55), Vector3(0.62, 0.07, 0.54), m_navy, false, false)
	_add_box(Vector3(6.85, 1.12, -2.30), Vector3(0.36, 0.06, 0.04), m_dark, false, false)
	# Postal sorting rack + stacked taped mainland parcels
	_add_box(Vector3(4.4, 0.96, -hd + 0.38), Vector3(4.8, 1.92, 0.55), m_steel, true, true)
	for px: float in [2.6, 3.3, 4.1, 4.9, 5.7, 6.2]:
		_add_box(Vector3(px, 0.42, -hd + 0.46), Vector3(0.52, 0.36, 0.42), m_parcel, false, true)
		_add_box(Vector3(px, 0.42, -hd + 0.68), Vector3(0.22, 0.14, 0.01), m_white, false, false)
		_add_box(Vector3(px, 0.98, -hd + 0.46), Vector3(0.46, 0.30, 0.38), m_parcel, false, false)
		_add_box(Vector3(px, 0.98, -hd + 0.66), Vector3(0.46, 0.04, 0.01), m_tape, false, false)
		_add_box(Vector3(px, 1.50, -hd + 0.46), Vector3(0.40, 0.24, 0.36), m_white, false, false)
	_add_box(Vector3(3.45, 1.24, -3.25), Vector3(0.46, 0.28, 0.38), m_parcel, false, true)
	_add_box(Vector3(3.45, 1.385, -3.25), Vector3(0.46, 0.01, 0.06), m_tape, false, false)
	_register_activity_slot("postal_sort", "postal_sort", Vector3(4.2, 0.0, -4.18), PI)

	# 6. Rows of Stainless Waiting Benches & Chrome Luggage Cart
	_build_waiting_bench(Vector3(-4.4, 0.0, -0.35), m_steel, m_bench_pad)
	_build_waiting_bench(Vector3(-4.4, 0.0,  1.65), m_steel, m_bench_pad)
	_build_waiting_bench(Vector3( 4.3, 0.0,  0.35), m_steel, m_bench_pad)
	_register_activity_slot("wait_1", "sit_chair", Vector3(-4.4, 0.0, -0.35), 0.0, 0.49)
	_register_activity_slot("wait_2", "sit_chair", Vector3(-4.4, 0.0,  1.65), 0.0, 0.49)
	_register_activity_slot("wait_3", "sit_chair", Vector3( 4.3, 0.0,  0.35), 0.0, 0.49)

	# Chrome Luggage Cart stacked with mainland suitcases & parcel box
	var cart := Vector3(6.15, 0.0, 2.75)
	_add_box(cart + Vector3(0.0, 0.16, 0.0), Vector3(1.10, 0.08, 0.72), m_steel, true, true)
	_add_box(cart + Vector3(-0.52, 0.56, 0.0), Vector3(0.06, 0.84, 0.68), m_steel, false, false)
	_add_box(cart + Vector3( 0.52, 0.56, 0.0), Vector3(0.06, 0.84, 0.68), m_steel, false, false)
	_add_box(cart + Vector3(-0.18, 0.42, 0.0), Vector3(0.42, 0.44, 0.58), m_navy, false, true)
	_add_box(cart + Vector3( 0.24, 0.38, 0.02), Vector3(0.36, 0.36, 0.52), m_red, false, true)
	_add_box(cart + Vector3( 0.02, 0.78, 0.0), Vector3(0.46, 0.28, 0.40), m_parcel, false, false)

	# Real Alpha-Cutout Indoor Plants flanking entrance doors + Port Duty-Roster Board + standing slot
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.45, 0.0, hd - 0.75), 1.05)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 2.45, 0.0, hd - 0.75), 1.05)
	_build_duty_roster_board(Vector3(-4.85, 2.55, -hd + 0.05), 0.0, 1.85, 1.05, m_navy, m_white, m_navy, m_post_yel)
	_register_activity_slot("board_check", "idle", Vector3(0.0, 0.0, -1.65), 0.0, 0.0)

	# 7. Spinning Ceiling Fans + LED Fixtures + Bright Unshadowed Fill Lights (Metal 60 FPS!)
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(-3.6, h, 0.6), m_steel, m_navy))
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3( 3.6, h, 0.6), m_steel, m_navy))
	for lx: float in [-4.0, 0.0, 4.0]:
		_add_box(Vector3(lx, h - 0.05, -1.35), Vector3(1.20, 0.06, 0.30), m_led, false, false)
	_add_box(Vector3(0.0, h - 0.05, 2.30), Vector3(1.20, 0.06, 0.30), m_led, false, false)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-3.8, h - 0.52, -0.55), Color(0.96, 0.98, 1.0), 1.25, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 3.8, h - 0.52, -0.55), Color(0.96, 0.98, 1.0), 1.25, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.35,  2.35), Color(0.95, 0.98, 1.0), 0.62, 14.0, 1.05)


# ==============================================================================
# VARIANT 5: QUAN NUOC & TAP HOA QUAN DAN ("town_cafe", 11m x 9m x 3.4m)
# ==============================================================================
func _build_town_cafe() -> void:
	var w := 11.0
	var d := 9.0
	var h := 3.4
	var hw := w * 0.5
	var hd := d * 0.5

	var tc_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.78, 0.87, 0.93),
		Color(0.98, 0.96, 0.90),
		0.62,
		0.30,
		0.06
	)
	if tc_env != null and tc_env.environment != null:
		tc_env.environment.ambient_light_energy = 0.62
		tc_env.environment.ambient_light_color = Color(0.98, 0.96, 0.90)

	# 100% PBR Cozy Vietnamese Island Cafe Materials (Classic Gach Bong Floor!)
	var m_floor := _make_vietnam_tile_hoa_mat(Color(0.98, 0.94, 0.88), 0.625)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.95, 0.91, 0.82), Vector3(0.38, 0.38, 0.38), 0.28, 0.90)
	var m_dado := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.66, 0.82, 0.84), Vector3(0.42, 0.42, 0.42), 0.24, 0.78)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.94, 0.88), Vector3(0.32, 0.32, 0.32), 0.16, 0.94)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.74, 0.54, 0.38), Vector3(0.55, 0.55, 0.55), 0.52, 0.56)
	var m_wood_l := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.88, 0.68, 0.46), Vector3(0.55, 0.55, 0.55), 0.46, 0.58)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_coffee := _gloss_mat("tc_coffee", Color(0.20, 0.10, 0.05), 0.18, 0.0)
	var m_tea := _gloss_mat("tc_tea", Color(0.84, 0.62, 0.16), 0.18, 0.0)
	var m_glass_cup := _transparent_mat("tc_glass", Color(0.90, 0.96, 0.98, 0.42), 0.10)
	var m_red := _gloss_mat("tc_red", Color(0.84, 0.18, 0.16), 0.48, 0.0)
	var m_white := _gloss_mat("tc_white", Color(0.96, 0.96, 0.95), 0.45, 0.0)
	var m_lantern := InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.90, 0.62), Color(1.0, 0.76, 0.32), 2.5)

	# 1. Sealed Cozy Cafe Shell + Coastal Dado + Sunlit Scenic Windows
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_wood)
	_add_box(Vector3(0.0, 0.50, -hd + 0.022), Vector3(w - 0.1, 1.00, 0.044), m_dado, false, false)
	_add_box(Vector3(-hw + 0.022, 0.50, 0.0), Vector3(0.044, 1.00, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.022, 0.50, 0.0), Vector3(0.044, 1.00, d - 0.1), m_dado, false, false)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 1.96, 0.85), PI * 0.5, 2.20, 1.32,
		Color(0.95, 0.84, 0.62), 1, true, true, true, m_wood
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 1.96, 0.85), -PI * 0.5, 2.20, 1.32,
		Color(0.95, 0.84, 0.62), 0, true, true, true, m_wood
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight to Beverage Counter!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.95))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.45, 2.20, m_wood, m_gold)

	# 3. Cozy Wooden Beverage Counter ("drink_cafe", +30 stamina) w/ Vietnamese Coffee Phin Drippers!
	var bar_z := -2.85
	_add_box(Vector3(0.0, 0.50, bar_z), Vector3(5.6, 1.00, 0.78), m_wood, true, true)
	_add_box(Vector3(0.0, 1.02, bar_z), Vector3(5.8, 0.06, 0.92), m_wood_l, false, true)
	# Slatted wood vertical front decor panels on bar
	for sx: float in [-2.2, -1.4, -0.6, 0.2, 1.0, 1.8]:
		_add_box(Vector3(sx, 0.50, bar_z + 0.40), Vector3(0.58, 0.78, 0.025), m_wood_l, false, false)
	# 3 Authentic Vietnamese Aluminum Coffee Phin Drippers atop clear glass cups + lightly rising steam puffs!
	var m_steam := _transparent_mat("tc_steam", Color(0.98, 0.99, 1.0, 0.24), 0.90)
	for px: float in [-1.55, -1.15, -0.75]:
		_add_cylinder(Vector3(px, 1.11, bar_z + 0.06), 0.040, 0.034, 0.11, m_glass_cup, false, false)
		_add_cylinder(Vector3(px, 1.08, bar_z + 0.06), 0.034, 0.032, 0.045, m_coffee, false, false)
		_add_cylinder(Vector3(px, 1.17, bar_z + 0.06), 0.052, 0.052, 0.012, m_steel, false, false)  # Phin saucer
		_add_cylinder(Vector3(px, 1.21, bar_z + 0.06), 0.038, 0.036, 0.068, m_steel, false, false)  # Phin chamber
		_add_cylinder(Vector3(px, 1.25, bar_z + 0.06), 0.042, 0.042, 0.010, m_steel, false, false)  # Phin lid
		_add_steam_puffs(Vector3(px, 1.27, bar_z + 0.06), m_steam, 2)
	# Serving tray on bar counter
	_add_box(Vector3(-0.30, 1.06, bar_z + 0.12), Vector3(0.42, 0.02, 0.28), m_steel, false, false)
	# Iced-tea pitcher, classic red Rang Dong thermos flask, stainless kettle & glass snack jar!
	_add_cylinder(Vector3(0.18, 1.19, bar_z + 0.02), 0.105, 0.105, 0.26, m_tea, false, false)
	_add_cylinder(Vector3(0.18, 1.33, bar_z + 0.02), 0.108, 0.108, 0.02, m_white, false, false)
	_add_cylinder(Vector3(0.75, 1.23, bar_z - 0.08), 0.082, 0.088, 0.34, m_red, false, false)  # Red thermos
	_add_cylinder(Vector3(0.75, 1.42, bar_z - 0.08), 0.055, 0.072, 0.05, m_white, false, false)
	_add_cylinder(Vector3(1.25, 1.16, bar_z - 0.06), 0.078, 0.102, 0.20, m_steel, false, false)  # Kettle
	_add_cylinder(Vector3(1.78, 1.17, bar_z + 0.08), 0.115, 0.115, 0.23, m_glass_cup, false, false)  # Candy/lime jar

	# Crisp Framed Cafe Menu Board ("QUÁN NƯỚC QUÂN DÂN TRƯỜNG SA") above grocery shelves!
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(0.0, 2.66, -hd + 0.04), 0.0, Vector2(2.60, 1.30),
		"interiors/civilian/cafe_menu_board.png", m_wood, 0.08
	)

	# Stocked Grocery Shelves Bursting with Colorful Snack Boxes, Cans & Bottles (2 MultiMeshes!)
	_add_box(Vector3(0.0, 0.96, -hd + 0.34), Vector3(7.4, 1.92, 0.48), m_wood, true, true)
	var snack_xforms: Array[Transform3D] = []
	var snack_cols := PackedColorArray()
	var drink_xforms: Array[Transform3D] = []
	var drink_cols := PackedColorArray()
	var goods_palette: Array[Color] = [
		Color(0.92, 0.24, 0.18), Color(0.96, 0.78, 0.16), Color(0.20, 0.64, 0.34),
		Color(0.20, 0.48, 0.84), Color(0.94, 0.50, 0.16), Color(0.96, 0.94, 0.88),
		Color(0.72, 0.26, 0.58),
	]
	for ry in range(4):
		var iy := 0.34 + float(ry) * 0.44
		_add_box(Vector3(0.0, iy - 0.12, -hd + 0.38), Vector3(7.2, 0.036, 0.46), m_wood_l, false, false)
		for gi in range(18):
			var gx := -3.35 + float(gi) * 0.39
			var col: Color = goods_palette[(ry * 5 + gi * 3) % goods_palette.size()]
			if ry < 2 or gi % 2 == 0:
				var gh := 0.18 + float((ry * 5 + gi) % 3) * 0.04
				snack_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.24, gh, 0.20)), Vector3(gx, iy - 0.10 + gh * 0.5, -hd + 0.46)))
				snack_cols.append(col)
			else:
				var ch := 0.17 + float(gi % 3) * 0.04
				drink_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.11, ch, 0.11)), Vector3(gx - 0.05, iy - 0.10 + ch * 0.5, -hd + 0.48)))
				drink_cols.append(col)
				drink_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.11, ch, 0.11)), Vector3(gx + 0.07, iy - 0.10 + ch * 0.5, -hd + 0.44)))
				drink_cols.append(goods_palette[(ry * 2 + gi + 3) % goods_palette.size()])
	_create_colored_box_multimesh("CafeGroceryBoxesMM", snack_xforms, snack_cols, 0.56)
	_create_colored_cyl_multimesh("CafeGroceryBottlesMM", drink_xforms, drink_cols, 0.26)

	_register_interactable("drink_cafe", "[E] Uống cà phê đá & Giao lưu quân dân (+30 Thể lực)", Vector3(0.0, 1.08, bar_z + 0.35), 2.8)
	_register_activity_slot("barista", "barista", Vector3(0.0, 0.0, -3.65), PI)

	# 4. 3 Cozy Vietnamese Iced-Tea / Coffee Tables & Wooden Stools (4m clear center aisle!)
	var tables: Array[Dictionary] = [
		{"pos": Vector3(-3.35, 0.0, -0.35), "slot": "table_1", "slot_pos": Vector3(-3.35, 0.0,  0.33), "yaw": 0.0},
		{"pos": Vector3(-3.35, 0.0,  2.05), "slot": "table_2", "slot_pos": Vector3(-3.35, 0.0,  2.73), "yaw": 0.0},
		{"pos": Vector3( 3.30, 0.0,  0.65), "slot": "table_3", "slot_pos": Vector3( 3.30, 0.0,  1.33), "yaw": 0.0},
	]
	for t: Dictionary in tables:
		var tp: Vector3 = t["pos"]
		_add_box(tp + Vector3(0.0, 0.64, 0.0), Vector3(0.90, 0.06, 0.90), m_wood_l, true, true)
		for lx: float in [-0.37, 0.37]:
			for lz: float in [-0.37, 0.37]:
				_add_box(tp + Vector3(lx, 0.32, lz), Vector3(0.06, 0.64, 0.06), m_wood, false, true)
		# Iced coffee & hot steaming porcelain tea/coffee cups + straws + napkin box!
		_add_cylinder(tp + Vector3(-0.18, 0.74, -0.14), 0.040, 0.034, 0.14, m_coffee, false, false)
		_add_cylinder(tp + Vector3(-0.17, 0.83, -0.14), 0.005, 0.005, 0.08, m_white, false, false)
		_add_cylinder(tp + Vector3( 0.18, 0.71,  0.14), 0.044, 0.036, 0.08, m_white, false, false)
		_add_cylinder(tp + Vector3( 0.18, 0.75,  0.14), 0.038, 0.036, 0.012, m_tea, false, false)
		_add_steam_puffs(tp + Vector3(0.18, 0.77, 0.14), m_steam, 2)
		_add_box(tp + Vector3(0.0, 0.71, -0.20), Vector3(0.14, 0.07, 0.10), m_white, false, false)
		# 3 low wooden cafe stools around each table
		_build_stool(tp + Vector3(0.0, 0.0, -0.68), m_wood, m_wood_l)
		_build_stool(tp + Vector3(0.0, 0.0,  0.68), m_wood, m_wood_l)
		_build_stool(tp + Vector3(-0.68 if tp.x < 0.0 else 0.68, 0.0, 0.0), m_wood, m_wood_l)
		_register_activity_slot(String(t["slot"]), "drink_tea", t["slot_pos"], float(t["yaw"]), 0.445)

	# Extra Cafe serving/strolling slots AFTER Wave 1 table_1..3 slots (preserves Sit & Chill binding!)
	_register_activity_slot("serve_table_1", "talk_pair", Vector3(-2.30, 0.0, -0.35), PI * 0.5, 0.0)
	_register_activity_slot("serve_table_3", "talk_pair", Vector3( 2.25, 0.0,  0.65), -PI * 0.5, 0.0)
	_register_activity_slot("counter_chat", "idle", Vector3(0.85, 0.0, -1.75), 0.0, 0.0)

	# Wall Cafe Community Notice & Specials Board + lush tropical potted plants in café corners
	_build_duty_roster_board(Vector3(hw - 0.05, 1.98, -1.65), -PI * 0.5, 1.55, 0.96, m_wood, m_white, m_dado, m_red)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 4.65, 0.0,  3.65), 0.95)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-4.65, 0.0,  3.65), 0.95)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-4.65, 0.0, -3.55), 0.85)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 4.65, 0.0, -3.55), 0.85)

	# 5. Spinning 3-Blade Ceiling Fan + 4 Warm Bamboo/Paper Hanging Lanterns + Bright Warm-White Fill Lights!
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, h, 0.35), m_wood, m_gold))
	for lp: Vector3 in [
		Vector3(-3.35, 2.50, -0.35),
		Vector3(-3.35, 2.50,  2.05),
		Vector3( 3.30, 2.50,  0.65),
		Vector3( 0.00, 2.55, bar_z),
	]:
		_add_cylinder(lp + Vector3(0.0, 0.45, 0.0), 0.010, 0.010, 0.88, m_wood, false, false)
		_add_cylinder(lp + Vector3(0.0, 0.16, 0.0), 0.10, 0.13, 0.04, m_wood, false, false)
		_add_cylinder(lp, 0.16, 0.16, 0.28, m_lantern, false, false)
		_add_cylinder(lp + Vector3(0.0, -0.15, 0.0), 0.12, 0.09, 0.035, m_wood, false, false)
		_add_cylinder(lp + Vector3(0.0, -0.24, 0.0), 0.018, 0.025, 0.12, m_red, false, false)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-1.4, h - 0.50, -0.55), Color(0.99, 0.97, 0.92), 1.25, 14.0, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 1.9, h - 0.50,  1.05), Color(0.99, 0.97, 0.92), 1.15, 13.0, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.20, -2.55), Color(0.99, 0.96, 0.88), 0.65, 11.5, 1.05)


# ==============================================================================
# VARIANT 6: TRAM THU MUA HAI SAN AU TAU ("seafood_house", 13m x 9m x 3.8m)
# ==============================================================================
func _build_seafood_house() -> void:
	var w := 13.0
	var d := 9.0
	var h := 3.8
	var hw := w * 0.5
	var hd := d * 0.5

	var sf_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.74, 0.84, 0.90),
		Color(0.93, 0.97, 0.99),
		0.60,
		0.26,
		0.05
	)
	if sf_env != null and sf_env.environment != null:
		sf_env.environment.ambient_light_energy = 0.60
		sf_env.environment.ambient_light_color = Color(0.93, 0.97, 0.99)

	# 100% PBR Maritime Fish-House Materials (Wet-Sheen Coastal Concrete Floor!)
	var m_floor := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.76, 0.80, 0.82), Vector3(0.45, 0.45, 0.45), 0.55, 0.25)
	var m_drain := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.32, 0.36, 0.38), Vector3(0.80, 0.80, 0.80), 0.45, 0.40, 0.55)
	var m_wall := InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.89, 0.91, 0.93), Vector3(0.36, 0.36, 0.36), 0.26, 0.82)
	var m_dado := InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.56, 0.76, 0.86), Vector3(0.80, 0.80, 0.80), 0.36, 0.30)
	var m_ceil := InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.84, 0.87, 0.90), Vector3(0.30, 0.30, 0.30), 0.22, 0.88)
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_steel_frame := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.30, 0.38, 0.46), Vector3(0.50, 0.50, 0.50), 0.35, 0.45, 0.45)
	var m_crate_blue := _gloss_mat("sf_crate_blue", Color(0.12, 0.44, 0.78), 0.42, 0.0)
	var m_crate_orange := _gloss_mat("sf_crate_orange", Color(0.90, 0.42, 0.14), 0.44, 0.0)
	var m_ice := _gloss_mat("sf_ice", Color(0.88, 0.96, 1.0), 0.16, 0.06)
	var m_tuna := _gloss_mat("sf_tuna", Color(0.38, 0.54, 0.70), 0.20, 0.52)
	var m_rope := InteriorVisualUtils.make_fabric_mat(Color(0.78, 0.66, 0.40), 0.94)
	var m_net := InteriorVisualUtils.make_fabric_mat(Color(0.14, 0.50, 0.36), 0.92)
	var m_buoy := _gloss_mat("sf_buoy", Color(0.96, 0.40, 0.12), 0.36, 0.0)
	var m_wood := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.76, 0.58, 0.40), Vector3(0.55, 0.55, 0.55), 0.55, 0.74)
	var m_white := _gloss_mat("sf_white", Color(0.96, 0.97, 0.98), 0.36, 0.0)
	var m_red := _gloss_mat("sf_red", Color(0.86, 0.16, 0.14), 0.45, 0.0)
	var m_lamp := InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.99, 1.0), Color(0.94, 0.98, 1.0), 2.3)

	# 1. Sealed Industrial Fish-House Shell + Floor Drain + Overhead Steel Beams + Harbor Windows!
	_build_room_shell(w, d, h, m_floor, m_wall, m_ceil, m_dado)
	_add_box(Vector3(0.0, 0.62, -hd + 0.024), Vector3(w - 0.1, 1.24, 0.048), m_dado, false, false)
	_add_box(Vector3(-hw + 0.024, 0.62, 0.0), Vector3(0.048, 1.24, d - 0.1), m_dado, false, false)
	_add_box(Vector3( hw - 0.024, 0.62, 0.0), Vector3(0.048, 1.24, d - 0.1), m_dado, false, false)
	_add_box(Vector3(0.0, 0.008, -0.45), Vector3(0.32, 0.016, d - 2.2), m_drain, false, false)
	for bz: float in [-2.6, 0.0, 2.6]:
		_add_box(Vector3(0.0, h - 0.18, bz), Vector3(w - 0.2, 0.22, 0.18), m_steel_frame, false, false)

	# Wide Open Harbor-View Windows (view_variant = 2, fishing port horizon!)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(-hw + 0.02, 2.15, -0.35), PI * 0.5, 3.20, 1.42,
		Color(0.85, 0.92, 0.96), 2, true, false, true, m_steel_frame
	)
	InteriorVisualUtils.add_scenic_window(
		_room_root, Vector3(hw - 0.02, 2.15, -0.35), -PI * 0.5, 3.20, 1.42,
		Color(0.85, 0.92, 0.96), 2, true, false, true, m_steel_frame
	)

	# 2. Verified Forward-Facing SpawnPoint & South Exit Door (-basis.z = North straight toward Weighing Scale!)
	_spawn_point.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, hd - 1.90))
	_build_exit_door(Vector3(0.0, 0.0, hd - 0.05), 1.80, 2.30, m_steel_frame, m_steel)

	# 3. North-Center: Platform Scale & Hanging Dial Weighing Scale ("inspect_seafood")
	var sc_pos := Vector3(-0.35, 0.0, -2.25)
	_add_box(sc_pos + Vector3(0.0, 0.09, 0.0), Vector3(1.26, 0.18, 1.26), m_steel, true, true)
	_add_box(sc_pos + Vector3(0.0, 0.85, -0.58), Vector3(0.14, 1.48, 0.12), m_crate_blue, true, true)
	# Big circular white platform scale dial facing South (+Z)
	_add_cylinder(sc_pos + Vector3(0.0, 1.62, -0.54), 0.29, 0.29, 0.08, m_crate_blue, false, true).rotation.x = PI * 0.5
	_add_cylinder(sc_pos + Vector3(0.0, 1.62, -0.50), 0.25, 0.25, 0.02, m_white, false, false).rotation.x = PI * 0.5
	_add_box(sc_pos + Vector3(0.04, 1.68, -0.48), Vector3(0.028, 0.19, 0.015), m_red, false, false)
	# Overhead Hanging Dial Scale (Can Treo) + stainless chain + tray + hero silvery tuna!
	_add_cylinder(sc_pos + Vector3(0.0, 3.02, 0.08), 0.018, 0.018, 1.40, m_steel, false, false)
	_add_cylinder(sc_pos + Vector3(0.0, 2.26, 0.08), 0.18, 0.18, 0.08, m_crate_orange, false, true).rotation.x = PI * 0.5
	_add_cylinder(sc_pos + Vector3(0.0, 2.26, 0.125), 0.14, 0.14, 0.015, m_white, false, false).rotation.x = PI * 0.5
	_add_box(sc_pos + Vector3(0.02, 2.30, 0.135), Vector3(0.018, 0.11, 0.01), m_red, false, false)
	_add_cylinder(sc_pos + Vector3(0.0, 1.80, 0.08), 0.012, 0.012, 0.68, m_steel, false, false)
	_add_cylinder(sc_pos + Vector3(0.0, 1.42, 0.08), 0.36, 0.28, 0.06, m_steel, false, true)
	# Hero fresh tuna on platform scale
	var hero_tuna := MeshInstance3D.new()
	hero_tuna.mesh = _build_tuna_mesh(m_tuna)
	hero_tuna.position = sc_pos + Vector3(0.0, 0.28, 0.06)
	hero_tuna.scale = Vector3.ONE * 1.38
	hero_tuna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_room_root.add_child(hero_tuna)

	_register_interactable("inspect_seafood", "[E] Kiểm tra sản lượng hải sản & tiếp tế ngư dân", sc_pos + Vector3(0.0, 1.05, 0.25), 2.9)
	_register_activity_slot("weigh_station", "weigh_fish", sc_pos + Vector3(0.0, 0.0, 1.25), 0.0)

	# 4. West Wing: Shiny Stainless Sorting Tables + Blue/Orange Ice Crates Packed w/ MultiMesh Tuna & Squid!
	# Main shiny stainless sorting table along NW wall
	_build_stainless_table(Vector3(-4.25, 0.0, -hd + 0.56), Vector3(2.90, 0.88, 0.78), m_steel)
	# Secondary stainless wash/fillet table SW
	_build_stainless_table(Vector3(-4.35, 0.0, 3.15), Vector3(2.20, 0.86, 0.76), m_steel)

	var crate_positions: Array[Vector3] = [
		Vector3(-4.85, 0.0, -2.55), Vector3(-3.65, 0.0, -2.55),
		Vector3(-4.85, 0.0, -0.45), Vector3(-3.65, 0.0, -0.45),
		Vector3(-4.85, 0.0,  1.65), Vector3(-3.65, 0.0,  1.65),
	]
	var tuna_xforms: Array[Transform3D] = []
	var tuna_cols := PackedColorArray()
	var squid_xforms: Array[Transform3D] = []
	var squid_cols := PackedColorArray()

	for ci in range(crate_positions.size()):
		var cp: Vector3 = crate_positions[ci]
		var c_mat: Material = m_crate_blue if ci % 2 == 0 else m_crate_orange
		_add_box(cp + Vector3(0.0, 0.28, 0.0), Vector3(0.96, 0.56, 0.72), c_mat, true, true)
		_add_box(cp + Vector3(0.0, 0.535, 0.0), Vector3(0.86, 0.08, 0.62), m_ice, false, false)

		# Pack silvery tuna & pink/ivory squid cleanly into each ice crate
		for fi in range(3):
			var fx := -0.22 + float(fi) * 0.21
			var fz := -0.10 + float((ci + fi) % 2) * 0.18
			var fyaw := 0.25 + float(fi) * 0.55 - float(ci) * 0.22
			var fsc := 0.64 + float(fi % 2) * 0.14
			var basis_f := Basis(Vector3.UP, fyaw).scaled(Vector3.ONE * fsc)
			if (ci + fi) % 3 == 2:
				squid_xforms.append(Transform3D(basis_f, cp + Vector3(fx, 0.60, fz)))
				squid_cols.append(Color(0.96, 0.86, 0.84) if fi % 2 == 0 else Color(0.92, 0.78, 0.78))
			else:
				tuna_xforms.append(Transform3D(basis_f, cp + Vector3(fx, 0.605, fz)))
				tuna_cols.append(Color(0.48, 0.66, 0.82) if (ci + fi) % 2 == 0 else Color(0.88, 0.42, 0.34))

	# Also place 2 fresh tuna & 2 fresh squid right on the NW stainless sorting table!
	tuna_xforms.append(Transform3D(Basis(Vector3.UP, 0.18).scaled(Vector3.ONE * 0.92), Vector3(-4.75, 0.94, -hd + 0.56)))
	tuna_cols.append(Color(0.46, 0.64, 0.82))
	tuna_xforms.append(Transform3D(Basis(Vector3.UP, -0.25).scaled(Vector3.ONE * 0.85), Vector3(-3.80, 0.94, -hd + 0.54)))
	tuna_cols.append(Color(0.90, 0.44, 0.34))
	squid_xforms.append(Transform3D(Basis(Vector3.UP, 0.80).scaled(Vector3.ONE * 0.82), Vector3(-3.20, 0.93, -hd + 0.58)))
	squid_cols.append(Color(0.96, 0.88, 0.86))

	_create_custom_multimesh("SeafoodTunaMM", _build_tuna_mesh(null), tuna_xforms, tuna_cols, 0.22, 0.45)
	_create_custom_multimesh("SeafoodSquidMM", _build_squid_mesh(null), squid_xforms, squid_cols, 0.32, 0.08)

	_register_activity_slot("crate_sort", "sort_fish", Vector3(-2.45, 0.0, 0.25), PI * 0.5)

	# 5. NE Wall: Crisp Maritime Seafood Price Board ("seafood_price_board.png") + Clerk Desk
	InteriorVisualUtils.add_framed_artwork(
		_room_root, Vector3(3.45, 2.25, -hd + 0.04), 0.0, Vector2(2.80, 1.40),
		"interiors/civilian/seafood_price_board.png", m_steel_frame, 0.06
	)
	_add_box(Vector3(3.45, 0.42, -3.45), Vector3(1.68, 0.84, 0.74), m_wood, true, true)
	_add_box(Vector3(3.25, 0.865, -3.42), Vector3(0.44, 0.035, 0.32), m_white, false, false)
	_add_cylinder(Vector3(3.92, 0.96, -3.44), 0.12, 0.10, 0.22, m_crate_blue, false, false)

	# 6. East/SE Wing: Coiled Fishing Ropes, Hanging Green Nets along Wall, Buoys & Fisherman Bench
	_add_box(Vector3(5.20, 0.08, -1.15), Vector3(1.45, 0.16, 1.85), m_wood, true, true)
	for rz: float in [-1.55, -0.75]:
		for ry: float in [0.24, 0.40, 0.56]:
			_add_cylinder(Vector3(5.20, ry, rz), 0.34, 0.36, 0.14, m_rope, false, true)

	# Green fishing nets draped cleanly along East wall pegs + folded net mound + orange marine buoys!
	for nz: float in [1.95, 2.70, 3.45]:
		_add_cylinder(Vector3(hw - 0.12, 2.30, nz), 0.025, 0.025, 0.22, m_steel, false, false).rotation.z = PI * 0.5
		_add_cylinder(Vector3(hw - 0.16, 1.56, nz), 0.14, 0.26, 1.44, m_net, false, true)
	_add_box(Vector3(5.35, 0.32, 0.85), Vector3(1.15, 0.64, 1.35), m_net, true, true)
	for bp: Vector3 in [Vector3(5.15, 0.74, 0.55), Vector3(5.52, 0.74, 0.95), Vector3(5.10, 0.74, 1.25)]:
		_add_sphere(bp, 0.16, m_buoy, true)

	# Fisherman rest bench & thermos
	_add_box(Vector3(4.15, 0.44, 2.25), Vector3(1.75, 0.08, 0.48), m_wood, true, true)
	_add_box(Vector3(3.45, 0.22, 2.25), Vector3(0.10, 0.44, 0.44), m_steel_frame, false, true)
	_add_box(Vector3(4.85, 0.22, 2.25), Vector3(0.10, 0.44, 0.44), m_steel_frame, false, true)
	_add_cylinder(Vector3(4.72, 0.63, 2.25), 0.065, 0.072, 0.30, m_red, false, false)
	_register_activity_slot("fisherman_chat", "sit_talk", Vector3(4.00, 0.0, 2.25), 0.0, 0.48)
	_register_activity_slot("desk_log", "idle", Vector3(3.45, 0.0, -2.55), 0.0, 0.0)
	_build_duty_roster_board(Vector3(-2.85, 2.25, -hd + 0.05), 0.0, 1.75, 1.02, m_steel_frame, m_white, m_crate_blue, m_crate_orange)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.15, 0.0, hd - 0.72), 0.88)

	# 7. Spinning Ceiling Fan + Industrial Dome Fixtures + Bright Unshadowed Fill Lights (Metal 60 FPS!)
	_ceiling_fans.append(InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(0.0, h, 0.85), m_steel, m_crate_blue))
	for lx: float in [-3.0, 3.0]:
		InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(lx, h, -0.75), Color(0.97, 0.99, 1.0), 0.34, 2.2)
	InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(0.0, h, 2.15), Color(0.97, 0.99, 1.0), 0.30, 2.0)

	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-2.9, h - 0.52, -0.65), Color(0.96, 0.99, 1.0), 1.25, 14.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 2.9, h - 0.52, -0.65), Color(0.96, 0.99, 1.0), 1.25, 14.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.0, 2.25,  2.20), Color(0.95, 0.98, 1.0), 0.62, 13.0, 1.05)


func _build_duty_roster_board(
	pos: Vector3,
	rot_y: float,
	bw: float,
	bh: float,
	m_frame: Material,
	m_board: Material,
	m_header: Material,
	m_accent: Material
) -> void:
	# Compact wall-mounted duty-roster / schedule board (cast_shadow = OFF, zero draw bloat!)
	var brd := Node3D.new()
	brd.name = "WallDutyRosterBoard"
	brd.position = pos
	brd.rotation.y = rot_y
	_room_root.add_child(brd)
	_add_box_to(brd, Vector3(0.0, 0.0, 0.0), Vector3(bw, bh, 0.04), m_frame, false, false)
	_add_box_to(brd, Vector3(0.0, 0.0, 0.022), Vector3(bw - 0.10, bh - 0.10, 0.015), m_board, false, false)
	_add_box_to(brd, Vector3(0.0, bh * 0.36, 0.032), Vector3(bw - 0.14, bh * 0.16, 0.010), m_header, false, false)
	for ri in range(3):
		var ry := bh * 0.14 - float(ri) * (bh * 0.22)
		_add_box_to(brd, Vector3(0.0, ry, 0.032), Vector3(bw - 0.22, 0.022, 0.008), m_frame, false, false)
	for ci in range(3):
		var cx := -bw * 0.28 + float(ci) * (bw * 0.28)
		_add_box_to(brd, Vector3(cx, -bh * 0.08, 0.034), Vector3(bw * 0.20, bh * 0.16, 0.008), m_accent if ci == 0 else m_header, false, false)


func _add_steam_puffs(base_pos: Vector3, m_steam: Material, count: int = 2) -> void:
	# Lightweight animated rising steam puffs above hot coffee/tea cups (zero GPU particles!)
	for i in range(count):
		var mi := _add_sphere(base_pos + Vector3(0.0, float(i) * 0.08, 0.0), 0.026, m_steam, false)
		mi.name = "SteamPuff_%d" % _steam_puffs.size()
		mi.set_meta("no_batch", true)
		_steam_puffs.append({
			"node": mi,
			"base_pos": base_pos,
			"phase": float(i) / maxf(float(count), 1.0) + float(_steam_puffs.size() % 5) * 0.17,
			"speed": 0.42 + float(i % 2) * 0.08,
		})


# ==============================================================================
# SPECIALTY SCULPTED PROP BUILDERS & CPU LED BOARD FACTORY
# ==============================================================================
func _build_ferry_led_screen(
	parent: Node3D,
	screen_name: String,
	quad_size: Vector2,
	local_pos: Vector3,
	yaw: float
) -> void:
	_ferry_led_bg = _build_ferry_led_board_bg()
	_ferry_led_img = Image.create(FERRY_LED_W, FERRY_LED_H, false, Image.FORMAT_RGBA8)
	_ferry_led_img.copy_from(_ferry_led_bg)
	_ferry_led_tex = ImageTexture.create_from_image(_ferry_led_img)

	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color.WHITE
	smat.albedo_texture = _ferry_led_tex
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_ferry_led_mat = smat
	_owned_materials.append(smat)
	_owned_textures.append(_ferry_led_tex)

	var qm := QuadMesh.new()
	qm.size = quad_size
	qm.material = smat

	var mi := MeshInstance3D.new()
	mi.name = screen_name + "_Quad"
	mi.set_meta("no_batch", true)
	mi.mesh = qm
	mi.position = local_pos
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_owned_screen_meshes.append(mi)


func _build_hospital_bed(pos: Vector3, m_steel: Material, m_sheet: Material, m_blanket: Material, cast_shadow: bool = true) -> void:
	_add_box(pos + Vector3(0.0, 0.34, 0.0), Vector3(2.06, 0.14, 1.04), m_steel, true, cast_shadow)
	_add_box(pos + Vector3(0.0, 0.50, 0.0), Vector3(1.98, 0.20, 0.96), m_sheet, false, cast_shadow)
	# Neatly folded medical blanket across lower half + plump pillow
	_add_box(pos + Vector3(-0.28, 0.615, 0.0), Vector3(1.16, 0.045, 0.96), m_blanket, false, false)
	_add_box(pos + Vector3( 0.72, 0.655, 0.0), Vector3(0.38, 0.125, 0.60), m_sheet, false, false)
	# Stainless head/foot frames, protective side rails & legs
	_add_box(pos + Vector3( 0.98, 0.68, 0.0), Vector3(0.055, 0.80, 1.02), m_steel, false, cast_shadow)
	_add_box(pos + Vector3(-0.98, 0.56, 0.0), Vector3(0.055, 0.56, 1.02), m_steel, false, cast_shadow)
	for sz: float in [-0.50, 0.50]:
		_add_box(pos + Vector3(0.18, 0.64, sz), Vector3(0.95, 0.035, 0.03), m_steel, false, false)
	for lx: float in [-0.94, 0.94]:
		for lz: float in [-0.46, 0.46]:
			_add_cylinder(pos + Vector3(lx, 0.17, lz), 0.028, 0.028, 0.34, m_steel, false, cast_shadow)


func _build_iv_drip_stand(pos: Vector3, m_steel: Material, m_saline: Material, cast_shadow: bool = true) -> void:
	# 4-prong wheeled stainless base + upright pole + top cross-hook + clear saline IV bag & tubing!
	_add_box(pos + Vector3(0.0, 0.04, 0.0), Vector3(0.46, 0.035, 0.05), m_steel, false, false)
	_add_box(pos + Vector3(0.0, 0.04, 0.0), Vector3(0.05, 0.035, 0.46), m_steel, false, false)
	_add_cylinder(pos + Vector3(0.0, 1.00, 0.0), 0.016, 0.022, 1.92, m_steel, false, cast_shadow)
	_add_box(pos + Vector3(0.0, 1.94, 0.0), Vector3(0.32, 0.022, 0.022), m_steel, false, false)
	# Clear saline infusion bag hanging on hook + drip chamber
	_add_box(pos + Vector3(-0.12, 1.76, 0.0), Vector3(0.095, 0.22, 0.045), m_saline, false, false)
	_add_cylinder(pos + Vector3(-0.12, 1.56, 0.0), 0.012, 0.012, 0.14, m_saline, false, false)
	_add_cylinder(pos + Vector3( 0.12, 1.78, 0.0), 0.036, 0.036, 0.16, m_saline, false, false)


func _build_student_desk_pair_sized(
	pos: Vector3,
	desk_w: float,
	desk_d: float,
	desk_h: float,
	bench_h: float,
	m_wood: Material,
	m_wood_d: Material,
	m_steel: Material,
	m_paper: Material,
	m_book_a: Material,
	m_book_b: Material
) -> void:
	# Configurable 2-seat Vietnamese classroom desk (Primary 1.56m or Middle School 2.04m)
	var half_w := desk_w * 0.5
	var seat_off := desk_w * 0.24
	_add_box(pos + Vector3(0.0, desk_h, 0.0), Vector3(desk_w, 0.05, desk_d), m_wood, true, false)
	_add_box(pos + Vector3(0.0, desk_h - 0.14, -0.02), Vector3(desk_w - 0.10, 0.18, desk_d - 0.08), m_wood_d, false, false)
	for lx: float in [-(half_w - 0.08), (half_w - 0.08)]:
		_add_box(pos + Vector3(lx, desk_h * 0.5, 0.0), Vector3(0.05, desk_h, desk_d - 0.06), m_steel, false, false)
	for sx: float in [-seat_off, seat_off]:
		_add_box(pos + Vector3(sx, desk_h + 0.035, 0.03), Vector3(0.32, 0.016, 0.22), m_paper, false, false)
		_add_box(pos + Vector3(sx + 0.22, desk_h + 0.045, -0.06), Vector3(0.18, 0.034, 0.24), m_book_a if sx < 0.0 else m_book_b, false, false)
		_add_box(pos + Vector3(sx - 0.20, desk_h + 0.040, -0.14), Vector3(0.16, 0.024, 0.05), m_wood_d, false, false)
	_add_box(pos + Vector3(half_w + 0.04, desk_h - 0.22, 0.0), Vector3(0.11, 0.30, 0.24), m_book_a, false, false)
	var bench_z := desk_d * 0.5 + 0.21
	_add_box(pos + Vector3(0.0, bench_h, bench_z), Vector3(desk_w - 0.06, 0.05, 0.30), m_wood, true, false)
	_add_box(pos + Vector3(0.0, bench_h + 0.24, bench_z + 0.13), Vector3(desk_w - 0.06, 0.16, 0.04), m_wood, false, false)
	for lx: float in [-(half_w - 0.12), (half_w - 0.12)]:
		_add_box(pos + Vector3(lx, bench_h * 0.5, bench_z), Vector3(0.05, bench_h, 0.26), m_steel, false, false)


func _build_acoustic_guitar(
	pos: Vector3,
	m_spruce: Material,
	m_rosewood: Material,
	m_black: Material,
	m_steel: Material,
	m_gold: Material
) -> void:
	var g := Node3D.new()
	g.name = "AcousticGuitarProp"
	g.position = pos
	g.rotation.y = 0.28
	_room_root.add_child(g)

	# Sleek black A-frame guitar stand
	_add_box_to(g, Vector3(-0.18, 0.24,  0.07), Vector3(0.03, 0.48, 0.03), m_black, false, true)
	_add_box_to(g, Vector3( 0.18, 0.24,  0.07), Vector3(0.03, 0.48, 0.03), m_black, false, true)
	_add_box_to(g, Vector3( 0.00, 0.25, -0.16), Vector3(0.03, 0.52, 0.03), m_black, false, true)
	_add_box_to(g, Vector3( 0.00, 0.10,  0.09), Vector3(0.32, 0.03, 0.10), m_black, false, false)

	var body_root := Node3D.new()
	body_root.position = Vector3(0.0, 0.13, 0.03)
	body_root.rotation.x = -0.18
	g.add_child(body_root)

	# Acoustic figure-8 spruce body + mahogany dark rim binding (lower bout, waist, upper bout)
	var lower_rim := _add_cylinder_to(body_root, Vector3(0.0, 0.21, -0.004), 0.215, 0.215, 0.112, m_rosewood, false, true)
	lower_rim.rotation.x = PI * 0.5
	var lower_top := _add_cylinder_to(body_root, Vector3(0.0, 0.21,  0.006), 0.202, 0.202, 0.104, m_spruce, false, true)
	lower_top.rotation.x = PI * 0.5
	var upper_rim := _add_cylinder_to(body_root, Vector3(0.0, 0.47, -0.004), 0.160, 0.160, 0.108, m_rosewood, false, true)
	upper_rim.rotation.x = PI * 0.5
	var upper_top := _add_cylinder_to(body_root, Vector3(0.0, 0.47,  0.006), 0.148, 0.148, 0.100, m_spruce, false, true)
	upper_top.rotation.x = PI * 0.5

	# Gold inlaid rosette ring + dark acoustic soundhole + rosewood bridge & bone saddle
	_add_cylinder_to(body_root, Vector3(0.0, 0.40, 0.059), 0.068, 0.068, 0.006, m_gold, false, false).rotation.x = PI * 0.5
	_add_cylinder_to(body_root, Vector3(0.0, 0.40, 0.063), 0.056, 0.056, 0.006, m_black, false, false).rotation.x = PI * 0.5
	_add_box_to(body_root, Vector3(0.0, 0.21, 0.063), Vector3(0.15, 0.036, 0.016), m_rosewood, false, false)
	_add_box_to(body_root, Vector3(0.0, 0.215, 0.072), Vector3(0.085, 0.006, 0.008), m_steel, false, false)
	# Teardrop dark pickguard next to soundhole
	_add_box_to(body_root, Vector3(0.095, 0.32, 0.060), Vector3(0.065, 0.11, 0.004), m_rosewood, false, false)

	# Mahogany neck, dark fretboard, metallic fret wires, headstock & 6 brass tuning pegs + 6 taut strings!
	_add_box_to(body_root, Vector3(0.0, 0.80, 0.024), Vector3(0.056, 0.58, 0.032), m_rosewood, false, true)
	_add_box_to(body_root, Vector3(0.0, 0.78, 0.044), Vector3(0.050, 0.62, 0.010), m_black, false, false)
	for fi in range(10):
		var fy := 0.52 + float(fi) * 0.052
		_add_box_to(body_root, Vector3(0.0, fy, 0.051), Vector3(0.048, 0.004, 0.004), m_steel, false, false)
	# Headstock + 6 brass tuning pegs (3 per side)
	_add_box_to(body_root, Vector3(0.0, 1.15, 0.018), Vector3(0.084, 0.15, 0.026), m_rosewood, false, true)
	for sx: float in [-0.052, 0.052]:
		for pi in range(3):
			var py := 1.10 + float(pi) * 0.044
			_add_cylinder_to(body_root, Vector3(sx, py, 0.018), 0.008, 0.008, 0.032, m_gold, false, false).rotation.z = PI * 0.5
	# 6 Fine taut steel guitar strings from bridge to nut
	for si in range(6):
		var sx := -0.020 + float(si) * 0.008
		_add_box_to(body_root, Vector3(sx, 0.65, 0.060), Vector3(0.0022, 0.88, 0.0022), m_steel, false, false)


func _build_waiting_bench(pos: Vector3, m_steel: Material, m_pad: Material) -> void:
	_add_box(pos + Vector3(0.0, 0.42, 0.0), Vector3(2.86, 0.06, 0.52), m_steel, true, true)
	for sx: float in [-0.90, 0.0, 0.90]:
		_add_box(pos + Vector3(sx, 0.465, -0.01), Vector3(0.76, 0.05, 0.44), m_pad, false, true)
		_add_box(pos + Vector3(sx, 0.74, 0.23), Vector3(0.76, 0.38, 0.055), m_pad, false, true)
	for ax: float in [-1.38, -0.45, 0.45, 1.38]:
		_add_box(pos + Vector3(ax, 0.56, 0.0), Vector3(0.05, 0.22, 0.46), m_steel, false, false)
	for lx: float in [-1.26, 0.0, 1.26]:
		_add_box(pos + Vector3(lx, 0.21, 0.0), Vector3(0.08, 0.42, 0.48), m_steel, false, true)


func _build_stainless_table(pos: Vector3, sz: Vector3, m_steel: Material) -> void:
	_add_box(pos + Vector3(0.0, sz.y - 0.035, 0.0), Vector3(sz.x, 0.07, sz.z), m_steel, true, true)
	_add_box(pos + Vector3(0.0, 0.22, 0.0), Vector3(sz.x - 0.14, 0.04, sz.z - 0.14), m_steel, false, false)
	for lx: float in [-sz.x * 0.46, sz.x * 0.46]:
		for lz: float in [-sz.z * 0.42, sz.z * 0.42]:
			_add_cylinder(pos + Vector3(lx, sz.y * 0.48, lz), 0.028, 0.028, sz.y - 0.04, m_steel, false, true)


## Streamlined sculpted 3D Ocean Tuna ArrayMesh for zero-bloat MultiMesh seafood crates!
func _build_tuna_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each Vector3 holds (x_pos, z_half_width, y_half_height)
	var rings: Array[Vector3] = [
		Vector3( 0.34, 0.006, 0.008),
		Vector3( 0.22, 0.052, 0.076),
		Vector3( 0.06, 0.074, 0.106),
		Vector3(-0.12, 0.056, 0.082),
		Vector3(-0.26, 0.020, 0.030),
		Vector3(-0.38, 0.008, 0.115),
	]
	var segs := 8
	for ri in range(rings.size() - 1):
		var r0: Vector3 = rings[ri]
		var r1: Vector3 = rings[ri + 1]
		for si in range(segs):
			var a0 := float(si) * TAU / float(segs)
			var a1 := float((si + 1) % segs) * TAU / float(segs)
			var p00 := Vector3(r0.x, sin(a0) * r0.z, cos(a0) * r0.y)
			var p01 := Vector3(r0.x, sin(a1) * r0.z, cos(a1) * r0.y)
			var p10 := Vector3(r1.x, sin(a0) * r1.z, cos(a0) * r1.y)
			var p11 := Vector3(r1.x, sin(a1) * r1.z, cos(a1) * r1.y)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var mesh := st.commit()
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


## Streamlined sculpted 3D Coastal Squid ArrayMesh for MultiMesh seafood crates!
func _build_squid_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each Vector3 holds (x_pos, z_half_width, y_half_height)
	var rings: Array[Vector3] = [
		Vector3( 0.28, 0.006, 0.006),
		Vector3( 0.18, 0.095, 0.022),  # Lateral squid diamond fins
		Vector3( 0.06, 0.048, 0.044),
		Vector3(-0.12, 0.052, 0.048),  # Mantle body
		Vector3(-0.22, 0.036, 0.034),  # Head collar
		Vector3(-0.36, 0.018, 0.016),  # Tapered tentacle bundle
	]
	var segs := 8
	for ri in range(rings.size() - 1):
		var r0: Vector3 = rings[ri]
		var r1: Vector3 = rings[ri + 1]
		for si in range(segs):
			var a0 := float(si) * TAU / float(segs)
			var a1 := float((si + 1) % segs) * TAU / float(segs)
			var p00 := Vector3(r0.x, sin(a0) * r0.z, cos(a0) * r0.y)
			var p01 := Vector3(r0.x, sin(a1) * r0.z, cos(a1) * r0.y)
			var p10 := Vector3(r1.x, sin(a0) * r1.z, cos(a0) * r1.y)
			var p11 := Vector3(r1.x, sin(a1) * r1.z, cos(a1) * r1.y)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var mesh := st.commit()
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


func _create_colored_box_multimesh(
	node_name: String,
	xforms: Array[Transform3D],
	colors: PackedColorArray,
	rough: float = 0.62
) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	_create_custom_multimesh(node_name, bm, xforms, colors, rough, 0.0)


func _create_colored_cyl_multimesh(
	node_name: String,
	xforms: Array[Transform3D],
	colors: PackedColorArray,
	rough: float = 0.28
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.50
	cm.height = 1.0
	cm.radial_segments = 10
	_create_custom_multimesh(node_name, cm, xforms, colors, rough, 0.12)


func _create_custom_multimesh(
	node_name: String,
	mesh: Mesh,
	xforms: Array[Transform3D],
	colors: PackedColorArray,
	rough: float = 0.58,
	metal: float = 0.0
) -> void:
	if xforms.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mat.metallic = metal
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = mat
	elif mesh is ArrayMesh and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room_root.add_child(mmi)


# ==============================================================================
# SHARED ARCHITECTURAL & FURNITURE PRIMITIVES (Real Soft Shadows!)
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

	# Floor strictly top at Y = 0.0 (floor/ceiling cast_shadow=false, walls cast_shadow=true)
	_add_box(Vector3(0.0, -floor_t * 0.5, 0.0), Vector3(w + 1.0, floor_t, d + 1.0), m_floor, true, false, "Floor")
	_add_box(Vector3(0.0, h + 0.22, 0.0), Vector3(w + 1.0, 0.44, d + 1.0), m_ceil, true, false, "Ceiling")
	_add_box(Vector3(0.0, h * 0.5, -hd - wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallNorth")
	_add_box(Vector3(0.0, h * 0.5,  hd + wall_t * 0.5), Vector3(w + 1.0, h + 0.6, wall_t), m_wall, true, true, "WallSouth")
	_add_box(Vector3(-hw - wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallWest")
	_add_box(Vector3( hw + wall_t * 0.5, h * 0.5, 0.0), Vector3(wall_t, h + 0.6, d + 1.0), m_wall, true, true, "WallEast")

	# Baseboards & crown molding
	_add_box(Vector3(0.0, 0.065, -hd + 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(0.0, 0.065,  hd - 0.03), Vector3(w, 0.13, 0.05), m_trim, false, false)
	_add_box(Vector3(-hw + 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.03, 0.065, 0.0), Vector3(0.05, 0.13, d), m_trim, false, false)

	_add_box(Vector3(0.0, h - 0.06, -hd + 0.04), Vector3(w, 0.12, 0.08), m_trim, false, false)
	_add_box(Vector3(0.0, h - 0.06,  hd - 0.04), Vector3(w, 0.12, 0.08), m_trim, false, false)
	_add_box(Vector3(-hw + 0.04, h - 0.06, 0.0), Vector3(0.08, 0.12, d), m_trim, false, false)
	_add_box(Vector3( hw - 0.04, h - 0.06, 0.0), Vector3(0.08, 0.12, d), m_trim, false, false)


func _build_exit_door(pos: Vector3, door_w: float, door_h: float, m_door: Material, m_handle: Material) -> void:
	var m_exit_sign := InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.40), 2.0)
	var m_mat := InteriorVisualUtils.make_fabric_mat(Color(0.32, 0.34, 0.36), 0.94)

	_add_box(pos + Vector3(0.0, door_h * 0.5, 0.0), Vector3(door_w + 0.18, door_h + 0.10, 0.12), m_door, false, true, "ExitDoorFrame")
	_add_box(pos + Vector3(0.0, door_h * 0.5, -0.04), Vector3(door_w - 0.08, door_h - 0.08, 0.06), m_door, false, false)
	_add_box(pos + Vector3(door_w * 0.30, 1.05, -0.09), Vector3(0.05, 0.20, 0.06), m_handle, false, false)
	_add_box(pos + Vector3(0.0, 0.012, -0.48), Vector3(door_w * 0.82, 0.024, 0.56), m_mat, false, false)
	_add_box(pos + Vector3(0.0, door_h + 0.24, -0.05), Vector3(0.58, 0.18, 0.06), m_exit_sign, false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", pos + Vector3(0.0, 1.15, -0.35), 2.5)


func _build_chair(pos: Vector3, yaw: float, m_frame: Material, m_seat: Material, cast_shadow: bool = true) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	_add_box_to(n, Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.06, 0.46), m_seat, false, cast_shadow)
	_add_box_to(n, Vector3(0.0, 0.74, 0.20), Vector3(0.44, 0.56, 0.06), m_frame, false, cast_shadow)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			_add_box_to(n, Vector3(lx, 0.22, lz), Vector3(0.05, 0.44, 0.05), m_frame, false, cast_shadow)


func _build_stool(pos: Vector3, m_leg: Material, m_top: Material, cast_shadow: bool = true) -> void:
	_add_cylinder(pos + Vector3(0.0, 0.42, 0.0), 0.19, 0.19, 0.05, m_top, false, cast_shadow)
	for lx: float in [-0.12, 0.12]:
		for lz: float in [-0.12, 0.12]:
			_add_box(pos + Vector3(lx, 0.20, lz), Vector3(0.04, 0.40, 0.04), m_leg, false, cast_shadow)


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


func _add_cylinder_to(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	cast_shadow: bool = false
) -> Node3D:
	return InteriorVisualUtils.add_cyl(parent, pos, top_r, bot_r, height, mat, with_collider, cast_shadow, 12)


func _add_sphere(pos: Vector3, radius: float, mat: Material, cast_shadow: bool = false) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 12
	sm.rings = 8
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


# ==============================================================================
# V7.9.2 WAVE 2: HOSPITAL & SCHOOL PROPS + PURE CPU 512x320 ECG (0 SubViewport)
# ==============================================================================
func _build_vaccine_fridge(
	pos: Vector3,
	m_body: Material,
	m_teal: Material,
	m_steel: Material,
	m_glass: Material,
	m_led: Material,
	m_red: Material
) -> void:
	# Medical 2C-8C Cold-Chain Vaccine Refrigerator (0 extra lights!)
	_add_box(pos + Vector3(0.0, 0.98, -0.06), Vector3(0.88, 1.96, 0.62), m_body, true, false, "VaccineFridge")
	_add_box(pos + Vector3(0.0, 1.98, 0.0), Vector3(0.92, 0.18, 0.68), m_teal, false, false)
	# Digital cold-chain temperature LED strip on top fascia + red cross medical seal
	_add_box(pos + Vector3(0.18, 1.98, 0.345), Vector3(0.24, 0.07, 0.02), m_led, false, false)
	_add_box(pos + Vector3(-0.26, 1.98, 0.345), Vector3(0.12, 0.035, 0.02), m_red, false, false)
	_add_box(pos + Vector3(-0.26, 1.98, 0.345), Vector3(0.035, 0.12, 0.02), m_red, false, false)
	# Front display glass door frame + shelves + chrome vertical handle
	for sy: float in [0.90, 1.24, 1.58]:
		_add_box(pos + Vector3(0.0, sy, 0.06), Vector3(0.76, 0.025, 0.46), m_steel, false, false)
	_add_box(pos + Vector3(0.0, 1.24, 0.29), Vector3(0.76, 1.28, 0.02), m_glass, false, false)
	_add_box(pos + Vector3(0.38, 1.24, 0.31), Vector3(0.05, 1.32, 0.05), m_steel, false, false)
	_add_box(pos + Vector3(-0.38, 1.24, 0.31), Vector3(0.05, 1.32, 0.05), m_steel, false, false)
	_add_box(pos + Vector3(-0.33, 1.24, 0.36), Vector3(0.025, 0.44, 0.05), m_steel, false, false)


func _build_exam_table(pos: Vector3, m_steel: Material, m_pad: Material, m_sheet: Material) -> void:
	# Clinical Examination Table (mattress top strictly Y = 0.60m for exam_patient lying alignment!)
	_add_box(pos + Vector3(0.0, 0.36, 0.0), Vector3(1.94, 0.12, 0.80), m_steel, true, false, "MedicalExamTable")
	_add_box(pos + Vector3(0.0, 0.51, 0.0), Vector3(1.88, 0.18, 0.76), m_pad, false, false)
	# Sanitary white paper exam sheet & East pillow (+X head end)
	_add_box(pos + Vector3(-0.12, 0.608, 0.0), Vector3(1.36, 0.014, 0.70), m_sheet, false, false)
	_add_box(pos + Vector3( 0.68, 0.648, 0.0), Vector3(0.36, 0.11, 0.56), m_sheet, false, false)
	for lx: float in [-0.84, 0.84]:
		for lz: float in [-0.34, 0.34]:
			_add_cylinder(pos + Vector3(lx, 0.18, lz), 0.026, 0.026, 0.36, m_steel, false, false)
	# Compact stainless patient step stool beside table
	_add_box(pos + Vector3(0.0, 0.18, -0.58), Vector3(0.46, 0.04, 0.28), m_steel, false, false)
	for sx: float in [-0.19, 0.19]:
		_add_box(pos + Vector3(sx, 0.09, -0.58), Vector3(0.03, 0.18, 0.24), m_steel, false, false)


func _build_ultrasound_machine(
	pos: Vector3,
	m_body: Material,
	m_dark: Material,
	m_steel: Material,
	m_teal: Material,
	m_led: Material
) -> void:
	# Wheeled Portable Ultrasound Cart + Articulated Console + Dual Transducer Probes + 256x192 CPU B-mode Screen
	var us := Node3D.new()
	us.name = "PortableUltrasoundMachine"
	us.position = pos
	_room_root.add_child(us)

	_add_box_to(us, Vector3(0.0, 0.08, 0.0), Vector3(0.58, 0.08, 0.54), m_dark, true, false)
	_add_box_to(us, Vector3(0.0, 0.50, -0.04), Vector3(0.46, 0.76, 0.42), m_body, true, false)
	_add_box_to(us, Vector3(0.0, 0.90, 0.02), Vector3(0.56, 0.08, 0.48), m_teal, false, false)
	# Control panel keyboard + trackball + probe holders on right side + gel bottle
	_add_box_to(us, Vector3(-0.04, 0.955, 0.06), Vector3(0.36, 0.03, 0.22), m_dark, false, false)
	_add_cylinder_to(us, Vector3(0.16, 0.96, 0.10), 0.028, 0.028, 0.03, m_led, false, false)
	_add_cylinder_to(us, Vector3(0.24, 0.96, -0.08), 0.022, 0.016, 0.12, m_body, false, false)
	_add_cylinder_to(us, Vector3(-0.24, 0.98, -0.10), 0.026, 0.026, 0.14, m_teal, false, false)
	# Articulated monitor arm & diagnostic display facing South (+Z) toward exam table & operator
	_add_cylinder_to(us, Vector3(0.0, 1.12, -0.14), 0.028, 0.032, 0.36, m_steel, false, false)
	_add_box_to(us, Vector3(0.0, 1.38, -0.10), Vector3(0.62, 0.44, 0.08), m_dark, false, false)

	var tex := _create_ultrasound_texture()
	_owned_textures.append(tex)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color.WHITE
	smat.albedo_texture = tex
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_owned_materials.append(smat)

	var qm := QuadMesh.new()
	qm.size = Vector2(0.54, 0.36)
	qm.material = smat
	var mi := MeshInstance3D.new()
	mi.name = "UltrasoundScreen_Quad"
	mi.set_meta("no_batch", true)
	mi.mesh = qm
	mi.position = Vector3(0.0, 1.38, -0.055)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	us.add_child(mi)
	_owned_screen_meshes.append(mi)


func _build_crash_cart_and_o2(
	pos: Vector3,
	m_red: Material,
	m_white: Material,
	m_steel: Material,
	m_dark: Material,
	m_teal: Material,
	m_led: Material
) -> void:
	# Red 5-Drawer Emergency Crash Cart + Top Defibrillator + 2 Tall Teal Medical Oxygen Cylinders
	_add_box(pos + Vector3(0.0, 0.50, 0.0), Vector3(0.76, 0.90, 0.52), m_red, true, false, "EmergencyCrashCart")
	_add_box(pos + Vector3(0.0, 0.97, 0.0), Vector3(0.80, 0.05, 0.56), m_steel, false, false)
	for dy: float in [0.22, 0.40, 0.58, 0.76]:
		_add_box(pos + Vector3(0.0, dy, 0.268), Vector3(0.62, 0.13, 0.02), m_white, false, false)
		_add_box(pos + Vector3(0.0, dy, 0.282), Vector3(0.18, 0.025, 0.02), m_steel, false, false)
	# Defibrillator unit on cart top with glowing status strip & twin shock paddles
	_add_box(pos + Vector3(-0.10, 1.12, -0.04), Vector3(0.36, 0.24, 0.26), m_white, false, false)
	_add_box(pos + Vector3(-0.10, 1.14,  0.095), Vector3(0.24, 0.14, 0.015), m_dark, false, false)
	_add_box(pos + Vector3(-0.10, 1.16,  0.105), Vector3(0.18, 0.025, 0.01), m_led, false, false)
	for px: float in [-0.30, 0.10]:
		_add_box(pos + Vector3(px, 1.10, 0.02), Vector3(0.08, 0.12, 0.10), m_red, false, false)
	# Twin Tall Teal Medical Oxygen Tanks (O2Tank_1/2) shifted West by -0.22m for clean 12.5cm clearance from Crash Cart!
	for oi in range(2):
		var ox := pos.x - 0.84 + float(oi) * 0.26
		var oz := pos.z + 0.18 - float(oi) * 0.28
		_add_cylinder(Vector3(ox, 0.62, oz), 0.105, 0.105, 1.24, m_teal, true, false)
		_add_cylinder(Vector3(ox, 1.29, oz), 0.045, 0.102, 0.12, m_teal, false, false)
		_add_cylinder(Vector3(ox, 1.40, oz), 0.028, 0.028, 0.12, m_steel, false, false)
		_add_box(Vector3(ox, 1.42, oz + 0.04), Vector3(0.08, 0.05, 0.04), m_dark, false, false)


func _build_medevac_stretcher(
	pos: Vector3,
	m_steel: Material,
	m_red: Material,
	m_pad: Material,
	m_dark: Material,
	m_teal: Material
) -> void:
	# Wheeled Aluminum MEDEVAC Trauma Stretcher / Gurney with spine board, straps & portable O2 bottle
	_add_box(pos + Vector3(0.0, 0.70, 0.0), Vector3(2.04, 0.07, 0.74), m_steel, true, false, "MedevacStretcher")
	_add_box(pos + Vector3(0.0, 0.77, 0.0), Vector3(1.94, 0.09, 0.66), m_pad, false, false)
	# Emergency red spine board + 3 black restraint straps
	_add_box(pos + Vector3(0.0, 0.825, 0.0), Vector3(1.72, 0.025, 0.48), m_red, false, false)
	for sx: float in [-0.52, 0.0, 0.52]:
		_add_box(pos + Vector3(sx, 0.842, 0.0), Vector3(0.07, 0.015, 0.68), m_dark, false, false)
	# Collapsible side guard rails & undercarriage cross-frame + portable O2 bottle + 4 caster wheels
	for sz: float in [-0.36, 0.36]:
		_add_box(pos + Vector3(0.0, 0.86, sz), Vector3(1.28, 0.03, 0.03), m_steel, false, false)
	_add_box(pos + Vector3(0.0, 0.24, 0.0), Vector3(1.62, 0.05, 0.54), m_steel, false, false)
	_add_cylinder(pos + Vector3(0.25, 0.32, 0.0), 0.07, 0.07, 0.64, m_teal, false, false).rotation.z = PI * 0.5
	for lx: float in [-0.74, 0.74]:
		for lz: float in [-0.26, 0.26]:
			_add_cylinder(pos + Vector3(lx, 0.44, lz), 0.022, 0.022, 0.50, m_steel, false, false)
			_add_cylinder(pos + Vector3(lx, 0.08, lz), 0.075, 0.075, 0.05, m_dark, false, false).rotation.x = PI * 0.5


func _build_batched_ceiling_fan(pos: Vector3, m_blade: Material, m_metal: Material) -> Node3D:
	# Canopy & downrod stay static and batch automatically into m_metal (0 extra DC!).
	# Spinning hub + 3 blades merge into 1 single ArrayMesh (no_batch=true -> strictly 1 DC per fan!)
	_add_cylinder(pos + Vector3(0.0, -0.03, 0.0), 0.10, 0.08, 0.06, m_metal, false, false)
	_add_cylinder(pos + Vector3(0.0, -0.22, 0.0), 0.022, 0.022, 0.36, m_metal, false, false)

	var rotor := Node3D.new()
	rotor.name = "BatchedFanRotor"
	rotor.set_meta("no_batch", true)
	rotor.position = pos + Vector3(0.0, -0.40, 0.0)
	_room_root.add_child(rotor)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Center hub box
	_st_append_box(st, Transform3D.IDENTITY, Vector3(0.24, 0.09, 0.24))
	# 3 pitched ceiling fan blades merged into the same 1-DC ArrayMesh
	for bi in range(3):
		var ang := float(bi) * (TAU / 3.0)
		var b_xf := Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.FORWARD, 0.08), Vector3(sin(ang) * 0.48, 0.0, cos(ang) * 0.48))
		_st_append_box(st, b_xf, Vector3(0.15, 0.018, 0.74))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, m_blade)

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(mi)
	return rotor


func _build_merged_box_mesh(specs: Array, mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for entry in specs:
		var p: Vector3 = entry[0]
		var sz: Vector3 = entry[1]
		_st_append_box(st, Transform3D(Basis.IDENTITY, p), sz)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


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


func _build_shared_potted_plant(pos: Vector3, plant_scale: float, m_pot: Material) -> void:
	# Reuses shared pot material + 1 shared leaf material across all potted plants in the room -> minimal DCs!
	var p := Node3D.new()
	p.position = pos
	p.scale = Vector3.ONE * plant_scale
	_room_root.add_child(p)
	_add_cylinder_to(p, Vector3(0.0, 0.22, 0.0), 0.23, 0.16, 0.44, m_pot, true, false)
	var m_leaf := _get_shared_leaf_mat()
	for li in range(4):
		var qm := QuadMesh.new()
		qm.size = Vector2(0.74, 0.74)
		qm.material = m_leaf
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		var a := float(li) * (PI * 0.25)
		mi.position = Vector3(0.0, 0.80 + float(li % 2) * 0.12, 0.0)
		mi.rotation = Vector3(0.28 * (1.0 if li % 2 == 0 else -1.0), a, 0.15)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(mi)


func _get_shared_leaf_mat() -> StandardMaterial3D:
	if _local_mats.has("shared_leaf"):
		return _local_mats["shared_leaf"] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 1.0, 0.92)
	m.albedo_texture = WorldBuilderUtils.load_tex("foliage/bang_vuong_leaf.png")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.42
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.48
	_local_mats["shared_leaf"] = m
	_owned_materials.append(m)
	return m


func _add_shared_framed_panel(pos: Vector3, rot_y: float, panel_size: Vector2, panel_mat: Material, frame_mat: Material) -> MeshInstance3D:
	var art := Node3D.new()
	art.position = pos
	art.rotation.y = rot_y
	_room_root.add_child(art)
	var fw := 0.055
	var fd := 0.04
	_add_box_to(art, Vector3(0.0,  panel_size.y * 0.5 + fw * 0.5, fd * 0.5), Vector3(panel_size.x + fw * 2.0, fw, fd), frame_mat, false, false)
	_add_box_to(art, Vector3(0.0, -panel_size.y * 0.5 - fw * 0.5, fd * 0.5), Vector3(panel_size.x + fw * 2.0, fw, fd), frame_mat, false, false)
	_add_box_to(art, Vector3(-panel_size.x * 0.5 - fw * 0.5, 0.0, fd * 0.5), Vector3(fw, panel_size.y, fd), frame_mat, false, false)
	_add_box_to(art, Vector3( panel_size.x * 0.5 + fw * 0.5, 0.0, fd * 0.5), Vector3(fw, panel_size.y, fd), frame_mat, false, false)
	var qm := QuadMesh.new()
	qm.size = panel_size
	qm.material = panel_mat
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.position = Vector3(0.0, 0.0, 0.025)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.add_child(mi)
	return mi


func _add_cpu_framed_board(pos: Vector3, rot_y: float, panel_size: Vector2, tex: ImageTexture, frame_mat: Material) -> void:
	_owned_textures.append(tex)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.96, 0.96)
	mat.albedo_texture = tex
	mat.roughness = 0.56
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.08
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_owned_materials.append(mat)
	var mi := _add_shared_framed_panel(pos, rot_y, panel_size, mat, frame_mat)
	mi.set_meta("no_batch", true)
	_owned_screen_meshes.append(mi)


# ==============================================================================
# PURE CPU 512x320 LIVE ECG MONITOR (0 SubViewport, 0 Per-Frame Allocations!)
# ==============================================================================
func _build_cpu_ecg_screen(parent: Node3D, quad_size: Vector2, local_pos: Vector3) -> void:
	_ecg_bg = _build_ecg_template()
	_ecg_img = Image.create(ECG_W, ECG_H, false, Image.FORMAT_RGBA8)
	_ecg_img.copy_from(_ecg_bg)
	_ecg_tex = ImageTexture.create_from_image(_ecg_img)
	_owned_textures.append(_ecg_tex)

	_ecg_mat = StandardMaterial3D.new()
	_ecg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ecg_mat.albedo_color = Color.WHITE
	_ecg_mat.albedo_texture = _ecg_tex
	_ecg_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_owned_materials.append(_ecg_mat)

	var qm := QuadMesh.new()
	qm.size = quad_size
	qm.material = _ecg_mat
	var mi := MeshInstance3D.new()
	mi.name = "ECGMonitor_CPU_Quad"
	mi.set_meta("no_batch", true)
	mi.mesh = qm
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	_owned_screen_meshes.append(mi)
	_ecg_accum = 0.0
	_render_ecg_live()


func _build_ecg_template() -> Image:
	var img := Image.create(ECG_W, ECG_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.022, 0.060, 0.056, 1.0))
	img.fill_rect(Rect2i(0, 0, ECG_W, 36), Color(0.05, 0.14, 0.16, 1.0))
	_draw_text_5x7(img, "BỆNH VIỆN QUÂN DÂN Y · ECG-II", 12, 14, 1, Color(0.68, 0.98, 0.88, 1.0))

	# Waveform dark panel & crisp 10x8 clinical grid
	var gx0 := 14
	var gy0 := 46
	var gw := 330
	var gh := 260
	img.fill_rect(Rect2i(gx0, gy0, gw, gh), Color(0.016, 0.042, 0.038, 1.0))
	var grid_col := Color(0.06, 0.19, 0.14, 1.0)
	for xi in range(1, 10):
		var lx := gx0 + int(float(gw * xi) / 10.0)
		img.fill_rect(Rect2i(lx, gy0, 1, gh), grid_col)
	for yi in range(1, 8):
		var ly := gy0 + int(float(gh * yi) / 8.0)
		img.fill_rect(Rect2i(gx0, ly, gw, 1), grid_col)
	_draw_rect_outline(img, gx0, gy0, gw, gh, Color(0.14, 0.36, 0.30, 1.0))
	_draw_text_5x7(img, "II  1MV  25MM/S", gx0 + 8, gy0 + 10, 1, Color(0.20, 0.96, 0.45, 1.0))
	_draw_text_5x7(img, "PLETH · SPO2", gx0 + 8, gy0 + 168, 1, Color(0.24, 0.90, 1.0, 1.0))

	# Right vitals numeric column
	var rx := 356
	img.fill_rect(Rect2i(rx, gy0, 142, gh), Color(0.03, 0.08, 0.09, 1.0))
	_draw_rect_outline(img, rx, gy0, 142, gh, Color(0.14, 0.34, 0.36, 1.0))
	_draw_text_5x7(img, "HR / BPM", rx + 36, gy0 + 22, 1, Color(0.55, 0.96, 0.65, 1.0))
	img.fill_rect(Rect2i(rx + 8, gy0 + 104, 126, 2), Color(0.16, 0.34, 0.36, 1.0))
	_draw_text_5x7(img, "SPO2 %", rx + 12, gy0 + 118, 1, Color(0.45, 0.90, 1.0, 1.0))
	img.fill_rect(Rect2i(rx + 8, gy0 + 184, 126, 2), Color(0.16, 0.34, 0.36, 1.0))
	_draw_text_5x7(img, "NIBP MMHG", rx + 12, gy0 + 196, 1, Color(1.0, 0.84, 0.42, 1.0))
	_draw_text_5x7(img, "118/76", rx + 14, gy0 + 220, 2, Color(1.0, 0.86, 0.36, 1.0))
	return img


static func _sample_pqrst(phase: float) -> float:
	var p := fposmod(phase, 1.0)
	if p >= 0.12 and p <= 0.22:
		return 0.15 * sin(((p - 0.12) / 0.10) * PI)
	elif p >= 0.27 and p < 0.30:
		return -0.16 * ((p - 0.27) / 0.03)
	elif p >= 0.30 and p < 0.335:
		return lerpf(-0.16, 1.0, (p - 0.30) / 0.035)
	elif p >= 0.335 and p < 0.37:
		return lerpf(1.0, -0.30, (p - 0.335) / 0.035)
	elif p >= 0.37 and p < 0.40:
		return lerpf(-0.30, 0.0, (p - 0.37) / 0.03)
	elif p >= 0.48 and p <= 0.66:
		return 0.28 * sin(((p - 0.48) / 0.18) * PI)
	return 0.0


func _render_ecg_live() -> void:
	if _ecg_img == null or _ecg_bg == null or _ecg_tex == null:
		return
	_resolve_world_service_refs()
	_ecg_img.copy_from(_ecg_bg)

	var blink_on := (int(floor(_anim_time * 2.0)) % 2) == 0
	var m_stage := 0
	var m_done := false
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_method("get_medevac_stage"):
			m_stage = int(_life_events.call("get_medevac_stage"))
		if _life_events.has_method("is_air_medevac_completed"):
			m_done = bool(_life_events.call("is_air_medevac_completed"))

	var bpm_val := 72 + int(round(sin(_anim_time * 0.45)))
	var spo2_str := "99 %"
	var badge_x := 306
	var badge_w := 198
	var badge_txt := "MEDEVAC: SẴN SÀNG"
	var badge_bg := Color(0.08, 0.24, 0.30, 1.0)
	var badge_fg := Color(0.62, 0.94, 1.0, 1.0)
	if m_stage == 1:
		bpm_val = 104 + int(round(sin(_anim_time * 0.9) * 3.0))
		spo2_str = "93 %"
		badge_txt = "MEDEVAC KHẨN -> C-295M"
		badge_bg = Color(0.76, 0.14, 0.14, 1.0) if blink_on else Color(0.42, 0.10, 0.10, 1.0)
		badge_fg = Color(1.0, 0.96, 0.72, 1.0)
	elif _sar_patient_active:
		bpm_val = 76
		spo2_str = "98 %"
		badge_x = 278
		badge_w = 226
		badge_txt = "BỆNH NHÂN SAR · 76 BPM · ỔN ĐỊNH"
		badge_bg = Color(0.08, 0.36, 0.24, 1.0)
		badge_fg = Color(0.72, 1.0, 0.84, 1.0)
	elif m_stage == 2 or m_done:
		badge_txt = "MEDEVAC: C-295M ĐÃ BAY"
		badge_bg = Color(0.09, 0.36, 0.22, 1.0)
		badge_fg = Color(0.62, 1.0, 0.78, 1.0)

	_ecg_img.fill_rect(Rect2i(badge_x, 6, badge_w, 24), badge_bg)
	_draw_text_5x7(_ecg_img, badge_txt, badge_x + 6, 14, 1, badge_fg)
	if _sar_patient_active:
		var pname_lbl := str(_sar_patient_info.get("name", "NGƯ DÂN CỨU HỘ")).strip_edges()
		if not pname_lbl.is_empty():
			_draw_text_5x7(_ecg_img, ("GIƯỜNG 1: " + pname_lbl).left(32), 22, 198, 1, Color(0.72, 1.0, 0.86, 1.0))

	# Sweep ECG-II PQRST & SpO2 Pleth waveforms directly into CPU buffer (0 alloc!)
	var gx0 := 14
	var gy0 := 46
	var gw := 330.0
	var base_y := float(gy0) + 104.0
	var amp_y := 60.0
	var sweep_speed := 96.0
	var sweep_x := fmod(_anim_time * sweep_speed, gw)
	var gap_w := 20.0
	var samples := 96
	var step_x := gw / float(samples)
	var bpm_hz := float(bpm_val) / 60.0

	var prev_x := 0
	var prev_y := 0
	var has_prev := false
	for si in range(samples + 1):
		var lx := float(si) * step_x
		if fposmod(lx - sweep_x, gw) < gap_w:
			has_prev = false
			continue
		var trace_t := _anim_time - (fposmod(sweep_x - lx, gw) / sweep_speed)
		var val := _sample_pqrst(trace_t * bpm_hz)
		var px := gx0 + int(round(lx))
		var py := int(round(base_y - val * amp_y))
		if has_prev:
			var fresh := clampf(1.0 - (fposmod(sweep_x - lx, gw) / gw) * 0.55, 0.38, 1.0)
			_img_draw_thick_line(_ecg_img, prev_x, prev_y, px, py, Color(0.14 * fresh, 1.0 * fresh, 0.44 * fresh, 1.0))
		prev_x = px
		prev_y = py
		has_prev = true

	var head_val := _sample_pqrst(_anim_time * bpm_hz)
	_draw_filled_circle(_ecg_img, gx0 + int(round(sweep_x)), int(round(base_y - head_val * amp_y)), 4, Color(0.80, 1.0, 0.88, 1.0))

	# Lower SpO2 Plethysmograph trace
	var pleth_y := float(gy0) + 216.0
	var p_has := false
	var ppx := 0
	var ppy := 0
	for si in range(72):
		var lx := float(si) * (gw / 72.0)
		if fposmod(lx - sweep_x, gw) < gap_w:
			p_has = false
			continue
		var tt := _anim_time - (fposmod(sweep_x - lx, gw) / sweep_speed)
		var pv := sin(tt * TAU * 1.2) * 0.65 + sin(tt * TAU * 2.4 + 0.8) * 0.28
		var px := gx0 + int(round(lx))
		var py := int(round(pleth_y - pv * 20.0))
		if p_has:
			_img_draw_thick_line(_ecg_img, ppx, ppy, px, py, Color(0.18, 0.88, 1.0, 1.0))
		ppx = px
		ppy = py
		p_has = true

	# Right Vitals Readouts
	var rx := 356
	var heart_r := 7 if head_val > 0.35 else 5
	_draw_filled_circle(_ecg_img, rx + 20, gy0 + 25, heart_r, Color(1.0, 0.22, 0.22, 1.0))
	var bpm_col := Color(1.0, 0.42, 0.30, 1.0) if m_stage == 1 else Color(0.16, 1.0, 0.46, 1.0)
	_draw_text_5x7(_ecg_img, str(bpm_val), rx + 14, gy0 + 48, 4, bpm_col)
	_draw_text_5x7(_ecg_img, spo2_str, rx + 14, gy0 + 138, 3, Color(0.24, 0.92, 1.0, 1.0))

	_ecg_tex.update(_ecg_img)
	_update_medevac_prompt(false)


func _create_ultrasound_texture() -> ImageTexture:
	# Pure CPU 256x192 B-Mode Convex Ultrasound Diagnostic Screen (0 SubViewport!)
	var uw := 256
	var uh := 192
	var img := Image.create(uw, uh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.025, 0.035, 0.045, 1.0))
	img.fill_rect(Rect2i(0, 0, uw, 22), Color(0.05, 0.10, 0.14, 1.0))
	_draw_text_5x7(img, "SIÊU ÂM 3.5MHZ · B-MODE", 8, 7, 1, Color(0.45, 0.94, 1.0, 1.0))

	# Draw realistic convex sector scan fan with soft tissue echoes
	var cx := 128.0
	var cy := 28.0
	for py in range(30, 174):
		var dy := float(py) - cy
		for px in range(24, 232):
			var dx := float(px) - cx
			var r := sqrt(dx * dx + dy * dy)
			if r < 24.0 or r > 142.0:
				continue
			var ang := atan2(dx, dy)
			if absf(ang) > 0.68:
				continue
			# Subtle layered organ tissue rings + speckle grain
			var ring := 0.5 + 0.5 * sin(r * 0.22 + cos(ang * 5.0) * 1.4)
			var cavity := 1.0 - exp(-(((dx + 12.0) * (dx + 12.0) + (dy - 88.0) * (dy - 88.0)) / 360.0))
			var grain := float(((px * 73 + py * 139) % 29)) / 29.0
			var lum := clampf((0.14 + 0.34 * ring * cavity + 0.18 * grain) * (1.0 - (r - 24.0) / 210.0), 0.04, 0.82)
			img.set_pixel(px, py, Color(lum * 0.88, lum * 0.96, lum, 1.0))

	# Depth tick markers along right edge & measurement caliper crosshairs
	for ti in range(1, 6):
		var ty := 36 + ti * 26
		img.fill_rect(Rect2i(238, ty, 10, 2), Color(0.32, 0.90, 0.96, 1.0))
	_draw_text_5x7(img, "D:14CM  GN:62  FPS:30", 8, 178, 1, Color(0.68, 0.86, 0.94, 1.0))
	_draw_rect_outline(img, 0, 0, uw, uh, Color(0.18, 0.44, 0.54, 1.0))
	return ImageTexture.create_from_image(img)


func _create_chalkboard_texture(header_title: String, lines: Array[String]) -> ImageTexture:
	# Pure CPU 512x256 Vietnamese Green Classroom Chalkboard (0 SubViewport!)
	var bw := 512
	var bh := 256
	var img := Image.create(bw, bh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.082, 0.228, 0.152, 1.0))
	# Subtle chalkboard slate texture & faint chalk-dust horizon lines
	for gy in range(32, bh - 12, 32):
		img.fill_rect(Rect2i(14, gy, bw - 28, 1), Color(0.11, 0.27, 0.19, 1.0))
	_draw_rect_outline(img, 8, 8, bw - 16, bh - 16, Color(0.84, 0.92, 0.86, 1.0))
	# Gold-yellow centered classroom title banner
	_draw_text_5x7_centered(img, header_title, bw >> 1, 24, 3, Color(1.0, 0.95, 0.62, 1.0))
	img.fill_rect(Rect2i(64, 54, bw - 128, 2), Color(0.92, 0.96, 0.90, 1.0))
	# Chalk lesson lines
	var c_chalk := Color(0.94, 0.98, 0.95, 1.0)
	var c_accent := Color(0.76, 0.96, 1.0, 1.0)
	for i in range(lines.size()):
		var ly := 78 + i * 44
		_draw_text_5x7(img, lines[i], 28, ly, 1, c_accent if i == 1 else c_chalk)
	# Small chalk triangle / wave sketch on bottom-right corner
	_img_draw_thick_line(img, 396, 224, 476, 224, Color(0.96, 0.94, 0.64, 1.0))
	_img_draw_thick_line(img, 396, 224, 396, 174, Color(0.96, 0.94, 0.64, 1.0))
	_img_draw_thick_line(img, 396, 174, 476, 224, Color(0.96, 0.94, 0.64, 1.0))
	return ImageTexture.create_from_image(img)


func _create_solar_system_texture() -> ImageTexture:
	# Pure CPU 512x256 Middle School Solar System Science Board ("HỆ MẶT TRỜI")
	var sw := 512
	var sh := 256
	var img := Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.032, 0.052, 0.122, 1.0))
	img.fill_rect(Rect2i(0, 0, sw, 32), Color(0.06, 0.12, 0.28, 1.0))
	img.fill_rect(Rect2i(0, 32, sw, 2), Color(0.96, 0.80, 0.24, 1.0))
	_draw_text_5x7_centered(img, "HỆ MẶT TRỜI · KHOA HỌC TỰ NHIÊN THCS", sw >> 1, 11, 1, Color(1.0, 0.94, 0.56, 1.0))

	# Subtle background stars
	for si in range(44):
		var sx := (si * 97 + 19) % (sw - 12) + 6
		var sy := 40 + ((si * 53 + 11) % (sh - 56))
		img.set_pixel(sx, sy, Color(0.86, 0.92, 1.0, 1.0))

	# Glowing Golden Sun on left edge
	_draw_filled_circle(img, 24, 142, 42, Color(1.0, 0.62, 0.12, 1.0))
	_draw_filled_circle(img, 24, 142, 34, Color(1.0, 0.88, 0.28, 1.0))
	_draw_text_5x7(img, "MẶT TRỜI", 6, 200, 1, Color(1.0, 0.90, 0.42, 1.0))

	# 8 Planets with orbital arcs & Vietnamese names
	var planets: Array = [
		[92,  142, 6,  Color(0.72, 0.70, 0.68, 1.0), "THỦY"],
		[132, 128, 9,  Color(0.92, 0.74, 0.42, 1.0), "KIM"],
		[176, 148, 10, Color(0.22, 0.60, 0.96, 1.0), "TRÁI ĐẤT"],
		[222, 132, 8,  Color(0.86, 0.34, 0.22, 1.0), "HỎA"],
		[282, 144, 22, Color(0.84, 0.66, 0.46, 1.0), "MỘC"],
		[354, 134, 17, Color(0.92, 0.82, 0.52, 1.0), "THỔ"],
		[420, 148, 12, Color(0.46, 0.86, 0.94, 1.0), "T.VƯƠNG"],
		[472, 136, 12, Color(0.24, 0.44, 0.92, 1.0), "H.VƯƠNG"],
	]
	for pi in range(planets.size()):
		var p: Array = planets[pi]
		var px: int = int(p[0])
		var py: int = int(p[1])
		var pr: int = int(p[2])
		var pcol: Color = p[3]
		var pname: String = String(p[4])
		# Vertical curved orbit guide arc
		for oy in range(44, 232, 3):
			var ox := px - int(absf(float(oy - 142)) * 0.14)
			if ox > 58 and ox < sw - 4:
				img.set_pixel(ox, oy, Color(0.22, 0.34, 0.52, 1.0))
		# Saturn's golden ring
		if pi == 5:
			_img_draw_thick_line(img, px - 28, py + 7, px + 28, py - 7, Color(0.96, 0.88, 0.64, 1.0))
		_draw_filled_circle(img, px, py, pr, pcol)
		if pi == 2:
			_draw_filled_circle(img, px - 2, py - 2, 4, Color(0.24, 0.78, 0.38, 1.0))
		var lbl_y := (py + pr + 10) if (pi % 2 == 0) else (py - pr - 18)
		_draw_text_5x7_centered(img, pname, px, lbl_y, 1, Color(0.92, 0.96, 1.0, 1.0))

	_draw_rect_outline(img, 0, 0, sw, sh, Color(0.24, 0.46, 0.72, 1.0))
	return ImageTexture.create_from_image(img)


# ==============================================================================
# ZERO-ALLOC 5x7 VIETNAMESE BITMAP RASTERIZER & PIXEL PRIMITIVES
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


static func _measure_text_5x7(raw_text: String, sc: int) -> int:
	var total := 0
	var n := raw_text.length()
	for i in range(n):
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


static func _draw_filled_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_put_px(img, cx + dx, cy + dy, col)


static func _img_draw_thick_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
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
