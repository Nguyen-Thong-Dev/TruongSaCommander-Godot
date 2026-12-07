extends Node3D
class_name MarineBarracksInterior

## Brigade 147 Marine Barracks ("Doanh Trại Lữ Đoàn HQĐB 147" — building_id: "marine_barracks")
## V2.0 Phase 4 Overhaul (18m x 10m x 3.7m, Metal iOS 60 FPS):
## - ZERO LightmapGI! Crisp bright soft-shadow OmniLight3D + warm bounce fill via InteriorVisualUtils
## - Bright PBR Vietnamese tile floor, military olive dado, 3 spinning ceiling fans & live Scenic Coastal Windows
## - 6 detailed steel double-tier bunk beds with signature folded square army-green blankets ("chăn màn gấp vuông"),
##   white pillows, military backpacks ("ba lô con cóc") & aligned combat boots underneath
## - Olive steel personal lockers, locked red-framed rifle rack with 8 sculpted AK/rifle silhouettes,
##   schedule bulletin board & NCO duty desk!
## - Preserves 6 bunk/duty ActivitySlots, "inspect_barracks" & "exit_to_island"!

const ROOM_W: float = 18.0
const ROOM_D: float = 10.0
const ROOM_H: float = 3.70

var _building_id: String = "marine_barracks"
var _building_name: String = "Doanh Trại Lữ Đoàn HQĐB 147"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _fan_rotors: Array[Node3D] = []

var _m_floor: StandardMaterial3D = null
var _m_wall_upper: StandardMaterial3D = null
var _m_wall_dado: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_olive_steel: StandardMaterial3D = null
var _m_olive_locker: StandardMaterial3D = null
var _m_blanket_green: StandardMaterial3D = null
var _m_backpack_olive: StandardMaterial3D = null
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
	_build_coastal_windows()
	WorldBuilderUtils.batch_static_meshes(self)


func _exit_tree() -> void:
	for sm in [
		_m_floor, _m_wall_upper, _m_wall_dado, _m_ceiling, _m_olive_steel,
		_m_olive_locker, _m_blanket_green, _m_backpack_olive, _m_sheet_white,
		_m_gun_wood, _m_gun_metal, _m_lock_red, _m_board_green, _m_led_white, _m_boot_black
	]:
		if sm != null:
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_m_floor = null
	_m_wall_upper = null
	_m_wall_dado = null
	_m_ceiling = null
	_m_olive_steel = null
	_m_olive_locker = null
	_m_blanket_green = null
	_m_backpack_olive = null
	_m_sheet_white = null
	_m_gun_wood = null
	_m_gun_metal = null
	_m_lock_red = null
	_m_board_green = null
	_m_led_white = null
	_m_boot_black = null
	_fan_rotors.clear()
	_activity_slots.clear()
	_interactables.clear()
	_spawn_point = null


