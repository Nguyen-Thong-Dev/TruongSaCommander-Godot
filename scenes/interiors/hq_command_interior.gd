extends Node3D
class_name HQCommandInterior

## Grand HQ Command & Briefing Hall ("Sảnh Đài Chỉ Huy Trường Sa" — building_id: "hq_command")
## 18m x 13m x 4.4m ceremonial command hall featuring Ho Chi Minh bust & National/Party flags,
## centerpiece 3D Tabletop Relief Model ("Sa bàn 3D Quần đảo Trường Sa") with illuminated turquoise ocean,
## sculpted island relief mounds & miniature vessels, briefing chairs, 4 briefing ActivitySlots,
## indoor portal "portal:commander_office", and South Exit Door "exit_to_island".

const ROOM_W: float = 18.0
const ROOM_D: float = 13.0
const ROOM_H: float = 4.40

var _building_id: String = "hq_command"
var _building_name: String = "Sảnh Đài Chỉ Huy Trường Sa"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _m_floor_marble: StandardMaterial3D = null
var _m_floor_border: StandardMaterial3D = null
var _m_carpet: StandardMaterial3D = null
var _m_wall_cream: StandardMaterial3D = null
var _m_wainscot: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_mahogany: StandardMaterial3D = null
var _m_velvet_red: StandardMaterial3D = null
var _m_bronze: StandardMaterial3D = null
var _m_leather: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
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
	_build_briefing_chairs_and_boards()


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
				"toast": "Vào Phòng Làm Việc Đảo Trưởng...",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "commander_office",
			}
		"inspect_sandtable":
			return {
				"toast": "Sa bàn 3D Quần đảo Trường Sa: Đảo Trường Sa Lớn, Song Tử Tây, Sinh Tồn, Nam Yết, DK1/15 & biên đội SSN-189 / HQ-015 / HQ-561!",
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
	_m_floor_marble = _make_mat(Color(0.86, 0.84, 0.79), 0.32)
	_m_floor_border = _make_mat(Color(0.32, 0.36, 0.42), 0.38)
	_m_carpet = _make_mat(Color(0.68, 0.10, 0.11), 0.90)
	_m_wall_cream = _make_mat(Color(0.93, 0.90, 0.84), 0.80)
	_m_wainscot = _make_mat(Color(0.34, 0.19, 0.11), 0.56)
	_m_ceiling = _make_mat(Color(0.96, 0.95, 0.92), 0.84)
	_m_mahogany = _make_mat(Color(0.28, 0.14, 0.08), 0.46)
	_m_velvet_red = _make_mat(Color(0.64, 0.08, 0.09), 0.88)
	_m_bronze = _make_mat(Color(0.85, 0.67, 0.28), 0.34, 0.55)
	_m_leather = _make_mat(Color(0.15, 0.13, 0.12), 0.55)
	_m_island_green = _make_mat(Color(0.18, 0.54, 0.24), 0.76)
	_m_sand = _make_mat(Color(0.88, 0.80, 0.58), 0.84)

	_m_led_white = StandardMaterial3D.new()
	_m_led_white.albedo_color = Color(1.0, 0.98, 0.92)
	_m_led_white.emission_enabled = true
	_m_led_white.emission = Color(1.0, 0.96, 0.86)
	_m_led_white.emission_energy_multiplier = 2.4

	_m_ocean_glow = StandardMaterial3D.new()
	_m_ocean_glow.albedo_color = Color(0.06, 0.46, 0.58)
	_m_ocean_glow.roughness = 0.18
	_m_ocean_glow.metallic = 0.15
	_m_ocean_glow.emission_enabled = true
	_m_ocean_glow.emission = Color(0.08, 0.68, 0.78)
	_m_ocean_glow.emission_energy_multiplier = 1.15

	_m_reef_glow = StandardMaterial3D.new()
	_m_reef_glow.albedo_color = Color(0.22, 0.78, 0.76)
	_m_reef_glow.roughness = 0.35
	_m_reef_glow.emission_enabled = true
	_m_reef_glow.emission = Color(0.24, 0.88, 0.84)
	_m_reef_glow.emission_energy_multiplier = 0.85


func _make_mat(col: Color, rough: float = 0.78, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_static_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	node_name: String = ""
) -> Node3D:
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if with_collider:
		var body := StaticBody3D.new()
		if not node_name.is_empty():
			body.name = node_name
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body

	if not node_name.is_empty():
		mi.name = node_name
	mi.position = pos
	parent.add_child(mi)
	return mi


func _add_static_cyl(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
	radial_segs: int = 12
) -> Node3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = radial_segs
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if with_collider:
		var body := StaticBody3D.new()
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bot_r)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body

	mi.position = pos
	parent.add_child(mi)
	return mi


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float) -> void:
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
	var lm := LightmapGI.new()
	lm.name = "LightmapGI"
	lm.interior = true
	lm.bounces = 2
	lm.quality = LightmapGI.BAKE_QUALITY_LOW
	lm.use_denoiser = true
	add_child(lm)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.14, 0.13, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.64, 0.58)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	add_child(we)

	# 4 Grand Hall Non-Shadow OmniLight3D (BAKE_STATIC)
	var lights: Array[Array] = [
		[Vector3(-4.5, 3.85, -2.2), Color(1.0, 0.95, 0.84), 1.45, 20.0],
		[Vector3( 4.5, 3.85, -2.2), Color(1.0, 0.95, 0.84), 1.45, 20.0],
		[Vector3( 0.0, 3.85,  0.0), Color(0.92, 0.98, 1.0), 1.35, 18.0], # Crisp fill over 3D Sa ban
		[Vector3( 0.0, 3.85,  3.6), Color(1.0, 0.93, 0.80), 1.35, 19.0],
	]
	for i in range(lights.size()):
		var l := OmniLight3D.new()
		l.name = "HQHallLight_%d" % (i + 1)
		l.position = lights[i][0]
		l.light_color = lights[i][1]
		l.light_energy = lights[i][2]
		l.omni_range = lights[i][3]
		l.shadow_enabled = false
		l.light_bake_mode = Light3D.BAKE_STATIC
		add_child(l)

	# 6 Recessed Emissive Ceiling Panels
	for cx: float in [-5.2, 0.0, 5.2]:
		for cz: float in [-3.0, 2.8]:
			_add_static_box(self, Vector3(cx, ROOM_H - 0.04, cz), Vector3(2.20, 0.06, 0.85), _m_led_white, false)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 9.0
	var hd := ROOM_D * 0.5 # 6.5
	var wt := 0.38
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Sealed Floor top strictly at Y = 0.0
	_add_static_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_marble, true, "Floor")
	# Perimeter dark-slate decorative floor border inlay
	_add_static_box(shell, Vector3(0.0, 0.008, -hd + 0.55), Vector3(ROOM_W - 0.4, 0.016, 0.50), _m_floor_border, false)
	_add_static_box(shell, Vector3(0.0, 0.008,  hd - 0.55), Vector3(ROOM_W - 0.4, 0.016, 0.50), _m_floor_border, false)
	# Sealed Ceiling at Y = 4.40
	_add_static_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, "Ceiling")

	# 4 Sealed Perimeter Walls
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, "WallNorth")
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, "WallSouth")
	_add_static_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, "WallWest")
	_add_static_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, "WallEast")

	# Warm Mahogany Wainscoting & Architectural Pilaster Columns
	_add_static_box(shell, Vector3(0.0, 0.72, -hd + 0.04), Vector3(ROOM_W, 1.44, 0.08), _m_wainscot, false)
	_add_static_box(shell, Vector3(0.0, 0.72,  hd - 0.04), Vector3(ROOM_W, 1.44, 0.08), _m_wainscot, false)
	_add_static_box(shell, Vector3(-hw + 0.04, 0.72, 0.0), Vector3(0.08, 1.44, ROOM_D), _m_wainscot, false)
	_add_static_box(shell, Vector3( hw - 0.04, 0.72, 0.0), Vector3(0.08, 1.44, ROOM_D), _m_wainscot, false)
	for px: float in [-8.75, 8.75]:
		for pz: float in [-4.0, 0.0, 4.0]:
			_add_static_box(shell, Vector3(px, ROOM_H * 0.5, pz), Vector3(0.42, ROOM_H, 0.42), m_white, false)


