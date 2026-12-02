extends Node3D
class_name CommanderOfficeInterior

## Prestigious Island Commander's Private Office ("Phòng Làm Việc Đảo Trưởng" — building_id: "commander_office")
## 14m x 11m x 4.0m with polished walnut floor, red carpet runner, Ho Chi Minh Bust + National & Party Flags,
## Executive Mahogany Desk with Bright Red Naval Region 4 Hotline Phone & Live SubViewport Island Status Monitor,
## East Glowing Tactical Map Wall (SubViewport live archipelago plot of SSN-189, CQ-01, DK1/15 & radar sweep!),
## dedicated "chief_of_staff_stand" ActivitySlot, plus TWO portals: "exit_to_island" and "portal:hq_command".

const ROOM_W: float = 14.0
const ROOM_D: float = 11.0
const ROOM_H: float = 4.00
const SCREEN_REDRAW_INTERVAL: float = 0.10 # ~10 Hz Metal-friendly redraw throttle

var _building_id: String = "commander_office"
var _building_name: String = "Phòng Làm Việc Đảo Trưởng"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _status_canvas: Control = null
var _tacmap_canvas: Control = null
var _redraw_accum: float = 0.0
var _sweep_angle: float = 0.0

var _m_floor: StandardMaterial3D = null
var _m_carpet: StandardMaterial3D = null
var _m_carpet_gold: StandardMaterial3D = null
var _m_wall_ivory: StandardMaterial3D = null
var _m_panel_wood: StandardMaterial3D = null
var _m_ceiling: StandardMaterial3D = null
var _m_mahogany: StandardMaterial3D = null
var _m_leather: StandardMaterial3D = null
var _m_marble: StandardMaterial3D = null
var _m_velvet_red: StandardMaterial3D = null
var _m_bronze: StandardMaterial3D = null
var _m_hotline_red: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_cyan_trim: StandardMaterial3D = null


class StatusMonitorCanvas extends Control:
	var clock_str: String = "06:45"
	var day_num: int = 1
	var weather_vi: String = "Biển lặng"
	var wind_val: float = 0.45
	var wave_val: float = 0.62
	var sub_pos: Vector2 = Vector2(68.0, 18.0)
	var aux_pos: Vector2 = Vector2(106.0, -16.5)
	var pulse_t: float = 0.0

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.08, 0.14))
		draw_rect(Rect2(6, 6, sz.x - 12, sz.y - 12), Color(0.12, 0.56, 0.78), false, 2.0)

		# Header bar
		draw_rect(Rect2(10, 10, sz.x - 20, 34), Color(0.58, 0.10, 0.10))
		draw_string(font, Vector2(20, 33), "TRUNG TAM CHI HUY DAO TRUONG SA LON", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.92, 0.55))

		# Live Clock & Day badge
		draw_string(font, Vector2(20, 74), "GIO DAO: %s   |   NGAY %d" % [clock_str, day_num], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.45, 0.96, 1.0))
		draw_string(font, Vector2(20, 102), "THOI TIET: %s   |   GIO: %.1f m/s   |   SONG: %.2f m" % [weather_vi.to_upper(), wind_val * 12.0, wave_val], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.86, 0.94, 0.98))

		# Divider
		draw_line(Vector2(18, 118), Vector2(sz.x - 18, 118), Color(0.18, 0.50, 0.68), 1.5)

		# Readiness & Asset Telemetry
		var status_col := Color(0.25, 1.0, 0.48) if (int(pulse_t * 2.0) % 2 == 0) else Color(0.15, 0.85, 0.38)
		draw_circle(Vector2(28, 142), 6.0, status_col)
		draw_string(font, Vector2(44, 148), "TRANG THAI SSCD: CAP 1 - AN TOAN CHU QUYEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.32, 1.0, 0.56))
		draw_string(font, Vector2(20, 178), "SSN-189 BACH DANG : X=%6.1f  Z=%6.1f  [SAN SANG]" % [sub_pos.x, sub_pos.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.42, 0.90, 1.0))
		draw_string(font, Vector2(20, 200), "XUONG CQ-01       : X=%6.1f  Z=%6.1f  [TRUC CAU]" % [aux_pos.x, aux_pos.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.48, 0.96, 0.62))
		draw_string(font, Vector2(20, 222), "NHA GIAN DK1/15   : (1555, 1315)  |  VUNG 4 HOTLINE: OK", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.84, 0.40))

		# Live signal waveform bar at bottom
		var bx := 20.0
		for i in range(28):
			var h := 6.0 + absf(sin(pulse_t * 3.5 + float(i) * 0.45)) * 12.0
			draw_rect(Rect2(bx + float(i) * 16.5, sz.y - 16.0 - h, 11.0, h), Color(0.14, 0.72, 0.90, 0.75))


