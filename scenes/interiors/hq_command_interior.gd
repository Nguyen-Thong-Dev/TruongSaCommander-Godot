extends Node3D
class_name HQCommandInterior

## Grand HQ Command & Briefing Hall ("Sảnh Đài Chỉ Huy Trường Sa" — building_id: "hq_command")
## V2.0 Phase 4 Overhaul (18m x 13m x 4.4m, Metal iOS 60 FPS):
## - ZERO LightmapGI! Focused soft-shadow SpotLight3D over 3D Sandtable + Ceremonial OmniLight3D + warm fill
## - Dignified sculpted multi-part bronze Ho Chi Minh bust on marble/velvet dais flanked by crisp vn_flag.png,
##   art_party_flag.png & national_emblem.png
## - Centerpiece carved mahogany & glass-rimmed 3D Truong Sa Archipelago Sandtable with glowing turquoise sea bed,
##   miniature Truong Sa Lon (lighthouse, runway 09/27, pier, flag), 7 atolls, DK1/15 & sculpted miniature naval fleet!
## - Framed East Sea Strategic Chart & Truong Sa Sunrise paintings + live sunlit Scenic Coastal Windows
## - Preserves connecting portal "portal:commander_office", "inspect_sandtable", "exit_to_island" & 4 briefing slots!

const ROOM_W: float = 18.0
const ROOM_D: float = 13.0
const ROOM_H: float = 4.40

var _building_id: String = "hq_command"
var _building_name: String = "Sảnh Đài Chỉ Huy Trường Sa"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _ops_radar_sweep: Node3D = null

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


func _ready() -> void:
	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell()
	_build_spawn_and_portals()
	_build_ceremonial_stage_and_bust()
	_build_3d_archipelago_sandtable()
	_build_briefing_chairs_art_and_windows()