func _process(delta: float) -> void:
	for rotor: Node3D in _fan_rotors:
		if rotor != null:
			rotor.rotation.y = fposmod(rotor.rotation.y + delta * 2.4, TAU)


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
	_m_floor = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.96, 0.94), Vector3(0.50, 0.50, 0.50), 0.65, 0.44)
	_m_wall_upper = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.98, 0.96, 0.91), Vector3(0.30, 0.30, 0.30), 0.22, 0.88)
	_m_wall_dado = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.34, 0.46, 0.32), Vector3(0.32, 0.32, 0.32), 0.24, 0.72)
	_m_ceiling = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.97, 0.95), Vector3(0.28, 0.28, 0.28), 0.14, 0.90)
	_m_olive_steel = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.24, 0.33, 0.21), Vector3(0.60, 0.60, 0.60), 0.55, 0.46, 0.38)
	_m_olive_locker = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.29, 0.40, 0.25), Vector3(0.55, 0.55, 0.55), 0.50, 0.48, 0.30)
	_m_blanket_green = InteriorVisualUtils.make_fabric_mat(Color(0.18, 0.39, 0.19), 0.92)
	_m_backpack_olive = InteriorVisualUtils.make_pbr_mat("camo_military", Color(0.86, 0.92, 0.80), Vector3(1.4, 1.4, 1.4), 0.38, 0.88)
	_m_sheet_white = InteriorVisualUtils.make_fabric_mat(Color(0.95, 0.96, 0.97), 0.88)
	_m_gun_wood = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.52, 0.36), Vector3(0.80, 0.80, 0.80), 0.50, 0.56)
	_m_gun_metal = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.16, 0.18, 0.20), Vector3(1.0, 1.0, 1.0), 0.40, 0.36, 0.62)
	_m_lock_red = StandardMaterial3D.new()
	_m_lock_red.albedo_color = Color(0.90, 0.11, 0.10)
	_m_lock_red.roughness = 0.34
	_m_lock_red.metallic = 0.16
	_m_board_green = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.10, 0.36, 0.23), Vector3(0.6, 0.6, 0.6), 0.20, 0.78)
	_m_boot_black = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.11, 0.12, 0.13), Vector3(1.5, 1.5, 1.5), 0.18, 0.42)
	_m_led_white = InteriorVisualUtils.make_emissive_mat(Color(0.98, 1.0, 0.98), Color(0.96, 0.99, 0.95), 2.5)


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
	# Bright disciplined sunlit daylight barracks environment (ambient 0.60, Metal 60 FPS!)
	var mb_env := InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.72, 0.78, 0.72),
		Color(0.95, 0.97, 0.93),
		0.60,
		0.26,
		0.05
	)
	if mb_env != null and mb_env.environment != null:
		mb_env.environment.ambient_light_energy = 0.60
		mb_env.environment.ambient_light_color = Color(0.95, 0.97, 0.93)
		mb_env.environment.glow_enabled = false

	# Bright Unshadowed Fluorescent Fill Lights evenly illuminating all 18m (zero shadow bloat!)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(-4.2, 3.24, 0.0),
		Color(0.99, 0.99, 0.95),
		1.28,
		17.0,
		1.04
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(4.4, 3.24, 0.0),
		Color(0.99, 0.99, 0.95),
		1.28,
		17.0,
		1.04
	)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.2, 3.05, 0.0),
		Color(0.96, 0.98, 0.95),
		0.72,
		18.0,
		1.04
	)

	# 6 Emissive Fluorescent Tube Fixtures & 3 Spinning Military Barracks Ceiling Fans!
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	for lx: float in [-5.2, 0.2, 5.6]:
		for lz: float in [-1.85, 1.85]:
			InteriorVisualUtils.add_box(self, Vector3(lx, ROOM_H - 0.04, lz), Vector3(1.94, 0.06, 0.28), m_white, false, false)
			InteriorVisualUtils.add_box(self, Vector3(lx, ROOM_H - 0.07, lz), Vector3(1.82, 0.04, 0.18), _m_led_white, false, false)
		var rotor := InteriorVisualUtils.add_ceiling_fan(self, Vector3(lx, ROOM_H, 0.0), m_white)
		_fan_rotors.append(rotor)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 9.0
	var hd := ROOM_D * 0.5 # 5.0
	var wt := 0.36
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Sealed Tiled Floor strictly at Y = 0.0 (cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor, true, false, "Floor")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008, -1.45), Vector3(16.4, 0.012, 0.09), m_white, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008,  1.45), Vector3(16.4, 0.012, 0.09), m_white, false, false)
	# Sealed Ceiling at Y = 3.70
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, false, "Ceiling")

	# 4 Sealed Shadow-Casting Perimeter Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_upper, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_upper, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_upper, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_upper, true, true, "WallEast")

	# Military Olive Lower Dado Band + Crisp White Stripe (y = 0..1.25)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.625, -hd + 0.025), Vector3(ROOM_W, 1.25, 0.05), _m_wall_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.27,  -hd + 0.032), Vector3(ROOM_W, 0.04, 0.055), m_white, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.625,  hd - 0.025), Vector3(ROOM_W, 1.25, 0.05), _m_wall_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.27,   hd - 0.032), Vector3(ROOM_W, 0.04, 0.055), m_white, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.025, 0.625, 0.0), Vector3(0.05, 1.25, ROOM_D), _m_wall_dado, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.025, 0.625, 0.0), Vector3(0.05, 1.25, ROOM_D), _m_wall_dado, false, false)


