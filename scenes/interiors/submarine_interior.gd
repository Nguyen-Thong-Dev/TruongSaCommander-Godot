extends Node3D
class_name SubmarineInterior

## Walkable 5-Compartment Nuclear Submarine Interior ("Tàu Ngầm SSN-189 Bạch Đằng" — building_id: "submarine_interior")
## V2.0 Phase 4 Overhaul (52m x 4.8m x 2.9m, Metal iOS 60 FPS):
## - ZERO LightmapGI! Real shadow-casting bulkheads + compartment-isolated soft-shadow lighting
## - ZERO Cherenkov Blue light bleed into Galley (Khoang 4): solid shadow-casting bulkheads & door panels +
##   strictly range-clamped shadow-casting PWR OmniLight3D inside z in [-25, -16.5]
## - FIXED all 4 Watertight Sliding Bulkhead Doors (z = +15.5, +4.5, -5.5, -15.5):
##   * Dedicated recessed pocket gap (+0.185m Z offset + shroud + tracks) -> ZERO Z-fighting!
##   * Anti-Trap Player Safety Check (< 0.75m from BULKHEAD_Z refuses close with clear Vietnamese toast!)
## - Non-slip perforated steel grating deck (art_steel_grating.png), color-coded pressurized piping
##   (yellow/red/blue/steel), sculpted red rotary handwheel valves, illuminated pressure gauge dials,
##   detailed Torpedo Bay, CIC Periscope/Helm/Live Sonar, mahogany Captain's Cabin, stainless Galley & PWR Core!

const HULL_W: float = 4.80
const HULL_H: float = 2.90
const Z_BOW: float = 25.20
const Z_STERN: float = -26.40
const SCREEN_REDRAW_INTERVAL: float = 0.10 # ~10 Hz Metal throttle

const BULKHEAD_Z: Array[float] = [15.5, 4.5, -5.5, -15.5]
const BULKHEAD_LABELS: Array[String] = [
	"Khoang Ngư Lôi ↔ Phòng CIC",
	"Phòng CIC ↔ Khoang Thuyền Trưởng",
	"Khoang Thuyền Trưởng ↔ Bếp Tàu Ngầm",
	"Bếp Tàu Ngầm ↔ Khoang Lò PWR",
]

var _building_id: String = "submarine_interior"
var _building_name: String = "Tàu Ngầm Hạt Nhân SSN-189 Bạch Đằng"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _cic_canvas: Control = null
var _cherenkov_core_mat: StandardMaterial3D = null
var _anim_t: float = 0.0
var _redraw_accum: float = 0.0

# 4 Animated Watertight Bulkhead Doors (start OPEN = true so player walks all 5 compartments freely!)
var _door_open: Array[bool] = [true, true, true, true]
var _door_slide: Array[float] = [1.0, 1.0, 1.0, 1.0] # 1.0 = open, 0.0 = closed
var _door_panels: Array[Node3D] = []
var _door_colliders: Array[CollisionShape3D] = []
var _door_lamp_mats: Array[StandardMaterial3D] = []

var _m_deck_grating: StandardMaterial3D = null
var _m_hull_wall: StandardMaterial3D = null
var _m_hull_rib: StandardMaterial3D = null
var _m_bulkhead: StandardMaterial3D = null
var _m_door_panel: StandardMaterial3D = null
var _m_torpedo_green: StandardMaterial3D = null
var _m_brass: StandardMaterial3D = null
var _m_stainless: StandardMaterial3D = null
var _m_pipe_yellow: StandardMaterial3D = null
var _m_pipe_red: StandardMaterial3D = null
var _m_pipe_blue: StandardMaterial3D = null
var _m_gauge_glow: StandardMaterial3D = null
var _m_wood_cabin: StandardMaterial3D = null
var _m_bed_white: StandardMaterial3D = null
var _m_bed_navy: StandardMaterial3D = null
var _m_vinyl_blue: StandardMaterial3D = null
var _m_hazard_yellow: StandardMaterial3D = null
var _m_glass_shield: StandardMaterial3D = null
var _m_tube_lamp: StandardMaterial3D = null
var _m_cabin_lamp: StandardMaterial3D = null
var _m_cherenkov_water: StandardMaterial3D = null