func _process(delta: float) -> void:
	if _ops_radar_sweep != null:
		_ops_radar_sweep.rotation.y = fposmod(_ops_radar_sweep.rotation.y + delta * 1.9, TAU)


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
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 4.35))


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
		"portal:commander_office":
			return {
				"toast": "Vào Phòng Làm Việc Thủ Trưởng...",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "commander_office",
			}
		"inspect_sandtable":
			return {
				"toast": "Sa bàn 3D Quần đảo Trường Sa: Đảo Trường Sa Lớn, Song Tử Tây, Sinh Tồn, Nam Yết, DK1/15 & biên đội SSN-189 / Molniya 375-377-378 / HQ-561!",
				"modal": "",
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
	_m_floor_marble = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.94, 0.91), Vector3(0.46, 0.46, 0.46), 0.62, 0.36)
	_m_floor_border = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.28, 0.32, 0.38), Vector3(0.50, 0.50, 0.50), 0.32, 0.38)
	_m_carpet = InteriorVisualUtils.make_fabric_mat(Color(0.64, 0.09, 0.10), 0.90)
	_m_carpet_gold = InteriorVisualUtils.make_fabric_mat(Color(0.90, 0.74, 0.24), 0.78)
	_m_wall_cream = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.97, 0.95, 0.90), Vector3(0.28, 0.28, 0.28), 0.22, 0.88)
	_m_wainscot = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.64, 0.48, 0.35), Vector3(0.52, 0.52, 0.52), 0.60, 0.54)
	_m_ceiling = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.97, 0.96, 0.93), Vector3(0.26, 0.26, 0.26), 0.12, 0.90)
	_m_mahogany = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.52, 0.38), Vector3(0.56, 0.56, 0.56), 0.54, 0.44)
	_m_velvet_red = InteriorVisualUtils.make_fabric_mat(Color(0.62, 0.07, 0.08), 0.90)
	_m_marble_white = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.94, 0.92), Vector3(0.40, 0.40, 0.40), 0.15, 0.24)
	_m_leather = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.15, 0.12, 0.11), Vector3(1.1, 1.1, 1.1), 0.14, 0.46)
	_m_island_green = InteriorVisualUtils.make_pbr_mat("tropical_grass", Color(0.22, 0.58, 0.28), Vector3(2.2, 2.2, 2.2), 0.25, 0.76)
	_m_sand = InteriorVisualUtils.make_pbr_mat("coral_sand", Color(0.92, 0.84, 0.64), Vector3(2.0, 2.0, 2.0), 0.35, 0.82)

	_m_bronze = StandardMaterial3D.new()
	_m_bronze.albedo_color = Color(0.85, 0.66, 0.28)
	_m_bronze.roughness = 0.28
	_m_bronze.metallic = 0.68

	_m_led_white = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.98, 0.92), Color(1.0, 0.95, 0.84), 2.3)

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
	# Bright dignified ceremonial HQ hall lighting (ambient 0.60, Metal 60 FPS!)
	var hq_env := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.68, 0.74, 0.78),
		Color(0.96, 0.96, 0.94),
		0.60,
		0.30,
		0.06
	)
	if hq_env != null and hq_env.environment != null:
		hq_env.environment.ambient_light_energy = 0.60
		hq_env.environment.ambient_light_color = Color(0.96, 0.96, 0.94)

	# 1. Focused Overhead SpotLight3D illuminating the 3D Truong Sa Sandtable + Unshadowed Fill Lights!
	InteriorVisualUtils.add_shadow_spot_light(
		self,
		Vector3(0.0, 4.18, -0.35),
		Vector3(0.0, 0.92, -0.35),
		Color(0.96, 0.99, 1.0),
		2.45,
		7.8,
		58.0,
		2.0
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 3.80, -3.55),
		Color(0.99, 0.97, 0.92),
		1.35,
		18.5,
		1.04
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 3.65, 3.65),
		Color(0.98, 0.97, 0.94),
		1.05,
		18.5,
		1.04
	)

	# 6 Architectural Recessed Ceiling Troffers + Central Sandtable Gallery Canopy Frame
	for cx: float in [-5.4, 0.0, 5.4]:
		for cz: float in [-3.3, 3.1]:
			InteriorVisualUtils.add_box(self, Vector3(cx, ROOM_H - 0.05, cz), Vector3(2.30, 0.08, 0.94), _m_mahogany, false, false)
			InteriorVisualUtils.add_box(self, Vector3(cx, ROOM_H - 0.07, cz), Vector3(2.12, 0.05, 0.76), _m_led_white, false, false)
	InteriorVisualUtils.add_ceiling_fixture(self, Vector3(0.0, ROOM_H, -0.35), Color(0.96, 0.98, 1.0), 0.56, 2.8)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 9.0
	var hd := ROOM_D * 0.5 # 6.5
	var wt := 0.38
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Sealed Marble-Tile Floor (top strictly Y = 0.0, cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_marble, true, false, "Floor")
	# Perimeter dark-slate decorative floor border inlay
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.006, -hd + 0.55), Vector3(ROOM_W - 0.4, 0.012, 0.48), _m_floor_border, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.006,  hd - 0.55), Vector3(ROOM_W - 0.4, 0.012, 0.48), _m_floor_border, false, false)
	# Ceremonial crimson entrance carpet runner from South doors to Sandtable
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008, 3.85), Vector3(2.90, 0.014, 4.90), _m_carpet, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-1.32, 0.012, 3.85), Vector3(0.09, 0.010, 4.76), _m_carpet_gold, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.32, 0.012, 3.85), Vector3(0.09, 0.010, 4.76), _m_carpet_gold, false, false)

	# Sealed Ceiling at Y = 4.40 + Crown Molding
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, false, "Ceiling")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.09, -hd + 0.06), Vector3(ROOM_W, 0.18, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.09,  hd - 0.06), Vector3(ROOM_W, 0.18, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.06, ROOM_H - 0.09, 0.0), Vector3(0.12, 0.18, ROOM_D), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.06, ROOM_H - 0.09, 0.0), Vector3(0.12, 0.18, ROOM_D), _m_mahogany, false, false)

	# 4 Sealed Shadow-Casting Perimeter Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, true, "WallEast")

	# Warm Mahogany Wainscoting + Architectural Marble Pilaster Columns with Gold Capitals
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.72, -hd + 0.035), Vector3(ROOM_W, 1.44, 0.07), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.72,  hd - 0.035), Vector3(ROOM_W, 1.44, 0.07), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.035, 0.72, 0.0), Vector3(0.07, 1.44, ROOM_D), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.035, 0.72, 0.0), Vector3(0.07, 1.44, ROOM_D), _m_wainscot, false, false)
	for px: float in [-8.74, 8.74]:
		for pz: float in [-4.2, -0.35, 3.9]:
			InteriorVisualUtils.add_box(shell, Vector3(px, ROOM_H * 0.5, pz), Vector3(0.42, ROOM_H, 0.42), _m_marble_white, false, true)
			InteriorVisualUtils.add_box(shell, Vector3(px, ROOM_H - 0.22, pz), Vector3(0.48, 0.14, 0.48), m_gold, false, false)


