extends RefCounted
class_name CSB8002ModelBuilder

## V5.0 Wave 3 — Photoreal Vietnam Coast Guard CSB 8002 (Damen OPV 9014 / DN-2000) Procedural Builder
## Specifications: Length 80.0m (bow -Z = -40.0, stern +Z = +40.0), Beam 12.5m (half-beam 6.25m), Draft -3.40m.
## Exterior Architecture (authentic DN-2000 / Damen OPV 9014):
## - Smooth curved 20-station lofted hull w/ concave flared bow, protruding bulbous bow, fluid chine & sheer lines,
##   continuous flared bow bulwark w/ internal stiffeners, hawsepipes + 2 Hall bower anchors, crisp black boot-top,
##   red-oxide underwater hull, matte naval white topsides.
## - High-res conformal livery atlas (1 DC): bold diagonal Navy + Orange-Red Coast Guard stripes w/ shield emblem,
##   crisp "CSB 8002" bow & transom hull markings, "VIETNAM COAST GUARD", "CẢNH SÁT BIỂN VIỆT NAM",
##   prominent Red-Gold Vietnamese national flags on twin outboard-angled aerodynamic funnels, crisp Helideck "H".
## - Aerodynamic 2-tier sloped forward superstructure + intermediate Deck 2 tier (Y=8.34..11.36m),
##   raised 360-deg reverse-raked anti-glare panoramic glass bridge (floor Y=11.40m, glass 12.48..13.92m, roof 14.08..14.40m)
##   w/ slim mullions & 4 wipers, cantilevered bridge wings w/ control pedestals & emissive red/green nav lights,
##   2-tier exterior deck railings, iconic 3-tier Damen slim lattice radar mast w/ 2 rotating X/S-band scanners,
##   2 white SATCOM radomes, whip antennas, lowered twin outboard-angled funnels (casing 12.15m / exhaust 12.85m),
##   open boat bays w/ sculpted orange RHIBs & davit cranes, sharper twin 23mm turrets, twin red bridge-roof fire monitors,
##   and angled helideck safety perimeter netting.
## - Compartment 1 Authentic Damen Integrated Bridge System (IBS) Interior:
##   U-shaped steel grey-blue wraparound bridge console w/ 6 distinct crisp procedural ImageTexture displays
##   (ECDIS Truong Sa, Surface Radar PPI, Twin MTU Engines & Props, Bow/Helideck CCTV, Fire & Water Cannon, Meteo/Wind),
##   Overhead Bridge Console (SPD/HDG/RUD/WND), animated helm wheel + twin animated EOT throttle levers (eot_lever_l/r),
##   emissive backlit LED indicator strips, VHF radio handset & intercom, Paper Chart Table w/ East Sea chart,
##   parallel ruler, brass dividers & compact hooded chart lamp, compact aft flight-deck/heli-ops console desk (Y<=12.44m),
##   2 leather captain/watch-officer chairs, binoculars on window sill, and SOLAS lifebuoy + spare lifejacket locker.
## - Seamless 3-Compartment Walkable Interior w/ 2-Flight Staircase preserved:
##   Bridge (Y=11.40) <-> Flight 2 <-> Deck 2 Landing (Y=8.40) <-> Flight 1 <-> CIC (Y=5.20) <-> Lounge/Medbay (Y=5.20) <-> Helideck (Y=4.60)
##   + Side Boarding Galleries (Y=4.65) aligned to Finger Pier 3 East!
## - Metal iOS 60 FPS Guardrails: ~13-16 active Draw Calls, cast_shadow = OFF, matte PBR (roughness 0.72-0.84,
##   metallic_specular 0.18-0.24), max 2 short-range interior OmniLight3Ds (OFF when outside), zero emojis.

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
static var _cached_turret76_cupola_mesh: ArrayMesh = null
static var _cached_turret76_barrel_mesh: ArrayMesh = null
static var _cached_port_davit_arm_mesh: ArrayMesh = null
static var _cached_port_davit_cable_mesh: ArrayMesh = null
static var _cached_water_cannon_mesh: ArrayMesh = null
static var _cached_radar_mesh: ArrayMesh = null
static var _cached_prop_mesh: ArrayMesh = null
static var _cached_rudder_mesh: ArrayMesh = null
static var _cached_wheel_mesh: ArrayMesh = null
static var _cached_eot_lever_mesh: ArrayMesh = null
static var _cached_occluder: ArrayOccluder3D = null

static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_interior_mat: StandardMaterial3D = null
static var _cached_glass_mat: StandardMaterial3D = null
static var _cached_livery_mat: StandardMaterial3D = null
static var _cached_screens_mat: StandardMaterial3D = null
static var _cached_emissive_mat: StandardMaterial3D = null
static var _cached_metal_mat: StandardMaterial3D = null
static var _cached_turret76_mat: StandardMaterial3D = null
static var _cached_bronze_mat: StandardMaterial3D = null
static var _cached_rope_mat: StandardMaterial3D = null
static var _cached_wand_mat: StandardMaterial3D = null
static var _cached_livery_tex: ImageTexture = null
static var _cached_screens_tex: ImageTexture = null


# ==============================================================================
# SHARED MATTE PBR MATERIALS & PROCEDURAL ATLASES (Metal iOS 60 FPS)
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
	var nrm: Texture2D = WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.24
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
	m.roughness = 0.80
	m.metallic = 0.06
	m.metallic_specular = 0.19
	_cached_interior_mat = m
	return m


static func _get_glass_mat() -> StandardMaterial3D:
	if _cached_glass_mat != null:
		return _cached_glass_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.24, 0.42, 0.52, 0.20)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 1
	m.roughness = 0.14
	m.metallic = 0.10
	m.metallic_specular = 0.42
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
	var tex: ImageTexture = _get_or_build_screens_texture()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.06, 1.08, 1.10)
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
	m.roughness = 0.73
	m.metallic = 0.16
	m.metallic_specular = 0.23
	_cached_metal_mat = m
	return m


static func _get_turret76_mat() -> StandardMaterial3D:
	if _cached_turret76_mat != null:
		return _cached_turret76_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.76
	m.metallic = 0.14
	m.metallic_specular = 0.20
	_cached_turret76_mat = m
	return m


static func _get_bronze_mat() -> StandardMaterial3D:
	if _cached_bronze_mat != null:
		return _cached_bronze_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.72
	m.metallic = 0.45
	m.metallic_specular = 0.24
	_cached_bronze_mat = m
	return m


static func _get_rope_mat() -> StandardMaterial3D:
	if _cached_rope_mat != null:
		return _cached_rope_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.70, 0.64, 0.50)
	m.roughness = 0.84
	m.metallic_specular = 0.18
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
	m.roughness = 0.74
	m.metallic_specular = 0.20
	_cached_wand_mat = m
	return m


# ==============================================================================
# PUBLIC API 1: BUILD COMPLETE CSB 8002 VESSEL + DAMEN IBS BRIDGE + 5-ROOM INTERIOR
# ==============================================================================

static func build_csb8002_model(parent: Node3D) -> Dictionary:
	return build_vessel(parent)


static func build_vessel(parent: Node3D) -> Dictionary:
	var model_root := Node3D.new()
	model_root.name = "CSB8002_ModelRoot"
	model_root.set_meta("no_batch", true)
	parent.add_child(model_root)

	# 1. Main Exterior Curved Damen Hull, Bulbous Bow, 2-Tier Superstructure, 3-Tier Mast, Angled Funnels & Boat Bays (1 DC)
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "CSB_ExteriorHull"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 2600.0
	hull_mi.visibility_range_end_margin = 180.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	model_root.add_child(hull_mi)

	# 2. High-Res Conformal Coast Guard Livery, "CSB 8002", Funnel Flags & Helideck H (1 DC)
	var livery_mi := MeshInstance3D.new()
	livery_mi.name = "CSB_LiveryAndHelideckDecals"
	livery_mi.mesh = _get_or_build_livery_mesh()
	livery_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	livery_mi.visibility_range_end = 1400.0
	model_root.add_child(livery_mi)

	# 3. Seamless Interior Split:
	#    - Bridge IBS Interior stays on model_root (visible through 360-deg panoramic glass, culled >75m)
	#    - BridgeControlsGroup (IBS screens, animated helm wheel & twin EOT levers) toggled for bridge views -> 0 DC exterior!
	#    - LowerInteriorGroup (5 rooms: CIC, Rest, Mess, Logistics, Engine + Flight 0 & Flight 1 stairs = 3 DC + 2 existing NPCs)
	#      starts HIDDEN and turns visible ONLY when _is_controlling and _is_walking_onboard!
	var interior_mi := MeshInstance3D.new()
	interior_mi.name = "CSB_BridgeInterior"
	interior_mi.mesh = _get_or_build_interior_mesh()
	interior_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	interior_mi.visibility_range_end = 58.0
	model_root.add_child(interior_mi)

	# 3B. Hardware OccluderInstance3D (strict CW outward ArrayOccluder3D for hull, superstructure & enclosed bulkheads)
	var occluder_inst := OccluderInstance3D.new()
	occluder_inst.name = "CSB8002Occluder"
	occluder_inst.occluder = _get_or_build_occluder()
	model_root.add_child(occluder_inst)

	var bridge_controls_group := Node3D.new()
	bridge_controls_group.name = "BridgeControlsGroup"
	bridge_controls_group.visible = false
	model_root.add_child(bridge_controls_group)

	var lower_interior_group := Node3D.new()
	lower_interior_group.name = "LowerInteriorGroup"
	lower_interior_group.visible = false
	model_root.add_child(lower_interior_group)

	var lower_int_mi := MeshInstance3D.new()
	lower_int_mi.name = "CSB_LowerInterior"
	lower_int_mi.mesh = _get_or_build_lower_interior_mesh()
	lower_int_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_interior_group.add_child(lower_int_mi)

	# 4. Panoramic 360-deg Reverse-Raked Anti-Glare Bridge Glass & Porthole Windows (1 DC, no_batch protected)
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "CSB_BridgeAndPortholeGlass"
	glass_mi.set_meta("no_batch", true)
	glass_mi.mesh = _get_or_build_glass_mesh()
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_mi.visibility_range_end = 550.0
	model_root.add_child(glass_mi)

	# 5. Glowing Damen IBS Bridge Displays (6 MFD + Dual Radar + Overhead Console + Paper Chart = 1 DC) & Lower CIC/ECR Screens
	var screens_mi := MeshInstance3D.new()
	screens_mi.name = "CSB_BridgeScreens"
	screens_mi.mesh = _get_or_build_screens_mesh()
	screens_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	screens_mi.visibility_range_end = 55.0
	bridge_controls_group.add_child(screens_mi)

	var lower_screens_mi := MeshInstance3D.new()
	lower_screens_mi.name = "CSB_LowerTacticalScreens"
	lower_screens_mi.mesh = _get_or_build_lower_screens_mesh()
	lower_screens_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_interior_group.add_child(lower_screens_mi)

	# 6. Emissive Navigation Lights, Bridge IBS LED Indicator Strips, Davit Box LEDs & Chart Lamp (1 DC, 0 dynamic lights)
	var emissive_mi := MeshInstance3D.new()
	emissive_mi.name = "CSB_EmissiveLights"
	emissive_mi.mesh = _get_or_build_emissive_mesh()
	emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emissive_mi.visibility_range_end = 680.0
	model_root.add_child(emissive_mi)

	var lower_emissive_mi := MeshInstance3D.new()
	lower_emissive_mi.name = "CSB_LowerCeilingLEDs"
	lower_emissive_mi.mesh = _get_or_build_lower_emissive_mesh()
	lower_emissive_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lower_interior_group.add_child(lower_emissive_mi)

	# 7. Waving Vietnam National Flag atop 3-Tier Damen Lattice Radar Mast (+3.00m raised with Bridge/Mast, 1 DC)
	var flag: MeshInstance3D = WorldBuilderUtils.add_vietnam_flag(model_root, Vector3(0.0, 24.85, -3.55), 2.30, 1.54, false)
	flag.name = "CSB_MastVietnamFlag"
	flag.rotation.y = -PI * 0.5
	flag.visibility_range_end = 480.0

	# 8A. Bow 76mm Stealth Naval Gun Turret at (0.0, 5.88, -26.20) (+2 DC total: Cupola + 4.1m Recoiling Barrel)
	var t76: Dictionary = _spawn_76mm_turret(model_root, Vector3(0.0, 5.88, -26.20))

	# 8B. Twin Rotating 23mm Naval Autocannon Turrets (Forward of Bridge at x = +-3.20, y = 6.50, z = -15.50)
	var tl: Dictionary = _spawn_23mm_turret(model_root, "TurretLeft", Vector3(-3.20, 6.50, -15.50))
	var tr: Dictionary = _spawn_23mm_turret(model_root, "TurretRight", Vector3( 3.20, 6.50, -15.50))

	# 8C. Port Side Articulated Davit Crane (z = 5.4..11.0, Wave 3 RHIB ready, 2.50m+ clear walking headroom underneath!)
	var pd: Dictionary = _spawn_port_davit_crane(model_root)

	# 9. Twin Red Fire-Fighting Water Cannons (Monitors) atop Raised Bridge Roof (x = +-2.80, y = 14.55, z = -7.60)
	var wcl: Dictionary = _spawn_water_cannon(model_root, "WaterCannonL", Vector3(-2.80, 14.55, -7.60))
	var wcr: Dictionary = _spawn_water_cannon(model_root, "WaterCannonR", Vector3( 2.80, 14.55, -7.60))

	# 10. Two Rotating Horizontal X/S-Band Radar Scanners atop Raised 3-Tier Damen Lattice Mast (+3.00m)
	var radars: Array[Node3D] = []
	var radar_positions: Array[Array] = [
		["RadarLower_XBand", Vector3(0.0, 18.65, -6.05), 0.90],
		["RadarUpper_SBand", Vector3(0.0, 22.25, -5.20), 1.15],
	]
	for rp: Array in radar_positions:
		var r_piv := Node3D.new()
		r_piv.name = str(rp[0])
		r_piv.position = rp[1] as Vector3
		var r_sc: float = float(rp[2])
		r_piv.scale = Vector3(r_sc, 1.0, r_sc)
		model_root.add_child(r_piv)
		var r_mi := MeshInstance3D.new()
		r_mi.name = "%s_Mesh" % str(rp[0])
		r_mi.mesh = _get_or_build_radar_mesh()
		r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r_mi.visibility_range_end = 560.0
		r_piv.add_child(r_mi)
		radars.append(r_piv)

	# 11. Twin Underwater Bronze Propellers & Twin Rudders beneath Stern (culled when moored/walking/far -> 0 DC)
	var underwater_drive_group := Node3D.new()
	underwater_drive_group.name = "UnderwaterDriveGroup"
	underwater_drive_group.visible = false
	model_root.add_child(underwater_drive_group)

	var propellers: Array[Node3D] = []
	var rudders: Array[Node3D] = []
	for side_idx: int in range(2):
		var sx: float = -2.55 if side_idx == 0 else 2.55
		var tag: String = "Port" if side_idx == 0 else "Stbd"

		var p_piv := Node3D.new()
		p_piv.name = "Propeller_%s" % tag
		p_piv.position = Vector3(sx, -2.22, 34.55)
		underwater_drive_group.add_child(p_piv)
		var p_mi := MeshInstance3D.new()
		p_mi.name = "PropellerMesh_%s" % tag
		p_mi.mesh = _get_or_build_prop_mesh()
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p_mi.visibility_range_end = 95.0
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
		rud_mi.visibility_range_end = 95.0
		rud_piv.add_child(rud_mi)
		rudders.append(rud_piv)

	# 12A. Animated Bridge Electronic Steering Wheel Pivot (inside BridgeControlsGroup)
	var helm_wheel := Node3D.new()
	helm_wheel.name = "BridgeHelmWheel"
	helm_wheel.position = Vector3(0.0, 12.38, -7.36)
	helm_wheel.rotation.x = 0.38
	bridge_controls_group.add_child(helm_wheel)
	var wheel_mi := MeshInstance3D.new()
	wheel_mi.name = "BridgeHelmWheelMesh"
	wheel_mi.mesh = _get_or_build_wheel_mesh()
	wheel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel_mi.visibility_range_end = 45.0
	helm_wheel.add_child(wheel_mi)

	# 12B. Animated Twin EOT Throttle Levers (Port & Starboard MTU Engines, inside BridgeControlsGroup)
	var eot_lever_l := Node3D.new()
	eot_lever_l.name = "BridgeEOTLeverL"
	eot_lever_l.position = Vector3(0.51, 12.52, -7.56)
	bridge_controls_group.add_child(eot_lever_l)
	var eot_mi_l := MeshInstance3D.new()
	eot_mi_l.name = "BridgeEOTLeverMeshL"
	eot_mi_l.mesh = _get_or_build_eot_lever_mesh()
	eot_mi_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eot_mi_l.visibility_range_end = 45.0
	eot_lever_l.add_child(eot_mi_l)

	var eot_lever_r := Node3D.new()
	eot_lever_r.name = "BridgeEOTLeverR"
	eot_lever_r.position = Vector3(0.65, 12.52, -7.56)
	bridge_controls_group.add_child(eot_lever_r)
	var eot_mi_r := MeshInstance3D.new()
	eot_mi_r.name = "BridgeEOTLeverMeshR"
	eot_mi_r.mesh = _get_or_build_eot_lever_mesh()
	eot_mi_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eot_mi_r.visibility_range_end = 45.0
	eot_lever_r.add_child(eot_mi_r)

	# 13. Max 2 Short-Range Interior OmniLight3Ds (shadow_enabled = false, strictly OFF when outside or _cam_mode == 0!)
	var interior_lights: Array[OmniLight3D] = []
	var light_specs: Array[Array] = [
		["BridgeInteriorLight", Vector3(0.0, 13.65, -5.20), Color(0.95, 0.97, 1.0), 1.25, model_root],
		["CICLoungeInteriorLight", Vector3(0.0, 7.65, 5.80), Color(0.94, 0.97, 1.0), 1.40, lower_interior_group],
	]
	for ls: Array in light_specs:
		var omni := OmniLight3D.new()
		omni.name = str(ls[0])
		omni.position = ls[1] as Vector3
		omni.light_color = ls[2] as Color
		omni.light_energy = float(ls[3])
		omni.omni_range = 13.5
		omni.omni_attenuation = 1.45
		omni.shadow_enabled = false
		omni.visible = false
		(ls[4] as Node3D).add_child(omni)
		interior_lights.append(omni)

	# 14. Existing 5 Animated Vietnam Coast Guard Crew NPCs (3 deck + 2 lower interior, ZERO new HumanoidRig NPCs!)
	var deck_crew_group := Node3D.new()
	deck_crew_group.name = "DeckCrewGroup"
	deck_crew_group.visible = false
	model_root.add_child(deck_crew_group)
	var crew_rigs: Array[Dictionary] = _spawn_coast_guard_crew(deck_crew_group, lower_interior_group)

	# 15. Solid Layer-1 Exterior Hull Collider matching main deck Y = 4.65m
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

	# 16. Seamless 5-Room Interior + 360-Deg Exterior Perimeter Deck Walk Zones, 3-Flight Stairs & Blockers
	var walk_zones: Array[Dictionary] = [
		# Comp 1 Raised 360-deg Panoramic Damen IBS Bridge (Y=11.40, split cleanly around SE Flight 2 stairwell x in [1.74..3.26], z in [-5.55..-2.15])
		{"id": "bridge_main_port",     "min_x": -4.05, "max_x":  1.70, "min_z": -6.85, "max_z": -2.05, "floor_y": 11.40},
		{"id": "bridge_main_fwd",      "min_x":  1.65, "max_x":  4.05, "min_z": -6.85, "max_z": -5.50, "floor_y": 11.40},
		{"id": "bridge_main_stbd",     "min_x":  3.30, "max_x":  4.05, "min_z": -5.55, "max_z": -2.05, "floor_y": 11.40},
		{"id": "bridge_wing_port",     "min_x": -6.15, "max_x": -4.45, "min_z": -7.15, "max_z": -3.75, "floor_y": 11.40},
		{"id": "bridge_wing_stbd",     "min_x":  4.45, "max_x":  6.15, "min_z": -7.15, "max_z": -3.75, "floor_y": 11.40},
		{"id": "bridge_door_port",     "min_x": -4.55, "max_x": -3.95, "min_z": -6.25, "max_z": -4.55, "floor_y": 11.40},
		{"id": "bridge_door_stbd",     "min_x":  3.95, "max_x":  4.55, "min_z": -6.25, "max_z": -4.55, "floor_y": 11.40},
		# Intermediate Deck 2 Stairwell Landing connecting Flight 1 (5.20->8.40) and Flight 2 (8.40->11.40)
		{"id": "deck2_landing",        "min_x":  1.75, "max_x":  4.15, "min_z": -3.40, "max_z": -2.15, "floor_y": 8.40},
		# Room 1: Phong CIC (Y=5.20, x in [-4.15..+4.15], z in [-5.00..+6.00]), split cleanly around Flight 0 & Flight 1!
		{"id": "cic_fwd",              "min_x": -4.12, "max_x":  4.12, "min_z": -4.90, "max_z": -2.15, "floor_y": 5.20},
		{"id": "cic_mid_center",       "min_x": -2.18, "max_x":  1.88, "min_z": -2.35, "max_z":  1.55, "floor_y": 5.20},
		{"id": "cic_aft",              "min_x": -4.12, "max_x":  4.12, "min_z":  1.42, "max_z":  5.92, "floor_y": 5.20},
		# Port & Starboard exterior side-corridor doorways into CIC (Y=4.65 <-> 4.92 <-> 5.20)
		{"id": "port_cic_door",        "min_x": -4.60, "max_x": -4.05, "min_z":  2.15, "max_z":  3.65, "floor_y": 4.92},
		{"id": "stbd_cic_door",        "min_x":  4.05, "max_x":  4.60, "min_z":  2.15, "max_z":  3.65, "floor_y": 4.92},
		# Central corridor (x in [-1.05..+1.05]) connecting CIC <-> Room 2 Phong Nghi & Room 3 Phong An <-> Aft Helideck
		{"id": "door_cic_corridor",    "min_x": -1.02, "max_x":  1.02, "min_z":  5.82, "max_z":  6.25, "floor_y": 5.20},
		{"id": "center_corridor",      "min_x": -0.96, "max_x":  0.96, "min_z":  6.15, "max_z": 16.05, "floor_y": 5.20},
		# Room 2: Phong Nghi (Port Y=5.20, x in [-4.15..-1.05], z in [+6.15..+16.05], doorway z = 9.5..11.2)
		{"id": "door_rest_room",       "min_x": -1.20, "max_x": -0.88, "min_z":  9.55, "max_z": 11.15, "floor_y": 5.20},
		{"id": "rest_room",            "min_x": -4.10, "max_x": -1.12, "min_z":  6.22, "max_z": 15.95, "floor_y": 5.20},
		# Room 3: Phong An (Stbd Y=5.20, x in [+1.05..+4.15], z in [+6.15..+16.05], doorway z = 9.5..11.2)
		{"id": "door_mess_room",       "min_x":  0.88, "max_x":  1.20, "min_z":  9.55, "max_z": 11.15, "floor_y": 5.20},
		{"id": "mess_room",            "min_x":  1.12, "max_x":  4.10, "min_z":  6.22, "max_z": 15.95, "floor_y": 5.20},
		# Room 4: Phong Hau Can (Lower Deck Y=1.90, x in [-4.75..+4.75], z in [-9.00..+3.50])
		{"id": "logistics_room",       "min_x": -4.65, "max_x":  4.65, "min_z": -8.85, "max_z":  3.48, "floor_y": 1.90},
		{"id": "door_logistics_engine","min_x": -0.92, "max_x":  0.92, "min_z":  3.35, "max_z":  3.85, "floor_y": 1.90},
		# Room 5: Phong May (Lower Deck Y=1.90, x in [-4.75..+4.75], z in [+3.75..+16.80])
		{"id": "engine_room",          "min_x": -4.65, "max_x":  4.65, "min_z":  3.78, "max_z": 16.65, "floor_y": 1.90},
		# Unobstructed 360-Deg Exterior Perimeter Walkway: Bow/76mm <-> Port Walkway <-> Aft Helideck <-> Stbd Walkway <-> Bow!
		{"id": "bow_foredeck_tip",     "min_z": -36.80, "max_z": -32.50, "x_half_z_min": 1.50, "x_half_z_max": 3.65, "y_z_min": 6.40, "y_z_max": 6.16},
		{"id": "bow_foredeck_mid",     "min_z": -32.70, "max_z": -24.80, "x_half_z_min": 3.65, "x_half_z_max": 5.25, "y_z_min": 6.16, "y_z_max": 5.74},
		{"id": "bow_foredeck_aft",     "min_z": -25.00, "max_z": -21.40, "x_half_z_min": 5.25, "x_half_z_max": 5.68, "y_z_min": 5.74, "y_z_max": 5.55},
		{"id": "port_walkway_fwd",     "min_x": -5.78, "max_x": -4.50, "min_z": -21.80, "max_z": -12.00, "y_z_min": 5.57, "y_z_max": 4.95},
		{"id": "stbd_walkway_fwd",     "min_x":  4.50, "max_x":  5.78, "min_z": -21.80, "max_z": -12.00, "y_z_min": 5.57, "y_z_max": 4.95},
		{"id": "port_walkway_ramp",    "min_x": -5.98, "max_x": -4.50, "min_z": -12.20, "max_z":  -4.60, "y_z_min": 4.96, "y_z_max": 4.65},
		{"id": "stbd_walkway_ramp",    "min_x":  4.50, "max_x":  5.98, "min_z": -12.20, "max_z":  -4.60, "y_z_min": 4.96, "y_z_max": 4.65},
		{"id": "port_walkway_mid",     "min_x": -5.98, "max_x": -4.50, "min_z":  -4.80, "max_z":  19.30, "floor_y": 4.65},
		{"id": "stbd_walkway_mid",     "min_x":  4.50, "max_x":  5.98, "min_z":  -4.80, "max_z":  19.30, "floor_y": 4.65},
		{"id": "aft_helideck",         "min_x": -5.65, "max_x":  5.65, "min_z":  18.85, "max_z":  37.80, "floor_y": 4.60},
	]

	var stairs: Array[Dictionary] = [
		{"id": "stairs_cic_lower",    "min_x": -3.80, "max_x": -2.20, "z_a": -2.20, "y_a":  5.20, "z_b":  1.45, "y_b":  1.90},
		{"id": "stairs_bridge_cic",   "min_x":  1.85, "max_x":  3.65, "z_a": -2.25, "y_a":  8.40, "z_b":  1.50, "y_b":  5.20},
		{"id": "stairs_deck2_bridge", "min_x":  1.82, "max_x":  3.18, "z_a": -3.20, "y_a":  8.40, "z_b": -5.55, "y_b": 11.40},
		{"id": "stairs_aft_helideck", "min_x": -0.96, "max_x":  0.96, "z_a": 16.00, "y_a":  5.20, "z_b": 19.05, "y_b":  4.60},
	]

	var walk_blockers: Array[Dictionary] = [
		# Exterior Foredeck: 76mm Naval Turret Mount, V-Breakwater, Anchor Windlass & Tier-1 Glacis Nose
		{"id": "turret_76mm_mount",         "min_x": -2.25, "max_x":  2.25, "min_z": -28.45, "max_z": -23.95, "min_y":  5.20, "max_y":  8.60},
		{"id": "bow_breakwater",            "min_x": -2.65, "max_x":  2.65, "min_z": -30.10, "max_z": -28.80, "min_y":  5.40, "max_y":  7.50},
		{"id": "anchor_windlass",           "min_x": -1.65, "max_x":  1.65, "min_z": -32.75, "max_z": -30.85, "min_y":  5.40, "max_y":  7.80},
		{"id": "tier1_bow_glacis",          "min_x": -4.45, "max_x":  4.45, "min_z": -22.50, "max_z": -19.45, "min_y":  4.80, "max_y":  7.40},
		# 2 Bridge Wing Control Pedestals at (-5.82, 11.40, -6.58) & (+5.82, 11.40, -6.58)
		{"id": "bridge_wing_pedestal_port", "min_x": -6.22, "max_x": -5.42, "min_z": -6.96, "max_z": -6.20, "min_y": 11.00, "max_y": 13.60},
		{"id": "bridge_wing_pedestal_stbd", "min_x":  5.42, "max_x":  6.22, "min_z": -6.96, "max_z": -6.20, "min_y": 11.00, "max_y": 13.60},
		# 2 Bridge Captain & Watch-Officer Leather Chairs at (-1.62, 11.40, -6.72) & (+1.62, 11.40, -6.72)
		{"id": "bridge_chair_port",         "min_x": -2.06, "max_x": -1.18, "min_z": -7.12, "max_z": -6.26, "min_y": 11.00, "max_y": 13.60},
		{"id": "bridge_chair_stbd",         "min_x":  1.18, "max_x":  2.06, "min_z": -7.12, "max_z": -6.26, "min_y": 11.00, "max_y": 13.60},
		# Bridge Aft-Port Paper Chart Table at (-2.45, 11.40, -2.85)
		{"id": "bridge_chart_table",        "min_x": -3.62, "max_x": -1.28, "min_z": -3.48, "max_z": -2.18, "min_y": 11.00, "max_y": 13.60},
		# Bridge Aft Bulkhead Spare Lifejacket Locker at (-0.62, 11.40, -2.30)
		{"id": "bridge_lifejacket_locker",  "min_x": -1.18, "max_x": -0.06, "min_z": -2.62, "max_z": -1.92, "min_y": 11.00, "max_y": 13.60},
		# Bridge Aft Flight-Deck / Helicopter-Ops Control Console Desk at (+0.85, 11.40, -2.36)
		{"id": "bridge_aft_heli_console",   "min_x":  0.14, "max_x":  1.56, "min_z": -2.74, "max_z": -1.96, "min_y": 11.00, "max_y": 13.60},
		# Low Glass Safety Railings bordering SE Flight 2 Stairwell Opening (strictly Bridge-level min_y=10.90!)
		{"id": "bridge_stair_rail_in",      "min_x":  1.68, "max_x":  1.81, "min_z": -5.52, "max_z": -2.05, "min_y": 10.90, "max_y": 13.60},
		{"id": "bridge_stair_rail_out",     "min_x":  3.19, "max_x":  3.31, "min_z": -5.52, "max_z": -2.05, "min_y": 10.90, "max_y": 13.60},
		# Room 1 CIC Furniture, Consoles & Stairwell Rails (Y=5.20)
		{"id": "cic_sandtable",             "min_x": -1.15, "max_x":  0.75, "min_z": -1.16, "max_z":  0.26, "min_y":  4.80, "max_y":  6.60},
		{"id": "cic_fwd_consoles",          "min_x": -3.80, "max_x":  1.25, "min_z": -5.05, "max_z": -3.88, "min_y":  4.80, "max_y":  7.20},
		{"id": "cic_heli_console",          "min_x": -3.40, "max_x": -1.30, "min_z":  3.92, "max_z":  5.05, "min_y":  4.80, "max_y":  7.00},
		{"id": "cic_wc_console",            "min_x":  1.35, "max_x":  3.40, "min_z":  3.92, "max_z":  5.05, "min_y":  4.80, "max_y":  7.00},
		{"id": "cic_f0_rail_in",            "min_x": -2.22, "max_x": -2.08, "min_z": -2.25, "max_z":  1.55, "min_y":  4.90, "max_y":  6.80},
		{"id": "cic_f0_rail_aft",           "min_x": -3.90, "max_x": -2.10, "min_z":  1.45, "max_z":  1.62, "min_y":  4.90, "max_y":  6.80},
		{"id": "cic_under_flight1",         "min_x":  1.80, "max_x":  3.70, "min_z": -2.30, "max_z":  0.15, "min_y":  4.80, "max_y":  5.85},
		# Room 2 Phong Nghi (Port Crew Quarters Y=5.20)
		{"id": "rest_bunk_fwd",             "min_x": -4.15, "max_x": -2.75, "min_z":  6.85, "max_z":  8.95, "min_y":  4.80, "max_y":  7.60},
		{"id": "rest_bunk_aft",             "min_x": -4.15, "max_x": -2.75, "min_z": 12.65, "max_z": 14.75, "min_y":  4.80, "max_y":  7.60},
		{"id": "rest_lockers",              "min_x": -4.15, "max_x": -1.35, "min_z":  6.15, "max_z":  6.80, "min_y":  4.80, "max_y":  7.50},
		{"id": "rest_desk",                 "min_x": -3.55, "max_x": -1.45, "min_z": 15.05, "max_z": 16.05, "min_y":  4.80, "max_y":  7.00},
		# Room 3 Phong An (Starboard Mess & Galley Y=5.20)
		{"id": "mess_table_fwd",            "min_x":  1.85, "max_x":  3.45, "min_z":  7.55, "max_z":  9.05, "min_y":  4.80, "max_y":  6.60},
		{"id": "mess_table_aft",            "min_x":  1.85, "max_x":  3.45, "min_z": 11.85, "max_z": 13.35, "min_y":  4.80, "max_y":  6.60},
		{"id": "mess_galley",               "min_x":  1.35, "max_x":  4.15, "min_z": 14.65, "max_z": 16.05, "min_y":  4.80, "max_y":  7.40},
		{"id": "mess_fridge",               "min_x":  3.10, "max_x":  4.15, "min_z":  6.20, "max_z":  7.25, "min_y":  4.80, "max_y":  7.40},
		# Room 4 Phong Hau Can (Lower Deck Y=1.90)
		{"id": "log_ammo_fwd",              "min_x": -4.75, "max_x":  4.75, "min_z": -9.00, "max_z": -7.55, "min_y":  1.50, "max_y":  4.50},
		{"id": "log_ammo_port",             "min_x": -4.75, "max_x": -3.45, "min_z": -7.60, "max_z": -3.10, "min_y":  1.50, "max_y":  4.50},
		{"id": "log_rations_stbd",          "min_x":  2.65, "max_x":  4.75, "min_z": -6.90, "max_z":  2.50, "min_y":  1.50, "max_y":  4.50},
		{"id": "log_med_cab",               "min_x": -4.75, "max_x": -3.85, "min_z":  1.85, "max_z":  3.40, "min_y":  1.50, "max_y":  4.50},
		{"id": "log_under_flight0",         "min_x": -3.85, "max_x": -2.15, "min_z": -2.35, "max_z": -0.50, "min_y":  1.50, "max_y":  2.55},
		# Room 5 Phong May (Lower Deck Y=1.90: Twin MTU 16V 4000 Diesels & Monitoring Gauge Board)
		{"id": "eng_mtu_port",              "min_x": -3.72, "max_x": -1.10, "min_z":  5.85, "max_z": 15.80, "min_y":  1.50, "max_y":  4.50},
		{"id": "eng_mtu_stbd",              "min_x":  1.10, "max_x":  3.72, "min_z":  5.85, "max_z": 15.80, "min_y":  1.50, "max_y":  4.50},
		{"id": "eng_gauge_board",           "min_x":  1.55, "max_x":  3.10, "min_z":  4.15, "max_z":  5.10, "min_y":  1.50, "max_y":  4.50},
	]

	var interact_points: Dictionary = {
		"helm": Vector3(0.0, 11.40, -6.55),
		"chart_table": Vector3(-2.35, 11.40, -3.85),
		"bridge_heli_ops": Vector3(0.85, 11.40, -3.05),
		"heli_ops": Vector3(-1.55, 5.20, 3.60),
		"gangway_deck": Vector3(5.20, 4.65, -0.50),
		"port_rope_ladder": Vector3(-5.25, 4.65, -0.50),
		"port_davit_panel": Vector3(-4.60, 4.65, 5.10),
		"cic_gun_76mm": Vector3(-2.55, 5.20, -3.35),
		"cic_gun_23mm": Vector3(-0.15, 5.20, -3.35),
		"cic_water_cannon": Vector3(2.35, 5.20, 3.35),
		"bridge_cam": Vector3(1.05, 13.36, -5.35),
		"walk_spawn": Vector3(0.0, 11.40, -5.00),
	}

	return {
		"model_root": model_root,
		"bridge_interior_mi": interior_mi,
		"bridge_controls_group": bridge_controls_group,
		"lower_interior_group": lower_interior_group,
		"deck_crew_group": deck_crew_group,
		"underwater_drive_group": underwater_drive_group,
		"turret_76mm": t76["root"],
		"turret_76mm_yaw": t76["yaw"],
		"turret_76mm_pitch": t76["pitch"],
		"turret_76mm_barrel": t76["barrel"],
		"turret_76mm_muzzle": t76["muzzle"],
		"turret_left_yaw": tl["yaw"],
		"turret_left_pitch": tl["pitch"],
		"turret_left_muzzle": tl["muzzle"],
		"turret_right_yaw": tr["yaw"],
		"turret_right_pitch": tr["pitch"],
		"turret_right_muzzle": tr["muzzle"],
		"port_davit_arm_fwd": pd["arm_fwd"],
		"port_davit_arm_aft": pd["arm_aft"],
		"port_davit_cable_fwd": pd["cable_fwd"],
		"port_davit_cable_aft": pd["cable_aft"],
		"port_davit_control_box": pd["control_box"],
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
		"eot_lever_l": eot_lever_l,
		"eot_lever_r": eot_lever_r,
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
	var bollard_x: float = pier_edge_x + dir_to_pier * 0.90
	var bollard_y: float = pier_y + 0.42

	# Batch ALL 4 mooring hawsers + entire gangway structure into ONE single 1-DC vertex-colored ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_rope   := Color(0.70, 0.64, 0.50)
	var c_steel  := Color(0.32, 0.36, 0.42)
	var c_white  := Color(0.90, 0.91, 0.92)
	var c_blue   := Color(0.14, 0.34, 0.62)
	var c_deck   := Color(0.52, 0.38, 0.24)
	var c_yellow := Color(0.92, 0.76, 0.16)

	var rope_pairs: Array[Array] = [
		[Vector3(ship_berth_pos.x + dir_to_pier * 5.95, ship_berth_pos.y + 4.78, ship_berth_pos.z - 29.5), Vector3(bollard_x, bollard_y, 26.0)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.22, ship_berth_pos.y + 4.82, ship_berth_pos.z - 13.0), Vector3(bollard_x, bollard_y, 47.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 6.12, ship_berth_pos.y + 5.45, ship_berth_pos.z + 12.0), Vector3(bollard_x, bollard_y, 67.5)],
		[Vector3(ship_berth_pos.x + dir_to_pier * 4.25, ship_berth_pos.y + 6.08, ship_berth_pos.z + 27.5), Vector3(bollard_x, bollard_y, 88.5)],
	]
	for pair: Array in rope_pairs:
		_st_strut(st, pair[0] as Vector3, pair[1] as Vector3, 0.058, c_rope)

	var gw_z: float = ship_berth_pos.z + 0.50
	var pier_pt := Vector3(pier_edge_x + dir_to_pier * 0.15, pier_y + 0.05, gw_z)
	var ship_pt := Vector3(ship_berth_pos.x + dir_to_pier * 6.18, ship_berth_pos.y + 4.65, gw_z)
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
	_st_box_xf(st, gw_xf, Vector3(-gw_len * 0.5 - 0.36, -0.04, 0.0), Vector3(0.54, 0.09, gw_w), c_steel)
	_st_box_xf(st, gw_xf, Vector3( gw_len * 0.5 + 0.36, -0.04, 0.0), Vector3(0.54, 0.09, gw_w), c_steel)
	var post_count: int = maxi(5, int(ceilf(gw_len / 1.25)) + 1)
	for sz: float in [-half_w - 0.04, half_w + 0.04]:
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.06, sz), Vector3(gw_len + 0.56, 0.24, 0.08), c_blue)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.20, sz), Vector3(gw_len + 0.42, 0.06, 0.05), c_yellow)
		_st_box_xf(st, gw_xf, Vector3(0.0, 1.02, sz), Vector3(gw_len + 0.38, 0.065, 0.065), c_white)
		_st_box_xf(st, gw_xf, Vector3(0.0, 0.56, sz), Vector3(gw_len + 0.38, 0.048, 0.048), c_blue)
		for pi: int in range(post_count):
			var px: float = lerpf(-gw_len * 0.48, gw_len * 0.48, float(pi) / float(post_count - 1))
			_st_box_xf(st, gw_xf, Vector3(px, 0.52, sz), Vector3(0.055, 0.98, 0.055), c_white)

	var rig_mesh: ArrayMesh = st.commit()
	rig_mesh.surface_set_material(0, _get_interior_mat())
	var rig_mi := MeshInstance3D.new()
	rig_mi.name = "CSB8002MooringAndGangwayMesh"
	rig_mi.mesh = rig_mesh
	rig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig_mi.visibility_range_end = 420.0
	rig_root.add_child(rig_mi)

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
# ARTICULATED WEAPONS, PORT DAVIT CRANE & WATER CANNONS SPAWNERS
# ==============================================================================

