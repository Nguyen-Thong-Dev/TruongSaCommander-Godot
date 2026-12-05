extends Node3D
class_name FishingLockAndTown

## SW Fishermen's Logistics Lock (basin x in [-285,-148], z in [-118,-42], 26m mouth at (-285,-78))
## + 6 Procedural Offshore Fishing Boats (4 Day Deep-Sea + 2 Night Squid-Jigging Boats with unshaded yellow-green light bars)
##   under decoupled OffshoreFishingFleet root (2000m per-boat LOD, 450m CurvedWakeTrail LOD, automatic storm shelter)
## + Complete Truong Sa Residential Town (6 red-roof homes, School, Medical Clinic at (-124,-168),
##   Vegetable Garden, Cultural Hall (-218,-218), Cafe (-218,-172), Meteo Station (-174,-257), Solar/RO (-242,-246)).

var occluder_boxes: Array[AABB] = []

const FISHING_BOAT_LOD_DIST: float = 2000.0
const FISHING_BOAT_LOD_DIST_SQ: float = FISHING_BOAT_LOD_DIST * FISHING_BOAT_LOD_DIST
const FISHING_WAKE_MAX_DIST: float = 450.0
const FISHING_WAKE_MAX_DIST_SQ: float = FISHING_WAKE_MAX_DIST * FISHING_WAKE_MAX_DIST
const FISHING_BOAT_STERN_Z: float = 11.6
const FISHING_BOAT_HALF_LEN: float = 7.0
const FISHING_BOAT_HALF_BEAM: float = 2.4
const FISHING_TURN_HEEL_GAIN: float = 0.065
const FISHING_MAX_TURN_HEEL_RAD: float = 0.12

var _anemometer_rotor: Node3D = null
var _offshore_fleet_root: Node3D = null
var _fishing_boats: Array[Dictionary] = []
var _mooring_rig_mat: StandardMaterial3D = null
var _squid_light_mat: StandardMaterial3D = null
var _squid_light_mesh: ArrayMesh = null
var _school_sign_atlas_tex: ImageTexture = null
var _storm_shelter_active: bool = false

# Pre-allocated per-boat navigation, 2nd-order spring-damper hydrodynamics, night squid lights & curved wake state (0 alloc in _process!)
var _boat_nodes: Array[Node3D] = []
var _boat_rigs: Array[Node3D] = []
var _boat_gw_cols: Array[CollisionShape3D] = []
var _boat_wakes: Array[CurvedWakeTrail] = []
var _boat_light_rigs: Array[MeshInstance3D] = []
var _boat_is_night: PackedByteArray = PackedByteArray()
var _boat_berths: PackedVector2Array = PackedVector2Array()
var _boat_berth_yaws: PackedFloat32Array = PackedFloat32Array()
var _boat_centers: PackedVector2Array = PackedVector2Array()
var _boat_orbit_rx: PackedFloat32Array = PackedFloat32Array()
var _boat_orbit_rz: PackedFloat32Array = PackedFloat32Array()
var _boat_phases: PackedFloat32Array = PackedFloat32Array()
var _boat_dep_h: PackedFloat32Array = PackedFloat32Array()
var _boat_ret_h: PackedFloat32Array = PackedFloat32Array()
var _boat_transit_h: PackedFloat32Array = PackedFloat32Array()
var _boat_route_pts: Array[PackedVector2Array] = []
var _boat_route_cum: Array[PackedFloat32Array] = []
var _boat_route_len: PackedFloat32Array = PackedFloat32Array()
var _boat_buoy_blend: PackedFloat32Array = PackedFloat32Array()
var _boat_heave_y: PackedFloat32Array = PackedFloat32Array()
var _boat_heave_vel: PackedFloat32Array = PackedFloat32Array()
var _boat_pitch_rad: PackedFloat32Array = PackedFloat32Array()
var _boat_pitch_vel: PackedFloat32Array = PackedFloat32Array()
var _boat_roll_rad: PackedFloat32Array = PackedFloat32Array()
var _boat_roll_vel: PackedFloat32Array = PackedFloat32Array()
var _boat_prev_yaw: PackedFloat32Array = PackedFloat32Array()
var _boat_yaw_rate: PackedFloat32Array = PackedFloat32Array()
var _boat_turn_heel: PackedFloat32Array = PackedFloat32Array()
var _boat_prev_pos_x: PackedFloat32Array = PackedFloat32Array()
var _boat_prev_pos_z: PackedFloat32Array = PackedFloat32Array()
var _boat_speed_smooth: PackedFloat32Array = PackedFloat32Array()
var _boat_telemetry: Array[Dictionary] = []
var _boat_last_clock_h: float = -1.0


func get_offshore_fleet_root() -> Node3D:
	return _offshore_fleet_root


func get_fishing_boats_telemetry() -> Array[Dictionary]:
	return _boat_telemetry


func set_storm_shelter_active(active: bool) -> void:
	_storm_shelter_active = active


func reset_fleet_for_session() -> void:
	_storm_shelter_active = false
	_boat_last_clock_h = -1.0
	for i in range(_boat_wakes.size()):
		var wake := _boat_wakes[i]
		if wake != null and is_instance_valid(wake):
			wake.clear_trail()
	_update_fishing_fleet(-1.0)


func _ready() -> void:
	add_to_group("fishing_lock_and_town")
	_build_fishing_lock_breakwaters()
	_build_fishing_lock_quays_and_stations()
	_build_fishing_fleet_6_boats()
	_build_residential_town_roads_and_buildings()
	var market := IslandMarket.new()
	market.name = "IslandMarket"
	market.set_meta("no_batch", true)
	add_child(market)
	for box: AABB in market.occluder_boxes:
		occluder_boxes.append(box)
	if _anemometer_rotor != null:
		_anemometer_rotor.set_meta("no_batch", true)
	if _offshore_fleet_root != null:
		_offshore_fleet_root.set_meta("no_batch", true)
	for b in _fishing_boats:
		var bn: Node = b.get("node", null)
		if bn != null:
			bn.set_meta("no_batch", true)
		var rig: Node = b.get("mooring_rig", null)
		if rig != null:
			rig.set_meta("no_batch", true)
	for wake in _boat_wakes:
		if wake != null:
			wake.set_meta("no_batch", true)
	WorldBuilderUtils.batch_static_meshes(self, 95.0)


func _exit_tree() -> void:
	for wake in _boat_wakes:
		if wake != null and is_instance_valid(wake):
			wake.clear_trail()
	_boat_wakes.clear()
	_boat_nodes.clear()
	_boat_rigs.clear()
	_boat_gw_cols.clear()
	_boat_light_rigs.clear()
	_boat_is_night.clear()
	_boat_berths.clear()
	_boat_berth_yaws.clear()
	_boat_centers.clear()
	_boat_orbit_rx.clear()
	_boat_orbit_rz.clear()
	_boat_phases.clear()
	_boat_dep_h.clear()
	_boat_ret_h.clear()
	_boat_transit_h.clear()
	_boat_route_pts.clear()
	_boat_route_cum.clear()
	_boat_route_len.clear()
	_boat_buoy_blend.clear()
	_boat_heave_y.clear()
	_boat_heave_vel.clear()
	_boat_pitch_rad.clear()
	_boat_pitch_vel.clear()
	_boat_roll_rad.clear()
	_boat_roll_vel.clear()
	_boat_prev_yaw.clear()
	_boat_yaw_rate.clear()
	_boat_turn_heel.clear()
	_boat_prev_pos_x.clear()
	_boat_prev_pos_z.clear()
	_boat_speed_smooth.clear()
	_boat_telemetry.clear()
	_school_sign_atlas_tex = null
	_mooring_rig_mat = null
	_squid_light_mat = null
	if _squid_light_mesh != null:
		_squid_light_mesh.clear_surfaces()
		_squid_light_mesh = null
	_offshore_fleet_root = null
	_anemometer_rotor = null
	_fishing_boats.clear()
	occluder_boxes.clear()


func _process(delta: float) -> void:
	if _anemometer_rotor != null and visible:
		_anemometer_rotor.rotation.y += delta * (2.6 + GameState.wind_strength * 5.2)
	# NEVER gate offshore fishing fleet updates on self.visible (FishingLockAndTown is far-culled at 1550m!)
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


func _get_or_build_squid_light_bar_mesh() -> ArrayMesh:
	if _squid_light_mesh != null:
		return _squid_light_mesh
	if _squid_light_mat == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(1.38, 1.46, 1.05, 1.0)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.disable_receive_shadows = true
		_squid_light_mat = m

	# Single batched ArrayMesh (1 DC when lit at night, 0 DC during day/shelter, 0 OmniLight3D!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_frame := Color(0.28, 0.36, 0.24)
	var c_lamp_glow := Color(0.84, 1.0, 0.32)
	var c_lamp_core := Color(0.96, 1.0, 0.64)

	# Port & Starboard overhead squid-lamp outrigger rails (x = +-3.35, y = 5.08, z in [-6.8..+7.2])
	for sx: float in [-3.35, 3.35]:
		_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 5.08, 0.20)), Vector3(0.11, 0.11, 14.0), c_frame)
		for bi in range(8):
			var bz := lerpf(-6.20, 6.60, float(bi) / 7.0)
			# Emissive yellow-green metal-halide squid lamp globe + bright inner core (zero dynamic lights!)
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 4.86, bz)), Vector3(0.36, 0.38, 0.36), c_lamp_glow)
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 4.78, bz)), Vector3(0.22, 0.24, 0.22), c_lamp_core)
			# Hanging reflector stem
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 5.00, bz)), Vector3(0.08, 0.14, 0.08), c_frame)

	# 3 transverse spreader crossbars spanning cabin roof to Port/Starboard outriggers
	for cz: float in [-5.40, 0.50, 6.10]:
		_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 5.10, cz)), Vector3(6.82, 0.10, 0.10), c_frame)

	# 2 elevated forward masthead squid flood bulbs visible on the dark horizon up to 2 km away
	for mx: float in [-1.35, 1.35]:
		_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(mx, 7.18, -2.15)), Vector3(0.42, 0.42, 0.42), c_lamp_glow)
		_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(mx, 7.14, -2.15)), Vector3(0.26, 0.26, 0.26), c_lamp_core)

	var mesh := st.commit()
	mesh.surface_set_material(0, _squid_light_mat)
	_squid_light_mesh = mesh
	return _squid_light_mesh


