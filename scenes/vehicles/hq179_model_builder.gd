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
const BRIDGE_CAM_LOCAL := Vector3(0.0, 14.40, -9.80)

# Weapon & bay local coordinates
const GUN130_BASE_LOCAL := Vector3(0.0, 5.46, -48.50)
const FURKE_MAST_LOCAL := Vector3(0.0, 30.85, -0.50)
const FLAG_MAST_LOCAL := Vector3(0.0, 26.20, 22.80)
const CIWS_PORT_LOCAL := Vector3(-4.45, 11.46, 35.80)
const CIWS_STBD_LOCAL := Vector3( 4.45, 11.46, 35.80)
const TORP_TUBE_PORT_LOCAL := Vector3(-7.48, 4.02, 25.50)
const TORP_TUBE_STBD_LOCAL := Vector3( 7.48, 4.02, 25.50)
const HANGAR_DOOR_HINGE_LOCAL := Vector3(0.0, 10.62, 47.42)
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
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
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

	# 14. Enclosed Aft Helicopter Hangar Rolling Shutter Door (1 DC, pivoted at top lintel Y = 10.62!)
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
	helm_wheel.position = Vector3(0.0, 13.52, -10.85)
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
	eot_lever_l.position = Vector3(0.54, 13.56, -10.92)
	visual_root.add_child(eot_lever_l)
	var eot_l_mi := MeshInstance3D.new()
	eot_l_mi.name = "EotLeverLMesh"
	eot_l_mi.mesh = _get_or_build_eot_lever_mesh()
	eot_l_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eot_l_mi.visibility_range_end = 55.0
	eot_lever_l.add_child(eot_l_mi)

	var eot_lever_r := Node3D.new()
	eot_lever_r.name = "EotLeverR"
	eot_lever_r.position = Vector3(0.68, 13.56, -10.92)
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

	# 19. Walkable Exterior Decks, Stairs & Interact Points (matching CSB8002ModelBuilder schema!)
	var walk_zones: Array[Dictionary] = [
		# Tapered Bow Foredeck & A-192M 130mm Gun Deck
		{"id": "bow_tip_deck",       "min_z": -63.50, "max_z": -54.00, "x_half_z_min": 1.40, "x_half_z_max": 4.20, "y_z_min": 6.45, "y_z_max": 5.88},
		{"id": "bow_gun_deck",       "min_z": -54.20, "max_z": -38.00, "x_half_z_min": 4.20, "x_half_z_max": 6.15, "y_z_min": 5.88, "y_z_max": 5.40},
		# Flush Forward VLS Deck (UKSK + Redut perimeter & central inspection walkway)
		{"id": "vls_deck",           "min_x": -6.30, "max_x":  6.30, "min_z": -38.20, "max_z": -15.40, "floor_y": 5.40},
		# Port & Starboard Continuous Stealth Corridors along Superstructure & Hangar
		{"id": "port_corridor",      "min_x": -7.35, "max_x": -5.85, "min_z": -15.60, "max_z":  48.40, "floor_y": 5.40},
		{"id": "stbd_corridor",      "min_x":  5.85, "max_x":  7.35, "min_z": -15.60, "max_z":  48.40, "floor_y": 5.40},
		# Stern Helicopter Flight Deck (z = +47.8..+66.4)
		{"id": "stern_helideck",     "min_x": -6.70, "max_x":  6.70, "min_z":  47.80, "max_z":  66.20, "floor_y": 5.40},
		# Mid-Tier Superstructure Landing (connecting main deck stairs to bridge deck stairs)
		{"id": "mid_landing_port",   "min_x": -6.95, "max_x": -5.55, "min_z": -13.20, "max_z": -10.80, "floor_y": 9.00},
		{"id": "mid_landing_stbd",   "min_x":  5.55, "max_x":  6.95, "min_z": -13.20, "max_z": -10.80, "floor_y": 9.00},
		# Glass Bridge Interior Deck + Port/Starboard Cantilevered Bridge Wings (Y = 12.60)
		{"id": "bridge_deck_main",   "min_x": -4.65, "max_x":  4.65, "min_z": -10.45, "max_z":  -6.50, "floor_y": 12.60},
		{"id": "bridge_wing_port",   "min_x": -6.85, "max_x": -4.55, "min_z": -10.60, "max_z":  -7.55, "floor_y": 12.60},
		{"id": "bridge_wing_stbd",   "min_x":  4.55, "max_x":  6.85, "min_z": -10.60, "max_z":  -7.55, "floor_y": 12.60},
	]

	var stairs: Array[Dictionary] = [
		{"id": "stairs_port_lower",  "min_x": -7.00, "max_x": -5.80, "z_a": -16.20, "y_a":  5.40, "z_b": -12.60, "y_b":  9.00},
		{"id": "stairs_stbd_lower",  "min_x":  5.80, "max_x":  7.00, "z_a": -16.20, "y_a":  5.40, "z_b": -12.60, "y_b":  9.00},
		{"id": "stairs_port_upper",  "min_x": -6.85, "max_x": -5.55, "z_a": -11.40, "y_a":  9.00, "z_b":  -8.00, "y_b": 12.60},
		{"id": "stairs_stbd_upper",  "min_x":  5.55, "max_x":  6.85, "z_a": -11.40, "y_a":  9.00, "z_b":  -8.00, "y_b": 12.60},
	]

	var interact_points: Dictionary = {
		"helm": Vector3(0.0, 12.60, -9.85),
		"bridge_cam": BRIDGE_CAM_LOCAL,
		"walk_spawn": Vector3(0.0, 12.60, -8.50),
		"gangway_deck": Vector3(7.15, 5.40, 0.0),
		"bow_gun": Vector3(0.0, 5.45, -42.50),
		"vls_deck": Vector3(0.0, 5.40, -27.20),
		"boat_bay": Vector3(-6.40, 5.40, 11.20),
		"helideck_ops": Vector3(-5.85, 5.40, 49.50),
		"interior_hatch": Vector3(6.25, 5.40, -6.00),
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
	}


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

		# Close Main Deck top strip from centerline to sheer (keeping VLS recesses & bow flare crisp!)
		for si: int in range(n_st - 1):
			var d0_out := _station_point(stations[si],     6, side_sign)
			var d1_out := _station_point(stations[si + 1], 6, side_sign)
			var d0_in := Vector3(0.0, d0_out.y, d0_out.z)
			var d1_in := Vector3(0.0, d1_out.y, d1_out.z)
			var dcol := c_helideck if d0_out.z >= 47.0 else c_deck
			_st_quad_outward(st, d0_in, d1_in, d1_out, d0_out, dcol, Vector3.UP)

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
	# D. FORWARD STEALTH SUPERSTRUCTURE, BRIDGE HOUSE, MONOLIT-34K1 & PUMA RADARS
	# --------------------------------------------------------------------------
	# Main lower superstructure stealth block (Y = 5.40..12.60, z = -15.4..+11.0, sloping tumblehome sides!)
	# Leaves walkable port & starboard corridors at |x| in [5.85..7.35]
	_build_stealth_frustum(st, Vector3(0.0, 5.40, -2.20), Vector2(11.40, 26.40), Vector2(9.90, 24.40), 7.20, c_grey, c_grey_hi)
	# Forward sloped stealth glacis shielding base of bridge (z = -15.4..-12.6, Y = 5.40..9.20)
	_build_stealth_frustum(st, Vector3(0.0, 5.40, -14.10), Vector2(11.10, 3.20), Vector2(9.80, 2.00), 3.80, c_grey_hi, c_grey)

	# Bridge Deck Floor & Reverse-Raked Glass Bridge Frame (Y = 12.60..15.65, z = -12.40..-6.00)
	# Lower bridge parapet wall below glass (Y = 12.60..13.55)
	_build_stealth_frustum(st, Vector3(0.0, 12.60, -9.20), Vector2(9.60, 6.20), Vector2(9.90, 6.50), 0.95, c_grey, c_grey_hi)
	# Bridge roof canopy overhanging forward for reverse-raked stealth glass (Y = 15.18..15.68)
	_build_stealth_frustum(st, Vector3(0.0, 15.18, -9.20), Vector2(10.30, 7.00), Vector2(9.50, 6.40), 0.50, c_grey_hi, c_deck)
	# Aft bridge enclosure wall (z = -6.10, Y = 12.60..15.30) separating bridge from pyramidal mast base
	_st_box(st, Vector3(0.0, 13.95, -6.10), Vector3(9.60, 2.70, 0.36), c_grey_sh)
	# Reverse-raked forward & side anti-glare window mullions (clear around BRIDGE_CAM_LOCAL (0, 14.40, -9.80)!)
	var mullion_xs: Array[float] = [-4.85, -3.20, -1.60, 0.0, 1.60, 3.20, 4.85]
	for mx: float in mullion_xs:
		var z_bot := -12.25 if absf(mx) < 4.5 else -11.95
		var z_top := -12.62 if absf(mx) < 4.5 else -12.28
		_st_beam(st, Vector3(mx, 13.52, z_bot), Vector3(mx * 1.03, 15.22, z_top), 0.12, 0.14, c_mullion)
	for sx: float in [-1.0, 1.0]:
		for sz_m: float in [-10.80, -9.00, -7.20]:
			_st_beam(st, Vector3(sx * 4.86, 13.52, sz_m), Vector3(sx * 5.04, 15.22, sz_m), 0.12, 0.14, c_mullion)
		# Cantilevered Stealth Bridge Wings (Y = 12.60, x = +-4.8..+-6.95, z = -10.8..-7.5)
		_st_box(st, Vector3(sx * 5.85, 12.48, -9.15), Vector3(2.25, 0.26, 3.30), c_grey_hi)
		_st_box(st, Vector3(sx * 6.92, 13.06, -9.15), Vector3(0.14, 1.06, 3.30), c_grey)
		_st_box(st, Vector3(sx * 5.85, 13.06, -10.75), Vector3(2.25, 1.06, 0.14), c_grey)
		# Bridge wing navigation gyro repeater pedestal
		_st_box(st, Vector3(sx * 6.35, 13.12, -10.05), Vector3(0.46, 0.98, 0.42), c_mullion)
		# Exterior stealth stairways (Main Deck 5.40 -> Mid-Landing 9.00 -> Bridge Deck 12.60)
		_st_box(st, Vector3(sx * 6.28, 8.92, -12.00), Vector3(1.45, 0.18, 2.50), c_grey_sh)
		_st_beam(st, Vector3(sx * 6.40, 5.40, -16.10), Vector3(sx * 6.40, 9.00, -12.60), 1.05, 0.22, c_vls_frame)
		_st_beam(st, Vector3(sx * 6.20, 9.00, -11.40), Vector3(sx * 6.20, 12.60, -8.00), 1.05, 0.22, c_vls_frame)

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
	# Base pedestal rising from superstructure deck Y = 12.60 up to Y = 15.80 (z = -5.6..+4.6)
	_build_stealth_frustum(st, Vector3(0.0, 12.60, -0.50), Vector2(8.60, 10.00), Vector2(7.30, 8.40), 3.20, c_grey, c_grey_hi)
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
	# F. MIDSHIP STEALTH FUNNEL, AFT SECONDARY MAST, BOAT BAY & PAKET-NK RECESSES
	# --------------------------------------------------------------------------
	# Midship stealth hull superstructure block (z = +11.0..+32.5, leaving Port Boat Bay alcove OPEN!)
	# Starboard side runs solid to x = +5.75; Port side steps INWARD at z = +11.2..+20.8 to x = -4.20 for boat bay!
	_build_stealth_frustum(st, Vector3(1.35, 5.40, 16.00), Vector2(8.80, 10.60), Vector2(7.80, 10.00), 6.10, c_grey, c_grey_hi)
	# Boat bay floor shelf & overhead roof slab enclosing BOAT_BAY_STOW_LOCAL (-6.40, 5.65, 16.0)
	_st_box(st, Vector3(-5.80, 5.46, 16.00), Vector3(3.20, 0.14, 9.80), c_deck)
	_st_box(st, Vector3(-5.55, 9.65, 16.00), Vector3(3.40, 0.56, 10.00), c_grey_hi)
	# Midship aft block behind boat bay (z = +21.0..+32.8)
	_build_stealth_frustum(st, Vector3(0.0, 5.40, 26.90), Vector2(11.40, 11.80), Vector2(10.00, 11.20), 6.10, c_grey, c_grey_hi)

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
	# G. ENCLOSED AFT HELICOPTER HANGAR (z = +32.8..+47.5) & STERN HELIDECK NETS
	# --------------------------------------------------------------------------
	# Hollow enclosed hangar walls around HANGAR_STOW_LOCAL = (0, 5.44, 40.5):
	# Interior clear cavity: x in [-4.50..+4.50], y in [5.42..10.62], z in [+33.8..+47.5]
	# Exterior tumblehome side walls (port & stbd) + forward bulkhead + roof deck (Y = 11.45)
	for sx: float in [-1.0, 1.0]:
		# Solid sloped outer hangar side wall (bottom x = +-5.75..+-4.50, top x = +-5.05..+-4.50)
		var x_ob: float = sx * 5.75
		var x_ot: float = sx * 5.05
		var x_in: float = sx * 4.50
		var z_f: float = 32.80
		var z_a: float = 47.50
		var y_b: float = 5.40
		var y_t: float = 11.45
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
	# Hangar roof slab (Y = 10.65..11.46) supporting twin Palash CIWS mounts + aft lintel over door
	_st_box(st, Vector3(0.0, 11.05, 40.15), Vector3(10.10, 0.82, 14.70), c_grey_hi)
	_st_box(st, Vector3(0.0, 10.62, 40.60), Vector3(8.98, 0.10, 13.70), c_hangar_int)
	# Forward hangar interior bulkhead at z = 33.60 & floor rail tracks for Ka-27PL tow
	_st_box(st, Vector3(0.0, 8.02, 33.40), Vector3(9.10, 5.24, 0.60), c_hangar_int)
	_st_box(st, Vector3(0.0, 5.42, 40.60), Vector3(8.98, 0.06, 13.80), c_helideck)
	for rx: float in [-0.68, 0.68]:
		_st_box(st, Vector3(rx, 5.455, 44.50), Vector3(0.10, 0.025, 19.00), c_steel_lt)
	# Hangar roof flight-control booth overlooking stern helideck
	_st_box(st, Vector3(0.0, 12.15, 45.80), Vector3(3.40, 1.38, 2.20), c_grey_sh)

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

	# Stealth low-observable stanchion guardrails along port & starboard midship walkways
	for sx: float in [-1.0, 1.0]:
		_add_2tier_railing(st, Vector3(sx * 7.36, 5.40, -15.50), Vector3(sx * 7.36, 5.40, 10.50), 1.02, 10, c_steel_lt)
		_add_2tier_railing(st, Vector3(sx * 7.26, 5.40, 21.50), Vector3(sx * 7.05, 5.40, 47.40), 1.02, 10, c_steel_lt)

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

	# Bridge interior deck & ceiling soffit (strictly clear around BRIDGE_CAM_LOCAL = (0, 14.40, -9.80)!)
	_st_box(st, Vector3(0.0, 12.62, -9.20), Vector3(9.35, 0.08, 6.00), c_floor)
	_st_box(st, Vector3(0.0, 15.16, -9.20), Vector3(9.40, 0.08, 6.10), c_ceiling)

	# U-shaped Wraparound Russian Naval Integrated Bridge Console (Y = 12.64..13.56, z = -11.75..-10.82)
	_st_box(st, Vector3(0.0, 13.06, -11.30), Vector3(7.40, 0.86, 0.86), c_console)
	_st_box(st, Vector3(0.0, 13.53, -11.34), Vector3(7.50, 0.10, 0.96), c_top, Vector3(0.12, 0.0, 0.0))
	# Angled port & starboard wing console arms
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 3.85, 13.06, -10.35), Vector3(0.84, 0.86, 1.85), c_console, Vector3(0.0, sx * 0.24, 0.0))
		_st_box(st, Vector3(sx * 3.85, 13.52, -10.35), Vector3(0.90, 0.08, 1.92), c_top, Vector3(0.0, sx * 0.24, 0.0))
	# Central helm pedestal & EOT throttle housing (backing HelmWheel at z=-10.85 & EotLeverL/R at z=-10.92)
	_st_box(st, Vector3(0.0, 13.15, -10.98), Vector3(1.65, 0.92, 0.42), c_dark)
	_st_box(st, Vector3(0.61, 13.55, -10.92), Vector3(0.32, 0.08, 0.36), c_brass)

	# Overhead bridge repeater instrument hood (Y = 14.94, cleanly ABOVE camera eye Y = 14.40!)
	_st_box(st, Vector3(0.0, 14.96, -11.65), Vector3(4.60, 0.30, 0.48), c_dark, Vector3(-0.22, 0.0, 0.0))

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

	# Port & Starboard sloped side bridge windows
	for sx: float in [-1.0, 1.0]:
		_st_quad_outward(st,
			Vector3(sx * 4.86, 13.54, -12.18), Vector3(sx * 4.86, 13.54, -6.22),
			Vector3(sx * 5.04, 15.20, -6.22),  Vector3(sx * 5.04, 15.20, -12.52),
			c_bridge_g, Vector3(sx, -0.15, 0.0))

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

	# 1. International Maritime Navigation Lights (Port Red / Stbd Green / White Masthead & Stern)
	_st_box(st, Vector3(-6.98, 13.58, -10.50), Vector3(0.18, 0.24, 0.28), c_red)
	_st_box(st, Vector3( 6.98, 13.58, -10.50), Vector3(0.18, 0.24, 0.28), c_green)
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
	# Hangar doorway overhead status bar & floodlight strips (unshaded emissive, 0 dynamic lights!)
	_st_box(st, Vector3(0.0, 10.88, 47.54), Vector3(2.80, 0.14, 0.08), c_green)
	for sx: float in [-2.40, 2.40]:
		_st_box(st, Vector3(sx, 10.76, 47.54), Vector3(0.75, 0.16, 0.08), c_white)

	# 3. Softly Glowing Bridge Console MFD Screens (visible in 1st-person bridge view!)
	var mfd_xs: Array[float] = [-2.75, -1.75, -0.78, 1.15, 2.05, 2.95]
	for mi: int in range(mfd_xs.size()):
		var mx: float = mfd_xs[mi]
		var mcol: Color = c_cyan if (mi == 0 or mi == 3) else (c_green if (mi == 1 or mi == 4) else c_amber)
		_st_box(st, Vector3(mx, 13.68, -11.34), Vector3(0.68, 0.34, 0.04), mcol, Vector3(-0.36, 0.0, 0.0))
	# Overhead bridge repeater glow strips (SPD / HDG / RUD / POLIMENT)
	for ox: float in [-1.65, -0.55, 0.55, 1.65]:
		_st_box(st, Vector3(ox, 14.95, -11.40), Vector3(0.84, 0.18, 0.03), c_cyan if ox < 0.0 else c_amber, Vector3(-0.22, 0.0, 0.0))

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
	# Pivoted cleanly at top lintel (y = 0), hanging down 5.22m to deck Y = 5.40!
	_st_box(st, Vector3(0.0, -2.61, 0.0), Vector3(7.42, 5.22, 0.20), c_door)
	# Segmented horizontal rolling-shutter ribs + bottom yellow safety strip
	for si: int in range(7):
		var sy: float = -0.55 - float(si) * 0.68
		_st_box(st, Vector3(0.0, sy, 0.11), Vector3(7.24, 0.09, 0.06), c_slat)
	_st_box(st, Vector3(0.0, -5.06, 0.12), Vector3(7.24, 0.22, 0.05), c_warn)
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
# 5. HARDWARE ARRAY OCCLUDER (STRICTLY INSIDE SOLID HULL & SUPERSTRUCTURE CORES)
# ==============================================================================

