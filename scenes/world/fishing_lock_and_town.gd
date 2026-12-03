extends Node3D
class_name FishingLockAndTown

## SW Fishermen's Logistics Lock (basin x in [-285,-148], z in [-118,-42], 26m mouth at (-285,-78))
## + 4 TauCa.glb Fishing Boats on live 24h schedule (depart 05:30, return ~15:00, visibility_range_end LOD)
## + Complete Truong Sa Residential Town (6 red-roof homes, School, Medical Clinic at (-124,-168),
##   Vegetable Garden, Cultural Hall (-218,-218), Cafe (-218,-172), Meteo Station (-174,-257), Solar/RO (-242,-246)).

var occluder_boxes: Array[AABB] = []

var _anemometer_rotor: Node3D = null
var _fishing_boats: Array[Dictionary] = []
var _mooring_rig_mat: StandardMaterial3D = null
var _storm_shelter_active: bool = false


func set_storm_shelter_active(active: bool) -> void:
	_storm_shelter_active = active


func _ready() -> void:
	_build_fishing_lock_breakwaters()
	_build_fishing_lock_quays_and_stations()
	_build_fishing_fleet_4_boats()
	_build_residential_town_roads_and_buildings()
	var market := IslandMarket.new()
	market.name = "IslandMarket"
	market.set_meta("no_batch", true)
	add_child(market)
	for box: AABB in market.occluder_boxes:
		occluder_boxes.append(box)
	if _anemometer_rotor != null:
		_anemometer_rotor.set_meta("no_batch", true)
	for b in _fishing_boats:
		var bn: Node = b.get("node", null)
		if bn != null:
			bn.set_meta("no_batch", true)
		var rig: Node = b.get("mooring_rig", null)
		if rig != null:
			rig.set_meta("no_batch", true)
	WorldBuilderUtils.batch_static_meshes(self, 95.0)


func _process(delta: float) -> void:
	if _anemometer_rotor != null:
		_anemometer_rotor.rotation.y += delta * (2.6 + GameState.wind_strength * 5.2)
	_update_fishing_fleet(delta)


func _build_fishing_lock_breakwaters() -> void:
	var m_rock := WorldBuilderUtils.get_mat("rock_breakwater")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Two breakwater arms enclosing basin x in [-285,-148], z in [-118,-42] (trimmed cleanly at corners -> 0 Z-fighting!)
	# Mouth width = 26m centered at (-285, -78): North jaw ends z=-91, South jaw starts z=-65
	# 1. North-West Arm: connects shore (-245,-133) west to (-279,-133) and vertical arm (-285,-139..-91)
	WorldBuilderUtils.add_box(self, Vector3(-262.0, -0.5, -133.0), Vector3(34.0, 6.4, 12.0), m_rock, true, false, "LockArmNW_Horiz")
	WorldBuilderUtils.add_box(self, Vector3(-285.0, -0.5, -115.0), Vector3(12.0, 6.4, 48.0), m_rock, true, false, "LockArmNW_Vert")

	# 2. South-West & South Arm: from (-285,-65) south to (-285,-48), South arm (-291..-142, -42), East arm (-148, -118..-48)
	WorldBuilderUtils.add_box(self, Vector3(-285.0, -0.5, -56.5), Vector3(12.0, 6.4, 17.0), m_rock, true, false, "LockArmSW_Vert")
	WorldBuilderUtils.add_box(self, Vector3(-216.5, -0.5, -42.0), Vector3(149.0, 6.4, 12.0), m_rock, true, false, "LockArmSouth")
	WorldBuilderUtils.add_box(self, Vector3(-148.0, -0.5, -83.0), Vector3(12.0, 6.4, 70.0), m_rock, true, false, "LockArmEast")

	# Concrete crown walk caps on breakwaters
	WorldBuilderUtils.add_box(self, Vector3(-216.5, 2.8, -42.0), Vector3(140.0, 0.3, 6.0), m_conc, true, false)

	# Red & Green Channel Mouth Beacons at (-285,-94) and (-285,-62)
	WorldBuilderUtils.add_cylinder(self, Vector3(-285.0, 4.6, -94.0), 0.55, 0.72, 4.0, m_white, true, false, 10)
	WorldBuilderUtils.add_cylinder(self, Vector3(-285.0, 6.9, -94.0), 0.45, 0.45, 0.75, WorldBuilderUtils.get_mat("beacon_red"), false, false, 10)

	WorldBuilderUtils.add_cylinder(self, Vector3(-285.0, 4.6, -62.0), 0.55, 0.72, 4.0, m_white, true, false, 10)
	WorldBuilderUtils.add_cylinder(self, Vector3(-285.0, 6.9, -62.0), 0.45, 0.45, 0.75, WorldBuilderUtils.get_mat("beacon_green"), false, false, 10)

	# MultiMeshInstance3D: ~140 concrete Tetrapods armoring the Fishing Lock exterior
	var tetra := WorldBuilderUtils.build_tetrapod_mesh(1.12)
	var xforms: Array[Transform3D] = []
	for ix in range(-286, -142, 4):
		var xf := float(ix)
		var b := Basis.from_euler(Vector3(sin(xf) * 0.3, xf * 0.7, cos(xf) * 0.3))
		xforms.append(Transform3D(b, Vector3(xf, 1.0, -35.5)))
		xforms.append(Transform3D(b.rotated(Vector3.UP, 1.1), Vector3(xf + 1.4, 0.25, -34.2)))
	for iz in range(-136, -92, 4):
		var zf := float(iz)
		var b := Basis.from_euler(Vector3(cos(zf) * 0.3, zf * 0.6, sin(zf) * 0.3))
		xforms.append(Transform3D(b, Vector3(-291.5, 1.0, zf)))
	for iz in range(-64, -38, 4):
		var zf := float(iz)
		var b := Basis.from_euler(Vector3(cos(zf) * 0.3, zf * 0.6, sin(zf) * 0.3))
		xforms.append(Transform3D(b, Vector3(-291.5, 1.0, zf)))
	WorldBuilderUtils.create_multimesh(self, "FishingLockTetrapods", tetra, xforms, false, 450.0)


