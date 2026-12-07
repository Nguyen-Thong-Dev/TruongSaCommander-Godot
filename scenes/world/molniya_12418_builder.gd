extends RefCounted
class_name Molniya12418Builder

## V5.0 Wave 3 — Ultra-Sharp Photoreal Vietnam People's Navy Project 1241.8 Molniya Missile Corvette
## Specifications: Length 56.9m, Beam 10.2m, NO INTERIOR, 0 Dynamic Lights!
## Authentic Vietnamese Navy Project 1241.8 (HQ-375 Drydock, HQ-377 Pier 2, HQ-378 Pier 3):
## - 18-station razor-sharp raked clipper bow, chined low-freeboard hull, brick-red anti-slip steel deck,
##   naval haze-grey topsides, crisp black boot-top, oxide-red lower hull & aft side gas-turbine exhaust vents
## - 4x Quad KT-184 missile pods (16x Kh-35 Uran-E tubes) tilted 35 deg on trussed elevation cradles
##   with reinforcement bands, tie frames & domed frangible nose caps
## - Faceted stealth-angled bow AK-176M 76.2mm turret + slender water-cooled barrel
## - Faceted multi-window dark-glazed bridge front, prominent domed Garpun-Bal (3Ts-25E) radome,
##   iconic raked lattice radar mast carrying rotating 3D Pozitiv-ME1 scanner (radar_pivot),
##   and aft drum-shaped MR-123 Vympel fire-control radar pedestal
## - Twin 6-barrel AK-630M CIWS rotary turrets, 2x PK-16 chaff/decoy launchers, inflatable Zodiac rescue
##   boat, cylindrical liferafts, and crisp hull numbers 375 / 377 / 378
##
## Metal iOS 60 FPS Guardrails:
## - Shared cached procedural ArrayMesh across all 3 vessels (~13 total Draw Calls for ALL 3 ships combined!)
## - Matte PBR: roughness = 0.76, metallic_specular = 0.21, cast_shadow = OFF, 0 dynamic lights.

const SHIP_LENGTH: float = 56.9
const SHIP_BEAM: float = 10.2
const KEEL_BOTTOM_Y: float = -0.80  # At pos.y=2.12 in drydock, keel sits cleanly at Y=1.32m atop keel blocks!

static var _cached_hull_mesh: ArrayMesh = null
static var _cached_radar_mesh: ArrayMesh = null
static var _cached_nav_mesh: ArrayMesh = null
static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_nav_mat: StandardMaterial3D = null
static var _cached_rope_mat: StandardMaterial3D = null
static var _cached_num_meshes: Dictionary = {}  # hull_number: String -> ArrayMesh (1 DC per ship!)


static func clear_caches() -> void:
	_cached_hull_mesh = null
	_cached_radar_mesh = null
	_cached_nav_mesh = null
	_cached_hull_mat = null
	_cached_nav_mat = null
	_cached_rope_mat = null
	_cached_num_meshes.clear()


static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.76
	m.metallic = 0.12
	m.metallic_specular = 0.21
	var nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.38
		m.uv1_scale = Vector3(0.28, 0.28, 0.28)
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_hull_mat = m
	return m


static func _get_nav_mat() -> StandardMaterial3D:
	if _cached_nav_mat != null:
		return _cached_nav_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_cached_nav_mat = m
	return m


static func _get_rope_mat() -> StandardMaterial3D:
	if _cached_rope_mat != null:
		return _cached_rope_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.68, 0.60, 0.44)
	m.roughness = 0.84
	m.metallic_specular = 0.18
	_cached_rope_mat = m
	return m


## Spawns a complete exterior Project 1241.8 Molniya display corvette.
## Preserves exact API returning {"root": Node3D, "radar": Node3D} for NavalDockyard radar rotation.
static func spawn_corvette(
	parent: Node3D,
	hull_number: String,
	world_pos: Vector3,
	yaw: float = PI,
	in_drydock: bool = false
) -> Dictionary:
	var root := Node3D.new()
	root.name = "Molniya12418_HQ%s" % hull_number
	root.position = world_pos
	root.rotation.y = yaw
	# Keep ship tree out of NavalDockyard static batcher so shared cached ArrayMesh stays 1 DC & radar animates!
	root.set_meta("no_batch", true)
	parent.add_child(root)

	# 1. Shared cached Photoreal Hull + Superstructure + 16x Kh-35 + AK-176M + 2x AK-630M + PK-16 + Radars + Mast (1 DC!)
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "MolniyaHullMesh"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 1800.0
	hull_mi.visibility_range_end_margin = 140.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(hull_mi)

	# 2. Rotating 3D Pozitiv-ME1 Search Radar atop Raked Lattice Mast (1 DC!)
	var radar_pivot := Node3D.new()
	radar_pivot.name = "PozitivME1RadarPivot"
	radar_pivot.position = Vector3(0.0, 15.68, -1.15)
	root.add_child(radar_pivot)

	var radar_mi := MeshInstance3D.new()
	radar_mi.name = "PozitivME1RadarMesh"
	radar_mi.mesh = _get_or_build_radar_mesh()
	radar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radar_mi.visibility_range_end = 950.0
	radar_pivot.add_child(radar_mi)

	# 3. Crisp Stencil Hull Numbers (Port Bow + Stbd Bow + Transom Stern packed into 1 DC per ship!)
	var num_mi := MeshInstance3D.new()
	num_mi.name = "HullMarkings_%s" % hull_number
	num_mi.mesh = _get_or_build_number_mesh(hull_number)
	num_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	num_mi.visibility_range_end = 180.0 if in_drydock else 420.0
	num_mi.visibility_range_end_margin = 40.0
	num_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(num_mi)

	# 4. Stern Waving Vietnam National Flag + Emissive Nav Lights on active moored ships (0 dynamic lights!)
	if not in_drydock:
		var flag := WorldBuilderUtils.add_vietnam_flag(root, Vector3(0.0, 5.45, 27.65), 2.25, 1.50, false)
		flag.rotation.y = PI * 0.5
		flag.visibility_range_end = 520.0

		var nav_mi := MeshInstance3D.new()
		nav_mi.name = "MolniyaNavLights"
		nav_mi.mesh = _get_or_build_nav_mesh()
		nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nav_mi.visibility_range_end = 900.0
		root.add_child(nav_mi)

	# 5. Solid Layer-1 Hull Collider (keeps player & vessels from clipping through warship hull!)
	var sb := StaticBody3D.new()
	sb.name = "MolniyaHullCollider"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(9.6, 5.2, 54.0)
	col.shape = sh
	col.position = Vector3(0.0, 2.2, 0.0)
	sb.add_child(col)
	root.add_child(sb)

	return {
		"root": root,
		"radar": radar_pivot,
	}


