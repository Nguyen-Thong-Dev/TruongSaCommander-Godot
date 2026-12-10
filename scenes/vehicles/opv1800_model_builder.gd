class_name OPV1800ModelBuilder
extends RefCounted

## Damen OPV 1800 -- Vietnam Coast Guard Offshore Patrol Vessel CSB 8005 (v14.0.0)
## Procedural SurfaceTool Architecture -- Strict iOS Metal Budget (0 Dynamic Outdoor Lights, cast_shadow=OFF):
## - Length 83.0m (Z in [-41.5 .. +41.5], Bow = -Z, Stern = +Z), Beam 13.7m (X in [-6.85 .. +6.85]), Draft 3.6m
## - Signature Damen Sea Axe Bow: vertical razor-sharp axe stem & deep wave-piercing forefoot
## - 1-DC CSB-8002 Standard Livery Atlas (1024x1024 -> 512x512 Lanczos + Mipmaps, ALPHA_SCISSOR=0.42, 0 Label3D):
##   * 2 authentic Vietnam Coast Guard racing stripes (wide Orange-Red fwd + gap + narrow Navy aft, 16.4 deg fwd)
##   * Vietnam Coast Guard Shield Emblem centered on Orange-Red stripe on both flanks
##   * Bold Vietnamese stencil "CANH SAT BIEN VIET NAM" on both superstructure sides
##   * Bold "CSB 8005" on both bow flanks & stern transom; "VIETNAM COAST GUARD" on both white aft hull sides
##   * Twin funnel Vietnam National Flags + Aft Helideck aiming circle & 'H'
## - Seamless 3-Deck Interior (0 Scene Load, hidden externally -> 0 DC outside):
##   1) Bridge Deck (Y=11.40m): upgraded 360-deg Bridge, helm, 3 displays, 2 officer chairs + Captain chair,
##      chart table, overhead panel, 2 bridge wings w/ pelorus & binoculars, U-turn interior stairs down
##   2) Main Deck (Y=5.05m): CIC, Central Corridor, SAR Medical Room, Officers/Crew Quarters + Galley/Mess,
##      passable port/stbd main deck doors & aft helideck door
##   3) Machinery Deck (Y=1.95m): Logistics & SAR Equipment Bay + Twin MTU Main Engine Room + Windowed ECR Booth
##   * At most 2 shadowless OmniLight3D inside lower interior, DEFAULT OFF (visible = false)
## - 5 Real IslandNPC Shipboard Duty Stations exported via SHIPBOARD_CREW_STATIONS (0 dummy crew!)

const HULL_LENGTH_M: float = 83.0
const HULL_HALF_LEN_M: float = 41.5
const HULL_BEAM_M: float = 13.7
const HULL_HALF_BEAM_M: float = 6.85
const HULL_DRAFT_M: float = 3.6
const MAIN_DECK_Y: float = 4.65
const MAIN_DECK_INT_Y: float = 5.05
const MACHINERY_DECK_Y: float = 1.95
const MID_LANDING_Y: float = 8.25
const UPPER_DECK_Y: float = 8.80
const BRIDGE_FLOOR_Y: float = 11.40
const BRIDGE_ROOF_Y: float = 14.20
const HELIDECK_CENTER_LOCAL := Vector3(0.0, 4.65, 28.5)

## 5 Real IslandNPC Shipboard Duty Stations (synced 1:1 with LivingIslandAI via OPV1800Vessel.bind_living_ai)
const SHIPBOARD_CREW_STATIONS: Array[Dictionary] = [
	{
		"npc_id": "csb8005_cpt",
		"role": "Thuyen truong CSB 8005",
		"station_label": "Bridge / Starboard Wing",
		"pos": Vector3(2.45, 11.40, -9.30),
		"yaw": 0.0,
		"pose": "sit_talk",
		"prop": "none",
		"seated": true,
		"seat_height": 0.525,
		"alt_pos": Vector3(5.25, 11.40, -8.10),
		"alt_yaw": -0.35,
		"alt_pose": "binoculars_look",
		"alt_prop": "binoculars",
		"alt_seated": false,
		"in_lower_interior": false,
		"default_body_type": "male_adult",
	},
	{
		"npc_id": "csb8005_pol",
		"role": "Chinh tri vien CSB 8005",
		"station_label": "CIC Tactical Map",
		"pos": Vector3(-1.40, 5.05, -6.70),
		"yaw": 0.0,
		"pose": "brief_tactical_map",
		"prop": "none",
		"seated": false,
		"seat_height": 0.46,
		"alt_pos": Vector3(-1.40, 5.05, -6.70),
		"alt_yaw": 0.0,
		"alt_pose": "read_tactical_map",
		"alt_prop": "none",
		"alt_seated": false,
		"in_lower_interior": true,
		"default_body_type": "male_adult",
	},
	{
		"npc_id": "csb8005_xo",
		"role": "Pho Thuyen truong CSB 8005",
		"station_label": "Bridge Helm Console",
		"pos": Vector3(-2.30, 11.40, -9.60),
		"yaw": 0.0,
		"pose": "type_console",
		"prop": "none",
		"seated": true,
		"seat_height": 0.525,
		"alt_pos": Vector3(-2.30, 11.40, -9.60),
		"alt_yaw": 0.0,
		"alt_pose": "sit_talk",
		"alt_prop": "none",
		"alt_seated": true,
		"in_lower_interior": false,
		"default_body_type": "male_adult",
	},
	{
		"npc_id": "csb8005_rhib",
		"role": "Si quan Tuan tra & RHIB",
		"station_label": "RHIB Deck / Port Wing",
		"pos": Vector3(5.85, 4.65, 2.25),
		"yaw": -1.42,
		"pose": "patrol_talk",
		"prop": "none",
		"seated": false,
		"seat_height": 0.46,
		"alt_pos": Vector3(-5.25, 11.40, -8.10),
		"alt_yaw": 0.35,
		"alt_pose": "binoculars_look",
		"alt_prop": "binoculars",
		"alt_seated": false,
		"in_lower_interior": false,
		"default_body_type": "male_adult",
	},
	{
		"npc_id": "csb8005_med",
		"role": "Quan y & Cuu ho CSB 8005",
		"station_label": "SAR Medical Room",
		"pos": Vector3(-2.15, 5.05, 5.80),
		"yaw": 1.57,
		"pose": "examine_med",
		"prop": "stethoscope",
		"seated": false,
		"seat_height": 0.46,
		"alt_pos": Vector3(-2.15, 5.05, 5.80),
		"alt_yaw": 1.52,
		"alt_pose": "inspect_cargo",
		"alt_prop": "clipboard",
		"alt_seated": false,
		"in_lower_interior": true,
		"default_body_type": "female_adult",
	},
]

# Cached shared PBR meshes / materials / textures (released cleanly via clear_caches())
static var _cached_hull_mesh: ArrayMesh = null
static var _cached_livery_mesh: ArrayMesh = null
static var _cached_bridge_glass_mesh: ArrayMesh = null
static var _cached_emissive_mesh: ArrayMesh = null
static var _cached_lower_interior_mesh: ArrayMesh = null
static var _cached_lower_emissive_mesh: ArrayMesh = null
static var _cached_lower_glass_mesh: ArrayMesh = null
static var _cached_gun_cupola_mesh: ArrayMesh = null
static var _cached_gun_barrel_mesh: ArrayMesh = null
static var _cached_wc_nozzle_mesh: ArrayMesh = null
static var _cached_radar_mesh: ArrayMesh = null
static var _cached_davit_arms_mesh: ArrayMesh = null
static var _cached_davit_cables_mesh: ArrayMesh = null
static var _cached_propeller_mesh: ArrayMesh = null
static var _cached_rudder_mesh: ArrayMesh = null
static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_interior_mat: StandardMaterial3D = null
static var _cached_livery_mat: StandardMaterial3D = null
static var _cached_livery_tex: ImageTexture = null
static var _cached_glass_mat: StandardMaterial3D = null
static var _cached_emissive_mat: StandardMaterial3D = null
static var _cached_mooring_mat: StandardMaterial3D = null
static var _cached_occluder: ArrayOccluder3D = null

# Palette -- Vietnam Coast Guard Damen OPV 1800
const C_HULL_WHITE    := Color(0.94, 0.95, 0.96)
const C_SUPER_WHITE   := Color(0.92, 0.94, 0.96)
const C_PANEL_OFFW    := Color(0.84, 0.87, 0.90)
const C_ANTIFOUL_RED  := Color(0.56, 0.14, 0.12)
const C_BOOT_BLACK    := Color(0.11, 0.13, 0.16)
const C_DECK_GREY     := Color(0.32, 0.36, 0.40)
const C_HELIDECK_DARK := Color(0.22, 0.25, 0.29)
const C_STEEL_DARK    := Color(0.19, 0.22, 0.26)
const C_STEEL_MID     := Color(0.42, 0.46, 0.52)
const C_MAST_PANEL    := Color(0.24, 0.28, 0.34)
const C_CSB_BLUE      := Color(0.08, 0.18, 0.44)
const C_CSB_ORANGE    := Color(0.94, 0.32, 0.10)
const C_FIRE_RED      := Color(0.84, 0.14, 0.14)
const C_SAFETY_YELLOW := Color(0.94, 0.78, 0.14)
const C_WOOD_TRIM     := Color(0.46, 0.31, 0.19)
const C_BRONZE        := Color(0.78, 0.58, 0.24)
const C_CONSOLE_DARK  := Color(0.15, 0.18, 0.22)
const C_SEAT_NAVY     := Color(0.14, 0.22, 0.36)


static func clear_caches() -> void:
	_cached_hull_mesh = null
	_cached_livery_mesh = null
	_cached_bridge_glass_mesh = null
	_cached_emissive_mesh = null
	_cached_lower_interior_mesh = null
	_cached_lower_emissive_mesh = null
	_cached_lower_glass_mesh = null
	_cached_gun_cupola_mesh = null
	_cached_gun_barrel_mesh = null
	_cached_wc_nozzle_mesh = null
	_cached_radar_mesh = null
	_cached_davit_arms_mesh = null
	_cached_davit_cables_mesh = null
	_cached_propeller_mesh = null
	_cached_rudder_mesh = null
	_cached_hull_mat = null
	_cached_interior_mat = null
	_cached_livery_mat = null
	_cached_livery_tex = null
	_cached_glass_mat = null
	_cached_emissive_mat = null
	_cached_mooring_mat = null
	_cached_occluder = null


# ==============================================================================
# MAIN BUILD ENTRY POINT
# ==============================================================================

static func build_vessel(parent: Node3D) -> Dictionary:
	var model_root := Node3D.new()
	model_root.name = "OPV1800ModelRoot"
	model_root.set_meta("no_batch", true)
	parent.add_child(model_root)

	# 1. DC 1: Main Sea Axe Hull + Faceted Stealth Superstructure + I-Mast + Upgraded 360 Bridge
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "OPV_ExteriorHull"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 5600.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(hull_mi)

	# 2. DC 2: 1-DC CSB-8002 Standard Livery Atlas (2 Stripes + Shield + Stencil Text + Funnel Flags + Helideck H)
	var livery_mi := MeshInstance3D.new()
	livery_mi.name = "OPV_LiveryAndHelideck"
	livery_mi.mesh = _get_or_build_livery_mesh()
	livery_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	livery_mi.visibility_range_end = 1400.0
	livery_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(livery_mi)

	# 3. DC 3: 360-deg Reverse-Raked Anti-Glare Panoramic Bridge Glass
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "OPV_BridgeGlass"
	glass_mi.set_meta("no_batch", true)
	glass_mi.mesh = _get_or_build_bridge_glass_mesh()
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_mi.visibility_range_end = 900.0
	glass_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(glass_mi)

	# 4. DC 4: Emissive Nav Lights + Helideck LEDs + Mast Lights + 3 Bridge Screens + Overhead Panel (0 Dynamic Lights)
	var emissive_mi := MeshInstance3D.new()
	emissive_mi.name = "OPV_EmissiveLights"
	emissive_mi.mesh = _get_or_build_emissive_mesh()
	emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emissive_mi.visibility_range_end = 2200.0
	emissive_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(emissive_mi)

	# 5. Seamless 3-Deck Lower Interior Group (hidden externally -> 0 DC outside! Shown only when player walks onboard)
	var lower_interior_group := Node3D.new()
	lower_interior_group.name = "LowerInteriorGroup"
	lower_interior_group.visible = false
	model_root.add_child(lower_interior_group)

	var lower_int_mi := MeshInstance3D.new()
	lower_int_mi.name = "OPV_LowerInterior"
	lower_int_mi.mesh = _get_or_build_lower_interior_mesh()
	lower_int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_int_mi.visibility_range_end = 120.0
	lower_int_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	lower_interior_group.add_child(lower_int_mi)

	var lower_emissive_mi := MeshInstance3D.new()
	lower_emissive_mi.name = "OPV_LowerEmissive"
	lower_emissive_mi.mesh = _get_or_build_lower_emissive_mesh()
	lower_emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_emissive_mi.visibility_range_end = 120.0
	lower_emissive_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	lower_interior_group.add_child(lower_emissive_mi)

	var lower_glass_mi := MeshInstance3D.new()
	lower_glass_mi.name = "OPV_LowerGlass"
	lower_glass_mi.set_meta("no_batch", true)
	lower_glass_mi.mesh = _get_or_build_lower_glass_mesh()
	lower_glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_glass_mi.visibility_range_end = 120.0
	lower_glass_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	lower_interior_group.add_child(lower_glass_mi)

	# At most 2 shadowless OmniLight3D inside lower interior, DEFAULT OFF (visible = false, 0 outdoor dynamic lights!)
	var interior_lights: Array[OmniLight3D] = []
	var light_specs: Array[Array] = [
		["OPVInteriorLight_Main", Vector3(0.0, 7.65, -2.50), Color(0.95, 0.97, 1.0), 1.35],
		["OPVInteriorLight_Lower", Vector3(0.0, 4.35, 3.50), Color(0.94, 0.97, 1.0), 1.35],
	]
	for ls: Array in light_specs:
		var omni := OmniLight3D.new()
		omni.name = str(ls[0])
		omni.position = ls[1] as Vector3
		omni.light_color = ls[2] as Color
		omni.light_energy = float(ls[3])
		omni.omni_range = 14.5
		omni.omni_attenuation = 1.35
		omni.shadow_enabled = false
		omni.visible = false
		lower_interior_group.add_child(omni)
		interior_lights.append(omni)

	# 6. Animated Vietnam National Flag on Integrated Mast Aft Gaff (wind shader attached by vessel)
	var flag_mi: MeshInstance3D = WorldBuilderUtils.add_vietnam_flag(
		model_root,
		Vector3(0.0, 18.85, -0.35),
		2.75,
		1.82,
		false
	)
	if flag_mi != null:
		flag_mi.name = "OPV_MastVietnamFlag"
		flag_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flag_mi.visibility_range_end = 1200.0
		flag_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

	# 7-8. Faceted Stealth Bow Naval Gun (Cupola + Elevating/Recoiling Barrel)
	var gun_refs: Dictionary = _spawn_bow_gun(model_root, Vector3(0.0, 5.15, -26.2))

	# 9-10. Twin Hangar-Roof Firefighting Water Cannons (L & R)
	var wc_l: Dictionary = _spawn_water_cannon(model_root, "WaterCannonL", Vector3(-3.65, 9.52, 14.6))
	var wc_r: Dictionary = _spawn_water_cannon(model_root, "WaterCannonR", Vector3( 3.65, 9.52, 14.6))

	# 11. Integrated Mast Rotating X/S-Band Radar Bar
	var radar_piv := Node3D.new()
	radar_piv.name = "OPV_RadarPivot"
	radar_piv.position = Vector3(0.0, 20.55, -4.50)
	model_root.add_child(radar_piv)
	var radar_mi := MeshInstance3D.new()
	radar_mi.name = "OPV_RadarScanner"
	radar_mi.mesh = _get_or_build_radar_mesh()
	radar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radar_mi.visibility_range_end = 1600.0
	radar_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	radar_piv.add_child(radar_mi)

	# 12. Seaward (+X) Hydraulic Slewing RHIB Davit Crane (Unified 1-DC twin arms + toggleable cables)
	var davit_refs: Dictionary = _spawn_rhib_davit(model_root)

	# Open Aft Helideck Marker (Mobile Helideck contract for EC-225 landing!)
	var helideck_marker := Marker3D.new()
	helideck_marker.name = "MobileHelideckMarker"
	helideck_marker.position = HELIDECK_CENTER_LOCAL
	helideck_marker.set_meta("mobile_helideck", true)
	helideck_marker.set_meta("helideck_label", "Sân đáp CSB 8005")
	model_root.add_child(helideck_marker)

	# Underwater Twin Propellers & Rudders (hidden when moored or far -> 0 DC!)
	var uw_refs: Dictionary = _spawn_underwater_drive(model_root)

	# 5 Real IslandNPC Shipboard Duty Station Anchors (synced by OPV1800Vessel.bind_living_ai(), 0 dummy crew!)
	var deck_crew_group := Node3D.new()
	deck_crew_group.name = "DeckCrewGroup"
	deck_crew_group.visible = false
	model_root.add_child(deck_crew_group)
	var crew_stations: Array[Dictionary] = _create_crew_station_anchors(deck_crew_group, lower_interior_group)

	# Layer-1 Sealed Walkable Colliders (Watertight Hull, Foredeck, Bridge + Wings, Stairs & 3-Deck Interior)
	_build_walkable_colliders(model_root)

	# Multi-Zone Walk Solver Data (CSB-8002 Standard: walk_zones + stairs + walk_blockers)
	var nav_data: Dictionary = _build_walk_navigation_data()

	# Hardware Occluder (strict CW outward ArrayOccluder3D; toggled off by vessel when player enters lower interior)
	var occ_inst := OccluderInstance3D.new()
	occ_inst.name = "OPV1800Occluder"
	occ_inst.occluder = _get_or_build_occluder()
	model_root.add_child(occ_inst)

	return {
		"model_root": model_root,
		"hull_mi": hull_mi,
		"emissive_mi": emissive_mi,
		"flag_mi": flag_mi,
		"helideck_marker": helideck_marker,
		"lower_interior_group": lower_interior_group,
		"interior_lights": interior_lights,
		"occluder_inst": occ_inst,
		"gun_yaw": gun_refs["yaw"],
		"gun_pitch": gun_refs["pitch"],
		"gun_barrel": gun_refs["barrel"],
		"gun_muzzle": gun_refs["muzzle"],
		"wc_left_yaw": wc_l["yaw"],
		"wc_left_pitch": wc_l["pitch"],
		"wc_left_nozzle": wc_l["nozzle"],
		"wc_right_yaw": wc_r["yaw"],
		"wc_right_pitch": wc_r["pitch"],
		"wc_right_nozzle": wc_r["nozzle"],
		"radars": [radar_piv] as Array[Node3D],
		"davit_pivot": davit_refs["pivot"],
		"davit_cables": davit_refs["cables"],
		"underwater_group": uw_refs["group"],
		"propellers": uw_refs["propellers"],
		"rudders": uw_refs["rudders"],
		"deck_crew_group": deck_crew_group,
		"crew_stations": crew_stations,
		"crew_rigs": [] as Array[Dictionary],
		"walk_zones": nav_data["walk_zones"],
		"stairs": nav_data["stairs"],
		"walk_blockers": nav_data["walk_blockers"],
	}


# ==============================================================================
# HULL STATION PROFILE -- AUTHENTIC DAMEN SEA AXE BOW (83.0m x 13.7m, Draft 3.6m)
# ==============================================================================

## Returns [z, deck_y, keel_y, half_beam_deck, half_beam_wl, half_beam_keel]
static func _get_hull_stations() -> Array[Array]:
	return [
		# Sea Axe Bow: razor-vertical stem at Z = -41.5 with deep forefoot keel at Y = -3.60!
		[-41.50, 5.45, -3.55, 0.14, 0.10, 0.06],
		[-40.20, 5.40, -3.60, 0.58, 0.34, 0.12],
		[-38.00, 5.34, -3.60, 1.38, 0.86, 0.24],
		[-34.50, 5.24, -3.60, 2.55, 1.72, 0.48],
		[-30.00, 5.12, -3.60, 3.85, 2.84, 0.92],
		[-24.50, 4.98, -3.60, 5.12, 4.18, 1.75],
		[-19.00, 4.80, -3.60, 6.08, 5.32, 2.75],
		[-13.00, 4.65, -3.60, 6.62, 6.06, 3.68],
		[ -6.00, 4.65, -3.60, 6.85, 6.45, 4.35],
		[  4.00, 4.65, -3.60, 6.85, 6.50, 4.50],
		[ 14.00, 4.65, -3.55, 6.82, 6.46, 4.45],
		[ 23.00, 4.65, -3.35, 6.68, 6.26, 4.15],
		[ 31.00, 4.65, -2.85, 6.38, 5.88, 3.60],
		[ 37.50, 4.65, -2.05, 6.02, 5.45, 3.05],
		[ 41.50, 4.65, -1.25, 5.75, 5.10, 2.65],
	]


static func _sample_hull_station(z_val: float) -> Dictionary:
	var stations := _get_hull_stations()
	if z_val <= float(stations[0][0]):
		var s0 := stations[0]
		return {"deck_y": float(s0[1]), "keel_y": float(s0[2]), "hb_deck": float(s0[3]), "hb_wl": float(s0[4]), "hb_keel": float(s0[5])}
	for i: int in range(stations.size() - 1):
		var a := stations[i]
		var b := stations[i + 1]
		var za: float = float(a[0])
		var zb: float = float(b[0])
		if z_val >= za and z_val <= zb:
			var t: float = (z_val - za) / maxf(zb - za, 0.0001)
			return {
				"deck_y": lerpf(float(a[1]), float(b[1]), t),
				"keel_y": lerpf(float(a[2]), float(b[2]), t),
				"hb_deck": lerpf(float(a[3]), float(b[3]), t),
				"hb_wl": lerpf(float(a[4]), float(b[4]), t),
				"hb_keel": lerpf(float(a[5]), float(b[5]), t),
			}
	var sl := stations[stations.size() - 1]
	return {"deck_y": float(sl[1]), "keel_y": float(sl[2]), "hb_deck": float(sl[3]), "hb_wl": float(sl[4]), "hb_keel": float(sl[5])}


## Exact surface point & outward normal on the OPV-1800 white hull topsides (y in [0.58 .. deck_y])
static func _query_white_hull_surface(z_target: float, y_target: float, side_sign: float) -> Dictionary:
	var st_c := _sample_hull_station(z_target)
	var dy: float = float(st_c["deck_y"])
	var y_clamped: float = clampf(y_target, 0.58, dy)
	var y_chine: float = dy * 0.64
	var x_wl: float = float(st_c["hb_wl"]) * 1.01
	var x_ch: float = float(st_c["hb_deck"]) * 1.015
	var x_dk: float = float(st_c["hb_deck"])
	var x_val: float
	if y_clamped <= y_chine:
		var t_lo: float = clampf((y_clamped - 0.58) / maxf(y_chine - 0.58, 0.01), 0.0, 1.0)
		x_val = lerpf(x_wl, x_ch, t_lo)
	else:
		var t_hi: float = clampf((y_clamped - y_chine) / maxf(dy - y_chine, 0.01), 0.0, 1.0)
		x_val = lerpf(x_ch, x_dk, t_hi)

	# Finite-difference outward normal for smooth conformal decal offset
	var dz: float = 0.45
	var st_f := _sample_hull_station(z_target - dz)
	var st_a := _sample_hull_station(z_target + dz)
	var xf: float = float(st_f["hb_deck"]) * 1.015 if y_clamped <= float(st_f["deck_y"]) * 0.64 else float(st_f["hb_deck"])
	var xa: float = float(st_a["hb_deck"]) * 1.015 if y_clamped <= float(st_a["deck_y"]) * 0.64 else float(st_a["hb_deck"])
	var dxdz: float = (xa - xf) / (2.0 * dz)
	var norm := Vector3(side_sign, 0.0, -dxdz).normalized()
	return {
		"pos": Vector3(side_sign * x_val, y_clamped, z_target),
		"normal": norm,
	}


# ==============================================================================
# DC 1: MAIN HULL + FACETED STEALTH SUPERSTRUCTURE + I-MAST + UPGRADED BRIDGE
# ==============================================================================

static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.72
	mat.metallic = 0.08
	mat.metallic_specular = 0.28
	var n_tex := load("res://assets/textures/naval_steel_normal.png") as Texture2D
	if n_tex != null:
		mat.normal_enabled = true
		mat.normal_texture = n_tex
		mat.normal_scale = 0.35
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.14, 0.14, 0.14)
	_cached_hull_mat = mat
	return mat


static func _get_interior_mat() -> StandardMaterial3D:
	if _cached_interior_mat != null:
		return _cached_interior_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.80
	m.metallic = 0.06
	m.metallic_specular = 0.19
	_cached_interior_mat = m
	return m


static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_sea_axe_hull_geo(st)
	_build_bulwarks_and_deck_fittings(st)
	_build_faceted_superstructure(st)
	_build_panoramic_bridge_and_interior(st)
	_build_integrated_mast(st)
	_build_aft_helideck_structure(st)
	_build_exterior_stairs_and_rails(st)

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = mesh
	return mesh


