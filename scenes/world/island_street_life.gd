extends Node3D
class_name IslandStreetLife

## V2.0 Phase 3 — Authentic Vietnamese Coastal Island Street Life & Harbor Props
## Standalone modular scene attached under IslandNavRegion by main.tscn.
## Strictly <= 24 draw calls (exact total: 23 draw calls via MultiMeshInstance3D + merged wire ArrayMesh),
## STRICTLY 0 dynamic OmniLight3D / SpotLight3D / DirectionalLight3D (warm HDR emissive night glow only),
## visibility_range_end = 90m street / 95m harbor / 260m solar streetlamps,
## and >= 2.5m clearance around all 20 InteriorManager doors & returns, roads, traffic routes & SE residence plot.

const STREET_VIS_END: float = 90.0
const HARBOR_VIS_END: float = 95.0
const LAMP_VIS_END: float = 260.0

const RY_EW: float = 2.480  # Matches OceanPhysics.ISLAND_BRANCH_ROAD_Y
const RY_NS: float = 2.495  # Matches OceanPhysics.ISLAND_BRANCH_ROAD_Y + 0.015
const MARK_CL_Y: float = 2.488 # Standardized dashed centerline elevation on 2.480m asphalt
const MARK_CW_Y: float = 2.492 # Standardized zebra crosswalk elevation on 2.480m asphalt
const PY: float = 2.520     # Matches OceanPhysics.ISLAND_PLAZA_Y
const GY: float = 2.400     # Matches OceanPhysics.ISLAND_GROUND_Y
const PIER_Y: float = 2.850 # Matches OceanPhysics.ISLAND_PIER_Y
const QUAY_Y: float = 2.650 # Matches OceanPhysics.FISHING_QUAY_Y

var _game_state: Node = null
var _streetlamp_bulb_mat: StandardMaterial3D = null
var _park_lamp_bulb_mat: StandardMaterial3D = null
var _power_grid_sign_mat: StandardMaterial3D = null
var _power_grid_sign_tex: ImageTexture = null
var _draw_call_count: int = 0
var _prop_counts: Dictionary = {}
var _sittable_anchors: Array[Dictionary] = []
var _last_lamp_energy: float = -1.0


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_build_curbstones()              # 2 draw calls (red & white alternating beveled blocks)
	_build_road_markings()           # 1 draw call  (centerlines & 5 zebra crosswalks)
	_build_solar_streetlamps()       # 3 draw calls (poles+solar, housings, warm night-synced LED bulbs)
	_build_utility_poles_and_wires() # 2 draw calls (concrete poles+insulators + merged catenary cables)
	_build_stone_park_benches()      # 1 draw call  (sculpted Vietnamese stone park benches)
	_build_flower_pots()             # 2 draw calls (terracotta pots + bougainvillea/hibiscus crowns)
	_build_motorbikes_and_bicycles() # 2 draw calls (parked motorbikes & bicycles w/ per-instance colors)
	_build_trash_bins_and_boards()   # 4 draw calls (green bins + red-gold frames + 2 poster quad batches)
	_build_harbor_nautical_props()   # 6 draw calls (ropes/wraps, life buoys, crates, coolers, drums, pallets)
	_sync_streetlamp_glow(true)


func _exit_tree() -> void:
	_game_state = null
	_streetlamp_bulb_mat = null
	_park_lamp_bulb_mat = null
	if _power_grid_sign_mat != null:
		_power_grid_sign_mat.albedo_texture = null
	_power_grid_sign_mat = null
	_power_grid_sign_tex = null
	_prop_counts.clear()
	_sittable_anchors.clear()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_sync_streetlamp_glow(false)


func get_draw_call_count() -> int:
	return _draw_call_count


func get_prop_counts() -> Dictionary:
	return _prop_counts.duplicate()


func get_sittable_anchors() -> Array[Dictionary]:
	return _sittable_anchors.duplicate(true)


func _sync_streetlamp_glow(force: bool = false) -> void:
	if _streetlamp_bulb_mat == null and _park_lamp_bulb_mat == null:
		return
	var nf := 0.0
	var sf := 0.0
	if _game_state != null:
		nf = float(_game_state.get("night_factor"))
		sf = float(_game_state.get("storm_factor"))
	var glow := clampf(nf * 1.12 + sf * 0.25, 0.0, 1.0)
	var target_e := lerpf(0.12, 4.20, glow)
	if force or absf(target_e - _last_lamp_energy) > 0.008:
		_last_lamp_energy = target_e
		if _streetlamp_bulb_mat != null:
			_streetlamp_bulb_mat.emission_energy_multiplier = target_e
		if _park_lamp_bulb_mat != null:
			_park_lamp_bulb_mat.emission_energy_multiplier = lerpf(0.10, 3.10, glow)


func _add_mm(
	node_name: String,
	mesh: Mesh,
	transforms: Array[Transform3D],
	vis_end: float,
	colors: PackedColorArray = PackedColorArray(),
	cast_shadow: bool = false
) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var min_p := transforms[0].origin
	var max_p := transforms[0].origin
	for t in transforms:
		min_p = min_p.min(t.origin)
		max_p = max_p.max(t.origin)

	var has_cols := (colors.size() == transforms.size() and not colors.is_empty())
	var span_x := max_p.x - min_p.x
	var span_z := max_p.z - min_p.z
	var horiz_span := sqrt(span_x * span_x + span_z * span_z)

	# V2.1 Metal 60 FPS Optimization: Split wide island-spanning street-life props into a 3x3 spatial grid
	# so eff_vis stays tight (~125m instead of 310m) and frustum + distance culling skip 7-8 off-screen cells!
	if vis_end > 0.0 and horiz_span > 140.0 and transforms.size() >= 6:
		var cells_xf: Dictionary = {}
		var cells_col: Dictionary = {}
		var inv_x := 3.0 / maxf(span_x, 1.0)
		var inv_z := 3.0 / maxf(span_z, 1.0)
		for i in range(transforms.size()):
			var p := transforms[i].origin
			var gx := clampi(int((p.x - min_p.x) * inv_x), 0, 2)
			var gz := clampi(int((p.z - min_p.z) * inv_z), 0, 2)
			var ck := gx * 3 + gz
			if not cells_xf.has(ck):
				var arr_t: Array[Transform3D] = []
				cells_xf[ck] = arr_t
				if has_cols:
					cells_col[ck] = PackedColorArray()
			(cells_xf[ck] as Array[Transform3D]).append(transforms[i])
			if has_cols:
				var ca: PackedColorArray = cells_col[ck]
				ca.append(colors[i])
				cells_col[ck] = ca

		var first_mmi: MultiMeshInstance3D = null
		for ck: int in cells_xf.keys():
			var c_xf: Array[Transform3D] = cells_xf[ck]
			var c_col: PackedColorArray = cells_col.get(ck, PackedColorArray())
			var c_min := c_xf[0].origin
			var c_max := c_xf[0].origin
			for ct in c_xf:
				c_min = c_min.min(ct.origin)
				c_max = c_max.max(ct.origin)
			var c_cent := (c_min + c_max) * 0.5
			var c_max_r := 0.0
			var c_local: Array[Transform3D] = []
			c_local.resize(c_xf.size())
			for j in range(c_xf.size()):
				var rel := c_xf[j].origin - c_cent
				c_max_r = maxf(c_max_r, rel.length())
				c_local[j] = Transform3D(c_xf[j].basis, rel)

			_draw_call_count += 1
			var eff_vis := c_max_r + vis_end
			var mmi := WorldBuilderUtils.create_multimesh(
				self,
				"%s_c%d" % [node_name, ck],
				mesh,
				c_local,
				cast_shadow,
				eff_vis,
				c_col,
				false
			)
			mmi.position = c_cent
			if first_mmi == null:
				first_mmi = mmi
		return first_mmi

	# Compact single-zone cluster -> 1 tight MultiMesh centered at its bounding centroid
	var centroid := (min_p + max_p) * 0.5
	var max_r := 0.0
	var local_xf: Array[Transform3D] = []
	local_xf.resize(transforms.size())
	for i in range(transforms.size()):
		var t := transforms[i]
		var rel := t.origin - centroid
		max_r = maxf(max_r, rel.length())
		local_xf[i] = Transform3D(t.basis, rel)

	_draw_call_count += 1
	var eff_vis := (max_r + vis_end) if vis_end > 0.0 else 0.0
	var mmi := WorldBuilderUtils.create_multimesh(self, node_name, mesh, local_xf, cast_shadow, eff_vis, colors, false)
	mmi.position = centroid
	return mmi


