extends Node3D
class_name CommanderHomeInterior

## Walkable Sunlit Naval Commander Villa Interior ("Nhà Riêng Thủ Trưởng" — building_id: "commander_home")
## V2.0 Phase 4 Overhaul (15m x 12m x 3.6m, Metal iOS 60 FPS):
## - ZERO LightmapGI! Real soft-shadow OmniLight3D + warm bounce fill + ACES Glow via InteriorVisualUtils
## - 100% PBR textures (teak wood floor, stucco cream, woven rug art, marble/granite, fabric upholstery)
## - Live time-of-day/weather Scenic Coastal Windows with curtains & daytime angled sunbeam shafts
## - Sculpted teak living room sofa set, glass-top coffee table, 3-blade animated ceiling fan
## - Lit glass Trophy Cabinet showcasing scaled-down Kilo 636 (HQ-182) submarine miniature + framed Truong Sa Sunrise art
## - Upgraded Kitchenette (granite counter, recessed sink & curved faucet, induction stove, pot/pan, tiled backsplash)
## - Cozy Bedroom with twin glowing bedside lamps & 4-door teak wardrobe slightly ajar showing 4 hanging naval uniforms!

const ROOM_W: float = 15.0
const ROOM_D: float = 12.0
const ROOM_H: float = 3.60
const DEFAULT_KITCHEN_PROMPT: String = "[E] Nấu cá tươi & rau đảo (Buff)"
const PORT_VIEW_SIZE := Vector2i(512, 288)
const PORT_VIEW_REFRESH_INTERVAL: float = 1.0 / 15.0 # 15 Hz Metal mobile throttle
const PORT_CAM_BASE_POS := Vector3(123.0, 4.77, -117.30)
const PORT_CAM_BASE_TARGET := Vector3(105.0, 1.5, 40.0)
const PORT_PARALLAX_MAX_M: float = 0.90

var _building_id: String = "commander_home"
var _building_name: String = "Nhà Riêng Thủ Trưởng"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _ceiling_fan_rotor: Node3D = null
var _camera_env: Environment = null

# Live Naval Port-View SubViewport & Layer 1 Camera3D (512x288 @ 15 Hz, smooth parallax)
var _port_vp: SubViewport = null
var _port_cam: Camera3D = null
var _port_window_mat: StandardMaterial3D = null
var _south_window_meshes: Array[MeshInstance3D] = []
var _port_vp_accum: float = 0.0
var _port_vp_init_frames: int = 0
var _player_ref: Node3D = null
var _parallax_cur: Vector2 = Vector2.ZERO

var _m_floor_wood: StandardMaterial3D = null
var _m_wall_cream: StandardMaterial3D = null
var _m_wainscot: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_rug_art: StandardMaterial3D = null
var _m_sofa_fabric: StandardMaterial3D = null
var _m_cushion_cream: StandardMaterial3D = null
var _m_cushion_gold: StandardMaterial3D = null
var _m_wood_mahogany: StandardMaterial3D = null
var _m_wood_oak: StandardMaterial3D = null
var _m_granite: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_lamp_glow: StandardMaterial3D = null
var _m_bed_sheet: StandardMaterial3D = null
var _m_bed_navy: StandardMaterial3D = null
var _m_tile_kitchen: StandardMaterial3D = null
var _m_backsplash: StandardMaterial3D = null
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
	_build_port_view_subviewport()
	_build_coastal_windows_and_decor()
	_trigger_port_view_refresh(true)


func _exit_tree() -> void:
	if _port_vp != null and is_instance_valid(_port_vp):
		_port_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _port_window_mat != null:
		_port_window_mat.albedo_texture = null
	for mi in _south_window_meshes:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			if mi.mesh is PrimitiveMesh:
				(mi.mesh as PrimitiveMesh).material = null
	_south_window_meshes.clear()
	_port_window_mat = null
	_port_vp = null
	_port_cam = null
	_camera_env = null
	_player_ref = null
	_ceiling_fan_rotor = null
	_spawn_point = null
	_activity_slots.clear()
	_interactables.clear()
	_m_floor_wood = null
	_m_wall_cream = null
	_m_wainscot = null
	_m_ceiling = null
	_m_rug_art = null
	_m_sofa_fabric = null
	_m_cushion_cream = null
	_m_cushion_gold = null
	_m_wood_mahogany = null
	_m_wood_oak = null
	_m_granite = null
	_m_glass_clear = null
	_m_lamp_glow = null
	_m_bed_sheet = null
	_m_bed_navy = null
	_m_tile_kitchen = null
	_m_backsplash = null
	_m_pot_steam = null


func _process(delta: float) -> void:
	if _ceiling_fan_rotor != null:
		_ceiling_fan_rotor.rotation.y = fposmod(_ceiling_fan_rotor.rotation.y + delta * 2.1, TAU)

	if _port_vp != null and is_instance_valid(_port_vp) and _port_cam != null and is_instance_valid(_port_cam):
		var room_local_pos := _get_commander_room_local_pos()
		update_port_view_parallax(room_local_pos, false, delta)
		_port_vp_accum += delta
		if _port_vp_init_frames < 3 or _port_vp_accum >= PORT_VIEW_REFRESH_INTERVAL:
			_port_vp_accum = 0.0
			if _port_vp_init_frames < 3:
				_port_vp_init_frames += 1
			_trigger_port_view_refresh(false)


func get_camera_environment() -> Environment:
	return _camera_env


func get_port_view_viewport() -> SubViewport:
	return _port_vp


func get_port_view_camera() -> Camera3D:
	return _port_cam


func get_south_window_meshes() -> Array[MeshInstance3D]:
	return _south_window_meshes


func _get_commander_room_local_pos() -> Vector3:
	if _player_ref == null or not is_instance_valid(_player_ref):
		var tree := get_tree()
		if tree != null:
			var p := tree.get_first_node_in_group("player")
			if p is Node3D:
				_player_ref = p as Node3D
	if _player_ref != null and is_instance_valid(_player_ref):
		return to_local(_player_ref.global_position)
	return Vector3.ZERO


func update_port_view_parallax(room_local_pos: Vector3, immediate: bool = false, delta: float = 0.016) -> void:
	if _port_cam == null or not is_instance_valid(_port_cam):
		return
	var target_x := clampf(room_local_pos.x / (ROOM_W * 0.5), -1.0, 1.0) * PORT_PARALLAX_MAX_M
	var target_z := clampf(room_local_pos.z / (ROOM_D * 0.5), -1.0, 1.0) * PORT_PARALLAX_MAX_M
	var target_par := Vector2(target_x, target_z)
	if immediate:
		_parallax_cur = target_par
	else:
		_parallax_cur = _parallax_cur.lerp(target_par, clampf(delta * 5.5, 0.0, 1.0))

	# Keep exterior camera strictly South of Villa porch columns & lanterns (z >= -117.55) while applying smooth +/-0.9m parallax!
	var cam_z_ofs := clampf(_parallax_cur.y, -0.25, PORT_PARALLAX_MAX_M)
	var cam_pos := PORT_CAM_BASE_POS + Vector3(_parallax_cur.x, 0.0, cam_z_ofs)
	cam_pos.z = maxf(cam_pos.z, -117.55)
	var look_target := PORT_CAM_BASE_TARGET + Vector3(-_parallax_cur.x * 12.0, 0.0, -_parallax_cur.y * 6.0)
	_port_cam.cull_mask = 1
	_port_cam.global_transform = Transform3D(Basis.IDENTITY, cam_pos).looking_at(look_target, Vector3.UP)


