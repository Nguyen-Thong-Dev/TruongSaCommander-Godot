extends Node

## Wave 3 Interior Streaming & Isolation Manager (Autoload: InteriorManager)
## Manages all 36 walkable building & vessel interiors on Dao Truong Sa Lon, SSN-189 & HQ-179:
## - Smooth 0.25s fade-out -> interior swap -> 0.25s fade-in via CanvasLayer (layer = 95)
## - Standard isolation for rooms #2, #4..20, #22 (`uav_barracks`), #26 (`air_terminal`), #27 (`aewc_bunker`), #28 (`lighthouse_tower`), #30 (`logistics_warehouse`), #31..35 (`civilian_house_7..11`) & #36 (`oil_gas_hq`): hides exterior world, DirectionalLight3D & outdoor WorldEnvironment
## - Visual Layer 1/2 Live-Feed Isolation for #21 (`uav_ops`), #1 (`commander_home`), #3 (`hq_command`), `bastion_ops`, `s400_ops_nw`, `s400_ops_ne`, #29 (`hq179_interior`) & #7 (`submarine_interior`):
##   keeps real island, ocean, sky, moving HQ-179 & Kilo 636, traffic, boats, launchers & missiles alive on Layer 1 for live SubViewport feeds & observation cameras
##   while rendering the interior room, Player Avatar & staged NPCs strictly on Layer 2!
## - Instant non-tweened mode (`immediate = true`) for automated headless verification
## - Clean Wave 4 NPC activity-slot hook (`sync_npcs_for_building`)

signal interior_entered(building_id: String, room_node: Node3D, activity_slots: Array)
signal interior_exiting(building_id: String)
signal interior_exited(building_id: String)

const FADE_DURATION: float = 0.25
const INTERIOR_STAGE_POS := Vector3(0.0, -180.0, 0.0)
const DOOR_INTERACT_RADIUS: float = 3.4
const ATMOSPHERE_SYNC_INTERVAL: float = 0.22 # ~4.5 Hz throttle (skipped in windowless rooms!)
const LIVE_LAYER_DIRTY_INTERVAL: float = 1.0 # 1 Hz lightweight NPC-stage check (event-driven dirty refresh)

## Scene registry mapping all 36 building_ids to their packed interior scenes
const BUILDING_SCENES: Dictionary = {
	"commander_home": "res://scenes/interiors/CommanderHomeInterior.tscn",
	"commander_office": "res://scenes/interiors/CommanderOfficeInterior.tscn",
	"radar_ops": "res://scenes/interiors/RadarOpsRoomInterior.tscn",
	"hq_command": "res://scenes/interiors/HQCommandInterior.tscn",
	"marine_barracks": "res://scenes/interiors/MarineBarracksInterior.tscn",
	"meteo_station": "res://scenes/interiors/MeteoStationInterior.tscn",
	"submarine_interior": "res://scenes/interiors/SubmarineInterior.tscn",
	"guest_house": "res://scenes/interiors/GuestHouseInterior.tscn",
	"civilian_house_1": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_2": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_3": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_4": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_5": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_6": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_7": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_8": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_9": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_10": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_11": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"medical_clinic": "res://scenes/interiors/PublicServicesInterior.tscn",
	"school": "res://scenes/interiors/PublicServicesInterior.tscn",
	"library_hall": "res://scenes/interiors/PublicServicesInterior.tscn",
	"mainland_terminal": "res://scenes/interiors/PublicServicesInterior.tscn",
	"town_cafe": "res://scenes/interiors/PublicServicesInterior.tscn", # Legacy save fallback (exterior replaced by Open-Air Canteen)
	"seafood_house": "res://scenes/interiors/PublicServicesInterior.tscn",
	"uav_ops": "res://scenes/interiors/UAVOpsInterior.tscn",
	"uav_barracks": "res://scenes/interiors/UAVBarracksInterior.tscn",
	"bastion_ops": "res://scenes/interiors/BastionOpsInterior.tscn",
	"s400_ops_nw": "res://scenes/interiors/S400OpsInterior.tscn",
	"s400_ops_ne": "res://scenes/interiors/S400OpsInterior.tscn",
	"air_terminal": "res://scenes/interiors/AirTerminalInterior.tscn",
	"aewc_bunker": "res://scenes/interiors/AEWCBunkerInterior.tscn",
	"lighthouse_tower": "res://scenes/interiors/LighthouseInterior.tscn",
	"hq179_interior": "res://scenes/interiors/HQ179Interior.tscn",
	"logistics_warehouse": "res://scenes/interiors/logistics_warehouse_interior.tscn",
	"oil_gas_hq": "res://scenes/interiors/OilGasHQInterior.tscn",
}

## Legacy exterior return fallbacks for rooms retired from EXTERIOR_DOORS (kept in BUILDING_SCENES for legacy saves & QA)
const LEGACY_DOOR_FALLBACKS: Dictionary = {
	"town_cafe": {
		"name": "Quán Nước Quân Dân · Nhà Văn Hóa",
		"return_pos": Vector3(-218.5, 2.62, -198.0),
		"return_yaw": PI,
	},
}

