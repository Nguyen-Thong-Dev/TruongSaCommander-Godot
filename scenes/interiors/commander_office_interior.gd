extends Node3D
class_name CommanderOfficeInterior

## Prestigious Island Commander's Private Office ("Phòng Làm Việc Thủ Trưởng" — building_id: "commander_office")
## V2.0 Phase 4 Overhaul (14m x 11m x 4.0m, Metal iOS 60 FPS):
## - ZERO LightmapGI! Real soft-shadow OmniLight3D + Ceremonial SpotLight3D + warm fill via InteriorVisualUtils
## - Dignified multi-part sculpted bronze Ho Chi Minh bust on marble/velvet pedestal flanked by crisp vn_flag.png,
##   art_party_flag.png & national_emblem.png
## - Heavy mahogany executive desk with glass overlay, glowing green banker's lamp, red Hotline Vùng 4 phone,
##   open silver laptop, dossiers, live SubViewport Status Monitor, plush leather swivel chair & visitor chairs
## - MultiMesh wooden bookshelves packed with colorful military volumes + art_tactical_east_sea_map.png +
##   live East SubViewport Tactical Archipelago Map + sunlit Scenic Coastal Windows!

const ROOM_W: float = 14.0
const ROOM_D: float = 11.0
const ROOM_H: float = 4.00
const SCREEN_REDRAW_INTERVAL: float = 0.10 # ~10 Hz Metal-friendly redraw throttle

var _building_id: String = "commander_office"
var _building_name: String = "Phòng Làm Việc Thủ Trưởng"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _c4isr_net_ref: Node = null
var _status_vp: SubViewport = null
var _tacmap_vp: SubViewport = null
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
var _m_glass_clear: StandardMaterial3D = null
var _m_banker_green: StandardMaterial3D = null