func _build_spawn_and_exit() -> void:
	# SpawnPoint at West entry facing +X (-PI*0.5) straight down the bright 18m central aisle!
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
	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.28, 0.0), Vector3(0.16, 2.56, 2.26), m_white, false, true)
	InteriorVisualUtils.add_box(door, Vector3(0.05, 1.18, -0.50), Vector3(0.08, 2.34, 0.94), _m_olive_steel, false, true)
	InteriorVisualUtils.add_box(door, Vector3(0.05, 1.18,  0.50), Vector3(0.08, 2.34, 0.94), _m_olive_steel, false, true)
	InteriorVisualUtils.add_box(door, Vector3(0.10, 1.05, -0.10), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(door, Vector3(0.10, 1.05,  0.10), Vector3(0.05, 0.24, 0.05), m_gold, false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(-8.35, 1.15, 0.0), 2.7)


func _build_six_double_bunk_beds() -> void:
	# 6 Detailed Steel Double-Tier Bunk Beds (3 North, 3 South) with square folded army blankets, backpacks & boots!
	var bunks := Node3D.new()
	bunks.name = "MilitaryDoubleBunkBeds"
	add_child(bunks)

	var m_belt := WorldBuilderUtils.get_mat("wood_brown")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var bunk_x: Array[float] = [-3.6, 0.2, 4.0]
	var slot_idx := 1

	for side_z: float in [-1.0, 1.0]:
		var bz: float = side_z * 3.72
		for bx: float in bunk_x:
			var bk := Node3D.new()
			bk.position = Vector3(bx, 0.0, bz)
			bunks.add_child(bk)

			# Invisible clean footprint collider for the entire bunk bed
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			body.position = Vector3(0.0, 1.04, 0.0)
			var col := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(2.14, 2.08, 1.08)
			col.shape = sh
			body.add_child(col)
			bk.add_child(body)

			# 4 Corner Steel Posts + End Headboards & Upper Safety Guardrail
			for px: float in [-1.02, 1.02]:
				for pz: float in [-0.49, 0.49]:
					InteriorVisualUtils.add_box(bk, Vector3(px, 1.04, pz), Vector3(0.06, 2.08, 0.06), _m_olive_steel, false, true)
				InteriorVisualUtils.add_box(bk, Vector3(px, 0.78, 0.0), Vector3(0.05, 0.42, 0.96), _m_olive_steel, false, true)
				InteriorVisualUtils.add_box(bk, Vector3(px, 1.74, 0.0), Vector3(0.05, 0.42, 0.96), _m_olive_steel, false, true)
			# Upper bunk aisle-side guardrail bar
			var aisle_z: float = -side_z * 0.50
			InteriorVisualUtils.add_box(bk, Vector3(-0.22, 1.80, aisle_z), Vector3(1.48, 0.04, 0.04), _m_olive_steel, false, true)

			# Vertical Steel Climb Ladder on aisle side
			var lad_z: float = -side_z * 0.53
			InteriorVisualUtils.add_box(bk, Vector3(0.62, 1.00, lad_z), Vector3(0.04, 1.92, 0.04), _m_olive_steel, false, true)
			InteriorVisualUtils.add_box(bk, Vector3(0.94, 1.00, lad_z), Vector3(0.04, 1.92, 0.04), _m_olive_steel, false, true)
			for r_i in range(5):
				InteriorVisualUtils.add_box(bk, Vector3(0.78, 0.34 + float(r_i) * 0.34, lad_z), Vector3(0.32, 0.035, 0.04), _m_olive_steel, false, false)

			# Lower Bunk (y=0.50) & Upper Bunk (y=1.46): Crisp white sheets + razor-sharp "chăn màn gấp vuông"!
			for tier_y: float in [0.50, 1.46]:
				InteriorVisualUtils.add_box(bk, Vector3(0.0, tier_y, 0.0), Vector3(2.04, 0.07, 0.98), _m_olive_steel, false, true)
				InteriorVisualUtils.add_box(bk, Vector3(0.0, tier_y + 0.08, 0.0), Vector3(1.96, 0.11, 0.92), _m_sheet_white, false, true)
				# Iconic Vietnamese Military Square-Folded Army-Green Blanket ("Chăn màn vuông") with folded layer seams
				InteriorVisualUtils.add_box(bk, Vector3(-0.62, tier_y + 0.25, 0.0), Vector3(0.46, 0.24, 0.46), _m_blanket_green, false, true)
				InteriorVisualUtils.add_box(bk, Vector3(-0.62, tier_y + 0.20, 0.0), Vector3(0.47, 0.015, 0.47), _m_olive_steel, false, false)
				InteriorVisualUtils.add_box(bk, Vector3(-0.62, tier_y + 0.30, 0.0), Vector3(0.47, 0.015, 0.47), _m_olive_steel, false, false)
				# Crisp folded white mosquito-net + plump pillow at head
				InteriorVisualUtils.add_box(bk, Vector3(0.74, tier_y + 0.19, 0.0), Vector3(0.38, 0.13, 0.58), _m_sheet_white, false, false)

			# Military Field Backpack ("Ba lô con cóc") & Aligned Combat Boots neatly tucked beneath lower bunk!
			var under_z: float = -side_z * 0.28
			# Sculpted olive military backpack with twin side pockets & rolled sleeping mat
			InteriorVisualUtils.add_box(bk, Vector3(0.38, 0.22, under_z), Vector3(0.36, 0.38, 0.24), _m_backpack_olive, false, true)
			InteriorVisualUtils.add_box(bk, Vector3(0.38, 0.18, under_z - side_z * 0.13), Vector3(0.24, 0.20, 0.06), _m_blanket_green, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(0.38, 0.34, under_z), Vector3(0.38, 0.05, 0.26), m_belt, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(0.38, 0.28, under_z - side_z * 0.14), Vector3(0.05, 0.05, 0.03), m_gold, false, false)
			# Two neat pairs of black leather combat boots aligned symmetrically
			for pair_x: float in [-0.52, -0.06]:
				for boot_dx: float in [-0.09, 0.09]:
					InteriorVisualUtils.add_box(bk, Vector3(pair_x + boot_dx, 0.11, under_z), Vector3(0.10, 0.22, 0.27), _m_boot_black, false, false)
					InteriorVisualUtils.add_box(bk, Vector3(pair_x + boot_dx, 0.04, under_z - side_z * 0.07), Vector3(0.10, 0.08, 0.14), _m_boot_black, false, false)

			# Register ALL 12 double-tier bunk mattresses (bunk_1..6 lower, bunk_7..12 upper)
			# so ZERO Brigade 147 marines ever stack or hover beside bunks!
			# Head rests toward +X pillow (x + 0.74); local -Z faces -X (rot_y = PI * 0.5) so lying back (-PI/2) puts head at +X!
			var lower_idx := slot_idx
			var upper_idx := slot_idx + 6
			_register_slot("bunk_%d" % lower_idx, "barracks_rest", Vector3(bx + 0.12, 0.635, bz), PI * 0.5)
			_register_slot("bunk_%d" % upper_idx, "barracks_rest", Vector3(bx + 0.12, 1.595, bz), PI * 0.5)
			# Also register aisle-edge bunk sitting slots for noon lunch / rest (feet planted on Y=0!)
			var seat_rot := PI if side_z < 0.0 else 0.0
			_register_slot("seat_%d" % lower_idx, "sit_chair", Vector3(bx, 0.0, side_z * 3.16), seat_rot, 0.58)
			slot_idx += 1


func _build_olive_lockers() -> void:
	# Green Steel Personal Footlockers & Tall Uniform Wardrobes tucked cleanly between bunks
	var lockers := Node3D.new()
	lockers.name = "OlivePersonalLockers"
	add_child(lockers)

	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	for side_z: float in [-1.0, 1.0]:
		var lz: float = side_z * 4.52
		for lx: float in [-5.55, -1.70, 2.10, 5.85]:
			InteriorVisualUtils.add_box(lockers, Vector3(lx, 0.98, lz), Vector3(0.96, 1.96, 0.68), _m_olive_locker, true, true, "OliveLocker")
			var front_z: float = lz - side_z * 0.35
			InteriorVisualUtils.add_box(lockers, Vector3(lx, 0.98, front_z), Vector3(0.03, 1.86, 0.025), _m_olive_steel, false, false)
			InteriorVisualUtils.add_box(lockers, Vector3(lx - 0.12, 1.05, front_z), Vector3(0.045, 0.15, 0.04), m_steel, false, false)
			InteriorVisualUtils.add_box(lockers, Vector3(lx + 0.12, 1.05, front_z), Vector3(0.045, 0.15, 0.04), m_steel, false, false)
			# Crisp white nametag plates & louver vents near top
			for dx: float in [-0.24, 0.24]:
				InteriorVisualUtils.add_box(lockers, Vector3(lx + dx, 1.62, front_z), Vector3(0.24, 0.08, 0.02), m_white, false, false)
				InteriorVisualUtils.add_box(lockers, Vector3(lx + dx, 1.78, front_z), Vector3(0.28, 0.06, 0.02), _m_olive_steel, false, false)


func _build_red_locked_rifle_rack() -> void:
	# Iconic Vietnamese Military Red-Framed Locked Rifle Rack ("Giá Súng Khóa Đỏ") stocked with 8 sculpted AK silhouettes!
	var rack := Node3D.new()
	rack.name = "RedLockedRifleRack"
	rack.position = Vector3(8.15, 0.0, -2.35)
	add_child(rack)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Heavy olive steel cabinet backing + bold red steel outer security surround frame (2.56m wide along Z)
	InteriorVisualUtils.add_box(rack, Vector3(0.34, 0.94, 0.0), Vector3(0.52, 1.88, 2.52), _m_olive_steel, true, true, "RifleRackFrame")
	InteriorVisualUtils.add_box(rack, Vector3(0.0, 0.08, 0.0), Vector3(0.78, 0.16, 2.58), _m_olive_steel, true, true)
	InteriorVisualUtils.add_box(rack, Vector3(0.0, 1.86, 0.0), Vector3(0.78, 0.12, 2.58), _m_lock_red, false, true)
	# Red vertical side armor posts
	for sz: float in [-1.26, 1.26]:
		InteriorVisualUtils.add_box(rack, Vector3(-0.34, 0.96, sz), Vector3(0.08, 1.84, 0.08), _m_lock_red, false, true)

	# 8 Detailed Aligned AK-47 / STV Military Rifle Silhouettes neatly racked vertically!
	for ri in range(8):
		var rz := -0.98 + float(ri) * 0.28
		# Tapered wooden buttstock + angled pistol grip
		InteriorVisualUtils.add_box(rack, Vector3(-0.06, 0.34, rz), Vector3(0.12, 0.36, 0.052), _m_gun_wood, false, true)
		var grip := InteriorVisualUtils.add_box(rack, Vector3(-0.15, 0.56, rz), Vector3(0.08, 0.13, 0.036), _m_gun_wood, false, false)
		grip.rotation.z = 0.32
		# Stamped dark-steel receiver body
		InteriorVisualUtils.add_box(rack, Vector3(-0.08, 0.72, rz), Vector3(0.10, 0.36, 0.050), _m_gun_metal, false, true)
		# Signature curved banana magazine (2 angled segments)
		var mag1 := InteriorVisualUtils.add_box(rack, Vector3(-0.18, 0.78, rz), Vector3(0.14, 0.12, 0.040), _m_gun_metal, false, false)
		mag1.rotation.z = -0.18
		var mag2 := InteriorVisualUtils.add_box(rack, Vector3(-0.27, 0.73, rz), Vector3(0.11, 0.10, 0.038), _m_gun_metal, false, false)
		mag2.rotation.z = -0.52
		# Wooden forend handguard + steel gas tube + slender rifle barrel + front sight hood
		InteriorVisualUtils.add_box(rack, Vector3(-0.09, 1.04, rz), Vector3(0.085, 0.26, 0.048), _m_gun_wood, false, false)
		InteriorVisualUtils.add_cyl(rack, Vector3(-0.07, 1.34, rz), 0.017, 0.019, 0.56, _m_gun_metal, false, false, 8)
		InteriorVisualUtils.add_cyl(rack, Vector3(-0.12, 1.24, rz), 0.014, 0.014, 0.24, _m_gun_metal, false, false, 8)
		InteriorVisualUtils.add_box(rack, Vector3(-0.11, 1.56, rz), Vector3(0.06, 0.05, 0.024), _m_gun_metal, false, false)

	# Bold Crimson-Red Security Locking Crossbar ("Thanh Khóa Đỏ") & Brass Master Security Padlock!
	InteriorVisualUtils.add_box(rack, Vector3(-0.34, 0.98, 0.0), Vector3(0.08, 0.11, 2.56), _m_lock_red, false, true)
	InteriorVisualUtils.add_box(rack, Vector3(-0.36, 0.98, 1.20), Vector3(0.10, 0.18, 0.12), m_gold, false, false)
	# Red-White-Gold Duty Accountability Plaque above rack
	InteriorVisualUtils.add_box(rack, Vector3(0.02, 2.16, 0.0), Vector3(0.08, 0.34, 1.90), _m_lock_red, false, false)
	InteriorVisualUtils.add_box(rack, Vector3(-0.02, 2.16, 0.0), Vector3(0.04, 0.22, 1.72), m_white, false, false)
	InteriorVisualUtils.add_box(rack, Vector3(-0.03, 2.16, 0.0), Vector3(0.025, 0.08, 1.20), m_gold, false, false)

	_register_interactable("inspect_barracks", "[E] Kiểm Tra Nội Vụ & Giá Súng Khóa Đỏ", Vector3(7.15, 1.15, -2.10), 3.0)


func _build_schedule_board_and_duty_desk() -> void:
	# East-South Duty NCO Desk, Military Schedule Bulletin Board & National Flag
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Framed National Flag centered high on East Wall between Rifle Rack & Bulletin Board
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(ROOM_W * 0.5 - 0.06, 2.68, -0.10),
		-PI * 0.5,
		Vector2(1.35, 0.90),
		"vn_flag.png",
		m_gold,
		0.05
	)

	# Military Daily Schedule & Training Bulletin Board on East wall (x = +8.88, y = 2.05, z = +2.05)
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.07, 2.05, 2.05), Vector3(0.08, 1.56, 2.84), m_red, false, true)
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.10, 2.05, 2.05), Vector3(0.05, 1.36, 2.64), _m_board_green, false, false)
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.12, 2.60, 2.05), Vector3(0.04, 0.22, 2.52), m_red, false, false)
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.13, 2.60, 2.05), Vector3(0.03, 0.11, 1.84), m_gold, false, false)
	# Crisp pinned white duty notices & daily schedule rows
	for row_i in range(4):
		InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.12, 2.28 - float(row_i) * 0.24, 2.05), Vector3(0.02, 0.03, 2.34), m_white, false, false)
	for nz: float in [1.15, 2.05, 2.95]:
		InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.125, 1.94, nz), Vector3(0.015, 0.44, 0.56), m_white, false, false)

	# Duty NCO Wooden Desk & Stool at (7.65, 0.0, 2.15)
	InteriorVisualUtils.add_box(self, Vector3(7.65, 0.74, 2.15), Vector3(1.12, 0.07, 1.68), _m_gun_wood, true, true, "DutyDesk")
	InteriorVisualUtils.add_box(self, Vector3(7.65, 0.36, 1.46), Vector3(0.96, 0.72, 0.12), _m_gun_wood, true, true)
	InteriorVisualUtils.add_box(self, Vector3(7.65, 0.36, 2.84), Vector3(0.96, 0.72, 0.12), _m_gun_wood, true, true)
	# Open duty logbook + military field telephone + warm desk lamp
	InteriorVisualUtils.add_box(self, Vector3(7.55, 0.795, 2.05), Vector3(0.36, 0.04, 0.48), m_white, false, false)
	InteriorVisualUtils.add_box(self, Vector3(7.72, 0.83, 2.64), Vector3(0.24, 0.12, 0.22), _m_olive_steel, false, false)
	InteriorVisualUtils.add_cyl(self, Vector3(7.86, 0.90, 1.56), 0.04, 0.08, 0.26, _m_olive_steel, false, false, 10)
	InteriorVisualUtils.add_cyl(self, Vector3(7.86, 1.06, 1.56), 0.09, 0.15, 0.14, _m_led_white, false, false, 12)
	InteriorVisualUtils.add_box(self, Vector3(6.65, 0.24, 2.15), Vector3(0.46, 0.48, 0.46), _m_gun_wood, true, true)

	_register_slot("duty_desk", "type_console", Vector3(6.65, 0.0, 2.15), -PI * 0.5, 0.48)

	# V3.0 Wave 2 Lively Barracks Props: Common Tea/Water Table, Potted Greenery & Standing Patrol Slots!
	# Compact unit thermos & tea table beside Duty NCO bay (clear of aisle & lockers!)
	var tea_tbl := Vector3(5.85, 0.0, -0.35)
	InteriorVisualUtils.add_box(self, tea_tbl + Vector3(0.0, 0.68, 0.0), Vector3(0.84, 0.06, 0.62), _m_gun_wood, true, false)
	for lx: float in [-0.36, 0.36]:
		for lz: float in [-0.24, 0.24]:
			InteriorVisualUtils.add_box(self, tea_tbl + Vector3(lx, 0.34, lz), Vector3(0.05, 0.68, 0.05), _m_olive_steel, false, false)
	InteriorVisualUtils.add_cyl(self, tea_tbl + Vector3(-0.18, 0.86, -0.06), 0.072, 0.078, 0.30, m_red, false, false, 10)
	InteriorVisualUtils.add_cyl(self, tea_tbl + Vector3( 0.16, 0.77,  0.04), 0.055, 0.070, 0.12, m_white, false, false, 10)
	InteriorVisualUtils.add_cyl(self, tea_tbl + Vector3( 0.28, 0.75, -0.10), 0.032, 0.026, 0.06, m_white, false, false, 8)
	# Lush potted tropical plants framing West entry doors
	InteriorVisualUtils.add_potted_plant(self, Vector3(-8.20, 0.0, -2.55), 0.90)
	InteriorVisualUtils.add_potted_plant(self, Vector3(-8.20, 0.0,  2.55), 0.90)

	# Standing duty-inspection slots AFTER Wave 1 bunks/seats/duty_desk!
	_register_slot("rifle_rack_check", "examine_med", Vector3(7.05, 0.0, -2.35), -PI * 0.5, 0.0)
	_register_slot("roster_check", "patrol_talk", Vector3(7.25, 0.0, 0.35), -PI * 0.5, 0.0)
	_register_slot("tea_table_stand", "idle", Vector3(4.95, 0.0, -0.35), -PI * 0.5, 0.0)


