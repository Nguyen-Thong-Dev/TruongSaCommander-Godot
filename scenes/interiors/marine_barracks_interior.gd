extends Node3D
class_name MarineBarracksInterior

## Brigade 147 Marine Barracks ("Doanh Trại Lữ Đoàn HQĐB 147" — building_id: "marine_barracks")
## 18m x 10m x 3.7m military barracks with 6 crisp double-tier bunk beds featuring neatly folded
## Vietnamese Army green square blankets ("chăn màn vuông"), red-locked vertical rifle rack ("giá súng khóa đỏ"),
## olive personal lockers, duty schedule board & NCO desk, 6 bunk/duty ActivitySlots, LightmapGI + 3 non-shadow OmniLight3D,
## and Exit Door ("exit_to_island").

const ROOM_W: float = 18.0
const ROOM_D: float = 10.0
const ROOM_H: float = 3.70

var _building_id: String = "marine_barracks"
var _building_name: String = "Doanh Trại Lữ Đoàn HQĐB 147"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _m_floor: StandardMaterial3D = null
var _m_wall_upper: StandardMaterial3D = null
var _m_wall_dado: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_olive_steel: StandardMaterial3D = null
var _m_olive_locker: StandardMaterial3D = null
var _m_blanket_green: StandardMaterial3D = null
var _m_sheet_white: StandardMaterial3D = null
var _m_gun_wood: StandardMaterial3D = null
var _m_gun_metal: StandardMaterial3D = null
var _m_lock_red: StandardMaterial3D = null
var _m_board_green: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_boot_black: StandardMaterial3D = null


func _ready() -> void:
	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell()
	_build_spawn_and_exit()
	_build_six_double_bunk_beds()
	_build_olive_lockers()
	_build_red_locked_rifle_rack()
	_build_schedule_board_and_duty_desk()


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
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-6.80, 0.08, 0.0))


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
		"inspect_barracks":
			return {
				"toast": "Kiểm tra nội vụ Lữ đoàn HQĐB 147: 12 giường chăn màn vuông chuẩn chính quy, giá súng khóa đỏ niêm phong đủ cơ số!",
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
	_m_floor = _make_mat(Color(0.66, 0.68, 0.65), 0.58)
	_m_wall_upper = _make_mat(Color(0.92, 0.93, 0.87), 0.82)
	_m_wall_dado = _make_mat(Color(0.32, 0.44, 0.30), 0.72)
	_m_ceiling = _make_mat(Color(0.95, 0.96, 0.94), 0.86)
	_m_olive_steel = _make_mat(Color(0.24, 0.32, 0.21), 0.50, 0.35)
	_m_olive_locker = _make_mat(Color(0.28, 0.38, 0.25), 0.48, 0.28)
	_m_blanket_green = _make_mat(Color(0.18, 0.38, 0.19), 0.90)
	_m_sheet_white = _make_mat(Color(0.94, 0.95, 0.96), 0.88)
	_m_gun_wood = _make_mat(Color(0.42, 0.24, 0.13), 0.66)
	_m_gun_metal = _make_mat(Color(0.16, 0.18, 0.20), 0.38, 0.55)
	_m_lock_red = _make_mat(Color(0.90, 0.11, 0.10), 0.35, 0.15)
	_m_board_green = _make_mat(Color(0.10, 0.34, 0.22), 0.78)
	_m_boot_black = _make_mat(Color(0.12, 0.13, 0.14), 0.52)

	_m_led_white = StandardMaterial3D.new()
	_m_led_white.albedo_color = Color(0.98, 1.0, 0.98)
	_m_led_white.emission_enabled = true
	_m_led_white.emission = Color(0.96, 0.99, 0.96)
	_m_led_white.emission_energy_multiplier = 2.5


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
	env.background_color = Color(0.12, 0.14, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.64, 0.66, 0.62)
	env.ambient_light_energy = 0.74
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	add_child(we)

	# 3 Crisp Barracks Ceiling Non-Shadow OmniLight3D (BAKE_STATIC) + 6 Emissive Fluorescent Bars
	for lx: float in [-5.2, 0.2, 5.6]:
		var l := OmniLight3D.new()
		l.name = "BarracksLight_%d" % int(lx + 10.0)
		l.position = Vector3(lx, 3.25, 0.0)
		l.light_color = Color(0.98, 0.99, 0.94)
		l.light_energy = 1.48
		l.omni_range = 19.0
		l.shadow_enabled = false
		l.light_bake_mode = Light3D.BAKE_STATIC
		add_child(l)
		_add_static_box(self, Vector3(lx, ROOM_H - 0.06, -1.8), Vector3(1.85, 0.06, 0.22), _m_led_white, false)
		_add_static_box(self, Vector3(lx, ROOM_H - 0.06,  1.8), Vector3(1.85, 0.06, 0.22), _m_led_white, false)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 9.0
	var hd := ROOM_D * 0.5 # 5.0
	var wt := 0.36
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Sealed Floor top strictly at Y = 0.0
	_add_static_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor, true, "Floor")
	# Crisp white barracks center aisle alignment strips
	_add_static_box(shell, Vector3(0.0, 0.008, -1.45), Vector3(16.4, 0.015, 0.09), m_white, false)
	_add_static_box(shell, Vector3(0.0, 0.008,  1.45), Vector3(16.4, 0.015, 0.09), m_white, false)
	# Sealed Ceiling at Y = 3.70
	_add_static_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, "Ceiling")

	# 4 Sealed Perimeter Walls
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_upper, true, "WallNorth")
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_upper, true, "WallSouth")
	_add_static_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_upper, true, "WallWest")
	_add_static_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_upper, true, "WallEast")

	# Military Olive Painted Lower Dado Band (y = 0..1.25)
	_add_static_box(shell, Vector3(0.0, 0.625, -hd + 0.03), Vector3(ROOM_W, 1.25, 0.06), _m_wall_dado, false)
	_add_static_box(shell, Vector3(0.0, 0.625,  hd - 0.03), Vector3(ROOM_W, 1.25, 0.06), _m_wall_dado, false)
	_add_static_box(shell, Vector3(-hw + 0.03, 0.625, 0.0), Vector3(0.06, 1.25, ROOM_D), _m_wall_dado, false)
	_add_static_box(shell, Vector3( hw - 0.03, 0.625, 0.0), Vector3(0.06, 1.25, ROOM_D), _m_wall_dado, false)


