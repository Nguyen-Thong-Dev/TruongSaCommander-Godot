extends Node3D
class_name DK1Platform

## Iconic Offshore Steel-Jacket Nha Gian DK1/15 at World (1555.0, 0.0, 1315.0).
## Features:
## - Diagonal battered steel-jacket pilings anchored down to Y = -16.0m with cross-bracing trusses
## - Walkable steel working deck at Y = 12.0m with full perimeter safety railings (collision_layer = 1)
## - Command & living cabin (glowing night windows), solar panel array, spinning X-band marine radar,
##   and fluttering Vietnamese National Flag
## - Smooth walkable two-flight steel staircase up to Helipad deck at Y = 17.5m with bold yellow 'H'
##   and green emissive perimeter deck lights (0 dynamic lights!).

const DK1_WORLD_ORIGIN := Vector3(1555.0, 0.0, 1315.0)
const WORKING_DECK_Y: float = 12.0
const HELIPAD_DECK_Y: float = 17.5
const HELIPAD_WORLD_POS := Vector3(1555.0, 17.5, 1315.0)

var occluder_boxes: Array[AABB] = []

var _flag_cloth: Node3D = null
var _dk1_radar: Node3D = null
var _strobe_mat: StandardMaterial3D = null
var _game_state: Node = null
var _anim_t: float = 0.0


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_strobe_mat = StandardMaterial3D.new()
	_strobe_mat.albedo_color = Color(1.0, 0.16, 0.12)
	_strobe_mat.emission_enabled = true
	_strobe_mat.emission = Color(1.0, 0.16, 0.10)
	_strobe_mat.emission_energy_multiplier = 2.6

	_build_steel_jacket_substructure()
	_build_working_deck_and_cabin()
	_build_helipad_deck_and_stairs()


func _process(delta: float) -> void:
	_anim_t += delta
	var cur_wind: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
	var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	if _flag_cloth != null:
		var wind := 0.9 + cur_wind * 1.5
		_flag_cloth.rotation.y = sin(_anim_t * 3.1 * wind) * (0.14 + cur_wind * 0.09)
	if _dk1_radar != null:
		_dk1_radar.rotation.y += delta * 1.55
	if _strobe_mat != null:
		var flash := 1.0 if fposmod(_anim_t, 1.4) < 0.22 else 0.0
		var night_boost := lerpf(0.65, 1.6, cur_night)
		_strobe_mat.emission_energy_multiplier = (0.45 + flash * 5.2) * night_boost


func get_helipad_world_pos() -> Vector3:
	return global_position + Vector3(0.0, HELIPAD_DECK_Y, 0.0)


func get_disembark_world_pos() -> Vector3:
	return global_position + Vector3(6.0, HELIPAD_DECK_Y + 0.05, 5.5)


