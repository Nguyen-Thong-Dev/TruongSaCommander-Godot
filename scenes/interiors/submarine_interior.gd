extends Node3D
class_name SubmarineInterior

## Walkable 5-Compartment Nuclear Submarine Interior ("Tàu Ngầm SSN-189 Bạch Đằng" — building_id: "submarine_interior")
## Pressure hull length ~52m along -Z (z in [-26.2, +25.2]), width 4.8m, height 2.9m curved pressure ribs:
##   1. Khoang Ngư Lôi (z: +16..+24): 4 bow torpedo tubes + spare green torpedoes on racks
##   2. Phòng Chỉ Huy CIC (z: +5..+15): Live SubViewport Sonar/Depth console, periscope well column, helm chairs, Conning Ladder Exit
##   3. Khoang Thuyền Trưởng & Sinh Hoạt (z: -5..+4): Captain's bunk (sleep_picker), logbook desk, 4-outfit locker (outfit_picker)
##   4. Bếp Ăn Tàu Ngầm (z: -15..-6): Stainless galley stove, mess table & booths (cook_meal +40 stamina)
##   5. Khoang Lò Phản Ứng Hạt Nhân PWR (z: -26..-16): Shielded viewing window with authentic Cherenkov Blue (#1898ff) reactor core!
## Features 4 Animated Watertight Bulkhead Doors (z = +15.5, +4.5, -5.5, -15.5), start OPEN for seamless walking,
## toggleable via [E] with smooth sliding animation & dynamic collider enabling/disabling.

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