class StatusMonitorCanvas extends Control:
	var clock_str: String = "06:45"
	var day_num: int = 1
	var weather_vi: String = "Biển lặng"
	var wind_val: float = 0.45
	var wave_val: float = 0.62
	var sub_pos: Vector2 = Vector2(68.0, 18.0)
	var aux_pos: Vector2 = Vector2(106.0, -16.5)
	var pulse_t: float = 0.0
	var c4_pkt_id: String = ""
	var c4_track_cnt: int = 0
	var c4_alert_lvl: int = 0

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.03, 0.08, 0.14))
		draw_rect(Rect2(6, 6, sz.x - 12, sz.y - 12), Color(0.12, 0.56, 0.78), false, 2.0)

		draw_rect(Rect2(10, 10, sz.x - 20, 34), Color(0.58, 0.10, 0.10))
		draw_string(font, Vector2(20, 33), "TRUNG TAM CHI HUY DAO TRUONG SA LON", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.92, 0.55))

		draw_string(font, Vector2(20, 74), "GIO DAO: %s   |   NGAY %d" % [clock_str, day_num], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.45, 0.96, 1.0))
		draw_string(font, Vector2(20, 102), "THOI TIET: %s   |   GIO: %.1f m/s   |   SONG: %.2f m" % [weather_vi.to_upper(), wind_val * 12.0, wave_val], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.86, 0.94, 0.98))

		draw_line(Vector2(18, 118), Vector2(sz.x - 18, 118), Color(0.18, 0.50, 0.68), 1.5)

		var status_col := Color(1.0, 0.30, 0.24) if c4_alert_lvl >= 2 else (Color(0.25, 1.0, 0.48) if (int(pulse_t * 2.0) % 2 == 0) else Color(0.15, 0.85, 0.38))
		draw_circle(Vector2(28, 142), 6.0, status_col)
		var hdr_st := "C4ISR LINK-T: %s (%d MUC TIEU)" % [c4_pkt_id if not c4_pkt_id.is_empty() else "TRUC CANH GIOI", c4_track_cnt] if c4_track_cnt > 0 else "TRANG THAI SSCD: CAP 1 - AN TOAN CHU QUYEN"
		draw_string(font, Vector2(44, 148), hdr_st, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.56, 0.36) if c4_alert_lvl >= 2 else Color(0.32, 1.0, 0.56))
		draw_string(font, Vector2(20, 178), "SSN-189 BACH DANG : X=%6.1f  Z=%6.1f  [SAN SANG]" % [sub_pos.x, sub_pos.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.42, 0.90, 1.0))
		draw_string(font, Vector2(20, 200), "XUONG CQ-01       : X=%6.1f  Z=%6.1f  [TRUC CAU]" % [aux_pos.x, aux_pos.y], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.48, 0.96, 0.62))
		draw_string(font, Vector2(20, 222), "NHA GIAN DK1/15   : (1555, 1315)  |  VUNG 4 HOTLINE: OK", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.84, 0.40))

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
	var c4_tracks: Array = []

	func _world_to_map(wx: float, wz: float, center: Vector2, scale_px: float) -> Vector2:
		return center + Vector2(wx * scale_px, (wz + 180.0) * scale_px)

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		var center := Vector2(sz.x * 0.5, sz.y * 0.52)
		var scale_px := 0.34

		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.07, 0.12))

		for gx in range(0, int(sz.x), 32):
			draw_line(Vector2(float(gx), 40.0), Vector2(float(gx), sz.y - 26.0), Color(0.06, 0.22, 0.32, 0.55), 1.0)
		for gy in range(40, int(sz.y) - 20, 32):
			draw_line(Vector2(0.0, float(gy)), Vector2(sz.x, float(gy)), Color(0.06, 0.22, 0.32, 0.55), 1.0)

		var island_pt := _world_to_map(0.0, -240.0, center, scale_px)
		for r: float in [65.0, 125.0, 185.0, 235.0]:
			draw_arc(island_pt, r, 0.0, TAU, 48, Color(0.10, 0.52, 0.68, 0.45), 1.4)

		var sweep_r := 238.0
		var s_end := island_pt + Vector2(cos(sweep_rad), sin(sweep_rad)) * sweep_r
		for ti in range(8):
			var a := sweep_rad - float(ti) * 0.055
			var alpha := (1.0 - float(ti) / 8.0) * 0.22
			var p := island_pt + Vector2(cos(a), sin(a)) * sweep_r
			draw_line(island_pt, p, Color(0.16, 0.92, 0.84, alpha), 3.0)
		draw_line(island_pt, s_end, Color(0.45, 1.0, 0.94, 0.95), 2.2)

		var pts := PackedVector2Array()
		for i in range(40):
			var ang := (float(i) / 40.0) * TAU
			var rx := 304.0 * scale_px
			var rz := 172.0 * scale_px
			pts.append(island_pt + Vector2(cos(ang) * rx, sin(ang) * rz))
		draw_colored_polygon(pts, Color(0.10, 0.38, 0.26, 0.78))
		draw_polyline(pts, Color(0.32, 0.95, 0.62, 0.92), 2.0)

		var rwy_a := _world_to_map(-170.0, -326.0, center, scale_px)
		var rwy_b := _world_to_map( 170.0, -326.0, center, scale_px)
		draw_line(rwy_a, rwy_b, Color(0.95, 0.95, 0.85, 0.85), 4.0)
		var pier_a := _world_to_map(10.0, -2.0, center, scale_px)
		var pier_b := _world_to_map(224.0, -2.0, center, scale_px)
		draw_line(pier_a, pier_b, Color(0.82, 0.88, 0.94, 0.85), 4.0)
		draw_string(font, island_pt + Vector2(-64, 4), "DAO TRUONG SA LON", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.96, 0.98, 0.82))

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

		var cq_pt := _world_to_map(aux_pos.x, aux_pos.y, center, scale_px)
		cq_pt.x = clampf(cq_pt.x, 34.0, sz.x - 34.0)
		cq_pt.y = clampf(cq_pt.y, 58.0, sz.y - 42.0)
		var tri := PackedVector2Array([
			cq_pt + Vector2(0, -7), cq_pt + Vector2(6, 6), cq_pt + Vector2(-6, 6),
		])
		draw_colored_polygon(tri, Color(0.28, 1.0, 0.48))
		draw_string(font, cq_pt + Vector2(10, 4), "CQ-01", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.42, 1.0, 0.58))

		var dk1_pt := Vector2(sz.x - 94.0, sz.y - 54.0)
		draw_rect(Rect2(dk1_pt - Vector2(7, 7), Vector2(14, 14)), Color(1.0, 0.72, 0.16))
		draw_arc(dk1_pt, 12.0, 0.0, TAU, 14, Color(1.0, 0.78, 0.24, 0.70), 1.4)
		draw_string(font, dk1_pt + Vector2(-28, -14), "DK1/15 (SE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.84, 0.36))

		# Live C4ISR dynamic tracks plotted on Commander's East Tactical Map Wall
		for tr_v: Variant in c4_tracks:
			if not (tr_v is Dictionary):
				continue
			var tr := tr_v as Dictionary
			var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
			var tpt := center + Vector2(tp.x * 0.085, (tp.z + 240.0) * 0.070)
			tpt.x = clampf(tpt.x, 34.0, sz.x - 54.0)
			tpt.y = clampf(tpt.y, 54.0, sz.y - 42.0)
			var iff_s := str(tr.get("iff", "UNKNOWN"))
			var tcol := Color(1.0, 0.28, 0.22) if iff_s == "HOSTILE" else (Color(0.30, 1.0, 0.56) if iff_s == "CIVIL_SAFE" else Color(1.0, 0.80, 0.22))
			draw_rect(Rect2(tpt - Vector2(5, 5), Vector2(10, 10)), tcol)
			draw_string(font, tpt + Vector2(8, 4), str(tr.get("callsign", "TRK")).left(8), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, tcol)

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
	_build_bookshelves_and_windows()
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
	_m_floor = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.94, 0.86, 0.76), Vector3(0.44, 0.44, 0.44), 0.78, 0.56)
	_m_carpet = InteriorVisualUtils.make_fabric_mat(Color(0.64, 0.10, 0.11), 0.92)
	_m_carpet_gold = InteriorVisualUtils.make_fabric_mat(Color(0.90, 0.74, 0.24), 0.78)
	_m_wall_ivory = InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.97, 0.94, 0.88), Vector3(0.30, 0.30, 0.30), 0.24, 0.88)
	_m_panel_wood = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.64, 0.48, 0.35), Vector3(0.54, 0.54, 0.54), 0.62, 0.54)
	_m_ceiling = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.96, 0.95, 0.92), Vector3(0.28, 0.28, 0.28), 0.14, 0.90)
	_m_mahogany = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.72, 0.52, 0.38), Vector3(0.58, 0.58, 0.58), 0.55, 0.44)
	_m_leather = InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.14, 0.11, 0.10), Vector3(1.2, 1.2, 1.2), 0.14, 0.44)
	_m_marble = InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.94, 0.93, 0.90), Vector3(0.38, 0.38, 0.38), 0.16, 0.26)
	_m_velvet_red = InteriorVisualUtils.make_fabric_mat(Color(0.62, 0.07, 0.08), 0.90)
	_m_bronze = StandardMaterial3D.new()
	_m_bronze.albedo_color = Color(0.84, 0.65, 0.28)
	_m_bronze.roughness = 0.28
	_m_bronze.metallic = 0.68
	_m_hotline_red = StandardMaterial3D.new()
	_m_hotline_red.albedo_color = Color(0.92, 0.10, 0.09)
	_m_hotline_red.roughness = 0.24
	_m_hotline_red.metallic = 0.12

	_m_led_white = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.97, 0.90), Color(1.0, 0.94, 0.80), 2.3)
	_m_cyan_trim = InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.86, 0.96), Color(0.18, 0.88, 1.0), 1.9)
	_m_banker_green = InteriorVisualUtils.make_emissive_mat(Color(0.12, 0.62, 0.30), Color(0.18, 0.85, 0.40), 2.1)

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.76, 0.92, 0.96, 0.18)
	_m_glass_clear.roughness = 0.06
	_m_glass_clear.metallic = 0.18
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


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
	# Ceremonial warm office lighting (ZERO LightmapGI!)
	InteriorVisualUtils.setup_interior_environment(
		self,
		Color(0.11, 0.10, 0.09),
		Color(0.80, 0.74, 0.65),
		0.32,
		0.40,
		0.10
	)

	# 1 Primary Soft-Shadow OmniLight3D over executive desk & room + 1 Ceremonial SpotLight3D on Bust
	InteriorVisualUtils.add_shadow_omni_light(
		self,
		Vector3(0.0, 3.45, -1.35),
		Color(1.0, 0.94, 0.80),
		2.15,
		17.0,
		2.0,
		1.08
	)
	InteriorVisualUtils.add_shadow_spot_light(
		self,
		Vector3(0.0, 3.72, -3.15),
		Vector3(0.0, 1.95, -4.90),
		Color(1.0, 0.92, 0.72),
		2.35,
		8.0,
		46.0,
		2.2
	)
	# 1 Gentle Shadowless Bounce Fill toward South windows & East tactical wall
	InteriorVisualUtils.add_fill_omni_light(
		self,
		Vector3(2.2, 3.15, 2.25),
		Color(0.94, 0.96, 1.0),
		0.88,
		15.5,
		1.05
	)

	# Brass-Trimmed Warm Ceiling Fixtures & Architectural Recessed Coffer Panels
	for tx: float in [-3.4, 3.4]:
		for tz: float in [-2.6, 2.2]:
			InteriorVisualUtils.add_box(self, Vector3(tx, ROOM_H - 0.05, tz), Vector3(1.96, 0.08, 0.86), _m_mahogany, false, false)
			InteriorVisualUtils.add_box(self, Vector3(tx, ROOM_H - 0.07, tz), Vector3(1.78, 0.05, 0.68), _m_led_white, false, false)
	InteriorVisualUtils.add_ceiling_fixture(self, Vector3(0.0, ROOM_H, -1.35), Color(1.0, 0.90, 0.68), 0.42, 2.6)