func _build_coastal_windows() -> void:
	# Sunlit live coastal windows along North & South walls!
	# 2 Full-height entry-bay windows at x = -7.25 (clear of bunks & lockers!)
	InteriorVisualUtils.add_scenic_window(
		self,
		Vector3(-7.25, 1.98, -ROOM_D * 0.5),
		0.0,
		1.80,
		1.42,
		Color(0.84, 0.88, 0.80),
		1,
		true,
		true,
		true
	)
	InteriorVisualUtils.add_scenic_window(
		self,
		Vector3(-7.25, 1.98, ROOM_D * 0.5),
		PI,
		1.80,
		1.42,
		Color(0.84, 0.88, 0.80),
		0,
		true,
		true,
		true
	)
	# 6 High ventilated barracks storm-grille windows cleanly above the 6 bunk beds (y = 2.74, height = 0.96)
	for wx: float in [-3.6, 0.2, 4.0]:
		InteriorVisualUtils.add_scenic_window(
			self,
			Vector3(wx, 2.74, -ROOM_D * 0.5),
			0.0,
			2.05,
			0.96,
			Color(0.86, 0.88, 0.82),
			1,
			true,
			false,
			true
		)
		InteriorVisualUtils.add_scenic_window(
			self,
			Vector3(wx, 2.74, ROOM_D * 0.5),
			PI,
			2.05,
			0.96,
			Color(0.86, 0.88, 0.82),
			0,
			true,
			false,
			true
		)
