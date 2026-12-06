extends Node3D
class_name LogisticsWarehouseInterior

## Walkable Military & Island Logistics Warehouse Interior ("Kho Hậu Cần & Tiếp Tế Trường Sa" — building_id: "logistics_warehouse", #30)
## V7.9.2 Wave 2 (20.0m x 14.0m x 5.2m, Metal iOS 30/60 FPS, <= 20 DC, ZERO LightmapGI, ZERO SubViewport, ZERO Emojis):
## - Standard InteriorManager isolation at Y = -180m (0 outdoor Draw Calls)
## - 3-Tier Industrial Steel Pallet Racking (West, East & North Reserve Bays) stocked via 2 MultiMeshInstance3D:
##   * WarehouseCargoCratesMM (rations, RO water packs, medical supplies, spare parts & mainland gift parcels)
##   * WarehouseFuelDrumsMM   (200L diesel DO drums, naval lubricant barrels & blue RO water carboys)
##   Reflecting live island stock/inventory from GameState & IslandLifeEvents!
## - Pure CPU ImageTexture Live Inventory Manifest Board (512x256 RGBA8, 0 SubViewport, 0 per-frame allocations)
## - Parked Yellow Electric Forklift & Loaded Pallet Staging Bay (SE) + DK1/15 Waterproof Packing Bench (NE)
## - 4 Interactive Stations + Exit Door:
##   * logistics_manifest_desk, inventory_inspection, resupply_grab, pack_dk1_crates, exit_door
## - 4 NPC Activity Slots:
##   * logistics_desk, crate_check_1, crate_check_2, forklift_bay
## - Max 1 soft-shadow OmniLight3D + 2 unshadowed industrial fill OmniLight3D + clean _exit_tree() teardown (0 ObjectDB leaks)

const ROOM_W: float = 20.0
const ROOM_D: float = 14.0
const ROOM_H: float = 5.20

const SPAWN_POS := Vector3(0.0, 0.08, 4.95)
const EXIT_DOOR_POS := Vector3(0.0, 1.15, 6.25)

const BOARD_W: int = 512
const BOARD_H: int = 256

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
}

var _building_id: String = "logistics_warehouse"
var _building_name: String = "Kho Hậu Cần & Tiếp Tế Trường Sa"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _life_events: Node = null
var _cmd_mgr: Node = null

# Owned materials & textures (cleanly released in _exit_tree -> 0 ObjectDB leaks!)
var _owned_materials: Array[Material] = []
var _owned_textures: Array[Texture2D] = []

# Strictly 11 shared static materials (each keeps uniform cast_shadow -> 11 batched DCs!)
var _m_floor: StandardMaterial3D = null
var _m_wall: StandardMaterial3D = null
var _m_dado: StandardMaterial3D = null
var _m_steel_blue: StandardMaterial3D = null
var _m_beam_orange: StandardMaterial3D = null
var _m_wood_pallet: StandardMaterial3D = null
var _m_yellow_safety: StandardMaterial3D = null
var _m_dark_metal: StandardMaterial3D = null
var _m_stainless: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_exit_green: StandardMaterial3D = null

# Animated ventilation fans (strictly 1 DC each, zero allocations in _process!)
var _ceiling_fans: Array[Node3D] = []

# Pure CPU 512x256 Live Warehouse Stock Board (0 SubViewport!)
var _board_bg: Image = null
var _board_img: Image = null
var _board_tex: ImageTexture = null
var _board_mat: StandardMaterial3D = null
var _board_mesh: MeshInstance3D = null

# Per-visit station state
var _manifest_logged_visit: bool = false
var _inspected_visit: bool = false
var _resupplied_visit: bool = false
var _dk1_packed_count: int = 0
var _dk1_rewarded_visit: bool = false


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_life_events = get_node_or_null("/root/IslandLifeEvents")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")

	_init_materials()
	_setup_lighting_and_environment()
	_build_warehouse_shell_and_trusses()
	_build_spawn_and_south_cargo_door()
	_build_three_tier_pallet_racks_and_stock()
	_build_manifest_desk_and_live_board()
	_build_inspection_resupply_and_dk1_stations()
	_build_electric_forklift_and_bay()
	_register_slots_and_interactables()
	_render_live_stock_board()

	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_signal("warehouse_stock_changed") and not _game_state.is_connected("warehouse_stock_changed", _on_warehouse_stock_changed):
			_game_state.connect("warehouse_stock_changed", _on_warehouse_stock_changed)
	if _cmd_mgr != null and is_instance_valid(_cmd_mgr):
		if _cmd_mgr.has_signal("logistics_mission_changed") and not _cmd_mgr.is_connected("logistics_mission_changed", _on_logistics_mission_changed):
			_cmd_mgr.connect("logistics_mission_changed", _on_logistics_mission_changed)

	# Batch all static geometry by (Material, cast_shadow) -> strictly <= 20 DC on Metal!
	WorldBuilderUtils.batch_static_meshes(self, 0.0)


func _on_warehouse_stock_changed(_stock_key: String, _new_val: int) -> void:
	_render_live_stock_board()


func _on_logistics_mission_changed(_state_dict: Dictionary) -> void:
	_render_live_stock_board()


func _exit_tree() -> void:
	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_signal("warehouse_stock_changed") and _game_state.is_connected("warehouse_stock_changed", _on_warehouse_stock_changed):
			_game_state.disconnect("warehouse_stock_changed", _on_warehouse_stock_changed)
	if _cmd_mgr != null and is_instance_valid(_cmd_mgr):
		if _cmd_mgr.has_signal("logistics_mission_changed") and _cmd_mgr.is_connected("logistics_mission_changed", _on_logistics_mission_changed):
			_cmd_mgr.disconnect("logistics_mission_changed", _on_logistics_mission_changed)
	if _board_mesh != null and is_instance_valid(_board_mesh):
		_board_mesh.material_override = null
		if _board_mesh.mesh is PrimitiveMesh:
			(_board_mesh.mesh as PrimitiveMesh).material = null
		_board_mesh.mesh = null
	_board_mesh = null
	if _board_mat != null:
		_board_mat.albedo_texture = null
		_board_mat.emission_texture = null
	for mat: Material in _owned_materials:
		if mat is StandardMaterial3D:
			var sm := mat as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_owned_materials.clear()
	_owned_textures.clear()
	_ceiling_fans.clear()
	_activity_slots.clear()
	_interactables.clear()

	_board_bg = null
	_board_img = null
	_board_tex = null
	_board_mat = null
	_m_floor = null
	_m_wall = null
	_m_dado = null
	_m_steel_blue = null
	_m_beam_orange = null
	_m_wood_pallet = null
	_m_yellow_safety = null
	_m_dark_metal = null
	_m_stainless = null
	_m_led_white = null
	_m_exit_green = null
	_spawn_point = null
	_game_state = null
	_life_events = null
	_cmd_mgr = null