func _build_steel_jacket_substructure() -> void:
	var sub := Node3D.new()
	sub.name = "SteelJacketLegs"
	add_child(sub)

	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# 4 Primary battered corner steel legs extending from seabed Y = -16.0m up to working deck Y = +12.0m
	var top_corners: Array[Vector3] = [
		Vector3(-11.2, WORKING_DECK_Y - 0.3, -11.2),
		Vector3( 11.2, WORKING_DECK_Y - 0.3, -11.2),
		Vector3( 11.2, WORKING_DECK_Y - 0.3,  11.2),
		Vector3(-11.2, WORKING_DECK_Y - 0.3,  11.2),
	]
	var bot_corners: Array[Vector3] = [
		Vector3(-14.6, -16.0, -14.6),
		Vector3( 14.6, -16.0, -14.6),
		Vector3( 14.6, -16.0,  14.6),
		Vector3(-14.6, -16.0,  14.6),
	]

	for i in range(4):
		_add_strut(sub, bot_corners[i], top_corners[i], 0.78, m_steel, 12)
		# High-visibility yellow splash-zone marine collar around waterline (Y = -1.5..+4.2)
		var p_low := bot_corners[i].lerp(top_corners[i], ( -1.5 - (-16.0)) / 27.7)
		var p_hi := bot_corners[i].lerp(top_corners[i], (  4.2 - (-16.0)) / 27.7)
		_add_strut(sub, p_low, p_hi, 0.88, m_yellow, 12)

	# Horizontal ring girders & diagonal X-bracing jacket trusses on all 4 faces across 3 elevation bays
	var levels: PackedFloat32Array = [-11.0, -3.5, 4.2, WORKING_DECK_Y - 0.55]
	for li in range(levels.size()):
		var y_lv := levels[li]
		var frac := (y_lv - (-16.0)) / 27.7
		var pts: Array[Vector3] = []
		for ci in range(4):
			pts.append(bot_corners[ci].lerp(top_corners[ci], frac))
		for ci in range(4):
			var nxt := (ci + 1) % 4
			_add_strut(sub, pts[ci], pts[nxt], 0.34, m_steel, 8)

		if li < levels.size() - 1:
			var y_next := levels[li + 1]
			var frac_n := (y_next - (-16.0)) / 27.7
			var pts_n: Array[Vector3] = []
			for ci in range(4):
				pts_n.append(bot_corners[ci].lerp(top_corners[ci], frac_n))
			for ci in range(4):
				var nxt := (ci + 1) % 4
				# Iconic offshore X-bracing diagonals
				_add_strut(sub, pts[ci], pts_n[nxt], 0.24, m_dark, 8)
				_add_strut(sub, pts[nxt], pts_n[ci], 0.24, m_dark, 8)

	# Central under-deck cross-beams supporting working deck at Y = 11.45
	WorldBuilderUtils.add_box(sub, Vector3(0.0, WORKING_DECK_Y - 0.65, 0.0), Vector3(24.0, 0.72, 0.9), m_steel, false, false)
	WorldBuilderUtils.add_box(sub, Vector3(0.0, WORKING_DECK_Y - 0.65, 0.0), Vector3(0.9, 0.72, 24.0), m_steel, false, false)

	# Lower boat-landing catwalk & black rubber bumpers on West face (Y = 3.2m)
	WorldBuilderUtils.add_box(sub, Vector3(-13.4, 3.2, 0.0), Vector3(2.4, 0.24, 9.6), m_dark, false, false)
	WorldBuilderUtils.add_box(sub, Vector3(-14.7, 2.4, -3.2), Vector3(0.45, 3.2, 0.45), m_rubber, false, false)
	WorldBuilderUtils.add_box(sub, Vector3(-14.7, 2.4,  3.2), Vector3(0.45, 3.2, 0.45), m_rubber, false, false)


