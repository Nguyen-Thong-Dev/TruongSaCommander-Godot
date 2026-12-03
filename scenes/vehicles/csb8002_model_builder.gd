extends RefCounted
class_name CSB8002ModelBuilder

## V4.0 Wave 4 — Authentic Vietnam Coast Guard CSB 8002 (Damen OPV 9014 / DN-2000) Procedural Builder
## Specifications: Length 80.0m (bow -Z = -40.0, stern +Z = +40.0), Beam 12.5m (half-beam 6.25m), Draft -3.40m.
## Exterior Architecture (matched directly to authentic CSB 8002 reference photographs):
## - Soft naval white upper hull, dark burgundy lower hull + prominent protruding bulbous bow, crisp black waterline
## - Conformal high-res procedural Coast Guard livery atlas (1 DC): slanted Navy + wide Orange-Red racing stripes
##   with Vietnam Coast Guard shield emblem, bold "8002" on bow flanks & rounded transom stern,
##   "VIETNAM COAST GUARD" along lower white hull, "CẢNH SÁT BIỂN VIỆT NAM" along midship superstructure,
##   bright Red-Gold Vietnam National Flags painted on outboard faces of BOTH split side funnels,
##   and crisp Aft Helideck aiming circle + yellow "H" centered at Vector3(0.0, 4.62, +29.5)!
## - Raised foredeck w/ white jackstaff, windlass/chains, 2x articulated 23mm Naval Autocannon Turrets,
##   Panoramic 270-degree Transparent Glass Bridge + Port/Starboard Bridge Wings, 2x Red Fire Water Cannons atop
##   bridge roof, Tall Multi-Tier White Lattice Radar Mast w/ 2 rotating radar scanners & Vietnam flag,
##   Twin Split Side Funnels framing open archway over helideck, Open Boat Bays w/ orange lifeboats & orange RHIB,
##   Angled metallic helideck safety netting, Twin underwater bronze propellers & Twin rudders.
## - Seamless Walkable 3-Compartment Interior built DIRECTLY inside hull (NO Y=-180 teleport):
##   Comp 1 Panoramic Bridge (Y=8.40) <-> Internal Stairs <-> Comp 2 Combat & Rescue CIC (Y=5.20)
##   <-> Comp 3 Officers' Lounge & Rescue Medbay (Y=5.20) <-> Aft Steps <-> Aft Helideck (Y=4.60)
##   + Symmetrical Side Boarding Galleries (Y=4.65) landing cleanly at Finger Pier 3 East gangway!
## - 5 Animated Vietnam Coast Guard NPCs via HumanoidRigHelper (helmsman, lookout, cic_officer, medic, flight_deck).
## - Metal iOS 60 FPS Guardrails: ~14-16 active Draw Calls, cast_shadow = OFF, matte Wave-1 PBR, max 2 short-range
##   interior OmniLight3Ds (visible = false initially, shadow_enabled = false).

const SHIP_LENGTH: float = 80.0
const SHIP_BEAM: float = 12.5
const HALF_BEAM: float = 6.25
const DRAFT_Y: float = -3.40
const HELIDECK_Y: float = 4.60
const HELIDECK_PAD_LOCAL := Vector3(0.0, 4.65, 29.5)

# Cached shared resources (zero runtime rebuild bloat)
static var _cached_hull_mesh: ArrayMesh = null
static var _cached_livery_mesh: ArrayMesh = null
static var _cached_interior_mesh: ArrayMesh = null
static var _cached_lower_interior_mesh: ArrayMesh = null
static var _cached_glass_mesh: ArrayMesh = null
static var _cached_screens_mesh: ArrayMesh = null
static var _cached_lower_screens_mesh: ArrayMesh = null
static var _cached_emissive_mesh: ArrayMesh = null
static var _cached_lower_emissive_mesh: ArrayMesh = null
static var _cached_turret_yaw_mesh: ArrayMesh = null
static var _cached_turret_pitch_mesh: ArrayMesh = null
static var _cached_water_cannon_mesh: ArrayMesh = null
static var _cached_radar_mesh: ArrayMesh = null
static var _cached_prop_mesh: ArrayMesh = null
static var _cached_rudder_mesh: ArrayMesh = null
static var _cached_wheel_mesh: ArrayMesh = null

static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_interior_mat: StandardMaterial3D = null
static var _cached_glass_mat: StandardMaterial3D = null
static var _cached_livery_mat: StandardMaterial3D = null
static var _cached_screens_mat: StandardMaterial3D = null
static var _cached_emissive_mat: StandardMaterial3D = null
static var _cached_metal_mat: StandardMaterial3D = null
static var _cached_bronze_mat: StandardMaterial3D = null
static var _cached_rope_mat: StandardMaterial3D = null
static var _cached_wand_mat: StandardMaterial3D = null
static var _cached_livery_tex: ImageTexture = null
static var _cached_screens_tex: ImageTexture = null


# ==============================================================================
# SHARED MATTE WAVE-1 PBR MATERIALS & PROCEDURAL ATLASES
# ==============================================================================

static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.78
	m.metallic = 0.08
	m.metallic_specular = 0.22
	var nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.26
		m.uv1_scale = Vector3(0.24, 0.24, 0.24)
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 4.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_hull_mat = m
	return m


static func _get_interior_mat() -> StandardMaterial3D:
	if _cached_interior_mat != null:
		return _cached_interior_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.82
	m.metallic = 0.06
	m.metallic_specular = 0.18
	_cached_interior_mat = m
	return m


static func _get_glass_mat() -> StandardMaterial3D:
	if _cached_glass_mat != null:
		return _cached_glass_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.56, 0.76, 0.84, 0.20)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 1
	m.roughness = 0.12
	m.metallic = 0.10
	m.metallic_specular = 0.55
	_cached_glass_mat = m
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
	m.metallic = 0.05
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_livery_mat = m
	return m


static func _get_screens_mat() -> StandardMaterial3D:
	if _cached_screens_mat != null:
		return _cached_screens_mat
	var tex := _get_or_build_screens_texture()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.08, 1.10, 1.12)
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_screens_mat = m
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
	m.roughness = 0.56
	m.metallic = 0.28
	m.metallic_specular = 0.32
	_cached_metal_mat = m
	return m


static func _get_bronze_mat() -> StandardMaterial3D:
	if _cached_bronze_mat != null:
		return _cached_bronze_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.38
	m.metallic = 0.72
	m.metallic_specular = 0.52
	_cached_bronze_mat = m
	return m


static func _get_rope_mat() -> StandardMaterial3D:
	if _cached_rope_mat != null:
		return _cached_rope_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.70, 0.64, 0.50)
	m.roughness = 0.92
	m.metallic_specular = 0.14
	_cached_rope_mat = m
	return m


static func _get_wand_mat() -> StandardMaterial3D:
	if _cached_wand_mat != null:
		return _cached_wand_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.44, 0.08)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.38, 0.05)
	m.emission_energy_multiplier = 2.2
	m.roughness = 0.35
	_cached_wand_mat = m
	return m


# ==============================================================================
# PUBLIC API 1: BUILD COMPLETE CSB 8002 VESSEL + SEAMLESS 3-COMP INTERIOR + 5 CREW
# ==============================================================================

static func build_vessel(parent: Node3D) -> Dictionary:
	var model_root := Node3D.new()
	model_root.name = "CSB8002_ModelRoot"
	model_root.set_meta("no_batch", true)
	parent.add_child(model_root)

	# 1. Main Exterior Hull, Bulbous Bow, Superstructure, Split Funnels, Boat Bays, Mast, Helideck Netting (1 DC)
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "CSB_ExteriorHull"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 2600.0
	hull_mi.visibility_range_end_margin = 180.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	model_root.add_child(hull_mi)

	# 2. High-Res Conformal Coast Guard Livery, Funnel Flags & Helideck H (1 DC)
	var livery_mi := MeshInstance3D.new()
	livery_mi.name = "CSB_LiveryAndHelideckDecals"
	livery_mi.mesh = _get_or_build_livery_mesh()
	livery_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	livery_mi.visibility_range_end = 1400.0
	model_root.add_child(livery_mi)

	# 3. Seamless Interior Split:
	#    - Bridge Interior + Bridge Screens stay on model_root (visible through 270° panoramic glass!)
	#    - LowerInteriorGroup (CIC, Lounge/Medbay, internal stairs, lower screens/LEDs, CIC/Medic NPCs)
	#      starts HIDDEN and turns visible ONLY when player boards / walks on CSB 8002 -> huge Metal iOS DC savings!
	var interior_mi := MeshInstance3D.new()
	interior_mi.name = "CSB_BridgeInterior"
	interior_mi.mesh = _get_or_build_interior_mesh()
	interior_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	interior_mi.visibility_range_end = 75.0
	model_root.add_child(interior_mi)

	var lower_interior_group := Node3D.new()
	lower_interior_group.name = "LowerInteriorGroup"
	lower_interior_group.visible = false
	model_root.add_child(lower_interior_group)

	var lower_int_mi := MeshInstance3D.new()
	lower_int_mi.name = "CSB_LowerInterior"
	lower_int_mi.mesh = _get_or_build_lower_interior_mesh()
	lower_int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_interior_group.add_child(lower_int_mi)

	# 4. Panoramic 270-deg Transparent Bridge Glass & Porthole Windows (1 DC)
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "CSB_BridgeAndPortholeGlass"
	glass_mi.mesh = _get_or_build_glass_mesh()
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_mi.visibility_range_end = 900.0
	model_root.add_child(glass_mi)

	# 5. Glowing Tactical Screens (Bridge screens on model_root; CIC/HeliOps screens in LowerInteriorGroup)
	var screens_mi := MeshInstance3D.new()
	screens_mi.name = "CSB_BridgeScreens"
	screens_mi.mesh = _get_or_build_screens_mesh()
	screens_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screens_mi.visibility_range_end = 55.0
	model_root.add_child(screens_mi)

	var lower_screens_mi := MeshInstance3D.new()
	lower_screens_mi.name = "CSB_LowerTacticalScreens"
	lower_screens_mi.mesh = _get_or_build_lower_screens_mesh()
	lower_screens_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_interior_group.add_child(lower_screens_mi)

	# 6. Emissive Navigation Lights & Bridge LEDs (1 DC) + Lower Interior Ceiling LEDs in LowerInteriorGroup
	var emissive_mi := MeshInstance3D.new()
	emissive_mi.name = "CSB_EmissiveLights"
	emissive_mi.mesh = _get_or_build_emissive_mesh()
	emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emissive_mi.visibility_range_end = 950.0
	model_root.add_child(emissive_mi)

	var lower_emissive_mi := MeshInstance3D.new()
	lower_emissive_mi.name = "CSB_LowerCeilingLEDs"
	lower_emissive_mi.mesh = _get_or_build_lower_emissive_mesh()
	lower_emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_interior_group.add_child(lower_emissive_mi)

	# 7. Waving Vietnam National Flag atop White Lattice Radar Mast (1 DC)
	var flag := WorldBuilderUtils.add_vietnam_flag(model_root, Vector3(0.0, 21.85, -3.55), 2.30, 1.54, false)
	flag.name = "CSB_MastVietnamFlag"
	flag.rotation.y = -PI * 0.5
	flag.visibility_range_end = 680.0

	# 8. Twin Rotating 23mm Naval Autocannon Turrets (Forward of Bridge at x = +-3.20, y = 6.50, z = -15.50)
	var tl := _spawn_23mm_turret(model_root, "TurretLeft", Vector3(-3.20, 6.50, -15.50))
	var tr := _spawn_23mm_turret(model_root, "TurretRight", Vector3( 3.20, 6.50, -15.50))

	# 9. Twin Red Fire-Fighting Water Cannons (Monitors) atop Bridge Roof (x = +-2.80, y = 11.55, z = -7.60)
	var wcl := _spawn_water_cannon(model_root, "WaterCannonL", Vector3(-2.80, 11.55, -7.60))
	var wcr := _spawn_water_cannon(model_root, "WaterCannonR", Vector3( 2.80, 11.55, -7.60))

	# 10. Two Rotating Horizontal Radar Scanners atop Multi-Tier White Lattice Mast
	var radars: Array[Node3D] = []
	var radar_positions: Array[Array] = [
		["RadarLower_XBand", Vector3(0.0, 15.65, -6.05), 0.88],
		["RadarUpper_SBand", Vector3(0.0, 19.25, -5.20), 1.12],
	]
	for rp in radar_positions:
		var r_piv := Node3D.new()
		r_piv.name = str(rp[0])
		r_piv.position = rp[1] as Vector3
		var r_sc := float(rp[2])
		r_piv.scale = Vector3(r_sc, 1.0, r_sc)
		model_root.add_child(r_piv)
		var r_mi := MeshInstance3D.new()
		r_mi.name = "%s_Mesh" % str(rp[0])
		r_mi.mesh = _get_or_build_radar_mesh()
		r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r_mi.visibility_range_end = 820.0
		r_piv.add_child(r_mi)
		radars.append(r_piv)

	# 11. Twin Underwater Bronze Propellers & Twin Rudders beneath Stern (culled when moored/far -> 0 DC!)
	var underwater_drive_group := Node3D.new()
	underwater_drive_group.name = "UnderwaterDriveGroup"
	underwater_drive_group.visible = false
	model_root.add_child(underwater_drive_group)

	var propellers: Array[Node3D] = []
	var rudders: Array[Node3D] = []
	for side_idx in range(2):
		var sx: float = -2.55 if side_idx == 0 else 2.55
		var tag := "Port" if side_idx == 0 else "Stbd"

		var p_piv := Node3D.new()
		p_piv.name = "Propeller_%s" % tag
		p_piv.position = Vector3(sx, -2.22, 34.55)
		underwater_drive_group.add_child(p_piv)
		var p_mi := MeshInstance3D.new()
		p_mi.name = "PropellerMesh_%s" % tag
		p_mi.mesh = _get_or_build_prop_mesh()
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p_mi.visibility_range_end = 55.0
		p_piv.add_child(p_mi)
		propellers.append(p_piv)

		var rud_piv := Node3D.new()
		rud_piv.name = "Rudder_%s" % tag
		rud_piv.position = Vector3(sx, -2.05, 37.30)
		underwater_drive_group.add_child(rud_piv)
		var rud_mi := MeshInstance3D.new()
		rud_mi.name = "RudderMesh_%s" % tag
		rud_mi.mesh = _get_or_build_rudder_mesh()
		rud_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rud_mi.visibility_range_end = 55.0
		rud_piv.add_child(rud_mi)
		rudders.append(rud_piv)

	# 12. Bridge Electronic Steering Wheel Pivot (inside Comp 1 Bridge)
	var helm_wheel := Node3D.new()
	helm_wheel.name = "BridgeHelmWheel"
	helm_wheel.position = Vector3(0.0, 9.36, -7.38)
	helm_wheel.rotation.x = 0.36
	model_root.add_child(helm_wheel)
	var wheel_mi := MeshInstance3D.new()
	wheel_mi.name = "BridgeHelmWheelMesh"
	wheel_mi.mesh = _get_or_build_wheel_mesh()
	wheel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel_mi.visibility_range_end = 45.0
	helm_wheel.add_child(wheel_mi)

	# 13. Max 2 Short-Range Interior OmniLight3Ds (shadow_enabled = false, visible = false by default!)
	var interior_lights: Array[OmniLight3D] = []
	var light_specs: Array[Array] = [
		["BridgeInteriorLight", Vector3(0.0, 10.65, -5.20), Color(0.95, 0.97, 1.0), 1.25, model_root],
		["CICLoungeInteriorLight", Vector3(0.0, 7.65, 5.80), Color(0.94, 0.97, 1.0), 1.40, lower_interior_group],
	]
	for ls in light_specs:
		var omni := OmniLight3D.new()
		omni.name = str(ls[0])
		omni.position = ls[1] as Vector3
		omni.light_color = ls[2] as Color
		omni.light_energy = float(ls[3])
		omni.omni_range = 12.0
		omni.omni_attenuation = 1.45
		omni.shadow_enabled = false
		omni.visible = false
		(ls[4] as Node3D).add_child(omni)
		interior_lights.append(omni)

	# 14. 5 Animated Vietnam Coast Guard Crew NPCs split cleanly across DeckCrewGroup (<=45m / aboard)
	#     and LowerInteriorGroup (only when aboard) so distant Naval Port & UAV Live Feed save ~86 surfaces!
	var deck_crew_group := Node3D.new()
	deck_crew_group.name = "DeckCrewGroup"
	deck_crew_group.visible = false
	model_root.add_child(deck_crew_group)
	var crew_rigs := _spawn_coast_guard_crew(deck_crew_group, lower_interior_group)

	# 15. Solid Layer-1 Exterior Hull Collider raised to Y = 4.65m matching main deck!
	var hull_sb := StaticBody3D.new()
	hull_sb.name = "CSB8002HullCollider"
	hull_sb.collision_layer = 1
	hull_sb.collision_mask = 0
	var hull_col := CollisionShape3D.new()
	var hull_sh := BoxShape3D.new()
	hull_sh.size = Vector3(12.2, 7.65, 76.0)
	hull_col.shape = hull_sh
	hull_col.position = Vector3(0.0, 0.825, 0.0)
	hull_sb.add_child(hull_col)
	model_root.add_child(hull_sb)

	# 16. V4.1.0 Seamless Walk Zones, Wall-Locked Doorways, Continuous Z-Stairs & CIC Sandtable Cutout!
	var walk_zones: Array[Dictionary] = [
		# Comp 1 Panoramic Bridge + Port/Stbd Bridge Wings connected ONLY via the 2 side doorways (z in [-6.25, -4.55])!
		{"id": "bridge_main",          "min_x": -4.05, "max_x":  4.05, "min_z": -7.05, "max_z": -2.00, "floor_y": 8.40},
		{"id": "bridge_wing_port",     "min_x": -6.15, "max_x": -4.45, "min_z": -7.15, "max_z": -3.75, "floor_y": 8.40},
		{"id": "bridge_wing_stbd",     "min_x":  4.45, "max_x":  6.15, "min_z": -7.15, "max_z": -3.75, "floor_y": 8.40},
		{"id": "bridge_door_port",     "min_x": -4.55, "max_x": -3.95, "min_z": -6.25, "max_z": -4.55, "floor_y": 8.40},
		{"id": "bridge_door_stbd",     "min_x":  3.95, "max_x":  4.55, "min_z": -6.25, "max_z": -4.55, "floor_y": 8.40},
		# Comp 2 CIC split cleanly around the Bridge<->CIC stairwell footprint (x in [1.85..3.65], z in [-2.25..1.45])
		# and stopped cleanly at the steel bulkhead (z = 5.82) so player cannot walk under stairs or through walls!
		{"id": "cic_main_port",        "min_x": -3.95, "max_x":  1.82, "min_z": -3.80, "max_z":  5.82, "floor_y": 5.20},
		{"id": "cic_main_aft",         "min_x":  1.78, "max_x":  3.95, "min_z":  1.40, "max_z":  5.82, "floor_y": 5.20},
		# Central doorway connecting CIC (max_z=5.82) <-> Comp 3 Lounge/Medbay (min_z=6.18) ONLY through x in [-1.05..+1.05]!
		{"id": "door_cic_lounge",      "min_x": -1.05, "max_x":  1.05, "min_z":  5.75, "max_z":  6.25, "floor_y": 5.20},
		{"id": "lounge_medbay",        "min_x": -3.95, "max_x":  3.95, "min_z":  6.18, "max_z": 16.05, "floor_y": 5.20},
		{"id": "aft_helideck",         "min_x": -5.55, "max_x":  5.55, "min_z": 18.85, "max_z": 37.60, "floor_y": 4.60},
		# Starboard (pier-side when moored yaw=PI) & Port symmetrical side boarding galleries!
		{"id": "stbd_boarding_door",   "min_x":  3.60, "max_x":  5.75, "min_z":  1.85, "max_z":  3.95, "floor_y": 5.20},
		{"id": "stbd_gangway_deck",    "min_x":  4.45, "max_x":  5.95, "min_z": -2.10, "max_z":  1.10, "floor_y": 4.65},
		{"id": "port_boarding_door",   "min_x": -5.75, "max_x": -3.60, "min_z":  1.85, "max_z":  3.95, "floor_y": 5.20},
		{"id": "port_gangway_deck",    "min_x": -5.95, "max_x": -4.45, "min_z": -2.10, "max_z":  1.10, "floor_y": 4.65},
	]

	var stairs: Array[Dictionary] = [
		{"id": "stairs_bridge_cic",   "min_x":  1.85, "max_x":  3.65, "z_a": -2.25, "y_a": 8.40, "z_b":  1.50, "y_b": 5.20},
		{"id": "stairs_aft_helideck", "min_x": -1.30, "max_x":  1.30, "z_a": 16.00, "y_a": 5.20, "z_b": 19.05, "y_b": 4.60},
		{"id": "stairs_stbd_gangway", "min_x":  4.40, "max_x":  5.85, "z_a":  2.15, "y_a": 5.20, "z_b":  0.80, "y_b": 4.65},
		{"id": "stairs_port_gangway", "min_x": -5.85, "max_x": -4.40, "z_a":  2.15, "y_a": 5.20, "z_b":  0.80, "y_b": 4.65},
	]

	var walk_blockers: Array[Dictionary] = [
		# Central CIC Tactical East Sea Sandtable at (-0.40, 5.20, -1.20), size 1.76 x 1.28 + 0.20m body padding
		{"id": "cic_sandtable", "min_x": -1.48, "max_x": 0.68, "min_z": -2.04, "max_z": -0.36, "min_y": 4.80, "max_y": 6.60},
	]

	var interact_points: Dictionary = {
		"helm": Vector3(0.0, 8.40, -6.55),
		"heli_ops": Vector3(-1.55, 5.20, 3.60),
		"gangway_deck": Vector3(5.20, 4.65, -0.50),
		"bridge_cam": Vector3(1.05, 10.36, -5.35),
		"walk_spawn": Vector3(0.0, 8.40, -5.00),
	}

	return {
		"model_root": model_root,
		"lower_interior_group": lower_interior_group,
		"deck_crew_group": deck_crew_group,
		"underwater_drive_group": underwater_drive_group,
		"turret_left_yaw": tl["yaw"],
		"turret_left_pitch": tl["pitch"],
		"turret_left_muzzle": tl["muzzle"],
		"turret_right_yaw": tr["yaw"],
		"turret_right_pitch": tr["pitch"],
		"turret_right_muzzle": tr["muzzle"],
		"water_cannon_left_yaw": wcl["yaw"],
		"water_cannon_left_pitch": wcl["pitch"],
		"water_cannon_left_nozzle": wcl["nozzle"],
		"water_cannon_right_yaw": wcr["yaw"],
		"water_cannon_right_pitch": wcr["pitch"],
		"water_cannon_right_nozzle": wcr["nozzle"],
		"radars": radars,
		"propellers": propellers,
		"rudders": rudders,
		"interior_lights": interior_lights,
		"helideck_pad_local": HELIDECK_PAD_LOCAL,
		"helm_wheel": helm_wheel,
		"crew_rigs": crew_rigs,
		"walk_zones": walk_zones,
		"stairs": stairs,
		"walk_blockers": walk_blockers,
		"interact_points": interact_points,
	}