func _build_spawn_and_portals() -> void:
	# SpawnPoint looks straight -Z over the illuminated 3D Truong Sa Sandtable toward the Ho Chi Minh Bust!
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 4.35)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Portal 1: Grand South Exit Doors ("exit_to_island")
	var exit_d := Node3D.new()
	exit_d.name = "ExitDoor"
	exit_d.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.08)
	add_child(exit_d)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.42, 0.0), Vector3(2.62, 2.84, 0.16), _m_mahogany, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.56, 1.32, -0.05), Vector3(1.08, 2.60, 0.08), _m_wainscot, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.56, 1.32, -0.05), Vector3(1.08, 2.60, 0.08), _m_wainscot, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.12, 1.15, -0.11), Vector3(0.06, 0.28, 0.06), m_gold, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.12, 1.15, -0.11), Vector3(0.06, 0.28, 0.06), m_gold, false, false)
	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", Vector3(0.0, 1.20, 5.85), 2.8)

	# Portal 2: East Ceremonial Doors -> Commander's Office ("portal:commander_office")
	var off_d := Node3D.new()
	off_d.name = "PortalToCommanderOffice"
	off_d.position = Vector3(ROOM_W * 0.5 - 0.08, 0.0, 1.50)
	add_child(off_d)
	InteriorVisualUtils.add_box(off_d, Vector3(0.0, 1.36, 0.0), Vector3(0.16, 2.72, 2.28), _m_mahogany, false, true)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.05, 1.26, -0.50), Vector3(0.08, 2.48, 0.96), _m_wainscot, false, true)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.05, 1.26,  0.50), Vector3(0.08, 2.48, 0.96), _m_wainscot, false, true)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.11, 1.12, -0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.11, 1.12,  0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.08, 2.94, 0.0), Vector3(0.06, 0.30, 1.90), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(off_d, Vector3(-0.11, 2.94, 0.0), Vector3(0.03, 0.20, 1.76), m_gold, false, false)
	_register_interactable("portal:commander_office", "[E] 🎖️ Vào Phòng Làm Việc Thủ Trưởng", Vector3(8.30, 1.20, 1.50), 2.8)


func _build_sculpted_ho_chi_minh_bust(parent: Node3D, base_y: float, z_ofs: float) -> void:
	var bust := Node3D.new()
	bust.name = "HoChiMinhSculptedBust"
	bust.position = Vector3(0.0, base_y, z_ofs)
	parent.add_child(bust)

	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.055, 0.0), 0.18, 0.25, 0.11, _m_bronze, false, true, 16)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.14, 0.0), 0.14, 0.17, 0.08, _m_bronze, false, true, 14)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.32, 0.0), 0.24, 0.16, 0.32, _m_bronze, false, true, 16)
	for sx: float in [-1.0, 1.0]:
		var sh := _add_sphere(bust, Vector3(sx * 0.23, 0.37, 0.0), 0.15, 0.26, _m_bronze, true)
		sh.scale = Vector3(1.14, 0.92, 0.78)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.51, 0.0), 0.12, 0.14, 0.085, _m_bronze, false, true, 16)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.60, 0.0), 0.095, 0.11, 0.13, _m_bronze, false, true, 14)
	var head := _add_sphere(bust, Vector3(0.0, 0.79, 0.015), 0.165, 0.40, _m_bronze, true)
	head.scale = Vector3(0.95, 1.04, 1.00)
	for sx: float in [-1.0, 1.0]:
		var hair := _add_sphere(bust, Vector3(sx * 0.135, 0.83, -0.025), 0.072, 0.17, _m_bronze, false)
		hair.scale = Vector3(0.65, 1.0, 1.15)
	_add_sphere(bust, Vector3(0.0, 0.85, -0.105), 0.13, 0.21, _m_bronze, false)
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.80, 0.155), Vector3(0.034, 0.08, 0.048), _m_bronze, false, false)
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.72, 0.158), Vector3(0.10, 0.03, 0.038), _m_bronze, false, false)
	var beard := InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.61, 0.132), 0.068, 0.018, 0.17, _m_bronze, false, false, 12)
	beard.rotation.x = 0.18


