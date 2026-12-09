extends Node3D
class_name VegetableGardenBuilder

## Wave 2 Stream W2-A: Walkable "Khu Vuon Tang Gia San Xuat Truong Sa" at Plot P-B
## World footprint: X[-202.0..-172.0], Z[-244.0..-224.0], center (-187.0, 2.40, -234.0) (30 x 20 m).
## Core fenced garden: local x[-14.0..+14.0], z[-9.0..+9.0] (28 x 18 m), South Main Gate (0, 0, +9.0),
## West Side Gate (-14.0, 0, 0.0) bridged flush at x[-16.0..-14.0] to West Town Road X[-209..-203].
##
## Apple Metal iOS 30/60 FPS Guardrails:
## - Strictly <= 14 Draw Calls standalone (13 DC standalone, 12 net DC after IslandMergedMajorBatches)
## - ZERO dynamic outdoor lights, ZERO alpha-blending (ALPHA_SCISSOR only), VISIBILITY_RANGE_FADE_DISABLED
## - ALL crop foliage, vines, hanging gourds, tomato/chili clusters, bamboo stakes & banana fronds
##   use MultiMeshInstance3D with cast_shadow = SHADOW_CASTING_SETTING_OFF and foliage_wind.gdshader
## - Clean Layer-1 StaticBody3D colliders for walkways, perimeter fence (wide open gates) & beds
## - Verified >= 0.70 m clearance around all 8 LivingIslandAI water_garden walkway spots

const GARDEN_CENTER := Vector3(-187.0, 2.40, -234.0)
const WALKWAY_Y: float = 0.06 # World Y = 2.46 m

const NPC_WATER_SPOTS_LOCAL: Array[Vector3] = [
	Vector3( 0.0, WALKWAY_Y,  4.0), # 1. (-187.0, 2.46, -230.0)
	Vector3( 0.0, WALKWAY_Y, -3.5), # 2. (-187.0, 2.46, -237.5)
	Vector3( 5.0, WALKWAY_Y,  0.0), # 3. (-182.0, 2.46, -234.0)
	Vector3(-5.0, WALKWAY_Y,  0.0), # 4. (-192.0, 2.46, -234.0)
	Vector3(-9.5, WALKWAY_Y,  0.0), # 5. (-196.5, 2.46, -234.0)
	Vector3( 8.5, WALKWAY_Y,  0.0), # 6. (-178.5, 2.46, -234.0)
	Vector3( 0.0, WALKWAY_Y,  7.2), # 7. (-187.0, 2.46, -226.8)
	Vector3( 0.0, WALKWAY_Y, -6.5), # 8. (-187.0, 2.46, -240.5)
]

var _rng := RandomNumberGenerator.new()
var _wind_materials: Array[ShaderMaterial] = []
var _last_wind_val: float = -1.0
var _last_wind_dir: Vector2 = Vector2.ZERO

var _shade_mesh_tex: ImageTexture = null
var _b40_wire_tex: ImageTexture = null
var _sign_atlas_tex: ImageTexture = null

var _collider_aabbs_2d: Array[Rect2] = []
var _crop_counts: Dictionary = {}

# Shared MultiMesh instance accumulators built across all 4 zones
var _leafy_xf: Array[Transform3D] = []
var _leafy_col := PackedColorArray()
var _vine_xf: Array[Transform3D] = []
var _vine_col := PackedColorArray()
var _herb_xf: Array[Transform3D] = []
var _herb_col := PackedColorArray()
var _gourd_xf: Array[Transform3D] = []
var _gourd_col := PackedColorArray()
var _fruit_xf: Array[Transform3D] = []
var _fruit_col := PackedColorArray()
var _stake_xf: Array[Transform3D] = []
var _stake_col := PackedColorArray()
var _banana_frond_xf: Array[Transform3D] = []
var _banana_frond_col := PackedColorArray()


func _ready() -> void:
	_rng.seed = 20260519
	if position == Vector3.ZERO:
		position = Vector3(GARDEN_CENTER.x, OceanPhysics.ISLAND_GROUND_Y, GARDEN_CENTER.z)

	# 1. Paved Walkways & Stepping-Stone/Gravel Aisles (batchable wet_pavement -> 1 DC -> +0 net DC after merge!)
	_build_walkways_and_aisles()

	# 2. Consolidated Static Geometry SurfaceTools (1 matte architecture DC + 1 satin metal DC + 2 ALPHA_SCISSOR mesh DCs)
	var st_arch := SurfaceTool.new()
	st_arch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_metal := SurfaceTool.new()
	st_metal.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_shade := SurfaceTool.new()
	st_shade.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_wire := SurfaceTool.new()
	st_wire.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_sign := SurfaceTool.new()
	st_sign.begin(Mesh.PRIMITIVE_TRIANGLES)

	_build_aisle_stepping_details(st_arch)
	_build_perimeter_fence_and_gates(st_arch, st_metal, st_wire, st_sign)
	_build_zone1_shadehouse(st_arch, st_metal, st_shade)
	_build_zone2_gourd_trellis(st_arch)
	_build_zone3_outdoor_beds_and_fruit_trees(st_arch)
	_build_zone4_irrigation_and_tool_shed(st_arch, st_metal, st_sign)

	_commit_static_garden_meshes(st_arch, st_metal, st_shade, st_wire, st_sign)
	_finalize_botanical_multimeshes()

	# Batch ALL walkway slabs into a single major batch (detail_vis_end = 0.0 prevents small hub/aisle slabs
	# from splitting into 95m detail batches -> 13 DC standalone, folds to 12 net DC via IslandMergedMajorBatches!)
	WorldBuilderUtils.batch_static_meshes(self, 0.0, true)
	_sync_wind_uniforms(true)


func _exit_tree() -> void:
	_wind_materials.clear()
	_shade_mesh_tex = null
	_b40_wire_tex = null
	_sign_atlas_tex = null
	_collider_aabbs_2d.clear()
	_crop_counts.clear()
	_leafy_xf.clear()
	_leafy_col.clear()
	_vine_xf.clear()
	_vine_col.clear()
	_herb_xf.clear()
	_herb_col.clear()
	_gourd_xf.clear()
	_gourd_col.clear()
	_fruit_xf.clear()
	_fruit_col.clear()
	_stake_xf.clear()
	_stake_col.clear()
	_banana_frond_xf.clear()
	_banana_frond_col.clear()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var dx := cam.global_position.x - global_position.x
		var dz := cam.global_position.z - global_position.z
		if dx * dx + dz * dz > 1800.0 * 1800.0:
			return
	_sync_wind_uniforms(false)


func _sync_wind_uniforms(force: bool = false) -> void:
	var wind := GameState.wind_strength if GameState != null else 0.45
	var wd := GameState.wind_dir_xz if GameState != null else Vector2(-0.70710678, 0.70710678)
	if not wd.is_finite() or wd.length_squared() < 1e-6:
		wd = Vector2(-0.70710678, 0.70710678)
	var wind_dirty := force or absf(wind - _last_wind_val) > 0.002 or wd.distance_squared_to(_last_wind_dir) > 0.0001
	if wind_dirty:
		_last_wind_val = wind
		_last_wind_dir = wd
	var fol_phase := OceanPhysics.foliage_phase if OceanPhysics != null else 0.0
	var flt_phase := OceanPhysics.foliage_flutter_phase if OceanPhysics != null else 0.0
	for mat in _wind_materials:
		if mat != null:
			if wind_dirty:
				mat.set_shader_parameter("u_wind_strength", wind)
				mat.set_shader_parameter("u_wind_dir", wd)
			mat.set_shader_parameter("u_foliage_phase", fol_phase)
			mat.set_shader_parameter("u_foliage_flutter_phase", flt_phase)


func get_draw_call_count() -> int:
	var dc := 0
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.visible and mi.mesh != null:
				dc += maxi(1, mi.mesh.get_surface_count())
		elif cur is MultiMeshInstance3D:
			var mmi := cur as MultiMeshInstance3D
			if mmi.visible and mmi.multimesh != null and mmi.multimesh.mesh != null:
				dc += maxi(1, mmi.multimesh.mesh.get_surface_count())
		for ch in cur.get_children():
			stack.push_back(ch)
	return dc


func get_garden_stats() -> Dictionary:
	var node_count := 0
	var light_count := 0
	var stack: Array[Node] = [self]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		node_count += 1
		if cur is Light3D:
			light_count += 1
		for ch in cur.get_children():
			stack.push_back(ch)

	var min_clearances: Array[float] = []
	var overall_min := INF
	for sp in NPC_WATER_SPOTS_LOCAL:
		var p2 := Vector2(sp.x, sp.z)
		var best := INF
		for rect in _collider_aabbs_2d:
			var cx := clampf(p2.x, rect.position.x, rect.end.x)
			var cz := clampf(p2.y, rect.position.y, rect.end.y)
			var d := p2.distance_to(Vector2(cx, cz))
			best = minf(best, d)
		min_clearances.append(best)
		overall_min = minf(overall_min, best)

	return {
		"draw_calls": get_draw_call_count(),
		"node_count": node_count,
		"light_count": light_count,
		"crop_counts": _crop_counts.duplicate(),
		"npc_spot_min_clearances": min_clearances,
		"overall_min_npc_clearance": overall_min,
	}


# ==============================================================================
# COLLIDER & LOW-LEVEL SURFACE GEOMETRY HELPERS (OUTWARD CW WINDING)
# ==============================================================================

func _add_obstacle_collider(col_name: String, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = col_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	col.shape = sh
	body.add_child(col)
	add_child(body)
	_collider_aabbs_2d.append(Rect2(
		center.x - size.x * 0.5,
		center.z - size.z * 0.5,
		size.x,
		size.z
	))


static func _st_quad_cw(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = Vector3.UP
	else:
		n = n.normalized()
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
	_st_quad_cw(st, v[0], v[1], v[2], v[3], col)
	_st_quad_cw(st, v[7], v[6], v[5], v[4], col)
	_st_quad_cw(st, v[3], v[2], v[6], v[7], col)
	_st_quad_cw(st, v[4], v[5], v[1], v[0], col)
	_st_quad_cw(st, v[1], v[5], v[6], v[2], col)
	_st_quad_cw(st, v[4], v[0], v[3], v[7], col)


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
		_st_quad_cw(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.0005:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.0005:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


static func _st_pipe_segment(st: SurfaceTool, a: Vector3, b_pt: Vector3, radius: float, col: Color, segs: int = 6) -> void:
	var diff := b_pt - a
	var seg_len := diff.length()
	if seg_len < 0.005:
		return
	var up_ax := diff / seg_len
	var ref := Vector3.RIGHT if absf(up_ax.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var x_ax := up_ax.cross(ref).normalized()
	var z_ax := x_ax.cross(up_ax).normalized()
	for s in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var d0 := x_ax * cos(a0) + z_ax * sin(a0)
		var d1 := x_ax * cos(a1) + z_ax * sin(a1)
		_st_quad_cw(st, a + d1 * radius, b_pt + d1 * radius, b_pt + d0 * radius, a + d0 * radius, col)


static func _st_uv_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	uv3: Vector2
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = Vector3.UP
	else:
		n = n.normalized()
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_sign_panel(st: SurfaceTool, center: Vector3, yaw: float, size: Vector2, uv_rect: Rect2) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), center)
	var hw := size.x * 0.5
	var hh := size.y * 0.5
	var p0 := xf * Vector3(-hw, -hh, 0.0)
	var p1 := xf * Vector3(-hw,  hh, 0.0)
	var p2 := xf * Vector3( hw,  hh, 0.0)
	var p3 := xf * Vector3( hw, -hh, 0.0)
	_st_uv_quad(
		st, p0, p1, p2, p3,
		Vector2(uv_rect.position.x, uv_rect.end.y),
		Vector2(uv_rect.position.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.end.y)
	)


static func _st_ellipsoid_vc(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, segs: int = 7, rings: int = 4) -> void:
	for ri in range(rings):
		var p0 := -PI * 0.5 + (float(ri) / float(rings)) * PI
		var p1 := -PI * 0.5 + (float(ri + 1) / float(rings)) * PI
		var y0 := sin(p0) * radii.y
		var r0 := cos(p0)
		var y1 := sin(p1) * radii.y
		var r1 := cos(p1)
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var v00 := center + Vector3(cos(a0) * r0 * radii.x, y0, sin(a0) * r0 * radii.z)
			var v10 := center + Vector3(cos(a1) * r0 * radii.x, y0, sin(a1) * r0 * radii.z)
			var v11 := center + Vector3(cos(a1) * r1 * radii.x, y1, sin(a1) * r1 * radii.z)
			var v01 := center + Vector3(cos(a0) * r1 * radii.x, y1, sin(a0) * r1 * radii.z)
			_st_quad_cw(st, v10, v11, v01, v00, col)


# ==============================================================================
# 1. WALKABLE PAVED AXES, WEST GATE APRON & INTER-BED GRAVEL AISLES (Y_local=0.06)
# ==============================================================================

func _build_walkways_and_aisles() -> void:
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var ty := WALKWAY_Y
	var th := 0.10

	# Non-overlapping flush cross-axis walkway slabs (ZERO Z-fighting, Layer-1 colliders, smooth beveled curbs!)
	# - Center hub: x[-1.0..+1.0], z[-0.9..+0.9]
	WorldBuilderUtils.add_slab(self, -1.0, 1.0, -0.9, 0.9, ty, th, m_plaza, true)
	# - Main N-S axis North arm: x[-1.0..+1.0], z[-8.6..-0.9] (beveled W/E/N)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -1.0, 1.0, -8.6, -0.9, ty, th, m_plaza, 0.0, 0.30, 7)
	# - Main N-S axis South arm: x[-1.0..+1.0], z[+0.9..+9.4] (through South Main Gate to world Z=-224.6, beveled W/E/S)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -1.0, 1.0, 0.9, 9.4, ty, th, m_plaza, 0.0, 0.30, 11)
	# - Cross E-W axis West arm + 2m exterior apron bridging flush to West Town Road X=-203.0 (x[-16.0..-1.0], z[-0.9..+0.9])
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -16.0, -1.0, -0.9, 0.9, ty, th, m_plaza, 0.0, 0.30, 13)
	# - Cross E-W axis East arm: x[+1.0..+13.4], z[-0.9..+0.9] (beveled E/N/S)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 1.0, 13.4, -0.9, 0.9, ty, th, m_plaza, 0.0, 0.30, 14)

	# Zone 2 Walk-Under Shaded Courtyard Pad (connecting N-S & E-W seamlessly beneath gourd trellis!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 1.0, 11.8, 2.55, 8.05, ty, th, m_plaza, 0.0, 0.28, 14)
	# North-West entry throat into Zone 2 courtyard (x[+1.0..+5.75], z[+0.9..+2.55])
	WorldBuilderUtils.add_slab(self, 1.0, 5.75, 0.9, 2.55, ty, th, m_plaza, true)

	# Zone 4 Tool Shed & Irrigation Service Apron (x[-10.1..-1.0], z[-4.4..-0.9], wide open walkable utility court)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -10.1, -1.0, -4.4, -0.9, ty, th, m_plaza, 0.0, 0.28, 5)
	# Tool Shed interior concrete floor pad (shifted -0.35m West to x[-7.55..-3.55] -> >= 0.30m clear of Emulation Board!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -7.55, -3.55, -7.3, -4.4, ty + 0.02, 0.12, m_plaza, 0.0, 0.24, 7)

	# Zone 1 & Zone 3 walkable inter-bed concrete/gravel aisle slabs (1.2-1.4 m clear paths, solid Layer-1 colliders!)
	# - Zone 1 center E-W aisle between Bed Row A & Row B: x[+1.0..+12.9], z[-4.88..-3.67] (1.21 m slab)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 1.0, 12.9, -4.88, -3.67, ty, th, m_plaza, 0.0, 0.22, 14)
	# - Zone 1 center N-S cross aisle (North & South of center E-W aisle, trimmed cleanly at z=-6.12 -> 0 coplanar overlap!): x[+6.75..+7.95]
	WorldBuilderUtils.add_slab(self, 6.75, 7.95, -6.12, -4.88, ty, th, m_plaza, true)
	WorldBuilderUtils.add_slab(self, 6.75, 7.95, -3.67, -0.90, ty, th, m_plaza, true)
	# - Zone 1 North aisle in front of seedling nursery bench: x[+1.0..+12.8], z[-7.25..-6.12]
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 1.0, 12.8, -7.25, -6.12, ty, th, m_plaza, 0.0, 0.22, 14)

	# - Zone 3 center N-S aisle between West & East bed columns: x[-7.65..-6.35], z[+0.90..+8.45] (1.30 m wide!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -7.65, -6.35, 0.90, 8.45, ty, th, m_plaza, 0.0, 0.22, 11)
	# - Zone 3 inter-row aisles connecting Main N-S walkway (x=-1.0) across both columns to banana edge (x=-11.6)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -6.35, -1.0, 2.88, 4.12, ty, th, m_plaza, 0.0, 0.20, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -11.55, -7.65, 2.88, 4.12, ty, th, m_plaza, 0.0, 0.20, 13)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -6.35, -1.0, 5.38, 6.62, ty, th, m_plaza, 0.0, 0.20, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -11.55, -7.65, 5.38, 6.62, ty, th, m_plaza, 0.0, 0.20, 13)


