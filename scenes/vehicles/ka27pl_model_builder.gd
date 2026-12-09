extends RefCounted
class_name Ka27PLModelBuilder

## V7.2.0 Wave 4 - Procedural Kamov Ka-27PL ("Helix-A") Shipborne ASW Helicopter Builder (Metal iOS 30 FPS)
## Specifications:
## - Nose = -Z (-5.10m), Twin Tail Fin Aft = +Z (+6.20m) -> ~11.30m compact chunky Kamov fuselage.
## - Coaxial contra-rotating 3-blade rotor span = 15.90m (radius 7.95m):
##   * RotorUpperPivot at (0.0, 3.95, -0.35)
##   * RotorLowerPivot at (0.0, 3.15, -0.35)
## - All 4 fixed Kamov landing gear wheels (2 castor nose + 2 splayed main struts) rest cleanly at Y = 0.00.
## - Characteristic Twin Vertical Tail Fins mounted on broad horizontal stabilizer (NO tail rotor!).
## - ASW Mission Gear: bulbous chin search radar radome (Osminog), ventral torpedo bay (torpedo_bay_origin),
##   ventral dipping-sonar well (dipping_sonar_origin), and aft ventral sonobuoy dispenser hatch.
## - Authentic Vietnam People's Navy two-tone naval grey-blue matte PBR livery (roughness = 0.76, specular = 0.20)
##   with crisp red-gold naval star insignia, "7543" tactical bort number & "HQVN" markings (512x256 atlas = 0.66 MB).
##
## Metal iOS 30 FPS Guardrails:
## - Strictly <= 8 Draw Calls peak airborne (5 DC when stowed/parked in HQ-179 hangar):
##   1) Ka27_AirframeMesh (1 DC, includes fixed 1:1 rotor mast, hubs, swashplate & center spinner),
##   2) Ka27_GlassMesh (1 DC), 3) Ka27_MarkingsMesh (1 DC),
##   4) Ka27_RotorUpperMesh (1 DC MultiMeshInstance3D, 3 articulated blades),
##   5) Ka27_RotorLowerMesh (1 DC MultiMeshInstance3D, 3 articulated blades),
##   6) Ka27_RotorBlurDisc (1 DC, hidden when idle), 7) Ka27_NavLampsMesh (1 DC, hidden when stowed),
##   8) Ka27_StrobeMesh (1 DC, hidden when stowed).
## - ignore_occlusion_culling = true & extra_cull_margin = 4.0 on all 8 visual nodes (0 occluder pop!).
## - 0 dynamic OmniLight3D / SpotLight3D; cast_shadow = SHADOW_CASTING_SETTING_OFF on all meshes.
## - Clean static RefCounted caching (0 leaks), zero Unicode emojis or non-ASCII arrows.

const FUSELAGE_LENGTH: float = 11.30
const ROTOR_RADIUS: float = 7.95
const ROTOR_UPPER_LOCAL := Vector3(0.0, 3.95, -0.35)
const ROTOR_LOWER_LOCAL := Vector3(0.0, 3.15, -0.35)
const DIPPING_SONAR_ORIGIN := Vector3(0.0, 0.62, 1.35)
const TORPEDO_BAY_ORIGIN := Vector3(0.0, 0.60, -0.35)

const RING_SEGS: int = 16
const BLADE_FOLD_ANG_0: float = -PI * 0.5 - 0.15
const BLADE_FOLD_ANG_1: float = -PI * 0.5
const BLADE_FOLD_ANG_2: float = -PI * 0.5 + 0.15
const BLADE_SPREAD_ANG_0: float = -PI * 0.5 - TAU / 3.0
const BLADE_SPREAD_ANG_1: float = -PI * 0.5
const BLADE_SPREAD_ANG_2: float = -PI * 0.5 + TAU / 3.0
const BLADE_FOLD_LEN_SCALE: float = 0.79

static var _cached_airframe_mesh: ArrayMesh = null
static var _cached_glass_mesh: ArrayMesh = null
static var _cached_markings_mesh: ArrayMesh = null
static var _cached_blade_upper_mesh: ArrayMesh = null
static var _cached_blade_lower_mesh: ArrayMesh = null
static var _cached_blur_disc_mesh: ArrayMesh = null
static var _cached_nav_lamps_mesh: ArrayMesh = null
static var _cached_strobe_mesh: ArrayMesh = null

static var _cached_airframe_mat: StandardMaterial3D = null
static var _cached_glass_mat: StandardMaterial3D = null
static var _cached_markings_mat: StandardMaterial3D = null
static var _cached_rotor_mat: StandardMaterial3D = null
static var _cached_emissive_mat: StandardMaterial3D = null
static var _cached_markings_tex: ImageTexture = null


# ==============================================================================
# SHARED MATTE PBR MATERIALS (Metal iOS 30 FPS)
# ==============================================================================

static func _get_airframe_mat() -> StandardMaterial3D:
	if _cached_airframe_mat != null:
		return _cached_airframe_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.76
	m.metallic = 0.14
	m.metallic_specular = 0.20
	_cached_airframe_mat = m
	return m


static func _get_glass_mat() -> StandardMaterial3D:
	if _cached_glass_mat != null:
		return _cached_glass_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.12
	m.metallic = 0.14
	m.metallic_specular = 0.46
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 1
	_cached_glass_mat = m
	return m


static func _get_markings_mat() -> StandardMaterial3D:
	if _cached_markings_mat != null:
		return _cached_markings_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = _get_or_build_markings_texture()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.42
	m.roughness = 0.76
	m.metallic = 0.06
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_markings_mat = m
	return m


static func _get_rotor_mat() -> StandardMaterial3D:
	if _cached_rotor_mat != null:
		return _cached_rotor_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.74
	m.metallic = 0.18
	m.metallic_specular = 0.22
	_cached_rotor_mat = m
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


static func clear_caches() -> void:
	_cached_airframe_mesh = null
	_cached_glass_mesh = null
	_cached_markings_mesh = null
	_cached_blade_upper_mesh = null
	_cached_blade_lower_mesh = null
	_cached_blur_disc_mesh = null
	_cached_nav_lamps_mesh = null
	_cached_strobe_mesh = null
	_cached_airframe_mat = null
	_cached_glass_mat = null
	_cached_markings_mat = null
	_cached_rotor_mat = null
	_cached_emissive_mat = null
	_cached_markings_tex = null


# ==============================================================================
# PUBLIC API: BUILD COMPLETE KAMOV KA-27PL ASW HELICOPTER (<= 8 DC PEAK)
# ==============================================================================