class SubCICSonarCanvas extends Control:
	var clock_str: String = "06:45"
	var sub_pos: Vector2 = Vector2(68.0, 18.0)
	var sweep_t: float = 0.0

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.01, 0.06, 0.10))
		draw_rect(Rect2(4, 4, sz.x - 8, sz.y - 8), Color(0.14, 0.72, 0.90), false, 2.0)

		draw_rect(Rect2(8, 8, sz.x - 16, 30), Color(0.04, 0.20, 0.32))
		draw_string(font, Vector2(16, 28), "SSN-189 BACH DANG · CIC SONAR & CHIEU SAU", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.38, 0.96, 1.0))
		draw_string(font, Vector2(sz.x - 62, 28), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.92, 0.50))

		var sc := Vector2(126.0, 142.0)
		var sr := 76.0
		draw_circle(sc, sr, Color(0.01, 0.09, 0.08))
		for ri in range(1, 4):
			draw_arc(sc, sr * (float(ri) / 3.0), 0.0, TAU, 36, Color(0.10, 0.56, 0.42, 0.65), 1.3)
		var ang := fposmod(sweep_t * 1.4, TAU)
		for ti in range(7):
			var a := ang - float(ti) * 0.07
			var al := (1.0 - float(ti) / 7.0) * 0.30
			draw_line(sc, sc + Vector2(cos(a), sin(a)) * sr, Color(0.16, 0.98, 0.64, al), 3.0)
		draw_line(sc, sc + Vector2(cos(ang), sin(ang)) * sr, Color(0.45, 1.0, 0.80), 2.0)
		draw_circle(sc + Vector2(36.0, -28.0), 4.0, Color(0.28, 1.0, 0.58))
		draw_circle(sc + Vector2(-42.0, 22.0), 4.0, Color(1.0, 0.80, 0.25))

		draw_string(font, Vector2(226, 70), "VI TRI : X=%.1f  Z=%.1f" % [sub_pos.x, sub_pos.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.84, 0.96, 1.0))
		draw_string(font, Vector2(226, 94), "DO SAU : 0.0 m  [NOI CAU CANG]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.34, 0.96, 1.0))
		draw_string(font, Vector2(226, 118), "LO PWR : 98.4%  [CHERENKOV ON DINH]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.28, 0.78, 1.0))
		draw_string(font, Vector2(226, 142), "ONG NGU LOI 1-4 : SAN SANG", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.32, 1.0, 0.52))
		draw_string(font, Vector2(226, 166), "AP SUAT KHOANG  : 1.01 ATM (BINH THUONG)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.76, 0.90, 0.96))

		var bx := 226.0
		for i in range(18):
			var bh := 8.0 + absf(sin(sweep_t * 4.2 + float(i) * 0.55)) * 28.0
			draw_rect(Rect2(bx + float(i) * 14.5, 226.0 - bh, 10.0, bh), Color(0.14, 0.84, 0.96, 0.85))


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_lighting_and_environment()
	_build_pressure_hull_shell()
	_build_four_watertight_bulkhead_doors()
	_build_compartment_1_torpedo_bay()
	_build_compartment_2_cic_and_exit()
	_build_compartment_3_captain_quarters()
	_build_compartment_4_galley()
	_build_compartment_5_pwr_reactor()
	_update_cic_screen()


func _process(delta: float) -> void:
	_anim_t += delta

	# Smoothly animate the 4 Watertight Bulkhead Sliding Doors & colliders (with mid-slide safety guard!)
	for i in range(4):
		var target := 1.0 if _door_open[i] else 0.0
		var cur := _door_slide[i]
		if not is_equal_approx(cur, target):
			# Safety guard: if player steps into doorway while door is sliding shut, reopen safely!
			if not _door_open[i] and cur <= 0.55 and _is_player_in_doorway(i):
				_door_open[i] = true
				_set_door_lamp_state(i, true)
				target = 1.0
			cur = move_toward(cur, target, delta * 2.2)
			_door_slide[i] = cur
			if i < _door_panels.size() and _door_panels[i] != null:
				# Closed x = 0.0; Open slides cleanly into Starboard recessed pocket x = +1.56m
				_door_panels[i].position.x = lerpf(0.0, 1.56, cur)
			if i < _door_colliders.size() and _door_colliders[i] != null:
				_door_colliders[i].disabled = (cur > 0.35)

	# Subtle organic pulse on authentic Cherenkov Blue PWR Reactor Core
	if _cherenkov_core_mat != null:
		_cherenkov_core_mat.emission_energy_multiplier = 3.2 + sin(_anim_t * 2.4) * 0.45

	_redraw_accum += delta
	if _redraw_accum >= SCREEN_REDRAW_INTERVAL:
		_redraw_accum = 0.0
		_update_cic_screen()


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
	return Transform3D(Basis(Vector3.UP, PI + 0.08), Vector3(0.0, 0.08, 7.60))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func _is_player_in_doorway(door_idx: int) -> bool:
	var tree := get_tree()
	if tree == null or door_idx < 0 or door_idx >= BULKHEAD_Z.size():
		return false
	var players := tree.get_nodes_in_group("player")
	for node in players:
		if node is Node3D:
			var p_local := to_local((node as Node3D).global_position)
			if absf(p_local.z - BULKHEAD_Z[door_idx]) < 0.75:
				return true
	return false


func _set_door_lamp_state(idx: int, is_open: bool) -> void:
	if idx < _door_lamp_mats.size() and _door_lamp_mats[idx] != null:
		if is_open:
			_door_lamp_mats[idx].albedo_color = Color(0.18, 0.96, 0.46)
			_door_lamp_mats[idx].emission = Color(0.16, 1.0, 0.44)
		else:
			_door_lamp_mats[idx].albedo_color = Color(0.98, 0.24, 0.16)
			_door_lamp_mats[idx].emission = Color(1.0, 0.22, 0.14)


func trigger_room_interact(action_id: String) -> Dictionary:
	if action_id.begins_with("watertight_door_"):
		var num := int(action_id.trim_prefix("watertight_door_"))
		var idx := num - 1
		if idx >= 0 and idx < 4:
			# Anti-Trap Player Safety Check before closing watertight bulkhead door!
			if _door_open[idx] and _is_player_in_doorway(idx):
				return {
					"toast": "Hãy bước qua ngưỡng cửa kín nước trước khi đóng!",
					"modal": "",
					"stamina_delta": 0.0,
					"buff_name": "",
					"portal_target": "",
				}
			_door_open[idx] = not _door_open[idx]
			_set_door_lamp_state(idx, _door_open[idx])
			var state_vi := "MỞ" if _door_open[idx] else "ĐÓNG KÍN NƯỚC"
			return {
				"toast": "Cửa Kín Nước #%d (%s): Đã %s!" % [num, BULKHEAD_LABELS[idx], state_vi],
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}

	match action_id:
		"exit_to_island":
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"cic_status":
			return {
				"toast": "CIC SSN-189 Bạch Đằng · 4 ống ngư lôi sẵn sàng · Lò PWR 98.4% · Kính tiềm vọng & Sonar chủ động hoạt động tốt!",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"sleep_bed":
			return {
				"toast": "Chọn khung giờ nghỉ ngơi tại Khoang Thuyền Trưởng SSN-189...",
				"modal": "sleep_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"wardrobe_4_outfits":
			return {
				"toast": "Mở Tủ 4 Trang Phục Sĩ Quan Tàu Ngầm...",
				"modal": "outfit_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"cook_meal":
			return {
				"toast": "Thưởng thức bữa ăn nóng hổi tại Bếp Tàu Ngầm SSN-189! (+40 Thể lực)",
				"modal": "",
				"stamina_delta": 40.0,
				"buff_name": "Bữa ăn Thủy thủ SSN-189 (+10% Thể lực)",
				"portal_target": "",
			}
		"reactor_check":
			return {
				"toast": "Lò Phản Ứng Hạt Nhân PWR SSN-189: Công suất 98.4% · Hiệu ứng Cherenkov xanh lam ổn định · An toàn bức xạ 100%!",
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
	# Perforated non-slip diamond-plate submarine steel deck grating!
	_m_deck_grating = StandardMaterial3D.new()
	_m_deck_grating.albedo_color = Color(0.96, 0.98, 1.0)
	_m_deck_grating.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_steel_grating.png")
	_m_deck_grating.metallic = 0.36
	_m_deck_grating.roughness = 0.44
	_m_deck_grating.uv1_triplanar = true
	_m_deck_grating.uv1_scale = Vector3(0.85, 0.85, 0.85)
	_m_deck_grating.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var steel_nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if steel_nrm != null:
		_m_deck_grating.normal_enabled = true
		_m_deck_grating.normal_texture = steel_nrm
		_m_deck_grating.normal_scale = 0.45

	_m_hull_wall = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.76, 0.82, 0.88), Vector3(0.45, 0.45, 0.45), 0.72, 0.62, 0.24)
	_m_hull_rib = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.56, 0.63, 0.70), Vector3(0.55, 0.55, 0.55), 0.65, 0.48, 0.38)
	_m_bulkhead = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.68, 0.75, 0.82), Vector3(0.48, 0.48, 0.48), 0.68, 0.52, 0.30)
	_m_door_panel = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.74, 0.80, 0.86), Vector3(0.60, 0.60, 0.60), 0.60, 0.44, 0.34)
	_m_torpedo_green = InteriorVisualUtils.make_pbr_mat("naval_steel", Color(0.30, 0.64, 0.38), Vector3(0.75, 0.75, 0.75), 0.40, 0.36, 0.32)
	_m_brass = WorldBuilderUtils.get_mat("gold")
	_m_stainless = WorldBuilderUtils.get_mat("stainless")
	_m_wood_cabin = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.76, 0.58, 0.42), Vector3(0.55, 0.55, 0.55), 0.58, 0.52)
	_m_bed_white = InteriorVisualUtils.make_fabric_mat(Color(0.95, 0.96, 0.97), 0.88)
	_m_bed_navy = InteriorVisualUtils.make_fabric_mat(Color(0.12, 0.24, 0.42), 0.86)
	_m_vinyl_blue = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.16, 0.38, 0.58), Vector3(1.4, 1.4, 1.4), 0.14, 0.48)
	_m_hazard_yellow = WorldBuilderUtils.get_mat("yellow_paint")

	# Color-coded submarine pressurized pipes & red handwheel valves
	_m_pipe_yellow = StandardMaterial3D.new()
	_m_pipe_yellow.albedo_color = Color(0.90, 0.70, 0.14)
	_m_pipe_yellow.roughness = 0.36
	_m_pipe_yellow.metallic = 0.40

	_m_pipe_red = StandardMaterial3D.new()
	_m_pipe_red.albedo_color = Color(0.84, 0.14, 0.12)
	_m_pipe_red.roughness = 0.34
	_m_pipe_red.metallic = 0.35

	_m_pipe_blue = StandardMaterial3D.new()
	_m_pipe_blue.albedo_color = Color(0.16, 0.48, 0.78)
	_m_pipe_blue.roughness = 0.36
	_m_pipe_blue.metallic = 0.42

	_m_gauge_glow = InteriorVisualUtils.make_emissive_mat(Color(0.92, 0.98, 0.94), Color(0.72, 0.96, 0.88), 1.45)

	_m_glass_shield = StandardMaterial3D.new()
	_m_glass_shield.albedo_color = Color(0.42, 0.82, 0.98, 0.20)
	_m_glass_shield.roughness = 0.06
	_m_glass_shield.metallic = 0.16
	_m_glass_shield.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_tube_lamp = InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.99, 1.0), Color(0.90, 0.97, 1.0), 2.4)
	_m_cabin_lamp = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.95, 0.82), Color(1.0, 0.86, 0.56), 2.3)

	# Authentic Cherenkov Blue (#1898ff) Reactor Core Emissive Material!
	_cherenkov_core_mat = StandardMaterial3D.new()
	_cherenkov_core_mat.albedo_color = Color(0.10, 0.60, 1.0)
	_cherenkov_core_mat.emission_enabled = true
	_cherenkov_core_mat.emission = Color(0.094, 0.596, 1.0) # Exact #1898ff
	_cherenkov_core_mat.emission_energy_multiplier = 3.2

	_m_cherenkov_water = StandardMaterial3D.new()
	_m_cherenkov_water.albedo_color = Color(0.04, 0.26, 0.58, 0.48)
	_m_cherenkov_water.emission_enabled = true
	_m_cherenkov_water.emission = Color(0.08, 0.48, 0.94)
	_m_cherenkov_water.emission_energy_multiplier = 1.25
	_m_cherenkov_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _add_red_handwheel_valve(parent: Node3D, pos: Vector3, rot_euler: Vector3 = Vector3.ZERO, wheel_r: float = 0.11) -> void:
	var v := Node3D.new()
	v.position = pos
	v.rotation = rot_euler
	parent.add_child(v)
	# Valve stem
	InteriorVisualUtils.add_cyl(v, Vector3(0.0, 0.0, -0.04), 0.018, 0.024, 0.09, _m_brass, false, false, 8).rotation.x = PI * 0.5
	# Sculpted red torus handwheel + crossed spokes
	var tm := TorusMesh.new()
	tm.inner_radius = wheel_r * 0.72
	tm.outer_radius = wheel_r
	tm.rings = 12
	tm.ring_segments = 8
	tm.material = _m_pipe_red
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.rotation.x = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	v.add_child(mi)
	InteriorVisualUtils.add_box(v, Vector3.ZERO, Vector3(wheel_r * 1.7, 0.022, 0.018), _m_pipe_red, false, false)
	InteriorVisualUtils.add_box(v, Vector3.ZERO, Vector3(0.022, wheel_r * 1.7, 0.018), _m_pipe_red, false, false)