## Adds 4 realistic tensioned 3D mooring lines + walkable steel/timber gangway with handrails
## connecting a moored Molniya corvette (at yaw=PI) directly to its adjacent Finger Pier edge!
## `pier_edge_x`: world X of the pier edge facing the ship (e.g. 158.0 for HQ-377, 210.0 for HQ-378).
static func add_berth_mooring_and_gangway(
	parent: Node3D,
	ship_pos: Vector3,
	pier_edge_x: float,
	pier_y: float = 2.85,
	tag: String = "HQ377"
) -> void:
	var dir_to_pier := 1.0 if pier_edge_x > ship_pos.x else -1.0
	var hull_side_x := ship_pos.x + dir_to_pier * 4.95
	var ship_deck_y := ship_pos.y + 3.16
	var pier_bollard_x := pier_edge_x + dir_to_pier * 0.90
	var pier_bollard_y := pier_y + 0.42
	var m_rope := _get_rope_mat()
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_deck := WorldBuilderUtils.get_mat("wood_deck")

	# 1. Four realistic taut mooring hawsers (Bow Line, Forward Spring, Aft Spring, Stern Line)
	# Ship at yaw=PI: Bow is +Z (+28.45), Stern is -Z (-28.45) in world space!
	var rope_pairs: Array[Array] = [
		[Vector3(ship_pos.x + dir_to_pier * 3.25, ship_deck_y + 0.58, ship_pos.z + 20.5), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z + 26.0)],
		[Vector3(hull_side_x,                     ship_deck_y + 0.14, ship_pos.z + 10.5), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z + 4.5)],
		[Vector3(hull_side_x,                     ship_deck_y + 0.14, ship_pos.z - 10.5), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z - 4.5)],
		[Vector3(ship_pos.x + dir_to_pier * 4.35, ship_deck_y + 0.08, ship_pos.z - 21.0), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z - 26.0)],
	]
	for ri in range(rope_pairs.size()):
		var a: Vector3 = rope_pairs[ri][0] as Vector3
		var b: Vector3 = rope_pairs[ri][1] as Vector3
		_add_tension_cable(parent, a, b, 0.055, m_rope)

	# 2. Walkable Boarding Gangway with Side Handrails & Stanchions bridging Pier <-> Corvette Aft Deck
	var gw_z := ship_pos.z - 15.5  # Lands cleanly on open brick-red aft deck behind superstructure!
	var p_pier := Vector3(pier_edge_x + dir_to_pier * 0.35, pier_y + 0.06, gw_z)
	var p_ship := Vector3(ship_pos.x + dir_to_pier * 4.55, ship_deck_y + 0.04, gw_z)
	var span := p_ship - p_pier
	var gw_len := span.length()
	var mid := (p_pier + p_ship) * 0.5
	var horiz_dx := p_ship.x - p_pier.x
	var tilt_z := atan2(span.y, absf(horiz_dx)) * (1.0 if horiz_dx >= 0.0 else -1.0)

	var gw := Node3D.new()
	gw.name = "Gangway_%s" % tag
	gw.position = mid
	gw.rotation.z = tilt_z
	parent.add_child(gw)

	WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.0, 0.0), Vector3(gw_len + 0.35, 0.12, 1.32), m_deck, true, false)
	WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.06, -0.68), Vector3(gw_len + 0.35, 0.22, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.06,  0.68), Vector3(gw_len + 0.35, 0.22, 0.08), m_steel, false, false)
	for rz: float in [-0.66, 0.66]:
		WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.96, rz), Vector3(gw_len + 0.20, 0.06, 0.06), m_white, false, false)
		WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.52, rz), Vector3(gw_len + 0.20, 0.045, 0.045), m_white, false, false)
		for si in range(5):
			var sx := lerpf(-gw_len * 0.46, gw_len * 0.46, float(si) / 4.0)
			WorldBuilderUtils.add_box(gw, Vector3(sx, 0.50, rz), Vector3(0.055, 0.94, 0.055), m_white, false, false)


