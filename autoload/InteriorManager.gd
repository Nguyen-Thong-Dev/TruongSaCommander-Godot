extends Node

## Wave 3 Interior Streaming & Isolation Manager (Autoload: InteriorManager)
## Manages all 20 walkable building interiors on Dao Truong Sa Lon & SSN-189 Bach Dang:
## - Smooth 0.25s fade-out -> interior swap -> 0.25s fade-in via CanvasLayer (layer = 95)
## - Complete outdoor isolation: hides exterior world, single DirectionalLight3D & outdoor WorldEnvironment
##   so every room's LightmapGI + InteriorWorldEnvironment renders cleanly with 0 sky bleed & 60 FPS Metal
## - Instant non-tweened mode (`immediate = true`) for automated headless verification
## - Clean Wave 4 NPC activity-slot hook (`sync_npcs_for_building`)

signal interior_entered(building_id: String, room_node: Node3D, activity_slots: Array)
signal interior_exiting(building_id: String)
signal interior_exited(building_id: String)

const FADE_DURATION: float = 0.25
const INTERIOR_STAGE_POS := Vector3(0.0, -180.0, 0.0)
const DOOR_INTERACT_RADIUS: float = 3.4

## Scene registry mapping all 20 building_ids to their packed interior scenes
const BUILDING_SCENES: Dictionary = {
	"commander_home": "res://scenes/interiors/CommanderHomeInterior.tscn",
	"commander_office": "res://scenes/interiors/CommanderOfficeInterior.tscn",
	"radar_ops": "res://scenes/interiors/RadarOpsRoomInterior.tscn",
	"hq_command": "res://scenes/interiors/HQCommandInterior.tscn",
	"marine_barracks": "res://scenes/interiors/MarineBarracksInterior.tscn",
	"meteo_station": "res://scenes/interiors/MeteoStationInterior.tscn",
	"submarine_interior": "res://scenes/interiors/SubmarineInterior.tscn",
	"guest_house": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_1": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_2": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_3": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_4": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_5": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"civilian_house_6": "res://scenes/interiors/CivilianHousesInterior.tscn",
	"medical_clinic": "res://scenes/interiors/PublicServicesInterior.tscn",
	"school": "res://scenes/interiors/PublicServicesInterior.tscn",
	"library_hall": "res://scenes/interiors/PublicServicesInterior.tscn",
	"mainland_terminal": "res://scenes/interiors/PublicServicesInterior.tscn",
	"town_cafe": "res://scenes/interiors/PublicServicesInterior.tscn",
	"seafood_house": "res://scenes/interiors/PublicServicesInterior.tscn",
}