func _add_pressure_gauge(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot_y
	parent.add_child(g)
	InteriorVisualUtils.add_cyl(g, Vector3(0.0, 0.0, 0.02), 0.10, 0.105, 0.04, _m_brass, false, false, 14).rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(g, Vector3(0.0, 0.0, 0.042), 0.082, 0.082, 0.012, _m_gauge_glow, false, false, 14).rotation.x = PI * 0.5
	var needle := InteriorVisualUtils.add_box(g, Vector3(0.015, 0.015, 0.052), Vector3(0.012, 0.068, 0.008), _m_pipe_red, false, false)
	needle.rotation.z = -0.58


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
	# Atmospheric pressure-hull interior environment with crisp Cherenkov & console Bloom (ZERO LightmapGI!)
	InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.04, 0.06, 0.09),
		Color(0.52, 0.60, 0.68),
		0.32,
		0.52,
		0.14
	)

	# STRICTLY SEALED PER-COMPARTMENT LIGHTING (ZERO Cherenkov Blue Bleed into Galley!)
	# Comp 1 (Torpedo Bay, z in [+15.5, +25.2]): Crisp naval steel fill light
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 2.48, 20.40),
		Color(0.86, 0.95, 1.0),
		1.95,
		10.0,
		1.25
	)
	# Comp 2 (CIC Command, z in [+4.5, +15.5]): Primary soft-shadow tactical light (+25% for sharp steel/pipes!)
	InteriorVisualUtils.add_shadow_omni_light(
		self,
		Vector3(0.0, 2.48, 10.40),
		Color(0.82, 0.95, 1.0),
		2.45,
		10.8,
		2.0,
		1.18
	)
	# Comp 3 (Captain Quarters, z in [-5.5, +4.5]): Warm cozy teak cabin light (+25%)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 2.48, -0.50),
		Color(1.0, 0.90, 0.74),
		2.05,
		9.6,
		1.22
	)
	# Comp 4 (Submarine Galley, z in [-15.5, -5.5]): Bright warm stainless galley light (+25%, ZERO Cherenkov bleed!)
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 2.48, -10.50),
		Color(1.0, 0.95, 0.85),
		2.35,
		9.2,
		1.26
	)
	# Comp 5 (PWR Nuclear Reactor, z in [-26.4, -15.5]):
	# Dedicated SHADOW-CASTING Cherenkov Blue (#1898ff) OmniLight3D strictly inside z in [-25, -16.5]
	# with tight range 7.8m + shadow_enabled=true so ZERO blue light bleeds across Bulkhead #4 (z = -15.5) into Galley!
	InteriorVisualUtils.add_shadow_omni_light(
		self,
		Vector3(0.0, 2.08, -22.35),
		Color(0.094, 0.596, 1.0),
		2.55,
		7.8,
		2.0,
		1.42
	)
	# Short-range inner containment pool glow strictly inside reactor tank
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(0.0, 1.60, -24.60),
		Color(0.094, 0.596, 1.0),
		1.55,
		4.4,
		1.30
	)