func _process(delta: float) -> void:
	# Zero per-frame allocations!
	for i in range(_ceiling_fans.size()):
		var fan: Node3D = _ceiling_fans[i]
		if is_instance_valid(fan):
			fan.rotation.y += delta * 2.4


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


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func handle_interact(action_id: String, _player: Node = null) -> Dictionary:
	return trigger_room_interact(action_id)


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_door", "exit_to_island":
			return {
				"toast": "Bước ra khỏi Kho Hậu Cần & Tiếp Tế, trở lại Đảo Trường Sa Lớn.",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"logistics_manifest_desk":
			return _handle_manifest_desk()
		"inventory_inspection":
			return _handle_inventory_inspection()
		"resupply_grab":
			return _handle_resupply_grab()
		"pack_dk1_crates":
			return _handle_pack_dk1_crates()
		_:
			return {
				"toast": "Đã kiểm tra khu vực %s." % _building_name,
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _read_live_stock() -> Dictionary:
	var veg := 8
	var sea := 6
	var gifts := 5
	var meds := 3
	var day_n := 1
	var airlifts := 0
	var weather_vi := "Biển lặng"
	var stock_rations := 85
	var stock_water := 90
	var stock_fuel := 80
	var stock_med := 75
	var stock_building := 70
	var stock_school := 80
	var active_mission: Dictionary = {}
	var completed_hauls := 0
	if _game_state != null and is_instance_valid(_game_state):
		var inv_v: Variant = _game_state.get("inventory")
		if inv_v is Dictionary:
			var inv := inv_v as Dictionary
			veg = int(inv.get("fresh_veg", veg))
			sea = int(inv.get("seafood", sea))
			gifts = int(inv.get("mainland_gifts", gifts))
			meds = int(inv.get("med_kits", meds))
		var ws_v: Variant = null
		if _game_state.has_method("get_warehouse_stock_snapshot"):
			ws_v = _game_state.call("get_warehouse_stock_snapshot")
		else:
			ws_v = _game_state.get("warehouse_stock")
		if ws_v is Dictionary:
			var ws := ws_v as Dictionary
			stock_rations = clampi(int(ws.get("rations", stock_rations)), 0, 100)
			stock_water = clampi(int(ws.get("water", stock_water)), 0, 100)
			stock_fuel = clampi(int(ws.get("fuel", stock_fuel)), 0, 100)
			stock_med = clampi(int(ws.get("med_supplies", stock_med)), 0, 100)
			stock_building = clampi(int(ws.get("building_mat", stock_building)), 0, 100)
			stock_school = clampi(int(ws.get("school_culture", stock_school)), 0, 100)
		day_n = maxi(1, int(_game_state.get("day_count")))
		if _game_state.has_method("get_weather_label_vi"):
			weather_vi = str(_game_state.call("get_weather_label_vi"))
	if _life_events != null and is_instance_valid(_life_events):
		airlifts = int(_life_events.get("airlift_delivery_count"))
	if _cmd_mgr != null and is_instance_valid(_cmd_mgr):
		if _cmd_mgr.has_method("get_active_logistics_mission"):
			var am_v: Variant = _cmd_mgr.call("get_active_logistics_mission")
			if am_v is Dictionary:
				active_mission = am_v as Dictionary
		completed_hauls = maxi(0, int(_cmd_mgr.get("logistics_completed_count")))
	var rations_kg := int(round(float(stock_rations) * 32.0)) + veg * 20 + airlifts * 120
	var ro_water_l := int(round(float(stock_water) * 220.0)) + airlifts * 400
	var diesel_l := int(round(float(stock_fuel) * 190.0)) + airlifts * 300
	var spare_kits := int(round(float(stock_building) * 0.72)) + airlifts * 4
	return {
		"veg": veg,
		"sea": sea,
		"gifts": gifts,
		"meds": meds,
		"stock_rations": stock_rations,
		"stock_water": stock_water,
		"stock_fuel": stock_fuel,
		"stock_med": stock_med,
		"stock_building": stock_building,
		"stock_school": stock_school,
		"rations_kg": rations_kg,
		"ro_water_l": ro_water_l,
		"diesel_l": diesel_l,
		"spare_kits": spare_kits,
		"day": day_n,
		"airlifts": airlifts,
		"weather": weather_vi,
		"active_mission": active_mission,
		"completed_hauls": completed_hauls,
	}


func _handle_manifest_desk() -> Dictionary:
	var st := _read_live_stock()
	var p_delta := 0.0
	var bonus := ""
	if not _manifest_logged_visit:
		_manifest_logged_visit = true
		p_delta = 1.0
		bonus = " (+1 Uy tín)"

	var stock_summary := "Lương %d%% · Nước %d%% · Dầu %d%% · Y tế %d%% · KT %d%% · VH %d%%" % [
		int(st["stock_rations"]),
		int(st["stock_water"]),
		int(st["stock_fuel"]),
		int(st["stock_med"]),
		int(st["stock_building"]),
		int(st["stock_school"]),
	]

	var active_m: Dictionary = st.get("active_mission", {}) as Dictionary
	var toast_msg := ""
	if active_m.is_empty():
		if _cmd_mgr != null and is_instance_valid(_cmd_mgr) and _cmd_mgr.has_method("start_logistics_mission"):
			var res_v: Variant = _cmd_mgr.call("start_logistics_mission", "")
			if res_v is Dictionary:
				var res := res_v as Dictionary
				if bool(res.get("ok", false)):
					var m_title := str(res.get("title", "Vận chuyển hậu cần"))
					var m_pickup := str(res.get("pickup_name", "điểm lấy hàng"))
					var m_dropoff := str(res.get("dropoff_name", "điểm giao hàng"))
					toast_msg = "[ĐIỀU PHỐI KHO · CẤP LỆNH KAMAZ] %s (%s -> %s) · Tồn kho: %s.%s" % [
						m_title, m_pickup, m_dropoff, stock_summary, bonus
					]
				else:
					toast_msg = "[SỔ KHO · NGÀY %d] %s | %s%s" % [
						int(st["day"]), stock_summary, str(res.get("toast", "")), bonus
					]
		if toast_msg.is_empty():
			toast_msg = "[SỔ KHO HẬU CẦN · NGÀY %d] %s | Đã nhận %d chuyến C-295M.%s" % [
				int(st["day"]), stock_summary, int(st["airlifts"]), bonus
			]
	else:
		var stage := str(active_m.get("stage", "TO_PICKUP"))
		var cargo := str(active_m.get("cargo_label", "vật tư hậu cần"))
		var pickup_n := str(active_m.get("pickup_name", "điểm tập kết"))
		var dropoff_n := str(active_m.get("dropoff_name", "điểm bàn giao"))
		var progress_vi := (
			"Chờ xe KamAZ-65224 tới %s xếp '%s'" % [pickup_n, cargo]
			if stage == "TO_PICKUP"
			else "Xe KamAZ-65224 đang chở '%s' -> giao tới %s" % [cargo, dropoff_n]
		)
		toast_msg = "[ĐIỀU PHỐI KHO · ĐANG CHẠY TUYẾN] %s | Tồn kho: %s.%s" % [
			progress_vi, stock_summary, bonus
		]

	_render_live_stock_board()
	return {
		"toast": toast_msg,
		"modal": "",
		"stamina_delta": 0.0,
		"prestige_delta": p_delta,
		"morale_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_inventory_inspection() -> Dictionary:
	var st := _read_live_stock()
	var p_delta := 0.0
	var m_delta := 0.0
	var bonus := ""
	if not _inspected_visit:
		_inspected_visit = true
		p_delta = 1.0
		m_delta = 2.0
		bonus = " (+1 Uy tín · +2 Quân Dân)"
	_render_live_stock_board()
	return {
		"toast": "[KIỂM KÊ KHO 3 TẦNG] Lương khô & gạo khô ráo (%dkg), bồn nước RO tinh khiết (%dL), phuy dầu DO niêm phong kín (%dL), %d bộ phụ tùng kỹ thuật sẵn sàng!%s" % [
			int(st["rations_kg"]), int(st["ro_water_l"]), int(st["diesel_l"]), int(st["spare_kits"]), bonus
		],
		"modal": "",
		"stamina_delta": 4.0,
		"prestige_delta": p_delta,
		"morale_delta": m_delta,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_resupply_grab() -> Dictionary:
	if _resupplied_visit:
		return {
			"toast": "[TIẾP TẾ CÁ NHÂN] Thủ Trưởng đã nhận đủ khẩu phần, nước RO & túi quân y cho ca trực hôm nay (+10 Thể lực).",
			"modal": "",
			"stamina_delta": 10.0,
			"buff_name": "Hậu cần sung túc",
			"portal_target": "",
		}
	_resupplied_visit = true
	if _game_state != null and is_instance_valid(_game_state) and _game_state.has_method("add_inventory"):
		_game_state.call("add_inventory", "med_kits", 1)
		_game_state.call("add_inventory", "fresh_veg", 1)
	_render_live_stock_board()
	return {
		"toast": "[TIẾP TẾ NHANH] Đã lấy 1 Túi Quân Y, 1 phần Rau Xanh & nước ngọt RO từ giá dự phòng (+20 Thể lực · Hậu cần sung túc)!",
		"modal": "",
		"stamina_delta": 20.0,
		"prestige_delta": 0.0,
		"morale_delta": 1.0,
		"buff_name": "Hậu cần sung túc",
		"portal_target": "",
	}


func _handle_pack_dk1_crates() -> Dictionary:
	_dk1_packed_count += 1
	var p_delta := 0.0
	var m_delta := 0.0
	var bonus := ""
	if not _dk1_rewarded_visit:
		_dk1_rewarded_visit = true
		p_delta = 2.0
		m_delta = 3.0
		if _game_state != null and is_instance_valid(_game_state) and _game_state.has_method("add_inventory"):
			_game_state.call("add_inventory", "mainland_gifts", 1)
		bonus = " (+1 Kiện Quà · +2 Uy tín · +3 Quân Dân)"
	_render_live_stock_board()
	return {
		"toast": "[ĐÓNG GÓI TIẾP TẾ DK1/15] Đã buộc đai & chống thấm Kiện Hàng #%d (lương khô, nước RO, thuốc men, phụ tùng) sẵn sàng cẩu lên VN-8618 / HQ-571!%s" % [
			_dk1_packed_count, bonus
		],
		"modal": "",
		"stamina_delta": -2.0,
		"prestige_delta": p_delta,
		"morale_delta": m_delta,
		"buff_name": "",
		"portal_target": "",
	}


# ==============================================================================
# MATERIALS & LIGHTING (ZERO LightmapGI, 1 Soft-Shadow OmniLight + 2 Fill)
# ==============================================================================
func _track_mat(m: StandardMaterial3D) -> StandardMaterial3D:
	_owned_materials.append(m)
	return m


func _init_materials() -> void:
	_m_floor = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.76, 0.79, 0.81), Vector3(0.42, 0.42, 0.42), 0.46, 0.44))
	_m_wall = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.93, 0.91, 0.85), Vector3(0.32, 0.32, 0.32), 0.24, 0.88))
	_m_dado = _track_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.56, 0.62, 0.66), Vector3(0.55, 0.55, 0.55), 0.34, 0.64))
	_m_steel_blue = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.16, 0.34, 0.56), Vector3(0.50, 0.50, 0.50), 0.32, 0.42, 0.45))
	_m_beam_orange = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.92, 0.42, 0.10), Vector3(0.55, 0.55, 0.55), 0.24, 0.42, 0.22))
	_m_wood_pallet = _track_mat(InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.78, 0.60, 0.38), Vector3(0.60, 0.60, 0.60), 0.52, 0.76))
	_m_yellow_safety = _track_mat(InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.96, 0.76, 0.14), Vector3(0.55, 0.55, 0.55), 0.22, 0.40, 0.14))
	_m_dark_metal = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.16, 0.19, 0.23), Vector3(0.60, 0.60, 0.60), 0.28, 0.46, 0.38))
	_m_stainless = _track_mat(InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.74, 0.78, 0.82), Vector3(0.65, 0.65, 0.65), 0.22, 0.30, 0.72))
	_m_led_white = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.97, 0.99, 1.0), Color(0.94, 0.98, 1.0), 2.3))
	_m_exit_green = _track_mat(InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.42), 2.0))