# ==============================================================================
# PUBLIC API 2: FINGER PIER 3 EAST BERTH MOORING ROPES & WALKABLE GANGWAY
# ==============================================================================

static func build_berth_mooring_and_gangway(
	parent: Node3D,
	ship_berth_pos: Vector3,
	pier_edge_x: float,
	pier_y: float = 2.85
) -> Node3D:
	var rig_root := Node3D.new()
	rig_root.name = "CSB8002MooringRig"
	rig_root.set_meta("no_batch", true)
	parent.add_child(rig_root)

	var dir_to_pier: float = 1.0 if pier_edge_x > ship_berth_pos.x else -1.0
	var bollard_x: float = pier_edge_x + dir_to_pier * 0.90  # 226.0 - 0.90 = 225.10 (exact Finger Pier 3 East bollards!)
	var bollard_y: float = pier_y + 0.42

	# Batch ALL 4 mooring hawsers + entire gangway structure into ONE single 1-DC vertex-colored ArrayMesh!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_rope   := Color(0.70, 0.64, 0.50)
	var c_steel  := Color(0.32, 0.36, 0.42)
	var c_white  := Color(0.90, 0.91, 0.92)
	var c_blue   := Color(0.14, 0.34, 0.62)
	var c_deck   := Color(0.52, 0.38, 0.24)
	var c_yellow := Color(0.92, 0.76, 0.16)

	# 1. Four Taut 3D Mooring Hawsers tying CSB 8002 (at yaw = PI, Bow South +Z) to Pier 3 East Bollards:
	#    z = 26.0 (Stern line), 47.5 (Aft spring), 67.5 (Fwd spring), 88.5 (Bow line)!
	var rope_pairs: Array[Array] = [
		[Vector3(ship_berth_pos.x + dir_to_pier * 5.95, ship_berth_pos.y + 4.78, ship_berth_pos.z - 29.5), Vector3(bollard_x, bollard_y, 26.0)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.22, ship_berth_pos.y + 4.82, ship_berth_pos.z - 13.0), Vector3(bollard_x, bollard_y, 47.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.12, ship_berth_pos.y + 5.45, ship_berth_pos.z + 12.0), Vector3(bollard_x, bollard_y, 67.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 4.25, ship_berth_pos.y + 6.08, ship_berth_pos.z + 27.5), Vector3(bollard_x, bollard_y, 88.5)],
	]
	for pair in rope_pairs:
		_st_strut(st, pair[0] as Vector3, pair[1] as Vector3, 0.058, c_rope)

	# 2. Sturdy Walkable Boarding Gangway w/ White/Coast-Guard-Blue Handrails bridging Pier 3 East <-> Ship Deck
	#    Centered at z = ship_berth_pos.z + 0.50 (58.50) to cleanly clear the yellow bollard at z = 56.50!
	var gw_z := ship_berth_pos.z + 0.50
	var pier_pt := Vector3(pier_edge_x + dir_to_pier * 0.15, pier_y + 0.05, gw_z)
	var ship_pt := Vector3(ship_berth_pos.x + dir_to_pier * 6.18, ship_berth_pos.y + 4.65, gw_z)
	var span := ship_pt - pier_pt
	var gw_len := span.length()
	var mid := (pier_pt + ship_pt) * 0.5

	var x_ax := span / maxf(gw_len, 0.001)
	var z_ax := x_ax.cross(Vector3.UP).normalized()
	if z_ax.length_squared() < 0.001:
		z_ax = Vector3.FORWARD
	var y_ax := z_ax.cross(x_ax).normalized()
	var gw_xf := Transform3D(Basis(x_ax, y_ax, z_ax), mid)

	var gw_w := 1.44
	var half_w := gw_w * 0.5
	# Non-slip tread deck + pier/ship aprons
	_st_box_xf(st, gw_xf, Vector3(0.0, -0.05, 0.0), Vector3(gw_len + 0.70, 0.12, gw_w), c_deck)
	_st_box_xf(st, gw_xf, Vector3(-gw_len * 0.5 - 0.36, -0.04, 0.0), Vector3(0.54, 0.09, gw_w), c_steel)
	_st_box_xf(st, gw_xf, Vector3( gw_len * 0.5 + 0.36, -0.04, 0.0), Vector3(0.54, 0.09, gw_w), c_steel)
	# Coast Guard cobalt-blue structural side stringers, yellow kick-plates, crisp white top handrails & posts
	var post_count: int = maxi(5, int(ceilf(gw_len / 1.25)) + 1)
	for sz: float in [-half_w - 0.04, half_w + 0.04]:
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.06, sz), Vector3(gw_len + 0.56, 0.24, 0.08), c_blue)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.20, sz), Vector3(gw_len + 0.42, 0.06, 0.05), c_yellow)
		_st_box_xf(st, gw_xf, Vector3(0.0, 1.02, sz), Vector3(gw_len + 0.38, 0.065, 0.065), c_white)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.56, sz), Vector3(gw_len + 0.38, 0.048, 0.048), c_blue)
		for pi in range(post_count):
			var px := lerpf(-gw_len * 0.48, gw_len * 0.48, float(pi) / float(post_count - 1))
			_st_box_xf(st, gw_xf, Vector3(px, 0.52, sz), Vector3(0.055, 0.98, 0.055), c_white)

	var rig_mesh := st.commit()
	rig_mesh.surface_set_material(0, _get_interior_mat())
	var rig_mi := MeshInstance3D.new()
	rig_mi.name = "CSB8002MooringAndGangwayMesh"
	rig_mi.mesh = rig_mesh
	rig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig_mi.visibility_range_end = 420.0
	rig_root.add_child(rig_mi)

	# Single solid Layer-1 walkable gangway collider (toggled cleanly by CSB8002Vessel on unmooring!)
	var gw_sb := StaticBody3D.new()
	gw_sb.name = "CSB8002GangwayCollider"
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
# ARTICULATED WEAPONS & WATER CANNONS SPAWNERS
# ==============================================================================

static func _spawn_23mm_turret(parent: Node3D, turret_name: String, pos: Vector3) -> Dictionary:
	var yaw_piv := Node3D.new()
	yaw_piv.name = "%s_Yaw" % turret_name
	yaw_piv.position = pos
	parent.add_child(yaw_piv)

	var yaw_mi := MeshInstance3D.new()
	yaw_mi.name = "%s_Carriage" % turret_name
	yaw_mi.mesh = _get_or_build_turret_yaw_mesh()
	yaw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yaw_mi.visibility_range_end = 780.0
	yaw_piv.add_child(yaw_mi)

	var pitch_piv := Node3D.new()
	pitch_piv.name = "%s_Pitch" % turret_name
	pitch_piv.position = Vector3(0.0, 0.62, -0.05)
	yaw_piv.add_child(pitch_piv)

	var pitch_mi := MeshInstance3D.new()
	pitch_mi.name = "%s_Barrels" % turret_name
	pitch_mi.mesh = _get_or_build_turret_pitch_mesh()
	pitch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pitch_mi.visibility_range_end = 780.0
	pitch_piv.add_child(pitch_mi)

	var muzzle := Node3D.new()
	muzzle.name = "%s_Muzzle" % turret_name
	muzzle.position = Vector3(0.0, 0.0, -1.94)
	pitch_piv.add_child(muzzle)

	return {"yaw": yaw_piv, "pitch": pitch_piv, "muzzle": muzzle}


static func _spawn_water_cannon(parent: Node3D, cannon_name: String, pos: Vector3) -> Dictionary:
	var yaw_piv := Node3D.new()
	yaw_piv.name = "%s_Yaw" % cannon_name
	yaw_piv.position = pos
	parent.add_child(yaw_piv)

	var pitch_piv := Node3D.new()
	pitch_piv.name = "%s_Pitch" % cannon_name
	pitch_piv.position = Vector3(0.0, 0.32, 0.0)
	yaw_piv.add_child(pitch_piv)

	var mon_mi := MeshInstance3D.new()
	mon_mi.name = "%s_MonitorMesh" % cannon_name
	mon_mi.mesh = _get_or_build_water_cannon_mesh()
	mon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon_mi.visibility_range_end = 780.0
	pitch_piv.add_child(mon_mi)

	var nozzle := Node3D.new()
	nozzle.name = "%s_Nozzle" % cannon_name
	nozzle.position = Vector3(0.0, 0.14, -1.36)
	pitch_piv.add_child(nozzle)

	return {"yaw": yaw_piv, "pitch": pitch_piv, "nozzle": nozzle}


# ==============================================================================
# 5 ANIMATED VIETNAM COAST GUARD CREW NPCS (HumanoidRigHelper)
# ==============================================================================

static func _spawn_coast_guard_crew(deck_parent: Node3D, lower_parent: Node3D) -> Array[Dictionary]:
	var crew_list: Array[Dictionary] = []
	var deck_holder := Node3D.new()
	deck_holder.name = "CSB8002DeckCrew"
	deck_parent.add_child(deck_holder)
	var lower_holder := Node3D.new()
	lower_holder.name = "CSB8002LowerCrew"
	lower_parent.add_child(lower_holder)

	var c_csb_blue := Color(0.14, 0.34, 0.64)
	var c_navy_tr  := Color(0.08, 0.14, 0.28)
	var c_gold     := Color(0.92, 0.76, 0.22)
	var c_kepi_w   := Color(0.95, 0.96, 0.98)
	var c_hivis_y  := Color(0.94, 0.86, 0.14)

	var specs: Array[Dictionary] = [
		{
			"role": "helmsman",
			"pos": Vector3(0.0, 8.40, -6.70),
			"yaw": 0.0,
			"seated": false,
			"init_pose": "idle",
			"prop": "none",
			"appearance": {
				"skin_tone": "medium",
				"shirt": c_csb_blue,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "civilian",
				"hat": "peaked_cap",
				"hat_color": c_kepi_w,
			},
		},
		{
			"role": "lookout",
			"pos": Vector3(5.40, 8.40, -5.50),
			"yaw": 0.0,
			"seated": false,
			"init_pose": "idle",
			"prop": "binoculars",
			"appearance": {
				"skin_tone": "tanned",
				"shirt": c_csb_blue,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "civilian",
				"hat": "field_cap",
				"hat_color": Color(0.12, 0.28, 0.56),
			},
		},
		{
			"role": "cic_officer",
			"pos": Vector3(-2.10, 5.20, -3.35),
			"yaw": 0.0,
			"seated": true,
			"init_pose": "type_radar",
			"prop": "none",
			"appearance": {
				"skin_tone": "fair",
				"shirt": c_csb_blue,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "civilian",
				"hat": "peaked_cap",
				"hat_color": c_kepi_w,
			},
		},
		{
			"role": "medic",
			"pos": Vector3(-2.00, 5.20, 11.20),
			"yaw": PI * 0.5,
			"seated": false,
			"init_pose": "examine_med",
			"prop": "stethoscope",
			"appearance": {
				"skin_tone": "medium",
				"shirt": Color(0.95, 0.96, 0.97),
				"trousers": c_navy_tr,
				"accent": Color(0.84, 0.16, 0.16),
				"short_sleeves": false,
				"uniform_style": "medical_blouse",
				"hat": "none",
			},
		},
		{
			"role": "flight_deck",
			"pos": Vector3(-4.80, 4.60, 21.50),
			"yaw": PI + 0.52,
			"seated": false,
			"init_pose": "idle",
			"prop": "marshalling_wands",
			"appearance": {
				"skin_tone": "tanned",
				"shirt": c_hivis_y,
				"trousers": c_navy_tr,
				"accent": Color(0.96, 0.42, 0.10),
				"short_sleeves": false,
				"uniform_style": "civilian",
				"hat": "field_cap",
				"hat_color": c_hivis_y,
			},
		},
	]

	for sp in specs:
		var role_id: String = str(sp["role"])
		var npc_node := Node3D.new()
		npc_node.name = "CSBCrew_%s" % role_id
		npc_node.position = sp["pos"] as Vector3
		var base_yaw: float = float(sp["yaw"])
		npc_node.rotation.y = base_yaw
		var is_lower := (role_id == "cic_officer" or role_id == "medic")
		if is_lower:
			lower_holder.add_child(npc_node)
		else:
			deck_holder.add_child(npc_node)

		var rig: Dictionary = HumanoidRigHelper.build_character_rig(npc_node, false, "male_adult")
		if not rig.is_empty():
			HumanoidRigHelper.apply_appearance(rig, sp["appearance"] as Dictionary)
			var prop_kind: String = str(sp["prop"])
			if prop_kind == "stethoscope":
				HumanoidRigHelper.set_prop(rig, "stethoscope")
			elif prop_kind == "binoculars":
				_attach_binoculars(rig)
			elif prop_kind == "marshalling_wands":
				_attach_marshalling_wands(rig)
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
			# Strict Metal iOS DC culling across ALL GeometryInstance3D children (body, hat, stethoscope, binoculars, wands!)
			var crew_vis_end: float = 50.0 if (role_id == "cic_officer" or role_id == "medic") else 95.0
			_set_vis_range_recursive(npc_node, crew_vis_end)
		crew_list.append({
			"role": role_id,
			"rig": rig,
			"node": npc_node,
			"base_yaw": base_yaw,
			"seated": bool(sp["seated"]),
		})

	return crew_list


static func _set_vis_range_recursive(node: Node, vis_end: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.visibility_range_end = vis_end
	for c in node.get_children():
		_set_vis_range_recursive(c, vis_end)


static func _attach_binoculars(rig: Dictionary) -> void:
	var holder: Node3D = rig.get("prop_holder") as Node3D
	if holder == null:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_blk := Color(0.12, 0.13, 0.15)
	var c_lens := Color(0.18, 0.42, 0.56)
	_st_cyl(st, Vector3(-0.042, 0.06, -0.04), 0.024, 0.018, 0.13, c_blk, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3( 0.042, 0.06, -0.04), 0.024, 0.018, 0.13, c_blk, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 0.06, -0.04), Vector3(0.08, 0.025, 0.05), c_blk)
	_st_cyl(st, Vector3(-0.042, 0.06, -0.106), 0.020, 0.020, 0.01, c_lens, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3( 0.042, 0.06, -0.106), 0.020, 0.020, 0.01, c_lens, 8, Vector3(PI * 0.5, 0.0, 0.0))
	var m := st.commit()
	m.surface_set_material(0, _get_metal_mat())
	var mi := MeshInstance3D.new()
	mi.name = "LookoutBinoculars"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 180.0
	holder.add_child(mi)


static func _attach_marshalling_wands(rig: Dictionary) -> void:
	var wand_mat := _get_wand_mat()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.019
	wm.bottom_radius = 0.024
	wm.height = 0.34
	wm.radial_segments = 8
	wm.material = wand_mat
	for hkey: String in ["prop_holder", "prop_l_holder"]:
		var holder: Node3D = rig.get(hkey) as Node3D
		if holder == null:
			continue
		var cone := MeshInstance3D.new()
		cone.name = "GlowingMarshallingWand"
		cone.mesh = wm
		cone.position = Vector3(0.0, 0.21, -0.02)
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.visibility_range_end = 220.0
		holder.add_child(cone)


