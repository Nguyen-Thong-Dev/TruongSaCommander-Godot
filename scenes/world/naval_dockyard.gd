extends Node3D
class_name NavalDockyard

## V4.0 Wave 2 — Independent Expanded Truong Sa Naval Port & Maintenance Complex (Metal iOS 60 FPS, 0 Dynamic Lights)
## ZONE A — COMBAT NAVAL PORT (x in [10, 250], Y = 2.85m, seabed -4.50m):
##   1. Main Pier 1 [10..126, -10..6]: Live SSN-189 Kilo 636 berth (68, 16.5), CQ-01 boarding step (106, -11.4),
##      SSN-189 door (58, 2.85, 4.4) & Pier Fishing Spot (48, 2.85, 3.0) 100% preserved!
##   2. Extended Naval Spine [126..250, -10..6] + Security Gate (14, 2.85, -14) + Tech Zone Gate (x=250)
##   3. Finger Pier 2 [142..158, 6..100]: West berth reserved for Kilo 636 #2 (HQ-183, Wave 3); East berth Molniya 377!
##   4. Finger Pier 3 [210..226, 6..108]: West berth Molniya 378; East berth (236.5, 58.0) prepared for CSB 8002 (Wave 4)!
## ZONE B — TECHNICAL MAINTENANCE, FLOATING DRYDOCK & HANGAR (x in [250, 362]):
##   5. Heavy Technical Apron [250..354, -14..14]
##   6. Large Maintenance Hangar [268..314, -13.5..4.5] (46m x 18m x 13.5m) with open South bay & interior machines/props!
##   7. Animated Rail Portal Gantry Crane (rails x in [264..344], z=6.5 & 12.8; moves, slews & hoists 06:30-18:00!)
##   8. Floating Drydock [292..314, 20..96] cradling Molniya 375 (303, 1.8, 58) on keel blocks + 2-tier scaffolding,
##      2 rotating mini wing-wall cranes, 2 ballast water discharge pumps, amber beacons & engineers (0 fake welding sparks!)
##   9. Expanded SE Breakwater [346..362, -14..118] + South Spur [322..362, 110..124] + Tetrapods + Green Beacon (324, 117).

var occluder_boxes: Array[AABB] = []

var _anim_t: float = 0.0
var _gantry_carriage: Node3D = null
var _gantry_turret: Node3D = null
var _gantry_cable: MeshInstance3D = null
var _gantry_hook: Node3D = null
var _mini_cranes: Array[Node3D] = []
var _molniya_radars: Array[Node3D] = []
var _pier_lamp_bulb_mat: StandardMaterial3D = null
var _amber_beacon_mat: StandardMaterial3D = null
var _drydock_water_pumps: Array[GPUParticles3D] = []
var _sign_bg_mats: Dictionary = {}
var _game_state: Node = null


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_build_zone_a_piers_and_gates()
	_build_zone_b_apron_and_hangar()
	_build_rail_portal_gantry_crane()
	_build_floating_drydock()
	_build_se_breakwater_and_tetrapods()
	_spawn_molniya_squadron()
	_spawn_static_kilo_hq183()

	# Batch all static piers, gates, hangar, drydock hull, scaffolding, mooring ropes & gangways
	# with detail_vis_end = 0.0 so main_world.gd merges ALL of NavalDockyard into IslandMergedMajorBatches (0 extra DC)!
	# Animated crane pivots already use 1-DC single-surface vertex-colored ArrayMeshes!
	WorldBuilderUtils.batch_static_meshes(self, 0.0)
	_sync_night_and_working_hours(0.016)


func _process(delta: float) -> void:
	_anim_t += delta
	_sync_night_and_working_hours(delta)


func _sync_night_and_working_hours(delta: float) -> void:
	var tod: float = float(_game_state.get("time_of_day")) if _game_state != null else 9.5
	var nf: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var sf: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var is_work_hours := (tod >= 6.50 and tod <= 18.00)

	# 1. Animated Rail Portal Gantry Crane (real working-hours travel, slewing & hoisting!)
	if _gantry_carriage != null:
		var target_x := 304.0 + sin(_anim_t * 0.048) * 28.0 if is_work_hours else 332.0
		_gantry_carriage.position.x = lerpf(_gantry_carriage.position.x, target_x, clampf(delta * 1.4, 0.0, 1.0))
	if _gantry_turret != null:
		var target_yaw := sin(_anim_t * 0.14) * 0.58 if is_work_hours else -0.25
		_gantry_turret.rotation.y = lerp_angle(_gantry_turret.rotation.y, target_yaw, clampf(delta * 1.5, 0.0, 1.0))
	if _gantry_hook != null and _gantry_cable != null:
		var drop_len := (6.4 + sin(_anim_t * 0.32) * 2.8) if is_work_hours else 3.2
		_gantry_cable.scale.y = drop_len
		_gantry_cable.position.y = 12.1 - drop_len * 0.5
		_gantry_hook.position.y = 12.1 - drop_len

	# 2. 2 Floating Drydock Mini Wing-Wall Cranes gently slewing over Molniya 375
	for i in range(_mini_cranes.size()):
		var mc := _mini_cranes[i]
		if mc != null:
			var base_yaw := -PI * 0.5 if i == 0 else PI * 0.5
			var swing := sin(_anim_t * 0.22 + float(i) * 1.9) * 0.42 if is_work_hours else 0.0
			mc.rotation.y = lerp_angle(mc.rotation.y, base_yaw + swing, clampf(delta * 1.6, 0.0, 1.0))

	# 3. Rotating Monument-E Radars on berthed Molniya 377 & 378
	for r_i in range(_molniya_radars.size()):
		var rp := _molniya_radars[r_i]
		if rp != null:
			rp.rotation.y += delta * (0.85 + float(r_i) * 0.12)

	# 4. Night-synced Pier Light Bulbs + Rotating/Pulsing Amber Drydock Hazard Beacons (0 Dynamic Lights!)
	if _pier_lamp_bulb_mat != null:
		var glow := clampf(nf * 1.15 + sf * 0.25, 0.0, 1.0)
		_pier_lamp_bulb_mat.emission_energy_multiplier = lerpf(0.10, 4.0, glow)
	if _amber_beacon_mat != null:
		var pulse := 0.5 + 0.5 * sin(_anim_t * 4.4)
		_amber_beacon_mat.emission_energy_multiplier = lerpf(0.8, 3.8, pulse) * (1.2 if nf > 0.3 else 0.85)


# ==============================================================================
# HELPER: CRISP 3D SIGNBOARD WITH BACKING PANEL & LABEL3D (0 EXTERNAL BLOAT)
# ==============================================================================
func _add_text_signboard(
	parent: Node3D,
	pos: Vector3,
	board_size: Vector2,
	text_str: String,
	rot_y: float = 0.0,
	bg_col: Color = Color(0.10, 0.24, 0.44),
	txt_col: Color = Color(0.98, 0.88, 0.34),
	font_px: int = 72,
	pix_sz: float = 0.0068,
	two_sided: bool = false,
	board_depth: float = 0.12,
	vis_end: float = 155.0
) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)

	var mat_key := bg_col.to_html(false)
	var bg_mat: StandardMaterial3D = _sign_bg_mats.get(mat_key, null)
	if bg_mat == null:
		bg_mat = StandardMaterial3D.new()
		bg_mat.albedo_color = bg_col
		bg_mat.roughness = 0.84
		bg_mat.metallic_specular = 0.18
		_sign_bg_mats[mat_key] = bg_mat
	var m_gold := WorldBuilderUtils.get_mat("gold")

	WorldBuilderUtils.add_box(holder, Vector3.ZERO, Vector3(board_size.x + 0.18, board_size.y + 0.18, maxf(0.10, board_depth - 0.02)), m_gold, false, false)
	var bg_z := 0.0 if two_sided else 0.015
	WorldBuilderUtils.add_box(holder, Vector3(0.0, 0.0, bg_z), Vector3(board_size.x, board_size.y, board_depth), bg_mat, false, false)

	var sides: Array[float] = [1.0]
	if two_sided:
		sides.append(-1.0)
	var lbl_off := board_depth * 0.5 + 0.024
	for s in sides:
		var lbl := Label3D.new()
		lbl.text = text_str
		lbl.position = Vector3(0.0, 0.0, s * lbl_off + (0.0 if two_sided else 0.015))
		lbl.rotation.y = 0.0 if s > 0.0 else PI
		lbl.font_size = font_px
		lbl.pixel_size = pix_sz
		lbl.outline_size = 5
		lbl.modulate = txt_col
		lbl.outline_modulate = Color(0.05, 0.08, 0.13)
		lbl.shaded = false
		lbl.double_sided = false
		lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.visibility_range_end = vis_end if s > 0.0 else minf(vis_end, 85.0)
		holder.add_child(lbl)
	return holder


