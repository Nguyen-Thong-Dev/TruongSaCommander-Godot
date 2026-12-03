extends Node3D
class_name TruongSaIsland

## Dao Truong Sa Lon Core Terrain, Central Landmarks, Runway 09/27, Helipad H,
## 1.05km Perimeter Jogging Track, 30m Lighthouse with Rotating Beam, and Coastal Tetrapods.
## Reserves SE coastal plot (120, -124) [x in [108,132], z in [-134,-114]] strictly unobstructed.

const JOG_TRACK_POINTS: Array[Vector2] = [
	Vector2(-186.0, -248.0),
	Vector2(-112.0, -248.0),
	Vector2(-108.0, -238.0),
	Vector2(-80.0, -238.0),
	Vector2(-74.0, -249.5),
	Vector2(186.0, -249.5),
	Vector2(186.0, -347.0),
	Vector2(177.0, -356.0),
	Vector2(-177.0, -356.0),
	Vector2(-186.0, -347.0),
]

var occluder_boxes: Array[AABB] = []

var _flag_cloth: Node3D = null
var _radar_dish: Node3D = null
var _atc_radar: Node3D = null
var _lighthouse_beam_pivot: Node3D = null
var _lighthouse_lantern_mat: StandardMaterial3D = null
var _anim_t: float = 0.0


func _ready() -> void:
	_build_superellipse_terrain()
	_build_seawall_and_tetrapods()
	_build_plaza_and_roads()
	_build_central_landmarks()
	_build_airfield_and_jog_track()
	if _flag_cloth != null:
		_flag_cloth.set_meta("no_batch", true)
	if _radar_dish != null:
		WorldBuilderUtils.batch_static_meshes(_radar_dish, 0.0)
		_radar_dish.set_meta("no_batch", true)
	if _atc_radar != null:
		WorldBuilderUtils.batch_static_meshes(_atc_radar, 0.0)
		_atc_radar.set_meta("no_batch", true)
	if _lighthouse_beam_pivot != null:
		_lighthouse_beam_pivot.set_meta("no_batch", true)
	WorldBuilderUtils.batch_static_meshes(self, 95.0)


func _process(delta: float) -> void:
	_anim_t += delta
	WorldBuilderUtils.update_flag_wind(0.45 + GameState.wind_strength * 1.15)
	if _flag_cloth != null:
		var wind := 0.7 + GameState.wind_strength * 1.1
		_flag_cloth.rotation.y = sin(_anim_t * 1.15 * wind) * (0.07 + GameState.wind_strength * 0.05)
	if _radar_dish != null:
		_radar_dish.rotation.y += delta * 0.95
	if _atc_radar != null:
		_atc_radar.rotation.y += delta * 1.45
	if _lighthouse_beam_pivot != null:
		_lighthouse_beam_pivot.visible = GameState.lighthouse_active
		if GameState.lighthouse_active:
			_lighthouse_beam_pivot.rotation.y += delta * 0.65
	if _lighthouse_lantern_mat != null:
		_lighthouse_lantern_mat.emission_energy_multiplier = 4.2 if GameState.lighthouse_active else 0.25


func _build_superellipse_terrain() -> void:
	# Radial superellipse terrain matching OceanPhysics.truong_sa_shore_radius & sample_truong_sa_terrain_y
	# Extended gently to t = 1.50 so shallow coral-sand seabed is clearly visible through transparent ocean!
	var sectors := 112
	var t_rings: PackedFloat32Array = [
		0.0, 0.25, 0.55, 0.78, 0.880, 0.896, 0.916, 0.942, 0.985, 1.035, 1.08, 1.18, 1.32, 1.50
	]

	var verts := PackedVector3Array()
	var splats := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()

	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y
	var uv_meter_scale := 0.14

	# Center vertex (index 0): 100% tropical_grass
	verts.append(Vector3(cx, OceanPhysics.ISLAND_GROUND_Y, cz))
	splats.append(Color(1.0, 0.0, 0.0, 0.0))
	uvs.append(Vector2(cx * uv_meter_scale, cz * uv_meter_scale))

	for ri in range(1, t_rings.size()):
		var t := t_rings[ri]
		for si in range(sectors):
			var ang := (float(si) / float(sectors)) * TAU
			var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
			var rad := shore_r * t
			var wx := cx + cos(ang) * rad
			var wz := cz + sin(ang) * rad
			var wy := OceanPhysics.sample_truong_sa_terrain_y(wx, wz)

			# Raise coping lip at t = 0.896 -> +2.54m except at the 3 harbor road openings
			if is_equal_approx(t, 0.896) and not _is_seawall_gate_open(wx, wz):
				wy = OceanPhysics.ISLAND_SEAWALL_TOP_Y

			verts.append(Vector3(wx, wy, wz))
			uvs.append(Vector2(wx * uv_meter_scale, wz * uv_meter_scale))

			# Smooth PBR splat weights: R = tropical_grass, G = seawall_stone, B = coral_sand
			var w_grass := 0.0
			var w_stone := 0.0
			var w_sand := 0.0
			if t <= 0.88:
				w_grass = 1.0
			elif t <= 0.916:
				w_grass = 0.12
				w_stone = 0.88
			elif t <= 0.942:
				w_stone = 0.72
				w_sand = 0.28
			elif t <= 0.985:
				w_stone = 0.14
				w_sand = 0.86
			else:
				w_sand = 1.0
			splats.append(Color(w_grass, w_stone, w_sand, 0.0))

	# Center fan (CW from +Y)
	for si in range(sectors):
		var next_si := (si + 1) % sectors
		indices.append(0)
		indices.append(1 + si)
		indices.append(1 + next_si)

	# Concentric strips (CW from +Y)
	for ri in range(1, t_rings.size() - 1):
		var inner_base := 1 + (ri - 1) * sectors
		var outer_base := 1 + ri * sectors
		for si in range(sectors):
			var next_si := (si + 1) % sectors
			var i0 := inner_base + si
			var i1 := inner_base + next_si
			var o0 := outer_base + si
			var o1 := outer_base + next_si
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

	var body := StaticBody3D.new()
	body.name = "IslandTerrainBody"
	body.collision_layer = 1
	body.collision_mask = 0

	var mi := MeshInstance3D.new()
	mi.name = "IslandTerrainMesh"
	mi.mesh = terrain_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var col_shape := CollisionShape3D.new()
	col_shape.shape = terrain_mesh.create_trimesh_shape()
	body.add_child(col_shape)
	add_child(body)

	# Core raised island occluder slab (helps occlude opposite side low objects)
	occluder_boxes.append(AABB(Vector3(-210.0, -2.0, -340.0), Vector3(420.0, 4.0, 200.0)))


func _is_seawall_gate_open(wx: float, wz: float) -> bool:
	# Keep smooth walkable openings to South Naval Causeway, West Mainland Port Causeway & SW Fishing Lock
	if wz > -120.0 and wx > -34.0 and wx < 24.0:
		return true
	if wz > -150.0 and wx > -255.0 and wx < -140.0:
		return true
	return false


func _build_seawall_and_tetrapods() -> void:
	# MultiMeshInstance3D coastal Tetrapod wave-breaker armor along exposed island shore
	var tetra_mesh := WorldBuilderUtils.build_tetrapod_mesh(1.15)
	var transforms: Array[Transform3D] = []
	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y

	var count := 136
	for i in range(count):
		var ang := (float(i) / float(count)) * TAU
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var r := shore_r * 0.965
		var wx := cx + cos(ang) * r
		var wz := cz + sin(ang) * r

		# Skip South Naval Harbor & SW Fishing Lock water mouths + SE Chief's House sandy beach view
		if wz > -112.0 and wx > -115.0 and wx < 135.0:
			continue
		if wz > -148.0 and wx < -135.0 and wx > -290.0:
			continue
		if OceanPhysics.is_inside_chief_house_reserve(wx, wz, 8.0):
			continue

		var wy := OceanPhysics.sample_truong_sa_terrain_y(wx, wz) + 0.42
		var basis := Basis.from_euler(Vector3(
			sin(float(i) * 1.7) * 0.35,
			ang + float(i) * 0.85,
			cos(float(i) * 2.3) * 0.35
		))
		var sc := 0.85 + fmod(float(i) * 0.37, 0.35)
		transforms.append(Transform3D(basis.scaled(Vector3.ONE * sc), Vector3(wx, wy, wz)))

	WorldBuilderUtils.create_multimesh(self, "CoastalTetrapodsMultiMesh", tetra_mesh, transforms, false, 480.0)