## Verified 20 Exterior Door Catalog — every door & return coordinate clears wall colliders >= 1.0m
const EXTERIOR_DOORS: Array[Dictionary] = [
	{
		"id": "commander_home",
		"name": "Nhà Riêng Thủ Trưởng",
		"prompt": "[E] 🏠 Vào Nhà Riêng Thủ Trưởng",
		"door_pos": Vector3(115.85, 2.85, -125.20),
		"return_pos": Vector3(113.20, 2.62, -125.20),
		"return_yaw": PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "commander_office",
		"name": "Phòng Làm Việc Thủ Trưởng",
		"prompt": "[E] 🏛 Vào Phòng Làm Việc Thủ Trưởng (Cánh Đông)",
		"door_pos": Vector3(14.0, 2.52, -209.0),
		"return_pos": Vector3(14.0, 2.65, -206.6),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "hq_command",
		"name": "Sảnh Đài Chỉ Huy Trường Sa",
		"prompt": "[E] 🏛 Vào Sảnh Đài Chỉ Huy Trường Sa",
		"door_pos": Vector3(0.0, 2.52, -207.2),
		"return_pos": Vector3(0.0, 2.65, -204.5),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "radar_ops",
		"name": "Phòng Điều Hành Trạm Radar",
		"prompt": "[E] 📡 Vào Phòng Điều Hành Trạm Radar",
		"door_pos": Vector3(-64.0, 2.52, -219.5),
		"return_pos": Vector3(-64.0, 2.65, -217.0),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "marine_barracks",
		"name": "Doanh Trại Lữ Đoàn HQĐB 147",
		"prompt": "[E] 🪖 Vào Doanh Trại Lữ Đoàn HQĐB 147",
		"door_pos": Vector3(196.0, 2.80, -219.2),
		"return_pos": Vector3(196.0, 2.65, -216.6),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "meteo_station",
		"name": "Trạm Khí Tượng Thủy Văn",
		"prompt": "[E] 🌤 Vào Trạm Khí Tượng Thủy Văn",
		"door_pos": Vector3(-174.0, 2.48, -252.8),
		"return_pos": Vector3(-174.0, 2.65, -250.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "submarine_interior",
		"name": "Tàu Ngầm Hạt Nhân SSN-189 Bạch Đằng",
		"prompt": "[E] ⚓ Xuống Khoang Tàu Ngầm SSN-189 (5 Khoang)",
		"door_pos": Vector3(58.0, 2.85, 4.4),
		"return_pos": Vector3(58.0, 3.02, 2.2),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "guest_house",
		"name": "Nhà Khách Thủ Đô",
		"prompt": "[E] 🏨 Vào Nhà Khách Thủ Đô",
		"door_pos": Vector3(-34.2, 2.52, -172.0),
		"return_pos": Vector3(-31.8, 2.65, -172.0),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_1",
		"name": "Nhà Dân Số 1 (Gia đình Anh Minh)",
		"prompt": "[E] 🏡 Ghé Thăm Nhà Dân Số 1 (Anh Minh)",
		"door_pos": Vector3(-104.0, 2.48, -213.0),
		"return_pos": Vector3(-104.0, 2.62, -210.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_2",
		"name": "Nhà Dân Số 2 (Gia đình Chị Lan)",
		"prompt": "[E] 🏡 Ghé Thăm Nhà Dân Số 2 (Chị Lan)",
		"door_pos": Vector3(-124.0, 2.48, -213.0),
		"return_pos": Vector3(-124.0, 2.62, -210.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_3",
		"name": "Nhà Dân Số 3 (Gia đình Chú Hải)",
		"prompt": "[E] 🏡 Ghé Thăm Nhà Dân Số 3 (Chú Hải)",
		"door_pos": Vector3(-168.0, 2.48, -213.0),
		"return_pos": Vector3(-168.0, 2.62, -210.4),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_4",
		"name": "Nhà Dân Số 4 (Gia đình Cô Hoa)",
		"prompt": "[E] 🏡 Ghé Thăm Nhà Dân Số 4 (Cô Hoa)",
		"door_pos": Vector3(-104.0, 2.48, -177.0),
		"return_pos": Vector3(-104.0, 2.62, -179.6),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_5",
		"name": "Nhà Dân Số 5 (Gia đình Anh Tuấn)",
		"prompt": "[E] 🏡 Ghé Thăm Nhà Dân Số 5 (Anh Tuấn)",
		"door_pos": Vector3(-168.0, 2.48, -177.0),
		"return_pos": Vector3(-168.0, 2.62, -179.6),
		"return_yaw": 0.0,
		"radius": 3.4,
	},
	{
		"id": "civilian_house_6",
		"name": "Nhà Dân Số 6 (Gia đình Chú Sơn)",
		"prompt": "[E] 🏡 Ghé Thăm Nhà Dân Số 6 (Chú Sơn)",
		"door_pos": Vector3(-195.8, 2.48, -196.0),
		"return_pos": Vector3(-193.2, 2.62, -196.0),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "medical_clinic",
		"name": "Trạm Y Tế Quân Dân Y",
		"prompt": "[E] 🏥 Vào Trạm Y Tế Quân Dân Y",
		"door_pos": Vector3(-132.0, 2.48, -168.0),
		"return_pos": Vector3(-134.8, 2.62, -168.0),
		"return_yaw": PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "school",
		"name": "Trường Tiểu Học Trường Sa",
		"prompt": "[E] 🏫 Vào Trường Tiểu Học Trường Sa",
		"door_pos": Vector3(-142.0, 2.52, -232.6),
		"return_pos": Vector3(-142.0, 2.65, -230.0),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "library_hall",
		"name": "Nhà Văn Hóa & Thư Viện Trường Sa",
		"prompt": "[E] 📚 Vào Nhà Văn Hóa & Thư Viện",
		"door_pos": Vector3(-209.0, 2.48, -218.0),
		"return_pos": Vector3(-206.4, 2.62, -218.0),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "mainland_terminal",
		"name": "Nhà Ga Cảng Khách & Bưu Cục",
		"prompt": "[E] 🚢 Vào Nhà Ga Cảng Khách & Bưu Cục",
		"door_pos": Vector3(-56.0, 2.85, -38.8),
		"return_pos": Vector3(-56.0, 3.02, -36.0),
		"return_yaw": PI,
		"radius": 3.4,
	},
	{
		"id": "town_cafe",
		"name": "Quán Nước & Tạp Hóa Quân Dân",
		"prompt": "[E] ☕ Vào Quán Nước & Tạp Hóa Quân Dân",
		"door_pos": Vector3(-210.8, 2.48, -172.0),
		"return_pos": Vector3(-208.2, 2.62, -172.0),
		"return_yaw": -PI * 0.5,
		"radius": 3.4,
	},
	{
		"id": "seafood_house",
		"name": "Trạm Thu Mua Hải Sản Âu Tàu",
		"prompt": "[E] 🐟 Vào Trạm Thu Mua Hải Sản Âu Tàu",
		"door_pos": Vector3(-174.0, 2.65, -122.85),
		"return_pos": Vector3(-174.0, 2.82, -120.2),
		"return_yaw": PI,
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

var _main_root: Node3D = null
var _player: CharacterBody3D = null
var _exterior_nodes: Array[Node3D] = []
var _saved_exterior_vis: Array[bool] = []
var _outdoor_env: WorldEnvironment = null
var _saved_outdoor_environment: Environment = null
var _outdoor_sun: DirectionalLight3D = null
var _stage_node: Node3D = null

var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _door_lookup: Dictionary = {}


func _ready() -> void:
	_door_lookup.clear()
	for door in EXTERIOR_DOORS:
		_door_lookup[str(door["id"])] = door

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


func _process(_delta: float) -> void:
	if is_inside_interior:
		InteriorVisualUtils.sync_atmosphere()


func is_in_interior() -> bool:
	return is_inside_interior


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
	_outdoor_env = outdoor_env
	if _outdoor_env != null and _outdoor_env.environment != null:
		_saved_outdoor_environment = _outdoor_env.environment
	_outdoor_sun = outdoor_sun
	_stage_node = stage_node
	if _stage_node != null:
		_stage_node.global_position = INTERIOR_STAGE_POS


func get_exterior_doors() -> Array[Dictionary]:
	return EXTERIOR_DOORS


func get_door_by_id(building_id: String) -> Dictionary:
	return _door_lookup.get(building_id, {})


func find_nearest_door(world_pos: Vector3, max_radius: float = DOOR_INTERACT_RADIUS) -> Dictionary:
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
	if not BUILDING_SCENES.has(building_id):
		push_error("[InteriorManager] Unknown building_id: %s" % building_id)
		return false
	if _stage_node == null or _player == null:
		push_error("[InteriorManager] World context not registered before enter_building(%s)" % building_id)
		return false

	if is_inside_interior:
		return await transfer_to_interior(building_id, immediate)

	is_transitioning = true

	var door := get_door_by_id(building_id)
	if not door.is_empty():
		saved_exterior_pos = door["return_pos"]
		saved_exterior_yaw = float(door["return_yaw"])
	else:
		saved_exterior_pos = _player.global_position
		saved_exterior_yaw = _player.rotation.y

	if not immediate:
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", true)
		await _fade_to(1.0, FADE_DURATION)

	_set_exterior_isolated(true)
	var ok := _mount_room(building_id)
	if not ok:
		_set_exterior_isolated(false)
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
	if not BUILDING_SCENES.has(target_building_id):
		push_error("[InteriorManager] Unknown target_building_id: %s" % target_building_id)
		return false
	if not is_inside_interior:
		return await enter_building(target_building_id, immediate)

	is_transitioning = true
	var previous_id := current_building_id

	if not immediate:
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", true)
		await _fade_to(1.0, FADE_DURATION)

	interior_exiting.emit(previous_id)
	sync_npcs_for_building("", [])
	_unmount_current_room()

	# Update saved exterior return door to match the new room's exterior exit (e.g., HQ -> Commander Office)
	var target_door := get_door_by_id(target_building_id)
	if not target_door.is_empty():
		saved_exterior_pos = target_door["return_pos"]
		saved_exterior_yaw = float(target_door["return_yaw"])

	var ok := _mount_room(target_building_id)
	if not ok:
		_set_exterior_isolated(false)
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


func exit_to_island(immediate: bool = false) -> bool:
	if is_transitioning or not is_inside_interior:
		return false

	is_transitioning = true
	var exiting_id := current_building_id

	if not immediate:
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", false)
		await _fade_to(1.0, FADE_DURATION)

	interior_exiting.emit(exiting_id)
	sync_npcs_for_building("", [])
	_unmount_current_room()
	_set_exterior_isolated(false)

	# Teleport back to safe exterior return point BEFORE clearing is_inside_interior
	_place_player(saved_exterior_pos, saved_exterior_yaw)

	is_inside_interior = false
	current_building_id = ""
	current_building_name = ""
	interior_exited.emit(exiting_id)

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

	_stage_node.add_child(room)

	var spawn_local := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 0.0))
	if room.has_method("get_spawn_transform"):
		spawn_local = room.call("get_spawn_transform")
	var spawn_world: Transform3D = room.global_transform * spawn_local
	var spawn_yaw := spawn_world.basis.get_euler().y

	is_inside_interior = true
	current_building_id = building_id
	current_room = room
	InteriorVisualUtils.sync_atmosphere()
	if room.has_method("get_building_name"):
		current_building_name = str(room.call("get_building_name"))
	else:
		var door := get_door_by_id(building_id)
		current_building_name = str(door.get("name", building_id))

	_place_player(spawn_world.origin, spawn_yaw)

	var slots: Array = []
	if room.has_method("get_activity_slots"):
		slots = room.call("get_activity_slots")
	sync_npcs_for_building(building_id, slots)
	interior_entered.emit(building_id, room, slots)
	return true


func _unmount_current_room() -> void:
	if current_room != null and is_instance_valid(current_room):
		var parent := current_room.get_parent()
		if parent != null:
			parent.remove_child(current_room)
		current_room.queue_free()
	current_room = null


func _set_exterior_isolated(isolated: bool) -> void:
	if isolated:
		for i in range(_exterior_nodes.size()):
			var node := _exterior_nodes[i]
			if node != null and is_instance_valid(node):
				_saved_exterior_vis[i] = node.visible
				node.visible = false
		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			_outdoor_sun.visible = false
		if _outdoor_env != null and is_instance_valid(_outdoor_env):
			if _outdoor_env.environment != null:
				_saved_outdoor_environment = _outdoor_env.environment
			_outdoor_env.environment = null
	else:
		for i in range(_exterior_nodes.size()):
			var node := _exterior_nodes[i]
			if node != null and is_instance_valid(node):
				node.visible = _saved_exterior_vis[i] if i < _saved_exterior_vis.size() else true
		if _outdoor_sun != null and is_instance_valid(_outdoor_sun):
			_outdoor_sun.visible = true
		if _outdoor_env != null and is_instance_valid(_outdoor_env) and _saved_outdoor_environment != null:
			_outdoor_env.environment = _saved_outdoor_environment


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
	tw.tween_property(_fade_rect, "color:a", clampf(target_alpha, 0.0, 1.0), maxf(duration, 0.01))
	await tw.finished
	if target_alpha <= 0.001:
		_fade_rect.color.a = 0.0
		_fade_rect.visible = false
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
