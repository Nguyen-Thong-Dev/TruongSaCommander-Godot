extends Node3D
class_name AirTerminalInterior

## Dual-Use Air Terminal Interior ("Nhà Ga Hàng Không Trường Sa" — building_id: "air_terminal")
## V6.2.1 Wave 2 (22.0m x 14.0m x 4.6m, Metal iOS 60 FPS, ZERO LightmapGI, ZERO SubViewport, ZERO Emojis):
## - Standard InteriorManager isolation (Y = -180m stage -> 0 outdoor Draw Calls)
## - Bright modern Vietnamese coastal island airport terminal:
##   * Polished coastal granite floor tiles with recessed naval-blue concourse walkways
##   * Slatted warm timber & brushed aluminum acoustic ceiling with emissive LED troughs (0 extra lights)
##   * Panoramic North curtain wall (Z = -6.95) with live time-of-day sky shader + CPU apron/runway/aircraft silhouette overlay (0 SubViewport)
##   * Live CPU-rasterized FIDS Electronic Flight Schedule Board (512x256 RGBA8 @ 2 Hz, 0 SubViewport, zero-alloc in _process)
##     connected live to AirfieldATCController (CASA-212, VN-8618 09:30/15:30, EC-225, UAV-01 + ready for C-295M)
##   * Dual symmetrical Check-In Counters ("QUẦY DÂN SỰ" & "QUẦY QUÂN SỰ / CHỈ HUY") with procedural Vietnamese signage
##   * West Wing Baggage X-Ray Scanner Tunnel & Supply Parcel Conveyor Belt with strapped mainland/military cargo crates
##   * East Wing Medical & Relief Supply Reception Area ("TIẾP NHẬN CỨU TRỢ & MEDEVAC") with gurney, oxygen & relief crates
##   * 4 stainless-steel & naval-blue passenger waiting bench rows + 4 NPC ActivitySlots + 3 [E] Interactables
## - Max 3 dynamic lights: 2 unshadowed fill OmniLight3D + 1 soft-shadow SpotLight3D over central check-in/FIDS zone
## - Full resource cleanup in _exit_tree() -> 0 ObjectDB leaks

const ROOM_W: float = 22.0
const ROOM_D: float = 14.0
const ROOM_H: float = 4.60

const SPAWN_POS := Vector3(0.0, 0.08, 4.85)

const FIDS_W: int = 512
const FIDS_H: int = 256
const FIDS_UPDATE_INTERVAL: float = 0.50 # 2 Hz live refresh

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
	"#": [0x0A, 0x0A, 0x1F, 0x0A, 0x1F, 0x0A, 0x0A],
	"'": [0x04, 0x04, 0x00, 0x00, 0x00, 0x00, 0x00],
	"\"": [0x0A, 0x0A, 0x00, 0x00, 0x00, 0x00, 0x00],
	">": [0x10, 0x08, 0x04, 0x02, 0x04, 0x08, 0x10],
	"<": [0x02, 0x04, 0x08, 0x10, 0x08, 0x04, 0x02],
}

var _building_id: String = "air_terminal"
var _building_name: String = "Nhà Ga Hàng Không Trường Sa"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _atc_ref: Node = null
var _life_events: Node = null
var _c295_ref: Node = null
var _last_medevac_prompt_key: int = -1

# Owned materials & textures (explicitly released in _exit_tree -> 0 ObjectDB leaks!)
var _owned_materials: Array[Material] = []
var _owned_textures: Array[Texture2D] = []

var _m_floor_granite: StandardMaterial3D = null
var _m_floor_inlay: StandardMaterial3D = null
var _m_floor_trim: StandardMaterial3D = null
var _m_wall_white: StandardMaterial3D = null
var _m_wall_accent: StandardMaterial3D = null
var _m_ceiling_white: StandardMaterial3D = null
var _m_wood_slat: StandardMaterial3D = null
var _m_aluminum: StandardMaterial3D = null
var _m_navy_metal: StandardMaterial3D = null
var _m_civ_blue: StandardMaterial3D = null
var _m_counter_top: StandardMaterial3D = null
var _m_bench_pad: StandardMaterial3D = null
var _m_dark_metal: StandardMaterial3D = null
var _m_rubber_belt: StandardMaterial3D = null
var _m_vinyl_curtain: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_glass_frost: StandardMaterial3D = null
var _m_crate_mil: StandardMaterial3D = null
var _m_parcel_box: StandardMaterial3D = null
var _m_strap_yellow: StandardMaterial3D = null
var _m_med_white: StandardMaterial3D = null
var _m_med_red: StandardMaterial3D = null
var _m_med_orange: StandardMaterial3D = null
var _m_oxy_teal: StandardMaterial3D = null
var _m_gold_trim: StandardMaterial3D = null
var _m_led_ceiling: StandardMaterial3D = null
var _m_screen_glow: StandardMaterial3D = null
var _m_xray_led: StandardMaterial3D = null
var _m_medevac_led: StandardMaterial3D = null

# Live CPU-rasterized FIDS Board buffers (512x256 RGBA8, 0 mipmaps, 0 SubViewport)
var _fids_bg: Image = null
var _fids_img: Image = null
var _fids_tex: ImageTexture = null
var _fids_mat: StandardMaterial3D = null

# Procedural apron/runway/aircraft silhouette backdrop overlay (0 SubViewport)
var _apron_tex: ImageTexture = null
var _apron_mat: StandardMaterial3D = null

var _fids_accum: float = 0.0
var _pulse_tick: int = 0
var _supply_queued_count: int = 0
var _supply_rewarded_this_visit: bool = false
var _medevac_armed: bool = false
var _medevac_rewarded_this_visit: bool = false


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_life_events = get_node_or_null("/root/IslandLifeEvents")
	_resolve_atc_ref()

	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell_and_ceiling()
	_build_north_panoramic_window_wall()
	_build_spawn_and_south_entrance()
	_build_live_fids_board()
	_build_checkin_counters()
	_build_west_baggage_xray_and_conveyor()
	_build_east_medevac_and_relief_wing()
	_build_waiting_lounge_and_decor()
	_register_terminal_slots_and_interactables()
	_update_medevac_prompt(true)

	_render_fids_live()
	_sync_apron_backdrop_tint()
	WorldBuilderUtils.batch_static_meshes(self, 0.0)


func _exit_tree() -> void:
	if _fids_mat != null:
		_fids_mat.albedo_texture = null
	if _apron_mat != null:
		_apron_mat.albedo_texture = null
	for mat in _owned_materials:
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_owned_materials.clear()
	_owned_textures.clear()

	_fids_bg = null
	_fids_img = null
	_fids_tex = null
	_fids_mat = null
	_apron_tex = null
	_apron_mat = null

	_m_floor_granite = null
	_m_floor_inlay = null
	_m_floor_trim = null
	_m_wall_white = null
	_m_wall_accent = null
	_m_ceiling_white = null
	_m_wood_slat = null
	_m_aluminum = null
	_m_navy_metal = null
	_m_civ_blue = null
	_m_counter_top = null
	_m_bench_pad = null
	_m_dark_metal = null
	_m_rubber_belt = null
	_m_vinyl_curtain = null
	_m_glass_clear = null
	_m_glass_frost = null
	_m_crate_mil = null
	_m_parcel_box = null
	_m_strap_yellow = null
	_m_med_white = null
	_m_med_red = null
	_m_med_orange = null
	_m_oxy_teal = null
	_m_gold_trim = null
	_m_led_ceiling = null
	_m_screen_glow = null
	_m_xray_led = null
	_m_medevac_led = null

	_game_state = null
	_atc_ref = null
	_life_events = null
	_c295_ref = null
	_spawn_point = null
	_activity_slots.clear()
	_interactables.clear()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.08)
	_fids_accum += dt
	if _fids_accum < FIDS_UPDATE_INTERVAL:
		return
	_fids_accum = 0.0
	_pulse_tick += 1

	if _atc_ref == null or not is_instance_valid(_atc_ref) or _c295_ref == null or not is_instance_valid(_c295_ref):
		_resolve_atc_ref()

	_update_medevac_prompt(false)
	_render_fids_live()
	_sync_apron_backdrop_tint()

	# Subtle emissive status indicators (0 dynamic lights, 0 allocations)
	if _m_xray_led != null:
		_m_xray_led.emission_energy_multiplier = 2.3 if (_pulse_tick % 2) == 0 else 1.25
	if _m_medevac_led != null:
		var med_live := _medevac_armed or _is_medevac_live_state()
		_m_medevac_led.emission_energy_multiplier = (3.0 if (_pulse_tick % 2) == 0 else 1.1) if med_live else 1.45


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
				"toast": "Trở ra sảnh trước Nhà Ga Hàng Không Trường Sa.",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"terminal_dispatch_supply":
			return _handle_dispatch_supply_interact()
		"terminal_medevac_desk", "confirm_medevac_transfer", "medevac_air_transfer":
			return _handle_medevac_desk_interact()
		_:
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _handle_dispatch_supply_interact() -> Dictionary:
	_resolve_atc_ref()
	_supply_queued_count += 1
	var mode_short := _get_atc_mode_short()
	var rwy_status := _get_atc_rwy_status()
	var w_dir := _get_atc_wind_dir()
	var w_kmh := _get_atc_wind_kmh()
	var qnh := _get_atc_qnh()
	var hold_red := _get_atc_hold_short_red()

	# Read live fleet snapshot via public AirfieldATCController.get_fids_entries()
	var active_count := 0
	var fleet_total := 0
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_fids_entries"):
		var entries_v: Variant = _atc_ref.call("get_fids_entries")
		if entries_v is Array:
			var entries := entries_v as Array
			fleet_total = entries.size()
			for item in entries:
				if item is Dictionary and bool((item as Dictionary).get("active", false)):
					active_count += 1

	var bonus_tag := ""
	if not _supply_rewarded_this_visit and _game_state != null:
		_supply_rewarded_this_visit = true
		if _game_state.has_method("add_prestige"):
			_game_state.call("add_prestige", 2.0)
		if _game_state.has_method("add_morale"):
			_game_state.call("add_morale", 2.0)
		bonus_tag = " (+2 Uy tín · +2 Quân Dân)"

	# Live dispatch of C-295M 8901 transport supply flight from Stand 1!
	var storm_f_sup := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var storm_hold_sup := (mode_short == "HOÃN BÃO" or storm_f_sup > 0.60)
	var c295_dispatched := false
	var c295_found := false
	var c295_phase := ""
	var tree := get_tree()
	if tree != null:
		var c295_node := tree.get_first_node_in_group("c295_transport")
		if c295_node != null and is_instance_valid(c295_node) and c295_node.has_method("dispatch_supply_flight"):
			c295_found = true
			if not storm_hold_sup:
				c295_dispatched = bool(c295_node.call("dispatch_supply_flight", false, false))
			if c295_node.has_method("get_flight_phase"):
				c295_phase = str(c295_node.call("get_flight_phase"))

	var toast := ""
	if storm_hold_sup:
		toast = "[NHÀ GA HÀNG KHÔNG] Đã niêm phong kiện hàng tiếp tế & bưu phẩm đất liền (Lô #%d -> chờ vận tải C-295M 8901). Không phận đang HOÃN BÃO (gió %03d°/%02d km/h, QNH %d hPa) -> giữ kho an toàn chờ mở ĐB 09/27!%s" % [
			_supply_queued_count, w_dir, w_kmh, qnh, bonus_tag
		]
	elif c295_dispatched:
		toast = "[NHÀ GA HÀNG KHÔNG] Đã phát lệnh xuất kích Vận tải C-295M 8901 từ Stand 1 (Lô #%d)! Đang đóng cửa khoang hàng & lăn ra ĐB 09/27 (Gió %03d°/%02d km/h · QNH %d hPa).%s" % [
			_supply_queued_count, w_dir, w_kmh, qnh, bonus_tag
		]
	elif c295_found and not c295_phase.is_empty():
		toast = "[NHÀ GA HÀNG KHÔNG] Đã xếp Lô #%d vào danh sách tiếp tế! C-295M 8901 hiện đang thực hiện nhiệm vụ (%s) · ĐB 09/27: %s.%s" % [
			_supply_queued_count, c295_phase, rwy_status, bonus_tag
		]
	elif mode_short == "PHONG TỎA QS":
		toast = "[NHÀ GA HÀNG KHÔNG] Đã đưa yêu cầu tiếp tế & bưu phẩm đất liền (Lô #%d) vào hàng đợi ưu tiên vận tải quân sự C-295M / VN-8618 (ĐB 09/27: %s | %d/%d tàu bay đang hoạt động).%s" % [
			_supply_queued_count, rwy_status, active_count, maxi(fleet_total, 6), bonus_tag
		]
	elif hold_red:
		toast = "[NHÀ GA HÀNG KHÔNG] Đã đăng ký chuyến bay tiếp tế & bưu phẩm đất liền (Lô #%d -> sẵn sàng đón C-295M & trực thăng VN-8618). ĐB 09/27 hiện %s, gió %03d°/%02d km/h -> xếp lượt ngay sau khi đường băng trống!%s" % [
			_supply_queued_count, rwy_status, w_dir, w_kmh, bonus_tag
		]
	else:
		toast = "[NHÀ GA HÀNG KHÔNG] Đã điều phối & xếp lượt chuyến bay tiếp tế, bưu phẩm đất liền (Lô #%d -> sẵn sàng cho C-295M & VN-8618)! ĐB 09/27: %s | Gió %03d°/%02d km/h · QNH %d hPa.%s" % [
			_supply_queued_count, rwy_status, w_dir, w_kmh, qnh, bonus_tag
		]

	_render_fids_live()
	return {
		"toast": toast,
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
		"c295_dispatched": c295_found,
	}