func _build_fishing_fleet_6_boats() -> void:
	var qy := OceanPhysics.FISHING_QUAY_Y # 2.65m
	var bol_y := qy + 0.38                # 3.03m yellow bollard mooring collar height

	_offshore_fleet_root = Node3D.new()
	_offshore_fleet_root.name = "OffshoreFishingFleet"
	_offshore_fleet_root.set_meta("no_batch", true)
	add_child(_offshore_fleet_root)

	# 6 Offshore Vietnamese Fishing Boats:
	# - 4 Daytime Deep-Sea Boats (KH-902, QNg-918, BD-954, PY-936): depart 05:33..06:00, fish 1.4-2.5 km offshore, return by 15:24..16:03.
	# - 2 Night Squid-Jigging Boats (BTh-972, KGi-945): moored inside SW Lock South basin during daytime (05:30->17:30),
	#   depart 17:30..17:41, fish offshore overnight across 00:00 with glowing unshaded yellow-green light bars, return by 05:30!
	# All basin polylines clear FishingJettySpur (x in [-214..-206], z in [-118..-74]) & route cleanly through mouth (-294, -78).
	var configs: Array[Dictionary] = [
		{
			"id": "kh902",
			"name": "FishingBoat_KH902",
			"reg_code": "KH-902",
			"variant": 2,
			"is_night_squid": false,
			"berth": Vector2(-178.0, -113.5),
			"berth_yaw": PI * 0.5,
			"route": [
				Vector2(-178.0, -113.5), Vector2(-176.0, -104.0), Vector2(-176.0, -69.0),
				Vector2(-214.0, -67.0), Vector2(-252.0, -74.0), Vector2(-294.0, -78.0),
				Vector2(-375.0, -86.0), Vector2(-560.0, -240.0), Vector2(-980.0, -760.0),
			],
			"offshore_center": Vector2(-1550.0, -1320.0),
			"orbit_rx": 125.0, "orbit_rz": 85.0, "phase": 0.4,
			"depart_h": 5.55, "return_end_h": 15.40, "transit_h": 1.10,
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
			"id": "qng918",
			"name": "FishingBoat_QNg918",
			"reg_code": "QNg-918",
			"variant": 0,
			"is_night_squid": false,
			"berth": Vector2(-229.0, -113.5),
			"berth_yaw": PI * 0.5,
			"route": [
				Vector2(-229.0, -113.5), Vector2(-240.0, -104.0), Vector2(-258.0, -82.0),
				Vector2(-294.0, -78.0), Vector2(-390.0, -60.0), Vector2(-880.0, -40.0),
				Vector2(-1350.0, -45.0),
			],
			"offshore_center": Vector2(-1720.0, -60.0),
			"orbit_rx": 115.0, "orbit_rz": 85.0, "phase": 3.1,
			"depart_h": 5.85, "return_end_h": 15.85, "transit_h": 1.10,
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
			"id": "bd954",
			"name": "FishingBoat_BD954",
			"reg_code": "BĐ-954",
			"variant": 1,
			"is_night_squid": false,
			"berth": Vector2(-201.5, -90.0),
			"berth_yaw": PI,
			"route": [
				Vector2(-201.5, -90.0), Vector2(-196.0, -76.0), Vector2(-202.0, -68.0),
				Vector2(-224.0, -67.0), Vector2(-254.0, -74.0), Vector2(-294.0, -78.0),
				Vector2(-390.0, -20.0), Vector2(-960.0, 320.0), Vector2(-1620.0, 680.0),
			],
			"offshore_center": Vector2(-2150.0, 980.0),
			"orbit_rx": 140.0, "orbit_rz": 95.0, "phase": 1.6,
			"depart_h": 5.70, "return_end_h": 15.65, "transit_h": 1.15,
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
			"id": "py936",
			"name": "FishingBoat_PY936",
			"reg_code": "PY-936",
			"variant": 3,
			"is_night_squid": false,
			"berth": Vector2(-218.5, -90.0),
			"berth_yaw": PI,
			"route": [
				Vector2(-218.5, -90.0), Vector2(-226.0, -76.0), Vector2(-254.0, -75.0),
				Vector2(-294.0, -78.0), Vector2(-380.0, 45.0), Vector2(-220.0, 280.0),
				Vector2(280.0, 760.0),
			],
			"offshore_center": Vector2(920.0, 1480.0),
			"orbit_rx": 130.0, "orbit_rz": 90.0, "phase": 4.7,
			"depart_h": 6.00, "return_end_h": 16.05, "transit_h": 1.15,
			"lines": [
				[Vector3(-213.3, bol_y, -101.5), Vector3(-215.90, 3.10, -99.5)],
				[Vector3(-213.3, bol_y,  -95.0), Vector3(-215.50, 2.72, -95.5)],
				[Vector3(-213.3, bol_y,  -84.0), Vector3(-215.50, 2.68, -84.5)],
				[Vector3(-213.3, bol_y,  -75.0), Vector3(-215.80, 2.95, -80.5)],
			],
			"gw_quay": Vector3(-213.80, qy + 0.04, -88.5),
			"gw_boat": Vector3(-215.90, qy + 0.02, -88.5),
		},
		{
			"id": "bth972",
			"name": "FishingBoat_BTh972",
			"reg_code": "BTh-972",
			"variant": 2,
			"is_night_squid": true,
			"berth": Vector2(-176.0, -56.5),
			"berth_yaw": PI * 0.5,
			"route": [
				Vector2(-176.0, -56.5), Vector2(-196.0, -63.0), Vector2(-224.0, -66.0),
				Vector2(-256.0, -74.0), Vector2(-294.0, -78.0), Vector2(-420.0, 60.0),
				Vector2(-780.0, 560.0),
			],
			"offshore_center": Vector2(-1180.0, 1080.0),
			"orbit_rx": 95.0, "orbit_rz": 75.0, "phase": 0.8,
			"depart_h": 17.50, "return_end_h": 5.38, "transit_h": 1.10,
		},
		{
			"id": "kgi945",
			"name": "FishingBoat_KGi945",
			"reg_code": "KGi-945",
			"variant": 1,
			"is_night_squid": true,
			"berth": Vector2(-242.0, -56.5),
			"berth_yaw": PI * 0.5,
			"route": [
				Vector2(-242.0, -56.5), Vector2(-258.0, -64.0), Vector2(-272.0, -74.0),
				Vector2(-294.0, -78.0), Vector2(-420.0, -140.0), Vector2(-460.0, -380.0),
				Vector2(-320.0, -560.0), Vector2(180.0, -640.0), Vector2(820.0, -860.0),
			],
			"offshore_center": Vector2(1480.0, -1120.0),
			"orbit_rx": 105.0, "orbit_rz": 80.0, "phase": 2.2,
			"depart_h": 17.68, "return_end_h": 5.50, "transit_h": 1.15,
		},
	]

	var n_boats := configs.size()
	_boat_nodes.resize(n_boats)
	_boat_rigs.resize(n_boats)
	_boat_gw_cols.resize(n_boats)
	_boat_wakes.resize(n_boats)
	_boat_light_rigs.resize(n_boats)
	_boat_is_night.resize(n_boats)
	_boat_berths.resize(n_boats)
	_boat_berth_yaws.resize(n_boats)
	_boat_centers.resize(n_boats)
	_boat_orbit_rx.resize(n_boats)
	_boat_orbit_rz.resize(n_boats)
	_boat_phases.resize(n_boats)
	_boat_dep_h.resize(n_boats)
	_boat_ret_h.resize(n_boats)
	_boat_transit_h.resize(n_boats)
	_boat_route_pts.resize(n_boats)
	_boat_route_cum.resize(n_boats)
	_boat_route_len.resize(n_boats)
	_boat_buoy_blend.resize(n_boats)
	_boat_heave_y.resize(n_boats)
	_boat_heave_vel.resize(n_boats)
	_boat_pitch_rad.resize(n_boats)
	_boat_pitch_vel.resize(n_boats)
	_boat_roll_rad.resize(n_boats)
	_boat_roll_vel.resize(n_boats)
	_boat_prev_yaw.resize(n_boats)
	_boat_yaw_rate.resize(n_boats)
	_boat_turn_heel.resize(n_boats)
	_boat_prev_pos_x.resize(n_boats)
	_boat_prev_pos_z.resize(n_boats)
	_boat_speed_smooth.resize(n_boats)
	_boat_telemetry.clear()

	for i in range(n_boats):
		var cfg := configs[i]
		var is_night := bool(cfg.get("is_night_squid", false))
		var anchor := Node3D.new()
		anchor.name = str(cfg["name"])
		anchor.set_meta("no_batch", true)
		anchor.rotation_order = EULER_ORDER_YXZ
		var berth: Vector2 = cfg["berth"]
		var berth_yaw: float = float(cfg["berth_yaw"])
		anchor.position = Vector3(berth.x, 0.0, berth.y)
		anchor.rotation = Vector3(0.0, berth_yaw, 0.0)
		_offshore_fleet_root.add_child(anchor)

		var inst := FishingBoatBuilder.create_fishing_boat(
			str(cfg["reg_code"]),
			int(cfg["variant"])
		)
		# Expand hull visibility range to 2000m for offshore archipelago visibility while keeping markings/flag tight!
		for child_n in inst.get_children():
			if child_n is MeshInstance3D:
				var mi := child_n as MeshInstance3D
				if mi.name == "HullAndDeckMesh":
					mi.visibility_range_end = FISHING_BOAT_LOD_DIST
					mi.visibility_range_end_margin = 140.0
				elif mi.name == "VietnamFlag":
					mi.visibility_range_end = 650.0
					mi.visibility_range_end_margin = 60.0
		anchor.add_child(inst)

		# Batched unshaded yellow-green overhead squid-jigging light rig (1 DC at night at sea, 0 DC day/moored, 0 OmniLight3D!)
		var light_rig: MeshInstance3D = null
		if is_night:
			light_rig = MeshInstance3D.new()
			light_rig.name = "SquidLightBar_" + str(cfg["reg_code"]).replace("-", "")
			light_rig.mesh = _get_or_build_squid_light_bar_mesh()
			light_rig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			light_rig.visibility_range_end = FISHING_BOAT_LOD_DIST
			light_rig.visibility_range_end_margin = 150.0
			light_rig.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			light_rig.visible = false
			anchor.add_child(light_rig)

		# Compact trawler CurvedWakeTrail (1 DC ONLY when moving AND camera < 450m, 0 DC moored/far, cast_shadow OFF)
		var wake := CurvedWakeTrail.new()
		wake.name = "CurvedWake_" + str(cfg["name"])
		wake.set_meta("no_batch", true)
		wake.configure(1.6, 5.2, 1.8, 8.0)
		wake.visibility_range_end = FISHING_WAKE_MAX_DIST
		wake.extra_cull_margin = 95.0
		anchor.add_child(wake)

		var rig_node: Node3D = null
		var gw_col: CollisionShape3D = null
		if cfg.has("lines") and cfg.has("gw_quay") and cfg.has("gw_boat"):
			var rig_info := _build_boat_mooring_and_gangway_rig(
				str(cfg["name"]),
				cfg["lines"] as Array,
				cfg["gw_quay"] as Vector3,
				cfg["gw_boat"] as Vector3
			)
			rig_node = rig_info["rig"] as Node3D
			gw_col = rig_info["col"] as CollisionShape3D

		# Pre-bake full polyline (berth -> lock mouth -> offshore orbit entry) & cumulative lengths (0 alloc in _process!)
		var center: Vector2 = cfg["offshore_center"]
		var rx: float = float(cfg["orbit_rx"])
		var rz: float = float(cfg["orbit_rz"])
		var phase: float = float(cfg["phase"])
		var orbit_entry := Vector2(center.x + cos(phase) * rx, center.y + sin(phase) * rz)
		var raw_route: Array = cfg["route"] as Array
		var r_count := raw_route.size() + 1
		var pts := PackedVector2Array()
		pts.resize(r_count)
		for k in range(raw_route.size()):
			pts[k] = raw_route[k] as Vector2
		pts[r_count - 1] = orbit_entry
		var cum := PackedFloat32Array()
		cum.resize(r_count)
		cum[0] = 0.0
		var accum_len := 0.0
		for k in range(1, r_count):
			accum_len += pts[k - 1].distance_to(pts[k])
			cum[k] = accum_len

		_boat_nodes[i] = anchor
		_boat_rigs[i] = rig_node
		_boat_gw_cols[i] = gw_col
		_boat_wakes[i] = wake
		_boat_light_rigs[i] = light_rig
		_boat_is_night[i] = 1 if is_night else 0
		_boat_berths[i] = berth
		_boat_berth_yaws[i] = berth_yaw
		_boat_centers[i] = center
		_boat_orbit_rx[i] = rx
		_boat_orbit_rz[i] = rz
		_boat_phases[i] = phase
		_boat_dep_h[i] = float(cfg["depart_h"])
		_boat_ret_h[i] = float(cfg["return_end_h"])
		_boat_transit_h[i] = float(cfg["transit_h"])
		_boat_route_pts[i] = pts
		_boat_route_cum[i] = cum
		_boat_route_len[i] = maxf(accum_len, 0.001)
		_boat_buoy_blend[i] = 0.0
		_boat_heave_y[i] = 0.0
		_boat_heave_vel[i] = 0.0
		_boat_pitch_rad[i] = 0.0
		_boat_pitch_vel[i] = 0.0
		_boat_roll_rad[i] = 0.0
		_boat_roll_vel[i] = 0.0
		_boat_prev_yaw[i] = berth_yaw
		_boat_yaw_rate[i] = 0.0
		_boat_turn_heel[i] = 0.0
		_boat_prev_pos_x[i] = berth.x
		_boat_prev_pos_z[i] = berth.y
		_boat_speed_smooth[i] = 0.0

		_boat_telemetry.append({
			"id": str(cfg["id"]),
			"name": str(cfg["reg_code"]),
			"pos": Vector3(berth.x, 0.0, berth.y),
			"is_night_squid": is_night,
			"at_sea": false,
			"lights_on": false,
		})

		cfg["node"] = anchor
		cfg["mooring_rig"] = rig_node
		cfg["gangway_col"] = gw_col
		cfg["state"] = "moored"
		cfg["buoyancy_blend"] = 0.0
		_fishing_boats.append(cfg)

	_update_fishing_fleet(-1.0)