static func _add_tension_cable(parent: Node3D, a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var diff := b - a
	var seg_len := diff.length()
	if seg_len < 0.05:
		return
	var dir := diff / seg_len
	var mid := (a + b) * 0.5
	var up_ref := Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var x_ax := up_ref.cross(dir).normalized()
	var z_ax := dir.cross(x_ax).normalized()
	var basis := Basis(x_ax, dir, z_ax)

	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = seg_len
	cm.radial_segments = 6
	cm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.transform = Transform3D(basis, mid)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ==============================================================================
# SHARED SURFACE TOOL HELPERS (Preserved exact signatures for NavalDockyard!)
# ==============================================================================

static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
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


static func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var seg := b - a
	var seg_len := seg.length()
	if seg_len < 0.005:
		return
	var mid := (a + b) * 0.5
	var yaw_s := atan2(seg.x, seg.z)
	var pit_s := -atan2(seg.y, Vector2(seg.x, seg.z).length())
	_st_box(st, mid, Vector3(w, h, seg_len), col, Vector3(pit_s, yaw_s, 0.0))


static func _st_dome_oriented(
	st: SurfaceTool,
	center: Vector3,
	radius: float,
	depth: float,
	col: Color,
	rot_euler: Vector3,
	lon_segs: int = 10,
	lat_segs: int = 4
) -> void:
	var b := Basis.from_euler(rot_euler)
	for li in range(lat_segs):
		var th0 := lerpf(0.0, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(0.0, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + b * Vector3(c0 * cos(ph0) * radius, s0 * depth, c0 * sin(ph0) * radius)
			var p10 := center + b * Vector3(c0 * cos(ph1) * radius, s0 * depth, c0 * sin(ph1) * radius)
			var p01 := center + b * Vector3(c1 * cos(ph0) * radius, s1 * depth, c1 * sin(ph0) * radius)
			var p11 := center + b * Vector3(c1 * cos(ph1) * radius, s1 * depth, c1 * sin(ph1) * radius)
			if li < lat_segs - 1:
				_st_quad(st, p10, p11, p01, p00, col)
			else:
				var n := (p00 - p10).cross(p11 - p10).normalized()
				st.set_color(col); st.set_normal(n); st.add_vertex(p10)
				st.set_color(col); st.set_normal(n); st.add_vertex(p11)
				st.set_color(col); st.set_normal(n); st.add_vertex(p00)


static func _st_frustum_prism(
	st: SurfaceTool,
	bot_pts: Array[Vector3],
	top_pts: Array[Vector3],
	col_side: Color,
	col_top: Color
) -> void:
	var n_pts := bot_pts.size()
	if n_pts < 3 or top_pts.size() != n_pts:
		return
	var top_center := Vector3.ZERO
	for i in range(n_pts):
		top_center += top_pts[i]
	top_center /= float(n_pts)
	for i in range(n_pts):
		var ni := (i + 1) % n_pts
		_st_quad(st, bot_pts[ni], top_pts[ni], top_pts[i], bot_pts[i], col_side)
		# Top cap fan (CW from +Y)
		var nt := (top_pts[ni] - top_center).cross(top_pts[i] - top_center).normalized()
		st.set_color(col_top); st.set_normal(nt); st.add_vertex(top_center)
		st.set_color(col_top); st.set_normal(nt); st.add_vertex(top_pts[i])
		st.set_color(col_top); st.set_normal(nt); st.add_vertex(top_pts[ni])


# ==============================================================================
# 1. PHOTOREAL PROJECT 1241.8 MOLNIYA HULL + WEAPONS + BRIDGE + MAST (1 DC!)
# ==============================================================================
static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic Vietnam People's Navy Project 1241.8 Molniya Color Palette (AgX Matte PBR!)
	var c_hull_red   := Color(0.44, 0.12, 0.10)  # Deep oxide-red underwater anti-fouling
	var c_boottop    := Color(0.11, 0.12, 0.13)  # Crisp black boot-top waterline band
	var c_hull_grey  := Color(0.55, 0.59, 0.63)  # Haze-grey Vietnamese naval hull
	var c_super_grey := Color(0.61, 0.65, 0.69)  # Slightly lighter superstructure steel
	var c_deck_red   := Color(0.50, 0.21, 0.16)  # Authentic Russian/Vietnamese brick-red anti-slip steel deck!
	var c_deck_walk  := Color(0.76, 0.77, 0.74)  # Crisp white deck walkway safety stripes
	var c_bridge_win := Color(0.08, 0.15, 0.21)  # Dark armored bridge glazing
	var c_tube_grey  := Color(0.47, 0.51, 0.55)  # KT-184 Kh-35 Uran-E launch canisters
	var c_tube_band  := Color(0.30, 0.34, 0.38)  # Canister reinforcement bands & clamp collars
	var c_tube_cap   := Color(0.83, 0.84, 0.82)  # Domed frangible Kh-35 missile nose covers
	var c_gun_grey   := Color(0.53, 0.57, 0.61)  # AK-176M & AK-630M stealth armored cupolas
	var c_steel_dark := Color(0.17, 0.20, 0.23)  # Gun barrels, turbine exhausts, cradles, anchors
	var c_radome_w   := Color(0.86, 0.87, 0.85)  # Garpun-Bal radome, MR-123 drum & liferafts
	var c_brass      := Color(0.68, 0.54, 0.24)  # Twin underwater bronze propellers
	var c_buoy_org   := Color(0.85, 0.29, 0.12)  # High-vis lifebuoys
	var c_boat_dark  := Color(0.24, 0.27, 0.30)  # Inflatable Zodiac rescue workboat pontoons

	# ==========================================================================
	# A. 18-STATION RAZOR-SHARP RAKED CLIPPER BOW & LOW-FREEBOARD CHINED HULL
	#    Each station: [z_deck, z_wl, z_keel, half_keel, half_wl, half_chine, half_deck, deck_y]
	#    True raked clipper stem: deck overhangs to z=-28.45 while waterline cuts at -26.55 & keel at -24.80!
	# ==========================================================================
	var stations: Array[Array] = [
		[-28.45, -26.55, -24.80, 0.03, 0.04, 0.06, 0.09, 4.46], # Razor-sharp raked clipper bow stem!
		[-26.90, -25.35, -23.70, 0.09, 0.32, 0.58, 0.92, 4.35],
		[-24.80, -23.65, -22.25, 0.24, 0.86, 1.46, 1.98, 4.22],
		[-22.20, -21.45, -20.30, 0.50, 1.56, 2.34, 2.95, 4.06],
		[-19.20, -18.80, -18.00, 0.90, 2.34, 3.22, 3.80, 3.88],
		[-15.80, -15.65, -15.20, 1.42, 3.12, 4.00, 4.46, 3.68],
		[-12.00, -12.00, -11.80, 1.96, 3.82, 4.58, 4.88, 3.50],
		[ -7.80,  -7.80,  -7.80, 2.48, 4.36, 4.94, 5.06, 3.34],
		[ -3.20,  -3.20,  -3.20, 2.86, 4.70, 5.08, 5.10, 3.22], # Max beam 10.20m
		[  1.80,   1.80,   1.80, 3.00, 4.82, 5.10, 5.10, 3.18],
		[  6.80,   6.80,   6.80, 2.96, 4.78, 5.06, 5.06, 3.14],
		[ 11.50,  11.50,  11.50, 2.84, 4.64, 4.96, 4.96, 3.10],
		[ 15.80,  15.80,  15.80, 2.66, 4.44, 4.80, 4.80, 3.07],
		[ 19.80,  19.80,  19.80, 2.44, 4.20, 4.60, 4.60, 3.04],
		[ 23.40,  23.40,  23.40, 2.22, 3.96, 4.38, 4.38, 3.02],
		[ 26.40,  26.40,  26.40, 2.04, 3.74, 4.18, 4.18, 3.00],
		[ 28.45,  28.45,  28.45, 1.90, 3.58, 4.04, 4.06, 2.98], # Clean warship transom stern
	]

	var y_keel := KEEL_BOTTOM_Y     # -0.80m
	var y_red_top := 0.42           # Oxide-red underwater cut
	var y_boot_top := 0.62          # Crisp black boot-top band
	var y_chine := 1.88             # Sleek longitudinal spray knuckle / chine line!

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var zd0: float = s0[0]; var zw0: float = s0[1]; var zk0: float = s0[2]
		var bk0: float = s0[3]; var bw0: float = s0[4]; var bc0: float = s0[5]; var bd0: float = s0[6]; var dy0: float = s0[7]
		var zd1: float = s1[0]; var zw1: float = s1[1]; var zk1: float = s1[2]
		var bk1: float = s1[3]; var bw1: float = s1[4]; var bc1: float = s1[5]; var bd1: float = s1[6]; var dy1: float = s1[7]

		var z_boot0 := lerpf(zw0, zd0, 0.14)
		var z_boot1 := lerpf(zw1, zd1, 0.14)
		var z_ch0 := lerpf(zw0, zd0, 0.45)
		var z_ch1 := lerpf(zw1, zd1, 0.45)
		var b_boot0 := lerpf(bw0, bc0, 0.18)
		var b_boot1 := lerpf(bw1, bc1, 0.18)

		# Flat keel bottom (-Y outward normal so hull bottom is solid when viewed from below in drydock!)
		_st_quad(st, Vector3(-bk0, y_keel, zk0), Vector3(-bk1, y_keel, zk1), Vector3(bk1, y_keel, zk1), Vector3(bk0, y_keel, zk0), c_hull_red)

		# Starboard (+X) hull strakes (keel -> red waterline -> black boot-top -> knuckle chine -> sheer deck)
		_st_quad(st, Vector3(bk1, y_keel, zk1), Vector3(bw1, y_red_top, zw1), Vector3(bw0, y_red_top, zw0), Vector3(bk0, y_keel, zk0), c_hull_red)
		_st_quad(st, Vector3(bw1, y_red_top, zw1), Vector3(b_boot1, y_boot_top, z_boot1), Vector3(b_boot0, y_boot_top, z_boot0), Vector3(bw0, y_red_top, zw0), c_boottop)
		_st_quad(st, Vector3(b_boot1, y_boot_top, z_boot1), Vector3(bc1, y_chine, z_ch1), Vector3(bc0, y_chine, z_ch0), Vector3(b_boot0, y_boot_top, z_boot0), c_hull_grey)
		_st_quad(st, Vector3(bc1, y_chine, z_ch1), Vector3(bd1, dy1, zd1), Vector3(bd0, dy0, zd0), Vector3(bc0, y_chine, z_ch0), c_hull_grey)

		# Port (-X) hull strakes
		_st_quad(st, Vector3(-bk0, y_keel, zk0), Vector3(-bw0, y_red_top, zw0), Vector3(-bw1, y_red_top, zw1), Vector3(-bk1, y_keel, zk1), c_hull_red)
		_st_quad(st, Vector3(-bw0, y_red_top, zw0), Vector3(-b_boot0, y_boot_top, z_boot0), Vector3(-b_boot1, y_boot_top, z_boot1), Vector3(-bw1, y_red_top, zw1), c_boottop)
		_st_quad(st, Vector3(-b_boot0, y_boot_top, z_boot0), Vector3(-bc0, y_chine, z_ch0), Vector3(-bc1, y_chine, z_ch1), Vector3(-b_boot1, y_boot_top, z_boot1), c_hull_grey)
		_st_quad(st, Vector3(-bc0, y_chine, z_ch0), Vector3(-bd0, dy0, zd0), Vector3(-bd1, dy1, zd1), Vector3(-bc1, y_chine, z_ch1), c_hull_grey)

		# Authentic Russian/Vietnamese Brick-Red Anti-Slip Steel Weather Deck!
		_st_quad(st, Vector3(-bd0, dy0, zd0), Vector3(bd0, dy0, zd0), Vector3(bd1, dy1, zd1), Vector3(-bd1, dy1, zd1), c_deck_red)

		# Crisp raised steel gunwale toe-rail along sheer edge (double-sided)
		var rail_h := 0.28 if zd0 < -14.0 else 0.22
		_st_quad(st, Vector3(bd1, dy1, zd1), Vector3(bd1, dy1 + rail_h, zd1), Vector3(bd0, dy0 + rail_h, zd0), Vector3(bd0, dy0, zd0), c_hull_grey)
		_st_quad(st, Vector3(-bd0, dy0, zd0), Vector3(-bd0, dy0 + rail_h, zd0), Vector3(-bd1, dy1 + rail_h, zd1), Vector3(-bd1, dy1, zd1), c_hull_grey)

	# Close sharp raked clipper bow stem knife-edge (-Z)
	var sf: Array = stations[0]
	var fzd: float = sf[0]; var fzw: float = sf[1]; var fzk: float = sf[2]
	var fbk: float = sf[3]; var fbw: float = sf[4]; var fbc: float = sf[5]; var fbd: float = sf[6]; var fdy: float = sf[7]
	var fz_b := lerpf(fzw, fzd, 0.14)
	var fz_c := lerpf(fzw, fzd, 0.45)
	var fb_b := lerpf(fbw, fbc, 0.18)
	_st_quad(st, Vector3(-fbk, y_keel, fzk), Vector3(fbk, y_keel, fzk), Vector3(fbw, y_red_top, fzw), Vector3(-fbw, y_red_top, fzw), c_hull_red)
	_st_quad(st, Vector3(-fbw, y_red_top, fzw), Vector3(fbw, y_red_top, fzw), Vector3(fb_b, y_boot_top, fz_b), Vector3(-fb_b, y_boot_top, fz_b), c_boottop)
	_st_quad(st, Vector3(-fb_b, y_boot_top, fz_b), Vector3(fb_b, y_boot_top, fz_b), Vector3(fbc, y_chine, fz_c), Vector3(-fbc, y_chine, fz_c), c_hull_grey)
	_st_quad(st, Vector3(-fbc, y_chine, fz_c), Vector3(fbc, y_chine, fz_c), Vector3(fbd, fdy + 0.28, fzd), Vector3(-fbd, fdy + 0.28, fzd), c_hull_grey)

	# Close stern transom (+Z)
	var sl: Array = stations[stations.size() - 1]
	var lz: float = sl[0]; var lbk: float = sl[3]; var lbw: float = sl[4]; var lbc: float = sl[5]; var lbd: float = sl[6]; var ldy: float = sl[7]
	var lb_b := lerpf(lbw, lbc, 0.18)
	_st_quad(st, Vector3(-lbk, y_keel, lz), Vector3(-lbw, y_red_top, lz), Vector3(lbw, y_red_top, lz), Vector3(lbk, y_keel, lz), c_hull_red)
	_st_quad(st, Vector3(-lbw, y_red_top, lz), Vector3(-lb_b, y_boot_top, lz), Vector3(lb_b, y_boot_top, lz), Vector3(lbw, y_red_top, lz), c_boottop)
	_st_quad(st, Vector3(-lb_b, y_boot_top, lz), Vector3(-lbd, ldy, lz), Vector3(lbd, ldy, lz), Vector3(lb_b, y_boot_top, lz), c_hull_grey)

	# AUTHENTIC MOLNIYA 1241.8 TWIN GAS-TURBINE EXHAUST VENTS ON AFT HULL SIDES (Port & Starboard + Transom Trim)
	for sx: float in [-1.0, 1.0]:
		# Primary large recessed gas-turbine side exhaust cowling (aft hull side z=+20.2, y=1.82!)
		_st_box(st, Vector3(sx * 4.54, 1.85, 20.20), Vector3(0.32, 1.08, 2.35), c_tube_band)
		_st_box(st, Vector3(sx * 4.66, 1.85, 20.20), Vector3(0.14, 0.78, 1.88), c_steel_dark)
		# Secondary aft auxiliary exhaust louver port (z=+24.2)
		_st_cyl(st, Vector3(sx * 4.30, 1.78, 24.20), 0.36, 0.36, 0.24, c_steel_dark, 10, Vector3(0.0, 0.0, PI * 0.5))
		# Recessed bow anchor pocket & fluke on flared forward bow
		_st_box(st, Vector3(sx * 2.40, 2.95, -22.8), Vector3(0.22, 0.76, 0.48), c_steel_dark, Vector3(0.0, sx * 0.38, 0.0))
		# Underwater bilge keel fin (clearly visible on HQ-375 in Floating Drydock!)
		_st_box(st, Vector3(sx * 3.15, -0.35, 3.5), Vector3(0.34, 0.14, 19.5), c_hull_red, Vector3(0.0, 0.0, sx * 0.48))
	# Stern transom auxiliary exhaust ports
	for ex: float in [-1.95, 1.95]:
		_st_cyl(st, Vector3(ex, 1.55, lz + 0.06), 0.38, 0.38, 0.14, c_steel_dark, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Twin Underwater Propellers, Shafts, V-Brackets & Rudders (showcase detail for HQ-375 Drydock!)
	for px: float in [-1.85, 1.85]:
		_st_cyl(st, Vector3(px, -0.44, 22.8), 0.14, 0.14, 5.4, c_steel_dark, 6, Vector3(PI * 0.5 - 0.06, 0.0, 0.0))
		_st_beam(st, Vector3(px, -0.52, 24.8), Vector3(px * 0.78, 0.10, 24.6), 0.10, 0.18, c_hull_red)
		_st_cyl(st, Vector3(px, -0.58, 25.6), 0.22, 0.16, 0.56, c_brass, 8, Vector3(PI * 0.5, 0.0, 0.0))
		for bi in range(4):
			var ba := float(bi) * (PI * 0.5)
			_st_box(st, Vector3(px + cos(ba) * 0.48, -0.58 + sin(ba) * 0.48, 25.55), Vector3(0.54, 0.22, 0.07), c_brass, Vector3(0.0, 0.0, ba + 0.35))
		_st_box(st, Vector3(px, -0.44, 27.1), Vector3(0.14, 0.96, 1.28), c_hull_red)

	# Deck Walkway Stripes, Forward Breakwater, Capstan, Bollards & Guardrails
	_st_box(st, Vector3(0.0, 4.18, -23.1), Vector3(3.6, 0.56, 0.24), c_hull_grey, Vector3(0.28, 0.0, 0.0)) # V-shaped bow wave breakwater
	_st_box(st, Vector3(0.0, 3.09, 19.5), Vector3(6.4, 0.03, 0.16), c_deck_walk)
	_st_box(st, Vector3(0.0, 3.03, 25.2), Vector3(5.8, 0.03, 0.16), c_deck_walk)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.45, 4.02, -21.8), Vector3(0.32, 0.48, 0.62), c_steel_dark) # Anchor capstan / hawse
		_st_cyl(st, Vector3(sx * 3.15, 4.06, -20.2), 0.14, 0.14, 0.42, c_steel_dark, 6)
		_st_cyl(st, Vector3(sx * 4.55, 3.42, -10.5), 0.14, 0.14, 0.42, c_steel_dark, 6)
		_st_cyl(st, Vector3(sx * 4.55, 3.28,  10.5), 0.14, 0.14, 0.42, c_steel_dark, 6)
		_st_cyl(st, Vector3(sx * 4.00, 3.20,  21.0), 0.14, 0.14, 0.42, c_steel_dark, 6)

		# Bow & Stern Guardrail Stanchions + Handrails
		var fore_pts: Array[Vector3] = [
			Vector3(sx * 0.22, 4.46, -28.1),
			Vector3(sx * 2.85, 4.06, -22.2),
			Vector3(sx * 4.72, 3.50, -12.0),
		]
		for fi in range(fore_pts.size() - 1):
			var a: Vector3 = fore_pts[fi]
			var b: Vector3 = fore_pts[fi + 1]
			_st_beam(st, a + Vector3(0.0, 0.90, 0.0), b + Vector3(0.0, 0.90, 0.0), 0.045, 0.045, c_super_grey)
			_st_beam(st, a + Vector3(0.0, 0.46, 0.0), b + Vector3(0.0, 0.46, 0.0), 0.036, 0.036, c_super_grey)
			for k in range(4):
				var sp := a.lerp(b, float(k) / 3.0)
				_st_box(st, sp + Vector3(0.0, 0.45, 0.0), Vector3(0.04, 0.90, 0.04), c_super_grey)
		# Aft guardrails z in [16.8..28.2]
		_st_beam(st, Vector3(sx * 4.62, 3.96, 16.8), Vector3(sx * 3.96, 3.88, 28.2), 0.045, 0.045, c_super_grey)
		_st_beam(st, Vector3(sx * 4.62, 3.52, 16.8), Vector3(sx * 3.96, 3.44, 28.2), 0.036, 0.036, c_super_grey)
		for si in range(6):
			var u := float(si) / 5.0
			var px_r := lerpf(sx * 4.62, sx * 3.96, u)
			var py_r := lerpf(3.50, 3.42, u)
			var pz_r := lerpf(16.8, 28.2, u)
			_st_box(st, Vector3(px_r, py_r, pz_r), Vector3(0.04, 0.90, 0.04), c_super_grey)
	# Stern jackstaff pole for Vietnam Flag
	_st_cyl(st, Vector3(0.0, 4.90, 27.65), 0.05, 0.035, 3.80, c_radome_w, 6)

	# ==========================================================================
	# B. FACETED STEALTH SUPERSTRUCTURE, MULTI-WINDOW BRIDGE, GARPUN-BAL & MAST
	# ==========================================================================
	# Lower main deckhouse with gently sloped tumblehome walls (z in [-11.4 .. +14.6], y in [3.16 .. 5.65])
	var dh_bot: Array[Vector3] = [
		Vector3(-2.65, 3.16, -11.60),
		Vector3( 2.65, 3.16, -11.60),
		Vector3( 3.28, 3.16,  -8.40),
		Vector3( 3.28, 3.16,  14.40),
		Vector3(-3.28, 3.16,  14.40),
		Vector3(-3.28, 3.16,  -8.40),
	]
	var dh_top: Array[Vector3] = [
		Vector3(-2.40, 5.65, -10.85),
		Vector3( 2.40, 5.65, -10.85),
		Vector3( 3.02, 5.65,  -8.10),
		Vector3( 3.02, 5.65,  14.20),
		Vector3(-3.02, 5.65,  14.20),
		Vector3(-3.02, 5.65,  -8.10),
	]
	_st_frustum_prism(st, dh_bot, dh_top, c_super_grey, c_deck_red)

	# FACETED MULTI-WINDOW ARMORED BRIDGE / PILOTHOUSE (z in [-10.9 .. -4.4], y in [5.65 .. 7.95])
	var br_bot: Array[Vector3] = [
		Vector3(-2.05, 5.65, -10.75),
		Vector3( 2.05, 5.65, -10.75),
		Vector3( 2.86, 5.65,  -9.05),
		Vector3( 2.86, 5.65,  -4.40),
		Vector3(-2.86, 5.65,  -4.40),
		Vector3(-2.86, 5.65,  -9.05),
	]
	var br_top: Array[Vector3] = [
		Vector3(-1.90, 7.95, -10.35),
		Vector3( 1.90, 7.95, -10.35),
		Vector3( 2.68, 7.95,  -8.85),
		Vector3( 2.68, 7.95,  -4.45),
		Vector3(-2.68, 7.95,  -4.45),
		Vector3(-2.68, 7.95,  -8.85),
	]
	_st_frustum_prism(st, br_bot, br_top, c_super_grey, c_super_grey)

	# Bridge sun-glare brow visor + 5-panel faceted dark-glazed bridge windows with crisp mullions!
	_st_box(st, Vector3(0.0, 7.88, -10.48), Vector3(4.05, 0.14, 0.62), c_super_grey)
	# Center 3 forward armored bridge windows (sloped back cleanly matching bridge front)
	_st_box(st, Vector3(0.0, 7.12, -10.60), Vector3(3.45, 0.64, 0.12), c_bridge_win, Vector3(-0.17, 0.0, 0.0))
	for mx: float in [-1.15, 0.0, 1.15]:
		_st_box(st, Vector3(mx, 7.12, -10.65), Vector3(0.09, 0.68, 0.12), c_super_grey, Vector3(-0.17, 0.0, 0.0))
	# Angled corner faceted bridge windows + port/starboard flank bridge windows + bridge wings
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.38, 7.12, -9.75), Vector3(1.52, 0.62, 0.12), c_bridge_win, Vector3(-0.12, -sx * 1.08, 0.0))
		_st_box(st, Vector3(sx * 2.78, 7.12, -7.20), Vector3(0.12, 0.62, 2.85), c_bridge_win)
		# Protruding Bridge Wings + windbreak + optical bearing repeater + orange lifebuoy
		_st_box(st, Vector3(sx * 3.36, 6.26, -7.85), Vector3(1.22, 1.06, 2.45), c_super_grey)
		_st_box(st, Vector3(sx * 3.36, 6.96, -9.02), Vector3(1.18, 0.34, 0.08), c_bridge_win)
		_st_cyl(st, Vector3(sx * 3.22, 4.78, -7.65), 0.34, 0.34, 0.13, c_buoy_org, 8, Vector3(0.0, 0.0, PI * 0.5))
		# 4 White Cylindrical Inflatable Liferaft Canisters per flank in deckhouse cradles
		for lz_r: float in [-0.8, 0.4, 1.6, 2.8]:
			_st_box(st, Vector3(sx * 3.28, 4.46, lz_r), Vector3(0.34, 0.28, 0.96), c_steel_dark)
			_st_cyl(st, Vector3(sx * 3.32, 4.82, lz_r), 0.31, 0.31, 1.02, c_radome_w, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Midship Gas-Turbine Air Intake Casing & Louvered Plenums (z in [+1.2 .. +7.0])
	_st_box(st, Vector3(0.0, 6.62, 4.15), Vector3(4.10, 2.05, 5.65), c_super_grey)
	_st_box(st, Vector3(0.0, 7.72, 4.15), Vector3(3.55, 0.36, 4.65), c_tube_band)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.08, 6.68, 4.15), Vector3(0.12, 1.22, 4.35), c_steel_dark)
		# Crisp horizontal intake louver slats
		for lv in range(4):
			var ly := lerpf(6.24, 7.12, float(lv) / 3.0)
			_st_box(st, Vector3(sx * 2.13, ly, 4.15), Vector3(0.08, 0.08, 4.25), c_super_grey)

	# PROMINENT DOMED GARPUN-BAL (3Ts-25E) RADOME ATOP BRIDGE ROOF (z = -7.65, y = 9.40)!
	_st_cyl(st, Vector3(0.0, 8.28, -7.65), 1.02, 0.92, 0.72, c_super_grey, 12)
	_st_cyl(st, Vector3(0.0, 8.70, -7.65), 1.18, 1.18, 0.16, c_tube_band, 14) # Equatorial bolt flange collar
	_st_sphere(st, Vector3(0.0, 9.52, -7.65), Vector3(1.16, 1.24, 1.16), c_radome_w, 16, 10)
	_st_cyl(st, Vector3(0.0, 10.76, -7.65), 0.16, 0.08, 0.24, c_radome_w, 8)  # Radome crown cap

	# ICONIC RAKED OPEN LATTICE RADAR MAST AFT OF BRIDGE (rakes cleanly aft from z=-2.45 base to z=-1.15 top, Y=7.8..15.6m!)
	_st_box(st, Vector3(0.0, 8.25, -2.55), Vector3(2.45, 1.35, 2.35), c_super_grey) # Enclosed mast base house
	var m_y0 := 8.85
	var m_y1 := 15.25
	var m_z0 := -2.50
	var m_z1 := -1.15  # Distinct signature aft rake!
	for mx: float in [-1.0, 1.0]:
		for mz: float in [-1.0, 1.0]:
			var p_bot := Vector3(mx * 0.98, m_y0, m_z0 + mz * 0.88)
			var p_top := Vector3(mx * 0.42, m_y1, m_z1 + mz * 0.40)
			_st_beam(st, p_bot, p_top, 0.11, 0.11, c_super_grey)
	# 4-bay crisp X-bracing diagonals & horizontal collar rings along raked lattice tower
	for bay in range(4):
		var u0 := float(bay) / 4.0
		var u1 := float(bay + 1) / 4.0
		var y0 := lerpf(m_y0, m_y1, u0); var y1 := lerpf(m_y0, m_y1, u1)
		var cz0 := lerpf(m_z0, m_z1, u0); var cz1 := lerpf(m_z0, m_z1, u1)
		var rx0 := lerpf(0.98, 0.42, u0); var rx1 := lerpf(0.98, 0.42, u1)
		var rz0 := lerpf(0.88, 0.40, u0); var rz1 := lerpf(0.88, 0.40, u1)
		# Horizontal collars
		_st_beam(st, Vector3(-rx1, y1, cz1 - rz1), Vector3( rx1, y1, cz1 - rz1), 0.065, 0.065, c_super_grey)
		_st_beam(st, Vector3(-rx1, y1, cz1 + rz1), Vector3( rx1, y1, cz1 + rz1), 0.065, 0.065, c_super_grey)
		_st_beam(st, Vector3(-rx1, y1, cz1 - rz1), Vector3(-rx1, y1, cz1 + rz1), 0.065, 0.065, c_super_grey)
		_st_beam(st, Vector3( rx1, y1, cz1 - rz1), Vector3( rx1, y1, cz1 + rz1), 0.065, 0.065, c_super_grey)
		# Crisp cross-bracing struts
		_st_beam(st, Vector3(-rx0, y0, cz0 - rz0), Vector3( rx1, y1, cz1 - rz1), 0.055, 0.055, c_super_grey)
		_st_beam(st, Vector3( rx0, y0, cz0 + rz0), Vector3(-rx1, y1, cz1 + rz1), 0.055, 0.055, c_super_grey)
		_st_beam(st, Vector3(-rx0, y0, cz0 - rz0), Vector3(-rx1, y1, cz1 + rz1), 0.055, 0.055, c_super_grey)
		_st_beam(st, Vector3( rx0, y0, cz0 + rz0), Vector3( rx1, y1, cz1 - rz1), 0.055, 0.055, c_super_grey)

	# Mast platforms, angled yardarms, twin ECM pods & Pozitiv-ME1 topmast pedestal
	_st_box(st, Vector3(0.0, 11.45, -1.95), Vector3(2.85, 0.16, 2.05), c_super_grey)
	_st_box(st, Vector3(0.0, 13.45, -1.52), Vector3(5.90, 0.13, 0.15), c_super_grey) # Main wide yardarm
	_st_box(st, Vector3(0.0, 15.36, -1.15), Vector3(1.65, 0.24, 1.55), c_super_grey) # Pozitiv-ME1 pedestal deck
	_st_cyl(st, Vector3(0.0, 15.58, -1.15), 0.56, 0.48, 0.36, c_tube_band, 10)
	for sx: float in [-1.0, 1.0]:
		_st_sphere(st, Vector3(sx * 1.24, 11.88, -1.95), Vector3(0.38, 0.38, 0.38), c_radome_w, 8, 6) # ECM/Satcom pods
		_st_cyl(st, Vector3(sx * 2.75, 14.95, -1.52), 0.03, 0.015, 3.10, c_steel_dark, 5) # VHF whip antennas

	# DRUM-SHAPED MR-123 VYMPEL (BASS TILT) FIRE-CONTROL RADAR PEDESTAL ON AFT SUPERSTRUCTURE (z = +9.4)!
	_st_cyl(st, Vector3(0.0, 6.72, 9.40), 1.05, 0.78, 2.15, c_super_grey, 12) # Tapered pedestal tower
	_st_cyl(st, Vector3(0.0, 7.82, 9.40), 0.96, 0.96, 0.18, c_tube_band, 12)  # Azimuth ring
	# Iconic horizontal Bass Tilt cylindrical radar drum + forward tracking dish + optical backup tube!
	_st_cyl(st, Vector3(0.0, 8.48, 9.52), 0.72, 0.72, 1.56, c_radome_w, 12, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 8.48, 8.66), 0.66, 0.44, 0.24, c_tube_band, 12, Vector3(PI * 0.5, 0.0, 0.0)) # Parabolic face rim
	_st_cyl(st, Vector3(0.0, 8.48, 8.48), 0.14, 0.08, 0.32, c_steel_dark, 8, Vector3(PI * 0.5, 0.0, 0.0)) # Central feed horn
	_st_cyl(st, Vector3(0.84, 8.58, 9.25), 0.18, 0.18, 0.92, c_super_grey, 8, Vector3(PI * 0.5, 0.0, 0.0)) # Side optical director

	# ==========================================================================
	# C. 4x QUAD KT-184 LAUNCHER PODS (16x Kh-35 URAN-E ANTI-SHIP MISSILE TUBES!)
	#    2 pods per flank amidships, tilted EXACT 35 deg (0.610865 rad) forward-up!
	# ==========================================================================
	var bank_positions: Array[Vector3] = [
		Vector3(-3.84, 4.78, -2.55), # Port Forward Quad (4 tubes)
		Vector3(-3.84, 4.72,  5.25), # Port Aft Quad     (4 tubes)
		Vector3( 3.84, 4.78, -2.55), # Stbd Forward Quad (4 tubes)
		Vector3( 3.84, 4.72,  5.25), # Stbd Aft Quad     (4 tubes)
	]
	var elev_rad := deg_to_rad(35.0)  # Exact 35 deg elevation!
	# Cylinder local +Y axis rotated around X by -(PI*0.5 - elev_rad)? Check:
	# Basis.from_euler(Vector3(rx, 0, 0)) * (0, 1, 0) = (0, cos(rx), sin(rx))
	# We want local +Y to point forward (-Z) and up (+Y): (0, sin(35), -cos(35))!
	# cos(rx) = sin(35) = cos(55), sin(rx) = -cos(35) = -sin(55) => rx = -(PI * 0.5 - elev_rad)!
	var tube_rot := Vector3(-(PI * 0.5 - elev_rad), 0.0, 0.0)
	var fwd_dir := Vector3(0.0, sin(elev_rad), -cos(elev_rad))
	var up_perp := Vector3(0.0, cos(elev_rad),  sin(elev_rad))

	for bp: Vector3 in bank_positions:
		# Trussed steel elevation cradle base + twin angled A-frame deck struts + aft blast deflector shield!
		_st_box(st, bp + Vector3(0.0, -1.42, 0.25), Vector3(1.52, 0.24, 3.15), c_steel_dark) # Deck bolted bedplate
		for sx_c: float in [-0.66, 0.66]:
			_st_beam(st, bp + Vector3(sx_c, -1.35, -1.05), bp + Vector3(sx_c, -0.35, -0.65), 0.14, 0.14, c_steel_dark)
			_st_beam(st, bp + Vector3(sx_c, -1.35,  1.25), bp + Vector3(sx_c, -0.58,  0.55), 0.14, 0.14, c_steel_dark)
			_st_beam(st, bp + Vector3(sx_c, -1.35,  1.25), bp + Vector3(sx_c, -0.40, -0.55), 0.11, 0.11, c_tube_band)
		# Aft exhaust blast shield plate
		_st_box(st, bp - fwd_dir * 2.52 + Vector3(0.0, -0.10, 0.0), Vector3(1.62, 1.48, 0.14), c_steel_dark, Vector3(elev_rad, 0.0, 0.0))

		# 2x2 Quad Cluster of KT-184 Cylindrical Launch Tubes (4 tubes per pod = 16 TOTAL!)
		for ix: float in [-0.37, 0.37]:
			for iy: float in [-0.36, 0.36]:
				var t_center := bp + Vector3(ix, 0.0, 0.0) + up_perp * iy
				# Main cylindrical missile canister (12 segments, 4.65m long)
				_st_cyl(st, t_center, 0.28, 0.28, 4.65, c_tube_grey, 12, tube_rot)
				# 3 crisp steel reinforcement bands encircling each canister
				for band_u: float in [-1.55, 0.0, 1.55]:
					_st_cyl(st, t_center + fwd_dir * band_u, 0.305, 0.305, 0.14, c_tube_band, 12, tube_rot)
				# Forward flange collar + smooth domed frangible Kh-35 nose cap!
				_st_cyl(st, t_center + fwd_dir * 2.34, 0.305, 0.295, 0.14, c_tube_band, 12, tube_rot)
				_st_dome_oriented(st, t_center + fwd_dir * 2.40, 0.285, 0.24, c_tube_cap, tube_rot, 10, 4)
				# Rear exhaust collar flange
				_st_cyl(st, t_center - fwd_dir * 2.34, 0.30, 0.30, 0.18, c_steel_dark, 12, tube_rot)

		# Twin heavy steel quad-pod tie-clamp frame collars binding all 4 tubes together
		for clamp_u: float in [-1.15, 1.05]:
			_st_box(st, bp + fwd_dir * clamp_u, Vector3(1.52, 1.48, 0.15), c_steel_dark, Vector3(elev_rad, 0.0, 0.0))

	# ==========================================================================
	# D. BOW AK-176M 76.2mm STEALTH-FACETED AUTOMATIC TURRET (z = -18.80)
	# ==========================================================================
	var gun_p := Vector3(0.0, 3.86, -18.80)
	_st_cyl(st, gun_p + Vector3(0.0, 0.24, 0.0), 1.42, 1.34, 0.50, c_super_grey, 12) # Circular deck barbette
	# Faceted hexagonal stealth-angled AK-176M cupola (tapered inward toward roof!)
	var tur_bot: Array[Vector3] = [
		gun_p + Vector3(-0.92, 0.48, -1.62),
		gun_p + Vector3( 0.92, 0.48, -1.62),
		gun_p + Vector3( 1.38, 0.48, -0.35),
		gun_p + Vector3( 1.24, 0.48,  1.42),
		gun_p + Vector3(-1.24, 0.48,  1.42),
		gun_p + Vector3(-1.38, 0.48, -0.35),
	]
	var tur_top: Array[Vector3] = [
		gun_p + Vector3(-0.68, 2.08, -1.10),
		gun_p + Vector3( 0.68, 2.08, -1.10),
		gun_p + Vector3( 1.04, 2.08, -0.22),
		gun_p + Vector3( 0.96, 2.08,  1.15),
		gun_p + Vector3(-0.96, 2.08,  1.15),
		gun_p + Vector3(-1.04, 2.08, -0.22),
	]
	_st_frustum_prism(st, tur_bot, tur_top, c_gun_grey, c_super_grey)
	# Turret commander optic blister + roof hatch + armored mantlet boot
	_st_cyl(st, gun_p + Vector3(-0.56, 2.18, -0.35), 0.28, 0.24, 0.22, c_tube_band, 8)
	_st_box(st, gun_p + Vector3(0.32, 2.14, 0.45), Vector3(0.72, 0.14, 0.84), c_tube_band)
	_st_box(st, gun_p + Vector3(0.0, 1.38, -1.48), Vector3(0.56, 0.64, 0.42), c_tube_band, Vector3(0.20, 0.0, 0.0))
	# Slender water-cooled 76.2mm gun barrel (4.85m long, stepped cooling sleeve & muzzle ring, +12 deg)
	var g_elev := deg_to_rad(12.0)
	var g_rot := Vector3(-(PI * 0.5 - g_elev), 0.0, 0.0)
	var g_dir := Vector3(0.0, sin(g_elev), -cos(g_elev))
	var g_orig := gun_p + Vector3(0.0, 1.42, -1.42)
	_st_cyl(st, g_orig + g_dir * 0.68, 0.19, 0.15, 1.36, c_gun_grey, 10, g_rot)    # Armored recoil jacket
	_st_cyl(st, g_orig + g_dir * 2.95, 0.115, 0.072, 3.65, c_steel_dark, 10, g_rot) # Slender cooled main barrel
	_st_cyl(st, g_orig + g_dir * 4.78, 0.095, 0.088, 0.22, c_tube_band, 8, g_rot)   # Muzzle ring

	# ==========================================================================
	# E. TWIN 6-BARREL AK-630M 30mm CIWS TURRETS + 2x PK-16 CHAFF LAUNCHERS
	# ==========================================================================
	for sx: float in [-1.0, 1.0]:
		# AK-630M Rotary CIWS on aft superstructure flanks (x = +-2.55, z = +12.15)
		var ciws_p := Vector3(sx * 2.55, 5.65, 12.15)
		_st_cyl(st, ciws_p + Vector3(0.0, 0.22, 0.0), 0.74, 0.70, 0.44, c_super_grey, 10)
		_st_cyl(st, ciws_p + Vector3(0.0, 0.90, 0.0), 0.80, 0.62, 1.02, c_gun_grey, 12) # Tapered armored turret drum
		_st_sphere(st, ciws_p + Vector3(0.0, 1.38, 0.0), Vector3(0.62, 0.34, 0.62), c_gun_grey, 10, 6)
		# Clustered 6-barrel 30mm AO-18 rotary gatling bundle + water-cooling shroud & muzzle clamp rings!
		var yaw_c := sx * 0.45
		var elev_c := deg_to_rad(14.0)
		var dir_c := Vector3(sin(yaw_c) * cos(elev_c), sin(elev_c), cos(yaw_c) * cos(elev_c)).normalized()
		var side_c := Vector3(cos(yaw_c), 0.0, -sin(yaw_c))
		var up_c := dir_c.cross(side_c).normalized()
		var c_rot := Vector3(PI * 0.5 - elev_c, yaw_c, 0.0)
		var b_base := ciws_p + Vector3(0.0, 0.96, 0.0)
		_st_cyl(st, b_base + dir_c * 0.56, 0.17, 0.14, 0.72, c_tube_band, 8, c_rot) # Rear barrel shroud
		for bi in range(6):
			var ba := (float(bi) / 6.0) * TAU
			var b_off := (side_c * cos(ba) + up_c * sin(ba)) * 0.062
			_st_cyl(st, b_base + b_off + dir_c * 1.25, 0.024, 0.022, 1.68, c_steel_dark, 5, c_rot)
		# Twin circular muzzle clamp rings binding the 6 rotary barrels
		_st_cyl(st, b_base + dir_c * 1.48, 0.105, 0.105, 0.08, c_tube_band, 8, c_rot)
		_st_cyl(st, b_base + dir_c * 1.98, 0.105, 0.105, 0.08, c_tube_band, 8, c_rot)

		# PK-16 16-Tube Chaff / Decoy Rocket Launcher (aft superstructure edge, x = +-2.82, z = +14.15)
		var pk_p := Vector3(sx * 2.82, 5.66, 14.10)
		_st_cyl(st, pk_p + Vector3(0.0, 0.24, 0.0), 0.26, 0.22, 0.48, c_steel_dark, 8)
		var pk_rot := Vector3(0.18, sx * 1.15, -sx * 0.68)
		_st_box(st, pk_p + Vector3(sx * 0.12, 0.62, 0.0), Vector3(0.76, 0.44, 0.64), c_gun_grey, pk_rot)
		_st_box(st, pk_p + Vector3(sx * 0.34, 0.80, 0.0), Vector3(0.14, 0.36, 0.56), c_steel_dark, pk_rot) # 16-tube muzzle matrix face

	# ==========================================================================
	# F. AFT INFLATABLE ZODIAC RESCUE BOAT & DECK HATCH (z = +18.2, brick-red deck!)
	# ==========================================================================
	var rb_p := Vector3(0.0, 3.32, 18.20)
	# Cradle chocks
	_st_box(st, rb_p + Vector3(0.0, -0.14, -1.15), Vector3(1.55, 0.24, 0.22), c_steel_dark)
	_st_box(st, rb_p + Vector3(0.0, -0.14,  1.15), Vector3(1.55, 0.24, 0.22), c_steel_dark)
	# Twin inflatable grey-black tubular pontoons + rounded bow + deck floor + outboard motor
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, rb_p + Vector3(sx * 0.68, 0.22, 0.10), 0.28, 0.28, 3.15, c_boat_dark, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_sphere(st, rb_p + Vector3(0.0, 0.22, -1.48), Vector3(0.88, 0.28, 0.55), c_boat_dark, 10, 6)
	_st_box(st, rb_p + Vector3(0.0, 0.06, 0.05), Vector3(1.18, 0.14, 2.95), c_super_grey)
	_st_box(st, rb_p + Vector3(0.0, 0.28, 1.72), Vector3(0.32, 0.52, 0.34), c_steel_dark) # Outboard motor cowling

	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = m
	return m