func _build_ceremonial_stage_and_bust() -> void:
	# North Ceremonial Dais with Sculpted Ho Chi Minh Bust, National Emblem, VN Flag & Party Flag
	var stg := Node3D.new()
	stg.name = "HQCeremonialStage"
	stg.position = Vector3(0.0, 0.0, -5.55)
	add_child(stg)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Ceremonial crimson-carpeted dais with brass nosing trim
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.11, 0.15), Vector3(8.20, 0.22, 1.85), _m_carpet, true, true, "CeremonialDais")
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.22, 1.08), Vector3(8.24, 0.03, 0.06), m_gold, false, false)
	# Pleated crimson velvet wall backdrop + gold cornice + warm uplight bar
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 2.28, -0.84), Vector3(7.90, 3.92, 0.10), _m_velvet_red, false, true)
	for pi in range(11):
		var px := -3.50 + float(pi) * 0.70
		InteriorVisualUtils.add_cyl(stg, Vector3(px, 2.28, -0.78), 0.10, 0.11, 3.84, _m_velvet_red, false, false, 8)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 4.16, -0.76), Vector3(8.10, 0.22, 0.18), m_gold, false, true)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 4.02, -0.68), Vector3(4.60, 0.05, 0.06), _m_led_white, false, false)

	# Centered Quốc Huy Việt Nam emblem pushed cleanly in front of pleated velvet curtains (curtain front = -0.67 -> frame at -0.58)!
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 3.44, -0.68), Vector3(0.26, 0.26, 0.20), m_gold, false, false)
	InteriorVisualUtils.add_framed_artwork(stg, Vector3(0.0, 3.44, -0.58), 0.0, Vector2(0.88, 0.88), "national_emblem.png", m_gold, 0.08)

	# Stepped Marble Pedestal & Sculpted Bronze Ho Chi Minh Bust
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.34, -0.10), Vector3(1.38, 0.24, 1.06), _m_marble_white, true, true)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 1.00, -0.10), Vector3(0.96, 1.12, 0.76), _m_marble_white, true, true)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 1.59, -0.10), Vector3(1.08, 0.10, 0.88), _m_velvet_red, false, true)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 1.16, 0.295), Vector3(0.66, 0.86, 0.04), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(stg, Vector3(0.0, 0.74, 0.308), Vector3(0.68, 0.06, 0.045), m_gold, false, false)
	_build_sculpted_ho_chi_minh_bust(stg, 1.64, -0.10)

	# Flanking National Flag (Left: vn_flag.png) & Party Flag (Right: art_party_flag.png) on golden standards
	for side: float in [-1.0, 1.0]:
		var fx: float = side * 2.95
		InteriorVisualUtils.add_cyl(stg, Vector3(fx, 0.31, -0.22), 0.24, 0.28, 0.18, _m_mahogany, false, true, 14)
		InteriorVisualUtils.add_cyl(stg, Vector3(fx, 2.02, -0.22), 0.036, 0.046, 3.36, m_gold, false, true, 12)
		InteriorVisualUtils.add_cyl(stg, Vector3(fx, 3.76, -0.22), 0.01, 0.085, 0.24, m_gold, false, false, 10)
		var tex_path := "vn_flag.png" if side < 0.0 else "interiors/military/art_party_flag.png"
		var flag_x := fx - side * 0.92
		InteriorVisualUtils.add_framed_artwork(stg, Vector3(flag_x, 2.74, -0.44), 0.0, Vector2(1.48, 0.98), tex_path, m_gold, 0.06)

	# Potted Tropical Plants flanking the ceremonial stage
	InteriorVisualUtils.add_potted_plant(stg, Vector3(-4.55, 0.0, 0.25), 1.08)
	InteriorVisualUtils.add_potted_plant(stg, Vector3( 4.55, 0.0, 0.25), 1.08)