func _handle_medevac_desk_interact() -> Dictionary:
	_resolve_atc_ref()
	_medevac_armed = true
	var mode_short := _get_atc_mode_short()
	var rwy_status := _get_atc_rwy_status()
	var w_dir := _get_atc_wind_dir()
	var w_kmh := _get_atc_wind_kmh()
	var weather_vi := str(_game_state.call("get_weather_label_vi")) if (_game_state != null and _game_state.has_method("get_weather_label_vi")) else "Biển lặng"
	var storm_f := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var storm_hold := (mode_short == "HOÃN BÃO" or storm_f > 0.60)

	var toast := ""
	var dispatched_via_signal := false
	var medevac_confirmed := false
	var medevac_completed := false
	var medevac_stage := 2

	if _life_events != null and is_instance_valid(_life_events) and _life_events.has_method("confirm_medevac_transfer"):
		dispatched_via_signal = not _life_events.get_signal_connection_list("medevac_dispatch_requested").is_empty()
		var ev_res_v: Variant = _life_events.call("confirm_medevac_transfer", "air_terminal")
		if ev_res_v is Dictionary:
			var ev_res := ev_res_v as Dictionary
			toast = str(ev_res.get("toast", ""))
			medevac_confirmed = bool(ev_res.get("ok", true))
			medevac_completed = bool(ev_res.get("completed", false))
			medevac_stage = int(ev_res.get("stage", 2))

	# Fallback direct dispatch to C-295M 8901 if no signal listener connected yet or still parked at Stand 1
	var c295_found := false
	var c295_dispatched := dispatched_via_signal
	var c295_phase := ""
	if _c295_ref != null and is_instance_valid(_c295_ref):
		c295_found = true
		var c295_phase_id_v: Variant = _c295_ref.get("_phase")
		var c295_parked := (c295_phase_id_v is int and int(c295_phase_id_v) == 0)
		if (not dispatched_via_signal or c295_parked) and not storm_hold:
			if _c295_ref.has_method("dispatch_medevac_flight"):
				c295_dispatched = bool(_c295_ref.call("dispatch_medevac_flight", false)) or c295_dispatched
			elif _c295_ref.has_method("dispatch_supply_flight"):
				c295_dispatched = bool(_c295_ref.call("dispatch_supply_flight", true, false)) or c295_dispatched
		if _c295_ref.has_method("get_flight_phase"):
			c295_phase = str(_c295_ref.call("get_flight_phase"))

	if toast.is_empty():
		var bonus_tag := ""
		if not _medevac_rewarded_this_visit and _game_state != null:
			_medevac_rewarded_this_visit = true
			if _game_state.has_method("add_morale"):
				_game_state.call("add_morale", 2.0)
			bonus_tag = " (+2 Quân Dân)"
		toast = "[MEDEVAC ƯU TIÊN] Nhà Ga Hàng Không đã xác nhận chuyển tuyến cấp cứu đường không lên C-295M 8901! Thời tiết %s (gió %03d°/%02d km/h), ĐB 09/27: %s.%s" % [
			weather_vi, w_dir, w_kmh, rwy_status, bonus_tag
		]
	elif storm_hold:
		toast += " (ĐB 09/27 đang HOÃN BÃO %03d°/%02d km/h -> kíp bay C-295M trực cất cánh ngay khi tâm bão giảm)" % [w_dir, w_kmh]
	elif not c295_phase.is_empty():
		toast += " | C-295M 8901: %s." % c295_phase

	_update_medevac_prompt(true)
	_render_fids_live()
	return {
		"toast": toast,
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
		"c295_dispatched": c295_dispatched or c295_found,
		"medevac_confirmed": medevac_confirmed,
		"medevac_completed": medevac_completed,
		"medevac_stage": medevac_stage,
	}


func _is_medevac_waiting() -> bool:
	return _life_events != null and is_instance_valid(_life_events) and _life_events.has_method("has_active_medevac") and bool(_life_events.call("has_active_medevac"))


func _is_c295_medevac_active() -> bool:
	return _c295_ref != null and is_instance_valid(_c295_ref) and _c295_ref.has_method("is_medevac_mission") and bool(_c295_ref.call("is_medevac_mission"))


func _is_medevac_live_state() -> bool:
	return _is_medevac_waiting() or _is_c295_medevac_active()


func _update_medevac_prompt(force: bool = false) -> void:
	var stage_code := 0
	var done_once := false
	if _life_events != null and is_instance_valid(_life_events):
		if _life_events.has_method("get_medevac_stage"):
			stage_code = int(_life_events.call("get_medevac_stage"))
		if _life_events.has_method("is_air_medevac_completed"):
			done_once = bool(_life_events.call("is_air_medevac_completed"))
	var key := stage_code * 2 + (1 if done_once else 0)
	if not force and key == _last_medevac_prompt_key:
		return
	_last_medevac_prompt_key = key

	var next_prompt := "[E] Xác Nhận Chuyển Tuyến Cấp Cứu Đường Không MEDEVAC -> C-295M"
	if stage_code == 1:
		next_prompt = "[E] KHẨN: Xác Nhận Chuyển Tuyến MEDEVAC Lên C-295M 8901"
	elif done_once:
		next_prompt = "[E] Quầy MEDEVAC · Kích Hoạt Diễn Tập Cấp Cứu Đường Không C-295M"
	for item in _interactables:
		if str(item.get("id", "")) == "terminal_medevac_desk":
			item["prompt"] = next_prompt
			break


# ==============================================================================
# ATC & LIVE TELEMETRY HELPERS
# ==============================================================================
func _resolve_atc_ref() -> void:
	if _life_events == null or not is_instance_valid(_life_events):
		_life_events = get_node_or_null("/root/IslandLifeEvents")
	var tree := get_tree()
	if tree == null:
		return
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	if _c295_ref == null or not is_instance_valid(_c295_ref):
		_c295_ref = tree.get_first_node_in_group("c295_transport")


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


func _get_atc_hold_short_red() -> bool:
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_hold_short_red"):
		return bool(_atc_ref.call("get_hold_short_red"))
	return false


# ==============================================================================
# MATERIALS & LIGHTING (ZERO LightmapGI, <= 2 OmniLight3D, <= 1 SpotLight3D)
# ==============================================================================
func _track_mat(m: StandardMaterial3D) -> StandardMaterial3D:
	_owned_materials.append(m)
	return m


func _make_solid_mat(col: Color, rough: float = 0.65, metal: float = 0.0, spec: float = 0.22) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	return _track_mat(m)


func _init_materials() -> void:
	_m_floor_granite = _track_mat(InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.92, 0.94, 0.96), Vector3(0.42, 0.42, 0.42), 0.36, 0.28))
	_m_floor_inlay = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.20, 0.32, 0.46), Vector3(0.55, 0.55, 0.55), 0.26, 0.36))
	_m_floor_trim = _make_solid_mat(Color(0.76, 0.80, 0.84), 0.30, 0.55, 0.28)
	_m_wall_white = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.96, 0.98), Vector3(0.32, 0.32, 0.32), 0.16, 0.84))
	_m_wall_accent = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.86, 0.90, 0.94), Vector3(0.36, 0.36, 0.36), 0.18, 0.78))
	_m_ceiling_white = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.97, 0.98, 0.99), Vector3(0.28, 0.28, 0.28), 0.10, 0.90))
	_m_wood_slat = _track_mat(InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.76, 0.58, 0.38), Vector3(0.55, 0.55, 0.55), 0.42, 0.54))
	_m_aluminum = _make_solid_mat(Color(0.80, 0.84, 0.88), 0.28, 0.62, 0.28)
	_m_navy_metal = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.28, 0.48), Vector3(0.55, 0.55, 0.55), 0.28, 0.46, 0.22))
	_m_civ_blue = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.46, 0.72), Vector3(0.55, 0.55, 0.55), 0.24, 0.42, 0.16))
	_m_counter_top = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.97, 0.98), Vector3(0.45, 0.45, 0.45), 0.12, 0.24))
	_m_bench_pad = _track_mat(InteriorVisualUtils.make_fabric_mat(Color(0.13, 0.31, 0.54), 0.84))
	_m_dark_metal = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.14, 0.17, 0.22), Vector3(0.65, 0.65, 0.65), 0.26, 0.44, 0.28))
	_m_rubber_belt = _make_solid_mat(Color(0.12, 0.14, 0.16), 0.86, 0.0, 0.14)
	_m_vinyl_curtain = _make_solid_mat(Color(0.10, 0.12, 0.16), 0.52, 0.04, 0.20)
	_m_crate_mil = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.28, 0.38, 0.24), Vector3(0.80, 0.80, 0.80), 0.36, 0.68, 0.12))
	_m_parcel_box = _track_mat(InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.76, 0.59, 0.39), Vector3(0.85, 0.85, 0.85), 0.40, 0.84))
	_m_strap_yellow = _make_solid_mat(Color(0.94, 0.74, 0.14), 0.42, 0.0, 0.20)
	_m_med_white = _make_solid_mat(Color(0.96, 0.98, 0.99), 0.34, 0.04, 0.24)
	_m_med_red = _make_solid_mat(Color(0.84, 0.14, 0.16), 0.38, 0.04, 0.22)
	_m_med_orange = _track_mat(InteriorVisualUtils.make_fabric_mat(Color(0.94, 0.42, 0.12), 0.84))
	_m_oxy_teal = _make_solid_mat(Color(0.10, 0.56, 0.58), 0.28, 0.44, 0.26)
	_m_gold_trim = _make_solid_mat(Color(0.90, 0.72, 0.24), 0.30, 0.62, 0.28)

	_m_led_ceiling = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.99, 1.0), Color(0.96, 0.98, 1.0), 2.15))
	_m_screen_glow = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.12, 0.44, 0.66), Color(0.18, 0.72, 0.94), 1.45))
	_m_xray_led = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.76, 0.16), Color(1.0, 0.74, 0.12), 2.2))
	_m_medevac_led = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.22, 0.20), Color(1.0, 0.24, 0.22), 1.6))

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.76, 0.92, 0.98, 0.22)
	_m_glass_clear.roughness = 0.08
	_m_glass_clear.metallic = 0.10
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_glass_clear.cull_mode = BaseMaterial3D.CULL_DISABLED
	_track_mat(_m_glass_clear)

	_m_glass_frost = StandardMaterial3D.new()
	_m_glass_frost.albedo_color = Color(0.84, 0.93, 0.97, 0.42)
	_m_glass_frost.roughness = 0.26
	_m_glass_frost.metallic = 0.06
	_m_glass_frost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_glass_frost.cull_mode = BaseMaterial3D.CULL_DISABLED
	_track_mat(_m_glass_frost)