func _trigger_port_view_refresh(force_base_pose: bool) -> void:
	if _port_vp == null or not is_instance_valid(_port_vp):
		return
	if force_base_pose and _port_cam != null and is_instance_valid(_port_cam):
		_port_cam.cull_mask = 1
		_port_cam.global_transform = Transform3D(Basis.IDENTITY, PORT_CAM_BASE_POS).looking_at(PORT_CAM_BASE_TARGET, Vector3.UP)
	_port_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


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
	return Transform3D(Basis(Vector3.UP, 0.16), Vector3(0.0, 0.08, 3.70))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	_refresh_kitchen_prompt()
	return _interactables


func _refresh_kitchen_prompt() -> void:
	var prompt_text := DEFAULT_KITCHEN_PROMPT
	var ile := get_node_or_null("/root/IslandLifeEvents")
	if ile != null and ile.has_method("has_caught_fish") and bool(ile.call("has_caught_fish")):
		var fish: Dictionary = ile.call("get_latest_caught_fish") as Dictionary
		var sp := str(fish.get("species", "Cá Biển Trường Sa"))
		var wt := float(fish.get("weight", 1.0))
		prompt_text = "[E] Nấu Món Cá Tươi Vừa Câu (%s %.1fkg)" % [sp, wt]
	for i in range(_interactables.size()):
		if str(_interactables[i].get("id", "")) == "cook_meal":
			_interactables[i]["prompt"] = prompt_text
			break


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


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
				"toast": "Mở Tủ Kỷ Vật Thủ Trưởng & Nhật Ký Hải Trình Trường Sa...",
				"modal": "trophy_diary",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"sleep_bed":
			return {
				"toast": "Chọn khung giờ nghỉ ngơi tại Nhà Thủ Trưởng...",
				"modal": "sleep_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"wardrobe_4_outfits":
			return {
				"toast": "Mở Tủ 4 Trang Phục Hải Quân Thủ Trưởng...",
				"modal": "outfit_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"cook_meal":
			var ile := get_node_or_null("/root/IslandLifeEvents")
			if ile != null and ile.has_method("has_caught_fish") and bool(ile.call("has_caught_fish")):
				var fish: Dictionary = ile.call("consume_latest_caught_fish") as Dictionary
				var sp := str(fish.get("species", "Cá Biển Trường Sa"))
				var wt := float(fish.get("weight", 1.0))
				var gs := get_node_or_null("/root/GameState")
				if gs != null:
					if gs.has_method("set_stamina"):
						gs.call("set_stamina", 100.0)
					if gs.has_method("add_morale"):
						gs.call("add_morale", 6.0)
					if gs.has_method("add_prestige"):
						gs.call("add_prestige", 2.0)
				if ile.has_method("unlock_diary"):
					ile.call("unlock_diary", "d11")
				_refresh_kitchen_prompt()
				return {
					"toast": "[BẾP NHÀ RIÊNG] Thủ Trưởng nấu món %s (%.1fkg) vừa câu thơm lừng căn bếp! (Thể lực 100%%, +6 Quân Dân, +2 Uy Tín)" % [sp, wt],
					"modal": "",
					"stamina_delta": 0.0,
					"cooked_caught_fish": true,
					"buff_name": "Hải Sản Trường Sa Tươi Sống (+20% Thể lực)",
					"portal_target": "",
				}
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
	_m_floor_wood = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.98, 0.93, 0.85), Vector3(0.42, 0.42, 0.42), 0.78, 0.68)
	_m_wall_cream = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.98, 0.95, 0.89), Vector3(0.32, 0.32, 0.32), 0.24, 0.88)
	_m_wainscot = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.66, 0.49, 0.36), Vector3(0.55, 0.55, 0.55), 0.62, 0.60)
	_m_ceiling = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.94, 0.90), Vector3(0.28, 0.28, 0.28), 0.14, 0.90)
	_m_wood_mahogany = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.74, 0.54, 0.38), Vector3(0.58, 0.58, 0.58), 0.55, 0.48)
	_m_wood_oak = InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.94, 0.86, 0.74), Vector3(0.48, 0.48, 0.48), 0.65, 0.58)
	_m_granite = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.24, 0.26, 0.28), Vector3(0.85, 0.85, 0.85), 0.22, 0.26, 0.12)
	_m_tile_kitchen = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.95, 0.94, 0.92), Vector3(0.55, 0.55, 0.55), 0.65, 0.48)
	_m_backsplash = InteriorVisualUtils.make_pbr_mat("tile_floor_vn", Color(0.86, 0.92, 0.94), Vector3(0.95, 0.95, 0.95), 0.55, 0.34)

	_m_sofa_fabric = InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.30, 0.46), 0.90)
	_m_cushion_cream = InteriorVisualUtils.make_fabric_mat(Color(0.92, 0.87, 0.76), 0.92)
	_m_cushion_gold = InteriorVisualUtils.make_fabric_mat(Color(0.82, 0.64, 0.28), 0.88)
	_m_bed_sheet = InteriorVisualUtils.make_fabric_mat(Color(0.95, 0.96, 0.97), 0.88)
	_m_bed_navy = InteriorVisualUtils.make_fabric_mat(Color(0.12, 0.24, 0.42), 0.86)

	# Woven cream-navy-gold bordered rug texture
	_m_rug_art = StandardMaterial3D.new()
	_m_rug_art.albedo_color = Color(0.96, 0.95, 0.93)
	_m_rug_art.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_rug_pattern.png")
	_m_rug_art.roughness = 0.94
	_m_rug_art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var rug_nrm := WorldBuilderUtils.load_tex("stucco_white_normal.png")
	if rug_nrm != null:
		_m_rug_art.normal_enabled = true
		_m_rug_art.normal_texture = rug_nrm
		_m_rug_art.normal_scale = 0.14

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.76, 0.92, 0.98, 0.22)
	_m_glass_clear.roughness = 0.06
	_m_glass_clear.metallic = 0.18
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_lamp_glow = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.96, 0.86), Color(1.0, 0.84, 0.54), 2.5)

	_m_pot_steam = StandardMaterial3D.new()
	_m_pot_steam.albedo_color = Color(0.94, 0.97, 1.0, 0.30)
	_m_pot_steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_pot_steam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _add_rug_panel(parent: Node3D, pos: Vector3, size_xz: Vector2) -> void:
	var pm := PlaneMesh.new()
	pm.size = size_xz
	pm.material = _m_rug_art
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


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
	# Clean Interior Camera3D Environment (NO WorldEnvironment node so Layer 1 outdoor Truong Sa sky stays live!)
	var cam_env := Environment.new()
	cam_env.background_mode = Environment.BG_COLOR
	cam_env.background_color = Color(0.13, 0.11, 0.09)
	cam_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam_env.ambient_light_color = Color(0.84, 0.78, 0.68)
	cam_env.ambient_light_energy = 0.34
	cam_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam_env.tonemap_exposure = 1.05
	cam_env.tonemap_white = 6.0
	cam_env.glow_enabled = true
	cam_env.glow_normalized = true
	cam_env.glow_intensity = 0.42
	cam_env.glow_bloom = 0.10
	cam_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	cam_env.glow_hdr_threshold = 1.05
	if RenderingServer.get_current_rendering_method() != "mobile":
		cam_env.ssao_enabled = true
		cam_env.ssao_radius = 0.85
		cam_env.ssao_intensity = 1.15
	_camera_env = cam_env

	# 2 Real Soft-Shadow OmniLight3D (Living Room & Bedroom) + 1 Shadowless Bounce Fill strictly on Layer 2
	var l_living := InteriorVisualUtils.add_shadow_omni_light(
		self,
		Vector3(-2.35, 3.05, 0.55),
		Color(1.0, 0.92, 0.76),
		2.05,
		16.5,
		2.2,
		1.08
	)
	var l_bed := InteriorVisualUtils.add_shadow_omni_light(
		self,
		Vector3(4.95, 3.05, -1.55),
		Color(1.0, 0.88, 0.68),
		1.65,
		13.5,
		2.2,
		1.10
	)
	var l_kit := InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(-4.85, 2.85, -3.55),
		Color(0.96, 0.94, 0.88),
		0.85,
		13.5,
		1.05
	)
	for fl: OmniLight3D in [l_living, l_bed, l_kit]:
		fl.light_cull_mask = 2

	# Warm Flush Ceiling Fixtures + Spinning 3-Blade Coastal Ceiling Fan
	InteriorVisualUtils.add_ceiling_fixture(self, Vector3(-5.20, ROOM_H, -3.60), Color(1.0, 0.92, 0.76), 0.32, 2.4)
	InteriorVisualUtils.add_ceiling_fixture(self, Vector3( 4.95, ROOM_H, -1.55), Color(1.0, 0.86, 0.62), 0.36, 2.5)
	InteriorVisualUtils.add_ceiling_fixture(self, Vector3( 0.00, ROOM_H,  3.20), Color(1.0, 0.90, 0.70), 0.30, 2.2)
	_ceiling_fan_rotor = InteriorVisualUtils.add_ceiling_fan(self, Vector3(-3.30, ROOM_H, 0.70), _m_wood_mahogany)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 7.5
	var hd := ROOM_D * 0.5 # 6.0
	var wt := 0.36

	# Sealed Teak Floor (top strictly Y = 0.0, cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor_wood, true, false, "Floor")
	# Sealed Plaster Ceiling at Y = ROOM_H (cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, false, "Ceiling")

	# Exposed Teak Ceiling Beams & Perimeter Crown Molding
	for bx: float in [-4.8, -1.2, 2.35, 5.4]:
		InteriorVisualUtils.add_box(shell, Vector3(bx, ROOM_H - 0.10, 0.0), Vector3(0.22, 0.20, ROOM_D), _m_wainscot, false, true)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.06, -hd + 0.05), Vector3(ROOM_W, 0.12, 0.10), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.06,  hd - 0.05), Vector3(ROOM_W, 0.12, 0.10), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.05, ROOM_H - 0.06, 0.0), Vector3(0.10, 0.12, ROOM_D), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.05, ROOM_H - 0.06, 0.0), Vector3(0.10, 0.12, ROOM_D), _m_wainscot, false, false)

	# 4 Sealed Shadow-Casting Perimeter Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cream, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_cream, true, true, "WallEast")

	# Paneled Mahogany Wainscoting + Chair Rail Trim around lower walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.50, -hd + 0.025), Vector3(ROOM_W, 1.00, 0.05), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.02, -hd + 0.045), Vector3(ROOM_W, 0.05, 0.08), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.50,  hd - 0.025), Vector3(ROOM_W, 1.00, 0.05), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.02,  hd - 0.045), Vector3(ROOM_W, 0.05, 0.08), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.025, 0.50, 0.0), Vector3(0.05, 1.00, ROOM_D), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.045, 1.02, 0.0), Vector3(0.08, 0.05, ROOM_D), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.025, 0.50, 0.0), Vector3(0.05, 1.00, ROOM_D), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.045, 1.02, 0.0), Vector3(0.08, 0.05, ROOM_D), _m_wood_mahogany, false, false)

	# Shadow-Casting Bedroom Partial Partition at x = +2.35 (z in [-6.0, -0.4], leaving wide walkway South!)
	InteriorVisualUtils.add_box(shell, Vector3(2.35, ROOM_H * 0.5, -3.20), Vector3(0.22, ROOM_H, 5.60), _m_wall_cream, true, true, "BedroomPartition")
	InteriorVisualUtils.add_box(shell, Vector3(2.35, 0.50, -3.20), Vector3(0.27, 1.00, 5.64), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(2.35, 1.02, -3.20), Vector3(0.30, 0.05, 5.68), _m_wood_mahogany, false, false)
	# Decorative vertical teak divider slats extending South (z = -0.25 .. +0.35)
	for sz: float in [-0.25, -0.05, 0.15, 0.35]:
		InteriorVisualUtils.add_box(shell, Vector3(2.35, ROOM_H * 0.5, sz), Vector3(0.10, ROOM_H, 0.08), _m_wood_oak, true, true)


