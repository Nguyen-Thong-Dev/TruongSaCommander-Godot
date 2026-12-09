class_name OPV1800ModelBuilder
extends RefCounted

## Damen OPV 1800 — Vietnam Coast Guard Offshore Patrol Vessel CSB 8005 (v11.0.0)
## Procedural SurfaceTool Architecture — Strict iOS Metal Budget (<= 16 Draw Calls, 0 Dynamic Lights):
## - Length 83.0m (Z in [-41.5 .. +41.5], Bow = -Z, Stern = +Z), Beam 13.7m (X in [-6.85 .. +6.85]), Draft 3.6m
## - Signature Damen Sea Axe Bow: vertical razor-sharp axe stem & deep wave-piercing forefoot
## - Faceted Stealth White Superstructure with 360-deg reverse-raked anti-glare panoramic bridge
## - Integrated Mast (I-Mast) with enclosed sensor faces, twin white SATCOM domes, rotating X/S-band radar & Vietnam flag
## - Open Aft Helideck (Z in [+18.0 .. +39.0], Y = 4.65m) with yellow circle + 'H' + anti-slip deck + night perimeter emissive LEDs
##   and MobileHelideckMarker at (0.0, 4.65, 28.5) (NO fixed AI helicopter — ready for player EC-225 landing!)
## - Seaward (+X) RHIB Boat Bay + hydraulic slewing davit crane synced with CSBRhibCano ("CSB 8005-01")
## - Faceted bow stealth naval gun + twin hangar-roof fire water cannons + 4 animated Coast Guard crew NPCs
## - Active Draw Call Breakdown (Underway = 14 DC; Moored = 15 DC; Peak Moored+Cables = 16 DC, 0 FADE_SELF, 0 Omni/Spot lights):
##   1 OPV_ExteriorHull (cast_shadow=ON) + 1 OPV_LiveryAndHelideck + 1 OPV_BridgeGlass
##   + 1 OPV_EmissiveLights (nav/helideck/obstruction LEDs + 3 bridge radar/ECDIS screens)
##   + 1 OPV_MastVietnamFlag + 1 OPV_GunCupola + 1 OPV_GunBarrel
##   + 2 OPV_WaterCannons (L/R) + 1 OPV_RadarScanner + 1 OPV_DavitArms + 3 Hull/Transom Label3Ds
##   (Mooring=+1 DC only when moored; DavitCables=+1 DC only when lowering/hoisting; UnderwaterDriveGroup hidden when idle = 0 DC)

const HULL_LENGTH_M: float = 83.0
const HULL_HALF_LEN_M: float = 41.5
const HULL_BEAM_M: float = 13.7
const HULL_HALF_BEAM_M: float = 6.85
const HULL_DRAFT_M: float = 3.6
const MAIN_DECK_Y: float = 4.65
const UPPER_DECK_Y: float = 8.80
const BRIDGE_FLOOR_Y: float = 11.40
const BRIDGE_ROOF_Y: float = 14.20
const HELIDECK_CENTER_LOCAL := Vector3(0.0, 4.65, 28.5)

# Cached shared PBR meshes / materials / textures (released cleanly via clear_caches())
static var _cached_hull_mesh: ArrayMesh = null
static var _cached_livery_mesh: ArrayMesh = null
static var _cached_bridge_glass_mesh: ArrayMesh = null
static var _cached_emissive_mesh: ArrayMesh = null
static var _cached_gun_cupola_mesh: ArrayMesh = null
static var _cached_gun_barrel_mesh: ArrayMesh = null
static var _cached_wc_nozzle_mesh: ArrayMesh = null
static var _cached_radar_mesh: ArrayMesh = null
static var _cached_davit_arms_mesh: ArrayMesh = null
static var _cached_davit_cables_mesh: ArrayMesh = null
static var _cached_propeller_mesh: ArrayMesh = null
static var _cached_rudder_mesh: ArrayMesh = null
static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_livery_mat: StandardMaterial3D = null
static var _cached_livery_tex: ImageTexture = null
static var _cached_glass_mat: StandardMaterial3D = null
static var _cached_emissive_mat: StandardMaterial3D = null
static var _cached_mooring_mat: StandardMaterial3D = null
static var _cached_occluder: ArrayOccluder3D = null

# Palette — Vietnam Coast Guard Damen OPV 1800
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
const C_CSB_BLUE      := Color(0.10, 0.30, 0.62)
const C_CSB_ORANGE    := Color(0.95, 0.42, 0.08)
const C_FIRE_RED      := Color(0.84, 0.16, 0.14)
const C_SAFETY_YELLOW := Color(0.94, 0.78, 0.14)
const C_WOOD_TRIM     := Color(0.42, 0.29, 0.18)
const C_BRONZE        := Color(0.76, 0.56, 0.24)
const C_CONSOLE_DARK  := Color(0.15, 0.18, 0.22)
const C_SEAT_NAVY     := Color(0.14, 0.20, 0.30)


static func clear_caches() -> void:
	_cached_hull_mesh = null
	_cached_livery_mesh = null
	_cached_bridge_glass_mesh = null
	_cached_emissive_mesh = null
	_cached_gun_cupola_mesh = null
	_cached_gun_barrel_mesh = null
	_cached_wc_nozzle_mesh = null
	_cached_radar_mesh = null
	_cached_davit_arms_mesh = null
	_cached_davit_cables_mesh = null
	_cached_propeller_mesh = null
	_cached_rudder_mesh = null
	_cached_hull_mat = null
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
	parent.add_child(model_root)

	# 1. DC 1: Main Sea Axe Hull + Faceted Stealth Superstructure + I-Mast + Walkable Bridge Console/Stairs
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "OPV_ExteriorHull"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	hull_mi.visibility_range_end = 5600.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(hull_mi)

	# 2. DC 2: Vietnam Coast Guard Diagonal Stripes (Orange-Blue-Red) + Aft Helideck Circle/'H'/'8005' Decal
	var livery_mi := MeshInstance3D.new()
	livery_mi.name = "OPV_LiveryAndHelideck"
	livery_mi.mesh = _get_or_build_livery_mesh()
	livery_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	livery_mi.visibility_range_end = 1800.0
	livery_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(livery_mi)

	# 3. DC 3: 360-deg Reverse-Raked Anti-Glare Panoramic Bridge Glass
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "OPV_BridgeGlass"
	glass_mi.mesh = _get_or_build_bridge_glass_mesh()
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_mi.visibility_range_end = 900.0
	glass_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(glass_mi)

	# 4. DC 4: Emissive Nav Lights + Helideck Perimeter Night LEDs + Mast Obstruction Lights + 3 Bridge Screens (0 Dynamic Lights!)
	var emissive_mi := MeshInstance3D.new()
	emissive_mi.name = "OPV_EmissiveLights"
	emissive_mi.mesh = _get_or_build_emissive_mesh()
	emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emissive_mi.visibility_range_end = 2200.0
	emissive_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	model_root.add_child(emissive_mi)

	# 6. DC 6: Animated Vietnam National Flag on Integrated Mast Aft Gaff (wind shader attached by vessel)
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

	# 7-8. DC 7-8: Faceted Stealth Bow Naval Gun (Cupola + Elevating/Recoiling Barrel)
	var gun_refs: Dictionary = _spawn_bow_gun(model_root, Vector3(0.0, 5.15, -26.2))

	# 9-10. DC 9-10: Twin Hangar-Roof Firefighting Water Cannons (L & R)
	var wc_l: Dictionary = _spawn_water_cannon(model_root, "WaterCannonL", Vector3(-3.65, 9.52, 14.6))
	var wc_r: Dictionary = _spawn_water_cannon(model_root, "WaterCannonR", Vector3( 3.65, 9.52, 14.6))

	# 11. DC 11: Integrated Mast Rotating X/S-Band Radar Bar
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

	# 12. DC 12: Seaward (+X) Hydraulic Slewing RHIB Davit Crane (Unified 1-DC twin arms + toggleable cables)
	var davit_refs: Dictionary = _spawn_rhib_davit(model_root)

	# 13-15. DC 13-15: Crisp Coast Guard Hull Markings ("VIETNAM COAST GUARD" & "8005" on both flanks + stern)
	_spawn_hull_label3ds(model_root)

	# Open Aft Helideck Marker (Mobile Helideck contract for EC-225 landing!)
	var helideck_marker := Marker3D.new()
	helideck_marker.name = "MobileHelideckMarker"
	helideck_marker.position = HELIDECK_CENTER_LOCAL
	helideck_marker.set_meta("mobile_helideck", true)
	helideck_marker.set_meta("helideck_label", "Sân đáp CSB 8005")
	model_root.add_child(helideck_marker)

	# Underwater Twin Propellers & Rudders (hidden when moored or far -> 0 DC!)
	var uw_refs: Dictionary = _spawn_underwater_drive(model_root)

	# 4 Animated Vietnam Coast Guard Crew NPCs (DeckCrewGroup hidden when far -> 0 DC!)
	var deck_crew_group := Node3D.new()
	deck_crew_group.name = "DeckCrewGroup"
	deck_crew_group.visible = false
	model_root.add_child(deck_crew_group)
	var crew_rigs: Array[Dictionary] = _spawn_coast_guard_crew(deck_crew_group)

	# Layer-1 Walkable Colliders (Foredeck, Side Walkways, Stairs, 360 Bridge, Wings & Open Helideck)
	_build_walkable_colliders(model_root)

	# Hardware Occluder (strict CW outward ArrayOccluder3D)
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
		"crew_rigs": crew_rigs,
	}