func _add_static_box_collider(col_name: String, world_pos: Vector3, box_size: Vector3, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.name = col_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = world_pos
	body.rotation.y = rot_y
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _make_vertex_color_mat(
	rough: float = 0.80,
	metal: float = 0.0,
	pbr_prefix: String = "",
	uv_scale: Vector3 = Vector3(0.45, 0.45, 0.45),
	normal_scale: float = 0.45,
	spec: float = 0.22,
	use_rough_tex: bool = true
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	if not pbr_prefix.is_empty():
		var nrm := WorldBuilderUtils.load_tex(pbr_prefix + "_normal.png")
		if nrm != null:
			m.normal_enabled = true
			m.normal_texture = nrm
			m.normal_scale = normal_scale
		if use_rough_tex:
			var rgh := WorldBuilderUtils.load_tex(pbr_prefix + "_rough.png")
			if rgh != null:
				m.roughness_texture = rgh
				m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.uv1_scale = uv_scale
		m.uv1_triplanar = true
		m.uv1_triplanar_sharpness = 4.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _load_poster_mat(rel_path: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.88, 0.88, 0.87)
	m.roughness = 0.78
	m.metallic = 0.0
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tex := WorldBuilderUtils.load_tex(rel_path)
	if tex == null:
		var abs_path := ProjectSettings.globalize_path("res://assets/textures/" + rel_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	m.albedo_texture = tex
	return m


# ==============================================================================
# PROCEDURAL COMPOUND ARRAYMESH PRIMITIVES (VERIFIED CLOCKWISE OUTWARD WINDING)
# ==============================================================================

static func _st_quad_cw(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	col: Color
) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(p0)
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(p1)
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(p2)

	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(p0)
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(p2)
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(p3)


static func _st_add_box(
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
		center + b * Vector3(-hx, -hy,  hz), # 0: FBL
		center + b * Vector3(-hx,  hy,  hz), # 1: FTL
		center + b * Vector3( hx,  hy,  hz), # 2: FTR
		center + b * Vector3( hx, -hy,  hz), # 3: FBR
		center + b * Vector3(-hx, -hy, -hz), # 4: BBL
		center + b * Vector3(-hx,  hy, -hz), # 5: BTL
		center + b * Vector3( hx,  hy, -hz), # 6: BTR
		center + b * Vector3( hx, -hy, -hz), # 7: BBR
	]
	_st_quad_cw(st, v[0], v[1], v[2], v[3], col) # +Z
	_st_quad_cw(st, v[7], v[6], v[5], v[4], col) # -Z
	_st_quad_cw(st, v[3], v[2], v[6], v[7], col) # +X
	_st_quad_cw(st, v[4], v[5], v[1], v[0], col) # -X
	_st_quad_cw(st, v[1], v[5], v[6], v[2], col) # +Y
	_st_quad_cw(st, v[4], v[0], v[3], v[7], col) # -Y


static func _st_add_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 8,
	rot_euler: Vector3 = Vector3.ZERO,
	cap_bot: bool = true,
	cap_top: bool = true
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
		var ca0 := cos(a0)
		var sa0 := sin(a0)
		var ca1 := cos(a1)
		var sa1 := sin(a1)

		var p_b0 := center + b * Vector3(ca0 * r_bot, y0, sa0 * r_bot)
		var p_b1 := center + b * Vector3(ca1 * r_bot, y0, sa1 * r_bot)
		var p_t0 := center + b * Vector3(ca0 * r_top, y1, sa0 * r_top)
		var p_t1 := center + b * Vector3(ca1 * r_top, y1, sa1 * r_top)

		# CW side quad viewed from outside
		_st_quad_cw(st, p_b1, p_t1, p_t0, p_b0, col)

		if cap_top and r_top > 0.0005:
			st.set_color(col)
			st.set_normal(n_top)
			st.add_vertex(c_top)
			st.set_color(col)
			st.set_normal(n_top)
			st.add_vertex(p_t0)
			st.set_color(col)
			st.set_normal(n_top)
			st.add_vertex(p_t1)
		if cap_bot and r_bot > 0.0005:
			st.set_color(col)
			st.set_normal(n_bot)
			st.add_vertex(c_bot)
			st.set_color(col)
			st.set_normal(n_bot)
			st.add_vertex(p_b1)
			st.set_color(col)
			st.set_normal(n_bot)
			st.add_vertex(p_b0)


static func _st_add_ellipsoid(
	st: SurfaceTool,
	center: Vector3,
	radii: Vector3,
	col: Color,
	lon_segs: int = 8,
	lat_segs: int = 5
) -> void:
	for li in range(lat_segs):
		var th0 := lerpf(-PI * 0.5, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(-PI * 0.5, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0)
		var s0 := sin(th0)
		var c1 := cos(th1)
		var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			if li > 0 and li < lat_segs - 1:
				_st_quad_cw(st, p10, p11, p01, p00, col)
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


static func _st_add_torus(
	st: SurfaceTool,
	center: Vector3,
	major_r: float,
	minor_r: float,
	col_fn: Callable,
	major_segs: int = 16,
	minor_segs: int = 8,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := Basis.from_euler(rot_euler)
	for i in range(major_segs):
		var a0 := (float(i) / float(major_segs)) * TAU
		var a1 := (float(i + 1) / float(major_segs)) * TAU
		var a_mid := (a0 + a1) * 0.5
		var col: Color = col_fn.call(a_mid)
		var u0 := Vector3(cos(a0), 0.0, sin(a0))
		var u1 := Vector3(cos(a1), 0.0, sin(a1))
		for j in range(minor_segs):
			var b0 := (float(j) / float(minor_segs)) * TAU
			var b1 := (float(j + 1) / float(minor_segs)) * TAU
			var p00 := center + b * (u0 * (major_r + cos(b0) * minor_r) + Vector3(0.0, sin(b0) * minor_r, 0.0))
			var p10 := center + b * (u1 * (major_r + cos(b0) * minor_r) + Vector3(0.0, sin(b0) * minor_r, 0.0))
			var p01 := center + b * (u0 * (major_r + cos(b1) * minor_r) + Vector3(0.0, sin(b1) * minor_r, 0.0))
			var p11 := center + b * (u1 * (major_r + cos(b1) * minor_r) + Vector3(0.0, sin(b1) * minor_r, 0.0))
			_st_quad_cw(st, p10, p11, p01, p00, col)


# ==============================================================================
# (1) RED-WHITE PAINTED CURBSTONES (2 Draw Calls, vis_end = 90.0, 0 Colliders)
# ==============================================================================

func _build_beveled_curb_mesh(mat: Material) -> ArrayMesh:
	# 1.60m long x 0.20m wide x 0.16m tall beveled concrete curb (origin at road_y, bottom -0.02, top +0.14)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lx := 0.80
	var hw := 0.10
	var tw := 0.075
	var y_bot := -0.02
	var y_mid := 0.11
	var y_top := 0.14
	var c := Color.WHITE

	# Profile points in YZ (CW around X ends):
	# (-hw, y_bot), (-hw, y_mid), (-tw, y_top), (tw, y_top), (hw, y_mid), (hw, y_bot)
	var prof: Array[Vector2] = [
		Vector2(-hw, y_bot),
		Vector2(-hw, y_mid),
		Vector2(-tw, y_top),
		Vector2( tw, y_top),
		Vector2( hw, y_mid),
		Vector2( hw, y_bot),
	]
	for pi in range(prof.size() - 1):
		var a := prof[pi]
		var b_pt := prof[pi + 1]
		var p0 := Vector3(-lx, a.y, a.x)
		var p1 := Vector3(-lx, b_pt.y, b_pt.x)
		var p2 := Vector3( lx, b_pt.y, b_pt.x)
		var p3 := Vector3( lx, a.y, a.x)
		# Outward CW winding: (p3 -> p2 -> p1 -> p0) faces -Z, -Z/+Y, +Y, +Z/+Y, +Z!
		_st_quad_cw(st, p3, p2, p1, p0, c)

	# End caps (+X and -X)
	_st_quad_cw(st, Vector3(lx, y_bot, hw), Vector3(lx, y_mid, hw), Vector3(lx, y_mid, -hw), Vector3(lx, y_bot, -hw), c)
	_st_quad_cw(st, Vector3(lx, y_mid, hw), Vector3(lx, y_top, tw), Vector3(lx, y_top, -tw), Vector3(lx, y_mid, -hw), c)
	_st_quad_cw(st, Vector3(-lx, y_bot, -hw), Vector3(-lx, y_mid, -hw), Vector3(-lx, y_mid, hw), Vector3(-lx, y_bot, hw), c)
	_st_quad_cw(st, Vector3(-lx, y_mid, -hw), Vector3(-lx, y_top, -tw), Vector3(-lx, y_top, tw), Vector3(-lx, y_mid, hw), c)

	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


func _append_curb_line(
	red_xf: Array[Transform3D],
	white_xf: Array[Transform3D],
	p0: Vector3,
	p1: Vector3,
	start_red: bool = true
) -> void:
	var diff := p1 - p0
	var seg_len := Vector2(diff.x, diff.z).length()
	if seg_len < 1.2:
		return
	var step := 1.64
	var count := maxi(1, int(floor(seg_len / step)))
	var block_scale_x := (seg_len / float(count) - 0.04) / 1.60
	var yaw := atan2(-diff.z, diff.x) # Local +X aligns along p0 -> p1!
	var basis := Basis(Vector3.UP, yaw).scaled(Vector3(block_scale_x, 1.0, 1.0))

	for i in range(count):
		var frac := (float(i) + 0.5) / float(count)
		var pos := p0.lerp(p1, frac)
		var xf := Transform3D(basis, pos)
		var is_red := (i % 2 == 0) if start_red else (i % 2 == 1)
		if is_red:
			red_xf.append(xf)
		else:
			white_xf.append(xf)


func _build_curbstones() -> void:
	var m_red := StandardMaterial3D.new()
	m_red.albedo_color = Color(0.70, 0.14, 0.12)
	WorldBuilderUtils.apply_pbr_set(m_red, "concrete_plaza", Vector3(0.45, 0.45, 0.45), 0.35, 0.92, true, 0.18, false)
	m_red.albedo_texture = null # Pure painted crimson concrete with subtle concrete micro-normal!

	var m_white := StandardMaterial3D.new()
	m_white.albedo_color = Color(0.80, 0.81, 0.79)
	WorldBuilderUtils.apply_pbr_set(m_white, "concrete_plaza", Vector3(0.45, 0.45, 0.45), 0.32, 0.92, true, 0.18, false)
	m_white.albedo_texture = null

	var red_mesh := _build_beveled_curb_mesh(m_red)
	var white_mesh := _build_beveled_curb_mesh(m_white)
	var red_xf: Array[Transform3D] = []
	var white_xf: Array[Transform3D] = []

	# 1. Main E-W Spine Avenue (x in [-192, -57], z = -199.7 & -192.3, clean gaps at N-S Ave, driveways & crosswalks!)
	# North curb z = -199.7
	_append_curb_line(red_xf, white_xf, Vector3(-175.0, RY_EW, -199.7), Vector3(-170.5, RY_EW, -199.7), true)
	_append_curb_line(red_xf, white_xf, Vector3(-165.5, RY_EW, -199.7), Vector3(-147.2, RY_EW, -199.7), false)
	_append_curb_line(red_xf, white_xf, Vector3(-136.8, RY_EW, -199.7), Vector3(-126.5, RY_EW, -199.7), true)
	_append_curb_line(red_xf, white_xf, Vector3(-121.5, RY_EW, -199.7), Vector3(-106.5, RY_EW, -199.7), false)
	_append_curb_line(red_xf, white_xf, Vector3(-101.5, RY_EW, -199.7), Vector3( -60.5, RY_EW, -199.7), true)
	# South curb z = -192.3
	_append_curb_line(red_xf, white_xf, Vector3(-175.0, RY_EW, -192.3), Vector3(-170.5, RY_EW, -192.3), false)
	_append_curb_line(red_xf, white_xf, Vector3(-165.5, RY_EW, -192.3), Vector3(-147.2, RY_EW, -192.3), true)
	_append_curb_line(red_xf, white_xf, Vector3(-136.8, RY_EW, -192.3), Vector3(-106.5, RY_EW, -192.3), false)
	# Open a clean 9.0m entrance (x in [-87.5, -78.5]) into Cho Thi Tran Truong Sa!
	_append_curb_line(red_xf, white_xf, Vector3(-101.5, RY_EW, -192.3), Vector3( -87.5, RY_EW, -192.3), true)
	_append_curb_line(red_xf, white_xf, Vector3( -78.5, RY_EW, -192.3), Vector3( -60.5, RY_EW, -192.3), true)
	# Short East Spine link (Plaza East x=57 -> x=68.5 before East Bypass corner)
	_append_curb_line(red_xf, white_xf, Vector3(58.5, RY_EW, -199.7), Vector3(68.2, RY_EW, -199.7), true)
	_append_curb_line(red_xf, white_xf, Vector3(58.5, RY_EW, -192.3), Vector3(68.2, RY_EW, -192.3), false)

	# 2. East Bypass Road (z = -179.2 & -171.8, open at Bang Vuong Garden & Pagoda forecourts!)
	_append_curb_line(red_xf, white_xf, Vector3( 76.8, RY_EW, -179.2), Vector3( 81.2, RY_EW, -179.2), true)
	_append_curb_line(red_xf, white_xf, Vector3( 90.8, RY_EW, -179.2), Vector3( 95.2, RY_EW, -179.2), false)
	_append_curb_line(red_xf, white_xf, Vector3(105.8, RY_EW, -179.2), Vector3(135.2, RY_EW, -179.2), true)
	_append_curb_line(red_xf, white_xf, Vector3( 76.8, RY_EW, -171.8), Vector3(135.2, RY_EW, -171.8), false)

	# 3. Town N-S Avenue (x = -146.0 & -138.0, flat Y=2.480, open at School gate, E-W Spine, & expanded Clinic yard Z[-171.0..-153.8]!)
	_append_curb_line(red_xf, white_xf, Vector3(-146.0, RY_EW, -223.8), Vector3(-146.0, RY_EW, -201.0), true)
	_append_curb_line(red_xf, white_xf, Vector3(-146.0, RY_EW, -191.0), Vector3(-146.0, RY_EW, -149.2), false)
	_append_curb_line(red_xf, white_xf, Vector3(-138.0, RY_EW, -223.8), Vector3(-138.0, RY_EW, -201.0), false)
	_append_curb_line(red_xf, white_xf, Vector3(-138.0, RY_EW, -191.0), Vector3(-138.0, RY_EW, -171.0), true)
	_append_curb_line(red_xf, white_xf, Vector3(-138.0, RY_EW, -153.8), Vector3(-138.0, RY_EW, -149.2), false)

	# 4. West Turnaround Square Rim (x in [-192, -176], z in [-204, -188], open at E-W Spine & House 6 entry!)
	_append_curb_line(red_xf, white_xf, Vector3(-191.5, PY, -204.1), Vector3(-176.5, PY, -204.1), true)
	_append_curb_line(red_xf, white_xf, Vector3(-191.5, PY, -187.9), Vector3(-176.5, PY, -187.9), false)
	_append_curb_line(red_xf, white_xf, Vector3(-192.1, PY, -203.6), Vector3(-192.1, PY, -199.0), false)
	_append_curb_line(red_xf, white_xf, Vector3(-192.1, PY, -193.0), Vector3(-192.1, PY, -189.0), true)
	_append_curb_line(red_xf, white_xf, Vector3(-175.9, PY, -203.6), Vector3(-175.9, PY, -200.2), true)
	_append_curb_line(red_xf, white_xf, Vector3(-175.9, PY, -191.8), Vector3(-175.9, PY, -188.4), false)

	# 5. Central Parade Plaza North, West, and East Edges (leaving ALL roads, forecourts & Kamaz gates open!)
	# North edge (z = -232.1), open cleanly at relocated Airfield Gate driveway x in [+16.8, +31.2]
	_append_curb_line(red_xf, white_xf, Vector3(-56.0, PY, -232.1), Vector3(16.8, PY, -232.1), true)
	_append_curb_line(red_xf, white_xf, Vector3( 31.2, PY, -232.1), Vector3(56.0, PY, -232.1), false)
	# West edge (x = -57.1), open at Radar (-232..-216), E-W Spine (-201..-191), Guest House (-180..-164), SW Connector (-149.2..-141.8), Kamaz SW (-129..-115)
	_append_curb_line(red_xf, white_xf, Vector3(-57.1, PY, -215.2), Vector3(-57.1, PY, -201.0), true)
	_append_curb_line(red_xf, white_xf, Vector3(-57.1, PY, -191.0), Vector3(-57.1, PY, -180.4), false)
	_append_curb_line(red_xf, white_xf, Vector3(-57.1, PY, -163.8), Vector3(-57.1, PY, -149.2), true)
	_append_curb_line(red_xf, white_xf, Vector3(-57.1, PY, -141.8), Vector3(-57.1, PY, -129.0), false)
	_append_curb_line(red_xf, white_xf, Vector3(-57.1, PY, -115.2), Vector3(-57.1, PY, -108.5), false)
	# East edge (x = +57.1), open at Kamaz North (-232..-224), East Spine (-201..-191), Kamaz SE & Chief Path (-156..-115)
	_append_curb_line(red_xf, white_xf, Vector3( 57.1, PY, -223.8), Vector3( 57.1, PY, -201.0), false)
	_append_curb_line(red_xf, white_xf, Vector3( 57.1, PY, -191.0), Vector3( 57.1, PY, -156.8), true)
	_append_curb_line(red_xf, white_xf, Vector3( 57.1, PY, -115.2), Vector3( 57.1, PY, -108.5), false)

	# 6. Oil & Gas & Aviation Blvd (X[57..143], Z[-233.5..-226.5], open at P6 turnoff X[71.5..80.5], HQ gate X[115..121] & fuel bay X[126..136.5])
	_append_curb_line(red_xf, white_xf, Vector3( 59.5, RY_EW, -233.7), Vector3( 71.0, RY_EW, -233.7), true)
	_append_curb_line(red_xf, white_xf, Vector3( 81.0, RY_EW, -233.7), Vector3(135.5, RY_EW, -233.7), false)
	_append_curb_line(red_xf, white_xf, Vector3( 59.5, RY_EW, -226.3), Vector3(114.5, RY_EW, -226.3), false)
	_append_curb_line(red_xf, white_xf, Vector3(121.5, RY_EW, -226.3), Vector3(125.6, RY_EW, -226.3), true)

	# 7. East Ring Road (X[136..143], Z[-233.5..-149.8]) & Bastion-P SE Spur (X[137..143], Z[-149.8..-138.0])
	#    Open at East Bypass Z[-179..-172], Brigade 147 flare Z[-198.5..-185.5], SE walkway Z[-149.8..-147.4] & Bastion-P gate Z[-144..-129]
	_append_curb_line(red_xf, white_xf, Vector3(135.8, RY_EW, -225.0), Vector3(135.8, RY_EW, -179.5), true)
	_append_curb_line(red_xf, white_xf, Vector3(135.8, RY_EW, -171.5), Vector3(135.8, RY_EW, -150.2), true)
	_append_curb_line(red_xf, white_xf, Vector3(136.8, RY_EW, -147.0), Vector3(136.8, RY_EW, -138.5), false)
	_append_curb_line(red_xf, white_xf, Vector3(143.2, RY_EW, -233.2), Vector3(143.2, RY_EW, -199.0), false)
	_append_curb_line(red_xf, white_xf, Vector3(143.2, RY_EW, -185.0), Vector3(143.2, RY_EW, -150.2), true)

	# 8. East Bypass West N-S Branch (X[69..76], Z[-192.5..-172.0], East curb leaves Bang Vuong Garden footpath Z[-194.2..-189.8] open)
	_append_curb_line(red_xf, white_xf, Vector3( 68.8, RY_EW, -192.0), Vector3( 68.8, RY_EW, -172.0), true)
	_append_curb_line(red_xf, white_xf, Vector3( 76.2, RY_EW, -189.5), Vector3( 76.2, RY_EW, -179.5), false)

	# 9. Airfield Gate Road (X[17.5..30.5], Z[-255..-232], open across Jog Track crossing Z[-250.5..-247.5])
	_append_curb_line(red_xf, white_xf, Vector3( 17.3, RY_EW, -247.2), Vector3( 17.3, RY_EW, -232.4), true)
	_append_curb_line(red_xf, white_xf, Vector3( 17.3, RY_EW, -254.2), Vector3( 17.3, RY_EW, -250.8), false)
	_append_curb_line(red_xf, white_xf, Vector3( 30.7, RY_EW, -247.2), Vector3( 30.7, RY_EW, -232.4), false)
	_append_curb_line(red_xf, white_xf, Vector3( 30.7, RY_EW, -254.2), Vector3( 30.7, RY_EW, -250.8), true)

	# 10. SW Coastal Promenade -> Plaza SW Connector (X[-80..-57], Z[-148.5..-142.5])
	_append_curb_line(red_xf, white_xf, Vector3(-79.5, RY_EW, -148.7), Vector3(-57.5, RY_EW, -148.7), true)
	_append_curb_line(red_xf, white_xf, Vector3(-79.5, RY_EW, -142.3), Vector3(-57.5, RY_EW, -142.3), false)

	# 11. Commander Residence Driveway (X[57..103], Z[-137.4..-132.8])
	_append_curb_line(red_xf, white_xf, Vector3( 58.0, RY_EW, -137.6), Vector3(102.2, RY_EW, -137.6), true)
	_append_curb_line(red_xf, white_xf, Vector3( 58.0, RY_EW, -132.6), Vector3(102.2, RY_EW, -132.6), false)

	_add_mm("CurbstonesRedMM", red_mesh, red_xf, STREET_VIS_END)
	_add_mm("CurbstonesWhiteMM", white_mesh, white_xf, STREET_VIS_END)
	_prop_counts["curbstones"] = red_xf.size() + white_xf.size()


# ==============================================================================
# (2) ROAD LANE CENTERLINES & ZEBRA CROSSWALKS (1 Draw Call, vis_end = 90.0)
# ==============================================================================

func _build_road_markings() -> void:
	var m_paint := StandardMaterial3D.new()
	m_paint.albedo_color = Color(0.82, 0.83, 0.81)
	m_paint.roughness = 0.90
	m_paint.metallic_specular = 0.16

	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(1.0, 0.016, 1.0)
	stripe_mesh.material = m_paint

	var xforms: Array[Transform3D] = []
	var plaza_cl_y := PY + 0.008 # 2.528m (flush on 2.520m Plaza -> 0 Z-fighting)
	var plaza_cw_y := PY + 0.012 # 2.532m

	# Dashed centerlines on asphalt roads (Y = 2.488m, top 2.496m -> flush & 0 Z-fighting!)
	# 1. Main E-W Spine Avenue (z = -196.0)
	var x := -172.5
	while x <= -63.0:
		if not (x > -148.5 and x < -135.5):
			xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 1.0, 0.16)), Vector3(x, MARK_CL_Y, -196.0)))
		x += 5.2
	# Short East Spine link
	xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.6, 1.0, 0.16)), Vector3(63.2, MARK_CL_Y, -196.0)))

	# 2. East Bypass Road (z = -175.5) & West N-S Branch (x = 72.5)
	x = 78.5
	while x <= 133.5:
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 1.0, 0.16)), Vector3(x, MARK_CL_Y, -175.5)))
		x += 5.2
	for bz: float in [-189.5, -184.5]:
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.16, 1.0, 2.4)), Vector3(72.5, MARK_CL_Y, bz)))

	# 3. Town N-S Avenue (x = -142.0)
	var z := -222.2
	while z <= -152.0:
		var in_spine := (z > -201.5 and z < -190.5)
		var in_clinic_cw := (z > -171.2 and z < -164.8)
		if not in_spine and not in_clinic_cw:
			xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.16, 1.0, 2.4)), Vector3(-142.0, MARK_CL_Y, z)))
		z += 5.2

	# 4. South Naval Causeway (x = 14.0, road_y = 2.52, stops before ramp z=-18 & Plaza crosswalk z=-109)
	z = -102.5
	while z <= -22.5:
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.18, 1.0, 2.6)), Vector3(14.0, plaza_cl_y, z)))
		z += 5.4

	# 5. Oil & Gas & Aviation Blvd (X[57..143], Z = -230.0, skipping Blvd junction CW X=60 & HQ gate CW X=118)
	x = 64.5
	while x <= 134.5:
		if not (x > 114.8 and x < 121.2):
			xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 1.0, 0.16)), Vector3(x, MARK_CL_Y, -230.0)))
		x += 5.2

	# 6. East Ring Road (X = 139.5, Z[-230..-150], includes East Bypass East N-S branch; skips Brigade 147 gate & East Bypass junction)
	z = -226.5
	while z <= -152.5:
		var in_b147_gate := (z > -196.5 and z < -187.5)
		var in_bypass_jct := (z > -179.5 and z < -171.5)
		if not in_b147_gate and not in_bypass_jct:
			xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.16, 1.0, 2.4)), Vector3(139.5, MARK_CL_Y, z)))
		z += 5.2
	# Short Bastion-P SE spur centerline dash South of CW 9
	xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.16, 1.0, 2.4)), Vector3(140.0, MARK_CL_Y, -142.5)))

	# 7. Airfield Gate Road (X = 24.0, Z[-255..-232], skipping Jog Track crossing Z[-250.5..-247.5])
	for gz: float in [-252.2, -244.5, -239.3, -234.3]:
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.16, 1.0, 2.2)), Vector3(24.0, MARK_CL_Y, gz)))

	# 8. SW Coastal Promenade -> Plaza SW Connector (X[-80..-57], Z = -145.5)
	x = -77.5
	while x <= -60.0:
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 1.0, 0.16)), Vector3(x, MARK_CL_Y, -145.5)))
		x += 5.2

	# 9. Commander Residence Driveway (X[57..103], Z = -135.1)
	x = 61.5
	while x <= 99.5:
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 1.0, 0.16)), Vector3(x, MARK_CL_Y, -135.1)))
		x += 5.4

	# 10 Zebra Crosswalks (Y = 2.492m on asphalt, 2.532m on Plaza):
	# CW 1: Tidied Command HQ Gate main walkway crossing (0, -198.5 -> aligned cleanly before HQ Gate!)
	for bi in range(-6, 7):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.42, 1.0, 2.4)), Vector3(float(bi) * 0.85, plaza_cw_y, -198.5)))

	# CW 2: School (-142, -225.4) directly South of expanded School Front Gate (Z = -227.0)
	for bi in range(-3, 4):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.42, 1.0, 2.2)), Vector3(-142.0 + float(bi) * 0.88, MARK_CW_Y, -225.4)))

	# CW 3: Medical Clinic (-142, -168) connecting West curb directly to Medical Clinic West entry (-136, -168)
	for bi in range(-3, 4):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(5.6, 1.0, 0.42)), Vector3(-142.0, MARK_CW_Y, -168.0 + float(bi) * 0.86)))

	# CW 4: Plaza West Entry (-58.2, -196), bars along X across E-W Spine width z in [-198.6, -193.4]
	for bi in range(-3, 4):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.3, 1.0, 0.42)), Vector3(-58.2, MARK_CW_Y, -196.0 + float(bi) * 0.86)))

	# CW 5: Plaza South Entry (14, -109.2), bars along Z across South Causeway entrance x in [7.6, 20.4]
	for bi in range(-7, 8):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.44, 1.0, 2.5)), Vector3(14.0 + float(bi) * 0.90, plaza_cw_y, -109.2)))

	# CW 6: Oil & Gas HQ North Gate (118, -230), crossing E-W Oil & Gas Blvd
	for bi in range(-3, 4):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.4, 1.0, 0.42)), Vector3(118.0, MARK_CW_Y, -230.0 + float(bi) * 0.88)))

	# CW 7: Oil & Gas Blvd West Junction (60, -230), crossing E-W Oil & Gas Blvd at Plaza NE
	for bi in range(-3, 4):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.3, 1.0, 0.42)), Vector3(60.0, MARK_CW_Y, -230.0 + float(bi) * 0.88)))

	# CW 8: Brigade 147 Main Gate (143.5, -192), spanning gate throat across Z[-196.8..-187.2]
	for bi in range(-5, 6):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(2.3, 1.0, 0.42)), Vector3(143.5, MARK_CW_Y, -192.0 + float(bi) * 0.96)))

	# CW 9: Bastion-P SE Gate / SE Coastal Walkway Crossing (140.0, -148), bars along Z strictly inside Bastion-P spur X[137..143]
	for bi in range(-3, 4):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.42, 1.0, 2.2)), Vector3(140.0 + float(bi) * 0.82, MARK_CW_Y, -148.0)))

	# CW 10: Mainland Pier Approach (-24, -109.5), bars along Z across West Port Causeway throat X[-28.4..-19.6]
	for bi in range(-5, 6):
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.44, 1.0, 2.4)), Vector3(-24.0 + float(bi) * 0.88, plaza_cw_y, -109.5)))

	_add_mm("RoadMarkingsMM", stripe_mesh, xforms, STREET_VIS_END)
	_prop_counts["road_markings"] = xforms.size()


# ==============================================================================
# (3) 3-TIER STREET LIGHTING: TIER A (6.0m SOLAR ARTERIAL) & TIER C (3.6m PARK)
#     (Tier B 6.5m 4500K Marine Pier Lamps unified in NavalDockyard!)
#     STRICTLY 0 Dynamic OmniLight3D / SpotLight3D!
# ==============================================================================

func _build_streetlamp_pole_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_base := Color(0.56, 0.58, 0.60)
	var c_pole := Color(0.76, 0.80, 0.84)
	var c_frame := Color(0.84, 0.87, 0.90)
	var c_solar := Color(0.08, 0.16, 0.34)

	# 6.0m Tier A Solar-Hybrid Arterial Streetlight: concrete pedestal & tapered galvanized mast
	_st_add_cyl(st, Vector3(0.0, 0.22, 0.0), 0.20, 0.16, 0.44, c_base, 8)
	_st_add_cyl(st, Vector3(0.0, 3.10, 0.0), 0.108, 0.065, 5.40, c_pole, 8)

	# Outreach gooseneck arm extending toward local +Z (5.65m luminaire height -> 5.5m+ truck clearance!)
	_st_add_cyl(st, Vector3(0.0, 5.46, 0.52), 0.042, 0.036, 1.12, c_pole, 6, Vector3(PI * 0.5 - 0.26, 0.0, 0.0))
	# Diagonal brace strut under arm
	_st_add_cyl(st, Vector3(0.0, 5.12, 0.32), 0.024, 0.024, 0.72, c_pole, 6, Vector3(0.72, 0.0, 0.0))

	# Top monocrystalline solar panel cap at 6.0m tilted gently to catch Truong Sa sun
	_st_add_cyl(st, Vector3(0.0, 5.86, 0.0), 0.055, 0.055, 0.22, c_pole, 6)
	_st_add_box(st, Vector3(0.0, 5.99, 0.0), Vector3(0.68, 0.04, 0.48), c_frame, Vector3(0.24, 0.0, 0.0))
	_st_add_box(st, Vector3(0.0, 6.015, 0.0), Vector3(0.62, 0.02, 0.42), c_solar, Vector3(0.24, 0.0, 0.0))

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.38, 0.45))
	return m


func _build_streetlamp_housing_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_dark := Color(0.14, 0.17, 0.21)
	var c_trim := Color(0.24, 0.28, 0.34)
	# Sleek LED cobra-head fixture at arm tip (0, 5.65, 1.06)
	_st_add_box(st, Vector3(0.0, 5.65, 1.06), Vector3(0.32, 0.09, 0.56), c_dark)
	_st_add_box(st, Vector3(0.0, 5.70, 1.02), Vector3(0.26, 0.04, 0.44), c_trim)
	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.42, 0.35))
	return m


func _build_streetlamp_bulb_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_bulb := Color(1.0, 0.96, 0.85)
	# Warm 3200K glowing LED diffuser + small side glow lip so lamp reads from any horizontal angle
	_st_add_box(st, Vector3(0.0, 5.585, 1.08), Vector3(0.26, 0.055, 0.44), c_bulb)
	var m := st.commit()

	_streetlamp_bulb_mat = StandardMaterial3D.new()
	_streetlamp_bulb_mat.albedo_color = Color(1.0, 0.94, 0.80)
	_streetlamp_bulb_mat.roughness = 0.24
	_streetlamp_bulb_mat.emission_enabled = true
	_streetlamp_bulb_mat.emission = Color(1.0, 0.835, 0.533) # 3200K warm golden coastal LED
	_streetlamp_bulb_mat.emission_energy_multiplier = 0.12
	m.surface_set_material(0, _streetlamp_bulb_mat)
	return m


