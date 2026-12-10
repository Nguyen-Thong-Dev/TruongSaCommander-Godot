extends Node3D
class_name GuestHouseInterior

## Capital Guest House ("Nhà Khách Thủ Đô" - building_id: "guest_house")
## V12.0.0 Dedicated 2-Story Seamless Walkable Interior (Standard Isolation at Y = -180m, Metal iOS):
## - ZERO outdoor DC, ZERO LightmapGI, ZERO SubViewports, 1 warm WorldEnvironment (0.58 ambient, glow=false) + 5 unshadowed OmniLights
## - Floor 1 (22.0m x 15.0m x 4.20m, X[-11..+11], Z[-7.5..+7.5]):
##   * South Main Entrance (0, 0, +7.40) + Ceremonial Red Carpet Runner
##   * North Central Reception Desk (Ho Chi Minh Portrait, Guestbook `guest_register`, slot `reception`)
##   * West Wing Delegation Lounge (Mahogany tea set `brew_tea`, 8 seats `delegation_1..4` & `lounge_1..4`, Reception Lectern `delegation_reception`)
##   * East Wing Officers & Delegation Dining Hall (3 long tables, 10 seats `dining_1..10`, sideboard buffet)
##   * NE Seamless U-Staircase F1 -> F2 (Y=0.0 -> 2.10 -> 4.20m, 23.6 deg smooth Jolt collider ramps!)
## - Floor 2 (Y=+4.20m, Ceiling Y=+7.80m):
##   * 4 Open-Door Officer & Aircrew Quarters (12 single beds `officer_bed_1..12`, 4 reading desks `officer_desk_1..4`, personal wardrobes)
##   * SE VIP Delegation & Commander Spare Suite (`vip_bed_1`, `sleep_bed` -> `sleep_picker`, `wardrobe_4_outfits` -> `outfit_picker`, Coastal Window Lounge)

const ROOM_W: float = 22.0
const ROOM_D: float = 15.0
const FLOOR2_Y: float = 4.20
const FLOOR2_SLAB_T: float = 0.24 # Floor 1 clear ceiling = 3.96m; Floor 2 top strictly 4.20m!
const FLOOR2_CEIL_Y: float = 7.80 # Floor 2 clear height = 3.60m
const LANDING_Y: float = 2.10

var _building_id: String = "guest_house"
var _building_name: String = "Nhà Khách Thủ Đô"
var _spawn_point: Marker3D = null
var _room_root: Node3D = null

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _ceiling_fans: Array[Node3D] = []
var _local_mats: Dictionary = {}

# Shared interior materials
var _m_floor: StandardMaterial3D = null
var _m_floor_f2: StandardMaterial3D = null
var _m_wall: StandardMaterial3D = null
var _m_dado: StandardMaterial3D = null
var _m_ceil: StandardMaterial3D = null
var _m_wood: StandardMaterial3D = null
var _m_wood_light: StandardMaterial3D = null
var _m_granite: StandardMaterial3D = null
var _m_carpet: StandardMaterial3D = null
var _m_rug: StandardMaterial3D = null
var _m_cushion: StandardMaterial3D = null
var _m_pillow_accent: StandardMaterial3D = null
var _m_linen: StandardMaterial3D = null
var _m_blanket_olive: StandardMaterial3D = null
var _m_runner_navy: StandardMaterial3D = null
var _m_porcelain: StandardMaterial3D = null
var _m_mirror: StandardMaterial3D = null
var _m_glass_top: StandardMaterial3D = null
var _m_lamp_warm: StandardMaterial3D = null
var _m_bloom_red: StandardMaterial3D = null
var _m_bloom_gold: StandardMaterial3D = null
var _m_leaf_accent: StandardMaterial3D = null


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR CONTRACT
# ==============================================================================

func _ready() -> void:
	_build_interior()


func _exit_tree() -> void:
	for k: Variant in _local_mats.keys():
		var mv: Variant = _local_mats[k]
		if mv is StandardMaterial3D:
			var sm := mv as StandardMaterial3D
			sm.albedo_texture = null
			sm.normal_texture = null
			sm.roughness_texture = null
			sm.emission_texture = null
	_local_mats.clear()
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()
	_spawn_point = null
	_room_root = null
	_m_floor = null
	_m_floor_f2 = null
	_m_wall = null
	_m_dado = null
	_m_ceil = null
	_m_wood = null
	_m_wood_light = null
	_m_granite = null
	_m_carpet = null
	_m_rug = null
	_m_cushion = null
	_m_pillow_accent = null
	_m_linen = null
	_m_blanket_olive = null
	_m_runner_navy = null
	_m_porcelain = null
	_m_mirror = null
	_m_glass_top = null
	_m_lamp_warm = null
	_m_bloom_red = null
	_m_bloom_gold = null
	_m_leaf_accent = null


func _process(delta: float) -> void:
	var dt := minf(delta, 0.08)
	for fan: Node3D in _ceiling_fans:
		if is_instance_valid(fan):
			fan.rotation.y += dt * 4.0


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
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 5.40))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func trigger_room_interact(action_id: String) -> Dictionary:
	var result: Dictionary = {
		"toast": "",
		"modal": "",
		"stamina_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}

	match action_id:
		"exit_to_island":
			result["toast"] = "Bước ra khỏi Nhà Khách Thủ Đô, trở về Quảng Trường Trường Sa Lớn."
			result["portal_target"] = "exit_to_island"
		"guest_register":
			result["toast"] = "Đã ký Sổ Lưu Niệm Nhà Khách Thủ Đô: Chào mừng các đoàn công tác đất liền ra thăm Trường Sa!"
		"brew_tea":
			result["toast"] = "Thưởng thức chén trà sen Tây Hồ ấm nồng cùng đoàn đại biểu đất liền (+30 Thể lực)."
			result["stamina_delta"] = 30.0
			result["buff_name"] = "Tinh thần thư thái"
		"delegation_reception":
			var handled: bool = false
			var tree: SceneTree = get_tree() if is_inside_tree() else null
			if tree != null:
				var meeting_mgr := tree.get_first_node_in_group("hq_meeting_manager")
				if meeting_mgr != null and is_instance_valid(meeting_mgr) and meeting_mgr.has_method("conduct_delegation_reception"):
					var raw_res: Variant = meeting_mgr.call("conduct_delegation_reception")
					if raw_res is Dictionary:
						var dr := raw_res as Dictionary
						var ok_flag: bool = bool(dr.get("ok", false))
						if ok_flag:
							# HQMeetingManager._announce() already broadcasts the single authoritative reception toast!
							result["toast"] = ""
							handled = true
						else:
							var msg: String = str(dr.get("toast", ""))
							if not msg.is_empty():
								result["toast"] = msg
								handled = true
						if dr.has("stamina_delta"):
							result["stamina_delta"] = float(dr.get("stamina_delta", 0.0))
						if dr.has("buff_name"):
							result["buff_name"] = str(dr.get("buff_name", ""))
			if not handled:
				result["toast"] = "[NHÀ KHÁCH THỦ ĐÔ] Hôm nay chưa có đoàn công tác mới từ đất liền. Lịch đón đoàn định kỳ vào Thứ 3 & Thứ 6 hoặc khi tàu HQ-571 / chuyên cơ C-295M cập đảo."
		"sleep_bed":
			result["toast"] = "Nghỉ ngơi tại Phòng VIP Nhà Khách Thủ Đô — chọn khung giờ nghỉ."
			result["modal"] = "sleep_picker"
		"wardrobe_4_outfits":
			result["toast"] = "Mở tủ quân phục Phòng VIP — chọn giữa 4 bộ trang phục Đại Tá Thủ Trưởng."
			result["modal"] = "outfit_picker"
		_:
			result["toast"] = "Đã kiểm tra khu vực Nhà Khách Thủ Đô."

	return result


# ==============================================================================
# MASTER INTERIOR BUILDER
# ==============================================================================

func _build_interior() -> void:
	_activity_slots.clear()
	_interactables.clear()
	_ceiling_fans.clear()

	_room_root = Node3D.new()
	_room_root.name = "GuestHouseContent"
	add_child(_room_root)

	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 5.40)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	_init_materials()
	_setup_lighting_and_environment()
	_build_two_story_shell()
	_build_floor1_reception_and_entrance()
	_build_floor1_delegation_lounge()
	_build_floor1_officers_dining()
	_build_seamless_staircase()
	_build_floor2_quarters_and_vip()

	WorldBuilderUtils.batch_static_meshes(_room_root, 0.0)


