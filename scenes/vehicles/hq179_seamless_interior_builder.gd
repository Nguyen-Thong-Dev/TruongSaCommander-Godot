extends Node3D
class_name HQ179SeamlessInterior

## Flagship Frigate HQ-179 Dinh Tien Hoang (Project 22350 Admiral Gorshkov-class)
## Seamless 5-Deck x 15-Compartment Walkable Warship Interior (v8.3.0)
## Mounted directly inside HQ179Vessel/HullMotionRoot on Visual Layer 4 (layers = 8, cast_shadow = OFF).
##
## Architecture & Metal iOS 30 FPS Guardrails:
## - 15 interconnected compartments across 5 decks (Bridge Portal -> Deck 02 -> Deck 01 -> Deck -01 -> Deck -02),
##   mathematically verified inside the 22-station stealth tumblehome hull & superstructure envelope (zero protrusion).
## - Static architecture & furnishings consolidated into 6 vertex-color SurfaceTool ArrayMeshes (<= 8 target):
##     1. Bulkheads/Walls/Ceilings (matte naval steel + naval_steel_normal.png)
##     2. Anti-slip Grating & Decks (art_steel_grating.png + naval_steel_normal.png)
##     3. Gunmetal Machinery, Weapons, Consoles & Safety Rails (naval_steel_normal.png)
##     4. Wardroom Teak/Wood, Fabrics & Provisions (wood_interior_normal.png)
##     5. Unshaded Emissive Ceiling LED Troughs & Indicator Accents
##     6. East Sea Nautical Chart & Tactical Readiness Wall Plaque
## - ZERO 3D SubViewports! Uses 2 lightweight CPU-drawn ImageTexture screens (0.52 MB VRAM total):
##     * _tex_cic_radar (384x240 RGBA8 @ 4 Hz ONLY when player inside Deck 02)
##     * _tex_sonar     (256x160 RGBA8 @ 3 Hz ONLY when player inside Deck 02)
## - EXACTLY 2 sliding shadowless OmniLight3D (light_cull_mask = 8, omni_range = 13.5m, visible = false outdoors).
## - 3 Animated Exterior Portal Watertight Doors mounted OUTSIDE interior_root under ExternalPortalDoors
##   on layers = 9 (Layer 1 | Layer 4) so hull openings stay sealed from outside even when interior_root is hidden.
## - 12 Auto-Opening Internal Watertight Bulkhead Sliding Doors batched into 1 MultiMeshInstance3D (1 DC).
## - 10 Articulated Living Naval Crew (HumanoidRigHelper, layers = 8, cast_shadow = OFF, deck & proximity culled).
## - Total Peak Interior Draw Calls <= 35 DC; 0 DC (except 3 sealed exterior portal doors) when outdoors.
## - Zero per-frame heap allocations in update_live_systems(); complete cleanup in _exit_tree() -> 0 leaks.
## - Strictly 0 Unicode emojis or non-ASCII arrows.

const LAYER_INTERIOR: int = 8      # Visual Layer 4 (bit 3)
const LAYER_PORTAL_DUAL: int = 9   # Visual Layer 1 | Visual Layer 4 (1 | 8)

const DECK_BRIDGE_Y: float = 12.60
const DECK_02_Y: float = 9.00
const DECK_02_CEIL: float = 12.15
const DECK_01_Y: float = 5.45
const DECK_01_CEIL: float = 8.65
const DECK_M1_Y: float = 2.05
const DECK_M1_CEIL: float = 5.10
const DECK_M2_Y: float = -1.60
const DECK_M2_CEIL: float = 1.80

const MAX_ONIKS: int = 8
const MAX_KALIBR: int = 8
const MAX_9M96E2: int = 16
const MAX_9M96D: int = 16

const CIC_RADAR_W: int = 384
const CIC_RADAR_H: int = 240
const SONAR_W: int = 256
const SONAR_H: int = 160

const CIC_RADAR_INTERVAL: float = 0.25   # 4 Hz
const SONAR_INTERVAL: float = 0.333      # 3 Hz
const PORTAL_SPEED: float = 2.4
const INTERNAL_DOOR_SPEED: float = 3.6
const INTERNAL_DOOR_TRIGGER_DIST: float = 2.65

# Pre-allocated compartment metadata lookup (zero-alloc return in get_compartment_info_at!)
const COMPARTMENT_META: Dictionary = {
	"01_bridge": {
		"deck_id": "BRG", "deck_label": "Đài Chỉ Huy",
		"room_id": "01_bridge", "room_label": "Buồng Lái Kính 360 Độ",
	},
	"02_cic": {
		"deck_id": "D02", "deck_label": "Tầng 02 · Tác Chiến",
		"room_id": "02_cic", "room_label": "Trung Tâm Thông Tin Chiến Đấu (CIC)",
	},
	"03_comms": {
		"deck_id": "D02", "deck_label": "Tầng 02 · Tác Chiến",
		"room_id": "03_comms", "room_label": "Phòng Thông Tin Liên Lạc & Mã Hóa",
	},
	"04_fc_sonar": {
		"deck_id": "D02", "deck_label": "Tầng 02 · Tác Chiến",
		"room_id": "04_fc_sonar", "room_label": "Phòng Hỏa Lực & Sonar Zarya-M",
	},
	"05_captain_wardroom": {
		"deck_id": "D01", "deck_label": "Tầng 01 · Sinh Hoạt",
		"room_id": "05_captain_wardroom", "room_label": "Phòng Hạm Trưởng & Phòng Sĩ Quan",
	},
	"06_galley_mess": {
		"deck_id": "D01", "deck_label": "Tầng 01 · Sinh Hoạt",
		"room_id": "06_galley_mess", "room_label": "Bếp Hải Quân & Câu Lạc Bộ Thủy Thủ",
	},
	"07_sickbay": {
		"deck_id": "D01", "deck_label": "Tầng 01 · Sinh Hoạt",
		"room_id": "07_sickbay", "room_label": "Phòng Quân Y & Cấp Cứu Biển",
	},
	"08_crew_berthing": {
		"deck_id": "D01", "deck_label": "Tầng 01 · Sinh Hoạt",
		"room_id": "08_crew_berthing", "room_label": "Khoang Nghỉ Thủy Thủ Đoàn",
	},
	"09_ammo_130mm": {
		"deck_id": "D-01", "deck_label": "Tầng -01 · Vũ Khí & Kho",
		"room_id": "09_ammo_130mm", "room_label": "Hầm Đạn Pháo A-192M 130mm",
	},
	"10_vls_48cell": {
		"deck_id": "D-01", "deck_label": "Tầng -01 · Vũ Khí & Kho",
		"room_id": "10_vls_48cell", "room_label": "Hầm Phóng 48 Ống Tên Lửa VLS",
	},
	"11a_damage_ctrl_gal": {
		"deck_id": "D-01", "deck_label": "Tầng -01 · Vũ Khí & Kho",
		"room_id": "11a_damage_ctrl_gal", "room_label": "Trạm Chống Chìm & Hành Lang Máy CODAG",
	},
	"11b_torpedo_bay": {
		"deck_id": "D-01", "deck_label": "Tầng -01 · Vũ Khí & Kho",
		"room_id": "11b_torpedo_bay", "room_label": "Khoang Ngư Lôi Dự Bị Paket-NK 324mm",
	},
	"12_provisions_cold": {
		"deck_id": "D-01", "deck_label": "Tầng -01 · Vũ Khí & Kho",
		"room_id": "12_provisions_cold", "room_label": "Kho Lương Thực & Kho Lạnh -18 C",
	},
	"13_codag_main": {
		"deck_id": "D-02", "deck_label": "Tầng -02 · Động Lực",
		"room_id": "13_codag_main", "room_label": "Phòng Máy Chính CODAG M55R",
	},
	"14_aux_machinery": {
		"deck_id": "D-02", "deck_label": "Tầng -02 · Động Lực",
		"room_id": "14_aux_machinery", "room_label": "Khoang Máy Phát Điện & Lọc Nước RO",
	},
	"15_fuel_jp5_pumps": {
		"deck_id": "D-02", "deck_label": "Tầng -02 · Động Lực",
		"room_id": "15_fuel_jp5_pumps", "room_label": "Khoang Dầu Diesel & Nhiên Liệu JP-5",
	},
}