# ==============================================================================
# HULL LOFT PROFILE TABLE (SHARED BY HULL MESH & CONFORMAL LIVERY DECALS!)
# ==============================================================================
# Each station: [z_keel, z_wl, z_sheer, y_keel, y_sheer, w_bilge, w_wl, w_sheer]
static func _get_hull_stations() -> Array[Array]:
	return [
		[-36.40, -37.20, -39.65, -2.55, 6.45, 0.00, 0.00, 0.00],  # 0: Raked bow stem line (crisp forward rake!)
		[-35.20, -35.80, -37.80, -2.95, 6.32, 0.65, 1.05, 1.75],  # 1: Bow flare entry
		[-32.50, -33.00, -34.40, -3.25, 6.14, 1.55, 2.35, 3.35],  # 2: Forward bow flank
		[-28.50, -28.80, -29.60, -3.38, 5.92, 2.75, 3.70, 4.65],  # 3: Anchor / "8002" fwd
		[-23.50, -23.60, -24.00, -3.40, 5.68, 4.10, 4.95, 5.60],  # 4: "8002" mid
		[-18.00, -18.00, -18.00, -3.40, 5.42, 5.20, 5.80, 6.12],  # 5: Orange racing stripe fwd
		[-12.00, -12.00, -12.00, -3.40, 5.05, 5.78, 6.14, 6.24],  # 6: Navy stripe aft
		[ -6.00,  -6.00,  -6.00, -3.40, 4.65, 5.96, 6.24, 6.25],  # 7: Full beam midbody start (flush w/ 4.65 gangway!)
		[  4.00,   4.00,   4.00, -3.40, 4.64, 5.96, 6.25, 6.25],  # 8: Midship (flush w/ boarding deck!)
		[ 14.00,  14.00,  14.00, -3.40, 4.62, 5.95, 6.24, 6.25],  # 9: Aft superstructure / funnels
		[ 22.00,  22.00,  22.00, -3.25, 4.60, 5.88, 6.18, 6.22],  # 10: Helideck fwd
		[ 30.00,  30.00,  30.00, -2.85, 4.60, 5.60, 5.95, 6.08],  # 11: Helideck center
		[ 35.50,  35.50,  35.50, -2.20, 4.60, 5.05, 5.45, 5.75],  # 12: Stern quarter
		[ 38.60,  38.60,  38.60, -1.55, 4.60, 4.15, 4.60, 5.05],  # 13: Rounded transom curve
		[ 40.00,  40.00,  40.00, -1.10, 4.60, 2.95, 3.45, 3.95],  # 14: Transom stern flat center
	]


## Evaluates exact (x, y, z) on one hull station for row_idx in 0..6 (side_sign = +1 Starboard, -1 Port).
static func _station_ring_point(st_arr: Array, row_idx: int, side_sign: float) -> Vector3:
	var z_k: float = float(st_arr[0])
	var z_w: float = float(st_arr[1])
	var z_s: float = float(st_arr[2])
	var y_k: float = float(st_arr[3])
	var y_s: float = float(st_arr[4])
	var wb: float  = float(st_arr[5])
	var ww: float  = float(st_arr[6])
	var ws: float  = float(st_arr[7])

	var y_wl_bot := -0.26
	var y_wl_top :=  0.20

	match row_idx:
		0:
			return Vector3(0.0, y_k, z_k)
		1:
			return Vector3(side_sign * wb * 0.56, y_k + 0.22, lerpf(z_k, z_w, 0.25))
		2:
			return Vector3(side_sign * wb, lerpf(y_k, y_wl_bot, 0.56), lerpf(z_k, z_w, 0.65))
		3:
			return Vector3(side_sign * ww * 0.985, y_wl_bot, lerpf(z_k, z_w, 0.94))
		4:
			return Vector3(side_sign * ww, y_wl_top, z_w)
		5:
			return Vector3(side_sign * lerpf(ww, ws, 0.52), lerpf(y_wl_top, y_s, 0.50), lerpf(z_w, z_s, 0.50))
		_:
			return Vector3(side_sign * ws, y_s, z_s)


## Queries exact outward point + normal on the upper white hull (y in [0.20 .. y_sheer]) at any z_target & y_target.
static func _query_white_hull_surface(z_target: float, y_target: float, side_sign: float) -> Dictionary:
	var stations := _get_hull_stations()
	var n := stations.size()
	# Find bracket where station z_wl <= z_target <= next z_wl (stations increase monotonically in z!)
	var idx := 0
	for i in range(n - 1):
		var z0: float = float(stations[i][1])
		var z1: float = float(stations[i + 1][1])
		if z_target >= z0 and z_target <= z1:
			idx = i
			break
		if z_target > z1:
			idx = i
	var s0 := stations[idx]
	var s1 := stations[mini(idx + 1, n - 1)]
	var z0_w: float = float(s0[1])
	var z1_w: float = float(s1[1])
	var tz := clampf((z_target - z0_w) / maxf(z1_w - z0_w, 0.001), 0.0, 1.0)

	var y_sheer: float = lerpf(float(s0[4]), float(s1[4]), tz)
	var ww: float = lerpf(float(s0[6]), float(s1[6]), tz)
	var ws: float = lerpf(float(s0[7]), float(s1[7]), tz)
	var zw: float = lerpf(float(s0[1]), float(s1[1]), tz)
	var zs: float = lerpf(float(s0[2]), float(s1[2]), tz)

	var y_lo := 0.20
	var ty := clampf((y_target - y_lo) / maxf(y_sheer - y_lo, 0.01), 0.0, 1.0)
	var wx: float = lerpf(ww, ws, ty)
	var pz: float = lerpf(zw, zs, ty)
	var py: float = lerpf(y_lo, y_sheer, ty)

	# Compute outward normal via finite differences along z and y
	var dw_dz: float = (lerpf(float(s1[6]), float(s1[7]), ty) - lerpf(float(s0[6]), float(s0[7]), ty)) / maxf(z1_w - z0_w, 0.01)
	var dw_dy: float = (ws - ww) / maxf(y_sheer - y_lo, 0.01)
	var tangent_z := Vector3(side_sign * dw_dz, 0.0, 1.0).normalized()
	var tangent_y := Vector3(side_sign * dw_dy, 1.0, (zs - zw) / maxf(y_sheer - y_lo, 0.01)).normalized()
	var nrm: Vector3 = tangent_y.cross(tangent_z).normalized()
	if nrm.x * side_sign < 0.0:
		nrm = -nrm

	return {
		"pos": Vector3(side_sign * wx, py, pz),
		"normal": nrm,
	}


# ==============================================================================
# 1. MAIN EXTERIOR HULL, BULBOUS BOW, SUPERSTRUCTURE, MAST, FUNNELS & BOAT BAYS (1 DC)
# ==============================================================================

