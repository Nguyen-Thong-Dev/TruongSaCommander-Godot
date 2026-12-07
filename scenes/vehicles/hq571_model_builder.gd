extends RefCounted
class_name HQ571ModelBuilder

## V5.0 Wave 3 — Vietnam People's Navy Transport Ship HQ-571 Truong Sa (Class K122, Brigade 955)
## Specifications: Length 68.0m (bow -Z, stern +Z), Beam 12.6m, Draft -3.0m, NO helideck!
## Authentic silhouette:
## - Smooth 20-station curved steel hull with protruding bulbous bow, deep red underwater hull,
##   black boot-top waterline, thin Navy blue accent stripe, ivory-white topsides & bow/stern bulwarks
## - Symmetrical 4-tier passenger/delegation superstructure with rows of cabin windows,
##   continuous white deck railings, wide panoramic bridge front, port/stbd bridge wings
## - Upright single funnel aft of bridge bearing Vietnam National Flag & Navy Emblem
## - White lattice radar mast tower with rotating radar bar (radar_pivot)
## - Forward cargo hold hatch cover, anchor windlass & 2 rotating hydraulic cargo cranes (crane_pivots)
## - 2 CQ transfer launches suspended on port & starboard gravity davits + white liferaft canisters
## - Mooring rig (4 taut hawsers + lowering passenger gangway aligned to Mainland Port z=-32.0 / bollards z=-32.9)
## - Lateral thruster foam patches for realistic sideways berthing & unberthing
##
## Metal iOS 60 FPS Guardrails:
## - < 8 Draw Calls underway (1 static hull/superstructure + 1 markings/emblems atlas + 1 nav lights
##   + 1 radar + 2 cranes + 1 stern flag = 7 DC!), 0 interiors, 0 dynamic lights, cast_shadow OFF,
##   matte PBR (roughness 0.78, metallic_specular 0.20).

const SHIP_LENGTH: float = 68.0
const SHIP_BEAM: float = 12.6
const SHIP_HALF_BEAM: float = 6.30
const SHIP_DRAFT: float = -3.00

static var _cached_hull_mesh: ArrayMesh = null
static var _cached_markings_mesh: ArrayMesh = null
static var _cached_nav_lights_mesh: ArrayMesh = null
static var _cached_radar_mesh: ArrayMesh = null
static var _cached_crane_mesh: ArrayMesh = null
static var _cached_ropes_mesh: ArrayMesh = null
static var _cached_gangway_mesh: ArrayMesh = null
static var _cached_thruster_port_mesh: ArrayMesh = null
static var _cached_thruster_stbd_mesh: ArrayMesh = null

static var _cached_hull_mat: StandardMaterial3D = null
static var _cached_markings_mat: StandardMaterial3D = null
static var _cached_nav_mat: StandardMaterial3D = null
static var _cached_rope_mat: StandardMaterial3D = null
static var _cached_gangway_mat: StandardMaterial3D = null


static func _get_hull_mat() -> StandardMaterial3D:
	if _cached_hull_mat != null:
		return _cached_hull_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.78
	m.metallic = 0.08
	m.metallic_specular = 0.20
	var nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.32
		m.uv1_scale = Vector3(0.24, 0.24, 0.24)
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
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.84
	m.metallic = 0.0
	m.metallic_specular = 0.18
	_cached_rope_mat = m
	return m


static func _get_gangway_mat() -> StandardMaterial3D:
	if _cached_gangway_mat != null:
		return _cached_gangway_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.82
	m.metallic = 0.06
	m.metallic_specular = 0.20
	_cached_gangway_mat = m
	return m


static func _create_thruster_foam_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.92, 0.97, 1.0, 0.0)
	var foam_tex := WorldBuilderUtils.load_tex("ocean_foam.png")
	if foam_tex != null:
		m.albedo_texture = foam_tex
	else:
		m.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Spawns complete HQ-571 Truong Sa (K122) procedural vessel hierarchy under `parent`.
## Returns dictionary:
## {
##   "root": Node3D,
##   "radar_pivot": Node3D,
##   "crane_pivots": Array[Node3D],
##   "mooring_rig": { "root": Node3D, "ropes": MeshInstance3D, "gangway_pivot": Node3D, "gangway_collider": CollisionShape3D },
##   "thruster_foam": { "port_mesh": MeshInstance3D, "port_mat": StandardMaterial3D, "stbd_mesh": MeshInstance3D, "stbd_mat": StandardMaterial3D }
## }
static func build_hq571(parent: Node3D, pier_y: float = 2.85) -> Dictionary:
	var root := Node3D.new()
	root.name = "HQ571Model"
	parent.add_child(root)

	# 1. Shared cached Main Hull + 4-Tier Superstructure + Funnel + Mast + Davits/CQ Boats + Windlass (1 DC!)
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "HQ571HullMesh"
	hull_mi.mesh = _get_or_build_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 2600.0
	hull_mi.visibility_range_end_margin = 180.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(hull_mi)

	# 2. Batched Hull Markings (571 Port/Stbd + HQ-571 TRUONG SA Stern + Funnel Vietnam Flag & Navy Emblem) (1 DC!)
	var mark_mi := MeshInstance3D.new()
	mark_mi.name = "HQ571MarkingsAndEmblems"
	mark_mi.mesh = _get_or_build_markings_mesh()
	mark_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark_mi.visibility_range_end = 900.0
	mark_mi.visibility_range_end_margin = 80.0
	mark_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	root.add_child(mark_mi)

	# 3. Emissive Navigation Light Beads (0 dynamic lights! 1 DC!)
	var nav_mi := MeshInstance3D.new()
	nav_mi.name = "HQ571NavLights"
	nav_mi.mesh = _get_or_build_nav_lights_mesh()
	nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nav_mi.visibility_range_end = 1800.0
	root.add_child(nav_mi)

	# 4. Rotating Radar Bar atop White Lattice Radar Mast (1 DC!)
	var radar_pivot := Node3D.new()
	radar_pivot.name = "HQ571RadarPivot"
	radar_pivot.position = Vector3(0.0, 21.85, -1.20)
	root.add_child(radar_pivot)

	var radar_mi := MeshInstance3D.new()
	radar_mi.name = "HQ571RadarBar"
	radar_mi.mesh = _get_or_build_radar_mesh()
	radar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radar_mi.visibility_range_end = 1100.0
	radar_pivot.add_child(radar_mi)

	# 5. Two Rotating Hydraulic Forward Cargo Cranes (2 DC sharing 1 cached ArrayMesh!)
	# Crane 0 on Starboard waist (x=+4.10, z=-14.2) slews cargo directly onto Mainland Quay when berthed!
	# Crane 1 on Port forward waist (x=-4.10, z=-19.2) handles forward hold pallets!
	var crane_mesh := _get_or_build_crane_mesh()
	var crane_pivots: Array[Node3D] = []
	var crane_specs: Array[Array] = [
		["HQ571CargoCrane_Stbd", Vector3( 4.10, 4.25, -14.20)],
		["HQ571CargoCrane_Port", Vector3(-4.10, 4.25, -19.20)],
	]
	for spec: Array in crane_specs:
		var cp := Node3D.new()
		cp.name = str(spec[0])
		cp.position = spec[1] as Vector3
		root.add_child(cp)

		var cmi := MeshInstance3D.new()
		cmi.name = "CraneMesh"
		cmi.mesh = crane_mesh
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cmi.visibility_range_end = 1200.0
		cp.add_child(cmi)
		crane_pivots.append(cp)

	# 6. Waving Vietnam National Flag at Stern Jackstaff (shared wind shader, 1 DC!)
	var flag := WorldBuilderUtils.add_vietnam_flag(root, Vector3(0.0, 7.65, 33.15), 2.55, 1.70, false)
	flag.rotation.y = PI * 0.5
	flag.visibility_range_end = 680.0

	# 7. Mooring Rig (4 taut hawsers + lowering passenger gangway aligned to Mainland Port z=-32.0 & bollards z=-32.9)
	# Built in ship-local space for exact alignment when berthed at (-66.0, 0.0, -24.8), yaw = PI * 0.5!
	var mooring_root := Node3D.new()
	mooring_root.name = "HQ571MooringRig"
	root.add_child(mooring_root)

	var ropes_mi := MeshInstance3D.new()
	ropes_mi.name = "HQ571MooringRopes"
	ropes_mi.mesh = _get_or_build_ropes_mesh(pier_y)
	ropes_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ropes_mi.visibility_range_end = 300.0
	ropes_mi.visible = false
	mooring_root.add_child(ropes_mi)

	# Starboard Boarding Gangway anchored at local (6.05, 3.45, +7.0) -> world (-59.0, 3.45, -30.85)
	# Extends 2.48m along local +X to world (-59.0, 2.90, -33.33), clearing Mainland Quay edge (z=-32.0) & curb (-32.22),
	# cleanly centered between bollards (-64.0 & -54.0) right in front of Mainland Terminal (-56.0)!
	var gw_pivot := Node3D.new()
	gw_pivot.name = "HQ571PassengerGangway"
	gw_pivot.position = Vector3(6.05, 3.55, 7.0)
	gw_pivot.rotation.z = PI * 0.46
	gw_pivot.visible = false
	mooring_root.add_child(gw_pivot)

	var gw_mi := MeshInstance3D.new()
	gw_mi.name = "GangwayMesh"
	gw_mi.mesh = _get_or_build_gangway_mesh()
	gw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gw_mi.visibility_range_end = 300.0
	gw_pivot.add_child(gw_mi)

	var gw_sb := StaticBody3D.new()
	gw_sb.name = "HQ571GangwayColliderBody"
	gw_sb.collision_layer = 1
	gw_sb.collision_mask = 0
	var gw_col := CollisionShape3D.new()
	var gw_sh := BoxShape3D.new()
	gw_sh.size = Vector3(2.90, 0.18, 2.04)
	gw_col.shape = gw_sh
	gw_col.position = Vector3(1.24, 0.0, 0.0)
	gw_col.disabled = true
	gw_sb.add_child(gw_col)
	gw_pivot.add_child(gw_sb)

	# 8. Lateral Bow & Stern Thruster Foam Plumes (visible strictly during berthing_lateral / departing!)
	var foam_port_mat := _create_thruster_foam_mat()
	var foam_port_mi := MeshInstance3D.new()
	foam_port_mi.name = "ThrusterFoamPort"
	foam_port_mi.mesh = _get_or_build_thruster_foam_mesh(-1.0)
	foam_port_mi.material_override = foam_port_mat
	foam_port_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam_port_mi.visibility_range_end = 520.0
	foam_port_mi.visible = false
	root.add_child(foam_port_mi)

	var foam_stbd_mat := _create_thruster_foam_mat()
	var foam_stbd_mi := MeshInstance3D.new()
	foam_stbd_mi.name = "ThrusterFoamStbd"
	foam_stbd_mi.mesh = _get_or_build_thruster_foam_mesh(1.0)
	foam_stbd_mi.material_override = foam_stbd_mat
	foam_stbd_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam_stbd_mi.visibility_range_end = 520.0
	foam_stbd_mi.visible = false
	root.add_child(foam_stbd_mi)

	return {
		"root": root,
		"radar_pivot": radar_pivot,
		"crane_pivots": crane_pivots,
		"mooring_rig": {
			"root": mooring_root,
			"ropes": ropes_mi,
			"gangway_pivot": gw_pivot,
			"gangway_collider": gw_col,
		},
		"thruster_foam": {
			"port_mesh": foam_port_mi,
			"port_mat": foam_port_mat,
			"stbd_mesh": foam_stbd_mi,
			"stbd_mat": foam_stbd_mat,
		},
	}