static func _build_sea_axe_hull_geo(st: SurfaceTool) -> void:
	var stations := _get_hull_stations()
	for i: int in range(stations.size() - 1):
		var a := stations[i]
		var b := stations[i + 1]
		var za: float = float(a[0]); var zb: float = float(b[0])
		var dya: float = float(a[1]); var dyb: float = float(b[1])
		var kya: float = float(a[2]); var kyb: float = float(b[2])
		var hda: float = float(a[3]); var hdb: float = float(b[3])
		var hwa: float = float(a[4]); var hwb: float = float(b[4])
		var hka: float = float(a[5]); var hkb: float = float(b[5])

		var rings_a: Array[Vector2] = [
			Vector2(0.0, kya),
			Vector2(hka, kya + 0.55),
			Vector2(hwa * 0.96, 0.02),
			Vector2(hwa * 1.01, 0.58),
			Vector2(hda * 1.015, dya * 0.64),
			Vector2(hda, dya),
		]
		var rings_b: Array[Vector2] = [
			Vector2(0.0, kyb),
			Vector2(hkb, kyb + 0.55),
			Vector2(hwb * 0.96, 0.02),
			Vector2(hwb * 1.01, 0.58),
			Vector2(hdb * 1.015, dyb * 0.64),
			Vector2(hdb, dyb),
		]
		var band_cols: Array[Color] = [
			C_ANTIFOUL_RED,
			C_ANTIFOUL_RED,
			C_BOOT_BLACK,
			C_HULL_WHITE,
			C_HULL_WHITE,
		]

		for r: int in range(5):
			var c: Color = band_cols[r]
			var ra0: Vector2 = rings_a[r]; var ra1: Vector2 = rings_a[r + 1]
			var rb0: Vector2 = rings_b[r]; var rb1: Vector2 = rings_b[r + 1]

			# Starboard (+X) outward face
			_st_quad(
				st,
				Vector3(rb0.x, rb0.y, zb),
				Vector3(rb1.x, rb1.y, zb),
				Vector3(ra1.x, ra1.y, za),
				Vector3(ra0.x, ra0.y, za),
				c
			)
			# Port (-X) outward face
			_st_quad(
				st,
				Vector3(-ra0.x, ra0.y, za),
				Vector3(-ra1.x, ra1.y, za),
				Vector3(-rb1.x, rb1.y, zb),
				Vector3(-rb0.x, rb0.y, zb),
				c
			)

		# Deck top cap: leave central interior cutout X in [-4.0..+4.0] open between Z=-13..+14 so Flight C stairwell is 100% open!
		if za >= -13.0 and zb <= 14.0:
			# Port side walkway strip (-hda .. -4.0)
			_st_quad(
				st,
				Vector3(-hda, dya, za),
				Vector3(-4.00, dya, za),
				Vector3(-4.00, dyb, zb),
				Vector3(-hdb, dyb, zb),
				C_DECK_GREY
			)
			# Starboard side walkway strip (+4.0 .. +hda)
			_st_quad(
				st,
				Vector3(4.00, dya, za),
				Vector3(hda, dya, za),
				Vector3(hdb, dyb, zb),
				Vector3(4.00, dyb, zb),
				C_DECK_GREY
			)
		elif za >= 14.0 and zb <= 23.0:
			# Split at Z=17.5: forward of 17.5 only side walkways (under hangar), aft of 17.5 full helideck!
			var t175: float = (17.5 - za) / maxf(zb - za, 0.001)
			var hd175: float = lerpf(hda, hdb, t175)
			_st_quad(st, Vector3(-hda, dya, za), Vector3(-4.00, dya, za), Vector3(-4.00, dyb, 17.5), Vector3(-hd175, dyb, 17.5), C_DECK_GREY)
			_st_quad(st, Vector3(4.00, dya, za), Vector3(hda, dya, za), Vector3(hd175, dyb, 17.5), Vector3(4.00, dyb, 17.5), C_DECK_GREY)
			_st_quad(st, Vector3(-hd175, dya, 17.5), Vector3(hd175, dya, 17.5), Vector3(hdb, dyb, zb), Vector3(-hdb, dyb, zb), C_HELIDECK_DARK)
		else:
			var deck_col: Color = C_HELIDECK_DARK if (za >= 17.5 or zb >= 22.0) else C_DECK_GREY
			_st_quad(
				st,
				Vector3(-hda, dya, za),
				Vector3( hda, dya, za),
				Vector3( hdb, dyb, zb),
				Vector3(-hdb, dyb, zb),
				deck_col
			)

	# Vertical Sea Axe Bow Stem Cap (Z = -41.50, outward -Z winding)
	var s_bow := stations[0]
	var zb0: float = float(s_bow[0])
	var dy0: float = float(s_bow[1])
	var ky0: float = float(s_bow[2])
	var hd0: float = float(s_bow[3])
	var hw0: float = float(s_bow[4])
	var hk0: float = float(s_bow[5])
	_st_quad(st, Vector3(hk0, ky0, zb0), Vector3(hw0, 0.02, zb0), Vector3(-hw0, 0.02, zb0), Vector3(-hk0, ky0, zb0), C_ANTIFOUL_RED)
	_st_quad(st, Vector3(hw0, 0.02, zb0), Vector3(hw0, 0.58, zb0), Vector3(-hw0, 0.58, zb0), Vector3(-hw0, 0.02, zb0), C_BOOT_BLACK)
	_st_quad(st, Vector3(hw0, 0.58, zb0), Vector3(hd0, dy0, zb0), Vector3(-hd0, dy0, zb0), Vector3(-hw0, 0.58, zb0), C_HULL_WHITE)

	# Stern Transom Cap (Z = +41.50, outward +Z winding)
	var s_st := stations[stations.size() - 1]
	var zs: float = float(s_st[0])
	var dys: float = float(s_st[1])
	var kys: float = float(s_st[2])
	var hds: float = float(s_st[3])
	var hws: float = float(s_st[4])
	var hks: float = float(s_st[5])
	_st_quad(st, Vector3(-hks, kys, zs), Vector3(-hws, 0.02, zs), Vector3(hws, 0.02, zs), Vector3(hks, kys, zs), C_ANTIFOUL_RED)
	_st_quad(st, Vector3(-hws, 0.02, zs), Vector3(-hws, 0.58, zs), Vector3(hws, 0.58, zs), Vector3(hws, 0.02, zs), C_BOOT_BLACK)
	_st_quad(st, Vector3(-hws, 0.58, zs), Vector3(-hds, dys, zs), Vector3(hds, dys, zs), Vector3(hws, 0.58, zs), C_HULL_WHITE)

	# Deep keel skeg fin beneath stern
	_st_box(st, Vector3(0.0, -2.95, 29.0), Vector3(0.42, 1.35, 12.0), C_ANTIFOUL_RED)


static func _build_bulwarks_and_deck_fittings(st: SurfaceTool) -> void:
	# Foredeck stealth angled bulwark wrapping Sea Axe Bow (-41.5 .. -17.0)
	var stations := _get_hull_stations()
	for i: int in range(0, 7):
		var a := stations[i]
		var b := stations[i + 1]
		var za: float = float(a[0]); var zb: float = float(b[0])
		var dya: float = float(a[1]); var dyb: float = float(b[1])
		var hda: float = float(a[3]); var hdb: float = float(b[3])
		var bh: float = 1.05
		for sx: float in [-1.0, 1.0]:
			var p0 := Vector3(sx * (hda - 0.06), dya, za)
			var p1 := Vector3(sx * (hda - 0.16), dya + bh, za)
			var p2 := Vector3(sx * (hdb - 0.16), dyb + bh, zb)
			var p3 := Vector3(sx * (hdb - 0.06), dyb, zb)
			if sx > 0.0:
				_st_quad(st, p0, p1, p2, p3, C_HULL_WHITE)
				_st_quad(st, p3, p2, p1, p0, C_PANEL_OFFW)
			else:
				_st_quad(st, p3, p2, p1, p0, C_HULL_WHITE)
				_st_quad(st, p0, p1, p2, p3, C_PANEL_OFFW)

	# Anchor windlasses, chain hawsepipes & cleats on foredeck
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 1.45, 5.42, -33.2), 0.34, 0.34, 0.58, C_STEEL_DARK, 8)
		_st_box(st, Vector3(sx * 1.45, 5.20, -34.2), Vector3(0.46, 0.24, 1.20), C_STEEL_MID)
		for bz: float in [-31.0, -16.0, -4.0, 12.0, 34.0]:
			var st_s := _sample_hull_station(bz)
			var bx: float = sx * (float(st_s["hb_deck"]) - 0.42)
			var by: float = float(st_s["deck_y"])
			_st_box(st, Vector3(bx, by + 0.06, bz), Vector3(0.32, 0.12, 0.72), C_STEEL_DARK)
			_st_cyl(st, Vector3(bx, by + 0.24, bz - 0.18), 0.10, 0.11, 0.34, C_STEEL_DARK, 6)
			_st_cyl(st, Vector3(bx, by + 0.24, bz + 0.18), 0.10, 0.11, 0.34, C_STEEL_DARK, 6)

	# Forward gun deck raised octagonal barbette plinth at (0, 5.15, -26.2)
	_st_cyl(st, Vector3(0.0, 5.10, -26.2), 2.15, 1.98, 0.46, C_PANEL_OFFW, 12)
	# Bow jackstaff pole at tip of Sea Axe Bow
	_st_cyl(st, Vector3(0.0, 6.75, -40.8), 0.04, 0.03, 2.50, C_HULL_WHITE, 6)

	# Side safety stanchions & handrails along main deck corridors (leave port boarding gate z=[-2.2..+1.2] & stbd RHIB bay open)
	for sx: float in [-1.0, 1.0]:
		var rx: float = sx * 6.66
		var segs: Array = [[-17.5, -2.5], [1.4, 17.5]] if sx < 0.0 else [[-17.5, 4.4], [11.8, 17.5]]
		for seg: Array in segs:
			var z0: float = float(seg[0]); var z1: float = float(seg[1])
			var mid_z: float = (z0 + z1) * 0.5
			var slen: float = z1 - z0
			_st_box(st, Vector3(rx, MAIN_DECK_Y + 1.02, mid_z), Vector3(0.055, 0.055, slen), C_HULL_WHITE)
			_st_box(st, Vector3(rx, MAIN_DECK_Y + 0.54, mid_z), Vector3(0.04, 0.04, slen), C_STEEL_MID)
			var cnt: int = maxi(2, int(roundf(slen / 2.2)) + 1)
			for pi: int in range(cnt):
				var pz: float = lerpf(z0, z1, float(pi) / float(cnt - 1))
				_st_box(st, Vector3(rx, MAIN_DECK_Y + 0.52, pz), Vector3(0.05, 1.02, 0.05), C_HULL_WHITE)

	# White cylindrical inflatable liferaft canisters along upper deck flanks
	for sx: float in [-1.0, 1.0]:
		for lz: float in [-1.8, -0.5, 1.0]:
			_st_cyl(st, Vector3(sx * 4.92, UPPER_DECK_Y + 0.44, lz), 0.30, 0.30, 1.08, C_HULL_WHITE, 8, Vector3(0.0, 0.0, PI * 0.5))


static func _build_faceted_superstructure(st: SurfaceTool) -> void:
	# Damen OPV 1800 faceted stealth superstructure with passable Port/Stbd Main Deck doorways (Z=-1.85..-0.45)
	# and passable Aft Helideck doorway (X=-0.95..+0.95, Z=+17.52), plus open interior stairwell cutout under Tier 2!
	var y0 := MAIN_DECK_Y
	var y1 := UPPER_DECK_Y
	var h1 := y1 - y0 # 4.15m

	# 1. Forward Superstructure Tier 1 (Z=-18.2..+3.2, Y=4.65..8.80, bottom X=+-5.25 -> top X=+-4.70)
	# Forward & Aft faces
	var b_fl := Vector3(-5.25, y0, -18.20); var b_fr := Vector3(5.25, y0, -18.20)
	var b_al := Vector3(-5.25, y0,   3.20); var b_ar := Vector3(5.25, y0,  3.20)
	var t_fl := Vector3(-4.70, y1, -17.30); var t_fr := Vector3(4.70, y1, -17.30)
	var t_al := Vector3(-4.70, y1,   2.30); var t_ar := Vector3(4.70, y1,  2.30)
	_st_quad(st, b_fr, t_fr, t_fl, b_fl, C_SUPER_WHITE) # Forward (-Z)
	_st_quad(st, b_al, t_al, t_ar, b_ar, C_SUPER_WHITE) # Aft (+Z)

	# Port & Starboard sloped side walls split cleanly around passable watertight doorways (Z in [-1.85 .. -0.45], Y in [4.65 .. 7.15])
	var y_door_top: float = 7.15
	var td: float = (y_door_top - y0) / h1
	var x_door_top: float = lerpf(5.25, 4.70, td)
	for sx: float in [-1.0, 1.0]:
		var s_b_f := Vector3(sx * 5.25, y0, -18.20)
		var s_t_f := Vector3(sx * 4.70, y1, -17.30)
		var s_b_d0 := Vector3(sx * 5.25, y0, -1.85)
		var s_t_d0 := Vector3(sx * 4.70, y1, -1.85)
		var s_m_d0 := Vector3(sx * x_door_top, y_door_top, -1.85)
		var s_b_d1 := Vector3(sx * 5.25, y0, -0.45)
		var s_t_d1 := Vector3(sx * 4.70, y1, -0.45)
		var s_m_d1 := Vector3(sx * x_door_top, y_door_top, -0.45)
		var s_b_a := Vector3(sx * 5.25, y0, 3.20)
		var s_t_a := Vector3(sx * 4.70, y1, 2.30)
		if sx > 0.0:
			_st_quad(st, s_b_d0, s_t_d0, s_t_f, s_b_f, C_SUPER_WHITE)
			_st_quad(st, s_m_d1, s_t_d1, s_t_d0, s_m_d0, C_SUPER_WHITE)
			_st_quad(st, s_b_a, s_t_a, s_t_d1, s_b_d1, C_SUPER_WHITE)
		else:
			_st_quad(st, s_b_f, s_t_f, s_t_d0, s_b_d0, C_SUPER_WHITE)
			_st_quad(st, s_m_d0, s_t_d0, s_t_d1, s_m_d1, C_SUPER_WHITE)
			_st_quad(st, s_b_d1, s_t_d1, s_t_a, s_b_a, C_SUPER_WHITE)

		# Steel doorway frame + short vestibule tunnel & 2-step steel threshold (X = +-5.20 -> +-4.00, Y = 4.65 -> 5.05)
		_st_box(st, Vector3(sx * 5.14, 5.90, -1.89), Vector3(0.18, 2.50, 0.10), C_STEEL_DARK)
		_st_box(st, Vector3(sx * 5.14, 5.90, -0.41), Vector3(0.18, 2.50, 0.10), C_STEEL_DARK)
		_st_box(st, Vector3(sx * 4.98, 7.18, -1.15), Vector3(0.24, 0.14, 1.56), C_STEEL_DARK)
		# Vestibule tunnel floor (2 steps up from 4.65 to 5.05) + side linings + ceiling
		_st_box(st, Vector3(sx * 4.88, 4.74, -1.15), Vector3(0.68, 0.18, 1.44), C_STEEL_MID)
		_st_box(st, Vector3(sx * 4.30, 4.92, -1.15), Vector3(0.68, 0.24, 1.44), C_STEEL_MID)
		_st_box(st, Vector3(sx * 4.60, 5.90, -1.89), Vector3(1.24, 2.50, 0.08), C_PANEL_OFFW)
		_st_box(st, Vector3(sx * 4.60, 5.90, -0.41), Vector3(1.24, 2.50, 0.08), C_PANEL_OFFW)
		_st_box(st, Vector3(sx * 4.60, 7.18, -1.15), Vector3(1.24, 0.10, 1.48), C_PANEL_OFFW)

		# Forward non-passable technical locker hatch at Z = -11.5
		_st_box(st, Vector3(sx * 5.16, MAIN_DECK_Y + 1.05, -11.5), Vector3(0.10, 1.98, 0.94), C_PANEL_OFFW)
		_st_box(st, Vector3(sx * 5.21, MAIN_DECK_Y + 1.48, -11.5), Vector3(0.05, 0.34, 0.34), C_BOOT_BLACK)

	# Tier 1 Upper Deck Roof (Y = 8.80) split cleanly around Tier 2 footprint (X in [-3.10..+3.10], Z in [-12.50..-2.05])
	# so interior U-turn staircase Flight B passes straight through Y=8.80 with 0 blocking faces!
	_st_quad(st, Vector3(-4.70, y1, -17.30), Vector3(4.70, y1, -17.30), Vector3(4.70, y1, -12.50), Vector3(-4.70, y1, -12.50), C_DECK_GREY)
	_st_quad(st, Vector3(-4.70, y1,  -2.05), Vector3(4.70, y1,  -2.05), Vector3(4.70, y1,   2.30), Vector3(-4.70, y1,   2.30), C_DECK_GREY)
	_st_quad(st, Vector3(-4.70, y1, -12.50), Vector3(-3.10, y1, -12.50), Vector3(-3.10, y1, -2.05), Vector3(-4.70, y1, -2.05), C_DECK_GREY)
	_st_quad(st, Vector3( 3.10, y1, -12.50), Vector3( 4.70, y1, -12.50), Vector3( 4.70, y1, -2.05), Vector3( 3.10, y1, -2.05), C_DECK_GREY)

	# Angled forward stealth breakwater shield sloping up from foredeck Z=-19.5 -> -16.8
	_st_prism_wedge(st, Vector3(0.0, MAIN_DECK_Y, -18.20), 9.60, 8.80, 2.20, 4.15, C_SUPER_WHITE)

	# 2. Mid-Aft Hangar & Mission Bay (Z=+3.2 .. +17.5, Y=4.65 .. 9.45)
	# Built with open Aft Helideck Doorway (X in [-0.95 .. +0.95], Y in [4.65 .. 7.35], Z = +17.50)!
	var hy1: float = 9.45
	# Port outer wall (X=-5.20 bot -> -4.87 top, Z=3.20..17.50)
	_st_quad(st, Vector3(-5.20, y0, 3.20), Vector3(-4.87, hy1, 3.30), Vector3(-4.87, hy1, 17.40), Vector3(-5.20, y0, 17.50), C_SUPER_WHITE)
	# Starboard recessed inner wall beside RHIB bay (X=+4.35 bot -> +4.03 top, Z=3.20..17.50)
	_st_quad(st, Vector3(4.35, y0, 17.50), Vector3(4.03, hy1, 17.40), Vector3(4.03, hy1, 3.30), Vector3(4.35, y0, 3.20), C_SUPER_WHITE)
	# Forward step wall (Z=3.20, Y=8.80..9.45 above Tier 1)
	_st_quad(st, Vector3(4.35, y1, 3.20), Vector3(4.03, hy1, 3.30), Vector3(-4.87, hy1, 3.30), Vector3(-5.20, y1, 3.20), C_SUPER_WHITE)
	# Hangar Roof (Y=9.45)
	_st_quad(st, Vector3(-4.87, hy1, 3.30), Vector3(4.03, hy1, 3.30), Vector3(4.03, hy1, 17.40), Vector3(-4.87, hy1, 17.40), C_DECK_GREY)
	# Hangar Aft Bulkhead at Z=+17.50 split cleanly around open crew doorway (X in [-0.95..+0.95], Y in [4.65..7.35])!
	var y_hd: float = 7.35
	_st_quad(st, Vector3(-5.20, y0, 17.50), Vector3(-4.87, hy1, 17.40), Vector3(-0.95, hy1, 17.40), Vector3(-0.95, y0, 17.50), C_SUPER_WHITE)
	_st_quad(st, Vector3( 0.95, y0, 17.50), Vector3( 0.95, hy1, 17.40), Vector3( 4.03, hy1, 17.40), Vector3( 4.35, y0, 17.50), C_SUPER_WHITE)
	_st_quad(st, Vector3(-0.95, y_hd, 17.46), Vector3(-0.95, hy1, 17.40), Vector3(0.95, hy1, 17.40), Vector3(0.95, y_hd, 17.46), C_SUPER_WHITE)

	# Starboard aft buttress behind RHIB bay (X in [+4.1..+5.25], Z in [+11.6..+17.5])
	_st_tapered_block(
		st,
		Vector3(4.65, MAIN_DECK_Y, 14.55),
		Vector2(1.25, 5.90),
		Vector2(1.05, 5.80),
		9.45 - MAIN_DECK_Y,
		C_SUPER_WHITE,
		C_DECK_GREY
	)
	# Recessed RHIB Boat Bay Deck & Dark Inner Alcove Wall (X = +4.40, Z in [+4.8 .. +11.6])
	_st_box(st, Vector3(5.35, MAIN_DECK_Y + 0.08, 8.20), Vector3(1.90, 0.16, 6.80), C_STEEL_DARK)
	_st_box(st, Vector3(4.42, 6.85, 8.20), Vector3(0.14, 4.20, 6.60), C_MAST_PANEL)
	# Fixed Twin Hydraulic RHIB Davit Pedestals baked into Hull
	for d_dz: float in [-2.40, 2.40]:
		_st_box(st, Vector3(5.10, MAIN_DECK_Y + 1.35, 8.20 + d_dz), Vector3(0.46, 2.70, 0.46), C_SAFETY_YELLOW)
		_st_box(st, Vector3(5.10, MAIN_DECK_Y + 0.12, 8.20 + d_dz), Vector3(0.68, 0.24, 0.68), C_STEEL_DARK)
	# RHIB Davit Control Console Box at (4.85, 4.65, 4.25)
	_st_box(st, Vector3(4.85, MAIN_DECK_Y + 0.65, 4.25), Vector3(0.42, 1.30, 0.56), C_CSB_BLUE)
	_st_box(st, Vector3(4.88, MAIN_DECK_Y + 1.18, 4.25), Vector3(0.46, 0.24, 0.48), C_SAFETY_YELLOW)

	# Hangar Aft Doorway Trim + Flanked Shutter Louvers + Short Threshold Ramp to Open Aft Helideck
	for sx: float in [-1.0, 1.0]:
		# Decorative flanking hangar shutter panels outside center passable doorway (|X| in [1.05..2.90])
		_st_box(st, Vector3(sx * 1.98, 6.95, 17.52), Vector3(1.85, 4.30, 0.16), C_STEEL_DARK)
		for slat: int in range(6):
			_st_box(st, Vector3(sx * 1.98, 5.20 + float(slat) * 0.68, 17.61), Vector3(1.70, 0.08, 0.04), C_STEEL_MID)
		# Center doorway jambs
		_st_box(st, Vector3(sx * 1.00, 6.00, 17.52), Vector3(0.12, 2.72, 0.24), C_STEEL_DARK)
		# Aft doorway vestibule side walls (Z=16.40..17.55)
		_st_box(st, Vector3(sx * 1.00, 6.05, 16.98), Vector3(0.10, 2.60, 1.16), C_PANEL_OFFW)
	# Raised shutter header above center doorway (Y=7.35..9.10) + yellow hazard beam
	_st_box(st, Vector3(0.0, 8.22, 17.52), Vector3(2.04, 1.76, 0.16), C_STEEL_DARK)
	_st_box(st, Vector3(0.0, 9.18, 17.58), Vector3(6.10, 0.22, 0.18), C_SAFETY_YELLOW)
	_st_box(st, Vector3(0.0, 7.36, 17.56), Vector3(2.14, 0.14, 0.22), C_SAFETY_YELLOW)
	# Gentle steel threshold ramp from Main Deck Corridor (Z=16.40, Y=5.05) -> Helideck (Z=18.00, Y=4.65)
	_st_box(st, Vector3(0.0, 4.78, 17.20), Vector3(1.90, 0.16, 1.66), C_STEEL_MID, Vector3(0.245, 0.0, 0.0))

	# 3. Recessed Upper Deck Tier 2 Support (Y=8.80 .. Bridge Floor Y=11.40, X in [-3.20..+3.20], Z in [-12.60..-2.00])
	# Omit top cap so interior stairwell Flight A cutout in Bridge floor is completely open!
	var ty0: float = UPPER_DECK_Y
	var ty1: float = BRIDGE_FLOOR_Y
	var tb0 := Vector3(-3.20, ty0, -2.00); var tb1 := Vector3(3.20, ty0, -2.00)
	var tb2 := Vector3( 3.20, ty0, -12.60); var tb3 := Vector3(-3.20, ty0, -12.60)
	var tt0 := Vector3(-3.10, ty1, -2.20); var tt1 := Vector3(3.10, ty1, -2.20)
	var tt2 := Vector3( 3.10, ty1, -12.40); var tt3 := Vector3(-3.10, ty1, -12.40)
	_st_quad(st, tb0, tt0, tt1, tb1, C_SUPER_WHITE) # Aft (+Z)
	_st_quad(st, tb2, tt2, tt3, tb3, C_SUPER_WHITE) # Fwd (-Z)
	_st_quad(st, tb1, tt1, tt2, tb2, C_SUPER_WHITE) # Stbd (+X)
	_st_quad(st, tb3, tt3, tt0, tb0, C_SUPER_WHITE) # Port (-X)

	# 4. Twin Faceted Stealth Exhaust Funnels atop mid-hangar roof (X = +-2.55, Z = +5.6)
	# Exhaust louver placed low (Y=9.92) so outer faces Y=10.35..11.75 carry clean Vietnam National Flags!
	for sx: float in [-1.0, 1.0]:
		_st_tapered_block(
			st,
			Vector3(sx * 2.55, 9.45, 5.60),
			Vector2(1.55, 3.60),
			Vector2(1.15, 2.70),
			2.65,
			C_SUPER_WHITE,
			C_BOOT_BLACK
		)
		_st_box(st, Vector3(sx * 2.55, 12.18, 5.60), Vector3(0.92, 0.28, 2.20), C_BOOT_BLACK)
		_st_box(st, Vector3(sx * 3.30, 9.90, 5.60), Vector3(0.08, 0.44, 2.00), C_MAST_PANEL)