func _build_working_deck_and_cabin() -> void:
	var deck := Node3D.new()
	deck.name = "WorkingDeck"
	add_child(deck)

	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_blue := WorldBuilderUtils.get_mat("roof_blue")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_solar := WorldBuilderUtils.get_mat("solar_panel")
	var m_win := WorldBuilderUtils.get_mat("window_glow")

	# Walkable Steel Working Deck (27.6m x 27.6m, top strictly at Y = 12.0m, collision_layer = 1!)
	WorldBuilderUtils.add_box(
		deck,
		Vector3(0.0, WORKING_DECK_Y - 0.30, 0.0),
		Vector3(27.6, 0.60, 27.6),
		m_dark,
		true,
		true,
		"DK1WorkingDeckFloor"
	)
	# Yellow safety edge strips along deck perimeter
	WorldBuilderUtils.add_box(deck, Vector3(0.0, WORKING_DECK_Y + 0.015, -13.55), Vector3(27.4, 0.03, 0.35), m_yellow, false, false)
	WorldBuilderUtils.add_box(deck, Vector3(0.0, WORKING_DECK_Y + 0.015,  13.55), Vector3(27.4, 0.03, 0.35), m_yellow, false, false)
	WorldBuilderUtils.add_box(deck, Vector3(-13.55, WORKING_DECK_Y + 0.015, 0.0), Vector3(0.35, 0.03, 27.4), m_yellow, false, false)
	WorldBuilderUtils.add_box(deck, Vector3( 13.55, WORKING_DECK_Y + 0.015, 0.0), Vector3(0.35, 0.03, 27.4), m_yellow, false, false)

	# Safety perimeter railings around Working Deck (1.15m tall, MultiMesh posts + collider rails!)
	_build_deck_railings(deck, WORKING_DECK_Y, 13.55, 13.55, "WorkingDeckRailings", m_white, m_yellow, false)

	# Main Command & Crew Quarters Cabin (sits under Helipad deck on NW/Center-West, Y = 12.0 -> 16.8m)
	var cab := Node3D.new()
	cab.name = "CommandCabin"
	cab.position = Vector3(-2.5, WORKING_DECK_Y, -2.5)
	deck.add_child(cab)
	WorldBuilderUtils.add_box(cab, Vector3(0.0, 2.35, 0.0), Vector3(13.6, 4.7, 11.4), m_cream, true, true)
	# Crisp Vietnam Navy blue roof band & side stripe
	WorldBuilderUtils.add_box(cab, Vector3(0.0, 4.45, 0.0), Vector3(14.0, 0.55, 11.8), m_blue, false, true)
	WorldBuilderUtils.add_box(cab, Vector3(0.0, 0.45, 0.0), Vector3(13.8, 0.90, 11.6), m_blue, false, false)
	# Glowing command cabin windows on all 4 facades
	for wx in [-4.2, -1.4, 1.4, 4.2]:
		WorldBuilderUtils.add_box(cab, Vector3(wx, 2.65,  5.76), Vector3(1.65, 1.25, 0.12), m_win, false, false)
		WorldBuilderUtils.add_box(cab, Vector3(wx, 2.65, -5.76), Vector3(1.65, 1.25, 0.12), m_win, false, false)
	for wz in [-2.8, 2.8]:
		WorldBuilderUtils.add_box(cab, Vector3( 6.86, 2.65, wz), Vector3(0.12, 1.25, 1.9), m_win, false, false)
		WorldBuilderUtils.add_box(cab, Vector3(-6.86, 2.65, wz), Vector3(0.12, 1.25, 1.9), m_win, false, false)
	# Watertight steel naval bulkhead door on East face
	WorldBuilderUtils.add_box(cab, Vector3(6.85, 1.15, 0.0), Vector3(0.16, 2.15, 1.2), m_steel, false, false)
	# Red & gold sovereignty signboard on South cabin facade ("DK1/15")
	WorldBuilderUtils.add_box(cab, Vector3(0.0, 3.85, 5.82), Vector3(7.6, 0.85, 0.12), m_red, false, false)
	WorldBuilderUtils.add_box(cab, Vector3(0.0, 3.85, 5.90), Vector3(6.6, 0.20, 0.06), m_gold, false, false)

	# Freshwater storage cisterns & generator module on West walkway
	WorldBuilderUtils.add_cylinder(deck, Vector3(-11.2, WORKING_DECK_Y + 1.35, -6.5), 1.05, 1.05, 2.7, m_blue, true, true, 12)
	WorldBuilderUtils.add_cylinder(deck, Vector3(-11.2, WORKING_DECK_Y + 1.35, -3.6), 1.05, 1.05, 2.7, m_blue, true, true, 12)
	WorldBuilderUtils.add_box(deck, Vector3(-11.2, WORKING_DECK_Y + 1.15, 2.8), Vector3(2.2, 2.3, 4.4), m_steel, true, true)

	# Solar Panel Array along East & North working deck balconies (tilted toward tropical sun)
	for si in range(5):
		var sz := -9.2 + float(si) * 3.2
		var pan := WorldBuilderUtils.add_box(deck, Vector3(11.4, WORKING_DECK_Y + 1.15, sz), Vector3(2.1, 0.10, 2.7), m_solar, true, false)
		pan.rotation.z = -0.32
		WorldBuilderUtils.add_cylinder(deck, Vector3(11.4, WORKING_DECK_Y + 0.55, sz), 0.08, 0.10, 1.1, m_steel, false, false, 8)
	for si in range(4):
		var sx := -8.0 + float(si) * 4.2
		var pan_n := WorldBuilderUtils.add_box(deck, Vector3(sx, WORKING_DECK_Y + 1.15, -11.4), Vector3(3.4, 0.10, 2.0), m_solar, true, false)
		pan_n.rotation.x = 0.32
		WorldBuilderUtils.add_cylinder(deck, Vector3(sx, WORKING_DECK_Y + 0.55, -11.4), 0.08, 0.10, 1.1, m_steel, false, false, 8)

	# Spinning X-band Maritime Navigation Radar & VHF mast on NW corner (rises cleanly outside Helipad footprint)
	WorldBuilderUtils.add_cylinder(deck, Vector3(-12.2, WORKING_DECK_Y + 5.2, -12.2), 0.16, 0.24, 10.4, m_white, true, false, 10)
	var rad_pivot := Node3D.new()
	rad_pivot.name = "DK1MarineRadar"
	rad_pivot.position = Vector3(-12.2, WORKING_DECK_Y + 10.55, -12.2)
	deck.add_child(rad_pivot)
	WorldBuilderUtils.add_box(rad_pivot, Vector3(0.0, 0.0, 0.0), Vector3(2.6, 0.28, 0.26), m_white, false, false)
	WorldBuilderUtils.add_box(rad_pivot, Vector3(0.0, -0.25, 0.0), Vector3(0.42, 0.36, 0.42), m_steel, false, false)
	_dk1_radar = rad_pivot

	# Iconic Vietnamese Flagpole at NE corner (12.2, 12.0, -12.2) soaring to Y = 25.5m
	var fp := Node3D.new()
	fp.name = "DK1NationalFlagpole"
	fp.position = Vector3(12.2, WORKING_DECK_Y, -12.2)
	deck.add_child(fp)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 6.75, 0.0), 0.09, 0.18, 13.5, m_white, true, true, 10)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 13.6, 0.0), 0.18, 0.18, 0.22, m_gold, false, false, 10)
	var f_pivot := Node3D.new()
	f_pivot.name = "DK1FlagCloth"
	f_pivot.position = Vector3(0.0, 12.1, 0.0)
	fp.add_child(f_pivot)
	var f_mat := m_red.duplicate() as StandardMaterial3D
	f_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	WorldBuilderUtils.add_box(f_pivot, Vector3(1.85, 0.0, 0.0), Vector3(3.6, 2.4, 0.05), f_mat, false, true)
	WorldBuilderUtils.add_box(f_pivot, Vector3(1.85, 0.0, 0.0), Vector3(0.76, 0.76, 0.09), m_gold, false, false)
	_flag_cloth = f_pivot

	# Register cabin into occluder_boxes
	occluder_boxes.append(AABB(
		global_position + Vector3(-9.3, WORKING_DECK_Y, -8.2),
		Vector3(13.6, 4.7, 11.4)
	))