# ==============================================================================
# ZONE A — EXPANDED COMBAT NAVAL PORT (x in [10, 250], 3 PIERS + 2 GATES)
# ==============================================================================
func _build_zone_a_piers_and_gates() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y # 2.85m
	var deck_h := py + 4.50              # 7.35m down to seabed Y = -4.50m
	var deck_cy := py - deck_h * 0.5     # -0.825m

	var m_conc := WorldBuilderUtils.get_mat("pier_concrete")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_blue := WorldBuilderUtils.get_mat("roof_blue")

	# 1. Main Naval Pier 1 [10..126, -10..6] (preserves SSN-189, CQ-01, door (58,4.4) & fishing (48,3.0)!)
	WorldBuilderUtils.add_box(self, Vector3(68.0, deck_cy, -2.0), Vector3(116.0, deck_h, 16.0), m_conc, true, false, "MainNavalPier1")
	WorldBuilderUtils.add_box(self, Vector3(106.0, 0.85, -11.4), Vector3(10.0, 1.7, 2.6), m_rubber, true, false, "CQBoardingStep")

	# 2. Extended Naval Spine [126..250, -10..6] (124m x 16m)
	WorldBuilderUtils.add_box(self, Vector3(188.0, deck_cy, -2.0), Vector3(124.0, deck_h, 16.0), m_conc, true, false, "NavalPortSpineExt")

	# 3. Finger Pier 2 [142..158, 6..100] (16m x 94m)
	WorldBuilderUtils.add_box(self, Vector3(150.0, deck_cy, 53.0), Vector3(16.0, deck_h, 94.0), m_conc, true, false, "FingerPier2")

	# 4. Finger Pier 3 [210..226, 6..108] (16m x 102m)
	WorldBuilderUtils.add_box(self, Vector3(218.0, deck_cy, 57.0), Vector3(16.0, deck_h, 102.0), m_conc, true, false, "FingerPier3")

	# Safety Yellow Curbs (leaving causeway ramp x in [6..22] & Finger Pier junctions completely flush & walkable!)
	WorldBuilderUtils.add_box(self, Vector3(76.0, py + 0.07, 5.78), Vector3(131.6, 0.14, 0.42), m_yellow, false, false)    # Pier1 + Spine S [10..142]
	WorldBuilderUtils.add_box(self, Vector3(184.0, py + 0.07, 5.78), Vector3(51.6, 0.14, 0.42), m_yellow, false, false)    # Spine S [158..210]
	WorldBuilderUtils.add_box(self, Vector3(238.0, py + 0.07, 5.78), Vector3(23.6, 0.14, 0.42), m_yellow, false, false)    # Spine S [226..250]
	WorldBuilderUtils.add_box(self, Vector3(136.0, py + 0.07, -9.78), Vector3(227.6, 0.14, 0.42), m_yellow, false, false)  # North edge [22..250]
	# Finger Pier 2 curbs (W, E, S)
	WorldBuilderUtils.add_box(self, Vector3(142.22, py + 0.07, 53.0), Vector3(0.42, 0.14, 93.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(157.78, py + 0.07, 53.0), Vector3(0.42, 0.14, 93.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(150.0,  py + 0.07, 99.78), Vector3(15.6, 0.14, 0.42), m_yellow, false, false)
	# Finger Pier 3 curbs (W, E, S)
	WorldBuilderUtils.add_box(self, Vector3(210.22, py + 0.07, 57.0), Vector3(0.42, 0.14, 101.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(225.78, py + 0.07, 57.0), Vector3(0.42, 0.14, 101.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(218.0,  py + 0.07, 107.78), Vector3(15.6, 0.14, 0.42), m_yellow, false, false)

	# Berth Identification Signboards on Finger Piers 2 & 3 (Wave 3 Kilo 636 #2 & Wave 4 CSB 8002!)
	# Finger Pier 2 West (HQ-183 Kilo 636 #2 Wave 3 berth)
	WorldBuilderUtils.add_cylinder(self, Vector3(144.2, py + 1.4, 24.0), 0.09, 0.09, 2.8, m_steel, false, false, 8)
	_add_text_signboard(self, Vector3(144.2, py + 2.85, 24.0), Vector2(4.6, 0.96), "BẾN TÀU NGẦM KILO · HQ-183", PI * 0.5, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.46), 72, 0.0046, true, 0.12, 125.0)
	# Finger Pier 3 East (CSB 8002 DN-2000 Wave 4 berth at x=236.5, z=58.0!)
	WorldBuilderUtils.add_cylinder(self, Vector3(223.8, py + 1.4, 58.0), 0.09, 0.09, 2.8, m_steel, false, false, 8)
	_add_text_signboard(self, Vector3(223.8, py + 2.85, 58.0), Vector2(5.2, 1.08), "BẾN TÀU CSB 8002 · DN-2000", PI * 0.5, Color(0.10, 0.24, 0.44), Color(0.98, 0.96, 0.90), 76, 0.0052, true, 0.12, 135.0)
	# Waiting movable boarding gangway platform neatly parked on Finger Pier 3 East apron for CSB 8002
	WorldBuilderUtils.add_box(self, Vector3(222.8, py + 0.36, 46.0), Vector3(2.2, 0.72, 6.2), m_blue, true, false)
	WorldBuilderUtils.add_box(self, Vector3(222.8, py + 1.15, 46.0), Vector3(2.3, 0.08, 6.3), m_white, false, false)

	# --------------------------------------------------------------------------
	# Naval Port Security Control Gate at (14.0, 2.85, -14.0) (straddles South Causeway!)
	# --------------------------------------------------------------------------
	var sg := Node3D.new()
	sg.name = "NavalPortSecurityGate"
	sg.position = Vector3(14.0, py, -14.0)
	add_child(sg)
	# Twin monumental cream-red pillars sitting cleanly on causeway shoulders (x = +-7.3 -> 13.6m clear span!)
	for sx: float in [-7.3, 7.3]:
		WorldBuilderUtils.add_box(sg, Vector3(sx, 2.85, 0.0), Vector3(1.15, 6.20, 1.15), m_white, true, true)
		WorldBuilderUtils.add_box(sg, Vector3(sx, 0.15, 0.0), Vector3(1.38, 1.40, 1.38), WorldBuilderUtils.get_mat("plinth_base"), false, false)
		WorldBuilderUtils.add_box(sg, Vector3(sx, 5.95, 0.0), Vector3(1.42, 0.26, 1.42), m_gold, false, false)
	# Overhead crimson/gold portal archway (clear height 5.2m!)
	WorldBuilderUtils.add_box(sg, Vector3(0.0, 5.90, 0.0), Vector3(15.9, 1.05, 0.96), m_red, false, false)
	WorldBuilderUtils.add_box(sg, Vector3(0.0, 6.48, 0.0), Vector3(16.2, 0.16, 1.12), m_gold, false, false)
	WorldBuilderUtils.add_box(sg, Vector3(0.0, 5.34, 0.0), Vector3(16.2, 0.14, 1.08), m_gold, false, false)
	_add_text_signboard(sg, Vector3(0.0, 5.90, 0.0), Vector2(12.2, 0.88), "QUÂN CẢNG TRƯỜNG SA · KHU VỰC QUÂN SỰ", 0.0, Color(0.66, 0.12, 0.10), Color(0.98, 0.90, 0.34), 76, 0.0058, true, 1.08, 145.0)
	# Compact Naval Guard Booth on West shoulder (-8.4, 0, -1.8) + solid concrete pier foundation + raised open barrier arm
	WorldBuilderUtils.add_box(sg, Vector3(-8.4, -3.72, -1.8), Vector3(3.2, deck_h, 3.6), m_conc, true, false)
	WorldBuilderUtils.add_box(sg, Vector3(-8.4, 1.25, -1.8), Vector3(2.2, 2.7, 2.4), m_white, true, false)
	WorldBuilderUtils.add_box(sg, Vector3(-8.4, 2.68, -1.8), Vector3(2.6, 0.22, 2.8), m_blue, false, false)
	WorldBuilderUtils.add_box(sg, Vector3(-8.4, 1.55, -0.58), Vector3(1.4, 0.95, 0.08), WorldBuilderUtils.get_mat("glass_navy"), false, false)
	var bar_arm := WorldBuilderUtils.add_box(sg, Vector3(-6.2, 3.1, 0.0), Vector3(0.12, 4.4, 0.12), m_red, false, false)
	bar_arm.rotation.z = -0.18 # Raised open for smooth Jeep & foot transit!

	# --------------------------------------------------------------------------
	# Technical & Maintenance Zone Portal Gate at x = 250.0, z = -2.0
	# --------------------------------------------------------------------------
	var tg := Node3D.new()
	tg.name = "TechnicalZoneGate"
	tg.position = Vector3(250.0, py, -2.0)
	add_child(tg)
	for sz: float in [-7.35, 7.35]:
		WorldBuilderUtils.add_box(tg, Vector3(0.0, 3.15, sz), Vector3(1.10, 6.30, 1.10), m_steel, true, true)
		WorldBuilderUtils.add_box(tg, Vector3(0.0, 0.45, sz), Vector3(1.30, 0.90, 1.30), m_yellow, false, false)
	WorldBuilderUtils.add_box(tg, Vector3(0.0, 6.25, 0.0), Vector3(1.05, 1.18, 16.0), m_blue, false, true)
	WorldBuilderUtils.add_box(tg, Vector3(0.0, 6.90, 0.0), Vector3(1.22, 0.16, 16.3), m_yellow, false, false)
	WorldBuilderUtils.add_box(tg, Vector3(0.0, 5.62, 0.0), Vector3(1.22, 0.16, 16.3), m_yellow, false, false)
	_add_text_signboard(tg, Vector3(0.0, 6.25, 0.0), Vector2(13.0, 1.00), "KHU KỸ THUẬT & BẢO DƯỠNG TÀU CHIẾN", PI * 0.5, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.36), 80, 0.0062, true, 1.16, 165.0)

	# --------------------------------------------------------------------------
	# SHARED MULTIMESHES ACROSS ENTIRE EXPANDED PORT (Bollards, Fenders, Shore Power, Pier Lights!)
	# --------------------------------------------------------------------------
	var bol_xforms: Array[Transform3D] = []
	var bulb_xforms: Array[Transform3D] = []

	# Main Pier 1 + Extended Spine bollards & fenders (fenders/cabinets/poles fold into IslandMergedMajorBatches = 0 extra DC!)
	for ix in range(18, 124, 11):
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, 5.1)))
		if ix >= 28:
			bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, -9.1)))
	for ix in [132, 166, 180, 194, 204, 234, 244]:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, 5.1)))
	for ix in range(132, 248, 14):
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, -9.1)))
	for ix in range(26, 118, 9):
		WorldBuilderUtils.add_box(self, Vector3(float(ix), 1.5, 6.26), Vector3(1.1, 1.8, 0.55), m_rubber, false, false)
	for ix in [168, 182, 196, 236]:
		WorldBuilderUtils.add_box(self, Vector3(float(ix), 1.5, 6.26), Vector3(1.1, 1.8, 0.55), m_rubber, false, false)

	# Finger Pier 2 (x=142..158, z=6..100) — exact bollard Z matching HQ-377 mooring lines (26, 47.5, 56.5, 78)!
	var fp2_zs: Array[float] = [16.0, 26.0, 36.5, 47.5, 56.5, 67.5, 78.0, 88.5, 97.0]
	for fz in fp2_zs:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(142.9, py + 0.36, fz)))
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(157.1, py + 0.36, fz)))
	for fz in range(14, 98, 9):
		WorldBuilderUtils.add_box(self, Vector3(141.74, 1.5, float(fz)), Vector3(0.55, 1.8, 1.1), m_rubber, false, false)
		WorldBuilderUtils.add_box(self, Vector3(158.26, 1.5, float(fz)), Vector3(0.55, 1.8, 1.1), m_rubber, false, false)
	for fz in [22.0, 48.0, 74.0, 94.0]:
		WorldBuilderUtils.add_cylinder(self, Vector3(150.0, py + 3.1, fz), 0.08, 0.14, 6.2, m_steel, false, false, 8)
		bulb_xforms.append(Transform3D(Basis.IDENTITY, Vector3(150.0, py + 6.22, fz)))
	for fz in [32.0, 62.0, 84.0]:
		WorldBuilderUtils.add_box(self, Vector3(150.0, py + 0.72, fz), Vector3(1.10, 1.44, 0.76), m_dark, false, false)

	# Finger Pier 3 (x=210..226, z=6..108) — exact bollard Z matching HQ-378 mooring lines (26, 47.5, 56.5, 78) + CSB 8002!
	var fp3_zs: Array[float] = [16.0, 26.0, 36.5, 47.5, 56.5, 67.5, 78.0, 88.5, 98.0, 105.0]
	for fz in fp3_zs:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(210.9, py + 0.36, fz)))
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(225.1, py + 0.36, fz)))
	for fz in range(14, 104, 9):
		WorldBuilderUtils.add_box(self, Vector3(209.74, 1.5, float(fz)), Vector3(0.55, 1.8, 1.1), m_rubber, false, false)
		WorldBuilderUtils.add_box(self, Vector3(226.26, 1.5, float(fz)), Vector3(0.55, 1.8, 1.1), m_rubber, false, false)
	for fz in [22.0, 48.0, 74.0, 100.0]:
		WorldBuilderUtils.add_cylinder(self, Vector3(218.0, py + 3.1, fz), 0.08, 0.14, 6.2, m_steel, false, false, 8)
		bulb_xforms.append(Transform3D(Basis.IDENTITY, Vector3(218.0, py + 6.22, fz)))
	for fz in [32.0, 64.0, 90.0]:
		WorldBuilderUtils.add_box(self, Vector3(218.0, py + 0.72, fz), Vector3(1.10, 1.44, 0.76), m_dark, false, false)

	# Zone B Apron South bollards, fenders & perimeter work lights (clear of bollards, Hangar & containers!)
	for ix in [258, 270, 282, 292, 316, 328, 340]:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, 13.1)))
		WorldBuilderUtils.add_box(self, Vector3(float(ix), 1.5, 14.26), Vector3(1.1, 1.8, 0.55), m_rubber, false, false)
	for lx in [139.0, 167.0, 195.0, 237.0]:
		WorldBuilderUtils.add_cylinder(self, Vector3(lx, py + 3.1, -9.2), 0.08, 0.14, 6.2, m_steel, false, false, 8)
		bulb_xforms.append(Transform3D(Basis.IDENTITY, Vector3(lx, py + 6.22, -9.2)))
	for lx in [260.0, 320.0, 344.0]:
		WorldBuilderUtils.add_cylinder(self, Vector3(lx, py + 3.1, -13.1), 0.08, 0.14, 6.2, m_steel, false, false, 8)
		bulb_xforms.append(Transform3D(Basis.IDENTITY, Vector3(lx, py + 6.22, -13.1)))

	var bol_mesh := CylinderMesh.new()
	bol_mesh.top_radius = 0.25
	bol_mesh.bottom_radius = 0.29
	bol_mesh.height = 0.72
	bol_mesh.radial_segments = 10
	bol_mesh.material = m_yellow
	WorldBuilderUtils.create_multimesh(self, "NavalPierBollardsMM", bol_mesh, bol_xforms, false, 380.0)

	# Night-synced Pier Floodlight Bulbs (1 MultiMesh = 1 DC, 0 Dynamic Lights!)
	_pier_lamp_bulb_mat = StandardMaterial3D.new()
	_pier_lamp_bulb_mat.albedo_color = Color(1.0, 0.94, 0.80)
	_pier_lamp_bulb_mat.roughness = 0.28
	_pier_lamp_bulb_mat.emission_enabled = true
	_pier_lamp_bulb_mat.emission = Color(1.0, 0.84, 0.52)
	_pier_lamp_bulb_mat.emission_energy_multiplier = 0.12
	var bulb_mesh := BoxMesh.new()
	bulb_mesh.size = Vector3(0.86, 0.18, 0.42)
	bulb_mesh.material = _pier_lamp_bulb_mat
	WorldBuilderUtils.create_multimesh(self, "NavalPierLampBulbsMM", bulb_mesh, bulb_xforms, false, 320.0)