# Minimal 5x7 uppercase/digit bitmap glyphs for crisp zero-alloc CPU screen labels
const FONT_5X7: Dictionary = {
	"0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
	"1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"2": [0x0E, 0x11, 0x01, 0x02, 0x04, 0x08, 0x1F],
	"3": [0x1F, 0x02, 0x04, 0x02, 0x01, 0x11, 0x0E],
	"4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
	"5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
	"6": [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
	"7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
	"8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
	"9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
	"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
	"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
	"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
	"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
	"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
	"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
	"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"J": [0x07, 0x02, 0x02, 0x02, 0x02, 0x12, 0x0C],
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
	"-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
	".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
	":": [0x00, 0x0C, 0x0C, 0x00, 0x0C, 0x0C, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	"%": [0x18, 0x19, 0x02, 0x04, 0x08, 0x13, 0x03],
	" ": [0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00],
}

# Core containers
var _vessel_ref: Node3D = null
var _interior_root: Node3D = null
var _portal_doors_root: Node3D = null
var _built: bool = false
var _interior_visible: bool = false

# 2 Sliding Shadowless OmniLight3D (light_cull_mask = 8)
var _light_primary: OmniLight3D = null
var _light_secondary: OmniLight3D = null
var _cur_light_col: Color = Color(0.86, 0.92, 0.98)
var _lights_snapped: bool = false

# 2 CPU-Drawn Live ImageTexture Displays (ZERO SubViewports!)
var _img_cic_base: Image = null
var _img_cic_radar: Image = null
var _tex_cic_radar: ImageTexture = null
var _cic_radar_mi: MeshInstance3D = null
var _cic_radar_accum: float = 0.0

var _img_sonar: Image = null
var _img_sonar_tmp: Image = null
var _tex_sonar: ImageTexture = null
var _sonar_mi: MeshInstance3D = null
var _sonar_accum: float = 0.0
var _sonar_ping_flash: float = 0.0
var _sonar_auto_ping_t: float = 0.0

# Dynamic animated components
var _cic_sweep_arm: Node3D = null
var _comms_led_mm: MultiMeshInstance3D = null
var _comms_led_accum: float = 0.0
var _vls_board_mm: MultiMeshInstance3D = null
var _vls_board_label: Label3D = null
var _last_vls_hash: int = -1
var _shaft_port: Node3D = null
var _shaft_stbd: Node3D = null
var _shaft_angle: float = 0.0
var _gauge_bars_mm: MultiMeshInstance3D = null
var _gauge_bar_bases: Array[Vector3] = []
var _gauge_bar_yaws: PackedFloat32Array = PackedFloat32Array()
var _codag_gauge_label: Label3D = null
var _fuel_gauge_label: Label3D = null
var _gauge_sync_accum: float = 0.0

# 3 Animated Exterior Portal Watertight Doors (mounted OUTSIDE interior_root on layers = 9)
var _portal_doors: Dictionary = {} # portal_id -> {node, closed_pos, open_pos, target, curr}

# 12 Auto-Opening Internal Watertight Sliding Bulkhead Doors (1 MultiMeshInstance3D DC!)
var _internal_doors_mm: MultiMeshInstance3D = null
var _internal_doors: Array[Dictionary] = [] # {center, slide_dir, slide_dist, curr, deck_y}

# 10 Articulated Living Crew (HumanoidRigHelper, layers = 8, cast_shadow = OFF)
var _crew_entries: Array[Dictionary] = [] # {role, deck_id, room_id, pos, node, rig, pose, seat_h, phase, anim_accum}

# Walkable graph & interactables
var _walk_zones: Array[Dictionary] = []
var _stairs: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

# Owned materials for clean teardown
var _owned_materials: Array[Material] = []

# Procedural CODAG Engine Room Hum Audio (zero-leak, skipped in headless)
var _codag_audio: AudioStreamPlayer = null
var _codag_hum_wav: AudioStreamWAV = null

# Cached world/C4ISR refs & zero-alloc flat buffers
var _c4isr_ref: Node = null
var _ref_scan_timer: float = 0.0
var _anim_time: float = 0.0
var _c4_friendly_xz: PackedVector2Array = PackedVector2Array()
var _c4_friendly_dom: PackedInt32Array = PackedInt32Array() # 0=SEA, 1=AIR
var _c4_friendly_cnt: int = 0
var _c4_track_xz: PackedVector2Array = PackedVector2Array()
var _c4_track_dom: PackedInt32Array = PackedInt32Array()
var _c4_track_iff: PackedInt32Array = PackedInt32Array() # 0=UNK, 1=HOSTILE, 2=SAFE
var _c4_track_cnt: int = 0
var _sonar_bearings: PackedFloat32Array = PackedFloat32Array()
var _sonar_strengths: PackedFloat32Array = PackedFloat32Array()
var _sonar_bearing_cnt: int = 0
var _bathy_samples: PackedFloat32Array = PackedFloat32Array()
var _gauge_scales_buf: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	name = "HQ179SeamlessInterior"
	_c4_friendly_xz.resize(20)
	_c4_friendly_dom.resize(20)
	_c4_track_xz.resize(16)
	_c4_track_dom.resize(16)
	_c4_track_iff.resize(16)
	_sonar_bearings.resize(16)
	_sonar_strengths.resize(16)
	_bathy_samples.resize(6)
	_gauge_scales_buf.resize(6)


func _exit_tree() -> void:
	if _codag_audio != null and is_instance_valid(_codag_audio):
		_codag_audio.stop()
		_codag_audio.stream = null
	_codag_audio = null
	_codag_hum_wav = null

	if _cic_radar_mi != null and is_instance_valid(_cic_radar_mi):
		_cic_radar_mi.material_override = null
		_cic_radar_mi.mesh = null
	_cic_radar_mi = null
	if _sonar_mi != null and is_instance_valid(_sonar_mi):
		_sonar_mi.material_override = null
		_sonar_mi.mesh = null
	_sonar_mi = null

	_tex_cic_radar = null
	_img_cic_radar = null
	_img_cic_base = null
	_tex_sonar = null
	_img_sonar = null
	_img_sonar_tmp = null
	_lights_snapped = false

	for mm_inst: MultiMeshInstance3D in [_comms_led_mm, _vls_board_mm, _gauge_bars_mm, _internal_doors_mm]:
		if mm_inst != null and is_instance_valid(mm_inst):
			mm_inst.multimesh = null
			mm_inst.material_override = null
	_comms_led_mm = null
	_vls_board_mm = null
	_gauge_bars_mm = null
	_internal_doors_mm = null

	for mat: Material in _owned_materials:
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_owned_materials.clear()

	_portal_doors.clear()
	_internal_doors.clear()
	_crew_entries.clear()
	_walk_zones.clear()
	_stairs.clear()
	_interactables.clear()
	_gauge_bar_bases.clear()

	_light_primary = null
	_light_secondary = null
	_cic_sweep_arm = null
	_shaft_port = null
	_shaft_stbd = null
	_vls_board_label = null
	_codag_gauge_label = null
	_fuel_gauge_label = null
	_interior_root = null
	_portal_doors_root = null
	_vessel_ref = null
	_c4isr_ref = null


# ==============================================================================
# PUBLIC API (CONSUMED BY HQ179VESSEL)
# ==============================================================================

func build_interior(vessel_ref: Node3D) -> void:
	if _built:
		return
	_built = true
	_vessel_ref = vessel_ref
	set_meta("no_batch", true)

	# 1. Main Layer-4 Interior Root (hidden when outdoors -> 0 interior DC!)
	_interior_root = Node3D.new()
	_interior_root.name = "InteriorRoot_Layer4"
	_interior_root.set_meta("no_batch", true)
	_interior_root.visible = false
	add_child(_interior_root)

	# 2. Separate External Portal Doors Root (OUTSIDE interior_root, layers = 9 = 1 | 8!)
	_portal_doors_root = Node3D.new()
	_portal_doors_root.name = "ExternalPortalDoors"
	_portal_doors_root.set_meta("no_batch", true)
	add_child(_portal_doors_root)

	_build_consolidated_static_geometry()
	_build_external_portal_doors()
	_build_internal_bulkhead_doors()
	_build_live_screens_and_hardware()
	_build_sliding_lights()
	_build_ten_living_crew()
	_init_codag_audio()
	_init_navigation_and_interactables()

	# Final recursive guardrail enforcement: EVERY VisualInstance3D under _interior_root
	# strictly gets layers = 8 and cast_shadow = SHADOW_CASTING_SETTING_OFF!
	_enforce_visual_layer_and_shadow(_interior_root, LAYER_INTERIOR)
	_enforce_visual_layer_and_shadow(_portal_doors_root, LAYER_PORTAL_DUAL)

	# Initial static screen frame so textures are immediately populated upon first entry
	_render_cic_radar_texture({})
	_render_sonar_texture({})
	set_interior_visible(false)


func set_interior_visible(vis: bool) -> void:
	_interior_visible = vis
	if _interior_root != null and is_instance_valid(_interior_root):
		_interior_root.visible = vis
	if _light_primary != null and is_instance_valid(_light_primary):
		_light_primary.visible = vis
	if _light_secondary != null and is_instance_valid(_light_secondary):
		_light_secondary.visible = vis
	if not vis:
		_lights_snapped = false
		if _codag_audio != null and is_instance_valid(_codag_audio) and _codag_audio.playing:
			_codag_audio.stream_paused = true


func set_portal_open(portal_id: String, is_open: bool) -> void:
	if not _portal_doors.has(portal_id):
		return
	var entry: Dictionary = _portal_doors[portal_id] as Dictionary
	entry["target"] = 1.0 if is_open else 0.0


func is_any_portal_open() -> bool:
	for k: Variant in _portal_doors.keys():
		var entry: Dictionary = _portal_doors[k] as Dictionary
		if float(entry["target"]) > 0.5 or float(entry["curr"]) > 0.05:
			return true
	return false


func get_portal_open_ratio(portal_id: String) -> float:
	if not _portal_doors.has(portal_id):
		return 0.0
	var entry: Dictionary = _portal_doors[portal_id] as Dictionary
	return float(entry["curr"])


func trigger_sonar_ping() -> void:
	_sonar_ping_flash = 1.0
	if AudioManager != null and AudioManager.has_method("play_sonar_ping"):
		AudioManager.call("play_sonar_ping")


func get_compartment_info_at(local_pos: Vector3) -> Dictionary:
	var y: float = local_pos.y
	var z: float = local_pos.z
	if y >= 11.40:
		return COMPARTMENT_META["01_bridge"] as Dictionary
	if y >= 7.60:
		if z < -2.20:
			return COMPARTMENT_META["02_cic"] as Dictionary
		if z < 3.60:
			return COMPARTMENT_META["03_comms"] as Dictionary
		return COMPARTMENT_META["04_fc_sonar"] as Dictionary
	if y >= 3.90:
		if z < -4.80:
			return COMPARTMENT_META["05_captain_wardroom"] as Dictionary
		if z < 9.60:
			return COMPARTMENT_META["06_galley_mess"] as Dictionary
		if z < 21.90:
			return COMPARTMENT_META["07_sickbay"] as Dictionary
		return COMPARTMENT_META["08_crew_berthing"] as Dictionary
	if y >= 0.40:
		if z < -36.50:
			return COMPARTMENT_META["09_ammo_130mm"] as Dictionary
		if z < -16.50:
			return COMPARTMENT_META["10_vls_48cell"] as Dictionary
		if z < 18.50:
			return COMPARTMENT_META["11a_damage_ctrl_gal"] as Dictionary
		if z < 30.00:
			return COMPARTMENT_META["11b_torpedo_bay"] as Dictionary
		return COMPARTMENT_META["12_provisions_cold"] as Dictionary
	if z < 17.50:
		return COMPARTMENT_META["13_codag_main"] as Dictionary
	if z < 29.50:
		return COMPARTMENT_META["14_aux_machinery"] as Dictionary
	return COMPARTMENT_META["15_fuel_jp5_pumps"] as Dictionary


func get_interior_walk_zones() -> Array[Dictionary]:
	return _walk_zones


func get_interior_stairs() -> Array[Dictionary]:
	return _stairs


func get_interior_interactables() -> Array[Dictionary]:
	return _interactables


func update_live_systems(
	dt: float,
	walk_local_pos: Vector3,
	telemetry: Dictionary,
	is_inside: bool,
	active_deck_id: String
) -> void:
	if not _built or dt <= 0.0:
		return
	var sdt: float = minf(dt, 0.08)
	_anim_time += sdt

	# 1. Always animate the 3 Exterior Portal Watertight Doors (visible from outside too!)
	_step_external_portal_doors(sdt)

	# 2. If player is outdoors AND interior is hidden, keep lights/audio/screens/crew off -> 0 cost!
	if not is_inside and not _interior_visible:
		if _light_primary != null and _light_primary.visible:
			_light_primary.visible = false
		if _light_secondary != null and _light_secondary.visible:
			_light_secondary.visible = false
		_sync_dynamic_hardware_visibility("", "", walk_local_pos, false)
		_step_living_crew(sdt, walk_local_pos, false, "", "")
		if _codag_audio != null and _codag_audio.playing and not _codag_audio.stream_paused:
			_codag_audio.stream_paused = true
		return

	# Periodic lazy C4ISR ref refresh (every 2.0s -> zero per-frame scene scans)
	_ref_scan_timer -= sdt
	if _ref_scan_timer <= 0.0:
		_ref_scan_timer = 2.0
		var tree := get_tree()
		if tree != null and (_c4isr_ref == null or not is_instance_valid(_c4isr_ref)):
			_c4isr_ref = tree.get_first_node_in_group("airspace_c4isr_network")

	var comp_info: Dictionary = get_compartment_info_at(walk_local_pos)
	var eff_deck: String = active_deck_id if not active_deck_id.is_empty() else String(comp_info["deck_id"])
	var room_id: String = String(comp_info["room_id"])

	# 3. Update the 2 sliding shadowless Layer-4 OmniLight3Ds & strict deck/room dynamic visibility culling
	_step_sliding_lights(sdt, walk_local_pos, is_inside, eff_deck, room_id)
	_sync_dynamic_hardware_visibility(eff_deck, room_id, walk_local_pos, is_inside)

	# 4. Auto-opening internal watertight bulkhead doors (1 MultiMeshInstance3D DC)
	_step_internal_bulkhead_doors(sdt, walk_local_pos, is_inside)

	# 5. Live mechanical animations (CIC sweep arm, spinning CODAG shafts, Comms LEDs, VLS 48-cell board, gauges)
	if _cic_sweep_arm != null and is_instance_valid(_cic_sweep_arm) and _cic_sweep_arm.visible:
		_cic_sweep_arm.rotation.y = fposmod(_cic_sweep_arm.rotation.y + sdt * 1.45, TAU)

	var eot_norm: float = float(telemetry.get("eot_norm", 0.0))
	var speed_kmh: float = float(telemetry.get("speed_kmh", float(telemetry.get("speed_mps", 0.0)) * GameState.MPS_TO_KMH))
	var eng_load: float = clampf(maxf(absf(eot_norm), absf(speed_kmh) / 54.6), 0.0, 1.0)
	if eff_deck == "D-02" or room_id == "11a_damage_ctrl_gal":
		var shaft_rps: float = 0.65 + eng_load * 11.5
		var dir_sign: float = -1.0 if eot_norm < -0.05 else 1.0
		_shaft_angle = fposmod(_shaft_angle + sdt * shaft_rps * dir_sign, TAU)
		if _shaft_port != null and is_instance_valid(_shaft_port) and _shaft_port.visible:
			_shaft_port.rotation.z = _shaft_angle
		if _shaft_stbd != null and is_instance_valid(_shaft_stbd) and _shaft_stbd.visible:
			_shaft_stbd.rotation.z = -_shaft_angle

	# Throttled Comms rack LED pulse (6 Hz ONLY when Comms LED rack is visible on Deck 02)
	if _comms_led_mm != null and is_instance_valid(_comms_led_mm) and _comms_led_mm.visible:
		_comms_led_accum += sdt
		if _comms_led_accum >= 0.16:
			_comms_led_accum = 0.0
			_update_comms_led_pulse()

	# Throttled VLS 48-Cell LED board + CODAG/Fuel live gauge bars (4 Hz ONLY on matching decks)
	_gauge_sync_accum += sdt
	if _gauge_sync_accum >= 0.25:
		_gauge_sync_accum = 0.0
		if eff_deck == "D-01" or _last_vls_hash == -1:
			_sync_vls_48_board(telemetry)
		if eff_deck == "D-02" or room_id == "11a_damage_ctrl_gal":
			_sync_codag_and_fuel_gauges(telemetry, eng_load)

	# 6. CPU-Drawn CIC Radar (4 Hz) & Zarya-M Sonar Waterfall (3 Hz) — ONLY when inside Deck 02!
	if is_inside and eff_deck == "D02":
		if _sonar_ping_flash > 0.0:
			_sonar_ping_flash = maxf(0.0, _sonar_ping_flash - sdt * 1.35)
		_sonar_auto_ping_t += sdt
		if _sonar_auto_ping_t >= 6.5:
			_sonar_auto_ping_t = 0.0
			_sonar_ping_flash = maxf(_sonar_ping_flash, 0.72)

		_cic_radar_accum += sdt
		if _cic_radar_accum >= CIC_RADAR_INTERVAL:
			_cic_radar_accum = 0.0
			_sync_c4isr_buffers()
			_render_cic_radar_texture(telemetry)

		_sonar_accum += sdt
		if _sonar_accum >= SONAR_INTERVAL:
			_sonar_accum = 0.0
			_render_sonar_texture(telemetry)

	# 7. Living crew room-aware culling + hard cap <= 2 nearest visible crew -> strictly <= 31 DC across all 15 rooms!
	_step_living_crew(sdt, walk_local_pos, is_inside, eff_deck, room_id)

	# 8. Procedural CODAG Engine Room Hum Audio modulated by deck proximity & engine load
	_step_codag_audio(walk_local_pos, is_inside, eng_load)


func _sync_dynamic_hardware_visibility(eff_deck: String, room_id: String, walk_pos: Vector3, is_inside: bool) -> void:
	var active_vis: bool = is_inside and _interior_visible
	var is_d02: bool = active_vis and eff_deck == "D02"
	var show_cic: bool = is_d02 and (room_id == "02_cic" or walk_pos.z < -0.5)
	var show_comms: bool = is_d02 and (room_id == "03_comms" or (walk_pos.z >= -4.2 and walk_pos.z <= 5.6))
	var show_sonar: bool = is_d02 and (room_id == "04_fc_sonar" or walk_pos.z >= 1.6)
	var show_vls: bool = active_vis and eff_deck == "D-01" and (room_id == "10_vls_48cell" or walk_pos.z <= -14.5)
	var is_codag_view: bool = active_vis and ((eff_deck == "D-02" and room_id == "13_codag_main") or (eff_deck == "D-01" and room_id == "11a_damage_ctrl_gal"))
	var show_gauges: bool = active_vis and (eff_deck == "D-02" or (eff_deck == "D-01" and room_id == "11a_damage_ctrl_gal"))
	var show_codag_lbl: bool = is_codag_view and walk_pos.z >= 4.0
	var show_fuel_lbl: bool = active_vis and eff_deck == "D-02" and room_id == "15_fuel_jp5_pumps"

	if _cic_radar_mi != null and is_instance_valid(_cic_radar_mi) and _cic_radar_mi.visible != show_cic:
		_cic_radar_mi.visible = show_cic
	if _cic_sweep_arm != null and is_instance_valid(_cic_sweep_arm) and _cic_sweep_arm.visible != show_cic:
		_cic_sweep_arm.visible = show_cic
	if _comms_led_mm != null and is_instance_valid(_comms_led_mm) and _comms_led_mm.visible != show_comms:
		_comms_led_mm.visible = show_comms
	if _sonar_mi != null and is_instance_valid(_sonar_mi) and _sonar_mi.visible != show_sonar:
		_sonar_mi.visible = show_sonar
	if _vls_board_mm != null and is_instance_valid(_vls_board_mm) and _vls_board_mm.visible != show_vls:
		_vls_board_mm.visible = show_vls
	if _vls_board_label != null and is_instance_valid(_vls_board_label) and _vls_board_label.visible != show_vls:
		_vls_board_label.visible = show_vls
	if _shaft_port != null and is_instance_valid(_shaft_port) and _shaft_port.visible != is_codag_view:
		_shaft_port.visible = is_codag_view
	if _shaft_stbd != null and is_instance_valid(_shaft_stbd) and _shaft_stbd.visible != is_codag_view:
		_shaft_stbd.visible = is_codag_view
	if _gauge_bars_mm != null and is_instance_valid(_gauge_bars_mm) and _gauge_bars_mm.visible != show_gauges:
		_gauge_bars_mm.visible = show_gauges
	if _codag_gauge_label != null and is_instance_valid(_codag_gauge_label) and _codag_gauge_label.visible != show_codag_lbl:
		_codag_gauge_label.visible = show_codag_lbl
	if _fuel_gauge_label != null and is_instance_valid(_fuel_gauge_label) and _fuel_gauge_label.visible != show_fuel_lbl:
		_fuel_gauge_label.visible = show_fuel_lbl


# ==============================================================================
# 1. CONSOLIDATED STATIC GEOMETRY BUILDER (6 ARRAYMESHES <= 8 TARGET, LAYER 4)
# ==============================================================================

func _reg_mat(mat: Material) -> Material:
	_owned_materials.append(mat)
	return mat


func _build_consolidated_static_geometry() -> void:
	var st_bulk := SurfaceTool.new();  st_bulk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_grate := SurfaceTool.new(); st_grate.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_mach := SurfaceTool.new();  st_mach.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_wood := SurfaceTool.new();  st_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_emis := SurfaceTool.new();  st_emis.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_decal := SurfaceTool.new(); st_decal.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Build all 4 below-bridge decks (15 compartments) + all 8 inclined stairways S1..S8
	_build_deck02_ops(st_bulk, st_grate, st_mach, st_wood, st_emis, st_decal)
	_build_deck01_living(st_bulk, st_grate, st_mach, st_wood, st_emis, st_decal)
	_build_deckm1_weapons_logistics(st_bulk, st_grate, st_mach, st_wood, st_emis)
	_build_deckm2_propulsion_fuel(st_bulk, st_grate, st_mach, st_wood, st_emis)
	_build_all_8_stairs(st_bulk, st_grate, st_mach, st_wood, st_emis)

	var steel_nrm: Texture2D = WorldBuilderUtils.load_tex("naval_steel_normal.png")
	var grate_tex: Texture2D = WorldBuilderUtils.load_tex("interiors/military/art_steel_grating.png")
	var wood_nrm: Texture2D = WorldBuilderUtils.load_tex("wood_interior_normal.png")
	var east_sea_tex: Texture2D = WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")

	# 1. Matte Painted Naval Bulkheads & Structural Frames (1 DC)
	var m_bulk := StandardMaterial3D.new()
	m_bulk.vertex_color_use_as_albedo = true
	m_bulk.albedo_color = Color.WHITE
	m_bulk.roughness = 0.80
	m_bulk.metallic = 0.12
	m_bulk.metallic_specular = 0.22
	if steel_nrm != null:
		m_bulk.normal_enabled = true
		m_bulk.normal_texture = steel_nrm
		m_bulk.normal_scale = 0.28
		m_bulk.uv1_scale = Vector3(0.32, 0.32, 0.32)
		m_bulk.uv1_triplanar = true
		m_bulk.uv1_triplanar_sharpness = 4.5
		m_bulk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_reg_mat(m_bulk)
	_commit_static_mesh("InteriorBulkheadsMesh", st_bulk, m_bulk)

	# 2. Anti-Slip Steel Grating & Naval Decking (1 DC, reusing art_steel_grating.png)
	var m_grate := StandardMaterial3D.new()
	m_grate.vertex_color_use_as_albedo = true
	m_grate.albedo_color = Color.WHITE
	m_grate.roughness = 0.72
	m_grate.metallic = 0.24
	m_grate.metallic_specular = 0.25
	if grate_tex != null:
		m_grate.albedo_texture = grate_tex
	if steel_nrm != null:
		m_grate.normal_enabled = true
		m_grate.normal_texture = steel_nrm
		m_grate.normal_scale = 0.35
	m_grate.uv1_scale = Vector3(0.50, 0.50, 0.50)
	m_grate.uv1_triplanar = true
	m_grate.uv1_triplanar_sharpness = 4.5
	m_grate.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_reg_mat(m_grate)
	_commit_static_mesh("InteriorGratingDecksMesh", st_grate, m_grate)

	# 3. Dark Gunmetal Machinery, VLS Canisters, Engines, Consoles & Yellow Rails (1 DC)
	var m_mach := StandardMaterial3D.new()
	m_mach.vertex_color_use_as_albedo = true
	m_mach.albedo_color = Color.WHITE
	m_mach.roughness = 0.56
	m_mach.metallic = 0.42
	m_mach.metallic_specular = 0.28
	if steel_nrm != null:
		m_mach.normal_enabled = true
		m_mach.normal_texture = steel_nrm
		m_mach.normal_scale = 0.30
		m_mach.uv1_scale = Vector3(0.40, 0.40, 0.40)
		m_mach.uv1_triplanar = true
		m_mach.uv1_triplanar_sharpness = 4.5
		m_mach.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_reg_mat(m_mach)
	_commit_static_mesh("InteriorMachineryMesh", st_mach, m_mach)

	# 4. Warm Wood, Brass Wardroom Trim, Fabrics, Mattresses & Dry Provisions (1 DC)
	var m_wood := StandardMaterial3D.new()
	m_wood.vertex_color_use_as_albedo = true
	m_wood.albedo_color = Color.WHITE
	m_wood.roughness = 0.72
	m_wood.metallic = 0.05
	m_wood.metallic_specular = 0.22
	if wood_nrm != null:
		m_wood.normal_enabled = true
		m_wood.normal_texture = wood_nrm
		m_wood.normal_scale = 0.24
		m_wood.uv1_scale = Vector3(0.45, 0.45, 0.45)
		m_wood.uv1_triplanar = true
		m_wood.uv1_triplanar_sharpness = 4.0
		m_wood.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_reg_mat(m_wood)
	_commit_static_mesh("InteriorWardroomWoodMesh", st_wood, m_wood)

	# 5. Unshaded Emissive Ceiling LED Troughs, Console Glows & Indicator Accents (1 DC)
	var m_emis := StandardMaterial3D.new()
	m_emis.vertex_color_use_as_albedo = true
	m_emis.albedo_color = Color.WHITE
	m_emis.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_reg_mat(m_emis)
	_commit_static_mesh("InteriorEmissiveAccentsMesh", st_emis, m_emis)

	# 6. Textured East Sea Chart & Readiness Map Panel (1 DC)
	var m_decal := StandardMaterial3D.new()
	m_decal.vertex_color_use_as_albedo = true
	m_decal.albedo_color = Color(0.95, 0.98, 1.0)
	if east_sea_tex != null:
		m_decal.albedo_texture = east_sea_tex
	m_decal.roughness = 0.45
	m_decal.metallic = 0.04
	m_decal.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_reg_mat(m_decal)
	_commit_static_mesh("InteriorChartDecalMesh", st_decal, m_decal)


func _commit_static_mesh(mesh_name: String, st: SurfaceTool, mat: Material) -> void:
	var am: ArrayMesh = st.commit()
	if am == null or am.get_surface_count() == 0:
		return
	am.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = am
	mi.layers = LAYER_INTERIOR
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16.0
	_interior_root.add_child(mi)


# ==============================================================================
# DECK 02 (Y = 9.00 .. 12.15, X[-4.40..+4.40]): 02_cic, 03_comms, 04_fc_sonar
# ==============================================================================

func _build_deck02_ops(
	st_bulk: SurfaceTool,
	st_grate: SurfaceTool,
	st_mach: SurfaceTool,
	st_wood: SurfaceTool,
	st_emis: SurfaceTool,
	st_decal: SurfaceTool
) -> void:
	var y0: float = DECK_02_Y
	var y1: float = DECK_02_CEIL
	var x0: float = -4.40
	var x1: float = 4.40

	var c_wall := Color(0.32, 0.38, 0.46)
	var c_dado := Color(0.18, 0.24, 0.34)
	var c_ceil := Color(0.24, 0.28, 0.34)
	var c_deck := Color(0.44, 0.50, 0.56)
	var c_console := Color(0.18, 0.22, 0.28)
	var c_rack := Color(0.20, 0.24, 0.30)
	var c_trim := Color(0.56, 0.62, 0.68)
	var c_chair := Color(0.16, 0.20, 0.26)
	var c_cyan := Color(0.24, 0.92, 1.0)
	var c_green := Color(0.22, 0.98, 0.52)
	var c_amber := Color(1.0, 0.78, 0.24)
	var c_led := Color(0.84, 0.95, 1.0)
	var c_haz := Color(0.92, 0.74, 0.14)

	# --- DECK 02 FLOOR WITH OPEN CUTOUTS FOR S2 (X[-4.35..-3.25], Z[-8.65..-5.00]) & S3 (X[+3.25..+4.35], Z[+4.60..+8.45]) ---
	# Forward CIC full floor (Z[-13.80..-8.65])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, -11.225), Vector3(8.80, 0.12, 5.15), c_deck)
	# Around S2 stair cutout (Z[-8.65..-5.00], keep X[-3.25..+4.40])
	_st_box(st_grate, Vector3(0.575, y0 - 0.06, -6.825), Vector3(7.65, 0.12, 3.65), c_deck)
	# Mid-Deck 02 full floor (Z[-5.00..+4.60])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, -0.20), Vector3(8.80, 0.12, 9.60), c_deck)
	# Around S3 stair cutout (Z[+4.60..+8.45], keep X[-4.40..+3.25])
	_st_box(st_grate, Vector3(-0.575, y0 - 0.06, 6.525), Vector3(7.65, 0.12, 3.85), c_deck)
	# Aft Sonar floor strip (Z[+8.45..+9.10])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, 8.775), Vector3(8.80, 0.12, 0.65), c_deck)

	# --- DECK 02 CEILING WITH OPEN CUTOUT FOR S1 STAIRWELL (X[-0.72..+0.72], Z[-5.45..-1.55]) ---
	_st_box(st_bulk, Vector3(0.0, y1 + 0.06, -9.625), Vector3(8.80, 0.12, 8.35), c_ceil)
	_st_box(st_bulk, Vector3(-2.56, y1 + 0.06, -3.50), Vector3(3.68, 0.12, 3.90), c_ceil)
	_st_box(st_bulk, Vector3( 2.56, y1 + 0.06, -3.50), Vector3(3.68, 0.12, 3.90), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.06, 3.775), Vector3(8.80, 0.12, 10.65), c_ceil)

	# --- S1 BRIDGE-TO-CIC STAIRWELL VERTICAL CASING INSIDE MAST PEDESTAL (Y = 12.14 .. 14.74, Z = -4.94..-1.55) ---
	# Starts at Z = -4.94 where W1B's Layer-1 Bridge-to-Mast doorway tunnel ends (zero Z-fighting!)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_bulk, Vector3(sx * 0.72, 13.44, -3.245), Vector3(0.10, 2.60, 3.40), c_wall)
		# Lower stairwell collar sealing Y in [12.14..12.62] along Z in [-5.45..-4.94] cleanly behind Portal 1 walls
		_st_box(st_bulk, Vector3(sx * 0.72, 12.38, -5.195), Vector3(0.10, 0.48, 0.51), c_wall)
	_st_box(st_bulk, Vector3(0.0, 14.74, -3.245), Vector3(1.54, 0.10, 3.40), c_ceil)
	_st_box(st_bulk, Vector3(0.0, 13.44, -1.55), Vector3(1.54, 2.60, 0.10), c_wall)
	# Bridge-to-CIC vestibule overhead LED strip
	_st_box(st_emis, Vector3(0.0, 14.66, -3.45), Vector3(0.18, 0.04, 2.10), c_led)
	# Side enclosure panels below S1 flight inside CIC aft (Z[-5.45..-2.20], encloses underside cleanly!)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_bulk, Vector3(sx * 0.72, 10.58, -3.825), Vector3(0.10, 3.15, 3.25), c_dado)
	_st_box(st_bulk, Vector3(0.0, 10.58, -5.45), Vector3(1.52, 3.15, 0.10), c_dado)
	# Backing riser collar closing Y in [12.14..12.59] behind Layer-1 Portal 1 apron (Z = -5.46) -> 0 void & 0 Z-fight!
	_st_box(st_bulk, Vector3(0.0, 12.365, -5.465), Vector3(1.52, 0.45, 0.05), c_dado)

	# --- PERIMETER WALLS (X = +-4.40, Z = -13.80, Z = +9.10) ---
	for sx: float in [-1.0, 1.0]:
		var wx: float = sx * 4.44
		_st_box(st_bulk, Vector3(wx, y0 + 0.60, -2.35), Vector3(0.12, 1.20, 22.90), c_dado)
		_st_box(st_bulk, Vector3(wx, y0 + 2.18, -2.35), Vector3(0.12, 1.96, 22.90), c_wall)
		# Structural vertical I-ribs along outer hull bulkheads
		for rz: float in [-11.5, -8.5, -5.5, -2.2, 0.8, 3.6, 6.4]:
			_st_box(st_mach, Vector3(sx * 4.34, (y0 + y1) * 0.5, rz), Vector3(0.10, y1 - y0, 0.14), c_console)
	# Bow CIC wall (Z = -13.80) & Aft Sonar wall (Z = +9.10)
	_st_box(st_bulk, Vector3(0.0, (y0 + y1) * 0.5, -13.86), Vector3(8.92, y1 - y0, 0.12), c_wall)
	_st_box(st_bulk, Vector3(0.0, (y0 + y1) * 0.5,   9.16), Vector3(8.92, y1 - y0, 0.12), c_wall)

	# --- TRANSVERSE BULKHEADS ON DECK 02 ---
	# 1. CIC <-> Comms bulkhead at Z = -2.20 with DUAL Port/Stbd doors flanking S1 stairwell!
	# Port door: X[-2.30..-1.00], Stbd door: X[+1.00..+2.30], Center S1 shaft open X[-0.72..+0.72]
	_st_box(st_bulk, Vector3(-3.35, (y0 + y1) * 0.5, -2.20), Vector3(2.10, y1 - y0, 0.16), c_wall)
	_st_box(st_bulk, Vector3( 3.35, (y0 + y1) * 0.5, -2.20), Vector3(2.10, y1 - y0, 0.16), c_wall)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_bulk, Vector3(sx * 0.86, (y0 + y1) * 0.5, -2.20), Vector3(0.28, y1 - y0, 0.16), c_wall)
		_st_box(st_bulk, Vector3(sx * 1.65, y1 - 0.50, -2.20), Vector3(1.36, 1.00, 0.16), c_wall)
		_add_door_frame(st_mach, st_emis, Vector3(sx * 1.65, y0, -2.20), 1.30, 2.15, true, c_haz)

	# 2. Comms <-> FC/Sonar bulkhead at Z = +3.60 (single centered door X[-0.70..+0.70])
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, x0, x1, y0, y1, 3.60, -0.70, 0.70, 2.15, c_wall, c_haz)

	# --- CEILING LED TROUGHS (DECK 02) ---
	for lz: float in [-12.0, -8.2, -4.4, 0.8, 6.4]:
		for sx: float in [-1.85, 1.85]:
			_st_box(st_mach, Vector3(sx, y1 - 0.04, lz), Vector3(0.28, 0.06, 2.10), c_console)
			_st_box(st_emis, Vector3(sx, y1 - 0.075, lz), Vector3(0.20, 0.025, 1.98), c_led)

	# --- ROOM 02_cic (Z in [-13.80 .. -2.20]) FURNISHINGS ---
	# 1. Central Illuminated 3D Tactical Table at (0, 9.00, -8.20)
	_st_box(st_mach, Vector3(0.0, y0 + 0.42, -8.20), Vector3(1.85, 0.84, 1.15), c_console)
	_st_box(st_mach, Vector3(0.0, y0 + 0.88, -8.20), Vector3(2.26, 0.10, 1.52), c_trim)
	_st_box(st_emis, Vector3(0.0, y0 + 0.935, -8.20), Vector3(1.94, 0.018, 1.24), Color(0.05, 0.34, 0.50))
	# Glowing tactical range rings on table top
	_st_box(st_emis, Vector3(0.0, y0 + 0.948, -8.20), Vector3(1.86, 0.010, 0.025), c_cyan)
	_st_box(st_emis, Vector3(0.0, y0 + 0.948, -8.20), Vector3(0.025, 0.010, 1.16), c_cyan)

	# 2. Bow Wall Screen Bezels: Left = Poliment AESA (-1.85, 10.75, -13.68), Right = Tactical Readiness (+1.85, 10.75, -13.68)
	_st_box(st_mach, Vector3(-1.85, 10.75, -13.74), Vector3(2.96, 1.88, 0.10), c_console)
	_st_box(st_mach, Vector3( 1.85, 10.75, -13.74), Vector3(2.96, 1.88, 0.10), c_console)
	_st_box(st_emis, Vector3(-1.85, 11.72, -13.70), Vector3(2.60, 0.05, 0.04), c_cyan)
	_st_box(st_emis, Vector3( 1.85, 11.72, -13.70), Vector3(2.60, 0.05, 0.04), c_green)
	# Right Bow Wall Tactical Readiness East Sea Map Panel (UV mapped onto st_decal!)
	_st_uv_quad(
		st_decal,
		Vector3(0.48,  9.90, -13.68),
		Vector3(0.48, 11.60, -13.68),
		Vector3(3.22, 11.60, -13.68),
		Vector3(3.22,  9.90, -13.68),
		Vector2(0.0, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)
	)
	# Readiness LED column indicators along bottom of right board
	for ri: int in range(6):
		var rx: float = 0.72 + float(ri) * 0.44
		_st_box(st_emis, Vector3(rx, 9.72, -13.68), Vector3(0.28, 0.08, 0.03), c_green if ri < 4 else c_amber)

	# 3. Master Fire-Control Lectern at (0.0, 9.00, -11.40)
	_st_box(st_mach, Vector3(0.0, y0 + 0.50, -11.40), Vector3(1.26, 1.00, 0.62), c_console)
	_st_box(st_mach, Vector3(0.0, y0 + 1.04, -11.44), Vector3(1.34, 0.08, 0.70), c_trim, Vector3(0.24, 0.0, 0.0))
	_st_box(st_emis, Vector3(-0.34, y0 + 1.09, -11.46), Vector3(0.44, 0.025, 0.34), c_cyan, Vector3(0.24, 0.0, 0.0))
	_st_box(st_emis, Vector3( 0.34, y0 + 1.09, -11.46), Vector3(0.44, 0.025, 0.34), c_amber, Vector3(0.24, 0.0, 0.0))

	# 4. 4 Curved Poliment AESA Operator Consoles + Chairs (flanking Port & Stbd fwd CIC)
	var con_specs: Array[Array] = [
		[-3.25, -12.10,  0.34],
		[-3.45, -10.30,  0.18],
		[ 3.25, -12.10, -0.34],
		[ 3.45, -10.30, -0.18],
	]
	for cs: Array in con_specs:
		var cx: float = float(cs[0])
		var cz: float = float(cs[1])
		var cyaw: float = float(cs[2])
		var xf := Transform3D(Basis(Vector3.UP, cyaw), Vector3(cx, y0, cz))
		_st_box_xf(st_mach, xf, Vector3(0.0, 0.44, 0.0), Vector3(1.38, 0.88, 0.68), c_console)
		_st_box_xf(st_mach, xf, Vector3(0.0, 1.24, -0.16), Vector3(1.32, 0.72, 0.14), c_rack, Vector3(-0.12, 0.0, 0.0))
		_st_box_xf(st_emis, xf, Vector3(-0.30, 1.24, -0.07), Vector3(0.52, 0.48, 0.03), c_cyan)
		_st_box_xf(st_emis, xf, Vector3( 0.30, 1.24, -0.07), Vector3(0.52, 0.48, 0.03), c_green)
		# Operator swivel chair behind console
		var ch_xf := Transform3D(Basis(Vector3.UP, cyaw), xf * Vector3(0.0, 0.0, 0.78))
		_st_cyl(st_mach, ch_xf.origin + Vector3(0.0, 0.25, 0.0), 0.24, 0.05, 0.50, c_console, 8)
		_st_box_xf(st_wood, ch_xf, Vector3(0.0, 0.52, 0.0), Vector3(0.50, 0.09, 0.48), c_chair)
		_st_box_xf(st_wood, ch_xf, Vector3(0.0, 0.86, 0.22), Vector3(0.48, 0.64, 0.09), c_chair)

	# --- ROOM 03_comms (Z in [-2.20 .. +3.60]) FURNISHINGS ---
	# Port & Starboard Military Encryption & HF/VHF/UHF Transceiver Racks
	for rz: float in [-1.25, -0.15, 1.95, 2.95]:
		_st_box(st_mach, Vector3(-3.82, y0 + 1.15, rz), Vector3(0.78, 2.30, 0.92), c_rack)
		_st_box(st_mach, Vector3( 3.82, y0 + 1.15, rz), Vector3(0.78, 2.30, 0.92), c_rack)
		_st_box(st_emis, Vector3(-3.41, y0 + 1.72, rz), Vector3(0.02, 0.16, 0.64), c_green)
		_st_box(st_emis, Vector3( 3.41, y0 + 1.72, rz), Vector3(0.02, 0.16, 0.64), c_cyan)
	# Starboard mid transceiver stack
	_st_box(st_mach, Vector3(3.82, y0 + 1.15, 0.90), Vector3(0.78, 2.30, 0.92), c_rack)
	# Overhead steel cable trays running full length of 03_comms
	for sx: float in [-1.45, 1.45]:
		_st_box(st_mach, Vector3(sx, y1 - 0.28, 0.70), Vector3(0.44, 0.08, 5.40), c_trim)
	# SATCOM Terminal Desk at (-3.10, 9.00, +0.80) + Operator Stool
	_st_box(st_mach, Vector3(-3.30, y0 + 0.42, 0.80), Vector3(0.95, 0.84, 1.55), c_console)
	_st_box(st_mach, Vector3(-3.55, y0 + 1.16, 0.80), Vector3(0.16, 0.56, 1.32), c_rack)
	_st_box(st_emis, Vector3(-3.45, y0 + 1.16, 0.80), Vector3(0.03, 0.42, 1.12), c_cyan)
	_st_cyl(st_mach, Vector3(-2.35, y0 + 0.26, 0.80), 0.22, 0.05, 0.52, c_console, 8)
	_st_cyl(st_wood, Vector3(-2.35, y0 + 0.53, 0.80), 0.21, 0.21, 0.07, c_chair, 10)

	# --- ROOM 04_fc_sonar (Z in [+3.60 .. +9.10]) FURNISHINGS ---
	# Zarya-M Hydroacoustic Sonar Waterfall Console at (-2.80, 9.00, +6.40) (faces +X!)
	_st_box(st_mach, Vector3(-3.35, y0 + 0.46, 6.40), Vector3(1.12, 0.92, 2.35), c_console)
	_st_box(st_mach, Vector3(-3.62, y0 + 1.42, 6.40), Vector3(0.24, 1.08, 2.24), c_rack)
	_st_box(st_emis, Vector3(-3.46, y0 + 2.00, 6.40), Vector3(0.04, 0.06, 1.85), c_cyan)
	# Operator chair at Sonar console
	_st_cyl(st_mach, Vector3(-2.22, y0 + 0.26, 6.40), 0.22, 0.05, 0.52, c_console, 8)
	_st_box(st_wood, Vector3(-2.22, y0 + 0.53, 6.40), Vector3(0.46, 0.08, 0.46), c_chair)
	# 5P-10 Puma & Paket-NK Fire-Control Server Banks along Aft Wall (Z = +8.68)
	for sx: float in [-2.60, -1.25, 0.10, 1.45]:
		_st_box(st_mach, Vector3(sx, y0 + 1.18, 8.68), Vector3(1.08, 2.36, 0.68), c_rack)
		_st_box(st_emis, Vector3(sx, y0 + 1.85, 8.32), Vector3(0.76, 0.14, 0.03), c_amber if sx > 0.0 else c_cyan)


# ==============================================================================
# DECK 01 (Y = 5.45 .. 8.65): 05_captain_wardroom, 06_galley_mess, 07_sickbay, 08_crew_berthing
# ==============================================================================