func _build_fishing_lock_quays_and_stations() -> void:
	var qy := OceanPhysics.FISHING_QUAY_Y
	var m_conc := WorldBuilderUtils.get_mat("pier_concrete")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_roof_r := WorldBuilderUtils.get_mat("roof_red")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_wood := WorldBuilderUtils.get_mat("wood_brown")
	var m_net := WorldBuilderUtils.get_mat("fishing_net")

	# Main Fishing Quay: x in [-245, -148], z in [-138, -118], top Y = 2.65m
	var q_h := qy + 4.5
	var q_cy := qy - q_h * 0.5
	WorldBuilderUtils.add_box(self, Vector3(-196.5, q_cy, -128.0), Vector3(97.0, q_h, 20.0), m_conc, true, false, "FishingLockQuay")

	# Jetty Spur: x in [-214, -206], z in [-118, -74]
	WorldBuilderUtils.add_box(self, Vector3(-210.0, q_cy, -96.0), Vector3(8.0, q_h, 44.0), m_conc, true, false, "FishingJettySpur")

	# Safety yellow perimeter curbs along Main Fishing Quay & Jetty Spur edges (0 extra DC via batching!)
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	WorldBuilderUtils.add_box(self, Vector3(-229.5, qy + 0.07, -118.20), Vector3(30.6, 0.14, 0.38), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-177.0, qy + 0.07, -118.20), Vector3(57.6, 0.14, 0.38), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-206.19, qy + 0.07, -96.0), Vector3(0.38, 0.14, 43.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-213.81, qy + 0.07, -96.0), Vector3(0.38, 0.14, 43.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-210.0, qy + 0.07, -74.19), Vector3(7.6, 0.14, 0.38), m_yellow, false, false)

	# Full rows of Yellow Bollards & Black Rubber Fenders (2 MultiMeshInstance3D = 2 DC!)
	# Spacing matches all 4 fishing boats' mooring lines & strictly clears existing buoys (-236,-197,-158, -96E, -77.5W) & lamps!
	var bol_xforms: Array[Transform3D] = []
	var fend_xforms: Array[Transform3D] = []
	var main_quay_bol_xs: Array[float] = [-240.0, -233.0, -224.0, -216.0, -203.0, -191.5, -182.5, -173.5, -165.0, -155.0]
	for bx in main_quay_bol_xs:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(bx, qy + 0.32, -118.8)))
	var main_quay_fend_xs: Array[float] = [-240.0, -234.0, -228.0, -222.0, -216.0, -203.0, -197.0, -191.0, -185.0, -179.0, -173.0, -167.0, -161.0, -155.0]
	for fx in main_quay_fend_xs:
		fend_xforms.append(Transform3D(Basis.IDENTITY, Vector3(fx, 1.45, -117.74)))

	# Fishing Jetty Spur East edge (x = -206.7 bollards, x = -205.74 fenders) & West edge (x = -213.3 bollards, x = -214.26 fenders)
	var jetty_east_bol_zs: Array[float] = [-111.0, -105.0, -99.5, -85.5, -77.5]
	for bz in jetty_east_bol_zs:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(-206.7, qy + 0.32, bz)))
	var jetty_west_bol_zs: Array[float] = [-112.0, -101.5, -95.0, -84.0, -75.0]
	for bz in jetty_west_bol_zs:
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(-213.3, qy + 0.32, bz)))
	var rot_jetty := Basis(Vector3.UP, PI * 0.5)
	for fz: float in [-111.0, -105.0, -99.0, -93.0, -87.0, -81.0, -76.0]:
		fend_xforms.append(Transform3D(rot_jetty, Vector3(-205.74, 1.45, fz)))
		fend_xforms.append(Transform3D(rot_jetty, Vector3(-214.26, 1.45, fz)))

	var bol_mesh := CylinderMesh.new()
	bol_mesh.top_radius = 0.22
	bol_mesh.bottom_radius = 0.26
	bol_mesh.height = 0.64
	bol_mesh.radial_segments = 10
	bol_mesh.material = m_yellow
	WorldBuilderUtils.create_multimesh(self, "FishingLockBollardsMM", bol_mesh, bol_xforms, false, 320.0)

	var fend_mesh := BoxMesh.new()
	fend_mesh.size = Vector3(1.05, 1.65, 0.52)
	fend_mesh.material = m_rubber
	WorldBuilderUtils.create_multimesh(self, "FishingLockFendersMM", fend_mesh, fend_xforms, false, 320.0)

	# Smooth walkable connector ramp North into Town coastal road (-186, -144)
	WorldBuilderUtils.add_ramp(
		self,
		Vector3(-186.0, OceanPhysics.ISLAND_BRANCH_ROAD_Y, -145.0),
		Vector3(-186.0, qy, -137.5),
		12.0,
		m_conc
	)

	# 1. Tram Thu Mua Hai San (-174, qy, -128) — Pitched coastal roof, framed maritime door
	#    (door (-174, -122.85) = local (0, +5.15) 100% clear!), 4-sided windows, AC & sign_seafood_station.png
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var mkt := Node3D.new()
	mkt.name = "SeafoodMarketStation"
	mkt.position = Vector3(-174.0, qy, -128.0)
	add_child(mkt)
	WorldBuilderUtils.add_box(mkt, Vector3(0, 2.2, 0), Vector3(14.0, 4.4, 8.2), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(mkt, 14.0, 4.4, 8.2, m_white, 0.45, -1.0)
	WorldBuilderUtils.add_pitched_gable_roof(mkt, Vector3(0.0, 4.4, 0.0), 14.0, 8.2, 1.95, m_roof_b, m_cream, 0.85, true, true)
	WorldBuilderUtils.add_framed_doorway(mkt, Vector3(0.0, 0.0, 4.1), 0.0, 2.4, 2.42, true, "wood", false, true, 0.48)
	WorldBuilderUtils.add_framed_sign(mkt, Vector3(0.0, 3.55, 4.14), Vector2(4.8, 1.20), "signs/sign_seafood_station.png", 0.0, m_gold)
	for wx in [-4.4, 4.4]:
		WorldBuilderUtils.add_recessed_window(mkt, Vector3(wx, 2.1,  4.1), 0.0, 1.65, 1.35, true, false)
		WorldBuilderUtils.add_recessed_window(mkt, Vector3(wx, 2.1, -4.1), PI,  1.65, 1.35, true, false)
	WorldBuilderUtils.add_recessed_window(mkt, Vector3(0.0, 2.1, -4.1), PI, 1.65, 1.35, true, false)
	WorldBuilderUtils.add_recessed_window(mkt, Vector3( 7.0, 2.1, 0.0),  PI * 0.5, 1.65, 1.35, true, false)
	WorldBuilderUtils.add_recessed_window(mkt, Vector3(-7.0, 2.1, 0.0), -PI * 0.5, 1.65, 1.35, true, false)
	WorldBuilderUtils.add_ac_unit(mkt, Vector3(7.0, 2.6, -2.5), PI * 0.5)
	WorldBuilderUtils.add_box(mkt, Vector3(-4.2, 4.8, -2.2), Vector3(2.4, 1.3, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(mkt, Vector3(-4.2, 5.45, -2.2), 0.0, 0.80)
	occluder_boxes.append(AABB(Vector3(-181.0, qy, -132.0), Vector3(14.0, 4.4, 8.0)))

	# 2. Tram Da Lanh & Dau Diesel (-204, qy, -128) — Pitched tiled roof, steel door,
	#    4-sided windows, twin silos & Au Tau signboard (sign_fishing_lock.png) overlooking harbor!
	var ice := Node3D.new()
	ice.name = "IceAndFuelStation"
	ice.position = Vector3(-204.0, qy, -128.0)
	add_child(ice)
	WorldBuilderUtils.add_box(ice, Vector3(-2.5, 2.1, 0), Vector3(9.5, 4.2, 7.6), m_cream, true, true)
	var ice_trim := Node3D.new()
	ice_trim.position = Vector3(-2.5, 0.0, 0.0)
	ice.add_child(ice_trim)
	WorldBuilderUtils.add_building_trim(ice_trim, 9.5, 4.2, 7.6, m_white, 0.42, -1.0)
	WorldBuilderUtils.add_pitched_gable_roof(ice, Vector3(-2.5, 4.2, 0.0), 9.5, 7.6, 1.75, m_roof_r, m_cream, 0.78, true, true)
	WorldBuilderUtils.add_framed_doorway(ice, Vector3(-2.5, 0.0, 3.8), 0.0, 1.9, 2.38, true, "steel", false, true, 0.44)
	WorldBuilderUtils.add_framed_sign(ice, Vector3(-2.5, 3.42, 3.84), Vector2(5.0, 1.25), "signs/sign_fishing_lock.png", 0.0, m_white)
	WorldBuilderUtils.add_recessed_window(ice, Vector3(-5.4, 2.0,  3.8), 0.0, 1.25, 1.15, false, true)
	WorldBuilderUtils.add_recessed_window(ice, Vector3( 0.4, 2.0,  3.8), 0.0, 1.25, 1.15, false, true)
	WorldBuilderUtils.add_recessed_window(ice, Vector3(-4.5, 2.0, -3.8), PI,  1.45, 1.15, false, false)
	WorldBuilderUtils.add_recessed_window(ice, Vector3(-0.5, 2.0, -3.8), PI,  1.45, 1.15, false, false)
	WorldBuilderUtils.add_recessed_window(ice, Vector3(-7.25, 2.0, 0.0), -PI * 0.5, 1.5, 1.15, false, false)
	WorldBuilderUtils.add_ac_unit(ice, Vector3(-7.25, 2.4, -2.2), -PI * 0.5)
	# Twin stainless diesel / ice-plant silos with top dome caps & connecting pipework
	for sz in [-1.6, 1.8]:
		WorldBuilderUtils.add_cylinder(ice, Vector3(4.5, 2.4, sz), 1.4, 1.4, 4.8, m_steel, true, true, 14)
		WorldBuilderUtils.add_cylinder(ice, Vector3(4.5, 4.95, sz), 0.45, 1.42, 0.36, m_steel, false, false, 14)
		WorldBuilderUtils.add_box(ice, Vector3(3.1, 1.2, sz), Vector3(1.9, 0.16, 0.16), WorldBuilderUtils.get_mat("navy_steel"), false, false)

	# 3. Bai Phoi Luoi (-230, qy, -128)
	var net_yard := Node3D.new()
	net_yard.name = "NetDryingYard"
	net_yard.position = Vector3(-230.0, qy, -128.0)
	add_child(net_yard)
	for rz in [-3.2, 0.0, 3.2]:
		WorldBuilderUtils.add_box(net_yard, Vector3(-5.0, 1.1, rz), Vector3(0.22, 2.2, 0.22), m_wood, false, false)
		WorldBuilderUtils.add_box(net_yard, Vector3( 5.0, 1.1, rz), Vector3(0.22, 2.2, 0.22), m_wood, false, false)
		WorldBuilderUtils.add_box(net_yard, Vector3( 0.0, 2.15, rz), Vector3(10.4, 0.14, 0.14), m_wood, false, false)
		WorldBuilderUtils.add_box(net_yard, Vector3( 0.0, 1.2, rz), Vector3(9.4, 1.65, 0.08), m_net, false, false)


func _get_mooring_rig_mat() -> StandardMaterial3D:
	if _mooring_rig_mat != null:
		return _mooring_rig_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.86
	m.metallic = 0.04
	m.metallic_specular = 0.18
	_mooring_rig_mat = m
	return m


static func _st_quad_cw(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_box_xf(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v: Array[Vector3] = [
		xf * Vector3(-hx, -hy,  hz),
		xf * Vector3(-hx,  hy,  hz),
		xf * Vector3( hx,  hy,  hz),
		xf * Vector3( hx, -hy,  hz),
		xf * Vector3(-hx, -hy, -hz),
		xf * Vector3(-hx,  hy, -hz),
		xf * Vector3( hx,  hy, -hz),
		xf * Vector3( hx, -hy, -hz),
	]
	_st_quad_cw(st, v[0], v[1], v[2], v[3], col)
	_st_quad_cw(st, v[7], v[6], v[5], v[4], col)
	_st_quad_cw(st, v[3], v[2], v[6], v[7], col)
	_st_quad_cw(st, v[4], v[5], v[1], v[0], col)
	_st_quad_cw(st, v[1], v[5], v[6], v[2], col)
	_st_quad_cw(st, v[4], v[0], v[3], v[7], col)


static func _st_rope_span(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, sag: float, col_a: Color, col_b: Color) -> void:
	const SEGS := 4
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
			_st_quad_cw(st, r0[rn] as Vector3, r1[rn] as Vector3, r1[r] as Vector3, r0[r] as Vector3, c)


func _build_boat_mooring_and_gangway_rig(boat_name: String, lines: Array, gw_quay_pt: Vector3, gw_boat_pt: Vector3) -> Dictionary:
	# Combines 4 taut 3D mooring lines + bollard collars + sturdy wooden/steel boarding gangway w/ handrails
	# into ONE single batched node (1 DC!) with toggleable visibility & walkable Layer-1 deck collider!
	var rig := Node3D.new()
	rig.name = "MooringRig_" + boat_name
	rig.set_meta("no_batch", true)
	add_child(rig)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_rope_w := Color(0.90, 0.88, 0.74)
	var c_rope_y := Color(0.86, 0.74, 0.34)
	var c_wood := Color(0.56, 0.40, 0.25)
	var c_cleat := Color(0.42, 0.29, 0.18)
	var c_steel := Color(0.24, 0.30, 0.36)
	var c_rail := Color(0.90, 0.91, 0.90)

	# 1. Four taut 3D mooring hawsers + bollard collars
	for lp in lines:
		var bol_pt: Vector3 = lp[0]
		var cleat_pt: Vector3 = lp[1]
		_st_rope_span(st, bol_pt, cleat_pt, 0.048, 0.05, c_rope_w, c_rope_y)
		# Small collar wrap right around the yellow bollard
		for ci in range(8):
			var a0 := (float(ci) / 8.0) * TAU
			var a1 := (float(ci + 1) / 8.0) * TAU
			var p0 := bol_pt + Vector3(cos(a0) * 0.27, 0.0, sin(a0) * 0.27)
			var p1 := bol_pt + Vector3(cos(a1) * 0.27, 0.0, sin(a1) * 0.27)
			var d := p1 - p0
			var yaw_c := atan2(d.x, d.z)
			_st_box_xf(st, Transform3D(Basis(Vector3.UP, yaw_c), (p0 + p1) * 0.5), Vector3(0.08, 0.09, d.length() + 0.02), c_rope_y)

	# 2. Sturdy wooden/steel boarding gangway bridging quay/jetty (Y=2.65m) cleanly onto boat deck
	var span := gw_boat_pt - gw_quay_pt
	var gw_len := maxf(span.length(), 0.5)
	var dir_x := span / gw_len # Local +X runs along gangway from quay -> boat
	var dir_z := dir_x.cross(Vector3.UP).normalized()
	var dir_y := dir_z.cross(dir_x).normalized()
	var gw_basis := Basis(dir_x, dir_y, dir_z)
	var gw_mid := (gw_quay_pt + gw_boat_pt) * 0.5
	var gw_xf := Transform3D(gw_basis, gw_mid)

	var gw_w := 1.24
	# Main timber plank deck + steel side stringer channels + end transition lips
	_st_box_xf(st, gw_xf, Vector3(gw_len + 0.24, 0.11, gw_w), c_wood)
	_st_box_xf(st, gw_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, -gw_w * 0.5 - 0.04)), Vector3(gw_len + 0.28, 0.18, 0.08), c_steel)
	_st_box_xf(st, gw_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04,  gw_w * 0.5 + 0.04)), Vector3(gw_len + 0.28, 0.18, 0.08), c_steel)
	# Non-slip foot cleats across timber planks
	for ki in range(6):
		var kx := lerpf(-gw_len * 0.42, gw_len * 0.42, float(ki) / 5.0)
		_st_box_xf(st, gw_xf * Transform3D(Basis.IDENTITY, Vector3(kx, 0.068, 0.0)), Vector3(0.06, 0.028, gw_w - 0.12), c_cleat)
	# Twin white-painted safety handrails + mid rails + 4 stanchion post pairs
	for rz: float in [-gw_w * 0.5 - 0.03, gw_w * 0.5 + 0.03]:
		_st_box_xf(st, gw_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.94, rz)), Vector3(gw_len + 0.18, 0.06, 0.06), c_rail)
		_st_box_xf(st, gw_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, rz)), Vector3(gw_len + 0.14, 0.04, 0.04), c_rail)
		for si in range(4):
			var sx := lerpf(-gw_len * 0.44, gw_len * 0.44, float(si) / 3.0)
			_st_box_xf(st, gw_xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.49, rz)), Vector3(0.055, 0.92, 0.055), c_rail)

	var mesh := st.commit()
	mesh.surface_set_material(0, _get_mooring_rig_mat())

	var mi := MeshInstance3D.new()
	mi.name = "MooringAndGangwayMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 220.0
	rig.add_child(mi)

	# Walkable Layer-1 deck collider (automatically disabled the instant this boat departs!)
	var sb := StaticBody3D.new()
	sb.name = "GangwayColliderBody"
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.transform = gw_xf
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(gw_len + 0.30, 0.16, gw_w + 0.16)
	col.shape = sh
	sb.add_child(col)
	rig.add_child(sb)

	return {"rig": rig, "col": col}