func _build_plaza_and_roads() -> void:
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_road := WorldBuilderUtils.get_mat("road_asphalt")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var py := OceanPhysics.ISLAND_PLAZA_Y
	var ry := OceanPhysics.ISLAND_BRANCH_ROAD_Y
	var gy := OceanPhysics.ISLAND_GROUND_Y
	var ry_ns := ry + 0.015 # +15mm N-S / bypass link tier -> 0 Z-fighting!

	# Central Military Parade Plaza x in [-57, 57], z in [-232, -108] — REAL Layer-1 collider + 0.45m beveled curbs!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -57.0, 57.0, -232.0, -108.0, py, 0.14, m_plaza, gy, 0.45, 15)

	# East-West Island Spine Avenue (REAL Layer-1 asphalt colliders + 0.45m beveled grass-shoulder curbs!)
	# 1. West Spine: West Turnaround Square (-192) -> Central Plaza (-57)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -192.0, -57.0, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 12)
	# 2. East Spine: Plaza East (57) -> West of Lighthouse (76) -> South Bypass around Lighthouse & Pagoda -> Brigade 147 West Gate (148)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 57.0, 76.0, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 14)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 69.0, 76.0, -192.5, -172.0, ry_ns, 0.10, m_road, gy, 0.45, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 69.0, 143.0, -179.0, -172.0, ry, 0.10, m_road, gy, 0.45, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 136.0, 143.0, -199.5, -179.0, ry_ns, 0.10, m_road, gy, 0.45, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 143.0, 148.0, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 12)

	# Non-piercing pedestrian forecourts to Lighthouse (86, -192), Pagoda Tam Quan (105, -192) & Radar (-64, -226)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 82.0, 90.0, -187.0, -179.0, ry_ns, 0.10, m_conc, gy, 0.45, 7)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 96.0, 105.0, -196.0, -179.0, ry_ns, 0.10, m_conc, gy, 0.45, 7)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -72.0, -57.0, -232.0, -216.0, ry_ns, 0.10, m_conc, gy, 0.45, 13)
	# Walkway leading to Chief's House Reserved SE Coastal Plot edge (stops cleanly outside x=108)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 57.0, 107.0, -128.0, -121.0, ry, 0.10, m_conc, gy, 0.45, 14)

	# North-South asphalt approach from Plaza directly through relocated Airfield Main Gate (center x=+24.0, z=-254.0)!
	# Uses ry (2.48m) strictly below red Jog Track (2.495m) for 0 Z-fighting + beveled grass shoulders!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 17.5, 30.5, -255.0, -232.0, ry, 0.10, m_road, gy, 0.45, 7)

	# South Causeway linking Plaza South (0, -108) out across lagoon to Main Naval Pier (x in [10, 26], z = -10)
	var m_pier := WorldBuilderUtils.get_mat("pier_concrete")
	WorldBuilderUtils.add_box(
		self,
		Vector3(14.0, (OceanPhysics.ISLAND_PLAZA_Y - 3.0) * 0.5, -59.0),
		Vector3(16.0, OceanPhysics.ISLAND_PLAZA_Y + 3.0, 98.0),
		m_pier,
		true,
		false,
		"SouthNavalCauseway"
	)
	# Smooth 0.90m transition ramp at South Naval Causeway head (z=-108.0) so Jeep & boots cross seam seamlessly!
	WorldBuilderUtils.add_collider_ramp(self, Vector3(14.0, gy, -108.9), Vector3(14.0, py, -108.0), 16.0, 0.18)
	# Smooth walkable ramp from Causeway (y=2.47 at z=-16) up to Naval Pier deck (y=2.85 at z=-10)
	WorldBuilderUtils.add_ramp(
		self,
		Vector3(14.0, py, -18.0),
		Vector3(14.0, OceanPhysics.ISLAND_PIER_Y, -9.5),
		16.0,
		m_pier
	)