func _build_pressure_hull_shell() -> void:
	var shell := Node3D.new()
	shell.name = "PressureHullShell"
	add_child(shell)

	var total_len := Z_BOW - Z_STERN # 51.6m
	var mid_z := (Z_BOW + Z_STERN) * 0.5
	var hw := HULL_W * 0.5 # 2.40m
	var wt := 0.36

	# Sealed Non-Slip Perforated Steel Grating Deck Floor strictly at Y = 0.0 (cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, mid_z), Vector3(HULL_W + wt * 2.0, 0.40, total_len + wt * 2.0), _m_deck_grating, true, false, "SubDeckFloor")
	# Subtle center walkway safety border stripes
	InteriorVisualUtils.add_box(shell, Vector3(-0.72, 0.006, mid_z), Vector3(0.05, 0.010, total_len - 1.2), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 0.72, 0.006, mid_z), Vector3(0.05, 0.010, total_len - 1.2), _m_hazard_yellow, false, false)
	# Sealed Upper Pressure Ceiling at Y = HULL_H (2.90m, cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, HULL_H + 0.18, mid_z), Vector3(HULL_W + wt * 2.0, 0.36, total_len + wt * 2.0), _m_hull_rib, true, false, "SubCeiling")

	# Port & Starboard Sealed Shadow-Casting Pressure Hull Side Walls + Bow & Stern End Bulkheads
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, HULL_H * 0.5, mid_z), Vector3(wt, HULL_H, total_len + wt * 2.0), _m_hull_wall, true, true, "HullPort")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, HULL_H * 0.5, mid_z), Vector3(wt, HULL_H, total_len + wt * 2.0), _m_hull_wall, true, true, "HullStarboard")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, HULL_H * 0.5, Z_BOW + wt * 0.5), Vector3(HULL_W + wt * 2.0, HULL_H, wt), _m_bulkhead, true, true, "HullBow")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, HULL_H * 0.5, Z_STERN - wt * 0.5), Vector3(HULL_W + wt * 2.0, HULL_H, wt), _m_bulkhead, true, true, "HullStern")

	# Curved-Feel Chamfered Upper Pressure Haunches + Color-Coded Pressurized Piping Runs!
	for side_x: float in [-1.0, 1.0]:
		var haunch := InteriorVisualUtils.add_box(shell, Vector3(side_x * 2.05, 2.52, mid_z), Vector3(0.86, 0.16, total_len), _m_hull_wall, false, true)
		haunch.rotation.z = side_x * 0.65
		# Triple parallel color-coded pressurized overhead pipes (Yellow air, Red hydraulic, Blue/Steel coolant)
		InteriorVisualUtils.add_cyl(shell, Vector3(side_x * 1.48, 2.68, mid_z), 0.055, 0.055, total_len - 0.6, _m_pipe_yellow if side_x < 0.0 else _m_stainless, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(shell, Vector3(side_x * 1.28, 2.74, mid_z), 0.042, 0.042, total_len - 0.6, _m_pipe_red if side_x < 0.0 else _m_pipe_blue, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(shell, Vector3(side_x * 1.66, 2.56, mid_z), 0.036, 0.036, total_len - 0.6, _m_pipe_blue if side_x < 0.0 else _m_pipe_yellow, false, false, 8).rotation.x = PI * 0.5

	# Structural Curved Pressure Hull Ribs every 2.6m + Overhead Emissive Compartment Lamps
	var rib_z := Z_STERN + 1.4
	var lamp_idx := 0
	while rib_z < Z_BOW - 0.8:
		var near_bh := false
		for bz: float in BULKHEAD_Z:
			if absf(rib_z - bz) < 0.85:
				near_bh = true
				break
		if not near_bh:
			InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.07, 1.32, rib_z), Vector3(0.14, 2.58, 0.16), _m_hull_rib, false, true)
			InteriorVisualUtils.add_box(shell, Vector3( hw - 0.07, 1.32, rib_z), Vector3(0.14, 2.58, 0.16), _m_hull_rib, false, true)
			InteriorVisualUtils.add_box(shell, Vector3(0.0, HULL_H - 0.07, rib_z), Vector3(3.40, 0.14, 0.16), _m_hull_rib, false, true)
			for side_x: float in [-1.0, 1.0]:
				var brace := InteriorVisualUtils.add_box(shell, Vector3(side_x * 1.98, 2.48, rib_z), Vector3(0.92, 0.14, 0.16), _m_hull_rib, false, true)
				brace.rotation.z = side_x * 0.65
			if lamp_idx % 2 == 0:
				var lamp_m: Material = _cherenkov_core_mat if rib_z < -16.0 else (_m_cabin_lamp if (rib_z > -15.5 and rib_z < 4.5) else _m_tube_lamp)
				InteriorVisualUtils.add_box(shell, Vector3(0.0, HULL_H - 0.16, rib_z + 1.20), Vector3(0.18, 0.055, 1.15), lamp_m, false, false)
			lamp_idx += 1
		rib_z += 2.6

	# Red Rotary Handwheel Valves & Illuminated Pressure Gauges mounted along hull pipe manifolds
	var valve_z_list: Array[float] = [21.6, 17.6, 13.0, 6.8, -7.8, -13.2, -17.8, -21.8]
	for vz: float in valve_z_list:
		var side_x := -1.0 if int(absf(vz)) % 2 == 0 else 1.0
		var wx := side_x * (hw - 0.14)
		# Vertical riser pipe + red handwheel valve + illuminated pressure gauge
		InteriorVisualUtils.add_cyl(shell, Vector3(wx, 1.55, vz), 0.032, 0.032, 2.15, _m_pipe_blue if side_x > 0.0 else _m_pipe_yellow, false, false, 8)
		_add_red_handwheel_valve(shell, Vector3(wx - side_x * 0.08, 1.42, vz), Vector3(0.0, -side_x * PI * 0.5, 0.0), 0.115)
		_add_pressure_gauge(shell, Vector3(wx - side_x * 0.02, 1.82, vz + 0.34), -side_x * PI * 0.5)