func _init_materials() -> void:
	_m_floor = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.91, 0.84), Vector3(0.50, 0.50, 0.50), 0.50, 0.48)
	_m_floor_f2 = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.90, 0.82, 0.72), Vector3(0.46, 0.46, 0.46), 0.62, 0.54)
	_m_wall = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.97, 0.94, 0.88), Vector3(0.32, 0.32, 0.32), 0.24, 0.90)
	_m_dado = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.80, 0.62, 0.46), Vector3(0.50, 0.50, 0.50), 0.45, 0.64)
	_m_ceil = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.97, 0.96, 0.93), Vector3(0.28, 0.28, 0.28), 0.14, 0.94)
	_m_wood = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.68, 0.49, 0.35), Vector3(0.55, 0.55, 0.55), 0.54, 0.52)
	_m_wood_light = InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.86, 0.70, 0.52), Vector3(0.55, 0.55, 0.55), 0.46, 0.60)
	_m_granite = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.42, 0.40, 0.38), Vector3(0.65, 0.65, 0.65), 0.30, 0.34, 0.08)
	_m_carpet = InteriorVisualUtils.make_fabric_mat(Color(0.66, 0.11, 0.13), 0.92)
	_m_rug = InteriorVisualUtils.make_fabric_mat(Color(0.80, 0.72, 0.56), 0.94)
	_m_cushion = InteriorVisualUtils.make_fabric_mat(Color(0.70, 0.17, 0.16), 0.88)
	_m_pillow_accent = InteriorVisualUtils.make_fabric_mat(Color(0.92, 0.78, 0.36), 0.88)
	_m_linen = InteriorVisualUtils.make_fabric_mat(Color(0.96, 0.97, 0.98), 0.86)
	_m_blanket_olive = InteriorVisualUtils.make_fabric_mat(Color(0.26, 0.40, 0.24), 0.90)
	_m_runner_navy = InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.32, 0.54), 0.86)
	_m_porcelain = _make_gloss_mat("gh_porcelain", Color(0.96, 0.97, 0.99), 0.18, 0.05)
	_m_mirror = _make_gloss_mat("gh_mirror", Color(0.74, 0.86, 0.92), 0.06, 0.72)
	_m_glass_top = _make_transparent_mat("gh_glass", Color(0.78, 0.90, 0.95, 0.28), 0.08)
	_m_lamp_warm = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.88), Color(1.0, 0.88, 0.64), 2.2)
	_m_bloom_red = _make_gloss_mat("gh_bloom_red", Color(0.86, 0.18, 0.22), 0.60, 0.0)
	_m_bloom_gold = _make_gloss_mat("gh_bloom_gold", Color(0.96, 0.78, 0.18), 0.56, 0.0)
	_m_leaf_accent = _make_gloss_mat("gh_leaf_accent", Color(0.18, 0.50, 0.24), 0.68, 0.0)


func _make_gloss_mat(key: String, col: Color, rough: float, metal: float) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	_local_mats[key] = m
	return m


func _make_transparent_mat(key: String, col: Color, rough: float) -> StandardMaterial3D:
	if _local_mats.has(key):
		return _local_mats[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_local_mats[key] = m
	return m


func _setup_lighting_and_environment() -> void:
	# 1 warm WorldEnvironment (ambient 0.58, glow_enabled = false!) + exactly 5 unshadowed OmniLight3D!
	var gh_env := InteriorVisualUtils.setup_interior_environment(
		_room_root,
		Color(0.68, 0.78, 0.86),
		Color(0.98, 0.96, 0.92),
		0.58,
		0.30,
		0.05
	)
	if gh_env != null and gh_env.environment != null:
		gh_env.environment.ambient_light_energy = 0.58
		gh_env.environment.ambient_light_color = Color(0.98, 0.96, 0.92)
		gh_env.environment.glow_enabled = false

	# 5 unshadowed OmniLight3D covering Floor 1 & Floor 2 evenly (0 shadows -> ultra-fast Metal 30/60 FPS!)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 0.00, 3.55, -1.00), Color(1.00, 0.97, 0.92), 1.32, 18.5, 1.04)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-6.80, 3.55,  1.80), Color(1.00, 0.96, 0.88), 1.24, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 6.80, 3.55,  1.80), Color(0.99, 0.98, 0.94), 1.24, 15.5, 1.05)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3(-5.80, 7.25, -0.40), Color(1.00, 0.97, 0.91), 1.28, 18.5, 1.04)
	InteriorVisualUtils.add_fill_omni_light(_room_root, Vector3( 5.80, 7.25,  0.60), Color(1.00, 0.97, 0.91), 1.28, 18.5, 1.04)

	# Warm ceiling LED fixtures (emissive only, 0 extra lights!) + 2 spinning 3-blade ceiling fans on Floor 1
	var m_gold := WorldBuilderUtils.get_mat("gold")
	for fx: float in [-6.8, 0.0, 6.8]:
		InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(fx, FLOOR2_Y - FLOOR2_SLAB_T, -2.60), Color(1.0, 0.96, 0.86), 0.34, 2.2)
		InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(fx, FLOOR2_Y - FLOOR2_SLAB_T,  4.40), Color(1.0, 0.96, 0.86), 0.34, 2.2)
	var fan_w := InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3(-6.80, FLOOR2_Y - FLOOR2_SLAB_T, 1.80), _m_wood, m_gold)
	var fan_e := InteriorVisualUtils.add_ceiling_fan(_room_root, Vector3( 6.80, FLOOR2_Y - FLOOR2_SLAB_T, 1.80), _m_wood, m_gold)
	_ceiling_fans.append(fan_w)
	_ceiling_fans.append(fan_e)

	for fx2: float in [-6.5, 0.0, 6.5]:
		for fz2: float in [-4.5, 0.0, 4.6]:
			if fx2 > 3.5 and fz2 < -3.0:
				continue
			InteriorVisualUtils.add_ceiling_fixture(_room_root, Vector3(fx2, FLOOR2_CEIL_Y, fz2), Color(1.0, 0.96, 0.88), 0.32, 2.1)