# ==============================================================================
# SURFACE TOOL GEOMETRY HELPERS (Zero-allocation static builders)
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


static func _st_railing_run(st: SurfaceTool, pts: Array[Vector3], height: float, col: Color, stanchion_step: float = 2.4) -> void:
	for i in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var seg_len := a.distance_to(b)
		if seg_len < 0.05:
			continue
		_st_beam(st, a + Vector3(0.0, height, 0.0), b + Vector3(0.0, height, 0.0), 0.055, 0.055, col)
		_st_beam(st, a + Vector3(0.0, height * 0.52, 0.0), b + Vector3(0.0, height * 0.52, 0.0), 0.04, 0.04, col)
		var count := maxi(1, int(ceil(seg_len / stanchion_step)))
		for k in range(count + 1):
			if i > 0 and k == 0:
				continue
			var sp := a.lerp(b, float(k) / float(count))
			_st_box(st, sp + Vector3(0.0, height * 0.5, 0.0), Vector3(0.045, height, 0.045), col)


static func _st_rope_span(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, sag: float, col_a: Color, col_b: Color) -> void:
	const SEGS := 6
	const RING := 6
	var pts: Array[Vector3] = []
	for i in range(SEGS + 1):
		var u := float(i) / float(SEGS)
		var p := a.lerp(b, u)
		p.y -= 4.0 * sag * u * (1.0 - u)
		pts.append(p)
	var rings: Array[Array] = []
	for i in range(pts.size()):
		var tang := (pts[1] - pts[0]).normalized() if i == 0 else ((pts[i] - pts[i - 1]).normalized() if i == pts.size() - 1 else (pts[i + 1] - pts[i - 1]).normalized())
		var up_ref := Vector3.RIGHT if absf(tang.y) > 0.95 else Vector3.UP
		var side := tang.cross(up_ref).normalized()
		var ortho := side.cross(tang).normalized()
		var ring: Array[Vector3] = []
		for r in range(RING):
			var ang := (float(r) / float(RING)) * TAU
			ring.append(pts[i] + (side * cos(ang) + ortho * sin(ang)) * radius)
		rings.append(ring)
	for i in range(SEGS):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for r in range(RING):
			var rn := (r + 1) % RING
			var c := col_a if ((i + r) % 2 == 0) else col_b
			_st_quad(st, r0[rn] as Vector3, r1[rn] as Vector3, r1[r] as Vector3, r0[r] as Vector3, c)


static func _st_bollard_wrap(st: SurfaceTool, center: Vector3, rad: float, tube_r: float, col: Color) -> void:
	const SEG := 10
	for i in range(SEG):
		var a0 := (float(i) / float(SEG)) * TAU
		var a1 := (float(i + 1) / float(SEG)) * TAU
		var p0 := center + Vector3(cos(a0) * rad, 0.0, sin(a0) * rad)
		var p1 := center + Vector3(cos(a1) * rad, 0.0, sin(a1) * rad)
		var d := p1 - p0
		var mid := (p0 + p1) * 0.5
		var yaw := atan2(d.x, d.z)
		_st_box(st, mid, Vector3(tube_r * 2.0, tube_r * 2.2, d.length() + 0.02), col, Vector3(0.0, yaw, 0.0))