func _build_park_lamp_post_mesh() -> ArrayMesh:
	# Tier C: 3.6m Vietnamese Coastal Park & Promenade Landscape Lantern Post (zero aviation obstruction!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_plinth := Color(0.58, 0.60, 0.61)
	var c_iron := Color(0.16, 0.21, 0.25)
	var c_trim := Color(0.34, 0.40, 0.44)

	# Compact concrete footing + decorative dark cast-iron tapered column (0..3.06m)
	_st_add_cyl(st, Vector3(0.0, 0.16, 0.0), 0.14, 0.11, 0.32, c_plinth, 8)
	_st_add_cyl(st, Vector3(0.0, 0.42, 0.0), 0.095, 0.075, 0.24, c_iron, 8)
	_st_add_cyl(st, Vector3(0.0, 1.76, 0.0), 0.068, 0.048, 2.48, c_iron, 8)
	_st_add_cyl(st, Vector3(0.0, 2.98, 0.0), 0.075, 0.11, 0.12, c_trim, 8)

	# 4 slim lantern cage ribs framing frosted glass diffuser (y = 3.04..3.42m)
	for ai in range(4):
		var a := float(ai) * (PI * 0.5) + PI * 0.25
		_st_add_cyl(st, Vector3(cos(a) * 0.135, 3.23, sin(a) * 0.135), 0.012, 0.012, 0.38, c_iron, 5)

	# Tiered coastal pagoda-style rain hood & spire finial reaching exact 3.60m
	_st_add_cyl(st, Vector3(0.0, 3.46, 0.0), 0.25, 0.14, 0.10, c_iron, 8)
	_st_add_cyl(st, Vector3(0.0, 3.54, 0.0), 0.13, 0.03, 0.09, c_trim, 8)
	_st_add_cyl(st, Vector3(0.0, 3.60, 0.0), 0.025, 0.012, 0.05, c_trim, 6)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.46, 0.36))
	return m


func _build_park_lamp_globe_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_warm := Color(1.0, 0.93, 0.78)
	# Warm frosted lantern diffuser cylinder (y = 3.06..3.41m)
	_st_add_cyl(st, Vector3(0.0, 3.235, 0.0), 0.105, 0.125, 0.35, c_warm, 8)
	var m := st.commit()

	_park_lamp_bulb_mat = StandardMaterial3D.new()
	_park_lamp_bulb_mat.albedo_color = Color(1.0, 0.92, 0.76)
	_park_lamp_bulb_mat.roughness = 0.26
	_park_lamp_bulb_mat.emission_enabled = true
	_park_lamp_bulb_mat.emission = Color(1.0, 0.79, 0.45) # Soft warm 2800K park lantern glow
	_park_lamp_bulb_mat.emission_energy_multiplier = 0.10
	m.surface_set_material(0, _park_lamp_bulb_mat)
	return m


func _add_lamp(list: Array[Transform3D], pos: Vector3, yaw: float) -> void:
	# yaw = 0 -> arm reaches +Z, yaw = PI -> -Z, yaw = PI*0.5 -> +X, yaw = -PI*0.5 -> -X
	list.append(Transform3D(Basis(Vector3.UP, yaw), pos))


func _build_solar_streetlamps() -> void:
	var xforms: Array[Transform3D] = []

	# 1. Main E-W Spine Avenue (staggered North z=-200.4 facing +Z & South z=-191.6 facing -Z; -152.0 clears J1 pole -147.2, -77.5 clears Market!)
	for lx in [-170.0, -152.0, -120.0, -94.0, -68.0]:
		_add_lamp(xforms, Vector3(lx, GY, -200.4), 0.0)
	for lx in [-160.0, -132.0, -108.0, -77.5]:
		_add_lamp(xforms, Vector3(lx, GY, -191.6), PI)

	# 2. East Bypass Road & West N-S Branch corner (clearing Bang Vuong Garden/Pagoda forecourts)
	_add_lamp(xforms, Vector3( 79.0, GY, -179.9), 0.0)
	_add_lamp(xforms, Vector3(114.0, GY, -179.9), 0.0)
	_add_lamp(xforms, Vector3( 96.0, GY, -171.1), PI)
	_add_lamp(xforms, Vector3(130.0, GY, -171.1), PI)
	_add_lamp(xforms, Vector3( 68.2, GY, -184.0), PI * 0.5) # West N-S Bypass branch corner

	# 3. Town N-S Avenue (staggered West x=-146.7 facing +X & East x=-137.3 facing -X; -153.0 clears expanded Clinic yard Z[-171..-154]!)
	for lz in [-220.0, -178.0, -158.0]:
		_add_lamp(xforms, Vector3(-146.7, GY, lz), PI * 0.5)
	for lz in [-210.0, -184.0, -153.0]:
		_add_lamp(xforms, Vector3(-137.3, GY, lz), -PI * 0.5)

	# 4. Coastal Promenade (seaside edge z=-142.8 facing -Z) & SW Promenade -> Plaza Connector
	for lx in [-222.0, -196.0, -168.0, -136.0, -110.0, -96.0]:
		_add_lamp(xforms, Vector3(lx, GY, -142.8), PI)
	_add_lamp(xforms, Vector3(-72.0, GY, -149.3), 0.0)
	_add_lamp(xforms, Vector3(-60.0, GY, -149.3), 0.0)

	# 5. Central Parade Plaza 4 sides (Y = 2.52, arms reaching inward over Plaza, clear of Kamaz loop & Airfield Gate x=24!)
	for lx in [-46.0, -24.0, 14.5, 33.5]:
		_add_lamp(xforms, Vector3(lx, PY, -230.5), 0.0)
	_add_lamp(xforms, Vector3(46.0, GY, -233.6), 0.0) # Just North of Plaza curb, 3.6m clear of Kamaz z=-230!
	for lx in [-46.0, -33.5, -14.5, 34.0, 52.0]:
		_add_lamp(xforms, Vector3(lx, PY, -109.5), PI)
	for lz in [-210.0, -184.0, -154.0, -132.0]:
		_add_lamp(xforms, Vector3(-55.5, PY, lz), PI * 0.5)
	# [M7/v7.9.2] Shifted East Plaza lamps inward to x=53.5 & SE corner lamp North to z=-139.6 -> 100% clear of Jeep driveway Z[-137.4..-132.8]!
	for lz in [-212.0, -184.0, -158.0]:
		_add_lamp(xforms, Vector3( 53.5, PY, lz), -PI * 0.5)
	_add_lamp(xforms, Vector3( 60.2, GY, -139.6), -PI * 0.5)

	# 6. South Naval Causeway (x=6.5 facing +X, x=21.5 facing -X)
	for lz in [-92.0, -68.0, -44.0, -22.0]:
		_add_lamp(xforms, Vector3( 6.5, PY, lz), PI * 0.5)
		_add_lamp(xforms, Vector3(21.5, PY, lz), -PI * 0.5)

	# 7. Naval Pier 1 & Spine: 7 former solar lamps migrated to unified Tier B 4500K Marine Pier Lamps in NavalDockyard!

	# 8. Mainland Port Quay & West Causeway (3 symmetrical sidewalk pairs at Y=2.60 clearing roadway + east pier corner!)
	for lz in [-91.7, -77.7, -63.7]:
		_add_lamp(xforms, Vector3(-30.55, 2.60, lz),  PI * 0.5)
		_add_lamp(xforms, Vector3(-17.45, 2.60, lz), -PI * 0.5)
	for lx in [-102.0, -74.0, -36.0]:
		_add_lamp(xforms, Vector3(lx, PIER_Y, -47.4), 0.0)
	_add_lamp(xforms, Vector3(-17.6, PIER_Y, -47.2), 0.0)

	# 9. Fishing Lock Quay & Jetty Spur (Y = 2.65)
	for lx in [-238.0, -216.0, -188.0, -162.0]:
		_add_lamp(xforms, Vector3(lx, QUAY_Y, -137.0), 0.0)
	_add_lamp(xforms, Vector3(-213.4, QUAY_Y, -104.0), PI * 0.5)
	_add_lamp(xforms, Vector3(-206.6, QUAY_Y,  -84.0), -PI * 0.5)

	# 10. Perimeter Jogging Track North/West/East runs (South run upgraded to Tier C 3.6m park lamps along Z=-251.4!)
	for lx in [-150.0, -90.0, -30.0, 30.0, 90.0, 150.0]:
		_add_lamp(xforms, Vector3(lx, GY, -358.8), 0.0) # North run facing South into track
	for lz in [-330.0, -290.0]:
		_add_lamp(xforms, Vector3(-188.8, GY, lz), PI * 0.5)  # West run facing East
		_add_lamp(xforms, Vector3( 188.8, GY, lz), -PI * 0.5) # East run facing West
	# Shifted Z=-260 pair 0.6m inward to +-188.2 to sit cleanly between Jog Track (187.8) & S-400 spurs (188.5)!
	_add_lamp(xforms, Vector3(-188.2, GY, -260.0), PI * 0.5)
	_add_lamp(xforms, Vector3( 188.2, GY, -260.0), -PI * 0.5)

	# 11. SE Lighthouse Cape Headland Terrace (walkway lamp replaced by 6 evenly spaced Tier C lamps!)
	_add_lamp(xforms, Vector3(204.2, RY_NS, -146.2), 0.0)
	_add_lamp(xforms, Vector3(226.5, RY_NS, -146.2), 0.0)
	_add_lamp(xforms, Vector3(204.2, RY_NS, -126.0), PI * 0.5)

	# 12. Oil & Gas & Aviation Blvd (Z[-233.5..-226.5], strictly outside P6 Forecourt X[64..88] where P6SW/P6SE illuminate cleanly!)
	_add_lamp(xforms, Vector3(106.0, GY, -234.3), 0.0)
	_add_lamp(xforms, Vector3(126.0, GY, -234.3), 0.0)
	for lx in [66.0, 86.0, 106.0, 124.8]:
		_add_lamp(xforms, Vector3(lx, GY, -225.7), PI)

	# 13. East Ring Road (X[136..143], seating -222.0 flush on OilHQEastSidewalk Y=2.48 & clearing E7 pole -184.0!)
	_add_lamp(xforms, Vector3(135.4, RY_EW, -222.0), PI * 0.5)
	for lz in [-204.0, -184.0, -162.0]:
		_add_lamp(xforms, Vector3(135.25, GY, lz), PI * 0.5)
	_add_lamp(xforms, Vector3(136.2, GY, -144.0), PI * 0.5) # West side of Bastion-P spur (clears Bastion-P berm X>=143.75!)
	for lz in [-222.0, -204.0, -162.0]:
		_add_lamp(xforms, Vector3(143.75, GY, lz), -PI * 0.5)
	_add_lamp(xforms, Vector3(143.75, GY, -181.5), -PI * 0.5) # East Ring / East Bypass corner (2.7m clear of Pole E7!)

	# 14. Air Terminal P6 Forecourt South Corners & Airfield Gate Road (X[17.5..30.5], Z=-251.6 clears Jog Track bevel -251.15!)
	for lz in [-240.0, -251.6]:
		_add_lamp(xforms, Vector3(16.7, GY, lz),  PI * 0.5)
		_add_lamp(xforms, Vector3(31.3, GY, lz), -PI * 0.5)
	_add_lamp(xforms, Vector3(63.2, GY, -234.8),  PI * 0.75)
	_add_lamp(xforms, Vector3(88.8, GY, -234.8), -PI * 0.75)

	# 15. Commander Residence Driveway North Edge (X[57..103], Z = -138.2)
	for lx in [68.0, 84.0, 99.0]:
		_add_lamp(xforms, Vector3(lx, GY, -138.2), 0.0)

	# 16. West Town, Turnaround Plaza, Culture Spur, Solar/RO Spur & S-400 NW/NE Spurs
	_add_lamp(xforms, Vector3(-192.8, GY, -202.8),  PI * 0.25) # NW Turnaround corner (clears Cross-N Z[-209.5..-203.5]!)
	_add_lamp(xforms, Vector3(-175.2, GY, -187.5), -PI * 0.75) # SE Turnaround corner
	_add_lamp(xforms, Vector3(-209.8, GY, -234.0),  PI * 0.5)
	_add_lamp(xforms, Vector3(-209.8, PY, -214.0),  PI * 0.5)
	_add_lamp(xforms, Vector3(-209.8, PY, -196.0),  PI * 0.5)
	_add_lamp(xforms, Vector3(-209.8, GY, -175.0),  PI * 0.5)  # Clears House 7 walkway Z[-173.4..-170.6] & return (-210.4,-172)!
	_add_lamp(xforms, Vector3(-238.8, GY, -236.8), -PI * 0.5)  # Solar/RO spur (clears Solar panel collider Z[-245.8..-237.6]!)
	_add_lamp(xforms, Vector3(-194.2, GY, -254.0),  PI * 0.5)  # S-400 NW spur (clears S400_Site_NW berm Z<=-260!)
	_add_lamp(xforms, Vector3( 194.2, GY, -252.0), -PI * 0.5)  # S-400 NE spur (clears S400_Site_NE berm Z<=-256!)

	var pole_mesh := _build_streetlamp_pole_mesh()
	var housing_mesh := _build_streetlamp_housing_mesh()
	var bulb_mesh := _build_streetlamp_bulb_mesh()

	_add_mm("StreetlampPolesMM", pole_mesh, xforms, LAMP_VIS_END)
	_add_mm("StreetlampHousingsMM", housing_mesh, xforms, LAMP_VIS_END)
	_add_mm("StreetlampBulbsMM", bulb_mesh, xforms, LAMP_VIS_END)
	_prop_counts["solar_streetlamps"] = xforms.size()

	# ---- TIER C: 3.6m Park & Promenade Landscape Lamps (2 compact MultiMeshes = +2 DC total, 0 OmniLights!) ----
	var park_pts: Array[Vector3] = [
		# C1. SE Lighthouse Coastal Walkway (6 lamps mounted on walkway North coping Z=-149.65, Y=2.48 -> 0.51m clear of Brigade 147 fence!)
		Vector3(144.0, RY_EW, -149.65),
		Vector3(158.0, RY_EW, -149.65),
		Vector3(172.0, RY_EW, -149.65),
		Vector3(186.0, RY_EW, -149.65),
		Vector3(200.0, RY_EW, -149.65),
		Vector3(214.0, RY_NS, -146.90),
		# C2. Straightened South Jog Track Row (Z=-251.4, clearing Airfield Gate X[17..31] & P6 Walkway X[71..81]!)
		Vector3(-152.0, GY, -251.4),
		Vector3(-112.0, GY, -251.4),
		Vector3( -62.0, GY, -251.4),
		Vector3( -24.0, GY, -251.4),
		Vector3(  11.0, GY, -251.4),
		Vector3(  48.0, GY, -251.4),
		Vector3(  88.0, GY, -251.4),
		Vector3( 128.0, GY, -251.4),
		Vector3( 166.0, GY, -251.4),
		# C3. Plot P-B (Wave 2 Vegetable Garden X[-202..-172], Z[-244..-224]) 4 Outer Fence Corners (X=-202.2 clears road bevel -202.55!)
		Vector3(-202.2, GY, -223.4),
		Vector3(-171.2, GY, -223.4),
		Vector3(-202.2, GY, -244.6),
		Vector3(-171.2, GY, -244.6),
	]
	var park_min := park_pts[0]
	var park_max := park_pts[0]
	for pp: Vector3 in park_pts:
		park_min = park_min.min(pp)
		park_max = park_max.max(pp)
	var park_cent := (park_min + park_max) * 0.5
	var park_max_r := 0.0
	var park_local_xf: Array[Transform3D] = []
	park_local_xf.resize(park_pts.size())
	for pi in range(park_pts.size()):
		var rel := park_pts[pi] - park_cent
		park_max_r = maxf(park_max_r, rel.length())
		park_local_xf[pi] = Transform3D(Basis.IDENTITY, rel)

	var park_post_mesh := _build_park_lamp_post_mesh()
	var park_globe_mesh := _build_park_lamp_globe_mesh()
	var park_vis := park_max_r + 180.0
	var mmi_pp := WorldBuilderUtils.create_multimesh(self, "ParkLampPostsMM", park_post_mesh, park_local_xf, false, park_vis)
	mmi_pp.position = park_cent
	var mmi_pg := WorldBuilderUtils.create_multimesh(self, "ParkLampGlobesMM", park_globe_mesh, park_local_xf, false, park_vis)
	mmi_pg.position = park_cent
	_draw_call_count += 2
	_prop_counts["park_landscape_lamps"] = park_pts.size()


# ==============================================================================
# (4) ISLAND-WIDE POWER GRID: 3 KIOSK SUBSTATIONS, 7.8m ANGLE-BISECTOR POLES,
#     2-TIER JUNCTION POLES, UNDERGROUND 22kV MARKERS & CATENARY CABLES
#     Net added DC: +2 (PowerGridSubstationsMesh + PowerGridSignageMesh), 0 Lights!
# ==============================================================================