func _build_spawn_and_exit() -> void:
	# SpawnPoint safely inside room facing slightly NW into the sunlit living room & trophy showcase (-Z local)
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 3.70)
	_spawn_point.rotation = Vector3(0.0, 0.16, 0.0)
	add_child(_spawn_point)

	# South Double Coastal Villa Exit Door ("exit_to_island") at (0.0, 0.0, +5.94)
	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.06)
	add_child(door)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	InteriorVisualUtils.add_box(door, Vector3(0.0, 1.24, 0.0), Vector3(2.00, 2.48, 0.14), m_white, false, true)
	InteriorVisualUtils.add_box(door, Vector3(-0.44, 1.12, -0.04), Vector3(0.84, 2.22, 0.08), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(door, Vector3( 0.44, 1.12, -0.04), Vector3(0.84, 2.22, 0.08), _m_wood_mahogany, false, true)
	# Door upper scenic glass transoms using live coastal shader
	for sx: float in [-0.44, 0.44]:
		var dq := QuadMesh.new()
		dq.size = Vector2(0.52, 0.74)
		dq.material = InteriorVisualUtils.get_scenic_window_mat(0)
		var dmi := MeshInstance3D.new()
		dmi.mesh = dq
		dmi.position = Vector3(sx, 1.56, -0.088)
		dmi.rotation.y = PI
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		door.add_child(dmi)
		InteriorVisualUtils.add_box(door, Vector3(sx, 1.56, -0.095), Vector3(0.52, 0.03, 0.025), m_white, false, false)
	InteriorVisualUtils.add_box(door, Vector3(-0.10, 1.02, -0.10), Vector3(0.045, 0.22, 0.045), m_gold, false, false)
	InteriorVisualUtils.add_box(door, Vector3( 0.10, 1.02, -0.10), Vector3(0.045, 0.22, 0.045), m_gold, false, false)
	# Woven coir welcome mat
	InteriorVisualUtils.add_box(door, Vector3(0.0, 0.012, -0.62), Vector3(1.50, 0.024, 0.78), _m_wood_oak, false, false)

	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 5.45), 2.6)


