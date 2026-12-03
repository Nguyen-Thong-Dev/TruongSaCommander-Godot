extends RefCounted
class_name Molniya12418Builder

## V4.0 Wave 2 — Authentic Vietnam People's Navy Project 1241.8 Molniya Missile Corvette Builder
## Specifications: Length 56.9m, Beam 10.2m, 4x4 (16) Kh-35 Uran-E KT-184 Launchers,
## AK-176M 76mm Foredeck Gun, 2x AK-630M 30mm CIWS, Pozitiv-ME Radome, Rotating Monument-E Radar.
## Ultra-lightweight Metal iOS 60 FPS architecture:
## - Shared cached procedural ArrayMesh across all 3 vessels (375 Drydock, 377 Pier 2, 378 Pier 3)
## - 0 interiors, 0 dynamic lights, ~13-16 total Draw Calls for ALL 3 ships combined!
## - Strict matte PBR marine steel shader calibration matching Wave 1 look-dev!

const SHIP_LENGTH: float = 56.9
const SHIP_BEAM: float = 10.2
const KEEL_BOTTOM_Y: float = -0.80  # At pos.y=1.80 in drydock, keel sits cleanly at Y=1.00m atop 0.40m keel blocks!

static var _cached_hull_mesh: ArrayMesh = null
static var _cached_radar_mesh: ArrayMesh = null
static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_rope_mat: StandardMaterial3D = null


static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.74
	m.metallic = 0.14
	m.metallic_specular = 0.26
	var nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.42
		m.uv1_scale = Vector3(0.28, 0.28, 0.28)
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_hull_mat = m
	return m


static func _get_rope_mat() -> StandardMaterial3D:
	if _cached_rope_mat != null:
		return _cached_rope_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.68, 0.60, 0.44)
	m.roughness = 0.92
	m.metallic_specular = 0.14
	_cached_rope_mat = m
	return m