func _setup_lighting_and_environment() -> void:
	# Bright modern Vietnamese coastal terminal daylight atmosphere (ZERO LightmapGI, Metal 60 FPS!)
	var env_node := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.74, 0.86, 0.94),
		Color(0.95, 0.97, 1.0),
		0.46,
		0.22,
		0.04
	)
	if env_node != null and env_node.environment != null:
		env_node.environment.ambient_light_energy = 0.58
		env_node.environment.ambient_light_color = Color(0.95, 0.97, 1.0)

	# Dynamic Light 1/2 (OmniLight3D #1, unshadowed): West-Center Coastal Daylight Fill
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(-4.4, ROOM_H - 0.52, 0.25),
		Color(0.98, 0.99, 1.0),
		1.35,
		22.5,
		1.02
	)
	# Dynamic Light 2/2 (OmniLight3D #2, unshadowed): East-Center Coastal Daylight Fill
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(4.4, ROOM_H - 0.52, 0.25),
		Color(0.98, 0.99, 1.0),
		1.35,
		22.5,
		1.02
	)
	# Dynamic Light 3 (SpotLight3D #1, soft shadow): Focused accent over Central Check-In & FIDS zone
	InteriorVisualUtils.add_shadow_spot_light(
		self,
		Vector3(0.0, ROOM_H - 0.24, -1.55),
		Vector3(0.0, 0.95, -4.05),
		Color(1.0, 0.97, 0.90),
		2.15,
		13.5,
		68.0,
		2.0
	)


# ==============================================================================
# 1. ROOM SHELL, GRANITE FLOOR & SLATTED WOOD-ALUMINUM ACOUSTIC CEILING
# ==============================================================================
func _build_room_shell_and_ceiling() -> void:
	var shell := Node3D.new()
	shell.name = "TerminalShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 11.0
	var hd := ROOM_D * 0.5 # 7.0
	var wt := 0.40

	# Sealed Polished Granite Floor (top strictly at Y = 0.0, cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_granite, true, false, "Floor")

	# Modern Naval-Blue Granite Inlay Boulevard & Cross-Concourse Guides (Y = 0.005, non-colliding)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.005, 1.40), Vector3(2.80, 0.010, 10.60), _m_floor_inlay, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-1.46, 0.006, 1.40), Vector3(0.08, 0.010, 10.60), _m_floor_trim, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.46, 0.006, 1.40), Vector3(0.08, 0.010, 10.60), _m_floor_trim, false, false)
	# Transverse check-in concourse guide strip
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.005, -2.10), Vector3(17.60, 0.010, 0.90), _m_floor_inlay, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.006, -1.62), Vector3(17.60, 0.010, 0.06), _m_floor_trim, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.006, -2.58), Vector3(17.60, 0.010, 0.06), _m_floor_trim, false, false)

	# Sealed Ceiling Slab (Y = 4.60)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling_white, true, false, "Ceiling")

	# Slatted Wood-Aluminum Acoustic Ceiling (coastal airport signature aesthetic, 0 extra lights!)
	for bx: float in [-9.6, -6.4, -3.2, 0.0, 3.2, 6.4, 9.6]:
		InteriorVisualUtils.add_box(shell, Vector3(bx, ROOM_H - 0.14, 0.0), Vector3(0.18, 0.24, ROOM_D - 0.2), _m_aluminum, false, false)
	for sz: float in [-5.8, -4.6, -3.4, -2.2, -1.0, 0.2, 1.4, 2.6, 3.8, 5.0, 6.1]:
		InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.09, sz), Vector3(ROOM_W - 0.4, 0.12, 0.16), _m_wood_slat, false, false)

	# Emissive Recessed Linear LED Ceiling Light Troughs (0 dynamic lights!)
	for lx: float in [-8.0, -4.8, -1.6, 1.6, 4.8, 8.0]:
		InteriorVisualUtils.add_box(shell, Vector3(lx, ROOM_H - 0.04, 0.20), Vector3(0.44, 0.05, 11.40), _m_aluminum, false, false)
		InteriorVisualUtils.add_box(shell, Vector3(lx, ROOM_H - 0.06, 0.20), Vector3(0.32, 0.03, 11.20), _m_led_ceiling, false, false)

	# Solid Perimeter Walls (North wall acts as outer solid collider behind panoramic glass curtain wall!)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_white, true, false, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_white, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_white, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_white, true, true, "WallEast")

	# Architectural Dado / Baseboard Trim & Aluminum Structural Columns along East/West/South Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.48,  hd - 0.03), Vector3(ROOM_W, 0.96, 0.06), _m_wall_accent, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.03, 0.52, 0.0), Vector3(0.06, 1.04, ROOM_D), _m_wall_accent, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.03, 0.52, 0.0), Vector3(0.06, 1.04, ROOM_D), _m_wall_accent, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.05, 1.06, 0.0), Vector3(0.06, 0.08, ROOM_D), _m_navy_metal, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.05, 1.06, 0.0), Vector3(0.06, 0.08, ROOM_D), _m_navy_metal, false, false)

	for sx: float in [-hw + 0.20, hw - 0.20]:
		for pz: float in [-6.70, -3.40, 0.0, 3.40, 6.70]:
			InteriorVisualUtils.add_box(shell, Vector3(sx, ROOM_H * 0.5, pz), Vector3(0.32, ROOM_H, 0.32), _m_aluminum, false, false)
	# Warm timber acoustic slat panels flanking South wall sides
	for wx: float in [-7.6, 7.6]:
		for si in range(7):
			var slat_x := wx - 1.50 + float(si) * 0.50
			InteriorVisualUtils.add_box(shell, Vector3(slat_x, 2.55, hd - 0.06), Vector3(0.14, 3.10, 0.08), _m_wood_slat, false, false)


# ==============================================================================
# 2. PANORAMIC NORTH WINDOW WALL (LIVE SKY + PROCEDURAL APRON/AIRCRAFT BACKDROP)
#    ZERO SubViewport!
# ==============================================================================
func _build_north_panoramic_window_wall() -> void:
	var nwall := Node3D.new()
	nwall.name = "NorthPanoramicWindowWall"
	add_child(nwall)

	var hd := ROOM_D * 0.5 # 7.0
	var win_w := 20.80
	var win_h := 2.90
	var sill_h := 0.92
	var win_cy := sill_h + win_h * 0.5 # 2.37

	# Granite lower apron sill wall & upper aluminum fascia header
	InteriorVisualUtils.add_box(nwall, Vector3(0.0, sill_h * 0.5, -hd + 0.09), Vector3(ROOM_W, sill_h, 0.18), _m_wall_accent, false, false)
	InteriorVisualUtils.add_box(nwall, Vector3(0.0, sill_h + 0.03, -hd + 0.14), Vector3(ROOM_W, 0.06, 0.28), _m_aluminum, false, false)
	InteriorVisualUtils.add_box(nwall, Vector3(0.0, ROOM_H - 0.39, -hd + 0.10), Vector3(ROOM_W, 0.78, 0.20), _m_navy_metal, false, false)
	InteriorVisualUtils.add_box(nwall, Vector3(0.0, sill_h + win_h + 0.03, -hd + 0.15), Vector3(ROOM_W, 0.07, 0.26), _m_aluminum, false, false)

	# Layer A: Live time-of-day/weather sunlit coastal sky & ocean shader backdrop (no_batch!)
	var sky_qm := QuadMesh.new()
	sky_qm.size = Vector2(win_w, win_h)
	sky_qm.material = InteriorVisualUtils.get_scenic_window_mat(2)
	var sky_mi := MeshInstance3D.new()
	sky_mi.name = "NorthPanoramicSkyBackdrop"
	sky_mi.mesh = sky_qm
	sky_mi.position = Vector3(0.0, win_cy, -hd + 0.05)
	sky_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky_mi.set_meta("no_batch", true)
	nwall.add_child(sky_mi)

	# Layer B: Pure CPU procedural Apron / Runway 09/27 / ATC Tower / Parked Aircraft silhouette overlay (0 SubViewport!)
	_apron_tex = _build_apron_backdrop_texture()
	_owned_textures.append(_apron_tex)
	_apron_mat = StandardMaterial3D.new()
	_apron_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_apron_mat.albedo_color = Color.WHITE
	_apron_mat.albedo_texture = _apron_tex
	_apron_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_apron_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_track_mat(_apron_mat)

	var apron_qm := QuadMesh.new()
	apron_qm.size = Vector2(win_w, win_h)
	apron_qm.material = _apron_mat
	var apron_mi := MeshInstance3D.new()
	apron_mi.name = "NorthApronSilhouetteBackdrop"
	apron_mi.mesh = apron_qm
	apron_mi.position = Vector3(0.0, win_cy, -hd + 0.085)
	apron_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	apron_mi.set_meta("no_batch", true)
	nwall.add_child(apron_mi)

	# Crisp aluminum curtain-wall vertical mullions & upper horizontal transom
	for mx: float in [-10.4, -7.8, -5.2, -2.6, 0.0, 2.6, 5.2, 7.8, 10.4]:
		InteriorVisualUtils.add_box(nwall, Vector3(mx, win_cy, -hd + 0.14), Vector3(0.11, win_h, 0.14), _m_aluminum, false, false)
	InteriorVisualUtils.add_box(nwall, Vector3(0.0, sill_h + win_h * 0.72, -hd + 0.14), Vector3(win_w, 0.08, 0.12), _m_aluminum, false, false)

	# 3 Soft Daytime Sunbeam Shafts streaming from panoramic North glass onto granite concourse (auto-fade at night/storm!)
	for sbx: float in [-6.4, 0.0, 6.4]:
		var beam_mesh := PlaneMesh.new()
		beam_mesh.size = Vector2(4.40, 3.20)
		beam_mesh.material = InteriorVisualUtils.get_sunbeam_mat()
		var beam_mi := MeshInstance3D.new()
		beam_mi.name = "PanoramicSunbeam"
		beam_mi.mesh = beam_mesh
		beam_mi.position = Vector3(sbx, 1.85, -hd + 1.38)
		beam_mi.rotation.x = 0.54
		beam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam_mi.set_meta("no_batch", true)
		nwall.add_child(beam_mi)