# ==============================================================================
# 2. ROTATING 3D POZITIV-ME1 AIR/SURFACE SEARCH RADAR SCANNER (1 DC!)
# ==============================================================================
static func _get_or_build_radar_mesh() -> ArrayMesh:
	if _cached_radar_mesh != null:
		return _cached_radar_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_radar_w := Color(0.87, 0.88, 0.86)
	var c_frame   := Color(0.34, 0.38, 0.42)
	var c_dark    := Color(0.18, 0.21, 0.24)
	var c_beacon  := Color(0.96, 0.96, 0.88)

	# Rotating pedestal + distinctive tilted 3D Pozitiv-ME1 slotted planar array + back counterweight housing!
	_st_cyl(st, Vector3(0.0, 0.20, 0.0), 0.38, 0.32, 0.46, c_frame, 10)
	# Rear trapezoidal drive housing
	_st_box(st, Vector3(0.0, 0.64, 0.22), Vector3(1.85, 0.62, 0.62), c_radar_w)
	# Tilted wide 3D planar phased-array antenna face (angled slightly upward 16 deg!)
	_st_box(st, Vector3(0.0, 0.78, -0.14), Vector3(3.45, 0.88, 0.22), c_radar_w, Vector3(-0.28, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 0.78, -0.26), Vector3(3.15, 0.66, 0.06), c_dark, Vector3(-0.28, 0.0, 0.0))
	# Horizontal slotted array strips across radar face
	for sy: float in [-0.20, 0.0, 0.20]:
		_st_box(st, Vector3(0.0, 0.78 + sy, -0.29 - sy * 0.28), Vector3(3.05, 0.05, 0.04), c_radar_w, Vector3(-0.28, 0.0, 0.0))
	# Upper IFF bar & masthead white beacon
	_st_cyl(st, Vector3(0.0, 1.32, 0.05), 0.09, 0.07, 0.42, c_frame, 6)
	_st_box(st, Vector3(0.0, 1.50, 0.05), Vector3(1.75, 0.14, 0.16), c_radar_w)
	_st_cyl(st, Vector3(0.0, 1.72, 0.05), 0.10, 0.10, 0.20, c_beacon, 6)

	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_radar_mesh = m
	return m