func _setup_lighting_and_environment() -> void:
	var env := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.72, 0.80, 0.86),
		Color(0.94, 0.96, 0.98),
		0.56,
		0.24,
		0.05
	)
	if env != null and env.environment != null:
		env.environment.ambient_light_energy = 0.56
		env.environment.ambient_light_color = Color(0.94, 0.96, 0.98)

	# 1 Primary Soft-Shadow Overhead High-Bay OmniLight3D + 2 Bright Unshadowed Aisle Fill Lights (<= 2 shadow lights!)
	InteriorVisualUtils.add_shadow_omni_light(
		self,
		Vector3(0.0, ROOM_H - 0.65, 0.25),
		Color(0.98, 0.98, 0.96),
		1.85,
		22.0,
		2.0,
		1.06
	)
	InteriorVisualUtils.add_fill_omni_light(self, Vector3(-5.8, ROOM_H - 0.80, -0.50), Color(0.96, 0.98, 1.0), 1.12, 18.0, 1.05)
	InteriorVisualUtils.add_fill_omni_light(self, Vector3( 5.8, ROOM_H - 0.80, -0.50), Color(0.96, 0.98, 1.0), 1.12, 18.0, 1.05)


# ==============================================================================
# 1. WAREHOUSE SHELL (20m x 14m x 5.2m), STEEL ROOF TRUSSES & SAFETY AISLE
# ==============================================================================
func _build_warehouse_shell_and_trusses() -> void:
	var hw := ROOM_W * 0.5 # 10.0
	var hd := ROOM_D * 0.5 # 7.0
	var wt := 0.45

	# Sealed floor (top Y = 0.0), ceiling & 4 perimeter walls (all cast_shadow=false for clean 1-DC m_wall & m_floor!)
	InteriorVisualUtils.add_box(self, Vector3(0.0, -0.25, 0.0), Vector3(ROOM_W + 1.0, 0.50, ROOM_D + 1.0), _m_floor, true, false, "Floor")
	InteriorVisualUtils.add_box(self, Vector3(0.0, ROOM_H + 0.22, 0.0), Vector3(ROOM_W + 1.0, 0.44, ROOM_D + 1.0), _m_wall, true, false, "Ceiling")
	InteriorVisualUtils.add_box(self, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + 1.0, ROOM_H + 0.6, wt), _m_wall, true, false, "WallNorth")
	InteriorVisualUtils.add_box(self, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + 1.0, ROOM_H + 0.6, wt), _m_wall, true, false, "WallSouth")
	InteriorVisualUtils.add_box(self, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H + 0.6, ROOM_D + 1.0), _m_wall, true, false, "WallWest")
	InteriorVisualUtils.add_box(self, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H + 0.6, ROOM_D + 1.0), _m_wall, true, false, "WallEast")

	# Industrial slate lower wall dado (Y = 0..1.35m)
	InteriorVisualUtils.add_box(self, Vector3(0.0, 0.68, -hd + 0.025), Vector3(ROOM_W - 0.1, 1.36, 0.05), _m_dado, false, false)
	InteriorVisualUtils.add_box(self, Vector3(0.0, 0.68,  hd - 0.025), Vector3(ROOM_W - 0.1, 1.36, 0.05), _m_dado, false, false)
	InteriorVisualUtils.add_box(self, Vector3(-hw + 0.025, 0.68, 0.0), Vector3(0.05, 1.36, ROOM_D - 0.1), _m_dado, false, false)
	InteriorVisualUtils.add_box(self, Vector3( hw - 0.025, 0.68, 0.0), Vector3(0.05, 1.36, ROOM_D - 0.1), _m_dado, false, false)

	# 4 Steel Overhead Portal Roof Trusses + Longitudinal Purlins + High-Bay LED Luminaires
	for tz: float in [-4.5, -1.5, 1.5, 4.5]:
		InteriorVisualUtils.add_box(self, Vector3(0.0, ROOM_H - 0.22, tz), Vector3(ROOM_W - 0.2, 0.28, 0.22), _m_steel_blue, false, true)
		InteriorVisualUtils.add_box(self, Vector3(-hw + 0.16, ROOM_H * 0.5, tz), Vector3(0.24, ROOM_H, 0.24), _m_steel_blue, true, true)
		InteriorVisualUtils.add_box(self, Vector3( hw - 0.16, ROOM_H * 0.5, tz), Vector3(0.24, ROOM_H, 0.24), _m_steel_blue, true, true)
		for lx: float in [-5.4, 0.0, 5.4]:
			InteriorVisualUtils.add_box(self, Vector3(lx, ROOM_H - 0.42, tz), Vector3(1.45, 0.08, 0.34), _m_dark_metal, false, false)
			InteriorVisualUtils.add_box(self, Vector3(lx, ROOM_H - 0.47, tz), Vector3(1.32, 0.04, 0.26), _m_led_white, false, false)

	# Yellow Industrial Safety Lane Markings bordering wide 4.4m central forklift boulevard & SE forklift bay!
	InteriorVisualUtils.add_box(self, Vector3(-2.35, 0.006, 0.55), Vector3(0.12, 0.012, 11.4), _m_yellow_safety, false, true)
	InteriorVisualUtils.add_box(self, Vector3( 2.35, 0.006, 0.55), Vector3(0.12, 0.012, 11.4), _m_yellow_safety, false, true)
	InteriorVisualUtils.add_box(self, Vector3( 5.85, 0.006, 2.55), Vector3(6.80, 0.012, 0.12), _m_yellow_safety, false, true)
	InteriorVisualUtils.add_box(self, Vector3( 5.85, 0.006, 6.25), Vector3(6.80, 0.012, 0.12), _m_yellow_safety, false, true)

	# 2 Wide Clerestory High Sky-Daylight Windows (West & East upper walls, shared ShaderMaterial, 0 extra curtains/sunbeams)
	for side: float in [-1.0, 1.0]:
		var wx := (hw - 0.04) * side
		var qm := QuadMesh.new()
		qm.size = Vector2(9.60, 0.92)
		qm.material = InteriorVisualUtils.get_scenic_window_mat(2)
		var wmi := MeshInstance3D.new()
		wmi.name = "ClerestoryDaylight_%s" % ("East" if side > 0.0 else "West")
		wmi.set_meta("no_batch", true)
		wmi.mesh = qm
		wmi.position = Vector3(wx, 4.18, 0.0)
		wmi.rotation.y = -PI * 0.5 if side > 0.0 else PI * 0.5
		wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wmi)
		InteriorVisualUtils.add_box(self, Vector3(wx - side * 0.04, 4.66, 0.0), Vector3(0.10, 0.08, 9.75), _m_steel_blue, false, true)
		InteriorVisualUtils.add_box(self, Vector3(wx - side * 0.04, 3.70, 0.0), Vector3(0.10, 0.08, 9.75), _m_steel_blue, false, true)

	# 2 Merged-Blade Industrial Ceiling Fans (strictly 1 DC each, no_batch=true on rotor!)
	_ceiling_fans.append(_build_batched_ceiling_fan(Vector3(0.0, ROOM_H, -1.50)))
	_ceiling_fans.append(_build_batched_ceiling_fan(Vector3(0.0, ROOM_H,  2.65)))