static func _spawn_76mm_turret(parent: Node3D, pos: Vector3) -> Dictionary:
	var root := Node3D.new()
	root.name = "Turret76mm"
	root.position = pos
	parent.add_child(root)

	var yaw_piv := Node3D.new()
	yaw_piv.name = "Turret76mmYaw"
	root.add_child(yaw_piv)

	# 1 DC: Stealth faceted 76mm cupola (R ~= 1.95m, matte PBR roughness=0.76, cast_shadow=OFF)
	var cupola_mi := MeshInstance3D.new()
	cupola_mi.name = "Turret76mmCupola"
	cupola_mi.mesh = _get_or_build_turret76_cupola_mesh()
	cupola_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cupola_mi.visibility_range_end = 650.0
	yaw_piv.add_child(cupola_mi)

	var pitch_piv := Node3D.new()
	pitch_piv.name = "Turret76mmPitch"
	pitch_piv.position = Vector3(0.0, 1.08, -1.25)
	yaw_piv.add_child(pitch_piv)

	# Recoil slider node supporting +Z 0.38m recoil translation
	var barrel_piv := Node3D.new()
	barrel_piv.name = "Turret76mmBarrel"
	pitch_piv.add_child(barrel_piv)

	# 1 DC: 4.1m naval 76mm barrel + mantlet + cooling jacket + fume extractor + muzzle brake
	var barrel_mi := MeshInstance3D.new()
	barrel_mi.name = "Turret76mmBarrelMesh"
	barrel_mi.mesh = _get_or_build_turret76_barrel_mesh()
	barrel_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	barrel_mi.visibility_range_end = 650.0
	barrel_piv.add_child(barrel_mi)

	var muzzle := Node3D.new()
	muzzle.name = "Turret76mmMuzzle"
	muzzle.position = Vector3(0.0, 0.0, -3.88)
	barrel_piv.add_child(muzzle)

	return {
		"root": root,
		"yaw": yaw_piv,
		"pitch": pitch_piv,
		"barrel": barrel_piv,
		"muzzle": muzzle,
	}


static func _spawn_port_davit_crane(parent: Node3D) -> Dictionary:
	# Port Side Articulated Davit Crane (z = 5.4..11.0, pivot at x = -4.52, Y = 7.25m, swings outboard to x = -8.50)
	# Leaves >= 2.50m clear headroom above Y = 4.65m continuous port side walkway!
	var arm_fwd := Node3D.new()
	arm_fwd.name = "PortDavitArmFwd"
	arm_fwd.position = Vector3(-4.52, 7.25, 5.75)
	parent.add_child(arm_fwd)
	var arm_fwd_mi := MeshInstance3D.new()
	arm_fwd_mi.name = "PortDavitArmFwd_Mesh"
	arm_fwd_mi.mesh = _get_or_build_port_davit_arm_mesh()
	arm_fwd_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm_fwd_mi.visibility_range_end = 320.0
	arm_fwd.add_child(arm_fwd_mi)

	var cable_fwd := Node3D.new()
	cable_fwd.name = "PortDavitCableFwd"
	cable_fwd.position = Vector3(-1.15, 3.85, 0.0)
	cable_fwd.visible = false
	arm_fwd.add_child(cable_fwd)
	var cable_fwd_mi := MeshInstance3D.new()
	cable_fwd_mi.name = "PortDavitCableFwd_Mesh"
	cable_fwd_mi.mesh = _get_or_build_port_davit_cable_mesh()
	cable_fwd_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cable_fwd_mi.visibility_range_end = 240.0
	cable_fwd.add_child(cable_fwd_mi)

	var arm_aft := Node3D.new()
	arm_aft.name = "PortDavitArmAft"
	arm_aft.position = Vector3(-4.52, 7.25, 10.65)
	parent.add_child(arm_aft)
	var arm_aft_mi := MeshInstance3D.new()
	arm_aft_mi.name = "PortDavitArmAft_Mesh"
	arm_aft_mi.mesh = _get_or_build_port_davit_arm_mesh()
	arm_aft_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arm_aft_mi.visibility_range_end = 320.0
	arm_aft.add_child(arm_aft_mi)

	var cable_aft := Node3D.new()
	cable_aft.name = "PortDavitCableAft"
	cable_aft.position = Vector3(-1.15, 3.85, 0.0)
	cable_aft.visible = false
	arm_aft.add_child(cable_aft)
	var cable_aft_mi := MeshInstance3D.new()
	cable_aft_mi.name = "PortDavitCableAft_Mesh"
	cable_aft_mi.mesh = _get_or_build_port_davit_cable_mesh()
	cable_aft_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cable_aft_mi.visibility_range_end = 240.0
	cable_aft.add_child(cable_aft_mi)

	# Non-blocking control box anchor at (-4.60, 4.65, 5.10); box housing & LEDs batched in ExteriorHull + EmissiveLights (+0 DC)
	var ctrl_box := Node3D.new()
	ctrl_box.name = "PortDavitControlBox"
	ctrl_box.position = Vector3(-4.60, 4.65, 5.10)
	parent.add_child(ctrl_box)

	return {
		"arm_fwd": arm_fwd,
		"arm_aft": arm_aft,
		"cable_fwd": cable_fwd,
		"cable_aft": cable_aft,
		"control_box": ctrl_box,
	}


static func _spawn_23mm_turret(parent: Node3D, turret_name: String, pos: Vector3) -> Dictionary:
	var yaw_piv := Node3D.new()
	yaw_piv.name = "%s_Yaw" % turret_name
	yaw_piv.position = pos
	parent.add_child(yaw_piv)

	var yaw_mi := MeshInstance3D.new()
	yaw_mi.name = "%s_Carriage" % turret_name
	yaw_mi.mesh = _get_or_build_turret_yaw_mesh()
	yaw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	yaw_mi.visibility_range_end = 480.0
	yaw_piv.add_child(yaw_mi)

	var pitch_piv := Node3D.new()
	pitch_piv.name = "%s_Pitch" % turret_name
	pitch_piv.position = Vector3(0.0, 0.62, -0.05)
	yaw_piv.add_child(pitch_piv)

	var pitch_mi := MeshInstance3D.new()
	pitch_mi.name = "%s_Barrels" % turret_name
	pitch_mi.mesh = _get_or_build_turret_pitch_mesh()
	pitch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pitch_mi.visibility_range_end = 480.0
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
	mon_mi.visibility_range_end = 420.0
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
			"pos": Vector3(0.0, 11.40, -6.72),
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
			"pos": Vector3(5.40, 11.40, -5.50),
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
			"pos": Vector3(-2.35, 5.20, 3.45),
			"yaw": PI,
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
			"pos": Vector3(-3.20, 1.90, 2.55),
			"yaw": -PI * 0.5,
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

	for sp: Dictionary in specs:
		var role_id: String = str(sp["role"])
		var npc_node := Node3D.new()
		npc_node.name = "CSBCrew_%s" % role_id
		npc_node.position = sp["pos"] as Vector3
		var base_yaw: float = float(sp["yaw"])
		npc_node.rotation.y = base_yaw
		var is_lower: bool = (role_id == "cic_officer" or role_id == "medic")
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
			var crew_vis_end: float = 42.0 if (role_id == "cic_officer" or role_id == "medic") else 78.0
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
	for c: Node in node.get_children():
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
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	var mi := MeshInstance3D.new()
	mi.name = "LookoutBinoculars"
	mi.mesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 65.0
	holder.add_child(mi)


static func _attach_marshalling_wands(rig: Dictionary) -> void:
	var wand_mat: StandardMaterial3D = _get_wand_mat()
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
		cone.visibility_range_end = 65.0
		holder.add_child(cone)


# ==============================================================================
# 20-STATION SMOOTH CURVED DAMEN OPV 9014 HULL LOFT PROFILE TABLE
# ==============================================================================
# Station format: [z_keel, z_wl, z_sheer, y_keel, y_sheer, w_bilge, w_chine, w_wl, w_sheer]
static func _get_hull_stations() -> Array[Array]:
	return [
		[-36.25, -37.55, -40.15, -2.42, 6.64, 0.00, 0.00, 0.00, 0.00],  # 0: Sharp wave-piercing Damen stem
		[-35.10, -36.20, -38.45, -2.78, 6.52, 0.30, 0.48, 0.68, 1.42],  # 1: Sleek cutwater bow flare entry
		[-33.30, -34.15, -35.90, -3.10, 6.35, 0.96, 1.42, 1.82, 2.86],  # 2: Pronounced concave bow flare
		[-30.80, -31.40, -32.70, -3.28, 6.16, 1.88, 2.55, 3.02, 4.12],  # 3: Hawsepipe / bower anchor flank
		[-27.80, -28.20, -29.00, -3.36, 5.96, 2.82, 3.58, 4.02, 5.02],  # 4: Bow shoulder ("CSB 8002" fwd)
		[-24.40, -24.60, -25.00, -3.40, 5.74, 3.80, 4.55, 4.92, 5.62],  # 5: Bow flank ("CSB 8002" mid)
		[-20.60, -20.70, -20.85, -3.40, 5.52, 4.68, 5.32, 5.62, 6.02],  # 6: Bow flank aft
		[-16.60, -16.60, -16.60, -3.40, 5.28, 5.36, 5.82, 6.02, 6.20],  # 7: Diagonal Coast Guard stripe fwd
		[-12.20, -12.20, -12.20, -3.40, 4.96, 5.78, 6.08, 6.18, 6.24],  # 8: Diagonal stripe aft
		[ -8.20,  -8.20,  -8.20, -3.40, 4.72, 5.92, 6.16, 6.23, 6.25],  # 9: Sheer sweep to midbody
		[ -4.80,  -4.80,  -4.80, -3.40, 4.65, 5.96, 6.20, 6.25, 6.25],  # 10: Full beam midbody fwd
		[  0.50,   0.50,   0.50, -3.40, 4.65, 5.96, 6.20, 6.25, 6.25],  # 11: Pier 3 gangway station (Y=4.65!)
		[  7.00,   7.00,   7.00, -3.40, 4.63, 5.96, 6.20, 6.25, 6.25],  # 12: Midship boat bay
		[ 13.50,  13.50,  13.50, -3.40, 4.61, 5.94, 6.18, 6.24, 6.25],  # 13: Twin angled funnels station
		[ 19.50,  19.50,  19.50, -3.32, 4.60, 5.88, 6.12, 6.20, 6.24],  # 14: Helideck forward apron
		[ 25.00,  25.00,  25.00, -3.12, 4.60, 5.74, 6.00, 6.12, 6.18],  # 15: Helideck forward quarter
		[ 30.20,  30.20,  30.20, -2.80, 4.60, 5.48, 5.78, 5.96, 6.08],  # 16: Helideck center (pad Z=29.5)
		[ 34.50,  34.50,  34.50, -2.32, 4.60, 5.06, 5.38, 5.62, 5.86],  # 17: Stern quarter taper 1
		[ 37.80,  37.80,  37.80, -1.75, 4.60, 4.28, 4.64, 4.92, 5.28],  # 18: Stern quarter taper 2
		[ 40.00,  40.00,  40.00, -1.15, 4.60, 3.05, 3.42, 3.68, 4.05],  # 19: Transom stern
	]


## Evaluates exact (x, y, z) on one hull station for row_idx in 0..8 (side_sign = +1 Starboard, -1 Port).
static func _station_ring_point(st_arr: Array, row_idx: int, side_sign: float) -> Vector3:
	var z_k: float = float(st_arr[0])
	var z_w: float = float(st_arr[1])
	var z_s: float = float(st_arr[2])
	var y_k: float = float(st_arr[3])
	var y_s: float = float(st_arr[4])
	var wb: float  = float(st_arr[5])
	var wc: float  = float(st_arr[6])
	var ww: float  = float(st_arr[7])
	var ws: float  = float(st_arr[8])

	var y_wl_bot: float = -0.28
	var y_wl_top: float =  0.24

	match row_idx:
		0:
			return Vector3(0.0, y_k, z_k)
		1:
			return Vector3(side_sign * wb * 0.48, y_k + 0.14, lerpf(z_k, z_w, 0.18))
		2:
			return Vector3(side_sign * wb * 0.90, lerpf(y_k, y_wl_bot, 0.34), lerpf(z_k, z_w, 0.44))
		3:
			return Vector3(side_sign * wc, lerpf(y_k, y_wl_bot, 0.68), lerpf(z_k, z_w, 0.74))
		4:
			return Vector3(side_sign * ww * 0.985, y_wl_bot, lerpf(z_k, z_w, 0.94))
		5:
			return Vector3(side_sign * ww, y_wl_top, z_w)
		6:
			# Concave lower topside flare
			return Vector3(side_sign * lerpf(ww, ws, 0.28), lerpf(y_wl_top, y_s, 0.36), lerpf(z_w, z_s, 0.32))
		7:
			# Sweeping upper bow flare
			return Vector3(side_sign * lerpf(ww, ws, 0.64), lerpf(y_wl_top, y_s, 0.70), lerpf(z_w, z_s, 0.66))
		_:
			return Vector3(side_sign * ws, y_s, z_s)


## Evaluates concave topside flare width & z fractions matching rows 5..8 exactly!
static func _eval_topside_curve(ty: float) -> Vector2:
	# Returns Vector2(w_frac, z_frac) matching rows 5 (0.0), 6 (0.36 -> w=0.28, z=0.32), 7 (0.70 -> w=0.64, z=0.66), 8 (1.0)
	if ty <= 0.36:
		var u: float = ty / 0.36
		return Vector2(lerpf(0.0, 0.28, u), lerpf(0.0, 0.32, u))
	elif ty <= 0.70:
		var u: float = (ty - 0.36) / 0.34
		return Vector2(lerpf(0.28, 0.64, u), lerpf(0.32, 0.66, u))
	else:
		var u: float = (ty - 0.70) / 0.30
		return Vector2(lerpf(0.64, 1.00, u), lerpf(0.66, 1.00, u))


## Queries exact outward point + smooth normal on the curved upper white hull (y in [0.24 .. y_sheer]).
static func _query_white_hull_surface(z_target: float, y_target: float, side_sign: float) -> Dictionary:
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

	var y_sheer: float = lerpf(float(s0[4]), float(s1[4]), tz)
	var ww: float = lerpf(float(s0[7]), float(s1[7]), tz)
	var ws: float = lerpf(float(s0[8]), float(s1[8]), tz)
	var zw: float = lerpf(float(s0[1]), float(s1[1]), tz)
	var zs: float = lerpf(float(s0[2]), float(s1[2]), tz)

	var y_lo: float = 0.24
	var ty: float = clampf((y_target - y_lo) / maxf(y_sheer - y_lo, 0.01), 0.0, 1.0)
	var wz_f: Vector2 = _eval_topside_curve(ty)
	var wx: float = lerpf(ww, ws, wz_f.x)
	var pz: float = lerpf(zw, zs, wz_f.y)
	var py: float = lerpf(y_lo, y_sheer, ty)

	# Outward normal via finite differences along z and y
	var ty_hi: float = clampf(ty + 0.04, 0.0, 1.0)
	var ty_lo: float = clampf(ty - 0.04, 0.0, 1.0)
	var wz_hi: Vector2 = _eval_topside_curve(ty_hi)
	var wz_lo: Vector2 = _eval_topside_curve(ty_lo)
	var d_y_span: float = maxf((ty_hi - ty_lo) * (y_sheer - y_lo), 0.01)
	var dw_dy: float = (lerpf(ww, ws, wz_hi.x) - lerpf(ww, ws, wz_lo.x)) / d_y_span
	var dz_dy: float = (lerpf(zw, zs, wz_hi.y) - lerpf(zw, zs, wz_lo.y)) / d_y_span

	var dw_dz: float = (lerpf(float(s1[7]), float(s1[8]), wz_f.x) - lerpf(float(s0[7]), float(s0[8]), wz_f.x)) / maxf(z1_w - z0_w, 0.01)
	var tangent_z := Vector3(side_sign * dw_dz, 0.0, 1.0).normalized()
	var tangent_y := Vector3(side_sign * dw_dy, 1.0, dz_dy).normalized()
	var nrm: Vector3 = tangent_y.cross(tangent_z).normalized()
	if nrm.x * side_sign < 0.0:
		nrm = -nrm

	return {
		"pos": Vector3(side_sign * wx, py, pz),
		"normal": nrm,
		"tangent_z": tangent_z,
	}


# ==============================================================================
# 1. PHOTOREAL EXTERIOR HULL, BULBOUS BOW, SUPERSTRUCTURE, MAST, FUNNELS & BOAT BAYS (1 DC)
# ==============================================================================

