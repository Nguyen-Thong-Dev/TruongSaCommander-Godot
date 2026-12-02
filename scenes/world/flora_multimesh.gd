extends Node3D
class_name FloraMultiMesh

## 100% GPU MultiMeshInstance3D Native Truong Sa Flora System (~12 draw calls for 600+ elements):
## 1. Cay Bang Vuong (glossy bright-under-canopy leaves, hanging square fruits, night-blooming glowing flowers 18:30-05:30)
## 2. Cay Phong Ba (wind-sculpted coastal trees along seawall)
## 3. Rung Phi Lao (tall casuarina windbreaks swaying in GPU breeze)
## 4. Cay Dua bien (curved coastal coconut palms)
## 5. Rau Muong Bien (creeping coral-sand vines with violet-pink blossoms)

var _wind_materials: Array[ShaderMaterial] = []
var _bang_vuong_flower_mat: ShaderMaterial = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1892026
	_build_bang_vuong()
	_build_phong_ba()
	_build_phi_lao()
	_build_coconut_palms()
	_build_rau_muong_bien()
	_sync_shader_uniforms()


func _process(_delta: float) -> void:
	_sync_shader_uniforms()


func _sync_shader_uniforms() -> void:
	var t := OceanPhysics.ocean_time
	var wind := GameState.wind_strength
	for mat in _wind_materials:
		mat.set_shader_parameter("u_time", t)
		mat.set_shader_parameter("u_wind_strength", wind)
	if _bang_vuong_flower_mat != null:
		_bang_vuong_flower_mat.set_shader_parameter("u_night_bloom", GameState.bang_vuong_bloom)


func _make_wind_mat(
	base_col: Color,
	under_col: Color,
	sway_amp: float,
	sway_freq: float,
	rough: float = 0.68,
	under_amt: float = 0.24,
	bloom_boost: float = 0.0,
	bloom_emit: float = 0.0,
	bloom_col: Color = Color(1.0, 0.90, 0.94)
) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/foliage_wind.gdshader")
	mat.set_shader_parameter("u_base_color", base_col)
	mat.set_shader_parameter("u_under_bounce_color", under_col)
	mat.set_shader_parameter("u_under_bounce_amount", under_amt)
	mat.set_shader_parameter("u_sway_amp", sway_amp)
	mat.set_shader_parameter("u_sway_freq", sway_freq)
	mat.set_shader_parameter("u_roughness", rough)
	mat.set_shader_parameter("u_bloom_scale_boost", bloom_boost)
	mat.set_shader_parameter("u_bloom_emission", bloom_emit)
	mat.set_shader_parameter("u_bloom_color", bloom_col)
	_wind_materials.append(mat)
	return mat


func _is_clear_for_tree(wx: float, wz: float) -> bool:
	# Strictly preserve SE Chief's House coastal plot (120, -124) [x in [108,132], z in [-134,-114]]
	if OceanPhysics.is_inside_chief_house_reserve(wx, wz, 5.5):
		return false
	# Keep Central Parade Plaza, Airfield & Jogging Track interior clear
	if wx > -56.0 and wx < 56.0 and wz > -230.0 and wz < -110.0:
		return false
	if wx > -190.0 and wx < 190.0 and wz > -360.0 and wz < -246.0:
		return false
	# Keep main E-W avenue z in [-202, -190] & Town N-S avenue x in [-149, -135] clear
	if absf(wz - (-196.0)) < 6.5 and wx > -230.0 and wx < 155.0:
		return false
	if absf(wx - (-142.0)) < 7.0 and wz > -246.0 and wz < -140.0:
		return false
	# Keep Wave 2 military bases, defense batteries, Helipad H & CommanderJeep spawn clear of trees
	if wx >= 145.0 and wx <= 249.0 and wz >= -248.5 and wz <= -147.5:
		return false
	if wx >= -236.0 and wx <= -200.0 and wz >= -302.0 and wz <= -270.0:
		return false
	if wx >= 194.0 and wx <= 230.0 and wz >= -302.0 and wz <= -270.0:
		return false
	if wx >= 150.0 and wx <= 186.0 and wz >= -146.0 and wz <= -114.0:
		return false
	var dx_hp := wx - 128.0
	var dz_hp := wz + 266.0
	if dx_hp * dx_hp + dz_hp * dz_hp < 16.0 * 16.0:
		return false
	var dx_jp := wx - 108.0
	var dz_jp := wz + 135.0
	if dx_jp * dx_jp + dz_jp * dz_jp < 6.0 * 6.0:
		return false
	return true