func _build_living_room_tea_area() -> void:
	var living := Node3D.new()
	living.name = "LivingRoomTeaSet"
	add_child(living)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_green := WorldBuilderUtils.get_mat("crop_green")

	# Woven patterned cream-navy-gold living-room rug (y = 0.008, cast_shadow = false)
	_add_rug_panel(living, Vector3(-3.55, 0.008, 0.85), Vector2(4.90, 4.20))

	# Sculpted Teak 3-Seat Sofa facing North (x = -3.60, z = +2.25)
	InteriorVisualUtils.add_box(living, Vector3(-3.60, 0.30, 2.25), Vector3(2.86, 0.18, 0.92), _m_wood_mahogany, true, true, "MainSofa")
	for lx: float in [-1.32, 0.0, 1.32]:
		for lz: float in [-0.38, 0.38]:
			InteriorVisualUtils.add_box(living, Vector3(-3.60 + lx, 0.11, 2.25 + lz), Vector3(0.09, 0.22, 0.09), _m_wood_mahogany, false, true)
	# Sculpted teak armrests
	for sx: float in [-1.35, 1.35]:
		InteriorVisualUtils.add_box(living, Vector3(-3.60 + sx, 0.56, 2.25), Vector3(0.16, 0.44, 0.94), _m_wood_mahogany, false, true)
		InteriorVisualUtils.add_box(living, Vector3(-3.60 + sx, 0.79, 2.25), Vector3(0.19, 0.05, 0.96), _m_wood_oak, false, true)
	# Back frame + 3 segmented plush fabric seat & back cushions
	InteriorVisualUtils.add_box(living, Vector3(-3.60, 0.82, 2.66), Vector3(2.86, 0.74, 0.14), _m_wood_mahogany, false, true)
	for ci in range(3):
		var cx := -4.44 + float(ci) * 0.84
		InteriorVisualUtils.add_box(living, Vector3(cx, 0.47, 2.19), Vector3(0.80, 0.18, 0.74), _m_sofa_fabric, false, true)
		InteriorVisualUtils.add_box(living, Vector3(cx, 0.84, 2.50), Vector3(0.79, 0.54, 0.16), _m_sofa_fabric, false, true)
	# Angled contrast throw pillows (cream & antique gold)
	var pil_l := InteriorVisualUtils.add_box(living, Vector3(-4.62, 0.74, 2.34), Vector3(0.42, 0.38, 0.15), _m_cushion_cream, false, false)
	pil_l.rotation = Vector3(-0.18, 0.24, 0.08)
	var pil_r := InteriorVisualUtils.add_box(living, Vector3(-2.58, 0.74, 2.34), Vector3(0.42, 0.38, 0.15), _m_cushion_gold, false, false)
	pil_r.rotation = Vector3(-0.18, -0.24, -0.08)

	# Matching Sculpted Teak Armchair on West side of rug (x = -5.58, z = +0.55)
	InteriorVisualUtils.add_box(living, Vector3(-5.58, 0.30, 0.55), Vector3(0.94, 0.18, 1.08), _m_wood_mahogany, true, true, "Armchair")
	for lx: float in [-0.38, 0.38]:
		for lz: float in [-0.45, 0.45]:
			InteriorVisualUtils.add_box(living, Vector3(-5.58 + lx, 0.11, 0.55 + lz), Vector3(0.08, 0.22, 0.08), _m_wood_mahogany, false, true)
	for sz: float in [-0.47, 0.47]:
		InteriorVisualUtils.add_box(living, Vector3(-5.58, 0.56, 0.55 + sz), Vector3(0.94, 0.44, 0.14), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(living, Vector3(-5.52, 0.47, 0.55), Vector3(0.76, 0.18, 0.80), _m_sofa_fabric, false, true)
	InteriorVisualUtils.add_box(living, Vector3(-5.98, 0.82, 0.55), Vector3(0.14, 0.72, 1.08), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(living, Vector3(-5.82, 0.82, 0.55), Vector3(0.16, 0.52, 0.78), _m_sofa_fabric, false, true)
	var pil_a := InteriorVisualUtils.add_box(living, Vector3(-5.68, 0.72, 0.55), Vector3(0.14, 0.34, 0.38), _m_cushion_cream, false, false)
	pil_a.rotation.z = -0.18

	# Glass-Top Teak Coffee Table at (-3.60, 0.0, +0.60)
	InteriorVisualUtils.add_box(living, Vector3(-3.60, 0.46, 0.60), Vector3(1.68, 0.07, 0.98), _m_wood_mahogany, true, true, "TeaTable")
	# Glass inset top + lower slatted shelf + 4 tapered legs
	InteriorVisualUtils.add_box(living, Vector3(-3.60, 0.50, 0.60), Vector3(1.44, 0.02, 0.76), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(living, Vector3(-3.60, 0.18, 0.60), Vector3(1.46, 0.04, 0.76), _m_wood_oak, false, true)
	for lx: float in [-0.74, 0.74]:
		for lz: float in [-0.40, 0.40]:
			InteriorVisualUtils.add_box(living, Vector3(-3.60 + lx, 0.22, 0.60 + lz), Vector3(0.085, 0.44, 0.085), _m_wood_mahogany, false, true)

	# Bamboo tea tray + sculpted ceramic teapot + 4 teacups + lotus plate (cast_shadow = false on tiny trinkets)
	InteriorVisualUtils.add_box(living, Vector3(-3.72, 0.525, 0.60), Vector3(0.72, 0.03, 0.46), _m_wood_oak, false, false)
	InteriorVisualUtils.add_cyl(living, Vector3(-3.82, 0.62, 0.58), 0.085, 0.115, 0.16, m_white, false, false, 14)
	InteriorVisualUtils.add_cyl(living, Vector3(-3.82, 0.71, 0.58), 0.045, 0.050, 0.03, m_gold, false, false, 10)
	var spout := InteriorVisualUtils.add_cyl(living, Vector3(-3.70, 0.64, 0.58), 0.016, 0.026, 0.11, m_white, false, false, 8)
	spout.rotation.z = -0.82
	InteriorVisualUtils.add_cyl(living, Vector3(-3.52, 0.61, 0.50), 0.055, 0.055, 0.15, m_red, false, false, 12)
	var cup_offsets: Array[Vector2] = [Vector2(-0.30, 0.14), Vector2(-0.16, 0.15), Vector2(-0.02, 0.14), Vector2(0.10, 0.10)]
	for cup_ofs: Vector2 in cup_offsets:
		InteriorVisualUtils.add_cyl(living, Vector3(-3.60 + cup_ofs.x, 0.575, 0.60 + cup_ofs.y), 0.034, 0.028, 0.065, m_white, false, false, 10)
	# Lotus porcelain fruit plate on right end of coffee table
	InteriorVisualUtils.add_cyl(living, Vector3(-3.04, 0.53, 0.62), 0.16, 0.11, 0.03, m_white, false, false, 14)
	InteriorVisualUtils.add_cyl(living, Vector3(-3.07, 0.57, 0.60), 0.045, 0.048, 0.055, m_green, false, false, 8)
	InteriorVisualUtils.add_cyl(living, Vector3(-2.99, 0.57, 0.65), 0.042, 0.046, 0.055, m_gold, false, false, 8)

	_register_interactable("brew_tea", "[E] Pha trà ấm (+35 Thể lực)", Vector3(-3.60, 0.65, 0.60), 2.6)
	_register_slot("sit_tea", "drink_tea", Vector3(-3.60, 0.0, 2.08), 0.0, 0.535)


func _build_trophy_and_diary_cabinet() -> void:
	# Tủ Kỷ Vật Thủ Trưởng along North-Center Wall (x = -1.10, z = -5.45)
	var cab := Node3D.new()
	cab.name = "CommanderTrophyCabinet"
	cab.position = Vector3(-1.10, 0.0, -5.45)
	add_child(cab)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Solid Mahogany Base Credenza (y = 0..0.72) + Side/Back/Top Display Frame (3.4m x 2.38m x 0.80m)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 0.36, 0.0), Vector3(3.44, 0.72, 0.80), _m_wood_mahogany, true, true, "TrophyCabinetBase")
	# Credenza cabinet doors + brass handles
	for dx: float in [-1.10, 0.0, 1.10]:
		InteriorVisualUtils.add_box(cab, Vector3(dx, 0.36, 0.405), Vector3(1.02, 0.58, 0.025), _m_wainscot, false, false)
		InteriorVisualUtils.add_box(cab, Vector3(dx, 0.42, 0.425), Vector3(0.14, 0.03, 0.03), m_gold, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.56, -0.36), Vector3(3.44, 1.68, 0.08), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(cab, Vector3(-1.68, 1.56, 0.0), Vector3(0.08, 1.68, 0.78), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(cab, Vector3( 1.68, 1.56, 0.0), Vector3(0.08, 1.68, 0.78), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 2.38, 0.0), Vector3(3.58, 0.12, 0.88), _m_wood_mahogany, false, true)
	# Internal glass display shelves & warm top showcase LED bar
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.38, 0.0), Vector3(3.26, 0.035, 0.66), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 2.28, 0.05), Vector3(3.12, 0.04, 0.08), _m_lamp_glow, false, false)
	# Front clear showcase glass panes
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.56, 0.37), Vector3(3.26, 1.58, 0.025), _m_glass_clear, false, false)

	# Centerpiece: Scaled-Down Kilo 636 (HQ-182) Submarine Miniature (~1.15m) on Walnut-Brass Plinth!
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.435, 0.02), Vector3(1.24, 0.07, 0.36), _m_wood_oak, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.0, 1.435, 0.205), Vector3(0.46, 0.05, 0.02), m_gold, false, false)
	for px: float in [-0.32, 0.32]:
		InteriorVisualUtils.add_box(cab, Vector3(px, 1.53, 0.02), Vector3(0.05, 0.14, 0.14), m_gold, false, false)

	Kilo636Builder.spawn_trophy_miniature(cab, Vector3(0.0, 1.58, 0.02), -PI * 0.5, 1.15)

	# Left Shelf: Framed Truong Sa Mini Art Cards & Golden Brass Cup
	InteriorVisualUtils.add_framed_artwork(cab, Vector3(-1.14, 1.72, -0.26), 0.0, Vector2(0.76, 0.40), "interiors/military/art_truong_sa_sunrise.png", m_gold, 0.05)
	InteriorVisualUtils.add_cyl(cab, Vector3(-1.26, 0.90, 0.04), 0.09, 0.05, 0.24, m_gold, false, false, 12)
	InteriorVisualUtils.add_cyl(cab, Vector3(-1.26, 0.76, 0.04), 0.11, 0.12, 0.06, _m_wood_mahogany, false, false, 12)
	InteriorVisualUtils.add_framed_artwork(cab, Vector3(-0.78, 1.02, -0.22), 0.0, Vector2(0.46, 0.34), "vn_flag.png", m_gold, 0.0)

	# Right Shelf: Stack of Mainland Letters (red ribbon) + Commander Leather Diary + Naval Medal Case
	for li in range(5):
		InteriorVisualUtils.add_box(cab, Vector3(1.14, 0.75 + float(li) * 0.03, 0.04), Vector3(0.32, 0.024, 0.22), m_white, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(1.14, 0.83, 0.04), Vector3(0.045, 0.16, 0.23), m_red, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.46, 0.77, 0.08), Vector3(0.34, 0.07, 0.44), m_red, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(0.46, 0.81, 0.08), Vector3(0.14, 0.015, 0.14), m_gold, false, false)
	InteriorVisualUtils.add_box(cab, Vector3(1.12, 1.72, -0.14), Vector3(0.46, 0.34, 0.06), m_red, false, false)
	InteriorVisualUtils.add_cyl(cab, Vector3(1.12, 1.72, -0.09), 0.09, 0.09, 0.03, m_gold, false, false, 12)

	_register_interactable("trophy_cabinet", "[E] Xem Tủ Kỷ Vật & Nhật Ký", Vector3(-1.10, 1.25, -4.75), 2.8)
	_register_slot("read_diary", "read_diary", Vector3(-1.10, 0.0, -4.05), 0.0)