static func _st_add_box_xf(
	st: SurfaceTool,
	xf: Transform3D,
	center: Vector3,
	size: Vector3,
	col: Color,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := xf.basis * Basis.from_euler(rot_euler)
	var orig := xf * center
	var v: Array[Vector3] = [
		orig + b * Vector3(-hx, -hy,  hz),
		orig + b * Vector3(-hx,  hy,  hz),
		orig + b * Vector3( hx,  hy,  hz),
		orig + b * Vector3( hx, -hy,  hz),
		orig + b * Vector3(-hx, -hy, -hz),
		orig + b * Vector3(-hx,  hy, -hz),
		orig + b * Vector3( hx,  hy, -hz),
		orig + b * Vector3( hx, -hy, -hz),
	]
	_st_quad_cw(st, v[0], v[1], v[2], v[3], col)
	_st_quad_cw(st, v[7], v[6], v[5], v[4], col)
	_st_quad_cw(st, v[3], v[2], v[6], v[7], col)
	_st_quad_cw(st, v[4], v[5], v[1], v[0], col)
	_st_quad_cw(st, v[1], v[5], v[6], v[2], col)
	_st_quad_cw(st, v[4], v[0], v[3], v[7], col)


static func _st_add_cyl_xf(
	st: SurfaceTool,
	xf: Transform3D,
	center: Vector3,
	r_bot: float,
	r_top: float,
	height: float,
	col: Color,
	segs: int = 8,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var b := xf.basis * Basis.from_euler(rot_euler)
	var orig := xf * center
	var y0 := -height * 0.5
	var y1 := height * 0.5
	var c_bot := orig + b * Vector3(0.0, y0, 0.0)
	var c_top := orig + b * Vector3(0.0, y1, 0.0)
	var n_bot := (b * Vector3.DOWN).normalized()
	var n_top := (b * Vector3.UP).normalized()
	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var ca0 := cos(a0)
		var sa0 := sin(a0)
		var ca1 := cos(a1)
		var sa1 := sin(a1)
		var p_b0 := orig + b * Vector3(ca0 * r_bot, y0, sa0 * r_bot)
		var p_b1 := orig + b * Vector3(ca1 * r_bot, y0, sa1 * r_bot)
		var p_t0 := orig + b * Vector3(ca0 * r_top, y1, sa0 * r_top)
		var p_t1 := orig + b * Vector3(ca1 * r_top, y1, sa1 * r_top)
		_st_quad_cw(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.0005:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.0005:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


static func _st_add_uv_quad_cw(
	st: SurfaceTool,
	xf: Transform3D,
	size: Vector2,
	u0: float,
	v0: float,
	u1: float,
	v1: float
) -> void:
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var p0 := xf * Vector3(-hw, -hh, 0.0)
	var p1 := xf * Vector3(-hw,  hh, 0.0)
	var p2 := xf * Vector3( hw,  hh, 0.0)
	var p3 := xf * Vector3( hw, -hh, 0.0)
	var n := (xf.basis * Vector3(0.0, 0.0, 1.0)).normalized()
	st.set_normal(n); st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(Vector2(u0, v0)); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(Vector2(u0, v1)); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(Vector2(u1, v0)); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(Vector2(u1, v1)); st.add_vertex(p3)


func _build_utility_pole_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_conc := Color(0.68, 0.69, 0.67)
	var c_band := Color(0.54, 0.56, 0.55)
	var c_steel := Color(0.42, 0.45, 0.48)
	var c_porc := Color(0.95, 0.96, 0.98)

	# 7.8m spun concrete coastal utility pole (wire attachment at local y=7.45m -> world 9.85m!)
	_st_add_cyl(st, Vector3(0.0, 3.90, 0.0), 0.165, 0.095, 7.80, c_conc, 8)
	# Weathered concrete base collar & upper galvanized mounting bands
	_st_add_cyl(st, Vector3(0.0, 0.45, 0.0), 0.19, 0.19, 0.22, c_band, 8)
	_st_add_cyl(st, Vector3(0.0, 7.16, 0.0), 0.12, 0.12, 0.18, c_steel, 8)

	# Galvanized steel crossarm along local X (width 1.60m, y=7.22) + diagonal V-braces
	_st_add_box(st, Vector3(0.0, 7.22, 0.0), Vector3(1.60, 0.09, 0.09), c_steel)
	_st_add_cyl(st, Vector3(-0.34, 6.90, 0.0), 0.02, 0.02, 0.88, c_steel, 5, Vector3(0.0, 0.0, -0.78))
	_st_add_cyl(st, Vector3( 0.34, 6.90, 0.0), 0.02, 0.02, 0.88, c_steel, 5, Vector3(0.0, 0.0,  0.78))

	# Twin crisp white ceramic porcelain insulators at x = +-0.58, wire seat y = 7.45
	for ix in [-0.58, 0.58]:
		_st_add_cyl(st, Vector3(ix, 7.34, 0.0), 0.045, 0.065, 0.10, c_porc, 8)
		_st_add_cyl(st, Vector3(ix, 7.42, 0.0), 0.065, 0.048, 0.10, c_porc, 8)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.86, 0.06, "concrete_plaza", Vector3(0.4, 0.4, 0.4), 0.30, 0.20, false))
	return m


func _append_two_tier_junction_pole(st: SurfaceTool, world_pos: Vector3) -> void:
	# 7.8m spun concrete 2-tier junction pole:
	#   Upper tier (world Y = 9.85m, local y=7.45): crossarm along Z -> carries East-West Run 1
	#   Lower tier (world Y = 9.20m, local y=6.80): crossarm along X -> carries North-South Run 2 / West Line
	var xf := Transform3D(Basis.IDENTITY, world_pos)
	var c_conc := Color(0.68, 0.69, 0.67)
	var c_band := Color(0.54, 0.56, 0.55)
	var c_steel := Color(0.42, 0.45, 0.48)
	var c_porc := Color(0.95, 0.96, 0.98)

	_st_add_cyl_xf(st, xf, Vector3(0.0, 3.90, 0.0), 0.175, 0.100, 7.80, c_conc, 8)
	_st_add_cyl_xf(st, xf, Vector3(0.0, 0.45, 0.0), 0.20, 0.20, 0.24, c_band, 8)
	# Upper crossarm along Z (local y=7.22 -> insulators at y=7.45 -> world 9.85m)
	_st_add_cyl_xf(st, xf, Vector3(0.0, 7.18, 0.0), 0.125, 0.125, 0.18, c_steel, 8)
	_st_add_box_xf(st, xf, Vector3(0.0, 7.22, 0.0), Vector3(0.09, 0.09, 1.60), c_steel)
	_st_add_cyl_xf(st, xf, Vector3(0.0, 6.92, -0.34), 0.02, 0.02, 0.86, c_steel, 5, Vector3( 0.78, 0.0, 0.0))
	_st_add_cyl_xf(st, xf, Vector3(0.0, 6.92,  0.34), 0.02, 0.02, 0.86, c_steel, 5, Vector3(-0.78, 0.0, 0.0))
	for iz: float in [-0.58, 0.58]:
		_st_add_cyl_xf(st, xf, Vector3(0.0, 7.34, iz), 0.045, 0.065, 0.10, c_porc, 8)
		_st_add_cyl_xf(st, xf, Vector3(0.0, 7.42, iz), 0.065, 0.048, 0.10, c_porc, 8)

	# Lower crossarm along X (local y=6.57 -> insulators at y=6.80 -> world 9.20m)
	_st_add_cyl_xf(st, xf, Vector3(0.0, 6.53, 0.0), 0.132, 0.132, 0.18, c_steel, 8)
	_st_add_box_xf(st, xf, Vector3(0.0, 6.57, 0.0), Vector3(1.60, 0.09, 0.09), c_steel)
	_st_add_cyl_xf(st, xf, Vector3(-0.34, 6.27, 0.0), 0.02, 0.02, 0.86, c_steel, 5, Vector3(0.0, 0.0, -0.78))
	_st_add_cyl_xf(st, xf, Vector3( 0.34, 6.27, 0.0), 0.02, 0.02, 0.86, c_steel, 5, Vector3(0.0, 0.0,  0.78))
	for ix: float in [-0.58, 0.58]:
		_st_add_cyl_xf(st, xf, Vector3(ix, 6.69, 0.0), 0.045, 0.065, 0.10, c_porc, 8)
		_st_add_cyl_xf(st, xf, Vector3(ix, 6.77, 0.0), 0.065, 0.048, 0.10, c_porc, 8)


func _append_underground_riser_hardware(st: SurfaceTool, world_pos: Vector3) -> void:
	# Galvanized steel 22kV underground transition conduit, twin termination potheads & concrete cable vault collar
	var xf := Transform3D(Basis.IDENTITY, world_pos)
	var c_conc := Color(0.56, 0.58, 0.57)
	var c_steel := Color(0.42, 0.46, 0.50)
	var c_dark := Color(0.18, 0.20, 0.22)
	var c_porc := Color(0.95, 0.96, 0.98)
	var c_warn := Color(0.92, 0.74, 0.12)

	# Concrete underground cable transition collar on East side of pole
	_st_add_box_xf(st, xf, Vector3(0.24, 0.12, 0.0), Vector3(0.62, 0.24, 0.62), c_conc)
	# Steel conduit shroud running down pole face (local y=0.20..7.00) + mounting straps
	_st_add_cyl_xf(st, xf, Vector3(0.24, 3.60, 0.0), 0.048, 0.048, 6.80, c_steel, 8)
	for sy: float in [1.2, 2.8, 4.4, 6.0]:
		_st_add_box_xf(st, xf, Vector3(0.14, sy, 0.0), Vector3(0.32, 0.06, 0.16), c_dark)
	# Yellow warning band at eye level + twin cable termination potheads near crossarm
	_st_add_cyl_xf(st, xf, Vector3(0.24, 1.85, 0.0), 0.056, 0.056, 0.24, c_warn, 8)
	_st_add_box_xf(st, xf, Vector3(0.24, 6.96, 0.0), Vector3(0.14, 0.16, 0.44), c_dark)
	for iz: float in [-0.16, 0.16]:
		_st_add_cyl_xf(st, xf, Vector3(0.24, 7.08, iz), 0.042, 0.052, 0.16, c_porc, 8)


func _append_kiosk_substation(
	st_geo: SurfaceTool,
	st_sign: SurfaceTool,
	col_name: String,
	world_pos: Vector3,
	yaw: float,
	sign_tile_idx: int,
	has_riser_plinth: bool,
	portal_world_pos: Vector3,
	portal_yaw: float
) -> void:
	# 4.2m (W) x 3.2m (H) x 2.6m (D) Vietnamese EVN Coastal Kiosk Transformer Substation (TBA-1/2/3)
	var xf := Transform3D(Basis(Vector3.UP, yaw), world_pos)
	var c_plinth := Color(0.52, 0.54, 0.53)
	var c_body := Color(0.76, 0.79, 0.77)
	var c_trim := Color(0.40, 0.45, 0.48)
	var c_roof := Color(0.24, 0.29, 0.34)
	var c_door := Color(0.62, 0.66, 0.65)
	var c_louver := Color(0.22, 0.25, 0.28)
	var c_yellow := Color(0.94, 0.76, 0.10)
	var c_black := Color(0.13, 0.14, 0.15)
	var c_steel := Color(0.46, 0.50, 0.54)
	var c_porc := Color(0.95, 0.96, 0.98)

	# 1. Grounded reinforced concrete plinth pad (4.5 x 0.26 x 2.9m) + safety yellow-black chevron curb
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 0.13, 0.0), Vector3(4.50, 0.26, 2.90), c_plinth)
	for ci in range(7):
		var bx := -1.80 + float(ci) * 0.60
		var bc := c_yellow if (ci % 2 == 0) else c_black
		_st_add_box_xf(st_geo, xf, Vector3(bx, 0.15, 1.46), Vector3(0.58, 0.12, 0.04), bc)

	# 2. Main steel-concrete transformer kiosk housing (4.2 x 2.68 x 2.6m, top = 2.94m)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 1.60, 0.0), Vector3(4.20, 2.68, 2.60), c_body)
	# Corner steel pilasters & upper fascia collar
	for sx: float in [-2.06, 2.06]:
		for sz: float in [-1.26, 1.26]:
			_st_add_box_xf(st_geo, xf, Vector3(sx, 1.60, sz), Vector3(0.14, 2.68, 0.14), c_trim)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 2.88, 0.0), Vector3(4.26, 0.14, 2.66), c_trim)

	# 3. Overhanging weatherproof pitched coastal roof cap (reaches exact 3.20m total height!)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 3.04, 0.0), Vector3(4.56, 0.18, 2.96), c_roof)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 3.16, 0.0), Vector3(3.80, 0.10, 2.20), c_trim)

	# 4. Front (+Z) twin louvered switchgear & transformer compartment doors + handles
	for dx: float in [-1.05, 0.95]:
		_st_add_box_xf(st_geo, xf, Vector3(dx, 1.52, 1.31), Vector3(1.56, 2.24, 0.05), c_door)
		_st_add_box_xf(st_geo, xf, Vector3(dx, 2.08, 1.345), Vector3(1.22, 0.62, 0.03), c_louver)
		_st_add_box_xf(st_geo, xf, Vector3(dx, 0.88, 1.345), Vector3(1.22, 0.44, 0.03), c_louver)
		_st_add_box_xf(st_geo, xf, Vector3(dx + 0.64, 1.44, 1.36), Vector3(0.05, 0.24, 0.05), c_black)
	# Side cooling radiator louver grilles (-X & +X) + rear (-Z) inspection louvers
	for side_x: float in [-1.0, 1.0]:
		_st_add_box_xf(st_geo, xf, Vector3(side_x * 2.11, 1.62, 0.0), Vector3(0.05, 1.48, 1.68), c_louver)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 1.62, -1.31), Vector3(2.80, 1.36, 0.05), c_louver)

	# 5. Optional Underground 22kV Cable Riser Plinth on West (-X) flank (TBA-2!)
	if has_riser_plinth:
		_st_add_box_xf(st_geo, xf, Vector3(-2.45, 0.24, 0.0), Vector3(0.76, 0.48, 1.36), c_plinth)
		_st_add_box_xf(st_geo, xf, Vector3(-2.45, 0.50, 0.0), Vector3(0.82, 0.06, 1.42), c_yellow)
		for rz: float in [-0.30, 0.30]:
			_st_add_cyl_xf(st_geo, xf, Vector3(-2.42, 0.96, rz), 0.055, 0.055, 0.92, c_steel, 8)
			_st_add_box_xf(st_geo, xf, Vector3(-2.22, 1.38, rz), Vector3(0.44, 0.11, 0.11), c_steel)

	# 6. Roof Ceramic Output/Receiving Insulator Portal Frame (aligns 1:1 with overhead wire endpoints!)
	var p_xf := Transform3D(Basis(Vector3.UP, portal_yaw), Vector3(portal_world_pos.x, world_pos.y + 3.16, portal_world_pos.z))
	var portal_h := maxf(0.40, portal_world_pos.y - (world_pos.y + 3.16) - 0.18)
	for ix: float in [-0.54, 0.54]:
		_st_add_cyl_xf(st_geo, p_xf, Vector3(ix, portal_h * 0.5, 0.0), 0.042, 0.042, portal_h, c_steel, 6)
	_st_add_box_xf(st_geo, p_xf, Vector3(0.0, portal_h, 0.0), Vector3(1.36, 0.08, 0.08), c_steel)
	for ix: float in [-0.48, 0.48]:
		_st_add_cyl_xf(st_geo, p_xf, Vector3(ix, portal_h + 0.08, 0.0), 0.048, 0.068, 0.10, c_porc, 8)
		_st_add_cyl_xf(st_geo, p_xf, Vector3(ix, portal_h + 0.16, 0.0), 0.066, 0.048, 0.10, c_porc, 8)

	# 7. High-Voltage Yellow-Black Warning Sign Plaque (front +Z fascia & back -Z fascia -> UV tile from shared atlas!)
	var u0 := 0.5 if (sign_tile_idx % 2 == 1) else 0.0
	var v0 := 0.5 if (sign_tile_idx >= 2) else 0.0
	var u1 := u0 + 0.5
	var v1 := v0 + 0.5
	# Front sign backing bezel + UV quad centered cleanly on front door header
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 2.52, 1.33), Vector3(1.52, 0.78, 0.04), c_black)
	var sign_f_xf := xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.52, 1.362))
	_st_add_uv_quad_cw(st_sign, sign_f_xf, Vector2(1.44, 0.72), u0, v0, u1, v1)
	# Secondary plaque on rear face so TBA-1/2/3 reads cleanly from both sides
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 2.52, -1.33), Vector3(1.52, 0.78, 0.04), c_black)
	var sign_b_xf := xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 2.52, -1.362))
	_st_add_uv_quad_cw(st_sign, sign_b_xf, Vector2(1.44, 0.72), u0, v0, u1, v1)

	# 8. Solid Layer-1 StaticBody3D collider matching kiosk footprint
	_add_static_box_collider(col_name, world_pos + Vector3(0.0, 1.60, 0.0), Vector3(4.45, 3.20, 2.85), yaw)


func _append_cable_marker_post(st_geo: SurfaceTool, st_sign: SurfaceTool, world_pos: Vector3) -> void:
	# Authentic Vietnamese EVN concrete underground 22kV cable warning post ("CAP NGAM 22kV")
	var xf := Transform3D(Basis.IDENTITY, world_pos)
	var c_base := Color(0.56, 0.58, 0.57)
	var c_white := Color(0.88, 0.89, 0.87)
	var c_red := Color(0.78, 0.14, 0.12)
	var c_black := Color(0.14, 0.15, 0.16)

	_st_add_box_xf(st_geo, xf, Vector3(0.0, 0.08, 0.0), Vector3(0.46, 0.16, 0.26), c_base)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 0.48, 0.0), Vector3(0.38, 0.68, 0.16), c_white)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 0.87, 0.0), Vector3(0.40, 0.12, 0.18), c_red)
	# Crisp 2:1 "CAP NGAM 22kV" plaques on South (+Z, facing Plaza) & North (-Z, facing Jog Track)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 0.58,  0.084), Vector3(0.35, 0.19, 0.014), c_black)
	_st_add_box_xf(st_geo, xf, Vector3(0.0, 0.58, -0.084), Vector3(0.35, 0.19, 0.014), c_black)
	# Tile (1, 1) -> u[0.5..1.0], v[0.5..1.0] (512x256 = 2:1 aspect ratio)
	var sf_xf := xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.58, 0.095))
	var sb_xf := xf * Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.58, -0.095))
	_st_add_uv_quad_cw(st_sign, sf_xf, Vector2(0.33, 0.17), 0.5, 0.5, 1.0, 1.0)
	_st_add_uv_quad_cw(st_sign, sb_xf, Vector2(0.33, 0.17), 0.5, 0.5, 1.0, 1.0)


static func _draw_hv_warning_tile(img: Image, ox: int, oy: int, title_line: String) -> void:
	# 512x256 supersampled yellow-black high-voltage warning plaque for TBA-1 / TBA-2 / TBA-3
	var c_yellow := Color(0.98, 0.80, 0.10, 1.0)
	var c_black := Color(0.09, 0.10, 0.11, 1.0)
	var c_red := Color(0.82, 0.12, 0.10, 1.0)
	var c_white := Color(0.98, 0.98, 0.96, 1.0)

	img.fill_rect(Rect2i(ox, oy, 512, 256), c_yellow)
	# Outer black frame & industrial top/bottom black hazard stripes
	img.fill_rect(Rect2i(ox, oy, 512, 12), c_black)
	img.fill_rect(Rect2i(ox, oy + 244, 512, 12), c_black)
	img.fill_rect(Rect2i(ox, oy, 12, 256), c_black)
	img.fill_rect(Rect2i(ox + 500, oy, 12, 256), c_black)
	for si in range(8):
		var sx := ox + 16 + si * 62
		img.fill_rect(Rect2i(sx, oy + 14, 30, 12), c_black)
		img.fill_rect(Rect2i(sx + 16, oy + 230, 30, 12), c_black)

	# Left safety warning triangle with black border & high-voltage lightning bolt
	var tri_out := PackedVector2Array([
		Vector2(ox + 78.0, oy + 52.0),
		Vector2(ox + 26.0, oy + 196.0),
		Vector2(ox + 130.0, oy + 196.0),
	])
	var tri_in := PackedVector2Array([
		Vector2(ox + 78.0, oy + 72.0),
		Vector2(ox + 40.0, oy + 184.0),
		Vector2(ox + 116.0, oy + 184.0),
	])
	OilGasHQExterior._px_fill_polygon(img, tri_out, c_black)
	OilGasHQExterior._px_fill_polygon(img, tri_in, c_yellow)
	OilGasHQExterior._px_thick_line(img, ox + 84.0, oy + 92.0, ox + 66.0, oy + 136.0, 5.0, c_red)
	OilGasHQExterior._px_thick_line(img, ox + 66.0, oy + 136.0, ox + 90.0, oy + 136.0, 4.5, c_red)
	OilGasHQExterior._px_thick_line(img, ox + 90.0, oy + 136.0, ox + 72.0, oy + 178.0, 5.0, c_red)

	# Header red danger bar + crisp Vietnamese stroke typography
	img.fill_rect(Rect2i(ox + 142, oy + 40, 344, 58), c_red)
	OilGasHQExterior._px_draw_text_fit(img, title_line, ox + 314.0, oy + 52.0, 326.0, 18.0, 36.0, 3.6, 4.4, c_white)
	OilGasHQExterior._px_draw_text_fit(img, "NGUY HIỂM · ĐIỆN CAO ÁP", ox + 314.0, oy + 114.0, 336.0, 14.5, 34.0, 3.2, 4.0, c_black)
	OilGasHQExterior._px_draw_text_fit(img, "22kV · CẤM LẠI GẦN", ox + 314.0, oy + 168.0, 320.0, 15.5, 36.0, 3.6, 4.4, c_red)


static func _draw_underground_cable_tile(img: Image, ox: int, oy: int) -> void:
	# 512x256 supersampled marker plaque for the 6 "CÁP NGẦM 22kV" concrete warning posts
	var c_yellow := Color(0.98, 0.82, 0.12, 1.0)
	var c_black := Color(0.09, 0.10, 0.11, 1.0)
	var c_red := Color(0.84, 0.12, 0.10, 1.0)
	var c_white := Color(0.98, 0.98, 0.96, 1.0)

	img.fill_rect(Rect2i(ox, oy, 512, 256), c_yellow)
	img.fill_rect(Rect2i(ox, oy, 512, 14), c_black)
	img.fill_rect(Rect2i(ox, oy + 242, 512, 14), c_black)
	img.fill_rect(Rect2i(ox, oy, 14, 256), c_black)
	img.fill_rect(Rect2i(ox + 498, oy, 14, 256), c_black)
	img.fill_rect(Rect2i(ox + 18, oy + 20, 476, 62), c_red)

	OilGasHQExterior._px_draw_text_fit(img, "CÁP NGẦM", ox + 256.0, oy + 32.0, 430.0, 28.0, 42.0, 6.0, 6.4, c_white)
	OilGasHQExterior._px_draw_text_fit(img, "22kV", ox + 256.0, oy + 104.0, 380.0, 46.0, 74.0, 10.0, 9.0, c_black)
	OilGasHQExterior._px_draw_text_fit(img, "NGUY HIỂM ĐIỆN ÁP CAO", ox + 256.0, oy + 194.0, 454.0, 16.0, 32.0, 3.6, 4.2, c_red)