func _build_two_story_shell() -> void:
	var hw := ROOM_W * 0.5 # 11.0
	var hd := ROOM_D * 0.5 # 7.5
	var wt := 0.44
	var total_h := FLOOR2_CEIL_Y # 7.80

	# Floor 1 Floor Slab (top strictly Y = 0.0) & Floor 2 Ceiling Slab (bottom Y = 7.80)
	_add_box(Vector3(0.0, -0.22, 0.0), Vector3(ROOM_W + wt * 2.0, 0.44, ROOM_D + wt * 2.0), _m_floor, true, false, "GH_Floor1")
	_add_box(Vector3(0.0, FLOOR2_CEIL_Y + 0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_ceil, true, false, "GH_Ceiling2")

	# 4 Continuous Full-Height Exterior Walls (Y in [0.0 .. 7.80])
	_add_box(Vector3(0.0, total_h * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, total_h + 0.4, wt), _m_wall, true, false, "GH_WallNorth")
	_add_box(Vector3(0.0, total_h * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, total_h + 0.4, wt), _m_wall, true, false, "GH_WallSouth")
	_add_box(Vector3(-hw - wt * 0.5, total_h * 0.5, 0.0), Vector3(wt, total_h + 0.4, ROOM_D + wt * 2.0), _m_wall, true, false, "GH_WallWest")
	_add_box(Vector3( hw + wt * 0.5, total_h * 0.5, 0.0), Vector3(wt, total_h + 0.4, ROOM_D + wt * 2.0), _m_wall, true, false, "GH_WallEast")

	# Floor 2 Structural Floor Slabs (top strictly Y = 4.20, thickness 0.24 -> underside F1 ceiling = 3.96m)
	# Cutout for NE U-Stairwell: X in [+4.50 .. +11.00], Z in [-7.50 .. -3.50]
	var f2_slab_cy := FLOOR2_Y - FLOOR2_SLAB_T * 0.5 # 4.08
	# Slab A (West & Central full depth): X in [-11.0 .. +4.5] (15.5m) x Z in [-7.5 .. +7.5] (15.0m)
	_add_box(Vector3((-hw + 4.50) * 0.5, f2_slab_cy, 0.0), Vector3(15.50, FLOOR2_SLAB_T, ROOM_D), _m_floor_f2, true, false, "GH_Floor2_West")
	# Slab B (East South of Stairwell): X in [+4.5 .. +11.0] (6.5m) x Z in [-3.5 .. +7.5] (11.0m)
	_add_box(Vector3((4.50 + hw) * 0.5, f2_slab_cy, (-3.50 + hd) * 0.5), Vector3(6.50, FLOOR2_SLAB_T, 11.00), _m_floor_f2, true, false, "GH_Floor2_East")

	# Wooden Wainscoting & Crown Molding on both Floor 1 and Floor 2
	# Strictly interrupted across NE Stairwell Cutout (X > +4.50 on North Wall, Z < -3.50 on East Wall)
	# so neither F1 Crown Molding (Y=3.89m) nor F2 Dado (Y=4.20..5.16m) cuts across the open stairwell or landing artwork!
	var f1_ceil := FLOOR2_Y - FLOOR2_SLAB_T # 3.96
	# Floor 1 Wainscoting Dado (full perimeter at Y=0.0..0.96, cleanly below half-landing Y=1.86)
	_add_box(Vector3(0.0, 0.48, -hd + 0.03), Vector3(ROOM_W - 0.1, 0.96, 0.05), _m_dado, false, false)
	_add_box(Vector3(0.0, 0.48,  hd - 0.03), Vector3(ROOM_W - 0.1, 0.96, 0.05), _m_dado, false, false)
	_add_box(Vector3(-hw + 0.03, 0.48, 0.0), Vector3(0.05, 0.96, ROOM_D - 0.1), _m_dado, false, false)
	_add_box(Vector3( hw - 0.03, 0.48, 0.0), Vector3(0.05, 0.96, ROOM_D - 0.1), _m_dado, false, false)
	# Floor 1 Crown Molding (Y=3.89m): North stops at X=+4.50; East stops at Z=-3.50!
	_add_box(Vector3((-hw + 4.50) * 0.5, f1_ceil - 0.07, -hd + 0.05), Vector3(15.50, 0.14, 0.10), _m_wood, false, false)
	_add_box(Vector3(0.0, f1_ceil - 0.07,  hd - 0.05), Vector3(ROOM_W, 0.14, 0.10), _m_wood, false, false)
	_add_box(Vector3(-hw + 0.05, f1_ceil - 0.07, 0.0), Vector3(0.10, 0.14, ROOM_D), _m_wood, false, false)
	_add_box(Vector3( hw - 0.05, f1_ceil - 0.07, (-3.50 + hd) * 0.5), Vector3(0.10, 0.14, 11.00), _m_wood, false, false)

	# Floor 2 Wainscoting Dado (Y=4.20..5.16m): North stops at X=+4.50; East stops at Z=-3.50!
	_add_box(Vector3((-hw + 0.05 + 4.50) * 0.5, FLOOR2_Y + 0.48, -hd + 0.03), Vector3(15.45, 0.96, 0.05), _m_dado, false, false)
	_add_box(Vector3(0.0, FLOOR2_Y + 0.48,  hd - 0.03), Vector3(ROOM_W - 0.1, 0.96, 0.05), _m_dado, false, false)
	_add_box(Vector3(-hw + 0.03, FLOOR2_Y + 0.48, 0.0), Vector3(0.05, 0.96, ROOM_D - 0.1), _m_dado, false, false)
	_add_box(Vector3( hw - 0.03, FLOOR2_Y + 0.48, (-3.50 + hd - 0.05) * 0.5), Vector3(0.05, 0.96, 10.95), _m_dado, false, false)
	# Floor 2 Crown Molding (full perimeter at ceiling Y=7.73m)
	_add_box(Vector3(0.0, FLOOR2_CEIL_Y - 0.07, -hd + 0.05), Vector3(ROOM_W, 0.14, 0.10), _m_wood, false, false)
	_add_box(Vector3(0.0, FLOOR2_CEIL_Y - 0.07,  hd - 0.05), Vector3(ROOM_W, 0.14, 0.10), _m_wood, false, false)
	_add_box(Vector3(-hw + 0.05, FLOOR2_CEIL_Y - 0.07, 0.0), Vector3(0.10, 0.14, ROOM_D), _m_wood, false, false)
	_add_box(Vector3( hw - 0.05, FLOOR2_CEIL_Y - 0.07, 0.0), Vector3(0.10, 0.14, ROOM_D), _m_wood, false, false)

	# Ceremonial crimson entrance carpet runner with gold trim from South Doors (Z=+7.2) to Reception (Z=-3.8)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	_add_box(Vector3(0.0, 0.009, 1.70), Vector3(2.40, 0.016, 11.00), _m_carpet, false, false)
	_add_box(Vector3(-1.14, 0.012, 1.70), Vector3(0.08, 0.014, 10.90), m_gold, false, false)
	_add_box(Vector3( 1.14, 0.012, 1.70), Vector3(0.08, 0.014, 10.90), m_gold, false, false)


# ==============================================================================
# FLOOR 1 ZONE 1: SOUTH MAIN ENTRANCE & NORTH CENTRAL RECEPTION
# ==============================================================================

func _build_floor1_reception_and_entrance() -> void:
	var hd := ROOM_D * 0.5 # 7.5
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_exit_sign := InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.36), Color(0.14, 0.96, 0.40), 2.0)

	# South Main Exit Double Door at (0.0, 0.0, +7.40)
	var door_pos := Vector3(0.0, 0.0, hd - 0.08)
	_add_box(door_pos + Vector3(0.0, 1.32, 0.0), Vector3(2.40, 2.64, 0.16), _m_wood, false, false, "ExitDoorFrame")
	_add_box(door_pos + Vector3(-0.52, 1.24, -0.05), Vector3(0.98, 2.44, 0.07), _m_wood_light, false, false)
	_add_box(door_pos + Vector3( 0.52, 1.24, -0.05), Vector3(0.98, 2.44, 0.07), _m_wood_light, false, false)
	_add_box(door_pos + Vector3(-0.10, 1.10, -0.10), Vector3(0.045, 0.24, 0.05), m_gold, false, false)
	_add_box(door_pos + Vector3( 0.10, 1.10, -0.10), Vector3(0.045, 0.24, 0.05), m_gold, false, false)
	_add_box(door_pos + Vector3(0.0, 2.86, -0.05), Vector3(0.66, 0.18, 0.06), m_exit_sign, false, false)
	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo (Quảng Trường Trường Sa)", Vector3(0.0, 1.20, 6.75), 2.9)

	# North Reception Counter at (0.0, 0.0, -4.80)
	var desk_z := -4.80
	_add_box(Vector3(0.0, 0.52, desk_z), Vector3(4.80, 1.04, 0.84), _m_wood, true, false, "ReceptionDesk")
	_add_box(Vector3(0.0, 1.06, desk_z), Vector3(5.06, 0.07, 0.98), _m_granite, false, false)
	_add_box(Vector3(0.0, 0.54, desk_z + 0.43), Vector3(4.36, 0.68, 0.03), _m_wood_light, false, false)
	_add_box(Vector3(0.0, 0.88, desk_z + 0.44), Vector3(4.46, 0.055, 0.03), m_gold, false, false)
	_add_box(Vector3(0.0, 0.16, desk_z + 0.44), Vector3(4.46, 0.055, 0.03), m_gold, false, false)
	_add_box(Vector3(-2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.12), _m_wood, true, false)
	_add_box(Vector3( 2.35, 0.52, desk_z - 0.65), Vector3(0.32, 1.04, 1.12), _m_wood, true, false)
	# Crimson Leather Guestbook, Brass Pen, Reception Bell, Mini VN Flag & Lotus Vase
	_add_box(Vector3(-0.38, 1.12, desk_z + 0.12), Vector3(0.58, 0.04, 0.40), _m_carpet, false, false)
	_add_box(Vector3(-0.38, 1.148, desk_z + 0.12), Vector3(0.52, 0.02, 0.34), _m_linen, false, false)
	_add_box(Vector3( 0.06, 1.12, desk_z + 0.16), Vector3(0.04, 0.02, 0.18), m_gold, false, false)
	_add_cyl(Vector3(0.56, 1.125, desk_z + 0.14), 0.065, 0.085, 0.06, m_gold, false, false)
	_add_cyl(Vector3(0.56, 1.165, desk_z + 0.14), 0.022, 0.022, 0.025, m_steel, false, false)
	_add_cyl(Vector3(1.52, 1.24, desk_z - 0.10), 0.014, 0.014, 0.34, m_gold, false, false)
	_add_box(Vector3(1.64, 1.35, desk_z - 0.10), Vector3(0.24, 0.15, 0.02), _m_carpet, false, false)
	_add_box(Vector3(1.64, 1.35, desk_z - 0.086), Vector3(0.06, 0.06, 0.01), m_gold, false, false)
	_build_flower_vase(Vector3(-1.76, 1.095, desk_z - 0.08))
	_build_chair(Vector3(0.0, 0.0, desk_z - 1.02), PI)

	# Ceremonial North Wall behind Reception: Ho Chi Minh Portrait + Guest House Banner + Truong Sa Art
	InteriorVisualUtils.add_framed_artwork(_room_root, Vector3(0.0, 2.08, -hd + 0.05), 0.0, Vector2(0.94, 1.18), "interiors/civilian/portrait_bac_ho.png", m_gold, 0.08)
	InteriorVisualUtils.add_framed_artwork(_room_root, Vector3(0.0, 3.24, -hd + 0.05), 0.0, Vector2(2.70, 0.64), "signs/sign_guest_house.png", m_gold, 0.06)
	InteriorVisualUtils.add_framed_artwork(_room_root, Vector3(-3.35, 2.15, -hd + 0.05), 0.0, Vector2(2.05, 1.02), "street/poster_truong_sa_1.png", _m_wood, 0.05)

	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-2.10, 0.0, 6.65), 1.02)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 2.10, 0.0, 6.65), 1.02)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-3.35, 0.0, -5.20), 0.96)

	_register_interactable("guest_register", "[E] Ký Sổ Lưu Niệm Nhà Khách Thủ Đô", Vector3(0.0, 1.12, desk_z + 0.40), 2.8)
	_register_activity_slot("reception", "sit_chair", Vector3(0.0, 0.0, desk_z - 1.02), PI, 0.48)


# ==============================================================================
# FLOOR 1 ZONE 2: WEST WING — PHÒNG TIẾP KHÁCH ĐOÀN CÔNG TÁC ĐẤT LIỀN
# X in [-10.5 .. -3.0]
# ==============================================================================