static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic CSB 8002 Matte Naval PBR Palette
	var c_white       := Color(0.86, 0.87, 0.88)
	var c_white_hi    := Color(0.90, 0.91, 0.92)
	var c_white_sh    := Color(0.76, 0.78, 0.80)
	var c_burgundy    := Color(0.52, 0.14, 0.13)
	var c_burg_dk     := Color(0.38, 0.10, 0.10)
	var c_waterline   := Color(0.08, 0.09, 0.11)
	var c_deck_green  := Color(0.27, 0.34, 0.30)
	var c_foredeck    := Color(0.31, 0.37, 0.33)
	var c_dark_recess := Color(0.10, 0.12, 0.15)
	var c_steel       := Color(0.34, 0.38, 0.43)
	var c_steel_lt    := Color(0.56, 0.60, 0.65)
	var c_rail_metal  := Color(0.74, 0.77, 0.80)
	var c_exhaust     := Color(0.12, 0.13, 0.15)
	var c_orange_boat := Color(0.92, 0.32, 0.08)
	var c_orange_dk   := Color(0.74, 0.23, 0.06)
	var c_red_pipe    := Color(0.84, 0.14, 0.12)
	var c_mullion     := Color(0.12, 0.15, 0.18)
	var c_net_steel   := Color(0.54, 0.58, 0.62)
	var c_gold_trim   := Color(0.84, 0.70, 0.26)
	var c_navy_trim   := Color(0.10, 0.19, 0.38)
	var c_console_wg  := Color(0.24, 0.30, 0.36)

	var stations: Array[Array] = _get_hull_stations()
	var n_st: int = stations.size()
	const N_ROWS: int = 9

	# --------------------------------------------------------------------------
	# A. SMOOTH CURVED 20-STATION DAMEN HULL SHELL WITH AVERAGED VERTEX NORMALS
	# --------------------------------------------------------------------------
	for side_sign: float in [-1.0, 1.0]:
		var grid: Array[Array] = []
		var nrms: Array[Array] = []
		for si: int in range(n_st):
			var ring: Array[Vector3] = []
			var nring: Array[Vector3] = []
			for ri: int in range(N_ROWS):
				ring.append(_station_ring_point(stations[si], ri, side_sign))
				nring.append(Vector3.ZERO)
			grid.append(ring)
			nrms.append(nring)

		# Accumulate face normals across smooth loft grid for silky curved hull shading
		for si: int in range(n_st - 1):
			for ri: int in range(N_ROWS - 1):
				var p00: Vector3 = grid[si][ri]
				var p10: Vector3 = grid[si + 1][ri]
				var p11: Vector3 = grid[si + 1][ri + 1]
				var p01: Vector3 = grid[si][ri + 1]
				var fn: Vector3
				if side_sign > 0.0:
					fn = (p01 - p10).cross(p11 - p10)
				else:
					fn = (p11 - p00).cross(p01 - p00)
				if fn.length_squared() > 0.000001:
					fn = fn.normalized()
					nrms[si][ri] = (nrms[si][ri] as Vector3) + fn
					nrms[si + 1][ri] = (nrms[si + 1][ri] as Vector3) + fn
					nrms[si + 1][ri + 1] = (nrms[si + 1][ri + 1] as Vector3) + fn
					nrms[si][ri + 1] = (nrms[si][ri + 1] as Vector3) + fn

		for si: int in range(n_st):
			for ri: int in range(N_ROWS):
				var nv: Vector3 = nrms[si][ri] as Vector3
				if nv.length_squared() > 0.0001:
					nrms[si][ri] = nv.normalized()
				else:
					nrms[si][ri] = Vector3(side_sign, 0.0, 0.0)

		for si: int in range(n_st - 1):
			for ri: int in range(N_ROWS - 1):
				var p00: Vector3 = grid[si][ri]
				var p10: Vector3 = grid[si + 1][ri]
				var p11: Vector3 = grid[si + 1][ri + 1]
				var p01: Vector3 = grid[si][ri + 1]
				var n00: Vector3 = nrms[si][ri]
				var n10: Vector3 = nrms[si + 1][ri]
				var n11: Vector3 = nrms[si + 1][ri + 1]
				var n01: Vector3 = nrms[si][ri + 1]

				var col: Color
				if ri < 4:
					col = c_burg_dk if ri <= 1 else c_burgundy
				elif ri == 4:
					col = c_waterline
				else:
					col = c_white_hi if ri == 7 else c_white

				if side_sign > 0.0:
					_st_smooth_quad(st, p10, p11, p01, p00, n10, n11, n01, n00, col)
				else:
					_st_smooth_quad(st, p00, p01, p11, p10, n00, n01, n11, n10, col)

	# Watertight Transom Stern (z = +40.0, facing +Z)
	var st_last: Array = stations[n_st - 1]
	for ri: int in range(N_ROWS - 1):
		var pr0: Vector3 = _station_ring_point(st_last, ri, 1.0)
		var pr1: Vector3 = _station_ring_point(st_last, ri + 1, 1.0)
		var pl0: Vector3 = _station_ring_point(st_last, ri, -1.0)
		var pl1: Vector3 = _station_ring_point(st_last, ri + 1, -1.0)
		var col: Color = c_burgundy if ri < 4 else (c_waterline if ri == 4 else c_white)
		_st_quad(st, pl0, pl1, pr1, pr0, col)

	# Recessed Stern Transom Mooring Deck Ports & Rub-Strake
	for px_w: Array in [[-2.75, 1.15], [0.0, 2.75], [2.75, 1.15]]:
		_st_box(st, Vector3(float(px_w[0]), 3.68, 39.92), Vector3(float(px_w[1]), 0.92, 0.22), c_dark_recess)
	for sx: float in [-3.45, 3.45]:
		_st_cyl(st, Vector3(sx, 2.75, 39.85), 0.28, 0.28, 0.22, c_dark_recess, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 2.65, 40.03), Vector3(4.80, 0.16, 0.14), c_waterline)

	# --------------------------------------------------------------------------
	# B. SCULPTED PROTRUDING BULBOUS BOW AT WATERLINE (9 Rings x 16 Segs, Smooth Normals!)
	# --------------------------------------------------------------------------
	var bulb_rings: Array[Array] = [
		[-40.25, -1.18, 0.00, 0.00],  # Smooth rounded hydrodynamic nose tip
		[-40.02, -1.18, 0.44, 0.48],
		[-39.50, -1.20, 0.78, 0.86],
		[-38.65, -1.26, 0.98, 1.05],
		[-37.50, -1.36, 1.06, 1.10],
		[-36.10, -1.48, 1.08, 1.12],
		[-34.60, -1.64, 1.14, 1.14],
		[-33.20, -1.80, 1.22, 1.14],
		[-32.00, -1.96, 1.28, 1.12],  # Fairs seamlessly into hull forefoot
	]
	const B_SEGS: int = 16
	for bi: int in range(bulb_rings.size() - 1):
		var b0: Array = bulb_rings[bi]
		var b1: Array = bulb_rings[bi + 1]
		var z0: float = float(b0[0]); var yc0: float = float(b0[1]); var rx0: float = float(b0[2]); var ry0: float = float(b0[3])
		var z1: float = float(b1[0]); var yc1: float = float(b1[1]); var rx1: float = float(b1[2]); var ry1: float = float(b1[3])
		for s: int in range(B_SEGS):
			var a0: float = (float(s) / float(B_SEGS)) * TAU
			var a1: float = (float(s + 1) / float(B_SEGS)) * TAU
			var p00 := Vector3(cos(a0) * rx0, yc0 + sin(a0) * ry0, z0)
			var p01 := Vector3(cos(a1) * rx0, yc0 + sin(a1) * ry0, z0)
			var p10 := Vector3(cos(a0) * rx1, yc1 + sin(a0) * ry1, z1)
			var p11 := Vector3(cos(a1) * rx1, yc1 + sin(a1) * ry1, z1)
			var n00: Vector3 = Vector3(cos(a0), sin(a0), -0.35 if bi <= 2 else -0.05).normalized()
			var n01: Vector3 = Vector3(cos(a1), sin(a1), -0.35 if bi <= 2 else -0.05).normalized()
			var n10: Vector3 = Vector3(cos(a0), sin(a0), -0.18 if bi <= 1 else 0.0).normalized()
			var n11: Vector3 = Vector3(cos(a1), sin(a1), -0.18 if bi <= 1 else 0.0).normalized()
			var y_mid: float = (p00.y + p01.y + p10.y + p11.y) * 0.25
			var bcol: Color = c_waterline if y_mid > -0.30 else (c_burg_dk if sin((a0 + a1) * 0.5) < -0.32 else c_burgundy)
			_st_smooth_quad(st, p10, p11, p01, p00, n10, n11, n01, n00, bcol)

	# --------------------------------------------------------------------------
	# C. MAIN DECKS (w/ FLIGHT 0 STAIR CUTOUT), CONTINUOUS BOW BULWARK, 76MM BARBETTE & ANCHORS
	# --------------------------------------------------------------------------
	# Wave-piercing reinforced cutwater stem bar & bow spray knuckle strakes
	_st_strut(st, Vector3(0.0, -2.42, -36.25), Vector3(0.0, 0.24, -37.55), 0.11, c_waterline)
	_st_strut(st, Vector3(0.0, 0.24, -37.55), Vector3(0.0, 6.64, -40.15), 0.10, c_white_hi)
	_st_strut(st, Vector3(0.0, 6.64, -40.15), Vector3(0.0, 7.88, -40.28), 0.11, c_navy_trim)
	for side_sign: float in [-1.0, 1.0]:
		for si_sp: int in range(0, 6):
			var sp0: Vector3 = _station_ring_point(stations[si_sp], 7, side_sign)
			var sp1: Vector3 = _station_ring_point(stations[si_sp + 1], 7, side_sign)
			_st_strut(st, sp0 + Vector3(side_sign * 0.03, 0.0, 0.0), sp1 + Vector3(side_sign * 0.03, 0.0, 0.0), 0.048, c_white_hi)

	for si: int in range(n_st - 1):
		# Stations 10..12 span z = -4.80..+7.00 at y = 4.65..4.63: cut Flight 0 stair opening x in [-3.85..-2.15], z in [-2.30..+1.50]!
		if si == 10:
			var y_d: float = 4.65
			var w_d: float = 6.25
			# Forward solid strip z in [-4.80..-2.30]
			_st_quad(st, Vector3(-w_d, y_d, -2.30), Vector3(-w_d, y_d, -4.80), Vector3(w_d, y_d, -4.80), Vector3(w_d, y_d, -2.30), c_deck_green)
			# Aft solid strip z in [+1.50..+7.00]
			_st_quad(st, Vector3(-w_d, 4.63, 7.00), Vector3(-w_d, y_d, 1.50), Vector3(w_d, y_d, 1.50), Vector3(w_d, 4.63, 7.00), c_deck_green)
			# Port outer strip beside opening x in [-6.25..-3.85], z in [-2.30..+1.50]
			_st_quad(st, Vector3(-w_d, y_d, 1.50), Vector3(-w_d, y_d, -2.30), Vector3(-3.85, y_d, -2.30), Vector3(-3.85, y_d, 1.50), c_deck_green)
			# Center & starboard strip beside opening x in [-2.15..+6.25], z in [-2.30..+1.50]
			_st_quad(st, Vector3(-2.15, y_d, 1.50), Vector3(-2.15, y_d, -2.30), Vector3(w_d, y_d, -2.30), Vector3(w_d, y_d, 1.50), c_deck_green)
			continue
		if si == 11:
			continue
		var s0: Array = stations[si]
		var s1: Array = stations[si + 1]
		var z0: float = float(s0[2]); var z1: float = float(s1[2])
		var y0: float = float(s0[4]); var y1: float = float(s1[4])
		var w0: float = float(s0[8]); var w1: float = float(s1[8])
		var dcol: Color = c_foredeck if z1 <= -8.0 else c_deck_green
		_st_quad(
			st,
			Vector3(-w1, y1, z1),
			Vector3(-w0, y0, z0),
			Vector3( w0, y0, z0),
			Vector3( w1, y1, z1),
			dcol
		)

	# Continuous Flared White Bow Bulwarks (stations 0..8, z = -40.15 -> -12.20) + Internal Stiffener Knees + Cap Rail!
	for side_sign: float in [-1.0, 1.0]:
		for si: int in range(0, 8):
			var s0: Array = stations[si]
			var s1: Array = stations[si + 1]
			var z0: float = float(s0[2]); var y0: float = float(s0[4]); var w0: float = float(s0[8])
			var z1: float = float(s1[2]); var y1: float = float(s1[4]); var w1: float = float(s1[8])
			var bh0: float = lerpf(1.28, 0.90, float(si) / 8.0)
			var bh1: float = lerpf(1.28, 0.90, float(si + 1) / 8.0)
			var fl0: float = 0.14 if si <= 3 else 0.05
			var fl1: float = 0.14 if si <= 2 else 0.05
			var p00 := Vector3(side_sign * w0, y0, z0)
			var p01 := Vector3(side_sign * (w0 + fl0), y0 + bh0, z0)
			var p10 := Vector3(side_sign * w1, y1, z1)
			var p11 := Vector3(side_sign * (w1 + fl1), y1 + bh1, z1)
			var in_off := Vector3(-side_sign * 0.17, 0.0, 0.0)
			if side_sign > 0.0:
				_st_quad(st, p10, p11, p01, p00, c_white)
				_st_quad(st, p00 + in_off, p01 + in_off, p11 + in_off, p10 + in_off, c_white_sh)
				_st_quad(st, p01, p11, p11 + in_off, p01 + in_off, c_navy_trim)
			else:
				_st_quad(st, p00, p01, p11, p10, c_white)
				_st_quad(st, p10 + in_off, p11 + in_off, p01 + in_off, p00 + in_off, c_white_sh)
				_st_quad(st, p11, p01, p01 + in_off, p11 + in_off, c_navy_trim)
			if si >= 1 and si <= 7:
				_st_box(st, Vector3(side_sign * (w1 - 0.24), y1 + bh1 * 0.45, z1), Vector3(0.18, bh1 * 0.85, 0.08), c_white_sh)

	# White Bow Jackstaff Pole w/ Cross-Yard & Finial
	_st_cyl(st, Vector3(0.0, 8.98, -39.25), 0.11, 0.06, 4.75, c_white_hi, 8)
	_st_box(st, Vector3(0.0, 10.92, -39.25), Vector3(0.95, 0.07, 0.07), c_white_hi)
	_st_sphere(st, Vector3(0.0, 11.38, -39.25), 0.09, c_gold_trim, 8, 6)

	# Circular Armored Barbette Deck Ring for Bow 76mm Stealth Naval Gun at (0.0, 5.88, -26.20)
	_st_cyl(st, Vector3(0.0, 5.74, -26.20), 2.12, 1.98, 0.28, c_white_hi, 18)
	_st_cyl(st, Vector3(0.0, 5.87, -26.20), 1.92, 1.92, 0.04, c_steel, 18)

	# Foredeck V-Shaped Bow Breakwater moved forward to z = -29.40 (clear of 76mm turret, leaves 2.0m side walkways!)
	_st_box(st, Vector3(-1.32, 6.28, -29.40), Vector3(2.76, 0.72, 0.18), c_white_hi, Vector3(0.0,  0.34, 0.0))
	_st_box(st, Vector3( 1.32, 6.28, -29.40), Vector3(2.76, 0.72, 0.18), c_white_hi, Vector3(0.0, -0.34, 0.0))
	_st_box(st, Vector3(-1.32, 6.65, -29.40), Vector3(2.78, 0.07, 0.24), c_navy_trim, Vector3(0.0,  0.34, 0.0))
	_st_box(st, Vector3( 1.32, 6.65, -29.40), Vector3(2.78, 0.07, 0.24), c_navy_trim, Vector3(0.0, -0.34, 0.0))
	for bw_x: float in [-1.85, -0.75, 0.75, 1.85]:
		var bw_z: float = -29.40 + absf(bw_x) * 0.34 + 0.18
		_st_box(st, Vector3(bw_x, 6.18, bw_z), Vector3(0.08, 0.56, 0.30), c_white_sh)

	# Anchor Windlass, Heavy Chains, Outboard Foredeck Bollards & Hawsepipes
	_st_box(st, Vector3(0.0, 6.26, -31.80), Vector3(2.85, 0.64, 1.36), c_steel)
	for sx: float in [-0.96, 0.96]:
		_st_cyl(st, Vector3(sx, 6.72, -31.80), 0.36, 0.32, 0.58, c_steel, 10)
		_st_cyl(st, Vector3(sx, 7.04, -31.80), 0.26, 0.26, 0.10, c_navy_trim, 10)
		_st_box(st, Vector3(sx * 0.86, 6.24, -33.75), Vector3(0.24, 0.15, 3.30), c_dark_recess) # Heavy chain
		_st_cyl(st, Vector3(sx * 0.88, 6.26, -35.45), 0.22, 0.20, 0.38, c_steel, 8) # Deck hawsepipe lip
		_st_cyl(st, Vector3(sx * 3.72, 6.30, -30.55), 0.17, 0.17, 0.52, c_white_sh, 8) # Outboard twin bollards (clear of walkway!)
		_st_cyl(st, Vector3(sx * 3.72, 6.30, -29.85), 0.17, 0.17, 0.52, c_white_sh, 8)
		_st_box(st, Vector3(sx * 3.72, 6.08, -30.20), Vector3(0.42, 0.12, 1.18), c_steel)

	# Hawsepipes + 2 Detailed Hall Stockless Bower Anchors on Port & Starboard Flared Bow
	for side_sign: float in [-1.0, 1.0]:
		var anc_s: Dictionary = _query_white_hull_surface(-33.1, 4.35, side_sign)
		var anc_p: Vector3 = anc_s["pos"] as Vector3
		var anc_n: Vector3 = anc_s["normal"] as Vector3
		var anc_tz: Vector3 = anc_s["tangent_z"] as Vector3
		var anc_up: Vector3 = anc_n.cross(anc_tz).normalized()
		if anc_up.y < 0.0:
			anc_up = -anc_up
		# Right-handed Basis (det = +1 on both Port & Stbd!): local X = outward normal, Y = along hull up, Z = X cross Y
		var ax_z: Vector3 = anc_n.cross(anc_up).normalized()
		var anc_xf := Transform3D(Basis(anc_n, anc_up, ax_z), anc_p + anc_n * 0.04)
		# Steel recessed anchor pocket & raised hawsepipe bolster ring
		_st_box_xf(st, anc_xf, Vector3(0.02, 0.0, 0.0), Vector3(0.18, 1.22, 1.28), c_dark_recess)
		_st_box_xf(st, anc_xf, Vector3(0.09, 0.36, 0.0), Vector3(0.14, 0.52, 0.58), c_steel)
		_st_box_xf(st, anc_xf, Vector3(0.11, 0.36, 0.0), Vector3(0.14, 0.34, 0.38), c_dark_recess)
		# Realistic Stockless Bower Anchor: shank + heavy crown + twin angled flukes!
		_st_box_xf(st, anc_xf, Vector3(0.14, -0.02, 0.0), Vector3(0.14, 0.92, 0.16), c_steel)       # Anchor shank
		_st_box_xf(st, anc_xf, Vector3(0.16, -0.46, 0.0), Vector3(0.22, 0.24, 0.78), c_dark_recess) # Heavy crown head
		_st_box_xf(st, anc_xf, Vector3(0.16, -0.14, -0.36), Vector3(0.16, 0.68, 0.24), c_steel)      # Forward fluke palm
		_st_box_xf(st, anc_xf, Vector3(0.16, -0.14,  0.36), Vector3(0.16, 0.68, 0.24), c_steel)      # Aft fluke palm
		_st_box_xf(st, anc_xf, Vector3(0.18,  0.18, -0.36), Vector3(0.10, 0.16, 0.12), c_steel_lt)   # Sharp fluke tip
		_st_box_xf(st, anc_xf, Vector3(0.18,  0.18,  0.36), Vector3(0.10, 0.16, 0.12), c_steel_lt)   # Sharp fluke tip

	# --------------------------------------------------------------------------
	# D. NARROWED 8.90m SUPERSTRUCTURE (x in [-4.45..+4.45]) & UNOBSTRUCTED 360-DEG SIDE WALKWAYS!
	# --------------------------------------------------------------------------
	# Tier 1: Faceted Tumblehome Gun Deckhouse narrowed to x in [-4.45..+4.45] leaving 1.50m side walkways!
	var gd_bot_w: float = 4.45
	var gd_top_w: float = 4.28
	var gd_y0: float = 4.95
	var gd_y1: float = 6.52
	# Top flat gun deck slab
	_st_quad(st, Vector3(-gd_top_w, gd_y1, -9.40), Vector3(-gd_top_w, gd_y1, -19.50), Vector3(gd_top_w, gd_y1, -19.50), Vector3(gd_top_w, gd_y1, -9.40), c_foredeck)
	# Sloped tumblehome Port & Starboard Tier-1 flanks (strictly <= 4.45m!)
	_st_quad(st, Vector3( gd_bot_w, gd_y0, -9.40), Vector3( gd_top_w, gd_y1, -9.40), Vector3( gd_top_w, gd_y1, -19.50), Vector3( gd_bot_w, gd_y0, -19.50), c_white)
	_st_quad(st, Vector3(-gd_bot_w, gd_y0, -19.50), Vector3(-gd_top_w, gd_y1, -19.50), Vector3(-gd_top_w, gd_y1, -9.40), Vector3(-gd_bot_w, gd_y0, -9.40), c_white)
	# Sloped aerodynamic forward glacis nose (z = -22.4 -> -19.5, outward CW normals!)
	_st_quad(st, Vector3( 3.65, 5.60, -22.40), Vector3( gd_top_w, gd_y1, -19.50), Vector3(-gd_top_w, gd_y1, -19.50), Vector3(-3.65, 5.60, -22.40), c_white_hi)
	_st_quad(st, Vector3(-3.65, 5.60, -22.40), Vector3(-gd_top_w, gd_y1, -19.50), Vector3(-gd_bot_w, gd_y0, -19.50), Vector3(-3.65, 5.60, -22.40), c_white)
	_st_quad(st, Vector3( 3.65, 5.60, -22.40), Vector3( gd_bot_w, gd_y0, -19.50), Vector3( gd_top_w, gd_y1, -19.50), Vector3( 3.65, 5.60, -22.40), c_white)
	# Recessed watertight foredeck locker hatch + louver vents on Tier-1 glacis
	_st_box(st, Vector3(0.0, 6.10, -20.85), Vector3(1.10, 0.16, 1.35), c_white_sh, Vector3(0.28, 0.0, 0.0))
	# Twin Sculpted Cylindrical 23mm Gun Barbettes (at x = +-3.20, z = -15.50, top Y = 6.50, inside +-4.28!)
	for sx: float in [-3.20, 3.20]:
		_st_cyl(st, Vector3(sx, 6.26, -15.50), 1.02, 0.94, 0.48, c_white_hi, 14)
		_st_cyl(st, Vector3(sx, 6.49, -15.50), 0.78, 0.78, 0.08, c_steel, 12)
	# 2-Tier Gun Deck Exterior Safety Railings (front + sides)
	_add_2tier_railing(st, Vector3(-4.20, 6.52, -19.45), Vector3( 4.20, 6.52, -19.45), 0.92, 5, c_rail_metal)
	_add_2tier_railing(st, Vector3(-4.20, 6.52, -19.45), Vector3(-4.20, 6.52, -11.40), 0.92, 4, c_rail_metal)
	_add_2tier_railing(st, Vector3( 4.20, 6.52, -19.45), Vector3( 4.20, 6.52, -11.40), 0.92, 4, c_rail_metal)

	# Tier 2: Lower Deckhouse narrowed strictly to 8.90m (x in [-4.45..+4.45], y = 4.65..8.22)
	_st_box(st, Vector3(0.0, 6.44, -7.30), Vector3(8.90, 3.56, 4.50), c_white)
	# Sleek aerodynamic forward sloped cheek (strictly within x in [-4.45..+4.45] -> zero overhang over walkways!)
	_st_quad(st, Vector3( 4.25, 6.50, -11.50), Vector3( 4.35, 8.32, -9.42), Vector3(-4.35, 8.32, -9.42), Vector3(-4.25, 6.50, -11.50), c_white_hi)
	_st_quad(st, Vector3(-4.25, 6.50, -11.50), Vector3(-4.35, 8.32, -9.42), Vector3(-4.45, 6.50, -9.42), Vector3(-4.25, 6.50, -11.50), c_white)
	_st_quad(st, Vector3( 4.25, 6.50, -11.50), Vector3( 4.45, 6.50, -9.42), Vector3( 4.35, 8.32, -9.42), Vector3( 4.25, 6.50, -11.50), c_white)
	for fx: float in [-2.60, 0.0, 2.60]:
		_st_box(st, Vector3(fx, 7.42, -10.42), Vector3(0.92, 0.42, 0.14), c_dark_recess, Vector3(-0.74, 0.0, 0.0))

	# Midship Lower Deckhouse Side Bulkheads (x = +-4.34 -> outer face +-4.45) + Open 1.50m Side Walkways (x in [+-4.50..+-5.98])!
	for side_sign: float in [-1.0, 1.0]:
		var dh_x: float = side_sign * 4.34
		# Crisp white exterior side bulkhead wall of lower deckhouse (Y = 4.65..8.32, leaves CIC side doorway OPEN at z in [2.10..3.70]!)
		_st_box(st, Vector3(dh_x, 6.48, -1.50), Vector3(0.22, 3.68, 7.20), c_white)
		_st_box(st, Vector3(dh_x, 7.82,  2.90), Vector3(0.24, 1.00, 1.70), c_white)
		_st_box(st, Vector3(dh_x, 6.48,  9.92), Vector3(0.22, 3.68, 12.48), c_white)
		# Crisp horizontal naval shadow cornice along upper deckhouse eaves (Y = 8.34)
		_st_box(st, Vector3(side_sign * 4.47, 8.34, 5.40), Vector3(0.08, 0.10, 21.80), c_white_hi)
		# Slim steel CIC side doorway frame & compact 2-step threshold sill (recessed at x = +-4.35, never blocks walkway!)
		_st_box(st, Vector3(dh_x, 6.08, 2.08), Vector3(0.26, 2.72, 0.09), c_mullion)
		_st_box(st, Vector3(dh_x, 6.08, 3.72), Vector3(0.26, 2.72, 0.09), c_mullion)
		_st_box(st, Vector3(side_sign * 4.46, 4.78, 2.90), Vector3(0.24, 0.24, 1.56), c_steel)
		_st_box(st, Vector3(side_sign * 4.26, 4.96, 2.90), Vector3(0.24, 0.24, 1.56), c_steel)
		# Continuous outer safety railings along gunwale x = +-6.08 from bow bulwark end (z=-12.2) to helideck (z=+20.0)
		# Leaves 2.0m gangway / port rope-ladder gate OPEN at z in [-1.50..+0.50]!
		_add_2tier_railing(st, Vector3(side_sign * 6.08, 4.95, -12.20), Vector3(side_sign * 6.08, 4.65, -4.80), 0.96, 4, c_rail_metal)
		_add_2tier_railing(st, Vector3(side_sign * 6.08, 4.65,  -4.80), Vector3(side_sign * 6.08, 4.65, -1.52), 0.96, 2, c_rail_metal)
		_add_2tier_railing(st, Vector3(side_sign * 6.08, 4.65,   0.52), Vector3(side_sign * 6.08, 4.65, 20.40), 0.96, 10, c_rail_metal)
		# Crisp white low toe-curb along outer walkway deck edge (breaks cleanly at z in [-1.50..+0.50] gate)
		_st_box(st, Vector3(side_sign * 6.12, 4.74, -3.16), Vector3(0.14, 0.18, 3.28), c_white)
		_st_box(st, Vector3(side_sign * 6.12, 4.74, 10.45), Vector3(0.14, 0.18, 19.90), c_white)
		# 2-Tier exterior deck railings along Upper Weather Deck flanking narrowed deckhouse (Y = 8.42, x = +-4.35)
		_add_2tier_railing(st, Vector3(side_sign * 4.35, 8.42, -1.90), Vector3(side_sign * 4.35, 8.42, 11.20), 0.94, 7, c_rail_metal)

	# Upper Weather Deck Slab over narrowed 8.90m deckhouse (x in [-4.45..+4.45], leaves Flight 1 stairwell OPEN!)
	_st_box(st, Vector3(0.0, 8.30, 9.05), Vector3(8.90, 0.24, 14.50), c_foredeck)
	# Cantilevered Aft Upper Boat-Deck Shelf at Y = 8.30..8.42 (z = 16.0..19.85) for the 2 relocated aft auxiliary boats!
	_st_box(st, Vector3(0.0, 8.30, 17.95), Vector3(8.80, 0.24, 3.85), c_foredeck)
	for side_sign: float in [-1.0, 1.0]:
		_st_strut(st, Vector3(side_sign * 4.25, 7.20, 16.18), Vector3(side_sign * 4.25, 8.24, 19.55), 0.11, c_white_sh)
		_st_strut(st, Vector3(side_sign * 2.15, 7.55, 16.18), Vector3(side_sign * 2.15, 8.24, 19.55), 0.10, c_white_sh)
	_add_2tier_railing(st, Vector3(-4.30, 8.42, 19.78), Vector3(4.30, 8.42, 19.78), 0.90, 5, c_rail_metal)
	# Intermediate Deck 2 Tier (Y = 8.34..11.36m):
	# - Port Equipment Bay & Starboard Stairwell House stay strictly <= 11.36m behind z=-1.96 -> 100% unobstructed aft Bridge glass!
	# - Forward Deck 2 Deckhouse supports Raised Bridge (Y=11.40m) & Cantilevered Bridge Wing struts, leaving hollow shaft for Deck 2 Landing + Flight 2!
	_st_box(st, Vector3( 4.26, 9.78, -0.02), Vector3(0.26, 2.88, 3.88), c_white)
	_st_box(st, Vector3( 1.68, 9.78, -0.02), Vector3(0.22, 2.88, 3.88), c_white)
	_st_box(st, Vector3( 2.97, 9.78,  1.80), Vector3(2.82, 2.88, 0.24), c_white)
	_st_box(st, Vector3( 2.97, 11.24, -0.02), Vector3(2.86, 0.24, 3.92), c_white_hi) # Roof top = 11.36m (< 11.40m!)
	_st_box(st, Vector3(-2.75, 9.78,  0.10), Vector3(2.85, 2.88, 3.60), c_white)
	_st_box(st, Vector3(-2.75, 11.29, 0.10), Vector3(2.90, 0.14, 3.66), c_white_hi) # Roof top = 11.36m (< 11.40m!)
	_st_box(st, Vector3( 0.00, 8.30, -0.10), Vector3(3.10, 0.24, 3.80), c_foredeck)
	# Forward Deck 2 supporting block under Bridge (faceted matching Bridge planform; hollow at x in [1.72..4.18], z in [-5.60..-1.96] for Landing + Flight 2!)
	_st_box(st, Vector3( 0.00, 9.84, -8.80), Vector3(7.60, 3.00, 0.90), c_white)
	_st_box(st, Vector3(-4.08, 9.84, -8.70), Vector3(1.38, 3.00, 0.28), c_white, Vector3(0.0,  0.66, 0.0))
	_st_box(st, Vector3( 4.08, 9.84, -8.70), Vector3(1.38, 3.00, 0.28), c_white, Vector3(0.0, -0.66, 0.0))
	_st_box(st, Vector3( 0.00, 9.84, -7.00), Vector3(8.90, 3.00, 2.70), c_white)
	_st_box(st, Vector3(-1.385, 9.84, -3.805), Vector3(6.13, 3.00, 3.69), c_white)
	_st_box(st, Vector3( 4.32, 9.84, -3.805), Vector3(0.26, 3.00, 3.69), c_white)
	# Deck 2 crisp dark rectangular portholes & shadow cornice molding
	for d2x: float in [-2.40, 0.0, 2.40]:
		_st_box(st, Vector3(d2x, 9.95, -9.28), Vector3(0.88, 0.42, 0.10), c_dark_recess)
	for side_sign: float in [-1.0, 1.0]:
		for d2z: float in [-7.65, -6.15, -3.65]:
			_st_box(st, Vector3(side_sign * 4.46, 9.95, d2z), Vector3(0.10, 0.42, 0.88), c_dark_recess)
		_st_box(st, Vector3(side_sign * 4.48, 11.30, -5.15), Vector3(0.10, 0.10, 6.40), c_white_hi)

	# --------------------------------------------------------------------------
	# E. RAISED 360-DEG REVERSE-RAKED PANORAMIC GLASS BRIDGE (Y=11.40..14.40m) & WINGS
	# --------------------------------------------------------------------------
	# Bridge floor slab (top = 11.37 cleanly below interior finish 11.40; leaves SE Flight 2 stairwell opening x in [1.76..3.24], z in [-5.55..-2.15] OPEN!)
	_st_box(st, Vector3( 0.00, 11.25, -7.435), Vector3(8.90, 0.24, 3.77), c_white_sh)
	_st_box(st, Vector3(-1.345, 11.25, -3.755), Vector3(6.21, 0.24, 3.59), c_white_sh)
	_st_box(st, Vector3( 3.845, 11.25, -3.755), Vector3(1.21, 0.24, 3.59), c_white_sh)
	_st_box(st, Vector3( 2.50, 11.25, -2.055), Vector3(1.48, 0.24, 0.19), c_white_sh)

	# Lower Bridge Front & Angled Corner Waist Walls (Y = 11.40 .. 12.48m)
	_st_box(st, Vector3(0.0, 11.94, -9.24), Vector3(7.60, 1.08, 0.28), c_white, Vector3(-0.08, 0.0, 0.0))
	_st_box(st, Vector3(-4.08, 11.94, -8.70), Vector3(1.38, 1.08, 0.28), c_white, Vector3(0.0,  0.66, 0.0))
	_st_box(st, Vector3( 4.08, 11.94, -8.70), Vector3(1.38, 1.08, 0.28), c_white, Vector3(0.0, -0.66, 0.0))

	# Side Bridge Waist Walls (Y = 11.40 .. 12.48m, leaving OPEN wing doors at z in [-6.4 .. -4.4])
	# V6.0.1: Full-length continuous side upper header beams + forward/chamfer header beams seal 100% up to roof Y=14.08!
	for side_sign: float in [-1.0, 1.0]:
		var sx: float = side_sign * 4.42
		_st_box(st, Vector3(sx, 11.94, -7.45), Vector3(0.24, 1.08, 2.05), c_white)
		_st_box(st, Vector3(sx, 11.94, -3.20), Vector3(0.24, 1.08, 2.40), c_white)
		_st_box(st, Vector3(side_sign * 4.50, 14.02, -5.15), Vector3(0.28, 0.22, 6.76), c_white)
		_st_box(st, Vector3(sx, 12.74, -6.42), Vector3(0.28, 2.68, 0.10), c_mullion)
		_st_box(st, Vector3(sx, 12.74, -4.38), Vector3(0.28, 2.68, 0.10), c_mullion)
		# Angled forward-chamfer upper header beam sealing corner glass top (Y=13.92) flush into roof (Y=14.08)
		_st_box(st, Vector3(side_sign * 4.10, 14.02, -9.01), Vector3(1.52, 0.22, 0.28), c_white, Vector3(0.0, -side_sign * 0.66, 0.0))
	# Forward upper header beam sealing front panoramic windshield top (Y=13.92) cleanly into roof (Y=14.08)
	_st_box(st, Vector3(0.0, 14.02, -9.56), Vector3(7.56, 0.22, 0.26), c_white)

	# FULL-WIDTH Aft Bridge Waist Wall & Upper Header (x in [-4.45..+4.45], z = -1.96; 100% glass band Y=12.48..13.92!)
	_st_box(st, Vector3(0.0, 11.94, -1.96), Vector3(8.90, 1.08, 0.24), c_white)
	_st_box(st, Vector3(0.0, 14.06, -1.84), Vector3(9.06, 0.28, 0.24), c_white)

	# 360-Degree Reverse-Raked Anti-Glare Slim Mullions (Y = 12.48 .. 13.92m, slender 0.11..0.14m profile!)
	# Wide 4.10m central forward panoramic window kept unobstructed for crystal-clear helm view!
	for mx: float in [-3.68, -2.05, 2.05, 3.68]:
		_st_strut(st, Vector3(mx, 12.48, -9.28), Vector3(mx, 13.92, -9.56), 0.055, c_mullion)
	# Horizontal dark upper/lower forward window frame gaskets
	_st_box(st, Vector3(0.0, 12.48, -9.28), Vector3(7.45, 0.06, 0.09), c_mullion)
	_st_box(st, Vector3(0.0, 13.92, -9.56), Vector3(7.45, 0.07, 0.10), c_mullion)
	# 4 Crisp Marine Windshield Wipers (pantograph arms resting along reverse-raked forward windshield)
	for wx_p: float in [-2.85, -1.25, 1.25, 2.85]:
		var wip_top := Vector3(wx_p, 13.86, -9.59)
		var wip_mid := Vector3(wx_p + (0.14 if wx_p < 0.0 else -0.14), 13.22, -9.46)
		var wip_bot := Vector3(wx_p + (0.14 if wx_p < 0.0 else -0.14), 12.68, -9.35)
		_st_box(st, wip_top, Vector3(0.11, 0.07, 0.07), c_mullion)
		_st_strut(st, wip_top, wip_mid, 0.014, c_mullion)
		_st_strut(st, wip_mid + Vector3(0.0, 0.22, -0.04), wip_bot, 0.018, c_dark_recess)

	# Port & Starboard Reverse-Raked Side Mullions + Sealed Chamfer Corner Mullions & Gaskets
	for side_sign: float in [-1.0, 1.0]:
		# Forward chamfer corner reverse-raked mullion matching exact corner/side glass seam (-8.30 -> -8.46, 0cm gap!)
		_st_strut(st, Vector3(side_sign * 4.42, 12.48, -8.30), Vector3(side_sign * 4.52, 13.92, -8.46), 0.068, c_mullion)
		for mz: float in [-7.35, -3.20]:
			_st_strut(st, Vector3(side_sign * 4.42, 12.48, mz), Vector3(side_sign * 4.52, 13.92, mz), 0.055, c_mullion)
		# Rear corner reverse-raked slender mullion (0.14m) joining side & rear panoramic glass seamlessly
		_st_strut(st, Vector3(side_sign * 4.42, 12.48, -1.96), Vector3(side_sign * 4.52, 13.92, -1.84), 0.068, c_mullion)
		# Chamfer lower & upper frame gaskets bridging front windshield <-> forward side window
		_st_strut(st, Vector3(side_sign * 3.68, 12.48, -9.28), Vector3(side_sign * 4.42, 12.48, -8.30), 0.050, c_mullion)
		_st_strut(st, Vector3(side_sign * 3.68, 13.92, -9.56), Vector3(side_sign * 4.52, 13.92, -8.46), 0.055, c_mullion)
		_st_box(st, Vector3(side_sign * 4.42, 12.48, -7.38), Vector3(0.09, 0.06, 1.92), c_mullion)
		_st_box(st, Vector3(side_sign * 4.52, 13.92, -7.45), Vector3(0.10, 0.07, 2.06), c_mullion)
		_st_box(st, Vector3(side_sign * 4.42, 12.48, -3.16), Vector3(0.09, 0.06, 2.42), c_mullion)
		_st_box(st, Vector3(side_sign * 4.52, 13.92, -3.10), Vector3(0.10, 0.07, 2.54), c_mullion)

	# Full-Width Rear Panoramic Glass Slender Mullions (0.14m) & Gaskets (x in [-4.30..+4.30], z = -1.96 -> -1.84)
	for amx: float in [-2.65, -0.90, 0.90, 2.65]:
		_st_strut(st, Vector3(amx, 12.48, -1.96), Vector3(amx, 13.92, -1.84), 0.068, c_mullion)
	_st_box(st, Vector3(0.0, 12.48, -1.96), Vector3(8.86, 0.06, 0.09), c_mullion)
	_st_box(st, Vector3(0.0, 13.92, -1.84), Vector3(9.04, 0.07, 0.10), c_mullion)

	# Bridge Roof Deck (Y = 14.08 .. 14.40m) & Signature Reverse-Raked Anti-Glare Eyebrow Visors
	_st_box(st, Vector3(0.0, 14.24, -5.72), Vector3(9.55, 0.32, 7.90), c_white_hi)
	_st_box(st, Vector3(0.0, 14.08, -9.76), Vector3(8.75, 0.20, 0.80), c_white_hi, Vector3(0.16, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 13.98, -9.80), Vector3(8.50, 0.06, 0.62), c_mullion, Vector3(0.16, 0.0, 0.0)) # Dark anti-glare underside
	_st_box(st, Vector3(0.0, 14.08, -1.68), Vector3(9.15, 0.16, 0.42), c_white_hi, Vector3(-0.14, 0.0, 0.0)) # Aft anti-glare eaves
	_st_box(st, Vector3(0.0, 14.00, -1.66), Vector3(8.95, 0.05, 0.34), c_mullion, Vector3(-0.14, 0.0, 0.0))
	# 2-Tier Bridge Roof Perimeter Safety Railings (around mast & red fire water cannons, Y = 14.40m)
	_add_2tier_railing(st, Vector3(-4.28, 14.40, -8.98), Vector3( 4.28, 14.40, -8.98), 0.92, 5, c_white_hi)
	_add_2tier_railing(st, Vector3(-4.28, 14.40, -8.98), Vector3(-4.28, 14.40, -2.10), 0.92, 4, c_white_hi)
	_add_2tier_railing(st, Vector3( 4.28, 14.40, -8.98), Vector3( 4.28, 14.40, -2.10), 0.92, 4, c_white_hi)
	_add_2tier_railing(st, Vector3(-4.28, 14.40, -2.10), Vector3( 4.28, 14.40, -2.10), 0.92, 5, c_white_hi)
	# Red Fire Water Cannon Supply Riser Pedestals at x = +-2.80, z = -7.60 (atop Bridge Roof Y = 14.40m)
	for side_sign: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(side_sign * 2.80, 14.50, -7.60), 0.25, 0.21, 0.36, c_red_pipe, 10)
		_st_cyl(st, Vector3(side_sign * 2.80, 14.38, -7.60), 0.38, 0.38, 0.10, c_white_sh, 10)
		_st_cyl(st, Vector3(side_sign * 2.80, 14.62, -7.60), 0.29, 0.29, 0.05, c_steel, 10) # Bolted flange collar

	# Port & Starboard Cantilevered Bridge Wings (raised +3.00m to floor Y = 11.40m!) w/ Wing Control Pedestals & Nav Light Housings
	for side_sign: float in [-1.0, 1.0]:
		var wx_c: float = side_sign * 5.46
		var wx_out: float = side_sign * 6.44
		# Wing floor deck (top Y = 11.40m)
		_st_box(st, Vector3(wx_c, 11.28, -5.45), Vector3(2.18, 0.24, 3.98), c_foredeck)
		# Sleek aerodynamic angled underside wing fairing bracket anchored cleanly into Deck 2 side wall
		_st_box(st, Vector3(side_sign * 5.36, 10.62, -5.45), Vector3(1.68, 0.34, 3.35), c_white_sh, Vector3(0.0, 0.0, side_sign * 0.44))
		_st_strut(st, Vector3(side_sign * 4.45, 10.15, -7.15), Vector3(side_sign * 6.32, 11.22, -7.15), 0.10, c_white)
		_st_strut(st, Vector3(side_sign * 4.45, 10.15, -3.75), Vector3(side_sign * 6.32, 11.22, -3.75), 0.10, c_white)
		# Wraparound white aerodynamic wind-dodger bulwark (front, outer, aft)
		_st_box(st, Vector3(wx_c, 11.95, -7.40), Vector3(2.12, 1.10, 0.16), c_white)
		_st_box(st, Vector3(wx_out, 11.95, -5.45), Vector3(0.16, 1.10, 3.98), c_white)
		_st_box(st, Vector3(wx_c, 11.95, -3.50), Vector3(2.12, 1.10, 0.16), c_white)
		# Crisp dark-navy cap rail
		_st_box(st, Vector3(wx_out, 12.53, -5.45), Vector3(0.22, 0.07, 4.04), c_navy_trim)
		_st_box(st, Vector3(wx_c, 12.53, -7.40), Vector3(2.16, 0.07, 0.22), c_navy_trim)
		# Detailed Wing Control Pedestal (steel grey-blue docking console + twin mini levers + guard rail!)
		var wp_x: float = side_sign * 5.82
		_st_box(st, Vector3(wp_x, 11.88, -6.58), Vector3(0.56, 0.94, 0.46), c_console_wg)
		_st_box(st, Vector3(wp_x, 12.40, -6.62), Vector3(0.60, 0.10, 0.50), c_steel, Vector3(0.26, 0.0, 0.0))
		_st_cyl(st, Vector3(wp_x - 0.12, 12.52, -6.60), 0.014, 0.014, 0.16, c_rail_metal, 6)
		_st_cyl(st, Vector3(wp_x + 0.12, 12.52, -6.60), 0.014, 0.014, 0.16, c_rail_metal, 6)
		_st_box(st, Vector3(wp_x, 12.38, -6.32), Vector3(0.56, 0.04, 0.04), c_rail_metal)
		# Navigation light wingbox housing (emissive red/green lenses sit inside CSB_EmissiveLights)
		_st_box(st, Vector3(side_sign * 6.58, 12.54, -7.18), Vector3(0.24, 0.30, 0.46), c_mullion)

	# --------------------------------------------------------------------------
	# F. ICONIC DAMEN 3-TIER SLIM LATTICE RADAR MAST + 2 SATCOM RADOMES + WHIPS (+3.00m)
	# --------------------------------------------------------------------------
	var mast_tiers: Array[Array] = [
		[14.35, 1.28, 1.08],  # Base seated into raised bridge roof (14.40m)
		[18.20, 0.94, 0.78],  # Tier 1: Lower X-band radar platform
		[21.85, 0.62, 0.52],  # Tier 2: Upper S-band radar platform
		[25.10, 0.34, 0.30],  # Tier 3: Masthead sensor platform
		[27.05, 0.12, 0.12],  # Topmast truck
	]
	var mast_z: float = -5.20
	for ti: int in range(mast_tiers.size() - 1):
		var y0: float = float(mast_tiers[ti][0]); var x0: float = float(mast_tiers[ti][1]); var z0: float = float(mast_tiers[ti][2])
		var y1: float = float(mast_tiers[ti + 1][0]); var x1: float = float(mast_tiers[ti + 1][1]); var z1: float = float(mast_tiers[ti + 1][2])
		var ym: float = (y0 + y1) * 0.5
		var seg_h: float = y1 - y0
		# Slim tapered enclosed Damen cable spine
		_st_cyl(st, Vector3(0.0, ym, mast_z), x0 * 0.36, x1 * 0.36, seg_h, c_white_hi, 8)
		# 4 tapered slim corner lattice legs
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var pa := Vector3(cx * x0, y0, mast_z + cz * z0)
				var pb := Vector3(cx * x1, y1, mast_z + cz * z1)
				_st_strut(st, pa, pb, 0.068, c_white)
		# Tier platform deck collar
		_st_box(st, Vector3(0.0, y1, mast_z), Vector3(x1 * 2.35, 0.13, z1 * 2.35), c_white_hi)
		# Crisp 4-face X-bracing lattice struts (front, aft, port, starboard!)
		_st_strut(st, Vector3(-x0, y0, mast_z - z0), Vector3( x1, y1, mast_z - z1), 0.036, c_white_sh)
		_st_strut(st, Vector3( x0, y0, mast_z - z0), Vector3(-x1, y1, mast_z - z1), 0.036, c_white_sh)
		_st_strut(st, Vector3(-x0, y0, mast_z + z0), Vector3( x1, y1, mast_z + z1), 0.036, c_white_sh)
		_st_strut(st, Vector3( x0, y0, mast_z + z0), Vector3(-x1, y1, mast_z + z1), 0.036, c_white_sh)
		_st_strut(st, Vector3(-x0, y0, mast_z - z0), Vector3(-x1, y1, mast_z + z1), 0.032, c_white_sh)
		_st_strut(st, Vector3(-x0, y0, mast_z + z0), Vector3(-x1, y1, mast_z - z1), 0.032, c_white_sh)
		_st_strut(st, Vector3( x0, y0, mast_z - z0), Vector3( x1, y1, mast_z + z1), 0.032, c_white_sh)
		_st_strut(st, Vector3( x0, y0, mast_z + z0), Vector3( x1, y1, mast_z - z1), 0.032, c_white_sh)

	# Aft mast maintenance ladder rails
	for lx: float in [-0.22, 0.22]:
		_st_strut(st, Vector3(lx, 14.40, mast_z + 1.12), Vector3(lx * 0.7, 25.05, mast_z + 0.34), 0.024, c_rail_metal)

	# Forward Lower X-Band Radar Platform Bracket (supports radars[0] at (0, 18.65, -6.05))
	_st_box(st, Vector3(0.0, 18.25, -5.88), Vector3(1.62, 0.16, 1.38), c_white_hi)
	_st_strut(st, Vector3(-0.75, 17.35, -5.90), Vector3(-0.75, 18.22, -6.45), 0.045, c_white)
	_st_strut(st, Vector3( 0.75, 17.35, -5.90), Vector3( 0.75, 18.22, -6.45), 0.045, c_white)
	_st_cyl(st, Vector3(0.0, 18.46, -6.05), 0.24, 0.20, 0.28, c_white_sh, 10)
	# Upper S-Band Radar Pedestal (supports radars[1] at (0, 22.25, -5.20))
	_st_box(st, Vector3(0.0, 21.88, mast_z), Vector3(1.70, 0.18, 1.32), c_white_hi)
	_st_cyl(st, Vector3(0.0, 22.08, mast_z), 0.26, 0.22, 0.28, c_white_sh, 10)
	# Streamlined Multi-Tier Damen Yardarms / Cross-Trees + Stays
	_st_box(st, Vector3(0.0, 20.35, mast_z), Vector3(5.80, 0.10, 0.13), c_white_hi)
	_st_strut(st, Vector3(-0.78, 19.50, mast_z), Vector3(-2.60, 20.32, mast_z), 0.032, c_white_sh)
	_st_strut(st, Vector3( 0.78, 19.50, mast_z), Vector3( 2.60, 20.32, mast_z), 0.032, c_white_sh)
	_st_box(st, Vector3(0.0, 23.65, mast_z), Vector3(4.30, 0.085, 0.11), c_white_hi)
	_st_box(st, Vector3(0.0, 25.85, mast_z), Vector3(2.45, 0.07, 0.09), c_white_hi)
	# Yardarm GPS/ESM sensor pods & wind anemometer mast
	for sx: float in [-2.65, 2.65]:
		_st_cyl(st, Vector3(sx, 20.60, mast_z), 0.08, 0.11, 0.36, c_white_hi, 8)
	# Mast top lightning rod & aft angled flag gaff (anchored cleanly to Vietnam flag hoist at z = -4.70)
	_st_cyl(st, Vector3(0.0, 27.48, mast_z), 0.055, 0.022, 1.25, c_white_hi, 6)
	_st_strut(st, Vector3(0.0, 23.60, mast_z + 0.25), Vector3(0.0, 25.62, -4.70), 0.040, c_white_hi)
	# Spherical EO/IR Electro-Optical Fire-Control Sensor Turret on Forward Bridge Roof Centerline (0, 14.40, -8.15)
	_st_cyl(st, Vector3(0.0, 14.66, -8.15), 0.32, 0.24, 0.52, c_white_hi, 12)
	_st_cyl(st, Vector3(0.0, 14.94, -8.15), 0.26, 0.26, 0.08, c_steel, 12)
	_st_box(st, Vector3(-0.34, 15.22, -8.15), Vector3(0.11, 0.50, 0.24), c_white_sh)
	_st_box(st, Vector3( 0.34, 15.22, -8.15), Vector3(0.11, 0.50, 0.24), c_white_sh)
	_st_box(st, Vector3( 0.00, 14.99, -8.15), Vector3(0.76, 0.10, 0.26), c_white_sh)
	_st_sphere(st, Vector3(0.0, 15.26, -8.15), 0.34, c_white_hi, 14, 10)
	_st_box(st, Vector3(0.0, 15.26, -8.46), Vector3(0.36, 0.22, 0.10), c_dark_recess) # EO/IR optical gimbal face
	_st_cyl(st, Vector3(-0.09, 15.28, -8.50), 0.068, 0.068, 0.06, c_navy_trim, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Thermal IR lens
	_st_cyl(st, Vector3( 0.09, 15.28, -8.50), 0.054, 0.054, 0.06, c_steel_lt, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Daylight EO/Laser lens

	# Twin White SATCOM VSAT Radomes + Center Aft FleetBroadband Dome on Tapered Pedestals atop Raised Bridge Roof
	for sx: float in [-1.62, 1.62]:
		_st_cyl(st, Vector3(sx, 14.68, -3.48), 0.32, 0.22, 0.68, c_white_sh, 10)
		_st_sphere(st, Vector3(sx, 15.40, -3.48), 0.68, c_white_hi, 14, 9)
		_st_cyl(st, Vector3(sx, 14.98, -3.48), 0.58, 0.58, 0.07, c_steel_lt, 12)
		_st_cyl(st, Vector3(sx, 14.42, -3.48), 0.42, 0.40, 0.08, c_steel, 10)
	_st_cyl(st, Vector3(0.0, 14.54, -2.55), 0.20, 0.16, 0.28, c_white_sh, 10)
	_st_sphere(st, Vector3(0.0, 14.84, -2.55), 0.34, c_white_hi, 12, 8)
	_st_cyl(st, Vector3(0.0, 14.66, -2.55), 0.30, 0.30, 0.05, c_navy_trim, 10)
	# Four Slender HF/VHF Whip Communication Antennas + Aft UHF Dipole flanking Raised Bridge Roof
	for sx: float in [-3.88, 3.88]:
		_st_cyl(st, Vector3(sx, 17.95, -3.95), 0.042, 0.015, 7.10, c_white_hi, 6)
		_st_cyl(st, Vector3(sx * 0.92, 16.75, -2.18), 0.036, 0.014, 4.70, c_white_hi, 6)
		_st_cyl(st, Vector3(sx * 0.95, 14.52, -3.95), 0.10, 0.08, 0.24, c_steel, 8)

	# --------------------------------------------------------------------------
	# G. INWARD-SHIFTED TWIN FUNNEL BASES (x in [+-3.65..+-4.45] below Y=8.32m; flare outward ABOVE Y=8.35m!)
	#    Opens continuous unobstructed 1.50m side walkways aft to Helideck!
	# --------------------------------------------------------------------------
	for side_sign: float in [-1.0, 1.0]:
		# Lower funnel trunk strictly inside x in [+-3.65..+-4.45] (flush with narrowed 8.90m deckhouse!)
		_st_box(st, Vector3(side_sign * 4.05, 6.48, 14.00), Vector3(0.80, 3.68, 5.10), c_white)

		# Upper Damen outward-flaring aerodynamic funnel casing (base Y=8.35m x in [3.65..4.45] -> top Y=12.15m x in [4.02..5.55])
		var fx0_b: float = side_sign * 3.65
		var fx1_b: float = side_sign * 4.45
		var fx0_t: float = side_sign * 4.02
		var fx1_t: float = side_sign * 5.55
		var y_fb: float = 8.35
		var y_ft: float = 12.15
		var zf0_b: float = 11.40; var zf1_b: float = 16.55
		var zf0_t: float = 12.20; var zf1_t: float = 16.10

		var b_in_f  := Vector3(fx0_b, y_fb, zf0_b)
		var b_in_a  := Vector3(fx0_b, y_fb, zf1_b)
		var b_out_f := Vector3(fx1_b, y_fb, zf0_b)
		var b_out_a := Vector3(fx1_b, y_fb, zf1_b)
		var t_in_f  := Vector3(fx0_t, y_ft, zf0_t)
		var t_in_a  := Vector3(fx0_t, y_ft, zf1_t)
		var t_out_f := Vector3(fx1_t, y_ft, zf0_t)
		var t_out_a := Vector3(fx1_t, y_ft, zf1_t)

		if side_sign > 0.0:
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

		# Dark aerodynamic funnel top rim coaming (top = 12.28m!)
		var fc_x: float = side_sign * 4.78
		_st_box(st, Vector3(fc_x, 12.20, 14.15), Vector3(1.56, 0.16, 3.96), c_exhaust)

		# Lower Outboard Side Intake Louver Grille (matches flared outboard wall 4.45 -> 5.55, slope angle ~0.282 rad!)
		var lv_x: float = side_sign * (lerpf(4.45, 5.55, (9.07 - 8.35) / 3.80) + 0.03)
		_st_box(st, Vector3(lv_x, 9.07, 14.05), Vector3(0.14, 0.88, 2.72), c_dark_recess, Vector3(0.0, 0.0, -side_sign * 0.282))
		for li: int in range(4):
			var ly: float = 8.74 + float(li) * 0.22
			var lxs: float = side_sign * (lerpf(4.45, 5.55, (ly - 8.35) / 3.80) + 0.09)
			_st_box(st, Vector3(lxs, ly, 14.05), Vector3(0.06, 0.06, 2.64), c_steel_lt)

		# Aft Face Engine Intake Louver Grille w/ horizontal slats
		_st_box(st, Vector3(side_sign * 4.42, 10.25, 16.30), Vector3(1.12, 1.85, 0.16), c_dark_recess, Vector3(-0.118, 0.0, 0.0))
		for ai: int in range(5):
			var aly: float = 9.55 + float(ai) * 0.35
			var alz: float = lerpf(16.41, 16.24, float(ai) / 4.0)
			_st_box(st, Vector3(side_sign * 4.42, aly, alz), Vector3(1.06, 0.065, 0.07), c_steel_lt)

		# Twin Black Angled Exhaust Stack Pipes w/ stainless heat collars (tips <= 12.84m)
		_st_cyl(st, Vector3(side_sign * 4.56, 12.40, 13.75), 0.28, 0.24, 0.80, c_exhaust, 10, Vector3(0.20, 0.0, -side_sign * 0.06))
		_st_cyl(st, Vector3(side_sign * 4.54, 12.24, 13.71), 0.33, 0.32, 0.14, c_steel, 10, Vector3(0.20, 0.0, -side_sign * 0.06))
		_st_cyl(st, Vector3(side_sign * 5.02, 12.42, 14.68), 0.24, 0.21, 0.72, c_exhaust, 10, Vector3(0.20, 0.0, -side_sign * 0.06))
		_st_cyl(st, Vector3(side_sign * 5.00, 12.22, 14.64), 0.29, 0.28, 0.14, c_steel, 10, Vector3(0.20, 0.0, -side_sign * 0.06))

	# Open Archway Catwalk Beam bridging Twin Funnels overlooking Aft Helideck
	_st_box(st, Vector3(0.0, 10.25, 14.20), Vector3(7.60, 0.34, 2.40), c_white_hi)
	_add_2tier_railing(st, Vector3(-3.55, 10.42, 15.32), Vector3(3.55, 10.42, 15.32), 0.94, 5, c_rail_metal)
	_st_strut(st, Vector3(-3.55, 8.45, 15.80), Vector3(-2.10, 10.15, 15.20), 0.14, c_white)
	_st_strut(st, Vector3( 3.55, 8.45, 15.80), Vector3( 2.10, 10.15, 15.20), 0.14, c_white)
	# Aft superstructure bulkhead closing Room 2 & Room 3 (z = +16.15, flush w/ corridor walls x = +-1.00, 0cm corner gap!)
	_st_box(st, Vector3(-2.725, 6.50, 16.15), Vector3(3.45, 3.70, 0.28), c_white)
	_st_box(st, Vector3( 2.725, 6.50, 16.15), Vector3(3.45, 3.70, 0.28), c_white)
	_st_box(st, Vector3( 0.00, 7.90, 16.15), Vector3(2.24, 0.95, 0.30), c_white)
	_st_box(st, Vector3( 0.00, 7.50, 16.32), Vector3(2.30, 0.14, 0.24), c_gold_trim)

	# --------------------------------------------------------------------------
	# H. ELEVATED BOAT BAYS: HIGH STARBOARD RHIB (keel Y>=7.20m), PORT DAVIT MOUNTS & UPPER AFT BOATS (Y=8.42m)!
	# --------------------------------------------------------------------------
	# 1A. Starboard Midship Raised Static RHIB (keel Y = 7.20m >= 7.15m -> 2.55m clear headroom above Y=4.65m walkway!)
	var sb_x: float = 5.20
	_st_box(st, Vector3(sb_x, 7.42, 8.20), Vector3(1.16, 0.44, 4.30), c_white_hi) # Keel bottom = 7.20m!
	_st_box(st, Vector3(sb_x, 7.56, 5.75), Vector3(0.76, 0.36, 0.90), c_white_hi, Vector3(0.24, 0.0, 0.0))
	_st_cyl(st, Vector3(sb_x - 0.58, 7.74, 8.35), 0.24, 0.24, 4.10, c_orange_boat, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(sb_x + 0.58, 7.74, 8.35), 0.24, 0.24, 4.10, c_orange_boat, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_strut(st, Vector3(sb_x - 0.56, 7.74, 6.30), Vector3(sb_x, 7.82, 5.38), 0.21, c_orange_dk)
	_st_strut(st, Vector3(sb_x + 0.56, 7.74, 6.30), Vector3(sb_x, 7.82, 5.38), 0.21, c_orange_dk)
	_st_box(st, Vector3(sb_x, 8.04, 8.00), Vector3(0.66, 0.56, 0.82), c_white_sh)
	_st_box(st, Vector3(sb_x, 8.26, 7.65), Vector3(0.62, 0.28, 0.14), c_dark_recess, Vector3(-0.32, 0.0, 0.0))
	_st_strut(st, Vector3(sb_x - 0.48, 7.82, 9.75), Vector3(sb_x - 0.36, 8.58, 9.85), 0.042, c_orange_boat)
	_st_strut(st, Vector3(sb_x + 0.48, 7.82, 9.75), Vector3(sb_x + 0.36, 8.58, 9.85), 0.042, c_orange_boat)
	_st_strut(st, Vector3(sb_x - 0.36, 8.58, 9.85), Vector3(sb_x + 0.36, 8.58, 9.85), 0.042, c_orange_boat)
	for mx: float in [-0.26, 0.26]:
		_st_box(st, Vector3(sb_x + mx, 7.76, 10.52), Vector3(0.22, 0.52, 0.34), c_dark_recess)
	# Overhead Starboard Wall-Mounted Hydraulic Davit Cradles (anchored at x = +4.46, Y >= 7.18m -> 0 floor obstruction!)
	for dz: float in [5.65, 10.75]:
		_st_box(st, Vector3(4.52, 7.82, dz), Vector3(0.28, 1.24, 0.28), c_white_hi)
		_st_box(st, Vector3(5.16, 8.38, dz), Vector3(1.42, 0.22, 0.24), c_white_hi, Vector3(0.0, 0.0, -0.10))
		_st_strut(st, Vector3(4.52, 7.22, dz), Vector3(5.26, 7.26, dz), 0.07, c_steel)
		_st_strut(st, Vector3(5.42, 8.30, dz), Vector3(sb_x, 7.84, dz + (0.24 if dz < 8.0 else -0.24)), 0.02, c_rail_metal)

	# 1B. Port Midship Davit Hinge Brackets (x = -4.52, Y >= 7.15m) & Non-Blocking Wall-Mounted Control Box at (-4.60, 4.65, 5.10)
	for dz: float in [5.75, 10.65]:
		_st_box(st, Vector3(-4.50, 7.75, dz), Vector3(0.26, 1.18, 0.32), c_white_hi)
		_st_cyl(st, Vector3(-4.52, 7.25, dz), 0.14, 0.14, 0.38, c_steel, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_strut(st, Vector3(-4.46, 8.32, dz), Vector3(-4.62, 7.30, dz), 0.06, c_steel)
	# PortDavitControlBox flush on port bulkhead (x = -4.52, Y = 5.75..6.35 -> 0 walkway obstruction!)
	_st_box(st, Vector3(-4.52, 6.02, 5.10), Vector3(0.16, 0.58, 0.42), c_steel)
	_st_box(st, Vector3(-4.61, 6.02, 5.10), Vector3(0.03, 0.48, 0.34), c_dark_recess)
	_st_box(st, Vector3(-4.58, 6.32, 5.10), Vector3(0.20, 0.05, 0.44), c_white_hi)

	# 2. Relocated Twin Aft Auxiliary Boats up on Upper Boat Deck Y = 8.42m (z = 15.65..19.82 -> 3.65m clear walkway below!)
	for side_sign: float in [-1.0, 1.0]:
		var rx: float = side_sign * 2.95
		var by_deck: float = 8.42
		# Boat cradle chocks resting on Upper Deck Y = 8.42m
		_st_box(st, Vector3(rx, by_deck + 0.18, 16.95), Vector3(1.10, 0.36, 0.16), c_steel)
		_st_box(st, Vector3(rx, by_deck + 0.18, 18.85), Vector3(1.10, 0.36, 0.16), c_steel)
		# Sculpted orange auxiliary RHIB hull + inflatable sponson tubes + console + outboard (Y = 8.70..9.60)
		_st_box(st, Vector3(rx, by_deck + 0.56, 17.85), Vector3(1.18, 0.44, 3.40), c_white_hi)
		_st_cyl(st, Vector3(rx - 0.54, by_deck + 0.80, 17.95), 0.21, 0.21, 3.22, c_orange_boat, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(rx + 0.54, by_deck + 0.80, 17.95), 0.21, 0.21, 3.22, c_orange_boat, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_strut(st, Vector3(rx - 0.52, by_deck + 0.80, 16.34), Vector3(rx, by_deck + 0.86, 15.68), 0.18, c_orange_dk)
		_st_strut(st, Vector3(rx + 0.52, by_deck + 0.80, 16.34), Vector3(rx, by_deck + 0.86, 15.68), 0.18, c_orange_dk)
		_st_box(st, Vector3(rx, by_deck + 1.04, 18.08), Vector3(0.52, 0.52, 0.58), c_dark_recess)
		_st_box(st, Vector3(rx, by_deck + 0.80, 19.62), Vector3(0.28, 0.48, 0.32), c_dark_recess)
		# Compact Slewing Hydraulic Davit Crane mounted on Upper Boat Deck Y = 8.42m
		_st_cyl(st, Vector3(side_sign * 4.08, by_deck + 1.15, 19.35), 0.15, 0.13, 2.30, c_white_hi, 8)
		_st_strut(st, Vector3(side_sign * 4.08, by_deck + 2.25, 19.35), Vector3(side_sign * 3.15, by_deck + 1.98, 17.75), 0.10, c_white_hi)
		_st_strut(st, Vector3(side_sign * 4.08, by_deck + 1.35, 19.25), Vector3(side_sign * 3.50, by_deck + 2.02, 18.40), 0.048, c_steel)

	# --------------------------------------------------------------------------
	# I. AFT HELIDECK ANGLED METALLIC PERIMETER SAFETY NETTING
	# --------------------------------------------------------------------------
	var net_y: float = HELIDECK_Y + 0.06
	for side_sign: float in [-1.0, 1.0]:
		var prev_out := Vector3.ZERO
		var prev_mid := Vector3.ZERO
		var z_pts: Array[float] = [21.0, 24.5, 28.0, 31.5, 34.8, 37.6, 39.2]
		for zi: int in range(z_pts.size()):
			var pz: float = z_pts[zi]
			var s_q: Dictionary = _query_white_hull_surface(pz, HELIDECK_Y, side_sign)
			var base_p := Vector3((s_q["pos"] as Vector3).x, net_y, pz)
			var tip_p: Vector3 = base_p + Vector3(side_sign * 1.18, 0.34, 0.0)
			var mid_p: Vector3 = base_p.lerp(tip_p, 0.52)
			_st_strut(st, base_p, tip_p, 0.048, c_rail_metal)
			_st_box(st, base_p + Vector3(0.0, 0.50, 0.0), Vector3(0.045, 1.00, 0.045), c_rail_metal)
			if zi > 0:
				var p_prev_base: Vector3 = prev_out - Vector3(side_sign * 1.18, 0.34, 0.0)
				_st_strut(st, prev_out, tip_p, 0.045, c_rail_metal)
				_st_strut(st, prev_mid, mid_p, 0.028, c_net_steel)
				_st_strut(st, p_prev_base + Vector3(0.0, 0.96, 0.0), base_p + Vector3(0.0, 0.96, 0.0), 0.036, c_rail_metal)
				_st_strut(st, p_prev_base + Vector3(0.0, 0.52, 0.0), base_p + Vector3(0.0, 0.52, 0.0), 0.026, c_net_steel)
				_st_strut(st, p_prev_base, tip_p, 0.022, c_net_steel)
				_st_strut(st, prev_out, base_p, 0.022, c_net_steel)
			prev_out = tip_p
			prev_mid = mid_p

	# Stern Transom Perimeter Safety Netting (z = +39.85, x in [-4.05 .. +4.05])
	var x_pts: Array[float] = [-4.05, -2.70, -1.35, 0.0, 1.35, 2.70, 4.05]
	var prev_st_out := Vector3.ZERO
	var prev_st_mid := Vector3.ZERO
	for xi: int in range(x_pts.size()):
		var px: float = x_pts[xi]
		var base_p := Vector3(px, net_y, 39.85)
		var tip_p: Vector3 = base_p + Vector3(0.0, 0.34, 1.14)
		var mid_p: Vector3 = base_p.lerp(tip_p, 0.52)
		_st_strut(st, base_p, tip_p, 0.048, c_rail_metal)
		_st_box(st, base_p + Vector3(0.0, 0.50, 0.0), Vector3(0.045, 1.00, 0.045), c_rail_metal)
		if xi > 0:
			var prev_base: Vector3 = prev_st_out - Vector3(0.0, 0.34, 1.14)
			_st_strut(st, prev_st_out, tip_p, 0.045, c_rail_metal)
			_st_strut(st, prev_st_mid, mid_p, 0.028, c_net_steel)
			_st_strut(st, prev_base + Vector3(0.0, 0.96, 0.0), base_p + Vector3(0.0, 0.96, 0.0), 0.036, c_rail_metal)
			_st_strut(st, prev_base + Vector3(0.0, 0.52, 0.0), base_p + Vector3(0.0, 0.52, 0.0), 0.026, c_net_steel)
			_st_strut(st, prev_base, tip_p, 0.022, c_net_steel)
			_st_strut(st, prev_st_out, base_p, 0.022, c_net_steel)
		prev_st_out = tip_p
		prev_st_mid = mid_p

	# Underwater Twin Propeller Shaft Skegs, V-Struts, Bilge Keels & Hull Fairlead Chocks
	for side_sign: float in [-1.0, 1.0]:
		var sx: float = side_sign * 2.55
		_st_cyl(st, Vector3(sx, -2.22, 31.60), 0.24, 0.20, 6.20, c_burg_dk, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_strut(st, Vector3(sx, -2.22, 33.40), Vector3(sx - side_sign * 0.65, -1.60, 33.40), 0.14, c_burg_dk)
		_st_strut(st, Vector3(sx, -2.22, 33.40), Vector3(sx + side_sign * 0.55, -1.55, 33.40), 0.14, c_burg_dk)
		# Hydrodynamic bilge keel stabilizer fin amidships
		_st_box(st, Vector3(side_sign * 5.95, -2.28, 3.00), Vector3(0.46, 0.09, 22.00), c_burg_dk, Vector3(0.0, 0.0, side_sign * 0.48))
		# Hull side mooring fairlead chock recesses matching Finger Pier 3 East hawsers
		for cz: float in [-27.5, -12.0, 13.0, 29.5]:
			var qm: Dictionary = _query_white_hull_surface(cz, 4.70 if cz > 0.0 else 5.50, side_sign)
			var mp: Vector3 = (qm["pos"] as Vector3) + (qm["normal"] as Vector3) * 0.04
			_st_box(st, mp, Vector3(0.24, 0.34, 0.72), c_dark_recess)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = m
	return m


static func _add_2tier_railing(
	st: SurfaceTool,
	p_start: Vector3,
	p_end: Vector3,
	height: float,
	spans: int,
	col: Color
) -> void:
	var h_mid: float = height * 0.52
	_st_strut(st, p_start + Vector3(0.0, height, 0.0), p_end + Vector3(0.0, height, 0.0), 0.024, col)
	_st_strut(st, p_start + Vector3(0.0, h_mid, 0.0),  p_end + Vector3(0.0, h_mid, 0.0),  0.018, col)
	for i: int in range(spans + 1):
		var u: float = float(i) / float(maxi(1, spans))
		var bp: Vector3 = p_start.lerp(p_end, u)
		_st_strut(st, bp, bp + Vector3(0.0, height, 0.0), 0.022, col)


# ==============================================================================
# 2. HIGH-RES CONFORMAL LIVERY, "CSB 8002", FUNNEL VIETNAM FLAGS & HELIDECK H (1 DC)
# ==============================================================================

static func _get_or_build_livery_mesh() -> ArrayMesh:
	if _cached_livery_mesh != null:
		return _cached_livery_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Atlas UV constants (1024x1024 RGBA8):
	# Patch A: Diagonal Dark-Navy + Bold Orange-Red Coast Guard Stripes (x: 0..448,   y: 0..240)
	# Patch B: Vietnam Coast Guard Shield Emblem                        (x: 448..656, y: 0..240)
	# Patch C: Crisp Bold "CSB 8002" Hull Marking                       (x: 656..1024,y: 0..240)
	# Patch D: Bold "VIETNAM COAST GUARD"                               (x: 0..1024,  y: 256..432)
	# Patch E: Bold "CẢNH SÁT BIỂN VIỆT NAM"                            (x: 0..1024,  y: 448..576)
	# Patch F: Prominent Bright Red-Gold Vietnam National Flag          (x: 0..288,   y: 592..784)
	# Patch G: Aft Helideck Aiming Circle + Giant Yellow "H"            (x: 320..736, y: 592..1008)
	# Patch H: Medbay Crisp Red Cross Emblem                            (x: 768..960, y: 592..784)

	var inv: float = 1.0 / 1024.0

	for side_sign: float in [-1.0, 1.0]:
		# 1. Bold Diagonal Coast Guard Blue + Orange Racing Stripes (conforms cleanly to curved Damen hull!)
		_add_hull_conformal_decal(
			st, side_sign,
			-18.8, -11.4,
			0.28, 5.20,
			8, 5,
			Rect2(4.0 * inv, 4.0 * inv, 440.0 * inv, 232.0 * inv),
			side_sign < 0.0,
			0.044
		)

		# 2. Vietnam Coast Guard Shield Emblem centered inside wide orange diagonal stripe
		_add_hull_conformal_decal(
			st, side_sign,
			-17.25, -14.85,
			1.60, 3.65,
			4, 3,
			Rect2(452.0 * inv, 4.0 * inv, 200.0 * inv, 232.0 * inv),
			false,
			0.066
		)

		# 3. Crisp Bold Dark-Navy "CSB 8002" Bow Hull Markings on Port & Starboard (never mirrored!)
		_add_hull_conformal_decal(
			st, side_sign,
			-28.9, -19.5,
			2.10, 4.10,
			8, 3,
			Rect2(660.0 * inv, 8.0 * inv, 360.0 * inv, 224.0 * inv),
			false,
			0.056
		)

		# 4. Bold Dark-Navy "VIETNAM COAST GUARD" along lower white hull aft of stripes
		_add_hull_conformal_decal(
			st, side_sign,
			-10.2, 14.8,
			1.25, 3.35,
			10, 3,
			Rect2(4.0 * inv, 260.0 * inv, 1016.0 * inv, 168.0 * inv),
			false,
			0.052
		)

		# 5. Bold Dark-Navy "CẢNH SÁT BIỂN VIỆT NAM" placed cleanly forward of Port/Stbd Davit bay (z = -8.60..+4.00, Y = 7.45..8.22)
		#    Zero obstruction from Port/Stbd RHIBs (z >= 4.40), Davit arms (z >= 5.65) or CIC doorway jambs (Y <= 7.44)!
		var sx_sup: float = side_sign * 4.50
		var u0_e: float = 4.0 * inv; var u1_e: float = 1020.0 * inv
		var v0_e: float = 452.0 * inv; var v1_e: float = 572.0 * inv
		if side_sign > 0.0:
			_st_uv_quad(
				st,
				Vector3(sx_sup, 7.45,  4.00), Vector3(sx_sup, 8.22,  4.00),
				Vector3(sx_sup, 8.22, -8.60), Vector3(sx_sup, 7.45, -8.60),
				Vector2(u0_e, v1_e), Vector2(u0_e, v0_e), Vector2(u1_e, v0_e), Vector2(u1_e, v1_e)
			)
		else:
			_st_uv_quad(
				st,
				Vector3(sx_sup, 7.45, -8.60), Vector3(sx_sup, 8.22, -8.60),
				Vector3(sx_sup, 8.22,  4.00), Vector3(sx_sup, 7.45,  4.00),
				Vector2(u0_e, v1_e), Vector2(u0_e, v0_e), Vector2(u1_e, v0_e), Vector2(u1_e, v1_e)
			)

		# 6. Prominent Vietnamese National Flag painted cleanly on outboard flared face of BOTH Twin Funnels!
		#    Funnel outboard face slopes outward from x = 4.45 (y=8.35) to x = 5.55 (y=12.15):
		#    At fy_b = 9.75 -> x = 4.855 (+0.055 proud = 4.910); at fy_t = 11.55 -> x = 5.376 (+0.055 proud = 5.431)
		var fx_b: float = side_sign * 4.910
		var fx_t: float = side_sign * 5.431
		var fy_b: float = 9.75; var fy_t: float = 11.55
		var fz_f: float = 12.60; var fz_a: float = 15.30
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

	# 7. Transom Stern Centered "CSB 8002" (z = +40.06, facing +Z)
	var u0_c: float = 660.0 * inv; var u1_c: float = 1020.0 * inv
	var v0_c: float = 8.0 * inv; var v1_c: float = 232.0 * inv
	_st_uv_quad(
		st,
		Vector3(-1.85, 1.38, 40.06), Vector3(-1.85, 2.38, 40.06),
		Vector3( 1.85, 2.38, 40.06), Vector3( 1.85, 1.38, 40.06),
		Vector2(u0_c, v1_c), Vector2(u0_c, v0_c), Vector2(u1_c, v0_c), Vector2(u1_c, v1_c)
	)

	# 8. Aft Helideck Crisp Aiming Circle + Giant Yellow "H" + Safety Brackets (centered at (0, 4.625, +29.5)!)
	var u0_h: float = 324.0 * inv; var u1_h: float = 732.0 * inv
	var v0_h: float = 596.0 * inv; var v1_h: float = 1004.0 * inv
	var hc := Vector3(0.0, HELIDECK_Y + 0.025, 29.50)
	var hr: float = 5.40
	_st_uv_quad(
		st,
		hc + Vector3(-hr, 0.0,  hr), hc + Vector3(-hr, 0.0, -hr),
		hc + Vector3( hr, 0.0, -hr), hc + Vector3( hr, 0.0,  hr),
		Vector2(u0_h, v1_h), Vector2(u0_h, v0_h), Vector2(u1_h, v0_h), Vector2(u1_h, v1_h)
	)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_livery_mat())
	_cached_livery_mesh = m
	return m


## Generates a curved grid of UV quads strictly conforming to the 20-station Damen white hull surface!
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
		for ri: int in range(rows):
			var v_bot: float = uv_rect.position.y + (1.0 - float(ri) / float(rows)) * uv_rect.size.y
			var v_top: float = uv_rect.position.y + (1.0 - float(ri + 1) / float(rows)) * uv_rect.size.y
			var p0: Vector3 = pts[ci][ri]
			var p1: Vector3 = pts[ci][ri + 1]
			var p2: Vector3 = pts[ci + 1][ri + 1]
			var p3: Vector3 = pts[ci + 1][ri]
			_st_uv_quad(
				st,
				p0, p1, p2, p3,
				Vector2(uu0, v_bot), Vector2(uu0, v_top), Vector2(uu1, v_top), Vector2(uu1, v_bot)
			)


# ==============================================================================
# 3A. COMPARTMENT 1: AUTHENTIC DAMEN INTEGRATED BRIDGE SYSTEM (IBS) INTERIOR (1 DC)
# ==============================================================================

static func _get_or_build_interior_mesh() -> ArrayMesh:
	if _cached_interior_mesh != null:
		return _cached_interior_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic Damen IBS Steel Grey-Blue Bridge Palette (matte PBR)
	var c_ceiling     := Color(0.86, 0.89, 0.91)
	var c_floor_br    := Color(0.24, 0.28, 0.33)
	var c_ibs_body    := Color(0.24, 0.30, 0.37)  # Damen steel grey-blue wraparound console
	var c_ibs_top     := Color(0.32, 0.39, 0.46)  # Chamfered upper console panel
	var c_ibs_dark    := Color(0.14, 0.17, 0.21)  # Anti-glare bezels, wrist rest & EOT slot housing
	var c_wood        := Color(0.50, 0.34, 0.20)  # Marine chart table teak cabinet
	var c_wood_lt     := Color(0.62, 0.44, 0.26)  # Chart table rim
	var c_brass       := Color(0.84, 0.68, 0.24)  # Brass dividers, ruler hinge & stair rail trim
	var c_leather     := Color(0.14, 0.17, 0.22)  # Dark marine leather captain/officer seats
	var c_leather_hi  := Color(0.20, 0.24, 0.30)  # Sculpted leather bolsters
	var c_rail        := Color(0.80, 0.83, 0.86)  # Brushed steel guard rail
	var c_white_lock  := Color(0.84, 0.86, 0.88)  # Lifejacket locker steel
	var c_orange_solas:= Color(0.94, 0.34, 0.08)  # SOLAS lifebuoy & lifejacket safety trim
	var c_red         := Color(0.84, 0.15, 0.14)  # Emergency latch & fire switches
	var c_lens_blue   := Color(0.18, 0.42, 0.56)  # Binocular objective lenses

	# --------------------------------------------------------------------------
	# FLOOR, CEILING SOFFIT & FORWARD/REAR WINDOW SILL LEDGES (RAISED +3.00m -> Y=11.40m)
	# --------------------------------------------------------------------------
	# Bridge interior floor finish split cleanly around SE Flight 2 stairwell opening (x in [1.76..3.24], z in [-5.55..-2.15])
	_st_box(st, Vector3( 0.00, 11.39, -7.375), Vector3(8.56, 0.04, 3.65), c_floor_br)
	_st_box(st, Vector3(-1.26, 11.39, -3.815), Vector3(6.04, 0.04, 3.47), c_floor_br)
	_st_box(st, Vector3( 3.76, 11.39, -3.815), Vector3(1.04, 0.04, 3.47), c_floor_br)
	_st_box(st, Vector3( 2.50, 11.39, -2.115), Vector3(1.48, 0.04, 0.07), c_floor_br)
	_st_box(st, Vector3( 0.00, 14.06, -5.65),  Vector3(8.65, 0.06, 7.45), c_ceiling)
	# Anti-glare matte charcoal forward & aft panoramic window sill ledges (Y = 12.47)
	_st_box(st, Vector3(0.0, 12.47, -8.94), Vector3(7.45, 0.06, 0.68), c_ibs_dark)
	_st_box(st, Vector3(0.0, 12.47, -2.04), Vector3(8.56, 0.05, 0.18), c_ibs_dark)

	# --------------------------------------------------------------------------
	# U-SHAPED STEEL GREY-BLUE DAMEN IBS WRAPAROUND BRIDGE CONSOLE (+3.00m)
	#   Strictly stays z <= -7.12 so bridge walk zones (min_z = -6.85) never clip!
	# --------------------------------------------------------------------------
	# 1. Center Straight Bridge Console Section (x in [-1.96 .. +1.96], z in [-8.52 .. -7.58])
	_st_box(st, Vector3(0.0, 11.88, -8.06), Vector3(3.92, 0.96, 0.88), c_ibs_body)
	# Recessed knee kickspace toe-trim & chamfered steel grey-blue desktop
	_st_box(st, Vector3(0.0, 11.46, -7.62), Vector3(3.90, 0.12, 0.10), c_ibs_dark)
	_st_box(st, Vector3(0.0, 12.41, -7.98), Vector3(3.98, 0.10, 0.88), c_ibs_top)
	_st_box(st, Vector3(0.0, 12.45, -7.54), Vector3(3.96, 0.06, 0.09), c_ibs_dark) # Padded wrist bolster
	# Angled upper MFD hood housing Screens 2, 3, 4, 5 (cleanly below window sill sightline!)
	_st_box(st, Vector3(0.0, 12.60, -8.12), Vector3(3.84, 0.38, 0.34), c_ibs_body, Vector3(-0.42, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 12.76, -8.22), Vector3(3.88, 0.06, 0.28), c_ibs_dark) # Anti-glare hood lip

	# 2. Port & Starboard Angled U-Shape Wraparound Wings (+-32 deg inward wrap around watchstanders!)
	for side_sign: float in [-1.0, 1.0]:
		var wing_yaw: float = -side_sign * 0.56  # Port (-1) -> +0.56 rad, Stbd (+1) -> -0.56 rad (angles inward!)
		var wing_pos := Vector3(side_sign * 2.54, 11.88, -7.70)
		var wing_xf := Transform3D(Basis(Vector3.UP, wing_yaw), wing_pos)
		_st_box_xf(st, wing_xf, Vector3(0.0,  0.00,  0.00), Vector3(1.42, 0.96, 0.84), c_ibs_body)
		_st_box_xf(st, wing_xf, Vector3(0.0,  0.53,  0.04), Vector3(1.46, 0.10, 0.86), c_ibs_top)
		_st_box_xf(st, wing_xf, Vector3(0.0,  0.57,  0.46), Vector3(1.44, 0.06, 0.08), c_ibs_dark)
		# Angled MFD screen cowl atop Port Wing (Screen 1 ECDIS) & Stbd Wing (Screen 6 Meteo/Wind)
		var cowl_xf := Transform3D(Basis.from_euler(Vector3(-0.42, wing_yaw, 0.0)), wing_pos + Basis(Vector3.UP, wing_yaw) * Vector3(0.0, 0.72, -0.10))
		_st_box_xf(st, cowl_xf, Vector3.ZERO, Vector3(1.16, 0.38, 0.30), c_ibs_body)
		_st_box_xf(st, wing_xf, Vector3(0.0,  0.88, -0.18), Vector3(1.20, 0.05, 0.24), c_ibs_dark)

	# 3. Helm Steering Binnacle Pedestal, MTU Propulsion Console & Naval Fire-Control Panel
	_st_box(st, Vector3(0.0, 11.94, -7.46), Vector3(0.54, 0.96, 0.32), c_ibs_top)
	_st_box(st, Vector3(0.0, 12.46, -7.46), Vector3(0.56, 0.08, 0.34), c_ibs_dark)
	# Dedicated MTU 16V 4000 Propulsion Console Bay (twin EOT quadrant + RPM/pitch gauge pod + thruster dial + E-stop!)
	_st_box(st, Vector3(0.76, 12.49, -7.62), Vector3(0.72, 0.10, 0.50), c_ibs_dark)
	_st_box(st, Vector3(0.58, 12.54, -7.56), Vector3(0.28, 0.02, 0.36), c_ibs_top)
	_st_box(st, Vector3(0.51, 12.55, -7.56), Vector3(0.03, 0.02, 0.30), Color(0.04, 0.05, 0.06)) # Port throttle slot
	_st_box(st, Vector3(0.65, 12.55, -7.56), Vector3(0.03, 0.02, 0.30), Color(0.04, 0.05, 0.06)) # Stbd throttle slot
	_st_cyl(st, Vector3(0.96, 12.54, -7.56), 0.065, 0.055, 0.12, c_ibs_dark, 8) # Bow thruster azimuth dial
	_st_cyl(st, Vector3(0.96, 12.60, -7.56), 0.026, 0.026, 0.05, c_brass, 8)
	_st_cyl(st, Vector3(0.96, 12.55, -7.78), 0.038, 0.038, 0.04, c_red, 8)      # MTU emergency stop button
	# Dedicated Fire-Control Panel (76mm + Twin 23mm + Water Cannon selector, firing joystick & master-arm guard!)
	_st_box(st, Vector3(-1.18, 12.49, -7.66), Vector3(0.66, 0.10, 0.44), c_ibs_dark)
	_st_box(st, Vector3(-1.32, 12.56, -7.64), Vector3(0.24, 0.05, 0.24), c_ibs_body)
	_st_cyl(st, Vector3(-1.32, 12.64, -7.64), 0.022, 0.018, 0.14, c_ibs_dark, 8) # Weapon fire-control joystick
	_st_cyl(st, Vector3(-1.32, 12.71, -7.64), 0.030, 0.028, 0.04, c_red, 8)      # Trigger head
	_st_box(st, Vector3(-0.98, 12.56, -7.72), Vector3(0.10, 0.06, 0.10), c_red)  # Guarded master-arm cover
	# Dual Hooded ARPA X/S-Band Radar PPI Visors flanking Center IBS Console
	for rx_rad: float in [-1.36, 1.36]:
		_st_box(st, Vector3(rx_rad, 12.78, -8.08), Vector3(0.84, 0.04, 0.34), c_ibs_dark)
		_st_box(st, Vector3(rx_rad - 0.41, 12.62, -8.06), Vector3(0.04, 0.34, 0.30), c_ibs_dark)
		_st_box(st, Vector3(rx_rad + 0.41, 12.62, -8.06), Vector3(0.04, 0.34, 0.30), c_ibs_dark)
		_st_cyl(st, Vector3(rx_rad, 12.48, -7.66), 0.042, 0.042, 0.04, c_rail, 8) # Radar ARPA trackball
	# Compact Brass Gyro Compass Repeater on Left of Wheel
	_st_cyl(st, Vector3(-0.56, 12.53, -7.56), 0.11, 0.10, 0.12, c_brass, 10)
	_st_cyl(st, Vector3(-0.56, 12.59, -7.56), 0.085, 0.085, 0.02, c_ibs_dark, 10)

	# 4. VHF Marine Radio Handset & Shipboard Internal Intercom (on Port U-Wing Console!)
	var port_xf := Transform3D(Basis(Vector3.UP, 0.56), Vector3(-2.54, 11.88, -7.70))
	_st_box_xf(st, port_xf, Vector3(-0.36, 0.62, 0.24), Vector3(0.28, 0.11, 0.20), c_ibs_dark)     # VHF DSC unit
	_st_box_xf(st, port_xf, Vector3(-0.18, 0.65, 0.26), Vector3(0.06, 0.06, 0.18), Color(0.09, 0.10, 0.12)) # VHF handset grip
	_st_box_xf(st, port_xf, Vector3(-0.18, 0.67, 0.17), Vector3(0.07, 0.05, 0.05), c_ibs_dark)     # Handset mic head
	_st_box_xf(st, port_xf, Vector3( 0.32, 0.62, 0.24), Vector3(0.22, 0.10, 0.18), c_ibs_body)     # Internal intercom box
	_st_box_xf(st, port_xf, Vector3( 0.32, 0.68, 0.24), Vector3(0.16, 0.02, 0.12), c_ibs_dark)     # Intercom speaker grill

	# Starboard U-Wing Fire / SAR Alarm Guarded Switchbank
	var stbd_xf := Transform3D(Basis(Vector3.UP, -0.56), Vector3(2.54, 11.88, -7.70))
	_st_box_xf(st, stbd_xf, Vector3(0.18, 0.61, 0.24), Vector3(0.42, 0.08, 0.22), c_ibs_dark)
	_st_box_xf(st, stbd_xf, Vector3(0.32, 0.67, 0.24), Vector3(0.08, 0.06, 0.08), c_red)           # Guarded fire/monitor switch

	# --------------------------------------------------------------------------
	# OVERHEAD BRIDGE CONSOLE (mounted cleanly above forward panoramic windows, +3.00m!)
	# --------------------------------------------------------------------------
	var oh_xf := Transform3D(Basis.from_euler(Vector3(0.36, 0.0, 0.0)), Vector3(0.0, 13.84, -8.88))
	_st_box_xf(st, oh_xf, Vector3(0.0, 0.0, 0.0), Vector3(4.16, 0.34, 0.34), c_ibs_body)
	_st_box_xf(st, oh_xf, Vector3(0.0, 0.0, 0.16), Vector3(4.06, 0.28, 0.04), c_ibs_dark)
	# Twin steel ceiling hanger struts anchoring overhead console to bridge roof
	for ox: float in [-1.85, 1.85]:
		_st_box(st, Vector3(ox, 13.98, -8.88), Vector3(0.08, 0.18, 0.20), c_ibs_dark)

	# --------------------------------------------------------------------------
	# 2 LEATHER CAPTAIN & WATCH-OFFICER SWIVEL CHAIRS FACING WRAPAROUND CONSOLE (+3.00m)
	# --------------------------------------------------------------------------
	_add_captain_leather_chair(st, Vector3(-1.62, 11.40, -6.72), -0.18, 0.525, c_leather, c_leather_hi, c_ibs_dark, c_rail)
	_add_captain_leather_chair(st, Vector3( 1.62, 11.40, -6.72),  0.18, 0.525, c_leather, c_leather_hi, c_ibs_dark, c_rail)

	# --------------------------------------------------------------------------
	# PAPER CHART TABLE BEHIND HELM SEATS (Chart + Parallel Ruler + Brass Dividers + Hooded Lamp, +3.00m)
	# --------------------------------------------------------------------------
	var ct_c := Vector3(-2.45, 11.90, -2.85)
	_st_box(st, ct_c, Vector3(2.04, 0.98, 0.92), c_wood)                                # Chart drawer cabinet base
	_st_box(st, Vector3(-2.45, 12.42, -2.85), Vector3(2.12, 0.08, 0.98), c_wood_lt)     # Tabletop slab (below 12.48m sill!)
	# Drawer pulls along front face of chart cabinet (-Z facing bridge center)
	for dy: float in [11.64, 11.90, 12.16]:
		_st_box(st, Vector3(-2.95, dy, -3.32), Vector3(0.32, 0.03, 0.04), c_brass)
		_st_box(st, Vector3(-1.95, dy, -3.32), Vector3(0.32, 0.03, 0.04), c_brass)
	# Protective raised brass fiddle rails framing the chart top
	_st_box(st, Vector3(-2.45, 12.47, -3.32), Vector3(2.12, 0.03, 0.04), c_brass)
	_st_box(st, Vector3(-2.45, 12.47, -2.38), Vector3(2.12, 0.03, 0.04), c_brass)
	_st_box(st, Vector3(-3.49, 12.47, -2.85), Vector3(0.04, 0.03, 0.94), c_brass)
	_st_box(st, Vector3(-1.41, 12.47, -2.85), Vector3(0.04, 0.03, 0.94), c_brass)
	# Parallel Ruler laid diagonally across the East Sea course plot
	var pr_xf := Transform3D(Basis(Vector3.UP, 0.42), Vector3(-2.24, 12.475, -2.82))
	_st_box_xf(st, pr_xf, Vector3(0.0, 0.0, -0.055), Vector3(0.46, 0.012, 0.032), c_ibs_top)
	_st_box_xf(st, pr_xf, Vector3(0.0, 0.0,  0.055), Vector3(0.46, 0.012, 0.032), c_ibs_top)
	_st_strut(st, pr_xf * Vector3(-0.14, 0.008, -0.05), pr_xf * Vector3(-0.08, 0.008, 0.05), 0.007, c_brass)
	_st_strut(st, pr_xf * Vector3( 0.10, 0.008, -0.05), pr_xf * Vector3( 0.16, 0.008, 0.05), 0.007, c_brass)
	# Hinged Brass Navigation Dividers beside parallel ruler
	var dv_head := Vector3(-1.82, 12.478, -2.66)
	_st_cyl(st, dv_head, 0.018, 0.018, 0.014, c_brass, 8)
	_st_strut(st, dv_head, dv_head + Vector3(-0.09, -0.004, -0.20), 0.006, c_brass)
	_st_strut(st, dv_head, dv_head + Vector3( 0.07, -0.004, -0.21), 0.006, c_brass)
	# Compact Hooded Chart Lamp at back-left corner of chart table (warm emissive lens inside CSB_EmissiveLights!)
	var lm_base := Vector3(-3.28, 12.49, -2.56)
	_st_cyl(st, lm_base, 0.075, 0.065, 0.06, c_ibs_dark, 10)
	_st_strut(st, lm_base + Vector3(0.0, 0.02, 0.0), Vector3(-3.26, 12.84, -2.62), 0.015, c_ibs_dark)
	_st_strut(st, Vector3(-3.26, 12.84, -2.62), Vector3(-3.04, 12.94, -2.76), 0.014, c_ibs_dark)
	_st_cyl(st, Vector3(-2.98, 12.89, -2.80), 0.068, 0.036, 0.13, c_ibs_dark, 10, Vector3(-0.35, 0.0, 0.45))

	# --------------------------------------------------------------------------
	# BINOCULARS, AFT FLIGHT-DECK HELI-OPS CONSOLE (Y<=12.44m), LIFEBUOY & LOCKER
	# --------------------------------------------------------------------------
	# 1. Twin-Barrel Naval Binoculars resting on forward starboard window sill ledge
	var bn_p := Vector3(2.85, 12.56, -8.84)
	_st_cyl(st, bn_p + Vector3(-0.048, 0.0, 0.0), 0.028, 0.020, 0.16, c_ibs_dark, 8, Vector3(PI * 0.5, 0.22, 0.0))
	_st_cyl(st, bn_p + Vector3( 0.048, 0.0, 0.02), 0.028, 0.020, 0.16, c_ibs_dark, 8, Vector3(PI * 0.5, 0.22, 0.0))
	_st_box(st, bn_p + Vector3(0.0, 0.01, 0.01), Vector3(0.09, 0.03, 0.06), c_ibs_dark, Vector3(0.0, 0.22, 0.0))
	_st_cyl(st, bn_p + Vector3(-0.065, 0.0, -0.082), 0.022, 0.022, 0.012, c_lens_blue, 8, Vector3(PI * 0.5, 0.22, 0.0))
	_st_cyl(st, bn_p + Vector3( 0.031, 0.0, -0.062), 0.022, 0.022, 0.012, c_lens_blue, 8, Vector3(PI * 0.5, 0.22, 0.0))

	# 2. Compact Aft Flight-Deck Control / Helicopter-Ops Console Desk against lower rear waist wall
	#    Faces aft helideck (+Z) through full rear panoramic glass; strictly Y <= 12.44m (< 12.48m glass sill!)
	_st_box(st, Vector3(0.85, 11.86, -2.36), Vector3(1.32, 0.92, 0.54), c_ibs_body)
	_st_box(st, Vector3(0.85, 11.46, -2.62), Vector3(1.30, 0.10, 0.08), c_ibs_dark) # Toe kick
	_st_box(st, Vector3(0.85, 12.34, -2.36), Vector3(1.36, 0.10, 0.58), c_ibs_top, Vector3(0.16, 0.0, 0.0))
	_st_box(st, Vector3(0.85, 12.31, -2.63), Vector3(1.34, 0.05, 0.07), c_ibs_dark) # Operator wrist bolster
	_st_box(st, Vector3(0.74, 12.39, -2.36), Vector3(0.70, 0.04, 0.36), c_ibs_dark, Vector3(0.16, 0.0, 0.0)) # Recessed SAR display bezel
	_st_box(st, Vector3(1.28, 12.39, -2.36), Vector3(0.28, 0.05, 0.28), c_ibs_dark, Vector3(0.16, 0.0, 0.0)) # Flight-deck comms panel
	_st_box(st, Vector3(1.38, 12.41, -2.26), Vector3(0.06, 0.05, 0.06), c_red)      # Guarded helideck fire-foam switch
	_st_cyl(st, Vector3(1.18, 12.40, -2.46), 0.035, 0.030, 0.08, c_ibs_dark, 8)     # Flight-deck floodlight/comms control knob

	# 3. SOLAS Orange-and-White Lifebuoy Ring mounted cleanly on starboard lower aft waist wall
	#    (Y = 11.64..12.24 strictly below rear glass sill Y = 12.48; flush against waist wall z = -2.08!)
	var lb_c := Vector3(3.76, 11.94, -2.14)
	var lb_r: float = 0.28
	const LB_SEGS: int = 12
	for li: int in range(LB_SEGS):
		var a0: float = (float(li) / float(LB_SEGS)) * TAU
		var a1: float = (float(li + 1) / float(LB_SEGS)) * TAU
		var p0: Vector3 = lb_c + Vector3(cos(a0) * lb_r, sin(a0) * lb_r, 0.0)
		var p1: Vector3 = lb_c + Vector3(cos(a1) * lb_r, sin(a1) * lb_r, 0.0)
		var lcol: Color = c_white_lock if (li % 3 == 0) else c_orange_solas
		_st_strut(st, p0, p1, 0.054, lcol)
	_st_box(st, Vector3(lb_c.x, lb_c.y + lb_r, -2.10), Vector3(0.08, 0.09, 0.08), c_rail)
	_st_box(st, Vector3(lb_c.x, lb_c.y - lb_r, -2.10), Vector3(0.08, 0.09, 0.08), c_rail)

	# 4. Spare Lifejacket Locker mounted flush against solid lower aft bulkhead (Y = 11.40..12.44 cleanly below 12.48m sill!)
	_st_box(st, Vector3(-0.62, 11.92, -2.30), Vector3(0.96, 1.04, 0.42), c_white_lock)
	_st_box(st, Vector3(-0.62, 12.30, -2.52), Vector3(0.88, 0.11, 0.03), c_orange_solas) # SOLAS safety stripe
	_st_box(st, Vector3(-0.62, 11.92, -2.52), Vector3(0.03, 0.96, 0.03), c_ibs_dark)     # Double-door seam
	_st_box(st, Vector3(-0.54, 11.95, -2.54), Vector3(0.04, 0.15, 0.04), c_red)          # Locker handle
	_st_box(st, Vector3(-0.70, 11.95, -2.54), Vector3(0.04, 0.15, 0.04), c_red)
	for vy: float in [11.58, 11.66, 11.74]:
		_st_box(st, Vector3(-0.84, vy, -2.52), Vector3(0.28, 0.025, 0.02), c_ibs_dark)
		_st_box(st, Vector3(-0.40, vy, -2.52), Vector3(0.28, 0.025, 0.02), c_ibs_dark)

	# --------------------------------------------------------------------------
	# SE BRIDGE STAIRWELL LOW GLASS SAFETY RAILINGS (Y=11.40..12.30m < 12.48m sill!)
	# + FLIGHT 2 STAIRS (Deck 2 Landing Y=8.40 <-> Bridge Y=11.40) & SHAFT ENCLOSURE
	# --------------------------------------------------------------------------
	# Brushed steel handrails, bottom channels & slim posts framing tempered glass panes (glass in CSB_BridgeAndPortholeGlass!)
	for rx_rail: float in [1.74, 3.26]:
		_st_box(st, Vector3(rx_rail, 12.30, -3.85), Vector3(0.055, 0.045, 3.44), c_brass) # Sleek low top handrail (1.06m below eye!)
		_st_box(st, Vector3(rx_rail, 11.43, -3.85), Vector3(0.05,  0.05,  3.42), c_ibs_dark)
		for pz_post: float in [-5.55, -4.42, -3.28, -2.15]:
			_st_box(st, Vector3(rx_rail, 11.86, pz_post), Vector3(0.04, 0.88, 0.04), c_rail)
	# Aft stairwell opening cap rail at z = -2.15
	_st_box(st, Vector3(2.50, 12.30, -2.15), Vector3(1.56, 0.045, 0.055), c_brass)
	_st_box(st, Vector3(2.50, 11.43, -2.15), Vector3(1.54, 0.05,  0.05),  c_ibs_dark)

	# Deck 2 Landing Floor Slab (x in [1.72..4.18], z in [-3.45..-2.22], top Y=8.40m flush with Flight 1!)
	_st_box(st, Vector3(2.95, 8.33, -2.835), Vector3(2.46, 0.14, 1.23), c_floor_br)
	# Sub-floor beneath Flight 2 (seals cleanly above CIC ceiling)
	_st_box(st, Vector3(2.49, 8.33, -4.535), Vector3(1.54, 0.14, 2.17), c_floor_br)
	# Painted maritime white Deck 2 stairwell shaft interior walls (Y = 8.40..11.36m, clear of landing & Flight 2!)
	_st_box(st, Vector3(2.49, 9.88, -5.60), Vector3(1.58, 2.96, 0.10), c_ceiling) # Forward shaft wall
	_st_box(st, Vector3(1.72, 9.88, -3.825), Vector3(0.08, 2.96, 3.55), c_ceiling) # Inboard shaft wall
	_st_box(st, Vector3(3.26, 9.88, -4.51), Vector3(0.08, 2.96, 2.18), c_ceiling) # Outboard Flight 2 wall
	_st_box(st, Vector3(3.72, 9.88, -3.44), Vector3(0.92, 2.96, 0.08), c_ceiling) # Step-out landing return wall
	_st_box(st, Vector3(4.18, 9.88, -2.745), Vector3(0.08, 2.96, 1.39), c_ceiling) # Outboard landing wall

	# Flight 2 Companionway Stairs: Deck 2 Landing (Y=8.40, z=-3.20) -> SE Bridge Floor (Y=11.40, z=-5.55)
	const F2_STEPS: int = 11
	var f2_rise: float = 3.00 / float(F2_STEPS)
	var f2_run: float  = 2.35 / float(F2_STEPS)
	for f2i: int in range(F2_STEPS):
		var u2: float = (float(f2i) + 0.5) / float(F2_STEPS)
		var f2_y_top: float = lerpf(8.46, 11.36, u2)
		var f2_z: float = lerpf(-3.20, -5.55, u2)
		_st_box(st, Vector3(2.50, f2_y_top - f2_rise * 0.56, f2_z), Vector3(1.36, f2_rise * 1.12, f2_run + 0.05), c_ibs_top)
		# Crisp brass anti-slip stair nosing strip on each step!
		_st_box(st, Vector3(2.50, f2_y_top, f2_z + f2_run * 0.44), Vector3(1.34, 0.016, 0.028), c_brass)
	var f2_al := Vector3(1.82, 8.40, -3.20); var f2_bl := Vector3(1.82, 11.40, -5.55)
	var f2_ar := Vector3(3.18, 8.40, -3.20); var f2_br := Vector3(3.18, 11.40, -5.55)
	_st_box(st, Vector3(2.50, 9.72, -4.375), Vector3(1.38, 0.14, 3.81), c_ibs_dark, Vector3(0.906, 0.0, 0.0))
	_st_strut(st, f2_al + Vector3(0.0, -0.14, 0.0), f2_bl + Vector3(0.0, -0.14, 0.0), 0.08, c_ibs_dark)
	_st_strut(st, f2_ar + Vector3(0.0, -0.14, 0.0), f2_br + Vector3(0.0, -0.14, 0.0), 0.08, c_ibs_dark)
	_st_strut(st, f2_al + Vector3(0.0,  0.90, 0.0), f2_bl + Vector3(0.0,  0.90, 0.0), 0.032, c_rail)
	_st_strut(st, f2_ar + Vector3(0.0,  0.90, 0.0), f2_br + Vector3(0.0,  0.90, 0.0), 0.032, c_rail)

	var m_br: ArrayMesh = st.commit()
	m_br.surface_set_material(0, _get_interior_mat())
	_cached_interior_mesh = m_br
	return m_br


static func _add_captain_leather_chair(
	st: SurfaceTool,
	floor_pos: Vector3,
	yaw: float,
	seat_h: float,
	c_pad: Color,
	c_bolster: Color,
	c_base: Color,
	c_chrome: Color
) -> void:
	var b := Basis(Vector3.UP, yaw)
	var p: Vector3 = floor_pos
	# Deck slide track & hydraulic shock column + twin chrome rails + footrest ring
	_st_box(st, p + Vector3(0.0, 0.02, 0.0), Vector3(0.46, 0.04, 0.60), c_base, Vector3(0.0, yaw, 0.0))
	_st_box(st, p + b * Vector3(-0.18, 0.045, 0.0), Vector3(0.04, 0.02, 0.56), c_chrome, Vector3(0.0, yaw, 0.0))
	_st_box(st, p + b * Vector3( 0.18, 0.045, 0.0), Vector3(0.04, 0.02, 0.56), c_chrome, Vector3(0.0, yaw, 0.0))
	_st_cyl(st, p + Vector3(0.0, seat_h * 0.5, 0.0), 0.058, 0.052, seat_h - 0.06, c_base, 8)
	_st_cyl(st, p + Vector3(0.0, 0.22, 0.0), 0.23, 0.23, 0.026, c_chrome, 10)
	# Contoured dark leather seat cushion + thigh bolster
	_st_box(st, p + Vector3(0.0, seat_h - 0.045, 0.0), Vector3(0.56, 0.10, 0.54), c_pad, Vector3(0.0, yaw, 0.0))
	# High ergonomic leather backrest + side bolsters + winged captain headrest
	_st_box(st, p + b * Vector3(0.0, seat_h + 0.31, 0.23), Vector3(0.50, 0.58, 0.09), c_pad, Vector3(0.0, yaw, 0.0))
	_st_box(st, p + b * Vector3(-0.24, seat_h + 0.30, 0.19), Vector3(0.08, 0.54, 0.10), c_bolster, Vector3(0.0, yaw, 0.0))
	_st_box(st, p + b * Vector3( 0.24, seat_h + 0.30, 0.19), Vector3(0.08, 0.54, 0.10), c_bolster, Vector3(0.0, yaw, 0.0))
	_st_box(st, p + b * Vector3(0.0, seat_h + 0.67, 0.22), Vector3(0.36, 0.19, 0.09), c_bolster, Vector3(0.0, yaw, 0.0))
	# Padded folding armrests w/ integrated mini bridge control trackball pods
	for ax: float in [-0.30, 0.30]:
		_st_box(st, p + b * Vector3(ax, seat_h + 0.18, 0.02), Vector3(0.08, 0.06, 0.46), c_bolster, Vector3(0.0, yaw, 0.0))
		_st_box(st, p + b * Vector3(ax, seat_h + 0.22, -0.16), Vector3(0.09, 0.04, 0.14), c_base, Vector3(0.0, yaw, 0.0))
		_st_box(st, p + b * Vector3(ax, seat_h + 0.08, 0.14), Vector3(0.05, 0.18, 0.06), c_base, Vector3(0.0, yaw, 0.0))


# ==============================================================================
# 3B. LOWER INTERIOR: 5 DETAILED COMPARTMENTS + FLIGHT 0 & FLIGHT 1 STAIRS (1 DC)
#     1) Phong CIC (Y=5.20, x in [-4.15..+4.15], z in [-5.00..+6.00])
#     2) Phong Nghi (Y=5.20, x in [-4.15..-1.05], z in [+6.15..+16.05])
#     3) Phong An (Y=5.20, x in [+1.05..+4.15], z in [+6.15..+16.05])
#     4) Phong Hau Can (Y=1.90, H=2.65m, x in [-4.75..+4.75], z in [-9.00..+3.50])
#     5) Phong May (Y=1.90, H=2.65m, x in [-4.75..+4.75], z in [+3.75..+16.80])
# ==============================================================================

static func _get_or_build_lower_interior_mesh() -> ArrayMesh:
	if _cached_lower_interior_mesh != null:
		return _cached_lower_interior_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_wall        := Color(0.84, 0.86, 0.88)
	var c_wall_low    := Color(0.76, 0.80, 0.84)
	var c_ceiling     := Color(0.88, 0.90, 0.91)
	var c_floor_cic   := Color(0.22, 0.27, 0.33)
	var c_floor_room  := Color(0.70, 0.74, 0.77)
	var c_floor_eng   := Color(0.20, 0.23, 0.26)
	var c_catwalk     := Color(0.28, 0.32, 0.36)
	var c_console     := Color(0.20, 0.25, 0.31)
	var c_console_hi  := Color(0.29, 0.35, 0.42)
	var c_wood        := Color(0.54, 0.37, 0.22)
	var c_wood_lt     := Color(0.66, 0.48, 0.30)
	var c_brass       := Color(0.84, 0.68, 0.24)
	var c_chair_nav   := Color(0.14, 0.24, 0.42)
	var c_cot_white   := Color(0.92, 0.93, 0.94)
	var c_blanket     := Color(0.16, 0.38, 0.66)
	var c_step        := Color(0.32, 0.36, 0.40)
	var c_rail        := Color(0.78, 0.82, 0.85)
	var c_stainless   := Color(0.72, 0.76, 0.80)
	var c_locker      := Color(0.46, 0.52, 0.58)
	var c_trim_dk     := Color(0.16, 0.19, 0.23)
	var c_red         := Color(0.82, 0.14, 0.14)
	var c_gold        := Color(0.92, 0.76, 0.16)
	var c_ammo_olive  := Color(0.28, 0.35, 0.22)
	var c_crate_tan   := Color(0.64, 0.50, 0.32)
	var c_water_blue  := Color(0.16, 0.44, 0.78)
	var c_orange_sol  := Color(0.94, 0.36, 0.08)
	var c_mtu_blue    := Color(0.18, 0.34, 0.52)
	var c_mtu_dk      := Color(0.12, 0.22, 0.34)
	var c_turbo_silv  := Color(0.74, 0.77, 0.81)
	var c_exhaust_wrp := Color(0.56, 0.54, 0.50)
	var c_pipe_yel    := Color(0.92, 0.76, 0.14)
	var c_pipe_red    := Color(0.82, 0.16, 0.14)

	# --------------------------------------------------------------------------
	# A. STAIRCASE FLIGHT 1: DECK 2 LANDING (Y=8.40, z=-2.25) -> CIC (Y=5.20, z=+1.45)
	# --------------------------------------------------------------------------
	const F1_STEPS: int = 12
	var f1_rise: float = 3.20 / float(F1_STEPS)
	var f1_run: float  = 3.70 / float(F1_STEPS)
	for si: int in range(F1_STEPS):
		var u: float = (float(si) + 0.5) / float(F1_STEPS)
		var sy_top: float = lerpf(8.38, 5.26, u)
		var sz: float = lerpf(-2.25, 1.45, u)
		_st_box(st, Vector3(2.75, sy_top - f1_rise * 0.58, sz), Vector3(1.76, f1_rise * 1.16, f1_run + 0.05), c_step)
	var st_a := Vector3(1.90, 8.40, -2.25); var st_b := Vector3(1.90, 5.20, 1.45)
	var st_c := Vector3(3.60, 8.40, -2.25); var st_d := Vector3(3.60, 5.20, 1.45)
	_st_box(st, Vector3(2.75, 6.55, -0.40), Vector3(1.78, 0.14, 4.95), c_trim_dk, Vector3(0.712, 0.0, 0.0))
	_st_strut(st, st_a + Vector3(0.0, -0.15, 0.0), st_b + Vector3(0.0, -0.15, 0.0), 0.10, c_trim_dk)
	_st_strut(st, st_c + Vector3(0.0, -0.15, 0.0), st_d + Vector3(0.0, -0.15, 0.0), 0.10, c_trim_dk)
	_st_strut(st, st_a + Vector3(0.0,  0.94, 0.0), st_b + Vector3(0.0,  0.94, 0.0), 0.036, c_rail)
	_st_strut(st, st_c + Vector3(0.0,  0.94, 0.0), st_d + Vector3(0.0,  0.94, 0.0), 0.036, c_rail)

	# --------------------------------------------------------------------------
	# B. STAIRCASE FLIGHT 0: CIC (Y=5.20, z=-2.20) -> LOWER DECK PHONG HAU CAN (Y=1.90, z=+1.45)
	#    12 steps, x in [-3.80..-2.20], through clean cutout x in [-3.85..-2.15], z in [-2.30..+1.50]!
	# --------------------------------------------------------------------------
	const F0_STEPS: int = 12
	var f0_rise: float = 3.30 / float(F0_STEPS)
	var f0_run: float  = 3.65 / float(F0_STEPS)
	for s0i: int in range(F0_STEPS):
		var u0: float = (float(s0i) + 0.5) / float(F0_STEPS)
		var sy0_top: float = lerpf(5.16, 1.96, u0)
		var sz0: float = lerpf(-2.20, 1.45, u0)
		_st_box(st, Vector3(-3.00, sy0_top - f0_rise * 0.58, sz0), Vector3(1.56, f0_rise * 1.16, f0_run + 0.05), c_step)
		_st_box(st, Vector3(-3.00, sy0_top, sz0 - f0_run * 0.42), Vector3(1.52, 0.016, 0.028), c_brass)
	var f0_a := Vector3(-3.78, 5.20, -2.20); var f0_b := Vector3(-3.78, 1.90, 1.45)
	var f0_c := Vector3(-2.22, 5.20, -2.20); var f0_d := Vector3(-2.22, 1.90, 1.45)
	_st_box(st, Vector3(-3.00, 3.32, -0.375), Vector3(1.60, 0.14, 4.94), c_trim_dk, Vector3(0.735, 0.0, 0.0))
	_st_strut(st, f0_a + Vector3(0.0, -0.14, 0.0), f0_b + Vector3(0.0, -0.14, 0.0), 0.09, c_trim_dk)
	_st_strut(st, f0_c + Vector3(0.0, -0.14, 0.0), f0_d + Vector3(0.0, -0.14, 0.0), 0.09, c_trim_dk)
	_st_strut(st, f0_a + Vector3(0.0,  0.94, 0.0), f0_b + Vector3(0.0,  0.94, 0.0), 0.034, c_rail)
	_st_strut(st, f0_c + Vector3(0.0,  0.94, 0.0), f0_d + Vector3(0.0,  0.94, 0.0), 0.034, c_rail)
	# CIC-level protective guardrails around Flight 0 stairwell opening (inboard x=-2.15 & aft edge z=+1.52)
	_st_strut(st, Vector3(-2.15, 6.12, -2.25), Vector3(-2.15, 6.12, 1.52), 0.030, c_brass)
	_st_strut(st, Vector3(-2.15, 5.66, -2.25), Vector3(-2.15, 5.66, 1.52), 0.022, c_rail)
	_st_strut(st, Vector3(-3.85, 6.12,  1.52), Vector3(-2.15, 6.12, 1.52), 0.030, c_brass)
	_st_strut(st, Vector3(-3.85, 5.66,  1.52), Vector3(-2.15, 5.66, 1.52), 0.022, c_rail)
	for gp_z: float in [-2.22, -0.95, 0.30, 1.52]:
		_st_box(st, Vector3(-2.15, 5.66, gp_z), Vector3(0.045, 0.94, 0.045), c_rail)
	_st_box(st, Vector3(-3.85, 5.66, 1.52), Vector3(0.045, 0.94, 0.045), c_rail)
	_st_box(st, Vector3(-3.00, 5.66, 1.52), Vector3(0.045, 0.94, 0.045), c_rail)

	# --------------------------------------------------------------------------
	# C. MAIN DECK LEVEL ENCLOSURE (Y=5.20..8.18): ROOM 1 CIC, ROOM 2 PHONG NGHI, ROOM 3 PHONG AN
	# --------------------------------------------------------------------------
	# CIC Floor Slab split cleanly around Flight 0 opening x in [-3.85..-2.15], z in [-2.30..+1.50]!
	_st_box(st, Vector3( 0.00, 5.10, -3.65), Vector3(8.52, 0.20, 2.70), c_floor_cic)  # Fwd z in [-5.00..-2.30]
	_st_box(st, Vector3( 0.00, 5.10,  3.75), Vector3(8.52, 0.20, 4.50), c_floor_cic)  # Aft z in [+1.50..+6.00]
	_st_box(st, Vector3(-4.06, 5.10, -0.40), Vector3(0.42, 0.20, 3.80), c_floor_cic)  # Port strip x in [-4.27..-3.85]
	_st_box(st, Vector3( 1.05, 5.10, -0.40), Vector3(6.40, 0.20, 3.80), c_floor_cic)  # Center+Stbd strip x in [-2.15..+4.25]
	# Room 2 (Phong Nghi) & Room 3 (Phong An) & Center Corridor floor (z in [+6.00..+16.10])
	_st_box(st, Vector3( 0.00, 5.10, 11.05), Vector3(8.52, 0.20, 10.10), c_floor_room)
	# Ceilings over Rooms 1, 2, 3 (leaving Flight 1 opening x in [1.75..3.75], z in [-2.4..+1.6] OPEN!)
	_st_box(st, Vector3( 0.00, 8.16, -3.75), Vector3(8.52, 0.14, 2.60), c_ceiling)
	_st_box(st, Vector3(-1.25, 8.16, -0.45), Vector3(6.02, 0.14, 4.05), c_ceiling)
	_st_box(st, Vector3( 0.00, 8.16,  8.88), Vector3(8.52, 0.14, 14.70), c_ceiling)
	# Forward CIC bulkhead (z = -5.05) & side interior bulkheads (x = +-4.24, leaving CIC side doors z in [2.10..3.70] OPEN!)
	_st_box(st, Vector3(0.0, 6.68, -5.05), Vector3(8.56, 3.04, 0.20), c_wall)
	for side_sign: float in [-1.0, 1.0]:
		var bx: float = side_sign * 4.24
		_st_box(st, Vector3(bx, 6.68, -1.50), Vector3(0.18, 3.04, 7.12), c_wall)
		_st_box(st, Vector3(bx, 7.86,  2.90), Vector3(0.20, 0.68, 1.72), c_wall)
		_st_box(st, Vector3(bx, 6.68,  9.92), Vector3(0.18, 3.04, 12.42), c_wall)
		_st_box(st, Vector3(bx, 6.38,  2.08), Vector3(0.24, 2.38, 0.09), c_trim_dk)
		_st_box(st, Vector3(bx, 6.38,  3.72), Vector3(0.24, 2.38, 0.09), c_trim_dk)
		# Brass round porthole frames in Phong Nghi (port) & Phong An (stbd)
		for pz: float in [8.50, 11.00, 13.50]:
			_st_cyl(st, Vector3(side_sign * 4.14, 6.72, pz), 0.36, 0.36, 0.08, c_brass, 12, Vector3(0.0, 0.0, PI * 0.5))
			_st_cyl(st, Vector3(side_sign * 4.13, 6.72, pz), 0.28, 0.28, 0.10, c_trim_dk, 12, Vector3(0.0, 0.0, PI * 0.5))

	# Transverse Partition Bulkhead between Room 1 (CIC) & Aft Corridor (z = +6.00, doorway x in [-1.05..+1.05])
	_st_box(st, Vector3(-2.70, 6.68, 6.00), Vector3(3.15, 3.04, 0.20), c_wall)
	_st_box(st, Vector3( 2.70, 6.68, 6.00), Vector3(3.15, 3.04, 0.20), c_wall)
	_st_box(st, Vector3( 0.00, 7.86, 6.00), Vector3(2.35, 0.68, 0.22), c_wall)
	_st_box(st, Vector3(-1.12, 6.38, 6.00), Vector3(0.09, 2.38, 0.26), c_trim_dk)
	_st_box(st, Vector3( 1.12, 6.38, 6.00), Vector3(0.09, 2.38, 0.26), c_trim_dk)

	# Longitudinal Partition Bulkheads framing Center Corridor (x = -1.05 & +1.05, doorways z = 9.5..11.2!)
	for side_sign: float in [-1.0, 1.0]:
		var px_w: float = side_sign * 1.05
		_st_box(st, Vector3(px_w, 6.68,  7.75), Vector3(0.16, 3.04, 3.50), c_wall)  # z in [6.00..9.50]
		_st_box(st, Vector3(px_w, 6.68, 13.65), Vector3(0.16, 3.04, 4.90), c_wall)  # z in [11.20..16.10]
		_st_box(st, Vector3(px_w, 7.86, 10.35), Vector3(0.18, 0.68, 1.76), c_wall)  # Doorway header z in [9.50..11.20]
		_st_box(st, Vector3(px_w, 6.38,  9.50), Vector3(0.22, 2.38, 0.08), c_trim_dk)
		_st_box(st, Vector3(px_w, 6.38, 11.20), Vector3(0.22, 2.38, 0.08), c_trim_dk)

	# Interior Aft Bulkhead sealing Room 2 (Phong Nghi) & Room 3 (Phong An) at z = +16.04 (0cm corner gap behind galley!)
	_st_box(st, Vector3(-2.64, 6.68, 16.04), Vector3(3.32, 3.04, 0.20), c_wall)
	_st_box(st, Vector3( 2.64, 6.68, 16.04), Vector3(3.32, 3.04, 0.20), c_wall)
	_st_box(st, Vector3( 0.00, 7.86, 16.04), Vector3(2.24, 0.68, 0.22), c_wall)
	_st_box(st, Vector3(-1.02, 6.38, 16.06), Vector3(0.10, 2.38, 0.28), c_trim_dk)
	_st_box(st, Vector3( 1.02, 6.38, 16.06), Vector3(0.10, 2.38, 0.28), c_trim_dk)

	# --------------------------------------------------------------------------
	# ROOM 1: PHONG CIC (Y=5.20) — Sandtable, 76mm / 23mm / Water-Cannon Combat Consoles & SAR-01!
	# --------------------------------------------------------------------------
	# Central 3D Tactical East Sea Sandtable at (-0.20, 5.20, -0.45)
	_st_box(st, Vector3(-0.20, 5.62, -0.45), Vector3(1.66, 0.84, 1.18), c_console)
	_st_box(st, Vector3(-0.20, 6.08, -0.45), Vector3(1.76, 0.08, 1.28), c_console_hi)
	_st_cyl(st, Vector3(-0.42, 6.16, -0.38), 0.06, 0.02, 0.09, c_gold, 6)
	_st_cyl(st, Vector3( 0.08, 6.16, -0.58), 0.05, 0.02, 0.08, c_red, 6)
	_st_cyl(st, Vector3( 0.28, 6.16, -0.26), 0.05, 0.02, 0.08, c_water_blue, 6)

	# Combat Console 1: 76mm Main Naval Gun Fire-Control Station at (-2.55, 5.20, -4.45) + chair at (-2.55, 5.20, -3.35)
	_st_box(st, Vector3(-2.55, 5.68, -4.45), Vector3(1.88, 0.96, 0.82), c_console)
	_st_box(st, Vector3(-2.55, 6.42, -4.68), Vector3(1.78, 0.62, 0.34), c_console_hi, Vector3(0.24, 0.0, 0.0))
	_st_cyl(st, Vector3(-2.30, 6.24, -4.18), 0.022, 0.018, 0.14, c_trim_dk, 8) # 76mm FCS joystick
	_st_box(st, Vector3(-2.78, 6.18, -4.18), Vector3(0.14, 0.06, 0.14), c_red) # Master arm guard
	_add_naval_chair(st, Vector3(-2.55, 5.20, -3.35), 0.0, 0.525, c_chair_nav, c_trim_dk)

	# Combat Console 2: Twin 23mm Autocannon Fire-Control Station at (-0.15, 5.20, -4.45) + chair at (-0.15, 5.20, -3.35)
	_st_box(st, Vector3(-0.15, 5.68, -4.45), Vector3(1.88, 0.96, 0.82), c_console)
	_st_box(st, Vector3(-0.15, 6.42, -4.68), Vector3(1.78, 0.62, 0.34), c_console_hi, Vector3(0.24, 0.0, 0.0))
	_st_cyl(st, Vector3( 0.08, 6.24, -4.18), 0.022, 0.018, 0.14, c_trim_dk, 8) # 23mm FCS joystick
	_add_naval_chair(st, Vector3(-0.15, 5.20, -3.35), 0.0, 0.525, c_chair_nav, c_trim_dk)

	# Aft-Port SAR-01 HeliOps Station at (-2.35, 5.20, +4.45) + chair at (-2.35, 5.20, +3.45)
	_st_box(st, Vector3(-2.35, 5.68, 4.45), Vector3(1.75, 0.96, 0.78), c_console)
	_st_box(st, Vector3(-2.35, 6.40, 4.64), Vector3(1.68, 0.58, 0.32), c_console_hi, Vector3(-0.22, 0.0, 0.0))
	_st_box(st, Vector3(-2.35, 6.76, 4.68), Vector3(1.64, 0.10, 0.08), c_gold)
	_add_naval_chair(st, Vector3(-2.35, 5.20, 3.45), PI, 0.525, c_chair_nav, c_trim_dk)

	# Combat Console 3: Aft-Starboard Water Cannon Port/Stbd Control Station at (+2.35, 5.20, +4.45) + chair at (+2.35, 5.20, +3.35)
	_st_box(st, Vector3(2.35, 5.68, 4.45), Vector3(1.75, 0.96, 0.78), c_console)
	_st_box(st, Vector3(2.35, 6.40, 4.64), Vector3(1.68, 0.58, 0.32), c_console_hi, Vector3(-0.22, 0.0, 0.0))
	_st_box(st, Vector3(2.35, 6.76, 4.68), Vector3(1.64, 0.10, 0.08), c_red)
	_st_cyl(st, Vector3(2.12, 6.24, 4.18), 0.022, 0.018, 0.14, c_red, 8)     # Port water monitor lever
	_st_cyl(st, Vector3(2.58, 6.24, 4.18), 0.022, 0.018, 0.14, c_red, 8)     # Stbd water monitor lever
	_add_naval_chair(st, Vector3(2.35, 5.20, 3.35), PI, 0.525, c_chair_nav, c_trim_dk)

	# --------------------------------------------------------------------------
	# ROOM 2: PHONG NGHI (Port Y=5.20, x in [-4.15..-1.05], z in [+6.15..+16.05])
	#         Naval double-tier bunk beds, steel crew lockers, work desk & portholes!
	# --------------------------------------------------------------------------
	# 2 Double-Tier Naval Steel Bunk Beds along port outer bulkhead
	for bz: float in [7.90, 13.70]:
		# Corner frame posts (bottom to upper bunk top Y = 7.12)
		for bx_p: float in [-4.02, -2.92]:
			for bz_p: float in [bz - 0.94, bz + 0.94]:
				_st_box(st, Vector3(bx_p, 6.18, bz_p), Vector3(0.06, 1.96, 0.06), c_locker)
		# Lower & Upper bunk frames, mattresses, pillows & navy blankets
		for by_lvl: float in [5.64, 6.68]:
			_st_box(st, Vector3(-3.47, by_lvl, bz), Vector3(1.06, 0.10, 1.88), c_locker)
			_st_box(st, Vector3(-3.47, by_lvl + 0.12, bz), Vector3(0.98, 0.15, 1.80), c_cot_white)
			_st_box(st, Vector3(-3.47, by_lvl + 0.22, bz - 0.66), Vector3(0.68, 0.10, 0.34), c_cot_white) # Pillow
			_st_box(st, Vector3(-3.47, by_lvl + 0.16, bz + 0.18), Vector3(1.00, 0.12, 1.24), c_blanket)   # Folded blanket
		# Upper bunk safety rail + vertical steel access ladder
		_st_box(st, Vector3(-2.92, 6.96, bz + 0.10), Vector3(0.04, 0.22, 1.24), c_rail)
		_st_strut(st, Vector3(-2.88, 5.20, bz - 0.72), Vector3(-2.88, 6.90, bz - 0.72), 0.022, c_rail)
		_st_strut(st, Vector3(-2.88, 5.20, bz - 0.36), Vector3(-2.88, 6.90, bz - 0.36), 0.022, c_rail)
		for rung_y: float in [5.52, 5.88, 6.24, 6.60]:
			_st_box(st, Vector3(-2.88, rung_y, bz - 0.54), Vector3(0.03, 0.03, 0.36), c_rail)

	# Row of 4 Steel Naval Uniform Lockers along forward partition z = 6.42
	for li: int in range(4):
		var lx_l: float = -3.72 + float(li) * 0.68
		_st_box(st, Vector3(lx_l, 6.18, 6.42), Vector3(0.62, 1.94, 0.52), c_locker)
		_st_box(st, Vector3(lx_l, 6.18, 6.69), Vector3(0.56, 1.84, 0.02), c_wall_low)
		_st_box(st, Vector3(lx_l + 0.18, 6.22, 6.72), Vector3(0.04, 0.16, 0.04), c_trim_dk) # Handle
		_st_box(st, Vector3(lx_l, 6.90, 6.71), Vector3(0.36, 0.12, 0.02), c_trim_dk)        # Vent louvers

	# Aft Officer Work Desk & Chair along z = 15.52
	_st_box(st, Vector3(-2.50, 5.96, 15.52), Vector3(1.85, 0.08, 0.76), c_wood_lt)
	_st_box(st, Vector3(-3.30, 5.58, 15.52), Vector3(0.24, 0.72, 0.70), c_wood)
	_st_box(st, Vector3(-1.70, 5.58, 15.52), Vector3(0.24, 0.72, 0.70), c_wood)
	_st_box(st, Vector3(-2.65, 6.02, 15.46), Vector3(0.36, 0.04, 0.28), c_blanket) # Duty logbook
	_st_cyl(st, Vector3(-3.16, 6.18, 15.66), 0.06, 0.04, 0.34, c_trim_dk, 8)       # Desk lamp
	_add_naval_chair(st, Vector3(-2.45, 5.20, 14.82), PI, 0.48, c_chair_nav, c_trim_dk)

	# --------------------------------------------------------------------------
	# ROOM 3: PHONG AN (Stbd Y=5.20, x in [+1.05..+4.15], z in [+6.15..+16.05])
	#         Stainless mess tables + fixed seats, stainless galley counter + meal trays + teapot!
	# --------------------------------------------------------------------------
	# 2 Stainless Steel Naval Mess Tables + Fixed Padded Bench Seats (z = 8.30 & z = 12.60)
	for tz_m: float in [8.30, 12.60]:
		_st_box(st, Vector3(2.65, 5.96, tz_m), Vector3(1.52, 0.07, 0.92), c_stainless) # Stainless tabletop
		_st_cyl(st, Vector3(2.20, 5.58, tz_m), 0.06, 0.06, 0.74, c_trim_dk, 8)
		_st_cyl(st, Vector3(3.10, 5.58, tz_m), 0.06, 0.06, 0.74, c_trim_dk, 8)
		# Fixed fore & aft bench seats bolted to deck
		for dz_s: float in [-0.66, 0.66]:
			_st_box(st, Vector3(2.65, 5.66, tz_m + dz_s), Vector3(1.44, 0.08, 0.36), c_chair_nav)
			_st_box(st, Vector3(2.15, 5.42, tz_m + dz_s), Vector3(0.08, 0.44, 0.08), c_trim_dk)
			_st_box(st, Vector3(3.15, 5.42, tz_m + dz_s), Vector3(0.08, 0.44, 0.08), c_trim_dk)
		# Stainless naval meal trays, teapot & ceramic cups on tabletop!
		_st_box(st, Vector3(2.28, 6.01, tz_m - 0.18), Vector3(0.38, 0.025, 0.26), c_rail)
		_st_box(st, Vector3(3.02, 6.01, tz_m + 0.18), Vector3(0.38, 0.025, 0.26), c_rail)
		_st_cyl(st, Vector3(2.65, 6.09, tz_m), 0.09, 0.07, 0.18, c_cot_white, 10)       # Teapot
		_st_cyl(st, Vector3(2.48, 6.04, tz_m + 0.16), 0.036, 0.032, 0.07, c_cot_white, 6)
		_st_cyl(st, Vector3(2.82, 6.04, tz_m - 0.16), 0.036, 0.032, 0.07, c_cot_white, 6)

	# Aft Stainless Steel Galley Serving Counter (z = 15.35, x in [1.45..3.98]) w/ Sink, Trays & Kettle
	_st_box(st, Vector3(2.72, 5.64, 15.35), Vector3(2.54, 0.88, 0.86), c_stainless)
	_st_box(st, Vector3(2.72, 6.10, 15.35), Vector3(2.60, 0.06, 0.90), c_rail)      # Polished stainless worktop
	_st_box(st, Vector3(2.72, 6.52, 15.76), Vector3(2.58, 0.84, 0.06), c_stainless) # Backsplash panel
	_st_box(st, Vector3(1.92, 6.11, 15.36), Vector3(0.58, 0.04, 0.46), c_trim_dk)   # Recessed galley washbasin
	_st_cyl(st, Vector3(1.92, 6.28, 15.62), 0.022, 0.018, 0.30, c_rail, 8)          # Swan-neck faucet
	# Stacked stainless meal trays + serving steam pans + large naval teapot on galley counter
	for ti_s: int in range(3):
		_st_box(st, Vector3(2.72, 6.15 + float(ti_s) * 0.032, 15.28), Vector3(0.42, 0.025, 0.30), c_rail)
	_st_box(st, Vector3(3.45, 6.18, 15.32), Vector3(0.68, 0.12, 0.44), c_stainless) # Warming pan tray
	_st_cyl(st, Vector3(3.48, 6.32, 15.26), 0.11, 0.09, 0.22, c_stainless, 10)      # Large stainless kettle/teapot
	# Overhead stainless dish rack & forward-starboard galley refrigerator cabinet
	_st_box(st, Vector3(2.72, 7.22, 15.56), Vector3(2.42, 0.48, 0.42), c_stainless)
	_st_box(st, Vector3(3.64, 6.24, 6.72), Vector3(0.84, 2.08, 0.82), c_stainless)  # Galley fridge
	_st_box(st, Vector3(3.26, 6.36, 7.14), Vector3(0.04, 0.48, 0.04), c_trim_dk)    # Fridge handle

	# AFT WATERTIGHT DOORWAY STEPS (Center Corridor Y=5.20 -> Aft Helideck Y=4.60, aligned w/ x = +-1.02 jambs)
	for ai: int in range(5):
		var au: float = (float(ai) + 0.5) / 5.0
		var ay: float = lerpf(5.18, 4.62, au)
		var az: float = lerpf(16.05, 19.05, au)
		_st_box(st, Vector3(0.0, ay - 0.06, az), Vector3(2.00, 0.12, 0.66), c_step)
	for rx: float in [-1.02, 1.02]:
		_st_strut(st, Vector3(rx, 6.12, 16.05), Vector3(rx, 5.56, 19.05), 0.036, c_rail)
		_st_box(st, Vector3(rx, 5.10, 19.05), Vector3(0.05, 0.95, 0.05), c_rail)

	# --------------------------------------------------------------------------
	# D. LOWER DECK ENCLOSURE (Y=1.90..4.55, height=2.65m): ROOM 4 PHONG HAU CAN & ROOM 5 PHONG MAY!
	# --------------------------------------------------------------------------
	# Continuous lower deck floor slab (x in [-4.85..+4.85], z in [-9.10..+16.90], top Y = 1.90)
	_st_box(st, Vector3(0.0, 1.80, -2.75), Vector3(9.70, 0.20, 12.70), c_floor_cic) # Phong Hau Can floor
	_st_box(st, Vector3(0.0, 1.80, 10.25), Vector3(9.70, 0.20, 13.30), c_floor_eng) # Phong May floor
	# Lower deck ceiling slab (Y = 4.55, leaving Flight 0 opening x in [-3.85..-2.15], z in [-2.30..+1.50] OPEN!)
	_st_box(st, Vector3( 0.00, 4.58, -5.70), Vector3(9.70, 0.14,  6.80), c_ceiling) # z in [-9.10..-2.30]
	_st_box(st, Vector3( 0.00, 4.58,  9.20), Vector3(9.70, 0.14, 15.40), c_ceiling) # z in [+1.50..+16.90]
	_st_box(st, Vector3(-4.35, 4.58, -0.40), Vector3(1.00, 0.14,  3.80), c_ceiling) # Port strip alongside Flight 0
	_st_box(st, Vector3( 1.35, 4.58, -0.40), Vector3(7.00, 0.14,  3.80), c_ceiling) # Center+Stbd strip alongside Flight 0
	# Lower deck perimeter hull bulkheads (x = +-4.82, z = -9.05, z = +16.85)
	_st_box(st, Vector3(-4.82, 3.22, 3.90), Vector3(0.22, 2.74, 26.00), c_wall_low)
	_st_box(st, Vector3( 4.82, 3.22, 3.90), Vector3(0.22, 2.74, 26.00), c_wall_low)
	_st_box(st, Vector3( 0.00, 3.22, -9.05), Vector3(9.76, 2.74, 0.22), c_wall_low)
	_st_box(st, Vector3( 0.00, 3.22, 16.85), Vector3(9.76, 2.74, 0.22), c_wall_low)
	# Overhead steel hull structural rib beams (gives authentic below-deck naval depth!)
	for rib_z: float in [-7.2, -4.4, -1.6, 1.8, 5.6, 8.8, 12.0, 15.2]:
		_st_box(st, Vector3(0.0, 4.42, rib_z), Vector3(9.50, 0.14, 0.14), c_locker)

	# Heavy Watertight Bulkhead separating Room 4 (Phong Hau Can) & Room 5 (Phong May) at z = +3.60!
	_st_box(st, Vector3(-2.90, 3.22, 3.60), Vector3(3.90, 2.74, 0.26), c_locker)
	_st_box(st, Vector3( 2.90, 3.22, 3.60), Vector3(3.90, 2.74, 0.26), c_locker)
	_st_box(st, Vector3( 0.00, 4.18, 3.60), Vector3(2.06, 0.80, 0.28), c_locker)
	# Crisp yellow-black watertight doorway coaming frame & dogged open steel hatch leaf
	_st_box(st, Vector3(-0.98, 2.86, 3.60), Vector3(0.10, 1.94, 0.32), c_gold)
	_st_box(st, Vector3( 0.98, 2.86, 3.60), Vector3(0.10, 1.94, 0.32), c_gold)
	_st_box(st, Vector3( 0.00, 3.82, 3.60), Vector3(2.06, 0.10, 0.32), c_gold)
	_st_box(st, Vector3(-1.42, 2.86, 3.88), Vector3(0.84, 1.86, 0.08), c_console_hi, Vector3(0.0, 0.35, 0.0)) # Swung-open hatch leaf
	_st_cyl(st, Vector3(-1.35, 2.86, 3.96), 0.14, 0.14, 0.04, c_brass, 8, Vector3(PI * 0.5, 0.0, 0.0))      # Brass dogging wheel

	# --------------------------------------------------------------------------
	# ROOM 4: PHONG HAU CAN (Y=1.90, x in [-4.75..+4.75], z in [-9.00..+3.50])
	#         76mm/23mm ammo crate racks, rations/freshwater pallets, lifejacket & medical cabinets!
	# --------------------------------------------------------------------------
	# 1. Forward Bulkhead 76mm & 23mm Ordnance Ammo Racks (z = -8.25, x in [-4.20..+4.20])
	for ax_rack: float in [-3.10, -1.05, 1.05, 3.10]:
		# Steel rack frame (3 shelves)
		_st_box(st, Vector3(ax_rack, 2.98, -8.35), Vector3(1.86, 2.12, 0.08), c_trim_dk)
		for sx_p: float in [-0.88, 0.88]:
			_st_box(st, Vector3(ax_rack + sx_p, 2.98, -7.85), Vector3(0.07, 2.12, 0.07), c_trim_dk)
		for sy_sh: float in [2.12, 2.84, 3.56]:
			_st_box(st, Vector3(ax_rack, sy_sh, -8.10), Vector3(1.82, 0.06, 0.62), c_locker)
			# Olive-drab 76mm & 23mm ammo crates + yellow ordnance stencil bands
			_st_box(st, Vector3(ax_rack - 0.44, sy_sh + 0.24, -8.10), Vector3(0.76, 0.40, 0.52), c_ammo_olive)
			_st_box(st, Vector3(ax_rack - 0.44, sy_sh + 0.24, -7.83), Vector3(0.54, 0.06, 0.02), c_gold)
			_st_box(st, Vector3(ax_rack + 0.44, sy_sh + 0.24, -8.10), Vector3(0.76, 0.40, 0.52), c_ammo_olive)
			_st_box(st, Vector3(ax_rack + 0.44, sy_sh + 0.24, -7.83), Vector3(0.54, 0.06, 0.02), c_red)

	# Port-Forward 76mm Ready-Round Brass Shell Tube Rack (x = -4.15, z in [-7.10..-3.40])
	for az_p: float in [-6.35, -4.45]:
		_st_box(st, Vector3(-4.15, 2.88, az_p), Vector3(0.86, 1.92, 1.66), c_locker)
		for sy_s: float in [2.25, 2.88, 3.50]:
			for sz_o: float in [-0.52, -0.18, 0.18, 0.52]:
				_st_cyl(st, Vector3(-3.98, sy_s, az_p + sz_o), 0.11, 0.11, 0.68, c_ammo_olive, 8, Vector3(0.0, 0.0, PI * 0.5))
				_st_cyl(st, Vector3(-3.63, sy_s, az_p + sz_o), 0.09, 0.09, 0.05, c_brass, 8, Vector3(0.0, 0.0, PI * 0.5))

	# 2. Starboard Rations & Freshwater Provision Pallets (x in [2.85..4.55], z in [-6.50..+2.20])
	for pz_r: float in [-5.60, -3.40, -1.20, 1.00]:
		# Wooden deck pallet
		_st_box(st, Vector3(3.75, 1.98, pz_r), Vector3(1.56, 0.14, 1.82), c_wood)
		if pz_r < -2.0:
			# Dry-ration supply crates stacked 2-high
			_st_box(st, Vector3(3.75, 2.38, pz_r - 0.42), Vector3(1.36, 0.64, 0.78), c_crate_tan)
			_st_box(st, Vector3(3.75, 2.38, pz_r + 0.42), Vector3(1.36, 0.64, 0.78), c_crate_tan)
			_st_box(st, Vector3(3.85, 2.98, pz_r), Vector3(1.18, 0.56, 1.24), c_wood_lt)
		else:
			# Blue 20L freshwater jerrycans & sealed drinking water packs
			for jx: float in [3.32, 3.76, 4.20]:
				for jz: float in [-0.56, 0.0, 0.56]:
					_st_box(st, Vector3(jx, 2.34, pz_r + jz), Vector3(0.34, 0.56, 0.42), c_water_blue)
					_st_cyl(st, Vector3(jx, 2.66, pz_r + jz), 0.05, 0.05, 0.08, c_cot_white, 6)

	# 3. Aft-Port Medical Cabinet (w/ crisp geometric Red Cross) & Orange SOLAS Lifejacket Cabinet (x = -4.28, z = +2.55)
	_st_box(st, Vector3(-4.28, 2.92, 2.25), Vector3(0.76, 2.02, 1.04), c_cot_white) # Medical supply cabinet
	_st_box(st, Vector3(-3.89, 3.22, 2.25), Vector3(0.03, 0.42, 0.12), c_red)       # Red Cross vertical bar
	_st_box(st, Vector3(-3.89, 3.22, 2.25), Vector3(0.03, 0.12, 0.42), c_red)       # Red Cross horizontal bar
	_st_box(st, Vector3(-4.28, 2.92, 3.12), Vector3(0.76, 2.02, 0.64), c_locker)    # SOLAS Lifejacket rack
	for lj_y: float in [2.32, 2.86, 3.40]:
		_st_box(st, Vector3(-4.18, lj_y, 3.12), Vector3(0.56, 0.34, 0.52), c_orange_sol)

	# --------------------------------------------------------------------------
	# ROOM 5: PHONG MAY (Y=1.90, x in [-4.75..+4.75], z in [+3.75..+16.80])
	#         2 Large MTU 16V 4000 Diesels (x = +-2.35, z = 6.20..13.20), Catwalk & Gauge Board (+2.30, 1.90, 4.60)!
	# --------------------------------------------------------------------------
	# Steel Center Catwalk (x in [-1.05..+1.05], z in [3.75..16.50]) w/ Yellow Safety Curbs & Guardrails!
	_st_box(st, Vector3(0.0, 1.93, 10.15), Vector3(2.04, 0.06, 12.70), c_catwalk)
	for side_sign: float in [-1.0, 1.0]:
		_st_box(st, Vector3(side_sign * 1.04, 1.96, 10.15), Vector3(0.08, 0.08, 12.70), c_gold)
		# Protective handrails separating catwalk from massive MTU engines (z in [5.85..15.80])
		_st_strut(st, Vector3(side_sign * 1.06, 2.86, 5.85), Vector3(side_sign * 1.06, 2.86, 15.80), 0.026, c_rail)
		_st_strut(st, Vector3(side_sign * 1.06, 2.40, 5.85), Vector3(side_sign * 1.06, 2.40, 15.80), 0.020, c_rail)
		for rp_z: float in [5.85, 8.35, 10.85, 13.35, 15.80]:
			_st_box(st, Vector3(side_sign * 1.06, 2.40, rp_z), Vector3(0.05, 0.94, 0.05), c_rail)

	# 2 Massive MTU 16V 4000 Marine Diesel Engines (Port x=-2.35, Starboard x=+2.35, z = 6.20..13.20)
	for side_sign: float in [-1.0, 1.0]:
		var ex: float = side_sign * 2.35
		# Heavy vibration-isolated steel engine bedplate & sump base
		_st_box(st, Vector3(ex, 2.12, 9.70), Vector3(2.06, 0.44, 7.10), c_mtu_dk)
		# Main steel-blue V16 crankcase block
		_st_box(st, Vector3(ex, 2.74, 9.70), Vector3(1.52, 0.86, 6.70), c_mtu_blue)
		# Angled Twin V-Bank Cylinder Heads (left & right 45-deg banks w/ 8 cylinder rocker covers each!)
		_st_box(st, Vector3(ex - 0.56, 3.26, 9.70), Vector3(0.66, 0.62, 6.40), c_mtu_blue, Vector3(0.0, 0.0,  0.42))
		_st_box(st, Vector3(ex + 0.56, 3.26, 9.70), Vector3(0.66, 0.62, 6.40), c_mtu_blue, Vector3(0.0, 0.0, -0.42))
		for ci: int in range(8):
			var cz_c: float = 6.82 + float(ci) * 0.82
			_st_box(st, Vector3(ex - 0.72, 3.52, cz_c), Vector3(0.32, 0.16, 0.56), c_turbo_silv, Vector3(0.0, 0.0,  0.42))
			_st_box(st, Vector3(ex + 0.72, 3.52, cz_c), Vector3(0.32, 0.16, 0.56), c_turbo_silv, Vector3(0.0, 0.0, -0.42))
		# Twin Silver Turbochargers & Charge-Air Intercoolers (fore z=6.65 & aft z=12.65)
		for tz_tb: float in [6.75, 12.55]:
			_st_cyl(st, Vector3(ex - 0.34, 3.74, tz_tb), 0.28, 0.28, 0.74, c_turbo_silv, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_st_cyl(st, Vector3(ex + 0.34, 3.74, tz_tb), 0.28, 0.28, 0.74, c_turbo_silv, 10, Vector3(PI * 0.5, 0.0, 0.0))
			_st_box(st, Vector3(ex, 3.62, tz_tb), Vector3(0.76, 0.44, 0.84), c_stainless)
		# Insulated Exhaust Collector Manifolds & Twin Vertical Exhaust Pipes rising straight into Twin Funnels!
		_st_cyl(st, Vector3(ex, 3.84, 9.80), 0.24, 0.24, 5.80, c_exhaust_wrp, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(ex, 4.20, 12.40), 0.28, 0.26, 0.82, c_exhaust_wrp, 10)
		_st_cyl(st, Vector3(side_sign * 3.85, 4.18, 13.40), 0.26, 0.26, 0.86, c_exhaust_wrp, 10)
		_st_strut(st, Vector3(ex, 4.02, 12.40), Vector3(side_sign * 3.85, 4.08, 13.40), 0.20, c_exhaust_wrp)
		# Bright Yellow Fuel Supply Pipes & Inline Filters + Red Coolant Pipes & Heat-Exchanger Drums!
		_st_cyl(st, Vector3(ex - side_sign * 0.96, 2.92, 9.70), 0.065, 0.065, 6.80, c_pipe_yel, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(ex - side_sign * 0.96, 2.52, 7.60), 0.12, 0.12, 0.46, c_pipe_yel, 8)  # Fuel filter canister
		_st_cyl(st, Vector3(ex - side_sign * 0.96, 3.24, 9.70), 0.075, 0.075, 6.80, c_pipe_red, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(ex + side_sign * 0.98, 2.74, 8.20), 0.22, 0.22, 1.55, c_pipe_red, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Coolant heat exchanger
		# Overhead yellow/red service pipe runs along engine room ceiling
		_st_cyl(st, Vector3(side_sign * 1.45, 4.26, 10.20), 0.055, 0.055, 12.20, c_pipe_yel, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(side_sign * 1.72, 4.26, 10.20), 0.065, 0.065, 12.20, c_pipe_red, 8, Vector3(PI * 0.5, 0.0, 0.0))
		# Marine Reduction Gearbox (z = 13.4..14.95) & Polished Propeller Drive Shaft aft to stern gland (z = 16.75)!
		_st_box(st, Vector3(ex, 2.58, 14.18), Vector3(1.58, 1.24, 1.48), c_mtu_dk)
		_st_cyl(st, Vector3(ex, 2.48, 13.32), 0.52, 0.52, 0.26, c_turbo_silv, 12, Vector3(PI * 0.5, 0.0, 0.0)) # Flywheel coupling
		_st_cyl(st, Vector3(ex, 2.38, 15.82), 0.19, 0.19, 1.88, c_turbo_silv, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Propeller shaft
		_st_cyl(st, Vector3(ex, 2.38, 16.68), 0.34, 0.34, 0.26, c_brass, 10, Vector3(PI * 0.5, 0.0, 0.0))      # Stern-tube gland

	# Engine Room Monitoring Gauge Board at (+2.30, 1.90, 4.60)
	_st_box(st, Vector3(2.30, 2.86, 4.60), Vector3(1.42, 1.92, 0.64), c_console)
	_st_box(st, Vector3(2.30, 2.74, 4.94), Vector3(1.36, 0.14, 0.26), c_console_hi, Vector3(0.32, 0.0, 0.0)) # Sloped control desk lip
	_st_box(st, Vector3(2.30, 3.38, 4.94), Vector3(1.30, 0.72, 0.06), c_trim_dk)                             # Gauge bezel panel
	for gx_d: float in [1.82, 2.14, 2.46, 2.78]:
		_st_cyl(st, Vector3(gx_d, 3.56, 4.98), 0.095, 0.095, 0.03, c_cot_white, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Analog pressure dials
		_st_cyl(st, Vector3(gx_d, 3.56, 4.995), 0.015, 0.015, 0.02, c_red, 6, Vector3(PI * 0.5, 0.0, 0.0))

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_interior_mat())
	_cached_lower_interior_mesh = m
	return m


static func _add_naval_chair(st: SurfaceTool, floor_pos: Vector3, yaw: float, seat_h: float, c_pad: Color, c_base: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	var p: Vector3 = floor_pos
	_st_cyl(st, p + Vector3(0.0, 0.04, 0.0), 0.24, 0.20, 0.08, c_base, 8)
	_st_cyl(st, p + Vector3(0.0, seat_h * 0.5, 0.0), 0.05, 0.05, seat_h - 0.08, c_base, 8)
	_st_box(st, p + Vector3(0.0, seat_h - 0.045, 0.0), Vector3(0.50, 0.09, 0.48), c_pad, Vector3(0.0, yaw, 0.0))
	var back_pos: Vector3 = p + b * Vector3(0.0, seat_h + 0.28, 0.22)
	_st_box(st, back_pos, Vector3(0.48, 0.52, 0.08), c_pad, Vector3(0.0, yaw, 0.0))
	for ax: float in [-0.26, 0.26]:
		var arm_pos: Vector3 = p + b * Vector3(ax, seat_h + 0.16, 0.02)
		_st_box(st, arm_pos, Vector3(0.06, 0.06, 0.42), c_base, Vector3(0.0, yaw, 0.0))


# ==============================================================================
# 4. REVERSE-RAKED ANTI-GLARE 360-DEGREE BRIDGE GLASS, STAIRWELL GLASS & PORTHOLES (1 DC)
# ==============================================================================

static func _get_or_build_glass_mesh() -> ArrayMesh:
	if _cached_glass_mesh != null:
		return _cached_glass_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_g := Color.WHITE

	# 360-Degree Reverse-Raked Anti-Glare Bridge Glass Band: Y = 12.48 .. 13.92m (height 1.44m)
	var y_b: float = 12.48; var y_t: float = 13.92
	var z_fb: float = -9.28; var z_ft: float = -9.56
	# 1. Front panoramic bridge windshield (tilts outward from z=-9.28 at sill to z=-9.56 at top!)
	_st_quad(st, Vector3(-3.68, y_b, z_fb), Vector3(-3.68, y_t, z_ft), Vector3(3.68, y_t, z_ft), Vector3(3.68, y_b, z_fb), c_g)
	# 2. Angled forward bridge corner panes (reverse-raked outward!)
	_st_quad(st, Vector3(-4.42, y_b, -8.30), Vector3(-4.52, y_t, -8.46), Vector3(-3.68, y_t, z_ft), Vector3(-3.68, y_b, z_fb), c_g)
	_st_quad(st, Vector3( 3.68, y_b, z_fb),  Vector3( 3.68, y_t, z_ft),  Vector3( 4.52, y_t, -8.46), Vector3( 4.42, y_b, -8.30), c_g)
	# 3. Port & Starboard Side Bridge Windows (forward corners meet chamfer panes at z=-8.46, aft corners at z=-1.84 -> 0cm gap!)
	for side_sign: float in [-1.0, 1.0]:
		var sx_b: float = side_sign * 4.42
		var sx_t: float = side_sign * 4.52
		_st_quad(st, Vector3(sx_b, y_b, -6.45), Vector3(sx_t, y_t, -6.45), Vector3(sx_t, y_t, -8.46), Vector3(sx_b, y_b, -8.30), c_g)
		_st_quad(st, Vector3(sx_b, y_b, -1.96), Vector3(sx_t, y_t, -1.84), Vector3(sx_t, y_t, -4.35), Vector3(sx_b, y_b, -4.35), c_g)
	# 4. ENTIRE REAR WALL 360-DEG PANORAMIC GLASS (x in [-4.42..+4.42], covering [-4.30..+4.30] completely, z = -1.96 -> -1.84!)
	_st_quad(st, Vector3(-4.42, y_b, -1.96), Vector3(-4.52, y_t, -1.84), Vector3(4.52, y_t, -1.84), Vector3(4.42, y_b, -1.96), c_g)
	# 5. Low Tempered Safety Glass Panes bordering SE Bridge Stairwell Opening (Y = 11.46..12.26m, below 12.48m sill!)
	_st_quad(st, Vector3(1.74, 11.46, -5.53), Vector3(1.74, 12.26, -5.53), Vector3(1.74, 12.26, -2.17), Vector3(1.74, 11.46, -2.17), c_g)
	_st_quad(st, Vector3(3.26, 11.46, -2.17), Vector3(3.26, 12.26, -2.17), Vector3(3.26, 12.26, -5.53), Vector3(3.26, 11.46, -5.53), c_g)
	_st_quad(st, Vector3(1.76, 11.46, -2.15), Vector3(1.76, 12.26, -2.15), Vector3(3.24, 12.26, -2.15), Vector3(3.24, 11.46, -2.15), c_g)
	# 6. Comp 3 Round Brass Porthole Glazing
	for side_sign: float in [-1.0, 1.0]:
		for pz: float in [8.50, 11.00, 13.50]:
			var px: float = side_sign * 4.18
			_st_quad(st, Vector3(px, 6.48, pz - 0.24), Vector3(px, 6.96, pz - 0.24), Vector3(px, 6.96, pz + 0.24), Vector3(px, 6.48, pz + 0.24), c_g)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_glass_mat())
	_cached_glass_mesh = m
	return m


# ==============================================================================
# 5. DAMEN IBS 6 MFD SCREENS + OVERHEAD CONSOLE + PAPER CHART & CIC SCREENS (1 DC each)
# ==============================================================================

static func _get_or_build_screens_mesh() -> ArrayMesh:
	if _cached_screens_mesh != null:
		return _cached_screens_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1024x1024 Screens & Charts Atlas UV Rects (4px bleed padding inside each tile):
	var pad: float = 4.0 / 1024.0
	var uv_ecdis  := Rect2(0.00 + pad, 0.00 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0) # Screen 1: ECDIS Truong Sa
	var uv_radar  := Rect2(0.25 + pad, 0.00 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0) # Screen 2: Surface Radar PPI
	var uv_mtu    := Rect2(0.50 + pad, 0.00 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0) # Screen 3: Twin MTU & Props
	var uv_cctv   := Rect2(0.75 + pad, 0.00 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0) # Screen 4: Bow & Helideck CCTV
	var uv_fire   := Rect2(0.00 + pad, 0.25 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0) # Screen 5: Fire & Water Cannon
	var uv_meteo  := Rect2(0.25 + pad, 0.25 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0) # Screen 6: Meteo & Wind
	var uv_overhd := Rect2(0.50 + pad, 0.25 + pad, 0.50 - pad * 2.0, 0.125 - pad * 2.0) # Overhead Bridge Console
	var uv_chart  := Rect2(0.00 + pad, 0.50 + pad, 0.50 - pad * 2.0, 0.50 - pad * 2.0)  # Paper Nautical Chart
	var uv_heli   := Rect2(0.75 + pad, 0.50 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0)  # Aft Flight-Deck SAR Ops Display

	# Screen 1 (Port U-Wing, angled +0.56 rad inward + -0.42 rad tilt upward, +3.00m): ECDIS Hai do Truong Sa
	var port_b := Basis.from_euler(Vector3(-0.42, 0.56, 0.0))
	var port_c: Vector3 = Vector3(-2.54, 11.88, -7.70) + Basis(Vector3.UP, 0.56) * Vector3(0.0, 0.72, -0.10) + port_b.z * 0.165
	_st_uv_quad_xf(st, Transform3D(port_b, port_c), 0.94, 0.32, uv_ecdis)

	# Screens 2, 3, 4, 5 across Center Wraparound IBS Console (Dual Radar PPI + MTU Engine + Fire-Control, +3.00m!)
	var ctr_b := Basis.from_euler(Vector3(-0.42, 0.0, 0.0))
	var ctr_specs: Array[Array] = [
		[-1.36, uv_radar],
		[-0.46, uv_fire],
		[ 0.46, uv_mtu],
		[ 1.36, uv_radar],
	]
	for cs: Array in ctr_specs:
		var cx: float = float(cs[0])
		var uv_r: Rect2 = cs[1] as Rect2
		var sc_pos: Vector3 = Vector3(cx, 12.60, -8.12) + ctr_b.z * 0.185
		_st_uv_quad_xf(st, Transform3D(ctr_b, sc_pos), 0.78, 0.32, uv_r)
	# Compact CCTV Bow/Helideck Auxiliary Monitor atop Starboard Console Pedestal
	var aux_b := Basis.from_euler(Vector3(-0.32, -0.28, 0.0))
	_st_uv_quad_xf(st, Transform3D(aux_b, Vector3(1.88, 12.62, -7.88)), 0.34, 0.24, uv_cctv)

	# Screen 6 (Starboard U-Wing, angled -0.56 rad inward + -0.42 rad tilt upward, +3.00m): Khi tuong & Gio
	var stbd_b := Basis.from_euler(Vector3(-0.42, -0.56, 0.0))
	var stbd_c: Vector3 = Vector3(2.54, 11.88, -7.70) + Basis(Vector3.UP, -0.56) * Vector3(0.0, 0.72, -0.10) + stbd_b.z * 0.165
	_st_uv_quad_xf(st, Transform3D(stbd_b, stbd_c), 0.94, 0.32, uv_meteo)

	# 7. Overhead Bridge Console Display Strip (Speed | Heading | Rudder | Wind, +3.00m!)
	var oh_b := Basis.from_euler(Vector3(0.36, 0.0, 0.0))
	var oh_pos: Vector3 = Vector3(0.0, 13.84, -8.88) + oh_b.z * 0.192
	_st_uv_quad_xf(st, Transform3D(oh_b, oh_pos), 3.92, 0.25, uv_overhd)

	# 8. Paper Chart Table Flat East Sea Nautical Chart (Y = 12.465 facing +Y, lamp-lit parchment!)
	_st_uv_quad(
		st,
		Vector3(-3.38, 12.465, -2.46), Vector3(-3.38, 12.465, -3.24),
		Vector3(-1.52, 12.465, -3.24), Vector3(-1.52, 12.465, -2.46),
		Vector2(uv_chart.position.x, uv_chart.end.y),
		Vector2(uv_chart.position.x, uv_chart.position.y),
		Vector2(uv_chart.end.x, uv_chart.position.y),
		Vector2(uv_chart.end.x, uv_chart.end.y)
	)

	# 9. Compact Aft Flight-Deck / Helicopter-Ops Console Display (facing up-forward toward operator overlooking aft helideck, Y<=12.43m!)
	_st_uv_quad(
		st,
		Vector3(1.06, 12.382, -2.52), Vector3(1.06, 12.432, -2.20),
		Vector3(0.42, 12.432, -2.20), Vector3(0.42, 12.382, -2.52),
		Vector2(uv_heli.position.x, uv_heli.end.y),
		Vector2(uv_heli.position.x, uv_heli.position.y),
		Vector2(uv_heli.end.x, uv_heli.position.y),
		Vector2(uv_heli.end.x, uv_heli.end.y)
	)

	var m_br_sc: ArrayMesh = st.commit()
	m_br_sc.surface_set_material(0, _get_screens_mat())
	_cached_screens_mesh = m_br_sc
	return m_br_sc


static func _get_or_build_lower_screens_mesh() -> ArrayMesh:
	if _cached_lower_screens_mesh != null:
		return _cached_lower_screens_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var pad: float = 4.0 / 1024.0
	var uv_radar := Rect2(0.25 + pad, 0.00 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0)
	var uv_mtu   := Rect2(0.50 + pad, 0.00 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0)
	var uv_fire  := Rect2(0.00 + pad, 0.25 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0)
	var uv_sand  := Rect2(0.50 + pad, 0.50 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0)
	var uv_heli  := Rect2(0.75 + pad, 0.50 + pad, 0.25 - pad * 2.0, 0.25 - pad * 2.0)

	# Room 1 CIC Tactical East Sea Sandtable Glowing Map (facing +Y at (-0.20, 6.13, -0.45))
	_st_uv_quad(
		st,
		Vector3(-0.98, 6.13,  0.11), Vector3(-0.98, 6.13, -1.01),
		Vector3( 0.58, 6.13, -1.01), Vector3( 0.58, 6.13,  0.11),
		Vector2(uv_sand.position.x, uv_sand.end.y), Vector2(uv_sand.position.x, uv_sand.position.y),
		Vector2(uv_sand.end.x, uv_sand.position.y), Vector2(uv_sand.end.x, uv_sand.end.y)
	)

	# Room 1 CIC Forward Weapon Console Displays: 76mm FCS (-2.55) & 23mm FCS (-0.15)
	_st_uv_quad(
		st,
		Vector3(-3.27, 6.18, -4.34), Vector3(-3.27, 6.66, -4.46),
		Vector3(-1.83, 6.66, -4.46), Vector3(-1.83, 6.18, -4.34),
		Vector2(uv_radar.position.x, uv_radar.end.y), Vector2(uv_radar.position.x, uv_radar.position.y),
		Vector2(uv_radar.end.x, uv_radar.position.y), Vector2(uv_radar.end.x, uv_radar.end.y)
	)
	_st_uv_quad(
		st,
		Vector3(-0.87, 6.18, -4.34), Vector3(-0.87, 6.66, -4.46),
		Vector3( 0.57, 6.66, -4.46), Vector3( 0.57, 6.18, -4.34),
		Vector2(uv_fire.position.x, uv_fire.end.y), Vector2(uv_fire.position.x, uv_fire.position.y),
		Vector2(uv_fire.end.x, uv_fire.position.y), Vector2(uv_fire.end.x, uv_fire.end.y)
	)

	# Room 1 Aft-Port SAR-01 HeliOps Console Screen (facing -Z at x=-2.35, z=+4.34)
	_st_uv_quad(
		st,
		Vector3(-1.62, 6.18, 4.34), Vector3(-1.62, 6.64, 4.45),
		Vector3(-3.08, 6.64, 4.45), Vector3(-3.08, 6.18, 4.34),
		Vector2(uv_heli.position.x, uv_heli.end.y), Vector2(uv_heli.position.x, uv_heli.position.y),
		Vector2(uv_heli.end.x, uv_heli.position.y), Vector2(uv_heli.end.x, uv_heli.end.y)
	)

	# Room 1 Aft-Starboard Water Cannon Control Console Screen (facing -Z at x=+2.35, z=+4.34)
	_st_uv_quad(
		st,
		Vector3(3.08, 6.18, 4.34), Vector3(3.08, 6.64, 4.45),
		Vector3(1.62, 6.64, 4.45), Vector3(1.62, 6.18, 4.34),
		Vector2(uv_fire.position.x, uv_fire.end.y), Vector2(uv_fire.position.x, uv_fire.position.y),
		Vector2(uv_fire.end.x, uv_fire.position.y), Vector2(uv_fire.end.x, uv_fire.end.y)
	)

	# Room 5 Engine Room Monitoring Gauge Board Glowing MTU Telemetry Screen at (+2.30, 3.12, 4.98, facing +Z!)
	_st_uv_quad(
		st,
		Vector3(1.74, 2.98, 4.99), Vector3(1.74, 3.40, 4.99),
		Vector3(2.86, 3.40, 4.99), Vector3(2.86, 2.98, 4.99),
		Vector2(uv_mtu.position.x, uv_mtu.end.y), Vector2(uv_mtu.position.x, uv_mtu.position.y),
		Vector2(uv_mtu.end.x, uv_mtu.position.y), Vector2(uv_mtu.end.x, uv_mtu.end.y)
	)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_screens_mat())
	_cached_lower_screens_mesh = m
	return m


# ==============================================================================
# 6. EMISSIVE NAV LIGHTS, IBS BACKLIT LED BUTTON STRIPS & CHART LAMP (1 DC, 0 LIGHTS!)
# ==============================================================================

static func _get_or_build_emissive_mesh() -> ArrayMesh:
	if _cached_emissive_mesh != null:
		return _cached_emissive_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_led_warm := Color(1.00, 0.96, 0.88)
	var c_lamp_amb := Color(1.00, 0.86, 0.56)
	var c_nav_red  := Color(1.00, 0.16, 0.12)
	var c_nav_grn  := Color(0.14, 1.00, 0.36)
	var c_nav_wht  := Color(1.00, 0.98, 0.90)
	var c_heli_amb := Color(1.00, 0.78, 0.18)
	var c_led_cyan := Color(0.24, 0.90, 1.00)

	# Comp 1 Bridge ceiling LED strips (+3.00m, visible cleanly through 360-deg panoramic glass)
	for lx: float in [-2.2, 0.0, 2.2]:
		_st_box(st, Vector3(lx, 14.00, -5.20), Vector3(0.18, 0.04, 2.40), c_led_warm)

	# Deck 2 Stairwell Landing emissive ceiling strip (0 dynamic lights!)
	_st_box(st, Vector3(2.95, 11.02, -2.75), Vector3(1.20, 0.04, 0.14), c_led_warm)

	# IBS Console Backlit LED Indicator Button Strips along Center Wraparound Worktop (+3.00m, 0 dynamic lights!)
	var led_cols: Array[Color] = [c_nav_grn, c_led_cyan, c_nav_grn, c_heli_amb, c_led_cyan, c_nav_grn, c_nav_red]
	for panel_x: float in [-1.52, -0.92, 1.12, 1.62]:
		for bi: int in range(7):
			var bx: float = panel_x - 0.18 + float(bi) * 0.06
			var lc: Color = led_cols[bi]
			_st_box(st, Vector3(bx, 12.468, -7.72), Vector3(0.032, 0.012, 0.022), lc)

	# Twin EOT Throttle Quadrant Detent Backlit Strip (Green Ahead / White Stop / Red Astern, +3.00m)
	_st_box(st, Vector3(0.58, 12.555, -7.66), Vector3(0.045, 0.008, 0.12), c_nav_grn)
	_st_box(st, Vector3(0.58, 12.555, -7.56), Vector3(0.045, 0.008, 0.03), c_nav_wht)
	_st_box(st, Vector3(0.58, 12.555, -7.46), Vector3(0.045, 0.008, 0.10), c_nav_red)

	# Port U-Wing VHF Channel 16 Cyan Display & Intercom Ready Green LED (+3.00m)
	var port_xf := Transform3D(Basis(Vector3.UP, 0.56), Vector3(-2.54, 11.88, -7.70))
	_st_box_xf(st, port_xf, Vector3(-0.36, 0.682, 0.24), Vector3(0.14, 0.012, 0.05), c_led_cyan)
	_st_box_xf(st, port_xf, Vector3( 0.24, 0.682, 0.29), Vector3(0.03, 0.012, 0.03), c_nav_grn)

	# Starboard U-Wing Fire & SAR Status LED Row (+3.00m)
	var stbd_xf := Transform3D(Basis(Vector3.UP, -0.56), Vector3(2.54, 11.88, -7.70))
	for si: int in range(4):
		var slc: Color = c_nav_grn if si < 3 else c_heli_amb
		_st_box_xf(st, stbd_xf, Vector3(0.04 + float(si) * 0.065, 0.658, 0.24), Vector3(0.036, 0.012, 0.026), slc)

	# Aft Flight-Deck Control Console Status LED Strip (Helideck Ready Green / Wind Cyan / Foam Amber)
	for ahi: int in range(4):
		var alc: Color = c_nav_grn if ahi < 2 else (c_led_cyan if ahi == 2 else c_heli_amb)
		_st_box(st, Vector3(1.18 + float(ahi) * 0.055, 12.42, -2.35), Vector3(0.030, 0.010, 0.024), alc)

	# Compact Hooded Chart Lamp Warm Emissive Bulb Lens (inside shade over Paper Chart Table, +3.00m!)
	_st_sphere(st, Vector3(-2.96, 12.83, -2.82), 0.034, c_lamp_amb, 8, 6)

	# Exterior Navigation Lights (Port Red, Starboard Green, Masthead White, RAM Red-White-Red, Stern White, EO/IR LED!)
	_st_box(st, Vector3(-6.64, 12.54, -7.30), Vector3(0.20, 0.20, 0.24), c_nav_red)
	_st_box(st, Vector3( 6.64, 12.54, -7.30), Vector3(0.20, 0.20, 0.24), c_nav_grn)
	_st_box(st, Vector3( 0.00, 20.55, -5.58), Vector3(0.22, 0.24, 0.22), c_nav_wht)
	_st_box(st, Vector3( 0.00, 27.08, -5.20), Vector3(0.22, 0.24, 0.22), c_nav_wht)
	_st_box(st, Vector3( 0.00, 28.12, -5.20), Vector3(0.18, 0.20, 0.18), c_nav_red)
	_st_box(st, Vector3(-2.65, 20.42, -5.20), Vector3(0.14, 0.14, 0.14), c_nav_red)
	_st_box(st, Vector3( 2.65, 20.42, -5.20), Vector3(0.14, 0.14, 0.14), c_nav_wht)
	_st_box(st, Vector3( 0.00,  4.78, 39.88), Vector3(0.18, 0.16, 0.14), c_nav_wht) # Stern white nav light
	_st_box(st, Vector3( 0.00, 15.16, -8.52), Vector3(0.08, 0.04, 0.03), c_led_cyan) # EO/IR optical status LED
	# PortDavitControlBox Emissive LED Indicators at (-4.63, 6.02, 5.10) (+0 DC!)
	_st_box(st, Vector3(-4.63, 6.14, 5.02), Vector3(0.02, 0.045, 0.045), c_nav_grn)
	_st_box(st, Vector3(-4.63, 6.14, 5.10), Vector3(0.02, 0.045, 0.045), c_heli_amb)
	_st_box(st, Vector3(-4.63, 6.14, 5.18), Vector3(0.02, 0.045, 0.045), c_nav_red)
	_st_box(st, Vector3(-4.63, 5.96, 5.10), Vector3(0.02, 0.08,  0.22),  c_led_cyan)
	# Aft Helideck Perimeter Flush Guide Lights (amber/green)
	for hx: float in [-5.10, 5.10]:
		for hz: float in [22.5, 29.5, 36.5]:
			var hc: Color = c_nav_grn if hz == 29.5 else c_heli_amb
			_st_box(st, Vector3(hx, HELIDECK_Y + 0.05, hz), Vector3(0.16, 0.07, 0.16), hc)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_emissive_mat())
	_cached_emissive_mesh = m
	return m


static func _get_or_build_lower_emissive_mesh() -> ArrayMesh:
	if _cached_lower_emissive_mesh != null:
		return _cached_lower_emissive_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_led_warm     := Color(1.00, 0.96, 0.88)
	var c_led_cool     := Color(0.84, 0.96, 1.00)
	var c_led_ind      := Color(0.92, 0.98, 1.00)
	var c_led_grn      := Color(0.16, 1.00, 0.42)
	var c_led_amb      := Color(1.00, 0.78, 0.18)
	var c_led_red      := Color(1.00, 0.18, 0.14)
	var c_porthole_sky := Color(0.52, 0.78, 0.94)

	# Room 1 CIC cool tactical ceiling LEDs + combat console status strips
	for lz: float in [-3.2, -0.4, 2.6, 5.0]:
		_st_box(st, Vector3(-0.30, 8.06, lz), Vector3(2.80, 0.05, 0.18), c_led_cool)
	# Room 2 Phong Nghi, Center Corridor & Room 3 Phong An warm ceiling LEDs
	for lz: float in [8.2, 11.2, 14.2]:
		_st_box(st, Vector3(-2.60, 8.06, lz), Vector3(1.45, 0.05, 0.20), c_led_warm)
		_st_box(st, Vector3( 0.00, 8.06, lz), Vector3(0.90, 0.05, 0.16), c_led_warm)
		_st_box(st, Vector3( 2.60, 8.06, lz), Vector3(1.45, 0.05, 0.20), c_led_warm)
	# Porthole daylight glow disks in Phong Nghi & Phong An
	for side_sign: float in [-1.0, 1.0]:
		for pz: float in [8.50, 11.00, 13.50]:
			_st_cyl(st, Vector3(side_sign * 4.09, 6.72, pz), 0.25, 0.25, 0.04, c_porthole_sky, 12, Vector3(0.0, 0.0, PI * 0.5))
	# Room 4 Phong Hau Can industrial ceiling LED strips (Y = 4.46, clear of Flight 0!)
	for lz4: float in [-7.2, -4.4, 2.2]:
		_st_box(st, Vector3(0.0, 4.46, lz4), Vector3(3.20, 0.05, 0.18), c_led_ind)
	_st_box(st, Vector3(1.20, 4.46, -0.80), Vector3(2.20, 0.05, 0.18), c_led_ind)
	# Room 5 Phong May overhead industrial LED tubes along catwalk & over twin MTU diesels
	for lz5: float in [5.4, 8.6, 11.8, 15.0]:
		_st_box(st, Vector3( 0.00, 4.46, lz5), Vector3(1.50, 0.05, 0.18), c_led_ind)
		_st_box(st, Vector3(-2.35, 4.46, lz5), Vector3(1.10, 0.05, 0.16), c_led_warm)
		_st_box(st, Vector3( 2.35, 4.46, lz5), Vector3(1.10, 0.05, 0.16), c_led_warm)
	# Room 5 Engine Monitoring Gauge Board status lamps at (+2.30, 2.86, 5.02)
	for gi: int in range(6):
		var glx: float = 1.78 + float(gi) * 0.20
		var glc: Color = c_led_grn if gi < 4 else (c_led_amb if gi == 4 else c_led_red)
		_st_box(st, Vector3(glx, 2.82, 5.05), Vector3(0.06, 0.04, 0.03), glc)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_emissive_mat())
	_cached_lower_emissive_mesh = m
	return m


# ==============================================================================
# 7A. BOW 76MM STEALTH NAVAL TURRET (+2 DC TOTAL) & PORT SIDE DAVIT CRANE MESHES
# ==============================================================================

static func _get_or_build_turret76_cupola_mesh() -> ArrayMesh:
	if _cached_turret76_cupola_mesh != null:
		return _cached_turret76_cupola_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_stealth    := Color(0.84, 0.86, 0.88)
	var c_stealth_hi := Color(0.90, 0.91, 0.93)
	var c_stealth_sh := Color(0.72, 0.75, 0.78)
	var c_dark       := Color(0.14, 0.17, 0.20)
	var c_steel      := Color(0.36, 0.40, 0.45)

	# Stealth faceted cupola (OTO Melara 76mm Super Rapid / AK-176MA angular RCS profile, R ~= 1.95m!)
	# Rotating armored base ring (Y = 0.00..0.24)
	_st_cyl(st, Vector3(0.0, 0.12, 0.0), 1.92, 1.86, 0.24, c_steel, 16)

	# 8-vertex lower-to-mid faceted stealth skirt (Y = 0.22 -> Y = 1.12) and upper tapered dome (Y = 1.12 -> Y = 2.08)
	var ring_b: Array[Vector3] = [
		Vector3(-0.92, 0.22, -1.86),  # 0: fwd-port
		Vector3( 0.92, 0.22, -1.86),  # 1: fwd-stbd
		Vector3( 1.64, 0.22, -0.78),  # 2: mid-fwd-stbd
		Vector3( 1.62, 0.22,  0.96),  # 3: mid-aft-stbd
		Vector3( 1.04, 0.22,  1.88),  # 4: aft-stbd
		Vector3(-1.04, 0.22,  1.88),  # 5: aft-port
		Vector3(-1.62, 0.22,  0.96),  # 6: mid-aft-port
		Vector3(-1.64, 0.22, -0.78),  # 7: mid-fwd-port
	]
	var ring_m: Array[Vector3] = [
		Vector3(-0.82, 1.14, -1.68),  # 0: sloped inward fwd
		Vector3( 0.82, 1.14, -1.68),  # 1
		Vector3( 1.48, 1.14, -0.68),  # 2: pronounced stealth chine knuckle!
		Vector3( 1.46, 1.14,  0.88),  # 3
		Vector3( 0.96, 1.14,  1.76),  # 4
		Vector3(-0.96, 1.14,  1.76),  # 5
		Vector3(-1.46, 1.14,  0.88),  # 6
		Vector3(-1.48, 1.14, -0.68),  # 7
	]
	var ring_t: Array[Vector3] = [
		Vector3(-0.62, 2.04, -1.04),  # 0: crisp upper faceted stealth roof
		Vector3( 0.62, 2.04, -1.04),  # 1
		Vector3( 1.04, 2.04, -0.34),  # 2
		Vector3( 1.02, 2.04,  0.72),  # 3
		Vector3( 0.68, 2.04,  1.42),  # 4
		Vector3(-0.68, 2.04,  1.42),  # 5
		Vector3(-1.02, 2.04,  0.72),  # 6
		Vector3(-1.04, 2.04, -0.34),  # 7
	]
	for i: int in range(8):
		var j: int = (i + 1) % 8
		var col_lo: Color = c_stealth if (i % 2 == 0) else c_stealth_sh
		var col_hi: Color = c_stealth_hi if (i % 2 == 0) else c_stealth
		_st_quad(st, ring_b[j], ring_m[j], ring_m[i], ring_b[i], col_lo)
		_st_quad(st, ring_m[j], ring_t[j], ring_t[i], ring_m[i], col_hi)
	# Faceted flat roof cap (non-degenerate CW upward triangles)
	var roof_c := Vector3(0.0, 2.08, 0.18)
	for i: int in range(8):
		var j: int = (i + 1) % 8
		var rn: Vector3 = (ring_t[j] - roof_c).cross(ring_t[i] - roof_c).normalized()
		if rn.length_squared() < 0.0001:
			rn = Vector3.UP
		st.set_color(c_stealth_hi); st.set_normal(rn); st.add_vertex(roof_c)
		st.set_color(c_stealth_hi); st.set_normal(rn); st.add_vertex(ring_t[i])
		st.set_color(c_stealth_hi); st.set_normal(rn); st.add_vertex(ring_t[j])

	# Forward Recessed Barrel Elevation Slot + Rear Service Hatch + Roof Sight Blister & Spent-Casing Port
	_st_box(st, Vector3(0.0, 1.24, -1.52), Vector3(0.56, 1.08, 0.36), c_dark, Vector3(-0.34, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 0.88,  1.84), Vector3(0.74, 0.92, 0.08), c_stealth_sh, Vector3(0.10, 0.0, 0.0)) # Rear hatch
	_st_box(st, Vector3(0.62, 2.16, -0.24), Vector3(0.32, 0.22, 0.44), c_steel) # Roof optronic sight hood
	_st_box(st, Vector3(-0.46, 0.46, -1.78), Vector3(0.24, 0.16, 0.12), c_dark) # Spent shell ejection port

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_turret76_mat())
	_cached_turret76_cupola_mesh = m
	return m


static func _get_or_build_turret76_barrel_mesh() -> ArrayMesh:
	if _cached_turret76_barrel_mesh != null:
		return _cached_turret76_barrel_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_mantlet := Color(0.52, 0.56, 0.60)
	var c_sleeve  := Color(0.38, 0.42, 0.47)
	var c_barrel  := Color(0.20, 0.23, 0.27)
	var c_muzzle  := Color(0.14, 0.16, 0.19)

	# 4.10m Naval 76mm Barrel Assembly (z = +0.25 -> z = -3.85, mounted inside Turret76mmBarrel for +Z 0.38m recoil!)
	_st_box(st, Vector3(0.0, 0.0, -0.10), Vector3(0.46, 0.46, 0.68), c_mantlet) # Armored recoil mantlet
	# Heavy water-cooled thermal barrel jacket (z = -0.44 -> -1.46)
	_st_cyl(st, Vector3(0.0, 0.0, -0.95), 0.145, 0.128, 1.04, c_sleeve, 12, Vector3(PI * 0.5, 0.0, 0.0))
	# Mid-barrel cylindrical bore evacuator / fume extractor bulge (z = -1.46 -> -2.06)
	_st_cyl(st, Vector3(0.0, 0.0, -1.76), 0.155, 0.155, 0.60, c_mantlet, 12, Vector3(PI * 0.5, 0.0, 0.0))
	# Tapered high-velocity 76mm rifled gun tube (z = -2.06 -> -3.66)
	_st_cyl(st, Vector3(0.0, 0.0, -2.86), 0.102, 0.074, 1.62, c_barrel, 12, Vector3(PI * 0.5, 0.0, 0.0))
	# Crisp heavy stepped muzzle collar & recoil brake tip (z = -3.66 -> -3.85)
	_st_cyl(st, Vector3(0.0, 0.0, -3.76), 0.092, 0.098, 0.22, c_muzzle, 12, Vector3(PI * 0.5, 0.0, 0.0))

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_turret76_mat())
	_cached_turret76_barrel_mesh = m
	return m


static func _get_or_build_port_davit_arm_mesh() -> ArrayMesh:
	if _cached_port_davit_arm_mesh != null:
		return _cached_port_davit_arm_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_arm_w := Color(0.88, 0.90, 0.92)
	var c_arm_s := Color(0.74, 0.77, 0.80)
	var c_steel := Color(0.32, 0.36, 0.41)
	var c_gold  := Color(0.92, 0.76, 0.16)

	# Heavy hydraulic slewing/luffing davit boom (origin = hinge at (-4.52, 7.25, z), tip = (-1.15, +3.85, 0.0) -> length 4.02m!)
	# At rotation.z = +1.28 rad, tip swings outboard to world x = -8.50m at Y = 7.25m, always >= 2.50m above deck!
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.16, 0.16, 0.34, c_steel, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_strut(st, Vector3(0.0, 0.0, 0.0), Vector3(-0.32, 1.85, 0.0), 0.13, c_arm_w)
	_st_strut(st, Vector3(-0.32, 1.85, 0.0), Vector3(-1.15, 3.85, 0.0), 0.11, c_arm_w)
	_st_strut(st, Vector3(0.04, 0.35, 0.0), Vector3(-0.72, 2.55, 0.0), 0.055, c_steel) # Hydraulic luffing piston rod
	# Top sheave pulley head & yellow safety bumper cap at (-1.15, 3.85, 0.0)
	_st_box(st, Vector3(-1.15, 3.85, 0.0), Vector3(0.34, 0.28, 0.26), c_arm_s)
	_st_cyl(st, Vector3(-1.15, 3.85, 0.0), 0.14, 0.14, 0.10, c_gold, 10, Vector3(PI * 0.5, 0.0, 0.0))

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_port_davit_arm_mesh = m
	return m


static func _get_or_build_port_davit_cable_mesh() -> ArrayMesh:
	if _cached_port_davit_cable_mesh != null:
		return _cached_port_davit_cable_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_wire := Color(0.42, 0.45, 0.49)
	var c_hook := Color(0.94, 0.72, 0.12)
	var c_iron := Color(0.20, 0.22, 0.26)

	# Unit-length 1.0m vertical steel hoist wire (Y = 0.0 -> -1.0) + hook block at bottom for clean scale.y lowering!
	_st_cyl(st, Vector3(0.0, -0.50, 0.0), 0.022, 0.022, 1.00, c_wire, 8)
	_st_box(st, Vector3(0.0, -0.96, 0.0), Vector3(0.14, 0.12, 0.10), c_hook)
	_st_cyl(st, Vector3(0.0, -1.04, 0.0), 0.045, 0.020, 0.09, c_iron, 6)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_port_davit_cable_mesh = m
	return m


# ==============================================================================
# 7. ARTICULATED CACHED MESHES: SHARPER 23MM TURRET, WATER CANNON, RADAR, WHEEL, EOT LEVER
# ==============================================================================

static func _get_or_build_turret_yaw_mesh() -> ArrayMesh:
	if _cached_turret_yaw_mesh != null:
		return _cached_turret_yaw_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_shield   := Color(0.78, 0.81, 0.84)
	var c_shield_d := Color(0.66, 0.70, 0.74)
	var c_base     := Color(0.30, 0.34, 0.39)
	var c_seat     := Color(0.18, 0.20, 0.24)
	# Sharper naval twin-23mm pedestal collar, faceted sloped armored shield & gunner station
	_st_cyl(st, Vector3(0.0, 0.24, 0.0), 0.58, 0.48, 0.48, c_base, 14)
	_st_cyl(st, Vector3(0.0, 0.50, 0.0), 0.52, 0.52, 0.06, c_shield_d, 12)
	# Faceted sloped front gun shield (center + angled side cheeks!)
	_st_box(st, Vector3(0.0, 0.72, -0.40), Vector3(0.92, 0.88, 0.10), c_shield, Vector3(-0.24, 0.0, 0.0))
	_st_box(st, Vector3(-0.56, 0.70, -0.22), Vector3(0.42, 0.84, 0.10), c_shield_d, Vector3(-0.18,  0.65, 0.0))
	_st_box(st, Vector3( 0.56, 0.70, -0.22), Vector3(0.42, 0.84, 0.10), c_shield_d, Vector3(-0.18, -0.65, 0.0))
	# Side trunnion cheeks & gunner seat + backrest
	for sx: float in [-0.52, 0.52]:
		_st_box(st, Vector3(sx, 0.62, 0.14), Vector3(0.10, 0.68, 0.64), c_shield)
	_st_box(st, Vector3(0.0, 0.46, 0.48), Vector3(0.46, 0.09, 0.36), c_seat)
	_st_box(st, Vector3(0.0, 0.70, 0.64), Vector3(0.42, 0.42, 0.08), c_seat)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_turret_yaw_mesh = m
	return m


static func _get_or_build_turret_pitch_mesh() -> ArrayMesh:
	if _cached_turret_pitch_mesh != null:
		return _cached_turret_pitch_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_breech := Color(0.24, 0.27, 0.31)
	var c_barrel := Color(0.15, 0.17, 0.20)
	var c_ammo   := Color(0.32, 0.39, 0.30)
	var c_sight  := Color(0.46, 0.50, 0.54)
	# Twin 23mm breech housing, optical reflex sight hood, twin ammo drums & tapered barrels w/ cooling sleeves + flash hiders
	_st_box(st, Vector3(0.0, 0.0, -0.05), Vector3(0.60, 0.34, 0.90), c_breech)
	_st_box(st, Vector3(0.0, 0.24, -0.10), Vector3(0.18, 0.18, 0.36), c_sight) # Optical fire sight
	for sx: float in [-0.44, 0.44]:
		_st_cyl(st, Vector3(sx, -0.02, 0.02), 0.22, 0.22, 0.26, c_ammo, 10, Vector3(0.0, 0.0, PI * 0.5)) # Ammo drums
	for bx: float in [-0.15, 0.15]:
		_st_cyl(st, Vector3(bx, 0.02, -0.62), 0.072, 0.062, 0.58, c_breech, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Cooling jacket
		_st_cyl(st, Vector3(bx, 0.02, -1.26), 0.048, 0.034, 1.18, c_barrel, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Tapered barrel
		_st_cyl(st, Vector3(bx, 0.02, -1.89), 0.042, 0.068, 0.20, c_breech, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Conical flash hider
	var m: ArrayMesh = st.commit()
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
	var c_chrome := Color(0.76, 0.79, 0.82)
	var c_brass  := Color(0.84, 0.68, 0.24)
	# Detailed red fire-fighting monitor: swivel manifold + U-bend gooseneck + twin actuators + brass/chrome jet nozzle!
	_st_cyl(st, Vector3(0.0, -0.14, 0.0), 0.16, 0.15, 0.34, c_red_dk, 10)
	_st_cyl(st, Vector3(0.0, -0.02, 0.0), 0.22, 0.22, 0.06, c_chrome, 10) # Swivel flange
	_st_sphere(st, Vector3(0.0, 0.09, 0.06), 0.19, c_red, 10, 8)
	_st_cyl(st, Vector3(0.0, 0.14, -0.58), 0.13, 0.095, 1.14, c_red, 10, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.14, -1.16), 0.11, 0.10, 0.12, c_brass, 10, Vector3(PI * 0.5, 0.0, 0.0)) # Brass diffuser ring
	_st_cyl(st, Vector3(0.0, 0.14, -1.30), 0.095, 0.064, 0.24, c_chrome, 10, Vector3(PI * 0.5, 0.0, 0.0)) # High-pressure tip
	for sx: float in [-0.19, 0.19]:
		_st_cyl(st, Vector3(sx, 0.04, -0.18), 0.042, 0.036, 0.46, c_chrome, 8, Vector3(0.65, 0.0, 0.0))
	var m: ArrayMesh = st.commit()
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
	var c_trim := Color(0.16, 0.20, 0.25)
	# Sleek slotted-waveguide X/S-band marine radar scanner + gearbox pedestal
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.26, 0.22, 0.30, c_hub, 10)
	_st_box(st, Vector3(0.0, 0.18, 0.0), Vector3(2.90, 0.22, 0.28), c_bar)
	_st_box(st, Vector3(0.0, 0.18, -0.15), Vector3(2.68, 0.14, 0.04), c_trim)
	for sx: float in [-1.48, 1.48]:
		_st_cyl(st, Vector3(sx, 0.18, 0.0), 0.11, 0.11, 0.26, c_bar, 8, Vector3(PI * 0.5, 0.0, 0.0))
	var m: ArrayMesh = st.commit()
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
	for bi: int in range(4):
		var ba: float = float(bi) * (PI * 0.5)
		var dir := Vector3(cos(ba), sin(ba), 0.0)
		var b_rot := Vector3(0.0, 0.0, ba)
		_st_box(st, dir * 0.66, Vector3(0.88, 0.38, 0.08), c_brz, b_rot + Vector3(0.42, 0.0, 0.0))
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
	var c_stk := Color(0.32, 0.35, 0.38)
	_st_cyl(st, Vector3(0.0, 0.92, 0.0), 0.14, 0.14, 0.72, c_stk, 8)
	_st_box(st, Vector3(0.0, -0.15, 0.22), Vector3(0.24, 1.85, 1.28), c_rud)
	_st_box(st, Vector3(0.0, -0.15, 0.90), Vector3(0.10, 1.82, 0.26), c_rud)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_rudder_mesh = m
	return m


static func _get_or_build_wheel_mesh() -> ArrayMesh:
	if _cached_wheel_mesh != null:
		return _cached_wheel_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rim  := Color(0.13, 0.15, 0.18)
	var c_brs  := Color(0.84, 0.68, 0.24)
	var c_st   := Color(0.68, 0.72, 0.76)
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.065, 0.058, 0.10, c_st, 10, Vector3(PI * 0.5, 0.0, 0.0))
	const SEG: int = 16
	var r: float = 0.26
	for i: int in range(SEG):
		var a0: float = (float(i) / float(SEG)) * TAU
		var a1: float = (float(i + 1) / float(SEG)) * TAU
		var rcol: Color = c_brs if i == 3 else c_rim # Top-dead-center brass rudder zero marker!
		_st_strut(st, Vector3(cos(a0) * r, sin(a0) * r, 0.0), Vector3(cos(a1) * r, sin(a1) * r, 0.0), 0.022, rcol)
	for sp: int in range(5):
		var sa: float = (float(sp) / 5.0) * TAU + PI * 0.5
		_st_strut(st, Vector3.ZERO, Vector3(cos(sa) * r, sin(sa) * r, 0.0), 0.015, c_st)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_wheel_mesh = m
	return m


## Shared cached mesh for animated Twin EOT Throttle Levers (pivots at base (0,0,0), extends +Y!)
static func _get_or_build_eot_lever_mesh() -> ArrayMesh:
	if _cached_eot_lever_mesh != null:
		return _cached_eot_lever_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_chrome := Color(0.76, 0.80, 0.84)
	var c_grip   := Color(0.12, 0.14, 0.17)
	var c_cap    := Color(0.92, 0.36, 0.10)
	# Base pivot drum + tapered steel lever stalk + horizontal ergonomic T-grip handle w/ orange tip band
	_st_cyl(st, Vector3(0.0, 0.01, 0.0), 0.028, 0.028, 0.035, c_grip, 8, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl(st, Vector3(0.0, 0.14, 0.0), 0.015, 0.012, 0.25, c_chrome, 8)
	_st_cyl(st, Vector3(0.0, 0.27, 0.0), 0.024, 0.024, 0.085, c_grip, 10, Vector3(0.0, 0.0, PI * 0.5))
	_st_cyl(st, Vector3(0.0, 0.27, 0.0), 0.026, 0.026, 0.022, c_cap, 10, Vector3(0.0, 0.0, PI * 0.5))
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_metal_mat())
	_cached_eot_lever_mesh = m
	return m


# ==============================================================================
# PROCEDURAL HIGH-RES LIVERY ATLAS (1024x1024 RGBA8, ZERO EXTERNAL BLOAT!)
# ==============================================================================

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

	# PATCH A (x: 0..448, y: 0..240): Bold Diagonal Dark-Navy + White Gap + Wide Orange-Red Racing Stripes
	for py: int in range(2, 238):
		var ty: float = float(py) / 240.0
		var slant: float = (1.0 - ty) * 86.0
		for px: int in range(2, 446):
			var fx: float = float(px) - slant
			if fx >= 28.0 and fx <= 90.0:
				img.set_pixel(px, py, c_navy)
			elif fx >= 114.0 and fx <= 340.0:
				img.set_pixel(px, py, c_orange)

	# PATCH B (x: 448..656, y: 0..240): Vietnam Coast Guard Shield Emblem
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

	# PATCH C (x: 656..1024, y: 0..240): Crisp Bold Dark-Navy "CSB 8002" Hull Markings!
	_img_draw_text_bold(img, "CSB 8002", 666.0, 52.0, 36.0, 136.0, 9.0, 12.5, c_navy)

	# PATCH D (x: 0..1024, y: 256..432): Bold Dark-Navy "VIETNAM COAST GUARD"
	_img_draw_text_bold(img, "VIETNAM COAST GUARD", 18.0, 280.0, 42.0, 120.0, 10.5, 13.5, c_navy)

	# PATCH E (x: 0..1024, y: 448..576): Bold Dark-Navy "CẢNH SÁT BIỂN VIỆT NAM"
	_img_draw_text_bold(img, "CẢNH SÁT BIỂN VIỆT NAM", 22.0, 476.0, 34.0, 76.0, 10.2, 10.2, c_navy)

	# PATCH F (x: 0..288, y: 592..784): Prominent Bright Red-Gold Vietnamese National Flag (Funnel Emblems!)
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

	# PATCH H (x: 768..960, y: 592..784): Medbay Crisp Red Cross Emblem
	_img_fill_rect(img, 780.0, 604.0, 948.0, 772.0, c_white)
	_img_fill_rect(img, 844.0, 628.0, 884.0, 748.0, c_red)
	_img_fill_rect(img, 804.0, 668.0, 924.0, 708.0, c_red)

	img.generate_mipmaps()
	_cached_livery_tex = ImageTexture.create_from_image(img)
	return _cached_livery_tex


# ==============================================================================
# PROCEDURAL 1024x1024 DAMEN IBS SCREENS, OVERHEAD CONSOLE & PAPER CHART ATLAS
# 6 Distinct IBS Screens + Overhead Repeater + Paper East Sea Chart + CIC + HeliOps (1 Shared Tex!)
# ==============================================================================

static func _get_or_build_screens_texture() -> ImageTexture:
	if _cached_screens_tex != null:
		return _cached_screens_tex

	const W: int = 1024
	const H: int = 1024
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.03, 0.06, 0.10, 1.0))

	var c_bg_navy  := Color(0.04, 0.09, 0.16, 1.0)
	var c_bg_rad   := Color(0.02, 0.09, 0.07, 1.0)
	var c_bg_slate := Color(0.05, 0.08, 0.13, 1.0)
	var c_frame    := Color(0.14, 0.24, 0.34, 1.0)
	var c_header   := Color(0.09, 0.17, 0.28, 1.0)
	var c_rad_g    := Color(0.18, 0.94, 0.46, 1.0)
	var c_rad_dk   := Color(0.07, 0.38, 0.22, 1.0)
	var c_sea_ec   := Color(0.07, 0.21, 0.38, 1.0)
	var c_shoal    := Color(0.12, 0.34, 0.54, 1.0)
	var c_grid     := Color(0.14, 0.34, 0.52, 1.0)
	var c_cyan     := Color(0.24, 0.88, 0.98, 1.0)
	var c_isl      := Color(0.34, 0.78, 0.38, 1.0)
	var c_amb      := Color(0.98, 0.76, 0.18, 1.0)
	var c_red      := Color(0.96, 0.26, 0.20, 1.0)
	var c_white    := Color(0.92, 0.96, 1.00, 1.0)
	var c_mag      := Color(0.94, 0.36, 0.86, 1.0)

	# --------------------------------------------------------------------------
	# TILE 1 (x: 0..256, y: 0..256): IBS SCREEN 1 — ECDIS HAI DO TRUONG SA
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 0, 0, 256, 256, c_sea_ec)
	_img_fill_rect(img, 0, 0, 256, 30, c_header)
	_img_draw_text_bold(img, "ECDIS TRUONG SA", 14.0, 8.0, 10.0, 14.0, 3.0, 2.2, c_cyan)
	for gx: int in range(32, 256, 36):
		_img_thick_line(img, float(gx), 32.0, float(gx), 252.0, 0.7, c_grid)
	for gy: int in range(62, 256, 36):
		_img_thick_line(img, 4.0, float(gy), 252.0, float(gy), 0.7, c_grid)
	# Depth shoal contours + Truong Sa archipelago islands
	_img_fill_circle(img, 126.0, 134.0, 36.0, c_shoal)
	_img_fill_circle(img, 126.0, 134.0, 18.0, c_isl)
	_img_ring(img, 126.0, 134.0, 44.0, 46.5, c_cyan)
	_img_fill_circle(img, 62.0, 74.0, 11.0, c_isl)      # Song Tu Tay
	_img_fill_circle(img, 198.0, 104.0, 10.0, c_isl)    # Sinh Ton
	_img_fill_circle(img, 54.0, 178.0, 11.0, c_isl)     # Nam Yet
	_img_fill_circle(img, 206.0, 206.0, 8.0, c_amb)     # DK1/15 Rig
	# Planned Coast Guard magenta patrol track + own-ship vector
	_img_thick_line(img, 126.0, 134.0, 206.0, 206.0, 2.0, c_mag)
	_img_thick_line(img, 126.0, 134.0, 198.0, 104.0, 1.8, c_mag)
	_img_thick_line(img, 62.0, 74.0, 126.0, 134.0, 1.8, c_mag)
	_img_fill_circle(img, 152.0, 154.0, 5.5, c_white)
	_img_thick_line(img, 152.0, 154.0, 176.0, 176.0, 1.8, c_white)
	_img_draw_text_bold(img, "DK1", 190.0, 222.0, 9.0, 12.0, 2.5, 2.0, c_amb)

	# --------------------------------------------------------------------------
	# TILE 2 (x: 256..512, y: 0..256): IBS SCREEN 2 — RADAR MAT BIEN PPI
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 256, 0, 512, 256, c_bg_rad)
	_img_fill_rect(img, 256, 0, 512, 30, Color(0.03, 0.16, 0.11, 1.0))
	_img_draw_text_bold(img, "RADAR X/S PPI", 272.0, 8.0, 10.0, 14.0, 3.0, 2.2, c_rad_g)
	var rcx: float = 384.0
	var rcy: float = 142.0
	for rr: float in [24.0, 50.0, 76.0, 98.0]:
		_img_ring(img, rcx, rcy, rr - 1.2, rr + 1.2, c_rad_dk)
	_img_thick_line(img, rcx - 102.0, rcy, rcx + 102.0, rcy, 1.0, c_rad_dk)
	_img_thick_line(img, rcx, rcy - 102.0, rcx, rcy + 102.0, 1.0, c_rad_dk)
	# Phosphor radar sweep sector + bright leading sweep beam
	for sw: int in range(6):
		var a_sw: float = -0.82 - float(sw) * 0.08
		var col_sw := Color(0.10, 0.65 - float(sw) * 0.08, 0.28, 1.0)
		_img_thick_line(img, rcx, rcy, rcx + cos(a_sw) * 96.0, rcy + sin(a_sw) * 96.0, 2.5, col_sw)
	_img_thick_line(img, rcx, rcy, rcx + cos(-0.76) * 98.0, rcy + sin(-0.76) * 98.0, 2.4, c_rad_g)
	# Surface radar echoes + target heading vectors
	_img_fill_circle(img, rcx + 42.0, rcy - 34.0, 4.5, c_rad_g)
	_img_thick_line(img, rcx + 42.0, rcy - 34.0, rcx + 56.0, rcy - 44.0, 1.4, c_rad_g)
	_img_fill_circle(img, rcx - 52.0, rcy - 26.0, 4.0, c_amb)
	_img_fill_circle(img, rcx + 28.0, rcy + 58.0, 4.2, c_rad_g)
	_img_fill_circle(img, rcx - 32.0, rcy + 46.0, 3.8, c_red)

	# --------------------------------------------------------------------------
	# TILE 3 (x: 512..768, y: 0..256): IBS SCREEN 3 — 2 MAY CHINH MTU & CHAN VIT
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 512, 0, 768, 256, c_bg_slate)
	_img_fill_rect(img, 512, 0, 768, 30, c_header)
	_img_draw_text_bold(img, "MTU 1/2 ENGINE", 528.0, 8.0, 10.0, 14.0, 3.0, 2.2, c_cyan)
	# Twin circular RPM dial gauges for Port MTU-1 & Stbd MTU-2
	for mi: int in range(2):
		var mcx: float = 576.0 if mi == 0 else 704.0
		var mcy: float = 96.0
		_img_ring(img, mcx, mcy, 38.0, 43.0, c_frame)
		_img_ring(img, mcx, mcy, 31.0, 36.0, c_rad_g)
		_img_thick_line(img, mcx, mcy, mcx + 24.0, mcy - 22.0, 2.2, c_amb)
		_img_fill_circle(img, mcx, mcy, 5.0, c_white)
		var lbl: String = "MTU1" if mi == 0 else "MTU2"
		_img_draw_text_bold(img, lbl, mcx - 24.0, 146.0, 9.0, 12.0, 2.5, 2.0, c_white)
	# Dual CPP Propeller Pitch & Temperature Status Bars
	_img_draw_text_bold(img, "PITCH", 528.0, 174.0, 8.0, 11.0, 2.2, 1.8, c_cyan)
	_img_fill_rect(img, 596, 172, 746, 186, c_frame)
	_img_fill_rect(img, 598, 174, 712, 184, c_cyan)
	_img_draw_text_bold(img, "TEMP", 528.0, 198.0, 8.0, 11.0, 2.2, 1.8, c_rad_g)
	_img_fill_rect(img, 596, 196, 746, 210, c_frame)
	_img_fill_rect(img, 598, 198, 696, 208, c_rad_g)
	_img_draw_text_bold(img, "FUEL", 528.0, 222.0, 8.0, 11.0, 2.2, 1.8, c_amb)
	_img_fill_rect(img, 596, 220, 746, 234, c_frame)
	_img_fill_rect(img, 598, 222, 728, 232, c_amb)

	# --------------------------------------------------------------------------
	# TILE 4 (x: 768..1024, y: 0..256): IBS SCREEN 4 — CAMERA MUI TAU & SAN DAP TRUC THANG
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 768, 0, 1024, 256, Color(0.05, 0.08, 0.12, 1.0))
	_img_fill_rect(img, 768, 0, 1024, 28, c_header)
	_img_draw_text_bold(img, "CCTV BOW/HELI", 782.0, 7.0, 10.0, 13.0, 2.8, 2.1, c_white)
	# Top Camera Feed: Bow & Twin 23mm Foredeck View
	_img_fill_rect(img, 778, 34, 1014, 84, Color(0.18, 0.34, 0.52, 1.0))   # Sea sky
	_img_fill_rect(img, 778, 84, 1014, 134, Color(0.07, 0.20, 0.34, 1.0))  # Ocean horizon
	_img_thick_line(img, 848.0, 134.0, 896.0, 92.0, 2.4, c_white)          # Bow flare silhouette left
	_img_thick_line(img, 944.0, 134.0, 896.0, 92.0, 2.4, c_white)          # Bow flare silhouette right
	_img_fill_rect(img, 868, 114, 882, 128, c_cyan)                        # Port 23mm marker
	_img_fill_rect(img, 910, 114, 924, 128, c_cyan)                        # Stbd 23mm marker
	_img_fill_circle(img, 998.0, 46.0, 5.0, c_red)                         # Live REC dot
	_img_draw_text_bold(img, "CAM1 BOW", 786.0, 40.0, 7.0, 10.0, 2.0, 1.7, c_white)
	# Bottom Camera Feed: Aft Helideck Pad "H" Surveillance
	_img_fill_rect(img, 778, 144, 1014, 246, Color(0.12, 0.16, 0.15, 1.0)) # Helideck surface
	_img_ring(img, 896.0, 196.0, 34.0, 38.0, c_white)
	_img_fill_rect(img, 882, 178, 888, 214, c_amb)
	_img_fill_rect(img, 904, 178, 910, 214, c_amb)
	_img_fill_rect(img, 886, 193, 906, 199, c_amb)
	_img_draw_text_bold(img, "CAM2 HELI", 786.0, 150.0, 7.0, 10.0, 2.0, 1.7, c_rad_g)

	# --------------------------------------------------------------------------
	# TILE 5 (x: 0..256, y: 256..512): IBS SCREEN 5 — HE THONG BAO CHAY & VOI RONG
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 0, 256, 256, 512, c_bg_navy)
	_img_fill_rect(img, 0, 256, 256, 286, Color(0.32, 0.10, 0.10, 1.0))
	_img_draw_text_bold(img, "FIRE/MONITOR", 18.0, 264.0, 10.0, 14.0, 3.0, 2.2, c_amb)
	# Side silhouette outline of CSB 8002 hull + 6 fire-sensor green OK zone indicators
	_img_thick_line(img, 24.0, 362.0, 232.0, 362.0, 2.2, c_cyan)
	_img_thick_line(img, 24.0, 362.0, 46.0, 396.0, 2.2, c_cyan)
	_img_thick_line(img, 46.0, 396.0, 224.0, 396.0, 2.2, c_cyan)
	_img_thick_line(img, 224.0, 396.0, 232.0, 362.0, 2.2, c_cyan)
	_img_thick_line(img, 86.0, 362.0, 102.0, 326.0, 2.2, c_cyan)
	_img_thick_line(img, 102.0, 326.0, 168.0, 326.0, 2.2, c_cyan)
	_img_thick_line(img, 168.0, 326.0, 178.0, 362.0, 2.2, c_cyan)
	for fzx: float in [66.0, 96.0, 126.0, 156.0, 186.0, 212.0]:
		_img_fill_circle(img, fzx, 378.0, 5.5, c_rad_g)
	# Dual Water-Cannon Pressure Gauges (BAR)
	_img_draw_text_bold(img, "MON-L", 16.0, 422.0, 8.0, 11.0, 2.2, 1.8, c_cyan)
	_img_fill_rect(img, 86, 420, 238, 434, c_frame)
	_img_fill_rect(img, 88, 422, 222, 432, c_cyan)
	_img_draw_text_bold(img, "MON-R", 16.0, 448.0, 8.0, 11.0, 2.2, 1.8, c_cyan)
	_img_fill_rect(img, 86, 446, 238, 460, c_frame)
	_img_fill_rect(img, 88, 448, 222, 458, c_cyan)
	_img_draw_text_bold(img, "PUMP OK", 16.0, 476.0, 9.0, 12.0, 2.6, 2.0, c_rad_g)

	# --------------------------------------------------------------------------
	# TILE 6 (x: 256..512, y: 256..512): IBS SCREEN 6 — KHI TUONG & GIO
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 256, 256, 512, 512, Color(0.03, 0.10, 0.14, 1.0))
	_img_fill_rect(img, 256, 256, 512, 286, c_header)
	_img_draw_text_bold(img, "METEO / WIND", 274.0, 264.0, 10.0, 14.0, 3.0, 2.2, c_cyan)
	# Wind Rose Compass & True Wind Vector Arrow
	var wcx: float = 342.0
	var wcy: float = 376.0
	_img_ring(img, wcx, wcy, 54.0, 58.0, c_cyan)
	_img_ring(img, wcx, wcy, 28.0, 30.0, c_grid)
	_img_thick_line(img, wcx, wcy - 62.0, wcx, wcy + 62.0, 1.0, c_grid)
	_img_thick_line(img, wcx - 62.0, wcy, wcx + 62.0, wcy, 1.0, c_grid)
	_img_thick_line(img, wcx - 32.0, wcy - 28.0, wcx + 38.0, wcy + 32.0, 3.0, c_amb) # Wind arrow
	_img_fill_circle(img, wcx + 38.0, wcy + 32.0, 5.5, c_amb)
	_img_draw_text_bold(img, "N", wcx - 5.0, wcy - 76.0, 8.0, 11.0, 2.0, 1.8, c_white)
	# Right Meteo Data Readouts (Barometer + Sea State Wave Graph)
	_img_draw_text_bold(img, "14 KT", 422.0, 314.0, 10.0, 16.0, 2.5, 2.2, c_amb)
	_img_draw_text_bold(img, "1012", 422.0, 352.0, 10.0, 15.0, 2.5, 2.1, c_rad_g)
	_img_draw_text_bold(img, "SEA 3", 422.0, 388.0, 9.0, 14.0, 2.4, 2.0, c_cyan)
	# Wave height sine curve along bottom
	for wi: int in range(18):
		var wx0: float = 276.0 + float(wi) * 12.0
		var wx1: float = wx0 + 12.0
		var wy0: float = 474.0 + sin(float(wi) * 0.72) * 12.0
		var wy1: float = 474.0 + sin(float(wi + 1) * 0.72) * 12.0
		_img_thick_line(img, wx0, wy0, wx1, wy1, 2.0, c_cyan)

	# --------------------------------------------------------------------------
	# TILE 7 (x: 512..1024, y: 256..384): OVERHEAD BRIDGE CONSOLE (SPD | HDG | RUD | WND)
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 512, 256, 1024, 384, Color(0.03, 0.05, 0.08, 1.0))
	for bi: int in range(4):
		var bx0: float = 516.0 + float(bi) * 126.0
		_img_fill_rect(img, bx0, 264, bx0 + 118.0, 376, Color(0.05, 0.09, 0.14, 1.0))
	# Panel 1: SPD (Speed in Knots)
	_img_draw_text_bold(img, "SPD KT", 528.0, 274.0, 10.0, 14.0, 3.0, 2.2, c_cyan)
	_img_draw_text_bold(img, "18.5", 528.0, 306.0, 18.0, 34.0, 4.0, 3.6, c_rad_g)
	_img_fill_rect(img, 526, 352, 624, 364, c_frame)
	_img_fill_rect(img, 528, 354, 598, 362, c_cyan)
	# Panel 2: HDG (Gyro Compass Heading)
	_img_draw_text_bold(img, "HDG", 666.0, 274.0, 10.0, 14.0, 3.0, 2.2, c_amb)
	_img_draw_text_bold(img, "180", 656.0, 306.0, 20.0, 34.0, 5.0, 3.8, c_amb)
	for tk: int in range(7):
		var tx: float = 652.0 + float(tk) * 16.0
		_img_thick_line(img, tx, 352.0, tx, 366.0, 1.4, c_white)
	# Panel 3: RUD (Rudder Angle Arc Port Red / Stbd Green)
	_img_draw_text_bold(img, "RUDDER", 782.0, 274.0, 10.0, 14.0, 3.0, 2.2, c_white)
	_img_fill_rect(img, 780, 320, 826, 336, c_red)
	_img_fill_rect(img, 830, 320, 876, 336, c_rad_g)
	_img_thick_line(img, 828.0, 306.0, 828.0, 352.0, 2.8, c_amb)
	_img_draw_text_bold(img, "00", 812.0, 354.0, 10.0, 14.0, 3.0, 2.2, c_white)
	# Panel 4: WND (Wind Speed & Rose)
	_img_draw_text_bold(img, "WIND", 916.0, 274.0, 10.0, 14.0, 3.0, 2.2, c_cyan)
	_img_ring(img, 932.0, 332.0, 22.0, 25.0, c_cyan)
	_img_thick_line(img, 932.0, 332.0, 948.0, 318.0, 2.4, c_amb)
	_img_draw_text_bold(img, "14", 970.0, 318.0, 14.0, 26.0, 3.5, 3.0, c_amb)

	# --------------------------------------------------------------------------
	# TILE 8 (x: 0..512, y: 512..1024): PAPER NAUTICAL CHART OF EAST SEA / TRUONG SA
	#   Includes baked warm amber pool of light from compact hooded chart lamp at top-left!
	# --------------------------------------------------------------------------
	var c_paper_ink := Color(0.12, 0.22, 0.36, 1.0)
	var c_paper_sea := Color(0.56, 0.68, 0.72, 1.0)
	var c_paper_isl := Color(0.68, 0.60, 0.42, 1.0)
	var c_paper_red := Color(0.76, 0.20, 0.16, 1.0)
	var c_paper_grd := Color(0.46, 0.52, 0.56, 1.0)
	for py: int in range(512, 1024):
		for px: int in range(0, 512):
			# Subtle baked warm spotlight radiating from hooded chart lamp at (110, 620) — 0 dynamic lights!
			var d_lamp: float = Vector2(float(px) - 110.0, float(py) - 620.0).length()
			var lamp_glow: float = clampf(1.0 - d_lamp / 420.0, 0.0, 1.0)
			var br: float = 0.66 + lamp_glow * 0.24
			var bg: float = 0.63 + lamp_glow * 0.20
			var bb: float = 0.54 + lamp_glow * 0.11
			img.set_pixel(px, py, Color(br, bg, bb, 1.0))
	# Chart neatline double border + lat/lon graticule grid
	_img_thick_line(img, 18.0, 530.0, 494.0, 530.0, 2.0, c_paper_ink)
	_img_thick_line(img, 18.0, 1006.0, 494.0, 1006.0, 2.0, c_paper_ink)
	_img_thick_line(img, 18.0, 530.0, 18.0, 1006.0, 2.0, c_paper_ink)
	_img_thick_line(img, 494.0, 530.0, 494.0, 1006.0, 2.0, c_paper_ink)
	for gx: int in range(86, 490, 68):
		_img_thick_line(img, float(gx), 534.0, float(gx), 1002.0, 0.8, c_paper_grd)
	for gy: int in range(598, 1002, 68):
		_img_thick_line(img, 22.0, float(gy), 490.0, float(gy), 0.8, c_paper_grd)
	# Shallow blue bathymetry shoals + Truong Sa archipelago islands
	_img_fill_circle(img, 256.0, 768.0, 74.0, c_paper_sea)
	_img_fill_circle(img, 256.0, 768.0, 28.0, c_paper_isl)
	_img_fill_circle(img, 148.0, 650.0, 38.0, c_paper_sea)
	_img_fill_circle(img, 148.0, 650.0, 16.0, c_paper_isl)
	_img_fill_circle(img, 368.0, 712.0, 34.0, c_paper_sea)
	_img_fill_circle(img, 368.0, 712.0, 14.0, c_paper_isl)
	_img_fill_circle(img, 126.0, 868.0, 36.0, c_paper_sea)
	_img_fill_circle(img, 126.0, 868.0, 15.0, c_paper_isl)
	# Admiralty Compass Rose in lower-right quadrant
	var crx: float = 408.0; var cry: float = 910.0
	_img_ring(img, crx, cry, 44.0, 47.0, c_paper_red)
	_img_ring(img, crx, cry, 22.0, 24.0, c_paper_ink)
	for ri: int in range(16):
		var ra: float = (float(ri) / 16.0) * TAU
		_img_thick_line(img, crx + cos(ra) * 24.0, cry + sin(ra) * 24.0, crx + cos(ra) * 46.0, cry + sin(ra) * 46.0, 1.0, c_paper_red)
	_img_thick_line(img, crx, cry - 54.0, crx, cry + 54.0, 1.5, c_paper_ink)
	_img_thick_line(img, crx - 54.0, cry, crx + 54.0, cry, 1.5, c_paper_ink)
	# Plotted tactical patrol course lines + waypoints + Vietnamese East Sea title block
	_img_thick_line(img, 148.0, 650.0, 256.0, 768.0, 2.2, c_paper_red)
	_img_thick_line(img, 256.0, 768.0, 368.0, 712.0, 2.2, c_paper_red)
	_img_thick_line(img, 256.0, 768.0, 392.0, 824.0, 2.2, c_paper_red)
	_img_ring(img, 256.0, 768.0, 36.0, 38.5, c_paper_ink)
	_img_fill_circle(img, 392.0, 824.0, 8.0, c_paper_red)
	_img_draw_text_bold(img, "BIEN DONG - TRUONG SA", 44.0, 548.0, 14.0, 22.0, 4.0, 3.0, c_paper_ink)
	_img_draw_text_bold(img, "DK1/15", 342.0, 836.0, 11.0, 15.0, 3.0, 2.2, c_paper_red)

	# --------------------------------------------------------------------------
	# TILE 9 (x: 512..768, y: 512..768): CIC TACTICAL EAST SEA SANDTABLE
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 512, 512, 768, 768, c_sea_ec)
	for gx: int in range(536, 768, 32):
		_img_thick_line(img, float(gx), 516.0, float(gx), 764.0, 0.9, c_grid)
	for gy: int in range(540, 768, 32):
		_img_thick_line(img, 516.0, float(gy), 764.0, float(gy), 0.9, c_grid)
	_img_fill_circle(img, 636.0, 640.0, 24.0, c_isl)
	_img_ring(img, 636.0, 640.0, 52.0, 55.0, c_cyan)
	_img_fill_circle(img, 712.0, 696.0, 8.0, c_amb)
	_img_fill_circle(img, 566.0, 588.0, 7.0, c_red)
	_img_thick_line(img, 636.0, 640.0, 712.0, 696.0, 2.4, c_amb)
	_img_thick_line(img, 636.0, 640.0, 566.0, 588.0, 2.4, c_red)
	_img_draw_text_bold(img, "CIC TRUONG SA", 534.0, 524.0, 10.0, 14.0, 3.0, 2.2, c_cyan)

	# --------------------------------------------------------------------------
	# TILE 10 (x: 768..1024, y: 512..768): CIC HELIOPS SAR FLIGHT-DECK MONITOR
	# --------------------------------------------------------------------------
	_img_fill_rect(img, 768, 512, 1024, 768, Color(0.04, 0.10, 0.15, 1.0))
	_img_fill_rect(img, 768, 512, 1024, 542, c_header)
	_img_draw_text_bold(img, "SAR HELI OPS", 784.0, 520.0, 10.0, 14.0, 3.0, 2.2, c_amb)
	_img_ring(img, 846.0, 652.0, 48.0, 52.0, c_cyan)
	_img_fill_rect(img, 824, 620, 834, 684, c_amb)
	_img_fill_rect(img, 858, 620, 868, 684, c_amb)
	_img_fill_rect(img, 832, 647, 860, 657, c_amb)
	_img_fill_rect(img, 916, 584, 1008, 604, c_rad_g)
	_img_fill_rect(img, 916, 622, 994, 642, c_cyan)
	_img_fill_rect(img, 916, 660, 1002, 680, c_amb)
	_img_draw_text_bold(img, "PAD CLEAR", 804.0, 728.0, 10.0, 14.0, 3.0, 2.2, c_rad_g)

	img.generate_mipmaps()
	_cached_screens_tex = ImageTexture.create_from_image(img)
	return _cached_screens_tex