func _build_four_watertight_bulkhead_doors() -> void:
	# 4 Solid Shadow-Casting Watertight Bulkheads at z = +15.5, +4.5, -5.5, -15.5
	# Door panel rides cleanly at z_local = +0.185 inside a recessed steel pocket (+0.020m clear gap -> ZERO Z-fighting!)
	var doors_root := Node3D.new()
	doors_root.name = "WatertightBulkheadDoors"
	add_child(doors_root)

	for i in range(4):
		var bz: float = BULKHEAD_Z[i]
		var bh := Node3D.new()
		bh.name = "WatertightBulkhead_%d" % (i + 1)
		bh.position = Vector3(0.0, 0.0, bz)
		doors_root.add_child(bh)

		# Solid Shadow-Casting Bulkhead Walls (z in [-0.12, +0.12]) — seals light between compartments!
		InteriorVisualUtils.add_box(bh, Vector3(-1.60, HULL_H * 0.5, 0.0), Vector3(1.64, HULL_H, 0.24), _m_bulkhead, true, true)
		InteriorVisualUtils.add_box(bh, Vector3( 1.60, HULL_H * 0.5, 0.0), Vector3(1.64, HULL_H, 0.24), _m_bulkhead, true, true)
		InteriorVisualUtils.add_box(bh, Vector3( 0.00, 2.54, 0.0), Vector3(1.62, 0.72, 0.24), _m_bulkhead, true, true)

		# Recessed Pocket Shroud on Starboard (+X) face at z = +0.255 covering the open door panel cleanly!
		InteriorVisualUtils.add_box(bh, Vector3(1.60, 1.12, 0.265), Vector3(1.56, 2.24, 0.045), _m_hull_rib, true, true)
		# Upper & Lower Steel Sliding Door Guide Track Rails at z = +0.185
		InteriorVisualUtils.add_box(bh, Vector3(0.78, 2.23, 0.185), Vector3(3.16, 0.08, 0.14), _m_hull_rib, false, true)
		InteriorVisualUtils.add_box(bh, Vector3(0.78, 0.012, 0.185), Vector3(3.16, 0.024, 0.12), _m_hull_rib, false, false)

		# Yellow-Black Naval Safety Door Frame Trim (no raised snagging threshold lip!)
		InteriorVisualUtils.add_box(bh, Vector3(-0.79, 1.09, 0.0), Vector3(0.08, 2.18, 0.28), _m_hazard_yellow, false, false)
		InteriorVisualUtils.add_box(bh, Vector3( 0.79, 1.09, 0.0), Vector3(0.08, 2.18, 0.28), _m_hazard_yellow, false, false)
		InteriorVisualUtils.add_box(bh, Vector3( 0.00, 2.20, 0.0), Vector3(1.66, 0.08, 0.28), _m_hazard_yellow, false, false)

		# Illuminated Pressure Gauge mounted beside each bulkhead door
		_add_pressure_gauge(bh, Vector3(-1.12, 1.68,  0.13), 0.0)
		_add_pressure_gauge(bh, Vector3(-1.12, 1.68, -0.13), PI)

		# Open/Closed Emissive Status Lamp above bulkhead on both sides
		var lamp_mat := InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.96, 0.46), Color(0.16, 1.0, 0.44), 2.4)
		_door_lamp_mats.append(lamp_mat)
		InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.44,  0.145), Vector3(0.38, 0.10, 0.045), lamp_mat, false, false)
		InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.44, -0.145), Vector3(0.38, 0.10, 0.045), lamp_mat, false, false)

		# Animated Sliding Armored Door Panel cleanly offset at z = +0.185 (thickness 0.09 -> [+0.140..+0.230], ZERO Z-fight!)
		var panel_body := StaticBody3D.new()
		panel_body.name = "SlidingDoorPanel_%d" % (i + 1)
		panel_body.position = Vector3(1.56, 1.09, 0.185) # Starts OPEN cleanly tucked inside pocket!
		panel_body.collision_layer = 1
		panel_body.collision_mask = 0
		bh.add_child(panel_body)

		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3(1.54, 2.14, 0.09)
		p_mesh.material = _m_door_panel
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = p_mesh
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON # Seals compartment light when closed!
		panel_body.add_child(p_mi)

		# Flush Armored Viewport Glass & Recessed Brass Locking Wheel (depth 0.105 stays strictly inside [+0.132..+0.238]!)
		InteriorVisualUtils.add_cyl(panel_body, Vector3(0.0, 0.46, 0.0), 0.21, 0.21, 0.105, _m_glass_shield, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(panel_body, Vector3(-0.38, -0.05, 0.0), 0.16, 0.16, 0.115, _m_brass, false, false, 12).rotation.x = PI * 0.5

		var p_col := CollisionShape3D.new()
		var p_shape := BoxShape3D.new()
		p_shape.size = Vector3(1.54, 2.14, 0.18)
		p_col.shape = p_shape
		p_col.disabled = true # Disabled while OPEN so player walks through seamlessly!
		panel_body.add_child(p_col)

		_door_panels.append(panel_body)
		_door_colliders.append(p_col)

		_register_interactable(
			"watertight_door_%d" % (i + 1),
			"[E] 🚪 Đóng / Mở Cửa Kín Nước #%d" % (i + 1),
			Vector3(0.0, 1.20, bz),
			2.35
		)


func _build_compartment_1_torpedo_bay() -> void:
	# Khoang Ngư Lôi (z: +16..+25): 4 Bow Torpedo Tubes + Breech Latches + Spare 533mm Green Torpedoes
	var bay := Node3D.new()
	bay.name = "Compartment1_TorpedoBay"
	add_child(bay)

	var m_red := WorldBuilderUtils.get_mat("beacon_red")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")

	# 4 Bow Torpedo Tube Breeches embedded into forward bulkhead (z = +24.80)
	var tube_pts: Array[Vector2] = [
		Vector2(-0.88, 0.96), Vector2(0.88, 0.96),
		Vector2(-0.88, 1.92), Vector2(0.88, 1.92),
	]
	for tp: Vector2 in tube_pts:
		InteriorVisualUtils.add_cyl(bay, Vector3(tp.x, tp.y, 24.78), 0.39, 0.41, 0.85, _m_hull_rib, true, true, 16).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(bay, Vector3(tp.x, tp.y, 24.30), 0.35, 0.35, 0.10, _m_door_panel, false, true, 16).rotation.x = PI * 0.5
		# Breech locking latch bar + sculpted red/brass handwheel + pressure gauge
		InteriorVisualUtils.add_box(bay, Vector3(tp.x, tp.y, 24.22), Vector3(0.56, 0.06, 0.05), _m_brass, false, false)
		_add_red_handwheel_valve(bay, Vector3(tp.x, tp.y, 24.14), Vector3(0.0, PI, 0.0), 0.13)
		InteriorVisualUtils.add_box(bay, Vector3(tp.x + 0.38, tp.y + 0.24, 24.42), Vector3(0.07, 0.07, 0.05), m_green, false, false)
		InteriorVisualUtils.add_box(bay, Vector3(tp.x + 0.38, tp.y + 0.14, 24.42), Vector3(0.07, 0.07, 0.05), m_red, false, false)
	# Overhead torpedo loading gantry rail
	InteriorVisualUtils.add_box(bay, Vector3(0.0, 2.66, 20.6), Vector3(0.16, 0.12, 8.2), _m_hazard_yellow, false, true)

	# Spare 533mm Green Torpedoes on Port & Starboard Hydraulic Racks (2.4m wide central aisle!)
	for side_x: float in [-1.0, 1.0]:
		var rx: float = side_x * 1.76
		for cz: float in [18.2, 20.6, 22.8]:
			InteriorVisualUtils.add_box(bay, Vector3(rx, 0.78, cz), Vector3(0.92, 1.56, 0.14), _m_hull_rib, true, true)
		for ty: float in [0.76, 1.58]:
			InteriorVisualUtils.add_cyl(bay, Vector3(rx, ty, 20.5), 0.26, 0.26, 4.90, _m_torpedo_green, false, true, 14).rotation.x = PI * 0.5
			var nose := MeshInstance3D.new()
			var ns := SphereMesh.new()
			ns.radius = 0.26
			ns.height = 0.52
			ns.material = _m_brass
			nose.mesh = ns
			nose.position = Vector3(rx, ty, 22.95)
			nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bay.add_child(nose)
			InteriorVisualUtils.add_box(bay, Vector3(rx, ty, 17.98), Vector3(0.44, 0.04, 0.22), _m_brass, false, false)
			InteriorVisualUtils.add_box(bay, Vector3(rx, ty, 17.98), Vector3(0.04, 0.44, 0.22), _m_brass, false, false)

	_register_slot("torpedo_bay", "inspect_torpedoes", Vector3(0.0, 0.0, 20.2), PI)


func _build_compartment_2_cic_and_exit() -> void:
	# Phòng Chỉ Huy CIC (z: +5..+15): Live SubViewport Sonar Console, Periscope Well, Helm Chairs & Conning Tower Exit!
	var cic := Node3D.new()
	cic.name = "Compartment2_CIC"
	add_child(cic)

	# SpawnPoint faces forward (+Z, slightly angled +4.5 deg toward glowing Starboard Sonar console & Periscope!)
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 7.60)
	_spawn_point.rotation = Vector3(0.0, PI + 0.08, 0.0)
	add_child(_spawn_point)

	# Live CIC Tactical Sonar & Depth SubViewport (512x256, throttled 10 Hz)
	var vp := SubViewport.new()
	vp.name = "SubCICSonarViewport"
	vp.size = Vector2i(512, 256)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(vp)

	var canvas := SubCICSonarCanvas.new()
	canvas.size = Vector2(512.0, 256.0)
	vp.add_child(canvas)
	_cic_canvas = canvas

	# Starboard CIC Tactical Sonar/Depth Console Bank (x = +1.96, z = +10.5)
	InteriorVisualUtils.add_box(cic, Vector3(1.98, 0.52, 10.50), Vector3(0.76, 1.04, 3.24), _m_hull_rib, true, true, "CICStarboardConsole")
	InteriorVisualUtils.add_box(cic, Vector3(2.10, 1.56, 10.50), Vector3(0.50, 1.12, 3.24), _m_bulkhead, true, true)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.albedo_texture = vp.get_texture()
	scr_mat.emission_enabled = true
	scr_mat.emission_texture = vp.get_texture()
	scr_mat.emission_energy_multiplier = 1.40
	scr_mat.roughness = 0.16
	var qm := QuadMesh.new()
	qm.size = Vector2(1.92, 0.94)
	qm.material = scr_mat
	var smi := MeshInstance3D.new()
	smi.mesh = qm
	smi.position = Vector3(1.83, 1.56, 10.50)
	smi.rotation.y = -PI * 0.5 # Faces -X into CIC!
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cic.add_child(smi)

	# Illuminated East Sea Strategic Chart mounted Starboard-Aft in CIC (z = +7.3)
	InteriorVisualUtils.add_framed_artwork(
		cic,
		Vector3(HULL_W * 0.5 - 0.08, 1.62, 7.25),
		-PI * 0.5,
		Vector2(2.05, 1.02),
		"interiors/military/art_tactical_east_sea_map.png",
		_m_hull_rib,
		0.32
	)

	# Port Helm & Diving Control Console + 2 Swivel Helm Chairs (x = -1.96, z = +10.5)
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")
	InteriorVisualUtils.add_box(cic, Vector3(-1.98, 0.52, 10.50), Vector3(0.76, 1.04, 3.04), _m_hull_rib, true, true, "CICPortHelm")
	InteriorVisualUtils.add_box(cic, Vector3(-2.10, 1.50, 10.50), Vector3(0.48, 0.98, 3.04), _m_bulkhead, true, true)
	for hz: float in [9.75, 11.25]:
		InteriorVisualUtils.add_cyl(cic, Vector3(-1.55, 0.98, hz), 0.04, 0.04, 0.24, _m_stainless, false, false, 10).rotation.z = PI * 0.5
		InteriorVisualUtils.add_box(cic, Vector3(-1.42, 0.98, hz), Vector3(0.05, 0.24, 0.36), m_dark, false, false)
		InteriorVisualUtils.add_box(cic, Vector3(-1.82, 1.48, hz), Vector3(0.04, 0.28, 0.42), m_green, false, false)
		_add_pressure_gauge(cic, Vector3(-1.84, 1.76, hz), PI * 0.5)
		InteriorVisualUtils.add_cyl(cic, Vector3(-1.12, 0.22, hz), 0.045, 0.20, 0.44, m_dark, true, true, 10)
		InteriorVisualUtils.add_box(cic, Vector3(-1.12, 0.48, hz), Vector3(0.44, 0.09, 0.44), _m_vinyl_blue, false, true)
		InteriorVisualUtils.add_box(cic, Vector3(-0.92, 0.78, hz), Vector3(0.09, 0.54, 0.42), _m_vinyl_blue, false, true)

	# Periscope Well Column at (0.0, 0.0, +12.25) — leaves 1.45m+ walkable aisle on both Port & Starboard!
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 1.45, 12.25), 0.20, 0.22, 2.90, _m_stainless, true, true, 16)
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 0.14, 12.25), 0.38, 0.42, 0.28, _m_hull_rib, true, true, 16)
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 0.014, 12.25), 0.62, 0.62, 0.02, _m_brass, false, false, 18)
	# Optical rangefinder eyepiece box + brass fold-out grips at eye level
	InteriorVisualUtils.add_box(cic, Vector3(0.0, 1.62, 11.98), Vector3(0.32, 0.18, 0.22), _m_bulkhead, false, true)
	InteriorVisualUtils.add_box(cic, Vector3(-0.28, 1.54, 11.96), Vector3(0.18, 0.04, 0.04), _m_brass, false, false)
	InteriorVisualUtils.add_box(cic, Vector3( 0.28, 1.54, 11.96), Vector3(0.18, 0.04, 0.04), _m_brass, false, false)

	# Conning Tower Ladder & Illuminated Escape Hatch ("exit_to_island") at (0.0, 0.0, +13.95)
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 2.74, 13.95), 0.58, 0.62, 0.34, _m_hull_rib, false, true, 16)
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 2.86, 13.95), 0.48, 0.48, 0.06, _m_tube_lamp, false, false, 14)
	InteriorVisualUtils.add_box(cic, Vector3(-0.22, 1.42, 14.32), Vector3(0.045, 2.84, 0.045), _m_hazard_yellow, true, true)
	InteriorVisualUtils.add_box(cic, Vector3( 0.22, 1.42, 14.32), Vector3(0.045, 2.84, 0.045), _m_hazard_yellow, true, true)
	for rung_i in range(9):
		InteriorVisualUtils.add_box(cic, Vector3(0.0, 0.28 + float(rung_i) * 0.30, 14.32), Vector3(0.44, 0.035, 0.04), _m_hazard_yellow, false, false)

	_register_interactable("cic_status", "[E] 🧭 Kiểm Tra Bảng Điều Khiển CIC SSN-189", Vector3(1.15, 1.15, 10.50), 2.7)
	_register_interactable("exit_to_island", "[E] 🚪 Lên Boong Tàu Ngầm", Vector3(0.0, 1.25, 13.85), 2.5)
	_register_slot("sub_cic_helm", "type_console", Vector3(-1.12, 0.0, 9.75), PI * 0.5, 0.525)
	_register_slot("sub_cic_sonar", "operate_sub_sonar", Vector3(1.06, 0.0, 10.50), -PI * 0.5)