static func build_ka27pl(parent: Node3D) -> Dictionary:
	var visual_root := Node3D.new()
	visual_root.name = "Ka27PL_VisualRoot"
	visual_root.set_meta("no_batch", true)
	if parent != null:
		parent.add_child(visual_root)

	# 1. Chunky Kamov Airframe, Fixed 1:1 Coaxial Hubs/Spinner, 4-Wheel Gear, Osminog Radar, 2 Pilots & Twin Fins (1 DC)
	var airframe_mi := MeshInstance3D.new()
	airframe_mi.name = "Ka27_AirframeMesh"
	airframe_mi.set_meta("no_batch", true)
	airframe_mi.mesh = _get_or_build_airframe_mesh()
	airframe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	airframe_mi.ignore_occlusion_culling = true
	airframe_mi.extra_cull_margin = 4.0
	airframe_mi.visibility_range_end = 2600.0
	airframe_mi.visibility_range_end_margin = 160.0
	airframe_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	visual_root.add_child(airframe_mi)

	# 2. Wraparound Panoramic Cockpit Glazing & ASW Cabin Windows (1 DC)
	var glass_mi := MeshInstance3D.new()
	glass_mi.name = "Ka27_GlassMesh"
	glass_mi.set_meta("no_batch", true)
	glass_mi.mesh = _get_or_build_glass_mesh()
	glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass_mi.ignore_occlusion_culling = true
	glass_mi.extra_cull_margin = 4.0
	glass_mi.visibility_range_end = 620.0
	visual_root.add_child(glass_mi)

	# 3. Vietnam People's Navy Red-Gold Star Insignia, "7543" & "HQVN" Side/Tail Markings (1 DC, culled > 260m)
	var markings_mi := MeshInstance3D.new()
	markings_mi.name = "Ka27_MarkingsMesh"
	markings_mi.mesh = _get_or_build_markings_mesh()
	markings_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	markings_mi.ignore_occlusion_culling = true
	markings_mi.extra_cull_margin = 4.0
	markings_mi.visibility_range_end = 260.0
	visual_root.add_child(markings_mi)

	# 4. Upper Coaxial 3-Blade Articulated Rotor Assembly (Y = 3.95m, 1 DC MultiMeshInstance3D; fixed 1:1 hub in Airframe!)
	var rotor_upper_pivot := Node3D.new()
	rotor_upper_pivot.name = "RotorUpperPivot"
	rotor_upper_pivot.position = ROTOR_UPPER_LOCAL
	rotor_upper_pivot.set_meta("no_batch", true)
	visual_root.add_child(rotor_upper_pivot)
	var ru_mm := MultiMesh.new()
	ru_mm.transform_format = MultiMesh.TRANSFORM_3D
	ru_mm.use_colors = false
	ru_mm.mesh = _get_or_build_single_blade_mesh(true)
	ru_mm.instance_count = 3
	var ru_mmi := MultiMeshInstance3D.new()
	ru_mmi.name = "Ka27_RotorUpperMesh"
	ru_mmi.multimesh = ru_mm
	ru_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ru_mmi.ignore_occlusion_culling = true
	ru_mmi.extra_cull_margin = 4.0
	ru_mmi.custom_aabb = AABB(Vector3(-8.5, -1.0, -8.5), Vector3(17.0, 2.5, 17.0))
	ru_mmi.visibility_range_end = 2400.0
	rotor_upper_pivot.add_child(ru_mmi)

	# 5. Lower Coaxial 3-Blade Articulated Rotor Assembly (Y = 3.15m, 1 DC MultiMeshInstance3D; starts folded aft!)
	var rotor_lower_pivot := Node3D.new()
	rotor_lower_pivot.name = "RotorLowerPivot"
	rotor_lower_pivot.position = ROTOR_LOWER_LOCAL
	rotor_lower_pivot.rotation.y = 0.0
	rotor_lower_pivot.set_meta("no_batch", true)
	visual_root.add_child(rotor_lower_pivot)
	var rl_mm := MultiMesh.new()
	rl_mm.transform_format = MultiMesh.TRANSFORM_3D
	rl_mm.use_colors = false
	rl_mm.mesh = _get_or_build_single_blade_mesh(false)
	rl_mm.instance_count = 3
	var rl_mmi := MultiMeshInstance3D.new()
	rl_mmi.name = "Ka27_RotorLowerMesh"
	rl_mmi.multimesh = rl_mm
	rl_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rl_mmi.ignore_occlusion_culling = true
	rl_mmi.extra_cull_margin = 4.0
	rl_mmi.custom_aabb = AABB(Vector3(-8.5, -1.0, -8.5), Vector3(17.0, 2.5, 17.0))
	rl_mmi.visibility_range_end = 2400.0
	rotor_lower_pivot.add_child(rl_mmi)

	apply_coaxial_blade_fold(ru_mm, rl_mm, 0.0)

	# 6. Dual-Plane Coaxial Rotor Blur Disc (1 DC, hidden when stowed/idle; per-instance material!)
	var rotor_blur_mat := StandardMaterial3D.new()
	rotor_blur_mat.albedo_color = Color(0.16, 0.20, 0.24, 0.0)
	rotor_blur_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rotor_blur_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rotor_blur_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	rotor_blur_mat.roughness = 0.45
	rotor_blur_mat.render_priority = 2

	var rotor_blur_disc := MeshInstance3D.new()
	rotor_blur_disc.name = "RotorBlurDisc"
	rotor_blur_disc.mesh = _get_or_build_blur_disc_mesh()
	rotor_blur_disc.material_override = rotor_blur_mat
	rotor_blur_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor_blur_disc.ignore_occlusion_culling = true
	rotor_blur_disc.extra_cull_margin = 4.0
	rotor_blur_disc.visibility_range_end = 2200.0
	rotor_blur_disc.visible = false
	visual_root.add_child(rotor_blur_disc)

	# 7 & 8. Unshaded/Emissive Aviation Nav Lamps (1 DC) + Pulsing Strobe Bulbs (1 DC), hidden when stowed!
	var nav_lamps_root := Node3D.new()
	nav_lamps_root.name = "Ka27_NavLampsRoot"
	nav_lamps_root.visible = false
	visual_root.add_child(nav_lamps_root)

	var nav_mi := MeshInstance3D.new()
	nav_mi.name = "Ka27_NavLampsMesh"
	nav_mi.mesh = _get_or_build_nav_lamps_mesh()
	nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nav_mi.ignore_occlusion_culling = true
	nav_mi.extra_cull_margin = 4.0
	nav_mi.visibility_range_end = 240.0
	nav_lamps_root.add_child(nav_mi)

	var strobe_mat := StandardMaterial3D.new()
	strobe_mat.albedo_color = Color(1.0, 0.98, 0.92)
	strobe_mat.emission_enabled = true
	strobe_mat.emission = Color(1.0, 0.98, 0.90)
	strobe_mat.emission_energy_multiplier = 0.25

	var strobe_mi := MeshInstance3D.new()
	strobe_mi.name = "Ka27_StrobeMesh"
	strobe_mi.mesh = _get_or_build_strobe_mesh()
	strobe_mi.material_override = strobe_mat
	strobe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strobe_mi.ignore_occlusion_culling = true
	strobe_mi.extra_cull_margin = 4.0
	strobe_mi.visibility_range_end = 360.0
	nav_lamps_root.add_child(strobe_mi)

	return {
		"visual_root": visual_root,
		"rotor_upper_pivot": rotor_upper_pivot,
		"rotor_lower_pivot": rotor_lower_pivot,
		"rotor_upper_mmi": ru_mmi,
		"rotor_lower_mmi": rl_mmi,
		"rotor_upper_mm": ru_mm,
		"rotor_lower_mm": rl_mm,
		"rotor_blur_disc": rotor_blur_disc,
		"rotor_blur_mat": rotor_blur_mat,
		"nav_lamps_root": nav_lamps_root,
		"strobe_mat": strobe_mat,
		"dipping_sonar_origin": DIPPING_SONAR_ORIGIN,
		"torpedo_bay_origin": TORPEDO_BAY_ORIGIN,
	}


