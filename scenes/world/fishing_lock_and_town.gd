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
var _veg_garden: VegetableGardenBuilder = null
var _offshore_fleet_root: Node3D = null
var _fishing_boats: Array[Dictionary] = []
var _mooring_rig_mat: StandardMaterial3D = null
var _squid_light_mat: StandardMaterial3D = null
var _squid_light_mesh: ArrayMesh = null
var _school_sign_atlas_tex: ImageTexture = null
var _west_complex_sign_atlas_tex: ImageTexture = null
var _west_complex_glow_mat: StandardMaterial3D = null
var _hospital_canopy_sign_tex: ImageTexture = null
var _hospital_canopy_sign_mat: StandardMaterial3D = null
var _canteen_led_mat: StandardMaterial3D = null
var _volleyball_net_tex: ImageTexture = null
var _canteen_sittable_anchors: Array[Marker3D] = []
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
var _last_west_glow_e: float = -1.0
var _last_hosp_sign_e: float = -1.0
var _last_canteen_led_e: float = -1.0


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
	WorldBuilderUtils.batch_static_meshes(self, 95.0, true)
	# Allow main_world.gd merge_island_static_batches() to fold IslandMarket & VegetableGarden major batches!
	if market != null and market.has_meta("no_batch"):
		market.remove_meta("no_batch")
	if _veg_garden != null and _veg_garden.has_meta("no_batch"):
		_veg_garden.remove_meta("no_batch")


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
	_west_complex_sign_atlas_tex = null
	_west_complex_glow_mat = null
	if _hospital_canopy_sign_mat != null:
		_hospital_canopy_sign_mat.albedo_texture = null
		_hospital_canopy_sign_mat.emission_texture = null
		_hospital_canopy_sign_mat = null
	_hospital_canopy_sign_tex = null
	_canteen_led_mat = null
	_volleyball_net_tex = null
	_canteen_sittable_anchors.clear()
	_mooring_rig_mat = null
	_squid_light_mat = null
	if _squid_light_mesh != null:
		_squid_light_mesh.clear_surfaces()
		_squid_light_mesh = null
	_offshore_fleet_root = null
	_anemometer_rotor = null
	_veg_garden = null
	_fishing_boats.clear()
	occluder_boxes.clear()


