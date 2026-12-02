extends Node3D
class_name FishingLockAndTown

## SW Fishermen's Logistics Lock (basin x in [-285,-148], z in [-118,-42], 26m mouth at (-285,-78))
## + 4 TauCa.glb Fishing Boats on live 24h schedule (depart 05:30, return ~15:00, visibility_range_end LOD)
## + Complete Truong Sa Residential Town (6 red-roof homes, School, Medical Clinic at (-124,-168),
##   Vegetable Garden, Cultural Hall (-218,-218), Cafe (-218,-172), Meteo Station (-174,-257), Solar/RO (-242,-246)).

var occluder_boxes: Array[AABB] = []

var _anemometer_rotor: Node3D = null
var _fishing_boats: Array[Dictionary] = []
var _storm_shelter_active: bool = false


func set_storm_shelter_active(active: bool) -> void:
	_storm_shelter_active = active


func _ready() -> void:
	_build_fishing_lock_breakwaters()
	_build_fishing_lock_quays_and_stations()
	_build_fishing_fleet_4_boats()
	_build_residential_town_roads_and_buildings()


func _process(delta: float) -> void:
	if _anemometer_rotor != null:
		_anemometer_rotor.rotation.y += delta * (2.6 + GameState.wind_strength * 5.2)
	_update_fishing_fleet()


func _build_fishing_lock_breakwaters() -> void:
	var m_rock := WorldBuilderUtils.get_mat("rock_breakwater")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	# Two breakwater arms enclosing basin x in [-285,-148], z in [-118,-42]
	# Mouth width = 26m centered at (-285, -78): North jaw ends z=-91, South jaw starts z=-65
	# 1. North-West Arm: connects shore (-245,-138) west to (-285,-138) and south to (-285,-91)
	WorldBuilderUtils.add_box(self, Vector3(-267.0, -0.5, -133.0), Vector3(44.0, 6.4, 12.0), m_rock, true, false, "LockArmNW_Horiz")
	WorldBuilderUtils.add_box(self, Vector3(-285.0, -0.5, -113.0), Vector3(12.0, 6.4, 44.0), m_rock, true, false, "LockArmNW_Vert")

	# 2. South-West & South Arm: from (-285,-65) south to (-285,-42) then east to (-148,-42) and north to (-148,-118)
	WorldBuilderUtils.add_box(self, Vector3(-285.0, -0.5, -53.5), Vector3(12.0, 6.4, 23.0), m_rock, true, false, "LockArmSW_Vert")
	WorldBuilderUtils.add_box(self, Vector3(-216.5, -0.5, -42.0), Vector3(145.0, 6.4, 12.0), m_rock, true, false, "LockArmSouth")
	WorldBuilderUtils.add_box(self, Vector3(-148.0, -0.5, -82.0), Vector3(12.0, 6.4, 72.0), m_rock, true, false, "LockArmEast")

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
	var m_conc := WorldBuilderUtils.get_mat("concrete")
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

	# Smooth walkable connector ramp North into Town coastal road (-186, -144)
	WorldBuilderUtils.add_ramp(
		self,
		Vector3(-186.0, OceanPhysics.ISLAND_BRANCH_ROAD_Y, -145.0),
		Vector3(-186.0, qy, -137.5),
		12.0,
		m_conc
	)

	# 1. Tram Thu Mua Hai San (-174, qy, -128)
	var mkt := Node3D.new()
	mkt.name = "SeafoodMarketStation"
	mkt.position = Vector3(-174.0, qy, -128.0)
	add_child(mkt)
	WorldBuilderUtils.add_box(mkt, Vector3(0, 2.2, 0), Vector3(14.0, 4.4, 8.2), m_cream, true, true)
	WorldBuilderUtils.add_box(mkt, Vector3(0, 4.85, 0), Vector3(16.0, 0.9, 10.0), m_roof_b, false, true)
	occluder_boxes.append(AABB(Vector3(-181.0, qy, -132.0), Vector3(14.0, 4.4, 8.0)))

	# 2. Tram Da Lanh & Dau Diesel (-204, qy, -128)
	var ice := Node3D.new()
	ice.name = "IceAndFuelStation"
	ice.position = Vector3(-204.0, qy, -128.0)
	add_child(ice)
	WorldBuilderUtils.add_box(ice, Vector3(-2.5, 2.1, 0), Vector3(9.5, 4.2, 7.6), m_cream, true, true)
	WorldBuilderUtils.add_box(ice, Vector3(-2.5, 4.6, 0), Vector3(10.8, 0.8, 8.8), m_roof_r, false, true)
	# Twin diesel / cold water silos
	WorldBuilderUtils.add_cylinder(ice, Vector3(4.5, 2.4, -1.6), 1.4, 1.4, 4.8, m_steel, true, true, 12)
	WorldBuilderUtils.add_cylinder(ice, Vector3(4.5, 2.4,  1.8), 1.4, 1.4, 4.8, m_steel, true, true, 12)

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