class TacticalMapWallCanvas extends Control:
	var sweep_rad: float = 0.0
	var sub_pos: Vector2 = Vector2(68.0, 18.0)
	var aux_pos: Vector2 = Vector2(106.0, -16.5)
	var clock_str: String = "06:45"
	var weather_vi: String = "Biển lặng"

	func _world_to_map(wx: float, wz: float, center: Vector2, scale_px: float) -> Vector2:
		# Truong Sa Island center is (0, -240); map spans +-650m nicely around island + shows DK1 indicator edge
		return center + Vector2(wx * scale_px, (wz + 180.0) * scale_px)

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		var center := Vector2(sz.x * 0.5, sz.y * 0.52)
		var scale_px := 0.34 # 100m = 34px

		# Deep bathymetric radar background
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.07, 0.12))

		# Subtle tactical grid
		for gx in range(0, int(sz.x), 32):
			draw_line(Vector2(float(gx), 40.0), Vector2(float(gx), sz.y - 26.0), Color(0.06, 0.22, 0.32, 0.55), 1.0)
		for gy in range(40, int(sz.y) - 20, 32):
			draw_line(Vector2(0.0, float(gy)), Vector2(sz.x, float(gy)), Color(0.06, 0.22, 0.32, 0.55), 1.0)

		# Range rings centered on Dao Truong Sa Lon
		var island_pt := _world_to_map(0.0, -240.0, center, scale_px)
		for r in [65.0, 125.0, 185.0, 235.0]:
			draw_arc(island_pt, r, 0.0, TAU, 48, Color(0.10, 0.52, 0.68, 0.45), 1.4)

		# Sweeping radar wedge & glowing sweep arm
		var sweep_r := 238.0
		var s_end := island_pt + Vector2(cos(sweep_rad), sin(sweep_rad)) * sweep_r
		for ti in range(8):
			var a := sweep_rad - float(ti) * 0.055
			var alpha := (1.0 - float(ti) / 8.0) * 0.22
			var p := island_pt + Vector2(cos(a), sin(a)) * sweep_r
			draw_line(island_pt, p, Color(0.16, 0.92, 0.84, alpha), 3.0)
		draw_line(island_pt, s_end, Color(0.45, 1.0, 0.94, 0.95), 2.2)

		# Dao Truong Sa Lon superellipse contour + Runway 09/27 + Naval Pier
		var pts := PackedVector2Array()
		for i in range(40):
			var ang := (float(i) / 40.0) * TAU
			var rx := 304.0 * scale_px
			var rz := 172.0 * scale_px
			pts.append(island_pt + Vector2(cos(ang) * rx, sin(ang) * rz))
		draw_colored_polygon(pts, Color(0.10, 0.38, 0.26, 0.78))
		draw_polyline(pts, Color(0.32, 0.95, 0.62, 0.92), 2.0)

		# Runway 09/27 & Naval Pier markers
		var rwy_a := _world_to_map(-170.0, -326.0, center, scale_px)
		var rwy_b := _world_to_map( 170.0, -326.0, center, scale_px)
		draw_line(rwy_a, rwy_b, Color(0.95, 0.95, 0.85, 0.85), 4.0)
		var pier_a := _world_to_map(10.0, -2.0, center, scale_px)
		var pier_b := _world_to_map(224.0, -2.0, center, scale_px)
		draw_line(pier_a, pier_b, Color(0.82, 0.88, 0.94, 0.85), 4.0)
		draw_string(font, island_pt + Vector2(-64, 4), "DAO TRUONG SA LON", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.98, 0.82))

		# Live SSN-189 Bạch Đằng Submarine Blip (clamped cleanly inside viewport!)
		var ssn_pt := _world_to_map(sub_pos.x, sub_pos.y, center, scale_px)
		ssn_pt.x = clampf(ssn_pt.x, 34.0, sz.x - 34.0)
		ssn_pt.y = clampf(ssn_pt.y, 58.0, sz.y - 42.0)
		var d := 8.5
		var diamond := PackedVector2Array([
			ssn_pt + Vector2(0, -d), ssn_pt + Vector2(d, 0),
			ssn_pt + Vector2(0,  d), ssn_pt + Vector2(-d, 0),
		])
		draw_colored_polygon(diamond, Color(0.18, 0.94, 1.0))
		draw_arc(ssn_pt, 13.0 + sin(sweep_rad * 3.0) * 3.0, 0.0, TAU, 16, Color(0.18, 0.94, 1.0, 0.65), 1.5)
		draw_string(font, ssn_pt + Vector2(12, 4), "SSN-189", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.45, 0.98, 1.0))

		# Live CQ-01 Patrol Boat Blip
		var cq_pt := _world_to_map(aux_pos.x, aux_pos.y, center, scale_px)
		cq_pt.x = clampf(cq_pt.x, 34.0, sz.x - 34.0)
		cq_pt.y = clampf(cq_pt.y, 58.0, sz.y - 42.0)
		var tri := PackedVector2Array([
			cq_pt + Vector2(0, -7), cq_pt + Vector2(6, 6), cq_pt + Vector2(-6, 6),
		])
		draw_colored_polygon(tri, Color(0.28, 1.0, 0.48))
		draw_string(font, cq_pt + Vector2(10, 4), "CQ-01", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.42, 1.0, 0.58))

		# Offshore DK1/15 Platform SE Bearing Marker
		var dk1_pt := Vector2(sz.x - 94.0, sz.y - 54.0)
		draw_rect(Rect2(dk1_pt - Vector2(7, 7), Vector2(14, 14)), Color(1.0, 0.72, 0.16))
		draw_arc(dk1_pt, 12.0, 0.0, TAU, 14, Color(1.0, 0.78, 0.24, 0.70), 1.4)
		draw_string(font, dk1_pt + Vector2(-28, -14), "DK1/15 (SE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.84, 0.36))

		# Top Header & Bottom Telemetry Footer
		draw_rect(Rect2(0, 0, sz.x, 38), Color(0.04, 0.14, 0.24, 0.95))
		draw_string(font, Vector2(14, 25), "BAN DO CHIEN THUAT QUAN DAO TRUONG SA  [LIVE]", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.45, 0.96, 1.0))
		draw_rect(Rect2(0, sz.y - 26, sz.x, 26), Color(0.04, 0.12, 0.20, 0.95))
		draw_string(font, Vector2(14, sz.y - 8), "UTC+7 %s  |  %s  |  RADAR TAC CHIEN: HOAT DONG" % [clock_str, weather_vi.to_upper()], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.76, 0.92, 0.98))
		draw_rect(Rect2(2, 2, sz.x - 4, sz.y - 4), Color(0.16, 0.78, 0.94), false, 3.0)


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_lighting_and_environment()
	_build_room_shell()
	_build_spawn_and_portals()
	_build_ho_chi_minh_bust_and_flags()
	_build_commander_executive_desk()
	_build_tactical_map_wall()
	_build_reception_and_bookshelf()
	_update_live_screens()