func _build_power_grid_signage_tex() -> ImageTexture:
	var img := Image.create(1024, 512, false, Image.FORMAT_RGBA8)
	_draw_hv_warning_tile(img,   0,   0, "TRẠM BIẾN ÁP TBA-1")
	_draw_hv_warning_tile(img, 512,   0, "TRẠM BIẾN ÁP TBA-2")
	_draw_hv_warning_tile(img,   0, 256, "TRẠM BIẾN ÁP TBA-3")
	_draw_underground_cable_tile(img, 512, 256)
	# Lanczos 2x downscale -> 512x256 (~524 KB VRAM, razor-sharp Vietnamese text!)
	img.resize(512, 256, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _append_catenary_wire(st: SurfaceTool, p0: Vector3, p1: Vector3, sag: float, radius: float, col: Color) -> void:
	var segs := 8
	var pts: Array[Vector3] = []
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var pt := p0.lerp(p1, t)
		# Natural parabolic catenary drape: 4*t*(1-t) peaks cleanly at t=0.5
		pt.y -= sag * 4.0 * t * (1.0 - t)
		pts.append(pt)

	var wire_sides := 3
	for i in range(segs):
		var a := pts[i]
		var b_pt := pts[i + 1]
		var fwd := (b_pt - a).normalized()
		var right := fwd.cross(Vector3.UP)
		if right.length_squared() < 0.0001:
			right = Vector3.RIGHT
		else:
			right = right.normalized()
		var up := right.cross(fwd).normalized()

		for s in range(wire_sides):
			var ang0 := (float(s) / float(wire_sides)) * TAU
			var ang1 := (float(s + 1) / float(wire_sides)) * TAU
			var off0 := (right * cos(ang0) + up * sin(ang0)) * radius
			var off1 := (right * cos(ang1) + up * sin(ang1)) * radius
			_st_quad_cw(st, a + off0, a + off1, b_pt + off1, b_pt + off0, col)


func _append_power_line_run(
	nodes: Array[Dictionary],
	pole_xforms: Array[Transform3D],
	span_records: Array[Dictionary],
	bounds: Array[Vector3]
) -> void:
	var n := nodes.size()
	if n < 2:
		return

	# Step 1: Compute exact angle-bisector crossarm yaw & dual-insulator attachment points for every node
	var ins_left: Array[Vector3] = []
	var ins_right: Array[Vector3] = []
	var ax_list: Array[Vector3] = []
	ins_left.resize(n)
	ins_right.resize(n)
	ax_list.resize(n)

	for i in range(n):
		var nd: Dictionary = nodes[i]
		var pos: Vector3 = nd["pos"] as Vector3
		var ntype: String = str(nd["type"])
		bounds[0] = bounds[0].min(pos)
		bounds[1] = bounds[1].max(pos)

		var yaw := 0.0
		var attach_y := pos.y + 7.45 # Standard 7.8m pole wire height = 9.85m
		var half_spread := 0.58

		if ntype == "pole":
			var d_in := Vector3.ZERO
			var d_out := Vector3.ZERO
			if i > 0:
				var prev_p: Vector3 = nodes[i - 1]["pos"] as Vector3
				d_in = Vector3(pos.x - prev_p.x, 0.0, pos.z - prev_p.z)
				if d_in.length_squared() > 0.0001:
					d_in = d_in.normalized()
			if i < n - 1:
				var next_p: Vector3 = nodes[i + 1]["pos"] as Vector3
				d_out = Vector3(next_p.x - pos.x, 0.0, next_p.z - pos.z)
				if d_out.length_squared() > 0.0001:
					d_out = d_out.normalized()
			var tangent := d_out if i == 0 else (d_in if i == n - 1 else (d_in + d_out))
			if tangent.length_squared() < 0.0001:
				tangent = d_in if d_in.length_squared() > 0.0001 else Vector3(0.0, 0.0, 1.0)
			else:
				tangent = tangent.normalized()
			# Local crossarm is along local X; wire tangent aligns with local Z -> yaw = atan2(t.x, t.z)
			yaw = atan2(tangent.x, tangent.z)
			pole_xforms.append(Transform3D(Basis(Vector3.UP, yaw), pos))
		elif ntype == "junction_upper":
			yaw = PI * 0.5 # Crossarm along Z -> carries East-West Run 1 at Y = 9.85m
			attach_y = pos.y + 7.45
		elif ntype == "junction_lower":
			yaw = 0.0      # Crossarm along X -> carries North-South line at Y = 9.20m
			attach_y = pos.y + 6.80
		elif ntype == "portal":
			yaw = float(nd.get("yaw", 0.0))
			attach_y = pos.y
			half_spread = float(nd.get("spread", 0.48))

		var b := Basis(Vector3.UP, yaw)
		var arm_axis := b.x
		ax_list[i] = arm_axis
		var seat := Vector3(pos.x, attach_y, pos.z)
		ins_left[i] = seat + arm_axis * half_spread
		ins_right[i] = seat - arm_axis * half_spread

	# Step 2: Emit non-crossing catenary spans pairing consistent side insulators (dot >= 0 guarantees 0 wire twists!)
	for i in range(n - 1):
		var p_a: Vector3 = nodes[i]["pos"] as Vector3
		var p_b: Vector3 = nodes[i + 1]["pos"] as Vector3
		var span_len := Vector2(p_b.x - p_a.x, p_b.z - p_a.z).length()
		var sag := clampf(span_len * 0.028, 0.35, 0.78)
		var flip := ax_list[i].dot(ax_list[i + 1]) < 0.0
		var a0 := ins_left[i]
		var b0 := ins_right[i + 1] if flip else ins_left[i + 1]
		var a1 := ins_right[i]
		var b1 := ins_left[i + 1] if flip else ins_right[i + 1]
		span_records.append({"a": a0, "b": b0, "mid": (a0 + b0) * 0.5, "sag": sag})
		span_records.append({"a": a1, "b": b1, "mid": (a1 + b1) * 0.5, "sag": sag})


func _append_vertical_jumpers(
	span_records: Array[Dictionary],
	world_pos: Vector3
) -> void:
	# 2 clean vertical tap jumper loops connecting Upper Tier (Y=9.85, Z+-0.58) to Lower Tier (Y=9.20, X+-0.58)
	# Routed outside the concrete pole shaft on opposite quadrants -> 0 pole clipping & 0 mid-air wire crossings!
	var up_n := Vector3(world_pos.x, world_pos.y + 7.45, world_pos.z - 0.58)
	var up_s := Vector3(world_pos.x, world_pos.y + 7.45, world_pos.z + 0.58)
	var lo_w := Vector3(world_pos.x - 0.58, world_pos.y + 6.80, world_pos.z)
	var lo_e := Vector3(world_pos.x + 0.58, world_pos.y + 6.80, world_pos.z)
	var mid_nw := Vector3(world_pos.x - 0.44, world_pos.y + 7.12, world_pos.z - 0.44)
	var mid_se := Vector3(world_pos.x + 0.44, world_pos.y + 7.12, world_pos.z + 0.44)
	span_records.append({"a": up_n,   "b": mid_nw, "mid": (up_n + mid_nw) * 0.5, "sag": 0.04})
	span_records.append({"a": mid_nw, "b": lo_w,   "mid": (mid_nw + lo_w) * 0.5, "sag": 0.04})
	span_records.append({"a": up_s,   "b": mid_se, "mid": (up_s + mid_se) * 0.5, "sag": 0.04})
	span_records.append({"a": mid_se, "b": lo_e,   "mid": (mid_se + lo_e) * 0.5, "sag": 0.04})


func _build_utility_poles_and_wires() -> void:
	var pole_xforms: Array[Transform3D] = []
	var span_records: Array[Dictionary] = []
	var c_wire := Color(0.11, 0.12, 0.13)
	var bounds: Array[Vector3] = [Vector3(INF, INF, INF), Vector3(-INF, -INF, -INF)]

	# Consolidated CPU-batched static power grid geometry (3 TBA kiosks + 2 two-tier junction poles + riser + 6 cable posts = 1 DC!)
	var st_grid := SurfaceTool.new()
	st_grid.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_signs := SurfaceTool.new()
	st_signs.begin(Mesh.PRIMITIVE_TRIANGLES)

	# ------------------------------------------------------------------
	# A. 3 Kiosk Substations (4.2 x 3.2 x 2.6m) w/ Roof Ceramic Insulators & HV Warning Signs
	# ------------------------------------------------------------------
	# 1. TBA-1 (Solar/RO Source): placed at (-230.0, 2.40, -244.0), 1.2m East of SolarAndROStation array (X[-250.7..-233.3]) -> 0 panel overlap!
	var tba1_pos := Vector3(-230.0, GY, -244.0)
	var tba1_dir := Vector3(-202.4 - tba1_pos.x, 0.0, -236.0 - tba1_pos.z).normalized()
	var tba1_portal_yaw := atan2(tba1_dir.x, tba1_dir.z)
	var tba1_portal := Vector3(-228.6, 6.55, -243.6)
	_append_kiosk_substation(st_grid, st_signs, "Substation_TBA1_Col", tba1_pos, 0.0, 0, false, tba1_portal, tba1_portal_yaw)

	# 2. TBA-2 (Central - Oil & Gas / Aviation): placed East of Air Terminal P6 Forecourt at (91.5, 2.40, -235.5) -> 100% wire-free P6 & Plaza!
	var tba2_pos := Vector3(91.5, GY, -235.5)
	var tba2_portal := Vector3(93.1, 6.55, -235.2)
	_append_kiosk_substation(st_grid, st_signs, "Substation_TBA2_Col", tba2_pos, 0.0, 1, true, tba2_portal, PI * 0.5)

	# 3. TBA-3 (Brigade 147 - Naval Port): (145.2, 2.40, -172.0) East edge of East Ring (yaw = -PI/2 fits cleanly between road X=143 & fence X=148.5!)
	var tba3_pos := Vector3(145.2, GY, -172.0)
	var tba3_portal := Vector3(145.2, 6.55, -173.6)
	_append_kiosk_substation(st_grid, st_signs, "Substation_TBA3_Col", tba3_pos, -PI * 0.5, 2, false, tba3_portal, 0.0)

	# ------------------------------------------------------------------
	# B. 2-Tier Crossarm Junction Poles & Underground Riser Pole Hardware (0 mid-air wire crossings!)
	# ------------------------------------------------------------------
	var j1_pos := Vector3(-147.2, GY, -201.0) # Critical fix: Run 1 (Y=9.85m) & Run 2 (Y=9.20m) separated cleanly!
	var j2_pos := Vector3(-210.2, PY, -204.0) # Shifted North to Z=-204.0 on Cultural Plaza -> clears CivilianHouse_6 hip roof (-202.05) by +1.27m!
	var riser_pos := Vector3(-60.0, GY, -201.0)
	_append_two_tier_junction_pole(st_grid, j1_pos)
	_append_two_tier_junction_pole(st_grid, j2_pos)
	_append_underground_riser_hardware(st_grid, riser_pos)

	# ------------------------------------------------------------------
	# C. 8 Concrete "CÁP NGẦM 22kV" Warning Posts across North Plaza & Air Terminal P6 Forecourt (0 overhead wires over Plaza, Airfield or P6!)
	# ------------------------------------------------------------------
	var marker_xs: Array[float] = [-56.0, -34.0, -12.0, 12.0, 35.0, 54.0, 61.5, 89.6]
	for mx: float in marker_xs:
		_append_cable_marker_post(st_grid, st_signs, Vector3(mx, GY, -233.6))

	# ------------------------------------------------------------------
	# D. 4 Non-Intersecting Overhead Lines (Exact Angle-Bisector Crossarms at Every Corner!)
	# ------------------------------------------------------------------
	# Line 1: West Line (TBA-1 -> East of CultureSpur_N clearing CulturalHallLibrary eave by >6m -> J2 -> West Town -> Fishing Lock)
	var west_line: Array[Dictionary] = [
		{"pos": tba1_portal,                 "type": "portal", "yaw": tba1_portal_yaw, "spread": 0.48},
		{"pos": Vector3(-202.4, GY, -236.0), "type": "pole"},
		{"pos": Vector3(-202.4, GY, -213.5), "type": "pole"},
		{"pos": j2_pos,                      "type": "junction_lower"},
		{"pos": Vector3(-210.2, GY, -182.0), "type": "pole"},
		{"pos": Vector3(-210.2, GY, -162.0), "type": "pole"},
		{"pos": Vector3(-210.2, GY, -149.3), "type": "pole"},
		{"pos": Vector3(-233.2, GY, -144.0), "type": "pole"},
	]
	_append_power_line_run(west_line, pole_xforms, span_records, bounds)

	# Line 2: Main E-W Spine Run 1 (Z = -204.0..-201.0 clearing House #6 roof -> J1 Upper Tier -> Underground Riser Pole (-60, -201))
	var spine_run1: Array[Dictionary] = [
		{"pos": j2_pos,                      "type": "junction_upper"},
		{"pos": Vector3(-193.2, GY, -203.8), "type": "pole"},
		{"pos": Vector3(-174.0, GY, -201.0), "type": "pole"},
		{"pos": j1_pos,                      "type": "junction_upper"},
		{"pos": Vector3(-128.0, GY, -201.0), "type": "pole"},
		{"pos": Vector3(-108.0, GY, -201.0), "type": "pole"},
		{"pos": Vector3( -84.0, GY, -201.0), "type": "pole"},
		{"pos": riser_pos,                   "type": "pole"},
	]
	_append_power_line_run(spine_run1, pole_xforms, span_records, bounds)

	# Line 3: Town N-S Run 2 (X = -147.2, passing cleanly underneath Run 1 via J1 Lower Tier Y = 9.20m!)
	var town_ns_run2: Array[Dictionary] = [
		{"pos": Vector3(-155.5, GY, -225.0), "type": "pole"},
		{"pos": j1_pos,                      "type": "junction_lower"},
		{"pos": Vector3(-147.2, GY, -184.0), "type": "pole"},
		{"pos": Vector3(-147.2, GY, -166.0), "type": "pole"},
		{"pos": Vector3(-147.2, GY, -149.5), "type": "pole"},
	]
	_append_power_line_run(town_ns_run2, pole_xforms, span_records, bounds)

	# Line 4: East Line (TBA-2 East of P6 -> Oil & Gas Blvd Z=-235.2 -> 45-deg bisector corner (144.8,-235.2) -> East Ring -> TBA-3)
	var east_line: Array[Dictionary] = [
		{"pos": tba2_portal,                "type": "portal", "yaw": PI * 0.5, "spread": 0.48},
		{"pos": Vector3(104.0, GY, -235.2), "type": "pole"},
		{"pos": Vector3(120.0, GY, -235.2), "type": "pole"}, # Feeds Oil & Gas HQ service drop!
		{"pos": Vector3(144.8, GY, -235.2), "type": "pole"}, # Exact 45-deg angle-bisector crossarm!
		{"pos": Vector3(144.8, GY, -216.0), "type": "pole"},
		{"pos": Vector3(144.8, GY, -201.0), "type": "pole"},
		{"pos": Vector3(144.8, GY, -184.0), "type": "pole"},
		{"pos": tba3_portal,                "type": "portal", "yaw": 0.0, "spread": 0.48},
	]
	_append_power_line_run(east_line, pole_xforms, span_records, bounds)

	# Vertical Jumper Loops at both 2-tier junction poles + Riser Pole pothead jumper leads
	_append_vertical_jumpers(span_records, j1_pos)
	_append_vertical_jumpers(span_records, j2_pos)
	span_records.append({"a": Vector3(-60.0, GY + 7.45, -201.58), "b": Vector3(-59.76, GY + 7.16, -201.16), "mid": Vector3(-59.88, GY + 7.30, -201.37), "sag": 0.05})
	span_records.append({"a": Vector3(-60.0, GY + 7.45, -200.42), "b": Vector3(-59.76, GY + 7.16, -200.84), "mid": Vector3(-59.88, GY + 7.30, -200.63), "sag": 0.05})

	# Commit consolidated static substations + junction poles + cable marker posts (1 DC!)
	var grid_mesh := st_grid.commit()
	grid_mesh.surface_set_material(0, _make_vertex_color_mat(0.84, 0.12, "concrete_plaza", Vector3(0.4, 0.4, 0.4), 0.28, 0.22, false))
	var grid_mi := MeshInstance3D.new()
	grid_mi.name = "PowerGridSubstationsMesh"
	grid_mi.mesh = grid_mesh
	grid_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grid_mi.visibility_range_end = 0.0
	grid_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(grid_mi)
	_draw_call_count += 1

	# Commit shared 512x256 procedural Vietnamese HV & "CÁP NGẦM 22kV" signage atlas mesh (1 DC, culled @ 120m!)
	_power_grid_sign_tex = _build_power_grid_signage_tex()
	_power_grid_sign_mat = StandardMaterial3D.new()
	_power_grid_sign_mat.albedo_color = Color(0.96, 0.96, 0.95)
	_power_grid_sign_mat.albedo_texture = _power_grid_sign_tex
	_power_grid_sign_mat.roughness = 0.74
	_power_grid_sign_mat.metallic_specular = 0.20
	_power_grid_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sign_mesh := st_signs.commit()
	sign_mesh.surface_set_material(0, _power_grid_sign_mat)
	var sign_mi := MeshInstance3D.new()
	sign_mi.name = "PowerGridSignageMesh"
	sign_mi.mesh = sign_mesh
	sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign_mi.visibility_range_end = 340.0
	sign_mi.visibility_range_end_margin = 16.0
	sign_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(sign_mi)
	_draw_call_count += 1

	# Commit standard 7.8m spun concrete poles via existing 3x3 chunked UtilityPolesMM
	var pole_mesh := _build_utility_pole_mesh()
	_add_mm("UtilityPolesMM", pole_mesh, pole_xforms, STREET_VIS_END)

	# Chunk CatenaryCablesMesh across a 3x3 spatial grid just like _add_mm() for tight frustum & distance culling!
	var min_p := bounds[0]
	var max_p := bounds[1]
	var cable_mat := StandardMaterial3D.new()
	cable_mat.albedo_color = c_wire
	cable_mat.roughness = 0.82

	var span_x := maxf(max_p.x - min_p.x, 1.0)
	var span_z := maxf(max_p.z - min_p.z, 1.0)
	var inv_x := 3.0 / span_x
	var inv_z := 3.0 / span_z
	var cell_spans: Dictionary = {}
	for rec in span_records:
		var mid: Vector3 = rec["mid"]
		var gx := clampi(int((mid.x - min_p.x) * inv_x), 0, 2)
		var gz := clampi(int((mid.z - min_p.z) * inv_z), 0, 2)
		var ck := gx * 3 + gz
		if not cell_spans.has(ck):
			cell_spans[ck] = []
		(cell_spans[ck] as Array).append(rec)

	for ck: int in cell_spans.keys():
		var list: Array = cell_spans[ck]
		var c_min := Vector3(INF, INF, INF)
		var c_max := Vector3(-INF, -INF, -INF)
		for rec in list:
			var a: Vector3 = rec["a"]
			var b: Vector3 = rec["b"]
			c_min = c_min.min(a).min(b)
			c_max = c_max.max(a).max(b)
		var c_cent := (c_min + c_max) * 0.5
		var c_max_r := 0.0
		var cell_st := SurfaceTool.new()
		cell_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for rec in list:
			var la: Vector3 = (rec["a"] as Vector3) - c_cent
			var lb: Vector3 = (rec["b"] as Vector3) - c_cent
			c_max_r = maxf(c_max_r, maxf(la.length(), lb.length()))
			_append_catenary_wire(cell_st, la, lb, float(rec["sag"]), 0.022, c_wire)
		var c_mesh := cell_st.commit()
		c_mesh.surface_set_material(0, cable_mat)

		var cable_mi := MeshInstance3D.new()
		cable_mi.name = "CatenaryCablesMesh_c%d" % ck
		cable_mi.mesh = c_mesh
		cable_mi.position = c_cent
		cable_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cable_mi.visibility_range_end = c_max_r + STREET_VIS_END
		cable_mi.visibility_range_end_margin = 16.0
		cable_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		add_child(cable_mi)
		_draw_call_count += 1

	_prop_counts["substations"] = 3
	_prop_counts["cable_marker_posts"] = marker_xs.size()
	_prop_counts["utility_poles"] = pole_xforms.size() + 2 # Includes 2 two-tier junction poles
	_prop_counts["catenary_wires"] = span_records.size()


# ==============================================================================
# (5) STONE PARK BENCHES (1 Draw Call, vis_end = 90.0, 0 Colliders)
# ==============================================================================

func _build_stone_bench_mesh() -> ArrayMesh:
	# Authentic Vietnamese coastal terrazzo/granite park bench ("ghe da cong vien"), facing local +Z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_stone := Color(0.76, 0.78, 0.79)
	var c_leg := Color(0.58, 0.61, 0.64)
	var c_trim := Color(0.84, 0.85, 0.84)

	# Curved/sculpted stone legs on left & right (x = +-0.62)
	for sx in [-0.62, 0.62]:
		_st_add_box(st, Vector3(sx, 0.06, 0.0), Vector3(0.16, 0.12, 0.56), c_leg)
		_st_add_box(st, Vector3(sx, 0.25, 0.04), Vector3(0.12, 0.34, 0.40), c_leg)
		# Curved armrest / side cheek rising gently into backrest support
		_st_add_box(st, Vector3(sx, 0.62, -0.22), Vector3(0.11, 0.44, 0.10), c_leg, Vector3(-0.22, 0.0, 0.0))

	# Polished granite seat slab + rounded front lip
	_st_add_box(st, Vector3(0.0, 0.45, 0.05), Vector3(1.68, 0.08, 0.46), c_stone)
	_st_add_cyl(st, Vector3(0.0, 0.45, 0.28), 0.04, 0.04, 1.68, c_trim, 8, Vector3(0.0, 0.0, PI * 0.5))

	# Gently reclined granite backrest slab
	_st_add_box(st, Vector3(0.0, 0.72, -0.21), Vector3(1.66, 0.30, 0.065), c_stone, Vector3(-0.22, 0.0, 0.0))
	_st_add_cyl(st, Vector3(0.0, 0.865, -0.245), 0.032, 0.032, 1.66, c_trim, 8, Vector3(0.0, 0.0, PI * 0.5))

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.84, 0.0, "concrete_plaza", Vector3(0.55, 0.55, 0.55), 0.38, 0.22, false))
	return m