func _build_aisle_stepping_details(st_arch: SurfaceTool) -> void:
	# Crisp coral-white gravel edging strips & stepping-stone accents (+0 DC, flush at y = WALKWAY_Y + 0.006!)
	var c_stone := Color(0.87, 0.86, 0.82)
	var c_curb := Color(0.76, 0.78, 0.77)
	# Subtle light-coral stepping stones down the main N-S & E-W centerlines for visual warmth
	for iz in range(-7, 9):
		var z := float(iz) * 1.05
		if absf(z) < 0.7:
			continue
		_st_box(st_arch, Vector3(0.0, WALKWAY_Y + 0.004, z), Vector3(0.86, 0.008, 0.54), c_stone)
	for ix in range(-13, 13):
		var x := float(ix) * 1.05
		if absf(x) < 1.1:
			continue
		_st_box(st_arch, Vector3(x, WALKWAY_Y + 0.004, 0.0), Vector3(0.54, 0.008, 0.78), c_stone)
	# Neat recessed concrete border strips along main N-S entrance walk (recessed flush at WALKWAY_Y+0.004 so zero lip across side aisles!)
	for sx: float in [-1.04, 1.04]:
		_st_box(st_arch, Vector3(sx, WALKWAY_Y - 0.016, 5.15), Vector3(0.08, 0.04, 8.10), c_curb)
		_st_box(st_arch, Vector3(sx, WALKWAY_Y - 0.016, -4.75), Vector3(0.08, 0.04, 7.50), c_curb)


# ==============================================================================
# 2. SALT-WIND PERIMETER FENCE, B40 WIRE MESH & 2 ARCHED NAVAL GATES
# ==============================================================================

func _build_perimeter_fence_and_gates(
	st_arch: SurfaceTool,
	st_metal: SurfaceTool,
	st_wire: SurfaceTool,
	st_sign: SurfaceTool
) -> void:
	var c_white := Color(0.86, 0.87, 0.85)
	var c_navy := Color(0.12, 0.24, 0.42)
	var c_conc := Color(0.70, 0.72, 0.71)
	var c_yellow := Color(0.88, 0.70, 0.16)
	var c_red := Color(0.74, 0.14, 0.13)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_roof_g := Color(0.14, 0.40, 0.24)
	var c_roof_g_dk := Color(0.10, 0.30, 0.18)
	var c_galv := Color(0.72, 0.76, 0.80)

	# 6 Fence wall runs around x[-14..+14], z[-9..+9] leaving WIDE OPEN South Gate (x[-1.8..+1.8]) & West Gate (z[-1.4..+1.4])
	# [p0, p1, post_spacing_target]
	var wall_runs: Array[Array] = [
		[Vector2(-14.0, -9.0), Vector2( 14.0, -9.0), 3.5],  # North (28.0 m)
		[Vector2( 14.0, -9.0), Vector2( 14.0,  9.0), 3.6],  # East (18.0 m)
		[Vector2(-14.0, -9.0), Vector2(-14.0, -1.84), 3.58], # West-North wing (7.16 m)
		[Vector2(-14.0,  1.84), Vector2(-14.0,  9.0), 3.58], # West-South wing (7.16 m)
		[Vector2(-14.0,  9.0), Vector2( -2.30,  9.0), 3.5],  # South-West wing (11.70 m)
		[Vector2(  2.30,  9.0), Vector2( 14.0,  9.0), 3.5],  # South-East wing (11.70 m)
	]

	var post_pts: Array[Vector2] = []
	for wi in range(wall_runs.size()):
		var a: Vector2 = wall_runs[wi][0]
		var b: Vector2 = wall_runs[wi][1]
		var spacing: float = float(wall_runs[wi][2])
		var diff := b - a
		var seg_len := diff.length()
		var mid := (a + b) * 0.5
		var is_ew := absf(diff.x) > absf(diff.y)
		var sx := seg_len if is_ew else 0.24
		var sz := 0.24 if is_ew else seg_len

		# 0.40 m white brick footing + navy coping trim stripe (y = 0.37..0.43 m)
		_st_box(st_arch, Vector3(mid.x, 0.185, mid.y), Vector3(sx, 0.37, sz), c_white)
		_st_box(st_arch, Vector3(mid.x, 0.40, mid.y), Vector3(sx + (0.0 if is_ew else 0.05), 0.06, sz + (0.05 if is_ew else 0.0)), c_navy)

		# Galvanized top rail (y = 1.44 m) & mid wire rail (y = 0.94 m)
		_st_box(st_metal, Vector3(mid.x, 1.44, mid.y), Vector3(seg_len if is_ew else 0.045, 0.045, 0.045 if is_ew else seg_len), c_galv)
		_st_box(st_metal, Vector3(mid.x, 0.94, mid.y), Vector3(seg_len if is_ew else 0.025, 0.025, 0.025 if is_ew else seg_len), c_galv)

		# B40 wire mesh panel (y = 0.43..1.44 m, ALPHA_SCISSOR double-sided quad!)
		var p_bl := Vector3(a.x, 0.43, a.y)
		var p_tl := Vector3(a.x, 1.44, a.y)
		var p_tr := Vector3(b.x, 1.44, b.y)
		var p_br := Vector3(b.x, 0.43, b.y)
		var u_rep := seg_len * 1.4
		var v_rep := 1.01 * 1.4
		_st_uv_quad(st_wire, p_bl, p_tl, p_tr, p_br, Vector2(0.0, v_rep), Vector2(0.0, 0.0), Vector2(u_rep, 0.0), Vector2(u_rep, v_rep))

		# Lightweight Layer-1 box collider strictly along this fence run (wide open at both gates!)
		var col_sx := seg_len if is_ew else 0.30
		var col_sz := 0.30 if is_ew else seg_len
		_add_obstacle_collider("FenceCollider_%d" % wi, Vector3(mid.x, 0.75, mid.y), Vector3(col_sx, 1.50, col_sz))

		# Deduplicated concrete fence posts every ~3.5 m
		var n_bays := maxi(1, int(round(seg_len / spacing)))
		for bi in range(n_bays + 1):
			var pt := a.lerp(b, float(bi) / float(n_bays))
			var dup := false
			for ex in post_pts:
				if ex.distance_squared_to(pt) < 0.16:
					dup = true
					break
			if not dup:
				post_pts.append(pt)

	for pp in post_pts:
		_st_box(st_arch, Vector3(pp.x, 0.74, pp.y), Vector3(0.18, 1.48, 0.18), c_conc)
		_st_box(st_arch, Vector3(pp.x, 1.50, pp.y), Vector3(0.23, 0.06, 0.23), c_navy)

	# --- SOUTH MAIN GATE at local (0, 0, +9.0), 3.60 m clear opening x[-1.80..+1.80] ---
	for side: float in [-1.0, 1.0]:
		var px := side * 2.05 # Pillar width 0.50 m -> inner face at +-1.80 m (exact 3.60 m clear opening!)
		_st_box(st_arch, Vector3(px, 0.22, 9.0), Vector3(0.60, 0.44, 0.60), c_white)
		_st_box(st_arch, Vector3(px, 1.52, 9.0), Vector3(0.50, 2.16, 0.50), c_yellow)
		# Crisp crimson-red naval pillar accent bands + gold cap collar
		_st_box(st_arch, Vector3(px, 0.54, 9.0), Vector3(0.54, 0.16, 0.54), c_red)
		_st_box(st_arch, Vector3(px, 2.52, 9.0), Vector3(0.54, 0.18, 0.54), c_red)
		_st_box(st_arch, Vector3(px, 2.75, 9.0), Vector3(0.58, 0.28, 0.58), c_yellow)
		_st_box(st_arch, Vector3(px, 2.91, 9.0), Vector3(0.62, 0.07, 0.62), c_gold)
		_add_obstacle_collider("SouthGatePillarCol_%s" % ("W" if side < 0.0 else "E"), Vector3(px, 1.45, 9.0), Vector3(0.54, 2.90, 0.54))

		# Open low green steel swing gate leaf folded neatly North-inward (0 collider, completely outside 3.6m walk path!)
		var lx := side * 1.84
		_st_box(st_arch, Vector3(lx, 0.72, 8.20), Vector3(0.05, 0.05, 1.24), c_roof_g)
		_st_box(st_arch, Vector3(lx, 1.32, 8.20), Vector3(0.05, 0.05, 1.24), c_roof_g)
		for ki in range(5):
			var kz := 7.62 + float(ki) * 0.28
			_st_box(st_arch, Vector3(lx, 0.80, kz), Vector3(0.035, 1.12, 0.035), c_roof_g)

	# Green Corrugated A-Frame Arch Roof & Sign Transom (clear headroom 2.54 m below transom!)
	_st_box(st_arch, Vector3(0.0, 2.92, 9.0), Vector3(4.56, 0.74, 0.18), c_roof_g_dk)
	_st_box(st_arch, Vector3(0.0, 2.54, 9.0), Vector3(4.62, 0.06, 0.24), c_gold)
	_st_box(st_arch, Vector3(0.0, 3.30, 9.0), Vector3(4.62, 0.06, 0.24), c_gold)
	# Pitched green corrugated A-frame roof slopes (North & South pitches meeting at y = 3.74 m ridge)
	var arch_w := 5.36
	var slope_pitch := 0.34
	_st_box(st_arch, Vector3(0.0, 3.52, 9.36), Vector3(arch_w, 0.09, 0.86), c_roof_g, Vector3(slope_pitch, 0.0, 0.0))
	_st_box(st_arch, Vector3(0.0, 3.52, 8.64), Vector3(arch_w, 0.09, 0.86), c_roof_g, Vector3(-slope_pitch, 0.0, 0.0))
	_st_box(st_arch, Vector3(0.0, 3.70, 9.00), Vector3(arch_w + 0.08, 0.10, 0.18), c_yellow)
	# Standing-seam roof ribs on A-frame canopy
	for ri in range(9):
		var rx := lerpf(-2.45, 2.45, float(ri) / 8.0)
		_st_box(st_arch, Vector3(rx, 3.56, 9.36), Vector3(0.045, 0.05, 0.84), c_roof_g_dk, Vector3(slope_pitch, 0.0, 0.0))
		_st_box(st_arch, Vector3(rx, 3.56, 8.64), Vector3(0.045, 0.05, 0.84), c_roof_g_dk, Vector3(-slope_pitch, 0.0, 0.0))

	# South Main Gate Signboards (front +Z facing outside & back -Z facing inside; top 512x128 tile v[0.0..0.25]!)
	var uv_gate := Rect2(0.004, 0.004, 0.992, 0.242)
	_st_sign_panel(st_sign, Vector3(0.0, 2.92, 9.105), 0.0, Vector2(3.84, 0.68), uv_gate)
	_st_sign_panel(st_sign, Vector3(0.0, 2.92, 8.895), PI,  Vector2(3.84, 0.68), uv_gate)

	# --- WEST SIDE GATE at local (-14.0, 0, 0.0), 2.80 m clear opening z[-1.40..+1.40] ---
	for side: float in [-1.0, 1.0]:
		var pz := side * 1.62 # Pillar width 0.44 m -> inner face at +-1.40 m (exact 2.80 m clear opening!)
		_st_box(st_arch, Vector3(-14.0, 0.20, pz), Vector3(0.52, 0.40, 0.52), c_white)
		_st_box(st_arch, Vector3(-14.0, 1.32, pz), Vector3(0.44, 1.84, 0.44), c_yellow)
		_st_box(st_arch, Vector3(-14.0, 0.48, pz), Vector3(0.48, 0.14, 0.48), c_red)
		_st_box(st_arch, Vector3(-14.0, 2.28, pz), Vector3(0.48, 0.16, 0.48), c_red)
		_st_box(st_arch, Vector3(-14.0, 2.43, pz), Vector3(0.52, 0.08, 0.52), c_gold)
		_add_obstacle_collider("WestGatePillarCol_%s" % ("N" if side < 0.0 else "S"), Vector3(-14.0, 1.22, pz), Vector3(0.48, 2.45, 0.48))

	# West Side Gate slim green steel arch bar (headroom 2.40 m, clean connection to West Town Road!)
	_st_box(st_arch, Vector3(-14.0, 2.56, 0.0), Vector3(0.18, 0.22, 3.68), c_roof_g)
	_st_box(st_arch, Vector3(-14.0, 2.71, 0.0), Vector3(0.42, 0.08, 3.84), c_roof_g_dk)
	_st_box(st_arch, Vector3(-14.0, 2.44, 0.0), Vector3(0.22, 0.05, 3.68), c_gold)


# ==============================================================================
# 3. ZONE 1 — SALT-WIND SHADEHOUSE (x[+1.5..+13.2], z[-8.4..-1.2])
#    5 galvanized arch hoops (3.1m), ALPHA_SCISSOR roof + N/E shade cloth,
#    OPEN W & S walls, 4 raised brick beds (4.8x1.15x0.42m), 2-tier nursery bench
# ==============================================================================