var _m_deck_steel: StandardMaterial3D = null
var _m_hull_wall: StandardMaterial3D = null
var _m_hull_rib: StandardMaterial3D = null
var _m_bulkhead: StandardMaterial3D = null
var _m_door_panel: StandardMaterial3D = null
var _m_torpedo_green: StandardMaterial3D = null
var _m_brass: StandardMaterial3D = null
var _m_stainless: StandardMaterial3D = null
var _m_wood_cabin: StandardMaterial3D = null
var _m_bed_white: StandardMaterial3D = null
var _m_bed_navy: StandardMaterial3D = null
var _m_vinyl_blue: StandardMaterial3D = null
var _m_hazard_yellow: StandardMaterial3D = null
var _m_glass_shield: StandardMaterial3D = null
var _m_tube_lamp: StandardMaterial3D = null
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

		# Header
		draw_rect(Rect2(8, 8, sz.x - 16, 30), Color(0.04, 0.20, 0.32))
		draw_string(font, Vector2(16, 28), "SSN-189 BACH DANG · CIC SONAR & CHIEU SAU", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.38, 0.96, 1.0))
		draw_string(font, Vector2(sz.x - 62, 28), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.92, 0.50))

		# Left Half: Active Hydrophone Sonar Scope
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
		# Acoustic contacts
		draw_circle(sc + Vector2(36.0, -28.0), 4.0, Color(0.28, 1.0, 0.58))
		draw_circle(sc + Vector2(-42.0, 22.0), 4.0, Color(1.0, 0.80, 0.25))

		# Right Half: Depth, Reactor PWR & Hull Integrity Readouts
		draw_string(font, Vector2(226, 70), "VI TRI : X=%.1f  Z=%.1f" % [sub_pos.x, sub_pos.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.84, 0.96, 1.0))
		draw_string(font, Vector2(226, 94), "DO SAU : 0.0 m  [NOI CAU CANG]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.34, 0.96, 1.0))
		draw_string(font, Vector2(226, 118), "LO PWR : 98.4%  [CHERENKOV ON DINH]", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.28, 0.78, 1.0))
		draw_string(font, Vector2(226, 142), "ONG NGU LOI 1-4 : SAN SANG", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.32, 1.0, 0.52))
		draw_string(font, Vector2(226, 166), "AP SUAT KHOANG  : 1.01 ATM (BINH THUONG)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.76, 0.90, 0.96))

		# Sonar passive waterfall trace bar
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

	# Smoothly animate the 4 Watertight Bulkhead Sliding Doors & colliders
	for i in range(4):
		var target := 1.0 if _door_open[i] else 0.0
		var cur := _door_slide[i]
		if not is_equal_approx(cur, target):
			cur = move_toward(cur, target, delta * 2.2)
			_door_slide[i] = cur
			if i < _door_panels.size() and _door_panels[i] != null:
				# Closed x = 0.0; Open slides neatly into Starboard pocket x = +1.52m
				_door_panels[i].position.x = lerpf(0.0, 1.52, cur)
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
	return Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.08, 7.60))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func trigger_room_interact(action_id: String) -> Dictionary:
	if action_id.begins_with("watertight_door_"):
		var num := int(action_id.trim_prefix("watertight_door_"))
		var idx := num - 1
		if idx >= 0 and idx < 4:
			_door_open[idx] = not _door_open[idx]
			if idx < _door_lamp_mats.size() and _door_lamp_mats[idx] != null:
				if _door_open[idx]:
					_door_lamp_mats[idx].albedo_color = Color(0.18, 0.96, 0.46)
					_door_lamp_mats[idx].emission = Color(0.16, 1.0, 0.44)
				else:
					_door_lamp_mats[idx].albedo_color = Color(0.98, 0.24, 0.16)
					_door_lamp_mats[idx].emission = Color(1.0, 0.22, 0.14)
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
	_m_deck_steel = _make_mat(Color(0.22, 0.25, 0.29), 0.56, 0.35)
	_m_hull_wall = _make_mat(Color(0.32, 0.38, 0.43), 0.60, 0.28)
	_m_hull_rib = _make_mat(Color(0.20, 0.25, 0.30), 0.45, 0.48)
	_m_bulkhead = _make_mat(Color(0.26, 0.32, 0.37), 0.50, 0.42)
	_m_door_panel = _make_mat(Color(0.36, 0.43, 0.49), 0.44, 0.46)
	_m_torpedo_green = _make_mat(Color(0.14, 0.34, 0.20), 0.38, 0.32)
	_m_brass = _make_mat(Color(0.88, 0.72, 0.24), 0.32, 0.62)
	_m_stainless = _make_mat(Color(0.78, 0.83, 0.87), 0.25, 0.70)
	_m_wood_cabin = _make_mat(Color(0.44, 0.28, 0.16), 0.62)
	_m_bed_white = _make_mat(Color(0.94, 0.96, 0.97), 0.86)
	_m_bed_navy = _make_mat(Color(0.11, 0.22, 0.38), 0.84)
	_m_vinyl_blue = _make_mat(Color(0.14, 0.36, 0.56), 0.62)
	_m_hazard_yellow = _make_mat(Color(0.95, 0.76, 0.12), 0.48)

	_m_glass_shield = StandardMaterial3D.new()
	_m_glass_shield.albedo_color = Color(0.42, 0.80, 0.96, 0.22)
	_m_glass_shield.roughness = 0.08
	_m_glass_shield.metallic = 0.15
	_m_glass_shield.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_tube_lamp = StandardMaterial3D.new()
	_m_tube_lamp.albedo_color = Color(0.96, 0.99, 1.0)
	_m_tube_lamp.emission_enabled = true
	_m_tube_lamp.emission = Color(0.90, 0.97, 1.0)
	_m_tube_lamp.emission_energy_multiplier = 2.4

	# Authentic Cherenkov Blue (#1898ff) Reactor Core Emissive Material!
	_cherenkov_core_mat = StandardMaterial3D.new()
	_cherenkov_core_mat.albedo_color = Color(0.10, 0.60, 1.0)
	_cherenkov_core_mat.emission_enabled = true
	_cherenkov_core_mat.emission = Color(0.094, 0.596, 1.0) # Exact #1898ff
	_cherenkov_core_mat.emission_energy_multiplier = 3.2

	_m_cherenkov_water = StandardMaterial3D.new()
	_m_cherenkov_water.albedo_color = Color(0.04, 0.26, 0.58, 0.52)
	_m_cherenkov_water.emission_enabled = true
	_m_cherenkov_water.emission = Color(0.08, 0.46, 0.92)
	_m_cherenkov_water.emission_energy_multiplier = 1.25
	_m_cherenkov_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.0) -> StandardMaterial3D:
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
	env.background_color = Color(0.05, 0.08, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.46, 0.55)
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	add_child(we)

	# 4 Compartmental Non-Shadow OmniLight3D (BAKE_STATIC) covering all 52m, incl. Cherenkov Blue Reactor!
	var lights: Array[Array] = [
		[Vector3(0.0, 2.55,  14.5), Color(0.84, 0.94, 1.0), 1.50, 21.0], # Torpedo Bay + CIC
		[Vector3(0.0, 2.55,  -0.5), Color(1.0, 0.90, 0.74), 1.40, 16.0], # Captain Quarters (warm cabin)
		[Vector3(0.0, 2.55, -10.5), Color(1.0, 0.96, 0.86), 1.45, 16.0], # Submarine Galley
		[Vector3(0.0, 2.35, -21.8), Color(0.10, 0.60, 1.0), 1.95, 17.0], # PWR Reactor Cherenkov Blue (#1898ff)!
	]
	for i in range(lights.size()):
		var l := OmniLight3D.new()
		l.name = "SubCompartmentLight_%d" % (i + 1)
		l.position = lights[i][0]
		l.light_color = lights[i][1]
		l.light_energy = lights[i][2]
		l.omni_range = lights[i][3]
		l.shadow_enabled = false
		l.light_bake_mode = Light3D.BAKE_STATIC
		add_child(l)