func _build_3d_archipelago_sandtable() -> void:
	# Grand Centerpiece 3D Tabletop Relief Model ("Sa bàn 3D Quần đảo Trường Sa") at (0.0, 0.0, -0.35)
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

	# Carved Mahogany Pedestal & Framed Relief Basin (5.44m x 3.44m, deck top y = 0.92m)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.38, 0.0), Vector3(4.64, 0.76, 2.68), _m_mahogany, true, true, "SandtableBase")
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.84, 0.0), Vector3(5.44, 0.18, 3.44), _m_mahogany, true, true, "SandtableRim")
	# Brushed brass perimeter bezel & low museum glass protective surround
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.94, -1.67), Vector3(5.48, 0.05, 0.10), m_gold, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.94,  1.67), Vector3(5.48, 0.05, 0.10), m_gold, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-2.67, 0.94, 0.0), Vector3(0.10, 0.05, 3.48), m_gold, false, false)
	InteriorVisualUtils.add_box(st, Vector3( 2.67, 0.94, 0.0), Vector3(0.10, 0.05, 3.48), m_gold, false, false)
	# Glass perimeter barrier rails (height 0.16m)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 1.04, -1.64), Vector3(5.26, 0.16, 0.02), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 1.04,  1.64), Vector3(5.26, 0.16, 0.02), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-2.64, 1.04, 0.0), Vector3(0.02, 0.16, 3.26), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(st, Vector3( 2.64, 1.04, 0.0), Vector3(0.02, 0.16, 3.26), _m_glass_clear, false, false)

	# Illuminated Bathymetric Turquoise Ocean Relief Bed (y = 0.925m)
	InteriorVisualUtils.add_box(st, Vector3(0.0, 0.925, 0.0), Vector3(5.08, 0.04, 3.08), _m_ocean_glow, false, false)

	# 1. Central Hero Mound: Đảo Trường Sa Lớn with Runway 09/27, Lighthouse, HQ Roof, Pier & Flag!
	InteriorVisualUtils.add_cyl(st, Vector3(-0.25, 0.955, 0.12), 0.80, 0.98, 0.03, _m_reef_glow, false, false, 20)
	InteriorVisualUtils.add_cyl(st, Vector3(-0.25, 0.985, 0.12), 0.60, 0.70, 0.06, _m_sand, false, false, 18)
	InteriorVisualUtils.add_cyl(st, Vector3(-0.25, 1.025, 0.12), 0.48, 0.56, 0.04, _m_island_green, false, false, 18)
	# Miniature Runway 09/27 + Naval Pier + HQ Building + Glowing 30m Lighthouse + Sovereignty Flag
	InteriorVisualUtils.add_box(st, Vector3(-0.25, 1.052, -0.05), Vector3(0.72, 0.015, 0.11), m_rwy, false, false)
	InteriorVisualUtils.add_box(st, Vector3( 0.10, 1.005,  0.56), Vector3(0.46, 0.03, 0.08), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-0.25, 1.075,  0.14), Vector3(0.14, 0.05, 0.09), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-0.25, 1.105,  0.14), Vector3(0.16, 0.025, 0.11), m_red, false, false)
	InteriorVisualUtils.add_cyl(st, Vector3( 0.05, 1.12,   0.18), 0.024, 0.036, 0.18, m_white, false, false, 10)
	InteriorVisualUtils.add_cyl(st, Vector3( 0.05, 1.22,   0.18), 0.026, 0.026, 0.035, m_beacon, false, false, 10)
	InteriorVisualUtils.add_cyl(st, Vector3(-0.34, 1.14,   0.22), 0.011, 0.011, 0.22, m_gold, false, false, 8)
	InteriorVisualUtils.add_box(st, Vector3(-0.28, 1.22,   0.22), Vector3(0.10, 0.065, 0.015), m_red, false, false)

	# 2. Surrounding Trường Sa Archipelago Islands & Atolls
	var atolls: Array[Array] = [
		[Vector3(-1.82, 0.955, -0.96), 0.42, 0.25], # Song Tu Tay (NW)
		[Vector3(-0.96, 0.955, -0.68), 0.35, 0.21], # Nam Yet
		[Vector3(-0.18, 0.955, -0.92), 0.31, 0.19], # Son Ca
		[Vector3( 0.86, 0.955, -0.66), 0.40, 0.23], # Sinh Ton
		[Vector3( 1.48, 0.955, -0.10), 0.33, 0.19], # Truong Sa Dong
		[Vector3(-1.58, 0.955,  0.82), 0.29, 0.16], # An Bang
		[Vector3( 0.72, 0.955,  0.88), 0.31, 0.18], # Da Tay / Da Lat
	]
	for at in atolls:
		var pos: Vector3 = at[0]
		var r_reef: float = at[1]
		var r_land: float = at[2]
		InteriorVisualUtils.add_cyl(st, pos, r_reef, r_reef * 1.12, 0.025, _m_reef_glow, false, false, 16)
		InteriorVisualUtils.add_cyl(st, pos + Vector3(0.0, 0.03, 0.0), r_land, r_land * 1.15, 0.045, _m_island_green, false, false, 14)
		InteriorVisualUtils.add_cyl(st, pos + Vector3(0.0, 0.09, 0.0), 0.012, 0.012, 0.09, m_red, false, false, 6)

	# 3. Offshore DK1/15 Steel Platform Model in SE Corner of Sandtable
	var dk := Vector3(1.88, 0.96, 0.96)
	for lx: float in [-0.07, 0.07]:
		for lz: float in [-0.07, 0.07]:
			InteriorVisualUtils.add_cyl(st, dk + Vector3(lx, 0.06, lz), 0.014, 0.014, 0.12, m_steel, false, false, 6)
	InteriorVisualUtils.add_box(st, dk + Vector3(0.0, 0.12, 0.0), Vector3(0.20, 0.04, 0.20), m_steel, false, false)
	InteriorVisualUtils.add_box(st, dk + Vector3(0.0, 0.16, 0.0), Vector3(0.16, 0.03, 0.16), m_gold, false, false)

	# 4. Sculpted Miniature Naval Fleet Silhouettes patrolling around Truong Sa Lon
	# Mini SSN-189 Submarine (rounded hull + conning sail + dive planes)
	var mini_sub := InteriorVisualUtils.add_cyl(st, Vector3(0.04, 0.975, 0.80), 0.032, 0.032, 0.30, m_sub, false, false, 10)
	mini_sub.rotation.z = PI * 0.5
	InteriorVisualUtils.add_box(st, Vector3(0.08, 1.015, 0.80), Vector3(0.07, 0.05, 0.026), m_sub, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.08, 1.022, 0.80), Vector3(0.025, 0.01, 0.08), m_sub, false, false)
	# Mini Molniya 1241.8 Missile Corvette (hull + bridge + mast)
	InteriorVisualUtils.add_box(st, Vector3(0.80, 0.975, 0.36), Vector3(0.32, 0.045, 0.065), m_ship, false, false)
	InteriorVisualUtils.add_box(st, Vector3(0.78, 1.020, 0.36), Vector3(0.12, 0.048, 0.045), m_white, false, false)
	InteriorVisualUtils.add_cyl(st, Vector3(0.81, 1.065, 0.36), 0.008, 0.012, 0.07, m_ship, false, false, 6)
	# Mini HQ-377 Patrol Corvette near DK1/15
	InteriorVisualUtils.add_box(st, Vector3(1.38, 0.972, 0.58), Vector3(0.22, 0.04, 0.055), m_ship, false, false)
	InteriorVisualUtils.add_box(st, Vector3(1.36, 1.008, 0.58), Vector3(0.08, 0.038, 0.04), m_white, false, false)
	# Mini HQ-561 Logistics Ship approaching West Pier
	InteriorVisualUtils.add_box(st, Vector3(-1.14, 0.978, 0.42), Vector3(0.28, 0.052, 0.075), m_white, false, false)
	InteriorVisualUtils.add_box(st, Vector3(-1.20, 1.020, 0.42), Vector3(0.09, 0.045, 0.06), m_red, false, false)
	# Mini CQ-01 High-Speed Patrol Boat
	InteriorVisualUtils.add_box(st, Vector3(0.32, 0.970, 0.50), Vector3(0.12, 0.03, 0.042), WorldBuilderUtils.get_mat("beacon_green"), false, false)

	_register_interactable("inspect_sandtable", "[E] 🗺️ Quan sát Sa bàn 3D Quần đảo Trường Sa", Vector3(0.0, 1.05, -0.35), 4.0)