func _build_spawn_and_south_cargo_door() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = SPAWN_POS
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	var hd := ROOM_D * 0.5
	# Wide Heavy Double-Leaf Steel Industrial Cargo Door (3.4m x 3.2m) matching exterior LogisticsWarehouse
	InteriorVisualUtils.add_box(self, Vector3(0.0, 1.66, hd - 0.08), Vector3(3.64, 3.32, 0.18), _m_steel_blue, false, true, "ExitCargoDoorFrame")
	InteriorVisualUtils.add_box(self, Vector3(-0.82, 1.58, hd - 0.14), Vector3(1.56, 3.12, 0.08), _m_dado, false, false)
	InteriorVisualUtils.add_box(self, Vector3( 0.82, 1.58, hd - 0.14), Vector3(1.56, 3.12, 0.08), _m_dado, false, false)
	# Steel push bars, hazard bollards flanking entrance & glowing green EXIT sign above door
	InteriorVisualUtils.add_box(self, Vector3(-0.82, 1.15, hd - 0.20), Vector3(0.95, 0.06, 0.06), _m_stainless, false, false)
	InteriorVisualUtils.add_box(self, Vector3( 0.82, 1.15, hd - 0.20), Vector3(0.95, 0.06, 0.06), _m_stainless, false, false)
	InteriorVisualUtils.add_box(self, Vector3(0.0, 3.55, hd - 0.12), Vector3(1.12, 0.26, 0.08), _m_exit_green, false, false)
	for bx: float in [-2.15, 2.15]:
		InteriorVisualUtils.add_cyl(self, Vector3(bx, 0.45, hd - 0.42), 0.10, 0.10, 0.90, _m_yellow_safety, true, true, 10)
		InteriorVisualUtils.add_cyl(self, Vector3(bx, 0.72, hd - 0.42), 0.105, 0.105, 0.14, _m_dark_metal, false, false, 10)


