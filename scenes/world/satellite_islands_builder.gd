extends RefCounted
class_name SatelliteIslandsBuilder

## V2.0 Phase 3 — Upgraded Satellite Island Terrain & Architecture Builder
## Builds organic multi-ring splatted island terrain, stone coastal revetment + Tetrapods,
## concrete mooring pier with bollards/fenders, detailed 2-story Island Naval Command HQ,
## stepped Sovereignty Stele, waving 16x10 GPU cloth Vietnam flag, and Song Tu Tay's 36m
## white-red masonry lighthouse with gallery railings & volumetric rotating beam (0 dynamic lights!).


static func build_satellite_structures(
	root: Node3D,
	island_name: String,
	rx: float,
	rz: float,
	has_lighthouse: bool
) -> Dictionary:
	var seed_f := float(absi(island_name.hash()) % 1000) * 0.017
	var ground_y := 2.60

	_build_organic_island_terrain(root, rx, rz, ground_y, seed_f)
	_build_coastal_revetment_and_tetrapods(root, rx, rz, ground_y, seed_f)
	_build_pier_and_plaza(root, rz, ground_y)
	_build_island_command_hq(root, ground_y)
	_build_sovereignty_stele(root, ground_y)
	var flag_pivot := _build_national_flagpole(root, ground_y)
	var beam_pivot: Node3D = null
	if has_lighthouse:
		beam_pivot = _build_36m_lighthouse(root, ground_y)

	return {
		"flag_pivot": flag_pivot,
		"beam_pivot": beam_pivot,
	}


static func _shore_mod(ang: float, seed_f: float) -> float:
	# Gentle organic reef contour; stay smooth around South pier mouth (ang ~ PI * 0.5)
	var south_dist := absf(wrapf(ang - PI * 0.5, -PI, PI))
	var pier_damp := clampf((south_dist - 0.18) / 0.35, 0.0, 1.0)
	var ripple := 0.042 * sin(ang * 3.0 + seed_f) + 0.026 * cos(ang * 5.0 - seed_f * 1.4) + 0.014 * sin(ang * 7.0 + seed_f * 2.1)
	return 1.0 + ripple * pier_damp