func _build_pressure_hull_shell() -> void:
	var shell := Node3D.new()
	shell.name = "PressureHullShell"
	add_child(shell)

	var total_len := Z_BOW - Z_STERN # 51.6m
	var mid_z := (Z_BOW + Z_STERN) * 0.5
	var hw := HULL_W * 0.5 # 2.40m
	var wt := 0.36

	# Sealed Steel Deck Floor strictly at local Y = 0.0
	_add_static_box(shell, Vector3(0.0, -0.20, mid_z), Vector3(HULL_W + wt * 2.0, 0.40, total_len + wt * 2.0), _m_deck_steel, true, "SubDeckFloor")
	# Subtle center corridor rubber walkway runner strip
	_add_static_box(shell, Vector3(0.0, 0.008, mid_z), Vector3(1.36, 0.015, total_len - 1.0), WorldBuilderUtils.get_mat("rubber_black"), false)
	# Sealed Upper Pressure Ceiling at Y = HULL_H (2.90m)
	_add_static_box(shell, Vector3(0.0, HULL_H + 0.18, mid_z), Vector3(HULL_W + wt * 2.0, 0.36, total_len + wt * 2.0), _m_hull_rib, true, "SubCeiling")

	# Port & Starboard Sealed Pressure Hull Side Walls + Bow & Stern End Bulkheads
	_add_static_box(shell, Vector3(-hw - wt * 0.5, HULL_H * 0.5, mid_z), Vector3(wt, HULL_H, total_len + wt * 2.0), _m_hull_wall, true, "HullPort")
	_add_static_box(shell, Vector3( hw + wt * 0.5, HULL_H * 0.5, mid_z), Vector3(wt, HULL_H, total_len + wt * 2.0), _m_hull_wall, true, "HullStarboard")
	_add_static_box(shell, Vector3(0.0, HULL_H * 0.5, Z_BOW + wt * 0.5), Vector3(HULL_W + wt * 2.0, HULL_H, wt), _m_bulkhead, true, "HullBow")
	_add_static_box(shell, Vector3(0.0, HULL_H * 0.5, Z_STERN - wt * 0.5), Vector3(HULL_W + wt * 2.0, HULL_H, wt), _m_bulkhead, true, "HullStern")

	# Curved-Feel Chamfered Upper Pressure Haunches running full length (gives unmistakable cylindrical sub feel!)
	for side_x: float in [-1.0, 1.0]:
		var haunch := _add_static_box(shell, Vector3(side_x * 2.05, 2.52, mid_z), Vector3(0.86, 0.16, total_len), _m_hull_wall, false)
		haunch.rotation.z = side_x * 0.65
		# Overhead hydraulic & air piping along ceiling corners
		var pipe := _add_static_cyl(shell, Vector3(side_x * 1.48, 2.66, mid_z), 0.06, 0.06, total_len - 0.6, _m_brass if side_x < 0.0 else _m_stainless, false, 8)
		pipe.rotation.x = PI * 0.5

	# Structural Curved Hull Ribs every 2.6m along entire 52m hull + Overhead Emissive Bulkhead Lamps
	var rib_z := Z_STERN + 1.4
	var lamp_idx := 0
	while rib_z < Z_BOW - 0.8:
		# Skip exact bulkhead positions
		var near_bh := false
		for bz: float in BULKHEAD_Z:
			if absf(rib_z - bz) < 0.8:
				near_bh = true
				break
		if not near_bh:
			_add_static_box(shell, Vector3(-hw + 0.07, 1.32, rib_z), Vector3(0.14, 2.58, 0.16), _m_hull_rib, false)
			_add_static_box(shell, Vector3( hw - 0.07, 1.32, rib_z), Vector3(0.14, 2.58, 0.16), _m_hull_rib, false)
			_add_static_box(shell, Vector3(0.0, HULL_H - 0.07, rib_z), Vector3(3.40, 0.14, 0.16), _m_hull_rib, false)
			for side_x: float in [-1.0, 1.0]:
				var brace := _add_static_box(shell, Vector3(side_x * 1.98, 2.48, rib_z), Vector3(0.92, 0.14, 0.16), _m_hull_rib, false)
				brace.rotation.z = side_x * 0.65
			if lamp_idx % 2 == 0:
				var lamp_m: Material = _cherenkov_core_mat if rib_z < -16.0 else _m_tube_lamp
				_add_static_box(shell, Vector3(0.0, HULL_H - 0.16, rib_z + 1.25), Vector3(0.18, 0.06, 1.15), lamp_m, false)
			lamp_idx += 1
		rib_z += 2.6