static func _sample_baked_route(
	pts: PackedVector2Array,
	cum: PackedFloat32Array,
	total_len: float,
	u: float,
	reversed: bool
) -> Vector4:
	# Zero-alloc polyline sampler returning Vector4(pos_x, pos_z, dir_x, dir_z).
	var n := pts.size()
	if n < 2:
		var p0 := pts[0] if n == 1 else Vector2.ZERO
		return Vector4(p0.x, p0.y, -1.0, 0.0)
	var uc := clampf(u, 0.0, 1.0)
	var target := (1.0 - uc) * total_len if reversed else (uc * total_len)
	for k in range(n - 1):
		var c1 := cum[k + 1]
		if target <= c1 or k == n - 2:
			var c0 := cum[k]
			var seg_len := maxf(c1 - c0, 0.0001)
			var frac := clampf((target - c0) / seg_len, 0.0, 1.0)
			var pa := pts[k]
			var pb := pts[k + 1]
			var px := lerpf(pa.x, pb.x, frac)
			var pz := lerpf(pa.y, pb.y, frac)
			var dx := (pa.x - pb.x) if reversed else (pb.x - pa.x)
			var dz := (pa.y - pb.y) if reversed else (pb.y - pa.y)
			return Vector4(px, pz, dx, dz)
	var plast := pts[n - 1]
	var pprev := pts[n - 2]
	if reversed:
		return Vector4(pts[0].x, pts[0].y, pts[0].x - pts[1].x, pts[0].y - pts[1].y)
	return Vector4(plast.x, plast.y, plast.x - pprev.x, plast.y - pprev.y)


func _update_fishing_fleet(delta: float = -1.0) -> void:
	var n_boats := _boat_nodes.size()
	if n_boats == 0:
		return
	var h := GameState.time_of_day
	var immediate := (delta <= 0.0)
	var dt := minf(delta, 0.10) if not immediate else 0.0
	var sub_dt := minf(dt, 0.05)

	var dh := absf(h - _boat_last_clock_h) if _boat_last_clock_h >= 0.0 else 0.0
	if dh > 12.0:
		dh = 24.0 - dh
	var clock_jumped := (not immediate) and (_boat_last_clock_h >= 0.0) and (dh > 0.25)
	_boat_last_clock_h = h
	var global_snap := immediate or clock_jumped

	var yaw_smooth_a := 1.0 if global_snap else (1.0 - exp(-9.0 * dt))
	var rate_smooth_a := 1.0 if global_snap else (1.0 - exp(-4.5 * dt))
	var spd_smooth_a := 1.0 if global_snap else (1.0 - exp(-6.0 * dt))
	var shelter_now := _storm_shelter_active or GameState.weather == "storm" or GameState.storm_factor >= 0.45
	var is_night_window := (h >= 17.5 or h < 5.5)

	# Active camera lookup once per frame for strict per-boat 2000m LOD & < 450m wake gating (0 alloc)
	var has_cam := false
	var cam_pos := Vector3.ZERO
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null:
			has_cam = true
			cam_pos = cam.global_position

	for i in range(n_boats):
		var node := _boat_nodes[i]
		if node == null or not is_instance_valid(node):
			continue
		var rig := _boat_rigs[i]
		var gw_col := _boat_gw_cols[i]
		var wake := _boat_wakes[i]
		var light_rig := _boat_light_rigs[i]
		var is_night_squid := (_boat_is_night[i] != 0)
		var berth := _boat_berths[i]
		var berth_yaw := _boat_berth_yaws[i]
		var dep_h := _boat_dep_h[i]
		var ret_end_h := _boat_ret_h[i]
		var transit_h := _boat_transit_h[i]
		var total_sea_h := fposmod(ret_end_h - dep_h, 24.0)
		var elapsed_h := fposmod(h - dep_h, 24.0)

		var pos2 := berth
		var heading_x := 0.0
		var heading_z := 0.0
		var state_code := 0 # 0=moored, 1=departing, 2=fishing, 3=returning
		var dep_u := 0.0
		var ret_u := 0.0

		if shelter_now:
			# All 6 fishing boats immediately shelter safely moored inside SW Fishing Lock basin!
			state_code = 0
			pos2 = berth
		elif elapsed_h < transit_h:
			state_code = 1
			dep_u = elapsed_h / maxf(transit_h, 0.01)
			var sample := _sample_baked_route(_boat_route_pts[i], _boat_route_cum[i], _boat_route_len[i], dep_u, false)
			pos2 = Vector2(sample.x, sample.y)
			heading_x = sample.z
			heading_z = sample.w
		elif elapsed_h < total_sea_h - transit_h:
			state_code = 2
			var center := _boat_centers[i]
			var rx := _boat_orbit_rx[i]
			var rz := _boat_orbit_rz[i]
			var fish_dur := maxf(total_sea_h - 2.0 * transit_h, 0.1)
			var fish_u := (elapsed_h - transit_h) / fish_dur
			var ang := _boat_phases[i] + fish_u * TAU * 2.0
			pos2 = Vector2(center.x + cos(ang) * rx, center.y + sin(ang) * rz)
			heading_x = -sin(ang) * rx
			heading_z = cos(ang) * rz
		elif elapsed_h < total_sea_h:
			state_code = 3
			ret_u = (elapsed_h - (total_sea_h - transit_h)) / maxf(transit_h, 0.01)
			var sample := _sample_baked_route(_boat_route_pts[i], _boat_route_cum[i], _boat_route_len[i], ret_u, true)
			pos2 = Vector2(sample.x, sample.y)
			heading_x = sample.z
			heading_z = sample.w
		else:
			state_code = 0
			pos2 = berth

		var is_moored := (state_code == 0)
		var lights_on := is_night_squid and (not is_moored) and is_night_window
		if light_rig != null and is_instance_valid(light_rig):
			light_rig.visible = lights_on
		if rig != null and is_instance_valid(rig):
			rig.visible = is_moored
		if gw_col != null and is_instance_valid(gw_col):
			gw_col.disabled = not is_moored

		# Independent per-boat 2000m camera LOD (never culled by _fishing_town 1550m far-cull!)
		var cam_dx := cam_pos.x - pos2.x
		var cam_dz := cam_pos.z - pos2.y
		var cam_dist_sq := cam_dx * cam_dx + cam_pos.y * cam_pos.y + cam_dz * cam_dz
		var in_boat_lod := (not has_cam) or (cam_dist_sq < FISHING_BOAT_LOD_DIST_SQ)
		if node.visible != in_boat_lod:
			node.visible = in_boat_lod

		if is_moored:
			# STRICT MOORED WAVE-LOCK (Y=0.0, pitch=0.0, roll=0.0, 0 wake DC inside SW Fishing Lock!)
			_boat_buoy_blend[i] = 0.0
			_boat_heave_y[i] = 0.0
			_boat_heave_vel[i] = 0.0
			_boat_pitch_rad[i] = 0.0
			_boat_pitch_vel[i] = 0.0
			_boat_roll_rad[i] = 0.0
			_boat_roll_vel[i] = 0.0
			_boat_prev_yaw[i] = berth_yaw
			_boat_yaw_rate[i] = 0.0
			_boat_turn_heel[i] = 0.0
			_boat_prev_pos_x[i] = berth.x
			_boat_prev_pos_z[i] = berth.y
			_boat_speed_smooth[i] = 0.0
			if wake != null and is_instance_valid(wake) and wake.visible:
				wake.clear_trail()
			node.position = Vector3(berth.x, 0.0, berth.y)
			node.rotation = Vector3(0.0, berth_yaw, 0.0)
			if i < _boat_telemetry.size():
				var td_m := _boat_telemetry[i]
				td_m["pos"] = node.position
				td_m["at_sea"] = false
				td_m["lights_on"] = false
			continue

		if not in_boat_lod:
			# Far beyond 2000m LOD: keep exact world track & telemetry updated with zero buoyancy/wake CPU cost!
			if wake != null and is_instance_valid(wake) and wake.visible:
				wake.clear_trail()
			var far_yaw := node.rotation.y
			if heading_x * heading_x + heading_z * heading_z > 0.0001:
				far_yaw = atan2(-heading_x, -heading_z)
			_boat_prev_pos_x[i] = pos2.x
			_boat_prev_pos_z[i] = pos2.y
			_boat_prev_yaw[i] = far_yaw
			_boat_buoy_blend[i] = 1.0
			_boat_heave_y[i] = 0.0
			_boat_heave_vel[i] = 0.0
			_boat_pitch_rad[i] = 0.0
			_boat_pitch_vel[i] = 0.0
			_boat_roll_rad[i] = 0.0
			_boat_roll_vel[i] = 0.0
			_boat_yaw_rate[i] = 0.0
			_boat_turn_heel[i] = 0.0
			_boat_speed_smooth[i] = 0.0
			node.position = Vector3(pos2.x, 0.0, pos2.y)
			node.rotation = Vector3(0.0, far_yaw, 0.0)
			if i < _boat_telemetry.size():
				var td_f := _boat_telemetry[i]
				td_f["pos"] = node.position
				td_f["at_sea"] = true
				td_f["lights_on"] = lights_on
			continue

		# Teleport / storm-release jump guard
		var dx_pos := pos2.x - _boat_prev_pos_x[i]
		var dz_pos := pos2.y - _boat_prev_pos_z[i]
		var dist_sq := dx_pos * dx_pos + dz_pos * dz_pos
		var boat_snap := global_snap or (dist_sq > 2500.0)

		var target_yaw := node.rotation.y
		if heading_x * heading_x + heading_z * heading_z > 0.0001:
			target_yaw = atan2(-heading_x, -heading_z)
			if state_code == 3 and ret_u > 0.88:
				target_yaw = lerp_angle(target_yaw, berth_yaw, smoothstep(0.88, 1.0, ret_u))
			node.rotation.y = target_yaw if boat_snap else lerp_angle(node.rotation.y, target_yaw, yaw_smooth_a)
		var cur_yaw := node.rotation.y

		var target_blend := 1.0
		if state_code == 1 and dep_u < 0.08:
			target_blend = smoothstep(0.0, 0.08, dep_u)
		elif state_code == 3 and ret_u > 0.88:
			target_blend = 1.0 - smoothstep(0.88, 1.0, ret_u)
		var buoy_blend := target_blend if boat_snap else move_toward(_boat_buoy_blend[i], target_blend, dt * 0.85)
		_boat_buoy_blend[i] = buoy_blend

		# Live ground speed & turning yaw rate -> subtle displacement-hull outward turning roll
		var spd := 0.0
		if boat_snap:
			_boat_speed_smooth[i] = 0.0
			_boat_yaw_rate[i] = 0.0
			_boat_turn_heel[i] = 0.0
			_boat_prev_yaw[i] = cur_yaw
		else:
			var raw_spd := minf(sqrt(dist_sq) / maxf(dt, 0.0001), 18.0)
			spd = lerpf(_boat_speed_smooth[i], raw_spd, spd_smooth_a)
			_boat_speed_smooth[i] = spd

			var yaw_diff := angle_difference(_boat_prev_yaw[i], cur_yaw)
			var raw_yaw_rate := 0.0
			if dt > 0.0001 and absf(yaw_diff) < 0.60:
				raw_yaw_rate = clampf(yaw_diff / dt, -0.90, 0.90)
			var yaw_rate := lerpf(_boat_yaw_rate[i], raw_yaw_rate, rate_smooth_a)
			_boat_yaw_rate[i] = yaw_rate
			_boat_prev_yaw[i] = cur_yaw
			# Turning right decreases yaw (yaw_rate < 0) -> -spd * yaw_rate > 0 -> +rotation.z (outward roll to Port)
			var raw_heel := clampf(-spd * yaw_rate * FISHING_TURN_HEEL_GAIN, -FISHING_MAX_TURN_HEEL_RAD, FISHING_MAX_TURN_HEEL_RAD) * buoy_blend
			_boat_turn_heel[i] = lerpf(_boat_turn_heel[i], raw_heel, rate_smooth_a)

		_boat_prev_pos_x[i] = pos2.x
		_boat_prev_pos_z[i] = pos2.y

		var fwd2 := Vector2(-sin(cur_yaw), -cos(cur_yaw))
		var right2 := Vector2(cos(cur_yaw), -sin(cur_yaw))

		# 2nd-Order Damped Spring-Damper 4-Point Buoyancy (24m wooden offshore trawler response)
		var b4 := OceanPhysics.sample_vessel_buoyancy_4pt(pos2, fwd2, right2, FISHING_BOAT_HALF_LEN, FISHING_BOAT_HALF_BEAM)
		var target_y := b4.x * buoy_blend
		var target_pitch := clampf(b4.y * 0.82 * buoy_blend, -0.22, 0.22)
		var target_roll := clampf(b4.z * 0.88 * buoy_blend + _boat_turn_heel[i], -0.26, 0.26)

		var hy := target_y
		var pr := target_pitch
		var rr := target_roll
		if boat_snap or sub_dt <= 0.0:
			_boat_heave_vel[i] = 0.0
			_boat_pitch_vel[i] = 0.0
			_boat_roll_vel[i] = 0.0
		else:
			hy = _boat_heave_y[i]
			var hv := _boat_heave_vel[i]
			hv += ((target_y - hy) * 14.0 - hv * 5.6) * sub_dt
			hy += hv * sub_dt
			_boat_heave_vel[i] = hv

			pr = _boat_pitch_rad[i]
			var pv := _boat_pitch_vel[i]
			pv += ((target_pitch - pr) * 13.5 - pv * 5.5) * sub_dt
			pr = clampf(pr + pv * sub_dt, -0.26, 0.26)
			_boat_pitch_vel[i] = pv

			rr = _boat_roll_rad[i]
			var rv := _boat_roll_vel[i]
			rv += ((target_roll - rr) * 11.5 - rv * 4.9) * sub_dt
			rr = clampf(rr + rv * sub_dt, -0.30, 0.30)
			_boat_roll_vel[i] = rv

		_boat_heave_y[i] = hy
		_boat_pitch_rad[i] = pr
		_boat_roll_rad[i] = rr
		node.position = Vector3(pos2.x, hy, pos2.y)
		node.rotation.x = pr
		node.rotation.z = rr

		if i < _boat_telemetry.size():
			var td_s := _boat_telemetry[i]
			td_s["pos"] = node.position
			td_s["at_sea"] = true
			td_s["lights_on"] = lights_on

		# Strict Distance (< 450m) + Motion (> 0.45 m/s) Gate for CurvedWakeTrail (0 CPU & 0 DC when far or idle!)
		if wake != null and is_instance_valid(wake):
			var in_range := has_cam and (cam_dist_sq < FISHING_WAKE_MAX_DIST_SQ)
			if boat_snap or not in_range:
				if wake.visible:
					wake.clear_trail()
			else:
				var is_moving := spd > 0.45
				if is_moving or wake.visible:
					var stern_world_xz := Vector2(
						pos2.x - fwd2.x * FISHING_BOAT_STERN_Z,
						pos2.y - fwd2.y * FISHING_BOAT_STERN_Z
					)
					var est_drift := clampf(-_boat_yaw_rate[i] * 0.65, -0.22, 0.22) if is_moving else 0.0
					var thr_abs := clampf(spd / 5.5, 0.0, 1.0) if is_moving else 0.0
					wake.update_trail(
						dt,
						stern_world_xz,
						fwd2,
						right2,
						spd if is_moving else 0.0,
						est_drift,
						thr_abs,
						is_moving
					)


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
	# School Courtyard (expanded v6.1.0: X[-159.0..-124.5], Z[-244.6..-229.0], 34.5m x 15.6m, top_y = 2.52)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -159.0, -124.5, -244.6, -229.0, py, 0.12, m_plaza, g, 0.45, 15)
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
	sch.position = Vector3(-142.0, py, -238.0)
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
	occluder_boxes.append(AABB(Vector3(-151.0, py, -242.0), Vector3(18.0, 4.8, 8.2)))
	_build_vietnamese_primary_school_campus(py)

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