func _build_fishing_fleet_4_boats() -> void:
	var boat_packed := load("res://assets/models/TauCa.glb") as PackedScene
	if boat_packed == null:
		return

	# 4 boats with staggered departure offsets (05:30 -> 06:30) and return (~14:30 -> 16:00)
	var configs: Array[Dictionary] = [
		{
			"name": "FishingBoat_KH901",
			"berth": Vector2(-178.0, -104.0),
			"staging": Vector2(-246.0, -82.0),
			"mouth": Vector2(-294.0, -78.0),
			"offshore_center": Vector2(-415.0, -105.0),
			"orbit_rx": 58.0, "orbit_rz": 34.0, "phase": 0.0,
			"depart_h": 5.50, "return_h": 14.65
		},
		{
			"name": "FishingBoat_BD942",
			"berth": Vector2(-186.0, -84.0),
			"staging": Vector2(-248.0, -76.0),
			"mouth": Vector2(-294.0, -78.0),
			"offshore_center": Vector2(-455.0, -25.0),
			"orbit_rx": 65.0, "orbit_rz": 42.0, "phase": 1.6,
			"depart_h": 5.65, "return_h": 14.85
		},
		{
			"name": "FishingBoat_QNg918",
			"berth": Vector2(-228.0, -102.0),
			"staging": Vector2(-254.0, -80.0),
			"mouth": Vector2(-294.0, -78.0),
			"offshore_center": Vector2(-385.0, 35.0),
			"orbit_rx": 52.0, "orbit_rz": 38.0, "phase": 3.1,
			"depart_h": 5.80, "return_h": 15.05
		},
		{
			"name": "FishingBoat_PY964",
			"berth": Vector2(-232.0, -68.0),
			"staging": Vector2(-256.0, -74.0),
			"mouth": Vector2(-294.0, -78.0),
			"offshore_center": Vector2(-485.0, -155.0),
			"orbit_rx": 62.0, "orbit_rz": 40.0, "phase": 4.7,
			"depart_h": 5.95, "return_h": 15.25
		},
	]

	for cfg in configs:
		var anchor := Node3D.new()
		anchor.name = cfg["name"]
		var berth: Vector2 = cfg["berth"]
		anchor.position = Vector3(berth.x, 0.0, berth.y)
		add_child(anchor)

		var inst := boat_packed.instantiate() as Node3D
		anchor.add_child(inst)
		# Normalize 24m fishing vessel with visibility_range_end = 420m LOD for Metal 60 FPS!
		WorldBuilderUtils.normalize_ship_glb(inst, 24.0, -0.45, PI * 0.5, 420.0)

		cfg["node"] = anchor
		_fishing_boats.append(cfg)

	_update_fishing_fleet()


