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
##   8. Floating Drydock [292..314, 20..96] cradling Molniya 375 (303, 2.12, 58) on keel blocks & bilge shores,
##      extended bow/stern 2-tier scaffolding, 2 rotating mini wing-wall cranes, 2 ballast water pumps,
##      3 live arc-welding spark spots + 1 high-pressure hull wash mist, amber beacons, East Fabrication &
##      Spare Parts staging yards, and 6 articulated 17-bone HumanoidRigHelper engineers & mechanics!
##   9. Expanded SE Breakwater [346..362, 14..118] + South Spur [322..362, 110..124] + Tetrapods + Green Beacon (324, 117).
##  10. Flagship Approach Trestle [354..402, -10..4] (48m x 14m, smooth ramp 2.85->2.95m + pile-supported flat deck)
##      & Relocated Outer Deepwater Frigate Pier [402..420, -10..150] (160m x 18m, Y = 2.95m, seabed -5.5m) for Flagship
##      HQ-179 Dinh Tien Hoang berth at (433.0, 0.0, 65.0), yaw = PI, with 6 double-bitt bollards (Z=15..115, 20m gangway
##      gap [55..75]), marine fenders at X=420.38, shore fuel/440V power manifolds, night-synced poles & South green beacon.

const CREW_LOD_DIST_SQ: float = 95.0 * 95.0
const CREW_INSPECT_DIST_SQ: float = 6.0 * 6.0
const CREW_PHOTO_DIST_SQ: float = 18.0 * 18.0
const CREW_PHOTO_MIN_DOT: float = 0.30

var occluder_boxes: Array[AABB] = []

var _anim_t: float = 0.0
var _crew_anim_accum: float = 0.0
var _gantry_carriage: Node3D = null
var _gantry_turret: Node3D = null
var _gantry_cable: MeshInstance3D = null
var _gantry_hook: Node3D = null
var _mini_cranes: Array[Node3D] = []
var _molniya_radars: Array[Node3D] = []
var _pier_lamp_bulb_mat: StandardMaterial3D = null
var _amber_beacon_mat: StandardMaterial3D = null
var _drydock_water_pumps: Array[GPUParticles3D] = []
var _welding_spark_emitters: Array[GPUParticles3D] = []
var _welding_flash_meshes: Array[MeshInstance3D] = []
var _weld_spot_active: PackedByteArray = PackedByteArray()
var _hull_wash_emitter: GPUParticles3D = null
var _dockyard_crew: Array[Dictionary] = []
var _sign_bg_mats: Dictionary = {}
var _game_state: Node = null
var _player_ref: Node3D = null
var _player_poll_t: float = 0.0
var _is_wet_weather: bool = false
var _is_storm_weather: bool = false

static var _cached_hardhat_yellow: ArrayMesh = null
static var _cached_hardhat_white: ArrayMesh = null
var _last_pier_lamp_e: float = -1.0


static func clear_caches() -> void:
	_cached_hardhat_yellow = null
	_cached_hardhat_white = null


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_build_zone_a_piers_and_gates()
	_build_zone_b_apron_and_hangar()
	_build_rail_portal_gantry_crane()
	_build_floating_drydock()
	_build_shipyard_fabrication_and_spare_yards()
	_setup_live_overhaul_effects()
	_spawn_dockyard_crew()
	_build_se_breakwater_and_tetrapods()
	_build_outer_frigate_pier()
	_spawn_molniya_squadron()
	_spawn_static_kilo_hq183()

	# Batch all static piers, gates, hangar, drydock hull, scaffolding, staging yards, mooring ropes & gangways
	# with detail_vis_end = 0.0 so main_world.gd merges ALL of NavalDockyard into IslandMergedMajorBatches (0 extra DC)!
	# Animated crane pivots, particles, arc-flashes & HumanoidRigHelper crew carry no_batch = true!
	WorldBuilderUtils.batch_static_meshes(self, 0.0, true)
	_sync_night_and_working_hours(0.016)