# ==============================================================================
# HULL STATION PROFILE — AUTHENTIC DAMEN SEA AXE BOW (83.0m x 13.7m, Draft 3.6m)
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


# ==============================================================================
# DC 1: MAIN HULL + FACETED STEALTH SUPERSTRUCTURE + I-MAST + BRIDGE INTERIOR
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
	# Vertical profile ribs at each station:
	# 0: Keel center (x=0, y=keel_y)
	# 1: Bilge turn (x=hb_keel, y=keel_y + 0.55)
	# 2: Boot-top lower (x=hb_wl * 0.96, y=0.02)
	# 3: Boot-top upper (x=hb_wl * 1.01, y=0.58)
	# 4: Stealth chine knuckle (x=hb_deck * 1.015, y=deck_y * 0.64)
	# 5: Main deck sheer (x=hb_deck, y=deck_y)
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

			# Starboard (+X) outward face (strict CW Godot winding: aft-low -> aft-high -> fwd-high -> fwd-low)
			_st_quad(
				st,
				Vector3(rb0.x, rb0.y, zb),
				Vector3(rb1.x, rb1.y, zb),
				Vector3(ra1.x, ra1.y, za),
				Vector3(ra0.x, ra0.y, za),
				c
			)
			# Port (-X) outward face (strict CW Godot winding: fwd-low -> fwd-high -> aft-high -> aft-low)
			_st_quad(
				st,
				Vector3(-ra0.x, ra0.y, za),
				Vector3(-ra1.x, ra1.y, za),
				Vector3(-rb1.x, rb1.y, zb),
				Vector3(-rb0.x, rb0.y, zb),
				c
			)

		# Deck top cap between station a and b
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

	# Deep keel skeg fin for visual realism beneath stern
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
		# Double-bitt mooring bollards along both gunwales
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

	# Side safety stanchions & handrails along main deck corridors (leave port boarding gate z=[-2.2..+1.2] & stbd RHIB bay open!)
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
	# Damen OPV 1800 signature faceted stealth superstructure:
	# Tumblehome (inward angled) planar faces, crisp geometric edges, clean white paint.

	# 1. Forward Superstructure Tier 1 (Main Deck Y=4.65 .. Upper Deck Y=8.80, Z=-18.2 .. +3.2)
	_st_tapered_block(
		st,
		Vector3(0.0, MAIN_DECK_Y, -7.50),
		Vector2(10.50, 21.40), # bottom W x L (X in [-5.25..+5.25], leaves 1.55m side walkways!)
		Vector2(9.40, 19.60),  # top W x L (stealth tumblehome angle!)
		UPPER_DECK_Y - MAIN_DECK_Y,
		C_SUPER_WHITE,
		C_DECK_GREY
	)
	# Angled forward stealth breakwater shield sloping up from foredeck Z=-19.5 -> -16.8
	_st_prism_wedge(
		st,
		Vector3(0.0, MAIN_DECK_Y, -18.20),
		9.60, 8.80, 2.20, 4.15,
		C_SUPER_WHITE
	)

	# 2. Mid-Aft Hangar & Mission Bay (Z=+3.2 .. +17.5, Y=4.65 .. 9.45)
	# Recessed slightly on Starboard (+X) between Z=+4.8..+11.6 for the RHIB Boat Bay!
	# Port + Center Hangar Mass (X in [-5.20 .. +4.35], Z in [+3.2 .. +17.5])
	_st_tapered_block(
		st,
		Vector3(-0.42, MAIN_DECK_Y, 10.35),
		Vector2(9.55, 14.30),
		Vector2(8.90, 14.10),
		9.45 - MAIN_DECK_Y,
		C_SUPER_WHITE,
		C_DECK_GREY
	)
	# Starboard aft buttress behind RHIB bay (X in [+4.1 .. +5.25], Z in [+11.6 .. +17.5])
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
	# Fixed Twin Hydraulic RHIB Davit Pedestals baked into Hull (0 extra DC; stay vertical when arms slew!)
	for d_dz: float in [-2.40, 2.40]:
		_st_box(st, Vector3(5.10, MAIN_DECK_Y + 1.35, 8.20 + d_dz), Vector3(0.46, 2.70, 0.46), C_SAFETY_YELLOW)
		_st_box(st, Vector3(5.10, MAIN_DECK_Y + 0.12, 8.20 + d_dz), Vector3(0.68, 0.24, 0.68), C_STEEL_DARK)
	# RHIB Davit Control Console Box at (4.85, 4.65, 4.25)
	_st_box(st, Vector3(4.85, MAIN_DECK_Y + 0.65, 4.25), Vector3(0.42, 1.30, 0.56), C_CSB_BLUE)
	_st_box(st, Vector3(4.88, MAIN_DECK_Y + 1.18, 4.25), Vector3(0.46, 0.24, 0.48), C_SAFETY_YELLOW)

	# Hangar Rolling Door facing Aft Helideck (Z = +17.54, dark marine shutter with yellow hazard chevrons)
	_st_box(st, Vector3(0.0, 6.95, 17.52), Vector3(5.80, 4.30, 0.16), C_STEEL_DARK)
	for slat: int in range(6):
		_st_box(st, Vector3(0.0, 5.20 + float(slat) * 0.68, 17.61), Vector3(5.60, 0.08, 0.04), C_STEEL_MID)
	_st_box(st, Vector3(0.0, 9.18, 17.58), Vector3(6.10, 0.22, 0.18), C_SAFETY_YELLOW)

	# 3. Recessed Upper Deck Tier 2 Support (Y=8.80 .. Bridge Floor Y=11.40, X in [-3.20..+3.20], Z in [-12.60..-2.00])
	# Leaves open 1.4m side walkways (|X| in [3.25..4.65]) & wide aft terrace (Z in [-2.00..+2.30]) for Stairs 1 & 2!
	_st_tapered_block(
		st,
		Vector3(0.0, UPPER_DECK_Y, -7.30),
		Vector2(6.40, 10.60),
		Vector2(6.20, 10.20),
		BRIDGE_FLOOR_Y - UPPER_DECK_Y,
		C_SUPER_WHITE,
		C_DECK_GREY
	)

	# 4. Twin Faceted Stealth Exhaust Funnels atop mid-hangar roof (X = +-2.55, Z = +5.6)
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
		# Dark recessed exhaust louver grilles on funnel flanks
		_st_box(st, Vector3(sx * 3.24, 10.65, 5.60), Vector3(0.08, 0.85, 2.10), C_MAST_PANEL)

	# Watertight cabin doors along main deck side walkways
	for sx: float in [-1.0, 1.0]:
		for dz: float in [-11.5, -1.2]:
			_st_box(st, Vector3(sx * 5.24, MAIN_DECK_Y + 1.05, dz), Vector3(0.10, 1.98, 0.94), C_PANEL_OFFW)
			_st_box(st, Vector3(sx * 5.29, MAIN_DECK_Y + 1.48, dz), Vector3(0.05, 0.34, 0.34), C_BOOT_BLACK)


