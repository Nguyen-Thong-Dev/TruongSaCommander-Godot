extends Node3D
class_name FSOTanker

## V14.0.0 Offshore Floating Storage & Offloading Vessel "FSO TRUONG SA-01"
## Position: World (550.0, 0.0, 2710.0), yaw = 0.28 | SPM CALM Buoy: World (475.0, 0.0, 2690.0)
## Floating Offloading Hose: Rig East Manifold (238, 0, 2626) -> SPM (475, 0, 2690) -> FSO Bow.
##
## Exterior-only AAA Metal iOS 30/60 FPS Guardrails (<= 8 DC close-up, 0 DC on Truong Sa Lon > 2.4 km):
## - 1) FSO_Tier2_MacroHullMesh (vis_end = 2400m): 20-station lofted double-hull tanker (115m x 21m)
##      with protruding bulbous bow, flared wave-breaking forecastle, dark red anti-fouling bottom,
##      white trim band, dark ocean-navy topsides, brick-red cargo deck, 5-tier aft superstructure,
##      2 bridge wings, and PetroVietnam yellow-blue funnel.
## - 2) FSO_Tier1_DeckPipingAndDetails (vis_end = 2000m): 2 steel lattice hose-handling cranes,
##      elevated full-length central catwalk, central pipe manifold assembly, tank vents/valves,
##      tank access ladders, exterior staircases, white safety railings, framed dark bridge/cabin glass,
##      bow anchor winches/hawsepipes/anchors, SATCOM dome & radar mast, orange free-fall lifeboat on
##      angled stern ramp, port rescue boat on gravity davit, and stern helideck perimeter safety net.
## - 3) FSO_Tier1_LiveryAtlas (vis_end = 2000m, TRANSPARENCY_ALPHA_SCISSOR, 0 Label3D): 1-DC procedural
##      512x512 Lanczos atlas carrying "FSO TRUONG SA-01", "PETROVIETNAM" (hull flanks & stern),
##      Vietnam national flags on yellow-blue funnel, Plimsoll draft marks, and stern helideck 'H'.
## - 4) FSO_Tier1_EmissivesAndNav (vis_end = 2000m, unshaded): nav lights & deck work lamps (0 dynamic lights).
## - 5) FSO_Tier1_TankLevelBars (vis_end = 2000m): live dual cargo bar synced to OilGasManager.fso_cargo_pct.
## - 6) FSO_Tier1_SPMAndFloatingHose (vis_end = 2000m): yellow SPM CALM buoy at (475, 0, 2690) + orange floating hose Rig->SPM->FSO.
## - 7) FSO_Tier1_MooringHawser (vis_end = 2000m): dynamic hawser tracking live FSO draft, heave & pitch.
## - 8) FSORadarBar (vis_end = 1200m): rotating X-band radar scanner atop bridge mast.

const FSO_POS := Vector3(550.0, 0.0, 2710.0)
const FSO_YAW: float = 0.28
const FSO_SPM_POS := Vector3(475.0, 0.0, 2690.0)
const RIG_EAST_MANIFOLD_POS := Vector3(238.0, 0.0, 2626.0)

const HULL_LENGTH: float = 115.0
const HULL_HALF_LEN: float = 57.5
const HULL_BEAM: float = 21.0
const HULL_HALF_BEAM: float = 10.5

const MACRO_VIS_END: float = 2400.0
const TIER1_VIS_END: float = 2000.0
const WAVE_ACTIVE_DIST_SQ: float = 2400.0 * 2400.0
const WAVE_THROTTLE_DIST_SQ: float = 1100.0 * 1100.0

const STERN_TANDEM_LOCAL := Vector3(0.0, 5.20, 57.20)

var _vessel_pivot: Node3D = null
var _hull_tilt_pivot: Node3D = null
var _radar_pivot: Node3D = null
var _tank_bars_mi: MeshInstance3D = null
var _tank_bar_mat: StandardMaterial3D = null
var _hawser_mi: MeshInstance3D = null
var _hawser_mat: StandardMaterial3D = null
var _livery_mi: MeshInstance3D = null
var _livery_mat: StandardMaterial3D = null
var _livery_tex: ImageTexture = null
var _mesh_refs: Array[MeshInstance3D] = []

var _game_state: Node = null
var _ocean_physics: Node = null
var _oil_mgr: Node = null

var _anim_t: float = 0.0
var _wave_accum: float = 0.0
var _cur_draft_y: float = 0.25
var _cur_heave_y: float = 0.0
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _last_cargo_pct: float = -1.0
var _last_offloading: bool = false


func _ready() -> void:
	add_to_group("fso_tanker")
	set_meta("no_batch", true)
	if position.is_zero_approx():
		position = FSO_POS

	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_oil_mgr = get_node_or_null("/root/OilGasManager")

	_vessel_pivot = Node3D.new()
	_vessel_pivot.name = "FSOVesselPivot"
	_vessel_pivot.rotation.y = FSO_YAW
	add_child(_vessel_pivot)

	_hull_tilt_pivot = Node3D.new()
	_hull_tilt_pivot.name = "FSOHullTiltPivot"
	_hull_tilt_pivot.rotation_order = EULER_ORDER_YXZ
	_vessel_pivot.add_child(_hull_tilt_pivot)

	_build_fso_hull_and_details()
	_build_livery_atlas_mesh()
	_build_live_tank_level_bars()
	_build_spm_buoy_and_floating_hose()
	_build_colliders()

	_sync_cargo_visuals(true, 0.016)


func _exit_tree() -> void:
	for mi: MeshInstance3D in _mesh_refs:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			mi.mesh = null
	_mesh_refs.clear()
	if _livery_mat != null:
		_livery_mat.albedo_texture = null
	_livery_mi = null
	_livery_mat = null
	_livery_tex = null
	_tank_bars_mi = null
	_tank_bar_mat = null
	_hawser_mi = null
	_hawser_mat = null
	_radar_pivot = null
	_hull_tilt_pivot = null
	_vessel_pivot = null
	_game_state = null
	_ocean_physics = null
	_oil_mgr = null


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt := minf(delta, 0.08)
	_anim_t += dt

	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var dist_sq := INF
	if cam != null and is_instance_valid(cam):
		dist_sq = cam.global_position.distance_squared_to(global_position)

	# Skip wave physics, radar spin & detail animation cleanly past 2400m (zero CPU cost on Truong Sa Island)
	if dist_sq > WAVE_ACTIVE_DIST_SQ:
		return

	if dist_sq > WAVE_THROTTLE_DIST_SQ:
		_wave_accum += dt
		if _wave_accum < 0.10:
			return
		dt = _wave_accum
		_wave_accum = 0.0

	if _radar_pivot != null:
		_radar_pivot.rotation.y = wrapf(_radar_pivot.rotation.y + dt * 1.45, -PI, PI)

	_sync_cargo_visuals(false, dt)
	_update_gentle_wave_motion(dt)


# ==============================================================================
# PUBLIC API
# ==============================================================================
func get_world_pos() -> Vector3:
	return global_position


func get_fso_yaw() -> float:
	if _vessel_pivot != null and is_instance_valid(_vessel_pivot):
		return rotation.y + _vessel_pivot.rotation.y
	return rotation.y + FSO_YAW


func get_spm_world_pos() -> Vector3:
	return global_position + (FSO_SPM_POS - FSO_POS)


func get_stern_tandem_point() -> Vector3:
	if is_inside_tree() and _hull_tilt_pivot != null and is_instance_valid(_hull_tilt_pivot):
		return _hull_tilt_pivot.to_global(STERN_TANDEM_LOCAL)
	var stern_dir := Vector3(sin(FSO_YAW), 0.0, cos(FSO_YAW))
	var base_p := global_position if is_inside_tree() else FSO_POS
	return base_p + stern_dir * STERN_TANDEM_LOCAL.z + Vector3(0.0, _cur_draft_y + STERN_TANDEM_LOCAL.y, 0.0)


func get_draw_call_estimate() -> Dictionary:
	return {
		"tier2_horizon_dc": 1, # FSO_Tier2_MacroHullMesh (vis_end = 2400m)
		"tier1_detail_dc": 7,  # DeckPiping + LiveryAtlas + Emissives + TankBars + SPMAndHose + DynamicHawser + Radar = 8 DC max
	}


