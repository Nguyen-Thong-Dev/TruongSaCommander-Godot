extends RefCounted
class_name HQ179ModelBuilder

## V7.2.0 Wave 4 - Flagship Guided-Missile Frigate HQ-179 Dinh Tien Hoang (Project 22350 Admiral Gorshkov-class)
## Specifications: Length 135.0m (bow -Z = -67.5, stern +Z = +67.5), Beam 16.4m (half-beam 8.2m), Draft -4.50m.
## Exterior Architecture (authentic Project 22350 stealth frigate):
## - 22-station faceted stealth tumblehome hull in matte Vietnam People's Navy battleship grey (0.42, 0.46, 0.50),
##   dark-charcoal boot-top, red-oxide underwater hull, sharp raked stealth bow with Zarya-M bulbous bow sonar dome.
## - Single 1024x512 RGBA8 procedural livery atlas (2.66 MB VRAM with mipmaps): bold white pennant "179" on port &
##   starboard stealth bow sides, crisp "HQ-179 ĐINH TIÊN HOÀNG" stern transom lettering, Vietnam naval star/crest
##   emblems, and yellow "H" + aiming circle + white landing grid on stern helideck (z = +48..+66m).
## - Iconic Project 22350 Integrated Pyramidal Radar Mast with 4 angled greyish-bronze 5P-20K Poliment AESA planar
##   arrays, topped by rotating 5P-27 Furke-4 dome, plus Monolit-34K1 stealth radome & 5P-10 Puma fire-control radar
##   above the reverse-raked anti-glare glass bridge.
## - Articulated Weapons & Bays:
##   * Faceted bow A-192M 130mm naval gun (Gun130TurretPivot + Gun130BarrelPivot + Gun130Muzzle).
##   * Flush VLS deck: 2x8 = 16 UKSK 3S14 cells (1 MultiMeshInstance3D, 1 DC) + 4x8 = 32 3K96 Poliment-Redut cells
##     (1 MultiMeshInstance3D, 1 DC) animated with zero-alloc set_vls_lid_angle().
##   * Twin Palash / Broadsword CIWS mounts flanking aft hangar roof (CiwsPortPivot, CiwsStbdPivot).
##   * Twin 4-tube Paket-NK 324mm midship torpedo bays with flush hull shutters (TorpDoorPort, TorpDoorStbd).
##   * Port stealth boat bay alcove with flush hull shutter (BoatBayDoorPort) & davit rail (BoatDavitPivot).
##   * Enclosed aft helicopter hangar (z = +34..+47.5m) with rolling shutter door (HangarDoorPivot) onto stern helideck.
##   * Twin 5-blade bronze propellers & twin rudders in UnderwaterDriveGroup (visibility_range_end = 65.0).
##   * Visible bridge interior through anti-glare glass with wraparound console, HelmWheel, EotLeverL, EotLeverR.
##   * Hardware ArrayOccluder3D inside hull/superstructure for Metal occlusion culling.
##
## Metal iOS 30 FPS Guardrails:
## - Strictly <= 32 Draw Calls (21 DC above-water close-up, 25 DC peak with underwater drive, ~15 DC > 70m).
## - 0 dynamic OmniLight3D / SpotLight3D outdoors; all nav/helideck/console glows are unshaded/emissive.
## - cast_shadow = SHADOW_CASTING_SETTING_OFF on all vessel meshes; matte PBR reusing naval_steel_normal.png (+0 VRAM).
## - Clean static RefCounted resource caching (0 ObjectDB leaks), zero Unicode emojis or non-ASCII arrows.

const SHIP_LENGTH: float = 135.0
const SHIP_BEAM: float = 16.4
const HALF_BEAM: float = 8.2
const DRAFT_Y: float = -4.50
const MAIN_DECK_Y: float = 5.40
const HELIDECK_Y: float = 5.40
const HELIDECK_PAD_LOCAL := Vector3(0.0, 5.44, 57.0)
const HANGAR_STOW_LOCAL := Vector3(0.0, 5.44, 40.5)
const BOAT_BAY_STOW_LOCAL := Vector3(-6.40, 5.65, 16.0)
const BOAT_OUTBOARD_LOCAL := Vector3(-11.40, 5.55, 16.0)
const BRIDGE_CAM_LOCAL := Vector3(0.0, 14.28, -9.95)

# Weapon & bay local coordinates
const GUN130_BASE_LOCAL := Vector3(0.0, 5.46, -48.50)
const FURKE_MAST_LOCAL := Vector3(0.0, 30.85, -0.50)
const FLAG_MAST_LOCAL := Vector3(0.0, 26.20, 22.80)
const CIWS_PORT_LOCAL := Vector3(-4.45, 11.46, 35.80)
const CIWS_STBD_LOCAL := Vector3( 4.45, 11.46, 35.80)
const TORP_TUBE_PORT_LOCAL := Vector3(-7.48, 4.02, 25.50)
const TORP_TUBE_STBD_LOCAL := Vector3( 7.48, 4.02, 25.50)
const HANGAR_DOOR_HINGE_LOCAL := Vector3(0.0, 10.72, 47.42)
const HANGAR_DOOR_OPEN_SCALE_Y: float = 0.04
const BOAT_BAY_DOOR_HINGE_LOCAL := Vector3(-7.32, 9.35, 16.00)
const BOAT_DAVIT_PIVOT_LOCAL := Vector3(-5.60, 9.05, 16.00)

# VLS lid dimensions (hinged along local z = 0, extending toward +Z so Basis(RIGHT, -open_rad) lifts +Y!)
const UKSK_LID_W: float = 1.44
const UKSK_LID_L: float = 1.56
const UKSK_LID_H: float = 0.14
const REDUT_LID_W: float = 0.78
const REDUT_LID_L: float = 1.02
const REDUT_LID_H: float = 0.11

# Cached static RefCounted meshes, materials & textures (0 runtime rebuild bloat, 0 leaks)
static var _cached_hull_mesh: ArrayMesh = null
static var _cached_livery_mesh: ArrayMesh = null
static var _cached_bridge_int_mesh: ArrayMesh = null
static var _cached_glass_mesh: ArrayMesh = null
static var _cached_emissive_mesh: ArrayMesh = null
static var _cached_furke_mesh: ArrayMesh = null
static var _cached_gun130_cupola_mesh: ArrayMesh = null
static var _cached_gun130_barrel_mesh: ArrayMesh = null
static var _cached_uksk_lid_mesh: ArrayMesh = null
static var _cached_redut_lid_mesh: ArrayMesh = null
static var _cached_ciws_mesh: ArrayMesh = null
static var _cached_torp_door_port_mesh: ArrayMesh = null
static var _cached_torp_door_stbd_mesh: ArrayMesh = null
static var _cached_boat_door_mesh: ArrayMesh = null
static var _cached_boat_davit_mesh: ArrayMesh = null
static var _cached_hangar_door_mesh: ArrayMesh = null
static var _cached_prop_mesh: ArrayMesh = null
static var _cached_rudder_mesh: ArrayMesh = null
static var _cached_wheel_mesh: ArrayMesh = null
static var _cached_eot_lever_mesh: ArrayMesh = null
static var _cached_sea_ladder_mesh: ArrayMesh = null
static var _cached_occluder: ArrayOccluder3D = null

static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_livery_mat: StandardMaterial3D = null
static var _cached_interior_mat: StandardMaterial3D = null
static var _cached_glass_mat: StandardMaterial3D = null
static var _cached_emissive_mat: StandardMaterial3D = null
static var _cached_metal_mat: StandardMaterial3D = null
static var _cached_bronze_mat: StandardMaterial3D = null
static var _cached_livery_tex: ImageTexture = null


# ==============================================================================
# SHARED MATTE PBR MATERIALS (Metal iOS 30 FPS, Reusing naval_steel_normal.png)
# ==============================================================================

static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.78
	m.metallic = 0.12
	m.metallic_specular = 0.21
	var nrm: Texture2D = WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.26
		m.uv1_scale = Vector3(0.22, 0.22, 0.22)
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 4.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_hull_mat = m
	return m


static func _get_livery_mat() -> StandardMaterial3D:
	if _cached_livery_mat != null:
		return _cached_livery_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = _get_or_build_livery_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.42
	m.roughness = 0.76
	m.metallic = 0.06
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_livery_mat = m
	return m


static func _get_interior_mat() -> StandardMaterial3D:
	if _cached_interior_mat != null:
		return _cached_interior_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.80
	m.metallic = 0.08
	m.metallic_specular = 0.19
	_cached_interior_mat = m
	return m


static func _get_glass_mat() -> StandardMaterial3D:
	if _cached_glass_mat != null:
		return _cached_glass_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 1
	m.roughness = 0.14
	m.metallic = 0.12
	m.metallic_specular = 0.44
	_cached_glass_mat = m
	return m


static func _get_emissive_mat() -> StandardMaterial3D:
	if _cached_emissive_mat != null:
		return _cached_emissive_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cached_emissive_mat = m
	return m


static func _get_metal_mat() -> StandardMaterial3D:
	if _cached_metal_mat != null:
		return _cached_metal_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.74
	m.metallic = 0.18
	m.metallic_specular = 0.22
	_cached_metal_mat = m
	return m


static func _get_bronze_mat() -> StandardMaterial3D:
	if _cached_bronze_mat != null:
		return _cached_bronze_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.72
	m.metallic = 0.46
	m.metallic_specular = 0.24
	_cached_bronze_mat = m
	return m


# ==============================================================================
# PUBLIC STATIC HELPER: ZERO-ALLOC VLS LID HINGE ANIMATION (16 UKSK / 32 REDUT)
# ==============================================================================

static func set_vls_lid_angle(
	mm_inst: MultiMeshInstance3D,
	base_xforms: Array[Transform3D],
	cell_idx: int,
	open_rad: float
) -> void:
	if mm_inst == null or mm_inst.multimesh == null:
		return
	if cell_idx < 0 or cell_idx >= base_xforms.size() or cell_idx >= mm_inst.multimesh.instance_count:
		return
	var base_xf: Transform3D = base_xforms[cell_idx]
	var xf := Transform3D(base_xf.basis * Basis(Vector3.RIGHT, -open_rad), base_xf.origin)
	mm_inst.multimesh.set_instance_transform(cell_idx, xf)


# ==============================================================================
# PUBLIC BUILDER API: COMPLETE HQ-179 PROJECT 22350 FRIGATE (<= 25 DC MAX)
# ==============================================================================

static func build_hq179_vessel(parent: Node3D) -> Dictionary:
	var visual_root := Node3D.new()
	visual_root.name = "HQ179_VisualRoot"
	visual_root.set_meta("no_batch", true)
	if parent != null:
		parent.add_child(visual_root)

	# 1. Main Stealth Tumblehome Hull, Zarya-M Bow Dome, Superstructure, Pyramidal Mast, Hangar & Nets (1 DC)
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "HQ179_ExteriorHull"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 4200.0
	hull_mi.visibility_range_end_margin = 240.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	visual_root.add_child(hull_mi)

	# 2. Procedural 1024x512 Livery Atlas: "179" Bow Pennant, "HQ-179 ĐINH TIÊN HOÀNG" Stern, Naval Star & Helideck H (1 DC)
	var livery_mi := MeshInstance3D.new()
	livery_mi.name = "HQ179_LiveryDecals"
	livery_mi.mesh = _get_or_build_livery_mesh()
	livery_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	livery_mi.visibility_range_end = 1800.0
	visual_root.add_child(livery_mi)

	# 3. Visible Bridge Interior (Console, Chairs, Bulkheads, Overhead Hood; culled > 72m -> 0 DC far!) (1 DC)
	var bridge_int_mi := MeshInstance3D.new()
	bridge_int_mi.name = "HQ179_BridgeInterior"
	bridge_int_mi.mesh = _get_or_build_bridge_interior_mesh()
	bridge_int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bridge_int_mi.visibility_range_end = 72.0
	visual_root.add_child(bridge_int_mi)

	# 4. Reverse-Raked Anti-Glare Stealth Bridge Glass & Hangar Flight-Control Window (1 DC)
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "HQ179_BridgeGlass"
	glass_mi.set_meta("no_batch", true)
	glass_mi.mesh = _get_or_build_glass_mesh()
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_mi.visibility_range_end = 680.0
	visual_root.add_child(glass_mi)

	# 5. Unshaded Emissive Nav Lights, Mast Obstruction Lamps, Helideck Landing Grid & Bridge Console MFDs (1 DC, 0 dynamic lights!)
	var emissive_mi := MeshInstance3D.new()
	emissive_mi.name = "HQ179_EmissiveLights"
	emissive_mi.mesh = _get_or_build_emissive_mesh()
	emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emissive_mi.visibility_range_end = 950.0
	visual_root.add_child(emissive_mi)

	# 6. Waving Vietnam National Flag on Aft Mast (1 DC)
	var flag_pivot := Node3D.new()
	flag_pivot.name = "FlagPivot"
	flag_pivot.position = FLAG_MAST_LOCAL
	visual_root.add_child(flag_pivot)
	var flag_mi: MeshInstance3D = WorldBuilderUtils.add_vietnam_flag(flag_pivot, Vector3(0.0, 0.0, 1.42), 2.85, 1.90, false)
	flag_mi.name = "HQ179_VietnamFlag"
	flag_mi.rotation.y = -PI * 0.5
	flag_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag_mi.visibility_range_end = 620.0

	# 7. Rotating 5P-27 Furke-4 Radar Dome atop Integrated Pyramidal Mast (1 DC)
	var furke_radar_pivot := Node3D.new()
	furke_radar_pivot.name = "FurkeRadarPivot"
	furke_radar_pivot.position = FURKE_MAST_LOCAL
	visual_root.add_child(furke_radar_pivot)
	var furke_mi := MeshInstance3D.new()
	furke_mi.name = "FurkeRadarMesh"
	furke_mi.mesh = _get_or_build_furke_mesh()
	furke_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	furke_mi.visibility_range_end = 1600.0
	furke_radar_pivot.add_child(furke_mi)

	# 8. Bow Stealth Faceted A-192M 130mm Naval Gun (2 DC: Cupola + 6.8m Barrel)
	var gun130_turret_pivot := Node3D.new()
	gun130_turret_pivot.name = "Gun130TurretPivot"
	gun130_turret_pivot.position = GUN130_BASE_LOCAL
	visual_root.add_child(gun130_turret_pivot)

	var gun_cupola_mi := MeshInstance3D.new()
	gun_cupola_mi.name = "Gun130CupolaMesh"
	gun_cupola_mi.mesh = _get_or_build_gun130_cupola_mesh()
	gun_cupola_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gun_cupola_mi.visibility_range_end = 1200.0
	gun130_turret_pivot.add_child(gun_cupola_mi)

	var gun130_barrel_pivot := Node3D.new()
	gun130_barrel_pivot.name = "Gun130BarrelPivot"
	gun130_barrel_pivot.position = Vector3(0.0, 1.38, -1.70)
	gun130_turret_pivot.add_child(gun130_barrel_pivot)

	var gun_barrel_mi := MeshInstance3D.new()
	gun_barrel_mi.name = "Gun130BarrelMesh"
	gun_barrel_mi.mesh = _get_or_build_gun130_barrel_mesh()
	gun_barrel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gun_barrel_mi.visibility_range_end = 1200.0
	gun130_barrel_pivot.add_child(gun_barrel_mi)

	var gun130_muzzle := Node3D.new()
	gun130_muzzle.name = "Gun130Muzzle"
	gun130_muzzle.position = Vector3(0.0, 0.0, -6.85)
	gun130_barrel_pivot.add_child(gun130_muzzle)

	# 9. Forward VLS Deck: 16 UKSK 3S14 Cells (1 MultiMeshInstance3D = 1 DC)
	var uksk_data: Dictionary = _build_uksk_vls_multimesh(visual_root)
	var uksk_lids_mm: MultiMeshInstance3D = uksk_data["mm"] as MultiMeshInstance3D
	var uksk_lid_base_xforms: Array[Transform3D] = uksk_data["base_xforms"] as Array[Transform3D]
	var uksk_cell_origins: Array[Vector3] = uksk_data["origins"] as Array[Vector3]

	# 10. Forward VLS Deck: 32 3K96 Poliment-Redut SAM Cells (1 MultiMeshInstance3D = 1 DC)
	var redut_data: Dictionary = _build_redut_vls_multimesh(visual_root)
	var redut_lids_mm: MultiMeshInstance3D = redut_data["mm"] as MultiMeshInstance3D
	var redut_lid_base_xforms: Array[Transform3D] = redut_data["base_xforms"] as Array[Transform3D]
	var redut_cell_origins: Array[Vector3] = redut_data["origins"] as Array[Vector3]

	# 11. Twin Palash / Broadsword CIWS Stealth Gun-Missile Mounts flanking Aft Hangar Roof (2 DC)
	var ciws_port_pivot := Node3D.new()
	ciws_port_pivot.name = "CiwsPortPivot"
	ciws_port_pivot.position = CIWS_PORT_LOCAL
	visual_root.add_child(ciws_port_pivot)
	var ciws_port_mi := MeshInstance3D.new()
	ciws_port_mi.name = "CiwsPortMesh"
	ciws_port_mi.mesh = _get_or_build_ciws_mesh()
	ciws_port_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ciws_port_mi.visibility_range_end = 620.0
	ciws_port_pivot.add_child(ciws_port_mi)
	var ciws_port_muzzle := Node3D.new()
	ciws_port_muzzle.name = "CiwsPortMuzzle"
	ciws_port_muzzle.position = Vector3(0.0, 1.02, -2.18)
	ciws_port_pivot.add_child(ciws_port_muzzle)

	var ciws_stbd_pivot := Node3D.new()
	ciws_stbd_pivot.name = "CiwsStbdPivot"
	ciws_stbd_pivot.position = CIWS_STBD_LOCAL
	visual_root.add_child(ciws_stbd_pivot)
	var ciws_stbd_mi := MeshInstance3D.new()
	ciws_stbd_mi.name = "CiwsStbdMesh"
	ciws_stbd_mi.mesh = _get_or_build_ciws_mesh()
	ciws_stbd_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ciws_stbd_mi.visibility_range_end = 620.0
	ciws_stbd_pivot.add_child(ciws_stbd_mi)
	var ciws_stbd_muzzle := Node3D.new()
	ciws_stbd_muzzle.name = "CiwsStbdMuzzle"
	ciws_stbd_muzzle.position = Vector3(0.0, 1.02, -2.18)
	ciws_stbd_pivot.add_child(ciws_stbd_muzzle)

	# 12. Twin 2x4 Paket-NK 324mm Midship Torpedo Bay Flush Hull Shutters (2 DC)
	var torp_door_port := Node3D.new()
	torp_door_port.name = "TorpDoorPort"
	torp_door_port.position = Vector3(-7.58, 4.92, 25.50)
	visual_root.add_child(torp_door_port)
	var tdp_mi := MeshInstance3D.new()
	tdp_mi.name = "TorpDoorPortMesh"
	tdp_mi.mesh = _get_or_build_torp_door_mesh(-1.0)
	tdp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tdp_mi.visibility_range_end = 380.0
	torp_door_port.add_child(tdp_mi)

	var torp_door_stbd := Node3D.new()
	torp_door_stbd.name = "TorpDoorStbd"
	torp_door_stbd.position = Vector3(7.58, 4.92, 25.50)
	visual_root.add_child(torp_door_stbd)
	var tds_mi := MeshInstance3D.new()
	tds_mi.name = "TorpDoorStbdMesh"
	tds_mi.mesh = _get_or_build_torp_door_mesh(1.0)
	tds_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tds_mi.visibility_range_end = 380.0
	torp_door_stbd.add_child(tds_mi)

	# 13. Port Stealth Boat Bay Flush Hull Shutter & Overhead Launch Davit Rail (2 DC)
	var boat_bay_door_port := Node3D.new()
	boat_bay_door_port.name = "BoatBayDoorPort"
	boat_bay_door_port.position = BOAT_BAY_DOOR_HINGE_LOCAL
	visual_root.add_child(boat_bay_door_port)
	var bbd_mi := MeshInstance3D.new()
	bbd_mi.name = "BoatBayDoorPortMesh"
	bbd_mi.mesh = _get_or_build_boat_door_mesh()
	bbd_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bbd_mi.visibility_range_end = 440.0
	boat_bay_door_port.add_child(bbd_mi)

	var boat_davit_pivot := Node3D.new()
	boat_davit_pivot.name = "BoatDavitPivot"
	boat_davit_pivot.position = BOAT_DAVIT_PIVOT_LOCAL
	visual_root.add_child(boat_davit_pivot)
	var bdav_mi := MeshInstance3D.new()
	bdav_mi.name = "BoatDavitMesh"
	bdav_mi.mesh = _get_or_build_boat_davit_mesh()
	bdav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bdav_mi.visibility_range_end = 360.0
	boat_davit_pivot.add_child(bdav_mi)

	# 14. Enclosed Aft Helicopter Hangar Rolling Shutter Door (1 DC, pivoted at top lintel Y = 10.72 -> >= 10.35m clearance!)
	var hangar_door_pivot := Node3D.new()
	hangar_door_pivot.name = "HangarDoorPivot"
	hangar_door_pivot.position = HANGAR_DOOR_HINGE_LOCAL
	visual_root.add_child(hangar_door_pivot)
	var hd_mi := MeshInstance3D.new()
	hd_mi.name = "HangarDoorMesh"
	hd_mi.mesh = _get_or_build_hangar_door_mesh()
	hd_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hd_mi.visibility_range_end = 560.0
	hangar_door_pivot.add_child(hd_mi)

	# 15. Animated 1st-Person Bridge Controls: HelmWheel, EotLeverL, EotLeverR (3 DC, culled > 55m)
	var helm_wheel := Node3D.new()
	helm_wheel.name = "HelmWheel"
	helm_wheel.position = Vector3(0.0, 13.78, -10.66)
	helm_wheel.rotation.x = 0.36
	visual_root.add_child(helm_wheel)
	var wheel_mi := MeshInstance3D.new()
	wheel_mi.name = "HelmWheelMesh"
	wheel_mi.mesh = _get_or_build_wheel_mesh()
	wheel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel_mi.visibility_range_end = 55.0
	helm_wheel.add_child(wheel_mi)

	var eot_lever_l := Node3D.new()
	eot_lever_l.name = "EotLeverL"
	eot_lever_l.position = Vector3(0.54, 13.69, -10.76)
	visual_root.add_child(eot_lever_l)
	var eot_l_mi := MeshInstance3D.new()
	eot_l_mi.name = "EotLeverLMesh"
	eot_l_mi.mesh = _get_or_build_eot_lever_mesh()
	eot_l_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eot_l_mi.visibility_range_end = 55.0
	eot_lever_l.add_child(eot_l_mi)

	var eot_lever_r := Node3D.new()
	eot_lever_r.name = "EotLeverR"
	eot_lever_r.position = Vector3(0.68, 13.69, -10.76)
	visual_root.add_child(eot_lever_r)
	var eot_r_mi := MeshInstance3D.new()
	eot_r_mi.name = "EotLeverRMesh"
	eot_r_mi.mesh = _get_or_build_eot_lever_mesh()
	eot_r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eot_r_mi.visibility_range_end = 55.0
	eot_lever_r.add_child(eot_r_mi)

	# 16. Underwater Drive Group: Twin 5-Blade Bronze Propellers & Twin Rudders (4 DC only < 65m!)
	var underwater_drive := Node3D.new()
	underwater_drive.name = "UnderwaterDriveGroup"
	visual_root.add_child(underwater_drive)

	var prop_port := Node3D.new()
	prop_port.name = "PropPort"
	prop_port.position = Vector3(-3.25, -3.08, 58.20)
	underwater_drive.add_child(prop_port)
	var pp_mi := MeshInstance3D.new()
	pp_mi.name = "PropPortMesh"
	pp_mi.mesh = _get_or_build_prop_mesh()
	pp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pp_mi.visibility_range_end = 65.0
	prop_port.add_child(pp_mi)

	var prop_stbd := Node3D.new()
	prop_stbd.name = "PropStbd"
	prop_stbd.position = Vector3(3.25, -3.08, 58.20)
	underwater_drive.add_child(prop_stbd)
	var ps_mi := MeshInstance3D.new()
	ps_mi.name = "PropStbdMesh"
	ps_mi.mesh = _get_or_build_prop_mesh()
	ps_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ps_mi.visibility_range_end = 65.0
	prop_stbd.add_child(ps_mi)

	var rudder_port := Node3D.new()
	rudder_port.name = "RudderPort"
	rudder_port.position = Vector3(-3.25, -2.85, 62.60)
	underwater_drive.add_child(rudder_port)
	var rp_mi := MeshInstance3D.new()
	rp_mi.name = "RudderPortMesh"
	rp_mi.mesh = _get_or_build_rudder_mesh()
	rp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rp_mi.visibility_range_end = 65.0
	rudder_port.add_child(rp_mi)

	var rudder_stbd := Node3D.new()
	rudder_stbd.name = "RudderStbd"
	rudder_stbd.position = Vector3(3.25, -2.85, 62.60)
	underwater_drive.add_child(rudder_stbd)
	var rs_mi := MeshInstance3D.new()
	rs_mi.name = "RudderStbdMesh"
	rs_mi.mesh = _get_or_build_rudder_mesh()
	rs_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rs_mi.visibility_range_end = 65.0
	rudder_stbd.add_child(rs_mi)

	# 17. Hardware ArrayOccluder3D inside solid hull & superstructure cores (Metal Occlusion Culling)
	var occluder := OccluderInstance3D.new()
	occluder.name = "HQ179Occluder"
	occluder.occluder = _get_or_build_occluder()
	visual_root.add_child(occluder)

	# 18. Solid Layer-1 Exterior Hull Collider matching main deck Y = 5.40m
	var hull_sb := StaticBody3D.new()
	hull_sb.name = "HQ179HullCollider"
	hull_sb.collision_layer = 1
	hull_sb.collision_mask = 0
	var hull_col := CollisionShape3D.new()
	var hull_sh := BoxShape3D.new()
	hull_sh.size = Vector3(15.2, 9.60, 128.0)
	hull_col.shape = hull_sh
	hull_col.position = Vector3(0.0, 0.60, 0.0)
	hull_sb.add_child(hull_col)
	visual_root.add_child(hull_sb)

	# 19. Continuous 2-Level Walkable Exterior Decks, Stairs & Interact Points (1:1 synced with HQ179Vessel!)
	var walk_zones: Array[Dictionary] = [
		# Tapered Bow Foredeck & A-192M 130mm Gun Deck
		{"id": "bow_gun_deck",             "min_z": -59.50, "max_z": -39.60, "x_half_z_min": 1.85, "x_half_z_max": 5.80, "y_z_min": 6.18, "y_z_max": 5.40},
		# Flush Forward VLS Deck (UKSK + Redut perimeter & aft apron strictly clear of fwd glacis z = -15.70)
		{"id": "vls_foredeck",             "min_z": -40.20, "max_z": -17.40, "x_half_z_min": 5.72, "x_half_z_max": 7.25, "y_z_min": 5.40, "y_z_max": 5.40},
		{"id": "vls_aft_apron",            "min_x": -7.25, "max_x":  7.25, "min_z": -18.20, "max_z": -15.85, "floor_y": 5.40},
		# Starboard Continuous Main-Deck Corridor (2.4m Pier Gangway Gate open at z in [-1.20..+1.20])
		{"id": "stbd_corridor_fwd",        "min_x":  5.85, "max_x":  7.25, "min_z": -16.20, "max_z":  21.50, "floor_y": 5.40},
		{"id": "stbd_corridor_aft",        "min_x":  5.90, "max_x":  6.90, "min_z":  21.30, "max_z":  48.20, "floor_y": 5.40},
		# Port Main-Deck Corridor routed cleanly inward through Recessed Boat-Bay Observation Balcony!
		{"id": "port_corridor_fwd",        "min_x": -7.25, "max_x": -5.85, "min_z": -16.20, "max_z":  11.95, "floor_y": 5.40},
		{"id": "port_boat_bay_in",         "min_x": -6.50, "max_x": -3.25, "min_z":  10.70, "max_z":  11.95, "floor_y": 5.40},
		{"id": "port_boat_bay_balcony",    "min_x": -4.55, "max_x": -3.25, "min_z":  10.70, "max_z":  21.30, "floor_y": 5.40},
		{"id": "port_boat_bay_out",        "min_x": -6.50, "max_x": -3.25, "min_z":  20.05, "max_z":  21.30, "floor_y": 5.40},
		{"id": "port_corridor_aft",        "min_x": -6.90, "max_x": -5.90, "min_z":  21.10, "max_z":  48.20, "floor_y": 5.40},
		# Stern Helicopter Flight Deck (z = +47.2..+66.2)
		{"id": "aft_helideck",             "min_z":  47.20, "max_z":  66.20, "x_half_z_min": 6.95, "x_half_z_max": 5.25, "y_z_min": 5.40, "y_z_max": 5.40},
		# Forward Mid-Tier Landings (Y = 9.00) & Upper Stairhead Landings (Y = 12.60)
		{"id": "mid_landing_port",         "min_x": -7.80, "max_x": -5.40, "min_z": -12.40, "max_z": -10.40, "floor_y": 9.00},
		{"id": "mid_landing_stbd",         "min_x":  5.40, "max_x":  7.80, "min_z": -12.40, "max_z": -10.40, "floor_y": 9.00},
		{"id": "upper_stair_top_port",     "min_x": -7.80, "max_x": -6.85, "min_z":  -7.65, "max_z":  -6.00, "floor_y": 12.60},
		{"id": "upper_stair_top_stbd",     "min_x":  6.85, "max_x":  7.80, "min_z":  -7.65, "max_z":  -6.00, "floor_y": 12.60},
		# Hollow Panoramic Glass Bridge Interior + 100% Clear Port/Starboard Bridge Observation Wings (Y = 12.60)
		{"id": "bridge_interior",          "min_x": -4.60, "max_x":  4.60, "min_z": -10.75, "max_z":  -6.65, "floor_y": 12.60},
		{"id": "bridge_door_port",         "min_x": -4.95, "max_x": -4.55, "min_z":  -9.40, "max_z":  -7.95, "floor_y": 12.60},
		{"id": "bridge_door_stbd",         "min_x":  4.55, "max_x":  4.95, "min_z":  -9.40, "max_z":  -7.95, "floor_y": 12.60},
		{"id": "bridge_wing_port",         "min_x": -6.85, "max_x": -4.75, "min_z": -10.72, "max_z":  -6.05, "floor_y": 12.60},
		{"id": "bridge_wing_stbd",         "min_x":  4.75, "max_x":  6.85, "min_z": -10.72, "max_z":  -6.05, "floor_y": 12.60},
		# 2 NEW 01-Level Upper Observation Galleries (Y = 11.46) + Aft Hangar Roof Scenic Deck
		{"id": "gallery_01_port",          "min_x": -6.62, "max_x": -5.15, "min_z":  -4.50, "max_z":  39.00, "floor_y": 11.46},
		{"id": "gallery_01_stbd",          "min_x":  5.15, "max_x":  6.62, "min_z":  -4.50, "max_z":  39.00, "floor_y": 11.46},
		{"id": "hangar_roof_entry_port",   "min_x": -5.20, "max_x": -1.95, "min_z":  37.60, "max_z":  39.00, "floor_y": 11.46},
		{"id": "hangar_roof_entry_stbd",   "min_x":  1.95, "max_x":  5.20, "min_z":  37.60, "max_z":  39.00, "floor_y": 11.46},
		{"id": "hangar_roof_obs_port",     "min_x": -5.02, "max_x": -1.95, "min_z":  39.00, "max_z":  46.35, "floor_y": 11.46},
		{"id": "hangar_roof_obs_stbd",     "min_x":  1.95, "max_x":  5.02, "min_z":  39.00, "max_z":  46.35, "floor_y": 11.46},
	]

	var stairs: Array[Dictionary] = [
		# Forward Lower Flights (hug superstructure |x|=5.45..6.35, outer corridor clear!)
		{"id": "stairs_port_lower",        "min_x": -6.35, "max_x": -5.45, "z_a": -15.60, "y_a":  5.40, "z_b": -12.40, "y_b":  9.00},
		{"id": "stairs_stbd_lower",        "min_x":  5.45, "max_x":  6.35, "z_a": -15.60, "y_a":  5.40, "z_b": -12.40, "y_b":  9.00},
		# Forward Upper Flights (outboard alongside Bridge Wing -> ZERO piercing of wing floor!)
		{"id": "stairs_port_upper",        "min_x": -7.80, "max_x": -6.95, "z_a": -10.40, "y_a":  9.00, "z_b":  -7.60, "y_b": 12.60},
		{"id": "stairs_stbd_upper",        "min_x":  6.95, "max_x":  7.80, "z_a": -10.40, "y_a":  9.00, "z_b":  -7.60, "y_b": 12.60},
		# 4-Step Bridge Wing Aft -> 01-Level Observation Gallery Connectors
		{"id": "stairs_port_01_step",      "min_x": -6.62, "max_x": -5.25, "z_a":  -6.00, "y_a": 12.60, "z_b":  -4.50, "y_b": 11.46},
		{"id": "stairs_stbd_01_step",      "min_x":  5.25, "max_x":  6.62, "z_a":  -6.00, "y_a": 12.60, "z_b":  -4.50, "y_b": 11.46},
		# Aft Exterior Stairs (01-Level Galleries -> Helideck & Hangar Apron)
		{"id": "stairs_port_aft",          "min_x": -6.20, "max_x": -5.25, "z_a":  39.00, "y_a": 11.46, "z_b":  46.80, "y_b":  5.40},
		{"id": "stairs_stbd_aft",          "min_x":  5.25, "max_x":  6.20, "z_a":  39.00, "y_a": 11.46, "z_b":  46.80, "y_b":  5.40},
	]

	var interact_points: Dictionary = {
		"helm": Vector3(0.0, 12.60, -10.15),
		"bridge_cam": BRIDGE_CAM_LOCAL,
		"walk_spawn": Vector3(6.65, 5.40, 0.0),
		"gangway_deck": Vector3(6.65, 5.40, 0.0),
		"bow_gun": Vector3(0.0, 5.45, -43.20),
		"vls_deck": Vector3(0.0, 5.40, -27.20),
		"boat_bay": Vector3(-3.90, 5.40, 16.00),
		"helideck_ops": Vector3(-3.45, 5.40, 53.50),
		"hangar_door_out_port": Vector3(-3.95, 5.40, 48.00),
		"hangar_door_out_stbd": Vector3( 3.95, 5.40, 48.00),
		"hangar_door_in_port": Vector3(-3.85, 5.40, 46.50),
		"hangar_door_in_stbd": Vector3( 3.85, 5.40, 46.50),
		"interior_hatch_hangar": Vector3(2.60, 5.40, 34.60),
		"interior_hatch_bridge": Vector3(0.0, 12.60, -6.70),
		"interior_hatch": Vector3(6.35, 5.40, -6.00),
	}

	return {
		"visual_root": visual_root,
		"underwater_drive": underwater_drive,
		"prop_port": prop_port,
		"prop_stbd": prop_stbd,
		"rudder_port": rudder_port,
		"rudder_stbd": rudder_stbd,
		"furke_radar_pivot": furke_radar_pivot,
		"gun130_turret_pivot": gun130_turret_pivot,
		"gun130_barrel_pivot": gun130_barrel_pivot,
		"gun130_muzzle": gun130_muzzle,
		"uksk_lids_mm": uksk_lids_mm,
		"uksk_lid_base_xforms": uksk_lid_base_xforms,
		"uksk_cell_origins": uksk_cell_origins,
		"redut_lids_mm": redut_lids_mm,
		"redut_lid_base_xforms": redut_lid_base_xforms,
		"redut_cell_origins": redut_cell_origins,
		"ciws_port_pivot": ciws_port_pivot,
		"ciws_port_muzzle": ciws_port_muzzle,
		"ciws_stbd_pivot": ciws_stbd_pivot,
		"ciws_stbd_muzzle": ciws_stbd_muzzle,
		"torp_door_port": torp_door_port,
		"torp_door_stbd": torp_door_stbd,
		"torp_tube_port_local": TORP_TUBE_PORT_LOCAL,
		"torp_tube_stbd_local": TORP_TUBE_STBD_LOCAL,
		"hangar_door_pivot": hangar_door_pivot,
		"boat_bay_door_port": boat_bay_door_port,
		"boat_davit_pivot": boat_davit_pivot,
		"flag_pivot": flag_pivot,
		"helm_wheel": helm_wheel,
		"eot_lever_l": eot_lever_l,
		"eot_lever_r": eot_lever_r,
		"helideck_pad_local": HELIDECK_PAD_LOCAL,
		"hangar_stow_local": HANGAR_STOW_LOCAL,
		"boat_bay_stow_local": BOAT_BAY_STOW_LOCAL,
		"boat_outboard_local": BOAT_OUTBOARD_LOCAL,
		"bridge_cam_local": BRIDGE_CAM_LOCAL,
		"walk_zones": walk_zones,
		"stairs": stairs,
		"interact_points": interact_points,
		"occluder": occluder,
		"occluder_node": occluder,
	}