static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic CSB 8002 Matte Wave-1 PBR Palette
	var c_white      := Color(0.86, 0.87, 0.88)
	var c_white_hi   := Color(0.90, 0.91, 0.91)
	var c_white_sh   := Color(0.77, 0.79, 0.81)
	var c_burgundy   := Color(0.50, 0.14, 0.13)
	var c_burg_dk    := Color(0.39, 0.10, 0.10)
	var c_waterline  := Color(0.09, 0.10, 0.11)
	var c_deck_green := Color(0.28, 0.34, 0.30)
	var c_foredeck   := Color(0.32, 0.37, 0.34)
	var c_dark_recess:= Color(0.11, 0.13, 0.16)
	var c_steel      := Color(0.36, 0.40, 0.44)
	var c_rail_metal := Color(0.72, 0.75, 0.78)
	var c_exhaust    := Color(0.13, 0.14, 0.15)
	var c_orange_boat:= Color(0.92, 0.33, 0.08)
	var c_orange_dk  := Color(0.74, 0.24, 0.06)
	var c_red_pipe   := Color(0.84, 0.14, 0.12)
	var c_mullion    := Color(0.14, 0.16, 0.19)
	var c_net_steel  := Color(0.54, 0.58, 0.62)
	var c_gold_trim  := Color(0.84, 0.70, 0.26)

	var stations := _get_hull_stations()
	var n_st := stations.size()

	# --------------------------------------------------------------------------
	# A. SMOOTH LOFTED HULL SHELL (Burgundy Lower, Black Waterline, Soft White Upper)
	# --------------------------------------------------------------------------
	for side_sign: float in [-1.0, 1.0]:
		var grid: Array[Array] = []
		for si in range(n_st):
			var ring: Array[Vector3] = []
			for ri in range(7):
				ring.append(_station_ring_point(stations[si], ri, side_sign))
			grid.append(ring)

		for si in range(n_st - 1):
			for ri in range(6):
				var p00: Vector3 = grid[si][ri]
				var p10: Vector3 = grid[si + 1][ri]
				var p11: Vector3 = grid[si + 1][ri + 1]
				var p01: Vector3 = grid[si][ri + 1]

				var col: Color
				if ri < 3:
					col = c_burg_dk if ri == 0 else c_burgundy
				elif ri == 3:
					col = c_waterline
				else:
					col = c_white if ri == 5 else c_white_hi

				if side_sign > 0.0:
					# Starboard (+X): viewer right = bow (si), viewer left = stern (si+1)
					_st_quad(st, p10, p11, p01, p00, col)
				else:
					# Port (-X): viewer left = bow (si), viewer right = stern (si+1)
					_st_quad(st, p00, p01, p11, p10, col)

	# Close Transom Stern watertight (z = +40.0, facing +Z)
	var st_last := stations[n_st - 1]
	for ri in range(6):
		var pr0 := _station_ring_point(st_last, ri, 1.0)
		var pr1 := _station_ring_point(st_last, ri + 1, 1.0)
		var pl0 := _station_ring_point(st_last, ri, -1.0)
		var pl1 := _station_ring_point(st_last, ri + 1, -1.0)
		var col: Color = c_burgundy if ri < 3 else (c_waterline if ri == 3 else c_white)
		_st_quad(st, pl0, pl1, pr1, pr0, col)

	# Recessed Stern Transom Mooring Deck Ports (exact match to Photo 2!)
	for px_w: Array in [[-2.75, 1.15], [0.0, 2.75], [2.75, 1.15]]:
		_st_box(st, Vector3(float(px_w[0]), 3.68, 39.92), Vector3(float(px_w[1]), 0.92, 0.22), c_dark_recess)
	# Twin oval stern hawseports below outer openings
	for sx: float in [-3.45, 3.45]:
		_st_cyl(st, Vector3(sx, 2.75, 39.85), 0.28, 0.28, 0.22, c_dark_recess, 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Stern transom rubber rub-strake trim
	_st_box(st, Vector3(0.0, 2.65, 40.02), Vector3(4.6, 0.16, 0.14), c_white_sh)

	# --------------------------------------------------------------------------
	# B. PROMINENT PROTRUDING BURGUNDY BULBOUS BOW (z in [-40.0 .. -33.2], y in [-2.9 .. -0.35])
	# --------------------------------------------------------------------------
	var bulb_rings: Array[Array] = [
		[-40.00, -1.42, 0.00, 0.00],  # Smooth rounded nose tip at -40.0m!
		[-39.65, -1.42, 0.56, 0.62],
		[-38.80, -1.46, 0.88, 0.96],
		[-37.40, -1.55, 1.00, 1.06],
		[-35.60, -1.68, 1.04, 1.08],
		[-33.50, -1.85, 1.18, 1.12],  # Merges cleanly inside forefoot!
	]
	const B_SEGS := 14
	for bi in range(bulb_rings.size() - 1):
		var b0 := bulb_rings[bi]
		var b1 := bulb_rings[bi + 1]
		var z0 := float(b0[0]); var yc0 := float(b0[1]); var rx0 := float(b0[2]); var ry0 := float(b0[3])
		var z1 := float(b1[0]); var yc1 := float(b1[1]); var rx1 := float(b1[2]); var ry1 := float(b1[3])
		for s in range(B_SEGS):
			var a0 := (float(s) / float(B_SEGS)) * TAU
			var a1 := (float(s + 1) / float(B_SEGS)) * TAU
			var p00 := Vector3(cos(a0) * rx0, yc0 + sin(a0) * ry0, z0)
			var p01 := Vector3(cos(a1) * rx0, yc0 + sin(a1) * ry0, z0)
			var p10 := Vector3(cos(a0) * rx1, yc1 + sin(a0) * ry1, z1)
			var p11 := Vector3(cos(a1) * rx1, yc1 + sin(a1) * ry1, z1)
			var bcol := c_burg_dk if sin((a0 + a1) * 0.5) < -0.3 else c_burgundy
			_st_quad(st, p10, p00, p01, p11, bcol)

	# --------------------------------------------------------------------------
	# C. MAIN DECKS: RAISED FOREDECK + MIDSHIP DECK + FLAT AFT HELIDECK (Y = 4.60)
	# --------------------------------------------------------------------------
	for si in range(n_st - 1):
		var s0 := stations[si]
		var s1 := stations[si + 1]
		var z0: float = float(s0[2])
		var z1: float = float(s1[2])
		var y0: float = float(s0[4])
		var y1: float = float(s1[4])
		var w0: float = float(s0[7])
		var w1: float = float(s1[7])
		var dcol: Color = c_foredeck if z1 <= -10.0 else c_deck_green
		# Deck top surface facing +Y
		_st_quad(
			st,
			Vector3(-w1, y1, z1),
			Vector3(-w0, y0, z0),
			Vector3( w0, y0, z0),
			Vector3( w1, y1, z1),
			dcol
		)

	# Foredeck White Bow Bulwarks (following sheer line from bow z=-39.65 back to z=-12.0!)
	for side_sign: float in [-1.0, 1.0]:
		for si in range(0, 6):
			var s0 := stations[si]
			var s1 := stations[si + 1]
			var z0: float = float(s0[2]); var y0: float = float(s0[4]); var w0: float = float(s0[7])
			var z1: float = float(s1[2]); var y1: float = float(s1[4]); var w1: float = float(s1[7])
			var bh0: float = 1.15 if si <= 2 else 0.95
			var bh1: float = 1.15 if si <= 1 else 0.95
			var p00 := Vector3(side_sign * w0, y0, z0)
			var p01 := Vector3(side_sign * w0, y0 + bh0, z0)
			var p10 := Vector3(side_sign * w1, y1, z1)
			var p11 := Vector3(side_sign * w1, y1 + bh1, z1)
			var in_off := Vector3(-side_sign * 0.16, 0.0, 0.0)
			if side_sign > 0.0:
				_st_quad(st, p10, p11, p01, p00, c_white)
				_st_quad(st, p00 + in_off, p01 + in_off, p11 + in_off, p10 + in_off, c_white_sh)
				_st_quad(st, p01, p11, p11 + in_off, p01 + in_off, c_white_hi)
			else:
				_st_quad(st, p00, p01, p11, p10, c_white)
				_st_quad(st, p10 + in_off, p11 + in_off, p01 + in_off, p00 + in_off, c_white_sh)
				_st_quad(st, p11, p01, p01 + in_off, p11 + in_off, c_white_hi)

	# White Bow Jackstaff Pole (iconic vertical white mast at very bow tip in Photo 1!)
	_st_cyl(st, Vector3(0.0, 8.70, -38.80), 0.12, 0.07, 4.70, c_white_hi, 8)
	_st_box(st, Vector3(0.0, 10.65, -38.80), Vector3(0.90, 0.08, 0.08), c_white_hi)

	# Bow Anchor Windlass, Chains, Bollards & Stowed Bow Anchors in Dark Recessed Pockets
	_st_box(st, Vector3(0.0, 6.22, -31.80), Vector3(2.85, 0.62, 1.35), c_steel)
	for sx: float in [-0.95, 0.95]:
		_st_cyl(st, Vector3(sx, 6.66, -31.80), 0.36, 0.32, 0.56, c_steel, 10)
		_st_box(st, Vector3(sx * 0.85, 6.18, -33.70), Vector3(0.24, 0.14, 3.20), c_dark_recess) # Heavy anchor chains
		_st_cyl(st, Vector3(sx * 2.15, 6.32, -29.00), 0.18, 0.18, 0.55, c_white_sh, 8)
	for side_sign: float in [-1.0, 1.0]:
		var anc_s := _query_white_hull_surface(-33.4, 4.25, side_sign)
		var anc_p: Vector3 = (anc_s["pos"] as Vector3) + (anc_s["normal"] as Vector3) * 0.05
		_st_box(st, anc_p, Vector3(0.26, 0.96, 1.15), c_dark_recess, Vector3(0.0, side_sign * 0.30, 0.0))
		_st_box(st, anc_p + Vector3(side_sign * 0.08, -0.22, 0.0), Vector3(0.22, 0.52, 0.62), c_steel, Vector3(0.0, side_sign * 0.30, 0.0))

	# Raised Foredeck Gun Deckhouse / Breakwater Tier (z in [-20.5 .. -9.2], y = 5.3 .. 6.50)
	_st_box(st, Vector3(0.0, 5.88, -14.80), Vector3(9.40, 1.24, 9.60), c_white)
	# Sloped aerodynamic forward glacis nose (z = -22.2 -> -19.6)
	_st_quad(st, Vector3(-4.2, 5.60, -22.2), Vector3(-4.7, 6.50, -19.6), Vector3(4.7, 6.50, -19.6), Vector3(4.2, 5.60, -22.2), c_white_hi)
	_st_quad(st, Vector3(-4.2, 5.60, -22.2), Vector3(-4.7, 5.30, -19.6), Vector3(-4.7, 6.50, -19.6), Vector3(-4.2, 5.60, -22.2), c_white)
	_st_quad(st, Vector3( 4.2, 5.60, -22.2), Vector3( 4.7, 6.50, -19.6), Vector3( 4.7, 5.30, -19.6), Vector3( 4.2, 5.60, -22.2), c_white)
	# Twin Cylindrical White 23mm Gun Barbettes (at x = +-3.20, z = -15.50, top Y = 6.50)
	for sx: float in [-3.20, 3.20]:
		_st_cyl(st, Vector3(sx, 6.26, -15.50), 1.02, 0.96, 0.48, c_white_hi, 14)
		_st_cyl(st, Vector3(sx, 6.49, -15.50), 0.78, 0.78, 0.08, c_steel, 12)
	# Forward deck safety railing around gun deck
	_st_box(st, Vector3(0.0, 7.28, -19.55), Vector3(9.2, 0.05, 0.05), c_rail_metal)
	for rx: float in [-4.5, -2.2, 0.0, 2.2, 4.5]:
		_st_box(st, Vector3(rx, 6.90, -19.55), Vector3(0.05, 0.80, 0.05), c_rail_metal)

	# --------------------------------------------------------------------------
	# D. MAIN SUPERSTRUCTURE SHELL (HOLLOW AROUND COMP 2 & 3 + OPEN BOAT BAYS!)
	#    Leaves clean openings at:
	#    - Side Boarding Galleries (z in [-2.2 .. +4.1], x = +-4.4..+-6.1, Y = 4.65)
	#    - Open Boat Bays (z in [+4.3 .. +12.2], x = +-4.4..+-6.1, Y = 4.65..7.9)
	#    - Aft Watertight Doorway onto Helideck (z = +16.0, x in [-1.35..+1.35])
	# --------------------------------------------------------------------------
	# Forward Superstructure Bulkhead (below Bridge, z = -9.6 .. -5.2, top strictly Y = 8.22 cleanly below Bridge floor 8.40!)
	_st_box(st, Vector3(0.0, 6.46, -7.40), Vector3(11.60, 3.52, 4.40), c_white)
	# Sloped front cheek connecting gun deck (z=-11.6, y=6.5) smoothly up to bridge apron (z=-9.5, y=8.4)
	_st_quad(st, Vector3(-4.6, 6.50, -11.5), Vector3(-4.5, 8.40, -9.5), Vector3(4.5, 8.40, -9.5), Vector3(4.6, 6.50, -11.5), c_white_hi)

	# Side Superstructure Upper Fascia Band (carries "CẢNH SÁT BIỂN VIỆT NAM" from z=-5.4 to z=+11.6, Y = 6.95..8.45!)
	for side_sign: float in [-1.0, 1.0]:
		var wx := side_sign * 5.96
		# Upper continuous white fascia wall above recessed side gallery & boat bay (matches Photo 1 & 2!)
		_st_box(st, Vector3(wx, 7.68, 3.10), Vector3(0.26, 1.56, 17.20), c_white)
		# Forward closed flank between bridge base & boarding opening (z in [-5.4 .. -2.1])
		_st_box(st, Vector3(wx, 5.80, -3.75), Vector3(0.26, 2.24, 3.35), c_white)
		# Structural pillar separating boarding gallery & orange lifeboat bay (z in [+3.4 .. +4.6])
		_st_box(st, Vector3(wx, 5.80, 4.00), Vector3(0.32, 2.24, 1.25), c_white)
		# Aft solid flank wall beneath the split funnel base (z in [+11.5 .. +16.5], Y = 4.6..8.45!)
		_st_box(st, Vector3(side_sign * 5.45, 6.52, 14.00), Vector3(1.28, 3.88, 5.05), c_white)
		# Low safety bulwark along boarding gallery (leaving clean 2.2m gangway gate at z in [-1.6 .. +0.6]!)
		_st_box(st, Vector3(wx, 5.10, -1.90), Vector3(0.20, 0.90, 0.55), c_white)
		_st_box(st, Vector3(wx, 5.10,  2.00), Vector3(0.20, 0.90, 2.75), c_white)
		# Boarding gallery deck floor slab (Y = 4.65m, flush with gangway!)
		_st_box(st, Vector3(side_sign * 5.15, 4.55, 0.90), Vector3(1.75, 0.20, 6.40), c_deck_green)
		# Gallery ceiling soffit
		_st_box(st, Vector3(side_sign * 5.15, 8.32, 3.10), Vector3(1.75, 0.24, 17.20), c_white_sh)
		# Boat bay recessed shelf & side deck floor (z in [+4.4..+12.2])
		_st_box(st, Vector3(side_sign * 5.15, 4.65, 8.30), Vector3(1.75, 0.22, 7.60), c_deck_green)

	# Upper Weather Deck Slab over Comp 2 & Comp 3 (Y = 8.20..8.42, z in [+1.8 .. +16.5], x in [-5.85..+5.85])
	# NOTE: Leaves Bridge stairwell area (z in [-2.4..+1.6], x in [+1.75..+3.75]) completely OPEN!
	_st_box(st, Vector3(0.0, 8.30, 9.15), Vector3(11.70, 0.24, 14.70), c_foredeck)
	# Bridge roof & upper aft superstructure house enclosing stairwell cleanly (z in [-2.0 .. +1.85], Y = 8.35..11.20)
	_st_box(st, Vector3( 4.10, 9.78, -0.08), Vector3(0.26, 2.88, 3.85), c_white) # Stbd outer stair-house wall
	_st_box(st, Vector3( 1.68, 9.78, -0.08), Vector3(0.22, 2.88, 3.85), c_white) # Inner stair-house wall
	_st_box(st, Vector3( 2.89, 9.78,  1.80), Vector3(2.60, 2.88, 0.24), c_white) # Aft stair-house wall
	_st_box(st, Vector3( 2.89, 11.22, -0.08), Vector3(2.65, 0.24, 3.90), c_white_hi) # Stair-house roof
	# Port aft bridge mast-house equipment bay (balances silhouette neatly with stair house!)
	_st_box(st, Vector3(-2.75, 9.78, 0.10), Vector3(2.85, 2.88, 3.60), c_white)
	# Open central roof catwalk & bridge-aft skylight deck (Y = 8.40) between Port & Stbd aft houses
	_st_box(st, Vector3(0.0, 8.30, -0.10), Vector3(3.10, 0.24, 3.80), c_foredeck)

	# --------------------------------------------------------------------------
	# E. PANORAMIC 270-DEGREE BRIDGE SHELL, MULLIONS & BRIDGE WINGS (floor Y = 8.40, roof Y = 11.20)
	# --------------------------------------------------------------------------
	# Bridge floor slab (top = 8.37 cleanly below interior finish 8.40; leaves stairwell opening at x in [+1.8..+3.7], z > -2.4!)
	_st_box(st, Vector3( 0.00, 8.25, -5.85), Vector3(8.90, 0.24, 6.95), c_white_sh)
	_st_box(st, Vector3(-1.35, 8.25, -2.15), Vector3(6.20, 0.24, 0.60), c_white_sh)

	# Lower Bridge Front & Side Waist Walls (Y = 8.40 .. 9.52m — cleanly below glass sill!)
	_st_box(st, Vector3(0.0, 8.96, -9.28), Vector3(7.60, 1.12, 0.28), c_white) # Front waist
	# Angled forward bridge corner cheeks
	_st_box(st, Vector3(-4.08, 8.96, -8.72), Vector3(1.35, 1.12, 0.28), c_white, Vector3(0.0,  0.66, 0.0))
	_st_box(st, Vector3( 4.08, 8.96, -8.72), Vector3(1.35, 1.12, 0.28), c_white, Vector3(0.0, -0.66, 0.0))
	# Side waist walls (leaving OPEN doorways at z in [-6.4 .. -4.4] out to Port & Stbd Bridge Wings!)
	for side_sign: float in [-1.0, 1.0]:
		var sx := side_sign * 4.42
		_st_box(st, Vector3(sx, 8.96, -7.45), Vector3(0.24, 1.12, 2.05), c_white)
		_st_box(st, Vector3(sx, 8.96, -3.20), Vector3(0.24, 1.12, 2.40), c_white)
		# Doorway header lintel above open wing door (Y = 10.75..11.20)
		_st_box(st, Vector3(sx, 10.96, -5.40), Vector3(0.28, 0.44, 2.15), c_white)
		# Crisp dark doorway frames
		_st_box(st, Vector3(sx, 9.65, -6.42), Vector3(0.28, 2.45, 0.10), c_mullion)
		_st_box(st, Vector3(sx, 9.65, -4.38), Vector3(0.28, 2.45, 0.10), c_mullion)

	# Aft Bridge Wall (x in [-4.4..+1.7], waist below aft observation windows + top header!)
	_st_box(st, Vector3(-1.35, 8.96, -1.96), Vector3(6.15, 1.12, 0.24), c_white)
	_st_box(st, Vector3(-1.35, 10.98, -1.96), Vector3(6.15, 0.44, 0.26), c_white)
	_st_box(st, Vector3(-4.05, 10.18, -1.96), Vector3(0.80, 1.38, 0.24), c_white)
	_st_box(st, Vector3( 1.45, 10.18, -1.96), Vector3(0.55, 1.38, 0.24), c_white)
	# Bridge Window Mullions (wide 4.10m unobstructed central panoramic windshield — crystal-clear from bridge_cam (1.05, 10.30, -5.55)!)
	for mx: float in [-3.65, -2.05, 2.05, 3.65]:
		_st_box(st, Vector3(mx, 10.18, -9.32), Vector3(0.09, 1.38, 0.10), c_mullion, Vector3(-0.12, 0.0, 0.0))
	for side_sign: float in [-1.0, 1.0]:
		for mz: float in [-8.25, -7.35, -3.20, -2.05]:
			_st_box(st, Vector3(side_sign * 4.44, 10.18, mz), Vector3(0.12, 1.38, 0.11), c_mullion)
	for amx: float in [-2.40, -0.80, 0.65]:
		_st_box(st, Vector3(amx, 10.18, -1.96), Vector3(0.10, 1.36, 0.12), c_mullion)

	# Bridge Roof Deck & Signature Forward-Overhanging Spray Eyebrow (Y = 11.15 .. 11.42)
	_st_box(st, Vector3(0.0, 11.24, -5.65), Vector3(9.40, 0.30, 7.65), c_white_hi)
	_st_box(st, Vector3(0.0, 11.08, -9.58), Vector3(8.50, 0.22, 0.72), c_white_hi, Vector3(0.14, 0.0, 0.0)) # Sun brow
	# Bridge Roof Perimeter Safety Railings (around mast & water cannons)
	_st_box(st, Vector3(0.0, 12.22, -8.90), Vector3(8.4, 0.05, 0.05), c_white_hi)
	_st_box(st, Vector3(0.0, 11.82, -8.90), Vector3(8.4, 0.04, 0.04), c_white_hi)
	for side_sign: float in [-1.0, 1.0]:
		_st_box(st, Vector3(side_sign * 4.25, 12.22, -5.50), Vector3(0.05, 0.05, 6.80), c_white_hi)
		_st_box(st, Vector3(side_sign * 4.25, 11.82, -5.50), Vector3(0.04, 0.04, 6.80), c_white_hi)
		# Red Fire Water Cannon Supply Riser Pedestals at x = +-2.80, z = -7.60
		_st_cyl(st, Vector3(side_sign * 2.80, 11.46, -7.60), 0.24, 0.20, 0.36, c_red_pipe, 10)
		_st_cyl(st, Vector3(side_sign * 2.80, 11.34, -7.60), 0.36, 0.36, 0.10, c_white_sh, 10)

	# Port & Starboard Bridge Wings (x in [+-4.4 .. +-6.5], z in [-7.4 .. -3.5], floor Y = 8.40)
	for side_sign: float in [-1.0, 1.0]:
		var wx_c := side_sign * 5.45
		var wx_out := side_sign * 6.42
		# Wing floor deck
		_st_box(st, Vector3(wx_c, 8.28, -5.45), Vector3(2.15, 0.24, 3.95), c_foredeck)
		# Sleek angled underside wing support bracket (exact DN-2000 wing silhouette!)
		_st_box(st, Vector3(side_sign * 5.35, 7.62, -5.45), Vector3(1.65, 0.36, 3.30), c_white_sh, Vector3(0.0, 0.0, side_sign * 0.42))
		# Wrap-around white wind-dodger bulwark (front, outer, aft)
		_st_box(st, Vector3(wx_c, 8.95, -7.38), Vector3(2.10, 1.10, 0.16), c_white)
		_st_box(st, Vector3(wx_out, 8.95, -5.45), Vector3(0.16, 1.10, 3.95), c_white)
		_st_box(st, Vector3(wx_c, 8.95, -3.52), Vector3(2.10, 1.10, 0.16), c_white)
		# Wing cap rail & outdoor helm repeater stand
		_st_box(st, Vector3(wx_out, 9.54, -5.45), Vector3(0.22, 0.08, 4.02), c_white_hi)
		_st_box(st, Vector3(side_sign * 5.85, 8.92, -6.55), Vector3(0.45, 0.96, 0.42), c_white_sh)
		# Navigation light wingbox housing
		_st_box(st, Vector3(side_sign * 6.56, 9.52, -7.15), Vector3(0.24, 0.28, 0.44), c_mullion)

	# --------------------------------------------------------------------------
	# F. TALL MULTI-TIER WHITE LATTICE RADAR MAST (DN-2000 Signature, z = -5.20, Y = 11.3..24.4)
	# --------------------------------------------------------------------------
	# 4 tapered corner legs rising from bridge roof (Y=11.35) up to masthead (Y=23.8)
	var mast_tiers: Array[Array] = [
		[11.35, 1.35, 1.15],
		[14.80, 1.00, 0.85],
		[18.20, 0.68, 0.58],
		[21.40, 0.38, 0.34],
		[23.80, 0.14, 0.14],
	]
	var mast_z := -5.20
	for ti in range(mast_tiers.size() - 1):
		var y0: float = float(mast_tiers[ti][0]); var x0: float = float(mast_tiers[ti][1]); var z0: float = float(mast_tiers[ti][2])
		var y1: float = float(mast_tiers[ti + 1][0]); var x1: float = float(mast_tiers[ti + 1][1]); var z1: float = float(mast_tiers[ti + 1][2])
		var ym := (y0 + y1) * 0.5
		var seg_h := y1 - y0
		# Central tapered spine core (visible solid white mast spine in Photo 1 & 2!)
		_st_cyl(st, Vector3(0.0, ym, mast_z), x0 * 0.42, x1 * 0.42, seg_h, c_white_hi, 8)
		# 4 outer corner lattice posts
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var pa := Vector3(cx * x0, y0, mast_z + cz * z0)
				var pb := Vector3(cx * x1, y1, mast_z + cz * z1)
				_st_strut(st, pa, pb, 0.08, c_white)
		# Horizontal & diagonal lattice cross-braces on front/aft/sides
		_st_box(st, Vector3(0.0, y1, mast_z), Vector3(x1 * 2.25, 0.14, z1 * 2.25), c_white_hi)
		_st_strut(st, Vector3(-x0, y0, mast_z - z0), Vector3( x1, y1, mast_z - z1), 0.045, c_white_sh)
		_st_strut(st, Vector3( x0, y0, mast_z - z0), Vector3(-x1, y1, mast_z - z1), 0.045, c_white_sh)
		_st_strut(st, Vector3(-x0, y0, mast_z + z0), Vector3( x1, y1, mast_z + z1), 0.045, c_white_sh)
		_st_strut(st, Vector3( x0, y0, mast_z + z0), Vector3(-x1, y1, mast_z + z1), 0.045, c_white_sh)

	# Forward Lower Radar Platform Bracket (at Y=15.35, z=-6.05 -> supports radars[0]!)
	_st_box(st, Vector3(0.0, 15.25, -5.85), Vector3(1.55, 0.18, 1.35), c_white_hi)
	_st_cyl(st, Vector3(0.0, 15.46, -6.05), 0.22, 0.20, 0.28, c_white_sh, 8)
	# Upper Radar Pedestal (at Y=18.95, z=-5.20 -> supports radars[1]!)
	_st_box(st, Vector3(0.0, 18.85, mast_z), Vector3(1.65, 0.20, 1.30), c_white_hi)
	_st_cyl(st, Vector3(0.0, 19.06, mast_z), 0.24, 0.22, 0.28, c_white_sh, 8)
	# Iconic Wide Multi-Tier Yardarms / Cross-Trees (matching Photo 1 & 2!)
	_st_box(st, Vector3(0.0, 17.35, mast_z), Vector3(5.60, 0.11, 0.14), c_white_hi)
	_st_box(st, Vector3(0.0, 20.65, mast_z), Vector3(4.20, 0.09, 0.12), c_white_hi)
	_st_box(st, Vector3(0.0, 22.85, mast_z), Vector3(2.40, 0.07, 0.09), c_white_hi)
	# Mast top lightning rod & aft angled flag gaff (anchored cleanly to Vietnam flag hoist at z = -4.70, ZERO cloth clip!)
	_st_cyl(st, Vector3(0.0, 24.30, mast_z), 0.06, 0.025, 1.30, c_white_hi, 6)
	_st_strut(st, Vector3(0.0, 20.60, mast_z + 0.25), Vector3(0.0, 22.62, -4.70), 0.042, c_white_hi)
	# Twin White Satcom VSAT Radomes & Navigation Sensor Domes on Bridge Roof (matching Photo 2!)
	for sx: float in [-1.55, 1.55]:
		_st_cyl(st, Vector3(sx, 11.65, -3.55), 0.26, 0.22, 0.65, c_white_sh, 8)
		_st_sphere(st, Vector3(sx, 12.35, -3.55), 0.64, c_white_hi, 12, 8)
	# Tall slender HF communication whip antennas flanking bridge roof
	for sx: float in [-3.85, 3.85]:
		_st_cyl(st, Vector3(sx, 14.90, -3.90), 0.045, 0.018, 7.00, c_white_hi, 6)

	# --------------------------------------------------------------------------
	# G. TWIN SPLIT SIDE FUNNELS (x = +-4.55, z in [+11.5..+16.5], Y = 8.35..13.85)
	#    Framing open archway overlooking Aft Helideck (iconic DN-2000 silhouette!)
	# --------------------------------------------------------------------------
	for side_sign: float in [-1.0, 1.0]:
		var fx0 := side_sign * 3.55
		var fx1 := side_sign * 5.55
		var fx0_t := side_sign * 3.80
		var fx1_t := side_sign * 5.30
		var y_fb := 8.35
		var y_ft := 13.85
		var zf0 := 11.50; var zf1 := 16.50
		var zf0_t := 12.15; var zf1_t := 15.85

		var b_in_f  := Vector3(fx0,   y_fb, zf0)
		var b_in_a  := Vector3(fx0,   y_fb, zf1)
		var b_out_f := Vector3(fx1,   y_fb, zf0)
		var b_out_a := Vector3(fx1,   y_fb, zf1)
		var t_in_f  := Vector3(fx0_t, y_ft, zf0_t)
		var t_in_a  := Vector3(fx0_t, y_ft, zf1_t)
		var t_out_f := Vector3(fx1_t, y_ft, zf0_t)
		var t_out_a := Vector3(fx1_t, y_ft, zf1_t)

		if side_sign > 0.0:
			# Outboard (+X), Inboard (-X), Forward (-Z), Aft (+Z), Top (+Y)
			_st_quad(st, b_out_a, t_out_a, t_out_f, b_out_f, c_white)
			_st_quad(st, b_in_f,  t_in_f,  t_in_a,  b_in_a,  c_white_sh)
			_st_quad(st, b_out_f, t_out_f, t_in_f,  b_in_f,  c_white_hi)
			_st_quad(st, b_in_a,  t_in_a,  t_out_a, b_out_a, c_white)
			_st_quad(st, t_in_a,  t_in_f,  t_out_f, t_out_a, c_dark_recess)
		else:
			_st_quad(st, b_out_f, t_out_f, t_out_a, b_out_a, c_white)
			_st_quad(st, b_in_a,  t_in_a,  t_in_f,  b_in_f,  c_white_sh)
			_st_quad(st, b_in_f,  t_in_f,  t_out_f, b_out_f, c_white_hi)
			_st_quad(st, b_out_a, t_out_a, t_in_a,  b_in_a,  c_white)
			_st_quad(st, t_out_a, t_out_f, t_in_f,  t_in_a,  c_dark_recess)

		# Dark Louvered Engine Intake Grille on Aft Face of Funnel (prominent in Photo 2!)
		_st_box(st, Vector3(side_sign * 4.55, 11.70, 16.06), Vector3(1.12, 2.25, 0.18), c_dark_recess, Vector3(-0.11, 0.0, 0.0))
		# Twin Black Angled Exhaust Stack Pipes protruding cleanly from funnel top!
		_st_cyl(st, Vector3(side_sign * 4.35, 14.32, 13.75), 0.28, 0.25, 1.05, c_exhaust, 10, Vector3(0.22, 0.0, 0.0))
		_st_cyl(st, Vector3(side_sign * 4.78, 14.24, 14.55), 0.24, 0.21, 0.92, c_exhaust, 10, Vector3(0.22, 0.0, 0.0))

	# Open Archway Catwalk Beam spanning between the Twin Funnels overlooking Aft Helideck (Photo 2!)
	_st_box(st, Vector3(0.0, 10.25, 14.20), Vector3(7.40, 0.34, 2.40), c_white_hi)
	_st_box(st, Vector3(0.0, 11.20, 15.32), Vector3(7.20, 0.05, 0.05), c_rail_metal)
	_st_box(st, Vector3(0.0, 10.78, 15.32), Vector3(7.20, 0.04, 0.04), c_rail_metal)
	for rx: float in [-3.2, -1.6, 0.0, 1.6, 3.2]:
		_st_box(st, Vector3(rx, 10.76, 15.32), Vector3(0.05, 0.92, 0.05), c_rail_metal)
	# Under-arch white diagonal cross-braces & aft flight-control observation balcony rail (Photo 2!)
	_st_strut(st, Vector3(-3.50, 8.45, 15.80), Vector3(-2.10, 10.15, 15.20), 0.14, c_white)
	_st_strut(st, Vector3( 3.50, 8.45, 15.80), Vector3( 2.10, 10.15, 15.20), 0.14, c_white)
	# Aft superstructure bulkhead wall closing Comp 3 (z = +16.10, leaving 2.70m central watertight doorway OPEN!)
	_st_box(st, Vector3(-2.90, 6.50, 16.15), Vector3(3.10, 3.70, 0.28), c_white)
	_st_box(st, Vector3( 2.90, 6.50, 16.15), Vector3(3.10, 3.70, 0.28), c_white)
	_st_box(st, Vector3( 0.00, 7.90, 16.15), Vector3(2.80, 0.95, 0.30), c_white)
	# Yellow-black marine doorway coaming & aft ramp canopy hood
	_st_box(st, Vector3( 0.00, 7.50, 16.32), Vector3(2.85, 0.14, 0.24), c_gold_trim)

	# --------------------------------------------------------------------------
	# H. OPEN MIDSHIP BOAT BAYS: BRIGHT ORANGE ENCLOSED LIFEBOATS + ORANGE RHIBs
	# --------------------------------------------------------------------------
	for side_sign: float in [-1.0, 1.0]:
		var bx := side_sign * 5.22
		# 1. Enclosed SOLAS Bright Orange Lifeboat suspended cleanly in Midship Boat Bay (z in [+5.4..+11.0], Y=5.7..6.9)
		_st_box(st, Vector3(bx, 6.10, 8.20), Vector3(1.52, 0.78, 4.40), c_orange_boat)
		_st_box(st, Vector3(bx, 6.62, 8.20), Vector3(1.26, 0.44, 3.60), c_orange_boat)
		# Tapered orange bow & stern caps on lifeboat
		_st_cyl(st, Vector3(bx, 6.26, 5.75), 0.64, 0.20, 0.85, c_orange_dk, 8, Vector3(-PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(bx, 6.26, 10.65), 0.64, 0.20, 0.85, c_orange_dk, 8, Vector3( PI * 0.5, 0.0, 0.0))
		# Dark helm window stripe on lifeboat canopy
		_st_box(st, Vector3(bx + side_sign * 0.62, 6.62, 6.95), Vector3(0.08, 0.22, 0.72), c_dark_recess)
		# Twin White Gravity Davit Arms cradling lifeboat
		for dz: float in [5.55, 10.85]:
			_st_box(st, Vector3(side_sign * 4.55, 6.20, dz), Vector3(0.28, 2.80, 0.26), c_white_hi)
			_st_box(st, Vector3(side_sign * 5.15, 7.35, dz), Vector3(1.35, 0.22, 0.22), c_white_hi, Vector3(0.0, 0.0, -side_sign * 0.18))

		# 2. Aft Orange RHIB Fast Rescue Boat + Slewing White Crane Davit (z in [+16.6..+20.2], outer flank!)
		var rx := side_sign * 5.25
		_st_box(st, Vector3(rx, 5.20, 17.85), Vector3(1.32, 0.52, 3.40), c_white_hi) # White fiberglass hull
		_st_cyl(st, Vector3(rx - side_sign * 0.58, 5.42, 17.85), 0.22, 0.22, 3.30, c_orange_boat, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(rx + side_sign * 0.58, 5.42, 17.85), 0.22, 0.22, 3.30, c_orange_boat, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box(st, Vector3(rx, 5.42, 16.15), Vector3(1.18, 0.36, 0.44), c_orange_dk) # Bow collar
		_st_box(st, Vector3(rx, 5.65, 18.20), Vector3(0.55, 0.58, 0.62), c_dark_recess) # Console
		# White RHIB launching davit arm rising from aft superstructure corner (visible in Photo 1 & 2!)
		_st_cyl(st, Vector3(side_sign * 4.65, 6.45, 19.65), 0.16, 0.14, 3.55, c_white_hi, 8)
		_st_strut(st, Vector3(side_sign * 4.65, 8.10, 19.65), Vector3(side_sign * 5.45, 7.65, 17.60), 0.11, c_white_hi)

	# --------------------------------------------------------------------------
	# I. AFT HELIDECK ANGLED METALLIC PERIMETER SAFETY NETTING (EXACT MATCH TO PHOTO 2!)
	# --------------------------------------------------------------------------
	var net_y := HELIDECK_Y + 0.06
	# Port & Starboard perimeter netting (z in [+21.0 .. +38.5])
	for side_sign: float in [-1.0, 1.0]:
		var prev_out := Vector3.ZERO
		var prev_mid := Vector3.ZERO
		var z_pts: Array[float] = [21.0, 24.5, 28.0, 31.5, 34.8, 37.6, 39.2]
		for zi in range(z_pts.size()):
			var pz := z_pts[zi]
			var s_q := _query_white_hull_surface(pz, HELIDECK_Y, side_sign)
			var base_p := Vector3((s_q["pos"] as Vector3).x, net_y, pz)
			# Angled outward + upward metallic outrigger frame rib!
			var tip_p := base_p + Vector3(side_sign * 1.15, 0.34, 0.0)
			var mid_p := base_p.lerp(tip_p, 0.52)
			_st_strut(st, base_p, tip_p, 0.048, c_rail_metal)
			# Upright folding stanchion & railing wire along helideck edge (Photo 2 shows vertical rail + angled net!)
			_st_box(st, base_p + Vector3(0.0, 0.50, 0.0), Vector3(0.045, 1.00, 0.045), c_rail_metal)
			if zi > 0:
				var p_prev_base := prev_out - Vector3(side_sign * 1.15, 0.34, 0.0)
				_st_strut(st, prev_out, tip_p, 0.045, c_rail_metal)
				_st_strut(st, prev_mid, mid_p, 0.028, c_net_steel)
				_st_strut(st, p_prev_base + Vector3(0.0, 0.96, 0.0), base_p + Vector3(0.0, 0.96, 0.0), 0.036, c_rail_metal)
				_st_strut(st, p_prev_base + Vector3(0.0, 0.52, 0.0), base_p + Vector3(0.0, 0.52, 0.0), 0.026, c_net_steel)
				# Diagonal cross netting bars
				_st_strut(st, p_prev_base, tip_p, 0.022, c_net_steel)
				_st_strut(st, prev_out, base_p, 0.022, c_net_steel)
			prev_out = tip_p
			prev_mid = mid_p

	# Stern Transom Perimeter Safety Netting (z = +39.85, x in [-3.95 .. +3.95])
	var x_pts: Array[float] = [-3.95, -2.65, -1.32, 0.0, 1.32, 2.65, 3.95]
	var prev_st_out := Vector3.ZERO
	var prev_st_mid := Vector3.ZERO
	for xi in range(x_pts.size()):
		var px := x_pts[xi]
		var base_p := Vector3(px, net_y, 39.85)
		var tip_p := base_p + Vector3(0.0, 0.34, 1.12)
		var mid_p := base_p.lerp(tip_p, 0.52)
		_st_strut(st, base_p, tip_p, 0.048, c_rail_metal)
		_st_box(st, base_p + Vector3(0.0, 0.50, 0.0), Vector3(0.045, 1.00, 0.045), c_rail_metal)
		if xi > 0:
			var prev_base := prev_st_out - Vector3(0.0, 0.34, 1.12)
			_st_strut(st, prev_st_out, tip_p, 0.045, c_rail_metal)
			_st_strut(st, prev_st_mid, mid_p, 0.028, c_net_steel)
			_st_strut(st, prev_base + Vector3(0.0, 0.96, 0.0), base_p + Vector3(0.0, 0.96, 0.0), 0.036, c_rail_metal)
			_st_strut(st, prev_base + Vector3(0.0, 0.52, 0.0), base_p + Vector3(0.0, 0.52, 0.0), 0.026, c_net_steel)
			_st_strut(st, prev_base, tip_p, 0.022, c_net_steel)
			_st_strut(st, prev_st_out, base_p, 0.022, c_net_steel)
		prev_st_out = tip_p
		prev_st_mid = mid_p

	# Underwater Twin Propeller Shaft Skegs & V-Struts + Hull Bilge Keels
	for side_sign: float in [-1.0, 1.0]:
		var sx := side_sign * 2.55
		_st_cyl(st, Vector3(sx, -2.22, 31.60), 0.24, 0.20, 6.20, c_burg_dk, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_strut(st, Vector3(sx, -2.22, 33.40), Vector3(sx - side_sign * 0.65, -1.60, 33.40), 0.14, c_burg_dk)
		_st_strut(st, Vector3(sx, -2.22, 33.40), Vector3(sx + side_sign * 0.55, -1.55, 33.40), 0.14, c_burg_dk)
		# Hull side mooring fairlead chock recesses (matching 4 berth mooring lines!)
		for cz: float in [-27.5, -12.0, 13.0, 29.5]:
			var qm := _query_white_hull_surface(cz, 4.70 if cz > 0.0 else 5.50, side_sign)
			var mp: Vector3 = (qm["pos"] as Vector3) + (qm["normal"] as Vector3) * 0.04
			_st_box(st, mp, Vector3(0.24, 0.34, 0.72), c_dark_recess)

	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = m
	return m


# ==============================================================================
# 2. HIGH-RES CONFORMAL LIVERY, FUNNEL VIETNAM FLAGS & HELIDECK H MESH (1 DC!)
# ==============================================================================

static func _get_or_build_livery_mesh() -> ArrayMesh:
	if _cached_livery_mesh != null:
		return _cached_livery_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Atlas UV constants (1024x1024 texture)
	# Patch A: Slanted Dark-Navy + Wide Orange-Red Stripes  (x: 0..512,   y: 0..240)
	# Patch B: Vietnam Coast Guard Shield Emblem             (x: 512..768, y: 0..240)
	# Patch C: Bold "8002"                                   (x: 768..1024,y: 0..240)
	# Patch D: Bold "VIETNAM COAST GUARD"                    (x: 0..1024,  y: 256..432)
	# Patch E: Bold "CẢNH SÁT BIỂN VIỆT NAM"                 (x: 0..1024,  y: 448..576)
	# Patch F: Bright Red-Gold Vietnam National Flag         (x: 0..288,   y: 592..784)
	# Patch G: Aft Helideck Aiming Circle + Yellow "H"       (x: 320..736, y: 592..1008)
	# Patch H: Medbay Red Cross Emblem                       (x: 768..960, y: 592..784)

	var inv := 1.0 / 1024.0

	for side_sign: float in [-1.0, 1.0]:
		# 1. Slanted Coast Guard Navy + Wide Orange-Red Racing Stripes (z in [-18.5 .. -11.5], full white freeboard!)
		#    On Starboard (+1): u 0->1 runs aft->bow so stripe slants UP-RIGHT (forward toward bow -Z)!
		#    On Port (-1):      flip U (1->0) so stripe slants UP-LEFT (also forward toward bow -Z)!
		_add_hull_conformal_decal(
			st, side_sign,
			-18.6, -11.4,
			0.24, 5.20,
			8, 4,
			Rect2(4.0 * inv, 4.0 * inv, 504.0 * inv, 232.0 * inv),
			side_sign < 0.0,
			0.042
		)

		# 2. Vietnam Coast Guard Shield Emblem centered cleanly inside the wide orange-red stripe!
		_add_hull_conformal_decal(
			st, side_sign,
			-17.15, -14.75,
			1.60, 3.65,
			4, 2,
			Rect2(516.0 * inv, 4.0 * inv, 248.0 * inv, 232.0 * inv),
			false,
			0.064
		)

		# 3. Large Bold Dark-Navy "8002" forward of stripes on BOTH bow flanks (NEVER mirrored!)
		_add_hull_conformal_decal(
			st, side_sign,
			-27.8, -20.0,
			2.10, 4.05,
			6, 2,
			Rect2(772.0 * inv, 8.0 * inv, 248.0 * inv, 224.0 * inv),
			false,
			0.055
		)

		# 4. Large Bold Dark-Navy "VIETNAM COAST GUARD" along lower white hull aft of stripes!
		_add_hull_conformal_decal(
			st, side_sign,
			-10.2, 14.8,
			1.25, 3.35,
			10, 2,
			Rect2(4.0 * inv, 260.0 * inv, 1016.0 * inv, 168.0 * inv),
			false,
			0.052
		)

		# 5. Bold Dark-Navy "CẢNH SÁT BIỂN VIỆT NAM" along midship white superstructure wall (flat x = +-6.12)!
		var sx_sup := side_sign * 6.125
		var u0_e := 4.0 * inv; var u1_e := 1020.0 * inv
		var v0_e := 452.0 * inv; var v1_e := 572.0 * inv
		if side_sign > 0.0:
			# Viewer looks from +X: left = aft (+10.5), right = fwd (-4.5)
			_st_uv_quad(
				st,
				Vector3(sx_sup, 7.12, 10.50), Vector3(sx_sup, 8.20, 10.50),
				Vector3(sx_sup, 8.20, -4.50), Vector3(sx_sup, 7.12, -4.50),
				Vector2(u0_e, v1_e), Vector2(u0_e, v0_e), Vector2(u1_e, v0_e), Vector2(u1_e, v1_e)
			)
		else:
			# Viewer looks from -X: left = fwd (-4.5), right = aft (+10.5)
			_st_uv_quad(
				st,
				Vector3(sx_sup, 7.12, -4.50), Vector3(sx_sup, 8.20, -4.50),
				Vector3(sx_sup, 8.20, 10.50), Vector3(sx_sup, 7.12, 10.50),
				Vector2(u0_e, v1_e), Vector2(u0_e, v0_e), Vector2(u1_e, v0_e), Vector2(u1_e, v1_e)
			)

		# 6. Iconic Bright Red-Gold Vietnam National Flag painted cleanly on outboard face of BOTH Split Funnels!
		#    Funnel outboard face slopes inward from x = 5.55 at y = 8.35 to x = 5.30 at y = 13.85:
		#    At y = 11.40 -> x = 5.411; at y = 12.90 -> x = 5.343. Add +0.055 proud!
		var fx_b := side_sign * 5.475
		var fx_t := side_sign * 5.405
		var fy_b := 11.40; var fy_t := 12.92
		var fz_f := 12.75; var fz_a := 15.05
		var u0_f := 4.0 * inv; var u1_f := 284.0 * inv
		var v0_f := 596.0 * inv; var v1_f := 780.0 * inv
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

	# 7. Transom Stern Centered "8002" (z = +40.05, facing +Z — exact match to Photo 2!)
	var u0_c := 772.0 * inv; var u1_c := 1020.0 * inv
	var v0_c := 8.0 * inv; var v1_c := 232.0 * inv
	_st_uv_quad(
		st,
		Vector3(-1.45, 1.38, 40.055), Vector3(-1.45, 2.38, 40.055),
		Vector3( 1.45, 2.38, 40.055), Vector3( 1.45, 1.38, 40.055),
		Vector2(u0_c, v1_c), Vector2(u0_c, v0_c), Vector2(u1_c, v0_c), Vector2(u1_c, v1_c)
	)

	# 8. Aft Helideck Crisp White Aiming Circle + Giant Yellow "H" + Safety Perimeter (centered at (0, 4.625, +29.5)!)
	var u0_h := 324.0 * inv; var u1_h := 732.0 * inv
	var v0_h := 596.0 * inv; var v1_h := 1004.0 * inv
	var hc := Vector3(0.0, HELIDECK_Y + 0.025, 29.50)
	var hr := 5.40
	_st_uv_quad(
		st,
		hc + Vector3(-hr, 0.0,  hr), hc + Vector3(-hr, 0.0, -hr),
		hc + Vector3( hr, 0.0, -hr), hc + Vector3( hr, 0.0,  hr),
		Vector2(u0_h, v1_h), Vector2(u0_h, v0_h), Vector2(u1_h, v0_h), Vector2(u1_h, v1_h)
	)

	# 9. Medbay Wall Red Cross Emblem inside Comp 3 (proud at x = -3.93, cleanly in front of -3.96 cabinet face!)
	var u0_m := 772.0 * inv; var u1_m := 956.0 * inv
	var v0_m := 596.0 * inv; var v1_m := 780.0 * inv
	_st_uv_quad(
		st,
		Vector3(-3.93, 6.40, 11.35), Vector3(-3.93, 7.10, 11.35),
		Vector3(-3.93, 7.10, 10.65), Vector3(-3.93, 6.40, 10.65),
		Vector2(u0_m, v1_m), Vector2(u0_m, v0_m), Vector2(u1_m, v0_m), Vector2(u1_m, v1_m)
	)

	var m := st.commit()
	m.surface_set_material(0, _get_livery_mat())
	_cached_livery_mesh = m
	return m


## Generates a curved grid of UV quads strictly conforming to the lofted white hull surface + proud normal offset!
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
	# Sample (cols+1) x (rows+1) points directly on the white hull surface!
	var pts: Array[Array] = []
	for ci in range(cols + 1):
		var col_pts: Array[Vector3] = []
		var fu := float(ci) / float(cols)
		# On Starboard (+1): left-to-right is z_aft -> z_fwd. On Port (-1): left-to-right is z_fwd -> z_aft!
		var pz: float = lerpf(z_aft, z_fwd, fu) if side_sign > 0.0 else lerpf(z_fwd, z_aft, fu)
		for ri in range(rows + 1):
			var fv := float(ri) / float(rows) # 0 = bottom, 1 = top
			var py := lerpf(y_bot, y_top, fv)
			var q := _query_white_hull_surface(pz, py, side_sign)
			var p: Vector3 = (q["pos"] as Vector3) + (q["normal"] as Vector3) * proud_offset
			col_pts.append(p)
		pts.append(col_pts)

	for ci in range(cols):
		var u0_n := float(ci) / float(cols)
		var u1_n := float(ci + 1) / float(cols)
		if flip_u:
			u0_n = 1.0 - u0_n
			u1_n = 1.0 - u1_n
		var uu0 := uv_rect.position.x + u0_n * uv_rect.size.x
		var uu1 := uv_rect.position.x + u1_n * uv_rect.size.x
		for ri in range(rows):
			var v_bot := uv_rect.position.y + (1.0 - float(ri) / float(rows)) * uv_rect.size.y
			var v_top := uv_rect.position.y + (1.0 - float(ri + 1) / float(rows)) * uv_rect.size.y
			var p0: Vector3 = pts[ci][ri]         # bottom-left
			var p1: Vector3 = pts[ci][ri + 1]     # top-left
			var p2: Vector3 = pts[ci + 1][ri + 1] # top-right
			var p3: Vector3 = pts[ci + 1][ri]     # bottom-right
			_st_uv_quad(
				st,
				p0, p1, p2, p3,
				Vector2(uu0, v_bot), Vector2(uu0, v_top), Vector2(uu1, v_top), Vector2(uu1, v_bot)
			)


# ==============================================================================
# 3. SEAMLESS 3-COMPARTMENT WALKABLE INTERIOR + FURNITURE (1 DC!)
#    Comp 1 Panoramic Bridge (Y=8.40) <-> Internal Stairs <-> Comp 2 CIC (Y=5.20)
#    <-> Comp 3 Officers' Lounge & Rescue Medbay (Y=5.20) <-> Aft Steps <-> Helideck (Y=4.60)
# ==============================================================================

static func _get_or_build_interior_mesh() -> ArrayMesh:
	if _cached_interior_mesh != null:
		return _cached_interior_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Clean bright modern naval interior palette (high legibility even with max 2 interior lights!)
	var c_wall      := Color(0.84, 0.86, 0.88)
	var c_ceiling   := Color(0.88, 0.90, 0.91)
	var c_floor_br  := Color(0.26, 0.30, 0.34)
	var c_floor_cic := Color(0.22, 0.27, 0.33)
	var c_floor_med := Color(0.74, 0.78, 0.80)
	var c_console   := Color(0.18, 0.21, 0.25)
	var c_console_hi:= Color(0.28, 0.32, 0.37)
	var c_wood      := Color(0.56, 0.38, 0.22)
	var c_wood_lt   := Color(0.68, 0.49, 0.30)
	var c_brass     := Color(0.84, 0.68, 0.24)
	var c_chair_nav := Color(0.14, 0.24, 0.42)
	var c_cot_white := Color(0.92, 0.93, 0.94)
	var c_blanket   := Color(0.18, 0.44, 0.72)
	var c_step      := Color(0.32, 0.36, 0.40)
	var c_rail      := Color(0.82, 0.84, 0.86)
	var c_trim_dk   := Color(0.16, 0.19, 0.23)
	var c_red       := Color(0.82, 0.14, 0.14)
	var c_gold      := Color(0.94, 0.78, 0.18)

	# --------------------------------------------------------------------------
	# COMP 1: PANORAMIC BRIDGE INTERIOR (floor Y = 8.40, ceiling Y = 11.08, x in [-4.3..+4.3], z in [-9.2..-2.0])
	# --------------------------------------------------------------------------
	# Non-skid bridge floor finish (+1cm above structural slab, leaving stairwell opening at x in [1.8..3.7], z > -2.45)
	_st_box(st, Vector3( 0.00, 8.39, -5.85), Vector3(8.56, 0.04, 6.75), c_floor_br)
	_st_box(st, Vector3(-1.35, 8.39, -2.25), Vector3(5.85, 0.04, 0.55), c_floor_br)
	# Bridge interior ceiling soffit
	_st_box(st, Vector3(0.0, 11.06, -5.60), Vector3(8.60, 0.08, 7.20), c_ceiling)

	# Central Helm Console (z = -7.85, x in [-2.30..+2.30], height 1.06m -> top Y = 9.46m, cleanly below window sill 9.52m!)
	_st_box(st, Vector3(0.0, 8.92, -7.85), Vector3(4.60, 1.04, 0.92), c_console)
	_st_box(st, Vector3(0.0, 9.46, -7.95), Vector3(4.66, 0.10, 0.74), c_console_hi)
	# Angled upper instrument cowl behind wheel (supports 3 glowing ECDIS/Radar screens)
	_st_box(st, Vector3(0.0, 9.56, -8.14), Vector3(4.20, 0.36, 0.28), c_console, Vector3(0.45, 0.0, 0.0))
	# Steering pedestal & Twin Brass Engine Telegraphs / Throttles (x = +0.58, z = -7.56)
	_st_box(st, Vector3(0.0, 8.95, -7.42), Vector3(0.56, 0.98, 0.36), c_console_hi)
	_st_box(st, Vector3(0.58, 9.52, -7.56), Vector3(0.28, 0.10, 0.32), c_trim_dk)
	for tx: float in [0.51, 0.65]:
		_st_cyl(st, Vector3(tx, 9.68, -7.56), 0.018, 0.018, 0.28, c_brass, 6, Vector3(-0.24, 0.0, 0.0))
		_st_sphere(st, Vector3(tx, 9.81, -7.60), 0.036, c_brass, 8, 6)
	# VHF Radio handset & compass binnacle on left console
	_st_cyl(st, Vector3(-0.62, 9.56, -7.62), 0.11, 0.10, 0.14, c_brass, 10)

	# Captain's Swivel Chair on Starboard side of Bridge (x = +2.05, z = -6.75, facing -Z!)
	_add_naval_chair(st, Vector3(2.05, 8.40, -6.75), 0.0, 0.525, c_chair_nav, c_trim_dk)
	# Port-Aft Navigation Chart Counter (x = -2.45, z = -3.05, facing +Z/-Z, leaves center walkway wide open!)
	_st_box(st, Vector3(-2.45, 8.90, -2.95), Vector3(1.90, 0.98, 0.85), c_wood)
	_st_box(st, Vector3(-2.45, 9.42, -2.95), Vector3(1.98, 0.08, 0.92), c_wood_lt)
	# Safety guard railing bordering the Bridge stairwell opening (so player sees stairwell clearly!)
	_st_box(st, Vector3(1.78, 8.90, -1.00), Vector3(0.06, 0.96, 2.40), c_rail)
	_st_box(st, Vector3(1.78, 9.36, -1.00), Vector3(0.07, 0.06, 2.40), c_brass)

	var m_br := st.commit()
	m_br.surface_set_material(0, _get_interior_mat())
	_cached_interior_mesh = m_br
	return m_br


static func _get_or_build_lower_interior_mesh() -> ArrayMesh:
	if _cached_lower_interior_mesh != null:
		return _cached_lower_interior_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_wall      := Color(0.84, 0.86, 0.88)
	var c_ceiling   := Color(0.88, 0.90, 0.91)
	var c_floor_cic := Color(0.22, 0.27, 0.33)
	var c_floor_med := Color(0.74, 0.78, 0.80)
	var c_console   := Color(0.18, 0.21, 0.25)
	var c_console_hi:= Color(0.28, 0.32, 0.37)
	var c_wood      := Color(0.56, 0.38, 0.22)
	var c_wood_lt   := Color(0.68, 0.49, 0.30)
	var c_brass     := Color(0.84, 0.68, 0.24)
	var c_chair_nav := Color(0.14, 0.24, 0.42)
	var c_cot_white := Color(0.92, 0.93, 0.94)
	var c_blanket   := Color(0.18, 0.44, 0.72)
	var c_step      := Color(0.32, 0.36, 0.40)
	var c_rail      := Color(0.82, 0.84, 0.86)
	var c_trim_dk   := Color(0.16, 0.19, 0.23)
	var c_red       := Color(0.82, 0.14, 0.14)
	var c_gold      := Color(0.94, 0.78, 0.18)

	# --------------------------------------------------------------------------
	# INTERNAL STAIRCASE: BRIDGE (Y = 8.40, z = -2.25) -> CIC (Y = 5.20, z = +1.45)
	# x in [+1.85 .. +3.65], 12 solid closed-riser treads + sloped backing soffit (zero aliasing slits!)
	# --------------------------------------------------------------------------
	const STAIR_STEPS := 12
	var step_rise := 3.20 / float(STAIR_STEPS)
	var step_run  := 3.70 / float(STAIR_STEPS)
	for si in range(STAIR_STEPS):
		var u := (float(si) + 0.5) / float(STAIR_STEPS)
		var sy_top := lerpf(8.38, 5.26, u)
		var sz := lerpf(-2.25, 1.45, u)
		# Solid closed step block (tread + vertical riser overlapping next step cleanly — zero see-through gaps!)
		_st_box(st, Vector3(2.75, sy_top - step_rise * 0.58, sz), Vector3(1.76, step_rise * 1.16, step_run + 0.05), c_step)
	# Twin sloped stair stringer beams, closed underside backing plate & bright safety handrails
	var st_a := Vector3(1.90, 8.40, -2.25); var st_b := Vector3(1.90, 5.20, 1.45)
	var st_c := Vector3(3.60, 8.40, -2.25); var st_d := Vector3(3.60, 5.20, 1.45)
	_st_box(st, Vector3(2.75, 6.55, -0.40), Vector3(1.78, 0.14, 4.95), c_trim_dk, Vector3(0.712, 0.0, 0.0))
	_st_strut(st, st_a + Vector3(0.0, -0.15, 0.0), st_b + Vector3(0.0, -0.15, 0.0), 0.10, c_trim_dk)
	_st_strut(st, st_c + Vector3(0.0, -0.15, 0.0), st_d + Vector3(0.0, -0.15, 0.0), 0.10, c_trim_dk)
	_st_strut(st, st_a + Vector3(0.0,  0.94, 0.0), st_b + Vector3(0.0,  0.94, 0.0), 0.036, c_rail)
	_st_strut(st, st_c + Vector3(0.0,  0.94, 0.0), st_d + Vector3(0.0,  0.94, 0.0), 0.036, c_rail)

	# --------------------------------------------------------------------------
	# COMP 2 & COMP 3 AIRTIGHT ENCLOSURE (floor Y = 5.20, ceiling Y = 8.18, x in [-4.25..+4.25], z in [-5.0..+16.0])
	# --------------------------------------------------------------------------
	# Continuous Floors
	_st_box(st, Vector3(0.0, 5.10,  0.50), Vector3(8.56, 0.20, 11.10), c_floor_cic) # Comp 2 CIC floor (z in [-5.0..+6.0])
	_st_box(st, Vector3(0.0, 5.10, 11.00), Vector3(8.56, 0.20, 10.10), c_floor_med) # Comp 3 Lounge/Medbay floor (z in [+6.0..+16.0])
	# Ceiling over Comp 2 & Comp 3 (leaving true stairwell cutout at x in [+1.75..+3.75], z in [-2.45..+1.55]!)
	_st_box(st, Vector3( 0.00, 8.16, -3.75), Vector3(8.56, 0.14, 2.60), c_ceiling) # Forward CIC ceiling (z in [-5.05..-2.45])
	_st_box(st, Vector3(-1.25, 8.16, -0.45), Vector3(6.05, 0.14, 4.05), c_ceiling) # Port/Center CIC ceiling beside stairwell
	_st_box(st, Vector3( 0.00, 8.16,  8.80), Vector3(8.56, 0.14, 14.55), c_ceiling) # Aft CIC + Comp 3 ceiling (z in [+1.55..+16.05])

	# Forward Airtight Bulkhead of Comp 2 CIC (clean flush matte wall at z = -5.08 — zero protruding dado aliasing!)
	_st_box(st, Vector3(0.0, 6.68, -5.08), Vector3(8.60, 3.04, 0.22), c_wall)

	# Port & Starboard Airtight Bulkheads of Comp 2 & Comp 3 (x = +-4.26):
	#   - Solid z in [-5.0 .. +1.85]
	#   - OPEN Side Boarding Doorways at z in [+1.85 .. +4.00] (2.15m wide!)
	#   - Solid z in [+4.00 .. +16.05] (with recessed round brass porthole rims at z = 8.5, 11.0, 13.5!)
	for side_sign: float in [-1.0, 1.0]:
		var bx := side_sign * 4.26
		_st_box(st, Vector3(bx, 6.68, -1.58), Vector3(0.22, 3.04, 6.90), c_wall)
		_st_box(st, Vector3(bx, 7.86,  2.92), Vector3(0.24, 0.68, 2.25), c_wall) # Doorway lintel above side boarding door
		_st_box(st, Vector3(bx, 6.68, 10.02), Vector3(0.22, 3.04, 12.10), c_wall)
		# Clean dark doorway jambs for Side Boarding Door
		_st_box(st, Vector3(bx, 6.38, 1.84), Vector3(0.28, 2.38, 0.10), c_trim_dk)
		_st_box(st, Vector3(bx, 6.38, 4.00), Vector3(0.28, 2.38, 0.10), c_trim_dk)
		# Upper Side Boarding Alcove Floor (z in [+1.85..+4.05], x in [+-4.26..+-5.95], Y = 5.20!)
		_st_box(st, Vector3(side_sign * 5.08, 5.10, 2.95), Vector3(1.70, 0.20, 2.25), c_floor_cic)
		# 3-Step Companionway descending along Z from Upper Alcove (z=+2.15, Y=5.20) to Boarding Deck (z=+0.80, Y=4.65)!
		for bi in range(4):
			var bu := (float(bi) + 0.5) / 4.0
			var by := lerpf(5.16, 4.68, bu)
			var bz := lerpf(2.15, 0.80, bu)
			_st_box(st, Vector3(side_sign * 5.12, by - 0.06, bz), Vector3(1.52, 0.12, 0.36), c_step)
		# Round Brass Porthole Rims along Comp 3 Lounge/Medbay walls
		for pz: float in [8.50, 11.00, 13.50]:
			_st_cyl(st, Vector3(side_sign * 4.14, 6.72, pz), 0.36, 0.36, 0.08, c_brass, 12, Vector3(0.0, 0.0, PI * 0.5))
			_st_cyl(st, Vector3(side_sign * 4.13, 6.72, pz), 0.28, 0.28, 0.10, c_trim_dk, 12, Vector3(0.0, 0.0, PI * 0.5))

	# Internal Partition Bulkhead between Comp 2 (CIC) & Comp 3 (Lounge/Medbay) at z = +6.00
	# Leaves wide 2.30m central doorway OPEN (x in [-1.15 .. +1.15], height 2.38m)!
	_st_box(st, Vector3(-2.72, 6.68, 6.00), Vector3(3.15, 3.04, 0.22), c_wall)
	_st_box(st, Vector3( 2.72, 6.68, 6.00), Vector3(3.15, 3.04, 0.22), c_wall)
	_st_box(st, Vector3( 0.00, 7.86, 6.00), Vector3(2.40, 0.68, 0.24), c_wall)
	_st_box(st, Vector3(-1.16, 6.38, 6.00), Vector3(0.10, 2.38, 0.28), c_trim_dk)
	_st_box(st, Vector3( 1.16, 6.38, 6.00), Vector3(0.10, 2.38, 0.28), c_trim_dk)

	# --------------------------------------------------------------------------
	# COMP 2 FURNITURE: COMBAT & RESCUE CIC (z in [-5.0 .. +6.0], floor Y = 5.20)
	# --------------------------------------------------------------------------
	# 1. Tactical East Sea Sandtable / Plot Table (centered slightly forward-port at (-0.40, 5.20, -1.20))
	_st_box(st, Vector3(-0.40, 5.62, -1.20), Vector3(1.66, 0.84, 1.18), c_console)
	_st_box(st, Vector3(-0.40, 6.08, -1.20), Vector3(1.76, 0.08, 1.28), c_console_hi)
	# Miniature raised Truong Sa tactical markers atop sandtable
	_st_cyl(st, Vector3(-0.55, 6.16, -1.15), 0.06, 0.02, 0.09, c_gold, 6)
	_st_cyl(st, Vector3(-0.10, 6.16, -1.35), 0.05, 0.02, 0.08, c_red, 6)

	# 2. Two Glowing Radar / Weapons / Water-Cannon Operator Consoles along Forward Bulkhead (z = -4.45)
	for cx: float in [-2.10, 0.45]:
		_st_box(st, Vector3(cx, 5.68, -4.45), Vector3(1.88, 0.96, 0.82), c_console)
		_st_box(st, Vector3(cx, 6.42, -4.68), Vector3(1.78, 0.62, 0.34), c_console_hi, Vector3(0.24, 0.0, 0.0))
	# CIC Operator Chairs (seat_height = 0.525 -> cic_officer sits cleanly at (-2.10, 5.20, -3.35)!)
	_add_naval_chair(st, Vector3(-2.10, 5.20, -3.35), 0.0, 0.525, c_chair_nav, c_trim_dk)
	_add_naval_chair(st, Vector3( 0.45, 5.20, -3.35), 0.0, 0.525, c_chair_nav, c_trim_dk)

	# 3. Helicopter & SAR Operations Console ("HeliOpsConsole") at (-2.35, 5.20, +3.60) facing +Z toward helideck!
	_st_box(st, Vector3(-2.35, 5.68, 4.35), Vector3(1.75, 0.96, 0.78), c_console)
	_st_box(st, Vector3(-2.35, 6.40, 4.54), Vector3(1.68, 0.58, 0.32), c_console_hi, Vector3(-0.22, 0.0, 0.0))
	# Gold SAR emblem header trim above HeliOpsConsole
	_st_box(st, Vector3(-2.35, 6.76, 4.58), Vector3(1.64, 0.10, 0.08), c_gold)

	# --------------------------------------------------------------------------
	# COMP 3 FURNITURE: OFFICERS' LOUNGE & RESCUE MEDBAY (z in [+6.0 .. +16.0], floor Y = 5.20)
	# --------------------------------------------------------------------------
	# Starboard Side: Officers' Briefing & Tea Table + Benches (x = +2.55, z = +10.80)
	_st_box(st, Vector3(2.55, 5.96, 10.80), Vector3(1.30, 0.08, 2.30), c_wood_lt)
	_st_box(st, Vector3(2.55, 5.58, 10.00), Vector3(0.55, 0.72, 0.18), c_wood)
	_st_box(st, Vector3(2.55, 5.58, 11.60), Vector3(0.55, 0.72, 0.18), c_wood)
	# Tea pot & cups on briefing table
	_st_cyl(st, Vector3(2.55, 6.08, 10.80), 0.08, 0.06, 0.16, c_cot_white, 8)
	_st_cyl(st, Vector3(2.35, 6.04, 10.50), 0.04, 0.035, 0.08, c_cot_white, 6)
	_st_cyl(st, Vector3(2.75, 6.04, 11.10), 0.04, 0.035, 0.08, c_cot_white, 6)
	# Cushioned Navy Officers' Lounge Bench along Starboard bulkhead (x = +3.68, z = 10.80)
	_st_box(st, Vector3(3.68, 5.45, 10.80), Vector3(0.68, 0.50, 2.60), c_chair_nav)
	_st_box(st, Vector3(3.96, 5.98, 10.80), Vector3(0.16, 0.58, 2.60), c_chair_nav)
	# Two chairs on aisle side of table
	_add_naval_chair(st, Vector3(1.55, 5.20, 10.15), -PI * 0.5, 0.48, c_chair_nav, c_trim_dk)
	_add_naval_chair(st, Vector3(1.55, 5.20, 11.45), -PI * 0.5, 0.48, c_chair_nav, c_trim_dk)

	# Port Side: Rescue Medbay — 2 White Medical Rescue Cots w/ Blue Blankets + First-Aid Wall Cabinet!
	for cz: float in [8.65, 13.45]:
		# Steel cot frame + legs
		_st_box(st, Vector3(-3.05, 5.66, cz), Vector3(1.90, 0.12, 0.92), c_rail)
		for lx: float in [-3.90, -2.20]:
			for lz: float in [cz - 0.38, cz + 0.38]:
				_st_box(st, Vector3(lx, 5.42, lz), Vector3(0.06, 0.46, 0.06), c_rail)
		# Crisp white mattress, pillow & Coast Guard blue rescue blanket
		_st_box(st, Vector3(-3.05, 5.80, cz), Vector3(1.84, 0.16, 0.86), c_cot_white)
		_st_box(st, Vector3(-3.72, 5.92, cz), Vector3(0.38, 0.12, 0.68), c_cot_white) # Pillow
		_st_box(st, Vector3(-2.76, 5.84, cz), Vector3(1.24, 0.12, 0.88), c_blanket)   # Blue blanket
	# White First-Aid Wall Cabinet on Port Bulkhead (x = -4.08, y = 6.75, z = +11.00 — carries Red Cross decal!)
	_st_box(st, Vector3(-4.08, 6.75, 11.00), Vector3(0.24, 0.95, 0.95), c_cot_white)
	# Compact Medical Supply Cart beside Medbay wall
	_st_box(st, Vector3(-3.55, 5.65, 11.00), Vector3(0.62, 0.88, 0.92), c_cot_white)
	_st_box(st, Vector3(-3.55, 6.12, 11.00), Vector3(0.66, 0.06, 0.96), c_rail)
	_st_box(st, Vector3(-3.55, 6.26, 11.15), Vector3(0.32, 0.22, 0.42), c_red) # Red rescue trauma kit

	# --------------------------------------------------------------------------
	# AFT WATERTIGHT DOORWAY STEPS / RAMP (Comp 3 Y=5.20 -> Aft Helideck Y=4.60, z in [+16.0..+19.1])
	# --------------------------------------------------------------------------
	for ai in range(5):
		var au := (float(ai) + 0.5) / 5.0
		var ay := lerpf(5.18, 4.62, au)
		var az := lerpf(16.05, 19.05, au)
		_st_box(st, Vector3(0.0, ay - 0.06, az), Vector3(2.60, 0.12, 0.66), c_step)
	# Twin handrails flanking the aft steps onto Helideck
	for rx: float in [-1.32, 1.32]:
		_st_strut(st, Vector3(rx, 6.12, 16.05), Vector3(rx, 5.56, 19.05), 0.036, c_rail)
		_st_box(st, Vector3(rx, 5.10, 19.05), Vector3(0.05, 0.95, 0.05), c_rail)

	var m := st.commit()
	m.surface_set_material(0, _get_interior_mat())
	_cached_lower_interior_mesh = m
	return m


static func _add_naval_chair(st: SurfaceTool, floor_pos: Vector3, yaw: float, seat_h: float, c_pad: Color, c_base: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var p := floor_pos
	# Swivel pedestal base & column
	_st_cyl(st, p + Vector3(0.0, 0.04, 0.0), 0.24, 0.20, 0.08, c_base, 8)
	_st_cyl(st, p + Vector3(0.0, seat_h * 0.5, 0.0), 0.05, 0.05, seat_h - 0.08, c_base, 8)
	# Padded cushion top strictly flush at `seat_h` (matches HumanoidRigHelper seat_height = 0.525!)
	_st_box(st, p + Vector3(0.0, seat_h - 0.045, 0.0), Vector3(0.50, 0.09, 0.48), c_pad, Vector3(0.0, yaw, 0.0))
	# Backrest (local +Z behind seated character who faces -Z!)
	var back_pos := p + b * Vector3(0.0, seat_h + 0.28, 0.22)
	_st_box(st, back_pos, Vector3(0.48, 0.52, 0.08), c_pad, Vector3(0.0, yaw, 0.0))
	# Armrests
	for ax: float in [-0.26, 0.26]:
		var arm_pos := p + b * Vector3(ax, seat_h + 0.16, 0.02)
		_st_box(st, arm_pos, Vector3(0.06, 0.06, 0.42), c_base, Vector3(0.0, yaw, 0.0))


# ==============================================================================
# 4. TRANSPARENT PANORAMIC 270-DEGREE BRIDGE GLASS & PORTHOLES (1 DC!)
# ==============================================================================

static func _get_or_build_glass_mesh() -> ArrayMesh:
	if _cached_glass_mesh != null:
		return _cached_glass_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_g := Color.WHITE

	# Front panoramic bridge windshield (5-pane reverse-raked wraparound glass, Y = 9.52 .. 10.88)
	var y_b := 9.52; var y_t := 10.88
	var z_fb := -9.28; var z_ft := -9.44
	_st_quad(st, Vector3(-3.68, y_b, z_fb), Vector3(-3.68, y_t, z_ft), Vector3(3.68, y_t, z_ft), Vector3(3.68, y_b, z_fb), c_g)
	# Angled forward bridge corner panes (Port & Starboard)
	_st_quad(st, Vector3(-4.42, y_b, -8.32), Vector3(-4.42, y_t, -8.40), Vector3(-3.68, y_t, z_ft), Vector3(-3.68, y_b, z_fb), c_g)
	_st_quad(st, Vector3( 3.68, y_b, z_fb),  Vector3( 3.68, y_t, z_ft),  Vector3( 4.42, y_t, -8.40), Vector3( 4.42, y_b, -8.32), c_g)
	# Side Bridge Windows (leaving wing doors at z in [-6.4..-4.4] OPEN for unobstructed walking!)
	for side_sign: float in [-1.0, 1.0]:
		var sx := side_sign * 4.42
		_st_quad(st, Vector3(sx, y_b, -6.45), Vector3(sx, y_t, -6.45), Vector3(sx, y_t, -8.32), Vector3(sx, y_b, -8.32), c_g)
		_st_quad(st, Vector3(sx, y_b, -2.02), Vector3(sx, y_t, -2.02), Vector3(sx, y_t, -4.35), Vector3(sx, y_b, -4.35), c_g)
	# Aft Bridge Observation Windows (overlooking Twin Funnels & Aft Helideck!)
	_st_quad(st, Vector3(-3.60, y_b, -1.96), Vector3(-3.60, y_t, -1.96), Vector3(1.15, y_t, -1.96), Vector3(1.15, y_b, -1.96), c_g)
	# Comp 3 Round Brass Porthole Glazing
	for side_sign: float in [-1.0, 1.0]:
		for pz: float in [8.50, 11.00, 13.50]:
			var px := side_sign * 4.18
			_st_quad(st, Vector3(px, 6.48, pz - 0.24), Vector3(px, 6.96, pz - 0.24), Vector3(px, 6.96, pz + 0.24), Vector3(px, 6.48, pz + 0.24), c_g)

	var m := st.commit()
	m.surface_set_material(0, _get_glass_mat())
	_cached_glass_mesh = m
	return m


# ==============================================================================
# 5. GLOWING TACTICAL SCREENS & CHARTS (ECDIS, RADAR, SANDTABLE, HELIOPS — 1 DC!)
# ==============================================================================

static func _get_or_build_screens_mesh() -> ArrayMesh:
	if _cached_screens_mesh != null:
		return _cached_screens_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Three Bridge Helm Console Screens (facing +Z toward helmsman & bridge_cam!)
	#    Left: Marine PPI Radar (u: 0..0.33, v: 0..0.5)
	#    Center: ECDIS East Sea Chart (u: 0.33..0.66, v: 0..0.5)
	#    Right: Systems / Water-Cannon Telemetry (u: 0.66..1.0, v: 0..0.5)
	var br_screens: Array[Array] = [
		[-1.30, 0.00, 0.33],
		[ 0.00, 0.33, 0.66],
		[ 1.30, 0.66, 1.00],
	]
	for sc in br_screens:
		var cx := float(sc[0]); var u0 := float(sc[1]); var u1 := float(sc[2])
		_st_uv_quad(
			st,
			Vector3(cx - 0.44, 9.48, -7.86), Vector3(cx - 0.44, 9.75, -7.99),
			Vector3(cx + 0.44, 9.75, -7.99), Vector3(cx + 0.44, 9.48, -7.86),
			Vector2(u0, 0.50), Vector2(u0, 0.00), Vector2(u1, 0.00), Vector2(u1, 0.50)
		)

	# 2. Bridge Port Chart Counter Backlit Nautical Chart (facing +Y)
	_st_uv_quad(
		st,
		Vector3(-3.25, 9.47, -2.58), Vector3(-3.25, 9.47, -3.32),
		Vector3(-1.65, 9.47, -3.32), Vector3(-1.65, 9.47, -2.58),
		Vector2(0.00, 1.00), Vector2(0.00, 0.50), Vector2(0.50, 0.50), Vector2(0.50, 1.00)
	)

	var m_br_sc := st.commit()
	m_br_sc.surface_set_material(0, _get_screens_mat())
	_cached_screens_mesh = m_br_sc
	return m_br_sc


static func _get_or_build_lower_screens_mesh() -> ArrayMesh:
	if _cached_lower_screens_mesh != null:
		return _cached_lower_screens_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 3. Comp 2 CIC Tactical East Sea Sandtable Glowing Map (facing +Y at (-0.40, 6.13, -1.20))
	_st_uv_quad(
		st,
		Vector3(-1.18, 6.13, -0.64), Vector3(-1.18, 6.13, -1.76),
		Vector3( 0.38, 6.13, -1.76), Vector3( 0.38, 6.13, -0.64),
		Vector2(0.00, 1.00), Vector2(0.00, 0.50), Vector2(0.50, 0.50), Vector2(0.50, 1.00)
	)

	# 4. Two CIC Forward Operator Console Displays (cleanly proud of angled hoods at z = -4.35 .. -4.46!)
	_st_uv_quad(
		st,
		Vector3(-2.82, 6.18, -4.34), Vector3(-2.82, 6.66, -4.46),
		Vector3(-1.38, 6.66, -4.46), Vector3(-1.38, 6.18, -4.34),
		Vector2(0.00, 0.50), Vector2(0.00, 0.00), Vector2(0.33, 0.00), Vector2(0.33, 0.50)
	)
	_st_uv_quad(
		st,
		Vector3(-0.27, 6.18, -4.34), Vector3(-0.27, 6.66, -4.46),
		Vector3( 1.17, 6.66, -4.46), Vector3( 1.17, 6.18, -4.34),
		Vector2(0.66, 0.50), Vector2(0.66, 0.00), Vector2(1.00, 0.00), Vector2(1.00, 0.50)
	)

	# 5. Comp 2 Helicopter & SAR Operations Console Screen ("HeliOpsConsole" proudly facing -Z!)
	_st_uv_quad(
		st,
		Vector3(-1.62, 6.18, 4.24), Vector3(-1.62, 6.64, 4.35),
		Vector3(-3.08, 6.64, 4.35), Vector3(-3.08, 6.18, 4.24),
		Vector2(0.50, 1.00), Vector2(0.50, 0.50), Vector2(1.00, 0.50), Vector2(1.00, 1.00)
	)

	var m := st.commit()
	m.surface_set_material(0, _get_screens_mat())
	_cached_lower_screens_mesh = m
	return m


# ==============================================================================
# 6. EMISSIVE CEILING LED STRIPS & EXTERIOR NAVIGATION LIGHTS (1 DC, 0 LIGHTS!)
# ==============================================================================

static func _get_or_build_emissive_mesh() -> ArrayMesh:
	if _cached_emissive_mesh != null:
		return _cached_emissive_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_led_warm := Color(1.00, 0.96, 0.88)
	var c_nav_red  := Color(1.00, 0.16, 0.12)
	var c_nav_grn  := Color(0.14, 1.00, 0.36)
	var c_nav_wht  := Color(1.00, 0.98, 0.90)
	var c_heli_amb := Color(1.00, 0.78, 0.18)

	# Comp 1 Bridge ceiling strips (visible through panoramic glass)
	for lx: float in [-2.2, 0.0, 2.2]:
		_st_box(st, Vector3(lx, 11.00, -5.20), Vector3(0.18, 0.05, 2.40), c_led_warm)

	# Exterior Navigation Lights (Port Red, Starboard Green, Masthead White, Mast Obstruction Red)
	_st_box(st, Vector3(-6.62, 9.52, -7.28), Vector3(0.20, 0.20, 0.24), c_nav_red)
	_st_box(st, Vector3( 6.62, 9.52, -7.28), Vector3(0.20, 0.20, 0.24), c_nav_grn)
	_st_box(st, Vector3( 0.00, 17.55, -5.58), Vector3(0.22, 0.24, 0.22), c_nav_wht)
	_st_box(st, Vector3( 0.00, 23.88, -5.20), Vector3(0.22, 0.24, 0.22), c_nav_wht)
	_st_box(st, Vector3( 0.00, 24.92, -5.20), Vector3(0.18, 0.20, 0.18), c_nav_red)
	# Subtle Aft Helideck Perimeter Flush Guide Beads (amber/green)
	for hx: float in [-5.1, 5.1]:
		for hz: float in [22.5, 29.5, 36.5]:
			_st_box(st, Vector3(hx, HELIDECK_Y + 0.05, hz), Vector3(0.16, 0.07, 0.16), c_heli_amb)

	var m := st.commit()
	m.surface_set_material(0, _get_emissive_mat())
	_cached_emissive_mesh = m
	return m


static func _get_or_build_lower_emissive_mesh() -> ArrayMesh:
	if _cached_lower_emissive_mesh != null:
		return _cached_lower_emissive_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_led_warm := Color(1.00, 0.96, 0.88)
	var c_led_cool := Color(0.84, 0.96, 1.00)
	var c_porthole_sky := Color(0.52, 0.78, 0.94)

	# Comp 2 CIC cool-white operational ceiling strips
	for lz: float in [-2.6, 1.8, 4.8]:
		_st_box(st, Vector3(-0.60, 8.06, lz), Vector3(2.80, 0.05, 0.18), c_led_cool)
	# Comp 3 Officers' Lounge & Medbay bright ceiling LED panels + sunlit ocean-blue porthole discs!
	for lz: float in [8.4, 11.2, 14.0]:
		_st_box(st, Vector3(-2.10, 8.06, lz), Vector3(1.80, 0.05, 0.22), c_led_warm)
		_st_box(st, Vector3( 2.10, 8.06, lz), Vector3(1.80, 0.05, 0.22), c_led_warm)
	for side_sign: float in [-1.0, 1.0]:
		for pz: float in [8.50, 11.00, 13.50]:
			_st_cyl(st, Vector3(side_sign * 4.09, 6.72, pz), 0.25, 0.25, 0.04, c_porthole_sky, 12, Vector3(0.0, 0.0, PI * 0.5))

	var m := st.commit()
	m.surface_set_material(0, _get_emissive_mat())
	_cached_lower_emissive_mesh = m
	return m


# ==============================================================================
# 7. ARTICULATED CACHED MESHES: 23MM TURRET, WATER CANNON, RADAR, PROPS, RUDDERS, WHEEL
# ==============================================================================

static func _get_or_build_turret_yaw_mesh() -> ArrayMesh:
	if _cached_turret_yaw_mesh != null:
		return _cached_turret_yaw_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_shield := Color(0.76, 0.79, 0.82)
	var c_base   := Color(0.32, 0.36, 0.40)
	var c_seat   := Color(0.20, 0.22, 0.26)
	# Compact naval twin-23mm pedestal ring & slanted armored gun-shield cradle (faces -Z)
	_st_cyl(st, Vector3(0.0, 0.26, 0.0), 0.56, 0.48, 0.52, c_base, 12)
	_st_box(st, Vector3(0.0, 0.68, -0.36), Vector3(1.18, 0.86, 0.12), c_shield, Vector3(-0.22, 0.0, 0.0))
	for sx: float in [-0.56, 0.56]:
		_st_box(st, Vector3(sx, 0.64, 0.02), Vector3(0.10, 0.72, 0.72), c_shield)
	_st_box(st, Vector3(0.0, 0.46, 0.48), Vector3(0.46, 0.10, 0.36), c_seat) # Gunner seat
	var m := st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_turret_yaw_mesh = m
	return m


static func _get_or_build_turret_pitch_mesh() -> ArrayMesh:
	if _cached_turret_pitch_mesh != null:
		return _cached_turret_pitch_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_breech := Color(0.24, 0.27, 0.31)
	var c_barrel := Color(0.16, 0.18, 0.21)
	var c_ammo   := Color(0.34, 0.40, 0.32)
	# Twin 23mm breech housing + side ammo boxes + twin fluted steel barrels pointing -Z!
	_st_box(st, Vector3(0.0, 0.0, -0.05), Vector3(0.62, 0.34, 0.86), c_breech)
	for sx: float in [-0.42, 0.42]:
		_st_box(st, Vector3(sx, -0.04, 0.02), Vector3(0.24, 0.32, 0.46), c_ammo)
	for bx: float in [-0.15, 0.15]:
		_st_cyl(st, Vector3(bx, 0.02, -1.06), 0.055, 0.036, 1.56, c_barrel, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(bx, 0.02, -1.86), 0.052, 0.064, 0.18, c_breech, 8, Vector3(PI * 0.5, 0.0, 0.0)) # Flash hider
	var m := st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_turret_pitch_mesh = m
	return m


static func _get_or_build_water_cannon_mesh() -> ArrayMesh:
	if _cached_water_cannon_mesh != null:
		return _cached_water_cannon_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_red    := Color(0.86, 0.14, 0.12)
	var c_red_dk := Color(0.64, 0.10, 0.09)
	var c_chrome := Color(0.78, 0.81, 0.84)
	# Iconic vivid-red bridge-roof fire monitor gooseneck + brass/chrome high-pressure nozzle pointing -Z!
	_st_cyl(st, Vector3(0.0, -0.14, 0.0), 0.15, 0.15, 0.34, c_red_dk, 10)
	_st_sphere(st, Vector3(0.0, 0.08, 0.04), 0.19, c_red, 10, 8)
	_st_cyl(st, Vector3(0.0, 0.14, -0.58), 0.13, 0.095, 1.12, c_red, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.14, -1.24), 0.095, 0.068, 0.26, c_chrome, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Nozzle tip
	# Twin red side elevation actuator pistons
	for sx: float in [-0.18, 0.18]:
		_st_cyl(st, Vector3(sx, 0.04, -0.18), 0.04, 0.04, 0.44, c_chrome, 6, Vector3(0.65, 0.0, 0.0))
	var m := st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_water_cannon_mesh = m
	return m


static func _get_or_build_radar_mesh() -> ArrayMesh:
	if _cached_radar_mesh != null:
		return _cached_radar_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_bar  := Color(0.90, 0.91, 0.92)
	var c_hub  := Color(0.76, 0.78, 0.80)
	var c_trim := Color(0.18, 0.22, 0.26)
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.26, 0.22, 0.30, c_hub, 10)
	_st_box(st, Vector3(0.0, 0.18, 0.0), Vector3(2.85, 0.22, 0.28), c_bar)
	_st_box(st, Vector3(0.0, 0.18, -0.15), Vector3(2.65, 0.14, 0.04), c_trim)
	var m := st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_radar_mesh = m
	return m


static func _get_or_build_prop_mesh() -> ArrayMesh:
	if _cached_prop_mesh != null:
		return _cached_prop_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_brz    := Color(0.74, 0.56, 0.24)
	var c_brz_dk := Color(0.56, 0.42, 0.18)
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.26, 0.22, 0.56, c_brz_dk, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, 0.42), 0.22, 0.05, 0.36, c_brz, 10, Vector3(PI * 0.5, 0.0, 0.0))
	for bi in range(4):
		var ba := float(bi) * (PI * 0.5)
		var dir := Vector3(cos(ba), sin(ba), 0.0)
		var b_rot := Vector3(0.0, 0.0, ba)
		_st_box(st, dir * 0.66, Vector3(0.88, 0.38, 0.08), c_brz, b_rot + Vector3(0.42, 0.0, 0.0))
	var m := st.commit()
	m.surface_set_material(0, _get_bronze_mat())
	_cached_prop_mesh = m
	return m


static func _get_or_build_rudder_mesh() -> ArrayMesh:
	if _cached_rudder_mesh != null:
		return _cached_rudder_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rud := Color(0.46, 0.13, 0.12)
	var c_stk := Color(0.32, 0.35, 0.38)
	_st_cyl(st, Vector3(0.0, 0.92, 0.0), 0.14, 0.14, 0.72, c_stk, 8)
	# Streamlined vertical rudder blade
	_st_box(st, Vector3(0.0, -0.15, 0.22), Vector3(0.24, 1.85, 1.28), c_rud)
	_st_box(st, Vector3(0.0, -0.15, 0.90), Vector3(0.10, 1.82, 0.26), c_rud)
	var m := st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_rudder_mesh = m
	return m


static func _get_or_build_wheel_mesh() -> ArrayMesh:
	if _cached_wheel_mesh != null:
		return _cached_wheel_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rim  := Color(0.14, 0.16, 0.19)
	var c_brs  := Color(0.84, 0.68, 0.24)
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.06, 0.055, 0.10, c_brs, 10, Vector3(PI * 0.5, 0.0, 0.0))
	const SEG := 14
	var r := 0.26
	for i in range(SEG):
		var a0 := (float(i) / float(SEG)) * TAU
		var a1 := (float(i + 1) / float(SEG)) * TAU
		_st_strut(st, Vector3(cos(a0) * r, sin(a0) * r, 0.0), Vector3(cos(a1) * r, sin(a1) * r, 0.0), 0.022, c_rim)
	for sp in range(5):
		var sa := (float(sp) / 5.0) * TAU
		_st_strut(st, Vector3.ZERO, Vector3(cos(sa) * r, sin(sa) * r, 0.0), 0.015, c_brs)
	var m := st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_wheel_mesh = m
	return m


# ==============================================================================
# PROCEDURAL HIGH-RES LIVERY ATLAS (1024x1024 RGBA8, ZERO EXTERNAL BLOAT!)
# Renders: Slanted Navy + Orange-Red Stripes, Vietnam Coast Guard Shield Emblem,
# Bold "8002", "VIETNAM COAST GUARD", "CẢNH SÁT BIỂN VIỆT NAM",
# Twin Funnel Red-Gold Vietnam Flags, Helideck Circle + Yellow "H", Red Cross!
# ==============================================================================

static func _get_or_build_livery_texture() -> ImageTexture:
	if _cached_livery_tex != null:
		return _cached_livery_tex

	const W := 1024
	const H := 1024
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_navy   := Color(0.09, 0.18, 0.42, 1.0)
	var c_orange := Color(0.92, 0.33, 0.11, 1.0)
	var c_white  := Color(0.92, 0.93, 0.94, 1.0)
	var c_red    := Color(0.84, 0.11, 0.12, 1.0)
	var c_gold   := Color(0.98, 0.84, 0.12, 1.0)
	var c_yellow := Color(0.96, 0.80, 0.12, 1.0)

	# --------------------------------------------------------------------------
	# PATCH A (x: 0..512, y: 0..240): Slanted Dark-Navy + Wide Orange-Red Racing Stripes
	#   Order Left (aft) -> Right (bow): Thin Dark Navy -> White Gap -> Wide Orange-Red!
	#   Slant: top leans RIGHT (+X = toward bow -Z on Starboard; flipped U on Port leans bow -Z too!)
	# --------------------------------------------------------------------------
	for py in range(2, 238):
		var ty := float(py) / 240.0  # 0 = top, 1 = bottom
		var slant := (1.0 - ty) * 96.0 # leans smoothly forward toward bow!
		for px in range(2, 510):
			var fx := float(px) - slant
			if fx >= 36.0 and fx <= 104.0:
				img.set_pixel(px, py, c_navy)
			elif fx >= 134.0 and fx <= 386.0:
				img.set_pixel(px, py, c_orange)

	# --------------------------------------------------------------------------
	# PATCH B (x: 512..768, y: 0..240): Crisp Vietnam Coast Guard Shield Emblem!
	# --------------------------------------------------------------------------
	var scx := 640.0
	var scy := 118.0
	for py in range(18, 224):
		var dy := (float(py) - scy) / 88.0 # -1 top .. +1 bottom point
		var half_w := 68.0
		if dy > 0.15:
			var t := clampf((dy - 0.15) / 0.85, 0.0, 1.0)
			half_w = 68.0 * sqrt(maxf(0.0, 1.0 - t * t * 0.96))
		elif dy < -0.75:
			half_w = 68.0 * (1.0 - absf(dy + 0.75) * 0.25)
		for px in range(558, 722):
			var dx := absf(float(px) - scx)
			if dx <= half_w and dy >= -0.92 and dy <= 1.00:
				# Outer gold shield border -> dark navy shield body -> inner gold ring -> crimson core
				if dx > half_w - 7.0 or dy < -0.82 or dy > 0.90:
					img.set_pixel(px, py, c_gold)
				else:
					img.set_pixel(px, py, c_navy)
	# Inner red medallion & bright gold 5-pointed star + white anchor cross inside shield
	_img_fill_circle(img, scx, scy - 6.0, 34.0, c_gold)
	_img_fill_circle(img, scx, scy - 6.0, 28.0, c_red)
	_img_fill_star5(img, scx, scy - 6.0, 22.0, 8.6, c_gold)
	# Crossed stylized anchor/bar accent beneath medallion
	_img_thick_line(img, scx - 24.0, scy + 42.0, scx + 24.0, scy + 42.0, 4.5, c_gold)
	_img_thick_line(img, scx, scy + 24.0, scx, scy + 58.0, 4.5, c_gold)

	# --------------------------------------------------------------------------
	# PATCH C (x: 768..1024, y: 0..240): Bold Dark-Navy "8002" (clean side margins!)
	# --------------------------------------------------------------------------
	_img_draw_text_bold(img, "8002", 778.0, 44.0, 46.0, 150.0, 13.0, 16.5, c_navy)

	# --------------------------------------------------------------------------
	# PATCH D (x: 0..1024, y: 256..432): Bold Dark-Navy "VIETNAM COAST GUARD"
	# --------------------------------------------------------------------------
	_img_draw_text_bold(img, "VIETNAM COAST GUARD", 18.0, 280.0, 42.0, 120.0, 10.5, 13.5, c_navy)

	# --------------------------------------------------------------------------
	# PATCH E (x: 0..1024, y: 448..576): Bold Dark-Navy "CẢNH SÁT BIỂN VIỆT NAM"
	# --------------------------------------------------------------------------
	_img_draw_text_bold(img, "CẢNH SÁT BIỂN VIỆT NAM", 22.0, 476.0, 34.0, 76.0, 10.2, 10.2, c_navy)

	# --------------------------------------------------------------------------
	# PATCH F (x: 0..288, y: 592..784): Bright Red-Gold Vietnam National Flag (Funnel Livery!)
	# --------------------------------------------------------------------------
	for py in range(592, 784):
		for px in range(0, 288):
			img.set_pixel(px, py, c_red)
	_img_fill_star5(img, 144.0, 688.0, 56.0, 21.5, c_gold)

	# --------------------------------------------------------------------------
	# PATCH G (x: 320..736, y: 592..1008): Aft Helideck Aiming Circle + Bold Yellow "H"!
	# --------------------------------------------------------------------------
	var hcx := 528.0
	var hcy := 800.0
	# Outer crisp white perimeter ring & aiming circle
	_img_ring(img, hcx, hcy, 176.0, 194.0, c_white)
	# Subtle yellow inner warning ring
	_img_ring(img, hcx, hcy, 152.0, 162.0, c_yellow)
	# Giant bold yellow "H" centered cleanly inside the aiming circle!
	_img_fill_rect(img, hcx - 72.0, hcy - 96.0, hcx - 38.0, hcy + 96.0, c_yellow)
	_img_fill_rect(img, hcx + 38.0, hcy - 96.0, hcx + 72.0, hcy + 96.0, c_yellow)
	_img_fill_rect(img, hcx - 56.0, hcy - 18.0, hcx + 56.0, hcy + 18.0, c_yellow)
	# Four crisp white corner safety corner brackets around helideck pad
	for sx_b: float in [-1.0, 1.0]:
		for sy_b: float in [-1.0, 1.0]:
			var bx0 := hcx + sx_b * 196.0
			var by0 := hcy + sy_b * 196.0
			_img_thick_line(img, bx0, by0, bx0 - sx_b * 42.0, by0, 5.0, c_white)
			_img_thick_line(img, bx0, by0, bx0, by0 - sy_b * 42.0, 5.0, c_white)

	# --------------------------------------------------------------------------
	# PATCH H (x: 768..960, y: 592..784): Medbay Crisp Red Cross Emblem
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 780.0, 604.0, 948.0, 772.0, c_white)
	_img_fill_rect(img, 844.0, 628.0, 884.0, 748.0, c_red)
	_img_fill_rect(img, 804.0, 668.0, 924.0, 708.0, c_red)

	img.generate_mipmaps()
	_cached_livery_tex = ImageTexture.create_from_image(img)
	return _cached_livery_tex