static func _build_panoramic_bridge_and_interior(st: SurfaceTool) -> void:
	# Upgraded 360-deg Reverse-Raked Anti-Glare Panoramic Bridge (Y = 11.40 .. 14.20, Z = -12.6 .. -2.0)
	var by := BRIDGE_FLOOR_Y
	var ry := BRIDGE_ROOF_Y

	# Interior Bridge Floor split cleanly around Interior Stairwell Flight A cutout (X in [1.55..3.05], Z in [-6.25..-3.10])!
	_st_box(st, Vector3(0.0, by - 0.06, -9.375), Vector3(8.50, 0.14, 6.25), C_CONSOLE_DARK)   # Fwd Z in [-12.50..-6.25]
	_st_box(st, Vector3(-1.35, by - 0.06, -4.675), Vector3(5.80, 0.14, 3.15), C_CONSOLE_DARK) # Port mid X in [-4.25..+1.55]
	_st_box(st, Vector3( 3.65, by - 0.06, -4.675), Vector3(1.20, 0.14, 3.15), C_CONSOLE_DARK) # Stbd mid X in [+3.05..+4.25]
	_st_box(st, Vector3(0.0, by - 0.06, -2.60), Vector3(8.50, 0.14, 1.00), C_CONSOLE_DARK)    # Aft strip Z in [-3.10..-2.10]
	# Solid threshold landing plate closing the 0.34m gap between Bridge (Z=-2.10) and Exterior Stair #2 (Z=-1.76)!
	_st_box(st, Vector3(0.0, by - 0.06, -1.90), Vector3(1.68, 0.14, 0.62), C_DECK_GREY)

	# Bridge-level steel & brass protective railings bordering Interior Stairwell Flight A cutout (X=1.55, X=3.05, Z=-3.10)
	_st_strut(st, Vector3(1.55, by + 0.94, -6.22), Vector3(1.55, by + 0.94, -3.10), 0.028, C_BRONZE)
	_st_strut(st, Vector3(1.55, by + 0.50, -6.22), Vector3(1.55, by + 0.50, -3.10), 0.020, C_STEEL_MID)
	_st_strut(st, Vector3(3.05, by + 0.94, -6.22), Vector3(3.05, by + 0.94, -3.10), 0.028, C_BRONZE)
	_st_strut(st, Vector3(3.05, by + 0.50, -6.22), Vector3(3.05, by + 0.50, -3.10), 0.020, C_STEEL_MID)
	_st_strut(st, Vector3(1.55, by + 0.94, -3.10), Vector3(3.05, by + 0.94, -3.10), 0.028, C_BRONZE)
	_st_strut(st, Vector3(1.55, by + 0.50, -3.10), Vector3(3.05, by + 0.50, -3.10), 0.020, C_STEEL_MID)
	for rz: float in [-6.20, -4.65, -3.10]:
		_st_box(st, Vector3(1.55, by + 0.47, rz), Vector3(0.045, 0.94, 0.045), C_STEEL_MID)
		_st_box(st, Vector3(3.05, by + 0.47, rz), Vector3(0.045, 0.94, 0.045), C_STEEL_MID)
	_st_box(st, Vector3(2.30, by + 0.47, -3.10), Vector3(0.045, 0.94, 0.045), C_STEEL_MID)

	# Waist Bulkheads (Y = 11.40 .. 12.48) around 360 perimeter (leaving aft door & side wing doors Z in [-8.25..-7.00] open!)
	_st_box(st, Vector3(0.0, by + 0.54, -12.35), Vector3(8.40, 1.08, 0.22), C_SUPER_WHITE, Vector3(-0.16, 0.0, 0.0))
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 4.22, by + 0.54, -10.32), Vector3(0.22, 1.08, 4.10), C_SUPER_WHITE) # Z in [-12.37..-8.27]
		_st_box(st, Vector3(sx * 4.22, by + 0.54, -4.50), Vector3(0.22, 1.08, 4.96), C_SUPER_WHITE)  # Z in [-6.98..-2.02]
		# Side doorway frames framing open wing doorways (Z = -8.25 .. -7.00)
		_st_box(st, Vector3(sx * 4.22, by + 1.40, -8.27), Vector3(0.24, 2.74, 0.08), C_STEEL_DARK)
		_st_box(st, Vector3(sx * 4.22, by + 1.40, -6.98), Vector3(0.24, 2.74, 0.08), C_STEEL_DARK)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.65, by + 0.54, -2.02), Vector3(3.10, 1.08, 0.22), C_SUPER_WHITE)

	# Reverse-Raked Window Mullion Pillars (14 deg iconic Damen slant)
	for mx: float in [-4.12, -2.15, 0.0, 2.15, 4.12]:
		_st_strut(st, Vector3(mx, by + 1.02, -12.38), Vector3(mx * 1.04, ry - 0.06, -12.88), 0.095, C_STEEL_DARK)
	for sx: float in [-1.0, 1.0]:
		for mz: float in [-10.2, -8.3, -6.95, -4.4, -2.1]:
			_st_strut(st, Vector3(sx * 4.18, by + 1.02, mz), Vector3(sx * 4.44, ry - 0.06, mz), 0.09, C_STEEL_DARK)
	for mx: float in [-2.6, -1.15, 1.15, 2.6]:
		_st_strut(st, Vector3(mx, by + 1.02, -2.02), Vector3(mx, ry - 0.06, -1.86), 0.09, C_STEEL_DARK)

	# Overhanging Panoramic Sun-Visor Bridge Roof (Y = 14.20) + Overhead Switch & Repeater Panel
	_st_box(st, Vector3(0.0, ry + 0.08, -7.40), Vector3(9.40, 0.24, 11.45), C_SUPER_WHITE)
	_st_box(st, Vector3(0.0, ry - 0.04, -7.40), Vector3(9.00, 0.06, 11.00), C_CONSOLE_DARK)
	_st_box(st, Vector3(0.0, ry - 0.24, -11.42), Vector3(5.60, 0.34, 0.56), C_CONSOLE_DARK, Vector3(0.32, 0.0, 0.0))

	# Bridge Wings extending to full beam (|X| in [4.25 .. 6.72], Z in [-9.55 .. -6.25])
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 5.50, by - 0.08, -7.90), Vector3(2.55, 0.18, 3.40), C_DECK_GREY)
		_st_strut(st, Vector3(sx * 4.30, UPPER_DECK_Y + 0.30, -7.90), Vector3(sx * 6.55, by - 0.12, -7.90), 0.14, C_SUPER_WHITE)
		# Wing protective coaming / bulwark (Y = 11.40 .. 12.48)
		_st_box(st, Vector3(sx * 6.72, by + 0.54, -7.90), Vector3(0.14, 1.08, 3.40), C_SUPER_WHITE)
		_st_box(st, Vector3(sx * 5.50, by + 0.54, -9.55), Vector3(2.52, 1.08, 0.14), C_SUPER_WHITE)
		_st_box(st, Vector3(sx * 5.50, by + 0.54, -6.25), Vector3(2.52, 1.08, 0.14), C_SUPER_WHITE)
		# Wing stainless top cap rails
		_st_box(st, Vector3(sx * 6.72, by + 1.10, -7.90), Vector3(0.16, 0.05, 3.44), C_STEEL_MID)
		# Wing pelorus compass & thruster control pedestal + mounted naval binoculars
		_st_box(st, Vector3(sx * 6.10, by + 0.55, -8.55), Vector3(0.45, 1.10, 0.45), C_CONSOLE_DARK)
		_st_box(st, Vector3(sx * 6.10, by + 1.12, -8.55), Vector3(0.50, 0.08, 0.50), C_STEEL_MID)
		_st_cyl(st, Vector3(sx * 6.10, by + 1.24, -8.55), 0.13, 0.15, 0.18, C_BRONZE, 8)
		# Twin-barrel wing observation binoculars on yoke
		_st_cyl(st, Vector3(sx * 6.10, by + 1.40, -8.55), 0.03, 0.03, 0.22, C_STEEL_DARK, 6)
		_st_cyl(st, Vector3(sx * 6.10 - 0.055, by + 1.50, -8.62), 0.04, 0.03, 0.30, C_BOOT_BLACK, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(sx * 6.10 + 0.055, by + 1.50, -8.62), 0.04, 0.03, 0.30, C_BOOT_BLACK, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Upgraded Central Wrap-Around Helm Console (Z = -11.40) + Side Returns
	_st_box(st, Vector3(0.0, by + 0.52, -11.40), Vector3(6.80, 1.04, 0.88), C_CONSOLE_DARK)
	_st_box(st, Vector3(0.0, by + 1.08, -11.55), Vector3(6.60, 0.14, 0.62), C_STEEL_DARK, Vector3(0.26, 0.0, 0.0))
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 3.15, by + 0.52, -10.50), Vector3(0.56, 1.04, 1.25), C_CONSOLE_DARK)
	# Detailed Helm Wheel + Column + Twin Throttles + Compass Binnacle
	_st_box(st, Vector3(0.0, by + 0.96, -10.95), Vector3(0.32, 0.36, 0.26), C_STEEL_DARK)
	_st_cyl(st, Vector3(0.0, by + 1.12, -10.88), 0.24, 0.24, 0.05, C_STEEL_MID, 12, Vector3(PI * 0.35, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, by + 1.12, -10.86), 0.06, 0.06, 0.09, C_BRONZE, 8, Vector3(PI * 0.35, 0.0, 0.0))
	_st_box(st, Vector3(0.46, by + 1.14, -11.06), Vector3(0.20, 0.16, 0.28), C_STEEL_MID)
	_st_cyl(st, Vector3(0.42, by + 1.28, -11.06), 0.02, 0.02, 0.22, C_FIRE_RED, 6)
	_st_cyl(st, Vector3(0.50, by + 1.28, -11.06), 0.02, 0.02, 0.22, C_SAFETY_YELLOW, 6)
	_st_sphere(st, Vector3(-0.42, by + 1.20, -11.12), 0.09, C_BRONZE, 8, 5)

	# 2 Officer Chairs (Port XO at X=-2.30 & Watch Officer at X=+0.95) + Captain Command Chair (X=+2.45, Z=-9.30)
	for cx: float in [-2.30, 0.95]:
		_add_bridge_chair(st, Vector3(cx, by, -9.60), false)
	_add_bridge_chair(st, Vector3(2.45, by, -9.30), true)

	# Aft Chart & Navigation Table (X = -2.35, Z = -4.90) with Nautical Map, Compass, Parallel Ruler & Hooded Chart Lamp
	_st_box(st, Vector3(-2.35, by + 0.48, -4.90), Vector3(2.15, 0.96, 1.28), C_WOOD_TRIM)
	_st_box(st, Vector3(-2.35, by + 0.98, -4.90), Vector3(1.88, 0.025, 1.04), Color(0.86, 0.84, 0.74)) # Paper chart
	_st_box(st, Vector3(-2.35, by + 0.995, -4.90), Vector3(0.65, 0.012, 0.55), Color(0.54, 0.70, 0.76)) # East Sea bathymetry tint
	_st_box(st, Vector3(-1.85, by + 1.01, -4.65), Vector3(0.48, 0.018, 0.06), C_BRONZE, Vector3(0.0, 0.28, 0.0)) # Parallel ruler
	_st_cyl(st, Vector3(-2.95, by + 1.04, -5.22), 0.09, 0.09, 0.08, C_BRONZE, 10) # Chart compass ring
	_st_cyl(st, Vector3(-3.20, by + 1.20, -5.32), 0.025, 0.025, 0.42, C_STEEL_DARK, 6) # Chart lamp stem
	_st_box(st, Vector3(-3.12, by + 1.40, -5.25), Vector3(0.24, 0.08, 0.14), C_STEEL_DARK, Vector3(0.25, -0.35, 0.0)) # Hooded shade


static func _add_bridge_chair(st: SurfaceTool, floor_pos: Vector3, is_captain: bool) -> void:
	var pad_w: float = 0.62 if is_captain else 0.54
	var back_h: float = 0.82 if is_captain else 0.70
	var pad_col: Color = Color(0.11, 0.16, 0.28) if is_captain else C_SEAT_NAVY
	var trim_col: Color = C_BRONZE if is_captain else C_STEEL_MID
	_st_cyl(st, floor_pos + Vector3(0.0, 0.05, 0.0), 0.26, 0.22, 0.10, C_STEEL_DARK, 8)
	_st_cyl(st, floor_pos + Vector3(0.0, 0.27, 0.0), 0.08, 0.09, 0.44, C_STEEL_DARK, 8)
	_st_box(st, floor_pos + Vector3(0.0, 0.50, 0.0), Vector3(pad_w, 0.10, 0.54), pad_col)
	_st_box(st, floor_pos + Vector3(0.0, 0.50 + back_h * 0.5, 0.24), Vector3(pad_w - 0.02, back_h, 0.11), pad_col)
	# Armrests
	for sx: float in [-1.0, 1.0]:
		_st_box(st, floor_pos + Vector3(sx * (pad_w * 0.52), 0.66, 0.02), Vector3(0.07, 0.06, 0.44), trim_col)
		_st_box(st, floor_pos + Vector3(sx * (pad_w * 0.52), 0.58, 0.18), Vector3(0.05, 0.16, 0.06), C_STEEL_DARK)


static func _build_integrated_mast(st: SurfaceTool) -> void:
	var base_y := BRIDGE_ROOF_Y + 0.16
	_st_tapered_block(st, Vector3(0.0, base_y, -4.50), Vector2(4.20, 5.40), Vector2(2.75, 3.60), 3.25, C_SUPER_WHITE, C_PANEL_OFFW)
	_st_box(st, Vector3(0.0, base_y + 1.55, -6.78), Vector3(1.85, 1.15, 0.12), C_MAST_PANEL, Vector3(-0.26, 0.0, 0.0))
	_st_box(st, Vector3(0.0, base_y + 1.55, -2.22), Vector3(1.65, 1.05, 0.12), C_MAST_PANEL, Vector3(0.26, 0.0, 0.0))
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 1.76, base_y + 1.55, -4.50), Vector3(0.12, 1.15, 2.15), C_MAST_PANEL, Vector3(0.0, 0.0, sx * 0.22))

	_st_tapered_block(st, Vector3(0.0, base_y + 3.25, -4.50), Vector2(2.45, 3.10), Vector2(1.25, 1.70), 2.70, C_SUPER_WHITE, C_STEEL_MID)
	_st_cyl(st, Vector3(0.0, 20.38, -4.50), 0.42, 0.36, 0.34, C_STEEL_DARK, 8)
	_st_cyl(st, Vector3(0.0, 22.15, -4.50), 0.16, 0.06, 2.85, C_HULL_WHITE, 8)
	_st_box(st, Vector3(0.0, 19.35, -4.50), Vector3(4.90, 0.12, 0.12), C_HULL_WHITE)
	_st_strut(st, Vector3(0.0, 17.65, -2.95), Vector3(0.0, 19.76, -0.35), 0.055, C_HULL_WHITE)

	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 2.75, base_y + 0.55, -3.40), 0.48, 0.56, 1.10, C_PANEL_OFFW, 8)
		_st_sphere(st, Vector3(sx * 2.75, base_y + 1.55, -3.40), 0.86, C_HULL_WHITE, 10, 6)
		_st_cyl(st, Vector3(sx * 2.15, base_y + 2.45, -7.80), 0.03, 0.015, 4.60, C_STEEL_MID, 6)
	_st_cyl(st, Vector3(0.0, base_y + 0.25, -10.80), 0.32, 0.28, 0.50, C_STEEL_DARK, 8)
	_st_sphere(st, Vector3(0.0, base_y + 0.72, -10.80), 0.32, C_HULL_WHITE, 8, 5)


static func _build_aft_helideck_structure(st: SurfaceTool) -> void:
	var net_y := MAIN_DECK_Y - 0.14
	for sx: float in [-1.0, 1.0]:
		for nz in range(19, 39, 3):
			var st_s := _sample_hull_station(float(nz))
			var edge_x: float = float(st_s["hb_deck"])
			_st_strut(st, Vector3(sx * edge_x, MAIN_DECK_Y - 0.04, float(nz)), Vector3(sx * (edge_x + 0.85), net_y, float(nz)), 0.045, C_STEEL_MID)
		var s0 := _sample_hull_station(19.0)
		var s1 := _sample_hull_station(38.5)
		_st_strut(st, Vector3(sx * (float(s0["hb_deck"]) + 0.85), net_y, 19.0), Vector3(sx * (float(s1["hb_deck"]) + 0.85), net_y, 38.5), 0.055, C_STEEL_MID)
	for nx: float in [-4.5, -2.25, 0.0, 2.25, 4.5]:
		_st_strut(st, Vector3(nx, MAIN_DECK_Y - 0.04, 41.45), Vector3(nx, net_y, 42.25), 0.045, C_STEEL_MID)
	_st_strut(st, Vector3(-5.4, net_y, 42.25), Vector3(5.4, net_y, 42.25), 0.055, C_STEEL_MID)

	# Flight Deck Officer (FDO) Observation Booth
	_st_box(st, Vector3(-4.45, 7.75, 17.65), Vector3(1.55, 1.75, 1.05), C_SUPER_WHITE)
	_st_box(st, Vector3(-4.45, 7.95, 18.20), Vector3(1.30, 0.90, 0.08), C_BOOT_BLACK)


static func _build_exterior_stairs_and_rails(st: SurfaceTool) -> void:
	# Port Exterior Stairway #1: Main Deck (X=-5.55, Y=4.65, Z=+10.40) -> Upper Deck Catwalk (Z=+5.60 -> +1.50)
	var s1_steps: int = 12
	for i: int in range(s1_steps):
		var u: float = float(i) / float(s1_steps - 1)
		var sy: float = lerpf(MAIN_DECK_Y + 0.16, UPPER_DECK_Y - 0.12, u)
		var sz: float = lerpf(10.40, 5.60, u)
		_st_box(st, Vector3(-5.55, sy, sz), Vector3(0.92, 0.08, 0.36), C_STEEL_MID)
	_st_strut(st, Vector3(-6.02, MAIN_DECK_Y + 1.02, 10.50), Vector3(-6.02, UPPER_DECK_Y + 1.02, 5.50), 0.045, C_HULL_WHITE)
	_st_box(st, Vector3(-5.45, UPPER_DECK_Y - 0.07, 3.60), Vector3(1.22, 0.14, 4.28), C_DECK_GREY)
	_st_box(st, Vector3(-5.25, UPPER_DECK_Y - 0.07, 1.95), Vector3(1.62, 0.14, 1.04), C_DECK_GREY)
	_st_box(st, Vector3(-6.02, UPPER_DECK_Y + 1.00, 3.58), Vector3(0.05, 0.05, 4.26), C_HULL_WHITE)
	_st_box(st, Vector3(-6.02, UPPER_DECK_Y + 0.52, 3.58), Vector3(0.04, 0.04, 4.26), C_STEEL_MID)
	_st_box(st, Vector3(-5.34, UPPER_DECK_Y + 1.00, 1.45), Vector3(1.40, 0.05, 0.05), C_HULL_WHITE)

	# Upper-to-Bridge Exterior Stairway #2: Upper Deck (Z=+1.65, Y=8.80) -> Bridge Threshold (Z=-1.95, Y=11.40) -- 0 gap!
	var s2_steps: int = 10
	for i: int in range(s2_steps):
		var u: float = float(i) / float(s2_steps - 1)
		var sy: float = lerpf(UPPER_DECK_Y + 0.14, BRIDGE_FLOOR_Y - 0.06, u)
		var sz: float = lerpf(1.65, -1.92, u)
		_st_box(st, Vector3(0.0, sy, sz), Vector3(1.48, 0.08, 0.36), C_STEEL_MID)
	for sx: float in [-0.78, 0.78]:
		_st_strut(st, Vector3(sx, UPPER_DECK_Y + 1.02, 1.70), Vector3(sx, BRIDGE_FLOOR_Y + 1.02, -2.02), 0.045, C_HULL_WHITE)
		_st_strut(st, Vector3(sx, UPPER_DECK_Y + 0.52, 1.70), Vector3(sx, BRIDGE_FLOOR_Y + 0.52, -2.02), 0.032, C_STEEL_MID)

	# Upper deck perimeter guardrails (Y=8.80)
	_st_box(st, Vector3(-4.65, UPPER_DECK_Y + 1.00, -7.65), Vector3(0.05, 0.05, 18.1), C_HULL_WHITE)
	_st_box(st, Vector3(-4.65, UPPER_DECK_Y + 0.52, -7.65), Vector3(0.04, 0.04, 18.1), C_STEEL_MID)
	_st_box(st, Vector3( 4.65, UPPER_DECK_Y + 1.00, -7.45), Vector3(0.05, 0.05, 19.4), C_HULL_WHITE)
	_st_box(st, Vector3( 4.65, UPPER_DECK_Y + 0.52, -7.45), Vector3(0.04, 0.04, 19.4), C_STEEL_MID)
	_st_box(st, Vector3(-2.65, UPPER_DECK_Y + 1.00, 2.32), Vector3(4.10, 0.05, 0.05), C_HULL_WHITE)
	_st_box(st, Vector3( 2.65, UPPER_DECK_Y + 1.00, 2.32), Vector3(4.10, 0.05, 0.05), C_HULL_WHITE)


# ==============================================================================
# DC 2: 1-DC CSB-8002 SPEC LIVERY ATLAS (1024x1024 -> 512x512 LANCZOS + MIPMAPS)
# ==============================================================================

static func _get_livery_mat() -> StandardMaterial3D:
	if _cached_livery_mat != null:
		return _cached_livery_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = _get_or_build_livery_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.42
	m.roughness = 0.76
	m.metallic = 0.05
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_BACK
	_cached_livery_mat = m
	return m


static func _get_or_build_livery_texture() -> ImageTexture:
	if _cached_livery_tex != null:
		return _cached_livery_tex

	const W: int = 1024
	const H: int = 1024
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_navy   := Color(0.08, 0.18, 0.44, 1.0)
	var c_orange := Color(0.94, 0.32, 0.10, 1.0)
	var c_white  := Color(0.93, 0.94, 0.95, 1.0)
	var c_red    := Color(0.84, 0.10, 0.12, 1.0)
	var c_gold   := Color(0.98, 0.84, 0.12, 1.0)
	var c_yellow := Color(0.96, 0.80, 0.12, 1.0)

	# PATCH A (x: 0..448, y: 0..240): EXACTLY 2 Vietnam Coast Guard Stripes angled forward 16.4 deg:
	# Wide Orange-Red forward + transparent white gap + narrow Navy Blue aft (NO 3rd red stripe!)
	for py: int in range(2, 238):
		var ty: float = float(py) / 240.0
		var slant: float = (1.0 - ty) * 88.6
		for px: int in range(2, 446):
			var fx: float = float(px) - slant
			if fx >= 28.0 and fx <= 90.0:
				img.set_pixel(px, py, c_navy)
			elif fx >= 114.0 and fx <= 340.0:
				img.set_pixel(px, py, c_orange)

	# PATCH B (x: 448..656, y: 0..240): Vietnam Coast Guard Shield Emblem (gold border, navy shield, red star disc & gold anchor)
	var scx: float = 552.0
	var scy: float = 118.0
	for py: int in range(18, 224):
		var dy: float = (float(py) - scy) / 88.0
		var half_w: float = 64.0
		if dy > 0.15:
			var t: float = clampf((dy - 0.15) / 0.85, 0.0, 1.0)
			half_w = 64.0 * sqrt(maxf(0.0, 1.0 - t * t * 0.96))
		elif dy < -0.75:
			half_w = 64.0 * (1.0 - absf(dy + 0.75) * 0.25)
		for px: int in range(474, 630):
			var dx: float = absf(float(px) - scx)
			if dx <= half_w and dy >= -0.92 and dy <= 1.00:
				if dx > half_w - 7.0 or dy < -0.82 or dy > 0.90:
					img.set_pixel(px, py, c_gold)
				else:
					img.set_pixel(px, py, c_navy)
	_img_fill_circle(img, scx, scy - 6.0, 32.0, c_gold)
	_img_fill_circle(img, scx, scy - 6.0, 26.0, c_red)
	_img_fill_star5(img, scx, scy - 6.0, 21.0, 8.2, c_gold)
	_img_thick_line(img, scx - 22.0, scy + 42.0, scx + 22.0, scy + 42.0, 4.2, c_gold)
	_img_thick_line(img, scx, scy + 24.0, scx, scy + 56.0, 4.2, c_gold)

	# PATCH C (x: 656..1024, y: 0..240): Crisp Bold Dark-Navy "CSB 8005" Hull Markings!
	_img_draw_text_bold(img, "CSB 8005", 666.0, 52.0, 36.0, 136.0, 9.0, 12.5, c_navy)

	# PATCH D (x: 0..1024, y: 256..432): Bold Dark-Navy "VIETNAM COAST GUARD"
	_img_draw_text_bold(img, "VIETNAM COAST GUARD", 18.0, 280.0, 42.0, 120.0, 10.5, 13.5, c_navy)

	# PATCH E (x: 0..1024, y: 448..576): Bold Dark-Navy "CẢNH SÁT BIỂN VIỆT NAM" with Vietnamese diacritics!
	_img_draw_text_bold(img, "CẢNH SÁT BIỂN VIỆT NAM", 22.0, 476.0, 34.0, 76.0, 10.2, 10.2, c_navy)

	# PATCH F (x: 0..288, y: 592..784): Prominent Bright Red-Gold Vietnam National Flag (Twin Funnels!)
	for py: int in range(592, 784):
		for px: int in range(0, 288):
			img.set_pixel(px, py, c_red)
	_img_fill_star5(img, 144.0, 688.0, 58.0, 22.2, c_gold)

	# PATCH G (x: 320..736, y: 592..1008): Aft Helideck Aiming Circle + Giant Yellow "H" + Safety Corners
	var hcx: float = 528.0
	var hcy: float = 800.0
	_img_ring(img, hcx, hcy, 176.0, 194.0, c_white)
	_img_ring(img, hcx, hcy, 152.0, 162.0, c_yellow)
	_img_fill_rect(img, hcx - 72.0, hcy - 96.0, hcx - 38.0, hcy + 96.0, c_yellow)
	_img_fill_rect(img, hcx + 38.0, hcy - 96.0, hcx + 72.0, hcy + 96.0, c_yellow)
	_img_fill_rect(img, hcx - 56.0, hcy - 18.0, hcx + 56.0, hcy + 18.0, c_yellow)
	for sx_b: float in [-1.0, 1.0]:
		for sy_b: float in [-1.0, 1.0]:
			var bx0: float = hcx + sx_b * 196.0
			var by0: float = hcy + sy_b * 196.0
			_img_thick_line(img, bx0, by0, bx0 - sx_b * 42.0, by0, 5.0, c_white)
			_img_thick_line(img, bx0, by0, bx0, by0 - sy_b * 42.0, 5.0, c_white)

	# PATCH H (x: 768..960, y: 592..784): Crisp Military Medical Red Cross Emblem
	_img_fill_rect(img, 780.0, 604.0, 948.0, 772.0, c_white)
	_img_fill_rect(img, 844.0, 628.0, 884.0, 748.0, c_red)
	_img_fill_rect(img, 804.0, 668.0, 924.0, 708.0, c_red)

	# Lanczos 2x downsample (1024x1024 -> 512x512) + mipmaps matching CSB-8002 exact spec
	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	_cached_livery_tex = ImageTexture.create_from_image(img)
	return _cached_livery_tex


static func _get_or_build_livery_mesh() -> ArrayMesh:
	if _cached_livery_mesh != null:
		return _cached_livery_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var inv: float = 1.0 / 1024.0

	for side_sign: float in [-1.0, 1.0]:
		# 1. EXACTLY 2 Vietnam Coast Guard Diagonal Racing Stripes (angled forward 16.4 deg, wide Orange-Red fwd + Navy aft)
		_add_hull_conformal_decal(
			st, side_sign,
			-22.30, -16.10,
			0.62, 4.72,
			8, 6,
			Rect2(4.0 * inv, 4.0 * inv, 440.0 * inv, 232.0 * inv),
			side_sign < 0.0,
			0.052
		)

		# 2. Vietnam Coast Guard Shield Emblem centered squarely on the wide Orange-Red stripe on both sides
		_add_hull_conformal_decal(
			st, side_sign,
			-20.88, -18.80,
			1.62, 3.68,
			4, 4,
			Rect2(452.0 * inv, 4.0 * inv, 200.0 * inv, 232.0 * inv),
			false,
			0.074
		)

		# 3. Crisp Bold Dark-Navy "CSB 8005" on both bow flanks (never mirrored)
		_add_hull_conformal_decal(
			st, side_sign,
			-33.20, -24.20,
			2.15, 4.25,
			8, 4,
			Rect2(660.0 * inv, 8.0 * inv, 360.0 * inv, 224.0 * inv),
			false,
			0.062
		)

		# 4. Bold Dark-Navy "VIETNAM COAST GUARD" on both white aft hull sides
		_add_hull_conformal_decal(
			st, side_sign,
			-13.50, 13.50,
			1.55, 3.55,
			10, 4,
			Rect2(4.0 * inv, 260.0 * inv, 1016.0 * inv, 168.0 * inv),
			false,
			0.058
		)

		# 5. Bold Dark-Navy "CẢNH SÁT BIỂN VIỆT NAM" cleanly along BOTH sides of Tier 1 superstructure
		#    Matches CSB-8002 size/weight/proportions (12.6m x 0.77m) conforming to inward tumblehome slope!
		var sy_bot: float = 7.35
		var sy_top: float = 8.12
		var sx_bot: float = side_sign * (lerpf(5.25, 4.70, (sy_bot - MAIN_DECK_Y) / 4.15) + 0.055)
		var sx_top: float = side_sign * (lerpf(5.25, 4.70, (sy_top - MAIN_DECK_Y) / 4.15) + 0.055)
		var u0_e: float = 4.0 * inv; var u1_e: float = 1020.0 * inv
		var v0_e: float = 452.0 * inv; var v1_e: float = 572.0 * inv
		if side_sign > 0.0:
			_st_uv_quad(
				st,
				Vector3(sx_bot, sy_bot, -1.40), Vector3(sx_top, sy_top, -1.40),
				Vector3(sx_top, sy_top, -14.00), Vector3(sx_bot, sy_bot, -14.00),
				Vector2(u0_e, v1_e), Vector2(u0_e, v0_e), Vector2(u1_e, v0_e), Vector2(u1_e, v1_e)
			)
		else:
			_st_uv_quad(
				st,
				Vector3(sx_bot, sy_bot, -14.00), Vector3(sx_top, sy_top, -14.00),
				Vector3(sx_top, sy_top, -1.40), Vector3(sx_bot, sy_bot, -1.40),
				Vector2(u0_e, v1_e), Vector2(u0_e, v0_e), Vector2(u1_e, v0_e), Vector2(u1_e, v1_e)
			)

		# 6. 2 Prominent Vietnam National Flags on the outer sloped faces of the Twin Funnels!
		var fy_b: float = 10.35; var fy_t: float = 11.75
		var fx_b: float = side_sign * (lerpf(3.325, 3.125, (fy_b - 9.45) / 2.65) + 0.055)
		var fx_t: float = side_sign * (lerpf(3.325, 3.125, (fy_t - 9.45) / 2.65) + 0.055)
		var fz_f: float = 4.55; var fz_a: float = 6.65
		var u0_f: float = 4.0 * inv; var u1_f: float = 284.0 * inv
		var v0_f: float = 596.0 * inv; var v1_f: float = 780.0 * inv
		if side_sign > 0.0:
			_st_uv_quad(
				st,
				Vector3(fx_b, fy_b, fz_a), Vector3(fx_t, fy_t, fz_a),
				Vector3(fx_t, fy_t, fz_f), Vector3(fx_b, fy_b, fz_f),
				Vector2(u0_f, v1_f), Vector2(u0_f, v0_f), Vector2(u1_f, v0_f), Vector2(u1_f, v1_f)
			)
		else:
			_st_uv_quad(
				st,
				Vector3(fx_b, fy_b, fz_f), Vector3(fx_t, fy_t, fz_f),
				Vector3(fx_t, fy_t, fz_a), Vector3(fx_b, fy_b, fz_a),
				Vector2(u0_f, v1_f), Vector2(u0_f, v0_f), Vector2(u1_f, v0_f), Vector2(u1_f, v1_f)
			)

	# 7. Stern Transom Centered "CSB 8005" (Z = +41.57, facing +Z)
	var u0_c: float = 660.0 * inv; var u1_c: float = 1020.0 * inv
	var v0_c: float = 8.0 * inv; var v1_c: float = 232.0 * inv
	_st_uv_quad(
		st,
		Vector3(-2.40, 2.15, 41.57), Vector3(-2.40, 3.55, 41.57),
		Vector3( 2.40, 3.55, 41.57), Vector3( 2.40, 2.15, 41.57),
		Vector2(u0_c, v1_c), Vector2(u0_c, v0_c), Vector2(u1_c, v0_c), Vector2(u1_c, v1_c)
	)

	# 8. Aft Helideck Aiming Circle + Giant Yellow "H" + Safety Corners centered at (0, 4.675, +28.50)
	var u0_h: float = 324.0 * inv; var u1_h: float = 732.0 * inv
	var v0_h: float = 596.0 * inv; var v1_h: float = 1004.0 * inv
	var hc := Vector3(0.0, MAIN_DECK_Y + 0.025, 28.50)
	var hr: float = 5.40
	_st_uv_quad(
		st,
		hc + Vector3(-hr, 0.0,  hr), hc + Vector3(-hr, 0.0, -hr),
		hc + Vector3( hr, 0.0, -hr), hc + Vector3( hr, 0.0,  hr),
		Vector2(u0_h, v1_h), Vector2(u0_h, v0_h), Vector2(u1_h, v0_h), Vector2(u1_h, v1_h)
	)

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_livery_mat())
	_cached_livery_mesh = mesh
	return mesh