func _build_spawn_and_exit() -> void:
	# SpawnPoint at West entry facing +X (-PI*0.5) down the clean 18m central aisle
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(-6.80, 0.08, 0.0)
	_spawn_point.rotation = Vector3(0.0, -PI * 0.5, 0.0)
	add_child(_spawn_point)

	# West Double Barracks Exit Door ("exit_to_island") at x = -8.92, z = 0.0
	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(-ROOM_W * 0.5 + 0.08, 0.0, 0.0)
	add_child(door)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	_add_static_box(door, Vector3(0.0, 1.28, 0.0), Vector3(0.16, 2.56, 2.24), m_white, false)
	_add_static_box(door, Vector3(0.05, 1.18, -0.50), Vector3(0.08, 2.34, 0.94), _m_olive_steel, false)
	_add_static_box(door, Vector3(0.05, 1.18,  0.50), Vector3(0.08, 2.34, 0.94), _m_olive_steel, false)
	_add_static_box(door, Vector3(0.10, 1.05, -0.10), Vector3(0.05, 0.24, 0.05), m_gold, false)
	_add_static_box(door, Vector3(0.10, 1.05,  0.10), Vector3(0.05, 0.24, 0.05), m_gold, false)

	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", Vector3(-8.35, 1.15, 0.0), 2.7)