func _build_central_landmarks() -> void:
	var g := OceanPhysics.ISLAND_PLAZA_Y
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_pagoda := WorldBuilderUtils.get_mat("roof_pagoda")
	var m_win := WorldBuilderUtils.get_mat("window_glow")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_inox := WorldBuilderUtils.get_mat("stainless")
	var m_wood := WorldBuilderUtils.get_mat("wood_door")
	var m_bronze := WorldBuilderUtils.get_mat("bronze_temple")
	var m_trim := WorldBuilderUtils.get_mat("trim_terracotta")

	# ------------------------------------------------------------------
	# 1. Cot Moc Chu Quyen (0, -138) — 3-tier granite plinth, molded fluted
	#    column, golden spire, N/S stele & emblem, 4 corner bollards + chains
	# ------------------------------------------------------------------
	var mon := Node3D.new()
	mon.name = "SovereigntyMonument"
	mon.position = Vector3(0.0, g, -138.0)
	add_child(mon)
	# 3 Stepped granite/marble plinth tiers with chamfered white/gold trim moldings
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.22, 0), Vector3(7.8, 0.44, 7.8), m_granite, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.45, 0), Vector3(7.92, 0.06, 7.92), m_white, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.66, 0), Vector3(6.2, 0.42, 6.2), m_granite, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.88, 0), Vector3(6.32, 0.06, 6.32), m_white, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 1.09, 0), Vector3(4.6, 0.42, 4.6), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 1.32, 0), Vector3(4.74, 0.08, 4.74), m_gold, false, false)
	# Molded pedestal base + column shaft with fluted corner pilasters & cornice bands
	WorldBuilderUtils.add_box(mon, Vector3(0, 1.72, 0), Vector3(2.85, 0.72, 2.85), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 2.14, 0), Vector3(3.04, 0.14, 3.04), m_granite, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 6.10, 0), Vector3(2.14, 7.85, 2.14), m_white, true, true)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			WorldBuilderUtils.add_box(mon, Vector3(sx * 1.06, 6.10, sz * 1.06), Vector3(0.24, 7.80, 0.24), m_granite, false, false)
	# Mid & top architectural cornice moldings + stepped golden spire finial
	WorldBuilderUtils.add_box(mon, Vector3(0, 7.45, 0), Vector3(2.44, 0.18, 2.44), m_granite, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 9.76, 0), Vector3(2.62, 0.26, 2.62), m_white, false, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 10.06, 0), Vector3(2.84, 0.22, 2.84), m_gold, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0, 10.48, 0), Vector3(1.65, 0.56, 1.65), m_white, false, true)
	WorldBuilderUtils.add_cylinder(mon, Vector3(0, 11.35, 0), 0.12, 0.64, 1.25, m_gold, false, false, 4)
	# Crisp South & North Sovereignty Stele plaques + National Emblem medallions in gold frames
	WorldBuilderUtils.add_framed_sign(mon, Vector3(0, 4.95, 1.08), Vector2(1.62, 3.24), "sign_sovereignty_stele.png", 0.0, m_gold)
	WorldBuilderUtils.add_framed_sign(mon, Vector3(0, 4.95, -1.08), Vector2(1.62, 3.24), "sign_sovereignty_stele.png", PI, m_gold)
	WorldBuilderUtils.add_sign_panel(mon, Vector3(0, 8.48, 1.10), Vector2(1.18, 1.18), "national_emblem.png", 0.0, true)
	WorldBuilderUtils.add_sign_panel(mon, Vector3(0, 8.48, -1.10), Vector2(1.18, 1.18), "national_emblem.png", PI, true)
	# 4 Ceremonial stainless corner bollards connected by draping catenary chains
	var b_rad := 4.35
	var bollard_pts: Array[Vector3] = [
		Vector3(-b_rad, 0.0, -b_rad),
		Vector3( b_rad, 0.0, -b_rad),
		Vector3( b_rad, 0.0,  b_rad),
		Vector3(-b_rad, 0.0,  b_rad),
	]
	for bp in bollard_pts:
		WorldBuilderUtils.add_cylinder(mon, bp + Vector3(0, 0.08, 0), 0.18, 0.22, 0.16, m_granite, false, false, 10)
		WorldBuilderUtils.add_cylinder(mon, bp + Vector3(0, 0.58, 0), 0.075, 0.095, 0.92, m_inox, false, false, 10)
		var knob := MeshInstance3D.new()
		var ksm := SphereMesh.new()
		ksm.radius = 0.115
		ksm.height = 0.23
		ksm.radial_segments = 10
		ksm.rings = 6
		ksm.material = m_gold
		knob.mesh = ksm
		knob.position = bp + Vector3(0, 1.08, 0)
		knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mon.add_child(knob)
	for bi in range(4):
		var a := bollard_pts[bi] + Vector3(0.0, 0.90, 0.0)
		var b := bollard_pts[(bi + 1) % 4] + Vector3(0.0, 0.90, 0.0)
		WorldBuilderUtils.add_catenary_chain(mon, a, b, 0.36, 12, 0.032, m_inox)

	# ------------------------------------------------------------------
	# 2. Cot Co To Quoc 19.5m (0, -155) — 3-tier ceremonial stepped base,
	#    stainless flagpole & waving 16x10 GPU cloth Vietnam National Flag
	# ------------------------------------------------------------------
	var fp := Node3D.new()
	fp.name = "NationalFlagpole"
	fp.position = Vector3(0.0, g, -155.0)
	add_child(fp)
	WorldBuilderUtils.add_box(fp, Vector3(0, 0.18, 0), Vector3(6.4, 0.36, 6.4), m_granite, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0, 0.52, 0), Vector3(4.8, 0.32, 4.8), m_white, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0, 0.84, 0), Vector3(3.2, 0.32, 3.2), m_granite, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0, 1.03, 0), Vector3(3.34, 0.08, 3.34), m_gold, false, false)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0, 1.38, 0), 0.42, 0.54, 0.65, m_white, false, false, 12)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0, 10.35, 0), 0.10, 0.22, 18.6, m_inox, true, true, 12)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0, 19.72, 0), 0.24, 0.24, 0.28, m_gold, false, false, 12)
	var fp_orb := MeshInstance3D.new()
	var fp_sm := SphereMesh.new()
	fp_sm.radius = 0.22
	fp_sm.height = 0.44
	fp_sm.radial_segments = 10
	fp_sm.rings = 6
	fp_sm.material = m_gold
	fp_orb.mesh = fp_sm
	fp_orb.position = Vector3(0, 20.02, 0)
	fp_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp.add_child(fp_orb)
	var flag_pivot := Node3D.new()
	flag_pivot.name = "FlagCloth"
	flag_pivot.position = Vector3(0.0, 17.85, 0.0)
	fp.add_child(flag_pivot)
	# Exact 2:3 ratio waving 16x10 cloth Vietnam National Flag (4.5m x 3.0m)
	WorldBuilderUtils.add_vietnam_flag(flag_pivot, Vector3(2.34, 0.0, 0.0), 4.5, 3.0, true)
	_flag_cloth = flag_pivot

	# ------------------------------------------------------------------
	# 3. Dai Chi Huy (0, -218) — 2-story formal HQ, 4-slope hipped red-tile
	#    roof, columned portico, 2nd-floor ceremonial balcony, 4-sided
	#    shuttered windows, water tanks & AC units (Doors (0,-207.2) & (14,-209.0) CLEAR!)
	# ------------------------------------------------------------------
	var hq := Node3D.new()
	hq.name = "CommandHQ"
	hq.position = Vector3(0.0, g, -218.0)
	add_child(hq)
	WorldBuilderUtils.add_box(hq, Vector3(0, 4.8, 0), Vector3(32.0, 9.6, 15.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(hq, 32.0, 9.6, 15.0, m_white, 0.58, 4.85)
	WorldBuilderUtils.add_hip_roof(hq, Vector3(0.0, 9.6, 0.0), 32.0, 15.0, 3.35, m_roof, 1.15, true)
	# Stepped South formal 2-story columned portico (non-colliding columns & steps stay behind z=9.75 -> door z=10.8 100% clear!)
	WorldBuilderUtils.add_box(hq, Vector3(0, 0.14, 8.65), Vector3(10.6, 0.28, 2.3), m_granite, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0, 0.07, 9.95), Vector3(11.2, 0.14, 0.55), m_granite, false, false)
	WorldBuilderUtils.add_balcony(hq, Vector3(0.0, 4.85, 7.5), 0.0, 10.6, 2.15, true, 4.55)
	# Upper portico columns + sunlit entablature beam carrying formal Command HQ signboard + gabled portico roof
	for cx in [-4.85, -2.45, 2.45, 4.85]:
		WorldBuilderUtils.add_cylinder(hq, Vector3(cx, 6.40, 9.48), 0.16, 0.18, 2.85, m_white, false, false, 10)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 8.52, 9.48), Vector3(10.6, 1.75, 0.44), m_white, false, true)
	WorldBuilderUtils.add_pitched_gable_roof(hq, Vector3(0.0, 9.42, 8.58), 10.4, 2.3, 1.35, m_roof, m_white, 0.36, true, false)
	# Recessed formal double doors: Main HQ Hall (0,0,7.5) & East Wing Commander Office (14,0,7.5) + 2F Balcony doors
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(0.0, 0.16, 7.5), 0.0, 2.9, 3.0, true, "wood", false, false)
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(0.0, 4.98, 7.5), 0.0, 2.2, 2.38, true, "glass", false, false)
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(14.0, 0.0, 7.5), 0.0, 1.85, 2.55, true, "wood", true, true, 0.52)
	# Crisp Command HQ signboard mounted prominently on sunlit upper portico entablature!
	WorldBuilderUtils.add_framed_sign(hq, Vector3(0.0, 8.52, 9.72), Vector2(8.4, 2.10), "sign_command_hq.png", 0.0, m_gold)
	# Recessed shuttered windows on ALL 4 facades (1st & 2nd floor)
	for wx in [-12.5, -8.2, 8.2]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 2.55, 7.5), 0.0, 1.85, 1.55, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 6.85, 7.5), 0.0, 1.85, 1.55, true, false)
	WorldBuilderUtils.add_recessed_window(hq, Vector3(12.8, 6.85, 7.5), 0.0, 1.85, 1.55, true, false)
	for wx in [-12.0, -6.0, 0.0, 6.0, 12.0]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 2.55, -7.5), PI, 1.85, 1.55, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 6.85, -7.5), PI, 1.85, 1.55, true, false)
	for wz in [-3.8, 3.8]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(-16.0, 2.55, wz), -PI * 0.5, 1.75, 1.50, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3(-16.0, 6.85, wz), -PI * 0.5, 1.75, 1.50, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3( 16.0, 2.55, wz),  PI * 0.5, 1.75, 1.50, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3( 16.0, 6.85, wz),  PI * 0.5, 1.75, 1.50, true, false)
	# Rear concrete mechanical stairwell deck ("tum thang") + 2 stainless rooftop water tanks + AC units
	WorldBuilderUtils.add_box(hq, Vector3(-10.2, 10.65, -4.8), Vector3(5.6, 2.2, 3.2), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(hq, Vector3(-11.4, 11.75, -4.8), PI * 0.5, 0.95)
	WorldBuilderUtils.add_rooftop_water_tank(hq, Vector3(-9.0, 11.75, -4.8), PI * 0.5, 0.95)
	WorldBuilderUtils.add_ac_unit(hq, Vector3(-16.0, 4.3, 0.0), -PI * 0.5)
	WorldBuilderUtils.add_ac_unit(hq, Vector3( 16.0, 4.3, 0.0),  PI * 0.5)
	WorldBuilderUtils.add_ac_unit(hq, Vector3(-9.0, 4.3, -7.5), PI)
	WorldBuilderUtils.add_ac_unit(hq, Vector3( 9.0, 4.3, -7.5), PI)
	occluder_boxes.append(AABB(Vector3(-15.5, g, -225.0), Vector3(31.0, 9.4, 14.2)))

	# ------------------------------------------------------------------
	# 4. Nha Khach Thu Do (-46, -172) — 2-story coastal guesthouse, hipped
	#    red-tile roof, East portico & 2F balcony, 4-sided shuttered windows
	#    (East door (-34.2, -172.0) = local (+11.8, 0) stays 100% clear!)
	# ------------------------------------------------------------------
	var gh := Node3D.new()
	gh.name = "CapitalGuestHouse"
	gh.position = Vector3(-46.0, g, -172.0)
	add_child(gh)
	WorldBuilderUtils.add_box(gh, Vector3(0, 4.1, 0), Vector3(20.0, 8.2, 13.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(gh, 20.0, 8.2, 13.0, m_white, 0.52, 4.15)
	WorldBuilderUtils.add_hip_roof(gh, Vector3(0.0, 8.2, 0.0), 20.0, 13.0, 2.75, m_roof, 1.0, true)
	# East entrance doorway + 2nd-floor columned balcony + crisp Nha Khach Thu Do signboard
	WorldBuilderUtils.add_framed_doorway(gh, Vector3(10.0, 0.0, 0.0), PI * 0.5, 2.3, 2.65, true, "wood", false, true, 0.56)
	WorldBuilderUtils.add_balcony(gh, Vector3(10.0, 4.15, 0.0), PI * 0.5, 6.2, 1.35, true, 4.05)
	WorldBuilderUtils.add_framed_doorway(gh, Vector3(10.0, 4.26, 0.0), PI * 0.5, 1.85, 2.18, true, "glass", false, false)
	WorldBuilderUtils.add_framed_sign(gh, Vector3(10.05, 7.36, 0.0), Vector2(5.2, 1.30), "signs/sign_guest_house.png", PI * 0.5, m_gold)
	# Recessed shuttered windows on ALL 4 facades
	for wz in [-4.2, 4.2]:
		WorldBuilderUtils.add_recessed_window(gh, Vector3( 10.0, 2.25, wz),  PI * 0.5, 1.65, 1.45, true, false)
		WorldBuilderUtils.add_recessed_window(gh, Vector3( 10.0, 5.95, wz),  PI * 0.5, 1.65, 1.45, true, false)
		WorldBuilderUtils.add_recessed_window(gh, Vector3(-10.0, 2.25, wz), -PI * 0.5, 1.65, 1.45, true, false)
		WorldBuilderUtils.add_recessed_window(gh, Vector3(-10.0, 5.95, wz), -PI * 0.5, 1.65, 1.45, true, false)
	for wx in [-6.0, 0.0, 6.0]:
		WorldBuilderUtils.add_recessed_window(gh, Vector3(wx, 2.25,  6.5), 0.0, 1.75, 1.45, true, false)
		WorldBuilderUtils.add_recessed_window(gh, Vector3(wx, 5.95,  6.5), 0.0, 1.75, 1.45, true, false)
		WorldBuilderUtils.add_recessed_window(gh, Vector3(wx, 2.25, -6.5), PI,  1.75, 1.45, true, false)
		WorldBuilderUtils.add_recessed_window(gh, Vector3(wx, 5.95, -6.5), PI,  1.75, 1.45, true, false)
	# Rooftop mechanical box + stainless water tank + wall AC units
	WorldBuilderUtils.add_box(gh, Vector3(-6.2, 9.10, -3.4), Vector3(3.4, 1.9, 2.6), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(gh, Vector3(-6.2, 10.05, -3.4), 0.0, 0.90)
	WorldBuilderUtils.add_ac_unit(gh, Vector3(-3.0, 3.6,  6.5), 0.0)
	WorldBuilderUtils.add_ac_unit(gh, Vector3( 3.0, 3.6, -6.5), PI)
	WorldBuilderUtils.add_ac_unit(gh, Vector3(-10.0, 3.6, 0.0), -PI * 0.5)
	occluder_boxes.append(AABB(Vector3(-55.5, g, -178.0), Vector3(19.0, 8.0, 12.2)))

	# ------------------------------------------------------------------
	# 5. Tram Radar (-64, -226) — Reinforced ops bunker, framed naval door
	#    (door (-64, -219.5) = local (0, +6.5) 100% clear!), 4-sided windows,
	#    rooftop parapet, radome tower & spinning search radar
	# ------------------------------------------------------------------
	var rad := Node3D.new()
	rad.name = "RadarStation"
	rad.position = Vector3(-64.0, g, -226.0)
	add_child(rad)
	WorldBuilderUtils.add_box(rad, Vector3(0, 3.2, 0), Vector3(11.0, 6.4, 11.0), m_conc, true, true)
	WorldBuilderUtils.add_building_trim(rad, 11.0, 6.4, 11.0, m_white, 0.55, 3.45)
	# Overhanging roof parapet deck & rooftop safety railing
	WorldBuilderUtils.add_box(rad, Vector3(0, 6.62, 0), Vector3(11.8, 0.44, 11.8), m_white, false, true)
	WorldBuilderUtils.add_box(rad, Vector3(0, 7.15,  5.65), Vector3(11.4, 0.65, 0.14), m_steel, false, false)
	WorldBuilderUtils.add_box(rad, Vector3(0, 7.15, -5.65), Vector3(11.4, 0.65, 0.14), m_steel, false, false)
	WorldBuilderUtils.add_box(rad, Vector3( 5.65, 7.15, 0), Vector3(0.14, 0.65, 11.4), m_steel, false, false)
	WorldBuilderUtils.add_box(rad, Vector3(-5.65, 7.15, 0), Vector3(0.14, 0.65, 11.4), m_steel, false, false)
	# Reinforced steel ops entrance doorway facing South (step_depth=0.42 -> z=6.5 door 100% clear!)
	WorldBuilderUtils.add_framed_doorway(rad, Vector3(0.0, 0.0, 5.5), 0.0, 1.9, 2.5, true, "steel", true, true, 0.42)
	# 4-sided technical recessed windows + AC units
	for wx in [-3.4, 3.4]:
		WorldBuilderUtils.add_recessed_window(rad, Vector3(wx, 4.85,  5.5), 0.0, 1.5, 1.2, false, true)
		WorldBuilderUtils.add_recessed_window(rad, Vector3(wx, 4.85, -5.5), PI,  1.5, 1.2, false, true)
	for wz in [-2.6, 2.6]:
		WorldBuilderUtils.add_recessed_window(rad, Vector3( 5.5, 4.85, wz),  PI * 0.5, 1.5, 1.2, false, true)
		WorldBuilderUtils.add_recessed_window(rad, Vector3(-5.5, 4.85, wz), -PI * 0.5, 1.5, 1.2, false, true)
	WorldBuilderUtils.add_ac_unit(rad, Vector3( 5.5, 2.2, 0.0),  PI * 0.5)
	WorldBuilderUtils.add_ac_unit(rad, Vector3(-5.5, 2.2, 0.0), -PI * 0.5)
	# Tapered radome pedestal with structural collar rings + geodesic radome sphere
	WorldBuilderUtils.add_cylinder(rad, Vector3(0, 8.8, 0), 2.8, 3.4, 4.6, m_white, true, true, 14)
	WorldBuilderUtils.add_cylinder(rad, Vector3(0, 11.05, 0), 3.15, 3.15, 0.35, m_steel, false, false, 14)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.8
	sm.height = 7.6
	sm.radial_segments = 16
	sm.rings = 10
	sm.material = m_white
	dome.mesh = sm
	dome.position = Vector3(0, 13.6, 0)
	rad.add_child(dome)
	# Secondary spinning search radar mast beside radome
	WorldBuilderUtils.add_cylinder(rad, Vector3(4.2, 9.0, 3.5), 0.22, 0.32, 5.2, m_steel, false, false, 8)
	var dish := Node3D.new()
	dish.position = Vector3(4.2, 11.8, 3.5)
	rad.add_child(dish)
	WorldBuilderUtils.add_box(dish, Vector3(0, 0, 0), Vector3(4.2, 0.72, 0.35), m_white, false, false)
	WorldBuilderUtils.add_box(dish, Vector3(0, 0, 0.20), Vector3(3.6, 0.45, 0.08), m_steel, false, false)
	_radar_dish = dish

	# ------------------------------------------------------------------
	# 6. Chua Truong Sa Lon (118, -192) — Authentic Vietnamese temple:
	#    raised stone terrace, front tam cap steps, 2-tier curved tiled
	#    "mai dao cong" roof, crimson round columns on stone plinths,
	#    triple temple doors, circular lattice windows, Cong Tam Quan
	#    with signboard & bronze incense burner emitting incense smoke!
	# ------------------------------------------------------------------
	var pag := Node3D.new()
	pag.name = "TruongSaPagoda"
	pag.position = Vector3(118.0, OceanPhysics.ISLAND_GROUND_Y, -192.0)
	add_child(pag)
	# Raised stone courtyard terrace + granite perimeter coping + front West & South tam cap steps
	WorldBuilderUtils.add_box(pag, Vector3(0.0, 0.28, 0.0), Vector3(26.0, 0.56, 22.0), m_granite, true, false)
	# Smooth walkable stone entry ramp at West Tam Quan Gate so NPCs & NavMesh enter Pagoda courtyard seamlessly
	WorldBuilderUtils.add_ramp(pag, Vector3(-14.6, 0.02, 0.0), Vector3(-12.9, 0.56, 0.0), 3.6, m_granite, 0.22)
	WorldBuilderUtils.add_box(pag, Vector3(0.0, 0.58, -10.85), Vector3(26.0, 0.24, 0.30), m_white, false, false)
	WorldBuilderUtils.add_box(pag, Vector3(0.0, 0.58,  10.85), Vector3(26.0, 0.24, 0.30), m_white, false, false)
	WorldBuilderUtils.add_box(pag, Vector3(12.85, 0.58, 0.0), Vector3(0.30, 0.24, 21.6), m_white, false, false)
	# 3-step ceremonial stone Tam Cap staircase leading up to main temple podium
	var hall_cx := 1.0
	var hall_cz := -1.6
	WorldBuilderUtils.add_box(pag, Vector3(hall_cx, 0.78, hall_cz), Vector3(15.6, 0.44, 11.6), m_granite, true, true)
	for si in range(3):
		var step_y := 0.56 + float(si) * 0.145
		var step_z := hall_cz + 5.8 + float(2 - si) * 0.46
		WorldBuilderUtils.add_box(pag, Vector3(hall_cx, step_y + 0.07, step_z), Vector3(6.8 + float(2 - si) * 0.4, 0.14, 0.48), m_granite, false, false)
	# Dragon-cheek stone step balustrades flanking front Tam Cap steps
	for sx in [-3.75, 3.75]:
		var cheek := WorldBuilderUtils.add_box(pag, Vector3(hall_cx + sx, 0.96, hall_cz + 6.45), Vector3(0.34, 0.54, 1.75), m_granite, false, false)
		cheek.rotation.x = 0.26

	# Main Temple Hall ("Chinh Dien") on podium top Y = 1.00m
	WorldBuilderUtils.add_box(pag, Vector3(hall_cx, 3.15, hall_cz), Vector3(13.8, 4.3, 9.8), m_cream, true, true)
	# Dark-wood corner beams & eave lintels framing temple walls
	WorldBuilderUtils.add_box(pag, Vector3(hall_cx, 5.20, hall_cz), Vector3(14.1, 0.26, 10.1), m_wood, false, false)
	# Peristyle crimson wooden round columns resting on carved granite plinth bases!
	var front_col_z := hall_cz + 5.72
	for cx: float in [-5.4, -2.7, 0.0, 2.7, 5.4]:
		var wx: float = hall_cx + cx
		WorldBuilderUtils.add_box(pag, Vector3(wx, 1.14, front_col_z), Vector3(0.58, 0.28, 0.58), m_granite, false, false)
		WorldBuilderUtils.add_cylinder(pag, Vector3(wx, 3.22, front_col_z), 0.21, 0.25, 3.92, m_red, false, true, 12)
		WorldBuilderUtils.add_box(pag, Vector3(wx, 5.18, front_col_z), Vector3(0.52, 0.22, 0.52), m_gold, false, false)
	# Side veranda crimson columns (West & East flanks)
	for sx in [-7.25, 7.25]:
		for cz in [-2.8, 0.0, 2.8]:
			WorldBuilderUtils.add_box(pag, Vector3(hall_cx + sx, 1.14, hall_cz + cz), Vector3(0.54, 0.26, 0.54), m_granite, false, false)
			WorldBuilderUtils.add_cylinder(pag, Vector3(hall_cx + sx, 3.22, hall_cz + cz), 0.20, 0.23, 3.92, m_red, false, false, 10)
	# Ornate triple wooden/crimson temple doors ("cua buc ban") on South main veranda
	WorldBuilderUtils.add_framed_doorway(pag, Vector3(hall_cx, 1.0, hall_cz + 4.9), 0.0, 2.35, 2.85, true, "temple", false, false)
	WorldBuilderUtils.add_framed_doorway(pag, Vector3(hall_cx - 3.9, 1.0, hall_cz + 4.9), 0.0, 1.65, 2.55, true, "temple", false, false)
	WorldBuilderUtils.add_framed_doorway(pag, Vector3(hall_cx + 3.9, 1.0, hall_cz + 4.9), 0.0, 1.65, 2.55, true, "temple", false, false)
	# Circular latticed Vietnamese temple windows ("cua so chu Tho") on West, East & North facades
	_add_pagoda_round_window(pag, Vector3(hall_cx - 6.92, 3.1, hall_cz - 1.4), -PI * 0.5, 0.85, m_wood, m_gold, m_win)
	_add_pagoda_round_window(pag, Vector3(hall_cx - 6.92, 3.1, hall_cz + 1.8), -PI * 0.5, 0.85, m_wood, m_gold, m_win)
	_add_pagoda_round_window(pag, Vector3(hall_cx + 6.92, 3.1, hall_cz - 1.4),  PI * 0.5, 0.85, m_wood, m_gold, m_win)
	_add_pagoda_round_window(pag, Vector3(hall_cx + 6.92, 3.1, hall_cz + 1.8),  PI * 0.5, 0.85, m_wood, m_gold, m_win)
	_add_pagoda_round_window(pag, Vector3(hall_cx - 3.4, 3.1, hall_cz - 4.92), PI, 0.85, m_wood, m_gold, m_win)
	_add_pagoda_round_window(pag, Vector3(hall_cx + 3.4, 3.1, hall_cz - 4.92), PI, 0.85, m_wood, m_gold, m_win)
	# Sacred Chùa Trường Sa Lớn horizontal lacquer plaque hung beneath front eaves
	WorldBuilderUtils.add_framed_sign(pag, Vector3(hall_cx, 4.62, front_col_z + 0.14), Vector2(4.4, 1.10), "signs/sign_pagoda.png", 0.0, m_gold)
	# 2-Tier Curved Vietnamese Pagoda Roof ("mai dao cong")!
	WorldBuilderUtils.add_curved_pagoda_roof(pag, Vector3(hall_cx, 5.25, hall_cz), 14.4, 10.6, 1.85, m_pagoda, 1.85, 0.85, true, false)
	# Clerestory lantern story ("co diem") between lower & upper curved roof tiers
	WorldBuilderUtils.add_box(pag, Vector3(hall_cx, 7.20, hall_cz), Vector3(10.0, 1.15, 6.6), m_red, false, true)
	WorldBuilderUtils.add_box(pag, Vector3(hall_cx, 7.20, hall_cz), Vector3(10.16, 0.22, 6.76), m_gold, false, false)
	WorldBuilderUtils.add_curved_pagoda_roof(pag, Vector3(hall_cx, 7.75, hall_cz), 10.2, 6.8, 2.05, m_pagoda, 1.50, 0.92, true, true)

	# Cong Tam Quan (3-Bay Arched Temple Entrance Gate facing West at x = -11.5)
	var gate_x := -11.5
	var pillar_zs: PackedFloat32Array = [-5.4, -2.0, 2.0, 5.4]
	for pi in range(pillar_zs.size()):
		var pz := pillar_zs[pi]
		var is_inner := (pi == 1 or pi == 2)
		var ph := 5.6 if is_inner else 4.2
		WorldBuilderUtils.add_box(pag, Vector3(gate_x, 0.56 + 0.22, pz), Vector3(1.42, 0.44, 1.42), m_granite, true, false)
		WorldBuilderUtils.add_box(pag, Vector3(gate_x, 0.56 + ph * 0.5, pz), Vector3(1.08, ph, 1.08), m_cream, true, true)
		WorldBuilderUtils.add_box(pag, Vector3(gate_x, 0.56 + ph - 0.14, pz), Vector3(1.26, 0.26, 1.26), m_trim, false, false)
		# Red decorative column plaques on outer West pillar faces
		WorldBuilderUtils.add_box(pag, Vector3(gate_x - 0.56, 2.55, pz), Vector3(0.06, 2.35, 0.36), m_red, false, false)
		WorldBuilderUtils.add_box(pag, Vector3(gate_x - 0.60, 2.55, pz), Vector3(0.03, 2.15, 0.10), m_gold, false, false)
	# Central arched lintel + upper pavilion box + 3 tiered curved Tam Quan roofs
	WorldBuilderUtils.add_box(pag, Vector3(gate_x, 5.18, 0.0), Vector3(1.12, 1.62, 3.85), m_cream, false, true)
	WorldBuilderUtils.add_box(pag, Vector3(gate_x, 4.18, -3.7), Vector3(0.92, 0.68, 2.85), m_cream, false, false)
	WorldBuilderUtils.add_box(pag, Vector3(gate_x, 4.18,  3.7), Vector3(0.92, 0.68, 2.85), m_cream, false, false)
	# Curved roofs over flanking side bays & tall central Tam Quan pavilion (clear above signboard!)
	WorldBuilderUtils.add_curved_pagoda_roof(pag, Vector3(gate_x, 4.58, -3.7), 1.8, 3.4, 0.95, m_pagoda, 0.72, 0.42, false, false)
	WorldBuilderUtils.add_curved_pagoda_roof(pag, Vector3(gate_x, 4.58,  3.7), 1.8, 3.4, 0.95, m_pagoda, 0.72, 0.42, false, false)
	WorldBuilderUtils.add_curved_pagoda_roof(pag, Vector3(gate_x, 6.14,  0.0), 2.2, 4.6, 1.35, m_pagoda, 0.92, 0.55, true, true)
	# Crisp "CHÙA TRƯỜNG SA LỚN" Tam Quan signboard facing West (outward) & East (courtyard)
	WorldBuilderUtils.add_framed_sign(pag, Vector3(gate_x - 0.58, 4.92, 0.0), Vector2(3.3, 0.82), "signs/sign_pagoda.png", -PI * 0.5, m_gold)
	WorldBuilderUtils.add_framed_sign(pag, Vector3(gate_x + 0.58, 4.92, 0.0), Vector2(3.3, 0.82), "signs/sign_pagoda.png",  PI * 0.5, m_gold)

	# Bronze Courtyard Incense Burner ("Lu Huong Dong") + gentle rising incense smoke (GPUParticles3D, 0 lights!)
	_build_pagoda_incense_burner(pag, Vector3(-4.2, 0.56, 4.6), m_granite, m_bronze, m_gold)
	occluder_boxes.append(AABB(Vector3(111.0, 2.4, -198.0), Vector3(14.0, 5.2, 10.0)))

	# ------------------------------------------------------------------
	# 7. Ngon Hai Dang 30m (86, -192) — Upgraded masonry keeper base,
	#    doorway, observation gallery railings, framed lantern room & beam
	# ------------------------------------------------------------------
	var lh := Node3D.new()
	lh.name = "TruongSaLighthouse"
	lh.position = Vector3(86.0, OceanPhysics.ISLAND_GROUND_Y, -192.0)
	add_child(lh)
	WorldBuilderUtils.add_box(lh, Vector3(0, 1.45, 0), Vector3(10.0, 2.9, 10.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(lh, 10.0, 2.9, 10.0, m_white, 0.45, -1.0)
	WorldBuilderUtils.add_box(lh, Vector3(0, 3.05, 0), Vector3(10.6, 0.30, 10.6), m_roof, false, true)
	# Keeper's entrance doorway facing South forecourt + recessed windows on E/W/N + AC unit
	WorldBuilderUtils.add_framed_doorway(lh, Vector3(0.0, 0.0, 5.0), 0.0, 1.65, 2.35, false, "wood", true, true, 0.48)
	WorldBuilderUtils.add_recessed_window(lh, Vector3( 5.0, 1.65, 0.0),  PI * 0.5, 1.45, 1.20, true, false)
	WorldBuilderUtils.add_recessed_window(lh, Vector3(-5.0, 1.65, 0.0), -PI * 0.5, 1.45, 1.20, true, false)
	WorldBuilderUtils.add_recessed_window(lh, Vector3( 0.0, 1.65, -5.0), PI, 1.60, 1.20, true, false)
	WorldBuilderUtils.add_ac_unit(lh, Vector3(5.0, 1.2, -3.2), PI * 0.5)
	# Banded 30m tapered masonry tower (alternating crisp white & crimson bands + vertical stairwell slits)
	var band_h := 4.9
	for bi in range(5):
		var y_center := 2.9 + (float(bi) + 0.5) * band_h
		var r_bot := lerpf(3.1, 1.82, float(bi) / 5.0)
		var r_top := lerpf(3.1, 1.82, float(bi + 1) / 5.0)
		var b_mat := m_white if (bi % 2 == 0) else m_red
		WorldBuilderUtils.add_cylinder(lh, Vector3(0, y_center, 0), r_top, r_bot, band_h, b_mat, bi == 0, true, 16)
		var r_mid := (r_bot + r_top) * 0.5
		WorldBuilderUtils.add_box(lh, Vector3(0.0, y_center, r_mid + 0.03), Vector3(0.38, 1.05, 0.08), m_win, false, false)
		WorldBuilderUtils.add_box(lh, Vector3(0.0, y_center, -(r_mid + 0.03)), Vector3(0.38, 1.05, 0.08), m_win, false, false)
	# Observation gallery deck (y=27.6m) with real circular safety railing stanchions & top ring
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 27.6, 0), 2.65, 2.18, 0.65, m_granite, false, false, 16)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 28.05, 0), 2.68, 2.68, 0.14, m_steel, false, false, 16)
	for ri in range(12):
		var ang := (float(ri) / 12.0) * TAU
		var px := cos(ang) * 2.52
		var pz := sin(ang) * 2.52
		WorldBuilderUtils.add_cylinder(lh, Vector3(px, 28.58, pz), 0.045, 0.045, 1.05, m_white, false, false, 6)
	var rail_ring := TorusMesh.new()
	rail_ring.inner_radius = 2.47
	rail_ring.outer_radius = 2.57
	rail_ring.rings = 20
	rail_ring.ring_segments = 6
	rail_ring.material = m_white
	var rail_mi := MeshInstance3D.new()
	rail_mi.mesh = rail_ring
	rail_mi.position = Vector3(0.0, 29.08, 0.0)
	rail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lh.add_child(rail_mi)
	# Framed glass lantern room + crimson cupola + golden lightning finial
	_lighthouse_lantern_mat = StandardMaterial3D.new()
	_lighthouse_lantern_mat.albedo_color = Color(1.0, 0.96, 0.80)
	_lighthouse_lantern_mat.emission_enabled = true
	_lighthouse_lantern_mat.emission = Color(1.0, 0.92, 0.62)
	_lighthouse_lantern_mat.emission_energy_multiplier = 0.25
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 29.1, 0), 1.48, 1.48, 2.25, _lighthouse_lantern_mat, false, false, 14)
	for mi_idx in range(8):
		var ang := (float(mi_idx) / 8.0) * TAU
		WorldBuilderUtils.add_box(lh, Vector3(cos(ang) * 1.50, 29.1, sin(ang) * 1.50), Vector3(0.08, 2.25, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 30.9, 0), 0.16, 1.92, 1.65, m_red, false, true, 14)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 32.35, 0), 0.03, 0.07, 1.45, m_gold, false, false, 8)

	# Rotating volumetric lighthouse cones with smooth radial & distance fade (0 dynamic lights!)
	var beam_pivot := Node3D.new()
	beam_pivot.name = "LighthouseBeamPivot"
	beam_pivot.position = Vector3(0.0, 29.1, 0.0)
	lh.add_child(beam_pivot)
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.94, 0.72, 0.12);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.85) * smoothstep(0.0, 0.12, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.6);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader
	for side_dir in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.55
		cone.bottom_radius = 14.0
		cone.height = 145.0
		cone.radial_segments = 28
		cone.rings = 4
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = beam_mat
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = cone
		c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c_mi.position = Vector3(side_dir * 72.5, -3.5, 0.0)
		c_mi.rotation = Vector3(0.0, 0.0, side_dir * (PI * 0.5 - 0.05))
		beam_pivot.add_child(c_mi)
	_lighthouse_beam_pivot = beam_pivot

	# 8. San Bong Chuyen (-16, -153)
	var vb := Node3D.new()
	vb.name = "VolleyballCourt"
	vb.position = Vector3(-16.0, g, -153.0)
	add_child(vb)
	WorldBuilderUtils.add_box(vb, Vector3(0, 0.02, 0), Vector3(18.0, 0.04, 9.6), WorldBuilderUtils.get_mat("court_blue"), false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0, 0.045, 4.6), Vector3(17.6, 0.02, 0.14), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0, 0.045, -4.6), Vector3(17.6, 0.02, 0.14), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0, 1.25, -4.8), Vector3(0.14, 2.5, 0.14), m_steel, true, false)
	WorldBuilderUtils.add_box(vb, Vector3(0, 1.25,  4.8), Vector3(0.14, 2.5, 0.14), m_steel, true, false)
	# Crisp realistic translucent woven-cord volleyball net with top & bottom white canvas tape!
	WorldBuilderUtils.add_box(vb, Vector3(0, 2.45, 0), Vector3(0.055, 0.08, 9.52), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0, 1.54, 0), Vector3(0.045, 0.05, 9.52), m_white, false, false)
	var net_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	net_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for py in range(64):
		for px in range(64):
			var on_line := (px % 16 < 2) or (py % 16 < 2)
			if on_line:
				net_img.set_pixel(px, py, Color(0.95, 0.97, 0.99, 0.72))
			else:
				net_img.set_pixel(px, py, Color(0.92, 0.95, 0.98, 0.05))
	var net_tex := ImageTexture.create_from_image(net_img)
	var net_mat := StandardMaterial3D.new()
	net_mat.albedo_texture = net_tex
	net_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	net_mat.roughness = 0.85
	net_mat.uv1_scale = Vector3(16.0, 2.0, 1.0)
	var net_quad := QuadMesh.new()
	net_quad.size = Vector2(9.48, 0.88)
	net_quad.material = net_mat
	var net_mi := MeshInstance3D.new()
	net_mi.name = "VolleyballWovenNet"
	net_mi.set_meta("no_batch", true)
	net_mi.mesh = net_quad
	net_mi.position = Vector3(0.0, 1.995, 0.0)
	net_mi.rotation.y = PI * 0.5
	net_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vb.add_child(net_mi)

	# ------------------------------------------------------------------
	# 9. Kho Hau Can (42, -136) — Pitched corrugated gable roof, framed
	#    loading/side doors, clerestory windows, AC unit & sign_logistics.png
	# ------------------------------------------------------------------
	var wh := Node3D.new()
	wh.name = "LogisticsWarehouse"
	wh.position = Vector3(42.0, g, -136.0)
	add_child(wh)
	WorldBuilderUtils.add_box(wh, Vector3(0, 3.0, 0), Vector3(20.0, 6.0, 11.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(wh, 20.0, 6.0, 11.0, m_white, 0.48, -1.0)
	WorldBuilderUtils.add_pitched_gable_roof(wh, Vector3(0.0, 6.0, 0.0), 20.0, 11.0, 2.15, WorldBuilderUtils.get_mat("roof_metal"), m_cream, 0.85, true, true)
	# Wide industrial steel double cargo doors (South & West) + clerestory windows on all 4 facades
	WorldBuilderUtils.add_framed_doorway(wh, Vector3(2.8, 0.0, 5.5), 0.0, 3.2, 3.15, true, "steel", true, true, 0.45)
	WorldBuilderUtils.add_framed_doorway(wh, Vector3(-10.0, 0.0, 0.0), -PI * 0.5, 2.4, 2.85, true, "steel", true, true, 0.45)
	WorldBuilderUtils.add_framed_sign(wh, Vector3(2.8, 4.92, 5.54), Vector2(6.2, 1.55), "signs/sign_logistics.png", 0.0, m_gold)
	for wx in [-6.5, -2.5, 7.2]:
		WorldBuilderUtils.add_recessed_window(wh, Vector3(wx, 4.45, 5.5), 0.0, 1.8, 1.0, false, false)
	for wx in [-6.5, 0.0, 6.5]:
		WorldBuilderUtils.add_recessed_window(wh, Vector3(wx, 4.45, -5.5), PI, 1.8, 1.0, false, false)
	for wz in [-2.6, 2.6]:
		WorldBuilderUtils.add_recessed_window(wh, Vector3( 10.0, 4.45, wz),  PI * 0.5, 1.6, 1.0, false, false)
	WorldBuilderUtils.add_ac_unit(wh, Vector3(10.0, 2.4, 0.0), PI * 0.5)
	# Stacked supply crates & container outside SW dock
	WorldBuilderUtils.add_box(wh, Vector3(-6.0, 1.1, 6.8), Vector3(2.2, 2.2, 2.2), WorldBuilderUtils.get_mat("wood_brown"), true, false)
	WorldBuilderUtils.add_box(wh, Vector3(-3.4, 1.1, 6.8), Vector3(2.2, 2.2, 2.2), WorldBuilderUtils.get_mat("container_teal"), true, false)
	occluder_boxes.append(AABB(Vector3(32.5, g, -141.0), Vector3(19.0, 5.8, 10.2)))


func _add_pagoda_round_window(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	radius: float,
	frame_mat: Material,
	lattice_mat: Material,
	glass_mat: Material
) -> void:
	var rw := Node3D.new()
	rw.position = pos
	rw.rotation.y = rot_y
	parent.add_child(rw)
	# Recessed glowing circular glass disc
	var disc := WorldBuilderUtils.add_cylinder(rw, Vector3(0.0, 0.0, 0.04), radius, radius, 0.05, glass_mat, false, false, 16)
	disc.rotation.x = PI * 0.5
	# Carved wooden circular frame torus
	var tor := TorusMesh.new()
	tor.inner_radius = radius - 0.08
	tor.outer_radius = radius + 0.09
	tor.rings = 18
	tor.ring_segments = 8
	tor.material = frame_mat
	var t_mi := MeshInstance3D.new()
	t_mi.mesh = tor
	t_mi.position = Vector3(0.0, 0.0, 0.08)
	t_mi.rotation.x = PI * 0.5
	t_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rw.add_child(t_mi)
	# Traditional golden cross & inner-square Vietnamese temple lattice ("chu Tho")
	WorldBuilderUtils.add_box(rw, Vector3(0.0, 0.0, 0.09), Vector3(radius * 1.85, 0.07, 0.05), lattice_mat, false, false)
	WorldBuilderUtils.add_box(rw, Vector3(0.0, 0.0, 0.09), Vector3(0.07, radius * 1.85, 0.05), lattice_mat, false, false)
	WorldBuilderUtils.add_box(rw, Vector3(0.0, radius * 0.42, 0.09), Vector3(radius * 0.88, 0.06, 0.05), lattice_mat, false, false)
	WorldBuilderUtils.add_box(rw, Vector3(0.0, -radius * 0.42, 0.09), Vector3(radius * 0.88, 0.06, 0.05), lattice_mat, false, false)
	WorldBuilderUtils.add_box(rw, Vector3(radius * 0.42, 0.0, 0.09), Vector3(0.06, radius * 0.88, 0.05), lattice_mat, false, false)
	WorldBuilderUtils.add_box(rw, Vector3(-radius * 0.42, 0.0, 0.09), Vector3(0.06, radius * 0.88, 0.05), lattice_mat, false, false)


func _build_pagoda_incense_burner(
	parent: Node3D,
	pos: Vector3,
	m_granite: Material,
	m_bronze: Material,
	m_gold: Material
) -> void:
	var burner := Node3D.new()
	burner.name = "BronzeIncenseBurner"
	burner.position = pos
	parent.add_child(burner)
	# Carved stepped granite octagonal base
	WorldBuilderUtils.add_cylinder(burner, Vector3(0, 0.16, 0), 1.12, 1.24, 0.32, m_granite, true, false, 8)
	WorldBuilderUtils.add_cylinder(burner, Vector3(0, 0.44, 0), 0.82, 0.96, 0.24, m_granite, false, false, 8)
	# 3 antique bronze tripod legs + bulbous cauldron body + rolled rim + dragon ear handles
	for li in range(3):
		var a := (float(li) / 3.0) * TAU + 0.5
		WorldBuilderUtils.add_cylinder(burner, Vector3(cos(a) * 0.44, 0.78, sin(a) * 0.44), 0.10, 0.13, 0.48, m_bronze, false, false, 8)
	WorldBuilderUtils.add_cylinder(burner, Vector3(0, 1.22, 0), 0.68, 0.56, 0.66, m_bronze, true, true, 14)
	WorldBuilderUtils.add_cylinder(burner, Vector3(0, 1.58, 0), 0.78, 0.72, 0.14, m_bronze, false, false, 14)
	WorldBuilderUtils.add_cylinder(burner, Vector3(0, 1.32, 0), 0.70, 0.70, 0.09, m_gold, false, false, 14)
	for sx in [-1.0, 1.0]:
		WorldBuilderUtils.add_box(burner, Vector3(sx * 0.84, 1.48, 0.0), Vector3(0.22, 0.42, 0.12), m_bronze, false, false)
		WorldBuilderUtils.add_box(burner, Vector3(sx * 0.84, 1.72, 0.0), Vector3(0.14, 0.14, 0.14), m_gold, false, false)
	# Warm glowing incense ash bed + red incense sticks (0 dynamic lights!)
	var ash_mat := StandardMaterial3D.new()
	ash_mat.albedo_color = Color(0.32, 0.30, 0.28)
	ash_mat.roughness = 0.95
	WorldBuilderUtils.add_cylinder(burner, Vector3(0, 1.62, 0), 0.62, 0.62, 0.06, ash_mat, false, false, 12)
	for ix in [-0.12, 0.0, 0.12]:
		WorldBuilderUtils.add_cylinder(burner, Vector3(ix, 1.82, ix * 0.5), 0.014, 0.014, 0.36, WorldBuilderUtils.get_mat("red_crimson"), false, false, 6)

	# Lightweight rising incense smoke wisps (soft radial alpha-fade billboards, zero dark opaque spheres!)
	var smoke := GPUParticles3D.new()
	smoke.name = "IncenseSmoke"
	smoke.position = Vector3(0.0, 2.02, 0.0)
	smoke.amount = 14
	smoke.lifetime = 4.2
	smoke.preprocess = 1.6
	smoke.emitting = true
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visibility_range_end = 85.0
	smoke.visibility_aabb = AABB(Vector3(-2.0, -0.5, -2.0), Vector3(4.0, 5.5, 4.0))

	var fade_grad := Gradient.new()
	fade_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.65, 1.0])
	fade_grad.colors = PackedColorArray([
		Color(0.96, 0.95, 0.92, 0.0),
		Color(0.96, 0.95, 0.92, 0.24),
		Color(0.94, 0.93, 0.90, 0.11),
		Color(0.92, 0.92, 0.90, 0.0),
	])
	var fade_tex := GradientTexture1D.new()
	fade_tex.gradient = fade_grad

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.35))
	scale_curve.add_point(Vector2(0.5, 1.05))
	scale_curve.add_point(Vector2(1.0, 2.10))
	var scale_tex := CurveTexture.new()
	scale_tex.texture_mode = CurveTexture.TEXTURE_MODE_RED
	scale_tex.curve = scale_curve

	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0.14, 1.0, -0.08).normalized()
	pmat.spread = 11.0
	pmat.initial_velocity_min = 0.32
	pmat.initial_velocity_max = 0.58
	pmat.gravity = Vector3(0.05, 0.06, 0.0)
	pmat.damping_min = 0.14
	pmat.damping_max = 0.26
	pmat.scale_min = 0.65
	pmat.scale_max = 1.25
	pmat.scale_curve = scale_tex
	pmat.color_ramp = fade_tex
	smoke.process_material = pmat

	var wisp_grad := Gradient.new()
	wisp_grad.offsets = PackedFloat32Array([0.0, 0.42, 0.78, 1.0])
	wisp_grad.colors = PackedColorArray([
		Color(0.98, 0.97, 0.94, 0.72),
		Color(0.96, 0.95, 0.92, 0.36),
		Color(0.94, 0.93, 0.90, 0.10),
		Color(0.92, 0.92, 0.90, 0.0),
	])
	var wisp_tex := GradientTexture2D.new()
	wisp_tex.width = 64
	wisp_tex.height = 64
	wisp_tex.fill = GradientTexture2D.FILL_RADIAL
	wisp_tex.fill_from = Vector2(0.5, 0.5)
	wisp_tex.fill_to = Vector2(0.98, 0.5)
	wisp_tex.gradient = wisp_grad

	var puff := QuadMesh.new()
	puff.size = Vector2(0.42, 0.42)
	var puff_mat := StandardMaterial3D.new()
	puff_mat.albedo_color = Color(0.96, 0.95, 0.92, 0.65)
	puff_mat.albedo_texture = wisp_tex
	puff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	puff_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	puff_mat.vertex_color_use_as_albedo = true
	puff_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	puff.material = puff_mat
	smoke.draw_pass_1 = puff
	burner.add_child(smoke)