func _build_fishing_fleet_4_boats() -> void:
	var boat_packed := load("res://assets/models/TauCa.glb") as PackedScene
	if boat_packed == null:
		return

	var qy := OceanPhysics.FISHING_QUAY_Y # 2.65m
	var bol_y := qy + 0.38                # 3.03m yellow bollard mooring collar height

	# 4 boats snug alongside Main Fishing Lock Quay & both flanks of Fishing Jetty Spur (~1.2m off pier edge!).
	# Staggered departure (05:30 -> 06:30) and return (~14:30 -> 16:00).
	# All departure/return polylines route cleanly south of FishingJettySpur (z >= -62) & through mouth (-294, -78)!
	var configs: Array[Dictionary] = [
		{
			"name": "FishingBoat_KH901",
			"berth": Vector2(-178.0, -113.5),
			"berth_yaw": PI * 0.5,
			"route": [Vector2(-178.0, -113.5), Vector2(-176.0, -104.0), Vector2(-176.0, -64.0), Vector2(-214.0, -62.0), Vector2(-248.0, -74.0), Vector2(-294.0, -78.0)],
			"offshore_center": Vector2(-415.0, -105.0),
			"orbit_rx": 58.0, "orbit_rz": 34.0, "phase": 0.0,
			"depart_h": 5.50, "return_h": 14.65,
			"lines": [
				[Vector3(-191.5, bol_y, -118.8), Vector3(-187.5, 2.95, -116.20)],
				[Vector3(-182.5, bol_y, -118.8), Vector3(-183.5, 2.68, -116.50)],
				[Vector3(-173.5, bol_y, -118.8), Vector3(-172.5, 2.72, -116.50)],
				[Vector3(-165.0, bol_y, -118.8), Vector3(-168.5, 3.10, -116.10)],
			],
			"gw_quay": Vector3(-176.0, qy + 0.04, -118.20),
			"gw_boat": Vector3(-176.0, qy + 0.02, -116.10),
		},
		{
			"name": "FishingBoat_QNg918",
			"berth": Vector2(-229.0, -113.5),
			"berth_yaw": PI * 0.5,
			"route": [Vector2(-229.0, -113.5), Vector2(-240.0, -104.0), Vector2(-258.0, -82.0), Vector2(-294.0, -78.0)],
			"offshore_center": Vector2(-385.0, 35.0),
			"orbit_rx": 52.0, "orbit_rz": 38.0, "phase": 3.1,
			"depart_h": 5.80, "return_h": 15.05,
			"lines": [
				[Vector3(-240.0, bol_y, -118.8), Vector3(-238.5, 2.95, -116.20)],
				[Vector3(-233.0, bol_y, -118.8), Vector3(-234.5, 2.68, -116.50)],
				[Vector3(-224.0, bol_y, -118.8), Vector3(-223.5, 2.72, -116.50)],
				[Vector3(-216.0, bol_y, -118.8), Vector3(-219.5, 3.10, -116.10)],
			],
			"gw_quay": Vector3(-227.0, qy + 0.04, -118.20),
			"gw_boat": Vector3(-227.0, qy + 0.02, -116.10),
		},
		{
			"name": "FishingBoat_BD942",
			"berth": Vector2(-201.5, -90.0),
			"berth_yaw": PI,
			"route": [Vector2(-201.5, -90.0), Vector2(-196.0, -76.0), Vector2(-202.0, -62.0), Vector2(-224.0, -61.0), Vector2(-252.0, -74.0), Vector2(-294.0, -78.0)],
			"offshore_center": Vector2(-455.0, -25.0),
			"orbit_rx": 65.0, "orbit_rz": 42.0, "phase": 1.6,
			"depart_h": 5.65, "return_h": 14.85,
			"lines": [
				[Vector3(-206.7, bol_y, -105.0), Vector3(-204.10, 3.10, -99.5)],
				[Vector3(-206.7, bol_y,  -99.5), Vector3(-204.50, 2.72, -95.5)],
				[Vector3(-206.7, bol_y,  -85.5), Vector3(-204.50, 2.68, -84.5)],
				[Vector3(-206.7, bol_y,  -77.5), Vector3(-204.20, 2.95, -80.5)],
			],
			"gw_quay": Vector3(-206.20, qy + 0.04, -92.0),
			"gw_boat": Vector3(-204.10, qy + 0.02, -92.0),
		},
		{
			"name": "FishingBoat_PY964",
			"berth": Vector2(-218.5, -90.0),
			"berth_yaw": PI,
			"route": [Vector2(-218.5, -90.0), Vector2(-226.0, -76.0), Vector2(-254.0, -75.0), Vector2(-294.0, -78.0)],
			"offshore_center": Vector2(-485.0, -155.0),
			"orbit_rx": 62.0, "orbit_rz": 40.0, "phase": 4.7,
			"depart_h": 5.95, "return_h": 15.25,
			"lines": [
				[Vector3(-213.3, bol_y, -101.5), Vector3(-215.90, 3.10, -99.5)],
				[Vector3(-213.3, bol_y,  -95.0), Vector3(-215.50, 2.72, -95.5)],
				[Vector3(-213.3, bol_y,  -84.0), Vector3(-215.50, 2.68, -84.5)],
				[Vector3(-213.3, bol_y,  -75.0), Vector3(-215.80, 2.95, -80.5)],
			],
			"gw_quay": Vector3(-213.80, qy + 0.04, -88.5),
			"gw_boat": Vector3(-215.90, qy + 0.02, -88.5),
		},
	]

	for cfg in configs:
		var anchor := Node3D.new()
		anchor.name = cfg["name"]
		var berth: Vector2 = cfg["berth"]
		anchor.position = Vector3(berth.x, 0.0, berth.y)
		anchor.rotation = Vector3(0.0, float(cfg["berth_yaw"]), 0.0)
		add_child(anchor)

		var inst := boat_packed.instantiate() as Node3D
		anchor.add_child(inst)
		# Normalize 24m fishing vessel with visibility_range_end = 420m LOD for Metal 60 FPS!
		WorldBuilderUtils.normalize_ship_glb(inst, 24.0, -0.45, PI * 0.5, 420.0)

		var rig_info := _build_boat_mooring_and_gangway_rig(
			str(cfg["name"]),
			cfg["lines"] as Array,
			cfg["gw_quay"] as Vector3,
			cfg["gw_boat"] as Vector3
		)
		cfg["node"] = anchor
		cfg["mooring_rig"] = rig_info["rig"]
		cfg["gangway_col"] = rig_info["col"]
		cfg["state"] = "moored"
		cfg["buoyancy_blend"] = 0.0
		_fishing_boats.append(cfg)

	_update_fishing_fleet(-1.0)