# ==============================================================================
# 1. MAIN CACHED HQ-571 HULL + 4-TIER SUPERSTRUCTURE + FUNNEL + MAST + CQ BOATS
# ==============================================================================
static func _get_or_build_hull_mesh() -> ArrayMesh:
	if _cached_hull_mesh != null:
		return _cached_hull_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Authentic Vietnam People's Navy K122 HQ-571 Truong Sa Color Palette (AgX matte PBR calibrated!)
	var c_hull_red   := Color(0.45, 0.12, 0.10)  # Deep oxide-red anti-fouling lower hull
	var c_boottop    := Color(0.11, 0.12, 0.13)  # Crisp black boot-top waterline band
	var c_white      := Color(0.89, 0.89, 0.86)  # Ivory-white Navy topsides & superstructure
	var c_white_trim := Color(0.84, 0.85, 0.83)  # Subtle panel contrast / bulwark inner face
	var c_navy_blue  := Color(0.11, 0.25, 0.46)  # Crisp thin Vietnam Navy blue stripe & trim
	var c_deck_green := Color(0.27, 0.36, 0.34)  # Marine green-grey anti-slip weather deck
	var c_deck_dark  := Color(0.23, 0.28, 0.31)  # Working cargo & mooring deck
	var c_hatch_blue := Color(0.30, 0.38, 0.44)  # Corrugated steel cargo hatch cover
	var c_glass      := Color(0.08, 0.16, 0.23)  # Dark marine tinted bridge & cabin glazing
	var c_steel_dark := Color(0.18, 0.21, 0.24)  # Anchors, exhaust pipes, windlass, mooring bitts
	var c_funnel_red := Color(0.68, 0.15, 0.13)  # Funnel top red identification band
	var c_brass      := Color(0.68, 0.54, 0.24)  # Twin bronze propellers
	var c_buoy_org   := Color(0.85, 0.30, 0.12)  # Lifebuoys & rescue trim
	var c_cq_blue    := Color(0.14, 0.30, 0.52)  # CQ transfer launch cabin & hull stripe
	var c_crate_tan  := Color(0.66, 0.52, 0.32)  # Lashed supply crates on foredeck
	var c_crate_blue := Color(0.18, 0.36, 0.56)  # Navy supply container

	# --------------------------------------------------------------------------
	# A. SMOOTH 20-STATION CURVED STEEL HULL (Length 68.0m, Beam 12.6m, Draft -3.0m)
	#    Each station: [z, half_keel, half_bilge, half_wl, half_deck, deck_y]
	# --------------------------------------------------------------------------
	var stations: Array[Array] = [
		[-34.00, 0.04, 0.06, 0.09, 0.18, 5.55], # Sharp raked stem tip
		[-32.20, 0.12, 0.36, 0.72, 1.55, 5.42],
		[-29.80, 0.34, 1.05, 1.85, 3.10, 5.28],
		[-26.80, 0.85, 2.05, 3.15, 4.48, 5.14],
		[-23.50, 1.65, 3.25, 4.38, 5.42, 4.88], # Forecastle sheer sweep
		[-19.80, 2.58, 4.35, 5.32, 6.02, 4.35],
		[-15.50, 3.42, 5.15, 5.95, 6.26, 4.25],
		[-10.50, 3.92, 5.62, 6.22, 6.30, 4.25], # Full beam 12.60m
		[ -5.00, 4.15, 5.82, 6.30, 6.30, 4.25],
		[  0.50, 4.18, 5.85, 6.30, 6.30, 4.25],
		[  6.00, 4.12, 5.80, 6.28, 6.30, 4.25],
		[ 11.50, 3.92, 5.65, 6.20, 6.28, 4.25],
		[ 16.50, 3.55, 5.32, 5.98, 6.18, 4.28],
		[ 21.00, 3.00, 4.78, 5.62, 5.96, 4.32],
		[ 25.00, 2.35, 4.05, 5.12, 5.62, 4.36],
		[ 28.50, 1.68, 3.22, 4.48, 5.14, 4.40],
		[ 31.20, 1.05, 2.35, 3.72, 4.42, 4.43],
		[ 33.00, 0.58, 1.48, 2.68, 3.35, 4.45],
		[ 34.00, 0.32, 0.88, 1.85, 2.42, 4.46], # Rounded cruiser stern transom
	]

	var y_keel := SHIP_DRAFT      # -3.00m
	var y_bilge := -1.55          # Rounded bilge turn
	var y_red_top := 0.05         # Waterline oxide-red cut
	var y_boot_top := 0.72        # Black boot-top waterline band top
	var y_stripe_bot := 1.04      # Thin crisp Navy blue stripe bottom
	var y_stripe_top := 1.32      # Thin crisp Navy blue stripe top

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0: float = s0[0]; var bk0: float = s0[1]; var bb0: float = s0[2]; var bw0: float = s0[3]; var bd0: float = s0[4]; var dy0: float = s0[5]
		var z1: float = s1[0]; var bk1: float = s1[1]; var bb1: float = s1[2]; var bw1: float = s1[3]; var bd1: float = s1[4]; var dy1: float = s1[5]

		var b_boot0 := lerpf(bw0, bd0, 0.16)
		var b_boot1 := lerpf(bw1, bd1, 0.16)
		var b_sb0 := lerpf(bw0, bd0, 0.24)
		var b_sb1 := lerpf(bw1, bd1, 0.24)
		var b_st0 := lerpf(bw0, bd0, 0.31)
		var b_st1 := lerpf(bw1, bd1, 0.31)

		# Flat keel bottom (-Y outward normal)
		_st_quad(st, Vector3(-bk0, y_keel, z0), Vector3(-bk1, y_keel, z1), Vector3(bk1, y_keel, z1), Vector3(bk0, y_keel, z0), c_hull_red)

		# Starboard (+X) curved strakes (6 vertical bands: keel->bilge->red->boot->white->stripe->white)
		_st_quad(st, Vector3(bk1, y_keel, z1), Vector3(bb1, y_bilge, z1), Vector3(bb0, y_bilge, z0), Vector3(bk0, y_keel, z0), c_hull_red)
		_st_quad(st, Vector3(bb1, y_bilge, z1), Vector3(bw1, y_red_top, z1), Vector3(bw0, y_red_top, z0), Vector3(bb0, y_bilge, z0), c_hull_red)
		_st_quad(st, Vector3(bw1, y_red_top, z1), Vector3(b_boot1, y_boot_top, z1), Vector3(b_boot0, y_boot_top, z0), Vector3(bw0, y_red_top, z0), c_boottop)
		_st_quad(st, Vector3(b_boot1, y_boot_top, z1), Vector3(b_sb1, y_stripe_bot, z1), Vector3(b_sb0, y_stripe_bot, z0), Vector3(b_boot0, y_boot_top, z0), c_white)
		_st_quad(st, Vector3(b_sb1, y_stripe_bot, z1), Vector3(b_st1, y_stripe_top, z1), Vector3(b_st0, y_stripe_top, z0), Vector3(b_sb0, y_stripe_bot, z0), c_navy_blue)
		_st_quad(st, Vector3(b_st1, y_stripe_top, z1), Vector3(bd1, dy1, z1), Vector3(bd0, dy0, z0), Vector3(b_st0, y_stripe_top, z0), c_white)

		# Port (-X) curved strakes
		_st_quad(st, Vector3(-bk0, y_keel, z0), Vector3(-bb0, y_bilge, z0), Vector3(-bb1, y_bilge, z1), Vector3(-bk1, y_keel, z1), c_hull_red)
		_st_quad(st, Vector3(-bb0, y_bilge, z0), Vector3(-bw0, y_red_top, z0), Vector3(-bw1, y_red_top, z1), Vector3(-bb1, y_bilge, z1), c_hull_red)
		_st_quad(st, Vector3(-bw0, y_red_top, z0), Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_boot1, y_boot_top, z1), Vector3(-bw1, y_red_top, z1), c_boottop)
		_st_quad(st, Vector3(-b_boot0, y_boot_top, z0), Vector3(-b_sb0, y_stripe_bot, z0), Vector3(-b_sb1, y_stripe_bot, z1), Vector3(-b_boot1, y_boot_top, z1), c_white)
		_st_quad(st, Vector3(-b_sb0, y_stripe_bot, z0), Vector3(-b_st0, y_stripe_top, z0), Vector3(-b_st1, y_stripe_top, z1), Vector3(-b_sb1, y_stripe_bot, z1), c_navy_blue)
		_st_quad(st, Vector3(-b_st0, y_stripe_top, z0), Vector3(-bd0, dy0, z0), Vector3(-bd1, dy1, z1), Vector3(-b_st1, y_stripe_top, z1), c_white)

		# Weather deck surface
		var d_col := c_deck_dark if z0 < -8.0 or z0 >= 23.0 else c_deck_green
		_st_quad(st, Vector3(-bd0, dy0, z0), Vector3(bd0, dy0, z0), Vector3(bd1, dy1, z1), Vector3(-bd1, dy1, z1), d_col)

		# Continuous raised white hull bulwark (outer + inner face + cap rail; leaves open boarding gate on stbd z in [5.5, 8.5])
		var bul_h := 1.05 if z0 < -22.0 or z0 >= 24.0 else 0.96
		var is_stbd_gate := (z0 >= 5.5 and z1 <= 11.6)
		if not is_stbd_gate:
			_st_quad(st, Vector3(bd1, dy1, z1), Vector3(bd1, dy1 + bul_h, z1), Vector3(bd0, dy0 + bul_h, z0), Vector3(bd0, dy0, z0), c_white)
			_st_quad(st, Vector3(bd0 - 0.14, dy0, z0), Vector3(bd0 - 0.14, dy0 + bul_h, z0), Vector3(bd1 - 0.14, dy1 + bul_h, z1), Vector3(bd1 - 0.14, dy1, z1), c_white_trim)
			_st_quad(st, Vector3(bd0 - 0.16, dy0 + bul_h, z0), Vector3(bd0 + 0.02, dy0 + bul_h, z0), Vector3(bd1 + 0.02, dy1 + bul_h, z1), Vector3(bd1 - 0.16, dy1 + bul_h, z1), c_white)
		_st_quad(st, Vector3(-bd0, dy0, z0), Vector3(-bd0, dy0 + bul_h, z0), Vector3(-bd1, dy1 + bul_h, z1), Vector3(-bd1, dy1, z1), c_white)
		_st_quad(st, Vector3(-bd1 + 0.14, dy1, z1), Vector3(-bd1 + 0.14, dy1 + bul_h, z1), Vector3(-bd0 + 0.14, dy0 + bul_h, z0), Vector3(-bd0 + 0.14, dy0, z0), c_white_trim)
		_st_quad(st, Vector3(-bd0 - 0.02, dy0 + bul_h, z0), Vector3(-bd0 + 0.16, dy0 + bul_h, z0), Vector3(-bd1 + 0.16, dy1 + bul_h, z1), Vector3(-bd1 - 0.02, dy1 + bul_h, z1), c_white)

	# Close bow stem tip (-Z)
	var sf: Array = stations[0]
	var fz: float = sf[0]; var fbk: float = sf[1]; var fbb: float = sf[2]; var fbw: float = sf[3]; var fbd: float = sf[4]; var fdy: float = sf[5]
	_st_quad(st, Vector3(-fbk, y_keel, fz), Vector3(fbk, y_keel, fz), Vector3(fbb, y_bilge, fz), Vector3(-fbb, y_bilge, fz), c_hull_red)
	_st_quad(st, Vector3(-fbb, y_bilge, fz), Vector3(fbb, y_bilge, fz), Vector3(fbw, y_red_top, fz), Vector3(-fbw, y_red_top, fz), c_hull_red)
	_st_quad(st, Vector3(-fbw, y_red_top, fz), Vector3(fbw, y_red_top, fz), Vector3(fbd, fdy + 1.05, fz), Vector3(-fbd, fdy + 1.05, fz), c_white)

	# Protruding Smooth Bulbous Bow (deep red underwater dome protruding cleanly to z=-35.1m!)
	_st_sphere(st, Vector3(0.0, -1.55, -33.25), Vector3(1.18, 1.32, 2.05), c_hull_red, 14, 10)
	_st_cyl(st, Vector3(0.0, -1.55, -31.80), 1.15, 1.25, 2.60, c_hull_red, 12, Vector3(PI * 0.5, 0.0, 0.0))

	# Close rounded cruiser stern (+Z)
	var sl: Array = stations[stations.size() - 1]
	var lz: float = sl[0]; var lbk: float = sl[1]; var lbb: float = sl[2]; var lbw: float = sl[3]; var lbd: float = sl[4]; var ldy: float = sl[5]
	var lb_boot := lerpf(lbw, lbd, 0.16)
	var lb_sb := lerpf(lbw, lbd, 0.24)
	var lb_st := lerpf(lbw, lbd, 0.31)
	_st_quad(st, Vector3(-lbk, y_keel, lz), Vector3(-lbb, y_bilge, lz), Vector3(lbb, y_bilge, lz), Vector3(lbk, y_keel, lz), c_hull_red)
	_st_quad(st, Vector3(-lbb, y_bilge, lz), Vector3(-lbw, y_red_top, lz), Vector3(lbw, y_red_top, lz), Vector3(lbb, y_bilge, lz), c_hull_red)
	_st_quad(st, Vector3(-lbw, y_red_top, lz), Vector3(-lb_boot, y_boot_top, lz), Vector3(lb_boot, y_boot_top, lz), Vector3(lbw, y_red_top, lz), c_boottop)
	_st_quad(st, Vector3(-lb_boot, y_boot_top, lz), Vector3(-lb_sb, y_stripe_bot, lz), Vector3(lb_sb, y_stripe_bot, lz), Vector3(lb_boot, y_boot_top, lz), c_white)
	_st_quad(st, Vector3(-lb_sb, y_stripe_bot, lz), Vector3(-lb_st, y_stripe_top, lz), Vector3(lb_st, y_stripe_top, lz), Vector3(lb_sb, y_stripe_bot, lz), c_navy_blue)
	_st_quad(st, Vector3(-lb_st, y_stripe_top, lz), Vector3(-lbd, ldy + 1.05, lz), Vector3(lbd, ldy + 1.05, lz), Vector3(lb_st, y_stripe_top, lz), c_white)

	# Subtle Hull Rubbing Strake Belting + Recessed Bow Anchors + Thruster Tunnel Markings
	for sx: float in [-1.0, 1.0]:
		# Hull fender belting along midship sheer
		_st_box(st, Vector3(sx * 6.32, 3.65, 2.0), Vector3(0.14, 0.22, 34.0), c_steel_dark)
		# Hawsepipe pocket & tucked bower anchor on flared bow
		_st_box(st, Vector3(sx * 2.52, 3.72, -29.2), Vector3(0.28, 0.85, 0.56), c_steel_dark, Vector3(0.0, sx * 0.42, 0.0))
		_st_box(st, Vector3(sx * 2.60, 3.25, -29.1), Vector3(0.24, 0.42, 0.92), c_steel_dark, Vector3(0.0, sx * 0.42, 0.0))
		# Bow & Stern lateral thruster openings just below waterline
		_st_cyl(st, Vector3(sx * 2.75, -1.05, -24.5), 0.58, 0.58, 0.25, c_steel_dark, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(sx * 3.85, -1.10,  26.2), 0.48, 0.48, 0.25, c_steel_dark, 10, Vector3(0.0, 0.0, PI * 0.5))

	# Twin Underwater Shafts, Bronze Propellers & Twin Rudders
	for px: float in [-2.35, 2.35]:
		_st_cyl(st, Vector3(px, -2.05, 27.2), 0.16, 0.16, 6.2, c_steel_dark, 6, Vector3(PI * 0.5 - 0.05, 0.0, 0.0))
		_st_cyl(st, Vector3(px, -2.18, 30.3), 0.26, 0.18, 0.65, c_brass, 8, Vector3(PI * 0.5, 0.0, 0.0))
		for bi in range(4):
			var ba := float(bi) * (PI * 0.5)
			_st_box(st, Vector3(px + cos(ba) * 0.64, -2.18 + sin(ba) * 0.64, 30.25), Vector3(0.70, 0.28, 0.08), c_brass, Vector3(0.0, 0.0, ba + 0.35))
		_st_box(st, Vector3(px, -1.95, 32.1), Vector3(0.18, 1.55, 1.45), c_hull_red)

	# --------------------------------------------------------------------------
	# B. FORECASTLE & FORWARD CARGO DECK (z in [-33.5..-7.5])
	# --------------------------------------------------------------------------
	# Forecastle raised breakwater, twin anchor windlass & mooring bitts
	_st_box(st, Vector3(0.0, 5.58, -24.8), Vector3(7.6, 0.85, 0.32), c_white, Vector3(0.22, 0.0, 0.0)) # Wave breakwater
	_st_box(st, Vector3(0.0, 5.58, -28.4), Vector3(2.80, 0.88, 1.35), c_steel_dark) # Anchor windlass base
	for sx: float in [-1.0, 1.0]:
		_st_cyl(st, Vector3(sx * 1.15, 5.88, -28.4), 0.44, 0.44, 0.68, c_steel_dark, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl(st, Vector3(sx * 1.95, 5.52, -29.8), 0.18, 0.18, 0.52, c_steel_dark, 8) # Bow bitts
		_st_cyl(st, Vector3(sx * 2.45, 5.52, -29.2), 0.18, 0.18, 0.52, c_steel_dark, 8)
		# Waist & stern mooring bitts
		_st_cyl(st, Vector3(sx * 5.75, 4.55, -16.5), 0.18, 0.18, 0.56, c_steel_dark, 8)
		_st_cyl(st, Vector3(sx * 5.75, 4.55,  18.0), 0.18, 0.18, 0.56, c_steel_dark, 8)
		_st_cyl(st, Vector3(sx * 4.35, 4.72,  30.8), 0.18, 0.18, 0.56, c_steel_dark, 8)
	# Forward bow jackstaff pole
	_st_cyl(st, Vector3(0.0, 7.20, -33.2), 0.055, 0.035, 3.40, c_white, 6)

	# Large Forward Cargo Hold Hatch Coaming & Corrugated Steel Hatch Cover (z in [-22.4..-11.4])
	_st_box(st, Vector3(0.0, 4.82, -16.9), Vector3(6.20, 1.14, 10.80), c_white_trim)
	_st_box(st, Vector3(0.0, 5.44, -16.9), Vector3(6.48, 0.24, 11.10), c_hatch_blue)
	for rib_i in range(7):
		var rz := lerpf(-21.8, -12.0, float(rib_i) / 6.0)
		_st_box(st, Vector3(0.0, 5.60, rz), Vector3(6.32, 0.10, 0.26), c_steel_dark)
	# Lashed Navy supply container & cargo crates atop forward hatch (authentic Truong Sa logistics cargo!)
	_st_box(st, Vector3(-1.35, 6.45, -14.8), Vector3(2.35, 1.65, 3.90), c_crate_blue)
	_st_box(st, Vector3( 1.45, 6.28, -15.2), Vector3(2.10, 1.32, 2.40), c_crate_tan)
	_st_box(st, Vector3( 1.35, 6.18, -18.6), Vector3(1.95, 1.12, 2.15), c_crate_tan)
	_st_box(st, Vector3(-1.35, 6.18, -19.2), Vector3(2.05, 1.12, 2.30), c_crate_tan)

	# 2 Crane Pedestal Foundations on Forward Deck Waist
	_st_cyl(st, Vector3( 4.10, 4.45, -14.20), 0.84, 0.78, 0.55, c_white, 12)
	_st_cyl(st, Vector3(-4.10, 4.45, -19.20), 0.84, 0.78, 0.55, c_white, 12)

	# --------------------------------------------------------------------------
	# C. SYMMETRICAL 4-TIER PASSENGER & DELEGATION SUPERSTRUCTURE (z in [-7.5..+24.0])
	#    NO HELIDECK! Authentic K122 white multi-deck cruise/troop transport profile!
	# --------------------------------------------------------------------------
	# === TIER 1: Main Deck Accommodation (Y = 4.25 .. 6.95, z in [-7.5 .. +23.5], width 10.2m) ===
	_st_box(st, Vector3(0.0, 5.60, 8.0), Vector3(10.10, 2.70, 31.0), c_white)
	# Tier 1 roof overhang (forms Tier 2 promenade walkway deck!)
	_st_box(st, Vector3(0.0, 7.02, 8.2), Vector3(11.80, 0.18, 32.0), c_deck_green)
	_st_box(st, Vector3(0.0, 6.95, 8.2), Vector3(11.96, 0.16, 32.16), c_white)
	# Recessed starboard boarding gangway shell-door threshold at z=+7.0
	_st_box(st, Vector3(6.24, 4.42, 7.0), Vector3(0.18, 1.92, 2.15), c_steel_dark)
	_st_box(st, Vector3(6.16, 3.50, 7.0), Vector3(0.45, 0.16, 2.25), c_white_trim)
	_st_box(st, Vector3(5.08, 5.32, 7.0), Vector3(0.14, 2.08, 2.15), c_steel_dark)
	_st_box(st, Vector3(5.12, 6.46, 7.0), Vector3(0.32, 0.18, 2.45), c_navy_blue) # Boarding awning brow
	# Tier 1 cabin windows + side deck doors + orange lifebuoys
	for sx: float in [-1.0, 1.0]:
		for wi in range(10):
			var wz := lerpf(-5.6, 21.2, float(wi) / 9.0)
			if sx > 0.0 and absf(wz - 7.0) < 1.8:
				continue
			_st_box(st, Vector3(sx * 5.08, 5.82, wz), Vector3(0.10, 0.72, 1.28), c_glass)
		# Forward face windows & watertight steel doors
		_st_box(st, Vector3(sx * 2.8, 5.82, -7.54), Vector3(1.55, 0.72, 0.10), c_glass)
		_st_box(st, Vector3(sx * 0.9, 5.42, -7.54), Vector3(0.86, 1.85, 0.10), c_white_trim)
		# Orange lifebuoys on side bulwarks
		for bz: float in [-3.5, 13.5, 22.0]:
			_st_cyl(st, Vector3(sx * 5.14, 5.40, bz), 0.36, 0.36, 0.14, c_buoy_org, 8, Vector3(0.0, 0.0, PI * 0.5))

	# === TIER 2: Passenger / Delegation Cabin Deck (Y = 7.11 .. 9.65, z in [-6.8 .. +21.2], width 9.4m) ===
	_st_box(st, Vector3(0.0, 8.38, 7.2), Vector3(9.40, 2.54, 28.0), c_white)
	# Subtle navy-blue horizontal trim stripe along Tier 2
	_st_box(st, Vector3(0.0, 7.36, 7.2), Vector3(9.48, 0.20, 28.08), c_navy_blue)
	# Tier 2 roof overhang (forms Tier 3 promenade walkway deck!)
	_st_box(st, Vector3(0.0, 9.72, 6.2), Vector3(10.80, 0.18, 28.2), c_deck_green)
	_st_box(st, Vector3(0.0, 9.65, 6.2), Vector3(10.96, 0.16, 28.36), c_white)
	# Tier 2 continuous cabin window row (9 large delegation cabin windows per side + forward observation windows)
	for sx: float in [-1.0, 1.0]:
		for wi in range(9):
			var wz := lerpf(-4.8, 19.0, float(wi) / 8.0)
			_st_box(st, Vector3(sx * 4.74, 8.62, wz), Vector3(0.10, 0.78, 1.48), c_glass)
		_st_box(st, Vector3(sx * 2.4, 8.62, -6.84), Vector3(2.40, 0.78, 0.10), c_glass)
	# Continuous white safety railings wrapping Tier 2 outer promenade deck (Y = 7.11)
	for sx: float in [-1.0, 1.0]:
		_st_railing_run(st, [
			Vector3(sx * 5.82, 7.11, -7.65),
			Vector3(sx * 5.82, 7.11, 24.05),
		], 1.02, c_white, 2.4)
	_st_railing_run(st, [
		Vector3(-5.82, 7.11, -7.65),
		Vector3( 5.82, 7.11, -7.65),
	], 1.02, c_white, 2.3)
	_st_railing_run(st, [
		Vector3(-5.82, 7.11, 24.05),
		Vector3( 5.82, 7.11, 24.05),
	], 1.02, c_white, 2.3)

	# === TIER 3: Officers & VIP Lounge Deck (Y = 9.81 .. 12.25, z in [-5.8 .. +16.2], width 8.4m) ===
	_st_box(st, Vector3(0.0, 11.03, 5.2), Vector3(8.40, 2.44, 22.0), c_white)
	_st_box(st, Vector3(0.0, 10.05, 5.2), Vector3(8.48, 0.18, 22.08), c_navy_blue)
	# Tier 3 roof (forms Bridge Deck floor + aft boat/funnel deck!)
	_st_box(st, Vector3(0.0, 12.32, 4.8), Vector3(9.40, 0.18, 23.0), c_deck_green)
	_st_box(st, Vector3(0.0, 12.25, 4.8), Vector3(9.56, 0.16, 23.16), c_white)
	# Tier 3 cabin windows (7 per side + panoramic forward VIP lounge strip)
	for sx: float in [-1.0, 1.0]:
		for wi in range(7):
			var wz := lerpf(-4.0, 14.0, float(wi) / 6.0)
			_st_box(st, Vector3(sx * 4.24, 11.24, wz), Vector3(0.10, 0.78, 1.56), c_glass)
	_st_box(st, Vector3(0.0, 11.24, -5.84), Vector3(6.80, 0.80, 0.10), c_glass)
	# Continuous white railings around Tier 3 outer walkway & open aft observation veranda (Y = 9.81)
	for sx: float in [-1.0, 1.0]:
		_st_railing_run(st, [
			Vector3(sx * 5.32, 9.81, -7.70),
			Vector3(sx * 5.32, 9.81, 20.15),
		], 1.02, c_white, 2.4)
	_st_railing_run(st, [
		Vector3(-5.32, 9.81, -7.70),
		Vector3( 5.32, 9.81, -7.70),
	], 1.02, c_white, 2.2)
	_st_railing_run(st, [
		Vector3(-5.32, 9.81, 20.15),
		Vector3( 5.32, 9.81, 20.15),
	], 1.02, c_white, 2.2)

	# === TIER 4: Panoramic Navigation Bridge & Open Bridge Wings (Y = 12.41 .. 14.95, z in [-5.2 .. +5.8]) ===
	_st_box(st, Vector3(0.0, 13.68, 0.45), Vector3(8.20, 2.54, 10.6), c_white)
	# Forward-raked panoramic bridge front bulkhead (-Z)
	_st_box(st, Vector3(0.0, 13.72, -5.05), Vector3(8.05, 2.48, 0.90), c_white, Vector3(-0.18, 0.0, 0.0))
	# Overhanging anti-glare sun visor brow atop panoramic bridge windows
	_st_box(st, Vector3(0.0, 14.92, -5.65), Vector3(8.60, 0.18, 1.15), c_white)
	# Bridge roof deck (Y = 15.02)
	_st_box(st, Vector3(0.0, 15.02, 0.25), Vector3(8.50, 0.20, 11.40), c_white)
	_st_box(st, Vector3(0.0, 15.13, 0.45), Vector3(7.90, 0.06, 10.60), c_deck_green)

	# Panoramic dark-tinted forward bridge windows (7 wide bays separated by slim crisp white mullions!)
	_st_box(st, Vector3(0.0, 14.00, -5.52), Vector3(7.45, 0.92, 0.12), c_glass, Vector3(-0.18, 0.0, 0.0))
	for mi_x: float in [-2.85, -1.90, -0.95, 0.0, 0.95, 1.90, 2.85]:
		_st_box(st, Vector3(mi_x, 14.00, -5.58), Vector3(0.085, 0.98, 0.14), c_white, Vector3(-0.18, 0.0, 0.0))
	# Side bridge panoramic glazing
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 4.14, 14.00, -2.60), Vector3(0.10, 0.92, 4.10), c_glass)
		_st_box(st, Vector3(sx * 4.14, 14.00,  2.40), Vector3(0.10, 0.78, 2.20), c_glass)

	# Port & Starboard Extended Bridge Wings (full 12.6m beam visibility for berthing!)
	for sx: float in [-1.0, 1.0]:
		# Wing deck floor & sloped underside support bracket
		_st_box(st, Vector3(sx * 5.20, 12.42, -3.20), Vector3(2.25, 0.22, 2.85), c_white)
		_st_box(st, Vector3(sx * 4.75, 11.88, -3.20), Vector3(1.45, 0.95, 2.40), c_white_trim, Vector3(0.0, 0.0, -sx * 0.42))
		# Wing solid windbreak bulwark (front + outer end) + dark windscreen lip
		_st_box(st, Vector3(sx * 5.20, 13.02, -4.56), Vector3(2.25, 1.05, 0.14), c_white)
		_st_box(st, Vector3(sx * 6.26, 13.02, -3.20), Vector3(0.14, 1.05, 2.85), c_white)
		_st_box(st, Vector3(sx * 5.20, 13.68, -4.56), Vector3(2.15, 0.34, 0.08), c_glass)
		# Wing thruster/rudder control console stand
		_st_box(st, Vector3(sx * 5.65, 12.98, -3.45), Vector3(0.55, 0.92, 0.50), c_steel_dark)
		# Navigation light housing box on wingtip
		_st_box(st, Vector3(sx * 6.32, 13.68, -3.75), Vector3(0.26, 0.36, 0.48), c_steel_dark)

	# Continuous white railings around Tier 4 outer aft deck & Bridge Roof (Y = 12.41 & Y = 15.13)
	for sx: float in [-1.0, 1.0]:
		_st_railing_run(st, [
			Vector3(sx * 4.62, 12.41,  6.10),
			Vector3(sx * 4.62, 12.41, 16.15),
		], 1.00, c_white, 2.4)
		_st_railing_run(st, [
			Vector3(sx * 4.16, 15.13, -5.00),
			Vector3(sx * 4.16, 15.13,  5.70),
		], 0.96, c_white, 2.4)
	_st_railing_run(st, [Vector3(-4.62, 12.41, 16.15), Vector3(4.62, 12.41, 16.15)], 1.00, c_white, 2.2)
	_st_railing_run(st, [Vector3(-4.16, 15.13, 5.70), Vector3(4.16, 15.13, 5.70)], 0.96, c_white, 2.2)

	# --------------------------------------------------------------------------
	# D. UPRIGHT SINGLE FUNNEL AFT OF BRIDGE (z in [+8.6..+13.8], Y = 12.4..18.2m)
	#    Vietnam Flag & Navy Emblem UV plaques sit flush on port/stbd flanks at x = +-1.66!
	# --------------------------------------------------------------------------
	# Funnel base machinery casing
	_st_box(st, Vector3(0.0, 13.45, 11.2), Vector3(4.40, 2.10, 6.20), c_white)
	# Tall sculpted upright single funnel stack (white with red top band & black soot cap)
	_st_box(st, Vector3(0.0, 15.85, 11.2), Vector3(3.26, 3.65, 4.95), c_white)
	# Aerodynamic curved leading & trailing fairings on funnel
	_st_cyl(st, Vector3(0.0, 15.85,  8.75), 1.60, 1.48, 3.65, c_white, 10)
	_st_cyl(st, Vector3(0.0, 15.85, 13.65), 1.56, 1.44, 3.65, c_white, 10)
	# Bold red identification band + black exhaust crown
	_st_box(st, Vector3(0.0, 17.85, 11.2), Vector3(3.16, 0.56, 4.82), c_funnel_red)
	_st_box(st, Vector3(0.0, 18.30, 11.2), Vector3(3.00, 0.42, 4.56), c_steel_dark)
	# Twin diesel exhaust uptakes + ventilation louvers
	for ez: float in [10.1, 12.3]:
		_st_cyl(st, Vector3(0.0, 18.75, ez), 0.46, 0.42, 0.85, c_steel_dark, 10)
	for sx: float in [-1.0, 1.0]:
		_st_box(st, Vector3(sx * 2.24, 13.55, 11.2), Vector3(0.10, 1.15, 4.20), c_steel_dark) # Air intake grille

	# --------------------------------------------------------------------------
	# E. WHITE LATTICE / MAST RADAR TOWER (z = -1.20, Y = 15.13 .. 22.80m)
	# --------------------------------------------------------------------------
	# Tapered bridge-top radar pedestal + white quad-leg lattice mast tower
	_st_box(st, Vector3(0.0, 15.95, -1.20), Vector3(2.40, 1.65, 2.20), c_white)
	var mast_base_y := 16.75
	var mast_top_y := 21.55
	for mx: float in [-1.0, 1.0]:
		for mz: float in [-1.0, 1.0]:
			var p_bot := Vector3(mx * 0.92, mast_base_y, -1.20 + mz * 0.82)
			var p_top := Vector3(mx * 0.36, mast_top_y, -1.20 + mz * 0.34)
			_st_beam(st, p_bot, p_top, 0.11, 0.11, c_white)
	# Crisp X-bracing diagonals along 3 bays of lattice tower
	for bay in range(3):
		var u0 := float(bay) / 3.0
		var u1 := float(bay + 1) / 3.0
		var y0 := lerpf(mast_base_y, mast_top_y, u0)
		var y1 := lerpf(mast_base_y, mast_top_y, u1)
		var rx0 := lerpf(0.92, 0.36, u0); var rx1 := lerpf(0.92, 0.36, u1)
		var rz0 := lerpf(0.82, 0.34, u0); var rz1 := lerpf(0.82, 0.34, u1)
		# Horizontal collar ring
		_st_beam(st, Vector3(-rx1, y1, -1.20 - rz1), Vector3( rx1, y1, -1.20 - rz1), 0.065, 0.065, c_white)
		_st_beam(st, Vector3(-rx1, y1, -1.20 + rz1), Vector3( rx1, y1, -1.20 + rz1), 0.065, 0.065, c_white)
		_st_beam(st, Vector3(-rx1, y1, -1.20 - rz1), Vector3(-rx1, y1, -1.20 + rz1), 0.065, 0.065, c_white)
		_st_beam(st, Vector3( rx1, y1, -1.20 - rz1), Vector3( rx1, y1, -1.20 + rz1), 0.065, 0.065, c_white)
		# Diagonal cross-braces on front/back/sides
		_st_beam(st, Vector3(-rx0, y0, -1.20 - rz0), Vector3( rx1, y1, -1.20 - rz1), 0.055, 0.055, c_white)
		_st_beam(st, Vector3( rx0, y0, -1.20 + rz0), Vector3(-rx1, y1, -1.20 + rz1), 0.055, 0.055, c_white)
		_st_beam(st, Vector3(-rx0, y0, -1.20 - rz0), Vector3(-rx1, y1, -1.20 + rz1), 0.055, 0.055, c_white)
		_st_beam(st, Vector3( rx0, y0, -1.20 + rz0), Vector3( rx1, y1, -1.20 - rz1), 0.055, 0.055, c_white)

	# Mast cross-platforms, yardarms, SATCOM radomes & topmast whip
	_st_box(st, Vector3(0.0, 18.65, -1.20), Vector3(2.85, 0.16, 1.95), c_white)
	_st_box(st, Vector3(0.0, 19.95, -1.20), Vector3(6.80, 0.12, 0.14), c_white) # Wide signal yardarm
	_st_box(st, Vector3(0.0, 21.62, -1.20), Vector3(1.55, 0.22, 1.45), c_white) # Radar pedestal cap
	_st_cyl(st, Vector3(0.0, 22.85, -1.95), 0.04, 0.02, 2.55, c_white, 6)       # Forward lightning/VHF mast
	for sx: float in [-1.0, 1.0]:
		# Twin white SATCOM communication domes on bridge roof & mast wings
		_st_cyl(st, Vector3(sx * 2.85, 15.55, 2.80), 0.36, 0.32, 0.85, c_white, 8)
		_st_sphere(st, Vector3(sx * 2.85, 16.38, 2.80), Vector3(0.68, 0.68, 0.68), c_white, 10, 7)
		_st_sphere(st, Vector3(sx * 1.15, 19.05, -1.20), Vector3(0.38, 0.38, 0.38), c_white, 8, 6)
		# Tall VHF whip antennas
		_st_cyl(st, Vector3(sx * 3.15, 21.20, -1.20), 0.03, 0.015, 2.80, c_steel_dark, 5)

	# --------------------------------------------------------------------------
	# F. 2 CQ TRANSFER LAUNCHES ON PORT & STARBOARD GRAVITY DAVITS + LIFERAFTS
	# --------------------------------------------------------------------------
	for sx: float in [-1.0, 1.0]:
		var cq_x := sx * 5.38
		var cq_y := 8.55
		var cq_z := 12.60
		# Twin curved steel gravity davit arms mounted to Tier 2 deck edge
		for dz: float in [-2.85, 2.85]:
			_st_box(st, Vector3(sx * 4.92, 8.15, cq_z + dz), Vector3(0.24, 2.10, 0.26), c_white)
			_st_beam(st, Vector3(sx * 4.92, 9.15, cq_z + dz), Vector3(sx * 5.72, 9.65, cq_z + dz), 0.20, 0.22, c_white)
			_st_cyl(st, Vector3(sx * 5.58, 9.18, cq_z + dz), 0.035, 0.035, 0.95, c_steel_dark, 5) # Hoist fall wire

		# Suspended CQ Transfer Launch (6.8m long x 2.0m beam: white hull, blue Navy stripe, forward wheelhouse!)
		_st_box(st, Vector3(cq_x, cq_y - 0.12, cq_z), Vector3(1.88, 0.68, 5.20), c_white)
		# Tapered CQ bow (-Z) & lower blue chine band
		_st_box(st, Vector3(cq_x, cq_y - 0.10, cq_z - 3.15), Vector3(1.18, 0.64, 1.45), c_white)
		_st_box(st, Vector3(cq_x, cq_y - 0.48, cq_z - 0.25), Vector3(1.56, 0.28, 5.80), c_cq_blue)
		_st_box(st, Vector3(cq_x, cq_y + 0.16, cq_z), Vector3(1.94, 0.14, 5.25), c_buoy_org) # High-vis rescue fender
		# Small forward CQ launch cabin with dark windshield
		_st_box(st, Vector3(cq_x, cq_y + 0.56, cq_z - 0.75), Vector3(1.38, 0.72, 2.15), c_white)
		_st_box(st, Vector3(cq_x, cq_y + 0.62, cq_z - 1.85), Vector3(1.18, 0.36, 0.10), c_glass)
		_st_box(st, Vector3(cq_x, cq_y + 0.96, cq_z - 0.75), Vector3(1.46, 0.10, 2.28), c_cq_blue)

		# 4 White Cylindrical Inflatable Liferaft Canisters in tilted cradles along Tier 2 outer rail
		for rz: float in [2.6, 4.1, 5.6, 7.1]:
			_st_box(st, Vector3(sx * 5.64, 7.42, rz), Vector3(0.42, 0.38, 1.05), c_steel_dark)
			_st_cyl(st, Vector3(sx * 5.68, 7.82, rz), 0.34, 0.34, 1.12, c_white, 10, Vector3(PI * 0.5, 0.0, 0.0))

	# --------------------------------------------------------------------------
	# G. COMPACT AFT MOORING FANTAIL (z in [+24.0..+34.0], NO HELIDECK!)
	# --------------------------------------------------------------------------
	# Aft mooring winch capstan, deck hatch & stern jackstaff pole
	_st_cyl(st, Vector3(0.0, 4.92, 29.8), 0.52, 0.44, 0.96, c_steel_dark, 10)
	_st_box(st, Vector3(0.0, 4.68, 26.8), Vector3(2.85, 0.45, 2.20), c_hatch_blue)
	_st_cyl(st, Vector3(0.0, 6.75, 33.15), 0.055, 0.035, 4.65, c_white, 6)

	var mesh := st.commit()
	mesh.surface_set_material(0, _get_hull_mat())
	_cached_hull_mesh = mesh
	return mesh