## Generates a curved grid of UV quads strictly conforming to the Sea Axe white hull surface (including chine knuckle!)
static func _add_hull_conformal_decal(
	st: SurfaceTool,
	side_sign: float,
	z_fwd: float,
	z_aft: float,
	y_bot: float,
	y_top: float,
	cols: int,
	rows: int,
	uv_rect: Rect2,
	flip_u: bool,
	proud_offset: float
) -> void:
	# Build exact vertical sample fractions including the stealth chine knuckle so 0 chord sag occurs at the knuckle!
	var v_fracs: Array[float] = []
	for ri: int in range(rows + 1):
		v_fracs.append(float(ri) / float(rows))
	var st_mid := _sample_hull_station((z_fwd + z_aft) * 0.5)
	var y_chine_mid: float = float(st_mid["deck_y"]) * 0.64
	if y_chine_mid > y_bot + 0.08 and y_chine_mid < y_top - 0.08:
		var ch_f: float = (y_chine_mid - y_bot) / maxf(y_top - y_bot, 0.01)
		var already_near := false
		for vf: float in v_fracs:
			if absf(vf - ch_f) < 0.03:
				already_near = true
				break
		if not already_near:
			v_fracs.append(ch_f)
			v_fracs.sort()

	var row_cnt: int = v_fracs.size() - 1
	var pts: Array[Array] = []
	for ci: int in range(cols + 1):
		var col_pts: Array[Vector3] = []
		var fu: float = float(ci) / float(cols)
		var pz: float = lerpf(z_aft, z_fwd, fu) if side_sign > 0.0 else lerpf(z_fwd, z_aft, fu)
		for ri: int in range(row_cnt + 1):
			var fv: float = v_fracs[ri]
			var py: float = lerpf(y_bot, y_top, fv)
			var q: Dictionary = _query_white_hull_surface(pz, py, side_sign)
			var p: Vector3 = (q["pos"] as Vector3) + (q["normal"] as Vector3) * proud_offset
			col_pts.append(p)
		pts.append(col_pts)

	for ci: int in range(cols):
		var u0_n: float = float(ci) / float(cols)
		var u1_n: float = float(ci + 1) / float(cols)
		if flip_u:
			u0_n = 1.0 - u0_n
			u1_n = 1.0 - u1_n
		var uu0: float = uv_rect.position.x + u0_n * uv_rect.size.x
		var uu1: float = uv_rect.position.x + u1_n * uv_rect.size.x
		for ri: int in range(row_cnt):
			var v_bot: float = uv_rect.position.y + (1.0 - v_fracs[ri]) * uv_rect.size.y
			var v_top: float = uv_rect.position.y + (1.0 - v_fracs[ri + 1]) * uv_rect.size.y
			_st_uv_quad(
				st,
				pts[ci][ri], pts[ci][ri + 1], pts[ci + 1][ri + 1], pts[ci + 1][ri],
				Vector2(uu0, v_bot), Vector2(uu0, v_top), Vector2(uu1, v_top), Vector2(uu1, v_bot)
			)


# ==============================================================================
# DC 3: 360-DEG REVERSE-RAKED PANORAMIC BRIDGE GLASS & LOWER ECR WINDOW GLASS
# ==============================================================================

static func _get_glass_mat() -> StandardMaterial3D:
	if _cached_glass_mat != null:
		return _cached_glass_mat
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.18, 0.28, 0.36)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.roughness = 0.08
	mat.metallic = 0.22
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cached_glass_mat = mat
	return mat


static func _get_or_build_bridge_glass_mesh() -> ArrayMesh:
	if _cached_bridge_glass_mesh != null:
		return _cached_bridge_glass_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0 := BRIDGE_FLOOR_Y + 1.06
	var y1 := BRIDGE_ROOF_Y - 0.06
	var c := Color.WHITE

	# Forward reverse-raked windshield
	_st_quad(
		st,
		Vector3(-4.10, y0, -12.36),
		Vector3( 4.10, y0, -12.36),
		Vector3( 4.26, y1, -12.86),
		Vector3(-4.26, y1, -12.86),
		c
	)
	# Starboard & Port panoramic bridge glass (leaving open side wing doors Z in [-8.25 .. -7.00])
	for sx: float in [-1.0, 1.0]:
		_st_quad(
			st,
			Vector3(sx * 4.18, y0, -12.34),
			Vector3(sx * 4.42, y1, -12.80),
			Vector3(sx * 4.42, y1, -8.28),
			Vector3(sx * 4.18, y0, -8.28),
			c
		)
		_st_quad(
			st,
			Vector3(sx * 4.18, y0, -6.96),
			Vector3(sx * 4.42, y1, -6.96),
			Vector3(sx * 4.42, y1, -2.06),
			Vector3(sx * 4.18, y0, -2.06),
			c
		)
	# Aft bridge panoramic windows flanking center doorway
	for sx: float in [-1.0, 1.0]:
		var x_in: float = sx * 1.18
		var x_out: float = sx * 4.15
		if sx > 0.0:
			_st_quad(st, Vector3(x_in, y0, -2.02), Vector3(x_in, y1, -1.88), Vector3(x_out, y1, -1.88), Vector3(x_out, y0, -2.02), c)
		else:
			_st_quad(st, Vector3(x_out, y0, -2.02), Vector3(x_out, y1, -1.88), Vector3(x_in, y1, -1.88), Vector3(x_in, y0, -2.02), c)

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_glass_mat())
	_cached_bridge_glass_mesh = mesh
	return mesh


static func _get_or_build_lower_glass_mesh() -> ArrayMesh:
	if _cached_lower_glass_mesh != null:
		return _cached_lower_glass_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c := Color.WHITE
	# Windowed Engine Control Booth (ECR) panoramic observation window overlooking Twin MTU diesels (Z = +6.38)
	_st_quad(
		st,
		Vector3(1.70, MACHINERY_DECK_Y + 1.05, 6.38),
		Vector3(1.70, MACHINERY_DECK_Y + 2.35, 6.38),
		Vector3(4.20, MACHINERY_DECK_Y + 2.35, 6.38),
		Vector3(4.20, MACHINERY_DECK_Y + 1.05, 6.38),
		c
	)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_glass_mat())
	_cached_lower_glass_mesh = mesh
	return mesh


# ==============================================================================
# DC 4: EMISSIVE NAVIGATION LIGHTS + HELIDECK LEDS + BRIDGE DISPLAYS & OVERHEAD
# ==============================================================================

static func _get_emissive_mat() -> StandardMaterial3D:
	if _cached_emissive_mat != null:
		return _cached_emissive_mat
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	_cached_emissive_mat = mat
	return mat


static func _get_or_build_emissive_mesh() -> ArrayMesh:
	if _cached_emissive_mesh != null:
		return _cached_emissive_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_port_red   := Color(1.0, 0.16, 0.12)
	var c_stbd_green := Color(0.14, 1.0, 0.34)
	var c_mast_white := Color(1.0, 0.98, 0.86)
	var c_heli_green := Color(0.22, 0.96, 0.42)
	var c_heli_amber := Color(1.0, 0.78, 0.18)
	var c_obs_red    := Color(1.0, 0.22, 0.16)
	var c_warm_lamp  := Color(1.0, 0.88, 0.58)

	# International COLREGs Navigation Lights + Mast Lights + Hangar Flood Bars (0 dynamic lights!)
	_st_box(st, Vector3(-6.78, BRIDGE_FLOOR_Y + 1.02, -9.35), Vector3(0.18, 0.24, 0.24), c_port_red)
	_st_box(st, Vector3( 6.78, BRIDGE_FLOOR_Y + 1.02, -9.35), Vector3(0.18, 0.24, 0.24), c_stbd_green)
	_st_box(st, Vector3(0.0, 20.15, -5.45), Vector3(0.22, 0.28, 0.22), c_mast_white)
	_st_box(st, Vector3(0.0, 23.62, -4.50), Vector3(0.18, 0.22, 0.18), c_obs_red)
	_st_box(st, Vector3(0.0, 9.58, 17.56), Vector3(0.26, 0.22, 0.18), c_mast_white)
	_st_box(st, Vector3(-2.45, 9.25, 17.64), Vector3(1.10, 0.14, 0.08), c_mast_white)
	_st_box(st, Vector3( 2.45, 9.25, 17.64), Vector3(1.10, 0.14, 0.08), c_mast_white)

	# Open Aft Helideck Perimeter Night Deck Lights
	for lz: float in [19.2, 23.8, 28.5, 33.2, 37.8]:
		var st_s := _sample_hull_station(lz)
		var ex: float = float(st_s["hb_deck"]) - 0.55
		_st_box(st, Vector3(-ex, MAIN_DECK_Y + 0.06, lz), Vector3(0.16, 0.09, 0.16), c_heli_green)
		_st_box(st, Vector3( ex, MAIN_DECK_Y + 0.06, lz), Vector3(0.16, 0.09, 0.16), c_heli_green)
	for lx: float in [-4.0, -1.4, 1.4, 4.0]:
		_st_box(st, Vector3(lx, MAIN_DECK_Y + 0.06, 39.2), Vector3(0.16, 0.09, 0.16), c_heli_amber)

	# RHIB Davit Control Panel Ready LED
	_st_box(st, Vector3(5.08, MAIN_DECK_Y + 1.24, 4.25), Vector3(0.06, 0.10, 0.12), c_stbd_green)

	# 3 Glowing Bridge Console Screens (Left Radar PPI, Center ECDIS Chart, Right GMDSS/Propulsion Telemetry)
	var sy: float = BRIDGE_FLOOR_Y + 1.24
	var sz: float = -11.44
	var tilt := Basis.from_euler(Vector3(-0.34, 0.0, 0.0))
	var xf_l := Transform3D(tilt, Vector3(-1.95, sy, sz))
	_st_box_xf(st, xf_l, Vector3(0.0, 0.0, 0.0), Vector3(0.84, 0.44, 0.02), Color(0.04, 0.16, 0.11))
	_st_box_xf(st, xf_l, Vector3(0.0, 0.0, 0.015), Vector3(0.30, 0.30, 0.01), Color(0.18, 0.90, 0.46))
	_st_box_xf(st, xf_l, Vector3(0.0, 0.0, 0.022), Vector3(0.24, 0.24, 0.01), Color(0.04, 0.16, 0.11))
	_st_box_xf(st, xf_l, Vector3(0.06, 0.04, 0.028), Vector3(0.15, 0.022, 0.01), Color(0.45, 1.0, 0.65))
	var xf_c := Transform3D(tilt, Vector3(0.0, sy, sz))
	_st_box_xf(st, xf_c, Vector3(0.0, 0.0, 0.0), Vector3(0.84, 0.44, 0.02), Color(0.06, 0.24, 0.40))
	_st_box_xf(st, xf_c, Vector3(0.0, 0.0, 0.015), Vector3(0.22, 0.14, 0.01), Color(0.32, 0.72, 0.38))
	_st_box_xf(st, xf_c, Vector3(0.0, 0.08, 0.018), Vector3(0.64, 0.03, 0.01), Color(0.98, 0.84, 0.22))
	var xf_r := Transform3D(tilt, Vector3(1.95, sy, sz))
	_st_box_xf(st, xf_r, Vector3(0.0, 0.0, 0.0), Vector3(0.84, 0.44, 0.02), Color(0.06, 0.12, 0.22))
	for bi: int in range(4):
		var bx: float = -0.24 + float(bi) * 0.16
		var bh: float = 0.25 if (bi % 2 == 0) else 0.17
		var bc: Color = Color(0.22, 0.86, 0.98) if bi < 3 else Color(0.98, 0.70, 0.18)
		_st_box_xf(st, xf_r, Vector3(bx, -0.14 + bh * 0.5, 0.015), Vector3(0.10, bh, 0.01), bc)

	# Bridge Overhead Switch & Repeater Panel Glowing Tiles + Chart Lamp Glow + Bridge Ceiling Strips
	var oh_xf := Transform3D(Basis.from_euler(Vector3(0.32, 0.0, 0.0)), Vector3(0.0, BRIDGE_ROOF_Y - 0.28, -11.15))
	for oi: int in range(4):
		var ox: float = -1.95 + float(oi) * 1.30
		var ocol: Color = Color(0.16, 0.88, 0.96) if (oi % 2 == 0) else Color(0.98, 0.76, 0.22)
		_st_box_xf(st, oh_xf, Vector3(ox, 0.0, 0.02), Vector3(0.92, 0.18, 0.015), Color(0.06, 0.12, 0.18))
		_st_box_xf(st, oh_xf, Vector3(ox, 0.0, 0.032), Vector3(0.64, 0.06, 0.01), ocol)
	_st_box(st, Vector3(-3.10, BRIDGE_FLOOR_Y + 1.34, -5.24), Vector3(0.12, 0.04, 0.08), c_warm_lamp)
	# Bridge emissive ceiling LED strips
	for lz_b: float in [-9.2, -5.2]:
		_st_box(st, Vector3(-1.80, BRIDGE_ROOF_Y - 0.08, lz_b), Vector3(1.90, 0.03, 0.14), c_mast_white)
		_st_box(st, Vector3( 1.80, BRIDGE_ROOF_Y - 0.08, lz_b), Vector3(1.90, 0.03, 0.14), c_mast_white)

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_emissive_mat())
	_cached_emissive_mesh = mesh
	return mesh


# ==============================================================================
# SEAMLESS 3-DECK LOWER INTERIOR (MAIN DECK Y=5.05m & MACHINERY DECK Y=1.95m)
# ==============================================================================