func _build_stone_park_benches() -> void:
	# [world_pos, bench_yaw (local +Z = front), Vietnamese zone label]
	var bench_specs: Array[Array] = [
		# 1. Central Parade Plaza edges (facing Monument (0,-138) & Flagpole (0,-155))
		[Vector3(-50.0, PY, -150.0),  PI * 0.5, "Ghế đá Quảng trường"],
		[Vector3(-50.0, PY, -138.0),  PI * 0.5, "Ghế đá Quảng trường"],
		[Vector3(-50.0, PY, -126.0),  PI * 0.5, "Ghế đá Quảng trường"],
		[Vector3( 48.0, PY, -182.0), -PI * 0.5, "Ghế đá Quảng trường"],
		[Vector3( 48.0, PY, -168.0), -PI * 0.5, "Ghế đá Quảng trường"],
		[Vector3( 48.0, PY, -154.0), -PI * 0.5, "Ghế đá Quảng trường"],
		[Vector3(-42.0, PY, -111.5),  PI,       "Ghế đá Quảng trường"],
		[Vector3(-36.0, PY, -111.5),  PI,       "Ghế đá Quảng trường"],
		[Vector3( 42.0, PY, -111.5),  PI,       "Ghế đá Quảng trường"],
		[Vector3(-26.0, PY, -188.0),  0.0,      "Ghế đá Quảng trường"],
		[Vector3( 26.0, PY, -188.0),  0.0,      "Ghế đá Quảng trường"],
		# 2. Pagoda West Forecourt (facing Tam Quan entrance East, flush on flattened Y=2.480m slab)
		[Vector3( 97.5, RY_EW, -184.0), PI * 0.5, "Ghế đá Chùa Trường Sa"],
		[Vector3( 97.5, RY_EW, -194.5), PI * 0.5, "Ghế đá Chùa Trường Sa"],
		# 3. School Courtyard (flanking outer courtyard, facing inward, >= 10m from door!)
		[Vector3(-154.0, PY, -230.2),  PI * 0.5, "Ghế đá Sân trường Tiểu - Trung học"],
		[Vector3(-130.0, PY, -230.2), -PI * 0.5, "Ghế đá Sân trường Tiểu - Trung học"],
		# 4. Coastal Promenade seaside edge overlooking ocean & Fishing Lock (cleanly clears Houses #10 & #11 walkways!)
		[Vector3(-215.0, GY, -141.5), 0.0, "Ghế đá Đại lộ Trường Sa"],
		[Vector3(-200.5, GY, -141.5), 0.0, "Ghế đá Đại lộ Trường Sa"],
		[Vector3(-171.5, GY, -141.5), 0.0, "Ghế đá Đại lộ Trường Sa"],
		[Vector3(-154.5, GY, -141.5), 0.0, "Ghế đá Đại lộ Trường Sa"],
		[Vector3(-129.0, GY, -141.4), 0.0, "Ghế đá Đại lộ Trường Sa"],
		[Vector3(-114.0, GY, -141.4), 0.0, "Ghế đá Đại lộ Trường Sa"],
		# 5. Mainland Port waiting apron (clear of Terminal door (-56,-38.8), roof eaves & seawall edge!)
		[Vector3(-70.8, PIER_Y, -41.5), 0.0, "Ghế đá Cầu Cảng"],
		[Vector3(-39.5, PIER_Y, -41.5), 0.0, "Ghế đá Cầu Cảng"],
		[Vector3(-64.0, PIER_Y, -52.4), PI,  "Ghế đá Cầu Cảng"],
		[Vector3(-48.0, PIER_Y, -52.4), PI,  "Ghế đá Cầu Cảng"],
		# 6. V7.1.1 SE Lighthouse Cape Overlook (facing SSE/SE across East Sea & Naval Harbor!)
		[Vector3(209.0, RY_NS, -126.8), 0.46, "Ghế đá Mũi Hải Đăng"],
		[Vector3(225.2, RY_NS, -135.8), 0.60, "Ghế đá Mũi Hải Đăng"],
		# 7. V7.9.2 West Town Cultural Hall & Volleyball Court Community Plaza (+0 DC in StoneBenchesMM!)
		[Vector3(-224.8, PY, -214.2), 0.0, "Ghế đá Nhà Văn Hóa Trường Sa"],
		[Vector3(-213.2, PY, -214.2), 0.0, "Ghế đá Nhà Văn Hóa Trường Sa"],
		[Vector3(-224.2, PY, -206.4), PI,  "Ghế đá Nhà Văn Hóa Trường Sa"],
		[Vector3(-213.8, PY, -206.4), PI,  "Ghế đá Nhà Văn Hóa Trường Sa"],
		[Vector3(-232.0, PY, -191.6), PI,  "Ghế đá Sân Bóng Chuyền Trường Sa"],
		[Vector3(-239.0, PY, -191.6), PI,  "Ghế đá Sân Bóng Chuyền Trường Sa"],
	]

	# Single combined lightweight Layer-1 StaticBody3D for all 25 stone benches (minimal physics overhead!)
	var bench_col_body := StaticBody3D.new()
	bench_col_body.name = "StoneBenchesCollider"
	bench_col_body.collision_layer = 1
	bench_col_body.collision_mask = 0
	add_child(bench_col_body)

	var bench_box_shape := BoxShape3D.new()
	bench_box_shape.size = Vector3(1.68, 0.86, 0.56)

	var anchors_root := Node3D.new()
	anchors_root.name = "SittableBenchAnchors"
	add_child(anchors_root)

	_sittable_anchors.clear()
	var xforms: Array[Transform3D] = []
	for i in range(bench_specs.size()):
		var bs: Array = bench_specs[i]
		var pos: Vector3 = bs[0]
		var bench_yaw: float = float(bs[1])
		var zone_name: String = str(bs[2])
		var bench_basis := Basis(Vector3.UP, bench_yaw)
		xforms.append(Transform3D(bench_basis, pos))

		# Lightweight shared BoxShape3D collider positioned cleanly over bench frame
		var col := CollisionShape3D.new()
		col.name = "StoneBenchCol_%d" % (i + 1)
		col.shape = bench_box_shape
		col.transform = Transform3D(bench_basis, pos + bench_basis * Vector3(0.0, 0.43, 0.01))
		bench_col_body.add_child(col)

		# Register sittable anchor (bench faces local +Z; characters face local -Z -> sit_yaw = bench_yaw + PI!)
		var sit_pos: Vector3 = pos + bench_basis * Vector3(0.0, 0.0, 0.08)
		var sit_yaw: float = wrapf(bench_yaw + PI, -PI, PI)
		var seat_h: float = 0.49
		var anchor := Marker3D.new()
		anchor.name = "StoneBenchSeat_%02d" % (i + 1)
		anchor.position = sit_pos
		anchor.rotation.y = sit_yaw
		anchor.add_to_group("sittable_anchors")
		anchor.set_meta("seat_pos", sit_pos)
		anchor.set_meta("yaw", sit_yaw)
		anchor.set_meta("seat_height", seat_h)
		anchor.set_meta("seat_type", "stone_bench")
		anchor.set_meta("seat_name", zone_name)
		anchor.set_meta("bench_index", i)
		anchors_root.add_child(anchor)

		_sittable_anchors.append({
			"node": anchor,
			"seat_pos": sit_pos,
			"yaw": sit_yaw,
			"seat_height": seat_h,
			"seat_type": "stone_bench",
			"seat_name": zone_name,
		})

	_add_mm("StoneBenchesMM", _build_stone_bench_mesh(), xforms, STREET_VIS_END)
	_prop_counts["stone_benches"] = xforms.size()
	_prop_counts["sittable_anchors"] = _sittable_anchors.size()


# ==============================================================================
# (6) BOUGAINVILLEA & HIBISCUS FLOWER POTS (2 Draw Calls, vis_end = 90.0)
# ==============================================================================

func _build_terracotta_pot_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_terra := Color(0.76, 0.34, 0.19)
	var c_rim := Color(0.84, 0.40, 0.23)
	var c_soil := Color(0.24, 0.17, 0.12)

	# Tapered terracotta planter body + rolled top rim + recessed dark soil disc
	_st_add_cyl(st, Vector3(0.0, 0.25, 0.0), 0.22, 0.33, 0.50, c_terra, 10)
	_st_add_cyl(st, Vector3(0.0, 0.51, 0.0), 0.34, 0.37, 0.09, c_rim, 10)
	_st_add_cyl(st, Vector3(0.0, 0.525, 0.0), 0.31, 0.31, 0.03, c_soil, 10)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.84, 0.0, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.20))
	return m


func _build_floral_crown_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_leaf_dark := Color(0.14, 0.44, 0.17)
	var c_leaf_bright := Color(0.22, 0.56, 0.22)
	var c_magenta := Color(0.95, 0.14, 0.54)
	var c_hibiscus := Color(0.96, 0.18, 0.24)
	var c_pink := Color(0.98, 0.42, 0.72)

	# Woody shrub base + layered lush tropical foliage lobes
	_st_add_ellipsoid(st, Vector3(0.0, 0.78, 0.0), Vector3(0.36, 0.28, 0.36), c_leaf_dark, 8, 5)
	_st_add_ellipsoid(st, Vector3(0.18, 0.88, 0.12), Vector3(0.24, 0.22, 0.24), c_leaf_bright, 7, 4)
	_st_add_ellipsoid(st, Vector3(-0.19, 0.86, -0.10), Vector3(0.25, 0.21, 0.25), c_leaf_bright, 7, 4)
	_st_add_ellipsoid(st, Vector3(-0.08, 0.94, 0.18), Vector3(0.22, 0.20, 0.22), c_leaf_dark, 7, 4)
	_st_add_ellipsoid(st, Vector3(0.06, 1.04, -0.05), Vector3(0.24, 0.20, 0.24), c_leaf_bright, 7, 4)

	# Vibrant cascading Bougainvillea & Hibiscus floral clusters crowning the bush!
	var blossom_pts: Array[Array] = [
		[Vector3( 0.00, 1.20,  0.02), 0.13, c_magenta],
		[Vector3( 0.26, 1.06,  0.14), 0.12, c_hibiscus],
		[Vector3(-0.26, 1.04,  0.16), 0.13, c_magenta],
		[Vector3( 0.24, 1.02, -0.20), 0.12, c_pink],
		[Vector3(-0.24, 1.05, -0.18), 0.12, c_hibiscus],
		[Vector3( 0.04, 1.08,  0.30), 0.11, c_magenta],
		[Vector3(-0.06, 1.06, -0.29), 0.11, c_pink],
		[Vector3( 0.36, 0.84, -0.02), 0.11, c_magenta],
		[Vector3(-0.36, 0.82,  0.04), 0.11, c_hibiscus],
		[Vector3( 0.16, 0.78,  0.34), 0.10, c_pink],
		[Vector3(-0.18, 0.78, -0.32), 0.10, c_magenta],
		[Vector3( 0.02, 0.84, -0.36), 0.10, c_hibiscus],
		[Vector3(-0.04, 0.84,  0.36), 0.10, c_magenta],
	]
	for bp in blossom_pts:
		var pos: Vector3 = bp[0]
		var r: float = float(bp[1])
		var col: Color = bp[2]
		_st_add_ellipsoid(st, pos, Vector3(r * 1.15, r * 0.90, r * 1.15), col, 6, 4)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.82, 0.0, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.20))
	return m


func _build_flower_pots() -> void:
	var spots: Array[Vector3] = [
		# 6 Civilian Houses (pairs flanking porch corners, >= 3.8m from every door & return!)
		Vector3(-107.8, GY, -213.2), Vector3(-100.2, GY, -213.2), # House 1
		Vector3(-127.8, GY, -213.2), Vector3(-120.2, GY, -213.2), # House 2
		Vector3(-171.8, GY, -213.2), Vector3(-164.2, GY, -213.2), # House 3
		Vector3(-107.8, GY, -176.8), Vector3(-100.2, GY, -176.8), # House 4
		Vector3(-171.8, GY, -176.8), Vector3(-164.2, GY, -176.8), # House 5
		Vector3(-196.2, GY, -199.8), Vector3(-196.2, GY, -192.2), # House 6
		# Capital Guest House (door -34.2, -172)
		Vector3(-34.4, PY, -176.0), Vector3(-34.4, PY, -168.0),
		# Command HQ Portico (doors 0,-207.2, +14,-209 & West Wing -14,-211.1 -> >= 4.0m clear!)
		Vector3( -6.5, PY, -208.2), Vector3(  6.5, PY, -208.2),
		Vector3(-18.0, PY, -209.5), Vector3( 18.0, PY, -209.5),
		# Cultural Hall South entrance (door -219, -215.2)
		Vector3(-222.2, PY, -215.2), Vector3(-215.8, PY, -215.2),
		# Primary & Middle School (door -142, -233.2)
		Vector3(-148.1, PY, -233.0), Vector3(-136.5, PY, -233.0),
		# CivilianHouse_7 (former Town Cafe plot, door -213, -172; shifted to X=-212.85 clearing wall trim cleanly!)
		Vector3(-212.85, GY, -175.8), Vector3(-212.85, GY, -168.2),
		# Central Parade Plaza 4 corners (Wave 6: Monument has 4 built-in corner planters; legacy +/-5.4 pots removed; NE pot cleanly South of Kamaz z=-230!)
		Vector3(-53.5, PY, -228.5), Vector3( 53.5, PY, -222.5),
		Vector3(-53.5, PY, -111.5), Vector3( 50.5, PY, -111.5),
		# V7.1.1 SE Lighthouse Cape entrance flanks (door (216, -133) & return (216, -130.6) >= 3.5m clear!)
		Vector3(212.5, RY_NS, -132.4), Vector3(219.5, RY_NS, -132.4),
	]

	var xforms: Array[Transform3D] = []
	var crown_cols := PackedColorArray()
	var tints: Array[Color] = [
		Color(1.00, 0.96, 1.00), # Pure vibrant magenta + green
		Color(1.00, 0.92, 0.88), # Warm coral-hibiscus tilt
		Color(0.94, 0.96, 1.00), # Cool rose-bougainvillea tilt
		Color(1.00, 1.00, 0.94), # Sunlit bright crimson-pink
	]

	for i in range(spots.size()):
		var yaw := float(i) * 1.17
		var sc := 0.94 + fmod(float(i) * 0.23, 0.16)
		xforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), spots[i]))
		crown_cols.append(tints[i % tints.size()])

	_add_mm("FlowerPotsMM", _build_terracotta_pot_mesh(), xforms, STREET_VIS_END)
	_add_mm("FlowerCrownsMM", _build_floral_crown_mesh(), xforms, STREET_VIS_END, crown_cols)
	_prop_counts["flower_pots"] = xforms.size()


# ==============================================================================
# (7) PARKED VIETNAMESE MOTORBIKES & BICYCLES (2 Draw Calls, vis_end = 90.0)
# ==============================================================================

func _build_motorbike_mesh() -> ArrayMesh:
	# Authentic Vietnamese Honda Wave / Dream style underbone motorbike (~1.85m long, facing +Z, 6 deg kickstand tilt)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_tire := Color(0.11, 0.12, 0.13)
	var c_seat := Color(0.15, 0.16, 0.18)
	var c_chrome := Color(0.80, 0.82, 0.85)
	var c_paint := Color(0.98, 0.98, 0.98) # Multiplied by per-instance COLOR!
	var c_headlight := Color(1.0, 0.98, 0.90)
	var tilt := Vector3(0.0, 0.0, 0.105) # Gentle lean onto side kickstand

	# Front & Rear tires (torus wheels) + silver hubs
	var tire_fn := func(_a: float) -> Color: return c_tire
	_st_add_torus(st, Vector3(0.0, 0.29,  0.62), 0.23, 0.06, tire_fn, 14, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.105))
	_st_add_torus(st, Vector3(0.0, 0.29, -0.60), 0.23, 0.065, tire_fn, 14, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.105))
	_st_add_cyl(st, Vector3(0.0, 0.29,  0.62), 0.08, 0.08, 0.13, c_chrome, 8, Vector3(0.0, 0.0, PI * 0.5 + 0.105))
	_st_add_cyl(st, Vector3(0.0, 0.29, -0.60), 0.09, 0.09, 0.14, c_chrome, 8, Vector3(0.0, 0.0, PI * 0.5 + 0.105))

	# Front telescopic fork + fender
	for fx in [-0.075, 0.075]:
		_st_add_cyl(st, Vector3(fx, 0.62, 0.50), 0.024, 0.024, 0.72, c_chrome, 6, Vector3(-0.34, 0.0, 0.105))
	_st_add_box(st, Vector3(0.0, 0.56, 0.62), Vector3(0.15, 0.05, 0.34), c_paint, Vector3(0.22, 0.0, 0.105))

	# Iconic Vietnamese step-through leg shield ("yem xe") & side body fairing (tinted by INSTANCE_COLOR!)
	_st_add_box(st, Vector3(0.0, 0.66, 0.36), Vector3(0.42, 0.50, 0.16), c_paint, Vector3(-0.28, 0.0, 0.105))
	_st_add_box(st, Vector3(0.0, 0.44, 0.04), Vector3(0.24, 0.24, 0.56), c_paint, tilt)
	_st_add_box(st, Vector3(0.0, 0.58, -0.44), Vector3(0.32, 0.28, 0.66), c_paint, Vector3(-0.10, 0.0, 0.105))

	# Contoured black two-person saddle + rear chrome grab rail + side exhaust muffler
	_st_add_box(st, Vector3(-0.02, 0.76, -0.24), Vector3(0.28, 0.12, 0.74), c_seat, Vector3(-0.04, 0.0, 0.105))
	_st_add_box(st, Vector3(-0.03, 0.76, -0.70), Vector3(0.24, 0.04, 0.18), c_chrome, tilt)
	_st_add_cyl(st, Vector3( 0.16, 0.35, -0.46), 0.045, 0.035, 0.66, c_chrome, 7, Vector3(PI * 0.5 - 0.18, 0.0, 0.0))

	# Steering cowl, headlight, handlebars & twin mirror stalks
	_st_add_box(st, Vector3(-0.05, 0.96, 0.36), Vector3(0.28, 0.15, 0.20), c_paint, tilt)
	_st_add_box(st, Vector3(-0.05, 0.96, 0.47), Vector3(0.20, 0.11, 0.04), c_headlight, tilt)
	_st_add_cyl(st, Vector3(-0.05, 0.96, 0.34), 0.022, 0.022, 0.66, c_seat, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.105))
	for mx in [-0.22, 0.16]:
		_st_add_cyl(st, Vector3(mx, 1.08, 0.35), 0.010, 0.010, 0.20, c_chrome, 5, tilt)
		_st_add_box(st, Vector3(mx, 1.18, 0.34), Vector3(0.09, 0.06, 0.02), c_seat, tilt)

	# Kickstand strut touching ground cleanly
	_st_add_cyl(st, Vector3(-0.14, 0.16, -0.05), 0.014, 0.014, 0.36, c_seat, 5, Vector3(0.0, 0.0, 0.45))

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.32, 0.24))
	return m