# ==============================================================================
# ZONE B — HEAVY APRON [250..354, -14..14] & LARGE MAINTENANCE HANGAR (46x18x13.5m)
# ==============================================================================
func _build_zone_b_apron_and_hangar() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var deck_h := py + 4.50
	var deck_cy := py - deck_h * 0.5

	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_conc := WorldBuilderUtils.get_mat("pier_concrete")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")
	var m_blue := WorldBuilderUtils.get_mat("roof_blue")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_teal := WorldBuilderUtils.get_mat("container_teal")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_wood := WorldBuilderUtils.get_mat("wood_deck")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# 5. Heavy Technical Apron [250..354, -14..14] (104m x 28m)
	WorldBuilderUtils.add_box(self, Vector3(302.0, deck_cy, 0.0), Vector3(104.0, deck_h, 28.0), m_dark, true, false, "HeavyTechnicalApron")
	# Yellow safety perimeter curbs (leaving West spine [z=-10..6] & South drydock bridge [x=296..310] open!)
	WorldBuilderUtils.add_box(self, Vector3(302.0, py + 0.07, -13.78), Vector3(103.6, 0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(273.0, py + 0.07,  13.78), Vector3(45.6,  0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(332.0, py + 0.07,  13.78), Vector3(43.6,  0.14, 0.42), m_yellow, false, false)

	# 6. Large Naval Maintenance Hangar [268..314, -13.5..4.5] (46m wide x 18m deep x 13.5m high)
	#    Positioned cleanly North of the gantry rails (z=6.5..12.8) so crane travels smoothly with ZERO collision!
	var hangar := Node3D.new()
	hangar.name = "MaintenanceHangar"
	hangar.position = Vector3(291.0, py, -4.5) # Local X in [-23,+23], Z in [-9,+9] -> World [268..314, -13.5..4.5]
	add_child(hangar)

	# Polished concrete workshop floor slab inside hangar (+2cm above apron)
	WorldBuilderUtils.add_box(hangar, Vector3(0.0, 0.04, 0.0), Vector3(45.4, 0.08, 17.6), m_conc, false, false)
	# Solid North, West & East exterior steel walls (height 10.6m) + South flanking pillars leaving 32m WIDE OPEN BAY!
	WorldBuilderUtils.add_box(hangar, Vector3(0.0,   5.3, -8.75), Vector3(46.0, 10.6, 0.55), m_metal, true, true)
	WorldBuilderUtils.add_box(hangar, Vector3(-22.75, 5.3,  0.0), Vector3(0.55, 10.6, 18.0), m_metal, true, true)
	WorldBuilderUtils.add_box(hangar, Vector3( 22.75, 5.3,  0.0), Vector3(0.55, 10.6, 18.0), m_metal, true, true)
	# South facade flanking walls (x in [-23..-16] and [+16..+23]) + overhead roller-shutter header (y = 8.6..10.6)!
	WorldBuilderUtils.add_box(hangar, Vector3(-19.5, 5.3, 8.75), Vector3(7.0, 10.6, 0.55), m_metal, true, true)
	WorldBuilderUtils.add_box(hangar, Vector3( 19.5, 5.3, 8.75), Vector3(7.0, 10.6, 0.55), m_metal, true, true)
	WorldBuilderUtils.add_box(hangar, Vector3(  0.0, 9.6, 8.75), Vector3(32.4, 2.0, 0.60), m_steel, false, true)
	# Rolled-up industrial corrugated steel shutter drum above open South portal
	WorldBuilderUtils.add_cylinder(hangar, Vector3(0.0, 8.55, 8.45), 0.42, 0.42, 32.0, m_blue, false, false, 10)
	# Rotate cylinder to lie along X
	(hangar.get_child(hangar.get_child_count() - 1) as Node3D).rotation.z = PI * 0.5

	# Dark concrete base plinth skirt around N/W/E & exterior heavy steel H-columns
	WorldBuilderUtils.add_box(hangar, Vector3(0.0, 0.45, -9.08), Vector3(46.4, 0.90, 0.24), m_plinth, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3(-23.08, 0.45, 0.0), Vector3(0.24, 0.90, 18.3), m_plinth, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3( 23.08, 0.45, 0.0), Vector3(0.24, 0.90, 18.3), m_plinth, false, false)
	for rx in [-22.6, -15.0, -7.5, 0.0, 7.5, 15.0, 22.6]:
		WorldBuilderUtils.add_box(hangar, Vector3(rx, 5.3, -9.05), Vector3(0.48, 10.6, 0.44), m_steel, false, false)
		# Interior steel roof truss rafters
		WorldBuilderUtils.add_box(hangar, Vector3(rx, 10.2, 0.0), Vector3(0.32, 0.42, 17.4), m_steel, false, false)
	for rz in [-8.6, -3.0, 3.0, 8.6]:
		WorldBuilderUtils.add_box(hangar, Vector3(-23.05, 5.3, rz), Vector3(0.44, 10.6, 0.48), m_steel, false, false)
		WorldBuilderUtils.add_box(hangar, Vector3( 23.05, 5.3, rz), Vector3(0.44, 10.6, 0.48), m_steel, false, false)

	# Pitched Blue-Steel Industrial Gable Roof rising to 13.5m ridge + Ridge Ventilator Monitor
	var roof_n := WorldBuilderUtils.add_box(hangar, Vector3(0.0, 11.95, -4.65), Vector3(47.6, 0.28, 10.4), m_blue, false, true)
	roof_n.rotation.x = -0.28
	var roof_s := WorldBuilderUtils.add_box(hangar, Vector3(0.0, 11.95,  4.65), Vector3(47.6, 0.28, 10.4), m_blue, false, true)
	roof_s.rotation.x = 0.28
	# Gable end triangles filled with upper rectangular fascia + ridge vent monitor (top = 13.55m!)
	WorldBuilderUtils.add_box(hangar, Vector3(-22.75, 11.6, 0.0), Vector3(0.45, 2.2, 12.0), m_steel, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3( 22.75, 11.6, 0.0), Vector3(0.45, 2.2, 12.0), m_steel, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3(0.0, 13.35, 0.0), Vector3(38.0, 0.55, 2.2), m_steel, false, false)

	# Crisp Hangar Exterior Signage facing South directly over Floating Drydock (cleanly below 10.51m roof eave!)
	WorldBuilderUtils.add_framed_sign(hangar, Vector3(0.0, 9.48, 9.22), Vector2(10.6, 1.85), "signs/sign_naval_workshop.png", 0.0, m_gold)
	_add_text_signboard(hangar, Vector3(-19.5, 7.6, 9.10), Vector2(5.4, 0.96), "XƯỞNG KỸ THUẬT", 0.0, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.36), 72, 0.0046, false, 0.12, 120.0)
	_add_text_signboard(hangar, Vector3( 19.5, 7.6, 9.10), Vector2(5.4, 0.96), "KHO VẬT TƯ · PHỤ TÙNG", 0.0, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.36), 70, 0.0044, false, 0.12, 120.0)

	# Overhead Interior Yellow Bridge Crane Beam + Subtle High-Bay Workshop Ceiling Light Strips (0 Dynamic Lights!)
	WorldBuilderUtils.add_box(hangar, Vector3(0.0, 8.9, -1.5), Vector3(44.2, 0.65, 0.72), m_yellow, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3(-4.0, 8.3, -1.5), Vector3(2.4, 0.85, 1.45), m_steel, false, false)
	var m_wglow := WorldBuilderUtils.get_mat("window_glow")
	for lx: float in [-13.5, 0.0, 13.5]:
		WorldBuilderUtils.add_box(hangar, Vector3(lx, 10.0, -3.5), Vector3(7.5, 0.14, 0.52), m_wglow, false, false)

	# ---- REALISTIC WORKSHOP INTERIOR MACHINERY & SPARE PARTS (visible right from the quay!) ----
	# A. Heavy Industrial Spare Parts Racks along North Back Wall (x in [-20..-6], z = -6.8)
	for rx in [-18.5, -13.5, -8.5]:
		for px in [-2.0, 2.0]:
			for pz in [-0.75, 0.75]:
				WorldBuilderUtils.add_box(hangar, Vector3(rx + px, 2.2, -6.8 + pz), Vector3(0.14, 4.4, 0.14), m_steel, false, false)
		for sy in [1.2, 2.6, 4.0]:
			WorldBuilderUtils.add_box(hangar, Vector3(rx, sy, -6.8), Vector3(4.2, 0.12, 1.65), m_yellow, false, false)
		# Crates & spare parts boxes stacked cleanly on shelves
		WorldBuilderUtils.add_box(hangar, Vector3(rx - 0.9, 1.72, -6.8), Vector3(1.4, 0.92, 1.25), m_wood, false, false)
		WorldBuilderUtils.add_box(hangar, Vector3(rx + 1.0, 1.68, -6.8), Vector3(1.2, 0.84, 1.15), m_teal, false, false)
		WorldBuilderUtils.add_box(hangar, Vector3(rx - 0.6, 3.12, -6.8), Vector3(1.5, 0.90, 1.20), m_orange, false, false)
		WorldBuilderUtils.add_box(hangar, Vector3(rx + 1.1, 3.05, -6.8), Vector3(1.1, 0.78, 1.10), m_wood, false, false)

	# B. 2 Giant Spare Brass Warship Propellers & Drive Shafts on Steel Cradles (center-west bay!)
	for sp_idx in range(2):
		var sx := -11.5 + float(sp_idx) * 8.5
		# Steel shaft + twin A-frame cradles
		WorldBuilderUtils.add_box(hangar, Vector3(sx - 2.2, 0.65, -0.5), Vector3(0.45, 1.3, 1.6), m_steel, true, false)
		WorldBuilderUtils.add_box(hangar, Vector3(sx + 2.2, 0.65, -0.5), Vector3(0.45, 1.3, 1.6), m_steel, true, false)
		var shaft := WorldBuilderUtils.add_cylinder(hangar, Vector3(sx, 1.35, -0.5), 0.22, 0.22, 6.4, m_steel, false, false, 10)
		shaft.rotation.z = PI * 0.5
		# Giant gleaming bronze 4-blade propeller hub at shaft end
		var hub := WorldBuilderUtils.add_cylinder(hangar, Vector3(sx + 3.15, 1.35, -0.5), 0.34, 0.28, 0.68, m_gold, false, false, 10)
		hub.rotation.z = PI * 0.5
		for bi in range(4):
			var ba := float(bi) * (PI * 0.5) + 0.35
			var blade := WorldBuilderUtils.add_box(hangar, Vector3(sx + 3.15, 1.35 + sin(ba) * 0.75, -0.5 + cos(ba) * 0.75), Vector3(0.12, 0.92, 0.38), m_gold, false, false)
			blade.rotation.x = ba

	# C. Heavy CNC Lathe & Vertical Milling Machines + Red Tool Cabinets (center-east bay x in [2..15], z = -5.6)
	# Machine 1: Heavy Naval Shaft Lathe
	WorldBuilderUtils.add_box(hangar, Vector3(4.5, 0.60, -5.8), Vector3(5.6, 1.20, 1.45), m_teal, true, false)
	WorldBuilderUtils.add_box(hangar, Vector3(2.3, 1.48, -5.8), Vector3(1.25, 0.95, 1.25), m_steel, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3(6.8, 1.35, -5.8), Vector3(0.80, 0.70, 0.95), m_steel, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3(4.6, 1.28, -5.2), Vector3(4.4, 0.14, 0.18), m_cream, false, false)
	# Machine 2: Vertical Milling Machine + Workbench
	WorldBuilderUtils.add_box(hangar, Vector3(11.2, 1.35, -6.2), Vector3(1.6, 2.7, 1.8), m_teal, true, false)
	WorldBuilderUtils.add_box(hangar, Vector3(11.2, 1.05, -5.0), Vector3(1.9, 0.35, 1.0), m_steel, false, false)
	WorldBuilderUtils.add_box(hangar, Vector3(15.2, 0.50, -6.2), Vector3(3.4, 1.0, 1.15), m_wood, true, false)
	WorldBuilderUtils.add_box(hangar, Vector3(18.2, 0.78, -6.2), Vector3(1.5, 1.56, 0.90), m_red, true, false)
	WorldBuilderUtils.add_box(hangar, Vector3(19.9, 0.78, -6.2), Vector3(1.5, 1.56, 0.90), m_red, true, false)

	# D. Yellow Technical Forklift parked cleanly inside East bay (x = 12.5, z = 2.2) facing South toward Drydock!
	var fk := Node3D.new()
	fk.name = "WorkshopForklift"
	fk.position = Vector3(12.5, 0.08, 2.2)
	hangar.add_child(fk)
	WorldBuilderUtils.add_box(fk, Vector3(0.0, 0.72, -0.35), Vector3(1.45, 0.92, 2.35), m_yellow, true, false)
	WorldBuilderUtils.add_box(fk, Vector3(0.0, 0.90, -1.45), Vector3(1.42, 0.80, 0.55), m_steel, false, false) # Counterweight
	WorldBuilderUtils.add_box(fk, Vector3(0.0, 2.15, -0.25), Vector3(1.38, 0.10, 1.65), m_steel, false, false) # ROPS canopy
	for fx in [-0.62, 0.62]:
		for fz in [-0.95, 0.45]:
			WorldBuilderUtils.add_box(fk, Vector3(fx, 1.62, fz), Vector3(0.08, 1.08, 0.08), m_steel, false, false)
			var wh := WorldBuilderUtils.add_cylinder(fk, Vector3(fx * 1.16, 0.36, fz * 1.1), 0.36, 0.36, 0.28, m_rubber, false, false, 10)
			wh.rotation.z = PI * 0.5
		# Twin vertical lift mast & steel forks projecting +Z
		WorldBuilderUtils.add_box(fk, Vector3(fx * 0.65, 1.68, 0.95), Vector3(0.12, 2.85, 0.14), m_steel, false, false)
		WorldBuilderUtils.add_box(fk, Vector3(fx * 0.55, 0.22, 1.75), Vector3(0.14, 0.06, 1.45), m_steel, false, false)
	# Spare wooden supply crate resting on forklift tines
	WorldBuilderUtils.add_box(fk, Vector3(0.0, 0.66, 1.75), Vector3(1.15, 0.82, 1.05), m_wood, false, false)

	# Supply Containers neatly staged East of Hangar (x = 324..340, z = -10..-4, completely clear of crane rails!)
	WorldBuilderUtils.add_box(self, Vector3(327.0, py + 1.35, -8.8), Vector3(6.2, 2.7, 2.5), m_orange, true, false)
	WorldBuilderUtils.add_box(self, Vector3(334.0, py + 1.35, -8.8), Vector3(6.2, 2.7, 2.5), m_teal, true, false)
	WorldBuilderUtils.add_box(self, Vector3(330.5, py + 4.05, -8.8), Vector3(6.2, 2.7, 2.5), m_blue, false, false)

	occluder_boxes.append(AABB(Vector3(268.0, py, -13.5), Vector3(46.0, 11.0, 18.0)))