static func apply_coaxial_blade_fold(upper_mm: MultiMesh, lower_mm: MultiMesh, fold_t: float) -> void:
	# Zero-alloc smooth mechanical blade sweep (0.0 = folded aft over tail boom, 1.0 = full 15.9m coaxial spread).
	# Hub collars, mast, swashplate & center spinner stay fixed at 1:1 scale in AirframeMesh (ZERO hub squash!).
	var t: float = clampf(fold_t, 0.0, 1.0)
	var u: float = t * t * (3.0 - 2.0 * t)
	var len_scale: float = lerpf(BLADE_FOLD_LEN_SCALE, 1.0, u)
	var scale_b := Basis.from_scale(Vector3(len_scale, 1.0, 1.0))

	var ang0: float = lerpf(BLADE_FOLD_ANG_0, BLADE_SPREAD_ANG_0, u)
	var ang1: float = lerpf(BLADE_FOLD_ANG_1, BLADE_SPREAD_ANG_1, u)
	var ang2: float = lerpf(BLADE_FOLD_ANG_2, BLADE_SPREAD_ANG_2, u)
	var y0: float = lerpf(-0.04, 0.0, u)
	var y1: float = lerpf( 0.03, 0.0, u)
	var y2: float = lerpf(-0.04, 0.0, u)

	var xf0 := Transform3D(Basis(Vector3.UP, ang0) * scale_b, Vector3(0.0, y0, 0.0))
	var xf1 := Transform3D(Basis(Vector3.UP, ang1) * scale_b, Vector3(0.0, y1, 0.0))
	var xf2 := Transform3D(Basis(Vector3.UP, ang2) * scale_b, Vector3(0.0, y2, 0.0))

	if upper_mm != null and upper_mm.instance_count >= 3:
		upper_mm.set_instance_transform(0, xf0)
		upper_mm.set_instance_transform(1, xf1)
		upper_mm.set_instance_transform(2, xf2)
	if lower_mm != null and lower_mm.instance_count >= 3:
		lower_mm.set_instance_transform(0, xf0)
		lower_mm.set_instance_transform(1, xf1)
		lower_mm.set_instance_transform(2, xf2)


# ==============================================================================
# 1. CHUNKY KAMOV AIRFRAME, COCKPIT, 4-WHEEL GEAR, OSMINOG RADOME & TWIN FINS (1 DC)
# ==============================================================================

static func _get_or_build_airframe_mesh() -> ArrayMesh:
	if _cached_airframe_mesh != null:
		return _cached_airframe_mesh
	_build_airframe_and_glass()
	return _cached_airframe_mesh


static func _get_or_build_glass_mesh() -> ArrayMesh:
	if _cached_glass_mesh != null:
		return _cached_glass_mesh
	_build_airframe_and_glass()
	return _cached_glass_mesh