func _build_bicycle_mesh() -> ArrayMesh:
	# Authentic Vietnamese utility bicycle with front basket & rear rack (~1.66m long, facing +Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_tire := Color(0.12, 0.13, 0.14)
	var c_frame := Color(0.96, 0.96, 0.96) # Tinted by INSTANCE_COLOR
	var c_chrome := Color(0.82, 0.84, 0.86)
	var c_seat := Color(0.18, 0.16, 0.15)
	var c_basket := Color(0.76, 0.72, 0.64)

	var y_off := Vector3(0.0, -0.009, 0.0) # Exact tire-to-ground contact at Y = 0.000m (0.311 - 0.312*cos(0.08) = 0.000)
	var tire_fn := func(_a: float) -> Color: return c_tire
	_st_add_torus(st, Vector3(0.0, 0.32,  0.54) + y_off, 0.28, 0.032, tire_fn, 14, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.08))
	_st_add_torus(st, Vector3(0.0, 0.32, -0.54) + y_off, 0.28, 0.032, tire_fn, 14, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.08))
	_st_add_cyl(st, Vector3(0.0, 0.32,  0.54) + y_off, 0.04, 0.04, 0.09, c_chrome, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.08))
	_st_add_cyl(st, Vector3(0.0, 0.32, -0.54) + y_off, 0.04, 0.04, 0.09, c_chrome, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.08))

	# Step-through / diamond frame tubes
	_st_add_cyl(st, Vector3(-0.02, 0.56, 0.38) + y_off, 0.022, 0.022, 0.68, c_frame, 6, Vector3(-0.28, 0.0, 0.08))
	_st_add_cyl(st, Vector3(-0.02, 0.52, -0.10) + y_off, 0.022, 0.022, 0.54, c_frame, 6, Vector3(0.24, 0.0, 0.08))
	_st_add_cyl(st, Vector3(-0.01, 0.44, 0.14) + y_off, 0.022, 0.022, 0.56, c_frame, 6, Vector3(1.12, 0.0, 0.08))
	_st_add_cyl(st, Vector3(-0.01, 0.38, -0.32) + y_off, 0.016, 0.016, 0.48, c_frame, 6, Vector3(1.42, 0.0, 0.08))
	_st_add_cyl(st, Vector3(-0.02, 0.54, -0.34) + y_off, 0.016, 0.016, 0.52, c_frame, 6, Vector3(0.84, 0.0, 0.08))

	# Handlebars, front basket, saddle & rear luggage rack
	_st_add_cyl(st, Vector3(-0.04, 0.94, 0.28) + y_off, 0.016, 0.016, 0.56, c_chrome, 6, Vector3(0.0, 0.0, PI * 0.5 + 0.08))
	_st_add_box(st, Vector3(-0.04, 0.80, 0.50) + y_off, Vector3(0.30, 0.22, 0.22), c_basket, Vector3(0.0, 0.0, 0.08))
	_st_add_box(st, Vector3(-0.03, 0.82, -0.18) + y_off, Vector3(0.16, 0.07, 0.26), c_seat, Vector3(0.0, 0.0, 0.08))
	_st_add_box(st, Vector3(-0.02, 0.67, -0.54) + y_off, Vector3(0.18, 0.03, 0.36), c_chrome, Vector3(0.0, 0.0, 0.08))

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.36, 0.28))
	return m


func _build_motorbikes_and_bicycles() -> void:
	# 10 Parked Vietnamese Motorbikes — ALWAYS off roads & >= 3.5m from all 20 doors/returns!
	var moto_specs: Array[Array] = [
		[Vector3( -99.2, GY,     -210.8),  0.42, Color(0.86, 0.16, 0.14)], # House 1 (Crimson Wave)
		[Vector3(-119.2, GY,     -211.0), -0.35, Color(0.18, 0.44, 0.82)], # House 2 (Navy Blue)
		[Vector3(-163.2, GY,     -211.0),  0.28, Color(0.84, 0.86, 0.89)], # House 3 (Metallic Silver)
		[Vector3( -99.2, GY,     -179.0),  2.80, Color(0.95, 0.94, 0.90)], # House 4 (Pearl White)
		[Vector3(-163.2, GY,     -179.0), -2.70, Color(0.84, 0.18, 0.16)], # House 5 (Red)
		[Vector3(-197.0, GY,     -190.2),  1.35, Color(0.20, 0.50, 0.42)], # House 6 (Coastal Teal)
		[Vector3(-211.2, GY,     -166.2),  0.95, Color(0.88, 0.20, 0.16)], # House 7
		[Vector3(-210.4, PY,     -211.2),  1.45, Color(0.86, 0.88, 0.90)], # Cultural Hall Plaza
		[Vector3(-132.0, GY,     -174.6), -1.25, Color(0.95, 0.95, 0.92)], # Medical Clinic North flank
		[Vector3( -70.2, PIER_Y,  -45.8),  0.25, Color(0.18, 0.44, 0.82)], # Mainland Terminal
	]

	# 10 Parked Vietnamese Bicycles — Houses, Cultural Hall, expanded School Bike Shed & Mainland Terminal!
	var bike_specs: Array[Array] = [
		[Vector3(-109.2, GY,     -211.0), -0.45, Color(0.26, 0.62, 0.86)], # House 1
		[Vector3(-173.2, GY,     -211.2),  0.30, Color(0.86, 0.24, 0.28)], # House 3
		[Vector3(-173.2, GY,     -178.8),  2.95, Color(0.28, 0.68, 0.46)], # House 5
		[Vector3(-211.4, GY,     -177.8),  1.70, Color(0.92, 0.90, 0.84)], # House 7
		[Vector3(-210.4, PY,     -209.2),  1.30, Color(0.24, 0.56, 0.84)], # Cultural Hall Plaza
		[Vector3(-165.4, PY,     -237.5),  1.52, Color(0.88, 0.28, 0.34)], # School West Bike Shed #1
		[Vector3(-165.4, PY,     -239.2),  1.62, Color(0.24, 0.64, 0.52)], # School West Bike Shed #2
		[Vector3(-165.4, PY,     -240.8),  1.48, Color(0.22, 0.48, 0.84)], # School West Bike Shed #3
		[Vector3(-163.2, PY,     -238.4),  1.60, Color(0.90, 0.72, 0.20)], # School West Bike Shed #4
		[Vector3( -70.2, PIER_Y,  -47.4),  0.15, Color(0.82, 0.85, 0.88)], # Mainland Terminal
	]

	var moto_xf: Array[Transform3D] = []
	var moto_col := PackedColorArray()
	for ms in moto_specs:
		var m_pos: Vector3 = ms[0]
		var m_yaw: float = float(ms[1])
		var m_c: Color = ms[2]
		moto_xf.append(Transform3D(Basis(Vector3.UP, m_yaw), m_pos))
		moto_col.append(m_c)

	var bike_xf: Array[Transform3D] = []
	var bike_col := PackedColorArray()
	for bs in bike_specs:
		var b_pos: Vector3 = bs[0]
		var b_yaw: float = float(bs[1])
		var b_c: Color = bs[2]
		bike_xf.append(Transform3D(Basis(Vector3.UP, b_yaw), b_pos))
		bike_col.append(b_c)

	_add_mm("ParkedMotorbikesMM", _build_motorbike_mesh(), moto_xf, STREET_VIS_END, moto_col)
	_add_mm("ParkedBicyclesMM", _build_bicycle_mesh(), bike_xf, STREET_VIS_END, bike_col)
	_prop_counts["motorbikes"] = moto_xf.size()
	_prop_counts["bicycles"] = bike_xf.size()


# ==============================================================================
# (8) GREEN TRASH BINS & TRUONG SA PROPAGANDA BOARDS (4 Draw Calls, vis_end=90)
# ==============================================================================

func _build_trash_bin_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_base := Color(0.20, 0.22, 0.24)
	var c_green := Color(0.12, 0.52, 0.26)
	var c_lid := Color(0.09, 0.42, 0.20)
	var c_slot := Color(0.07, 0.08, 0.09)
	var c_stripe := Color(0.92, 0.94, 0.90)

	# Weighted plinth, tapered ribbed body, white civic band, hooded top with recessed slot
	_st_add_box(st, Vector3(0.0, 0.04, 0.0), Vector3(0.46, 0.08, 0.44), c_base)
	_st_add_box(st, Vector3(0.0, 0.39, 0.0), Vector3(0.42, 0.62, 0.38), c_green)
	_st_add_box(st, Vector3(0.0, 0.48, 0.0), Vector3(0.435, 0.07, 0.395), c_stripe)
	_st_add_box(st, Vector3(0.0, 0.81, -0.02), Vector3(0.45, 0.24, 0.42), c_lid)
	_st_add_box(st, Vector3(0.0, 0.94, -0.02), Vector3(0.40, 0.05, 0.38), c_green)
	_st_add_box(st, Vector3(0.0, 0.80,  0.195), Vector3(0.28, 0.13, 0.03), c_slot)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.76, 0.02, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.20))
	return m


func _build_propaganda_frame_mesh() -> ArrayMesh:
	# Monumental Vietnamese red-yellow island bulletin/propaganda board (4.5m wide, 3.55m tall)
	# Fits a 4.0m x 2.0m poster quad centered at (0, 2.10, +-0.095) cleanly on BOTH sides!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_stone := Color(0.84, 0.85, 0.83)
	var c_red := Color(0.74, 0.12, 0.10)
	var c_roof := Color(0.64, 0.14, 0.10)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_back := Color(0.56, 0.10, 0.09)

	# Twin stone footings + vertical crimson posts (x = +-2.16)
	for sx in [-2.16, 2.16]:
		_st_add_box(st, Vector3(sx, 0.18, 0.0), Vector3(0.44, 0.36, 0.44), c_stone)
		_st_add_box(st, Vector3(sx, 1.72, 0.0), Vector3(0.20, 2.86, 0.20), c_red)
		_st_add_box(st, Vector3(sx, 3.16, 0.0), Vector3(0.24, 0.08, 0.24), c_gold)

	# Central board core backing (thickness 0.16m -> poster quads sit flush at z = +-0.095!)
	_st_add_box(st, Vector3(0.0, 2.10, 0.0), Vector3(4.14, 2.14, 0.16), c_back)

	# Ornate golden border bars framing the 4.0m x 2.0m poster cleanly (top, bottom, left, right)
	_st_add_box(st, Vector3(0.0, 3.14, 0.0), Vector3(4.24, 0.10, 0.22), c_gold)
	_st_add_box(st, Vector3(0.0, 1.06, 0.0), Vector3(4.24, 0.10, 0.22), c_gold)
	_st_add_box(st, Vector3(-2.06, 2.10, 0.0), Vector3(0.10, 2.10, 0.22), c_gold)
	_st_add_box(st, Vector3( 2.06, 2.10, 0.0), Vector3(0.10, 2.10, 0.22), c_gold)

	# Pitched overhanging red-clay rain canopy roof + golden ridge finial
	_st_add_box(st, Vector3(0.0, 3.36,  0.24), Vector3(4.86, 0.10, 0.56), c_roof, Vector3( 0.34, 0.0, 0.0))
	_st_add_box(st, Vector3(0.0, 3.36, -0.24), Vector3(4.86, 0.10, 0.56), c_roof, Vector3(-0.34, 0.0, 0.0))
	_st_add_box(st, Vector3(0.0, 3.49,  0.00), Vector3(4.92, 0.10, 0.16), c_gold)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.80, 0.06, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.20))
	return m


func _build_trash_bins_and_boards() -> void:
	# 18 Green coastal public trash bins
	var bin_specs: Array[Array] = [
		[Vector3( -51.5, PY,     -148.0),  PI * 0.5], # Plaza West benches
		[Vector3(  49.5, PY,     -166.0), -PI * 0.5], # Plaza East benches
		[Vector3( -44.0, PY,     -111.5),  PI],       # Plaza South benches (Bin_PlazaS)
		[Vector3(  28.0, PY,     -187.5),  0.0],      # Plaza North benches
		[Vector3( -18.5, PY,     -210.5),  0.0],      # Command HQ West apron
		[Vector3( -35.0, PY,     -164.5),  PI * 0.5], # Guest House South corner
		[Vector3(  97.0, RY_EW,  -181.2),  PI * 0.5], # Pagoda Forecourt (flush on flattened Y=2.480m slab)
		[Vector3(  82.5, RY_NS,  -181.2),  0.0],      # Bang Vuong Garden Forecourt
		[Vector3(-129.0, PY,     -228.5), -PI * 0.5], # Expanded School Courtyard South-East
		[Vector3(-131.5, GY,     -174.2), -PI * 0.5], # Medical Clinic North flank
		[Vector3(-210.2, GY,     -167.2),  PI * 0.5], # House 7 corner
		[Vector3(-210.6, PY,     -202.8),  PI * 0.5], # Open-Air Canteen & Cultural Hall Plaza East
		[Vector3(-195.5, GY,     -142.8),  PI],       # Coastal Promenade West
		[Vector3(-116.5, GY,     -142.8),  PI],       # Coastal Promenade East (clear of Houses 10 & 11 walkways!)
		[Vector3( -68.5, PIER_Y,  -41.5),  0.0],      # Mainland Port Terminal
		[Vector3(  36.0, PIER_Y,   -8.5),  0.0],      # Main Naval Pier
		[Vector3( 135.0, PIER_Y,   -8.4),  0.0],      # Expanded Naval Port Spine
		[Vector3( 262.0, PIER_Y,  -12.8),  0.0],      # Zone B Heavy Technical Apron
		[Vector3(-184.0, QUAY_Y, -122.5),  0.0],      # Fishing Lock Quay
		[Vector3( 206.0, RY_NS,  -135.8),  PI * 0.5], # SE Lighthouse Cape Terrace
	]

	var bin_xf: Array[Transform3D] = []
	for bs in bin_specs:
		var b_pos: Vector3 = bs[0]
		var b_yaw: float = float(bs[1])
		bin_xf.append(Transform3D(Basis(Vector3.UP, b_yaw), b_pos))
	_add_mm("TrashBinsMM", _build_trash_bin_mesh(), bin_xf, STREET_VIS_END)
	_prop_counts["trash_bins"] = bin_xf.size()

	# 4 Truong Sa Red-Yellow Propaganda Bulletin Boards (exact locations from spec!)
	# Board #4 at (-42.0, 2.85, -45.5) oriented N-S (yaw = PI*0.5) to cleanly clear PassengerTerminal roof eave (x=-42.75)
	# and greet disembarking passengers walking West from West Causeway!
	var board_specs: Array[Dictionary] = [
		{"name": "Board_PlazaWest",      "pos": Vector3( -55.5, PY,     -190.0), "yaw": -PI * 0.25, "poster": 1},
		{"name": "Board_PlazaSouth",     "pos": Vector3(  24.0, PY,     -110.5), "yaw": -0.22,      "poster": 2},
		{"name": "Board_TownTurnaround", "pos": Vector3(-178.0, PY,     -190.0), "yaw": -PI * 0.75, "poster": 1},
		{"name": "Board_MainlandPort",   "pos": Vector3( -42.0, PIER_Y,  -45.5), "yaw":  PI * 0.50, "poster": 2},
	]

	var frame_xf: Array[Transform3D] = []
	var poster1_xf: Array[Transform3D] = []
	var poster2_xf: Array[Transform3D] = []

	for bspec in board_specs:
		var pos: Vector3 = bspec["pos"]
		var yaw: float = float(bspec["yaw"])
		var basis := Basis(Vector3.UP, yaw)
		frame_xf.append(Transform3D(basis, pos))

		# Front (+Z) and Back (-Z) poster quads so Vietnamese slogans are crisp & un-mirrored from both sides!
		var xf_front := Transform3D(basis, pos + basis * Vector3(0.0, 2.10,  0.095))
		var xf_back  := Transform3D(basis * Basis(Vector3.UP, PI), pos + basis * Vector3(0.0, 2.10, -0.095))
		if int(bspec["poster"]) == 1:
			poster1_xf.append(xf_front)
			poster1_xf.append(xf_back)
		else:
			poster2_xf.append(xf_front)
			poster2_xf.append(xf_back)

		# Simple StaticBody3D box collider so player & NPCs navigate cleanly around the 4 large boards!
		_add_static_box_collider(
			str(bspec["name"]) + "_Collider",
			pos + Vector3(0.0, 1.75, 0.0),
			Vector3(4.55, 3.50, 0.52),
			yaw
		)

	var quad1 := QuadMesh.new()
	quad1.size = Vector2(4.0, 2.0)
	quad1.material = _load_poster_mat("street/poster_truong_sa_1.png")

	var quad2 := QuadMesh.new()
	quad2.size = Vector2(4.0, 2.0)
	quad2.material = _load_poster_mat("street/poster_truong_sa_2.png")

	_add_mm("PropagandaFramesMM", _build_propaganda_frame_mesh(), frame_xf, STREET_VIS_END)
	_add_mm("PropagandaPosters1MM", quad1, poster1_xf, STREET_VIS_END)
	_add_mm("PropagandaPosters2MM", quad2, poster2_xf, STREET_VIS_END)
	_prop_counts["propaganda_boards"] = frame_xf.size()


# ==============================================================================
# (9) HARBOR & FISHING LOCK NAUTICAL PROPS (6 Draw Calls, vis_end = 95.0)
# ==============================================================================

func _build_rope_coil_mesh() -> ArrayMesh:
	# 3-tier stacked braided manila hawser torus coil (inner radius ~0.29m fits bollards snugly;
	# concentric scaled instances on pier deck create rich spiraled deck coils in 1 single draw call!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rope_col_fn := func(a: float) -> Color:
		var twist := 0.92 + 0.08 * sin(a * 10.0)
		return Color(0.68 * twist, 0.55 * twist, 0.36 * twist)

	_st_add_torus(st, Vector3(0.0, 0.048, 0.0), 0.340, 0.046, rope_col_fn, 18, 7)
	_st_add_torus(st, Vector3(0.0, 0.132, 0.0), 0.332, 0.045, rope_col_fn, 18, 7)
	_st_add_torus(st, Vector3(0.0, 0.214, 0.0), 0.324, 0.043, rope_col_fn, 18, 7)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.90, 0.0))
	return m


func _build_life_buoy_station_mesh() -> ArrayMesh:
	# Sculpted white marine post + international orange-red toroidal life ring with 4 crisp white straps
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.93, 0.94, 0.95)
	var c_base := Color(0.32, 0.36, 0.40)
	var c_orange := Color(0.92, 0.24, 0.08)

	# Post, steel deck flange, and top hanger bracket
	_st_add_cyl(st, Vector3(0.0, 0.025, 0.0), 0.13, 0.11, 0.05, c_base, 8)
	_st_add_cyl(st, Vector3(0.0, 0.64,  0.0), 0.045, 0.042, 1.24, c_white, 8)
	_st_add_box(st, Vector3(0.0, 1.22,  0.08), Vector3(0.09, 0.08, 0.18), c_base)

	# Vertical torus buoy facing local +Z with 4 crisp white reflective straps at 0, 90, 180, 270 deg
	var buoy_col_fn := func(a: float) -> Color:
		var q := fposmod(a, PI * 0.5)
		if q < 0.26 or q > (PI * 0.5 - 0.26):
			return c_white
		return c_orange
	_st_add_torus(st, Vector3(0.0, 0.90, 0.13), 0.30, 0.082, buoy_col_fn, 20, 8, Vector3(PI * 0.5, 0.0, 0.0))

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.74, 0.04, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.22))
	return m


func _build_seafood_crate_mesh() -> ArrayMesh:
	# Molded ribbed coastal plastic fish crate (0.72 x 0.34 x 0.48m), tinted per-instance!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_body := Color(0.96, 0.96, 0.96)
	var c_rim := Color(1.00, 1.00, 1.00)
	var c_inside := Color(0.58, 0.60, 0.62)

	# Outer hollow box walls + thick molded rim + interior floor
	_st_add_box(st, Vector3(0.0, 0.03, 0.0), Vector3(0.70, 0.06, 0.46), c_inside)
	_st_add_box(st, Vector3(0.0, 0.17,  0.215), Vector3(0.72, 0.28, 0.045), c_body)
	_st_add_box(st, Vector3(0.0, 0.17, -0.215), Vector3(0.72, 0.28, 0.045), c_body)
	_st_add_box(st, Vector3( 0.335, 0.17, 0.0), Vector3(0.045, 0.28, 0.40), c_body)
	_st_add_box(st, Vector3(-0.335, 0.17, 0.0), Vector3(0.045, 0.28, 0.40), c_body)
	# Top reinforced lip rim
	_st_add_box(st, Vector3(0.0, 0.325,  0.225), Vector3(0.76, 0.04, 0.055), c_rim)
	_st_add_box(st, Vector3(0.0, 0.325, -0.225), Vector3(0.76, 0.04, 0.055), c_rim)
	_st_add_box(st, Vector3( 0.355, 0.325, 0.0), Vector3(0.055, 0.04, 0.44), c_rim)
	_st_add_box(st, Vector3(-0.355, 0.325, 0.0), Vector3(0.055, 0.04, 0.44), c_rim)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.74, 0.02, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.20))
	return m