func _build_room_shell() -> void:
	var shell := Node3D.new()
	shell.name = "RoomShell"
	add_child(shell)

	var hw := ROOM_W * 0.5 # 7.0
	var hd := ROOM_D * 0.5 # 5.5
	var wt := 0.36

	# Sealed Polished Walnut Floor (top strictly Y = 0.0, cast_shadow = false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(ROOM_W + wt * 2.0, 0.40, ROOM_D + wt * 2.0), _m_floor, true, false, "Floor")
	# Sealed Plaster Ceiling at Y = 4.00
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(ROOM_W + wt * 2.0, 0.36, ROOM_D + wt * 2.0), _m_ceiling, true, false, "Ceiling")
	# Perimeter Mahogany Crown Molding
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.08, -hd + 0.06), Vector3(ROOM_W, 0.16, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.08,  hd - 0.06), Vector3(ROOM_W, 0.16, 0.12), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.06, ROOM_H - 0.08, 0.0), Vector3(0.12, 0.16, ROOM_D), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.06, ROOM_H - 0.08, 0.0), Vector3(0.12, 0.16, ROOM_D), _m_mahogany, false, false)

	# 4 Sealed Shadow-Casting Walls
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, -hd - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_ivory, true, true, "WallNorth")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5,  hd + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_ivory, true, true, "WallSouth")
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_ivory, true, true, "WallWest")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 0.0), Vector3(wt, ROOM_H, ROOM_D + wt * 2.0), _m_wall_ivory, true, true, "WallEast")

	# Prestigious Mahogany Wood Paneling + Chair Rail around lower 1.50m
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.75, -hd + 0.035), Vector3(ROOM_W, 1.50, 0.07), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.52, -hd + 0.055), Vector3(ROOM_W, 0.06, 0.10), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.75,  hd - 0.035), Vector3(ROOM_W, 1.50, 0.07), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 1.52,  hd - 0.055), Vector3(ROOM_W, 0.06, 0.10), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.035, 0.75, 0.0), Vector3(0.07, 1.50, ROOM_D), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.055, 1.52, 0.0), Vector3(0.10, 0.06, ROOM_D), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.035, 0.75, 0.0), Vector3(0.07, 1.50, ROOM_D), _m_panel_wood, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( hw - 0.055, 1.52, 0.0), Vector3(0.10, 0.06, ROOM_D), _m_mahogany, false, false)

	# Crimson Ceremonial Carpet Runner with Woven Gold Borders down the center
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.008, 0.85), Vector3(3.65, 0.016, 8.70), _m_carpet, false, false)
	InteriorVisualUtils.add_box(shell, Vector3(-1.68, 0.013, 0.85), Vector3(0.11, 0.012, 8.50), _m_carpet_gold, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.68, 0.013, 0.85), Vector3(0.11, 0.012, 8.50), _m_carpet_gold, false, false)