static func _build_organic_island_terrain(root: Node3D, rx: float, rz: float, ground_y: float, seed_f: float) -> void:
	# Multi-ring radial island terrain with 3-layer PBR splatting (grass / seawall stone / coral sand)
	# extending gently underwater to t = 1.58 so Beer-Lambert ocean renders real turquoise coral lagoon!
	const SECTORS := 48
	var t_rings: PackedFloat32Array = [0.0, 0.35, 0.64, 0.78, 0.84, 0.89, 0.96, 1.06, 1.24, 1.58]
	var y_rings: PackedFloat32Array = [ground_y + 0.04, ground_y + 0.02, ground_y, ground_y, ground_y + 0.08, 1.05, -0.20, -1.55, -3.10, -5.40]

	var verts := PackedVector3Array()
	var splats := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var uv_scale := 0.14

	# Center vertex (index 0): 100% lush tropical grass
	verts.append(Vector3(0.0, y_rings[0], 0.0))
	splats.append(Color(1.0, 0.0, 0.0, 0.0))
	uvs.append(Vector2.ZERO)

	for ri in range(1, t_rings.size()):
		var t := t_rings[ri]
		var wy := y_rings[ri]
		for si in range(SECTORS):
			var ang := (float(si) / float(SECTORS)) * TAU
			var smod := _shore_mod(ang, seed_f)
			var wx := cos(ang) * rx * t * smod
			var wz := sin(ang) * rz * t * smod

			# Smooth pier gate dip on South seawall coping lip (t = 0.84) + West sandy boat-landing beach slip (x in [-19.5..-6.8])
			var y_v := wy
			var in_west_slip := (wz > 0.0 and wx >= -19.5 and wx <= -6.8)
			if ri == 4 and wz > 0.0 and (absf(wx) < 8.5 or in_west_slip):
				y_v = ground_y
			elif ri == 5 and in_west_slip:
				y_v = ground_y - 0.12
			elif ri == 6 and in_west_slip:
				y_v = -0.35

			verts.append(Vector3(wx, y_v, wz))
			uvs.append(Vector2(wx * uv_scale, wz * uv_scale))

			var w_grass := 0.0
			var w_stone := 0.0
			var w_sand := 0.0
			if in_west_slip and t >= 0.78:
				w_sand = 1.0
			elif t <= 0.78:
				w_grass = 1.0
			elif t <= 0.84:
				w_grass = 0.18
				w_stone = 0.82
			elif t <= 0.89:
				w_stone = 0.78
				w_sand = 0.22
			elif t <= 0.96:
				w_stone = 0.16
				w_sand = 0.84
			else:
				w_sand = 1.0
			splats.append(Color(w_grass, w_stone, w_sand, 0.0))

	# Center triangle fan (CW viewed from +Y)
	for si in range(SECTORS):
		var nxt := (si + 1) % SECTORS
		indices.append(0)
		indices.append(1 + si)
		indices.append(1 + nxt)

	# Concentric strips (CW viewed from +Y)
	for ri in range(1, t_rings.size() - 1):
		var inner_base := 1 + (ri - 1) * SECTORS
		var outer_base := 1 + ri * SECTORS
		for si in range(SECTORS):
			var nxt := (si + 1) % SECTORS
			var i0 := inner_base + si
			var i1 := inner_base + nxt
			var o0 := outer_base + si
			var o1 := outer_base + nxt
			indices.append(i0)
			indices.append(o0)
			indices.append(o1)
			indices.append(i0)
			indices.append(o1)
			indices.append(i1)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for idx in indices:
		st.set_color(splats[idx])
		st.set_uv(uvs[idx])
		st.add_vertex(verts[idx])
	st.generate_normals()
	st.generate_tangents()
	var terrain_mesh := st.commit()

	var tmat := ShaderMaterial.new()
	tmat.shader = load("res://shaders/island_terrain.gdshader")
	tmat.set_shader_parameter("u_grass_albedo", WorldBuilderUtils.load_tex("tropical_grass_albedo.png"))
	tmat.set_shader_parameter("u_grass_normal", WorldBuilderUtils.load_tex("tropical_grass_normal.png"))
	tmat.set_shader_parameter("u_grass_rough", WorldBuilderUtils.load_tex("tropical_grass_rough.png"))
	tmat.set_shader_parameter("u_stone_albedo", WorldBuilderUtils.load_tex("seawall_stone_albedo.png"))
	tmat.set_shader_parameter("u_stone_normal", WorldBuilderUtils.load_tex("seawall_stone_normal.png"))
	tmat.set_shader_parameter("u_stone_rough", WorldBuilderUtils.load_tex("seawall_stone_rough.png"))
	tmat.set_shader_parameter("u_sand_albedo", WorldBuilderUtils.load_tex("coral_sand_albedo.png"))
	tmat.set_shader_parameter("u_sand_normal", WorldBuilderUtils.load_tex("coral_sand_normal.png"))
	tmat.set_shader_parameter("u_sand_rough", WorldBuilderUtils.load_tex("coral_sand_rough.png"))
	tmat.set_shader_parameter("u_uv_scale", 1.0)
	terrain_mesh.surface_set_material(0, tmat)

	var mi := MeshInstance3D.new()
	mi.name = "SatelliteTerrainMesh"
	mi.mesh = terrain_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

	# Walkable Jolt-friendly 16-sided oval ConvexPolygonShape3D matching exact shoreline
	var deck_body := StaticBody3D.new()
	deck_body.name = "SatelliteShoreCollider"
	deck_body.collision_layer = 1
	deck_body.collision_mask = 0
	var deck_col := CollisionShape3D.new()
	var oval_pts := PackedVector3Array()
	const COL_SEGS := 16
	for si in range(COL_SEGS):
		var ang := (float(si) / float(COL_SEGS)) * TAU
		var smod := _shore_mod(ang, seed_f)
		oval_pts.append(Vector3(cos(ang) * rx * 0.90 * smod, ground_y + 0.02, sin(ang) * rz * 0.90 * smod))
		oval_pts.append(Vector3(cos(ang) * rx * 1.05 * smod, -0.50, sin(ang) * rz * 1.05 * smod))
	var deck_hull := ConvexPolygonShape3D.new()
	deck_hull.points = oval_pts
	deck_col.shape = deck_hull
	deck_body.add_child(deck_col)
	root.add_child(deck_body)