func _process(delta: float) -> void:
	var vis_in_tree := is_visible_in_tree()
	if _anemometer_rotor != null and vis_in_tree:
		_anemometer_rotor.rotation.y += delta * (2.6 + GameState.wind_strength * 5.2)
	if _west_complex_glow_mat != null and vis_in_tree:
		var glow := clampf(GameState.night_factor * 1.15 + GameState.storm_factor * 0.28, 0.0, 1.0)
		var target_w := lerpf(0.10, 3.40, glow)
		if absf(target_w - _last_west_glow_e) > 0.008:
			_last_west_glow_e = target_w
			_west_complex_glow_mat.emission_energy_multiplier = target_w
		if _hospital_canopy_sign_mat != null:
			var target_h := lerpf(0.08, 0.86, glow)
			if absf(target_h - _last_hosp_sign_e) > 0.008:
				_last_hosp_sign_e = target_h
				_hospital_canopy_sign_mat.emission_energy_multiplier = target_h
	if _canteen_led_mat != null and vis_in_tree:
		var hr := GameState.time_of_day
		var evening_active := (hr >= 16.5 or hr < 6.8)
		var e_glow := 1.0 if evening_active else clampf(GameState.night_factor * 2.2 + GameState.storm_factor * 0.60, 0.0, 1.0)
		var target_c := lerpf(0.55, 2.6, e_glow)
		if absf(target_c - _last_canteen_led_e) > 0.008:
			_last_canteen_led_e = target_c
			_canteen_led_mat.emission_energy_multiplier = target_c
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
	WorldBuilderUtils.add_framed_sign(mkt, Vector3(0.0, 3.42, 4.11), Vector2(4.6, 1.15), "signs/sign_seafood_station.png", 0.0, m_gold)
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
	WorldBuilderUtils.add_framed_sign(ice, Vector3(-2.5, 3.30, 3.81), Vector2(4.0, 1.00), "signs/sign_fishing_lock.png", 0.0, m_white)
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
			light_rig.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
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
	var m_steel := WorldBuilderUtils.get_mat("stainless")

	# Town Roads (REAL Layer-1 colliders + 0.45m beveled curbs, unified Y = 2.480m cleanly cut at junctions -> 0 Z-fighting!)
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	# North-South Avenue: x in [-145.8, -138.2], split cleanly around West Spine Z[-199.5..-192.5] (0 overlap!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -145.8, -138.2, -227.0, -199.5, ry, 0.10, m_road, g, 0.45, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -145.8, -138.2, -192.5, -148.5, ry, 0.10, m_road, g, 0.45, 3)
	# Coastal Promenade: x in [-232.5, -80.0], z in [-148.5, -143.5] (meets SW Plaza connector flush at X = -80.0)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -232.5, -80.0, -148.5, -143.5, ry, 0.10, m_plaza, g, 0.45, 13)
	# West Turnaround Square (-184, -196)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -192.0, -176.0, -204.0, -188.0, py, 0.12, m_plaza, g, 0.45, 15)
	# Expanded Primary & Middle School Courtyard (v7.9.2: X[-170.0..-116.0], Z[-245.0..-227.0], 54m x 18m, top_y = 2.52)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -170.0, -116.0, -245.0, -227.0, py, 0.12, m_plaza, g, 0.45, 15)
	# Shared West Town Cultural Hall + Volleyball Court + Open-Air Canteen Plaza (X[-253.0..-209.0], Z[-230.0..-189.0], Y = 2.52)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -253.0, -209.0, -230.0, -189.0, py, 0.14, m_plaza, g, 0.45, 15)
	# West Town Service Lanes & Unified Culture Cluster East Spur (all flat Y = 2.480m, 0 Z-fighting!):
	# - West Lane: X[-232.5..-227.5], Z[-183.0..-148.5]
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -232.5, -227.5, -183.0, -148.5, ry, 0.10, m_road, g, 0.45, 3)
	# - Unified Culture Cluster East Spur X[-209.0..-203.0] (W = 6.0m, 0.5m jog removed, extended North to Plot P-B Z=-244.0)
	#   Cleanly cut at Cross-N (Z=-209.5) & Cross-S (Z=-183.0), with 2.6m pedestrian walkway behind CivilianHouse_6 (X[-206..-198])!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -209.0, -203.0, -244.0, -209.5, ry, 0.10, m_road, g, 0.45, 7)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -209.0, -203.0, -183.0, -148.5, ry, 0.10, m_road, g, 0.45, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -209.0, -206.4, -203.5, -189.0, ry, 0.10, m_plaza, g, 0.35, 2)
	# - Cross-N & Cross-S extended flush against North & South edges of West Turnaround Plaza (X[-192..-176], Z[-204..-188])
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -209.0, -176.0, -209.5, -203.5, ry, 0.10, m_road, g, 0.45, 14)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -232.5, -176.0, -189.0, -183.0, ry, 0.10, m_road, g, 0.45, 15)
	# - Solar Park Connector trimmed flush to South face of Solar Array collider (Z[-237.6..-230.0]) + West bypass path around panels to RO door (-248,-247.2)!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -245.0, -239.5, -237.6, -230.0, ry, 0.10, m_plaza, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -254.2, -251.5, -248.5, -230.0, ry, 0.10, m_plaza, g, 0.35, 7)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -251.5, -248.0, -248.5, -246.0, ry, 0.10, m_plaza, g, 0.30, 12)

	# 11 Civilian Red-Roof Houses (#1..#6 original + #7..#11 new v7.9.2 residential plots!)
	# Pitched 2-slope & 4-slope tiled roofs, plinth/pilasters, recessed front doors + porch canopies + steps,
	# 4-sided shuttered windows, sloped rooftop solar panels, stainless water tanks & AC units!
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")
	var houses: Array[Dictionary] = [
		{"name": "CivilianHouse_1",  "pos": Vector2(-104.0, -218.0), "mat": "stucco_cream", "rot": 0.0,      "hip": false, "shutter": "shutter_green"},
		{"name": "CivilianHouse_2",  "pos": Vector2(-124.0, -218.0), "mat": "stucco_mint",  "rot": 0.0,      "hip": true,  "shutter": "wood_door"},
		{"name": "CivilianHouse_3",  "pos": Vector2(-168.0, -218.0), "mat": "stucco_sky",   "rot": 0.0,      "hip": false, "shutter": "shutter_green"},
		{"name": "CivilianHouse_4",  "pos": Vector2(-104.0, -172.0), "mat": "stucco_peach", "rot": PI,       "hip": true,  "shutter": "wood_door"},
		{"name": "CivilianHouse_5",  "pos": Vector2(-168.0, -172.0), "mat": "stucco_cream", "rot": PI,       "hip": false, "shutter": "shutter_green"},
		{"name": "CivilianHouse_6",  "pos": Vector2(-202.0, -196.0), "mat": "stucco_mint",  "rot": PI * 0.5, "hip": true,  "shutter": "wood_door"},
		{"name": "CivilianHouse_7",  "pos": Vector2(-218.0, -172.0), "mat": "stucco_sky",   "rot": PI * 0.5, "hip": false, "shutter": "wood_door"},
		{"name": "CivilianHouse_8",  "pos": Vector2(-188.0, -172.0), "mat": "stucco_mint",  "rot": PI,       "hip": true,  "shutter": "shutter_green"},
		{"name": "CivilianHouse_9",  "pos": Vector2(-188.0, -218.0), "mat": "stucco_peach", "rot": 0.0,      "hip": false, "shutter": "wood_door"},
		{"name": "CivilianHouse_10", "pos": Vector2(-124.0, -126.0), "mat": "stucco_cream", "rot": PI,       "hip": true,  "shutter": "shutter_green"},
		{"name": "CivilianHouse_11", "pos": Vector2(-104.0, -126.0), "mat": "stucco_sky",   "rot": PI,       "hip": false, "shutter": "wood_door"},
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

	# Concrete entry walkways for all 11 Civilian Houses (Y = 2.480m, 0 overlap with roads!)
	# Existing Houses #7 (trimmed flush to unified spur X=-209.0), #10 & #11 -> Coastal Promenade (Z=-143.5)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -213.5, -209.0, -173.4, -170.6, ry, 0.10, m_plaza, g, 0.35, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -125.5, -122.5, -143.5, -130.5, ry, 0.10, m_plaza, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -105.5, -102.5, -143.5, -130.5, ry, 0.10, m_plaza, g, 0.35, 3)
	# 2.6m concrete access paths for the 8 Civilian Houses (#1, #2, #3, #4, #5, #6, #8, #9)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -105.3, -102.7, -213.5, -199.5, ry, 0.10, m_conc, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -125.3, -122.7, -213.5, -199.5, ry, 0.10, m_conc, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -169.3, -166.7, -213.5, -199.5, ry, 0.10, m_conc, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -105.3, -102.7, -192.5, -176.5, ry, 0.10, m_conc, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -169.3, -166.7, -192.5, -176.5, ry, 0.10, m_conc, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -197.5, -192.0, -197.3, -194.7, ry, 0.10, m_conc, g, 0.35, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -189.3, -186.7, -183.0, -176.5, ry, 0.10, m_conc, g, 0.35, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -189.3, -186.7, -213.5, -209.5, ry, 0.10, m_conc, g, 0.35, 3)

	# Truong Tieu - Trung Hoc Truong Sa (-142.0, 2.52, -239.3) — 2-Wing Classroom Block (36.0m x 8.6m):
	# West Wing (Khoi Tieu Hoc) + Tall Central Hall + East Wing (Khoi Trung Hoc Co So)
	# Front entrance door (-142.0, 2.52, -233.2) & return (-142.0, 2.65, -230.4) 100% clear!
	var sch := Node3D.new()
	sch.name = "TruongSaPrimarySchool"
	sch.position = Vector3(-142.0, py, -239.3)
	add_child(sch)
	var m_peach_sch := WorldBuilderUtils.get_mat("stucco_peach")
	var m_cream_sch := WorldBuilderUtils.get_mat("stucco_cream")
	# Central Hall Pavilion (10.0m x 5.6m x 8.8m) proud at center
	WorldBuilderUtils.add_box(sch, Vector3(0.0, 2.8, 0.0), Vector3(10.0, 5.6, 8.8), m_cream_sch, true, true)
	WorldBuilderUtils.add_building_trim(sch, 10.0, 5.6, 8.8, m_white, 0.54, -1.0)
	WorldBuilderUtils.add_hip_roof(sch, Vector3(0.0, 5.6, 0.0), 10.4, 9.0, 2.35, m_roof_r, 0.90, true)
	# West Wing (Khoi Tieu Hoc: local x in [-18.0..-5.0]) & East Wing (Khoi Trung Hoc Co So: local x in [+5.0..+18.0])
	for w_side: float in [-1.0, 1.0]:
		var wx_c := w_side * 11.5
		var wing := Node3D.new()
		wing.position = Vector3(wx_c, 0.0, 0.0)
		sch.add_child(wing)
		WorldBuilderUtils.add_box(wing, Vector3(0.0, 2.5, 0.0), Vector3(13.0, 5.0, 8.6), m_peach_sch, true, true)
		WorldBuilderUtils.add_building_trim(wing, 13.0, 5.0, 8.6, m_white, 0.50, -1.0)
		WorldBuilderUtils.add_hip_roof(wing, Vector3(0.0, 5.0, 0.0), 13.4, 8.6, 2.15, m_roof_r, 0.85, true)
		# 3 bright shuttered classroom windows on South & North facades + 1 outer gable end window
		for lwx: float in [-4.0, 0.0, 4.0]:
			WorldBuilderUtils.add_recessed_window(wing, Vector3(lwx, 2.35,  4.3), 0.0, 1.85, 1.48, true, false, "shutter_green")
			WorldBuilderUtils.add_recessed_window(wing, Vector3(lwx, 2.35, -4.3), PI,  1.85, 1.48, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(wing, Vector3(w_side * 6.5, 2.35, 0.0), w_side * PI * 0.5, 1.80, 1.45, true, false, "shutter_green")
		WorldBuilderUtils.add_ac_unit(wing, Vector3(w_side * 6.5, 2.8, -2.5), w_side * PI * 0.5)
	# Central Hall formal double entrance doorway (local z = +4.4 -> world Z = -234.9, steps end -234.36 -> door -233.2 clear!)
	WorldBuilderUtils.add_framed_doorway(sch, Vector3(0.0, 0.0, 4.4), 0.0, 2.6, 2.65, true, "wood", true, true, 0.54)
	for cwx: float in [-3.4, 3.4]:
		WorldBuilderUtils.add_recessed_window(sch, Vector3(cwx, 2.45,  4.4), 0.0, 1.55, 1.45, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(sch, Vector3(cwx, 2.45, -4.4), PI,  1.65, 1.45, true, false, "shutter_green")
	# Gold backing bezels for Central Hall & Wing signs (face quads packed into SchoolSignboardsAtlasMesh -> +0 DC!)
	WorldBuilderUtils.add_box(sch, Vector3(  0.0, 4.42, 4.44), Vector3(6.95, 1.12, 0.07), m_gold, false, false)
	WorldBuilderUtils.add_box(sch, Vector3(-11.5, 4.02, 4.34), Vector3(4.36, 0.82, 0.06), m_gold, false, false)
	WorldBuilderUtils.add_box(sch, Vector3( 11.5, 4.02, 4.34), Vector3(4.86, 0.82, 0.06), m_gold, false, false)
	# Rooftop stainless water tank on rear West wing deck
	WorldBuilderUtils.add_box(sch, Vector3(-11.5, 5.55, -2.2), Vector3(2.4, 1.35, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(sch, Vector3(-11.5, 6.22, -2.2), 0.0, 0.85)
	occluder_boxes.append(AABB(Vector3(-159.5, py, -243.2), Vector3(35.0, 4.9, 8.0)))
	_build_vietnamese_primary_school_campus(py)

	# Shared nocturnal emissive material for West Complex floodlights, canteen string lights & hospital canopy (0 dynamic lights!)
	_west_complex_glow_mat = StandardMaterial3D.new()
	_west_complex_glow_mat.albedo_color = Color(1.0, 0.94, 0.78)
	_west_complex_glow_mat.roughness = 0.35
	_west_complex_glow_mat.metallic_specular = 0.20
	_west_complex_glow_mat.emission_enabled = true
	_west_complex_glow_mat.emission = Color(1.0, 0.86, 0.54)
	_west_complex_glow_mat.emission_energy_multiplier = 0.14

	# Benh Vien Quan Dan Y (-124, -168) + South Exterior Emergency Canopy (-124.0, 2.40, -160.8)
	# (Main West door (-132, -168) = local (-8.0, 0) 100% clear!)
	var med := Node3D.new()
	med.name = "MedicalClinic"
	med.position = Vector3(-124.0, g, -168.0)
	add_child(med)
	WorldBuilderUtils.add_box(med, Vector3(0, 2.5, 0), Vector3(14.0, 5.0, 10.0), m_white, true, true)
	WorldBuilderUtils.add_building_trim(med, 14.0, 5.0, 10.0, WorldBuilderUtils.get_mat("granite_plinth"), 0.50, -1.0)
	WorldBuilderUtils.add_hip_roof(med, Vector3(0.0, 5.0, 0.0), 14.0, 10.0, 2.20, m_roof_b, 0.90, true)
	WorldBuilderUtils.add_framed_doorway(med, Vector3(-7.0, 0.0, 0.0), -PI * 0.5, 2.1, 2.48, true, "glass", false, true, 0.48)
	# West main entrance red signboard frame ("BỆNH VIỆN QUÂN DÂN Y TRƯỜNG SA · CẤP CỨU 24/7" quad mounted inside _build_hospital_emergency_canopy_and_benches)
	WorldBuilderUtils.add_box(med, Vector3(-7.04, 3.86, 0.0), Vector3(0.10, 1.18, 5.42), m_red, false, false)
	# Crisp sculpted red medical cross on North facade & upper South wall (South raised +0.18m to clear canopy & cornice!)
	WorldBuilderUtils.add_box(med, Vector3(0.0, 3.65, -5.06), Vector3(1.55, 0.44, 0.12), m_red, false, false)
	WorldBuilderUtils.add_box(med, Vector3(0.0, 3.65, -5.06), Vector3(0.44, 1.55, 0.12), m_red, false, false)
	WorldBuilderUtils.add_box(med, Vector3(0.0, 4.28,  5.06), Vector3(0.84, 0.28, 0.12), m_red, false, false)
	WorldBuilderUtils.add_box(med, Vector3(0.0, 4.28,  5.06), Vector3(0.28, 0.84, 0.12), m_red, false, false)
	for wz in [-3.3, 3.3]:
		WorldBuilderUtils.add_recessed_window(med, Vector3(-7.0, 2.30, wz), -PI * 0.5, 1.45, 1.35, false, true)
		WorldBuilderUtils.add_recessed_window(med, Vector3( 7.0, 2.30, wz),  PI * 0.5, 1.65, 1.35, false, true)
	for wx in [-4.0, 4.0]:
		WorldBuilderUtils.add_recessed_window(med, Vector3(wx, 2.30, -5.0), PI, 1.65, 1.35, false, true)
	WorldBuilderUtils.add_recessed_window(med, Vector3(4.0, 2.30, 5.0), 0.0, 1.65, 1.35, false, true)
	WorldBuilderUtils.add_box(med, Vector3(4.2, 5.55, 2.6), Vector3(2.4, 1.35, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(med, Vector3(4.2, 6.22, 2.6), 0.0, 0.82)
	WorldBuilderUtils.add_ac_unit(med, Vector3(7.0, 2.6,  0.0), PI * 0.5)
	WorldBuilderUtils.add_ac_unit(med, Vector3(0.0, 1.8, -5.0), PI)
	occluder_boxes.append(AABB(Vector3(-131.0, g, -173.0), Vector3(14.0, 4.8, 10.0)))
	_build_hospital_emergency_canopy_and_benches(med, g, ry)

	# Wave 2 Plot P-B: Walkable Khu Vuon Tang Gia San Xuat Truong Sa (-187.0, 2.40, -234.0) (replaces old (-94, -246) boxes!)
	_veg_garden = VegetableGardenBuilder.new()
	_veg_garden.name = "VegetableGarden"
	_veg_garden.position = Vector3(-187.0, g, -234.0)
	_veg_garden.set_meta("no_batch", true)
	add_child(_veg_garden)

	# West Town Cultural Hall (#17) + Relocated Volleyball Court + Open-Air Military-Civilian Canteen Complex
	# (X[-253..-209], Z[-230..-189], Y = 2.52; replaces old CulturalHallLibrary & removed enclosed TownCafeShop!)
	_build_west_town_community_complex(py)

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
	WorldBuilderUtils.add_framed_sign(met, Vector3(0.0, 3.16, 3.21), Vector2(3.40, 0.85), "signs/sign_meteo_station.png", 0.0, m_white)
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
# V7.9.2: EXPANDED PRIMARY & MIDDLE SCHOOL CAMPUS (TRUONG TIEU - TRUNG HOC TRUONG SA)
# Courtyard X[-170.0..-116.0], Z[-245.0..-227.0] (54m x 18m), top_y = 2.52m
# Classroom block centered at (-142.0, 2.52, -239.3), 36m x 8.6m:
#   door_pos = (-142.0, 2.52, -233.2), return_pos = (-142.0, 2.65, -230.4), main gate (-142.0, 2.52, -227.0)
# Guardrails: vis_end = 0.0 for SchoolFencePicketsMM & SchoolFlamboyantTreesMM (zero fence/tree pop!), 0 dynamic lights!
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
	# Outer terracotta-red tile border bands cleanly inset inside the 54m x 18m perimeter fence (top +10mm -> 0 Z-fighting)
	WorldBuilderUtils.add_box(campus, Vector3(-158.02, 0.005, -227.85), Vector3(22.25, 0.010, 0.65), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-126.98, 0.005, -227.85), Vector3(20.25, 0.010, 0.65), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-143.00, 0.005, -244.15), Vector3(52.30, 0.010, 0.65), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-169.15, 0.005, -236.00), Vector3(0.65, 0.010, 16.30), m_tile_red, false, false)
	WorldBuilderUtils.add_box(campus, Vector3(-116.85, 0.005, -236.00), Vector3(0.65, 0.010, 16.30), m_tile_red, false, false)
	# Central ceremonial red-cream tiled walkway from Main Gate (-142, -227.0) to Central Hall Door (-142, -234.4)
	WorldBuilderUtils.add_box(campus, Vector3(-142.0, 0.005, -230.78), Vector3(5.40, 0.010, 7.25), m_tile_red, false, false)
	for trim_x: float in [-144.82, -139.18]:
		WorldBuilderUtils.add_box(campus, Vector3(trim_x, 0.007, -230.78), Vector3(0.24, 0.014, 7.25), m_white, false, false)
	# Soft terracotta-red recess pad under the East student playground X[-123.5..-117.0], Z[-242.5..-233.5]
	WorldBuilderUtils.add_box(campus, Vector3(-120.25, 0.005, -238.00), Vector3(6.50, 0.010, 9.00), m_tile_red, false, false)

	# ------------------------------------------------------------------
	# 2. 4-SIDED VIETNAMESE SCHOOL PERIMETER FENCE (54m x 18m, height = 1.85m)
	#    Clear 7.6m South gate opening X[-145.80 .. -138.20] at Z = -227.15 (NO collider across gate!)
	# ------------------------------------------------------------------
	var fx_min := -169.85
	var fx_max := -116.15
	var fz_north := -244.85
	var fz_south := -227.15
	var gate_cx := -142.0
	var gate_half_open := 3.80 # Exact 7.60m clear opening: X[-145.80 .. -138.20]
	var gate_pillar_hw := 0.38 # Pillar width 0.76m -> centers at -146.18 & -137.82
	var gate_pillar_w_x := gate_cx - gate_half_open - gate_pillar_hw # -146.18
	var gate_pillar_e_x := gate_cx + gate_half_open + gate_pillar_hw # -137.82
	var wall_h := 0.65
	var fence_h := 1.85 # 0.65m brick base wall + 1.20m iron pickets

	var fence_segments: Array[Array] = [
		[Vector2(fx_min, fz_north), Vector2(fx_max, fz_north), 14],                         # North wall (53.7m)
		[Vector2(fx_min, fz_north), Vector2(fx_min, fz_south), 5],                          # West wall (17.7m)
		[Vector2(fx_max, fz_north), Vector2(fx_max, fz_south), 5],                          # East wall (17.7m)
		[Vector2(fx_min, fz_south), Vector2(gate_pillar_w_x - gate_pillar_hw, fz_south), 6], # South-West wing (23.29m)
		[Vector2(gate_pillar_e_x + gate_pillar_hw, fz_south), Vector2(fx_max, fz_south), 6], # South-East wing (21.29m)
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

		# Vertical green-blue iron pickets collected into 1 MultiMeshInstance3D (cast_shadow = OFF, vis_end = 0.0!)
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
	# 3. MAIN SCHOOL GATE AT (X = -142.0, Z = -227.15), CLEAR OPENING 7.6m
	# ------------------------------------------------------------------
	var gate_root := Node3D.new()
	gate_root.name = "SchoolMainGate"
	gate_root.position = Vector3(gate_cx, 0.0, fz_south)
	campus.add_child(gate_root)

	var pillar_local_x := gate_half_open + gate_pillar_hw # 4.18 -> inner face at +/-3.80 (exact 7.60m!)
	for side: float in [-1.0, 1.0]:
		var px := side * pillar_local_x
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 0.32, 0.0), Vector3(0.76, 0.64, 0.78), m_granite, true, false, "SchoolGatePillarBase")
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 2.59, 0.0), Vector3(0.74, 3.90, 0.74), m_cream, true, true, "SchoolGatePillarShaft")
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 2.15, 0.38), Vector3(0.44, 2.40, 0.03), m_peach, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 2.15, -0.38), Vector3(0.44, 2.40, 0.03), m_peach, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 4.61, 0.0), Vector3(0.86, 0.14, 0.86), m_terra, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 4.72, 0.0), Vector3(0.92, 0.08, 0.92), m_white, false, false)
		WorldBuilderUtils.add_hip_roof(gate_root, Vector3(px, 4.98, 0.0), 0.94, 0.94, 0.56, m_roof_r, 0.24, false)
		WorldBuilderUtils.add_cylinder(gate_root, Vector3(px, 5.80, 0.0), 0.03, 0.09, 0.16, m_gold, false, false, 8)

		# Open iron gate leaf swung neatly North-inward into courtyard (NO collider, outside 7.6m opening!)
		var leaf := Node3D.new()
		leaf.name = "SchoolGateLeafOpen_%s" % ("West" if side < 0.0 else "East")
		leaf.position = Vector3(side * 3.84, 0.0, -0.36)
		leaf.rotation.y = -side * 0.12
		gate_root.add_child(leaf)
		var leaf_len := 2.48
		var leaf_h := 1.76
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 0.20, -leaf_len * 0.5), Vector3(0.055, 0.065, leaf_len), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.04, -leaf_len * 0.5), Vector3(0.050, 0.055, leaf_len), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h, -leaf_len * 0.5), Vector3(0.055, 0.065, leaf_len), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.10, -0.04), Vector3(0.065, leaf_h, 0.065), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.10, -leaf_len + 0.04), Vector3(0.065, leaf_h, 0.065), m_iron, false, false)
		for li: int in range(1, 9):
			var lz := -float(li) * (leaf_len / 9.0)
			WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.10, lz), Vector3(0.030, leaf_h - 0.12, 0.030), m_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.04, -leaf_len * 0.5), Vector3(0.075, 0.30, 0.30), m_red, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.04, -leaf_len * 0.5), Vector3(0.085, 0.18, 0.18), m_gold, false, false)

	# Overhead gate transom beam spanning between both pillars (clear headroom 3.22m, top 4.46m cleanly below pillar eaves 4.75m!)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 3.74, 0.0), Vector3(7.76, 1.12, 0.24), m_red, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 3.18, 0.0), Vector3(7.76, 0.08, 0.34), m_gold, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 4.30, 0.0), Vector3(7.76, 0.08, 0.38), m_gold, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 4.40, 0.0), Vector3(7.76, 0.12, 0.52), m_roof_r, false, false)

	# 1 Single MultiMeshInstance3D for ALL vertical green-blue iron fence pickets (+1 DC, vis_end = 0.0!)
	var picket_mesh := BoxMesh.new()
	picket_mesh.size = Vector3(0.032, 1.20, 0.032)
	picket_mesh.material = m_iron
	WorldBuilderUtils.create_multimesh(campus, "SchoolFencePicketsMM", picket_mesh, picket_xforms, false, 0.0)

	# ------------------------------------------------------------------
	# 4. BULLETIN / EMULATION BOARD "NGHIN VIEC TOT" AT (-148.50, py, -228.30)
	# ------------------------------------------------------------------
	var bul := Node3D.new()
	bul.name = "SchoolBulletinBoard"
	bul.position = Vector3(-148.50, 0.0, -228.30)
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

	# Single Procedural ImageTexture Atlas Mesh (+1 DC TOTAL for Gate + Hall + Wing Plaques + Bulletin!)
	_build_school_signboards_atlas_mesh(campus, gate_cx, fz_south)

	# ------------------------------------------------------------------
	# 5. FIVE RED FLAMBOYANT (PHUONG VI) TREES WITH BRICK PLANTER BEDS
	#    vis_end = 0.0 on SchoolFlamboyantTreesMM (zero pop!), cast_shadow = OFF!
	# ------------------------------------------------------------------
	var flamboyant_specs: Array[Array] = [
		[Vector3(-167.2, 0.0, -229.6), 0.35, 1.04], # SW corner
		[Vector3(-157.5, 0.0, -229.6), 1.45, 0.98], # South-Mid-West
		[Vector3(-127.0, 0.0, -229.6), 2.65, 1.00], # South-Mid-East
		[Vector3(-118.6, 0.0, -229.6), 3.85, 1.02], # SE corner
		[Vector3(-118.4, 0.0, -243.4), 5.10, 0.94], # NE corner
	]
	var flam_xforms: Array[Transform3D] = []
	for fs: Array in flamboyant_specs:
		var tpos: Vector3 = fs[0]
		var tyaw: float = float(fs[1])
		var tsc: float = float(fs[2])
		WorldBuilderUtils.add_box(campus, tpos + Vector3(0.0, 0.21, 0.0), Vector3(1.74, 0.42, 1.74), m_terra, true, false, "FlamboyantPlanterCol")
		WorldBuilderUtils.add_box(campus, tpos + Vector3(0.0, 0.44, 0.0), Vector3(1.86, 0.07, 1.86), m_cream, false, false)
		WorldBuilderUtils.add_box(campus, tpos + Vector3(0.0, 0.42, 0.0), Vector3(1.48, 0.06, 1.48), m_soil, false, false)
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
	WorldBuilderUtils.create_multimesh(campus, "SchoolFlamboyantTreesMM", flam_mesh, flam_xforms, false, 0.0)

	# ------------------------------------------------------------------
	# 6. SCHOOL FLAGPOLE (height = 8.5m) ON 2-STEP BRICK PLINTH AT (-151.0, py, -230.2)
	# ------------------------------------------------------------------
	var fp := Node3D.new()
	fp.name = "SchoolFlagpole"
	fp.position = Vector3(-151.0, 0.0, -230.2)
	campus.add_child(fp)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.11, 0.0), Vector3(1.48, 0.22, 1.48), m_terra, true, false, "SchoolFlagPlinth1")
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.23, 0.0), Vector3(1.54, 0.04, 1.54), m_white, false, false)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.34, 0.0), Vector3(1.00, 0.22, 1.00), m_cream, true, false, "SchoolFlagPlinth2")
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.46, 0.0), Vector3(1.06, 0.04, 1.06), m_terra, false, false)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 0.56, 0.0), 0.14, 0.18, 0.20, m_granite, false, false, 10)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 4.48, 0.0), 0.042, 0.082, 8.04, m_steel, false, false, 10)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 8.54, 0.0), 0.08, 0.08, 0.14, m_gold, false, false, 10)
	var school_flag := WorldBuilderUtils.add_vietnam_flag(fp, Vector3(0.92, 7.82, 0.0), 1.76, 1.18, false)
	school_flag.name = "SchoolVietnamFlag"
	school_flag.set_meta("no_batch", true)

	# ------------------------------------------------------------------
	# 7. RED PAINTED SCHOOL DRUM ("TRONG TRUONG") AT (-146.2, py, -234.4)
	# ------------------------------------------------------------------
	var drum := Node3D.new()
	drum.name = "SchoolDrumStand"
	drum.position = Vector3(-146.2, 0.0, -234.4)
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
	for sx: float in [-0.24, 0.24]:
		var leg_a := WorldBuilderUtils.add_box(drum, Vector3(sx, 0.44, 0.0), Vector3(0.055, 0.94, 0.055), m_wood, false, false)
		leg_a.rotation.x = 0.40
		var leg_b := WorldBuilderUtils.add_box(drum, Vector3(sx, 0.44, 0.0), Vector3(0.055, 0.94, 0.055), m_wood, false, false)
		leg_b.rotation.x = -0.40
	WorldBuilderUtils.add_box(drum, Vector3(0.0, 0.26, 0.0), Vector3(0.56, 0.055, 0.055), m_wood, false, false)
	WorldBuilderUtils.add_box(drum, Vector3(0.0, 0.62, -0.16), Vector3(0.54, 0.05, 0.05), m_wood, false, false)
	WorldBuilderUtils.add_box(drum, Vector3(0.0, 0.62,  0.16), Vector3(0.54, 0.05, 0.05), m_wood, false, false)
	var d_body := WorldBuilderUtils.add_cylinder(drum, Vector3(0.0, 0.86, 0.0), 0.275, 0.275, 0.64, m_red, false, false, 14)
	d_body.rotation.z = PI * 0.5
	var d_belly := WorldBuilderUtils.add_cylinder(drum, Vector3(0.0, 0.86, 0.0), 0.305, 0.305, 0.36, m_red, false, false, 14)
	d_belly.rotation.z = PI * 0.5
	var d_hide := WorldBuilderUtils.add_cylinder(drum, Vector3(0.0, 0.86, 0.0), 0.260, 0.260, 0.665, m_cream, false, false, 14)
	d_hide.rotation.z = PI * 0.5
	for hx: float in [-0.27, 0.27]:
		var hoop := WorldBuilderUtils.add_cylinder(drum, Vector3(hx, 0.86, 0.0), 0.286, 0.286, 0.045, m_gold, false, false, 14)
		hoop.rotation.z = PI * 0.5
	var stick := WorldBuilderUtils.add_cylinder(drum, Vector3(0.04, 0.66, 0.20), 0.014, 0.016, 0.42, m_wood, false, false, 6)
	stick.rotation.z = PI * 0.5 - 0.08

	# ------------------------------------------------------------------
	# 8. EXPANDED WEST BICYCLE SHED IN WEST YARD X[-168.8..-161.2], Z[-242.5..-235.5]
	#    Shelters student bicycles cleanly outside the 36m classroom block!
	# ------------------------------------------------------------------
	var shed := Node3D.new()
	shed.name = "SchoolBicycleShed"
	campus.add_child(shed)
	var shed_posts: Array[Array] = [
		[Vector3(-168.60, 0.0, -242.30), 2.18, true],
		[Vector3(-168.60, 0.0, -239.00), 2.18, true],
		[Vector3(-168.60, 0.0, -235.70), 2.18, true],
		[Vector3(-161.40, 0.0, -242.30), 2.58, true],
		[Vector3(-161.40, 0.0, -235.70), 2.58, true],
	]
	for sp: Array in shed_posts:
		var p: Vector3 = sp[0]
		var ph: float = float(sp[1])
		WorldBuilderUtils.add_cylinder(shed, Vector3(p.x, ph * 0.5, p.z), 0.058, 0.066, ph, m_iron, false, false, 8)
		WorldBuilderUtils.add_box(shed, Vector3(p.x, 0.06, p.z), Vector3(0.22, 0.12, 0.22), m_granite, false, false)
		if bool(sp[2]):
			var pcol := StaticBody3D.new()
			pcol.collision_layer = 1
			pcol.collision_mask = 0
			pcol.position = Vector3(p.x, ph * 0.5, p.z)
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.24, ph, 0.24)
			cs.shape = bs
			pcol.add_child(cs)
			shed.add_child(pcol)
	WorldBuilderUtils.add_box(shed, Vector3(-168.60, 2.18, -239.00), Vector3(0.09, 0.10, 6.90), m_steel, false, false)
	WorldBuilderUtils.add_box(shed, Vector3(-161.40, 2.58, -239.00), Vector3(0.09, 0.10, 6.90), m_steel, false, false)
	var roof_slope := atan2(2.58 - 2.18, 7.20)
	for rz: float in [-242.30, -239.00, -235.70]:
		var rafter := WorldBuilderUtils.add_box(shed, Vector3(-165.00, 2.38, rz), Vector3(7.60, 0.08, 0.07), m_steel, false, false)
		rafter.rotation.z = roof_slope
	var shed_roof := WorldBuilderUtils.add_box(shed, Vector3(-165.00, 2.47, -239.00), Vector3(7.80, 0.08, 7.35), m_roof_b, false, false)
	shed_roof.rotation.z = roof_slope
	# Low wheel-stop curb & steel parking rail along West interior of bike shed
	WorldBuilderUtils.add_box(shed, Vector3(-167.35, 0.06, -239.00), Vector3(0.16, 0.12, 5.80), m_granite, false, false)
	WorldBuilderUtils.add_box(shed, Vector3(-167.25, 0.52, -239.00), Vector3(0.05, 0.05, 5.60), m_steel, false, false)
	for rkz: float in [-241.5, -239.8, -238.2, -236.5]:
		WorldBuilderUtils.add_box(shed, Vector3(-167.25, 0.28, rkz), Vector3(0.05, 0.48, 0.05), m_steel, false, false)

	# ------------------------------------------------------------------
	# 9. EXPANDED EAST STUDENT PLAYGROUND X[-123.5..-117.0], Z[-242.5..-233.5]
	# ------------------------------------------------------------------
	var pg := Node3D.new()
	pg.name = "SchoolStudentPlayground"
	campus.add_child(pg)

	# (9A) Double Swing Set ("Xich du doi") centered at (-120.4, 0, -239.6)
	var sw := Node3D.new()
	sw.position = Vector3(-120.4, 0.0, -239.6)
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

	# (9B) Mini Slide ("Cau truot mini") centered at (-118.6, 0, -235.8)
	var sl := Node3D.new()
	sl.position = Vector3(-118.6, 0.0, -235.8)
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
	for lx: float in [-0.42, 0.42]:
		for lz: float in [-1.10, -0.26]:
			WorldBuilderUtils.add_cylinder(sl, Vector3(lx, 0.96, lz), 0.036, 0.038, 1.92, m_yellow, false, false, 8)
		WorldBuilderUtils.add_box(sl, Vector3(lx, 1.84, -0.68), Vector3(0.05, 0.05, 0.88), m_red, false, false)
		WorldBuilderUtils.add_box(sl, Vector3(lx, 1.56, -0.68), Vector3(0.04, 0.04, 0.88), m_red, false, false)
		var lrail := WorldBuilderUtils.add_cylinder(sl, Vector3(lx * 0.72, 0.64, -1.24), 0.024, 0.024, 1.38, m_roof_b, false, false, 6)
		lrail.rotation.x = 0.22
	WorldBuilderUtils.add_box(sl, Vector3(0.0, 1.26, -0.68), Vector3(0.90, 0.07, 0.90), m_roof_b, false, false)
	for ri: int in range(4):
		var ry_rung := 0.28 + float(ri) * 0.27
		var rz_rung := -1.34 + float(ri) * 0.06
		WorldBuilderUtils.add_box(sl, Vector3(0.0, ry_rung, rz_rung), Vector3(0.62, 0.04, 0.06), m_steel, false, false)
	var chute_ang := atan2(1.04, 1.44)
	var chute := WorldBuilderUtils.add_box(sl, Vector3(0.0, 0.74, 0.44), Vector3(0.58, 0.06, 1.76), m_red, false, false)
	chute.rotation.x = chute_ang
	for sx: float in [-0.31, 0.31]:
		var srail := WorldBuilderUtils.add_box(sl, Vector3(sx, 0.84, 0.44), Vector3(0.055, 0.18, 1.76), m_yellow, false, false)
		srail.rotation.x = chute_ang
	WorldBuilderUtils.add_box(sl, Vector3(0.0, 0.24, 1.18), Vector3(0.60, 0.06, 0.34), m_red, false, false)
	WorldBuilderUtils.add_cylinder(sl, Vector3(0.0, 0.12, 1.24), 0.032, 0.036, 0.24, m_yellow, false, false, 8)

	# (9C) Seesaw ("Bap benh") centered at (-121.6, 0, -235.8), aligned along Z
	var see := Node3D.new()
	see.position = Vector3(-121.6, 0.0, -235.8)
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
	WorldBuilderUtils.add_box(see, Vector3(0.0, 0.04, 0.0), Vector3(0.46, 0.08, 0.46), m_granite, false, false)
	for sx: float in [-0.14, 0.14]:
		WorldBuilderUtils.add_box(see, Vector3(sx, 0.28, 0.0), Vector3(0.055, 0.46, 0.12), m_steel, false, false)
	var piv := WorldBuilderUtils.add_cylinder(see, Vector3(0.0, 0.48, 0.0), 0.040, 0.040, 0.42, m_steel, false, false, 8)
	piv.rotation.z = PI * 0.5
	for bz: float in [-1.18, 1.18]:
		WorldBuilderUtils.add_cylinder(see, Vector3(0.0, 0.11, bz), 0.14, 0.14, 0.22, m_rubber, false, false, 10)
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

	const INV_W := 1.0 / 1024.0
	const INV_H := 1.0 / 512.0
	# Top half UV (0..1, 0..0.5): "TRƯỜNG TIỂU - TRUNG HỌC TRƯỜNG SA" / "TIÊN HỌC LỄ - HẬU HỌC VĂN"
	var uv_gate := Rect2(2.0 * INV_W, 2.0 * INV_H, 1020.0 * INV_W, 252.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(gate_cx, 3.74, fz_south + 0.135)), 7.20, 1.02, uv_gate)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, PI), Vector3(gate_cx, 3.74, fz_south - 0.135)), 7.20, 1.02, uv_gate)
	# Central Hall facade main school plaque above front doorway (world Z = -239.3 + 4.48 = -234.82)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(gate_cx, 4.42, -234.815)), 6.80, 0.98, uv_gate)

	# Bottom-left UV (0..0.5, 0.5..1.0): Emulation Bulletin Board "NGHÌN VIỆC TỐT" at (-148.50, 1.48, -228.30)
	var uv_bul := Rect2(2.0 * INV_W, 258.0 * INV_H, 508.0 * INV_W, 252.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, PI), Vector3(-148.50, 1.48, -228.30 - 0.062)), 2.12, 1.06, uv_bul)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(-148.50, 1.48, -228.30 + 0.062)), 2.12, 1.06, uv_bul)

	# Bottom-right top UV (0.5..1.0, 0.5..0.75): West Wing plaque "KHỐI TIỂU HỌC"
	var uv_pri := Rect2(514.0 * INV_W, 258.0 * INV_H, 508.0 * INV_W, 124.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(-153.50, 4.02, -234.92)), 4.20, 0.68, uv_pri)

	# Bottom-right bottom UV (0.5..1.0, 0.75..1.0): East Wing plaque "KHỐI TRUNG HỌC CƠ SỞ"
	var uv_mid := Rect2(514.0 * INV_W, 386.0 * INV_H, 508.0 * INV_W, 124.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(-130.50, 4.02, -234.92)), 4.70, 0.68, uv_mid)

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
	mi.visibility_range_end = 185.0
	mi.visibility_range_end_margin = 16.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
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

	# --- TOP HALF (0..1024, 0..256): MAIN GATE & HALL SIGNBOARD ---
	img.fill_rect(Rect2i(0, 0, W, 256), c_red)
	img.fill_rect(Rect2i(0, 0, W, 14), c_red_deep)
	img.fill_rect(Rect2i(0, 242, W, 14), c_red_deep)
	img.fill_rect(Rect2i(14, 16, W - 28, 6), c_gold)
	img.fill_rect(Rect2i(14, 234, W - 28, 6), c_gold)
	img.fill_rect(Rect2i(14, 16, 6, 224), c_gold)
	img.fill_rect(Rect2i(W - 20, 16, 6, 224), c_gold)
	TruongSaIsland._lm_fill_star5(img, 58.0, 128.0, 25.0, 10.5, c_gold)
	TruongSaIsland._lm_fill_star5(img, 966.0, 128.0, 25.0, 10.5, c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "TRƯỜNG TIỂU - TRUNG HỌC TRƯỜNG SA", 512.0, 62.0, 20.0, 54.0, 5.2, 5.0, c_gold)
	img.fill_rect(Rect2i(180, 142, W - 360, 4), c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "TIÊN HỌC LỄ - HẬU HỌC VĂN", 512.0, 168.0, 17.5, 34.0, 4.6, 3.6, c_cream)

	# --- BOTTOM-LEFT (0..512, 256..512): EMULATION BULLETIN BOARD "NGHÌN VIỆC TỐT" ---
	img.fill_rect(Rect2i(0, 256, 512, 256), c_cream)
	img.fill_rect(Rect2i(0, 256, 512, 8), c_red_deep)
	img.fill_rect(Rect2i(0, 504, 512, 8), c_red_deep)
	img.fill_rect(Rect2i(0, 256, 8, 256), c_red_deep)
	img.fill_rect(Rect2i(504, 256, 8, 256), c_red_deep)
	img.fill_rect(Rect2i(12, 268, 488, 80), c_red)
	img.fill_rect(Rect2i(16, 272, 480, 4), c_gold)
	img.fill_rect(Rect2i(16, 342, 480, 4), c_gold)
	TruongSaIsland._lm_fill_star5(img, 46.0, 308.0, 16.0, 7.0, c_gold)
	TruongSaIsland._lm_fill_star5(img, 466.0, 308.0, 16.0, 7.0, c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "NGHÌN VIỆC TỐT", 256.0, 290.0, 18.0, 38.0, 4.8, 3.8, c_gold)
	img.fill_rect(Rect2i(16, 356, 480, 34), c_green)
	TruongSaIsland._lm_draw_text_centered(img, "THI ĐUA DẠY TỐT - HỌC TỐT", 256.0, 365.0, 10.5, 18.0, 2.8, 2.2, c_cream)
	var card_xs: Array[int] = [20, 182, 344]
	var hdr_cols: Array[Color] = [c_blue, c_red, c_green]
	for ci: int in range(3):
		var cx0: int = card_xs[ci]
		img.fill_rect(Rect2i(cx0, 400, 148, 92), c_paper)
		img.fill_rect(Rect2i(cx0, 400, 148, 16), hdr_cols[ci])
		img.fill_rect(Rect2i(cx0, 400, 148, 2), c_ink)
		img.fill_rect(Rect2i(cx0, 490, 148, 2), c_ink)
		TruongSaIsland._lm_fill_star5(img, float(cx0 + 20), 452.0, 11.0, 5.0, c_gold)
		for row_i: int in range(4):
			var ry_line: int = 432 + row_i * 13
			var rw: int = 96 if (row_i < 3) else 72
			img.fill_rect(Rect2i(cx0 + 40, ry_line, rw, 4), c_ink)

	# --- BOTTOM-RIGHT TOP (512..1024, 256..384): WEST WING PLAQUE "KHỐI TIỂU HỌC" ---
	img.fill_rect(Rect2i(512, 256, 512, 128), c_blue)
	img.fill_rect(Rect2i(520, 264, 496, 4), c_gold)
	img.fill_rect(Rect2i(520, 376, 496, 4), c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "KHỐI TIỂU HỌC", 768.0, 294.0, 22.0, 52.0, 5.5, 4.6, c_gold)

	# --- BOTTOM-RIGHT BOTTOM (512..1024, 384..512): EAST WING PLAQUE "KHỐI TRUNG HỌC CƠ SỞ" ---
	img.fill_rect(Rect2i(512, 384, 512, 128), c_green)
	img.fill_rect(Rect2i(520, 392, 496, 4), c_gold)
	img.fill_rect(Rect2i(520, 500, 496, 4), c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "KHỐI TRUNG HỌC CƠ SỞ", 768.0, 424.0, 17.0, 46.0, 4.2, 4.0, c_gold)

	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ==============================================================================