func _build_spawn_and_portals() -> void:
	# SpawnPoint faces local -Z straight down red carpet toward Executive Desk & Ho Chi Minh Bust!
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
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.28, 0.0), Vector3(2.14, 2.56, 0.16), _m_mahogany, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.46, 1.18, -0.05), Vector3(0.88, 2.34, 0.08), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.46, 1.18, -0.05), Vector3(0.88, 2.34, 0.08), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(exit_d, Vector3(-0.10, 1.05, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3( 0.10, 1.05, -0.11), Vector3(0.05, 0.24, 0.05), m_gold, false, false)
	_register_interactable("exit_to_island", "[E] Ra Ngoài Đảo", Vector3(0.0, 1.15, 4.95), 2.6)

	# Portal 2: West Ceremonial Double Doors -> HQ Command Hall ("portal:hq_command")
	var hq_d := Node3D.new()
	hq_d.name = "PortalToHQCommand"
	hq_d.position = Vector3(-ROOM_W * 0.5 + 0.08, 0.0, 1.85)
	add_child(hq_d)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.0, 1.32, 0.0), Vector3(0.16, 2.64, 2.26), _m_mahogany, false, true)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.05, 1.22, -0.50), Vector3(0.08, 2.40, 0.94), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.05, 1.22,  0.50), Vector3(0.08, 2.40, 0.94), _m_panel_wood, false, true)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.10, 1.08, -0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.10, 1.08,  0.10), Vector3(0.05, 0.26, 0.05), m_gold, false, false)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.08, 2.86, 0.0), Vector3(0.06, 0.28, 1.56), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(hq_d, Vector3(0.11, 2.86, 0.0), Vector3(0.03, 0.20, 1.44), m_gold, false, false)
	_register_interactable("portal:hq_command", "[E] Sang Sảnh Đài Chỉ Huy", Vector3(-6.35, 1.20, 1.85), 2.7)


func _build_sculpted_ho_chi_minh_bust(parent: Node3D, base_y: float, z_ofs: float) -> void:
	# Dignified multi-part smooth bronze bust of President Ho Chi Minh (zero blocky boxes!)
	var bust := Node3D.new()
	bust.name = "HoChiMinhSculptedBust"
	bust.position = Vector3(0.0, base_y, z_ofs)
	parent.add_child(bust)

	# Tapered molded bronze socle base
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.05, 0.0), 0.17, 0.23, 0.10, _m_bronze, false, true, 16)
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.13, 0.0), 0.13, 0.16, 0.08, _m_bronze, false, true, 14)
	# Smooth sculpted chest & gently rounded sloping shoulders + khaki tunic collar
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.30, 0.0), 0.22, 0.15, 0.30, _m_bronze, false, true, 16)
	for sx: float in [-1.0, 1.0]:
		var sh := _add_sphere(bust, Vector3(sx * 0.21, 0.35, 0.0), 0.14, 0.24, _m_bronze, true)
		sh.scale = Vector3(1.12, 0.92, 0.78)
	# Stand-up traditional tunic collar & front lapel trim
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.48, 0.0), 0.115, 0.135, 0.08, _m_bronze, false, true, 16)
	# Neck
	InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.56, 0.0), 0.09, 0.105, 0.12, _m_bronze, false, true, 14)
	# Sculpted noble head with high forehead
	var head := _add_sphere(bust, Vector3(0.0, 0.74, 0.015), 0.155, 0.38, _m_bronze, true)
	head.scale = Vector3(0.95, 1.04, 1.00)
	# Swept hair along temples/back of head
	for sx: float in [-1.0, 1.0]:
		var hair := _add_sphere(bust, Vector3(sx * 0.125, 0.78, -0.025), 0.068, 0.16, _m_bronze, false)
		hair.scale = Vector3(0.65, 1.0, 1.15)
	_add_sphere(bust, Vector3(0.0, 0.80, -0.10), 0.12, 0.20, _m_bronze, false)
	# Subtle brow, nose ridge, mustache & signature flowing tapered beard
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.75, 0.145), Vector3(0.032, 0.075, 0.045), _m_bronze, false, false)
	InteriorVisualUtils.add_box(bust, Vector3(0.0, 0.67, 0.148), Vector3(0.095, 0.028, 0.035), _m_bronze, false, false)
	var beard := InteriorVisualUtils.add_cyl(bust, Vector3(0.0, 0.57, 0.125), 0.065, 0.016, 0.16, _m_bronze, false, false, 12)
	beard.rotation.x = 0.18