func _build_bang_vuong() -> void:
	# 20 Iconic Truong Sa Bang Vuong trees framing plaza edges, pagoda, guest house & town lanes
	var tree_spots: Array[Vector2] = [
		Vector2(-60.0, -142.0), Vector2(-60.0, -184.0), Vector2(-60.0, -206.0),
		Vector2(62.0, -142.0), Vector2(62.0, -172.0), Vector2(62.0, -212.0),
		Vector2(98.0, -174.0), Vector2(102.0, -210.0), Vector2(136.0, -176.0),
		Vector2(138.0, -208.0), Vector2(-84.0, -162.0), Vector2(-84.0, -208.0),
		Vector2(-114.0, -206.0), Vector2(-156.0, -206.0), Vector2(-156.0, -184.0),
		Vector2(-190.0, -212.0), Vector2(-190.0, -176.0), Vector2(-232.0, -196.0),
		Vector2(-32.0, -104.0), Vector2(46.0, -106.0),
	]

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.24
	trunk_mesh.bottom_radius = 0.44
	trunk_mesh.height = 3.4
	trunk_mesh.radial_segments = 8
	trunk_mesh.material = WorldBuilderUtils.get_mat("wood_brown")

	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 2.7
	canopy_mesh.height = 2.9
	canopy_mesh.radial_segments = 12
	canopy_mesh.rings = 6
	canopy_mesh.material = _make_wind_mat(
		Color(0.18, 0.56, 0.22),
		Color(0.38, 0.74, 0.34), # Bright luminous under-canopy bounce
		0.11, 1.35, 0.52, 0.42
	)

	# Authentic square lantern fruit (Qua Bang Vuong) — 4-sided pyramid prism
	var fruit_mesh := CylinderMesh.new()
	fruit_mesh.top_radius = 0.08
	fruit_mesh.bottom_radius = 0.22
	fruit_mesh.height = 0.36
	fruit_mesh.radial_segments = 4
	fruit_mesh.material = _make_wind_mat(
		Color(0.46, 0.64, 0.24),
		Color(0.58, 0.72, 0.30),
		0.14, 1.6, 0.58, 0.25
	)

	# Night-blooming Hoa Bang Vuong star clusters (open & glow 18:30-05:30!)
	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.34
	flower_mesh.height = 0.42
	flower_mesh.radial_segments = 7
	flower_mesh.rings = 4
	_bang_vuong_flower_mat = _make_wind_mat(
		Color(0.98, 0.94, 0.96),
		Color(1.0, 0.84, 0.90),
		0.15, 1.9, 0.42, 0.32,
		0.95, 2.85, Color(1.0, 0.86, 0.95)
	)
	flower_mesh.material = _bang_vuong_flower_mat

	var trunk_xf: Array[Transform3D] = []
	var canopy_xf: Array[Transform3D] = []
	var canopy_col := PackedColorArray()
	var fruit_xf: Array[Transform3D] = []
	var flower_xf: Array[Transform3D] = []
	var flower_col := PackedColorArray()

	var gy := OceanPhysics.ISLAND_GROUND_Y
	for sp in tree_spots:
		var sc := _rng.randf_range(0.92, 1.24)
		var yaw := _rng.randf_range(0.0, TAU)
		trunk_xf.append(Transform3D(
			Basis.from_euler(Vector3(0, yaw, _rng.randf_range(-0.08, 0.08))).scaled(Vector3(sc, sc, sc)),
			Vector3(sp.x, gy + 1.65 * sc, sp.y)
		))

		# Multi-lobe broad Bang Vuong umbrella crown (3 overlapping domes per tree)
		var base_tint := Color(
			_rng.randf_range(0.92, 1.08),
			_rng.randf_range(0.94, 1.08),
			_rng.randf_range(0.90, 1.05)
		)
		var lobes: Array[Vector3] = [
			Vector3(0.0, 3.6, 0.0),
			Vector3(1.5, 3.1, 0.9),
			Vector3(-1.4, 3.2, -0.8),
		]
		for li in range(lobes.size()):
			var lp := lobes[li].rotated(Vector3.UP, yaw) * sc
			var ls := (1.12 if li == 0 else 0.82) * sc
			canopy_xf.append(Transform3D(
				Basis.IDENTITY.scaled(Vector3(ls * 1.15, ls * 0.78, ls * 1.15)),
				Vector3(sp.x + lp.x, gy + lp.y, sp.y + lp.z)
			))
			canopy_col.append(base_tint)

		# 6 hanging square fruits tucked under each tree canopy
		for fi in range(6):
			var fa := (float(fi) / 6.0) * TAU + yaw
			var fr := _rng.randf_range(1.3, 2.5) * sc
			fruit_xf.append(Transform3D(
				Basis.from_euler(Vector3(0, fa, 0)).scaled(Vector3.ONE * sc),
				Vector3(sp.x + cos(fa) * fr, gy + 2.45 * sc, sp.y + sin(fa) * fr)
			))

		# 14 nocturnal Hoa Bang Vuong blossom clusters crowning outer canopy rim per tree
		for bi in range(14):
			var ba := (float(bi) / 14.0) * TAU + _rng.randf_range(-0.18, 0.18)
			var br := _rng.randf_range(2.1, 3.6) * sc
			var by := _rng.randf_range(3.3, 4.9) * sc
			flower_xf.append(Transform3D(
				Basis.IDENTITY.scaled(Vector3.ONE * _rng.randf_range(0.85, 1.3)),
				Vector3(sp.x + cos(ba) * br, gy + by, sp.y + sin(ba) * br)
			))
			flower_col.append(Color(1.0, _rng.randf_range(0.86, 0.98), _rng.randf_range(0.92, 1.0)))

	WorldBuilderUtils.create_multimesh(self, "BangVuongTrunks", trunk_mesh, trunk_xf, true, 420.0)
	WorldBuilderUtils.create_multimesh(self, "BangVuongCanopies", canopy_mesh, canopy_xf, true, 450.0, canopy_col)
	WorldBuilderUtils.create_multimesh(self, "BangVuongFruits", fruit_mesh, fruit_xf, false, 160.0)
	WorldBuilderUtils.create_multimesh(self, "BangVuongFlowers", flower_mesh, flower_xf, false, 240.0, flower_col)