var _crane_vcol_mat: StandardMaterial3D = null


func _get_crane_vcol_mat() -> StandardMaterial3D:
	if _crane_vcol_mat != null:
		return _crane_vcol_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.68
	m.metallic = 0.18
	m.metallic_specular = 0.30
	_crane_vcol_mat = m
	return m


# ==============================================================================
# 7. ANIMATED RAIL PORTAL GANTRY CRANE (Rails x in [264..344], z = 6.5 & 12.8!)
# ==============================================================================
func _build_rail_portal_gantry_crane() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_cy := WorldBuilderUtils.get_mat("crane_yellow")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_vcol := _get_crane_vcol_mat()

	var c_yellow := Color(0.84, 0.66, 0.14)
	var c_blue   := Color(0.16, 0.28, 0.42)
	var c_steel  := Color(0.32, 0.36, 0.40)
	var c_dark   := Color(0.14, 0.16, 0.18)
	var c_glass  := Color(0.10, 0.22, 0.30)

	# Twin Heavy Embedded Steel Gantry Rails along Zone B Apron waterfront (x in [264..344], z = 6.5 & 12.8 -> 6.3m gauge!)
	for rz: float in [6.5, 12.8]:
		WorldBuilderUtils.add_box(self, Vector3(304.0, py + 0.08, rz), Vector3(80.0, 0.16, 0.24), m_steel, false, false)
		# End buffer stops at x=264 & x=344
		WorldBuilderUtils.add_box(self, Vector3(264.0, py + 0.35, rz), Vector3(0.45, 0.65, 0.55), m_cy, false, false)
		WorldBuilderUtils.add_box(self, Vector3(344.0, py + 0.35, rz), Vector3(0.45, 0.65, 0.55), m_cy, false, false)

	# Moving Portal Gantry Carriage (1-DC vertex-colored ArrayMesh!)
	var carriage := Node3D.new()
	carriage.name = "RailPortalGantryCrane"
	carriage.position = Vector3(304.0, py, 9.65) # Centered between z=6.5 & z=12.8 (half-gauge = +-3.15m!)
	carriage.set_meta("no_batch", true)
	add_child(carriage)
	_gantry_carriage = carriage

	var st_car := SurfaceTool.new()
	st_car.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lz: float in [-3.15, 3.15]:
		Molniya12418Builder._st_box(st_car, Vector3(0.0, 0.52, lz), Vector3(7.6, 0.65, 0.85), c_blue)
		for wx: float in [-2.8, -1.6, 1.6, 2.8]:
			Molniya12418Builder._st_cyl(st_car, Vector3(wx, 0.26, lz), 0.28, 0.28, 0.32, c_dark, 8, Vector3(PI * 0.5, 0.0, 0.0))
		for lx: float in [-2.6, 2.6]:
			var rot_e := Vector3(-0.18 if lz > 0.0 else 0.18, 0.0, 0.16 if lx > 0.0 else -0.16)
			Molniya12418Builder._st_box(st_car, Vector3(lx * 0.84, 3.15, lz * 0.82), Vector3(0.76, 5.2, 0.76), c_blue, rot_e)
	Molniya12418Builder._st_box(st_car, Vector3(0.0, 5.75, 0.0), Vector3(6.2, 0.85, 6.2), c_blue)
	Molniya12418Builder._st_box(st_car, Vector3(0.0, 6.28, 0.0), Vector3(6.6, 0.20, 6.6), c_steel)
	Molniya12418Builder._st_cyl(st_car, Vector3(0.0, 7.80, 0.0), 1.38, 1.65, 3.1, c_yellow, 12)
	var car_mesh := st_car.commit()
	car_mesh.surface_set_material(0, m_vcol)
	var car_mi := MeshInstance3D.new()
	car_mi.name = "CarriageMesh"
	car_mi.mesh = car_mesh
	car_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carriage.add_child(car_mi)

	# Slewing Turret, Glazed Cab & 18m Lattice Jib Boom (1-DC vertex-colored ArrayMesh!)
	var turret := Node3D.new()
	turret.name = "GantryTurretPivot"
	turret.position = Vector3(0.0, 9.35, 0.0)
	turret.set_meta("no_batch", true)
	carriage.add_child(turret)
	_gantry_turret = turret

	var st_tur := SurfaceTool.new()
	st_tur.begin(Mesh.PRIMITIVE_TRIANGLES)
	Molniya12418Builder._st_box(st_tur, Vector3(0.0, 1.45, -0.4), Vector3(3.6, 2.7, 4.8), c_yellow)
	Molniya12418Builder._st_box(st_tur, Vector3(0.0, 1.25, -3.2), Vector3(3.5, 1.8, 1.15), c_blue)
	Molniya12418Builder._st_box(st_tur, Vector3(2.2, 1.45, 1.05), Vector3(1.3, 2.1, 2.1), c_yellow)
	Molniya12418Builder._st_box(st_tur, Vector3(2.2, 1.60, 2.12), Vector3(1.08, 1.30, 0.08), c_glass)
	Molniya12418Builder._st_box(st_tur, Vector3(2.87, 1.60, 1.10), Vector3(0.08, 1.30, 1.45), c_glass)
	for jx: float in [-0.58, 0.58]:
		Molniya12418Builder._st_box(st_tur, Vector3(jx, 7.1, 9.05), Vector3(0.26, 0.30, 18.2), c_yellow, Vector3(-0.58, 0.0, 0.0))
	for ji in range(7):
		var u := 0.12 + float(ji) * 0.135
		Molniya12418Builder._st_box(st_tur, Vector3(0.0, lerpf(2.2, 11.8, u), lerpf(1.8, 16.2, u)), Vector3(1.38, 0.20, 0.22), c_steel)
	Molniya12418Builder._st_box(st_tur, Vector3(0.0, 4.8, -1.3), Vector3(2.1, 4.2, 0.28), c_steel)
	Molniya12418Builder._st_box(st_tur, Vector3(0.0, 9.4, 7.6), Vector3(0.11, 0.11, 18.5), c_steel, Vector3(-0.29, 0.0, 0.0))
	var tur_mesh := st_tur.commit()
	tur_mesh.surface_set_material(0, m_vcol)
	var tur_mi := MeshInstance3D.new()
	tur_mi.name = "TurretMesh"
	tur_mi.mesh = tur_mesh
	tur_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turret.add_child(tur_mi)

	# Dynamic Hoist Cable & Heavy Hook Block (1 DC each, cast_shadow = OFF)
	var cab_cm := CylinderMesh.new()
	cab_cm.top_radius = 0.055
	cab_cm.bottom_radius = 0.055
	cab_cm.height = 1.0
	cab_cm.radial_segments = 6
	cab_cm.material = m_steel
	_gantry_cable = MeshInstance3D.new()
	_gantry_cable.name = "HoistCable"
	_gantry_cable.mesh = cab_cm
	_gantry_cable.position = Vector3(0.0, 9.0, 16.5)
	_gantry_cable.scale = Vector3(1.0, 6.2, 1.0)
	_gantry_cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gantry_cable.set_meta("no_batch", true)
	turret.add_child(_gantry_cable)

	var hook := Node3D.new()
	hook.name = "HoistHookBlock"
	hook.position = Vector3(0.0, 5.9, 16.5)
	hook.set_meta("no_batch", true)
	turret.add_child(hook)
	var st_hk := SurfaceTool.new()
	st_hk.begin(Mesh.PRIMITIVE_TRIANGLES)
	Molniya12418Builder._st_box(st_hk, Vector3(0.0, 0.0, 0.0), Vector3(0.95, 0.78, 0.52), c_yellow)
	Molniya12418Builder._st_box(st_hk, Vector3(0.0, -0.58, 0.0), Vector3(0.24, 0.45, 0.24), c_dark)
	var hk_mesh := st_hk.commit()
	hk_mesh.surface_set_material(0, m_vcol)
	var hk_mi := MeshInstance3D.new()
	hk_mi.mesh = hk_mesh
	hk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hook.add_child(hk_mi)
	_gantry_hook = hook