func _build_zone1_shadehouse(st_arch: SurfaceTool, st_metal: SurfaceTool, st_shade: SurfaceTool) -> void:
	var c_galv := Color(0.75, 0.79, 0.83)
	var c_galv_dk := Color(0.54, 0.58, 0.62)
	var c_brick := Color(0.84, 0.85, 0.82)
	var c_brick_cap := Color(0.64, 0.30, 0.20)
	var c_soil := Color(0.24, 0.17, 0.12)
	var c_soil_ridge := Color(0.29, 0.21, 0.15)
	var c_wood := Color(0.54, 0.38, 0.24)
	var c_tray := Color(0.16, 0.17, 0.18)

	var x_min := 1.60
	var x_max := 13.20
	var z_n := -8.30
	var z_s := -1.40
	var z_mid := (z_n + z_s) * 0.5 # -4.85
	var half_span := (z_s - z_n) * 0.5 # 3.45
	var eave_y := 1.98
	var peak_y := 3.10
	var arch_rise := peak_y - eave_y # 1.12
	var arch_segs := 12

	# 5 Galvanized Steel Arch Hoops along X (2.90 m bays)
	var hoop_xs: Array[float] = [1.60, 4.50, 7.40, 10.30, 13.20]
	var arch_pts_z: Array[float] = []
	var arch_pts_y: Array[float] = []
	for si in range(arch_segs + 1):
		var t := float(si) / float(arch_segs)
		var ang := lerpf(PI, 0.0, t) # PI -> North (-half_span), 0 -> South (+half_span)
		arch_pts_z.append(z_mid + cos(ang) * half_span)
		arch_pts_y.append(eave_y + sin(ang) * arch_rise)

	for hx in hoop_xs:
		# Vertical side steel legs + anchor base plates (omit center South leg at hx=7.40 so Zone 1 N-S aisle entrance stays 100% open!)
		for lz: float in [z_n, z_s]:
			if absf(hx - 7.40) < 0.05 and lz > -2.0:
				continue
			_st_pipe_segment(st_metal, Vector3(hx, 0.0, lz), Vector3(hx, eave_y, lz), 0.036, c_galv, 6)
			_st_box(st_metal, Vector3(hx, 0.04, lz), Vector3(0.16, 0.08, 0.16), c_galv_dk)
		# Curved roof arch pipe
		for si in range(arch_segs):
			_st_pipe_segment(
				st_metal,
				Vector3(hx, arch_pts_y[si], arch_pts_z[si]),
				Vector3(hx, arch_pts_y[si + 1], arch_pts_z[si + 1]),
				0.034, c_galv, 6
			)
		# High overhead horizontal tie chord at y = 2.18 m (clear headroom 2.12 m for walking straight inside!)
		_st_pipe_segment(st_metal, Vector3(hx, 2.18, z_n + 0.30), Vector3(hx, 2.18, z_s - 0.30), 0.022, c_galv_dk, 5)
	# Reinforced South eave lintel spanning across the open center entrance (hx = 4.50 .. 10.30)
	_st_pipe_segment(st_metal, Vector3(4.50, eave_y, z_s), Vector3(10.30, eave_y, z_s), 0.040, c_galv, 6)

	# 5 Longitudinal Steel Purlins running from x_min to x_max along the curved arch
	for p_idx: int in [0, 3, 6, 9, 12]:
		var pz := arch_pts_z[p_idx]
		var py := arch_pts_y[p_idx]
		_st_pipe_segment(st_metal, Vector3(x_min, py, pz), Vector3(x_max, py, pz), 0.026, c_galv, 6)
	# Mid horizontal rails on North & East wind-block walls
	_st_pipe_segment(st_metal, Vector3(x_min, 1.05, z_n), Vector3(x_max, 1.05, z_n), 0.024, c_galv_dk, 5)
	_st_pipe_segment(st_metal, Vector3(x_max, 1.05, z_n), Vector3(x_max, 1.05, z_s), 0.024, c_galv_dk, 5)

	# ALPHA_SCISSOR Green-Black Woven Shade Netting: Roof + North Wall + East Wall ONLY (West & South WIDE OPEN!)
	var mesh_len_x := x_max - x_min
	var u_x := mesh_len_x * 2.4
	var arc_step_v := 0.85 * 2.4
	for si in range(arch_segs):
		var z0 := arch_pts_z[si]
		var y0 := arch_pts_y[si] + 0.028
		var z1 := arch_pts_z[si + 1]
		var y1 := arch_pts_y[si + 1] + 0.028
		var v0 := float(si) * arc_step_v
		var v1 := float(si + 1) * arc_step_v
		_st_uv_quad(
			st_shade,
			Vector3(x_min, y0, z0), Vector3(x_min, y1, z1),
			Vector3(x_max, y1, z1), Vector3(x_max, y0, z0),
			Vector2(0.0, v0), Vector2(0.0, v1), Vector2(u_x, v1), Vector2(u_x, v0)
		)
	# North vertical shade wall (z = z_n - 0.02, y = 0.14..eave_y)
	_st_uv_quad(
		st_shade,
		Vector3(x_max, 0.14, z_n - 0.02), Vector3(x_max, eave_y, z_n - 0.02),
		Vector3(x_min, eave_y, z_n - 0.02), Vector3(x_min, 0.14, z_n - 0.02),
		Vector2(0.0, 4.4), Vector2(0.0, 0.0), Vector2(u_x, 0.0), Vector2(u_x, 4.4)
	)
	# East vertical + arched gable shade wall (x = x_max + 0.02)
	for si in range(arch_segs):
		var z0 := arch_pts_z[si]
		var z1 := arch_pts_z[si + 1]
		var y0 := arch_pts_y[si]
		var y1 := arch_pts_y[si + 1]
		var eu0 := (z0 - z_n) * 2.4
		var eu1 := (z1 - z_n) * 2.4
		_st_uv_quad(
			st_shade,
			Vector3(x_max + 0.02, 0.14, z1), Vector3(x_max + 0.02, y1, z1),
			Vector3(x_max + 0.02, y0, z0), Vector3(x_max + 0.02, 0.14, z0),
			Vector2(eu1, 6.8), Vector2(eu1, 0.0), Vector2(eu0, 0.0), Vector2(eu0, 6.8)
		)

	# Colliders ONLY on closed North & East walls (West & South walls 100% open to walk straight in!)
	_add_obstacle_collider("ShadehouseNorthWallCol", Vector3((x_min + x_max) * 0.5, 1.05, z_n), Vector3(mesh_len_x, 2.10, 0.18))
	_add_obstacle_collider("ShadehouseEastWallCol", Vector3(x_max, 1.05, z_mid), Vector3(0.18, 2.10, z_s - z_n))

	# 4 Raised Brick Vegetable Beds (exact 4.80 x 1.15 x 0.42 m each, individual Layer-1 colliders, 1.30m wide aisles!)
	# [cx, cz, crop_style] -> 0=Cabbage, 1=Lettuce, 2=BokChoy, 3=WaterSpinach
	var beds_z1: Array[Array] = [
		[ 4.30, -5.50, 0], # Bed 1A (NW): Bap Cai (Cabbage)
		[10.40, -5.50, 1], # Bed 1B (NE): Xa Lach (Crisp Lettuce)
		[ 4.30, -3.05, 2], # Bed 1C (SW): Cai Ngot / Cai Thia (Bok Choy)
		[10.40, -3.05, 3], # Bed 1D (SE): Rau Muong Can (Water Spinach)
	]
	for bi in range(beds_z1.size()):
		var bx: float = float(beds_z1[bi][0])
		var bz: float = float(beds_z1[bi][1])
		var style: int = int(beds_z1[bi][2])
		var bw := 4.80
		var bd := 1.15
		var bh := 0.42

		# Whitewashed brick box wall + terracotta top coping rim + furrowed rich dark soil bed
		_st_box(st_arch, Vector3(bx, bh * 0.5, bz), Vector3(bw, bh, bd), c_brick)
		_st_box(st_arch, Vector3(bx, bh + 0.015, bz - bd * 0.5 + 0.06), Vector3(bw + 0.04, 0.04, 0.12), c_brick_cap)
		_st_box(st_arch, Vector3(bx, bh + 0.015, bz + bd * 0.5 - 0.06), Vector3(bw + 0.04, 0.04, 0.12), c_brick_cap)
		_st_box(st_arch, Vector3(bx - bw * 0.5 + 0.06, bh + 0.015, bz), Vector3(0.12, 0.04, bd - 0.16), c_brick_cap)
		_st_box(st_arch, Vector3(bx + bw * 0.5 - 0.06, bh + 0.015, bz), Vector3(0.12, 0.04, bd - 0.16), c_brick_cap)
		_st_box(st_arch, Vector3(bx, bh - 0.015, bz), Vector3(bw - 0.22, 0.06, bd - 0.22), c_soil)
		# 3 subtle raised soil planting ridges
		for r_off: float in [-0.30, 0.0, 0.30]:
			_st_box(st_arch, Vector3(bx, bh + 0.018, bz + r_off), Vector3(bw - 0.32, 0.036, 0.18), c_soil_ridge)

		# Invisible 1.25 m NavMesh obstacle collider (strictly > 0.50 m agent_max_climb so Recast never bakes on top of crops!)
		_add_obstacle_collider("Zone1BedCol_%d" % bi, Vector3(bx, 0.625, bz), Vector3(bw, 1.25, bd))

		# Populate 3 rows x 12 cols = 36 layered 3D leafy rosettes per bed (144 rosettes in Zone 1!)
		for r in range(3):
			var rz := bz + lerpf(-0.32, 0.32, float(r) / 2.0)
			for c in range(12):
				var rx := bx + lerpf(-2.08, 2.08, float(c) / 11.0) + _rng.randf_range(-0.04, 0.04)
				var z_jit := rz + _rng.randf_range(-0.03, 0.03)
				var sc_xy := _rng.randf_range(0.86, 1.16)
				var sc_y := _rng.randf_range(0.82, 1.15)
				var tint := Color.WHITE
				match style:
					0: # Cabbage: fuller blue-green rosettes
						sc_xy *= 1.12
						sc_y *= 1.06
						tint = Color(_rng.randf_range(0.76, 0.90), _rng.randf_range(0.94, 1.08), _rng.randf_range(0.82, 0.98))
					1: # Lettuce: vibrant crisp yellow-green rosettes
						sc_xy *= 1.02
						sc_y *= 0.95
						tint = Color(_rng.randf_range(0.98, 1.15), _rng.randf_range(1.04, 1.18), _rng.randf_range(0.66, 0.80))
					2: # Bok Choy / Mustard Greens: tall emerald-green leaves
						sc_xy *= 0.94
						sc_y *= 1.24
						tint = Color(_rng.randf_range(0.80, 0.96), _rng.randf_range(0.96, 1.12), _rng.randf_range(0.70, 0.86))
					_: # Shadehouse Water Spinach: dense lush medium green
						sc_xy *= 1.08
						sc_y *= 0.92
						tint = Color(_rng.randf_range(0.72, 0.88), _rng.randf_range(0.90, 1.06), _rng.randf_range(0.66, 0.80))
				var b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(sc_xy, sc_y, sc_xy))
				_leafy_xf.append(Transform3D(b, Vector3(rx, bh + 0.02, z_jit)))
				_leafy_col.append(tint)

	# 1 Two-Tier Seedling Nursery Bench along the North wall (x[+5.50..+9.30], z[-8.10..-7.38])
	var nbx := 7.40
	var nbz := -7.74
	var nb_w := 3.80
	var nb_d := 0.72
	for lx: float in [nbx - 1.78, nbx, nbx + 1.78]:
		for lz: float in [nbz - 0.30, nbz + 0.30]:
			_st_box(st_metal, Vector3(lx, 0.72, lz), Vector3(0.055, 1.44, 0.055), c_galv_dk)
	# Tier 1 shelf (y = 0.82 m) & Tier 2 shelf (y = 1.38 m)
	_st_box(st_arch, Vector3(nbx, 0.82, nbz), Vector3(nb_w, 0.06, nb_d), c_wood)
	_st_box(st_arch, Vector3(nbx, 1.38, nbz - 0.04), Vector3(nb_w, 0.06, nb_d * 0.82), c_wood)
	_add_obstacle_collider("SeedlingBenchCol", Vector3(nbx, 0.72, nbz), Vector3(nb_w + 0.06, 1.44, nb_d + 0.06))

	# 10 Black Sprout Seedling Trays (5 per tier) bursting with bright tender sprout rosettes!
	for tier in range(2):
		var ty := 0.88 if tier == 0 else 1.44
		var tz := nbz if tier == 0 else (nbz - 0.04)
		for ti in range(5):
			var tx := nbx + lerpf(-1.42, 1.42, float(ti) / 4.0)
			_st_box(st_arch, Vector3(tx, ty, tz), Vector3(0.60, 0.07, 0.44), c_tray)
			_st_box(st_arch, Vector3(tx, ty + 0.025, tz), Vector3(0.54, 0.03, 0.38), c_soil)
			for sr in range(2):
				for sc in range(3):
					var sx := tx + lerpf(-0.18, 0.18, float(sc) / 2.0)
					var sz := tz + (-0.09 if sr == 0 else 0.09)
					var sb := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(0.32, 0.36, 0.32))
					_leafy_xf.append(Transform3D(sb, Vector3(sx, ty + 0.04, sz)))
					_leafy_col.append(Color(1.04, 1.18, 0.68))


# ==============================================================================
# 4. ZONE 2 — WALK-UNDER GOURD / LOOFAH / BEAN TRELLIS (x[+1.8..+13.0], z[+1.4..+8.2])
#    Perimeter green steel posts, overhead bamboo/wire trellis @ 2.45 m,
#    overhead & climbing vines, 24 hanging 3D bottle gourds/loofahs, root bed & bench
# ==============================================================================