# ==============================================================================
# 1. 115m x 21m SMOOTH LOFTED FSO TANKER + 5-TIER SUPERSTRUCTURE + DECK DETAILS
# ==============================================================================
func _build_fso_hull_and_details() -> void:
	var st_t2 := SurfaceTool.new()
	st_t2.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_deck := SurfaceTool.new()
	st_t1_deck.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_nav := SurfaceTool.new()
	st_t1_nav.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Calibrated AgX matte marine palette
	var c_hull_red     := Color(0.50, 0.13, 0.10) # Dark red anti-fouling lower hull
	var c_hull_navy    := Color(0.11, 0.16, 0.23) # Dark grey / ocean-navy hull topsides
	var c_white_trim   := Color(0.90, 0.91, 0.90) # Crisp white waterline & sheer trim lines
	var c_deck_brick   := Color(0.54, 0.21, 0.14) # Technical brick-red cargo deck
	var c_tank_red     := Color(0.61, 0.24, 0.16) # Raised cargo tank trunk plating
	var c_accom_white  := Color(0.91, 0.92, 0.91) # Ivory-white 5-tier accommodation tower
	var c_accom_shade  := Color(0.81, 0.83, 0.84) # Subtle bulkhead shadow & stair landings
	var c_win_frame    := Color(0.14, 0.17, 0.21) # Charcoal window frames & mullions
	var c_bridge_glass := Color(0.08, 0.19, 0.30) # Deep tinted marine glass
	var c_pv_blue      := Color(0.08, 0.24, 0.50) # PetroVietnam corporate funnel blue
	var c_pv_yellow    := Color(0.95, 0.77, 0.10) # PetroVietnam corporate funnel yellow
	var c_funnel_dark  := Color(0.11, 0.13, 0.16) # Funnel cap, exhaust stacks & winches
	var c_steel_dark   := Color(0.19, 0.22, 0.26) # Anchors, hawsepipes, bitts, manifold bases
	var c_pipe_silver  := Color(0.72, 0.76, 0.80) # Galvanized catwalk, inert gas & fire pipes
	var c_pipe_yel     := Color(0.92, 0.74, 0.12) # Crude oil headers, safety rails & valves
	var c_crane_org    := Color(0.93, 0.42, 0.08) # Hose-handling lattice cranes
	var c_lifeboat_org := Color(0.96, 0.34, 0.06) # Free-fall lifeboat & rescue boat
	var c_heli_pad     := Color(0.16, 0.36, 0.25) # Stern helideck anti-slip deck base
	var c_heli_net     := Color(0.28, 0.32, 0.36) # Helideck perimeter safety net framing
	var c_brass        := Color(0.66, 0.52, 0.22) # Stern bronze propeller
	var c_nav_red      := Color(1.00, 0.18, 0.14)
	var c_nav_grn      := Color(0.16, 1.00, 0.44)
	var c_nav_wht      := Color(1.00, 0.98, 0.86)
	var c_nav_amb      := Color(1.00, 0.76, 0.16)

	# --------------------------------------------------------------------------
	# A. 20-STATION SMOOTH LOFTED TANKER HULL (Z[-57.5..+57.5], Beam 21.0m)
	#    Each station: [z, half_keel, half_bilge, half_wl, half_deck, deck_y]
	# --------------------------------------------------------------------------
	var stations: Array[Array] = [
		[-57.50, 0.06, 0.14, 0.24, 0.48, 6.75], # Raked flared wave-breaking stem tip
		[-55.40, 0.24, 0.85, 1.65, 3.10, 6.62],
		[-52.60, 0.78, 2.20, 3.65, 5.55, 6.42],
		[-49.00, 1.85, 4.10, 5.85, 7.65, 6.12],
		[-44.80, 3.45, 6.20, 7.90, 9.25, 5.65], # Sweeping forecastle sheer down to main deck
		[-40.20, 5.45, 8.20, 9.45, 10.18, 4.90],
		[-35.50, 7.20, 9.65, 10.35, 10.50, 4.50], # Full parallel midbody begins
		[-27.00, 7.95, 10.18, 10.50, 10.50, 4.50],
		[-16.00, 8.15, 10.25, 10.50, 10.50, 4.50],
		[ -4.00, 8.15, 10.25, 10.50, 10.50, 4.50],
		[  8.00, 8.15, 10.25, 10.50, 10.50, 4.50],
		[ 20.00, 8.05, 10.20, 10.50, 10.50, 4.50],
		[ 31.00, 7.60, 9.90, 10.42, 10.50, 4.50], # Aft shoulder taper
		[ 38.00, 6.40, 8.95, 9.95, 10.28, 4.52],
		[ 44.00, 4.75, 7.45, 9.05, 9.78, 4.55],
		[ 49.00, 3.10, 5.55, 7.80, 9.02, 4.58],
		[ 53.00, 1.75, 3.70, 6.20, 8.02, 4.60],
		[ 55.60, 0.95, 2.35, 4.75, 7.05, 4.62],
		[ 57.50, 0.55, 1.55, 3.60, 6.10, 4.64], # Rounded transom stern
	]

	var y_keel := -6.80
	var y_bilge := -4.10
	var y_red_top := 0.28
	var y_boot_top := 0.66

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0: float = s0[0]; var bk0: float = s0[1]; var bb0: float = s0[2]; var bw0: float = s0[3]; var bd0: float = s0[4]; var dy0: float = s0[5]
		var z1: float = s1[0]; var bk1: float = s1[1]; var bb1: float = s1[2]; var bw1: float = s1[3]; var bd1: float = s1[4]; var dy1: float = s1[5]

		var y_trim0 := dy0 - 0.30
		var y_trim1 := dy1 - 0.30
		var b_boot0 := lerpf(bw0, bd0, clampf((y_boot_top - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_boot1 := lerpf(bw1, bd1, clampf((y_boot_top - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))
		var b_tr0 := lerpf(bw0, bd0, clampf((y_trim0 - y_red_top) / maxf(dy0 - y_red_top, 0.2), 0.0, 1.0))
		var b_tr1 := lerpf(bw1, bd1, clampf((y_trim1 - y_red_top) / maxf(dy1 - y_red_top, 0.2), 0.0, 1.0))

		# Flat keel bottom (-Y outward)
		_st_quad(st_t2, Vector3(-bk0, y_keel, z0), Vector3(-bk1, y_keel, z1), Vector3(bk1, y_keel, z1), Vector3(bk0, y_keel, z0), c_hull_red)

		# Starboard (+X) curved strakes: keel -> bilge -> red waterline -> white boot -> dark navy -> white sheer trim
		_st_quad(st_t2, Vector3(bk1, y_keel, z1), Vector3(bb1, y_bilge, z1), Vector3(bb0, y_bilge, z0), Vector3(bk0, y_keel, z0), c_hull_red)
		_st_quad(st_t2, Vector3(bb1, y_bilge, z1), Vector3(bw1, y_red_top, z1), Vector3(bw0, y_red_top, z0), Vector3(bb0, y_bilge, z0), c_hull_red)
		_st_quad(st_t2, Vector3(bw1, y_red_top, z1), Vector3(b_boot1, y_boot_top, z1), Vector3(b_boot0, y_boot_top, z0), Vector3(bw0, y_red_top, z0), c_white_trim)
		_st_quad(st_t2, Vector3(b_boot1, y_boot_top, z1), Vector3(b_tr1, y_trim1, z1), Vector3(b_tr0, y_trim0, z0), Vector3(b_boot0, y_boot_top, z0), c_hull_navy)
		_st_quad(st_t2, Vector3(b_tr1, y_trim1, z1), Vector3(bd1, dy1, z1), Vector3(bd0, dy0, z0), Vector3(b_tr0, y_trim0, z0), c_white_trim)

		# Port (-X) curved strakes
		_st_quad(st_t2, Vector3(-bk0, y_keel, z0), Vector3(-bb0, y_bilge, z0), Vector3(-bb1, y_bilge, z1), Vector3(-bk1, y_keel, z1), c_hull_red)
		_st_quad(st_t2, Vector3(-bb0, y_bilge, z0), Vector3(-bw0, y_red_top, z0), Vector3(-bw1, y_red_top, z1), Vector3(-bb1, y_bilge, z1), c_hull_red)
		_st_quad(st_t2, Vector3(-bw0, y_red_top, z0), Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_boot1, y_boot_top, z1), Vector3(-bw1, y_red_top, z1), c_white_trim)
		_st_quad(st_t2, Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_tr0, y_trim0, z0), Vector3(-b_tr1, y_trim1, z1), Vector3(-b_boot1, y_boot_top, z1), c_hull_navy)
		_st_quad(st_t2, Vector3(-b_tr0, y_trim0, z0), Vector3(-bd0, dy0, z0), Vector3(-bd1, dy1, z1), Vector3(-b_tr1, y_trim1, z1), c_white_trim)

		# Technical brick-red main cargo deck plating
		_st_quad(st_t2, Vector3(-bd0, dy0, z0), Vector3(bd0, dy0, z0), Vector3(bd1, dy1, z1), Vector3(-bd1, dy1, z1), c_deck_brick)

		# Flared Forecastle Bulwark around forward bow (Z[-57.5..-40.2]) & Poop Bulwark (Z[+49..+57.5])
		if z1 <= -40.0 or z0 >= 49.0:
			var bh := 1.25 if z1 <= -40.0 else 1.00
			_st_quad(st_t2, Vector3(bd1, dy1, z1), Vector3(bd1, dy1 + bh, z1), Vector3(bd0, dy0 + bh, z0), Vector3(bd0, dy0, z0), c_hull_navy)
			_st_quad(st_t2, Vector3(bd0 - 0.16, dy0, z0), Vector3(bd0 - 0.16, dy0 + bh, z0), Vector3(bd1 - 0.16, dy1 + bh, z1), Vector3(bd1 - 0.16, dy1, z1), c_accom_shade)
			_st_quad(st_t2, Vector3(bd0 - 0.18, dy0 + bh, z0), Vector3(bd0 + 0.02, dy0 + bh, z0), Vector3(bd1 + 0.02, dy1 + bh, z1), Vector3(bd1 - 0.18, dy1 + bh, z1), c_white_trim)
			_st_quad(st_t2, Vector3(-bd0, dy0, z0), Vector3(-bd0, dy0 + bh, z0), Vector3(-bd1, dy1 + bh, z1), Vector3(-bd1, dy1, z1), c_hull_navy)
			_st_quad(st_t2, Vector3(-bd1 + 0.16, dy1, z1), Vector3(-bd1 + 0.16, dy1 + bh, z1), Vector3(-bd0 + 0.16, dy0 + bh, z0), Vector3(-bd0 + 0.16, dy0, z0), c_accom_shade)
			_st_quad(st_t2, Vector3(-bd0 - 0.02, dy0 + bh, z0), Vector3(-bd0 + 0.18, dy0 + bh, z0), Vector3(-bd1 + 0.18, dy1 + bh, z1), Vector3(-bd1 - 0.02, dy1 + bh, z1), c_white_trim)

	# Close bow stem (-Z)
	var sf: Array = stations[0]
	var fz: float = sf[0]; var fbk: float = sf[1]; var fbb: float = sf[2]; var fbw: float = sf[3]; var fbd: float = sf[4]; var fdy: float = sf[5]
	_st_quad(st_t2, Vector3(-fbk, y_keel, fz), Vector3(fbk, y_keel, fz), Vector3(fbb, y_bilge, fz), Vector3(-fbb, y_bilge, fz), c_hull_red)
	_st_quad(st_t2, Vector3(-fbb, y_bilge, fz), Vector3(fbb, y_bilge, fz), Vector3(fbw, y_red_top, fz), Vector3(-fbw, y_red_top, fz), c_hull_red)
	_st_quad(st_t2, Vector3(-fbw, y_red_top, fz), Vector3(fbw, y_red_top, fz), Vector3(fbd, fdy + 1.25, fz), Vector3(-fbd, fdy + 1.25, fz), c_hull_navy)

	# Protruding Smooth Red Bulbous Bow (Z = -56.2..-61.2)
	_st_sphere(st_t2, Vector3(0.0, -3.40, -58.20), Vector3(2.15, 2.35, 3.15), c_hull_red, 14, 10)
	_st_cyl(st_t2, Vector3(0.0, -3.40, -55.40), 2.10, 2.25, 4.60, c_hull_red, 12, Vector3(PI * 0.5, 0.0, 0.0))

	# Close transom stern (+Z)
	var sl: Array = stations[stations.size() - 1]
	var lz: float = sl[0]; var lbk: float = sl[1]; var lbb: float = sl[2]; var lbw: float = sl[3]; var lbd: float = sl[4]; var ldy: float = sl[5]
	var lb_boot := lerpf(lbw, lbd, clampf((y_boot_top - y_red_top) / maxf(ldy - y_red_top, 0.2), 0.0, 1.0))
	var lb_tr := lerpf(lbw, lbd, clampf((ldy - 0.30 - y_red_top) / maxf(ldy - y_red_top, 0.2), 0.0, 1.0))
	_st_quad(st_t2, Vector3(-lbk, y_keel, lz), Vector3(-lbb, y_bilge, lz), Vector3(lbb, y_bilge, lz), Vector3(lbk, y_keel, lz), c_hull_red)
	_st_quad(st_t2, Vector3(-lbb, y_bilge, lz), Vector3(-lbw, y_red_top, lz), Vector3(lbw, y_red_top, lz), Vector3(lbb, y_bilge, lz), c_hull_red)
	_st_quad(st_t2, Vector3(-lbw, y_red_top, lz), Vector3(-lb_boot, y_boot_top, lz), Vector3(lb_boot, y_boot_top, lz), Vector3(lbw, y_red_top, lz), c_white_trim)
	_st_quad(st_t2, Vector3(-lb_boot, y_boot_top, lz), Vector3(-lb_tr, ldy - 0.30, lz), Vector3(lb_tr, ldy - 0.30, lz), Vector3(lb_boot, y_boot_top, lz), c_hull_navy)
	_st_quad(st_t2, Vector3(-lb_tr, ldy - 0.30, lz), Vector3(-lbd, ldy + 1.00, lz), Vector3(lbd, ldy + 1.00, lz), Vector3(lb_tr, ldy - 0.30, lz), c_hull_navy)
	# Stern skeg, rudder & bronze screw
	_st_box(st_t2, Vector3(0.0, -4.40, 52.8), Vector3(0.75, 4.20, 3.60), c_hull_red)
	_st_cyl(st_t2, Vector3(0.0, -4.85, 49.8), 0.55, 0.40, 1.20, c_brass, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Raised Brick-Red Cargo Oil Tank Trunking (6 crude storage hold bays Z[-34..+26])
	for ti in range(6):
		var tz := -29.5 + float(ti) * 10.2
		_st_box(st_t2, Vector3(0.0, 5.10, tz), Vector3(15.6, 1.20, 8.6), c_tank_red)

	# --------------------------------------------------------------------------
	# B. DETAILED 5-TIER AFT SUPERSTRUCTURE + 2 BRIDGE WINGS + YELLOW-BLUE FUNNEL
	# --------------------------------------------------------------------------
	# Tier 1: Main Deckhouse (Y = 4.50..7.50, Z[+31.2..+49.4])
	_st_box(st_t2, Vector3(0.0, 6.00, 40.3), Vector3(17.2, 3.00, 18.2), c_accom_white)
	# Tier 2: Officer Deck (Y = 7.50..10.30, Z[+32.0..+48.2])
	_st_box(st_t2, Vector3(0.0, 8.90, 40.1), Vector3(15.8, 2.80, 16.2), c_accom_white)
	# Tier 3: Boat / Crew Deck (Y = 10.30..13.10, Z[+32.8..+46.6])
	_st_box(st_t2, Vector3(0.0, 11.70, 39.7), Vector3(14.4, 2.80, 13.8), c_accom_white)
	# Tier 4: Captain / Radio Deck (Y = 13.10..15.80, Z[+33.6..+44.8])
	_st_box(st_t2, Vector3(0.0, 14.45, 39.2), Vector3(13.0, 2.70, 11.2), c_accom_white)
	# Tier 5: Panoramic Navigation Bridge (Y = 15.80..18.70, Z[+34.4..+40.8]) + 2 Cantilevered Bridge Wings!
	_st_box(st_t2, Vector3(0.0, 17.25, 37.6), Vector3(14.8, 2.90, 6.4), c_accom_white)
	# Bridge roof glare visor overhanging forward bridge windows
	_st_box(st_t2, Vector3(0.0, 18.78, 36.8), Vector3(15.4, 0.22, 7.6), c_accom_shade)
	# Port & Starboard Cantilevered Bridge Wings (extending full beam out to X = +/-11.5m!)
	for sx: float in [-1.0, 1.0]:
		_st_box(st_t2, Vector3(sx * 9.35, 16.05, 36.6), Vector3(4.30, 0.50, 3.00), c_accom_white)
		_st_box(st_t2, Vector3(sx * 9.35, 16.75, 35.18), Vector3(4.20, 1.10, 0.18), c_accom_white)
		_st_box(st_t2, Vector3(sx * 11.42, 16.75, 36.6), Vector3(0.18, 1.10, 3.00), c_accom_white)
		_st_beam(st_t2, Vector3(sx * 6.50, 14.30, 36.6), Vector3(sx * 10.60, 15.82, 36.6), 0.24, 0.24, c_accom_shade)
		_st_box(st_t2, Vector3(sx * 10.50, 16.95, 36.4), Vector3(0.80, 0.90, 0.70), c_steel_dark) # Wing control console

	# PetroVietnam Corporate Blue & Yellow Exhaust Funnel Aft of Bridge (Z = +46.4, Y = 13.1..23.2m)
	_st_box(st_t2, Vector3(0.0, 15.40, 46.4), Vector3(4.10, 4.60, 5.80), c_pv_blue)
	_st_box(st_t2, Vector3(0.0, 19.70, 46.5), Vector3(3.90, 4.00, 5.50), c_pv_yellow)
	_st_box(st_t2, Vector3(0.0, 22.15, 46.6), Vector3(3.96, 1.00, 5.56), c_funnel_dark)
	_st_cyl(st_t2, Vector3(-0.85, 23.20, 46.8), 0.44, 0.48, 1.30, c_funnel_dark, 8)
	_st_cyl(st_t2, Vector3( 0.85, 23.20, 46.8), 0.44, 0.48, 1.30, c_funnel_dark, 8)
	# Signature PetroVietnam blue-yellow front stripe on Tier 4 accommodation face
	_st_box(st_t2, Vector3(0.0, 15.55, 33.54), Vector3(13.0, 0.36, 0.10), c_pv_blue)
	_st_box(st_t2, Vector3(0.0, 15.16, 33.54), Vector3(13.0, 0.32, 0.10), c_pv_yellow)

	# Elevated Stern Helideck Structural Platform on 4-Column Steel Truss (X = -1.60, Y = 7.85m, Z = 53.80, R = 4.15m)
	# Clears Tier 1 roof (7.50m), Tier 2 aft bulkhead (Z = 48.2m), stern fairlead (Y <= 6.21m) & starboard lifeboat (X >= 5.52m)!
	var heli_c := Vector3(-1.60, 7.85, 53.80)
	var heli_r := 4.15
	_st_cyl(st_t2, heli_c, heli_r, heli_r, 0.18, c_heli_pad, 20)
	var hc_fl := Vector3(-4.20, 7.64, 51.85)
	var hc_fr := Vector3( 1.85, 7.64, 51.85)
	var hc_al := Vector3(-4.20, 7.64, 55.35)
	var hc_ar := Vector3( 1.85, 7.64, 55.35)
	for col_top: Vector3 in [hc_fl, hc_fr, hc_al, hc_ar]:
		_st_cyl(st_t2, Vector3(col_top.x, 6.18, col_top.z), 0.19, 0.17, 3.20, c_steel_dark, 8)
	_st_beam(st_t2, hc_fl, hc_fr, 0.22, 0.24, c_steel_dark)
	_st_beam(st_t2, hc_al, hc_ar, 0.22, 0.24, c_steel_dark)
	_st_beam(st_t2, hc_fl, hc_al, 0.22, 0.24, c_steel_dark)
	_st_beam(st_t2, hc_fr, hc_ar, 0.22, 0.24, c_steel_dark)
	# Diagonal knee braces under elevated truss deck (all >= Y = 6.45m -> completely clear of stern fairlead & hose!)
	_st_beam(st_t2, Vector3(hc_fl.x, 6.45, hc_fl.z), hc_fl.lerp(hc_fr, 0.35), 0.13, 0.13, c_steel_dark)
	_st_beam(st_t2, Vector3(hc_fr.x, 6.45, hc_fr.z), hc_fr.lerp(hc_fl, 0.35), 0.13, 0.13, c_steel_dark)
	_st_beam(st_t2, Vector3(hc_al.x, 6.45, hc_al.z), hc_al.lerp(hc_ar, 0.35), 0.13, 0.13, c_steel_dark)
	_st_beam(st_t2, Vector3(hc_ar.x, 6.45, hc_ar.z), hc_ar.lerp(hc_al, 0.35), 0.13, 0.13, c_steel_dark)

	# --------------------------------------------------------------------------
	# C. TIER 1 CARGO DECK, PIPING, 2 LATTICE CRANES, STAIRS, RAILINGS, LIFEBOATS
	# --------------------------------------------------------------------------
	# 1. Framed Dark Glass Windows on ALL 5 Superstructure Tiers (front, port, starboard, aft!)
	# Bridge panoramic wrap-around windows (Tier 5, Y = 17.55)
	_add_framed_window_row(st_t1_deck, Vector3(0.0, 17.55, 34.34), 13.4, 1.15, 9, Vector3(0, 0, -1), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3(-7.44, 17.55, 37.60), 5.2, 1.15, 4, Vector3(-1, 0, 0), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3( 7.44, 17.55, 37.60), 5.2, 1.15, 4, Vector3( 1, 0, 0), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3(0.0, 17.55, 40.86), 8.2, 1.05, 5, Vector3(0, 0, 1), c_win_frame, c_bridge_glass)
	# Tier 4 windows (Y = 14.35, Z front 33.54, sides X=+/-6.54)
	_add_framed_window_row(st_t1_deck, Vector3(0.0, 14.35, 33.54), 10.6, 0.82, 7, Vector3(0, 0, -1), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3(-6.54, 14.35, 39.20), 8.4, 0.80, 5, Vector3(-1, 0, 0), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3( 6.54, 14.35, 39.20), 8.4, 0.80, 5, Vector3( 1, 0, 0), c_win_frame, c_bridge_glass)
	# Tier 3 windows (Y = 11.75, Z front 32.74, sides X=+/-7.24)
	_add_framed_window_row(st_t1_deck, Vector3(0.0, 11.75, 32.74), 11.6, 0.82, 7, Vector3(0, 0, -1), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3(-7.24, 11.75, 39.70), 9.6, 0.80, 6, Vector3(-1, 0, 0), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3( 7.24, 11.75, 39.70), 9.6, 0.80, 6, Vector3( 1, 0, 0), c_win_frame, c_bridge_glass)
	# Tier 2 windows (Y = 8.95, Z front 31.94, sides X=+/-7.94 aft of tank bar!)
	_add_framed_window_row(st_t1_deck, Vector3(0.0, 8.95, 31.94), 12.6, 0.82, 8, Vector3(0, 0, -1), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3(-7.94, 8.95, 42.60), 9.4, 0.80, 6, Vector3(-1, 0, 0), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3( 7.94, 8.95, 42.60), 9.4, 0.80, 6, Vector3( 1, 0, 0), c_win_frame, c_bridge_glass)
	# Tier 1 windows (Y = 6.15, Z front 31.14, sides X=+/-8.64 aft of tank bar!)
	_add_framed_window_row(st_t1_deck, Vector3(0.0, 6.15, 31.14), 13.2, 0.82, 8, Vector3(0, 0, -1), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3(-8.64, 6.15, 43.20), 10.2, 0.80, 6, Vector3(-1, 0, 0), c_win_frame, c_bridge_glass)
	_add_framed_window_row(st_t1_deck, Vector3( 8.64, 6.15, 43.20), 10.2, 0.80, 6, Vector3( 1, 0, 0), c_win_frame, c_bridge_glass)

	# Recessed Dark Backing Frames for Live Port & Starboard Cargo Tank-Level Bars on Tier 1/2 (X=+/-8.66, Y=5.4..9.8)
	var c_frame_dk := Color(0.08, 0.10, 0.14)
	_st_box(st_t1_deck, Vector3(-8.66, 7.60, 35.6), Vector3(0.14, 4.40, 1.72), c_frame_dk)
	_st_box(st_t1_deck, Vector3( 8.66, 7.60, 35.6), Vector3(0.14, 4.40, 1.72), c_frame_dk)

	# 2. Exterior Steel Staircases zig-zagging cleanly between all 5 accommodation decks (Port & Stbd)
	for sx: float in [-1.0, 1.0]:
		_add_exterior_stair(st_t1_deck, Vector3(sx * 9.00, 4.55, 34.0), Vector3(sx * 8.35, 7.50, 38.2), c_accom_shade, c_accom_white)
		_add_exterior_stair(st_t1_deck, Vector3(sx * 8.30, 7.50, 39.2), Vector3(sx * 7.60, 10.30, 35.4), c_accom_shade, c_accom_white)
		_add_exterior_stair(st_t1_deck, Vector3(sx * 7.55, 10.30, 35.8), Vector3(sx * 6.90, 13.10, 39.4), c_accom_shade, c_accom_white)
		_add_exterior_stair(st_t1_deck, Vector3(sx * 6.85, 13.10, 39.8), Vector3(sx * 7.65, 15.80, 36.4), c_accom_shade, c_accom_white)

	# 3. White Safety Railings wrapping superstructure walkways, bridge wings, and curved main deck perimeter (0 ocean overhang!)
	var fso_port_rail: Array[Vector3] = []
	var fso_stbd_rail: Array[Vector3] = []
	for rz: float in [-40.2, -35.5, 31.0, 38.0, 44.0, 49.0]:
		var edge_bd_dy := _sample_hull_deck_edge(stations, rz)
		var rx := maxf(edge_bd_dy.x - 0.20, 1.0)
		var ry := edge_bd_dy.y + 0.02
		fso_port_rail.append(Vector3(-rx, ry, rz))
		fso_stbd_rail.append(Vector3( rx, ry, rz))
	_add_railing_run(st_t1_deck, fso_port_rail, 1.05, c_accom_white, 5.5)
	_add_railing_run(st_t1_deck, fso_stbd_rail, 1.05, c_accom_white, 5.5)
	_add_railing_run(st_t1_deck, [Vector3(-8.6, 7.52, 31.3), Vector3(8.6, 7.52, 31.3)], 1.00, c_accom_white, 3.6)
	_add_railing_run(st_t1_deck, [Vector3(-7.9, 10.32, 32.1), Vector3(7.9, 10.32, 32.1)], 1.00, c_accom_white, 3.4)
	_add_railing_run(st_t1_deck, [Vector3(-7.2, 13.12, 32.9), Vector3(7.2, 13.12, 32.9)], 1.00, c_accom_white, 3.2)
	_add_railing_run(st_t1_deck, [Vector3(-6.5, 15.82, 33.7), Vector3(6.5, 15.82, 33.7)], 1.00, c_accom_white, 3.0)
	# Bridge roof & wing aft railings
	_add_railing_run(st_t1_deck, [Vector3(-7.3, 18.90, 34.4), Vector3(7.3, 18.90, 34.4), Vector3(7.3, 18.90, 40.6), Vector3(-7.3, 18.90, 40.6), Vector3(-7.3, 18.90, 34.4)], 1.02, c_accom_white, 3.2)

	# 4. Radar Mast & White SATCOM Dome atop Bridge Roof (Z = 37.8, Y = 18.9..25.6m)
	_st_cyl(st_t1_deck, Vector3(0.0, 21.8, 37.8), 0.36, 0.20, 5.8, c_accom_white, 8)
	_st_beam(st_t1_deck, Vector3(-1.3, 18.9, 38.4), Vector3(0.0, 23.0, 37.8), 0.12, 0.12, c_accom_white)
	_st_beam(st_t1_deck, Vector3( 1.3, 18.9, 38.4), Vector3(0.0, 23.0, 37.8), 0.12, 0.12, c_accom_white)
	_st_box(st_t1_deck, Vector3(0.0, 22.8, 37.8), Vector3(5.2, 0.14, 0.16), c_accom_white)
	_st_box(st_t1_deck, Vector3(0.0, 21.3, 37.8), Vector3(3.6, 0.12, 0.14), c_accom_white)
	# SATCOM radome spheres (main dome on starboard mast deck + secondary dome on port)
	_st_cyl(st_t1_deck, Vector3(3.6, 19.6, 38.2), 0.32, 0.38, 1.4, c_accom_shade, 8)
	_st_sphere(st_t1_deck, Vector3(3.6, 20.9, 38.2), Vector3(0.95, 0.98, 0.95), c_accom_white, 12, 8)
	_st_cyl(st_t1_deck, Vector3(-3.6, 19.5, 38.2), 0.24, 0.28, 1.2, c_accom_shade, 8)
	_st_sphere(st_t1_deck, Vector3(-3.6, 20.5, 38.2), Vector3(0.68, 0.70, 0.68), c_accom_white, 10, 7)

	# 5. Orange Free-Fall Lifeboat on Angled Stern Launch Ramp (Starboard poop overhang X=+6.6, Z=+51.8)
	var ramp_base := Vector3(6.60, 8.20, 49.40)
	var ramp_tip  := Vector3(6.60, 5.20, 55.60)
	_st_beam(st_t1_deck, Vector3(5.85, 8.20, 49.40), Vector3(5.85, 5.20, 55.60), 0.18, 0.22, c_accom_white)
	_st_beam(st_t1_deck, Vector3(7.35, 8.20, 49.40), Vector3(7.35, 5.20, 55.60), 0.18, 0.22, c_accom_white)
	_st_beam(st_t1_deck, Vector3(5.85, 4.65, 50.00), Vector3(5.85, 8.20, 49.40), 0.20, 0.20, c_accom_white)
	_st_beam(st_t1_deck, Vector3(7.35, 4.65, 50.00), Vector3(7.35, 8.20, 49.40), 0.20, 0.20, c_accom_white)
	_st_beam(st_t1_deck, Vector3(5.85, 4.65, 54.40), Vector3(5.85, 5.75, 54.40), 0.18, 0.18, c_accom_white)
	_st_beam(st_t1_deck, Vector3(7.35, 4.65, 54.40), Vector3(7.35, 5.75, 54.40), 0.18, 0.18, c_accom_white)
	# Free-fall enclosed lifeboat hull pitched down 26 deg along launch skid
	var lb_mid := (ramp_base + ramp_tip) * 0.5 + Vector3(0.0, 0.92, 0.0)
	var lb_rot := Vector3(0.45, 0.0, 0.0)
	_st_box(st_t1_deck, lb_mid, Vector3(2.15, 1.35, 5.80), c_lifeboat_org, lb_rot)
	_st_box(st_t1_deck, lb_mid + Vector3(0.0, -0.35, 2.75), Vector3(1.55, 0.95, 1.50), c_lifeboat_org, lb_rot)
	_st_box(st_t1_deck, lb_mid + Vector3(0.0, 0.58, -0.35), Vector3(1.40, 0.45, 2.20), c_bridge_glass, lb_rot)

	# Side Rescue Boat on Gravity Davit (Port Tier 2/3 flank X=-9.25, Z=41.5)
	for dz: float in [-2.15, 2.15]:
		_st_box(st_t1_deck, Vector3(-8.20, 10.60, 41.5 + dz), Vector3(0.24, 2.40, 0.26), c_accom_white)
		_st_beam(st_t1_deck, Vector3(-8.20, 11.70, 41.5 + dz), Vector3(-9.45, 12.20, 41.5 + dz), 0.20, 0.22, c_accom_white)
		_st_cyl(st_t1_deck, Vector3(-9.25, 11.55, 41.5 + dz), 0.04, 0.04, 1.10, c_steel_dark, 5)
	_st_box(st_t1_deck, Vector3(-9.25, 10.72, 41.5), Vector3(1.75, 0.92, 5.20), c_lifeboat_org)
	_st_box(st_t1_deck, Vector3(-9.25, 11.02, 41.5), Vector3(1.92, 0.28, 5.35), c_steel_dark)

	# 6. Stern Helideck Perimeter Safety Net (inner R = 4.15m, outer R = 4.75m -> front edge Z = 49.05m clears Tier 2!)
	var net_segs := 16
	for ns in range(net_segs):
		var a0 := (float(ns) / float(net_segs)) * TAU
		var a1 := (float(ns + 1) / float(net_segs)) * TAU
		var p_in0 := heli_c + Vector3(cos(a0) * heli_r, 0.06, sin(a0) * heli_r)
		var p_in1 := heli_c + Vector3(cos(a1) * heli_r, 0.06, sin(a1) * heli_r)
		var p_out0 := heli_c + Vector3(cos(a0) * 4.75, 0.34, sin(a0) * 4.75)
		var p_out1 := heli_c + Vector3(cos(a1) * 4.75, 0.34, sin(a1) * 4.75)
		_st_beam(st_t1_deck, p_in0, p_out0, 0.06, 0.06, c_heli_net)
		_st_beam(st_t1_deck, p_out0, p_out1, 0.07, 0.07, c_heli_net)
		_st_beam(st_t1_deck, p_in0.lerp(p_out0, 0.5), p_in1.lerp(p_out1, 0.5), 0.05, 0.05, c_heli_net)

	# 7. Bow Forecastle Anchor Winches, Hawsepipes & Anchors Both Sides + Mooring Fairlead
	for sx: float in [-1.0, 1.0]:
		# Flared bow recessed hawsepipe pockets & tucked bower anchors
		_st_box(st_t1_deck, Vector3(sx * 4.25, 4.45, -51.4), Vector3(0.40, 1.40, 0.90), c_steel_dark, Vector3(0.0, sx * 0.48, 0.0))
		_st_box(st_t1_deck, Vector3(sx * 4.48, 3.65, -51.2), Vector3(0.32, 0.58, 1.38), c_steel_dark, Vector3(0.0, sx * 0.48, 0.0))
		_st_box(st_t1_deck, Vector3(sx * 4.42, 4.10, -51.3), Vector3(0.24, 1.05, 0.24), c_steel_dark, Vector3(0.0, sx * 0.48, 0.0))
		# Twin heavy forecastle anchor windlass drums & chain stoppers
		_st_box(st_t1_deck, Vector3(sx * 2.55, 6.75, -48.6), Vector3(1.85, 1.15, 2.10), c_funnel_dark)
		_st_cyl(st_t1_deck, Vector3(sx * 2.55, 6.95, -48.6), 0.62, 0.62, 2.35, c_steel_dark, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_box(st_t1_deck, Vector3(sx * 2.40, 6.45, -51.2), Vector3(0.45, 0.35, 3.40), c_steel_dark)
		# Heavy mooring bitts along forecastle
		_st_cyl(st_t1_deck, Vector3(sx * 5.20, 6.42, -46.8), 0.24, 0.26, 0.95, c_funnel_dark, 8)
		_st_cyl(st_t1_deck, Vector3(sx * 5.20, 6.42, -45.6), 0.24, 0.26, 0.95, c_funnel_dark, 8)
	# Bow SPM Mooring Turret, Vertical Hawser Chock Sleeve (spans full draft range) & Loading Manifold
	_st_cyl(st_t1_deck, Vector3(0.0, 7.65, -52.8), 1.55, 1.85, 2.50, c_pipe_yel, 12)
	_st_box(st_t1_deck, Vector3(0.0, 6.50, -56.4), Vector3(1.80, 2.80, 1.40), c_steel_dark)
	_st_beam(st_t1_deck, Vector3(0.0, 6.25, -42.5), Vector3(0.0, 7.20, -52.8), 0.36, 0.36, c_crane_org)

	# 8. Elevated Full-Length Central Catwalk (Z = -44..+31.2) + Bents + Side Handrails
	_st_box(st_t1_deck, Vector3(0.0, 6.42, -6.4), Vector3(2.00, 0.16, 75.2), c_pipe_silver)
	_add_railing_run(st_t1_deck, [Vector3(-0.96, 6.50, -43.6), Vector3(-0.96, 6.50, 31.0)], 0.98, c_pipe_yel, 6.0)
	_add_railing_run(st_t1_deck, [Vector3( 0.96, 6.50, -43.6), Vector3( 0.96, 6.50, 31.0)], 0.98, c_pipe_yel, 6.0)
	for cz in range(-40, 32, 8):
		var fcz := float(cz)
		_st_box(st_t1_deck, Vector3(-0.85, 5.45, fcz), Vector3(0.18, 1.90, 0.18), c_steel_dark)
		_st_box(st_t1_deck, Vector3( 0.85, 5.45, fcz), Vector3(0.18, 1.90, 0.18), c_steel_dark)
		_st_box(st_t1_deck, Vector3( 0.00, 6.28, fcz), Vector3(2.10, 0.16, 0.20), c_steel_dark)

	# 9. Central Pipe Manifold Assembly + Longitudinal Deck Pipe Racks + Tank Vents/Valves + Tank Access Ladders
	for px: float in [-3.1, -2.2, -1.45, 1.45, 2.2, 3.1]:
		var p_col := c_pipe_yel if absf(px) > 2.6 else (c_crane_org if absf(px) < 1.8 else c_pipe_silver)
		_st_cyl(st_t1_deck, Vector3(px, 6.08, -6.0), 0.22, 0.22, 72.0, p_col, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Central Midships Manifold Station (Z = -3.0, X[-9.8..+9.8])
	_st_box(st_t1_deck, Vector3(0.0, 5.30, -3.0), Vector3(19.4, 1.60, 4.4), c_steel_dark)
	_st_box(st_t1_deck, Vector3(0.0, 6.22, -3.0), Vector3(19.6, 0.14, 4.6), c_deck_brick)
	for mz: float in [-4.2, -3.4, -2.6, -1.8]:
		_st_cyl(st_t1_deck, Vector3(0.0, 6.85, mz), 0.26, 0.26, 19.6, c_pipe_yel, 8, Vector3(0.0, 0.0, PI * 0.5))
		for vx: float in [-6.4, -3.8, 3.8, 6.4]:
			_st_cyl(st_t1_deck, Vector3(vx, 7.25, mz), 0.18, 0.18, 0.42, c_crane_org, 8)
			_st_cyl(st_t1_deck, Vector3(vx, 7.52, mz), 0.30, 0.30, 0.08, c_accom_white, 8)
	# Rows of Cargo Oil Tank Vents, Breather Risers, Valves & Tank Access Ladders across all 6 tank bays
	for ti in range(6):
		var tz := -29.5 + float(ti) * 10.2
		for sx: float in [-1.0, 1.0]:
			# Tank hatch coaming & red/yellow pressure valve dome
			_st_cyl(st_t1_deck, Vector3(sx * 5.2, 5.95, tz), 0.68, 0.72, 0.55, c_accom_white, 10)
			_st_cyl(st_t1_deck, Vector3(sx * 5.2, 6.32, tz), 0.26, 0.26, 0.32, c_pipe_yel, 8)
			# Vertical pressure/vacuum breather vent riser mast
			_st_cyl(st_t1_deck, Vector3(sx * 6.8, 6.85, tz + 2.2), 0.12, 0.14, 2.40, c_pipe_silver, 6)
			_st_box(st_t1_deck, Vector3(sx * 6.8, 8.05, tz + 2.2), Vector3(0.38, 0.24, 0.26), c_crane_org)
			# Tank access vertical steel ladder from main deck up onto tank trunk & catwalk
			var lx := sx * 7.86
			_st_box(st_t1_deck, Vector3(lx, 5.15, tz - 2.6), Vector3(0.08, 1.35, 0.08), c_pipe_yel)
			_st_box(st_t1_deck, Vector3(lx, 5.15, tz - 2.0), Vector3(0.08, 1.35, 0.08), c_pipe_yel)
			for ri in range(4):
				_st_box(st_t1_deck, Vector3(lx, 4.72 + float(ri) * 0.32, tz - 2.3), Vector3(0.08, 0.06, 0.62), c_pipe_yel)

	# 10. Two Steel Lattice Hose-Handling Cranes (Starboard Midships & Port Forward-Midships)
	_add_lattice_hose_crane(st_t1_deck, Vector3( 7.60, 4.50,  -3.0), -0.45, c_crane_org, c_pipe_yel, c_pipe_silver, c_bridge_glass)
	_add_lattice_hose_crane(st_t1_deck, Vector3(-7.60, 4.50, -18.5),  0.42, c_crane_org, c_pipe_yel, c_pipe_silver, c_bridge_glass)

	# 11. Stern Tandem Offloading Fairlead & Discharge Manifold (target for PVTrans hookup!)
	_st_box(st_t1_deck, Vector3(0.0, 5.20, 56.4), Vector3(2.80, 1.25, 1.40), c_pipe_yel)
	_st_cyl(st_t1_deck, Vector3(0.0, 5.85, 55.6), 0.36, 0.36, 2.40, c_crane_org, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# --------------------------------------------------------------------------
	# D. TIER 1 EMISSIVE NAVIGATION & DECK FLOOD LIGHTS (0 dynamic lights!)
	# --------------------------------------------------------------------------
	_st_sphere(st_t1_nav, Vector3(-11.45, 17.50, 36.2), Vector3(0.26, 0.26, 0.26), c_nav_red, 8, 5)
	_st_sphere(st_t1_nav, Vector3( 11.45, 17.50, 36.2), Vector3(0.26, 0.26, 0.26), c_nav_grn, 8, 5)
	_st_sphere(st_t1_nav, Vector3(0.0, 25.0, 37.8), Vector3(0.32, 0.32, 0.32), c_nav_wht, 8, 5)
	_st_sphere(st_t1_nav, Vector3(0.0, 9.2, -52.8), Vector3(0.30, 0.30, 0.30), c_nav_wht, 8, 5)
	_st_sphere(st_t1_nav, Vector3(0.0, 6.2, 57.1), Vector3(0.28, 0.28, 0.28), c_nav_amb, 8, 5)
	for lx: float in [-5.4, 0.0, 5.4]:
		_st_box(st_t1_nav, Vector3(lx, 18.70, 34.15), Vector3(1.10, 0.22, 0.12), c_nav_wht)
	# Helideck perimeter green status beads
	for hi in range(8):
		var ha := (float(hi) / 8.0) * TAU
		_st_sphere(st_t1_nav, heli_c + Vector3(cos(ha) * (heli_r - 0.03), 0.15, sin(ha) * (heli_r - 0.03)), Vector3(0.14, 0.14, 0.14), c_nav_grn, 6, 4)

	# --- COMMIT MESHES (STRICT cast_shadow = OFF, VISIBILITY_RANGE_FADE_DISABLED!) ---
	var t2_mi := MeshInstance3D.new()
	t2_mi.name = "FSO_Tier2_MacroHullMesh"
	t2_mi.set_meta("no_batch", true)
	t2_mi.mesh = _commit_vc_mesh(st_t2, 0.76, 0.12, 0.22)
	t2_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t2_mi.visibility_range_end = MACRO_VIS_END
	t2_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_tilt_pivot.add_child(t2_mi)
	_mesh_refs.append(t2_mi)

	var t1_deck_mi := MeshInstance3D.new()
	t1_deck_mi.name = "FSO_Tier1_DeckPipingAndDetails"
	t1_deck_mi.set_meta("no_batch", true)
	t1_deck_mi.mesh = _commit_vc_mesh(st_t1_deck, 0.74, 0.18, 0.24)
	t1_deck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_deck_mi.visibility_range_end = TIER1_VIS_END
	t1_deck_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_tilt_pivot.add_child(t1_deck_mi)
	_mesh_refs.append(t1_deck_mi)

	var nav_mat := StandardMaterial3D.new()
	nav_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nav_mat.vertex_color_use_as_albedo = true
	var nav_mesh := st_t1_nav.commit()
	if nav_mesh != null and nav_mesh.get_surface_count() > 0:
		nav_mesh.surface_set_material(0, nav_mat)
	var t1_nav_mi := MeshInstance3D.new()
	t1_nav_mi.name = "FSO_Tier1_EmissivesAndNav"
	t1_nav_mi.set_meta("no_batch", true)
	t1_nav_mi.mesh = nav_mesh
	t1_nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_nav_mi.visibility_range_end = TIER1_VIS_END
	t1_nav_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_tilt_pivot.add_child(t1_nav_mi)
	_mesh_refs.append(t1_nav_mi)

	# Rotating X-Band Radar Bar atop Mast (1 DC, culled > 1200m)
	_radar_pivot = Node3D.new()
	_radar_pivot.name = "FSORadarPivot"
	_radar_pivot.position = Vector3(0.0, 24.45, 37.8)
	_hull_tilt_pivot.add_child(_radar_pivot)
	var st_r := SurfaceTool.new()
	st_r.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_r, Vector3.ZERO, Vector3(3.4, 0.26, 0.28), c_accom_white)
	var r_mi := MeshInstance3D.new()
	r_mi.name = "FSORadarBar"
	r_mi.mesh = _commit_vc_mesh(st_r, 0.70, 0.14, 0.22)
	r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r_mi.visibility_range_end = 1200.0
	r_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_radar_pivot.add_child(r_mi)
	_mesh_refs.append(r_mi)


# ==============================================================================
# 2. 1-DC PROCEDURAL LIVERY ATLAS (TRANSPARENCY_ALPHA_SCISSOR, vis_end = 2000m)
# ==============================================================================
func _build_livery_atlas_mesh() -> void:
	# 1024x1024 supersampled -> 512x512 Lanczos mipmapped RGBA8 texture (~1 MB VRAM)
	# Atlas Layout:
	# - Band A [x:0..1024, y:0..180]   : Sharp white "FSO TRƯỜNG SA-01"
	# - Band B [x:0..1024, y:196..360] : Sharp white-gold "PETROVIETNAM"
	# - Tile C [x:16..340, y:392..608] : Vivid Red-Gold Vietnam National Flag (3:2 ratio, for yellow-blue funnel!)
	# - Tile D [x:16..340, y:640..1000]: Crisp White Plimsoll Load Line & Metric Draft Marks
	# - Tile E [x:400..1000, y:400..1000]: Stern Helideck Green Aiming Circle + Bold Yellow 'H'
	var img := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_white := Color(0.96, 0.97, 0.96, 1.0)
	var c_gold  := Color(0.98, 0.84, 0.12, 1.0)
	var c_red   := Color(0.84, 0.10, 0.12, 1.0)
	var c_hgrn  := Color(0.16, 0.42, 0.26, 1.0)
	var c_hyel  := Color(0.97, 0.80, 0.10, 1.0)

	# Band A: "FSO TRƯỜNG SA-01" (centered with generous top margin for Vietnamese diacritics!)
	_img_draw_text_bold(img, "FSO TRƯỜNG SA-01", 96.0, 56.0, 46.0, 96.0, 13.0, 13.5, c_white)

	# Band B: "PETROVIETNAM"
	_img_draw_text_bold(img, "PETROVIETNAM", 126.0, 224.0, 52.0, 102.0, 14.0, 14.5, c_white)
	# PetroVietnam twin accent bars flanking corporate wordmark
	_img_fill_rect(img, 26.0, 240.0, 96.0, 272.0, c_gold)
	_img_fill_rect(img, 26.0, 282.0, 96.0, 314.0, c_red)
	_img_fill_rect(img, 928.0, 240.0, 998.0, 272.0, c_gold)
	_img_fill_rect(img, 928.0, 282.0, 998.0, 314.0, c_red)

	# Tile C: Vietnam National Flag (324 x 216 -> exact 3:2)
	_img_fill_rect(img, 16.0, 392.0, 340.0, 608.0, c_red)
	_img_fill_star5(img, 178.0, 500.0, 62.0, 23.8, c_gold)

	# Tile D: Plimsoll Load Line & Metric Draft Marks
	_img_ring(img, 118.0, 748.0, 48.0, 58.0, c_white)
	_img_fill_rect(img, 42.0, 742.0, 194.0, 754.0, c_white)
	_img_fill_rect(img, 92.0, 668.0, 144.0, 678.0, c_white)
	_img_fill_rect(img, 226.0, 676.0, 238.0, 824.0, c_white)
	for dy_t: float in [680.0, 712.0, 744.0, 776.0, 808.0]:
		_img_fill_rect(img, 226.0, dy_t, 288.0, dy_t + 10.0, c_white)
	# Vertical draft scale ticks below Plimsoll mark (12M, 10M, 8M)
	for di in range(6):
		var ty := 856.0 + float(di) * 24.0
		_img_fill_rect(img, 80.0, ty, 240.0, ty + 10.0, c_white)

	# Tile E: Stern Helideck 'H' Circle (center 700, 700, radius 288)
	var hcx := 700.0
	var hcy := 700.0
	_img_fill_circle(img, hcx, hcy, 284.0, c_hgrn)
	_img_ring(img, hcx, hcy, 256.0, 276.0, c_white)
	_img_ring(img, hcx, hcy, 212.0, 234.0, c_hyel)
	# Crisp giant bold yellow-white 'H'
	_img_fill_rect(img, hcx - 96.0, hcy - 128.0, hcx - 52.0, hcy + 128.0, c_white)
	_img_fill_rect(img, hcx + 52.0, hcy - 128.0, hcx + 96.0, hcy + 128.0, c_white)
	_img_fill_rect(img, hcx - 72.0, hcy - 22.0, hcx + 72.0, hcy + 22.0, c_white)
	# Subtle outer yellow frame inside H bars for aviation contrast
	_img_fill_rect(img, hcx - 88.0, hcy - 118.0, hcx - 60.0, hcy + 118.0, c_hyel)
	_img_fill_rect(img, hcx + 60.0, hcy - 118.0, hcx + 88.0, hcy + 118.0, c_hyel)
	_img_fill_rect(img, hcx - 64.0, hcy - 14.0, hcx + 64.0, hcy + 14.0, c_hyel)

	img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	_livery_tex = ImageTexture.create_from_image(img)

	_livery_mat = StandardMaterial3D.new()
	_livery_mat.albedo_color = Color.WHITE
	_livery_mat.albedo_texture = _livery_tex
	_livery_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_livery_mat.alpha_scissor_threshold = 0.42
	_livery_mat.roughness = 0.72
	_livery_mat.metallic = 0.04
	_livery_mat.metallic_specular = 0.18
	_livery_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# UV rects matching 1024x1024 layout
	var uv_name_0 := Vector2(0.06, 0.012); var uv_name_1 := Vector2(0.94, 0.168)
	var uv_pv_0   := Vector2(0.02, 0.20); var uv_pv_1   := Vector2(0.98, 0.35)
	var uv_flag_0 := Vector2(0.018, 0.386); var uv_flag_1 := Vector2(0.328, 0.590)
	var uv_plim_0 := Vector2(0.02, 0.63); var uv_plim_1 := Vector2(0.33, 0.98)
	var uv_heli_0 := Vector2(0.395, 0.395); var uv_heli_1 := Vector2(0.975, 0.975)

	var side_x := 10.58
	# 1. Port (-X) & Starboard (+X) "FSO TRƯỜNG SA-01" along parallel midbody hull (Z[-30..-4], Y[2.25..3.95])
	_st_quad_uv(st,
		Vector3(-side_x, 3.95, -30.0), Vector3(-side_x, 3.95, -4.0),
		Vector3(-side_x, 2.25, -4.0),  Vector3(-side_x, 2.25, -30.0),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 3.95, -4.0),  Vector3(side_x, 3.95, -30.0),
		Vector3(side_x, 2.25, -30.0), Vector3(side_x, 2.25, -4.0),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))

	# 2. Port & Starboard "PETROVIETNAM" along aft midbody hull (Z[+2..+26], Y[2.35..3.85])
	_st_quad_uv(st,
		Vector3(-side_x, 3.85, 2.0),  Vector3(-side_x, 3.85, 26.0),
		Vector3(-side_x, 2.35, 26.0), Vector3(-side_x, 2.35, 2.0),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 3.85, 26.0), Vector3(side_x, 3.85, 2.0),
		Vector3(side_x, 2.35, 2.0),  Vector3(side_x, 2.35, 26.0),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))

	# 3. Transom Stern (+Z) "FSO TRƯỜNG SA-01" & "PETROVIETNAM"
	var stern_z := 57.58
	_st_quad_uv(st,
		Vector3(-4.8, 4.15, stern_z), Vector3( 4.8, 4.15, stern_z),
		Vector3( 4.8, 3.20, stern_z), Vector3(-4.8, 3.20, stern_z),
		Vector2(uv_name_0.x, uv_name_0.y), Vector2(uv_name_1.x, uv_name_0.y),
		Vector2(uv_name_1.x, uv_name_1.y), Vector2(uv_name_0.x, uv_name_1.y))
	_st_quad_uv(st,
		Vector3(-3.8, 2.95, stern_z), Vector3( 3.8, 2.95, stern_z),
		Vector3( 3.8, 2.20, stern_z), Vector3(-3.8, 2.20, stern_z),
		Vector2(uv_pv_0.x, uv_pv_0.y), Vector2(uv_pv_1.x, uv_pv_0.y),
		Vector2(uv_pv_1.x, uv_pv_1.y), Vector2(uv_pv_0.x, uv_pv_1.y))

	# 4. Vietnam National Flag on both flanks of Yellow-Blue Funnel (X=+/-2.02, Z[44.6..48.4], Y[18.5..21.0])
	_st_quad_uv(st,
		Vector3(-2.02, 21.00, 44.6), Vector3(-2.02, 21.00, 48.3),
		Vector3(-2.02, 18.55, 48.3), Vector3(-2.02, 18.55, 44.6),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))
	_st_quad_uv(st,
		Vector3(2.02, 21.00, 48.3), Vector3(2.02, 21.00, 44.6),
		Vector3(2.02, 18.55, 44.6), Vector3(2.02, 18.55, 48.3),
		Vector2(uv_flag_0.x, uv_flag_0.y), Vector2(uv_flag_1.x, uv_flag_0.y),
		Vector2(uv_flag_1.x, uv_flag_1.y), Vector2(uv_flag_0.x, uv_flag_1.y))

	# 5. Plimsoll Load Line & Draft Marks amidships on Port & Starboard (Z[-1.8..+1.0], Y[-0.6..+2.0])
	_st_quad_uv(st,
		Vector3(-side_x, 2.05, -1.6), Vector3(-side_x, 2.05, 1.0),
		Vector3(-side_x, -0.55, 1.0), Vector3(-side_x, -0.55, -1.6),
		Vector2(uv_plim_0.x, uv_plim_0.y), Vector2(uv_plim_1.x, uv_plim_0.y),
		Vector2(uv_plim_1.x, uv_plim_1.y), Vector2(uv_plim_0.x, uv_plim_1.y))
	_st_quad_uv(st,
		Vector3(side_x, 2.05, 1.0),  Vector3(side_x, 2.05, -1.6),
		Vector3(side_x, -0.55, -1.6), Vector3(side_x, -0.55, 1.0),
		Vector2(uv_plim_0.x, uv_plim_0.y), Vector2(uv_plim_1.x, uv_plim_0.y),
		Vector2(uv_plim_1.x, uv_plim_1.y), Vector2(uv_plim_0.x, uv_plim_1.y))

	# 6. Stern Helideck 'H' Marking Circle flush on raised stern helideck (center -1.60, 7.96, 53.80, radius 4.05m)
	var hx := -1.60
	var hy := 7.96
	var hz := 53.80
	var hr := 4.05
	_st_quad_uv(st,
		Vector3(hx - hr, hy, hz - hr), Vector3(hx + hr, hy, hz - hr),
		Vector3(hx + hr, hy, hz + hr), Vector3(hx - hr, hy, hz + hr),
		Vector2(uv_heli_0.x, uv_heli_0.y), Vector2(uv_heli_1.x, uv_heli_0.y),
		Vector2(uv_heli_1.x, uv_heli_1.y), Vector2(uv_heli_0.x, uv_heli_1.y))

	var liv_mesh := st.commit()
	if liv_mesh != null and liv_mesh.get_surface_count() > 0:
		liv_mesh.surface_set_material(0, _livery_mat)

	_livery_mi = MeshInstance3D.new()
	_livery_mi.name = "FSO_Tier1_LiveryAtlas"
	_livery_mi.set_meta("no_batch", true)
	_livery_mi.mesh = liv_mesh
	_livery_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_livery_mi.visibility_range_end = TIER1_VIS_END
	_livery_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_tilt_pivot.add_child(_livery_mi)
	_mesh_refs.append(_livery_mi)