static func _build_coastal_revetment_and_tetrapods(root: Node3D, rx: float, rz: float, ground_y: float, seed_f: float) -> void:
	# MultiMesh concrete stone seawall blocks + coastal Tetrapod wave-breakers (2 draw calls total!)
	var m_stone := WorldBuilderUtils.get_mat("rock_breakwater")
	var block_mesh := BoxMesh.new()
	block_mesh.size = Vector3(4.8, 1.35, 2.2)
	block_mesh.material = m_stone
	var block_xforms: Array[Transform3D] = []

	var tetra_mesh := WorldBuilderUtils.build_tetrapod_mesh(1.05)
	var tetra_xforms: Array[Transform3D] = []

	const COUNT := 38
	for i in range(COUNT):
		var ang := (float(i) / float(COUNT)) * TAU
		var smod := _shore_mod(ang, seed_f)
		var bx := cos(ang) * rx * 0.855 * smod
		var bz := sin(ang) * rz * 0.855 * smod
		# Leave clean harbor opening around South pier approach AND West sandy boat-landing slip (x in [-18..-6])
		if bz > 0.0 and bx >= -20.5 and bx <= 9.5:
			continue
		var tangent_yaw := atan2(-sin(ang) * rz, cos(ang) * rx)
		block_xforms.append(Transform3D(Basis.from_euler(Vector3(0.0, tangent_yaw, 0.0)), Vector3(bx, ground_y - 0.52, bz)))

		var tx := cos(ang) * rx * 0.935 * smod
		var tz := sin(ang) * rz * 0.935 * smod
		var tb := Basis.from_euler(Vector3(sin(float(i) * 1.7) * 0.3, ang + float(i) * 0.7, cos(float(i) * 2.1) * 0.3))
		tetra_xforms.append(Transform3D(tb, Vector3(tx, 0.62, tz)))

	WorldBuilderUtils.create_multimesh(root, "SatelliteSeawallBlocks", block_mesh, block_xforms, false, 1800.0)
	WorldBuilderUtils.create_multimesh(root, "SatelliteTetrapods", tetra_mesh, tetra_xforms, false, 1400.0)