# ==============================================================================
# 8. FLOATING DRYDOCK [292..314, 20..96] + SCAFFOLDING + WATER PUMPS + ENGINEERS
# ==============================================================================
func _build_floating_drydock() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_wood := WorldBuilderUtils.get_mat("wood_deck")
	var m_cb := WorldBuilderUtils.get_mat("crane_blue")
	var m_blue := WorldBuilderUtils.get_mat("roof_blue")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")

	var dd := Node3D.new()
	dd.name = "FloatingDrydock"
	add_child(dd)

	# 8a. Heavy Steel Pontoon Floor (x in [292..314], z in [20..96], Y = -1.60..0.96m -> top Y = 0.96m clears ocean waves!)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, -0.32, 58.0), Vector3(22.0, 2.56, 76.0), m_dark, true, false, "DrydockPontoonFloor")
	# 2 Heavy Steel Wing-Walls (West x in [292.0..294.5], East x in [311.5..314.0], Y = 0.96..7.20m!)
	WorldBuilderUtils.add_box(dd, Vector3(293.25, 4.08, 58.0), Vector3(2.50, 6.24, 76.0), m_steel, true, true, "DrydockWingWallWest")
	WorldBuilderUtils.add_box(dd, Vector3(312.75, 4.08, 58.0), Vector3(2.50, 6.24, 76.0), m_steel, true, true, "DrydockWingWallEast")
	# Red anti-fouling lower drydock waterline stripe along outer flanks
	WorldBuilderUtils.add_box(dd, Vector3(291.92, 0.35, 58.0), Vector3(0.16, 1.30, 76.1), m_red, false, false)
	WorldBuilderUtils.add_box(dd, Vector3(314.08, 0.35, 58.0), Vector3(0.16, 1.30, 76.1), m_red, false, false)
	# North Head Cross-Walkway Deck (z in [20..24], top Y = 2.85m connecting seamlessly with bridge!)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, 1.905, 22.0), Vector3(17.0, 1.89, 4.0), m_dark, true, false, "DrydockHeadDeck")
	# Walkable Steel Ramp down from Head Deck (z=24, Y=2.85) onto Pontoon Floor (z=28.5, Y=0.96) on East side!
	WorldBuilderUtils.add_ramp(dd, Vector3(309.5, py, 24.0), Vector3(309.5, 0.98, 29.0), 2.4, m_steel, 0.25)

	# Upper Wing-Wall Safety Handrails + Wing-Wall Ballast Control Cabin + Drydock Signboard
	for wx: float in [292.15, 294.35, 311.65, 313.85]:
		WorldBuilderUtils.add_box(dd, Vector3(wx, 8.15, 58.0), Vector3(0.08, 0.08, 75.6), m_yellow, false, false)
		for sz in range(21, 96, 5):
			WorldBuilderUtils.add_box(dd, Vector3(wx, 7.68, float(sz)), Vector3(0.07, 0.96, 0.07), m_yellow, false, false)
	# Wing-Wall Ballast Control House atop West Wing-Wall (x=293.25, Y=7.2..9.7, z=28)
	WorldBuilderUtils.add_box(dd, Vector3(293.25, 8.45, 28.0), Vector3(2.20, 2.50, 5.20), m_white, false, false)
	WorldBuilderUtils.add_box(dd, Vector3(294.38, 8.65, 28.0), Vector3(0.08, 1.15, 3.80), m_glass, false, false)
	WorldBuilderUtils.add_box(dd, Vector3(293.25, 9.78, 28.0), Vector3(2.50, 0.20, 5.60), m_blue, false, false)
	# Drydock Designation Signboards on Outer Wing-Walls + Hardware Occluders for 76m Solid Steel Wing-Walls
	_add_text_signboard(dd, Vector3(291.85, 5.35, 58.0), Vector2(11.4, 1.45), "Ụ NỔI SỬA CHỮA TÀU CHIẾN · 01", -PI * 0.5, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.36), 84, 0.0068, false, 0.12, 125.0)
	_add_text_signboard(dd, Vector3(314.15, 5.35, 58.0), Vector2(11.4, 1.45), "Ụ NỔI SỬA CHỮA TÀU CHIẾN · 01",  PI * 0.5, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.36), 84, 0.0068, false, 0.12, 125.0)
	occluder_boxes.append(AABB(Vector3(292.2, 0.7, 20.4), Vector3(2.1, 6.2, 75.2)))
	occluder_boxes.append(AABB(Vector3(311.7, 0.7, 20.4), Vector3(2.1, 6.2, 75.2)))

	# 8b. Steel Access Bridge with Handrails linking Zone B Apron [z=14] <-> Floating Drydock [z=20] (x in [296..310])
	WorldBuilderUtils.add_box(dd, Vector3(303.0, py - 0.18, 17.0), Vector3(14.0, 0.36, 6.4), m_steel, true, false, "DrydockAccessBridge")
	WorldBuilderUtils.add_box(dd, Vector3(303.0, py + 0.03, 17.0), Vector3(13.2, 0.06, 6.2), m_dark, false, false)
	for bx: float in [296.15, 309.85]:
		WorldBuilderUtils.add_box(dd, Vector3(bx, py + 1.05, 17.0), Vector3(0.10, 0.10, 6.2), m_yellow, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(bx, py + 0.56, 17.0), Vector3(0.08, 0.08, 6.2), m_yellow, false, false)
		for bz in [14.3, 16.1, 17.9, 19.7]:
			WorldBuilderUtils.add_box(dd, Vector3(bx, py + 0.55, bz), Vector3(0.09, 1.10, 0.09), m_yellow, false, false)

	# 8c. Timber-Steel Keel Blocks (22 heavy blocks Y=0.96..1.32m supporting Molniya 375 keel at Y=1.32m!)
	for ki in range(22):
		var kz := 32.0 + float(ki) * 2.45
		WorldBuilderUtils.add_box(dd, Vector3(303.0, 1.07, kz), Vector3(2.8, 0.22, 0.72), m_steel, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(303.0, 1.25, kz), Vector3(2.4, 0.14, 0.62), m_wood, false, false)
		# Side bilge cribbing blocks every 3rd station
		if ki % 3 == 1:
			for sx: float in [-3.1, 3.1]:
				WorldBuilderUtils.add_box(dd, Vector3(303.0 + sx, 1.21, kz), Vector3(1.1, 0.50, 0.68), m_wood, false, false)

	# 8d. 2-Tier Hull Inspection Scaffolding flanking BOTH sides of Molniya 375 (x=296.4 & x=309.6, z in [38..76])
	for sc_x: float in [296.4, 309.6]:
		# Lower walkway (Y=2.35m) & Upper walkway (Y=4.35m)
		WorldBuilderUtils.add_box(dd, Vector3(sc_x, 2.35, 57.0), Vector3(1.35, 0.12, 38.0), m_wood, true, false)
		WorldBuilderUtils.add_box(dd, Vector3(sc_x, 4.35, 57.0), Vector3(1.35, 0.12, 38.0), m_wood, false, false)
		# Safety outer guardrails on both tiers
		var outer_off := -0.64 if sc_x < 303.0 else 0.64
		WorldBuilderUtils.add_box(dd, Vector3(sc_x + outer_off, 3.25, 57.0), Vector3(0.06, 0.06, 38.0), m_yellow, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(sc_x + outer_off, 5.25, 57.0), Vector3(0.06, 0.06, 38.0), m_yellow, false, false)
		# Vertical tubular scaffolding posts & cross-bars every 3.8m
		for si in range(11):
			var sz := 38.0 + float(si) * 3.8
			WorldBuilderUtils.add_box(dd, Vector3(sc_x - 0.62, 3.15, sz), Vector3(0.08, 4.38, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(sc_x + 0.62, 3.15, sz), Vector3(0.08, 4.38, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(sc_x, 2.25, sz), Vector3(1.32, 0.08, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(sc_x, 4.25, sz), Vector3(1.32, 0.08, 0.08), m_steel, false, false)

	# 8e. 2 Animated Mini Wing-Wall Jib Cranes (1-DC shared vertex-colored ArrayMesh!)
	var st_mc := SurfaceTool.new()
	st_mc.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_mc_y := Color(0.84, 0.66, 0.14)
	var c_mc_s := Color(0.30, 0.34, 0.38)
	Molniya12418Builder._st_box(st_mc, Vector3(0.0, 0.65, 0.0), Vector3(1.15, 1.25, 1.55), c_mc_y)
	Molniya12418Builder._st_box(st_mc, Vector3(0.0, 2.45, -4.2), Vector3(0.32, 0.34, 9.2), c_mc_y, Vector3(0.34, 0.0, 0.0))
	Molniya12418Builder._st_box(st_mc, Vector3(0.0, 1.90, -8.4), Vector3(0.06, 4.2, 0.06), c_mc_s)
	Molniya12418Builder._st_box(st_mc, Vector3(0.0, -0.25, -8.4), Vector3(0.45, 0.42, 0.35), c_mc_y)
	var mini_mesh := st_mc.commit()
	mini_mesh.surface_set_material(0, _get_crane_vcol_mat())

	var mini_specs: Array[Array] = [
		[Vector3(293.25, 7.20, 44.0), -PI * 0.5],
		[Vector3(312.75, 7.20, 72.0),  PI * 0.5],
	]
	for ms_i in range(mini_specs.size()):
		var mp: Vector3 = mini_specs[ms_i][0]
		var myaw: float = float(mini_specs[ms_i][1])
		# Fixed pedestal base
		WorldBuilderUtils.add_cylinder(dd, mp + Vector3(0.0, 0.75, 0.0), 0.55, 0.68, 1.50, m_cb, false, false, 10)
		# Animated slewing boom pivot (1 DC!)
		var mc := Node3D.new()
		mc.name = "DrydockMiniCrane_%d" % (ms_i + 1)
		mc.position = mp + Vector3(0.0, 1.55, 0.0)
		mc.rotation.y = myaw
		mc.set_meta("no_batch", true)
		dd.add_child(mc)
		var mc_mi := MeshInstance3D.new()
		mc_mi.mesh = mini_mesh
		mc_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mc.add_child(mc_mi)
		_mini_cranes.append(mc)

	# 8f. 4 Pulsing Amber Safety Warning Beacons on Drydock Wing-Wall Corners (Emission only, 0 Dynamic Lights!)
	_amber_beacon_mat = StandardMaterial3D.new()
	_amber_beacon_mat.albedo_color = Color(0.98, 0.62, 0.10)
	_amber_beacon_mat.roughness = 0.25
	_amber_beacon_mat.emission_enabled = true
	_amber_beacon_mat.emission = Color(1.0, 0.62, 0.08)
	_amber_beacon_mat.emission_energy_multiplier = 2.2
	for bx: float in [293.25, 312.75]:
		for bz: float in [21.0, 95.0]:
			WorldBuilderUtils.add_cylinder(dd, Vector3(bx, 7.55, bz), 0.08, 0.08, 0.70, m_steel, false, false, 6)
			WorldBuilderUtils.add_cylinder(dd, Vector3(bx, 8.02, bz), 0.18, 0.18, 0.28, _amber_beacon_mat, false, false, 8)

	# 8g. 2 Ballast Water Discharge Pipes + Continuous Parabolic Water Streams + Splash Spray (0 Fake Sparks!)
	_setup_drydock_water_pumps(dd)

	# 8h. 3 Static Naval Engineers in Coveralls & Yellow Hardhats inspecting Molniya 375 hull!
	_add_static_engineer(dd, Vector3(296.45, 2.41, 49.0),  PI * 0.5)   # West lower scaffold facing ship hull
	_add_static_engineer(dd, Vector3(309.55, 4.41, 61.5), -PI * 0.5)   # East upper scaffold inspecting Kh-35 mount
	_add_static_engineer(dd, Vector3(307.60, 0.96, 79.5), -0.65)       # Pontoon floor inspecting bow/keel blocks


func _setup_drydock_water_pumps(parent: Node3D) -> void:
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	# Shared translucent frothy seafoam stream material (both parabolic jets batch into 1 DC!)
	var jet_mat := StandardMaterial3D.new()
	jet_mat.albedo_color = Color(0.84, 0.94, 0.97, 0.74)
	jet_mat.roughness = 0.24
	jet_mat.metallic_specular = 0.35
	jet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	jet_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.86, 0.95, 0.98, 0.56)
	water_mat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	water_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	water_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var drop_quad := QuadMesh.new()
	drop_quad.size = Vector2(0.32, 0.32)
	drop_quad.material = water_mat

	var pump_specs: Array[Array] = [
		["DrydockWaterPumpWest", Vector3(291.75, 2.85, 40.0), -1.0],
		["DrydockWaterPumpEast", Vector3(314.25, 2.85, 76.0),  1.0],
	]
	for ps in pump_specs:
		var pname: String = ps[0]
		var ppos: Vector3 = ps[1]
		var sx: float = float(ps[2])
		# Steel discharge pipe flange sticking out from wing-wall
		var pipe := WorldBuilderUtils.add_cylinder(parent, ppos - Vector3(sx * 0.30, 0.0, 0.0), 0.18, 0.18, 0.95, m_steel, false, false, 8)
		pipe.rotation.z = PI * 0.5

		# Continuous 6-segment parabolic frothy water-jet stream curving smoothly into the sea!
		var nozzle := ppos + Vector3(sx * 0.14, 0.0, 0.0)
		var prev_pt := nozzle
		var seg_count := 6
		for si in range(1, seg_count + 1):
			var u := float(si) / float(seg_count)
			var next_pt := nozzle + Vector3(sx * (u * 2.35), 0.14 * u - 3.05 * u * u, 0.0)
			var d := next_pt - prev_pt
			var slen := d.length()
			var r0 := lerpf(0.11, 0.22, float(si - 1) / float(seg_count))
			var r1 := lerpf(0.11, 0.22, u)
			var seg_mi := WorldBuilderUtils.add_cylinder(parent, (prev_pt + next_pt) * 0.5, r1, r0, slen + 0.06, jet_mat, false, false, 8)
			var y_ax := d / maxf(slen, 0.001)
			var x_ax := Vector3.FORWARD.cross(y_ax).normalized()
			var z_ax := x_ax.cross(y_ax).normalized()
			seg_mi.basis = Basis(x_ax, y_ax, z_ax)
			prev_pt = next_pt

		# Fine seafoam splash mist right where the pressurized water stream impacts the ocean surface!
		var gp := GPUParticles3D.new()
		gp.name = pname
		gp.position = Vector3(nozzle.x + sx * 2.30, 0.14, nozzle.z)
		gp.amount = 24
		gp.lifetime = 0.72
		gp.emitting = true
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gp.visibility_range_end = 155.0
		gp.visibility_aabb = AABB(Vector3(-2.5, -1.0, -2.5), Vector3(5.0, 3.5, 5.0))

		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.36
		pm.direction = Vector3(sx * 0.35, 1.0, 0.0).normalized()
		pm.spread = 52.0
		pm.initial_velocity_min = 1.2
		pm.initial_velocity_max = 2.4
		pm.gravity = Vector3(0.0, -6.5, 0.0)
		pm.scale_min = 0.70
		pm.scale_max = 1.45
		gp.process_material = pm
		gp.draw_pass_1 = drop_quad
		parent.add_child(gp)
		_drydock_water_pumps.append(gp)


func _add_static_engineer(parent: Node3D, pos: Vector3, yaw: float) -> void:
	# Lightweight static dockyard technician (coveralls + safety vest + yellow hardhat + clipboard -> batches at 0 DC!)
	var m_cov := WorldBuilderUtils.get_mat("roof_blue")
	var m_vest := WorldBuilderUtils.get_mat("container_orange")
	var m_hat := WorldBuilderUtils.get_mat("yellow_paint")
	var m_boot := WorldBuilderUtils.get_mat("rubber_black")
	var m_skin := WorldBuilderUtils.get_mat("stucco_peach")
	var m_board := WorldBuilderUtils.get_mat("white_paint")

	var eng := Node3D.new()
	eng.position = pos
	eng.rotation.y = yaw
	parent.add_child(eng)
	# Legs & work boots
	WorldBuilderUtils.add_box(eng, Vector3(-0.11, 0.42, 0.0), Vector3(0.16, 0.84, 0.18), m_cov, false, false)
	WorldBuilderUtils.add_box(eng, Vector3( 0.11, 0.42, 0.0), Vector3(0.16, 0.84, 0.18), m_cov, false, false)
	WorldBuilderUtils.add_box(eng, Vector3(-0.11, 0.08, 0.04), Vector3(0.17, 0.16, 0.26), m_boot, false, false)
	WorldBuilderUtils.add_box(eng, Vector3( 0.11, 0.08, 0.04), Vector3(0.17, 0.16, 0.26), m_boot, false, false)
	# Torso with orange hi-vis vest + arms holding inspection clipboard
	WorldBuilderUtils.add_box(eng, Vector3(0.0, 1.12, 0.0), Vector3(0.42, 0.56, 0.24), m_vest, false, false)
	WorldBuilderUtils.add_box(eng, Vector3(-0.26, 1.08, 0.10), Vector3(0.12, 0.42, 0.14), m_cov, false, false)
	WorldBuilderUtils.add_box(eng, Vector3( 0.26, 1.08, 0.12), Vector3(0.12, 0.42, 0.14), m_cov, false, false)
	WorldBuilderUtils.add_box(eng, Vector3( 0.06, 1.12, 0.30), Vector3(0.28, 0.34, 0.04), m_board, false, false)
	# Head + yellow safety hardhat
	WorldBuilderUtils.add_box(eng, Vector3(0.0, 1.54, 0.0), Vector3(0.22, 0.24, 0.22), m_skin, false, false)
	WorldBuilderUtils.add_cylinder(eng, Vector3(0.0, 1.67, 0.0), 0.15, 0.13, 0.14, m_hat, false, false, 8)
	WorldBuilderUtils.add_cylinder(eng, Vector3(0.0, 1.61, 0.03), 0.18, 0.18, 0.04, m_hat, false, false, 8)


# ==============================================================================
# 9. EXPANDED SE BREAKWATER [346..362, -14..118] + SOUTH SPUR [322..362, 110..124]
# ==============================================================================
func _build_se_breakwater_and_tetrapods() -> void:
	var m_rock := WorldBuilderUtils.get_mat("rock_breakwater")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Longitudinal Breakwater Arm: x in [346..362], z in [-14..118] (16m wide x 132m long)
	WorldBuilderUtils.add_box(self, Vector3(354.0, -0.4, 52.0), Vector3(16.0, 7.2, 132.0), m_rock, true, false, "SEBreakwaterCore")
	WorldBuilderUtils.add_box(self, Vector3(354.0, 3.35, 52.0), Vector3(10.0, 0.35, 130.0), m_conc, true, false, "SEBreakwaterCap")

	# South Harbor Entrance Spur: x in [322..362], z in [110..124] (40m wide x 14m deep)
	WorldBuilderUtils.add_box(self, Vector3(342.0, -0.4, 117.0), Vector3(40.0, 7.2, 14.0), m_rock, true, false, "SEBreakwaterSpurCore")
	WorldBuilderUtils.add_box(self, Vector3(342.0, 3.35, 117.0), Vector3(38.0, 0.35, 9.5), m_conc, true, false, "SEBreakwaterSpurCap")

	# Harbor Entrance Green Beacon Tower at (324.0, 3.53..9.65, 117.0)
	WorldBuilderUtils.add_cylinder(self, Vector3(324.0, 6.16, 117.0), 0.75, 1.02, 5.26, m_white, true, false, 10)
	WorldBuilderUtils.add_cylinder(self, Vector3(324.0, 9.22, 117.0), 0.56, 0.56, 0.86, WorldBuilderUtils.get_mat("beacon_green"), false, false, 10)

	# MultiMeshInstance3D Tetrapod armor shielding seaward East face (x=363) & South face (z=125)
	var tetra := WorldBuilderUtils.build_tetrapod_mesh(1.15)
	var xforms: Array[Transform3D] = []
	for iz in range(-12, 123, 4):
		var zf := float(iz)
		var b := Basis.from_euler(Vector3(sin(zf) * 0.3, zf * 0.7, cos(zf) * 0.3))
		xforms.append(Transform3D(b, Vector3(362.8, 1.15, zf)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.2), Vector3(364.4, 0.25, zf + 1.6)))
	for ix in range(322, 365, 4):
		var xf := float(ix)
		var b := Basis.from_euler(Vector3(cos(xf) * 0.3, xf * 0.8, sin(xf) * 0.3))
		xforms.append(Transform3D(b, Vector3(xf, 1.10, 124.8)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.4), Vector3(xf + 1.5, 0.25, 126.2)))
	WorldBuilderUtils.create_multimesh(self, "SEBreakwaterTetrapods", tetra, xforms, false, 520.0)