# ==============================================================================
# PUBLIC STATIC API 2: FLAGSHIP PIER WALKABLE 18.2 DEG GANGWAY + 6 MOORING LINES
# (<= 1 DC TOTAL WHEN BERTHED, 0 DC AT SEA, CAST_SHADOW = OFF, 0 DYNAMIC LIGHTS)
# ==============================================================================

static func build_berth_mooring_and_gangway(berth_pos: Vector3, berth_yaw: float) -> Node3D:
	var rig_root := Node3D.new()
	rig_root.name = "HQ179MooringAndGangwayRig"
	rig_root.top_level = true
	rig_root.position = Vector3.ZERO
	rig_root.rotation = Vector3.ZERO
	rig_root.set_meta("no_batch", true)

	var ship_xf := Transform3D(Basis(Vector3.UP, berth_yaw), berth_pos)
	var pier_y: float = 2.95
	var bollard_x: float = 418.80
	var bollard_y: float = pier_y + 0.44

	# Batch ALL 6 taut mooring hawsers + bollard collars + complete 1.60m walkable gangway into 1 single DC!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_rope      := Color(0.72, 0.66, 0.52)
	var c_rope_dk   := Color(0.56, 0.50, 0.38)
	var c_deck      := Color(0.24, 0.27, 0.30)
	var c_cleat     := Color(0.46, 0.34, 0.22)
	var c_steel     := Color(0.42, 0.46, 0.50)
	var c_steel_lt  := Color(0.72, 0.75, 0.78)
	var c_navy      := Color(0.16, 0.24, 0.34)
	var c_yellow    := Color(0.88, 0.72, 0.16)
	var c_net       := Color(0.82, 0.85, 0.88)

	# 1. Six Taut Naval Mooring Hawsers to Relocated HQ-179 Flagship Pier bollards (z = 15, 35, 55, 75, 95, 115 at berth_pos.z = 65)
	var bz_offs: Array[float] = [-50.0, -30.0, -10.0, 10.0, 30.0, 50.0]
	var ship_fairleads: Array[Vector3] = [
		Vector3(6.55, 5.62,  56.0),  # Stern Line -> z = 15
		Vector3(7.15, 5.62,  36.0),  # Aft Breast -> z = 35
		Vector3(7.42, 5.62,  16.0),  # Aft Spring -> z = 55
		Vector3(7.42, 5.62, -16.0),  # Fwd Spring -> z = 75
		Vector3(6.88, 5.62, -34.0),  # Fwd Breast -> z = 95
		Vector3(4.30, 5.95, -53.2),  # Head Line  -> z = 115
	]
	for i: int in range(6):
		var p_ship: Vector3 = ship_xf * ship_fairleads[i]
		var p_pier := Vector3(bollard_x, bollard_y, berth_pos.z + bz_offs[i])
		# 3-segment subtle realistic catenary sag (0.16m dip) + bollard eye-splice collar
		var q1: Vector3 = p_ship.lerp(p_pier, 0.333) + Vector3(0.0, -0.14, 0.0)
		var q2: Vector3 = p_ship.lerp(p_pier, 0.667) + Vector3(0.0, -0.14, 0.0)
		_st_beam(st, p_ship, q1, 0.072, 0.072, c_rope)
		_st_beam(st, q1, q2, 0.072, 0.072, c_rope)
		_st_beam(st, q2, p_pier, 0.072, 0.072, c_rope)
		_st_cyl(st, p_pier + Vector3(0.0, 0.04, 0.0), 0.25, 0.25, 0.14, c_rope_dk, 8)

	# 2. Walkable 1.60m-wide Naval Accommodation Gangway (7.45m horizontal span, 18.2 deg smooth slope!)
	# Connects Pier (418.20, 2.95, 65.0) -> HQ-179 Starboard Gate (425.65, 5.40, 65.0)
	var pier_pt := Vector3(418.20, pier_y, berth_pos.z)
	var ship_pt: Vector3 = ship_xf * Vector3(7.35, MAIN_DECK_Y, 0.0)
	var span: Vector3 = ship_pt - pier_pt
	var gw_len: float = span.length()
	var mid: Vector3 = (pier_pt + ship_pt) * 0.5

	var x_ax: Vector3 = span / maxf(gw_len, 0.001)
	var z_ax: Vector3 = x_ax.cross(Vector3.UP).normalized()
	if z_ax.length_squared() < 0.001:
		z_ax = Vector3.BACK
	var y_ax: Vector3 = z_ax.cross(x_ax).normalized()
	var gw_xf := Transform3D(Basis(x_ax, y_ax, z_ax), mid)

	var gw_w: float = 1.60
	var half_w: float = gw_w * 0.5
	# Main non-skid aluminum-steel deck plate (top face flush at local y = 0.0!)
	_st_box_xf(st, gw_xf, Vector3(0.0, -0.06, 0.0), Vector3(gw_len + 0.52, 0.12, gw_w), c_deck)
	# Flat pier-foot ramp transition lip & ship-gate threshold plate
	_st_box(st, pier_pt + Vector3(-0.34, 0.015, 0.0), Vector3(0.72, 0.035, gw_w), c_steel)
	_st_box(st, pier_pt + Vector3(-0.66, 0.032, 0.0), Vector3(0.10, 0.016, gw_w - 0.06), c_yellow)
	_st_box_xf(st, gw_xf, Vector3(gw_len * 0.5 + 0.28, -0.04, 0.0), Vector3(0.56, 0.08, gw_w), c_steel)

	# 15 Transverse anti-slip wooden/rubber treads + yellow edge safety strips
	const CLEAT_COUNT: int = 15
	for ci: int in range(CLEAT_COUNT):
		var u: float = lerpf(-0.46, 0.46, float(ci) / float(CLEAT_COUNT - 1))
		_st_box_xf(st, gw_xf, Vector3(u * gw_len, 0.012, 0.0), Vector3(0.065, 0.024, gw_w - 0.16), c_cleat)
	for sz_edge: float in [-half_w + 0.045, half_w - 0.045]:
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.008, sz_edge), Vector3(gw_len + 0.36, 0.016, 0.055), c_yellow)

	# Side truss stringer beams, 2-tier handrails, stanchions & white safety side webbing
	const POST_COUNT: int = 7
	for sz: float in [-half_w - 0.04, half_w + 0.04]:
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.05, sz), Vector3(gw_len + 0.44, 0.24, 0.08), c_navy)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.19, sz), Vector3(gw_len + 0.38, 0.045, 0.055), c_yellow)
		_st_box_xf(st, gw_xf, Vector3(0.0, 1.04, sz), Vector3(gw_len + 0.32, 0.060, 0.060), c_steel_lt)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.54, sz), Vector3(gw_len + 0.32, 0.042, 0.042), c_steel)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.30, sz), Vector3(gw_len + 0.28, 0.026, 0.026), c_net)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.78, sz), Vector3(gw_len + 0.28, 0.026, 0.026), c_net)
		for pi: int in range(POST_COUNT):
			var px: float = lerpf(-gw_len * 0.48, gw_len * 0.48, float(pi) / float(POST_COUNT - 1))
			_st_box_xf(st, gw_xf, Vector3(px, 0.52, sz), Vector3(0.055, 1.04, 0.055), c_steel_lt)

	var rig_mesh: ArrayMesh = st.commit()
	rig_mesh.surface_set_material(0, _get_interior_mat())
	var rig_mi := MeshInstance3D.new()
	rig_mi.name = "HQ179MooringAndGangwayMesh"
	rig_mi.mesh = rig_mesh
	rig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig_mi.visibility_range_end = 420.0
	rig_root.add_child(rig_mi)

	# Walkable Layer-1 StaticBody3D collider aligned 1:1 with the 18.2 deg gangway surface
	var gw_sb := StaticBody3D.new()
	gw_sb.name = "HQ179GangwayCollider"
	gw_sb.collision_layer = 1
	gw_sb.collision_mask = 0
	gw_sb.transform = gw_xf
	var gw_col := CollisionShape3D.new()
	gw_col.name = "GangwayRampShape"
	var gw_sh := BoxShape3D.new()
	gw_sh.size = Vector3(gw_len + 1.05, 0.16, gw_w)
	gw_col.shape = gw_sh
	gw_col.position = Vector3(0.0, -0.08, 0.0)
	gw_sb.add_child(gw_col)
	rig_root.add_child(gw_sb)

	return rig_root


# ==============================================================================
# PUBLIC STATIC API 3: SEA BOARDING PILOT LADDER (<= 1 DC ONLY WHEN SWIMMING!)
# ==============================================================================

static func build_sea_boarding_ladder() -> Node3D:
	var root := Node3D.new()
	root.name = "HQ179SeaBoardingLadder"
	root.set_meta("no_batch", true)

	var mi := MeshInstance3D.new()
	mi.name = "HQ179SeaBoardingLadderMesh"
	mi.mesh = _get_or_build_sea_ladder_mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 260.0
	root.add_child(mi)
	return root


static func _get_or_build_sea_ladder_mesh() -> ArrayMesh:
	if _cached_sea_ladder_mesh != null:
		return _cached_sea_ladder_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_rope   := Color(0.70, 0.62, 0.46)
	var c_rung   := Color(0.48, 0.33, 0.19)
	var c_orange := Color(0.92, 0.34, 0.08)
	var c_knot   := Color(0.54, 0.46, 0.32)
	var c_steel  := Color(0.32, 0.36, 0.40)

	# Twin hull-conforming naval pilot ladders batched into ONE 1-DC mesh:
	# - Port side at z = +4.00 (at 1.20m Port pilot gate & right beside overboard drop!)
	# - Starboard side at z = 0.00 (at 2.40m Starboard gangway gate!)
	# Conforms cleanly OVER stealth tumblehome knuckle (|x| = 7.56 at Y=5.40 -> 8.28 at Y=2.65 -> vertical to Y=-0.65)
	var specs: Array[Array] = [
		[-1.0, 4.00],
		[ 1.0, 0.00],
	]
	const HALF_W: float = 0.25
	const RUNG_COUNT: int = 18
	for sp: Array in specs:
		var sx: float = float(sp[0])
		var lz: float = float(sp[1])
		# Gunwale steel roller pad & deck lashing cleat
		_st_box(st, Vector3(sx * 7.46, 5.42, lz), Vector3(0.24, 0.06, 0.68), c_steel)
		for dz: float in [-HALF_W, HALF_W]:
			var rz: float = lz + dz
			var p_in  := Vector3(sx * 7.26, 5.44, rz)
			var p_top := Vector3(sx * 7.56, 5.40, rz)
			var p_kn  := Vector3(sx * 8.28, 2.65, rz)
			var p_bot := Vector3(sx * 8.28, -0.65, rz)
			_st_beam(st, p_in, p_top, 0.045, 0.045, c_rope)
			_st_beam(st, p_top, p_kn, 0.044, 0.044, c_rope)
			_st_beam(st, p_kn, p_bot, 0.044, 0.044, c_rope)
			_st_box(st, p_in, Vector3(0.08, 0.08, 0.08), c_knot)

		for ri: int in range(RUNG_COUNT):
			var u: float = float(ri) / float(RUNG_COUNT - 1)
			var ry: float = lerpf(5.16, -0.45, u)
			var rx: float
			if ry >= 2.65:
				var tk: float = clampf((5.40 - ry) / (5.40 - 2.65), 0.0, 1.0)
				rx = sx * lerpf(7.56, 8.28, tk)
			else:
				rx = sx * 8.28
			var is_spreader: bool = (ri == 0 or ri == 8 or ri == 15)
			var r_col: Color = c_orange if is_spreader else c_rung
			var r_len: float = 0.74 if is_spreader else 0.56
			_st_box(st, Vector3(rx, ry, lz), Vector3(0.085, 0.038, r_len), r_col)
			_st_box(st, Vector3(rx, ry, lz - HALF_W), Vector3(0.065, 0.056, 0.065), c_knot)
			_st_box(st, Vector3(rx, ry, lz + HALF_W), Vector3(0.065, 0.056, 0.065), c_knot)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_interior_mat())
	_cached_sea_ladder_mesh = m
	return m


# ==============================================================================
# VLS MULTIMESH BUILDERS (16 UKSK = 1 DC, 32 REDUT = 1 DC)
# ==============================================================================

static func _get_uksk_cell_coords() -> Array[Vector3]:
	# 2x8 = 16 UKSK 3S14 cells in forward VLS deck z = -36.0..-28.0:
	# Port 8-cell module (indices 0..7, Oniks) + Starboard 8-cell module (indices 8..15, Kalibr)
	var coords: Array[Vector3] = []
	var col_xs: Array[float] = [-2.95, -1.15, 1.15, 2.95]
	var row_zs: Array[float] = [-35.05, -33.05, -31.05, -29.05]
	# Indices 0..7: Port bank (col 0 & col 1)
	for rz: float in row_zs:
		coords.append(Vector3(col_xs[0], MAIN_DECK_Y + 0.04, rz))
		coords.append(Vector3(col_xs[1], MAIN_DECK_Y + 0.04, rz))
	# Indices 8..15: Starboard bank (col 2 & col 3)
	for rz: float in row_zs:
		coords.append(Vector3(col_xs[2], MAIN_DECK_Y + 0.04, rz))
		coords.append(Vector3(col_xs[3], MAIN_DECK_Y + 0.04, rz))
	return coords