func _build_spawn_and_portals() -> void:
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
	_add_static_box(exit_d, Vector3(0.0, 1.42, 0.0), Vector3(2.60, 2.84, 0.16), _m_mahogany, false)
	_add_static_box(exit_d, Vector3(-0.56, 1.32, -0.05), Vector3(1.08, 2.60, 0.08), _m_wainscot, false)
	_add_static_box(exit_d, Vector3( 0.56, 1.32, -0.05), Vector3(1.08, 2.60, 0.08), _m_wainscot, false)
	_add_static_box(exit_d, Vector3(-0.12, 1.15, -0.11), Vector3(0.06, 0.28, 0.06), m_gold, false)
	_add_static_box(exit_d, Vector3( 0.12, 1.15, -0.11), Vector3(0.06, 0.28, 0.06), m_gold, false)
	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", Vector3(0.0, 1.20, 5.85), 2.8)

	# Portal 2: East Ceremonial Doors -> Commander's Office ("portal:commander_office")
	var off_d := Node3D.new()
	off_d.name = "PortalToCommanderOffice"
	off_d.position = Vector3(ROOM_W * 0.5 - 0.08, 0.0, 1.50)
	add_child(off_d)
	_add_static_box(off_d, Vector3(0.0, 1.36, 0.0), Vector3(0.16, 2.72, 2.28), _m_mahogany, false)
	_add_static_box(off_d, Vector3(-0.05, 1.26, -0.50), Vector3(0.08, 2.48, 0.96), _m_wainscot, false)
	_add_static_box(off_d, Vector3(-0.05, 1.26,  0.50), Vector3(0.08, 2.48, 0.96), _m_wainscot, false)
	_add_static_box(off_d, Vector3(-0.11, 1.12, -0.10), Vector3(0.05, 0.26, 0.05), m_gold, false)
	_add_static_box(off_d, Vector3(-0.11, 1.12,  0.10), Vector3(0.05, 0.26, 0.05), m_gold, false)
	# Overhead crimson-gold brass nameplate
	_add_static_box(off_d, Vector3(-0.08, 2.94, 0.0), Vector3(0.06, 0.30, 1.90), _m_velvet_red, false)
	_add_static_box(off_d, Vector3(-0.11, 2.94, 0.0), Vector3(0.03, 0.20, 1.76), m_gold, false)
	_register_interactable("portal:commander_office", "[E] 🎖️ Vào Phòng Làm Việc Đảo Trưởng", Vector3(8.30, 1.20, 1.50), 2.8)