static func _build_panoramic_bridge_and_interior(st: SurfaceTool) -> void:
	# 360-deg Reverse-Raked Anti-Glare Panoramic Bridge (Y = 11.40 .. 14.20, Z = -12.6 .. -2.0)
	var by := BRIDGE_FLOOR_Y
	var ry := BRIDGE_ROOF_Y

	# Interior Bridge Floor (dark anti-glare marine deck mat)
	_st_box(st, Vector3(0.0, by - 0.06, -7.30), Vector3(8.50, 0.14, 10.40), C_CONSOLE_DARK)

	# Waist Bulkheads (Y = 11.40 .. 12.48) around 360 perimeter (leaving aft center doorway Z=-2.0 open!)
	# Forward waist angled outward slightly
	_st_box(st, Vector3(0.0, by + 0.54, -12.35), Vector3(8.40, 1.08, 0.22), C_SUPER_WHITE, Vector3(-0.16, 0.0, 0.0))
	# Side waists (leave door gaps Z=[-8.2 .. -7.0] out to bridge wings!)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 4.22, by + 0.54, -10.30), Vector3(0.22, 1.08, 4.10), C_SUPER_WHITE)
		_st_box(st, Vector3(sx * 4.22, by + 0.54, -4.45), Vector3(0.22, 1.08, 5.10), C_SUPER_WHITE)
	# Aft waist (two flanks leaving central stair companionway open X in [-1.1..+1.1])
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.65, by + 0.54, -2.02), Vector3(3.10, 1.08, 0.22), C_SUPER_WHITE)

	# Reverse-Raked Window Mullion Pillars (slanted forward/outward at top by 14 deg -> iconic Damen look!)
	for mx: float in [-4.12, -2.15, 0.0, 2.15, 4.12]:
		_st_strut(st, Vector3(mx, by + 1.02, -12.38), Vector3(mx * 1.04, ry - 0.06, -12.88), 0.095, C_STEEL_DARK)
	for sx: float in [-1.0, 1.0]:
		for mz: float in [-10.2, -8.3, -6.7, -4.4, -2.1]:
			_st_strut(st, Vector3(sx * 4.18, by + 1.02, mz), Vector3(sx * 4.44, ry - 0.06, mz), 0.09, C_STEEL_DARK)
	for mx: float in [-2.6, -1.15, 1.15, 2.6]:
		_st_strut(st, Vector3(mx, by + 1.02, -2.02), Vector3(mx, ry - 0.06, -1.86), 0.09, C_STEEL_DARK)

	# Overhanging Panoramic Sun-Visor Bridge Roof (Y = 14.20)
	_st_box(st, Vector3(0.0, ry + 0.08, -7.40), Vector3(9.40, 0.24, 11.45), C_SUPER_WHITE)
	_st_box(st, Vector3(0.0, ry - 0.04, -7.40), Vector3(9.00, 0.06, 11.00), C_CONSOLE_DARK)

	# Bridge Wings extending to full beam (X = +-4.25 .. +-6.75, Z = -9.6 .. -6.2)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 5.50, by - 0.08, -7.90), Vector3(2.55, 0.18, 3.40), C_DECK_GREY)
		# Angled structural wing support bracket underneath
		_st_strut(st, Vector3(sx * 4.30, UPPER_DECK_Y + 0.30, -7.90), Vector3(sx * 6.55, by - 0.12, -7.90), 0.14, C_SUPER_WHITE)
		# Wing protective coaming / bulwark (Y = 11.40 .. 12.48)
		_st_box(st, Vector3(sx * 6.72, by + 0.54, -7.90), Vector3(0.14, 1.08, 3.40), C_SUPER_WHITE)
		_st_box(st, Vector3(sx * 5.50, by + 0.54, -9.55), Vector3(2.52, 1.08, 0.14), C_SUPER_WHITE)
		_st_box(st, Vector3(sx * 5.50, by + 0.54, -6.25), Vector3(2.52, 1.08, 0.14), C_SUPER_WHITE)
		# Wing pelorus / thruster control pedestal
		_st_box(st, Vector3(sx * 6.10, by + 0.55, -8.55), Vector3(0.45, 1.10, 0.45), C_CONSOLE_DARK)
		_st_box(st, Vector3(sx * 6.10, by + 1.12, -8.55), Vector3(0.50, 0.08, 0.50), C_STEEL_MID)

	# Walkable Bridge Interior Console, Helm Wheel, Throttle Quadrant, 2 Chairs & Chart Table
	# Main wrap-around helm console at Z = -11.35
	_st_box(st, Vector3(0.0, by + 0.52, -11.40), Vector3(6.80, 1.04, 0.88), C_CONSOLE_DARK)
	_st_box(st, Vector3(0.0, by + 1.08, -11.55), Vector3(6.60, 0.14, 0.62), C_STEEL_DARK, Vector3(0.26, 0.0, 0.0))
	# Side console returns
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 3.15, by + 0.52, -10.50), Vector3(0.56, 1.04, 1.25), C_CONSOLE_DARK)
	# Helm wheel & twin throttle levers at center-helm (0.0, by+1.16, -10.95)
	_st_cyl(st, Vector3(0.0, by + 1.06, -10.98), 0.22, 0.22, 0.06, C_STEEL_MID, 10, Vector3(PI * 0.35, 0.0, 0.0))
	_st_box(st, Vector3(0.42, by + 1.16, -11.10), Vector3(0.16, 0.14, 0.24), C_STEEL_MID)
	_st_cyl(st, Vector3(0.39, by + 1.28, -11.10), 0.02, 0.02, 0.20, C_FIRE_RED, 6)
	_st_cyl(st, Vector3(0.45, by + 1.28, -11.10), 0.02, 0.02, 0.20, C_SAFETY_YELLOW, 6)
	# Two ergonomic bridge officer chairs (Captain + Radar/Tactical Officer)
	for cx: float in [-2.15, 1.65]:
		_st_cyl(st, Vector3(cx, by + 0.28, -9.55), 0.10, 0.14, 0.56, C_STEEL_DARK, 8)
		_st_box(st, Vector3(cx, by + 0.58, -9.55), Vector3(0.56, 0.12, 0.54), C_SEAT_NAVY)
		_st_box(st, Vector3(cx, by + 0.98, -9.30), Vector3(0.54, 0.72, 0.12), C_SEAT_NAVY)
	# Aft Chart & Navigation Table (X = -1.65, Z = -5.2)
	_st_box(st, Vector3(-1.65, by + 0.48, -5.20), Vector3(2.10, 0.96, 1.25), C_WOOD_TRIM)
	_st_box(st, Vector3(-1.65, by + 0.98, -5.20), Vector3(1.85, 0.03, 1.02), C_HULL_WHITE)