func _build_six_double_bunk_beds() -> void:
	# 6 Crisp Double-Tier Military Bunk Beds (3 along North wall, 3 along South wall)
	var bunks := Node3D.new()
	bunks.name = "MilitaryDoubleBunkBeds"
	add_child(bunks)

	var bunk_x: Array[float] = [-3.6, 0.2, 4.0]
	var slot_idx := 1

	for side_z: float in [-1.0, 1.0]:
		var bz: float = side_z * 3.72
		for bx: float in bunk_x:
			var bk := Node3D.new()
			bk.position = Vector3(bx, 0.0, bz)
			bunks.add_child(bk)

			# Solid bunk footprint collider + 4 corner steel posts (2.10m x 1.06m x 2.08m)
			_add_static_box(bk, Vector3(0.0, 1.04, 0.0), Vector3(2.14, 2.08, 1.08), _m_olive_steel, true)
			# Replace monolithic visual with detailed double-tier frame (keep box collider, rebuild visual cleanly!)
			var base_body := bk.get_child(0) as StaticBody3D
			if base_body != null and base_body.get_child_count() > 0:
				base_body.get_child(0).visible = false

			# 4 Corner Steel Posts
			for px: float in [-1.02, 1.02]:
				for pz: float in [-0.49, 0.49]:
					_add_static_box(bk, Vector3(px, 1.04, pz), Vector3(0.06, 2.08, 0.06), _m_olive_steel, false)
			# End headboards & upper safety rails
			for px: float in [-1.02, 1.02]:
				_add_static_box(bk, Vector3(px, 0.76, 0.0), Vector3(0.05, 0.44, 0.96), _m_olive_steel, false)
				_add_static_box(bk, Vector3(px, 1.72, 0.0), Vector3(0.05, 0.44, 0.96), _m_olive_steel, false)
			# Vertical steel climb ladder on aisle side
			var lad_z: float = -side_z * 0.53
			_add_static_box(bk, Vector3(0.62, 1.00, lad_z), Vector3(0.04, 1.92, 0.04), _m_olive_steel, false)
			_add_static_box(bk, Vector3(0.94, 1.00, lad_z), Vector3(0.04, 1.92, 0.04), _m_olive_steel, false)
			for r_i in range(5):
				_add_static_box(bk, Vector3(0.78, 0.34 + float(r_i) * 0.34, lad_z), Vector3(0.32, 0.035, 0.04), _m_olive_steel, false)

			# Lower Bunk (y=0.50) & Upper Bunk (y=1.46): Crisp white sheets + sharp SQUARE folded green blanket ("chăn màn vuông")!
			for tier_y: float in [0.50, 1.46]:
				_add_static_box(bk, Vector3(0.0, tier_y, 0.0), Vector3(2.04, 0.07, 0.98), _m_olive_steel, false)
				_add_static_box(bk, Vector3(0.0, tier_y + 0.08, 0.0), Vector3(1.96, 0.10, 0.92), _m_sheet_white, false)
				# Iconic razor-sharp Vietnamese Military Square-Folded Olive Blanket ("Chăn màn vuông") at foot
				_add_static_box(bk, Vector3(-0.62, tier_y + 0.25, 0.0), Vector3(0.46, 0.24, 0.44), _m_blanket_green, false)
				# Crisp folded white mosquito-net + pillow block at head
				_add_static_box(bk, Vector3(0.74, tier_y + 0.19, 0.0), Vector3(0.38, 0.12, 0.56), _m_sheet_white, false)

			# Neat Pair of Military Combat Boots aligned evenly beneath lower bunk
			var boot_z: float = -side_z * 0.36
			_add_static_box(bk, Vector3(-0.18, 0.11, boot_z), Vector3(0.11, 0.22, 0.28), _m_boot_black, false)
			_add_static_box(bk, Vector3( 0.02, 0.11, boot_z), Vector3(0.11, 0.22, 0.28), _m_boot_black, false)

			# Register 5 bunk ActivitySlots (+ 1 duty desk slot = 6 total)
			if slot_idx <= 5:
				var slot_rot := 0.0 if side_z < 0.0 else PI
				_register_slot("bunk_%d" % slot_idx, "barracks_rest", Vector3(bx, 0.0, side_z * 2.45), slot_rot)
				slot_idx += 1


func _build_olive_lockers() -> void:
	# Olive Steel Personal Uniform & Kit Lockers tucked cleanly between bunk beds
	var lockers := Node3D.new()
	lockers.name = "OlivePersonalLockers"
	add_child(lockers)

	var m_steel := WorldBuilderUtils.get_mat("stainless")
	for side_z: float in [-1.0, 1.0]:
		var lz: float = side_z * 4.52
		for lx: float in [-5.55, -1.70, 2.10, 5.85]:
			_add_static_box(lockers, Vector3(lx, 0.98, lz), Vector3(0.96, 1.96, 0.68), _m_olive_locker, true, "OliveLocker")
			var front_z: float = lz - side_z * 0.35
			_add_static_box(lockers, Vector3(lx, 0.98, front_z), Vector3(0.03, 1.84, 0.03), _m_olive_steel, false)
			_add_static_box(lockers, Vector3(lx - 0.12, 1.05, front_z), Vector3(0.05, 0.14, 0.04), m_steel, false)
			_add_static_box(lockers, Vector3(lx + 0.12, 1.05, front_z), Vector3(0.05, 0.14, 0.04), m_steel, false)