func _build_helipad_deck_and_stairs() -> void:
	var hpad := Node3D.new()
	hpad.name = "HelipadDeck"
	add_child(hpad)

	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_rwy := WorldBuilderUtils.get_mat("runway_asphalt")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_green := WorldBuilderUtils.get_mat("beacon_green")

	# Support steel columns carrying Helipad deck from Working Deck Y = 12.0m -> Y = 17.0m
	for sx in [-9.2, 9.2]:
		for sz in [-9.2, 9.2]:
			WorldBuilderUtils.add_cylinder(hpad, Vector3(sx, WORKING_DECK_Y + 2.5, sz), 0.36, 0.42, 5.0, m_steel, true, true, 10)
	# Under-helipad steel lattice beams
	for bx in [-8.5, 0.0, 8.5]:
		WorldBuilderUtils.add_box(hpad, Vector3(bx, HELIPAD_DECK_Y - 0.65, 0.0), Vector3(0.45, 0.55, 20.8), m_steel, false, false)
	for bz in [-8.5, 0.0, 8.5]:
		WorldBuilderUtils.add_box(hpad, Vector3(0.0, HELIPAD_DECK_Y - 0.65, bz), Vector3(20.8, 0.55, 0.45), m_steel, false, false)

	# Main Walkable Helipad Deck (22.0m x 22.0m, top surface STRICTLY at Y = 17.50m, collision_layer = 1!)
	WorldBuilderUtils.add_box(
		hpad,
		Vector3(0.0, HELIPAD_DECK_Y - 0.22, 0.0),
		Vector3(22.0, 0.44, 22.0),
		m_rwy,
		true,
		true,
		"DK1HelipadFloor"
	)

	# Bold Yellow Helipad Circle + Crisp Yellow 'H' centered at (0, 17.5, 0)
	WorldBuilderUtils.add_cylinder(hpad, Vector3(0.0, HELIPAD_DECK_Y + 0.012, 0.0), 8.6, 8.6, 0.02, m_yellow, false, false, 28)
	WorldBuilderUtils.add_cylinder(hpad, Vector3(0.0, HELIPAD_DECK_Y + 0.018, 0.0), 7.85, 7.85, 0.02, m_rwy, false, false, 28)
	WorldBuilderUtils.add_box(hpad, Vector3(-2.35, HELIPAD_DECK_Y + 0.028, 0.0), Vector3(1.05, 0.02, 7.2), m_yellow, false, false)
	WorldBuilderUtils.add_box(hpad, Vector3( 2.35, HELIPAD_DECK_Y + 0.028, 0.0), Vector3(1.05, 0.02, 7.2), m_yellow, false, false)
	WorldBuilderUtils.add_box(hpad, Vector3( 0.0,  HELIPAD_DECK_Y + 0.028, 0.0), Vector3(5.2, 0.02, 1.05), m_yellow, false, false)

	# Outward-angled safety perimeter netting ledges around Helipad (leaves helicopter rotor disc 100% unobstructed!)
	var net_edges: Array[Array] = [
		[Vector3(0.0, HELIPAD_DECK_Y - 0.05, -11.75), Vector3(22.4, 0.08, 1.5), Vector3( 0.22, 0.0, 0.0)],
		[Vector3(-11.75, HELIPAD_DECK_Y - 0.05, 0.0), Vector3(1.5, 0.08, 22.4), Vector3( 0.0, 0.0, -0.22)],
		[Vector3( 11.75, HELIPAD_DECK_Y - 0.05, 0.0), Vector3(1.5, 0.08, 22.4), Vector3( 0.0, 0.0,  0.22)],
		[Vector3(-2.2, HELIPAD_DECK_Y - 0.05,  11.75), Vector3(18.0, 0.08, 1.5), Vector3(-0.22, 0.0, 0.0)],
	]
	for ne in net_edges:
		var seg := WorldBuilderUtils.add_box(hpad, ne[0], ne[1], m_steel, false, false)
		seg.rotation = ne[2]
	# Low perimeter safety curb colliders on Helipad (leaving SE stair entry x in [7.2, 10.6], z=+11.0 OPEN!)
	WorldBuilderUtils.add_box(hpad, Vector3(0.0, HELIPAD_DECK_Y + 0.14, -10.92), Vector3(22.0, 0.28, 0.18), m_yellow, true, false)
	WorldBuilderUtils.add_box(hpad, Vector3(-10.92, HELIPAD_DECK_Y + 0.14, 0.0), Vector3(0.18, 0.28, 22.0), m_yellow, true, false)
	WorldBuilderUtils.add_box(hpad, Vector3( 10.92, HELIPAD_DECK_Y + 0.14, 0.0), Vector3(0.18, 0.28, 22.0), m_yellow, true, false)
	WorldBuilderUtils.add_box(hpad, Vector3(-2.0, HELIPAD_DECK_Y + 0.14, 10.92), Vector3(18.0, 0.28, 0.18), m_yellow, true, false)

	# MultiMeshInstance3D: 12 Emissive Green Helipad Perimeter Deck Lights (1 draw call, 0 dynamic lights!)
	var light_mesh := CylinderMesh.new()
	light_mesh.top_radius = 0.16
	light_mesh.bottom_radius = 0.20
	light_mesh.height = 0.18
	light_mesh.radial_segments = 8
	light_mesh.material = m_green
	var light_xforms: Array[Transform3D] = []
	for ofs in [-9.6, 0.0, 9.6]:
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3(ofs, HELIPAD_DECK_Y + 0.10, -10.5)))
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3(ofs, HELIPAD_DECK_Y + 0.10,  10.5)))
	for ofs in [-5.2, 5.2]:
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3(-10.5, HELIPAD_DECK_Y + 0.10, ofs)))
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3( 10.5, HELIPAD_DECK_Y + 0.10, ofs)))
	WorldBuilderUtils.create_multimesh(hpad, "DK1HelipadLights", light_mesh, light_xforms, false, 1400.0)

	# Aviation obstruction flashing red corner strobes (emissive only!)
	for cx in [-11.0, 11.0]:
		for cz in [-11.0, 11.0]:
			var dome := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.22
			sm.height = 0.44
			sm.radial_segments = 8
			sm.rings = 5
			sm.material = _strobe_mat
			dome.mesh = sm
			dome.position = Vector3(cx, HELIPAD_DECK_Y + 0.34, cz)
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hpad.add_child(dome)

	# Smooth Walkable Two-Flight Steel Staircase along South side connecting Y = 12.0m <-> Y = 17.5m
	var mid_y := (WORKING_DECK_Y + HELIPAD_DECK_Y) * 0.5  # 14.75m
	# Flight 1: Working Deck (-8.2, 12.0, 12.2) -> Mid-Landing (-0.4, 14.75, 12.2) (smooth 19.4 deg slope)
	WorldBuilderUtils.add_ramp(
		hpad,
		Vector3(-8.2, WORKING_DECK_Y, 12.2),
		Vector3(-0.4, mid_y, 12.2),
		2.2,
		m_steel,
		0.32
	)
	# Mid-landing platform at (0.8, 14.75, 12.2)
	WorldBuilderUtils.add_box(hpad, Vector3(0.8, mid_y - 0.16, 12.2), Vector3(2.8, 0.32, 2.4), m_steel, true, true)
	# Flight 2: Mid-Landing (2.0, 14.75, 12.2) -> Upper Entry Landing (9.0, 17.5, 12.2)
	WorldBuilderUtils.add_ramp(
		hpad,
		Vector3(2.0, mid_y, 12.2),
		Vector3(9.0, HELIPAD_DECK_Y, 12.2),
		2.2,
		m_steel,
		0.32
	)
	# Seamless Helipad entry bridge connecting stair top (9.0, 17.5, 12.2) onto Helipad SE corner (9.0, 17.5, 10.6)
	WorldBuilderUtils.add_box(hpad, Vector3(9.0, HELIPAD_DECK_Y - 0.16, 11.6), Vector3(3.0, 0.32, 2.6), m_steel, true, true)
	# Support columns under mid-landing & upper stair landing
	WorldBuilderUtils.add_cylinder(hpad, Vector3(0.8, WORKING_DECK_Y + 1.35, 12.2), 0.18, 0.22, 2.7, m_steel, true, false, 8)
	WorldBuilderUtils.add_cylinder(hpad, Vector3(9.0, WORKING_DECK_Y + 2.75, 12.2), 0.18, 0.22, 5.5, m_steel, true, false, 8)

	# Clean thin sloped steel tubular handrails + vertical stanchions + stair-aligned safety colliders (z = 13.32)
	var rail_z := 13.32
	# Flight 1 outer sloped handrail: (-8.2, 12.0) -> (-0.4, 14.75)
	_add_sloped_handrail(hpad, Vector3(-8.2, WORKING_DECK_Y, rail_z), Vector3(-0.4, mid_y, rail_z), 5, m_white, m_yellow)
	# Mid-landing outer horizontal handrail: (-0.4, 14.75) -> (2.0, 14.75)
	_add_sloped_handrail(hpad, Vector3(-0.4, mid_y, rail_z), Vector3(2.0, mid_y, rail_z), 2, m_white, m_yellow)
	# Flight 2 outer sloped handrail: (2.0, 14.75) -> (9.0, 17.5)
	_add_sloped_handrail(hpad, Vector3(2.0, mid_y, rail_z), Vector3(9.0, HELIPAD_DECK_Y, rail_z), 5, m_white, m_yellow)
	# Upper entry landing south & east guard handrails tying seamlessly into Helipad SE edge
	_add_sloped_handrail(hpad, Vector3(9.0, HELIPAD_DECK_Y, rail_z), Vector3(10.45, HELIPAD_DECK_Y, rail_z), 1, m_white, m_yellow)
	_add_sloped_handrail(hpad, Vector3(10.45, HELIPAD_DECK_Y, rail_z), Vector3(10.45, HELIPAD_DECK_Y, 11.0), 2, m_white, m_yellow)
	# Inner (north) stair handrail on Flight 2 (above working deck gap) so player cannot slip under Helipad
	_add_sloped_handrail(hpad, Vector3(2.0, mid_y, 11.12), Vector3(7.4, HELIPAD_DECK_Y, 11.12), 4, m_white, m_yellow)