static func _build_airframe_and_glass() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_glass := SurfaceTool.new()
	st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic Vietnam People's Navy Ka-27PL Matte PBR Grey-Blue Naval Aviation Palette
	var c_upper   := Color(0.36, 0.43, 0.50)  # Naval grey-blue topside
	var c_lower   := Color(0.58, 0.65, 0.72)  # Lighter sea-haze lower belly
	var c_dark    := Color(0.14, 0.16, 0.19)  # Osminog radome, tires, anti-glare & recessed bays
	var c_metal   := Color(0.54, 0.58, 0.63)  # Landing struts, rotor shaft & intakes
	var c_chrome  := Color(0.76, 0.80, 0.84)  # Oleo shock pistons & wheel hubs
	var c_exhaust := Color(0.24, 0.23, 0.22)  # Turbine exhaust ducts
	var c_int     := Color(0.18, 0.21, 0.25)  # Cockpit interior lining & console
	var c_seat    := Color(0.22, 0.27, 0.32)
	var c_accent  := Color(0.84, 0.16, 0.14)  # Intake warning ring & danger accents
	var c_glass   := Color(0.20, 0.36, 0.48, 0.26)
	var c_cab_win := Color(0.16, 0.30, 0.42, 0.56)

	# --------------------------------------------------------------------------
	# A. 13-STATION CHUNKY COMPACT KAMOV FUSELAGE LOFT (z = -5.05..+5.65)
	#    [z, y_bot, y_top, half_w, superellipse_power]
	# --------------------------------------------------------------------------
	var stations: Array[Array] = [
		[-5.02, 1.15, 1.40, 0.24, 2.2],  # 0: Blunt nose brow tip above Osminog radome
		[-4.68, 0.86, 1.66, 0.74, 2.4],  # 1: Forward nose cheek
		[-4.10, 0.72, 1.80, 1.00, 2.8],  # 2: Windshield lower sill
		[-3.45, 0.68, 2.40, 1.08, 3.2],  # 3: Steep panoramic Kamov windshield mid
		[-2.65, 0.66, 2.52, 1.12, 3.6],  # 4: Cockpit roof / A-pillar aft
		[-1.55, 0.65, 2.54, 1.14, 3.8],  # 5: Forward ASW cabin (torpedo bay beneath)
		[-0.35, 0.65, 2.54, 1.14, 3.8],  # 6: Mid cabin under coaxial rotor mast
		[ 0.95, 0.66, 2.52, 1.12, 3.6],  # 7: Aft ASW cabin (dipping sonar well)
		[ 1.90, 0.92, 2.46, 0.96, 3.2],  # 8: Steep Kamov aft cabin taper
		[ 2.85, 1.38, 2.38, 0.66, 2.6],  # 9: Sonobuoy bay / forward tail boom
		[ 3.90, 1.66, 2.30, 0.44, 2.2],  # 10: Mid stubby tail boom
		[ 4.95, 1.78, 2.22, 0.32, 2.0],  # 11: Aft tail boom stabilizer root
		[ 5.68, 1.86, 2.16, 0.24, 2.0],  # 12: Tail boom end cap
	]

	var n_st: int = stations.size()
	var rings: Array[Array] = []
	var ctrs: Array[Vector3] = []
	for si: int in range(n_st):
		var d: Array = stations[si]
		var z: float = float(d[0])
		var yb: float = float(d[1])
		var yt: float = float(d[2])
		var hw: float = float(d[3])
		var pwr: float = float(d[4])
		var ym: float = (yb + yt) * 0.5
		var hh: float = (yt - yb) * 0.5
		var exp_s: float = 2.0 / pwr
		var pts: Array[Vector3] = []
		for k: int in range(RING_SEGS):
			var th: float = (float(k) / float(RING_SEGS)) * TAU
			var sx: float = sin(th)
			var cy: float = cos(th)
			var px: float = signf(sx) * pow(absf(sx), exp_s) * hw
			var py: float = ym + signf(cy) * pow(absf(cy), exp_s) * hh
			pts.append(Vector3(px, py, z))
		rings.append(pts)
		ctrs.append(Vector3(0.0, ym, z))

	for si: int in range(n_st - 1):
		var r0: Array = rings[si]
		var r1: Array = rings[si + 1]
		var seg_ctr: Vector3 = (ctrs[si] + ctrs[si + 1]) * 0.5
		for k: int in range(RING_SEGS):
			var kn: int = (k + 1) % RING_SEGS
			var p00: Vector3 = r0[k]
			var p01: Vector3 = r0[kn]
			var p11: Vector3 = r1[kn]
			var p10: Vector3 = r1[k]
			var mid: Vector3 = (p00 + p01 + p11 + p10) * 0.25
			var out_h: Vector3 = (mid - seg_ctr).normalized()

			# Route forward panoramic Kamov windshield (si = 2, 3) & side cockpit panes (si = 4) to glass mesh!
			var is_glass: bool = false
			if (si == 2 or si == 3) and (k <= 3 or k >= 12):
				is_glass = true
			elif si == 4 and ((k >= 2 and k <= 3) or (k >= 12 and k <= 13)):
				is_glass = true

			if is_glass:
				_st_quad_outward(st_glass, p00, p01, p11, p10, c_glass, out_h)
			else:
				var col: Color
				if si == 1 and (k <= 2 or k >= 14):
					col = c_dark  # Matte anti-glare nose panel ahead of windshield
				elif mid.y < 1.32:
					col = c_lower
				else:
					col = c_upper
				_st_quad_outward(st, p00, p01, p11, p10, col, out_h)

	# Close nose brow & aft tail boom end caps
	var nose_tip := Vector3(0.0, 1.28, -5.12)
	var tail_tip := Vector3(0.0, 2.02, 5.82)
	for k: int in range(RING_SEGS):
		var kn: int = (k + 1) % RING_SEGS
		_st_tri_outward(st, nose_tip, rings[0][k], rings[0][kn], c_upper, Vector3.FORWARD)
		_st_tri_outward(st, tail_tip, rings[n_st - 1][kn], rings[n_st - 1][k], c_upper, Vector3.BACK)

	# Cockpit windshield mullions & interior 2-seat avionics dash (visible through transparent glazing!)
	for pk: int in [0, 2, 4, 12, 14]:
		_st_beam(st, rings[2][pk], rings[3][pk], 0.055, 0.055, c_dark)
		_st_beam(st, rings[3][pk], rings[4][pk], 0.055, 0.055, c_dark)
	_st_box(st, Vector3(0.0, 1.12, -3.15), Vector3(1.88, 0.08, 1.95), c_int)
	_st_box(st, Vector3(0.0, 1.48, -3.78), Vector3(1.72, 0.56, 0.52), c_dark)
	_st_box(st, Vector3(0.0, 1.32, -3.16), Vector3(0.26, 0.34, 0.72), c_dark)
	_st_box(st, Vector3(0.0, 1.78, -2.05), Vector3(1.96, 1.38, 0.14), c_int)
	for sx: float in [-0.46, 0.46]:
		var side_sign: float = -1.0 if sx < 0.0 else 1.0
		_st_box(st, Vector3(sx, 1.34, -2.92), Vector3(0.44, 0.14, 0.46), c_seat)
		_st_box(st, Vector3(sx, 1.74, -2.68), Vector3(0.42, 0.66, 0.12), c_seat)
		# Cyclic stick & inboard collective lever
		_st_cyl(st, Vector3(sx, 1.38, -3.30), 0.018, 0.016, 0.46, c_metal, 6, Vector3(-0.18, 0.0, 0.0))
		_st_box(st, Vector3(sx, 1.62, -3.26), Vector3(0.045, 0.045, 0.055), c_dark)
		_st_cyl(st, Vector3(side_sign * 0.19, 1.46, -3.12), 0.016, 0.016, 0.32, c_metal, 6, Vector3(0.95, 0.0, 0.0))
		# 2 Seated Naval Aviation Pilots merged directly into Ka27_AirframeMesh (+0 DC!)
		_st_add_naval_pilot(st, Vector3(sx, 1.34, -2.82), side_sign)

	# Side cabin doors & rounded ASW operator cabin windows
	for sx: float in [-1.0, 1.0]:
		var wx: float = sx * 1.15
		_st_box(st, Vector3(wx + sx * 0.015, 2.28, -0.35), Vector3(0.03, 0.05, 2.80), c_metal)
		for wz: float in [-1.45, -0.35, 0.72]:
			_st_box(st, Vector3(wx, 1.82, wz), Vector3(0.03, 0.48, 0.56), c_dark)
			var gx: float = wx + sx * 0.022
			var out_n := Vector3(sx, 0.0, 0.0)
			if sx > 0.0:
				_st_quad_outward(st_glass,
					Vector3(gx, 1.62, wz + 0.24), Vector3(gx, 2.02, wz + 0.24),
					Vector3(gx, 2.02, wz - 0.24), Vector3(gx, 1.62, wz - 0.24), c_cab_win, out_n)
			else:
				_st_quad_outward(st_glass,
					Vector3(gx, 1.62, wz - 0.24), Vector3(gx, 2.02, wz - 0.24),
					Vector3(gx, 2.02, wz + 0.24), Vector3(gx, 1.62, wz + 0.24), c_cab_win, out_n)

	# --------------------------------------------------------------------------
	# B. TWIN TV3-117 TURBINE DOGHOUSE ABOVE COCKPIT & COAXIAL MAST HOUSING
	# --------------------------------------------------------------------------
	# Boxy Kamov upper turbine fairing housing twin Klimov TV3-117KM engines (Y = 2.46..3.06, z = -2.35..+1.55)
	_st_box(st, Vector3(0.0, 2.74, -0.45), Vector3(1.56, 0.58, 3.55), c_upper)
	_st_box(st, Vector3(0.0, 2.68,  1.65), Vector3(1.12, 0.42, 0.88), c_upper)
	for sx: float in [-1.0, 1.0]:
		# Prominent forward twin circular turbine air intakes directly above cockpit brow!
		_st_cyl(st, Vector3(sx * 0.46, 2.72, -2.30), 0.27, 0.29, 0.56, c_upper, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(sx * 0.46, 2.72, -2.58), 0.24, 0.24, 0.06, c_accent, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(sx * 0.46, 2.72, -2.60), 0.19, 0.19, 0.06, c_dark, 10, Vector3(PI * 0.5, 0.0, 0.0))
		# Outboard-angled turbine exhaust nozzles
		_st_cyl(st, Vector3(sx * 0.86, 2.74, 0.25), 0.20, 0.24, 0.62, c_exhaust, 10, Vector3(PI * 0.5, sx * 0.55, 0.0))
		# Lateral auxiliary flotation/avionics cheek sponsons flanking lower cabin
		_st_box(st, Vector3(sx * 1.18, 1.12, 0.25), Vector3(0.28, 0.46, 2.40), c_lower)

	# Central Coaxial Rotor Mast Column, Fixed 1:1 Hub Collars, Center Spinner Dome & Swashplate Base (Y = 2.95..4.25 at z = -0.35!)
	var c_hub := Color(0.26, 0.30, 0.34)
	_st_cyl(st, Vector3(0.0, 3.06, -0.35), 0.34, 0.42, 0.24, c_dark, 12)
	_st_cyl(st, Vector3(0.0, 3.55, -0.35), 0.13, 0.16, 1.12, c_metal, 12)
	_st_cyl(st, Vector3(0.0, 3.45, -0.35), 0.30, 0.30, 0.08, c_dark, 12)
	# Fixed 1:1 Upper Coaxial Hub Collar & Center Spinner Dome (NEVER scaled/squashed during blade fold/unfold!)
	_st_cyl(st, ROTOR_UPPER_LOCAL, 0.34, 0.36, 0.18, c_hub, 12)
	_st_ellipsoid(st, ROTOR_UPPER_LOCAL + Vector3(0.0, 0.14, 0.0), Vector3(0.32, 0.16, 0.32), c_hub, 10, 5)
	# Fixed 1:1 Lower Coaxial Hub Collar & Stationary Swashplate Collar (NEVER scaled/squashed!)
	_st_cyl(st, ROTOR_LOWER_LOCAL, 0.34, 0.36, 0.18, c_hub, 12)
	_st_cyl(st, ROTOR_LOWER_LOCAL + Vector3(0.0, -0.22, 0.0), 0.32, 0.32, 0.07, c_metal, 12)

	# --------------------------------------------------------------------------
	# C. ASW MISSION GEAR: OSMINOG CHIN RADAR, VENTRAL TORPEDO & SONAR BAYS, SONOBUOY HATCH
	# --------------------------------------------------------------------------
	# Unmistakable bulbous Osminog (Octopus) chin search radar radome under nose!
	_st_ellipsoid(st, Vector3(0.0, 0.72, -4.18), Vector3(0.76, 0.44, 0.94), c_dark, 12, 7)
	# Ventral ASW Torpedo Bay doors recess at TORPEDO_BAY_ORIGIN (0.0, 0.60, -0.35)
	_st_box(st, Vector3(0.0, 0.62, -0.35), Vector3(0.86, 0.10, 2.15), c_dark)
	_st_box(st, Vector3(-0.44, 0.64, -0.35), Vector3(0.06, 0.14, 2.20), c_lower)
	_st_box(st, Vector3( 0.44, 0.64, -0.35), Vector3(0.06, 0.14, 2.20), c_lower)
	# Ventral Dipping-Sonar Well Hatch at DIPPING_SONAR_ORIGIN (0.0, 0.62, 1.35)
	_st_cyl(st, Vector3(0.0, 0.66, 1.35), 0.36, 0.40, 0.14, c_dark, 10)
	_st_cyl(st, Vector3(0.0, 0.64, 1.35), 0.26, 0.26, 0.10, c_metal, 10)
	# Aft Ventral Sonobuoy Dispenser Pod & Tube Grid (z = +2.55, Y = 1.08)
	_st_box(st, Vector3(0.0, 1.16, 2.55), Vector3(0.76, 0.34, 0.92), c_lower)
	_st_box(st, Vector3(0.0, 0.98, 2.55), Vector3(0.62, 0.08, 0.76), c_dark)
	# Dorsal VHF/MAD blade antennas along tail boom
	_st_box(st, Vector3(0.0, 2.52, 3.65), Vector3(0.04, 0.42, 0.24), c_upper, Vector3(-0.28, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 1.44, 4.15), Vector3(0.04, 0.34, 0.18), c_lower, Vector3(0.24, 0.0, 0.0))

	# --------------------------------------------------------------------------
	# D. 4-WHEEL FIXED KAMOV LANDING GEAR (ALL 4 TIRES REST CLEANLY AT Y = 0.00!)
	# --------------------------------------------------------------------------
	# 2 Smaller Castor Nose Wheels flanking Osminog chin radar at (+-0.70, 0.22, -3.12), radius = 0.22 -> Y = 0.00!
	for sx: float in [-1.0, 1.0]:
		var nx: float = sx * 0.72
		var nz: float = -3.12
		_st_beam(st, Vector3(sx * 0.88, 0.96, nz - 0.10), Vector3(nx, 0.42, nz), 0.065, 0.065, c_metal)
		_st_beam(st, Vector3(sx * 0.84, 0.88, nz + 0.44), Vector3(nx, 0.40, nz), 0.055, 0.055, c_metal)
		_st_cyl(st, Vector3(nx, 0.32, nz), 0.042, 0.042, 0.22, c_chrome, 8)
		_st_cyl(st, Vector3(nx, 0.22, nz), 0.22, 0.22, 0.15, c_dark, 12, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(nx, 0.22, nz), 0.10, 0.10, 0.165, c_chrome, 10, Vector3(0.0, 0.0, PI * 0.5))

	# 2 Larger Splayed Heavy Main Gear Wheels at (+-1.72, 0.34, +0.52), radius = 0.34 -> Y = 0.00!
	for sx: float in [-1.0, 1.0]:
		var mx: float = sx * 1.72
		var mz: float = 0.52
		# Iconic Kamov V-frame heavy main gear struts + shock absorber piston
		_st_beam(st, Vector3(sx * 1.06, 1.56, mz - 0.10), Vector3(mx, 0.36, mz), 0.085, 0.085, c_metal)
		_st_beam(st, Vector3(sx * 1.04, 0.82, mz - 0.56), Vector3(mx, 0.36, mz), 0.072, 0.072, c_metal)
		_st_beam(st, Vector3(sx * 1.04, 0.82, mz + 0.54), Vector3(mx, 0.36, mz), 0.072, 0.072, c_metal)
		_st_beam(st, Vector3(sx * 1.38, 0.96, mz),        Vector3(mx, 0.36, mz), 0.056, 0.056, c_chrome)
		# Heavy main naval tire & chrome hub
		_st_cyl(st, Vector3(mx, 0.34, mz), 0.34, 0.34, 0.24, c_dark, 14, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(mx, 0.34, mz), 0.15, 0.15, 0.26, c_chrome, 10, Vector3(0.0, 0.0, PI * 0.5))

	# --------------------------------------------------------------------------
	# E. BROAD HORIZONTAL STABILIZER + CHARACTERISTIC TWIN VERTICAL TAIL FINS (NO TAIL ROTOR!)
	# --------------------------------------------------------------------------
	# Horizontal stabilizer spanning x = -1.96..+1.96 at y = 2.02, z = 4.88..5.78
	_st_box(st, Vector3(0.0, 2.02, 5.32), Vector3(3.92, 0.12, 0.92), c_upper)
	for sx: float in [-1.0, 1.0]:
		# Diagonal strut bracing horizontal tailplane underside to tail boom
		_st_beam(st, Vector3(sx * 0.30, 1.76, 5.20), Vector3(sx * 1.24, 2.00, 5.25), 0.055, 0.055, c_metal)
		# Iconic Kamov Twin Trapezoidal Vertical Tail Fins canted slightly inward at tips (x = +-1.88)!
		var fx_b: float = sx * 1.94
		var fx_t: float = sx * 1.76
		var f_w: float = 0.075
		# Fin lower root (y=1.18, z=4.72..5.95) -> upper tip (y=3.18, z=5.08..6.20)
		var b_le := Vector3(fx_b, 1.18, 4.72); var b_te := Vector3(fx_b, 1.18, 5.95)
		var t_le := Vector3(fx_t, 3.18, 5.08); var t_te := Vector3(fx_t, 3.18, 6.20)
		var out_v := Vector3(sx * f_w, 0.0, 0.0)
		_st_quad_outward(st, b_le + out_v, t_le + out_v, t_te + out_v, b_te + out_v, c_upper, Vector3(sx, 0.0, 0.0))
		_st_quad_outward(st, b_te - out_v, t_te - out_v, t_le - out_v, b_le - out_v, c_upper, Vector3(-sx, 0.0, 0.0))
		_st_quad_outward(st, b_le - out_v, t_le - out_v, t_le + out_v, b_le + out_v, c_dark,  Vector3.FORWARD)
		_st_quad_outward(st, b_te + out_v, t_te + out_v, t_te - out_v, b_te - out_v, c_upper, Vector3.BACK)
		_st_quad_outward(st, t_le - out_v, t_te - out_v, t_te + out_v, t_le + out_v, c_upper, Vector3.UP)
		_st_quad_outward(st, b_le + out_v, b_te + out_v, b_te - out_v, b_le - out_v, c_lower, Vector3.DOWN)

	_cached_airframe_mesh = st.commit()
	if _cached_airframe_mesh != null and _cached_airframe_mesh.get_surface_count() > 0:
		_cached_airframe_mesh.surface_set_material(0, _get_airframe_mat())

	_cached_glass_mesh = st_glass.commit()
	if _cached_glass_mesh != null and _cached_glass_mesh.get_surface_count() > 0:
		_cached_glass_mesh.surface_set_material(0, _get_glass_mat())