func _build_ho_chi_minh_bust_and_flags() -> void:
	# North Wall Ceremonial Alcove: Sculpted Ho Chi Minh Bust + National Emblem + VN Flag + Party Flag
	var shrine := Node3D.new()
	shrine.name = "HoChiMinhBustAndFlags"
	shrine.position = Vector3(0.0, 0.0, -4.90)
	add_child(shrine)

	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Deep pleated crimson velvet backdrop drapery + gilded cornice + warm concealed uplight strip
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 2.02, -0.50), Vector3(5.80, 3.68, 0.10), _m_velvet_red, false, true)
	for pi in range(9):
		var px := -2.56 + float(pi) * 0.64
		InteriorVisualUtils.add_cyl(shrine, Vector3(px, 2.02, -0.44), 0.09, 0.10, 3.60, _m_velvet_red, false, false, 8)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 3.82, -0.44), Vector3(6.00, 0.14, 0.18), m_gold, false, true)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 3.70, -0.36), Vector3(3.40, 0.045, 0.05), _m_led_white, false, false)

	# National Emblem (Quốc Huy Việt Nam) pushed cleanly in front of pleated velvet curtains (curtain front = -0.34 -> frame at -0.27)!
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 3.12, -0.36), Vector3(0.22, 0.22, 0.18), m_gold, false, false)
	InteriorVisualUtils.add_framed_artwork(shrine, Vector3(0.0, 3.12, -0.27), 0.0, Vector2(0.76, 0.76), "national_emblem.png", m_gold, 0.06)

	# Stepped Polished White Marble Pedestal draped with crimson velvet & gold trim
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 0.14, 0.0), Vector3(1.42, 0.28, 1.08), _m_marble, true, true, "BustPedestal")
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 0.86, 0.0), Vector3(0.92, 1.18, 0.72), _m_marble, true, true)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 1.46, 0.0), Vector3(1.06, 0.10, 0.86), _m_velvet_red, false, true)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 1.04, 0.375), Vector3(0.64, 0.84, 0.04), _m_velvet_red, false, false)
	InteriorVisualUtils.add_box(shrine, Vector3(0.0, 0.64, 0.388), Vector3(0.66, 0.06, 0.045), m_gold, false, false)

	# Sculpted Bronze Bust atop pedestal (base at y = 1.51)
	_build_sculpted_ho_chi_minh_bust(shrine, 1.51, 0.0)

	# Flanking Framed/Draped National Flag (Left: vn_flag.png) & Party Flag (Right: art_party_flag.png)
	for side: float in [-1.0, 1.0]:
		var fx: float = side * 2.28
		InteriorVisualUtils.add_cyl(shrine, Vector3(fx, 0.09, -0.10), 0.24, 0.28, 0.18, _m_mahogany, true, true, 14)
		InteriorVisualUtils.add_cyl(shrine, Vector3(fx, 1.74, -0.10), 0.032, 0.042, 3.24, m_gold, false, true, 12)
		InteriorVisualUtils.add_cyl(shrine, Vector3(fx, 3.44, -0.10), 0.01, 0.08, 0.22, m_gold, false, false, 10)
		var tex_path := "vn_flag.png" if side < 0.0 else "interiors/military/art_party_flag.png"
		var flag_x := fx - side * 0.74
		InteriorVisualUtils.add_framed_artwork(shrine, Vector3(flag_x, 2.52, -0.22), 0.0, Vector2(1.24, 0.82), tex_path, m_gold, 0.06)

	# Twin indoor tropical plants framing the ceremonial alcove
	InteriorVisualUtils.add_potted_plant(shrine, Vector3(-3.35, 0.0, -0.05), 0.92)
	InteriorVisualUtils.add_potted_plant(shrine, Vector3( 3.35, 0.0, -0.05), 0.92)