static func _get_or_build_lower_interior_mesh() -> ArrayMesh:
	if _cached_lower_interior_mesh != null:
		return _cached_lower_interior_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_wall        := Color(0.84, 0.87, 0.90)
	var c_wall_low    := Color(0.74, 0.78, 0.82)
	var c_ceiling     := Color(0.89, 0.91, 0.93)
	var c_floor_cic   := Color(0.22, 0.26, 0.32)
	var c_floor_room  := Color(0.70, 0.74, 0.78)
	var c_floor_med   := Color(0.80, 0.85, 0.86)
	var c_floor_eng   := Color(0.20, 0.23, 0.27)
	var c_grating     := Color(0.30, 0.34, 0.38)
	var c_console     := Color(0.18, 0.23, 0.30)
	var c_console_hi  := Color(0.28, 0.34, 0.42)
	var c_wood        := Color(0.54, 0.36, 0.22)
	var c_brass       := Color(0.84, 0.68, 0.24)
	var c_chair_nav   := Color(0.14, 0.22, 0.38)
	var c_cot_white   := Color(0.94, 0.95, 0.96)
	var c_blanket     := Color(0.14, 0.34, 0.62)
	var c_step        := Color(0.32, 0.36, 0.40)
	var c_rail        := Color(0.78, 0.82, 0.86)
	var c_stainless   := Color(0.74, 0.78, 0.82)
	var c_locker      := Color(0.46, 0.52, 0.58)
	var c_trim_dk     := Color(0.15, 0.18, 0.22)
	var c_red         := Color(0.84, 0.14, 0.14)
	var c_yellow      := Color(0.94, 0.78, 0.14)
	var c_orange      := Color(0.95, 0.38, 0.08)
	var c_mtu_green   := Color(0.16, 0.42, 0.32)
	var c_mtu_dk      := Color(0.10, 0.26, 0.20)
	var c_silver      := Color(0.76, 0.79, 0.83)
	var c_crate_tan   := Color(0.62, 0.48, 0.30)
	var c_dive_blk    := Color(0.14, 0.16, 0.20)

	# --------------------------------------------------------------------------
	# A. INTERIOR U-TURN STAIRWELL: BRIDGE (11.40) -> MID-LANDING (8.25) -> MAIN DECK CIC (5.05)
	# --------------------------------------------------------------------------
	# Flight A: X in [1.65..3.00], Z = -6.20 (Y=11.40) -> Z = -3.15 (Y=8.25), 11 steps
	const FA_STEPS: int = 11
	var fa_rise: float = (BRIDGE_FLOOR_Y - MID_LANDING_Y) / float(FA_STEPS)
	var fa_run: float = 3.05 / float(FA_STEPS)
	for si: int in range(FA_STEPS):
		var u: float = (float(si) + 0.5) / float(FA_STEPS)
		var sy_t: float = lerpf(BRIDGE_FLOOR_Y - 0.04, MID_LANDING_Y + 0.06, u)
		var sz: float = lerpf(-6.20, -3.15, u)
		_st_box(st, Vector3(2.325, sy_t - fa_rise * 0.55, sz), Vector3(1.34, fa_rise * 1.12, fa_run + 0.04), c_step)
		_st_box(st, Vector3(2.325, sy_t, sz + fa_run * 0.42), Vector3(1.30, 0.016, 0.028), c_brass)
	_st_strut(st, Vector3(1.66, BRIDGE_FLOOR_Y + 0.92, -6.20), Vector3(1.66, MID_LANDING_Y + 0.92, -3.15), 0.032, c_rail)
	_st_strut(st, Vector3(2.99, BRIDGE_FLOOR_Y + 0.92, -6.20), Vector3(2.99, MID_LANDING_Y + 0.92, -3.15), 0.032, c_rail)

	# Mid-Landing Slab (Y=8.25, X in [0.15..3.05], Z in [-3.20..-2.12]) + Enclosure Walls inside Tier 2
	_st_box(st, Vector3(1.60, MID_LANDING_Y - 0.08, -2.66), Vector3(2.90, 0.16, 1.08), c_floor_cic)
	_st_box(st, Vector3(1.60, 9.80, -2.10), Vector3(2.96, 3.16, 0.14), c_wall)       # Aft stairwell wall (Z=-2.10)
	_st_box(st, Vector3(3.06, 9.80, -4.30), Vector3(0.14, 3.16, 4.46), c_wall)       # Stbd stairwell wall (X=3.06)
	_st_box(st, Vector3(0.14, 9.80, -4.30), Vector3(0.14, 3.16, 4.46), c_wall)       # Port stairwell wall (X=0.14)
	_st_box(st, Vector3(1.60, 9.80, -6.48), Vector3(2.96, 3.16, 0.14), c_wall)       # Fwd stairwell wall (Z=-6.48)
	_st_box(st, Vector3(1.60, 11.34, -2.66), Vector3(2.90, 0.10, 1.08), c_ceiling)   # Mid-landing ceiling under bridge

	# Flight B: X in [0.20..1.55], Z = -3.15 (Y=8.25) -> Z = -6.40 (Y=5.05), 11 steps
	const FB_STEPS: int = 11
	var fb_rise: float = (MID_LANDING_Y - MAIN_DECK_INT_Y) / float(FB_STEPS)
	var fb_run: float = 3.25 / float(FB_STEPS)
	for si: int in range(FB_STEPS):
		var u: float = (float(si) + 0.5) / float(FB_STEPS)
		var sy_t: float = lerpf(MID_LANDING_Y - 0.04, MAIN_DECK_INT_Y + 0.06, u)
		var sz: float = lerpf(-3.15, -6.40, u)
		_st_box(st, Vector3(0.875, sy_t - fb_rise * 0.55, sz), Vector3(1.34, fb_rise * 1.12, fb_run + 0.04), c_step)
		_st_box(st, Vector3(0.875, sy_t, sz - fb_run * 0.42), Vector3(1.30, 0.016, 0.028), c_brass)
	_st_strut(st, Vector3(0.22, MID_LANDING_Y + 0.92, -3.15), Vector3(0.22, MAIN_DECK_INT_Y + 0.92, -6.40), 0.032, c_rail)
	_st_strut(st, Vector3(1.54, MID_LANDING_Y + 0.92, -3.15), Vector3(1.54, MAIN_DECK_INT_Y + 0.92, -6.40), 0.032, c_rail)
	# CIC-level stairwell partition backing under Flight A/Mid-Landing (X in [0.15..3.05], Z in [-6.35..-2.10])
	_st_box(st, Vector3(1.60, 6.60, -2.12), Vector3(2.92, 3.10, 0.14), c_wall)       # Aft wall
	_st_box(st, Vector3(3.04, 6.60, -4.24), Vector3(0.14, 3.10, 4.24), c_wall)       # Stbd wall
	_st_box(st, Vector3(0.16, 6.60, -4.24), Vector3(0.14, 3.10, 4.24), c_wall)       # Port wall
	_st_box(st, Vector3(2.30, 6.60, -6.32), Vector3(1.50, 3.10, 0.14), c_wall)       # Under-Flight-A front wall

	# --------------------------------------------------------------------------
	# B. STAIRCASE FLIGHT C: MAIN DECK CIC (Y=5.05, Z=-5.60) -> MACHINERY DECK (Y=1.95, Z=-2.20)
	# --------------------------------------------------------------------------
	const FC_STEPS: int = 12
	var fc_rise: float = (MAIN_DECK_INT_Y - MACHINERY_DECK_Y) / float(FC_STEPS)
	var fc_run: float = 3.40 / float(FC_STEPS)
	for si: int in range(FC_STEPS):
		var u: float = (float(si) + 0.5) / float(FC_STEPS)
		var sy_t: float = lerpf(MAIN_DECK_INT_Y - 0.04, MACHINERY_DECK_Y + 0.06, u)
		var sz: float = lerpf(-5.60, -2.20, u)
		_st_box(st, Vector3(-3.05, sy_t - fc_rise * 0.55, sz), Vector3(1.38, fc_rise * 1.12, fc_run + 0.04), c_step)
		_st_box(st, Vector3(-3.05, sy_t, sz + fc_run * 0.42), Vector3(1.34, 0.016, 0.028), c_brass)
	_st_strut(st, Vector3(-3.74, MAIN_DECK_INT_Y + 0.92, -5.60), Vector3(-3.74, MACHINERY_DECK_Y + 0.92, -2.20), 0.032, c_rail)
	_st_strut(st, Vector3(-2.36, MAIN_DECK_INT_Y + 0.92, -5.60), Vector3(-2.36, MACHINERY_DECK_Y + 0.92, -2.20), 0.032, c_rail)
	# CIC protective guardrails around Flight C cutout (inboard X=-2.28 & aft Z=-2.15)
	_st_strut(st, Vector3(-2.28, MAIN_DECK_INT_Y + 0.94, -5.62), Vector3(-2.28, MAIN_DECK_INT_Y + 0.94, -2.15), 0.028, c_brass)
	_st_strut(st, Vector3(-2.28, MAIN_DECK_INT_Y + 0.50, -5.62), Vector3(-2.28, MAIN_DECK_INT_Y + 0.50, -2.15), 0.020, c_rail)
	_st_strut(st, Vector3(-3.82, MAIN_DECK_INT_Y + 0.94, -2.15), Vector3(-2.28, MAIN_DECK_INT_Y + 0.94, -2.15), 0.028, c_brass)
	_st_strut(st, Vector3(-3.82, MAIN_DECK_INT_Y + 0.50, -2.15), Vector3(-2.28, MAIN_DECK_INT_Y + 0.50, -2.15), 0.020, c_rail)
	for gz: float in [-5.60, -3.90, -2.15]:
		_st_box(st, Vector3(-2.28, MAIN_DECK_INT_Y + 0.47, gz), Vector3(0.045, 0.94, 0.045), c_rail)
	_st_box(st, Vector3(-3.05, MAIN_DECK_INT_Y + 0.47, -2.15), Vector3(0.045, 0.94, 0.045), c_rail)

	# --------------------------------------------------------------------------
	# C. MAIN DECK ENCLOSURE (Y = 5.05 .. 8.15, X in [-4.00..+4.00], Z in [-11.50..+16.40])
	# --------------------------------------------------------------------------
	# CIC Floor Slab split cleanly around Flight C cutout (X in [-3.82..-2.28], Z in [-5.65..-2.15])
	_st_box(st, Vector3( 0.00, 4.97, -8.575), Vector3(8.16, 0.16, 5.85), c_floor_cic) # Fwd Z in [-11.50..-5.65]
	_st_box(st, Vector3( 0.00, 4.97, -0.475), Vector3(8.16, 0.16, 3.35), c_floor_cic) # Aft Z in [-2.15..+1.20]
	_st_box(st, Vector3(-3.95, 4.97, -3.900), Vector3(0.26, 0.16, 3.50), c_floor_cic) # Port rim
	_st_box(st, Vector3( 0.90, 4.97, -3.900), Vector3(6.36, 0.16, 3.50), c_floor_cic) # Center+Stbd strip
	# Aft Main Deck Floors: Central Corridor, Port SAR Medical Room, Starboard Quarters/Galley (Z in [+1.20..+16.40])
	_st_box(st, Vector3( 0.00, 4.97,  8.80), Vector3(2.14, 0.16, 15.20), c_floor_room)
	_st_box(st, Vector3(-2.55, 4.97,  8.80), Vector3(3.04, 0.16, 15.20), c_floor_med)
	_st_box(st, Vector3( 2.55, 4.97,  8.80), Vector3(3.04, 0.16, 15.20), c_floor_room)

	# Main Deck Ceiling (Y = 8.15, leaving interior stairwell cutout X in [0.15..3.05], Z in [-6.45..-2.10] OPEN!)
	_st_box(st, Vector3( 0.00, 8.20, -8.975), Vector3(8.16, 0.12, 5.05), c_ceiling) # Fwd Z in [-11.50..-6.45]
	_st_box(st, Vector3(-1.95, 8.20, -4.275), Vector3(4.24, 0.12, 4.35), c_ceiling) # Port beside stairwell
	_st_box(st, Vector3( 3.56, 8.20, -4.275), Vector3(1.04, 0.12, 4.35), c_ceiling) # Stbd beside stairwell
	_st_box(st, Vector3( 0.00, 8.20,  7.150), Vector3(8.16, 0.12, 18.50), c_ceiling) # Aft Z in [-2.10..+16.40]

	# Main Deck Perimeter Bulkheads (Z = -11.50 fwd, X = +-4.00 sides leaving doors Z in [-1.85..-0.45] open, Z = +16.40 aft leaving X in [-0.95..+0.95] open!)
	_st_box(st, Vector3(0.0, 6.60, -11.52), Vector3(8.16, 3.20, 0.16), c_wall)
	for sx: float in [-1.0, 1.0]:
		var wx: float = sx * 4.02
		_st_box(st, Vector3(wx, 6.60, -6.68), Vector3(0.16, 3.20, 9.66), c_wall) # Z in [-11.51..-1.85]
		_st_box(st, Vector3(wx, 7.66, -1.15), Vector3(0.18, 1.06, 1.46), c_wall) # Side doorway header
		_st_box(st, Vector3(wx, 6.60,  7.98), Vector3(0.16, 3.20, 16.86), c_wall) # Z in [-0.45..+16.41]
		_st_box(st, Vector3(wx, 6.12, -1.87), Vector3(0.22, 2.16, 0.08), c_trim_dk)
		_st_box(st, Vector3(wx, 6.12, -0.43), Vector3(0.22, 2.16, 0.08), c_trim_dk)

	# Transverse Bulkhead CIC <-> Aft Rooms (Z = +1.20, center doorway X in [-1.05..+1.05])
	_st_box(st, Vector3(-2.54, 6.60, 1.20), Vector3(3.04, 3.20, 0.16), c_wall)
	_st_box(st, Vector3( 2.54, 6.60, 1.20), Vector3(3.04, 3.20, 0.16), c_wall)
	_st_box(st, Vector3( 0.00, 7.72, 1.20), Vector3(2.24, 0.94, 0.18), c_wall)
	_st_box(st, Vector3(-1.05, 6.18, 1.20), Vector3(0.08, 2.26, 0.22), c_trim_dk)
	_st_box(st, Vector3( 1.05, 6.18, 1.20), Vector3(0.08, 2.26, 0.22), c_trim_dk)

	# Central Corridor Longitudinal Walls (X = -1.05 Port Medical door Z=[4.80..6.40]; X = +1.05 Stbd doors Z=[4.40..6.00] & [11.40..13.00])
	# Port wall X = -1.05
	_st_box(st, Vector3(-1.05, 6.60,  3.00), Vector3(0.14, 3.20, 3.60), c_wall) # Z in [1.20..4.80]
	_st_box(st, Vector3(-1.05, 7.72,  5.60), Vector3(0.16, 0.94, 1.66), c_wall) # Header Z in [4.80..6.40]
	_st_box(st, Vector3(-1.05, 6.60, 11.40), Vector3(0.14, 3.20, 10.00), c_wall) # Z in [6.40..16.40]
	_st_box(st, Vector3(-1.05, 6.18,  4.78), Vector3(0.20, 2.26, 0.08), c_trim_dk)
	_st_box(st, Vector3(-1.05, 6.18,  6.42), Vector3(0.20, 2.26, 0.08), c_trim_dk)
	# Starboard wall X = +1.05
	_st_box(st, Vector3( 1.05, 6.60,  2.80), Vector3(0.14, 3.20, 3.20), c_wall) # Z in [1.20..4.40]
	_st_box(st, Vector3( 1.05, 7.72,  5.20), Vector3(0.16, 0.94, 1.66), c_wall) # Header Quarters door
	_st_box(st, Vector3( 1.05, 6.60,  8.70), Vector3(0.14, 3.20, 5.40), c_wall) # Z in [6.00..11.40]
	_st_box(st, Vector3( 1.05, 7.72, 12.20), Vector3(0.16, 0.94, 1.66), c_wall) # Header Galley door
	_st_box(st, Vector3( 1.05, 6.60, 14.70), Vector3(0.14, 3.20, 3.40), c_wall) # Z in [13.00..16.40]
	for dz_j: float in [4.38, 6.02, 11.38, 13.02]:
		_st_box(st, Vector3(1.05, 6.18, dz_j), Vector3(0.20, 2.26, 0.08), c_trim_dk)

	# Aft Interior Bulkhead sealing Medical & Galley at Z = +16.40 (leaving central corridor door X in [-0.98..+0.98] open!)
	_st_box(st, Vector3(-2.52, 6.60, 16.40), Vector3(3.08, 3.20, 0.16), c_wall)
	_st_box(st, Vector3( 2.52, 6.60, 16.40), Vector3(3.08, 3.20, 0.16), c_wall)
	_st_box(st, Vector3( 0.00, 7.72, 16.40), Vector3(2.14, 0.94, 0.18), c_wall)
	_st_box(st, Vector3(-0.98, 6.18, 16.40), Vector3(0.08, 2.26, 0.22), c_trim_dk)
	_st_box(st, Vector3( 0.98, 6.18, 16.40), Vector3(0.08, 2.26, 0.22), c_trim_dk)

	# --------------------------------------------------------------------------
	# ROOM 1: COMBAT INFORMATION CENTER (CIC, Y = 5.05, Z in [-11.50..+1.20])
	# --------------------------------------------------------------------------
	# South China Sea Tactical Map Table at (-1.40, 5.05, -7.80)
	_st_box(st, Vector3(-1.40, 5.47, -7.80), Vector3(1.86, 0.84, 1.24), c_console)
	_st_box(st, Vector3(-1.40, 5.93, -7.80), Vector3(1.96, 0.08, 1.34), c_console_hi)
	_st_cyl(st, Vector3(-1.62, 6.02, -7.75), 0.06, 0.02, 0.10, c_brass, 6)   # Truong Sa Lon marker
	_st_cyl(st, Vector3(-1.05, 6.02, -8.02), 0.05, 0.02, 0.09, c_red, 6)     # Contact marker
	_st_cyl(st, Vector3(-1.18, 6.02, -7.52), 0.05, 0.02, 0.09, c_orange, 6)  # SAR beacon marker

	# 2 Radar / AIS / Comms Console Stations along forward bulkhead (Z = -10.85) + 2 Watch Chairs
	for cx_c: float in [-2.15, 1.65]:
		_st_box(st, Vector3(cx_c, 5.53, -10.85), Vector3(2.10, 0.96, 0.86), c_console)
		_st_box(st, Vector3(cx_c, 6.28, -11.08), Vector3(1.98, 0.66, 0.34), c_console_hi, Vector3(0.24, 0.0, 0.0))
		_st_cyl(st, Vector3(cx_c + 0.28, 6.10, -10.56), 0.02, 0.018, 0.14, c_trim_dk, 6)
		_add_bridge_chair(st, Vector3(cx_c, MAIN_DECK_INT_Y, -9.85), false)

	# Readiness Status Board Frame on Port CIC Bulkhead (X = -3.90, Z = -7.80)
	_st_box(st, Vector3(-3.90, 6.62, -7.80), Vector3(0.08, 1.36, 2.30), c_console)
	_st_box(st, Vector3(-3.88, 7.26, -7.80), Vector3(0.10, 0.10, 2.26), c_brass)

	# --------------------------------------------------------------------------
	# ROOM 2: SAR MEDICAL ROOM (Port Y = 5.05, X in [-4.00..-1.05], Z in [+1.20..+16.40])
	# --------------------------------------------------------------------------
	# 2 Emergency Beds with Steel Safety Rails, White Mattresses, Pillows & Blankets (Z = 3.10 & Z = 8.00)
	for mbz: float in [3.10, 8.00]:
		_st_box(st, Vector3(-3.26, 5.42, mbz), Vector3(1.12, 0.12, 2.02), c_stainless)
		for lx: float in [-3.76, -2.76]:
			for lz: float in [mbz - 0.92, mbz + 0.92]:
				_st_box(st, Vector3(lx, 5.24, lz), Vector3(0.06, 0.38, 0.06), c_stainless)
		_st_box(st, Vector3(-3.26, 5.58, mbz), Vector3(1.06, 0.18, 1.94), c_cot_white)
		_st_box(st, Vector3(-3.26, 5.71, mbz - 0.68), Vector3(0.72, 0.10, 0.36), c_cot_white) # Pillow
		_st_box(st, Vector3(-3.26, 5.66, mbz + 0.22), Vector3(1.08, 0.11, 1.18), Color(0.24, 0.56, 0.72)) # Medical sheet
		# Side fold-up steel safety rails
		_st_box(st, Vector3(-2.70, 5.84, mbz), Vector3(0.04, 0.05, 1.32), c_stainless)
		_st_box(st, Vector3(-2.70, 5.66, mbz - 0.52), Vector3(0.04, 0.34, 0.04), c_stainless)
		_st_box(st, Vector3(-2.70, 5.66, mbz + 0.52), Vector3(0.04, 0.34, 0.04), c_stainless)
	# IV Stand with Hanging Saline Bag beside Bed 1 (-2.42, 5.05, 3.85)
	_st_cyl(st, Vector3(-2.42, 5.10, 3.85), 0.22, 0.14, 0.08, c_stainless, 8)
	_st_cyl(st, Vector3(-2.42, 6.02, 3.85), 0.025, 0.025, 1.86, c_stainless, 6)
	_st_box(st, Vector3(-2.42, 6.92, 3.85), Vector3(0.32, 0.03, 0.03), c_stainless)
	_st_box(st, Vector3(-2.52, 6.72, 3.85), Vector3(0.11, 0.24, 0.06), Color(0.84, 0.94, 0.98)) # Saline IV bag
	# Medical Cabinet & Vital Signs ECG Monitor Desk (-3.45, 5.05, 11.10)
	_st_box(st, Vector3(-3.45, 5.52, 11.10), Vector3(0.88, 0.94, 2.04), c_cot_white)
	_st_box(st, Vector3(-3.45, 6.00, 11.10), Vector3(0.92, 0.05, 2.08), c_stainless)
	_st_box(st, Vector3(-3.68, 6.82, 11.10), Vector3(0.42, 0.92, 1.96), c_cot_white) # Upper glass-front medicine cabinet
	_st_box(st, Vector3(-3.36, 6.22, 10.65), Vector3(0.28, 0.34, 0.42), c_console)   # Vital signs monitor housing
	# SAR Folding Stretcher Rack along aft medical wall (-2.65, 5.05, 15.85)
	_st_box(st, Vector3(-2.65, 5.60, 15.85), Vector3(2.10, 1.10, 0.62), c_stainless)
	_st_box(st, Vector3(-2.65, 5.55, 15.85), Vector3(1.96, 0.08, 0.54), c_orange) # Orange basket SAR stretcher 1
	_st_box(st, Vector3(-2.65, 6.05, 15.85), Vector3(1.96, 0.08, 0.54), c_orange) # Orange basket SAR stretcher 2
	# Crisp 3D Military Medical Red Cross Sign (inside forward wall Z=1.30 & corridor entrance X=-0.97)
	_st_box(st, Vector3(-2.55, 6.75, 1.30), Vector3(0.76, 0.76, 0.04), c_cot_white)
	_st_box(st, Vector3(-2.55, 6.75, 1.33), Vector3(0.18, 0.52, 0.03), c_red)
	_st_box(st, Vector3(-2.55, 6.75, 1.33), Vector3(0.52, 0.18, 0.03), c_red)
	_st_box(st, Vector3(-0.97, 6.75, 4.30), Vector3(0.04, 0.44, 0.44), c_cot_white)
	_st_box(st, Vector3(-0.94, 6.75, 4.30), Vector3(0.03, 0.30, 0.10), c_red)
	_st_box(st, Vector3(-0.94, 6.75, 4.30), Vector3(0.03, 0.10, 0.30), c_red)

	# --------------------------------------------------------------------------
	# ROOM 3: OFFICERS/CREW QUARTERS + GALLEY/MESS (Stbd Y = 5.05, X in [+1.05..+4.00], Z in [+1.20..+16.40])
	# --------------------------------------------------------------------------
	# 2 Double-Tier Naval Steel Bunk Beds with Pillows, Mattresses, Blankets & Ladders (Z = 2.95 & Z = 7.35)
	for bz: float in [2.95, 7.35]:
		for bx_p: float in [2.78, 3.86]:
			for bz_p: float in [bz - 0.94, bz + 0.94]:
				_st_box(st, Vector3(bx_p, 6.03, bz_p), Vector3(0.06, 1.96, 0.06), c_locker)
		for by_lvl: float in [5.49, 6.53]:
			_st_box(st, Vector3(3.32, by_lvl, bz), Vector3(1.04, 0.10, 1.88), c_locker)
			_st_box(st, Vector3(3.32, by_lvl + 0.12, bz), Vector3(0.96, 0.15, 1.80), c_cot_white)
			_st_box(st, Vector3(3.32, by_lvl + 0.22, bz - 0.66), Vector3(0.66, 0.10, 0.34), c_cot_white)
			_st_box(st, Vector3(3.32, by_lvl + 0.16, bz + 0.18), Vector3(0.98, 0.12, 1.24), c_blanket)
		_st_box(st, Vector3(2.78, 6.82, bz + 0.10), Vector3(0.04, 0.22, 1.24), c_rail)
		_st_strut(st, Vector3(2.74, 5.05, bz - 0.72), Vector3(2.74, 6.75, bz - 0.72), 0.022, c_rail)
		_st_strut(st, Vector3(2.74, 5.05, bz - 0.36), Vector3(2.74, 6.75, bz - 0.36), 0.022, c_rail)
	# Personal Steel Crew Lockers along forward quarters wall (Z = 1.54)
	for li: int in range(4):
		var lx: float = 1.65 + float(li) * 0.56
		_st_box(st, Vector3(lx, 6.02, 1.54), Vector3(0.52, 1.94, 0.54), c_locker)
		_st_box(st, Vector3(lx + 0.16, 6.02, 1.82), Vector3(0.03, 0.18, 0.03), c_trim_dk)
	# Mess Dining Table & Twin Benches (Z = 10.60, X = +2.60)
	_st_box(st, Vector3(2.60, 5.82, 10.60), Vector3(1.16, 0.07, 1.66), c_wood)
	_st_box(st, Vector3(2.60, 5.42, 10.05), Vector3(0.14, 0.74, 0.14), c_trim_dk)
	_st_box(st, Vector3(2.60, 5.42, 11.15), Vector3(0.14, 0.74, 0.14), c_trim_dk)
	for bsx: float in [1.86, 3.34]:
		_st_box(st, Vector3(bsx, 5.50, 10.60), Vector3(0.34, 0.06, 1.56), c_wood)
		_st_box(st, Vector3(bsx, 5.26, 10.05), Vector3(0.08, 0.44, 0.08), c_trim_dk)
		_st_box(st, Vector3(bsx, 5.26, 11.15), Vector3(0.08, 0.44, 0.08), c_trim_dk)
	# Stainless-Steel Galley Counter, Stove, Sink, Overhead Hood & Refrigerator (Z = 13.40 .. 16.25)
	_st_box(st, Vector3(3.52, 5.52, 14.80), Vector3(0.84, 0.94, 2.86), c_stainless)
	_st_box(st, Vector3(2.45, 5.52, 15.86), Vector3(2.16, 0.94, 0.84), c_stainless)
	# Marine 4-burner induction stove + stainless range hood
	_st_box(st, Vector3(3.48, 6.01, 14.30), Vector3(0.62, 0.04, 0.76), c_trim_dk)
	for br_z: float in [14.12, 14.48]:
		for br_x: float in [3.34, 3.62]:
			_st_cyl(st, Vector3(br_x, 6.035, br_z), 0.10, 0.10, 0.015, c_red, 8)
	_st_box(st, Vector3(3.52, 7.18, 14.30), Vector3(0.76, 0.36, 1.04), c_stainless) # Range hood
	# Recessed sink & faucet
	_st_box(st, Vector3(2.55, 5.99, 15.82), Vector3(0.68, 0.04, 0.52), c_console)
	_st_cyl(st, Vector3(2.55, 6.18, 16.10), 0.022, 0.022, 0.34, c_silver, 6)
	_st_box(st, Vector3(2.55, 6.32, 15.98), Vector3(0.04, 0.04, 0.22), c_silver)
	# Galley Stainless Refrigerator at (1.60, 5.05, 15.80)
	_st_box(st, Vector3(1.62, 6.02, 15.82), Vector3(0.74, 1.94, 0.76), c_stainless)
	_st_box(st, Vector3(1.94, 6.18, 15.42), Vector3(0.04, 0.42, 0.04), c_trim_dk)

	# --------------------------------------------------------------------------
	# D. MACHINERY DECK ENCLOSURE (Y = 1.95 .. 4.90, X in [-4.45..+4.45], Z in [-10.50..+16.00])
	# --------------------------------------------------------------------------
	# Floor Slab (Logistics Bay + Steel Grating Engine Room Floor)
	_st_box(st, Vector3(0.0, MACHINERY_DECK_Y - 0.10, -3.65), Vector3(9.06, 0.20, 13.70), c_floor_eng) # Logistics
	_st_box(st, Vector3(0.0, MACHINERY_DECK_Y - 0.10,  9.60), Vector3(9.06, 0.20, 12.80), c_grating)   # Engine Room grating
	# Yellow safety aisle stripes down center of Engine Room
	for sx: float in [-1.05, 1.05]:
		_st_box(st, Vector3(sx, MACHINERY_DECK_Y + 0.01, 9.60), Vector3(0.09, 0.016, 12.20), c_yellow)
	# Machinery Deck Ceiling (Y = 4.90, leaving Flight C stairwell opening X in [-3.82..-2.28], Z in [-5.65..-2.15] OPEN!)
	_st_box(st, Vector3( 0.00, 4.92, -8.075), Vector3(9.06, 0.12, 4.85), c_ceiling)
	_st_box(st, Vector3(-4.16, 4.92, -3.900), Vector3(0.68, 0.12, 3.50), c_ceiling)
	_st_box(st, Vector3( 1.12, 4.92, -3.900), Vector3(6.80, 0.12, 3.50), c_ceiling)
	_st_box(st, Vector3( 0.00, 4.92,  6.925), Vector3(9.06, 0.12, 18.15), c_ceiling)

	# Machinery Deck Outer Bulkheads (X = +-4.48, Z = -10.52 fwd, Z = +16.02 aft)
	_st_box(st, Vector3(-4.48, 3.42,  2.75), Vector3(0.16, 3.04, 26.60), c_wall_low)
	_st_box(st, Vector3( 4.48, 3.42,  2.75), Vector3(0.16, 3.04, 26.60), c_wall_low)
	_st_box(st, Vector3( 0.00, 3.42, -10.52), Vector3(9.08, 3.04, 0.16), c_wall_low)
	_st_box(st, Vector3( 0.00, 3.42,  16.02), Vector3(9.08, 3.04, 0.16), c_wall_low)

	# Watertight Transverse Bulkhead between Logistics Bay & Main Engine Room (Z = +3.20, doorway X in [-0.95..+0.95])
	_st_box(st, Vector3(-2.74, 3.42, 3.20), Vector3(3.56, 3.04, 0.18), c_wall_low)
	_st_box(st, Vector3( 2.74, 3.42, 3.20), Vector3(3.56, 3.04, 0.18), c_wall_low)
	_st_box(st, Vector3( 0.00, 4.58, 3.20), Vector3(2.06, 0.72, 0.20), c_wall_low)
	_st_box(st, Vector3(-0.98, 3.10, 3.20), Vector3(0.08, 2.30, 0.24), c_yellow)
	_st_box(st, Vector3( 0.98, 3.10, 3.20), Vector3(0.08, 2.30, 0.24), c_yellow)

	# --------------------------------------------------------------------------
	# COMPARTMENT 4: LOGISTICS & SAR EQUIPMENT BAY (Y = 1.95, Z in [-10.50..+3.20])
	# --------------------------------------------------------------------------
	# Orange SOLAS Lifejacket Racks along Starboard Wall (X = +3.90, Z = -8.60 .. -3.40)
	_st_box(st, Vector3(3.92, 3.10, -6.00), Vector3(0.92, 2.26, 5.20), c_locker)
	for lj_z: float in [-8.1, -7.2, -6.3, -5.4, -4.5, -3.7]:
		for lj_y: float in [2.42, 3.04, 3.66]:
			_st_box(st, Vector3(3.72, lj_y, lj_z), Vector3(0.46, 0.34, 0.62), c_orange)
			_st_box(st, Vector3(3.48, lj_y, lj_z), Vector3(0.04, 0.08, 0.52), c_cot_white) # Reflective tape
	# Rescue Diving Gear & Twin Yellow Scuba Tanks Rack (X = +3.90, Z = -1.40 .. +2.20)
	_st_box(st, Vector3(3.92, 3.02, 0.40), Vector3(0.90, 2.10, 3.50), c_console)
	for dt_z: float in [-0.95, -0.35, 0.25, 0.85, 1.45]:
		_st_cyl(st, Vector3(3.66, 2.58, dt_z), 0.13, 0.13, 0.86, c_yellow, 8)
		_st_cyl(st, Vector3(3.66, 3.06, dt_z), 0.05, 0.05, 0.14, c_silver, 6)
		_st_box(st, Vector3(3.74, 3.68, dt_z), Vector3(0.32, 0.68, 0.42), c_dive_blk) # Hanging wetsuits
	# Red Fire Hose Reels on Forward Bulkhead (Z = -10.22, X = -2.10 & +2.10)
	for fh_x: float in [-2.10, 2.10]:
		_st_box(st, Vector3(fh_x, 3.18, -10.30), Vector3(0.86, 0.92, 0.30), c_red)
		_st_cyl(st, Vector3(fh_x, 3.18, -10.14), 0.28, 0.28, 0.16, c_trim_dk, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(fh_x, 3.18, -10.10), 0.12, 0.12, 0.18, c_brass, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Heavy Naval Supply Shelving & Waterproof Crates along Port-Forward Wall (X = -3.90, Z = -9.80..-6.20)
	_st_box(st, Vector3(-3.90, 3.10, -8.00), Vector3(0.96, 2.26, 3.60), c_locker)
	for cr_z: float in [-9.2, -8.0, -6.8]:
		_st_box(st, Vector3(-3.82, 2.38, cr_z), Vector3(0.76, 0.52, 0.96), c_crate_tan)
		_st_box(st, Vector3(-3.82, 3.12, cr_z), Vector3(0.76, 0.52, 0.96), Color(0.24, 0.34, 0.22))
		_st_box(st, Vector3(-3.82, 3.82, cr_z), Vector3(0.76, 0.42, 0.96), c_crate_tan)

	# --------------------------------------------------------------------------
	# COMPARTMENT 5: MAIN ENGINE ROOM (Twin MTU Marine Diesels + Switchboard + Windowed ECR)
	# --------------------------------------------------------------------------
	# Twin MTU Marine Diesel Blocks (Port X = -2.55, Starboard X = +2.55, Z = 10.20)
	for sx: float in [-1.0, 1.0]:
		var ex: float = sx * 2.55
		# Bedplate & crankcase sump
		_st_box(st, Vector3(ex, MACHINERY_DECK_Y + 0.24, 10.20), Vector3(1.88, 0.48, 6.40), c_mtu_dk)
		# Main green-steel V-16 cylinder block
		_st_box(st, Vector3(ex, MACHINERY_DECK_Y + 1.02, 10.20), Vector3(1.56, 1.12, 5.80), c_mtu_green)
		# Angled V-bank cylinder head covers & silver tubular exhaust manifolds
		for vx: float in [-0.52, 0.52]:
			_st_box(st, Vector3(ex + vx, MACHINERY_DECK_Y + 1.66, 10.20), Vector3(0.46, 0.34, 5.40), c_mtu_green, Vector3(0.0, 0.0, -vx * 0.45))
			_st_cyl(st, Vector3(ex + vx * 1.15, MACHINERY_DECK_Y + 1.92, 10.20), 0.14, 0.14, 5.10, c_silver, 8, Vector3(PI * 0.5, 0.0, 0.0))
		# Twin Turbocharger Volutes & Intercoolers at forward end (Z = 7.45)
		for tx: float in [-0.42, 0.42]:
			_st_cyl(st, Vector3(ex + tx, MACHINERY_DECK_Y + 1.88, 7.45), 0.26, 0.26, 0.52, c_silver, 10, Vector3(PI * 0.5, 0.0, 0.0))
		# Vertical exhaust uptake stacks rising cleanly through ceiling toward Twin Funnels
		_st_cyl(st, Vector3(ex, MACHINERY_DECK_Y + 2.42, 8.20), 0.22, 0.22, 1.10, c_silver, 8)
		# Coolant/Fuel color-coded pipes & inboard brass pressure gauge cluster
		_st_cyl(st, Vector3(ex - sx * 0.86, MACHINERY_DECK_Y + 1.38, 10.20), 0.06, 0.06, 5.60, c_yellow, 6, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(ex - sx * 0.86, MACHINERY_DECK_Y + 1.12, 10.20), 0.055, 0.055, 5.60, c_red, 6, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st, Vector3(ex - sx * 0.84, MACHINERY_DECK_Y + 1.56, 8.40), Vector3(0.08, 0.42, 0.86), c_console)
		for gz: float in [8.14, 8.40, 8.66]:
			_st_cyl(st, Vector3(ex - sx * 0.89, MACHINERY_DECK_Y + 1.56, gz), 0.09, 0.09, 0.04, c_brass, 8, Vector3(0.0, 0.0, PI * 0.5))
		# Aft reduction gearbox & steel propeller drive shaft running to stern bulkhead (Z = 13.4 .. 16.0)
		_st_box(st, Vector3(ex, MACHINERY_DECK_Y + 0.68, 13.85), Vector3(1.24, 1.12, 1.10), c_mtu_dk)
		_st_cyl(st, Vector3(ex, MACHINERY_DECK_Y + 0.56, 15.15), 0.16, 0.16, 1.85, c_silver, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# Main Electrical Switchboard along Port-Forward Engine Room Wall (X = -3.95, Z = 4.95)
	_st_box(st, Vector3(-3.98, 3.04, 4.95), Vector3(0.76, 2.18, 2.66), c_console)
	_st_box(st, Vector3(-3.58, 3.92, 4.95), Vector3(0.06, 0.14, 2.58), c_yellow)

	# Windowed Engine Control Booth (ECR) at Starboard-Forward corner (X in [+1.50..+4.40], Z in [+3.30..+6.40])
	# West wall (X = +1.50) leaving doorway Z in [4.25..5.45] OPEN!
	_st_box(st, Vector3(1.50, 3.42, 3.76), Vector3(0.14, 2.94, 0.96), c_wall)
	_st_box(st, Vector3(1.50, 4.56, 4.85), Vector3(0.16, 0.68, 1.24), c_wall)
	_st_box(st, Vector3(1.50, 3.42, 5.94), Vector3(0.14, 2.94, 0.96), c_wall)
	# South viewing wall (Z = +6.38) with wide waist + header framing observation glass (Y = 3.00..4.30)
	_st_box(st, Vector3(2.95, MACHINERY_DECK_Y + 0.52, 6.38), Vector3(2.96, 1.04, 0.14), c_wall)
	_st_box(st, Vector3(2.95, MACHINERY_DECK_Y + 2.64, 6.38), Vector3(2.96, 0.60, 0.14), c_wall)
	_st_box(st, Vector3(1.62, MACHINERY_DECK_Y + 1.70, 6.38), Vector3(0.18, 1.34, 0.16), c_trim_dk)
	_st_box(st, Vector3(4.28, MACHINERY_DECK_Y + 1.70, 6.38), Vector3(0.18, 1.34, 0.16), c_trim_dk)
	# ECR Propulsion Control Console Desk facing glass window & Twin MTU Diesels (Z = +5.94)
	_st_box(st, Vector3(2.95, MACHINERY_DECK_Y + 0.48, 5.94), Vector3(2.36, 0.94, 0.66), c_console)
	_st_box(st, Vector3(2.95, MACHINERY_DECK_Y + 0.98, 6.02), Vector3(2.26, 0.12, 0.48), c_console_hi, Vector3(-0.22, 0.0, 0.0))

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_interior_mat())
	_cached_lower_interior_mesh = mesh
	return mesh


static func _get_or_build_lower_emissive_mesh() -> ArrayMesh:
	if _cached_lower_emissive_mesh != null:
		return _cached_lower_emissive_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_led_cool := Color(0.95, 0.98, 1.00)
	var c_led_warm := Color(1.00, 0.93, 0.80)
	var c_cyan     := Color(0.20, 0.88, 0.98)
	var c_green    := Color(0.18, 0.94, 0.44)
	var c_amber    := Color(0.98, 0.76, 0.18)
	var c_red      := Color(0.96, 0.24, 0.20)

	# 1. Emissive Ceiling LED Strips (Main Deck Y=8.12 & Mid-Landing Y=11.27 & Machinery Deck Y=4.84)
	for lz_cic: float in [-9.6, -6.8, -0.4]:
		_st_box(st, Vector3(-1.80, 8.12, lz_cic), Vector3(1.80, 0.03, 0.14), c_led_cool)
		_st_box(st, Vector3( 1.80, 8.12, lz_cic), Vector3(1.80, 0.03, 0.14), c_led_cool)
	_st_box(st, Vector3(1.60, 11.27, -2.66), Vector3(1.80, 0.03, 0.14), c_led_cool) # Mid-landing
	for lz_corr: float in [3.2, 7.6, 12.0, 15.2]:
		_st_box(st, Vector3( 0.00, 8.12, lz_corr), Vector3(0.18, 0.03, 1.50), c_led_cool) # Central corridor
		_st_box(st, Vector3(-2.55, 8.12, lz_corr), Vector3(0.18, 0.03, 1.40), c_led_cool) # SAR Medical Room
		_st_box(st, Vector3( 2.55, 8.12, lz_corr), Vector3(0.18, 0.03, 1.40), c_led_warm) # Quarters & Galley
	for lz_low: float in [-8.2, -3.5, 1.2, 5.4, 9.6, 13.8]:
		_st_box(st, Vector3(-1.40, 4.84, lz_low), Vector3(1.60, 0.03, 0.14), c_led_cool)
		_st_box(st, Vector3( 1.40, 4.84, lz_low), Vector3(1.60, 0.03, 0.14), c_led_cool)

	# 2. CIC Glowing Tactical Map Table + 2 Console Screens + Readiness Status Board
	_st_box(st, Vector3(-1.40, 5.975, -7.80), Vector3(1.74, 0.014, 1.12), Color(0.06, 0.26, 0.42))
	_st_box(st, Vector3(-1.40, 5.986, -7.80), Vector3(0.46, 0.012, 0.34), Color(0.24, 0.72, 0.42))
	_st_box(st, Vector3(-1.40, 5.986, -7.80), Vector3(1.32, 0.010, 0.03), c_cyan)
	# Console 1 Radar PPI (Port) & Console 2 AIS/Comms (Stbd)
	var c_tilt := Basis.from_euler(Vector3(0.24, 0.0, 0.0))
	_st_box_xf(st, Transform3D(c_tilt, Vector3(-2.15, 6.28, -10.89)), Vector3.ZERO, Vector3(1.72, 0.48, 0.02), Color(0.04, 0.22, 0.14))
	_st_box_xf(st, Transform3D(c_tilt, Vector3(-2.15, 6.28, -10.87)), Vector3.ZERO, Vector3(0.38, 0.38, 0.015), c_green)
	_st_box_xf(st, Transform3D(c_tilt, Vector3( 1.65, 6.28, -10.89)), Vector3.ZERO, Vector3(1.72, 0.48, 0.02), Color(0.06, 0.20, 0.36))
	_st_box_xf(st, Transform3D(c_tilt, Vector3( 1.65, 6.28, -10.87)), Vector3(0.0, 0.08, 0.0), Vector3(1.30, 0.06, 0.015), c_cyan)
	_st_box_xf(st, Transform3D(c_tilt, Vector3( 1.65, 6.28, -10.87)), Vector3(0.0, -0.06, 0.0), Vector3(1.10, 0.06, 0.015), c_amber)
	# Readiness Status Board LEDs on Port CIC wall (X = -3.84)
	_st_box(st, Vector3(-3.84, 6.62, -7.80), Vector3(0.02, 1.06, 2.04), Color(0.05, 0.12, 0.20))
	for ri: int in range(4):
		var ry_b: float = 6.28 + float(ri) * 0.24
		var rc: Color = c_green if ri < 3 else c_amber
		_st_box(st, Vector3(-3.82, ry_b, -7.80), Vector3(0.02, 0.08, 1.56), rc)

	# 3. SAR Medical Room Vital Signs ECG Monitor Screen (-3.21, 6.22, 10.65)
	_st_box(st, Vector3(-3.21, 6.22, 10.65), Vector3(0.02, 0.26, 0.34), Color(0.03, 0.14, 0.12))
	_st_box(st, Vector3(-3.19, 6.26, 10.65), Vector3(0.02, 0.03, 0.26), c_green)
	_st_box(st, Vector3(-3.19, 6.18, 10.65), Vector3(0.02, 0.03, 0.22), c_cyan)

	# 4. Engine Room Switchboard & ECR Propulsion Console Glowing Screens
	for bi: int in range(5):
		var bz_s: float = 3.95 + float(bi) * 0.50
		_st_box(st, Vector3(-3.58, 3.35, bz_s), Vector3(0.03, 0.22, 0.32), Color(0.05, 0.16, 0.24))
		_st_box(st, Vector3(-3.56, 3.62, bz_s), Vector3(0.03, 0.06, 0.08), c_green if bi != 4 else c_amber)
	# ECR Console Displays (Z = +6.00)
	for ex_d: float in [2.25, 2.95, 3.65]:
		_st_box(st, Vector3(ex_d, MACHINERY_DECK_Y + 1.08, 6.02), Vector3(0.56, 0.14, 0.04), Color(0.05, 0.20, 0.28))
		_st_box(st, Vector3(ex_d, MACHINERY_DECK_Y + 1.10, 5.99), Vector3(0.42, 0.04, 0.02), c_green if ex_d < 3.4 else c_red)

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_emissive_mat())
	_cached_lower_emissive_mesh = mesh
	return mesh