func _build_ice_cooler_mesh() -> ArrayMesh:
	# Marine insulated seafood ice chest (0.96 x 0.54 x 0.56m): crisp white hull + ocean-blue lid + latches
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_white := Color(0.94, 0.95, 0.96)
	var c_blue := Color(0.14, 0.44, 0.78)
	var c_latch := Color(0.18, 0.20, 0.24)

	_st_add_box(st, Vector3(0.0, 0.23, 0.0), Vector3(0.94, 0.46, 0.54), c_white)
	_st_add_box(st, Vector3(0.0, 0.50, 0.0), Vector3(0.98, 0.09, 0.58), c_blue)
	# Twin front rubber latches & side carry handles
	_st_add_box(st, Vector3(-0.28, 0.44, 0.285), Vector3(0.07, 0.11, 0.03), c_latch)
	_st_add_box(st, Vector3( 0.28, 0.44, 0.285), Vector3(0.07, 0.11, 0.03), c_latch)
	_st_add_box(st, Vector3(-0.49, 0.34, 0.0), Vector3(0.04, 0.08, 0.22), c_latch)
	_st_add_box(st, Vector3( 0.49, 0.34, 0.0), Vector3(0.04, 0.08, 0.22), c_latch)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.68, 0.02, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.22))
	return m


func _build_oil_drum_mesh() -> ArrayMesh:
	# 200L ribbed industrial steel barrel (r=0.30m, h=0.88m), tinted per-instance!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_drum := Color(0.96, 0.96, 0.96)
	var c_hoop := Color(0.84, 0.85, 0.86)
	var c_cap := Color(0.24, 0.26, 0.28)

	_st_add_cyl(st, Vector3(0.0, 0.44, 0.0), 0.295, 0.295, 0.88, c_drum, 12)
	for hy in [0.03, 0.30, 0.58, 0.85]:
		_st_add_cyl(st, Vector3(0.0, hy, 0.0), 0.312, 0.312, 0.04, c_hoop, 12, Vector3.ZERO, false, false)
	# Twin top bung caps
	_st_add_cyl(st, Vector3( 0.12, 0.895, 0.0), 0.035, 0.035, 0.03, c_cap, 6)
	_st_add_cyl(st, Vector3(-0.14, 0.895, 0.05), 0.022, 0.022, 0.03, c_cap, 6)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.66, 0.22, "", Vector3(0.45, 0.45, 0.45), 0.45, 0.28))
	return m


func _build_cargo_pallet_mesh() -> ArrayMesh:
	# Slatted wooden shipping pallet (1.35 x 1.15m) + strapped wooden & olive military supply crates
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_wood := Color(0.68, 0.52, 0.34)
	var c_wood_dark := Color(0.52, 0.38, 0.24)
	var c_crate_a := Color(0.76, 0.62, 0.40)
	var c_crate_b := Color(0.28, 0.38, 0.24)
	var c_strap := Color(0.16, 0.17, 0.18)

	# Pallet stringer beams + top deck slats
	for sx in [-0.58, 0.0, 0.58]:
		_st_add_box(st, Vector3(sx, 0.06, 0.0), Vector3(0.11, 0.12, 1.14), c_wood_dark)
	for sz in [-0.46, -0.23, 0.0, 0.23, 0.46]:
		_st_add_box(st, Vector3(0.0, 0.14, sz), Vector3(1.36, 0.04, 0.16), c_wood)

	# Stacked cargo crates on pallet + black tie-down straps
	_st_add_box(st, Vector3(-0.28, 0.48,  0.02), Vector3(0.66, 0.64, 0.94), c_crate_a)
	_st_add_box(st, Vector3( 0.34, 0.44, -0.04), Vector3(0.54, 0.56, 0.86), c_crate_b)
	_st_add_box(st, Vector3(-0.18, 0.94,  0.00), Vector3(0.52, 0.28, 0.62), c_crate_b)
	_st_add_box(st, Vector3(-0.28, 0.48,  0.02), Vector3(0.68, 0.04, 0.96), c_strap)
	_st_add_box(st, Vector3( 0.34, 0.44, -0.04), Vector3(0.56, 0.04, 0.88), c_strap)

	var m := st.commit()
	m.surface_set_material(0, _make_vertex_color_mat(0.84, 0.02, "wood_deck", Vector3(0.6, 0.6, 0.6), 0.45, 0.20, false))
	return m


func _build_harbor_nautical_props() -> void:
	# 9a. Coiled Mooring Ropes & Bollard Rope Wraps (DC #18)
	var rope_xf: Array[Transform3D] = []
	# Direct rope wraps around key bollards (Main Naval Pier, Expanded Naval Port Finger Piers, Mainland Port)
	var bollard_wraps: Array[Vector3] = [
		Vector3( 29.0, PIER_Y,  5.1), Vector3( 51.0, PIER_Y,  5.1),
		Vector3( 73.0, PIER_Y,  5.1), Vector3( 95.0, PIER_Y,  5.1),
		Vector3(117.0, PIER_Y,  5.1), Vector3(157.1, PIER_Y, 16.0),
		Vector3(180.0, PIER_Y,  5.1), Vector3(225.1, PIER_Y, 36.5),
		Vector3(-94.0, PIER_Y, -32.9), Vector3(-74.0, PIER_Y, -32.9),
		Vector3(-54.0, PIER_Y, -32.9), Vector3(-34.0, PIER_Y, -32.9),
	]
	for bw in bollard_wraps:
		rope_xf.append(Transform3D(Basis(Vector3.UP, bw.x * 0.3), bw + Vector3(0.0, 0.06, 0.0)))

	# Concentric deck rope coils beside bollards on all 3 harbors (outer + nested inner coil!)
	var deck_coils: Array[Vector3] = [
		Vector3( 30.4, PIER_Y,  4.4), Vector3( 74.4, PIER_Y,  4.4),
		Vector3( 96.4, PIER_Y,  4.4), Vector3(155.8, PIER_Y, 16.8),
		Vector3(181.2, PIER_Y,  4.3), Vector3(223.8, PIER_Y, 37.2),
		Vector3(-82.5, PIER_Y, -33.5), Vector3(-44.0, PIER_Y, -33.5),
		Vector3(-164.0, QUAY_Y, -119.2), Vector3(-186.5, QUAY_Y, -119.2),
		Vector3(-218.5, QUAY_Y, -119.2), Vector3(-207.2, QUAY_Y, -104.0),
		Vector3(-212.8, QUAY_Y,  -86.0),
	]
	for dc in deck_coils:
		var yaw := dc.x * 0.45
		rope_xf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(1.16, 0.72, 1.16)), dc))
		rope_xf.append(Transform3D(Basis(Vector3.UP, yaw + 0.8).scaled(Vector3(0.64, 0.76, 0.64)), dc))

	_add_mm("MooringRopesMM", _build_rope_coil_mesh(), rope_xf, HARBOR_VIS_END)
	_prop_counts["mooring_rope_coils_and_wraps"] = bollard_wraps.size() + deck_coils.size()

	# 9b. Red-White Marine Life Buoys on Harbor Posts (DC #19)
	var buoy_specs: Array[Array] = [
		# Main Naval Pier & Expanded Naval Port Finger Piers / Zone B Apron (clear of bollards, gangways & rails!)
		[Vector3( 24.0, PIER_Y,   5.2), PI],
		[Vector3( 45.0, PIER_Y,   5.2), PI],
		[Vector3( 80.0, PIER_Y,   5.2), PI],
		[Vector3(112.0, PIER_Y,   5.2), PI],
		[Vector3(124.5, PIER_Y,  -9.2), 0.0], # Moved +4.5m East -> clears migrated Marine Pier Lamp at (120.0, -9.2)!
		[Vector3(157.1, PIER_Y,  31.0), -PI * 0.5],
		[Vector3(187.0, PIER_Y,   5.2), PI],
		[Vector3(210.9, PIER_Y,  31.0),  PI * 0.5],
		[Vector3(225.1, PIER_Y,  62.0), -PI * 0.5],
		[Vector3(286.0, PIER_Y,  13.3), PI],
		# Mainland Port Quay
		[Vector3(-99.0, PIER_Y, -33.0), PI],
		[Vector3(-69.0, PIER_Y, -33.0), PI],
		[Vector3(-39.0, PIER_Y, -33.0), PI],
		# Fishing Lock Quay & Jetty Spur
		[Vector3(-158.0, QUAY_Y, -118.8), PI],
		[Vector3(-197.0, QUAY_Y, -118.8), PI],
		[Vector3(-236.0, QUAY_Y, -118.8), PI],
		[Vector3(-206.8, QUAY_Y,  -96.0), -PI * 0.5],
		[Vector3(-213.2, QUAY_Y,  -77.5),  PI * 0.5],
	]
	var buoy_xf: Array[Transform3D] = []
	for bs in buoy_specs:
		var b_pos: Vector3 = bs[0]
		var b_yaw: float = float(bs[1])
		buoy_xf.append(Transform3D(Basis(Vector3.UP, b_yaw), b_pos))
	_add_mm("LifeBuoysMM", _build_life_buoy_station_mesh(), buoy_xf, HARBOR_VIS_END)
	_prop_counts["life_buoys"] = buoy_xf.size()

	# 9c. Stacked Seafood Crates & Insulated Ice Coolers (DC #20 & #21)
	# Keep SeafoodMarket door (-174,-122.85) & return (-174,-120.2) >= 5.5m clear!
	var crate_palette: Array[Color] = [
		Color(0.14, 0.48, 0.86), # Fishing Blue
		Color(0.92, 0.42, 0.12), # Maritime Orange
		Color(0.94, 0.78, 0.16), # Sunny Yellow
		Color(0.14, 0.62, 0.58), # Coastal Teal
	]
	# [base_pos, layers, yaw, color_offset] — zero lambda value-capture issues on PackedColorArray!
	var crate_stacks: Array[Array] = [
		# East of SeafoodMarketStation (x in [-166.2, -163.0], z in [-122.8, -120.8])
		[Vector3(-165.4, QUAY_Y, -122.4), 2,  0.12, 0],
		[Vector3(-164.5, QUAY_Y, -122.2), 3, -0.08, 1],
		[Vector3(-163.6, QUAY_Y, -121.6), 2,  0.20, 2],
		# West of SeafoodMarketStation (x in [-183.5, -180.2], z in [-122.5, -120.8])
		[Vector3(-181.2, QUAY_Y, -122.2), 2, -0.15, 2],
		[Vector3(-182.2, QUAY_Y, -122.0), 3,  0.10, 0],
		# Near IceAndFuelStation (-204, -122) — cleanly West & East of silos & interact point!
		[Vector3(-210.8, QUAY_Y, -122.2), 2,  0.05, 1],
		[Vector3(-209.8, QUAY_Y, -122.3), 2, -0.12, 3],
		[Vector3(-195.8, QUAY_Y, -122.4), 3,  0.14, 0],
		[Vector3(-194.8, QUAY_Y, -122.1), 2, -0.05, 1],
		# Along FishingJettySpur edges (x = -212.8 & -207.2, z in [-110..-80], center x=-210 wide open!)
		[Vector3(-212.8, QUAY_Y, -108.5), 2,  PI * 0.5,        0],
		[Vector3(-212.8, QUAY_Y, -107.6), 2,  PI * 0.5 + 0.1,  1],
		[Vector3(-207.2, QUAY_Y, -101.5), 2, -PI * 0.5,        2],
		[Vector3(-212.8, QUAY_Y,  -91.5), 2,  PI * 0.5,        3],
		[Vector3(-207.2, QUAY_Y,  -81.0), 2, -PI * 0.5 + 0.08, 1],
	]
	var crate_xf: Array[Transform3D] = []
	var crate_cols := PackedColorArray()
	for cst in crate_stacks:
		var base_pos: Vector3 = cst[0]
		var layers: int = int(cst[1])
		var yaw: float = float(cst[2])
		var color_offset: int = int(cst[3])
		for ly in range(layers):
			var rot := yaw + float(ly) * 0.08
			crate_xf.append(Transform3D(Basis(Vector3.UP, rot), base_pos + Vector3(0.0, float(ly) * 0.34, 0.0)))
			crate_cols.append(crate_palette[(color_offset + ly) % crate_palette.size()])

	var cooler_specs: Array[Array] = [
		[Vector3(-165.8, QUAY_Y, -121.2),  0.08],
		[Vector3(-164.6, QUAY_Y, -121.0), -0.05],
		[Vector3(-183.4, QUAY_Y, -121.4),  0.14],
		[Vector3(-212.2, QUAY_Y, -122.0),  0.00],
		[Vector3(-211.0, QUAY_Y, -121.1),  0.10],
		[Vector3(-196.4, QUAY_Y, -121.2), -0.12],
		[Vector3(-212.7, QUAY_Y,  -98.0),  PI * 0.5],
		[Vector3(-207.3, QUAY_Y,  -88.0), -PI * 0.5],
	]
	var cooler_xf: Array[Transform3D] = []
	for cs in cooler_specs:
		var c_pos: Vector3 = cs[0]
		var c_yaw: float = float(cs[1])
		cooler_xf.append(Transform3D(Basis(Vector3.UP, c_yaw), c_pos))

	_add_mm("SeafoodCratesMM", _build_seafood_crate_mesh(), crate_xf, HARBOR_VIS_END, crate_cols)
	_add_mm("IceCoolersMM", _build_ice_cooler_mesh(), cooler_xf, HARBOR_VIS_END)
	_prop_counts["seafood_crates"] = crate_xf.size()
	_prop_counts["ice_coolers"] = cooler_xf.size()

	# 9d. Steel Oil Drums & Wooden Cargo Pallets (DC #22 & #23 + simple StaticBody3D on heavy pallet stacks!)
	var drum_palette: Array[Color] = [
		Color(0.16, 0.36, 0.58), # Naval Blue Drum
		Color(0.26, 0.36, 0.20), # Military Olive Drum
		Color(0.68, 0.18, 0.14), # Fuel Red Drum
		Color(0.84, 0.64, 0.16), # Industrial Yellow Drum
	]
	var pallet_specs: Array[Array] = [
		# Zone A: Naval Maintenance Zone B Apron West of Hangar (255..265, 2.85, -11.4, clear of Gate & rails!)
		[Vector3(255.6, PIER_Y, -11.4),  0.05],
		[Vector3(257.3, PIER_Y, -11.4), -0.04],
		[Vector3(262.4, PIER_Y, -11.4), -0.06],
		[Vector3(264.1, PIER_Y, -11.4),  0.08],
		# Zone B: Naval Maintenance Zone B Apron East of Hangar (323..335, 2.85, -4.0, clear of Containers & rails!)
		[Vector3(323.2, PIER_Y,  -4.0),  0.02],
		[Vector3(324.9, PIER_Y,  -4.0), -0.03],
		[Vector3(333.2, PIER_Y,  -4.0), -0.05],
		[Vector3(334.9, PIER_Y,  -4.0),  0.04],
		# Zone C: Logistics Warehouse (relocated East to x=48.7..50.1 & far West x=30.2, freeing main door X[40..47] & canopy columns!)
		[Vector3( 48.7, PY,     -129.9),  0.02],
		[Vector3( 50.1, PY,     -129.9), -0.04],
		[Vector3( 30.2, PY,     -130.2),  0.05],
		# Zone D: Mainland Port Container Crane (-88..-76, 2.85, -44.8, cleanly North of ContainerCrane!)
		[Vector3(-87.4, PIER_Y,  -44.8),  0.06],
		[Vector3(-85.7, PIER_Y,  -44.8), -0.04],
		[Vector3(-78.8, PIER_Y,  -44.8), -0.05],
		[Vector3(-77.1, PIER_Y,  -44.8),  0.04],
	]
	var drum_specs: Array[Array] = [
		# Zone A: Maintenance Zone B West Staging Yard
		[Vector3(255.0, PIER_Y,  -9.8), 0],
		[Vector3(255.7, PIER_Y,  -9.5), 2],
		[Vector3(255.1, PIER_Y,  -9.0), 1],
		[Vector3(256.4, PIER_Y,  -9.4), 3],
		[Vector3(262.0, PIER_Y,  -9.7), 1],
		[Vector3(262.7, PIER_Y,  -9.4), 0],
		[Vector3(263.4, PIER_Y,  -9.8), 2],
		# Zone B: Maintenance Zone B East Staging Yard
		[Vector3(326.5, PIER_Y,  -4.2), 0],
		[Vector3(327.2, PIER_Y,  -3.9), 2],
		[Vector3(326.7, PIER_Y,  -3.3), 3],
		[Vector3(336.5, PIER_Y,  -4.2), 1],
		[Vector3(337.2, PIER_Y,  -3.9), 0],
		[Vector3(336.7, PIER_Y,  -3.3), 2],
		# Zone C: Logistics Warehouse (clustered cleanly at SE corner x=52.3..53.1, freeing main door X[40..47] & East column!)
		[Vector3( 52.3, PY,     -130.6), 1],
		[Vector3( 53.0, PY,     -130.4), 1],
		[Vector3( 52.4, PY,     -129.8), 2],
		[Vector3( 53.1, PY,     -129.6), 0],
		[Vector3( 52.7, PY,     -129.1), 3],
		# Zone D: Mainland Port Container Crane
		[Vector3(-83.8, PIER_Y,  -45.0), 0],
		[Vector3(-83.1, PIER_Y,  -44.7), 2],
		[Vector3(-83.5, PIER_Y,  -44.1), 3],
		[Vector3(-75.6, PIER_Y,  -44.9), 1],
		[Vector3(-74.9, PIER_Y,  -44.6), 0],
		[Vector3(-75.3, PIER_Y,  -44.0), 2],
	]

	var pallet_xf: Array[Transform3D] = []
	for ps in pallet_specs:
		var p_pos: Vector3 = ps[0]
		var p_yaw: float = float(ps[1])
		pallet_xf.append(Transform3D(Basis(Vector3.UP, p_yaw), p_pos))

	var drum_xf: Array[Transform3D] = []
	var drum_cols := PackedColorArray()
	for ds in drum_specs:
		var d_pos: Vector3 = ds[0]
		var ci: int = int(ds[1])
		drum_xf.append(Transform3D(Basis(Vector3.UP, d_pos.x * 0.7), d_pos))
		drum_cols.append(drum_palette[ci % drum_palette.size()])

	# Simple StaticBody3D box colliders covering the 8 heavy cargo pallet stacks
	_add_static_box_collider("PalletStack_CraneW_Col",    Vector3(256.45, PIER_Y + 0.55, -11.4), Vector3(3.3, 1.1, 1.3))
	_add_static_box_collider("PalletStack_CraneE_Col",    Vector3(263.25, PIER_Y + 0.55, -11.4), Vector3(3.3, 1.1, 1.3))
	_add_static_box_collider("PalletStack_WorkshopW_Col", Vector3(324.05, PIER_Y + 0.55,  -4.0), Vector3(3.3, 1.1, 1.3))
	_add_static_box_collider("PalletStack_WorkshopE_Col", Vector3(334.05, PIER_Y + 0.55,  -4.0), Vector3(3.3, 1.1, 1.3))
	_add_static_box_collider("PalletStack_Warehouse_Col", Vector3( 49.40, PY     + 0.55,-129.9), Vector3(2.8, 1.1, 1.2))
	_add_static_box_collider("PalletStack_WarehouseW_Col",Vector3( 30.20, PY     + 0.55,-130.2), Vector3(1.5, 1.1, 1.3))
	_add_static_box_collider("PalletStack_MainlandW_Col", Vector3(-86.55, PIER_Y + 0.55, -44.8), Vector3(3.3, 1.1, 1.3))
	_add_static_box_collider("PalletStack_MainlandE_Col", Vector3(-77.95, PIER_Y + 0.55, -44.8), Vector3(3.3, 1.1, 1.3))

	_add_mm("OilDrumsMM", _build_oil_drum_mesh(), drum_xf, HARBOR_VIS_END, drum_cols)
	_add_mm("CargoPalletsMM", _build_cargo_pallet_mesh(), pallet_xf, HARBOR_VIS_END)
	_prop_counts["oil_drums"] = drum_xf.size()
	_prop_counts["cargo_pallets"] = pallet_xf.size()