static func _get_or_build_occluder() -> ArrayOccluder3D:
	if _cached_occluder != null:
		return _cached_occluder
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()
	# Solid hull volume blocks (strictly inside outer tumblehome hull skin)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 0.70, -45.50), Vector3(6.80, 8.60, 14.00))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 0.55, -24.00), Vector3(11.80, 8.80, 26.00))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 0.55,  14.00), Vector3(13.60, 8.80, 48.00))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 1.30,  51.00), Vector3(10.80, 7.20, 24.00))
	# Solid forward superstructure, pyramidal mast core & midship funnel (leaves Bridge glass & Hangar cavity open!)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 8.95, -2.20), Vector3(9.40, 6.90, 23.00))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 19.80, -0.50), Vector3(4.20, 13.00, 4.40))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(1.50, 8.40, 16.00), Vector3(7.40, 5.60, 9.60))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 8.40, 26.90), Vector3(9.60, 5.60, 10.80))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 13.70, 16.20), Vector3(5.20, 4.40, 7.20))
	# Hangar roof & forward bulkhead occluders (leaves hollow hangar bay open for Ka-27PL!)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 11.05, 40.15), Vector3(9.60, 0.65, 14.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 8.00, 33.35), Vector3(8.80, 4.90, 0.45))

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

	_st_quad_outward(st, b0, t0, t1, b1, col_side, Vector3(0.0, 0.15,  1.0))
	_st_quad_outward(st, b1, t1, t2, b2, col_side, Vector3( 1.0, 0.15, 0.0))
	_st_quad_outward(st, b2, t2, t3, b3, col_side, Vector3(0.0, 0.15, -1.0))
	_st_quad_outward(st, b3, t3, t0, b0, col_side, Vector3(-1.0, 0.15, 0.0))
	_st_quad_outward(st, t0, t3, t2, t1, col_top, Vector3.UP)
	_st_quad_outward(st, b0, b1, b2, b3, col_side, Vector3.DOWN)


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