func _build_apron_backdrop_texture() -> ImageTexture:
	var w := 1024
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Distant coastal reef embankment & dark-slate tarmac apron (bottom 38% of glass)
	var c_tarmac := Color(0.13, 0.16, 0.21, 0.96)
	var c_tarmac_far := Color(0.17, 0.22, 0.28, 0.95)
	var c_rwy := Color(0.09, 0.11, 0.15, 0.98)
	var c_seawall := Color(0.56, 0.60, 0.62, 0.94)
	var c_stripe_w := Color(0.92, 0.94, 0.96, 0.95)
	var c_taxi_y := Color(0.95, 0.78, 0.18, 0.95)
	var c_sil := Color(0.11, 0.15, 0.22, 0.98)
	var c_sil_hi := Color(0.72, 0.78, 0.86, 0.96)
	var c_cab_glass := Color(0.32, 0.62, 0.78, 0.92)
	var c_red := Color(0.96, 0.24, 0.20, 0.98)
	var c_green := Color(0.24, 0.94, 0.52, 0.95)
	var c_palm := Color(0.10, 0.24, 0.16, 0.92)

	# Seawall / coastal treeline strip at horizon (y = 152..162)
	img.fill_rect(Rect2i(0, 156, w, 6), c_seawall)
	# Distant low tropical foliage clusters along West & East island perimeter
	for px in [32, 68, 102, 248, 286, 610, 650, 945, 982]:
		_draw_filled_circle(img, px, 154, 10, c_palm)
		_draw_filled_circle(img, px + 12, 156, 8, c_palm)

	# Far runway 09/27 strip (y = 162..194)
	img.fill_rect(Rect2i(0, 162, w, 32), c_rwy)
	img.fill_rect(Rect2i(0, 164, w, 2), c_stripe_w)
	img.fill_rect(Rect2i(0, 191, w, 2), c_stripe_w)
	for dx in range(18, w - 24, 42):
		img.fill_rect(Rect2i(dx, 177, 24, 3), c_stripe_w)
	# Subtle runway edge lights
	for lx in range(24, w - 12, 64):
		img.fill_rect(Rect2i(lx, 162, 4, 3), c_green)
		img.fill_rect(Rect2i(lx, 191, 4, 3), c_stripe_w)

	# Foreground Heavy East Apron concrete & tarmac (y = 194..256)
	img.fill_rect(Rect2i(0, 194, w, 22), c_tarmac_far)
	img.fill_rect(Rect2i(0, 216, w, 40), c_tarmac)
	# Yellow taxiway lead-in guidelines & stand divider stripes
	img.fill_rect(Rect2i(0, 206, w, 3), c_taxi_y)
	for sx in [310, 560, 725, 910]:
		img.fill_rect(Rect2i(sx, 208, 3, 46), c_taxi_y)

	# 1. Left Horizon: 4-Story Truong Sa ATC Tower Silhouette (x = 148..204, y = 76..162)
	img.fill_rect(Rect2i(162, 106, 28, 56), c_sil)
	img.fill_rect(Rect2i(165, 110, 22, 48), Color(0.28, 0.34, 0.42, 0.96))
	# Cantilevered Floor 4 glass cab & roof overhang
	img.fill_rect(Rect2i(152, 92, 48, 14), c_cab_glass)
	img.fill_rect(Rect2i(150, 88, 52, 5), c_sil)
	img.fill_rect(Rect2i(156, 104, 40, 4), c_sil)
	# Rotating ASR radar dish & twin red obstruction beacons
	img.fill_rect(Rect2i(174, 78, 4, 10), c_sil)
	img.fill_rect(Rect2i(164, 75, 24, 4), c_sil_hi)
	img.fill_rect(Rect2i(152, 84, 4, 4), c_red)
	img.fill_rect(Rect2i(196, 84, 4, 4), c_red)

	# 2. Center-Left Apron: Twin-Turboprop Transport Aircraft Silhouette (C-295M / CASA-212, x = 350..520, y = 132..210)
	# Fuselage
	img.fill_rect(Rect2i(372, 174, 126, 16), c_sil_hi)
	img.fill_rect(Rect2i(356, 178, 18, 11), c_sil_hi) # Nose cone
	img.fill_rect(Rect2i(364, 176, 14, 5), c_sil) # Cockpit windshield
	img.fill_rect(Rect2i(372, 184, 126, 6), c_sil) # Lower naval belly band
	# High wing & twin engine nacelles
	img.fill_rect(Rect2i(392, 168, 76, 7), c_sil)
	img.fill_rect(Rect2i(404, 172, 16, 10), c_sil)
	img.fill_rect(Rect2i(444, 172, 16, 10), c_sil)
	# Swept vertical stabilizer tail fin with red-gold sovereignty stripe
	for ty in range(28):
		var tx0 := 482 + int(float(ty) * 0.45)
		var tw := 18 - int(float(ty) * 0.35)
		img.fill_rect(Rect2i(tx0, 174 - ty, maxi(tw, 6), 1), c_sil)
	img.fill_rect(Rect2i(490, 155, 8, 5), c_red)
	img.fill_rect(Rect2i(493, 157, 2, 2), c_taxi_y)
	# Landing gear wheels & ground shadow
	img.fill_rect(Rect2i(368, 190, 5, 10), c_sil)
	img.fill_rect(Rect2i(428, 190, 7, 10), c_sil)
	img.fill_rect(Rect2i(358, 200, 148, 5), Color(0.05, 0.07, 0.10, 0.72))

	# 3. East Helipad: EC-225 / VN-8618 Helicopter Silhouette (x = 768..888, y = 148..206)
	# Main rotor hub & horizontal blades
	img.fill_rect(Rect2i(766, 160, 112, 3), c_sil)
	img.fill_rect(Rect2i(819, 163, 6, 9), c_sil)
	# Helicopter fuselage + cockpit glass + tail boom & tail rotor
	img.fill_rect(Rect2i(796, 172, 48, 18), c_sil_hi)
	img.fill_rect(Rect2i(788, 176, 12, 12), c_cab_glass)
	img.fill_rect(Rect2i(796, 184, 48, 6), Color(0.14, 0.38, 0.68, 0.96))
	img.fill_rect(Rect2i(844, 176, 40, 6), c_sil_hi)
	img.fill_rect(Rect2i(878, 164, 9, 18), c_sil)
	_draw_circle_outline(img, 885, 170, 6, c_sil_hi)
	img.fill_rect(Rect2i(794, 190, 46, 4), c_sil) # Skids/wheels
	img.fill_rect(Rect2i(784, 198, 102, 5), Color(0.05, 0.07, 0.10, 0.72))
	# Yellow H helipad marking in front of helicopter
	img.fill_rect(Rect2i(810, 224, 5, 22), c_taxi_y)
	img.fill_rect(Rect2i(836, 224, 5, 22), c_taxi_y)
	img.fill_rect(Rect2i(810, 233, 31, 4), c_taxi_y)

	return ImageTexture.create_from_image(img)


func _sync_apron_backdrop_tint() -> void:
	if _apron_mat == null or _game_state == null:
		return
	var day_f := float(_game_state.get("day_factor"))
	var sunset_f := float(_game_state.get("sunset_factor"))
	var base := Color(0.32, 0.38, 0.48).lerp(Color(1.0, 1.0, 1.0), clampf(day_f, 0.0, 1.0))
	var tinted := base.lerp(Color(1.0, 0.84, 0.68), clampf(sunset_f * 0.45, 0.0, 0.45))
	_apron_mat.albedo_color = tinted


# ==============================================================================
# 3. SPAWN POINT & SOUTH AUTOMATIC GLASS ENTRANCE DOORS
# ==============================================================================
func _build_spawn_and_south_entrance() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = SPAWN_POS
	_spawn_point.rotation = Vector3.ZERO # Faces North (-Z) straight down lobby toward FIDS & Runway!
	add_child(_spawn_point)

	var hd := ROOM_D * 0.5 # 7.0
	var door_root := Node3D.new()
	door_root.name = "SouthTerminalEntrance"
	door_root.position = Vector3(0.0, 0.0, hd - 0.08)
	add_child(door_root)

	# Wide Brushed Aluminum Automatic Sliding Door Portal + Glass Sidelights
	InteriorVisualUtils.add_box(door_root, Vector3(0.0, 2.74, 0.0), Vector3(4.60, 0.14, 0.18), _m_aluminum, false, false)
	for px: float in [-2.26, -1.12, 0.0, 1.12, 2.26]:
		InteriorVisualUtils.add_box(door_root, Vector3(px, 1.36, 0.0), Vector3(0.09, 2.72, 0.14), _m_aluminum, false, false)
	# Sliding glass panels (strict no_batch so alpha stays transparent!)
	for gx: float in [-1.69, -0.56, 0.56, 1.69]:
		var pane := InteriorVisualUtils.add_box(door_root, Vector3(gx, 1.34, -0.02), Vector3(1.02, 2.54, 0.03), _m_glass_frost, false, false)
		pane.set_meta("no_batch", true)
	# Stainless horizontal push/safety bar across glass doors
	InteriorVisualUtils.add_box(door_root, Vector3(0.0, 1.06, -0.06), Vector3(4.42, 0.06, 0.05), _m_aluminum, false, false)
	# Heavy commercial welcome mat inside entrance
	InteriorVisualUtils.add_box(door_root, Vector3(0.0, 0.010, -0.68), Vector3(3.10, 0.016, 0.96), _m_rubber_belt, false, false)

	# Illuminated Green Aviation Exit Transom Sign ("LỐI RA · SÂN BAY TRƯỜNG SA")
	_add_procedural_sign_plaque(
		door_root,
		Vector3(0.0, 3.12, -0.06),
		PI,
		Vector2(2.30, 0.42),
		"LỐI RA · SÂN BAY TRƯỜNG SA",
		"SẢNH TRƯỚC NHÀ GA HÀNG KHÔNG",
		Color(0.06, 0.36, 0.18, 1.0),
		Color(0.24, 0.96, 0.48, 1.0),
		Color(0.96, 1.0, 0.96, 1.0),
		Color(0.76, 0.98, 0.82, 1.0),
		2,
		false
	)