# ==============================================================================
# 2. 3-TIER STEEL PALLET RACKING + MULTIMESH CARGO CRATES & FUEL DRUMS (2 DCs!)
# ==============================================================================
func _build_three_tier_pallet_racks_and_stock() -> void:
	var live_st := _read_live_stock()
	var crate_xforms: Array[Transform3D] = []
	var crate_cols := PackedColorArray()
	var drum_xforms: Array[Transform3D] = []
	var drum_cols := PackedColorArray()

	# Cargo color identities:
	#   Rations (olive/khaki), RO Water (sky cyan-blue), Medicine (crisp white-mint),
	#   Spare Parts (slate/amber), Mainland Gifts (warm cardboard/terracotta)
	var c_ration_a := Color(0.32, 0.42, 0.24)
	var c_ration_b := Color(0.56, 0.48, 0.30)
	var c_ro_water := Color(0.24, 0.68, 0.92)
	var c_medicine := Color(0.92, 0.96, 0.97)
	var c_spare_a := Color(0.42, 0.48, 0.54)
	var c_spare_b := Color(0.84, 0.58, 0.18)
	var c_gift_box := Color(0.76, 0.54, 0.34)
	var c_drum_navy := Color(0.14, 0.34, 0.58)
	var c_drum_olive := Color(0.26, 0.38, 0.24)
	var c_drum_red := Color(0.82, 0.20, 0.18)
	var c_drum_yel := Color(0.92, 0.74, 0.16)

	# Build 3-tier industrial pallet racks along West wall (X = -8.65, 3 bays Z = -3.8, 0.0, +3.8)
	# and East wall (X = +8.65, 2 bays Z = -3.6, +0.2; SE kept open for Forklift Bay!)
	var west_bays: Array[float] = [-3.80, 0.0, 3.80]
	for bi in range(west_bays.size()):
		var bz: float = west_bays[bi]
		_build_rack_bay(Vector3(-8.55, 0.0, bz), 1.48, 3.30, 3.85)
		_populate_rack_bay_cargo(
			Vector3(-8.55, 0.0, bz), 3.30, bi,
			crate_xforms, crate_cols, drum_xforms, drum_cols,
			c_ration_a, c_ration_b, c_ro_water, c_medicine, c_spare_a, c_spare_b, c_gift_box,
			c_drum_navy, c_drum_olive, c_drum_yel, c_drum_red
		)

	var east_bays: Array[float] = [-3.60, 0.15]
	for bi in range(east_bays.size()):
		var bz: float = east_bays[bi]
		_build_rack_bay(Vector3(8.55, 0.0, bz), 1.48, 3.30, 3.85)
		_populate_rack_bay_cargo(
			Vector3(8.55, 0.0, bz), 3.30, bi + 3,
			crate_xforms, crate_cols, drum_xforms, drum_cols,
			c_ration_a, c_ration_b, c_ro_water, c_medicine, c_spare_a, c_spare_b, c_gift_box,
			c_drum_navy, c_drum_olive, c_drum_yel, c_drum_red
		)

	# Mid-West Reserve Floor Pallets (RO water & Rations, scaled to live stock!)
	var extra_veg_crates := clampi(int(live_st["veg"]), 2, 12)
	var extra_med_crates := clampi(int(live_st["meds"]) + 2, 2, 10)
	_build_floor_pallet(Vector3(-5.90, 0.0, 4.45), Vector3(1.35, 0.14, 1.35))
	for ci in range(mini(extra_veg_crates, 6)):
		var lx := -0.34 + float(ci % 2) * 0.66
		var lz := -0.32 + float((ci >> 1) % 2) * 0.64
		var ly := 0.14 + float(ci >> 2) * 0.44 + 0.22
		crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.56, 0.42, 0.56)), Vector3(-5.90 + lx, ly, 4.45 + lz)))
		crate_cols.append(c_ration_a if ci % 2 == 0 else c_ro_water)

	# Bunded Fuel Drum Spill Pallet in SW reserve zone (-5.90, 0.0, -3.55)
	_build_floor_pallet(Vector3(-5.95, 0.0, -3.55), Vector3(1.50, 0.16, 1.50))
	for dx_i: float in [-0.36, 0.36]:
		for dz_i: float in [-0.36, 0.36]:
			drum_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.58, 0.90, 0.58)), Vector3(-5.95 + dx_i, 0.16 + 0.45, -3.55 + dz_i)))
			drum_cols.append(c_drum_navy if dx_i < 0.0 else (c_drum_red if dz_i < 0.0 else c_drum_yel))

	# Mid-East Quick Resupply Pallet shifted +0.06m East (5.65 -> 5.71) cleanly clear of ResupplyCounter!
	var resup_pallet_x := 5.71
	_build_floor_pallet(Vector3(resup_pallet_x, 0.0, 0.25), Vector3(1.35, 0.14, 1.55))
	for mi in range(mini(extra_med_crates, 6)):
		var mx := -0.28 + float(mi % 2) * 0.58
		var mz := -0.40 + float((mi >> 1) % 3) * 0.40
		crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.48, 0.38, 0.34)), Vector3(resup_pallet_x + mx, 0.14 + 0.19, 0.25 + mz)))
		crate_cols.append(c_medicine if mi % 2 == 0 else c_ration_b)

	# DK1/15 Waterproof Staged Cargo Crates on NE Packing Pallet (4.25, 0.0, -5.55)
	_build_floor_pallet(Vector3(4.25, 0.0, -5.65), Vector3(1.65, 0.14, 1.15))
	for di in range(4):
		var dkx := 4.25 - 0.42 + float(di % 2) * 0.84
		var dky := 0.14 + 0.24 + float(di >> 1) * 0.46
		crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.72, 0.44, 0.86)), Vector3(dkx, dky, -5.65)))
		crate_cols.append(c_gift_box if di % 2 == 0 else c_spare_b)

	# Loaded Staging Pallet on Electric Forklift Forks (SE Bay, X=6.05, Z=4.35)
	crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.56, 0.44, 0.56)), Vector3(5.78, 0.54, 4.10)))
	crate_cols.append(c_ro_water)
	crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.56, 0.44, 0.56)), Vector3(5.78, 0.54, 4.68)))
	crate_cols.append(c_ration_a)
	crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.54, 0.38, 0.54)), Vector3(5.78, 0.95, 4.38)))
	crate_cols.append(c_medicine)

	_create_colored_box_multimesh("WarehouseCargoCratesMM", crate_xforms, crate_cols, 0.62)
	_create_colored_cyl_multimesh("WarehouseFuelDrumsMM", drum_xforms, drum_cols, 0.34, 0.42)


func _build_rack_bay(center: Vector3, depth_x: float, len_z: float, rack_h: float) -> void:
	# 3-Tier Heavy Industrial Pallet Racking (Blue Steel Uprights + Safety-Orange Load Beams + Timber Decking)
	var hx := depth_x * 0.5
	var hz := len_z * 0.5
	# Pure physics collider (NO MeshInstance3D!) so player/NPCs never snag on beams and batcher never merges it
	var col_body := StaticBody3D.new()
	col_body.name = "PalletRackCollider"
	col_body.position = center + Vector3(0.0, rack_h * 0.5, 0.0)
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	var col_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(depth_x, rack_h, len_z)
	col_shape.shape = box_shape
	col_body.add_child(col_shape)
	add_child(col_body)
	for ux: float in [-hx + 0.06, hx - 0.06]:
		for uz: float in [-hz + 0.06, hz - 0.06]:
			InteriorVisualUtils.add_box(self, center + Vector3(ux, rack_h * 0.5, uz), Vector3(0.10, rack_h, 0.10), _m_steel_blue, false, true)
	# 3 Tier Horizontal Load Beams (Y = 0.22, 1.52, 2.82) + Slatted Timber Pallets
	for ty: float in [0.22, 1.52, 2.82]:
		InteriorVisualUtils.add_box(self, center + Vector3(-hx + 0.06, ty, 0.0), Vector3(0.08, 0.12, len_z - 0.04), _m_beam_orange, false, false)
		InteriorVisualUtils.add_box(self, center + Vector3( hx - 0.06, ty, 0.0), Vector3(0.08, 0.12, len_z - 0.04), _m_beam_orange, false, false)
		for pz: float in [-0.82, 0.82]:
			InteriorVisualUtils.add_box(self, center + Vector3(0.0, ty + 0.09, pz), Vector3(depth_x - 0.12, 0.10, 1.38), _m_wood_pallet, false, true)


func _populate_rack_bay_cargo(
	center: Vector3,
	len_z: float,
	bay_seed: int,
	crate_xforms: Array[Transform3D],
	crate_cols: PackedColorArray,
	drum_xforms: Array[Transform3D],
	drum_cols: PackedColorArray,
	c_rat_a: Color,
	c_rat_b: Color,
	c_ro: Color,
	c_med: Color,
	c_sp_a: Color,
	c_sp_b: Color,
	c_gift: Color,
	c_d_navy: Color,
	c_d_olive: Color,
	c_d_yel: Color,
	c_d_red: Color
) -> void:
	var tier_ys: Array[float] = [0.36, 1.66, 2.96]
	var crate_palette: Array[Color] = [c_rat_a, c_ro, c_med, c_rat_b, c_sp_a, c_gift, c_sp_b]
	var drum_palette: Array[Color] = [c_d_navy, c_d_olive, c_ro, c_d_yel, c_d_red]
	for ti in range(tier_ys.size()):
		var base_y: float = tier_ys[ti]
		for slot_i in range(4):
			var sz_pos := center.z - (len_z * 0.36) + float(slot_i) * (len_z * 0.24)
			var is_drum := (ti == 0 and ((bay_seed + slot_i) % 3 == 0))
			if is_drum:
				for dx_off: float in [-0.28, 0.28]:
					var dh := 0.82
					drum_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.50, dh, 0.50)), Vector3(center.x + dx_off, base_y + dh * 0.5, sz_pos)))
					drum_cols.append(drum_palette[(bay_seed * 3 + slot_i + (1 if dx_off > 0.0 else 0)) % drum_palette.size()])
			else:
				var cw := 0.92 + float((bay_seed + ti + slot_i) % 2) * 0.14
				var ch := 0.64 + float((bay_seed + ti * 2 + slot_i) % 3) * 0.12
				var cd := 0.62
				var col: Color = crate_palette[(bay_seed * 2 + ti * 3 + slot_i) % crate_palette.size()]
				crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(cw, ch, cd)), Vector3(center.x, base_y + ch * 0.5, sz_pos)))
				crate_cols.append(col)
				# Stacked smaller secondary carton atop lower/mid tiers
				if ti < 2 and (bay_seed + slot_i) % 2 == 0:
					var sh := 0.30
					crate_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(cw * 0.72, sh, cd * 0.78)), Vector3(center.x, base_y + ch + sh * 0.5, sz_pos)))
					crate_cols.append(crate_palette[(bay_seed + ti + slot_i + 2) % crate_palette.size()])