func _build_floor1_delegation_lounge() -> void:
	var hw := ROOM_W * 0.5 # 11.0
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Scenic Coastal Windows on West Exterior Wall
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(-hw + 0.02, 2.18, -1.60), PI * 0.5, 2.30, 1.48, Color(0.88, 0.80, 0.66), 0, true, true, true, _m_wood)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(-hw + 0.02, 2.18,  3.80), PI * 0.5, 2.30, 1.48, Color(0.88, 0.80, 0.66), 1, true, true, true, _m_wood)

	# Woven Diplomatic Salon Rug + Grand Mahogany Tea Table at (-6.80, 0.0, +1.80)
	var tea_pos := Vector3(-6.80, 0.0, 1.80)
	_add_box(tea_pos + Vector3(0.0, 0.009, 0.0), Vector3(5.60, 0.016, 6.20), _m_rug, false, false)
	_add_box(tea_pos + Vector3(0.0, 0.45, 0.0), Vector3(1.50, 0.07, 2.40), _m_wood, true, false, "DelegationTeaTable")
	_add_box(tea_pos + Vector3(0.0, 0.492, 0.0), Vector3(1.28, 0.016, 2.16), _m_glass_top, false, false)
	_add_box(tea_pos + Vector3(0.0, 0.16, 0.0), Vector3(1.22, 0.04, 2.08), _m_wood_light, false, false)
	for lx: float in [-0.64, 0.64]:
		for lz: float in [-1.06, 1.06]:
			_add_box(tea_pos + Vector3(lx, 0.22, lz), Vector3(0.09, 0.44, 0.09), _m_wood, false, false)

	# Crimson Lacquer Tray, Porcelain Lotus Teapot, 6 Teacups & Lotus Tea Canister
	_add_box(tea_pos + Vector3(0.0, 0.515, 0.0), Vector3(0.74, 0.03, 1.12), _m_carpet, false, false)
	_build_teapot(tea_pos + Vector3(-0.08, 0.53, -0.06))
	for cup_off: Vector3 in [
		Vector3( 0.18, 0.555, -0.34), Vector3( 0.18, 0.555, -0.10), Vector3( 0.18, 0.555,  0.14),
		Vector3(-0.18, 0.555,  0.22), Vector3( 0.04, 0.555,  0.34), Vector3(-0.20, 0.555, -0.34),
	]:
		_add_cyl(tea_pos + cup_off + Vector3(0.0, -0.02, 0.0), 0.048, 0.042, 0.012, _m_porcelain, false, false)
		_add_cyl(tea_pos + cup_off, 0.036, 0.028, 0.055, _m_porcelain, false, false)
	_add_cyl(tea_pos + Vector3(-0.18, 0.59, -0.44), 0.045, 0.045, 0.12, m_gold, false, false)

	# 2 Sofas (West & East) + 2 Armchairs (North & South) = 6 Diplomatic Seats!
	# Sofa backrest is at local -Z; seat faces local +Z!
	# West Sofa at (-8.55, 0, +1.80) facing East (+X -> rot_y = +PI*0.5): NPCs face +X -> slot yaw = -PI*0.5!
	_build_sofa(Vector3(-8.55, 0.0, 1.80),  PI * 0.5, 2.55)
	# East Sofa at (-5.05, 0, +1.80) facing West (-X -> rot_y = -PI*0.5): NPCs face -X -> slot yaw = +PI*0.5!
	_build_sofa(Vector3(-5.05, 0.0, 1.80), -PI * 0.5, 2.55)
	# North Armchair at (-6.80, 0, -0.35) facing South (+Z -> rot_y = 0.0): NPC faces +Z -> slot yaw = PI!
	_build_sofa(Vector3(-6.80, 0.0, -0.35), 0.0, 0.94)
	# South Armchair at (-6.80, 0, +3.95) facing North (-Z -> rot_y = PI): NPC faces -Z -> slot yaw = 0.0!
	_build_sofa(Vector3(-6.80, 0.0,  3.95), PI,  0.94)

	# Ceremonial Delegation Reception Lectern & Vietnam National Flag at North end of West Lounge (-6.80, 0.0, -2.55)
	var lect := Vector3(-6.80, 0.0, -2.55)
	_add_box(lect + Vector3(0.0, 0.52, 0.0), Vector3(1.70, 1.04, 0.62), _m_wood, true, false, "DelegationReceptionPodium")
	_add_box(lect + Vector3(0.0, 1.06, 0.0), Vector3(1.82, 0.06, 0.72), _m_granite, false, false)
	_add_box(lect + Vector3(0.0, 0.58, 0.32), Vector3(1.36, 0.56, 0.025), _m_carpet, false, false)
	_add_box(lect + Vector3(0.0, 0.88, 0.33), Vector3(1.42, 0.04, 0.025), m_gold, false, false)
	_build_flower_vase(lect + Vector3(-0.56, 1.09, 0.0))
	_add_box(lect + Vector3(0.24, 1.11, 0.04), Vector3(0.46, 0.035, 0.32), _m_carpet, false, false)
	# Flagpole with National Flag beside reception podium
	_add_cyl(Vector3(-9.65, 0.09, -4.60), 0.22, 0.26, 0.18, _m_wood, false, false, 12)
	_add_cyl(Vector3(-9.65, 1.78, -4.60), 0.032, 0.040, 3.24, m_gold, false, false, 10)
	InteriorVisualUtils.add_framed_artwork(_room_root, Vector3(-8.45, 2.40, -7.42), 0.0, Vector2(1.48, 0.96), "vn_flag.png", m_gold, 0.06)
	InteriorVisualUtils.add_framed_artwork(_room_root, Vector3(-6.80, 2.35,  7.42), PI, Vector2(2.80, 1.40), "interiors/military/art_truong_sa_sunrise.png", m_gold, 0.08)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-10.10, 0.0, 6.50), 1.05)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-10.10, 0.0, -6.50), 1.05)

	_register_interactable("brew_tea", "[E] Pha Trà Sen Tây Hồ tiếp đoàn (+30 Thể lực)", tea_pos + Vector3(0.0, 0.80, 0.0), 2.9)
	_register_interactable("delegation_reception", "[E] Đón Tiếp & Trò Chuyện Đoàn Công Tác Đất Liền", lect + Vector3(0.0, 1.15, 0.45), 3.1)

	# Additional South-West Reading Tea Nook (2 armchairs + round mahogany coffee table -> lounge_3 & lounge_4!)
	_build_sofa(Vector3(-8.20, 0.0, 5.85),  PI * 0.5, 0.94)
	_build_sofa(Vector3(-5.40, 0.0, 5.85), -PI * 0.5, 0.94)
	_add_cyl(Vector3(-6.80, 0.24, 5.85), 0.07, 0.16, 0.48, _m_wood, true, false, 10)
	_add_cyl(Vector3(-6.80, 0.50, 5.85), 0.44, 0.44, 0.05, _m_wood, true, false, 14)
	_add_cyl(Vector3(-6.96, 0.56, 5.80), 0.036, 0.028, 0.055, _m_porcelain, false, false, 8)
	_add_cyl(Vector3(-6.64, 0.56, 5.90), 0.036, 0.028, 0.055, _m_porcelain, false, false, 8)

	_register_activity_slot("delegation_1", "sit_talk", Vector3(-8.45, 0.0, 1.15), -PI * 0.5, 0.48)
	_register_activity_slot("delegation_2", "sit_talk", Vector3(-8.45, 0.0, 2.45), -PI * 0.5, 0.48)
	_register_activity_slot("delegation_3", "sit_talk", Vector3(-5.15, 0.0, 1.15),  PI * 0.5, 0.48)
	_register_activity_slot("delegation_4", "sit_talk", Vector3(-5.15, 0.0, 2.45),  PI * 0.5, 0.48)
	_register_activity_slot("lounge_1", "drink_tea", Vector3(-6.80, 0.0, -0.28), PI, 0.48)
	_register_activity_slot("lounge_2", "drink_tea", Vector3(-6.80, 0.0,  3.88), 0.0, 0.48)
	_register_activity_slot("lounge_3", "drink_tea", Vector3(-8.10, 0.0,  5.85), -PI * 0.5, 0.48)
	_register_activity_slot("lounge_4", "drink_tea", Vector3(-5.50, 0.0,  5.85),  PI * 0.5, 0.48)


# ==============================================================================
# FLOOR 1 ZONE 3: EAST WING — PHÒNG ĂN SĨ QUAN & ĐOÀN KHÁCH
# X in [+3.0 .. +10.5]
# ==============================================================================