static func _get_redut_cell_coords() -> Array[Vector3]:
	# 4x8 = 32 3K96 Poliment-Redut SAM cells in forward VLS deck z = -26.0..-17.0:
	# 4 eight-cell modules (Port outer/inner + Starboard inner/outer) x 4 rows
	var coords: Array[Vector3] = []
	var col_xs: Array[float] = [-3.95, -2.97, -1.87, -0.89, 0.89, 1.87, 2.97, 3.95]
	var row_zs: Array[float] = [-24.85, -22.65, -20.45, -18.25]
	# Cells 0..15: Port 2x8 (9M96E2), Cells 16..31: Starboard 2x8 (9M96D)
	for rz: float in row_zs:
		for ci: int in range(4):
			coords.append(Vector3(col_xs[ci], MAIN_DECK_Y + 0.04, rz))
	for rz: float in row_zs:
		for ci: int in range(4, 8):
			coords.append(Vector3(col_xs[ci], MAIN_DECK_Y + 0.04, rz))
	return coords


static func _build_uksk_vls_multimesh(parent: Node3D) -> Dictionary:
	var origins: Array[Vector3] = _get_uksk_cell_coords()
	var base_xforms: Array[Transform3D] = []
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _get_or_build_vls_lid_mesh(true)
	mm.instance_count = origins.size()
	for i: int in range(origins.size()):
		var c: Vector3 = origins[i]
		# Hinge lies along forward edge (c.z - UKSK_LID_L * 0.5) so lid extends +Z
		var xf := Transform3D(Basis.IDENTITY, Vector3(c.x, MAIN_DECK_Y + 0.05, c.z - UKSK_LID_L * 0.5))
		base_xforms.append(xf)
		mm.set_instance_transform(i, xf)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "UKSK_Lids_MultiMesh"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 480.0
	parent.add_child(mmi)
	return {"mm": mmi, "base_xforms": base_xforms, "origins": origins}


static func _build_redut_vls_multimesh(parent: Node3D) -> Dictionary:
	var origins: Array[Vector3] = _get_redut_cell_coords()
	var base_xforms: Array[Transform3D] = []
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _get_or_build_vls_lid_mesh(false)
	mm.instance_count = origins.size()
	for i: int in range(origins.size()):
		var c: Vector3 = origins[i]
		var xf := Transform3D(Basis.IDENTITY, Vector3(c.x, MAIN_DECK_Y + 0.05, c.z - REDUT_LID_L * 0.5))
		base_xforms.append(xf)
		mm.set_instance_transform(i, xf)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Redut_Lids_MultiMesh"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 480.0
	parent.add_child(mmi)
	return {"mm": mmi, "base_xforms": base_xforms, "origins": origins}