static func _build_integrated_mast(st: SurfaceTool) -> void:
	# Damen I-Mast (Integrated Mast) — sleek faceted 4-sided pyramid tower rising cleanly off bridge roof!
	var base_y := BRIDGE_ROOF_Y + 0.16
	# Lower faceted sensor housing (Y = 14.36 .. 17.60, Z = -7.2 .. -1.8)
	_st_tapered_block(
		st,
		Vector3(0.0, base_y, -4.50),
		Vector2(4.20, 5.40),
		Vector2(2.75, 3.60),
		3.25,
		C_SUPER_WHITE,
		C_PANEL_OFFW
	)
	# Dark flush phased-array / EO-IR sensor panels embedded on all 4 sloped faces
	_st_box(st, Vector3(0.0, base_y + 1.55, -6.78), Vector3(1.85, 1.15, 0.12), C_MAST_PANEL, Vector3(-0.26, 0.0, 0.0))
	_st_box(st, Vector3(0.0, base_y + 1.55, -2.22), Vector3(1.65, 1.05, 0.12), C_MAST_PANEL, Vector3(0.26, 0.0, 0.0))
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 1.76, base_y + 1.55, -4.50), Vector3(0.12, 1.15, 2.15), C_MAST_PANEL, Vector3(0.0, 0.0, sx * 0.22))

	# Upper faceted mast column (Y = 17.60 .. 20.30)
	_st_tapered_block(
		st,
		Vector3(0.0, base_y + 3.25, -4.50),
		Vector2(2.45, 3.10),
		Vector2(1.25, 1.70),
		2.70,
		C_SUPER_WHITE,
		C_STEEL_MID
	)
	# Radar pedestal collar + top stealth comms spire (Y = 20.30 .. 23.60)
	_st_cyl(st, Vector3(0.0, 20.38, -4.50), 0.42, 0.36, 0.34, C_STEEL_DARK, 8)
	_st_cyl(st, Vector3(0.0, 22.15, -4.50), 0.16, 0.06, 2.85, C_HULL_WHITE, 8)
	# Mast cross-yardarms for comms & signal halyards
	_st_box(st, Vector3(0.0, 19.35, -4.50), Vector3(4.90, 0.12, 0.12), C_HULL_WHITE)
	# Aft angled flag gaff pole supporting OPV_MastVietnamFlag at (0.0, 18.85, -0.35)
	_st_strut(st, Vector3(0.0, 17.65, -2.95), Vector3(0.0, 19.76, -0.35), 0.055, C_HULL_WHITE)

	# Twin White SATCOM Radome Spheres on bridge-roof sponsons (X = +-2.75, Y = 15.65, Z = -3.4)
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 2.75, base_y + 0.55, -3.40), 0.48, 0.56, 1.10, C_PANEL_OFFW, 8)
		_st_sphere(st, Vector3(sx * 2.75, base_y + 1.55, -3.40), 0.86, C_HULL_WHITE, 10, 6)
		# Forward mast EO/IR gimbal ball + twin whip antennas
		_st_cyl(st, Vector3(sx * 2.15, base_y + 2.45, -7.80), 0.03, 0.015, 4.60, C_STEEL_MID, 6)
	# Forward Bridge Roof EO/IR targeting dome (0.0, 14.95, -10.8)
	_st_cyl(st, Vector3(0.0, base_y + 0.25, -10.80), 0.32, 0.28, 0.50, C_STEEL_DARK, 8)
	_st_sphere(st, Vector3(0.0, base_y + 0.72, -10.80), 0.32, C_HULL_WHITE, 8, 5)


static func _build_aft_helideck_structure(st: SurfaceTool) -> void:
	# Open Aft Helideck (Z in [+18.0 .. +39.0], Y = 4.65m):
	# Outward-canted safety perimeter net frames (below deck level Y=4.48 -> zero skid/wheel collision for EC-225!)
	var net_y := MAIN_DECK_Y - 0.14
	for sx: float in [-1.0, 1.0]:
		for nz in range(19, 39, 3):
			var st_s := _sample_hull_station(float(nz))
			var edge_x: float = float(st_s["hb_deck"])
			_st_strut(st, Vector3(sx * edge_x, MAIN_DECK_Y - 0.04, float(nz)), Vector3(sx * (edge_x + 0.85), net_y, float(nz)), 0.045, C_STEEL_MID)
		# Outer perimeter safety rail bar along side net
		var s0 := _sample_hull_station(19.0)
		var s1 := _sample_hull_station(38.5)
		_st_strut(st, Vector3(sx * (float(s0["hb_deck"]) + 0.85), net_y, 19.0), Vector3(sx * (float(s1["hb_deck"]) + 0.85), net_y, 38.5), 0.055, C_STEEL_MID)
	# Stern safety net frame along transom
	for nx: float in [-4.5, -2.25, 0.0, 2.25, 4.5]:
		_st_strut(st, Vector3(nx, MAIN_DECK_Y - 0.04, 41.45), Vector3(nx, net_y, 42.25), 0.045, C_STEEL_MID)
	_st_strut(st, Vector3(-5.4, net_y, 42.25), Vector3(5.4, net_y, 42.25), 0.055, C_STEEL_MID)

	# Flight Deck Officer (FDO) Observation Booth recessed into port aft corner of hangar (X = -4.2, Z = 17.8)
	_st_box(st, Vector3(-4.45, 7.75, 17.65), Vector3(1.55, 1.75, 1.05), C_SUPER_WHITE)
	_st_box(st, Vector3(-4.45, 7.95, 18.20), Vector3(1.30, 0.90, 0.08), C_BOOT_BLACK)


static func _build_exterior_stairs_and_rails(st: SurfaceTool) -> void:
	# Relocated Walkable Port Exterior Stairway #1 (100% clear of boarding gate Z=+-0.50 & 3 liferafts Z=-1.8/-0.5/+1.0!):
	# Main Deck (X=-5.55, Y=4.65, Z=+10.40) -> Upper Deck Catwalk Landing (X=-5.55, Y=8.80, Z=+5.60 -> Z=+1.50)
	var s1_steps: int = 12
	for i: int in range(s1_steps):
		var u: float = float(i) / float(s1_steps - 1)
		var sy: float = lerpf(MAIN_DECK_Y + 0.16, UPPER_DECK_Y - 0.12, u)
		var sz: float = lerpf(10.40, 5.60, u)
		_st_box(st, Vector3(-5.55, sy, sz), Vector3(0.92, 0.08, 0.36), C_STEEL_MID)
	_st_strut(st, Vector3(-6.02, MAIN_DECK_Y + 1.02, 10.50), Vector3(-6.02, UPPER_DECK_Y + 1.02, 5.50), 0.045, C_HULL_WHITE)
	# Port Stair 1 Top Catwalk & Landing Bridge (Z=+5.70 -> +1.45) seamlessly joining onto Upper Deck walkway X=-4.55!
	_st_box(st, Vector3(-5.45, UPPER_DECK_Y - 0.07, 3.60), Vector3(1.22, 0.14, 4.28), C_DECK_GREY)
	_st_box(st, Vector3(-5.25, UPPER_DECK_Y - 0.07, 1.95), Vector3(1.62, 0.14, 1.04), C_DECK_GREY)
	_st_box(st, Vector3(-6.02, UPPER_DECK_Y + 1.00, 3.58), Vector3(0.05, 0.05, 4.26), C_HULL_WHITE)
	_st_box(st, Vector3(-6.02, UPPER_DECK_Y + 0.52, 3.58), Vector3(0.04, 0.04, 4.26), C_STEEL_MID)
	_st_box(st, Vector3(-5.34, UPPER_DECK_Y + 1.00, 1.45), Vector3(1.40, 0.05, 0.05), C_HULL_WHITE)

	# Walkable Upper-to-Bridge Aft Stairway (100% open-air aft of recessed Tier 2 Z=-2.00): Upper Deck (Z=+1.65) -> Bridge Door (Z=-1.75)
	var s2_steps: int = 9
	for i: int in range(s2_steps):
		var u: float = float(i) / float(s2_steps - 1)
		var sy: float = lerpf(UPPER_DECK_Y + 0.14, BRIDGE_FLOOR_Y - 0.10, u)
		var sz: float = lerpf(1.65, -1.75, u)
		_st_box(st, Vector3(0.0, sy, sz), Vector3(1.45, 0.08, 0.34), C_STEEL_MID)
	for sx: float in [-0.76, 0.76]:
		_st_strut(st, Vector3(sx, UPPER_DECK_Y + 1.02, 1.70), Vector3(sx, BRIDGE_FLOOR_Y + 1.02, -1.80), 0.045, C_HULL_WHITE)

	# Upper deck perimeter guardrails (Y=8.80) along port/starboard edges (leaving Stair 1 catwalk entry open at Port Z=[+1.45..+2.32]!)
	_st_box(st, Vector3(-4.65, UPPER_DECK_Y + 1.00, -7.65), Vector3(0.05, 0.05, 18.1), C_HULL_WHITE)
	_st_box(st, Vector3(-4.65, UPPER_DECK_Y + 0.52, -7.65), Vector3(0.04, 0.04, 18.1), C_STEEL_MID)
	_st_box(st, Vector3( 4.65, UPPER_DECK_Y + 1.00, -7.45), Vector3(0.05, 0.05, 19.4), C_HULL_WHITE)
	_st_box(st, Vector3( 4.65, UPPER_DECK_Y + 0.52, -7.45), Vector3(0.04, 0.04, 19.4), C_STEEL_MID)
	# Upper deck aft terrace handrail (Z = +2.32, Y = 8.80)
	_st_box(st, Vector3(-2.65, UPPER_DECK_Y + 1.00, 2.32), Vector3(4.10, 0.05, 0.05), C_HULL_WHITE)
	_st_box(st, Vector3( 2.65, UPPER_DECK_Y + 1.00, 2.32), Vector3(4.10, 0.05, 0.05), C_HULL_WHITE)