# V7.9.2: HOSPITAL EXTERIOR EMERGENCY CANOPY (-124.0, 2.40, -160.8)
# White-and-red ambulance portico, wheelchair/stretcher ramp, merged SurfaceTool
# Electric MEDEVAC Cart + Stainless Stretcher (<= 2 DC, cast_shadow = OFF),
# and 2 exterior waiting benches at (-133.5, -163.8) & (-133.5, -172.2)!
# ==============================================================================

func _build_hospital_emergency_canopy_and_benches(med: Node3D, g: float, ry: float) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_wood := WorldBuilderUtils.get_mat("wood_door")

	# Concrete Yard from CW3 into Clinic West main door (X[-138.2..-131.0], Z[-171.0..-154.0]) + Expanded South Emergency Apron (X[-131.0..-118.0], Z[-163.0..-154.0]) at Y = 2.480m (0 overlap!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -138.2, -131.0, -171.0, -154.0, ry, 0.10, m_conc, g, 0.35, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -131.0, -118.0, -163.0, -154.0, ry, 0.10, m_conc, g, 0.35, 10)

	# White-and-Red Emergency Ambulance Portico centered at world (-124.0, g, -160.8) = med local (0.0, 0.0, +7.2)
	var port := Node3D.new()
	port.name = "HospitalEmergencyCanopy"
	port.position = Vector3(0.0, 0.0, 7.2)
	med.add_child(port)

	# South Emergency Double Glass Entrance Door on MedicalClinic South wall (local z = -2.2 -> world Z = -163.0)
	WorldBuilderUtils.add_framed_doorway(med, Vector3(-1.6, 0.0, 5.0), 0.0, 2.0, 2.42, true, "glass", false, false)

	# 4 White Square Columns with Granite Plinths & Crimson Safety Collars (clear headroom 3.15m!)
	for cx: float in [-4.6, 4.6]:
		for cz: float in [-1.95, 1.95]:
			var add_col := (cz > 0.0)
			WorldBuilderUtils.add_box(port, Vector3(cx, 0.24, cz), Vector3(0.42, 0.48, 0.42), m_granite, add_col, false)
			WorldBuilderUtils.add_box(port, Vector3(cx, 0.54, cz), Vector3(0.36, 0.14, 0.36), m_red, false, false)
			WorldBuilderUtils.add_box(port, Vector3(cx, 1.88, cz), Vector3(0.30, 2.58, 0.30), m_white, add_col, false)
	# Overhead white canopy slab + bold crimson emergency fascia band + 3D red cross + emissive soffit strip (0 lights!)
	WorldBuilderUtils.add_box(port, Vector3(0.0, 3.30, 0.0), Vector3(10.2, 0.34, 4.60), m_white, false, true)
	WorldBuilderUtils.add_box(port, Vector3(0.0, 3.30, 2.32), Vector3(10.28, 0.22, 0.06), m_red, false, false)
	WorldBuilderUtils.add_box(port, Vector3(0.0, 3.30, -2.32), Vector3(10.28, 0.22, 0.06), m_red, false, false)
	WorldBuilderUtils.add_box(port, Vector3(-5.12, 3.30, 0.0), Vector3(0.06, 0.22, 4.64), m_red, false, false)
	WorldBuilderUtils.add_box(port, Vector3( 5.12, 3.30, 0.0), Vector3(0.06, 0.22, 4.64), m_red, false, false)
	WorldBuilderUtils.add_box(port, Vector3(0.0, 3.11, 0.0), Vector3(7.6, 0.04, 0.22), _west_complex_glow_mat, false, false)
	# Crisp 3D red cross flanking South fascia left & right + bold crimson signboard:
	# "BỆNH VIỆN QUÂN DÂN Y TRƯỜNG SA · CẤP CỨU 24/7" (white text, subtle nocturnal emissive, 0 dynamic lights!)
	WorldBuilderUtils.add_box(port, Vector3(0.0, 3.74, 2.30), Vector3(7.10, 0.94, 0.12), m_red, false, false)
	for rx_c: float in [-4.30, 4.30]:
		WorldBuilderUtils.add_box(port, Vector3(rx_c, 3.74, 2.26), Vector3(0.56, 0.18, 0.08), m_red, false, false)
		WorldBuilderUtils.add_box(port, Vector3(rx_c, 3.74, 2.26), Vector3(0.18, 0.56, 0.08), m_red, false, false)
	_build_hospital_canopy_signboard(port)
	# Reuse crisp "BỆNH VIỆN QUÂN DÂN Y TRƯỜNG SA · CẤP CỨU 24/7" texture on West main entrance signboard (+0 VRAM!)
	if _hospital_canopy_sign_mat != null:
		var west_qm := QuadMesh.new()
		west_qm.size = Vector2(5.20, 0.98)
		west_qm.material = _hospital_canopy_sign_mat
		var west_mi := MeshInstance3D.new()
		west_mi.name = "HospitalWestEntranceSignboard"
		west_mi.mesh = west_qm
		west_mi.position = Vector3(-7.10, 3.86, 0.0)
		west_mi.rotation.y = -PI * 0.5
		west_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		west_mi.visibility_range_end = 190.0
		west_mi.visibility_range_end_margin = 16.0
		west_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		west_mi.set_meta("no_batch", true)
		med.add_child(west_mi)

	# Compact Wheelchair & Stretcher Accessibility Ramp hugging Clinic South wall (Z_local 5.00..6.02 -> world Z -163.0..-161.98)
	# Leaves entire center portico bay (-124.0, 2.48, -160.8) 100% unobstructed for Hospital Ambulance 115!
	WorldBuilderUtils.add_ramp(med, Vector3(-4.10, ry - g, 5.51), Vector3(-2.30, 0.14, 5.51), 1.02, m_conc, 0.14)
	WorldBuilderUtils.add_box(med, Vector3(-1.55, 0.07, 5.51), Vector3(1.50, 0.14, 1.02), m_conc, true, false)
	WorldBuilderUtils.add_box(med, Vector3(-3.20, 0.15, 5.99), Vector3(2.00, 0.04, 0.08), m_yellow, false, false)
	# Stainless safety handrail along outer South edge of wheelchair ramp (clears Ambulance North flank Z=-161.88!)
	for px_r: float in [-4.22, -3.26, -2.30, -0.85]:
		WorldBuilderUtils.add_cylinder(med, Vector3(px_r, 0.56, 5.99), 0.024, 0.024, 0.88, m_steel, false, false, 6)
	var rail_top := WorldBuilderUtils.add_cylinder(med, Vector3(-2.535, 0.96, 5.99), 0.024, 0.024, 3.45, m_steel, false, false, 6)
	rail_top.rotation.z = PI * 0.5

	# V11.0.0: Legacy static MEDEVAC cart removed so the Hospital Emergency Canopy apron around Ambulance 115 stays wide open (-2 DC)!

	# 2 Exterior Hospital Waiting Benches at (-133.5, 2.40, -163.8) & (-133.5, 2.40, -172.2)
	# Flanking the West main entrance door (-132.0, -168.0) cleanly (+0 DC via auto-batching + sittable_anchors!)
	var bench_zs: Array[float] = [-163.8, -172.2]
	for bi: int in range(bench_zs.size()):
		var bz := bench_zs[bi]
		var bench_y := ry if (bz >= -171.0 and bz <= -154.0) else g
		var bpos := Vector3(-133.5, bench_y, bz)
		var bh := Node3D.new()
		bh.name = "HospitalWaitingBench_%d" % (bi + 1)
		bh.position = bpos
		bh.rotation.y = -PI * 0.5 # Local +Z faces West (-X) toward Town N-S Avenue!
		add_child(bh)
		for lx: float in [-0.66, 0.66]:
			WorldBuilderUtils.add_box(bh, Vector3(lx, 0.22, 0.02), Vector3(0.14, 0.44, 0.48), m_granite, false, false)
		WorldBuilderUtils.add_box(bh, Vector3(0.0, 0.46, 0.04), Vector3(1.72, 0.07, 0.48), m_wood, false, false)
		var bk := WorldBuilderUtils.add_box(bh, Vector3(0.0, 0.72, -0.20), Vector3(1.70, 0.28, 0.065), m_white, false, false)
		bk.rotation.x = -0.18
		var bb := StaticBody3D.new()
		bb.collision_layer = 1
		bb.collision_mask = 0
		bb.position = Vector3(0.0, 0.43, 0.0)
		var bc := CollisionShape3D.new()
		var bsh := BoxShape3D.new()
		bsh.size = Vector3(1.74, 0.86, 0.56)
		bc.shape = bsh
		bb.add_child(bc)
		bh.add_child(bb)
		# Register sittable_anchor (facing West -X -> sit_yaw = +PI * 0.5)
		var seat_world := bpos + Vector3(-0.08, 0.0, 0.0)
		var mk := Marker3D.new()
		mk.name = "HospitalBenchSeat_%d" % (bi + 1)
		mk.position = Vector3(0.0, 0.0, 0.08)
		mk.rotation.y = PI
		mk.add_to_group("sittable_anchors")
		mk.set_meta("seat_pos", seat_world)
		mk.set_meta("yaw", PI * 0.5)
		mk.set_meta("seat_height", 0.49)
		mk.set_meta("seat_type", "stone_bench")
		mk.set_meta("seat_name", "Ghế Chờ Bệnh Viện Quân Dân Y")
		bh.add_child(mk)
		_canteen_sittable_anchors.append(mk)