func _build_deck01_living(
	st_bulk: SurfaceTool,
	st_grate: SurfaceTool,
	st_mach: SurfaceTool,
	st_wood: SurfaceTool,
	st_emis: SurfaceTool,
	st_decal: SurfaceTool
) -> void:
	var y0: float = DECK_01_Y
	var y1: float = DECK_01_CEIL

	var c_wall_warm := Color(0.76, 0.72, 0.64)
	var c_wall_med  := Color(0.86, 0.90, 0.92)
	var c_wall_crew := Color(0.58, 0.63, 0.68)
	var c_dado_navy := Color(0.20, 0.28, 0.40)
	var c_ceil      := Color(0.82, 0.84, 0.86)
	var c_deck_tile := Color(0.52, 0.55, 0.58)
	var c_teak      := Color(0.46, 0.28, 0.15)
	var c_birch     := Color(0.72, 0.56, 0.36)
	var c_brass     := Color(0.82, 0.66, 0.24)
	var c_navy_fab  := Color(0.14, 0.24, 0.42)
	var c_white_fab := Color(0.92, 0.93, 0.95)
	var c_steel_br  := Color(0.76, 0.80, 0.84)
	var c_dark_st   := Color(0.22, 0.25, 0.29)
	var c_red_med   := Color(0.86, 0.16, 0.16)
	var c_blue_strp := Color(0.16, 0.48, 0.84)
	var c_led_warm  := Color(1.0, 0.94, 0.80)
	var c_led_med   := Color(0.94, 0.99, 1.0)
	var c_green     := Color(0.18, 0.96, 0.46)
	var c_haz       := Color(0.92, 0.74, 0.14)

	# --- DECK 01 FLOOR SLABS WITH OPEN CUTOUTS FOR S4 (X[-0.62..+0.62], Z[-13.45..-9.55]) & S5 (X[-0.68..+0.68], Z[+24.55..+28.45]) ---
	# 05_captain_wardroom floor (Z[-14.50..-4.80], X[-4.70..+4.70]) split cleanly around S4
	_st_box(st_wood, Vector3(0.0, y0 - 0.05, -13.975), Vector3(9.40, 0.10, 1.05), c_teak)
	_st_box(st_wood, Vector3(-2.66, y0 - 0.05, -11.50), Vector3(4.08, 0.10, 3.90), c_teak)
	_st_box(st_wood, Vector3( 2.66, y0 - 0.05, -11.50), Vector3(4.08, 0.10, 3.90), c_teak)
	_st_box(st_wood, Vector3(0.0, y0 - 0.05, -7.175), Vector3(9.40, 0.10, 4.75), c_teak)
	# 06_galley_mess floor (Z[-4.80..+9.60], X[-4.70..+4.70])
	_st_box(st_grate, Vector3(0.0, y0 - 0.05, 2.40), Vector3(9.40, 0.10, 14.40), c_deck_tile)
	# 07_sickbay floor (Z[+9.60..+21.90], X[-2.30..+4.50] -> strictly clears Port Boat Bay!)
	_st_box(st_grate, Vector3(1.10, y0 - 0.05, 15.75), Vector3(6.80, 0.10, 12.30), Color(0.76, 0.80, 0.82))
	# 08_crew_berthing floor (Z[+21.90..+32.30], X[-4.65..+4.65]) split cleanly around S5
	_st_box(st_grate, Vector3(0.0, y0 - 0.05, 23.225), Vector3(9.30, 0.10, 2.65), c_deck_tile)
	_st_box(st_grate, Vector3(-2.665, y0 - 0.05, 26.50), Vector3(3.97, 0.10, 3.90), c_deck_tile)
	_st_box(st_grate, Vector3( 2.665, y0 - 0.05, 26.50), Vector3(3.97, 0.10, 3.90), c_deck_tile)
	_st_box(st_grate, Vector3(0.0, y0 - 0.05, 30.375), Vector3(9.30, 0.10, 3.85), c_deck_tile)

	# --- DECK 01 CEILING SLABS WITH OPEN CUTOUTS FOR S2 (X[-4.35..-3.25], Z[-8.65..-5.00]) & S3 (X[+3.25..+4.35], Z[+4.60..+8.45]) ---
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, -11.575), Vector3(9.40, 0.10, 5.85), c_ceil)
	_st_box(st_bulk, Vector3(0.725, y1 + 0.05, -6.825), Vector3(7.95, 0.10, 3.65), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, -0.20), Vector3(9.40, 0.10, 9.60), c_ceil)
	_st_box(st_bulk, Vector3(-0.725, y1 + 0.05, 6.525), Vector3(7.95, 0.10, 3.85), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, 9.025), Vector3(9.40, 0.10, 1.15), c_ceil)
	# Sickbay & Berthing ceilings
	_st_box(st_bulk, Vector3(1.10, y1 + 0.05, 15.75), Vector3(6.80, 0.10, 12.30), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, 27.10), Vector3(9.30, 0.10, 10.40), c_ceil)

	# --- DECK 01 PERIMETER WALLS ---
	# 05_captain_wardroom + 06_galley_mess Port Wall (X = -4.70, Z[-14.50..+9.60])
	_st_box(st_bulk, Vector3(-4.76, (y0 + y1) * 0.5, -9.65), Vector3(0.12, y1 - y0, 9.70), c_wall_warm)
	_st_box(st_bulk, Vector3(-4.76, (y0 + y1) * 0.5,  2.40), Vector3(0.12, y1 - y0, 14.40), c_wall_crew)
	# Bow Wardroom Wall (Z = -14.50)
	_st_box(st_bulk, Vector3(0.0, (y0 + y1) * 0.5, -14.56), Vector3(9.52, y1 - y0, 0.12), c_wall_warm)

	# 05_captain_wardroom STARBOARD WALL (X = +4.70, Z[-14.50..-4.80]) WITH REAL CUTOUTS FOR:
	#   1) Starboard Porthole Window (Z in [-11.80..-9.80], Y in [6.65..7.55]) -> reveals real Layer-1 ocean & sky!
	#   2) Portal 2 Main Deck Doorway (Z in [-6.60..-5.40], Y in [5.45..7.50])!
	_st_box(st_bulk, Vector3(4.76, (y0 + y1) * 0.5, -13.15), Vector3(0.12, y1 - y0, 2.70), c_wall_warm) # fwd of porthole
	_st_box(st_bulk, Vector3(4.76, (y0 + 6.65) * 0.5, -10.80), Vector3(0.12, 6.65 - y0, 2.00), c_wall_warm) # below porthole
	_st_box(st_bulk, Vector3(4.76, (7.55 + y1) * 0.5, -10.80), Vector3(0.12, y1 - 7.55, 2.00), c_wall_warm) # above porthole
	_st_box(st_bulk, Vector3(4.76, (y0 + y1) * 0.5, -8.20), Vector3(0.12, y1 - y0, 3.20), c_wall_warm) # between porthole & Portal 2
	_st_box(st_bulk, Vector3(4.76, (7.50 + y1) * 0.5, -6.00), Vector3(0.12, y1 - 7.50, 1.20), c_wall_warm) # lintel above Portal 2
	_st_box(st_bulk, Vector3(4.76, (y0 + y1) * 0.5, -5.10), Vector3(0.12, y1 - y0, 0.60), c_wall_warm) # aft of Portal 2
	# Warm teak & brass interior porthole trim flush at X = +4.67 (zero Z-fighting with W1B Layer-1 recessed box X[4.68..X_outer]!)
	_st_box(st_wood, Vector3(4.66, 6.62, -10.80), Vector3(0.10, 0.09, 2.12), c_teak)
	_st_box(st_wood, Vector3(4.66, 7.58, -10.80), Vector3(0.10, 0.09, 2.12), c_teak)
	_st_box(st_wood, Vector3(4.66, 7.10, -11.83), Vector3(0.10, 1.02, 0.09), c_teak)
	_st_box(st_wood, Vector3(4.66, 7.10,  -9.77), Vector3(0.10, 1.02, 0.09), c_teak)
	_st_box(st_mach, Vector3(4.62, 6.65, -10.80), Vector3(0.04, 0.04, 2.04), c_brass)
	_st_box(st_mach, Vector3(4.62, 7.55, -10.80), Vector3(0.04, 0.04, 2.04), c_brass)
	# Portal 2 interior doorway casing flush at X = +4.66 (cleanly meets W1B Layer-1 jamb tunnel X[+4.68..X_outer]!)
	_st_box(st_mach, Vector3(4.66, 6.475, -6.64), Vector3(0.12, 2.12, 0.10), c_dark_st)
	_st_box(st_mach, Vector3(4.66, 6.475, -5.36), Vector3(0.12, 2.12, 0.10), c_dark_st)
	_st_box(st_mach, Vector3(4.66, 7.54,  -6.00), Vector3(0.12, 0.10, 1.38), c_dark_st)
	_st_box(st_mach, Vector3(4.66, 5.47,  -6.00), Vector3(0.14, 0.03, 1.20), c_haz)
	_st_box(st_emis, Vector3(4.64, 7.64,  -6.00), Vector3(0.04, 0.06, 0.56), c_green)

	# 06_galley_mess Starboard Wall (X = +4.70, Z[-4.80..+9.60])
	_st_box(st_bulk, Vector3(4.76, (y0 + y1) * 0.5, 2.40), Vector3(0.12, y1 - y0, 14.40), c_wall_crew)

	# 07_sickbay Perimeter Walls (X in [-2.30..+4.50], Z in [+9.60..+21.90])
	_st_box(st_bulk, Vector3(-2.36, (y0 + y1) * 0.5, 15.75), Vector3(0.12, y1 - y0, 12.30), c_wall_med)
	_st_box(st_bulk, Vector3( 4.56, (y0 + y1) * 0.5, 15.75), Vector3(0.12, y1 - y0, 12.30), c_wall_med)
	# Step closure at Z = +9.60 Port side (X[-4.70..-2.30]) & Z = +21.90 Port side (X[-4.65..-2.30])
	_st_box(st_bulk, Vector3(-3.50, (y0 + y1) * 0.5,  9.60), Vector3(2.44, y1 - y0, 0.16), c_wall_crew)
	_st_box(st_bulk, Vector3(-3.475, (y0 + y1) * 0.5, 21.90), Vector3(2.38, y1 - y0, 0.16), c_wall_crew)

	# 08_crew_berthing Perimeter Walls (X in [-4.65..+4.65], Z in [+21.90..+32.30])
	_st_box(st_bulk, Vector3(-4.71, (y0 + y1) * 0.5, 27.10), Vector3(0.12, y1 - y0, 10.40), c_wall_crew)
	_st_box(st_bulk, Vector3( 4.71, (y0 + y1) * 0.5, 27.10), Vector3(0.12, y1 - y0, 10.40), c_wall_crew)
	# Aft Berthing Wall (Z = +32.30) WITH REAL CUTOUT FOR PORTAL 3 HANGAR DOORWAY (X in [+1.95..+3.25], Y[5.45..7.55])!
	_st_box(st_bulk, Vector3(-1.35, (y0 + y1) * 0.5, 32.36), Vector3(6.60, y1 - y0, 0.12), c_wall_crew) # left of Portal 3
	_st_box(st_bulk, Vector3( 3.95, (y0 + y1) * 0.5, 32.36), Vector3(1.40, y1 - y0, 0.12), c_wall_crew) # right of Portal 3
	_st_box(st_bulk, Vector3( 2.60, (7.55 + y1) * 0.5, 32.36), Vector3(1.30, y1 - 7.55, 0.12), c_wall_crew) # lintel
	# Portal 3 interior doorway casing flush at Z = 32.26 (cleanly meets W1B Layer-1 tunnel Z[32.28..33.72], zero Z-fight!)
	_add_door_frame(st_mach, st_emis, Vector3(2.60, y0, 32.26), 1.30, 2.12, true, c_haz)

	# --- TRANSVERSE BULKHEADS ON DECK 01 (ALL ALIGNED ON X = -0.50, DOOR X[-1.20..+0.20]) ---
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, -4.70, 4.70, y0, y1, -4.80, -1.20, 0.20, 2.15, c_wall_warm, c_haz)
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, -2.30, 4.70, y0, y1,  9.60, -1.20, 0.20, 2.15, c_wall_crew, c_haz)
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, -2.30, 4.65, y0, y1, 21.90, -1.20, 0.20, 2.15, c_wall_crew, c_haz)

	# --- CEILING LED TROUGHS (DECK 01) ---
	for lz: float in [-12.0, -7.2, -1.8, 3.2, 7.6, 13.0, 18.2, 24.0, 29.8]:
		var cx_l: float = 1.0 if (lz > 9.6 and lz < 21.5) else 0.0
		var col_l: Color = c_led_med if (lz > 9.6 and lz < 21.5) else c_led_warm
		_st_box(st_mach, Vector3(cx_l, y1 - 0.04, lz), Vector3(0.32, 0.06, 2.20), c_dark_st)
		_st_box(st_emis, Vector3(cx_l, y1 - 0.075, lz), Vector3(0.24, 0.025, 2.06), col_l)

	# --- ROOM 05_captain_wardroom (Z[-14.50..-4.80]) FURNISHINGS ---
	# 1. Port Officer Chart Table (-3.10, 5.45, -10.80) with East Sea Map
	_st_box(st_wood, Vector3(-3.10, y0 + 0.39, -11.40), Vector3(0.92, 0.78, 0.42), c_teak)
	_st_box(st_wood, Vector3(-3.10, y0 + 0.39, -10.20), Vector3(0.92, 0.78, 0.42), c_teak)
	_st_box(st_wood, Vector3(-3.10, y0 + 0.80, -10.80), Vector3(1.10, 0.07, 1.85), c_teak)
	_st_uv_quad(
		st_decal,
		Vector3(-3.46, y0 + 0.845, -10.12),
		Vector3(-3.46, y0 + 0.845, -11.48),
		Vector3(-2.72, y0 + 0.845, -11.48),
		Vector3(-2.72, y0 + 0.845, -10.12),
		Vector2(0.0, 1.0), Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0)
	)
	# Brass desk lamp
	_st_cyl(st_mach, Vector3(-3.45, y0 + 0.98, -11.42), 0.08, 0.03, 0.28, c_brass, 8)
	_st_cyl(st_emis, Vector3(-3.40, y0 + 1.15, -11.42), 0.12, 0.07, 0.14, c_led_warm, 8)

	# 2. Miniature HQ-179 Project 22350 Showcase (-3.10, 5.45, -13.40)
	_st_box(st_wood, Vector3(-3.10, y0 + 0.46, -13.40), Vector3(1.75, 0.92, 0.62), c_teak)
	_st_box(st_mach, Vector3(-3.10, y0 + 0.95, -13.40), Vector3(1.80, 0.05, 0.68), c_brass)
	_st_box(st_mach, Vector3(-3.10, y0 + 1.04, -13.40), Vector3(1.42, 0.11, 0.19), Color(0.46, 0.50, 0.54))
	_st_box(st_mach, Vector3(-3.26, y0 + 1.15, -13.40), Vector3(0.32, 0.13, 0.15), Color(0.50, 0.54, 0.58))
	_st_cyl(st_mach, Vector3(-3.16, y0 + 1.32, -13.40), 0.08, 0.02, 0.28, Color(0.52, 0.48, 0.38), 4)
	_st_box(st_mach, Vector3(-2.78, y0 + 1.13, -13.40), Vector3(0.32, 0.10, 0.15), Color(0.46, 0.50, 0.54))

	# 3. Starboard Captain's Bunk (+3.20, 5.45, -12.80)
	_st_box(st_wood, Vector3(3.25, y0 + 0.28, -12.80), Vector3(1.24, 0.56, 2.16), c_teak)
	_st_box(st_wood, Vector3(3.25, y0 + 0.63, -12.80), Vector3(1.16, 0.16, 2.04), c_white_fab)
	_st_box(st_wood, Vector3(3.25, y0 + 0.72, -12.55), Vector3(1.14, 0.06, 1.44), c_navy_fab)
	_st_box(st_wood, Vector3(3.25, y0 + 0.76, -13.52), Vector3(0.76, 0.14, 0.36), c_white_fab)
	_st_box(st_wood, Vector3(3.25, y0 + 0.84, -13.86), Vector3(1.26, 0.76, 0.08), c_teak)

	# 4. 4-Outfit Naval Wardrobe (+4.05, 5.45, -9.20)
	_st_box(st_wood, Vector3(4.12, y0 + 1.06, -9.20), Vector3(0.76, 2.12, 1.14), c_teak)
	_st_box(st_mach, Vector3(3.72, y0 + 1.14, -9.36), Vector3(0.03, 0.24, 0.04), c_brass)
	_st_box(st_mach, Vector3(3.72, y0 + 1.14, -9.04), Vector3(0.03, 0.24, 0.04), c_brass)

	# 5. Tea Armchair & Hot Tea Tray (+2.55, 5.45, -7.80)
	_st_box(st_wood, Vector3(3.20, y0 + 0.24, -7.80), Vector3(0.74, 0.48, 0.80), c_navy_fab)
	_st_box(st_wood, Vector3(3.50, y0 + 0.64, -7.80), Vector3(0.18, 0.72, 0.80), c_navy_fab)
	_st_box(st_wood, Vector3(2.32, y0 + 0.28, -7.80), Vector3(0.68, 0.54, 0.76), c_teak)
	_st_box(st_wood, Vector3(2.32, y0 + 0.57, -7.80), Vector3(0.76, 0.05, 0.84), c_birch)
	_st_cyl(st_wood, Vector3(2.32, y0 + 0.67, -7.86), 0.09, 0.075, 0.16, c_white_fab, 8)
	_st_cyl(st_wood, Vector3(2.44, y0 + 0.64, -7.62), 0.04, 0.04, 0.08, c_white_fab, 8)
	_st_cyl(st_wood, Vector3(2.20, y0 + 0.64, -7.62), 0.04, 0.04, 0.08, c_white_fab, 8)

	# --- ROOM 06_galley_mess (Z[-4.80..+9.60]) FURNISHINGS ---
	# Port Stainless-Steel Naval Galley (X[-4.60..-1.80], Z[-3.50..+4.00])
	_st_box(st_mach, Vector3(-4.10, y0 + 0.46, 0.25), Vector3(0.95, 0.92, 7.20), c_steel_br)
	# Induction stoves & large naval steam kettles along port wall
	for kz: float in [-2.20, -0.80, 0.80, 2.40]:
		_st_box(st_mach, Vector3(-4.05, y0 + 0.95, kz), Vector3(0.66, 0.06, 0.66), c_dark_st)
		_st_cyl(st_mach, Vector3(-4.05, y0 + 1.18, kz), 0.26, 0.26, 0.42, c_steel_br, 10)
	# Overhead stainless range hood
	_st_box(st_mach, Vector3(-3.98, y0 + 2.28, 0.25), Vector3(1.12, 0.48, 6.80), c_steel_br)
	_st_box(st_emis, Vector3(-3.98, y0 + 2.02, 0.25), Vector3(0.24, 0.03, 6.20), c_led_warm)
	# Serving counter facing main aisle (X = -2.10, Z[-3.20..+3.80])
	_st_box(st_mach, Vector3(-2.12, y0 + 0.48, 0.30), Vector3(0.62, 0.96, 6.80), c_dado_navy)
	_st_box(st_mach, Vector3(-2.12, y0 + 0.98, 0.30), Vector3(0.72, 0.06, 6.90), c_steel_br)
	# Hot meal steam-table trays along serving counter
	for tz: float in [-1.8, -0.4, 1.0, 2.4]:
		_st_box(st_mach, Vector3(-2.12, y0 + 1.04, tz), Vector3(0.46, 0.08, 0.82), c_steel_br)

	# Starboard/Center Crew Mess Tables (X = +1.35, Z = -1.20 & Z = +2.40) with sea-fiddle rims, benches & meal trays
	for mz: float in [-1.20, 2.40]:
		_st_box(st_mach, Vector3(1.35, y0 + 0.38, mz), Vector3(1.45, 0.76, 0.42), c_dark_st)
		_st_box(st_wood, Vector3(1.35, y0 + 0.79, mz), Vector3(1.88, 0.07, 1.06), c_birch)
		# Sea-fiddle rims so plates never slide in 14m storm seas!
		_st_box(st_wood, Vector3(1.35, y0 + 0.84, mz - 0.51), Vector3(1.88, 0.05, 0.04), c_teak)
		_st_box(st_wood, Vector3(1.35, y0 + 0.84, mz + 0.51), Vector3(1.88, 0.05, 0.04), c_teak)
		for bz: float in [-0.82, 0.82]:
			_st_box(st_mach, Vector3(1.35, y0 + 0.24, mz + bz), Vector3(1.55, 0.48, 0.26), c_dark_st)
			_st_box(st_wood, Vector3(1.35, y0 + 0.50, mz + bz), Vector3(1.70, 0.06, 0.34), c_navy_fab)
		# Naval stainless meal trays
		for tx: float in [0.85, 1.85]:
			_st_box(st_mach, Vector3(tx, y0 + 0.84, mz - 0.22), Vector3(0.38, 0.03, 0.28), c_steel_br)
			_st_box(st_mach, Vector3(tx, y0 + 0.84, mz + 0.22), Vector3(0.38, 0.03, 0.28), c_steel_br)

	# --- ROOM 07_sickbay (X[-2.30..+4.50], Z[+9.60..+21.40]) FURNISHINGS ---
	# Medical treatment bed at (+2.40, 5.45, +14.50) with blue wave-restraint straps
	_st_box(st_mach, Vector3(2.40, y0 + 0.34, 14.50), Vector3(1.12, 0.68, 2.15), c_steel_br)
	_st_box(st_wood, Vector3(2.40, y0 + 0.76, 14.50), Vector3(1.04, 0.16, 2.04), c_white_fab)
	_st_box(st_wood, Vector3(2.40, y0 + 0.86, 13.72), Vector3(0.68, 0.12, 0.34), c_white_fab)
	# Twin blue storm wave-restraint straps across mattress
	_st_box(st_wood, Vector3(2.40, y0 + 0.855, 14.35), Vector3(1.06, 0.03, 0.14), c_blue_strp)
	_st_box(st_wood, Vector3(2.40, y0 + 0.855, 14.95), Vector3(1.06, 0.03, 0.14), c_blue_strp)
	# Bedside glowing green ECG Monitor + Oxygen Cylinder
	_st_box(st_mach, Vector3(3.65, y0 + 0.56, 13.80), Vector3(0.54, 1.12, 0.54), c_steel_br)
	_st_box(st_mach, Vector3(3.65, y0 + 1.32, 13.80), Vector3(0.18, 0.42, 0.52), c_dark_st)
	_st_box(st_emis, Vector3(3.54, y0 + 1.32, 13.80), Vector3(0.03, 0.30, 0.42), c_green)
	_st_cyl(st_mach, Vector3(3.65, y0 + 0.62, 15.20), 0.14, 0.14, 1.24, Color(0.16, 0.62, 0.34), 10)
	# Stainless medicine cabinet & medical desk along Starboard wall (X = +3.95)
	_st_box(st_mach, Vector3(4.02, y0 + 1.12, 17.60), Vector3(0.68, 2.24, 1.85), c_steel_br)
	_st_box(st_mach, Vector3(3.85, y0 + 0.44, 11.40), Vector3(0.92, 0.88, 1.75), c_steel_br)
	# Red-cross medical emblem on Sickbay Port bulkhead (X = -2.28, Z = +14.50)
	_st_box(st_bulk, Vector3(-2.28, y0 + 1.72, 14.50), Vector3(0.05, 0.92, 0.92), c_white_fab)
	_st_box(st_emis, Vector3(-2.24, y0 + 1.72, 14.50), Vector3(0.03, 0.64, 0.20), c_red_med)
	_st_box(st_emis, Vector3(-2.24, y0 + 1.72, 14.50), Vector3(0.03, 0.20, 0.64), c_red_med)

	# --- ROOM 08_crew_berthing (X[-4.65..+4.65], Z[+21.90..+32.30]) FURNISHINGS ---
	# Port & Starboard 2-Tier Naval Bunks + Steel Personal Lockers
	for sx: float in [-1.0, 1.0]:
		for bz: float in [24.20, 27.60]:
			var bx: float = sx * 3.65
			for px: float in [-0.52, 0.52]:
				for pz: float in [-1.04, 1.04]:
					_st_box(st_mach, Vector3(bx + px, y0 + 1.06, bz + pz), Vector3(0.06, 2.12, 0.06), c_steel_br)
			for tier: int in range(2):
				var by: float = y0 + 0.44 + float(tier) * 1.04
				_st_box(st_mach, Vector3(bx, by, bz), Vector3(1.06, 0.08, 2.10), c_dark_st)
				_st_box(st_wood, Vector3(bx, by + 0.10, bz), Vector3(0.98, 0.14, 2.00), c_white_fab)
				_st_box(st_wood, Vector3(bx, by + 0.18, bz + 0.22), Vector3(0.96, 0.05, 1.38), c_navy_fab)
				_st_box(st_wood, Vector3(bx, by + 0.20, bz - 0.72), Vector3(0.66, 0.11, 0.34), c_white_fab)
				# Aluminum storm sea-rail
				_st_box(st_mach, Vector3(bx - sx * 0.52, by + 0.26, bz), Vector3(0.04, 0.10, 1.36), c_steel_br)
		# Steel personal lockers
		for lz: float in [22.65, 29.80]:
			_st_box(st_bulk, Vector3(sx * 4.02, y0 + 1.04, lz), Vector3(0.76, 2.08, 1.10), c_dado_navy)
			_st_box(st_mach, Vector3(sx * 3.62, y0 + 1.15, lz), Vector3(0.03, 0.22, 0.05), c_brass)
	# Naval locker-side seating bench for Berthing Duty Sailor at (2.90, y0, 23.40), seat top = y0 + 0.46
	_st_box(st_mach, Vector3(2.90, y0 + 0.20, 23.02), Vector3(0.36, 0.40, 0.06), c_dark_st)
	_st_box(st_mach, Vector3(2.90, y0 + 0.20, 23.78), Vector3(0.36, 0.40, 0.06), c_dark_st)
	_st_box(st_wood, Vector3(2.90, y0 + 0.43, 23.40), Vector3(0.42, 0.06, 0.96), c_navy_fab)


# ==============================================================================
# DECK -01 (Y = 2.05 .. 5.10): 09_ammo_130mm, 10_vls_48cell, 11a_damage_ctrl_gal,
#                              11b_torpedo_bay, 12_provisions_cold
# ==============================================================================