# ==============================================================================
# 3. LIVE CARGO TANK-LEVEL INDICATOR BARS (1 DC DUAL BAR SYNCED TO OilGasManager.fso_cargo_pct)
# ==============================================================================
func _build_live_tank_level_bars() -> void:
	_tank_bar_mat = StandardMaterial3D.new()
	_tank_bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tank_bar_mat.albedo_color = Color(0.18, 0.94, 0.48)

	var st_bars := SurfaceTool.new()
	st_bars.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_bars, Vector3(-8.74, 2.00, 35.6), Vector3(0.08, 4.00, 1.30), Color.WHITE)
	_st_box(st_bars, Vector3( 8.74, 2.00, 35.6), Vector3(0.08, 4.00, 1.30), Color.WHITE)
	var bars_mesh := st_bars.commit()
	if bars_mesh != null and bars_mesh.get_surface_count() > 0:
		bars_mesh.surface_set_material(0, _tank_bar_mat)

	_tank_bars_mi = MeshInstance3D.new()
	_tank_bars_mi.name = "FSO_Tier1_TankLevelBars"
	_tank_bars_mi.set_meta("no_batch", true)
	_tank_bars_mi.position = Vector3(0.0, 5.60, 0.0)
	_tank_bars_mi.mesh = bars_mesh
	_tank_bars_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tank_bars_mi.visibility_range_end = TIER1_VIS_END
	_tank_bars_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_tilt_pivot.add_child(_tank_bars_mi)
	_mesh_refs.append(_tank_bars_mi)