## Minimalist procedural seated Vietnam People's Navy ASW pilot (24 vertex-colored boxes, +0 DC).
## Seated at ( +-0.46, 1.34, -2.82 ), olive-green naval flight suit, shoulder boards, white helmet + dark visor.
static func _st_add_naval_pilot(st: SurfaceTool, seat_pos: Vector3, side_sign: float) -> void:
	var c_suit  := Color(0.23, 0.31, 0.22)  # Olive-green military naval flight suit
	var c_vest  := Color(0.14, 0.20, 0.30)  # Naval flotation / survival harness
	var c_board := Color(0.10, 0.16, 0.28)  # Naval shoulder boards
	var c_gold  := Color(0.95, 0.80, 0.18)  # Rank stripes
	var c_helm  := Color(0.92, 0.94, 0.96)  # White aviation flight helmet
	var c_visor := Color(0.08, 0.11, 0.16)  # Dark smoked visor
	var c_dark  := Color(0.14, 0.16, 0.19)  # Flight gloves, boots & boom mic

	var px: float = seat_pos.x
	var sy: float = seat_pos.y
	var sz: float = seat_pos.z

	# 1. Pelvis, thighs, shins & flight boots resting on cockpit floor Y=1.16 (7 boxes)
	_st_box(st, Vector3(px, sy + 0.10, sz - 0.04), Vector3(0.33, 0.12, 0.26), c_suit)
	for lx: float in [-0.095, 0.095]:
		_st_box(st, Vector3(px + lx, sy + 0.11, sz - 0.23), Vector3(0.12, 0.11, 0.32), c_suit)
		_st_box(st, Vector3(px + lx, sy - 0.05, sz - 0.40), Vector3(0.10, 0.24, 0.10), c_suit, Vector3(0.22, 0.0, 0.0))
		_st_box(st, Vector3(px + lx, sy - 0.15, sz - 0.46), Vector3(0.10, 0.07, 0.15), c_dark)

	# 2. Reclined torso, survival harness straps, shoulder boards & gold rank bars (7 boxes)
	_st_box(st, Vector3(px, sy + 0.33, sz + 0.01), Vector3(0.33, 0.39, 0.19), c_suit, Vector3(-0.10, 0.0, 0.0))
	for sx_h: float in [-0.095, 0.095]:
		_st_box(st, Vector3(px + sx_h, sy + 0.35, sz - 0.085), Vector3(0.052, 0.32, 0.026), c_vest, Vector3(-0.10, 0.0, 0.0))
	for sx_s: float in [-0.12, 0.12]:
		_st_box(st, Vector3(px + sx_s, sy + 0.525, sz + 0.02), Vector3(0.10, 0.022, 0.052), c_board, Vector3(-0.08, 0.0, 0.0))
		_st_box(st, Vector3(px + sx_s, sy + 0.538, sz + 0.02), Vector3(0.078, 0.011, 0.020), c_gold, Vector3(-0.08, 0.0, 0.0))

	# 3. Arms reaching forward to cyclic stick & inboard collective lever + dark gloves (6 boxes)
	var out_sh := Vector3(px + side_sign * 0.17, sy + 0.45, sz)
	var out_el := Vector3(px + side_sign * 0.18, sy + 0.27, sz - 0.22)
	var out_hd := Vector3(px + side_sign * 0.02, sy + 0.28, sz - 0.44)
	_st_beam(st, out_sh, out_el, 0.082, 0.082, c_suit)
	_st_beam(st, out_el, out_hd, 0.070, 0.070, c_suit)
	_st_box(st, out_hd, Vector3(0.064, 0.060, 0.078), c_dark)

	var in_sh := Vector3(px - side_sign * 0.17, sy + 0.45, sz)
	var in_el := Vector3(px - side_sign * 0.18, sy + 0.25, sz - 0.19)
	var in_hd := Vector3(side_sign * 0.20, sy + 0.20, sz - 0.36)
	_st_beam(st, in_sh, in_el, 0.082, 0.082, c_suit)
	_st_beam(st, in_el, in_hd, 0.070, 0.070, c_suit)
	_st_box(st, in_hd, Vector3(0.064, 0.060, 0.078), c_dark)

	# 4. White flight helmet, crown dome, dark smoked visor & chin/mic guard (4 boxes -> 24 total)
	_st_box(st, Vector3(px, sy + 0.67, sz - 0.01), Vector3(0.20, 0.19, 0.21), c_helm)
	_st_box(st, Vector3(px, sy + 0.775, sz - 0.01), Vector3(0.15, 0.040, 0.16), c_helm)
	_st_box(st, Vector3(px, sy + 0.68, sz - 0.10), Vector3(0.175, 0.090, 0.062), c_visor)
	_st_box(st, Vector3(px, sy + 0.595, sz - 0.10), Vector3(0.072, 0.052, 0.060), c_dark)