func _build_four_watertight_bulkhead_doors() -> void:
	# 4 Watertight Bulkhead Partitions at z = +15.5, +4.5, -5.5, -15.5
	# Doorway clear opening: x in [-0.78, +0.78] (1.56m wide), y in [0.0, 2.18] (2.18m tall)
	var doors_root := Node3D.new()
	doors_root.name = "WatertightBulkheadDoors"
	add_child(doors_root)

	for i in range(4):
		var bz: float = BULKHEAD_Z[i]
		var bh := Node3D.new()
		bh.name = "WatertightBulkhead_%d" % (i + 1)
		bh.position = Vector3(0.0, 0.0, bz)
		doors_root.add_child(bh)

		# Solid Left & Right Bulkhead Walls + Top Header (collision_layer = 1)
		_add_static_box(bh, Vector3(-1.60, HULL_H * 0.5, 0.0), Vector3(1.64, HULL_H, 0.28), _m_bulkhead, true)
		_add_static_box(bh, Vector3( 1.60, HULL_H * 0.5, 0.0), Vector3(1.64, HULL_H, 0.28), _m_bulkhead, true)
		_add_static_box(bh, Vector3( 0.00, 2.54, 0.0), Vector3(1.62, 0.72, 0.28), _m_bulkhead, true)

		# Yellow-Black Naval Safety Door Frame Trim (no raised threshold lip so player NEVER snags!)
		_add_static_box(bh, Vector3(-0.79, 1.09, 0.0), Vector3(0.08, 2.18, 0.34), _m_hazard_yellow, false)
		_add_static_box(bh, Vector3( 0.79, 1.09, 0.0), Vector3(0.08, 2.18, 0.34), _m_hazard_yellow, false)
		_add_static_box(bh, Vector3( 0.00, 2.20, 0.0), Vector3(1.66, 0.08, 0.34), _m_hazard_yellow, false)

		# Open/Closed Emissive Status Lamp above bulkhead on both sides
		var lamp_mat := StandardMaterial3D.new()
		lamp_mat.albedo_color = Color(0.18, 0.96, 0.46) # Green = OPEN
		lamp_mat.emission_enabled = true
		lamp_mat.emission = Color(0.16, 1.0, 0.44)
		lamp_mat.emission_energy_multiplier = 2.4
		_door_lamp_mats.append(lamp_mat)
		_add_static_box(bh, Vector3(0.0, 2.40,  0.17), Vector3(0.36, 0.10, 0.05), lamp_mat, false)
		_add_static_box(bh, Vector3(0.0, 2.40, -0.17), Vector3(0.36, 0.10, 0.05), lamp_mat, false)

		# Animated Sliding Armored Door Panel (starts at x = +1.52 OPEN, slides to x = 0.0 CLOSED!)
		var panel_body := StaticBody3D.new()
		panel_body.name = "SlidingDoorPanel_%d" % (i + 1)
		panel_body.position = Vector3(1.52, 1.09, 0.0) # Starts OPEN!
		panel_body.collision_layer = 1
		panel_body.collision_mask = 0
		bh.add_child(panel_body)

		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3(1.54, 2.14, 0.14)
		p_mesh.material = _m_door_panel
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = p_mesh
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel_body.add_child(p_mi)

		# Steel locking wheel & small viewport glass on sliding door panel
		_add_static_cyl(panel_body, Vector3(0.0, 0.45, 0.0), 0.22, 0.22, 0.18, _m_glass_shield, false, 12).rotation.x = PI * 0.5
		_add_static_cyl(panel_body, Vector3(-0.36, -0.05, 0.0), 0.18, 0.18, 0.20, _m_brass, false, 10).rotation.x = PI * 0.5

		var p_col := CollisionShape3D.new()
		var p_shape := BoxShape3D.new()
		p_shape.size = Vector3(1.54, 2.14, 0.20)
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
	# Khoang Ngư Lôi (z: +16..+25): 4 Bow Torpedo Tubes + Spare 533mm Green Torpedoes on Racks
	var bay := Node3D.new()
	bay.name = "Compartment1_TorpedoBay"
	add_child(bay)

	var m_red := WorldBuilderUtils.get_mat("beacon_red")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")

	# 4 Bow Torpedo Tube Breeches embedded into forward bulkhead (z = +24.85)
	var tube_pts: Array[Vector2] = [
		Vector2(-0.88, 0.96), Vector2(0.88, 0.96),
		Vector2(-0.88, 1.92), Vector2(0.88, 1.92),
	]
	for tp in tube_pts:
		var breech := _add_static_cyl(bay, Vector3(tp.x, tp.y, 24.78), 0.38, 0.40, 0.85, _m_hull_rib, true, 16)
		breech.rotation.x = PI * 0.5
		var hatch := _add_static_cyl(bay, Vector3(tp.x, tp.y, 24.30), 0.34, 0.34, 0.10, _m_door_panel, false, 16)
		hatch.rotation.x = PI * 0.5
		var wheel := _add_static_cyl(bay, Vector3(tp.x, tp.y, 24.20), 0.16, 0.16, 0.05, _m_brass, false, 10)
		wheel.rotation.x = PI * 0.5
		_add_static_box(bay, Vector3(tp.x + 0.36, tp.y + 0.24, 24.42), Vector3(0.07, 0.07, 0.05), m_green, false)
		_add_static_box(bay, Vector3(tp.x + 0.36, tp.y + 0.14, 24.42), Vector3(0.07, 0.07, 0.05), m_red, false)

	# Spare 533mm Green Torpedoes on Port & Starboard Hydraulic Racks (leaving 2.4m wide central aisle!)
	for side_x: float in [-1.0, 1.0]:
		var rx: float = side_x * 1.76
		# Steel rack support cradles
		for cz: float in [18.2, 20.6, 22.8]:
			_add_static_box(bay, Vector3(rx, 0.78, cz), Vector3(0.92, 1.56, 0.14), _m_hull_rib, true)
		# Lower & Upper Green Spare Torpedoes (length 5.2m)
		for ty: float in [0.76, 1.58]:
			var torp := _add_static_cyl(bay, Vector3(rx, ty, 20.5), 0.26, 0.26, 4.90, _m_torpedo_green, false, 14)
			torp.rotation.x = PI * 0.5
			var nose := MeshInstance3D.new()
			var ns := SphereMesh.new()
			ns.radius = 0.26
			ns.height = 0.52
			ns.material = _m_brass
			nose.mesh = ns
			nose.position = Vector3(rx, ty, 22.95)
			nose.gi_mode = GeometryInstance3D.GI_MODE_STATIC
			bay.add_child(nose)
			_add_static_box(bay, Vector3(rx, ty, 17.98), Vector3(0.42, 0.04, 0.22), _m_brass, false)
			_add_static_box(bay, Vector3(rx, ty, 17.98), Vector3(0.04, 0.42, 0.22), _m_brass, false)

	_register_slot("torpedo_bay", "inspect_torpedoes", Vector3(0.0, 0.0, 20.2), PI)


