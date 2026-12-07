extends Node3D
class_name FSOTanker

## V8.4.0 Wave 2 — Offshore Floating Storage & Offloading Vessel "FSO TRƯỜNG SA-01"
## Position: World (550.0, 0.0, 2710.0), yaw = 0.28 | SPM CALM Buoy: World (475.0, 0.0, 2690.0)
## Floating Offloading Hose: Rig East Manifold (238, 0, 2626) -> SPM (475, 0, 2690) -> FSO Bow.
##
## Strict 2-Tier Metal iOS 30/60 FPS Guardrails:
## - Tier 2 (Horizon Silhouette, visibility_range_end = 0.0, cast_shadow = OFF):
##     1) FSO_Tier2_MacroHullMesh (1 DC VC ArrayMesh): 115m x 21m double-hull crude storage vessel
##        (black topsides, deep red underwater hull, rust-red deck cargo tanks, white 5-tier stern
##        accommodation tower, red exhaust funnel).
## - Tier 1 (Close/Mid Details, visibility_range_end = 2200.0, VISIBILITY_RANGE_FADE_DISABLED, cast_shadow = OFF -> +0 DC on Truong Sa!):
##     2) FSO_Tier1_DeckPipingAndDetails (1 DC): cargo manifolds, pipe racks, catwalk, offloading crane,
##        lifeboats, radar mast, railings, bow mooring turret, white hull lettering stripe.
##     3) FSO_Tier1_EmissivesAndNav (1 DC unshaded): navigation lights, deck work-light faces, offload beacon.
##     4) FSO_Tier1_TankLevelBar (1 DC animated): live port/stbd cargo level bar synced to OilGasManager.fso_cargo_pct.
##     5) FSO_Tier1_SPMAndFloatingHose (1 DC): yellow SPM CALM Buoy at (475, 0, 2690) + segmented orange floating hose.
## - Gentle 4-point OceanPhysics wave heave/pitch/roll strictly throttled/skipped past 2400m.
## - Live waterline draft shift & cargo tank bar synced to OilGasManager.fso_cargo_pct.
## - Strictly 0 dynamic lights, cast_shadow = OFF, 0 Unicode emojis/arrows, clean _exit_tree() teardown (0 ObjectDB leaks).

const FSO_POS := Vector3(550.0, 0.0, 2710.0)
const FSO_YAW: float = 0.28
const FSO_SPM_POS := Vector3(475.0, 0.0, 2690.0)
const RIG_EAST_MANIFOLD_POS := Vector3(238.0, 0.0, 2626.0)

const HULL_LENGTH: float = 115.0
const HULL_HALF_LEN: float = 57.5
const HULL_BEAM: float = 21.0
const HULL_HALF_BEAM: float = 10.5

const TIER1_VIS_END: float = 2200.0
const WAVE_ACTIVE_DIST_SQ: float = 2400.0 * 2400.0
const WAVE_THROTTLE_DIST_SQ: float = 1100.0 * 1100.0

var _vessel_pivot: Node3D = null
var _hull_tilt_pivot: Node3D = null
var _spm_buoy_pivot: Node3D = null
var _radar_pivot: Node3D = null
var _tank_bars_mi: MeshInstance3D = null
var _tank_bar_mat: StandardMaterial3D = null
var _hawser_mi: MeshInstance3D = null
var _hawser_mat: StandardMaterial3D = null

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
	_build_live_tank_level_bars()
	_build_spm_buoy_and_floating_hose()
	_build_colliders()

	_sync_cargo_visuals(true, 0.016)


func _exit_tree() -> void:
	if _tank_bars_mi != null and is_instance_valid(_tank_bars_mi):
		_tank_bars_mi.material_override = null
	if _hawser_mi != null and is_instance_valid(_hawser_mi):
		_hawser_mi.material_override = null
		_hawser_mi.mesh = null
	_tank_bars_mi = null
	_tank_bar_mat = null
	_hawser_mi = null
	_hawser_mat = null
	_radar_pivot = null
	_spm_buoy_pivot = null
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

	# Skip wave physics, radar spin & detail animation cleanly past 2400m (zero CPU cost on Truong Sa Island!)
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


func get_spm_world_pos() -> Vector3:
	return global_position + (FSO_SPM_POS - FSO_POS)