func _build_floor1_officers_dining() -> void:
	var hw := ROOM_W * 0.5 # 11.0
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_inox := WorldBuilderUtils.get_mat("stainless")

	# Scenic Coastal Windows on East Wall
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(hw - 0.02, 2.18, -0.20), -PI * 0.5, 2.20, 1.48, Color(0.86, 0.82, 0.72), 1, true, true, true, _m_wood)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(hw - 0.02, 2.18,  4.40), -PI * 0.5, 2.20, 1.48, Color(0.86, 0.82, 0.72), 2, true, true, true, _m_wood)

	# 3 Long Officers & Delegation Dining Tables + 10 Dining Chairs (`dining_1..10`, seat_height = 0.48, >=1.12m chair spacing!)
	var tbl_zs: Array[float] = [-0.80, 2.05, 4.90]
	var next_dining_idx: int = 1
	for ti: int in range(tbl_zs.size()):
		var tz: float = tbl_zs[ti]
		var tx := 6.35
		var is_quad_tbl := (ti < 2)
		var tw := 2.46 if is_quad_tbl else 1.90
		var leg_x := 1.08 if is_quad_tbl else 0.82
		_add_box(Vector3(tx, 0.75, tz), Vector3(tw, 0.07, 0.94), _m_wood, true, false, "DiningTable_%d" % (ti + 1))
		_add_box(Vector3(tx, 0.790, tz), Vector3(tw - 0.14, 0.012, 0.32), _m_carpet, false, false)
		for lx: float in [-leg_x, leg_x]:
			for lz: float in [-0.38, 0.38]:
				_add_box(Vector3(tx + lx, 0.37, tz + lz), Vector3(0.08, 0.74, 0.08), _m_wood, false, false)
		# Porcelain plates, bowls & stainless water pitcher aligned cleanly with chairs
		var seat_offsets: Array[float] = []
		if is_quad_tbl:
			seat_offsets = [-0.56, 0.56]
		else:
			seat_offsets = [0.0]
		for sx_off: float in seat_offsets:
			_add_cyl(Vector3(tx + sx_off, 0.80, tz - 0.24), 0.11, 0.09, 0.022, _m_porcelain, false, false)
			_add_cyl(Vector3(tx + sx_off, 0.80, tz + 0.24), 0.11, 0.09, 0.022, _m_porcelain, false, false)
		_add_cyl(Vector3(tx, 0.88, tz), 0.065, 0.080, 0.18, m_inox, false, false, 10)
		_add_cyl(Vector3(tx - 0.16, 0.83, tz), 0.032, 0.028, 0.075, _m_porcelain, false, false, 8)
		_add_cyl(Vector3(tx + 0.16, 0.83, tz), 0.032, 0.028, 0.075, _m_porcelain, false, false, 8)

		# North & South dining chairs facing across table (1.12m spacing between adjacent seats -> 0 shoulder clip!)
		for sx_off: float in seat_offsets:
			var n_pos := Vector3(tx + sx_off, 0.0, tz - 0.86)
			var s_pos := Vector3(tx + sx_off, 0.0, tz + 0.86)
			_build_chair(n_pos, PI)
			_build_chair(s_pos, 0.0)
			_register_activity_slot("dining_%d" % next_dining_idx, "eat_meal", n_pos, PI, 0.48)
			next_dining_idx += 1
			_register_activity_slot("dining_%d" % next_dining_idx, "eat_meal", s_pos, 0.0, 0.48)
			next_dining_idx += 1

	# East Wall Serving Sideboard Counter + Hot Tea Urn + Framed Artwork
	_add_box(Vector3(10.35, 0.46, 2.10), Vector3(0.76, 0.92, 3.60), _m_wood, true, false, "DiningBuffetSideboard")
	_add_box(Vector3(10.35, 0.94, 2.10), Vector3(0.82, 0.05, 3.68), _m_granite, false, false)
	_add_cyl(Vector3(10.30, 1.16, 1.20), 0.15, 0.16, 0.38, m_inox, false, false, 12)
	_add_box(Vector3(10.30, 1.01, 2.40), Vector3(0.46, 0.10, 0.72), m_inox, false, false)
	InteriorVisualUtils.add_framed_artwork(_room_root, Vector3(6.60, 2.35, 7.42), PI, Vector2(2.60, 1.30), "street/poster_truong_sa_2.png", m_gold, 0.06)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(10.05, 0.0, 6.55), 0.96)


# ==============================================================================
# FLOOR 1 -> FLOOR 2 SEAMLESS U-STAIRCASE (Y = 0.0 -> 2.10 -> 4.20m @ 23.6 deg!)
# NE Corner: X in [+4.50 .. +11.00], Z in [-7.50 .. -3.50]
# ==============================================================================

func _build_seamless_staircase() -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var f_w := 1.60
	var f_run := 4.80 # X=4.50 -> 9.30; rise 2.10m -> atan(2.10/4.80) = 23.63 deg <= 24 deg!
	var f_rise := LANDING_Y
	var steps: int = 12
	var dx := f_run / float(steps)
	var dy := f_rise / float(steps)

	# Flight 1 (South run going East +X: X=4.50 -> 9.30, Y=0.0 -> 2.10, Z in [-5.10 .. -3.50], center Z=-4.30)
	var f1_z := -4.30
	for si: int in range(steps):
		var sx := 4.50 + (float(si) + 0.5) * dx
		var top_y := float(si + 1) * dy
		_add_box(Vector3(sx, top_y * 0.5, f1_z), Vector3(dx + 0.02, top_y, f_w), _m_granite, false, false)
		_add_box(Vector3(sx, top_y + 0.008, f1_z), Vector3(dx + 0.01, 0.015, f_w - 0.34), _m_carpet, false, false)
	WorldBuilderUtils.add_collider_ramp(_room_root, Vector3(4.45, 0.0, f1_z), Vector3(9.35, LANDING_Y, f1_z), f_w, 0.22)

	# East Half-Landing at Y = +2.10m (X in [+9.30 .. +11.00], Z in [-7.50 .. -3.50], 1.70m x 4.00m)
	_add_box(Vector3(10.15, LANDING_Y - 0.12, -5.50), Vector3(1.74, 0.24, 4.00), _m_granite, true, false, "GH_StairLanding")
	_add_box(Vector3(10.15, LANDING_Y + 0.008, -5.50), Vector3(1.26, 0.014, 3.20), _m_carpet, false, false)
	# Solid architectural under-landing support pier, twin mahogany-granite columns & header beam down to Floor 1 (Z <= -3.50, zero dining aisle obstruction!)
	var under_h := LANDING_Y - 0.24 # 1.86m clear underside
	_add_box(Vector3(9.46, under_h * 0.5, -5.50), Vector3(0.24, under_h, 3.84), _m_dado, true, false, "GH_StairLandingSupportWall")
	_add_box(Vector3(10.18, under_h - 0.08, -3.58), Vector3(1.62, 0.16, 0.18), _m_wood, false, false)
	for col_z: float in [-3.62, -7.34]:
		_add_box(Vector3(9.42, 0.08, col_z), Vector3(0.34, 0.16, 0.34), _m_granite, false, false)
		_add_box(Vector3(9.42, under_h * 0.5, col_z), Vector3(0.26, under_h, 0.26), _m_wood, false, false)
	# Framed landing artwork lowered cleanly to Y = 3.18m (sits wholly beneath F1 ceiling level 3.96m!)
	InteriorVisualUtils.add_framed_artwork(_room_root, Vector3(10.94, 3.18, -5.50), -PI * 0.5, Vector2(2.20, 1.15), "street/poster_truong_sa_1.png", m_gold, 0.06)

	# Flight 2 (North run going West -X: X=9.30 -> 4.50, Y=2.10 -> 4.20, Z in [-7.30 .. -5.70], center Z=-6.50)
	var f2_z := -6.50
	for si: int in range(steps):
		var sx := 9.30 - (float(si) + 0.5) * dx
		var top_y := LANDING_Y + float(si + 1) * dy
		_add_box(Vector3(sx, top_y - 0.11, f2_z), Vector3(dx + 0.03, 0.22, f_w), _m_granite, false, false)
		_add_box(Vector3(sx, top_y + 0.008, f2_z), Vector3(dx + 0.01, 0.015, f_w - 0.34), _m_carpet, false, false)
	WorldBuilderUtils.add_collider_ramp(_room_root, Vector3(9.35, LANDING_Y, f2_z), Vector3(4.45, FLOOR2_Y, f2_z), f_w, 0.22)

	# Center Wooden Divider Spine between Flight 1 & Flight 2 (Z = -5.40, solid collider!)
	_add_box(Vector3(6.90, 2.60, -5.40), Vector3(4.80, 5.20, 0.34), _m_wood, true, false, "GH_StairCenterSpine")
	_add_box(Vector3(6.90, 5.24, -5.40), Vector3(4.88, 0.06, 0.40), m_gold, false, false)

	# Angled Wooden Handrails & Brass Balusters
	var ang := atan2(f_rise, f_run)
	var slen := sqrt(f_run * f_run + f_rise * f_rise)
	var r1 := _add_box(Vector3(6.90, f_rise * 0.5 + 0.92, -3.56), Vector3(slen + 0.14, 0.07, 0.08), _m_wood, false, false)
	r1.rotation.z = ang
	var r2 := _add_box(Vector3(6.90, LANDING_Y + f_rise * 0.5 + 0.92, -7.24), Vector3(slen + 0.14, 0.07, 0.08), _m_wood, false, false)
	r2.rotation.z = -ang
	for bi: int in range(7):
		var u := float(bi) / 6.0
		_add_cyl(Vector3(lerpf(4.60, 9.20, u), lerpf(0.0, LANDING_Y, u) + 0.46, -3.56), 0.02, 0.024, 0.88, m_gold, false, false, 6)
		_add_cyl(Vector3(lerpf(9.20, 4.60, u), lerpf(LANDING_Y, FLOOR2_Y, u) + 0.46, -7.24), 0.02, 0.024, 0.88, m_gold, false, false, 6)

	# Floor 2 Safety Guardrail along open West edge of Stairwell Cutout (X = +4.50, Z in [-5.60..-3.50]; Flight 2 exit Z[-7.3..-5.7] 100% open; South edge Z=-3.50 is sealed by P.204 full wall!)
	_add_box(Vector3(4.50, FLOOR2_Y + 0.51, -4.55), Vector3(0.14, 1.02, 2.10), _m_wood, true, false, "GH_F2GuardWest")
	_add_box(Vector3(4.50, FLOOR2_Y + 1.04, -4.55), Vector3(0.18, 0.06, 2.18), m_gold, false, false)