func _build_floor_pallet(pos: Vector3, sz: Vector3) -> void:
	InteriorVisualUtils.add_box(self, pos + Vector3(0.0, sz.y * 0.5, 0.0), sz, _m_wood_pallet, true, true)


# ==============================================================================
# 3. NORTH MANIFEST DESK + LIVE CPU INVENTORY BOARD (512x256, 0 SubViewport!)
# ==============================================================================
func _build_manifest_desk_and_live_board() -> void:
	var hd := ROOM_D * 0.5
	# Official Framed Warehouse Banner ("signs/sign_logistics.png") high on North Wall Center
	InteriorVisualUtils.add_framed_artwork(
		self, Vector3(0.0, 4.25, -hd + 0.04), 0.0, Vector2(3.80, 0.95),
		"signs/sign_logistics.png", _m_dark_metal, 0.06
	)

	# Live CPU 512x256 Electronic Logistics Manifest & Stock Board on North Wall Center (below banner!)
	InteriorVisualUtils.add_box(self, Vector3(0.0, 2.48, -hd + 0.07), Vector3(3.76, 1.92, 0.12), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(self, Vector3(0.0, 3.45, -hd + 0.09), Vector3(3.80, 0.05, 0.14), _m_yellow_safety, false, true)
	InteriorVisualUtils.add_box(self, Vector3(0.0, 1.51, -hd + 0.09), Vector3(3.80, 0.05, 0.14), _m_steel_blue, false, true)

	_board_bg = _build_stock_board_template()
	_board_img = Image.create(BOARD_W, BOARD_H, false, Image.FORMAT_RGBA8)
	_board_img.copy_from(_board_bg)
	_board_tex = ImageTexture.create_from_image(_board_img)
	_owned_textures.append(_board_tex)

	_board_mat = StandardMaterial3D.new()
	_board_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_board_mat.albedo_color = Color.WHITE
	_board_mat.albedo_texture = _board_tex
	_board_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_track_mat(_board_mat)

	var qm := QuadMesh.new()
	qm.size = Vector2(3.56, 1.76)
	qm.material = _board_mat
	var bmi := MeshInstance3D.new()
	bmi.name = "LiveLogisticsBoard_Quad"
	bmi.set_meta("no_batch", true)
	bmi.mesh = qm
	bmi.position = Vector3(0.0, 2.48, -hd + 0.145)
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bmi)
	_board_mesh = bmi

	# Quartermaster Logistics Manifest Desk (NW-North: -2.60, 0.0, -4.65)
	var desk := Vector3(-2.60, 0.0, -4.65)
	InteriorVisualUtils.add_box(self, desk + Vector3(0.0, 0.76, 0.0), Vector3(2.20, 0.07, 0.92), _m_wood_pallet, true, true, "ManifestDesk")
	InteriorVisualUtils.add_box(self, desk + Vector3(-0.88, 0.38, 0.0), Vector3(0.38, 0.76, 0.84), _m_steel_blue, true, true)
	InteriorVisualUtils.add_box(self, desk + Vector3( 0.88, 0.38, 0.0), Vector3(0.38, 0.76, 0.84), _m_steel_blue, true, true)
	# Desktop PC monitor, manifest binder, VHF radio & quartermaster chair behind desk
	InteriorVisualUtils.add_box(self, desk + Vector3(-0.48, 0.98, -0.18), Vector3(0.52, 0.34, 0.05), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(self, desk + Vector3(-0.48, 0.83, -0.18), Vector3(0.10, 0.10, 0.08), _m_stainless, false, false)
	InteriorVisualUtils.add_box(self, desk + Vector3( 0.30, 0.82,  0.08), Vector3(0.44, 0.04, 0.32), _m_beam_orange, false, false)
	InteriorVisualUtils.add_box(self, desk + Vector3( 0.82, 0.88, -0.10), Vector3(0.18, 0.14, 0.16), _m_dark_metal, false, false)
	InteriorVisualUtils.add_cyl(self, desk + Vector3( 0.86, 1.04, -0.12), 0.008, 0.008, 0.22, _m_stainless, false, false, 8)
	_build_industrial_chair(desk + Vector3(0.0, 0.0, -0.80), PI)


func _build_inspection_resupply_and_dk1_stations() -> void:
	# 1. Mid-West Quality & Stock Inspection Table + Platform Pallet Scale (X = -4.85, Z = 0.25)
	var insp := Vector3(-4.85, 0.0, 0.25)
	InteriorVisualUtils.add_box(self, insp + Vector3(0.0, 0.84, 0.0), Vector3(1.20, 0.06, 1.95), _m_stainless, true, false, "InspectionBench")
	for lx: float in [-0.50, 0.50]:
		for lz: float in [-0.84, 0.84]:
			InteriorVisualUtils.add_box(self, insp + Vector3(lx, 0.42, lz), Vector3(0.06, 0.84, 0.06), _m_steel_blue, false, true)
	# Digital pallet weighing scale directly beside inspection table
	InteriorVisualUtils.add_box(self, insp + Vector3(0.0, 0.08, -1.55), Vector3(1.10, 0.16, 1.10), _m_stainless, true, false)
	InteriorVisualUtils.add_box(self, insp + Vector3(-0.48, 0.72, -1.55), Vector3(0.08, 1.24, 0.08), _m_steel_blue, false, true)
	InteriorVisualUtils.add_box(self, insp + Vector3(-0.44, 1.36, -1.55), Vector3(0.14, 0.24, 0.34), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(self, insp + Vector3(-0.36, 1.38, -1.55), Vector3(0.02, 0.14, 0.24), _m_exit_green, false, false)

	# 2. Mid-East Quick Resupply Station Signpost & Shelf Header (X = 4.60, Z = 0.25)
	var resup := Vector3(4.60, 0.0, 0.25)
	InteriorVisualUtils.add_box(self, resup + Vector3(0.0, 0.46, 0.0), Vector3(0.84, 0.92, 1.65), _m_steel_blue, true, true, "ResupplyCounter")
	InteriorVisualUtils.add_box(self, resup + Vector3(0.0, 0.94, 0.0), Vector3(0.90, 0.05, 1.72), _m_wood_pallet, false, true)
	InteriorVisualUtils.add_box(self, resup + Vector3(0.0, 1.07, -0.35), Vector3(0.46, 0.22, 0.34), _m_led_white, false, false)
	InteriorVisualUtils.add_box(self, resup + Vector3(0.0, 1.07,  0.35), Vector3(0.44, 0.20, 0.36), _m_beam_orange, false, false)

	# 3. North-East DK1/15 Waterproof Resupply Packing Workbench (X = 4.25, Z = -4.25)
	var dk1 := Vector3(4.25, 0.0, -4.25)
	InteriorVisualUtils.add_box(self, dk1 + Vector3(0.0, 0.86, 0.0), Vector3(2.30, 0.08, 1.02), _m_wood_pallet, true, true, "DK1PackingBench")
	for lx: float in [-1.04, 1.04]:
		for lz: float in [-0.42, 0.42]:
			InteriorVisualUtils.add_box(self, dk1 + Vector3(lx, 0.43, lz), Vector3(0.08, 0.86, 0.08), _m_steel_blue, false, true)
	# Waterproof strapping roll, yellow ratchet straps & DK1/15 stencil clipboard on bench
	InteriorVisualUtils.add_cyl(self, dk1 + Vector3(-0.78, 1.02, -0.18), 0.16, 0.16, 0.18, _m_yellow_safety, false, true, 12).rotation.x = PI * 0.5
	InteriorVisualUtils.add_box(self, dk1 + Vector3(0.24, 1.08, 0.0), Vector3(0.68, 0.36, 0.54), _m_steel_blue, false, true)
	InteriorVisualUtils.add_box(self, dk1 + Vector3(0.24, 1.08, 0.0), Vector3(0.71, 0.06, 0.57), _m_yellow_safety, false, true)


func _build_electric_forklift_and_bay() -> void:
	# Parked Yellow Industrial Electric Forklift in South-East Loading Bay (X = 7.10, Z = 4.35, facing West -X toward loaded pallet!)
	var fk := Node3D.new()
	fk.name = "WarehouseElectricForklift"
	fk.position = Vector3(7.10, 0.0, 4.35)
	add_child(fk)

	# Main yellow counterweight body + engine hood
	InteriorVisualUtils.add_box(fk, Vector3(0.32, 0.62, 0.0), Vector3(1.68, 0.72, 1.18), _m_yellow_safety, true, true)
	InteriorVisualUtils.add_box(fk, Vector3(0.95, 0.72, 0.0), Vector3(0.46, 0.90, 1.22), _m_dark_metal, false, false)
	# Operator seat, steering column & 4-post overhead ROPS safety cage
	InteriorVisualUtils.add_box(fk, Vector3(0.36, 1.10, 0.0), Vector3(0.48, 0.16, 0.50), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(fk, Vector3(0.58, 1.38, 0.0), Vector3(0.12, 0.48, 0.46), _m_dark_metal, false, false)
	InteriorVisualUtils.add_cyl(fk, Vector3(-0.14, 1.22, 0.0), 0.16, 0.16, 0.04, _m_dark_metal, false, false, 12).rotation.z = 0.45
	for px: float in [-0.36, 0.92]:
		for pz: float in [-0.54, 0.54]:
			InteriorVisualUtils.add_box(fk, Vector3(px, 1.56, pz), Vector3(0.06, 1.24, 0.06), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(fk, Vector3(0.28, 2.18, 0.0), Vector3(1.36, 0.06, 1.14), _m_dark_metal, false, false)
	InteriorVisualUtils.add_cyl(fk, Vector3(0.84, 2.28, 0.0), 0.07, 0.08, 0.14, _m_beam_orange, false, false, 10)
	# Vertical twin-rail hydraulic lifting mast + carriage + twin steel forks holding loaded pallet at (-1.32, 0.25, 0.0)
	for mz: float in [-0.34, 0.34]:
		InteriorVisualUtils.add_box(fk, Vector3(-0.62, 1.48, mz), Vector3(0.12, 2.68, 0.10), _m_dark_metal, false, false)
		InteriorVisualUtils.add_box(fk, Vector3(-1.32, 0.22, mz * 0.95), Vector3(1.24, 0.05, 0.14), _m_stainless, false, false)
	InteriorVisualUtils.add_box(fk, Vector3(-0.72, 0.56, 0.0), Vector3(0.08, 0.72, 0.96), _m_dark_metal, false, false)
	InteriorVisualUtils.add_box(fk, Vector3(-1.32, 0.30, 0.0), Vector3(1.16, 0.10, 1.18), _m_wood_pallet, true, true)
	# 4 Solid rubber industrial wheels
	for wx: float in [-0.34, 0.86]:
		for wz: float in [-0.60, 0.60]:
			var wh := InteriorVisualUtils.add_cyl(fk, Vector3(wx, 0.26, wz), 0.26, 0.26, 0.18, _m_dark_metal, false, false, 12)
			wh.rotation.x = PI * 0.5


func _build_industrial_chair(pos: Vector3, yaw: float) -> void:
	var ch := Node3D.new()
	ch.position = pos
	ch.rotation.y = yaw
	add_child(ch)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.44, 0.0), Vector3(0.46, 0.06, 0.46), _m_dark_metal, true, false)
	InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.74, 0.20), Vector3(0.44, 0.54, 0.06), _m_steel_blue, false, true)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			InteriorVisualUtils.add_box(ch, Vector3(lx, 0.22, lz), Vector3(0.045, 0.44, 0.045), _m_stainless, false, false)