# ==============================================================================
# ARTICULATED SUBSYSTEMS: STEALTH BOW GUN, WATER CANNONS, RADAR, RHIB DAVIT
# ==============================================================================

static func _spawn_bow_gun(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = "OPV_BowGunRoot"
	root.position = pos
	parent.add_child(root)

	var yaw_piv := Node3D.new()
	yaw_piv.name = "OPV_BowGunYaw"
	root.add_child(yaw_piv)

	var cupola_mi := MeshInstance3D.new()
	cupola_mi.name = "OPV_GunCupola"
	cupola_mi.mesh = _get_or_build_gun_cupola_mesh()
	cupola_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cupola_mi.visibility_range_end = 700.0
	cupola_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	yaw_piv.add_child(cupola_mi)

	var pitch_piv := Node3D.new()
	pitch_piv.name = "OPV_BowGunPitch"
	pitch_piv.position = Vector3(0.0, 1.04, -1.18)
	yaw_piv.add_child(pitch_piv)

	var barrel_piv := Node3D.new()
	barrel_piv.name = "OPV_BowGunBarrelPivot"
	pitch_piv.add_child(barrel_piv)

	var barrel_mi := MeshInstance3D.new()
	barrel_mi.name = "OPV_GunBarrel"
	barrel_mi.mesh = _get_or_build_gun_barrel_mesh()
	barrel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	barrel_mi.visibility_range_end = 700.0
	barrel_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	barrel_piv.add_child(barrel_mi)

	var muzzle := Node3D.new()
	muzzle.name = "OPV_BowGunMuzzle"
	muzzle.position = Vector3(0.0, 0.0, -3.85)
	barrel_piv.add_child(muzzle)

	return {"root": root, "yaw": yaw_piv, "pitch": pitch_piv, "barrel": barrel_piv, "muzzle": muzzle}


static func _get_or_build_gun_cupola_mesh() -> ArrayMesh:
	if _cached_gun_cupola_mesh != null:
		return _cached_gun_cupola_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_tapered_block(st, Vector3(0.0, 0.0, 0.10), Vector2(2.65, 3.30), Vector2(1.90, 2.35), 1.68, C_SUPER_WHITE, C_PANEL_OFFW)
	_st_prism_wedge(st, Vector3(0.0, 0.15, -1.55), 2.25, 1.65, 0.72, 1.48, C_PANEL_OFFW)
	_st_box(st, Vector3(0.0, 1.04, -1.30), Vector3(0.54, 0.62, 0.42), C_STEEL_DARK)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_gun_cupola_mesh = mesh
	return mesh


static func _get_or_build_gun_barrel_mesh() -> ArrayMesh:
	if _cached_gun_barrel_mesh != null:
		return _cached_gun_barrel_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_cyl(st, Vector3(0.0, 0.0, -0.75), 0.14, 0.12, 1.50, C_STEEL_MID, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, -2.55), 0.085, 0.072, 2.30, C_STEEL_DARK, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, -3.72), 0.105, 0.095, 0.24, C_BOOT_BLACK, 8, Vector3(PI * 0.5, 0.0, 0.0))
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_gun_barrel_mesh = mesh
	return mesh


static func _spawn_water_cannon(parent: Node3D, node_name: String, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = node_name
	root.position = pos
	parent.add_child(root)

	var yaw_piv := Node3D.new()
	yaw_piv.name = "%s_Yaw" % node_name
	root.add_child(yaw_piv)

	var pitch_piv := Node3D.new()
	pitch_piv.name = "%s_Pitch" % node_name
	pitch_piv.position = Vector3(0.0, 0.58, 0.0)
	yaw_piv.add_child(pitch_piv)

	var mi := MeshInstance3D.new()
	mi.name = "%s_Mesh" % node_name
	mi.mesh = _get_or_build_wc_nozzle_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 520.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	pitch_piv.add_child(mi)

	var nozzle := Node3D.new()
	nozzle.name = "%s_Nozzle" % node_name
	nozzle.position = Vector3(0.0, 0.14, -1.25)
	pitch_piv.add_child(nozzle)

	return {"root": root, "yaw": yaw_piv, "pitch": pitch_piv, "nozzle": nozzle}


static func _get_or_build_wc_nozzle_mesh() -> ArrayMesh:
	if _cached_wc_nozzle_mesh != null:
		return _cached_wc_nozzle_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_cyl(st, Vector3(0.0, -0.26, 0.0), 0.18, 0.16, 0.54, C_FIRE_RED, 8)
	_st_box(st, Vector3(0.0, 0.08, -0.10), Vector3(0.32, 0.30, 0.46), C_FIRE_RED)
	_st_cyl(st, Vector3(0.0, 0.14, -0.72), 0.11, 0.075, 1.05, C_STEEL_MID, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.14, -1.22), 0.10, 0.085, 0.14, C_SAFETY_YELLOW, 8, Vector3(PI * 0.5, 0.0, 0.0))
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_wc_nozzle_mesh = mesh
	return mesh


static func _get_or_build_radar_mesh() -> ArrayMesh:
	if _cached_radar_mesh != null:
		return _cached_radar_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st, Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.36, 0.42), C_STEEL_DARK)
	_st_box(st, Vector3(0.0, 0.18, 0.0), Vector3(3.15, 0.24, 0.22), C_HULL_WHITE)
	_st_box(st, Vector3(0.0, 0.18, -0.12), Vector3(2.95, 0.16, 0.04), C_CSB_ORANGE)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_radar_mesh = mesh
	return mesh


static func _spawn_rhib_davit(parent: Node3D) -> Dictionary:
	var pivot := Node3D.new()
	pivot.name = "OPV_DavitPivot"
	pivot.position = Vector3(5.10, 7.35, 8.20)
	parent.add_child(pivot)

	var arms_mi := MeshInstance3D.new()
	arms_mi.name = "OPV_DavitArms"
	arms_mi.mesh = _get_or_build_davit_arms_mesh()
	arms_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arms_mi.visibility_range_end = 420.0
	arms_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	pivot.add_child(arms_mi)

	var cables_mi := MeshInstance3D.new()
	cables_mi.name = "OPV_DavitCables"
	cables_mi.mesh = _get_or_build_davit_cables_mesh()
	cables_mi.position = Vector3(6.25, 11.75, 8.20)
	cables_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cables_mi.visibility_range_end = 280.0
	cables_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	cables_mi.visible = false
	parent.add_child(cables_mi)

	return {"pivot": pivot, "cables": cables_mi}