# ==============================================================================
# 3. EMISSIVE NAVIGATION LIGHT BEADS (1 DC ON ACTIVE MOORED SHIPS, 0 DYNAMIC LIGHTS!)
# ==============================================================================
static func _get_or_build_nav_mesh() -> ArrayMesh:
	if _cached_nav_mesh != null:
		return _cached_nav_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st, Vector3(-3.98, 6.96, -8.35), Vector3(0.18, 0.20, 0.26), Color(1.0, 0.18, 0.14)) # Port red
	_st_box(st, Vector3( 3.98, 6.96, -8.35), Vector3(0.18, 0.20, 0.26), Color(0.16, 0.96, 0.36)) # Stbd green
	_st_box(st, Vector3( 0.0, 14.40, -1.78), Vector3(0.18, 0.22, 0.18), Color(1.0, 0.98, 0.86)) # Masthead white
	var m := st.commit()
	m.surface_set_material(0, _get_nav_mat())
	_cached_nav_mesh = m
	return m


# ==============================================================================
# 4. CRISP STENCIL HULL NUMBERS 375 / 377 / 378 (1 SINGLE DRAW CALL PER SHIP!)
# ==============================================================================
static func _get_num_glyph(ch: String) -> Array[String]:
	match ch:
		"3":
			return ["11110", "00001", "00001", "01110", "00001", "00001", "11110"]
		"5":
			return ["11111", "10000", "11110", "00001", "00001", "10001", "01110"]
		"7":
			return ["11111", "00001", "00010", "00100", "01000", "01000", "01000"]
		"8":
			return ["01110", "10001", "10001", "01110", "10001", "10001", "01110"]
		"H":
			return ["10001", "10001", "10001", "11111", "10001", "10001", "10001"]
		"Q":
			return ["01110", "10001", "10001", "10001", "10101", "10010", "01101"]
		"-":
			return ["00000", "00000", "00000", "11111", "00000", "00000", "00000"]
		_:
			return ["00000", "00000", "00000", "00000", "00000", "00000", "00000"]