# ==============================================================================
# 4. LIVE ELECTRONIC FLIGHT SCHEDULE BOARD (FIDS — 512x256 RGBA8 @ 2 Hz, 0 SubViewport)
# ==============================================================================
func _build_live_fids_board() -> void:
	var fids_root := Node3D.new()
	fids_root.name = "LiveFIDSBoard"
	fids_root.position = Vector3(0.0, 3.22, -4.35)
	add_child(fids_root)

	# Brushed aluminum suspension rods anchored to ceiling (Y = 4.60)
	for rx: float in [-1.85, 1.85]:
		InteriorVisualUtils.add_cyl(fids_root, Vector3(rx, 1.24, 0.0), 0.035, 0.035, 0.32, _m_aluminum, false, false, 10)
		InteriorVisualUtils.add_box(fids_root, Vector3(rx, 1.35, 0.0), Vector3(0.18, 0.06, 0.18), _m_navy_metal, false, false)

	# Slim Dark Anodized Aviation FIDS Housing + Gold Top Accent Bar
	InteriorVisualUtils.add_box(fids_root, Vector3(0.0, 0.0, -0.06), Vector3(4.36, 2.22, 0.14), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(fids_root, Vector3(0.0, 1.08, 0.0), Vector3(4.38, 0.05, 0.16), _m_gold_trim, false, false)
	InteriorVisualUtils.add_box(fids_root, Vector3(0.0, -1.08, 0.0), Vector3(4.38, 0.05, 0.16), _m_aluminum, false, false)

	# Pre-allocate static template + dynamic 512x256 RGBA8 buffer (0 mipmaps, 0 per-frame GC!)
	_fids_bg = _build_fids_template()
	_fids_img = Image.create(FIDS_W, FIDS_H, false, Image.FORMAT_RGBA8)
	_fids_img.copy_from(_fids_bg)
	_fids_tex = ImageTexture.create_from_image(_fids_img)

	_fids_mat = StandardMaterial3D.new()
	_fids_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fids_mat.albedo_color = Color.WHITE
	_fids_mat.albedo_texture = _fids_tex
	_fids_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

	var qm := QuadMesh.new()
	qm.size = Vector2(4.16, 2.08)
	qm.material = _fids_mat
	var mi := MeshInstance3D.new()
	mi.name = "LiveFIDSScreenQuad"
	mi.mesh = qm
	mi.position = Vector3(0.0, 0.0, 0.022)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	fids_root.add_child(mi)


func _build_fids_template() -> Image:
	var img := Image.create(FIDS_W, FIDS_H, false, Image.FORMAT_RGBA8)
	var c_bg := Color(0.030, 0.068, 0.138, 1.0)
	var c_hdr := Color(0.055, 0.125, 0.255, 1.0)
	var c_sub := Color(0.040, 0.095, 0.190, 1.0)
	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_line := Color(0.14, 0.30, 0.48, 1.0)
	var c_col_hdr := Color(0.68, 0.85, 0.98, 1.0)

	img.fill(c_bg)
	# Header band (28px tall)
	img.fill_rect(Rect2i(0, 0, FIDS_W, 28), c_hdr)
	img.fill_rect(Rect2i(0, 0, FIDS_W, 2), c_gold)
	img.fill_rect(Rect2i(0, 27, FIDS_W, 2), c_gold)
	_draw_text_5x7(img, "NHÀ GA HÀNG KHÔNG TRƯỜNG SA · LỊCH BAY LIVE", 10, 10, 1, c_gold)

	# Weather, Wind & Airspace Mode Band (24px tall)
	img.fill_rect(Rect2i(0, 29, FIDS_W, 24), c_sub)
	img.fill_rect(Rect2i(0, 53, FIDS_W, 1), c_line)

	# Table Column Headers (17px tall)
	img.fill_rect(Rect2i(6, 56, FIDS_W - 12, 17), Color(0.08, 0.17, 0.30, 1.0))
	_draw_text_5x7(img, "TÀU BAY", 12, 61, 1, c_col_hdr)
	_draw_text_5x7(img, "GIỜ BAY", 100, 61, 1, c_col_hdr)
	_draw_text_5x7(img, "TUYẾN / NHIỆM VỤ", 180, 61, 1, c_col_hdr)
	_draw_text_5x7(img, "TRẠNG THÁI LIVE", 334, 61, 1, c_col_hdr)

	# 6 Alternating Zebra Flight Rows (CASA-212, VN-8618, EC-225, UAV-01, C-295M, AEW&C 8904 -> Y=76..223)
	for ri in range(6):
		var ry := 76 + ri * 25
		var rc := Color(0.052, 0.108, 0.205, 1.0) if (ri % 2 == 0) else Color(0.036, 0.080, 0.155, 1.0)
		img.fill_rect(Rect2i(6, ry, FIDS_W - 12, 22), rc)

	# Footer Band (Runway 09/27 Live Status + ATC VHF)
	img.fill_rect(Rect2i(0, 228, FIDS_W, 28), c_hdr)
	img.fill_rect(Rect2i(0, 228, FIDS_W, 1), c_gold)
	_draw_rect_outline(img, 0, 0, FIDS_W, FIDS_H, c_line)
	return img


func _render_fids_live() -> void:
	if _fids_img == null or _fids_bg == null or _fids_tex == null:
		return
	_fids_img.copy_from(_fids_bg)

	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_cream := Color(0.94, 0.97, 0.99, 1.0)
	var c_green := Color(0.24, 0.96, 0.48, 1.0)
	var c_cyan := Color(0.30, 0.88, 0.98, 1.0)
	var c_amber := Color(0.98, 0.76, 0.18, 1.0)
	var c_red := Color(1.0, 0.28, 0.22, 1.0)

	var time_str := str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"
	var weather_vi := str(_game_state.call("get_weather_label_vi")) if (_game_state != null and _game_state.has_method("get_weather_label_vi")) else "Biển lặng"
	var w_dir := _get_atc_wind_dir()
	var w_kmh := _get_atc_wind_kmh()
	var qnh := _get_atc_qnh()
	var mode_short := _get_atc_mode_short()
	var rwy_txt := _get_atc_rwy_status()
	var hold_red := _get_atc_hold_short_red()

	var mode_col := c_green
	if mode_short == "HOÃN BÃO":
		mode_col = c_red
	elif mode_short == "PHONG TỎA QS":
		mode_col = c_amber

	# Blinking LIVE indicator dot + crisp 2x Digital Clock top-right
	var dot_col := c_green if (_pulse_tick % 2) == 0 else Color(0.10, 0.44, 0.24, 1.0)
	_draw_filled_circle(_fids_img, 428, 14, 4, dot_col)
	_draw_text_5x7(_fids_img, time_str, 442, 7, 2, c_cream)

	# Weather, Wind, QNH & Airspace Mode Badge
	_draw_text_5x7(_fids_img, "%s · GIÓ %03d°/%02d KM/H · QNH %d" % [weather_vi, w_dir, w_kmh, qnh], 10, 38, 1, c_cyan)
	_fids_img.fill_rect(Rect2i(356, 33, 148, 16), Color(0.065, 0.135, 0.245, 1.0))
	_draw_rect_outline(_fids_img, 356, 33, 148, 16, mode_col)
	_draw_text_5x7(_fids_img, "KP: %s" % mode_short, 364, 38, 1, mode_col)

	# Live Flight Rows (zero-alloc read via get_fleet_count / get_fleet_record_at — all 6 fleet entries!)
	var med_waiting := _is_medevac_waiting()
	var c295_med_air := _is_c295_medevac_active()
	var med_live := med_waiting or c295_med_air or _medevac_armed
	var count := 0
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_fleet_count"):
		count = int(_atc_ref.call("get_fleet_count"))

	var rows_drawn := 0
	if count > 0 and _atc_ref.has_method("get_fleet_record_at"):
		var show_n := mini(count, 6)
		for i in range(show_n):
			var rec_v: Variant = _atc_ref.call("get_fleet_record_at", i)
			if not (rec_v is Dictionary):
				continue
			var rec := rec_v as Dictionary
			var row_top := 76 + rows_drawn * 25
			var ry := 84 + rows_drawn * 25
			var rid := str(rec.get("id", ""))
			var cs := str(rec.get("short_callsign", rec.get("callsign", "")))
			var sch := str(rec.get("schedule", ""))
			var mis := str(rec.get("mission_vi", ""))
			var st_lbl := str(rec.get("phase_vi", rec.get("status_short", "SẴN SÀNG")))
			var ctag := str(rec.get("color_tag", "green"))
			var scol := c_green
			if ctag == "amber":
				scol = c_amber
			elif ctag == "cyan":
				scol = c_cyan
			elif ctag == "red":
				scol = c_red
			var cs_col := c_cream
			if rid == "c295m" and (med_waiting or c295_med_air):
				var med_row_bg := Color(0.28, 0.055, 0.070, 1.0) if (_pulse_tick % 2) == 0 else Color(0.18, 0.045, 0.060, 1.0)
				_fids_img.fill_rect(Rect2i(6, row_top, FIDS_W - 12, 22), med_row_bg)
				_draw_rect_outline(_fids_img, 6, row_top, FIDS_W - 12, 22, c_red if (_pulse_tick % 2) == 0 else c_amber)
				cs_col = c_amber
				if med_waiting:
					sch = "MEDEVAC KHẨN"
					mis = "CHỜ CHUYỂN TUYẾN Y TẾ"
					st_lbl = "XÁC NHẬN [E] TẠI NHÀ GA" if (_pulse_tick % 2) == 0 else "CẤP CỨU ƯU TIÊN #1"
				else:
					sch = "MEDEVAC #1"
					mis = "CẤP CỨU ĐƯỜNG KHÔNG"
				scol = c_red if (_pulse_tick % 2) == 0 else c_amber
			if cs.length() > 13:
				cs = cs.substr(0, 13)
			if sch.length() > 12:
				sch = sch.substr(0, 12)
			if mis.length() > 24:
				mis = mis.substr(0, 23)
			if st_lbl.length() > 27:
				st_lbl = st_lbl.substr(0, 26)
			_draw_text_5x7(_fids_img, cs, 12, ry, 1, cs_col)
			_draw_text_5x7(_fids_img, sch, 100, ry, 1, c_gold)
			_draw_text_5x7(_fids_img, mis, 180, ry, 1, c_cream)
			_draw_text_5x7(_fids_img, st_lbl, 334, ry, 1, scol)
			rows_drawn += 1
	else:
		# Graceful fallback if AirfieldATCController not yet mounted
		_draw_text_5x7(_fids_img, "CASA-212", 12, 84, 1, c_cream)
		_draw_text_5x7(_fids_img, "07:30", 100, 84, 1, c_gold)
		_draw_text_5x7(_fids_img, "TUẦN TRA BIỂN", 180, 84, 1, c_cream)
		_draw_text_5x7(_fids_img, "ĐẬU SÂN ĐỖ", 334, 84, 1, c_green)

		_draw_text_5x7(_fids_img, "VN-8618", 12, 109, 1, c_cream)
		_draw_text_5x7(_fids_img, "09:30/15:30", 100, 109, 1, c_gold)
		_draw_text_5x7(_fids_img, "TIẾP TẾ DK1/15", 180, 109, 1, c_cream)
		_draw_text_5x7(_fids_img, "ĐẬU SÂN ĐỖ TIẾP TẾ", 334, 109, 1, c_green)

		_draw_text_5x7(_fids_img, "EC-225", 12, 134, 1, c_cream)
		_draw_text_5x7(_fids_img, "TRỰC 24/7", 100, 134, 1, c_gold)
		_draw_text_5x7(_fids_img, "CỨU HỘ - MEDEVAC", 180, 134, 1, c_cream)
		_draw_text_5x7(_fids_img, "SẴN SÀNG TẠI SÂN ĐỖ H", 334, 134, 1, c_green)

		_draw_text_5x7(_fids_img, "UAV-01", 12, 159, 1, c_cream)
		_draw_text_5x7(_fids_img, "TRỰC CHIẾN", 100, 159, 1, c_gold)
		_draw_text_5x7(_fids_img, "TRINH SÁT KHÔNG LƯU", 180, 159, 1, c_cream)
		_draw_text_5x7(_fids_img, "TRỰC SẴN SÀNG", 334, 159, 1, c_green)

		_draw_text_5x7(_fids_img, "C-295M", 12, 184, 1, c_cyan)
		_draw_text_5x7(_fids_img, "07:30/14:30", 100, 184, 1, c_gold)
		_draw_text_5x7(_fids_img, "VẬN TẢI ĐẤT LIỀN", 180, 184, 1, c_cream)
		_draw_text_5x7(_fids_img, "ĐẬU SÂN ĐỖ S1", 334, 184, 1, c_green)

		_draw_text_5x7(_fids_img, "AEW&C 8904", 12, 209, 1, c_green)
		_draw_text_5x7(_fids_img, "08:00/15:00", 100, 209, 1, c_gold)
		_draw_text_5x7(_fids_img, "CẢNH BÁO SỚM 360", 180, 209, 1, c_cream)
		_draw_text_5x7(_fids_img, "TRỰC CHIẾN NHÀ VÒM S2", 334, 209, 1, c_green)
		rows_drawn = 6

	# Fallback C-295M row if ATC only registered 4 legacy aircraft
	if rows_drawn < 6:
		var ry5 := 84 + rows_drawn * 25
		_draw_text_5x7(_fids_img, "C-295M", 12, ry5, 1, c_cyan)
		if _supply_queued_count > 0:
			_draw_text_5x7(_fids_img, "LÔ #%d" % _supply_queued_count, 100, ry5, 1, c_amber)
			_draw_text_5x7(_fids_img, "TIẾP TẾ - BƯU PHẨM ĐL", 180, ry5, 1, c_cream)
			_draw_text_5x7(_fids_img, "ĐÃ ĐẶT SLOT · CHỜ ATC", 334, ry5, 1, c_amber)
		else:
			_draw_text_5x7(_fids_img, "07:30/14:30", 100, ry5, 1, c_gold)
			_draw_text_5x7(_fids_img, "VẬN TẢI ĐẤT LIỀN - Y TẾ", 180, ry5, 1, c_cream)
			_draw_text_5x7(_fids_img, "SẴN SÀNG TIẾP NHẬN", 334, ry5, 1, c_cyan)

	# Footer: Live Runway 09/27 status + MEDEVAC Priority Indicator + ATC VHF
	var rwy_col := c_red if hold_red else c_green
	var rwy_max_chars := 28 if med_live else 34
	if rwy_txt.length() > rwy_max_chars:
		rwy_txt = rwy_txt.substr(0, rwy_max_chars - 1)
	_draw_text_5x7(_fids_img, "RWY 09/27:", 10, 239, 1, c_gold)
	_draw_text_5x7(_fids_img, rwy_txt, 74, 239, 1, rwy_col)
	if med_live:
		var med_col := c_red if (_pulse_tick % 2) == 0 else c_amber
		var med_badge := "MEDEVAC KHẨN" if med_waiting else ("MEDEVAC BAY" if c295_med_air else "MEDEVAC")
		_fids_img.fill_rect(Rect2i(326, 233, 92, 18), Color(0.28, 0.05, 0.06, 1.0))
		_draw_rect_outline(_fids_img, 326, 233, 92, 18, med_col)
		_draw_text_5x7_centered(_fids_img, med_badge, 372, 239, 1, med_col)
	_draw_text_5x7(_fids_img, "ATC 118.5 MHZ", 424, 239, 1, c_cream)

	_fids_tex.update(_fids_img)


# ==============================================================================
# 5. DUAL CHECK-IN COUNTERS ("QUẦY DÂN SỰ" & "QUẦY QUÂN SỰ / CHỈ HUY")
# ==============================================================================
func _build_checkin_counters() -> void:
	var ctr_root := Node3D.new()
	ctr_root.name = "CheckInCounters"
	add_child(ctr_root)

	# --- Counter 1 (North-West): QUẦY DÂN SỰ (Civil Check-In & Mainland Parcels) ---
	_build_single_checkin_counter(
		ctr_root,
		Vector3(-4.30, 0.0, -3.95),
		4.00,
		_m_civ_blue,
		"QUẦY DÂN SỰ",
		"LÀM THỦ TỤC BAY · BƯU PHẨM ĐẤT LIỀN",
		Color(0.08, 0.30, 0.56, 1.0),
		Color(0.32, 0.82, 0.98, 1.0),
		false
	)
	# Built-in digital luggage & mainland parcel weigh-in platform next to Civil Counter
	var scale_p := Vector3(-6.75, 0.0, -3.95)
	InteriorVisualUtils.add_box(ctr_root, scale_p + Vector3(0.0, 0.08, 0.0), Vector3(0.78, 0.16, 0.78), _m_aluminum, true, true)
	InteriorVisualUtils.add_box(ctr_root, scale_p + Vector3(0.0, 0.168, 0.0), Vector3(0.68, 0.018, 0.68), _m_rubber_belt, false, false)
	InteriorVisualUtils.add_box(ctr_root, scale_p + Vector3(0.0, 0.42, 0.02), Vector3(0.48, 0.48, 0.32), _m_parcel_box, false, true)
	InteriorVisualUtils.add_box(ctr_root, scale_p + Vector3(0.0, 0.42, 0.02), Vector3(0.50, 0.05, 0.34), _m_strap_yellow, false, false)
	InteriorVisualUtils.add_box(ctr_root, scale_p + Vector3(0.0, 0.42, 0.02), Vector3(0.06, 0.50, 0.34), _m_strap_yellow, false, false)

	# --- Counter 2 (North-East): QUẦY QUÂN SỰ / CHỈ HUY (Military & Command Dispatch) ---
	_build_single_checkin_counter(
		ctr_root,
		Vector3(4.30, 0.0, -3.95),
		4.00,
		_m_navy_metal,
		"QUẦY QUÂN SỰ / CHỈ HUY",
		"ĐIỀU PHỐI PHI HÀNH ĐOÀN · CÔNG TÁC ĐẢO",
		Color(0.09, 0.18, 0.34, 1.0),
		Color(0.96, 0.78, 0.22, 1.0),
		true
	)
	# Command Hotline red handset & dispatch manifest folder on Military Counter
	InteriorVisualUtils.add_box(ctr_root, Vector3(5.65, 1.12, -4.05), Vector3(0.24, 0.08, 0.20), _m_med_red, false, false)
	InteriorVisualUtils.add_box(ctr_root, Vector3(5.65, 1.17, -4.05), Vector3(0.22, 0.04, 0.06), _m_med_red, false, false)
	InteriorVisualUtils.add_box(ctr_root, Vector3(3.05, 1.095, -3.88), Vector3(0.32, 0.025, 0.24), _m_gold_trim, false, false)

	# Center North Low Information Pedestal (clear of counter lanes & panoramic sightline!)
	var info_p := Vector3(0.0, 0.0, -6.15)
	InteriorVisualUtils.add_box(ctr_root, info_p + Vector3(0.0, 0.46, 0.0), Vector3(1.50, 0.92, 0.56), _m_navy_metal, true, true)
	InteriorVisualUtils.add_box(ctr_root, info_p + Vector3(0.0, 0.94, 0.0), Vector3(1.58, 0.05, 0.64), _m_counter_top, false, false)
	InteriorVisualUtils.add_box(ctr_root, info_p + Vector3(0.0, 0.50, 0.29), Vector3(1.24, 0.06, 0.02), _m_gold_trim, false, false)
	# Vietnam National Emblem medallion mounted cleanly on central podium front
	var emb_tex := WorldBuilderUtils.load_tex("national_emblem.png")
	if emb_tex != null:
		var emb_mat := StandardMaterial3D.new()
		emb_mat.albedo_texture = emb_tex
		emb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		emb_mat.roughness = 0.36
		_track_mat(emb_mat)
		var emb_qm := QuadMesh.new()
		emb_qm.size = Vector2(0.46, 0.46)
		emb_qm.material = emb_mat
		var emb_mi := MeshInstance3D.new()
		emb_mi.mesh = emb_qm
		emb_mi.position = info_p + Vector3(0.0, 0.50, 0.31)
		emb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		emb_mi.set_meta("no_batch", true)
		ctr_root.add_child(emb_mi)


func _build_single_checkin_counter(
	parent: Node3D,
	pos: Vector3,
	width: float,
	m_fascia: Material,
	title: String,
	subtitle: String,
	sign_bg: Color,
	sign_accent: Color,
	is_military: bool
) -> void:
	# Main counter cabinet + recessed kickplate + granite top + front metallic accent bar
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 0.52, 0.0), Vector3(width, 1.04, 0.84), m_fascia, true, true)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 0.06, 0.425), Vector3(width - 0.06, 0.12, 0.03), _m_aluminum, false, false)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 0.72, 0.428), Vector3(width - 0.12, 0.05, 0.02), _m_gold_trim if is_military else _m_aluminum, false, false)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 1.06, 0.02), Vector3(width + 0.10, 0.06, 0.94), _m_counter_top, false, true)
	# Customer bag shelf ledge on front (+Z)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 0.84, 0.52), Vector3(width - 0.30, 0.05, 0.24), _m_counter_top, false, false)

	# Tempered Glass Service Shield + Stainless Posts (strict no_batch on transparent glass!)
	var glass := InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 1.48, 0.30), Vector3(width - 0.24, 0.74, 0.025), _m_glass_clear, false, false)
	glass.set_meta("no_batch", true)
	for px: float in [-width * 0.47, 0.0, width * 0.47]:
		InteriorVisualUtils.add_cyl(parent, pos + Vector3(px, 1.48, 0.30), 0.022, 0.022, 0.78, _m_aluminum, false, false, 8)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 1.86, 0.30), Vector3(width - 0.14, 0.04, 0.05), _m_aluminum, false, false)

	# Dual Check-In Computer Monitors, Keyboards & Boarding-Pass Printers on counter
	for mx: float in [-0.95, 0.85]:
		InteriorVisualUtils.add_box(parent, pos + Vector3(mx, 1.12, -0.10), Vector3(0.18, 0.05, 0.16), _m_dark_metal, false, false)
		InteriorVisualUtils.add_box(parent, pos + Vector3(mx, 1.32, -0.12), Vector3(0.46, 0.30, 0.04), _m_dark_metal, false, false)
		InteriorVisualUtils.add_box(parent, pos + Vector3(mx, 1.32, -0.144), Vector3(0.42, 0.26, 0.01), _m_screen_glow, false, false)
		InteriorVisualUtils.add_box(parent, pos + Vector3(mx, 1.10, -0.26), Vector3(0.36, 0.02, 0.14), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(parent, pos + Vector3(-0.08, 1.16, -0.04), Vector3(0.30, 0.14, 0.24), _m_aluminum, false, false)

	# Clerk Swivel Chair behind counter (matches NPC slot seat_height = 0.48, facing South +Z!)
	_build_clerk_chair(parent, pos + Vector3(0.0, 0.0, -0.97), PI)

	# Crisp Suspended Counter Signage Header (procedural 512x96 RGBA8, 0 SubViewport!)
	var sign_y := 2.74
	for rx: float in [-1.25, 1.25]:
		InteriorVisualUtils.add_cyl(parent, pos + Vector3(rx, 3.80, 0.0), 0.020, 0.020, 1.60, _m_aluminum, false, false, 8)
	_add_procedural_sign_plaque(
		parent,
		pos + Vector3(0.0, sign_y, 0.0),
		0.0,
		Vector2(3.30, 0.54),
		title,
		subtitle,
		sign_bg,
		sign_accent,
		Color(1.0, 0.96, 0.82, 1.0) if is_military else Color(0.96, 0.99, 1.0, 1.0),
		Color(0.84, 0.92, 0.99, 1.0),
		2,
		false
	)


func _build_clerk_chair(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = yaw
	parent.add_child(ch)
	InteriorVisualUtils.add_cyl(ch, Vector3(0.0, 0.23, 0.0), 0.032, 0.036, 0.44, _m_aluminum, false, false, 8)
	InteriorVisualUtils.add_cyl(ch, Vector3(0.0, 0.04, 0.0), 0.28, 0.28, 0.05, _m_dark_metal, false, false, 10)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.46, 0.0), Vector3(0.48, 0.06, 0.46), _m_bench_pad, true, true)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.78, 0.21), Vector3(0.46, 0.54, 0.06), _m_bench_pad, false, true)