func _build_hospital_canopy_signboard(port: Node3D) -> void:
	_hospital_canopy_sign_tex = _generate_hospital_canopy_sign_tex()
	_hospital_canopy_sign_mat = StandardMaterial3D.new()
	_hospital_canopy_sign_mat.albedo_color = Color(0.98, 0.98, 0.98)
	_hospital_canopy_sign_mat.albedo_texture = _hospital_canopy_sign_tex
	_hospital_canopy_sign_mat.roughness = 0.58
	_hospital_canopy_sign_mat.metallic = 0.0
	_hospital_canopy_sign_mat.metallic_specular = 0.18
	_hospital_canopy_sign_mat.emission_enabled = true
	_hospital_canopy_sign_mat.emission = Color(1.0, 0.96, 0.94)
	_hospital_canopy_sign_mat.emission_texture = _hospital_canopy_sign_tex
	_hospital_canopy_sign_mat.emission_energy_multiplier = 0.12
	_hospital_canopy_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var qm := QuadMesh.new()
	qm.size = Vector2(6.92, 0.84)
	qm.material = _hospital_canopy_sign_mat
	var mi := MeshInstance3D.new()
	mi.name = "HospitalEmergencySignboard"
	mi.mesh = qm
	mi.position = Vector3(0.0, 3.74, 2.37)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 190.0
	mi.visibility_range_end_margin = 16.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	port.add_child(mi)