func _build_compartment_2_cic_and_exit() -> void:
	# Phòng Chỉ Huy CIC (z: +5..+15): Live SubViewport Sonar Console, Periscope Well, Helm Chairs & Conning Tower Exit!
	var cic := Node3D.new()
	cic.name = "Compartment2_CIC"
	add_child(cic)

	# SpawnPoint safely inside CIC with >1.85m clearance to all walls & consoles, facing +Z toward CIC & Periscope
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 7.60)
	_spawn_point.rotation = Vector3(0.0, PI, 0.0)
	add_child(_spawn_point)

	# Live CIC Tactical Sonar & Depth SubViewport (512x256, disable_3d=true, UPDATE_ALWAYS, throttled 10 Hz)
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
	_add_static_box(cic, Vector3(1.98, 0.52, 10.50), Vector3(0.76, 1.04, 3.20), _m_hull_rib, true, "CICStarboardConsole")
	_add_static_box(cic, Vector3(2.10, 1.56, 10.50), Vector3(0.50, 1.12, 3.20), _m_bulkhead, true)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_texture = vp.get_texture()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.86, 0.92)
	qm.material = scr_mat
	var smi := MeshInstance3D.new()
	smi.mesh = qm
	smi.position = Vector3(1.83, 1.56, 10.50)
	smi.rotation.y = -PI * 0.5 # Faces -X into CIC!
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cic.add_child(smi)

	# Port Helm & Diving Control Console + 2 Swivel Helm Chairs (x = -1.96, z = +10.5)
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")
	_add_static_box(cic, Vector3(-1.98, 0.52, 10.50), Vector3(0.76, 1.04, 3.00), _m_hull_rib, true, "CICPortHelm")
	_add_static_box(cic, Vector3(-2.10, 1.50, 10.50), Vector3(0.48, 0.98, 3.00), _m_bulkhead, true)
	for hz: float in [9.75, 11.25]:
		# Aircraft-style submarine diving yoke & green status indicators
		_add_static_cyl(cic, Vector3(-1.55, 0.98, hz), 0.04, 0.04, 0.24, _m_stainless).rotation.z = PI * 0.5
		_add_static_box(cic, Vector3(-1.42, 0.98, hz), Vector3(0.05, 0.24, 0.36), m_dark, false)
		_add_static_box(cic, Vector3(-1.82, 1.48, hz), Vector3(0.04, 0.28, 0.42), m_green, false)
		# Bolted submarine helm chair
		_add_static_cyl(cic, Vector3(-1.12, 0.22, hz), 0.05, 0.20, 0.44, m_dark, true)
		_add_static_box(cic, Vector3(-1.12, 0.48, hz), Vector3(0.44, 0.09, 0.44), _m_vinyl_blue, false)
		_add_static_box(cic, Vector3(-0.92, 0.78, hz), Vector3(0.09, 0.54, 0.42), _m_vinyl_blue, false)

	# Periscope Well Column at (0.0, 0.0, +12.25) — leaves 1.45m+ walkable aisle on both Port & Starboard!
	_add_static_cyl(cic, Vector3(0.0, 1.45, 12.25), 0.20, 0.22, 2.90, _m_stainless, true, 16)
	_add_static_cyl(cic, Vector3(0.0, 0.14, 12.25), 0.36, 0.40, 0.28, _m_hull_rib, true, 16)
	# Brass fold-out periscope handles & eyepiece box at eye level (y = 1.62m)
	_add_static_box(cic, Vector3(0.0, 1.62, 12.00), Vector3(0.32, 0.18, 0.22), _m_bulkhead, false)
	_add_static_box(cic, Vector3(-0.28, 1.54, 11.98), Vector3(0.18, 0.04, 0.04), _m_brass, false)
	_add_static_box(cic, Vector3( 0.28, 1.54, 11.98), Vector3(0.18, 0.04, 0.04), _m_brass, false)

	# Conning Tower Ladder & Illuminated Escape Hatch ("exit_to_island": "[E] 🚪 Lên Boong Tàu Ngầm") at (0.0, 0.0, +13.95)
	_add_static_cyl(cic, Vector3(0.0, 2.74, 13.95), 0.58, 0.62, 0.34, _m_hull_rib, false, 16)
	_add_static_cyl(cic, Vector3(0.0, 2.86, 13.95), 0.48, 0.48, 0.06, _m_tube_lamp, false, 14)
	# Vertical yellow-steel submarine access ladder against aft face of escape trunk
	_add_static_box(cic, Vector3(-0.22, 1.42, 14.32), Vector3(0.045, 2.84, 0.045), _m_hazard_yellow, true)
	_add_static_box(cic, Vector3( 0.22, 1.42, 14.32), Vector3(0.045, 2.84, 0.045), _m_hazard_yellow, true)
	for rung_i in range(9):
		_add_static_box(cic, Vector3(0.0, 0.28 + float(rung_i) * 0.30, 14.32), Vector3(0.44, 0.035, 0.04), _m_hazard_yellow, false)

	_register_interactable("cic_status", "[E] 🧭 Kiểm Tra Bảng Điều Khiển CIC SSN-189", Vector3(1.15, 1.15, 10.50), 2.7)
	_register_interactable("exit_to_island", "[E] 🚪 Lên Boong Tàu Ngầm", Vector3(0.0, 1.25, 13.85), 2.5)
	_register_slot("sub_cic_helm", "operate_sub_helm", Vector3(-0.75, 0.0, 10.20), PI * 0.5)