# ==============================================================================
# FLOOR 2: 4 OFFICER & AIRCREW QUARTERS (8 BEDS + 4 DESKS) & VIP SUITE
# Y = +4.20m, Ceiling = +7.80m
# ==============================================================================

func _build_floor2_quarters_and_vip() -> void:
	var fy := FLOOR2_Y
	var fh := FLOOR2_CEIL_Y - FLOOR2_Y # 3.60m
	var wcy := fy + fh * 0.5 # 6.00m
	var hw := ROOM_W * 0.5 # 11.0
	var hd := ROOM_D * 0.5 # 7.5
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Central Corridor Carpet Runner (X in [-2.2 .. +2.2], Z in [-6.8 .. +6.8]) + Stairwell Landing Runner
	_add_box(Vector3(0.0, fy + 0.009, 0.0), Vector3(1.90, 0.014, 13.60), _m_carpet, false, false)
	_add_box(Vector3(2.70, fy + 0.009, -6.50), Vector3(3.50, 0.014, 1.60), _m_carpet, false, false)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(0.0, fy + 2.00, hd - 0.02), PI, 2.20, 1.45, Color(0.86, 0.82, 0.72), 0, false, true, true, _m_wood)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(-1.55, fy, 6.65), 0.90)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3( 1.55, fy, 6.65), 0.90)

	# --- WEST CORRIDOR PARTITION WALL (X = -2.20) & ROOM DIVIDERS (Z = -2.50, Z = +2.50) ---
	_add_box(Vector3(-6.60, wcy, -2.50), Vector3(8.80, fh, 0.18), _m_wall, true, false)
	_add_box(Vector3(-6.60, wcy,  2.50), Vector3(8.80, fh, 0.18), _m_wall, true, false)
	_build_f2_partition_wall_x(-2.20, -7.50, -2.50, -5.80, -4.20, 1.0, "P.201 · NGHỈ TỔ BAY 1", m_gold)
	_build_f2_partition_wall_x(-2.20, -2.50,  2.50, -0.80,  0.80, 1.0, "P.202 · NGHỈ SĨ QUAN 2", m_gold)
	_build_f2_partition_wall_x(-2.20,  2.50,  7.50,  4.20,  5.80, 1.0, "P.203 · NGHỈ TỔ BAY 3", m_gold)

	# --- EAST CORRIDOR PARTITION WALL (X = +2.20) & ROOM DIVIDER (Z = +1.80) ---
	_add_box(Vector3(6.60, wcy, -3.50), Vector3(8.80, fh, 0.18), _m_wall, true, false)
	_add_box(Vector3(6.60, wcy,  1.80), Vector3(8.80, fh, 0.18), _m_wall, true, false)
	_build_f2_partition_wall_x(2.20, -3.50, 1.80, -1.65, -0.05, -1.0, "P.204 · NGHỈ SĨ QUAN 4", m_gold)
	_build_f2_partition_wall_x(2.20,  1.80, 7.50,  3.75,  5.55, -1.0, "PHÒNG VIP · NGHỈ THỦ TRƯỞNG", m_gold)

	# --- 4 OFFICER & AIRCREW QUARTERS: 12 Single Beds (`officer_bed_1..12`, 3 per room, >=1.72m walkways!) + 4 Desks (`officer_desk_1..4`) ---
	# Rooms 1..3 (West Side: 2 beds against West wall X=-9.35 + 1 bed along opposite partition X=-5.55; all pillow West -> bed yaw = +PI/2, NPC slot yaw = -PI/2!)
	var west_rooms: Array[Array] = [
		[-6.38, -3.62, -5.00, 1], # P.201 (beds 1, 2, 3; desk 1)
		[-1.38,  1.38,  0.00, 2], # P.202 (beds 4, 5, 6; desk 2)
		[ 3.62,  6.38,  5.00, 3], # P.203 (beds 7, 8, 9; desk 3)
	]
	for r_idx: int in range(west_rooms.size()):
		var cfg: Array = west_rooms[r_idx]
		var z_a: float = float(cfg[0])
		var z_b: float = float(cfg[1])
		var z_mid: float = float(cfg[2])
		var room_num: int = int(cfg[3])
		var bed_idx_a: int = r_idx * 3 + 1
		var bed_idx_b: int = r_idx * 3 + 2
		var bed_idx_c: int = r_idx * 3 + 3

		_build_single_officer_bed(Vector3(-9.35, fy, z_a), PI * 0.5)
		_build_single_officer_bed(Vector3(-9.35, fy, z_b), PI * 0.5)
		# Nightstand between West twin beds
		_build_nightstand(Vector3(-10.30, fy, z_mid), 1.0)

		# 3rd Single Bed along South partition (P.201/P.202) or North partition (P.203), leaving 2.14m central corridor & 1.72m West aisle!
		var is_south_desk := (room_num == 3)
		var bed_c_z := (z_mid - 1.72) if is_south_desk else (z_mid + 1.72)
		_build_single_officer_bed(Vector3(-5.55, fy, bed_c_z), PI * 0.5)

		# Reading / writing desk & chair against opposite partition (clear of open doorway X=-2.2!)
		var desk_z := (z_mid + 1.98) if is_south_desk else (z_mid - 1.98)
		var desk_yaw := PI if is_south_desk else 0.0
		var chair_z := desk_z + (-0.78 if is_south_desk else 0.78)
		var chair_yaw := PI if is_south_desk else 0.0
		_build_reading_desk(Vector3(-5.55, fy, desk_z), desk_yaw)
		_build_chair(Vector3(-5.55, fy, chair_z), chair_yaw)

		# Personal wooden wardrobe neatly flanking desk along same partition wall
		var ward_z := (z_mid + 2.04) if is_south_desk else (z_mid - 2.04)
		_build_personal_wardrobe(Vector3(-3.45, fy, ward_z), PI if is_south_desk else 0.0)
		# Scenic Coastal Window on West wall (100% unobstructed!)
		InteriorVisualUtils.add_scenic_window(_room_root, Vector3(-hw + 0.02, fy + 2.00, z_mid), PI * 0.5, 2.00, 1.40, Color(0.86, 0.82, 0.74), r_idx % 3, false, true, true, _m_wood)

		# Register bed slots at exact mattress height (Y = fy + 0.54) with activity = "sleep_lie"
		# Note: seat_height = 0.0 matches existing island_npc.gd contract so sleep_lie is NEVER converted to sit_talk; mattress_height = 0.54 stored alongside!
		_register_bed_slot("officer_bed_%d" % bed_idx_a, Vector3(-9.35, fy + 0.54, z_a), -PI * 0.5, 0.54)
		_register_bed_slot("officer_bed_%d" % bed_idx_b, Vector3(-9.35, fy + 0.54, z_b), -PI * 0.5, 0.54)
		_register_bed_slot("officer_bed_%d" % bed_idx_c, Vector3(-5.55, fy + 0.54, bed_c_z), -PI * 0.5, 0.54)
		_register_activity_slot("officer_desk_%d" % room_num, "read_book_2hand", Vector3(-5.55, fy, chair_z), chair_yaw, 0.48)

	# Room 4 (East-Mid P.204: X[+2.2..+11.0], Z[-3.5..+1.8], 3 beds `officer_bed_10..12`, pillow East -> bed yaw = -PI/2, NPC slot yaw = +PI/2!)
	_build_single_officer_bed(Vector3(9.35, fy, -2.23), -PI * 0.5)
	_build_single_officer_bed(Vector3(9.35, fy,  0.53), -PI * 0.5)
	_build_single_officer_bed(Vector3(5.55, fy,  1.02), -PI * 0.5)
	_build_nightstand(Vector3(10.30, fy, -0.85), -1.0)
	_build_reading_desk(Vector3(5.55, fy, -2.92), 0.0)
	_build_chair(Vector3(5.55, fy, -2.14), 0.0)
	_build_personal_wardrobe(Vector3(3.45, fy, -2.98), 0.0)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(hw - 0.02, fy + 2.00, -0.85), -PI * 0.5, 2.00, 1.40, Color(0.86, 0.82, 0.74), 1, false, true, true, _m_wood)
	_register_bed_slot("officer_bed_10", Vector3(9.35, fy + 0.54, -2.23), PI * 0.5, 0.54)
	_register_bed_slot("officer_bed_11", Vector3(9.35, fy + 0.54,  0.53), PI * 0.5, 0.54)
	_register_bed_slot("officer_bed_12", Vector3(5.55, fy + 0.54,  1.02), PI * 0.5, 0.54)
	_register_activity_slot("officer_desk_4", "read_book_2hand", Vector3(5.55, fy, -2.14), 0.0, 0.48)

	# --- VIP DELEGATION & COMMANDER SPARE SUITE (SE Floor 2: X[+2.2..+11.0], Z[+1.8..+7.5]) ---
	_add_box(Vector3(6.60, fy + 0.009, 4.65), Vector3(7.60, 0.014, 4.80), _m_rug, false, false)
	# Large Double VIP Bed against East wall (head East -> bed yaw = -PI/2, slot yaw = +PI/2)
	_build_vip_double_bed(Vector3(9.05, fy, 4.75), -PI * 0.5)
	_build_nightstand(Vector3(10.25, fy, 3.30), -1.0)
	_build_nightstand(Vector3(10.25, fy, 6.20), -1.0)
	_register_bed_slot("vip_bed_1", Vector3(9.05, fy + 0.56, 4.75), PI * 0.5, 0.56)
	_register_interactable("sleep_bed", "[E] Nghỉ Ngơi Tại Phòng VIP (Chọn giờ ngủ)", Vector3(7.45, fy + 0.85, 4.75), 3.0)

	# Tall Mahogany 4-Outfit Wardrobe with Full-Length Mirror along North wall of VIP Suite
	var ward_pos := Vector3(5.40, fy, 2.38)
	_add_box(ward_pos + Vector3(0.0, 1.12, 0.0), Vector3(1.92, 2.24, 0.76), _m_wood, true, false, "VIPWardrobe")
	_add_box(ward_pos + Vector3(0.0, 2.27, 0.02), Vector3(2.02, 0.08, 0.84), _m_wood_light, false, false)
	_add_box(ward_pos + Vector3(-0.46, 1.18, 0.39), Vector3(0.78, 1.82, 0.04), _m_wood_light, false, false)
	_add_box(ward_pos + Vector3( 0.46, 1.18, 0.39), Vector3(0.78, 1.82, 0.04), _m_mirror, false, false)
	_add_box(ward_pos + Vector3(-0.08, 1.12, 0.41), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_add_box(ward_pos + Vector3( 0.08, 1.12, 0.41), Vector3(0.04, 0.24, 0.04), m_gold, false, false)
	_register_interactable("wardrobe_4_outfits", "[E] Mở Tủ Quân Phục (4 Bộ Trang Phục Thủ Trưởng)", ward_pos + Vector3(0.0, 1.10, 0.65), 2.8)

	# VIP Reading Armchair & Side Table beside Scenic Coastal Window overlooking South Ocean!
	_build_sofa(Vector3(4.90, fy, 6.15), 0.25, 0.96)
	_add_cyl(Vector3(6.05, fy + 0.28, 6.35), 0.32, 0.32, 0.56, _m_wood, true, false, 12)
	_add_cyl(Vector3(6.05, fy + 0.68, 6.35), 0.045, 0.065, 0.22, m_gold, false, false, 10)
	_add_cyl(Vector3(6.05, fy + 0.86, 6.35), 0.12, 0.17, 0.18, _m_lamp_warm, false, false, 10)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(5.60, fy + 2.00, hd - 0.02), PI, 2.40, 1.48, Color(0.86, 0.80, 0.66), 0, true, true, true, _m_wood)
	InteriorVisualUtils.add_scenic_window(_room_root, Vector3(hw - 0.02, fy + 2.00, 4.75), -PI * 0.5, 2.20, 1.48, Color(0.86, 0.80, 0.66), 2, false, true, true, _m_wood)
	InteriorVisualUtils.add_potted_plant(_room_root, Vector3(3.10, fy, 6.65), 0.94)