static func _build_pier_and_plaza(root: Node3D, rz: float, ground_y: float) -> void:
	var m_pier := WorldBuilderUtils.get_mat("pier_concrete")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Central ceremonial plaza linking HQ, Stele, Flagpole & Pier walkway
	WorldBuilderUtils.add_slab(root, -16.5, 16.5, -13.5, 14.5, ground_y + 0.04, 0.14, m_plaza, false)
	# Paved walkway from plaza South to pier head
	var pier_start_z := rz * 0.74
	var pier_len := 26.0
	var pier_cz := pier_start_z + pier_len * 0.5
	var pier_y := ground_y + 0.25
	WorldBuilderUtils.add_slab(root, -4.5, 4.5, 14.5, pier_start_z + 1.0, ground_y + 0.055, 0.12, m_pier, false)

	# Solid stone/concrete mooring pier extending out into turquoise lagoon
	var deck_h := pier_y + 4.5
	WorldBuilderUtils.add_box(root, Vector3(0.0, pier_y - deck_h * 0.5, pier_cz), Vector3(10.6, deck_h, pier_len), m_pier, true, false, "SatelliteStonePier")
	WorldBuilderUtils.add_ramp(root, Vector3(0.0, ground_y + 0.04, pier_start_z - 1.5), Vector3(0.0, pier_y, pier_start_z + 2.0), 9.0, m_pier, 0.35)
	# Safety yellow pier edge curbs (clean 2.6m side stair entry gaps at z in [pier_start_z + 6.2 .. pier_start_z + 8.8])
	var gap_z0 := pier_start_z + 6.2
	var gap_z1 := pier_start_z + 8.8
	var pier_end_z := pier_start_z + pier_len
	var pre_len := gap_z0 - (pier_start_z + 0.2)
	var post_len := (pier_end_z - 0.2) - gap_z1
	for sx: float in [-1.0, 1.0]:
		WorldBuilderUtils.add_box(root, Vector3(sx * 5.12, pier_y + 0.07, pier_start_z + 0.2 + pre_len * 0.5), Vector3(0.34, 0.14, pre_len), m_yellow, false, false)
		WorldBuilderUtils.add_box(root, Vector3(sx * 5.12, pier_y + 0.07, gap_z1 + post_len * 0.5), Vector3(0.34, 0.14, post_len), m_yellow, false, false)
	WorldBuilderUtils.add_box(root, Vector3(0.0, pier_y + 0.07, pier_end_z - 0.18), Vector3(10.5, 0.14, 0.34), m_yellow, false, false)

	# Walkable concrete water-access steps (Y = -0.30m -> pier_y = +2.85m, submerged collider toe to -1.45m)
	# Flanking both East & West sides of the South pier (strictly clear of seaward mooring berth & approach_xz!)
	var stair_top_z := pier_start_z + 8.6
	var stair_bot_z := pier_start_z + 15.8
	var stair_toe_z := pier_start_z + 18.4
	const N_STAIRS := 11
	for sx: float in [-1.0, 1.0]:
		var stair_w := 1.45
		var stair_cx := sx * (5.30 + stair_w * 0.5)
		# Flush top entry landing beside pier curb gap (z in [pier_start_z + 6.4 .. 8.6], top strictly pier_y)
		WorldBuilderUtils.add_box(
			root,
			Vector3(stair_cx, pier_y - 0.26, pier_start_z + 7.5),
			Vector3(stair_w, 0.52, 2.2),
			m_pier,
			true,
			false
		)
		# 11 crisp visual concrete steps + yellow non-slip nosings dipping smoothly from +2.85m -> -0.30m
		var tread_d := (stair_bot_z - stair_top_z) / float(N_STAIRS) + 0.06
		for si in range(N_STAIRS):
			var u0 := float(si) / float(N_STAIRS)
			var u1 := float(si + 1) / float(N_STAIRS)
			var sy := lerpf(pier_y, -0.30, u1)
			var sz_c := lerpf(stair_top_z, stair_bot_z, (u0 + u1) * 0.5)
			WorldBuilderUtils.add_box(root, Vector3(stair_cx, sy - 0.34, sz_c), Vector3(stair_w, 0.68, tread_d), m_pier, false, false)
			if si < N_STAIRS - 2:
				WorldBuilderUtils.add_box(root, Vector3(stair_cx, sy + 0.015, sz_c + tread_d * 0.36), Vector3(stair_w - 0.14, 0.03, 0.09), m_yellow, false, false)
		# Submerged visual ramp apron below lowest step + single flush Layer-1 collider ramp from -1.45m -> pier_y!
		_add_flush_ramp_visual_and_col(
			root,
			Vector3(stair_cx, -1.45, stair_toe_z),
			Vector3(stair_cx, -0.30, stair_bot_z),
			stair_w,
			m_pier,
			0.24,
			false
		)
		WorldBuilderUtils.add_collider_ramp(
			root,
			Vector3(stair_cx, -1.45, stair_toe_z),
			Vector3(stair_cx, pier_y, stair_top_z),
			stair_w + 0.10,
			0.26
		)

	# Gentle sandy boat-landing ramp / beach slip on West side of South pier base (x in [-18.0..-7.2], Y = -0.45m -> ground_y = 2.60m!)
	# Leaves clean clearance beside West pier water-access steps (x in [-6.75..-5.30]) with ZERO overlap!
	var m_sand := WorldBuilderUtils.get_mat("sand_beach")
	var m_stone := WorldBuilderUtils.get_mat("rock_breakwater")
	var slip_cx := -12.6
	var slip_w := 10.8
	var slip_top_z := rz * 0.90
	var slip_bot_z := slip_top_z + 13.5
	var slip_toe_z := slip_bot_z + 4.4
	var slip_top_y := ground_y + 0.03
	# Flush sand apron tying top of beach slip cleanly into the dry island lawn
	WorldBuilderUtils.add_slab(root, -18.0, -7.2, rz * 0.78, slip_top_z + 0.25, slip_top_y, 0.24, m_sand, true)
	# Smooth walkable coral-sand boat slipway (12.8 deg slope, visual + exact Layer-1 collider!)
	_add_flush_ramp_visual_and_col(
		root,
		Vector3(slip_cx, -0.45, slip_bot_z),
		Vector3(slip_cx, slip_top_y, slip_top_z),
		slip_w,
		m_sand,
		0.45,
		true
	)
	# Submerged beach toe collider reaching Y = -1.45m so swimmers glide straight onto dry sand!
	WorldBuilderUtils.add_collider_ramp(
		root,
		Vector3(slip_cx, -1.45, slip_toe_z),
		Vector3(slip_cx, -0.45, slip_bot_z),
		slip_w,
		0.32
	)
	# Low weathered stone flank borders framing the sandy slipway (non-colliding, batched automatically!)
	for edge_x: float in [-18.15, -7.05]:
		_add_flush_ramp_visual_and_col(
			root,
			Vector3(edge_x, -0.25, slip_bot_z - 0.8),
			Vector3(edge_x, slip_top_y + 0.18, slip_top_z),
			0.42,
			m_stone,
			0.48,
			false
		)

	# MultiMesh mooring bollards & black rubber fenders along both pier edges (kept cleanly clear of side water stairs!)
	var bol_mesh := CylinderMesh.new()
	bol_mesh.top_radius = 0.22
	bol_mesh.bottom_radius = 0.26
	bol_mesh.height = 0.64
	bol_mesh.radial_segments = 8
	bol_mesh.material = m_yellow
	var fend_mesh := BoxMesh.new()
	fend_mesh.size = Vector3(0.45, 1.6, 1.0)
	fend_mesh.material = m_rubber
	var bol_xforms: Array[Transform3D] = []
	var fend_xforms: Array[Transform3D] = []
	var bollard_offsets: PackedFloat32Array = [3.2, 19.2, 22.4, 25.0]
	for bo in bollard_offsets:
		var bz := pier_start_z + bo
		for sx: float in [-1.0, 1.0]:
			bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(sx * 4.55, pier_y + 0.32, bz)))
			fend_xforms.append(Transform3D(Basis.IDENTITY, Vector3(sx * 5.42, 1.45, bz)))
	WorldBuilderUtils.create_multimesh(root, "SatellitePierBollards", bol_mesh, bol_xforms, false, 900.0)
	WorldBuilderUtils.create_multimesh(root, "SatellitePierFenders", fend_mesh, fend_xforms, false, 900.0)

	# Pier head navigation beacon post (emissive green, 0 dynamic lights!)
	var tip_z := pier_start_z + pier_len - 1.2
	WorldBuilderUtils.add_cylinder(root, Vector3(4.1, pier_y + 1.8, tip_z), 0.22, 0.30, 3.6, m_white, false, false, 8)
	WorldBuilderUtils.add_cylinder(root, Vector3(4.1, pier_y + 3.85, tip_z), 0.26, 0.26, 0.45, WorldBuilderUtils.get_mat("beacon_green"), false, false, 8)