func _build_batched_ceiling_fan(pos: Vector3) -> Node3D:
	# Downrod batches into _m_stainless; hub + 3 industrial blades merged into 1 single ArrayMesh (1 DC!)
	InteriorVisualUtils.add_cyl(self, pos + Vector3(0.0, -0.04, 0.0), 0.12, 0.09, 0.08, _m_stainless, false, false, 10)
	InteriorVisualUtils.add_cyl(self, pos + Vector3(0.0, -0.34, 0.0), 0.028, 0.028, 0.56, _m_stainless, false, false, 8)

	var rotor := Node3D.new()
	rotor.name = "WarehouseFanRotor"
	rotor.set_meta("no_batch", true)
	rotor.position = pos + Vector3(0.0, -0.64, 0.0)
	add_child(rotor)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_append_box(st, Transform3D.IDENTITY, Vector3(0.32, 0.12, 0.32))
	for bi in range(3):
		var ang := float(bi) * (TAU / 3.0)
		var b_xf := Transform3D(Basis(Vector3.UP, ang) * Basis(Vector3.FORWARD, 0.09), Vector3(sin(ang) * 0.72, 0.0, cos(ang) * 0.72))
		_st_append_box(st, b_xf, Vector3(0.18, 0.022, 1.15))
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _m_dark_metal)

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.add_child(mi)
	return rotor


# ==============================================================================
# 4. 4 NPC ACTIVITY SLOTS & 4 INTERACTABLE STATIONS + EXIT DOOR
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


func _register_slots_and_interactables() -> void:
	# 4 Mandatory NPC Activity Slots (100% clear of pallet rack & forklift colliders!)
	_register_slot("logistics_desk", "type_console", Vector3(-2.60, 0.0, -5.45), PI, 0.47)
	_register_slot("crate_check_1", "examine_med", Vector3(-6.20, 0.0,  1.85), PI * 0.5)
	_register_slot("crate_check_2", "examine_med", Vector3( 6.20, 0.0, -1.55), -PI * 0.5)
	_register_slot("forklift_bay", "idle", Vector3( 4.10, 0.0,  4.35), -PI * 0.42)

	# 4 Mandatory Interactive Stations + Exit Door
	_register_interactable(
		"logistics_manifest_desk",
		"[E] Bàn Điều Phối Kho · Kiểm Kê & Cấp Lệnh Xe KamAZ",
		Vector3(-2.60, 1.05, -3.95),
		3.1
	)
	_register_interactable(
		"inventory_inspection",
		"[E] Kiểm Kê Lương Khô · Nước RO · Thuốc Men & Phuy Dầu",
		Vector3(-4.20, 1.05, 0.25),
		3.1
	)
	_register_interactable(
		"resupply_grab",
		"[E] Lấy Nhu Yếu Phẩm Tiếp Tế (+Túi Quân Y, +Rau Xanh, +20 Thể Lực)",
		Vector3(4.15, 1.05, 0.25),
		3.1
	)
	_register_interactable(
		"pack_dk1_crates",
		"[E] Đóng Gói Kiện Hàng Chống Thấm Tiếp Tế Nhà Giàn DK1/15",
		Vector3(4.25, 1.05, -3.65),
		3.2
	)
	_register_interactable(
		"exit_door",
		"[E] Ra Ngoài Đảo Trường Sa Lớn",
		EXIT_DOOR_POS,
		2.8
	)