# ==============================================================================
# V6.1.0: VIETNAMESE PRIMARY SCHOOL CAMPUS (TRUONG TIEU HOC TRUONG SA)
# Courtyard X[-159.0..-124.5], Z[-244.6..-229.0], top_y = 2.52m
# Strictly preserves classroom (-142, 2.40, -238), door (-142, 2.52, -232.6) & return (-142, 2.65, -230.0)
# Draw-call budget: +1 fence pickets MM, +1 procedural sign atlas, +1 3x Flamboyant trees MM, +1 waving flag
# ==============================================================================

func _build_vietnamese_primary_school_campus(py: float) -> void:
	var campus := Node3D.new()
	campus.name = "TruongSaPrimarySchoolCampus"
	campus.position = Vector3(0.0, py, 0.0)
	add_child(campus)

	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_peach := WorldBuilderUtils.get_mat("stucco_peach")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_terra := WorldBuilderUtils.get_mat("trim_terracotta")
	var m_roof_r := WorldBuilderUtils.get_mat("roof_red")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_iron := WorldBuilderUtils.get_mat("shutter_green")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_wood := WorldBuilderUtils.get_mat("wood_brown")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_tile_red := WorldBuilderUtils.get_mat("jog_track")

	# ------------------------------------------------------------------
	# 1. RED-CREAM VIETNAMESE SCHOOLYARD TILE ACCENTS (+0 DC via batching)
	# ------------------------------------------------------------------
	# Outer terracotta-red tile border bands cleanly inset inside the perimeter fence (top +10mm -> 0 Z-fighting)
	WorldBuilderUtils.add_box(campus, Vector3(-152.10, 0.005, -229.80), Vector3(11.60, 0.010, 0.65), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-131.65, 0.005, -229.80), Vector3(12.20, 0.010, 0.65), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-141.75, 0.005, -243.80), Vector3(32.90, 0.010, 0.65), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-158.15, 0.005, -236.80), Vector3(0.65, 0.010, 14.65), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-125.35, 0.005, -236.80), Vector3(0.65, 0.010, 14.65), m_tile_red, false, false)
	# Central ceremonial red-cream tiled walkway from Main Gate (-142, -229.0) to Classroom Door (-142, -233.2)
	WorldBuilderUtils.add_box(campus, Vector3(-142.0, 0.005, -231.15), Vector3(5.20, 0.010, 4.10), m_tile_red, false, false)
	for trim_x: float in [-144.72, -139.28]:
		WorldBuilderUtils.add_box(campus, Vector3(trim_x, 0.007, -231.15), Vector3(0.24, 0.014, 4.10), m_white, false, false)
	# Soft terracotta-red recess pad under the East student playground X[-131.6..-125.4], Z[-240.1..-234.4]
	WorldBuilderUtils.add_box(campus, Vector3(-128.50, 0.005, -237.25), Vector3(6.20, 0.010, 5.70), m_tile_red, false, false)

	# ------------------------------------------------------------------
	# 2. 4-SIDED VIETNAMESE SCHOOL PERIMETER FENCE (total height = 1.85m)
	#    Cream-yellow brick base wall (0.65m) + square pillars w/ red brick caps
	#    + green/blue iron pickets (MultiMeshInstance3D, cast_shadow = OFF)
	#    Clear 7.6m South gate opening X[-145.80 .. -138.20] (NO collider across gate!)
	# ------------------------------------------------------------------
	var fx_min := -158.85
	var fx_max := -124.65
	var fz_north := -244.45
	var fz_south := -229.15
	var gate_cx := -142.0
	var gate_half_open := 3.80 # Exact 7.60m clear opening: X[-145.80 .. -138.20]
	var gate_pillar_hw := 0.38 # Pillar width 0.76m -> centers at -146.18 & -137.82
	var gate_pillar_w_x := gate_cx - gate_half_open - gate_pillar_hw # -146.18
	var gate_pillar_e_x := gate_cx + gate_half_open + gate_pillar_hw # -137.82
	var wall_h := 0.65
	var fence_h := 1.85 # 0.65m brick base wall + 1.20m iron pickets

	var fence_segments: Array[Array] = [
		[Vector2(fx_min, fz_north), Vector2(fx_max, fz_north), 9],                          # North wall (34.2m)
		[Vector2(fx_min, fz_north), Vector2(fx_min, fz_south), 4],                          # West wall (15.3m)
		[Vector2(fx_max, fz_north), Vector2(fx_max, fz_south), 4],                          # East wall (15.3m)
		[Vector2(fx_min, fz_south), Vector2(gate_pillar_w_x - gate_pillar_hw, fz_south), 3], # South-West wing (12.29m)
		[Vector2(gate_pillar_e_x + gate_pillar_hw, fz_south), Vector2(fx_max, fz_south), 3], # South-East wing (12.79m)
	]

	var picket_xforms: Array[Transform3D] = []
	var pillar_pts: Array[Vector2] = []

	for seg: Array in fence_segments:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var bays: int = int(seg[2])
		var diff := b - a
		var seg_len := diff.length()
		var mid := (a + b) * 0.5
		var yaw := atan2(diff.x, diff.y)
		var seg_basis := Basis(Vector3.UP, yaw)

		# Solid Layer-1 perimeter fence collider (strictly outside 7.6m open gate!)
		var col_body := StaticBody3D.new()
		col_body.name = "SchoolFenceCollider"
		col_body.collision_layer = 1
		col_body.collision_mask = 0
		col_body.position = Vector3(mid.x, fence_h * 0.5, mid.y)
		col_body.rotation.y = yaw
		var col_shape := CollisionShape3D.new()
		var box_sh := BoxShape3D.new()
		box_sh.size = Vector3(0.36, fence_h, seg_len)
		col_shape.shape = box_sh
		col_body.add_child(col_shape)
		campus.add_child(col_body)

		# Cream-yellow brick base wall (height 0.65m) + granite bottom skirt + terracotta brick coping
		var skirt_mi := WorldBuilderUtils.add_box(campus, Vector3(mid.x, 0.08, mid.y), Vector3(0.34, 0.16, seg_len), m_granite, false, false)
		skirt_mi.rotation.y = yaw
		var wall_mi := WorldBuilderUtils.add_box(campus, Vector3(mid.x, 0.16 + (wall_h - 0.16) * 0.5, mid.y), Vector3(0.28, wall_h - 0.16, seg_len), m_cream, false, false)
		wall_mi.rotation.y = yaw
		var cap_mi := WorldBuilderUtils.add_box(campus, Vector3(mid.x, wall_h + 0.03, mid.y), Vector3(0.36, 0.06, seg_len), m_terra, false, false)
		cap_mi.rotation.y = yaw

		# Horizontal green-blue iron rails (bottom, mid, top)
		for rail_y: float in [0.78, 1.46, 1.80]:
			var rail_mi := WorldBuilderUtils.add_box(campus, Vector3(mid.x, rail_y, mid.y), Vector3(0.055, 0.055, seg_len), m_iron, false, false)
			rail_mi.rotation.y = yaw

		# Vertical green-blue iron pickets collected into 1 MultiMeshInstance3D (cast_shadow = OFF!)
		var n_pickets := maxi(4, int(floor(seg_len / 0.28)))
		for ki: int in range(1, n_pickets):
			var u := float(ki) / float(n_pickets)
			var pt := a.lerp(b, u)
			picket_xforms.append(Transform3D(seg_basis, Vector3(pt.x, wall_h + 0.60, pt.y)))

		# Deduplicated square fence pillar locations along bays
		for bi: int in range(bays + 1):
			var u := float(bi) / float(bays)
			var pt := a.lerp(b, u)
			if is_equal_approx(pt.y, fz_south) and absf(pt.x - gate_cx) < (gate_half_open + gate_pillar_hw * 2.0 + 0.35):
				continue
			var dup := false
			for ex_p: Vector2 in pillar_pts:
				if ex_p.distance_squared_to(pt) < 0.20:
					dup = true
					break
			if not dup:
				pillar_pts.append(pt)

	# Square cream-yellow masonry fence pillars with terracotta brick caps (height 1.85m + cap)
	for pp: Vector2 in pillar_pts:
		WorldBuilderUtils.add_box(campus, Vector3(pp.x, 0.325, pp.y), Vector3(0.44, 0.65, 0.44), m_peach, false, false)
		WorldBuilderUtils.add_box(campus, Vector3(pp.x, 1.25, pp.y), Vector3(0.38, 1.20, 0.38), m_cream, false, false)
		WorldBuilderUtils.add_box(campus, Vector3(pp.x, 1.89, pp.y), Vector3(0.48, 0.09, 0.48), m_terra, false, false)
		WorldBuilderUtils.add_box(campus, Vector3(pp.x, 1.97, pp.y), Vector3(0.34, 0.07, 0.34), m_roof_r, false, false)

	# ------------------------------------------------------------------
	# 3. MAIN SCHOOL GATE AT (X = -142.0, Z = -229.15), CLEAR OPENING 7.6m
	#    2 cream-yellow brick gate pillars w/ small red-tile roofs,
	#    2 iron gate leaves opened neatly inward (NO collider),
	#    overhead transom w/ red-yellow signboard (packed into 1 sign atlas!)
	# ------------------------------------------------------------------
	var gate_root := Node3D.new()
	gate_root.name = "SchoolMainGate"
	gate_root.position = Vector3(gate_cx, 0.0, fz_south)
	campus.add_child(gate_root)

	var pillar_local_x := gate_half_open + gate_pillar_hw # 4.18 -> inner face at +/-3.80 (exact 7.60m!)
	for side: float in [-1.0, 1.0]:
		var px := side * pillar_local_x
		# Solid gate pillar collider (strictly outside [-3.80 .. +3.80] clear opening!)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 0.32, 0.0), Vector3(0.76, 0.64, 0.78), m_granite, true, false, "SchoolGatePillarBase")
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 2.34, 0.0), Vector3(0.74, 3.40, 0.74), m_cream, true, true, "SchoolGatePillarShaft")
		# Warm peach recessed panel strips on South & North faces + terracotta cornice molding
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 2.15, 0.38), Vector3(0.44, 2.40, 0.03), m_peach, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 2.15, -0.38), Vector3(0.44, 2.40, 0.03), m_peach, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 4.02, 0.0), Vector3(0.86, 0.14, 0.86), m_terra, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 4.12, 0.0), Vector3(0.92, 0.08, 0.92), m_white, false, false)
		# Small 4-slope hipped red-tile roof crowning each brick gate pillar
		WorldBuilderUtils.add_hip_roof(gate_root, Vector3(px, 4.16, 0.0), 0.94, 0.94, 0.56, m_roof_r, 0.24, false)
		WorldBuilderUtils.add_cylinder(gate_root, Vector3(px, 4.78, 0.0), 0.03, 0.09, 0.16, m_gold, false, false, 8)

		# Open iron gate leaf swung neatly North-inward into courtyard (NO collider, outside 7.6m opening!)
		var leaf := Node3D.new()
		leaf.name = "SchoolGateLeafOpen_%s" % ("West" if side < 0.0 else "East")
		leaf.position = Vector3(side * 3.84, 0.0, -0.36)
		leaf.rotation.y = -side * 0.12 # Swung slightly outward from opening center so 7.6m path stays 100% wide open!
		gate_root.add_child(leaf)
		var leaf_len := 2.48
		var leaf_h := 1.76
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 0.20, -leaf_len * 0.5), Vector3(0.055, 0.065, leaf_len), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.04, -leaf_len * 0.5), Vector3(0.050, 0.055, leaf_len), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h, -leaf_len * 0.5), Vector3(0.055, 0.065, leaf_len), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.10, -0.04), Vector3(0.065, leaf_h, 0.065), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.10, -leaf_len + 0.04), Vector3(0.065, leaf_h, 0.065), m_iron, false, false)
		# Vertical iron bars on each gate leaf
		for li: int in range(1, 9):
			var lz := -float(li) * (leaf_len / 9.0)
			WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.10, lz), Vector3(0.030, leaf_h - 0.12, 0.030), m_iron, false, false)
		# Cheerful red-gold circular school crest at center of each iron gate leaf
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.04, -leaf_len * 0.5), Vector3(0.075, 0.30, 0.30), m_red, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.04, -leaf_len * 0.5), Vector3(0.085, 0.18, 0.18), m_gold, false, false)

	# Overhead gate transom beam spanning both pillars (clear headroom 3.22m, signboard centered at y = 3.74m)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 3.74, 0.0), Vector3(8.36, 1.12, 0.24), m_red, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 3.18, 0.0), Vector3(8.50, 0.08, 0.34), m_gold, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 4.30, 0.0), Vector3(8.56, 0.08, 0.38), m_gold, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 4.40, 0.0), Vector3(8.72, 0.12, 0.52), m_roof_r, false, false)

	# 1 Single MultiMeshInstance3D for ALL vertical green-blue iron fence pickets (+1 DC, cast_shadow = OFF!)
	var picket_mesh := BoxMesh.new()
	picket_mesh.size = Vector3(0.032, 1.20, 0.032)
	picket_mesh.material = m_iron
	WorldBuilderUtils.create_multimesh(campus, "SchoolFencePicketsMM", picket_mesh, picket_xforms, false, 180.0)

	# ------------------------------------------------------------------
	# 4. BULLETIN / EMULATION BOARD "NGHIN VIEC TOT" AT (-148.35, py, -230.15)
	#    Frame + mini red-tile canopy roof (+0 DC batched); sign face shares gate atlas!
	# ------------------------------------------------------------------
	var bul := Node3D.new()
	bul.name = "SchoolBulletinBoard"
	bul.position = Vector3(-148.35, 0.0, -230.15)
	campus.add_child(bul)
	var bul_col_body := StaticBody3D.new()
	bul_col_body.name = "BulletinBoardCollider"
	bul_col_body.collision_layer = 1
	bul_col_body.collision_mask = 0
	bul_col_body.position = Vector3(0.0, 1.18, 0.0)
	var bul_col := CollisionShape3D.new()
	var bul_sh := BoxShape3D.new()
	bul_sh.size = Vector3(2.46, 2.36, 0.42)
	bul_col.shape = bul_sh
	bul_col_body.add_child(bul_col)
	bul.add_child(bul_col_body)
	for sx: float in [-1.14, 1.14]:
		WorldBuilderUtils.add_box(bul, Vector3(sx, 0.12, 0.0), Vector3(0.28, 0.24, 0.28), m_granite, false, false)
		WorldBuilderUtils.add_box(bul, Vector3(sx, 1.16, 0.0), Vector3(0.11, 2.08, 0.11), m_red, false, false)
	WorldBuilderUtils.add_box(bul, Vector3(0.0, 1.48, 0.0), Vector3(2.24, 1.16, 0.10), m_red, false, false)
	WorldBuilderUtils.add_box(bul, Vector3(0.0, 2.08, 0.0), Vector3(2.32, 0.06, 0.15), m_gold, false, false)
	WorldBuilderUtils.add_box(bul, Vector3(0.0, 0.88, 0.0), Vector3(2.32, 0.06, 0.15), m_gold, false, false)
	WorldBuilderUtils.add_pitched_gable_roof(bul, Vector3(0.0, 2.16, 0.0), 2.52, 0.78, 0.36, m_roof_r, m_cream, 0.16, true, false)

	# Single Procedural ImageTexture Atlas Mesh (+1 DC TOTAL for Gate South + Gate North + Bulletin North/South!)
	_build_school_signboards_atlas_mesh(campus, gate_cx, fz_south)

	# ------------------------------------------------------------------
	# 5. THREE RED FLAMBOYANT (PHUONG VI) TREES WITH BRICK PLANTER BEDS
	#    SW (-156.2, py, -231.8), SE (-127.6, py, -231.8), NE (-127.2, py, -241.6)
	#    Brick planters (+0 DC batched) + 3 trees in 1 MultiMeshInstance3D (+1 DC, cast_shadow = OFF!)
	# ------------------------------------------------------------------
	var flamboyant_specs: Array[Array] = [
		[Vector3(-156.2, 0.0, -231.8), 0.35, 1.02], # SW corner
		[Vector3(-127.6, 0.0, -231.8), 2.15, 1.00], # SE corner
		[Vector3(-127.2, 0.0, -241.6), 4.25, 0.94], # NE corner
	]
	var flam_xforms: Array[Transform3D] = []
	for fs: Array in flamboyant_specs:
		var tpos: Vector3 = fs[0]
		var tyaw: float = float(fs[1])
		var tsc: float = float(fs[2])
		# Brick planter bed with cream coping & dark soil + compact trunk/planter collider
		WorldBuilderUtils.add_box(campus, tpos + Vector3(0.0, 0.21, 0.0), Vector3(1.74, 0.42, 1.74), m_terra, true, false, "FlamboyantPlanterCol")
		WorldBuilderUtils.add_box(campus, tpos + Vector3(0.0, 0.44, 0.0), Vector3(1.86, 0.07, 1.86), m_cream, false, false)
		WorldBuilderUtils.add_box(campus, tpos + Vector3(0.0, 0.42, 0.0), Vector3(1.48, 0.06, 1.48), m_soil, false, false)
		# Compact vertical trunk collider rising through planter center
		var tcol_body := StaticBody3D.new()
		tcol_body.collision_layer = 1
		tcol_body.collision_mask = 0
		tcol_body.position = tpos + Vector3(0.0, 1.50, 0.0)
		var tcol := CollisionShape3D.new()
		var tcyl := CylinderShape3D.new()
		tcyl.radius = 0.34
		tcyl.height = 2.60
		tcol.shape = tcyl
		tcol_body.add_child(tcol)
		campus.add_child(tcol_body)
		flam_xforms.append(Transform3D(Basis(Vector3.UP, tyaw).scaled(Vector3.ONE * tsc), tpos + Vector3(0.0, 0.36, 0.0)))

	var flam_mesh := _build_flamboyant_tree_mesh()
	WorldBuilderUtils.create_multimesh(campus, "SchoolFlamboyantTreesMM", flam_mesh, flam_xforms, false, 260.0)

	# ------------------------------------------------------------------
	# 6. SCHOOL FLAGPOLE (height = 8.5m) ON 2-STEP BRICK PLINTH AT (-151.0, py, -231.2)
	# ------------------------------------------------------------------
	var fp := Node3D.new()
	fp.name = "SchoolFlagpole"
	fp.position = Vector3(-151.0, 0.0, -231.2)
	campus.add_child(fp)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.11, 0.0), Vector3(1.48, 0.22, 1.48), m_terra, true, false, "SchoolFlagPlinth1")
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.23, 0.0), Vector3(1.54, 0.04, 1.54), m_white, false, false)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.34, 0.0), Vector3(1.00, 0.22, 1.00), m_cream, true, false, "SchoolFlagPlinth2")
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.46, 0.0), Vector3(1.06, 0.04, 1.06), m_terra, false, false)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 0.56, 0.0), 0.14, 0.18, 0.20, m_granite, false, false, 10)
	# Stainless flagpole rising to exact height 8.50m above courtyard slab + golden finial ball
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 4.48, 0.0), 0.042, 0.082, 8.04, m_steel, false, false, 10)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 8.54, 0.0), 0.08, 0.08, 0.14, m_gold, false, false, 10)
	var school_flag := WorldBuilderUtils.add_vietnam_flag(fp, Vector3(0.92, 7.82, 0.0), 1.76, 1.18, false)
	school_flag.name = "SchoolVietnamFlag"
	school_flag.set_meta("no_batch", true)

	# ------------------------------------------------------------------
	# 7. RED PAINTED SCHOOL DRUM ("TRONG TRUONG") ON WOODEN STAND AT (-146.5, py, -233.1)
	#    Tucked cleanly under front veranda near classroom door (-142, -232.6)
	# ------------------------------------------------------------------
	var drum := Node3D.new()
	drum.name = "SchoolDrumStand"
	drum.position = Vector3(-146.5, 0.0, -233.1)
	drum.rotation.y = 0.24
	campus.add_child(drum)
	var drum_col_body := StaticBody3D.new()
	drum_col_body.collision_layer = 1
	drum_col_body.collision_mask = 0
	drum_col_body.position = Vector3(0.0, 0.56, 0.0)
	var drum_col := CollisionShape3D.new()
	var drum_sh := BoxShape3D.new()
	drum_sh.size = Vector3(0.84, 1.12, 0.66)
	drum_col.shape = drum_sh
	drum_col_body.add_child(drum_col)
	drum.add_child(drum_col_body)
	# Traditional Vietnamese wooden X-frame drum stand
	for sx: float in [-0.24, 0.24]:
		var leg_a := WorldBuilderUtils.add_box(drum, Vector3(sx, 0.44, 0.0), Vector3(0.055, 0.94, 0.055), m_wood, false, false)
		leg_a.rotation.x = 0.40
		var leg_b := WorldBuilderUtils.add_box(drum, Vector3(sx, 0.44, 0.0), Vector3(0.055, 0.94, 0.055), m_wood, false, false)
		leg_b.rotation.x = -0.40
	WorldBuilderUtils.add_box(drum, Vector3(0.0, 0.26, 0.0), Vector3(0.56, 0.055, 0.055), m_wood, false, false)
	WorldBuilderUtils.add_box(drum, Vector3(0.0, 0.62, -0.16), Vector3(0.54, 0.05, 0.05), m_wood, false, false)
	WorldBuilderUtils.add_box(drum, Vector3(0.0, 0.62,  0.16), Vector3(0.54, 0.05, 0.05), m_wood, false, false)
	# Lacquered crimson-red barrel drum body + wider belly + cream hide drumheads + gold brass hoops
	var d_body := WorldBuilderUtils.add_cylinder(drum, Vector3(0.0, 0.86, 0.0), 0.275, 0.275, 0.64, m_red, false, false, 14)
	d_body.rotation.z = PI * 0.5
	var d_belly := WorldBuilderUtils.add_cylinder(drum, Vector3(0.0, 0.86, 0.0), 0.305, 0.305, 0.36, m_red, false, false, 14)
	d_belly.rotation.z = PI * 0.5
	var d_hide := WorldBuilderUtils.add_cylinder(drum, Vector3(0.0, 0.86, 0.0), 0.260, 0.260, 0.665, m_cream, false, false, 14)
	d_hide.rotation.z = PI * 0.5
	for hx: float in [-0.27, 0.27]:
		var hoop := WorldBuilderUtils.add_cylinder(drum, Vector3(hx, 0.86, 0.0), 0.286, 0.286, 0.045, m_gold, false, false, 14)
		hoop.rotation.z = PI * 0.5
	# Wooden drumstick resting on stand crossbar
	var stick := WorldBuilderUtils.add_cylinder(drum, Vector3(0.04, 0.66, 0.20), 0.014, 0.016, 0.42, m_wood, false, false, 6)
	stick.rotation.z = PI * 0.5 - 0.08

	# ------------------------------------------------------------------
	# 8. LIGHT CORRUGATED-ROOF BICYCLE SHED IN WEST CORNER
	#    X[-158.0..-153.2], Z[-241.5..-236.5], sheltering the 2 existing bicycles (-153.2, -237.5/-239.2)
	# ------------------------------------------------------------------
	var shed := Node3D.new()
	shed.name = "SchoolBicycleShed"
	campus.add_child(shed)
	var shed_posts: Array[Array] = [
		[Vector3(-157.85, 0.0, -241.35), 2.15, true],
		[Vector3(-157.85, 0.0, -239.00), 2.15, true],
		[Vector3(-157.85, 0.0, -236.65), 2.15, true],
		[Vector3(-153.40, 0.0, -241.35), 2.52, true],
		[Vector3(-153.40, 0.0, -236.65), 2.52, true],
	]
	for sp: Array in shed_posts:
		var p: Vector3 = sp[0]
		var ph: float = float(sp[1])
		WorldBuilderUtils.add_cylinder(shed, Vector3(p.x, ph * 0.5, p.z), 0.055, 0.062, ph, m_iron, false, false, 8)
		WorldBuilderUtils.add_box(shed, Vector3(p.x, 0.06, p.z), Vector3(0.20, 0.12, 0.20), m_granite, false, false)
		if bool(sp[2]):
			var pcol := StaticBody3D.new()
			pcol.collision_layer = 1
			pcol.collision_mask = 0
			pcol.position = Vector3(p.x, ph * 0.5, p.z)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.22, ph, 0.22)
			cs.shape = bs
			pcol.add_child(cs)
			shed.add_child(pcol)
	# Longitudinal steel eave beams + 3 sloped rafters + light corrugated blue roof sheet (overhangs bikes at X=-153.2!)
	WorldBuilderUtils.add_box(shed, Vector3(-157.85, 2.15, -239.00), Vector3(0.08, 0.09, 4.90), m_steel, false, false)
	WorldBuilderUtils.add_box(shed, Vector3(-153.40, 2.52, -239.00), Vector3(0.08, 0.09, 4.90), m_steel, false, false)
	var roof_slope := atan2(2.52 - 2.15, 4.45) # ~0.083 rad sloping down toward West fence
	for rz: float in [-241.35, -239.00, -236.65]:
		var rafter := WorldBuilderUtils.add_box(shed, Vector3(-155.55, 2.34, rz), Vector3(5.20, 0.07, 0.06), m_steel, false, false)
		rafter.rotation.z = roof_slope
	var shed_roof := WorldBuilderUtils.add_box(shed, Vector3(-155.30, 2.42, -239.00), Vector3(5.75, 0.07, 5.45), m_roof_b, false, false)
	shed_roof.rotation.z = roof_slope
	# Low wheel-stop curb & tidy steel parking rail along West interior of bike shed (clear of bikes at -153.2!)
	WorldBuilderUtils.add_box(shed, Vector3(-156.60, 0.06, -239.00), Vector3(0.16, 0.12, 4.20), m_granite, false, false)
	WorldBuilderUtils.add_box(shed, Vector3(-156.50, 0.52, -239.00), Vector3(0.05, 0.05, 4.00), m_steel, false, false)
	for rkz: float in [-240.6, -239.0, -237.4]:
		WorldBuilderUtils.add_box(shed, Vector3(-156.50, 0.28, rkz), Vector3(0.05, 0.48, 0.05), m_steel, false, false)

	# ------------------------------------------------------------------
	# 9. SMALL STUDENT PLAYGROUND IN OPEN EAST YARD X[-131.5..-125.5], Z[-240.0..-234.5]
	#    Double swing + mini slide + seesaw (+0 DC batched, compact colliders!)
	# ------------------------------------------------------------------
	var pg := Node3D.new()
	pg.name = "SchoolStudentPlayground"
	campus.add_child(pg)

	# (9A) Double Swing Set ("Xich du doi") centered at (-128.4, 0, -238.9)
	var sw := Node3D.new()
	sw.position = Vector3(-128.4, 0.0, -238.9)
	pg.add_child(sw)
	var sw_col := StaticBody3D.new()
	sw_col.collision_layer = 1
	sw_col.collision_mask = 0
	sw_col.position = Vector3(0.0, 1.12, 0.0)
	var sw_cs := CollisionShape3D.new()
	var sw_bs := BoxShape3D.new()
	sw_bs.size = Vector3(3.15, 2.24, 1.32)
	sw_cs.shape = sw_bs
	sw_col.add_child(sw_cs)
	sw.add_child(sw_col)
	for sx: float in [-1.52, 1.52]:
		var a_f := WorldBuilderUtils.add_cylinder(sw, Vector3(sx, 1.12, 0.32), 0.042, 0.045, 2.34, m_roof_b, false, false, 8)
		a_f.rotation.x = -0.27
		var a_b := WorldBuilderUtils.add_cylinder(sw, Vector3(sx, 1.12, -0.32), 0.042, 0.045, 2.34, m_roof_b, false, false, 8)
		a_b.rotation.x = 0.27
		WorldBuilderUtils.add_box(sw, Vector3(sx, 0.86, 0.0), Vector3(0.05, 0.05, 0.88), m_yellow, false, false)
	var sw_top := WorldBuilderUtils.add_cylinder(sw, Vector3(0.0, 2.24, 0.0), 0.050, 0.050, 3.24, m_yellow, false, false, 8)
	sw_top.rotation.z = PI * 0.5
	var seat_xs: Array[float] = [-0.62, 0.62]
	for si: int in range(seat_xs.size()):
		var scx: float = seat_xs[si]
		var smat: Material = m_red if (si == 0) else m_yellow
		WorldBuilderUtils.add_box(sw, Vector3(scx, 0.54, 0.0), Vector3(0.48, 0.055, 0.26), smat, false, false)
		for cx: float in [-0.21, 0.21]:
			WorldBuilderUtils.add_cylinder(sw, Vector3(scx + cx, 1.40, 0.0), 0.012, 0.012, 1.68, m_steel, false, false, 6)

	# (9B) Mini Slide ("Cau truot mini") centered at (-126.9, 0, -236.0)
	var sl := Node3D.new()
	sl.position = Vector3(-126.9, 0.0, -236.0)
	pg.add_child(sl)
	var sl_col := StaticBody3D.new()
	sl_col.collision_layer = 1
	sl_col.collision_mask = 0
	sl_col.position = Vector3(0.0, 0.88, -0.02)
	var sl_cs := CollisionShape3D.new()
	var sl_bs := BoxShape3D.new()
	sl_bs.size = Vector3(1.12, 1.76, 2.45)
	sl_cs.shape = sl_bs
	sl_col.add_child(sl_cs)
	sl.add_child(sl_col)
	# Platform tower at local z = -0.68 (North end)
	for lx: float in [-0.42, 0.42]:
		for lz: float in [-1.10, -0.26]:
			WorldBuilderUtils.add_cylinder(sl, Vector3(lx, 0.96, lz), 0.036, 0.038, 1.92, m_yellow, false, false, 8)
		# Platform side safety rails
		WorldBuilderUtils.add_box(sl, Vector3(lx, 1.84, -0.68), Vector3(0.05, 0.05, 0.88), m_red, false, false)
		WorldBuilderUtils.add_box(sl, Vector3(lx, 1.56, -0.68), Vector3(0.04, 0.04, 0.88), m_red, false, false)
		# North climbing ladder side rails + rungs
		var lrail := WorldBuilderUtils.add_cylinder(sl, Vector3(lx * 0.72, 0.64, -1.24), 0.024, 0.024, 1.38, m_roof_b, false, false, 6)
		lrail.rotation.x = 0.22
	WorldBuilderUtils.add_box(sl, Vector3(0.0, 1.26, -0.68), Vector3(0.90, 0.07, 0.90), m_roof_b, false, false)
	for ri: int in range(4):
		var ry_rung := 0.28 + float(ri) * 0.27
		var rz_rung := -1.34 + float(ri) * 0.06
		WorldBuilderUtils.add_box(sl, Vector3(0.0, ry_rung, rz_rung), Vector3(0.62, 0.04, 0.06), m_steel, false, false)
	# Sloped crimson-red slide chute descending South toward local z = +1.18
	var chute_ang := atan2(1.04, 1.44) # ~0.625 rad
	var chute := WorldBuilderUtils.add_box(sl, Vector3(0.0, 0.74, 0.44), Vector3(0.58, 0.06, 1.76), m_red, false, false)
	chute.rotation.x = chute_ang
	for sx: float in [-0.31, 0.31]:
		var srail := WorldBuilderUtils.add_box(sl, Vector3(sx, 0.84, 0.44), Vector3(0.055, 0.18, 1.76), m_yellow, false, false)
		srail.rotation.x = chute_ang
	# Flat run-out landing lip at bottom of slide
	WorldBuilderUtils.add_box(sl, Vector3(0.0, 0.24, 1.18), Vector3(0.60, 0.06, 0.34), m_red, false, false)
	WorldBuilderUtils.add_cylinder(sl, Vector3(0.0, 0.12, 1.24), 0.032, 0.036, 0.24, m_yellow, false, false, 8)

	# (9C) Seesaw ("Bap benh") centered at (-129.8, 0, -236.1), aligned along Z
	var see := Node3D.new()
	see.position = Vector3(-129.8, 0.0, -236.1)
	pg.add_child(see)
	var see_col := StaticBody3D.new()
	see_col.collision_layer = 1
	see_col.collision_mask = 0
	see_col.position = Vector3(0.0, 0.44, 0.0)
	var see_cs := CollisionShape3D.new()
	var see_bs := BoxShape3D.new()
	see_bs.size = Vector3(0.68, 0.88, 2.68)
	see_cs.shape = see_bs
	see_col.add_child(see_cs)
	see.add_child(see_col)
	# Central pivot fulcrum stand + rubber end bumpers
	WorldBuilderUtils.add_box(see, Vector3(0.0, 0.04, 0.0), Vector3(0.46, 0.08, 0.46), m_granite, false, false)
	for sx: float in [-0.14, 0.14]:
		WorldBuilderUtils.add_box(see, Vector3(sx, 0.28, 0.0), Vector3(0.055, 0.46, 0.12), m_steel, false, false)
	var piv := WorldBuilderUtils.add_cylinder(see, Vector3(0.0, 0.48, 0.0), 0.040, 0.040, 0.42, m_steel, false, false, 8)
	piv.rotation.z = PI * 0.5
	for bz: float in [-1.18, 1.18]:
		WorldBuilderUtils.add_cylinder(see, Vector3(0.0, 0.11, bz), 0.14, 0.14, 0.22, m_rubber, false, false, 10)
	# Tilted seesaw beam with twin red seats & blue safety handles
	var beam := Node3D.new()
	beam.position = Vector3(0.0, 0.50, 0.0)
	beam.rotation.x = 0.14
	see.add_child(beam)
	WorldBuilderUtils.add_box(beam, Vector3(0.0, 0.0, 0.0), Vector3(0.28, 0.065, 2.66), m_yellow, false, false)
	for sz: float in [-1.10, 1.10]:
		WorldBuilderUtils.add_box(beam, Vector3(0.0, 0.055, sz), Vector3(0.32, 0.045, 0.34), m_red, false, false)
		var hz := sz * 0.72
		WorldBuilderUtils.add_cylinder(beam, Vector3(0.0, 0.16, hz), 0.022, 0.022, 0.26, m_roof_b, false, false, 6)
		var grip := WorldBuilderUtils.add_cylinder(beam, Vector3(0.0, 0.29, hz), 0.018, 0.018, 0.30, m_roof_b, false, false, 6)
		grip.rotation.z = PI * 0.5