func _build_kitchen_area() -> void:
	# North-West Kitchenette Zone (x in [-7.35, -3.70], z in [-5.85, -2.55])
	var kit := Node3D.new()
	kit.name = "IslandKitchen"
	add_child(kit)

	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_crop := WorldBuilderUtils.get_mat("crop_green")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red_glow := InteriorVisualUtils.make_emissive_mat(Color(0.85, 0.18, 0.12), Color(1.0, 0.24, 0.12), 1.4)
	var m_fish := InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.72, 0.86, 0.96), Vector3(1.2, 1.2, 1.2), 0.25, 0.32, 0.45)
	var m_basket := InteriorVisualUtils.make_pbr_mat("wood_deck", Color(0.82, 0.66, 0.40), Vector3(1.0, 1.0, 1.0), 0.72, 0.86)

	# Tiled kitchen floor inset + glossy ceramic tile backsplash along North & West walls
	InteriorVisualUtils.add_box(kit, Vector3(-5.55, 0.010, -4.25), Vector3(3.55, 0.020, 3.15), _m_tile_kitchen, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-5.55, 1.38, -5.94), Vector3(3.50, 0.92, 0.04), _m_backsplash, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-7.44, 1.38, -4.20), Vector3(0.04, 0.92, 2.90), _m_backsplash, false, false)

	# L-Shaped Lower Wood Cabinetry & Dark Granite Countertop (height 0.90m)
	InteriorVisualUtils.add_box(kit, Vector3(-5.55, 0.44, -5.42), Vector3(3.48, 0.88, 0.82), _m_wood_oak, true, true, "KitchenCounterN")
	InteriorVisualUtils.add_box(kit, Vector3(-5.55, 0.91, -5.42), Vector3(3.56, 0.06, 0.88), _m_granite, false, true)
	InteriorVisualUtils.add_box(kit, Vector3(-6.98, 0.44, -3.90), Vector3(0.82, 0.88, 2.30), _m_wood_oak, true, true, "KitchenCounterW")
	InteriorVisualUtils.add_box(kit, Vector3(-6.98, 0.91, -3.90), Vector3(0.88, 0.06, 2.36), _m_granite, false, true)
	# Cabinet door grooves & brass handles
	for kx: float in [-6.45, -5.55, -4.65]:
		InteriorVisualUtils.add_box(kit, Vector3(kx, 0.45, -4.99), Vector3(0.82, 0.74, 0.02), _m_wainscot, false, false)
		InteriorVisualUtils.add_box(kit, Vector3(kx, 0.66, -4.97), Vector3(0.14, 0.025, 0.03), m_gold, false, false)

	# Upper Wall-Mounted Teak Cabinets + Under-Cabinet Warm LED Task Strip
	InteriorVisualUtils.add_box(kit, Vector3(-5.55, 2.28, -5.66), Vector3(3.26, 0.82, 0.44), _m_wood_oak, false, true)
	for ux: float in [-6.58, -5.55, -4.52]:
		InteriorVisualUtils.add_box(kit, Vector3(ux, 2.28, -5.43), Vector3(0.96, 0.74, 0.025), _m_wainscot, false, false)
		InteriorVisualUtils.add_box(kit, Vector3(ux, 2.02, -5.40), Vector3(0.12, 0.025, 0.03), m_gold, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-5.55, 1.86, -5.56), Vector3(2.85, 0.025, 0.05), _m_lamp_glow, false, false)

	# Recessed Stainless Steel Sink Basin & Curved Gooseneck Faucet on North-West section
	InteriorVisualUtils.add_box(kit, Vector3(-6.36, 0.945, -5.40), Vector3(0.74, 0.02, 0.52), m_steel, false, false)
	InteriorVisualUtils.add_box(kit, Vector3(-6.36, 0.938, -5.40), Vector3(0.62, 0.03, 0.40), m_dark, false, false)
	InteriorVisualUtils.add_cyl(kit, Vector3(-6.36, 1.12, -5.68), 0.018, 0.022, 0.34, m_steel, false, false, 10)
	var f_arc := InteriorVisualUtils.add_cyl(kit, Vector3(-6.36, 1.28, -5.58), 0.016, 0.016, 0.22, m_steel, false, false, 8)
	f_arc.rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(kit, Vector3(-6.36, 1.24, -5.48), 0.014, 0.016, 0.09, m_steel, false, false, 8)

	# Black Glass 2-Burner Induction Cooktop + Steaming Soup Pot & Frying Pan
	InteriorVisualUtils.add_box(kit, Vector3(-5.10, 0.955, -5.40), Vector3(0.96, 0.04, 0.58), m_dark, false, false)
	InteriorVisualUtils.add_cyl(kit, Vector3(-5.34, 0.98, -5.40), 0.14, 0.14, 0.012, m_red_glow, false, false, 14)
	InteriorVisualUtils.add_cyl(kit, Vector3(-4.84, 0.98, -5.40), 0.13, 0.13, 0.012, m_steel, false, false, 14)
	# Stainless Soup Pot with twin handles, lid & gentle steam wisp
	InteriorVisualUtils.add_cyl(kit, Vector3(-5.34, 1.10, -5.40), 0.165, 0.155, 0.22, m_steel, false, false, 14)
	InteriorVisualUtils.add_cyl(kit, Vector3(-5.34, 1.22, -5.40), 0.17, 0.17, 0.025, m_steel, false, false, 14)
	InteriorVisualUtils.add_cyl(kit, Vector3(-5.34, 1.25, -5.40), 0.03, 0.03, 0.03, m_dark, false, false, 8)
	InteriorVisualUtils.add_cyl(kit, Vector3(-5.34, 1.46, -5.40), 0.16, 0.06, 0.34, _m_pot_steam, false, false, 10)
	# Frying Pan on right burner
	InteriorVisualUtils.add_cyl(kit, Vector3(-4.84, 1.02, -5.40), 0.15, 0.13, 0.065, m_dark, false, false, 14)
	InteriorVisualUtils.add_box(kit, Vector3(-4.60, 1.04, -5.24), Vector3(0.24, 0.025, 0.035), m_dark, false, false)

	# Wooden Cutting Board + Plated Tropical Meal on West Counter
	InteriorVisualUtils.add_box(kit, Vector3(-6.92, 0.955, -2.95), Vector3(0.44, 0.03, 0.34), _m_wood_oak, false, false)
	InteriorVisualUtils.add_cyl(kit, Vector3(-6.92, 0.96, -3.55), 0.17, 0.13, 0.03, m_white, false, false, 12)
	# Fresh Silver Sea Fish & Island Vegetables in Bamboo Baskets
	InteriorVisualUtils.add_cyl(kit, Vector3(-6.92, 1.05, -4.18), 0.30, 0.23, 0.20, m_basket, false, false, 12)
	for fi in range(3):
		var fish := InteriorVisualUtils.add_cyl(kit, Vector3(-6.96 + float(fi) * 0.055, 1.15, -4.18 + float(fi - 1) * 0.09), 0.042, 0.065, 0.34, m_fish, false, false, 8)
		fish.rotation = Vector3(0.15, 0.4 * float(fi), PI * 0.48)
	InteriorVisualUtils.add_cyl(kit, Vector3(-6.92, 1.04, -4.84), 0.25, 0.20, 0.18, m_basket, false, false, 12)
	for vi in range(4):
		var v_ang := float(vi) * 1.57
		var veg := MeshInstance3D.new()
		var vs := SphereMesh.new()
		vs.radius = 0.105
		vs.height = 0.15
		vs.material = m_crop
		veg.mesh = vs
		veg.position = Vector3(-6.92 + cos(v_ang) * 0.08, 1.14, -4.84 + sin(v_ang) * 0.08)
		veg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kit.add_child(veg)

	_register_interactable("cook_meal", DEFAULT_KITCHEN_PROMPT, Vector3(-5.45, 1.05, -4.55), 2.7)
	_register_slot("cook", "cook", Vector3(-5.30, 0.0, -4.25), 0.0)