func _update_fishing_fleet() -> void:
	var h := GameState.time_of_day
	for b in _fishing_boats:
		var node: Node3D = b["node"]
		var berth: Vector2 = b["berth"]
		var staging: Vector2 = b["staging"]
		var mouth: Vector2 = b["mouth"]
		var center: Vector2 = b["offshore_center"]
		var rx: float = b["orbit_rx"]
		var rz: float = b["orbit_rz"]
		var phase: float = b["phase"]
		var dep_h: float = b["depart_h"]
		var ret_h: float = b["return_h"]

		var pos2 := berth
		var heading_vec := Vector2(-1.0, 0.0)

		var orbit_entry := Vector2(center.x + cos(phase) * rx, center.y + sin(phase) * rz)

		if _storm_shelter_active or GameState.storm_factor > 0.55:
			# All 4 fishing boats immediately shelter safely inside the Fishing Lock basin!
			pos2 = berth
			heading_vec = Vector2(-1.0, 0.0)
		elif h >= dep_h and h < dep_h + 0.75:
			# Departing lock through 26m western mouth (-285, -78)
			var u := (h - dep_h) / 0.75
			if u < 0.35:
				var k := u / 0.35
				pos2 = berth.lerp(staging, k)
				heading_vec = staging - berth
			elif u < 0.65:
				var k := (u - 0.35) / 0.30
				pos2 = staging.lerp(mouth, k)
				heading_vec = mouth - staging
			else:
				var k := (u - 0.65) / 0.35
				pos2 = mouth.lerp(orbit_entry, k)
				heading_vec = orbit_entry - mouth
		elif h >= dep_h + 0.75 and h < ret_h:
			# Offshore fishing cruise loop
			var dur := maxf(ret_h - (dep_h + 0.75), 0.1)
			var ang := phase + ((h - (dep_h + 0.75)) / dur) * TAU * 2.0
			pos2 = Vector2(center.x + cos(ang) * rx, center.y + sin(ang) * rz)
			heading_vec = Vector2(-sin(ang) * rx, cos(ang) * rz)
		elif h >= ret_h and h < ret_h + 0.75:
			# Returning through 26m western mouth back into berth (~15:00)
			var u := (h - ret_h) / 0.75
			if u < 0.35:
				var k := u / 0.35
				pos2 = orbit_entry.lerp(mouth, k)
				heading_vec = mouth - orbit_entry
			elif u < 0.65:
				var k := (u - 0.35) / 0.30
				pos2 = mouth.lerp(staging, k)
				heading_vec = staging - mouth
			else:
				var k := (u - 0.65) / 0.35
				pos2 = staging.lerp(berth, k)
				heading_vec = berth - staging
		else:
			pos2 = berth
			heading_vec = Vector2(-1.0, 0.0)

		var wy := OceanPhysics.sample_wave_height(pos2.x, pos2.y)
		var wn := OceanPhysics.sample_wave_normal(pos2.x, pos2.y)
		node.position = Vector3(pos2.x, wy, pos2.y)
		if heading_vec.length_squared() > 0.0001:
			var target_yaw := atan2(-heading_vec.x, -heading_vec.y)
			node.rotation.y = target_yaw
		node.rotation.x = clampf(wn.z * 0.50, -0.14, 0.14)
		node.rotation.z = clampf(-wn.x * 0.50, -0.14, 0.14)