func _build_school_signboards_atlas_mesh(campus: Node3D, gate_cx: float, fz_south: float) -> void:
	_school_sign_atlas_tex = _generate_school_sign_atlas()

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 2px UV inset margin on 1024x512 atlas to prevent mipmap bleed across the v = 0.5 seam!
	const INV_W := 1.0 / 1024.0
	const INV_H := 1.0 / 512.0
	# Top half UV (0..1, 0..0.5): Main Gate Signboard ("TRUONG TIEU HOC TRUONG SA" / "TIEN HOC LE - HAU HOC VAN")
	var uv_gate := Rect2(2.0 * INV_W, 2.0 * INV_H, 1020.0 * INV_W, 252.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(gate_cx, 3.74, fz_south + 0.135)), 7.36, 1.02, uv_gate)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, PI), Vector3(gate_cx, 3.74, fz_south - 0.135)), 7.36, 1.02, uv_gate)

	# Bottom half UV (0..1, 0.5..1.0): Emulation Bulletin Board ("NGHIN VIEC TOT") at (-148.35, 1.48, -230.15)
	var uv_bul := Rect2(2.0 * INV_W, 258.0 * INV_H, 1020.0 * INV_W, 252.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, PI), Vector3(-148.35, 1.48, -230.15 - 0.062)), 2.12, 1.06, uv_bul)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(-148.35, 1.48, -230.15 + 0.062)), 2.12, 1.06, uv_bul)

	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.94, 0.92)
	smat.albedo_texture = _school_sign_atlas_tex
	smat.roughness = 0.76
	smat.metallic = 0.0
	smat.metallic_specular = 0.20
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mesh := st.commit()
	mesh.surface_set_material(0, smat)

	var mi := MeshInstance3D.new()
	mi.name = "SchoolSignboardsAtlasMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 165.0
	mi.visibility_range_end_margin = 16.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mi.set_meta("no_batch", true)
	campus.add_child(mi)