func _build_commander_executive_desk() -> void:
	var desk := Node3D.new()
	desk.name = "CommanderExecutiveDesk"
	desk.position = Vector3(0.0, 0.0, -2.25)
	add_child(desk)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_laptop_scr := InteriorVisualUtils.make_emissive_mat(Color(0.10, 0.28, 0.44), Color(0.24, 0.68, 0.94), 1.35)

	# Heavy Paneled Executive Mahogany Desk (3.24m x 1.18m x 0.80m) + Clear Glass Top Overlay
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.77, 0.0), Vector3(3.24, 0.08, 1.18), _m_mahogany, true, true, "DeskTop")
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.816, 0.0), Vector3(3.12, 0.014, 1.08), _m_glass_clear, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-1.14, 0.37, 0.0), Vector3(0.84, 0.74, 1.04), _m_mahogany, true, true)
	InteriorVisualUtils.add_box(desk, Vector3( 1.14, 0.37, 0.0), Vector3(0.84, 0.74, 1.04), _m_mahogany, true, true)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.38, 0.44), Vector3(1.54, 0.70, 0.08), _m_panel_wood, true, true)
	# Decorative front gold molding & nameplate
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.38, 0.49), Vector3(1.26, 0.48, 0.025), _m_mahogany, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.86, 0.42), Vector3(0.68, 0.10, 0.08), m_gold, false, false)
	# Leather desk blotter + stacked operational dossier folders + brass pen holder
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.826, 0.04), Vector3(1.06, 0.015, 0.62), _m_leather, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-0.34, 0.845, 0.08), Vector3(0.32, 0.028, 0.24), m_red, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(-0.32, 0.870, 0.06), Vector3(0.30, 0.022, 0.22), m_white, false, false)
	InteriorVisualUtils.add_cyl(desk, Vector3(0.42, 0.89, 0.22), 0.042, 0.045, 0.12, m_gold, false, false, 10)

	# Open Silver Executive Laptop angled gently on desk
	var lap := Node3D.new()
	lap.position = Vector3(0.18, 0.825, -0.04)
	lap.rotation.y = 0.52
	desk.add_child(lap)
	InteriorVisualUtils.add_box(lap, Vector3(0.0, 0.01, 0.0), Vector3(0.36, 0.016, 0.25), m_steel, false, false)
	InteriorVisualUtils.add_box(lap, Vector3(0.0, 0.02, 0.01), Vector3(0.31, 0.006, 0.14), m_dark, false, false)
	var lid := Node3D.new()
	lid.position = Vector3(0.0, 0.018, 0.12)
	lid.rotation.x = -1.92
	lap.add_child(lid)
	InteriorVisualUtils.add_box(lid, Vector3(0.0, 0.0, 0.12), Vector3(0.36, 0.012, 0.24), m_steel, false, false)
	InteriorVisualUtils.add_box(lid, Vector3(0.0, 0.008, 0.12), Vector3(0.32, 0.006, 0.20), m_laptop_scr, false, false)

	# Warm Classic Green Banker's Desk Lamp on Left-Rear corner (-1.34, 0.82, -0.26)
	var blamp := Node3D.new()
	blamp.name = "GreenBankerLamp"
	blamp.position = Vector3(-1.34, 0.82, -0.26)
	blamp.rotation.y = 0.45
	desk.add_child(blamp)
	InteriorVisualUtils.add_cyl(blamp, Vector3(0.0, 0.02, 0.0), 0.095, 0.115, 0.04, m_gold, false, false, 14)
	InteriorVisualUtils.add_cyl(blamp, Vector3(0.0, 0.20, 0.0), 0.016, 0.020, 0.34, m_gold, false, false, 10)
	var shade := InteriorVisualUtils.add_box(blamp, Vector3(0.0, 0.38, 0.03), Vector3(0.28, 0.10, 0.15), _m_banker_green, false, false)
	shade.rotation.x = 0.24
	InteriorVisualUtils.add_box(blamp, Vector3(0.0, 0.34, 0.04), Vector3(0.22, 0.03, 0.08), _m_led_white, false, false)

	# Iconic Bright Red Hotline Phone ("Đường Dây Nóng Vùng 4 Hải Quân") on Left side of desk
	var phone := Node3D.new()
	phone.name = "NavalRegion4Hotline"
	phone.position = Vector3(-1.02, 0.82, 0.20)
	phone.rotation.y = 0.26
	desk.add_child(phone)
	InteriorVisualUtils.add_box(phone, Vector3(0.0, 0.055, 0.0), Vector3(0.26, 0.11, 0.22), _m_hotline_red, false, false)
	InteriorVisualUtils.add_box(phone, Vector3(0.0, 0.135, -0.02), Vector3(0.32, 0.055, 0.075), _m_hotline_red, false, false)
	InteriorVisualUtils.add_cyl(phone, Vector3(-0.14, 0.125, -0.02), 0.045, 0.045, 0.075, _m_hotline_red, false, false, 10).rotation.z = PI * 0.5
	InteriorVisualUtils.add_cyl(phone, Vector3( 0.14, 0.125, -0.02), 0.045, 0.045, 0.075, _m_hotline_red, false, false, 10).rotation.z = PI * 0.5
	InteriorVisualUtils.add_box(phone, Vector3(0.085, 0.115, 0.075), Vector3(0.04, 0.018, 0.04), m_green, false, false)

	# Live Island Status Report Monitor (SubViewport 512x256, UPDATE_ONCE @ 10Hz) on Right side of desk!
	var vp := SubViewport.new()
	vp.name = "IslandStatusViewport"
	vp.size = Vector2i(512, 256)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(vp)
	_status_vp = vp

	var canvas := StatusMonitorCanvas.new()
	canvas.size = Vector2(512.0, 256.0)
	vp.add_child(canvas)
	_status_canvas = canvas

	var mon := Node3D.new()
	mon.name = "IslandStatusMonitor"
	mon.position = Vector3(1.00, 0.82, -0.04)
	mon.rotation.y = -0.45
	desk.add_child(mon)
	InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.025, 0.0), Vector3(0.28, 0.035, 0.22), m_dark, false, false)
	InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.16, -0.04), Vector3(0.07, 0.24, 0.05), m_dark, false, false)
	InteriorVisualUtils.add_box(mon, Vector3(0.0, 0.42, 0.0), Vector3(0.94, 0.52, 0.05), m_dark, false, true)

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

	# Plush Leather Executive High-Back Swivel Chair behind desk
	InteriorVisualUtils.add_cyl(desk, Vector3(0.0, 0.24, -0.96), 0.045, 0.34, 0.46, m_dark, true, true, 12)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.52, -0.96), Vector3(0.68, 0.13, 0.64), _m_leather, false, true)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 1.02, -1.24), Vector3(0.66, 0.92, 0.14), _m_leather, false, true)
	for ax: float in [-0.34, 0.34]:
		InteriorVisualUtils.add_box(desk, Vector3(ax, 0.68, -0.96), Vector3(0.07, 0.07, 0.52), _m_mahogany, false, true)

	# 2 Leather Briefing Visitor Armchairs in front of desk
	for side_v: float in [-0.95, 0.95]:
		InteriorVisualUtils.add_box(desk, Vector3(side_v, 0.24, 1.20), Vector3(0.62, 0.46, 0.60), _m_leather, true, true)
		InteriorVisualUtils.add_box(desk, Vector3(side_v, 0.70, 1.46), Vector3(0.62, 0.56, 0.12), _m_leather, false, true)
		for ax: float in [-0.29, 0.29]:
			InteriorVisualUtils.add_box(desk, Vector3(side_v + ax, 0.54, 1.20), Vector3(0.07, 0.07, 0.54), _m_mahogany, false, true)

	_register_interactable("commander_desk", "[E] Trung Tâm Điều Hành Chỉ Huy", Vector3(0.0, 1.05, -1.25), 3.0)
	_register_slot("commander_chair", "sit_chair", Vector3(0.0, 0.0, -3.20), PI, 0.585)
	# Visitor armchair seat cushions sit at Z = -2.25 + 1.20 = -1.05 (clear of backrest at -0.79!)
	_register_slot("briefing_guest_1", "sit_talk", Vector3(-0.95, 0.0, -1.08), 0.0, 0.47)
	_register_slot("briefing_guest_2", "sit_talk", Vector3( 0.95, 0.0, -1.08), 0.0, 0.47)