static func _get_or_build_vls_lid_mesh(is_uksk: bool) -> ArrayMesh:
	if is_uksk and _cached_uksk_lid_mesh != null:
		return _cached_uksk_lid_mesh
	if not is_uksk and _cached_redut_lid_mesh != null:
		return _cached_redut_lid_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var lw: float = UKSK_LID_W if is_uksk else REDUT_LID_W
	var ll: float = UKSK_LID_L if is_uksk else REDUT_LID_L
	var lh: float = UKSK_LID_H if is_uksk else REDUT_LID_H

	var c_lid := Color(0.36, 0.40, 0.44) if is_uksk else Color(0.39, 0.43, 0.47)
	var c_rim := Color(0.24, 0.27, 0.31)
	var c_hinge := Color(0.18, 0.21, 0.24)
	var c_warn := Color(0.76, 0.62, 0.16)

	# Armored hatch slab extending from local z = 0.0 (hinge) to z = +ll
	_st_box(st, Vector3(0.0, lh * 0.5, ll * 0.5), Vector3(lw, lh, ll), c_lid)
	# Raised armored central reinforcement boss + hinge knuckle pins at z = 0
	_st_box(st, Vector3(0.0, lh + 0.025, ll * 0.52), Vector3(lw * 0.78, 0.05, ll * 0.74), c_rim)
	_st_cyl(st, Vector3(-lw * 0.30, lh * 0.55, 0.02), 0.045, 0.045, lw * 0.18, c_hinge, 6, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl(st, Vector3( lw * 0.30, lh * 0.55, 0.02), 0.045, 0.045, lw * 0.18, c_hinge, 6, Vector3(0.0, 0.0, PI * 0.5))
	# Crisp hazard yellow latch stripe at aft lip
	_st_box(st, Vector3(0.0, lh + 0.012, ll * 0.92), Vector3(lw * 0.56, 0.025, 0.08), c_warn)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	if is_uksk:
		_cached_uksk_lid_mesh = m
	else:
		_cached_redut_lid_mesh = m
	return m


# ==============================================================================
# 22-STATION PROJECT 22350 STEALTH TUMBLEHOME HULL LOFT PROFILE TABLE
# ==============================================================================
# Format: [z_keel, z_wl, z_sheer, y_keel, y_sheer, w_bilge, w_wl, w_knuckle, w_sheer]
# Stealth tumblehome signature: w_knuckle (at Y=2.65m) is widest (8.20m), upper wall tumbles INWARD to w_sheer (7.45m)!
static func _get_hull_stations() -> Array[Array]:
	return [
		[-60.50, -63.40, -67.50, -2.60, 6.65, 0.00, 0.00, 0.00, 0.00],  # 0: Sharp raked stealth stem (-67.50)
		[-58.40, -60.80, -64.20, -3.45, 6.48, 0.45, 0.85, 1.35, 1.55],  # 1: Stealth bow cutwater
		[-54.80, -56.60, -59.20, -4.05, 6.22, 1.45, 2.25, 2.95, 3.05],  # 2: Forward hawsepipe / anchor flank
		[-50.20, -51.40, -53.20, -4.35, 5.92, 2.65, 3.70, 4.45, 4.35],  # 3: Bow pennant "179" fwd
		[-45.00, -45.70, -46.80, -4.46, 5.66, 3.90, 5.05, 5.72, 5.45],  # 4: Bow gun A-192M / "179" mid
		[-39.00, -39.40, -39.90, -4.50, 5.48, 5.10, 6.22, 6.80, 6.38],  # 5: Breakwater / UKSK VLS fwd
		[-32.50, -32.65, -32.85, -4.50, 5.40, 6.15, 7.12, 7.58, 7.05],  # 6: UKSK VLS mid
		[-25.50, -25.50, -25.50, -4.50, 5.40, 6.90, 7.68, 8.02, 7.36],  # 7: Redut VLS fwd
		[-18.00, -18.00, -18.00, -4.50, 5.40, 7.32, 7.95, 8.18, 7.46],  # 8: Redut VLS aft / Superstructure face
		[-10.00, -10.00, -10.00, -4.50, 5.40, 7.45, 8.04, 8.20, 7.48],  # 9: Full beam beneath Glass Bridge
		[ -1.00,  -1.00,  -1.00, -4.50, 5.40, 7.48, 8.05, 8.20, 7.48],  # 10: Midbody beneath Pyramidal Mast
		[  8.50,   8.50,   8.50, -4.50, 5.40, 7.46, 8.04, 8.20, 7.48],  # 11: Midbody / Boat bay forward
		[ 17.00,  17.00,  17.00, -4.50, 5.40, 7.42, 8.02, 8.18, 7.46],  # 12: Port Stealth Boat Bay
		[ 25.50,  25.50,  25.50, -4.45, 5.40, 7.32, 7.94, 8.12, 7.42],  # 13: Paket-NK Torpedo Bays
		[ 33.50,  33.50,  33.50, -4.30, 5.40, 7.14, 7.78, 8.00, 7.34],  # 14: Aft Hangar forward
		[ 41.00,  41.00,  41.00, -4.00, 5.40, 6.86, 7.52, 7.80, 7.20],  # 15: Aft Hangar mid
		[ 47.80,  47.80,  47.80, -3.58, 5.40, 6.46, 7.18, 7.52, 7.02],  # 16: Hangar door / Helideck apron
		[ 54.00,  54.00,  54.00, -3.05, 5.40, 5.94, 6.72, 7.16, 6.78],  # 17: Helideck forward quarter
		[ 59.50,  59.50,  59.50, -2.42, 5.40, 5.26, 6.14, 6.68, 6.46],  # 18: Helideck center (Z=57.0)
		[ 63.80,  63.80,  63.80, -1.78, 5.40, 4.45, 5.42, 6.08, 6.02],  # 19: Stern quarter
		[ 66.20,  66.20,  66.20, -1.32, 5.40, 3.82, 4.82, 5.55, 5.62],  # 20: Stern taper
		[ 67.50,  67.50,  67.50, -1.05, 5.40, 3.45, 4.45, 5.22, 5.35],  # 21: Stealth Transom Stern (+67.50)
	]


static func _station_point(st_arr: Array, row_idx: int, side_sign: float) -> Vector3:
	var z_k: float = float(st_arr[0])
	var z_w: float = float(st_arr[1])
	var z_s: float = float(st_arr[2])
	var y_k: float = float(st_arr[3])
	var y_s: float = float(st_arr[4])
	var wb: float  = float(st_arr[5])
	var ww: float  = float(st_arr[6])
	var wk: float  = float(st_arr[7])
	var ws: float  = float(st_arr[8])

	var y_wl_bot: float = -0.35
	var y_wl_top: float =  0.32
	var y_knuckle: float = lerpf(2.65, y_s * 0.56, 0.35)

	match row_idx:
		0:
			return Vector3(0.0, y_k, z_k)
		1:
			return Vector3(side_sign * wb * 0.56, y_k + 0.16, lerpf(z_k, z_w, 0.22))
		2:
			return Vector3(side_sign * wb, lerpf(y_k, y_wl_bot, 0.52), lerpf(z_k, z_w, 0.58))
		3:
			return Vector3(side_sign * ww * 0.985, y_wl_bot, lerpf(z_k, z_w, 0.92))
		4:
			return Vector3(side_sign * ww, y_wl_top, z_w)
		5:
			# Crisp Project 22350 stealth hull knuckle line (widest beam point!)
			return Vector3(side_sign * wk, y_knuckle, lerpf(z_w, z_s, 0.45))
		_:
			# Upper stealth tumblehome wall sloping inward to main deck sheer
			return Vector3(side_sign * ws, y_s, z_s)


static func _query_tumblehome_surface(z_target: float, y_target: float, side_sign: float) -> Dictionary:
	var stations: Array[Array] = _get_hull_stations()
	var n: int = stations.size()
	var idx: int = 0
	for i: int in range(n - 1):
		var z0: float = float(stations[i][1])
		var z1: float = float(stations[i + 1][1])
		if z_target >= z0 and z_target <= z1:
			idx = i
			break
		if z_target > z1:
			idx = i
	var s0: Array = stations[idx]
	var s1: Array = stations[mini(idx + 1, n - 1)]
	var z0_w: float = float(s0[1])
	var z1_w: float = float(s1[1])
	var tz: float = clampf((z_target - z0_w) / maxf(z1_w - z0_w, 0.001), 0.0, 1.0)

	var p_kn0 := _station_point(s0, 5, side_sign)
	var p_kn1 := _station_point(s1, 5, side_sign)
	var p_sh0 := _station_point(s0, 6, side_sign)
	var p_sh1 := _station_point(s1, 6, side_sign)
	var p_wl0 := _station_point(s0, 4, side_sign)
	var p_wl1 := _station_point(s1, 4, side_sign)

	var p_kn := p_kn0.lerp(p_kn1, tz)
	var p_sh := p_sh0.lerp(p_sh1, tz)
	var p_wl := p_wl0.lerp(p_wl1, tz)

	var pos: Vector3
	var nrm: Vector3
	if y_target >= p_kn.y:
		var ty: float = clampf((y_target - p_kn.y) / maxf(p_sh.y - p_kn.y, 0.01), 0.0, 1.0)
		pos = p_kn.lerp(p_sh, ty)
		var tz_vec: Vector3 = (p_sh1 - p_sh0).normalized()
		var ty_vec: Vector3 = (p_sh - p_kn).normalized()
		nrm = ty_vec.cross(tz_vec).normalized()
	else:
		var ty: float = clampf((y_target - p_wl.y) / maxf(p_kn.y - p_wl.y, 0.01), 0.0, 1.0)
		pos = p_wl.lerp(p_kn, ty)
		var tz_vec: Vector3 = (p_kn1 - p_kn0).normalized()
		var ty_vec: Vector3 = (p_kn - p_wl).normalized()
		nrm = ty_vec.cross(tz_vec).normalized()
	if nrm.x * side_sign < 0.0:
		nrm = -nrm
	return {"pos": pos, "normal": nrm}


# ==============================================================================
# 1. COMPLETE PROJECT 22350 EXTERIOR HULL, SUPERSTRUCTURE, PYRAMIDAL MAST & HANGAR (1 DC)
# ==============================================================================

static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic Vietnam People's Navy Project 22350 Matte PBR Palette
	var c_grey        := Color(0.42, 0.46, 0.50)  # Primary VPN battleship grey
	var c_grey_hi     := Color(0.48, 0.52, 0.56)  # Upper stealth bevel & superstructure highlight
	var c_grey_sh     := Color(0.35, 0.39, 0.43)  # Shadowed stealth facets & recess surrounds
	var c_red_oxide   := Color(0.50, 0.14, 0.12)  # Anti-fouling red-oxide underwater hull
	var c_red_dk      := Color(0.36, 0.10, 0.09)
	var c_boottop     := Color(0.08, 0.09, 0.11)  # Crisp dark-charcoal waterline boot-top
	var c_deck        := Color(0.24, 0.27, 0.30)  # Non-skid naval slate main deck
	var c_helideck    := Color(0.20, 0.23, 0.26)  # Darker non-skid flight deck
	var c_vls_frame   := Color(0.28, 0.31, 0.35)  # Armored VLS coaming
	var c_dark_well   := Color(0.07, 0.08, 0.10)  # Recessed VLS wells / torpedo bays / intakes
	var c_aesa        := Color(0.52, 0.46, 0.36)  # 5P-20K Poliment greyish-bronze AESA array faces
	var c_aesa_frame  := Color(0.26, 0.29, 0.32)
	var c_radome      := Color(0.68, 0.71, 0.74)  # Monolit-34K1 / Puma / SATCOM composite radomes
	var c_mullion     := Color(0.11, 0.13, 0.16)  # Anti-glare bridge glass mullions
	var c_exhaust     := Color(0.12, 0.13, 0.15)  # Gas-turbine exhaust stacks
	var c_hangar_int  := Color(0.66, 0.69, 0.72)  # Clean bright-grey enclosed hangar interior
	var c_net_steel   := Color(0.46, 0.50, 0.54)  # Helideck safety perimeter netting
	var c_steel_lt    := Color(0.58, 0.62, 0.66)  # Shafts, rails, anchors, capstans
	var c_orange_buoy := Color(0.92, 0.34, 0.08)  # International-orange lifebuoys & SAR boxes
	var c_warn_yellow := Color(0.86, 0.68, 0.14)  # Overhead crane, hazard stripes & curbs
	var c_red_equip   := Color(0.76, 0.14, 0.12)  # Tool cabinets, fire hose reels & torpedo bands
	var c_olive_torp  := Color(0.24, 0.34, 0.22)  # Paket-NK 324mm ASW torpedo casing
	var c_brass       := Color(0.78, 0.62, 0.22)  # Pelorus ring, nozzles, door catches
	var c_white_hi    := Color(0.90, 0.91, 0.92)  # Lifebuoy tape, fire hose coils & stencils
	var c_worktop     := Color(0.42, 0.31, 0.20)  # Hangar workbench hardwood/steel surface

	var stations: Array[Array] = _get_hull_stations()
	var n_st: int = stations.size()
	const N_ROWS: int = 7

	# --------------------------------------------------------------------------
	# A. FACETED STEALTH TUMBLEHOME HULL SHELL (CRISP STEALTH KNUCKLE CREASE!)
	# --------------------------------------------------------------------------
	for side_sign: float in [-1.0, 1.0]:
		for si: int in range(n_st - 1):
			for ri: int in range(N_ROWS - 1):
				var p00 := _station_point(stations[si],     ri,     side_sign)
				var p10 := _station_point(stations[si + 1], ri,     side_sign)
				var p11 := _station_point(stations[si + 1], ri + 1, side_sign)
				var p01 := _station_point(stations[si],     ri + 1, side_sign)

				var col: Color
				if ri <= 1:
					col = c_red_dk
				elif ri == 2:
					col = c_red_oxide
				elif ri == 3:
					col = c_boottop
				elif ri == 4:
					col = c_grey
				else:
					col = c_grey_hi

				var out_hint := Vector3(side_sign, -0.35 if ri <= 1 else (0.15 if ri == 5 else 0.0), 0.0)
				_st_quad_outward(st, p00, p10, p11, p01, col, out_hint)

		# Close Main Deck top strip from exterior wall margin to sheer (leaves enclosed Deck 01 cavity open for S4/S5 stairs!)
		for si: int in range(n_st - 1):
			var d0_out := _station_point(stations[si],     6, side_sign)
			var d1_out := _station_point(stations[si + 1], 6, side_sign)
			var dcol := c_helideck if d0_out.z >= 47.0 else c_deck
			_emit_main_deck_strip_with_openings(st, d0_out, d1_out, side_sign, dcol)

	# Transom Stern Plate (+67.50) closing all rows cleanly
	var st_last: Array = stations[n_st - 1]
	for ri: int in range(N_ROWS - 1):
		var l0 := _station_point(st_last, ri,     -1.0)
		var l1 := _station_point(st_last, ri + 1, -1.0)
		var r1 := _station_point(st_last, ri + 1,  1.0)
		var r0 := _station_point(st_last, ri,      1.0)
		var tcol: Color = c_red_oxide if ri <= 2 else (c_boottop if ri == 3 else c_grey)
		_st_quad_outward(st, l0, l1, r1, r0, tcol, Vector3.BACK)

	# --------------------------------------------------------------------------
	# B. ZARYA-M BULBOUS BOW SONAR DOME, BILGE KEELS, ANCHORS & STERN SHAFTS
	# --------------------------------------------------------------------------
	# Iconic large Project 22350 Zarya-M bow sonar dome protruding forward under waterline
	_st_ellipsoid(st, Vector3(0.0, -2.95, -62.40), Vector3(1.55, 1.50, 4.40), c_red_oxide, 12, 7)
	_st_cyl(st, Vector3(0.0, -2.95, -58.60), 1.48, 1.48, 4.60, c_red_dk, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# Twin anti-roll bilge keels & fin stabilizers + twin propeller shafts & A-brackets
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 7.25, -2.65, 2.0), Vector3(0.75, 0.14, 34.0), c_red_dk, Vector3(0.0, 0.0, sx * 0.58))
		_st_box(st, Vector3(sx * 7.30, -2.95, 12.0), Vector3(1.55, 0.16, 2.80), c_red_oxide, Vector3(0.0, 0.0, sx * 0.35))
		# Propeller drive shaft + A-bracket struts leading directly to PropPort/PropStbd at (+-3.25, -3.08, 58.20)
		_st_beam(st, Vector3(sx * 3.25, -2.35, 45.50), Vector3(sx * 3.25, -3.08, 58.20), 0.34, 0.34, c_steel_lt)
		_st_beam(st, Vector3(sx * 3.25, -3.08, 56.80), Vector3(sx * 2.15, -1.65, 56.40), 0.24, 0.42, c_red_dk)
		_st_beam(st, Vector3(sx * 3.25, -3.08, 56.80), Vector3(sx * 4.55, -1.55, 56.40), 0.24, 0.42, c_red_dk)
		# Recessed stealth bow anchor pockets + Hall bower anchors
		_st_box(st, Vector3(sx * 2.82, 4.05, -56.40), Vector3(0.42, 1.45, 1.25), c_dark_well, Vector3(0.0, sx * 0.28, 0.0))
		_st_box(st, Vector3(sx * 2.95, 3.85, -56.45), Vector3(0.32, 0.95, 0.72), c_boottop, Vector3(0.0, sx * 0.28, 0.0))

	# Stealth sloped bow bulwark coaming & V-breakwater ahead of VLS deck
	for sx: float in [-1.0, 1.0]:
		_st_beam(st, Vector3(0.0, 7.12, -67.15), Vector3(sx * 3.10, 6.72, -59.0), 0.28, 0.92, c_grey_hi)
		_st_beam(st, Vector3(sx * 3.10, 6.72, -59.0), Vector3(sx * 6.05, 5.88, -40.0), 0.24, 0.72, c_grey_hi)
	# Stealth V-shaped spray breakwater between A-192M gun (-48.5) and UKSK VLS (-36.0)
	_st_box(st, Vector3(-2.15, 5.98, -40.80), Vector3(4.50, 1.08, 0.36), c_grey_hi, Vector3(0.24, 0.34, 0.0))
	_st_box(st, Vector3( 2.15, 5.98, -40.80), Vector3(4.50, 1.08, 0.36), c_grey_hi, Vector3(0.24, -0.34, 0.0))
	# Forward mooring bollards & capstan drums
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 1.45, 6.26, -57.80), 0.34, 0.38, 0.62, c_steel_lt, 8)
		for bz: float in [-55.0, -42.0, -18.0, 48.5, 64.0]:
			var bx: float = sx * (3.6 if bz < -50.0 else (5.6 if bz < -35.0 else (6.95 if bz < 50.0 else 5.4)))
			var by: float = 5.96 if bz < -50.0 else 5.56
			_st_cyl(st, Vector3(bx, by, bz), 0.16, 0.18, 0.44, c_boottop, 6)

	# --------------------------------------------------------------------------
	# C. ARMORED VLS DECK COAMINGS & DARK LAUNCH WELLS (16 UKSK + 32 REDUT)
	# --------------------------------------------------------------------------
	# UKSK 3S14 raised armored surround (z = -36.2..-27.8)
	_st_box(st, Vector3(0.0, MAIN_DECK_Y + 0.04, -32.05), Vector3(8.10, 0.10, 8.60), c_vls_frame)
	for u_pos: Vector3 in _get_uksk_cell_coords():
		_st_box(st, Vector3(u_pos.x, MAIN_DECK_Y + 0.055, u_pos.z), Vector3(UKSK_LID_W * 0.94, 0.09, UKSK_LID_L * 0.94), c_dark_well)
	# Poliment-Redut raised armored surround (z = -26.0..-17.0)
	_st_box(st, Vector3(0.0, MAIN_DECK_Y + 0.04, -21.55), Vector3(9.35, 0.10, 8.90), c_vls_frame)
	for r_pos: Vector3 in _get_redut_cell_coords():
		_st_box(st, Vector3(r_pos.x, MAIN_DECK_Y + 0.055, r_pos.z), Vector3(REDUT_LID_W * 0.92, 0.09, REDUT_LID_L * 0.92), c_dark_well)

	# --------------------------------------------------------------------------
	# D. FORWARD STEALTH SUPERSTRUCTURE, HOLLOW PANORAMIC BRIDGE, 2-FLIGHT STAIRS & 01-LEVEL GALLERIES
	# --------------------------------------------------------------------------
	# Main lower superstructure stealth block (Y = 5.40..12.60, z = -15.40..+10.60, sloping tumblehome sides!)
	# Ends cleanly at z = +10.60 so Port Boat-Bay Observation Balcony forward entry (z = 10.70..11.95) is 100% open.
	# Starboard (+X) face is split cleanly around Portal 2 doorway (Z in [-6.60..-5.40], Y in [5.40..7.50])
	# and Captain's Cabin Porthole (Z in [-11.80..-9.80], Y in [6.65..7.55]). Top face opens S1 stairwell inside
	# Mast Pedestal footprint (X in [-1.20..+1.20], Z in [-5.45..+1.50]), Aft (+Z) opens buried Deck 01 passage,
	# and buried bottom (-Y) face is omitted so S4/S5 stair sightlines remain 100% clear!
	_build_fwd_superstructure_with_cutouts(st, c_grey, c_grey_hi, c_grey_sh, c_mullion, c_deck, c_warn_yellow)
	# Forward sloped stealth glacis shielding base of bridge (z = -15.70..-12.50, Y = 5.40..9.20)
	# Buried aft (+Z), full top (+Y) and bottom (-Y) faces omitted so neither Deck 01 Captain's Wardroom
	# nor Deck 02 CIC (Z = -13.80) is ever intruded upon; only the narrow exterior top ledge is emitted below!
	_build_stealth_frustum_shell(st, Vector3(0.0, 5.40, -14.10), Vector2(11.10, 3.20), Vector2(9.80, 2.00), 3.80, c_grey_hi, c_grey, false, true, true, true, false, false)
	# Narrow exterior glacis top ledge at Y = 9.20 strictly forward of superstructure -Z skin (Z in [-15.10..-14.85])
	_st_quad_outward(st,
		Vector3(-4.90, 9.20, -14.85), Vector3(-4.90, 9.20, -15.10),
		Vector3( 4.90, 9.20, -15.10), Vector3( 4.90, 9.20, -14.85),
		c_grey_hi, Vector3.UP)

	# THIN HOLLOW BRIDGE COAMING WALLS (Y = 12.60..13.55) — NEVER fills interior floor!
	# Front reverse-raked coaming wall (x in [-4.88..+4.88], outer z = -12.14 -> -12.28, inner z = -11.96)
	_st_quad_outward(st,
		Vector3(-4.84, 12.60, -12.14), Vector3( 4.84, 12.60, -12.14),
		Vector3( 4.88, 13.55, -12.28), Vector3(-4.88, 13.55, -12.28),
		c_grey, Vector3(0.0, -0.15, -1.0))
	_st_quad_outward(st,
		Vector3(-4.66, 12.60, -11.96), Vector3(-4.66, 13.55, -11.96),
		Vector3( 4.66, 13.55, -11.96), Vector3( 4.66, 12.60, -11.96),
		c_grey_sh, Vector3.BACK)
	_st_quad_outward(st,
		Vector3(-4.88, 13.55, -12.28), Vector3( 4.88, 13.55, -12.28),
		Vector3( 4.66, 13.55, -11.96), Vector3(-4.66, 13.55, -11.96),
		c_grey_hi, Vector3.UP)

	# Port & Starboard hollow bridge coaming walls leaving 1.55m CLEAR side doorways (z in [-9.45..-7.90])!
	for sx: float in [-1.0, 1.0]:
		var xo_b: float = sx * 4.84
		var xo_t: float = sx * 4.88
		var xi: float = sx * 4.66
		# Forward side coaming segment: z in [-12.28..-9.45]
		_st_quad_outward(st,
			Vector3(xo_b, 12.60, -12.14), Vector3(xo_b, 12.60, -9.45),
			Vector3(xo_t, 13.55, -9.45),  Vector3(xo_t, 13.55, -12.28),
			c_grey, Vector3(sx, -0.10, 0.0))
		_st_quad_outward(st,
			Vector3(xi, 12.60, -11.96), Vector3(xi, 13.55, -11.96),
			Vector3(xi, 13.55, -9.45),  Vector3(xi, 12.60, -9.45),
			c_grey_sh, Vector3(-sx, 0.0, 0.0))
		_st_quad_outward(st,
			Vector3(xo_t, 13.55, -12.28), Vector3(xo_t, 13.55, -9.45),
			Vector3(xi,   13.55, -9.45),  Vector3(xi,   13.55, -11.96),
			c_grey_hi, Vector3.UP)
		_st_quad_outward(st,
			Vector3(xi, 12.60, -9.45), Vector3(xo_b, 12.60, -9.45),
			Vector3(xo_t, 13.55, -9.45), Vector3(xi, 13.55, -9.45),
			c_mullion, Vector3.BACK)
		# Aft side coaming segment: z in [-7.90..-6.10]
		_st_quad_outward(st,
			Vector3(xo_b, 12.60, -7.90), Vector3(xo_b, 12.60, -6.10),
			Vector3(xo_t, 13.55, -6.10), Vector3(xo_t, 13.55, -7.90),
			c_grey, Vector3(sx, -0.10, 0.0))
		_st_quad_outward(st,
			Vector3(xi, 12.60, -7.90), Vector3(xi, 13.55, -7.90),
			Vector3(xi, 13.55, -6.28), Vector3(xi, 12.60, -6.28),
			c_grey_sh, Vector3(-sx, 0.0, 0.0))
		_st_quad_outward(st,
			Vector3(xo_t, 13.55, -7.90), Vector3(xo_t, 13.55, -6.10),
			Vector3(xi,   13.55, -6.28), Vector3(xi,   13.55, -7.90),
			c_grey_hi, Vector3.UP)
		_st_quad_outward(st,
			Vector3(xi, 12.60, -7.90), Vector3(xo_b, 12.60, -7.90),
			Vector3(xo_t, 13.55, -7.90), Vector3(xi, 13.55, -7.90),
			c_mullion, Vector3.FORWARD)

		# Watertight steel doorway frame (z in [-9.45..-7.90], 1.55m wide x 2.24m clear headroom!)
		_st_box(st, Vector3(sx * 4.76, 12.63, -8.675), Vector3(0.24, 0.06, 1.55), c_mullion)
		_st_box(st, Vector3(sx * 4.76, 12.665, -8.675), Vector3(0.25, 0.015, 1.50), c_warn_yellow)
		for dz_jamb: float in [-9.45, -7.90]:
			_st_box(st, Vector3(sx * 4.77, 13.08, dz_jamb), Vector3(0.22, 0.96, 0.11), c_mullion)
			_st_beam(st, Vector3(sx * 4.86, 13.52, dz_jamb), Vector3(sx * 5.04, 15.22, dz_jamb), 0.14, 0.14, c_mullion)
		# Doorway header lintel (Y = 14.96..15.22)
		_st_box(st, Vector3(sx * 4.98, 15.08, -8.675), Vector3(0.22, 0.24, 1.66), c_mullion)
		# Hooked-open watertight steel door leaf tucked flush against aft side bridge wall (leaves wing 100% clear!)
		var d_cx: float = sx * 5.08
		_st_box(st, Vector3(d_cx, 13.75, -7.34), Vector3(0.07, 2.12, 0.96), c_mullion)
		_st_box(st, Vector3(d_cx + sx * 0.015, 13.75, -7.34), Vector3(0.06, 1.98, 0.84), c_grey_hi)
		_st_cyl(st, Vector3(d_cx + sx * 0.045, 14.24, -7.34), 0.18, 0.18, 0.04, c_brass, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(d_cx + sx * 0.052, 14.24, -7.34), 0.14, 0.14, 0.03, c_dark_well, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_box(st, Vector3(d_cx + sx * 0.055, 13.62, -7.06), Vector3(0.03, 0.22, 0.04), c_steel_lt)
		_st_box(st, Vector3(d_cx + sx * 0.055, 13.62, -7.06), Vector3(0.03, 0.04, 0.22), c_steel_lt)
		_st_box(st, Vector3(d_cx + sx * 0.02, 12.74, -6.88), Vector3(0.08, 0.09, 0.10), c_brass)

	# Bridge roof canopy overhanging forward for reverse-raked stealth glass (Y = 15.18..15.68)
	_build_stealth_frustum(st, Vector3(0.0, 15.18, -9.20), Vector2(10.30, 7.00), Vector2(9.50, 6.40), 0.50, c_grey_hi, c_deck)
	# Portal 1: Split Aft Bridge Enclosure Wall (Z = -6.10, Y = 12.60..15.30, X in [-4.80..+4.80])
	# Wall cut edges sit 2cm outside the dark-steel tunnel lining (0 Z-fighting!) leaving clean 1.30m x 2.15m doorway
	# at X in [-0.65..+0.65], Y in [12.60..14.75] into Mast Pedestal!
	_st_box(st, Vector3(-2.735, 13.95, -6.10), Vector3(4.13, 2.70, 0.36), c_grey_sh)
	_st_box(st, Vector3( 2.735, 13.95, -6.10), Vector3(4.13, 2.70, 0.36), c_grey_sh)
	_st_box(st, Vector3( 0.000, 15.035, -6.10), Vector3(1.34, 0.53, 0.36), c_grey_sh)
	# Portal 1 Covered Steel Doorway Tunnel bridging Aft Bridge Wall (Z = -6.26) into Sloped Mast Pedestal (Z = -4.94)
	# Floor stops cleanly at Z = -5.45 so Stairway S1 descending from Z = -5.40 into Deck 02 CIC is 100% clear!
	_st_box(st, Vector3( 0.00, 12.625, -5.865), Vector3(1.48, 0.05, 0.83), c_deck)
	_st_box(st, Vector3( 0.00, 12.668, -6.24),  Vector3(1.28, 0.014, 0.10), c_warn_yellow)
	_st_box(st, Vector3( 0.00, 14.805, -5.60),  Vector3(1.48, 0.11, 1.32), c_grey_sh)
	_st_box(st, Vector3(-0.70, 13.675, -5.60),  Vector3(0.10, 2.15, 1.32), c_mullion)
	_st_box(st, Vector3( 0.70, 13.675, -5.60),  Vector3(0.10, 2.15, 1.32), c_mullion)
	# Seal 0.46m step-down void beneath Stair S1 top steps (Y in [12.14..12.60], Z in [-5.45..-4.94]) + front riser apron
	_st_box(st, Vector3(-0.70, 12.37,  -5.18),  Vector3(0.10, 0.46, 0.48), c_mullion)
	_st_box(st, Vector3( 0.70, 12.37,  -5.18),  Vector3(0.10, 0.46, 0.48), c_mullion)
	_st_box(st, Vector3( 0.00, 12.37,  -5.46),  Vector3(1.48, 0.46, 0.08), c_mullion)
	# Crisp Bridge-side steel doorway trim framing X in [-0.65..+0.65], Y in [12.60..14.75] (strictly forward of -6.28)
	_st_box(st, Vector3(-0.695, 13.675, -6.305), Vector3(0.09, 2.15, 0.05), c_mullion)
	_st_box(st, Vector3( 0.695, 13.675, -6.305), Vector3(0.09, 2.15, 0.05), c_mullion)
	_st_box(st, Vector3( 0.000, 14.795, -6.305), Vector3(1.48, 0.09, 0.05), c_mullion)
	# Reverse-raked forward windshield mullions (center x = 0 REMOVED -> wide 3.70m unobstructed panoramic bow view!)
	var mullion_xs: Array[float] = [-4.85, -3.45, -1.85, 1.85, 3.45, 4.85]
	for mx: float in mullion_xs:
		var z_bot := -12.24
		var z_top := -12.60
		var x_top := mx * 1.035 if absf(mx) > 4.5 else mx * 1.02
		_st_beam(st, Vector3(mx, 13.52, z_bot), Vector3(x_top, 15.22, z_top), 0.11, 0.13, c_mullion)

	# Side window mullions (door-blocking z = -9.00 pillar DELETED! Only mid-fwd -10.85 & aft corner -6.22!)
	for sx: float in [-1.0, 1.0]:
		for sz_m: float in [-10.85, -6.22]:
			_st_beam(st, Vector3(sx * 4.86, 13.52, sz_m), Vector3(sx * 5.04, 15.22, sz_m), 0.11, 0.13, c_mullion)

		# Upgraded Cantilevered Bridge Observation Wings (|x| = 4.78..6.95, z = -10.80..-6.00, Y = 12.60)
		# 100% clear walkable floor, 4-edge safety railings, Pelorus stand, naval binoculars, lifebuoys & nav lights!
		_st_box(st, Vector3(sx * 5.865, 12.49, -8.40), Vector3(2.18, 0.22, 4.80), c_deck)
		_st_box(st, Vector3(sx * 5.865, 12.36, -8.40), Vector3(2.18, 0.08, 4.80), c_grey_hi)
		for kz: float in [-10.45, -8.40, -6.30]:
			_st_beam(st, Vector3(sx * 5.05, 11.45, kz), Vector3(sx * 6.80, 12.36, kz), 0.16, 0.18, c_grey_sh)
		# Forward stealth windbreak parapet + top stainless safety rail (z = -10.76, |x| = 4.80..6.95)
		_st_box(st, Vector3(sx * 5.875, 12.92, -10.76), Vector3(2.16, 0.64, 0.12), c_grey_hi)
		_add_2tier_railing(st, Vector3(sx * 4.82, 12.60, -10.76), Vector3(sx * 6.92, 12.60, -10.76), 1.06, 3, c_steel_lt)
		# Outer stealth windbreak + top rail along forward observation wing (z = -10.80..-7.60; open aft for stairhead!)
		_st_box(st, Vector3(sx * 6.92, 12.92, -9.20), Vector3(0.12, 0.64, 3.20), c_grey_hi)
		_add_2tier_railing(st, Vector3(sx * 6.92, 12.60, -10.76), Vector3(sx * 6.92, 12.60, -7.60), 1.06, 4, c_steel_lt)
		# Aft edge safety rail returns (flanking 1.45m open 4-step passage |x| = 5.25..6.70 onto 01-Level Gallery!)
		_add_2tier_railing(st, Vector3(sx * 4.82, 12.60, -6.02), Vector3(sx * 5.25, 12.60, -6.02), 1.04, 1, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 6.70, 12.60, -6.02), Vector3(sx * 6.95, 12.60, -6.02), 1.04, 1, c_steel_lt)

		# Pelorus Gyro Bearing Compass Stand at (sx * 5.75, 12.60, -10.22)
		_st_cyl(st, Vector3(sx * 5.75, 13.06, -10.22), 0.18, 0.14, 0.92, c_mullion, 8)
		_st_cyl(st, Vector3(sx * 5.75, 13.56, -10.22), 0.21, 0.21, 0.14, c_brass, 10)
		_st_box(st, Vector3(sx * 5.75, 13.68, -10.22), Vector3(0.05, 0.14, 0.34), c_brass)
		# Pedestal Naval Binoculars ("Big Eyes") at (sx * 6.45, 12.60, -10.22)
		_st_cyl(st, Vector3(sx * 6.45, 13.16, -10.22), 0.14, 0.08, 1.12, c_grey_sh, 8)
		_st_box(st, Vector3(sx * 6.45, 13.74, -10.22), Vector3(0.24, 0.10, 0.12), c_mullion)
		for boff: float in [-0.08, 0.08]:
			_st_cyl(st, Vector3(sx * 6.45 + boff, 13.84, -10.30), 0.048, 0.062, 0.42, c_olive_torp, 8, Vector3(PI * 0.5 - 0.10, 0.0, 0.0))
		# 2 International-Orange Maritime Lifebuoys mounted on outer bridge wing windbreak
		_add_lifebuoy(st, Vector3(sx * 6.78, 13.12, -9.20), sx, c_orange_buoy, c_white_hi)
		_add_lifebuoy(st, Vector3(sx * 6.78, 13.12, -8.30), sx, c_orange_buoy, c_white_hi)
		# Armored Wingtip Navigation Light Fairing (set inboard so Red/Green emissive lenses shine cleanly forward & abeam!)
		_st_box(st, Vector3(sx * 6.90, 13.58, -10.42), Vector3(0.18, 0.32, 0.36), c_mullion)

		# REBUILT FORWARD 2-FLIGHT EXTERIOR STAIRS (Individual Treads, Side Stringers & 2-Tier Handrails!)
		# 1) Lower Flight (Y = 5.40 -> 9.00): hugs superstructure |x| = 5.45..6.35 (leaves outer corridor |x|=6.40..7.30 CLEAR!)
		_add_detailed_stair_flight(st, sx * 5.90, 0.90, -15.60, 5.40, -12.40, 9.00, 14, sx < 0.0, sx > 0.0, c_deck, c_vls_frame, c_steel_lt)
		# Inner grab-rail along superstructure wall for lower flight
		_st_beam(st, Vector3(sx * 5.48, 6.42, -15.60), Vector3(sx * 5.48, 10.02, -12.40), 0.045, 0.045, c_steel_lt)

		# 2) Mid Landing (Y = 9.00, |x| = 5.30..7.85, z = -12.40..-10.40) + brackets & full safety railings
		_st_box(st, Vector3(sx * 6.575, 8.91, -11.40), Vector3(2.55, 0.18, 2.00), c_deck)
		_st_box(st, Vector3(sx * 6.575, 8.79, -11.40), Vector3(2.55, 0.07, 2.00), c_grey_sh)
		for mlz: float in [-12.25, -10.55]:
			_st_beam(st, Vector3(sx * 5.45, 7.65, mlz), Vector3(sx * 7.65, 8.80, mlz), 0.14, 0.16, c_grey_sh)
		_add_2tier_railing(st, Vector3(sx * 7.83, 9.00, -12.40), Vector3(sx * 7.83, 9.00, -10.40), 1.02, 3, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 6.35, 9.00, -12.38), Vector3(sx * 7.83, 9.00, -12.38), 1.02, 2, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 5.35, 9.00, -10.42), Vector3(sx * 6.95, 9.00, -10.42), 1.02, 2, c_steel_lt)

		# 3) Upper Flight (Y = 9.00 -> 12.60): climbs outboard alongside wing (|x| = 6.95..7.85, z = -10.40 -> -7.60)
		#    NEVER pierces the Bridge Wing floor (|x| = 4.80..6.95, z = -10.80..-7.80)!
		_add_detailed_stair_flight(st, sx * 7.40, 0.90, -10.40, 9.00, -7.60, 12.60, 14, sx < 0.0, sx > 0.0, c_deck, c_vls_frame, c_steel_lt)
		_st_beam(st, Vector3(sx * 6.96, 10.02, -10.40), Vector3(sx * 6.96, 13.62, -7.60), 0.045, 0.045, c_steel_lt)

		# 4) Upper Stairhead Landing (Y = 12.60, |x| = 6.95..7.85, z = -7.60..-6.00) opening into Aft Bridge Wing!
		_st_box(st, Vector3(sx * 7.40, 12.49, -6.80), Vector3(0.92, 0.22, 1.60), c_deck)
		_st_box(st, Vector3(sx * 7.40, 12.36, -6.80), Vector3(0.92, 0.08, 1.60), c_grey_hi)
		_st_beam(st, Vector3(sx * 6.95, 11.40, -6.80), Vector3(sx * 7.75, 12.36, -6.80), 0.14, 0.16, c_grey_sh)
		_add_2tier_railing(st, Vector3(sx * 7.83, 12.60, -7.60), Vector3(sx * 7.83, 12.60, -6.02), 1.04, 2, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 6.95, 12.60, -6.02), Vector3(sx * 7.83, 12.60, -6.02), 1.04, 1, c_steel_lt)

		# ----------------------------------------------------------------------
		# 2 NEW 01-LEVEL UPPER OBSERVATION GALLERIES (Y = 11.46m, z = -4.50..+39.00)
		# + 4-Step Bridge Wing Connector + Aft Exterior Stairs -> Helideck Apron!
		# ----------------------------------------------------------------------
		# 4-Step Connector from Aft Bridge Wing (Y = 12.60, z = -6.00) -> 01-Level Gallery (Y = 11.46, z = -4.50)
		_add_detailed_stair_flight(st, sx * 5.975, 1.45, -6.00, 12.60, -4.50, 11.46, 4, sx < 0.0, sx > 0.0, c_deck, c_vls_frame, c_steel_lt)
		# Continuous cantilevered 01-Level Observation Gallery Deck (|x| = 5.00..6.72, z = -4.50..+39.00, Y = 11.46)
		_st_box(st, Vector3(sx * 5.86, 11.37, 17.25), Vector3(1.72, 0.18, 43.50), c_deck)
		_st_box(st, Vector3(sx * 5.86, 11.24, 17.25), Vector3(1.72, 0.08, 43.50), c_grey_hi)
		# Structural diagonal brackets anchoring 01-Level Gallery into superstructure & hangar sides
		for gz: float in [-3.0, 3.0, 9.0, 16.0, 24.0, 31.0, 38.0]:
			_st_beam(st, Vector3(sx * 5.15, 10.35, gz), Vector3(sx * 6.58, 11.24, gz), 0.14, 0.16, c_grey_sh)
		# Continuous 2-tier outer safety railings along full 01-Level Gallery + stairhead aft return
		_add_2tier_railing(st, Vector3(sx * 6.70, 11.46, -4.50), Vector3(sx * 6.70, 11.46, 39.00), 1.04, 18, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 6.20, 11.46, 39.00), Vector3(sx * 6.70, 11.46, 39.00), 1.04, 1, c_steel_lt)
		# Hangar Roof Scenic Observation Deck safety railings flanking Flight-Control Booth (|x|=1.75..5.05, z=46.50)
		_add_2tier_railing(st, Vector3(sx * 1.75, 11.46, 46.50), Vector3(sx * 5.08, 11.46, 46.50), 1.04, 3, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 5.10, 11.46, 39.00), Vector3(sx * 5.10, 11.46, 46.50), 1.04, 4, c_steel_lt)

		# 01-Level Mounted Naval Xenon Searchlights (z = 8.50 & 28.50) & Orange Lifebuoy Boxes (z = 2.00 & 22.00)
		for slz: float in [8.50, 28.50]:
			_st_cyl(st, Vector3(sx * 6.38, 11.92, slz), 0.14, 0.11, 0.92, c_grey_sh, 8)
			_st_box(st, Vector3(sx * 6.38, 12.42, slz), Vector3(0.24, 0.24, 0.24), c_mullion)
			_st_cyl(st, Vector3(sx * 6.46, 12.48, slz), 0.20, 0.18, 0.34, c_steel_lt, 10, Vector3(0.0, 0.0, PI * 0.5))
		for lbz: float in [2.00, 22.00]:
			_st_box(st, Vector3(sx * 6.50, 11.98, lbz), Vector3(0.22, 0.88, 0.88), c_orange_buoy)
			_add_lifebuoy(st, Vector3(sx * 6.36, 12.02, lbz), sx, c_orange_buoy, c_white_hi)

		# Aft Exterior Stairs along Outer Hangar Walls (|x| = 5.25..6.20, z = +39.00 -> +46.80, Y = 11.46 -> 5.40)
		_add_detailed_stair_flight(st, sx * 5.725, 0.95, 39.00, 11.46, 46.80, 5.40, 22, sx < 0.0, sx > 0.0, c_deck, c_vls_frame, c_steel_lt)
		# Inner grab-rail hugging outer hangar wall
		_st_beam(st, Vector3(sx * 5.28, 12.48, 39.00), Vector3(sx * 5.28, 6.42, 46.80), 0.045, 0.045, c_steel_lt)

	# Close inboard gap under Port 01-Level Gallery above Boat Bay roof (x = -5.05..-3.75, z = 10.60..21.40)
	_st_box(st, Vector3(-4.40, 11.37, 16.00), Vector3(1.35, 0.18, 10.80), c_deck)
	_st_box(st, Vector3(-4.40, 11.24, 16.00), Vector3(1.35, 0.08, 10.80), c_grey_hi)
	for bpz: float in [11.20, 16.00, 20.80]:
		_st_cyl(st, Vector3(-5.80, 10.58, bpz), 0.12, 0.12, 1.36, c_grey_sh, 8)

	# 5P-10 Puma Fire-Control Radar & Monolit-34K1 Stealth Radome atop Bridge Roof (Y = 15.68+)
	# 5P-10 Puma forward pedestal + distinctive dome & optical barrel at z = -10.2
	_build_stealth_frustum(st, Vector3(0.0, 15.66, -10.10), Vector2(2.60, 2.50), Vector2(1.90, 1.85), 1.35, c_grey, c_grey_hi)
	_st_ellipsoid(st, Vector3(0.0, 17.75, -10.10), Vector3(1.18, 1.02, 1.18), c_radome, 12, 6)
	_st_cyl(st, Vector3(0.0, 17.55, -11.20), 0.34, 0.38, 0.65, c_aesa_frame, 10, Vector3(PI * 0.5, 0.0, 0.0))
	# Monolit-34K1 long-range targeting stealth radome housing behind Puma (z = -7.0)
	_build_stealth_frustum(st, Vector3(0.0, 15.66, -7.05), Vector2(3.80, 3.40), Vector2(2.80, 2.50), 2.15, c_grey_hi, c_grey)
	_st_ellipsoid(st, Vector3(0.0, 18.65, -7.05), Vector3(1.55, 1.32, 1.55), c_radome, 12, 6)
	# Twin Bridge-Roof SATCOM Domes (port & stbd)
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 3.45, 16.05, -7.80), 0.52, 0.62, 0.78, c_grey_sh, 8)
		_st_ellipsoid(st, Vector3(sx * 3.45, 16.82, -7.80), Vector3(0.76, 0.72, 0.76), c_radome, 10, 6)

	# --------------------------------------------------------------------------
	# E. ICONIC PROJECT 22350 INTEGRATED PYRAMIDAL RADAR MAST (5P-20K POLIMENT AESA!)
	# --------------------------------------------------------------------------
	# Base pedestal rising from superstructure deck Y = 12.60 up to Y = 15.80 (z = -5.50..+4.50)
	# Front (-Z) face split cleanly around Portal 1 doorway (X in [-0.65..+0.65], Y in [12.60..14.75]) and
	# buried bottom (-Y) face omitted so Bridge <-> Deck 02 CIC Stairway S1 is 100% open!
	_build_stealth_frustum_shell(st, Vector3(0.0, 12.60, -0.50), Vector2(8.60, 10.00), Vector2(7.30, 8.40), 3.20, c_grey, c_grey_hi, true, true, false, true, true, false)
	_emit_frustum_z_face_with_opening(st, 12.60, 15.80, -5.50, -4.70, -4.30, 4.30, -3.65, 3.65, -0.65, 0.65, 12.60, 14.75, c_grey, Vector3(0.0, 0.25, -1.0))
	# Main faceted tapered stealth pyramid tower rising from Y = 15.80 to Y = 29.85!
	_build_stealth_frustum(st, Vector3(0.0, 15.80, -0.50), Vector2(7.00, 7.60), Vector2(4.20, 4.50), 8.20, c_grey_hi, c_grey)
	_build_stealth_frustum(st, Vector3(0.0, 24.00, -0.50), Vector2(4.10, 4.40), Vector2(2.35, 2.45), 5.85, c_grey, c_grey_hi)
	# Upper mast cap & Furke-4 rotating radar plinth at Y = 29.85..30.85
	_build_stealth_frustum(st, Vector3(0.0, 29.85, -0.50), Vector2(2.45, 2.55), Vector2(1.90, 1.90), 1.00, c_grey_sh, c_aesa_frame)

	# 4 Angled Greyish-Bronze 5P-20K Poliment AESA Planar Phased-Array Radar Faces (45 deg quadrants!)
	# Placed along the mid-pyramid octagonal/diagonal stealth cheeks (Y = 20.4..24.4)
	var aesa_angles: Array[float] = [PI * 0.25, PI * 0.75, -PI * 0.75, -PI * 0.25]
	for ang_a: float in aesa_angles:
		var dir_xz := Vector3(sin(ang_a), 0.0, cos(ang_a))
		var r_aesa := 2.95
		var pos_a := Vector3(dir_xz.x * r_aesa, 22.15, -0.50 + dir_xz.z * r_aesa)
		# Tilt face slightly upward (~11 deg) matching real Project 22350 pyramidal mast rake!
		var b_a := Basis(Vector3.UP, ang_a) * Basis(Vector3.RIGHT, -0.20)
		var xf_a := Transform3D(b_a, pos_a)
		_st_box_xf(st, xf_a, Vector3(0.0, 0.0, -0.18), Vector3(2.85, 3.45, 0.56), c_aesa_frame)
		_st_box_xf(st, xf_a, Vector3(0.0, 0.0,  0.14), Vector3(2.42, 3.00, 0.14), c_aesa)
		# Lower EW / IFF secondary planar array below each Poliment face
		var pos_ew := Vector3(dir_xz.x * 3.65, 18.25, -0.50 + dir_xz.z * 3.65)
		var xf_ew := Transform3D(b_a, pos_ew)
		_st_box_xf(st, xf_ew, Vector3(0.0, 0.0, 0.0), Vector3(2.15, 1.35, 0.28), c_aesa_frame)
		_st_box_xf(st, xf_ew, Vector3(0.0, 0.0, 0.16), Vector3(1.82, 1.04, 0.08), c_grey_sh)

	# Horizontal stealth radar/comms yardarms on pyramidal mast
	for sx: float in [-1.0, 1.0]:
		_st_beam(st, Vector3(sx * 1.40, 27.60, -0.50), Vector3(sx * 4.45, 28.10, -0.50), 0.16, 0.16, c_steel_lt)
		_st_cyl(st, Vector3(sx * 4.30, 28.90, -0.50), 0.04, 0.02, 2.20, c_steel_lt, 6)

	# --------------------------------------------------------------------------
	# F. MIDSHIP STEALTH FUNNEL, AFT SECONDARY MAST, BOAT-BAY OBSERVATION BALCONY & PAKET-NK RECESSES
	# --------------------------------------------------------------------------
	# Midship stealth hull superstructure block (z = +10.6..+21.4, Y = 5.40..11.46, leaving Port Boat Bay & Balcony OPEN!)
	# Starboard side runs solid to x = +5.75; Port side steps INWARD to x = -3.05 leaving recessed Boat-Bay Balcony x in [-4.60..-3.05]!
	# Buried internal Deck 01 passage faces (-Z/+Z within X in [-2.50..+4.65], Y in [5.40..9.00]) and bottom (-Y) opened seamlessly!
	_build_stealth_frustum_shell(st, Vector3(1.35, 5.40, 16.00), Vector2(8.80, 10.80), Vector2(7.80, 10.20), 6.06, c_grey, c_grey_hi, false, true, false, true, true, false)
	_emit_frustum_z_face_with_opening(st, 5.40, 11.46, 10.60, 10.90, -3.05, 5.75, -2.55, 5.25, -2.50, 4.65, 5.40, 9.00, c_grey, Vector3(0.0, 0.15, -1.0))
	_emit_frustum_z_face_with_opening(st, 5.40, 11.46, 21.40, 21.10, -3.05, 5.75, -2.55, 5.25, -2.50, 4.65, 5.40, 9.00, c_grey, Vector3(0.0, 0.15,  1.0))
	# Seamless inboard superstructure spine closeouts at Z = +10.45 & Z = +21.40 (hollow U-shells, 1.5cm below roof -> 0 Z-fight & 0 internal blocking!)
	_build_spine_closeout_shell(st, Vector3(0.95, 8.422, 10.45), Vector3(7.90, 6.045, 1.80), c_grey, c_grey_hi)
	_build_spine_closeout_shell(st, Vector3(0.95, 8.422, 21.40), Vector3(7.90, 6.045, 0.90), c_grey, c_grey_hi)
	# Flush Boat Bay floor (Y = 5.40) + full-span overhead ceiling slab (x = -7.25..-2.95, Y = 9.36..9.92) covering Boat Bay & Balcony
	_st_box(st, Vector3(-5.20, 5.36, 16.00), Vector3(4.30, 0.08, 10.80), c_deck)
	_st_box(st, Vector3(-5.10, 9.64, 16.00), Vector3(4.30, 0.56, 10.80), c_grey_hi)
	# Twin dark-steel cradle chocks supporting HQ-179-01 at x = -6.40 (strictly clear of Observation Balcony x >= -4.60!)
	for cz: float in [13.80, 18.20]:
		_st_box(st, Vector3(-6.40, 5.52, cz), Vector3(2.15, 0.22, 0.42), c_vls_frame)
	# Recessed Port Boat-Bay Observation Balcony (x = -4.60..-3.05, z = +10.65..+21.35, overlooking HQ-179-01 & Davit!)
	_st_box(st, Vector3(-4.60, 5.41, 16.00), Vector3(0.08, 0.02, 7.95), c_warn_yellow)
	_add_2tier_railing(st, Vector3(-4.68, 5.40, 12.05), Vector3(-4.68, 5.40, 19.95), 1.02, 5, c_steel_lt)
	# Transverse cradle safety guardrails framing open forward/aft balcony walkways (z = 10.65..12.05 & 19.95..21.35)
	_add_2tier_railing(st, Vector3(-7.22, 5.40, 12.05), Vector3(-4.68, 5.40, 12.05), 1.02, 2, c_steel_lt)
	_add_2tier_railing(st, Vector3(-7.22, 5.40, 19.95), Vector3(-4.68, 5.40, 19.95), 1.02, 2, c_steel_lt)
	# Boat Davit Hydraulic Control Console on inner bulkhead (x = -3.16, z = 16.00)
	_st_box(st, Vector3(-3.16, 6.48, 16.00), Vector3(0.24, 0.62, 0.52), c_mullion)
	_st_box(st, Vector3(-3.26, 6.48, 16.00), Vector3(0.05, 0.48, 0.40), c_vls_frame)
	# Midship aft block behind boat bay (starts cleanly at z = +21.40 -> +32.80, Y = 5.40..11.46)
	# Front (-Z) opens buried Sickbay->Berthing passage (X in [-2.50..+4.65], Y in [5.40..9.00], Port Boat Bay aft wall stays solid!);
	# Aft (+Z) opens Portal 3 Hangar doorway (X in [+1.95..+3.25], Y in [5.40..7.55]); buried bottom (-Y) omitted!
	_build_stealth_frustum_shell(st, Vector3(0.0, 5.40, 27.10), Vector2(11.40, 11.40), Vector2(10.00, 10.80), 6.06, c_grey, c_grey_hi, false, true, false, true, true, false)
	_emit_frustum_z_face_with_opening(st, 5.40, 11.46, 21.40, 21.70, -5.70, 5.70, -5.00, 5.00, -2.50, 4.65, 5.40, 9.00, c_grey, Vector3(0.0, 0.15, -1.0))
	_emit_frustum_z_face_with_opening(st, 5.40, 11.46, 32.80, 32.50, -5.70, 5.70, -5.00, 5.00,  1.95, 3.25, 5.40, 7.55, c_grey, Vector3(0.0, 0.15,  1.0))

	# Sloped Stealth Exhaust Funnel Casing & Aft Secondary Pyramidal Mast (z = +13.5..+25.5)
	_build_stealth_frustum(st, Vector3(0.0, 11.45, 16.20), Vector2(7.60, 9.80), Vector2(5.40, 7.60), 4.80, c_grey_hi, c_grey)
	# Twin recessed dark CODAG gas-turbine exhaust ducts atop stealth funnel
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 1.45, 16.55, 16.00), Vector3(1.45, 0.72, 3.80), c_exhaust)
	# Aft secondary stealth pyramidal mast (z = +21.8..+24.6, rising to Y = 23.6 + top spar to Y = 27.2!)
	_build_stealth_frustum(st, Vector3(0.0, 11.45, 22.80), Vector2(5.20, 4.60), Vector2(2.60, 2.40), 10.40, c_grey, c_grey_hi)
	_st_cyl(st, Vector3(0.0, 24.45, 22.80), 0.24, 0.14, 5.40, c_steel_lt, 8)
	# Aft mast SATCOM radome & EW pods
	_st_ellipsoid(st, Vector3(0.0, 22.55, 21.80), Vector3(0.88, 0.84, 0.88), c_radome, 10, 6)
	for sx: float in [-1.0, 1.0]:
		_st_beam(st, Vector3(sx * 0.65, 23.80, 22.80), Vector3(sx * 3.15, 24.15, 22.80), 0.12, 0.12, c_steel_lt)

	# Port & Starboard Paket-NK 324mm Torpedo Bay Recesses & 4 Launch Tube Muzzles (z = 25.50, behind TorpDoorPort/Stbd)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 7.36, 4.02, 25.50), Vector3(0.72, 1.72, 3.60), c_dark_well)
		for ti: int in range(4):
			var tz_t: float = 24.25 + float(ti) * 0.84
			_st_cyl(st, Vector3(sx * 7.42, 4.02, tz_t), 0.22, 0.22, 0.65, c_steel_lt, 8, Vector3(0.0, 0.0, PI * 0.5))

	# --------------------------------------------------------------------------
	# G. DETAILED WALKABLE 9.0m x 13.8m HELICOPTER HANGAR (+0 DC) & MAIN-DECK RAILINGS
	# --------------------------------------------------------------------------
	# Hollow enclosed hangar walls around HANGAR_STOW_LOCAL = (0, 5.44, 40.5):
	# Interior clear cavity: x in [-4.50..+4.50], y in [5.42..10.74], z in [+33.70..+47.50]
	# Outer bottom cheek tucked to |x| = 5.22 so Aft Exterior Stairs (|x| = 5.25..6.20) have 0% wall clipping!
	for sx: float in [-1.0, 1.0]:
		var x_ob: float = sx * 5.22
		var x_ot: float = sx * 5.05
		var x_in: float = sx * 4.50
		var z_f: float = 32.80
		var z_a: float = 47.50
		var y_b: float = 5.40
		var y_t: float = 11.46
		# Outer stealth sloped cheek
		_st_quad_outward(st,
			Vector3(x_ob, y_b, z_f), Vector3(x_ob, y_b, z_a),
			Vector3(x_ot, y_t, z_a), Vector3(x_ot, y_t, z_f),
			c_grey, Vector3(sx, 0.15, 0.0))
		# Inner hangar bright-grey wall
		_st_quad_outward(st,
			Vector3(x_in, y_b, z_f), Vector3(x_in, y_t, z_f),
			Vector3(x_in, y_t, z_a), Vector3(x_in, y_b, z_a),
			c_hangar_int, Vector3(-sx, 0.0, 0.0))
		# Aft door jamb facing +Z (framing rolling hangar door width 7.40m -> x in [-3.70..+3.70])
		_st_quad_outward(st,
			Vector3(x_ob, y_b, z_a), Vector3(sx * 3.70, y_b, z_a),
			Vector3(sx * 3.70, y_t, z_a), Vector3(x_ot, y_t, z_a),
			c_grey_sh, Vector3.BACK)
		_st_quad_outward(st,
			Vector3(sx * 3.70, y_b, z_a), Vector3(x_in, y_b, z_a),
			Vector3(x_in, y_t, z_a), Vector3(sx * 3.70, y_t, z_a),
			c_grey_sh, Vector3(-sx, 0.0, 0.0))
		# Vertical steel roller-shutter side guide track flanking aft opening
		_st_box(st, Vector3(sx * 3.74, 8.06, 47.42), Vector3(0.14, 5.36, 0.22), c_mullion)

	# Hangar roof slab (Y = 10.74..11.46, z = 32.50..47.50 flush w/ midship aft block!) leaving full Y = 10.51m vertical clearance!
	_st_box(st, Vector3(0.0, 11.10, 40.00), Vector3(10.10, 0.72, 15.00), c_grey_hi)
	_st_box(st, Vector3(0.0, 10.72, 40.60), Vector3(8.98, 0.06, 13.75), c_hangar_int)
	# Rolled shutter drum cassette tucked inside aft lintel (Y = 10.78..11.04)
	_st_cyl(st, Vector3(0.0, 10.86, 47.20), 0.22, 0.22, 7.56, c_mullion, 8, Vector3(0.0, 0.0, PI * 0.5))
	# Forward hangar interior bulkhead (inner face z = 33.70, Z in [33.10..33.70]) split cleanly around Portal 3
	# Cut edges sit 2cm outside dark-steel jamb lining (0 Z-fighting!) leaving clean X in [+1.95..+3.25], Y in [5.46..7.55]
	_st_box(st, Vector3(-1.31, 8.08,  33.40), Vector3(6.48, 5.36, 0.60), c_hangar_int)
	_st_box(st, Vector3( 3.91, 8.08,  33.40), Vector3(1.28, 5.36, 0.60), c_hangar_int)
	_st_box(st, Vector3( 2.60, 9.165, 33.40), Vector3(1.34, 3.19, 0.60), c_hangar_int)
	# Portal 3 Dark-Steel Watertight Doorway Frame Tunnel bridging Crew Berthing (Z = 32.38) to Hangar (Z = 33.72)
	_st_box(st, Vector3(1.90, 6.485, 33.05), Vector3(0.10, 2.13, 1.34), c_mullion)
	_st_box(st, Vector3(3.30, 6.485, 33.05), Vector3(0.10, 2.13, 1.34), c_mullion)
	_st_box(st, Vector3(2.60, 7.600, 33.05), Vector3(1.50, 0.10, 1.34), c_mullion)
	_st_box(st, Vector3(2.60, 5.430, 33.05), Vector3(1.50, 0.06, 1.34), c_deck)
	_st_box(st, Vector3(2.60, 5.468, 33.70), Vector3(1.30, 0.016, 0.14), c_warn_yellow)
	# Hangar-side doorway trim & compartment sign bracket framing Portal 3 (X = +2.60, strictly aft of Z = 33.72)
	_st_box(st, Vector3(1.905, 6.475, 33.76), Vector3(0.09, 2.15, 0.08), c_mullion)
	_st_box(st, Vector3(3.295, 6.475, 33.76), Vector3(0.09, 2.15, 0.08), c_mullion)
	_st_box(st, Vector3(2.600, 7.600, 33.76), Vector3(1.48, 0.10, 0.08), c_mullion)
	_st_box(st, Vector3(2.600, 7.78, 33.75), Vector3(1.06, 0.22, 0.10), c_mullion)
	_st_box(st, Vector3(0.0, 5.42, 40.60), Vector3(8.98, 0.06, 13.80), c_helideck)
	for rx: float in [-0.68, 0.68]:
		_st_box(st, Vector3(rx, 5.455, 44.50), Vector3(0.10, 0.025, 19.00), c_steel_lt)
	# Hangar roof flight-control booth overlooking stern helideck
	_st_box(st, Vector3(0.0, 12.15, 45.80), Vector3(3.40, 1.38, 2.20), c_grey_sh)

	# --- RICH WALKABLE HANGAR INTERIOR DETAILS (All tucked |x| in [4.08..4.48] or overhead, +0 DC!) ---
	# 1) Structural steel side wall I-ribs, ceiling cross-beams & overhead pipe conduits
	for hrz: float in [34.80, 37.20, 39.60, 42.00, 44.40, 46.60]:
		for sx: float in [-1.0, 1.0]:
			_st_box(st, Vector3(sx * 4.42, 8.06, hrz), Vector3(0.16, 5.28, 0.16), c_grey_sh)
		_st_box(st, Vector3(0.0, 10.65, hrz), Vector3(8.92, 0.14, 0.16), c_grey_sh)
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 4.42, 8.42, 40.60), 0.05, 0.05, 13.0, c_red_equip, 6, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(sx * 4.42, 8.76, 40.60), 0.045, 0.045, 13.0, c_warn_yellow, 6, Vector3(PI * 0.5, 0.0, 0.0))
		# Ceiling LED strip dark housing frames (emissive light tubes in EmissiveLights!)
		for lz_led: float in [35.50, 38.80, 42.10, 45.40]:
			_st_box(st, Vector3(sx * 2.85, 10.71, lz_led), Vector3(0.32, 0.07, 2.20), c_mullion)

	# 2) Yellow Overhead Engine Crane + Chain Hoist (Y = 9.85..10.22m, strictly clear above Ka-27PL peak 9.69m!)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 4.35, 9.94, 40.50), Vector3(0.24, 0.22, 12.60), c_vls_frame)
	for cz_cr: float in [35.40, 36.10]:
		_st_box(st, Vector3(0.0, 10.06, cz_cr), Vector3(8.62, 0.28, 0.20), c_warn_yellow)
		_st_box(st, Vector3(0.0, 9.90, cz_cr), Vector3(8.62, 0.06, 0.28), c_mullion)
	# Trolley hoist car parked cleanly off-center at x = -2.85 (clear of Ka-27PL centerline!)
	_st_box(st, Vector3(-2.85, 9.85, 35.75), Vector3(0.76, 0.28, 0.96), c_warn_yellow)
	_st_cyl(st, Vector3(-2.85, 9.72, 35.75), 0.16, 0.16, 0.48, c_mullion, 8, Vector3(0.0, 0.0, PI * 0.5))
	for ch_z: float in [35.63, 35.87]:
		_st_beam(st, Vector3(-2.85, 9.64, ch_z), Vector3(-2.85, 8.58, ch_z), 0.032, 0.032, c_steel_lt)
	_st_box(st, Vector3(-2.85, 8.52, 35.75), Vector3(0.22, 0.24, 0.32), c_warn_yellow)
	_st_box(st, Vector3(-2.85, 8.34, 35.75), Vector3(0.10, 0.18, 0.14), c_mullion)

	# 3) Starboard Maintenance Workbench + Pegboard & 2 Red Mechanic Tool Cabinets (x = +4.08..+4.48)
	_st_box(st, Vector3(4.26, 5.84, 36.60), Vector3(0.46, 0.80, 2.40), c_grey_sh)
	_st_box(st, Vector3(4.24, 6.28, 36.60), Vector3(0.52, 0.08, 2.48), c_worktop)
	_st_box(st, Vector3(4.14, 6.40, 35.85), Vector3(0.18, 0.18, 0.24), c_mullion)  # Bench vice
	_st_box(st, Vector3(4.46, 7.05, 36.60), Vector3(0.05, 1.05, 2.30), c_mullion)  # Wall tool pegboard
	for tz_tool: float in [35.9, 36.3, 36.8, 37.3]:
		_st_box(st, Vector3(4.42, 7.12, tz_tool), Vector3(0.03, 0.36, 0.08), c_steel_lt)
	for cz_cab: float in [38.45, 39.35]:
		_st_box(st, Vector3(4.27, 5.96, cz_cab), Vector3(0.44, 1.04, 0.78), c_red_equip)
		for dy_dr: float in [5.62, 5.82, 6.02, 6.22, 6.38]:
			_st_box(st, Vector3(4.04, dy_dr, cz_cab), Vector3(0.03, 0.035, 0.64), c_steel_lt)

	# 4) Port Spare Paket-NK 324mm ASW Torpedo Rack w/ 2 Stacked Torpedoes (x = -4.10..-4.48, z = 36.1..39.7)
	for rkz: float in [36.75, 39.05]:
		_st_box(st, Vector3(-4.26, 6.18, rkz), Vector3(0.44, 1.50, 0.12), c_warn_yellow)
	for ty_torp: float in [6.02, 6.56]:
		_st_cyl(st, Vector3(-4.26, ty_torp, 37.90), 0.162, 0.162, 2.85, c_olive_torp, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_ellipsoid(st, Vector3(-4.26, ty_torp, 36.44), Vector3(0.16, 0.16, 0.24), c_brass, 8, 5)
		_st_cyl(st, Vector3(-4.26, ty_torp, 36.78), 0.166, 0.166, 0.16, c_red_equip, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st, Vector3(-4.26, ty_torp, 39.36), Vector3(0.32, 0.32, 0.22), c_mullion)

	# 5) Port RGB-16 Sonobuoy Storage Rack w/ 12 Canisters (x = -4.16..-4.48, z = 41.4..43.8)
	_st_box(st, Vector3(-4.32, 6.36, 42.60), Vector3(0.36, 1.84, 2.38), c_vls_frame)
	for sr_y: float in [5.95, 6.72]:
		for si_b: int in range(6):
			var sz_b: float = 41.68 + float(si_b) * 0.365
			_st_cyl(st, Vector3(-4.28, sr_y, sz_b), 0.078, 0.078, 0.62, c_steel_lt, 8)
			_st_cyl(st, Vector3(-4.28, sr_y + 0.32, sz_b), 0.080, 0.080, 0.09, c_orange_buoy if (si_b % 2 == 0) else c_warn_yellow, 8)

	# 6) 2 Red Foam Firefighting Hose Reels & Twin AFFF Extinguishers Flanking Aft Doorway (x = +-4.26, z = 45.60)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 4.34, 6.62, 45.60), Vector3(0.28, 0.84, 0.84), c_red_equip)
		_st_cyl(st, Vector3(sx * 4.22, 6.62, 45.60), 0.28, 0.28, 0.14, c_white_hi, 12, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(sx * 4.20, 6.62, 45.60), 0.10, 0.10, 0.16, c_red_equip, 8, Vector3(0.0, 0.0, PI * 0.5))
		for ez_f: float in [45.32, 45.88]:
			_st_cyl(st, Vector3(sx * 4.30, 5.80, ez_f), 0.11, 0.11, 0.72, c_red_equip, 8)
			_st_cyl(st, Vector3(sx * 4.30, 6.20, ez_f), 0.04, 0.04, 0.10, c_brass, 6)

	# 7) Yellow-Black Safety Floor Stripes inside Hangar
	for sx: float in [-1.0, 1.0]:
		for fi: int in range(13):
			var fz: float = 34.40 + float(fi) * 1.02
			_st_box(st, Vector3(sx * 3.85, 5.455, fz), Vector3(0.14, 0.014, 0.62), c_warn_yellow if (fi % 2 == 0) else c_boottop)
	for ti_s: int in range(9):
		var tx: float = -3.20 + float(ti_s) * 0.80
		_st_box(st, Vector3(tx, 5.455, 47.25), Vector3(0.48, 0.014, 0.18), c_warn_yellow if (ti_s % 2 == 0) else c_boottop)
	_st_box(st, Vector3(2.60, 5.455, 34.25), Vector3(1.50, 0.014, 0.14), c_warn_yellow)

	# (Old decorative closed bulkhead door at (0, 6.48, 33.83) removed -> replaced by real open Portal 3 at X = +2.60!)

	# Stern Helideck Angled Safety Perimeter Netting (port, starboard, and stern transom!)
	for sx: float in [-1.0, 1.0]:
		var net_pts: Array[Vector3] = [
			Vector3(sx * 7.05, 5.38, 48.20),
			Vector3(sx * 6.80, 5.38, 54.00),
			Vector3(sx * 6.48, 5.38, 59.50),
			Vector3(sx * 5.95, 5.38, 64.20),
			Vector3(sx * 5.35, 5.38, 67.40),
		]
		for ni: int in range(net_pts.size() - 1):
			var a: Vector3 = net_pts[ni]
			var b: Vector3 = net_pts[ni + 1]
			var a_out := a + Vector3(sx * 1.15, -0.34, 0.0)
			var b_out := b + Vector3(sx * 1.15, -0.34, 0.0)
			_st_beam(st, a_out, b_out, 0.09, 0.09, c_net_steel)
			_st_beam(st, a, a_out, 0.08, 0.08, c_net_steel)
			_st_beam(st, (a + b) * 0.5, (a_out + b_out) * 0.5, 0.06, 0.06, c_net_steel)
			_st_quad_outward(st, a, b, b_out, a_out, Color(0.32, 0.36, 0.40), Vector3(sx * 0.3, 1.0, 0.0))
	# Stern transom safety net
	var st_l := Vector3(-5.25, 5.38, 67.45)
	var st_r := Vector3( 5.25, 5.38, 67.45)
	var st_lo := Vector3(-5.25, 5.04, 68.55)
	var st_ro := Vector3( 5.25, 5.04, 68.55)
	_st_beam(st, st_lo, st_ro, 0.09, 0.09, c_net_steel)
	for ti: int in range(5):
		var u: float = float(ti) / 4.0
		_st_beam(st, st_l.lerp(st_r, u), st_lo.lerp(st_ro, u), 0.07, 0.07, c_net_steel)

	# COMPLETE MAIN-DECK 2-TIER SAFETY RAILINGS (VLS Deck + Starboard 2.4m Gangway Gate + Port Pilot Gate!)
	for sx: float in [-1.0, 1.0]:
		# VLS Deck perimeter railings following stealth sheer contour (z = -39.90..-15.50)
		_add_2tier_railing(st, Vector3(sx * 6.26, 5.48, -39.90), Vector3(sx * 6.95, 5.40, -32.85), 1.02, 3, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 6.95, 5.40, -32.85), Vector3(sx * 7.26, 5.40, -25.50), 1.02, 3, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 7.26, 5.40, -25.50), Vector3(sx * 7.36, 5.40, -18.00), 1.02, 3, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 7.36, 5.40, -18.00), Vector3(sx * 7.36, 5.40, -15.50), 1.02, 1, c_steel_lt)
		# Aft corridor railings tapering cleanly with sheer (z = 21.50..47.40 -> |x| = 7.26 -> 6.95)
		_add_2tier_railing(st, Vector3(sx * 7.26, 5.40, 21.50), Vector3(sx * 6.95, 5.40, 47.40), 1.02, 10, c_steel_lt)

	# Starboard Midship Railing w/ OPEN 2.40m Pier Gangway Gate (z in [-1.20..+1.20]) + closed midship span [10.50..21.50]!
	_add_2tier_railing(st, Vector3(7.36, 5.40, -15.50), Vector3(7.36, 5.40, -1.20), 1.02, 6, c_steel_lt)
	_add_2tier_railing(st, Vector3(7.36, 5.40,   1.20), Vector3(7.36, 5.40, 10.50), 1.02, 4, c_steel_lt)
	_add_2tier_railing(st, Vector3(7.36, 5.40,  10.50), Vector3(7.26, 5.40, 21.50), 1.02, 4, c_steel_lt)
	for gz_post: float in [-1.20, 1.20]:
		_st_box(st, Vector3(7.36, 5.96, gz_post), Vector3(0.10, 1.12, 0.10), c_vls_frame)
		_st_box(st, Vector3(7.36, 6.46, gz_post), Vector3(0.12, 0.12, 0.12), c_warn_yellow)

	# Port Midship Railing w/ OPEN 1.20m Sea Pilot-Ladder Gate (z in [+3.40..+4.60])!
	_add_2tier_railing(st, Vector3(-7.36, 5.40, -15.50), Vector3(-7.36, 5.40,  3.40), 1.02, 8, c_steel_lt)
	_add_2tier_railing(st, Vector3(-7.36, 5.40,   4.60), Vector3(-7.36, 5.40, 10.50), 1.02, 3, c_steel_lt)
	for pz_post: float in [3.40, 4.60]:
		_st_box(st, Vector3(-7.36, 5.95, pz_post), Vector3(0.09, 1.10, 0.09), c_vls_frame)
		_st_box(st, Vector3(-7.36, 6.44, pz_post), Vector3(0.11, 0.10, 0.11), c_orange_buoy)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = m
	return m