# ==============================================================================
# MODULAR FURNITURE & WALL HELPERS (ZERO SHADOWS ON SMALL DECOR!)
# ==============================================================================

func _build_f2_partition_wall_x(
	wall_x: float,
	z_min: float,
	z_max: float,
	door_z_min: float,
	door_z_max: float,
	corridor_dir_x: float,
	plaque_text: String,
	m_gold: Material
) -> void:
	var fy := FLOOR2_Y
	var fh := FLOOR2_CEIL_Y - FLOOR2_Y
	var wcy := fy + fh * 0.5
	var pt := 0.18
	var dh := 2.52
	var n_len := door_z_min - z_min
	if n_len > 0.05:
		_add_box(Vector3(wall_x, wcy, (z_min + door_z_min) * 0.5), Vector3(pt, fh, n_len), _m_wall, true, false)
	var s_len := z_max - door_z_max
	if s_len > 0.05:
		_add_box(Vector3(wall_x, wcy, (door_z_max + z_max) * 0.5), Vector3(pt, fh, s_len), _m_wall, true, false)
	var dw := door_z_max - door_z_min
	var dzc := (door_z_min + door_z_max) * 0.5
	var top_h := fh - dh
	_add_box(Vector3(wall_x, fy + dh + top_h * 0.5, dzc), Vector3(pt, top_h, dw), _m_wall, true, false)
	# Wooden doorway casing
	_add_box(Vector3(wall_x, fy + dh * 0.5, door_z_min + 0.04), Vector3(pt + 0.07, dh, 0.08), _m_wood, false, false)
	_add_box(Vector3(wall_x, fy + dh * 0.5, door_z_max - 0.04), Vector3(pt + 0.07, dh, 0.08), _m_wood, false, false)
	_add_box(Vector3(wall_x, fy + dh + 0.05, dzc), Vector3(pt + 0.09, 0.10, dw + 0.14), _m_wood, false, false)
	# Enlarged High-Legibility Crimson-Gold Room Nameplate facing Central Corridor
	var px := wall_x + corridor_dir_x * (pt * 0.5 + 0.03)
	_add_box(Vector3(px, fy + dh + 0.38, dzc), Vector3(0.035, 0.36, 2.46), _m_carpet, false, false)
	_add_box(Vector3(px - corridor_dir_x * 0.012, fy + dh + 0.38, dzc), Vector3(0.025, 0.42, 2.54), m_gold, false, false)
	var lbl := Label3D.new()
	lbl.position = Vector3(px + corridor_dir_x * 0.036, fy + dh + 0.38, dzc)
	lbl.rotation.y = (PI * 0.5) if corridor_dir_x > 0.0 else (-PI * 0.5)
	lbl.text = plaque_text
	lbl.font_size = 34
	lbl.pixel_size = 0.0036
	lbl.outline_size = 5
	lbl.modulate = Color(1.0, 0.90, 0.34)
	lbl.outline_modulate = Color(0.24, 0.04, 0.04)
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.set_meta("no_batch", true)
	_room_root.add_child(lbl)


func _build_sofa(pos: Vector3, yaw: float, length: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.32, 0.0), Vector3(length, 0.14, 0.78), _m_wood, true, false)
	for lx: float in [-length * 0.45, length * 0.45]:
		for lz: float in [-0.34, 0.34]:
			InteriorVisualUtils.add_box(n, Vector3(lx, 0.14, lz), Vector3(0.08, 0.28, 0.08), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.44, 0.04), Vector3(length - 0.18, 0.12, 0.64), _m_cushion, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.70, -0.25), Vector3(length - 0.22, 0.38, 0.14), _m_cushion, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.93, -0.34), Vector3(length, 0.10, 0.10), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.64, -0.34), Vector3(length - 0.12, 0.48, 0.07), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3(-length * 0.5 + 0.06, 0.56, 0.0), Vector3(0.12, 0.34, 0.78), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3( length * 0.5 - 0.06, 0.56, 0.0), Vector3(0.12, 0.34, 0.78), _m_wood, false, false)
	if length >= 1.6:
		for px: float in [-length * 0.36, length * 0.36]:
			var pil := InteriorVisualUtils.add_box(n, Vector3(px, 0.61, -0.06), Vector3(0.32, 0.26, 0.12), _m_pillow_accent, false, false)
			pil.rotation.y = 0.22 if px < 0.0 else -0.22
	else:
		InteriorVisualUtils.add_box(n, Vector3(0.0, 0.60, -0.10), Vector3(0.30, 0.24, 0.11), _m_pillow_accent, false, false)


func _build_chair(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.45, 0.0), Vector3(0.46, 0.06, 0.46), _m_cushion, false, false)
	InteriorVisualUtils.add_box(n, Vector3(-0.19, 0.75, 0.20), Vector3(0.05, 0.58, 0.05), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3( 0.19, 0.75, 0.20), Vector3(0.05, 0.58, 0.05), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3( 0.00, 1.00, 0.20), Vector3(0.44, 0.08, 0.05), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3( 0.00, 0.73, 0.20), Vector3(0.18, 0.42, 0.03), _m_wood, false, false)
	for lx: float in [-0.19, 0.19]:
		for lz: float in [-0.19, 0.19]:
			InteriorVisualUtils.add_box(n, Vector3(lx, 0.22, lz), Vector3(0.05, 0.44, 0.05), _m_wood, false, false)