static func _sample_route_polyline(pts: Array, u: float, reversed: bool = false) -> Dictionary:
	var n := pts.size()
	if n < 2:
		return {"pos": pts[0] if n == 1 else Vector2.ZERO, "dir": Vector2(-1.0, 0.0)}
	var ordered: Array[Vector2] = []
	if reversed:
		for i in range(n - 1, -1, -1):
			ordered.append(pts[i] as Vector2)
	else:
		for i in range(n):
			ordered.append(pts[i] as Vector2)
	var total := 0.0
	var seg_lens: Array[float] = []
	for i in range(n - 1):
		var l := ordered[i].distance_to(ordered[i + 1])
		seg_lens.append(l)
		total += l
	var target := clampf(u, 0.0, 1.0) * maxf(total, 0.001)
	var acc := 0.0
	for i in range(n - 1):
		var l := seg_lens[i]
		if target <= acc + l or i == n - 2:
			var frac := clampf((target - acc) / maxf(l, 0.001), 0.0, 1.0)
			return {
				"pos": ordered[i].lerp(ordered[i + 1], frac),
				"dir": ordered[i + 1] - ordered[i],
			}
		acc += l
	return {"pos": ordered[n - 1], "dir": ordered[n - 1] - ordered[n - 2]}


func _update_fishing_fleet(delta: float = -1.0) -> void:
	var h := GameState.time_of_day
	var immediate := (delta <= 0.0)
	var dt := minf(delta, 0.1) if not immediate else 0.0
	var smooth_a := 1.0 if immediate else (1.0 - exp(-9.0 * dt))
	for b in _fishing_boats:
		var node: Node3D = b["node"]
		var rig: Node3D = b.get("mooring_rig", null) as Node3D
		var gw_col: CollisionShape3D = b.get("gangway_col", null) as CollisionShape3D
		var berth: Vector2 = b["berth"]
		var berth_yaw: float = float(b["berth_yaw"])
		var route: Array = b["route"]
		var center: Vector2 = b["offshore_center"]
		var rx: float = b["orbit_rx"]
		var rz: float = b["orbit_rz"]
		var phase: float = b["phase"]
		var dep_h: float = b["depart_h"]
		var ret_h: float = b["return_h"]

		var pos2 := berth
		var heading_vec := Vector2.ZERO
		var orbit_entry := Vector2(center.x + cos(phase) * rx, center.y + sin(phase) * rz)
		var state := "moored"
		var ret_u := 0.0

		if _storm_shelter_active or GameState.storm_factor > 0.55:
			# All 4 fishing boats immediately shelter safely moored inside the Fishing Lock basin!
			state = "moored"
			pos2 = berth
		elif h >= dep_h and h < dep_h + 0.75:
			state = "departing"
			var full_pts := route.duplicate()
			full_pts.append(orbit_entry)
			var u := (h - dep_h) / 0.75
			var sample := _sample_route_polyline(full_pts, u, false)
			pos2 = sample["pos"]
			heading_vec = sample["dir"]
		elif h >= dep_h + 0.75 and h < ret_h:
			state = "fishing"
			var dur := maxf(ret_h - (dep_h + 0.75), 0.1)
			var ang := phase + ((h - (dep_h + 0.75)) / dur) * TAU * 2.0
			pos2 = Vector2(center.x + cos(ang) * rx, center.y + sin(ang) * rz)
			heading_vec = Vector2(-sin(ang) * rx, cos(ang) * rz)
		elif h >= ret_h and h < ret_h + 0.75:
			state = "returning"
			var full_pts := route.duplicate()
			full_pts.append(orbit_entry)
			ret_u = (h - ret_h) / 0.75
			var sample := _sample_route_polyline(full_pts, ret_u, true)
			pos2 = sample["pos"]
			heading_vec = sample["dir"]
		else:
			state = "moored"
			pos2 = berth

		b["state"] = state
		var is_moored := (state == "moored")
		if rig != null:
			rig.visible = is_moored
		if gw_col != null:
			gw_col.disabled = not is_moored

		if is_moored:
			# V4.0 Wave 5: STRICT MOORED WAVE-LOCK (Y=0.0, pitch=0.0, roll=0.0 -> ZERO wave bobbing while moored!)
			b["buoyancy_blend"] = 0.0
			node.position = Vector3(berth.x, 0.0, berth.y)
			node.rotation = Vector3(0.0, berth_yaw, 0.0)
			continue

		var target_yaw := node.rotation.y
		if heading_vec.length_squared() > 0.0001:
			target_yaw = atan2(-heading_vec.x, -heading_vec.y)
			if state == "returning" and ret_u > 0.88:
				target_yaw = lerp_angle(target_yaw, berth_yaw, smoothstep(0.88, 1.0, ret_u))
			node.rotation.y = target_yaw if immediate else lerp_angle(node.rotation.y, target_yaw, smooth_a)

		var target_blend := 1.0
		if state == "returning" and ret_u > 0.88:
			target_blend = 1.0 - smoothstep(0.88, 1.0, ret_u)
		var buoy_blend: float = float(b.get("buoyancy_blend", 0.0))
		buoy_blend = target_blend if immediate else move_toward(buoy_blend, target_blend, dt * 0.85)
		b["buoyancy_blend"] = buoy_blend

		var fwd2 := Vector2(-sin(node.rotation.y), -cos(node.rotation.y))
		var right2 := Vector2(cos(node.rotation.y), -sin(node.rotation.y))
		# Smooth 4-Point Buoyancy ONLY while departing / offshore fishing / returning!
		var b4 := OceanPhysics.sample_vessel_buoyancy_4pt(pos2, fwd2, right2, 6.2, 2.3)
		var cur_y: float = lerpf(node.position.y, b4.x * buoy_blend, smooth_a)
		var cur_p: float = lerpf(node.rotation.x, clampf(b4.y * 0.78, -0.22, 0.22) * buoy_blend, smooth_a)
		var cur_r: float = lerpf(node.rotation.z, clampf(b4.z * 0.85, -0.24, 0.24) * buoy_blend, smooth_a)
		node.position = Vector3(pos2.x, cur_y, pos2.y)
		node.rotation.x = cur_p
		node.rotation.z = cur_r