# ==============================================================================
# 2. COMPACT 512x256 PROCEDURAL DECAL ATLAS (0.66 MB VRAM): STAR, "7543", "HQVN" (1 DC)
# ==============================================================================

static func _get_or_build_markings_texture() -> ImageTexture:
	if _cached_markings_tex != null:
		return _cached_markings_tex

	const W: int = 512
	const H: int = 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_red   := Color(0.86, 0.11, 0.12, 1.0)
	var c_gold  := Color(0.98, 0.84, 0.14, 1.0)
	var c_white := Color(0.95, 0.96, 0.98, 1.0)
	var c_navy  := Color(0.10, 0.18, 0.30, 1.0)

	# PATCH A (x: 0..240, y: 0..128): Vietnam People's Navy Winged Red-Gold Star Roundel
	# Gold-edged red aviation wings flanking central red circle + 5-point gold star!
	_img_fill_rect(img, 14.0, 46.0, 226.0, 82.0, c_gold)
	_img_fill_rect(img, 20.0, 52.0, 220.0, 76.0, c_red)
	_img_fill_circle(img, 120.0, 64.0, 44.0, c_gold)
	_img_fill_circle(img, 120.0, 64.0, 38.0, c_red)
	_img_fill_star5(img, 120.0, 64.0, 31.0, 12.0, c_gold)

	# PATCH B (x: 256..512, y: 0..128): Crisp Bold Bort Number "7543" (white w/ subtle dark outline)
	_img_draw_text_bold(img, "7543", 274.0, 26.0, 46.0, 84.0, 12.0, 14.0, c_navy)
	_img_draw_text_bold(img, "7543", 270.0, 22.0, 46.0, 84.0, 12.0, 11.0, c_white)

	# PATCH C (x: 0..256, y: 128..256): Crisp Naval Aviation Stencil "HQVN"
	_img_draw_text_bold(img, "HQVN", 22.0, 152.0, 44.0, 78.0, 14.0, 13.0, c_navy)
	_img_draw_text_bold(img, "HQVN", 18.0, 148.0, 44.0, 78.0, 14.0, 10.0, c_white)

	# PATCH D (x: 256..512, y: 128..256): Red-Gold Vietnam Flag Patch for Tail Fins
	_img_fill_rect(img, 286.0, 146.0, 482.0, 238.0, c_red)
	_img_fill_star5(img, 384.0, 192.0, 30.0, 11.5, c_gold)

	img.generate_mipmaps()
	_cached_markings_tex = ImageTexture.create_from_image(img)
	return _cached_markings_tex