func _build_single_officer_bed(pos: Vector3, yaw: float) -> void:
	# Neat single military-guest bed (1.10m x 2.08m, mattress top strictly at +0.54m, square folded olive blanket & crisp pillow!)
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	var bw := 1.10
	var bl := 2.08
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.24, 0.0), Vector3(bw, 0.20, bl), _m_wood, true, false)
	for lx: float in [-bw * 0.44, bw * 0.44]:
		for lz: float in [-bl * 0.44, bl * 0.44]:
			InteriorVisualUtils.add_box(n, Vector3(lx, 0.08, lz), Vector3(0.08, 0.16, 0.08), _m_wood, false, false)
	# Crisp white mattress (top at Y = 0.44 + 0.10 = 0.54m!)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.44, 0.0), Vector3(bw - 0.08, 0.20, bl - 0.08), _m_linen, false, false)
	# Headboard (-Z) & footboard (+Z)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.68, -bl * 0.5 + 0.045), Vector3(bw + 0.04, 0.88, 0.09), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.36,  bl * 0.5 - 0.04), Vector3(bw + 0.02, 0.42, 0.08), _m_wood, false, false)
	# Plump white pillow at head (-Z) & ultra-slim flat olive foot-runner throw (0.022m <= 0.04m -> 0mm shin/boot clip in sleep_lie!)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.59, -bl * 0.34), Vector3(0.64, 0.11, 0.34), _m_linen, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.551, bl * 0.34), Vector3(bw - 0.06, 0.022, 0.44), _m_blanket_olive, false, false)


func _build_vip_double_bed(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	var bw := 1.85
	var bl := 2.18
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.25, 0.0), Vector3(bw, 0.22, bl), _m_wood, true, false)
	for lx: float in [-bw * 0.45, bw * 0.45]:
		for lz: float in [-bl * 0.45, bl * 0.45]:
			InteriorVisualUtils.add_box(n, Vector3(lx, 0.08, lz), Vector3(0.09, 0.16, 0.09), _m_wood, false, false)
	# Plush VIP mattress (top at Y = 0.56m!) + ultra-slim flat navy foot throw (0.022m <= 0.04m -> 0mm leg/boot clip!)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.45, 0.0), Vector3(bw - 0.08, 0.22, bl - 0.08), _m_linen, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.571, bl * 0.32), Vector3(bw - 0.05, 0.022, 0.52), _m_runner_navy, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.574, bl * 0.18), Vector3(bw - 0.04, 0.018, 0.12), _m_pillow_accent, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.74, -bl * 0.5 + 0.05), Vector3(bw + 0.06, 0.98, 0.10), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.36,  bl * 0.5 - 0.04), Vector3(bw + 0.02, 0.44, 0.08), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3(-bw * 0.24, 0.62, -bl * 0.34), Vector3(0.56, 0.12, 0.36), _m_linen, false, false)
	InteriorVisualUtils.add_box(n, Vector3( bw * 0.24, 0.62, -bl * 0.34), Vector3(0.56, 0.12, 0.36), _m_linen, false, false)


func _build_nightstand(pos: Vector3, front_dir_x: float) -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")
	_add_box(pos + Vector3(0.0, 0.27, 0.0), Vector3(0.48, 0.54, 0.48), _m_wood, true, false)
	_add_box(pos + Vector3(front_dir_x * 0.245, 0.34, 0.0), Vector3(0.02, 0.15, 0.36), _m_wood_light, false, false)
	_add_box(pos + Vector3(front_dir_x * 0.26, 0.34, 0.0), Vector3(0.02, 0.03, 0.08), m_gold, false, false)
	_add_cyl(pos + Vector3(0.0, 0.63, 0.0), 0.045, 0.065, 0.18, m_gold, false, false)
	_add_cyl(pos + Vector3(0.0, 0.78, 0.0), 0.10, 0.14, 0.16, _m_lamp_warm, false, false)


func _build_reading_desk(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	InteriorVisualUtils.add_box(n, Vector3(0.0, 0.74, 0.0), Vector3(1.34, 0.06, 0.68), _m_wood, true, false)
	InteriorVisualUtils.add_box(n, Vector3(-0.46, 0.36, 0.0), Vector3(0.36, 0.72, 0.60), _m_wood, true, false)
	InteriorVisualUtils.add_box(n, Vector3( 0.56, 0.36, -0.26), Vector3(0.06, 0.72, 0.06), _m_wood, false, false)
	InteriorVisualUtils.add_box(n, Vector3( 0.56, 0.36,  0.26), Vector3(0.06, 0.72, 0.06), _m_wood, false, false)
	# Desk lamp + open notebook + hardcover military manual
	InteriorVisualUtils.add_cyl(n, Vector3(-0.48, 0.85, -0.18), 0.04, 0.055, 0.16, m_gold, false, false, 8)
	InteriorVisualUtils.add_cyl(n, Vector3(-0.48, 0.98, -0.18), 0.09, 0.12, 0.13, _m_lamp_warm, false, false, 8)
	InteriorVisualUtils.add_box(n, Vector3(0.08, 0.78, 0.04), Vector3(0.34, 0.02, 0.24), _m_linen, false, false)
	InteriorVisualUtils.add_box(n, Vector3(0.42, 0.79, -0.06), Vector3(0.22, 0.035, 0.28), _m_runner_navy, false, false)


func _build_personal_wardrobe(pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	_room_root.add_child(n)
	var m_gold := WorldBuilderUtils.get_mat("gold")
	InteriorVisualUtils.add_box(n, Vector3(0.0, 1.04, 0.0), Vector3(1.18, 2.08, 0.58), _m_wood, true, false)
	InteriorVisualUtils.add_box(n, Vector3(-0.28, 1.04, 0.30), Vector3(0.50, 1.82, 0.03), _m_wood_light, false, false)
	InteriorVisualUtils.add_box(n, Vector3( 0.28, 1.04, 0.30), Vector3(0.50, 1.82, 0.03), _m_wood_light, false, false)
	InteriorVisualUtils.add_box(n, Vector3(-0.05, 1.02, 0.32), Vector3(0.03, 0.18, 0.03), m_gold, false, false)
	InteriorVisualUtils.add_box(n, Vector3( 0.05, 1.02, 0.32), Vector3(0.03, 0.18, 0.03), m_gold, false, false)


func _build_teapot(pos: Vector3) -> void:
	var m_gold := WorldBuilderUtils.get_mat("gold")
	_add_cyl(pos + Vector3(0.0, 0.07, 0.0), 0.072, 0.095, 0.13, _m_porcelain, false, false)
	_add_cyl(pos + Vector3(0.0, 0.145, 0.0), 0.048, 0.066, 0.025, m_gold, false, false)
	var spout := _add_cyl(pos + Vector3(0.095, 0.085, 0.0), 0.012, 0.022, 0.095, _m_porcelain, false, false)
	spout.rotation.z = -0.82
	_add_box(pos + Vector3(-0.09, 0.08, 0.0), Vector3(0.05, 0.09, 0.022), _m_porcelain, false, false)


func _build_flower_vase(pos: Vector3) -> void:
	_add_cyl(pos + Vector3(0.0, 0.09, 0.0), 0.042, 0.068, 0.18, _m_porcelain, false, false)
	_add_cyl(pos + Vector3(0.0, 0.21, 0.0), 0.052, 0.036, 0.07, _m_porcelain, false, false)
	for ofs: Array in [
		[Vector3(0.0, 0.30, 0.0), 0.055, _m_bloom_red],
		[Vector3(0.05, 0.27, 0.03), 0.044, _m_bloom_gold],
		[Vector3(-0.05, 0.27, -0.02), 0.044, _m_bloom_red],
		[Vector3(0.02, 0.25, -0.05), 0.048, _m_leaf_accent],
	]:
		var sm := SphereMesh.new()
		sm.radius = float(ofs[1])
		sm.height = float(ofs[1]) * 2.0
		sm.radial_segments = 8
		sm.rings = 5
		sm.material = ofs[2] as Material
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.position = pos + (ofs[0] as Vector3)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_room_root.add_child(mi)


func _add_box(pos: Vector3, sz: Vector3, mat: Material, with_col: bool, cast_sh: bool, node_name: String = "") -> Node3D:
	return InteriorVisualUtils.add_box(_room_root, pos, sz, mat, with_col, cast_sh, node_name)


func _add_cyl(pos: Vector3, top_r: float, bot_r: float, h: float, mat: Material, with_col: bool = false, cast_sh: bool = false, segs: int = 10) -> Node3D:
	return InteriorVisualUtils.add_cyl(_room_root, pos, top_r, bot_r, h, mat, with_col, cast_sh, segs)


func _register_activity_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float, seat_height: float = 0.0) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	add_child(m)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"action": activity,
		"marker": m,
		"transform": m.transform,
		"seat_height": seat_height,
	})


func _register_bed_slot(slot_name: String, mattress_pos: Vector3, rot_y: float, mattress_height: float) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = mattress_pos
	m.rotation.y = rot_y
	add_child(m)
	_activity_slots.append({
		"name": slot_name,
		"activity": "sleep_lie",
		"action": "sleep_lie",
		"marker": m,
		"transform": m.transform,
		"seat_height": 0.0,
		"mattress_height": mattress_height,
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
