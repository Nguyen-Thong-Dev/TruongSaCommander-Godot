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


func _process(delta: float) -> void:
	_anim_t += delta
	if _flag_cloth != null:
		var wind := 0.8 + GameState.wind_strength * 1.4
		_flag_cloth.rotation.y = sin(_anim_t * 2.8 * wind) * (0.12 + GameState.wind_strength * 0.08)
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
	var sectors := 112
	var t_rings: PackedFloat32Array = [
		0.0, 0.25, 0.55, 0.78, 0.896, 0.916, 0.942, 0.985, 1.035, 1.08, 1.18, 1.32
	]

	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	var c_grass := Color(0.16, 0.40, 0.14)
	var c_seawall := Color(0.66, 0.67, 0.65)
	var c_sand := Color(0.84, 0.76, 0.56)
	var c_wet_sand := Color(0.62, 0.58, 0.44)

	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y

	# Center vertex (index 0)
	verts.append(Vector3(cx, OceanPhysics.ISLAND_GROUND_Y, cz))
	colors.append(c_grass)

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

			var col := c_grass
			if t <= 0.88:
				col = c_grass
			elif t <= 0.942:
				col = c_seawall
			elif t <= 1.06:
				col = c_sand
			else:
				col = c_wet_sand
			colors.append(col)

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
		st.set_color(colors[idx])
		st.add_vertex(verts[idx])
	st.generate_normals()
	var terrain_mesh := st.commit()

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.90
	terrain_mesh.surface_set_material(0, mat)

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

	# Central Military Parade Plaza x in [-57, 57], z in [-232, -108]
	WorldBuilderUtils.add_slab(self, -57.0, 57.0, -232.0, -108.0, py, 0.14, m_plaza, false)

	# East-West Island Spine Avenue z in [-199, -193] linking Town <-> Plaza <-> Pagoda & Lighthouse
	WorldBuilderUtils.add_slab(self, -210.0, 150.0, -199.5, -192.5, ry, 0.10, m_road, false)

	# Connector paths to Pagoda (118, -192), Lighthouse (86, -192), Warehouse (42, -136), Radar (-64, -226)
	WorldBuilderUtils.add_slab(self, 57.0, 128.0, -198.0, -186.0, ry, 0.10, m_conc, false)
	WorldBuilderUtils.add_slab(self, 78.0, 94.0, -206.0, -178.0, ry, 0.10, m_conc, false)
	WorldBuilderUtils.add_slab(self, -72.0, -56.0, -232.0, -216.0, ry, 0.10, m_conc, false)
	# Walkway leading to Chief's House Reserved SE Coastal Plot edge (stops cleanly outside x=108)
	WorldBuilderUtils.add_slab(self, 57.0, 107.0, -128.0, -121.0, ry, 0.10, m_conc, false)

	# North-South connector from Plaza to Airfield Apron
	WorldBuilderUtils.add_slab(self, -10.0, 10.0, -268.0, -232.0, ry, 0.10, m_road, false)

	# South Causeway linking Plaza South (0, -108) out across lagoon to Main Naval Pier (x in [10, 26], z = -10)
	WorldBuilderUtils.add_box(
		self,
		Vector3(14.0, (OceanPhysics.ISLAND_PLAZA_Y - 3.0) * 0.5, -59.0),
		Vector3(16.0, OceanPhysics.ISLAND_PLAZA_Y + 3.0, 98.0),
		m_conc,
		true,
		false,
		"SouthNavalCauseway"
	)
	# Smooth walkable ramp from Causeway (y=2.47 at z=-16) up to Naval Pier deck (y=2.85 at z=-10)
	WorldBuilderUtils.add_ramp(
		self,
		Vector3(14.0, py, -18.0),
		Vector3(14.0, OceanPhysics.ISLAND_PIER_Y, -9.5),
		16.0,
		m_conc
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
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	# 1. Cot Moc Chu Quyen (0, -138)
	var mon := Node3D.new()
	mon.name = "SovereigntyMonument"
	mon.position = Vector3(0.0, g, -138.0)
	add_child(mon)
	WorldBuilderUtils.add_box(mon, Vector3(0, 0.4, 0), Vector3(7.6, 0.8, 7.6), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 1.15, 0), Vector3(5.2, 0.7, 5.2), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 5.6, 0), Vector3(2.1, 8.2, 2.1), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0, 10.1, 0), Vector3(1.1, 1.2, 1.1), m_gold, false, false)
	# Red sovereignty plaque + golden emblem facing South
	WorldBuilderUtils.add_box(mon, Vector3(0, 5.2, 1.09), Vector3(1.45, 2.4, 0.08), m_red, false, false)
	WorldBuilderUtils.add_cylinder(mon, Vector3(0, 7.4, 1.09), 0.45, 0.45, 0.08, m_gold, false, false, 12)

	# 2. Cot Co To Quoc 19.5m (0, -155)
	var fp := Node3D.new()
	fp.name = "NationalFlagpole"
	fp.position = Vector3(0.0, g, -155.0)
	add_child(fp)
	WorldBuilderUtils.add_box(fp, Vector3(0, 0.45, 0), Vector3(6.4, 0.9, 6.4), m_white, true, true)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0, 9.75, 0), 0.11, 0.24, 19.5, m_white, true, true, 10)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0, 19.65, 0), 0.22, 0.22, 0.25, m_gold, false, false, 10)
	var flag_pivot := Node3D.new()
	flag_pivot.name = "FlagCloth"
	flag_pivot.position = Vector3(0.0, 17.6, 0.0)
	fp.add_child(flag_pivot)
	var flag_mat := m_red.duplicate() as StandardMaterial3D
	flag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	WorldBuilderUtils.add_box(flag_pivot, Vector3(2.3, 0, 0), Vector3(4.5, 3.0, 0.06), flag_mat, false, true)
	WorldBuilderUtils.add_box(flag_pivot, Vector3(2.3, 0, 0), Vector3(0.95, 0.95, 0.11), m_gold, false, false)
	_flag_cloth = flag_pivot

	# 3. Dai Chi Huy (0, -218)
	var hq := Node3D.new()
	hq.name = "CommandHQ"
	hq.position = Vector3(0.0, g, -218.0)
	add_child(hq)
	WorldBuilderUtils.add_box(hq, Vector3(0, 4.8, 0), Vector3(32.0, 9.6, 15.0), m_cream, true, true)
	WorldBuilderUtils.add_box(hq, Vector3(0, 10.3, 0), Vector3(34.5, 1.5, 17.2), m_roof, false, true)
	WorldBuilderUtils.add_box(hq, Vector3(0, 2.5, 8.6), Vector3(10.0, 5.0, 2.4), m_white, true, true)
	WorldBuilderUtils.add_box(hq, Vector3(0, 5.4, 8.6), Vector3(11.0, 0.6, 3.2), m_roof, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0, 6.9, 7.6), Vector3(16.0, 1.2, 0.2), m_red, false, false)
	# Glowing windows front & back
	for wx in [-11.0, -6.5, 6.5, 11.0]:
		WorldBuilderUtils.add_box(hq, Vector3(wx, 2.8, 7.55), Vector3(2.2, 1.6, 0.12), m_win, false, false)
		WorldBuilderUtils.add_box(hq, Vector3(wx, 6.8, 7.55), Vector3(2.2, 1.6, 0.12), m_win, false, false)
	occluder_boxes.append(AABB(Vector3(-15.5, g, -225.0), Vector3(31.0, 9.4, 14.2)))

	# 4. Nha Khach Thu Do (-46, -172)
	var gh := Node3D.new()
	gh.name = "CapitalGuestHouse"
	gh.position = Vector3(-46.0, g, -172.0)
	add_child(gh)
	WorldBuilderUtils.add_box(gh, Vector3(0, 4.1, 0), Vector3(20.0, 8.2, 13.0), m_cream, true, true)
	WorldBuilderUtils.add_box(gh, Vector3(0, 8.85, 0), Vector3(22.0, 1.3, 14.8), m_roof, false, true)
	WorldBuilderUtils.add_box(gh, Vector3(10.6, 2.0, 0), Vector3(1.8, 4.0, 5.6), m_white, false, false)
	for wz in [-3.5, 3.5]:
		WorldBuilderUtils.add_box(gh, Vector3(10.06, 5.6, wz), Vector3(0.12, 1.5, 2.2), m_win, false, false)
	occluder_boxes.append(AABB(Vector3(-55.5, g, -178.0), Vector3(19.0, 8.0, 12.2)))

	# 5. Tram Radar (-64, -226)
	var rad := Node3D.new()
	rad.name = "RadarStation"
	rad.position = Vector3(-64.0, g, -226.0)
	add_child(rad)
	WorldBuilderUtils.add_box(rad, Vector3(0, 3.2, 0), Vector3(11.0, 6.4, 11.0), m_conc, true, true)
	WorldBuilderUtils.add_cylinder(rad, Vector3(0, 8.6, 0), 2.8, 3.4, 4.6, m_white, true, true, 12)
	# Geodesic white radome sphere
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.8
	sm.height = 7.6
	sm.radial_segments = 14
	sm.rings = 8
	sm.material = m_white
	dome.mesh = sm
	dome.position = Vector3(0, 13.4, 0)
	rad.add_child(dome)
	# Secondary spinning search radar mast beside radome
	WorldBuilderUtils.add_cylinder(rad, Vector3(4.2, 8.8, 3.5), 0.25, 0.35, 5.2, m_steel, false, false, 8)
	var dish := Node3D.new()
	dish.position = Vector3(4.2, 11.6, 3.5)
	rad.add_child(dish)
	WorldBuilderUtils.add_box(dish, Vector3(0, 0, 0), Vector3(4.2, 0.7, 0.35), m_white, false, false)
	_radar_dish = dish

	# 6. Chua Truong Sa (118, -192)
	var pag := Node3D.new()
	pag.name = "TruongSaPagoda"
	pag.position = Vector3(118.0, OceanPhysics.ISLAND_GROUND_Y, -192.0)
	add_child(pag)
	# Courtyard stone pad
	WorldBuilderUtils.add_box(pag, Vector3(0, 0.35, 0), Vector3(26.0, 0.7, 22.0), m_conc, true, false)
	# Main temple hall & layered curved roofs
	WorldBuilderUtils.add_box(pag, Vector3(0, 2.8, -1.5), Vector3(14.0, 4.4, 10.0), m_cream, true, true)
	WorldBuilderUtils.add_box(pag, Vector3(0, 5.4, -1.5), Vector3(17.5, 1.1, 13.0), m_pagoda, false, true)
	WorldBuilderUtils.add_box(pag, Vector3(0, 6.7, -1.5), Vector3(13.0, 1.3, 9.0), m_pagoda, false, true)
	WorldBuilderUtils.add_box(pag, Vector3(0, 7.65, -1.5), Vector3(13.6, 0.4, 0.6), m_gold, false, false)
	# Four crimson temple columns
	for cx in [-5.2, -2.0, 2.0, 5.2]:
		WorldBuilderUtils.add_cylinder(pag, Vector3(cx, 2.6, 4.1), 0.24, 0.28, 4.2, m_red, false, false, 8)
	# Tam Quan entrance gate facing West toward plaza
	WorldBuilderUtils.add_box(pag, Vector3(-11.5, 2.8, -3.2), Vector3(1.2, 5.0, 1.2), m_cream, true, false)
	WorldBuilderUtils.add_box(pag, Vector3(-11.5, 2.8,  3.2), Vector3(1.2, 5.0, 1.2), m_cream, true, false)
	WorldBuilderUtils.add_box(pag, Vector3(-11.5, 5.6,  0.0), Vector3(2.4, 1.0, 8.6), m_pagoda, false, true)
	occluder_boxes.append(AABB(Vector3(111.0, 2.4, -198.0), Vector3(14.0, 5.2, 10.0)))

	# 7. Ngon Hai Dang 30m (86, -192) with rotating night volumetric light beam (0 Point/SpotLight!)
	var lh := Node3D.new()
	lh.name = "TruongSaLighthouse"
	lh.position = Vector3(86.0, OceanPhysics.ISLAND_GROUND_Y, -192.0)
	add_child(lh)
	WorldBuilderUtils.add_box(lh, Vector3(0, 1.2, 0), Vector3(10.0, 2.4, 10.0), m_cream, true, true)
	# Banded 30m tower (alternating white & crimson bands)
	var band_h := 5.0
	for bi in range(5):
		var y_center := 2.4 + (float(bi) + 0.5) * band_h
		var r_bot := lerpf(3.1, 1.8, float(bi) / 5.0)
		var r_top := lerpf(3.1, 1.8, float(bi + 1) / 5.0)
		var b_mat := m_white if (bi % 2 == 0) else m_red
		WorldBuilderUtils.add_cylinder(lh, Vector3(0, y_center, 0), r_top, r_bot, band_h, b_mat, bi == 0, true, 16)
	# Observation gallery & lantern dome reaching ~30m
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 27.6, 0), 2.5, 2.2, 0.6, m_steel, false, false, 16)
	_lighthouse_lantern_mat = StandardMaterial3D.new()
	_lighthouse_lantern_mat.albedo_color = Color(1.0, 0.96, 0.80)
	_lighthouse_lantern_mat.emission_enabled = true
	_lighthouse_lantern_mat.emission = Color(1.0, 0.92, 0.62)
	_lighthouse_lantern_mat.emission_energy_multiplier = 0.25
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 29.0, 0), 1.45, 1.45, 2.2, _lighthouse_lantern_mat, false, false, 14)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0, 30.8, 0), 0.15, 1.85, 1.6, m_red, false, true, 14)

	# Rotating volumetric lighthouse cones with smooth radial & distance fade (0 dynamic lights!)
	var beam_pivot := Node3D.new()
	beam_pivot.name = "LighthouseBeamPivot"
	beam_pivot.position = Vector3(0.0, 29.0, 0.0)
	lh.add_child(beam_pivot)
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.94, 0.68, 0.34);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.65) * smoothstep(0.0, 0.08, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.4);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader
	for side_dir in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.55
		cone.bottom_radius = 15.0
		cone.height = 145.0
		cone.radial_segments = 16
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
	WorldBuilderUtils.add_box(vb, Vector3(0, 2.0, 0), Vector3(0.06, 0.95, 9.5), m_white, false, false)

	# 9. Kho Hau Can (42, -136)
	var wh := Node3D.new()
	wh.name = "LogisticsWarehouse"
	wh.position = Vector3(42.0, g, -136.0)
	add_child(wh)
	WorldBuilderUtils.add_box(wh, Vector3(0, 3.0, 0), Vector3(20.0, 6.0, 11.0), m_cream, true, true)
	WorldBuilderUtils.add_box(wh, Vector3(0, 6.5, 0), Vector3(21.4, 1.1, 12.2), WorldBuilderUtils.get_mat("roof_metal"), false, true)
	WorldBuilderUtils.add_box(wh, Vector3(-6.0, 1.1, 6.8), Vector3(2.2, 2.2, 2.2), WorldBuilderUtils.get_mat("wood_brown"), true, false)
	WorldBuilderUtils.add_box(wh, Vector3(-3.4, 1.1, 6.8), Vector3(2.2, 2.2, 2.2), WorldBuilderUtils.get_mat("container_teal"), true, false)
	occluder_boxes.append(AABB(Vector3(32.5, g, -141.0), Vector3(19.0, 5.8, 10.2)))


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

	# Taxiways linking Runway to Hangar/Apron (Y = 2.57)
	WorldBuilderUtils.add_slab(self, -54.0, -38.0, -314.0, -284.0, 2.57, 0.06, m_rwy, false)
	WorldBuilderUtils.add_slab(self, 44.0, 60.0, -314.0, -284.0, 2.57, 0.06, m_rwy, false)
	WorldBuilderUtils.add_slab(self, -58.0, 66.0, -296.0, -284.0, 2.57, 0.06, m_rwy, false)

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

	# Hangar (-14, -278)
	var hng := Node3D.new()
	hng.name = "AircraftHangar"
	hng.position = Vector3(-14.0, OceanPhysics.ISLAND_PLAZA_Y, -278.0)
	add_child(hng)
	WorldBuilderUtils.add_box(hng, Vector3(-14.0, 4.8, 0), Vector3(1.6, 9.6, 22.0), m_cream, true, true)
	WorldBuilderUtils.add_box(hng, Vector3( 14.0, 4.8, 0), Vector3(1.6, 9.6, 22.0), m_cream, true, true)
	WorldBuilderUtils.add_box(hng, Vector3(0, 4.8, 10.6), Vector3(29.0, 9.6, 1.4), m_cream, true, true)
	WorldBuilderUtils.add_box(hng, Vector3(0, 10.2, 0), Vector3(31.0, 1.8, 23.0), m_metal, true, true)
	occluder_boxes.append(AABB(Vector3(-28.0, OceanPhysics.ISLAND_PLAZA_Y, -288.5), Vector3(28.0, 9.4, 21.0)))

	# ATC Tower (46, -274)
	var atc := Node3D.new()
	atc.name = "ATCTower"
	atc.position = Vector3(46.0, OceanPhysics.ISLAND_PLAZA_Y, -274.0)
	add_child(atc)
	WorldBuilderUtils.add_box(atc, Vector3(0, 5.5, 0), Vector3(6.2, 11.0, 6.2), m_cream, true, true)
	WorldBuilderUtils.add_box(atc, Vector3(0, 12.2, 0), Vector3(7.6, 2.6, 7.6), m_glass, true, true)
	WorldBuilderUtils.add_box(atc, Vector3(0, 13.8, 0), Vector3(8.6, 0.7, 8.6), m_metal, false, true)
	var atc_rad := Node3D.new()
	atc_rad.position = Vector3(0, 15.2, 0)
	atc.add_child(atc_rad)
	WorldBuilderUtils.add_box(atc_rad, Vector3(0, 0, 0), Vector3(3.4, 0.45, 0.3), m_white, false, false)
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

		var bm := BoxMesh.new()
		bm.size = Vector3(half_w * 2.0, 0.04, seg_len + half_w * 1.4)
		bm.material = m_jog
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.position = Vector3(mid.x, track_y - 0.02, mid.y)
		mi.rotation.y = yaw
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

		# Place distance marker posts every 100m (10 posts around the 1.05km loop)
		var seg_dir := seg / maxf(seg_len, 0.01)
		var side_n := Vector2(-seg_dir.y, seg_dir.x)
		while next_marker_dist <= total_len + seg_len and post_xforms.size() < 10:
			var frac := (next_marker_dist - total_len) / maxf(seg_len, 0.01)
			var pt := a.lerp(b, frac) + side_n * 2.4
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(pt.x, track_y + 0.55, pt.y)))
			next_marker_dist += 100.0
		total_len += seg_len

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.24, 1.1, 0.24)
	post_mesh.material = m_white
	WorldBuilderUtils.create_multimesh(self, "JogTrackMarkersMultiMesh", post_mesh, post_xforms, false, 320.0)