func _build_ceremonial_stage_and_bust() -> void:
	# North Ceremonial Dais with Ho Chi Minh Bust, National & Party Flags
	var stg := Node3D.new()
	stg.name = "HQCeremonialStage"
	stg.position = Vector3(0.0, 0.0, -5.55)
	add_child(stg)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")

	# Low ceremonial platform + velvet backdrop + golden sovereignty motto header
	_add_static_box(stg, Vector3(0.0, 0.11, 0.15), Vector3(7.80, 0.22, 1.85), _m_carpet, true, "CeremonialDais")
	_add_static_box(stg, Vector3(0.0, 2.25, -0.84), Vector3(7.60, 3.85, 0.10), _m_velvet_red, false)
	_add_static_box(stg, Vector3(0.0, 4.02, -0.78), Vector3(7.80, 0.24, 0.14), m_gold, false)

	# Marble pedestal & golden-bronze Ho Chi Minh Bust
	_add_static_box(stg, Vector3(0.0, 0.90, -0.10), Vector3(0.96, 1.36, 0.76), _m_floor_marble, true)
	_add_static_box(stg, Vector3(0.0, 1.62, -0.10), Vector3(1.06, 0.10, 0.86), _m_velvet_red, false)
	_add_static_box(stg, Vector3(0.0, 1.92, -0.10), Vector3(0.60, 0.42, 0.32), _m_bronze, false)
	_add_static_cyl(stg, Vector3(0.0, 2.18, -0.10), 0.10, 0.12, 0.16, _m_bronze)
	var hd := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.18
	hs.height = 0.40
	hs.material = _m_bronze
	hd.mesh = hs
	hd.position = Vector3(0.0, 2.38, -0.09)
	hd.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	stg.add_child(hd)

	# Flanking National Flag & Party Flag
	for side: float in [-1.0, 1.0]:
		var fx: float = side * 2.75
		_add_static_cyl(stg, Vector3(fx, 0.30, -0.25), 0.24, 0.28, 0.18, _m_mahogany, false)
		_add_static_cyl(stg, Vector3(fx, 1.98, -0.25), 0.038, 0.046, 3.30, m_gold)
		_add_static_box(stg, Vector3(fx - side * 0.46, 2.76, -0.22), Vector3(0.92, 1.56, 0.05), m_red, false)
		_add_static_box(stg, Vector3(fx - side * 0.46, 2.82, -0.18), Vector3(0.32, 0.32, 0.03), m_gold, false)


func _build_3d_archipelago_sandtable() -> void:
	# Centerpiece 3D Tabletop Relief Model ("Sa bàn 3D Quần đảo Trường Sa") at (0.0, 0.0, -0.35)
	var st := Node3D.new()
	st.name = "TruongSa3DSandtable"
	st.position = Vector3(0.0, 0.0, -0.35)
	add_child(st)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_rwy := WorldBuilderUtils.get_mat("runway_asphalt")
	var m_sub := _make_mat(Color(0.10, 0.12, 0.15), 0.40, 0.35)
	var m_ship := _make_mat(Color(0.62, 0.68, 0.74), 0.42, 0.25)

	# Solid Mahogany Pedestal & Framed Relief Basin (5.4m x 3.4m, deck top y = 0.88m)
	_add_static_box(st, Vector3(0.0, 0.38, 0.0), Vector3(4.60, 0.76, 2.65), _m_mahogany, true, "SandtableBase")
	_add_static_box(st, Vector3(0.0, 0.84, 0.0), Vector3(5.40, 0.18, 3.40), _m_mahogany, true, "SandtableRim")
	# Brushed brass perimeter edge trim
	_add_static_box(st, Vector3(0.0, 0.94, -1.66), Vector3(5.44, 0.05, 0.10), m_gold, false)
	_add_static_box(st, Vector3(0.0, 0.94,  1.66), Vector3(5.44, 0.05, 0.10), m_gold, false)
	_add_static_box(st, Vector3(-2.66, 0.94, 0.0), Vector3(0.10, 0.05, 3.44), m_gold, false)
	_add_static_box(st, Vector3( 2.66, 0.94, 0.0), Vector3(0.10, 0.05, 3.44), m_gold, false)

	# Illuminated Turquoise Ocean Relief Base (y = 0.92m)
	_add_static_box(st, Vector3(0.0, 0.925, 0.0), Vector3(5.06, 0.05, 3.06), _m_ocean_glow, false)

	# 1. Central Hero Mound: Đảo Trường Sa Lớn with tiny Runway 09/27, Lighthouse, Flag & Naval Pier!
	_add_static_cyl(st, Vector3(-0.25, 0.955, 0.12), 0.78, 0.96, 0.03, _m_reef_glow, false, 18)
	_add_static_cyl(st, Vector3(-0.25, 0.985, 0.12), 0.58, 0.68, 0.06, _m_sand, false, 16)
	_add_static_cyl(st, Vector3(-0.25, 1.025, 0.12), 0.46, 0.54, 0.04, _m_island_green, false, 16)
	# Miniature Runway 09/27 + Naval Pier + Lighthouse + Sovereignty Flag Pin
	_add_static_box(st, Vector3(-0.25, 1.052, -0.04), Vector3(0.68, 0.015, 0.10), m_rwy, false)
	_add_static_box(st, Vector3( 0.08, 1.005,  0.54), Vector3(0.42, 0.03, 0.07), m_white, false)
	_add_static_cyl(st, Vector3( 0.02, 1.11,   0.16), 0.025, 0.035, 0.16, m_white)
	_add_static_cyl(st, Vector3(-0.25, 1.13,   0.18), 0.012, 0.012, 0.20, m_gold)
	_add_static_box(st, Vector3(-0.20, 1.20,   0.18), Vector3(0.09, 0.06, 0.015), m_red, false)

	# 2. Surrounding Trường Sa Archipelago Islands & Atolls (Song Tử Tây, Sinh Tồn, Nam Yết, Sơn Ca, Trường Sa Đông, An Bang)
	var atolls: Array[Array] = [
		[Vector3(-1.82, 0.955, -0.96), 0.40, 0.24], # Song Tu Tay (NW)
		[Vector3(-0.96, 0.955, -0.68), 0.34, 0.20], # Nam Yet
		[Vector3(-0.18, 0.955, -0.92), 0.30, 0.18], # Son Ca
		[Vector3( 0.86, 0.955, -0.66), 0.38, 0.22], # Sinh Ton
		[Vector3( 1.48, 0.955, -0.10), 0.32, 0.18], # Truong Sa Dong
		[Vector3(-1.58, 0.955,  0.82), 0.28, 0.15], # An Bang
		[Vector3( 0.72, 0.955,  0.88), 0.30, 0.17], # Da Tay / Da Lat
	]
	for at in atolls:
		var pos: Vector3 = at[0]
		var r_reef: float = at[1]
		var r_land: float = at[2]
		_add_static_cyl(st, pos, r_reef, r_reef * 1.12, 0.025, _m_reef_glow, false, 14)
		_add_static_cyl(st, pos + Vector3(0.0, 0.03, 0.0), r_land, r_land * 1.15, 0.045, _m_island_green, false, 12)
		_add_static_cyl(st, pos + Vector3(0.0, 0.08, 0.0), 0.014, 0.014, 0.08, m_red, false, 6)

	# 3. Offshore DK1/15 Steel Platform Model Pin in SE Corner of Sandtable
	var dk := Vector3(1.88, 0.96, 0.96)
	_add_static_box(st, dk + Vector3(0.0, 0.06, 0.0), Vector3(0.18, 0.12, 0.18), WorldBuilderUtils.get_mat("navy_steel"), false)
	_add_static_box(st, dk + Vector3(0.0, 0.14, 0.0), Vector3(0.22, 0.03, 0.22), m_gold, false)

	# 4. Tiny Model Vessels patrolling around Truong Sa Lon
	# Mini SSN-189 Submarine
	_add_static_box(st, Vector3(0.04, 0.975, 0.78), Vector3(0.26, 0.045, 0.055), m_sub, false)
	_add_static_box(st, Vector3(0.06, 1.01, 0.78), Vector3(0.07, 0.04, 0.025), m_sub, false)
	# Mini HQ-015 Frigate
	_add_static_box(st, Vector3(0.76, 0.975, 0.36), Vector3(0.28, 0.05, 0.065), m_ship, false)
	_add_static_box(st, Vector3(0.74, 1.02, 0.36), Vector3(0.11, 0.05, 0.045), m_white, false)
	# Mini HQ-561 Logistics Vessel
	_add_static_box(st, Vector3(-1.12, 0.975, 0.42), Vector3(0.24, 0.05, 0.07), m_white, false)
	# Mini CQ-01 Patrol Boat
	_add_static_box(st, Vector3(0.32, 0.97, 0.50), Vector3(0.11, 0.03, 0.04), WorldBuilderUtils.get_mat("beacon_green"), false)

	_register_interactable("inspect_sandtable", "[E] 🗺️ Quan sát Sa bàn 3D Quần đảo Trường Sa", Vector3(0.0, 1.05, -0.35), 4.0)