static func _generate_hospital_canopy_sign_tex() -> ImageTexture:
	const W := 1024
	const H := 192
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var c_red := Color(0.76, 0.08, 0.09, 1.0)
	var c_red_dk := Color(0.56, 0.05, 0.06, 1.0)
	var c_white := Color(0.99, 0.99, 1.0, 1.0)
	var c_cream := Color(0.98, 0.94, 0.80, 1.0)

	img.fill(c_red)
	img.fill_rect(Rect2i(0, 0, W, 10), c_red_dk)
	img.fill_rect(Rect2i(0, H - 10, W, 10), c_red_dk)
	img.fill_rect(Rect2i(10, 10, W - 20, 4), c_white)
	img.fill_rect(Rect2i(10, H - 14, W - 20, 4), c_white)
	img.fill_rect(Rect2i(10, 10, 4, H - 20), c_white)
	img.fill_rect(Rect2i(W - 14, 10, 4, H - 20), c_white)

	_draw_hospital_sign_text_centered(
		img, "BỆNH VIỆN QUÂN DÂN Y TRƯỜNG SA · CẤP CỨU 24/7",
		512.0, 38.0, 16.2, 54.0, 3.6, 4.6, c_white
	)
	img.fill_rect(Rect2i(136, 114, W - 272, 3), c_cream)
	_draw_hospital_sign_text_centered(
		img, "TRỰC CẤP CỨU 115 · HỖ TRỢ Y TẾ QUÂN DÂN & NGƯ DÂN",
		512.0, 130.0, 11.4, 30.0, 2.8, 3.0, c_cream
	)

	img.resize(W >> 1, H >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _draw_hospital_sign_text_centered(
	img: Image,
	text: String,
	center_x: float,
	start_y: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	# Delegate standard Vietnamese letters & digits (0,1,3,4,5,8,/) to TruongSaIsland,
	# then draw crisp strokes for digits 2, 6, 7, 9 which TruongSaIsland._lm_draw_glyph_strokes omits!
	TruongSaIsland._lm_draw_text_centered(img, text, center_x, start_y, char_w, char_h, gap, stroke_w, col)
	var tw := TruongSaIsland._lm_measure_text_width(text, char_w, gap)
	var cx := center_x - tw * 0.5
	var ht := stroke_w * 0.5
	for i: int in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.56
			continue
		var info := TruongSaIsland._lm_decompose_vn_char(ch)
		var base_ch: String = str(info[0])
		var w := char_w * TruongSaIsland._lm_char_width_scale(base_ch)
		var extra_segs: Array[Array] = []
		match base_ch:
			"2":
				extra_segs = [
					[0.08, 0.22, 0.26, 0.0], [0.26, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.16],
					[0.96, 0.16, 0.96, 0.36], [0.96, 0.36, 0.06, 1.0], [0.06, 1.0, 0.98, 1.0],
				]
			"6":
				extra_segs = [
					[0.86, 0.08, 0.66, 0.0], [0.66, 0.0, 0.24, 0.0], [0.24, 0.0, 0.04, 0.24],
					[0.04, 0.24, 0.04, 0.80], [0.04, 0.80, 0.24, 1.0], [0.24, 1.0, 0.76, 1.0],
					[0.76, 1.0, 0.96, 0.82], [0.96, 0.82, 0.96, 0.62], [0.96, 0.62, 0.76, 0.48],
					[0.76, 0.48, 0.04, 0.48],
				]
			"7":
				extra_segs = [
					[0.04, 0.0, 0.98, 0.0], [0.98, 0.0, 0.36, 1.0],
				]
			"9":
				extra_segs = [
					[0.96, 0.52, 0.24, 0.52], [0.24, 0.52, 0.04, 0.36], [0.04, 0.36, 0.04, 0.18],
					[0.04, 0.18, 0.24, 0.0], [0.24, 0.0, 0.76, 0.0], [0.76, 0.0, 0.96, 0.18],
					[0.96, 0.18, 0.96, 0.78], [0.96, 0.78, 0.76, 1.0], [0.76, 1.0, 0.28, 1.0],
					[0.28, 1.0, 0.10, 0.90],
				]
		for sg: Array in extra_segs:
			TruongSaIsland._lm_thick_line(
				img,
				cx + float(sg[0]) * w, start_y + float(sg[1]) * char_h,
				cx + float(sg[2]) * w, start_y + float(sg[3]) * char_h,
				ht, col
			)
		cx += w + gap


func _build_medevac_cart_and_stretcher(ry: float) -> void:
	# 1 merged vertex-colored SurfaceTool mesh (Electric MEDEVAC Cart + Stainless Stretcher) = 1 DC
	# + 1 compact emissive lightbar mesh = 2 DC total (strictly <= 2 DC, cast_shadow = OFF, 0 dynamic lights!)
	# Relocated cleanly to SW corner (-131.5, ry, -157.4) so the entire center Emergency Canopy bay
	# (-124.0, 2.48, -160.8) stays 100% open for the autonomous Hospital Ambulance 115!
	var holder := Node3D.new()
	holder.name = "HospitalMedevacVehicles"
	holder.position = Vector3(-131.5, ry, -157.4)
	holder.set_meta("no_batch", true)
	add_child(holder)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.92, 0.93, 0.94)
	var c_red := Color(0.80, 0.14, 0.13)
	var c_tire := Color(0.13, 0.14, 0.16)
	var c_rim := Color(0.76, 0.79, 0.83)
	var c_glass := Color(0.24, 0.42, 0.56)
	var c_seat := Color(0.22, 0.28, 0.34)
	var c_inox := Color(0.78, 0.82, 0.86)
	var c_matt := Color(0.16, 0.56, 0.62)
	var c_pillow := Color(0.95, 0.96, 0.97)

	# --- (A) Electric MEDEVAC Cart parked neatly at local (-0.35, 0.0, +0.55) -> world (-131.85, 2.48, -156.85), facing West (-X) ---
	# Clears SW canopy column (-128.6, -158.85), waiting bench (-133.5, -163.8) & ambulance lane (Z=-160.8)!
	var cx := -0.35
	var cz := 0.55
	# Chassis deck, front cowling, red ambulance side stripes & rear patient stretcher flatbed
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx, 0.34, cz)), Vector3(2.70, 0.24, 1.24), c_white)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx - 0.98, 0.68, cz)), Vector3(0.74, 0.46, 1.20), c_white)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx - 0.98, 0.68, cz + 0.61)), Vector3(0.68, 0.14, 0.02), c_red)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx - 0.98, 0.68, cz - 0.61)), Vector3(0.68, 0.14, 0.02), c_red)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx + 0.42, 0.52, cz)), Vector3(1.76, 0.14, 1.18), c_inox)
	# Red cross emblem on left & right side skirts
	for s_side: float in [-1.0, 1.0]:
		var sz_c := cz + s_side * 0.635
		_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx + 0.40, 0.36, sz_c)), Vector3(0.42, 0.12, 0.02), c_red)
		_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx + 0.40, 0.36, sz_c)), Vector3(0.12, 0.22, 0.02), c_red)
	# 4 rubber tires + silver rims
	for wx: float in [cx - 0.88, cx + 0.88]:
		for wz: float in [cz - 0.64, cz + 0.64]:
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(wx, 0.22, wz)), Vector3(0.44, 0.44, 0.16), c_tire)
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(wx, 0.22, wz)), Vector3(0.24, 0.24, 0.18), c_rim)
	# Driver seat, steering column, angled front windshield & 4 canopy pillars + white canopy roof
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx - 0.48, 0.64, cz)), Vector3(0.44, 0.14, 0.96), c_seat)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx - 0.28, 0.86, cz)), Vector3(0.12, 0.42, 0.96), c_seat)
	_st_box_xf(st, Transform3D(Basis(Vector3.UP, 0.0) * Basis(Vector3.FORWARD, -0.25), Vector3(cx - 0.92, 1.24, cz)), Vector3(0.05, 0.72, 1.08), c_glass)
	for px: float in [cx - 0.88, cx + 1.24]:
		for pz: float in [cz - 0.56, cz + 0.56]:
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(px, 1.20, pz)), Vector3(0.06, 1.48, 0.06), c_white)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx + 0.18, 1.94, cz)), Vector3(2.38, 0.09, 1.26), c_white)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx + 0.18, 1.96, cz + 0.635)), Vector3(2.36, 0.06, 0.02), c_red)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx + 0.18, 1.96, cz - 0.635)), Vector3(2.36, 0.06, 0.02), c_red)
	# Onboard patient stretcher pad on cart rear bed
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx + 0.45, 0.66, cz)), Vector3(1.62, 0.14, 0.72), c_matt)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(cx - 0.18, 0.75, cz)), Vector3(0.28, 0.08, 0.54), c_pillow)

	# --- (B) Stainless Wheeled Stretcher parked neatly beside cart at local (-3.05, 0.0, +0.55) -> world (-134.55, 2.48, -156.85) ---
	var sx := -3.05
	var sz := 0.55
	# Tubular stainless X-frame legs, lower tray & 4 caster wheels
	for lx: float in [sx - 0.76, sx + 0.76]:
		for lz: float in [sz - 0.28, sz + 0.28]:
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(lx, 0.38, lz)), Vector3(0.045, 0.68, 0.045), c_inox)
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(lx, 0.06, lz)), Vector3(0.12, 0.12, 0.05), c_tire)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.26, sz)), Vector3(1.52, 0.04, 0.56), c_inox)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.72, sz)), Vector3(1.94, 0.06, 0.68), c_inox)
	# Cushioned medical mattress, white pillow, stainless side safety guardrails & IV stand pole
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.80, sz)), Vector3(1.86, 0.11, 0.62), c_matt)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx + 0.70, 0.88, sz)), Vector3(0.32, 0.08, 0.48), c_pillow)
	for gz: float in [sz - 0.34, sz + 0.34]:
		_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx, 0.94, gz)), Vector3(1.24, 0.035, 0.035), c_inox)
		for gx: float in [sx - 0.52, sx + 0.52]:
			_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(gx, 0.83, gz)), Vector3(0.03, 0.22, 0.03), c_inox)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(sx + 0.88, 1.32, sz - 0.30)), Vector3(0.03, 1.24, 0.03), c_inox)

	var vmat := StandardMaterial3D.new()
	vmat.vertex_color_use_as_albedo = true
	vmat.albedo_color = Color.WHITE
	vmat.roughness = 0.62
	vmat.metallic = 0.18
	vmat.metallic_specular = 0.26
	var mesh := st.commit()
	mesh.surface_set_material(0, vmat)
	var mi := MeshInstance3D.new()
	mi.name = "MedevacCartAndStretcherMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 130.0
	holder.add_child(mi)

	# Compact emissive emergency roof lightbar on MEDEVAC cart (DC #2, 0 dynamic lights!)
	var st_lb := SurfaceTool.new()
	st_lb.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box_xf(st_lb, Transform3D(Basis.IDENTITY, Vector3(cx - 0.56, 2.04, cz - 0.22)), Vector3(0.18, 0.10, 0.36), Color(0.95, 0.16, 0.14))
	_st_box_xf(st_lb, Transform3D(Basis.IDENTITY, Vector3(cx - 0.56, 2.04, cz + 0.22)), Vector3(0.18, 0.10, 0.36), Color(0.14, 0.48, 0.98))
	var lb_mat := StandardMaterial3D.new()
	lb_mat.vertex_color_use_as_albedo = true
	lb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lb_mesh := st_lb.commit()
	lb_mesh.surface_set_material(0, lb_mat)
	var lb_mi := MeshInstance3D.new()
	lb_mi.name = "MedevacCartLightbarMesh"
	lb_mi.mesh = lb_mesh
	lb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lb_mi.visibility_range_end = 130.0
	holder.add_child(lb_mi)

	# Compact StaticBody3D colliders for MEDEVAC Cart & Wheeled Stretcher
	var col_body := StaticBody3D.new()
	col_body.name = "MedevacVehiclesCollider"
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	var c1 := CollisionShape3D.new()
	var sh1 := BoxShape3D.new()
	sh1.size = Vector3(2.80, 1.98, 1.32)
	c1.shape = sh1
	c1.position = Vector3(cx, 0.99, cz)
	col_body.add_child(c1)
	var c2 := CollisionShape3D.new()
	var sh2 := BoxShape3D.new()
	sh2.size = Vector3(2.00, 0.94, 0.74)
	c2.shape = sh2
	c2.position = Vector3(sx, 0.47, sz)
	col_body.add_child(c2)
	holder.add_child(col_body)