# ==============================================================================
# 4. YELLOW SPM CALM MOORING BUOY (475, 0, 2690), FLOATING HOSE & DYNAMIC HAWSER
# ==============================================================================
func _build_spm_buoy_and_floating_hose() -> void:
	var spm_local := FSO_SPM_POS - FSO_POS               # (-75.0, 0.0, -20.0) -> world (475, 0, 2690)
	var rig_local := RIG_EAST_MANIFOLD_POS - FSO_POS     # (-312.0, 0.0, -84.0) -> world (238, 0, 2626)
	var bow_fwd := Vector3(-sin(FSO_YAW), 0.0, -cos(FSO_YAW))
	var fso_bow_local := bow_fwd * 55.8 + Vector3(0.0, 0.45, 0.0)

	var c_spm_yel := Color(0.96, 0.78, 0.08)
	var c_spm_blk := Color(0.14, 0.16, 0.18)
	var c_spm_red := Color(0.86, 0.18, 0.12)
	var c_hose_org := Color(0.98, 0.42, 0.06)
	var c_hose_band := Color(0.12, 0.13, 0.15)
	var c_hawser := Color(0.84, 0.81, 0.72)

	# 4A. Merged Yellow SPM CALM Mooring Buoy + Orange Floating Offloading Hose (1 DC, zero buoy/hose seam!)
	var st_hose := SurfaceTool.new()
	st_hose.begin(Mesh.PRIMITIVE_TRIANGLES)

	# SPM CALM Buoy anchored directly at spm_local (-75, 0, -20)
	_st_cyl(st_hose, spm_local + Vector3(0.0, 0.35, 0.0), 4.60, 4.60, 2.40, c_spm_yel, 16)
	_st_cyl(st_hose, spm_local + Vector3(0.0, 0.45, 0.0), 4.82, 4.82, 0.65, c_spm_blk, 16)
	_st_cyl(st_hose, spm_local + Vector3(0.0, 1.95, 0.0), 2.40, 2.10, 0.90, c_spm_red, 12)
	_st_box(st_hose, spm_local + Vector3(0.0, 2.65, 0.0), Vector3(5.6, 0.45, 1.2), c_spm_yel)
	_st_cyl(st_hose, spm_local + Vector3(0.0, 4.65, 0.0), 0.28, 0.18, 3.80, c_spm_yel, 8)
	_st_sphere(st_hose, spm_local + Vector3(0.0, 6.75, 0.0), Vector3(0.36, 0.36, 0.36), c_spm_red, 8, 5)
	for ci in range(4):
		var a := float(ci) * PI * 0.5 + 0.4
		_st_strut(st_hose, spm_local + Vector3(cos(a) * 4.2, -0.8, sin(a) * 4.2), spm_local + Vector3(cos(a) * 8.2, -8.5, sin(a) * 8.2), 0.12, c_spm_blk, 5)

	# Leg 1: Rig East Manifold -> SPM Buoy with gentle marine S-curve
	var segs_leg1 := 24
	var prev_p := rig_local + Vector3(0.0, 0.20, 0.0)
	for i in range(1, segs_leg1 + 1):
		var u := float(i) / float(segs_leg1)
		var base_p := rig_local.lerp(spm_local, u)
		var curve_lat := sin(u * PI) * 14.0
		var cur_p := Vector3(base_p.x, 0.22, base_p.z + curve_lat)
		_st_strut(st_hose, prev_p, cur_p, 0.46, c_hose_org, 8)
		_st_cyl(st_hose, cur_p, 0.60, 0.60, 0.48, c_hose_band, 8, Vector3(0.0, 0.0, PI * 0.5))
		prev_p = cur_p

	# Leg 2: SPM Buoy -> FSO Bow Loading Manifold curving NW outside FSO bow hull
	var segs_leg2 := 10
	prev_p = spm_local + Vector3(0.0, 0.35, 0.0)
	for i in range(1, segs_leg2 + 1):
		var u := float(i) / float(segs_leg2)
		var base_p := spm_local.lerp(fso_bow_local, u)
		var sweep_z := -sin(u * PI) * 12.5
		var cur_p := Vector3(base_p.x, lerpf(0.28, 1.45, u * u), base_p.z + sweep_z)
		_st_strut(st_hose, prev_p, cur_p, 0.44, c_hose_org, 8)
		_st_cyl(st_hose, cur_p, 0.56, 0.56, 0.42, c_hose_band, 8, Vector3(0.0, 0.0, PI * 0.5))
		prev_p = cur_p

	var hose_mi := MeshInstance3D.new()
	hose_mi.name = "FSO_Tier1_SPMAndFloatingHose"
	hose_mi.set_meta("no_batch", true)
	hose_mi.mesh = _commit_vc_mesh(st_hose, 0.70, 0.10, 0.22)
	hose_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hose_mi.visibility_range_end = TIER1_VIS_END
	hose_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(hose_mi)
	_mesh_refs.append(hose_mi)

	# 4B. Dynamic Unit-Length Mooring Hawser linking SPM turntable -> live FSO Bow Fairlead (tracks draft, heave & pitch!)
	_hawser_mat = StandardMaterial3D.new()
	_hawser_mat.albedo_color = c_hawser
	_hawser_mat.roughness = 0.85
	_hawser_mat.metallic = 0.0
	var h_cyl := CylinderMesh.new()
	h_cyl.top_radius = 0.16
	h_cyl.bottom_radius = 0.16
	h_cyl.height = 1.0
	h_cyl.radial_segments = 6
	h_cyl.rings = 1
	_hawser_mi = MeshInstance3D.new()
	_hawser_mi.name = "FSO_Tier1_MooringHawser"
	_hawser_mi.set_meta("no_batch", true)
	_hawser_mi.mesh = h_cyl
	_hawser_mi.material_override = _hawser_mat
	_hawser_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hawser_mi.visibility_range_end = TIER1_VIS_END
	_hawser_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(_hawser_mi)
	_mesh_refs.append(_hawser_mi)
	_update_hawser_transform()