# ==============================================================================
# 6. WEST WING: BAGGAGE X-RAY SCANNER TUNNEL & SUPPLY PARCEL CONVEYOR BELT
# ==============================================================================
func _build_west_baggage_xray_and_conveyor() -> void:
	var w_root := Node3D.new()
	w_root.name = "WestBaggageXRayZone"
	add_child(w_root)

	var cx := -9.35
	var tz := -1.10

	# Central Baggage X-Ray Scanner Tunnel Housing (aligned N-S along West wing)
	InteriorVisualUtils.add_box(w_root, Vector3(cx, 0.36, tz), Vector3(1.24, 0.72, 1.92), _m_navy_metal, true, true, "XRayBase")
	# Tunnel side cheeks & top hood (leaving pass-through tunnel visual opening along Z)
	InteriorVisualUtils.add_box(w_root, Vector3(cx - 0.50, 1.04, tz), Vector3(0.24, 0.76, 1.88), _m_aluminum, true, true)
	InteriorVisualUtils.add_box(w_root, Vector3(cx + 0.50, 1.04, tz), Vector3(0.24, 0.76, 1.88), _m_aluminum, true, true)
	InteriorVisualUtils.add_box(w_root, Vector3(cx, 1.48, tz), Vector3(1.26, 0.24, 1.94), _m_navy_metal, false, true)
	InteriorVisualUtils.add_box(w_root, Vector3(cx, 1.38, tz), Vector3(1.28, 0.05, 1.96), _m_strap_yellow, false, false)
	# Emissive X-Ray Active Indicator Bar on top (0 dynamic lights!)
	InteriorVisualUtils.add_box(w_root, Vector3(cx + 0.38, 1.66, tz), Vector3(0.16, 0.12, 0.44), _m_xray_led, false, false).set_meta("no_batch", true)
	# Dark lead-shield vinyl strip curtains at both tunnel portals
	for pz: float in [tz - 0.94, tz + 0.94]:
		for si in range(5):
			var sx := cx - 0.32 + float(si) * 0.16
			InteriorVisualUtils.add_box(w_root, Vector3(sx, 1.04, pz), Vector3(0.13, 0.64, 0.025), _m_vinyl_curtain, false, false)

	# Motorized Supply Parcel Conveyor Belt (North & South extension roller beds)
	for seg_z: float in [tz - 2.15, tz + 2.05]:
		var seg_len := 2.35 if seg_z < tz else 2.15
		InteriorVisualUtils.add_box(w_root, Vector3(cx, 0.68, seg_z), Vector3(1.06, 0.12, seg_len), _m_aluminum, true, true)
		InteriorVisualUtils.add_box(w_root, Vector3(cx, 0.75, seg_z), Vector3(0.90, 0.03, seg_len - 0.04), _m_rubber_belt, false, false)
		# Stainless side guide rails & support legs
		InteriorVisualUtils.add_box(w_root, Vector3(cx - 0.50, 0.80, seg_z), Vector3(0.05, 0.12, seg_len), _m_aluminum, false, false)
		InteriorVisualUtils.add_box(w_root, Vector3(cx + 0.50, 0.80, seg_z), Vector3(0.05, 0.12, seg_len), _m_aluminum, false, false)
		for lz: float in [seg_z - seg_len * 0.40, seg_z + seg_len * 0.40]:
			for lx: float in [cx - 0.44, cx + 0.44]:
				InteriorVisualUtils.add_box(w_root, Vector3(lx, 0.32, lz), Vector3(0.07, 0.64, 0.07), _m_dark_metal, false, false)

	# Security Screening Operator Monitor Pedestal beside X-Ray tunnel
	InteriorVisualUtils.add_box(w_root, Vector3(cx + 1.05, 0.52, tz + 0.25), Vector3(0.46, 1.04, 0.52), _m_dark_metal, true, true)
	InteriorVisualUtils.add_box(w_root, Vector3(cx + 1.05, 1.24, tz + 0.25), Vector3(0.08, 0.34, 0.50), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(w_root, Vector3(cx + 1.10, 1.24, tz + 0.25), Vector3(0.015, 0.28, 0.44), _m_screen_glow, false, false)

	# Strapped Supply Crates & Mainland Parcels moving along conveyor belt!
	_add_strapped_cargo_crate(w_root, Vector3(cx, 0.77, tz - 2.65), Vector3(0.58, 0.40, 0.52), _m_crate_mil, _m_strap_yellow)
	_add_strapped_cargo_crate(w_root, Vector3(cx + 0.04, 0.77, tz - 1.65), Vector3(0.50, 0.34, 0.44), _m_parcel_box, _m_strap_yellow)
	_add_strapped_cargo_crate(w_root, Vector3(cx - 0.03, 0.77, tz + 1.55), Vector3(0.56, 0.38, 0.48), _m_parcel_box, _m_strap_yellow)
	_add_strapped_cargo_crate(w_root, Vector3(cx + 0.02, 0.77, tz + 2.55), Vector3(0.60, 0.42, 0.50), _m_crate_mil, _m_strap_yellow)

	# South-West Cargo Staging Pallet stacked with strapped mainland & C-295M supply crates
	var pal := Vector3(-9.45, 0.0, 3.65)
	InteriorVisualUtils.add_box(w_root, pal + Vector3(0.0, 0.07, 0.0), Vector3(1.55, 0.14, 1.85), _m_wood_slat, true, true)
	_add_strapped_cargo_crate(w_root, pal + Vector3(-0.32, 0.14, -0.40), Vector3(0.66, 0.48, 0.62), _m_crate_mil, _m_strap_yellow)
	_add_strapped_cargo_crate(w_root, pal + Vector3( 0.36, 0.14, -0.36), Vector3(0.58, 0.42, 0.56), _m_parcel_box, _m_strap_yellow)
	_add_strapped_cargo_crate(w_root, pal + Vector3(-0.28, 0.14,  0.42), Vector3(0.62, 0.44, 0.58), _m_parcel_box, _m_strap_yellow)
	_add_strapped_cargo_crate(w_root, pal + Vector3( 0.34, 0.14,  0.40), Vector3(0.56, 0.46, 0.54), _m_crate_mil, _m_strap_yellow)
	_add_strapped_cargo_crate(w_root, pal + Vector3(-0.18, 0.62, -0.10), Vector3(0.56, 0.36, 0.48), _m_parcel_box, _m_strap_yellow)

	# Crisp Wall Banner above X-Ray & Parcel Screening Zone (facing East +X)
	_add_procedural_sign_plaque(
		w_root,
		Vector3(-ROOM_W * 0.5 + 0.07, 2.86, tz),
		PI * 0.5,
		Vector2(3.40, 0.56),
		"KIỂM TRA AN NINH & HÀNG TIẾP TẾ",
		"MÁY SOI X-RAY HÀNH LÝ · BĂNG CHUYỀN BƯU PHẨM",
		Color(0.08, 0.15, 0.26, 1.0),
		Color(0.95, 0.74, 0.16, 1.0),
		Color(1.0, 0.94, 0.62, 1.0),
		Color(0.84, 0.92, 0.98, 1.0),
		2,
		false
	)

	# Framed Coastal Aviation Artwork along West Wall South
	InteriorVisualUtils.add_framed_artwork(
		w_root, Vector3(-ROOM_W * 0.5 + 0.06, 2.38, 3.65), PI * 0.5, Vector2(2.10, 1.18),
		"interiors/military/art_truong_sa_sunrise.png", _m_aluminum, 0.04
	)


func _add_strapped_cargo_crate(parent: Node3D, base_pos: Vector3, sz: Vector3, m_body: Material, m_strap: Material) -> void:
	var cy := base_pos.y + sz.y * 0.5
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x, cy, base_pos.z), sz, m_body, false, true)
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x, cy, base_pos.z), Vector3(sz.x + 0.02, 0.045, sz.z + 0.02), m_strap, false, false)
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x, cy, base_pos.z), Vector3(0.05, sz.y + 0.02, sz.z + 0.02), m_strap, false, false)
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x + sz.x * 0.5 + 0.008, cy + sz.y * 0.12, base_pos.z), Vector3(0.01, sz.y * 0.28, sz.z * 0.34), _m_med_white, false, false)