# ==============================================================================
# V7.9.2: WEST TOWN COMMUNITY COMPLEX (X[-253..-209], Z[-230..-189], Y = 2.52)
# 1. Cultural Hall (#17) at (-219.0, 2.52, -222.0), 18x6.4x12m, South door (-219.0, 2.52, -215.2)
# 2. Relocated Volleyball Court at (-240.0, 2.52, -203.0), X[-252..-228], Z[-211..-195],
#    SW camera (-251.5, 6.8, -195.5) 100% unobstructed, 0 dynamic lights!
# 3. Open-Air Military-Civilian Canteen at (-218.5, 2.52, -198.0), X[-225.5..-211.5], Z[-203.5..-192.5]:
#    ZERO enclosing walls, ~6 DC, 4 table-chair sets facing Volleyball Court + 6 sittable_anchors!
# ==============================================================================

func _build_west_town_community_complex(py: float) -> void:
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof_r := WorldBuilderUtils.get_mat("roof_red")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_wood := WorldBuilderUtils.get_mat("wood_door")
	var m_tile := WorldBuilderUtils.get_mat("tile_floor_vn")

	# ------------------------------------------------------------------
	# 1. CULTURAL HALL & LIBRARY (#17): Center (-219.0, 2.52, -222.0), 18 x 6.4 x 12m
	#    Main facade & formal double entrance facing South (+Z) onto shared plaza!
	#    door_pos = (-219.0, 2.52, -215.2), return_pos = (-219.0, 2.65, -212.6), return_yaw = PI
	# ------------------------------------------------------------------
	var cul := Node3D.new()
	cul.name = "CulturalHallLibrary"
	cul.position = Vector3(-219.0, py, -222.0)
	add_child(cul)
	WorldBuilderUtils.add_box(cul, Vector3(0.0, 3.2, 0.0), Vector3(18.0, 6.4, 12.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(cul, 18.0, 6.4, 12.0, m_white, 0.56, 3.25)
	WorldBuilderUtils.add_hip_roof(cul, Vector3(0.0, 6.4, 0.0), 18.0, 12.0, 2.85, m_roof_r, 1.05, true)
	# Formal South double entrance + classical flanking portico pilasters (wall at z=+6.0 -> door z=+6.8 = -215.2!)
	WorldBuilderUtils.add_framed_doorway(cul, Vector3(0.0, 0.0, 6.0), 0.0, 2.80, 2.85, true, "wood", true, true, 0.50)
	for px_c: float in [-2.15, 2.15]:
		WorldBuilderUtils.add_box(cul, Vector3(px_c, 2.18, 6.08), Vector3(0.38, 4.16, 0.22), m_white, false, false)
		WorldBuilderUtils.add_box(cul, Vector3(px_c, 4.34, 6.08), Vector3(0.48, 0.16, 0.28), m_gold, false, false)
	# Gold backing bezel for "NHÀ VĂN HÓA - THƯ VIỆN QUÂN DÂN TRƯỜNG SA" (flush on wall z=6.00, +4cm clear above pilaster capitals Y=4.42!)
	WorldBuilderUtils.add_box(cul, Vector3(0.0, 5.15, 6.04), Vector3(9.40, 1.38, 0.08), m_gold, false, false)
	# Recessed shuttered windows on all 4 facades
	for wx: float in [-6.4, -3.6, 3.6, 6.4]:
		WorldBuilderUtils.add_recessed_window(cul, Vector3(wx, 2.70,  6.0), 0.0, 1.75, 1.65, true, false)
	for wx: float in [-6.0, -2.0, 2.0, 6.0]:
		WorldBuilderUtils.add_recessed_window(cul, Vector3(wx, 2.70, -6.0), PI,  1.80, 1.65, true, false)
	for wz: float in [-3.4, 3.4]:
		WorldBuilderUtils.add_recessed_window(cul, Vector3( 9.0, 2.70, wz),  PI * 0.5, 1.75, 1.65, true, false)
		WorldBuilderUtils.add_recessed_window(cul, Vector3(-9.0, 2.70, wz), -PI * 0.5, 1.75, 1.65, true, false)
	WorldBuilderUtils.add_box(cul, Vector3(-5.8, 7.05, -3.2), Vector3(2.4, 1.4, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(cul, Vector3(-5.8, 7.75, -3.2), 0.0, 0.85)
	WorldBuilderUtils.add_ac_unit(cul, Vector3( 0.0, 1.8, -6.0), PI)
	WorldBuilderUtils.add_ac_unit(cul, Vector3(-9.0, 2.6,  0.0), -PI * 0.5)
	occluder_boxes.append(AABB(Vector3(-227.5, py, -227.5), Vector3(17.0, 6.2, 11.0)))

	# ------------------------------------------------------------------
	# 2. RELOCATED VOLLEYBALL COURT AT (-240.0, 2.52, -203.0), X[-252..-228], Z[-211..-195]
	#    Full 18x9m markings, net + poles, 2 North wooden bleachers, 4 emissive floodlight poles
	#    (0 dynamic lights!), keeping SW camera (-251.5, 6.8, -195.5) 100% unobstructed!
	# ------------------------------------------------------------------
	var vb := Node3D.new()
	vb.name = "VolleyballCourt"
	vb.position = Vector3(-240.0, py, -203.0)
	add_child(vb)

	# Flush granite border coping framing the 24m x 16m sports court on the shared complex plaza
	WorldBuilderUtils.add_box(vb, Vector3(-11.91, 0.006, 0.0), Vector3(0.18, 0.012, 16.0), m_granite, false, false)
	WorldBuilderUtils.add_box(vb, Vector3( 11.91, 0.006, 0.0), Vector3(0.18, 0.012, 16.0), m_granite, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0.0, 0.006,  7.91), Vector3(23.64, 0.012, 0.18), m_granite, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0.0, 0.006, -7.91), Vector3(23.64, 0.012, 0.18), m_granite, false, false)

	# Blue playing court surface (18.4m x 9.6m, top +0.026m -> strictly below ball shadow +0.058m & target ring!)
	WorldBuilderUtils.add_box(vb, Vector3(0.0, 0.013, 0.0), Vector3(18.4, 0.026, 9.6), WorldBuilderUtils.get_mat("court_blue"), false, false)
	# Crisp FIVB 18m x 9m white markings (sidelines, endlines, centerline & 3m attack lines)
	WorldBuilderUtils.add_box(vb, Vector3(0.0, 0.031,  4.50), Vector3(18.12, 0.010, 0.12), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0.0, 0.031, -4.50), Vector3(18.12, 0.010, 0.12), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(-9.00, 0.031, 0.0), Vector3(0.12, 0.010, 9.12), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3( 9.00, 0.031, 0.0), Vector3(0.12, 0.010, 9.12), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3( 0.00, 0.031, 0.0), Vector3(0.10, 0.010, 9.00), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(-3.00, 0.031, 0.0), Vector3(0.09, 0.010, 9.00), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3( 3.00, 0.031, 0.0), Vector3(0.09, 0.010, 9.00), m_white, false, false)

	# Steel net posts + base collars + fiberglass red-white antennas + translucent woven net
	for post_z: float in [-4.85, 4.85]:
		WorldBuilderUtils.add_box(vb, Vector3(0.0, 0.04, post_z), Vector3(0.28, 0.08, 0.28), m_white, false, false)
		WorldBuilderUtils.add_box(vb, Vector3(0.0, 1.25, post_z), Vector3(0.14, 2.50, 0.14), m_steel, true, false)
		WorldBuilderUtils.add_box(vb, Vector3(0.0, 2.53, post_z), Vector3(0.18, 0.06, 0.18), m_gold, false, false)
	for ant_z: float in [-4.50, 4.50]:
		WorldBuilderUtils.add_box(vb, Vector3(0.0, 2.65, ant_z), Vector3(0.028, 0.40, 0.028), m_red, false, false)
		WorldBuilderUtils.add_box(vb, Vector3(0.0, 3.02, ant_z), Vector3(0.028, 0.34, 0.028), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0.0, 2.45, 0.0), Vector3(0.055, 0.08, 9.62), m_white, false, false)
	WorldBuilderUtils.add_box(vb, Vector3(0.0, 1.54, 0.0), Vector3(0.045, 0.05, 9.62), m_white, false, false)

	var net_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	net_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for py_n: int in range(64):
		for px_n: int in range(64):
			var on_line := (px_n % 16 < 2) or (py_n % 16 < 2)
			if on_line:
				net_img.set_pixel(px_n, py_n, Color(0.95, 0.97, 0.99, 0.72))
			else:
				net_img.set_pixel(px_n, py_n, Color(0.92, 0.95, 0.98, 0.05))
	net_img.generate_mipmaps()
	_volleyball_net_tex = ImageTexture.create_from_image(net_img)
	var net_mat := StandardMaterial3D.new()
	net_mat.albedo_texture = _volleyball_net_tex
	net_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	net_mat.roughness = 0.85
	net_mat.uv1_scale = Vector3(16.0, 2.0, 1.0)
	var net_quad := QuadMesh.new()
	net_quad.size = Vector2(9.58, 0.88)
	net_quad.material = net_mat
	var net_mi := MeshInstance3D.new()
	net_mi.name = "VolleyballWovenNet"
	net_mi.set_meta("no_batch", true)
	net_mi.mesh = net_quad
	net_mi.position = Vector3(0.0, 1.995, 0.0)
	net_mi.rotation.y = PI * 0.5
	net_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vb.add_child(net_mi)

	# 2 Wooden/Steel Spectator Bleachers along North edge (local z = -6.60 -> world Z = -209.60)
	for b_side: float in [-1.0, 1.0]:
		var bx := b_side * 6.0 # World X = -246.0 (West) & -234.0 (East)
		var bl := Node3D.new()
		bl.name = "VolleyballBleacher_%s" % ("West" if b_side < 0.0 else "East")
		bl.position = Vector3(bx, 0.0, -6.60)
		vb.add_child(bl)
		var bl_body := StaticBody3D.new()
		bl_body.collision_layer = 1
		bl_body.collision_mask = 0
		bl_body.position = Vector3(0.0, 0.60, 0.0)
		var bl_col := CollisionShape3D.new()
		var bl_sh := BoxShape3D.new()
		bl_sh.size = Vector3(4.80, 1.20, 0.90)
		bl_col.shape = bl_sh
		bl_body.add_child(bl_col)
		bl.add_child(bl_body)
		WorldBuilderUtils.add_box(bl, Vector3(0.0, 0.44,  0.28), Vector3(4.80, 0.06, 0.34), m_wood, false, false)
		WorldBuilderUtils.add_box(bl, Vector3(0.0, 0.42, -0.02), Vector3(4.80, 0.05, 0.22), m_wood, false, false)
		WorldBuilderUtils.add_box(bl, Vector3(0.0, 0.82, -0.22), Vector3(4.80, 0.06, 0.34), m_wood, false, false)
		WorldBuilderUtils.add_box(bl, Vector3(0.0, 1.16, -0.41), Vector3(4.80, 0.14, 0.05), m_wood, false, false)
		for fx: float in [-1.95, 0.0, 1.95]:
			WorldBuilderUtils.add_box(bl, Vector3(fx, 0.03, 0.0), Vector3(0.08, 0.06, 0.88), m_steel, false, false)
			WorldBuilderUtils.add_box(bl, Vector3(fx, 0.22,  0.34), Vector3(0.08, 0.40, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(bl, Vector3(fx, 0.41, -0.04), Vector3(0.08, 0.78, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(bl, Vector3(fx, 0.60, -0.39), Vector3(0.08, 1.18, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(bl, Vector3(fx, 0.40,  0.14), Vector3(0.06, 0.06, 0.44), m_steel, false, false)
			WorldBuilderUtils.add_box(bl, Vector3(fx, 0.78, -0.21), Vector3(0.06, 0.06, 0.40), m_steel, false, false)

	# 4 Court Floodlight Poles at outer corners (+/-11.95, +/-7.95) -> SW pole (-251.95, -195.05) strictly BEHIND
	# broadcast camera (-251.5, 6.8, -195.5)! Uses night-synced emissive material only (0 dynamic lights!).
	for p_sx: float in [-1.0, 1.0]:
		for p_sz: float in [-1.0, 1.0]:
			var pole := Node3D.new()
			pole.position = Vector3(p_sx * 11.95, 0.0, p_sz * 7.95)
			pole.rotation.y = atan2(-p_sx * 11.95, -p_sz * 7.95)
			vb.add_child(pole)
			WorldBuilderUtils.add_box(pole, Vector3(0.0, 0.22, 0.0), Vector3(0.34, 0.44, 0.34), m_granite, true, false)
			WorldBuilderUtils.add_cylinder(pole, Vector3(0.0, 3.60, 0.0), 0.065, 0.105, 6.80, m_steel, false, false, 8)
			WorldBuilderUtils.add_box(pole, Vector3(0.0, 6.95, 0.14), Vector3(1.16, 0.08, 0.12), m_steel, false, false)
			for lx_h: float in [-0.36, 0.36]:
				var lamp_box := WorldBuilderUtils.add_box(pole, Vector3(lx_h, 6.84, 0.26), Vector3(0.42, 0.22, 0.14), m_steel, false, false)
				lamp_box.rotation.x = 0.48
				var led_face := WorldBuilderUtils.add_box(pole, Vector3(lx_h, 6.81, 0.33), Vector3(0.36, 0.16, 0.03), _west_complex_glow_mat, false, false)
				led_face.rotation.x = 0.48

	# ------------------------------------------------------------------
	# 3. OPEN-AIR MILITARY-CIVILIAN CANTEEN (MARKET STYLE, 0 ENCLOSING WALLS, ~6 DC)
	#    Center (-218.5, 2.52, -198.0), footprint X[-225.5..-211.5], Z[-203.5..-192.5]
	# ------------------------------------------------------------------
	var can_center := Vector3(-218.5, py, -198.0)
	var can := Node3D.new()
	can.name = "OpenAirCanteen"
	can.position = can_center
	add_child(can)

	# Tiled platform Y = 2.52 (+8mm flush accent tile on shared plaza, auto-batched into FishingLockAndTown!)
	WorldBuilderUtils.add_box(can, Vector3(0.0, 0.008, 0.0), Vector3(14.0, 0.016, 11.0), m_tile, false, false)
	WorldBuilderUtils.add_box(can, Vector3(0.0, 0.010, -5.42), Vector3(14.12, 0.020, 0.16), m_granite, false, false)
	WorldBuilderUtils.add_box(can, Vector3(0.0, 0.010,  5.42), Vector3(14.12, 0.020, 0.16), m_granite, false, false)
	WorldBuilderUtils.add_box(can, Vector3(-6.92, 0.010, 0.0), Vector3(0.16, 0.020, 10.68), m_granite, false, false)
	WorldBuilderUtils.add_box(can, Vector3( 6.92, 0.010, 0.0), Vector3(0.16, 0.020, 10.68), m_granite, false, false)

	_build_open_air_canteen_structure_and_seating(can, can_center)

	# Shared 1024x512 Signboard Atlas Mesh (1 DC TOTAL for Cultural Hall + Open-Air Canteen + Hospital Emergency!)
	_build_west_complex_signboards_atlas(py)


func _build_open_air_canteen_structure_and_seating(can: Node3D, can_center: Vector3) -> void:
	var vc_mat_frame := StandardMaterial3D.new()
	vc_mat_frame.vertex_color_use_as_albedo = true
	vc_mat_frame.albedo_color = Color.WHITE
	vc_mat_frame.roughness = 0.78
	vc_mat_frame.metallic = 0.12
	vc_mat_frame.metallic_specular = 0.22

	var vc_mat_props := StandardMaterial3D.new()
	vc_mat_props.vertex_color_use_as_albedo = true
	vc_mat_props.albedo_color = Color.WHITE
	vc_mat_props.roughness = 0.74
	vc_mat_props.metallic = 0.05
	vc_mat_props.metallic_specular = 0.20

	# --- (A) 8 Slender Perimeter Columns + Airy Open Roof Trusses (1 DC, ZERO enclosing walls!) ---
	var st_fr := SurfaceTool.new()
	st_fr.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_plinth := Color(0.68, 0.69, 0.67)
	var c_col := Color(0.24, 0.44, 0.50)
	var c_truss := Color(0.36, 0.42, 0.48)
	var c_trim_g := Color(0.90, 0.74, 0.22)
	var c_sign_bg := Color(0.10, 0.34, 0.48)

	var col_body := StaticBody3D.new()
	col_body.name = "CanteenColumnsCollider"
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	can.add_child(col_body)
	var col_sh := BoxShape3D.new()
	col_sh.size = Vector3(0.24, 3.65, 0.24)

	var col_xs: Array[float] = [-6.65, -2.22, 2.22, 6.65]
	for cx: float in col_xs:
		for sz: float in [-5.15, 5.15]:
			_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(cx, 0.22, sz)), Vector3(0.34, 0.44, 0.34), c_plinth)
			_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(cx, 2.02, sz)), Vector3(0.18, 3.30, 0.18), c_col)
			# Decorative diagonal timber-steel eave knee brace
			var brace_z := sz - (0.52 if sz > 0.0 else -0.52)
			var brace_rot := 0.55 if sz > 0.0 else -0.55
			_st_box_xf(st_fr, Transform3D(Basis(Vector3.RIGHT, brace_rot), Vector3(cx, 3.32, brace_z)), Vector3(0.08, 0.08, 0.92), c_truss)
			var cs := CollisionShape3D.new()
			cs.shape = col_sh
			cs.position = Vector3(cx, 1.82, sz)
			col_body.add_child(cs)
		# Open triangular roof truss spanning across Z (-5.15..+5.15) at each column bay
		_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(cx, 3.56, 0.0)), Vector3(0.10, 0.10, 10.30), c_truss)
		var rafter_ang := atan2(1.06, 5.15)
		var rafter_len := Vector2(5.15, 1.06).length()
		_st_box_xf(st_fr, Transform3D(Basis(Vector3.RIGHT, -rafter_ang), Vector3(cx, 4.10, -2.58)), Vector3(0.10, 0.10, rafter_len), c_truss)
		_st_box_xf(st_fr, Transform3D(Basis(Vector3.RIGHT,  rafter_ang), Vector3(cx, 4.10,  2.58)), Vector3(0.10, 0.10, rafter_len), c_truss)
		_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(cx, 4.12, 0.0)), Vector3(0.08, 1.04, 0.08), c_truss)
		for wz_t: float in [-2.55, 2.55]:
			_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(cx, 3.84, wz_t)), Vector3(0.07, 0.52, 0.07), c_truss)

	# Longitudinal eave beams, roof purlins & West/South signboard backing frames
	for pz_b: float in [-5.15, -2.55, 0.0, 2.55, 5.15]:
		var py_b := 4.62 - absf(pz_b) * (1.06 / 5.15)
		_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(0.0, py_b - 0.04, pz_b)), Vector3(13.6, 0.10, 0.10), c_truss)
	# Overhead West eave signboard backing facing Volleyball Court & South eave backing
	_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(-6.72, 3.16, 0.0)), Vector3(0.10, 0.84, 5.20), c_sign_bg)
	_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(-6.72, 3.60, 0.0)), Vector3(0.14, 0.06, 5.28), c_trim_g)
	_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(-6.72, 2.72, 0.0)), Vector3(0.14, 0.06, 5.28), c_trim_g)
	_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.16, 5.22)), Vector3(5.20, 0.84, 0.10), c_sign_bg)
	_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.60, 5.22)), Vector3(5.28, 0.06, 0.14), c_trim_g)
	_st_box_xf(st_fr, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.72, 5.22)), Vector3(5.28, 0.06, 0.14), c_trim_g)

	var fr_mesh := st_fr.commit()
	fr_mesh.surface_set_material(0, vc_mat_frame)
	var fr_mi := MeshInstance3D.new()
	fr_mi.name = "CanteenSteelFrame"
	fr_mi.mesh = fr_mesh
	fr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fr_mi.visibility_range_end = 220.0
	fr_mi.set_meta("no_batch", true)
	can.add_child(fr_mi)

	# --- (B) Airy Pitched Tropical Roof + Ventilated Ridge Cap (1 DC, cast_shadow = ON for shade!) ---
	var st_rf := SurfaceTool.new()
	st_rf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_roof := Color(0.74, 0.25, 0.18)
	var c_roof_rib := Color(0.60, 0.19, 0.14)
	var c_fascia := Color(0.90, 0.90, 0.88)
	var r_ang := atan2(1.12, 5.90)
	var r_len := Vector2(5.90, 1.12).length()
	_st_box_xf(st_rf, Transform3D(Basis(Vector3.RIGHT, -r_ang), Vector3(0.0, 4.18, -2.95)), Vector3(15.0, 0.10, r_len), c_roof)
	_st_box_xf(st_rf, Transform3D(Basis(Vector3.RIGHT,  r_ang), Vector3(0.0, 4.18,  2.95)), Vector3(15.0, 0.10, r_len), c_roof)
	# Standing seam ribs + white eave fascia + raised ventilated ridge louver cap
	for ri: int in range(11):
		var rx := lerpf(-6.8, 6.8, float(ri) / 10.0)
		_st_box_xf(st_rf, Transform3D(Basis(Vector3.RIGHT, -r_ang), Vector3(rx, 4.25, -2.95)), Vector3(0.08, 0.05, r_len - 0.1), c_roof_rib)
		_st_box_xf(st_rf, Transform3D(Basis(Vector3.RIGHT,  r_ang), Vector3(rx, 4.25,  2.95)), Vector3(0.08, 0.05, r_len - 0.1), c_roof_rib)
	_st_box_xf(st_rf, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.60, -5.88)), Vector3(15.08, 0.14, 0.08), c_fascia)
	_st_box_xf(st_rf, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.60,  5.88)), Vector3(15.08, 0.14, 0.08), c_fascia)
	_st_box_xf(st_rf, Transform3D(Basis.IDENTITY, Vector3(0.0, 4.86,  0.00)), Vector3(14.80, 0.12, 1.25), c_roof_rib)
	_st_box_xf(st_rf, Transform3D(Basis.IDENTITY, Vector3(0.0, 4.94,  0.00)), Vector3(14.90, 0.07, 0.24), c_fascia)

	var rf_mesh := st_rf.commit()
	rf_mesh.surface_set_material(0, vc_mat_frame)
	var rf_mi := MeshInstance3D.new()
	rf_mi.name = "CanteenPitchedRoof"
	rf_mi.mesh = rf_mesh
	rf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rf_mi.visibility_range_end = 260.0
	rf_mi.set_meta("no_batch", true)
	can.add_child(rf_mi)

	# --- (C) Warm Evening/Night Emissive LED Strips (4 Roof Beams + Counter Edge) & Festoon String Lights (1 DC, 0 dynamic lights!) ---
	_canteen_led_mat = StandardMaterial3D.new()
	_canteen_led_mat.albedo_color = Color(1.0, 0.94, 0.72)
	_canteen_led_mat.roughness = 0.28
	_canteen_led_mat.metallic_specular = 0.16
	_canteen_led_mat.emission_enabled = true
	_canteen_led_mat.emission = Color(1.0, 0.84, 0.42)
	_canteen_led_mat.emission_energy_multiplier = 2.6

	var st_sl := SurfaceTool.new()
	st_sl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_bulb := Color(1.0, 0.95, 0.74)
	# Warm-yellow emissive festoon string bulbs across all 4 ceiling bays
	for sz_l: float in [-4.5, -1.5, 1.5, 4.5]:
		for bi: int in range(9):
			var u := float(bi) / 8.0
			var bx := lerpf(-6.1, 6.1, u)
			var sag := 0.22 * 4.0 * u * (1.0 - u)
			var by := 3.44 - sag
			_st_box_xf(st_sl, Transform3D(Basis.IDENTITY, Vector3(bx, by, sz_l)), Vector3(0.13, 0.14, 0.13), c_bulb)
	# 4 continuous warm-yellow emissive LED strips mounted cleanly under the 4 roof beams
	for bx_beam: float in col_xs:
		_st_box_xf(st_sl, Transform3D(Basis.IDENTITY, Vector3(bx_beam, 3.49, 0.0)), Vector3(0.08, 0.036, 9.90), c_bulb)
	# Warm-yellow under-counter LED strips tracing both South & West beverage counter edges
	_st_box_xf(st_sl, Transform3D(Basis.IDENTITY, Vector3(4.30, 0.90, -1.53)), Vector3(3.84, 0.032, 0.045), c_bulb)
	_st_box_xf(st_sl, Transform3D(Basis.IDENTITY, Vector3(2.35, 0.90, -3.45)), Vector3(0.045, 0.032, 2.18), c_bulb)

	var sl_mesh := st_sl.commit()
	sl_mesh.surface_set_material(0, _canteen_led_mat)
	var sl_mi := MeshInstance3D.new()
	sl_mi.name = "CanteenEmissiveStringLights"
	sl_mi.mesh = sl_mesh
	sl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sl_mi.visibility_range_end = 160.0
	sl_mi.set_meta("no_batch", true)
	can.add_child(sl_mi)

	# --- (D) NE Corner Beverage Counter (Sugarcane Press, Iced Tea, Tropical Fruit) (1 DC!) ---
	var st_bar := SurfaceTool.new()
	st_bar.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tile_w := Color(0.88, 0.90, 0.91)
	var c_tile_b := Color(0.20, 0.50, 0.66)
	var c_wood_top := Color(0.62, 0.44, 0.25)
	var c_inox := Color(0.76, 0.80, 0.84)
	var c_cane := Color(0.42, 0.64, 0.24)
	var c_thermos := Color(0.80, 0.20, 0.18)
	var c_cup := Color(0.94, 0.95, 0.94)
	var c_melon := Color(0.16, 0.40, 0.18)
	var c_banana := Color(0.94, 0.80, 0.18)
	var c_orange := Color(0.94, 0.54, 0.14)
	var c_coco := Color(0.26, 0.52, 0.20)
	var c_basket := Color(0.74, 0.60, 0.34)

	# L-shaped NE beverage counter: South front bar (x in [+2.4..+6.2], z = -2.0) + West side bar (x = +2.8, z in [-4.5..-2.0])
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(4.30, 0.46, -2.00)), Vector3(3.80, 0.92, 0.86), c_tile_w)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(4.30, 0.78, -1.56)), Vector3(3.76, 0.14, 0.04), c_tile_b)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(4.30, 0.95, -2.00)), Vector3(3.92, 0.07, 0.98), c_wood_top)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(2.82, 0.46, -3.45)), Vector3(0.86, 0.92, 2.15), c_tile_w)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(2.38, 0.78, -3.45)), Vector3(0.04, 0.14, 2.10), c_tile_b)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(2.82, 0.95, -3.45)), Vector3(0.98, 0.07, 2.26), c_wood_top)
	# Rear low prep shelf along North-East edge (x = +5.75, z = -3.6)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(5.80, 0.46, -3.65)), Vector3(0.68, 0.92, 2.20), c_wood_top.darkened(0.14))
	# Stainless Sugarcane Juice Press + tall green sugarcane stalks bundle
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(3.15, 1.22, -2.00)), Vector3(0.50, 0.46, 0.48), c_inox)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(3.15, 1.26, -1.73)), Vector3(0.16, 0.16, 0.06), Color(0.24, 0.28, 0.32))
	for ci: int in range(5):
		var cpos := Vector3(5.90 + float(ci % 2) * 0.07, 0.92, -2.65 - float(ci) * 0.06)
		_st_box_xf(st_bar, Transform3D(Basis(Vector3.FORWARD, 0.08), cpos), Vector3(0.042, 1.80, 0.042), c_cane)
	# Twin Iced-Tea Thermos Pitchers & stacked plastic glasses
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(4.15, 1.18, -2.02)), Vector3(0.26, 0.38, 0.26), c_thermos)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(4.15, 1.39, -2.02)), Vector3(0.28, 0.06, 0.28), c_cup)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(4.55, 1.16, -2.02)), Vector3(0.24, 0.34, 0.24), c_tile_b)
	for gi: int in range(4):
		_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(4.92 + float(gi) * 0.13, 1.07, -1.96)), Vector3(0.075, 0.16, 0.075), c_cup)
	# Tropical fruit display baskets on West wing of counter (watermelons, green coconuts, bananas, oranges)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(2.82, 1.06, -3.00)), Vector3(0.64, 0.14, 0.64), c_basket)
	for wi: int in range(3):
		_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(2.74 + float(wi % 2) * 0.20, 1.22 + (0.14 if wi == 2 else 0.0), -2.92 - float(wi) * 0.10)), Vector3(0.24, 0.22, 0.24), c_melon if wi != 1 else c_coco)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(2.82, 1.06, -3.88)), Vector3(0.64, 0.14, 0.64), c_basket)
	for oi: int in range(4):
		_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(2.70 + float(oi % 2) * 0.20, 1.18, -3.76 - float(int(oi / 2)) * 0.22)), Vector3(0.14, 0.14, 0.14), c_orange if oi % 2 == 0 else c_banana)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(5.48, 1.10, -2.00)), Vector3(0.46, 0.22, 0.44), c_basket)
	_st_box_xf(st_bar, Transform3D(Basis.IDENTITY, Vector3(5.48, 1.26, -2.00)), Vector3(0.32, 0.14, 0.28), c_banana)

	var bar_mesh := st_bar.commit()
	bar_mesh.surface_set_material(0, vc_mat_props)
	var bar_mi := MeshInstance3D.new()
	bar_mi.name = "CanteenBeverageCounter"
	bar_mi.mesh = bar_mesh
	bar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar_mi.visibility_range_end = 115.0
	bar_mi.set_meta("no_batch", true)
	can.add_child(bar_mi)

	# Compact L-collider for NE beverage counter
	var bar_col := StaticBody3D.new()
	bar_col.name = "CanteenCounterCollider"
	bar_col.collision_layer = 1
	bar_col.collision_mask = 0
	var bc1 := CollisionShape3D.new()
	var bsh1 := BoxShape3D.new()
	bsh1.size = Vector3(3.92, 1.00, 0.98)
	bc1.shape = bsh1
	bc1.position = Vector3(4.30, 0.50, -2.00)
	bar_col.add_child(bc1)
	var bc2 := CollisionShape3D.new()
	var bsh2 := BoxShape3D.new()
	bsh2.size = Vector3(0.98, 1.00, 2.26)
	bc2.shape = bsh2
	bc2.position = Vector3(2.82, 0.50, -3.45)
	bar_col.add_child(bc2)
	can.add_child(bar_col)

	# --- (E) 4 Plastic/Wood Table-and-Chair Sets Facing Volleyball Court + 6 sittable_anchors (1 DC!) ---
	var st_tb := SurfaceTool.new()
	st_tb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tbl_top := Color(0.68, 0.50, 0.30)
	var c_tbl_leg := Color(0.26, 0.30, 0.35)
	var c_ch_blue := Color(0.16, 0.48, 0.78)
	var c_ch_red := Color(0.76, 0.22, 0.20)
	var c_ch_teal := Color(0.16, 0.54, 0.50)
	var c_tea_jug := Color(0.22, 0.60, 0.76)

	var tbl_col_body := StaticBody3D.new()
	tbl_col_body.name = "CanteenTablesCollider"
	tbl_col_body.collision_layer = 1
	tbl_col_body.collision_mask = 0
	can.add_child(tbl_col_body)
	var tbl_sh := BoxShape3D.new()
	tbl_sh.size = Vector3(0.88, 0.72, 0.68)

	var anchors_root := Node3D.new()
	anchors_root.name = "CanteenSittableAnchors"
	can.add_child(anchors_root)

	# 4 well-spaced tables overlooking Volleyball Court (West -X):
	# [tx, tz, chair_col, chairs_array: [local_pos, sit_yaw, is_sittable_anchor]]
	var table_sets: Array[Array] = [
		[-4.2, -2.1, c_ch_blue, [
			[Vector3(-3.32, 0.0, -2.10), PI * 0.50, true],  # Anchor #1: East of T1 facing straight West at court!
			[Vector3(-4.20, 0.0, -2.92), PI * 0.70, true],  # Anchor #2: North of T1 angled WSW toward court!
			[Vector3(-4.20, 0.0, -1.28), PI * 0.28, false], # Decorative extra chair
		]],
		[-4.2,  2.2, c_ch_red, [
			[Vector3(-3.32, 0.0,  2.20), PI * 0.50, true],  # Anchor #3: East of T2 facing straight West at court!
			[Vector3(-4.20, 0.0,  3.02), PI * 0.30, true],  # Anchor #4: South of T2 angled WNW toward court!
			[Vector3(-4.20, 0.0,  1.38), PI * 0.72, false], # Decorative extra chair
		]],
		[-0.4,  2.2, c_ch_teal, [
			[Vector3( 0.48, 0.0,  2.20), PI * 0.50, true],  # Anchor #5: East of T3 facing straight West at court!
			[Vector3(-0.40, 0.0,  1.38), PI * 0.68, false],
			[Vector3(-0.40, 0.0,  3.02), PI * 0.32, false],
		]],
		[ 3.4,  2.2, c_ch_blue, [
			[Vector3( 4.28, 0.0,  2.20), PI * 0.50, true],  # Anchor #6: East of T4 facing straight West at court!
			[Vector3( 3.40, 0.0,  1.38), PI * 0.68, false],
			[Vector3( 3.40, 0.0,  3.02), PI * 0.32, false],
		]],
	]

	var anchor_idx := 0
	for ts: Array in table_sets:
		var tx: float = float(ts[0])
		var tz: float = float(ts[1])
		var ch_col: Color = ts[2]
		var chairs: Array = ts[3]

		# Wood-and-steel outdoor café table (0.86m x 0.66m, top Y = 0.72m)
		_st_box_xf(st_tb, Transform3D(Basis.IDENTITY, Vector3(tx, 0.70, tz)), Vector3(0.86, 0.05, 0.66), c_tbl_top)
		for lx: float in [-0.36, 0.36]:
			for lz: float in [-0.26, 0.26]:
				_st_box_xf(st_tb, Transform3D(Basis.IDENTITY, Vector3(tx + lx, 0.34, tz + lz)), Vector3(0.05, 0.68, 0.05), c_tbl_leg)
		# Iced-tea pitcher + 2 refreshing glasses on tabletop
		_st_box_xf(st_tb, Transform3D(Basis.IDENTITY, Vector3(tx - 0.16, 0.84, tz - 0.06)), Vector3(0.14, 0.22, 0.14), c_tea_jug)
		_st_box_xf(st_tb, Transform3D(Basis.IDENTITY, Vector3(tx + 0.16, 0.79, tz + 0.12)), Vector3(0.07, 0.11, 0.07), c_cup)
		_st_box_xf(st_tb, Transform3D(Basis.IDENTITY, Vector3(tx + 0.12, 0.79, tz - 0.14)), Vector3(0.07, 0.11, 0.07), c_cup)

		var tcs := CollisionShape3D.new()
		tcs.shape = tbl_sh
		tcs.position = Vector3(tx, 0.36, tz)
		tbl_col_body.add_child(tcs)

		# 3 molded plastic-back café chairs per table (seat top = 0.44m matching seat_height 0.45!)
		for ch: Array in chairs:
			var cpos: Vector3 = ch[0]
			var syaw: float = float(ch[1])
			var is_anchor: bool = bool(ch[2])
			# Chair mesh faces local -Z (matching character sit_yaw!) -> backrest sits at local +Z!
			var cxf := Transform3D(Basis(Vector3.UP, syaw), cpos)
			_st_box_xf(st_tb, cxf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, 0.0)), Vector3(0.40, 0.04, 0.38), ch_col)
			_st_box_xf(st_tb, cxf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.66, 0.18)), Vector3(0.38, 0.42, 0.04), ch_col.darkened(0.06))
			for clx: float in [-0.16, 0.16]:
				for clz: float in [-0.15, 0.15]:
					_st_box_xf(st_tb, cxf * Transform3D(Basis.IDENTITY, Vector3(clx, 0.21, clz)), Vector3(0.04, 0.42, 0.04), ch_col.darkened(0.12))

			if is_anchor:
				anchor_idx += 1
				var world_seat := can_center + cpos
				var anchor := Marker3D.new()
				anchor.name = "CanteenChairSeat_%02d" % anchor_idx
				anchor.position = cpos
				anchor.rotation.y = syaw
				anchor.add_to_group("sittable_anchors")
				anchor.set_meta("seat_pos", world_seat)
				anchor.set_meta("yaw", syaw)
				anchor.set_meta("seat_height", 0.45)
				anchor.set_meta("seat_type", "canteen_chair")
				anchor.set_meta("seat_name", "Quán Nước Quân Dân · Nhà Văn Hóa")
				anchors_root.add_child(anchor)
				_canteen_sittable_anchors.append(anchor)

	var tb_mesh := st_tb.commit()
	tb_mesh.surface_set_material(0, vc_mat_props)
	var tb_mi := MeshInstance3D.new()
	tb_mi.name = "CanteenTablesAndChairs"
	tb_mi.mesh = tb_mesh
	tb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tb_mi.visibility_range_end = 115.0
	tb_mi.set_meta("no_batch", true)
	can.add_child(tb_mi)