func _build_compartment_3_captain_quarters() -> void:
	# Khoang Thuyền Trưởng & Sinh Hoạt (z: -5..+4): Cozy Wood-Trimmed Cabin, Bunk, Logbook Desk & 4-Outfit Locker
	var cabin := Node3D.new()
	cabin.name = "Compartment3_CaptainQuarters"
	add_child(cabin)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_khaki := InteriorVisualUtils.make_fabric_mat(Color(0.70, 0.62, 0.44), 0.82)
	var m_camo := InteriorVisualUtils.make_pbr_mat("camo_military", Color.WHITE, Vector3(1.2, 1.2, 1.2), 0.35, 0.88)
	var m_polo := InteriorVisualUtils.make_fabric_mat(Color(0.18, 0.48, 0.72), 0.82)

	# Warm Teak Wall Paneling Trim along Port & Starboard of Captain's Quarters (z in [-4.8, +3.8])
	InteriorVisualUtils.add_box(cabin, Vector3(-HULL_W * 0.5 + 0.03, 1.15, -0.50), Vector3(0.06, 2.24, 8.60), _m_wood_cabin, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3( HULL_W * 0.5 - 0.03, 1.15, -0.50), Vector3(0.06, 2.24, 8.60), _m_wood_cabin, false, false)

	# Captain's Built-In Teak Naval Bunk on Port Side (x = -1.72, z = -1.35)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.72, 0.30, -1.35), Vector3(1.22, 0.60, 2.18), _m_wood_cabin, true, true, "CaptainBunk")
	InteriorVisualUtils.add_box(cabin, Vector3(-1.72, 0.67, -1.35), Vector3(1.12, 0.16, 2.06), _m_bed_white, false, true)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.72, 0.77, -1.65), Vector3(1.14, 0.07, 1.38), _m_bed_navy, false, true)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.72, 0.80, -0.52), Vector3(0.62, 0.13, 0.40), _m_bed_white, false, false)
	# Warm brass reading sconce + framed miniature Truong Sa Sunrise painting above Captain's bunk
	InteriorVisualUtils.add_box(cabin, Vector3(-2.30, 1.52, -0.55), Vector3(0.12, 0.16, 0.26), _m_cabin_lamp, false, false)
	InteriorVisualUtils.add_framed_artwork(cabin, Vector3(-2.32, 1.62, -1.65), PI * 0.5, Vector2(1.15, 0.58), "interiors/military/art_truong_sa_sunrise.png", _m_brass, 0.08)

	# Captain's Logbook & Navigation Desk on Port-Forward (x = -1.80, z = +2.15)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.80, 0.76, 2.15), Vector3(1.02, 0.07, 1.66), _m_wood_cabin, true, true, "CaptainLogbookDesk")
	InteriorVisualUtils.add_box(cabin, Vector3(-1.80, 0.37, 1.44), Vector3(0.92, 0.74, 0.12), _m_wood_cabin, true, true)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.80, 0.37, 2.86), Vector3(0.92, 0.74, 0.12), _m_wood_cabin, true, true)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.72, 0.815, 2.15), Vector3(0.38, 0.04, 0.52), m_white, false, false)
	InteriorVisualUtils.add_cyl(cabin, Vector3(-2.05, 0.84, 1.62), 0.10, 0.11, 0.08, _m_brass, false, false, 12)
	InteriorVisualUtils.add_box(cabin, Vector3(-0.98, 0.24, 2.15), Vector3(0.46, 0.48, 0.46), _m_wood_cabin, true, true)

	# 4-Outfit Naval Officer Uniform Locker on Starboard Side (x = +1.92, z = -0.55)
	InteriorVisualUtils.add_box(cabin, Vector3(1.94, 1.12, -0.55), Vector3(0.76, 2.24, 2.20), _m_wood_cabin, true, true, "SubUniformLocker")
	var outfit_mats: Array[Material] = [m_white, m_khaki, m_camo, m_polo]
	for oi in range(4):
		var oz := -1.32 + float(oi) * 0.51
		InteriorVisualUtils.add_box(cabin, Vector3(1.56, 1.35, oz), Vector3(0.10, 0.76, 0.32), outfit_mats[oi], false, false)
	InteriorVisualUtils.add_box(cabin, Vector3(1.52, 1.18, -0.55), Vector3(0.02, 1.66, 2.02), _m_glass_shield, false, false)

	_register_interactable("sleep_bed", "[E] 🛏️ Nghỉ ngơi (Chọn 5 khung giờ)", Vector3(-0.90, 0.85, -1.35), 2.5)
	_register_interactable("wardrobe_4_outfits", "[E] 👔 Thay Trang Phục (4 bộ)", Vector3(1.15, 1.15, -0.55), 2.5)
	_register_slot("sub_captain_desk", "read_book", Vector3(-0.98, 0.0, 2.15), PI * 0.5, 0.48)