static func _generate_school_sign_atlas() -> ImageTexture:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_red := Color(0.68, 0.09, 0.10, 1.0)
	var c_red_deep := Color(0.54, 0.07, 0.08, 1.0)
	var c_gold := Color(0.98, 0.84, 0.22, 1.0)
	var c_cream := Color(0.98, 0.95, 0.84, 1.0)
	var c_green := Color(0.11, 0.36, 0.26, 1.0)
	var c_paper := Color(0.95, 0.94, 0.88, 1.0)
	var c_ink := Color(0.24, 0.30, 0.36, 1.0)
	var c_blue := Color(0.14, 0.38, 0.64, 1.0)

	# --- TOP HALF (0..1024, 0..256): MAIN GATE SIGNBOARD ---
	img.fill_rect(Rect2i(0, 0, W, 256), c_red)
	img.fill_rect(Rect2i(0, 0, W, 14), c_red_deep)
	img.fill_rect(Rect2i(0, 242, W, 14), c_red_deep)
	# Crisp golden double border frame
	img.fill_rect(Rect2i(14, 16, W - 28, 6), c_gold)
	img.fill_rect(Rect2i(14, 234, W - 28, 6), c_gold)
	img.fill_rect(Rect2i(14, 16, 6, 224), c_gold)
	img.fill_rect(Rect2i(W - 20, 16, 6, 224), c_gold)
	# Twin golden 5-pointed stars flanking school name
	TruongSaIsland._lm_fill_star5(img, 66.0, 128.0, 28.0, 11.5, c_gold)
	TruongSaIsland._lm_fill_star5(img, 958.0, 128.0, 28.0, 11.5, c_gold)
	# Main school name & classic Vietnamese school slogan
	TruongSaIsland._lm_draw_text_centered(img, "TRƯỜNG TIỂU HỌC TRƯỜNG SA", 512.0, 62.0, 24.0, 56.0, 6.0, 5.6, c_gold)
	img.fill_rect(Rect2i(180, 142, W - 360, 4), c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "TIÊN HỌC LỄ - HẬU HỌC VĂN", 512.0, 168.0, 17.5, 34.0, 4.6, 3.6, c_cream)

	# --- BOTTOM HALF (0..1024, 256..512): EMULATION BULLETIN BOARD "NGHIN VIEC TOT" ---
	img.fill_rect(Rect2i(0, 256, W, 256), c_cream)
	# Outer crimson & inner gold border
	img.fill_rect(Rect2i(0, 256, W, 10), c_red_deep)
	img.fill_rect(Rect2i(0, 502, W, 10), c_red_deep)
	img.fill_rect(Rect2i(0, 256, 10, 256), c_red_deep)
	img.fill_rect(Rect2i(W - 10, 256, 10, 256), c_red_deep)
	# Top crimson header banner "NGHIN VIEC TOT"
	img.fill_rect(Rect2i(14, 270, W - 28, 84), c_red)
	img.fill_rect(Rect2i(18, 274, W - 36, 4), c_gold)
	img.fill_rect(Rect2i(18, 348, W - 36, 4), c_gold)
	TruongSaIsland._lm_fill_star5(img, 76.0, 312.0, 22.0, 9.0, c_gold)
	TruongSaIsland._lm_fill_star5(img, 948.0, 312.0, 22.0, 9.0, c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "NGHÌN VIỆC TỐT", 512.0, 292.0, 28.0, 44.0, 7.0, 5.0, c_gold)
	# School-green emulation ribbon subtitle
	img.fill_rect(Rect2i(20, 360, W - 40, 38), c_green)
	TruongSaIsland._lm_draw_text_centered(img, "THI ĐUA DẠY TỐT - HỌC TỐT", 512.0, 370.0, 14.0, 20.0, 3.8, 2.6, c_cream)
	# Three pinned student commendation & notice sheets with star badges
	var card_xs: Array[int] = [36, 362, 688]
	var hdr_cols: Array[Color] = [c_blue, c_red, c_green]
	for ci: int in range(3):
		var cx0: int = card_xs[ci]
		img.fill_rect(Rect2i(cx0, 408, 300, 86), c_paper)
		img.fill_rect(Rect2i(cx0, 408, 300, 18), hdr_cols[ci])
		img.fill_rect(Rect2i(cx0, 408, 300, 2), c_ink)
		img.fill_rect(Rect2i(cx0, 492, 300, 2), c_ink)
		img.fill_rect(Rect2i(cx0, 408, 2, 86), c_ink)
		img.fill_rect(Rect2i(cx0 + 298, 408, 2, 86), c_ink)
		TruongSaIsland._lm_fill_star5(img, float(cx0 + 28), 454.0, 14.0, 6.0, c_gold)
		for row_i: int in range(4):
			var ry_line: int = 436 + row_i * 13
			var rw: int = 210 if (row_i < 3) else 155
			img.fill_rect(Rect2i(cx0 + 54, ry_line, rw, 5), c_ink)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _st_uv_quad_xf(st: SurfaceTool, xf: Transform3D, w: float, h: float, uv_rect: Rect2) -> void:
	var hw := w * 0.5
	var hh := h * 0.5
	var p0 := xf * Vector3(-hw, -hh, 0.0)
	var p1 := xf * Vector3(-hw,  hh, 0.0)
	var p2 := xf * Vector3( hw,  hh, 0.0)
	var p3 := xf * Vector3( hw, -hh, 0.0)
	var n := (p2 - p0).cross(p1 - p0).normalized()
	var uv0 := Vector2(uv_rect.position.x, uv_rect.end.y)
	var uv1 := Vector2(uv_rect.position.x, uv_rect.position.y)
	var uv2 := Vector2(uv_rect.end.x, uv_rect.position.y)
	var uv3 := Vector2(uv_rect.end.x, uv_rect.end.y)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