func _build_phong_ba() -> void:
	# 38 Wind-sculpted coastal Phong Ba trees hugging the concrete seawall ring
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.28
	trunk_mesh.height = 2.6
	trunk_mesh.radial_segments = 7
	trunk_mesh.material = WorldBuilderUtils.get_mat("wood_brown")

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.95
	crown_mesh.height = 1.85
	crown_mesh.radial_segments = 10
	crown_mesh.rings = 5
	crown_mesh.material = _make_wind_mat(
		Color(0.32, 0.56, 0.36), # Silvery-sea-green Phong Ba leaves
		Color(0.45, 0.68, 0.46),
		0.18, 1.85, 0.72, 0.28
	)

	var trunk_xf: Array[Transform3D] = []
	var crown_xf: Array[Transform3D] = []
	var crown_col := PackedColorArray()

	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y
	var samples := 58
	for i in range(samples):
		var ang := (float(i) / float(samples)) * TAU + 0.05
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var r := shore_r * 0.865
		var wx := cx + cos(ang) * r
		var wz := cz + sin(ang) * r
		if not _is_clear_for_tree(wx, wz):
			continue
		if wz > -115.0 and wx > -45.0 and wx < 40.0:
			continue

		var gy := OceanPhysics.ISLAND_GROUND_Y
		var sc := _rng.randf_range(0.82, 1.18)
		var lean_dir := Vector3(-cos(ang) * 0.24, 0.0, -sin(ang) * 0.24)
		var b := Basis.from_euler(Vector3(lean_dir.z, ang, -lean_dir.x)).scaled(Vector3.ONE * sc)
		trunk_xf.append(Transform3D(b, Vector3(wx, gy + 1.2 * sc, wz)))
		crown_xf.append(Transform3D(
			Basis.IDENTITY.scaled(Vector3(sc * 1.25, sc * 0.80, sc * 1.15)),
			Vector3(wx - cos(ang) * 0.55, gy + 2.55 * sc, wz - sin(ang) * 0.55)
		))
		crown_col.append(Color(
			_rng.randf_range(0.90, 1.08),
			_rng.randf_range(0.94, 1.08),
			_rng.randf_range(0.92, 1.08)
		))

	WorldBuilderUtils.create_multimesh(self, "PhongBaTrunks", trunk_mesh, trunk_xf, false, 380.0)
	WorldBuilderUtils.create_multimesh(self, "PhongBaCanopies", crown_mesh, crown_xf, false, 420.0, crown_col)