func _build_residential_town_roads_and_buildings() -> void:
	var g := OceanPhysics.ISLAND_GROUND_Y
	var ry := OceanPhysics.ISLAND_BRANCH_ROAD_Y
	var py := OceanPhysics.ISLAND_PLAZA_Y

	var m_road := WorldBuilderUtils.get_mat("road_asphalt")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_roof_r := WorldBuilderUtils.get_mat("roof_red")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_solar := WorldBuilderUtils.get_mat("solar_panel")
	var m_win := WorldBuilderUtils.get_mat("window_glow")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_crop := WorldBuilderUtils.get_mat("crop_green")
	var m_wood := WorldBuilderUtils.get_mat("wood_brown")
	var m_steel := WorldBuilderUtils.get_mat("stainless")

	# Town Roads (0 Z-fighting hierarchy: road Y=2.44, courtyards Y=2.47)
	# North-South Avenue: x in [-145.8, -138.2], z in [-234, -143] — 100% clear!
	WorldBuilderUtils.add_slab(self, -145.8, -138.2, -234.0, -143.0, ry, 0.10, m_road, false)
	# Coastal Promenade: x in [-225, -80], z in [-148.5, -143.5]
	WorldBuilderUtils.add_slab(self, -225.0, -80.0, -148.5, -143.5, ry, 0.10, m_plaza, false)
	# West Turnaround Square (-184, -196)
	WorldBuilderUtils.add_slab(self, -192.0, -176.0, -204.0, -188.0, py, 0.12, m_plaza, false)
	# School Courtyard (-155..-129, -244..-229)
	WorldBuilderUtils.add_slab(self, -155.0, -129.0, -244.0, -229.0, py, 0.12, m_plaza, false)
	# West Service Lane to Cultural Hall / Cafe / Solar RO (-228..-212)
	WorldBuilderUtils.add_slab(self, -228.0, -208.0, -246.0, -148.0, ry, 0.10, m_road, false)

	# 6 Civilian Red-Roof Houses with rooftop solar panels
	var houses: Array[Dictionary] = [
		{"name": "CivilianHouse_1", "pos": Vector2(-104.0, -218.0), "mat": "stucco_cream", "rot": 0.0},
		{"name": "CivilianHouse_2", "pos": Vector2(-124.0, -218.0), "mat": "stucco_mint",  "rot": 0.0},
		{"name": "CivilianHouse_3", "pos": Vector2(-168.0, -218.0), "mat": "stucco_sky",   "rot": 0.0},
		{"name": "CivilianHouse_4", "pos": Vector2(-104.0, -172.0), "mat": "stucco_peach", "rot": PI},
		{"name": "CivilianHouse_5", "pos": Vector2(-168.0, -172.0), "mat": "stucco_cream", "rot": PI},
		{"name": "CivilianHouse_6", "pos": Vector2(-202.0, -196.0), "mat": "stucco_mint",  "rot": PI * 0.5},
	]
	for h in houses:
		var hn := Node3D.new()
		hn.name = h["name"]
		var hp: Vector2 = h["pos"]
		hn.position = Vector3(hp.x, g, hp.y)
		hn.rotation.y = h["rot"]
		add_child(hn)
		var wall_m := WorldBuilderUtils.get_mat(h["mat"])
		WorldBuilderUtils.add_box(hn, Vector3(0, 2.1, 0), Vector3(10.5, 4.2, 8.0), wall_m, true, true)
		WorldBuilderUtils.add_box(hn, Vector3(0, 4.65, 0), Vector3(11.8, 0.95, 9.2), m_roof_r, false, true)
		WorldBuilderUtils.add_box(hn, Vector3(0, 5.25, 0), Vector3(3.6, 0.14, 2.2), m_solar, false, false)
		WorldBuilderUtils.add_box(hn, Vector3(-2.6, 2.1, 4.06), Vector3(1.6, 1.3, 0.1), m_win, false, false)
		WorldBuilderUtils.add_box(hn, Vector3( 2.6, 2.1, 4.06), Vector3(1.6, 1.3, 0.1), m_win, false, false)
		occluder_boxes.append(AABB(Vector3(hp.x - 5.0, g, hp.y - 3.8), Vector3(10.0, 4.1, 7.6)))

	# Truong Tieu Hoc Truong Sa (-142, -238)
	var sch := Node3D.new()
	sch.name = "TruongSaPrimarySchool"
	sch.position = Vector3(-142.0, g, -238.0)
	add_child(sch)
	WorldBuilderUtils.add_box(sch, Vector3(0, 2.5, 0), Vector3(19.0, 5.0, 8.6), WorldBuilderUtils.get_mat("stucco_peach"), true, true)
	WorldBuilderUtils.add_box(sch, Vector3(0, 5.5, 0), Vector3(20.6, 1.1, 9.8), m_roof_r, false, true)
	for wx in [-6.0, -2.0, 2.0, 6.0]:
		WorldBuilderUtils.add_box(sch, Vector3(wx, 2.4, 4.36), Vector3(2.0, 1.5, 0.1), m_win, false, false)
	occluder_boxes.append(AABB(Vector3(-151.0, g, -242.0), Vector3(18.0, 4.8, 8.2)))

	# Tram Y Te Quan Dan Y cleanly at (-124, -168) — 100% clear of N-S avenue x in [-145.8, -138.2]!
	var med := Node3D.new()
	med.name = "MedicalClinic"
	med.position = Vector3(-124.0, g, -168.0)
	add_child(med)
	WorldBuilderUtils.add_box(med, Vector3(0, 2.5, 0), Vector3(14.0, 5.0, 10.0), m_white, true, true)
	WorldBuilderUtils.add_box(med, Vector3(0, 5.45, 0), Vector3(15.4, 0.95, 11.2), m_roof_b, false, true)
	# Red medical cross on West & North facades
	WorldBuilderUtils.add_box(med, Vector3(-7.08, 3.3, 0), Vector3(0.12, 1.8, 0.55), m_red, false, false)
	WorldBuilderUtils.add_box(med, Vector3(-7.08, 3.3, 0), Vector3(0.12, 0.55, 1.8), m_red, false, false)
	WorldBuilderUtils.add_box(med, Vector3(0, 3.3, -5.08), Vector3(1.8, 0.55, 0.12), m_red, false, false)
	WorldBuilderUtils.add_box(med, Vector3(0, 3.3, -5.08), Vector3(0.55, 1.8, 0.12), m_red, false, false)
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

	# Nha Van Hoa & Thu Vien (-218, -218)
	var cul := Node3D.new()
	cul.name = "CulturalHallLibrary"
	cul.position = Vector3(-218.0, g, -218.0)
	add_child(cul)
	WorldBuilderUtils.add_box(cul, Vector3(0, 3.0, 0), Vector3(16.0, 6.0, 12.0), WorldBuilderUtils.get_mat("stucco_cream"), true, true)
	WorldBuilderUtils.add_box(cul, Vector3(0, 6.55, 0), Vector3(18.0, 1.2, 13.8), m_roof_r, false, true)
	WorldBuilderUtils.add_box(cul, Vector3(8.08, 3.0, 0), Vector3(0.12, 2.0, 5.2), m_win, false, false)
	occluder_boxes.append(AABB(Vector3(-226.0, g, -224.0), Vector3(16.0, 5.8, 12.0)))

	# Quan Nuoc & Tap Hoa Quan Dan (-218, -172)
	var cafe := Node3D.new()
	cafe.name = "TownCafeShop"
	cafe.position = Vector3(-218.0, g, -172.0)
	add_child(cafe)
	WorldBuilderUtils.add_box(cafe, Vector3(0, 2.2, 0), Vector3(12.0, 4.4, 9.0), WorldBuilderUtils.get_mat("stucco_sky"), true, true)
	WorldBuilderUtils.add_box(cafe, Vector3(0, 4.8, 0), Vector3(13.6, 0.85, 10.6), m_roof_b, false, true)
	# Outdoor awning facing East lane
	var awn := WorldBuilderUtils.add_box(cafe, Vector3(7.4, 3.0, 0), Vector3(3.4, 0.18, 8.6), m_red, false, false)
	awn.rotation.z = -0.22

	# Tram Khi Tuong Thuy Van (-174, -257) — clean of 1.05km jogging track, with spinning 3-cup anemometer!
	var met := Node3D.new()
	met.name = "MeteoStation"
	met.position = Vector3(-174.0, g, -257.0)
	add_child(met)
	WorldBuilderUtils.add_box(met, Vector3(0, 2.0, 0), Vector3(8.4, 4.0, 6.4), m_white, true, true)
	WorldBuilderUtils.add_box(met, Vector3(0, 4.35, 0), Vector3(9.4, 0.7, 7.4), m_roof_b, false, true)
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
	WorldBuilderUtils.add_box(sro, Vector3(-6.0, 1.9, -4.0), Vector3(7.0, 3.8, 5.6), m_white, true, true)
	# 2 Stainless steel RO desalination tanks
	WorldBuilderUtils.add_cylinder(sro, Vector3(2.0, 2.6, -5.0), 1.85, 1.85, 5.2, m_steel, true, true, 14)
	WorldBuilderUtils.add_cylinder(sro, Vector3(6.8, 2.6, -5.0), 1.85, 1.85, 5.2, m_steel, true, true, 14)
	# MultiMeshInstance3D: 18 tilted Solar Panels in 3 neat rows
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(2.4, 0.12, 1.45)
	panel_mesh.material = m_solar
	var p_xforms: Array[Transform3D] = []
	var tilt := Basis.from_euler(Vector3(0.36, 0.0, 0.0))
	for row in range(3):
		for col in range(6):
			var px := -7.5 + float(col) * 3.0
			var pz := 1.5 + float(row) * 2.8
			p_xforms.append(Transform3D(tilt, Vector3(px, 1.15, pz)))
	WorldBuilderUtils.create_multimesh(sro, "SolarPanelsMultiMesh", panel_mesh, p_xforms, false, 360.0)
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