func get_draw_call_estimate() -> Dictionary:
	return {
		"tier2_horizon_dc": 1, # FSO_Tier2_MacroHullMesh
		"tier1_detail_dc": 6,  # DeckPiping + Emissives + TankLevelBars(1 DC dual) + SPMBuoy + FloatingHose + Radar(1200m)
	}


# ==============================================================================
# 1. 115m x 21m DOUBLE-HULL FSO TANKER (TIER 2 MACRO 1 DC + TIER 1 DETAILS)
# ==============================================================================
func _build_fso_hull_and_details() -> void:
	var st_t2 := SurfaceTool.new()
	st_t2.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_deck := SurfaceTool.new()
	st_t1_deck.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_t1_nav := SurfaceTool.new()
	st_t1_nav.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_hull_red := Color(0.56, 0.14, 0.11)
	var c_hull_black := Color(0.11, 0.13, 0.16)
	var c_boot_white := Color(0.88, 0.90, 0.91)
	var c_deck_rust := Color(0.52, 0.20, 0.14)
	var c_tank_red := Color(0.62, 0.24, 0.15)
	var c_accom_white := Color(0.90, 0.91, 0.90)
	var c_bridge_glass := Color(0.10, 0.22, 0.34)
	var c_funnel_red := Color(0.82, 0.16, 0.12)
	var c_funnel_blk := Color(0.10, 0.11, 0.13)
	var c_pipe_silver := Color(0.70, 0.74, 0.78)
	var c_pipe_yel := Color(0.92, 0.74, 0.12)
	var c_crane_org := Color(0.94, 0.40, 0.08)
	var c_lifeboat_org := Color(0.96, 0.36, 0.06)
	var c_green_heli := Color(0.18, 0.42, 0.28)
	var c_nav_red := Color(1.0, 0.16, 0.12)
	var c_nav_grn := Color(0.14, 1.0, 0.42)
	var c_nav_wht := Color(1.0, 0.98, 0.84)

	# --- TIER 2 MACRO HULL (115m length Z[-57.5..+57.5], 21m beam X[-10.5..+10.5]) ---
	# Parallel midbody double-hull (Z[-38..+44], width 21.0m): underwater red keel (-6.8..+0.4), black topsides (+0.4..+4.4)
	_st_add_box(st_t2, Vector3(0.0, -3.20, 3.0), Vector3(21.0, 7.20, 82.0), c_hull_red)
	_st_add_box(st_t2, Vector3(0.0,  2.40, 3.0), Vector3(21.0, 4.00, 82.0), c_hull_black)
	# Crisp white waterline plimsoll boot-top band
	_st_add_box(st_t2, Vector3(0.0,  0.42, 3.0), Vector3(21.14, 0.36, 82.2), c_boot_white)
	# Rust-red main cargo deck plating
	_st_add_box(st_t2, Vector3(0.0,  4.48, 3.0), Vector3(20.6, 0.18, 81.4), c_deck_rust)

	# Streamlined Tapered Bow Sections (Z[-57.5..-38.0]) + Bulbous Bow + Raised Forecastle
	var bow_z: PackedFloat32Array = [-38.0, -44.0, -49.5, -54.0, -57.5]
	var bow_w: PackedFloat32Array = [21.0, 17.6, 12.6, 6.8, 1.8]
	for bi in range(bow_z.size() - 1):
		var zc := (bow_z[bi] + bow_z[bi + 1]) * 0.5
		var zl := absf(bow_z[bi + 1] - bow_z[bi]) + 0.15
		var bw := (bow_w[bi] + bow_w[bi + 1]) * 0.5
		_st_add_box(st_t2, Vector3(0.0, -3.20, zc), Vector3(bw * 0.94, 7.20, zl), c_hull_red)
		_st_add_box(st_t2, Vector3(0.0,  2.55, zc), Vector3(bw, 4.30, zl), c_hull_black)
		_st_add_box(st_t2, Vector3(0.0,  4.76, zc), Vector3(bw * 0.96, 0.22, zl), c_deck_rust)
	# Protruding Red Bulbous Bow nose
	_st_add_cyl(st_t2, Vector3(0.0, -2.8, -56.8), 1.65, 2.15, 5.4, c_hull_red, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Raised Bow Forecastle Bulwark & Mooring Fairlead House
	_st_add_box(st_t2, Vector3(0.0, 5.45, -49.2), Vector3(11.6, 1.40, 11.0), c_hull_black)
	_st_add_box(st_t2, Vector3(0.0, 6.20, -49.2), Vector3(11.2, 0.16, 10.6), c_deck_rust)

	# Streamlined Transom Stern Sections (Z[+44.0..+57.5])
	_st_add_box(st_t2, Vector3(0.0, -2.50, 49.0), Vector3(18.6, 5.80, 10.2), c_hull_red)
	_st_add_box(st_t2, Vector3(0.0,  2.40, 50.8), Vector3(18.2, 4.00, 13.6), c_hull_black)
	_st_add_box(st_t2, Vector3(0.0,  4.48, 50.8), Vector3(17.8, 0.18, 13.2), c_deck_rust)

	# Raised Rust-Red Cargo Oil Tank Trunking along Deck (Z[-36..+26], 6 crude oil storage hold bays)
	for ti in range(6):
		var tz := -30.5 + float(ti) * 10.6
		_st_add_box(st_t2, Vector3(0.0, 5.20, tz), Vector3(15.4, 1.25, 8.8), c_tank_red)

	# White 5-Tier Stern Accommodation Superstructure Tower (Z[+32..+51], Y = 4.5..18.8m)
	_st_add_box(st_t2, Vector3(0.0,  7.40, 41.5), Vector3(16.8, 5.80, 18.2), c_accom_white)
	_st_add_box(st_t2, Vector3(0.0, 11.80, 40.5), Vector3(14.8, 3.20, 14.4), c_accom_white)
	_st_add_box(st_t2, Vector3(0.0, 14.80, 39.2), Vector3(13.2, 2.80, 10.8), c_accom_white)
	# Wide Panoramic Navigation Bridge & Port/Starboard Bridge Wings
	_st_add_box(st_t2, Vector3(0.0, 17.55, 37.8), Vector3(21.4, 2.70, 5.2), c_accom_white)
	_st_add_box(st_t2, Vector3(0.0, 17.65, 35.16), Vector3(16.6, 1.15, 0.14), c_bridge_glass)
	# Signature Energy-Orange Corporate Stripe on Accommodation Front
	_st_add_box(st_t2, Vector3(0.0, 15.95, 33.76), Vector3(13.2, 0.45, 0.12), c_crane_org)

	# Tall Red & Black Exhaust Funnel Aft of Bridge (Z = +47.2, Y = 14.8..22.8m)
	_st_add_box(st_t2, Vector3(0.0, 18.20, 47.4), Vector3(3.8, 6.80, 5.4), c_funnel_red)
	_st_add_box(st_t2, Vector3(0.0, 21.85, 47.6), Vector3(3.85, 1.20, 5.45), c_funnel_blk)
	_st_add_cyl(st_t2, Vector3(-0.7, 22.85, 47.8), 0.42, 0.46, 1.2, c_funnel_blk, 8)
	_st_add_cyl(st_t2, Vector3( 0.7, 22.85, 47.8), 0.42, 0.46, 1.2, c_funnel_blk, 8)

	# --- TIER 1 DECK PIPING, MANIFOLDS, CATWALK, CRANE, LIFEBOATS & MARKINGS (culled > 2200m!) ---
	# Elevated Central Steel Catwalk Spine running from Accommodation (Z=+32) forward to Forecastle (Z=-44)
	_st_add_box(st_t1_deck, Vector3(0.0, 6.25, -6.0), Vector3(1.85, 0.14, 76.0), c_pipe_silver)
	for cz in range(-40, 34, 8):
		_st_add_box(st_t1_deck, Vector3(0.0, 5.40, float(cz)), Vector3(1.80, 1.60, 0.18), c_hull_black)

	# Parallel Longitudinal Crude & Inert-Gas Deck Pipe Racks on Port & Starboard of Catwalk
	for px: float in [-2.6, -1.8, 1.8, 2.6]:
		var p_col := c_pipe_yel if absf(px) > 2.2 else c_pipe_silver
		_st_add_cyl(st_t1_deck, Vector3(px, 6.10, -6.0), 0.24, 0.24, 74.0, p_col, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Midships Crude Offloading Manifold Station (Z = -2.0, X[-9.5..+9.5]) + Transverse Collector Pipes
	_st_add_box(st_t1_deck, Vector3(0.0, 6.10, -2.0), Vector3(18.6, 1.40, 3.2), c_hull_black)
	for mz: float in [-2.8, -2.0, -1.2]:
		_st_add_cyl(st_t1_deck, Vector3(0.0, 6.95, mz), 0.28, 0.28, 18.8, c_pipe_yel, 8, Vector3(0.0, 0.0, PI * 0.5))
	# Midships Hose-Handling Hydraulic Crane on Starboard (X=+6.8, Z=-2.0)
	_st_add_cyl(st_t1_deck, Vector3(6.8, 7.6, -2.0), 0.62, 0.78, 3.8, c_crane_org, 10)
	_st_add_box(st_t1_deck, Vector3(6.8, 9.8, -2.0), Vector3(1.6, 1.4, 2.2), c_crane_org)
	_st_add_strut(st_t1_deck, Vector3(6.8, 10.2, -2.6), Vector3(2.4, 15.2, -13.0), 0.26, c_crane_org, 8)
	_st_add_strut(st_t1_deck, Vector3(2.4, 15.2, -13.0), Vector3(2.4, 9.4, -13.0), 0.04, c_pipe_silver, 5)

	# Bow Offloading Mooring Turret, Hawser Winch & Loading Manifold at Z = -53.2
	_st_add_cyl(st_t1_deck, Vector3(0.0, 7.45, -52.5), 1.45, 1.75, 2.6, c_pipe_yel, 12)
	_st_add_box(st_t1_deck, Vector3(0.0, 6.80, -47.5), Vector3(4.6, 1.30, 2.4), c_hull_black)
	_st_add_strut(st_t1_deck, Vector3(0.0, 6.35, -42.0), Vector3(0.0, 6.80, -53.0), 0.28, c_crane_org, 8)

	# Stern Winching Helideck Circle on Poop Deck (Z = +52.5) + Twin Orange Lifeboats on Stern Davits
	_st_add_cyl(st_t1_deck, Vector3(0.0, 4.62, 52.8), 4.6, 4.6, 0.06, c_green_heli, 20)
	_st_add_cyl(st_t1_deck, Vector3(0.0, 4.66, 52.8), 4.0, 4.0, 0.04, c_pipe_yel, 20)
	_st_add_cyl(st_t1_deck, Vector3(0.0, 4.69, 52.8), 3.6, 3.6, 0.04, c_green_heli, 20)
	for side_x: float in [-9.2, 9.2]:
		_st_add_box(st_t1_deck, Vector3(side_x, 10.6, 44.5), Vector3(1.85, 1.45, 6.2), c_lifeboat_org)

	# Accommodation Cabin Window Rows matched flush to each stepped-in superstructure tier (zero floating windows!)
	# Tier 1 (X=+/-8.40, Z[32.4..50.6], Y[4.5..10.3]): side windows placed aft of tank gauge (Z[38.4..48.0])
	for wy1: float in [6.4, 8.4]:
		_st_add_box(st_t1_deck, Vector3(0.0, wy1, 32.35), Vector3(11.6, 0.72, 0.10), c_bridge_glass)
		_st_add_box(st_t1_deck, Vector3(-8.44, wy1, 43.2), Vector3(0.10, 0.72, 9.6), c_bridge_glass)
		_st_add_box(st_t1_deck, Vector3( 8.44, wy1, 43.2), Vector3(0.10, 0.72, 9.6), c_bridge_glass)
	# Tier 2 (X=+/-7.40, Z[33.3..47.7], Y[10.2..13.4])
	_st_add_box(st_t1_deck, Vector3(0.0, 12.2, 33.25), Vector3(11.6, 0.72, 0.10), c_bridge_glass)
	_st_add_box(st_t1_deck, Vector3(-7.44, 12.2, 40.5), Vector3(0.10, 0.72, 10.5), c_bridge_glass)
	_st_add_box(st_t1_deck, Vector3( 7.44, 12.2, 40.5), Vector3(0.10, 0.72, 10.5), c_bridge_glass)
	# Tier 3 (X=+/-6.60, Z[33.8..44.6], Y[13.4..16.2])
	_st_add_box(st_t1_deck, Vector3(0.0, 15.0, 33.75), Vector3(10.8, 0.72, 0.10), c_bridge_glass)
	_st_add_box(st_t1_deck, Vector3(-6.64, 15.0, 39.2), Vector3(0.10, 0.72, 8.2), c_bridge_glass)
	_st_add_box(st_t1_deck, Vector3( 6.64, 15.0, 39.2), Vector3(0.10, 0.72, 8.2), c_bridge_glass)

	# White Corporate Hull Side Banding ("FSO TRƯỜNG SA-01" visual registration bar on Port & Stbd)
	_st_add_box(st_t1_deck, Vector3(-10.56, 3.25, -8.0), Vector3(0.08, 0.92, 24.0), c_boot_white)
	_st_add_box(st_t1_deck, Vector3( 10.56, 3.25, -8.0), Vector3(0.08, 0.92, 24.0), c_boot_white)
	_st_add_box(st_t1_deck, Vector3(-10.58, 3.25, -8.0), Vector3(0.06, 0.36, 20.0), c_crane_org)
	_st_add_box(st_t1_deck, Vector3( 10.58, 3.25, -8.0), Vector3(0.06, 0.36, 20.0), c_crane_org)

	# Bridge Roof Radar Mast & Aft Communications Mast
	_st_add_cyl(st_t1_deck, Vector3(0.0, 21.8, 38.0), 0.22, 0.42, 6.2, c_accom_white, 8)
	_st_add_box(st_t1_deck, Vector3(0.0, 22.8, 38.0), Vector3(4.6, 0.16, 0.18), c_accom_white)

	# Perimeter Deck Stanchion Railings
	for side_r: float in [-10.2, 10.2]:
		_st_add_box(st_t1_deck, Vector3(side_r, 5.45, -2.0), Vector3(0.08, 0.08, 72.0), c_accom_white)
		_st_add_box(st_t1_deck, Vector3(side_r, 5.00, -2.0), Vector3(0.06, 0.06, 72.0), c_accom_white)

	# Recessed Dark Backing Frames for Live Port & Starboard Cargo Tank-Level Bars flush on Tier 1 hull walls (Y=5.4..9.8m!)
	var c_frame_dk := Color(0.08, 0.10, 0.14)
	_st_add_box(st_t1_deck, Vector3(-8.48, 7.60, 36.2), Vector3(0.12, 4.40, 1.70), c_frame_dk)
	_st_add_box(st_t1_deck, Vector3( 8.48, 7.60, 36.2), Vector3(0.12, 4.40, 1.70), c_frame_dk)

	# --- TIER 1 EMISSIVE NAVIGATION & DECK WORK LIGHTS (0 dynamic lights!) ---
	_st_add_sphere(st_t1_nav, Vector3(-10.6, 17.9, 37.2), 0.28, c_nav_red, 8, 5)
	_st_add_sphere(st_t1_nav, Vector3( 10.6, 17.9, 37.2), 0.28, c_nav_grn, 8, 5)
	_st_add_sphere(st_t1_nav, Vector3(0.0, 25.0, 38.0), 0.32, c_nav_wht, 8, 5)
	_st_add_sphere(st_t1_nav, Vector3(0.0, 10.4, -52.5), 0.30, c_nav_wht, 8, 5)
	for lx: float in [-5.5, 5.5]:
		_st_add_box(st_t1_nav, Vector3(lx, 18.7, 35.1), Vector3(1.10, 0.24, 0.12), c_nav_wht)

	# --- COMMIT TIER 2 & TIER 1 MESHES ---
	var t2_mi := MeshInstance3D.new()
	t2_mi.name = "FSO_Tier2_MacroHullMesh"
	t2_mi.set_meta("no_batch", true)
	t2_mi.mesh = _commit_vc_mesh(st_t2, 0.78, 0.12, 0.22)
	t2_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t2_mi.visibility_range_end = 0.0
	t2_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_tilt_pivot.add_child(t2_mi)

	var t1_deck_mi := MeshInstance3D.new()
	t1_deck_mi.name = "FSO_Tier1_DeckPipingAndDetails"
	t1_deck_mi.set_meta("no_batch", true)
	t1_deck_mi.mesh = _commit_vc_mesh(st_t1_deck, 0.74, 0.18, 0.24)
	t1_deck_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t1_deck_mi.visibility_range_end = TIER1_VIS_END
	t1_deck_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_tilt_pivot.add_child(t1_deck_mi)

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

	# Rotating X-Band Radar Bar atop Mast (1 DC, culled > 1200m!)
	_radar_pivot = Node3D.new()
	_radar_pivot.name = "FSORadarPivot"
	_radar_pivot.position = Vector3(0.0, 24.4, 38.0)
	_hull_tilt_pivot.add_child(_radar_pivot)
	var st_r := SurfaceTool.new()
	st_r.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_box(st_r, Vector3.ZERO, Vector3(3.2, 0.26, 0.28), c_accom_white)
	var r_mi := MeshInstance3D.new()
	r_mi.mesh = _commit_vc_mesh(st_r, 0.70, 0.14, 0.22)
	r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r_mi.visibility_range_end = 1200.0
	r_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_radar_pivot.add_child(r_mi)


# ==============================================================================
# 2. LIVE CARGO TANK-LEVEL INDICATOR BARS (1 DC DUAL BAR SYNCED TO OilGasManager.fso_cargo_pct)
# ==============================================================================
func _build_live_tank_level_bars() -> void:
	_tank_bar_mat = StandardMaterial3D.new()
	_tank_bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tank_bar_mat.albedo_color = Color(0.18, 0.94, 0.48)

	# Single consolidated dual-side ArrayMesh anchored at bottom Y = 5.60 -> scaling scale.y fills Y = 5.60..9.60 flush on Tier 1!
	var st_bars := SurfaceTool.new()
	st_bars.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_add_box(st_bars, Vector3(-8.54, 2.00, 36.2), Vector3(0.08, 4.00, 1.30), Color.WHITE)
	_st_add_box(st_bars, Vector3( 8.54, 2.00, 36.2), Vector3(0.08, 4.00, 1.30), Color.WHITE)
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


# ==============================================================================
# 3. YELLOW SPM CALM MOORING BUOY (475, 0, 2690) & ORANGE FLOATING OFFLOADING HOSE
# ==============================================================================
func _build_spm_buoy_and_floating_hose() -> void:
	# Unrotated root local offsets relative to FSO_POS (550, 0, 2710)
	var spm_local := FSO_SPM_POS - FSO_POS               # (-75.0, 0.0, -20.0) -> world (475, 0, 2690)
	var rig_local := RIG_EAST_MANIFOLD_POS - FSO_POS     # (-312.0, 0.0, -84.0) -> world (238, 0, 2626)
	# FSO bow mooring fairlead world-relative local position at FSO_YAW = 0.28
	var bow_fwd := Vector3(-sin(FSO_YAW), 0.0, -cos(FSO_YAW))
	var fso_bow_local := bow_fwd * 55.5 + Vector3(0.0, 0.45, 0.0)

	var c_spm_yel := Color(0.96, 0.78, 0.08)
	var c_spm_blk := Color(0.14, 0.16, 0.18)
	var c_spm_red := Color(0.86, 0.18, 0.12)
	var c_hose_org := Color(0.98, 0.42, 0.06)
	var c_hose_band := Color(0.12, 0.13, 0.15)
	var c_hawser := Color(0.82, 0.80, 0.72)

	# 3A. Yellow SPM CALM Mooring Buoy (bobs gently on ocean waves when near!)
	_spm_buoy_pivot = Node3D.new()
	_spm_buoy_pivot.name = "FSOSPMBuoyPivot"
	_spm_buoy_pivot.position = spm_local
	add_child(_spm_buoy_pivot)

	var st_spm := SurfaceTool.new()
	st_spm.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Heavy cylindrical steel CALM buoy body (radius 4.6m) + black rubber fender skirt
	_st_add_cyl(st_spm, Vector3(0.0, 0.35, 0.0), 4.60, 4.60, 2.40, c_spm_yel, 16)
	_st_add_cyl(st_spm, Vector3(0.0, 0.45, 0.0), 4.82, 4.82, 0.65, c_spm_blk, 16)
	# Rotating product swivel turntable & pipe manifold arm on top
	_st_add_cyl(st_spm, Vector3(0.0, 1.95, 0.0), 2.10, 2.40, 0.90, c_spm_red, 12)
	_st_add_box(st_spm, Vector3(0.0, 2.65, 0.0), Vector3(5.6, 0.45, 1.2), c_spm_yel)
	# Navigation lattice mast & red topmark beacon
	_st_add_cyl(st_spm, Vector3(0.0, 4.65, 0.0), 0.18, 0.28, 3.80, c_spm_yel, 8)
	_st_add_sphere(st_spm, Vector3(0.0, 6.75, 0.0), 0.36, c_spm_red, 8, 5)
	# Submerged mooring chain stubs
	for ci in range(4):
		var a := float(ci) * PI * 0.5 + 0.4
		var p_top := Vector3(cos(a) * 4.2, -0.8, sin(a) * 4.2)
		var p_bot := Vector3(cos(a) * 8.2, -8.5, sin(a) * 8.2)
		_st_add_strut(st_spm, p_top, p_bot, 0.12, c_spm_blk, 5)

	var spm_mi := MeshInstance3D.new()
	spm_mi.name = "FSO_Tier1_SPMBuoyMesh"
	spm_mi.set_meta("no_batch", true)
	spm_mi.mesh = _commit_vc_mesh(st_spm, 0.68, 0.16, 0.24)
	spm_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spm_mi.visibility_range_end = TIER1_VIS_END
	spm_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_spm_buoy_pivot.add_child(spm_mi)

	# 3B. Segmented Bright-Orange Floating Offloading Hose (Rig East Manifold -> SPM -> FSO Bow) (1 DC!)
	var st_hose := SurfaceTool.new()
	st_hose.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Leg 1: Rig East Manifold (-312, 0.15, -84) -> SPM Buoy (-75, 0.25, -20) with gentle marine S-curve
	var segs_leg1 := 24
	var prev_p := rig_local + Vector3(0.0, 0.20, 0.0)
	for i in range(1, segs_leg1 + 1):
		var u := float(i) / float(segs_leg1)
		var base_p := rig_local.lerp(spm_local, u)
		var curve_lat := sin(u * PI) * 14.0
		var cur_p := Vector3(base_p.x, 0.22, base_p.z + curve_lat)
		_st_add_strut(st_hose, prev_p, cur_p, 0.46, c_hose_org, 8)
		# Dark buoyancy collar ring between hose segments
		_st_add_cyl(st_hose, cur_p, 0.60, 0.60, 0.48, c_hose_band, 8, Vector3(0.0, 0.0, PI * 0.5))
		prev_p = cur_p

	# Leg 2: SPM Buoy (-75, 0.25, -20) -> FSO Bow Loading Manifold curving NW outside FSO bow hull (zero hull penetration!)
	var segs_leg2 := 10
	prev_p = spm_local + Vector3(0.0, 0.35, 0.0)
	for i in range(1, segs_leg2 + 1):
		var u := float(i) / float(segs_leg2)
		var base_p := spm_local.lerp(fso_bow_local, u)
		var sweep_z := -sin(u * PI) * 12.5
		var cur_p := Vector3(base_p.x, lerpf(0.28, 1.40, u * u), base_p.z + sweep_z)
		_st_add_strut(st_hose, prev_p, cur_p, 0.44, c_hose_org, 8)
		_st_add_cyl(st_hose, cur_p, 0.56, 0.56, 0.42, c_hose_band, 8, Vector3(0.0, 0.0, PI * 0.5))
		prev_p = cur_p

	var hose_mi := MeshInstance3D.new()
	hose_mi.name = "FSO_Tier1_FloatingHoseMesh"
	hose_mi.set_meta("no_batch", true)
	hose_mi.mesh = _commit_vc_mesh(st_hose, 0.72, 0.06, 0.22)
	hose_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hose_mi.visibility_range_end = TIER1_VIS_END
	hose_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(hose_mi)

	# Dynamic Taut Nylon Mooring Hawser linking SPM turntable -> live FSO Bow Fairlead (tracks draft & wave heave!)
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
	_update_hawser_transform()


func _build_colliders() -> void:
	# [H1] Parent static Layer-1 colliders directly to stationary FSOTanker root (self)
	# so ocean wave heave/pitch/roll on visual pivots NEVER churns Jolt's static broadphase every frame!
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

	# Layer-1 SPM Buoy Collider on stationary FSOTanker root (zero broadphase churn!)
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
# 4. LIVE DRAFT SHIFT, TANK BAR & GENTLE WAVE HEAVE/ROLL (ZERO ALLOC!)
# ==============================================================================
func _sync_cargo_visuals(immediate: bool, dt: float) -> void:
	var cargo_pct := 38.0
	var offloading := false
	if _oil_mgr != null and is_instance_valid(_oil_mgr):
		cargo_pct = clampf(float(_oil_mgr.get("fso_cargo_pct")), 0.0, 100.0)
		offloading = bool(_oil_mgr.get("fso_offloading"))

	# Waterline draft shift: 0% ballast = +1.25m high, 100% laden = -1.15m deep in water!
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
	# Heavy 150,000-ton FSO damped inertia: gentle slow swell heave, roll & pitch
	var b4: Vector4 = _ocean_physics.sample_vessel_buoyancy_4pt(pos_xz, fwd2, right2, 46.0, 9.5)
	var alpha := clampf(dt * 1.6, 0.0, 1.0)
	_cur_heave_y = lerpf(_cur_heave_y, b4.x * 0.48, alpha)
	_cur_pitch = lerpf(_cur_pitch, clampf(b4.y * 0.34, -0.055, 0.055), alpha)
	_cur_roll = lerpf(_cur_roll, clampf(b4.z * 0.42, -0.075, 0.075), alpha)

	_vessel_pivot.position.y = _cur_draft_y + _cur_heave_y
	_hull_tilt_pivot.rotation = Vector3(_cur_pitch, 0.0, _cur_roll)

	if _spm_buoy_pivot != null:
		var spm_w := global_position + (FSO_SPM_POS - FSO_POS)
		var spm_y: float = float(_ocean_physics.sample_wave_height(spm_w.x, spm_w.z))
		_spm_buoy_pivot.position.y = lerpf(_spm_buoy_pivot.position.y, spm_y * 0.78, clampf(dt * 3.0, 0.0, 1.0))
		_spm_buoy_pivot.rotation.z = sin(_anim_t * 1.1) * 0.06
	_update_hawser_transform()


func _update_hawser_transform() -> void:
	if _hawser_mi == null or _spm_buoy_pivot == null or _vessel_pivot == null or _hull_tilt_pivot == null:
		return
	var p_spm := _spm_buoy_pivot.position + Vector3(0.0, 1.65, 0.0)
	var p_bow := _vessel_pivot.transform * (_hull_tilt_pivot.transform * Vector3(0.0, 6.65, -53.8))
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
# SURFACE TOOL HELPERS (PURE CPU)
# ==============================================================================
func _st_add_strut(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, col: Color, segs: int = 8) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return
	var mid := (a + b) * 0.5
	var dir := diff / length
	var ref_vec := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := ref_vec.cross(dir).normalized()
	var z_axis := x_axis.cross(dir).normalized()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = segs
	cm.rings = 1
	_st_append_prim(st, cm, Transform3D(Basis(x_axis, dir, z_axis), mid), col)


func _st_add_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	_st_append_prim(st, bm, Transform3D(Basis.from_euler(rot_euler), pos), col)


func _st_add_cyl(
	st: SurfaceTool,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	_st_append_prim(st, cm, Transform3D(Basis.from_euler(rot_euler), pos), col)


func _st_add_sphere(st: SurfaceTool, pos: Vector3, rad: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = segs
	sm.rings = rings
	_st_append_prim(st, sm, Transform3D(Basis.IDENTITY, pos), col)


func _st_append_prim(st: SurfaceTool, prim: PrimitiveMesh, xform: Transform3D, col: Color) -> void:
	var arrs := prim.get_mesh_arrays()
	if arrs.size() < Mesh.ARRAY_MAX:
		return
	var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
	if not (verts_v is PackedVector3Array):
		return
	var verts := verts_v as PackedVector3Array
	var nrms_v: Variant = arrs[Mesh.ARRAY_NORMAL]
	var has_nrm := (nrms_v is PackedVector3Array) and (nrms_v as PackedVector3Array).size() == verts.size()
	var nrms: PackedVector3Array = (nrms_v as PackedVector3Array) if has_nrm else PackedVector3Array()
	var idxs_v: Variant = arrs[Mesh.ARRAY_INDEX]
	var has_idx := (idxs_v is PackedInt32Array) and not (idxs_v as PackedInt32Array).is_empty()
	var idxs: PackedInt32Array = (idxs_v as PackedInt32Array) if has_idx else PackedInt32Array()
	var norm_basis := xform.basis.inverse().transposed()
	if has_idx:
		for k in range(idxs.size()):
			var vi := idxs[k]
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.add_vertex(xform * verts[vi])
	else:
		for vi in range(verts.size()):
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.add_vertex(xform * verts[vi])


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