func _build_briefing_chairs_art_and_windows() -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Executive Briefing Armchairs flanking West, East & South of the 3D Sandtable (wide walkways!)
	var chair_spots: Array[Array] = [
		[Vector3(-3.85, 0.0, -1.05), -PI * 0.5],
		[Vector3(-3.85, 0.0,  0.35), -PI * 0.5],
		[Vector3( 3.85, 0.0, -1.05),  PI * 0.5],
		[Vector3( 3.85, 0.0,  0.35),  PI * 0.5],
		[Vector3(-1.40, 0.0,  2.35),  0.0],
		[Vector3( 1.40, 0.0,  2.35),  0.0],
	]
	for cs in chair_spots:
		var ch := Node3D.new()
		ch.position = cs[0]
		ch.rotation.y = cs[1]
		add_child(ch)
		InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.24, 0.0), Vector3(0.62, 0.46, 0.60), _m_leather, true, true)
		InteriorVisualUtils.add_box(ch, Vector3(0.0, 0.72, 0.25), Vector3(0.62, 0.60, 0.12), _m_leather, false, true)
		for ax: float in [-0.29, 0.29]:
			InteriorVisualUtils.add_box(ch, Vector3(ax, 0.54, 0.0), Vector3(0.07, 0.07, 0.52), _m_mahogany, false, true)

	# West Wall Framed Strategic East Sea Map & Painterly Truong Sa Sunrise Artwork!
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(-ROOM_W * 0.5 + 0.06, 2.38, -2.30),
		PI * 0.5,
		Vector2(3.40, 1.70),
		"interiors/military/art_tactical_east_sea_map.png",
		m_gold,
		0.18
	)
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(-ROOM_W * 0.5 + 0.06, 2.38, 1.85),
		PI * 0.5,
		Vector2(3.00, 1.50),
		"interiors/military/art_truong_sa_sunrise.png",
		m_gold,
		0.08
	)

	# Grand Live Scenic Coastal Windows on South Wall flanking Main Doors & East Wall North Bay!
	for wx: float in [-5.40, 5.40]:
		InteriorVisualUtils.add_scenic_window(
			self,
			Vector3(wx, 2.30, ROOM_D * 0.5),
			PI,
			2.80,
			1.78,
			Color(0.68, 0.14, 0.14),
			0,
			true,
			true,
			true,
			_m_mahogany
		)
	InteriorVisualUtils.add_scenic_window(
		self,
		Vector3(ROOM_W * 0.5, 2.30, -2.35),
		-PI * 0.5,
		2.60,
		1.72,
		Color(0.68, 0.14, 0.14),
		2,
		true,
		true,
		true,
		_m_mahogany
	)

	# 4 Seated Briefing ActivitySlots aligned squarely onto the executive armchairs (seat_height = 0.47m!)
	_register_slot("briefing_1", "sit_talk", Vector3(-3.82, 0.0, -1.05), -PI * 0.5, 0.47)
	_register_slot("briefing_2", "sit_talk", Vector3( 3.82, 0.0, -1.05),  PI * 0.5, 0.47)
	_register_slot("briefing_3", "sit_talk", Vector3(-1.40, 0.0,  2.32),  0.0, 0.47)
	_register_slot("briefing_4", "sit_talk", Vector3( 1.40, 0.0,  2.32),  0.0, 0.47)

	# V3.0 Wave 2 Lively HQ Occupational Props: Wall Duty-Roster Board, Sweeping Tactical Ops Console & Greenery!
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_emerald := InteriorVisualUtils.make_emissive_mat(Color(0.20, 0.96, 0.56), Color(0.16, 1.0, 0.52), 1.9)
	# Wall Duty-Roster & Combat Readiness Board on SW West Wall (clear of maps & columns!)
	var rbrd := Node3D.new()
	rbrd.name = "HQDutyRosterBoard"
	rbrd.position = Vector3(-ROOM_W * 0.5 + 0.06, 2.28, 5.00)
	rbrd.rotation.y = PI * 0.5
	add_child(rbrd)
	InteriorVisualUtils.add_box(rbrd, Vector3.ZERO, Vector3(1.92, 1.18, 0.05), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(rbrd, Vector3(0.0, 0.0, 0.03), Vector3(1.78, 1.04, 0.02), m_white, false, false)
	InteriorVisualUtils.add_box(rbrd, Vector3(0.0, 0.40, 0.044), Vector3(1.72, 0.18, 0.012), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(rbrd, Vector3(0.0, 0.40, 0.052), Vector3(1.10, 0.07, 0.008), m_gold, false, false)
	for row_i in range(4):
		InteriorVisualUtils.add_box(rbrd, Vector3(0.0, 0.16 - float(row_i) * 0.20, 0.044), Vector3(1.62, 0.025, 0.01), m_navy, false, false)

	# Animated Tactical Mini-Radar Watch Console in NW corner (clear of stage & West wall art!)
	var ops := Node3D.new()
	ops.name = "HQTacticalWatchConsole"
	ops.position = Vector3(-6.85, 0.0, -4.85)
	ops.rotation.y = 0.65
	add_child(ops)
	InteriorVisualUtils.add_box(ops, Vector3(0.0, 0.48, 0.0), Vector3(1.38, 0.96, 0.72), m_navy, true, false)
	InteriorVisualUtils.add_box(ops, Vector3(0.0, 0.99, 0.0), Vector3(1.44, 0.06, 0.78), _m_mahogany, false, false)
	InteriorVisualUtils.add_cyl(ops, Vector3(0.0, 1.03, 0.0), 0.30, 0.30, 0.02, _m_ocean_glow, false, false, 18)
	var sweep_piv := Node3D.new()
	sweep_piv.name = "OpsRadarSweep"
	sweep_piv.position = Vector3(0.0, 1.055, 0.0)
	ops.add_child(sweep_piv)
	InteriorVisualUtils.add_box(sweep_piv, Vector3(0.0, 0.0, -0.13), Vector3(0.024, 0.012, 0.26), m_emerald, false, false)
	_ops_radar_sweep = sweep_piv

	# Potted indoor tropical greenery flanking South entrance doors
	InteriorVisualUtils.add_potted_plant(self, Vector3(-2.15, 0.0, ROOM_D * 0.5 - 0.85), 0.96)
	InteriorVisualUtils.add_potted_plant(self, Vector3( 2.15, 0.0, ROOM_D * 0.5 - 0.85), 0.96)

	# Standing officer patrol/briefing slots AFTER briefing_1..4 so HQ officers move naturally between map, console & roster!
	_register_slot("sandtable_west", "examine_med", Vector3(-3.20, 0.0, 0.85), -PI * 0.5, 0.0)
	_register_slot("sandtable_east", "examine_med", Vector3( 3.20, 0.0, 0.85),  PI * 0.5, 0.0)
	_register_slot("ops_console", "examine_med", Vector3(-6.10, 0.0, -3.95), 0.65, 0.0)
	_register_slot("roster_board", "patrol_talk", Vector3(-7.75, 0.0, 4.95), PI * 0.5, 0.0)