static func _get_or_build_davit_arms_mesh() -> ArrayMesh:
	if _cached_davit_arms_mesh != null:
		return _cached_davit_arms_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for dz: float in [-2.40, 2.40]:
		_st_cyl(st, Vector3(0.0, 0.0, dz), 0.18, 0.18, 0.36, C_STEEL_DARK, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_strut(st, Vector3(0.0, 0.0, dz), Vector3(0.35, 3.05, dz), 0.14, C_SAFETY_YELLOW)
		_st_strut(st, Vector3(0.35, 3.05, dz), Vector3(1.15, 4.40, dz), 0.13, C_SAFETY_YELLOW)
		_st_cyl(st, Vector3(1.15, 4.40, dz), 0.18, 0.18, 0.24, C_STEEL_DARK, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_box(st, Vector3(0.35, 3.05, 0.0), Vector3(0.18, 0.18, 4.95), C_STEEL_DARK)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_davit_arms_mesh = mesh
	return mesh


static func _get_or_build_davit_cables_mesh() -> ArrayMesh:
	if _cached_davit_cables_mesh != null:
		return _cached_davit_cables_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for dz: float in [-2.40, 2.40]:
		_st_cyl(st, Vector3(0.0, -4.60, dz), 0.036, 0.036, 9.20, C_STEEL_DARK, 6)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_davit_cables_mesh = mesh
	return mesh


# ==============================================================================
# UNDERWATER TWIN PROPELLERS & RUDDERS (HIDDEN WHEN MOORED / FAR -> 0 DC)
# ==============================================================================

static func _spawn_underwater_drive(parent: Node3D) -> Dictionary:
	var uw := Node3D.new()
	uw.name = "UnderwaterDriveGroup"
	uw.visible = false
	parent.add_child(uw)

	var props: Array[Node3D] = []
	var ruds: Array[Node3D] = []

	for sx: float in [-2.15, 2.15]:
		var p_piv := Node3D.new()
		p_piv.position = Vector3(sx, -2.55, 36.8)
		uw.add_child(p_piv)
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = _get_or_build_propeller_mesh()
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p_mi.visibility_range_end = 90.0
		p_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		p_piv.add_child(p_mi)
		props.append(p_piv)

		var r_piv := Node3D.new()
		r_piv.position = Vector3(sx, -2.30, 39.4)
		uw.add_child(r_piv)
		var r_mi := MeshInstance3D.new()
		r_mi.mesh = _get_or_build_rudder_mesh()
		r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r_mi.visibility_range_end = 90.0
		r_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		r_piv.add_child(r_mi)
		ruds.append(r_piv)

	return {"group": uw, "propellers": props, "rudders": ruds}


static func _get_or_build_propeller_mesh() -> ArrayMesh:
	if _cached_propeller_mesh != null:
		return _cached_propeller_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_cyl(st, Vector3.ZERO, 0.24, 0.16, 0.65, C_BRONZE, 8, Vector3(PI * 0.5, 0.0, 0.0))
	for bi: int in range(5):
		var a: float = (float(bi) / 5.0) * TAU
		var xf := Transform3D(Basis.from_euler(Vector3(0.0, 0.42, a)), Vector3.ZERO)
		_st_box_xf(st, xf, Vector3(0.0, 0.62, 0.0), Vector3(0.32, 0.88, 0.08), C_BRONZE)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_propeller_mesh = mesh
	return mesh


static func _get_or_build_rudder_mesh() -> ArrayMesh:
	if _cached_rudder_mesh != null:
		return _cached_rudder_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st, Vector3(0.0, 0.0, 0.35), Vector3(0.20, 1.95, 1.35), C_ANTIFOUL_RED)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_rudder_mesh = mesh
	return mesh


# ==============================================================================
# 5 REAL ISLANDNPC SHIPBOARD STATION ANCHORS (0 DUMMY CREW!)
# ==============================================================================

static func _create_crew_station_anchors(deck_parent: Node3D, lower_parent: Node3D) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for sp: Dictionary in SHIPBOARD_CREW_STATIONS:
		var npc_id: String = str(sp["npc_id"])
		var in_lower: bool = bool(sp.get("in_lower_interior", false))
		var anchor := Node3D.new()
		anchor.name = "OPVStation_%s" % npc_id
		anchor.position = sp["pos"] as Vector3
		anchor.rotation.y = float(sp["yaw"])
		anchor.visible = false
		if in_lower:
			lower_parent.add_child(anchor)
		else:
			deck_parent.add_child(anchor)
		out.append({
			"npc_id": npc_id,
			"spec": sp,
			"node": anchor,
			"in_lower_interior": in_lower,
			"rig": {} as Dictionary,
			"rig_body_type": "",
			"synced_rank_code": "",
			"active_prop": "none",
			"using_alt": false,
		})
	return out


# ==============================================================================
# SEALED LAYER-1 WALKABLE COLLIDERS (WATERTIGHT HULL, DECKS, BRIDGE, 3-DECK INT)
# ==============================================================================

static func _build_walkable_colliders(parent: Node3D) -> void:
	var sb := AnimatableBody3D.new()
	sb.name = "OPV1800DeckColliders"
	sb.sync_to_physics = false
	sb.collision_layer = 1
	sb.collision_mask = 0
	parent.add_child(sb)

	# 1. Watertight Lower Hull + Bow Foredeck Slabs (Y = -3.60 .. deck_y) matching exact hull beam every 2.0m (0 edge holes!)
	var z_bow: float = -41.0
	while z_bow < -10.6:
		var z_next: float = minf(z_bow + 2.0, -10.6)
		var st_a := _sample_hull_station(z_bow)
		var st_b := _sample_hull_station(z_next)
		var st_m := _sample_hull_station((z_bow + z_next) * 0.5)
		var slab_w: float = maxf(float(st_a["hb_deck"]), float(st_b["hb_deck"])) * 2.02
		var top_y: float = float(st_m["deck_y"])
		var dy_a: float = float(st_a["deck_y"])
		var dy_b: float = float(st_b["deck_y"])
		var slab_h: float = top_y + 3.60
		var slab_len: float = (z_next - z_bow) + 0.14
		var slope_x: float = atan2(dy_a - dy_b, maxf(z_next - z_bow, 0.01))
		_add_col_box(sb, Vector3(0.0, top_y - slab_h * 0.5, (z_bow + z_next) * 0.5), Vector3(slab_w, slab_h, slab_len), Vector3(slope_x, 0.0, 0.0))
		z_bow = z_next
	#    Midships HOLLOW hull around Machinery Deck (Z in [-10.60 .. +16.10], interior X in [-4.45..+4.45], Y in [1.95..4.90])
	_add_col_box(sb, Vector3( 0.00, -0.825,  2.75), Vector3(13.60, 5.55, 26.70)) # Keel & Machinery Deck floor top = 1.95m
	_add_col_box(sb, Vector3(-5.68,  0.525,  2.75), Vector3( 2.34, 8.25, 26.70)) # Port watertight outer hull wall
	_add_col_box(sb, Vector3( 5.68,  0.525,  2.75), Vector3( 2.34, 8.25, 26.70)) # Stbd watertight outer hull wall
	#    Stern solid hull below Open Aft Helideck (Z in [+16.10 .. +41.30], exact hull beam every 4.2m, top exact at Y = 4.65m!)
	var z_aft: float = 16.10
	while z_aft < 41.30:
		var z_an: float = minf(z_aft + 4.2, 41.30)
		var sa_a := _sample_hull_station(z_aft)
		var sa_b := _sample_hull_station(z_an)
		var sw: float = maxf(float(sa_a["hb_deck"]), float(sa_b["hb_deck"])) * 2.02
		_add_col_box(sb, Vector3(0.0, 0.525, (z_aft + z_an) * 0.5), Vector3(sw, 8.25, (z_an - z_aft) + 0.14))
		z_aft = z_an

	# 2. Bow Bulwarks + Bow Gun + Anchor Winches (Foredeck surface covered continuously by Step 1 hull-beam slabs!)
	for sx: float in [-1.0, 1.0]:
		_add_col_box(sb, Vector3(sx * 1.40, 5.80, -37.80), Vector3(0.24, 1.12, 7.20), Vector3(0.0, sx * 0.34, 0.0))
		_add_col_box(sb, Vector3(sx * 3.85, 5.60, -29.50), Vector3(0.24, 1.12, 10.60), Vector3(0.0, sx * 0.25, 0.0))
		_add_col_box(sb, Vector3(sx * 5.95, 5.38, -20.80), Vector3(0.24, 1.12, 7.20), Vector3(0.0, sx * 0.14, 0.0))
		# Anchor windlasses
		_add_col_box(sb, Vector3(sx * 1.45, 5.55, -33.60), Vector3(0.76, 0.90, 1.85))
	#    Bow gun barbette + cupola mount
	_add_col_box(sb, Vector3(0.0, 5.95, -26.20), Vector3(3.40, 2.20, 3.80))

	# 3. Main Deck Interior Floor (Y = 5.05, split around Flight C stairwell X in [-3.80..-2.28], Z in [-5.58..-2.15])
	_add_col_box(sb, Vector3( 0.00, 4.95, -8.540), Vector3(8.10, 0.20, 5.92))
	_add_col_box(sb, Vector3(-3.92, 4.95, -3.865), Vector3(0.28, 0.20, 3.43)) # Port flanking strip outside Flight C
	_add_col_box(sb, Vector3( 0.90, 4.95, -3.865), Vector3(6.30, 0.20, 3.43))
	_add_col_box(sb, Vector3( 0.00, 4.95,  7.125), Vector3(8.10, 0.20, 18.55))
	#    Port/Stbd Main Deck side doorway ramps & Aft Helideck threshold ramp
	for sx: float in [-1.0, 1.0]:
		_add_col_box(sb, Vector3(sx * 4.65, 4.82, -1.15), Vector3(1.36, 0.18, 1.44), Vector3(0.0, 0.0, -sx * 0.28))
	_add_col_box(sb, Vector3(0.0, 4.78, 17.20), Vector3(1.90, 0.18, 1.66), Vector3(0.245, 0.0, 0.0))

	# 4. Superstructure Tier 1 & Hangar Outer Walls (HOLLOW around Main Deck interior; doors & Upper Deck catwalk cleanly open!)
	_add_col_box(sb, Vector3(0.0, 6.725, -14.90), Vector3(10.00, 4.15, 6.60)) # Forward Tier 1 nose (Z=-18.2..-11.6, top=8.80)
	_add_col_box(sb, Vector3(0.0, 6.725, -19.30), Vector3( 9.50, 4.15, 2.20)) # Forward stealth breakwater wedge (Z=-20.4..-18.2)
	for sx: float in [-1.0, 1.0]:
		# Outer walls between X=+-4.02 and +-5.22 (leaving side doorways Z in [-1.85..-0.45] open!)
		_add_col_box(sb, Vector3(sx * 4.62, 6.725, -6.70), Vector3(1.18, 4.15,  9.70)) # Fwd of door (top=8.80)
		_add_col_box(sb, Vector3(sx * 4.62, 7.975, -1.15), Vector3(1.18, 1.65,  1.44)) # Door header (top=8.80)
		_add_col_box(sb, Vector3(sx * 4.62, 6.725,  1.375), Vector3(1.18, 4.15, 3.65)) # Tier 1 aft (Z=-0.45..+3.20, flush top=8.80!)
		_add_col_box(sb, Vector3(sx * 4.62, 7.050, 10.35), Vector3(1.18, 4.80, 14.30)) # Hangar wall (Z=+3.20..+17.50, top=9.45)
	#    Hangar Aft Bulkhead flanking center Helideck doorway (X in [-0.95..+0.95] open!)
	_add_col_box(sb, Vector3(-3.08, 7.05, 17.00), Vector3(4.24, 4.80, 1.16))
	_add_col_box(sb, Vector3( 3.08, 7.05, 17.00), Vector3(4.24, 4.80, 1.16))
	_add_col_box(sb, Vector3( 0.00, 8.40, 17.00), Vector3(2.04, 2.10, 1.16))
	#    Hangar Roof + Twin Funnels + RHIB Davit Crane Pedestals/Cradle + Upper Deck Liferafts
	_add_col_box(sb, Vector3(0.0, 9.35, 10.35), Vector3(9.40, 0.32, 14.30))
	for sx: float in [-1.0, 1.0]:
		_add_col_box(sb, Vector3(sx * 2.55, 10.85, 5.60), Vector3(1.50, 2.80, 3.40))  # Twin Funnels
		_add_col_box(sb, Vector3(sx * 4.92, UPPER_DECK_Y + 0.48, -0.45), Vector3(0.75, 0.90, 3.70)) # Liferafts (Z=-2.30..+1.40, clears catwalk turn!)
	_add_col_box(sb, Vector3(5.05, 6.00, 8.20), Vector3(0.90, 2.80, 5.40)) # RHIB crane pedestals & cradle
	_add_col_box(sb, Vector3(4.85, 5.30, 4.25), Vector3(0.55, 1.35, 0.65)) # RHIB control console

	# 5. Upper Deck Platform (Y = 8.80, split around Tier 2 interior stairwell) + Port Stair 1 Catwalk + Tier 2 Outer Walls
	_add_col_box(sb, Vector3( 0.00, UPPER_DECK_Y - 0.16, -14.90), Vector3(9.40, 0.32, 4.80))
	_add_col_box(sb, Vector3( 0.00, UPPER_DECK_Y - 0.16,   0.15), Vector3(9.40, 0.32, 4.40))
	_add_col_box(sb, Vector3(-3.95, UPPER_DECK_Y - 0.16,  -7.30), Vector3(1.60, 0.32, 10.60))
	_add_col_box(sb, Vector3( 3.95, UPPER_DECK_Y - 0.16,  -7.30), Vector3(1.60, 0.32, 10.60))
	_add_col_box(sb, Vector3(-5.45, UPPER_DECK_Y - 0.12,   3.60), Vector3(1.25, 0.24, 4.30))
	_add_col_box(sb, Vector3(-5.25, UPPER_DECK_Y - 0.12,   1.95), Vector3(1.68, 0.24, 1.15))
	#    Tier 2 outer walls (hollow for interior stairwell X in [0.15..3.05], Z in [-6.45..-2.10])
	_add_col_box(sb, Vector3(-1.55, 10.10, -9.55), Vector3(3.30, 2.58, 6.10))
	_add_col_box(sb, Vector3( 1.55, 10.10, -9.55), Vector3(3.30, 2.58, 6.10))
	_add_col_box(sb, Vector3(-1.55, 10.10, -4.30), Vector3(3.30, 2.58, 4.50))
	_add_col_box(sb, Vector3( 3.12, 10.10, -4.30), Vector3(0.18, 2.58, 4.50))
	_add_col_box(sb, Vector3( 1.60, 10.10, -2.06), Vector3(3.10, 2.58, 0.18))

	# 6. 360 Panoramic Bridge Floor (split around Flight A cutout) + Bridge Roof + I-Mast + Sealed Walls/Glass & Wings!
	_add_col_box(sb, Vector3( 0.00, BRIDGE_FLOOR_Y - 0.14, -9.375), Vector3(8.50, 0.28, 6.25))
	_add_col_box(sb, Vector3(-1.35, BRIDGE_FLOOR_Y - 0.14, -4.675), Vector3(5.80, 0.28, 3.15))
	_add_col_box(sb, Vector3( 3.65, BRIDGE_FLOOR_Y - 0.14, -4.675), Vector3(1.20, 0.28, 3.15))
	_add_col_box(sb, Vector3( 0.00, BRIDGE_FLOOR_Y - 0.14, -2.600), Vector3(8.50, 0.28, 1.00))
	#    Close 0.34m gap between top of Stair #2 (Z=-1.76) and Bridge Deck (Z=-2.10) completely!
	_add_col_box(sb, Vector3( 0.00, BRIDGE_FLOOR_Y - 0.14, -1.900), Vector3(2.00, 0.28, 0.68))
	#    Bridge Roof & Integrated I-Mast solid core
	_add_col_box(sb, Vector3(0.0, BRIDGE_ROOF_Y + 0.08, -7.40), Vector3(9.40, 0.26, 11.45))
	_add_col_box(sb, Vector3(0.0, 17.50, -4.50), Vector3(3.60, 6.40, 4.40))
	#    Sealed 360-deg Bridge Walls & Glass (leaving 2 side doors Z in [-8.25..-7.00] & aft door X in [-1.05..+1.05] OPEN!)
	_add_col_box(sb, Vector3(0.0, BRIDGE_FLOOR_Y + 1.40, -12.45), Vector3(8.60, 2.80, 0.30)) # Forward windshield
	for sx: float in [-1.0, 1.0]:
		_add_col_box(sb, Vector3(sx * 4.24, BRIDGE_FLOOR_Y + 1.40, -10.35), Vector3(0.24, 2.80, 4.20)) # Fwd side wall/glass
		_add_col_box(sb, Vector3(sx * 4.24, BRIDGE_FLOOR_Y + 1.40,  -4.50), Vector3(0.24, 2.80, 4.98)) # Aft side wall/glass
		_add_col_box(sb, Vector3(sx * 2.65, BRIDGE_FLOOR_Y + 1.40,  -2.02), Vector3(3.10, 2.80, 0.24)) # Aft bridge wall/glass
		# Both Bridge Wings Floor + Sealed Outer/Fwd/Aft Bulwarks & Railings (X = +-6.72, Z = -9.55..-6.25) + Pelorus Stands
		_add_col_box(sb, Vector3(sx * 5.50, BRIDGE_FLOOR_Y - 0.14, -7.90), Vector3(2.55, 0.28, 3.40))
		_add_col_box(sb, Vector3(sx * 6.72, BRIDGE_FLOOR_Y + 0.65, -7.90), Vector3(0.18, 1.30, 3.44)) # Outer railing
		_add_col_box(sb, Vector3(sx * 5.50, BRIDGE_FLOOR_Y + 0.65, -9.55), Vector3(2.56, 1.30, 0.18)) # Fwd railing
		_add_col_box(sb, Vector3(sx * 5.50, BRIDGE_FLOOR_Y + 0.65, -6.25), Vector3(2.56, 1.30, 0.18)) # Aft railing
		_add_col_box(sb, Vector3(sx * 6.10, BRIDGE_FLOOR_Y + 0.65, -8.55), Vector3(0.54, 1.30, 0.54)) # Pelorus stand
	#    Bridge Furniture Colliders (Helm console, side returns, 3 chairs, chart table, Flight A rails)
	_add_col_box(sb, Vector3( 0.00, BRIDGE_FLOOR_Y + 0.60, -11.40), Vector3(6.85, 1.20, 0.94))
	_add_col_box(sb, Vector3(-3.15, BRIDGE_FLOOR_Y + 0.60, -10.50), Vector3(0.62, 1.20, 1.30))
	_add_col_box(sb, Vector3( 3.15, BRIDGE_FLOOR_Y + 0.60, -10.50), Vector3(0.62, 1.20, 1.30))
	_add_col_box(sb, Vector3(-2.30, BRIDGE_FLOOR_Y + 0.60,  -9.60), Vector3(0.66, 1.20, 0.68)) # Port XO chair
	_add_col_box(sb, Vector3( 0.95, BRIDGE_FLOOR_Y + 0.60,  -9.60), Vector3(0.66, 1.20, 0.68)) # Watch officer chair
	_add_col_box(sb, Vector3( 2.45, BRIDGE_FLOOR_Y + 0.65,  -9.30), Vector3(0.74, 1.30, 0.72)) # Captain chair
	_add_col_box(sb, Vector3(-2.35, BRIDGE_FLOOR_Y + 0.55,  -4.90), Vector3(2.20, 1.10, 1.32)) # Chart table
	_add_col_box(sb, Vector3( 1.55, BRIDGE_FLOOR_Y + 0.50,  -4.66), Vector3(0.10, 1.00, 3.16)) # Flight A port rail
	_add_col_box(sb, Vector3( 3.05, BRIDGE_FLOOR_Y + 0.50,  -4.66), Vector3(0.10, 1.00, 3.16)) # Flight A stbd rail
	_add_col_box(sb, Vector3( 2.30, BRIDGE_FLOOR_Y + 0.50,  -3.10), Vector3(1.56, 1.00, 0.10)) # Flight A aft rail

	# 7. Exterior & Interior Stair Ramps (100% Continuous, Correct Right-Handed X Pitch Sign, Zero Gaps!)
	#    Exterior Stair #1 (Port Main Z=10.40 -> Upper Z=5.60: +Z descends -> rx > 0)
	_add_col_box(sb, Vector3(-5.55, 6.72, 8.00), Vector3(0.95, 0.20, 6.45), Vector3(0.713, 0.0, 0.0))
	#    Exterior Stair #2 (Upper Z=1.65 -> Bridge Threshold Z=-2.05: +Z descends -> rx > 0)
	_add_col_box(sb, Vector3(0.0, 10.06, -0.18), Vector3(1.52, 0.20, 4.58), Vector3(0.618, 0.0, 0.0))
	#    Interior Stair Flight A (Bridge Z=-6.25, Y=11.40 -> Mid-Landing Z=-2.765, Y=8.25: +Z descends -> rx = +0.735 rad / 42.1 deg, >3.8 deg below Jolt 46 deg limit!)
	_add_col_box(sb, Vector3(2.325, 9.758, -4.568), Vector3(1.36, 0.18, 4.70), Vector3(0.735, 0.0, 0.0))
	#    Interior Mid-Landing (Y=8.25, Z=-3.26..-2.10)
	_add_col_box(sb, Vector3(1.60, MID_LANDING_Y - 0.10, -2.68), Vector3(2.90, 0.20, 1.16))
	#    Interior Stair Flight B (Mid-Landing Z=-3.15, Y=8.25 -> CIC Z=-6.40, Y=5.05: +Z ascends -> rx = -0.778!)
	_add_col_box(sb, Vector3(0.875, 6.53, -4.775), Vector3(1.36, 0.18, 4.66), Vector3(-0.778, 0.0, 0.0))
	#    Interior Stair Flight C (CIC Z=-5.60, Y=5.05 -> Machinery Deck Z=-2.20, Y=1.95: +Z descends -> rx = +0.740!)
	_add_col_box(sb, Vector3(-3.05, 3.38, -3.90), Vector3(1.40, 0.18, 4.70), Vector3(0.740, 0.0, 0.0))

	# 8. Main Deck Interior Partition Walls & Furniture Colliders (for on-foot Jolt collision!)
	#    CIC <-> Corridor bulkhead (Z=1.20, doorway X in [-1.05..+1.05] open)
	_add_col_box(sb, Vector3(-2.54, 6.60, 1.20), Vector3(3.04, 3.10, 0.18))
	_add_col_box(sb, Vector3( 2.54, 6.60, 1.20), Vector3(3.04, 3.10, 0.18))
	#    Corridor walls (X=-1.05 leaving Medical door Z=[4.8..6.4] open; X=+1.05 leaving doors Z=[4.4..6.0] & [11.4..13.0] open)
	_add_col_box(sb, Vector3(-1.05, 6.60,  3.00), Vector3(0.16, 3.10,  3.60))
	_add_col_box(sb, Vector3(-1.05, 6.60, 11.40), Vector3(0.16, 3.10, 10.00))
	_add_col_box(sb, Vector3( 1.05, 6.60,  2.80), Vector3(0.16, 3.10,  3.20))
	_add_col_box(sb, Vector3( 1.05, 6.60,  8.70), Vector3(0.16, 3.10,  5.40))
	_add_col_box(sb, Vector3( 1.05, 6.60, 14.70), Vector3(0.16, 3.10,  3.40))
	#    CIC Stairwell backing & furniture
	_add_col_box(sb, Vector3( 1.60, 6.60, -2.12), Vector3(2.92, 3.10, 0.16))
	_add_col_box(sb, Vector3( 3.04, 6.60, -4.24), Vector3(0.16, 3.10, 4.24))
	_add_col_box(sb, Vector3( 0.16, 6.60, -4.24), Vector3(0.16, 3.10, 4.24))
	_add_col_box(sb, Vector3( 2.30, 6.60, -6.32), Vector3(1.50, 3.10, 0.16))
	#    CIC Flight C stairwell guardrails (X=-2.28 inboard, Z=-2.15 aft; matches Mode-2 walk_blockers so Jolt walk cannot fall in!)
	_add_col_box(sb, Vector3(-2.28, MAIN_DECK_INT_Y + 0.50, -3.88), Vector3(0.12, 1.00, 3.56))
	_add_col_box(sb, Vector3(-3.05, MAIN_DECK_INT_Y + 0.50, -2.15), Vector3(1.64, 1.00, 0.12))
	_add_col_box(sb, Vector3(-1.40, 5.55, -7.80), Vector3(1.98, 1.00, 1.36)) # Tactical map table
	_add_col_box(sb, Vector3(-2.15, 5.80, -10.85), Vector3(2.15, 1.50, 0.92)) # Radar console
	_add_col_box(sb, Vector3( 1.65, 5.80, -10.85), Vector3(2.15, 1.50, 0.92)) # AIS console
	#    SAR Medical Room & Quarters/Galley furniture
	_add_col_box(sb, Vector3(-3.26, 5.55,  3.10), Vector3(1.18, 1.00, 2.08)) # Med bed 1
	_add_col_box(sb, Vector3(-3.26, 5.55,  8.00), Vector3(1.18, 1.00, 2.08)) # Med bed 2
	_add_col_box(sb, Vector3(-3.45, 5.95, 11.10), Vector3(0.96, 1.80, 2.10)) # Med cabinet/ECG
	_add_col_box(sb, Vector3(-2.65, 5.65, 15.85), Vector3(2.16, 1.20, 0.68)) # Stretcher rack
	_add_col_box(sb, Vector3( 3.32, 6.05,  2.95), Vector3(1.14, 2.00, 1.96)) # Bunk 1
	_add_col_box(sb, Vector3( 3.32, 6.05,  7.35), Vector3(1.14, 2.00, 1.96)) # Bunk 2
	_add_col_box(sb, Vector3( 2.48, 6.05,  1.54), Vector3(2.30, 2.00, 0.60)) # Lockers
	_add_col_box(sb, Vector3( 2.60, 5.55, 10.60), Vector3(1.15, 1.00, 1.72)) # Mess table (1.15m X -> 0.895m aisle > 0.72m capsule!)
	_add_col_box(sb, Vector3( 3.52, 5.95, 14.80), Vector3(0.90, 1.80, 2.90)) # Galley side counter
	_add_col_box(sb, Vector3( 2.45, 5.95, 15.86), Vector3(2.20, 1.80, 0.90)) # Galley aft counter/fridge

	# 9. Machinery Deck Bulkheads, Logistics Racks, Twin MTU Diesels & ECR Booth Colliders
	_add_col_box(sb, Vector3(-2.74, 3.42,  3.20), Vector3(3.56, 3.00, 0.20)) # Logistics <-> Engine port wall
	_add_col_box(sb, Vector3( 2.74, 3.42,  3.20), Vector3(3.56, 3.00, 0.20)) # Logistics <-> Engine stbd wall
	_add_col_box(sb, Vector3( 3.92, 3.10, -6.00), Vector3(0.98, 2.30, 5.30)) # Lifejacket racks
	_add_col_box(sb, Vector3( 3.92, 3.05,  0.40), Vector3(0.96, 2.20, 3.60)) # Diving gear rack
	_add_col_box(sb, Vector3(-3.90, 3.10, -8.00), Vector3(1.00, 2.30, 3.70)) # Supply shelving
	_add_col_box(sb, Vector3(-2.55, 3.05, 10.20), Vector3(1.94, 2.20, 6.60)) # Port MTU Diesel
	_add_col_box(sb, Vector3( 2.55, 3.05, 10.20), Vector3(1.94, 2.20, 6.60)) # Stbd MTU Diesel
	_add_col_box(sb, Vector3(-3.98, 3.05,  4.95), Vector3(0.82, 2.20, 2.70)) # Switchboard
	_add_col_box(sb, Vector3( 1.50, 3.42,  3.76), Vector3(0.16, 2.94, 0.96)) # ECR west wall fwd
	_add_col_box(sb, Vector3( 1.50, 3.42,  5.94), Vector3(0.16, 2.94, 0.96)) # ECR west wall aft
	_add_col_box(sb, Vector3( 2.95, 3.42,  6.38), Vector3(2.96, 2.94, 0.18)) # ECR south window wall
	_add_col_box(sb, Vector3( 2.95, 2.55,  5.94), Vector3(2.40, 1.20, 0.72)) # ECR console desk


static func _add_col_box(sb: CollisionObject3D, pos: Vector3, size: Vector3, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	cs.rotation = rot_euler
	sb.add_child(cs)


# ==============================================================================
# MULTI-ZONE WALK NAVIGATION DATA (CSB-8002 STANDARD WALL-SLIDE SOLVER)
# ==============================================================================

static func _build_walk_navigation_data() -> Dictionary:
	var walk_zones: Array[Dictionary] = [
		# --- DECK 1: 360-DEG PANORAMIC BRIDGE & BOTH BRIDGE WINGS (Y = 11.40m) ---
		{"id": "bridge_fwd",           "min_x": -4.02, "max_x":  4.02, "min_z": -10.75, "max_z": -6.20, "floor_y": 11.40},
		{"id": "bridge_port_aft",      "min_x": -4.02, "max_x":  1.54, "min_z":  -6.28, "max_z": -2.15, "floor_y": 11.40},
		{"id": "bridge_stbd_aft",      "min_x":  3.06, "max_x":  4.02, "min_z":  -6.28, "max_z": -2.15, "floor_y": 11.40},
		{"id": "bridge_rear_strip",    "min_x":  1.48, "max_x":  3.12, "min_z":  -3.12, "max_z": -2.15, "floor_y": 11.40},
		# Side wing doors (Z in [-8.25..-7.00]) -> Both Bridge Wings (|X| in [4.38..6.45], Z in [-9.40..-6.35]; clear of wall at 4.36!)
		{"id": "bridge_door_port",     "min_x": -4.44, "max_x": -3.95, "min_z":  -8.25, "max_z": -7.00, "floor_y": 11.40},
		{"id": "bridge_door_stbd",     "min_x":  3.95, "max_x":  4.44, "min_z":  -8.25, "max_z": -7.00, "floor_y": 11.40},
		{"id": "bridge_wing_port",     "min_x": -6.45, "max_x": -4.38, "min_z":  -9.40, "max_z": -6.35, "floor_y": 11.40},
		{"id": "bridge_wing_stbd",     "min_x":  4.38, "max_x":  6.45, "min_z":  -9.40, "max_z": -6.35, "floor_y": 11.40},
		# Bridge aft door threshold closing 0.34m gap seamlessly into Exterior Stair #2!
		{"id": "bridge_aft_door",      "min_x": -0.92, "max_x":  0.92, "min_z":  -2.22, "max_z": -1.72, "floor_y": 11.40},

		# --- INTERMEDIATE INTERIOR STAIRWELL LANDING (Y = 8.25m) ---
		{"id": "int_mid_landing",      "min_x":  0.22, "max_x":  2.98, "min_z":  -3.22, "max_z": -2.18, "floor_y":  8.25},

		# --- EXTERIOR UPPER DECK & STAIR 1 CATWALK (Y = 8.80m) ---
		{"id": "upper_deck_aft",       "min_x": -4.52, "max_x":  4.52, "min_z":  -1.85, "max_z":  2.22, "floor_y":  8.80},
		{"id": "upper_deck_port",      "min_x": -4.52, "max_x": -3.35, "min_z": -16.65, "max_z":  2.22, "floor_y":  8.80},
		{"id": "upper_deck_stbd",      "min_x":  3.35, "max_x":  4.52, "min_z": -16.65, "max_z":  2.22, "floor_y":  8.80},
		{"id": "upper_deck_fwd",       "min_x": -4.52, "max_x":  4.52, "min_z": -16.65, "max_z": -12.75, "floor_y": 8.80},
		{"id": "upper_catwalk_turn",   "min_x": -5.95, "max_x": -4.45, "min_z":   1.48, "max_z":  2.30, "floor_y":  8.80},
		{"id": "upper_catwalk_aft",    "min_x": -5.95, "max_x": -5.06, "min_z":   2.22, "max_z":  5.72, "floor_y":  8.80},

		# --- DECK 2: MAIN DECK INTERIOR (Y = 5.05m): CIC, CORRIDOR, SAR MEDICAL, QUARTERS/GALLEY ---
		{"id": "cic_fwd",              "min_x": -3.88, "max_x":  3.88, "min_z": -11.30, "max_z": -6.42, "floor_y":  5.05},
		{"id": "cic_port_fwd_gap",     "min_x": -3.88, "max_x":  0.06, "min_z":  -6.48, "max_z": -5.58, "floor_y":  5.05},
		{"id": "cic_center_aisle",     "min_x": -2.26, "max_x":  0.06, "min_z":  -5.65, "max_z": -2.02, "floor_y":  5.05},
		{"id": "cic_stbd_aisle",       "min_x":  3.14, "max_x":  3.88, "min_z":  -6.48, "max_z": -2.02, "floor_y":  5.05},
		{"id": "cic_aft",              "min_x": -3.88, "max_x":  3.88, "min_z":  -2.02, "max_z":  1.12, "floor_y":  5.05},
		# Port & Starboard Main Deck side doorways (Y=4.65 <-> 4.85 <-> 5.05)
		{"id": "door_port_main",       "min_x": -5.45, "max_x": -3.80, "min_z":  -1.80, "max_z": -0.50, "floor_y":  4.85},
		{"id": "door_stbd_main",       "min_x":  3.80, "max_x":  5.45, "min_z":  -1.80, "max_z": -0.50, "floor_y":  4.85},
		# Central Corridor + SAR Medical Room + Officers/Crew Quarters & Galley/Mess
		{"id": "door_cic_corridor",    "min_x": -0.95, "max_x":  0.95, "min_z":   1.02, "max_z":  1.40, "floor_y":  5.05},
		{"id": "main_corridor",        "min_x": -0.94, "max_x":  0.94, "min_z":   1.25, "max_z": 16.48, "floor_y":  5.05},
		{"id": "door_med_room",        "min_x": -1.24, "max_x": -0.84, "min_z":   4.86, "max_z":  6.34, "floor_y":  5.05},
		{"id": "sar_medical_room",     "min_x": -3.88, "max_x": -1.14, "min_z":   1.36, "max_z": 16.24, "floor_y":  5.05},
		{"id": "door_quarters",        "min_x":  0.84, "max_x":  1.24, "min_z":   4.46, "max_z":  5.94, "floor_y":  5.05},
		{"id": "door_galley",          "min_x":  0.84, "max_x":  1.24, "min_z":  11.46, "max_z": 12.94, "floor_y":  5.05},
		{"id": "quarters_galley",      "min_x":  1.14, "max_x":  3.88, "min_z":   1.36, "max_z": 16.24, "floor_y":  5.05},

		# --- DECK 3: MACHINERY DECK (Y = 1.95m): LOGISTICS BAY, ENGINE ROOM & WINDOWED ECR ---
		{"id": "logistics_sar_bay",    "min_x": -4.32, "max_x":  4.32, "min_z": -10.32, "max_z":  3.12, "floor_y":  1.95},
		{"id": "door_log_engine",      "min_x": -0.90, "max_x":  0.90, "min_z":   3.02, "max_z":  3.46, "floor_y":  1.95},
		{"id": "engine_room_main",     "min_x": -4.32, "max_x":  1.42, "min_z":   3.36, "max_z": 15.82, "floor_y":  1.95},
		{"id": "engine_room_stbd_aft", "min_x":  1.34, "max_x":  4.32, "min_z":   6.48, "max_z": 15.82, "floor_y":  1.95},
		{"id": "door_ecr_booth",       "min_x":  1.30, "max_x":  1.68, "min_z":   4.28, "max_z":  5.42, "floor_y":  1.95},
		{"id": "ecr_booth",            "min_x":  1.60, "max_x":  4.22, "min_z":   3.48, "max_z":  6.26, "floor_y":  1.95},

		# --- EXTERIOR MAIN DECK, SEA AXE FOREDECK & OPEN AFT HELIDECK (Y = 4.65m..sheer, strictly inside hull beam!) ---
		{"id": "bow_foredeck_tip",     "min_z": -39.60, "max_z": -34.40, "x_half_z_min": 0.55, "x_half_z_max": 2.25, "y_z_min": 5.40, "y_z_max": 5.24},
		{"id": "bow_foredeck_mid",     "min_z": -34.55, "max_z": -24.40, "x_half_z_min": 2.20, "x_half_z_max": 4.80, "y_z_min": 5.24, "y_z_max": 4.98},
		{"id": "bow_foredeck_aft",     "min_z": -24.55, "max_z": -18.70, "x_half_z_min": 4.75, "x_half_z_max": 5.92, "y_z_min": 4.98, "y_z_max": 4.78},
		{"id": "port_walkway_taper",   "min_x": -5.96, "max_x": -5.32, "min_z": -19.00, "max_z": -12.80, "y_z_min": 4.80, "y_z_max": 4.65},
		{"id": "port_walkway_fwd",     "min_x": -6.50, "max_x": -5.32, "min_z": -13.00, "max_z":   5.70, "floor_y": 4.65},
		{"id": "port_walkway_bypass",  "min_x": -6.52, "max_x": -6.02, "min_z":   5.45, "max_z":  10.60, "floor_y": 4.65},
		{"id": "port_walkway_aft",     "min_x": -6.50, "max_x": -5.32, "min_z":  10.30, "max_z":  18.40, "floor_y": 4.65},
		{"id": "stbd_walkway_taper",   "min_x":  5.32, "max_x":  5.96, "min_z": -19.00, "max_z": -12.80, "y_z_min": 4.80, "y_z_max": 4.65},
		{"id": "stbd_walkway_fwd",     "min_x":  5.32, "max_x":  6.50, "min_z": -13.00, "max_z":   4.80, "floor_y": 4.65},
		{"id": "stbd_walkway_rhib",    "min_x":  5.45, "max_x":  6.50, "min_z":   4.65, "max_z":  18.40, "floor_y": 4.65},
		{"id": "aft_helideck_fwd",     "min_z":  18.00, "max_z":  31.10, "x_half_z_min": 6.38, "x_half_z_max": 6.02, "floor_y": 4.65},
		{"id": "aft_helideck_aft",     "min_z":  30.90, "max_z":  40.20, "x_half_z_min": 6.02, "x_half_z_max": 5.38, "floor_y": 4.65},
	]

	var stairs: Array[Dictionary] = [
		# Exterior Stair #1: Port Main Deck (Z=+10.40, Y=4.65) -> Upper Deck Catwalk (Z=+5.60, Y=8.80)
		{"id": "ext_stair_1",      "min_x": -5.98, "max_x": -5.06, "z_a": 10.40, "y_a":  4.65, "z_b":  5.60, "y_b":  8.80},
		# Exterior Stair #2: Upper Deck Aft (Z=+1.65, Y=8.80) -> Bridge Aft Door (Z=-2.05, Y=11.40, closes 0.34m gap!)
		{"id": "ext_stair_2",      "min_x": -0.78, "max_x":  0.78, "z_a":  1.65, "y_a":  8.80, "z_b": -2.05, "y_b": 11.40},
		# Interior Flight A: Bridge (Z=-6.20, Y=11.40) -> Mid-Landing (Z=-3.15, Y=8.25)
		{"id": "int_stair_a",      "min_x":  1.60, "max_x":  3.00, "z_a": -6.20, "y_a": 11.40, "z_b": -3.15, "y_b":  8.25},
		# Interior Flight B: Mid-Landing (Z=-3.15, Y=8.25) -> Main Deck CIC (Z=-6.46, Y=5.05)
		{"id": "int_stair_b",      "min_x":  0.25, "max_x":  1.54, "z_a": -3.15, "y_a":  8.25, "z_b": -6.46, "y_b":  5.05},
		# Interior Flight C: Main Deck CIC (Z=-5.60, Y=5.05) -> Machinery Deck (Z=-2.20, Y=1.95)
		{"id": "int_stair_c",      "min_x": -3.75, "max_x": -2.35, "z_a": -5.60, "y_a":  5.05, "z_b": -2.20, "y_b":  1.95},
		# Aft Corridor Threshold Ramp: Main Deck Corridor (Z=16.40, Y=5.05) -> Open Aft Helideck (Z=18.10, Y=4.65)
		{"id": "int_aft_heliramp", "min_x": -0.92, "max_x":  0.92, "z_a": 16.40, "y_a":  5.05, "z_b": 18.10, "y_b":  4.65},
	]

	var walk_blockers: Array[Dictionary] = [
		# --- BRIDGE & WINGS FURNITURE BLOCKERS (Y = 11.00 .. 14.00) ---
		{"id": "bridge_helm_console",      "min_x": -3.55, "max_x":  3.55, "min_z": -12.40, "max_z": -10.80, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_side_console_p",    "min_x": -3.60, "max_x": -2.75, "min_z": -11.30, "max_z":  -9.75, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_side_console_s",    "min_x":  2.75, "max_x":  3.60, "min_z": -11.30, "max_z":  -9.75, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_chair_xo",          "min_x": -2.68, "max_x": -1.92, "min_z": -10.00, "max_z":  -9.18, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_chair_watch",       "min_x":  0.58, "max_x":  1.32, "min_z": -10.00, "max_z":  -9.18, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_chair_captain",     "min_x":  2.02, "max_x":  2.88, "min_z":  -9.74, "max_z":  -8.84, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_chart_table",       "min_x": -3.52, "max_x": -1.18, "min_z":  -5.64, "max_z":  -4.16, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_wing_pelorus_port", "min_x": -6.42, "max_x": -5.76, "min_z":  -8.88, "max_z":  -8.22, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_wing_pelorus_stbd", "min_x":  5.76, "max_x":  6.42, "min_z":  -8.88, "max_z":  -8.22, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_flighta_rail_in",   "min_x":  1.48, "max_x":  1.62, "min_z":  -6.26, "max_z":  -3.04, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_flighta_rail_out",  "min_x":  2.98, "max_x":  3.12, "min_z":  -6.26, "max_z":  -3.04, "min_y": 10.90, "max_y": 14.00},
		{"id": "bridge_flighta_rail_aft",  "min_x":  1.48, "max_x":  3.12, "min_z":  -3.16, "max_z":  -3.02, "min_y": 10.90, "max_y": 14.00},

		# --- EXTERIOR FOREDECK, UPPER DECK & RHIB CRANE BLOCKERS ---
		{"id": "ext_breakwater",           "min_x": -4.95, "max_x":  4.95, "min_z": -20.45, "max_z": -18.00, "min_y":  4.30, "max_y":  9.00},
		{"id": "ext_bow_gun_mount",        "min_x": -2.15, "max_x":  2.15, "min_z": -28.45, "max_z": -23.95, "min_y":  4.60, "max_y":  8.20},
		{"id": "ext_anchor_winch_port",    "min_x": -1.96, "max_x": -0.94, "min_z": -34.95, "max_z": -32.65, "min_y":  4.60, "max_y":  7.40},
		{"id": "ext_anchor_winch_stbd",    "min_x":  0.94, "max_x":  1.96, "min_z": -34.95, "max_z": -32.65, "min_y":  4.60, "max_y":  7.40},
		{"id": "ext_rhib_davit_bay",       "min_x":  4.50, "max_x":  5.42, "min_z":   4.00, "max_z":  11.40, "min_y":  4.30, "max_y":  8.00},
		{"id": "ext_upper_liferaft_p",     "min_x": -5.30, "max_x": -4.42, "min_z":  -2.30, "max_z":   1.48, "min_y":  8.40, "max_y": 10.40},
		{"id": "ext_upper_liferaft_s",     "min_x":  4.42, "max_x":  5.30, "min_z":  -2.30, "max_z":   1.48, "min_y":  8.40, "max_y": 10.40},

		# --- MAIN DECK INTERIOR ROOM 1: CIC FURNITURE & STAIRWELL RAILS (Y = 4.65 .. 7.50) ---
		{"id": "cic_tactical_map",         "min_x": -2.48, "max_x": -0.32, "min_z":  -8.56, "max_z":  -7.04, "min_y":  4.65, "max_y":  7.20},
		{"id": "cic_console_radar",        "min_x": -3.32, "max_x": -0.98, "min_z": -11.45, "max_z":  -9.42, "min_y":  4.65, "max_y":  7.40},
		{"id": "cic_console_ais",          "min_x":  0.48, "max_x":  2.82, "min_z": -11.45, "max_z":  -9.42, "min_y":  4.65, "max_y":  7.40},
		{"id": "cic_flightc_rail_in",      "min_x": -2.35, "max_x": -2.20, "min_z":  -5.68, "max_z":  -2.08, "min_y":  4.80, "max_y":  7.00},
		{"id": "cic_flightc_rail_aft",     "min_x": -3.90, "max_x": -2.20, "min_z":  -2.22, "max_z":  -2.08, "min_y":  4.80, "max_y":  7.00},

		# --- MAIN DECK INTERIOR ROOM 2: SAR MEDICAL ROOM FURNITURE (Y = 4.65 .. 7.50) ---
		{"id": "med_bed_1",                "min_x": -3.95, "max_x": -2.56, "min_z":   1.96, "max_z":   4.24, "min_y":  4.65, "max_y":  7.20},
		{"id": "med_iv_stand",             "min_x": -2.66, "max_x": -2.18, "min_z":   3.60, "max_z":   4.10, "min_y":  4.65, "max_y":  7.20},
		{"id": "med_bed_2",                "min_x": -3.95, "max_x": -2.56, "min_z":   6.86, "max_z":   9.14, "min_y":  4.65, "max_y":  7.20},
		{"id": "med_cabinet_ecg",          "min_x": -3.95, "max_x": -2.88, "min_z":   9.96, "max_z":  12.24, "min_y":  4.65, "max_y":  7.50},
		{"id": "med_stretcher_rack",       "min_x": -3.86, "max_x": -1.48, "min_z":  15.38, "max_z":  16.35, "min_y":  4.65, "max_y":  7.20},

		# --- MAIN DECK INTERIOR ROOM 3: QUARTERS + GALLEY/MESS FURNITURE (Y = 4.65 .. 7.50) ---
		{"id": "qtr_bunk_1",               "min_x":  2.66, "max_x":  3.95, "min_z":   1.90, "max_z":   4.00, "min_y":  4.65, "max_y":  7.50},
		{"id": "qtr_bunk_2",               "min_x":  2.66, "max_x":  3.95, "min_z":   6.30, "max_z":   8.40, "min_y":  4.65, "max_y":  7.50},
		{"id": "qtr_lockers",              "min_x":  1.30, "max_x":  3.90, "min_z":   1.22, "max_z":   1.92, "min_y":  4.65, "max_y":  7.50},
		{"id": "mess_table_benches",       "min_x":  2.02, "max_x":  3.18, "min_z":   9.68, "max_z":  11.52, "min_y":  4.65, "max_y":  7.00},
		{"id": "galley_side_counter",      "min_x":  3.00, "max_x":  3.95, "min_z":  13.28, "max_z":  16.35, "min_y":  4.65, "max_y":  7.50},
		{"id": "galley_aft_counter",       "min_x":  1.22, "max_x":  3.95, "min_z":  15.32, "max_z":  16.35, "min_y":  4.65, "max_y":  7.50},

		# --- MACHINERY DECK: LOGISTICS/SAR BAY & MAIN ENGINE ROOM + ECR (Y = 1.50 .. 4.50) ---
		{"id": "log_lifejacket_racks",     "min_x":  3.34, "max_x":  4.42, "min_z":  -8.72, "max_z":  -3.28, "min_y":  1.50, "max_y":  4.50},
		{"id": "log_diving_rack",          "min_x":  3.34, "max_x":  4.42, "min_z":  -1.46, "max_z":   2.26, "min_y":  1.50, "max_y":  4.50},
		{"id": "log_supply_shelves",       "min_x": -4.42, "max_x": -3.32, "min_z":  -9.92, "max_z":  -6.08, "min_y":  1.50, "max_y":  4.50},
		{"id": "log_under_flightc",        "min_x": -3.82, "max_x": -2.28, "min_z":  -4.05, "max_z":  -2.65, "min_y":  1.50, "max_y":  2.01},
		{"id": "eng_mtu_port",             "min_x": -3.60, "max_x": -1.50, "min_z":   6.82, "max_z":  14.55, "min_y":  1.50, "max_y":  4.50},
		{"id": "eng_mtu_stbd",             "min_x":  1.50, "max_x":  3.60, "min_z":   6.82, "max_z":  14.55, "min_y":  1.50, "max_y":  4.50},
		{"id": "eng_switchboard",          "min_x": -4.42, "max_x": -3.48, "min_z":   3.54, "max_z":   6.36, "min_y":  1.50, "max_y":  4.50},
		{"id": "eng_ecr_console",          "min_x":  1.72, "max_x":  4.22, "min_z":   5.52, "max_z":   6.36, "min_y":  1.50, "max_y":  4.50},
	]

	return {
		"walk_zones": walk_zones,
		"stairs": stairs,
		"walk_blockers": walk_blockers,
	}


# ==============================================================================
# PIER 3 WEST MOORING ROPES & WALKABLE BOARDING GANGWAY (1 DC, TOGGLEABLE)
# ==============================================================================

static func _get_mooring_mat() -> StandardMaterial3D:
	if _cached_mooring_mat != null:
		return _cached_mooring_mat
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.78
	_cached_mooring_mat = mat
	return mat


static func build_berth_mooring_and_gangway(
	parent: Node3D,
	ship_berth_pos: Vector3,
	pier_edge_x: float = 210.0,
	pier_y: float = 2.85
) -> Node3D:
	var rig_root := Node3D.new()
	rig_root.name = "OPV1800MooringRig"
	rig_root.set_meta("no_batch", true)
	parent.add_child(rig_root)

	var dir_to_pier: float = 1.0 if pier_edge_x > ship_berth_pos.x else -1.0
	var bollard_x: float = pier_edge_x + dir_to_pier * 0.90
	var bollard_y: float = pier_y + 0.42

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_rope   := Color(0.72, 0.66, 0.52)
	var c_steel  := Color(0.32, 0.36, 0.42)
	var c_white  := Color(0.92, 0.93, 0.95)
	var c_blue   := Color(0.12, 0.32, 0.62)
	var c_deck   := Color(0.50, 0.38, 0.25)
	var c_yellow := Color(0.94, 0.78, 0.16)

	var rope_pairs: Array = [
		[Vector3(ship_berth_pos.x + dir_to_pier * 5.90, ship_berth_pos.y + 4.78, ship_berth_pos.z - 28.0), Vector3(bollard_x, bollard_y, 26.0)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.55, ship_berth_pos.y + 4.82, ship_berth_pos.z - 11.5), Vector3(bollard_x, bollard_y, 47.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.55, ship_berth_pos.y + 4.82, ship_berth_pos.z + 11.5), Vector3(bollard_x, bollard_y, 67.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 4.40, ship_berth_pos.y + 5.20, ship_berth_pos.z + 27.0), Vector3(bollard_x, bollard_y, 88.5)],
	]
	for pair: Array in rope_pairs:
		_st_strut(st, pair[0] as Vector3, pair[1] as Vector3, 0.058, c_rope)

	var gw_z: float = ship_berth_pos.z + 0.50
	var pier_pt := Vector3(pier_edge_x + dir_to_pier * 0.15, pier_y + 0.05, gw_z)
	var ship_pt := Vector3(ship_berth_pos.x + dir_to_pier * 6.50, ship_berth_pos.y + MAIN_DECK_Y, gw_z)
	var span: Vector3 = ship_pt - pier_pt
	var gw_len: float = span.length()
	var mid: Vector3 = (pier_pt + ship_pt) * 0.5

	var x_ax: Vector3 = span / maxf(gw_len, 0.001)
	var z_ax: Vector3 = x_ax.cross(Vector3.UP).normalized()
	if z_ax.length_squared() < 0.001:
		z_ax = Vector3.FORWARD
	var y_ax: Vector3 = z_ax.cross(x_ax).normalized()
	var gw_xf := Transform3D(Basis(x_ax, y_ax, z_ax), mid)

	var gw_w: float = 1.44
	var half_w: float = gw_w * 0.5
	_st_box_xf(st, gw_xf, Vector3(0.0, -0.05, 0.0), Vector3(gw_len + 0.70, 0.12, gw_w), c_deck)
	_st_box_xf(st, gw_xf, Vector3(-gw_len * 0.5 - 0.34, -0.04, 0.0), Vector3(0.52, 0.09, gw_w), c_steel)
	_st_box_xf(st, gw_xf, Vector3( gw_len * 0.5 + 0.34, -0.04, 0.0), Vector3(0.52, 0.09, gw_w), c_steel)
	var post_count: int = maxi(5, int(ceilf(gw_len / 1.25)) + 1)
	for sz: float in [-half_w - 0.04, half_w + 0.04]:
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.06, sz), Vector3(gw_len + 0.54, 0.24, 0.08), c_blue)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.20, sz), Vector3(gw_len + 0.40, 0.06, 0.05), c_yellow)
		_st_box_xf(st, gw_xf, Vector3(0.0, 1.02, sz), Vector3(gw_len + 0.38, 0.065, 0.065), c_white)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.56, sz), Vector3(gw_len + 0.38, 0.048, 0.048), c_blue)
		for pi: int in range(post_count):
			var px: float = lerpf(-gw_len * 0.48, gw_len * 0.48, float(pi) / float(post_count - 1))
			_st_box_xf(st, gw_xf, Vector3(px, 0.52, sz), Vector3(0.055, 0.98, 0.055), c_white)

	var rig_mesh: ArrayMesh = st.commit()
	rig_mesh.surface_set_material(0, _get_mooring_mat())
	var rig_mi := MeshInstance3D.new()
	rig_mi.name = "OPV1800MooringAndGangwayMesh"
	rig_mi.mesh = rig_mesh
	rig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig_mi.visibility_range_end = 420.0
	rig_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	rig_root.add_child(rig_mi)

	var gw_sb := StaticBody3D.new()
	gw_sb.name = "OPV1800GangwayCollider"
	gw_sb.collision_layer = 1
	gw_sb.collision_mask = 0
	gw_sb.transform = gw_xf
	var gw_col := CollisionShape3D.new()
	var gw_sh := BoxShape3D.new()
	gw_sh.size = Vector3(gw_len + 1.35, 0.14, gw_w)
	gw_col.shape = gw_sh
	gw_col.position = Vector3(0.0, -0.05, 0.0)
	gw_sb.add_child(gw_col)
	rig_root.add_child(gw_sb)

	return rig_root