# ==============================================================================
# DC 2: VIETNAM COAST GUARD DIAGONAL STRIPES (ORANGE-BLUE-RED) & HELIDECK DECAL
# ==============================================================================

static func _get_livery_mat() -> StandardMaterial3D:
	if _cached_livery_mat != null:
		return _cached_livery_mat
	var img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Top half [Y=0..255]: Vietnam Coast Guard Diagonal Bow Stripes (Orange - Blue - Red)
	# Slanted sharply forward (bottom-left to top-right in UV space)
	var col_orange := Color(0.95, 0.43, 0.09, 1.0)
	var col_blue   := Color(0.08, 0.28, 0.64, 1.0)
	var col_red    := Color(0.84, 0.14, 0.15, 1.0)
	var col_white  := Color(0.97, 0.98, 0.99, 1.0)
	for py: int in range(0, 256):
		var v: float = float(py) / 255.0
		var slant_u: float = 0.24 * (1.0 - v)
		for px: int in range(0, 512):
			var u: float = float(px) / 511.0
			var s: float = u - slant_u
			# Bold wide Orange forward band, crisp white gap, Blue middle band, white gap, Red aft band
			if s >= 0.14 and s <= 0.36:
				img.set_pixel(px, py, col_orange)
			elif s > 0.36 and s < 0.39:
				img.set_pixel(px, py, col_white)
			elif s >= 0.39 and s <= 0.51:
				img.set_pixel(px, py, col_blue)
			elif s > 0.51 and s < 0.54:
				img.set_pixel(px, py, col_white)
			elif s >= 0.54 and s <= 0.64:
				img.set_pixel(px, py, col_red)

	# Bottom half [Y=256..511]: Open Aft Helideck Marking (Yellow Landing Circle + Crisp 'H' + Border)
	var cx: float = 256.0
	var cy: float = 384.0
	var c_hel_y := Color(0.96, 0.80, 0.14, 1.0)
	var c_hel_w := Color(0.95, 0.96, 0.97, 1.0)
	for py: int in range(256, 512):
		for px: int in range(0, 512):
			var dx: float = float(px) - cx
			var dy: float = float(py) - cy
			var r: float = sqrt(dx * dx + dy * dy)
			# Outer white helideck perimeter box [24..488, 272..496]
			var in_border_x: bool = (px >= 28 and px <= 484) and (py >= 274 and py <= 494)
			var on_border: bool = in_border_x and (px <= 36 or px >= 476 or py <= 282 or py >= 486)
			if on_border:
				img.set_pixel(px, py, c_hel_w)
				continue
			# Yellow aiming circle (R = 88..98 px)
			if r >= 86.0 and r <= 98.0:
				img.set_pixel(px, py, c_hel_y)
				continue
			# Crisp yellow 'H' centered at (cx, cy)
			var in_h_left: bool = absf(dx + 32.0) <= 10.0 and absf(dy) <= 46.0
			var in_h_right: bool = absf(dx - 32.0) <= 10.0 and absf(dy) <= 46.0
			var in_h_bar: bool = absf(dx) <= 34.0 and absf(dy) <= 9.0
			if in_h_left or in_h_right or in_h_bar:
				img.set_pixel(px, py, c_hel_y)

	img.generate_mipmaps()
	_cached_livery_tex = ImageTexture.create_from_image(img)

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _cached_livery_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.roughness = 0.68
	mat.metallic = 0.04
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	_cached_livery_mat = mat
	return mat


static func _get_or_build_livery_mesh() -> ArrayMesh:
	if _cached_livery_mesh != null:
		return _cached_livery_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Diagonal Vietnam Coast Guard Stripes conforming smoothly over stealth chine knuckle along both bow flanks (Z in [-33.5 .. -21.5], 2 quads/slice, +0 DC)
	var z_slices: Array[float] = [-33.5, -30.5, -27.5, -24.5, -21.5]
	for si: int in range(z_slices.size() - 1):
		var z0: float = z_slices[si]
		var z1: float = z_slices[si + 1]
		var u0: float = float(si) / float(z_slices.size() - 1)
		var u1: float = float(si + 1) / float(z_slices.size() - 1)
		var st0 := _sample_hull_station(z0)
		var st1 := _sample_hull_station(z1)
		var y0_bot: float = 0.78
		var y0_ch: float = float(st0["deck_y"]) * 0.64
		var y0_top: float = float(st0["deck_y"]) - 0.12
		var y1_bot: float = 0.78
		var y1_ch: float = float(st1["deck_y"]) * 0.64
		var y1_top: float = float(st1["deck_y"]) - 0.12
		var x0_bot: float = float(st0["hb_wl"]) * 1.02 + 0.065
		var x0_ch: float = maxf(float(st0["hb_wl"]), float(st0["hb_deck"])) * 1.018 + 0.065
		var x0_top: float = float(st0["hb_deck"]) * 1.018 + 0.065
		var x1_bot: float = float(st1["hb_wl"]) * 1.02 + 0.065
		var x1_ch: float = maxf(float(st1["hb_wl"]), float(st1["hb_deck"])) * 1.018 + 0.065
		var x1_top: float = float(st1["hb_deck"]) * 1.018 + 0.065
		var v0_ch: float = lerpf(0.48, 0.02, clampf((y0_ch - y0_bot) / maxf(y0_top - y0_bot, 0.01), 0.0, 1.0))
		var v1_ch: float = lerpf(0.48, 0.02, clampf((y1_ch - y1_bot) / maxf(y1_top - y1_bot, 0.01), 0.0, 1.0))

		# Starboard (+X) outward lower + upper chine-conforming quads
		_st_uv_quad(
			st,
			Vector3(x1_bot, y1_bot, z1),
			Vector3(x1_ch,  y1_ch,  z1),
			Vector3(x0_ch,  y0_ch,  z0),
			Vector3(x0_bot, y0_bot, z0),
			Vector2(u1, 0.48), Vector2(u1, v1_ch), Vector2(u0, v0_ch), Vector2(u0, 0.48)
		)
		_st_uv_quad(
			st,
			Vector3(x1_ch,  y1_ch,  z1),
			Vector3(x1_top, y1_top, z1),
			Vector3(x0_top, y0_top, z0),
			Vector3(x0_ch,  y0_ch,  z0),
			Vector2(u1, v1_ch), Vector2(u1, 0.02), Vector2(u0, 0.02), Vector2(u0, v0_ch)
		)
		# Port (-X) outward lower + upper chine-conforming quads
		_st_uv_quad(
			st,
			Vector3(-x0_bot, y0_bot, z0),
			Vector3(-x0_ch,  y0_ch,  z0),
			Vector3(-x1_ch,  y1_ch,  z1),
			Vector3(-x1_bot, y1_bot, z1),
			Vector2(u0, 0.48), Vector2(u0, v0_ch), Vector2(u1, v1_ch), Vector2(u1, 0.48)
		)
		_st_uv_quad(
			st,
			Vector3(-x0_ch,  y0_ch,  z0),
			Vector3(-x0_top, y0_top, z0),
			Vector3(-x1_top, y1_top, z1),
			Vector3(-x1_ch,  y1_ch,  z1),
			Vector2(u0, v0_ch), Vector2(u0, 0.02), Vector2(u1, 0.02), Vector2(u1, v1_ch)
		)

	# 2. Aft Helideck Yellow Circle + 'H' + Perimeter Box lying flush at Y = 4.668m (Z in [+19.0 .. +38.0], X in [-5.8 .. +5.8])
	var hy: float = MAIN_DECK_Y + 0.018
	_st_uv_quad(
		st,
		Vector3(-5.80, hy, 19.00),
		Vector3( 5.80, hy, 19.00),
		Vector3( 5.80, hy, 38.00),
		Vector3(-5.80, hy, 38.00),
		Vector2(0.02, 0.52), Vector2(0.98, 0.52), Vector2(0.98, 0.98), Vector2(0.02, 0.98)
	)

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_livery_mat())
	_cached_livery_mesh = mesh
	return mesh