func _build_colliders() -> void:
	# Stationary Layer-1 colliders directly on root (zero Jolt static broadphase churn!)
	var sb_hull := StaticBody3D.new()
	sb_hull.name = "FSOHullCollider"
	sb_hull.collision_layer = 1
	sb_hull.collision_mask = 0
	sb_hull.rotation.y = FSO_YAW
	var col_h := CollisionShape3D.new()
	var shp_h := BoxShape3D.new()
	shp_h.size = Vector3(HULL_BEAM, 12.0, HULL_LENGTH)
	col_h.shape = shp_h
	col_h.position = Vector3(0.0, 1.8, 0.0)
	sb_hull.add_child(col_h)
	add_child(sb_hull)

	var sb_spm := StaticBody3D.new()
	sb_spm.name = "FSOSPMCollider"
	sb_spm.collision_layer = 1
	sb_spm.collision_mask = 0
	sb_spm.position = FSO_SPM_POS - FSO_POS
	var col_s := CollisionShape3D.new()
	var shp_s := CylinderShape3D.new()
	shp_s.radius = 4.9
	shp_s.height = 4.0
	col_s.shape = shp_s
	col_s.position = Vector3(0.0, 0.8, 0.0)
	sb_spm.add_child(col_s)
	add_child(sb_spm)