# ==============================================================================
# 3 MOLNIYA 1241.8 DISPLAY CORVETTES (375 DRYDOCK, 377 PIER 2, 378 PIER 3)
# ==============================================================================
func _spawn_molniya_squadron() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	_molniya_radars.clear()

	# 1. Molniya 375 — Cradled on Keel Blocks inside Floating Drydock (303.0, 2.12, 58.0 -> keel at Y=1.32m, yaw=PI)
	Molniya12418Builder.spawn_corvette(self, "375", Vector3(303.0, 2.12, 58.0), PI, true)

	# 2. Molniya 377 — Moored rigidly at Finger Pier 2 East (166.5, 0.0, 52.0, yaw=PI) + 4 ropes + walkable gangway!
	var res377 := Molniya12418Builder.spawn_corvette(self, "377", Vector3(166.5, 0.0, 52.0), PI, false)
	if res377.get("radar") is Node3D:
		_molniya_radars.append(res377["radar"] as Node3D)
	Molniya12418Builder.add_berth_mooring_and_gangway(self, Vector3(166.5, 0.0, 52.0), 158.0, py, "HQ377")

	# 3. Molniya 378 — Moored rigidly at Finger Pier 3 West (201.5, 0.0, 52.0, yaw=PI) + 4 ropes + walkable gangway!
	var res378 := Molniya12418Builder.spawn_corvette(self, "378", Vector3(201.5, 0.0, 52.0), PI, false)
	if res378.get("radar") is Node3D:
		_molniya_radars.append(res378["radar"] as Node3D)
	Molniya12418Builder.add_berth_mooring_and_gangway(self, Vector3(201.5, 0.0, 52.0), 210.0, py, "HQ378")


