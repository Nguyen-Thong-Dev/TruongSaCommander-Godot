extends RefCounted
class_name FishingBoatBuilder

## Procedural Vietnamese Offshore Wooden Fishing Vessel Builder (Central Vietnam Style)
## Replaces legacy high-poly fishing boat GLB (3.84 MB, 78,924 tris) with cached SurfaceTool ArrayMeshes:
## - Length 24.0m (bow = -Z at -12.0, stern = +Z at +12.0), Beam 6.0m (x in [-3.0, +3.0])
## - Exact 1:1 berth, mooring cleat, gunwale sheer & boarding gangway alignment with FishingLockAndTown
## - Strictly 3 Draw Calls per boat (~2,400-2,800 tris, 0 dynamic lights, cast_shadow = OFF,
##   Matte PBR roughness 0.78-0.80, metallic_specular 0.20, visibility_range_end = 420.0m):
##     1) HullAndDeckMesh   - Cached per color variant (0..3): pointed wooden bow hull in Central VN
##                            blue/turquoise with red-white sheer trim, planked deck, fish holds,
##                            wooden wheelhouse cabin w/ glazed windows & sun awning, forward mast
##                            & net derrick crane boom, 2 orange lifebuoys, coiled aft fishing nets
##     2) HullMarkingsMesh  - Cached per registration code (QNg-918, BĐ-954, KH-902, PY-936):
##                            conformal Port & Starboard bow plates (verified non-mirrored UV!) + stern plate
##     3) VietnamFlag       - Shared cached waving cloth flag mounted aft of wheelhouse cabin

const BOAT_LENGTH: float = 24.0
const BOAT_BEAM: float = 6.0
const VISIBILITY_RANGE_END: float = 420.0

## 12-station wooden offshore hull loft matching FishingLockAndTown cleats & gangways 1:1:
## [z, w_bilge, w_wl, w_gun, y_keel, y_bilge, y_wl, y_deck, y_gun]
const HULL_STATIONS: Array[Array] = [
	[-12.00, 0.04, 0.08, 0.14, -0.38,  0.00, 0.34, 2.76, 3.46], # 0: Pointed bow stem
	[-10.80, 0.48, 0.88, 1.62, -0.78, -0.30, 0.24, 2.60, 3.18], # 1: Flared bow shoulder
	[ -9.50, 1.15, 1.76, 2.68, -0.92, -0.44, 0.18, 2.54, 2.95], # 2: Bow cleat station (x=2.70, y=2.95)
	[ -7.60, 1.82, 2.38, 2.92, -0.96, -0.50, 0.15, 2.52, 2.78], # 3: Bow marking mid-station
	[ -5.50, 2.18, 2.68, 3.00, -0.98, -0.52, 0.14, 2.50, 2.68], # 4: Fwd-mid cleat station (x=3.00, y=2.68)
	[ -1.50, 2.30, 2.76, 3.00, -0.98, -0.54, 0.14, 2.48, 2.66], # 5: Boat 4 gangway station (y=2.67)
	[  2.00, 2.30, 2.76, 3.00, -0.96, -0.52, 0.14, 2.48, 2.67], # 6: Boats 1-3 gangway station (y=2.67)
	[  5.50, 2.20, 2.66, 3.00, -0.92, -0.48, 0.15, 2.52, 2.72], # 7: Aft-mid cleat station (x=3.00, y=2.72)
	[  7.80, 2.02, 2.46, 2.84, -0.84, -0.40, 0.18, 2.58, 2.90], # 8: Aft shoulder
	[  9.50, 1.78, 2.22, 2.60, -0.74, -0.32, 0.22, 2.66, 3.10], # 9: Stern cleat station (x=2.60, y=3.10)
	[ 11.10, 1.52, 1.94, 2.34, -0.58, -0.20, 0.26, 2.70, 3.15], # 10: Quarter stern
	[ 12.00, 1.36, 1.74, 2.14, -0.45, -0.10, 0.30, 2.72, 3.18], # 11: Transom stern (L=24.0m)
]

static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_hull_meshes: Dictionary = {}     # variant_idx: int -> ArrayMesh
static var _cached_marking_meshes: Dictionary = {}  # reg_code: String -> ArrayMesh
static var _cached_flag_mesh: Mesh = null


static func clear_caches() -> void:
	_cached_hull_mat = null
	_cached_hull_meshes.clear()
	_cached_marking_meshes.clear()
	_cached_flag_mesh = null