# ==============================================================================
# 5. LIVE DRAFT SHIFT, TANK BAR & GENTLE WAVE HEAVE/ROLL (ZERO ALLOC!)
# ==============================================================================
func _sync_cargo_visuals(immediate: bool, dt: float) -> void:
	var cargo_pct := 38.0
	var offloading := false
	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		var vis_v: Variant = _oil_mgr.get("fso_visual_cargo_pct")
		cargo_pct = clampf(float(vis_v if vis_v != null else _oil_mgr.get("fso_cargo_pct")), 0.0, 100.0)
		offloading = bool(_oil_mgr.get("fso_offloading"))

	var frac := cargo_pct / 100.0
	var target_draft := lerpf(1.25, -1.15, frac)
	if immediate:
		_cur_draft_y = target_draft
		if _vessel_pivot != null:
			_vessel_pivot.position.y = _cur_draft_y + _cur_heave_y
		_update_hawser_transform()
	else:
		_cur_draft_y = lerpf(_cur_draft_y, target_draft, clampf(dt * 1.4, 0.0, 1.0))

	var need_bar_update := immediate or absf(cargo_pct - _last_cargo_pct) > 0.25 or offloading != _last_offloading or offloading or cargo_pct >= 85.0
	if need_bar_update:
		_last_cargo_pct = cargo_pct
		_last_offloading = offloading
		var fill_scale := maxf(0.03, frac)
		if _tank_bars_mi != null:
			_tank_bars_mi.scale.y = fill_scale
		if _tank_bar_mat != null:
			if offloading:
				var pulse := 0.5 + 0.5 * sin(_anim_t * 6.5)
				_tank_bar_mat.albedo_color = Color(0.14, 0.88, 1.0).lerp(Color(1.0, 0.84, 0.22), pulse)
			elif cargo_pct >= 85.0:
				var pulse_hi := 0.5 + 0.5 * sin(_anim_t * 4.2)
				_tank_bar_mat.albedo_color = Color(1.0, 0.52, 0.08).lerp(Color(1.0, 0.86, 0.18), pulse_hi)
			elif cargo_pct >= 60.0:
				_tank_bar_mat.albedo_color = Color(0.98, 0.78, 0.14)
			else:
				_tank_bar_mat.albedo_color = Color(0.16, 0.92, 0.46)