func _build_zone2_gourd_trellis(st_arch: SurfaceTool) -> void:
	var c_post := Color(0.14, 0.42, 0.24)
	var c_bamboo := Color(0.66, 0.58, 0.36)
	var c_bamboo_dk := Color(0.54, 0.46, 0.28)
	var c_brick := Color(0.84, 0.85, 0.82)
	var c_soil := Color(0.24, 0.17, 0.12)
	var c_bench_w := Color(0.56, 0.36, 0.20)
	var c_conc := Color(0.72, 0.73, 0.72)

	var x0 := 1.80
	var x1 := 13.00
	var z0 := 1.40
	var z1 := 8.20
	var h_top := 2.45

	# Outer perimeter green steel posts ONLY (center walk-under courtyard is 100% open!)
	var perimeter_posts: Array[Vector2] = [
		Vector2(x0, z0), Vector2(5.55, z0), Vector2(9.25, z0), Vector2(x1, z0),
		Vector2(x0, z1), Vector2(5.55, z1), Vector2(9.25, z1), Vector2(x1, z1),
		Vector2(x0, 4.80), Vector2(x1, 4.80),
	]
	for pi in range(perimeter_posts.size()):
		var pp := perimeter_posts[pi]
		_st_box(st_arch, Vector3(pp.x, h_top * 0.5, pp.y), Vector3(0.11, h_top, 0.11), c_post)
		_st_box(st_arch, Vector3(pp.x, 0.08, pp.y), Vector3(0.22, 0.16, 0.22), c_conc)
		_add_obstacle_collider("TrellisPostCol_%d" % pi, Vector3(pp.x, h_top * 0.5, pp.y), Vector3(0.18, h_top, 0.18))

	# Overhead perimeter green steel frame beams at y = 2.45 m
	var len_x := x1 - x0
	var len_z := z1 - z0
	var mid_x := (x0 + x1) * 0.5
	var mid_z := (z0 + z1) * 0.5
	_st_box(st_arch, Vector3(mid_x, h_top, z0), Vector3(len_x + 0.14, 0.10, 0.10), c_post)
	_st_box(st_arch, Vector3(mid_x, h_top, z1), Vector3(len_x + 0.14, 0.10, 0.10), c_post)
	_st_box(st_arch, Vector3(x0, h_top, mid_z), Vector3(0.10, 0.10, len_z + 0.14), c_post)
	_st_box(st_arch, Vector3(x1, h_top, mid_z), Vector3(0.10, 0.10, len_z + 0.14), c_post)
	# Overhead structural cross beams tying North & South frame
	for bx: float in [5.55, 9.25]:
		_st_box(st_arch, Vector3(bx, h_top, mid_z), Vector3(0.085, 0.09, len_z), c_post)

	# Overhead bamboo & tension-wire trellis grid at y = 2.47 m
	for ix in range(11):
		var gx := lerpf(x0 + 0.45, x1 - 0.45, float(ix) / 10.0)
		_st_box(st_arch, Vector3(gx, h_top + 0.04, mid_z), Vector3(0.045, 0.045, len_z - 0.10), c_bamboo)
	for iz in range(7):
		var gz := lerpf(z0 + 0.45, z1 - 0.45, float(iz) / 6.0)
		_st_box(st_arch, Vector3(mid_x, h_top + 0.075, gz), Vector3(len_x - 0.10, 0.038, 0.038), c_bamboo_dk)

	# Perimeter Root Bed along East edge (x[+11.95..+12.90], z[+1.55..+8.05]) & North-East edge (x[+5.85..+11.95], z[+1.55..+2.45])
	# Leaves wide 3.9m walk-in North-West entrance (x[+1.85..+5.80]) from the E-W axis!
	var bed_h := 0.36
	_st_box(st_arch, Vector3(12.425, bed_h * 0.5, 4.80), Vector3(0.95, bed_h, 6.50), c_brick)
	_st_box(st_arch, Vector3(12.425, bed_h - 0.01, 4.80), Vector3(0.76, 0.05, 6.30), c_soil)
	_add_obstacle_collider("TrellisEastRootBedCol", Vector3(12.425, 0.625, 4.80), Vector3(0.96, 1.25, 6.52))

	_st_box(st_arch, Vector3(8.90, bed_h * 0.5, 2.00), Vector3(6.10, bed_h, 0.90), c_brick)
	_st_box(st_arch, Vector3(8.90, bed_h - 0.01, 2.00), Vector3(5.90, 0.05, 0.72), c_soil)
	_add_obstacle_collider("TrellisNorthRootBedCol", Vector3(8.90, 0.625, 2.00), Vector3(6.12, 1.25, 0.92))

	# Bamboo climbing guide stakes rising from East & North root beds up to the 2.45 m trellis (MultiMesh!)
	for zi in range(8):
		var cz := lerpf(2.05, 7.65, float(zi) / 7.0)
		var b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(1.0, 2.15, 1.0))
		_stake_xf.append(Transform3D(b, Vector3(12.35, 1.40, cz)))
		_stake_col.append(Color(_rng.randf_range(0.92, 1.06), _rng.randf_range(0.90, 1.04), _rng.randf_range(0.84, 0.98)))
		# Climbing vine clusters hugging each vertical East bamboo pole
		for vy: float in [0.95, 1.75]:
			var vb := Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.2, 0.2))).scaled(Vector3(0.82, 0.90, 0.82))
			_vine_xf.append(Transform3D(vb, Vector3(12.25, vy, cz)))
			_vine_col.append(Color(_rng.randf_range(0.82, 1.02), _rng.randf_range(0.94, 1.10), _rng.randf_range(0.76, 0.94)))

	for xi in range(6):
		var cx := lerpf(6.35, 11.45, float(xi) / 5.0)
		var b := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(1.0, 2.15, 1.0))
		_stake_xf.append(Transform3D(b, Vector3(cx, 1.40, 2.00)))
		_stake_col.append(Color(_rng.randf_range(0.92, 1.06), _rng.randf_range(0.90, 1.04), _rng.randf_range(0.84, 0.98)))
		for vy: float in [0.95, 1.75]:
			var vb := Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.2, 0.2))).scaled(Vector3(0.82, 0.90, 0.82))
			_vine_xf.append(Transform3D(vb, Vector3(cx, vy, 2.06)))
			_vine_col.append(Color(_rng.randf_range(0.82, 1.02), _rng.randf_range(0.94, 1.10), _rng.randf_range(0.76, 0.94)))

	# Lush Overhead Vine Canopy carpeting the 2.45 m trellis (6 rows x 8 cols = 48 broad leafy vine clusters!)
	for r in range(5):
		var vz := lerpf(z0 + 0.65, z1 - 0.65, float(r) / 4.0)
		for c in range(8):
			var vx := lerpf(x0 + 0.65, x1 - 0.65, float(c) / 7.0)
			# Natural dappled sun-gap near NW corner while keeping rich shade over bench & gourds
			if r == 0 and c == 0:
				continue
			var sc_h := _rng.randf_range(1.18, 1.48)
			var sc_y := _rng.randf_range(0.52, 0.72)
			var vb := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(sc_h, sc_y, sc_h))
			_vine_xf.append(Transform3D(vb, Vector3(vx + _rng.randf_range(-0.20, 0.20), h_top + 0.08, vz + _rng.randf_range(-0.18, 0.18))))
			_vine_col.append(Color(_rng.randf_range(0.84, 1.06), _rng.randf_range(0.96, 1.14), _rng.randf_range(0.74, 0.92)))

	# 24 Hanging 3D Bottle Gourds & Loofahs beneath the overhead trellis (Y_local = 2.08..2.34 m, light green!)
	for gi in range(24):
		var row := gi / 6
		var col := gi % 6
		var gx := lerpf(x0 + 1.15, x1 - 1.45, float(col) / 5.0) + _rng.randf_range(-0.32, 0.32)
		var gz := lerpf(z0 + 1.15, z1 - 1.05, float(row) / 3.0) + _rng.randf_range(-0.28, 0.28)
		var is_loofah := (gi % 2 == 1)
		# Stem top anchors cleanly at trellis y = 2.45 m -> fruit tips stay strictly inside Y_local = 2.05..2.35 m!
		var gy := _rng.randf_range(2.40, 2.45)
		var sx := 0.78 if is_loofah else _rng.randf_range(0.90, 1.12)
		var sy := _rng.randf_range(0.92, 1.00) if is_loofah else _rng.randf_range(0.78, 0.94)
		var tilt_x := _rng.randf_range(-0.08, 0.08)
		var tilt_z := _rng.randf_range(-0.08, 0.08)
		var gb := Basis.from_euler(Vector3(tilt_x, _rng.randf_range(0.0, TAU), tilt_z)).scaled(Vector3(sx, sy, sx))
		_gourd_xf.append(Transform3D(gb, Vector3(gx, gy, gz)))
		if is_loofah:
			# Fresh ribbed loofah (muop huong): vibrant bright jade-green
			_gourd_col.append(Color(_rng.randf_range(0.46, 0.58), _rng.randf_range(0.78, 0.90), _rng.randf_range(0.30, 0.42)))
		else:
			# Bottle gourd (bau sao): classic pale pastel yellow-green
			_gourd_col.append(Color(_rng.randf_range(0.68, 0.80), _rng.randf_range(0.88, 0.98), _rng.randf_range(0.46, 0.58)))

	# 1 Wooden Resting Bench tucked comfortably in the shade along South edge (local (+7.20, 0.06, +7.35), facing North -Z)
	var bnx := 7.20
	var bnz := 7.35
	for leg_x: float in [bnx - 0.85, bnx + 0.85]:
		_st_box(st_arch, Vector3(leg_x, WALKWAY_Y + 0.22, bnz), Vector3(0.10, 0.44, 0.46), c_conc)
		_st_box(st_arch, Vector3(leg_x, WALKWAY_Y + 0.64, bnz + 0.22), Vector3(0.08, 0.46, 0.08), c_conc, Vector3(-0.14, 0.0, 0.0))
	# Slatted wooden seat & backrest planks
	for sz_off: float in [-0.14, 0.0, 0.14]:
		_st_box(st_arch, Vector3(bnx, WALKWAY_Y + 0.46, bnz + sz_off), Vector3(2.15, 0.045, 0.11), c_bench_w)
	for by_off: float in [0.68, 0.82]:
		_st_box(st_arch, Vector3(bnx, WALKWAY_Y + by_off, bnz + 0.22 + (by_off - 0.68) * 0.14), Vector3(2.15, 0.10, 0.045), c_bench_w, Vector3(-0.14, 0.0, 0.0))
	_add_obstacle_collider("TrellisBenchCol", Vector3(bnx, WALKWAY_Y + 0.44, bnz + 0.04), Vector3(2.22, 0.88, 0.60))


# ==============================================================================
# 5. ZONE 3 — 6 OUTDOOR MULTI-CROP BEDS & 4 DWARF BANANA/PAPAYA (x[-13.2..-1.6], z[+1.4..+8.2])
#    2 Tomato/Chili beds (A-frame bamboo stakes + foliage + red/orange fruit clusters)
#    2 Water Spinach / Malabar Spinach beds (dense dark-green trailing rosettes)
#    2 Scallion & Herb beds (upright narrow leaf tufts)
#    4 Wind-hardy Dwarf Banana & Papaya clumps along West edge x = -12.6
# ==============================================================================