static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.80
	m.metallic = 0.06
	m.metallic_specular = 0.20
	var nrm := WorldBuilderUtils.load_tex("wood_deck_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.28
		m.uv1_scale = Vector3(0.32, 0.32, 0.32)
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_hull_mat = m
	return m


static func _get_variant_palette(variant_idx: int) -> Dictionary:
	var idx := posmod(variant_idx, 4)
	# Base authentic Matte PBR colors (calibrated for AgX outdoor lighting)
	var pal := {
		"hull_main": Color(0.11, 0.34, 0.62),     # Central VN deep ocean blue
		"hull_lower": Color(0.54, 0.15, 0.12),    # Oxide-red antifouling bottom
		"boot_top": Color(0.14, 0.18, 0.24),      # Dark waterline boot-top
		"trim_red": Color(0.74, 0.14, 0.13),      # Traditional crimson gunwale stripe
		"trim_white": Color(0.88, 0.89, 0.86),    # Crisp cream-white sheer band
		"rub_rail": Color(0.32, 0.20, 0.12),      # Timber rubbing strake
		"deck_wood": Color(0.56, 0.42, 0.27),     # Weathered planked timber deck
		"deck_dark": Color(0.42, 0.30, 0.19),     # Hatch coaming / bitts timber
		"cabin_wood": Color(0.46, 0.29, 0.16),    # Varnished hardwood lower cabin
		"cabin_upper": Color(0.86, 0.85, 0.79),   # Cream-white upper bridge fascia
		"awning": Color(0.14, 0.36, 0.58),        # Painted sun-awning roof
		"glass": Color(0.10, 0.21, 0.29),         # Dark marine tinted window glass
		"mast_wood": Color(0.66, 0.50, 0.30),     # Spar timber mast & boom
		"steel": Color(0.44, 0.48, 0.52),         # Galvanized fittings / exhaust / winch
		"steel_dark": Color(0.22, 0.25, 0.28),    # Anchor / cables / pulley block
		"net_main": Color(0.11, 0.36, 0.26),      # Deep sea-green coiled purse-seine net
		"net_fold": Color(0.08, 0.26, 0.19),      # Darker net crease tone
		"float_orange": Color(0.92, 0.38, 0.10),  # Rescue orange lifebuoys & net floats
		"float_yellow": Color(0.86, 0.68, 0.16),  # Cork net floats / marker accent
		"tarp_blue": Color(0.16, 0.44, 0.68),     # Fish-hold waterproof tarp & baskets
		"tire_black": Color(0.14, 0.15, 0.16),    # Side rubber tire fenders
	}
	match idx:
		1:
			# BĐ-954 (Binh Dinh): Turquoise-jade hull, vermilion red + white sheer, warm honey cabin, terracotta awning
			pal["hull_main"] = Color(0.10, 0.46, 0.50)
			pal["trim_red"] = Color(0.78, 0.17, 0.14)
			pal["rub_rail"] = Color(0.78, 0.60, 0.18)
			pal["cabin_wood"] = Color(0.54, 0.36, 0.20)
			pal["cabin_upper"] = Color(0.83, 0.88, 0.86)
			pal["awning"] = Color(0.64, 0.22, 0.16)
			pal["net_main"] = Color(0.14, 0.33, 0.35)
			pal["net_fold"] = Color(0.09, 0.23, 0.26)
			pal["tarp_blue"] = Color(0.20, 0.50, 0.44)
		2:
			# KH-902 (Khanh Hoa): Cerulean coastal blue hull, crimson + white trim, chestnut cabin, jade awning
			pal["hull_main"] = Color(0.14, 0.42, 0.68)
			pal["trim_red"] = Color(0.76, 0.14, 0.14)
			pal["cabin_wood"] = Color(0.49, 0.32, 0.19)
			pal["cabin_upper"] = Color(0.88, 0.86, 0.80)
			pal["awning"] = Color(0.13, 0.44, 0.44)
			pal["net_main"] = Color(0.17, 0.35, 0.21)
			pal["net_fold"] = Color(0.11, 0.25, 0.15)
			pal["tarp_blue"] = Color(0.18, 0.38, 0.62)
		3:
			# PY-936 (Phu Yen): Deep jade-teal hull, orange-red + cream sheer, dark walnut cabin, slate-blue awning
			pal["hull_main"] = Color(0.12, 0.40, 0.46)
			pal["trim_red"] = Color(0.76, 0.21, 0.13)
			pal["rub_rail"] = Color(0.14, 0.22, 0.34)
			pal["cabin_wood"] = Color(0.42, 0.26, 0.15)
			pal["cabin_upper"] = Color(0.87, 0.84, 0.74)
			pal["awning"] = Color(0.20, 0.34, 0.48)
			pal["net_main"] = Color(0.13, 0.31, 0.29)
			pal["net_fold"] = Color(0.08, 0.22, 0.20)
			pal["tarp_blue"] = Color(0.72, 0.38, 0.14)
	return pal


## Creates a complete 24m Vietnamese offshore wooden fishing vessel (Bow = -Z, Stern = +Z, Waterline = 0.0).
## Uses cached ArrayMeshes (strictly 3 Draw Calls, cast_shadow = OFF, visibility_range_end = 420m).
static func create_fishing_boat(reg_code: String = "QNg-918", variant_idx: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "FishingBoatModel_%s" % reg_code.replace("-", "")
	root.set_meta("no_batch", true)

	# DC 1: Cached Hull + Deck + Wooden Cabin + Awning + Mast/Derrick + 2 Lifebuoys + Coiled Nets
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "HullAndDeckMesh"
	hull_mi.mesh = _get_or_build_hull_mesh(variant_idx)
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = VISIBILITY_RANGE_END
	hull_mi.visibility_range_end_margin = VISIBILITY_RANGE_END * 0.12
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(hull_mi)

	# DC 2: Cached Port/Starboard Conformal Bow Markings + Transom Nameplate
	var mark_mi := MeshInstance3D.new()
	mark_mi.name = "HullMarkingsMesh"
	mark_mi.mesh = _get_or_build_markings_mesh(reg_code)
	mark_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark_mi.visibility_range_end = 260.0
	mark_mi.visibility_range_end_margin = 32.0
	mark_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(mark_mi)

	# DC 3: Waving Vietnam National Flag mounted at stern of cabin roof flagpole (z = +6.45, trails aft to +Z)
	var flag_w := 1.65
	var flag_h := 1.10
	var flag_pos := Vector3(0.0, 6.86, 6.45 + flag_w * 0.5)
	var flag_mi: MeshInstance3D = null
	if _cached_flag_mesh == null:
		flag_mi = WorldBuilderUtils.add_vietnam_flag(root, flag_pos, flag_w, flag_h, false)
		_cached_flag_mesh = flag_mi.mesh
	else:
		flag_mi = MeshInstance3D.new()
		flag_mi.mesh = _cached_flag_mesh
		flag_mi.position = flag_pos
		flag_mi.extra_cull_margin = maxf(flag_w, flag_h) * 0.5
		flag_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(flag_mi)
	flag_mi.name = "VietnamFlag"
	# Rotate -PI/2 around Y so hoist edge (local x = -flag_w*0.5) anchors cleanly on flagpole at z=6.45
	# and fly edge (local x = +flag_w*0.5) streams aft toward stern (+Z).
	flag_mi.rotation.y = -PI * 0.5
	flag_mi.visibility_range_end = VISIBILITY_RANGE_END
	flag_mi.visibility_range_end_margin = VISIBILITY_RANGE_END * 0.12
	flag_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

	return root


# ==============================================================================
# SURFACE TOOL GEOMETRY PRIMITIVES (All CW outward-facing)
# ==============================================================================

static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_quad_outward(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	col: Color,
	outward_hint: Vector3
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	if n.dot(outward_hint) >= 0.0:
		_st_quad(st, p0, p1, p2, p3, col)
	else:
		_st_quad(st, p0, p3, p2, p1, col)


static func _st_quad_uv(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_box(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	col: Color,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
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
	segs: int = 8,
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


static func _st_spar(st: SurfaceTool, a: Vector3, b_pt: Vector3, r_a: float, r_b: float, col: Color, segs: int = 6, cap_ends: bool = true) -> void:
	var diff := b_pt - a
	var length := diff.length()
	if length < 0.01:
		return
	var dir := diff / length
	var up_ref := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_ax := up_ref.cross(dir).normalized()
	var z_ax := dir.cross(x_ax).normalized()
	var basis := Basis(x_ax, dir, z_ax)
	var mid := (a + b_pt) * 0.5
	var y0 := -length * 0.5
	var y1 := length * 0.5
	var c_bot := a
	var c_top := b_pt
	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p_b0 := mid + basis * Vector3(cos(a0) * r_a, y0, sin(a0) * r_a)
		var p_b1 := mid + basis * Vector3(cos(a1) * r_a, y0, sin(a1) * r_a)
		var p_t0 := mid + basis * Vector3(cos(a0) * r_b, y1, sin(a0) * r_b)
		var p_t1 := mid + basis * Vector3(cos(a1) * r_b, y1, sin(a1) * r_b)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if cap_ends and r_b > 0.002:
			st.set_color(col); st.set_normal(dir); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(dir); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(dir); st.add_vertex(p_t1)
		if cap_ends and r_a > 0.002:
			st.set_color(col); st.set_normal(-dir); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(-dir); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(-dir); st.add_vertex(p_b0)


static func _st_dome(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, lon_segs: int = 8, lat_segs: int = 4) -> void:
	for li in range(lat_segs):
		var th0 := lerpf(0.0, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(0.0, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			var hint := ((p00 + p10 + p01 + p11) * 0.25 - center).normalized()
			if li < lat_segs - 1:
				_st_quad_outward(st, p10, p11, p01, p00, col, hint)
			else:
				var apex := center + Vector3(0.0, radii.y, 0.0)
				var n := (apex - p10).cross(p00 - p10)
				if n.dot(hint) >= 0.0:
					n = n.normalized()
					st.set_color(col); st.set_normal(n); st.add_vertex(p10)
					st.set_color(col); st.set_normal(n); st.add_vertex(p00)
					st.set_color(col); st.set_normal(n); st.add_vertex(apex)
				else:
					n = (-n).normalized()
					st.set_color(col); st.set_normal(n); st.add_vertex(p10)
					st.set_color(col); st.set_normal(n); st.add_vertex(apex)
					st.set_color(col); st.set_normal(n); st.add_vertex(p00)


static func _st_lifebuoy_torus(
	st: SurfaceTool,
	center: Vector3,
	major_r: float,
	minor_r: float,
	col_orange: Color,
	col_white: Color,
	rot_euler: Vector3,
	major_segs: int = 12,
	minor_segs: int = 6
) -> void:
	var b := Basis.from_euler(rot_euler)
	for i in range(major_segs):
		var t0 := (float(i) / float(major_segs)) * TAU
		var t1 := (float(i + 1) / float(major_segs)) * TAU
		var ct0 := cos(t0); var st0 := sin(t0)
		var ct1 := cos(t1); var st1 := sin(t1)
		# 4 crisp white reflective safety bands around the orange lifebuoy ring
		var col := col_white if (i % 3 == 0) else col_orange
		var ring_c0 := center + b * Vector3(major_r * ct0, major_r * st0, 0.0)
		var ring_c1 := center + b * Vector3(major_r * ct1, major_r * st1, 0.0)
		for j in range(minor_segs):
			var p0_ang := (float(j) / float(minor_segs)) * TAU
			var p1_ang := (float(j + 1) / float(minor_segs)) * TAU
			var cp0 := cos(p0_ang); var sp0 := sin(p0_ang)
			var cp1 := cos(p1_ang); var sp1 := sin(p1_ang)
			var v00 := center + b * Vector3((major_r + minor_r * cp0) * ct0, (major_r + minor_r * cp0) * st0, minor_r * sp0)
			var v10 := center + b * Vector3((major_r + minor_r * cp0) * ct1, (major_r + minor_r * cp0) * st1, minor_r * sp0)
			var v11 := center + b * Vector3((major_r + minor_r * cp1) * ct1, (major_r + minor_r * cp1) * st1, minor_r * sp1)
			var v01 := center + b * Vector3((major_r + minor_r * cp1) * ct0, (major_r + minor_r * cp1) * st0, minor_r * sp1)
			var q_mid := (v00 + v10 + v11 + v01) * 0.25
			var tube_mid := (ring_c0 + ring_c1) * 0.5
			_st_quad_outward(st, v00, v10, v11, v01, col, (q_mid - tube_mid).normalized())


# ==============================================================================
# 1. CACHED MAIN WOODEN HULL, CABIN, MAST/DERRICK, LIFEBUOYS & NETS (1 DC!)
# ==============================================================================

static func _get_or_build_hull_mesh(variant_idx: int) -> ArrayMesh:
	var key := posmod(variant_idx, 4)
	if _cached_hull_meshes.has(key):
		return _cached_hull_meshes[key] as ArrayMesh

	var pal := _get_variant_palette(key)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_lofted_wooden_hull(st, pal)
	_build_deck_hatches_and_bitts(st, pal)
	_build_wooden_wheelhouse_cabin(st, pal)
	_build_mast_and_net_derrick(st, pal)
	_build_coiled_nets_and_deck_gear(st, pal)

	var mesh := st.commit()
	mesh.surface_set_material(0, _get_hull_mat())
	_cached_hull_meshes[key] = mesh
	return mesh


static func _build_lofted_wooden_hull(st: SurfaceTool, pal: Dictionary) -> void:
	var c_main: Color = pal["hull_main"]
	var c_low: Color = pal["hull_lower"]
	var c_boot: Color = pal["boot_top"]
	var c_red: Color = pal["trim_red"]
	var c_white: Color = pal["trim_white"]
	var c_rub: Color = pal["rub_rail"]
	var c_deck: Color = pal["deck_wood"]
	var c_bulwark_in: Color = c_white.lerp(c_deck, 0.22)
	var c_steel_dk: Color = pal["steel_dark"]

	var n_st := HULL_STATIONS.size()
	for i in range(n_st - 1):
		var a: Array = HULL_STATIONS[i]
		var b: Array = HULL_STATIONS[i + 1]
		var za: float = float(a[0]); var zb: float = float(b[0])
		var wba: float = float(a[1]); var wbb: float = float(b[1])
		var wwa: float = float(a[2]); var wwb: float = float(b[2])
		var wga: float = float(a[3]); var wgb: float = float(b[3])
		var yka: float = float(a[4]); var ykb: float = float(b[4])
		var yba: float = float(a[5]); var ybb: float = float(b[5])
		var ywa: float = float(a[6]); var ywb: float = float(b[6])
		var yda: float = float(a[7]); var ydb: float = float(b[7])
		var yga: float = float(a[8]); var ygb: float = float(b[8])

		# Vertical topside color split fractions along y_wl -> y_gun:
		# [0.00..0.14] dark boot-top, [0.14..0.74] main blue/teal hull,
		# [0.74..0.87] crisp white sheer band, [0.87..1.00] red gunwale bulwark
		var y_bt_a := lerpf(ywa, yga, 0.14); var y_bt_b := lerpf(ywb, ygb, 0.14)
		var w_bt_a := lerpf(wwa, wga, 0.14); var w_bt_b := lerpf(wwb, wgb, 0.14)
		var y_wh_a := lerpf(ywa, yga, 0.74); var y_wh_b := lerpf(ywb, ygb, 0.74)
		var w_wh_a := lerpf(wwa, wga, 0.74); var w_wh_b := lerpf(wwb, wgb, 0.74)
		var y_rd_a := lerpf(ywa, yga, 0.87); var y_rd_b := lerpf(ywb, ygb, 0.87)
		var w_rd_a := lerpf(wwa, wga, 0.87); var w_rd_b := lerpf(wwb, wgb, 0.87)

		# Inner gunwale cap thickness (0.16m timber bulwark rail, narrowed cleanly at bow tip)
		var cap_t_a := minf(0.16, wga * 0.45)
		var cap_t_b := minf(0.16, wgb * 0.45)
		var wia := maxf(wga - cap_t_a, 0.02)
		var wib := maxf(wgb - cap_t_b, 0.02)

		var ka := Vector3(0.0, yka, za); var kb := Vector3(0.0, ykb, zb)

		# Outer Starboard (+X) & Port (-X) bands
		var bands_a := [
			[0.0, yka], [wba, yba], [wwa, ywa],
			[w_bt_a, y_bt_a], [w_wh_a, y_wh_a], [w_rd_a, y_rd_a], [wga, yga]
		]
		var bands_b := [
			[0.0, ykb], [wbb, ybb], [wwb, ywb],
			[w_bt_b, y_bt_b], [w_wh_b, y_wh_b], [w_rd_b, y_rd_b], [wgb, ygb]
		]
		var band_cols: Array[Color] = [c_low, c_low, c_boot, c_main, c_white, c_red]

		for bi in range(band_cols.size()):
			var col_b: Color = band_cols[bi]
			# Subtle traditional red bow prow flash right on the foremost segment
			if i == 0 and bi == 3:
				col_b = c_red
			var lo_xa: float = float(bands_a[bi][0]); var lo_ya: float = float(bands_a[bi][1])
			var hi_xa: float = float(bands_a[bi + 1][0]); var hi_ya: float = float(bands_a[bi + 1][1])
			var lo_xb: float = float(bands_b[bi][0]); var lo_yb: float = float(bands_b[bi][1])
			var hi_xb: float = float(bands_b[bi + 1][0]); var hi_yb: float = float(bands_b[bi + 1][1])

			# Starboard (+X outward): TL=hi_b, TR=hi_a, BR=lo_a, BL=lo_b
			_st_quad(
				st,
				Vector3(hi_xb, hi_yb, zb), Vector3(hi_xa, hi_ya, za),
				Vector3(lo_xa, lo_ya, za), Vector3(lo_xb, lo_yb, zb),
				col_b
			)
			# Port (-X outward): TL=hi_a, TR=hi_b, BR=lo_b, BL=lo_a
			_st_quad(
				st,
				Vector3(-hi_xa, hi_ya, za), Vector3(-hi_xb, hi_yb, zb),
				Vector3(-lo_xb, lo_yb, zb), Vector3(-lo_xa, lo_ya, za),
				col_b
			)

		# Gunwale top timber cap rail (+Y outward)
		_st_quad(
			st,
			Vector3(wia, yga, za), Vector3(wga, yga, za),
			Vector3(wgb, ygb, zb), Vector3(wib, ygb, zb),
			c_rub
		)
		_st_quad(
			st,
			Vector3(-wga, yga, za), Vector3(-wia, yga, za),
			Vector3(-wib, ygb, zb), Vector3(-wgb, ygb, zb),
			c_rub
		)

		# Inner bulwark walls facing inward toward deck
		var y_in_a := minf(yda, yga - 0.05)
		var y_in_b := minf(ydb, ygb - 0.05)
		# Starboard inner (-X facing)
		_st_quad(
			st,
			Vector3(wia, yga, za), Vector3(wib, ygb, zb),
			Vector3(wib, y_in_b, zb), Vector3(wia, y_in_a, za),
			c_bulwark_in
		)
		# Port inner (+X facing)
		_st_quad(
			st,
			Vector3(-wib, ygb, zb), Vector3(-wia, yga, za),
			Vector3(-wia, y_in_a, za), Vector3(-wib, y_in_b, zb),
			c_bulwark_in
		)

		# Main planked wooden deck (+Y facing)
		_st_quad(
			st,
			Vector3(-wia, yda, za), Vector3(wia, yda, za),
			Vector3(wib, ydb, zb), Vector3(-wib, ydb, zb),
			c_deck
		)

		# External continuous wooden rub-strake molding along sheer white/blue junction (3 outward faces, 0 seam cracks!)
		if i >= 1 and i <= n_st - 2:
			var r_out := 0.055
			var r_hh := 0.048
			# Starboard (+X) outer face + top bevel + bottom bevel
			var sa_o_hi := Vector3(w_wh_a + r_out, y_wh_a + r_hh, za)
			var sa_o_lo := Vector3(w_wh_a + r_out, y_wh_a - r_hh, za)
			var sb_o_hi := Vector3(w_wh_b + r_out, y_wh_b + r_hh, zb)
			var sb_o_lo := Vector3(w_wh_b + r_out, y_wh_b - r_hh, zb)
			var sa_i_hi := Vector3(w_wh_a - 0.01,  y_wh_a + r_hh, za)
			var sb_i_hi := Vector3(w_wh_b - 0.01,  y_wh_b + r_hh, zb)
			_st_quad(st, sb_o_hi, sa_o_hi, sa_o_lo, sb_o_lo, c_rub)
			_st_quad(st, sa_i_hi, sa_o_hi, sb_o_hi, sb_i_hi, c_rub)
			# Port (-X) outer face + top bevel
			var pa_o_hi := Vector3(-(w_wh_a + r_out), y_wh_a + r_hh, za)
			var pa_o_lo := Vector3(-(w_wh_a + r_out), y_wh_a - r_hh, za)
			var pb_o_hi := Vector3(-(w_wh_b + r_out), y_wh_b + r_hh, zb)
			var pb_o_lo := Vector3(-(w_wh_b + r_out), y_wh_b - r_hh, zb)
			var pa_i_hi := Vector3(-(w_wh_a - 0.01),  y_wh_a + r_hh, za)
			var pb_i_hi := Vector3(-(w_wh_b - 0.01),  y_wh_b + r_hh, zb)
			_st_quad(st, pa_o_hi, pb_o_hi, pb_o_lo, pa_o_lo, c_rub)
			_st_quad(st, pa_o_hi, pa_i_hi, pb_i_hi, pb_o_hi, c_rub)

	# Single continuous underwater keel bar (replaces 10 segmented boxes -> saves 108 tris!)
	_st_box(st, Vector3(0.0, -0.96, 0.25), Vector3(0.24, 0.20, 19.8), c_low)

	# Closed wooden stern transom (+Z outward at z = +12.00)
	var st_end: Array = HULL_STATIONS[n_st - 1]
	var zt: float = float(st_end[0])
	var wbt: float = float(st_end[1])
	var wwt: float = float(st_end[2])
	var wgt: float = float(st_end[3])
	var ykt: float = float(st_end[4])
	var ybt: float = float(st_end[5])
	var ywt: float = float(st_end[6])
	var ydt: float = float(st_end[7])
	var ygt: float = float(st_end[8])
	var y_wh_t := lerpf(ywt, ygt, 0.74)
	var w_wh_t := lerpf(wwt, wgt, 0.74)
	var y_rd_t := lerpf(ywt, ygt, 0.87)
	var w_rd_t := lerpf(wwt, wgt, 0.87)
	# Transom lower red-oxide & main blue/teal & white/red trim
	_st_quad(st, Vector3(-wbt, ybt, zt), Vector3(wbt, ybt, zt), Vector3(0.0, ykt, zt), Vector3(-0.01, ykt, zt), c_low)
	_st_quad(st, Vector3(-wwt, ywt, zt), Vector3(wwt, ywt, zt), Vector3(wbt, ybt, zt), Vector3(-wbt, ybt, zt), c_low)
	_st_quad(st, Vector3(-w_wh_t, y_wh_t, zt), Vector3(w_wh_t, y_wh_t, zt), Vector3(wwt, ywt, zt), Vector3(-wwt, ywt, zt), c_main)
	_st_quad(st, Vector3(-w_rd_t, y_rd_t, zt), Vector3(w_rd_t, y_rd_t, zt), Vector3(w_wh_t, y_wh_t, zt), Vector3(-w_wh_t, y_wh_t, zt), c_white)
	_st_quad(st, Vector3(-wgt, ygt, zt), Vector3(wgt, ygt, zt), Vector3(w_rd_t, y_rd_t, zt), Vector3(-w_rd_t, y_rd_t, zt), c_red)
	# Inner transom face (-Z facing) & stern cap rail
	var wit := wgt - 0.16
	_st_quad(st, Vector3(wit, ygt, zt - 0.16), Vector3(-wit, ygt, zt - 0.16), Vector3(-wit, ydt, zt - 0.16), Vector3(wit, ydt, zt - 0.16), c_bulwark_in)
	_st_quad(st, Vector3(-wgt, ygt, zt - 0.16), Vector3(wgt, ygt, zt - 0.16), Vector3(wgt, ygt, zt), Vector3(-wgt, ygt, zt), c_rub)

	# Raked wooden bow stempost + prow cap keeping exact 24.0m overall bow length (z >= -12.00)
	_st_box(st, Vector3(0.0, 2.38, -11.76), Vector3(0.24, 2.40, 0.26), c_rub, Vector3(-0.14, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 3.60, -11.84), Vector3(0.24, 0.36, 0.24), c_red)
	_st_box(st, Vector3(0.0, 3.82, -11.84), Vector3(0.18, 0.12, 0.18), c_white)

	# Underwater stern rudder blade + bronze propeller hub
	_st_box(st, Vector3(0.0, -0.35, 11.55), Vector3(0.14, 1.02, 0.80), c_low)
	_st_cyl(st, Vector3(0.0, -0.45, 10.85), 0.14, 0.10, 0.38, Color(0.74, 0.58, 0.20), 6, Vector3(PI * 0.5, 0.0, 0.0))

	# 4 rubber tire side fenders hung neatly along midships (2 Port + 2 Starboard, strictly <= 3.01m half-width)
	for sx: float in [-1.0, 1.0]:
		for fz: float in [-3.1, 3.8]:
			_st_cyl(st, Vector3(sx * 2.94, 2.02, fz), 0.23, 0.23, 0.14, pal["tire_black"], 6, Vector3(0.0, 0.0, PI * 0.5))
			_st_box(st, Vector3(sx * 2.93, 2.38, fz), Vector3(0.04, 0.48, 0.05), c_steel_dk)


static func _build_deck_hatches_and_bitts(st: SurfaceTool, pal: Dictionary) -> void:
	var c_wood_dk: Color = pal["deck_dark"]
	var c_deck: Color = pal["deck_wood"]
	var c_tarp: Color = pal["tarp_blue"]
	var c_steel: Color = pal["steel"]
	var c_steel_dk: Color = pal["steel_dark"]
	var c_white: Color = pal["trim_white"]
	var c_red: Color = pal["trim_red"]

	# 8 Wooden/Steel Mooring Bitts aligned directly at FishingLockAndTown cleat coordinates!
	var bitt_coords: Array[Array] = [
		[2.64, 2.95, -9.50],
		[2.92, 2.68, -5.50],
		[2.92, 2.72,  5.50],
		[2.54, 3.10,  9.50],
	]
	for bc: Array in bitt_coords:
		var bx: float = float(bc[0])
		var by: float = float(bc[1])
		var bz: float = float(bc[2])
		for sx: float in [-1.0, 1.0]:
			_st_box(st, Vector3(sx * bx, by + 0.14, bz), Vector3(0.18, 0.34, 0.30), c_wood_dk)

	# Forward Anchor Windlass Winch & Chain Locker on bow deck (z = -9.0)
	_st_box(st, Vector3(0.0, 2.74, -9.15), Vector3(1.10, 0.36, 0.72), c_wood_dk)
	_st_cyl(st, Vector3(0.0, 3.04, -9.15), 0.20, 0.20, 0.96, c_steel, 6, Vector3(0.0, 0.0, PI * 0.5))
	# Bow anchor stowed at starboard bow hawse
	_st_box(st, Vector3(1.42, 2.45, -10.55), Vector3(0.14, 0.78, 0.16), c_steel_dk, Vector3(0.15, 0.45, 0.20))
	_st_box(st, Vector3(1.48, 2.12, -10.60), Vector3(0.54, 0.14, 0.22), c_steel_dk, Vector3(0.15, 0.45, 0.20))

	# 2 Insulated Refrigerated Fish-Hold Hatches on foredeck (z = -6.85 and z = -4.25)
	for hz: float in [-6.85, -4.25]:
		var hw := 2.30 if hz < -5.5 else 2.70
		_st_box(st, Vector3(0.0, 2.66, hz), Vector3(hw, 0.34, 1.92), c_wood_dk)
		_st_box(st, Vector3(0.0, 2.86, hz), Vector3(hw + 0.12, 0.10, 2.02), c_tarp)
		_st_box(st, Vector3(0.0, 2.93, hz), Vector3(0.14, 0.06, 2.04), c_deck)

	# Forward bow deck step & timber breakwater coaming
	_st_box(st, Vector3(0.0, 2.74, -10.25), Vector3(2.20, 0.30, 0.18), c_white)
	_st_box(st, Vector3(0.0, 2.92, -10.25), Vector3(2.24, 0.09, 0.20), c_red)


static func _build_wooden_wheelhouse_cabin(st: SurfaceTool, pal: Dictionary) -> void:
	# Cabin spans z in [+0.20 .. +6.45], width 3.16m (|x| <= 1.58m),
	# leaving 1.42m wide Port & Starboard side walkways 100% clear of all 4 boarding gangways!
	var c_wood: Color = pal["cabin_wood"]
	var c_upper: Color = pal["cabin_upper"]
	var c_awning: Color = pal["awning"]
	var c_glass: Color = pal["glass"]
	var c_red: Color = pal["trim_red"]
	var c_white: Color = pal["trim_white"]
	var c_steel: Color = pal["steel"]
	var c_steel_dk: Color = pal["steel_dark"]
	var c_orange: Color = pal["float_orange"]

	# 1. Main Wooden Cabin Body (Lower varnished hardwood + upper cream-white bridge house)
	# Deck at cabin is Y = 2.48..2.54
	_st_box(st, Vector3(0.0, 3.04, 3.30), Vector3(3.12, 1.12, 6.20), c_wood)
	_st_box(st, Vector3(0.0, 4.10, 3.35), Vector3(3.04, 1.04, 6.08), c_upper)
	# Crisp horizontal red & cream waist molding around cabin
	_st_box(st, Vector3(0.0, 3.60, 3.32), Vector3(3.22, 0.12, 6.28), c_red)
	# 4 Wooden corner pilasters
	for sx: float in [-1.54, 1.54]:
		for cz: float in [0.25, 6.38]:
			_st_box(st, Vector3(sx, 3.55, cz), Vector3(0.14, 2.12, 0.14), c_wood)

	# 2. Forward Raked Wheelhouse Windshield + Eyebrow Sun Visor (z = +0.20..+0.30)
	_st_box(st, Vector3(0.0, 4.12, 0.28), Vector3(2.74, 0.74, 0.08), c_glass, Vector3(-0.14, 0.0, 0.0))
	# Crisp wooden window mullions dividing 3 wide bridge panes
	for mx: float in [-0.90, 0.0, 0.90]:
		_st_box(st, Vector3(mx, 4.12, 0.25), Vector3(0.08, 0.78, 0.10), c_wood, Vector3(-0.14, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 3.74, 0.20), Vector3(2.86, 0.10, 0.16), c_wood)
	# Forward tilted bridge sun visor
	_st_box(st, Vector3(0.0, 4.58, -0.08), Vector3(3.16, 0.08, 0.68), c_awning, Vector3(0.24, 0.0, 0.0))

	# 3. Port & Starboard Glazed Cabin Windows (2 wide framed windows per side)
	for sx: float in [-1.0, 1.0]:
		for wz: float in [1.75, 4.45]:
			_st_box(st, Vector3(sx * 1.54, 4.10, wz), Vector3(0.08, 0.68, 1.75), c_wood)
			_st_box(st, Vector3(sx * 1.56, 4.10, wz), Vector3(0.06, 0.54, 1.58), c_glass)

	# 4. Aft Cabin Bulkhead Door & Rear Window (z = +6.40)
	_st_box(st, Vector3(-0.62, 3.44, 6.42), Vector3(0.84, 1.82, 0.10), c_wood)
	_st_box(st, Vector3(-0.62, 3.96, 6.45), Vector3(0.56, 0.54, 0.06), c_glass)
	_st_box(st, Vector3( 0.68, 4.08, 6.42), Vector3(1.10, 0.64, 0.08), c_wood)
	_st_box(st, Vector3( 0.68, 4.08, 6.45), Vector3(0.94, 0.50, 0.06), c_glass)

	# 5. Overhead Wooden / Corrugated Sun Awning ("Mui Che") extending over aft working deck (z = -0.35..+7.75)
	_st_box(st, Vector3(0.0, 4.66, 3.70), Vector3(3.56, 0.12, 8.15), c_awning)
	_st_box(st, Vector3(0.0, 4.74, 3.70), Vector3(3.64, 0.07, 8.22), c_white)
	# Twin aft awning support stanchions down to aft deck
	for sx: float in [-1.52, 1.52]:
		_st_cyl(st, Vector3(sx, 3.60, 7.45), 0.055, 0.055, 2.16, c_steel, 6)
	# Aft awning tie beam
	_st_box(st, Vector3(0.0, 4.54, 7.45), Vector3(3.16, 0.10, 0.10), c_wood)

	# 6. Cabin Roof Marine Equipment (Radome, Solar Panel, Diesel Exhaust Stack, Work Lamps)
	# Compact marine radar dome
	_st_cyl(st, Vector3(0.0, 4.95, 1.25), 0.14, 0.12, 0.34, c_steel, 6)
	_st_dome(st, Vector3(0.0, 5.08, 1.25), Vector3(0.46, 0.28, 0.46), c_white, 8, 3)
	# Rooftop solar panel powering cabin radio & navigation
	_st_box(st, Vector3(0.0, 4.85, 3.35), Vector3(1.70, 0.07, 1.18), Color(0.12, 0.20, 0.36))
	# Marine diesel exhaust stack behind wheelhouse roof
	_st_cyl(st, Vector3(0.58, 5.42, 5.45), 0.12, 0.11, 1.38, c_steel_dk, 6)
	_st_cyl(st, Vector3(0.58, 6.14, 5.52), 0.11, 0.10, 0.26, c_steel_dk, 6, Vector3(0.55, 0.0, 0.0))
	# Pair of forward roof work-lamp housings (matte emissive-off look, 0 dynamic lights!)
	for sx: float in [-1.10, 1.10]:
		_st_box(st, Vector3(sx, 4.92, 0.20), Vector3(0.24, 0.18, 0.18), c_steel_dk)
	# Port red & Starboard green side-light boxes on bridge wings (0 dynamic lights!)
	_st_box(st, Vector3(-1.62, 4.52, 0.75), Vector3(0.12, 0.16, 0.20), Color(0.86, 0.16, 0.14))
	_st_box(st, Vector3( 1.62, 4.52, 0.75), Vector3(0.12, 0.16, 0.20), Color(0.14, 0.78, 0.30))

	# 7. TWO Rescue-Orange Lifebuoy Rings ("2 phao tron cam") mounted on Port & Starboard cabin sides!
	for sx: float in [-1.0, 1.0]:
		_st_lifebuoy_torus(
			st,
			Vector3(sx * 1.67, 3.24, 3.40),
			0.34, 0.095,
			c_orange, c_white,
			Vector3(0.0, PI * 0.5, 0.0),
			12, 5
		)


static func _build_mast_and_net_derrick(st: SurfaceTool, pal: Dictionary) -> void:
	var c_mast: Color = pal["mast_wood"]
	var c_steel: Color = pal["steel"]
	var c_steel_dk: Color = pal["steel_dark"]
	var c_white: Color = pal["trim_white"]
	var c_red: Color = pal["trim_red"]

	# 1. Forward Main Wooden Mast (z = -2.15, rising from deck Y = 2.48 to Y = 9.10m)
	_st_cyl(st, Vector3(0.0, 5.75, -2.15), 0.18, 0.10, 6.65, c_mast, 8)
	# Steel base shoe + collar band + crosstree yardarm spreader bar (Y = 7.25m, span 3.4m)
	_st_cyl(st, Vector3(0.0, 2.72, -2.15), 0.24, 0.22, 0.48, c_steel_dk, 6)
	_st_cyl(st, Vector3(0.0, 7.25, -2.15), 0.065, 0.065, 3.40, c_mast, 6, Vector3(0.0, 0.0, PI * 0.5))
	_st_box(st, Vector3(0.0, 7.55, -2.28), Vector3(0.18, 0.22, 0.18), c_white)
	# Slender top VHF antenna whip
	_st_cyl(st, Vector3(0.0, 9.55, -2.15), 0.025, 0.015, 0.95, c_steel, 4)

	# 2. Heavy Angled Net Derrick / Crane Boom ("Can Cau Luoi") pivoted at mast base reaching forward
	var boom_base := Vector3(0.0, 3.25, -2.35)
	var boom_tip := Vector3(0.0, 6.55, -7.65)
	_st_box(st, Vector3(0.0, 3.25, -2.32), Vector3(0.32, 0.34, 0.30), c_steel_dk) # Gooseneck pivot
	_st_spar(st, boom_base, boom_tip, 0.12, 0.085, c_mast, 6, true)
	# Pulley sheave block at boom tip + topping lift cable to masthead + hanging hoist hook cable
	_st_box(st, boom_tip + Vector3(0.0, -0.14, 0.0), Vector3(0.18, 0.28, 0.22), c_steel_dk)
	_st_spar(st, Vector3(0.0, 8.55, -2.20), boom_tip, 0.026, 0.026, c_steel_dk, 4, false)
	_st_spar(st, boom_tip + Vector3(0.0, -0.24, 0.0), Vector3(0.0, 4.15, -7.65), 0.024, 0.024, c_steel_dk, 4, false)
	_st_box(st, Vector3(0.0, 4.02, -7.65), Vector3(0.20, 0.26, 0.18), c_red) # Weighted hook block

	# Twin port/starboard shrouds & bow forestay rigging cables
	_st_spar(st, Vector3(0.0, 8.45, -2.15), Vector3(-2.78, 2.68, -2.65), 0.024, 0.024, c_steel_dk, 4, false)
	_st_spar(st, Vector3(0.0, 8.45, -2.15), Vector3( 2.78, 2.68, -2.65), 0.024, 0.024, c_steel_dk, 4, false)
	_st_spar(st, Vector3(0.0, 8.75, -2.15), Vector3( 0.00, 3.55, -11.75), 0.026, 0.026, c_steel_dk, 4, false)

	# 3. Aft Cabin Roof Flagpole Staff (at z = +6.45, Y = 4.72..7.55) holding Vietnam National Flag!
	_st_cyl(st, Vector3(0.0, 6.14, 6.45), 0.048, 0.036, 2.84, c_steel, 6)
	_st_box(st, Vector3(0.0, 7.58, 6.45), Vector3(0.10, 0.10, 0.10), pal["float_yellow"])


static func _build_coiled_nets_and_deck_gear(st: SurfaceTool, pal: Dictionary) -> void:
	var c_net: Color = pal["net_main"]
	var c_net_dk: Color = pal["net_fold"]
	var c_orange: Color = pal["float_orange"]
	var c_yellow: Color = pal["float_yellow"]
	var c_tarp: Color = pal["tarp_blue"]
	var c_steel: Color = pal["steel"]
	var c_wood_dk: Color = pal["deck_dark"]
	var c_white: Color = pal["trim_white"]

	# 1. Bulky Coiled Purse-Seine Fishing Net Mound ("Luoi Cuon") across aft working deck (z = +8.1..+10.5)
	var net_y0 := 2.60
	var net_z_stations: Array[Array] = [
		# [z, half_w, top_h]
		[ 8.05, 1.55, 0.42],
		[ 8.65, 1.98, 0.96],
		[ 9.30, 2.08, 1.12],
		[ 9.95, 1.92, 0.94],
		[10.55, 1.48, 0.45],
	]
	const ARCH_SEGS := 6
	for si in range(net_z_stations.size() - 1):
		var a: Array = net_z_stations[si]
		var b: Array = net_z_stations[si + 1]
		var za: float = float(a[0]); var zb: float = float(b[0])
		var wa: float = float(a[1]); var wb: float = float(b[1])
		var ha: float = float(a[2]); var hb: float = float(b[2])
		for ai in range(ARCH_SEGS):
			var f0 := float(ai) / float(ARCH_SEGS)
			var f1 := float(ai + 1) / float(ARCH_SEGS)
			var ang0 := f0 * PI
			var ang1 := f1 * PI
			# Slight woven fold undulation across net pile
			var ripple0 := 1.0 + 0.05 * sin(float(ai) * 2.4 + float(si) * 1.7)
			var ripple1 := 1.0 + 0.05 * sin(float(ai + 1) * 2.4 + float(si) * 1.7)
			var p00 := Vector3(-cos(ang0) * wa, net_y0 + sin(ang0) * ha * ripple0, za)
			var p10 := Vector3(-cos(ang1) * wa, net_y0 + sin(ang1) * ha * ripple1, za)
			var p11 := Vector3(-cos(ang1) * wb, net_y0 + sin(ang1) * hb * ripple1, zb)
			var p01 := Vector3(-cos(ang0) * wb, net_y0 + sin(ang0) * hb * ripple0, zb)
			var col_f := c_net if ((si + ai) % 2 == 0) else c_net_dk
			var hint := Vector3(-cos((ang0 + ang1) * 0.5), sin((ang0 + ang1) * 0.5) + 0.3, 0.0).normalized()
			_st_quad_outward(st, p00, p10, p11, p01, col_f, hint)

	# Close front & rear faces of net mound
	for end_idx: int in [0, net_z_stations.size() - 1]:
		var e: Array = net_z_stations[end_idx]
		var ze: float = float(e[0])
		var we: float = float(e[1])
		var he: float = float(e[2])
		var norm_z := Vector3(0.0, 0.0, -1.0 if end_idx == 0 else 1.0)
		var center_e := Vector3(0.0, net_y0 + he * 0.35, ze)
		for ai in range(ARCH_SEGS):
			var ang0 := (float(ai) / float(ARCH_SEGS)) * PI
			var ang1 := (float(ai + 1) / float(ARCH_SEGS)) * PI
			var q0 := Vector3(-cos(ang0) * we, net_y0 + sin(ang0) * he, ze)
			var q1 := Vector3(-cos(ang1) * we, net_y0 + sin(ang1) * he, ze)
			var n_t := (q1 - center_e).cross(q0 - center_e)
			if n_t.dot(norm_z) >= 0.0:
				st.set_color(c_net_dk); st.set_normal(norm_z); st.add_vertex(center_e)
				st.set_color(c_net_dk); st.set_normal(norm_z); st.add_vertex(q0)
				st.set_color(c_net_dk); st.set_normal(norm_z); st.add_vertex(q1)
			else:
				st.set_color(c_net_dk); st.set_normal(norm_z); st.add_vertex(center_e)
				st.set_color(c_net_dk); st.set_normal(norm_z); st.add_vertex(q1)
				st.set_color(c_net_dk); st.set_normal(norm_z); st.add_vertex(q0)

	# String of 7 bright orange & yellow fishing net floats draped over the coiled net mound
	for fi in range(7):
		var u := (float(fi) / 6.0) * 2.0 - 1.0 # -1..+1 across width
		var fx := u * 1.62
		var fy := net_y0 + 1.15 * sqrt(maxf(0.08, 1.0 - u * u * 0.82))
		var fz := 9.25 + sin(u * 2.4) * 0.42
		var f_col := c_orange if (fi % 2 == 0) else c_yellow
		_st_cyl(st, Vector3(fx, fy, fz), 0.11, 0.11, 0.26, f_col, 5, Vector3(0.0, u * 0.35, PI * 0.5))

	# Stern mechanical net-hauling roller drum + mounting brackets (z = +11.15)
	_st_cyl(st, Vector3(0.0, 3.06, 11.15), 0.20, 0.20, 3.30, c_steel, 6, Vector3(0.0, 0.0, PI * 0.5))
	for sx: float in [-1.72, 1.72]:
		_st_box(st, Vector3(sx, 2.94, 11.15), Vector3(0.14, 0.46, 0.34), c_wood_dk)

	# Secondary rolled deck net + stacked seafood crates / ice chest on foredeck (clear of gangway walkways!)
	_st_cyl(st, Vector3(-1.45, 2.86, -8.05), 0.34, 0.34, 1.35, c_net, 6, Vector3(PI * 0.5, 0.22, 0.0))
	# Insulated seafood ice box & fish basket on starboard foredeck
	_st_box(st, Vector3(1.52, 2.82, -7.85), Vector3(0.76, 0.58, 1.15), c_white)
	_st_box(st, Vector3(1.52, 3.13, -7.85), Vector3(0.80, 0.07, 1.20), c_tarp)
	_st_cyl(st, Vector3(1.75, 2.74, -5.85), 0.28, 0.34, 0.44, c_tarp, 6)


# ==============================================================================
# 2. CRISP HULL REGISTRATION MARKINGS (1 DC PER BOAT, VERIFIED NON-MIRRORED UV!)
# ==============================================================================

static func _sample_hull_band_x(z: float, y: float) -> float:
	# Exact piecewise-linear outer hull surface x(z, y) along HULL_STATIONS for conformal decals
	for i in range(HULL_STATIONS.size() - 1):
		var s0: Array = HULL_STATIONS[i]
		var s1: Array = HULL_STATIONS[i + 1]
		var z0: float = float(s0[0])
		var z1: float = float(s1[0])
		if z <= z1 or i == HULL_STATIONS.size() - 2:
			var f := clampf((z - z0) / maxf(z1 - z0, 0.0001), 0.0, 1.0)
			var w_wl0: float = float(s0[2]); var w_gn0: float = float(s0[3])
			var y_wl0: float = float(s0[6]); var y_gn0: float = float(s0[8])
			var w_wl1: float = float(s1[2]); var w_gn1: float = float(s1[3])
			var y_wl1: float = float(s1[6]); var y_gn1: float = float(s1[8])
			var x0 := lerpf(w_wl0, w_gn0, clampf((y - y_wl0) / maxf(y_gn0 - y_wl0, 0.01), 0.0, 1.0))
			var x1 := lerpf(w_wl1, w_gn1, clampf((y - y_wl1) / maxf(y_gn1 - y_wl1, 0.01), 0.0, 1.0))
			return lerpf(x0, x1, f)
	return 2.6


static func _get_glyph(ch: String) -> Array[String]:
	match ch:
		"Q":
			return ["01110", "10001", "10001", "10001", "10101", "10010", "01101"]
		"N":
			return ["10001", "11001", "10101", "10011", "10001", "10001", "10001"]
		"g":
			return ["00000", "01111", "10001", "10001", "01111", "00001", "01110"]
		"B":
			return ["11110", "10001", "10001", "11110", "10001", "10001", "11110"]
		"Đ":
			return ["01110", "01001", "01001", "11101", "01001", "01001", "01110"]
		"D":
			return ["11110", "10001", "10001", "10001", "10001", "10001", "11110"]
		"K":
			return ["10001", "10010", "10100", "11000", "10100", "10010", "10001"]
		"H":
			return ["10001", "10001", "10001", "11111", "10001", "10001", "10001"]
		"P":
			return ["11110", "10001", "10001", "11110", "10000", "10000", "10000"]
		"Y":
			return ["10001", "10001", "01010", "00100", "00100", "00100", "00100"]
		"G":
			return ["01110", "10001", "10000", "10111", "10001", "10001", "01110"]
		"-":
			return ["00000", "00000", "00000", "11111", "00000", "00000", "00000"]
		"0":
			return ["01110", "10001", "10011", "10101", "11001", "10001", "01110"]
		"1":
			return ["00100", "01100", "00100", "00100", "00100", "00100", "01110"]
		"2":
			return ["01110", "10001", "00001", "00110", "01000", "10000", "11111"]
		"3":
			return ["11110", "00001", "00001", "01110", "00001", "00001", "11110"]
		"4":
			return ["00010", "00110", "01010", "10010", "11111", "00010", "00010"]
		"5":
			return ["11111", "10000", "11110", "00001", "00001", "10001", "01110"]
		"6":
			return ["01110", "10000", "11110", "10001", "10001", "10001", "01110"]
		"7":
			return ["11111", "00001", "00010", "00100", "01000", "01000", "01000"]
		"8":
			return ["01110", "10001", "10001", "01110", "10001", "10001", "01110"]
		"9":
			return ["01110", "10001", "10001", "01111", "00001", "00001", "01110"]
		_:
			return ["00000", "00000", "00000", "00000", "00000", "00000", "00000"]


static func _draw_stencil_label(img: Image, text: String, col_fill: Color, col_outline: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var n_ch := text.length()
	if n_ch == 0:
		return
	var pw := 5 if n_ch >= 7 else 6
	var ph := 11
	var gap := 6 if n_ch >= 7 else 7
	var total_w := n_ch * (5 * pw) + (n_ch - 1) * gap
	var x0 := maxi(6, (w - total_w) / 2)
	var y0 := maxi(6, (h - 7 * ph) / 2)

	# Pass 1: 2px dark maritime outline for crisp readability against blue/teal hull
	var cx := x0
	for ci in range(n_ch):
		var rows := _get_glyph(text.substr(ci, 1))
		for ry in range(rows.size()):
			var rs: String = rows[ry]
			for rx in range(rs.length()):
				if rs.substr(rx, 1) == "1":
					var gx0 := clampi(cx + rx * pw - 2, 0, w - 1)
					var gx1 := clampi(cx + (rx + 1) * pw + 1, 0, w - 1)
					var gy0 := clampi(y0 + ry * ph - 2, 0, h - 1)
					var gy1 := clampi(y0 + (ry + 1) * ph + 1, 0, h - 1)
					for py in range(gy0, gy1 + 1):
						for px in range(gx0, gx1 + 1):
							img.set_pixel(px, py, col_outline)
		cx += 5 * pw + gap

	# Pass 2: Crisp matte-white painted stencil face
	cx = x0
	for ci in range(n_ch):
		var rows := _get_glyph(text.substr(ci, 1))
		for ry in range(rows.size()):
			var rs: String = rows[ry]
			for rx in range(rs.length()):
				if rs.substr(rx, 1) == "1":
					var gx0 := clampi(cx + rx * pw, 0, w - 1)
					var gx1 := clampi(cx + (rx + 1) * pw - 1, 0, w - 1)
					var gy0 := clampi(y0 + ry * ph, 0, h - 1)
					var gy1 := clampi(y0 + (ry + 1) * ph - 1, 0, h - 1)
					for py in range(gy0, gy1 + 1):
						for px in range(gx0, gx1 + 1):
							img.set_pixel(px, py, col_fill)
		cx += 5 * pw + gap


static func _get_or_build_markings_mesh(reg_code: String) -> ArrayMesh:
	if _cached_marking_meshes.has(reg_code):
		return _cached_marking_meshes[reg_code] as ArrayMesh

	# 256x128 RGBA8 stencil registration plate texture (power-of-two Metal/ASTC friendly)
	var img := Image.create(256, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	_draw_stencil_label(img, reg_code, Color(0.96, 0.96, 0.94, 1.0), Color(0.08, 0.13, 0.20, 0.94))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color.WHITE
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.78
	mat.metallic = 0.04
	mat.metallic_specular = 0.20
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Conformal 2-segment bow flanks split directly at hull station z = -7.60 across z in [-9.50, -5.50],
	# positioned vertically inside main painted blue/teal hull band (y in [1.05, 1.92]).
	var y_bot := 1.05
	var y_top := 1.92
	var pad := 0.045
	var z_knots: Array[float] = [-9.50, -7.60, -5.50]
	var xt: Array[float] = []
	var xb: Array[float] = []
	for zk: float in z_knots:
		xt.append(_sample_hull_band_x(zk, y_top) + pad)
		xb.append(_sample_hull_band_x(zk, y_bot) + pad)

	# Arc-length UV split so letters never stretch across the bow curve
	var arc_bow_mid := Vector2(xt[1] - xt[0], z_knots[1] - z_knots[0]).length()
	var arc_mid_aft := Vector2(xt[2] - xt[1], z_knots[2] - z_knots[1]).length()
	var arc_total := maxf(arc_bow_mid + arc_mid_aft, 0.01)
	var u0 := 0.02
	var u1 := 0.98
	var v_top := 0.06
	var v_bot := 0.94

	# 1. PORT BOW FLANK (-X outward):
	#    Viewer looking from -X toward +X sees Left = Bow (-9.50), Right = Aft (-5.50).
	#    CW quad (TL, TR, BR, BL) -> normal (-X outward) AND text reads Left->Right non-mirrored!
	var u_port_mid := lerpf(u0, u1, arc_bow_mid / arc_total)
	var u_port: Array[float] = [u0, u_port_mid, u1]
	for seg in range(2):
		var i_l := seg
		var i_r := seg + 1
		_st_quad_uv(
			st,
			Vector3(-xt[i_l], y_top, z_knots[i_l]),
			Vector3(-xt[i_r], y_top, z_knots[i_r]),
			Vector3(-xb[i_r], y_bot, z_knots[i_r]),
			Vector3(-xb[i_l], y_bot, z_knots[i_l]),
			Vector2(u_port[i_l], v_top), Vector2(u_port[i_r], v_top),
			Vector2(u_port[i_r], v_bot), Vector2(u_port[i_l], v_bot)
		)

	# 2. STARBOARD BOW FLANK (+X outward):
	#    Viewer looking from +X toward -X sees Left = Aft (-5.50), Right = Bow (-9.50).
	#    CW quad (TL=Aft, TR=Bow, BR=Bow, BL=Aft) -> normal (+X outward) AND text reads Left->Right non-mirrored!
	var u_stbd_mid := lerpf(u0, u1, arc_mid_aft / arc_total)
	var stbd_knots: Array[int] = [2, 1, 0]
	var stbd_u: Array[float] = [u0, u_stbd_mid, u1]
	for seg in range(2):
		var i_l := stbd_knots[seg]
		var i_r := stbd_knots[seg + 1]
		_st_quad_uv(
			st,
			Vector3(xt[i_l], y_top, z_knots[i_l]),
			Vector3(xt[i_r], y_top, z_knots[i_r]),
			Vector3(xb[i_r], y_bot, z_knots[i_r]),
			Vector3(xb[i_l], y_bot, z_knots[i_l]),
			Vector2(stbd_u[seg], v_top), Vector2(stbd_u[seg + 1], v_top),
			Vector2(stbd_u[seg + 1], v_bot), Vector2(stbd_u[seg], v_bot)
		)

	# 3. STERN TRANSOM (+Z outward at z = +12.04):
	#    Viewer looking from +Z toward -Z sees Left = -X, Right = +X.
	#    CW quad (TL=-X, TR=+X, BR=+X, BL=-X) -> normal (+Z outward) AND text reads Left->Right!
	_st_quad_uv(
		st,
		Vector3(-1.18, 2.02, 12.04),
		Vector3( 1.18, 2.02, 12.04),
		Vector3( 1.18, 1.32, 12.04),
		Vector3(-1.18, 1.32, 12.04),
		Vector2(u0, v_top), Vector2(u1, v_top), Vector2(u1, v_bot), Vector2(u0, v_bot)
	)

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	_cached_marking_meshes[reg_code] = mesh
	return mesh