static func _add_flush_ramp_visual_and_col(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	mat: Material,
	thickness: float,
	with_collider: bool
) -> Node3D:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if horiz_len < 0.02:
		return null
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, horiz_len)
	var rot_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var local_up := rot_basis.y
	var box_pos := mid - local_up * (thickness * 0.5)

	var bm := BoxMesh.new()
	bm.size = Vector3(width, thickness, slope_len + 0.08)
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if with_collider:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = box_pos
		body.basis = rot_basis
		body.add_child(mi)
		var col := CollisionShape3D.new()
		var shp := BoxShape3D.new()
		shp.size = bm.size
		col.shape = shp
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		mi.position = box_pos
		mi.basis = rot_basis
		parent.add_child(mi)
		return mi


static func _build_island_command_hq(root: Node3D, ground_y: float) -> void:
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Detailed 2-Story Island Naval Command HQ at (0, ground_y + 0.04, -6.5)
	var hq := Node3D.new()
	hq.name = "SatelliteCommandHQ"
	hq.position = Vector3(0.0, ground_y + 0.04, -6.5)
	root.add_child(hq)

	WorldBuilderUtils.add_box(hq, Vector3(0.0, 4.1, 0.0), Vector3(18.0, 8.2, 11.4), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(hq, 18.0, 8.2, 11.4, m_white, 0.50, 4.15)
	WorldBuilderUtils.add_hip_roof(hq, Vector3(0.0, 8.2, 0.0), 18.0, 11.4, 2.75, m_roof, 1.0, true)

	# Front South columned entrance portico, 2nd-floor balcony + railings, framed doors & HQ signboard
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(0.0, 0.0, 5.7), 0.0, 2.4, 2.70, true, "wood", false, true, 0.56)
	WorldBuilderUtils.add_balcony(hq, Vector3(0.0, 4.15, 5.7), 0.0, 7.6, 1.65, true, 4.05)
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(0.0, 4.26, 5.7), 0.0, 1.9, 2.22, true, "glass", false, false)
	WorldBuilderUtils.add_framed_sign(hq, Vector3(0.0, 7.36, 5.75), Vector2(5.6, 1.40), "sign_command_hq.png", 0.0, m_gold)

	# Recessed shuttered windows on ALL 4 facades (1st & 2nd floor)
	for wx in [-6.0, 6.0]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 2.25,  5.7), 0.0, 1.65, 1.40, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 5.95,  5.7), 0.0, 1.65, 1.40, true, false, "shutter_green")
	for wx in [-5.8, 0.0, 5.8]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 2.25, -5.7), PI,  1.65, 1.40, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 5.95, -5.7), PI,  1.65, 1.40, true, false, "shutter_green")
	for wz in [-2.8, 2.8]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3( 9.0, 2.25, wz),  PI * 0.5, 1.55, 1.40, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(hq, Vector3( 9.0, 5.95, wz),  PI * 0.5, 1.55, 1.40, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(hq, Vector3(-9.0, 2.25, wz), -PI * 0.5, 1.55, 1.40, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(hq, Vector3(-9.0, 5.95, wz), -PI * 0.5, 1.55, 1.40, true, false, "shutter_green")

	# Rooftop concrete stairwell box + stainless water tank + wall AC units
	WorldBuilderUtils.add_box(hq, Vector3(-5.2, 9.10, -2.8), Vector3(3.2, 1.85, 2.4), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(hq, Vector3(-5.2, 10.02, -2.8), 0.0, 0.88)
	WorldBuilderUtils.add_ac_unit(hq, Vector3( 9.0, 3.6, 0.0),  PI * 0.5)
	WorldBuilderUtils.add_ac_unit(hq, Vector3(-9.0, 3.6, 0.0), -PI * 0.5)


static func _build_sovereignty_stele(root: Node3D, ground_y: float) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_inox := WorldBuilderUtils.get_mat("stainless")

	var mon := Node3D.new()
	mon.name = "SatelliteSovereigntyStele"
	mon.position = Vector3(-11.5, ground_y + 0.04, 8.5)
	root.add_child(mon)

	# 3-tier granite/white stepped plinth + molded obelisk shaft + golden spire
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.18, 0), Vector3(5.4, 0.36, 5.4), m_granite, true, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.52, 0), Vector3(4.0, 0.32, 4.0), m_white, true, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.84, 0), Vector3(2.8, 0.32, 2.8), m_granite, true, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 1.02, 0), Vector3(2.94, 0.08, 2.94), m_gold, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 4.15, 0), Vector3(1.85, 6.2, 1.85), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 7.36, 0), Vector3(2.25, 0.24, 2.25), m_gold, false, false)
	WorldBuilderUtils.add_cylinder(mon, Vector3(0, 8.15, 0), 0.10, 0.52, 1.15, m_gold, false, false, 4)

	# Crisp Sovereignty Stele plaques & National Emblems (South & North)
	WorldBuilderUtils.add_framed_sign(mon, Vector3(0, 3.65, 0.94), Vector2(1.36, 2.72), "sign_sovereignty_stele.png", 0.0, m_gold)
	WorldBuilderUtils.add_framed_sign(mon, Vector3(0, 3.65, -0.94), Vector2(1.36, 2.72), "sign_sovereignty_stele.png", PI, m_gold)
	WorldBuilderUtils.add_sign_panel(mon, Vector3(0, 6.18, 0.96), Vector2(0.95, 0.95), "national_emblem.png", 0.0, true)
	WorldBuilderUtils.add_sign_panel(mon, Vector3(0, 6.18, -0.96), Vector2(0.95, 0.95), "national_emblem.png", PI, true)

	# 4 corner stainless bollards connected by catenary chains
	var b_rad := 3.05
	var pts: Array[Vector3] = [
		Vector3(-b_rad, 0.0, -b_rad),
		Vector3( b_rad, 0.0, -b_rad),
		Vector3( b_rad, 0.0,  b_rad),
		Vector3(-b_rad, 0.0,  b_rad),
	]
	for p in pts:
		WorldBuilderUtils.add_cylinder(mon, p + Vector3(0, 0.45, 0), 0.065, 0.08, 0.90, m_inox, false, false, 8)
		WorldBuilderUtils.add_cylinder(mon, p + Vector3(0, 0.94, 0), 0.09, 0.09, 0.10, m_gold, false, false, 8)
	for i in range(4):
		WorldBuilderUtils.add_catenary_chain(mon, pts[i] + Vector3(0, 0.80, 0), pts[(i + 1) % 4] + Vector3(0, 0.80, 0), 0.28, 10, 0.028, m_inox)