static func _get_or_build_markings_mesh() -> ArrayMesh:
	if _cached_markings_mesh != null:
		return _cached_markings_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var iw: float = 1.0 / 512.0
	var ih: float = 1.0 / 256.0
	var uv_star := Rect2(4.0 * iw,   4.0 * ih,   232.0 * iw, 120.0 * ih)
	var uv_7543 := Rect2(260.0 * iw, 4.0 * ih,   248.0 * iw, 120.0 * ih)
	var uv_hqvn := Rect2(4.0 * iw,   132.0 * ih, 248.0 * iw, 120.0 * ih)

	for sx: float in [-1.0, 1.0]:
		# 1. Fuselage Side "7543" tactical bort number (below cabin windows at z = -1.55..-0.35)
		var cx: float = sx * 1.172
		_add_side_uv_quad(st, sx, cx, cx, 1.18, 1.54, -1.55, -0.35, uv_7543)
		# 2. Fuselage Aft Side "HQVN" stencil (z = +0.20..+1.25)
		_add_side_uv_quad(st, sx, cx, cx, 1.22, 1.52,  0.20,  1.25, uv_hqvn)
		# 3. Twin Vertical Tail Fin Outer Faces (conformal to inward-canted fin taper!): Vietnam Naval Winged Star!
		_add_side_uv_quad(st, sx, sx * 1.966, sx * 1.903, 1.95, 2.65, 5.02, 6.02, uv_star)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_markings_mat())
	_cached_markings_mesh = m
	return m


static func _add_side_uv_quad(
	st: SurfaceTool,
	side_sign: float,
	x_bot: float,
	x_top: float,
	y_bot: float,
	y_top: float,
	z_fwd: float,
	z_aft: float,
	uv_rect: Rect2
) -> void:
	if side_sign > 0.0:
		_st_uv_quad(st,
			Vector3(x_bot, y_bot, z_aft), Vector3(x_top, y_top, z_aft),
			Vector3(x_top, y_top, z_fwd), Vector3(x_bot, y_bot, z_fwd),
			Vector2(uv_rect.position.x, uv_rect.end.y),
			Vector2(uv_rect.position.x, uv_rect.position.y),
			Vector2(uv_rect.end.x, uv_rect.position.y),
			Vector2(uv_rect.end.x, uv_rect.end.y))
	else:
		_st_uv_quad(st,
			Vector3(x_bot, y_bot, z_fwd), Vector3(x_top, y_top, z_fwd),
			Vector3(x_top, y_top, z_aft), Vector3(x_bot, y_bot, z_aft),
			Vector2(uv_rect.position.x, uv_rect.end.y),
			Vector2(uv_rect.position.x, uv_rect.position.y),
			Vector2(uv_rect.end.x, uv_rect.position.y),
			Vector2(uv_rect.end.x, uv_rect.end.y))


# ==============================================================================
# 3. COAXIAL CONTRA-ROTATING 3-BLADE ROTORS, BLUR DISC & NAV/STROBE LAMPS
# ==============================================================================

static func _get_or_build_single_blade_mesh(is_upper: bool) -> ArrayMesh:
	if is_upper and _cached_blade_upper_mesh != null:
		return _cached_blade_upper_mesh
	if not is_upper and _cached_blade_lower_mesh != null:
		return _cached_blade_lower_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_blade  := Color(0.16, 0.17, 0.20)
	var c_le     := Color(0.38, 0.42, 0.46)
	var c_hub    := Color(0.26, 0.30, 0.34)
	var c_metal  := Color(0.58, 0.62, 0.66)
	var c_warn_y := Color(0.95, 0.78, 0.12)
	var c_warn_r := Color(0.88, 0.18, 0.12)

	# Single Tapered Kamov Composite Blade Assembly along +X (radius = 7.95m -> 15.9m coaxial span!)
	# Instanced 3x per coaxial tier via MultiMeshInstance3D so individual blades articulate smoothly while hubs stay 1:1!
	_st_box(st, Vector3(0.56, 0.0, 0.0), Vector3(0.64, 0.09, 0.20), c_hub)
	_st_beam(st, Vector3(0.28, -0.24, 0.09), Vector3(0.40, 0.0, 0.11), 0.026, 0.026, c_metal)

	var segs: Array[Array] = [
		[0.86, 6.85, 0.44, 0.40, c_blade],
		[6.85, 7.38, 0.40, 0.38, c_warn_y],
		[7.38, ROTOR_RADIUS, 0.38, 0.30, c_warn_r],
	]
	var cone_s: float = 0.026 if is_upper else 0.018
	for bs: Array in segs:
		var r0: float = float(bs[0]); var r1: float = float(bs[1])
		var hc0: float = float(bs[2]) * 0.5; var hc1: float = float(bs[3]) * 0.5
		var bcol: Color = bs[4] as Color
		var y0: float = (r0 - 0.7) * cone_s
		var y1: float = (r1 - 0.7) * cone_s
		var th: float = 0.028

		var a_le := Vector3(r0, y0, -hc0)
		var a_te := Vector3(r0, y0,  hc0)
		var a_tp := Vector3(r0, y0 + th, -hc0 * 0.25)
		var a_bt := Vector3(r0, y0 - th, -hc0 * 0.25)
		var b_le := Vector3(r1, y1, -hc1)
		var b_te := Vector3(r1, y1,  hc1)
		var b_tp := Vector3(r1, y1 + th * 0.85, -hc1 * 0.25)
		var b_bt := Vector3(r1, y1 - th * 0.85, -hc1 * 0.25)

		var le_c: Color = c_le if bcol == c_blade else bcol
		_st_quad_outward(st, a_le, a_tp, b_tp, b_le, le_c, Vector3.UP)
		_st_quad_outward(st, a_tp, a_te, b_te, b_tp, bcol, Vector3.UP)
		_st_quad_outward(st, a_le, b_le, b_bt, a_bt, le_c, Vector3.DOWN)
		_st_quad_outward(st, a_bt, b_bt, b_te, a_te, bcol, Vector3.DOWN)

	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_rotor_mat())
	if is_upper:
		_cached_blade_upper_mesh = m
	else:
		_cached_blade_lower_mesh = m
	return m