static func _st_branch_segment(st: SurfaceTool, a: Vector3, b: Vector3, r_bot: float, r_top: float, col: Color, segs: int = 7) -> void:
	var diff := b - a
	var seg_len := diff.length()
	if seg_len < 0.01:
		return
	var up_ax := diff / seg_len
	var ref := Vector3.RIGHT if absf(up_ax.dot(Vector3.UP)) > 0.92 else Vector3.UP
	var x_ax := up_ax.cross(ref).normalized()
	var z_ax := x_ax.cross(up_ax).normalized()
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var dir0 := x_ax * cos(a0) + z_ax * sin(a0)
		var dir1 := x_ax * cos(a1) + z_ax * sin(a1)
		var pb0 := a + dir0 * r_bot
		var pb1 := a + dir1 * r_bot
		var pt0 := b + dir0 * r_top
		var pt1 := b + dir1 * r_top
		_st_quad_cw(st, pb1, pt1, pt0, pb0, col)


static func _st_ellipsoid_vc(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, segs: int = 8, rings: int = 4) -> void:
	for ri: int in range(rings):
		var p0 := -PI * 0.5 + (float(ri) / float(rings)) * PI
		var p1 := -PI * 0.5 + (float(ri + 1) / float(rings)) * PI
		var y0 := sin(p0) * radii.y
		var r0 := cos(p0)
		var y1 := sin(p1) * radii.y
		var r1 := cos(p1)
		for si: int in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var v00 := center + Vector3(cos(a0) * r0 * radii.x, y0, sin(a0) * r0 * radii.z)
			var v10 := center + Vector3(cos(a1) * r0 * radii.x, y0, sin(a1) * r0 * radii.z)
			var v11 := center + Vector3(cos(a1) * r1 * radii.x, y1, sin(a1) * r1 * radii.z)
			var v01 := center + Vector3(cos(a0) * r1 * radii.x, y1, sin(a0) * r1 * radii.z)
			_st_quad_cw(st, v10, v11, v01, v00, col)