static func _build_national_flagpole(root: Node3D, ground_y: float) -> Node3D:
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_inox := WorldBuilderUtils.get_mat("stainless")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	var fp := Node3D.new()
	fp.name = "SatelliteFlagpole"
	fp.position = Vector3(10.5, ground_y + 0.04, 8.5)
	root.add_child(fp)

	WorldBuilderUtils.add_box(fp, Vector3(0, 0.18, 0), Vector3(4.4, 0.36, 4.4), m_granite, true, false)
	WorldBuilderUtils.add_box(fp, Vector3(0, 0.52, 0), Vector3(3.0, 0.32, 3.0), m_white, true, false)
	WorldBuilderUtils.add_box(fp, Vector3(0, 0.72, 0), Vector3(3.14, 0.08, 3.14), m_gold, false, false)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0, 8.6, 0), 0.09, 0.19, 16.4, m_inox, true, false, 10)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0, 16.95, 0), 0.20, 0.20, 0.24, m_gold, false, false, 10)

	var flag_piv := Node3D.new()
	flag_piv.name = "SatelliteFlagCloth"
	flag_piv.position = Vector3(0.0, 15.1, 0.0)
	fp.add_child(flag_piv)
	WorldBuilderUtils.add_vietnam_flag(flag_piv, Vector3(2.30, 0.0, 0.0), 4.5, 3.0, false)
	return flag_piv