func _build_zone3_outdoor_beds_and_fruit_trees(st_arch: SurfaceTool) -> void:
	var c_curb := Color(0.88, 0.89, 0.87)
	var c_soil := Color(0.24, 0.17, 0.12)
	var c_soil_dk := Color(0.20, 0.14, 0.10)
	var c_ban_trunk := Color(0.36, 0.44, 0.24)
	var c_pap_trunk := Color(0.46, 0.44, 0.32)
	var c_ban_fruit := Color(0.68, 0.80, 0.22)
	var c_ban_ripe := Color(0.92, 0.78, 0.18)
	var c_ban_bud := Color(0.48, 0.14, 0.22)
	var c_pap_fruit := Color(0.84, 0.62, 0.16)
	var c_pap_green := Color(0.44, 0.66, 0.24)

	# 6 White-Painted Concrete Curb Beds (exact 3.20 x 1.15 x 0.36 m each, 1.35-1.40 m aisles between all beds!)
	# [cx, cz, bed_type] -> 0=Tomato, 1=Chili, 2=WaterSpinach, 3=MalabarSpinach, 4=Scallion, 5=Herbs
	var beds_z3: Array[Array] = [
		[-9.30, 2.25, 0], # Bed 3A: Ca Chua (Tomatoes w/ A-frame bamboo stakes)
		[-4.70, 2.25, 1], # Bed 3B: Ot & Ca Chua Bi (Chilis & Tomatoes w/ A-frame bamboo stakes)
		[-9.30, 4.75, 2], # Bed 3C: Rau Muong (Water Spinach)
		[-4.70, 4.75, 3], # Bed 3D: Rau Mong Toi (Malabar Spinach)
		[-9.30, 7.25, 4], # Bed 3E: Hanh La (Scallions)
		[-4.70, 7.25, 5], # Bed 3F: Rau Thom / Hung Que / Ngo (Vietnamese Herbs)
	]

	for bi in range(beds_z3.size()):
		var bx: float = float(beds_z3[bi][0])
		var bz: float = float(beds_z3[bi][1])
		var btype: int = int(beds_z3[bi][2])
		var bw := 3.20
		var bd := 1.15
		var bh := 0.36

		# White concrete curb walls + moist furrowed soil bed
		_st_box(st_arch, Vector3(bx, bh * 0.5, bz), Vector3(bw, bh, bd), c_curb)
		_st_box(st_arch, Vector3(bx, bh - 0.01, bz), Vector3(bw - 0.18, 0.05, bd - 0.18), c_soil)
		for rz_off: float in [-0.26, 0.26]:
			_st_box(st_arch, Vector3(bx, bh + 0.014, bz + rz_off), Vector3(bw - 0.28, 0.03, 0.22), c_soil_dk)
		# Invisible 1.25 m NavMesh obstacle collider (strictly > 0.50 m agent_max_climb so Recast never bakes on top of crops!)
		_add_obstacle_collider("Zone3BedCol_%d" % bi, Vector3(bx, 0.625, bz), Vector3(bw, 1.25, bd))

		if btype == 0 or btype == 1:
			# Tomato & Chili beds: 5 A-frame bamboo stake pairs + top horizontal tie rail + bushy foliage + red/orange fruit clusters!
			var stake_len := 1.18
			var apex_y := bh + 1.06
			for si in range(5):
				var sx := bx + lerpf(-1.26, 1.26, float(si) / 4.0)
				# North & South leaning bamboo legs meeting at top ridge
				var b_n := Basis.from_euler(Vector3( 0.26, 0.0, 0.0)).scaled(Vector3(0.82, stake_len, 0.82))
				var b_s := Basis.from_euler(Vector3(-0.26, 0.0, 0.0)).scaled(Vector3(0.82, stake_len, 0.82))
				_stake_xf.append(Transform3D(b_n, Vector3(sx, bh + 0.52, bz - 0.16)))
				_stake_col.append(Color(0.98, 0.94, 0.84))
				_stake_xf.append(Transform3D(b_s, Vector3(sx, bh + 0.52, bz + 0.16)))
				_stake_col.append(Color(0.94, 0.90, 0.80))
			# Top horizontal bamboo tie pole linking all 5 A-frames
			var b_rail := Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5)).scaled(Vector3(0.78, 2.72, 0.78))
			_stake_xf.append(Transform3D(b_rail, Vector3(bx, apex_y - 0.06, bz)))
			_stake_col.append(Color(0.92, 0.88, 0.76))

			# Bushy tomato/chili foliage cards + bright red tomato & orange chili clusters along both sides!
			for pi in range(8):
				var px := bx + lerpf(-1.32, 1.32, float(pi) / 7.0)
				for side_z: float in [-0.24, 0.24]:
					var pz := bz + side_z + _rng.randf_range(-0.04, 0.04)
					var fb := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(0.56, 0.78, 0.56))
					_vine_xf.append(Transform3D(fb, Vector3(px, bh + 0.44, pz)))
					_vine_col.append(Color(_rng.randf_range(0.76, 0.92), _rng.randf_range(0.92, 1.06), _rng.randf_range(0.68, 0.82)))
					# Bright red tomato clusters (Bed 3A) & vivid orange/red chili clusters (Bed 3B)
					var fy := bh + _rng.randf_range(0.32, 0.78)
					var fsc := _rng.randf_range(0.88, 1.18) if btype == 0 else _rng.randf_range(0.76, 1.02)
					var frb := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(fsc, fsc * (1.28 if btype == 1 else 1.0), fsc))
					_fruit_xf.append(Transform3D(frb, Vector3(px + _rng.randf_range(-0.08, 0.08), fy, pz + side_z * 0.42)))
					if btype == 0:
						# Bright ripe red tomatoes + occasional orange-red ripening fruit
						var ripe := _rng.randf()
						_fruit_col.append(Color(0.96, 0.14, 0.10) if ripe > 0.22 else Color(0.96, 0.42, 0.12))
					else:
						# Vivid orange & scarlet chilis
						var hot := _rng.randf()
						_fruit_col.append(Color(0.98, 0.44, 0.06) if hot > 0.42 else Color(0.94, 0.12, 0.08))

		elif btype == 2 or btype == 3:
			# Water Spinach (Rau Muong) & Malabar Spinach (Mong Toi): dense dark-green low trailing rosettes (3 x 8 = 24 per bed!)
			for r in range(3):
				var rz := bz + lerpf(-0.34, 0.34, float(r) / 2.0)
				for c in range(8):
					var rx := bx + lerpf(-1.32, 1.32, float(c) / 7.0) + _rng.randf_range(-0.04, 0.04)
					var sc_xy := _rng.randf_range(0.96, 1.24)
					var sc_y := _rng.randf_range(0.68, 0.90)
					var lb := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(sc_xy, sc_y, sc_xy))
					_leafy_xf.append(Transform3D(lb, Vector3(rx, bh + 0.015, rz + _rng.randf_range(-0.03, 0.03))))
					if btype == 2:
						_leafy_col.append(Color(_rng.randf_range(0.58, 0.72), _rng.randf_range(0.84, 0.98), _rng.randf_range(0.54, 0.68)))
					else:
						_leafy_col.append(Color(_rng.randf_range(0.46, 0.60), _rng.randf_range(0.76, 0.90), _rng.randf_range(0.50, 0.64)))

		else:
			# Scallion & Herb beds: dense upright narrow tubular leaf tufts (4 rows x 10 cols = 40 tufts per bed!)
			for r in range(4):
				var rz := bz + lerpf(-0.36, 0.36, float(r) / 3.0)
				for c in range(10):
					var rx := bx + lerpf(-1.35, 1.35, float(c) / 9.0) + _rng.randf_range(-0.03, 0.03)
					var sc_xy := _rng.randf_range(0.84, 1.15)
					var sc_y := _rng.randf_range(0.92, 1.28) if btype == 4 else _rng.randf_range(0.68, 0.96)
					var hb := Basis(Vector3.UP, _rng.randf_range(0.0, TAU)).scaled(Vector3(sc_xy, sc_y, sc_xy))
					_herb_xf.append(Transform3D(hb, Vector3(rx, bh + 0.01, rz + _rng.randf_range(-0.03, 0.03))))
					if btype == 4:
						# Fresh scallion green (hanh la)
						_herb_col.append(Color(_rng.randf_range(0.62, 0.78), _rng.randf_range(0.96, 1.12), _rng.randf_range(0.54, 0.68)))
					else:
						# Aromatic herb greens (rau thom / hung que / ngo)
						_herb_col.append(Color(_rng.randf_range(0.52, 0.70), _rng.randf_range(0.82, 0.98), _rng.randf_range(0.48, 0.66)))

	# 4 Wind-Hardy Dwarf Banana & Papaya Clumps along West edge (x = -12.40 so fronds stay strictly inside B40 fence x=-14.0!)
	var fruit_clumps: Array[Array] = [
		[-12.40, 2.15, true,  0.40], # Dwarf Banana #1
		[-12.40, 4.05, false, 1.75], # Dwarf Papaya #1
		[-12.40, 5.95, true,  3.10], # Dwarf Banana #2
		[-12.40, 7.80, false, 4.55], # Dwarf Papaya #2
	]
	for fi in range(fruit_clumps.size()):
		var fx: float = float(fruit_clumps[fi][0])
		var fz: float = float(fruit_clumps[fi][1])
		var is_banana: bool = bool(fruit_clumps[fi][2])
		var yaw: float = float(fruit_clumps[fi][3])

		# Low circular soil mound ring around trunk base
		_st_cyl(st_arch, Vector3(fx, 0.09, fz), 0.56, 0.48, 0.18, c_soil, 8)
		_add_obstacle_collider("DwarfFruitTreeCol_%d" % fi, Vector3(fx, 0.95, fz), Vector3(0.48, 1.90, 0.48))

		if is_banana:
			# Short stout wind-hardy Dwarf Cavendish Banana pseudostem (h = 1.95 m) + young sucker shoot + hanging banana bunch!
			_st_cyl(st_arch, Vector3(fx, 0.98, fz), 0.21, 0.14, 1.96, c_ban_trunk, 8)
			_st_cyl(st_arch, Vector3(fx + 0.22, 0.52, fz + 0.18), 0.11, 0.08, 1.04, c_ban_trunk * 1.08, 6, Vector3(0.10, 0.0, -0.12))
			# Hanging green/yellow banana bunch + dark purple banana blossom heart beneath crown
			var bx_off := fx + cos(yaw) * 0.34
			var bz_off := fz + sin(yaw) * 0.34
			for bi_tier in range(4):
				var by := 1.66 - float(bi_tier) * 0.13
				var col_b := c_ban_ripe if bi_tier == 0 else c_ban_fruit
				_st_ellipsoid_vc(st_arch, Vector3(bx_off, by, bz_off), Vector3(0.20, 0.075, 0.18), col_b, 6, 3)
			_st_ellipsoid_vc(st_arch, Vector3(bx_off, 1.12, bz_off), Vector3(0.085, 0.14, 0.085), c_ban_bud, 6, 3)
			# Broad 3D arched banana frond crown (MultiMesh w/ foliage_wind.gdshader!)
			var cr_b := Basis(Vector3.UP, yaw).scaled(Vector3(1.05, 1.0, 1.05))
			_banana_frond_xf.append(Transform3D(cr_b, Vector3(fx, 1.88, fz)))
			_banana_frond_col.append(Color(0.84, 1.04, 0.72))
			# Smaller frond crown on young banana shoot
			var cr_s := Basis(Vector3.UP, yaw + 1.1).scaled(Vector3(0.56, 0.54, 0.56))
			_banana_frond_xf.append(Transform3D(cr_s, Vector3(fx + 0.28, 1.02, fz + 0.22)))
			_banana_frond_col.append(Color(0.94, 1.12, 0.76))
		else:
			# Wind-hardy Dwarf Papaya ringed trunk (h = 2.15 m) + clustered green & golden-yellow papayas under crown!
			_st_cyl(st_arch, Vector3(fx, 1.08, fz), 0.17, 0.11, 2.16, c_pap_trunk, 8)
			for pi_n in range(6):
				var pa := yaw + (float(pi_n) / 6.0) * TAU
				var py := 1.72 + (0.14 if pi_n % 2 == 0 else 0.0)
				var pc := c_pap_fruit if (pi_n % 3 == 0) else c_pap_green
				_st_ellipsoid_vc(st_arch, Vector3(fx + cos(pa) * 0.20, py, fz + sin(pa) * 0.20), Vector3(0.10, 0.14, 0.10), pc, 6, 3)
			var cr_p := Basis(Vector3.UP, yaw + 0.5).scaled(Vector3(0.86, 0.82, 0.86))
			_banana_frond_xf.append(Transform3D(cr_p, Vector3(fx, 2.08, fz)))
			_banana_frond_col.append(Color(0.76, 0.98, 0.68))


# ==============================================================================
# 6. ZONE 4 — RO IRRIGATION STATION & TOOL SHED (x[-13.2..-1.6], z[-8.4..-1.2])
#    2,000L Stainless Water Tank on 1.6m Concrete Tower (-11.2, 0, -6.2),
#    Blue PVC Irrigation Pipes w/ Brass Valves, 3 Green Watering Cans, Coiled Hose,
#    Wood/Concrete Compost Bin, Tool Shed (3.8x2.8m @ (-5.2,0,-5.8)),
#    Hoe/Shovel Rack, 4 Crates w/ Greens & 512x256 Emulation Board
# ==============================================================================