# ==============================================================================
# 7. EAST WING: MEDICAL & RELIEF SUPPLY RECEPTION ("TIẾP NHẬN CỨU TRỢ & MEDEVAC")
# ==============================================================================
func _build_east_medevac_and_relief_wing() -> void:
	var e_root := Node3D.new()
	e_root.name = "EastMedevacReliefZone"
	add_child(e_root)

	var ex := 9.45
	var dz := 0.20

	# MEDEVAC Priority Reception Desk (facing West -X into concourse, crisp clinical white + crimson red trim)
	InteriorVisualUtils.add_box(e_root, Vector3(ex, 0.51, dz), Vector3(0.96, 1.02, 3.10), _m_med_white, true, true, "MedevacDesk")
	InteriorVisualUtils.add_box(e_root, Vector3(ex - 0.04, 1.04, dz), Vector3(1.08, 0.06, 3.22), _m_counter_top, false, true)
	InteriorVisualUtils.add_box(e_root, Vector3(ex - 0.49, 0.72, dz), Vector3(0.03, 0.08, 3.04), _m_med_red, false, false)
	# Bold 3D Red Cross emblem on desk front panel
	InteriorVisualUtils.add_box(e_root, Vector3(ex - 0.50, 0.42, dz), Vector3(0.025, 0.34, 0.10), _m_med_red, false, false)
	InteriorVisualUtils.add_box(e_root, Vector3(ex - 0.50, 0.42, dz), Vector3(0.025, 0.10, 0.34), _m_med_red, false, false)

	# Emergency VHF Radio Console, Triage Monitor & Flashing MEDEVAC Ready Beacon on desk
	InteriorVisualUtils.add_box(e_root, Vector3(ex + 0.06, 1.24, dz - 0.75), Vector3(0.06, 0.30, 0.46), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(e_root, Vector3(ex + 0.02, 1.24, dz - 0.75), Vector3(0.015, 0.24, 0.40), _m_screen_glow, false, false)
	InteriorVisualUtils.add_box(e_root, Vector3(ex, 1.15, dz + 0.65), Vector3(0.28, 0.16, 0.36), _m_dark_metal, false, false)
	InteriorVisualUtils.add_cyl(e_root, Vector3(ex + 0.04, 1.40, dz + 0.78), 0.010, 0.012, 0.36, _m_aluminum, false, false, 6)
	InteriorVisualUtils.add_cyl(e_root, Vector3(ex - 0.28, 1.14, dz - 1.25), 0.06, 0.07, 0.14, _m_medevac_led, false, false, 10).set_meta("no_batch", true)
	# First-Aid Emergency Kit Case on desk
	InteriorVisualUtils.add_box(e_root, Vector3(ex - 0.06, 1.19, dz + 0.05), Vector3(0.30, 0.22, 0.40), _m_med_white, false, false)
	InteriorVisualUtils.add_box(e_root, Vector3(ex - 0.215, 1.19, dz + 0.05), Vector3(0.015, 0.12, 0.04), _m_med_red, false, false)
	InteriorVisualUtils.add_box(e_root, Vector3(ex - 0.215, 1.19, dz + 0.05), Vector3(0.015, 0.04, 0.12), _m_med_red, false, false)

	# Mobile MEDEVAC Aviation Stretcher Gurney (North of desk, Z = -2.45)
	var gur := Vector3(9.35, 0.0, -2.45)
	InteriorVisualUtils.add_box(e_root, gur + Vector3(0.0, 0.68, 0.0), Vector3(0.86, 0.08, 1.98), _m_aluminum, true, true)
	InteriorVisualUtils.add_box(e_root, gur + Vector3(0.0, 0.77, 0.0), Vector3(0.78, 0.10, 1.88), _m_med_white, false, true)
	InteriorVisualUtils.add_box(e_root, gur + Vector3(0.0, 0.835, 0.24), Vector3(0.76, 0.04, 1.10), _m_med_orange, false, false)
	InteriorVisualUtils.add_box(e_root, gur + Vector3(0.0, 0.85, -0.66), Vector3(0.56, 0.09, 0.34), _m_med_white, false, false)
	for glx: float in [-0.36, 0.36]:
		for glz: float in [-0.78, 0.78]:
			InteriorVisualUtils.add_cyl(e_root, gur + Vector3(glx, 0.34, glz), 0.025, 0.025, 0.68, _m_aluminum, false, false, 8)
		InteriorVisualUtils.add_box(e_root, gur + Vector3(glx * 1.12, 0.86, 0.0), Vector3(0.03, 0.14, 1.24), _m_aluminum, false, false)
	# Portable Medical Oxygen Cylinder & IV Stand beside Stretcher
	InteriorVisualUtils.add_cyl(e_root, gur + Vector3(0.68, 0.44, -0.78), 0.11, 0.11, 0.88, _m_oxy_teal, false, true, 12)
	InteriorVisualUtils.add_cyl(e_root, gur + Vector3(0.68, 0.94, -0.78), 0.04, 0.06, 0.14, _m_aluminum, false, false, 8)
	InteriorVisualUtils.add_cyl(e_root, gur + Vector3(0.64, 0.98, 0.72), 0.018, 0.022, 1.94, _m_aluminum, false, false, 8)
	InteriorVisualUtils.add_box(e_root, gur + Vector3(0.64, 1.94, 0.72), Vector3(0.32, 0.025, 0.025), _m_aluminum, false, false)

	# Relief Supply Staging Rack & Medical Aid Crates (South of desk, Z = +3.35)
	var rack := Vector3(9.65, 0.0, 3.35)
	InteriorVisualUtils.add_box(e_root, rack + Vector3(0.0, 0.08, 0.0), Vector3(1.20, 0.16, 2.20), _m_aluminum, true, true)
	for cz_off: float in [-0.62, 0.02, 0.66]:
		_add_med_relief_crate(e_root, rack + Vector3(0.0, 0.16, cz_off), Vector3(0.68, 0.42, 0.54))
	_add_med_relief_crate(e_root, rack + Vector3(0.0, 0.58, -0.28), Vector3(0.62, 0.36, 0.50))
	_add_med_relief_crate(e_root, rack + Vector3(0.0, 0.58,  0.34), Vector3(0.62, 0.36, 0.50))

	# Crisp Procedural East Wall Banner: "TIẾP NHẬN CỨU TRỢ & MEDEVAC" (with bold Red Cross emblems!)
	_add_procedural_sign_plaque(
		e_root,
		Vector3(ROOM_W * 0.5 - 0.07, 2.86, dz),
		-PI * 0.5,
		Vector2(3.60, 0.62),
		"TIẾP NHẬN CỨU TRỢ & MEDEVAC",
		"ƯU TIÊN CẤP CỨU Y TẾ · LIÊN KẾT BỆNH VIỆN QUÂN DÂN Y",
		Color(0.95, 0.97, 0.99, 1.0),
		Color(0.84, 0.12, 0.14, 1.0),
		Color(0.76, 0.08, 0.10, 1.0),
		Color(0.10, 0.24, 0.44, 1.0),
		2,
		true
	)

	# Framed East Sea / Truong Sa Archipelago Route Map along East Wall South
	InteriorVisualUtils.add_framed_artwork(
		e_root, Vector3(ROOM_W * 0.5 - 0.06, 2.38, 3.55), -PI * 0.5, Vector2(2.10, 1.26),
		"interiors/military/art_tactical_east_sea_map.png", _m_navy_metal, 0.04
	)


func _add_med_relief_crate(parent: Node3D, base_pos: Vector3, sz: Vector3) -> void:
	var cy := base_pos.y + sz.y * 0.5
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x, cy, base_pos.z), sz, _m_med_white, false, true)
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x, base_pos.y + sz.y - 0.04, base_pos.z), Vector3(sz.x + 0.015, 0.06, sz.z + 0.015), _m_med_red, false, false)
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x - sz.x * 0.5 - 0.008, cy - 0.02, base_pos.z), Vector3(0.012, 0.16, 0.05), _m_med_red, false, false)
	InteriorVisualUtils.add_box(parent, Vector3(base_pos.x - sz.x * 0.5 - 0.008, cy - 0.02, base_pos.z), Vector3(0.012, 0.05, 0.16), _m_med_red, false, false)