# ==============================================================================
# DC 3: 360-DEG REVERSE-RAKED PANORAMIC BRIDGE GLASS
# ==============================================================================

static func _get_glass_mat() -> StandardMaterial3D:
	if _cached_glass_mat != null:
		return _cached_glass_mat
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.18, 0.28, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.25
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

	# Forward reverse-raked windshield (-Z face slanted outward at top)
	_st_quad(
		st,
		Vector3(-4.10, y0, -12.36),
		Vector3( 4.10, y0, -12.36),
		Vector3( 4.26, y1, -12.86),
		Vector3(-4.26, y1, -12.86),
		c
	)
	# Starboard & Port panoramic bridge glass (leave open door slot Z in [-8.2 .. -6.8] to walk out onto wings!)
	for sx: float in [-1.0, 1.0]:
		# Forward side glass
		_st_quad(
			st,
			Vector3(sx * 4.18, y0, -12.34),
			Vector3(sx * 4.42, y1, -12.80),
			Vector3(sx * 4.42, y1, -8.28),
			Vector3(sx * 4.18, y0, -8.28),
			c
		)
		# Aft side glass
		_st_quad(
			st,
			Vector3(sx * 4.18, y0, -6.72),
			Vector3(sx * 4.42, y1, -6.72),
			Vector3(sx * 4.42, y1, -2.06),
			Vector3(sx * 4.18, y0, -2.06),
			c
		)
	# Aft bridge panoramic windows (flanking center companionway doorway)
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


# ==============================================================================
# DC 4: EMISSIVE NAVIGATION LIGHTS + HELIDECK PERIMETER LEDS + 3 BRIDGE SCREENS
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

	# International COLREGs Navigation Lights: Port Red & Starboard Green on bridge wingtips + Masthead White + Stern White
	_st_box(st, Vector3(-6.78, BRIDGE_FLOOR_Y + 1.02, -9.35), Vector3(0.18, 0.24, 0.24), c_port_red)
	_st_box(st, Vector3( 6.78, BRIDGE_FLOOR_Y + 1.02, -9.35), Vector3(0.18, 0.24, 0.24), c_stbd_green)
	_st_box(st, Vector3(0.0, 20.15, -5.45), Vector3(0.22, 0.28, 0.22), c_mast_white)
	_st_box(st, Vector3(0.0, 23.62, -4.50), Vector3(0.18, 0.22, 0.18), c_obs_red)
	_st_box(st, Vector3(0.0, 9.58, 17.56), Vector3(0.26, 0.22, 0.18), c_mast_white)
	# Hangar floodlight bars (emissive strips illuminating helideck look at night without OmniLights!)
	_st_box(st, Vector3(-2.45, 9.25, 17.64), Vector3(1.10, 0.14, 0.08), c_mast_white)
	_st_box(st, Vector3( 2.45, 9.25, 17.64), Vector3(1.10, 0.14, 0.08), c_mast_white)

	# Open Aft Helideck Perimeter Night Deck Lights (emissive low-profile deck pods, 0 dynamic lights!)
	for lz: float in [19.2, 23.8, 28.5, 33.2, 37.8]:
		var st_s := _sample_hull_station(lz)
		var ex: float = float(st_s["hb_deck"]) - 0.55
		_st_box(st, Vector3(-ex, MAIN_DECK_Y + 0.06, lz), Vector3(0.16, 0.09, 0.16), c_heli_green)
		_st_box(st, Vector3( ex, MAIN_DECK_Y + 0.06, lz), Vector3(0.16, 0.09, 0.16), c_heli_green)
	for lx: float in [-4.0, -1.4, 1.4, 4.0]:
		_st_box(st, Vector3(lx, MAIN_DECK_Y + 0.06, 39.2), Vector3(0.16, 0.09, 0.16), c_heli_amber)

	# RHIB Davit Control Panel Ready LED
	_st_box(st, Vector3(5.08, MAIN_DECK_Y + 1.24, 4.25), Vector3(0.06, 0.10, 0.12), c_stbd_green)

	# 3 Bridge Console Emissive Screens (Left Radar PPI, Center ECDIS Chart, Right Propulsion/SAR Telemetry)
	var sy: float = BRIDGE_FLOOR_Y + 1.24
	var sz: float = -11.44
	var tilt := Basis.from_euler(Vector3(-0.34, 0.0, 0.0))
	var xf_l := Transform3D(tilt, Vector3(-1.95, sy, sz))
	_st_box_xf(st, xf_l, Vector3(0.0, 0.0, 0.0), Vector3(0.80, 0.42, 0.02), Color(0.05, 0.16, 0.12))
	_st_box_xf(st, xf_l, Vector3(0.0, 0.0, 0.015), Vector3(0.28, 0.28, 0.01), Color(0.18, 0.88, 0.46))
	_st_box_xf(st, xf_l, Vector3(0.0, 0.0, 0.022), Vector3(0.22, 0.22, 0.01), Color(0.05, 0.16, 0.12))
	_st_box_xf(st, xf_l, Vector3(0.05, 0.04, 0.028), Vector3(0.14, 0.02, 0.01), Color(0.42, 1.0, 0.64))
	var xf_c := Transform3D(tilt, Vector3(0.0, sy, sz))
	_st_box_xf(st, xf_c, Vector3(0.0, 0.0, 0.0), Vector3(0.80, 0.42, 0.02), Color(0.06, 0.24, 0.38))
	_st_box_xf(st, xf_c, Vector3(0.0, 0.0, 0.015), Vector3(0.22, 0.14, 0.01), Color(0.30, 0.68, 0.38))
	_st_box_xf(st, xf_c, Vector3(0.0, 0.08, 0.018), Vector3(0.62, 0.03, 0.01), Color(0.98, 0.84, 0.22))
	var xf_r := Transform3D(tilt, Vector3(1.95, sy, sz))
	_st_box_xf(st, xf_r, Vector3(0.0, 0.0, 0.0), Vector3(0.80, 0.42, 0.02), Color(0.06, 0.12, 0.20))
	for bi: int in range(4):
		var bx: float = -0.24 + float(bi) * 0.16
		var bh: float = 0.24 if (bi % 2 == 0) else 0.16
		var bc: Color = Color(0.22, 0.86, 0.98) if bi < 3 else Color(0.98, 0.70, 0.18)
		_st_box_xf(st, xf_r, Vector3(bx, -0.14 + bh * 0.5, 0.015), Vector3(0.10, bh, 0.01), bc)

	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_emissive_mat())
	_cached_emissive_mesh = mesh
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

	# DC 7: Faceted stealth naval gun cupola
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

	# DC 8: Naval gun barrel + stealth thermal sleeve + muzzle brake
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
	# Sleek Bofors/Oto-Melara stealth faceted turret cupola
	_st_tapered_block(st, Vector3(0.0, 0.0, 0.10), Vector2(2.65, 3.30), Vector2(1.90, 2.35), 1.68, C_SUPER_WHITE, C_PANEL_OFFW)
	# Sloped front mantlet shield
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
	# Shrouded naval gun barrel extending along -Z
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
	# Twin-band I-Mast rotating surveillance / navigation bar
	_st_box(st, Vector3(0.0, 0.0, 0.0), Vector3(0.42, 0.36, 0.42), C_STEEL_DARK)
	_st_box(st, Vector3(0.0, 0.18, 0.0), Vector3(3.15, 0.24, 0.22), C_HULL_WHITE)
	_st_box(st, Vector3(0.0, 0.18, -0.12), Vector3(2.95, 0.16, 0.04), C_CSB_ORANGE)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_radar_mesh = mesh
	return mesh