# ==============================================================================
# 2D CPU VECTOR / BOLD TYPOGRAPHY RASTERIZER FOR CRISP PROCEDURAL DECALS & SCREENS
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
# SURFACETOOL GEOMETRY PRIMITIVES (STRICT CW GODOT FRONT-FACE WINDING!)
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


## Oriented UV quad lying on local XY plane facing local +Z of `xf`!
static func _st_uv_quad_xf(
	st: SurfaceTool,
	xf: Transform3D,
	w: float,
	h: float,
	uv_rect: Rect2
) -> void:
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var p0: Vector3 = xf * Vector3(-hw, -hh, 0.0)
	var p1: Vector3 = xf * Vector3(-hw,  hh, 0.0)
	var p2: Vector3 = xf * Vector3( hw,  hh, 0.0)
	var p3: Vector3 = xf * Vector3( hw, -hh, 0.0)
	_st_uv_quad(
		st,
		p0, p1, p2, p3,
		Vector2(uv_rect.position.x, uv_rect.end.y),
		Vector2(uv_rect.position.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.end.y)
	)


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
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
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


# ==============================================================================
# HARDWARE OCCLUDER (STRICT CW OUTWARD ArrayOccluder3D FOR HULL & BULKHEADS)
# ==============================================================================

static func _get_or_build_occluder() -> ArrayOccluder3D:
	if _cached_occluder != null:
		return _cached_occluder

	var verts := PackedVector3Array()
	var indices := PackedInt32Array()

	# 1. Solid exterior hull cores (strictly inside hull lines, outside lower rooms z in [-9.05..+16.85])
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 1.35, -21.25), Vector3(6.20, 7.50, 9.50))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 0.85, -12.85), Vector3(10.20, 7.30, 7.30))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, -0.68, 3.90), Vector3(11.20, 4.65, 26.20))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-5.40, 0.92, 3.90), Vector3(0.85, 7.05, 25.80))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 5.40, 0.92, 3.90), Vector3(0.85, 7.05, 25.80))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 1.18, 25.75), Vector3(9.80, 6.55, 17.50))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 1.78, 36.95), Vector3(6.20, 5.35, 4.90))

	# 2. Solid superstructure blocks (Tier-1 gun deck, Tier-2 fwd, Deck 2 support, Bridge roof, Twin funnels)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 5.68, -14.40), Vector3(8.30, 1.47, 9.80))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 6.46, -7.30), Vector3(8.70, 3.43, 4.30))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 9.84, -7.00), Vector3(8.60, 2.86, 2.55))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-1.40, 9.84, -3.85), Vector3(5.85, 2.86, 3.55))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-2.75, 9.80, 0.10), Vector3(2.65, 2.75, 3.45))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 14.24, -5.72), Vector3(9.20, 0.24, 7.60))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-4.23, 10.25, 14.15), Vector3(0.40, 3.30, 3.50))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.23, 10.25, 14.15), Vector3(0.40, 3.30, 3.50))

	# 3. Thin double-sided opaque bulkhead slabs enclosing Rooms 1-3 (CIC, Rest, Mess; leaves all doorways & Bridge glass open!)
	for side_sign: float in [-1.0, 1.0]:
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(side_sign * 4.32, 6.55, -1.48), Vector3(0.14, 3.00, 6.95))
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(side_sign * 4.32, 6.55,  9.93), Vector3(0.14, 3.00, 12.25))
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(side_sign * 2.66, 6.60, 16.12), Vector3(3.15, 2.95, 0.14))
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(side_sign * 2.68, 6.68,  6.00), Vector3(3.00, 2.90, 0.12))
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(side_sign * 1.05, 6.68,  7.75), Vector3(0.10, 2.90, 3.35))
		WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(side_sign * 1.05, 6.68, 13.65), Vector3(0.10, 2.90, 4.75))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 8.24, 8.90), Vector3(8.50, 0.14, 14.35))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 4.82, 8.82), Vector3(8.40, 0.36, 14.35))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 4.58, -5.68), Vector3(9.40, 0.12, 6.45))

	# 4. Lower Deck watertight bulkheads enclosing Room 4 (Logistics) & Room 5 (Engine)
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 3.22, -9.05), Vector3(9.50, 2.60, 0.14))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(0.0, 3.22, 16.85), Vector3(9.50, 2.60, 0.14))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-4.82, 3.22, 3.90), Vector3(0.14, 2.60, 25.60))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 4.82, 3.22, 3.90), Vector3(0.14, 2.60, 25.60))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3(-2.90, 3.22, 3.60), Vector3(3.70, 2.60, 0.14))
	WorldBuilderUtils.append_occluder_box(verts, indices, Vector3( 2.90, 3.22, 3.60), Vector3(3.70, 2.60, 0.14))

	var occ := ArrayOccluder3D.new()
	occ.set_arrays(verts, indices)
	_cached_occluder = occ
	return occ