static func _draw_stencil_text(img: Image, text: String, x0: int, y0: int, pw: int, ph: int, gap: int, col_fill: Color, col_out: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	# Pass 1: subtle 2px naval shadow/outline for razor legibility against haze-grey hull
	var cx := x0
	for ci in range(text.length()):
		var rows := _get_num_glyph(text.substr(ci, 1))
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
							img.set_pixel(px, py, col_out)
		cx += 5 * pw + gap
	# Pass 2: crisp matte-white stencil face
	cx = x0
	for ci in range(text.length()):
		var rows := _get_num_glyph(text.substr(ci, 1))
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


static func _get_or_build_number_mesh(hull_number: String) -> ArrayMesh:
	if _cached_num_meshes.has(hull_number):
		return _cached_num_meshes[hull_number] as ArrayMesh

	# 512x256 procedural stencil atlas for this hull number:
	# Top half [y=0..128]: Bold bow number "375" / "377" / "378"
	# Bottom half [y=128..256]: Transom number "HQ-375" / "HQ-377" / "HQ-378"
	var img := Image.create(512, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var c_white := Color(0.95, 0.96, 0.95, 1.0)
	var c_outline := Color(0.14, 0.17, 0.21, 0.92)
	_draw_stencil_text(img, hull_number, 88, 16, 18, 14, 24, c_white, c_outline)
	_draw_stencil_text(img, "HQ-%s" % hull_number, 52, 152, 11, 11, 13, c_white, c_outline)
	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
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

	# Bow numbers cleanly hugging flared bow flank between z=-19.2 and z=-15.8 (y in [2.15 .. 3.45])!
	# Station -19.2: chine (y=1.88, x=3.22), deck (y=3.88, x=3.80) -> at y=2.15 x=3.30, at y=3.45 x=3.68
	# Station -15.8: chine (y=1.88, x=4.00), deck (y=3.68, x=4.46) -> at y=2.15 x=4.07, at y=3.45 x=4.40
	var uv_b_tl := Vector2(0.08, 0.02)
	var uv_b_tr := Vector2(0.92, 0.02)
	var uv_b_br := Vector2(0.92, 0.48)
	var uv_b_bl := Vector2(0.08, 0.48)

	# Starboard bow (+X outward)
	_st_quad_uv(
		st,
		Vector3(4.46, 3.45, -15.80),
		Vector3(3.74, 3.45, -19.20),
		Vector3(3.36, 2.15, -19.20),
		Vector3(4.13, 2.15, -15.80),
		uv_b_tl, uv_b_tr, uv_b_br, uv_b_bl
	)
	# Port bow (-X outward)
	_st_quad_uv(
		st,
		Vector3(-3.74, 3.45, -19.20),
		Vector3(-4.46, 3.45, -15.80),
		Vector3(-4.13, 2.15, -15.80),
		Vector3(-3.36, 2.15, -19.20),
		uv_b_tl, uv_b_tr, uv_b_br, uv_b_bl
	)
	# Transom stern (+Z outward at z = +28.50)
	_st_quad_uv(
		st,
		Vector3(-1.35, 2.48, 28.51),
		Vector3( 1.35, 2.48, 28.51),
		Vector3( 1.35, 1.72, 28.51),
		Vector3(-1.35, 1.72, 28.51),
		Vector2(0.05, 0.52), Vector2(0.95, 0.52), Vector2(0.95, 0.96), Vector2(0.05, 0.96)
	)

	var m := st.commit()
	m.surface_set_material(0, mat)
	_cached_num_meshes[hull_number] = m
	return m