# ==============================================================================
# 2. PROCEDURAL 1024x512 LIVERY ATLAS (2.66 MB VRAM) & CONFORMAL DECAL MESH (1 DC)
# ==============================================================================

static func _get_or_build_livery_texture() -> ImageTexture:
	if _cached_livery_tex != null:
		return _cached_livery_tex

	# 1024x512 RGBA8 with mipmaps = 1024 * 512 * 4 * 1.333 = 2.66 MB (<= 2.7 MB VRAM!)
	const W: int = 1024
	const H: int = 512
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_white  := Color(0.95, 0.96, 0.97, 1.0)
	var c_shadow := Color(0.14, 0.17, 0.21, 1.0)
	var c_yellow := Color(0.96, 0.80, 0.14, 1.0)
	var c_red    := Color(0.86, 0.11, 0.12, 1.0)
	var c_gold   := Color(0.98, 0.84, 0.14, 1.0)
	var c_navy   := Color(0.08, 0.18, 0.42, 1.0)

	# PATCH A (x: 0..480, y: 0..240): Bold White Pennant Number "179" w/ Crisp Dark Naval Shadow!
	_img_draw_text_bold(img, "179", 80.0, 32.0, 108.0, 178.0, 28.0, 26.0, c_shadow)
	_img_draw_text_bold(img, "179", 74.0, 26.0, 108.0, 178.0, 28.0, 24.0, c_white)

	# PATCH B (x: 0..512, y: 256..384): Crisp Stern Transom "HQ-179 ĐINH TIÊN HOÀNG"
	_img_draw_text_bold(img, "HQ-179", 170.0, 266.0, 24.0, 40.0, 8.0, 6.0, c_white)
	_img_draw_text_bold(img, "ĐINH TIÊN HOÀNG", 72.0, 324.0, 22.0, 44.0, 7.5, 5.5, c_white)

	# PATCH C (x: 0..256, y: 392..508): Vietnam People's Navy Red-Gold Flag & Star Crest
	_img_fill_rect(img, 8.0, 400.0, 152.0, 496.0, c_red)
	_img_fill_star5(img, 80.0, 448.0, 30.0, 11.5, c_gold)
	# Naval Star Shield beside Flag
	_img_fill_circle(img, 206.0, 448.0, 44.0, c_gold)
	_img_fill_circle(img, 206.0, 448.0, 38.0, c_navy)
	_img_fill_circle(img, 206.0, 448.0, 26.0, c_red)
	_img_fill_star5(img, 206.0, 448.0, 21.0, 8.2, c_gold)

	# PATCH D (x: 264..496, y: 392..508): VLS Hazard Stencil & Deck Safety Stripe
	_img_fill_rect(img, 272.0, 404.0, 488.0, 418.0, c_yellow)
	_img_fill_rect(img, 272.0, 488.0, 488.0, 502.0, c_yellow)
	_img_draw_text_bold(img, "VLS DANGER", 282.0, 430.0, 14.0, 44.0, 5.5, 4.0, c_yellow)

	# PATCH E (x: 512..1024, y: 0..512): Full Stern Helideck Aiming Circle + Giant Yellow "H" + White Landing Grid!
	var hcx: float = 768.0
	var hcy: float = 256.0
	# Outer white deck safety boundary square & corner brackets
	_img_thick_line(img, 534.0, 22.0, 1002.0, 22.0, 4.5, c_white)
	_img_thick_line(img, 534.0, 490.0, 1002.0, 490.0, 4.5, c_white)
	_img_thick_line(img, 534.0, 22.0, 534.0, 490.0, 4.5, c_white)
	_img_thick_line(img, 1002.0, 22.0, 1002.0, 490.0, 4.5, c_white)
	# Fore-aft white centerline approach lineup stripe
	_img_thick_line(img, hcx, 26.0, hcx, 72.0, 5.0, c_white)
	_img_thick_line(img, hcx, 440.0, hcx, 486.0, 5.0, c_white)
	# White outer touchdown circle + Yellow inner aiming circle
	_img_ring(img, hcx, hcy, 178.0, 194.0, c_white)
	_img_ring(img, hcx, hcy, 148.0, 160.0, c_yellow)
	# Harpoon / landing grid crosshairs inside circle (subtle white NATO/Russian helideck grid)
	for gi: int in [-56, -28, 28, 56]:
		_img_thick_line(img, hcx - 64.0, hcy + float(gi), hcx + 64.0, hcy + float(gi), 1.6, Color(0.85, 0.88, 0.90, 0.85))
		_img_thick_line(img, hcx + float(gi), hcy - 64.0, hcx + float(gi), hcy + 64.0, 1.6, Color(0.85, 0.88, 0.90, 0.85))
	# Giant crisp yellow "H" centered at (hcx, hcy)
	_img_fill_rect(img, hcx - 72.0, hcy - 98.0, hcx - 38.0, hcy + 98.0, c_yellow)
	_img_fill_rect(img, hcx + 38.0, hcy - 98.0, hcx + 72.0, hcy + 98.0, c_yellow)
	_img_fill_rect(img, hcx - 56.0, hcy - 18.0, hcx + 56.0, hcy + 18.0, c_yellow)
	# Crisp "179" white helideck deck-number stencil at aft edge
	_img_draw_text_bold(img, "179", hcx - 46.0, 444.0, 22.0, 34.0, 10.0, 5.5, c_white)

	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	_cached_livery_tex = ImageTexture.create_from_image(img)
	return _cached_livery_tex