func _build_compartment_4_galley() -> void:
	# Bếp Ăn Tàu Ngầm (z: -15..-6): Gleaming Stainless Galley Stove, Sink, Mess Table & Blue-Vinyl Booths!
	var gal := Node3D.new()
	gal.name = "Compartment4_Galley"
	add_child(gal)

	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_warm_food := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.92, 0.68, 0.32), Vector3(1.5, 1.5, 1.5), 0.25, 0.52)

	# Port Side: Gleaming Brushed Stainless Marine Galley Counter, Recessed Sink & Electric Range
	InteriorVisualUtils.add_box(gal, Vector3(-1.84, 0.44, -10.50), Vector3(0.96, 0.88, 4.44), _m_stainless, true, true, "GalleyCounter")
	InteriorVisualUtils.add_box(gal, Vector3(-1.84, 0.90, -10.50), Vector3(1.02, 0.05, 4.50), _m_stainless, false, true)
	InteriorVisualUtils.add_box(gal, Vector3(-2.06, 2.04, -10.50), Vector3(0.52, 0.68, 4.24), _m_stainless, false, true)
	InteriorVisualUtils.add_box(gal, Vector3(-1.84, 1.69, -10.50), Vector3(0.06, 0.025, 3.80), _m_cabin_lamp, false, false)
	# Recessed sink & marine gooseneck faucet
	InteriorVisualUtils.add_box(gal, Vector3(-1.82, 0.93, -12.05), Vector3(0.54, 0.02, 0.62), m_dark, false, false)
	InteriorVisualUtils.add_cyl(gal, Vector3(-2.14, 1.10, -12.05), 0.016, 0.020, 0.32, _m_stainless, false, false, 8)
	# 2-Burner Marine Range + Steaming Soup Cauldron + Coffee Urn
	InteriorVisualUtils.add_box(gal, Vector3(-1.82, 0.95, -9.75), Vector3(0.68, 0.06, 1.05), m_dark, false, false)
	InteriorVisualUtils.add_cyl(gal, Vector3(-1.82, 1.10, -9.55), 0.18, 0.17, 0.24, _m_stainless, false, false, 14)
	InteriorVisualUtils.add_cyl(gal, Vector3(-1.82, 1.09, -11.20), 0.13, 0.14, 0.32, _m_stainless, false, false, 12)
	InteriorVisualUtils.add_box(gal, Vector3(-1.68, 1.06, -11.20), Vector3(0.05, 0.06, 0.05), m_red, false, false)

	# Starboard Side: Bolted Submarine Mess Table & Blue-Vinyl Booths (x = +1.64, z = -10.50)
	InteriorVisualUtils.add_box(gal, Vector3(1.64, 0.76, -10.50), Vector3(1.12, 0.07, 2.12), m_white, true, true, "SubMessTable")
	InteriorVisualUtils.add_cyl(gal, Vector3(1.64, 0.37, -10.50), 0.10, 0.16, 0.74, _m_stainless, true, true, 12)
	for bz: float in [-8.75, -12.25]:
		InteriorVisualUtils.add_box(gal, Vector3(1.68, 0.24, bz), Vector3(1.16, 0.48, 0.64), _m_vinyl_blue, true, true)
		var back_z := bz + (0.28 if bz > -10.5 else -0.28)
		InteriorVisualUtils.add_box(gal, Vector3(1.68, 0.72, back_z), Vector3(1.16, 0.56, 0.12), _m_vinyl_blue, false, true)
	# Hot meal trays, steaming soup bowls & stainless mugs on mess table
	for tz: float in [-10.95, -10.05]:
		InteriorVisualUtils.add_box(gal, Vector3(1.56, 0.81, tz), Vector3(0.42, 0.03, 0.34), _m_stainless, false, false)
		InteriorVisualUtils.add_cyl(gal, Vector3(1.52, 0.86, tz), 0.095, 0.075, 0.07, m_white, false, false, 10)
		InteriorVisualUtils.add_cyl(gal, Vector3(1.52, 0.88, tz), 0.08, 0.08, 0.02, m_warm_food, false, false, 10)
		InteriorVisualUtils.add_cyl(gal, Vector3(1.88, 0.85, tz), 0.04, 0.04, 0.09, m_white, false, false, 10)

	_register_interactable("cook_meal", "[E] 🍲 Dùng Bữa Ấm Bếp Tàu Ngầm (+40 Thể lực)", Vector3(-0.95, 1.05, -10.50), 2.8)
	_register_slot("sub_galley_cook", "cook_mess", Vector3(-0.98, 0.0, -9.75), PI * 0.5)
	_register_slot("sub_galley_mess", "eat_meal", Vector3(1.64, 0.0, -8.82), 0.0, 0.48)