static func _build_flamboyant_tree_mesh() -> ArrayMesh:
	# Authentic Vietnamese Red Flamboyant ("Cay Phuong Vi"):
	# Spreading grey-brown trunk & umbrella boughs + layered fern-green canopy + vibrant scarlet flower clusters
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_bark_dark := Color(0.36, 0.28, 0.22)
	var c_bark_mid := Color(0.45, 0.36, 0.28)
	var c_leaf_deep := Color(0.16, 0.44, 0.18)
	var c_leaf_mid := Color(0.24, 0.54, 0.22)
	var c_leaf_sun := Color(0.32, 0.62, 0.25)
	var c_blossom_crimson := Color(0.88, 0.12, 0.08)
	var c_blossom_scarlet := Color(0.96, 0.20, 0.09)
	var c_blossom_flame := Color(0.98, 0.30, 0.11)

	# 1. Sturdy slightly curved trunk with root flare (y = 0.0 .. 2.45m)
	_st_branch_segment(st, Vector3(0.0, 0.0, 0.0), Vector3(0.05, 1.25, -0.04), 0.33, 0.24, c_bark_dark, 8)
	_st_branch_segment(st, Vector3(0.05, 1.25, -0.04), Vector3(0.02, 2.38, 0.02), 0.24, 0.19, c_bark_mid, 8)

	# 2. Five wide-spreading upward-arching primary boughs forming the iconic umbrella silhouette
	var bough_fork := Vector3(0.02, 2.28, 0.02)
	for bi: int in range(5):
		var ang := (float(bi) / 5.0) * TAU + 0.18
		var mid_r := 1.15 + (0.14 if bi % 2 == 0 else -0.08)
		var tip_r := 2.25 + (0.20 if bi % 2 == 1 else -0.10)
		var mid_y := 3.35 + (0.16 if bi % 2 == 0 else 0.0)
		var tip_y := 4.18 + (0.22 if bi % 2 == 1 else -0.08)
		var p_mid := Vector3(cos(ang) * mid_r, mid_y, sin(ang) * mid_r)
		var p_tip := Vector3(cos(ang) * tip_r, tip_y, sin(ang) * tip_r)
		_st_branch_segment(st, bough_fork, p_mid, 0.145, 0.105, c_bark_dark, 6)
		_st_branch_segment(st, p_mid, p_tip, 0.105, 0.060, c_bark_mid, 6)

		# Secondary side fork branch for organic breadth
		var sub_ang := ang + 0.42
		var p_sub := Vector3(cos(sub_ang) * (tip_r * 0.88), tip_y + 0.18, sin(sub_ang) * (tip_r * 0.88))
		_st_branch_segment(st, p_mid, p_sub, 0.085, 0.048, c_bark_mid, 5)

		# Layered umbrella fern-green foliage pads crowning each bough
		_st_ellipsoid_vc(st, p_tip + Vector3(0.0, 0.24, 0.0), Vector3(1.42, 0.62, 1.32), c_leaf_deep if (bi % 2 == 0) else c_leaf_mid, 8, 4)
		_st_ellipsoid_vc(st, p_sub + Vector3(0.0, 0.30, 0.0), Vector3(1.18, 0.56, 1.14), c_leaf_sun if (bi % 2 == 1) else c_leaf_mid, 7, 4)

		# Rich red flamboyant flower clusters ("hoa phuong do") crowning upper canopy pads & outer rim
		_st_ellipsoid_vc(st, p_tip + Vector3(cos(ang) * 0.32, 0.68, sin(ang) * 0.32), Vector3(0.74, 0.38, 0.68), c_blossom_scarlet, 7, 3)
		_st_ellipsoid_vc(st, p_tip + Vector3(-sin(ang) * 0.52, 0.52, cos(ang) * 0.52), Vector3(0.58, 0.34, 0.56), c_blossom_crimson, 6, 3)
		_st_ellipsoid_vc(st, p_sub + Vector3(cos(sub_ang) * 0.24, 0.62, sin(sub_ang) * 0.24), Vector3(0.66, 0.36, 0.62), c_blossom_flame if (bi % 2 == 0) else c_blossom_scarlet, 7, 3)
		_st_ellipsoid_vc(st, p_mid + Vector3(cos(ang) * 0.28, 1.05, sin(ang) * 0.28), Vector3(0.56, 0.34, 0.54), c_blossom_crimson, 6, 3)

	# 3. High central sunlit umbrella crown + crimson-scarlet summit floral clusters
	_st_ellipsoid_vc(st, Vector3(0.0, 4.78, 0.0), Vector3(1.95, 0.78, 1.88), c_leaf_mid, 9, 4)
	_st_ellipsoid_vc(st, Vector3(0.24, 5.10, -0.18), Vector3(1.38, 0.60, 1.32), c_leaf_sun, 8, 4)
	_st_ellipsoid_vc(st, Vector3(-0.36, 5.26, 0.28), Vector3(0.84, 0.42, 0.78), c_blossom_scarlet, 7, 3)
	_st_ellipsoid_vc(st, Vector3(0.54, 5.20, -0.40), Vector3(0.78, 0.40, 0.74), c_blossom_flame, 7, 3)
	_st_ellipsoid_vc(st, Vector3(0.06, 5.44, 0.04), Vector3(0.68, 0.36, 0.66), c_blossom_crimson, 7, 3)

	# 4. Delicate fallen red flamboyant petals resting on the planter soil bed
	for pi: int in range(6):
		var pa := (float(pi) / 6.0) * TAU + 0.4
		var pr := 0.44 + (0.14 if pi % 2 == 0 else 0.0)
		_st_ellipsoid_vc(st, Vector3(cos(pa) * pr, 0.11, sin(pa) * pr), Vector3(0.14, 0.035, 0.11), c_blossom_scarlet if (pi % 2 == 0) else c_blossom_crimson, 5, 2)

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.80
	mat.metallic = 0.0
	mat.metallic_specular = 0.18

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh
