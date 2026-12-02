extends Node3D
class_name CommanderHomeInterior

## Walkable Cozy Naval Villa Interior ("Nhà Ở Riêng Đảo Trưởng" — building_id: "commander_home")
## 15m x 12m x 3.6m sealed interior with floor strictly at local Y = 0.0, LightmapGI static architecture,
## warm non-shadow OmniLight3D lamps, interior-safe WorldEnvironment, 4 ActivitySlots,
## and 6 interactables (Tea Table, Trophy & Diary Cabinet, Bed Sleep Picker, 4-Outfit Wardrobe,
## Island Kitchen Stove, and Exit Door).

const ROOM_W: float = 15.0
const ROOM_D: float = 12.0
const ROOM_H: float = 3.60

var _building_id: String = "commander_home"
var _building_name: String = "Nhà Ở Riêng Đảo Trưởng"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _m_floor_wood: StandardMaterial3D = null
var _m_wall_cream: StandardMaterial3D = null
var _m_wainscot: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_rug: StandardMaterial3D = null
var _m_sofa_fabric: StandardMaterial3D = null
var _m_cushion: StandardMaterial3D = null
var _m_wood_mahogany: StandardMaterial3D = null
var _m_wood_oak: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_lamp_glow: StandardMaterial3D = null
var _m_window_coastal: StandardMaterial3D = null
var _m_bed_sheet: StandardMaterial3D = null
var _m_bed_navy: StandardMaterial3D = null
var _m_tile_kitchen: StandardMaterial3D = null
var _m_pot_steam: StandardMaterial3D = null


func _ready() -> void:
	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell()
	_build_spawn_and_exit()
	_build_living_room_tea_area()
	_build_trophy_and_diary_cabinet()
	_build_kitchen_area()
	_build_bedroom_and_wardrobe()
	_build_coastal_windows_and_decor()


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
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 3.70))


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
		"brew_tea":
			return {
				"toast": "Pha ấm trà sen nóng hương biển Trường Sa · Thư thái tinh thần (+35 Thể lực)!",
				"modal": "",
				"stamina_delta": 35.0,
				"buff_name": "",
				"portal_target": "",
			}
		"trophy_cabinet":
			return {
				"toast": "Mở Tủ Kỷ Vật Đảo Trưởng & Nhật Ký Hải Trình Trường Sa...",
				"modal": "trophy_diary",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"sleep_bed":
			return {
				"toast": "Chọn khung giờ nghỉ ngơi tại Nhà Đảo Trưởng...",
				"modal": "sleep_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"wardrobe_4_outfits":
			return {
				"toast": "Mở Tủ 4 Trang Phục Hải Quân Đảo Trưởng...",
				"modal": "outfit_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"cook_meal":
			return {
				"toast": "Nấu nồi canh chua cá biển tươi & rau xanh Trường Sa thơm lừng! (+45 Thể lực)",
				"modal": "",
				"stamina_delta": 45.0,
				"buff_name": "Bữa ăn Trường Sa (+15% Tốc độ & Thể lực)",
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
	_m_floor_wood = _make_mat(Color(0.54, 0.36, 0.21), 0.64)
	_m_wall_cream = _make_mat(Color(0.94, 0.90, 0.81), 0.82)
	_m_wainscot = _make_mat(Color(0.36, 0.23, 0.14), 0.68)
	_m_ceiling = _make_mat(Color(0.96, 0.94, 0.89), 0.86)
	_m_rug = _make_mat(Color(0.76, 0.68, 0.54), 0.94)
	_m_sofa_fabric = _make_mat(Color(0.18, 0.30, 0.44), 0.88)
	_m_cushion = _make_mat(Color(0.92, 0.86, 0.72), 0.90)
	_m_wood_mahogany = _make_mat(Color(0.32, 0.17, 0.10), 0.52)
	_m_wood_oak = _make_mat(Color(0.58, 0.40, 0.24), 0.68)
	_m_bed_sheet = _make_mat(Color(0.95, 0.96, 0.97), 0.86)
	_m_bed_navy = _make_mat(Color(0.12, 0.24, 0.40), 0.84)
	_m_tile_kitchen = _make_mat(Color(0.86, 0.89, 0.90), 0.42)

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.75, 0.90, 0.96, 0.22)
	_m_glass_clear.roughness = 0.08
	_m_glass_clear.metallic = 0.15
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_lamp_glow = StandardMaterial3D.new()
	_m_lamp_glow.albedo_color = Color(1.0, 0.95, 0.82)
	_m_lamp_glow.emission_enabled = true
	_m_lamp_glow.emission = Color(1.0, 0.86, 0.56)
	_m_lamp_glow.emission_energy_multiplier = 2.6

	_m_window_coastal = StandardMaterial3D.new()
	_m_window_coastal.albedo_color = Color(0.72, 0.89, 0.96)
	_m_window_coastal.roughness = 0.16
	_m_window_coastal.emission_enabled = true
	_m_window_coastal.emission = Color(0.78, 0.90, 0.95)
	_m_window_coastal.emission_energy_multiplier = 0.85

	_m_pot_steam = StandardMaterial3D.new()
	_m_pot_steam.albedo_color = Color(0.92, 0.95, 0.98, 0.35)
	_m_pot_steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_pot_steam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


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
	# LightmapGI baked indoor lighting (Metal 60 FPS Rule #2)
	var lm := LightmapGI.new()
	lm.name = "LightmapGI"
	lm.interior = true
	lm.bounces = 2
	lm.quality = LightmapGI.BAKE_QUALITY_LOW
	lm.use_denoiser = true
	add_child(lm)

	# Interior-friendly WorldEnvironment ambient fill so rooms are NEVER pitch black on Metal mobile
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.14, 0.12, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.68, 0.60, 0.50)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	add_child(we)

	# 3 Cozy Warm Non-Shadow OmniLight3D Fixtures (BAKE_STATIC, omni_range 16..18)
	var lamp_spots: Array[Array] = [
		[Vector3(-2.6, 3.15, 0.6), Color(1.0, 0.90, 0.72), 1.55, 18.0],  # Living Room Chandelier
		[Vector3(-5.3, 3.15, -3.6), Color(1.0, 0.94, 0.82), 1.35, 15.0], # Kitchen Ceiling Lamp
		[Vector3(5.0, 3.15, -1.6), Color(1.0, 0.86, 0.66), 1.40, 16.0],  # Bedroom Warm Lamp
	]
	for idx in range(lamp_spots.size()):
		var ls := lamp_spots[idx]
		var pos: Vector3 = ls[0]
		var light := OmniLight3D.new()
		light.name = "WarmLamp_%d" % (idx + 1)
		light.position = pos
		light.light_color = ls[1]
		light.light_energy = ls[2]
		light.omni_range = ls[3]
		light.shadow_enabled = false
		light.light_bake_mode = Light3D.BAKE_STATIC
		add_child(light)

		# Emissive brass & linen ceiling light fixture above each OmniLight
		_add_static_cyl(self, pos + Vector3(0.0, 0.34, 0.0), 0.03, 0.03, 0.24, _m_wood_mahogany)
		_add_static_cyl(self, pos + Vector3(0.0, 0.18, 0.0), 0.36, 0.44, 0.14, _m_cushion)
		_add_static_cyl(self, pos + Vector3(0.0, 0.09, 0.0), 0.28, 0.28, 0.06, _m_lamp_glow)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 7.5
	var hd := ROOM_D * 0.5 # 6.0
	var wt := 0.36

	# Sealed Floor top strictly at Y = 0.0 (thickness 0.40m centered at y = -0.20)
	_add_static_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_wood, true, "Floor")
	# Sealed Ceiling at Y = ROOM_H (3.60m)
	_add_static_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, "Ceiling")
	# Decorative teak ceiling beams
	for bx in [-4.5, 0.0, 4.5]:
		_add_static_box(shell, Vector3(bx, ROOM_H - 0.09, 0.0), Vector3(0.24, 0.18, ROOM_D), _m_wainscot, false)

	# 4 Sealed Perimeter Walls (overlapping corners cleanly -> zero leaks!)
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, "WallNorth")
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, "WallSouth")
	_add_static_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, "WallWest")
	_add_static_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, "WallEast")

	# Warm Mahogany Wainscoting Trim around lower walls (non-colliding thin trim)
	_add_static_box(shell, Vector3(0.0, 0.50, -hd + 0.03), Vector3(ROOM_W, 1.00, 0.06), _m_wainscot, false)
	_add_static_box(shell, Vector3(0.0, 0.50,  hd - 0.03), Vector3(ROOM_W, 1.00, 0.06), _m_wainscot, false)
	_add_static_box(shell, Vector3(-hw + 0.03, 0.50, 0.0), Vector3(0.06, 1.00, ROOM_D), _m_wainscot, false)
	_add_static_box(shell, Vector3( hw - 0.03, 0.50, 0.0), Vector3(0.06, 1.00, ROOM_D), _m_wainscot, false)

	# Cozy Bedroom Partial Partition at x = +2.35 (z in [-6.0, -0.4], leaving wide 2.6m+ walkway South!)
	_add_static_box(shell, Vector3(2.35, ROOM_H * 0.5, -3.20), Vector3(0.22, ROOM_H, 5.60), _m_wall_cream, true, "BedroomPartition")
	_add_static_box(shell, Vector3(2.35, 0.50, -3.20), Vector3(0.28, 1.00, 5.64), _m_wainscot, false)
	# Decorative wooden divider slats extending slightly South (z = -0.25 .. +0.35)
	for sz in [-0.25, -0.05, 0.15, 0.35]:
		_add_static_box(shell, Vector3(2.35, ROOM_H * 0.5, sz), Vector3(0.10, ROOM_H, 0.08), _m_wood_oak, true)


func _build_spawn_and_exit() -> void:
	# SpawnPoint safely inside room (Y = 0.08, 2.3m from South wall, >= 2.0m clear of furniture, facing -Z)
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 3.70)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	# South Exit Door ("exit_to_island") at (0.0, 0.0, +5.94)
	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.06)
	add_child(door)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	_add_static_box(door, Vector3(0.0, 1.24, 0.0), Vector3(1.96, 2.48, 0.14), m_white, false)
	_add_static_box(door, Vector3(-0.43, 1.12, -0.04), Vector3(0.82, 2.22, 0.08), _m_wood_mahogany, false)
	_add_static_box(door, Vector3( 0.43, 1.12, -0.04), Vector3(0.82, 2.22, 0.08), _m_wood_mahogany, false)
	_add_static_box(door, Vector3(-0.43, 1.56, -0.07), Vector3(0.54, 0.76, 0.04), _m_window_coastal, false)
	_add_static_box(door, Vector3( 0.43, 1.56, -0.07), Vector3(0.54, 0.76, 0.04), _m_window_coastal, false)
	_add_static_box(door, Vector3(-0.10, 1.02, -0.10), Vector3(0.05, 0.22, 0.05), m_gold, false)
	_add_static_box(door, Vector3( 0.10, 1.02, -0.10), Vector3(0.05, 0.22, 0.05), m_gold, false)
	# Woven welcome mat
	_add_static_box(door, Vector3(0.0, 0.012, -0.62), Vector3(1.45, 0.024, 0.78), _m_wood_oak, false)

	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", Vector3(0.0, 1.15, 5.45), 2.6)


func _build_living_room_tea_area() -> void:
	var living := Node3D.new()
	living.name = "LivingRoomTeaSet"
	add_child(living)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Cozy woven area rug under tea set (x in [-6.0, -1.2], z in [-1.2, +2.8])
	_add_static_box(living, Vector3(-3.6, 0.01, 0.80), Vector3(4.8, 0.02, 4.0), _m_rug, false)

	# Carved Vietnamese Teak Sofa facing North-East (South sofa at x=-3.6, z=+2.25)
	_add_static_box(living, Vector3(-3.6, 0.24, 2.25), Vector3(2.80, 0.48, 0.92), _m_wood_mahogany, true, "MainSofa")
	_add_static_box(living, Vector3(-3.6, 0.50, 2.20), Vector3(2.58, 0.16, 0.74), _m_sofa_fabric, false)
	_add_static_box(living, Vector3(-3.6, 0.84, 2.62), Vector3(2.80, 0.72, 0.18), _m_wood_mahogany, false)
	_add_static_box(living, Vector3(-3.6, 0.84, 2.48), Vector3(2.56, 0.54, 0.14), _m_sofa_fabric, false)
	# Decorative throw cushions
	for cx in [-4.55, -2.65]:
		_add_static_box(living, Vector3(cx, 0.74, 2.34), Vector3(0.42, 0.36, 0.14), _m_cushion, false)

	# Side Armchair on West side of rug (x = -5.55, z = +0.55)
	_add_static_box(living, Vector3(-5.55, 0.24, 0.55), Vector3(0.92, 0.48, 1.08), _m_wood_mahogany, true, "Armchair")
	_add_static_box(living, Vector3(-5.50, 0.50, 0.55), Vector3(0.76, 0.16, 0.88), _m_sofa_fabric, false)
	_add_static_box(living, Vector3(-5.92, 0.82, 0.55), Vector3(0.16, 0.68, 1.08), _m_wood_mahogany, false)

	# Low Mahogany Tea Table at (-3.6, 0.0, +0.60) with Teapot, Tray & 4 Ceramic Cups
	_add_static_box(living, Vector3(-3.6, 0.46, 0.60), Vector3(1.65, 0.08, 0.96), _m_wood_mahogany, true, "TeaTable")
	for lx in [-0.72, 0.72]:
		for lz in [-0.38, 0.38]:
			_add_static_box(living, Vector3(-3.6 + lx, 0.22, 0.60 + lz), Vector3(0.09, 0.44, 0.09), _m_wood_mahogany, false)
	# Bamboo tea tray + teapot + lotus tea tin + cups
	_add_static_box(living, Vector3(-3.6, 0.515, 0.60), Vector3(0.68, 0.03, 0.44), _m_wood_oak, false)
	_add_static_cyl(living, Vector3(-3.66, 0.61, 0.58), 0.09, 0.11, 0.16, m_white)
	_add_static_cyl(living, Vector3(-3.66, 0.70, 0.58), 0.05, 0.05, 0.03, m_gold)
	_add_static_cyl(living, Vector3(-3.40, 0.60, 0.52), 0.055, 0.055, 0.14, WorldBuilderUtils.get_mat("red_crimson"))
	for cup_ofs in [Vector2(-0.18, 0.14), Vector2(-0.04, 0.15), Vector2(0.10, 0.14), Vector2(0.22, 0.10)]:
		_add_static_cyl(living, Vector3(-3.6 + cup_ofs.x, 0.565, 0.60 + cup_ofs.y), 0.035, 0.030, 0.065, m_white)

	_register_interactable("brew_tea", "[E] 🍵 Pha trà ấm (+35 Thể lực)", Vector3(-3.6, 0.65, 0.60), 2.6)
	_register_slot("sit_tea", "sit_tea", Vector3(-3.6, 0.0, 1.48), 0.0)


func _build_trophy_and_diary_cabinet() -> void:
	# Tủ Kỷ Vật Đảo Trưởng along North-Center Wall (x = -1.10, z = -5.45)
	var cab := Node3D.new()
	cab.name = "CommanderTrophyCabinet"
	cab.position = Vector3(-1.10, 0.0, -5.45)
	add_child(cab)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_sub_hull := _make_mat(Color(0.11, 0.13, 0.16), 0.42, 0.35)
	var m_sky_photo := _make_mat(Color(0.18, 0.58, 0.78), 0.35)
	var m_green_photo := _make_mat(Color(0.20, 0.56, 0.28), 0.35)

	# Solid Mahogany Base Credenza (y = 0..0.72) + Side/Back/Top Display Frame (total 3.4m x 2.35m x 0.78m)
	_add_static_box(cab, Vector3(0.0, 0.36, 0.0), Vector3(3.40, 0.72, 0.78), _m_wood_mahogany, true, "TrophyCabinetBase")
	_add_static_box(cab, Vector3(0.0, 1.54, -0.35), Vector3(3.40, 1.64, 0.08), _m_wood_mahogany, true)
	_add_static_box(cab, Vector3(-1.66, 1.54, 0.0), Vector3(0.08, 1.64, 0.76), _m_wood_mahogany, true)
	_add_static_box(cab, Vector3( 1.66, 1.54, 0.0), Vector3(0.08, 1.64, 0.76), _m_wood_mahogany, true)
	_add_static_box(cab, Vector3(0.0, 2.34, 0.0), Vector3(3.52, 0.12, 0.84), _m_wood_mahogany, false)
	# Internal glass display shelves & warm top LED strip
	_add_static_box(cab, Vector3(0.0, 1.38, 0.0), Vector3(3.24, 0.04, 0.64), _m_glass_clear, false)
	_add_static_box(cab, Vector3(0.0, 2.25, 0.05), Vector3(3.10, 0.04, 0.08), _m_lamp_glow, false)
	# Front clear showcase glass panes
	_add_static_box(cab, Vector3(0.0, 1.54, 0.37), Vector3(3.24, 1.56, 0.03), _m_glass_clear, false)

	# Centerpiece: Miniature SSN-189 Bạch Đằng Submarine Model on Walnut Plinth (y = 1.40)
	_add_static_box(cab, Vector3(0.0, 1.44, 0.02), Vector3(1.16, 0.07, 0.34), _m_wood_oak, false)
	_add_static_box(cab, Vector3(0.0, 1.44, 0.195), Vector3(0.42, 0.05, 0.02), m_gold, false)
	for px in [-0.30, 0.30]:
		_add_static_box(cab, Vector3(px, 1.54, 0.02), Vector3(0.05, 0.16, 0.14), m_gold, false)
	var hull := _add_static_cyl(cab, Vector3(0.0, 1.68, 0.02), 0.11, 0.11, 0.96, m_sub_hull, false, 14)
	hull.rotation.z = PI * 0.5
	# Rounded bow & tapered stern + streamlined sail + diving planes + bronze propeller
	var bow := MeshInstance3D.new()
	var bow_s := SphereMesh.new()
	bow_s.radius = 0.11
	bow_s.height = 0.22
	bow_s.material = m_sub_hull
	bow.mesh = bow_s
	bow.position = Vector3(0.48, 1.68, 0.02)
	bow.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	cab.add_child(bow)
	var stern := _add_static_cyl(cab, Vector3(-0.56, 1.68, 0.02), 0.03, 0.11, 0.22, m_sub_hull, false, 10)
	stern.rotation.z = PI * 0.5
	_add_static_box(cab, Vector3(0.14, 1.84, 0.02), Vector3(0.24, 0.18, 0.09), m_sub_hull, false)
	_add_static_box(cab, Vector3(0.14, 1.86, 0.02), Vector3(0.07, 0.02, 0.24), m_sub_hull, false)
	_add_static_box(cab, Vector3(-0.68, 1.68, 0.02), Vector3(0.03, 0.14, 0.14), m_gold, false)

	# Left Shelf: Framed Truong Sa Wonder Photo Cards (Sovereignty Monument, Lighthouse, DK1/15, Bang Vuong)
	var photo_mats: Array[Material] = [m_sky_photo, m_green_photo, m_sky_photo, m_red]
	for pi in range(4):
		var px := -1.32 + float(pi) * 0.30
		var py := 1.62 if pi < 2 else 0.96
		var offset_x := px if pi < 2 else (-1.32 + float(pi - 2) * 0.38)
		_add_static_box(cab, Vector3(offset_x, py, -0.08), Vector3(0.26, 0.34, 0.04), m_gold, false)
		_add_static_box(cab, Vector3(offset_x, py, -0.055), Vector3(0.21, 0.28, 0.02), photo_mats[pi], false)

	# Right Shelf: Stack of Mainland Letters (tied with red ribbon) + Commander's Leather Diary + Medal Case
	for li in range(5):
		_add_static_box(cab, Vector3(1.12, 0.76 + float(li) * 0.032, 0.04), Vector3(0.32, 0.024, 0.22), m_white, false)
	_add_static_box(cab, Vector3(1.12, 0.84, 0.04), Vector3(0.05, 0.17, 0.23), m_red, false)
	# Leather-bound Commander Diary with gold crest
	_add_static_box(cab, Vector3(0.42, 0.77, 0.08), Vector3(0.34, 0.07, 0.44), m_red, false)
	_add_static_box(cab, Vector3(0.42, 0.81, 0.08), Vector3(0.14, 0.015, 0.14), m_gold, false)
	# Upper right Naval Order Medal Plaque
	_add_static_box(cab, Vector3(1.08, 1.62, -0.06), Vector3(0.42, 0.32, 0.06), m_red, false)
	_add_static_cyl(cab, Vector3(1.08, 1.62, -0.01), 0.09, 0.09, 0.03, m_gold)

	_register_interactable("trophy_cabinet", "[E] 🏆 Xem Tủ Kỷ Vật & Nhật Ký", Vector3(-1.10, 1.25, -4.75), 2.8)
	_register_slot("read_diary", "read_diary", Vector3(-1.10, 0.0, -4.05), 0.0)


func _build_kitchen_area() -> void:
	# North-West Kitchen Zone (x in [-7.35, -3.70], z in [-5.85, -2.55])
	var kit := Node3D.new()
	kit.name = "IslandKitchen"
	add_child(kit)

	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_crop := WorldBuilderUtils.get_mat("crop_green")
	var m_fish := _make_mat(Color(0.56, 0.74, 0.88), 0.28, 0.40)
	var m_basket := _make_mat(Color(0.72, 0.56, 0.32), 0.86)

	# Tiled kitchen floor mat
	_add_static_box(kit, Vector3(-5.55, 0.012, -4.25), Vector3(3.55, 0.024, 3.15), _m_tile_kitchen, false)

	# L-Shaped Kitchen Countertop (North run + West run, height 0.90m)
	_add_static_box(kit, Vector3(-5.55, 0.44, -5.42), Vector3(3.45, 0.88, 0.82), _m_wood_oak, true, "KitchenCounterN")
	_add_static_box(kit, Vector3(-5.55, 0.90, -5.42), Vector3(3.52, 0.06, 0.88), _m_tile_kitchen, false)
	_add_static_box(kit, Vector3(-6.98, 0.44, -3.90), Vector3(0.82, 0.88, 2.30), _m_wood_oak, true, "KitchenCounterW")
	_add_static_box(kit, Vector3(-6.98, 0.90, -3.90), Vector3(0.88, 0.06, 2.34), _m_tile_kitchen, false)

	# Upper wooden spice/dish cabinets along North wall
	_add_static_box(kit, Vector3(-5.55, 2.25, -5.62), Vector3(3.20, 0.78, 0.42), _m_wood_oak, false)

	# 2-Burner Stove & Steaming Stainless Soup Pot
	_add_static_box(kit, Vector3(-5.25, 0.96, -5.40), Vector3(0.92, 0.07, 0.58), m_dark, false)
	_add_static_cyl(kit, Vector3(-5.48, 1.00, -5.40), 0.14, 0.14, 0.02, WorldBuilderUtils.get_mat("red_crimson"))
	_add_static_cyl(kit, Vector3(-5.02, 1.00, -5.40), 0.13, 0.13, 0.02, m_steel)
	_add_static_cyl(kit, Vector3(-5.48, 1.12, -5.40), 0.17, 0.16, 0.22, m_steel)
	_add_static_cyl(kit, Vector3(-5.48, 1.24, -5.40), 0.175, 0.175, 0.03, m_steel)
	# Subtle wisp of warm steam above pot
	_add_static_cyl(kit, Vector3(-5.48, 1.46, -5.40), 0.18, 0.07, 0.36, _m_pot_steam)

	# Woven Bamboo Basket with Fresh Silver Sea Fish & Green Island Vegetables on West Counter
	_add_static_cyl(kit, Vector3(-6.92, 1.05, -3.55), 0.34, 0.26, 0.22, m_basket)
	for fi in range(3):
		var fish := _add_static_cyl(kit, Vector3(-6.96 + float(fi) * 0.06, 1.16, -3.55 + float(fi - 1) * 0.10), 0.045, 0.07, 0.36, m_fish, false, 8)
		fish.rotation = Vector3(0.15, 0.4 * float(fi), PI * 0.48)
	# Green island vegetables basket beside fish
	_add_static_cyl(kit, Vector3(-6.92, 1.04, -4.32), 0.28, 0.22, 0.20, m_basket)
	for vi in range(4):
		var v_ang := float(vi) * 1.57
		var veg := MeshInstance3D.new()
		var vs := SphereMesh.new()
		vs.radius = 0.12
		vs.height = 0.16
		vs.material = m_crop
		veg.mesh = vs
		veg.position = Vector3(-6.92 + cos(v_ang) * 0.09, 1.16, -4.32 + sin(v_ang) * 0.09)
		veg.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		kit.add_child(veg)

	_register_interactable("cook_meal", "[E] 🍲 Nấu cá tươi & rau đảo (Buff)", Vector3(-5.45, 1.05, -4.55), 2.7)
	_register_slot("cook", "cook", Vector3(-5.30, 0.0, -4.25), 0.0)