# ==============================================================================
# V4.0 WAVE 3 — STATIC KILO 636 DISPLAY #2 (HQ-183 TP. HỒ CHÍ MINH AT PIER 2 WEST)
# ==============================================================================
func _spawn_static_kilo_hq183() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var bol_y := py + 0.42
	var ship_pos := Vector3(133.5, 0.0, 58.0)

	# Shared cached Kilo636Builder exterior (hull "183", yaw=PI bow facing South +Z, fixed Y=0.0, 0 interiors, 0 AI!)
	Kilo636Builder.spawn_kilo636(self, "183", ship_pos, PI, true)

	# 4 taut mooring lines tied to Finger Pier 2 West bollards (x=142.9) + walkable boarding gangway (x=142.0 -> deck)!
	# Order matches Kilo636Builder.CLEAT_STATIONS: [Bow (z=-27->w85), FwdSpring (z=-16->w74), AftSpring (z=+8->w50), Stern (z=+27->w31)]
	var fp2_west_bollards: Array[Vector3] = [
		Vector3(142.9, bol_y, 88.5), # Bow line
		Vector3(142.9, bol_y, 67.5), # Forward spring
		Vector3(142.9, bol_y, 47.5), # Aft spring
		Vector3(142.9, bol_y, 26.0), # Stern line
	]
	Kilo636Builder.build_berth_mooring_and_gangway(
		self,
		"Mooring_Kilo183",
		ship_pos,
		PI,
		-1.0,  # Port (-X local) faces Finger Pier 2 West (+X world) when yaw = PI
		fp2_west_bollards,
		Vector3(142.0, py, 52.0),
		6.0,   # Maps to world z = 58.0 - 6.0 = 52.0 cleanly through the Kilo aft boarding railing gate!
		false  # Batched into IslandMergedMajorBatches for 0 extra Draw Calls!
	)