func _build_airfield_and_jog_track() -> void:
	var m_apron := WorldBuilderUtils.get_mat("plaza")
	var m_rwy := WorldBuilderUtils.get_mat("runway_asphalt")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_jog := WorldBuilderUtils.get_mat("jog_track")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")

	# Unified Airfield Concrete Foundation Pad (Y = 2.52, clean 12cm above grass -> 0 Z-fighting!)
	WorldBuilderUtils.add_slab(self, -180.0, 180.0, -347.0, -255.0, OceanPhysics.ISLAND_PLAZA_Y, 0.16, m_apron, false)

	# Runway 09/27: 340m x 24m centered at (0, -326), Y = 2.60 (clean 8cm above foundation)
	var rwy_y := 2.60
	WorldBuilderUtils.add_slab(self, -170.0, 170.0, -338.0, -314.0, rwy_y, 0.08, m_rwy, false)

	# Taxiways linking Runway to Hangar/Apron (clipped at z=-296 & tiered 0.015m -> 0 Z-fighting!)
	WorldBuilderUtils.add_slab(self, -54.0, -38.0, -314.0, -296.0, 2.570, 0.06, m_rwy, false)
	WorldBuilderUtils.add_slab(self, 44.0, 60.0, -314.0, -296.0, 2.570, 0.06, m_rwy, false)
	WorldBuilderUtils.add_slab(self, -58.0, 66.0, -296.0, -284.0, 2.585, 0.06, m_rwy, false)

	# MultiMeshInstance3D: Runway centerline dashes + threshold piano bars
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(1.0, 0.03, 1.0)
	stripe_mesh.material = m_white
	var stripe_xforms: Array[Transform3D] = []
	for ix in range(-148, 152, 18):
		stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(9.0, 1.0, 0.65)), Vector3(float(ix), rwy_y + 0.025, -326.0)))
	for end_x in [-163.0, 163.0]:
		for iz in range(-4, 5):
			if iz == 0:
				continue
			stripe_xforms.append(Transform3D(
				Basis.IDENTITY.scaled(Vector3(9.0, 1.0, 1.1)),
				Vector3(end_x, rwy_y + 0.025, -326.0 + float(iz) * 2.2)
			))
	WorldBuilderUtils.create_multimesh(self, "RunwayMarkingsMultiMesh", stripe_mesh, stripe_xforms, false, 700.0)

	# MultiMeshInstance3D: Runway Edge Lights (1 draw call)
	var light_mesh := CylinderMesh.new()
	light_mesh.top_radius = 0.16
	light_mesh.bottom_radius = 0.22
	light_mesh.height = 0.42
	light_mesh.radial_segments = 8
	light_mesh.material = WorldBuilderUtils.get_mat("beacon_white")
	var light_xforms: Array[Transform3D] = []
	for lx in range(-168, 172, 24):
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(lx), rwy_y + 0.21, -339.2)))
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(lx), rwy_y + 0.21, -312.8)))
	WorldBuilderUtils.create_multimesh(self, "RunwayLightsMultiMesh", light_mesh, light_xforms, false, 750.0)

	# Hangar (-14, -278) — Open-North aviation hangar with pitched metal gable roof, structural steel ribs,
	# clerestory windows, personnel door & crisp sign_hangar.png on North & South gables!
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_blue := WorldBuilderUtils.get_mat("roof_blue")
	var hng := Node3D.new()
	hng.name = "AircraftHangar"
	hng.position = Vector3(-14.0, OceanPhysics.ISLAND_PLAZA_Y, -278.0)
	add_child(hng)
	WorldBuilderUtils.add_box(hng, Vector3(-14.0, 4.8, 0), Vector3(1.6, 9.6, 22.0), m_cream, true, true)
	WorldBuilderUtils.add_box(hng, Vector3( 14.0, 4.8, 0), Vector3(1.6, 9.6, 22.0), m_cream, true, true)
	WorldBuilderUtils.add_box(hng, Vector3(0, 4.8, 10.6), Vector3(29.0, 9.6, 1.4), m_cream, true, true)
	# Overhead aviation fascia lintel across open North hangar bay + side sliding hangar doors
	WorldBuilderUtils.add_box(hng, Vector3(0.0, 9.25, -10.8), Vector3(29.6, 1.1, 0.7), m_blue, false, true)
	WorldBuilderUtils.add_box(hng, Vector3(-11.4, 4.4, -10.85), Vector3(4.0, 8.8, 0.35), m_steel, false, false)
	WorldBuilderUtils.add_box(hng, Vector3( 11.4, 4.4, -10.85), Vector3(4.0, 8.8, 0.35), m_steel, false, false)
	# External structural steel pilasters along East & West flanks + high clerestory windows
	for hz in [-7.5, 0.0, 7.5]:
		WorldBuilderUtils.add_box(hng, Vector3(-14.9, 4.8, hz), Vector3(0.35, 9.6, 0.55), m_steel, false, false)
		WorldBuilderUtils.add_box(hng, Vector3( 14.9, 4.8, hz), Vector3(0.35, 9.6, 0.55), m_steel, false, false)
	for hz in [-3.8, 3.8]:
		WorldBuilderUtils.add_recessed_window(hng, Vector3(-14.8, 7.1, hz), -PI * 0.5, 3.2, 1.25, false, false)
		WorldBuilderUtils.add_recessed_window(hng, Vector3( 14.8, 7.1, hz),  PI * 0.5, 3.2, 1.25, false, false)
	for hx in [-8.0, 0.0, 8.0]:
		WorldBuilderUtils.add_recessed_window(hng, Vector3(hx, 6.9, 11.3), 0.0, 3.4, 1.35, false, false)
	WorldBuilderUtils.add_framed_doorway(hng, Vector3(14.8, 0.0, 6.2), PI * 0.5, 1.75, 2.45, false, "steel", true, true, 0.45)
	WorldBuilderUtils.add_ac_unit(hng, Vector3(14.8, 3.2, -3.5), PI * 0.5)
	# Wide pitched corrugated-metal gable roof (ridge along Z -> gables face North runway & South plaza!)
	WorldBuilderUtils.add_pitched_gable_roof(hng, Vector3(0.0, 9.6, 0.0), 29.6, 22.0, 3.2, m_metal, m_cream, 0.95, false, true)
	# Crisp aviation hangar signboards facing North runway (-Z) & South plaza (+Z)
	WorldBuilderUtils.add_framed_sign(hng, Vector3(0.0, 10.65, -11.08), Vector2(10.0, 2.50), "signs/sign_hangar.png", PI, m_yellow)
	WorldBuilderUtils.add_framed_sign(hng, Vector3(0.0, 10.65,  11.08), Vector2(10.0, 2.50), "signs/sign_hangar.png", 0.0, m_yellow)
	occluder_boxes.append(AABB(Vector3(-28.0, OceanPhysics.ISLAND_PLAZA_Y, -288.5), Vector3(28.0, 9.4, 21.0)))

	# ATC Tower (46, -274) — Grounded tower shaft, stairwell windows, entrance door,
	# cantilevered observation gallery catwalk + railings, glazed cab, hipped cap & spinning radar
	var atc := Node3D.new()
	atc.name = "ATCTower"
	atc.position = Vector3(46.0, OceanPhysics.ISLAND_PLAZA_Y, -274.0)
	add_child(atc)
	WorldBuilderUtils.add_box(atc, Vector3(0, 5.5, 0), Vector3(6.2, 11.0, 6.2), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(atc, 6.2, 11.0, 6.2, m_white, 0.55, 5.5)
	WorldBuilderUtils.add_framed_doorway(atc, Vector3(0.0, 0.0, 3.1), 0.0, 1.55, 2.35, false, "steel", true, true, 0.45)
	for wy in [4.2, 7.6]:
		WorldBuilderUtils.add_recessed_window(atc, Vector3(0.0, wy,  3.1), 0.0, 1.4, 1.3, false, false)
		WorldBuilderUtils.add_recessed_window(atc, Vector3(0.0, wy, -3.1), PI,  1.4, 1.3, false, false)
		WorldBuilderUtils.add_recessed_window(atc, Vector3( 3.1, wy, 0.0),  PI * 0.5, 1.4, 1.3, false, false)
		WorldBuilderUtils.add_recessed_window(atc, Vector3(-3.1, wy, 0.0), -PI * 0.5, 1.4, 1.3, false, false)
	WorldBuilderUtils.add_ac_unit(atc, Vector3(3.1, 2.2, -1.6), PI * 0.5)
	# Cantilevered observation gallery platform + safety railings around 360-deg glass control cab
	WorldBuilderUtils.add_box(atc, Vector3(0, 10.95, 0), Vector3(9.4, 0.40, 9.4), m_white, false, true)
	for s_dir in [-1.0, 1.0]:
		WorldBuilderUtils.add_box(atc, Vector3(0.0, 11.95, s_dir * 4.58), Vector3(9.2, 0.09, 0.09), m_steel, false, false)
		WorldBuilderUtils.add_box(atc, Vector3(s_dir * 4.58, 11.95, 0.0), Vector3(0.09, 0.09, 9.2), m_steel, false, false)
		for ofs in [-4.5, -2.25, 0.0, 2.25, 4.5]:
			WorldBuilderUtils.add_box(atc, Vector3(ofs, 11.55, s_dir * 4.58), Vector3(0.08, 0.85, 0.08), m_white, false, false)
			WorldBuilderUtils.add_box(atc, Vector3(s_dir * 4.58, 11.55, ofs), Vector3(0.08, 0.85, 0.08), m_white, false, false)
	# Glazed 360-degree air traffic control cab with corner mullions + overhanging hipped roof
	WorldBuilderUtils.add_box(atc, Vector3(0, 12.45, 0), Vector3(7.4, 2.6, 7.4), m_glass, true, true)
	for sx in [-3.72, 3.72]:
		for sz in [-3.72, 3.72]:
			WorldBuilderUtils.add_box(atc, Vector3(sx, 12.45, sz), Vector3(0.24, 2.75, 0.24), m_white, false, false)
	WorldBuilderUtils.add_hip_roof(atc, Vector3(0.0, 13.78, 0.0), 8.2, 8.2, 1.35, m_blue, 0.90, true)
	# Rooftop aviation comms mast & spinning ATC radar bar
	WorldBuilderUtils.add_cylinder(atc, Vector3(0, 15.65, 0), 0.14, 0.20, 1.35, m_steel, false, false, 8)
	var atc_rad := Node3D.new()
	atc_rad.position = Vector3(0, 16.45, 0)
	atc.add_child(atc_rad)
	WorldBuilderUtils.add_box(atc_rad, Vector3(0, 0, 0), Vector3(3.4, 0.45, 0.30), m_white, false, false)
	WorldBuilderUtils.add_box(atc_rad, Vector3(0, 0, 0.18), Vector3(2.8, 0.26, 0.08), m_yellow, false, false)
	_atc_radar = atc_rad

	# Helipad H (128, -266)
	var heli := Node3D.new()
	heli.name = "HelipadH"
	heli.position = Vector3(128.0, OceanPhysics.ISLAND_PLAZA_Y, -266.0)
	add_child(heli)
	WorldBuilderUtils.add_cylinder(heli, Vector3(0, 0.08, 0), 11.5, 11.8, 0.16, m_rwy, false, false, 24)
	WorldBuilderUtils.add_cylinder(heli, Vector3(0, 0.165, 0), 9.6, 9.6, 0.02, m_yellow, false, false, 24)
	WorldBuilderUtils.add_cylinder(heli, Vector3(0, 0.172, 0), 8.9, 8.9, 0.02, m_rwy, false, false, 24)
	# Bold Yellow 'H'
	WorldBuilderUtils.add_box(heli, Vector3(-2.6, 0.185, 0), Vector3(1.1, 0.02, 7.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(heli, Vector3( 2.6, 0.185, 0), Vector3(1.1, 0.02, 7.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(heli, Vector3( 0.0, 0.185, 0), Vector3(5.6, 0.02, 1.1), m_yellow, false, false)

	# 1.05km Closed Perimeter Jogging Track (x in [-186,+186], z in [-356,-250], Y = 2.495 -> 0 Z-fighting!)
	var track_y := OceanPhysics.ISLAND_JOG_TRACK_Y
	var half_w := 1.8
	var n := JOG_TRACK_POINTS.size()
	var total_len := 0.0
	var post_xforms: Array[Transform3D] = []
	var next_marker_dist := 100.0

	for i in range(n):
		var a := JOG_TRACK_POINTS[i]
		var b := JOG_TRACK_POINTS[(i + 1) % n]
		var seg := b - a
		var seg_len := seg.length()
		var mid := (a + b) * 0.5
		var yaw := atan2(seg.x, seg.y)

		var seg_y := track_y + (0.015 if (i % 2 == 1) else 0.0)
		var bm := BoxMesh.new()
		bm.size = Vector3(half_w * 2.0, 0.04, seg_len + half_w * 1.4)
		bm.material = m_jog
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = Vector3(mid.x, seg_y - 0.02, mid.y)
		mi.rotation.y = yaw
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

		# Place distance marker posts every 100m (10 posts around the 1.05km loop)
		var seg_dir := seg / maxf(seg_len, 0.01)
		var side_n := Vector2(-seg_dir.y, seg_dir.x)
		while next_marker_dist <= total_len + seg_len and post_xforms.size() < 10:
			var frac := (next_marker_dist - total_len) / maxf(seg_len, 0.01)
			var pt := a.lerp(b, frac) + side_n * 2.4
			# Shift any white distance marker post that lands in front of the old/new Airfield Gate approach cleanly to roadside!
			if pt.y > -256.0 and pt.y < -244.0 and pt.x >= -12.0 and pt.x <= 36.0:
				pt = Vector2(-14.0, -246.4)
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(pt.x, track_y + 0.55, pt.y)))
			next_marker_dist += 100.0
		total_len += seg_len

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.24, 1.1, 0.24)
	post_mesh.material = m_white
	WorldBuilderUtils.create_multimesh(self, "JogTrackMarkersMultiMesh", post_mesh, post_xforms, false, 320.0)