static func _build_36m_lighthouse(root: Node3D, ground_y: float) -> Node3D:
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_win := WorldBuilderUtils.get_mat("window_glow")

	# Song Tu Tay Iconic 36m White-Red Masonry Lighthouse at (24.0, ground_y, -14.0)
	var lh := Node3D.new()
	lh.name = "SongTuTayLighthouse36m"
	lh.position = Vector3(24.0, ground_y, -14.0)
	root.add_child(lh)

	# Stepped masonry keeper's base house with doorway, shuttered windows & AC
	WorldBuilderUtils.add_box(lh, Vector3(0.0, 0.24, 0.0), Vector3(10.6, 0.48, 10.6), m_granite, true, false)
	WorldBuilderUtils.add_box(lh, Vector3(0.0, 1.95, 0.0), Vector3(9.4, 3.1, 9.4), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(lh, 9.4, 3.5, 9.4, m_white, 0.48, -1.0)
	WorldBuilderUtils.add_box(lh, Vector3(0.0, 3.62, 0.0), Vector3(10.0, 0.30, 10.0), m_roof, false, true)
	WorldBuilderUtils.add_framed_doorway(lh, Vector3(0.0, 0.42, 4.7), 0.0, 1.65, 2.35, false, "wood", true, true, 0.48)
	WorldBuilderUtils.add_recessed_window(lh, Vector3( 4.7, 2.05, 0.0),  PI * 0.5, 1.5, 1.25, true, false)
	WorldBuilderUtils.add_recessed_window(lh, Vector3(-4.7, 2.05, 0.0), -PI * 0.5, 1.5, 1.25, true, false)
	WorldBuilderUtils.add_recessed_window(lh, Vector3( 0.0, 2.05, -4.7), PI, 1.5, 1.25, true, false)
	WorldBuilderUtils.add_ac_unit(lh, Vector3(4.7, 1.5, -2.8), PI * 0.5)

	# 6 alternating white & crimson tapered masonry bands (y = 3.5m -> 33.5m) + stairwell slits
	var band_h := 5.0
	for bi in range(6):
		var yc := 3.5 + (float(bi) + 0.5) * band_h
		var r_bot := lerpf(3.45, 2.05, float(bi) / 6.0)
		var r_top := lerpf(3.45, 2.05, float(bi + 1) / 6.0)
		var b_mat := m_white if (bi % 2 == 0) else m_red
		WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, yc, 0.0), r_top, r_bot, band_h, b_mat, bi == 0, true, 16)
		var r_mid := (r_bot + r_top) * 0.5
		WorldBuilderUtils.add_box(lh, Vector3(0.0, yc,  r_mid + 0.04), Vector3(0.40, 1.15, 0.08), m_win, false, false)
		WorldBuilderUtils.add_box(lh, Vector3(0.0, yc, -(r_mid + 0.04)), Vector3(0.40, 1.15, 0.08), m_win, false, false)

	# Cantilevered observation gallery deck (y = 33.6m) with circular railing stanchions & torus handrail
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, 33.65, 0.0), 3.05, 2.40, 0.72, m_granite, false, false, 16)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, 34.12, 0.0), 3.08, 3.08, 0.16, m_steel, false, false, 16)
	for ri in range(14):
		var ang := (float(ri) / 14.0) * TAU
		WorldBuilderUtils.add_cylinder(lh, Vector3(cos(ang) * 2.90, 34.72, sin(ang) * 2.90), 0.05, 0.05, 1.12, m_white, false, false, 6)
	var rail_ring := TorusMesh.new()
	rail_ring.inner_radius = 2.84
	rail_ring.outer_radius = 2.96
	rail_ring.rings = 22
	rail_ring.ring_segments = 6
	rail_ring.material = m_white
	var rail_mi := MeshInstance3D.new()
	rail_mi.mesh = rail_ring
	rail_mi.position = Vector3(0.0, 35.28, 0.0)
	rail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lh.add_child(rail_mi)

	# Glass lantern room (framed with 8 steel mullions) + red cupola + golden lightning spire
	var lantern_mat := WorldBuilderUtils.get_mat("beacon_white")
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, 35.55, 0.0), 1.82, 1.82, 2.8, lantern_mat, false, false, 16)
	for mi_idx in range(8):
		var ang := (float(mi_idx) / 8.0) * TAU
		WorldBuilderUtils.add_box(lh, Vector3(cos(ang) * 1.85, 35.55, sin(ang) * 1.85), Vector3(0.09, 2.8, 0.09), m_steel, false, false)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, 37.95, 0.0), 0.22, 2.35, 2.15, m_red, false, true, 16)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, 39.85, 0.0), 0.04, 0.08, 1.85, m_gold, false, false, 8)

	# Dual opposing volumetric rotating night beams (smooth additive shader, 0 dynamic lights!)
	var beam_pivot := Node3D.new()
	beam_pivot.name = "SongTuTayBeamPivot"
	beam_pivot.position = Vector3(0.0, 35.55, 0.0)
	lh.add_child(beam_pivot)

	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.94, 0.70, 0.22);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.60) * smoothstep(0.0, 0.08, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.40);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader
	for side_dir in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.65
		cone.bottom_radius = 16.0
		cone.height = 165.0
		cone.radial_segments = 14
		cone.rings = 3
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = beam_mat
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = cone
		c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c_mi.position = Vector3(side_dir * 82.5, -4.0, 0.0)
		c_mi.rotation = Vector3(0.0, 0.0, side_dir * (PI * 0.5 - 0.05))
		beam_pivot.add_child(c_mi)
	return beam_pivot