func _build_phi_lao() -> void:
	# 70+ Tall Casuarina (Rung Phi Lao) windbreak trees along North, NW, and East island belts
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.09
	trunk_mesh.bottom_radius = 0.22
	trunk_mesh.height = 6.2
	trunk_mesh.radial_segments = 6
	trunk_mesh.material = WorldBuilderUtils.get_mat("wood_brown")

	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.25
	crown_mesh.bottom_radius = 2.1
	crown_mesh.height = 7.2
	crown_mesh.radial_segments = 8
	crown_mesh.material = _make_wind_mat(
		Color(0.16, 0.42, 0.24),
		Color(0.24, 0.52, 0.30),
		0.30, 2.15, 0.78, 0.20
	)

	var trunk_xf: Array[Transform3D] = []
	var crown_xf: Array[Transform3D] = []
	var crown_col := PackedColorArray()

	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y
	var gy := OceanPhysics.ISLAND_GROUND_Y

	# North windbreak belt behind Runway 09/27 & East/West windward rims
	for i in range(96):
		var ang := (float(i) / 96.0) * TAU
		# Concentrate along North (-PI..0) and far East/West flanks
		if sin(ang) > 0.38:
			continue
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var r := shore_r * _rng.randf_range(0.79, 0.855)
		var wx := cx + cos(ang) * r
		var wz := cz + sin(ang) * r
		if not _is_clear_for_tree(wx, wz):
			continue
		# Avoid runway approach paths directly West/East of (-170..+170, -326)
		if absf(wz - (-326.0)) < 24.0 and absf(wx) > 165.0:
			continue

		var sc := _rng.randf_range(0.85, 1.38)
		var yaw := _rng.randf_range(0.0, TAU)
		trunk_xf.append(Transform3D(Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3.ONE * sc), Vector3(wx, gy + 3.0 * sc, wz)))
		crown_xf.append(Transform3D(Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3.ONE * sc), Vector3(wx, gy + 5.6 * sc, wz)))
		crown_col.append(Color(
			_rng.randf_range(0.88, 1.06),
			_rng.randf_range(0.92, 1.08),
			_rng.randf_range(0.88, 1.06)
		))

	WorldBuilderUtils.create_multimesh(self, "PhiLaoTrunks", trunk_mesh, trunk_xf, false, 440.0)
	WorldBuilderUtils.create_multimesh(self, "PhiLaoCrowns", crown_mesh, crown_xf, false, 500.0, crown_col)


func _build_coconut_palms() -> void:
	# 28 Curved Coastal Coconut Palms (Cay Dua) near Pagoda, Town & beaches
	var trunk_mesh := _make_curved_palm_trunk_mesh()
	var crown_mesh := _make_palm_fronds_mesh()
	crown_mesh.surface_set_material(0, _make_wind_mat(
		Color(0.24, 0.56, 0.20),
		Color(0.38, 0.68, 0.28),
		0.24, 1.75, 0.62, 0.30
	))

	var spots: Array[Vector2] = [
		Vector2(142.0, -162.0), Vector2(150.0, -174.0), Vector2(148.0, -214.0),
		Vector2(102.0, -164.0), Vector2(74.0, -166.0), Vector2(76.0, -214.0),
		Vector2(-74.0, -152.0), Vector2(-92.0, -152.0), Vector2(-110.0, -152.0),
		Vector2(-156.0, -152.0), Vector2(-176.0, -152.0), Vector2(-202.0, -154.0),
		Vector2(-236.0, -162.0), Vector2(-246.0, -182.0), Vector2(-252.0, -210.0),
		Vector2(-72.0, -116.0), Vector2(-52.0, -102.0), Vector2(54.0, -112.0),
		Vector2(76.0, -116.0), Vector2(92.0, -124.0), Vector2(158.0, -148.0),
		Vector2(174.0, -162.0), Vector2(188.0, -188.0), Vector2(188.0, -218.0),
		Vector2(-132.0, -188.0), Vector2(-154.0, -228.0), Vector2(-188.0, -234.0),
		Vector2(-228.0, -234.0),
	]

	var trunk_xf: Array[Transform3D] = []
	var crown_xf: Array[Transform3D] = []
	var crown_col := PackedColorArray()
	var gy := OceanPhysics.ISLAND_GROUND_Y

	for sp in spots:
		if not _is_clear_for_tree(sp.x, sp.y):
			continue
		var sc := _rng.randf_range(0.88, 1.25)
		var yaw := _rng.randf_range(0.0, TAU)
		var b := Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3.ONE * sc)
		trunk_xf.append(Transform3D(b, Vector3(sp.x, gy, sp.y)))
		# Palm crown sits at the curved tip offset (1.15, 7.35, 0) rotated by yaw
		var tip := Vector3(1.15, 7.35, 0.0).rotated(Vector3.UP, yaw) * sc
		crown_xf.append(Transform3D(b, Vector3(sp.x + tip.x, gy + tip.y, sp.y + tip.z)))
		crown_col.append(Color(
			_rng.randf_range(0.92, 1.08),
			_rng.randf_range(0.94, 1.08),
			_rng.randf_range(0.88, 1.04)
		))

	WorldBuilderUtils.create_multimesh(self, "CoconutTrunks", trunk_mesh, trunk_xf, false, 400.0)
	WorldBuilderUtils.create_multimesh(self, "CoconutFronds", crown_mesh, crown_xf, false, 450.0, crown_col)


func _make_curved_palm_trunk_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 7
	var sides := 6
	for r in range(rings):
		var u0 := float(r) / float(rings)
		var u1 := float(r + 1) / float(rings)
		var c0 := Vector3(u0 * u0 * 1.15, u0 * 7.4, 0.0)
		var c1 := Vector3(u1 * u1 * 1.15, u1 * 7.4, 0.0)
		var rad0 := lerpf(0.28, 0.13, u0)
		var rad1 := lerpf(0.28, 0.13, u1)
		for s in range(sides):
			var a0 := (float(s) / float(sides)) * TAU
			var a1 := (float(s + 1) / float(sides)) * TAU
			var p00 := c0 + Vector3(cos(a0) * rad0, 0.0, sin(a0) * rad0)
			var p01 := c0 + Vector3(cos(a1) * rad0, 0.0, sin(a1) * rad0)
			var p10 := c1 + Vector3(cos(a0) * rad1, 0.0, sin(a0) * rad1)
			var p11 := c1 + Vector3(cos(a1) * rad1, 0.0, sin(a1) * rad1)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	var m := st.commit()
	m.surface_set_material(0, WorldBuilderUtils.get_mat("wood_brown"))
	return m