func _update_gentle_wave_motion(dt: float) -> void:
	if _ocean_physics == null or _vessel_pivot == null or _hull_tilt_pivot == null:
		return
	var pos_xz := Vector2(global_position.x, global_position.z)
	var fwd2 := Vector2(-sin(FSO_YAW), -cos(FSO_YAW))
	var right2 := Vector2(cos(FSO_YAW), -sin(FSO_YAW))
	var b4: Vector4 = _ocean_physics.sample_vessel_buoyancy_4pt(pos_xz, fwd2, right2, 46.0, 9.5)
	var alpha := clampf(dt * 1.6, 0.0, 1.0)
	_cur_heave_y = lerpf(_cur_heave_y, b4.x * 0.48, alpha)
	_cur_pitch = lerpf(_cur_pitch, clampf(b4.y * 0.34, -0.055, 0.055), alpha)
	_cur_roll = lerpf(_cur_roll, clampf(b4.z * 0.42, -0.075, 0.075), alpha)

	_vessel_pivot.position.y = _cur_draft_y + _cur_heave_y
	_hull_tilt_pivot.rotation = Vector3(_cur_pitch, 0.0, _cur_roll)
	_update_hawser_transform()


func _update_hawser_transform() -> void:
	if _hawser_mi == null or _vessel_pivot == null or _hull_tilt_pivot == null:
		return
	var p_spm := (FSO_SPM_POS - FSO_POS) + Vector3(0.0, 1.80, 0.0)
	var p_bow := _vessel_pivot.transform * (_hull_tilt_pivot.transform * Vector3(0.0, 6.55, -56.2))
	var diff := p_bow - p_spm
	var dist := diff.length()
	if dist < 0.1:
		return
	var dir := diff / dist
	var ref_vec := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	_hawser_mi.transform = Transform3D(Basis(x_axis, dir * dist, z_axis), (p_spm + p_bow) * 0.5)


# ==============================================================================
# ARCHITECTURAL & DECK DETAIL HELPERS (PURE CPU, CALLED ONCE AT _ready)
# ==============================================================================
func _add_framed_window_row(
	st: SurfaceTool,
	center: Vector3,
	total_w: float,
	h: float,
	panes: int,
	normal_dir: Vector3,
	c_frame: Color,
	c_glass: Color
) -> void:
	var along_x := absf(normal_dir.z) > 0.5
	var f_sz := Vector3(total_w + 0.22, h + 0.20, 0.12) if along_x else Vector3(0.12, h + 0.20, total_w + 0.22)
	var g_sz := Vector3(total_w, h, 0.08) if along_x else Vector3(0.08, h, total_w)
	_st_box(st, center, f_sz, c_frame)
	_st_box(st, center + normal_dir * 0.04, g_sz, c_glass)
	var m_count := maxi(1, panes)
	for mi in range(1, m_count):
		var frac := float(mi) / float(m_count) - 0.5
		var off := Vector3(frac * total_w, 0.0, 0.0) if along_x else Vector3(0.0, 0.0, frac * total_w)
		var m_sz := Vector3(0.09, h + 0.04, 0.14) if along_x else Vector3(0.14, h + 0.04, 0.09)
		_st_box(st, center + off + normal_dir * 0.04, m_sz, c_frame)


func _add_exterior_stair(st: SurfaceTool, p_bot: Vector3, p_top: Vector3, c_step: Color, c_rail: Color) -> void:
	var half_w := 0.36
	var side := Vector3.RIGHT if absf(p_top.z - p_bot.z) >= absf(p_top.x - p_bot.x) else Vector3.BACK
	_st_beam(st, p_bot - side * half_w, p_top - side * half_w, 0.07, 0.16, c_step)
	_st_beam(st, p_bot + side * half_w, p_top + side * half_w, 0.07, 0.16, c_step)
	_st_beam(st, p_bot - side * half_w + Vector3(0, 0.92, 0), p_top - side * half_w + Vector3(0, 0.92, 0), 0.05, 0.05, c_rail)
	_st_beam(st, p_bot + side * half_w + Vector3(0, 0.92, 0), p_top + side * half_w + Vector3(0, 0.92, 0), 0.05, 0.05, c_rail)
	for si in range(7):
		var u := (float(si) + 0.5) / 7.0
		var sp := p_bot.lerp(p_top, u)
		var tread_sz := Vector3(half_w * 2.0, 0.06, 0.28) if side == Vector3.RIGHT else Vector3(0.28, 0.06, half_w * 2.0)
		_st_box(st, sp, tread_sz, c_step)


static func _sample_hull_deck_edge(stations: Array[Array], z_query: float) -> Vector2:
	if stations.is_empty():
		return Vector2(HULL_HALF_BEAM, 4.50)
	var first_s: Array = stations[0]
	if z_query <= float(first_s[0]):
		return Vector2(float(first_s[4]), float(first_s[5]))
	var last_s: Array = stations[stations.size() - 1]
	if z_query >= float(last_s[0]):
		return Vector2(float(last_s[4]), float(last_s[5]))
	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0 := float(s0[0])
		var z1 := float(s1[0])
		if z_query >= z0 and z_query <= z1:
			var t := clampf((z_query - z0) / maxf(z1 - z0, 0.0001), 0.0, 1.0)
			return Vector2(lerpf(float(s0[4]), float(s1[4]), t), lerpf(float(s0[5]), float(s1[5]), t))
	return Vector2(float(last_s[4]), float(last_s[5]))


func _add_railing_run(st: SurfaceTool, pts: Array[Vector3], height: float, col: Color, stanchion_step: float = 4.0) -> void:
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg_len := a.distance_to(b)
		if seg_len < 0.05:
			continue
		_st_beam(st, a + Vector3(0.0, height, 0.0), b + Vector3(0.0, height, 0.0), 0.06, 0.06, col)
		_st_beam(st, a + Vector3(0.0, height * 0.52, 0.0), b + Vector3(0.0, height * 0.52, 0.0), 0.045, 0.045, col)
		var count := maxi(1, int(ceil(seg_len / stanchion_step)))
		for k in range(count + 1):
			if i > 0 and k == 0:
				continue
			var sp := a.lerp(b, float(k) / float(count))
			_st_box(st, sp + Vector3(0.0, height * 0.5, 0.0), Vector3(0.05, height, 0.05), col)


func _add_lattice_hose_crane(
	st: SurfaceTool,
	base_pos: Vector3,
	yaw_rad: float,
	c_crane: Color,
	c_yel: Color,
	c_wire: Color,
	c_glass: Color
) -> void:
	var b := Basis(Vector3.UP, yaw_rad)
	# Heavy cylindrical pedestal + slewing ring + machinery house + cab
	_st_cyl(st, base_pos + Vector3(0.0, 2.20, 0.0), 0.85, 0.68, 4.40, c_crane, 10)
	_st_box(st, base_pos + Vector3(0.0, 5.15, 0.0), Vector3(1.90, 1.55, 2.50), c_crane, Vector3(0.0, yaw_rad, 0.0))
	_st_box(st, base_pos + b * Vector3(0.85, 5.20, -0.55), Vector3(0.95, 1.30, 1.35), c_yel, Vector3(0.0, yaw_rad, 0.0))
	_st_box(st, base_pos + b * Vector3(0.85, 5.32, -1.24), Vector3(0.80, 0.72, 0.08), c_glass, Vector3(0.0, yaw_rad, 0.0))
	# A-frame gantry mast behind cab
	var g_top := base_pos + b * Vector3(0.0, 8.90, 0.75)
	_st_beam(st, base_pos + b * Vector3(-0.70, 5.90, 0.90), g_top, 0.14, 0.14, c_crane)
	_st_beam(st, base_pos + b * Vector3( 0.70, 5.90, 0.90), g_top, 0.14, 0.14, c_crane)
	# 4-chord open steel lattice jib extending forward & upward (length ~13.5m)
	var jib_base := base_pos + b * Vector3(0.0, 5.45, -1.00)
	var jib_tip  := base_pos + b * Vector3(0.0, 12.60, -12.40)
	var jib_b_off: Array[Vector3] = [
		b * Vector3(-0.46, -0.40, 0.0), b * Vector3(0.46, -0.40, 0.0),
		b * Vector3( 0.46,  0.40, 0.0), b * Vector3(-0.46, 0.40, 0.0),
	]
	var jib_t_off: Array[Vector3] = [
		b * Vector3(-0.22, -0.20, 0.0), b * Vector3(0.22, -0.20, 0.0),
		b * Vector3( 0.22,  0.20, 0.0), b * Vector3(-0.22, 0.20, 0.0),
	]
	for ci in range(4):
		_st_beam(st, jib_base + jib_b_off[ci], jib_tip + jib_t_off[ci], 0.09, 0.09, c_crane)
	# Diagonal steel lattice cross-bracing bays
	for bi in range(6):
		var u0 := float(bi) / 6.0
		var u1 := float(bi + 1) / 6.0
		var c0_l := (jib_base + jib_b_off[0]).lerp(jib_tip + jib_t_off[0], u0)
		var c1_l := (jib_base + jib_b_off[3]).lerp(jib_tip + jib_t_off[3], u1)
		var c0_r := (jib_base + jib_b_off[1]).lerp(jib_tip + jib_t_off[1], u0)
		var c1_r := (jib_base + jib_b_off[2]).lerp(jib_tip + jib_t_off[2], u1)
		_st_beam(st, c0_l, c1_l, 0.06, 0.06, c_yel)
		_st_beam(st, c0_r, c1_r, 0.06, 0.06, c_yel)
		_st_beam(st, c0_l, c0_r, 0.06, 0.06, c_yel)
	# Luffing pennant cables & hanging hoist hook block
	_st_strut(st, g_top, jib_tip, 0.045, c_wire, 5)
	_st_strut(st, jib_tip, jib_tip + Vector3(0.0, -5.2, 0.0), 0.04, c_wire, 5)
	_st_box(st, jib_tip + Vector3(0.0, -5.45, 0.0), Vector3(0.42, 0.56, 0.42), c_yel)