func _build_red_locked_rifle_rack() -> void:
	# Iconic Vietnamese Military Red-Locked Vertical Rifle Rack ("Giá Súng Khóa Đỏ") at East-North duty corner
	var rack := Node3D.new()
	rack.name = "RedLockedRifleRack"
	rack.position = Vector3(8.15, 0.0, -2.35)
	add_child(rack)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Heavy olive steel rifle cabinet backing, base & top hood (2.5m wide along Z)
	_add_static_box(rack, Vector3(0.32, 0.88, 0.0), Vector3(0.56, 1.76, 2.50), _m_olive_steel, true, "RifleRackFrame")
	_add_static_box(rack, Vector3(0.0, 0.08, 0.0), Vector3(0.76, 0.16, 2.56), _m_olive_steel, true)
	_add_static_box(rack, Vector3(0.0, 1.78, 0.0), Vector3(0.76, 0.12, 2.56), _m_olive_steel, false)

	# 8 Vertical Military Rifles neatly racked in line
	for ri in range(8):
		var rz := -0.98 + float(ri) * 0.28
		# Buttstock, receiver, barrel, curved magazine
		_add_static_box(rack, Vector3(-0.08, 0.34, rz), Vector3(0.11, 0.36, 0.055), _m_gun_wood, false)
		_add_static_box(rack, Vector3(-0.08, 0.72, rz), Vector3(0.10, 0.42, 0.055), _m_gun_metal, false)
		_add_static_box(rack, Vector3(-0.18, 0.74, rz), Vector3(0.14, 0.22, 0.045), _m_gun_metal, false) # Magazine
		_add_static_box(rack, Vector3(-0.08, 1.24, rz), Vector3(0.045, 0.66, 0.045), _m_gun_metal, false) # Barrel

	# Bold Crimson-Red Locking Crossbar ("Thanh Khóa Đỏ") & Brass Master Security Padlock!
	_add_static_box(rack, Vector3(-0.26, 0.96, 0.0), Vector3(0.09, 0.11, 2.52), _m_lock_red, false)
	_add_static_box(rack, Vector3(-0.28, 0.96, 1.20), Vector3(0.11, 0.18, 0.12), m_gold, false)
	# Red-White Duty Accountability Plaque above rack
	_add_static_box(rack, Vector3(0.02, 2.08, 0.0), Vector3(0.08, 0.34, 1.85), _m_lock_red, false)
	_add_static_box(rack, Vector3(-0.02, 2.08, 0.0), Vector3(0.04, 0.22, 1.68), m_white, false)

	_register_interactable("inspect_barracks", "[E] 🎖️ Kiểm Tra Nội Vụ & Giá Súng Khóa Đỏ", Vector3(7.15, 1.15, -2.10), 3.0)


func _build_schedule_board_and_duty_desk() -> void:
	# East-South Duty NCO Desk & Military Daily Routine Schedule Board
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Military Daily Schedule & Duty Board on East wall (x = +8.86, y = 2.05, z = +1.95)
	_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.08, 2.05, 1.95), Vector3(0.08, 1.56, 2.80), m_red, false)
	_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.11, 2.05, 1.95), Vector3(0.05, 1.36, 2.60), _m_board_green, false)
	_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.13, 2.60, 1.95), Vector3(0.04, 0.22, 2.50), m_red, false)
	_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.14, 2.60, 1.95), Vector3(0.03, 0.12, 1.80), m_gold, false)
	# Crisp schedule grid stripes
	for row_i in range(4):
		_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.13, 2.28 - float(row_i) * 0.24, 1.95), Vector3(0.02, 0.03, 2.32), m_white, false)

	# Duty NCO Wooden Desk & Stool at (7.65, 0.0, 2.15)
	_add_static_box(self, Vector3(7.65, 0.74, 2.15), Vector3(1.10, 0.07, 1.65), _m_gun_wood, true, "DutyDesk")
	_add_static_box(self, Vector3(7.65, 0.36, 1.48), Vector3(0.96, 0.72, 0.12), _m_gun_wood, true)
	_add_static_box(self, Vector3(7.65, 0.36, 2.82), Vector3(0.96, 0.72, 0.12), _m_gun_wood, true)
	# Open duty logbook + military telephone
	_add_static_box(self, Vector3(7.55, 0.795, 2.05), Vector3(0.36, 0.04, 0.48), m_white, false)
	_add_static_box(self, Vector3(7.72, 0.83, 2.62), Vector3(0.24, 0.12, 0.22), _m_olive_steel, false)
	_add_static_box(self, Vector3(6.65, 0.24, 2.15), Vector3(0.46, 0.48, 0.46), _m_gun_wood, true)

	# 6th ActivitySlot: Duty NCO standing/working at duty desk & schedule board
	_register_slot("duty_desk", "barracks_duty", Vector3(6.85, 0.0, 2.15), -PI * 0.5)