func _make_palm_fronds_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fronds := 9
	for fi in range(fronds):
		var ang := (float(fi) / float(fronds)) * TAU
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-dir.z, 0.0, dir.x)
		var p0 := Vector3(0.0, 0.0, 0.0)
		var p1 := dir * 1.5 + Vector3(0.0, 0.55, 0.0)
		var p2 := dir * 3.2 + Vector3(0.0, -0.35, 0.0)
		var w1 := side * 0.58
		var w2 := side * 0.24
		# First arching half
		st.add_vertex(p0)
		st.add_vertex(p1 + w1)
		st.add_vertex(p1 - w1)
		# Outer drooping half
		st.add_vertex(p1 + w1)
		st.add_vertex(p2)
		st.add_vertex(p1 - w1)
		# Side leaflets width accent
		st.add_vertex(p1 + w1 * 0.7)
		st.add_vertex(p2 + w2)
		st.add_vertex(p2 - w2)
	st.generate_normals()
	return st.commit()


func _build_rau_muong_bien() -> void:
	# Creeping Beach Morning Glory (Rau Muong Bien) + vivid purple-pink flowers on coral sand beach
	var vine_mesh := SphereMesh.new()
	vine_mesh.radius = 1.15
	vine_mesh.height = 0.28
	vine_mesh.radial_segments = 8
	vine_mesh.rings = 3
	vine_mesh.material = _make_wind_mat(
		Color(0.20, 0.54, 0.24),
		Color(0.26, 0.60, 0.28),
		0.05, 2.2, 0.80, 0.15
	)

	var flw_mesh := CylinderMesh.new()
	flw_mesh.top_radius = 0.14
	flw_mesh.bottom_radius = 0.04
	flw_mesh.height = 0.12
	flw_mesh.radial_segments = 6
	var flw_mat := StandardMaterial3D.new()
	flw_mat.albedo_color = Color(0.86, 0.36, 0.74) # Vivid Truong Sa violet-pink flower
	flw_mat.roughness = 0.55
	flw_mesh.material = flw_mat

	var vine_xf: Array[Transform3D] = []
	var vine_col := PackedColorArray()
	var flw_xf: Array[Transform3D] = []

	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y

	for i in range(180):
		var ang := (float(i) / 180.0) * TAU + _rng.randf_range(-0.02, 0.02)
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var t := _rng.randf_range(0.955, 1.032)
		var wx := cx + cos(ang) * (shore_r * t)
		var wz := cz + sin(ang) * (shore_r * t)

		# Skip port aprons & SE Chief's House reserve
		if wz > -115.0 and wx > -115.0 and wx < 130.0:
			continue
		if wz > -145.0 and wx < -140.0 and wx > -290.0:
			continue
		if OceanPhysics.is_inside_chief_house_reserve(wx, wz, 4.0):
			continue

		var wy := OceanPhysics.sample_truong_sa_terrain_y(wx, wz)
		if wy < 0.35:
			continue

		var sx := _rng.randf_range(0.85, 1.65)
		var sz := _rng.randf_range(0.85, 1.55)
		var yaw := _rng.randf_range(0.0, TAU)
		vine_xf.append(Transform3D(
			Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3(sx, 1.0, sz)),
			Vector3(wx, wy + 0.06, wz)
		))
		vine_col.append(Color(
			_rng.randf_range(0.90, 1.10),
			_rng.randf_range(0.92, 1.10),
			_rng.randf_range(0.88, 1.06)
		))

		# 2 violet-pink flowers per creeping vine mat
		for fi in range(2):
			var fx := wx + _rng.randf_range(-0.75, 0.75) * sx
			var fz := wz + _rng.randf_range(-0.75, 0.75) * sz
			var fy := OceanPhysics.sample_truong_sa_terrain_y(fx, fz) + 0.17
			flw_xf.append(Transform3D(
				Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf_range(0, TAU), _rng.randf_range(-0.2, 0.2))),
				Vector3(fx, fy, fz)
			))

	WorldBuilderUtils.create_multimesh(self, "RauMuongVines", vine_mesh, vine_xf, false, 220.0, vine_col)
	WorldBuilderUtils.create_multimesh(self, "RauMuongFlowers", flw_mesh, flw_xf, false, 140.0)