# ==============================================================================
# PROCEDURAL TACTICAL SCREENS ATLAS (512x256, EMISSIVE BRIDGE / CIC / HELIOPS)
# ==============================================================================

static func _get_or_build_screens_texture() -> ImageTexture:
	if _cached_screens_tex != null:
		return _cached_screens_tex

	const W := 512
	const H := 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.04, 0.08, 0.13, 1.0))

	var c_bg_rad := Color(0.03, 0.11, 0.09, 1.0)
	var c_rad_g  := Color(0.18, 0.90, 0.45, 1.0)
	var c_rad_dk := Color(0.08, 0.36, 0.22, 1.0)
	var c_sea    := Color(0.06, 0.18, 0.34, 1.0)
	var c_grid   := Color(0.14, 0.36, 0.56, 1.0)
	var c_cyan   := Color(0.24, 0.86, 0.96, 1.0)
	var c_isl    := Color(0.32, 0.76, 0.36, 1.0)
	var c_amb    := Color(0.96, 0.74, 0.18, 1.0)
	var c_red    := Color(0.95, 0.26, 0.20, 1.0)

	# Q1 (0..170, 0..128): Marine PPI Radar
	_img_fill_rect(img, 0, 0, 170, 128, c_bg_rad)
	_img_ring(img, 85.0, 64.0, 52.0, 55.0, c_rad_dk)
	_img_ring(img, 85.0, 64.0, 34.0, 36.5, c_rad_dk)
	_img_ring(img, 85.0, 64.0, 16.0, 18.0, c_rad_dk)
	_img_thick_line(img, 30.0, 64.0, 140.0, 64.0, 1.2, c_rad_dk)
	_img_thick_line(img, 85.0, 10.0, 85.0, 118.0, 1.2, c_rad_dk)
	_img_thick_line(img, 85.0, 64.0, 124.0, 26.0, 2.2, c_rad_g)
	_img_fill_circle(img, 106.0, 44.0, 4.0, c_rad_g)
	_img_fill_circle(img, 62.0, 38.0, 3.2, c_amb)
	_img_fill_circle(img, 116.0, 86.0, 3.5, c_rad_g)

	# Q2 (170..340, 0..128): ECDIS Digital Nautical Chart
	_img_fill_rect(img, 170, 0, 340, 128, c_sea)
	for gx in range(190, 340, 30):
		_img_thick_line(img, float(gx), 4.0, float(gx), 124.0, 0.8, c_grid)
	for gy in range(20, 128, 28):
		_img_thick_line(img, 174.0, float(gy), 336.0, float(gy), 0.8, c_grid)
	_img_fill_circle(img, 248.0, 62.0, 14.0, c_isl)
	_img_fill_circle(img, 304.0, 88.0, 6.0, c_amb)
	_img_thick_line(img, 248.0, 62.0, 304.0, 88.0, 2.0, c_cyan)
	_img_thick_line(img, 200.0, 32.0, 248.0, 62.0, 2.0, c_cyan)

	# Q3 (340..512, 0..128): Systems / Water-Cannon / 23mm Status Telemetry
	_img_fill_rect(img, 340, 0, 512, 128, Color(0.05, 0.09, 0.14, 1.0))
	_img_fill_rect(img, 354, 18, 496, 32, c_rad_g)
	_img_fill_rect(img, 354, 42, 474, 56, c_cyan)
	_img_fill_rect(img, 354, 66, 488, 80, c_amb)
	_img_fill_rect(img, 354, 90, 442, 104, c_red)

	# Bottom Left (0..256, 128..256): CIC East Sea Tactical Sandtable Chart
	_img_fill_rect(img, 0, 128, 256, 256, c_sea)
	for gx in range(24, 256, 32):
		_img_thick_line(img, float(gx), 132.0, float(gx), 252.0, 0.9, c_grid)
	for gy in range(152, 256, 28):
		_img_thick_line(img, 4.0, float(gy), 252.0, float(gy), 0.9, c_grid)
	_img_fill_circle(img, 124.0, 192.0, 20.0, c_isl)
	_img_ring(img, 124.0, 192.0, 40.0, 42.5, c_cyan)
	_img_fill_circle(img, 196.0, 224.0, 7.0, c_amb)
	_img_fill_circle(img, 58.0, 166.0, 6.0, c_red)
	_img_thick_line(img, 124.0, 192.0, 196.0, 224.0, 2.2, c_amb)
	_img_thick_line(img, 124.0, 192.0, 58.0, 166.0, 2.2, c_red)

	# Bottom Right (256..512, 128..256): HeliOps SAR Flight-Deck Monitor
	_img_fill_rect(img, 256, 128, 512, 256, Color(0.04, 0.10, 0.14, 1.0))
	_img_ring(img, 336.0, 192.0, 38.0, 42.0, c_cyan)
	_img_fill_rect(img, 318, 166, 326, 218, c_amb)
	_img_fill_rect(img, 346, 166, 354, 218, c_amb)
	_img_fill_rect(img, 324, 188, 348, 196, c_amb)
	# Status bars on right half of HeliOps display
	_img_fill_rect(img, 402, 150, 496, 166, c_rad_g)
	_img_fill_rect(img, 402, 178, 482, 194, c_cyan)
	_img_fill_rect(img, 402, 206, 490, 222, c_amb)

	img.generate_mipmaps()
	_cached_screens_tex = ImageTexture.create_from_image(img)
	return _cached_screens_tex