func _exit_tree() -> void:
	for gp: GPUParticles3D in _drydock_water_pumps:
		if gp != null and is_instance_valid(gp):
			gp.emitting = false
	for sp: GPUParticles3D in _welding_spark_emitters:
		if sp != null and is_instance_valid(sp):
			sp.emitting = false
	if _hull_wash_emitter != null and is_instance_valid(_hull_wash_emitter):
		_hull_wash_emitter.emitting = false
	_drydock_water_pumps.clear()
	_welding_spark_emitters.clear()
	_welding_flash_meshes.clear()
	_weld_spot_active.clear()
	_hull_wash_emitter = null
	_dockyard_crew.clear()
	_mini_cranes.clear()
	_molniya_radars.clear()
	_sign_bg_mats.clear()
	_gantry_carriage = null
	_gantry_turret = null
	_gantry_cable = null
	_gantry_hook = null
	_pier_lamp_bulb_mat = null
	_amber_beacon_mat = null
	_crane_vcol_mat = null
	_game_state = null
	_player_ref = null


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_sync_night_and_working_hours(dt)
	_update_dockyard_crew(dt)
	_update_welding_flashes()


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
		var target_lamp := lerpf(0.10, 4.0, glow)
		if absf(target_lamp - _last_pier_lamp_e) > 0.008:
			_last_pier_lamp_e = target_lamp
			_pier_lamp_bulb_mat.emission_energy_multiplier = target_lamp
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
	# Support posts stop cleanly at board_bottom + 0.02 (2cm into gold bottom rail, 7cm below lettering -> 0mm poke-through!)
	# Finger Pier 2 West (HQ-183 Kilo 636 #2 Wave 3 berth; frame bottom = py + 2.28 -> post top = py + 2.30)
	WorldBuilderUtils.add_cylinder(self, Vector3(144.2, py + 1.15, 24.0), 0.09, 0.09, 2.30, m_steel, false, false, 8)
	_add_text_signboard(self, Vector3(144.2, py + 2.85, 24.0), Vector2(4.6, 0.96), "BẾN TÀU NGẦM KILO · HQ-183", PI * 0.5, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.46), 72, 0.0046, true, 0.12, 125.0)
	# Finger Pier 3 East (CSB 8002 DN-2000 Wave 4 berth at x=236.5, z=58.0; frame bottom = py + 2.22 -> post top = py + 2.24)
	WorldBuilderUtils.add_cylinder(self, Vector3(223.8, py + 1.12, 58.0), 0.09, 0.09, 2.24, m_steel, false, false, 8)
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
	# Grounded barrier motor housing cabinet + steel hinge pivot shaft supporting raised open barrier arm (0 floating!)
	WorldBuilderUtils.add_box(sg, Vector3(-6.38, 0.08, 0.0), Vector3(0.46, 0.16, 0.46), m_dark, false, false)
	WorldBuilderUtils.add_box(sg, Vector3(-6.38, 0.62, 0.0), Vector3(0.38, 0.92, 0.38), m_yellow, true, false)
	WorldBuilderUtils.add_box(sg, Vector3(-6.38, 1.12, 0.0), Vector3(0.42, 0.08, 0.42), m_red, false, false)
	var bar_hinge := WorldBuilderUtils.add_cylinder(sg, Vector3(-6.38, 0.96, 0.22), 0.08, 0.08, 0.16, m_steel, false, false, 8)
	bar_hinge.rotation.x = PI * 0.5
	var bar_arm := WorldBuilderUtils.add_box(sg, Vector3(-6.02, 2.93, 0.24), Vector3(0.12, 4.0, 0.12), m_red, false, false)
	bar_arm.rotation.z = -0.18 # Pivot seated at (-6.38, 0.96, 0.24), tip at Y=4.90m (0.37m below arch, road 100% clear!)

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

	# Tier B Unified Marine Pier Lamps (6.5m steel mast + concrete plinth + dark fixture hood -> folds into IslandMergedMajorBatches = +0 DC!)
	var add_marine_pier_lamp := func(lx: float, lz: float) -> void:
		WorldBuilderUtils.add_box(self, Vector3(lx, py + 0.15, lz), Vector3(0.42, 0.30, 0.42), m_dark, false, false)
		WorldBuilderUtils.add_cylinder(self, Vector3(lx, py + 3.22, lz), 0.08, 0.14, 6.20, m_steel, false, false, 8)
		WorldBuilderUtils.add_box(self, Vector3(lx, py + 6.46, lz), Vector3(0.96, 0.14, 0.52), m_dark, false, false)
		bulb_xforms.append(Transform3D(Basis.IDENTITY, Vector3(lx, py + 6.32, lz)))

	# Main Pier 1 & Extended Naval Spine North curb (7 lamps migrated from IslandStreetLife + 4 Spine lamps = 100% uniform marine lamps!)
	for lx: float in [34.0, 64.0, 94.0, 120.0, 139.0, 153.0, 167.0, 181.0, 195.0, 223.0, 237.0]:
		add_marine_pier_lamp.call(lx, -9.2)

	# Finger Pier 2 (x=142..158, z=6..100) — exact bollard Z matching HQ-377 mooring lines (26, 47.5, 56.5, 78)!
	var fp2_zs: Array[float] = [16.0, 26.0, 36.5, 47.5, 56.5, 67.5, 78.0, 88.5, 97.0]
	for fz in fp2_zs:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(142.9, py + 0.36, fz)))
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(157.1, py + 0.36, fz)))
	for fz in range(14, 98, 9):
		WorldBuilderUtils.add_box(self, Vector3(141.74, 1.5, float(fz)), Vector3(0.55, 1.8, 1.1), m_rubber, false, false)
		WorldBuilderUtils.add_box(self, Vector3(158.26, 1.5, float(fz)), Vector3(0.55, 1.8, 1.1), m_rubber, false, false)
	for fz in [22.0, 48.0, 74.0, 94.0]:
		add_marine_pier_lamp.call(150.0, fz)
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
		add_marine_pier_lamp.call(218.0, fz)
	for fz in [32.0, 64.0, 90.0]:
		WorldBuilderUtils.add_box(self, Vector3(218.0, py + 0.72, fz), Vector3(1.10, 1.44, 0.76), m_dark, false, false)

	# Zone B Apron South bollards, fenders & perimeter work lights (clear of bollards, Hangar & containers!)
	for ix in [258, 270, 282, 292, 316, 328, 340]:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.36, 13.1)))
		WorldBuilderUtils.add_box(self, Vector3(float(ix), 1.5, 14.26), Vector3(1.1, 1.8, 0.55), m_rubber, false, false)
	for lx in [260.0, 320.0, 344.0]:
		add_marine_pier_lamp.call(lx, -13.1)

	var bol_mesh := CylinderMesh.new()
	bol_mesh.top_radius = 0.25
	bol_mesh.bottom_radius = 0.29
	bol_mesh.height = 0.72
	bol_mesh.radial_segments = 10
	bol_mesh.material = m_yellow
	WorldBuilderUtils.create_multimesh(self, "NavalPierBollardsMM", bol_mesh, bol_xforms, false, 380.0)

	# Night-synced Tier B Pier Floodlight Bulbs — Bright White Marine LED 4500K (1 MultiMesh = 1 DC, 0 Dynamic Lights!)
	_pier_lamp_bulb_mat = StandardMaterial3D.new()
	_pier_lamp_bulb_mat.albedo_color = Color(0.96, 0.98, 1.0)
	_pier_lamp_bulb_mat.roughness = 0.24
	_pier_lamp_bulb_mat.emission_enabled = true
	_pier_lamp_bulb_mat.emission = Color(0.95, 0.97, 1.0) # Crisp 4500K marine floodlight LED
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
	# Yellow safety perimeter curbs (leaving West spine [z=-10..6], South drydock bridge [x=296..310] & SE Breakwater ramp [x=346..354] open!)
	WorldBuilderUtils.add_box(self, Vector3(302.0, py + 0.07, -13.78), Vector3(103.6, 0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(273.0, py + 0.07,  13.78), Vector3(45.6,  0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(328.1, py + 0.07,  13.78), Vector3(35.8,  0.14, 0.42), m_yellow, false, false)
	# Short East shoulder curb closing z in [-14..-10] cleanly into the Outer Frigate Pier North walkway edge
	WorldBuilderUtils.add_box(self, Vector3(353.78, py + 0.07, -11.8), Vector3(0.42, 0.14, 4.0), m_yellow, false, false)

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

	# Crisp Hangar Exterior Signage facing South directly over Floating Drydock (flush on Z=9.05 wall, below 10.60m eave!)
	WorldBuilderUtils.add_framed_sign(hangar, Vector3(0.0, 9.48, 9.06), Vector2(10.6, 1.85), "signs/sign_naval_workshop.png", 0.0, m_gold)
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

	# 8c. Timber-Steel Keel Blocks & Angled Bilge Shores supporting HQ-375 hull bottom (Y=0.96..1.32m!)
	for ki in range(22):
		var kz := 32.0 + float(ki) * 2.45
		WorldBuilderUtils.add_box(dd, Vector3(303.0, 1.07, kz), Vector3(2.8, 0.22, 0.72), m_steel, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(303.0, 1.25, kz), Vector3(2.4, 0.14, 0.62), m_wood, false, false)
		# Side bilge cribbing blocks every 3rd station
		if ki % 3 == 1:
			for sx: float in [-3.1, 3.1]:
				WorldBuilderUtils.add_box(dd, Vector3(303.0 + sx, 1.21, kz), Vector3(1.1, 0.50, 0.68), m_wood, false, false)
	# Heavy reinforced end keel cribs (stern z=30.6 & bow z=82.2) + 7 pairs of angled timber/steel bilge shores!
	for end_z: float in [30.6, 82.2]:
		WorldBuilderUtils.add_box(dd, Vector3(303.0, 1.12, end_z), Vector3(2.4, 0.32, 0.92), m_steel, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(303.0, 1.31, end_z), Vector3(2.0, 0.14, 0.80), m_wood, false, false)
	for shore_z: float in [35.0, 42.5, 50.0, 57.5, 65.0, 72.5, 79.0]:
		var bilge_x := 3.25 if shore_z < 76.0 else 2.25
		var foot_x := 4.85 if shore_z < 76.0 else 3.85
		for sx: float in [-1.0, 1.0]:
			# Steel sole plate on drydock floor + diagonal timber/steel shore strut bracing the lower hull bilge
			WorldBuilderUtils.add_box(dd, Vector3(303.0 + sx * foot_x, 1.02, shore_z), Vector3(0.55, 0.12, 0.55), m_steel, false, false)
			var shore := WorldBuilderUtils.add_box(dd, Vector3(303.0 + sx * ((foot_x + bilge_x) * 0.5), 1.54, shore_z), Vector3(0.24, 1.88, 0.24), m_wood, false, false)
			shore.rotation.z = sx * 0.68
			# Steel locking clamp collar on shore
			var clamp_b := WorldBuilderUtils.add_box(dd, Vector3(303.0 + sx * (bilge_x + 0.32), 1.98, shore_z), Vector3(0.32, 0.22, 0.34), m_steel, false, false)
			clamp_b.rotation.z = sx * 0.68

	# 8d. Extended 2-Tier Hull Maintenance Scaffolding wrapping Midship, Stern (z in [30..37]) & Bow (z in [77..85]) of HQ-375!
	# Midship + Stern continuous flanking scaffold towers (z in [30.0..76.0], x = 296.4 & x = 309.6)
	for sc_x: float in [296.4, 309.6]:
		# Lower walkway (Y=2.35m) & Upper walkway (Y=4.35m) spanning z = 30.0..76.0 (length 46.0m, center 53.0)
		WorldBuilderUtils.add_box(dd, Vector3(sc_x, 2.35, 53.0), Vector3(1.35, 0.12, 46.0), m_wood, true, false)
		WorldBuilderUtils.add_box(dd, Vector3(sc_x, 4.35, 53.0), Vector3(1.35, 0.12, 46.0), m_wood, false, false)
		# Safety outer guardrails on both tiers
		var outer_off := -0.64 if sc_x < 303.0 else 0.64
		WorldBuilderUtils.add_box(dd, Vector3(sc_x + outer_off, 3.25, 53.0), Vector3(0.06, 0.06, 46.0), m_yellow, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(sc_x + outer_off, 5.25, 53.0), Vector3(0.06, 0.06, 46.0), m_yellow, false, false)
		# Vertical tubular scaffolding posts & cross-bars every 3.83m from z=30.0..76.0
		for si in range(13):
			var sz := 30.0 + float(si) * (46.0 / 12.0)
			WorldBuilderUtils.add_box(dd, Vector3(sc_x - 0.62, 3.15, sz), Vector3(0.08, 4.38, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(sc_x + 0.62, 3.15, sz), Vector3(0.08, 4.38, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(sc_x, 2.25, sz), Vector3(1.32, 0.08, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(sc_x, 4.25, sz), Vector3(1.32, 0.08, 0.08), m_steel, false, false)
	# Stern Transom Upper Inspection Catwalk (z = 28.80, Y = 4.35 -> 17.5cm clear of HQ-375 transom z = 29.55, zero clipping!)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, 4.35, 28.80), Vector3(12.2, 0.12, 1.15), m_wood, false, false)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, 5.25, 28.25), Vector3(12.2, 0.06, 0.06), m_yellow, false, false)
	for st_x: float in [299.2, 303.0, 306.8]:
		WorldBuilderUtils.add_box(dd, Vector3(st_x, 4.80, 28.25), Vector3(0.07, 0.92, 0.07), m_steel, false, false)
	# Steel access ladders linking drydock floor -> scaffolding tiers at stern (z = 30.2)
	for lad_x: float in [295.72, 310.28]:
		WorldBuilderUtils.add_box(dd, Vector3(lad_x, 2.65, 30.05), Vector3(0.06, 3.40, 0.06), m_yellow, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(lad_x, 2.65, 30.55), Vector3(0.06, 3.40, 0.06), m_yellow, false, false)
		for ri in range(8):
			WorldBuilderUtils.add_box(dd, Vector3(lad_x, 1.25 + float(ri) * 0.40, 30.30), Vector3(0.05, 0.05, 0.50), m_yellow, false, false)

	# Stepped 2-Tier Bow Maintenance Scaffolding tightly hugging tapering clipper bow (z in [76.0..85.4]!)
	var bow_bays: Array[Array] = [
		[78.6, 5.2, 5.8],  # [center_z, len_z, half_offset_x from 303.0] -> z in [76.0..81.2], x = 297.2 & 308.8
		[83.3, 4.4, 4.2],  # z in [81.1..85.5], x = 298.8 & 307.2 hugging flared clipper bow!
	]
	for bb: Array in bow_bays:
		var bz_c: float = float(bb[0])
		var bz_l: float = float(bb[1])
		var bx_off: float = float(bb[2])
		for sx: float in [-1.0, 1.0]:
			var bx := 303.0 + sx * bx_off
			var out_s := sx * 0.64
			WorldBuilderUtils.add_box(dd, Vector3(bx, 2.35, bz_c), Vector3(1.32, 0.12, bz_l), m_wood, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(bx, 4.35, bz_c), Vector3(1.32, 0.12, bz_l), m_wood, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(bx + out_s, 3.25, bz_c), Vector3(0.06, 0.06, bz_l), m_yellow, false, false)
			WorldBuilderUtils.add_box(dd, Vector3(bx + out_s, 5.25, bz_c), Vector3(0.06, 0.06, bz_l), m_yellow, false, false)
			for dz: float in [-bz_l * 0.46, bz_l * 0.46]:
				WorldBuilderUtils.add_box(dd, Vector3(bx - 0.60, 3.15, bz_c + dz), Vector3(0.08, 4.38, 0.08), m_steel, false, false)
				WorldBuilderUtils.add_box(dd, Vector3(bx + 0.60, 3.15, bz_c + dz), Vector3(0.08, 4.38, 0.08), m_steel, false, false)
				WorldBuilderUtils.add_box(dd, Vector3(bx, 2.25, bz_c + dz), Vector3(1.28, 0.08, 0.08), m_steel, false, false)
				WorldBuilderUtils.add_box(dd, Vector3(bx, 4.25, bz_c + dz), Vector3(1.28, 0.08, 0.08), m_steel, false, false)
	# Bow-stem 2-tier wrap-around work bridge (z = 86.6 -> clears raked clipper stem cleanly!)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, 2.35, 86.6), Vector3(9.4, 0.12, 1.25), m_wood, false, false)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, 4.35, 86.6), Vector3(9.4, 0.12, 1.25), m_wood, false, false)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, 3.25, 87.2), Vector3(9.4, 0.06, 0.06), m_yellow, false, false)
	WorldBuilderUtils.add_box(dd, Vector3(303.0, 5.25, 87.2), Vector3(9.4, 0.06, 0.06), m_yellow, false, false)
	for bp_x: float in [298.5, 301.5, 304.5, 307.5]:
		WorldBuilderUtils.add_box(dd, Vector3(bp_x, 3.15, 87.15), Vector3(0.08, 4.38, 0.08), m_steel, false, false)
		WorldBuilderUtils.add_box(dd, Vector3(bp_x, 3.15, 86.05), Vector3(0.08, 4.38, 0.08), m_steel, false, false)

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

	# West Mini Crane at z=40.6 (3.4m clear North of Dockyard Foreman standing at (293.3, 7.20, 44.0)!)
	var mini_specs: Array[Array] = [
		[Vector3(293.25, 7.20, 40.6), -PI * 0.5],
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

	# 8g. 2 Ballast Water Discharge Pipes + Continuous Parabolic Water Streams + Splash Spray
	_setup_drydock_water_pumps(dd)

	# High-pressure hull wash pump skid & lance stand mounted on bow port scaffold (299.1, 2.41, 81.2)
	WorldBuilderUtils.add_box(dd, Vector3(299.1, 2.68, 81.2), Vector3(0.75, 0.54, 0.56), m_yellow, false, false)
	var lance := WorldBuilderUtils.add_cylinder(dd, Vector3(299.9, 2.62, 81.2), 0.032, 0.038, 1.35, WorldBuilderUtils.get_mat("stainless"), false, false, 6)
	lance.rotation.z = PI * 0.5 - 0.18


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


# ==============================================================================
# 8H. ACTIVE NAVAL FABRICATION YARD & SPARE PARTS YARD (0 CRANE CORRIDOR CLIP!)
#     Strictly clear of Gantry Crane Rail Corridor x in [263.5..344.5], z in [5.6..13.6]!
# ==============================================================================
func _build_shipyard_fabrication_and_spare_yards() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y  # 2.85m
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_blue := WorldBuilderUtils.get_mat("roof_blue")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_teal := WorldBuilderUtils.get_mat("container_teal")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_wood := WorldBuilderUtils.get_mat("wood_deck")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_cb := WorldBuilderUtils.get_mat("crane_blue")

	# --------------------------------------------------------------------------
	# A. EAST WELDING & FABRICATION YARD: x in [315.5..344.5], z in [-1.8..+4.8]
	# --------------------------------------------------------------------------
	var fab := Node3D.new()
	fab.name = "EastWeldingFabricationYard"
	add_child(fab)

	# 1. Open Steel Welding Shelter Canopy (x in [318.2..328.8], z in [-1.4..+3.8] -> 1.8m clear of crane z=5.6!)
	#    Mono-pitch -0.06 rad sloping down toward North (-Z): columns, rafters, purlins & roof sheet match 0.0mm flush,
	#    lifting front eave underside to py+5.00m (+0.43m cleanly clear above signboard top py+4.57m!)
	const WELD_PITCH := -0.06
	var weld_slope: float = tan(-WELD_PITCH) # +0.060072 rise per +1m South
	for cx: float in [318.4, 323.5, 328.6]:
		# North column (z=-1.2, top=4.30) & South column (z=3.6, top=4.59 matching +4.8m * slope)
		WorldBuilderUtils.add_box(fab, Vector3(cx, py + 2.15, -1.2), Vector3(0.22, 4.30, 0.22), m_steel, true, false)
		WorldBuilderUtils.add_box(fab, Vector3(cx, py + 0.14, -1.2), Vector3(0.42, 0.28, 0.42), m_yellow, false, false)
		WorldBuilderUtils.add_box(fab, Vector3(cx, py + 2.295, 3.6), Vector3(0.22, 4.59, 0.22), m_steel, true, false)
		WorldBuilderUtils.add_box(fab, Vector3(cx, py + 0.14, 3.6), Vector3(0.42, 0.28, 0.42), m_yellow, false, false)
		# Overhead sloped steel roof rafters resting flush on both N & S column tops
		var rafter := WorldBuilderUtils.add_box(fab, Vector3(cx, py + 4.565, 1.2), Vector3(0.18, 0.24, 5.2), m_steel, false, false)
		rafter.rotation.x = WELD_PITCH
	# Longitudinal purlin beams matched to rafter pitch & sloped corrugated blue-steel canopy roof flush atop all 3 purlins
	for pz: float in [-1.2, 1.2, 3.6]:
		var purlin_y: float = 4.765 + (pz - 1.2) * weld_slope
		var purlin := WorldBuilderUtils.add_box(fab, Vector3(323.5, py + purlin_y, pz), Vector3(11.0, 0.16, 0.16), m_steel, false, false)
		purlin.rotation.x = WELD_PITCH
	var canopy_roof := WorldBuilderUtils.add_box(fab, Vector3(323.5, py + 4.925, 1.2), Vector3(11.6, 0.16, 5.6), m_blue, false, false)
	canopy_roof.rotation.x = WELD_PITCH
	_add_text_signboard(fab, Vector3(323.5, py + 4.10, 3.77), Vector2(6.4, 0.76), "XƯỞNG HÀN & GIA CÔNG VỎ TÀU", 0.0, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.36), 68, 0.0044, false, 0.10, 115.0)

	# 2. Steel Hull-Plate Cutting & Welding Table (center (324.0, py, 0.35), right in front of Mechanic #1 at (324.0, py, 1.5))
	WorldBuilderUtils.add_box(fab, Vector3(324.0, py + 0.86, 0.35), Vector3(3.40, 0.10, 1.50), m_steel, true, false)
	for lx: float in [322.5, 325.5]:
		for lz: float in [-0.25, 0.95]:
			WorldBuilderUtils.add_box(fab, Vector3(lx, py + 0.42, lz), Vector3(0.12, 0.84, 0.12), m_steel, false, false)
	# Heavy steel hull repair plate clamped on worktable + dark welding transformer box underneath
	WorldBuilderUtils.add_box(fab, Vector3(324.0, py + 0.94, 0.42), Vector3(2.30, 0.05, 1.05), m_dark, false, false)
	WorldBuilderUtils.add_box(fab, Vector3(322.8, py + 0.34, 0.35), Vector3(0.68, 0.56, 0.52), m_orange, false, false)

	# 3. 2 Oxy-Acetylene Welding Cylinder Carts (Blue O2 + Red C2H2 cylinders, wheels, handles & coiled hoses!)
	var cart_specs: Array[Array] = [
		[Vector3(320.2, py, 0.45),  0.28],
		[Vector3(327.3, py, 0.70), -0.35],
	]
	for cs: Array in cart_specs:
		var cp: Vector3 = cs[0] as Vector3
		var cyaw: float = float(cs[1])
		var cart := Node3D.new()
		cart.position = cp
		cart.rotation.y = cyaw
		fab.add_child(cart)
		# Hand-truck steel frame, toe plate & rubber wheels
		WorldBuilderUtils.add_box(cart, Vector3(0.0, 0.08, 0.0), Vector3(0.76, 0.06, 0.46), m_steel, false, false)
		WorldBuilderUtils.add_box(cart, Vector3(0.0, 0.72, -0.20), Vector3(0.74, 1.28, 0.06), m_steel, false, false)
		for wx: float in [-0.42, 0.42]:
			var wh := WorldBuilderUtils.add_cylinder(cart, Vector3(wx, 0.22, -0.14), 0.22, 0.22, 0.08, m_rubber, false, false, 10)
			wh.rotation.z = PI * 0.5
		# Tall Oxygen cylinder (blue) + Acetylene cylinder (crimson red) + brass regulators
		WorldBuilderUtils.add_cylinder(cart, Vector3(-0.18, 0.80, 0.02), 0.13, 0.13, 1.38, m_cb, false, false, 10)
		WorldBuilderUtils.add_cylinder(cart, Vector3(-0.18, 1.54, 0.02), 0.05, 0.13, 0.14, m_cb, false, false, 8)
		WorldBuilderUtils.add_cylinder(cart, Vector3(-0.18, 1.65, 0.02), 0.04, 0.04, 0.10, m_gold, false, false, 6)
		WorldBuilderUtils.add_cylinder(cart, Vector3( 0.18, 0.70, 0.02), 0.15, 0.15, 1.18, m_red, false, false, 10)
		WorldBuilderUtils.add_cylinder(cart, Vector3( 0.18, 1.34, 0.02), 0.06, 0.15, 0.14, m_red, false, false, 8)
		WorldBuilderUtils.add_cylinder(cart, Vector3( 0.18, 1.45, 0.02), 0.04, 0.04, 0.10, m_gold, false, false, 6)
		# Coiled rubber twin welding hose hung on side bracket
		var hose := WorldBuilderUtils.add_cylinder(cart, Vector3(0.38, 0.92, -0.14), 0.18, 0.18, 0.09, m_rubber, false, false, 10)
		hose.rotation.z = PI * 0.5

	# 4. Yellow Industrial Generator / Air Compressor Unit (center (332.0, py, 0.0), in front of Mechanic #2 at (332.0, py, 1.2))
	WorldBuilderUtils.add_box(fab, Vector3(332.0, py + 0.12, 0.0), Vector3(2.55, 0.24, 1.32), m_steel, true, false)  # Heavy steel skid
	WorldBuilderUtils.add_box(fab, Vector3(332.0, py + 0.86, 0.0), Vector3(2.35, 1.26, 1.18), m_yellow, true, false)  # Acoustic enclosure
	WorldBuilderUtils.add_box(fab, Vector3(332.0, py + 0.92, 0.61), Vector3(1.55, 0.74, 0.04), m_rubber, false, false)  # Louver intake grille
	WorldBuilderUtils.add_box(fab, Vector3(332.0, py + 1.54, 0.0), Vector3(2.42, 0.10, 1.24), m_steel, false, false)  # Top weather cover
	WorldBuilderUtils.add_cylinder(fab, Vector3(331.2, py + 1.88, -0.25), 0.07, 0.08, 0.62, m_dark, false, false, 8)  # Exhaust stack
	# Pressure gauge manifold & coiled yellow/black pneumatic air hose
	WorldBuilderUtils.add_box(fab, Vector3(333.22, py + 0.95, 0.22), Vector3(0.14, 0.42, 0.36), m_stainless, false, false)
	WorldBuilderUtils.add_cylinder(fab, Vector3(333.25, py + 0.38, 0.35), 0.28, 0.28, 0.18, m_rubber, false, false, 10)

	# 5. 4 Worksite Floodlight Poles (emissive night glow only via _pier_lamp_bulb_mat -> 0 Dynamic Lights!)
	# Strictly z <= 4.35 -> 1.25m clear North of Gantry Crane Corridor z = 5.6!
	var flood_poles: Array[Array] = [
		[Vector3(316.2, py,  4.35), 0.0],
		[Vector3(329.6, py,  4.35), 0.0],
		[Vector3(343.6, py,  4.35), -0.45],
		[Vector3(343.6, py, -1.45), -PI * 0.5],
	]
	for fp: Array in flood_poles:
		var fpos: Vector3 = fp[0] as Vector3
		var fyaw: float = float(fp[1])
		var pole := Node3D.new()
		pole.position = fpos
		pole.rotation.y = fyaw
		fab.add_child(pole)
		WorldBuilderUtils.add_box(pole, Vector3(0.0, 0.18, 0.0), Vector3(0.56, 0.36, 0.56), m_dark, false, false)
		WorldBuilderUtils.add_cylinder(pole, Vector3(0.0, 3.05, 0.0), 0.075, 0.115, 5.75, m_steel, false, false, 8)
		WorldBuilderUtils.add_box(pole, Vector3(0.0, 5.92, 0.0), Vector3(1.18, 0.10, 0.12), m_steel, false, false)
		for lx: float in [-0.36, 0.36]:
			var head := WorldBuilderUtils.add_box(pole, Vector3(lx, 5.84, -0.10), Vector3(0.42, 0.24, 0.16), m_dark, false, false)
			head.rotation.x = 0.36
			if _pier_lamp_bulb_mat != null:
				var lens := WorldBuilderUtils.add_box(pole, Vector3(lx, 5.80, -0.17), Vector3(0.36, 0.18, 0.04), _pier_lamp_bulb_mat, false, false)
				lens.rotation.x = 0.36

	# 6. Yellow-Black Safety Barriers & Orange Traffic Cones along South Yard Perimeter (z <= 4.55 -> clear of z=5.6!)
	for bx: float in [319.5, 325.2, 333.8, 340.5]:
		WorldBuilderUtils.add_box(fab, Vector3(bx - 1.15, py + 0.52, 4.55), Vector3(0.08, 1.04, 0.08), m_steel, false, false)
		WorldBuilderUtils.add_box(fab, Vector3(bx + 1.15, py + 0.52, 4.55), Vector3(0.08, 1.04, 0.08), m_steel, false, false)
		WorldBuilderUtils.add_box(fab, Vector3(bx - 1.15, py + 0.04, 4.55), Vector3(0.12, 0.08, 0.56), m_steel, false, false)
		WorldBuilderUtils.add_box(fab, Vector3(bx + 1.15, py + 0.04, 4.55), Vector3(0.12, 0.08, 0.56), m_steel, false, false)
		# Alternating yellow & black hazard rail boards
		WorldBuilderUtils.add_box(fab, Vector3(bx, py + 0.84, 4.55), Vector3(2.40, 0.22, 0.06), m_yellow, false, false)
		for sx_b: float in [-0.72, 0.0, 0.72]:
			WorldBuilderUtils.add_box(fab, Vector3(bx + sx_b, py + 0.84, 4.55), Vector3(0.32, 0.23, 0.075), m_rubber, false, false)
	for cone_x: float in [317.3, 322.4, 327.8, 331.4, 337.2, 342.4]:
		WorldBuilderUtils.add_box(fab, Vector3(cone_x, py + 0.03, 4.28), Vector3(0.36, 0.06, 0.36), m_rubber, false, false)
		WorldBuilderUtils.add_cylinder(fab, Vector3(cone_x, py + 0.34, 4.28), 0.04, 0.16, 0.58, m_orange, false, false, 8)
		WorldBuilderUtils.add_cylinder(fab, Vector3(cone_x, py + 0.42, 4.28), 0.078, 0.105, 0.12, m_white, false, false, 8)

	# 7. Spare Naval Equipment Rack (x in [336.0..343.0], z in [-1.0..+3.0]):
	#    2 Spare Bronze Propellers + 1 Heavy Naval Anchor + 1 Spare Kh-35 Missile Canister!
	WorldBuilderUtils.add_box(fab, Vector3(339.4, py + 0.08, 0.45), Vector3(6.8, 0.16, 1.85), m_wood, true, false)  # Heavy timber staging pallet
	# 2 Spare Bronze 4-Blade Warship Propellers mounted upright on steel hub cradles
	for prop_x: float in [337.3, 339.6]:
		WorldBuilderUtils.add_box(fab, Vector3(prop_x, py + 0.52, 0.45), Vector3(0.55, 0.78, 0.85), m_steel, false, false)
		var phub := WorldBuilderUtils.add_cylinder(fab, Vector3(prop_x, py + 1.08, 0.45), 0.24, 0.20, 0.52, m_gold, false, false, 10)
		phub.rotation.x = PI * 0.5
		for bi in range(4):
			var ba := float(bi) * (PI * 0.5) + 0.38
			var blade := WorldBuilderUtils.add_box(fab, Vector3(prop_x + cos(ba) * 0.56, py + 1.08 + sin(ba) * 0.56, 0.45), Vector3(0.68, 0.28, 0.09), m_gold, false, false)
			blade.rotation.z = ba
			blade.rotation.y = 0.24
	# 1 Heavy Hall/Admiralty Naval Anchor resting on timber chocks at (341.9, py, 0.45)
	WorldBuilderUtils.add_box(fab, Vector3(341.9, py + 0.26, 0.45), Vector3(0.24, 0.22, 1.65), m_dark, false, false)  # Shank
	WorldBuilderUtils.add_box(fab, Vector3(341.9, py + 0.28, 1.18), Vector3(1.18, 0.30, 0.36), m_dark, false, false)  # Crown stock
	for fx: float in [-0.46, 0.46]:
		var fluke := WorldBuilderUtils.add_box(fab, Vector3(341.9 + fx, py + 0.40, 0.84), Vector3(0.24, 0.18, 0.82), m_dark, false, false)
		fluke.rotation.x = 0.28
		fluke.rotation.y = -fx * 0.55
	WorldBuilderUtils.add_cylinder(fab, Vector3(341.9, py + 0.28, -0.45), 0.18, 0.18, 0.10, m_steel, false, false, 8)  # Anchor shackle ring
	# 1 Spare Kh-35 / KT-184 Missile Launch Canister horizontally on twin steel A-frame cradles at (339.4, py, 2.35)
	for cr_x: float in [337.9, 340.9]:
		WorldBuilderUtils.add_box(fab, Vector3(cr_x, py + 0.45, 2.35), Vector3(0.24, 0.90, 0.96), m_steel, true, false)
	var can_tube := WorldBuilderUtils.add_cylinder(fab, Vector3(339.4, py + 1.05, 2.35), 0.32, 0.32, 4.45, m_steel, false, false, 12)
	can_tube.rotation.z = PI * 0.5
	for ring_x: float in [337.6, 338.8, 340.0, 341.2]:
		var band := WorldBuilderUtils.add_cylinder(fab, Vector3(ring_x, py + 1.05, 2.35), 0.355, 0.355, 0.14, m_dark, false, false, 12)
		band.rotation.z = PI * 0.5
	var nose_cap := WorldBuilderUtils.add_cylinder(fab, Vector3(341.72, py + 1.05, 2.35), 0.22, 0.32, 0.24, m_white, false, false, 10)
	nose_cap.rotation.z = -PI * 0.5

	# --------------------------------------------------------------------------
	# B. SPARE PARTS YARD BETWEEN WORKSHOP & CONTAINERS: x in [315.5..322.5], z in [-12.5..-5.5]
	# --------------------------------------------------------------------------
	var sp := Node3D.new()
	sp.name = "SparePartsStagingYard"
	add_child(sp)

	# 1. Heavy Steel Shelving Rack (x in [316.2..317.8], z in [-11.8..-6.6]) stocked with Red & Grey Anti-Fouling Paint Drums!
	for sx: float in [316.25, 317.75]:
		for sz: float in [-11.6, -9.2, -6.8]:
			WorldBuilderUtils.add_box(sp, Vector3(sx, py + 1.65, sz), Vector3(0.12, 3.30, 0.12), m_steel, true, false)
	for sy: float in [0.95, 2.05, 3.15]:
		WorldBuilderUtils.add_box(sp, Vector3(317.0, py + sy, -9.2), Vector3(1.58, 0.10, 5.05), m_yellow, false, false)
	# Red & Naval-Grey 200L anti-fouling hull paint drums on shelves + floor staging pallet
	for di in range(5):
		var dz := -11.1 + float(di) * 0.95
		var mat_drum := m_red if (di % 2 == 0) else m_steel
		WorldBuilderUtils.add_cylinder(sp, Vector3(317.0, py + 1.44, dz), 0.30, 0.30, 0.88, mat_drum, false, false, 10)
		var mat_up := m_steel if (di % 2 == 0) else m_red
		WorldBuilderUtils.add_cylinder(sp, Vector3(317.0, py + 2.54, dz), 0.30, 0.30, 0.88, mat_up, false, false, 10)
	# Floor cluster of extra anti-fouling hull paint drums beside rack
	for fd: Array in [[318.65, -11.4, true], [319.42, -11.4, false], [318.95, -10.65, true]]:
		var fmat := m_red if bool(fd[2]) else m_steel
		WorldBuilderUtils.add_cylinder(sp, Vector3(float(fd[0]), py + 0.45, float(fd[1])), 0.31, 0.31, 0.90, fmat, false, false, 10)
	# Wooden naval spare valve crates on bottom rack bay
	WorldBuilderUtils.add_box(sp, Vector3(317.0, py + 0.44, -10.4), Vector3(1.15, 0.84, 1.35), m_wood, false, false)
	WorldBuilderUtils.add_box(sp, Vector3(317.0, py + 0.44,  -8.0), Vector3(1.15, 0.84, 1.35), m_teal, false, false)

	# 2. 2 Coiled Steel Wire Rope Spools / Mooring Reels (x = 320.8, z = -11.1 & -9.3)
	for rz: float in [-11.1, -9.3]:
		WorldBuilderUtils.add_box(sp, Vector3(320.8, py + 0.14, rz), Vector3(0.95, 0.28, 1.15), m_wood, false, false)
		for rx_f: float in [-0.36, 0.36]:
			var flange := WorldBuilderUtils.add_cylinder(sp, Vector3(320.8 + rx_f, py + 0.78, rz), 0.62, 0.62, 0.08, m_wood, false, false, 12)
			flange.rotation.z = PI * 0.5
		var coil := WorldBuilderUtils.add_cylinder(sp, Vector3(320.8, py + 0.78, rz), 0.48, 0.48, 0.64, m_rubber, false, false, 12)
		coil.rotation.z = PI * 0.5
		var hub := WorldBuilderUtils.add_cylinder(sp, Vector3(320.8, py + 0.78, rz), 0.12, 0.12, 0.92, m_stainless, false, false, 8)
		hub.rotation.z = PI * 0.5

	# 3. Portable Drydock Dewatering Centrifugal Pump Unit (center (320.3, py, -7.0))
	WorldBuilderUtils.add_box(sp, Vector3(320.3, py + 0.10, -7.0), Vector3(1.85, 0.20, 1.25), m_steel, true, false)
	WorldBuilderUtils.add_box(sp, Vector3(319.9, py + 0.64, -7.0), Vector3(0.92, 0.88, 0.86), m_cb, false, false)  # Diesel drive block
	var pvol := WorldBuilderUtils.add_cylinder(sp, Vector3(320.75, py + 0.58, -7.0), 0.34, 0.34, 0.42, m_blue, false, false, 10)
	pvol.rotation.z = PI * 0.5  # Centrifugal pump volute
	WorldBuilderUtils.add_cylinder(sp, Vector3(320.75, py + 1.06, -7.0), 0.12, 0.12, 0.58, m_stainless, false, false, 8)  # Discharge riser
	var flange_top := WorldBuilderUtils.add_cylinder(sp, Vector3(320.92, py + 1.28, -7.0), 0.11, 0.11, 0.42, m_gold, false, false, 8)
	flange_top.rotation.z = PI * 0.5
	# Coiled suction/discharge dewatering hose beside pump
	WorldBuilderUtils.add_cylinder(sp, Vector3(320.4, py + 0.20, -6.12), 0.36, 0.36, 0.24, m_rubber, false, false, 10)


# ==============================================================================
# 8I. LIVE OVERHAUL EFFECTS: 3 ELECTRIC ARC-WELDING SPOTS + 1 HULL WASH MIST
#     (0 Dynamic Lights! Emissive / Unshaded GPUParticles3D + Flicker Quads!)
# ==============================================================================
func _setup_live_overhaul_effects() -> void:
	_welding_spark_emitters.clear()
	_welding_flash_meshes.clear()
	_weld_spot_active.resize(3)
	_weld_spot_active.fill(1)

	var fx_root := Node3D.new()
	fx_root.name = "DockyardLiveOverhaulFX"
	fx_root.set_meta("no_batch", true)
	add_child(fx_root)

	# Shared additive golden spark quad material (1 shared material across all 3 spark showers!)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.78, 0.28, 0.96)
	spark_mat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spark_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var spark_quad := QuadMesh.new()
	spark_quad.size = Vector2(0.085, 0.085)
	spark_quad.material = spark_mat

	# Shared unshaded blue-white electric arc flash sphere (0 OmniLight3D / SpotLight3D!)
	var flash_mat := StandardMaterial3D.new()
	flash_mat.albedo_color = Color(0.76, 0.92, 1.0, 0.92)
	flash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flash_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var flash_sphere := SphereMesh.new()
	flash_sphere.radius = 0.14
	flash_sphere.height = 0.28
	flash_sphere.radial_segments = 8
	flash_sphere.rings = 4
	flash_sphere.material = flash_mat

	# 3 Live Electric Arc-Welding Spots:
	# 1. Port hull of HQ-375 (West lower scaffold beside Welder 1 at (296.45, 2.41, 49.0))
	# 2. Starboard hull of HQ-375 (East upper scaffold beside Welder 2 at (309.55, 4.41, 61.5))
	# 3. East Outdoor Welding Yard (steel cutting table beside Mechanic 1 at (324.0, 2.85, 1.5))
	var weld_specs: Array[Array] = [
		["WeldSparks_HQ375_Port", Vector3(297.85, 3.38, 49.0), Vector3(-0.75, 0.65, 0.0)],
		["WeldSparks_HQ375_Stbd", Vector3(308.15, 5.32, 61.5), Vector3( 0.75, 0.65, 0.0)],
		["WeldSparks_EastYard",   Vector3(324.00, 3.82,  0.65), Vector3( 0.00, 0.85, 0.45)],
	]
	for ws: Array in weld_specs:
		var wname: String = str(ws[0])
		var wpos: Vector3 = ws[1] as Vector3
		var wdir: Vector3 = (ws[2] as Vector3).normalized()

		var gp := GPUParticles3D.new()
		gp.name = wname
		gp.position = wpos
		gp.amount = 24  # Strictly <= 28 per Metal iOS budget
		gp.lifetime = 0.56
		gp.emitting = true
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gp.visibility_range_end = 115.0
		gp.visibility_aabb = AABB(Vector3(-2.4, -2.6, -2.4), Vector3(4.8, 4.4, 4.8))

		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
		pm.emission_sphere_radius = 0.05
		pm.direction = wdir
		pm.spread = 48.0
		pm.initial_velocity_min = 1.6
		pm.initial_velocity_max = 3.8
		pm.gravity = Vector3(0.0, -9.8, 0.0)
		pm.scale_min = 0.55
		pm.scale_max = 1.25
		gp.process_material = pm
		gp.draw_pass_1 = spark_quad
		fx_root.add_child(gp)
		_welding_spark_emitters.append(gp)

		var fl := MeshInstance3D.new()
		fl.name = wname + "_ArcFlash"
		fl.mesh = flash_sphere
		fl.position = wpos
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.visibility_range_end = 115.0
		fx_root.add_child(fl)
		_welding_flash_meshes.append(fl)

	# 1 High-Pressure Hull Wash / Paint-Prep Mist GPUParticles3D near HQ-375 bow inside drydock!
	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_color = Color(0.88, 0.95, 0.99, 0.46)
	mist_mat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mist_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var mist_quad := QuadMesh.new()
	mist_quad.size = Vector2(0.42, 0.42)
	mist_quad.material = mist_mat

	var wash := GPUParticles3D.new()
	wash.name = "HullWashMist_HQ375_Bow"
	wash.position = Vector3(300.55, 2.55, 81.2)
	wash.amount = 22  # Strictly <= 24 per Metal iOS budget
	wash.lifetime = 0.82
	wash.emitting = true
	wash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wash.visibility_range_end = 120.0
	wash.visibility_aabb = AABB(Vector3(-2.5, -2.0, -2.5), Vector3(5.5, 4.2, 5.0))

	var wpm := ParticleProcessMaterial.new()
	wpm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	wpm.emission_sphere_radius = 0.14
	wpm.direction = Vector3(0.92, 0.24, 0.10).normalized()
	wpm.spread = 24.0
	wpm.initial_velocity_min = 2.6
	wpm.initial_velocity_max = 4.2
	wpm.gravity = Vector3(0.0, -3.2, 0.0)
	wpm.scale_min = 0.65
	wpm.scale_max = 1.65
	wash.process_material = wpm
	wash.draw_pass_1 = mist_quad
	fx_root.add_child(wash)
	_hull_wash_emitter = wash


func _update_welding_flashes() -> void:
	var n_spots := _welding_flash_meshes.size()
	for i in range(n_spots):
		var spot_on := (not _is_wet_weather) and (i < _weld_spot_active.size() and _weld_spot_active[i] != 0)
		if i < _welding_spark_emitters.size():
			var sp := _welding_spark_emitters[i]
			if sp != null and is_instance_valid(sp) and sp.emitting != spot_on:
				sp.emitting = spot_on
		var fl := _welding_flash_meshes[i]
		if fl == null or not is_instance_valid(fl):
			continue
		if not spot_on:
			if fl.visible:
				fl.visible = false
			continue
		# High-frequency electric arc flicker with natural micro-pauses (0 dynamic lights!)
		var phase := _anim_t * (17.5 + float(i) * 4.3) + float(i) * 2.1
		var burst := sin(_anim_t * (1.35 + float(i) * 0.28) + float(i) * 1.7)
		var arc_on := burst > -0.45
		if arc_on:
			var flicker := 0.55 + 0.45 * sin(phase) * cos(phase * 1.73)
			var sc := lerpf(0.45, 1.38, clampf(flicker, 0.0, 1.0))
			fl.visible = true
			fl.scale = Vector3(sc, sc, sc)
		else:
			fl.visible = false


# ==============================================================================
# 8J. 6 ARTICULATED 17-BONE NAVAL ENGINEERS & MECHANICS (HumanoidRigHelper)
#     Zero NavMesh overhead, cast_shadow = OFF, animated lightly when cam < 95m!
# ==============================================================================
func _spawn_dockyard_crew() -> void:
	_dockyard_crew.clear()
	var crew_root := Node3D.new()
	crew_root.name = "DockyardCrewRoot"
	crew_root.set_meta("no_batch", true)
	add_child(crew_root)

	# Naval blue coveralls palette (shared cached cloth PBR inside HumanoidRigHelper!)
	var c_cov_top := Color(0.13, 0.26, 0.46)
	var c_cov_bot := Color(0.10, 0.21, 0.38)
	var c_accent := Color(0.92, 0.46, 0.10)  # Hi-vis safety harness/belt

	# HumanoidRigHelper faces local -Z:
	# -PI*0.5 faces +X (East), +PI*0.5 faces -X (West), PI faces +Z (South), 0.0 faces -Z (North)
	var specs: Array[Dictionary] = [
		{
			"name": "DockyardWelderPort",
			"pos": Vector3(296.45, 2.41, 49.0),
			"yaw": -PI * 0.5,
			"activity": "repair_weld",
			"prop": "wrench",
			"hardhat": "yellow",
			"skin_tone": "tanned",
			"phase_offset": 0.0,
			"weld_idx": 0,
			"under_canopy": false,
			"work_cycle_len": 19.0,
			"break_dur": 4.2,
		},
		{
			"name": "DockyardWelderStbd",
			"pos": Vector3(309.55, 4.41, 61.5),
			"yaw": PI * 0.5,
			"activity": "repair_weld",
			"prop": "wrench",
			"hardhat": "yellow",
			"skin_tone": "medium",
			"phase_offset": 1.3,
			"weld_idx": 1,
			"under_canopy": false,
			"work_cycle_len": 21.5,
			"break_dur": 4.6,
		},
		{
			"name": "DockyardPropEngineer",
			"pos": Vector3(305.2, 0.96, 27.5),
			"yaw": PI,
			"activity": "examine_med",
			"prop": "clipboard",
			"hardhat": "white",
			"skin_tone": "fair",
			"phase_offset": 2.4,
			"weld_idx": -1,
			"under_canopy": false,
			"work_cycle_len": 20.0,
			"break_dur": 3.8,
		},
		{
			"name": "DockyardYardWelder",
			"pos": Vector3(324.0, 2.85, 1.5),
			"yaw": 0.0,
			"activity": "repair_weld",
			"prop": "wrench",
			"hardhat": "yellow",
			"skin_tone": "tanned",
			"phase_offset": 3.7,
			"weld_idx": 2,
			"under_canopy": true,
			"work_cycle_len": 22.5,
			"break_dur": 4.5,
		},
		{
			"name": "DockyardYardMechanic",
			"pos": Vector3(332.0, 2.85, 1.2),
			"yaw": 0.0,
			"activity": "repair_weld",
			"prop": "wrench",
			"hardhat": "yellow",
			"skin_tone": "deep",
			"phase_offset": 4.9,
			"weld_idx": -1,
			"under_canopy": false,
			"work_cycle_len": 18.0,
			"break_dur": 3.9,
		},
		{
			"name": "DockyardForeman",
			"pos": Vector3(293.3, 7.20, 44.0),
			"yaw": -PI * 0.65,
			"activity": "examine_med",
			"prop": "clipboard",
			"hardhat": "white",
			"skin_tone": "medium",
			"phase_offset": 5.8,
			"weld_idx": -1,
			"under_canopy": false,
			"work_cycle_len": 20.5,
			"break_dur": 4.1,
		},
	]

	for sp: Dictionary in specs:
		var wnode := Node3D.new()
		wnode.name = str(sp["name"])
		wnode.position = sp["pos"] as Vector3
		wnode.rotation.y = float(sp["yaw"])
		wnode.set_meta("no_batch", true)
		crew_root.add_child(wnode)

		var rig: Dictionary = HumanoidRigHelper.build_character_rig(wnode, false, "male_adult")
		if not rig.is_empty():
			rig["is_military"] = true
			HumanoidRigHelper.apply_appearance(rig, {
				"skin_tone": str(sp["skin_tone"]),
				"shirt": c_cov_top,
				"trousers": c_cov_bot,
				"shoes": Color(0.11, 0.11, 0.12),
				"accent": c_accent,
				"short_sleeves": false,
				"uniform_style": "civilian",
				"hat": "none",
			})
			_attach_safety_hardhat(rig, str(sp["hardhat"]) == "white")
			HumanoidRigHelper.set_prop(rig, str(sp["prop"]))
			HumanoidRigHelper.apply_pose(rig, str(sp["activity"]), float(sp["phase_offset"]), 0.0, 1.0)
			_set_crew_vis_and_shadow(wnode, 95.0)
		_dockyard_crew.append({
			"node": wnode,
			"rig": rig,
			"activity": str(sp["activity"]),
			"base_yaw": float(sp["yaw"]),
			"phase_offset": float(sp["phase_offset"]),
			"world_pos": sp["pos"] as Vector3,
			"weld_idx": int(sp["weld_idx"]),
			"under_canopy": bool(sp["under_canopy"]),
			"work_cycle_len": float(sp["work_cycle_len"]),
			"break_dur": float(sp["break_dur"]),
			"look_yaw_cur": 0.0,
			"look_pitch_cur": 0.0,
		})


func _attach_safety_hardhat(rig: Dictionary, is_white: bool) -> void:
	var holder := rig.get("hat_holder") as Node3D
	if holder == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "SafetyHardhat"
	mi.mesh = _get_or_build_hardhat_mesh(is_white)
	mi.position = Vector3(0.0, 0.146, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 95.0
	holder.add_child(mi)


static func _get_or_build_hardhat_mesh(is_white: bool) -> ArrayMesh:
	if is_white and _cached_hardhat_white != null:
		return _cached_hardhat_white
	if not is_white and _cached_hardhat_yellow != null:
		return _cached_hardhat_yellow

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_shell := Color(0.94, 0.95, 0.96) if is_white else Color(0.95, 0.76, 0.12)
	var col_band := Color(0.12, 0.24, 0.44) if is_white else Color(0.16, 0.17, 0.19)
	# Sculpted industrial safety helmet dome + stiffening crown rib + front sun brim
	Molniya12418Builder._st_sphere(st, Vector3(0.0, 0.035, 0.004), Vector3(0.122, 0.102, 0.132), col_shell, 12, 6)
	Molniya12418Builder._st_box(st, Vector3(0.0, 0.122, 0.002), Vector3(0.036, 0.024, 0.165), col_shell)
	Molniya12418Builder._st_cyl(st, Vector3(0.0, 0.004, 0.004), 0.130, 0.126, 0.022, col_band, 12)
	Molniya12418Builder._st_box(st, Vector3(0.0, 0.006, -0.132), Vector3(0.155, 0.014, 0.068), col_shell, Vector3(0.14, 0.0, 0.0))

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.72
	mat.metallic_specular = 0.22
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	if is_white:
		_cached_hardhat_white = mesh
	else:
		_cached_hardhat_yellow = mesh
	return mesh


func _set_crew_vis_and_shadow(node: Node, vis_end: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if gi.visibility_range_end <= 0.0 or gi.visibility_range_end > vis_end:
			gi.visibility_range_end = vis_end
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for c: Node in node.get_children():
		_set_crew_vis_and_shadow(c, vis_end)


func _update_dockyard_crew(dt: float) -> void:
	if _dockyard_crew.is_empty():
		return
	_crew_anim_accum += dt
	if _crew_anim_accum < 0.05:
		return
	var step_dt := _crew_anim_accum
	_crew_anim_accum = 0.0

	# Weather safety check (electrical safety: pause welding sparks/arc flashes in rain & storm!)
	var w_str := str(_game_state.get("weather")) if _game_state != null else "calm"
	var rf := float(_game_state.get("rain_factor")) if _game_state != null else 0.0
	var sf := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	_is_storm_weather = (w_str == "storm" or sf > 0.50)
	_is_wet_weather = (_is_storm_weather or w_str == "rain" or rf > 0.35)

	# Lazily cache Player ref once (throttled when null, 0 Array allocations!)
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_poll_t -= step_dt
		if _player_poll_t <= 0.0:
			_player_poll_t = 1.0
			var tree := get_tree()
			if tree != null:
				var p_node := tree.get_first_node_in_group("player")
				if p_node is Node3D:
					_player_ref = p_node as Node3D

	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var has_cam := (cam != null and is_instance_valid(cam))
	var cam_pos := cam.global_position if has_cam else Vector3.ZERO
	var is_cin := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	var photo_open := (not is_cin and _game_state != null and bool(_game_state.get("photo_mode_open")) and has_cam)
	var cam_fwd := Vector3(0.0, 0.0, -1.0)
	if photo_open:
		var raw_f := -cam.global_transform.basis.z
		var fsq := raw_f.length_squared()
		if fsq > 0.0001:
			cam_fwd = raw_f / sqrt(fsq)
		else:
			photo_open = false

	var has_player := (_player_ref != null and is_instance_valid(_player_ref))
	var player_pos := _player_ref.global_position if has_player else Vector3.ZERO
	var turn_alpha := clampf(step_dt * 6.5, 0.0, 1.0)
	var gaze_alpha := clampf(step_dt * 7.5, 0.0, 1.0)
	var pose_blend := clampf(step_dt * 9.0, 0.12, 0.42)

	for i in range(_dockyard_crew.size()):
		var w: Dictionary = _dockyard_crew[i]
		var rig: Dictionary = w["rig"] as Dictionary
		if rig.is_empty():
			continue
		var wpos: Vector3 = w["world_pos"] as Vector3
		var weld_idx: int = int(w["weld_idx"])
		var phase_off: float = float(w["phase_offset"])
		var cycle_len: float = float(w["work_cycle_len"])
		var break_dur: float = float(w["break_dur"])
		var cyc_t := fposmod(_anim_t + phase_off * 3.1, cycle_len)
		var on_break := (cyc_t >= (cycle_len - break_dur))

		# Preserve strict < 95m Metal iOS LOD cutoff; still sync welding sparks for rain/storm/breaks!
		if not has_cam or cam_pos.distance_squared_to(wpos) > CREW_LOD_DIST_SQ:
			if weld_idx >= 0 and weld_idx < _weld_spot_active.size():
				_weld_spot_active[weld_idx] = 0 if (_is_wet_weather or on_break) else 1
			continue

		var wnode := w["node"] as Node3D
		if wnode == null or not is_instance_valid(wnode):
			continue
		var base_yaw: float = float(w["base_yaw"])
		var base_act: String = str(w["activity"])
		var under_canopy: bool = bool(w["under_canopy"])
		var eye_y := wpos.y + 1.56
		var t_val: float = _anim_t + phase_off

		# Check Photo Mode (< 18m facing camera lens)
		var in_photo := false
		if photo_open:
			var dx_cm := wpos.x - cam_pos.x
			var dy_cm := eye_y - cam_pos.y
			var dz_cm := wpos.z - cam_pos.z
			var d2_cm := dx_cm * dx_cm + dy_cm * dy_cm + dz_cm * dz_cm
			if d2_cm <= CREW_PHOTO_DIST_SQ and d2_cm > 0.09:
				var inv_d := 1.0 / sqrt(d2_cm)
				var vdot := (dx_cm * cam_fwd.x + dy_cm * cam_fwd.y + dz_cm * cam_fwd.z) * inv_d
				if vdot > CREW_PHOTO_MIN_DOT:
					in_photo = true

		# Check Commander Inspection (< 6m)
		var in_inspect := false
		if not in_photo and not is_cin and has_player:
			if wpos.distance_squared_to(player_pos) <= CREW_INSPECT_DIST_SQ:
				in_inspect = true

		var target_act := base_act
		var target_yaw := base_yaw
		var target_ly := 0.0
		var target_lp := 0.0
		var weld_on := false

		if in_photo:
			# Priority 1: Photo Mode (< 18m) -> pause welding, turn to lens, crisp military salute
			var dx_c := cam_pos.x - wpos.x
			var dy_c := cam_pos.y - eye_y
			var dz_c := cam_pos.z - wpos.z
			target_yaw = atan2(-dx_c, -dz_c)
			target_ly = clampf(wrapf(target_yaw - wnode.rotation.y, -PI, PI), -0.82, 0.82)
			target_lp = clampf(atan2(dy_c, maxf(sqrt(dx_c * dx_c + dz_c * dz_c), 0.30)), -0.30, 0.45)
			target_act = "photo_pose"
		elif in_inspect:
			# Priority 2: Commander Shipyard Inspection (< 6m) -> pause welding, turn & salute Commander
			var dx_p := player_pos.x - wpos.x
			var dy_p := (player_pos.y + 1.56) - eye_y
			var dz_p := player_pos.z - wpos.z
			target_yaw = atan2(-dx_p, -dz_p)
			target_ly = clampf(wrapf(target_yaw - wnode.rotation.y, -PI, PI), -0.80, 0.80)
			target_lp = clampf(atan2(dy_p, maxf(sqrt(dx_p * dx_p + dz_p * dz_p), 0.30)), -0.28, 0.32)
			target_act = "salute"
		elif _is_wet_weather:
			# Priority 3: Rain / Storm electrical safety pause + exposed engineers hunker in shelter_huddle
			if not under_canopy or _is_storm_weather:
				target_act = "shelter_huddle"
			else:
				target_act = "idle"
		elif on_break:
			# Priority 4: Natural 3.5..5.0s work/rest break (stretch shoulders, pause welding arc/sparks!)
			target_act = "stretch_relax"
			target_ly = sin(t_val * 0.55) * 0.24
		else:
			# Active shipyard welding / hull inspection
			target_act = base_act
			weld_on = (weld_idx >= 0)
			if base_act == "examine_med":
				target_ly = sin(t_val * 0.65) * 0.32

		if weld_idx >= 0 and weld_idx < _weld_spot_active.size():
			_weld_spot_active[weld_idx] = 1 if (weld_on and not _is_wet_weather) else 0

		wnode.rotation.y = lerp_angle(wnode.rotation.y, target_yaw, turn_alpha)
		var cur_ly := lerpf(float(w["look_yaw_cur"]), target_ly, gaze_alpha)
		var cur_lp := lerpf(float(w["look_pitch_cur"]), target_lp, gaze_alpha)
		w["look_yaw_cur"] = cur_ly
		w["look_pitch_cur"] = cur_lp

		HumanoidRigHelper.apply_pose(rig, target_act, t_val, 0.0, pose_blend, 0.0, cur_ly, cur_lp, 0.0, 0.46, step_dt)
		if rig.get("active_prop", "none") != "rifle":
			var prop_h := rig.get("prop_holder") as Node3D
			if prop_h != null:
				var hide_prop := (
					target_act == "salute"
					or target_act == "photo_pose"
					or target_act == "watch_sky"
					or target_act == "wave"
					or target_act == "shelter_huddle"
					or target_act == "stretch_relax"
				)
				var want_vis := not hide_prop
				if prop_h.visible != want_vis:
					prop_h.visible = want_vis


# ==============================================================================
# 9. EXPANDED SE BREAKWATER [346..362, 14..118] + SOUTH SPUR [322..362, 110..124]
# ==============================================================================
func _build_se_breakwater_and_tetrapods() -> void:
	var m_rock := WorldBuilderUtils.get_mat("rock_breakwater")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Longitudinal Breakwater Arm: x in [346..362], z in [14..118] (16m wide x 104m long; z in [-10..14] is open Zone B -> Frigate Pier walkway!)
	WorldBuilderUtils.add_box(self, Vector3(354.0, -0.4, 66.0), Vector3(16.0, 7.2, 104.0), m_rock, true, false, "SEBreakwaterCore")
	WorldBuilderUtils.add_box(self, Vector3(354.0, 3.35, 65.75), Vector3(10.0, 0.35, 102.5), m_conc, true, false, "SEBreakwaterCap")

	# South Harbor Entrance Spur: x in [322..362], z in [110..124] (40m wide x 14m deep)
	WorldBuilderUtils.add_box(self, Vector3(342.0, -0.4, 117.0), Vector3(40.0, 7.2, 14.0), m_rock, true, false, "SEBreakwaterSpurCore")
	WorldBuilderUtils.add_box(self, Vector3(342.0, 3.35, 117.0), Vector3(38.0, 0.35, 9.5), m_conc, true, false, "SEBreakwaterSpurCap")

	# Harbor Entrance Green Beacon Tower at (324.0, 3.53..9.65, 117.0)
	WorldBuilderUtils.add_cylinder(self, Vector3(324.0, 6.16, 117.0), 0.75, 1.02, 5.26, m_white, true, false, 10)
	WorldBuilderUtils.add_cylinder(self, Vector3(324.0, 9.22, 117.0), 0.56, 0.56, 0.86, WorldBuilderUtils.get_mat("beacon_green"), false, false, 10)

	# MultiMeshInstance3D Tetrapod armor shielding SE Breakwater tip (x < 362) & North/South tips of relocated Pier [402..420, -10..150]
	# Water gap x in [362..402] and East flagship berth (x >= 420) are kept 100% clear of tetrapods!
	var tetra := WorldBuilderUtils.build_tetrapod_mesh(1.15)
	var xforms: Array[Transform3D] = []
	# 1. South Harbor Spur seaward armor at SE Breakwater tip (x in [322..358], z = 124.8 & 126.2 -> strictly West of water gap x = 362.0)
	for ix in range(322, 360, 4):
		var xf := float(ix)
		var b := Basis.from_euler(Vector3(cos(xf) * 0.3, xf * 0.8, sin(xf) * 0.3))
		xforms.append(Transform3D(b, Vector3(xf, 1.10, 124.8)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.4), Vector3(xf + 1.5, 0.25, 126.2)))
	# 2. North shoulder armor at Zone B Apron NE corner (x in [346..358], z = -15.6 & -17.0 -> strictly West of water gap x = 362.0)
	for ix in range(346, 359, 4):
		var xf := float(ix)
		var b := Basis.from_euler(Vector3(sin(xf) * 0.28, xf * 0.65, cos(xf) * 0.28))
		xforms.append(Transform3D(b, Vector3(xf, 1.08, -15.6)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.25), Vector3(xf + 1.4, 0.22, -17.0)))
	# 3. Relocated Outer Frigate Pier North tip protective wrap (x in [404..416], z = -12.0 & -13.6 -> clear of water gap & East berth x >= 420)
	for ix in range(404, 417, 4):
		var xf := float(ix)
		var b := Basis.from_euler(Vector3(cos(xf) * 0.28, xf * 0.85, sin(xf) * 0.28))
		xforms.append(Transform3D(b, Vector3(xf, 1.08, -12.0)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.35), Vector3(xf + 1.4, 0.22, -13.6)))
	# 4. Relocated Outer Frigate Pier South tip protective wrap (x in [404..416], z = 151.8 & 153.2 -> clear of water gap & East berth x >= 420)
	for ix in range(404, 417, 4):
		var xf := float(ix)
		var b := Basis.from_euler(Vector3(cos(xf) * 0.28, xf * 0.75, sin(xf) * 0.28))
		xforms.append(Transform3D(b, Vector3(xf, 1.05, 151.8)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.3), Vector3(xf + 1.4, 0.22, 153.2)))
	WorldBuilderUtils.create_multimesh(self, "SEBreakwaterTetrapods", tetra, xforms, false, 520.0)


# ==============================================================================
# 10. FLAGSHIP APPROACH TRESTLE [354..402, -10..4] & RELOCATED OUTER FRIGATE PIER [402..420, -10..150]
#     48m x 14m marine trestle + 160m x 18m heavy quay (Y = 2.95m, seabed -5.5m), batched static (~0 extra DC), 0 dynamic lights!
#     Flagship HQ-179 Dinh Tien Hoang berth at (433.0, 0.0, 65.0), yaw = PI (bow facing South).
# ==============================================================================
func _add_pier_rail_segment(parent: Node3D, a: Vector3, b: Vector3, thick: float, mat: Material) -> void:
	var diff := b - a
	var seg_len := diff.length()
	if seg_len < 0.02:
		return
	var mi := WorldBuilderUtils.add_box(parent, (a + b) * 0.5, Vector3(thick, thick, seg_len), mat, false, false)
	var dir := diff / seg_len
	var up_ref := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_ax := up_ref.cross(dir).normalized()
	var y_ax := dir.cross(x_ax).normalized()
	mi.basis = Basis(x_ax, y_ax, dir)


func _build_outer_frigate_pier() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y # 2.85m (Zone B Apron)
	var fy := 2.95                       # Outer Deepwater Frigate Pier & Approach Trestle top deck
	var seabed_y := -5.50
	var pier_h := fy - seabed_y          # 8.45m solid concrete caisson down to seabed
	var pier_cy := fy - pier_h * 0.5     # -1.275m

	var m_conc := WorldBuilderUtils.get_mat("pier_concrete")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	var m_cb := WorldBuilderUtils.get_mat("crane_blue")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_green_beacon := WorldBuilderUtils.get_mat("beacon_green")

	var pier := Node3D.new()
	pier.name = "OuterFrigatePierComplex"
	add_child(pier)

	# 10a. Relocated Heavy Concrete Pier Caisson: x in [402.0..420.0], z in [-10.0..150.0] (160m x 18m, top Y = 2.95m)
	WorldBuilderUtils.add_box(pier, Vector3(411.0, pier_cy, 70.0), Vector3(18.0, pier_h, 160.0), m_conc, true, false, "OuterFrigatePier")

	# 10b. FlagshipApproachTrestle connecting Zone B East [354.0..402.0, -10.0..+4.0] (48m x 14m, center Z = -3.0)
	# Smooth ramp Y = 2.85 -> 2.95m over X = 354..362, flat marine bridge deck Y = 2.95m over X = 362..402!
	var conn_h := (py - 0.01) - seabed_y
	WorldBuilderUtils.add_box(pier, Vector3(358.0, seabed_y + conn_h * 0.5, -3.0), Vector3(8.0, conn_h, 14.0), m_dark, true, false, "FrigatePierAccessBase")
	WorldBuilderUtils.add_ramp(pier, Vector3(354.0, py, -3.0), Vector3(362.0, fy - 0.002, -3.0), 13.8, m_conc, 0.34)
	# Subtle yellow roadway edge stripes sloped 1:1 along the 0.10m ramp rise (x in [354.2..361.8], z = -8.8 & +2.8)
	var ramp_mid_y := (py + fy) * 0.5 + 0.012
	var ramp_tilt := atan2(fy - py, 8.0)
	var stripe_n := WorldBuilderUtils.add_box(pier, Vector3(358.0, ramp_mid_y, -8.8), Vector3(7.6, 0.024, 0.24), m_yellow, false, false)
	stripe_n.rotation.z = ramp_tilt
	var stripe_s := WorldBuilderUtils.add_box(pier, Vector3(358.0, ramp_mid_y, 2.8), Vector3(7.6, 0.024, 0.24), m_yellow, false, false)
	stripe_s.rotation.z = ramp_tilt

	# Flat Elevated Trestle Deck Slab: X in [362.0..402.0], Z in [-10.0..+4.0] (40m x 14m, top Y = 2.95m, smooth Jeep/walk collider!)
	WorldBuilderUtils.add_box(pier, Vector3(382.0, fy - 0.30, -3.0), Vector3(40.0, 0.60, 14.0), m_conc, true, false, "FlagshipApproachTrestle")
	# Twin longitudinal reinforced-concrete edge box girders beneath flat trestle span
	WorldBuilderUtils.add_box(pier, Vector3(382.0, fy - 0.95, -9.15), Vector3(40.0, 0.70, 0.90), m_dark, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(382.0, fy - 0.95, 3.15), Vector3(40.0, 0.70, 0.90), m_dark, false, false)
	# 4 Marine Pile Bents grounded to seabed (-5.5m) across the 40m open water gap [362..402]
	var pile_h := (fy - 1.30) - seabed_y # 7.15m from seabed -5.50 to cap soffit +1.65
	var pile_cy := seabed_y + pile_h * 0.5
	for bx: float in [368.0, 377.5, 387.0, 396.5]:
		WorldBuilderUtils.add_box(pier, Vector3(bx, fy - 0.96, -3.0), Vector3(1.28, 0.72, 13.4), m_dark, false, false)
		for pz: float in [-8.2, -3.0, 2.2]:
			WorldBuilderUtils.add_cylinder(pier, Vector3(bx, pile_cy, pz), 0.62, 0.66, pile_h, m_dark, false, false, 10)
	# Flat Trestle Roadway Striping (11.6m clear driving width between yellow edges + dashed centerline)
	WorldBuilderUtils.add_box(pier, Vector3(382.0, fy + 0.012, -8.8), Vector3(40.0, 0.024, 0.24), m_yellow, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(382.0, fy + 0.012, 2.8), Vector3(40.0, 0.024, 0.24), m_yellow, false, false)
	for dx_mark: float in [365.5, 372.5, 379.5, 386.5, 393.5, 399.5]:
		WorldBuilderUtils.add_box(pier, Vector3(dx_mark, fy + 0.012, -3.0), Vector3(3.4, 0.024, 0.18), m_white, false, false)
	# Trestle Side Concrete Curbs, Steel/Yellow Safety Guardrails & Static Edge Colliders (Z = -9.80 & +3.80)
	for edge_z: float in [-9.78, 3.78]:
		# Ramp-section sloped curb + guardrail (X in [354.3..362.0])
		var r_curb := WorldBuilderUtils.add_box(pier, Vector3(358.15, ramp_mid_y + 0.09, edge_z), Vector3(7.7, 0.20, 0.38), m_yellow, true, false)
		r_curb.rotation.z = ramp_tilt
		for rpi in range(3):
			var ru := float(rpi) / 2.0
			var rpx := lerpf(354.6, 361.8, ru)
			var rpy := lerpf(py, fy, ru)
			WorldBuilderUtils.add_box(pier, Vector3(rpx, rpy + 0.56, edge_z), Vector3(0.09, 1.04, 0.09), m_steel, false, false)
		_add_pier_rail_segment(pier, Vector3(354.6, py + 1.04, edge_z), Vector3(362.0, fy + 1.04, edge_z), 0.075, m_yellow)
		_add_pier_rail_segment(pier, Vector3(354.6, py + 0.56, edge_z), Vector3(362.0, fy + 0.56, edge_z), 0.055, m_steel)
		# Flat-deck concrete safety curb + open steel/yellow guardrail + invisible static rail barrier (X in [362.0..401.8])
		WorldBuilderUtils.add_box(pier, Vector3(381.9, fy + 0.10, edge_z), Vector3(39.8, 0.20, 0.38), m_yellow, true, false)
		var guard_sb := StaticBody3D.new()
		guard_sb.name = "TrestleGuardCollider"
		guard_sb.collision_layer = 1
		guard_sb.collision_mask = 0
		guard_sb.position = Vector3(381.9, fy + 0.62, edge_z)
		var guard_col := CollisionShape3D.new()
		var guard_sh := BoxShape3D.new()
		guard_sh.size = Vector3(39.8, 0.92, 0.28)
		guard_col.shape = guard_sh
		guard_sb.add_child(guard_col)
		pier.add_child(guard_sb)
		WorldBuilderUtils.add_box(pier, Vector3(381.9, fy + 1.04, edge_z), Vector3(39.8, 0.075, 0.075), m_yellow, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(381.9, fy + 0.56, edge_z), Vector3(39.8, 0.055, 0.055), m_steel, false, false)
		for tx in range(364, 402, 4):
			WorldBuilderUtils.add_box(pier, Vector3(float(tx), fy + 0.56, edge_z), Vector3(0.09, 1.04, 0.09), m_steel, false, false)
	# 4 Emissive Naval Pole Lamps along Trestle North Curb (Z = -9.28, reusing _pier_lamp_bulb_mat, 0 Dynamic Lights!)
	for tlx: float in [365.0, 376.5, 388.0, 399.5]:
		WorldBuilderUtils.add_box(pier, Vector3(tlx, fy + 0.18, -9.28), Vector3(0.52, 0.36, 0.52), m_dark, false, false)
		WorldBuilderUtils.add_cylinder(pier, Vector3(tlx, fy + 3.45, -9.28), 0.085, 0.14, 6.50, m_steel, false, false, 8)
		var t_arm := WorldBuilderUtils.add_box(pier, Vector3(tlx, fy + 6.72, -8.72), Vector3(0.12, 0.10, 1.16), m_steel, false, false)
		t_arm.rotation.x = -0.12
		WorldBuilderUtils.add_box(pier, Vector3(tlx, fy + 6.76, -8.18), Vector3(0.42, 0.16, 0.68), m_dark, false, false)
		if _pier_lamp_bulb_mat != null:
			WorldBuilderUtils.add_box(pier, Vector3(tlx, fy + 6.66, -8.18), Vector3(0.34, 0.06, 0.58), _pier_lamp_bulb_mat, false, false)
	# Short Zone B East edge safety curb & guardrail closing Z in [4.1..9.1] between Trestle South rail and SE Breakwater ramp
	WorldBuilderUtils.add_box(pier, Vector3(353.82, py + 0.09, 6.6), Vector3(0.36, 0.18, 5.0), m_yellow, true, false)
	for gz: float in [4.3, 6.6, 8.9]:
		WorldBuilderUtils.add_box(pier, Vector3(353.82, py + 0.56, gz), Vector3(0.08, 1.02, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(353.82, py + 1.02, 6.6), Vector3(0.075, 0.075, 4.8), m_yellow, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(353.82, py + 0.56, 6.6), Vector3(0.055, 0.055, 4.8), m_steel, false, false)

	# 10c. Walkable North Ramp linking Zone B Apron (Y = 2.85m) -> SE Breakwater Cap (Y = 3.525m) at x = 352.0, z = 9.0..14.6
	WorldBuilderUtils.add_ramp(pier, Vector3(352.0, py, 9.0), Vector3(352.0, 3.525, 14.6), 3.6, m_conc, 0.34)
	# Solid poured concrete side cheeks under North Breakwater ramp + twin steel/yellow handrails
	for rx: float in [350.14, 353.86]:
		WorldBuilderUtils.add_box(pier, Vector3(rx, py + 0.34, 11.8), Vector3(0.24, 0.68, 5.6), m_dark, false, false)
		for si in range(4):
			var u := float(si) / 3.0
			var pz := lerpf(9.2, 14.4, u)
			var base_y := lerpf(py, 3.525, u)
			WorldBuilderUtils.add_box(pier, Vector3(rx, base_y + 0.52, pz), Vector3(0.08, 1.04, 0.08), m_steel, false, false)
		_add_pier_rail_segment(pier, Vector3(rx, py + 1.02, 9.2), Vector3(rx, 3.525 + 1.02, 14.4), 0.075, m_yellow)
		_add_pier_rail_segment(pier, Vector3(rx, py + 0.54, 9.2), Vector3(rx, 3.525 + 0.54, 14.4), 0.055, m_steel)

	# 10e. Yellow-Painted Deck Safety Striping, Gangway Boarding Zone (419.5, 2.95, 65.0) & Pier Perimeter Safety Curbs
	# Continuous East berthing warning stripe (x = 417.4, z in [-8..148])
	WorldBuilderUtils.add_box(pier, Vector3(417.4, fy + 0.012, 70.0), Vector3(0.32, 0.024, 156.0), m_yellow, false, false)
	# Subtle East quay coping trim (leaves z in [58..72] completely flush & open for HQ-179 gangway boarding at (419.5, 2.95, 65.0)!)
	WorldBuilderUtils.add_box(pier, Vector3(419.82, fy + 0.025, 24.0), Vector3(0.36, 0.05, 68.0), m_yellow, false, false)   # z in [-10..58]
	WorldBuilderUtils.add_box(pier, Vector3(419.82, fy + 0.025, 111.0), Vector3(0.36, 0.05, 78.0), m_yellow, false, false)  # z in [72..150]
	# Crisp yellow boarding-apron box outline framing HQ-179 gangway zone (x in [413.8..419.7], z in [59.0..71.0])
	WorldBuilderUtils.add_box(pier, Vector3(416.75, fy + 0.012, 59.0), Vector3(5.9, 0.024, 0.24), m_yellow, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(416.75, fy + 0.012, 71.0), Vector3(5.9, 0.024, 0.24), m_yellow, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(413.85, fy + 0.012, 65.0), Vector3(0.24, 0.024, 12.2), m_yellow, false, false)

	# Low concrete safety curbs & steel/yellow guardrails along North end (z=-9.78), South end (z=149.78) & West edge (x=402.22, z in [4.2..149.6])
	WorldBuilderUtils.add_box(pier, Vector3(410.8, fy + 0.09, -9.78), Vector3(17.6, 0.18, 0.42), m_yellow, true, false)
	WorldBuilderUtils.add_box(pier, Vector3(410.8, fy + 0.09, 149.78), Vector3(17.6, 0.18, 0.42), m_yellow, true, false)
	WorldBuilderUtils.add_box(pier, Vector3(402.22, fy + 0.09, 76.9), Vector3(0.42, 0.18, 145.4), m_yellow, true, false)
	for end_z: float in [-9.65, 149.65]:
		for px: float in [403.6, 407.0, 410.4, 413.8, 417.2]:
			WorldBuilderUtils.add_box(pier, Vector3(px, fy + 0.56, end_z), Vector3(0.11, 1.02, 0.11), m_steel, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(410.4, fy + 1.02, end_z), Vector3(13.7, 0.075, 0.075), m_yellow, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(410.4, fy + 0.56, end_z), Vector3(13.7, 0.055, 0.055), m_steel, false, false)
	# Continuous West safety guardrail facing the 40m open water gap (z in [4.4..149.4], leaving trestle mouth [-10..4] open!)
	for wz in range(6, 150, 6):
		WorldBuilderUtils.add_box(pier, Vector3(402.24, fy + 0.56, float(wz)), Vector3(0.09, 1.02, 0.09), m_steel, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(402.24, fy + 1.02, 76.9), Vector3(0.075, 0.075, 145.0), m_yellow, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(402.24, fy + 0.56, 76.9), Vector3(0.055, 0.055, 145.0), m_steel, false, false)

	# 10f. 6 Heavy Yellow/Black Cast-Iron Double-Bitt Bollards along East Berthing Edge (x = 418.80, z = 15, 35, 55, 75, 95, 115)
	# Exact 20m open boarding zone [55..75] centered on HQ-179 gangway (419.5, 2.95, 65.0) & 1:1 with 6 HQ-179 mooring hawsers!
	var bol_zs: Array[float] = [15.0, 35.0, 55.0, 75.0, 95.0, 115.0]
	for bz: float in bol_zs:
		WorldBuilderUtils.add_box(pier, Vector3(418.80, fy + 0.06, bz), Vector3(0.76, 0.12, 1.66), m_rubber, false, false)
		for off_z: float in [-0.42, 0.42]:
			WorldBuilderUtils.add_cylinder(pier, Vector3(418.80, fy + 0.44, bz + off_z), 0.19, 0.22, 0.66, m_yellow, false, false, 10)
			WorldBuilderUtils.add_cylinder(pier, Vector3(418.80, fy + 0.78, bz + off_z), 0.24, 0.24, 0.08, m_rubber, false, false, 10)
		WorldBuilderUtils.add_box(pier, Vector3(418.80, fy + 0.44, bz), Vector3(0.16, 0.14, 0.88), m_rubber, false, false)

	# 10g. Large Black Marine Rubber Panel Fenders along East Berthing Face (x = 420.38, z = 5..145)
	for fz in range(5, 146, 10):
		var fzf := float(fz)
		WorldBuilderUtils.add_box(pier, Vector3(420.06, 1.55, fzf), Vector3(0.14, 2.28, 2.02), m_steel, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(420.38, 1.55, fzf), Vector3(0.68, 2.06, 1.80), m_rubber, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(420.22, 2.66, fzf), Vector3(0.38, 0.14, 1.88), m_yellow, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(420.22, 0.44, fzf), Vector3(0.38, 0.14, 1.88), m_yellow, false, false)

	# 10h. Shore Fuel Bunkering, Fresh Water, Fire Main & 440V Electrical Power Manifolds along West Utility Kerb (x = 403.1)
	# Continuous run z in [8..142] keeping Trestle driveway junction z in [-10..8] wide open for Jeep turning!
	var u_z0 := 8.0
	var u_z1 := 142.0
	var u_z_mid := (u_z0 + u_z1) * 0.5
	var u_z_len := u_z1 - u_z0
	WorldBuilderUtils.add_box(pier, Vector3(403.2, fy + 0.09, u_z_mid), Vector3(2.0, 0.18, u_z_len), m_dark, false, false)
	var p_fuel := WorldBuilderUtils.add_cylinder(pier, Vector3(402.78, fy + 0.46, u_z_mid), 0.085, 0.085, u_z_len - 0.6, m_yellow, false, false, 8)
	p_fuel.rotation.x = PI * 0.5
	var p_water := WorldBuilderUtils.add_cylinder(pier, Vector3(402.78, fy + 0.74, u_z_mid), 0.075, 0.075, u_z_len - 0.6, m_cb, false, false, 8)
	p_water.rotation.x = PI * 0.5
	var p_fire := WorldBuilderUtils.add_cylinder(pier, Vector3(402.78, fy + 1.02, u_z_mid), 0.085, 0.085, u_z_len - 0.6, m_red, false, false, 8)
	p_fire.rotation.x = PI * 0.5
	var st_z := u_z0 + 1.5
	while st_z <= u_z1 - 0.5:
		WorldBuilderUtils.add_box(pier, Vector3(402.78, fy + 0.62, st_z), Vector3(0.28, 1.06, 0.10), m_steel, false, false)
		st_z += 10.0

	# 3 Heavy 440V Shore-Power Switchgear Cabinets & Fuel Bunkering Valve Manifolds (z = 35, 77, 117; x = 403.55)
	for mz: float in [35.0, 77.0, 117.0]:
		# 440V Shore Power Electrical Cabinet
		WorldBuilderUtils.add_box(pier, Vector3(403.55, fy + 1.04, mz - 1.25), Vector3(1.18, 1.72, 2.05), m_steel, true, false)
		WorldBuilderUtils.add_box(pier, Vector3(403.55, fy + 1.94, mz - 1.25), Vector3(1.28, 0.12, 2.15), m_dark, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(404.16, fy + 1.24, mz - 1.25), Vector3(0.06, 0.72, 1.25), m_orange, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(404.16, fy + 0.62, mz - 1.25), Vector3(0.06, 0.36, 1.35), m_dark, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(404.16, fy + 1.72, mz - 1.25), Vector3(0.08, 0.14, 1.90), m_yellow, false, false)
		# Fuel / Water Bunkering Valve Manifold Skid & Coiled Hose Reel
		WorldBuilderUtils.add_box(pier, Vector3(403.55, fy + 0.28, mz + 1.30), Vector3(1.12, 0.20, 2.10), m_dark, true, false)
		WorldBuilderUtils.add_cylinder(pier, Vector3(403.48, fy + 0.78, mz + 0.80), 0.11, 0.11, 0.86, m_yellow, false, false, 8)
		WorldBuilderUtils.add_cylinder(pier, Vector3(403.48, fy + 0.78, mz + 1.30), 0.10, 0.10, 0.86, m_cb, false, false, 8)
		WorldBuilderUtils.add_cylinder(pier, Vector3(403.48, fy + 0.78, mz + 1.80), 0.11, 0.11, 0.86, m_red, false, false, 8)
		for vz: float in [0.80, 1.30, 1.80]:
			WorldBuilderUtils.add_cylinder(pier, Vector3(403.48, fy + 1.24, mz + vz), 0.14, 0.14, 0.06, m_gold, false, false, 8)
			var br := WorldBuilderUtils.add_cylinder(pier, Vector3(403.76, fy + 0.92, mz + vz), 0.06, 0.06, 0.44, m_stainless, false, false, 6)
			br.rotation.z = PI * 0.5
		var hreel := WorldBuilderUtils.add_cylinder(pier, Vector3(403.72, fy + 0.62, mz + 2.55), 0.34, 0.34, 0.22, m_rubber, false, false, 10)
		hreel.rotation.z = PI * 0.5

	# 2 Naval Fire Hydrant & Hose Cabinets along West kerb (z = 52 & z = 104)
	for hz: float in [52.0, 104.0]:
		WorldBuilderUtils.add_box(pier, Vector3(403.62, fy + 0.86, hz), Vector3(0.68, 1.36, 0.96), m_red, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(403.98, fy + 1.18, hz), Vector3(0.04, 0.16, 0.82), m_white, false, false)

	# 10i. Flagship Berth Identification Signboards & Grounded Stern/Bow Alignment Markers (0 emojis!)
	# Main berth plaque on West kerb facing East directly across HQ-179 boarding zone (z = 65.0; frame bottom = fy+2.40 -> post top = fy+2.42)
	for sp_z: float in [62.8, 67.2]:
		WorldBuilderUtils.add_cylinder(pier, Vector3(404.35, fy + 1.21, sp_z), 0.085, 0.095, 2.42, m_steel, false, false, 8)
	_add_text_signboard(pier, Vector3(404.35, fy + 3.05, 65.0), Vector2(6.2, 1.12), "CẦU CẢNG KỲ HẠM HQ-179", PI * 0.5, Color(0.10, 0.24, 0.44), Color(0.98, 0.92, 0.38), 76, 0.0056, true, 0.14, 145.0)
	# Pierhead entrance signboard mounted cleanly on North rail line (x = 410.4, z = -9.35; frame bottom = fy+2.38 -> post top = fy+2.40)
	for ep_x: float in [408.6, 412.2]:
		WorldBuilderUtils.add_cylinder(pier, Vector3(ep_x, fy + 1.20, -9.35), 0.08, 0.09, 2.40, m_steel, false, false, 8)
	_add_text_signboard(pier, Vector3(410.4, fy + 2.95, -9.35), Vector2(5.2, 0.96), "BẾN KỲ HẠM · HQ-179", 0.0, Color(0.10, 0.24, 0.44), Color(0.98, 0.96, 0.90), 72, 0.0048, true, 0.12, 130.0)
	# Grounded Stern (z = 15.0) / Bow (z = 123.0) berth alignment marker posts along West kerb (clear of lamps & cabinets!)
	for am_z: float in [15.0, 123.0]:
		WorldBuilderUtils.add_cylinder(pier, Vector3(404.15, fy + 0.80, am_z), 0.05, 0.06, 1.60, m_steel, false, false, 8)
		WorldBuilderUtils.add_box(pier, Vector3(404.22, fy + 1.32, am_z), Vector3(0.08, 0.72, 0.52), m_white, false, false)
		WorldBuilderUtils.add_box(pier, Vector3(404.27, fy + 1.32, am_z), Vector3(0.04, 0.22, 0.46), m_red, false, false)

	# 10j. 7 Emissive Naval Pier Light Poles along West Edge (x = 404.2, reusing _pier_lamp_bulb_mat, 0 Dynamic Lights!)
	# All 7 poles strictly clear of Trestle driveway [-8..8], Signboard [62..68], Cabinets [32..38, 74..80, 114..120] & Hydrants!
	var lamp_zs: Array[float] = [-8.6, 22.0, 44.0, 71.0, 92.0, 110.0, 138.0]
	for lz: float in lamp_zs:
		WorldBuilderUtils.add_box(pier, Vector3(404.2, fy + 0.18, lz), Vector3(0.56, 0.36, 0.56), m_dark, false, false)
		WorldBuilderUtils.add_cylinder(pier, Vector3(404.2, fy + 3.45, lz), 0.085, 0.145, 6.50, m_steel, false, false, 8)
		var arm := WorldBuilderUtils.add_box(pier, Vector3(404.72, fy + 6.72, lz), Vector3(1.18, 0.10, 0.12), m_steel, false, false)
		arm.rotation.z = 0.12
		WorldBuilderUtils.add_box(pier, Vector3(405.24, fy + 6.76, lz), Vector3(0.68, 0.16, 0.42), m_dark, false, false)
		if _pier_lamp_bulb_mat != null:
			WorldBuilderUtils.add_box(pier, Vector3(405.24, fy + 6.66, lz), Vector3(0.58, 0.06, 0.34), _pier_lamp_bulb_mat, false, false)

	# 10k. Green Port-Side Navigation Beacon Post at South Pierhead (411.0, 2.95, 148.5) (Emissive Green, 0 Dynamic Lights!)
	WorldBuilderUtils.add_cylinder(pier, Vector3(411.0, fy + 0.35, 148.5), 0.62, 0.72, 0.70, m_dark, true, false, 10)
	WorldBuilderUtils.add_cylinder(pier, Vector3(411.0, fy + 2.55, 148.5), 0.28, 0.38, 3.80, m_white, true, false, 10)
	WorldBuilderUtils.add_cylinder(pier, Vector3(411.0, fy + 2.55, 148.5), 0.35, 0.36, 0.42, m_green_beacon, false, false, 10)
	WorldBuilderUtils.add_cylinder(pier, Vector3(411.0, fy + 4.52, 148.5), 0.54, 0.54, 0.12, m_steel, false, false, 10)
	WorldBuilderUtils.add_cylinder(pier, Vector3(411.0, fy + 4.92, 148.5), 0.28, 0.28, 0.64, m_green_beacon, false, false, 10)
	WorldBuilderUtils.add_cylinder(pier, Vector3(411.0, fy + 5.30, 148.5), 0.08, 0.32, 0.18, m_steel, false, false, 8)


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