static func _get_or_build_livery_mesh() -> ArrayMesh:
	if _cached_livery_mesh != null:
		return _cached_livery_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var inv_w: float = 1.0 / 1024.0
	var inv_h: float = 1.0 / 512.0

	# 1. Port & Starboard Bow Pennant Number "179" conforming cleanly to stealth tumblehome bow (z = -54.5..-43.0)
	var uv_179 := Rect2(8.0 * inv_w, 8.0 * inv_h, 464.0 * inv_w, 224.0 * inv_h)
	for side_sign: float in [-1.0, 1.0]:
		_add_hull_conformal_decal(st, side_sign, -54.0, -43.5, 2.75, 5.35, 6, 3, uv_179, false, 0.065)

		# 2. Vietnam Naval Flag & Crest Emblem on Forward Superstructure Sides (z = -10.2..-5.8, Y = 8.35..10.25)
		var uv_crest := Rect2(4.0 * inv_w, 396.0 * inv_h, 248.0 * inv_w, 108.0 * inv_h)
		var sx_b: float = side_sign * 5.44
		var sx_t: float = side_sign * 5.24
		if side_sign > 0.0:
			_st_uv_quad(st,
				Vector3(sx_b, 8.35, -5.80), Vector3(sx_t, 10.25, -5.80),
				Vector3(sx_t, 10.25, -10.20), Vector3(sx_b, 8.35, -10.20),
				Vector2(uv_crest.position.x, uv_crest.end.y),
				Vector2(uv_crest.position.x, uv_crest.position.y),
				Vector2(uv_crest.end.x, uv_crest.position.y),
				Vector2(uv_crest.end.x, uv_crest.end.y))
		else:
			_st_uv_quad(st,
				Vector3(sx_b, 8.35, -10.20), Vector3(sx_t, 10.25, -10.20),
				Vector3(sx_t, 10.25, -5.80), Vector3(sx_b, 8.35, -5.80),
				Vector2(uv_crest.position.x, uv_crest.end.y),
				Vector2(uv_crest.position.x, uv_crest.position.y),
				Vector2(uv_crest.end.x, uv_crest.position.y),
				Vector2(uv_crest.end.x, uv_crest.end.y))

	# 3. Stern Transom Lettering "HQ-179 ĐINH TIÊN HOÀNG" (z = +67.57, facing +Z)
	var uv_stern := Rect2(8.0 * inv_w, 260.0 * inv_h, 496.0 * inv_w, 120.0 * inv_h)
	_st_uv_quad(st,
		Vector3(-3.80, 2.35, 67.57), Vector3(-3.80, 4.35, 67.57),
		Vector3( 3.80, 4.35, 67.57), Vector3( 3.80, 2.35, 67.57),
		Vector2(uv_stern.position.x, uv_stern.end.y),
		Vector2(uv_stern.position.x, uv_stern.position.y),
		Vector2(uv_stern.end.x, uv_stern.position.y),
		Vector2(uv_stern.end.x, uv_stern.end.y))

	# 4. Stern Helideck Yellow "H" + Aiming Circle + White Landing Grid (centered at HELIDECK_PAD_LOCAL z = 57.0!)
	var uv_heli := Rect2(518.0 * inv_w, 6.0 * inv_h, 500.0 * inv_w, 500.0 * inv_h)
	var hc := Vector3(0.0, HELIDECK_Y + 0.022, 57.00)
	var hx_r: float = 5.95
	var hz_r: float = 7.45
	_st_uv_quad(st,
		hc + Vector3(-hx_r, 0.0,  hz_r), hc + Vector3(-hx_r, 0.0, -hz_r),
		hc + Vector3( hx_r, 0.0, -hz_r), hc + Vector3( hx_r, 0.0,  hz_r),
		Vector2(uv_heli.position.x, uv_heli.end.y),
		Vector2(uv_heli.position.x, uv_heli.position.y),
		Vector2(uv_heli.end.x, uv_heli.position.y),
		Vector2(uv_heli.end.x, uv_heli.end.y))

	# 5. VLS Safety Hazard Stencil Strip on Deck Forward of UKSK Bay (z = -37.20)
	var uv_vls := Rect2(268.0 * inv_w, 396.0 * inv_h, 224.0 * inv_w, 108.0 * inv_h)
	_st_uv_quad(st,
		Vector3(-2.40, MAIN_DECK_Y + 0.028, -36.45), Vector3(-2.40, MAIN_DECK_Y + 0.028, -37.65),
		Vector3( 2.40, MAIN_DECK_Y + 0.028, -37.65), Vector3( 2.40, MAIN_DECK_Y + 0.028, -36.45),
		Vector2(uv_vls.position.x, uv_vls.end.y),
		Vector2(uv_vls.position.x, uv_vls.position.y),
		Vector2(uv_vls.end.x, uv_vls.position.y),
		Vector2(uv_vls.end.x, uv_vls.end.y))

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_livery_mat())
	_cached_livery_mesh = m
	return m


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
	var pts: Array[Array] = []
	for ci: int in range(cols + 1):
		var col_pts: Array[Vector3] = []
		var fu: float = float(ci) / float(cols)
		var pz: float = lerpf(z_aft, z_fwd, fu) if side_sign > 0.0 else lerpf(z_fwd, z_aft, fu)
		for ri: int in range(rows + 1):
			var fv: float = float(ri) / float(rows)
			var py: float = lerpf(y_bot, y_top, fv)
			var q: Dictionary = _query_tumblehome_surface(pz, py, side_sign)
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
		for ri: int in range(rows):
			var v_bot: float = uv_rect.position.y + (1.0 - float(ri) / float(rows)) * uv_rect.size.y
			var v_top: float = uv_rect.position.y + (1.0 - float(ri + 1) / float(rows)) * uv_rect.size.y
			_st_uv_quad(st,
				pts[ci][ri], pts[ci][ri + 1], pts[ci + 1][ri + 1], pts[ci + 1][ri],
				Vector2(uu0, v_bot), Vector2(uu0, v_top), Vector2(uu1, v_top), Vector2(uu1, v_bot))


# ==============================================================================
# 3. VISIBLE BRIDGE INTERIOR, GLASS & EMISSIVE LIGHTS (3 DC TOTAL, 0 DYNAMIC LIGHTS)
# ==============================================================================

static func _get_or_build_bridge_interior_mesh() -> ArrayMesh:
	if _cached_bridge_int_mesh != null:
		return _cached_bridge_int_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_floor   := Color(0.20, 0.24, 0.28)
	var c_console := Color(0.18, 0.22, 0.27)
	var c_top     := Color(0.26, 0.31, 0.37)
	var c_dark    := Color(0.11, 0.13, 0.16)
	var c_chair   := Color(0.16, 0.20, 0.26)
	var c_ceiling := Color(0.76, 0.80, 0.84)
	var c_brass   := Color(0.82, 0.66, 0.22)

	# Bridge interior deck & ceiling soffit (ceiling Y = 15.10..15.16m, strictly below roof frustum 15.18m!)
	_st_box(st, Vector3(0.0, 12.62, -9.20), Vector3(9.30, 0.08, 6.00), c_floor)
	_st_box(st, Vector3(0.0, 15.13, -9.20), Vector3(9.35, 0.06, 6.05), c_ceiling)

	# U-shaped Wraparound Russian Naval Integrated Bridge Console (Y = 12.64..13.56, z = -11.75..-10.82)
	_st_box(st, Vector3(0.0, 13.06, -11.30), Vector3(7.40, 0.86, 0.86), c_console)
	_st_box(st, Vector3(0.0, 13.53, -11.34), Vector3(7.50, 0.10, 0.96), c_top, Vector3(0.12, 0.0, 0.0))
	# Ruggedized dark monitor backing housings strictly behind BridgeECDISPanels (4.9cm clearance -> 0 z-fight on Metal!)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.25, 13.76, -11.47), Vector3(2.24, 0.44, 0.10), c_dark, Vector3(-0.60, 0.0, 0.0))
		_st_box(st, Vector3(sx * 3.85, 13.06, -10.35), Vector3(0.84, 0.86, 1.85), c_console, Vector3(0.0, sx * 0.24, 0.0))
		_st_box(st, Vector3(sx * 3.85, 13.52, -10.35), Vector3(0.90, 0.08, 1.92), c_top, Vector3(0.0, sx * 0.24, 0.0))
	# Central helm pedestal (top Y = 13.52) & brass EOT housing (top Y = 13.68, lever pivot Y = 13.69 clear above console!)
	_st_box(st, Vector3(0.0, 13.09, -10.94), Vector3(1.60, 0.86, 0.40), c_dark)
	_st_box(st, Vector3(0.61, 13.60, -10.76), Vector3(0.32, 0.16, 0.36), c_brass)

	# Slim overhead bridge repeater housing tucked flush against ceiling/windshield top (frees 100% windshield sightline!)
	_st_box(st, Vector3(0.0, 15.09, -12.16), Vector3(3.40, 0.09, 0.20), c_dark)

	# Captain & Watch-Officer Chairs flanking bridge centerline (x = +-1.95, z = -9.55 -> clear of cam!)
	for sx: float in [-1.0, 1.0]:
		var cx: float = sx * 1.95
		_st_cyl(st, Vector3(cx, 12.88, -9.55), 0.24, 0.14, 0.52, c_dark, 8)
		_st_box(st, Vector3(cx, 13.18, -9.55), Vector3(0.58, 0.12, 0.56), c_chair)
		_st_box(st, Vector3(cx, 13.64, -9.28), Vector3(0.56, 0.82, 0.12), c_chair, Vector3(-0.12, 0.0, 0.0))
		_st_box(st, Vector3(cx, 14.12, -9.24), Vector3(0.34, 0.22, 0.10), c_dark)

	# Aft Tactical Chart & Navigation Desk along z = -6.75
	_st_box(st, Vector3(-2.20, 13.08, -6.78), Vector3(2.40, 0.92, 0.84), c_console)
	_st_box(st, Vector3( 2.20, 13.08, -6.78), Vector3(2.40, 0.92, 0.84), c_console)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_interior_mat())
	_cached_bridge_int_mesh = m
	return m


static func _get_or_build_glass_mesh() -> ArrayMesh:
	if _cached_glass_mesh != null:
		return _cached_glass_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_bridge_g := Color(0.18, 0.34, 0.44, 0.22)
	var c_aft_g    := Color(0.14, 0.28, 0.38, 0.42)

	# Reverse-raked forward bridge panoramic windshield (z_bot = -12.24, z_top = -12.60)
	_st_quad_outward(st,
		Vector3(-4.85, 13.54, -12.24), Vector3( 4.85, 13.54, -12.24),
		Vector3( 5.02, 15.20, -12.60), Vector3(-5.02, 15.20, -12.60),
		c_bridge_g, Vector3(0.0, -0.22, -1.0))

	# Port & Starboard SPLIT side bridge windows leaving BOTH 1.55m side doorways (z in [-9.45..-7.90]) 100% OPEN!
	for sx: float in [-1.0, 1.0]:
		# Forward side glass panel (z = -12.24..-9.45; top forward meets windshield at z = -12.60 seamlessly)
		_st_quad_outward(st,
			Vector3(sx * 4.85, 13.54, -12.24), Vector3(sx * 4.86, 13.54, -9.45),
			Vector3(sx * 5.04, 15.20,  -9.45), Vector3(sx * 5.02, 15.20, -12.60),
			c_bridge_g, Vector3(sx, -0.15, 0.0))
		# Aft side glass panel (z = -7.90..-6.22)
		_st_quad_outward(st,
			Vector3(sx * 4.86, 13.54, -7.90), Vector3(sx * 4.86, 13.54, -6.22),
			Vector3(sx * 5.04, 15.20, -6.22), Vector3(sx * 5.04, 15.20, -7.90),
			c_bridge_g, Vector3(sx, -0.15, 0.0))

	# Recessed Port Boat-Bay Observation Balcony Safety Glass Panel (x = -4.68, z = 12.10..19.90, +0 DC!)
	_st_quad_outward(st,
		Vector3(-4.68, 5.52, 12.10), Vector3(-4.68, 5.52, 19.90),
		Vector3(-4.68, 6.36, 19.90), Vector3(-4.68, 6.36, 12.10),
		c_bridge_g, Vector3(-1.0, 0.0, 0.0))

	# Captain's Cabin Starboard Porthole Window glass (Z in [-11.80..-9.80], Y in [6.65..7.55], recessed 6cm inside tumblehome skin!)
	_st_quad_outward(st,
		Vector3(5.510, 6.65, -9.80), Vector3(5.510, 6.65, -11.80),
		Vector3(5.416, 7.55, -11.80), Vector3(5.416, 7.55, -9.80),
		c_bridge_g, Vector3(1.0, 0.10, 0.0))

	# Aft Hangar Flight-Control Booth Observation Window overlooking stern helideck
	_st_quad_outward(st,
		Vector3(-1.45, 11.75, 46.92), Vector3(-1.45, 12.65, 47.08),
		Vector3( 1.45, 12.65, 47.08), Vector3( 1.45, 11.75, 46.92),
		c_aft_g, Vector3(0.0, -0.15, 1.0))

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_glass_mat())
	_cached_glass_mesh = m
	return m


static func _get_or_build_emissive_mesh() -> ArrayMesh:
	if _cached_emissive_mesh != null:
		return _cached_emissive_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_red   := Color(1.0, 0.16, 0.12)
	var c_green := Color(0.14, 0.98, 0.42)
	var c_white := Color(0.98, 0.98, 0.94)
	var c_amber := Color(0.98, 0.76, 0.18)
	var c_cyan  := Color(0.20, 0.86, 0.98)

	# 1. International Maritime Navigation Lights (Port Red / Stbd Green proud of wingtip fairings / White Masthead & Stern)
	_st_box(st, Vector3(-6.99, 13.58, -10.56), Vector3(0.14, 0.24, 0.18), c_red)
	_st_box(st, Vector3( 6.99, 13.58, -10.56), Vector3(0.14, 0.24, 0.18), c_green)
	_st_box(st, Vector3(0.0, 29.30, -1.92), Vector3(0.24, 0.28, 0.18), c_white)  # Forward masthead
	_st_box(st, Vector3(0.0, 26.80, 23.02), Vector3(0.22, 0.24, 0.18), c_white)  # Aft masthead
	_st_box(st, Vector3(0.0, 5.56, 67.54),  Vector3(0.28, 0.22, 0.14), c_white)  # Stern light
	# Red aircraft obstruction lamps at pyramidal mast peak & aft mast peak
	_st_ellipsoid(st, Vector3(0.0, 32.72, -0.50), Vector3(0.16, 0.16, 0.16), c_red, 6, 4)
	_st_ellipsoid(st, Vector3(0.0, 27.25, 22.80), Vector3(0.14, 0.14, 0.14), c_red, 6, 4)

	# 2. Stern Helideck Glowing Perimeter Landing Lights & Hangar Glide-Slope Status Bar
	for hz_l: float in [49.0, 52.5, 56.0, 59.5, 63.0, 66.0]:
		var hx_l: float = lerpf(6.85, 5.45, clampf((hz_l - 48.0) / 19.0, 0.0, 1.0))
		_st_box(st, Vector3(-hx_l, HELIDECK_Y + 0.08, hz_l), Vector3(0.18, 0.12, 0.22), c_green)
		_st_box(st, Vector3( hx_l, HELIDECK_Y + 0.08, hz_l), Vector3(0.18, 0.12, 0.22), c_green)
	for hx_s: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		_st_box(st, Vector3(hx_s, HELIDECK_Y + 0.08, 67.15), Vector3(0.22, 0.12, 0.16), c_amber)
	# Hangar doorway overhead status bar & floodlight strips (lifted to match Y = 10.72 lintel, 0 dynamic lights!)
	_st_box(st, Vector3(0.0, 10.98, 47.54), Vector3(2.80, 0.14, 0.08), c_green)
	for sx: float in [-2.40, 2.40]:
		_st_box(st, Vector3(sx, 10.88, 47.54), Vector3(0.75, 0.16, 0.08), c_white)

	# 3. Walkable Hangar Interior Bright Ceiling LED Strips & Forward Compartment Sign Plaque (+0 DC!)
	for sx: float in [-1.0, 1.0]:
		for lz_led: float in [35.50, 38.80, 42.10, 45.40]:
			_st_box(st, Vector3(sx * 2.85, 10.67, lz_led), Vector3(0.24, 0.04, 2.08), c_white)
	# Illuminated compartment sign above Portal 3 hangar watertight doorway (X = +2.60, Z = 33.82 -> Deck 01 Berthing)
	_st_box(st, Vector3(2.60, 7.78, 33.82), Vector3(0.96, 0.16, 0.05), c_green)
	# 01-Level Observation Gallery Searchlight Lens Faces & Boat-Bay Overhead LED / Davit Console Indicators
	for sx: float in [-1.0, 1.0]:
		for slz: float in [8.50, 28.50]:
			_st_cyl(st, Vector3(sx * 6.64, 12.48, slz), 0.17, 0.17, 0.04, c_white, 10, Vector3(0.0, 0.0, PI * 0.5))
	_st_box(st, Vector3(-3.95, 9.34, 16.00), Vector3(0.22, 0.05, 4.60), c_white)
	_st_box(st, Vector3(-3.29, 6.62, 15.90), Vector3(0.02, 0.06, 0.12), c_green)
	_st_box(st, Vector3(-3.29, 6.62, 16.10), Vector3(0.02, 0.06, 0.12), c_amber)

	# 4. Non-Overlapping Bridge Console Status Indicators (5 overlapping MFD quads REMOVED -> BridgeECDISPanels razor-sharp!)
	_st_box(st, Vector3(-0.64, 13.59, -11.12), Vector3(0.18, 0.04, 0.02), c_cyan, Vector3(-0.36, 0.0, 0.0))
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 3.85, 13.58, -10.35), Vector3(0.28, 0.03, 0.92), c_green if sx < 0.0 else c_amber, Vector3(0.0, sx * 0.24, 0.0))
	# Refined thin overhead bridge repeater indicator strips (SPD / HDG / RUD / POLIMENT, subdued glare, flush at windshield top)
	var c_cyan_dim := Color(c_cyan.r * 0.65, c_cyan.g * 0.65, c_cyan.b * 0.65, 1.0)
	var c_amber_dim := Color(c_amber.r * 0.65, c_amber.g * 0.65, c_amber.b * 0.65, 1.0)
	for ox: float in [-1.25, -0.45, 0.45, 1.25]:
		_st_box(st, Vector3(ox, 15.08, -12.05), Vector3(0.36, 0.04, 0.02), c_cyan_dim if ox < 0.0 else c_amber_dim)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_emissive_mat())
	_cached_emissive_mesh = m
	return m