func _build_deck_railings(
	parent: Node3D,
	deck_y: float,
	hx: float,
	hz: float,
	node_name: String,
	post_mat: Material,
	rail_mat: Material,
	leave_se_gap: bool
) -> void:
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.10, 1.12, 0.10)
	post_mesh.material = post_mat
	var post_xforms: Array[Transform3D] = []

	for side in range(4):
		var steps := 11
		for i in range(steps + 1):
			var u := lerpf(-1.0, 1.0, float(i) / float(steps))
			var px := 0.0
			var pz := 0.0
			match side:
				0:
					px = u * hx
					pz = -hz
				1:
					px = u * hx
					pz = hz
				2:
					px = -hx
					pz = u * hz
				3:
					px = hx
					pz = u * hz
			if leave_se_gap and side == 1 and px > 7.0 and px < 10.6:
				continue
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, deck_y + 0.56, pz)))
	WorldBuilderUtils.create_multimesh(parent, node_name, post_mesh, post_xforms, false, 420.0)

	# Top & mid safety rail bars with solid colliders on layer 1
	WorldBuilderUtils.add_box(parent, Vector3(0.0, deck_y + 1.05, -hz), Vector3(hx * 2.0, 0.10, 0.10), rail_mat, true, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, deck_y + 0.58, -hz), Vector3(hx * 2.0, 0.08, 0.08), post_mat, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(-hx, deck_y + 1.05, 0.0), Vector3(0.10, 0.10, hz * 2.0), rail_mat, true, false)
	WorldBuilderUtils.add_box(parent, Vector3(-hx, deck_y + 0.58, 0.0), Vector3(0.08, 0.08, hz * 2.0), post_mat, false, false)
	WorldBuilderUtils.add_box(parent, Vector3( hx, deck_y + 1.05, 0.0), Vector3(0.10, 0.10, hz * 2.0), rail_mat, true, false)
	WorldBuilderUtils.add_box(parent, Vector3( hx, deck_y + 0.58, 0.0), Vector3(0.08, 0.08, hz * 2.0), post_mat, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, deck_y + 1.05,  hz), Vector3(hx * 2.0, 0.10, 0.10), rail_mat, true, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, deck_y + 0.58,  hz), Vector3(hx * 2.0, 0.08, 0.08), post_mat, false, false)