func _build_zone4_irrigation_and_tool_shed(
	st_arch: SurfaceTool,
	st_metal: SurfaceTool,
	st_sign: SurfaceTool
) -> void:
	var c_conc := Color(0.72, 0.74, 0.73)
	var c_conc_dk := Color(0.56, 0.58, 0.57)
	var c_white := Color(0.87, 0.88, 0.86)
	var c_navy := Color(0.14, 0.26, 0.44)
	var c_roof_g := Color(0.14, 0.42, 0.25)
	var c_roof_g_dk := Color(0.10, 0.30, 0.18)
	var c_wood := Color(0.54, 0.36, 0.20)
	var c_wood_lt := Color(0.68, 0.50, 0.32)
	var c_compost := Color(0.20, 0.14, 0.09)
	var c_pvc := Color(0.14, 0.44, 0.78)
	var c_hose := Color(0.16, 0.58, 0.28)
	var c_can := Color(0.16, 0.62, 0.30)
	var c_crate_b := Color(0.18, 0.46, 0.76)
	var c_crate_g := Color(0.18, 0.56, 0.30)
	var c_greens := Color(0.24, 0.58, 0.22)
	var c_greens_lt := Color(0.36, 0.68, 0.26)
	var c_steel := Color(0.82, 0.86, 0.90)
	var c_steel_dk := Color(0.62, 0.66, 0.70)
	var c_brass := Color(0.88, 0.70, 0.22)
	var c_red := Color(0.74, 0.14, 0.13)
	var c_gold := Color(0.92, 0.76, 0.20)

	# --- A. 2,000L STAINLESS STEEL WATER TANK ON 1.6m CONCRETE TOWER at local (-11.2, 0, -6.2) ---
	var tx := -11.20
	var tz := -6.20
	var tow_h := 1.60
	# Reinforced concrete footing + 4 corner columns + cross-bracing beams + top platform slab
	_st_box(st_arch, Vector3(tx, 0.09, tz), Vector3(2.26, 0.18, 2.26), c_conc_dk)
	for cx_o: float in [-0.88, 0.88]:
		for cz_o: float in [-0.88, 0.88]:
			_st_box(st_arch, Vector3(tx + cx_o, tow_h * 0.5, tz + cz_o), Vector3(0.24, tow_h, 0.24), c_conc)
	# Mid tie beams (y = 0.85 m) & top reinforced deck slab (y = 1.50..1.64 m)
	_st_box(st_arch, Vector3(tx, 0.85, tz - 0.88), Vector3(1.96, 0.14, 0.18), c_conc)
	_st_box(st_arch, Vector3(tx, 0.85, tz + 0.88), Vector3(1.96, 0.14, 0.18), c_conc)
	_st_box(st_arch, Vector3(tx - 0.88, 0.85, tz), Vector3(0.18, 0.14, 1.96), c_conc)
	_st_box(st_arch, Vector3(tx + 0.88, 0.85, tz), Vector3(0.18, 0.14, 1.96), c_conc)
	_st_box(st_arch, Vector3(tx, tow_h - 0.05, tz), Vector3(2.22, 0.18, 2.22), c_conc)
	_st_box(st_arch, Vector3(tx, tow_h + 0.06, tz), Vector3(2.26, 0.05, 2.26), c_navy)
	_add_obstacle_collider("WaterTankTowerCol", Vector3(tx, 1.75, tz), Vector3(2.24, 3.50, 2.24))

	# 2,000L Stainless Steel Cylindrical Tank (satin stainless material, y = 1.66..3.44 m)
	_st_cyl(st_metal, Vector3(tx, tow_h + 0.96, tz), 0.78, 0.78, 1.68, c_steel, 14)
	# Domed top cap + manhole lid + 3 horizontal structural stiffening rings
	_st_cyl(st_metal, Vector3(tx, tow_h + 1.86, tz), 0.78, 0.44, 0.16, c_steel, 14)
	_st_cyl(st_metal, Vector3(tx, tow_h + 1.98, tz), 0.24, 0.24, 0.10, c_steel_dk, 10)
	for ry_off: float in [0.46, 0.96, 1.46]:
		_st_cyl(st_metal, Vector3(tx, tow_h + ry_off, tz), 0.81, 0.81, 0.055, c_steel_dk, 14)
	# Stainless access ladder on East side of tower
	for lz_o: float in [-0.22, 0.22]:
		_st_pipe_segment(st_metal, Vector3(tx + 1.06, 0.10, tz + lz_o), Vector3(tx + 1.06, tow_h + 0.65, tz + lz_o), 0.022, c_steel_dk, 5)
	for ri in range(6):
		var rung_y := 0.36 + float(ri) * 0.32
		_st_pipe_segment(st_metal, Vector3(tx + 1.06, rung_y, tz - 0.22), Vector3(tx + 1.06, rung_y, tz + 0.22), 0.016, c_steel, 5)
	# RO Tank Identification Plaque on South tower beam (bottom 512x128 tile v[0.75..1.00])
	_st_box(st_arch, Vector3(tx, 1.24, tz + 0.98), Vector3(1.56, 0.38, 0.05), c_navy)
	_st_sign_panel(st_sign, Vector3(tx, 1.24, tz + 1.015), 0.0, Vector2(1.48, 0.34), Rect2(0.004, 0.754, 0.992, 0.242))

	# --- B. BLUE PVC IRRIGATION PIPES ALONG BED BASES & BRASS SHUTOFF VALVES ---
	# Downcomer shifted East to x = -10.25 (clear of CompostBinCol x=-10.51!), tucked neatly along curbs & bed bases (zero aisle foot-clipping!)
	var pipe_x := -10.25
	_st_pipe_segment(st_arch, Vector3(tx + 0.50, tow_h + 0.20, tz + 0.75), Vector3(pipe_x, tow_h + 0.20, tz + 0.75), 0.042, c_pvc, 6)
	_st_pipe_segment(st_arch, Vector3(pipe_x, tow_h + 0.20, tz + 0.75), Vector3(pipe_x, 0.14, tz + 0.75), 0.042, c_pvc, 6)
	_st_pipe_segment(st_arch, Vector3(pipe_x, 0.14, tz + 0.75), Vector3(pipe_x, 0.14, -0.96), 0.036, c_pvc, 6)
	# East distribution manifold tucked tight along E-W walkway North curb (z = -0.96), broken cleanly across walkways!
	_st_pipe_segment(st_arch, Vector3(pipe_x, 0.14, -0.96), Vector3(-1.12, 0.14, -0.96), 0.034, c_pvc, 6)
	_st_pipe_segment(st_arch, Vector3(1.12, 0.14, -0.96), Vector3(6.65, 0.14, -0.96), 0.034, c_pvc, 6)
	_st_pipe_segment(st_arch, Vector3(8.05, 0.14, -0.96), Vector3(12.80, 0.14, -0.96), 0.034, c_pvc, 6)
	# Zone 1 shadehouse bed-base branches (broken cleanly across Z1_NS center aisle x[6.75..7.95]!)
	_st_pipe_segment(st_arch, Vector3(1.75, 0.14, -2.42), Vector3(6.65, 0.14, -2.42), 0.024, c_pvc, 6)
	_st_pipe_segment(st_arch, Vector3(8.05, 0.14, -2.42), Vector3(12.80, 0.14, -2.42), 0.024, c_pvc, 6)
	_st_pipe_segment(st_arch, Vector3(1.75, 0.14, -4.90), Vector3(6.65, 0.14, -4.90), 0.024, c_pvc, 6)
	_st_pipe_segment(st_arch, Vector3(8.05, 0.14, -4.90), Vector3(12.80, 0.14, -4.90), 0.024, c_pvc, 6)
	# Zone 3 South irrigation branch (along West curb line x = -11.15, broken cleanly across Z3_NS aisle x[-7.65..-6.35]!)
	_st_pipe_segment(st_arch, Vector3(-11.15, 0.14, 1.55), Vector3(-11.15, 0.14, 7.60), 0.028, c_pvc, 6)
	for bz_p: float in [1.62, 4.12, 6.62]:
		_st_pipe_segment(st_arch, Vector3(-11.15, 0.14, bz_p), Vector3(-7.75, 0.14, bz_p), 0.022, c_pvc, 6)
		_st_pipe_segment(st_arch, Vector3(-6.25, 0.14, bz_p), Vector3(-3.05, 0.14, bz_p), 0.022, c_pvc, 6)

	# 4 Gleaming Brass Irrigation Standpipes & Gate Valves (in metallic mesh!)
	var valve_pts: Array[Vector2] = [
		Vector2(pipe_x, -4.60),
		Vector2(-1.60, -0.96),
		Vector2( 1.75, -0.96),
		Vector2(-11.15, 1.62),
	]
	for vp in valve_pts:
		_st_pipe_segment(st_arch, Vector3(vp.x, 0.14, vp.y), Vector3(vp.x, 0.58, vp.y), 0.024, c_pvc, 6)
		_st_cyl(st_metal, Vector3(vp.x, 0.58, vp.y), 0.042, 0.042, 0.07, c_brass, 8)
		_st_cyl(st_metal, Vector3(vp.x, 0.64, vp.y), 0.075, 0.075, 0.022, c_brass, 8)
		_st_pipe_segment(st_metal, Vector3(vp.x, 0.56, vp.y), Vector3(vp.x + 0.12, 0.52, vp.y), 0.016, c_brass, 5)

	# --- C. WOOD/CONCRETE COMPOST BIN, COILED HOSE & 3 GREEN WATERING CANS ---
	# Two-bay wood/concrete organic compost bin at local (-11.40, 0, -2.55)
	var cbx := -11.40
	var cbz := -2.55
	for px_o: float in [-0.82, 0.0, 0.82]:
		for pz_o: float in [-0.52, 0.52]:
			_st_box(st_arch, Vector3(cbx + px_o, 0.45, cbz + pz_o), Vector3(0.12, 0.90, 0.12), c_conc)
	for sy: float in [0.16, 0.40, 0.64, 0.84]:
		_st_box(st_arch, Vector3(cbx, sy, cbz - 0.52), Vector3(1.66, 0.14, 0.05), c_wood)
		_st_box(st_arch, Vector3(cbx - 0.82, sy, cbz), Vector3(0.05, 0.14, 1.06), c_wood)
		_st_box(st_arch, Vector3(cbx + 0.82, sy, cbz), Vector3(0.05, 0.14, 1.06), c_wood)
		_st_box(st_arch, Vector3(cbx, sy, cbz), Vector3(0.05, 0.14, 1.00), c_wood_lt)
	# Dark organic compost mounds inside both bays
	_st_box(st_arch, Vector3(cbx - 0.40, 0.34, cbz), Vector3(0.72, 0.62, 0.90), c_compost)
	_st_box(st_arch, Vector3(cbx + 0.40, 0.28, cbz), Vector3(0.72, 0.50, 0.90), c_compost * 1.15)
	_add_obstacle_collider("CompostBinCol", Vector3(cbx, 0.46, cbz), Vector3(1.78, 0.92, 1.18))

	# Coiled Green Irrigation Hose neatly looped beside the tank valve at local (-9.45, WALKWAY_Y, -5.20)
	var hx := -9.45
	var hz := -5.20
	var coil_segs := 14
	for layer in range(3):
		var cy := WALKWAY_Y + 0.03 + float(layer) * 0.042
		var cr := 0.30 - float(layer) * 0.035
		for cs in range(coil_segs):
			var a0 := (float(cs) / float(coil_segs)) * TAU
			var a1 := (float(cs + 1) / float(coil_segs)) * TAU
			_st_pipe_segment(
				st_arch,
				Vector3(hx + cos(a0) * cr, cy, hz + sin(a0) * cr),
				Vector3(hx + cos(a1) * cr, cy, hz + sin(a1) * cr),
				0.022, c_hose, 5
			)

	# 3 Green Watering Cans (body + arched top handle + angled long spout + metallic watering rose!)
	var can_specs: Array[Array] = [
		[Vector3(-8.55, WALKWAY_Y, -4.15),  0.55], # Beside irrigation station / shed
		[Vector3(-2.35, WALKWAY_Y, -2.05), -0.90], # Zone 4 / Main aisle corner
		[Vector3( 2.35, WALKWAY_Y,  2.10),  2.35], # Zone 2 trellis entrance
	]
	for cs in can_specs:
		var cp: Vector3 = cs[0]
		var cyaw: float = float(cs[1])
		var fwd := Vector3(sin(cyaw), 0.0, cos(cyaw))
		_st_cyl(st_arch, cp + Vector3(0.0, 0.16, 0.0), 0.13, 0.12, 0.32, c_can, 8)
		# Top & back arched handles
		_st_pipe_segment(st_arch, cp + Vector3(0.0, 0.30, 0.0) - fwd * 0.10, cp + Vector3(0.0, 0.38, 0.0), 0.015, c_can, 5)
		_st_pipe_segment(st_arch, cp + Vector3(0.0, 0.38, 0.0), cp + Vector3(0.0, 0.30, 0.0) + fwd * 0.09, 0.015, c_can, 5)
		_st_pipe_segment(st_arch, cp + Vector3(0.0, 0.10, 0.0) - fwd * 0.13, cp + Vector3(0.0, 0.28, 0.0) - fwd * 0.13, 0.015, c_can, 5)
		# Long angled spout + metallic sprinkler rose
		var sp_a := cp + Vector3(0.0, 0.08, 0.0) + fwd * 0.11
		var sp_b := cp + Vector3(0.0, 0.34, 0.0) + fwd * 0.34
		_st_pipe_segment(st_arch, sp_a, sp_b, 0.018, c_can, 6)
		_st_cyl(st_metal, sp_b + fwd * 0.03 + Vector3(0.0, 0.02, 0.0), 0.022, 0.052, 0.06, c_steel, 8, Vector3(0.75, cyaw, 0.0))

	# --- D. TOOL SHED (3.8 x 2.8 m, corrugated green roof, open half-walls, local (-5.55, 0, -5.80) >= 0.30m clear of Emulation Board!) ---
	var shx := -5.55
	var shz := -5.80
	var sh_w := 3.80 # x[-7.45..-3.65]
	var sh_d := 2.80 # z[-7.20..-4.40]
	var floor_y := WALKWAY_Y + 0.02 # 0.08 m
	var half_h := 1.08

	# 4 corner posts + open half-walls on North, West & East (South side WIDE OPEN!)
	for cx_s: float in [-1.85, 1.85]:
		for cz_s: float in [-1.35, 1.35]:
			var ph := 2.92 if cz_s < 0.0 else 2.52
			_st_box(st_metal, Vector3(shx + cx_s, floor_y + ph * 0.5, shz + cz_s), Vector3(0.11, ph, 0.11), c_steel_dk)

	# White half-walls with navy base trim & concrete sill cap (N, W, E walls)
	_st_box(st_arch, Vector3(shx, floor_y + half_h * 0.5, shz - 1.35), Vector3(sh_w, half_h, 0.16), c_white)
	_st_box(st_arch, Vector3(shx, floor_y + 0.14, shz - 1.35), Vector3(sh_w + 0.04, 0.28, 0.19), c_navy)
	_st_box(st_arch, Vector3(shx, floor_y + half_h + 0.03, shz - 1.35), Vector3(sh_w + 0.06, 0.06, 0.22), c_conc)

	for side_x: float in [-1.0, 1.0]:
		var wx := shx + side_x * 1.85
		_st_box(st_arch, Vector3(wx, floor_y + half_h * 0.5, shz), Vector3(0.16, half_h, sh_d), c_white)
		_st_box(st_arch, Vector3(wx, floor_y + 0.14, shz), Vector3(0.19, 0.28, sh_d + 0.04), c_navy)
		_st_box(st_arch, Vector3(wx, floor_y + half_h + 0.03, shz), Vector3(0.22, 0.06, sh_d + 0.06), c_conc)

	# Sloped Green Corrugated Roof (mono-pitch draining cleanly to South front, overhanging +0.42 m!)
	var roof_pitch := 0.142 # High at North (3.08m), lower at South (2.64m)
	_st_box(st_arch, Vector3(shx, floor_y + 2.74, shz), Vector3(sh_w + 0.78, 0.10, sh_d + 0.84), c_roof_g, Vector3(roof_pitch, 0.0, 0.0))
	for ri in range(8):
		var rx := shx + lerpf(-2.10, 2.10, float(ri) / 7.0)
		_st_box(st_arch, Vector3(rx, floor_y + 2.80, shz), Vector3(0.055, 0.05, sh_d + 0.80), c_roof_g_dk, Vector3(roof_pitch, 0.0, 0.0))
	# Colliders on N, W, E shed walls + interior storage zone
	_add_obstacle_collider("ToolShedNorthCol", Vector3(shx, 1.40, shz - 1.35), Vector3(sh_w + 0.16, 2.80, 0.24))
	_add_obstacle_collider("ToolShedWestCol",  Vector3(shx - 1.85, 1.40, shz), Vector3(0.24, 2.80, sh_d + 0.10))
	_add_obstacle_collider("ToolShedEastCol",  Vector3(shx + 1.85, 1.40, shz), Vector3(0.24, 2.80, sh_d + 0.10))

	# Hoe & Shovel Tool Rack along North interior wall (z = -7.02)
	_st_box(st_arch, Vector3(shx - 0.55, floor_y + 0.95, shz - 1.18), Vector3(1.85, 0.08, 0.14), c_wood)
	_st_box(st_arch, Vector3(shx - 0.55, floor_y + 0.35, shz - 1.18), Vector3(1.85, 0.08, 0.14), c_wood)
	for ti in range(6):
		var tx_t := shx - 1.30 + float(ti) * 0.30
		_st_pipe_segment(st_arch, Vector3(tx_t, floor_y + 0.06, shz - 1.10), Vector3(tx_t, floor_y + 1.54, shz - 1.22), 0.018, c_wood_lt, 5)
		if ti < 3:
			# Hoe blade (angled steel blade at bottom)
			_st_box(st_metal, Vector3(tx_t, floor_y + 0.10, shz - 1.00), Vector3(0.18, 0.14, 0.025), c_steel_dk, Vector3(0.42, 0.0, 0.0))
		else:
			# Shovel / spade scoop blade
			_st_box(st_metal, Vector3(tx_t, floor_y + 0.14, shz - 1.10), Vector3(0.19, 0.24, 0.025), c_steel)

	# 4 Plastic Harvest Crates overflowing with fresh greens neatly placed inside/front-East of shed
	var crate_specs: Array[Array] = [
		[Vector3(shx + 1.15, floor_y, shz - 0.55), c_crate_b, 0.15],
		[Vector3(shx + 1.15, floor_y, shz + 0.25), c_crate_g, -0.10],
		[Vector3(shx + 0.35, floor_y, shz + 0.28), c_crate_b, 0.22],
		[Vector3(shx + 1.15, floor_y + 0.34, shz - 0.55), c_crate_g, -0.05], # Stacked 4th crate!
	]
	for cr in crate_specs:
		var cp: Vector3 = cr[0]
		var cc: Color = cr[1]
		var cyaw: float = float(cr[2])
		_st_box(st_arch, cp + Vector3(0.0, 0.16, 0.0), Vector3(0.62, 0.32, 0.44), cc, Vector3(0.0, cyaw, 0.0))
		_st_box(st_arch, cp + Vector3(0.0, 0.33, 0.0), Vector3(0.66, 0.04, 0.48), cc * 0.85, Vector3(0.0, cyaw, 0.0))
		# Overflowing fresh leafy green harvest mound inside crate
		_st_ellipsoid_vc(st_arch, cp + Vector3(-0.10, 0.35, 0.0), Vector3(0.20, 0.12, 0.17), c_greens, 6, 3)
		_st_ellipsoid_vc(st_arch, cp + Vector3( 0.12, 0.37, 0.03), Vector3(0.19, 0.13, 0.16), c_greens_lt, 6, 3)
		_st_ellipsoid_vc(st_arch, cp + Vector3( 0.00, 0.39, -0.05), Vector3(0.16, 0.11, 0.15), c_greens, 6, 3)
	_add_obstacle_collider("ToolShedCratesCol", Vector3(shx + 0.80, floor_y + 0.35, shz - 0.10), Vector3(1.52, 0.72, 1.38))

	# --- E. CRISP 512x256 EMULATION BOARD beside Tool Shed SE corner at local (-2.18, 0, -4.60) ---
	# Facing South (+Z) toward Main N-S & E-W walkways, strictly >= 0.30m clear of Tool Shed roof/wall & >= 1.50m clear of NPC Spot #2!
	var ebx := -2.18
	var ebz := -4.60
	for sx: float in [-0.86, 0.86]:
		_st_box(st_arch, Vector3(ebx + sx, 0.12, ebz), Vector3(0.22, 0.24, 0.22), c_conc)
		_st_box(st_arch, Vector3(ebx + sx, 1.15, ebz), Vector3(0.09, 2.06, 0.09), c_red)
	_st_box(st_arch, Vector3(ebx, 1.62, ebz), Vector3(1.88, 1.04, 0.08), c_red)
	_st_box(st_arch, Vector3(ebx, 2.16, ebz), Vector3(1.96, 0.055, 0.12), c_gold)
	_st_box(st_arch, Vector3(ebx, 1.08, ebz), Vector3(1.96, 0.055, 0.12), c_gold)
	# Small green rain awning protecting the emulation board
	_st_box(st_arch, Vector3(ebx, 2.27, ebz + 0.06), Vector3(2.08, 0.07, 0.60), c_roof_g, Vector3(0.18, 0.0, 0.0))
	# Crisp 512x256 Emulation Board face (middle half of 512x512 atlas: v[0.25..0.75]!)
	var uv_board := Rect2(0.004, 0.254, 0.992, 0.492)
	_st_sign_panel(st_sign, Vector3(ebx, 1.62, ebz + 0.052), 0.0, Vector2(1.78, 0.96), uv_board)
	_add_obstacle_collider("EmulationBoardCol", Vector3(ebx, 1.15, ebz), Vector3(1.98, 2.30, 0.36))


# ==============================================================================
# 7. PROCEDURAL TEXTURES (CACHED 128x128 ALPHA_SCISSOR WEAVES & 512x512 SIGN ATLAS)
# ==============================================================================