static func _get_or_build_blur_disc_mesh() -> ArrayMesh:
	if _cached_blur_disc_mesh != null:
		return _cached_blur_disc_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS: int = 24
	var r_in: float = 0.65
	var r_out: float = ROTOR_RADIUS - 0.10
	# Dual coaxial translucent rotor blur discs merged into ONE single 1-DC ArrayMesh!
	for y_disc: float in [ROTOR_LOWER_LOCAL.y + 0.10, ROTOR_UPPER_LOCAL.y + 0.14]:
		var cz: float = ROTOR_UPPER_LOCAL.z
		for i: int in range(SEGS):
			var a0: float = (float(i) / float(SEGS)) * TAU
			var a1: float = (float(i + 1) / float(SEGS)) * TAU
			var p0 := Vector3(cos(a0) * r_in,  y_disc, cz + sin(a0) * r_in)
			var p1 := Vector3(cos(a0) * r_out, y_disc, cz + sin(a0) * r_out)
			var p2 := Vector3(cos(a1) * r_out, y_disc, cz + sin(a1) * r_out)
			var p3 := Vector3(cos(a1) * r_in,  y_disc, cz + sin(a1) * r_in)
			_st_quad_outward(st, p0, p1, p2, p3, Color.WHITE, Vector3.UP)
	_cached_blur_disc_mesh = st.commit()
	return _cached_blur_disc_mesh


static func _get_or_build_nav_lamps_mesh() -> ArrayMesh:
	if _cached_nav_lamps_mesh != null:
		return _cached_nav_lamps_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Merged Port Red, Starboard Green, and Dorsal Red anti-collision beacon (1 DC, 0 dynamic lights!)
	_st_ellipsoid(st, Vector3(-1.32, 1.18, 0.25), Vector3(0.09, 0.09, 0.09), Color(1.0, 0.16, 0.10), 6, 4)
	_st_ellipsoid(st, Vector3( 1.32, 1.18, 0.25), Vector3(0.09, 0.09, 0.09), Color(0.14, 0.98, 0.42), 6, 4)
	_st_ellipsoid(st, Vector3( 0.00, 2.96, 1.55), Vector3(0.10, 0.10, 0.10), Color(1.0, 0.22, 0.10), 6, 4)
	var m: ArrayMesh = st.commit()
	m.surface_set_material(0, _get_emissive_mat())
	_cached_nav_lamps_mesh = m
	return m


static func _get_or_build_strobe_mesh() -> ArrayMesh:
	if _cached_strobe_mesh != null:
		return _cached_strobe_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Twin white strobe bulbs atop Port & Starboard Vertical Tail Fins (1 DC, driven by strobe_mat!)
	_st_ellipsoid(st, Vector3(-1.76, 3.24, 5.65), Vector3(0.10, 0.10, 0.10), Color.WHITE, 6, 4)
	_st_ellipsoid(st, Vector3( 1.76, 3.24, 5.65), Vector3(0.10, 0.10, 0.10), Color.WHITE, 6, 4)
	_cached_strobe_mesh = st.commit()
	return _cached_strobe_mesh


# ==============================================================================
# 4. 2D VECTOR DECAL RASTERIZER & SURFACETOOL GEOMETRY HELPERS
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
	img.set_pixel(x, y, Color(
		(col.r * a + dst.r * dst.a * (1.0 - a)) / out_a,
		(col.g * a + dst.g * dst.a * (1.0 - a)) / out_a,
		(col.b * a + dst.b * dst.a * (1.0 - a)) / out_a,
		out_a
	))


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
	img: Image, text: String, start_x: float, start_y: float,
	char_w: float, char_h: float, gap: float, stroke_w: float, col: Color
) -> void:
	var ht: float = stroke_w * 0.5
	var cx: float = start_x
	for i: int in range(text.length()):
		var ch: String = text.substr(i, 1)
		var segs: Array[Array] = []
		match ch:
			"3":
				segs = [[0.05, 0.0, 0.86, 0.0], [0.86, 0.0, 1.0, 0.16], [1.0, 0.16, 1.0, 0.36], [1.0, 0.36, 0.80, 0.48],
					[0.28, 0.48, 0.80, 0.48], [0.80, 0.48, 1.0, 0.62], [1.0, 0.62, 1.0, 0.84], [1.0, 0.84, 0.84, 1.0], [0.84, 1.0, 0.05, 1.0]]
			"4":
				segs = [[0.76, 1.0, 0.76, 0.0], [0.76, 0.0, 0.0, 0.66], [0.0, 0.66, 1.0, 0.66]]
			"5":
				segs = [[0.96, 0.0, 0.06, 0.0], [0.06, 0.0, 0.06, 0.46], [0.06, 0.46, 0.80, 0.46], [0.80, 0.46, 1.0, 0.60],
					[1.0, 0.60, 1.0, 0.84], [1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.04, 1.0]]
			"7":
				segs = [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 0.34, 1.0]]
			"H":
				segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
			"N":
				segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
			"Q":
				segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.78], [1.0, 0.78, 0.80, 0.96],
					[0.80, 0.96, 0.20, 0.96], [0.20, 0.96, 0.0, 0.78], [0.0, 0.78, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0], [0.62, 0.72, 1.02, 1.04]]
			"V":
				segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		for sg: Array in segs:
			_img_thick_line(img,
				cx + float(sg[0]) * char_w, start_y + float(sg[1]) * char_h,
				cx + float(sg[2]) * char_w, start_y + float(sg[3]) * char_h,
				ht, col)
		cx += char_w + gap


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
	st: SurfaceTool, center: Vector3, r_bot: float, r_top: float, height: float,
	col: Color, segs: int = 10, rot_euler: Vector3 = Vector3.ZERO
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