# ==============================================================================
# HARDWARE OCCLUDER (STRICT CW OUTWARD ArrayOccluder3D)
# ==============================================================================

static func _get_or_build_occluder() -> ArrayOccluder3D:
	if _cached_occluder != null:
		return _cached_occluder
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 0.80, 0.0), Vector3(11.40, 6.20, 48.0))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 1.20, 28.0), Vector3(10.0, 5.20, 18.0))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 6.95, 10.35), Vector3(8.40, 4.40, 13.60))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 6.72, -7.50), Vector3(8.80, 3.80, 18.40))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 10.10, -7.30), Vector3(6.00, 2.30, 10.00))
	var occ := ArrayOccluder3D.new()
	occ.set_arrays(verts, indices)
	_cached_occluder = occ
	return occ


# ==============================================================================
# 2D CPU VECTOR / BOLD VIETNAMESE STENCIL TYPOGRAPHY RASTERIZER (CSB-8002 SPEC)
# ==============================================================================

static func _img_blend(img: Image, x: int, y: int, col: Color, cov: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var a: float = clampf(col.a * cov, 0.0, 1.0)
	if a <= 0.005:
		return
	if a >= 0.995:
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		return
	var dst: Color = img.get_pixel(x, y)
	var out_a: float = a + dst.a * (1.0 - a)
	if out_a <= 0.001:
		return
	var r: float = (col.r * a + dst.r * dst.a * (1.0 - a)) / out_a
	var g: float = (col.g * a + dst.g * dst.a * (1.0 - a)) / out_a
	var b: float = (col.b * a + dst.b * dst.a * (1.0 - a)) / out_a
	img.set_pixel(x, y, Color(r, g, b, out_a))


static func _img_fill_rect(img: Image, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var ix0: int = maxi(0, int(floorf(minf(x0, x1))))
	var iy0: int = maxi(0, int(floorf(minf(y0, y1))))
	var ix1: int = mini(img.get_width() - 1, int(ceilf(maxf(x0, x1))))
	var iy1: int = mini(img.get_height() - 1, int(ceilf(maxf(y0, y1))))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			img.set_pixel(x, y, col)


static func _img_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var ix0: int = maxi(0, int(floorf(cx - r - 1.5)))
	var iy0: int = maxi(0, int(floorf(cy - r - 1.5)))
	var ix1: int = mini(img.get_width() - 1, int(ceilf(cx + r + 1.5)))
	var iy1: int = mini(img.get_height() - 1, int(ceilf(cy + r + 1.5)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			var d: float = Vector2(float(x) - cx, float(y) - cy).length()
			var cov: float = clampf(r + 0.7 - d, 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_ring(img: Image, cx: float, cy: float, r_in: float, r_out: float, col: Color) -> void:
	var ix0: int = maxi(0, int(floorf(cx - r_out - 1.5)))
	var iy0: int = maxi(0, int(floorf(cy - r_out - 1.5)))
	var ix1: int = mini(img.get_width() - 1, int(ceilf(cx + r_out + 1.5)))
	var iy1: int = mini(img.get_height() - 1, int(ceilf(cy + r_out + 1.5)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			var d: float = Vector2(float(x) - cx, float(y) - cy).length()
			var cov: float = clampf(minf(d - (r_in - 0.6), (r_out + 0.6) - d), 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var a := Vector2(x0, y0)
	var b := Vector2(x1, y1)
	var ab: Vector2 = b - a
	var len_sq: float = maxf(ab.length_squared(), 0.0001)
	var pad: float = half_t + 1.5
	var ix0: int = maxi(0, int(floorf(minf(x0, x1) - pad)))
	var iy0: int = maxi(0, int(floorf(minf(y0, y1) - pad)))
	var ix1: int = mini(img.get_width() - 1, int(ceilf(maxf(x0, x1) + pad)))
	var iy1: int = mini(img.get_height() - 1, int(ceilf(maxf(y0, y1) + pad)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			var p := Vector2(float(x), float(y))
			var t: float = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			var d: float = (p - (a + ab * t)).length()
			var cov: float = clampf(half_t + 0.6 - d, 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i: int in range(10):
		var ang: float = -PI * 0.5 + float(i) * (TAU / 10.0)
		var r: float = r_outer if (i % 2 == 0) else r_inner
		poly.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	var ix0: int = maxi(0, int(floorf(cx - r_outer - 1.0)))
	var iy0: int = maxi(0, int(floorf(cy - r_outer - 1.0)))
	var ix1: int = mini(img.get_width() - 1, int(ceilf(cx + r_outer + 1.0)))
	var iy1: int = mini(img.get_height() - 1, int(ceilf(cy + r_outer + 1.0)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


## Crisp bold vector stencil font supporting A-Z, 0-9, punctuation & Vietnamese Coast Guard diacritics!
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
	var ht: float = stroke_w * 0.5
	var cx: float = start_x
	for i: int in range(text.length()):
		var ch: String = text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.56
			continue
		var base_ch: String = ch
		var accent: String = ""
		match ch:
			"Ả":
				base_ch = "A"; accent = "hook"
			"Á":
				base_ch = "A"; accent = "acute"
			"Ể":
				base_ch = "E"; accent = "circ_hook"
			"Ệ":
				base_ch = "E"; accent = "circ_dot"
		var w: float = char_w * (0.38 if (base_ch == "I" or base_ch == "1" or base_ch == ".") else 1.0)
		_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)
		if not accent.is_empty():
			var mx: float = cx + w * 0.5
			var ah: float = char_h * 0.16
			if accent == "acute":
				_img_thick_line(img, mx - w * 0.12, start_y - ah * 0.45, mx + w * 0.22, start_y - ah * 1.45, ht * 0.72, col)
			elif accent == "hook":
				_img_thick_line(img, mx - w * 0.12, start_y - ah * 1.20, mx + w * 0.14, start_y - ah * 1.35, ht * 0.65, col)
				_img_thick_line(img, mx + w * 0.14, start_y - ah * 1.35, mx + w * 0.04, start_y - ah * 0.45, ht * 0.65, col)
			elif accent == "circ_hook" or accent == "circ_dot":
				_img_thick_line(img, mx - w * 0.24, start_y - ah * 0.30, mx, start_y - ah * 1.05, ht * 0.68, col)
				_img_thick_line(img, mx, start_y - ah * 1.05, mx + w * 0.24, start_y - ah * 0.30, ht * 0.68, col)
				if accent == "circ_hook":
					_img_thick_line(img, mx + w * 0.14, start_y - ah * 1.80, mx + w * 0.38, start_y - ah * 1.92, ht * 0.56, col)
					_img_thick_line(img, mx + w * 0.38, start_y - ah * 1.92, mx + w * 0.34, start_y - ah * 1.25, ht * 0.56, col)
					_img_thick_line(img, mx + w * 0.34, start_y - ah * 1.25, mx + w * 0.22, start_y - ah * 1.05, ht * 0.52, col)
				else:
					_img_fill_circle(img, mx, start_y + char_h + ah * 0.78, ht * 0.85, col)
		cx += w + gap


static func _draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	var segs: Array[Array] = []
	match ch:
		"0":
			segs = [[0.15, 0.0, 0.85, 0.0], [0.85, 0.0, 1.0, 0.16], [1.0, 0.16, 1.0, 0.84], [1.0, 0.84, 0.85, 1.0],
				[0.85, 1.0, 0.15, 1.0], [0.15, 1.0, 0.0, 0.84], [0.0, 0.84, 0.0, 0.16], [0.0, 0.16, 0.15, 0.0]]
		"1":
			segs = [[0.20, 0.18, 0.56, 0.0], [0.56, 0.0, 0.56, 1.0], [0.14, 1.0, 0.94, 1.0]]
		"2":
			segs = [[0.04, 0.20, 0.20, 0.0], [0.20, 0.0, 0.82, 0.0], [0.82, 0.0, 1.0, 0.18], [1.0, 0.18, 1.0, 0.36],
				[1.0, 0.36, 0.0, 1.0], [0.0, 1.0, 1.0, 1.0]]
		"3":
			segs = [[0.05, 0.0, 0.86, 0.0], [0.86, 0.0, 1.0, 0.16], [1.0, 0.16, 1.0, 0.36], [1.0, 0.36, 0.80, 0.48],
				[0.28, 0.48, 0.80, 0.48], [0.80, 0.48, 1.0, 0.62], [1.0, 0.62, 1.0, 0.84], [1.0, 0.84, 0.84, 1.0], [0.84, 1.0, 0.05, 1.0]]
		"4":
			segs = [[0.76, 1.0, 0.76, 0.0], [0.76, 0.0, 0.0, 0.66], [0.0, 0.66, 1.0, 0.66]]
		"5":
			segs = [[0.96, 0.0, 0.06, 0.0], [0.06, 0.0, 0.06, 0.46], [0.06, 0.46, 0.80, 0.46], [0.80, 0.46, 1.0, 0.60],
				[1.0, 0.60, 1.0, 0.84], [1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.04, 1.0]]
		"6":
			segs = [[0.90, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.22], [0.0, 0.22, 0.0, 0.82], [0.0, 0.82, 0.20, 1.0],
				[0.20, 1.0, 0.82, 1.0], [0.82, 1.0, 1.0, 0.82], [1.0, 0.82, 1.0, 0.60], [1.0, 0.60, 0.80, 0.48], [0.80, 0.48, 0.0, 0.48]]
		"7":
			segs = [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 0.34, 1.0]]
		"8":
			segs = [[0.16, 0.0, 0.84, 0.0], [0.84, 0.0, 0.96, 0.14], [0.96, 0.14, 0.96, 0.36], [0.96, 0.36, 0.82, 0.48],
				[0.82, 0.48, 0.18, 0.48], [0.18, 0.48, 0.04, 0.36], [0.04, 0.36, 0.04, 0.14], [0.04, 0.14, 0.16, 0.0],
				[0.18, 0.48, 0.0, 0.62], [0.0, 0.62, 0.0, 0.85], [0.0, 0.85, 0.16, 1.0], [0.16, 1.0, 0.84, 1.0],
				[0.84, 1.0, 1.0, 0.85], [1.0, 0.85, 1.0, 0.62], [1.0, 0.62, 0.82, 0.48]]
		"9":
			segs = [[0.10, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.78], [1.0, 0.78, 1.0, 0.18], [1.0, 0.18, 0.80, 0.0],
				[0.80, 0.0, 0.18, 0.0], [0.18, 0.0, 0.0, 0.18], [0.0, 0.18, 0.0, 0.40], [0.0, 0.40, 0.20, 0.52], [0.20, 0.52, 1.0, 0.52]]
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"B":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.95, 0.14], [0.95, 0.14, 0.95, 0.36],
				[0.95, 0.36, 0.78, 0.48], [0.0, 0.48, 0.82, 0.48], [0.82, 0.48, 1.0, 0.62], [1.0, 0.62, 1.0, 0.86],
				[1.0, 0.86, 0.82, 1.0], [0.82, 1.0, 0.0, 1.0]]
		"C":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0], [0.78, 1.0, 0.96, 0.82]]
		"D":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.68, 0.0], [0.68, 0.0, 1.0, 0.24], [1.0, 0.24, 1.0, 0.76],
				[1.0, 0.76, 0.68, 1.0], [0.68, 1.0, 0.0, 1.0]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.82, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"F":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.80, 0.48]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52],
				[1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.5, 0.0, 0.5, 1.0]]
		"K":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.96, 0.0, 0.06, 0.52], [0.28, 0.42, 1.0, 1.0]]
		"L":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.96, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.68], [0.50, 0.68, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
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
		"W":
			segs = [[0.0, 0.0, 0.22, 1.0], [0.22, 1.0, 0.50, 0.34], [0.50, 0.34, 0.78, 1.0], [0.78, 1.0, 1.0, 0.0]]
		"X":
			segs = [[0.0, 0.0, 1.0, 1.0], [1.0, 0.0, 0.0, 1.0]]
		"Y":
			segs = [[0.0, 0.0, 0.50, 0.52], [1.0, 0.0, 0.50, 0.52], [0.50, 0.52, 0.50, 1.0]]
		"-":
			segs = [[0.10, 0.50, 0.90, 0.50]]
		"/":
			segs = [[0.90, 0.0, 0.10, 1.0]]
		".":
			segs = [[0.45, 0.90, 0.55, 1.0]]
	for sg: Array in segs:
		_img_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)


# ==============================================================================
# SURFACETOOL GEOMETRY HELPERS (STRICT CW GODOT FRONT-FACE WINDING)
# ==============================================================================

static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_smooth_quad(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	n0: Vector3, n1: Vector3, n2: Vector3, n3: Vector3,
	col: Color
) -> void:
	st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n1); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n0); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n2); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n3); st.add_vertex(p3)


static func _st_uv_quad(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2
) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_uv_quad_xf(st: SurfaceTool, xf: Transform3D, w: float, h: float, uv_rect: Rect2) -> void:
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var p0: Vector3 = xf * Vector3(-hw, -hh, 0.0)
	var p1: Vector3 = xf * Vector3(-hw,  hh, 0.0)
	var p2: Vector3 = xf * Vector3( hw,  hh, 0.0)
	var p3: Vector3 = xf * Vector3( hw, -hh, 0.0)
	_st_uv_quad(
		st, p0, p1, p2, p3,
		Vector2(uv_rect.position.x, uv_rect.end.y),
		Vector2(uv_rect.position.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.end.y)
	)


static func _st_tapered_block(
	st: SurfaceTool,
	base_center: Vector3,
	bot_wl: Vector2,
	top_wl: Vector2,
	height: float,
	side_col: Color,
	top_col: Color
) -> void:
	var bx: float = bot_wl.x * 0.5; var bz: float = bot_wl.y * 0.5
	var tx: float = top_wl.x * 0.5; var tz: float = top_wl.y * 0.5
	var y0: float = base_center.y; var y1: float = base_center.y + height
	var cx: float = base_center.x; var cz: float = base_center.z
	var b0 := Vector3(cx - bx, y0, cz + bz)
	var b1 := Vector3(cx + bx, y0, cz + bz)
	var b2 := Vector3(cx + bx, y0, cz - bz)
	var b3 := Vector3(cx - bx, y0, cz - bz)
	var t0 := Vector3(cx - tx, y1, cz + tz)
	var t1 := Vector3(cx + tx, y1, cz + tz)
	var t2 := Vector3(cx + tx, y1, cz - tz)
	var t3 := Vector3(cx - tx, y1, cz - tz)
	_st_quad(st, b0, t0, t1, b1, side_col)
	_st_quad(st, b2, t2, t3, b3, side_col)
	_st_quad(st, b1, t1, t2, b2, side_col)
	_st_quad(st, b3, t3, t0, b0, side_col)
	_st_quad(st, t3, t2, t1, t0, top_col)


static func _st_prism_wedge(
	st: SurfaceTool,
	aft_base_center: Vector3,
	w_bot: float,
	w_top: float,
	depth_fwd: float,
	height: float,
	col: Color
) -> void:
	var hwb: float = w_bot * 0.5
	var hwt: float = w_top * 0.5
	var y0: float = aft_base_center.y
	var y1: float = aft_base_center.y + height
	var za: float = aft_base_center.z
	var zf: float = za - depth_fwd
	var cx: float = aft_base_center.x
	var bf_l := Vector3(cx - hwb * 0.85, y0, zf)
	var bf_r := Vector3(cx + hwb * 0.85, y0, zf)
	var ba_l := Vector3(cx - hwb, y0, za)
	var ba_r := Vector3(cx + hwb, y0, za)
	var ta_l := Vector3(cx - hwt, y1, za)
	var ta_r := Vector3(cx + hwt, y1, za)
	_st_quad(st, bf_r, ta_r, ta_l, bf_l, col)
	_st_tri(st, ba_r, ta_r, bf_r, col)
	_st_tri(st, bf_l, ta_l, ba_l, col)


static func _st_tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, col: Color) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)


static func _st_box_xf(st: SurfaceTool, xf: Transform3D, local_center: Vector3, size: Vector3, col: Color) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var v: Array[Vector3] = [
		xf * (local_center + Vector3(-hx, -hy,  hz)),
		xf * (local_center + Vector3(-hx,  hy,  hz)),
		xf * (local_center + Vector3( hx,  hy,  hz)),
		xf * (local_center + Vector3( hx, -hy,  hz)),
		xf * (local_center + Vector3(-hx, -hy, -hz)),
		xf * (local_center + Vector3(-hx,  hy, -hz)),
		xf * (local_center + Vector3( hx,  hy, -hz)),
		xf * (local_center + Vector3( hx, -hy, -hz)),
	]
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var xf := Transform3D(Basis.from_euler(rot_euler), center)
	_st_box_xf(st, xf, Vector3.ZERO, size, col)


static func _st_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 8,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := Basis.from_euler(rot_euler)
	var y0: float = -height * 0.5
	var y1: float = height * 0.5
	var c_bot: Vector3 = center + b * Vector3(0.0, y0, 0.0)
	var c_top: Vector3 = center + b * Vector3(0.0, y1, 0.0)
	var n_bot: Vector3 = (b * Vector3.DOWN).normalized()
	var n_top: Vector3 = (b * Vector3.UP).normalized()
	for s: int in range(segs):
		var a0: float = (float(s) / float(segs)) * TAU
		var a1: float = (float(s + 1) / float(segs)) * TAU
		var p_b0: Vector3 = center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1: Vector3 = center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0: Vector3 = center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1: Vector3 = center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.001:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.001:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


static func _st_sphere(st: SurfaceTool, center: Vector3, radius: float, col: Color, segs: int = 10, rings: int = 6) -> void:
	for ri: int in range(rings):
		var p0: float = -PI * 0.5 + (float(ri) / float(rings)) * PI
		var p1: float = -PI * 0.5 + (float(ri + 1) / float(rings)) * PI
		var y0: float = sin(p0) * radius; var r0: float = cos(p0) * radius
		var y1: float = sin(p1) * radius; var r1: float = cos(p1) * radius
		for si: int in range(segs):
			var a0: float = (float(si) / float(segs)) * TAU
			var a1: float = (float(si + 1) / float(segs)) * TAU
			var v00: Vector3 = center + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var v10: Vector3 = center + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var v11: Vector3 = center + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var v01: Vector3 = center + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var n00: Vector3 = (v00 - center).normalized()
			var n10: Vector3 = (v10 - center).normalized()
			var n11: Vector3 = (v11 - center).normalized()
			var n01: Vector3 = (v01 - center).normalized()
			_st_smooth_quad(st, v10, v11, v01, v00, n10, n11, n01, n00, col)


static func _st_strut(st: SurfaceTool, a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var diff: Vector3 = b - a
	var seg_len: float = diff.length()
	if seg_len < 0.005:
		return
	var dir: Vector3 = diff / seg_len
	var up_ref: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
	var x_ax: Vector3 = up_ref.cross(dir).normalized() * half_w
	var z_ax: Vector3 = dir.cross(x_ax).normalized() * half_w
	var a0: Vector3 = a - x_ax - z_ax; var a1: Vector3 = a + x_ax - z_ax; var a2: Vector3 = a + x_ax + z_ax; var a3: Vector3 = a - x_ax + z_ax
	var b0: Vector3 = b - x_ax - z_ax; var b1: Vector3 = b + x_ax - z_ax; var b2: Vector3 = b + x_ax + z_ax; var b3: Vector3 = b - x_ax + z_ax
	_st_quad(st, a0, b0, b1, a1, col)
	_st_quad(st, a1, b1, b2, a2, col)
	_st_quad(st, a2, b2, b3, a3, col)
	_st_quad(st, a3, b3, b0, a0, col)