# ==============================================================================
# 5. PURE CPU 512x256 LIVE INVENTORY BOARD & MULTIMESH HELPERS
# ==============================================================================
func _build_stock_board_template() -> Image:
	var img := Image.create(BOARD_W, BOARD_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.032, 0.068, 0.125, 1.0))
	img.fill_rect(Rect2i(0, 0, BOARD_W, 30), Color(0.06, 0.16, 0.30, 1.0))
	img.fill_rect(Rect2i(0, 0, BOARD_W, 2), Color(0.98, 0.80, 0.18, 1.0))
	img.fill_rect(Rect2i(0, 29, BOARD_W, 2), Color(0.98, 0.80, 0.18, 1.0))
	_draw_text_5x7(img, "KHO HẬU CẦN TRƯỜNG SA · BẢNG KIỂM KÊ LIVE", 12, 11, 1, Color(1.0, 0.92, 0.40, 1.0))

	img.fill_rect(Rect2i(8, 38, BOARD_W - 16, 18), Color(0.08, 0.18, 0.32, 1.0))
	_draw_text_5x7(img, "DANH MỤC VẬT TƯ", 16, 44, 1, Color(0.70, 0.88, 1.0, 1.0))
	_draw_text_5x7(img, "TỒN KHO LIVE", 222, 44, 1, Color(0.70, 0.88, 1.0, 1.0))
	_draw_text_5x7(img, "TRẠNG THÁI", 364, 44, 1, Color(0.70, 0.88, 1.0, 1.0))

	for ri in range(6):
		var ry := 60 + ri * 26
		var rc := Color(0.052, 0.112, 0.200, 1.0) if (ri % 2 == 0) else Color(0.038, 0.084, 0.152, 1.0)
		img.fill_rect(Rect2i(8, ry, BOARD_W - 16, 23), rc)

	img.fill_rect(Rect2i(0, 224, BOARD_W, 32), Color(0.055, 0.135, 0.250, 1.0))
	img.fill_rect(Rect2i(0, 224, BOARD_W, 1), Color(0.98, 0.80, 0.18, 1.0))
	_draw_rect_outline(img, 0, 0, BOARD_W, BOARD_H, Color(0.18, 0.38, 0.56, 1.0))
	return img


func _stock_status_label(pct: int) -> String:
	if pct >= 85:
		return "ĐẦY ĐỦ"
	if pct >= 65:
		return "ỔN ĐỊNH"
	if pct >= 45:
		return "TRUNG BÌNH"
	return "CẦN TIẾP TẾ"


func _stock_status_color(pct: int) -> Color:
	if pct >= 85:
		return Color(0.24, 0.96, 0.48, 1.0)
	if pct >= 65:
		return Color(0.32, 0.90, 1.0, 1.0)
	if pct >= 45:
		return Color(1.0, 0.78, 0.24, 1.0)
	return Color(1.0, 0.36, 0.30, 1.0)


func _render_live_stock_board() -> void:
	if _board_img == null or _board_bg == null or _board_tex == null:
		return
	_board_img.copy_from(_board_bg)
	var st := _read_live_stock()

	var c_cream := Color(0.94, 0.97, 1.0, 1.0)
	var c_gold := Color(1.0, 0.88, 0.34, 1.0)
	var c_cyan := Color(0.32, 0.90, 1.0, 1.0)
	var c_green := Color(0.24, 0.96, 0.48, 1.0)

	_draw_text_5x7(_board_img, "NGÀY %02d" % int(st["day"]), 432, 11, 1, c_cyan)

	var p_rat := int(st["stock_rations"])
	var p_wat := int(st["stock_water"])
	var p_fue := int(st["stock_fuel"])
	var p_med := int(st["stock_med"])
	var p_bld := int(st["stock_building"])
	var p_sch := int(st["stock_school"])

	var rows: Array = [
		["LƯƠNG THỰC & GẠO TẺ", "%3d%% · %d KG" % [p_rat, int(st["rations_kg"])], _stock_status_label(p_rat), _stock_status_color(p_rat)],
		["NƯỚC NGỌT LỌC RO", "%3d%% · %d LÍT" % [p_wat, int(st["ro_water_l"])], _stock_status_label(p_wat), _stock_status_color(p_wat)],
		["NHIÊN LIỆU DẦU DO", "%3d%% · %d LÍT" % [p_fue, int(st["diesel_l"])], _stock_status_label(p_fue), _stock_status_color(p_fue)],
		["VẬT TƯ QUÂN Y", "%3d%% · %d THÙNG" % [p_med, int(st["meds"]) + 12], _stock_status_label(p_med), _stock_status_color(p_med)],
		["VẬT TƯ KỸ THUẬT", "%3d%% · %d BỘ" % [p_bld, int(st["spare_kits"])], _stock_status_label(p_bld), _stock_status_color(p_bld)],
		["GIÁO DỤC & VĂN HÓA", "%3d%% · DK1:%d" % [p_sch, _dk1_packed_count + 4], _stock_status_label(p_sch), _stock_status_color(p_sch)],
	]
	for ri in range(rows.size()):
		var row: Array = rows[ri]
		var ty := 68 + ri * 26
		_draw_text_5x7(_board_img, String(row[0]), 16, ty, 1, c_cream)
		_draw_text_5x7(_board_img, String(row[1]), 222, ty, 1, c_gold)
		_draw_text_5x7(_board_img, String(row[2]), 364, ty, 1, row[3] as Color)

	var active_m: Dictionary = st.get("active_mission", {}) as Dictionary
	if not active_m.is_empty():
		var stg := str(active_m.get("stage", "TO_PICKUP"))
		var stg_vi := "XẾP HÀNG" if stg == "TO_PICKUP" else "GIAO HÀNG"
		var tgt_vi := str(active_m.get("target_name", active_m.get("dropoff_name", "ĐÍCH"))).to_upper()
		var line := "KAMAZ [%s] -> %s" % [stg_vi, tgt_vi]
		if line.length() > 78:
			line = line.substr(0, 78)
		_draw_text_5x7(_board_img, line, 14, 236, 1, c_green if stg == "TO_DROPOFF" else c_gold)
	else:
		var hauls := int(st.get("completed_hauls", 0))
		_draw_text_5x7(
			_board_img,
			"KAMAZ: %d CHUYẾN · C-295M: %d · [E] BÀN ĐIỀU PHỐI CẤP LỆNH" % [hauls, int(st["airlifts"])],
			14, 236, 1, c_cyan
		)
	_board_tex.update(_board_img)


func _create_colored_box_multimesh(node_name: String, xforms: Array[Transform3D], colors: PackedColorArray, rough: float = 0.62) -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE
	_create_custom_multimesh(node_name, bm, xforms, colors, rough, 0.0)


func _create_colored_cyl_multimesh(node_name: String, xforms: Array[Transform3D], colors: PackedColorArray, rough: float = 0.34, metal: float = 0.40) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.48
	cm.bottom_radius = 0.48
	cm.height = 1.0
	cm.radial_segments = 12
	_create_custom_multimesh(node_name, cm, xforms, colors, rough, metal)


func _create_custom_multimesh(node_name: String, mesh: Mesh, xforms: Array[Transform3D], colors: PackedColorArray, rough: float, metal: float) -> void:
	if xforms.is_empty():
		return
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = rough
	mat.metallic = metal
	_track_mat(mat)
	if mesh is PrimitiveMesh:
		(mesh as PrimitiveMesh).material = mat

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
	add_child(mmi)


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


# ==============================================================================
# 6. ZERO-ALLOC 5x7 VIETNAMESE BITMAP RASTERIZER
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