static func _spawn_rhib_davit(parent: Node3D) -> Dictionary:
	# Seaward (+X) Hydraulic Slewing Davit Crane hinged at fixed pedestal top (5.10, 7.35, 8.20):
	# Pulley sheaves at pivot-local (1.15, 4.40, +-2.40):
	# - Stowed (rot.z = 0.0): ship-local (6.25, 11.75, 8.20) -> directly above RHIB_STOWED_LOCAL X=6.25!
	# - Deployed (rot.z = -0.82 rad): ship-local (9.10, 9.51, 8.20) -> directly above RHIB_OUTBOARD_LOCAL (9.10, 7.25, 8.20)!
	var pivot := Node3D.new()
	pivot.name = "OPV_DavitPivot"
	pivot.position = Vector3(5.10, 7.35, 8.20)
	parent.add_child(pivot)

	# Unified 1-DC twin hydraulic slewing davit arms + spreader beam (pedestals are baked into OPV_ExteriorHull)
	var arms_mi := MeshInstance3D.new()
	arms_mi.name = "OPV_DavitArms"
	arms_mi.mesh = _get_or_build_davit_arms_mesh()
	arms_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arms_mi.visibility_range_end = 420.0
	arms_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	pivot.add_child(arms_mi)

	# Strictly vertical lowering/hoisting cables parented to model_root (repositioned to live pulley tip by vessel, hidden when idle -> 0 DC!)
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
	# Twin hydraulic curved arms at local Z = -2.40 (fwd) and +2.40 (aft), pulley head at exact (1.15, 4.40, dz)
	for dz: float in [-2.40, 2.40]:
		_st_cyl(st, Vector3(0.0, 0.0, dz), 0.18, 0.18, 0.36, C_STEEL_DARK, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_strut(st, Vector3(0.0, 0.0, dz), Vector3(0.35, 3.05, dz), 0.14, C_SAFETY_YELLOW)
		_st_strut(st, Vector3(0.35, 3.05, dz), Vector3(1.15, 4.40, dz), 0.13, C_SAFETY_YELLOW)
		_st_cyl(st, Vector3(1.15, 4.40, dz), 0.18, 0.18, 0.24, C_STEEL_DARK, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Longitudinal spreader crossbeam connecting both arms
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
	# Cables hang straight down (-Y) from top origin (0, 0, +-2.40) by 9.20m down to water surface!
	for dz: float in [-2.40, 2.40]:
		_st_cyl(st, Vector3(0.0, -4.60, dz), 0.036, 0.036, 9.20, C_STEEL_DARK, 6)
	var mesh: ArrayMesh = st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_hull_mat())
	_cached_davit_cables_mesh = mesh
	return mesh


# ==============================================================================
# DC 13-15: CRISP LABEL3D HULL & STERN MARKINGS (visibility_range_end = 180.0)
# ==============================================================================

static func _spawn_hull_label3ds(parent: Node3D) -> void:
	# Position hull labels along the straight parallel midbody (Z = -6.5, sampling -11.5 .. -1.5) cleanly proud of chine knuckle!
	var s_fwd := _sample_hull_station(-11.5)
	var s_mid := _sample_hull_station(-6.5)
	var s_aft := _sample_hull_station(-1.5)
	var x_fwd_c: float = float(s_fwd["hb_deck"]) * 1.015
	var x_mid_c: float = float(s_mid["hb_deck"]) * 1.015
	var x_aft_c: float = float(s_aft["hb_deck"]) * 1.015
	var x_label: float = maxf(x_mid_c, maxf(x_fwd_c, x_aft_c)) + 0.16
	var flare_rad: float = atan2(x_aft_c - x_fwd_c, 10.0)

	# 1. Port Flank (-X): "8005   VIETNAM COAST GUARD"
	var lbl_port := _make_hull_label("8005   VIETNAM COAST GUARD", 92, 0.0115)
	lbl_port.name = "OPV_PortHullLabel"
	lbl_port.position = Vector3(-x_label, 2.95, -6.5)
	lbl_port.rotation = Vector3(0.0, -PI * 0.5 - flare_rad, 0.0)
	parent.add_child(lbl_port)

	# 2. Starboard Flank (+X): "VIETNAM COAST GUARD   8005"
	var lbl_stbd := _make_hull_label("VIETNAM COAST GUARD   8005", 92, 0.0115)
	lbl_stbd.name = "OPV_StbdHullLabel"
	lbl_stbd.position = Vector3(x_label, 2.95, -6.5)
	lbl_stbd.rotation = Vector3(0.0, PI * 0.5 + flare_rad, 0.0)
	parent.add_child(lbl_stbd)

	# 3. Stern Transom (+Z): "CSB 8005\nVIETNAM COAST GUARD"
	var lbl_stern := _make_hull_label("CSB 8005\nVIETNAM COAST GUARD", 76, 0.0085)
	lbl_stern.name = "OPV_SternLabel"
	lbl_stern.position = Vector3(0.0, 2.95, 41.60)
	lbl_stern.rotation = Vector3(0.0, 0.0, 0.0)
	parent.add_child(lbl_stern)


static func _make_hull_label(text: String, font_size: int, pixel_size: float) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text
	lbl.font_size = font_size
	lbl.pixel_size = pixel_size
	lbl.modulate = Color(0.06, 0.18, 0.42)
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.96, 0.97, 0.99)
	lbl.shaded = false
	lbl.double_sided = false
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.visibility_range_end = 180.0
	lbl.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	return lbl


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
# 4 ANIMATED VIETNAM COAST GUARD CREW NPCS (HumanoidRigHelper, cast_shadow=OFF)
# ==============================================================================