func _build_tactical_map_wall() -> void:
	# East Wall: Crisp Strategic East Sea Map (North half) + Live SubViewport Tactical Plot (South-center, UPDATE_ONCE @ 10Hz)
	var vp := SubViewport.new()
	vp.name = "TacticalMapViewport"
	vp.size = Vector2i(512, 512)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(vp)
	_tacmap_vp = vp

	var canvas := TacticalMapWallCanvas.new()
	canvas.size = Vector2(512.0, 512.0)
	vp.add_child(canvas)
	_tacmap_canvas = canvas

	# Live glowing tactical radar screen (z = +1.35)
	var wall_display := Node3D.new()
	wall_display.name = "GlowingTacticalMapWall"
	wall_display.position = Vector3(ROOM_W * 0.5 - 0.08, 2.12, 1.45)
	wall_display.rotation.y = -PI * 0.5 # Faces -X into office
	add_child(wall_display)

	var m_frame := WorldBuilderUtils.get_mat("navy_steel")
	InteriorVisualUtils.add_box(wall_display, Vector3(0.0, 0.0, -0.05), Vector3(3.10, 2.30, 0.10), m_frame, true, true, "TacticalMapFrame")
	InteriorVisualUtils.add_box(wall_display, Vector3(0.0,  1.17, 0.01), Vector3(3.14, 0.05, 0.05), _m_cyan_trim, false, false)
	InteriorVisualUtils.add_box(wall_display, Vector3(0.0, -1.17, 0.01), Vector3(3.14, 0.05, 0.05), _m_cyan_trim, false, false)

	var map_mat := StandardMaterial3D.new()
	map_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	map_mat.albedo_texture = vp.get_texture()
	var map_quad := QuadMesh.new()
	map_quad.size = Vector2(2.88, 2.10)
	map_quad.material = map_mat
	var map_mi := MeshInstance3D.new()
	map_mi.mesh = map_quad
	map_mi.position = Vector3(0.0, 0.0, 0.025)
	map_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall_display.add_child(map_mi)

	# Large Illuminated Strategic East Sea Chart (art_tactical_east_sea_map.png) at z = -2.35
	InteriorVisualUtils.add_framed_artwork(
		self,
		Vector3(ROOM_W * 0.5 - 0.05, 2.15, -2.35),
		-PI * 0.5,
		Vector2(3.60, 1.80),
		"interiors/military/art_tactical_east_sea_map.png",
		WorldBuilderUtils.get_mat("gold"),
		0.22
	)

	# Long Mahogany Briefing Credenza directly under both East Wall displays
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.44, 0.38, -0.45), Vector3(0.70, 0.76, 7.20), _m_mahogany, true, true)
	InteriorVisualUtils.add_box(self, Vector3(ROOM_W * 0.5 - 0.44, 0.77, -0.45), Vector3(0.74, 0.04, 7.28), _m_panel_wood, false, false)

	# Dedicated ActivitySlot for Thiếu tá Tham mưu trưởng standing cleanly beside the Tactical Map Wall (zero chair/credenza clip!)
	_register_slot("chief_of_staff_stand", "brief_tactical_map", Vector3(5.05, 0.0, -0.35), -PI * 0.5)