func _build_bedroom_and_wardrobe() -> void:
	# East Bedroom Wing (x in [+2.6, +7.35], z in [-5.8, +5.6])
	var bed_area := Node3D.new()
	bed_area.name = "CommanderBedroom"
	add_child(bed_area)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_khaki := _make_mat(Color(0.68, 0.60, 0.42), 0.78)
	var m_camo := _make_mat(Color(0.24, 0.38, 0.22), 0.82)
	var m_polo := _make_mat(Color(0.16, 0.46, 0.68), 0.78)

	# Cozy bedside woven rug
	_add_static_box(bed_area, Vector3(4.95, 0.01, -3.55), Vector3(3.60, 0.02, 3.20), _m_rug, false)

	# Neat Naval Teak Bed against East Wall (center x = +5.95, z = -3.55, 2.25m x 1.78m)
	_add_static_box(bed_area, Vector3(5.95, 0.24, -3.55), Vector3(2.26, 0.48, 1.80), _m_wood_mahogany, true, "NavalBed")
	_add_static_box(bed_area, Vector3(7.04, 0.78, -3.55), Vector3(0.14, 1.15, 1.84), _m_wood_mahogany, false)
	# Mattress + crisp white sheet + neatly folded dark-navy naval blanket + 2 plump pillows
	_add_static_box(bed_area, Vector3(5.92, 0.56, -3.55), Vector3(2.12, 0.22, 1.66), _m_bed_sheet, false)
	_add_static_box(bed_area, Vector3(5.58, 0.69, -3.55), Vector3(1.42, 0.08, 1.70), _m_bed_navy, false)
	_add_static_box(bed_area, Vector3(6.65, 0.72, -3.98), Vector3(0.46, 0.14, 0.62), m_white, false)
	_add_static_box(bed_area, Vector3(6.65, 0.72, -3.12), Vector3(0.46, 0.14, 0.62), m_white, false)

	# Bedside Nightstand + Emissive Warm Reading Lamp
	_add_static_box(bed_area, Vector3(6.72, 0.30, -2.15), Vector3(0.56, 0.60, 0.56), _m_wood_mahogany, true)
	_add_static_cyl(bed_area, Vector3(6.72, 0.72, -2.15), 0.06, 0.09, 0.24, m_gold)
	_add_static_cyl(bed_area, Vector3(6.72, 0.92, -2.15), 0.14, 0.20, 0.24, _m_lamp_glow)

	_register_interactable("sleep_bed", "[E] 🛏️ Nghỉ ngơi (Chọn 5 khung giờ)", Vector3(5.15, 0.80, -3.55), 2.8)
	_register_slot("sleep", "sleep", Vector3(4.35, 0.0, -3.55), -PI * 0.5)

	# Tủ 4 Trang Phục (Tall Wood Wardrobe) against East Wall South (x = +6.92, z = +2.65)
	var ward := Node3D.new()
	ward.name = "Wardrobe4Outfits"
	ward.position = Vector3(6.92, 0.0, 2.65)
	bed_area.add_child(ward)

	_add_static_box(ward, Vector3(0.0, 1.18, 0.0), Vector3(0.84, 2.36, 2.30), _m_wood_mahogany, true, "WardrobeBody")
	_add_static_box(ward, Vector3(-0.04, 2.40, 0.0), Vector3(0.96, 0.10, 2.42), _m_wood_mahogany, false)
	# Glass-front showcase slots showing 4 distinct Naval Outfits hanging neatly inside!
	var outfit_mats: Array[Material] = [m_white, m_khaki, m_camo, m_polo]
	for oi in range(4):
		var oz := -0.78 + float(oi) * 0.52
		_add_static_box(ward, Vector3(-0.36, 1.25, oz), Vector3(0.16, 1.56, 0.42), _m_wood_oak, false)
		_add_static_box(ward, Vector3(-0.38, 1.48, oz), Vector3(0.12, 0.74, 0.30), outfit_mats[oi], false)
		_add_static_box(ward, Vector3(-0.41, 1.90, oz), Vector3(0.04, 0.04, 0.28), m_gold, false)
	_add_static_box(ward, Vector3(-0.44, 1.25, 0.0), Vector3(0.02, 1.72, 2.08), _m_glass_clear, false)
	# Brass wardrobe handles
	_add_static_box(ward, Vector3(-0.46, 1.15, -0.08), Vector3(0.04, 0.24, 0.04), m_gold, false)
	_add_static_box(ward, Vector3(-0.46, 1.15,  0.08), Vector3(0.04, 0.24, 0.04), m_gold, false)

	_register_interactable("wardrobe_4_outfits", "[E] 👔 Thay Trang Phục (4 bộ)", Vector3(6.10, 1.20, 2.65), 2.7)