func _build_west_complex_signboards_atlas(py: float) -> void:
	_west_complex_sign_atlas_tex = _generate_west_complex_sign_atlas()

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	const INV_W := 1.0 / 1024.0
	const INV_H := 1.0 / 512.0
	# Top half (0..1024, 0..256): "NHÀ VĂN HÓA - THƯ VIỆN QUÂN DÂN TRƯỜNG SA" on Cultural Hall South facade
	var uv_cul := Rect2(2.0 * INV_W, 2.0 * INV_H, 1020.0 * INV_W, 252.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(-219.0, py + 5.15, -215.905)), 9.20, 1.24, uv_cul)

	# Bottom-left (0..640, 256..512): "QUÁN NƯỚC QUÂN DÂN · NHÀ VĂN HÓA" on Open-Air Canteen West & South eaves
	var uv_can := Rect2(2.0 * INV_W, 258.0 * INV_H, 636.0 * INV_W, 252.0 * INV_H)
	_st_uv_quad_xf(st, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-225.28, py + 3.16, -198.0)), 5.04, 0.78, uv_can)
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(-218.5, py + 3.16, -192.72)), 5.04, 0.78, uv_can)

	# (Hospital Emergency Canopy signboard moved to dedicated high-res emissive red sign in _build_hospital_canopy_signboard!)

	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.94, 0.92)
	smat.albedo_texture = _west_complex_sign_atlas_tex
	smat.roughness = 0.76
	smat.metallic = 0.0
	smat.metallic_specular = 0.20
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mesh := st.commit()
	mesh.surface_set_material(0, smat)
	var mi := MeshInstance3D.new()
	mi.name = "WestTownSignboardsAtlasMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 190.0
	mi.visibility_range_end_margin = 16.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)
	add_child(mi)