# ==============================================================================
# SURFACE TOOL & IMAGE RASTER HELPERS (PURE CPU)
# ==============================================================================
static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_quad_uv(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2
) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := Basis.from_euler(rot_euler)
	var v: Array[Vector3] = [
		center + b * Vector3(-hx, -hy,  hz),
		center + b * Vector3(-hx,  hy,  hz),
		center + b * Vector3( hx,  hy,  hz),
		center + b * Vector3( hx, -hy,  hz),
		center + b * Vector3(-hx, -hy, -hz),
		center + b * Vector3(-hx,  hy, -hz),
		center + b * Vector3( hx,  hy, -hz),
		center + b * Vector3( hx, -hy, -hz),
	]
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


static func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var seg := b - a
	var seg_len := seg.length()
	if seg_len < 0.005:
		return
	var mid := (a + b) * 0.5
	var yaw_s := atan2(seg.x, seg.z)
	var pit_s := -atan2(seg.y, Vector2(seg.x, seg.z).length())
	_st_box(st, mid, Vector3(w, h, seg_len), col, Vector3(pit_s, yaw_s, 0.0))


static func _st_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := Basis.from_euler(rot_euler)
	var y0 := -height * 0.5
	var y1 := height * 0.5
	var c_bot := center + b * Vector3(0.0, y0, 0.0)
	var c_top := center + b * Vector3(0.0, y1, 0.0)
	var n_bot := (b * Vector3.DOWN).normalized()
	var n_top := (b * Vector3.UP).normalized()
	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p_b0 := center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1 := center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0 := center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1 := center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.001:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.001:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


static func _st_strut(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, col: Color, segs: int = 8) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var ref_vec := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	var rot_e := Basis(x_axis, dir, z_axis).get_euler()
	_st_cyl(st, mid, radius, radius, length, col, segs, rot_e)


static func _st_sphere(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, lon_segs: int = 12, lat_segs: int = 8) -> void:
	for li in range(lat_segs):
		var th0 := lerpf(-PI * 0.5, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(-PI * 0.5, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			if li > 0 and li < lat_segs - 1:
				_st_quad(st, p10, p11, p01, p00, col)
			elif li == 0:
				var n := (p01 - p10).cross(p11 - p10).normalized()
				st.set_color(col); st.set_normal(n); st.add_vertex(p10)
				st.set_color(col); st.set_normal(n); st.add_vertex(p11)
				st.set_color(col); st.set_normal(n); st.add_vertex(p01)
			else:
				var n := (p00 - p10).cross(p11 - p10).normalized()
				st.set_color(col); st.set_normal(n); st.add_vertex(p10)
				st.set_color(col); st.set_normal(n); st.add_vertex(p11)
				st.set_color(col); st.set_normal(n); st.add_vertex(p00)


func _commit_vc_mesh(st: SurfaceTool, rough: float, metal: float, spec: float) -> ArrayMesh:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = rough
	mat.metallic = metal
	mat.metallic_specular = spec
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	return mesh


# ==============================================================================
# PROCEDURAL IMAGE RASTERIZERS FOR 1-DC LIVERY ATLAS (VIETNAMESE DIACRITICS)
# ==============================================================================
static func _img_fill_rect(img: Image, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var ix0 := clampi(int(floor(minf(x0, x1))), 0, w - 1)
	var ix1 := clampi(int(ceil(maxf(x0, x1))), 0, w - 1)
	var iy0 := clampi(int(floor(minf(y0, y1))), 0, h - 1)
	var iy1 := clampi(int(ceil(maxf(y0, y1))), 0, h - 1)
	for py in range(iy0, iy1 + 1):
		for px in range(ix0, ix1 + 1):
			img.set_pixel(px, py, col)


static func _img_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var r2 := r * r
	var ix0 := clampi(int(floor(cx - r)), 0, w - 1)
	var ix1 := clampi(int(ceil(cx + r)), 0, w - 1)
	var iy0 := clampi(int(floor(cy - r)), 0, h - 1)
	var iy1 := clampi(int(ceil(cy + r)), 0, h - 1)
	for py in range(iy0, iy1 + 1):
		var dy := float(py) - cy
		for px in range(ix0, ix1 + 1):
			var dx := float(px) - cx
			if dx * dx + dy * dy <= r2:
				img.set_pixel(px, py, col)


static func _img_ring(img: Image, cx: float, cy: float, r_in: float, r_out: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var ri2 := r_in * r_in
	var ro2 := r_out * r_out
	var ix0 := clampi(int(floor(cx - r_out)), 0, w - 1)
	var ix1 := clampi(int(ceil(cx + r_out)), 0, w - 1)
	var iy0 := clampi(int(floor(cy - r_out)), 0, h - 1)
	var iy1 := clampi(int(ceil(cy + r_out)), 0, h - 1)
	for py in range(iy0, iy1 + 1):
		var dy := float(py) - cy
		for px in range(ix0, ix1 + 1):
			var dx := float(px) - cx
			var d2 := dx * dx + dy * dy
			if d2 >= ri2 and d2 <= ro2:
				img.set_pixel(px, py, col)


static func _img_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	poly.resize(10)
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * (PI / 5.0)
		var rad := r_outer if (i % 2 == 0) else r_inner
		poly[i] = Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad)
	var w := img.get_width()
	var h := img.get_height()
	var ix0 := clampi(int(floor(cx - r_outer - 1.0)), 0, w - 1)
	var ix1 := clampi(int(ceil(cx + r_outer + 1.0)), 0, w - 1)
	var iy0 := clampi(int(floor(cy - r_outer - 1.0)), 0, h - 1)
	var iy1 := clampi(int(ceil(cy + r_outer + 1.0)), 0, h - 1)
	for py in range(iy0, iy1 + 1):
		for px in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(px) + 0.5, float(py) + 0.5), poly):
				img.set_pixel(px, py, col)


static func _img_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var pad := half_t + 1.0
	var ix0 := clampi(int(floor(minf(x0, x1) - pad)), 0, w - 1)
	var ix1 := clampi(int(ceil(maxf(x0, x1) + pad)), 0, w - 1)
	var iy0 := clampi(int(floor(minf(y0, y1) - pad)), 0, h - 1)
	var iy1 := clampi(int(ceil(maxf(y0, y1) + pad)), 0, h - 1)
	var vx := x1 - x0
	var vy := y1 - y0
	var v_len2 := maxf(vx * vx + vy * vy, 0.0001)
	var ht2 := half_t * half_t
	for py in range(iy0, iy1 + 1):
		for px in range(ix0, ix1 + 1):
			var wx := float(px) - x0
			var wy := float(py) - y0
			var t := clampf((wx * vx + wy * vy) / v_len2, 0.0, 1.0)
			var dx := wx - vx * t
			var dy := wy - vy * t
			if dx * dx + dy * dy <= ht2:
				img.set_pixel(px, py, col)


static func _img_draw_text_bold(
	img: Image,
	text: String,
	start_x: float,
	start_y: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	var ht := stroke_w * 0.5
	var cx := start_x
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.52
			continue
		var base_ch := ch
		var horn := false
		var grave := false
		match ch:
			"Ư":
				base_ch = "U"; horn = true
			"Ờ":
				base_ch = "O"; horn = true; grave = true
			"Ơ":
				base_ch = "O"; horn = true
		var w := char_w * (0.42 if (base_ch == "I" or base_ch == "1" or base_ch == "-") else 1.0)
		_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)
		if horn:
			_img_thick_line(img, cx + w * 0.94, start_y + char_h * 0.04, cx + w * 1.18, start_y - char_h * 0.14, ht * 0.72, col)
			_img_thick_line(img, cx + w * 1.18, start_y - char_h * 0.14, cx + w * 1.08, start_y + char_h * 0.16, ht * 0.65, col)
		if grave:
			_img_thick_line(img, cx + w * 0.24, start_y - char_h * 0.30, cx + w * 0.58, start_y - char_h * 0.10, ht * 0.74, col)
		cx += w + gap


static func _draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	var segs: Array[Array] = []
	match ch:
		"0":
			segs = [[0.18, 0.0, 0.82, 0.0], [0.82, 0.0, 1.0, 0.18], [1.0, 0.18, 1.0, 0.82], [1.0, 0.82, 0.82, 1.0],
				[0.82, 1.0, 0.18, 1.0], [0.18, 1.0, 0.0, 0.82], [0.0, 0.82, 0.0, 0.18], [0.0, 0.18, 0.18, 0.0]]
		"1":
			segs = [[0.20, 0.18, 0.56, 0.0], [0.56, 0.0, 0.56, 1.0], [0.14, 1.0, 0.94, 1.0]]
		"5":
			segs = [[0.96, 0.0, 0.06, 0.0], [0.06, 0.0, 0.06, 0.46], [0.06, 0.46, 0.80, 0.46], [0.80, 0.46, 1.0, 0.60],
				[1.0, 0.60, 1.0, 0.84], [1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.04, 1.0]]
		"9":
			segs = [[0.10, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.78], [1.0, 0.78, 1.0, 0.18], [1.0, 0.18, 0.80, 0.0],
				[0.80, 0.0, 0.18, 0.0], [0.18, 0.0, 0.0, 0.18], [0.0, 0.18, 0.0, 0.40], [0.0, 0.40, 0.20, 0.52], [0.20, 0.52, 1.0, 0.52]]
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.80, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"F":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.80, 0.48]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52], [1.0, 0.52, 0.52, 0.52]]
		"I":
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.66], [0.50, 0.66, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"P":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52]]
		"R":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52], [0.56, 0.52, 1.0, 1.0]]
		"S":
			segs = [[0.94, 0.14, 0.78, 0.0], [0.78, 0.0, 0.20, 0.0], [0.20, 0.0, 0.02, 0.16], [0.02, 0.16, 0.02, 0.34],
				[0.02, 0.34, 0.20, 0.46], [0.20, 0.46, 0.80, 0.54], [0.80, 0.54, 0.98, 0.68], [0.98, 0.68, 0.98, 0.84],
				[0.98, 0.84, 0.80, 1.0], [0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.02, 0.84]]
		"T":
			segs = [[0.0, 0.0, 1.0, 0.0], [0.50, 0.0, 0.50, 1.0]]
		"U":
			segs = [[0.0, 0.0, 0.0, 0.80], [0.0, 0.80, 0.20, 1.0], [0.20, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.80], [1.0, 0.80, 1.0, 0.0]]
		"V":
			segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		"-":
			segs = [[0.08, 0.50, 0.92, 0.50]]
	for sg: Array in segs:
		_img_thick_line(img, x + float(sg[0]) * w, y + float(sg[1]) * h, x + float(sg[2]) * w, y + float(sg[3]) * h, ht, col)