# ==============================================================================
# 4. ARTICULATED WEAPONS, RADAR, DOORS, BRIDGE CONTROLS & UNDERWATER DRIVE MESHES
# ==============================================================================

static func _get_or_build_furke_mesh() -> ArrayMesh:
	if _cached_furke_mesh != null:
		return _cached_furke_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_base   := Color(0.32, 0.36, 0.40)
	var c_radome := Color(0.72, 0.75, 0.78)
	var c_trim   := Color(0.22, 0.26, 0.30)
	# Iconic 5P-27 Furke-4 rotating dome perched atop Project 22350 pyramidal mast
	_st_cyl(st, Vector3(0.0, 0.28, 0.0), 0.82, 0.92, 0.56, c_base, 12)
	_st_ellipsoid(st, Vector3(0.0, 1.12, 0.0), Vector3(1.18, 0.84, 1.02), c_radome, 14, 7)
	# Subtle radar band ridge so rotation is clearly legible from afar!
	_st_box(st, Vector3(0.0, 1.08, -0.88), Vector3(1.56, 0.22, 0.24), c_trim)
	_st_box(st, Vector3(0.0, 1.08,  0.88), Vector3(1.56, 0.22, 0.24), c_trim)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_furke_mesh = m
	return m


static func _get_or_build_gun130_cupola_mesh() -> ArrayMesh:
	if _cached_gun130_cupola_mesh != null:
		return _cached_gun130_cupola_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_grey    := Color(0.42, 0.46, 0.50)
	var c_grey_hi := Color(0.49, 0.53, 0.57)
	var c_dark    := Color(0.18, 0.20, 0.24)
	# Authentic Russian A-192M 130mm faceted stealth turret cupola
	_st_cyl(st, Vector3(0.0, 0.16, 0.0), 2.18, 2.25, 0.32, c_dark, 12)
	_build_stealth_frustum(st, Vector3(0.0, 0.30, 0.10), Vector2(3.65, 4.70), Vector2(2.65, 3.60), 1.28, c_grey, c_grey_hi)
	_build_stealth_frustum(st, Vector3(0.0, 1.58, 0.25), Vector2(2.65, 3.60), Vector2(1.55, 2.30), 0.78, c_grey_hi, c_grey)
	# Forward faceted mantlet recess & electro-optical sight hood on turret roof
	_st_box(st, Vector3(0.0, 1.38, -1.78), Vector3(0.92, 0.86, 0.65), c_dark)
	_st_box(st, Vector3(0.88, 2.48, -0.35), Vector3(0.44, 0.34, 0.56), c_dark)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_gun130_cupola_mesh = m
	return m


static func _get_or_build_gun130_barrel_mesh() -> ArrayMesh:
	if _cached_gun130_barrel_mesh != null:
		return _cached_gun130_barrel_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_mantlet := Color(0.24, 0.27, 0.31)
	var c_sleeve  := Color(0.38, 0.42, 0.46)
	var c_barrel  := Color(0.16, 0.18, 0.21)
	# Pivot origin (0,0,0) = elevation trunnion; extends along -Z to muzzle at z = -6.85!
	_st_box(st, Vector3(0.0, 0.0, -0.15), Vector3(0.64, 0.56, 0.72), c_mantlet)
	_st_cyl(st, Vector3(0.0, 0.0, -1.35), 0.20, 0.22, 1.95, c_sleeve, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, -3.10), 0.24, 0.24, 1.05, c_mantlet, 10, Vector3(PI * 0.5, 0.0, 0.0))  # Bore evacuator
	_st_cyl(st, Vector3(0.0, 0.0, -5.12), 0.135, 0.165, 3.15, c_barrel, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, -6.76), 0.17, 0.15, 0.24, c_mantlet, 10, Vector3(PI * 0.5, 0.0, 0.0))   # Muzzle brake
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_gun130_barrel_mesh = m
	return m


static func _get_or_build_ciws_mesh() -> ArrayMesh:
	if _cached_ciws_mesh != null:
		return _cached_ciws_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_grey   := Color(0.42, 0.46, 0.50)
	var c_dark   := Color(0.18, 0.21, 0.25)
	var c_pod    := Color(0.32, 0.36, 0.40)
	var c_radome := Color(0.68, 0.72, 0.75)
	# Palash / Broadsword CIWS stealth mount: armored barbette + twin 30mm rotary barrels + 8 Sosna-R pods + EO ball!
	_st_cyl(st, Vector3(0.0, 0.22, 0.0), 0.92, 0.96, 0.44, c_dark, 10)
	_build_stealth_frustum(st, Vector3(0.0, 0.42, 0.08), Vector2(1.62, 1.85), Vector2(1.26, 1.48), 0.96, c_grey, c_pod)
	# Twin AO-18KD 6-barrel 30mm rotary cannons pointing along -Z
	for sx: float in [-0.42, 0.42]:
		_st_cyl(st, Vector3(sx, 1.02, -1.28), 0.105, 0.125, 1.72, c_dark, 8, Vector3(PI * 0.5, 0.0, 0.0))
		# Side 4-cell Sosna-R SAM missile launch pods flanking turret
		_st_box(st, Vector3(sx * 2.15, 1.08, -0.10), Vector3(0.42, 0.44, 1.56), c_pod)
	# Top electro-optical / radar tracking ball turret
	_st_cyl(st, Vector3(0.0, 1.56, 0.05), 0.26, 0.30, 0.34, c_dark, 8)
	_st_ellipsoid(st, Vector3(0.0, 1.88, 0.05), Vector3(0.42, 0.36, 0.42), c_radome, 10, 6)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_ciws_mesh = m
	return m


static func _get_or_build_torp_door_mesh(side_sign: float) -> ArrayMesh:
	if side_sign < 0.0 and _cached_torp_door_port_mesh != null:
		return _cached_torp_door_port_mesh
	if side_sign > 0.0 and _cached_torp_door_stbd_mesh != null:
		return _cached_torp_door_stbd_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_grey := Color(0.44, 0.48, 0.52)
	var c_rim  := Color(0.24, 0.27, 0.31)
	# Pivoted at top edge y = 0, hangs down 1.80m sloping outward matching stealth tumblehome hull!
	_st_box(st, Vector3(side_sign * 0.24, -0.88, 0.0), Vector3(0.14, 1.80, 3.68), c_grey, Vector3(0.0, 0.0, side_sign * 0.26))
	_st_box(st, Vector3(side_sign * 0.28, -0.88, 0.0), Vector3(0.06, 1.64, 3.54), c_rim, Vector3(0.0, 0.0, side_sign * 0.26))
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	if side_sign < 0.0:
		_cached_torp_door_port_mesh = m
	else:
		_cached_torp_door_stbd_mesh = m
	return m


static func _get_or_build_boat_door_mesh() -> ArrayMesh:
	if _cached_boat_door_mesh != null:
		return _cached_boat_door_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_grey := Color(0.44, 0.48, 0.52)
	var c_rim  := Color(0.26, 0.30, 0.34)
	# Flush stealth shutter pivoted at top hinge y = 0, hanging down 3.92m flush with port boat bay tumblehome
	_st_box(st, Vector3(-0.10, -1.96, 0.0), Vector3(0.18, 3.92, 9.75), c_grey, Vector3(0.0, 0.0, -0.05))
	_st_box(st, Vector3(-0.16, -1.96, 0.0), Vector3(0.06, 3.68, 9.40), c_rim, Vector3(0.0, 0.0, -0.05))
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_boat_door_mesh = m
	return m


static func _get_or_build_boat_davit_mesh() -> ArrayMesh:
	if _cached_boat_davit_mesh != null:
		return _cached_boat_davit_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_steel := Color(0.54, 0.58, 0.62)
	var c_dark  := Color(0.20, 0.23, 0.27)
	# Overhead telescopic port boat bay davit crane rail & twin suspension hooks
	_st_box(st, Vector3(-1.45, 0.0, -2.40), Vector3(3.40, 0.26, 0.28), c_steel)
	_st_box(st, Vector3(-1.45, 0.0,  2.40), Vector3(3.40, 0.26, 0.28), c_steel)
	_st_box(st, Vector3(-2.80, -0.18, 0.0), Vector3(0.32, 0.28, 5.20), c_dark)
	for dz: float in [-2.20, 2.20]:
		_st_cyl(st, Vector3(-2.80, -0.68, dz), 0.06, 0.06, 0.90, c_dark, 6)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_boat_davit_mesh = m
	return m


static func _get_or_build_hangar_door_mesh() -> ArrayMesh:
	if _cached_hangar_door_mesh != null:
		return _cached_hangar_door_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_door := Color(0.38, 0.42, 0.46)
	var c_slat := Color(0.28, 0.31, 0.35)
	var c_warn := Color(0.86, 0.68, 0.14)
	# Pivoted cleanly at top lintel Y = 10.72 (y = 0), hanging down 5.32m to deck Y = 5.40!
	# At open = 1.0 (scale.y = HANGAR_DOOR_OPEN_SCALE_Y = 0.04), bottom clears Y = 10.51m (>= 10.35m)!
	_st_box(st, Vector3(0.0, -2.66, 0.0), Vector3(7.42, 5.32, 0.20), c_door)
	# Segmented horizontal rolling-shutter ribs + bottom yellow safety strip
	for si: int in range(7):
		var sy: float = -0.56 - float(si) * 0.69
		_st_box(st, Vector3(0.0, sy, 0.11), Vector3(7.24, 0.09, 0.06), c_slat)
	_st_box(st, Vector3(0.0, -5.16, 0.12), Vector3(7.24, 0.22, 0.05), c_warn)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_hangar_door_mesh = m
	return m


static func _get_or_build_prop_mesh() -> ArrayMesh:
	if _cached_prop_mesh != null:
		return _cached_prop_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_brz    := Color(0.76, 0.58, 0.24)
	var c_brz_dk := Color(0.56, 0.42, 0.18)
	# Twin 5-blade skewed bronze frigate propeller (diameter ~3.4m)
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.36, 0.30, 0.80, c_brz_dk, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, 0.56), 0.30, 0.06, 0.46, c_brz, 10, Vector3(PI * 0.5, 0.0, 0.0))
	for bi: int in range(5):
		var ba: float = (float(bi) / 5.0) * TAU
		var dir := Vector3(cos(ba), sin(ba), 0.0)
		var b_xf := Transform3D(Basis(Vector3.BACK, ba) * Basis(Vector3.RIGHT, 0.46), dir * 0.98)
		_st_box_xf(st, b_xf, Vector3.ZERO, Vector3(1.28, 0.56, 0.10), c_brz)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_bronze_mat())
	_cached_prop_mesh = m
	return m


static func _get_or_build_rudder_mesh() -> ArrayMesh:
	if _cached_rudder_mesh != null:
		return _cached_rudder_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rud := Color(0.46, 0.13, 0.12)
	var c_stk := Color(0.32, 0.36, 0.40)
	_st_cyl(st, Vector3(0.0, 1.30, 0.0), 0.18, 0.18, 1.05, c_stk, 8)
	_st_box(st, Vector3(0.0, -0.18, 0.32), Vector3(0.32, 2.55, 1.78), c_rud)
	_st_box(st, Vector3(0.0, -0.18, 1.28), Vector3(0.14, 2.48, 0.36), c_rud)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_rudder_mesh = m
	return m


static func _get_or_build_wheel_mesh() -> ArrayMesh:
	if _cached_wheel_mesh != null:
		return _cached_wheel_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rim := Color(0.14, 0.16, 0.19)
	var c_brs := Color(0.84, 0.68, 0.24)
	var c_st  := Color(0.68, 0.72, 0.76)
	_st_cyl(st, Vector3.ZERO, 0.065, 0.058, 0.10, c_st, 10, Vector3(PI * 0.5, 0.0, 0.0))
	const SEG: int = 16
	var r: float = 0.26
	for i: int in range(SEG):
		var a0: float = (float(i) / float(SEG)) * TAU
		var a1: float = (float(i + 1) / float(SEG)) * TAU
		_st_beam(st, Vector3(cos(a0) * r, sin(a0) * r, 0.0), Vector3(cos(a1) * r, sin(a1) * r, 0.0), 0.042, 0.042, c_brs if i == 3 else c_rim)
	for sp: int in range(5):
		var sa: float = (float(sp) / 5.0) * TAU + PI * 0.5
		_st_beam(st, Vector3.ZERO, Vector3(cos(sa) * r, sin(sa) * r, 0.0), 0.030, 0.030, c_st)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_wheel_mesh = m
	return m


static func _get_or_build_eot_lever_mesh() -> ArrayMesh:
	if _cached_eot_lever_mesh != null:
		return _cached_eot_lever_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_chrome := Color(0.76, 0.80, 0.84)
	var c_grip   := Color(0.12, 0.14, 0.17)
	var c_cap    := Color(0.92, 0.34, 0.10)
	_st_cyl(st, Vector3(0.0, 0.01, 0.0), 0.028, 0.028, 0.036, c_grip, 8, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl(st, Vector3(0.0, 0.14, 0.0), 0.015, 0.012, 0.25, c_chrome, 8)
	_st_cyl(st, Vector3(0.0, 0.27, 0.0), 0.024, 0.024, 0.085, c_grip, 10, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl(st, Vector3(0.0, 0.27, 0.0), 0.026, 0.026, 0.022, c_cap, 10, Vector3(0.0, 0.0, PI * 0.5))
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_eot_lever_mesh = m
	return m


# ==============================================================================
# 5. HARDWARE ARRAY OCCLUDER (HOLLOW PERIMETER SLABS - NEVER CULLS 5-DECK INTERIOR!)
# ==============================================================================

static func _get_or_build_occluder() -> ArrayOccluder3D:
	if _cached_occluder != null:
		return _cached_occluder
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()

	# 1. Solid Bow & Stern Extreme Hull Cores (strictly inside hull lines & outside 5-deck interior Z in [-43.0..+44.0])
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0,  1.65, -49.00), Vector3(4.20, 6.10,  8.00))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0,  2.10,  54.00), Vector3(9.00, 5.40, 14.00))
	# Solid lower-bow hull under Deck -01 Ammo/VLS (strictly below Y = 2.05 and forward of Deck -02 CODAG Z = -6.00!)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, -0.35, -38.75), Vector3(6.80, 3.70,  9.50))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, -0.35, -20.75), Vector3(10.60, 3.70, 26.50))

	# 2. Hollow Hull Perimeter Slabs (Keel bottom + Port/Starboard 0.25m outer skin + Fwd/Aft lower bulkheads)
	# Strictly outside Deck -01 (max |X| = 5.20) & Deck -02 (Y >= -1.60), strictly inside outer hull tumblehome/bilge!
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, -3.15,  17.00), Vector3(6.60, 0.40, 50.00))
	for sx: float in [-1.0, 1.0]:
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(sx * 6.45, 1.56,  10.25), Vector3(0.25, 6.72, 68.50))
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(sx * 5.75, 3.32, -30.00), Vector3(0.25, 3.20, 12.00))
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(sx * 4.95, 3.32, -39.75), Vector3(0.25, 3.20,  7.50))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 3.32, -43.80), Vector3(9.40, 3.20, 0.25))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 1.66,  44.80), Vector3(11.60, 6.52, 0.25))
	# Thin deck slabs strictly above Deck -01 ceiling (Y = 5.10) under VLS deck & Hangar floor (never touches S4/S5!)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 5.24, -29.50), Vector3(9.40, 0.20, 26.50))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 5.24,  39.25), Vector3(10.00, 0.20, 10.50))

	# 3. Hollow Forward Superstructure Perimeter Slabs (never fills Deck 02 or Deck 01; leaves Porthole & Portal 2 open!)
	# Port continuous outer wall slab (X in [-4.95..-4.75], Z in [-14.30..+9.50], strictly inside sloped frustum)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-4.85, 8.85, -2.40), Vector3(0.20, 6.70, 23.80))
	# Starboard wall slabs split cleanly around Porthole (Z in [-11.80..-9.80], Y in [6.65..7.55]) & Portal 2 (Z in [-6.60..-5.40], Y in [5.40..7.50])
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.85, 9.95,  -2.40), Vector3(0.20, 4.50, 23.80))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.85, 6.60,   2.40), Vector3(0.20, 2.20, 15.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.85, 6.60,  -8.20), Vector3(0.20, 2.20,  2.80))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.85, 6.60, -13.40), Vector3(0.20, 2.20,  2.80))
	# Forward front wall slabs (strictly forward of Captain's Wardroom -14.50 & CIC -13.80, inside sloped face)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 7.15, -14.72), Vector3(9.60, 3.30,  0.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 10.50, -14.15), Vector3(9.20, 3.40,  0.20))
	# Superstructure roof slabs (Y = 12.35, strictly above Deck 02 ceiling 12.15, leaving S1 stairwell Z in [-5.45..+1.50] open!)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 12.35, -10.15), Vector3(9.40, 0.25,  7.70))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 12.35,   5.65), Vector3(9.40, 0.25,  7.30))

	# 4. Hollow Midship (Sickbay) & Midship Aft (Crew Berthing) Perimeter Slabs
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-2.46,  8.30, 16.00), Vector3(0.20, 5.40, 10.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.85,  8.40, 16.00), Vector3(0.20, 5.60, 10.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 1.25, 11.20, 16.00), Vector3(7.20, 0.25, 10.00))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-4.85,  8.40, 27.10), Vector3(0.20, 5.60, 10.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.85,  8.40, 27.10), Vector3(0.20, 5.60, 10.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 11.20, 27.10), Vector3(9.60, 0.25, 10.20))

	# 5. Upper Non-Walkable Cores (Pyramidal Mast strictly above pedestal Y >= 16.00 + Stealth Funnel Y >= 11.55)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 19.80, -0.50), Vector3(4.20, 7.60, 4.60))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 26.50, -0.50), Vector3(2.20, 5.80, 2.30))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 13.70, 16.20), Vector3(5.00, 4.30, 7.00))

	# 6. Hangar Roof & Split Forward Bulkhead Slabs (leaves hollow hangar bay AND Portal 3 X in [+1.95..+3.25] 100% open!)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 0.00, 11.12, 40.15), Vector3(9.20, 0.52, 13.80))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-1.25,  8.05, 33.40), Vector3(6.10, 4.90,  0.36))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 3.85,  8.05, 33.40), Vector3(0.90, 4.90,  0.36))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 2.60,  9.10, 33.40), Vector3(1.60, 2.80,  0.36))

	var occ := ArrayOccluder3D.new()
	occ.set_arrays(verts, indices)
	_cached_occluder = occ
	return occ


# ==============================================================================
# 6. 2D CPU VECTOR TYPOGRAPHY & SHAPE RASTERIZER (SUPPORTS Đ, Ê, À FOR ĐINH TIÊN HOÀNG)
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
			cx += char_w * 0.58
			continue
		var base_ch: String = ch
		var accent: String = ""
		match ch:
			"Đ":
				base_ch = "D"; accent = "dbar"
			"Ê":
				base_ch = "E"; accent = "circ"
			"À":
				base_ch = "A"; accent = "grave"
		var w: float = char_w * (0.44 if (base_ch == "I" or base_ch == "1") else 1.0)
		_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)
		if not accent.is_empty():
			var mx: float = cx + w * 0.5
			var ah: float = char_h * 0.16
			if accent == "dbar":
				_img_thick_line(img, cx - w * 0.18, start_y + char_h * 0.50, cx + w * 0.44, start_y + char_h * 0.50, ht * 0.85, col)
			elif accent == "circ":
				_img_thick_line(img, mx - w * 0.28, start_y - ah * 0.35, mx, start_y - ah * 1.15, ht * 0.72, col)
				_img_thick_line(img, mx, start_y - ah * 1.15, mx + w * 0.28, start_y - ah * 0.35, ht * 0.72, col)
			elif accent == "grave":
				_img_thick_line(img, mx - w * 0.22, start_y - ah * 1.35, mx + w * 0.16, start_y - ah * 0.35, ht * 0.75, col)
		cx += w + gap


static func _draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	var segs: Array[Array] = []
	match ch:
		"0":
			segs = [[0.15, 0.0, 0.85, 0.0], [0.85, 0.0, 1.0, 0.16], [1.0, 0.16, 1.0, 0.84], [1.0, 0.84, 0.85, 1.0],
				[0.85, 1.0, 0.15, 1.0], [0.15, 1.0, 0.0, 0.84], [0.0, 0.84, 0.0, 0.16], [0.0, 0.16, 0.15, 0.0]]
		"1":
			segs = [[0.16, 0.18, 0.56, 0.0], [0.56, 0.0, 0.56, 1.0], [0.12, 1.0, 0.96, 1.0]]
		"7":
			segs = [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 0.32, 1.0]]
		"9":
			segs = [[0.10, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.78], [1.0, 0.78, 1.0, 0.18], [1.0, 0.18, 0.80, 0.0],
				[0.80, 0.0, 0.18, 0.0], [0.18, 0.0, 0.0, 0.18], [0.0, 0.18, 0.0, 0.40], [0.0, 0.40, 0.20, 0.52], [0.20, 0.52, 1.0, 0.52]]
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"D":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.68, 0.0], [0.68, 0.0, 1.0, 0.24], [1.0, 0.24, 1.0, 0.76],
				[1.0, 0.76, 0.68, 1.0], [0.68, 1.0, 0.0, 1.0]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.82, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52], [1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"L":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.96, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"Q":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.78], [1.0, 0.78, 0.80, 0.96],
				[0.80, 0.96, 0.20, 0.96], [0.20, 0.96, 0.0, 0.78], [0.0, 0.78, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0], [0.62, 0.72, 1.02, 1.04]]
		"R":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52], [0.56, 0.52, 1.0, 1.0]]
		"S":
			segs = [[0.94, 0.14, 0.78, 0.0], [0.78, 0.0, 0.20, 0.0], [0.20, 0.0, 0.02, 0.16], [0.02, 0.16, 0.02, 0.34],
				[0.02, 0.34, 0.20, 0.46], [0.20, 0.46, 0.80, 0.54], [0.80, 0.54, 0.98, 0.68], [0.98, 0.68, 0.98, 0.84],
				[0.98, 0.84, 0.80, 1.0], [0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.02, 0.84]]
		"T":
			segs = [[0.0, 0.0, 1.0, 0.0], [0.50, 0.0, 0.50, 1.0]]
		"V":
			segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		"-":
			segs = [[0.10, 0.50, 0.90, 0.50]]
	for sg: Array in segs:
		_img_thick_line(img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col)