func _build_compartment_5_pwr_reactor() -> void:
	# Khoang Lò Phản Ứng Hạt Nhân PWR (z: -26..-16): Shielded Lead-Glass Window + Authentic Cherenkov Blue Core!
	var pwr := Node3D.new()
	pwr.name = "Compartment5_PWRReactor"
	add_child(pwr)

	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")
	var m_red := WorldBuilderUtils.get_mat("beacon_red")

	# Shielded Containment Partition Wall at z = -23.30 with wide Radiation-Shielded Viewing Window!
	InteriorVisualUtils.add_box(pwr, Vector3(0.0, 0.46, -23.30), Vector3(HULL_W, 0.92, 0.34), _m_bulkhead, true, true, "ReactorShieldWallLower")
	InteriorVisualUtils.add_box(pwr, Vector3(0.0, 2.58, -23.30), Vector3(HULL_W, 0.64, 0.34), _m_bulkhead, true, true, "ReactorShieldWallUpper")
	InteriorVisualUtils.add_box(pwr, Vector3(-1.90, 1.60, -23.30), Vector3(1.00, 1.40, 0.34), _m_bulkhead, true, true)
	InteriorVisualUtils.add_box(pwr, Vector3( 1.90, 1.60, -23.30), Vector3(1.00, 1.40, 0.34), _m_bulkhead, true, true)
	# Yellow-Black Radiation Warning Window Frame & Thick Transparent Lead-Glass Pane (cast_shadow = false so glow streams cleanly!)
	InteriorVisualUtils.add_box(pwr, Vector3(0.0, 0.95, -23.12), Vector3(2.96, 0.09, 0.08), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(pwr, Vector3(0.0, 2.24, -23.12), Vector3(2.96, 0.09, 0.08), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(pwr, Vector3(0.0, 1.60, -23.30), Vector3(2.84, 1.32, 0.14), _m_glass_shield, true, false, "ReactorLeadGlass")

	# Authentic Cherenkov Blue (#1898ff) PWR Reactor Vessel Core inside Containment Chamber (z = -24.85)!
	InteriorVisualUtils.add_cyl(pwr, Vector3(0.0, 1.42, -24.85), 1.38, 1.38, 2.40, _m_cherenkov_water, false, false, 20)
	InteriorVisualUtils.add_cyl(pwr, Vector3(0.0, 1.42, -24.85), 0.56, 0.56, 1.55, _cherenkov_core_mat, false, false, 18)
	for ri in range(6):
		var ang := (float(ri) / 6.0) * TAU
		InteriorVisualUtils.add_cyl(pwr, Vector3(cos(ang) * 0.78, 1.42, -24.85 + sin(ang) * 0.78), 0.11, 0.11, 1.85, _cherenkov_core_mat, false, false, 10)
	# Upper steel control-rod drive cap & primary coolant loops
	InteriorVisualUtils.add_cyl(pwr, Vector3(0.0, 2.52, -24.85), 0.92, 1.15, 0.42, _m_stainless, false, true, 16)
	for side_p: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_cyl(pwr, Vector3(side_p * 1.42, 1.45, -24.55), 0.16, 0.16, 1.40, _m_stainless, false, true, 10).rotation.z = PI * 0.5

	# Reactor Monitoring & Control Console on Port Side (x = -1.88, z = -20.20)
	InteriorVisualUtils.add_box(pwr, Vector3(-1.88, 0.54, -20.20), Vector3(0.84, 1.08, 2.64), _m_hull_rib, true, true, "ReactorControlConsole")
	InteriorVisualUtils.add_box(pwr, Vector3(-2.04, 1.52, -20.20), Vector3(0.52, 0.96, 2.64), _m_bulkhead, true, true)
	for bi in range(4):
		InteriorVisualUtils.add_box(pwr, Vector3(-1.76, 1.54, -21.05 + float(bi) * 0.45), Vector3(0.04, 0.44, 0.24), _cherenkov_core_mat, false, false)
	InteriorVisualUtils.add_box(pwr, Vector3(-1.76, 1.24, -19.25), Vector3(0.05, 0.12, 0.22), m_green, false, false)
	InteriorVisualUtils.add_box(pwr, Vector3(-1.58, 1.12, -19.35), Vector3(0.14, 0.08, 0.14), m_red, false, false)
	# Starboard secondary cooling pump manifold + red rotary handwheel valves + gauges
	InteriorVisualUtils.add_cyl(pwr, Vector3(1.88, 0.95, -20.20), 0.42, 0.46, 1.90, _m_hull_rib, true, true, 14)
	InteriorVisualUtils.add_box(pwr, Vector3(1.42, 1.35, -20.20), Vector3(0.08, 0.22, 0.22), m_dark, false, false)
	_add_red_handwheel_valve(pwr, Vector3(1.40, 1.00, -20.20), Vector3(0.0, -PI * 0.5, 0.0), 0.15)
	_add_pressure_gauge(pwr, Vector3(1.40, 1.66, -20.20), -PI * 0.5)

	_register_interactable("reactor_check", "[E] ⚛️ Kiểm Tra Lò Phản Ứng Hạt Nhân PWR", Vector3(-0.95, 1.15, -20.20), 2.9)
	_register_slot("sub_reactor_watch", "monitor_reactor", Vector3(-0.85, 0.0, -20.20), PI * 0.5)


func _update_cic_screen() -> void:
	if not (_cic_canvas is SubCICSonarCanvas):
		return
	var sc := _cic_canvas as SubCICSonarCanvas
	sc.sweep_t = _anim_t
	if _game_state != null:
		if _game_state.has_method("get_time_string"):
			sc.clock_str = str(_game_state.call("get_time_string"))
		sc.sub_pos = _game_state.get("sub_pos") as Vector2
	sc.queue_redraw()