func _process(delta: float) -> void:
	_sweep_angle = fposmod(_sweep_angle + delta * 1.15, TAU)
	_redraw_accum += delta
	if _redraw_accum >= SCREEN_REDRAW_INTERVAL:
		_redraw_accum = 0.0
		_update_live_screens()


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
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 3.35))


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
		"portal:hq_command":
			return {
				"toast": "Di chuyển sang Sảnh Đài Chỉ Huy...",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "hq_command",
			}
		"commander_desk":
			return {
				"toast": "Mở Trung Tâm Điều Hành Chỉ Huy Đảo Trường Sa...",
				"modal": "commander_ops",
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
	_m_floor = _make_mat(Color(0.38, 0.24, 0.14), 0.45)
	_m_carpet = _make_mat(Color(0.68, 0.10, 0.11), 0.92)
	_m_carpet_gold = _make_mat(Color(0.92, 0.76, 0.22), 0.65)
	_m_wall_ivory = _make_mat(Color(0.93, 0.90, 0.83), 0.80)
	_m_panel_wood = _make_mat(Color(0.32, 0.18, 0.10), 0.56)
	_m_ceiling = _make_mat(Color(0.95, 0.94, 0.91), 0.84)
	_m_mahogany = _make_mat(Color(0.28, 0.13, 0.08), 0.42)
	_m_leather = _make_mat(Color(0.14, 0.11, 0.10), 0.52)
	_m_marble = _make_mat(Color(0.92, 0.91, 0.88), 0.30)
	_m_velvet_red = _make_mat(Color(0.64, 0.07, 0.08), 0.88)
	_m_bronze = _make_mat(Color(0.84, 0.66, 0.28), 0.34, 0.55)
	_m_hotline_red = _make_mat(Color(0.92, 0.10, 0.09), 0.28, 0.10)

	_m_led_white = StandardMaterial3D.new()
	_m_led_white.albedo_color = Color(1.0, 0.97, 0.90)
	_m_led_white.emission_enabled = true
	_m_led_white.emission = Color(1.0, 0.95, 0.84)
	_m_led_white.emission_energy_multiplier = 2.4

	_m_cyan_trim = StandardMaterial3D.new()
	_m_cyan_trim.albedo_color = Color(0.18, 0.86, 0.96)
	_m_cyan_trim.emission_enabled = true
	_m_cyan_trim.emission = Color(0.18, 0.88, 1.0)
	_m_cyan_trim.emission_energy_multiplier = 1.9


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
	env.background_color = Color(0.11, 0.11, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.65, 0.60, 0.54)
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	add_child(we)

	# 3 Ceremonial Warm-Neutral Non-Shadow OmniLight3D + Recessed Emissive Ceiling Panels
	var lights: Array[Array] = [
		[Vector3(0.0, 3.55, -2.5), Color(1.0, 0.94, 0.80), 1.65, 19.0],
		[Vector3(0.0, 3.55,  2.2), Color(1.0, 0.92, 0.78), 1.45, 18.0],
		[Vector3(4.2, 3.55, -0.4), Color(0.84, 0.94, 1.0), 1.25, 16.0], # Cool fill near tactical map wall
	]
	for i in range(lights.size()):
		var l := OmniLight3D.new()
		l.name = "OfficeLight_%d" % (i + 1)
		l.position = lights[i][0]
		l.light_color = lights[i][1]
		l.light_energy = lights[i][2]
		l.omni_range = lights[i][3]
		l.shadow_enabled = false
		l.light_bake_mode = Light3D.BAKE_STATIC
		add_child(l)

	# 4 Emissive Ceiling Troffers
	for tx in [-3.4, 3.4]:
		for tz in [-2.6, 2.2]:
			_add_static_box(self, Vector3(tx, ROOM_H - 0.04, tz), Vector3(1.85, 0.06, 0.75), _m_led_white, false)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 7.0
	var hd := ROOM_D * 0.5 # 5.5
	var wt := 0.36

	# Sealed Floor top strictly at Y = 0.0
	_add_static_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor, true, "Floor")
	# Sealed Ceiling at Y = 4.00
	_add_static_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, "Ceiling")

	# 4 Sealed Walls
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_ivory, true, "WallNorth")
	_add_static_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_ivory, true, "WallSouth")
	_add_static_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_ivory, true, "WallWest")
	_add_static_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_ivory, true, "WallEast")

	# Prestigious Mahogany Wood Paneling around lower 1.55m
	_add_static_box(shell, Vector3(0.0, 0.775, -hd + 0.04), Vector3(ROOM_W, 1.55, 0.08), _m_panel_wood, false)
	_add_static_box(shell, Vector3(0.0, 0.775,  hd - 0.04), Vector3(ROOM_W, 1.55, 0.08), _m_panel_wood, false)
	_add_static_box(shell, Vector3(-hw + 0.04, 0.775, 0.0), Vector3(0.08, 1.55, ROOM_D), _m_panel_wood, false)
	_add_static_box(shell, Vector3( hw - 0.04, 0.775, 0.0), Vector3(0.08, 1.55, ROOM_D), _m_panel_wood, false)

	# Crimson Ceremonial Carpet Runner with Gold Borders down the center
	_add_static_box(shell, Vector3(0.0, 0.010, 0.90), Vector3(3.60, 0.02, 8.60), _m_carpet, false)
	_add_static_box(shell, Vector3(-1.68, 0.015, 0.90), Vector3(0.10, 0.015, 8.40), _m_carpet_gold, false)
	_add_static_box(shell, Vector3( 1.68, 0.015, 0.90), Vector3(0.10, 0.015, 8.40), _m_carpet_gold, false)