func _build_deckm1_weapons_logistics(
	st_bulk: SurfaceTool,
	st_grate: SurfaceTool,
	st_mach: SurfaceTool,
	st_wood: SurfaceTool,
	st_emis: SurfaceTool
) -> void:
	var y0: float = DECK_M1_Y
	var y1: float = DECK_M1_CEIL

	var c_wall      := Color(0.42, 0.47, 0.52)
	var c_wall_cold := Color(0.78, 0.84, 0.88)
	var c_ceil      := Color(0.32, 0.36, 0.42)
	var c_deck      := Color(0.38, 0.43, 0.48)
	var c_dark      := Color(0.20, 0.23, 0.28)
	var c_steel     := Color(0.56, 0.60, 0.65)
	var c_brass     := Color(0.84, 0.66, 0.22)
	var c_uksk      := Color(0.30, 0.35, 0.42)
	var c_redut     := Color(0.28, 0.38, 0.46)
	var c_orange    := Color(0.88, 0.44, 0.14)
	var c_cyan      := Color(0.18, 0.82, 0.96)
	var c_olive     := Color(0.26, 0.40, 0.26)
	var c_red       := Color(0.84, 0.16, 0.14)
	var c_haz       := Color(0.92, 0.74, 0.14)
	var c_sack      := Color(0.82, 0.76, 0.62)
	var c_carton    := Color(0.64, 0.48, 0.30)
	var c_drum      := Color(0.16, 0.46, 0.76)
	var c_led       := Color(0.94, 0.96, 0.98)
	var c_led_cold  := Color(0.42, 0.86, 1.0)

	# --- DECK -01 FLOOR SLABS (WITH OPEN CUTOUTS FOR 2-DECK CODAG WELL, S6, S7 & S8!) ---
	# 09_ammo_130mm (X[-4.20..+4.20], Z[-43.00..-36.50])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, -39.75), Vector3(8.40, 0.12, 6.50), c_deck)
	# 10_vls_48cell (X[-4.60..+4.60], Z[-36.50..-16.50])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, -26.50), Vector3(9.20, 0.12, 20.00), c_deck)
	# 11a_damage_ctrl_gal: Solid Forward Bay (Z[-16.50..-4.00]) + Twin CODAG Overlook Catwalks (Z[-4.00..+15.00]) + Solid Aft Bay (Z[+15.00..+18.50])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, -10.25), Vector3(9.20, 0.12, 12.50), c_deck)
	# Port & Starboard CODAG Overlook Mezzanine Catwalks (open central 2-deck well X[-3.05..+3.05], Z[-4.00..+15.00]!)
	_st_box(st_grate, Vector3(-3.825, y0 - 0.06, 5.50), Vector3(1.55, 0.12, 19.00), c_deck)
	_st_box(st_grate, Vector3( 3.825, y0 - 0.06, 5.50), Vector3(1.55, 0.12, 19.00), c_deck)
	# Safety guardrails lining the entire 2-deck CODAG Overlook Mezzanine!
	_add_2tier_railing(st_mach, Vector3(-3.08, y0, -4.00), Vector3(-3.08, y0, 15.00), 1.02, 9, c_haz)
	_add_2tier_railing(st_mach, Vector3( 3.08, y0, -4.00), Vector3( 3.08, y0, 15.00), 1.02, 9, c_haz)
	# Forward overlook edge rail flanking S6 stairhead (X[-3.08..-0.64] and X[+0.64..+3.08] at Z=-4.00)
	_add_2tier_railing(st_mach, Vector3(-3.08, y0, -4.00), Vector3(-0.64, y0, -4.00), 1.02, 2, c_haz)
	_add_2tier_railing(st_mach, Vector3( 0.64, y0, -4.00), Vector3( 3.08, y0, -4.00), 1.02, 2, c_haz)
	# Aft overlook edge rail (Z = +15.00, full width X[-3.08..+3.08])
	_add_2tier_railing(st_mach, Vector3(-3.08, y0, 15.00), Vector3(3.08, y0, 15.00), 1.02, 4, c_haz)
	# Solid Aft 11a Platform (Z[+15.00..+18.50])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, 16.75), Vector3(9.20, 0.12, 3.50), c_deck)

	# 11b_torpedo_bay (X[-5.20..+5.20], Z[+18.50..+30.00]) split cleanly around S7 cutout (X[+1.18..+2.42], Z[+18.80..+22.75])
	_st_box(st_grate, Vector3(-2.01, y0 - 0.06, 20.625), Vector3(6.38, 0.12, 4.25), c_deck) # Port of S7
	_st_box(st_grate, Vector3( 3.81, y0 - 0.06, 20.625), Vector3(2.78, 0.12, 4.25), c_deck) # Stbd of S7
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, 26.375), Vector3(10.40, 0.12, 7.25), c_deck) # Aft of S7

	# 12_provisions_cold (X[-5.00..+5.00], Z[+30.00..+44.00]) split cleanly around S8 cutout (X[-0.68..+0.68], Z[+31.50..+35.70])
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, 30.75), Vector3(10.00, 0.12, 1.50), c_deck)
	_st_box(st_grate, Vector3(-2.84, y0 - 0.06, 33.60), Vector3(4.32, 0.12, 4.20), c_deck)
	_st_box(st_grate, Vector3( 2.84, y0 - 0.06, 33.60), Vector3(4.32, 0.12, 4.20), c_deck)
	_st_box(st_grate, Vector3(0.0, y0 - 0.06, 39.85), Vector3(10.00, 0.12, 8.30), c_deck)

	# --- DECK -01 CEILING SLABS (WITH OPEN CUTOUTS FOR S4 & S5!) ---
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, -39.75), Vector3(8.40, 0.10, 6.50), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, -26.50), Vector3(9.20, 0.10, 20.00), c_ceil)
	# 11a ceiling split around S4 (X[-0.62..+0.62], Z[-13.45..-9.55])
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, -14.975), Vector3(9.20, 0.10, 3.05), c_ceil)
	_st_box(st_bulk, Vector3(-2.61, y1 + 0.05, -11.50), Vector3(3.98, 0.10, 3.90), c_ceil)
	_st_box(st_bulk, Vector3( 2.61, y1 + 0.05, -11.50), Vector3(3.98, 0.10, 3.90), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, 4.475), Vector3(9.20, 0.10, 28.05), c_ceil)
	# 11b ceiling split around S5 (X[-0.68..+0.68], Z[+24.55..+28.45])
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, 21.525), Vector3(10.40, 0.10, 6.05), c_ceil)
	_st_box(st_bulk, Vector3(-2.94, y1 + 0.05, 26.50), Vector3(4.52, 0.10, 3.90), c_ceil)
	_st_box(st_bulk, Vector3( 2.94, y1 + 0.05, 26.50), Vector3(4.52, 0.10, 3.90), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, 29.225), Vector3(10.40, 0.10, 1.55), c_ceil)
	# 12_provisions_cold ceiling
	_st_box(st_bulk, Vector3(0.0, y1 + 0.05, 37.00), Vector3(10.00, 0.10, 14.00), c_ceil)

	# --- DECK -01 OUTER SIDE WALLS & END BULKHEADS ---
	for sx: float in [-1.0, 1.0]:
		_st_box(st_bulk, Vector3(sx * 4.26, (y0 + y1) * 0.5, -39.75), Vector3(0.12, y1 - y0, 6.50), c_wall)
		_st_box(st_bulk, Vector3(sx * 4.66, (y0 + y1) * 0.5,  -9.00), Vector3(0.12, y1 - y0, 55.00), c_wall)
		_st_box(st_bulk, Vector3(sx * 5.26, (y0 + y1) * 0.5,  24.25), Vector3(0.12, y1 - y0, 11.50), c_wall)
		_st_box(st_bulk, Vector3(sx * 5.06, (y0 + y1) * 0.5,  37.00), Vector3(0.12, y1 - y0, 14.00), c_wall)
	_st_box(st_bulk, Vector3(0.0, (y0 + y1) * 0.5, -43.06), Vector3(8.52, y1 - y0, 0.12), c_wall)
	_st_box(st_bulk, Vector3(0.0, (y0 + y1) * 0.5,  44.06), Vector3(10.12, y1 - y0, 0.12), c_wall_cold)

	# --- TRANSVERSE BULKHEADS ON DECK -01 ---
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, -4.60, 4.60, y0, y1, -36.50, -0.70, 0.70, 2.15, c_wall, c_haz)
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, -4.60, 4.60, y0, y1, -16.50, -0.70, 0.70, 2.15, c_wall, c_haz)
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, -5.20, 5.20, y0, y1,  18.50, -0.70, 0.70, 2.15, c_wall, c_haz)
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, -5.20, 5.20, y0, y1,  30.00, -0.70, 0.70, 2.15, c_wall, c_haz)

	# --- CEILING LED TROUGHS (DECK -01; CLEAR OF 130MM HOIST, S4 & S5 STAIRWELL CUTOUTS!) ---
	for lz: float in [-38.1, -32.0, -26.0, -20.0, -6.5, 2.0, 10.0, 22.0, 33.5]:
		_st_box(st_mach, Vector3(0.0, y1 - 0.04, lz), Vector3(0.32, 0.06, 2.40), c_dark)
		_st_box(st_emis, Vector3(0.0, y1 - 0.075, lz), Vector3(0.22, 0.025, 2.26), c_led)
	# Twin flanking ceiling troughs on solid ceiling alongside S4 (Z = -11.5) and S5 (Z = +26.5)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_mach, Vector3(sx * 2.20, y1 - 0.04, -11.5), Vector3(0.32, 0.06, 2.40), c_dark)
		_st_box(st_emis, Vector3(sx * 2.20, y1 - 0.075, -11.5), Vector3(0.22, 0.025, 2.26), c_led)
		_st_box(st_mach, Vector3(sx * 1.80, y1 - 0.04,  26.5), Vector3(0.32, 0.06, 2.40), c_dark)
		_st_box(st_emis, Vector3(sx * 1.80, y1 - 0.075,  26.5), Vector3(0.22, 0.025, 2.26), c_led)

	# --- ROOM 09_ammo_130mm (Z[-43.00..-36.50]) FURNISHINGS ---
	# Central A-192M 130mm Rotary Ammunition Hoist Trunk rising into turret barbette (0, 2.05, -41.50)
	_st_cyl(st_mach, Vector3(0.0, (y0 + y1) * 0.5, -41.50), 0.96, 0.96, y1 - y0, c_uksk, 14)
	_st_cyl(st_mach, Vector3(0.0, y0 + 0.65, -41.50), 1.04, 1.04, 0.14, c_haz, 14)
	_st_cyl(st_mach, Vector3(0.0, y0 + 2.35, -41.50), 1.04, 1.04, 0.14, c_haz, 14)
	# Port & Starboard Vertical Brass/Steel 130mm Shell Racks + 30mm Palash CIWS Ammo Crates
	for sx: float in [-1.0, 1.0]:
		_st_box(st_mach, Vector3(sx * 3.55, y0 + 1.05, -40.20), Vector3(0.95, 2.10, 4.60), c_dark)
		for si: int in range(6):
			var sz: float = -42.10 + float(si) * 0.72
			_st_cyl(st_mach, Vector3(sx * 3.32, y0 + 0.72, sz), 0.085, 0.085, 0.86, c_brass, 8)
			_st_cyl(st_mach, Vector3(sx * 3.32, y0 + 1.24, sz), 0.04, 0.085, 0.24, c_steel, 8)
			_st_cyl(st_mach, Vector3(sx * 3.32, y0 + 1.66, sz), 0.085, 0.085, 0.72, c_brass, 8)
		# 30mm Palash CIWS green steel ammo crates aft of shell racks
		_st_box(st_mach, Vector3(sx * 3.45, y0 + 0.36, -37.25), Vector3(0.92, 0.72, 0.92), c_olive)
		_st_box(st_mach, Vector3(sx * 3.45, y0 + 0.98, -37.25), Vector3(0.84, 0.52, 0.84), c_olive)
	# Overhead Red Fire-Suppression Sprinkler Manifold + Thermal Gauge Panel
	_st_cyl(st_mach, Vector3(0.0, y1 - 0.26, -39.75), 0.065, 0.065, 5.80, c_red, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_box(st_mach, Vector3(-2.60, y0 + 1.55, -36.64), Vector3(0.92, 0.68, 0.08), c_dark)
	_st_box(st_emis, Vector3(-2.60, y0 + 1.62, -36.59), Vector3(0.72, 0.16, 0.03), c_cyan)

	# --- ROOM 10_vls_48cell (Z[-36.50..-16.50]) FURNISHINGS ---
	# Protective yellow catwalk guardrails along X = +-1.58 (Z[-35.80..-19.80])
	_add_2tier_railing(st_mach, Vector3(-1.58, y0, -35.80), Vector3(-1.58, y0, -19.80), 0.98, 8, c_haz)
	_add_2tier_railing(st_mach, Vector3( 1.58, y0, -35.80), Vector3( 1.58, y0, -19.80), 0.98, 8, c_haz)

	# 16 Vertical UKSK 3S14 Canister Trunks on PORT (2 cols x 8 rows, X = -3.72 & -2.52, Z = -35.0..-20.6)
	var uksk_xs: Array[float] = [-3.72, -2.52]
	for r: int in range(8):
		var cz: float = -34.90 + float(r) * 1.98
		var band_c: Color = c_orange if r < 4 else c_brass
		for c_i: int in range(2):
			var cx: float = uksk_xs[c_i]
			_st_cyl(st_mach, Vector3(cx, (y0 + y1) * 0.5, cz), 0.42, 0.42, y1 - y0 - 0.06, c_uksk, 10)
			_st_cyl(st_mach, Vector3(cx, y0 + 0.55, cz), 0.46, 0.46, 0.14, c_dark, 10)
			_st_cyl(st_mach, Vector3(cx, y0 + 2.45, cz), 0.46, 0.46, 0.14, c_dark, 10)
			_st_cyl(st_mach, Vector3(cx, y0 + 1.52, cz), 0.44, 0.44, 0.18, band_c, 10)

	# 32 Vertical Poliment-Redut SAM Canister Trunks on STARBOARD (4 cols x 8 rows, X = +2.15..+4.10)
	var redut_xs: Array[float] = [2.15, 2.80, 3.45, 4.10]
	for r: int in range(8):
		var cz: float = -34.90 + float(r) * 1.98
		var band_c: Color = c_cyan if r < 4 else Color(0.14, 0.58, 0.72)
		for c_i: int in range(4):
			var cx: float = redut_xs[c_i]
			_st_cyl(st_mach, Vector3(cx, (y0 + y1) * 0.5, cz), 0.21, 0.21, y1 - y0 - 0.06, c_redut, 8)
			_st_cyl(st_mach, Vector3(cx, y0 + 1.50, cz), 0.225, 0.225, 0.14, band_c, 8)

	# 48-Cell Live VLS LED Status Board Console Housing at (-1.60, 3.65, -17.80) facing +X toward aisle!
	_st_box(st_mach, Vector3(-1.72, 3.65, -17.80), Vector3(0.14, 1.32, 2.38), c_dark)
	_st_box(st_mach, Vector3(-1.92, y0 + 0.44, -17.80), Vector3(0.68, 0.88, 2.24), c_dark)
	_st_box(st_emis, Vector3(-1.62, 4.30, -17.80), Vector3(0.04, 0.05, 2.20), c_cyan)

	# --- ROOM 11a_damage_ctrl_gal (Z[-16.50..+18.50]) FURNISHINGS ---
	# Forward Damage Control Lockers (shoring timbers, red fire extinguishers, breathing apparatus)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_bulk, Vector3(sx * 4.02, y0 + 1.06, -14.20), Vector3(0.84, 2.12, 2.60), c_red)
		# Red fire extinguishers & yellow breathing air cylinders beside locker
		for ez: float in [-12.20, -11.60, -11.00]:
			_st_cyl(st_mach, Vector3(sx * 4.18, y0 + 0.42, ez), 0.11, 0.11, 0.78, c_red, 8)
			_st_cyl(st_mach, Vector3(sx * 4.18, y0 + 0.86, ez), 0.04, 0.04, 0.12, c_brass, 6)
		# Shoring timber rack on Port/Stbd forward bulkhead
		for ty: float in [0.42, 0.72, 1.02]:
			_st_box(st_wood, Vector3(sx * 4.24, y0 + ty, -7.80), Vector3(0.18, 0.16, 2.40), c_carton)

	# --- ROOM 11b_torpedo_bay (X[-5.20..+5.20], Z[+18.50..+30.00]) FURNISHINGS ---
	# Port & Starboard Spare Paket-NK 324mm Torpedo Cradles (X = +-3.50, Z = +24.50) + Yellow Hoist Rail + Breech Covers
	for sx: float in [-1.0, 1.0]:
		var tx: float = sx * 3.55
		# Steel cradle uprights
		for cz: float in [23.20, 25.80]:
			_st_box(st_mach, Vector3(tx, y0 + 0.90, cz), Vector3(0.95, 1.80, 0.14), c_dark)
		# 2 stacked Paket-NK 324mm torpedoes
		for tier: int in range(2):
			var ty: float = y0 + 0.62 + float(tier) * 0.68
			_st_cyl(st_mach, Vector3(tx, ty, 24.50), 0.17, 0.17, 3.20, c_olive, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_st_cyl(st_mach, Vector3(tx, ty, 22.85), 0.07, 0.17, 0.34, c_red, 8, Vector3(PI * 0.5, 0.0, 0.0))
			_st_cyl(st_mach, Vector3(tx, ty, 23.45), 0.176, 0.176, 0.16, c_haz, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_st_cyl(st_mach, Vector3(tx, ty, 26.18), 0.13, 0.09, 0.18, c_brass, 8, Vector3(PI * 0.5, 0.0, 0.0))
		# Overhead yellow beam hoist rail
		_st_box(st_mach, Vector3(tx, y1 - 0.24, 24.50), Vector3(0.22, 0.24, 7.60), c_haz)
		# Interior armored torpedo tube breech covers aligned with exterior shutters at Z = +25.50!
		for bi: int in range(4):
			var bz: float = 24.25 + float(bi) * 0.84
			_st_cyl(st_mach, Vector3(sx * 5.05, y0 + 1.48, bz), 0.24, 0.24, 0.22, c_steel, 10, Vector3(0.0, 0.0, PI * 0.5))

	# --- ROOM 12_provisions_cold (X[-5.00..+5.00], Z[+30.00..+44.00]) FURNISHINGS ---
	# Port & Starboard Dry Store Shelving stacked with Truong Sa rice sacks, ration cartons & water drums
	for sx: float in [-1.0, 1.0]:
		var rx: float = sx * 4.18
		_st_box(st_mach, Vector3(rx, y0 + 1.25, 34.00), Vector3(1.15, 2.50, 6.80), c_dark)
		for sz: float in [31.4, 33.2, 35.0, 36.6]:
			# Rice sacks on bottom tier
			_st_box(st_wood, Vector3(rx - sx * 0.12, y0 + 0.32, sz), Vector3(0.74, 0.34, 1.12), c_sack)
			# Ration cartons on mid tier
			_st_box(st_wood, Vector3(rx - sx * 0.12, y0 + 1.12, sz), Vector3(0.72, 0.48, 0.96), c_carton)
			# Blue drinking water drums on upper/floor bay
			_st_cyl(st_mach, Vector3(rx - sx * 0.12, y0 + 1.92, sz), 0.24, 0.24, 0.62, c_drum, 8)
	# Insulated Stainless Cold Storage Walk-In Room (Z[+38.00..+43.50], X[-3.20..+3.20])
	_st_box(st_bulk, Vector3(-3.26, (y0 + y1) * 0.5, 40.75), Vector3(0.14, y1 - y0, 5.50), c_wall_cold)
	_st_box(st_bulk, Vector3( 3.26, (y0 + y1) * 0.5, 40.75), Vector3(0.14, y1 - y0, 5.50), c_wall_cold)
	_st_box(st_bulk, Vector3(-2.12, (y0 + y1) * 0.5, 38.00), Vector3(2.26, y1 - y0, 0.18), c_wall_cold)
	_st_box(st_bulk, Vector3( 2.12, (y0 + y1) * 0.5, 38.00), Vector3(2.26, y1 - y0, 0.18), c_wall_cold)
	_st_box(st_bulk, Vector3(0.0, y1 - 0.45, 38.00), Vector3(2.04, 0.90, 0.18), c_wall_cold)
	# Glowing blue "-18 C" freezer status strip above cold-room entrance + interior frost shelving
	_st_box(st_emis, Vector3(0.0, y0 + 2.34, 37.88), Vector3(1.45, 0.16, 0.04), c_led_cold)
	_st_box(st_emis, Vector3(0.0, y1 - 0.08, 40.75), Vector3(0.24, 0.03, 3.60), c_led_cold)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_mach, Vector3(sx * 2.55, y0 + 1.05, 40.80), Vector3(0.85, 2.10, 4.20), c_steel)
		_st_box(st_wood, Vector3(sx * 2.50, y0 + 1.38, 40.80), Vector3(0.66, 0.36, 3.60), Color(0.86, 0.92, 0.96))


# ==============================================================================
# DECK -02 (Y = -1.60 .. +1.80, CODAG open up to +5.00): 13_codag_main,
#          14_aux_machinery, 15_fuel_jp5_pumps
# ==============================================================================

func _build_deckm2_propulsion_fuel(
	st_bulk: SurfaceTool,
	st_grate: SurfaceTool,
	st_mach: SurfaceTool,
	_st_wood: SurfaceTool,
	st_emis: SurfaceTool
) -> void:
	var y0: float = DECK_M2_Y
	var y1: float = DECK_M2_CEIL
	var x0: float = -4.30
	var x1: float = 4.30

	var c_wall     := Color(0.36, 0.40, 0.45)
	var c_ceil     := Color(0.26, 0.30, 0.35)
	var c_deck     := Color(0.34, 0.38, 0.44)
	var c_dark     := Color(0.18, 0.21, 0.25)
	var c_turbine  := Color(0.20, 0.42, 0.48)
	var c_diesel   := Color(0.24, 0.42, 0.28)
	var c_gen      := Color(0.72, 0.66, 0.22)
	var c_ro_blue  := Color(0.18, 0.50, 0.80)
	var c_fire_red := Color(0.84, 0.18, 0.14)
	var c_hvac     := Color(0.70, 0.74, 0.78)
	var c_tank_dsl := Color(0.36, 0.40, 0.44)
	var c_jp5_purp := Color(0.56, 0.20, 0.58)
	var c_brass    := Color(0.84, 0.66, 0.22)
	var c_haz      := Color(0.92, 0.74, 0.14)
	var c_led_ind  := Color(1.0, 0.88, 0.66)
	var c_cyan     := Color(0.22, 0.90, 1.0)
	var c_green    := Color(0.20, 0.96, 0.48)

	# --- DECK -02 FLOOR SLAB (Z[-6.00..+41.50], X[-4.30..+4.30]) ---
	_st_box(st_grate, Vector3(0.0, y0 - 0.08, 17.75), Vector3(8.60, 0.16, 47.50), c_deck)

	# --- DECK -02 CEILING SLABS (CODAG OPEN UP TO DECK -01 CEIL! CUTOUTS FOR S7 & S8!) ---
	# 13_codag_main forward & aft low-soffit strips (middle Z[-4.0..+15.0] is open 2-deck atrium!)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.06, -5.00), Vector3(8.60, 0.12, 2.00), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.06, 16.25), Vector3(8.60, 0.12, 2.50), c_ceil)
	# 14_aux_machinery ceiling split around S7 (X[+1.18..+2.42], Z[+18.80..+22.75])
	_st_box(st_bulk, Vector3(-1.56, y1 + 0.06, 20.625), Vector3(5.48, 0.12, 6.25), c_ceil)
	_st_box(st_bulk, Vector3( 3.36, y1 + 0.06, 20.625), Vector3(1.88, 0.12, 6.25), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.06, 26.625), Vector3(8.60, 0.12, 5.75), c_ceil)
	# 15_fuel_jp5_pumps ceiling split around S8 (X[-0.68..+0.68], Z[+31.50..+35.70])
	_st_box(st_bulk, Vector3(0.0, y1 + 0.06, 30.50), Vector3(8.60, 0.12, 2.00), c_ceil)
	_st_box(st_bulk, Vector3(-2.49, y1 + 0.06, 33.60), Vector3(3.62, 0.12, 4.20), c_ceil)
	_st_box(st_bulk, Vector3( 2.49, y1 + 0.06, 33.60), Vector3(3.62, 0.12, 4.20), c_ceil)
	_st_box(st_bulk, Vector3(0.0, y1 + 0.06, 38.60), Vector3(8.60, 0.12, 5.80), c_ceil)

	# --- DECK -02 OUTER SIDE WALLS & END BULKHEADS ---
	var side_wall_top_y: float = 1.94
	for sx: float in [-1.0, 1.0]:
		_st_box(st_bulk, Vector3(sx * 4.36, (y0 + side_wall_top_y) * 0.5, 17.75), Vector3(0.12, side_wall_top_y - y0, 47.50), c_wall)
		# Heavy structural hull ribs along CODAG & Aux
		for rz: float in [-2.0, 3.0, 8.0, 13.0, 19.5, 24.5, 32.0, 37.0]:
			_st_box(st_mach, Vector3(sx * 4.24, (y0 + y1) * 0.5, rz), Vector3(0.14, y1 - y0, 0.18), c_dark)
	_st_box(st_bulk, Vector3(0.0, (y0 + y1) * 0.5, -6.06), Vector3(8.72, y1 - y0, 0.12), c_wall)
	_st_box(st_bulk, Vector3(0.0, (y0 + y1) * 0.5, 41.56), Vector3(8.72, y1 - y0, 0.12), c_wall)

	# --- TRANSVERSE BULKHEADS ON DECK -02 ---
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, x0, x1, y0, y1, 17.50, -0.70, 0.70, 2.15, c_wall, c_haz)
	_add_z_bulkhead_with_door(st_bulk, st_mach, st_emis, x0, x1, y0, y1, 29.50, -0.70, 0.70, 2.15, c_wall, c_haz)

	# --- CEILING INDUSTRIAL LED TROUGHS (DECK -02; CLEAR OF S8 STAIRWELL CUTOUT!) ---
	for lz: float in [20.5, 25.5, 38.5]:
		_st_box(st_mach, Vector3(0.0, y1 - 0.04, lz), Vector3(0.32, 0.06, 2.20), c_dark)
		_st_box(st_emis, Vector3(0.0, y1 - 0.075, lz), Vector3(0.22, 0.025, 2.06), c_led_ind)
	# Twin flanking ceiling troughs on solid ceiling slabs flanking S8 (X = +-2.35, Z = 33.6)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_mach, Vector3(sx * 2.35, y1 - 0.04, 33.6), Vector3(0.32, 0.06, 2.20), c_dark)
		_st_box(st_emis, Vector3(sx * 2.35, y1 - 0.075, 33.6), Vector3(0.22, 0.025, 2.06), c_led_ind)
	# CODAG side gallery under-catwalk LEDs (X = +-3.65, Y = +1.85)
	for sx: float in [-1.0, 1.0]:
		for lz: float in [0.5, 6.0, 11.5]:
			_st_box(st_emis, Vector3(sx * 3.65, 1.88, lz), Vector3(0.18, 0.03, 2.40), c_led_ind)

	# --- ROOM 13_codag_main (Z[-6.00..+17.50]) FURNISHINGS ---
	for sx: float in [-1.0, 1.0]:
		# 1. Twin M90FR Gas Turbine Acoustic Enclosures (X = +-2.65, Z = +1.50)
		_st_box(st_mach, Vector3(sx * 2.65, y0 + 0.16, 1.50), Vector3(2.10, 0.32, 4.10), c_dark)
		_st_box(st_mach, Vector3(sx * 2.65, y0 + 1.24, 1.50), Vector3(1.88, 1.88, 3.85), c_turbine)
		_st_box(st_mach, Vector3(sx * 1.70, y0 + 0.42, 1.50), Vector3(0.05, 0.12, 3.60), c_haz)
		_st_box(st_emis, Vector3(sx * 1.70, y0 + 1.88, 1.50), Vector3(0.04, 0.08, 0.30), c_green)
		# Towering M90FR Exhaust Uptake Trunk rising straight through 2-deck atrium up to Y = +5.00 (26cm clear of Deck -01 rail!)
		_st_cyl(st_mach, Vector3(sx * 2.42, y0 + 4.35, 1.95), 0.46, 0.42, 4.45, c_hvac, 12)
		_st_cyl(st_mach, Vector3(sx * 2.42, y0 + 2.85, 1.95), 0.50, 0.50, 0.12, c_brass, 12)
		_st_cyl(st_mach, Vector3(sx * 2.42, y0 + 4.85, 1.95), 0.50, 0.50, 0.12, c_brass, 12)

		# 2. Twin RO55 Reduction Gearboxes (X = +-2.15, Z = +5.50)
		_st_box(st_mach, Vector3(sx * 2.15, y0 + 0.86, 5.50), Vector3(1.42, 1.66, 1.52), c_dark)
		_st_box(st_mach, Vector3(sx * 2.15, y0 + 1.78, 5.50), Vector3(1.10, 0.22, 1.20), c_hvac)

		# 3. Twin 10D49 V16 Cruise Diesels (X = +-2.70, Z = +9.80)
		_st_box(st_mach, Vector3(sx * 2.70, y0 + 0.14, 9.80), Vector3(1.85, 0.28, 3.30), c_dark)
		_st_box(st_mach, Vector3(sx * 2.70, y0 + 0.86, 9.80), Vector3(1.56, 1.22, 2.95), c_diesel)
		for bs: float in [-1.0, 1.0]:
			_st_box(st_mach, Vector3(sx * 2.70 + bs * 0.42, y0 + 1.56, 9.80), Vector3(0.44, 0.42, 2.65), c_dark, Vector3(0.0, 0.0, -bs * 0.36))
		# Turbocharger & hot exhaust pipe
		_st_cyl(st_mach, Vector3(sx * 2.70, y0 + 1.88, 8.70), 0.32, 0.32, 0.68, c_hvac, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_mach, Vector3(sx * 2.70, y0 + 1.88, 10.25), 0.15, 0.15, 2.20, c_fire_red, 8, Vector3(PI * 0.5, 0.0, 0.0))

		# 4. Pillow-block bearing pedestals & yellow safety rails flanking Twin Spinning Propeller Shafts (X = +-1.45, Z = +6.0..+17.2)
		for bz: float in [7.2, 11.6, 15.8]:
			_st_box(st_mach, Vector3(sx * 1.45, y0 + 0.26, bz), Vector3(0.42, 0.52, 0.26), c_dark)
		_add_2tier_railing(st_mach, Vector3(sx * 1.18, y0, 6.20), Vector3(sx * 1.18, y0, 17.00), 0.92, 6, c_haz)

	# 5. Soundproof Engine Control Console (ECC) at (-2.30, -1.60, +15.80) facing +X toward center aisle!
	_st_box(st_mach, Vector3(-2.65, y0 + 0.46, 15.80), Vector3(0.88, 0.92, 2.30), c_dark)
	_st_box(st_mach, Vector3(-3.05, y0 + 1.66, 15.80), Vector3(0.16, 1.32, 2.36), c_dark)
	_st_box(st_emis, Vector3(-2.22, y0 + 0.96, 15.80), Vector3(0.32, 0.03, 1.80), c_cyan)
	# Welded steel naval operator stool beneath ECC engineer at (-1.96, y0, 15.80), seat top = y0 + 0.50 (clears console & shaft)
	_st_cyl(st_mach, Vector3(-1.96, y0 + 0.03, 15.80), 0.22, 0.24, 0.06, c_dark, 10)
	_st_cyl(st_mach, Vector3(-1.96, y0 + 0.25, 15.80), 0.055, 0.055, 0.42, c_hvac, 8)
	_st_cyl(st_mach, Vector3(-1.96, y0 + 0.47, 15.80), 0.20, 0.20, 0.06, c_dark, 10)

	# --- ROOM 14_aux_machinery (Z[+17.50..+29.50]) FURNISHINGS ---
	# 3 Naval Diesel Generators along Port side (X = -3.05, Z = +20.0, +23.5, +27.0)
	for gz: float in [20.00, 23.50, 27.00]:
		_st_box(st_mach, Vector3(-3.05, y0 + 0.14, gz), Vector3(1.58, 0.28, 2.35), c_dark)
		_st_box(st_mach, Vector3(-3.05, y0 + 0.78, gz), Vector3(1.36, 1.04, 2.10), c_gen)
		_st_cyl(st_mach, Vector3(-3.05, y0 + 1.54, gz), 0.14, 0.14, 1.90, c_hvac, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st_emis, Vector3(-2.35, y0 + 1.12, gz), Vector3(0.03, 0.10, 0.26), c_green)

	# Blue Reverse-Osmosis Freshwater Desalination Rack (Starboard Mid: X = +3.35, Z = +24.40)
	_st_box(st_mach, Vector3(3.40, y0 + 1.08, 24.40), Vector3(1.10, 2.16, 2.60), c_dark)
	for ry: float in [0.55, 1.05, 1.55]:
		_st_cyl(st_mach, Vector3(3.32, y0 + ry, 24.40), 0.17, 0.17, 2.30, c_ro_blue, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Red Centrifugal Fire-Main Pumps (Starboard Aft: X = +3.35, Z = +27.40)
	for pz: float in [26.80, 28.00]:
		_st_cyl(st_mach, Vector3(3.35, y0 + 0.44, pz), 0.34, 0.34, 0.62, c_fire_red, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st_mach, Vector3(3.65, y0 + 1.25, pz), 0.08, 0.08, 1.65, c_fire_red, 8)
	# Silver HVAC Air-Handling Unit overhead (X = +3.35, Y = +0.85, Z = +20.80 -> clears S7!)
	_st_box(st_mach, Vector3(3.55, y0 + 1.15, 20.80), Vector3(1.15, 1.50, 2.20), c_hvac)

	# --- ROOM 15_fuel_jp5_pumps (Z[+29.50..+41.50]) FURNISHINGS ---
	# Port Marine Diesel Tanks (yellow stripes) & Starboard JP-5 Ka-27PL Aviation Fuel Tanks (purple/red bands)
	for fz: float in [32.20, 35.80, 39.20]:
		# Port Marine Diesel Tank (X = -3.20)
		_st_cyl(st_mach, Vector3(-3.20, y0 + 1.24, fz), 0.96, 0.96, 2.38, c_tank_dsl, 12)
		_st_cyl(st_mach, Vector3(-3.20, y0 + 1.30, fz), 0.99, 0.99, 0.24, c_haz, 12)
		# Starboard JP-5 Aviation Fuel Tank (X = +3.20)
		_st_cyl(st_mach, Vector3( 3.20, y0 + 1.24, fz), 0.96, 0.96, 2.38, c_tank_dsl, 12)
		_st_cyl(st_mach, Vector3( 3.20, y0 + 1.38, fz), 0.99, 0.99, 0.20, c_jp5_purp, 12)
		_st_cyl(st_mach, Vector3( 3.20, y0 + 1.12, fz), 0.99, 0.99, 0.14, c_fire_red, 12)

	# Central Brass & Steel Fuel Transfer Valve Manifold (X = 0.0, Z = +39.40, facing -Z)
	_st_box(st_mach, Vector3(0.0, y0 + 0.56, 39.60), Vector3(3.10, 1.12, 0.85), c_dark)
	_st_box(st_mach, Vector3(0.0, y0 + 1.68, 39.96), Vector3(3.16, 1.28, 0.16), c_dark)
	for vx: float in [-1.05, -0.35, 0.35, 1.05]:
		_st_cyl(st_mach, Vector3(vx, y0 + 0.96, 39.08), 0.18, 0.18, 0.06, c_brass, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_mach, Vector3(vx, y0 + 0.55, 39.15), 0.06, 0.06, 0.85, c_haz if vx < 0.0 else c_jp5_purp, 8)
	_st_box(st_emis, Vector3(0.0, y0 + 2.26, 39.86), Vector3(2.80, 0.06, 0.04), c_haz)


# ==============================================================================
# ALL 8 INCLINED NAVAL STAIRWAYS (S1..S8) + SAFETY GUARDRAILS AROUND CUTOUTS
# ==============================================================================

func _build_all_8_stairs(
	_st_bulk: SurfaceTool,
	st_grate: SurfaceTool,
	st_mach: SurfaceTool,
	st_wood: SurfaceTool,
	_st_emis: SurfaceTool
) -> void:
	var c_tread    := Color(0.42, 0.48, 0.54)
	var c_stringer := Color(0.24, 0.28, 0.34)
	var c_rail     := Color(0.92, 0.74, 0.14)
	var c_brass    := Color(0.82, 0.66, 0.24)

	# S1: Bridge (Y=12.60, Z=-5.40) <-> Deck 02 CIC/Comms (Y=9.00, Z=-0.80), X in [-0.60..+0.60]
	_add_stair_flight(st_grate, st_mach, 0.0, 1.18, -5.40, DECK_BRIDGE_Y, -0.80, DECK_02_Y, 15, true, true, c_tread, c_stringer, c_rail)

	# S2: Deck 02 CIC (Y=9.00, Z=-5.00) <-> Deck 01 Wardroom (Y=5.45, Z=-8.60), X in [-4.30..-3.30]
	_add_stair_flight(st_grate, st_mach, -3.80, 1.00, -5.00, DECK_02_Y, -8.60, DECK_01_Y, 14, false, true, c_tread, c_stringer, c_rail)
	# S2 upper cutout guardrails on Deck 02 (Port is hull wall, guard Stbd side X=-3.28 & Fwd end Z=-8.62)
	_add_2tier_railing(st_mach, Vector3(-3.28, DECK_02_Y, -8.62), Vector3(-3.28, DECK_02_Y, -5.00), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3(-4.35, DECK_02_Y, -8.62), Vector3(-3.28, DECK_02_Y, -8.62), 1.02, 1, c_rail)

	# S3: Deck 02 Sonar (Y=9.00, Z=+4.60) <-> Deck 01 Galley/Mess (Y=5.45, Z=+8.40), X in [+3.30..+4.30]
	_add_stair_flight(st_grate, st_mach, 3.80, 1.00, 4.60, DECK_02_Y, 8.40, DECK_01_Y, 14, true, false, c_tread, c_stringer, c_rail)
	# S3 upper cutout guardrails on Deck 02 (Stbd is hull wall, guard Port side X=+3.28 & Aft end Z=+8.42)
	_add_2tier_railing(st_mach, Vector3(3.28, DECK_02_Y, 4.60), Vector3(3.28, DECK_02_Y, 8.42), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3(3.28, DECK_02_Y, 8.42), Vector3(4.35, DECK_02_Y, 8.42), 1.02, 1, c_rail)

	# S4: Deck 01 Wardroom (Y=5.45, Z=-9.60) <-> Deck -01 Damage Ctrl (Y=2.05, Z=-13.40), X in [-0.55..+0.55]
	_add_stair_flight(st_grate, st_mach, 0.0, 1.10, -9.60, DECK_01_Y, -13.40, DECK_M1_Y, 14, true, true, c_tread, c_stringer, c_brass)
	# Warm brass balustrade around S4 cutout on Deck 01 Wardroom (open on Aft Z=-9.60!)
	_add_2tier_railing(st_wood, Vector3(-0.62, DECK_01_Y, -13.45), Vector3(-0.62, DECK_01_Y, -9.60), 1.00, 3, c_brass)
	_add_2tier_railing(st_wood, Vector3( 0.62, DECK_01_Y, -13.45), Vector3( 0.62, DECK_01_Y, -9.60), 1.00, 3, c_brass)
	_add_2tier_railing(st_wood, Vector3(-0.62, DECK_01_Y, -13.45), Vector3( 0.62, DECK_01_Y, -13.45), 1.00, 1, c_brass)

	# S5: Deck 01 Berthing (Y=5.45, Z=+28.40) <-> Deck -01 Torpedo Bay (Y=2.05, Z=+24.60), X in [-0.65..+0.65]
	_add_stair_flight(st_grate, st_mach, 0.0, 1.24, 28.40, DECK_01_Y, 24.60, DECK_M1_Y, 14, true, true, c_tread, c_stringer, c_rail)
	# Safety guardrails around S5 cutout on Deck 01 Berthing (open on Aft Z=+28.40!)
	_add_2tier_railing(st_mach, Vector3(-0.68, DECK_01_Y, 24.55), Vector3(-0.68, DECK_01_Y, 28.40), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3( 0.68, DECK_01_Y, 24.55), Vector3( 0.68, DECK_01_Y, 28.40), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3(-0.68, DECK_01_Y, 24.55), Vector3( 0.68, DECK_01_Y, 24.55), 1.02, 1, c_rail)

	# S6: Deck -01 CODAG Fwd Overlook (Y=2.05, Z=-4.00) <-> Deck -02 CODAG Main (Y=-1.60, Z=+0.20), X in [-0.60..+0.60]
	_add_stair_flight(st_grate, st_mach, 0.0, 1.18, -4.00, DECK_M1_Y, 0.20, DECK_M2_Y, 15, true, true, c_tread, c_stringer, c_rail)

	# S7: Deck -01 Torpedo Bay (Y=2.05, Z=+22.70) <-> Deck -02 Aux Machinery (Y=-1.60, Z=+18.90), X in [+1.25..+2.35]
	_add_stair_flight(st_grate, st_mach, 1.80, 1.06, 22.70, DECK_M1_Y, 18.90, DECK_M2_Y, 15, true, true, c_tread, c_stringer, c_rail)
	# Safety guardrails around S7 cutout on Deck -01 (open on Aft Z=+22.70!)
	_add_2tier_railing(st_mach, Vector3(1.18, DECK_M1_Y, 18.80), Vector3(1.18, DECK_M1_Y, 22.70), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3(2.42, DECK_M1_Y, 18.80), Vector3(2.42, DECK_M1_Y, 22.70), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3(1.18, DECK_M1_Y, 18.80), Vector3(2.42, DECK_M1_Y, 18.80), 1.02, 1, c_rail)

	# S8: Deck -01 Provisions (Y=2.05, Z=+35.60) <-> Deck -02 Fuel/JP-5 (Y=-1.60, Z=+31.60), X in [-0.60..+0.60]
	_add_stair_flight(st_grate, st_mach, 0.0, 1.18, 35.60, DECK_M1_Y, 31.60, DECK_M2_Y, 15, true, true, c_tread, c_stringer, c_rail)
	# Safety guardrails around S8 cutout on Deck -01 (open on Aft Z=+35.60!)
	_add_2tier_railing(st_mach, Vector3(-0.68, DECK_M1_Y, 31.50), Vector3(-0.68, DECK_M1_Y, 35.60), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3( 0.68, DECK_M1_Y, 31.50), Vector3( 0.68, DECK_M1_Y, 35.60), 1.02, 3, c_rail)
	_add_2tier_railing(st_mach, Vector3(-0.68, DECK_M1_Y, 31.50), Vector3( 0.68, DECK_M1_Y, 31.50), 1.02, 1, c_rail)


# ==============================================================================
# 2. 3 ANIMATED EXTERIOR PORTAL WATERTIGHT DOORS (LAYERS = 9, OUTSIDE INTERIOR_ROOT!)
# ==============================================================================

func _build_external_portal_doors() -> void:
	var portal_mat := StandardMaterial3D.new()
	portal_mat.vertex_color_use_as_albedo = true
	portal_mat.albedo_color = Color.WHITE
	portal_mat.roughness = 0.76
	portal_mat.metallic = 0.22
	portal_mat.metallic_specular = 0.24
	var steel_nrm: Texture2D = WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if steel_nrm != null:
		portal_mat.normal_enabled = true
		portal_mat.normal_texture = steel_nrm
		portal_mat.normal_scale = 0.28
		portal_mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
		portal_mat.uv1_triplanar = true
	_reg_mat(portal_mat)

	# Portal 1: Bridge Aft Wall (Z = -6.10, X in [-0.65..+0.65], Y in [12.65..14.75] above threshold) -> slides -X into Z=-6.10 wall pocket!
	_create_portal_door(
		"portal_bridge",
		Vector3(0.0, 13.70, -6.10),
		Vector3(-1.32, 13.70, -6.10),
		Vector3(1.30, 2.10, 0.14),
		0.0,
		portal_mat
	)

	# Portal 2: Starboard Main Deck Superstructure Doorway (Z in [-6.60..-5.40], Y in [5.45..7.50])
	# Recessed flush inside W1B's jamb tunnel at X = +5.34 (even outer dogging hardware 5.435 < X_outer(7.50) = 5.48125!)
	# Slides +Z cleanly inside the hollow double-wall pocket (away from starboard porthole Z[-11.8..-9.8])!
	_create_portal_door(
		"portal_deck",
		Vector3(5.34, 6.475, -6.00),
		Vector3(5.34, 6.475, -4.76),
		Vector3(1.20, 2.05, 0.10),
		PI * 0.5,
		portal_mat
	)

	# Portal 3: Hangar Forward Bulkhead Doorway (X in [+1.95..+3.25], Y in [5.46..7.55], Z = +33.58 flush inside Hangar inner face 33.70!)
	# Slides -X cleanly inside the solid Hangar Forward Bulkhead pocket (Z in [33.10..33.70])!
	_create_portal_door(
		"portal_hangar",
		Vector3(2.60, 6.505, 33.58),
		Vector3(1.28, 6.505, 33.58),
		Vector3(1.30, 2.09, 0.12),
		0.0,
		portal_mat
	)


func _create_portal_door(
	portal_id: String,
	closed_pos: Vector3,
	open_pos: Vector3,
	leaf_size: Vector3,
	rot_y: float,
	mat: Material
) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_leaf  := Color(0.38, 0.43, 0.48)
	var c_frame := Color(0.20, 0.24, 0.28)
	var c_wheel := Color(0.78, 0.80, 0.84)
	var c_brass := Color(0.84, 0.66, 0.22)
	var c_haz   := Color(0.92, 0.74, 0.14)
	var c_port  := Color(0.10, 0.18, 0.26)

	var w: float = leaf_size.x
	var h: float = leaf_size.y
	var d: float = leaf_size.z

	# Armored watertight leaf body + recessed perimeter stiffening lip
	_st_box(st, Vector3.ZERO, Vector3(w, h, d), c_leaf)
	_st_box(st, Vector3(0.0, -h * 0.45, 0.0), Vector3(w - 0.06, 0.14, d + 0.03), c_haz)
	_st_box(st, Vector3(0.0,  h * 0.46, 0.0), Vector3(w - 0.04, 0.10, d + 0.02), c_frame)
	# Dual-sided locking handwheel, 4 brass dogging clamps & marine porthole viewport
	for fz: float in [-1.0, 1.0]:
		var z_face: float = fz * (d * 0.5 + 0.025)
		_st_box(st, Vector3(0.26, -0.02, z_face), Vector3(0.28, 0.045, 0.04), c_wheel)
		_st_box(st, Vector3(0.26, -0.02, z_face), Vector3(0.045, 0.28, 0.04), c_wheel)
		_st_cyl(st, Vector3(0.26, -0.02, z_face), 0.14, 0.14, 0.03, c_wheel, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(-0.04, 0.48, z_face - fz * 0.01), 0.16, 0.16, 0.03, c_brass, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(-0.04, 0.48, z_face), 0.12, 0.12, 0.02, c_port, 10, Vector3(PI * 0.5, 0.0, 0.0))
		for dy: float in [-0.46, 0.46]:
			_st_box(st, Vector3(-w * 0.42, dy, z_face), Vector3(0.09, 0.045, 0.04), c_brass)
			_st_box(st, Vector3( w * 0.42, dy, z_face), Vector3(0.09, 0.045, 0.04), c_brass)

	var am: ArrayMesh = st.commit()
	am.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = "PortalDoor_%s" % portal_id
	mi.set_meta("no_batch", true)
	mi.mesh = am
	mi.position = closed_pos
	mi.rotation.y = rot_y
	mi.layers = LAYER_PORTAL_DUAL
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 450.0
	_portal_doors_root.add_child(mi)

	_portal_doors[portal_id] = {
		"node": mi,
		"closed_pos": closed_pos,
		"open_pos": open_pos,
		"target": 0.0,
		"curr": 0.0,
	}


func _step_external_portal_doors(dt: float) -> void:
	for k: Variant in _portal_doors.keys():
		var entry: Dictionary = _portal_doors[k] as Dictionary
		var tgt: float = float(entry["target"])
		var cur: float = float(entry["curr"])
		if not is_equal_approx(cur, tgt):
			cur = move_toward(cur, tgt, PORTAL_SPEED * dt)
			entry["curr"] = cur
			var nd: Node3D = entry["node"] as Node3D
			if nd != null and is_instance_valid(nd):
				var p0: Vector3 = entry["closed_pos"] as Vector3
				var p1: Vector3 = entry["open_pos"] as Vector3
				nd.position = p0.lerp(p1, cur)


# ==============================================================================
# 3. 12 AUTO-SLIDING INTERNAL WATERTIGHT BULKHEAD DOORS (1 MULTIMESH = 1 DC!)
# ==============================================================================

func _build_internal_bulkhead_doors() -> void:
	_internal_doors = [
		# Deck 02 (Y = 9.00)
		{"center": Vector3(-1.65, DECK_02_Y + 1.08, -2.20), "slide_dir": Vector3(-1.0, 0.0, 0.0), "slide_dist": 1.24, "curr": 0.0, "deck_y": DECK_02_Y},
		{"center": Vector3( 1.65, DECK_02_Y + 1.08, -2.20), "slide_dir": Vector3( 1.0, 0.0, 0.0), "slide_dist": 1.24, "curr": 0.0, "deck_y": DECK_02_Y},
		{"center": Vector3( 0.00, DECK_02_Y + 1.08,  3.60), "slide_dir": Vector3( 1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_02_Y},
		# Deck 01 (Y = 5.45)
		{"center": Vector3(-0.50, DECK_01_Y + 1.08, -4.80), "slide_dir": Vector3( 1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_01_Y},
		{"center": Vector3(-0.50, DECK_01_Y + 1.08,  9.60), "slide_dir": Vector3( 1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_01_Y},
		{"center": Vector3(-0.50, DECK_01_Y + 1.08, 21.90), "slide_dir": Vector3( 1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_01_Y},
		# Deck -01 (Y = 2.05)
		{"center": Vector3( 0.00, DECK_M1_Y + 1.08, -36.50), "slide_dir": Vector3(1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_M1_Y},
		{"center": Vector3( 0.00, DECK_M1_Y + 1.08, -16.50), "slide_dir": Vector3(1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_M1_Y},
		{"center": Vector3( 0.00, DECK_M1_Y + 1.08,  18.50), "slide_dir": Vector3(1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_M1_Y},
		{"center": Vector3( 0.00, DECK_M1_Y + 1.08,  30.00), "slide_dir": Vector3(1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_M1_Y},
		# Deck -02 (Y = -1.60)
		{"center": Vector3( 0.00, DECK_M2_Y + 1.08,  17.50), "slide_dir": Vector3(1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_M2_Y},
		{"center": Vector3( 0.00, DECK_M2_Y + 1.08,  29.50), "slide_dir": Vector3(1.0, 0.0, 0.0), "slide_dist": 1.34, "curr": 0.0, "deck_y": DECK_M2_Y},
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_leaf := Color(0.28, 0.34, 0.42)
	var c_trim := Color(0.18, 0.22, 0.27)
	var c_haz  := Color(0.92, 0.74, 0.14)
	var c_port := Color(0.12, 0.26, 0.36)
	var c_whl  := Color(0.76, 0.78, 0.82)

	_st_box(st, Vector3.ZERO, Vector3(1.36, 2.12, 0.10), c_leaf)
	_st_box(st, Vector3(0.0, -0.96, 0.0), Vector3(1.32, 0.14, 0.12), c_haz)
	_st_box(st, Vector3(0.0,  0.98, 0.0), Vector3(1.34, 0.10, 0.12), c_trim)
	for fz: float in [-0.06, 0.06]:
		_st_box(st, Vector3(0.0, 0.46, fz), Vector3(0.32, 0.32, 0.02), c_port)
		_st_box(st, Vector3(0.34, -0.02, fz), Vector3(0.24, 0.04, 0.03), c_whl)
		_st_box(st, Vector3(0.34, -0.02, fz), Vector3(0.04, 0.24, 0.03), c_whl)

	var door_mat := StandardMaterial3D.new()
	door_mat.vertex_color_use_as_albedo = true
	door_mat.albedo_color = Color.WHITE
	door_mat.roughness = 0.68
	door_mat.metallic = 0.30
	_reg_mat(door_mat)

	var am: ArrayMesh = st.commit()
	am.surface_set_material(0, door_mat)

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = am
	mm.instance_count = _internal_doors.size()
	for i: int in range(_internal_doors.size()):
		var c: Vector3 = _internal_doors[i]["center"] as Vector3
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, c))

	_internal_doors_mm = MultiMeshInstance3D.new()
	_internal_doors_mm.name = "InternalBulkheadDoorsMM"
	_internal_doors_mm.set_meta("no_batch", true)
	_internal_doors_mm.multimesh = mm
	_internal_doors_mm.layers = LAYER_INTERIOR
	_internal_doors_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_internal_doors_mm.extra_cull_margin = 30.0
	_interior_root.add_child(_internal_doors_mm)


func _step_internal_bulkhead_doors(dt: float, walk_pos: Vector3, is_inside: bool) -> void:
	if _internal_doors_mm == null or _internal_doors_mm.multimesh == null:
		return
	var mm: MultiMesh = _internal_doors_mm.multimesh
	var trig_sq: float = INTERNAL_DOOR_TRIGGER_DIST * INTERNAL_DOOR_TRIGGER_DIST
	for i: int in range(_internal_doors.size()):
		var d: Dictionary = _internal_doors[i]
		var center: Vector3 = d["center"] as Vector3
		var want_open: bool = false
		if is_inside and absf(walk_pos.y - float(d["deck_y"])) <= 1.65:
			var dx: float = walk_pos.x - center.x
			var dz: float = walk_pos.z - center.z
			if dx * dx + dz * dz <= trig_sq:
				want_open = true
		var tgt: float = 1.0 if want_open else 0.0
		var cur: float = float(d["curr"])
		if not is_equal_approx(cur, tgt):
			cur = move_toward(cur, tgt, INTERNAL_DOOR_SPEED * dt)
			d["curr"] = cur
			var sdir: Vector3 = d["slide_dir"] as Vector3
			var pos: Vector3 = center + sdir * (float(d["slide_dist"]) * cur)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, pos))


# ==============================================================================
# 4. LIVE CPU SCREENS (0 SUBVIEWPORTS!), VLS 48 LED, COMMS LED, SHAFTS & GAUGES
# ==============================================================================

func _build_live_screens_and_hardware() -> void:
	# --- A. CPU-DRAWN CIC POLIMENT AESA RADAR SCREEN (384x240 RGBA8 = 0.36 MB) ---
	_img_cic_base = Image.create(CIC_RADAR_W, CIC_RADAR_H, false, Image.FORMAT_RGBA8)
	_img_cic_radar = Image.create(CIC_RADAR_W, CIC_RADAR_H, false, Image.FORMAT_RGBA8)
	_prerender_cic_radar_base()
	_img_cic_radar.blit_rect(_img_cic_base, Rect2i(0, 0, CIC_RADAR_W, CIC_RADAR_H), Vector2i.ZERO)
	_tex_cic_radar = ImageTexture.create_from_image(_img_cic_radar)

	var cic_mat := StandardMaterial3D.new()
	cic_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cic_mat.albedo_color = Color.WHITE
	cic_mat.albedo_texture = _tex_cic_radar
	cic_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_reg_mat(cic_mat)

	var cic_qm := QuadMesh.new()
	cic_qm.size = Vector2(2.74, 1.71)
	_cic_radar_mi = MeshInstance3D.new()
	_cic_radar_mi.name = "CICPolimentRadarScreen"
	_cic_radar_mi.mesh = cic_qm
	_cic_radar_mi.material_override = cic_mat
	_cic_radar_mi.position = Vector3(-1.85, 10.75, -13.68)
	_cic_radar_mi.layers = LAYER_INTERIOR
	_cic_radar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cic_radar_mi.visibility_range_end = 15.0
	_cic_radar_mi.visible = false
	_interior_root.add_child(_cic_radar_mi)

	# --- B. CPU-DRAWN ZARYA-M SONAR WATERFALL SCREEN (256x160 RGBA8 = 0.16 MB; +84 KB CPU scratch strip) ---
	_img_sonar = Image.create(SONAR_W, SONAR_H, false, Image.FORMAT_RGBA8)
	_img_sonar_tmp = Image.create(162, 130, false, Image.FORMAT_RGBA8)
	_init_sonar_canvas()
	_tex_sonar = ImageTexture.create_from_image(_img_sonar)

	var sonar_mat := StandardMaterial3D.new()
	sonar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sonar_mat.albedo_color = Color.WHITE
	sonar_mat.albedo_texture = _tex_sonar
	sonar_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_reg_mat(sonar_mat)

	var sonar_qm := QuadMesh.new()
	sonar_qm.size = Vector2(2.04, 1.00)
	_sonar_mi = MeshInstance3D.new()
	_sonar_mi.name = "ZaryaMSonarWaterfallScreen"
	_sonar_mi.mesh = sonar_qm
	_sonar_mi.material_override = sonar_mat
	_sonar_mi.position = Vector3(-3.48, DECK_02_Y + 1.42, 6.40)
	_sonar_mi.rotation.y = PI * 0.5
	_sonar_mi.layers = LAYER_INTERIOR
	_sonar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sonar_mi.visibility_range_end = 13.0
	_sonar_mi.visible = false
	_interior_root.add_child(_sonar_mi)

	# --- C. CONTINUOUSLY ROTATING CIC TACTICAL TABLE SWEEP ARM (1 DC) ---
	_cic_sweep_arm = Node3D.new()
	_cic_sweep_arm.name = "CICSweepArm"
	_cic_sweep_arm.position = Vector3(0.0, DECK_02_Y + 0.96, -8.20)
	_cic_sweep_arm.visible = false
	_interior_root.add_child(_cic_sweep_arm)

	var sw_mat := StandardMaterial3D.new()
	sw_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sw_mat.albedo_color = Color(0.36, 0.98, 1.0)
	_reg_mat(sw_mat)
	var sw_box := BoxMesh.new()
	sw_box.size = Vector3(0.035, 0.014, 0.58)
	sw_box.material = sw_mat
	var sw_mi := MeshInstance3D.new()
	sw_mi.mesh = sw_box
	sw_mi.position = Vector3(0.0, 0.0, -0.28)
	sw_mi.layers = LAYER_INTERIOR
	sw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sw_mi.visibility_range_end = 15.0
	_cic_sweep_arm.add_child(sw_mi)

	# --- D. 1-DC PULSING COMMS ENCRYPTION RACK STATUS LED MULTIMESH (36 LEDs, 1 DC!) ---
	var led_mesh := BoxMesh.new()
	led_mesh.size = Vector3(0.03, 0.045, 0.065)
	var led_mat := StandardMaterial3D.new()
	led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	led_mat.vertex_color_use_as_albedo = true
	led_mat.albedo_color = Color.WHITE
	_reg_mat(led_mat)
	led_mesh.material = led_mat

	var comms_mm := MultiMesh.new()
	comms_mm.transform_format = MultiMesh.TRANSFORM_3D
	comms_mm.use_colors = true
	comms_mm.mesh = led_mesh
	comms_mm.instance_count = 36
	var li: int = 0
	var rack_zs: Array[float] = [-1.25, -0.15, 1.95, 2.95]
	for sx: float in [-1.0, 1.0]:
		for rz: float in rack_zs:
			for k: int in range(4):
				if li >= 36:
					break
				var ly: float = DECK_02_Y + 0.85 + float(k) * 0.24
				var lx: float = sx * 3.41
				var lz: float = rz - 0.24 + float(k) * 0.16
				comms_mm.set_instance_transform(li, Transform3D(Basis.IDENTITY, Vector3(lx, ly, lz)))
				comms_mm.set_instance_color(li, Color(0.20, 1.0, 0.50))
				li += 1
	while li < 36:
		var k2: int = li - 32
		comms_mm.set_instance_transform(li, Transform3D(Basis.IDENTITY, Vector3(3.41, DECK_02_Y + 0.90 + float(k2) * 0.24, 0.65 + float(k2) * 0.16)))
		comms_mm.set_instance_color(li, Color(0.24, 0.92, 1.0))
		li += 1

	_comms_led_mm = MultiMeshInstance3D.new()
	_comms_led_mm.name = "CommsStatusLEDsMM"
	_comms_led_mm.multimesh = comms_mm
	_comms_led_mm.layers = LAYER_INTERIOR
	_comms_led_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_comms_led_mm.visibility_range_end = 15.0
	_comms_led_mm.visible = false
	_interior_root.add_child(_comms_led_mm)

	# --- E. 1-DC 48-CELL LIVE VLS STATUS LED BOARD AT (-1.60, 3.65, -17.80) ---
	var vls_cell_mesh := BoxMesh.new()
	vls_cell_mesh.size = Vector3(0.025, 0.082, 0.082)
	vls_cell_mesh.material = led_mat

	var vls_mm := MultiMesh.new()
	vls_mm.transform_format = MultiMesh.TRANSFORM_3D
	vls_mm.use_colors = true
	vls_mm.mesh = vls_cell_mesh
	vls_mm.instance_count = 48
	var ready_col := Color(0.18, 1.0, 0.46, 1.0)
	# Facing +X toward Deck -01 VLS aisle: UKSK 16 (4x4 forward side), Redut 32 (8x4 aft side)
	for idx: int in range(16):
		var row: int = idx >> 2
		var col: int = idx & 3
		var pz: float = -18.74 + float(col) * 0.145
		var py: float = 3.92 - float(row) * 0.165
		vls_mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, Vector3(-1.63, py, pz)))
		vls_mm.set_instance_color(idx, ready_col)
	for ridx: int in range(32):
		var row: int = ridx >> 3
		var col: int = ridx & 7
		var pz: float = -17.98 + float(col) * 0.145
		var py: float = 3.92 - float(row) * 0.165
		vls_mm.set_instance_transform(16 + ridx, Transform3D(Basis.IDENTITY, Vector3(-1.63, py, pz)))
		vls_mm.set_instance_color(16 + ridx, ready_col)

	_vls_board_mm = MultiMeshInstance3D.new()
	_vls_board_mm.name = "VLS48StatusMultiMesh"
	_vls_board_mm.multimesh = vls_mm
	_vls_board_mm.layers = LAYER_INTERIOR
	_vls_board_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vls_board_mm.visibility_range_end = 15.0
	_vls_board_mm.visible = false
	_interior_root.add_child(_vls_board_mm)

	_vls_board_label = _make_room_label(
		Vector3(-1.62, 4.13, -17.80),
		PI * 0.5,
		"48 VLS · ONIKS 8/8 · KALIBR 8/8 · E2 16/16 · D 16/16",
		Color(0.84, 0.98, 0.92),
		10.0
	)
	_vls_board_label.visible = false

	# --- F. TWIN LIVE SPINNING PROPELLER SHAFTS (X = +-1.45, Y = -1.05, Z = +6.0..+17.2) ---
	var shaft_mat := StandardMaterial3D.new()
	shaft_mat.vertex_color_use_as_albedo = true
	shaft_mat.albedo_color = Color.WHITE
	shaft_mat.roughness = 0.42
	shaft_mat.metallic = 0.68
	_reg_mat(shaft_mat)

	var st_sh := SurfaceTool.new()
	st_sh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_st := Color(0.68, 0.72, 0.78)
	var c_fl := Color(0.22, 0.25, 0.30)
	var c_hz := Color(0.96, 0.78, 0.14)
	var c_rd := Color(0.90, 0.20, 0.16)
	_st_cyl(st_sh, Vector3.ZERO, 0.145, 0.145, 11.20, c_st, 10, Vector3(PI * 0.5, 0.0, 0.0))
	for fz: float in [-4.0, -1.3, 1.3, 4.0]:
		_st_cyl(st_sh, Vector3(0.0, 0.0, fz), 0.23, 0.23, 0.15, c_fl, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st_sh, Vector3(0.0, 0.0, fz + 0.34), Vector3(0.32, 0.05, 0.24), c_hz)
		_st_box(st_sh, Vector3(0.0, 0.0, fz - 0.34), Vector3(0.05, 0.32, 0.24), c_rd)
	var shaft_am: ArrayMesh = st_sh.commit()
	shaft_am.surface_set_material(0, shaft_mat)

	for si: int in range(2):
		var sx: float = -1.45 if si == 0 else 1.45
		var snode := Node3D.new()
		snode.name = "CODAGPropShaft_%s" % ("Port" if si == 0 else "Stbd")
		snode.position = Vector3(sx, -1.05, 11.60)
		snode.visible = false
		_interior_root.add_child(snode)
		var smi := MeshInstance3D.new()
		smi.mesh = shaft_am
		smi.layers = LAYER_INTERIOR
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smi.visibility_range_end = 24.0
		snode.add_child(smi)
		if si == 0:
			_shaft_port = snode
		else:
			_shaft_stbd = snode

	# --- G. 6 LIVE ANIMATED TELEMETRY BARS IN 1 MULTIMESH (4 CODAG ECC + 2 FUEL/JP-5 = 1 DC!) ---
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(0.14, 0.64, 0.03)
	bar_mesh.material = led_mat

	_gauge_bar_bases = [
		# 0..3: CODAG ECC (Port RPM, Stbd RPM, Exhaust Temp, CODAG MW) at X = -2.95, Z = 15.05..16.55
		Vector3(-2.95, DECK_M2_Y + 1.28, 15.10),
		Vector3(-2.95, DECK_M2_Y + 1.28, 15.38),
		Vector3(-2.95, DECK_M2_Y + 1.28, 16.22),
		Vector3(-2.95, DECK_M2_Y + 1.28, 16.50),
		# 4..5: Fuel/JP-5 Manifold (Marine Diesel Level, Ka-27PL JP-5 Level) at Z = +39.86
		Vector3(-1.05, DECK_M2_Y + 1.32, 39.86),
		Vector3( 1.05, DECK_M2_Y + 1.32, 39.86),
	]
	_gauge_bar_yaws = PackedFloat32Array([PI * 0.5, PI * 0.5, PI * 0.5, PI * 0.5, 0.0, 0.0])

	var gmm := MultiMesh.new()
	gmm.transform_format = MultiMesh.TRANSFORM_3D
	gmm.use_colors = true
	gmm.mesh = bar_mesh
	gmm.instance_count = 6
	var bar_cols: Array[Color] = [
		Color(0.24, 0.94, 1.0),
		Color(0.24, 0.94, 1.0),
		Color(1.0, 0.72, 0.20),
		Color(0.22, 0.98, 0.52),
		Color(0.96, 0.78, 0.16),
		Color(0.76, 0.36, 0.94),
	]
	for bi: int in range(6):
		var b_xf := Transform3D(Basis(Vector3.UP, _gauge_bar_yaws[bi]), _gauge_bar_bases[bi])
		gmm.set_instance_transform(bi, b_xf)
		gmm.set_instance_color(bi, bar_cols[bi])

	_gauge_bars_mm = MultiMeshInstance3D.new()
	_gauge_bars_mm.name = "LiveGaugeBarsMM"
	_gauge_bars_mm.multimesh = gmm
	_gauge_bars_mm.layers = LAYER_INTERIOR
	_gauge_bars_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gauge_bars_mm.extra_cull_margin = 26.0
	_gauge_bars_mm.visible = false
	_interior_root.add_child(_gauge_bars_mm)

	_codag_gauge_label = _make_room_label(
		Vector3(-2.94, DECK_M2_Y + 1.66, 15.80),
		PI * 0.5,
		"CODAG M55R\nM90FR: 0 RPM\n10D49: 480 RPM\n0.0 KM/H · STOP",
		Color(0.88, 0.98, 1.0),
		10.0
	)
	_codag_gauge_label.visible = false
	_fuel_gauge_label = _make_room_label(
		Vector3(0.0, DECK_M2_Y + 1.68, 39.84),
		PI,
		"KHO NHIÊN LIỆU HQ-179\nDIESEL HÀNG HẢI: 94%\nNHIÊN LIỆU JP-5 Ka-27PL: 96%",
		Color(1.0, 0.90, 0.52),
		10.0
	)
	_fuel_gauge_label.visible = false


func _make_room_label(pos: Vector3, yaw: float, txt: String, col: Color, vis_end: float) -> Label3D:
	var lbl := Label3D.new()
	lbl.position = pos
	lbl.rotation.y = yaw
	lbl.text = txt
	lbl.font_size = 16
	lbl.pixel_size = 0.0021
	lbl.modulate = col
	lbl.outline_size = 4
	lbl.layers = LAYER_INTERIOR
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.visibility_range_end = vis_end
	_interior_root.add_child(lbl)
	return lbl


func _update_comms_led_pulse() -> void:
	if _comms_led_mm == null or _comms_led_mm.multimesh == null:
		return
	var mm: MultiMesh = _comms_led_mm.multimesh
	var cnt: int = mm.instance_count
	for i: int in range(cnt):
		var ph: float = sin(_anim_time * (2.6 + float(i % 5) * 0.85) + float(i) * 1.13)
		var bright: float = 0.40 + 0.60 * maxf(0.0, ph)
		if i % 7 == 0:
			mm.set_instance_color(i, Color(1.0 * bright, 0.72 * bright, 0.18 * bright))
		elif i % 3 == 0:
			mm.set_instance_color(i, Color(0.20 * bright, 0.92 * bright, 1.0 * bright))
		else:
			mm.set_instance_color(i, Color(0.18 * bright, 1.0 * bright, 0.48 * bright))


func _sync_vls_48_board(telemetry: Dictionary) -> void:
	if _vls_board_mm == null or _vls_board_mm.multimesh == null:
		return
	var a_oniks: int = clampi(int(telemetry.get("ammo_oniks", MAX_ONIKS)), 0, MAX_ONIKS)
	var a_kalibr: int = clampi(int(telemetry.get("ammo_kalibr", MAX_KALIBR)), 0, MAX_KALIBR)
	var a_e2: int = clampi(int(telemetry.get("ammo_9m96e2", MAX_9M96E2)), 0, MAX_9M96E2)
	var a_d: int = clampi(int(telemetry.get("ammo_9m96d", MAX_9M96D)), 0, MAX_9M96D)
	var h: int = a_oniks + (a_kalibr << 4) + (a_e2 << 8) + (a_d << 13)
	if h == _last_vls_hash:
		return
	_last_vls_hash = h

	var mm: MultiMesh = _vls_board_mm.multimesh
	var c_ready := Color(0.18, 1.0, 0.46, 1.0)
	var c_spent := Color(1.0, 0.22, 0.16, 1.0)

	var f_o: int = MAX_ONIKS - a_oniks
	for i: int in range(MAX_ONIKS):
		mm.set_instance_color(i, c_spent if i < f_o else c_ready)
	var f_k: int = MAX_KALIBR - a_kalibr
	for i: int in range(MAX_KALIBR):
		mm.set_instance_color(8 + i, c_spent if i < f_k else c_ready)
	var f_e2: int = MAX_9M96E2 - a_e2
	for i: int in range(MAX_9M96E2):
		mm.set_instance_color(16 + i, c_spent if i < f_e2 else c_ready)
	var f_d: int = MAX_9M96D - a_d
	for i: int in range(MAX_9M96D):
		mm.set_instance_color(32 + i, c_spent if i < f_d else c_ready)

	if _vls_board_label != null and is_instance_valid(_vls_board_label):
		_vls_board_label.text = "48 VLS · ONIKS %d/8 · KALIBR %d/8 · E2 %d/16 · D %d/16" % [a_oniks, a_kalibr, a_e2, a_d]


func _sync_codag_and_fuel_gauges(telemetry: Dictionary, eng_load: float) -> void:
	if _gauge_bars_mm == null or _gauge_bars_mm.multimesh == null:
		return
	var mm: MultiMesh = _gauge_bars_mm.multimesh
	var rpm_s: float = clampf(0.16 + eng_load * 0.84, 0.16, 1.0)
	var tmp_s: float = clampf(0.24 + eng_load * 0.72, 0.24, 0.98)
	var mw_s: float  = clampf(0.12 + eng_load * 0.88, 0.12, 1.0)
	var dsl_lvl: float = clampf(0.94 - fmod(_anim_time * 0.0002, 0.04) + sin(_anim_time * 0.9) * 0.015, 0.72, 0.98)
	var jp5_lvl: float = clampf(0.96 + cos(_anim_time * 0.7) * 0.015, 0.78, 0.98)

	_gauge_scales_buf[0] = rpm_s
	_gauge_scales_buf[1] = rpm_s
	_gauge_scales_buf[2] = tmp_s
	_gauge_scales_buf[3] = mw_s
	_gauge_scales_buf[4] = dsl_lvl
	_gauge_scales_buf[5] = jp5_lvl
	for bi: int in range(6):
		var sy: float = _gauge_scales_buf[bi]
		var base: Vector3 = _gauge_bar_bases[bi]
		var pos := Vector3(base.x, base.y + sy * 0.32, base.z)
		var b := Basis(Vector3.UP, _gauge_bar_yaws[bi]).scaled(Vector3(1.0, sy, 1.0))
		mm.set_instance_transform(bi, Transform3D(b, pos))

	if _codag_gauge_label != null and is_instance_valid(_codag_gauge_label):
		var spd_kmh: float = float(telemetry.get("speed_kmh", float(telemetry.get("speed_mps", 0.0)) * GameState.MPS_TO_KMH))
		var eot_lbl: String = String(telemetry.get("eot_label", "STOP"))
		var d_rpm: int = int(round(480.0 + minf(eng_load, 0.55) * 920.0))
		var t_rpm: int = int(round(lerpf(0.0, 3600.0, clampf((eng_load - 0.35) / 0.65, 0.0, 1.0)))) if eng_load > 0.42 else 0
		var mw_val: float = lerpf(1.2, 48.0, eng_load)
		_codag_gauge_label.text = "CODAG M55R · %.1f MW\nM90FR: %d RPM\n10D49: %d RPM\n%.1f KM/H · %s" % [mw_val, t_rpm, d_rpm, spd_kmh, eot_lbl]


# ==============================================================================
# 5. EXACTLY 2 SLIDING SHADOWLESS OMNILIGHT3Ds (LIGHT_CULL_MASK = 8)
# ==============================================================================

func _build_sliding_lights() -> void:
	_light_primary = OmniLight3D.new()
	_light_primary.name = "InteriorSlidingLight_Primary"
	_light_primary.light_cull_mask = LAYER_INTERIOR
	_light_primary.shadow_enabled = false
	_light_primary.omni_range = 13.5
	_light_primary.omni_attenuation = 1.15
	_light_primary.light_energy = 1.45
	_light_primary.light_color = Color(0.86, 0.92, 0.98)
	_light_primary.visible = false
	_interior_root.add_child(_light_primary)

	_light_secondary = OmniLight3D.new()
	_light_secondary.name = "InteriorSlidingLight_Secondary"
	_light_secondary.light_cull_mask = LAYER_INTERIOR
	_light_secondary.shadow_enabled = false
	_light_secondary.omni_range = 13.5
	_light_secondary.omni_attenuation = 1.20
	_light_secondary.light_energy = 1.10
	_light_secondary.light_color = Color(0.86, 0.92, 0.98)
	_light_secondary.visible = false
	_interior_root.add_child(_light_secondary)


func _step_sliding_lights(dt: float, walk_pos: Vector3, is_inside: bool, deck_id: String, room_id: String) -> void:
	if _light_primary == null or _light_secondary == null:
		return
	var show_l: bool = is_inside and _interior_visible
	if _light_primary.visible != show_l:
		_light_primary.visible = show_l
	if _light_secondary.visible != show_l:
		_light_secondary.visible = show_l
	if not show_l:
		_lights_snapped = false
		return

	var target_col: Color
	var e1: float = 1.45
	var e2: float = 1.05
	var ceil_y: float = DECK_01_CEIL
	match room_id:
		"02_cic":
			target_col = Color(0.76, 0.90, 1.0)
			ceil_y = DECK_02_CEIL
			e1 = 1.45; e2 = 1.08
		"03_comms", "04_fc_sonar":
			target_col = Color(0.72, 0.84, 0.98)
			ceil_y = DECK_02_CEIL
			e1 = 1.38; e2 = 1.00
		"05_captain_wardroom", "06_galley_mess", "08_crew_berthing":
			target_col = Color(1.0, 0.92, 0.78)
			ceil_y = DECK_01_CEIL
			e1 = 1.55; e2 = 1.15
		"07_sickbay":
			target_col = Color(0.94, 0.98, 1.0)
			ceil_y = DECK_01_CEIL
			e1 = 1.65; e2 = 1.18
		"09_ammo_130mm", "10_vls_48cell", "11a_damage_ctrl_gal", "11b_torpedo_bay", "12_provisions_cold":
			target_col = Color(0.82, 0.94, 1.0) if (room_id == "12_provisions_cold" and walk_pos.z >= 37.8) else Color(0.96, 0.94, 0.88)
			ceil_y = DECK_M1_CEIL
			e1 = 1.52; e2 = 1.14
		"13_codag_main", "14_aux_machinery", "15_fuel_jp5_pumps":
			target_col = Color(1.0, 0.85, 0.62)
			ceil_y = DECK_M1_CEIL - 0.35 if room_id == "13_codag_main" else DECK_M2_CEIL
			e1 = 1.60; e2 = 1.22
		_:
			target_col = Color(0.84, 0.92, 1.0)
			ceil_y = DECK_02_CEIL if deck_id == "D02" else DECK_01_CEIL

	var p1_tgt := Vector3(clampf(walk_pos.x * 0.55, -2.6, 2.6), ceil_y - 0.42, walk_pos.z)
	var p2_y: float = (DECK_M2_Y + 2.45) if (room_id == "11a_damage_ctrl_gal" and walk_pos.z > -4.5 and walk_pos.z < 15.5) else (ceil_y - 0.52)
	var p2_tgt := Vector3(0.0, p2_y, walk_pos.z + 5.20)

	if not _lights_snapped:
		_lights_snapped = true
		_cur_light_col = target_col
		_light_primary.position = p1_tgt
		_light_secondary.position = p2_tgt
		_light_primary.light_color = _cur_light_col
		_light_secondary.light_color = _cur_light_col
		_light_primary.light_energy = e1
		_light_secondary.light_energy = e2
		return

	var k: float = 1.0 - exp(-7.5 * dt)
	_cur_light_col = _cur_light_col.lerp(target_col, k)
	_light_primary.position = _light_primary.position.lerp(p1_tgt, k)
	_light_secondary.position = _light_secondary.position.lerp(p2_tgt, k)
	_light_primary.light_color = _cur_light_col
	_light_secondary.light_color = _cur_light_col
	_light_primary.light_energy = lerpf(_light_primary.light_energy, e1, k)
	_light_secondary.light_energy = lerpf(_light_secondary.light_energy, e2, k)


# ==============================================================================
# 6. 10 ARTICULATED LIVING NAVAL CREW (HUMANOIDRIGHELPER, LAYER 4, DECK-CULLED)
# ==============================================================================

func _build_ten_living_crew() -> void:
	var holder := Node3D.new()
	holder.name = "HQ179SeamlessCrew10"
	holder.set_meta("no_batch", true)
	_interior_root.add_child(holder)

	var c_white := Color(0.95, 0.96, 0.98)
	var c_navy_tr := Color(0.08, 0.14, 0.26)
	var c_navy_sh := Color(0.14, 0.24, 0.38)
	var c_eng_blue := Color(0.16, 0.34, 0.56)
	var c_gold := Color(0.92, 0.76, 0.22)

	var specs: Array[Dictionary] = [
		# 1. CIC Officer 1 (seated Port fwd Poliment AESA console)
		{
			"role": "cic_officer_1", "deck_id": "D02", "room_id": "02_cic",
			"pos": Vector3(-2.98, DECK_02_Y, -11.35), "yaw": 0.34,
			"pose": "type_radar", "seat_h": 0.52, "phase": 0.0, "prop": "none",
			"appearance": {
				"face_style": "male_fair", "skin_tone": "fair",
				"shirt": c_white, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": true, "uniform_style": "ceremonial_white",
				"gear": "officer_k08", "hat": "peaked_cap", "hat_color": c_white,
			},
		},
		# 2. CIC Officer 2 (seated Stbd fwd Weapons console)
		{
			"role": "cic_officer_2", "deck_id": "D02", "room_id": "02_cic",
			"pos": Vector3(2.98, DECK_02_Y, -11.35), "yaw": -0.34,
			"pose": "type_console", "seat_h": 0.52, "phase": 1.4, "prop": "none",
			"appearance": {
				"face_style": "male_medium", "skin_tone": "medium",
				"shirt": c_navy_sh, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": true, "uniform_style": "navy_k82",
				"gear": "officer_k08", "hat": "comms_headset",
			},
		},
		# 3. Comms Operator (seated at Port SATCOM terminal desk)
		{
			"role": "comms_operator", "deck_id": "D02", "room_id": "03_comms",
			"pos": Vector3(-2.35, DECK_02_Y, 0.80), "yaw": PI * 0.5,
			"pose": "type_console", "seat_h": 0.52, "phase": 2.3, "prop": "none",
			"appearance": {
				"face_style": "male_tanned", "skin_tone": "tanned",
				"shirt": c_white, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": true, "uniform_style": "sailor_stripe",
				"gear": "none", "hat": "comms_headset",
			},
		},
		# 4. Sonar Specialist (seated at Zarya-M Sonar Waterfall console)
		{
			"role": "sonar_specialist", "deck_id": "D02", "room_id": "04_fc_sonar",
			"pos": Vector3(-2.22, DECK_02_Y, 6.40), "yaw": PI * 0.5,
			"pose": "type_radar", "seat_h": 0.52, "phase": 3.1, "prop": "none",
			"appearance": {
				"face_style": "male_medium", "skin_tone": "medium",
				"shirt": c_navy_sh, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": true, "uniform_style": "navy_k82",
				"gear": "none", "hat": "comms_headset",
			},
		},
		# 5. Galley Cook (standing behind Port stainless galley induction stoves)
		{
			"role": "galley_cook", "deck_id": "D01", "room_id": "06_galley_mess",
			"pos": Vector3(-3.12, DECK_01_Y, 0.80), "yaw": PI * 0.5,
			"pose": "cook_stir_2hand", "seat_h": 0.46, "phase": 0.8, "prop": "cooking_pan",
			"appearance": {
				"face_style": "male_tanned", "skin_tone": "tanned",
				"shirt": c_white, "trousers": c_navy_tr, "accent": c_white,
				"short_sleeves": true, "uniform_style": "sailor_stripe",
				"gear": "none", "hat": "field_cap", "hat_color": c_white,
			},
		},
		# 6. Sickbay Naval Medic (standing beside medical treatment bed & ECG)
		{
			"role": "sickbay_medic", "deck_id": "D01", "room_id": "07_sickbay",
			"pos": Vector3(1.55, DECK_01_Y, 14.50), "yaw": -PI * 0.5,
			"pose": "inspect_cargo", "seat_h": 0.46, "phase": 1.9, "prop": "doctor_kit",
			"appearance": {
				"face_style": "male_fair", "skin_tone": "fair",
				"shirt": c_white, "trousers": c_white, "accent": Color(0.86, 0.16, 0.16),
				"short_sleeves": true, "uniform_style": "ceremonial_white",
				"gear": "none", "hat": "none",
			},
		},
		# 7. Berthing Duty Sailor (seated on starboard locker-side naval bench reading watch logbook, clear of walkway!)
		{
			"role": "berthing_sailor", "deck_id": "D01", "room_id": "08_crew_berthing",
			"pos": Vector3(2.90, DECK_01_Y, 23.40), "yaw": PI * 0.5,
			"pose": "read_book_2hand", "seat_h": 0.46, "phase": 4.2, "prop": "open_book",
			"appearance": {
				"face_style": "male_medium", "skin_tone": "medium",
				"shirt": c_white, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": true, "uniform_style": "sailor_stripe",
				"gear": "none", "hat": "none",
			},
		},
		# 8. VLS / Ammo Weapons Technician (standing inspecting 48-Cell VLS Status Board)
		{
			"role": "vls_ammo_tech", "deck_id": "D-01", "room_id": "10_vls_48cell",
			"pos": Vector3(-0.82, DECK_M1_Y, -17.80), "yaw": PI * 0.5,
			"pose": "inspect_cargo", "seat_h": 0.46, "phase": 2.7, "prop": "clipboard",
			"appearance": {
				"face_style": "male_tanned", "skin_tone": "tanned",
				"shirt": c_white, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": true, "uniform_style": "sailor_stripe",
				"gear": "none", "hat": "sailor_cap", "hat_color": c_white,
			},
		},
		# 9. CODAG Engine Room Engineer 1 (inspecting Port M90FR gas turbine)
		{
			"role": "codag_engineer_1", "deck_id": "D-02", "room_id": "13_codag_main",
			"pos": Vector3(-0.92, DECK_M2_Y, 2.20), "yaw": PI * 0.5,
			"pose": "repair_weld", "seat_h": 0.46, "phase": 3.5, "prop": "wrench",
			"appearance": {
				"face_style": "male_tanned", "skin_tone": "tanned",
				"shirt": c_eng_blue, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": false, "uniform_style": "navy_k82",
				"gear": "none", "hat": "sailor_cap", "hat_color": c_white,
			},
		},
		# 10. CODAG / Aux Machinery Engineer 2 (seated on welded naval stool facing -X toward CODAG ECC console)
		{
			"role": "codag_aux_engineer_2", "deck_id": "D-02", "room_id": "13_codag_main",
			"pos": Vector3(-1.96, DECK_M2_Y, 15.80), "yaw": PI * 0.5,
			"pose": "type_console", "seat_h": 0.50, "phase": 5.1, "prop": "none",
			"appearance": {
				"face_style": "male_medium", "skin_tone": "medium",
				"shirt": c_navy_sh, "trousers": c_navy_tr, "accent": c_gold,
				"short_sleeves": false, "uniform_style": "navy_k82",
				"gear": "none", "hat": "field_cap", "hat_color": Color(0.10, 0.18, 0.32),
			},
		},
	]

	for sp: Dictionary in specs:
		var role_id: String = String(sp["role"])
		var npc_node := Node3D.new()
		npc_node.name = "HQ179Crew_%s" % role_id
		npc_node.position = sp["pos"] as Vector3
		npc_node.rotation.y = float(sp["yaw"])
		npc_node.visible = false
		holder.add_child(npc_node)

		var rig: Dictionary = HumanoidRigHelper.build_character_rig(npc_node, false, "male_adult")
		if not rig.is_empty():
			HumanoidRigHelper.apply_appearance(rig, sp["appearance"] as Dictionary)
			var pkind: String = String(sp["prop"])
			if pkind != "none":
				HumanoidRigHelper.set_prop(rig, pkind)
			HumanoidRigHelper.apply_pose(
				rig,
				String(sp["pose"]),
				float(sp["phase"]),
				0.0,
				1.0,
				0.0,
				0.0,
				0.0,
				0.0,
				float(sp["seat_h"])
			)
		_enforce_visual_layer_and_shadow(npc_node, LAYER_INTERIOR)
		_crew_entries.append({
			"role": role_id,
			"deck_id": String(sp["deck_id"]),
			"room_id": String(sp["room_id"]),
			"pos": sp["pos"] as Vector3,
			"node": npc_node,
			"rig": rig,
			"pose": String(sp["pose"]),
			"seat_h": float(sp["seat_h"]),
			"phase": float(sp["phase"]),
			"anim_accum": 0.0,
		})


func _step_living_crew(
	dt: float,
	walk_pos: Vector3,
	is_inside: bool,
	active_deck_id: String,
	active_room_id: String
) -> void:
	# Strict room-aware + open-bulkhead-door culling with a zero-alloc hard cap of <= 2 nearest crew!
	# Guarantees <= 20 crew surfaces + <= 11 room geometry DCs -> <= 31 peak interior DCs (<= 35 Metal budget).
	const MAX_VIS_SQ: float = 16.0 * 16.0
	const DOOR_PEEK_SQ: float = 7.5 * 7.5
	var active_vis: bool = is_inside and _interior_visible
	var near_open_door: bool = false
	if active_vis:
		for di: int in range(_internal_doors.size()):
			var dd: Dictionary = _internal_doors[di]
			if float(dd["curr"]) <= 0.15:
				continue
			if absf(walk_pos.y - float(dd["deck_y"])) > 1.65:
				continue
			var dc: Vector3 = dd["center"] as Vector3
			var ddx: float = walk_pos.x - dc.x
			var ddz: float = walk_pos.z - dc.z
			if ddx * ddx + ddz * ddz <= 16.0:
				near_open_door = true
				break

	var best0_idx: int = -1
	var best0_dsq: float = 1e12
	var best1_idx: int = -1
	var best1_dsq: float = 1e12

	if active_vis:
		for i: int in range(_crew_entries.size()):
			var ce: Dictionary = _crew_entries[i]
			var c_room: String = String(ce["room_id"])
			var c_deck: String = String(ce["deck_id"])
			var c_pos: Vector3 = ce["pos"] as Vector3
			var d_sq: float = walk_pos.distance_squared_to(c_pos)
			var eligible: bool = false
			if c_room == active_room_id and d_sq <= MAX_VIS_SQ:
				eligible = true
			elif active_room_id == "11a_damage_ctrl_gal" and c_room == "13_codag_main" and d_sq <= MAX_VIS_SQ:
				eligible = true
			elif near_open_door and c_deck == active_deck_id and d_sq <= DOOR_PEEK_SQ:
				eligible = true
			if not eligible:
				continue
			if d_sq < best0_dsq:
				best1_idx = best0_idx
				best1_dsq = best0_dsq
				best0_idx = i
				best0_dsq = d_sq
			elif d_sq < best1_dsq:
				best1_idx = i
				best1_dsq = d_sq

	for i: int in range(_crew_entries.size()):
		var ce: Dictionary = _crew_entries[i]
		var nd: Node3D = ce["node"] as Node3D
		if nd == null or not is_instance_valid(nd):
			continue
		var should_vis: bool = (i == best0_idx or i == best1_idx)
		if nd.visible != should_vis:
			nd.visible = should_vis
		if not should_vis:
			continue
		var accum: float = float(ce["anim_accum"]) + dt
		if accum < 0.055:
			ce["anim_accum"] = accum
			continue
		ce["anim_accum"] = 0.0
		var rig: Dictionary = ce["rig"] as Dictionary
		if not rig.is_empty():
			HumanoidRigHelper.apply_pose(
				rig,
				String(ce["pose"]),
				_anim_time + float(ce["phase"]),
				0.0,
				0.24,
				0.0,
				0.0,
				0.0,
				0.0,
				float(ce["seat_h"]),
				accum
			)


# ==============================================================================
# 7. PROCEDURAL CODAG ENGINE ROOM HUM AUDIO (ZERO LEAKS, HEADLESS-SAFE)
# ==============================================================================

func _init_codag_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _codag_hum_wav == null:
		_codag_hum_wav = _build_codag_hum_wav()
	_codag_audio = AudioStreamPlayer.new()
	_codag_audio.name = "HQ179SeamlessCodagHum"
	_codag_audio.stream = _codag_hum_wav
	_codag_audio.volume_db = -32.0
	_codag_audio.pitch_scale = 0.84
	add_child(_codag_audio)


static func _build_codag_hum_wav() -> AudioStreamWAV:
	const SR: int = 11025
	const DUR: float = 1.6
	var n: int = int(SR * DUR)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var ph: float = TAU * t
		var s: float = (
			sin(ph * 45.0) * 0.34
			+ sin(ph * 90.0) * 0.22
			+ sin(ph * 135.0) * 0.12
			+ sin(ph * 270.0) * 0.055
			+ sin(ph * 420.0) * 0.025
		)
		var v: int = clampi(int(s * 14500.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav


func _step_codag_audio(walk_pos: Vector3, is_inside: bool, eng_load: float) -> void:
	if _codag_audio == null or not is_instance_valid(_codag_audio):
		return
	var muted_global: bool = AudioServer.is_bus_mute(0)
	if GameState != null:
		var mv: Variant = GameState.get("master_volume")
		if mv != null and float(mv) <= 0.01:
			muted_global = true
	if not is_inside or not _interior_visible or muted_global:
		if _codag_audio.playing and not _codag_audio.stream_paused:
			_codag_audio.stream_paused = true
		return
	if _codag_audio.stream_paused:
		_codag_audio.stream_paused = false
	elif not _codag_audio.playing:
		_codag_audio.play()

	var d_eng: float = walk_pos.distance_to(Vector3(0.0, DECK_M2_Y, 7.5))
	var prox: float = clampf(1.0 - maxf(0.0, d_eng - 6.0) / 28.0, 0.15, 1.0)
	_codag_audio.pitch_scale = lerpf(0.78, 1.48, eng_load)
	var base_db: float = lerpf(-25.0, -12.0, eng_load)
	var att_db: float = lerpf(-14.0, 0.0, prox)
	_codag_audio.volume_db = clampf(base_db + att_db, -39.0, -11.0)


# ==============================================================================
# 8. COMPLETE 5-DECK WALK ZONES, 8 STAIRS (S1..S8) & INTERACTABLES GRAPH
# ==============================================================================

func _init_navigation_and_interactables() -> void:
	_walk_zones.clear()
	_stairs.clear()
	_interactables.clear()

	# --- 8 INCLINED NAVAL STAIRWAYS (MATCHING HQ179VESSEL._sample_walkable_deck_y 1:1) ---
	_stairs = [
		{"id": "s1_bridge_cic",      "min_x": -0.60, "max_x":  0.60, "z_a":  -5.40, "y_a": DECK_BRIDGE_Y, "z_b":  -0.80, "y_b": DECK_02_Y},
		{"id": "s2_d02_d01_fwd",     "min_x": -4.30, "max_x": -3.30, "z_a":  -5.00, "y_a": DECK_02_Y,     "z_b":  -8.60, "y_b": DECK_01_Y},
		{"id": "s3_d02_d01_aft",     "min_x":  3.30, "max_x":  4.30, "z_a":   4.60, "y_a": DECK_02_Y,     "z_b":   8.40, "y_b": DECK_01_Y},
		{"id": "s4_d01_dm1_fwd",     "min_x": -0.55, "max_x":  0.55, "z_a":  -9.60, "y_a": DECK_01_Y,     "z_b": -13.40, "y_b": DECK_M1_Y},
		{"id": "s5_d01_dm1_aft",     "min_x": -0.65, "max_x":  0.65, "z_a":  28.40, "y_a": DECK_01_Y,     "z_b":  24.60, "y_b": DECK_M1_Y},
		{"id": "s6_dm1_dm2_codag",   "min_x": -0.60, "max_x":  0.60, "z_a":  -4.00, "y_a": DECK_M1_Y,     "z_b":   0.20, "y_b": DECK_M2_Y},
		{"id": "s7_dm1_dm2_aux",     "min_x":  1.25, "max_x":  2.35, "z_a":  22.70, "y_a": DECK_M1_Y,     "z_b":  18.90, "y_b": DECK_M2_Y},
		{"id": "s8_dm1_dm2_fuel",    "min_x": -0.60, "max_x":  0.60, "z_a":  35.60, "y_a": DECK_M1_Y,     "z_b":  31.60, "y_b": DECK_M2_Y},
	]

	# --- PORTAL THRESHOLD BRIDGES (LINKING EXTERIOR DECKS SEAMLESSLY TO INTERIOR; >= 0.20m OVERLAP!) ---
	_walk_zones.append({"id": "p1_bridge_portal", "min_x": -0.56, "max_x": 0.56, "min_z": -6.88, "max_z": -5.20, "floor_y": DECK_BRIDGE_Y, "portal_id": "portal_bridge"})
	_walk_zones.append({"id": "p2_deck_portal",   "min_x":  4.38, "max_x": 6.10, "min_z": -6.45, "max_z": -5.55, "floor_y": DECK_01_Y,     "portal_id": "portal_deck"})
	_walk_zones.append({"id": "p3_hangar_portal", "min_x":  2.05, "max_x": 3.15, "min_z": 32.00, "max_z": 34.45, "floor_y": DECK_01_Y,     "portal_id": "portal_hangar"})

	# --- DECK 02 WALK ZONES (Y = 9.00, CARVED AROUND TABLE, LECTERN, CONSOLES, S1 SHAFT, S2 & S3 CUTOUTS) ---
	_walk_zones.append({"id": "d02_cic_fwd",         "min_x": -2.15, "max_x":  2.15, "min_z": -13.25, "max_z": -11.80, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_cic_lec_port",    "min_x": -2.20, "max_x": -0.82, "min_z": -12.10, "max_z":  -8.90, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_cic_lec_stbd",    "min_x":  0.82, "max_x":  2.20, "min_z": -12.10, "max_z":  -8.90, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_cic_mid_fwd",     "min_x": -2.20, "max_x":  2.20, "min_z": -10.90, "max_z":  -9.15, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_cic_tbl_port",    "min_x": -3.10, "max_x": -1.25, "min_z":  -9.40, "max_z":  -4.80, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_cic_tbl_stbd",    "min_x":  1.25, "max_x":  4.10, "min_z":  -9.40, "max_z":  -2.42, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_cic_tbl_aft",     "min_x": -3.15, "max_x":  4.10, "min_z":  -7.30, "max_z":  -5.60, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_cic_port_aft",    "min_x": -4.25, "max_x": -0.90, "min_z":  -5.04, "max_z":  -2.42, "floor_y": DECK_02_Y})
	# Bulkhead 02/03 dual doorway bridges (Port & Stbd of S1 shaft!)
	_walk_zones.append({"id": "d02_door_cic_port",   "min_x": -2.14, "max_x": -1.16, "min_z":  -2.64, "max_z":  -1.76, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_door_cic_stbd",   "min_x":  1.16, "max_x":  2.14, "min_z":  -2.64, "max_z":  -1.76, "floor_y": DECK_02_Y})
	# 03_comms (catches S1 bottom at X[-0.60..+0.60], Z=-0.80!)
	_walk_zones.append({"id": "d02_comms_s1_port",   "min_x": -2.40, "max_x": -0.90, "min_z":  -1.98, "max_z":  -0.55, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_comms_s1_stbd",   "min_x":  0.90, "max_x":  3.20, "min_z":  -1.98, "max_z":  -0.55, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_comms_main",      "min_x": -2.40, "max_x":  3.20, "min_z":  -0.95, "max_z":   3.38, "floor_y": DECK_02_Y})
	# Bulkhead 03/04 doorway bridge
	_walk_zones.append({"id": "d02_door_sonar",      "min_x": -0.54, "max_x":  0.54, "min_z":   3.16, "max_z":   4.04, "floor_y": DECK_02_Y})
	# 04_fc_sonar (leads to S3 top at X[+3.30..+4.30], Z=+4.60, clears S3 railing!)
	_walk_zones.append({"id": "d02_sonar_entry",     "min_x": -1.95, "max_x":  4.25, "min_z":   3.82, "max_z":   4.76, "floor_y": DECK_02_Y})
	_walk_zones.append({"id": "d02_sonar_center",    "min_x": -1.95, "max_x":  3.12, "min_z":   4.55, "max_z":   8.18, "floor_y": DECK_02_Y})

	# --- DECK 01 WALK ZONES (Y = 5.45, CARVED AROUND FURNITURE, S4 & S5 CUTOUTS) ---
	# 05_captain_wardroom
	_walk_zones.append({"id": "d01_cap_fwd",         "min_x": -2.05, "max_x":  2.15, "min_z": -14.20, "max_z": -13.45, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_cap_s4_port",     "min_x": -2.05, "max_x": -0.72, "min_z": -13.70, "max_z":  -9.45, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_cap_s4_stbd",     "min_x":  0.72, "max_x":  2.15, "min_z": -13.70, "max_z":  -9.45, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_cap_porthole",    "min_x":  1.95, "max_x":  4.35, "min_z": -11.55, "max_z": -10.05, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_cap_s2_land",     "min_x": -4.35, "max_x": -1.85, "min_z":  -9.70, "max_z":  -8.48, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_cap_aft_hall",    "min_x": -3.10, "max_x":  1.94, "min_z":  -9.68, "max_z":  -5.02, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_cap_p2_vest",     "min_x": -2.20, "max_x":  4.62, "min_z":  -6.85, "max_z":  -5.02, "floor_y": DECK_01_Y})
	# Bulkhead 05/06 doorway bridge (X = -0.50)
	_walk_zones.append({"id": "d01_door_05_06",      "min_x": -1.04, "max_x":  0.04, "min_z":  -5.24, "max_z":  -4.36, "floor_y": DECK_01_Y})
	# 06_galley_mess
	_walk_zones.append({"id": "d01_galley_prom",     "min_x": -1.65, "max_x":  0.25, "min_z":  -4.58, "max_z":   9.38, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_mess_fwd",        "min_x": -1.65, "max_x":  4.35, "min_z":  -4.58, "max_z":  -2.40, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_mess_stbd",       "min_x":  2.55, "max_x":  4.35, "min_z":  -2.62, "max_z":   4.50, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_mess_aft_mid",    "min_x": -4.25, "max_x":  3.15, "min_z":   4.30, "max_z":   9.38, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_mess_s3_land",    "min_x":  2.95, "max_x":  4.35, "min_z":   8.25, "max_z":   9.38, "floor_y": DECK_01_Y})
	# Bulkhead 06/07 doorway bridge (X = -0.50)
	_walk_zones.append({"id": "d01_door_06_07",      "min_x": -1.04, "max_x":  0.04, "min_z":   9.16, "max_z":  10.04, "floor_y": DECK_01_Y})
	# 07_sickbay (strictly X[-2.05..+4.20] -> clears Port Boat Bay!)
	_walk_zones.append({"id": "d01_sick_main",       "min_x": -2.05, "max_x":  1.35, "min_z":   9.82, "max_z":  21.68, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_sick_fwd",        "min_x": -2.05, "max_x":  3.20, "min_z":   9.82, "max_z":  13.05, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_sick_aft",        "min_x": -2.05, "max_x":  3.20, "min_z":  15.95, "max_z":  21.68, "floor_y": DECK_01_Y})
	# Bulkhead 07/08 doorway bridge (X = -0.50)
	_walk_zones.append({"id": "d01_door_07_08",      "min_x": -1.04, "max_x":  0.04, "min_z":  21.46, "max_z":  22.34, "floor_y": DECK_01_Y})
	# 08_crew_berthing (carved around S5 cutout X[-0.68..+0.68], Z[24.55..28.40], stbd aft bunk & Portal 3 X=+2.60!)
	_walk_zones.append({"id": "d01_berth_fwd",       "min_x": -2.45, "max_x":  2.45, "min_z":  22.12, "max_z":  24.48, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_berth_port",      "min_x": -2.45, "max_x": -0.80, "min_z":  24.26, "max_z":  28.60, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_berth_stbd",      "min_x":  0.80, "max_x":  2.45, "min_z":  24.26, "max_z":  28.60, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_berth_aft",       "min_x": -2.45, "max_x":  3.06, "min_z":  28.25, "max_z":  32.22, "floor_y": DECK_01_Y})
	_walk_zones.append({"id": "d01_berth_p3_vest",   "min_x":  1.80, "max_x":  3.15, "min_z":  28.75, "max_z":  32.22, "floor_y": DECK_01_Y})

	# --- DECK -01 WALK ZONES (Y = 2.05, CARVED AROUND HOIST, 48 VLS, CODAG OVERLOOK WELL, S7 & S8) ---
	# 09_ammo_130mm
	_walk_zones.append({"id": "dm1_ammo_aft",        "min_x": -2.65, "max_x":  2.65, "min_z": -40.15, "max_z": -36.72, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_ammo_port",       "min_x": -2.75, "max_x": -1.28, "min_z": -42.65, "max_z": -39.95, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_ammo_stbd",       "min_x":  1.28, "max_x":  2.75, "min_z": -42.65, "max_z": -39.95, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_door_09_10",      "min_x": -0.54, "max_x":  0.54, "min_z": -36.94, "max_z": -36.06, "floor_y": DECK_M1_Y})
	# 10_vls_48cell
	_walk_zones.append({"id": "dm1_vls_catwalk",     "min_x": -1.45, "max_x":  1.45, "min_z": -36.28, "max_z": -19.40, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_vls_board_bay",   "min_x": -1.42, "max_x":  3.80, "min_z": -19.60, "max_z": -16.72, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_door_10_11a",     "min_x": -0.54, "max_x":  0.54, "min_z": -16.94, "max_z": -16.06, "floor_y": DECK_M1_Y})
	# 11a_damage_ctrl_gal + 2-Deck CODAG Overlook Mezzanine Catwalks!
	_walk_zones.append({"id": "dm1_dc_fwd",          "min_x": -3.35, "max_x":  3.35, "min_z": -16.28, "max_z": -13.28, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_dc_s4_port",      "min_x": -3.35, "max_x": -0.75, "min_z": -13.50, "max_z":  -9.40, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_dc_s4_stbd",      "min_x":  0.75, "max_x":  3.35, "min_z": -13.50, "max_z":  -9.40, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_dc_aft",          "min_x": -4.42, "max_x":  4.42, "min_z":  -9.60, "max_z":  -4.08, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_mezz_port",       "min_x": -4.42, "max_x": -3.22, "min_z":  -4.32, "max_z":  15.28, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_mezz_stbd",       "min_x":  3.22, "max_x":  4.42, "min_z":  -4.32, "max_z":  15.28, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_mezz_aft",        "min_x": -4.42, "max_x":  4.42, "min_z":  15.05, "max_z":  18.28, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_door_11a_11b",    "min_x": -0.54, "max_x":  0.54, "min_z":  18.06, "max_z":  18.94, "floor_y": DECK_M1_Y})
	# 11b_torpedo_bay (carved around S7 cutout X[+1.18..+2.42], Z[18.80..22.70] & S5 foot Z=24.60)
	_walk_zones.append({"id": "dm1_torp_fwd_port",   "min_x": -2.40, "max_x":  1.05, "min_z":  18.72, "max_z":  24.75, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_torp_s7_top",     "min_x": -2.40, "max_x":  2.45, "min_z":  22.58, "max_z":  24.75, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_torp_s5_port",    "min_x": -2.40, "max_x": -0.78, "min_z":  24.55, "max_z":  28.60, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_torp_s5_stbd",    "min_x":  0.78, "max_x":  2.40, "min_z":  24.55, "max_z":  28.60, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_torp_aft",        "min_x": -2.40, "max_x":  2.40, "min_z":  28.40, "max_z":  29.78, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_door_11b_12",     "min_x": -0.54, "max_x":  0.54, "min_z":  29.56, "max_z":  30.44, "floor_y": DECK_M1_Y})
	# 12_provisions_cold (carved around S8 cutout X[-0.68..+0.68], Z[31.50..35.60] & Cold Room walk-in!)
	_walk_zones.append({"id": "dm1_prov_fwd",        "min_x": -3.15, "max_x":  3.15, "min_z":  30.22, "max_z":  31.48, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_prov_port",       "min_x": -3.15, "max_x": -0.78, "min_z":  31.26, "max_z":  35.75, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_prov_stbd",       "min_x":  0.78, "max_x":  3.15, "min_z":  31.26, "max_z":  35.75, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_prov_mid",        "min_x": -3.15, "max_x":  3.15, "min_z":  35.50, "max_z":  37.78, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_cold_door",       "min_x": -0.82, "max_x":  0.82, "min_z":  37.56, "max_z":  38.42, "floor_y": DECK_M1_Y})
	_walk_zones.append({"id": "dm1_cold_room",       "min_x": -1.95, "max_x":  1.95, "min_z":  38.20, "max_z":  43.15, "floor_y": DECK_M1_Y})

	# --- DECK -02 WALK ZONES (Y = -1.60, CARVED AROUND CODAG ENGINES, SHAFTS, AUX GENS & FUEL TANKS) ---
	# 13_codag_main
	_walk_zones.append({"id": "dm2_codag_center",    "min_x": -1.04, "max_x":  1.04, "min_z":   0.05, "max_z":  17.28, "floor_y": DECK_M2_Y})
	_walk_zones.append({"id": "dm2_door_13_14",      "min_x": -0.54, "max_x":  0.54, "min_z":  17.06, "max_z":  17.94, "floor_y": DECK_M2_Y})
	# 14_aux_machinery
	_walk_zones.append({"id": "dm2_aux_fwd",         "min_x": -1.85, "max_x":  2.45, "min_z":  17.72, "max_z":  19.05, "floor_y": DECK_M2_Y})
	_walk_zones.append({"id": "dm2_aux_center",      "min_x": -1.85, "max_x":  1.10, "min_z":  18.82, "max_z":  29.28, "floor_y": DECK_M2_Y})
	_walk_zones.append({"id": "dm2_aux_aft",         "min_x": -1.85, "max_x":  2.45, "min_z":  22.85, "max_z":  29.28, "floor_y": DECK_M2_Y})
	_walk_zones.append({"id": "dm2_door_14_15",      "min_x": -0.54, "max_x":  0.54, "min_z":  29.06, "max_z":  29.94, "floor_y": DECK_M2_Y})
	# 15_fuel_jp5_pumps
	_walk_zones.append({"id": "dm2_fuel_fwd",        "min_x": -1.95, "max_x":  1.95, "min_z":  29.72, "max_z":  31.72, "floor_y": DECK_M2_Y})
	_walk_zones.append({"id": "dm2_fuel_port",       "min_x": -1.95, "max_x": -0.78, "min_z":  31.52, "max_z":  35.80, "floor_y": DECK_M2_Y})
	_walk_zones.append({"id": "dm2_fuel_stbd",       "min_x":  0.78, "max_x":  1.95, "min_z":  31.52, "max_z":  35.80, "floor_y": DECK_M2_Y})
	_walk_zones.append({"id": "dm2_fuel_manifold",   "min_x": -1.95, "max_x":  1.95, "min_z":  35.58, "max_z":  38.55, "floor_y": DECK_M2_Y})

	# --- INTERACTABLES (18 TOTAL: 3 PORTALS + 15 COMPARTMENTS; EXACT HQ179VESSEL SCHEMA) ---
	_interactables = [
		{
			"id": "portal_bridge", "deck_id": "BRG", "room_id": "01_bridge",
			"pos": Vector3(0.0, DECK_BRIDGE_Y, -6.10), "rad": 1.95, "y_tol": 1.35,
			"prompt": "[E] Mở / Đóng Cửa Kín Nước Đài Chỉ Huy -> Tầng 02 CIC",
		},
		{
			"id": "portal_deck", "deck_id": "D01", "room_id": "05_captain_wardroom",
			"pos": Vector3(5.38, DECK_01_Y, -6.00), "rad": 2.15, "y_tol": 1.35,
			"prompt": "[E] Mở / Đóng Cửa Kín Nước Mạn Phải -> Khoang Nội Thất",
		},
		{
			"id": "portal_hangar", "deck_id": "D01", "room_id": "08_crew_berthing",
			"pos": Vector3(2.60, DECK_01_Y, 33.10), "rad": 2.15, "y_tol": 1.35,
			"prompt": "[E] Mở / Đóng Cửa Kín Nước Hầm Trực Thăng -> Tầng 01",
		},
		{
			"id": "hq179_cic_fire_control", "deck_id": "D02", "room_id": "02_cic",
			"pos": Vector3(0.0, DECK_02_Y, -11.20), "rad": 2.55, "y_tol": 1.35,
			"prompt": "[E] Điều Khiển Hỏa Lực Tích Hợp CIC (48 VLS · Pháo 130mm · Ngư Lôi)",
		},
		{
			"id": "hq179_comms_satcom", "deck_id": "D02", "room_id": "03_comms",
			"pos": Vector3(-2.15, DECK_02_Y, 0.80), "rad": 2.25, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Liên Lạc SATCOM & Mã Hóa (Sở Chỉ Huy Trường Sa · DK1/15)",
		},
		{
			"id": "hq179_sonar_zarya", "deck_id": "D02", "room_id": "04_fc_sonar",
			"pos": Vector3(-1.85, DECK_02_Y, 6.40), "rad": 2.40, "y_tol": 1.35,
			"prompt": "[E] Phát Xung Sonar Chủ Động Zarya-M Quét Đáy Biển",
		},
		{
			"id": "hq179_captain_tea", "deck_id": "D01", "room_id": "05_captain_wardroom",
			"pos": Vector3(1.90, DECK_01_Y, -7.80), "rad": 2.25, "y_tol": 1.35,
			"prompt": "[E] Thưởng Trà Nóng Phòng Hạm Trưởng (+35 Thể lực · +3 Tinh thần)",
		},
		{
			"id": "hq179_cabin_rest", "deck_id": "D01", "room_id": "05_captain_wardroom",
			"pos": Vector3(2.05, DECK_01_Y, -12.80), "rad": 2.35, "y_tol": 1.35,
			"prompt": "[E] Nghỉ Ngơi Tại Phòng Riêng Hạm Trưởng HQ-179",
		},
		{
			"id": "hq179_cabin_wardrobe", "deck_id": "D01", "room_id": "05_captain_wardroom",
			"pos": Vector3(2.85, DECK_01_Y, -9.20), "rad": 2.15, "y_tol": 1.35,
			"prompt": "[E] Mở Tủ Quân Phục Sĩ Quan Kỳ Hạm HQ-179",
		},
		{
			"id": "hq179_mess_meal", "deck_id": "D01", "room_id": "06_galley_mess",
			"pos": Vector3(-1.20, DECK_01_Y, 0.40), "rad": 2.45, "y_tol": 1.35,
			"prompt": "[E] Dùng Bữa Cơm Hải Quân Nóng Tại Bếp Ăn (+30 Thể lực · +2 Tinh thần)",
		},
		{
			"id": "hq179_sickbay_heal", "deck_id": "D01", "room_id": "07_sickbay",
			"pos": Vector3(1.25, DECK_01_Y, 14.50), "rad": 2.45, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Quân Y & Hồi Phục Toàn Bộ Thể Lực",
		},
		{
			"id": "hq179_ammo_130mm", "deck_id": "D-01", "room_id": "09_ammo_130mm",
			"pos": Vector3(0.0, DECK_M1_Y, -39.95), "rad": 2.45, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Hầm Đạn Pháo A-192M 130mm & Cảm Biến Nhiệt (21 C)",
		},
		{
			"id": "hq179_vls_reload", "deck_id": "D-01", "room_id": "10_vls_48cell",
			"pos": Vector3(-1.05, DECK_M1_Y, -17.80), "rad": 2.70, "y_tol": 1.35,
			"prompt": "[E] Bảng Trạng Thái & Tái Nạp Đạn Dược 48 VLS / 130mm",
		},
		{
			"id": "hq179_torpedo_check", "deck_id": "D-01", "room_id": "11b_torpedo_bay",
			"pos": Vector3(-2.15, DECK_M1_Y, 24.50), "rad": 2.55, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Ngư Lôi Dự Bị Paket-NK 324mm & Cơ Cấu Nạp",
		},
		{
			"id": "hq179_provisions_check", "deck_id": "D-01", "room_id": "12_provisions_cold",
			"pos": Vector3(0.0, DECK_M1_Y, 37.95), "rad": 2.50, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Kho Lương Thực 30 Ngày & Kho Lạnh (-18 C)",
		},
		{
			"id": "hq179_engine_check", "deck_id": "D-02", "room_id": "13_codag_main",
			"pos": Vector3(-1.02, DECK_M2_Y, 15.80), "rad": 2.65, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Tổ Hợp Động Lực CODAG M90FR / 10D49",
		},
		{
			"id": "hq179_aux_check", "deck_id": "D-02", "room_id": "14_aux_machinery",
			"pos": Vector3(-1.45, DECK_M2_Y, 23.50), "rad": 2.55, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Máy Phát Điện Diesel · Lọc Nước RO & Bơm Cứu Hỏa",
		},
		{
			"id": "hq179_fuel_check", "deck_id": "D-02", "room_id": "15_fuel_jp5_pumps",
			"pos": Vector3(0.0, DECK_M2_Y, 38.10), "rad": 2.50, "y_tol": 1.35,
			"prompt": "[E] Kiểm Tra Hệ Thống Dầu Diesel & Nhiên Liệu JP-5 Ka-27PL",
		},
	]


# ==============================================================================
# 9. CPU-DRAWN LIVE SCREENS (POLIMENT AESA 384x240 @ 4 Hz + SONAR 256x160 @ 3 Hz)
# ==============================================================================

func _sync_c4isr_buffers() -> void:
	_c4_friendly_cnt = 0
	_c4_track_cnt = 0
	if _c4isr_ref == null or not is_instance_valid(_c4isr_ref) or not _c4isr_ref.has_method("get_c4isr_snapshot"):
		return
	var snap_v: Variant = _c4isr_ref.call("get_c4isr_snapshot")
	if not (snap_v is Dictionary):
		return
	var snap: Dictionary = snap_v as Dictionary
	var fu_v: Variant = snap.get("friendly_units", [])
	if fu_v is Array:
		var arr: Array = fu_v as Array
		for i: int in range(arr.size()):
			if _c4_friendly_cnt >= _c4_friendly_xz.size():
				break
			var uv: Variant = arr[i]
			if uv is Dictionary:
				var ud: Dictionary = uv as Dictionary
				if String(ud.get("id", "")) == "hq179":
					continue
				var up: Vector3 = ud.get("pos", Vector3.ZERO) as Vector3
				_c4_friendly_xz[_c4_friendly_cnt] = Vector2(up.x, up.z)
				_c4_friendly_dom[_c4_friendly_cnt] = 1 if String(ud.get("domain", "SEA")) == "AIR" else 0
				_c4_friendly_cnt += 1
	var tr_v: Variant = snap.get("active_tracks", [])
	if tr_v is Array:
		var tarr: Array = tr_v as Array
		for i: int in range(tarr.size()):
			if _c4_track_cnt >= _c4_track_xz.size():
				break
			var tv: Variant = tarr[i]
			if tv is Dictionary:
				var td: Dictionary = tv as Dictionary
				var tp: Vector3 = td.get("pos", Vector3.ZERO) as Vector3
				var iff_s: String = String(td.get("iff", "UNKNOWN"))
				_c4_track_xz[_c4_track_cnt] = Vector2(tp.x, tp.z)
				_c4_track_dom[_c4_track_cnt] = 1 if String(td.get("domain", "AIR")) == "AIR" else 0
				_c4_track_iff[_c4_track_cnt] = 1 if iff_s == "HOSTILE" else (2 if iff_s == "CIVIL_SAFE" else 0)
				_c4_track_cnt += 1


func _prerender_cic_radar_base() -> void:
	var bg := Color(0.012, 0.036, 0.075, 1.0)
	var hdr := Color(0.022, 0.10, 0.21, 1.0)
	var panel := Color(0.018, 0.068, 0.138, 1.0)
	var ring := Color(0.10, 0.42, 0.62, 1.0)
	var spoke := Color(0.05, 0.22, 0.34, 1.0)
	var cyan := Color(0.24, 0.92, 1.0, 1.0)

	_img_cic_base.fill(bg)
	_px_fill_rect(_img_cic_base, 0, 0, CIC_RADAR_W - 1, 22, hdr)
	_px_draw_text(_img_cic_base, 8, 8, "5P-20K POLIMENT AESA - HQ-179 CIC", cyan)
	_px_fill_rect(_img_cic_base, 214, 28, 376, 232, panel)
	_px_rect_outline(_img_cic_base, 214, 28, 376, 232, ring)
	_px_rect_outline(_img_cic_base, 1, 1, CIC_RADAR_W - 2, CIC_RADAR_H - 2, cyan)

	# 360-deg PPI Scope Rings & Compass Spokes centered at (110, 130), R = 88
	var cx: int = 110
	var cy: int = 130
	for si: int in range(8):
		var ang: float = float(si) * (TAU / 8.0)
		_px_line(_img_cic_base, cx, cy, cx + int(roundf(cos(ang) * 88.0)), cy + int(roundf(sin(ang) * 88.0)), spoke)
	for r: int in [22, 44, 66, 88]:
		_px_circle(_img_cic_base, cx, cy, r, cyan if r == 88 else ring)
	_px_draw_text(_img_cic_base, cx - 2, 32, "N", cyan)
	_px_draw_text(_img_cic_base, cx - 2, 222, "S", ring)
	_px_draw_text(_img_cic_base, 12, cy - 3, "W", ring)
	_px_draw_text(_img_cic_base, 202, cy - 3, "E", ring)


func _render_cic_radar_texture(telemetry: Dictionary) -> void:
	if _img_cic_radar == null or _img_cic_base == null or _tex_cic_radar == null:
		return
	_img_cic_radar.blit_rect(_img_cic_base, Rect2i(0, 0, CIC_RADAR_W, CIC_RADAR_H), Vector2i.ZERO)

	var cyan  := Color(0.24, 0.94, 1.0, 1.0)
	var green := Color(0.20, 1.0, 0.50, 1.0)
	var amber := Color(1.0, 0.78, 0.24, 1.0)
	var red   := Color(1.0, 0.28, 0.22, 1.0)
	var white := Color(0.90, 0.96, 1.0, 1.0)

	var cx: int = 110
	var cy: int = 130
	var max_r: float = 86.0

	# Rotating AESA phosphor sweep fan
	var sweep: float = fposmod(_anim_time * 1.55, TAU)
	for ti: int in range(5):
		var a: float = sweep - float(ti) * 0.08
		var f: float = 1.0 - float(ti) * 0.18
		var sc := Color(cyan.r * f * 0.72, cyan.g * f * 0.85, cyan.b * f, 1.0)
		_px_line(_img_cic_radar, cx, cy, cx + int(roundf(cos(a) * max_r)), cy + int(roundf(sin(a) * max_r)), sc)

	var ship_pos: Vector3 = telemetry.get("world_pos", Vector3(433.0, 0.0, 65.0)) as Vector3
	var ship_xz := Vector2(ship_pos.x, ship_pos.z)
	var hdg_deg: float = float(telemetry.get("heading_deg", 180.0))
	var spd_kmh: float = float(telemetry.get("speed_kmh", float(telemetry.get("speed_mps", 0.0)) * GameState.MPS_TO_KMH))
	var eot_lbl: String = String(telemetry.get("eot_label", "STOP"))
	var ukc_m: float = float(telemetry.get("ukc_m", 13.3))

	# Own-ship heading vector & icon at PPI center
	var h_rad: float = deg_to_rad(hdg_deg)
	_px_line(_img_cic_radar, cx, cy, cx + int(roundf(sin(h_rad) * 18.0)), cy - int(roundf(cos(h_rad) * 18.0)), amber)
	_px_disc(_img_cic_radar, cx, cy, 3, amber)

	# Truong Sa Lon reference ring (3600m radar scale)
	var scale_m: float = max_r / 3600.0
	var ts_ofs: Vector2 = (Vector2(0.0, -180.0) - ship_xz) * scale_m
	if ts_ofs.length() <= max_r - 6.0:
		_px_circle(_img_cic_radar, cx + int(roundf(ts_ofs.x)), cy + int(roundf(ts_ofs.y)), 6, Color(0.24, 0.82, 0.52, 1.0))

	# Friendly units
	for fi: int in range(_c4_friendly_cnt):
		var ofs: Vector2 = (_c4_friendly_xz[fi] - ship_xz) * scale_m
		if ofs.length() <= max_r - 4.0:
			var fc: Color = cyan if _c4_friendly_dom[fi] == 1 else green
			_px_disc(_img_cic_radar, cx + int(roundf(ofs.x)), cy + int(roundf(ofs.y)), 2, fc)

	# Active C4ISR Air & Sea Tracks
	var air_cnt: int = 0
	var sea_cnt: int = 0
	for ti: int in range(_c4_track_cnt):
		var is_air: bool = (_c4_track_dom[ti] == 1)
		if is_air:
			air_cnt += 1
		else:
			sea_cnt += 1
		var tofs: Vector2 = (_c4_track_xz[ti] - ship_xz) * scale_m
		if tofs.length() > max_r - 5.0:
			tofs = tofs.normalized() * (max_r - 5.0)
		var tx: int = cx + int(roundf(tofs.x))
		var ty: int = cy + int(roundf(tofs.y))
		var tc: Color = red if _c4_track_iff[ti] == 1 else (green if _c4_track_iff[ti] == 2 else amber)
		if is_air:
			_px_line(_img_cic_radar, tx, ty - 4, tx + 4, ty, tc)
			_px_line(_img_cic_radar, tx + 4, ty, tx, ty + 4, tc)
			_px_line(_img_cic_radar, tx, ty + 4, tx - 4, ty, tc)
			_px_line(_img_cic_radar, tx - 4, ty, tx, ty - 4, tc)
		else:
			_px_rect_outline(_img_cic_radar, tx - 3, ty - 3, tx + 3, ty + 3, tc)

	# Right Telemetry & 48-Cell VLS Status Bars
	var a_o: int = int(telemetry.get("ammo_oniks", MAX_ONIKS))
	var a_k: int = int(telemetry.get("ammo_kalibr", MAX_KALIBR))
	var a_e2: int = int(telemetry.get("ammo_9m96e2", MAX_9M96E2))
	var a_d: int = int(telemetry.get("ammo_9m96d", MAX_9M96D))
	var a_130: int = int(telemetry.get("ammo_130mm", 60))
	var a_torp: int = int(telemetry.get("ammo_torp", 8))
	var vls_tot: int = a_o + a_k + a_e2 + a_d

	_px_draw_text(_img_cic_radar, 222, 36, "SPD: %4.1f KM/H" % spd_kmh, white)
	_px_draw_text(_img_cic_radar, 222, 50, "HDG: %03d  %s" % [int(roundf(hdg_deg)), eot_lbl.left(5)], cyan)
	var ukc_col: Color = green if ukc_m >= 5.0 else (amber if ukc_m >= 2.2 else red)
	_px_draw_text(_img_cic_radar, 222, 64, "UKC: %4.1f M" % ukc_m, ukc_col)

	_px_line(_img_cic_radar, 220, 78, 370, 78, Color(0.14, 0.44, 0.62, 1.0))
	_px_draw_text(_img_cic_radar, 222, 86, "VLS 48: %02d/48" % vls_tot, green if vls_tot > 0 else red)
	_px_draw_bar(_img_cic_radar, 222, 100, 146, 9, float(a_o) / float(MAX_ONIKS), amber)
	_px_draw_text(_img_cic_radar, 222, 113, "ONIKS:%d/8 KAL:%d/8" % [a_o, a_k], amber)
	_px_draw_bar(_img_cic_radar, 222, 127, 146, 9, float(a_e2 + a_d) / float(MAX_9M96E2 + MAX_9M96D), cyan)
	_px_draw_text(_img_cic_radar, 222, 140, "E2:%02d/16 9M96D:%02d/16" % [a_e2, a_d], cyan)
	_px_draw_text(_img_cic_radar, 222, 156, "130MM:%02d  TORP:%d/8" % [a_130, a_torp], white)

	_px_line(_img_cic_radar, 220, 170, 370, 170, Color(0.14, 0.44, 0.62, 1.0))
	_px_draw_text(_img_cic_radar, 222, 178, "C4ISR: %d AIR %d SEA" % [air_cnt, sea_cnt], red if (air_cnt + sea_cnt) > 0 else green)
	_px_draw_text(_img_cic_radar, 222, 196, "POLIMENT 3.6 KM", cyan)
	_px_draw_text(_img_cic_radar, 222, 212, "CODAG M55R READY", green)

	_tex_cic_radar.update(_img_cic_radar)


func _init_sonar_canvas() -> void:
	_img_sonar.fill(Color(0.010, 0.032, 0.058, 1.0))
	_px_fill_rect(_img_sonar, 0, 0, SONAR_W - 1, 18, Color(0.02, 0.11, 0.18, 1.0))
	_px_draw_text(_img_sonar, 6, 6, "ZARYA-M SONAR  BATHYMETRY", Color(0.24, 0.96, 0.88, 1.0))
	_px_rect_outline(_img_sonar, 4, 20, 168, 154, Color(0.12, 0.48, 0.56, 1.0))
	_px_rect_outline(_img_sonar, 172, 20, 251, 154, Color(0.12, 0.48, 0.56, 1.0))
	# Pre-seed 62 ambient bathymetry/sea-clutter waterfall scanlines (y = 21..144) so Zarya-M immediately looks alive!
	for ri: int in range(62):
		var t_hist: float = float(ri) * 0.34
		var fade: float = lerpf(1.0, 0.68, float(ri) / 61.0)
		var b_reef: float = 0.27 + 0.018 * sin(t_hist * 0.45)
		var b_ship: float = 0.71 + 0.022 * cos(t_hist * 0.31)
		var y_row: int = 21 + ri * 2
		for px: int in range(5, 167):
			var u: float = float(px - 5) / 162.0
			var n: float = 0.5 + 0.5 * sin(float(px) * 1.7 + t_hist * 9.3) * cos(float(px) * 0.43 - t_hist * 4.1)
			var energy: float = 0.12 * n
			var du1: float = absf(u - b_reef)
			if du1 < 0.030:
				energy = maxf(energy, (1.0 - du1 / 0.030) * 0.42)
			var du2: float = absf(u - b_ship)
			if du2 < 0.026:
				energy = maxf(energy, (1.0 - du2 / 0.026) * 0.54)
			energy = clampf(energy * fade, 0.0, 1.0)
			var col := Color(
				energy * energy * 0.36,
				0.07 + energy * 0.84,
				0.13 + energy * 0.74,
				1.0
			)
			_img_sonar.set_pixel(px, y_row, col)
			_img_sonar.set_pixel(px, y_row + 1, col)


func _render_sonar_texture(telemetry: Dictionary) -> void:
	if _img_sonar == null or _tex_sonar == null:
		return

	var ship_pos: Vector3 = telemetry.get("world_pos", Vector3(433.0, 0.0, 65.0)) as Vector3
	var ship_xz := Vector2(ship_pos.x, ship_pos.z)
	var ship_yaw: float = float(telemetry.get("yaw", PI))
	var spd_kmh: float = float(telemetry.get("speed_kmh", float(telemetry.get("speed_mps", 0.0)) * GameState.MPS_TO_KMH))
	var depth_m: float = float(telemetry.get("water_depth_m", 17.8))
	var ukc_m: float = float(telemetry.get("ukc_m", 13.3))

	# 1. Scroll Passive/Active Hydroacoustic Waterfall DOWN by 2 px via pre-allocated scratch buffer (0 row smearing!)
	if _img_sonar_tmp != null:
		_img_sonar_tmp.blit_rect(_img_sonar, Rect2i(5, 21, 162, 130), Vector2i.ZERO)
		_img_sonar.blit_rect(_img_sonar_tmp, Rect2i(0, 0, 162, 130), Vector2i(5, 23))

	# Collect passive acoustic bearings from nearby C4ISR sea tracks + friendly ships (zero alloc!)
	_sonar_bearing_cnt = 0
	for i: int in range(_c4_track_cnt):
		if _c4_track_dom[i] == 0 and _sonar_bearing_cnt < _sonar_bearings.size():
			var d: Vector2 = _c4_track_xz[i] - ship_xz
			var dist: float = d.length()
			if dist < 4200.0:
				var ang: float = fposmod(atan2(d.x, -d.y), TAU)
				_sonar_bearings[_sonar_bearing_cnt] = ang / TAU
				_sonar_strengths[_sonar_bearing_cnt] = clampf(1.0 - dist / 4200.0, 0.30, 1.0)
				_sonar_bearing_cnt += 1
	for i: int in range(_c4_friendly_cnt):
		if _c4_friendly_dom[i] == 0 and _sonar_bearing_cnt < _sonar_bearings.size():
			var d: Vector2 = _c4_friendly_xz[i] - ship_xz
			var dist: float = d.length()
			if dist < 3800.0:
				var ang: float = fposmod(atan2(d.x, -d.y), TAU)
				_sonar_bearings[_sonar_bearing_cnt] = ang / TAU
				_sonar_strengths[_sonar_bearing_cnt] = clampf(0.72 - dist / 4500.0, 0.22, 0.72)
				_sonar_bearing_cnt += 1

	# Paint new top 2 scanlines (y = 21..22, x = 5..166)
	var self_noise: float = clampf(0.08 + spd_kmh * 0.0043, 0.08, 0.34)
	var ping_boost: float = _sonar_ping_flash * 0.65
	for px: int in range(5, 167):
		var u: float = float(px - 5) / 162.0
		var n: float = 0.5 + 0.5 * sin(float(px) * 1.7 + _anim_time * 9.3) * cos(float(px) * 0.43 - _anim_time * 4.1)
		var energy: float = self_noise * n + ping_boost * (0.45 + 0.55 * n)
		for bi: int in range(_sonar_bearing_cnt):
			var du: float = absf(u - _sonar_bearings[bi])
			du = minf(du, 1.0 - du)
			if du < 0.032:
				var peak: float = (1.0 - du / 0.032) * _sonar_strengths[bi]
				energy = maxf(energy, peak)
		energy = clampf(energy, 0.0, 1.0)
		var col := Color(
			energy * energy * 0.38 + ping_boost * 0.22,
			0.08 + energy * 0.88,
			0.14 + energy * 0.76,
			1.0
		)
		_img_sonar.set_pixel(px, 21, col)
		_img_sonar.set_pixel(px, 22, col)

	# 2. Right Panel: Live Seabed Depth & UKC Bathymetry Profile from OceanPhysics
	_px_fill_rect(_img_sonar, 173, 21, 250, 153, Color(0.012, 0.044, 0.078, 1.0))
	var fwd_xz := Vector2(-sin(ship_yaw), -cos(ship_yaw))
	var max_d: float = maxf(30.0, depth_m * 1.35)
	for si: int in range(6):
		var ahead_m: float = float(si) * 55.0
		var sample_d: float = depth_m
		if OceanPhysics != null and OceanPhysics.has_method("sample_seabed_depth"):
			sample_d = float(OceanPhysics.sample_seabed_depth(ship_xz.x + fwd_xz.x * ahead_m, ship_xz.y + fwd_xz.y * ahead_m))
		_bathy_samples[si] = sample_d
		if sample_d > max_d:
			max_d = sample_d

	# Water surface line (y = 54) & ship 4.5m keel draft line
	var surf_y: int = 54
	var bot_y: int = 134
	_px_line(_img_sonar, 175, surf_y, 248, surf_y, Color(0.24, 0.74, 0.96, 1.0))
	var keel_y: int = surf_y + clampi(int(roundf((4.5 / max_d) * float(bot_y - surf_y))), 3, 24)
	_px_fill_rect(_img_sonar, 176, surf_y + 1, 198, keel_y, Color(0.86, 0.68, 0.20, 1.0))

	# Plot 5 seabed contour segments across right panel
	var prev_sx: int = 176
	var prev_sy: int = surf_y + clampi(int(roundf((_bathy_samples[0] / max_d) * float(bot_y - surf_y))), 4, bot_y - surf_y)
	for si: int in range(1, 6):
		var sx: int = 176 + int(roundf(float(si) * (72.0 / 5.0)))
		var sy: int = surf_y + clampi(int(roundf((_bathy_samples[si] / max_d) * float(bot_y - surf_y))), 4, bot_y - surf_y)
		_px_line(_img_sonar, prev_sx, prev_sy, sx, sy, Color(0.20, 0.96, 0.68, 1.0))
		_px_line(_img_sonar, prev_sx, mini(prev_sy + 1, 152), sx, mini(sy + 1, 152), Color(0.10, 0.56, 0.44, 1.0))
		prev_sx = sx
		prev_sy = sy

	var cyan  := Color(0.28, 0.94, 1.0, 1.0)
	var green := Color(0.22, 1.0, 0.54, 1.0)
	var amber := Color(1.0, 0.78, 0.24, 1.0)
	var red   := Color(1.0, 0.30, 0.24, 1.0)
	_px_draw_text(_img_sonar, 176, 26, "DEP:%4.1fM" % depth_m, cyan)
	var ukc_col: Color = green if ukc_m >= 5.0 else (amber if ukc_m >= 2.2 else red)
	_px_draw_text(_img_sonar, 176, 38, "UKC:%4.1fM" % ukc_m, ukc_col)
	_px_draw_text(_img_sonar, 176, 141, "PING:ACT" if _sonar_ping_flash > 0.1 else "PASSIVE", amber if _sonar_ping_flash > 0.1 else green)

	_tex_sonar.update(_img_sonar)


# ==============================================================================
# 10. PIXEL RASTERIZER & SURFACETOOL GEOMETRY PRIMITIVES
# ==============================================================================

static func _px_fill_rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var ix0: int = clampi(mini(x0, x1), 0, w - 1)
	var ix1: int = clampi(maxi(x0, x1), 0, w - 1)
	var iy0: int = clampi(mini(y0, y1), 0, h - 1)
	var iy1: int = clampi(maxi(y0, y1), 0, h - 1)
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			img.set_pixel(x, y, col)


static func _px_rect_outline(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	_px_line(img, x0, y0, x1, y0, col)
	_px_line(img, x0, y1, x1, y1, col)
	_px_line(img, x0, y0, x0, y1, col)
	_px_line(img, x1, y0, x1, y1, col)


static func _px_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var steps: int = maxi(absi(x1 - x0), absi(y1 - y0))
	if steps <= 0:
		if x0 >= 0 and x0 < w and y0 >= 0 and y0 < h:
			img.set_pixel(x0, y0, col)
		return
	for i: int in range(steps + 1):
		var u: float = float(i) / float(steps)
		var px: int = int(roundf(lerpf(float(x0), float(x1), u)))
		var py: int = int(roundf(lerpf(float(y0), float(y1), u)))
		if px >= 0 and px < w and py >= 0 and py < h:
			img.set_pixel(px, py, col)


static func _px_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var segs: int = maxi(28, r * 6)
	for i: int in range(segs):
		var a: float = float(i) * TAU / float(segs)
		var px: int = cx + int(roundf(cos(a) * float(r)))
		var py: int = cy + int(roundf(sin(a) * float(r)))
		if px >= 0 and px < w and py >= 0 and py < h:
			img.set_pixel(px, py, col)


static func _px_disc(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var r2: int = r * r
	for dy: int in range(-r, r + 1):
		for dx: int in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				var px: int = cx + dx
				var py: int = cy + dy
				if px >= 0 and px < w and py >= 0 and py < h:
					img.set_pixel(px, py, col)


static func _px_draw_bar(img: Image, x: int, y: int, bw: int, bh: int, frac: float, col: Color) -> void:
	_px_fill_rect(img, x, y, x + bw, y + bh, Color(0.04, 0.12, 0.20, 1.0))
	var fill_w: int = int(roundf(clampf(frac, 0.0, 1.0) * float(bw - 2)))
	if fill_w > 0:
		_px_fill_rect(img, x + 1, y + 1, x + 1 + fill_w, y + bh - 1, col)


static func _px_draw_text(img: Image, x0: int, y0: int, txt: String, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var up: String = txt.to_upper()
	var cx: int = x0
	for i: int in range(up.length()):
		var ch: String = up.substr(i, 1)
		if FONT_5X7.has(ch):
			var rows: Array = FONT_5X7[ch] as Array
			for ry: int in range(rows.size()):
				var bits: int = int(rows[ry])
				var py: int = y0 + ry
				if py < 0 or py >= h:
					continue
				for rx: int in range(5):
					if (bits & (1 << (4 - rx))) != 0:
						var px: int = cx + rx
						if px >= 0 and px < w:
							img.set_pixel(px, py, col)
		cx += 6


static func _enforce_visual_layer_and_shadow(node: Node, layer_mask: int) -> void:
	if node == null:
		return
	if node is VisualInstance3D:
		var vi := node as VisualInstance3D
		vi.layers = layer_mask
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: Node in node.get_children():
		_enforce_visual_layer_and_shadow(c, layer_mask)


static func _add_door_frame(
	st_mach: SurfaceTool,
	st_emis: SurfaceTool,
	base_center: Vector3,
	door_w: float,
	door_h: float,
	along_z_bulkhead: bool,
	c_haz: Color
) -> void:
	var c_frame := Color(0.18, 0.22, 0.27)
	var c_green := Color(0.20, 0.96, 0.50)
	var hw: float = door_w * 0.5
	if along_z_bulkhead:
		_st_box(st_mach, base_center + Vector3(-hw - 0.05, door_h * 0.5, 0.0), Vector3(0.10, door_h, 0.22), c_frame)
		_st_box(st_mach, base_center + Vector3( hw + 0.05, door_h * 0.5, 0.0), Vector3(0.10, door_h, 0.22), c_frame)
		_st_box(st_mach, base_center + Vector3(0.0, door_h + 0.05, 0.0), Vector3(door_w + 0.20, 0.10, 0.22), c_frame)
		_st_box(st_mach, base_center + Vector3(0.0, 0.02, 0.0), Vector3(door_w, 0.04, 0.26), c_haz)
		_st_box(st_emis, base_center + Vector3(0.0, door_h + 0.14, 0.0), Vector3(0.56, 0.06, 0.24), c_green)
	else:
		_st_box(st_mach, base_center + Vector3(0.0, door_h * 0.5, -hw - 0.05), Vector3(0.22, door_h, 0.10), c_frame)
		_st_box(st_mach, base_center + Vector3(0.0, door_h * 0.5,  hw + 0.05), Vector3(0.22, door_h, 0.10), c_frame)
		_st_box(st_mach, base_center + Vector3(0.0, door_h + 0.05, 0.0), Vector3(0.22, 0.10, door_w + 0.20), c_frame)
		_st_box(st_mach, base_center + Vector3(0.0, 0.02, 0.0), Vector3(0.26, 0.04, door_w), c_haz)


static func _add_z_bulkhead_with_door(
	st_bulk: SurfaceTool,
	st_mach: SurfaceTool,
	st_emis: SurfaceTool,
	x0: float,
	x1: float,
	y0: float,
	y1: float,
	z_pos: float,
	dx0: float,
	dx1: float,
	door_h: float,
	c_wall: Color,
	c_haz: Color
) -> void:
	var h: float = y1 - y0
	var yc: float = (y0 + y1) * 0.5
	var lw: float = dx0 - x0
	if lw > 0.04:
		_st_box(st_bulk, Vector3(x0 + lw * 0.5, yc, z_pos), Vector3(lw, h, 0.16), c_wall)
	var rw: float = x1 - dx1
	if rw > 0.04:
		_st_box(st_bulk, Vector3(dx1 + rw * 0.5, yc, z_pos), Vector3(rw, h, 0.16), c_wall)
	var lintel_h: float = y1 - (y0 + door_h)
	if lintel_h > 0.04:
		_st_box(st_bulk, Vector3((dx0 + dx1) * 0.5, y0 + door_h + lintel_h * 0.5, z_pos), Vector3(dx1 - dx0 + 0.04, lintel_h, 0.16), c_wall)
	_add_door_frame(st_mach, st_emis, Vector3((dx0 + dx1) * 0.5, y0, z_pos), dx1 - dx0, door_h, true, c_haz)


static func _add_2tier_railing(
	st: SurfaceTool,
	p_start: Vector3,
	p_end: Vector3,
	height: float,
	spans: int,
	col: Color
) -> void:
	var h_mid: float = height * 0.52
	_st_beam(st, p_start + Vector3(0.0, height, 0.0), p_end + Vector3(0.0, height, 0.0), 0.048, 0.048, col)
	_st_beam(st, p_start + Vector3(0.0, h_mid, 0.0),  p_end + Vector3(0.0, h_mid, 0.0),  0.036, 0.036, col)
	for i: int in range(spans + 1):
		var u: float = float(i) / float(maxi(1, spans))
		var bp: Vector3 = p_start.lerp(p_end, u)
		_st_beam(st, bp, bp + Vector3(0.0, height, 0.0), 0.042, 0.042, col)


static func _add_stair_flight(
	st_grate: SurfaceTool,
	st_mach: SurfaceTool,
	x_center: float,
	width: float,
	z_start: float,
	y_start: float,
	z_end: float,
	y_end: float,
	num_treads: int,
	rail_left: bool,
	rail_right: bool,
	c_tread: Color,
	c_stringer: Color,
	c_rail: Color
) -> void:
	var half_w: float = width * 0.5
	var n_steps: int = maxi(2, num_treads)
	var span_z: float = absf(z_end - z_start)
	var tread_d: float = clampf((span_z / float(n_steps)) * 1.10, 0.20, 0.36)
	# Twin steel stringers
	for sx_off: float in [-half_w + 0.03, half_w - 0.03]:
		_st_beam(
			st_mach,
			Vector3(x_center + sx_off, y_start - 0.11, z_start),
			Vector3(x_center + sx_off, y_end - 0.11, z_end),
			0.058, 0.20, c_stringer
		)
	# Individual non-slip grating treads
	for i: int in range(n_steps):
		var u: float = (float(i) + 0.5) / float(n_steps)
		var tz: float = lerpf(z_start, z_end, u)
		var ty: float = lerpf(y_start, y_end, u)
		_st_box(st_grate, Vector3(x_center, ty - 0.025, tz), Vector3(width - 0.08, 0.05, tread_d), c_tread)
	var r_spans: int = clampi(int(ceilf(span_z / 1.25)), 2, 5)
	if rail_left:
		_add_2tier_railing(st_mach, Vector3(x_center - half_w, y_start, z_start), Vector3(x_center - half_w, y_end, z_end), 1.00, r_spans, c_rail)
	if rail_right:
		_add_2tier_railing(st_mach, Vector3(x_center + half_w, y_start, z_start), Vector3(x_center + half_w, y_end, z_end), 1.00, r_spans, c_rail)


static func _st_tri_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, hint: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	var flip: bool = n.dot(hint) < 0.0
	var nrm: Vector3 = (-n if flip else n).normalized()
	st.set_color(col); st.set_normal(nrm); st.add_vertex(a)
	if flip:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(c)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(b)
	else:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(b)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(c)


static func _st_quad_outward(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, hint: Vector3) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = (p3 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-10:
		return
	var flip: bool = n.dot(hint) < 0.0
	var nrm: Vector3 = (-n if flip else n).normalized()
	if flip:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p3)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p1)
	else:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p1)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p3)


static func _st_uv_quad(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2
) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 1e-6:
		n = Vector3.UP
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_box_xf(st, Transform3D(Basis.from_euler(rot_euler), center), Vector3.ZERO, size, col)


static func _st_box_xf(st: SurfaceTool, xf: Transform3D, local_center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var use_xf: Transform3D = xf
	if rot_euler != Vector3.ZERO:
		use_xf = Transform3D(xf.basis * Basis.from_euler(rot_euler), xf * local_center)
		local_center = Vector3.ZERO
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var v: Array[Vector3] = [
		use_xf * (local_center + Vector3(-hx, -hy,  hz)),
		use_xf * (local_center + Vector3(-hx,  hy,  hz)),
		use_xf * (local_center + Vector3( hx,  hy,  hz)),
		use_xf * (local_center + Vector3( hx, -hy,  hz)),
		use_xf * (local_center + Vector3(-hx, -hy, -hz)),
		use_xf * (local_center + Vector3(-hx,  hy, -hz)),
		use_xf * (local_center + Vector3( hx,  hy, -hz)),
		use_xf * (local_center + Vector3( hx, -hy, -hz)),
	]
	_st_quad_outward(st, v[0], v[1], v[2], v[3], col, use_xf.basis * Vector3.BACK)
	_st_quad_outward(st, v[7], v[6], v[5], v[4], col, use_xf.basis * Vector3.FORWARD)
	_st_quad_outward(st, v[3], v[2], v[6], v[7], col, use_xf.basis * Vector3.RIGHT)
	_st_quad_outward(st, v[4], v[5], v[1], v[0], col, use_xf.basis * Vector3.LEFT)
	_st_quad_outward(st, v[1], v[5], v[6], v[2], col, use_xf.basis * Vector3.UP)
	_st_quad_outward(st, v[4], v[0], v[3], v[7], col, use_xf.basis * Vector3.DOWN)


static func _st_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := Basis.from_euler(rot_euler)
	var y0: float = -height * 0.5
	var y1: float =  height * 0.5
	var c_bot: Vector3 = center + b * Vector3(0.0, y0, 0.0)
	var c_top: Vector3 = center + b * Vector3(0.0, y1, 0.0)
	var n_bot: Vector3 = (b * Vector3.DOWN).normalized()
	var n_top: Vector3 = (b * Vector3.UP).normalized()
	for s: int in range(segs):
		var a0: float = (float(s) / float(segs)) * TAU
		var a1: float = (float(s + 1) / float(segs)) * TAU
		var am: float = (a0 + a1) * 0.5
		var p_b0: Vector3 = center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1: Vector3 = center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0: Vector3 = center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1: Vector3 = center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		var side_hint: Vector3 = b * Vector3(cos(am), 0.0, sin(am))
		_st_quad_outward(st, p_b0, p_t0, p_t1, p_b1, col, side_hint)
		if r_top > 0.001:
			_st_tri_outward(st, c_top, p_t0, p_t1, col, n_top)
		if r_bot > 0.001:
			_st_tri_outward(st, c_bot, p_b1, p_b0, col, n_bot)


static func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var seg: Vector3 = b - a
	var seg_len: float = seg.length()
	if seg_len < 0.004:
		return
	var mid: Vector3 = (a + b) * 0.5
	var yaw_s: float = atan2(seg.x, seg.z)
	var pit_s: float = -atan2(seg.y, Vector2(seg.x, seg.z).length())
	_st_box(st, mid, Vector3(w, h, seg_len), col, Vector3(pit_s, yaw_s, 0.0))