func _build_briefing_chairs_and_boards() -> void:
	# Executive Briefing Chairs flanking West, East & South of the 3D Sandtable (wide walkways!)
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
		_add_static_box(ch, Vector3(0.0, 0.24, 0.0), Vector3(0.60, 0.46, 0.58), _m_leather, true)
		_add_static_box(ch, Vector3(0.0, 0.72, 0.25), Vector3(0.60, 0.60, 0.12), _m_leather, false)

	# West Wall Tactical Honor Boards & Island Defense Sector Displays
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	for bz: float in [-2.6, 1.4]:
		_add_static_box(self, Vector3(-ROOM_W * 0.5 + 0.08, 2.25, bz), Vector3(0.08, 1.65, 2.80), m_gold, false)
		_add_static_box(self, Vector3(-ROOM_W * 0.5 + 0.11, 2.25, bz), Vector3(0.05, 1.48, 2.62), m_navy if bz < 0.0 else _m_velvet_red, false)

	# 4 Briefing ActivitySlots around the 3D Sandtable
	_register_slot("briefing_1", "briefing_sandtable", Vector3(-3.35, 0.0, -0.35), -PI * 0.5)
	_register_slot("briefing_2", "briefing_sandtable", Vector3( 3.35, 0.0, -0.35),  PI * 0.5)
	_register_slot("briefing_3", "briefing_sandtable", Vector3(-1.40, 0.0,  1.85),  0.0)
	_register_slot("briefing_4", "briefing_sandtable", Vector3( 1.40, 0.0,  1.85),  0.0)