func _build_spawn_and_portals() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 3.35)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Portal 1: South Exit Door -> East Wing HQ outside ("exit_to_island")
	var exit_d := Node3D.new()
	exit_d.name = "ExitDoor"
	exit_d.position = Vector3(0.0, 0.0, ROOM_D * 0.5 - 0.08)
	add_child(exit_d)
	_add_static_box(exit_d, Vector3(0.0, 1.28, 0.0), Vector3(2.12, 2.56, 0.16), _m_mahogany, false)
	_add_static_box(exit_d, Vector3(-0.46, 1.18, -0.05), Vector3(0.88, 2.34, 0.08), _m_panel_wood, false)
	_add_static_box(exit_d, Vector3( 0.46, 1.18, -0.05), Vector3(0.88, 2.34, 0.08), _m_panel_wood, false)
	_add_static_box(exit_d, Vector3(-0.10, 1.05, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false)
	_add_static_box(exit_d, Vector3( 0.10, 1.05, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false)
	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", Vector3(0.0, 1.15, 4.95), 2.6)

	# Portal 2: West Ceremonial Double Doors -> HQ Command Hall ("portal:hq_command")
	var hq_d := Node3D.new()
	hq_d.name = "PortalToHQCommand"
	hq_d.position = Vector3(-ROOM_W * 0.5 + 0.08, 0.0, 1.85)
	add_child(hq_d)
	_add_static_box(hq_d, Vector3(0.0, 1.32, 0.0), Vector3(0.16, 2.64, 2.24), _m_mahogany, false)
	_add_static_box(hq_d, Vector3(0.05, 1.22, -0.50), Vector3(0.08, 2.40, 0.94), _m_panel_wood, false)
	_add_static_box(hq_d, Vector3(0.05, 1.22,  0.50), Vector3(0.08, 2.40, 0.94), _m_panel_wood, false)
	_add_static_box(hq_d, Vector3(0.10, 1.08, -0.10), Vector3(0.05, 0.26, 0.05), m_gold, false)
	_add_static_box(hq_d, Vector3(0.10, 1.08,  0.10), Vector3(0.05, 0.26, 0.05), m_gold, false)
	# Overhead gilded brass sign plaque
	_add_static_box(hq_d, Vector3(0.08, 2.86, 0.0), Vector3(0.06, 0.28, 1.56), _m_velvet_red, false)
	_add_static_box(hq_d, Vector3(0.11, 2.86, 0.0), Vector3(0.03, 0.20, 1.44), m_gold, false)
	_register_interactable("portal:hq_command", "[E] 🏛️ Sang Sảnh Đài Chỉ Huy", Vector3(-6.35, 1.20, 1.85), 2.7)


func _build_ho_chi_minh_bust_and_flags() -> void:
	# North Wall Ceremonial Alcove: Tượng Bác Hồ on red-draped marble pedestal + National & Party Flags
	var shrine := Node3D.new()
	shrine.name = "HoChiMinhBustAndFlags"
	shrine.position = Vector3(0.0, 0.0, -4.90)
	add_child(shrine)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")

	# Deep velvet crimson backdrop drapery panel
	_add_static_box(shrine, Vector3(0.0, 2.00, -0.50), Vector3(5.60, 3.60, 0.10), _m_velvet_red, false)
	_add_static_box(shrine, Vector3(0.0, 3.74, -0.45), Vector3(5.80, 0.14, 0.16), m_gold, false)
	_add_static_box(shrine, Vector3(0.0, 3.64, -0.38), Vector3(3.20, 0.05, 0.06), _m_led_white, false)

	# Stepped White Marble Pedestal draped with crimson velvet cloth
	_add_static_box(shrine, Vector3(0.0, 0.14, 0.0), Vector3(1.36, 0.28, 1.06), _m_marble, true, "BustPedestal")
	_add_static_box(shrine, Vector3(0.0, 0.86, 0.0), Vector3(0.92, 1.18, 0.72), _m_marble, true)
	_add_static_box(shrine, Vector3(0.0, 1.46, 0.0), Vector3(1.04, 0.10, 0.84), _m_velvet_red, false)
	_add_static_box(shrine, Vector3(0.0, 1.05, 0.37), Vector3(0.62, 0.82, 0.04), _m_velvet_red, false)
	_add_static_box(shrine, Vector3(0.0, 0.65, 0.38), Vector3(0.62, 0.06, 0.05), m_gold, false)

	# Sculpted Golden-Bronze Bust of President Ho Chi Minh
	_add_static_box(shrine, Vector3(0.0, 1.56, 0.0), Vector3(0.46, 0.12, 0.34), _m_bronze, false)
	_add_static_box(shrine, Vector3(0.0, 1.80, 0.0), Vector3(0.58, 0.38, 0.30), _m_bronze, false) # Shoulders & collar
	_add_static_cyl(shrine, Vector3(0.0, 2.04, 0.0), 0.10, 0.12, 0.16, _m_bronze) # Neck
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.175
	hs.height = 0.40
	hs.radial_segments = 14
	hs.rings = 8
	hs.material = _m_bronze
	head.mesh = hs
	head.position = Vector3(0.0, 2.24, 0.01)
	head.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	shrine.add_child(head)
	_add_static_cyl(shrine, Vector3(0.0, 2.06, 0.13), 0.08, 0.03, 0.16, _m_bronze, false, 8) # Beard silhouette

	# Flanking National Flag (Left: Red + Gold Star) & Party Flag (Right: Red + Gold Emblem)
	for side: float in [-1.0, 1.0]:
		var fx: float = side * 2.15
		_add_static_cyl(shrine, Vector3(fx, 0.09, -0.10), 0.24, 0.28, 0.18, _m_mahogany, true)
		_add_static_cyl(shrine, Vector3(fx, 1.72, -0.10), 0.035, 0.045, 3.20, m_gold)
		_add_static_cyl(shrine, Vector3(fx, 3.40, -0.10), 0.01, 0.08, 0.22, m_gold)
		# Draped vertical flag banner
		_add_static_box(shrine, Vector3(fx - side * 0.42, 2.48, -0.08), Vector3(0.86, 1.48, 0.05), m_red, false)
		# Gold Star (left) or Gold Party Emblem (right)
		if side < 0.0:
			_add_static_box(shrine, Vector3(fx + 0.42, 2.55, -0.04), Vector3(0.32, 0.32, 0.03), m_gold, false)
		else:
			_add_static_cyl(shrine, Vector3(fx - 0.42, 2.55, -0.04), 0.15, 0.15, 0.03, m_gold).rotation.x = PI * 0.5
			_add_static_box(shrine, Vector3(fx - 0.42, 2.55, -0.03), Vector3(0.28, 0.07, 0.04), m_gold, false)


func _build_commander_executive_desk() -> void:
	var desk := Node3D.new()
	desk.name = "CommanderExecutiveDesk"
	desk.position = Vector3(0.0, 0.0, -2.25)
	add_child(desk)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")

	# Grand Executive Mahogany Desk (3.20m x 1.16m x 0.80m)
	_add_static_box(desk, Vector3(0.0, 0.77, 0.0), Vector3(3.20, 0.08, 1.16), _m_mahogany, true, "DeskTop")
	_add_static_box(desk, Vector3(-1.12, 0.37, 0.0), Vector3(0.82, 0.74, 1.02), _m_mahogany, true)
	_add_static_box(desk, Vector3( 1.12, 0.37, 0.0), Vector3(0.82, 0.74, 1.02), _m_mahogany, true)
	_add_static_box(desk, Vector3(0.0, 0.38, 0.42), Vector3(1.50, 0.70, 0.08), _m_panel_wood, true)
	# Leather desk blotter + golden trim plaque + operational dossier folder
	_add_static_box(desk, Vector3(0.0, 0.818, 0.04), Vector3(1.10, 0.015, 0.64), _m_leather, false)
	_add_static_box(desk, Vector3(0.0, 0.86, 0.42), Vector3(0.64, 0.10, 0.08), m_gold, false)
	_add_static_box(desk, Vector3(-0.08, 0.835, 0.04), Vector3(0.42, 0.025, 0.30), m_white, false)

	# Bright Red Hotline Phone ("Đường Dây Nóng Vùng 4 Hải Quân") on Left side of desk
	var phone := Node3D.new()
	phone.name = "NavalRegion4Hotline"
	phone.position = Vector3(-1.05, 0.81, 0.14)
	phone.rotation.y = 0.28
	desk.add_child(phone)
	_add_static_box(phone, Vector3(0.0, 0.06, 0.0), Vector3(0.28, 0.12, 0.24), _m_hotline_red, false)
	_add_static_box(phone, Vector3(0.0, 0.14, -0.02), Vector3(0.32, 0.06, 0.08), _m_hotline_red, false)
	_add_static_cyl(phone, Vector3(-0.14, 0.13, -0.02), 0.045, 0.045, 0.08, _m_hotline_red).rotation.z = PI * 0.5
	_add_static_cyl(phone, Vector3( 0.14, 0.13, -0.02), 0.045, 0.045, 0.08, _m_hotline_red).rotation.z = PI * 0.5
	# Glowing green "VUNG 4 LINE READY" indicator LED
	_add_static_box(phone, Vector3(0.09, 0.125, 0.08), Vector3(0.04, 0.02, 0.04), m_green, false)

	# Live Island Status Report Monitor (SubViewport 512x256, throttled 10Hz) on Right side of desk!
	var vp := SubViewport.new()
	vp.name = "IslandStatusViewport"
	vp.size = Vector2i(512, 256)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(vp)

	var canvas := StatusMonitorCanvas.new()
	canvas.size = Vector2(512.0, 256.0)
	vp.add_child(canvas)
	_status_canvas = canvas

	var mon := Node3D.new()
	mon.name = "IslandStatusMonitor"
	mon.position = Vector3(0.95, 0.81, -0.05)
	mon.rotation.y = -0.45 # Angled crisply toward Commander & standing visitors
	desk.add_child(mon)
	_add_static_box(mon, Vector3(0.0, 0.03, 0.0), Vector3(0.28, 0.04, 0.22), m_dark, false)
	_add_static_box(mon, Vector3(0.0, 0.16, -0.04), Vector3(0.08, 0.24, 0.06), m_dark, false)
	_add_static_box(mon, Vector3(0.0, 0.42, 0.0), Vector3(0.94, 0.52, 0.05), m_dark, false)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_texture = vp.get_texture()
	var scr_quad := QuadMesh.new()
	scr_quad.size = Vector2(0.86, 0.44)
	scr_quad.material = scr_mat
	var scr_mi := MeshInstance3D.new()
	scr_mi.mesh = scr_quad
	scr_mi.position = Vector3(0.0, 0.42, 0.032)
	scr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon.add_child(scr_mi)

	# High-Back Commander Leather Swivel Chair behind desk
	_add_static_cyl(desk, Vector3(0.0, 0.24, -0.96), 0.05, 0.34, 0.46, m_dark, true)
	_add_static_box(desk, Vector3(0.0, 0.52, -0.96), Vector3(0.66, 0.12, 0.62), _m_leather, false)
	_add_static_box(desk, Vector3(0.0, 1.00, -1.24), Vector3(0.64, 0.88, 0.14), _m_leather, false)

	# 2 Briefing Visitor Chairs in front of desk
	for side_v in [-0.95, 0.95]:
		_add_static_box(desk, Vector3(side_v, 0.24, 1.20), Vector3(0.60, 0.46, 0.58), _m_leather, true)
		_add_static_box(desk, Vector3(side_v, 0.68, 1.46), Vector3(0.60, 0.54, 0.12), _m_leather, false)

	_register_interactable("commander_desk", "[E] 🎖️ Trung Tâm Điều Hành Chỉ Huy", Vector3(0.0, 1.05, -1.25), 3.0)
	_register_slot("commander_chair", "commander_desk", Vector3(0.0, 0.0, -3.20), PI)
	_register_slot("briefing_guest_1", "briefing", Vector3(-0.95, 0.0, -0.65), 0.0)
	_register_slot("briefing_guest_2", "briefing", Vector3( 0.95, 0.0, -0.65), 0.0)


func _build_tactical_map_wall() -> void:
	# East Wall Glowing 2D Tactical Archipelago Map (SubViewport 512x512!)
	var vp := SubViewport.new()
	vp.name = "TacticalMapViewport"
	vp.size = Vector2i(512, 512)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(vp)

	var canvas := TacticalMapWallCanvas.new()
	canvas.size = Vector2(512.0, 512.0)
	vp.add_child(canvas)
	_tacmap_canvas = canvas

	var wall_display := Node3D.new()
	wall_display.name = "GlowingTacticalMapWall"
	wall_display.position = Vector3(ROOM_W * 0.5 - 0.10, 2.08, -0.45)
	wall_display.rotation.y = -PI * 0.5 # Faces -X into the office
	add_child(wall_display)

	var m_frame := WorldBuilderUtils.get_mat("navy_steel")
	_add_static_box(wall_display, Vector3(0.0, 0.0, -0.05), Vector3(4.50, 2.75, 0.10), m_frame, true, "TacticalMapFrame")
	_add_static_box(wall_display, Vector3(0.0,  1.40, 0.01), Vector3(4.56, 0.06, 0.06), _m_cyan_trim, false)
	_add_static_box(wall_display, Vector3(0.0, -1.40, 0.01), Vector3(4.56, 0.06, 0.06), _m_cyan_trim, false)

	var map_mat := StandardMaterial3D.new()
	map_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	map_mat.albedo_texture = vp.get_texture()
	var map_quad := QuadMesh.new()
	map_quad.size = Vector2(4.24, 2.52)
	map_quad.material = map_mat
	var map_mi := MeshInstance3D.new()
	map_mi.mesh = map_quad
	map_mi.position = Vector3(0.0, 0.0, 0.025)
	map_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_display.add_child(map_mi)

	# Briefing credenza shelf directly under the tactical map
	_add_static_box(self, Vector3(ROOM_W * 0.5 - 0.45, 0.36, -0.45), Vector3(0.68, 0.72, 4.30), _m_mahogany, true)

	# Dedicated ActivitySlot for Thiếu tá Tham mưu trưởng standing beside the Tactical Map Wall!
	_register_slot("chief_of_staff_stand", "brief_tactical_map", Vector3(4.85, 0.0, -0.45), -PI * 0.5)


func _build_reception_and_bookshelf() -> void:
	# West Wall North Section: Military Archive Bookshelf & Diplomatic Side Credenza
	var rec := Node3D.new()
	rec.name = "ArchiveBookshelf"
	add_child(rec)

	var book_colors: Array[Color] = [
		Color(0.64, 0.12, 0.12), Color(0.12, 0.28, 0.48),
		Color(0.18, 0.42, 0.22), Color(0.72, 0.54, 0.16),
	]
	var book_mats: Array[StandardMaterial3D] = []
	for bc in book_colors:
		book_mats.append(_make_mat(bc, 0.76))

	# Tall Mahogany Military Archive Bookcase at x = -6.55, z = -2.35
	_add_static_box(rec, Vector3(-6.58, 1.25, -2.35), Vector3(0.68, 2.50, 3.20), _m_mahogany, true, "MilitaryArchiveShelf")
	for si in range(4):
		var sy := 0.55 + float(si) * 0.48
		for bi in range(9):
			var bz := -3.65 + float(bi) * 0.32
			_add_static_box(rec, Vector3(-6.40, sy, bz), Vector3(0.28, 0.34, 0.24), book_mats[(si + bi) % book_mats.size()], false)


func _update_live_screens() -> void:
	var clock_s := "06:45"
	var day_n := 1
	var weather_s := "Biển lặng"
	var wind_v := 0.45
	var wave_v := 0.62
	var s_pos := Vector2(68.0, 18.0)
	var a_pos := Vector2(106.0, -16.5)

	if _game_state != null:
		if _game_state.has_method("get_time_string"):
			clock_s = str(_game_state.call("get_time_string"))
		if _game_state.has_method("get_weather_label_vi"):
			weather_s = str(_game_state.call("get_weather_label_vi"))
		day_n = int(_game_state.get("day_count"))
		wind_v = float(_game_state.get("wind_strength"))
		wave_v = float(_game_state.get("wave_height"))
		s_pos = _game_state.get("sub_pos") as Vector2
		a_pos = _game_state.get("aux_pos") as Vector2

	if _status_canvas is StatusMonitorCanvas:
		var sc := _status_canvas as StatusMonitorCanvas
		sc.clock_str = clock_s
		sc.day_num = day_n
		sc.weather_vi = weather_s
		sc.wind_val = wind_v
		sc.wave_val = wave_v
		sc.sub_pos = s_pos
		sc.aux_pos = a_pos
		sc.pulse_t = _sweep_angle
		sc.queue_redraw()

	if _tacmap_canvas is TacticalMapWallCanvas:
		var tc := _tacmap_canvas as TacticalMapWallCanvas
		tc.sweep_rad = _sweep_angle
		tc.sub_pos = s_pos
		tc.aux_pos = a_pos
		tc.clock_str = clock_s
		tc.weather_vi = weather_s
		tc.queue_redraw()