# ==============================================================================
# 2. PROCEDURAL MARKINGS & FUNNEL EMBLEM ATLAS (1 SINGLE DRAW CALL!)
#    - Port & Starboard Bow: Crisp Dark Navy "571"
#    - Transom Stern: Crisp Dark Navy "HQ-571 TRUONG SA" (with Vietnamese diacritics!)
#    - Funnel Port & Starboard Flanks: Vietnam National Flag + Vietnam Navy Emblem
# ==============================================================================
static func _draw_rect_aa(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var cx0 := clampi(x0, 0, w - 1)
	var cx1 := clampi(x1, 0, w - 1)
	var cy0 := clampi(y0, 0, h - 1)
	var cy1 := clampi(y1, 0, h - 1)
	for py in range(cy0, cy1 + 1):
		for px in range(cx0, cx1 + 1):
			img.set_pixel(px, py, col)


static func _draw_disc(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := clampi(int(floor(cx - r - 1.0)), 0, w - 1)
	var x1 := clampi(int(ceil(cx + r + 1.0)), 0, w - 1)
	var y0 := clampi(int(floor(cy - r - 1.0)), 0, h - 1)
	var y1 := clampi(int(ceil(cy + r + 1.0)), 0, h - 1)
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var d := Vector2(float(px) - cx, float(py) - cy).length()
			if d <= r - 0.5:
				img.set_pixel(px, py, col)
			elif d < r + 0.8:
				var a := clampf((r + 0.8 - d) / 1.3, 0.0, 1.0)
				var dst := img.get_pixel(px, py)
				img.set_pixel(px, py, dst.lerp(col, a * col.a))


static func _draw_ring(img: Image, cx: float, cy: float, r_in: float, r_out: float, col: Color) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var x0 := clampi(int(floor(cx - r_out - 1.0)), 0, w - 1)
	var x1 := clampi(int(ceil(cx + r_out + 1.0)), 0, w - 1)
	var y0 := clampi(int(floor(cy - r_out - 1.0)), 0, h - 1)
	var y1 := clampi(int(ceil(cy + r_out + 1.0)), 0, h - 1)
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var d := Vector2(float(px) - cx, float(py) - cy).length()
			if d >= r_in and d <= r_out:
				img.set_pixel(px, py, col)


static func _draw_5star(img: Image, cx: float, cy: float, r_outer: float, col: Color) -> void:
	var r_inner := r_outer * 0.381966
	var pts: Array[Vector2] = []
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * (PI / 5.0)
		var rad := r_outer if (i % 2 == 0) else r_inner
		pts.append(Vector2(cx + cos(ang) * rad, cy + sin(ang) * rad))
	var w := img.get_width()
	var h := img.get_height()
	var x0 := clampi(int(floor(cx - r_outer - 1.0)), 0, w - 1)
	var x1 := clampi(int(ceil(cx + r_outer + 1.0)), 0, w - 1)
	var y0 := clampi(int(floor(cy - r_outer - 1.0)), 0, h - 1)
	var y1 := clampi(int(ceil(cy + r_outer + 1.0)), 0, h - 1)
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var p := Vector2(float(px) + 0.5, float(py) + 0.5)
			if Geometry2D.is_point_in_polygon(p, PackedVector2Array(pts)):
				img.set_pixel(px, py, col)


static func _get_glyph_bitmap(ch: String) -> Array[String]:
	match ch:
		"5":
			return [
				"11111",
				"10000",
				"11110",
				"00001",
				"00001",
				"10001",
				"01110",
			]
		"7":
			return [
				"11111",
				"00001",
				"00010",
				"00100",
				"01000",
				"01000",
				"01000",
			]
		"1":
			return [
				"00100",
				"01100",
				"10100",
				"00100",
				"00100",
				"00100",
				"11111",
			]
		"H":
			return [
				"10001",
				"10001",
				"10001",
				"11111",
				"10001",
				"10001",
				"10001",
			]
		"Q":
			return [
				"01110",
				"10001",
				"10001",
				"10001",
				"10101",
				"10010",
				"01101",
			]
		"-":
			return [
				"00000",
				"00000",
				"00000",
				"11111",
				"00000",
				"00000",
				"00000",
			]
		"T":
			return [
				"11111",
				"00100",
				"00100",
				"00100",
				"00100",
				"00100",
				"00100",
			]
		"R":
			return [
				"11110",
				"10001",
				"10001",
				"11110",
				"10100",
				"10010",
				"10001",
			]
		"U":
			return [
				"10001",
				"10001",
				"10001",
				"10001",
				"10001",
				"10001",
				"01110",
			]
		"O":
			return [
				"01110",
				"10001",
				"10001",
				"10001",
				"10001",
				"10001",
				"01110",
			]
		"N":
			return [
				"10001",
				"11001",
				"10101",
				"10011",
				"10001",
				"10001",
				"10001",
			]
		"G":
			return [
				"01110",
				"10001",
				"10000",
				"10111",
				"10001",
				"10001",
				"01110",
			]
		"S":
			return [
				"01111",
				"10000",
				"10000",
				"01110",
				"00001",
				"00001",
				"11110",
			]
		"A":
			return [
				"01110",
				"10001",
				"10001",
				"11111",
				"10001",
				"10001",
				"10001",
			]
		_:
			return [
				"00000",
				"00000",
				"00000",
				"00000",
				"00000",
				"00000",
				"00000",
			]


static func _draw_text_crisp(img: Image, text: String, x_start: int, y_start: int, px_w: int, px_h: int, spacing: int, col: Color) -> void:
	var cursor_x := x_start
	for ci in range(text.length()):
		var ch := text.substr(ci, 1)
		if ch == " ":
			cursor_x += px_w * 3 + spacing
			continue
		var base_ch := ch
		var has_horn := false
		var has_grave := false
		if ch == "Ư":
			base_ch = "U"
			has_horn = true
		elif ch == "Ờ":
			base_ch = "O"
			has_horn = true
			has_grave = true
		var rows := _get_glyph_bitmap(base_ch)
		for ry in range(rows.size()):
			var row_s: String = rows[ry]
			for rx in range(row_s.length()):
				if row_s.substr(rx, 1) == "1":
					var gx0 := cursor_x + rx * px_w
					var gy0 := y_start + ry * px_h
					_draw_rect_aa(img, gx0, gy0, gx0 + px_w - 1, gy0 + px_h - 1, col)
		# Crisp Vietnamese diacritic marks (horn for Ư / Ơ, grave accent for Ờ)
		var half_pw := px_w >> 1
		var half_ph := px_h >> 1
		if has_horn:
			var hx := cursor_x + 5 * px_w - half_pw
			var hy := y_start - half_ph
			_draw_rect_aa(img, hx, hy, hx + px_w, hy + px_h, col)
			_draw_rect_aa(img, hx + half_pw, hy + px_h, hx + px_w, hy + px_h * 2, col)
		if has_grave:
			var gx := cursor_x + 2 * px_w
			var gy := y_start - px_h * 2 - half_ph
			_draw_rect_aa(img, gx - half_pw, gy, gx + half_pw, gy + px_h - 1, col)
			_draw_rect_aa(img, gx + half_pw, gy + px_h, gx + px_w + half_pw, gy + px_h * 2 - 1, col)
		cursor_x += 5 * px_w + spacing


static func _get_or_build_markings_mat() -> StandardMaterial3D:
	if _cached_markings_mat != null:
		return _cached_markings_mat

	# 1024x512 procedural RGBA8 markings & funnel emblem texture atlas (generated once & cached!)
	# Layout:
	# - Top band [y=0..180]: Bold Navy stencil "571" for Port & Starboard Bow flanks
	# - Mid band [y=180..320]: Crisp Navy stern nameplate "HQ-571 TRƯỜNG SA"
	# - Bottom band [y=320..512]: Funnel insignia (Vietnam Flag left + Vietnam People's Navy Emblem right)
	var img := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var c_ink := Color(0.09, 0.19, 0.36, 1.0)     # Crisp Vietnam Navy hull stencil blue-black
	var c_flag_red := Color(0.76, 0.12, 0.11, 1.0)
	var c_gold := Color(0.92, 0.78, 0.16, 1.0)
	var c_emblem_bg := Color(0.10, 0.24, 0.48, 1.0)
	var c_white := Color(0.93, 0.93, 0.91, 1.0)

	# 1. Bow Hull Number "571" (centered in x=[120..904], y=[18..164])
	_draw_text_crisp(img, "571", 215, 22, 34, 19, 44, c_ink)

	# 2. Stern Nameplate "HQ-571 TRƯỜNG SA" (centered in x=[40..984], y=[205..302])
	_draw_text_crisp(img, "HQ-571 TRƯỜNG SA", 64, 224, 10, 10, 10, c_ink)

	# 3. Funnel Panel [x=312..712, y=328..512] (400x184 -> 2.17:1 exact match for 4.2m x 2.0m funnel flank!)
	#    Left = Vietnam Flag (3:2 ratio: 180x120), Right = Circular Vietnam People's Navy Emblem (1:1 circle!)
	_draw_rect_aa(img, 322, 360, 502, 480, c_flag_red)
	_draw_5star(img, 412.0, 420.0, 38.0, c_gold)

	var ecx := 610.0
	var ecy := 420.0
	_draw_disc(img, ecx, ecy, 64.0, c_gold)
	_draw_disc(img, ecx, ecy, 57.0, c_emblem_bg)
	_draw_ring(img, ecx, ecy, 46.0, 49.5, c_gold)
	# Crisp white naval anchor inside emblem
	_draw_rect_aa(img, int(ecx) - 4, int(ecy) - 27, int(ecx) + 4, int(ecy) + 32, c_white)     # Anchor shank
	_draw_rect_aa(img, int(ecx) - 19, int(ecy) - 16, int(ecx) + 19, int(ecy) - 9, c_white)   # Anchor stock
	_draw_ring(img, ecx, ecy + 11.0, 20.0, 28.0, c_white)                                     # Lower fluke arc
	_draw_rect_aa(img, int(ecx) - 34, int(ecy) - 8, int(ecx) + 34, int(ecy) + 14, c_emblem_bg) # Trim top half of arc
	_draw_rect_aa(img, int(ecx) - 4, int(ecy) - 27, int(ecx) + 4, int(ecy) + 32, c_white)     # Re-stamp shank clean
	_draw_ring(img, ecx, ecy - 30.0, 4.0, 9.0, c_gold)                                        # Anchor ring
	_draw_5star(img, ecx, ecy - 43.0, 11.0, c_gold)                                           # Naval star crown

	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)

	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.78
	m.metallic = 0.05
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_markings_mat = m
	return m


static func _sample_bow_topside_x(z: float, y: float) -> float:
	# Exact piecewise-linear hull surface x(z, y) matching bow stations 3..5 (z = -26.80, -23.50, -19.80)
	# on the upper white topside strake (y_stripe_top = 1.32 -> dy), guaranteed conformal!
	const BOW_STATIONS: Array = [
		[-26.80, 3.15, 4.48, 5.14],
		[-23.50, 4.38, 5.42, 4.88],
		[-19.80, 5.32, 6.02, 4.35],
	]
	var y_st := 1.32
	for i in range(BOW_STATIONS.size() - 1):
		var s0: Array = BOW_STATIONS[i]
		var s1: Array = BOW_STATIONS[i + 1]
		var z0: float = float(s0[0])
		var z1: float = float(s1[0])
		if z <= z1 or i == BOW_STATIONS.size() - 2:
			var f := clampf((z - z0) / maxf(z1 - z0, 0.0001), 0.0, 1.0)
			var bw0: float = float(s0[1]); var bd0: float = float(s0[2]); var dy0: float = float(s0[3])
			var bw1: float = float(s1[1]); var bd1: float = float(s1[2]); var dy1: float = float(s1[3])
			var b_st0 := lerpf(bw0, bd0, 0.31)
			var b_st1 := lerpf(bw1, bd1, 0.31)
			var x_bot0 := lerpf(b_st0, bd0, clampf((y - y_st) / maxf(dy0 - y_st, 0.01), 0.0, 1.0))
			var x_bot1 := lerpf(b_st1, bd1, clampf((y - y_st) / maxf(dy1 - y_st, 0.01), 0.0, 1.0))
			return lerpf(x_bot0, x_bot1, f)
	return 5.0


static func _get_or_build_markings_mesh() -> ArrayMesh:
	if _cached_markings_mesh != null:
		return _cached_markings_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Conformal multi-segment Bow Hull Numbers "571" on Port (-X) & Starboard (+X) flanks
	#    Split directly on hull station z = -23.50 across z = [-26.40, -23.50, -20.60] with +0.08m outward offset
	#    so convex bow curvature never clips or buries any numeral!
	var y_bot := 2.25
	var y_top := 3.85
	var hull_pad := 0.08
	var z_knots: Array[float] = [-26.40, -23.50, -20.60]
	var x_top_k: Array[float] = []
	var x_bot_k: Array[float] = []
	for zk: float in z_knots:
		x_top_k.append(_sample_bow_topside_x(zk, y_top) + hull_pad)
		x_bot_k.append(_sample_bow_topside_x(zk, y_bot) + hull_pad)

	# Arc-length UV parameterization along the 2 conformal bow panels
	var len0 := Vector2(x_top_k[1] - x_top_k[0], z_knots[1] - z_knots[0]).length()
	var len1 := Vector2(x_top_k[2] - x_top_k[1], z_knots[2] - z_knots[1]).length()
	var total_arc := maxf(len0 + len1, 0.01)
	var frac_fwd := len0 / total_arc
	var u_min := 0.14
	var u_max := 0.86
	var v_top := 0.01
	var v_bot := 0.34

	# Port (-X outward): left = bow (-26.40), mid = -23.50, right = aft (-20.60)
	var u_port: Array[float] = [u_min, lerpf(u_min, u_max, frac_fwd), u_max]
	for seg in range(2):
		var z_l := z_knots[seg]
		var z_r := z_knots[seg + 1]
		var xt_l := x_top_k[seg]; var xt_r := x_top_k[seg + 1]
		var xb_l := x_bot_k[seg]; var xb_r := x_bot_k[seg + 1]
		var u_l := u_port[seg]; var u_r := u_port[seg + 1]
		_st_quad_uv(
			st,
			Vector3(-xt_l, y_top, z_l),
			Vector3(-xt_r, y_top, z_r),
			Vector3(-xb_r, y_bot, z_r),
			Vector3(-xb_l, y_bot, z_l),
			Vector2(u_l, v_top), Vector2(u_r, v_top), Vector2(u_r, v_bot), Vector2(u_l, v_bot)
		)

	# Starboard (+X outward): left = aft (-20.60), mid = -23.50, right = bow (-26.40)
	var u_stbd: Array[float] = [u_max, lerpf(u_min, u_max, 1.0 - frac_fwd), u_min]
	for seg in range(2):
		var i_l := 2 - seg
		var i_r := 1 - seg
		var z_l := z_knots[i_l]
		var z_r := z_knots[i_r]
		var xt_l := x_top_k[i_l]; var xt_r := x_top_k[i_r]
		var xb_l := x_bot_k[i_l]; var xb_r := x_bot_k[i_r]
		var u_l := u_stbd[i_l]; var u_r := u_stbd[i_r]
		_st_quad_uv(
			st,
			Vector3(xt_l, y_top, z_l),
			Vector3(xt_r, y_top, z_r),
			Vector3(xb_r, y_bot, z_r),
			Vector3(xb_l, y_bot, z_l),
			Vector2(u_l, v_top), Vector2(u_r, v_top), Vector2(u_r, v_bot), Vector2(u_l, v_bot)
		)

	# 2. Stern Nameplate "HQ-571 TRƯỜNG SA" (+Z outward on transom at z=+34.05, y in [2.65..3.55])
	_st_quad_uv(
		st,
		Vector3(-2.05, 3.55, 34.06),
		Vector3( 2.05, 3.55, 34.06),
		Vector3( 2.05, 2.65, 34.06),
		Vector3(-2.05, 2.65, 34.06),
		Vector2(0.03, 0.36), Vector2(0.97, 0.36), Vector2(0.97, 0.62), Vector2(0.03, 0.62)
	)

	# 3. Funnel Port & Starboard Vietnam Flag + Navy Emblem Panels (flush on funnel flanks x = +-1.66, y in [15.1..17.2], z in [9.1..13.3])
	var uv_fun_tl := Vector2(0.305, 0.640)
	var uv_fun_tr := Vector2(0.695, 0.640)
	var uv_fun_br := Vector2(0.695, 1.000)
	var uv_fun_bl := Vector2(0.305, 1.000)
	# Starboard funnel face (+X outward)
	_st_quad_uv(
		st,
		Vector3(1.66, 17.15, 13.30),
		Vector3(1.66, 17.15,  9.10),
		Vector3(1.66, 15.15,  9.10),
		Vector3(1.66, 15.15, 13.30),
		uv_fun_tl, uv_fun_tr, uv_fun_br, uv_fun_bl
	)
	# Port funnel face (-X outward)
	_st_quad_uv(
		st,
		Vector3(-1.66, 17.15,  9.10),
		Vector3(-1.66, 17.15, 13.30),
		Vector3(-1.66, 15.15, 13.30),
		Vector3(-1.66, 15.15,  9.10),
		uv_fun_tl, uv_fun_tr, uv_fun_br, uv_fun_bl
	)

	var m := st.commit()
	m.surface_set_material(0, _get_or_build_markings_mat())
	_cached_markings_mesh = m
	return m


# ==============================================================================
# 3. EMISSIVE NAVIGATION LIGHT BEADS (1 DC, ZERO DYNAMIC LIGHTS!)
# ==============================================================================
static func _get_or_build_nav_lights_mesh() -> ArrayMesh:
	if _cached_nav_lights_mesh != null:
		return _cached_nav_lights_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_red := Color(1.0, 0.18, 0.14)
	var c_green := Color(0.16, 0.96, 0.36)
	var c_white := Color(1.0, 0.98, 0.86)
	# Port red & Starboard green bridge wing nav lights
	_st_box(st, Vector3(-6.34, 13.70, -3.96), Vector3(0.22, 0.24, 0.24), c_red)
	_st_box(st, Vector3( 6.34, 13.70, -3.96), Vector3(0.22, 0.24, 0.24), c_green)
	# Masthead white steaming lights (fore & main) + stern white light
	_st_box(st, Vector3(0.0, 22.15, -1.96), Vector3(0.22, 0.26, 0.22), c_white)
	_st_box(st, Vector3(0.0, 19.35, -2.02), Vector3(0.20, 0.24, 0.20), c_white)
	_st_box(st, Vector3(0.0,  5.65, 34.05), Vector3(0.20, 0.22, 0.18), c_white)
	var m := st.commit()
	m.surface_set_material(0, _get_nav_mat())
	_cached_nav_lights_mesh = m
	return m


# ==============================================================================
# 4. ROTATING X-BAND RADAR BAR (1 DC!)
# ==============================================================================
static func _get_or_build_radar_mesh() -> ArrayMesh:
	if _cached_radar_mesh != null:
		return _cached_radar_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_w := Color(0.90, 0.90, 0.88)
	var c_d := Color(0.26, 0.30, 0.34)
	_st_cyl(st, Vector3(0.0, 0.18, 0.0), 0.24, 0.20, 0.38, c_d, 8)
	_st_box(st, Vector3(0.0, 0.42, 0.0), Vector3(3.15, 0.22, 0.28), c_w)
	_st_box(st, Vector3(0.0, 0.42, -0.15), Vector3(2.90, 0.14, 0.04), c_d)
	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_radar_mesh = m
	return m


# ==============================================================================
# 5. HYDRAULIC CARGO CRANE MESH (Shared by 2 cranes = 2 DC!)
# ==============================================================================
static func _get_or_build_crane_mesh() -> ArrayMesh:
	if _cached_crane_mesh != null:
		return _cached_crane_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_crane_w := Color(0.88, 0.88, 0.84)
	var c_crane_y := Color(0.84, 0.66, 0.18)
	var c_steel   := Color(0.22, 0.26, 0.30)
	var c_glass   := Color(0.10, 0.18, 0.25)
	var c_crate   := Color(0.82, 0.40, 0.16)

	# Cylindrical marine crane column + slewing turret housing + operator cab
	_st_cyl(st, Vector3(0.0, 1.35, 0.0), 0.72, 0.66, 2.70, c_crane_w, 12)
	_st_box(st, Vector3(0.0, 3.35, 0.15), Vector3(1.52, 1.65, 2.05), c_crane_w)
	_st_box(st, Vector3(0.0, 3.15, 0.15), Vector3(1.58, 0.24, 2.12), c_crane_y) # Safety trim stripe
	_st_box(st, Vector3(0.86, 3.45, -0.45), Vector3(0.56, 1.18, 0.92), c_crane_w)
	_st_box(st, Vector3(0.88, 3.55, -0.92), Vector3(0.48, 0.62, 0.08), c_glass)

	# Tapered hydraulic box-girder jib angled up ~30 deg along local -Z (reach ~9.2m!)
	_st_box(st, Vector3(0.0, 5.55, -4.65), Vector3(0.46, 0.52, 9.60), c_crane_y, Vector3(0.44, 0.0, 0.0))
	# Twin hydraulic luffing piston cylinders under boom
	for sx: float in [-0.26, 0.26]:
		_st_cyl(st, Vector3(sx, 4.15, -1.75), 0.09, 0.075, 2.85, c_steel, 8, Vector3(-0.78, 0.0, 0.0))
	# Pulley sheave head + vertical steel hoist cable + slung cargo net crate
	_st_box(st, Vector3(0.0, 7.65, -8.90), Vector3(0.58, 0.42, 0.64), c_steel)
	_st_cyl(st, Vector3(0.0, 5.10, -8.95), 0.045, 0.045, 5.10, c_steel, 6)
	_st_box(st, Vector3(0.0, 2.45, -8.95), Vector3(0.36, 0.42, 0.36), c_crane_y) # Hook block
	_st_box(st, Vector3(0.0, 1.55, -8.95), Vector3(1.35, 1.05, 1.35), c_crate)   # Supply pallet crate

	var m := st.commit()
	m.surface_set_material(0, _get_hull_mat())
	_cached_crane_mesh = m
	return m


# ==============================================================================
# 6. MOORING RIG: 4 TAUT HAWSERS + WALKABLE PASSENGER GANGWAY (2 DC WHEN BERTHED)
#    Aligned cleanly to Mainland Port Quay z=-32.0 & bollards z=-32.9 when berthed
#    at (-66.0, 0.0, -24.8), yaw = PI * 0.5!
# ==============================================================================
static func _get_or_build_ropes_mesh(pier_y: float) -> ArrayMesh:
	if _cached_ropes_mesh != null:
		return _cached_ropes_mesh

	# Transform check for ship berthed at (-66.0, 0.0, -24.8) with yaw = PI * 0.5:
	#   world_x = -66.0 + local_z  =>  local_z = world_x + 66.0
	#   world_z = -24.8 - local_x  =>  local_x = -24.8 - world_z
	# Mainland Port bollards at z = -32.9 -> local_x = -24.8 - (-32.9) = +8.10m!
	# Bollards at world_x = -104, -74, -54, -24 -> local_z = -38.0, -8.0, +12.0, +42.0!
	var bol_y := pier_y + 0.42
	var lines: Array[Array] = [
		[Vector3(8.10, bol_y, -38.0), Vector3(2.90, 5.45, -29.4)], # 1. Starboard Bow Headline -> bollard -104
		[Vector3(8.10, bol_y,  -8.0), Vector3(6.10, 4.45, -16.5)], # 2. Starboard Forward Spring -> bollard -74
		[Vector3(8.10, bol_y,  12.0), Vector3(6.10, 4.45,  18.0)], # 3. Starboard Aft Spring -> bollard -54
		[Vector3(8.10, bol_y,  42.0), Vector3(4.55, 4.65,  30.8)], # 4. Starboard Stern Line -> bollard -24
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rope_w := Color(0.91, 0.89, 0.78)
	var c_rope_y := Color(0.86, 0.74, 0.34)
	for lp: Array in lines:
		var bol_pt: Vector3 = lp[0] as Vector3
		var chock_pt: Vector3 = lp[1] as Vector3
		_st_rope_span(st, bol_pt, chock_pt, 0.068, 0.10, c_rope_w, c_rope_y)
		_st_bollard_wrap(st, bol_pt, 0.30, 0.056, c_rope_y)

	var m := st.commit()
	m.surface_set_material(0, _get_rope_mat())
	_cached_ropes_mesh = m
	return m


static func _get_or_build_gangway_mesh() -> ArrayMesh:
	if _cached_gangway_mesh != null:
		return _cached_gangway_mesh

	var gw_len := 2.48
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_deck   := Color(0.52, 0.40, 0.27)
	var c_cleat  := Color(0.40, 0.30, 0.20)
	var c_steel  := Color(0.24, 0.30, 0.36)
	var c_white  := Color(0.90, 0.91, 0.89)
	var c_yellow := Color(0.86, 0.68, 0.18)

	# Non-slip timber walkway + steel side stringers + yellow landing aprons
	_st_box(st, Vector3(gw_len * 0.5, 0.0, 0.0), Vector3(gw_len, 0.14, 1.92), c_deck)
	_st_box(st, Vector3(gw_len * 0.5, 0.04, -1.00), Vector3(gw_len + 0.12, 0.24, 0.10), c_steel)
	_st_box(st, Vector3(gw_len * 0.5, 0.04,  1.00), Vector3(gw_len + 0.12, 0.24, 0.10), c_steel)
	_st_box(st, Vector3(gw_len + 0.18, -0.05, 0.0), Vector3(0.46, 0.06, 1.96), c_yellow, Vector3(0.0, 0.0, -0.18))
	_st_box(st, Vector3(-0.16, -0.02, 0.0), Vector3(0.40, 0.06, 1.96), c_yellow)
	for ci in range(6):
		var cx := 0.26 + float(ci) * 0.39
		_st_box(st, Vector3(cx, 0.085, 0.0), Vector3(0.07, 0.03, 1.76), c_cleat)
	# Twin marine white handrails & stanchions
	for rz: float in [-0.96, 0.96]:
		_st_box(st, Vector3(gw_len * 0.5, 0.98, rz), Vector3(gw_len + 0.08, 0.065, 0.065), c_white)
		_st_box(st, Vector3(gw_len * 0.5, 0.54, rz), Vector3(gw_len + 0.04, 0.045, 0.045), c_white)
		for si in range(4):
			var sx := lerpf(0.18, gw_len - 0.18, float(si) / 3.0)
			_st_box(st, Vector3(sx, 0.52, rz), Vector3(0.055, 0.98, 0.055), c_white)

	var m := st.commit()
	m.surface_set_material(0, _get_gangway_mat())
	_cached_gangway_mesh = m
	return m


# ==============================================================================
# 7. LATERAL BOW & STERN THRUSTER FOAM PATCHES (1 DC WHEN ACTIVE!)
# ==============================================================================
static func _get_or_build_thruster_foam_mesh(side_sign: float) -> ArrayMesh:
	if side_sign < 0.0 and _cached_thruster_port_mesh != null:
		return _cached_thruster_port_mesh
	if side_sign >= 0.0 and _cached_thruster_stbd_mesh != null:
		return _cached_thruster_stbd_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Bow thruster plume (z=-24.5) + Stern thruster plume (z=+26.2) churning outward along side_sign * X!
	var plumes: Array[Array] = [
		[Vector3(side_sign * 7.8, 0.10, -24.5), 7.6, 5.2],
		[Vector3(side_sign * 8.2, 0.10,  26.2), 7.2, 4.8],
	]
	for pl: Array in plumes:
		var c: Vector3 = pl[0] as Vector3
		var hw: float = float(pl[1]) * 0.5
		var hl: float = float(pl[2]) * 0.5
		# Upward-facing horizontal quad (+Y normal)
		_st_quad_uv(
			st,
			c + Vector3(-hw, 0.0, -hl),
			c + Vector3( hw, 0.0, -hl),
			c + Vector3( hw, 0.0,  hl),
			c + Vector3(-hw, 0.0,  hl),
			Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)
		)

	var m := st.commit()
	if side_sign < 0.0:
		_cached_thruster_port_mesh = m
	else:
		_cached_thruster_stbd_mesh = m
	return m