func _build_compartment_3_captain_quarters() -> void:
	# Khoang Thuyền Trưởng & Sinh Hoạt (z: -5..+4): Captain's Bunk, Logbook Desk & 4-Outfit Uniform Locker
	var cabin := Node3D.new()
	cabin.name = "Compartment3_CaptainQuarters"
	add_child(cabin)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_khaki := _make_mat(Color(0.68, 0.60, 0.42), 0.78)
	var m_camo := _make_mat(Color(0.24, 0.38, 0.22), 0.82)
	var m_polo := _make_mat(Color(0.16, 0.46, 0.68), 0.78)

	# Captain's Built-In Teak Naval Bunk on Port Side (x = -1.72, z = -1.35)
	_add_static_box(cabin, Vector3(-1.72, 0.30, -1.35), Vector3(1.22, 0.60, 2.18), _m_wood_cabin, true, "CaptainBunk")
	_add_static_box(cabin, Vector3(-1.72, 0.67, -1.35), Vector3(1.12, 0.16, 2.06), _m_bed_white, false)
	_add_static_box(cabin, Vector3(-1.72, 0.77, -1.65), Vector3(1.14, 0.06, 1.38), _m_bed_navy, false)
	_add_static_box(cabin, Vector3(-1.72, 0.79, -0.52), Vector3(0.62, 0.12, 0.40), m_white, false)
	# Warm brass reading sconce above bunk
	_add_static_box(cabin, Vector3(-2.30, 1.52, -0.55), Vector3(0.12, 0.16, 0.26), _m_tube_lamp, false)

	# Captain's Logbook & Navigation Desk on Port-Forward (x = -1.80, z = +2.15)
	_add_static_box(cabin, Vector3(-1.80, 0.76, 2.15), Vector3(1.02, 0.07, 1.65), _m_wood_cabin, true, "CaptainLogbookDesk")
	_add_static_box(cabin, Vector3(-1.80, 0.37, 1.45), Vector3(0.92, 0.74, 0.12), _m_wood_cabin, true)
	_add_static_box(cabin, Vector3(-1.80, 0.37, 2.85), Vector3(0.92, 0.74, 0.12), _m_wood_cabin, true)
	# Open Captain's Logbook + Brass Chronometer + Chair
	_add_static_box(cabin, Vector3(-1.72, 0.815, 2.15), Vector3(0.38, 0.04, 0.52), m_white, false)
	_add_static_cyl(cabin, Vector3(-2.05, 0.84, 1.62), 0.10, 0.11, 0.08, _m_brass)
	_add_static_box(cabin, Vector3(-0.98, 0.24, 2.15), Vector3(0.46, 0.48, 0.46), _m_wood_cabin, true)

	# 4-Outfit Naval Officer Uniform Locker on Starboard Side (x = +1.92, z = -0.55)
	_add_static_box(cabin, Vector3(1.94, 1.12, -0.55), Vector3(0.76, 2.24, 2.20), _m_wood_cabin, true, "SubUniformLocker")
	var outfit_mats: Array[Material] = [m_white, m_khaki, m_camo, m_polo]
	for oi in range(4):
		var oz := -1.32 + float(oi) * 0.51
		_add_static_box(cabin, Vector3(1.56, 1.35, oz), Vector3(0.10, 0.76, 0.32), outfit_mats[oi], false)
	_add_static_box(cabin, Vector3(1.52, 1.18, -0.55), Vector3(0.02, 1.66, 2.02), _m_glass_shield, false)

	_register_interactable("sleep_bed", "[E] 🛏️ Nghỉ ngơi (Chọn 5 khung giờ)", Vector3(-0.90, 0.85, -1.35), 2.5)
	_register_interactable("wardrobe_4_outfits", "[E] 👔 Thay Trang Phục (4 bộ)", Vector3(1.15, 1.15, -0.55), 2.5)
	_register_slot("sub_captain_desk", "write_logbook", Vector3(-0.85, 0.0, 2.15), PI * 0.5)