func _add_sloped_handrail(
	parent: Node3D,
	start_base: Vector3,
	end_base: Vector3,
	post_segments: int,
	post_mat: Material,
	top_rail_mat: Material
) -> void:
	var rail_h := 1.05
	var mid_h := 0.54
	var top_a := start_base + Vector3(0.0, rail_h, 0.0)
	var top_b := end_base + Vector3(0.0, rail_h, 0.0)
	var mid_a := start_base + Vector3(0.0, mid_h, 0.0)
	var mid_b := end_base + Vector3(0.0, mid_h, 0.0)

	# Thin tubular top yellow handrail & white mid knee-rail
	_add_strut(parent, top_a, top_b, 0.045, top_rail_mat, 8)
	_add_strut(parent, mid_a, mid_b, 0.030, post_mat, 8)

	# Vertical steel stanchions evenly distributed along the flight
	var segs := maxi(post_segments, 1)
	for i in range(segs + 1):
		var frac := float(i) / float(segs)
		var base_p := start_base.lerp(end_base, frac)
		_add_strut(parent, base_p, base_p + Vector3(0.0, rail_h, 0.0), 0.032, post_mat, 6)

	# Stair-aligned invisible safety collider on layer 1 (prevents stepping off stairs)
	var diff := end_base - start_base
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if slope_len < 0.05:
		return
	var mid := (start_base + end_base) * 0.5 + Vector3(0.0, rail_h * 0.52, 0.0)
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, maxf(horiz_len, 0.01))

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid
	body.rotation = Vector3(pitch, yaw, 0.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.14, rail_h + 0.10, slope_len + 0.12)
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


func _add_strut(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material, segs: int) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length

	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = segs
	cm.material = mat

	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = mid

	var up_axis := dir
	var ref_vec := Vector3.RIGHT if absf(up_axis.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(up_axis).normalized()
	var z_axis := x_axis.cross(up_axis).normalized()
	mi.basis = Basis(x_axis, up_axis, z_axis)
	parent.add_child(mi)