func _build_residential_town_roads_and_buildings() -> void:
	var g := OceanPhysics.ISLAND_GROUND_Y
	var ry := OceanPhysics.ISLAND_BRANCH_ROAD_Y
	var py := OceanPhysics.ISLAND_PLAZA_Y

	var m_road := WorldBuilderUtils.get_mat("road_asphalt")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_roof_r := WorldBuilderUtils.get_mat("roof_red")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_solar := WorldBuilderUtils.get_mat("solar_panel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_crop := WorldBuilderUtils.get_mat("crop_green")
	var m_wood := WorldBuilderUtils.get_mat("wood_brown")
	var m_steel := WorldBuilderUtils.get_mat("stainless")

	# Town Roads (REAL Layer-1 colliders + 0.45m beveled curbs + 15mm tier hierarchy -> 0 Z-fighting & flush tire contact!)
	var ry_ns := ry + 0.015
	# North-South Avenue: x in [-145.8, -138.2], z in [-229.0, -148.5] — cleanly between School Courtyard & Coastal Promenade!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -145.8, -138.2, -229.0, -148.5, ry_ns, 0.10, m_road, g, 0.45, 3)
	# Coastal Promenade: x in [-232.5, -80.0], z in [-148.5, -143.5]
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -232.5, -80.0, -148.5, -143.5, ry, 0.10, m_plaza, g, 0.45, 15)
	# West Turnaround Square (-184, -196)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -192.0, -176.0, -204.0, -188.0, py, 0.12, m_plaza, g, 0.45, 15)
	# School Courtyard (-155..-129, -244..-229)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -155.0, -129.0, -244.0, -229.0, py, 0.12, m_plaza, g, 0.45, 15)
	# West Service Lanes — cleanly routed AROUND CulturalHallLibrary, TownCafeShop & CivilianHouse_6!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -232.5, -227.5, -236.0, -148.5, ry_ns, 0.10, m_road, g, 0.45, 7)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -209.0, -204.0, -230.0, -203.0, ry_ns, 0.10, m_road, g, 0.45, 7)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -208.5, -203.5, -189.0, -148.5, ry_ns, 0.10, m_road, g, 0.45, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -227.5, -192.0, -210.0, -204.0, ry, 0.10, m_road, g, 0.45, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -227.5, -192.0, -189.0, -183.0, ry, 0.10, m_road, g, 0.45, 12)

	# 6 Civilian Red-Roof Houses — Pitched 2-slope & 4-slope tiled roofs, plinth/pilasters,
	# recessed front doors + porch canopies + steps (100% clear of InteriorManager doors!),
	# 4-sided shuttered windows, sloped rooftop solar panels, stainless water tanks & AC units!
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")
	var houses: Array[Dictionary] = [
		{"name": "CivilianHouse_1", "pos": Vector2(-104.0, -218.0), "mat": "stucco_cream", "rot": 0.0,      "hip": false, "shutter": "shutter_green"},
		{"name": "CivilianHouse_2", "pos": Vector2(-124.0, -218.0), "mat": "stucco_mint",  "rot": 0.0,      "hip": true,  "shutter": "wood_door"},
		{"name": "CivilianHouse_3", "pos": Vector2(-168.0, -218.0), "mat": "stucco_sky",   "rot": 0.0,      "hip": false, "shutter": "shutter_green"},
		{"name": "CivilianHouse_4", "pos": Vector2(-104.0, -172.0), "mat": "stucco_peach", "rot": PI,       "hip": true,  "shutter": "wood_door"},
		{"name": "CivilianHouse_5", "pos": Vector2(-168.0, -172.0), "mat": "stucco_cream", "rot": PI,       "hip": false, "shutter": "shutter_green"},
		{"name": "CivilianHouse_6", "pos": Vector2(-202.0, -196.0), "mat": "stucco_mint",  "rot": PI * 0.5, "hip": true,  "shutter": "wood_door"},
	]
	for h in houses:
		var hn := Node3D.new()
		hn.name = h["name"]
		var hp: Vector2 = h["pos"]
		hn.position = Vector3(hp.x, g, hp.y)
		hn.rotation.y = h["rot"]
		add_child(hn)
		var wall_m := WorldBuilderUtils.get_mat(h["mat"])
		var sh_key: String = h["shutter"]
		WorldBuilderUtils.add_box(hn, Vector3(0, 2.1, 0), Vector3(10.5, 4.2, 8.0), wall_m, true, true)
		WorldBuilderUtils.add_building_trim(hn, 10.5, 4.2, 8.0, m_white, 0.44, -1.0)
		var ridge_h := 1.95
		if bool(h["hip"]):
			WorldBuilderUtils.add_hip_roof(hn, Vector3(0.0, 4.2, 0.0), 10.5, 8.0, ridge_h, m_roof_r, 0.80, true)
		else:
			WorldBuilderUtils.add_pitched_gable_roof(hn, Vector3(0.0, 4.2, 0.0), 10.5, 8.0, ridge_h, m_roof_r, wall_m, 0.80, true, true)
		# Front recessed wooden entrance door + porch canopy + steps (strictly <=0.48m depth -> local z=5.0 door 100% clear!)
		WorldBuilderUtils.add_framed_doorway(hn, Vector3(0.0, 0.0, 4.0), 0.0, 1.65, 2.38, true, "wood", true, true, 0.48)
		# Recessed framed shuttered windows on ALL 4 facades
		WorldBuilderUtils.add_recessed_window(hn, Vector3(-3.15, 2.05,  4.0), 0.0, 1.45, 1.25, true, false, sh_key)
		WorldBuilderUtils.add_recessed_window(hn, Vector3( 3.15, 2.05,  4.0), 0.0, 1.45, 1.25, true, false, sh_key)
		WorldBuilderUtils.add_recessed_window(hn, Vector3(-2.75, 2.05, -4.0), PI,  1.50, 1.25, true, false, sh_key)
		WorldBuilderUtils.add_recessed_window(hn, Vector3( 2.75, 2.05, -4.0), PI,  1.50, 1.25, true, false, sh_key)
		WorldBuilderUtils.add_recessed_window(hn, Vector3( 5.25, 2.05,  0.0),  PI * 0.5, 1.50, 1.25, true, false, sh_key)
		WorldBuilderUtils.add_recessed_window(hn, Vector3(-5.25, 2.05,  0.0), -PI * 0.5, 1.50, 1.25, true, false, sh_key)
		# Tilted rooftop solar panel mounted flush along front roof slope
		var slope_ang := atan2(ridge_h, 4.8)
		var sp := WorldBuilderUtils.add_box(hn, Vector3(1.5, 4.2 + ridge_h * 0.56, 1.95), Vector3(3.2, 0.10, 1.95), m_solar, false, false)
		sp.rotation.x = slope_ang
		# Rooftop stainless steel water tank perched on tidy rear concrete deck + side wall AC unit
		WorldBuilderUtils.add_box(hn, Vector3(-2.8, 4.85, -2.05), Vector3(2.2, 1.35, 1.85), m_white, false, false)
		WorldBuilderUtils.add_rooftop_water_tank(hn, Vector3(-2.8, 5.52, -2.05), 0.0, 0.72)
		WorldBuilderUtils.add_ac_unit(hn, Vector3(5.25, 2.55, -2.3), PI * 0.5)

		var is_rot_90 := absf(sin(float(h["rot"]))) > 0.5
		var occ_sx := 7.6 if is_rot_90 else 10.0
		var occ_sz := 10.0 if is_rot_90 else 7.6
		occluder_boxes.append(AABB(Vector3(hp.x - occ_sx * 0.5, g, hp.y - occ_sz * 0.5), Vector3(occ_sx, 4.1, occ_sz)))

	# Truong Tieu Hoc Truong Sa (-142, -238) — 4-slope hipped red-tile roof, framed school entrance
	# (door (-142, -232.6) = local (0, +5.4) 100% clear!), 4-sided shuttered windows & sign_school.png
	var sch := Node3D.new()
	sch.name = "TruongSaPrimarySchool"
	sch.position = Vector3(-142.0, g, -238.0)
	add_child(sch)
	WorldBuilderUtils.add_box(sch, Vector3(0, 2.5, 0), Vector3(19.0, 5.0, 8.6), WorldBuilderUtils.get_mat("stucco_peach"), true, true)
	WorldBuilderUtils.add_building_trim(sch, 19.0, 5.0, 8.6, m_white, 0.50, -1.0)
	WorldBuilderUtils.add_hip_roof(sch, Vector3(0.0, 5.0, 0.0), 19.0, 8.6, 2.35, m_roof_r, 0.95, true)
	WorldBuilderUtils.add_framed_doorway(sch, Vector3(0.0, 0.0, 4.3), 0.0, 2.2, 2.52, true, "wood", false, true, 0.54)
	WorldBuilderUtils.add_framed_sign(sch, Vector3(0.0, 3.88, 4.34), Vector2(6.0, 1.50), "signs/sign_school.png", 0.0, m_gold)
	for wx in [-6.8, -3.5, 3.5, 6.8]:
		WorldBuilderUtils.add_recessed_window(sch, Vector3(wx, 2.35,  4.3), 0.0, 1.75, 1.45, true, false, "shutter_green")
	for wx in [-6.0, -2.0, 2.0, 6.0]:
		WorldBuilderUtils.add_recessed_window(sch, Vector3(wx, 2.35, -4.3), PI,  1.75, 1.45, true, false, "shutter_green")
	WorldBuilderUtils.add_recessed_window(sch, Vector3( 9.5, 2.35, 0.0),  PI * 0.5, 1.75, 1.45, true, false, "shutter_green")
	WorldBuilderUtils.add_recessed_window(sch, Vector3(-9.5, 2.35, 0.0), -PI * 0.5, 1.75, 1.45, true, false, "shutter_green")
	WorldBuilderUtils.add_box(sch, Vector3(-6.2, 5.55, -2.2), Vector3(2.4, 1.35, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(sch, Vector3(-6.2, 6.22, -2.2), 0.0, 0.85)
	WorldBuilderUtils.add_ac_unit(sch, Vector3( 9.5, 2.8, -2.5),  PI * 0.5)
	WorldBuilderUtils.add_ac_unit(sch, Vector3(-9.5, 2.8, -2.5), -PI * 0.5)
	occluder_boxes.append(AABB(Vector3(-151.0, g, -242.0), Vector3(18.0, 4.8, 8.2)))

	# Tram Y Te Quan Dan Y (-124, -168) — 4-slope hipped blue roof, West glazed clinic door
	# (door (-132, -168) = local (-8.0, 0) 100% clear!), sign_medical_clinic.png & 4-sided windows
	var med := Node3D.new()
	med.name = "MedicalClinic"
	med.position = Vector3(-124.0, g, -168.0)
	add_child(med)
	WorldBuilderUtils.add_box(med, Vector3(0, 2.5, 0), Vector3(14.0, 5.0, 10.0), m_white, true, true)
	WorldBuilderUtils.add_building_trim(med, 14.0, 5.0, 10.0, WorldBuilderUtils.get_mat("granite_plinth"), 0.50, -1.0)
	WorldBuilderUtils.add_hip_roof(med, Vector3(0.0, 5.0, 0.0), 14.0, 10.0, 2.20, m_roof_b, 0.90, true)
	WorldBuilderUtils.add_framed_doorway(med, Vector3(-7.0, 0.0, 0.0), -PI * 0.5, 2.1, 2.48, true, "glass", false, true, 0.48)
	WorldBuilderUtils.add_framed_sign(med, Vector3(-7.04, 3.86, 0.0), Vector2(5.2, 1.30), "signs/sign_medical_clinic.png", -PI * 0.5, m_red)
	# Crisp sculpted red medical cross on North & South facades
	for sz_sign in [-1.0, 1.0]:
		WorldBuilderUtils.add_box(med, Vector3(0.0, 3.65, sz_sign * 5.08), Vector3(1.65, 0.48, 0.12), m_red, false, false)
		WorldBuilderUtils.add_box(med, Vector3(0.0, 3.65, sz_sign * 5.08), Vector3(0.48, 1.65, 0.12), m_red, false, false)
	for wz in [-3.3, 3.3]:
		WorldBuilderUtils.add_recessed_window(med, Vector3(-7.0, 2.30, wz), -PI * 0.5, 1.45, 1.35, false, true)
		WorldBuilderUtils.add_recessed_window(med, Vector3( 7.0, 2.30, wz),  PI * 0.5, 1.65, 1.35, false, true)
	for wx in [-4.0, 4.0]:
		WorldBuilderUtils.add_recessed_window(med, Vector3(wx, 2.30, -5.0), PI,  1.65, 1.35, false, true)
		WorldBuilderUtils.add_recessed_window(med, Vector3(wx, 2.30,  5.0), 0.0, 1.65, 1.35, false, true)
	WorldBuilderUtils.add_box(med, Vector3(4.2, 5.55, 2.6), Vector3(2.4, 1.35, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(med, Vector3(4.2, 6.22, 2.6), 0.0, 0.82)
	WorldBuilderUtils.add_ac_unit(med, Vector3(7.0, 2.6, 0.0), PI * 0.5)
	WorldBuilderUtils.add_ac_unit(med, Vector3(0.0, 1.8, 5.0), 0.0)
	occluder_boxes.append(AABB(Vector3(-131.0, g, -173.0), Vector3(14.0, 4.8, 10.0)))

	# Vuon Rau Tang Gia (-94, -246)
	var veg := Node3D.new()
	veg.name = "VegetableGarden"
	veg.position = Vector3(-94.0, g, -246.0)
	add_child(veg)
	for gz in [-4.5, -1.5, 1.5, 4.5]:
		WorldBuilderUtils.add_box(veg, Vector3(0, 0.25, gz), Vector3(14.0, 0.5, 1.8), m_soil, true, false)
		WorldBuilderUtils.add_box(veg, Vector3(0, 0.62, gz), Vector3(13.2, 0.32, 1.4), m_crop, false, false)
	# Perimeter windbreak poles
	for px in [-8.0, 0.0, 8.0]:
		for pz in [-6.5, 6.5]:
			WorldBuilderUtils.add_box(veg, Vector3(px, 1.4, pz), Vector3(0.18, 2.8, 0.18), m_wood, false, false)

	# Nha Van Hoa & Thu Vien (-218, -218) — Formal 4-slope hipped red-tile roof, East double door
	# (door (-209, -218) = local (+9.0, 0) 100% clear!), sign_cultural_hall.png & 4-sided windows
	var cul := Node3D.new()
	cul.name = "CulturalHallLibrary"
	cul.position = Vector3(-218.0, g, -218.0)
	add_child(cul)
	WorldBuilderUtils.add_box(cul, Vector3(0, 3.0, 0), Vector3(16.0, 6.0, 12.0), WorldBuilderUtils.get_mat("stucco_cream"), true, true)
	WorldBuilderUtils.add_building_trim(cul, 16.0, 6.0, 12.0, m_white, 0.55, -1.0)
	WorldBuilderUtils.add_hip_roof(cul, Vector3(0.0, 6.0, 0.0), 16.0, 12.0, 2.65, m_roof_r, 1.0, true)
	WorldBuilderUtils.add_framed_doorway(cul, Vector3(8.0, 0.0, 0.0), PI * 0.5, 2.5, 2.75, true, "wood", true, true, 0.48)
	WorldBuilderUtils.add_framed_sign(cul, Vector3(8.05, 4.78, 0.0), Vector2(6.4, 1.60), "signs/sign_cultural_hall.png", PI * 0.5, m_gold)
	for wz in [-3.9, 3.9]:
		WorldBuilderUtils.add_recessed_window(cul, Vector3( 8.0, 2.75, wz),  PI * 0.5, 1.65, 1.65, true, false)
		WorldBuilderUtils.add_recessed_window(cul, Vector3(-8.0, 2.75, wz), -PI * 0.5, 1.65, 1.65, true, false)
	for wx in [-4.5, 0.0, 4.5]:
		WorldBuilderUtils.add_recessed_window(cul, Vector3(wx, 2.75,  6.0), 0.0, 1.85, 1.65, true, false)
		WorldBuilderUtils.add_recessed_window(cul, Vector3(wx, 2.75, -6.0), PI,  1.85, 1.65, true, false)
	WorldBuilderUtils.add_box(cul, Vector3(-4.8, 6.65, -3.2), Vector3(2.4, 1.4, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(cul, Vector3(-4.8, 7.35, -3.2), 0.0, 0.85)
	WorldBuilderUtils.add_ac_unit(cul, Vector3( 0.0, 1.5, -6.0), PI)
	WorldBuilderUtils.add_ac_unit(cul, Vector3(-8.0, 2.6,  0.0), -PI * 0.5)
	occluder_boxes.append(AABB(Vector3(-226.0, g, -224.0), Vector3(16.0, 5.8, 12.0)))

	# Quan Nuoc & Tap Hoa Quan Dan (-218, -172) — Pitched coastal roof, cozy East awning,
	# framed shop door (door (-210.8, -172) = local (+7.2, 0) 100% clear!), sign_town_cafe.png & 4-sided windows
	var cafe := Node3D.new()
	cafe.name = "TownCafeShop"
	cafe.position = Vector3(-218.0, g, -172.0)
	add_child(cafe)
	var m_sky := WorldBuilderUtils.get_mat("stucco_sky")
	WorldBuilderUtils.add_box(cafe, Vector3(0, 2.2, 0), Vector3(12.0, 4.4, 9.0), m_sky, true, true)
	WorldBuilderUtils.add_building_trim(cafe, 12.0, 4.4, 9.0, m_white, 0.42, -1.0)
	WorldBuilderUtils.add_pitched_gable_roof(cafe, Vector3(0.0, 4.4, 0.0), 12.0, 9.0, 1.85, m_roof_b, m_sky, 0.85, true, true)
	WorldBuilderUtils.add_framed_doorway(cafe, Vector3(6.0, 0.0, 0.0), PI * 0.5, 2.0, 2.40, true, "wood", false, true, 0.48)
	# Overhead striped coastal cafe awning & crisp signboard above
	var awn := WorldBuilderUtils.add_box(cafe, Vector3(7.15, 2.78, 0.0), Vector3(2.4, 0.12, 8.6), m_red, false, false)
	awn.rotation.z = -0.22
	WorldBuilderUtils.add_box(cafe, Vector3(8.30, 2.46, 0.0), Vector3(0.10, 0.22, 8.6), m_white, false, false)
	WorldBuilderUtils.add_framed_sign(cafe, Vector3(6.05, 3.78, 0.0), Vector2(4.6, 1.15), "signs/sign_town_cafe.png", PI * 0.5, m_gold)
	for wz in [-2.85, 2.85]:
		WorldBuilderUtils.add_recessed_window(cafe, Vector3( 6.0, 2.0, wz),  PI * 0.5, 1.45, 1.25, true, false, "wood_door")
		WorldBuilderUtils.add_recessed_window(cafe, Vector3(-6.0, 2.0, wz), -PI * 0.5, 1.45, 1.25, true, false, "wood_door")
	for wx in [-3.0, 3.0]:
		WorldBuilderUtils.add_recessed_window(cafe, Vector3(wx, 2.0,  4.5), 0.0, 1.55, 1.25, true, false, "wood_door")
		WorldBuilderUtils.add_recessed_window(cafe, Vector3(wx, 2.0, -4.5), PI,  1.55, 1.25, true, false, "wood_door")
	WorldBuilderUtils.add_box(cafe, Vector3(-3.4, 4.85, -2.2), Vector3(2.2, 1.3, 1.9), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(cafe, Vector3(-3.4, 5.50, -2.2), 0.0, 0.75)
	WorldBuilderUtils.add_ac_unit(cafe, Vector3(-6.0, 2.5, 0.0), -PI * 0.5)

	# Tram Khi Tuong Thuy Van (-174, -257) — Pitched blue roof, framed technical door
	# (door (-174, -252.8) = local (0, +4.2) 100% clear!), sign_meteo_station.png,
	# 4-sided windows, Stevenson weather box & spinning 3-cup anemometer!
	var met := Node3D.new()
	met.name = "MeteoStation"
	met.position = Vector3(-174.0, py, -257.0)
	add_child(met)
	WorldBuilderUtils.add_box(met, Vector3(0, 2.0, 0), Vector3(8.4, 4.0, 6.4), m_white, true, true)
	WorldBuilderUtils.add_building_trim(met, 8.4, 4.0, 6.4, WorldBuilderUtils.get_mat("navy_steel"), 0.40, -1.0)
	WorldBuilderUtils.add_pitched_gable_roof(met, Vector3(0.0, 4.0, 0.0), 8.4, 6.4, 1.55, m_roof_b, m_white, 0.65, true, true)
	WorldBuilderUtils.add_framed_doorway(met, Vector3(0.0, 0.0, 3.2), 0.0, 1.65, 2.25, false, "glass", false, true, 0.42)
	WorldBuilderUtils.add_framed_sign(met, Vector3(0.0, 3.26, 3.24), Vector2(4.4, 1.10), "signs/sign_meteo_station.png", 0.0, m_white)
	WorldBuilderUtils.add_recessed_window(met, Vector3(-2.6, 1.95,  3.2), 0.0, 1.25, 1.15, false, true)
	WorldBuilderUtils.add_recessed_window(met, Vector3( 2.6, 1.95,  3.2), 0.0, 1.25, 1.15, false, true)
	WorldBuilderUtils.add_recessed_window(met, Vector3(-2.2, 1.95, -3.2), PI,  1.35, 1.15, false, false)
	WorldBuilderUtils.add_recessed_window(met, Vector3( 2.2, 1.95, -3.2), PI,  1.35, 1.15, false, false)
	WorldBuilderUtils.add_recessed_window(met, Vector3( 4.2, 1.95,  0.0),  PI * 0.5, 1.35, 1.15, false, false)
	WorldBuilderUtils.add_recessed_window(met, Vector3(-4.2, 1.95,  0.0), -PI * 0.5, 1.35, 1.15, false, false)
	WorldBuilderUtils.add_ac_unit(met, Vector3(-4.2, 2.3, -1.8), -PI * 0.5)
	# Classic white louvered Stevenson meteorological shelter box beside anemometer mast
	WorldBuilderUtils.add_box(met, Vector3(5.6, 1.45, -2.0), Vector3(0.95, 0.85, 0.95), m_white, false, false)
	WorldBuilderUtils.add_box(met, Vector3(5.6, 1.94, -2.0), Vector3(1.15, 0.14, 1.15), m_roof_b, false, false)
	for lx in [-0.36, 0.36]:
		for lz in [-0.36, 0.36]:
			WorldBuilderUtils.add_box(met, Vector3(5.6 + lx, 0.52, -2.0 + lz), Vector3(0.08, 1.04, 0.08), m_white, false, false)
	# Anemometer wind mast
	WorldBuilderUtils.add_cylinder(met, Vector3(5.4, 4.6, 0), 0.10, 0.16, 9.2, m_white, true, false, 8)
	var rotor := Node3D.new()
	rotor.name = "AnemometerRotor"
	rotor.position = Vector3(5.4, 9.25, 0)
	met.add_child(rotor)
	for ci in range(3):
		var a := (float(ci) / 3.0) * TAU
		var arm := Node3D.new()
		arm.rotation.y = a
		rotor.add_child(arm)
		WorldBuilderUtils.add_box(arm, Vector3(0.42, 0, 0), Vector3(0.84, 0.06, 0.06), m_steel, false, false)
		WorldBuilderUtils.add_cylinder(arm, Vector3(0.86, 0, 0), 0.14, 0.14, 0.14, m_red, false, false, 8)
	_anemometer_rotor = rotor

	# Tram Dien Mat Troi & Loc Nuoc RO (-242, -246)
	var sro := Node3D.new()
	sro.name = "SolarAndROStation"
	sro.position = Vector3(-242.0, g, -246.0)
	add_child(sro)
	var ro_house := Node3D.new()
	ro_house.position = Vector3(-6.0, 0.0, -4.0)
	sro.add_child(ro_house)
	WorldBuilderUtils.add_box(ro_house, Vector3(0.0, 1.9, 0.0), Vector3(7.0, 3.8, 5.6), m_white, true, true)
	WorldBuilderUtils.add_building_trim(ro_house, 7.0, 3.8, 5.6, WorldBuilderUtils.get_mat("navy_steel"), 0.38, -1.0)
	WorldBuilderUtils.add_pitched_gable_roof(ro_house, Vector3(0.0, 3.8, 0.0), 7.0, 5.6, 1.35, m_metal, m_white, 0.60, true, true)
	WorldBuilderUtils.add_framed_doorway(ro_house, Vector3(0.0, 0.0, 2.8), 0.0, 1.5, 2.2, false, "steel", true, true, 0.40)
	WorldBuilderUtils.add_recessed_window(ro_house, Vector3( 3.5, 2.0, 0.0),  PI * 0.5, 1.3, 1.1, false, false)
	WorldBuilderUtils.add_recessed_window(ro_house, Vector3(-3.5, 2.0, 0.0), -PI * 0.5, 1.3, 1.1, false, false)
	WorldBuilderUtils.add_ac_unit(ro_house, Vector3(0.0, 2.2, -2.8), PI)
	# 2 Stainless steel RO desalination tanks
	WorldBuilderUtils.add_cylinder(sro, Vector3(2.0, 2.6, -5.0), 1.85, 1.85, 5.2, m_steel, true, true, 14)
	WorldBuilderUtils.add_cylinder(sro, Vector3(6.8, 2.6, -5.0), 1.85, 1.85, 5.2, m_steel, true, true, 14)
	# MultiMeshInstance3D: 18 tilted Solar Panels + 36 steel support legs (2 draw calls total!)
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(2.4, 0.12, 1.45)
	panel_mesh.material = m_solar
	var p_xforms: Array[Transform3D] = []
	var post_xforms: Array[Transform3D] = []
	var tilt := Basis.from_euler(Vector3(0.36, 0.0, 0.0))
	for row in range(3):
		for col in range(6):
			var px := -7.5 + float(col) * 3.0
			var pz := 1.5 + float(row) * 2.8
			p_xforms.append(Transform3D(tilt, Vector3(px, 1.15, pz)))
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px - 0.85, 0.56, pz)))
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px + 0.85, 0.56, pz)))
	WorldBuilderUtils.create_multimesh(sro, "SolarPanelsMultiMesh", panel_mesh, p_xforms, false, 360.0)
	var post_mesh := CylinderMesh.new()
	post_mesh.top_radius = 0.075
	post_mesh.bottom_radius = 0.09
	post_mesh.height = 1.12
	post_mesh.radial_segments = 6
	post_mesh.material = m_steel
	WorldBuilderUtils.create_multimesh(sro, "SolarPanelPostsMultiMesh", post_mesh, post_xforms, false, 300.0)
	# Invisible single bounding collider around solar array so NPCs route around panels cleanly
	var solar_col_body := StaticBody3D.new()
	solar_col_body.collision_layer = 1
	solar_col_body.collision_mask = 0
	solar_col_body.position = Vector3(0.0, 1.0, 4.3)
	var sc := CollisionShape3D.new()
	var sb := BoxShape3D.new()
	sb.size = Vector3(18.5, 2.0, 8.2)
	sc.shape = sb
	solar_col_body.add_child(sc)
	sro.add_child(solar_col_body)