# ==============================================================================
# 2D CPU VECTOR / BOLD TYPOGRAPHY RASTERIZER FOR CRISP PROCEDURAL DECALS
# ==============================================================================

static func _img_blend(img: Image, x: int, y: int, col: Color, cov: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var a := clampf(col.a * cov, 0.0, 1.0)
	if a <= 0.005:
		return
	if a >= 0.995:
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		return
	var dst := img.get_pixel(x, y)
	var out_a := a + dst.a * (1.0 - a)
	if out_a <= 0.001:
		return
	var r := (col.r * a + dst.r * dst.a * (1.0 - a)) / out_a
	var g := (col.g * a + dst.g * dst.a * (1.0 - a)) / out_a
	var b := (col.b * a + dst.b * dst.a * (1.0 - a)) / out_a
	img.set_pixel(x, y, Color(r, g, b, out_a))


static func _img_fill_rect(img: Image, x0: float, y0: float, x1: float, y1: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(minf(x0, x1))))
	var iy0 := maxi(0, int(floorf(minf(y0, y1))))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(x0, x1))))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(y0, y1))))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			img.set_pixel(x, y, col)


static func _img_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r - 1.5)))
	var iy0 := maxi(0, int(floorf(cy - r - 1.5)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r + 1.5)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r + 1.5)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			var d := Vector2(float(x) - cx, float(y) - cy).length()
			var cov := clampf(r + 0.7 - d, 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_ring(img: Image, cx: float, cy: float, r_in: float, r_out: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r_out - 1.5)))
	var iy0 := maxi(0, int(floorf(cy - r_out - 1.5)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r_out + 1.5)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r_out + 1.5)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			var d := Vector2(float(x) - cx, float(y) - cy).length()
			var cov := clampf(minf(d - (r_in - 0.6), (r_out + 0.6) - d), 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var a := Vector2(x0, y0)
	var b := Vector2(x1, y1)
	var ab := b - a
	var len_sq := maxf(ab.length_squared(), 0.0001)
	var pad := half_t + 1.5
	var ix0 := maxi(0, int(floorf(minf(x0, x1) - pad)))
	var iy0 := maxi(0, int(floorf(minf(y0, y1) - pad)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(x0, x1) + pad)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(y0, y1) + pad)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			var p := Vector2(float(x), float(y))
			var t := clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			var d := (p - (a + ab * t)).length()
			var cov := clampf(half_t + 0.6 - d, 0.0, 1.0)
			if cov > 0.0:
				_img_blend(img, x, y, col, cov)


static func _img_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly: PackedVector2Array = []
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
		var r := r_outer if (i % 2 == 0) else r_inner
		poly.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	var ix0 := maxi(0, int(floorf(cx - r_outer - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r_outer - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r_outer + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r_outer + 1.0)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


## Crisp bold vector stencil font supporting A-Z, 0-9, and Vietnamese Coast Guard diacritics (Ả, Á, Ể, Ệ)!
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
			cx += char_w * 0.56
			continue
		var base_ch := ch
		var accent := ""
		match ch:
			"Ả":
				base_ch = "A"; accent = "hook"
			"Á":
				base_ch = "A"; accent = "acute"
			"Ể":
				base_ch = "E"; accent = "circ_hook"
			"Ệ":
				base_ch = "E"; accent = "circ_dot"
		var w := char_w * (0.36 if base_ch == "I" else 1.0)
		_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)
		if not accent.is_empty():
			var mx := cx + w * 0.5
			var ah := char_h * 0.16
			if accent == "acute":
				_img_thick_line(img, mx - w * 0.12, start_y - ah * 0.45, mx + w * 0.22, start_y - ah * 1.45, ht * 0.72, col)
			elif accent == "hook":
				_img_thick_line(img, mx - w * 0.12, start_y - ah * 1.20, mx + w * 0.14, start_y - ah * 1.35, ht * 0.65, col)
				_img_thick_line(img, mx + w * 0.14, start_y - ah * 1.35, mx + w * 0.04, start_y - ah * 0.45, ht * 0.65, col)
			elif accent == "circ_hook" or accent == "circ_dot":
				_img_thick_line(img, mx - w * 0.24, start_y - ah * 0.30, mx, start_y - ah * 1.05, ht * 0.68, col)
				_img_thick_line(img, mx, start_y - ah * 1.05, mx + w * 0.24, start_y - ah * 0.30, ht * 0.68, col)
				if accent == "circ_hook":
					# Crisp Vietnamese hoi (question-hook) above right shoulder of circumflex
					_img_thick_line(img, mx + w * 0.14, start_y - ah * 1.80, mx + w * 0.38, start_y - ah * 1.92, ht * 0.56, col)
					_img_thick_line(img, mx + w * 0.38, start_y - ah * 1.92, mx + w * 0.34, start_y - ah * 1.25, ht * 0.56, col)
					_img_thick_line(img, mx + w * 0.34, start_y - ah * 1.25, mx + w * 0.22, start_y - ah * 1.05, ht * 0.52, col)
				else:
					_img_fill_circle(img, mx, start_y + char_h + ah * 0.78, ht * 0.85, col)
		cx += w + gap


static func _draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	# Normalized 0..1 coordinates inside character cell -> exact pixel strokes
	var segs: Array[Array] = []
	match ch:
		"0":
			segs = [[0.15, 0.0, 0.85, 0.0], [0.85, 0.0, 1.0, 0.16], [1.0, 0.16, 1.0, 0.84], [1.0, 0.84, 0.85, 1.0],
				[0.85, 1.0, 0.15, 1.0], [0.15, 1.0, 0.0, 0.84], [0.0, 0.84, 0.0, 0.16], [0.0, 0.16, 0.15, 0.0]]
		"2":
			segs = [[0.04, 0.20, 0.20, 0.0], [0.20, 0.0, 0.82, 0.0], [0.82, 0.0, 1.0, 0.18], [1.0, 0.18, 1.0, 0.36],
				[1.0, 0.36, 0.0, 1.0], [0.0, 1.0, 1.0, 1.0]]
		"8":
			segs = [[0.16, 0.0, 0.84, 0.0], [0.84, 0.0, 0.96, 0.14], [0.96, 0.14, 0.96, 0.36], [0.96, 0.36, 0.82, 0.48],
				[0.82, 0.48, 0.18, 0.48], [0.18, 0.48, 0.04, 0.36], [0.04, 0.36, 0.04, 0.14], [0.04, 0.14, 0.16, 0.0],
				[0.18, 0.48, 0.0, 0.62], [0.0, 0.62, 0.0, 0.85], [0.0, 0.85, 0.16, 1.0], [0.16, 1.0, 0.84, 1.0],
				[0.84, 1.0, 1.0, 0.85], [1.0, 0.85, 1.0, 0.62], [1.0, 0.62, 0.82, 0.48]]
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
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52],
				[1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.5, 0.0, 0.5, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.68], [0.50, 0.68, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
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
	for sg in segs:
		_img_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)


# ==============================================================================
# SURFACETOOL GEOMETRY PRIMITIVES (STRICT CW GODOT FRONT-FACE WINDING!)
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


static func _st_uv_quad(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2
) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box_xf(st: SurfaceTool, xf: Transform3D, local_center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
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


static func _st_sphere(st: SurfaceTool, center: Vector3, radius: float, col: Color, segs: int = 10, rings: int = 6) -> void:
	for ri in range(rings):
		var p0 := -PI * 0.5 + (float(ri) / float(rings)) * PI
		var p1 := -PI * 0.5 + (float(ri + 1) / float(rings)) * PI
		var y0 := sin(p0) * radius; var r0 := cos(p0) * radius
		var y1 := sin(p1) * radius; var r1 := cos(p1) * radius
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var v00 := center + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var v10 := center + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var v11 := center + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var v01 := center + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			_st_quad(st, v10, v11, v01, v00, col)


static func _st_strut(st: SurfaceTool, a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var diff := b - a
	var seg_len := diff.length()
	if seg_len < 0.005:
		return
	var dir := diff / seg_len
	var up_ref := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
	var x_ax := up_ref.cross(dir).normalized() * half_w
	var z_ax := dir.cross(x_ax).normalized() * half_w
	var a0 := a - x_ax - z_ax; var a1 := a + x_ax - z_ax; var a2 := a + x_ax + z_ax; var a3 := a - x_ax + z_ax
	var b0 := b - x_ax - z_ax; var b1 := b + x_ax - z_ax; var b2 := b + x_ax + z_ax; var b3 := b - x_ax + z_ax
	_st_quad(st, a0, b0, b1, a1, col)
	_st_quad(st, a1, b1, b2, a2, col)
	_st_quad(st, a2, b2, b3, a3, col)
	_st_quad(st, a3, b3, b0, a0, col)