func _build_shade_mesh_texture() -> ImageTexture:
	# 128x128 seamless green-black agricultural shade cloth (75% HDPE weave, ALPHA_SCISSOR safe at all mip levels!)
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var c_warp := Color(0.08, 0.22, 0.11, 1.0)
	var c_weft := Color(0.06, 0.18, 0.09, 1.0)
	var c_hi := Color(0.12, 0.28, 0.14, 1.0)
	var c_open := Color(0.05, 0.14, 0.07, 0.0)
	for y in range(128):
		var cy := y & 7 # 8px weave cell
		for x in range(128):
			var cx := x & 7
			var in_warp := (cx < 4)
			var in_weft := (cy < 4)
			if in_warp and in_weft:
				# Crisp over-under weave highlight
				var alt := (((x >> 3) + (y >> 3)) & 1) == 0
				img.set_pixel(x, y, c_hi if alt else c_warp)
			elif in_warp:
				img.set_pixel(x, y, c_warp)
			elif in_weft:
				img.set_pixel(x, y, c_weft)
			else:
				img.set_pixel(x, y, c_open)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_b40_wire_texture() -> ImageTexture:
	# 128x128 seamless galvanized B40 diagonal diamond chain-link wire mesh (ALPHA_SCISSOR!)
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var c_wire := Color(0.76, 0.80, 0.83, 1.0)
	var c_wire_hi := Color(0.88, 0.91, 0.94, 1.0)
	var c_open := Color(0.68, 0.72, 0.75, 0.0)
	for y in range(128):
		var cy := y & 15 # 16px diamond cell
		for x in range(128):
			var cx := x & 15
			var d1 := mini(absi(cx - cy), 16 - absi(cx - cy))
			var s2 := (cx + cy) & 15
			var d2 := mini(s2, 16 - s2)
			if d1 <= 2 or d2 <= 2:
				img.set_pixel(x, y, c_wire_hi if (d1 == 0 and d2 == 0) else c_wire)
			else:
				img.set_pixel(x, y, c_open)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_signage_atlas_texture() -> ImageTexture:
	# Supersampled 1024x1024 -> Lanczos 2x downscale to 512x512 (~1 MB VRAM, mipmapped, razor-sharp Vietnamese text!)
	# - Top strip    Y[0..256]    -> effective 512x128: South Main Gate Sign
	# - Middle block Y[256..768]  -> effective 512x256: Tool Shed Emulation Board
	# - Bottom strip Y[768..1024] -> effective 512x128: RO Irrigation Tower Plaque
	var img := Image.create(1024, 1024, false, Image.FORMAT_RGBA8)

	var c_green := Color(0.08, 0.36, 0.19, 1.0)
	var c_green_dk := Color(0.05, 0.24, 0.13, 1.0)
	var c_red := Color(0.72, 0.10, 0.10, 1.0)
	var c_red_dk := Color(0.52, 0.07, 0.08, 1.0)
	var c_navy := Color(0.08, 0.22, 0.40, 1.0)
	var c_navy_dk := Color(0.05, 0.15, 0.28, 1.0)
	var c_gold := Color(0.98, 0.85, 0.18, 1.0)
	var c_cream := Color(0.98, 0.96, 0.88, 1.0)
	var c_white := Color(0.97, 0.98, 0.97, 1.0)
	var c_dark := Color(0.10, 0.16, 0.12, 1.0)

	# 1. SOUTH MAIN GATE SIGN (0..1024, 0..256 -> 512x128)
	img.fill_rect(Rect2i(0, 0, 1024, 256), c_green)
	img.fill_rect(Rect2i(0, 0, 1024, 14), c_green_dk)
	img.fill_rect(Rect2i(0, 242, 1024, 14), c_green_dk)
	img.fill_rect(Rect2i(14, 16, 996, 6), c_gold)
	img.fill_rect(Rect2i(14, 234, 996, 6), c_gold)
	img.fill_rect(Rect2i(14, 16, 6, 224), c_gold)
	img.fill_rect(Rect2i(1004, 16, 6, 224), c_gold)
	TruongSaIsland._lm_fill_star5(img, 56.0, 128.0, 24.0, 10.0, c_gold)
	TruongSaIsland._lm_fill_star5(img, 968.0, 128.0, 24.0, 10.0, c_gold)
	OilGasHQExterior._px_draw_text_fit(img, "KHU TĂNG GIA SẢN XUẤT · XANH HÓA TRƯỜNG SA", 512.0, 62.0, 840.0, 22.0, 56.0, 5.0, 5.4, c_gold)
	img.fill_rect(Rect2i(180, 146, 664, 4), c_gold)
	OilGasHQExterior._px_draw_text_fit(img, "QUÂN DÂN THỊ TRẤN TRƯỜNG SA · TỰ TÚC RAU XANH", 512.0, 168.0, 780.0, 15.0, 34.0, 3.6, 3.6, c_cream)

	# 2. TOOL SHED EMULATION BOARD (0..1024, 256..768 -> 512x256)
	img.fill_rect(Rect2i(0, 256, 1024, 512), c_cream)
	img.fill_rect(Rect2i(0, 256, 1024, 18), c_red_dk)
	img.fill_rect(Rect2i(0, 750, 1024, 18), c_red_dk)
	img.fill_rect(Rect2i(0, 256, 18, 512), c_red_dk)
	img.fill_rect(Rect2i(1006, 256, 18, 512), c_red_dk)
	# Top red-gold emulation header banner
	img.fill_rect(Rect2i(22, 278, 980, 118), c_red)
	img.fill_rect(Rect2i(28, 284, 968, 5), c_gold)
	img.fill_rect(Rect2i(28, 386, 968, 5), c_gold)
	TruongSaIsland._lm_fill_star5(img, 72.0, 337.0, 24.0, 10.0, c_gold)
	TruongSaIsland._lm_fill_star5(img, 952.0, 337.0, 24.0, 10.0, c_gold)
	OilGasHQExterior._px_draw_text_fit(img, "BẢNG THI ĐUA TĂNG GIA SẢN XUẤT", 512.0, 316.0, 800.0, 22.0, 50.0, 5.0, 5.2, c_gold)
	# Exact required primary target line in big crisp green/red lettering
	img.fill_rect(Rect2i(36, 414, 952, 110), c_green)
	img.fill_rect(Rect2i(42, 420, 940, 4), c_gold)
	img.fill_rect(Rect2i(42, 514, 940, 4), c_gold)
	OilGasHQExterior._px_draw_text_fit(img, "CHỈ TIÊU TĂNG GIA: 15 KG RAU XANH / NGƯỜI / THÁNG", 512.0, 444.0, 916.0, 20.0, 50.0, 4.4, 5.0, c_white)
	# Two clean info rows below
	img.fill_rect(Rect2i(44, 548, 936, 4), c_green)
	OilGasHQExterior._px_draw_text_fit(img, "NHÀ LƯỚI CHẮN GIÓ MUỐI · GIÀN BẦU MƯỚP · 6 LUỐNG RAU", 512.0, 574.0, 910.0, 16.5, 40.0, 3.8, 4.0, c_dark)
	img.fill_rect(Rect2i(44, 636, 936, 3), c_green)
	OilGasHQExterior._px_draw_text_fit(img, "TƯỚI TIÊU RO 2000 LÍT · CHUỐI LÙN · ĐU ĐỦ CHỊU GIÓ", 512.0, 662.0, 910.0, 16.5, 40.0, 3.8, 4.0, c_red)

	# 3. RO IRRIGATION TOWER PLAQUE (0..1024, 768..1024 -> 512x128)
	img.fill_rect(Rect2i(0, 768, 1024, 256), c_navy)
	img.fill_rect(Rect2i(0, 768, 1024, 14), c_navy_dk)
	img.fill_rect(Rect2i(0, 1010, 1024, 14), c_navy_dk)
	img.fill_rect(Rect2i(14, 784, 996, 5), c_gold)
	img.fill_rect(Rect2i(14, 1003, 996, 5), c_gold)
	OilGasHQExterior._px_draw_text_fit(img, "TRẠM TƯỚI TIÊU RO · 2000 LÍT", 512.0, 814.0, 900.0, 24.0, 58.0, 5.6, 5.8, c_white)
	OilGasHQExterior._px_draw_text_fit(img, "TIẾT KIỆM NƯỚC NGỌT · XANH HÓA ĐẢO TRƯỜNG SA", 512.0, 926.0, 880.0, 16.0, 38.0, 3.8, 3.8, c_gold)

	img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _commit_static_garden_meshes(
	st_arch: SurfaceTool,
	st_metal: SurfaceTool,
	st_shade: SurfaceTool,
	st_wire: SurfaceTool,
	st_sign: SurfaceTool
) -> void:
	# 1. GardenArchitectureMesh (1 DC, matte PBR vertex-colored, cast_shadow = ON)
	var mat_arch := StandardMaterial3D.new()
	mat_arch.vertex_color_use_as_albedo = true
	mat_arch.albedo_color = Color.WHITE
	mat_arch.roughness = 0.86
	mat_arch.metallic = 0.0
	mat_arch.metallic_specular = 0.18
	var m_arch := st_arch.commit()
	m_arch.surface_set_material(0, mat_arch)
	var mi_arch := MeshInstance3D.new()
	mi_arch.name = "GardenArchitectureMesh"
	mi_arch.mesh = m_arch
	mi_arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi_arch.set_meta("no_batch", true)
	add_child(mi_arch)

	# 2. GardenMetalFixturesMesh (1 DC, satin stainless/galvanized/brass PBR, cast_shadow = ON)
	var mat_metal := StandardMaterial3D.new()
	mat_metal.vertex_color_use_as_albedo = true
	mat_metal.albedo_color = Color.WHITE
	mat_metal.roughness = 0.30
	mat_metal.metallic = 0.68
	mat_metal.metallic_specular = 0.45
	var m_metal := st_metal.commit()
	m_metal.surface_set_material(0, mat_metal)
	var mi_metal := MeshInstance3D.new()
	mi_metal.name = "GardenMetalFixturesMesh"
	mi_metal.mesh = m_metal
	mi_metal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi_metal.set_meta("no_batch", true)
	add_child(mi_metal)

	# 3. ShadehouseMesh (1 DC, ALPHA_SCISSOR 0.45 cached 128x128 woven mesh, cast_shadow = OFF, NEVER alpha blend!)
	_shade_mesh_tex = _build_shade_mesh_texture()
	var mat_shade := StandardMaterial3D.new()
	mat_shade.albedo_color = Color.WHITE
	mat_shade.albedo_texture = _shade_mesh_tex
	mat_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_shade.alpha_scissor_threshold = 0.45
	mat_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_shade.roughness = 0.88
	mat_shade.metallic = 0.0
	mat_shade.metallic_specular = 0.14
	mat_shade.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var m_shade := st_shade.commit()
	m_shade.surface_set_material(0, mat_shade)
	var mi_shade := MeshInstance3D.new()
	mi_shade.name = "ShadehouseMesh"
	mi_shade.mesh = m_shade
	mi_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_shade.set_meta("no_batch", true)
	add_child(mi_shade)

	# 4. PerimeterB40FenceMesh (1 DC, ALPHA_SCISSOR cached 128x128 B40 diamond chain-link wire, cast_shadow = OFF)
	_b40_wire_tex = _build_b40_wire_texture()
	var mat_wire := StandardMaterial3D.new()
	mat_wire.albedo_color = Color.WHITE
	mat_wire.albedo_texture = _b40_wire_tex
	mat_wire.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_wire.alpha_scissor_threshold = 0.24
	mat_wire.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_wire.roughness = 0.46
	mat_wire.metallic = 0.55
	mat_wire.metallic_specular = 0.38
	mat_wire.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var m_wire := st_wire.commit()
	m_wire.surface_set_material(0, mat_wire)
	var mi_wire := MeshInstance3D.new()
	mi_wire.name = "PerimeterB40FenceMesh"
	mi_wire.mesh = m_wire
	mi_wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_wire.visibility_range_end = 185.0
	mi_wire.visibility_range_end_margin = 16.0
	mi_wire.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi_wire.set_meta("no_batch", true)
	add_child(mi_wire)

	# 5. GardenSignboardsMesh (1 DC, 512x512 Lanczos Vietnamese signage atlas, cast_shadow = OFF)
	_sign_atlas_tex = _build_signage_atlas_texture()
	var mat_sign := StandardMaterial3D.new()
	mat_sign.albedo_color = Color(0.96, 0.96, 0.95)
	mat_sign.albedo_texture = _sign_atlas_tex
	mat_sign.roughness = 0.74
	mat_sign.metallic = 0.0
	mat_sign.metallic_specular = 0.20
	mat_sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var m_sign := st_sign.commit()
	m_sign.surface_set_material(0, mat_sign)
	var mi_sign := MeshInstance3D.new()
	mi_sign.name = "GardenSignboardsMesh"
	mi_sign.mesh = m_sign
	mi_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_sign.visibility_range_end = 185.0
	mi_sign.visibility_range_end_margin = 16.0
	mi_sign.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi_sign.set_meta("no_batch", true)
	add_child(mi_sign)


# ==============================================================================
# 8. BOTANICAL MULTIMESH LAYERS (7 MULTIMESH DCs, ALL cast_shadow = OFF, WIND SHADER!)
# ==============================================================================