func _build_compartment_4_galley() -> void:
	# Bếp Ăn Tàu Ngầm (z: -15..-6): Stainless Marine Galley Stove & Submarine Mess Table
	var gal := Node3D.new()
	gal.name = "Compartment4_Galley"
	add_child(gal)

	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")

	# Port Side: Gleaming Brushed Stainless Marine Galley Counter & Stove (x = -1.84, z = -10.50)
	_add_static_box(gal, Vector3(-1.84, 0.44, -10.50), Vector3(0.96, 0.88, 4.40), _m_stainless, true, "GalleyCounter")
	_add_static_box(gal, Vector3(-1.84, 0.90, -10.50), Vector3(1.02, 0.05, 4.46), _m_stainless, false)
	# Overhead stainless galley cabinets
	_add_static_box(gal, Vector3(-2.06, 2.04, -10.50), Vector3(0.52, 0.68, 4.20), _m_stainless, false)
	# 2-Burner Electric Marine Range + Hot Soup Cauldron + Coffee Urn
	_add_static_box(gal, Vector3(-1.82, 0.95, -9.75), Vector3(0.68, 0.06, 1.05), m_dark, false)
	_add_static_cyl(gal, Vector3(-1.82, 1.10, -9.55), 0.18, 0.17, 0.24, _m_stainless)
	_add_static_cyl(gal, Vector3(-1.82, 1.09, -11.35), 0.13, 0.14, 0.32, _m_stainless)
	_add_static_box(gal, Vector3(-1.68, 1.06, -11.35), Vector3(0.05, 0.06, 0.05), m_red, false)

	# Starboard Side: Bolted Submarine Mess Table & Blue-Vinyl Booths (x = +1.64, z = -10.50)
	_add_static_box(gal, Vector3(1.64, 0.76, -10.50), Vector3(1.10, 0.07, 2.10), m_white, true, "SubMessTable")
	_add_static_cyl(gal, Vector3(1.64, 0.37, -10.50), 0.10, 0.16, 0.74, _m_stainless, true)
	# North & South padded blue-vinyl mess benches
	for bz: float in [-8.75, -12.25]:
		_add_static_box(gal, Vector3(1.68, 0.24, bz), Vector3(1.16, 0.48, 0.64), _m_vinyl_blue, true)
		var back_z := bz + (0.28 if bz > -10.5 else -0.28)
		_add_static_box(gal, Vector3(1.68, 0.72, back_z), Vector3(1.16, 0.56, 0.12), _m_vinyl_blue, false)
	# Meal trays & stainless mugs on mess table
	for tz: float in [-10.95, -10.05]:
		_add_static_box(gal, Vector3(1.56, 0.81, tz), Vector3(0.42, 0.03, 0.32), _m_stainless, false)
		_add_static_cyl(gal, Vector3(1.88, 0.85, tz), 0.04, 0.04, 0.09, m_white)

	_register_interactable("cook_meal", "[E] 🍲 Dùng Bữa Ấm Bếp Tàu Ngầm (+40 Thể lực)", Vector3(-0.95, 1.05, -10.50), 2.8)
	_register_slot("sub_galley_mess", "eat_mess", Vector3(0.72, 0.0, -10.50), -PI * 0.5)