# ==============================================================================
# 7. SURFACETOOL GEOMETRY HELPERS (GUARANTEED OUTWARD CW WINDING)
# ==============================================================================

static func _build_stealth_frustum(
	st: SurfaceTool,
	base_center: Vector3,
	base_xz: Vector2,
	top_xz: Vector2,
	height: float,
	col_side: Color,
	col_top: Color
) -> void:
	_build_stealth_frustum_shell(st, base_center, base_xz, top_xz, height, col_side, col_top, true, true, true, true, true, true)


static func _build_stealth_frustum_shell(
	st: SurfaceTool,
	base_center: Vector3,
	base_xz: Vector2,
	top_xz: Vector2,
	height: float,
	col_side: Color,
	col_top: Color,
	emit_pos_z: bool,
	emit_pos_x: bool,
	emit_neg_z: bool,
	emit_neg_x: bool,
	emit_top: bool,
	emit_bot: bool
) -> void:
	var hbx: float = base_xz.x * 0.5; var hbz: float = base_xz.y * 0.5
	var htx: float = top_xz.x * 0.5;  var htz: float = top_xz.y * 0.5
	var yb: float = base_center.y
	var yt: float = base_center.y + height
	var cx: float = base_center.x
	var cz: float = base_center.z

	var b0 := Vector3(cx - hbx, yb, cz + hbz)
	var b1 := Vector3(cx + hbx, yb, cz + hbz)
	var b2 := Vector3(cx + hbx, yb, cz - hbz)
	var b3 := Vector3(cx - hbx, yb, cz - hbz)
	var t0 := Vector3(cx - htx, yt, cz + htz)
	var t1 := Vector3(cx + htx, yt, cz + htz)
	var t2 := Vector3(cx + htx, yt, cz - htz)
	var t3 := Vector3(cx - htx, yt, cz - htz)

	if emit_pos_z:
		_st_quad_outward(st, b0, t0, t1, b1, col_side, Vector3(0.0, 0.15,  1.0))
	if emit_pos_x:
		_st_quad_outward(st, b1, t1, t2, b2, col_side, Vector3( 1.0, 0.15, 0.0))
	if emit_neg_z:
		_st_quad_outward(st, b2, t2, t3, b3, col_side, Vector3(0.0, 0.15, -1.0))
	if emit_neg_x:
		_st_quad_outward(st, b3, t3, t0, b0, col_side, Vector3(-1.0, 0.15, 0.0))
	if emit_top:
		_st_quad_outward(st, t0, t3, t2, t1, col_top, Vector3.UP)
	if emit_bot:
		_st_quad_outward(st, b0, b1, b2, b3, col_side, Vector3.DOWN)


static func _build_spine_closeout_shell(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	col_side: Color,
	col_top: Color
) -> void:
	# Hollow 3-face exterior U-shell (-X, +X, +Y only): seals exterior V-notch while keeping Deck 01 passage 100% open!
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var x0: float = center.x - hx; var x1: float = center.x + hx
	var y0: float = center.y - hy; var y1: float = center.y + hy
	var z0: float = center.z - hz; var z1: float = center.z + hz
	_st_quad_outward(st, Vector3(x0, y0, z0), Vector3(x0, y1, z0), Vector3(x0, y1, z1), Vector3(x0, y0, z1), col_side, Vector3.LEFT)
	_st_quad_outward(st, Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x1, y1, z0), Vector3(x1, y0, z0), col_side, Vector3.RIGHT)
	_st_quad_outward(st, Vector3(x0, y1, z1), Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), col_top, Vector3.UP)


static func _emit_frustum_z_face_with_opening(
	st: SurfaceTool,
	yb: float,
	yt: float,
	zb: float,
	zt: float,
	xl_b: float,
	xr_b: float,
	xl_t: float,
	xr_t: float,
	ox0: float,
	ox1: float,
	oy0: float,
	oy1: float,
	col: Color,
	out_hint: Vector3
) -> void:
	# Exact coplanar, T-junction-free split of a sloped frustum Z-face around rectangular opening [ox0..ox1] x [oy0..oy1]
	var dy: float = maxf(yt - yb, 0.001)
	var ys: Array[float] = [yb]
	if oy0 > yb + 0.002 and oy0 < yt - 0.002:
		ys.append(oy0)
	if oy1 > yb + 0.002 and oy1 < yt - 0.002:
		ys.append(oy1)
	ys.append(yt)

	for ri: int in range(ys.size() - 1):
		var ya: float = ys[ri]
		var yb_r: float = ys[ri + 1]
		var ym: float = 0.5 * (ya + yb_r)
		var in_open_y: bool = (ym > oy0 and ym < oy1)
		var ua: float = (ya - yb) / dy
		var ub: float = (yb_r - yb) / dy
		var za: float = lerpf(zb, zt, ua)
		var zb_r: float = lerpf(zb, zt, ub)
		var xla: float = lerpf(xl_b, xl_t, ua)
		var xra: float = lerpf(xr_b, xr_t, ua)
		var xlb: float = lerpf(xl_b, xl_t, ub)
		var xrb: float = lerpf(xr_b, xr_t, ub)

		# Left solid panel [xl..ox0]
		_st_quad_outward(st,
			Vector3(xla, ya, za), Vector3(ox0, ya, za),
			Vector3(ox0, yb_r, zb_r), Vector3(xlb, yb_r, zb_r),
			col, out_hint)
		# Center panel [ox0..ox1] (skipped inside opening!)
		if not in_open_y:
			_st_quad_outward(st,
				Vector3(ox0, ya, za), Vector3(ox1, ya, za),
				Vector3(ox1, yb_r, zb_r), Vector3(ox0, yb_r, zb_r),
				col, out_hint)
		# Right solid panel [ox1..xr]
		_st_quad_outward(st,
			Vector3(ox1, ya, za), Vector3(xra, ya, za),
			Vector3(xrb, yb_r, zb_r), Vector3(ox1, yb_r, zb_r),
			col, out_hint)


static func _emit_main_deck_strip_with_openings(
	st: SurfaceTool,
	d0_out: Vector3,
	d1_out: Vector3,
	side_sign: float,
	col: Color
) -> void:
	# Clips Main Deck top strip along Z breaks so exterior decks remain 100% solid while enclosed Deck 01 interior
	# cavity (Z in [-14.80..+32.50]) is open at Y = 5.40 -> zero Layer-1 sheet blocking S4/S5 stairwells!
	var z0: float = d0_out.z
	var z1: float = d1_out.z
	var dz: float = z1 - z0
	if absf(dz) < 0.0005:
		return
	var cuts: Array[float] = [z0]
	var breaks: Array[float] = [-14.80, 10.40, 21.60, 32.50]
	for bk: float in breaks:
		if bk > z0 + 0.002 and bk < z1 - 0.002:
			cuts.append(bk)
	cuts.append(z1)

	for ci: int in range(cuts.size() - 1):
		var za: float = cuts[ci]
		var zb: float = cuts[ci + 1]
		var ta: float = (za - z0) / dz
		var tb: float = (zb - z0) / dz
		var pa_out: Vector3 = d0_out.lerp(d1_out, ta)
		var pb_out: Vector3 = d0_out.lerp(d1_out, tb)
		var zm: float = 0.5 * (za + zb)
		var x_in: float = 0.0
		if zm >= -14.80 and zm <= 32.50:
			if zm >= 10.40 and zm <= 21.60:
				x_in = -2.50 if side_sign < 0.0 else 4.75
			else:
				x_in = side_sign * 4.75
		var pa_in := Vector3(x_in, pa_out.y, pa_out.z)
		var pb_in := Vector3(x_in, pb_out.y, pb_out.z)
		_st_quad_outward(st, pa_in, pb_in, pb_out, pa_out, col, Vector3.UP)


static func _build_fwd_superstructure_with_cutouts(
	st: SurfaceTool,
	c_grey: Color,
	c_grey_hi: Color,
	c_grey_sh: Color,
	c_mullion: Color,
	c_deck: Color,
	c_warn_yellow: Color
) -> void:
	# Forward Lower Superstructure (Y = 5.40..12.60, base X in [-5.70..+5.70] Z in [-15.40..+10.60],
	# top X in [-4.95..+4.95] Z in [-14.40..+9.60]):
	# 1) Port (-X) and Forward (-Z) solid faces via frustum shell (Aft +Z, Stbd +X, Top +Y built split below; Bot -Y omitted)
	_build_stealth_frustum_shell(st, Vector3(0.0, 5.40, -2.40), Vector2(11.40, 26.00), Vector2(9.90, 24.00), 7.20, c_grey, c_grey_hi, false, false, true, true, false, false)

	# 2) Aft (+Z) face split around buried Deck 01 passage (X in [-2.50..+4.65], Y in [5.40..9.00])
	#    Keeps Port Boat Bay forward bulkhead (X < -2.50) and upper fascia (Y > 9.00) 100% solid!
	_emit_frustum_z_face_with_opening(st, 5.40, 12.60, 10.60, 9.60, -5.70, 5.70, -4.95, 4.95, -2.50, 4.65, 5.40, 9.00, c_grey, Vector3(0.0, 0.15, 1.0))

	# 3) Top (+Y = 12.60) roof deck split around S1 stairwell cutout (X in [-1.20..+1.20], Z in [-5.45..+1.50],
	#    100% hidden inside Mast Base Pedestal base X in [-4.30..+4.30], Z in [-5.50..+4.50]!)
	var top_xs: Array[float] = [-4.95, -1.20, 1.20, 4.95]
	var top_zs: Array[float] = [-14.40, -5.45, 1.50, 9.60]
	for zi: int in range(3):
		for xi: int in range(3):
			if xi == 1 and zi == 1:
				continue
			var x0: float = top_xs[xi]; var x1: float = top_xs[xi + 1]
			var z0: float = top_zs[zi]; var z1: float = top_zs[zi + 1]
			_st_quad_outward(st,
				Vector3(x0, 12.60, z1), Vector3(x0, 12.60, z0),
				Vector3(x1, 12.60, z0), Vector3(x1, 12.60, z1),
				c_grey_hi, Vector3.UP)

	# 4) Starboard (+X) sloped tumblehome face split around BOTH:
	#    - Captain's Cabin Porthole: Z in [-11.80..-9.80], Y in [6.65..7.55] (2.00m x 0.90m)
	#    - Portal 2 Main-Deck Doorway: Z in [-6.60..-5.40], Y in [5.40..7.50] (1.20m x 2.10m)
	#    Exact outer skin formula: X_outer(y) = 5.70 - 0.75 * (y - 5.40) / 7.20 (5.947 deg inward tilt)
	var stbd_ys: Array[float] = [5.40, 6.65, 7.50, 7.55, 12.60]
	var stbd_hint := Vector3(1.0, 0.15, 0.0)
	for ri: int in range(stbd_ys.size() - 1):
		var ya: float = stbd_ys[ri]
		var yb: float = stbd_ys[ri + 1]
		var ua: float = (ya - 5.40) / 7.20
		var ub: float = (yb - 5.40) / 7.20
		var xa: float = lerpf(5.70, 4.95, ua)
		var xb: float = lerpf(5.70, 4.95, ub)
		var zfa: float = lerpf(-15.40, -14.40, ua); var zaa: float = lerpf(10.60, 9.60, ua)
		var zfb: float = lerpf(-15.40, -14.40, ub); var zab: float = lerpf(10.60, 9.60, ub)
		var z_cols_a: Array[float] = [zfa, -11.80, -9.80, -6.60, -5.40, zaa]
		var z_cols_b: Array[float] = [zfb, -11.80, -9.80, -6.60, -5.40, zab]
		for ci: int in range(5):
			# Skip Porthole opening (col 1, rows 1..2 -> Y in [6.65..7.55])
			if ci == 1 and (ri == 1 or ri == 2):
				continue
			# Skip Portal 2 doorway opening (col 3, rows 0..1 -> Y in [5.40..7.50])
			if ci == 3 and (ri == 0 or ri == 1):
				continue
			_st_quad_outward(st,
				Vector3(xa, ya, z_cols_a[ci + 1]), Vector3(xb, yb, z_cols_b[ci + 1]),
				Vector3(xb, yb, z_cols_b[ci]),     Vector3(xa, ya, z_cols_a[ci]),
				c_grey, stbd_hint)

	# 5) Portal 2 Recessed Dark-Steel Door Jamb Tunnel (X = 4.68 inward -> sloped outer skin X = 5.700..5.48125)
	var x_p2_bot: float = 5.7000
	var x_p2_top: float = lerpf(5.70, 4.95, (7.50 - 5.40) / 7.20)  # 5.48125
	var x_in: float = 4.68
	var tilt_z: float = atan2(0.75, 7.20)  # +0.10379 rad matching Starboard tumblehome slope
	# Tunnel floor threshold bridging Main Deck (Y = 5.40) cleanly to Deck 01 interior (Y = 5.45)
	_st_box(st, Vector3(5.19, 5.425, -6.00), Vector3(1.02, 0.05, 1.20), c_deck)
	_st_box(st, Vector3(5.64, 5.458, -6.00), Vector3(0.10, 0.016, 1.18), c_warn_yellow)
	# Top soffit + Forward/Aft steel jamb walls
	_st_quad_outward(st,
		Vector3(x_in, 7.50, -6.60), Vector3(x_p2_top, 7.50, -6.60),
		Vector3(x_p2_top, 7.50, -5.40), Vector3(x_in, 7.50, -5.40),
		c_mullion, Vector3.DOWN)
	_st_quad_outward(st,
		Vector3(x_in, 5.40, -6.60), Vector3(x_p2_bot, 5.40, -6.60),
		Vector3(x_p2_top, 7.50, -6.60), Vector3(x_in, 7.50, -6.60),
		c_mullion, Vector3.BACK)
	_st_quad_outward(st,
		Vector3(x_in, 5.40, -5.40), Vector3(x_in, 7.50, -5.40),
		Vector3(x_p2_top, 7.50, -5.40), Vector3(x_p2_bot, 5.40, -5.40),
		c_mullion, Vector3.FORWARD)
	# Exterior doorframe trim bezel & storm eyebrow hood (strictly outside clear 1.20m x 2.10m aperture)
	_st_box(st, Vector3(5.61, 6.48,  -6.645), Vector3(0.08, 2.18, 0.09), c_mullion, Vector3(0.0, 0.0, tilt_z))
	_st_box(st, Vector3(5.61, 6.48,  -5.355), Vector3(0.08, 2.18, 0.09), c_mullion, Vector3(0.0, 0.0, tilt_z))
	_st_box(st, Vector3(5.50, 7.545, -6.000), Vector3(0.08, 0.09, 1.38), c_mullion, Vector3(0.0, 0.0, tilt_z))
	_st_box(st, Vector3(5.56, 7.630, -6.000), Vector3(0.22, 0.05, 1.44), c_grey_sh, Vector3(0.0, 0.0, tilt_z))

	# 6) Captain's Cabin Starboard Porthole Recessed Steel Frame (Z in [-11.80..-9.80], Y in [6.65..7.55])
	var x_ph_bot: float = lerpf(5.70, 4.95, (6.65 - 5.40) / 7.20)  # 5.5698
	var x_ph_top: float = lerpf(5.70, 4.95, (7.55 - 5.40) / 7.20)  # 5.4760
	_st_quad_outward(st,
		Vector3(x_in, 6.65, -11.80), Vector3(x_in, 6.65, -9.80),
		Vector3(x_ph_bot, 6.65, -9.80), Vector3(x_ph_bot, 6.65, -11.80),
		c_mullion, Vector3.UP)
	_st_quad_outward(st,
		Vector3(x_in, 7.55, -11.80), Vector3(x_ph_top, 7.55, -11.80),
		Vector3(x_ph_top, 7.55, -9.80), Vector3(x_in, 7.55, -9.80),
		c_mullion, Vector3.DOWN)
	_st_quad_outward(st,
		Vector3(x_in, 6.65, -11.80), Vector3(x_ph_bot, 6.65, -11.80),
		Vector3(x_ph_top, 7.55, -11.80), Vector3(x_in, 7.55, -11.80),
		c_mullion, Vector3.BACK)
	_st_quad_outward(st,
		Vector3(x_in, 6.65, -9.80), Vector3(x_in, 7.55, -9.80),
		Vector3(x_ph_top, 7.55, -9.80), Vector3(x_ph_bot, 6.65, -9.80),
		c_mullion, Vector3.FORWARD)
	# Sleek exterior porthole bezel frame + thin center mullion
	_st_box(st, Vector3(5.59, 6.615, -10.800), Vector3(0.08, 0.07, 2.14), c_mullion, Vector3(0.0, 0.0, tilt_z))
	_st_box(st, Vector3(5.49, 7.585, -10.800), Vector3(0.08, 0.07, 2.14), c_mullion, Vector3(0.0, 0.0, tilt_z))
	_st_box(st, Vector3(5.54, 7.100, -11.835), Vector3(0.08, 0.98, 0.07), c_mullion, Vector3(0.0, 0.0, tilt_z))
	_st_box(st, Vector3(5.54, 7.100,  -9.765), Vector3(0.08, 0.98, 0.07), c_mullion, Vector3(0.0, 0.0, tilt_z))
	_st_box(st, Vector3(5.48, 7.100, -10.800), Vector3(0.06, 0.90, 0.055), c_mullion, Vector3(0.0, 0.0, tilt_z))


static func _add_2tier_railing(
	st: SurfaceTool,
	p_start: Vector3,
	p_end: Vector3,
	height: float,
	spans: int,
	col: Color
) -> void:
	var h_mid: float = height * 0.52
	_st_beam(st, p_start + Vector3(0.0, height, 0.0), p_end + Vector3(0.0, height, 0.0), 0.05, 0.05, col)
	_st_beam(st, p_start + Vector3(0.0, h_mid, 0.0),  p_end + Vector3(0.0, h_mid, 0.0),  0.036, 0.036, col)
	for i: int in range(spans + 1):
		var u: float = float(i) / float(maxi(1, spans))
		var bp: Vector3 = p_start.lerp(p_end, u)
		_st_beam(st, bp, bp + Vector3(0.0, height, 0.0), 0.044, 0.044, col)


static func _add_detailed_stair_flight(
	st: SurfaceTool,
	x_center: float,
	width: float,
	z_start: float,
	y_start: float,
	z_end: float,
	y_end: float,
	num_treads: int,
	rail_left: bool,
	rail_right: bool,
	c_tread: Color,
	c_stringer: Color,
	c_rail: Color
) -> void:
	var half_w: float = width * 0.5
	var n_steps: int = maxi(2, num_treads)
	var span_z: float = absf(z_end - z_start)
	var tread_depth: float = clampf((span_z / float(n_steps)) * 1.12, 0.22, 0.42)
	# Twin sloped steel channel side stringers flanking the treads
	for sx_off: float in [-half_w + 0.03, half_w - 0.03]:
		_st_beam(
			st,
			Vector3(x_center + sx_off, y_start - 0.11, z_start),
			Vector3(x_center + sx_off, y_end - 0.11, z_end),
			0.06,
			0.22,
			c_stringer
		)
	# Individual horizontal anti-slip steel treads flush with the walk slope
	for i: int in range(n_steps):
		var u: float = (float(i) + 0.5) / float(n_steps)
		var tz: float = lerpf(z_start, z_end, u)
		var ty: float = lerpf(y_start, y_end, u)
		_st_box(st, Vector3(x_center, ty - 0.025, tz), Vector3(width - 0.08, 0.05, tread_depth), c_tread)
	# Crisp 2-tier safety handrails along requested stair edge(s)
	var r_spans: int = clampi(int(ceilf(span_z / 1.15)), 2, 7)
	if rail_left:
		_add_2tier_railing(
			st,
			Vector3(x_center - half_w, y_start, z_start),
			Vector3(x_center - half_w, y_end, z_end),
			1.02,
			r_spans,
			c_rail
		)
	if rail_right:
		_add_2tier_railing(
			st,
			Vector3(x_center + half_w, y_start, z_start),
			Vector3(x_center + half_w, y_end, z_end),
			1.02,
			r_spans,
			c_rail
		)


static func _add_lifebuoy(
	st: SurfaceTool,
	center: Vector3,
	side_sign: float,
	c_orange: Color,
	c_white: Color
) -> void:
	const SEG: int = 8
	var r: float = 0.32
	for i: int in range(SEG):
		var a0: float = (float(i) / float(SEG)) * TAU
		var a1: float = (float(i + 1) / float(SEG)) * TAU
		var p0 := center + Vector3(0.0, sin(a0) * r, cos(a0) * r)
		var p1 := center + Vector3(0.0, sin(a1) * r, cos(a1) * r)
		var col: Color = c_white if (i % 2 == 0 and (i == 0 or i == 4)) else c_orange
		_st_beam(st, p0, p1, 0.095, 0.095, col)
	# Top mounting hook clip against adjacent windbreak/railing
	_st_box(st, center + Vector3(side_sign * 0.06, r + 0.02, 0.0), Vector3(0.08, 0.07, 0.07), Color(0.24, 0.27, 0.31))


static func _st_tri_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, hint: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	var flip: bool = n.dot(hint) < 0.0
	var nrm: Vector3 = (-n if flip else n).normalized()
	st.set_color(col); st.set_normal(nrm); st.add_vertex(a)
	if flip:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(c)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(b)
	else:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(b)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(c)


static func _st_quad_outward(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color, hint: Vector3) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = (p3 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-10:
		return
	var flip: bool = n.dot(hint) < 0.0
	var nrm: Vector3 = (-n if flip else n).normalized()
	if flip:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p3)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p1)
	else:
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p1)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nrm); st.add_vertex(p3)


static func _st_uv_quad(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2
) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 1e-6:
		n = Vector3.UP
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_box_xf(st, Transform3D(Basis.from_euler(rot_euler), center), Vector3.ZERO, size, col)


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
	_st_quad_outward(st, v[0], v[1], v[2], v[3], col, xf.basis * Vector3.BACK)
	_st_quad_outward(st, v[7], v[6], v[5], v[4], col, xf.basis * Vector3.FORWARD)
	_st_quad_outward(st, v[3], v[2], v[6], v[7], col, xf.basis * Vector3.RIGHT)
	_st_quad_outward(st, v[4], v[5], v[1], v[0], col, xf.basis * Vector3.LEFT)
	_st_quad_outward(st, v[1], v[5], v[6], v[2], col, xf.basis * Vector3.UP)
	_st_quad_outward(st, v[4], v[0], v[3], v[7], col, xf.basis * Vector3.DOWN)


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
	var y0: float = -height * 0.5
	var y1: float =  height * 0.5
	var c_bot: Vector3 = center + b * Vector3(0.0, y0, 0.0)
	var c_top: Vector3 = center + b * Vector3(0.0, y1, 0.0)
	var n_bot: Vector3 = (b * Vector3.DOWN).normalized()
	var n_top: Vector3 = (b * Vector3.UP).normalized()
	for s: int in range(segs):
		var a0: float = (float(s) / float(segs)) * TAU
		var a1: float = (float(s + 1) / float(segs)) * TAU
		var am: float = (a0 + a1) * 0.5
		var p_b0: Vector3 = center + b * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1: Vector3 = center + b * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0: Vector3 = center + b * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1: Vector3 = center + b * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		var side_hint: Vector3 = b * Vector3(cos(am), 0.0, sin(am))
		_st_quad_outward(st, p_b0, p_t0, p_t1, p_b1, col, side_hint)
		if r_top > 0.001:
			_st_tri_outward(st, c_top, p_t0, p_t1, col, n_top)
		if r_bot > 0.001:
			_st_tri_outward(st, c_bot, p_b1, p_b0, col, n_bot)


static func _st_ellipsoid(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, lon_segs: int = 12, lat_segs: int = 6) -> void:
	for li: int in range(lat_segs):
		var th0: float = lerpf(-PI * 0.5, PI * 0.5, float(li) / float(lat_segs))
		var th1: float = lerpf(-PI * 0.5, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0: float = cos(th0); var s0: float = sin(th0)
		var c1: float = cos(th1); var s1: float = sin(th1)
		for si: int in range(lon_segs):
			var ph0: float = (float(si) / float(lon_segs)) * TAU
			var ph1: float = (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			var hint := (p00 + p10 + p01 + p11) * 0.25 - center
			if li > 0 and li < lat_segs - 1:
				_st_quad_outward(st, p10, p11, p01, p00, col, hint)
			elif li == 0:
				_st_tri_outward(st, p10, p11, p01, col, hint)
			else:
				_st_tri_outward(st, p10, p11, p00, col, hint)


static func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var seg: Vector3 = b - a
	var seg_len: float = seg.length()
	if seg_len < 0.004:
		return
	var mid: Vector3 = (a + b) * 0.5
	var yaw_s: float = atan2(seg.x, seg.z)
	var pit_s: float = -atan2(seg.y, Vector2(seg.x, seg.z).length())
	_st_box(st, mid, Vector3(w, h, seg_len), col, Vector3(pit_s, yaw_s, 0.0))