func _build_coastal_windows_and_decor() -> void:
	var decor := Node3D.new()
	decor.name = "CoastalWindowsAndDecor"
	add_child(decor)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_green := WorldBuilderUtils.get_mat("crop_green")

	# Sunlit Sea-View Windows on South Wall flanking Exit Door & on West Wall
	var win_defs: Array[Array] = [
		[Vector3(-4.4, 1.85, ROOM_D * 0.5 - 0.04), 0.0, 2.20, 1.48],
		[Vector3( 4.2, 1.85, ROOM_D * 0.5 - 0.04), 0.0, 2.20, 1.48],
		[Vector3(-ROOM_W * 0.5 + 0.04, 1.85, 0.6), PI * 0.5, 2.00, 1.48],
	]
	for wd in win_defs:
		var wn := Node3D.new()
		wn.position = wd[0]
		wn.rotation.y = wd[1]
		decor.add_child(wn)
		var ww: float = wd[2]
		var wh: float = wd[3]
		_add_static_box(wn, Vector3(0.0, 0.0, 0.0), Vector3(ww + 0.16, wh + 0.16, 0.08), m_white, false)
		_add_static_box(wn, Vector3(0.0, 0.0, -0.03), Vector3(ww - 0.06, wh - 0.06, 0.04), _m_window_coastal, false)
		_add_static_box(wn, Vector3(0.0, 0.0, -0.05), Vector3(0.06, wh, 0.03), m_white, false)
		_add_static_box(wn, Vector3(0.0, 0.05, -0.05), Vector3(ww, 0.06, 0.03), m_white, false)

	# Framed Truong Sa Sovereignty Wall Painting & Naval Clock on Bedroom Partition West face
	_add_static_box(decor, Vector3(2.20, 1.95, -2.5), Vector3(0.06, 1.08, 1.56), m_gold, false)
	_add_static_box(decor, Vector3(2.17, 1.95, -2.5), Vector3(0.04, 0.94, 1.40), m_red, false)
	_add_static_cyl(decor, Vector3(2.18, 2.55, -4.4), 0.22, 0.22, 0.05, m_white).rotation.z = PI * 0.5

	# Potted indoor Bang Vuong bonsai in SW corner
	_add_static_cyl(decor, Vector3(-6.55, 0.24, 5.05), 0.30, 0.22, 0.48, _m_wood_mahogany, true)
	_add_static_cyl(decor, Vector3(-6.55, 0.72, 5.05), 0.05, 0.07, 0.56, _m_wood_oak)
	var plant := MeshInstance3D.new()
	var ps := SphereMesh.new()
	ps.radius = 0.46
	ps.height = 0.62
	ps.material = m_green
	plant.mesh = ps
	plant.position = Vector3(-6.55, 1.12, 5.05)
	plant.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	decor.add_child(plant)