static func _generate_west_complex_sign_atlas() -> ImageTexture:
	const W := 1024
	const H := 512
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_red := Color(0.66, 0.10, 0.11, 1.0)
	var c_red_deep := Color(0.50, 0.07, 0.08, 1.0)
	var c_teal := Color(0.09, 0.34, 0.48, 1.0)
	var c_teal_dk := Color(0.06, 0.24, 0.36, 1.0)
	var c_gold := Color(0.98, 0.84, 0.22, 1.0)
	var c_cream := Color(0.98, 0.95, 0.84, 1.0)
	var c_white := Color(0.96, 0.97, 0.98, 1.0)

	# --- TOP HALF (0..1024, 0..256): CULTURAL HALL & LIBRARY SIGNBOARD ---
	img.fill_rect(Rect2i(0, 0, W, 256), c_red)
	img.fill_rect(Rect2i(0, 0, W, 14), c_red_deep)
	img.fill_rect(Rect2i(0, 242, W, 14), c_red_deep)
	img.fill_rect(Rect2i(14, 16, W - 28, 5), c_gold)
	img.fill_rect(Rect2i(14, 235, W - 28, 5), c_gold)
	img.fill_rect(Rect2i(14, 16, 5, 224), c_gold)
	img.fill_rect(Rect2i(W - 19, 16, 5, 224), c_gold)
	TruongSaIsland._lm_fill_star5(img, 54.0, 128.0, 22.0, 9.5, c_gold)
	TruongSaIsland._lm_fill_star5(img, 970.0, 128.0, 22.0, 9.5, c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "NHÀ VĂN HÓA - THƯ VIỆN QUÂN DÂN TRƯỜNG SA", 512.0, 68.0, 17.0, 50.0, 4.4, 4.4, c_gold)
	img.fill_rect(Rect2i(160, 144, W - 320, 4), c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "SINH HOẠT VĂN HÓA · ĐỌC SÁCH · GẮN KẾT QUÂN DÂN", 512.0, 168.0, 12.2, 28.0, 3.2, 2.8, c_cream)

	# --- BOTTOM-LEFT (0..640, 256..512): OPEN-AIR MILITARY-CIVILIAN CANTEEN SIGNBOARD ---
	img.fill_rect(Rect2i(0, 256, 640, 256), c_teal)
	img.fill_rect(Rect2i(0, 256, 640, 14), c_teal_dk)
	img.fill_rect(Rect2i(0, 498, 640, 14), c_teal_dk)
	img.fill_rect(Rect2i(10, 272, 620, 5), c_gold)
	img.fill_rect(Rect2i(10, 491, 620, 5), c_gold)
	img.fill_rect(Rect2i(10, 272, 5, 224), c_gold)
	img.fill_rect(Rect2i(625, 272, 5, 224), c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "QUÁN NƯỚC QUÂN DÂN · NHÀ VĂN HÓA", 320.0, 326.0, 14.0, 44.0, 3.4, 3.6, c_gold)
	img.fill_rect(Rect2i(76, 396, 488, 4), c_gold)
	TruongSaIsland._lm_draw_text_centered(img, "NƯỚC MÍA · TRÀ ĐÁ · TRÁI CÂY TƯƠI", 320.0, 424.0, 12.2, 28.0, 3.2, 2.8, c_cream)

	# --- BOTTOM-RIGHT (640..1024, 256..512): HOSPITAL EMERGENCY CANOPY SIGNBOARD ---
	img.fill_rect(Rect2i(640, 256, 384, 256), c_white)
	img.fill_rect(Rect2i(640, 256, 384, 16), c_red)
	img.fill_rect(Rect2i(640, 496, 384, 16), c_red)
	img.fill_rect(Rect2i(640, 256, 12, 256), c_red)
	img.fill_rect(Rect2i(1012, 256, 12, 256), c_red)
	TruongSaIsland._lm_draw_text_centered(img, "CẤP CỨU · BỆNH VIỆN", 832.0, 324.0, 14.8, 48.0, 3.5, 4.2, c_red)
	TruongSaIsland._lm_draw_text_centered(img, "TRƯỜNG SA LỚN", 832.0, 412.0, 14.5, 32.0, 3.6, 3.2, c_teal_dk)

	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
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