func _build_bookshelves_and_windows() -> void:
	# West Wall North Section: Twin Tall Mahogany Bookshelves packed with MultiMesh colorful military books!
	var rec := Node3D.new()
	rec.name = "ArchiveBookshelves"
	add_child(rec)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var book_transforms: Array[Transform3D] = []
	var book_colors: PackedColorArray = PackedColorArray()
	var palette: Array[Color] = [
		Color(0.68, 0.14, 0.14), Color(0.14, 0.30, 0.52),
		Color(0.18, 0.44, 0.24), Color(0.78, 0.58, 0.18),
		Color(0.42, 0.22, 0.16), Color(0.24, 0.38, 0.46),
	]

	for shelf_z: float in [-3.45, -1.20]:
		# Mahogany open-front bookcase shell (back, top, sides, 4 shelves)
		InteriorVisualUtils.add_box(rec, Vector3(-6.78, 1.28, shelf_z), Vector3(0.16, 2.56, 1.92), _m_mahogany, true, true, "MilitaryArchiveShelf")
		InteriorVisualUtils.add_box(rec, Vector3(-6.54, 0.08, shelf_z), Vector3(0.64, 0.16, 1.92), _m_mahogany, true, true)
		InteriorVisualUtils.add_box(rec, Vector3(-6.54, 2.52, shelf_z), Vector3(0.68, 0.12, 1.98), _m_mahogany, false, true)
		for sz: float in [-0.92, 0.92]:
			InteriorVisualUtils.add_box(rec, Vector3(-6.54, 1.28, shelf_z + sz), Vector3(0.62, 2.48, 0.08), _m_mahogany, true, true)
		for si in range(4):
			var sy := 0.52 + float(si) * 0.48
			InteriorVisualUtils.add_box(rec, Vector3(-6.54, sy, shelf_z), Vector3(0.56, 0.04, 1.80), _m_panel_wood, false, false)
			for bi in range(13):
				var bz := shelf_z - 0.78 + float(bi) * 0.13
				var bh := 0.28 + float((si * 7 + bi * 3) % 5) * 0.025
				var bw := 0.075 + float((si + bi) % 3) * 0.015
				var bt := Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, bh, bw)), Vector3(-6.48, sy + 0.02 + bh * 0.5, bz))
				book_transforms.append(bt)
				book_colors.append(palette[(si * 5 + bi * 2) % palette.size()])

	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3.ONE
	var b_mat := StandardMaterial3D.new()
	b_mat.vertex_color_use_as_albedo = true
	b_mat.roughness = 0.72
	b_mesh.material = b_mat
	WorldBuilderUtils.create_multimesh(rec, "MilitaryBooksMM", b_mesh, book_transforms, false, 0.0, book_colors)

	# Framed Truong Sa Sunrise Painting on South-West wall beside HQ portal
	InteriorVisualUtils.add_framed_artwork(
		rec,
		Vector3(-ROOM_W * 0.5 + 0.06, 2.25, 4.10),
		PI * 0.5,
		Vector2(1.90, 0.96),
		"interiors/military/art_truong_sa_sunrise.png",
		m_gold,
		0.08
	)

	# Two Grand Live Coastal Scenic Windows on South Wall flanking Main Exit Door!
	for wx: float in [-4.35, 4.35]:
		InteriorVisualUtils.add_scenic_window(
			rec,
			Vector3(wx, 2.15, ROOM_D * 0.5),
			PI,
			2.35,
			1.58,
			Color(0.88, 0.84, 0.76),
			0,
			true,
			true,
			true,
			_m_mahogany
		)


func _exit_tree() -> void:
	_c4isr_net_ref = null
	_game_state = null
	_status_vp = null
	_tacmap_vp = null
	_status_canvas = null
	_tacmap_canvas = null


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

	var c4_tracks: Array = []
	var c4_pkt_id := ""
	var c4_alert := 0
	if (_c4isr_net_ref == null or not is_instance_valid(_c4isr_net_ref)) and get_tree() != null:
		_c4isr_net_ref = get_tree().get_first_node_in_group("airspace_c4isr_network")
	if _c4isr_net_ref != null and is_instance_valid(_c4isr_net_ref) and _c4isr_net_ref.has_method("get_c4isr_snapshot"):
		var c4_v: Variant = _c4isr_net_ref.call("get_c4isr_snapshot")
		if c4_v is Dictionary:
			var c4 := c4_v as Dictionary
			var tv: Variant = c4.get("active_tracks", [])
			if tv is Array:
				c4_tracks = tv as Array
			c4_alert = int(c4.get("alert_level", 0))
			var pv: Variant = c4.get("latest_hq_packet", {})
			if pv is Dictionary:
				c4_pkt_id = str((pv as Dictionary).get("packet_id", ""))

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
		sc.c4_pkt_id = c4_pkt_id
		sc.c4_track_cnt = c4_tracks.size()
		sc.c4_alert_lvl = c4_alert
		sc.queue_redraw()
		if _status_vp != null:
			_status_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	if _tacmap_canvas is TacticalMapWallCanvas:
		var tc := _tacmap_canvas as TacticalMapWallCanvas
		tc.sweep_rad = _sweep_angle
		tc.sub_pos = s_pos
		tc.aux_pos = a_pos
		tc.clock_str = clock_s
		tc.weather_vi = weather_s
		tc.c4_tracks = c4_tracks
		tc.queue_redraw()
		if _tacmap_vp != null:
			_tacmap_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