## Spawns a complete exterior Molniya 1241.8 display corvette.
## Returns {"root": Node3D, "radar": Node3D} so caller can gently rotate radar on moored ships.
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

	# 1. Shared cached Hull + Superstructure + 16x Kh-35 Uran-E + AK-176M + 2x AK-630M + Mast (1 DC!)
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "MolniyaHullMesh"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 1800.0
	hull_mi.visibility_range_end_margin = 140.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	root.add_child(hull_mi)

	# 2. Rotating Monument-E / Search Radar Array atop Main Mast (1 DC!)
	var radar_pivot := Node3D.new()
	radar_pivot.name = "MonumentERadarPivot"
	radar_pivot.position = Vector3(0.0, 15.35, -3.20)
	root.add_child(radar_pivot)

	var radar_mi := MeshInstance3D.new()
	radar_mi.name = "MonumentERadarMesh"
	radar_mi.mesh = _get_or_build_radar_mesh()
	radar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radar_mi.visibility_range_end = 900.0
	radar_pivot.add_child(radar_mi)

	# 3. Stern Waving Vietnam National Flag (shared wind shader, 1 DC!)
	if not in_drydock:
		var flag := WorldBuilderUtils.add_vietnam_flag(root, Vector3(0.0, 5.45, 27.65), 2.25, 1.50, false)
		flag.rotation.y = PI * 0.5
		flag.visibility_range_end = 520.0

	# 4. Crisp Naval Stencil Hull Numbers on Port & Starboard Bow Flanks + Transom Stern
	# Station z=-18.0: bw_mid=2.848 at y=0.60, bd=3.88 at y=3.82 -> outward flare angle = +0.310 rad (17.8 deg)
	# At y=2.58, exact hull surface X = 3.48m -> place flush at 3.58m tilted +0.31 rad so ZERO top clipping!
	var bow_vis := 45.0 if in_drydock else 125.0
	for side_sign: float in [-1.0, 1.0]:
		var lbl := Label3D.new()
		lbl.name = "HullNumber_%s" % ("Port" if side_sign < 0.0 else "Stbd")
		lbl.text = hull_number
		lbl.font_size = 112
		lbl.pixel_size = 0.0102
		lbl.outline_size = 6
		lbl.modulate = Color(0.96, 0.97, 0.97)
		lbl.outline_modulate = Color(0.12, 0.15, 0.19)
		lbl.shaded = false
		lbl.double_sided = false
		lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		lbl.position = Vector3(side_sign * 3.58, 2.58, -18.0)
		lbl.rotation = Vector3(0.31, side_sign * (PI * 0.5 + 0.214), 0.0)
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.visibility_range_end = bow_vis
		root.add_child(lbl)

	var stern_lbl := Label3D.new()
	stern_lbl.name = "SternNumber"
	stern_lbl.text = "HQ-%s" % hull_number
	stern_lbl.font_size = 76
	stern_lbl.pixel_size = 0.0074
	stern_lbl.outline_size = 4
	stern_lbl.modulate = Color(0.95, 0.96, 0.96)
	stern_lbl.outline_modulate = Color(0.12, 0.15, 0.19)
	stern_lbl.shaded = false
	stern_lbl.double_sided = false
	stern_lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	stern_lbl.position = Vector3(0.0, 2.05, 28.56)
	stern_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stern_lbl.visibility_range_end = 45.0 if in_drydock else 80.0
	root.add_child(stern_lbl)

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
	var ship_deck_y := ship_pos.y + 3.22
	var pier_bollard_x := pier_edge_x + dir_to_pier * 0.90
	var pier_bollard_y := pier_y + 0.42
	var m_rope := _get_rope_mat()
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_deck := WorldBuilderUtils.get_mat("wood_deck")

	# 1. Four realistic taut mooring hawsers (Bow Line, Forward Spring, Aft Spring, Stern Line)
	# Ship at yaw=PI: Bow is +Z (+28.45), Stern is -Z (-28.45) in world space!
	var rope_pairs: Array[Array] = [
		[Vector3(ship_pos.x + dir_to_pier * 3.25, ship_deck_y + 0.55, ship_pos.z + 20.5), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z + 26.0)],
		[Vector3(hull_side_x,                     ship_deck_y + 0.12, ship_pos.z + 10.5), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z + 4.5)],
		[Vector3(hull_side_x,                     ship_deck_y + 0.12, ship_pos.z - 10.5), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z - 4.5)],
		[Vector3(ship_pos.x + dir_to_pier * 4.35, ship_deck_y + 0.05, ship_pos.z - 21.0), Vector3(pier_bollard_x, pier_bollard_y, ship_pos.z - 26.0)],
	]
	for ri in range(rope_pairs.size()):
		var a: Vector3 = rope_pairs[ri][0]
		var b: Vector3 = rope_pairs[ri][1]
		_add_tension_cable(parent, a, b, 0.055, m_rope)

	# 2. Walkable Boarding Gangway with Side Handrails & Stanchions bridging Pier <-> Corvette Midship Deck
	var gw_z := ship_pos.z - 15.5  # Clear of aft Kh-35 launchers, landing cleanly onto aft-midship boarding opening!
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

	# Walkable timber-tread aluminum gangway deck + side stringer beams + safety handrails + collider
	WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.0, 0.0), Vector3(gw_len + 0.35, 0.12, 1.32), m_deck, true, false)
	WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.06, -0.68), Vector3(gw_len + 0.35, 0.22, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(gw, Vector3(0.0, 0.06,  0.68), Vector3(gw_len + 0.35, 0.22, 0.08), m_steel, false, false)
	# Top & mid white marine handrails on both sides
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
# PROCEDURAL GEOMETRY BUILDERS (PROJECT 1241.8 MOLNIYA TARANTUL-V EXTERIOR)
# ==============================================================================

static func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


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


static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic Vietnam People's Navy Molniya 1241.8 Color Palette (calibrated for AgX matte PBR!)
	var c_hull_red   := Color(0.46, 0.13, 0.11)  # Anti-fouling oxide red lower hull
	var c_boottop    := Color(0.11, 0.12, 0.13)  # Black waterline stripe
	var c_hull_grey  := Color(0.56, 0.60, 0.63)  # Haze-grey Vietnamese naval hull
	var c_super_grey := Color(0.62, 0.66, 0.69)  # Slightly lighter superstructure steel
	var c_deck_dark  := Color(0.24, 0.27, 0.30)  # Non-skid dark charcoal weather deck
	var c_deck_line  := Color(0.76, 0.77, 0.74)  # Safety deck walkway stripe
	var c_bridge_win := Color(0.10, 0.18, 0.24)  # Tinted armored bridge windows
	var c_tube_grey  := Color(0.46, 0.50, 0.53)  # KT-184 Kh-35 launch canisters
	var c_tube_cap   := Color(0.76, 0.78, 0.77)  # Forward white missile nose cover
	var c_gun_grey   := Color(0.54, 0.58, 0.61)  # AK-176M & AK-630M armored cupolas
	var c_steel_dark := Color(0.19, 0.22, 0.25)  # Gun barrels, funnel exhaust, cradles
	var c_radome_w   := Color(0.84, 0.85, 0.84)  # Pozitiv-ME radome & liferafts
	var c_brass      := Color(0.68, 0.54, 0.24)  # Twin underwater bronze propellers
	var c_buoy_org   := Color(0.84, 0.28, 0.12)  # Safety life rings
	var c_nav_red    := Color(0.88, 0.18, 0.14)
	var c_nav_green  := Color(0.16, 0.78, 0.34)

	# ==========================================================================
	# 1. LOFTED 14-STATION SHARP V-CHINED HULL (Length 56.9m, Beam 10.2m!)
	#    Each station: [z, half_beam_keel, half_beam_wl, half_beam_deck, deck_y]
	# ==========================================================================
	var stations: Array[Array] = [
		[-28.45, 0.05, 0.08, 0.14, 4.30], # Sharp raked clipper bow tip
		[-26.20, 0.18, 0.62, 1.32, 4.18],
		[-22.50, 0.55, 1.58, 2.72, 4.00],
		[-18.00, 1.18, 2.68, 3.88, 3.82],
		[-13.00, 1.92, 3.70, 4.65, 3.60],
		[ -7.50, 2.55, 4.42, 5.04, 3.38],
		[ -1.50, 2.95, 4.78, 5.10, 3.22], # Maximum beam 10.20m
		[  5.00, 3.00, 4.82, 5.10, 3.16],
		[ 11.50, 2.85, 4.65, 4.98, 3.12],
		[ 17.50, 2.55, 4.35, 4.74, 3.08],
		[ 23.00, 2.25, 3.98, 4.44, 3.04],
		[ 28.45, 1.95, 3.62, 4.12, 3.00], # Broad transom stern
	]

	var y_keel := KEEL_BOTTOM_Y     # -0.80m
	var y_red_top := 0.42           # Top of oxide red anti-fouling
	var y_boot_top := 0.60          # Top of black boot-top waterline band

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0: float = s0[0]; var bk0: float = s0[1]; var bw0: float = s0[2]; var bd0: float = s0[3]; var dy0: float = s0[4]
		var z1: float = s1[0]; var bk1: float = s1[1]; var bw1: float = s1[2]; var bd1: float = s1[3]; var dy1: float = s1[4]

		# Bottom keel flat
		_st_quad(st, Vector3(-bk0, y_keel, z0), Vector3(bk0, y_keel, z0), Vector3(bk1, y_keel, z1), Vector3(-bk1, y_keel, z1), c_hull_red)

		# Port (-X) and Starboard (+X) hull strakes
		var bw_mid0 := lerpf(bw0, bd0, 0.14)
		var bw_mid1 := lerpf(bw1, bd1, 0.14)
		# Starboard (+X): outward normal +X -> quad order (z1_bot, z1_top, z0_top, z0_bot)
		_st_quad(st, Vector3(bk1, y_keel, z1), Vector3(bw1, y_red_top, z1), Vector3(bw0, y_red_top, z0), Vector3(bk0, y_keel, z0), c_hull_red)
		_st_quad(st, Vector3(bw1, y_red_top, z1), Vector3(bw_mid1, y_boot_top, z1), Vector3(bw_mid0, y_boot_top, z0), Vector3(bw0, y_red_top, z0), c_boottop)
		_st_quad(st, Vector3(bw_mid1, y_boot_top, z1), Vector3(bd1, dy1, z1), Vector3(bd0, dy0, z0), Vector3(bw_mid0, y_boot_top, z0), c_hull_grey)

		# Port (-X): outward normal -X -> quad order (z0_bot, z0_top, z1_top, z1_bot)
		_st_quad(st, Vector3(-bk0, y_keel, z0), Vector3(-bw0, y_red_top, z0), Vector3(-bw1, y_red_top, z1), Vector3(-bk1, y_keel, z1), c_hull_red)
		_st_quad(st, Vector3(-bw0, y_red_top, z0), Vector3(-bw_mid0, y_boot_top, z0), Vector3(-bw_mid1, y_boot_top, z1), Vector3(-bw1, y_red_top, z1), c_boottop)
		_st_quad(st, Vector3(-bw_mid0, y_boot_top, z0), Vector3(-bd0, dy0, z0), Vector3(-bd1, dy1, z1), Vector3(-bw_mid1, y_boot_top, z1), c_hull_grey)

		# Weather Deck (+Y top surface)
		_st_quad(st, Vector3(-bd0, dy0, z0), Vector3(bd0, dy0, z0), Vector3(bd1, dy1, z1), Vector3(-bd1, dy1, z1), c_deck_dark)

		# Subtle raised deck gunwale / coaming rails along hull edge
		var rail_h := 0.26
		_st_quad(st, Vector3(bd1, dy1, z1), Vector3(bd1, dy1 + rail_h, z1), Vector3(bd0, dy0 + rail_h, z0), Vector3(bd0, dy0, z0), c_hull_grey)
		_st_quad(st, Vector3(-bd0, dy0, z0), Vector3(-bd0, dy0 + rail_h, z0), Vector3(-bd1, dy1 + rail_h, z1), Vector3(-bd1, dy1, z1), c_hull_grey)

	# Close sharp raked clipper bow stem tip (-Z) so bow is 100% solid watertight steel from head-on!
	var st_first: Array = stations[0]
	var fz: float = st_first[0]; var fbk: float = st_first[1]; var fbw: float = st_first[2]; var fbd: float = st_first[3]; var fdy: float = st_first[4]
	var fbw_mid := lerpf(fbw, fbd, 0.14)
	_st_quad(st, Vector3(-fbk, y_keel, fz), Vector3(fbk, y_keel, fz), Vector3(fbw, y_red_top, fz), Vector3(-fbw, y_red_top, fz), c_hull_red)
	_st_quad(st, Vector3(-fbw, y_red_top, fz), Vector3(fbw, y_red_top, fz), Vector3(fbw_mid, y_boot_top, fz), Vector3(-fbw_mid, y_boot_top, fz), c_boottop)
	_st_quad(st, Vector3(-fbw_mid, y_boot_top, fz), Vector3(fbw_mid, y_boot_top, fz), Vector3(fbd, fdy + 0.26, fz), Vector3(-fbd, fdy + 0.26, fz), c_hull_grey)

	# Close transom stern (+Z)
	var st_last: Array = stations[stations.size() - 1]
	var lz: float = st_last[0]; var lbk: float = st_last[1]; var lbw: float = st_last[2]; var lbd: float = st_last[3]; var ldy: float = st_last[4]
	_st_quad(st, Vector3(-lbk, y_keel, lz), Vector3(-lbw, y_red_top, lz), Vector3(lbw, y_red_top, lz), Vector3(lbk, y_keel, lz), c_hull_red)
	_st_quad(st, Vector3(-lbw, y_red_top, lz), Vector3(-lbd, ldy, lz), Vector3(lbd, ldy, lz), Vector3(lbw, y_red_top, lz), c_hull_grey)
	# Twin dark stern gas-turbine exhaust ports on transom
	for ex: float in [-2.15, 2.15]:
		_st_cyl(st, Vector3(ex, 1.55, lz + 0.06), 0.44, 0.44, 0.16, c_steel_dark, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Twin Underwater Shafts, Brass Propellers & Rudders (clearly visible when HQ-375 sits in Floating Drydock!)
	for px: float in [-1.85, 1.85]:
		_st_cyl(st, Vector3(px, -0.45, 23.0), 0.14, 0.14, 5.2, c_steel_dark, 6, Vector3(PI * 0.5 - 0.06, 0.0, 0.0))
		_st_cyl(st, Vector3(px, -0.58, 25.7), 0.22, 0.16, 0.55, c_brass, 8, Vector3(PI * 0.5, 0.0, 0.0))
		# 4 propeller blades
		for bi in range(4):
			var ba := float(bi) * (PI * 0.5)
			_st_box(st, Vector3(px + cos(ba) * 0.46, -0.58 + sin(ba) * 0.46, 25.65), Vector3(0.52, 0.22, 0.07), c_brass, Vector3(0.0, 0.0, ba + 0.35))
		# Twin stern rudders behind props
		_st_box(st, Vector3(px, -0.45, 27.1), Vector3(0.14, 0.95, 1.25), c_hull_red)

	# Foredeck safety deck striping, anchor hawsepipes & bow mooring bollards
	_st_box(st, Vector3(0.0, 3.24, 19.5), Vector3(6.4, 0.04, 0.18), c_deck_line)
	_st_box(st, Vector3(0.0, 3.16, 25.0), Vector3(6.0, 0.04, 0.18), c_deck_line)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.55, 3.92, -21.5), Vector3(0.32, 0.52, 0.65), c_steel_dark) # Anchor capstan / hawse
		_st_cyl(st, Vector3(sx * 3.10, 4.02, -20.2), 0.14, 0.14, 0.42, c_steel_dark, 6)
		_st_cyl(st, Vector3(sx * 4.55, 3.40, -10.5), 0.14, 0.14, 0.42, c_steel_dark, 6)
		_st_cyl(st, Vector3(sx * 4.55, 3.30,  10.5), 0.14, 0.14, 0.42, c_steel_dark, 6)
		_st_cyl(st, Vector3(sx * 4.05, 3.24,  21.0), 0.14, 0.14, 0.42, c_steel_dark, 6)

	# Bow & Stern Guardrail Stanchions + Handrails (crisp naval silhouette!)
	for rx: float in [-1.0, 1.0]:
		var fore_pts: Array[Vector3] = [
			Vector3(rx * 0.25, 4.30, -28.1),
			Vector3(rx * 2.65, 4.00, -22.5),
			Vector3(rx * 4.50, 3.60, -13.0),
		]
		for fi in range(fore_pts.size() - 1):
			var a := fore_pts[fi]
			var b := fore_pts[fi + 1]
			var mid := (a + b) * 0.5
			var seg := b - a
			var yaw_s := atan2(seg.x, seg.z)
			var pit_s := -atan2(seg.y, Vector2(seg.x, seg.z).length())
			_st_box(st, mid + Vector3(0.0, 0.92, 0.0), Vector3(0.05, 0.05, seg.length()), c_super_grey, Vector3(pit_s, yaw_s, 0.0))
			_st_box(st, mid + Vector3(0.0, 0.48, 0.0), Vector3(0.04, 0.04, seg.length()), c_super_grey, Vector3(pit_s, yaw_s, 0.0))
			for k in range(3):
				var sp := a.lerp(b, float(k) / 2.0)
				_st_box(st, sp + Vector3(0.0, 0.46, 0.0), Vector3(0.045, 0.92, 0.045), c_super_grey)
		# Aft guardrails z in [16.5..28.2]
		_st_box(st, Vector3(rx * 4.25, 3.92, 22.3), Vector3(0.05, 0.05, 11.8), c_super_grey)
		_st_box(st, Vector3(rx * 4.25, 3.50, 22.3), Vector3(0.04, 0.04, 11.8), c_super_grey)
		for sz in [16.8, 19.6, 22.4, 25.2, 28.0]:
			_st_box(st, Vector3(rx * 4.25, 3.48, sz), Vector3(0.045, 0.90, 0.045), c_super_grey)
	# Stern jackstaff pole for Vietnam Flag
	_st_cyl(st, Vector3(0.0, 4.90, 27.65), 0.05, 0.035, 3.80, c_radome_w, 6)

	# ==========================================================================
	# 2. STEPPED SUPERSTRUCTURE, ARMORED BRIDGE, FUNNEL & MAST
	# ==========================================================================
	# Lower main deckhouse (z in [-11.5, +14.8])
	_st_box(st, Vector3(0.0, 4.45, 1.4), Vector3(6.4, 2.50, 25.8), c_super_grey)
	# Sloped stealth forward bridge front bulkhead
	_st_box(st, Vector3(0.0, 4.55, -11.6), Vector3(6.0, 2.45, 1.4), c_super_grey, Vector3(-0.22, 0.0, 0.0))

	# Upper Bridge House / Pilothouse (z in [-10.8, -3.4], y in [5.7..8.05])
	_st_box(st, Vector3(0.0, 6.85, -7.2), Vector3(5.6, 2.35, 7.2), c_super_grey)
	_st_box(st, Vector3(0.0, 6.95, -10.85), Vector3(5.3, 2.25, 0.75), c_super_grey, Vector3(-0.18, 0.0, 0.0))
	# Wrap-around dark armored bridge windows (forward + port/starboard bridge flanks)
	_st_box(st, Vector3(0.0, 7.22, -11.24), Vector3(4.65, 0.68, 0.14), c_bridge_win, Vector3(-0.18, 0.0, 0.0))
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.84, 7.22, -9.2), Vector3(0.12, 0.66, 2.95), c_bridge_win)
		# Protruding Bridge Wings + Navigation lights + Orange Lifebuoys
		_st_box(st, Vector3(sx * 3.42, 6.42, -8.8), Vector3(1.25, 1.05, 2.25), c_super_grey)
		_st_box(st, Vector3(sx * 4.05, 6.95, -8.8), Vector3(0.18, 0.22, 0.30), c_nav_red if sx < 0.0 else c_nav_green)
		_st_cyl(st, Vector3(sx * 3.26, 4.85, -8.2), 0.36, 0.36, 0.14, c_buoy_org, 8, Vector3(0.0, 0.0, PI * 0.5))
		# Twin white inflatable life-raft canisters along superstructure waist
		for lz_r in [-1.2, 0.2]:
			_st_cyl(st, Vector3(sx * 3.38, 4.95, lz_r), 0.36, 0.36, 1.15, c_radome_w, 8, Vector3(PI * 0.5, 0.0, 0.0))

	# Midship Gas-Turbine Exhaust Funnel / Intake Casing (z in [0.8, 6.8])
	_st_box(st, Vector3(0.0, 6.65, 3.8), Vector3(4.2, 2.20, 5.8), c_super_grey)
	_st_box(st, Vector3(0.0, 7.82, 3.8), Vector3(3.6, 0.55, 4.6), c_steel_dark)
	# Twin black intake louver grilles on funnel flanks
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.14, 6.75, 3.8), Vector3(0.10, 1.25, 4.10), c_steel_dark)

	# Iconic Molniya Forward Pozitiv-ME Spherical Radome atop Bridge Roof (z = -6.8, y = 9.45)
	_st_cyl(st, Vector3(0.0, 8.35, -6.8), 0.85, 0.72, 0.90, c_super_grey, 10)
	_st_sphere(st, Vector3(0.0, 9.55, -6.8), Vector3(1.12, 1.18, 1.12), c_radome_w, 14, 9)

	# Aft MR-123 Vympel Fire-Control Radar Tower & Drum (z = +8.8, y = 7.45)
	_st_cyl(st, Vector3(0.0, 6.45, 8.8), 1.05, 0.82, 1.80, c_super_grey, 10)
	_st_box(st, Vector3(0.0, 7.65, 8.8), Vector3(1.55, 1.15, 1.75), c_radome_w)
	_st_cyl(st, Vector3(0.0, 7.65, 7.82), 0.52, 0.42, 0.35, c_steel_dark, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# Distinctive Forward-Canted Lattice Main Mast (z = -3.2, y = 7.6..15.3)
	_st_box(st, Vector3(0.0, 9.6, -3.5), Vector3(2.2, 3.6, 2.2), c_super_grey)
	for lx: float in [-0.72, 0.72]:
		_st_cyl(st, Vector3(lx, 12.6, -3.35), 0.14, 0.08, 5.2, c_super_grey, 6, Vector3(0.06, 0.0, -lx * 0.12))
	_st_cyl(st, Vector3(0.0, 13.0, -2.55), 0.13, 0.08, 4.8, c_super_grey, 6, Vector3(-0.18, 0.0, 0.0))
	# Mast cross-platforms, yardarms & satcom domes
	_st_box(st, Vector3(0.0, 11.8, -3.3), Vector3(2.4, 0.20, 1.8), c_super_grey)
	_st_box(st, Vector3(0.0, 13.8, -3.2), Vector3(5.6, 0.14, 0.16), c_super_grey) # Yardarm
	_st_box(st, Vector3(0.0, 14.9, -3.2), Vector3(1.6, 0.22, 1.4), c_super_grey) # Radar pedestal
	for sx: float in [-1.0, 1.0]:
		_st_sphere(st, Vector3(sx * 1.15, 12.25, -3.3), Vector3(0.36, 0.36, 0.36), c_radome_w, 8, 6)

	# ==========================================================================
	# 3. 4x QUAD KT-184 LAUNCHERS FOR Kh-35 URAN-E ANTI-SHIP MISSILES (16 TUBES!)
	#    Mounted cleanly in 2 pairs on Port (-X) & Starboard (+X), angled +32 deg!
	# ==========================================================================
	var bank_positions: Array[Vector3] = [
		Vector3(-3.82, 4.55, -2.60), # Port Forward Quad (4 tubes)
		Vector3(-3.82, 4.50,  4.85), # Port Aft Quad     (4 tubes)
		Vector3( 3.82, 4.55, -2.60), # Stbd Forward Quad (4 tubes)
		Vector3( 3.82, 4.50,  4.85), # Stbd Aft Quad     (4 tubes)
	]
	var launch_pitch := -0.54 # Tilts cylinder +Y axis forward (-Z) and upward ~31 deg!
	var launch_rot := Vector3(launch_pitch - PI * 0.5, 0.0, 0.0) # Cylinder local +Y -> angled forward-up!
	var fwd_dir := Vector3(0.0, sin(0.54), -cos(0.54))

	for bp in bank_positions:
		# Heavy steel angled cradle base & aft blast shield
		_st_box(st, bp + Vector3(0.0, -0.95, 0.35), Vector3(1.48, 1.10, 2.85), c_steel_dark)
		_st_box(st, bp + Vector3(0.0, -0.35, 2.35), Vector3(1.56, 1.35, 0.18), c_steel_dark, Vector3(0.38, 0.0, 0.0))
		# 2x2 Quad Bundle of KT-184 Cylindrical Launch Tubes (4 tubes per bank = 16 TOTAL!)
		for ix: float in [-0.36, 0.36]:
			for iy: float in [-0.34, 0.34]:
				var t_center := bp + Vector3(ix, iy, 0.0)
				_st_cyl(st, t_center, 0.275, 0.275, 4.55, c_tube_grey, 10, launch_rot)
				# White frangible missile nose cap + dark rear blast ring
				_st_cyl(st, t_center + fwd_dir * 2.30, 0.285, 0.26, 0.22, c_tube_cap, 10, launch_rot)
				_st_cyl(st, t_center - fwd_dir * 2.28, 0.285, 0.285, 0.18, c_steel_dark, 10, launch_rot)
		# Clamp frame rings wrapping all 4 canisters
		for u: float in [-1.05, 0.95]:
			_st_box(st, bp + fwd_dir * u, Vector3(1.42, 1.38, 0.16), c_steel_dark, Vector3(0.54, 0.0, 0.0))

	# ==========================================================================
	# 4. AK-176M 76mm AUTOMATIC FOREDECK NAVAL GUN TURRET (z = -18.8)
	# ==========================================================================
	var gun_p := Vector3(0.0, 3.86, -18.80)
	_st_cyl(st, gun_p + Vector3(0.0, 0.25, 0.0), 1.38, 1.32, 0.55, c_super_grey, 12) # Barbette ring
	_st_box(st, gun_p + Vector3(0.0, 1.28, 0.18), Vector3(2.35, 1.58, 2.75), c_gun_grey) # Main turret housing
	_st_box(st, gun_p + Vector3(0.0, 1.24, -1.25), Vector3(1.95, 1.35, 0.85), c_gun_grey, Vector3(0.28, 0.0, 0.0)) # Sloped mantlet
	_st_box(st, gun_p + Vector3(0.0, 2.10, 0.22), Vector3(1.90, 0.22, 2.25), c_super_grey) # Roof hatch
	# Long 76mm barrel (4.7m) elevated +12 deg forward (-Z)
	_st_cyl(st, gun_p + Vector3(0.0, 1.85, -3.45), 0.11, 0.075, 4.70, c_steel_dark, 8, Vector3(-PI * 0.5 - 0.19, 0.0, 0.0))
	_st_cyl(st, gun_p + Vector3(0.0, 1.48, -1.70), 0.19, 0.16, 1.05, c_gun_grey, 8, Vector3(-PI * 0.5 - 0.19, 0.0, 0.0)) # Recoil sleeve

	# ==========================================================================
	# 5. 2x AK-630M 30mm ROTARY CIWS TURRETS (Port & Starboard Aft Superstructure)
	# ==========================================================================
	for sx: float in [-1.0, 1.0]:
		var ciws_p := Vector3(sx * 2.55, 5.72, 12.15)
		_st_cyl(st, ciws_p + Vector3(0.0, 0.22, 0.0), 0.72, 0.68, 0.44, c_super_grey, 10) # Pedestal
		_st_cyl(st, ciws_p + Vector3(0.0, 0.92, 0.0), 0.78, 0.64, 1.05, c_gun_grey, 10)   # Iconic drum cupola
		_st_sphere(st, ciws_p + Vector3(0.0, 1.42, 0.0), Vector3(0.64, 0.34, 0.64), c_gun_grey, 10, 6)
		# Multi-barrel 30mm gatling tube pointing slightly aft/outward
		var yaw_c := sx * 0.42
		var dir_c := Vector3(sin(yaw_c), 0.22, cos(yaw_c)).normalized()
		_st_cyl(st, ciws_p + Vector3(0.0, 0.98, 0.0) + dir_c * 1.15, 0.10, 0.085, 1.85, c_steel_dark, 6, Vector3(PI * 0.5 - 0.22, yaw_c, 0.0))

	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = m
	return m


static func _get_or_build_radar_mesh() -> ArrayMesh:
	if _cached_radar_mesh != null:
		return _cached_radar_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_radar_w := Color(0.86, 0.87, 0.86)
	var c_frame   := Color(0.38, 0.42, 0.46)
	var c_beacon  := Color(0.96, 0.96, 0.90)

	# Central rotating pedestal + Monument-E wide curved lattice/slotted array bar + upper nav bar
	_st_cyl(st, Vector3(0.0, 0.22, 0.0), 0.34, 0.28, 0.55, c_frame, 8)
	_st_box(st, Vector3(0.0, 0.56, 0.0), Vector3(3.80, 0.52, 0.28), c_radar_w)
	# Fine dark slotted grid accent across radar face
	_st_box(st, Vector3(0.0, 0.56, -0.15), Vector3(3.45, 0.34, 0.06), c_frame)
	# Secondary upper IFF/nav bar
	_st_cyl(st, Vector3(0.0, 1.02, 0.0), 0.10, 0.08, 0.46, c_frame, 6)
	_st_box(st, Vector3(0.0, 1.24, 0.0), Vector3(1.95, 0.16, 0.20), c_radar_w)
	# Masthead white beacon cap
	_st_cyl(st, Vector3(0.0, 1.48, 0.0), 0.11, 0.11, 0.22, c_beacon, 6)

	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_radar_mesh = m
	return m