func _build_bedroom_and_wardrobe() -> void:
	# East Bedroom Wing (x in [+2.6, +7.35], z in [-5.8, +5.6])
	var bed_area := Node3D.new()
	bed_area.name = "CommanderBedroom"
	add_child(bed_area)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_khaki := InteriorVisualUtils.make_fabric_mat(Color(0.70, 0.62, 0.44), 0.82)
	var m_camo := InteriorVisualUtils.make_pbr_mat("camo_military", Color.WHITE, Vector3(1.2, 1.2, 1.2), 0.35, 0.88)
	var m_polo := InteriorVisualUtils.make_fabric_mat(Color(0.18, 0.48, 0.72), 0.82)

	# Cozy bedside woven patterned rug
	_add_rug_panel(bed_area, Vector3(4.95, 0.008, -3.55), Vector2(3.70, 3.30))

	# Sculpted Teak Naval Bed against East Wall (center x = +5.95, z = -3.55, 2.26m x 1.82m)
	InteriorVisualUtils.add_box(bed_area, Vector3(5.95, 0.25, -3.55), Vector3(2.28, 0.42, 1.84), _m_wood_mahogany, true, true, "NavalBed")
	# Paneled Headboard & Low Footboard
	InteriorVisualUtils.add_box(bed_area, Vector3(7.06, 0.84, -3.55), Vector3(0.14, 1.28, 1.90), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(bed_area, Vector3(6.98, 0.88, -3.55), Vector3(0.04, 0.96, 1.66), _m_wainscot, false, false)
	InteriorVisualUtils.add_box(bed_area, Vector3(4.84, 0.44, -3.55), Vector3(0.10, 0.56, 1.88), _m_wood_mahogany, false, true)
	# Plush white mattress + turned-down cream trim + folded navy naval quilt + 2 pillows
	InteriorVisualUtils.add_box(bed_area, Vector3(5.94, 0.56, -3.55), Vector3(2.12, 0.24, 1.70), _m_bed_sheet, false, true)
	InteriorVisualUtils.add_box(bed_area, Vector3(5.58, 0.70, -3.55), Vector3(1.42, 0.09, 1.74), _m_bed_navy, false, true)
	InteriorVisualUtils.add_box(bed_area, Vector3(6.32, 0.71, -3.55), Vector3(0.22, 0.08, 1.74), _m_cushion_cream, false, false)
	InteriorVisualUtils.add_box(bed_area, Vector3(6.68, 0.74, -4.00), Vector3(0.46, 0.16, 0.64), _m_bed_sheet, false, false)
	InteriorVisualUtils.add_box(bed_area, Vector3(6.68, 0.74, -3.10), Vector3(0.46, 0.16, 0.64), _m_bed_sheet, false, false)
	InteriorVisualUtils.add_box(bed_area, Vector3(6.46, 0.73, -3.55), Vector3(0.24, 0.14, 0.56), _m_cushion_gold, false, false)

	# Twin Bedside Nightstands + Warm Glowing Emissive Reading Lamps (both sides of bed!)
	for nz: float in [-2.18, -4.92]:
		InteriorVisualUtils.add_box(bed_area, Vector3(6.74, 0.30, nz), Vector3(0.56, 0.60, 0.56), _m_wood_mahogany, true, true)
		InteriorVisualUtils.add_box(bed_area, Vector3(6.45, 0.38, nz), Vector3(0.03, 0.22, 0.44), _m_wainscot, false, false)
		InteriorVisualUtils.add_box(bed_area, Vector3(6.43, 0.38, nz), Vector3(0.03, 0.03, 0.10), m_gold, false, false)
		InteriorVisualUtils.add_cyl(bed_area, Vector3(6.74, 0.72, nz), 0.055, 0.09, 0.24, m_gold, false, false, 12)
		InteriorVisualUtils.add_cyl(bed_area, Vector3(6.74, 0.93, nz), 0.13, 0.20, 0.24, _m_lamp_glow, false, false, 14)

	_register_interactable("sleep_bed", "[E] Nghỉ ngơi (Chọn 5 khung giờ)", Vector3(5.15, 0.80, -3.55), 2.8)
	_register_slot("sleep", "sleep", Vector3(4.35, 0.0, -3.55), -PI * 0.5)

	# 4-Door Teak Wardrobe slightly ajar showing hanging Ceremonial/Khaki/Camo/Striped uniforms!
	var ward := Node3D.new()
	ward.name = "Wardrobe4Outfits"
	ward.position = Vector3(6.92, 0.0, 2.65)
	bed_area.add_child(ward)

	# Hollow-front mahogany wardrobe cabinet shell (back, sides, top, base + recessed uniform interior!)
	InteriorVisualUtils.add_box(ward, Vector3(0.24, 1.18, 0.0), Vector3(0.32, 2.36, 2.34), _m_wood_mahogany, true, true, "WardrobeBody")
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 0.12, 0.0), Vector3(0.72, 0.24, 2.34), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 2.32, 0.0), Vector3(0.76, 0.14, 2.40), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 1.22, -1.14), Vector3(0.72, 2.22, 0.08), _m_wood_mahogany, true, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.08, 1.22,  1.14), Vector3(0.72, 2.22, 0.08), _m_wood_mahogany, true, true)
	# Warm illuminated wardrobe interior oak backing, top LED strip & chrome hanging rod
	InteriorVisualUtils.add_box(ward, Vector3(0.06, 1.24, 0.0), Vector3(0.04, 2.02, 2.18), _m_wood_oak, false, false)
	InteriorVisualUtils.add_box(ward, Vector3(-0.18, 2.22, 0.0), Vector3(0.06, 0.03, 2.00), _m_lamp_glow, false, false)
	var rod := InteriorVisualUtils.add_cyl(ward, Vector3(-0.16, 1.98, 0.0), 0.016, 0.016, 2.18, m_steel, false, false, 8)
	rod.rotation.x = PI * 0.5

	# 4 Distinct Sculpted Naval Uniforms hanging cleanly inside the recessed cabinet on brass hangers!
	var outfit_mats: Array[Material] = [m_white, m_khaki, m_camo, m_polo]
	for oi in range(4):
		var oz := -0.78 + float(oi) * 0.52
		# Brass coat hanger + tunic torso + trousers + gold epaulettes
		InteriorVisualUtils.add_box(ward, Vector3(-0.16, 1.92, oz), Vector3(0.03, 0.035, 0.36), m_gold, false, false)
		InteriorVisualUtils.add_box(ward, Vector3(-0.16, 1.54, oz), Vector3(0.14, 0.70, 0.34), outfit_mats[oi], false, false)
		InteriorVisualUtils.add_box(ward, Vector3(-0.16, 0.96, oz), Vector3(0.11, 0.46, 0.26), _m_bed_navy if oi == 0 else outfit_mats[oi], false, false)
		if oi <= 1:
			InteriorVisualUtils.add_box(ward, Vector3(-0.22, 1.85, oz - 0.11), Vector3(0.05, 0.03, 0.09), m_gold, false, false)
			InteriorVisualUtils.add_box(ward, Vector3(-0.22, 1.85, oz + 0.11), Vector3(0.05, 0.03, 0.09), m_gold, false, false)

	# 4 Teak Doors at front face (x = -0.44): outer 2 closed, center 2 swung gently OUTWARD (-X) revealing uniforms!
	InteriorVisualUtils.add_box(ward, Vector3(-0.44, 1.24, -0.84), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.47, 1.18, -0.62), Vector3(0.035, 0.22, 0.035), m_gold, false, false)
	InteriorVisualUtils.add_box(ward, Vector3(-0.44, 1.24,  0.84), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(ward, Vector3(-0.47, 1.18,  0.62), Vector3(0.035, 0.22, 0.035), m_gold, false, false)
	# Center-North door hinged at z = -0.56, leaf extends +Z, rot_y = -0.62 swings OUTWARD toward -X!
	var door_cn := Node3D.new()
	door_cn.position = Vector3(-0.44, 1.24, -0.56)
	door_cn.rotation.y = -0.62
	ward.add_child(door_cn)
	InteriorVisualUtils.add_box(door_cn, Vector3(0.0, 0.0, 0.27), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(door_cn, Vector3(-0.035, -0.06, 0.46), Vector3(0.035, 0.22, 0.035), m_gold, false, false)
	# Center-South door hinged at z = +0.56, leaf extends -Z, rot_y = +0.54 swings OUTWARD toward -X!
	var door_cs := Node3D.new()
	door_cs.position = Vector3(-0.44, 1.24, 0.56)
	door_cs.rotation.y = 0.54
	ward.add_child(door_cs)
	InteriorVisualUtils.add_box(door_cs, Vector3(0.0, 0.0, -0.27), Vector3(0.045, 2.02, 0.54), _m_wood_mahogany, false, true)
	InteriorVisualUtils.add_box(door_cs, Vector3(-0.035, -0.06, -0.46), Vector3(0.035, 0.22, 0.035), m_gold, false, false)

	_register_interactable("wardrobe_4_outfits", "[E] Thay Trang Phục (4 bộ)", Vector3(6.05, 1.20, 2.65), 2.7)


func _build_port_view_subviewport() -> void:
	# Lightweight 512x288 SubViewport sharing main World3D (own_world_3d = false) capturing REAL Naval Port on Layer 1!
	var vp := SubViewport.new()
	vp.name = "CommanderHomePortViewport"
	vp.size = PORT_VIEW_SIZE
	vp.own_world_3d = false
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.mesh_lod_threshold = 3.0
	vp.use_occlusion_culling = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	_port_vp = vp

	var cam := Camera3D.new()
	cam.name = "PortViewCamera"
	cam.cull_mask = 1 # Visual Layer 1 ONLY (island, Gerstner ocean, Kilo 636 HQ-182, CQ-01, CSB 8002, live sky!)
	cam.fov = 58.0
	cam.near = 0.25
	cam.far = 4500.0
	cam.current = true
	cam.transform = Transform3D(Basis.IDENTITY, PORT_CAM_BASE_POS).looking_at(PORT_CAM_BASE_TARGET, Vector3.UP)
	vp.add_child(cam)
	_port_cam = cam

	var wmat := StandardMaterial3D.new()
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.albedo_color = Color(0.95, 0.985, 1.0)
	wmat.albedo_texture = vp.get_texture()
	wmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_port_window_mat = wmat


func _bind_live_port_view_to_window(win_node: Node3D) -> void:
	if win_node == null or _port_window_mat == null:
		return
	var pane := win_node.get_node_or_null("WindowOceanBackdrop") as MeshInstance3D
	if pane == null:
		return
	pane.set_meta("no_batch", true)
	if pane.mesh is PrimitiveMesh:
		(pane.mesh as PrimitiveMesh).material = _port_window_mat
	else:
		pane.material_override = _port_window_mat
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_south_window_meshes.append(pane)


func _build_coastal_windows_and_decor() -> void:
	var decor := Node3D.new()
	decor.name = "CoastalWindowsAndDecor"
	add_child(decor)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Live Naval Port-View South Windows (+Z = +6.0, rot_y = PI so +Z faces North INTO room)
	# Backed by shared 512x288 SubViewport (Layer 1 real ocean, HQ-182, CQ-01, CSB 8002, live sky & weather!)
	var south_win_w := InteriorVisualUtils.add_scenic_window(
		decor,
		Vector3(-4.40, 1.92, ROOM_D * 0.5),
		PI,
		2.30,
		1.52,
		Color(0.92, 0.87, 0.78),
		0,
		true,
		true,
		true,
		_m_wood_mahogany
	)
	_bind_live_port_view_to_window(south_win_w)

	var south_win_e := InteriorVisualUtils.add_scenic_window(
		decor,
		Vector3(4.30, 1.92, ROOM_D * 0.5),
		PI,
		2.20,
		1.52,
		Color(0.92, 0.87, 0.78),
		0,
		true,
		true,
		true,
		_m_wood_mahogany
	)
	_bind_live_port_view_to_window(south_win_e)
	# West wall (-X = -7.5, rot_y = +PI*0.5 so +Z faces East INTO living room onto the rug!)
	InteriorVisualUtils.add_scenic_window(
		decor,
		Vector3(-ROOM_W * 0.5, 1.92, 0.65),
		PI * 0.5,
		2.10,
		1.52,
		Color(0.92, 0.87, 0.78),
		1,
		true,
		true,
		true,
		_m_wood_mahogany
	)
	# East Bedroom Window (+X = +7.5, rot_y = -PI*0.5 so +Z faces West INTO bedroom!)
	InteriorVisualUtils.add_scenic_window(
		decor,
		Vector3(ROOM_W * 0.5, 1.92, -0.45),
		-PI * 0.5,
		1.80,
		1.42,
		Color(0.88, 0.84, 0.76),
		0,
		true,
		true,
		true,
		_m_wood_mahogany
	)

	# Framed Painterly Truong Sa Sunrise Painting on Bedroom Partition West face (facing Living Room!)
	InteriorVisualUtils.add_framed_artwork(
		decor,
		Vector3(2.24, 2.02, -2.55),
		-PI * 0.5,
		Vector2(1.96, 0.98),
		"interiors/military/art_truong_sa_sunrise.png",
		m_gold,
		0.08
	)
	# Brass Naval Bulkhead Wall Clock beside painting
	var clk := InteriorVisualUtils.add_cyl(decor, Vector3(2.22, 2.52, -4.45), 0.24, 0.24, 0.06, m_gold, false, false, 18)
	clk.rotation.z = PI * 0.5
	var clk_face := InteriorVisualUtils.add_cyl(decor, Vector3(2.19, 2.52, -4.45), 0.20, 0.20, 0.02, m_white, false, false, 18)
	clk_face.rotation.z = PI * 0.5

	# Real Alpha-Cutout Tropical Indoor Plants (Bang Vuong foliage!)
	InteriorVisualUtils.add_potted_plant(decor, Vector3(-6.60, 0.0, 5.10), 1.05)
	InteriorVisualUtils.add_potted_plant(decor, Vector3( 1.45, 0.0, -5.25), 0.90)