## Verified 35 Exterior Door Catalog - every door & return coordinate clears wall colliders >= 1.0m
const EXTERIOR_DOORS: Array[Dictionary] = [
	{
		"id": "commander_home",
		"name": "Nhà Công Vụ Chỉ Huy Trưởng · Quốc Thông",
		"prompt": "[E] Vào Nhà Riêng Thủ Trưởng Quốc Thông",
		"door_pos": Vector3(113.2, 2.85, -125.0),
		"return_pos": Vector3(110.2, 2.62, -125.0),
		"return_yaw": PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "commander_office",
		"target_building": "hq_command",
		"spawn_tag": "east_office",
		"name": "Phòng Làm Việc Thủ Trưởng",
		"prompt": "[E] Vào Phòng Làm Việc Thủ Trưởng (Cánh Đông)",
		"door_pos": Vector3(14.0, 2.52, -209.0),
		"return_pos": Vector3(14.0, 2.65, -206.6),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "hq_command",
		"name": "Sảnh Đài Chỉ Huy Trường Sa",
		"prompt": "[E] Vào Sảnh Đài Chỉ Huy Trường Sa",
		"door_pos": Vector3(0.0, 2.52, -207.2),
		"return_pos": Vector3(0.0, 2.65, -204.5),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "hq_personnel_west",
		"target_building": "hq_command",
		"spawn_tag": "west_wing",
		"name": "Phòng Quân Lực · Sở Chỉ Huy",
		"prompt": "[E] Vào Phòng Quân Lực (Cánh Tây Sở Chỉ Huy)",
		"door_pos": Vector3(-14.0, 2.52, -209.0),
		"return_pos": Vector3(-14.0, 2.65, -206.6),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "radar_ops",
		"name": "Phòng Điều Hành Trạm Radar",
		"prompt": "[E] Vào Phòng Điều Hành Trạm Radar",
		"door_pos": Vector3(-64.0, 2.52, -219.5),
		"return_pos": Vector3(-64.0, 2.65, -217.0),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "marine_barracks",
		"name": "Doanh Trại Lữ Đoàn HQĐB 147",
		"prompt": "[E] Vào Doanh Trại Lữ Đoàn HQĐB 147",
		"door_pos": Vector3(196.0, 2.80, -219.2),
		"return_pos": Vector3(196.0, 2.65, -216.6),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "meteo_station",
		"name": "Trạm Khí Tượng Thủy Văn",
		"prompt": "[E] Vào Trạm Khí Tượng Thủy Văn",
		"door_pos": Vector3(-174.0, 2.48, -252.8),
		"return_pos": Vector3(-174.0, 2.65, -250.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "submarine_interior",
		"name": "Tàu Ngầm Kilo 636 · HQ-182 Hà Nội",
		"prompt": "[E] Xuống Khoang Tàu Ngầm Kilo 636 HQ-182 (5 Khoang)",
		"door_pos": Vector3(142.5, 2.85, 52.0),
		"return_pos": Vector3(144.2, 3.02, 52.0),
		"return_yaw": PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "guest_house",
		"name": "Nhà Khách Thủ Đô",
		"prompt": "[E] Vào Nhà Khách Thủ Đô",
		"door_pos": Vector3(-34.2, 2.52, -172.0),
		"return_pos": Vector3(-31.8, 2.65, -172.0),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_1",
		"name": "Nhà Dân Số 1 (Gia đình Anh Minh)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 1 (Anh Minh)",
		"door_pos": Vector3(-104.0, 2.48, -213.0),
		"return_pos": Vector3(-104.0, 2.62, -210.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_2",
		"name": "Nhà Dân Số 2 (Gia đình Chị Lan)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 2 (Chị Lan)",
		"door_pos": Vector3(-124.0, 2.48, -213.0),
		"return_pos": Vector3(-124.0, 2.62, -210.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_3",
		"name": "Nhà Dân Số 3 (Gia đình Chú Hải)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 3 (Chú Hải)",
		"door_pos": Vector3(-168.0, 2.48, -213.0),
		"return_pos": Vector3(-168.0, 2.62, -210.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_4",
		"name": "Nhà Dân Số 4 (Gia đình Cô Hoa)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 4 (Cô Hoa)",
		"door_pos": Vector3(-104.0, 2.48, -177.0),
		"return_pos": Vector3(-104.0, 2.62, -179.6),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_5",
		"name": "Nhà Dân Số 5 (Gia đình Anh Tuấn)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 5 (Anh Tuấn)",
		"door_pos": Vector3(-168.0, 2.48, -177.0),
		"return_pos": Vector3(-168.0, 2.62, -179.6),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_6",
		"name": "Nhà Dân Số 6 (Gia đình Chú Sơn)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 6 (Chú Sơn)",
		"door_pos": Vector3(-195.8, 2.48, -196.0),
		"return_pos": Vector3(-193.2, 2.62, -196.0),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "medical_clinic",
		"name": "Bệnh Viện Quân Dân Y",
		"prompt": "[E] Vào Bệnh Viện Quân Dân Y",
		"door_pos": Vector3(-132.0, 2.48, -168.0),
		"return_pos": Vector3(-134.8, 2.62, -168.0),
		"return_yaw": PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "school",
		"name": "Trường Tiểu - Trung Học Trường Sa",
		"prompt": "[E] Vào Trường Tiểu - Trung Học Trường Sa",
		"door_pos": Vector3(-142.0, 2.52, -233.2),
		"return_pos": Vector3(-142.0, 2.65, -230.6),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "library_hall",
		"name": "Nhà Văn Hóa & Thư Viện Trường Sa",
		"prompt": "[E] Vào Nhà Văn Hóa & Thư Viện",
		"door_pos": Vector3(-219.0, 2.52, -215.2),
		"return_pos": Vector3(-219.0, 2.65, -212.6),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "mainland_terminal",
		"name": "Nhà Ga Cảng Khách & Bưu Cục",
		"prompt": "[E] Vào Nhà Ga Cảng Khách & Bưu Cục",
		"door_pos": Vector3(-56.0, 2.85, -38.8),
		"return_pos": Vector3(-56.0, 3.02, -36.0),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "seafood_house",
		"name": "Trạm Thu Mua Hải Sản Âu Tàu",
		"prompt": "[E] Vào Trạm Thu Mua Hải Sản Âu Tàu",
		"door_pos": Vector3(-174.0, 2.65, -122.85),
		"return_pos": Vector3(-174.0, 2.82, -120.2),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "uav_ops",
		"name": "Nhà Điều Hành Tiểu Đoàn UAV",
		"prompt": "[E] Vào Nhà Điều Hành Tiểu Đoàn UAV",
		"door_pos": Vector3(-84.0, 2.52, -264.0),
		"return_pos": Vector3(-84.0, 2.65, -261.8),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "uav_barracks",
		"name": "Nhà Ở Bộ Đội Tiểu Đoàn UAV",
		"prompt": "[E] Vào Nhà Ở Tiểu Đoàn UAV",
		"door_pos": Vector3(-146.0, 2.52, -264.0),
		"return_pos": Vector3(-146.0, 2.65, -261.8),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "bastion_ops",
		"name": "Phòng Chỉ Huy Tên Lửa Bastion-P",
		"prompt": "[E] Vào Phòng Chỉ Huy Tên Lửa Bastion-P",
		"door_pos": Vector3(161.20, 2.54, -140.50),
		"return_pos": Vector3(159.80, 2.62, -140.50),
		"return_yaw": PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "s400_ops_nw",
		"name": "Đài Chỉ Huy Phòng Không S-400 (Tây Bắc)",
		"prompt": "[E] Vào Đài Chỉ Huy Phòng Không S-400 (Tây Bắc)",
		"door_pos": Vector3(-233.30, 2.54, -268.60),
		"return_pos": Vector3(-231.80, 2.62, -268.60),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "s400_ops_ne",
		"name": "Đài Chỉ Huy Phòng Không S-400 (Đông Bắc)",
		"prompt": "[E] Vào Đài Chỉ Huy Phòng Không S-400 (Đông Bắc)",
		"door_pos": Vector3(233.30, 2.54, -264.60),
		"return_pos": Vector3(231.80, 2.62, -264.60),
		"return_yaw": PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "air_terminal",
		"name": "Nhà Ga Hàng Không Trường Sa",
		"prompt": "[E] Vào Nhà Ga Hàng Không Trường Sa",
		"door_pos": Vector3(76.0, 2.52, -260.6),
		"return_pos": Vector3(76.0, 2.65, -258.5),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "aewc_bunker",
		"name": "Hầm Chỉ Huy Cảnh Báo Sớm & Phòng Không",
		"prompt": "[E] Vào Hầm Chỉ Huy Cảnh Báo Sớm & Phòng Không",
		"door_pos": Vector3(-20.0, 2.52, -366.8),
		"return_pos": Vector3(-20.0, 2.65, -363.2),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "lighthouse_tower",
		"name": "Tháp Hải Đăng Trường Sa",
		"prompt": "[E] Vào Tháp Hải Đăng Trường Sa",
		"door_pos": Vector3(216.0, 2.40, -133.0),
		"return_pos": Vector3(216.0, 2.65, -130.6),
		"return_yaw": PI,
		"radius": 3.5,
	},
	{
		"id": "logistics_warehouse",
		"name": "Kho Hậu Cần & Tiếp Tế Trường Sa",
		"prompt": "[E] Vào Kho Hậu Cần & Tiếp Tế Trường Sa",
		"door_pos": Vector3(44.0, 2.52, -130.6),
		"return_pos": Vector3(44.0, 2.65, -127.8),
		"return_yaw": PI,
		"radius": 3.5,
	},
	{
		"id": "civilian_house_7",
		"name": "Nhà Dân Số 7 (Gia đình Anh Dũng)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 7 (Anh Dũng)",
		"door_pos": Vector3(-213.0, 2.48, -172.0),
		"return_pos": Vector3(-210.4, 2.62, -172.0),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_8",
		"name": "Nhà Dân Số 8 (Gia đình Cô Mai)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 8 (Cô Mai)",
		"door_pos": Vector3(-188.0, 2.48, -177.0),
		"return_pos": Vector3(-188.0, 2.62, -179.6),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_9",
		"name": "Nhà Dân Số 9 (Gia đình Chú Bình)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 9 (Chú Bình)",
		"door_pos": Vector3(-188.0, 2.48, -213.0),
		"return_pos": Vector3(-188.0, 2.62, -210.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_10",
		"name": "Nhà Dân Số 10 (Gia đình Chị Thảo)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 10 (Chị Thảo)",
		"door_pos": Vector3(-124.0, 2.48, -131.0),
		"return_pos": Vector3(-124.0, 2.62, -133.6),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_11",
		"name": "Nhà Dân Số 11 (Gia đình Bác Phúc)",
		"prompt": "[E] Ghé Thăm Nhà Dân Số 11 (Bác Phúc)",
		"door_pos": Vector3(-104.0, 2.48, -131.0),
		"return_pos": Vector3(-104.0, 2.62, -133.6),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "oil_gas_hq",
		"name": "Trụ Sở Điều Hành Dầu Khí Biển Đông",
		"prompt": "[E] Vào Trụ Sở Điều Hành Dầu Khí Biển Đông",
		"door_pos": Vector3(118.0, 2.48, -222.0),
		"return_pos": Vector3(118.0, 2.48, -224.4),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
]

var is_transitioning: bool = false
var is_inside_interior: bool = false
var is_indoors: bool:
	get:
		return is_inside_interior
var current_building_id: String = ""
var current_building_name: String = ""
var current_room: Node3D = null
var saved_exterior_pos: Vector3 = Vector3.ZERO
var saved_exterior_yaw: float = 0.0
var suppress_next_exit_autosave: bool = false
var pending_spawn_tag: String = ""

var _main_root: Node3D = null
var _player: CharacterBody3D = null
var _exterior_nodes: Array[Node3D] = []
var _saved_exterior_vis: Array[bool] = []
var _outdoor_env: WorldEnvironment = null
var _saved_outdoor_environment: Environment = null
var _outdoor_sun: DirectionalLight3D = null
var _saved_outdoor_sun_cull_mask: int = 1048575
var _saved_outdoor_sun_shadow: bool = true
var _saved_outdoor_sun_shadow_mode: DirectionalLight3D.ShadowMode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
var _saved_cam_cull_mask: int = 1048575
var _stage_node: Node3D = null

var _standard_isolation_active: bool = false
var _standard_cam_env_applied: bool = false
var _saved_standard_cam_env: Environment = null
var _live_layer_isolation_active: bool = false
var _external_uav_pilot_view: bool = false
var _ext_view_used_standard_restore: bool = false
var _saved_room_world_env: WorldEnvironment = null
var _saved_room_environment: Environment = null
var _saved_ext_view_sun_shadow: bool = true
var _live_layer_npcs: Array[Node] = []
var _uav_live_muted_nodes: Array[Node3D] = []
var _uav_live_muted_vis: Array[bool] = []
var _saved_door_markers_node: Node3D = null
var _saved_door_markers_vis: bool = true
var _layer_sync_accum: float = 0.0
var _atmo_sync_accum: float = 0.0
var _current_room_has_scenic_windows: bool = false
var _live_layer_meshes_dirty: bool = false
var _ui_live_feed_paused: bool = false
var _game_state: Node = null

var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _door_lookup: Dictionary = {}


func _ready() -> void:
	_door_lookup.clear()
	for door in EXTERIOR_DOORS:
		_door_lookup[str(door["id"])] = door

	_game_state = get_node_or_null("/root/GameState")
	if _game_state != null and _game_state.has_signal("outfit_changed"):
		if not _game_state.outfit_changed.is_connected(_on_player_outfit_changed):
			_game_state.outfit_changed.connect(_on_player_outfit_changed)

	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "InteriorFadeLayer"
	_fade_layer.layer = 95
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.visible = false
	_fade_layer.add_child(_fade_rect)


func _exit_tree() -> void:
	if _game_state != null and is_instance_valid(_game_state) and _game_state.has_signal("outfit_changed"):
		if _game_state.outfit_changed.is_connected(_on_player_outfit_changed):
			_game_state.outfit_changed.disconnect(_on_player_outfit_changed)
	_game_state = null
	_external_uav_pilot_view = false
	_ext_view_used_standard_restore = false
	_ui_live_feed_paused = false
	_current_room_has_scenic_windows = false
	_live_layer_meshes_dirty = false
	pending_spawn_tag = ""
	_saved_room_world_env = null
	_saved_room_environment = null
	_standard_cam_env_applied = false
	_saved_standard_cam_env = null
	_saved_door_markers_node = null
	_live_layer_npcs.clear()
	_uav_live_muted_nodes.clear()
	_uav_live_muted_vis.clear()
	_exterior_nodes.clear()
	_saved_exterior_vis.clear()
	_saved_outdoor_environment = null


func _on_player_outfit_changed(_outfit_idx: int, _outfit_name: String) -> void:
	if _live_layer_isolation_active:
		_live_layer_meshes_dirty = true


func mark_live_layer_meshes_dirty() -> void:
	if _live_layer_isolation_active:
		_live_layer_meshes_dirty = true


func _sync_ui_live_feed_pause() -> void:
	if current_room == null or not is_instance_valid(current_room):
		_ui_live_feed_paused = false
		return
	if _game_state == null or not is_instance_valid(_game_state):
		_game_state = get_node_or_null("/root/GameState")
	if _game_state == null:
		return

	var tablet_open := bool(_game_state.get("tablet_open"))
	var modal_open := bool(_game_state.get("modal_open"))
	var room_live_overlay := false
	if not tablet_open and modal_open:
		if current_room.has_method("is_fullscreen_uav_open") and bool(current_room.call("is_fullscreen_uav_open")):
			room_live_overlay = true
		elif current_room.has_method("is_cctv_fullscreen_active") and bool(current_room.call("is_cctv_fullscreen_active")):
			room_live_overlay = true

	var should_pause := tablet_open or (modal_open and not room_live_overlay)
	if should_pause == _ui_live_feed_paused:
		return
	_ui_live_feed_paused = should_pause
	if not _external_uav_pilot_view and current_room.has_method("set_live_feed_paused"):
		current_room.call("set_live_feed_paused", _ui_live_feed_paused)


func _process(delta: float) -> void:
	if not is_inside_interior:
		return

	# Pause active interior live-feed SubViewports whenever fullscreen tablet/modal covers the 3D view
	_sync_ui_live_feed_pause()

	# Throttle InteriorVisualUtils.sync_atmosphere() from 60 Hz -> ~4.5 Hz & skip completely in windowless rooms/bunkers!
	if _current_room_has_scenic_windows and not InteriorVisualUtils._window_mats.is_empty():
		_atmo_sync_accum += delta
		if _atmo_sync_accum >= ATMOSPHERE_SYNC_INTERVAL:
			_atmo_sync_accum = 0.0
			InteriorVisualUtils.sync_atmosphere()

	# Event-driven + 1 Hz lightweight dirty check (eliminates 4 Hz recursive full-tree walks!)
	if _live_layer_isolation_active:
		if _live_layer_meshes_dirty:
			_live_layer_meshes_dirty = false
			_layer_sync_accum = 0.0
			_refresh_live_layer_dynamic_meshes(true)
		else:
			_layer_sync_accum += delta
			if _layer_sync_accum >= LIVE_LAYER_DIRTY_INTERVAL:
				_layer_sync_accum = 0.0
				_refresh_live_layer_dynamic_meshes(false)


func is_in_interior() -> bool:
	return is_inside_interior


func is_live_layer_isolation_active() -> bool:
	return _live_layer_isolation_active


func is_external_uav_pilot_view_active() -> bool:
	return _external_uav_pilot_view


func is_cctv_outdoor_view_active() -> bool:
	return is_inside_interior and current_building_id == "hq_command" and not _external_uav_pilot_view


func get_cctv_camera_world_pos() -> Vector3:
	if current_room != null and is_instance_valid(current_room) and current_room.has_method("get_active_cctv_world_pos"):
		var cam_pos: Variant = current_room.call("get_active_cctv_world_pos")
		if cam_pos is Vector3:
			return cam_pos as Vector3
	return Vector3(0.0, 12.0, -150.0)


func set_external_uav_pilot_view(active: bool) -> void:
	if active:
		if not is_inside_interior:
			return
		if _external_uav_pilot_view:
			return
		_external_uav_pilot_view = true
		if _uses_live_layer_isolation(current_building_id):
			_ext_view_used_standard_restore = false
			_set_uav_live_subpixel_muted(false)
			_set_door_markers_muted(true)
			_sync_live_layer_npcs(true)
			if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
				_saved_outdoor_sun_shadow_mode = _outdoor_sun.directional_shadow_mode
				_outdoor_sun.visible = true
				_outdoor_sun.light_cull_mask = 1
				# Skip faded aerial shadow pass during external UAV / missile / aircraft observation (~30-40 DC saved -> strictly < 300 DC on Metal!)
				_outdoor_sun.shadow_enabled = false
			if _outdoor_env != null and is_instance_valid(_outdoor_env) and _saved_outdoor_environment != null:
				_outdoor_env.environment = _saved_outdoor_environment
			if current_room != null and is_instance_valid(current_room):
				if current_room.has_method("set_live_feed_paused"):
					current_room.call("set_live_feed_paused", true)
				current_room.visible = false
		else:
			# Standard isolated interior (e.g. air_terminal, aewc_bunker, commander_office, submarine_interior):
			# Temporarily mute interior WorldEnvironment & room, restore exterior world/sky/sun for aerial camera!
			_ext_view_used_standard_restore = true
			_saved_room_world_env = null
			_saved_room_environment = null
			if current_room != null and is_instance_valid(current_room):
				var rwe := _find_world_environment_recursive(current_room)
				if rwe != null and rwe.environment != null:
					_saved_room_world_env = rwe
					_saved_room_environment = rwe.environment
					rwe.environment = null
				current_room.visible = false
			if _standard_cam_env_applied:
				var ext_cam_std := _find_player_camera()
				if ext_cam_std != null:
					ext_cam_std.environment = null
			_set_exterior_isolated(false)
			_set_door_markers_muted(true)
			if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
				_saved_ext_view_sun_shadow = _outdoor_sun.shadow_enabled
				_saved_outdoor_sun_shadow_mode = _outdoor_sun.directional_shadow_mode
				_outdoor_sun.visible = true
				_outdoor_sun.shadow_enabled = false
	else:
		if not _external_uav_pilot_view:
			return
		_external_uav_pilot_view = false
		_set_door_markers_muted(false)
		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			_outdoor_sun.directional_shadow_mode = _saved_outdoor_sun_shadow_mode
		if _ext_view_used_standard_restore:
			_ext_view_used_standard_restore = false
			if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
				_outdoor_sun.shadow_enabled = _saved_ext_view_sun_shadow
			if is_inside_interior:
				_set_exterior_isolated(true)
				if _saved_room_world_env != null and is_instance_valid(_saved_room_world_env):
					_saved_room_world_env.environment = _saved_room_environment
				if current_room != null and is_instance_valid(current_room):
					current_room.visible = true
				var cam_std := _find_player_camera()
				if _standard_cam_env_applied and _saved_standard_cam_env != null:
					if _outdoor_env != null and is_instance_valid(_outdoor_env):
						_outdoor_env.environment = _saved_standard_cam_env
					if cam_std != null:
						cam_std.environment = _saved_standard_cam_env
				if cam_std != null:
					cam_std.current = true
					cam_std.make_current()
			_saved_room_world_env = null
			_saved_room_environment = null
		else:
			if current_room != null and is_instance_valid(current_room):
				current_room.visible = true
			if is_inside_interior and _uses_live_layer_isolation(current_building_id) and _live_layer_isolation_active:
				_set_uav_live_subpixel_muted(true)
				_sync_live_layer_npcs(true)
				if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
					_outdoor_sun.visible = true
					_outdoor_sun.light_cull_mask = 1
					_outdoor_sun.shadow_enabled = false
				if current_room != null and is_instance_valid(current_room) and current_room.has_method("set_live_feed_paused"):
					current_room.call("set_live_feed_paused", _ui_live_feed_paused)
				var cam := _find_player_camera()
				if cam != null:
					cam.cull_mask = 2
					var cam_env: Environment = null
					if current_room != null and is_instance_valid(current_room) and current_room.has_method("get_camera_environment"):
						cam_env = current_room.call("get_camera_environment") as Environment
					cam.environment = cam_env
					cam.current = true
					cam.make_current()


func register_world_context(
	main_root: Node3D,
	player: CharacterBody3D,
	exterior_nodes: Array[Node3D],
	outdoor_env: WorldEnvironment,
	outdoor_sun: DirectionalLight3D,
	stage_node: Node3D
) -> void:
	_main_root = main_root
	_player = player
	_exterior_nodes.clear()
	_saved_exterior_vis.clear()
	for node in exterior_nodes:
		if node != null and is_instance_valid(node):
			_exterior_nodes.append(node)
			_saved_exterior_vis.append(node.visible)
	_sync_late_exterior_nodes()
	_outdoor_env = outdoor_env
	if _outdoor_env != null and _outdoor_env.environment != null:
		_saved_outdoor_environment = _outdoor_env.environment
	_outdoor_sun = outdoor_sun
	if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
		_saved_outdoor_sun_cull_mask = _outdoor_sun.light_cull_mask
		_saved_outdoor_sun_shadow = _outdoor_sun.shadow_enabled
		_saved_outdoor_sun_shadow_mode = _outdoor_sun.directional_shadow_mode
	_stage_node = stage_node
	if _stage_node != null:
		_stage_node.global_position = INTERIOR_STAGE_POS


func get_exterior_doors() -> Array[Dictionary]:
	return EXTERIOR_DOORS


func get_door_by_id(building_id: String) -> Dictionary:
	return _door_lookup.get(building_id, {})


func find_nearest_door(world_pos: Vector3, max_radius: float = 4.0) -> Dictionary:
	var best_door: Dictionary = {}
	var best_d2: float = INF
	for i in range(EXTERIOR_DOORS.size()):
		var door := EXTERIOR_DOORS[i]
		var dpos: Vector3 = door["door_pos"]
		var rad: float = minf(float(door.get("radius", DOOR_INTERACT_RADIUS)), max_radius)
		var dx := world_pos.x - dpos.x
		var dz := world_pos.z - dpos.z
		var dy := absf(world_pos.y - dpos.y)
		if dy > 2.4:
			continue
		var d2 := dx * dx + dz * dz
		if d2 <= rad * rad and d2 < best_d2:
			best_d2 = d2
			best_door = door
	return best_door


func enter_building(building_id: String, immediate: bool = false) -> bool:
	if is_transitioning:
		return false
	var door := get_door_by_id(building_id)
	var resolved_building_id: String = str(door.get("target_building", building_id)) if not door.is_empty() else building_id
	var spawn_tag: String = str(door.get("spawn_tag", "")) if not door.is_empty() else ""
	if building_id == "commander_office":
		resolved_building_id = "hq_command"
		if spawn_tag.is_empty():
			spawn_tag = "east_office"
	if not BUILDING_SCENES.has(resolved_building_id):
		push_error("[InteriorManager] Unknown building_id: %s" % building_id)
		return false
	if _stage_node == null or _player == null:
		push_error("[InteriorManager] World context not registered before enter_building(%s)" % building_id)
		return false

	if is_inside_interior:
		if not spawn_tag.is_empty():
			pending_spawn_tag = spawn_tag
		return await transfer_to_interior(building_id, immediate)

	is_transitioning = true
	if not spawn_tag.is_empty():
		pending_spawn_tag = spawn_tag

	if building_id == "commander_office" and door.is_empty():
		saved_exterior_pos = Vector3(14.0, 2.65, -206.6)
		saved_exterior_yaw = PI
	elif not door.is_empty():
		saved_exterior_pos = door["return_pos"]
		saved_exterior_yaw = float(door["return_yaw"])
	elif LEGACY_DOOR_FALLBACKS.has(resolved_building_id):
		var legacy: Dictionary = LEGACY_DOOR_FALLBACKS[resolved_building_id]
		saved_exterior_pos = legacy["return_pos"]
		saved_exterior_yaw = float(legacy["return_yaw"])
	else:
		saved_exterior_pos = _player.global_position
		saved_exterior_yaw = _player.rotation.y

	if not immediate:
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", true)
		await _fade_to(1.0, FADE_DURATION)

	var use_live_layers := _uses_live_layer_isolation(resolved_building_id)
	_set_land_vehicles_interior_freeze(true)
	if not use_live_layers:
		_set_exterior_isolated(true)
	var ok := _mount_room(resolved_building_id)
	if not ok:
		pending_spawn_tag = ""
		_clear_standard_cam_env()
		_apply_live_layer_isolation(false, null)
		_set_exterior_isolated(false)
		_ensure_commander_jeep_visible()
		_set_land_vehicles_interior_freeze(false)
		if not immediate:
			await _fade_to(0.0, FADE_DURATION)
		is_transitioning = false
		return false

	if not immediate:
		await _fade_to(0.0, FADE_DURATION)

	is_transitioning = false
	return true


func transfer_to_interior(target_building_id: String, immediate: bool = false) -> bool:
	if is_transitioning:
		return false
	var target_door := get_door_by_id(target_building_id)
	var resolved_target_id: String = str(target_door.get("target_building", target_building_id)) if not target_door.is_empty() else target_building_id
	var target_spawn_tag: String = str(target_door.get("spawn_tag", "")) if not target_door.is_empty() else ""
	if target_building_id == "commander_office":
		resolved_target_id = "hq_command"
		if target_spawn_tag.is_empty():
			target_spawn_tag = "east_office"
	if not BUILDING_SCENES.has(resolved_target_id):
		push_error("[InteriorManager] Unknown target_building_id: %s" % target_building_id)
		return false
	if not is_inside_interior:
		return await enter_building(target_building_id, immediate)

	is_transitioning = true
	var previous_id := current_building_id
	if not target_spawn_tag.is_empty():
		pending_spawn_tag = target_spawn_tag

	if not immediate:
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", true)
		await _fade_to(1.0, FADE_DURATION)

	interior_exiting.emit(previous_id)
	if _ext_view_used_standard_restore and _outdoor_sun != null and is_instance_valid(_outdoor_sun):
		_outdoor_sun.shadow_enabled = _saved_ext_view_sun_shadow
	_external_uav_pilot_view = false
	_ext_view_used_standard_restore = false
	_saved_room_world_env = null
	_saved_room_environment = null
	_set_door_markers_muted(false)
	if current_room != null and is_instance_valid(current_room):
		current_room.visible = true
	if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
		_outdoor_sun.directional_shadow_mode = _saved_outdoor_sun_shadow_mode
	_apply_live_layer_isolation(false, null)
	sync_npcs_for_building("", [])
	_unmount_current_room()

	# Update saved exterior return door to match the new room's exterior exit (e.g., HQ -> Commander Office)
	if not target_door.is_empty():
		saved_exterior_pos = target_door["return_pos"]
		saved_exterior_yaw = float(target_door["return_yaw"])
	elif LEGACY_DOOR_FALLBACKS.has(resolved_target_id):
		var target_legacy: Dictionary = LEGACY_DOOR_FALLBACKS[resolved_target_id]
		saved_exterior_pos = target_legacy["return_pos"]
		saved_exterior_yaw = float(target_legacy["return_yaw"])

	var target_live_layers := _uses_live_layer_isolation(resolved_target_id)
	_set_land_vehicles_interior_freeze(true)
	_set_exterior_isolated(not target_live_layers)

	var ok := _mount_room(resolved_target_id)
	if not ok:
		pending_spawn_tag = ""
		_clear_standard_cam_env()
		_apply_live_layer_isolation(false, null)
		_set_exterior_isolated(false)
		_ensure_commander_jeep_visible()
		_set_land_vehicles_interior_freeze(false)
		_place_player(saved_exterior_pos, saved_exterior_yaw)
		is_inside_interior = false
		current_building_id = ""
		current_building_name = ""
		interior_exited.emit(previous_id)
		if not immediate:
			await _fade_to(0.0, FADE_DURATION)
		is_transitioning = false
		return false

	if not immediate:
		await _fade_to(0.0, FADE_DURATION)

	is_transitioning = false
	return true


func _exit_to_island_body(exiting_id: String, custom_pos: Vector3, custom_yaw: float) -> void:
	interior_exiting.emit(exiting_id)
	if _ext_view_used_standard_restore and _outdoor_sun != null and is_instance_valid(_outdoor_sun):
		_outdoor_sun.shadow_enabled = _saved_ext_view_sun_shadow
	_external_uav_pilot_view = false
	_ext_view_used_standard_restore = false
	_saved_room_world_env = null
	_saved_room_environment = null
	_set_door_markers_muted(false)
	if current_room != null and is_instance_valid(current_room):
		current_room.visible = true
	if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
		_outdoor_sun.directional_shadow_mode = _saved_outdoor_sun_shadow_mode
	_apply_live_layer_isolation(false, null)
	sync_npcs_for_building("", [])
	_unmount_current_room()
	_set_exterior_isolated(false)
	_ensure_commander_jeep_visible()
	_set_land_vehicles_interior_freeze(false)

	# Teleport back to safe exterior return point (or custom balcony/overlook target) BEFORE clearing is_inside_interior
	var exit_pos: Vector3 = custom_pos if custom_pos.is_finite() else saved_exterior_pos
	var exit_yaw: float = custom_yaw if not is_nan(custom_yaw) else saved_exterior_yaw
	if not custom_pos.is_finite() and LEGACY_DOOR_FALLBACKS.has(exiting_id):
		if not exit_pos.is_finite() or exit_pos == Vector3.ZERO or exit_pos.y < -50.0:
			var legacy_exit: Dictionary = LEGACY_DOOR_FALLBACKS[exiting_id]
			exit_pos = legacy_exit["return_pos"]
			exit_yaw = float(legacy_exit["return_yaw"])
	_place_player(exit_pos, exit_yaw)

	is_inside_interior = false
	current_building_id = ""
	current_building_name = ""
	pending_spawn_tag = ""
	interior_exited.emit(exiting_id)


func exit_to_island_immediate(custom_pos: Vector3 = Vector3.INF, custom_yaw: float = NAN) -> bool:
	if is_transitioning or not is_inside_interior:
		return false

	is_transitioning = true
	var exiting_id := current_building_id
	_exit_to_island_body(exiting_id, custom_pos, custom_yaw)
	is_transitioning = false
	return true


func exit_to_island(immediate: bool = false, custom_pos: Vector3 = Vector3.INF, custom_yaw: float = NAN) -> bool:
	if is_transitioning or not is_inside_interior:
		return false
	if immediate:
		return exit_to_island_immediate(custom_pos, custom_yaw)

	is_transitioning = true
	var exiting_id := current_building_id

	if AudioManager != null and AudioManager.has_method("play_door_sound"):
		AudioManager.call("play_door_sound", false)
	await _fade_to(1.0, FADE_DURATION)

	_exit_to_island_body(exiting_id, custom_pos, custom_yaw)

	await _fade_to(0.0, FADE_DURATION)

	is_transitioning = false
	return true


func enter_building_with_swap(building_id: String, on_black: Callable, fallback_ext_pos: Vector3, immediate: bool = false) -> bool:
	if is_transitioning:
		return false
	if not BUILDING_SCENES.has(building_id):
		push_error("[InteriorManager] Unknown building_id: %s" % building_id)
		return false
	var scene_path: String = str(BUILDING_SCENES.get(building_id, ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("[InteriorManager] Missing interior scene before swap: %s (%s)" % [building_id, scene_path])
		return false
	if _stage_node == null or _player == null:
		push_error("[InteriorManager] World context not registered before enter_building_with_swap(%s)" % building_id)
		return false

	if is_inside_interior:
		if current_building_id == building_id:
			return true
		return await transfer_to_interior(building_id, immediate)

	is_transitioning = true

	if not immediate:
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", true)
		await _fade_to(1.0, FADE_DURATION)

	if on_black.is_valid():
		on_black.call()

	var door := get_door_by_id(building_id)
	if building_id == "submarine_interior" and not door.is_empty() and fallback_ext_pos.distance_squared_to(Vector3(58.0, 3.02, 2.2)) < 0.25:
		saved_exterior_pos = door["return_pos"]
	else:
		saved_exterior_pos = fallback_ext_pos
	saved_exterior_yaw = float(door.get("return_yaw", PI)) if not door.is_empty() else PI

	var use_live_layers := _uses_live_layer_isolation(building_id)
	_set_land_vehicles_interior_freeze(true)
	if not use_live_layers:
		_set_exterior_isolated(true)
	var ok := _mount_room(building_id)
	if not ok:
		pending_spawn_tag = ""
		_clear_standard_cam_env()
		_apply_live_layer_isolation(false, null)
		_set_exterior_isolated(false)
		_ensure_commander_jeep_visible()
		_set_land_vehicles_interior_freeze(false)
		if fallback_ext_pos.is_finite():
			_place_player(fallback_ext_pos, saved_exterior_yaw)
		if not immediate:
			await _fade_to(0.0, FADE_DURATION)
		if _fade_rect != null:
			_fade_rect.color.a = 0.0
			_fade_rect.visible = false
			_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		is_transitioning = false
		return false

	if not immediate:
		await _fade_to(0.0, FADE_DURATION)

	is_transitioning = false
	return true


func exit_to_vehicle_with_swap(on_black: Callable, immediate: bool = false) -> bool:
	if is_transitioning or not is_inside_interior:
		return false

	is_transitioning = true
	var exiting_id := current_building_id

	if not immediate:
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", false)
		await _fade_to(1.0, FADE_DURATION)

	interior_exiting.emit(exiting_id)
	if _ext_view_used_standard_restore and _outdoor_sun != null and is_instance_valid(_outdoor_sun):
		_outdoor_sun.shadow_enabled = _saved_ext_view_sun_shadow
	_external_uav_pilot_view = false
	_ext_view_used_standard_restore = false
	_saved_room_world_env = null
	_saved_room_environment = null
	_set_door_markers_muted(false)
	if current_room != null and is_instance_valid(current_room):
		current_room.visible = true
	if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
		_outdoor_sun.directional_shadow_mode = _saved_outdoor_sun_shadow_mode
	_apply_live_layer_isolation(false, null)
	sync_npcs_for_building("", [])
	_unmount_current_room()
	_set_exterior_isolated(false)
	_ensure_commander_jeep_visible()
	_set_land_vehicles_interior_freeze(false)

	# Skip Pier 1 snap and suppress exit autosave spam; run on_black BEFORE interior_exited so active vehicle & player transform are synced!
	suppress_next_exit_autosave = true
	is_inside_interior = false
	current_building_id = ""
	current_building_name = ""
	pending_spawn_tag = ""
	if on_black.is_valid():
		on_black.call()
	if _player != null and is_instance_valid(_player):
		if _player.global_position.distance_squared_to(INTERIOR_STAGE_POS) < 40.0 * 40.0:
			_place_player(saved_exterior_pos, saved_exterior_yaw)
		else:
			_player.velocity = Vector3.ZERO
	interior_exited.emit(exiting_id)
	suppress_next_exit_autosave = false

	if not immediate:
		await _fade_to(0.0, FADE_DURATION)

	is_transitioning = false
	return true


func sync_npcs_for_building(building_id: String, activity_slots: Array) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var npcs := tree.get_nodes_in_group("island_npcs")
	for npc in npcs:
		if npc == null or not is_instance_valid(npc):
			continue
		if npc.has_method("on_interior_context_changed"):
			npc.call("on_interior_context_changed", building_id, activity_slots, current_room)
		elif npc.has_method("sync_interior_visibility"):
			npc.call("sync_interior_visibility", building_id, activity_slots)
	if _live_layer_isolation_active:
		_sync_live_layer_npcs(true)


func _mount_room(building_id: String) -> bool:
	var scene_path: String = str(BUILDING_SCENES.get(building_id, ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		push_error("[InteriorManager] Missing interior scene: %s" % scene_path)
		return false

	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("[InteriorManager] Failed to load PackedScene: %s" % scene_path)
		return false

	var room := packed.instantiate() as Node3D
	if room == null:
		push_error("[InteriorManager] Root node is not Node3D in %s" % scene_path)
		return false

	# Contract requirement: call configure_variant(building_id) BEFORE add_child()!
	if room.has_method("configure_variant"):
		room.call("configure_variant", building_id)
	elif room.has_method("configure_room"):
		room.call("configure_room", building_id)

	_stage_node.add_child(room)

	var spawn_local := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 0.0))
	if room.has_method("get_spawn_transform"):
		spawn_local = room.call("get_spawn_transform")
	pending_spawn_tag = ""
	var spawn_world: Transform3D = room.global_transform * spawn_local
	var spawn_yaw := spawn_world.basis.get_euler().y

	is_inside_interior = true
	current_building_id = building_id
	current_room = room
	_ui_live_feed_paused = false
	_atmo_sync_accum = 0.0
	_current_room_has_scenic_windows = _room_has_scenic_windows(room)
	if _uses_live_layer_isolation(building_id):
		_clear_standard_cam_env()
		_apply_live_layer_isolation(true, room)
	elif room.has_method("get_camera_environment"):
		var std_env: Environment = room.call("get_camera_environment") as Environment
		if std_env != null:
			if _outdoor_env != null and is_instance_valid(_outdoor_env):
				_outdoor_env.environment = std_env
			var std_cam := _find_player_camera()
			if std_cam != null:
				std_cam.environment = std_env
			_standard_cam_env_applied = true
			_saved_standard_cam_env = std_env
		else:
			_clear_standard_cam_env()
	else:
		_clear_standard_cam_env()
	if _current_room_has_scenic_windows and not InteriorVisualUtils._window_mats.is_empty():
		InteriorVisualUtils.sync_atmosphere()
	if room.has_method("get_building_name"):
		current_building_name = str(room.call("get_building_name"))
	elif building_id == "hq179_interior":
		current_building_name = "Kỳ Hạm HQ-179 Đinh Tiên Hoàng (Nội Thất 4 Khoang)"
	else:
		var door := get_door_by_id(building_id)
		if not door.is_empty():
			current_building_name = str(door.get("name", building_id))
		elif LEGACY_DOOR_FALLBACKS.has(building_id):
			current_building_name = str((LEGACY_DOOR_FALLBACKS[building_id] as Dictionary).get("name", building_id))
		else:
			current_building_name = building_id

	_place_player(spawn_world.origin, spawn_yaw)

	var slots: Array = []
	if room.has_method("get_activity_slots"):
		slots = room.call("get_activity_slots")
	sync_npcs_for_building(building_id, slots)
	interior_entered.emit(building_id, room, slots)
	return true


func _clear_standard_cam_env() -> void:
	if _standard_cam_env_applied:
		var cam := _find_player_camera()
		if cam != null:
			cam.environment = null
		if _standard_isolation_active and _outdoor_env != null and is_instance_valid(_outdoor_env):
			if _outdoor_env.environment == _saved_standard_cam_env:
				_outdoor_env.environment = null
		_standard_cam_env_applied = false
	_saved_standard_cam_env = null


func _unmount_current_room() -> void:
	_clear_standard_cam_env()
	_ui_live_feed_paused = false
	_current_room_has_scenic_windows = false
	_live_layer_meshes_dirty = false
	_atmo_sync_accum = 0.0
	if current_room != null and is_instance_valid(current_room):
		var parent := current_room.get_parent()
		if parent != null:
			parent.remove_child(current_room)
		current_room.queue_free()
	current_room = null
	_evict_interior_texture_cache()


func _room_has_scenic_windows(node: Node) -> bool:
	if node == null or not is_instance_valid(node) or node is SubViewport:
		return false
	var nm := node.name
	if nm == "ScenicWindow" or nm == "WindowOceanBackdrop" or nm == "ScenicSideWindowPanes":
		return true
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override is ShaderMaterial and InteriorVisualUtils._window_mats.values().has(mi.material_override):
			return true
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var sm := mi.mesh.surface_get_material(0)
			if sm is ShaderMaterial and InteriorVisualUtils._window_mats.values().has(sm):
				return true
	for c in node.get_children():
		if _room_has_scenic_windows(c):
			return true
	return false


func _evict_interior_texture_cache() -> void:
	WorldBuilderUtils.evict_interior_textures()


func _is_live_ops_room(building_id: String) -> bool:
	return (
		building_id == "uav_ops"
		or building_id == "bastion_ops"
		or building_id == "s400_ops_nw"
		or building_id == "s400_ops_ne"
		or building_id == "hq179_interior"
		or building_id == "submarine_interior"
	)


func _uses_live_layer_isolation(building_id: String) -> bool:
	return building_id == "commander_home" or building_id == "hq_command" or _is_live_ops_room(building_id)


func _ensure_commander_jeep_visible() -> void:
	var seen_kamaz := false
	for node in _exterior_nodes:
		if node != null and is_instance_valid(node) and node.name in ["CommanderJeep", "KamAZ65224"]:
			node.visible = true
			if node.name == "KamAZ65224":
				seen_kamaz = true
	if not seen_kamaz and _main_root != null and is_instance_valid(_main_root):
		var kmz := _main_root.get_node_or_null("KamAZ65224") as Node3D
		if kmz != null and is_instance_valid(kmz):
			kmz.visible = true


func _set_land_vehicles_interior_freeze(frozen: bool) -> void:
	var seen_kamaz := false
	for node in _exterior_nodes:
		if node != null and is_instance_valid(node) and node.name in ["CommanderJeep", "KamAZ65224"]:
			if node.name == "KamAZ65224":
				seen_kamaz = true
			if node.has_method("set_interior_freeze"):
				node.call("set_interior_freeze", frozen)
	if not seen_kamaz and _main_root != null and is_instance_valid(_main_root):
		var kmz := _main_root.get_node_or_null("KamAZ65224")
		if kmz != null and is_instance_valid(kmz) and kmz.has_method("set_interior_freeze"):
			kmz.call("set_interior_freeze", frozen)


func _sync_late_exterior_nodes() -> void:
	if _main_root == null or not is_instance_valid(_main_root):
		return
	for late_name: String in ["OilExportTanker", "OilAHTSVessel"]:
		var late_n := _main_root.get_node_or_null(late_name) as Node3D
		if late_n != null and is_instance_valid(late_n) and not _exterior_nodes.has(late_n):
			_exterior_nodes.append(late_n)
			_saved_exterior_vis.append(late_n.visible)


func _set_exterior_isolated(isolated: bool) -> void:
	if isolated == _standard_isolation_active:
		if not isolated:
			_ensure_commander_jeep_visible()
		return
	_standard_isolation_active = isolated
	if isolated:
		_sync_late_exterior_nodes()
		for i in range(_exterior_nodes.size()):
			var node := _exterior_nodes[i]
			if node != null and is_instance_valid(node):
				_saved_exterior_vis[i] = node.visible
				node.visible = false
		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			_outdoor_sun.visible = false
		if _outdoor_env != null and is_instance_valid(_outdoor_env):
			if _outdoor_env.environment != null and _outdoor_env.environment != _saved_standard_cam_env:
				_saved_outdoor_environment = _outdoor_env.environment
			_outdoor_env.environment = null
	else:
		for i in range(_exterior_nodes.size()):
			var node := _exterior_nodes[i]
			if node != null and is_instance_valid(node):
				if node.name in ["CommanderJeep", "KamAZ65224"]:
					node.visible = true
				else:
					node.visible = _saved_exterior_vis[i] if i < _saved_exterior_vis.size() else true
		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			_outdoor_sun.visible = true
		if _outdoor_env != null and is_instance_valid(_outdoor_env) and _saved_outdoor_environment != null:
			_outdoor_env.environment = _saved_outdoor_environment


func _set_uav_live_subpixel_muted(muted: bool) -> void:
	if muted:
		if not _uav_live_muted_nodes.is_empty():
			return
		_sync_late_exterior_nodes()
		var is_ops_feed := _is_live_ops_room(current_building_id)
		var is_hq_cctv := (current_building_id == "hq_command")
		var is_hq179_cic := (current_building_id == "hq179_interior")
		var is_sub_cic := (current_building_id == "submarine_interior")
		# For hq_command 8-channel CCTV wall: KEEP CommanderJeep, KamAZ65224, IslandTraffic, CQBoat, PSVSupplyVessel & IslandStreetLife visible!
		# Only mute distant offshore clusters (OpenOceanWorld, DK1Platform, OffshoreOilRig, FSOTanker, OilExportTanker, OilAHTSVessel) & DoorThresholdMarkers to save DC/VRAM.
		# For shore live ops rooms (uav_ops / bastion_ops / s400_ops_nw / s400_ops_ne): mute subpixel/far-off exterior subtrees invisible on 384x240 wall feed.
		# For hq179_interior & submarine_interior: KEEP OpenOceanWorld, NavalDockyard, DK1Platform, OffshoreOilRig, FSOTanker, OilExportTanker, OilAHTSVessel, surface vessels & seabed visible on Layer 1!
		# For commander_home: keep CQBoat, OpenOceanWorld, DK1Platform & IslandStreetLife visible through port windows; only hide DoorThresholdMarkers!
		var targets: Array[Node3D] = []
		for node in _exterior_nodes:
			if node == null or not is_instance_valid(node):
				continue
			if is_hq_cctv:
				if node.name in ["OpenOceanWorld", "DK1Platform", "OffshoreOilRig", "FSOTanker", "OilExportTanker", "OilAHTSVessel", "DoorThresholdMarkers"]:
					targets.append(node)
			elif is_sub_cic:
				if node.name in ["CommanderJeep", "KamAZ65224", "IslandTraffic", "HospitalAmbulance", "DoorThresholdMarkers"]:
					targets.append(node)
				elif node.name == "IslandNavRegion":
					var sl_sub := node.get_node_or_null("IslandStreetLife") as Node3D
					if sl_sub != null:
						targets.append(sl_sub)
			elif is_hq179_cic:
				if node.name in ["CommanderJeep", "KamAZ65224", "IslandTraffic", "CQBoat", "HospitalAmbulance", "DoorThresholdMarkers"]:
					targets.append(node)
				elif node.name == "IslandNavRegion":
					var sl := node.get_node_or_null("IslandStreetLife") as Node3D
					if sl != null:
						targets.append(sl)
			elif is_ops_feed:
				if node.name in ["OpenOceanWorld", "DK1Platform", "OffshoreOilRig", "FSOTanker", "OilExportTanker", "OilAHTSVessel", "PSVSupplyVessel", "CommanderJeep", "KamAZ65224", "IslandTraffic", "CQBoat", "DoorThresholdMarkers"]:
					targets.append(node)
				elif node.name == "IslandNavRegion":
					var sl := node.get_node_or_null("IslandStreetLife") as Node3D
					if sl != null:
						targets.append(sl)
			else:
				if node.name == "DoorThresholdMarkers":
					targets.append(node)
		for t in targets:
			_uav_live_muted_nodes.append(t)
			_uav_live_muted_vis.append(t.visible)
			t.visible = false
	else:
		for i in range(_uav_live_muted_nodes.size()):
			var t := _uav_live_muted_nodes[i]
			if t != null and is_instance_valid(t):
				if t.name in ["CommanderJeep", "KamAZ65224"]:
					t.visible = true
				else:
					t.visible = _uav_live_muted_vis[i] if i < _uav_live_muted_vis.size() else true
		_uav_live_muted_nodes.clear()
		_uav_live_muted_vis.clear()
		_ensure_commander_jeep_visible()


func _set_door_markers_muted(muted: bool) -> void:
	if muted:
		if _saved_door_markers_node != null and is_instance_valid(_saved_door_markers_node):
			_saved_door_markers_node.visible = false
			return
		for node in _exterior_nodes:
			if node != null and is_instance_valid(node) and node.name == "DoorThresholdMarkers":
				_saved_door_markers_node = node
				_saved_door_markers_vis = node.visible
				node.visible = false
				break
	else:
		if _saved_door_markers_node != null and is_instance_valid(_saved_door_markers_node):
			_saved_door_markers_node.visible = _saved_door_markers_vis
		_saved_door_markers_node = null


func _apply_live_layer_isolation(active: bool, room: Node3D) -> void:
	if active:
		# Keep exterior island, ocean, sky & UAV-01 alive on Visual Layer 1 for live SubViewport capture!
		_set_exterior_isolated(false)
		_set_uav_live_subpixel_muted(true)
		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			if not _live_layer_isolation_active:
				_saved_outdoor_sun_cull_mask = _outdoor_sun.light_cull_mask
				_saved_outdoor_sun_shadow = _outdoor_sun.shadow_enabled
				_saved_outdoor_sun_shadow_mode = _outdoor_sun.directional_shadow_mode
			_outdoor_sun.visible = true
			_outdoor_sun.light_cull_mask = 1
			# Skip expensive 2-split directional shadow pass on tiny 384x240 EO/IR live feed SubViewport!
			_outdoor_sun.shadow_enabled = false
		if _outdoor_env != null and is_instance_valid(_outdoor_env) and _outdoor_env.environment == null and _saved_outdoor_environment != null:
			_outdoor_env.environment = _saved_outdoor_environment

		# Isolate interior room geometry & unshadowed interior lights strictly onto Visual Layer 2!
		if room != null and is_instance_valid(room):
			_set_visual_layers_recursive(room, 2)
			_set_light_cull_mask_recursive(room, 2)

		# Move Player Avatar meshes to Layer 2 and aim Player Camera3D strictly at Layer 2 with clean interior Environment!
		if _player != null and is_instance_valid(_player):
			var avatar_root := _player.get_node_or_null("AvatarRoot")
			if avatar_root != null:
				_set_visual_layers_recursive(avatar_root, 2)
			var cam := _find_player_camera()
			if cam != null:
				if not _live_layer_isolation_active:
					_saved_cam_cull_mask = cam.cull_mask
				cam.cull_mask = 2
				var cam_env: Environment = null
				if room != null and is_instance_valid(room) and room.has_method("get_camera_environment"):
					cam_env = room.call("get_camera_environment") as Environment
				cam.environment = cam_env

		_live_layer_isolation_active = true
		_live_layer_meshes_dirty = false
		_layer_sync_accum = 0.0
		_sync_live_layer_npcs(true)
	else:
		_external_uav_pilot_view = false
		_set_door_markers_muted(false)
		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			_outdoor_sun.directional_shadow_mode = _saved_outdoor_sun_shadow_mode
		if not _live_layer_isolation_active:
			return
		_live_layer_isolation_active = false
		_live_layer_meshes_dirty = false
		_layer_sync_accum = 0.0
		_set_uav_live_subpixel_muted(false)

		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			_outdoor_sun.light_cull_mask = _saved_outdoor_sun_cull_mask
			_outdoor_sun.shadow_enabled = _saved_outdoor_sun_shadow
			_outdoor_sun.directional_shadow_mode = _saved_outdoor_sun_shadow_mode

		if _player != null and is_instance_valid(_player):
			var cam := _find_player_camera()
			if cam != null:
				cam.cull_mask = _saved_cam_cull_mask
				cam.environment = null
			var avatar_root := _player.get_node_or_null("AvatarRoot")
			if avatar_root != null:
				_set_visual_layers_recursive(avatar_root, 1)

		_sync_live_layer_npcs(false)


func _sync_live_layer_npcs(enable_layer2: bool) -> void:
	if not enable_layer2:
		for npc in _live_layer_npcs:
			if npc != null and is_instance_valid(npc):
				_set_visual_layers_recursive(npc, 1)
		_live_layer_npcs.clear()
		var tree_off := get_tree()
		if tree_off != null:
			for npc in tree_off.get_nodes_in_group("island_npcs"):
				if npc != null and is_instance_valid(npc):
					_set_visual_layers_recursive(npc, 1)
		return

	var tree := get_tree()
	if tree == null:
		return
	var next_layer2: Array[Node] = []
	var outdoor_npc_layer: int = 1 if (_external_uav_pilot_view or is_cctv_outdoor_view_active()) else 4
	for npc in tree.get_nodes_in_group("island_npcs"):
		if npc == null or not is_instance_valid(npc):
			continue
		var staged: bool = bool(npc.get("_staged_indoors"))
		if staged:
			_set_visual_layers_recursive(npc, 2)
			next_layer2.append(npc)
		else:
			# Park subpixel outdoor NPCs on Layer 4 during uav_ops wall feed; keep Layer 1 during HQ CCTV or fullscreen UAV pilot view!
			_set_visual_layers_recursive(npc, outdoor_npc_layer)
	_live_layer_npcs = next_layer2


func register_live_layer_npc(npc: Node3D) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	if not _live_layer_isolation_active:
		return
	if not _live_layer_npcs.has(npc):
		_live_layer_npcs.append(npc)
	_set_visual_layers_recursive(npc, 2)


func unregister_live_layer_npc(npc: Node3D) -> void:
	if npc == null or not is_instance_valid(npc):
		return
	_live_layer_npcs.erase(npc)
	var target_layer: int = 1
	if _live_layer_isolation_active and not _external_uav_pilot_view and not is_cctv_outdoor_view_active():
		target_layer = 4
	_set_visual_layers_recursive(npc, target_layer)


func _refresh_live_layer_dynamic_meshes(force_full_refresh: bool = false) -> void:
	if not _live_layer_isolation_active:
		return
	if force_full_refresh and _player != null and is_instance_valid(_player):
		var avatar_root := _player.get_node_or_null("AvatarRoot")
		if avatar_root != null:
			_set_visual_layers_recursive(avatar_root, 2)
	var outdoor_npc_layer: int = 1 if (_external_uav_pilot_view or is_cctv_outdoor_view_active()) else 4
	for i in range(_live_layer_npcs.size() - 1, -1, -1):
		var npc := _live_layer_npcs[i]
		if npc == null or not is_instance_valid(npc):
			_live_layer_npcs.remove_at(i)
			continue
		if not bool(npc.get("_staged_indoors")):
			_set_visual_layers_recursive(npc, outdoor_npc_layer)
			_live_layer_npcs.remove_at(i)
			continue
		if force_full_refresh:
			_set_visual_layers_recursive(npc, 2)


func _find_player_camera() -> Camera3D:
	if _player == null or not is_instance_valid(_player):
		return null
	var cam := _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if cam != null:
		return cam
	return _find_first_camera_recursive(_player)


func _find_first_camera_recursive(node: Node) -> Camera3D:
	if node is Camera3D:
		return node as Camera3D
	for c in node.get_children():
		var found := _find_first_camera_recursive(c)
		if found != null:
			return found
	return null


func _find_world_environment_recursive(node: Node) -> WorldEnvironment:
	if node is WorldEnvironment:
		return node as WorldEnvironment
	for c in node.get_children():
		var found := _find_world_environment_recursive(c)
		if found != null:
			return found
	return null


func _set_visual_layers_recursive(node: Node, layer_mask: int) -> void:
	if node == null or not is_instance_valid(node) or node is SubViewport:
		return
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layer_mask
	for c in node.get_children():
		_set_visual_layers_recursive(c, layer_mask)


func _set_light_cull_mask_recursive(node: Node, mask: int) -> void:
	if node == null or not is_instance_valid(node) or node is SubViewport:
		return
	if node is Light3D:
		(node as Light3D).light_cull_mask = mask
	for c in node.get_children():
		_set_light_cull_mask_recursive(c, mask)


func _place_player(world_pos: Vector3, yaw_rad: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	if _player.has_method("teleport_to"):
		_player.call("teleport_to", world_pos, yaw_rad)
	else:
		_player.global_position = world_pos
		_player.rotation.y = yaw_rad
		_player.velocity = Vector3.ZERO


func _fade_to(target_alpha: float, duration: float) -> void:
	if _fade_rect == null:
		return
	_fade_rect.visible = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade_rect, "color:a", clampf(target_alpha, 0.0, 1.0), maxf(duration, 0.01))
	await tw.finished
	if target_alpha <= 0.001:
		_fade_rect.color.a = 0.0
		_fade_rect.visible = false
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