func _make_garden_wind_mat(
	base_col: Color,
	under_col: Color,
	sway_amp: float,
	sway_freq: float,
	rough: float = 0.74,
	under_amt: float = 0.24,
	tex_name: String = "",
	alpha_scissor: float = 0.44,
	pin_bottom_uv: bool = true
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/foliage_wind.gdshader") as Shader
	mat.set_shader_parameter("u_base_color", base_col)
	mat.set_shader_parameter("u_under_bounce_color", under_col)
	mat.set_shader_parameter("u_under_bounce_amount", under_amt)
	mat.set_shader_parameter("u_sway_amp", sway_amp)
	mat.set_shader_parameter("u_sway_freq", sway_freq)
	if GameState != null:
		mat.set_shader_parameter("u_wind_dir", GameState.wind_dir_xz)
	if OceanPhysics != null:
		mat.set_shader_parameter("u_foliage_phase", OceanPhysics.foliage_phase)
		mat.set_shader_parameter("u_foliage_flutter_phase", OceanPhysics.foliage_flutter_phase)
	mat.set_shader_parameter("u_roughness", rough)
	mat.set_shader_parameter("u_alpha_scissor", alpha_scissor)
	mat.set_shader_parameter("u_pin_bottom_uv", pin_bottom_uv)
	if not tex_name.is_empty():
		var tex := FloraMultiMesh.load_foliage_tex(tex_name)
		if tex != null:
			mat.set_shader_parameter("u_albedo_tex", tex)
			mat.set_shader_parameter("u_use_texture", true)
	_wind_materials.append(mat)
	return mat


static func _append_cupped_leaf_petal(
	st: SurfaceTool,
	yaw: float,
	tilt_out: float,
	len_m: float,
	wid_m: float,
	base_y: float,
	cup_depth: float
) -> void:
	# 3-segment sculpted broad organic vegetable leaf fanning outward from crown base (UV.y=1.0 pinned at root -> 0.0 tip!)
	var dir := Vector3(cos(yaw), 0.0, sin(yaw))
	var side := Vector3(-dir.z, 0.0, dir.x)
	var p_base := Vector3(0.0, base_y, 0.0)
	var p_mid_c := p_base + dir * (len_m * 0.55) + Vector3(0.0, len_m * tilt_out * 0.65, 0.0)
	var p_mid_l := p_mid_c - side * (wid_m * 0.5) + Vector3(0.0, cup_depth, 0.0)
	var p_mid_r := p_mid_c + side * (wid_m * 0.5) + Vector3(0.0, cup_depth, 0.0)
	var p_tip := p_base + dir * len_m + Vector3(0.0, len_m * tilt_out * 0.85 - cup_depth * 0.35, 0.0)

	var n_up := (Vector3.UP * 0.82 + dir * 0.36).normalized()
	var n_l := (Vector3.UP * 0.78 - side * 0.36 + dir * 0.28).normalized()
	var n_r := (Vector3.UP * 0.78 + side * 0.36 + dir * 0.28).normalized()

	# Base -> Mid-left -> Mid-center, Base -> Mid-center -> Mid-right
	st.set_normal(n_up); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(p_base)
	st.set_normal(n_l);  st.set_uv(Vector2(0.0, 0.45)); st.add_vertex(p_mid_l)
	st.set_normal(n_up); st.set_uv(Vector2(0.5, 0.45)); st.add_vertex(p_mid_c)

	st.set_normal(n_up); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(p_base)
	st.set_normal(n_up); st.set_uv(Vector2(0.5, 0.45)); st.add_vertex(p_mid_c)
	st.set_normal(n_r);  st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(p_mid_r)

	# Mid-left -> Tip -> Mid-center, Mid-center -> Tip -> Mid-right
	st.set_normal(n_l);  st.set_uv(Vector2(0.0, 0.45)); st.add_vertex(p_mid_l)
	st.set_normal(n_up); st.set_uv(Vector2(0.5, 0.0));  st.add_vertex(p_tip)
	st.set_normal(n_up); st.set_uv(Vector2(0.5, 0.45)); st.add_vertex(p_mid_c)

	st.set_normal(n_up); st.set_uv(Vector2(0.5, 0.45)); st.add_vertex(p_mid_c)
	st.set_normal(n_up); st.set_uv(Vector2(0.5, 0.0));  st.add_vertex(p_tip)
	st.set_normal(n_r);  st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(p_mid_r)


static func _build_leafy_rosette_mesh() -> ArrayMesh:
	# Multi-tiered 3D vegetable rosette (10 cupped leaves in 2 tiers: outer spreading + inner upright crown — ZERO box blobs!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a := (float(i) / 6.0) * TAU
		_append_cupped_leaf_petal(st, a, 0.46, 0.21, 0.16, 0.01, 0.042)
	for i in range(4):
		var a := (float(i) / 4.0) * TAU + 0.40
		_append_cupped_leaf_petal(st, a, 0.92, 0.15, 0.13, 0.03, 0.036)
	return st.commit()


static func _build_vine_cluster_mesh() -> ArrayMesh:
	# Multi-cluster 3D curved alpha-cutout vine foliage spray (6 crossed domed bang_vuong_leaf.png cards)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(0.0, -0.35, 0.0)
	FloraMultiMesh._append_curved_card(st, Vector3( 0.00,  0.04,  0.00), Vector3.RIGHT, Vector3.FORWARD, 1.18, 1.12, 0.18, norm_origin, 0.75)
	FloraMultiMesh._append_curved_card(st, Vector3( 0.34, -0.04,  0.22), Vector3(0.707, 0.0, 0.707), Vector3(-0.32, 0.82, 0.46).normalized(), 0.96, 0.92, 0.16, norm_origin, 0.75)
	FloraMultiMesh._append_curved_card(st, Vector3(-0.32, -0.05, -0.24), Vector3(0.707, 0.0, -0.707), Vector3(0.32, 0.80, 0.50).normalized(), 0.94, 0.90, 0.16, norm_origin, 0.75)
	FloraMultiMesh._append_curved_card(st, Vector3(-0.26,  0.06,  0.28), Vector3(0.92, 0.0, 0.39), Vector3(0.0, 0.76, -0.65).normalized(), 0.88, 0.84, 0.15, norm_origin, 0.75)
	FloraMultiMesh._append_curved_card(st, Vector3( 0.24,  0.05, -0.28), Vector3(0.92, 0.0, -0.39), Vector3(0.0, 0.76,  0.65).normalized(), 0.88, 0.84, 0.15, norm_origin, 0.75)
	return st.commit()


static func _build_upright_herb_tuft_mesh() -> ArrayMesh:
	# 7 narrow upright tapered tubular scallion/herb blades fanning subtly outward (UV.y=1.0 pinned at soil -> 0.0 tip!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(7):
		var a := (float(i) / 7.0) * TAU + (0.25 if i % 2 == 1 else 0.0)
		var out := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-out.z, 0.0, out.x)
		var r_base := 0.018 if i == 0 else 0.042
		var h := 0.30 if (i % 2 == 0) else 0.24
		var lean := 0.035 if i == 0 else 0.095
		var w_b := 0.024
		var p_bl := out * r_base - side * w_b
		var p_br := out * r_base + side * w_b
		var p_mid_l := out * (r_base + lean * 0.45) - side * (w_b * 0.70) + Vector3(0.0, h * 0.52, 0.0)
		var p_mid_r := out * (r_base + lean * 0.45) + side * (w_b * 0.70) + Vector3(0.0, h * 0.52, 0.0)
		var p_tip := out * (r_base + lean) + Vector3(0.0, h, 0.0)
		var n := (Vector3.UP * 0.72 + out * 0.68).normalized()

		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0));  st.add_vertex(p_bl)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.45)); st.add_vertex(p_mid_l)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(p_mid_r)

		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0));  st.add_vertex(p_bl)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(p_mid_r)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0));  st.add_vertex(p_br)

		st.set_normal(n); st.set_uv(Vector2(0.0, 0.45)); st.add_vertex(p_mid_l)
		st.set_normal(n); st.set_uv(Vector2(0.5, 0.0));  st.add_vertex(p_tip)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(p_mid_r)
	return st.commit()


static func _build_hanging_gourd_mesh() -> ArrayMesh:
	# Authentic lathe-profile hanging Vietnamese bottle gourd / loofah (local Y=0.08 stem anchor -> Y=-0.34 fruit tip!)
	# UV.y=1.0 at top stem anchor (pinned rigidly to trellis!) -> UV.y=0.0 at bottom tip (gentle breeze pendulum sway!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 8
	var profile: Array[Vector2] = [
		Vector2(0.012,  0.08), # Stem attached to trellis
		Vector2(0.014,  0.01),
		Vector2(0.044, -0.04), # Neck shoulder
		Vector2(0.056, -0.10), # Mid neck
		Vector2(0.088, -0.18), # Plump lower belly
		Vector2(0.094, -0.25),
		Vector2(0.068, -0.31),
		Vector2(0.008, -0.35), # Blossom end tip
	]
	var n_rings := profile.size()
	for ri in range(n_rings - 1):
		var r0 := profile[ri].x
		var y0 := profile[ri].y
		var r1 := profile[ri + 1].x
		var y1 := profile[ri + 1].y
		var v0 := 1.0 - float(ri) / float(n_rings - 1)
		var v1 := 1.0 - float(ri + 1) / float(n_rings - 1)
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var u0 := float(si) / float(segs)
			var u1 := float(si + 1) / float(segs)
			var p00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p10 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p01 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var n00 := Vector3(cos(a0), 0.15, sin(a0)).normalized()
			var n10 := Vector3(cos(a1), 0.15, sin(a1)).normalized()
			var n01 := Vector3(cos(a0), -0.15, sin(a0)).normalized()
			var n11 := Vector3(cos(a1), -0.15, sin(a1)).normalized()

			st.set_normal(n10); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_normal(n00); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(n01); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)

			st.set_normal(n10); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_normal(n01); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_normal(n11); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
	return st.commit()


static func _build_fruit_cluster_mesh() -> ArrayMesh:
	# Cluster of 4 plump sculpted tomatoes / chilis (clean matte-glossy fruit silhouette!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offs: Array[Vector3] = [
		Vector3( 0.00,  0.04,  0.00),
		Vector3( 0.06, -0.02,  0.04),
		Vector3(-0.06, -0.03,  0.03),
		Vector3( 0.01, -0.07, -0.05),
	]
	for off in offs:
		_st_ellipsoid_vc(st, off, Vector3(0.052, 0.048, 0.052), Color.WHITE, 6, 3)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.42
	mat.metallic = 0.0
	mat.metallic_specular = 0.34
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


static func _build_bamboo_stake_mesh() -> ArrayMesh:
	# Segmented 1.0 m bamboo pole with natural internode ring bulges (scaled per instance!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tan := Color(0.76, 0.68, 0.44)
	var c_node := Color(0.62, 0.54, 0.34)
	_st_cyl(st, Vector3.ZERO, 0.024, 0.020, 1.0, c_tan, 6)
	for ny: float in [-0.28, 0.02, 0.30]:
		_st_cyl(st, Vector3(0.0, ny, 0.0), 0.028, 0.028, 0.032, c_node, 6)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.80
	mat.metallic = 0.0
	mat.metallic_specular = 0.18
	var m := st.commit()
	m.surface_set_material(0, mat)
	return m


static func _build_dwarf_banana_fronds_mesh() -> ArrayMesh:
	# 8 lush broad arched tropical banana / papaya fronds in 2 tiers (V-creased paddle blades, UV.y=1.0 at stem -> 0.0 tip!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(0.0, -0.6, 0.0)
	for tier in range(2):
		var count := 3 if tier == 0 else 5
		for fi in range(count):
			var ang := (float(fi) / float(count)) * TAU + (0.52 if tier == 0 else 0.0)
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var side := Vector3(-dir.z, 0.0, dir.x)
			var f_len := 1.15 if tier == 0 else 1.48
			var f_w := 0.52 if tier == 0 else 0.62
			var rise := 0.72 if tier == 0 else 0.38
			var drop := -0.06 if tier == 0 else -0.58
			var segs := 5

			var grid_p: Array[Vector3] = []
			var grid_uv: Array[Vector2] = []
			var grid_n: Array[Vector3] = []
			for si in range(segs + 1):
				var t := float(si) / float(segs)
				var arch_y := sin(t * PI * 0.75) * rise + pow(t, 2.2) * drop
				var c_pt := dir * (t * f_len) + Vector3(0.0, arch_y, 0.0)
				# Broad oval paddle taper: narrow petiole at t=0, full broad blade mid, pointed tip at t=1
				var width_env := sin(clampf(t, 0.05, 1.0) * PI)
				var hw := f_w * 0.5 * maxf(0.10, width_env)
				var v_dip := -0.055 * width_env
				var v_uv := 1.0 - t

				var p_l := c_pt - side * hw + Vector3(0.0, v_dip, 0.0)
				var p_m := c_pt + Vector3(0.0, 0.03 * width_env, 0.0)
				var p_r := c_pt + side * hw + Vector3(0.0, v_dip, 0.0)
				grid_p.append(p_l); grid_p.append(p_m); grid_p.append(p_r)
				grid_uv.append(Vector2(0.0, v_uv)); grid_uv.append(Vector2(0.5, v_uv)); grid_uv.append(Vector2(1.0, v_uv))
				grid_n.append((p_l - norm_origin + Vector3(0.0, 0.8, 0.0)).normalized())
				grid_n.append((p_m - norm_origin + Vector3(0.0, 1.1, 0.0)).normalized())
				grid_n.append((p_r - norm_origin + Vector3(0.0, 0.8, 0.0)).normalized())

			for si in range(segs):
				var r0 := si * 3
				var r1 := (si + 1) * 3
				for col in range(2):
					var i00 := r0 + col
					var i10 := r0 + col + 1
					var i01 := r1 + col
					var i11 := r1 + col + 1
					for idx in [i00, i01, i11, i00, i11, i10]:
						st.set_normal(grid_n[idx])
						st.set_uv(grid_uv[idx])
						st.add_vertex(grid_p[idx])
	return st.commit()


func _finalize_botanical_multimeshes() -> void:
	# 1. LeafyGreensRosettesMM (Zone 1 cabbage/lettuce/bokchoy/spinach + seedlings + Zone 3 spinach) -> 1 DC
	var leafy_mesh := _build_leafy_rosette_mesh()
	leafy_mesh.surface_set_material(0, _make_garden_wind_mat(
		Color(0.28, 0.62, 0.24),
		Color(0.42, 0.72, 0.30),
		0.035, 1.85, 0.72, 0.26, "", 0.45, true
	))
	var mm_leafy := WorldBuilderUtils.create_multimesh(self, "LeafyGreensRosettesMM", leafy_mesh, _leafy_xf, false, 145.0, _leafy_col)
	mm_leafy.set_meta("no_batch", true)

	# 2. TrellisVinesAndCropFoliageMM (Zone 2 overhead & climbing vines + Zone 3 tomato/chili foliage) -> 1 DC
	var vine_mesh := _build_vine_cluster_mesh()
	vine_mesh.surface_set_material(0, _make_garden_wind_mat(
		Color(0.92, 0.98, 0.88),
		Color(0.32, 0.62, 0.26),
		0.055, 1.60, 0.74, 0.22, "bang_vuong_leaf.png", 0.44, false
	))
	var mm_vine := WorldBuilderUtils.create_multimesh(self, "TrellisVinesAndCropFoliageMM", vine_mesh, _vine_xf, false, 185.0, _vine_col)
	mm_vine.set_meta("no_batch", true)

	# 3. UprightHerbsAndScallionsMM (Zone 3 scallions & herbs) -> 1 DC
	var herb_mesh := _build_upright_herb_tuft_mesh()
	herb_mesh.surface_set_material(0, _make_garden_wind_mat(
		Color(0.26, 0.60, 0.24),
		Color(0.40, 0.70, 0.30),
		0.048, 2.20, 0.76, 0.24, "", 0.45, true
	))
	var mm_herb := WorldBuilderUtils.create_multimesh(self, "UprightHerbsAndScallionsMM", herb_mesh, _herb_xf, false, 130.0, _herb_col)
	mm_herb.set_meta("no_batch", true)

	# 4. HangingGourdsMM (24 hanging 3D bottle gourds & loofahs swaying gently beneath trellis) -> 1 DC
	var gourd_mesh := _build_hanging_gourd_mesh()
	gourd_mesh.surface_set_material(0, _make_garden_wind_mat(
		Color(0.96, 0.98, 0.92),
		Color(0.68, 0.84, 0.44),
		0.028, 1.45, 0.58, 0.20, "", 0.45, true
	))
	var mm_gourd := WorldBuilderUtils.create_multimesh(self, "HangingGourdsMM", gourd_mesh, _gourd_xf, false, 145.0, _gourd_col)
	mm_gourd.set_meta("no_batch", true)

	# 5. TomatoChiliFruitsMM (bright red tomato & orange chili clusters) -> 1 DC
	var fruit_mesh := _build_fruit_cluster_mesh()
	var mm_fruit := WorldBuilderUtils.create_multimesh(self, "TomatoChiliFruitsMM", fruit_mesh, _fruit_xf, false, 115.0, _fruit_col)
	mm_fruit.set_meta("no_batch", true)

	# 6. BambooStakesMM (Zone 3 A-frame tomato/chili bamboo stakes & Zone 2 climbing poles) -> 1 DC
	var stake_mesh := _build_bamboo_stake_mesh()
	var mm_stake := WorldBuilderUtils.create_multimesh(self, "BambooStakesMM", stake_mesh, _stake_xf, false, 155.0, _stake_col)
	mm_stake.set_meta("no_batch", true)

	# 7. DwarfBananaFrondsMM (Zone 3 4 dwarf banana & papaya broad arched fronds swaying in sea breeze) -> 1 DC
	var banana_mesh := _build_dwarf_banana_fronds_mesh()
	banana_mesh.surface_set_material(0, _make_garden_wind_mat(
		Color(0.28, 0.60, 0.22),
		Color(0.46, 0.74, 0.28),
		0.095, 1.70, 0.72, 0.26, "", 0.45, true
	))
	var mm_banana := WorldBuilderUtils.create_multimesh(self, "DwarfBananaFrondsMM", banana_mesh, _banana_frond_xf, false, 210.0, _banana_frond_col)
	mm_banana.set_meta("no_batch", true)

	_crop_counts = {
		"leafy_rosettes": _leafy_xf.size(),
		"vine_clusters": _vine_xf.size(),
		"herb_tufts": _herb_xf.size(),
		"hanging_gourds": _gourd_xf.size(),
		"tomato_chili_clusters": _fruit_xf.size(),
		"bamboo_stakes": _stake_xf.size(),
		"dwarf_fruit_crowns": _banana_frond_xf.size(),
	}