static func _spawn_coast_guard_crew(deck_parent: Node3D) -> Array[Dictionary]:
	var crew_list: Array[Dictionary] = []
	var c_csb_blue := Color(0.14, 0.34, 0.64)
	var c_navy_tr  := Color(0.08, 0.14, 0.28)
	var c_gold     := Color(0.92, 0.76, 0.22)
	var c_kepi_w   := Color(0.95, 0.96, 0.98)
	var c_sar_org  := Color(0.96, 0.44, 0.10)

	var specs: Array[Dictionary] = [
		{
			"role": "helmsman",
			"pos": Vector3(0.0, BRIDGE_FLOOR_Y, -10.25),
			"yaw": 0.0,
			"seated": false,
			"init_pose": "steer_wheel",
			"prop": "none",
			"appearance": {
				"face_style": "male_medium",
				"skin_tone": "medium",
				"shirt": c_csb_blue,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "coast_guard",
				"gear": "officer_k08",
				"hat": "peaked_cap",
				"hat_color": c_kepi_w,
			},
		},
		{
			"role": "radar_operator",
			"pos": Vector3(-2.15, BRIDGE_FLOOR_Y, -9.85),
			"yaw": 0.0,
			"seated": true,
			"init_pose": "type_radar",
			"prop": "none",
			"appearance": {
				"face_style": "male_fair",
				"skin_tone": "fair",
				"shirt": c_csb_blue,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "coast_guard",
				"gear": "officer_k08",
				"hat": "peaked_cap",
				"hat_color": c_kepi_w,
			},
		},
		{
			"role": "rescue_watch",
			"pos": Vector3(5.65, MAIN_DECK_Y, 3.20),
			"yaw": -PI * 0.45,
			"seated": false,
			"init_pose": "binoculars_look",
			"prop": "binoculars",
			"appearance": {
				"face_style": "male_tanned",
				"skin_tone": "tanned",
				"shirt": c_sar_org,
				"trousers": c_navy_tr,
				"accent": Color(0.96, 0.88, 0.24),
				"short_sleeves": false,
				"uniform_style": "coast_guard",
				"gear": "none",
				"hat": "field_cap",
				"hat_color": Color(0.10, 0.24, 0.48),
			},
		},
		{
			"role": "deck_medic",
			"pos": Vector3(-4.85, MAIN_DECK_Y, 19.60),
			"yaw": PI + 0.42,
			"seated": false,
			"init_pose": "idle",
			"prop": "stethoscope",
			"appearance": {
				"face_style": "male_medium",
				"skin_tone": "medium",
				"shirt": Color(0.95, 0.96, 0.97),
				"trousers": c_navy_tr,
				"accent": Color(0.84, 0.16, 0.16),
				"short_sleeves": false,
				"uniform_style": "medical_blouse",
				"gear": "medical_coat",
				"hat": "none",
			},
		},
	]

	for sp: Dictionary in specs:
		var role_id: String = str(sp["role"])
		var npc_node := Node3D.new()
		npc_node.name = "OPVCrew_%s" % role_id
		npc_node.position = sp["pos"] as Vector3
		var base_yaw: float = float(sp["yaw"])
		npc_node.rotation.y = base_yaw
		deck_parent.add_child(npc_node)

		var rig: Dictionary = HumanoidRigHelper.build_character_rig(npc_node, false, "male_adult")
		if not rig.is_empty():
			HumanoidRigHelper.apply_appearance(rig, sp["appearance"] as Dictionary)
			var prop_kind: String = str(sp["prop"])
			if prop_kind != "none":
				HumanoidRigHelper.set_prop(rig, prop_kind)
			var is_seated: bool = bool(sp["seated"])
			HumanoidRigHelper.apply_pose(
				rig,
				str(sp["init_pose"]),
				0.0,
				0.0,
				1.0,
				0.0,
				0.0,
				0.0,
				0.0,
				0.525 if is_seated else 0.46
			)
			_set_vis_range_recursive(npc_node, 75.0)
		crew_list.append({
			"role": role_id,
			"rig": rig,
			"node": npc_node,
			"base_yaw": base_yaw,
			"seated": bool(sp["seated"]),
		})

	return crew_list


static func _set_vis_range_recursive(node: Node, max_dist: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.visibility_range_end = max_dist
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	for c: Node in node.get_children():
		_set_vis_range_recursive(c, max_dist)


# ==============================================================================
# LAYER-1 WALKABLE COLLIDERS (DECKS, BRIDGE, STAIRS & OPEN AFT HELIDECK)
# ==============================================================================

static func _build_walkable_colliders(parent: Node3D) -> void:
	var sb := AnimatableBody3D.new()
	sb.name = "OPV1800DeckColliders"
	sb.sync_to_physics = false
	sb.collision_layer = 1
	sb.collision_mask = 0
	parent.add_child(sb)

	# 1. Open Aft Helideck solid landing platform (Z in [+17.5 .. +41.2], top exact at Y = 4.65m for EC-225!)
	_add_col_box(sb, Vector3(0.0, MAIN_DECK_Y - 0.25, 29.35), Vector3(12.20, 0.50, 23.70))
	# 2. Main Deck side walkways & amidships hull slab (Z in [-19.0 .. +17.5], top at Y = 4.65m)
	_add_col_box(sb, Vector3(0.0, MAIN_DECK_Y - 0.25, -0.75), Vector3(13.20, 0.50, 36.50))
	# 3. Raised Sea Axe Foredeck (Z in [-39.5 .. -19.0], gentle sheer slope average top Y = 5.10m)
	_add_col_box(sb, Vector3(0.0, 4.86, -29.25), Vector3(6.80, 0.48, 20.50), Vector3(0.025, 0.0, 0.0))
	# 4. Superstructure core solid wall collider (prevents walking through enclosed hangar/cabins)
	_add_col_box(sb, Vector3(0.0, 7.05, 10.35), Vector3(8.80, 4.70, 14.20))
	_add_col_box(sb, Vector3(0.0, 6.72, -7.50), Vector3(9.40, 4.10, 19.40))
	# 5. Upper Deck platform (Y = 8.80, Z in [-17.20..+2.30]) + Relocated Port Stair 1 Catwalk Landing (Z=+1.45..+5.70) + Tier 2 Core Wall
	_add_col_box(sb, Vector3(0.0, UPPER_DECK_Y - 0.20, -7.45), Vector3(9.30, 0.40, 19.50))
	_add_col_box(sb, Vector3(-5.45, UPPER_DECK_Y - 0.12, 3.60), Vector3(1.25, 0.24, 4.30))
	_add_col_box(sb, Vector3(-5.25, UPPER_DECK_Y - 0.12, 1.95), Vector3(1.68, 0.24, 1.15))
	_add_col_box(sb, Vector3(0.0, 10.10, -7.30), Vector3(6.30, 2.50, 10.50))
	# 6. 360 Panoramic Bridge Floor + Wings (Y = 11.40)
	_add_col_box(sb, Vector3(0.0, BRIDGE_FLOOR_Y - 0.16, -7.30), Vector3(8.50, 0.32, 10.40))
	_add_col_box(sb, Vector3(-5.50, BRIDGE_FLOOR_Y - 0.16, -7.90), Vector3(2.55, 0.32, 3.40))
	_add_col_box(sb, Vector3( 5.50, BRIDGE_FLOOR_Y - 0.16, -7.90), Vector3(2.55, 0.32, 3.40))
	# 7. Exterior Stair Ramps (Relocated Port Main Z=+10.40 -> Upper Z=+5.60 & Upper -> Bridge)
	_add_col_box(sb, Vector3(-5.55, 6.72, 8.00), Vector3(0.95, 0.20, 6.45), Vector3(0.713, 0.0, 0.0))
	_add_col_box(sb, Vector3(0.0, 10.10, -0.05), Vector3(1.50, 0.20, 4.30), Vector3(0.65, 0.0, 0.0))


static func _add_col_box(sb: CollisionObject3D, pos: Vector3, size: Vector3, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	cs.rotation = rot_euler
	sb.add_child(cs)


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

	# 4 taut mooring hawsers synced to Finger Pier 3 West bollards (Z = 26.0, 47.5, 67.5, 88.5)
	var rope_pairs: Array = [
		[Vector3(ship_berth_pos.x + dir_to_pier * 5.90, ship_berth_pos.y + 4.78, ship_berth_pos.z - 28.0), Vector3(bollard_x, bollard_y, 26.0)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.55, ship_berth_pos.y + 4.82, ship_berth_pos.z - 11.5), Vector3(bollard_x, bollard_y, 47.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.55, ship_berth_pos.y + 4.82, ship_berth_pos.z + 11.5), Vector3(bollard_x, bollard_y, 67.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 4.40, ship_berth_pos.y + 5.20, ship_berth_pos.z + 27.0), Vector3(bollard_x, bollard_y, 88.5)],
	]
	for pair: Array in rope_pairs:
		_st_strut(st, pair[0] as Vector3, pair[1] as Vector3, 0.058, c_rope)

	# Walkable boarding gangway connecting Pier 3 West edge (X=210.0, Y=2.85) to Port Main Deck gate (X=206.1, Y=4.65)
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
	# +Z aft, -Z fwd, +X stbd, -X port, +Y roof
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
	# Sloped front face facing -Z/+Y
	_st_quad(st, bf_r, ta_r, ta_l, bf_l, col)
	# Starboard & Port clean outward triangular side cheeks (0 degenerate triangles)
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