func _build_compartment_5_pwr_reactor() -> void:
	# Khoang Lò Phản Ứng Hạt Nhân PWR (z: -26..-16): Shielded Window + Glowing Authentic Cherenkov Blue Core!
	var pwr := Node3D.new()
	pwr.name = "Compartment5_PWRReactor"
	add_child(pwr)

	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")
	var m_red := WorldBuilderUtils.get_mat("beacon_red")

	# Shielded Containment Partition Wall at z = -23.30 with wide Radiation-Shielded Viewing Window!
	_add_static_box(pwr, Vector3(0.0, 0.46, -23.30), Vector3(HULL_W, 0.92, 0.34), _m_bulkhead, true, "ReactorShieldWallLower")
	_add_static_box(pwr, Vector3(0.0, 2.58, -23.30), Vector3(HULL_W, 0.64, 0.34), _m_bulkhead, true, "ReactorShieldWallUpper")
	_add_static_box(pwr, Vector3(-1.90, 1.60, -23.30), Vector3(1.00, 1.40, 0.34), _m_bulkhead, true)
	_add_static_box(pwr, Vector3( 1.90, 1.60, -23.30), Vector3(1.00, 1.40, 0.34), _m_bulkhead, true)
	# Yellow-Black Radiation Warning Window Frame & Thick Lead-Glass Viewing Pane
	_add_static_box(pwr, Vector3(0.0, 0.95, -23.12), Vector3(2.96, 0.09, 0.08), _m_hazard_yellow, false)
	_add_static_box(pwr, Vector3(0.0, 2.24, -23.12), Vector3(2.96, 0.09, 0.08), _m_hazard_yellow, false)
	_add_static_box(pwr, Vector3(0.0, 1.60, -23.30), Vector3(2.84, 1.32, 0.14), _m_glass_shield, true, "ReactorLeadGlass")

	# Authentic Cherenkov Blue (#1898ff) PWR Reactor Vessel Core inside Containment Chamber (z = -24.85)!
	# Deep sapphire heavy-water cooling pool tank
	_add_static_cyl(pwr, Vector3(0.0, 1.42, -24.85), 1.38, 1.38, 2.40, _m_cherenkov_water, false, 20)
	# Central glowing Cherenkov Blue nuclear fuel-rod core cluster
	_add_static_cyl(pwr, Vector3(0.0, 1.42, -24.85), 0.56, 0.56, 1.55, _cherenkov_core_mat, false, 18)
	for ri in range(6):
		var ang := (float(ri) / 6.0) * TAU
		_add_static_cyl(pwr, Vector3(cos(ang) * 0.78, 1.42, -24.85 + sin(ang) * 0.78), 0.11, 0.11, 1.85, _cherenkov_core_mat, false, 10)
	# Upper steel control-rod drive cap & primary coolant loops
	_add_static_cyl(pwr, Vector3(0.0, 2.52, -24.85), 0.92, 1.15, 0.42, _m_stainless, false, 16)
	for side_p: float in [-1.0, 1.0]:
		var loop := _add_static_cyl(pwr, Vector3(side_p * 1.42, 1.45, -24.55), 0.16, 0.16, 1.40, _m_stainless, false, 10)
		loop.rotation.z = PI * 0.5

	# Reactor Monitoring & Control Console on Port Side (x = -1.86, z = -20.20)
	_add_static_box(pwr, Vector3(-1.88, 0.54, -20.20), Vector3(0.84, 1.08, 2.60), _m_hull_rib, true, "ReactorControlConsole")
	_add_static_box(pwr, Vector3(-2.04, 1.52, -20.20), Vector3(0.52, 0.96, 2.60), _m_bulkhead, true)
	# Glowing Cherenkov output meter bars + green safety LEDs + red SCRAM button cover
	for bi in range(4):
		_add_static_box(pwr, Vector3(-1.76, 1.54, -21.05 + float(bi) * 0.45), Vector3(0.04, 0.44, 0.24), _cherenkov_core_mat, false)
	_add_static_box(pwr, Vector3(-1.76, 1.24, -19.25), Vector3(0.05, 0.12, 0.22), m_green, false)
	_add_static_box(pwr, Vector3(-1.58, 1.12, -19.35), Vector3(0.14, 0.08, 0.14), m_red, false)
	# Starboard secondary cooling pump manifold
	_add_static_cyl(pwr, Vector3(1.88, 0.95, -20.20), 0.42, 0.46, 1.90, _m_hull_rib, true, 14)
	_add_static_box(pwr, Vector3(1.42, 1.35, -20.20), Vector3(0.08, 0.22, 0.22), m_dark, false)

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