# ==============================================================================
# 8. PASSENGER WAITING LOUNGE (4 STAINLESS & NAVAL-BLUE BENCH ROWS + TERMINAL DECOR)
# ==============================================================================
func _build_waiting_lounge_and_decor() -> void:
	var lounge := Node3D.new()
	lounge.name = "PassengerWaitingLounge"
	add_child(lounge)

	# 4 Rows of Stainless-Steel & Naval-Blue Passenger Waiting Benches (all facing North -Z toward FIDS!)
	# Wide 5.0m open central boulevard between West benches (X=-4.2) and East benches (X=+4.2)
	_build_airport_bench(lounge, Vector3(-4.20, 0.0, 0.45)) # West Row 1 (NPC slot terminal_wait_1)
	_build_airport_bench(lounge, Vector3(-4.20, 0.0, 2.55)) # West Row 2 (NPC slot terminal_wait_2)
	_build_airport_bench(lounge, Vector3( 4.20, 0.0, 0.45)) # East Row 1
	_build_airport_bench(lounge, Vector3( 4.20, 0.0, 2.55)) # East Row 2

	# Subtle Stainless Queue Guide Stanchions framing outer edges of Check-In lanes (walkways stay 100% open!)
	for sx: float in [-6.35, -2.25, 2.25, 6.35]:
		InteriorVisualUtils.add_cyl(lounge, Vector3(sx, 0.03, -2.55), 0.16, 0.18, 0.06, _m_aluminum, false, false, 10)
		InteriorVisualUtils.add_cyl(lounge, Vector3(sx, 0.48, -2.55), 0.025, 0.025, 0.90, _m_aluminum, false, false, 8)
		InteriorVisualUtils.add_cyl(lounge, Vector3(sx, 0.94, -2.55), 0.034, 0.034, 0.07, _m_navy_metal, false, false, 8)

	# Chrome Airport Luggage Trolley parked neatly in South-West waiting nook
	var cart := Vector3(-6.75, 0.0, 5.25)
	InteriorVisualUtils.add_box(lounge, cart + Vector3(0.0, 0.16, 0.0), Vector3(1.06, 0.07, 0.68), _m_aluminum, true, true)
	InteriorVisualUtils.add_box(lounge, cart + Vector3(-0.50, 0.56, 0.0), Vector3(0.05, 0.82, 0.64), _m_aluminum, false, false)
	InteriorVisualUtils.add_box(lounge, cart + Vector3( 0.50, 0.56, 0.0), Vector3(0.05, 0.82, 0.64), _m_aluminum, false, false)
	InteriorVisualUtils.add_box(lounge, cart + Vector3(-0.16, 0.42, 0.0), Vector3(0.40, 0.44, 0.54), _m_navy_metal, false, true)
	InteriorVisualUtils.add_box(lounge, cart + Vector3( 0.24, 0.36, 0.02), Vector3(0.34, 0.34, 0.48), _m_med_red, false, true)
	_add_strapped_cargo_crate(lounge, cart + Vector3(0.04, 0.64, 0.0), Vector3(0.42, 0.24, 0.36), _m_parcel_box, _m_strap_yellow)

	# Stainless Drinking Water Dispenser & Recycling Bin in South-East lounge corner
	var sep := Vector3(6.85, 0.0, 5.45)
	InteriorVisualUtils.add_box(lounge, sep + Vector3(0.0, 0.56, 0.0), Vector3(0.42, 1.12, 0.42), _m_med_white, true, true)
	InteriorVisualUtils.add_cyl(lounge, sep + Vector3(0.0, 1.32, 0.0), 0.14, 0.14, 0.40, _m_glass_clear, false, false, 10).set_meta("no_batch", true)
	InteriorVisualUtils.add_cyl(lounge, sep + Vector3(-0.76, 0.38, 0.06), 0.19, 0.17, 0.76, _m_aluminum, true, true, 12)

	# Potted Coastal Tropical Indoor Plants (Bang Vuong foliage) flanking South doors & North corners
	InteriorVisualUtils.add_potted_plant(lounge, Vector3(-3.25, 0.0, ROOM_D * 0.5 - 0.85), 1.05)
	InteriorVisualUtils.add_potted_plant(lounge, Vector3( 3.25, 0.0, ROOM_D * 0.5 - 0.85), 1.05)
	InteriorVisualUtils.add_potted_plant(lounge, Vector3(-7.45, 0.0, -ROOM_D * 0.5 + 0.90), 1.02)
	InteriorVisualUtils.add_potted_plant(lounge, Vector3( 7.45, 0.0, -ROOM_D * 0.5 + 0.90), 1.02)


func _build_airport_bench(parent: Node3D, pos: Vector3) -> void:
	# 4-seat commercial stainless-steel beam & naval-blue cushion bench (seat top Y = 0.49m, backrest +Z)
	InteriorVisualUtils.add_box(parent, pos + Vector3(0.0, 0.41, 0.0), Vector3(3.40, 0.06, 0.54), _m_aluminum, true, true)
	for sx: float in [-1.20, -0.40, 0.40, 1.20]:
		InteriorVisualUtils.add_box(parent, pos + Vector3(sx, 0.465, -0.02), Vector3(0.70, 0.05, 0.44), _m_bench_pad, false, true)
		InteriorVisualUtils.add_box(parent, pos + Vector3(sx, 0.74, 0.23), Vector3(0.70, 0.38, 0.055), _m_bench_pad, false, true)
	for ax: float in [-1.64, -0.80, 0.0, 0.80, 1.64]:
		InteriorVisualUtils.add_box(parent, pos + Vector3(ax, 0.56, 0.0), Vector3(0.045, 0.22, 0.46), _m_aluminum, false, false)
	for lx: float in [-1.42, 0.0, 1.42]:
		InteriorVisualUtils.add_box(parent, pos + Vector3(lx, 0.205, 0.0), Vector3(0.08, 0.41, 0.48), _m_aluminum, false, true)


# ==============================================================================
# 9. MANDATORY 4 NPC ACTIVITY SLOTS & 3 [E] INTERACTABLES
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


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> void:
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


func _register_terminal_slots_and_interactables() -> void:
	# 4 Mandatory NPC Activity Slots (exact contract format matching HQCommandInterior / PublicServicesInterior)
	# 1. Behind Civil Check-In Counter facing South (+Z)
	_register_slot("terminal_checkin_civ", "type_console", Vector3(-4.30, 0.0, -4.92), PI, 0.48)
	# 2. Behind Military/Command Check-In Counter facing South (+Z)
	_register_slot("terminal_checkin_mil", "type_console", Vector3( 4.30, 0.0, -4.92), PI, 0.48)
	# 3. Seated on Waiting Bench Row 1 facing North (-Z) toward Live FIDS Board
	_register_slot("terminal_wait_1", "sit_chair", Vector3(-3.80, 0.0, 0.45), 0.0, 0.49)
	# 4. Seated on Waiting Bench Row 2 facing North (-Z) toward Live FIDS Board
	_register_slot("terminal_wait_2", "sit_chair", Vector3(-4.60, 0.0, 2.55), 0.0, 0.49)

	# 3 Mandatory [E] Interactables (clear unobstructed walkways from South Entrance!)
	_register_interactable(
		"terminal_dispatch_supply",
		"[E] Điều Phối Chuyến Bay Tiếp Tế & Bưu Phẩm Đất Liền",
		Vector3(-4.30, 1.12, -2.95),
		3.2
	)
	_register_interactable(
		"terminal_medevac_desk",
		"[E] Quầy Ưu Tiên Bay Cấp Cứu Y Tế (MEDEVAC)",
		Vector3(8.15, 1.12, 0.20),
		3.2
	)
	_register_interactable(
		"exit_to_island",
		"[E] Ra Ngoài Sân Bay Trường Sa",
		Vector3(0.0, 1.15, 6.45),
		2.6
	)


# ==============================================================================
# 10. CRISP PROCEDURAL VIETNAMESE SIGNBOARD FACTORY (0 SubViewport, 0 External PNG)
# ==============================================================================
func _add_procedural_sign_plaque(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	panel_size: Vector2,
	title: String,
	subtitle: String,
	bg_col: Color,
	accent_col: Color,
	title_col: Color,
	sub_col: Color,
	title_scale: int = 2,
	with_red_cross: bool = false
) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	# Slim aluminum frame bezel
	InteriorVisualUtils.add_box(holder, Vector3(0.0, 0.0, -0.025), Vector3(panel_size.x + 0.08, panel_size.y + 0.08, 0.05), _m_aluminum, false, false)

	var sw := 512
	var sh := 96
	var img := Image.create(sw, sh, false, Image.FORMAT_RGBA8)
	img.fill(bg_col)
	img.fill_rect(Rect2i(0, 0, sw, 6), accent_col)
	img.fill_rect(Rect2i(0, sh - 6, sw, 6), accent_col)
	_draw_rect_outline(img, 2, 2, sw - 4, sh - 4, accent_col)

	if with_red_cross:
		var c_red := Color(0.86, 0.12, 0.14, 1.0)
		for cx in [44, sw - 44]:
			img.fill_rect(Rect2i(cx - 8, 22, 16, 52), c_red)
			img.fill_rect(Rect2i(cx - 26, 40, 52, 16), c_red)

	var ty := 26 if not subtitle.is_empty() else 38
	_draw_text_5x7_centered(img, title, sw >> 1, ty, title_scale, title_col)
	if not subtitle.is_empty():
		_draw_text_5x7_centered(img, subtitle, sw >> 1, 68, 1, sub_col)

	var tex := ImageTexture.create_from_image(img)
	_owned_textures.append(tex)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_track_mat(mat)

	var qm := QuadMesh.new()
	qm.size = panel_size
	qm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.position = Vector3(0.0, 0.0, 0.008)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	holder.add_child(mi)


# ==============================================================================
# 11. FAST ZERO-ALLOC 5x7 VIETNAMESE BITMAP RASTERIZER (FULL DIACRITICS, 0 EMOJI)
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
		var up_v: Variant = VN_LOWER_TO_UPPER.get(ch, ch)
		var up_ch: String = str(up_v)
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
		if mod == 1: # Đ crossbar
			for bi in range(4):
				_put_block(img, cx + (bi - 1) * sc, y0 + 3 * sc, sc, col)
		elif mod == 2: # circumflex ^
			_put_block(img, cx + 1 * sc, y0 - 1 * sc, sc, col)
			_put_block(img, cx + 2 * sc, y0 - 2 * sc, sc, col)
			_put_block(img, cx + 3 * sc, y0 - 1 * sc, sc, col)
			tone_y = y0 - 3 * sc
		elif mod == 3: # breve
			_put_block(img, cx + 1 * sc, y0 - 2 * sc, sc, col)
			_put_block(img, cx + 2 * sc, y0 - 1 * sc, sc, col)
			_put_block(img, cx + 3 * sc, y0 - 2 * sc, sc, col)
			tone_y = y0 - 3 * sc
		elif mod == 4: # horn
			_put_block(img, cx + 5 * sc, y0, sc, col)
			_put_block(img, cx + 5 * sc, y0 + sc, sc, col)

		if tone == 1: # acute
			_put_block(img, cx + 3 * sc, tone_y, sc, col)
			_put_block(img, cx + 4 * sc, tone_y - sc, sc, col)
		elif tone == 2: # grave
			_put_block(img, cx + 1 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 2 * sc, tone_y, sc, col)
		elif tone == 3: # hook
			_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 3 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 2 * sc, tone_y, sc, col)
		elif tone == 4: # tilde
			_put_block(img, cx + 1 * sc, tone_y, sc, col)
			_put_block(img, cx + 2 * sc, tone_y - sc, sc, col)
			_put_block(img, cx + 3 * sc, tone_y, sc, col)
		elif tone == 5: # dot below
			_put_block(img, cx + 2 * sc, y0 + 8 * sc, sc, col)

		cx += adv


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
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_put_px(img, cx + dx, cy + dy, col)
