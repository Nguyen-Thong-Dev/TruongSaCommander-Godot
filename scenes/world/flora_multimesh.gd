extends Node3D
class_name FloraMultiMesh

## 100% GPU MultiMeshInstance3D Native Truong Sa Flora & Coastal Ecosystem (Apple Metal 60 FPS):
## ZERO SphereMesh canopies, ZERO solid Cone trees, ZERO dynamic OmniLights!
## 1. Cay Bang Vuong (20 sculpted 4-branch bark trees + 24-card alpha-cutout umbrella crowns + square fruits + nocturnal glowing Hoa Bang Vuong 18:30-05:30)
## 2. Cay Phong Ba (38+ wind-sculpted leaning coastal trees + 14-card silvery-sea-green crowns)
## 3. Rung Phi Lao (68+ tall Casuarina windbreaks + 18-card tiered weeping needle crowns)
## 4. Cay Dua bien (28+ ringed curved coconut palms + 12 arched serrated palm frond cards + 6 green coconuts)
## 5. 3D Coastal Grass Tufts (3,000+ rooted wind-swaying alpha-cutout grass & wildflower tufts in 1 MultiMesh, culled @ 55m)
## 6. Rau Muong Bien (ground-hugging alpha-cutout heart-leaf vine mats + violet-pink blossoms)
## 7. Coastal Coral Boulders, Beach Pebbles & 3 Breakwater Wave-Splash GPUParticles3D

const JOG_TRACK_POINTS: Array[Vector2] = [
	Vector2(-186.0, -249.0),
	Vector2( 186.0, -249.0),
	Vector2( 186.0, -347.0),
	Vector2( 177.0, -356.0),
	Vector2(-177.0, -356.0),
	Vector2(-186.0, -347.0),
]

# Shared obstacle registries (1:1 synced with IslandTraffic Kamaz6x6Cargo waypoints, IslandStreetLife & InteriorManager)
const KAMAZ_ROUTE_2D: Array[Vector2] = [
	Vector2( 17.5, -106.0), Vector2( 17.5,  -38.0), Vector2( 14.0,  -26.0),
	Vector2( 10.5,  -38.0), Vector2( 10.5, -108.0), Vector2( 28.0, -118.0),
	Vector2( 54.2, -121.0), Vector2( 55.3, -148.0), Vector2( 55.3, -182.0),
	Vector2( 55.3, -196.0), Vector2( 72.5, -196.0), Vector2( 72.5, -175.5),
	Vector2(106.0, -175.5), Vector2(139.5, -175.5), Vector2(139.5, -192.0),
	Vector2(139.5, -210.0), Vector2(139.5, -230.0), Vector2(120.0, -230.0),
	Vector2( 76.0, -230.0), Vector2( 44.0, -230.0), Vector2( 28.0, -220.0),
	Vector2( 24.0, -196.0), Vector2(-18.0, -196.0), Vector2(-78.0, -196.0),
	Vector2(-142.0, -196.0), Vector2(-142.0, -168.0), Vector2(-142.0, -146.0),
	Vector2( -92.0, -145.5), Vector2( -64.0, -145.5), Vector2( -52.0, -145.5),
	Vector2( -24.0, -116.0), Vector2(  12.0, -112.0),
]

const AVENUE_STREET_FURNITURE_2D: Array[Vector2] = [
	# Main E-W Spine streetlamps
	Vector2(-170.0, -200.4), Vector2(-152.0, -200.4), Vector2(-120.0, -200.4), Vector2(-94.0, -200.4), Vector2(-68.0, -200.4),
	Vector2(-160.0, -191.6), Vector2(-132.0, -191.6), Vector2(-108.0, -191.6), Vector2(-77.5, -191.6),
	# East Bypass streetlamps & West N-S Branch corner
	Vector2( 79.0, -179.9), Vector2(114.0, -179.9), Vector2( 96.0, -171.1), Vector2(130.0, -171.1),
	Vector2( 68.2, -184.0),
	# Town N-S Avenue streetlamps (-137.3,-153.0 clears expanded Clinic yard)
	Vector2(-146.7, -220.0), Vector2(-146.7, -178.0), Vector2(-146.7, -158.0),
	Vector2(-137.3, -210.0), Vector2(-137.3, -184.0), Vector2(-137.3, -153.0),
	# Coastal Promenade streetlamps & SW Promenade -> Plaza Connector
	Vector2(-222.0, -142.8), Vector2(-196.0, -142.8), Vector2(-168.0, -142.8),
	Vector2(-136.0, -142.8), Vector2(-110.0, -142.8), Vector2( -96.0, -142.8),
	Vector2( -72.0, -149.3), Vector2( -60.0, -149.3),
	# Central Parade Plaza perimeter streetlamps (synced 100% with island_street_life.gd)
	Vector2(-46.0, -230.5), Vector2(-24.0, -230.5), Vector2(14.5, -230.5), Vector2(33.5, -230.5), Vector2(46.0, -233.6),
	Vector2(-46.0, -109.5), Vector2(-33.5, -109.5), Vector2(-14.5, -109.5), Vector2(34.0, -109.5), Vector2(52.0, -109.5),
	Vector2(-55.5, -210.0), Vector2(-55.5, -184.0), Vector2(-55.5, -154.0), Vector2(-55.5, -132.0),
	Vector2( 53.5, -212.0), Vector2( 53.5, -184.0), Vector2( 53.5, -158.0), Vector2( 60.2, -139.6),
	# Perimeter Jogging Track North/West/East streetlamps (Z=-260 shifted to +-188.2 clearing S-400 spurs)
	Vector2(-150.0, -358.8), Vector2(-90.0, -358.8), Vector2(-30.0, -358.8),
	Vector2(  30.0, -358.8), Vector2( 90.0, -358.8), Vector2(150.0, -358.8),
	Vector2(-188.8, -330.0), Vector2(-188.8, -290.0), Vector2(-188.2, -260.0),
	Vector2( 188.8, -330.0), Vector2( 188.8, -290.0), Vector2( 188.2, -260.0),
	# Wave 1 Tier A Arterial Streetlamps: Oil & Gas Blvd, East Ring, Airfield Gate/P6, Residence Driveway & West Town/S-400 Spurs
	Vector2(106.0, -234.3), Vector2(126.0, -234.3),
	Vector2( 66.0, -225.7), Vector2( 86.0, -225.7), Vector2(106.0, -225.7), Vector2(124.8, -225.7),
	Vector2(135.4, -222.0), Vector2(135.25, -204.0), Vector2(135.25, -184.0), Vector2(135.25, -162.0), Vector2(136.2, -144.0),
	Vector2(143.75, -222.0), Vector2(143.75, -204.0), Vector2(143.75, -181.5), Vector2(143.75, -162.0),
	Vector2( 16.7, -240.0), Vector2( 16.7, -251.6), Vector2( 31.3, -240.0), Vector2( 31.3, -251.6),
	Vector2( 63.2, -234.8), Vector2( 88.8, -234.8),
	Vector2( 68.0, -138.2), Vector2( 84.0, -138.2), Vector2( 99.0, -138.2),
	Vector2(-192.8, -202.8), Vector2(-175.2, -187.5),
	Vector2(-209.8, -234.0), Vector2(-209.8, -214.0), Vector2(-209.8, -196.0), Vector2(-209.8, -175.0),
	Vector2(-238.8, -236.8), Vector2(-194.2, -254.0), Vector2( 194.2, -252.0),
	# Wave 1 Tier C Park & Promenade Landscape Lamps (19 poles: SE Walkway, Straightened South Jog Track, Plot P-B Corners)
	Vector2(144.0, -149.65), Vector2(158.0, -149.65), Vector2(172.0, -149.65),
	Vector2(186.0, -149.65), Vector2(200.0, -149.65), Vector2(214.0, -146.90),
	Vector2(-152.0, -251.4), Vector2(-112.0, -251.4), Vector2( -62.0, -251.4),
	Vector2( -24.0, -251.4), Vector2(  11.0, -251.4), Vector2(  48.0, -251.4),
	Vector2(  88.0, -251.4), Vector2( 128.0, -251.4), Vector2( 166.0, -251.4),
	Vector2(-202.2, -223.4), Vector2(-171.2, -223.4), Vector2(-202.2, -244.6), Vector2(-171.2, -244.6),
	# Wave 1 Kiosk Substations TBA-1/2/3 & 8 Concrete 22kV Underground Cable Marker Posts
	Vector2(-230.0, -244.0), Vector2( 91.5, -235.5), Vector2(145.2, -172.0),
	Vector2(-56.0, -233.6), Vector2(-34.0, -233.6), Vector2(-12.0, -233.6),
	Vector2( 12.0, -233.6), Vector2( 35.0, -233.6), Vector2( 54.0, -233.6),
	Vector2( 61.5, -233.6), Vector2( 89.6, -233.6),
	# Wave 1 Rebuilt Utility Power Pole Network (24 poles incl. 2 two-tier junctions & underground riser)
	Vector2(-202.4, -236.0), Vector2(-202.4, -213.5), Vector2(-210.2, -204.0),
	Vector2(-210.2, -182.0), Vector2(-210.2, -162.0), Vector2(-210.2, -149.3), Vector2(-233.2, -144.0),
	Vector2(-193.2, -203.8), Vector2(-174.0, -201.0), Vector2(-147.2, -201.0),
	Vector2(-128.0, -201.0), Vector2(-108.0, -201.0), Vector2( -84.0, -201.0), Vector2( -60.0, -201.0),
	Vector2(-155.5, -225.0), Vector2(-147.2, -184.0), Vector2(-147.2, -166.0), Vector2(-147.2, -149.5),
	Vector2( 104.0, -235.2), Vector2( 120.0, -235.2),
	Vector2( 144.8, -235.2), Vector2( 144.8, -216.0), Vector2( 144.8, -201.0), Vector2( 144.8, -184.0),
	# Propaganda Bulletin Boards
	Vector2(-55.5, -190.0), Vector2(24.0, -110.5), Vector2(-178.0, -190.0), Vector2(-42.0, -45.5),
	# Coastal Promenade benches, trash bins & Jog Track distance marker post
	Vector2(-215.0, -141.5), Vector2(-200.5, -141.5), Vector2(-171.5, -141.5),
	Vector2(-154.5, -141.5), Vector2(-129.0, -141.4), Vector2(-114.0, -141.4),
	Vector2(-195.5, -142.8), Vector2(-116.5, -142.8), Vector2( 14.0, -246.6),
	# V7.1.1 SE Lighthouse Cape Terrace streetlamps, overlook benches & trash bin
	Vector2(204.2, -146.2), Vector2(226.5, -146.2), Vector2(204.2, -126.0),
	Vector2(209.0, -126.8), Vector2(225.2, -135.8), Vector2(206.0, -135.8),
]

const AVENUE_DOORWAYS_2D: Array[Vector2] = [
	Vector2(113.20, -125.00), Vector2(110.20, -125.00), Vector2(103.0, -124.5), Vector2(103.0, -135.2),
	Vector2(  14.0, -209.0),  Vector2(  14.0, -206.6),
	Vector2(   0.0, -207.2),  Vector2(   0.0, -204.5),
	Vector2( -64.0, -219.5),  Vector2( -64.0, -217.0),
	Vector2( 196.0, -219.2),  Vector2( 196.0, -216.6),
	Vector2(-174.0, -252.8),  Vector2(-174.0, -250.4),
	Vector2( -34.2, -172.0),  Vector2( -31.8, -172.0),
	Vector2(-104.0, -213.0),  Vector2(-104.0, -210.4),
	Vector2(-124.0, -213.0),  Vector2(-124.0, -210.4),
	Vector2(-168.0, -213.0),  Vector2(-168.0, -210.4),
	Vector2(-104.0, -177.0),  Vector2(-104.0, -179.6),
	Vector2(-168.0, -177.0),  Vector2(-168.0, -179.6),
	Vector2(-195.8, -196.0),  Vector2(-193.2, -196.0),
	# V7.9.2 Civilian Houses #7..#11 doorways & returns
	Vector2(-213.0, -172.0),  Vector2(-210.4, -172.0),
	Vector2(-188.0, -177.0),  Vector2(-188.0, -179.6),
	Vector2(-188.0, -213.0),  Vector2(-188.0, -210.4),
	Vector2(-124.0, -131.0),  Vector2(-124.0, -133.6),
	Vector2(-104.0, -131.0),  Vector2(-104.0, -133.6),
	# Hospital main West entrance & South Emergency Canopy bay
	Vector2(-132.0, -168.0),  Vector2(-134.8, -168.0),
	Vector2(-125.6, -163.0),  Vector2(-124.0, -159.5),
	# Expanded Primary & Middle School door & front gate
	Vector2(-142.0, -233.2),  Vector2(-142.0, -230.4),  Vector2(-142.0, -227.0),
	# Cultural Hall #17 South entrance onto shared West Town plaza
	Vector2(-219.0, -215.2),  Vector2(-219.0, -212.6),
	# Upgraded Logistics Warehouse #30 South door & loading apron
	Vector2(  43.5, -130.6),  Vector2(  43.5, -128.2),
	Vector2(-174.0, -122.85), Vector2(-174.0, -120.2),
	Vector2( -84.0, -264.0),  Vector2( -84.0, -261.8),
	Vector2(-146.0, -264.0),  Vector2(-146.0, -261.8),
	# Lighthouse Cape interior entrance & non-interior landmark gates
	Vector2( 216.0, -133.0),  Vector2( 216.0, -130.6),  Vector2( 105.0, -192.0),
	Vector2( 149.4, -192.0),  Vector2(  24.0, -254.0),
	Vector2(  76.0, -254.0),  Vector2(  76.0, -258.5), Vector2(122.0, -254.0),
	# v8.4.0 Offshore Oil & Gas Operations HQ doorway & return pos
	Vector2( 118.0, -222.0),  Vector2( 118.0, -224.4),
	# Wave 2 Plot P-B Vegetable Garden South Main Gate & West Side Gate
	Vector2(-187.0, -225.0),  Vector2(-201.0, -234.0),
]

const CONTACT_SHADOW_BENCHES: Array[Array] = [
	[Vector3(-50.0, 2.52, -150.0),  PI * 0.5],
	[Vector3(-50.0, 2.52, -138.0),  PI * 0.5],
	[Vector3(-50.0, 2.52, -126.0),  PI * 0.5],
	[Vector3( 48.0, 2.52, -182.0), -PI * 0.5],
	[Vector3( 48.0, 2.52, -168.0), -PI * 0.5],
	[Vector3( 48.0, 2.52, -154.0), -PI * 0.5],
	[Vector3(-42.0, 2.52, -111.5),  PI],
	[Vector3(-36.0, 2.52, -111.5),  PI],
	[Vector3( 42.0, 2.52, -111.5),  PI],
	[Vector3(-26.0, 2.52, -188.0),  0.0],
	[Vector3( 26.0, 2.52, -188.0),  0.0],
	[Vector3( 97.5, 2.480, -184.0), PI * 0.5],
	[Vector3( 97.5, 2.480, -194.5), PI * 0.5],
	[Vector3(-154.0, 2.52, -230.2),  PI * 0.5],
	[Vector3(-130.0, 2.52, -230.2), -PI * 0.5],
	[Vector3(-215.0, 2.40, -141.5), 0.0],
	[Vector3(-200.5, 2.40, -141.5), 0.0],
	[Vector3(-171.5, 2.40, -141.5), 0.0],
	[Vector3(-154.5, 2.40, -141.5), 0.0],
	[Vector3(-129.0, 2.40, -141.4), 0.0],
	[Vector3(-114.0, 2.40, -141.4), 0.0],
	[Vector3(-70.8, 2.85, -41.5),   0.0],
	[Vector3(-39.5, 2.85, -41.5),   0.0],
	[Vector3(-64.0, 2.85, -52.4),   PI],
	[Vector3(-48.0, 2.85, -52.4),   PI],
	# V7.1.1 Bang Vuong Mini-Garden benches (old lighthouse site) & SE Lighthouse Cape overlook benches
	[Vector3( 84.35, 2.495, -197.85), 0.0],
	[Vector3( 87.65, 2.495, -197.85), 0.0],
	[Vector3(209.0,  2.495, -126.8),  0.46],
	[Vector3(225.2,  2.495, -135.8),  0.60],
	# V7.9.2 West Town Cultural Hall & Volleyball Court stone benches + Hospital waiting benches
	[Vector3(-224.8, 2.52, -214.2), 0.0],
	[Vector3(-213.2, 2.52, -214.2), 0.0],
	[Vector3(-224.2, 2.52, -206.4), PI],
	[Vector3(-213.8, 2.52, -206.4), PI],
	[Vector3(-232.0, 2.52, -191.6), PI],
	[Vector3(-239.0, 2.52, -191.6), PI],
	[Vector3(-133.5, 2.480, -163.8), -PI * 0.5],
	[Vector3(-133.5, 2.480, -172.2), -PI * 0.5],
]

var _wind_materials: Array[ShaderMaterial] = []
var _bang_vuong_flower_mat: ShaderMaterial = null
var _bang_vuong_flowers_holder: Node3D = null
var _wave_splash_particles: Array[GPUParticles3D] = []
var _rng := RandomNumberGenerator.new()
var _trunk_colliders_body: StaticBody3D = null
var _trunk_shapes_cache: Dictionary = {}
var _tree_roots_2d: Array[Vector2] = []

# Shared species transform accumulators (+0 DC when appending ~80-90 roadside avenue trees!)
var _bv_trunk_xf: Array[Transform3D] = []
var _bv_canopy_xf: Array[Transform3D] = []
var _bv_canopy_col := PackedColorArray()
var _bv_fruit_xf: Array[Transform3D] = []
var _bv_flower_xf: Array[Transform3D] = []
var _bv_flower_col := PackedColorArray()

var _pb_trunk_xf: Array[Transform3D] = []
var _pb_crown_xf: Array[Transform3D] = []
var _pb_crown_col := PackedColorArray()

var _pl_trunk_xf: Array[Transform3D] = []
var _pl_crown_xf: Array[Transform3D] = []
var _pl_crown_col := PackedColorArray()

var _coc_trunk_xf: Array[Transform3D] = []
var _coc_crown_xf: Array[Transform3D] = []
var _coc_nut_xf: Array[Transform3D] = []
var _coc_crown_col := PackedColorArray()

# Ground contact shadow records & Wave 5 diagnostics
var _contact_shadow_xf: Array[Transform3D] = []
var _contact_shadow_col := PackedColorArray()
var _avenue_trees_added: Array[Dictionary] = []
var _roadside_flower_bed_count: int = 0
var _roadside_blossom_count: int = 0
var _last_wind_val: float = -1.0
var _last_wind_dir: Vector2 = Vector2.ZERO
var _last_bloom_val: float = -1.0
var _last_spray_speed: float = -1.0


func _ready() -> void:
	_rng.seed = 1892026
	_trunk_colliders_body = StaticBody3D.new()
	_trunk_colliders_body.name = "TreeTrunkColliders"
	_trunk_colliders_body.collision_layer = 1
	_trunk_colliders_body.collision_mask = 0
	add_child(_trunk_colliders_body)

	_build_bang_vuong()
	_build_phong_ba()
	_build_phi_lao()
	_build_coconut_palms()
	_append_roadside_avenue_trees()
	_finalize_tree_multimeshes()
	_build_grass_tufts()
	_build_roadside_flower_beds()
	_build_ground_contact_shadows()
	_build_rau_muong_bien()
	_build_coastal_rocks_and_pebbles()
	_build_breakwater_wave_splashes()
	_sync_shader_uniforms(true)


func get_wave5_avenue_stats() -> Dictionary:
	var by_species := {"bang_vuong": 0, "coconut": 0, "phong_ba": 0, "phi_lao": 0}
	for rec in _avenue_trees_added:
		var sp: String = str(rec.get("species", ""))
		if by_species.has(sp):
			by_species[sp] = int(by_species[sp]) + 1
	return {
		"avenue_trees_total": _avenue_trees_added.size(),
		"avenue_trees_by_species": by_species,
		"avenue_trees": _avenue_trees_added.duplicate(true),
		"total_trees_all": _tree_roots_2d.size(),
		"roadside_flower_beds": _roadside_flower_bed_count,
		"roadside_blossoms": _roadside_blossom_count,
		"ground_contact_shadows": _contact_shadow_xf.size(),
	}


func _add_trunk_collider(wx: float, wz: float, radius: float, height: float, wy: float = -999.0) -> void:
	if _trunk_colliders_body == null:
		return
	var root_y := OceanPhysics.ISLAND_GROUND_Y if wy < -900.0 else wy
	var key := "%.2f_%.2f" % [radius, height]
	var shape: CylinderShape3D = _trunk_shapes_cache.get(key, null)
	if shape == null:
		shape = CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		_trunk_shapes_cache[key] = shape
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = Vector3(wx, root_y + height * 0.5, wz)
	_trunk_colliders_body.add_child(col)
	_tree_roots_2d.append(Vector2(wx, wz))


func _append_contact_shadow(wx: float, wy: float, wz: float, rx: float, rz: float, yaw: float = 0.0, alpha_scale: float = 1.0) -> void:
	var b := Basis(Vector3.UP, yaw).scaled(Vector3(rx, 1.0, rz))
	_contact_shadow_xf.append(Transform3D(b, Vector3(wx, wy + 0.025, wz)))
	_contact_shadow_col.append(Color(1.0, 1.0, 1.0, clampf(alpha_scale, 0.25, 1.0)))


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var dx := cam.global_position.x - OceanPhysics.ISLAND_CENTER.x
		var dz := cam.global_position.z - OceanPhysics.ISLAND_CENTER.y
		if dx * dx + dz * dz > 1800.0 * 1800.0:
			return
	_sync_shader_uniforms(false)


func _sync_shader_uniforms(force: bool = false) -> void:
	var wind := GameState.wind_strength
	var wd := GameState.wind_dir_xz
	if not wd.is_finite() or wd.length_squared() < 1e-6:
		wd = Vector2(-0.70710678, 0.70710678)
	var wind_dirty := force or absf(wind - _last_wind_val) > 0.002 or wd.distance_squared_to(_last_wind_dir) > 0.0001
	if wind_dirty:
		_last_wind_val = wind
		_last_wind_dir = wd
	var fol_phase := OceanPhysics.foliage_phase
	var flt_phase := OceanPhysics.foliage_flutter_phase
	for mat in _wind_materials:
		if wind_dirty:
			mat.set_shader_parameter("u_wind_strength", wind)
			mat.set_shader_parameter("u_wind_dir", wd)
		mat.set_shader_parameter("u_foliage_phase", fol_phase)
		mat.set_shader_parameter("u_foliage_flutter_phase", flt_phase)
	var bloom := GameState.bang_vuong_bloom
	if force or absf(bloom - _last_bloom_val) > 0.002:
		_last_bloom_val = bloom
		if _bang_vuong_flower_mat != null:
			_bang_vuong_flower_mat.set_shader_parameter("u_night_bloom", bloom)
		if _bang_vuong_flowers_holder != null:
			# Strictly 100% hidden during daytime (06:00-18:15) -> 0 draw calls & 0 stray pink buds by day!
			_bang_vuong_flowers_holder.visible = (bloom > 0.01)
	if not _wave_splash_particles.is_empty():
		var spray_speed := 0.85 + GameState.storm_factor * 0.65 + clampf(GameState.wave_height * 0.25, 0.0, 0.5)
		if force or absf(spray_speed - _last_spray_speed) > 0.005:
			_last_spray_speed = spray_speed
			for gp in _wave_splash_particles:
				if gp != null:
					gp.speed_scale = spray_speed


static func load_foliage_tex(name_only: String) -> Texture2D:
	var tex := WorldBuilderUtils.load_tex("foliage/" + name_only)
	if tex == null:
		var path := "res://assets/textures/foliage/" + name_only
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
	return tex


func _make_wind_mat(
	base_col: Color,
	under_col: Color,
	sway_amp: float,
	sway_freq: float,
	rough: float = 0.64,
	under_amt: float = 0.28,
	tex_name: String = "",
	alpha_scissor: float = 0.45,
	pin_bottom_uv: bool = false,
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
	mat.set_shader_parameter("u_wind_dir", GameState.wind_dir_xz)
	mat.set_shader_parameter("u_foliage_phase", OceanPhysics.foliage_phase)
	mat.set_shader_parameter("u_foliage_flutter_phase", OceanPhysics.foliage_flutter_phase)
	mat.set_shader_parameter("u_roughness", rough)
	mat.set_shader_parameter("u_alpha_scissor", alpha_scissor)
	mat.set_shader_parameter("u_pin_bottom_uv", pin_bottom_uv)
	mat.set_shader_parameter("u_bloom_scale_boost", bloom_boost)
	mat.set_shader_parameter("u_bloom_emission", bloom_emit)
	mat.set_shader_parameter("u_bloom_color", bloom_col)
	if not tex_name.is_empty():
		var tex := load_foliage_tex(tex_name)
		if tex != null:
			mat.set_shader_parameter("u_albedo_tex", tex)
			mat.set_shader_parameter("u_use_texture", true)
	_wind_materials.append(mat)
	return mat


# ==============================================================================
# SHARED PROCEDURAL BOTANICAL MESH HELPERS (REUSABLE BY RESIDENCE & SATELLITES)
# ==============================================================================

static func _append_curved_card(
	st: SurfaceTool,
	center: Vector3,
	right: Vector3,
	up: Vector3,
	width: float,
	height: float,
	dome_depth: float,
	normal_origin: Vector3,
	normal_blend: float = 0.72
) -> void:
	# 2x2 subdivided gently bowed/domed leaf-spray card (8 tris) with volumetric radial normals!
	var fwd := right.cross(up).normalized()
	var hw := width * 0.5
	var hh := height * 0.5
	var pts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var nrms: Array[Vector3] = []

	for iy in range(3):
		var fy := float(iy) * 0.5  # 0 (top, v=0) -> 0.5 -> 1 (bottom, v=1)
		var ly := lerpf(hh, -hh, fy)
		for ix in range(3):
			var fx := float(ix) * 0.5  # 0 (left, u=0) -> 0.5 -> 1 (right, u=1)
			var lx := lerpf(-hw, hw, fx)
			var edge_k := (1.0 - absf(fx - 0.5) * 2.0) * (1.0 - absf(fy - 0.5) * 2.0)
			var bend := (edge_k - 0.35) * dome_depth
			var p := center + right * lx + up * ly + fwd * bend
			pts.append(p)
			uvs.append(Vector2(fx, fy))
			var rad_n := (p - normal_origin + Vector3(0.0, 0.35, 0.0)).normalized()
			var n := fwd.lerp(rad_n, normal_blend).normalized()
			nrms.append(n)

	for iy in range(2):
		for ix in range(2):
			var i00 := iy * 3 + ix
			var i10 := i00 + 1
			var i01 := i00 + 3
			var i11 := i01 + 1
			for idx in [i00, i10, i11, i00, i11, i01]:
				st.set_normal(nrms[idx])
				st.set_uv(uvs[idx])
				st.add_vertex(pts[idx])


static func _append_tapered_branch_tube(
	st: SurfaceTool,
	spine: Array[Vector3],
	radii: Array[float],
	sides: int = 6
) -> void:
	if spine.size() < 2:
		return
	var rings: Array[Array] = []
	for i in range(spine.size()):
		var p := spine[i]
		var tang: Vector3
		if i == 0:
			tang = (spine[1] - spine[0]).normalized()
		elif i == spine.size() - 1:
			tang = (spine[i] - spine[i - 1]).normalized()
		else:
			tang = (spine[i + 1] - spine[i - 1]).normalized()
		if tang.length_squared() < 1e-6:
			tang = Vector3.UP
		var ref := Vector3.RIGHT if absf(tang.dot(Vector3.UP)) > 0.92 else Vector3.UP
		var u_ax := tang.cross(ref).normalized()
		var v_ax := u_ax.cross(tang).normalized()
		var r := radii[i]
		var ring: Array[Vector3] = []
		for s in range(sides):
			var a := (float(s) / float(sides)) * TAU
			ring.append(p + (u_ax * cos(a) + v_ax * sin(a)) * r)
		rings.append(ring)

	for i in range(spine.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var v0 := float(i) / float(spine.size() - 1)
		var v1 := float(i + 1) / float(spine.size() - 1)
		for s in range(sides):
			var ns := (s + 1) % sides
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)
			var p00: Vector3 = r0[s]
			var p01: Vector3 = r0[ns]
			var p10: Vector3 = r1[s]
			var p11: Vector3 = r1[ns]
			var n00 := (p00 - spine[i]).normalized()
			var n01 := (p01 - spine[i]).normalized()
			var n10 := (p10 - spine[i + 1]).normalized()
			var n11 := (p11 - spine[i + 1]).normalized()

			st.set_normal(n00); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(n11); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
			st.set_normal(n10); st.set_uv(Vector2(u0, v1)); st.add_vertex(p10)

			st.set_normal(n00); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_normal(n01); st.set_uv(Vector2(u1, v0)); st.add_vertex(p01)
			st.set_normal(n11); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)


static func build_bang_vuong_trunk_mesh() -> ArrayMesh:
	# Sculpted buttressed coastal trunk splitting into 4 angled textured bark limbs + 2 upper twigs
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Main gently curved buttressed trunk (ground Y=0 -> split at Y=2.55)
	_append_tapered_branch_tube(
		st,
		[
			Vector3(0.0, -0.18, 0.0),
			Vector3(0.05, 0.72, -0.04),
			Vector3(0.10, 1.68, -0.02),
			Vector3(0.04, 2.55, 0.03),
		],
		[0.50, 0.36, 0.29, 0.24],
		8
	)

	# 4 sturdy spreading bark boughs showing naturally beneath the umbrella leaf canopy
	var branch_specs: Array[Array] = [
		[0.25, 2.05, 3.92, 0.17, 0.06],
		[1.82, 1.95, 3.78, 0.16, 0.06],
		[3.38, 2.15, 4.02, 0.17, 0.06],
		[4.95, 1.88, 3.84, 0.15, 0.055],
	]
	for b in branch_specs:
		var ang: float = b[0]
		var reach: float = b[1]
		var top_y: float = b[2]
		var r0: float = b[3]
		var r1: float = b[4]
		var dx := cos(ang)
		var dz := sin(ang)
		_append_tapered_branch_tube(
			st,
			[
				Vector3(0.04, 2.38, 0.03),
				Vector3(dx * reach * 0.45, lerpf(2.42, top_y, 0.56), dz * reach * 0.45),
				Vector3(dx * reach, top_y, dz * reach),
			],
			[r0, lerpf(r0, r1, 0.52), r1],
			6
		)

	# Central upward fork limb into crown apex
	_append_tapered_branch_tube(
		st,
		[
			Vector3(0.04, 2.48, 0.03),
			Vector3(-0.18, 3.45, 0.22),
			Vector3(-0.32, 4.25, 0.34),
		],
		[0.14, 0.09, 0.05],
		6
	)

	var m := st.commit()
	m.surface_set_material(0, WorldBuilderUtils.get_mat("wood_brown"))
	return m


static func build_bang_vuong_canopy_mesh(scale_r: float = 1.0, center_y: float = 3.95) -> ArrayMesh:
	# Wide airy umbrella canopy of 24 crossed & curved alpha-cutout bang_vuong_leaf.png spray cards
	# Branches remain naturally visible underneath (clear headroom below ~3.0m * scale_r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(0.0, center_y - 0.65 * scale_r, 0.0)

	# Ring 1: 10 wide outer umbrella skirt cards angling outward & slightly downward
	for i in range(10):
		var a := (float(i) / 10.0) * TAU + 0.14
		var r := (2.05 + (0.28 if i % 2 == 0 else -0.14)) * scale_r
		var cy := center_y + (-0.38 + (0.22 if i % 2 == 0 else -0.10)) * scale_r
		var pos := Vector3(cos(a) * r, cy, sin(a) * r)
		var out_dir := Vector3(cos(a), 0.0, sin(a))
		var tang := Vector3(-sin(a), 0.0, cos(a))
		var tilt_up := (Vector3.UP * 0.64 + out_dir * 0.77).normalized()
		var card_w := (2.25 + float(i % 3) * 0.14) * scale_r
		_append_curved_card(st, pos, tang, tilt_up, card_w, card_w * 0.96, 0.34 * scale_r, norm_origin)

	# Ring 2: 8 mid-tier crossed leaf-spray cards filling volume from every viewing angle (ground & aerial)
	for i in range(8):
		var a := (float(i) / 8.0) * TAU + 0.42
		var r := (1.35 + (0.22 if i % 2 == 1 else -0.12)) * scale_r
		var cy := center_y + (0.30 + (0.24 if i % 2 == 0 else -0.08)) * scale_r
		var pos := Vector3(cos(a) * r, cy, sin(a) * r)
		var out_dir := Vector3(cos(a), 0.0, sin(a))
		var tang := Vector3(-sin(a), 0.0, cos(a))
		# Alternate horizontal-ish roof cards and steep crossed cards for lush 3D depth
		var right_v := tang if (i % 2 == 0) else (tang * 0.55 + out_dir * 0.83).normalized()
		var up_v := (Vector3.UP * 0.46 + out_dir * 0.88).normalized() if (i % 2 == 0) else (Vector3.UP * 0.86 - tang * 0.50).normalized()
		var card_w := 2.15 * scale_r
		_append_curved_card(st, pos, right_v, up_v, card_w, card_w, 0.32 * scale_r, norm_origin)

	# Ring 3: 6 upper sunlit crown dome cards capping the umbrella gracefully
	for i in range(6):
		var a := (float(i) / 6.0) * TAU + 0.25
		var r := (0.62 if i > 0 else 0.08) * scale_r
		var cy := center_y + (0.88 + (0.24 if i == 0 else 0.0)) * scale_r
		var pos := Vector3(cos(a) * r, cy, sin(a) * r)
		var out_dir := Vector3(cos(a), 0.0, sin(a))
		var tang := Vector3(-sin(a), 0.0, cos(a))
		var up_v := (out_dir * 0.84 + Vector3.UP * 0.54).normalized()
		var card_w := 2.08 * scale_r
		_append_curved_card(st, pos, tang, up_v, card_w, card_w * 0.94, 0.30 * scale_r, norm_origin)

	return st.commit()


static func build_bang_vuong_flower_mesh(radius: float = 0.38) -> ArrayMesh:
	# Iconic 3-plane crossed star-burst nocturnal Hoa Bang Vuong card mesh (visible from all 360 deg!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := radius * 2.0
	var planes: Array[Array] = [
		[Vector3(1.0, 0.0, 0.0), Vector3(0.0, 1.0, 0.0)],
		[Vector3(0.5, 0.0, 0.866), Vector3(0.0, 0.96, 0.26).normalized()],
		[Vector3(-0.5, 0.0, 0.866), Vector3(0.22, 0.97, 0.0).normalized()],
	]
	for pl in planes:
		var r_v: Vector3 = pl[0]
		var u_v: Vector3 = pl[1]
		var hw := s * 0.5
		var p00 := -r_v * hw + u_v * hw
		var p10 :=  r_v * hw + u_v * hw
		var p01 := -r_v * hw - u_v * hw
		var p11 :=  r_v * hw - u_v * hw
		var n := Vector3.UP
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p00)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p10)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p11)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p00)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p11)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p01)
	return st.commit()


static func build_bang_vuong_fruit_mesh(scale_k: float = 1.0) -> ArrayMesh:
	# Authentic 4-sided lantern square fruit (Qua Bang Vuong) with tapered calyx tip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top_p := Vector3(0.0, 0.18 * scale_k, 0.0)
	var bot_p := Vector3(0.0, -0.18 * scale_k, 0.0)
	var r_mid := 0.16 * scale_k
	var y_mid := -0.05 * scale_k
	var ring: Array[Vector3] = []
	for i in range(4):
		var a := float(i) * (PI * 0.5) + PI * 0.25
		ring.append(Vector3(cos(a) * r_mid, y_mid, sin(a) * r_mid))
	for i in range(4):
		var p0 := ring[i]
		var p1 := ring[(i + 1) % 4]
		# Upper 4 tapered lantern faces (outward CW winding)
		st.add_vertex(top_p); st.add_vertex(p0); st.add_vertex(p1)
		# Lower shallow pyramid base (outward CW winding)
		st.add_vertex(bot_p); st.add_vertex(p1); st.add_vertex(p0)
	st.generate_normals()
	return st.commit()


static func build_phong_ba_trunk_mesh() -> ArrayMesh:
	# Wind-sculpted coastal Phong Ba leaning gnarled trunk splitting into 3 seaward/inland limbs
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_tapered_branch_tube(
		st,
		[
			Vector3(0.0, -0.15, 0.0),
			Vector3(-0.14, 0.65, 0.05),
			Vector3(-0.36, 1.38, 0.02),
			Vector3(-0.56, 2.02, -0.06),
		],
		[0.32, 0.24, 0.19, 0.14],
		7
	)
	var limbs: Array[Array] = [
		[Vector3(-0.52, 1.85, -0.04), Vector3(-1.15, 2.45, 0.42), Vector3(-1.62, 2.75, 0.68), 0.11, 0.045],
		[Vector3(-0.54, 1.92, -0.06), Vector3(-1.05, 2.55, -0.58), Vector3(-1.48, 2.86, -0.92), 0.11, 0.045],
		[Vector3(-0.42, 1.56, 0.01), Vector3(-0.12, 2.28, 0.34), Vector3(0.18, 2.68, 0.56), 0.095, 0.04],
	]
	for lb in limbs:
		_append_tapered_branch_tube(st, [lb[0], lb[1], lb[2]], [lb[3], lerpf(lb[3], lb[4], 0.5), lb[4]], 5)
	var m := st.commit()
	m.surface_set_material(0, WorldBuilderUtils.get_mat("wood_brown"))
	return m


static func build_phong_ba_canopy_mesh() -> ArrayMesh:
	# Airy wind-swept compound crown of 14 angled alpha-cutout leaf-spray cards leaning inland (-X)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(-0.78, 2.30, 0.0)
	var specs: Array[Array] = [
		# Outer windswept ring (8 cards)
		[Vector3(-1.75, 2.65,  0.55), 0.4,  1.65, 0.55],
		[Vector3(-1.62, 2.72, -0.68), 1.1,  1.60, 0.58],
		[Vector3(-0.92, 2.58,  1.28), 1.8,  1.58, 0.62],
		[Vector3(-0.86, 2.62, -1.25), 2.5,  1.58, 0.60],
		[Vector3( 0.08, 2.64,  0.88), 3.3,  1.52, 0.65],
		[Vector3( 0.12, 2.58, -0.82), 4.0,  1.52, 0.64],
		[Vector3(-2.12, 2.84, -0.05), 4.8,  1.55, 0.50],
		[Vector3( 0.35, 2.74,  0.04), 5.6,  1.45, 0.66],
		# Upper dome & crossed core (6 cards)
		[Vector3(-1.15, 3.22,  0.32), 0.8,  1.72, 0.44],
		[Vector3(-1.18, 3.18, -0.42), 2.1,  1.68, 0.46],
		[Vector3(-0.55, 3.28,  0.15), 3.5,  1.70, 0.42],
		[Vector3(-0.62, 3.12, -0.35), 4.7,  1.62, 0.52],
		[Vector3(-1.45, 3.04,  0.02), 1.4,  1.55, 0.72],
		[Vector3(-0.78, 3.46,  0.00), 2.9,  1.60, 0.35],
	]
	for sp in specs:
		var pos: Vector3 = sp[0]
		var ang: float = sp[1]
		var sz: float = sp[2]
		var up_mix: float = sp[3]
		var out_d := Vector3(cos(ang), 0.0, sin(ang))
		var tang := Vector3(-sin(ang), 0.0, cos(ang))
		var up_v := (Vector3.UP * up_mix + out_d * (1.0 - up_mix * 0.45)).normalized()
		_append_curved_card(st, pos, tang, up_v, sz, sz * 0.95, 0.26, norm_origin)
	return st.commit()


static func build_phi_lao_trunk_mesh() -> ArrayMesh:
	# Tall gently tapered Casuarina trunk + subtle upper limb stubs (local Y=0..9.2m)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_tapered_branch_tube(
		st,
		[
			Vector3(0.0, -0.18, 0.0),
			Vector3(0.06, 2.30, -0.04),
			Vector3(0.14, 4.90, 0.04),
			Vector3(0.08, 7.35, 0.06),
			Vector3(0.02, 9.25, 0.02),
		],
		[0.24, 0.17, 0.125, 0.085, 0.042],
		6
	)
	for i in range(6):
		var a := float(i) * 2.39996
		var hy := 3.4 + float(i) * 0.85
		var reach := lerpf(1.15, 0.45, float(i) / 5.0)
		_append_tapered_branch_tube(
			st,
			[
				Vector3(0.08, hy, 0.02),
				Vector3(cos(a) * reach, hy + 0.25, sin(a) * reach),
			],
			[0.055, 0.022],
			4
		)
	var m := st.commit()
	m.surface_set_material(0, WorldBuilderUtils.get_mat("wood_brown"))
	return m


static func build_phi_lao_crown_mesh() -> ArrayMesh:
	# Multi-tier compound ArrayMesh of 19 drooping feathery phi_lao_branch.png alpha-cutout cards (ZERO cones!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(0.0, 5.2, 0.0)

	# 4 layered conical tiers + 2 crossed spire top cards
	# [tier_y, count, radial_offset, card_w, card_h, outward_tilt, phase_offset]
	var tiers: Array[Array] = [
		[3.55, 5, 1.05, 2.75, 2.95, 0.42, 0.00],
		[5.35, 5, 0.88, 2.45, 2.75, 0.36, 0.62],
		[7.05, 4, 0.64, 2.08, 2.45, 0.30, 0.31],
		[8.55, 3, 0.38, 1.72, 2.15, 0.24, 0.85],
	]
	for td in tiers:
		var ty: float = td[0]
		var cnt: int = td[1]
		var rad: float = td[2]
		var cw: float = td[3]
		var ch: float = td[4]
		var tilt: float = td[5]
		var ph: float = td[6]
		for i in range(cnt):
			var a := (float(i) / float(cnt)) * TAU + ph
			var out_d := Vector3(cos(a), 0.0, sin(a))
			var tang := Vector3(-sin(a), 0.0, cos(a))
			var pos := out_d * rad + Vector3(0.0, ty, 0.0)
			# Card top (v=0) leans slightly inward toward trunk, drooping feathery needles flare outward at bottom (v=1)
			var up_v := (Vector3.UP * (1.0 - tilt * 0.35) - out_d * tilt).normalized()
			_append_curved_card(st, pos, tang, up_v, cw, ch, 0.36, norm_origin, 0.65)

	# 2 crossed vertical spire cards crowning the airy Casuarina apex
	_append_curved_card(st, Vector3(0.0, 9.75, 0.0), Vector3.RIGHT, Vector3.UP, 1.45, 2.15, 0.16, norm_origin, 0.60)
	_append_curved_card(st, Vector3(0.0, 9.75, 0.0), Vector3.FORWARD, Vector3.UP, 1.45, 2.15, 0.16, norm_origin, 0.60)

	return st.commit()


static func build_coconut_trunk_mesh() -> ArrayMesh:
	# Segmented curved coastal palm trunk with authentic leaf-scar ring bulges & flared base
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 16
	var sides := 7
	var spine: Array[Vector3] = []
	var radii: Array[float] = []
	for r in range(rings + 1):
		var u := float(r) / float(rings)
		# Gentle sweeping tropical coastal curve reaching tip at (1.22, 7.55, 0.0)
		var pos := Vector3(u * u * 1.22, -0.15 + u * 7.70, sin(u * PI) * 0.12)
		var base_rad := lerpf(0.30, 0.135, pow(u, 0.72))
		# Flared coastal root collar at base + subtle alternating bark ring bulges
		if u < 0.10:
			base_rad += (0.10 - u) * 0.95
		var ring_bulge := 1.0 + (0.075 if (r % 2 == 1 and r > 0 and r < rings) else -0.025)
		spine.append(pos)
		radii.append(base_rad * ring_bulge)

	_append_tapered_branch_tube(st, spine, radii, sides)
	var m := st.commit()
	m.surface_set_material(0, WorldBuilderUtils.get_mat("wood_brown"))
	return m


static func build_palm_fronds_mesh(scale_k: float = 1.0) -> ArrayMesh:
	# 12 arched V-creased curved palm_frond.png alpha-cutout frond ribbons in 2 lush tiers
	# UV.y = 1.0 at crown stem attachment -> UV.y = 0.0 at drooping frond tip!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(0.0, -0.8 * scale_k, 0.0)

	# Upper tier: 5 sunlit arching fronds; Lower tier: 7 wide drooping fronds
	for tier in range(2):
		var count := 5 if tier == 0 else 7
		for fi in range(count):
			var ang := (float(fi) / float(count)) * TAU + (0.35 if tier == 0 else 0.0)
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			var side := Vector3(-dir.z, 0.0, dir.x)
			var f_len := (2.95 if tier == 0 else 3.65) * scale_k
			var f_w := (1.52 if tier == 0 else 1.72) * scale_k
			var rise := (1.42 if tier == 0 else 0.72) * scale_k
			var drop := (-0.15 if tier == 0 else -1.18) * scale_k
			var segs := 6

			# Build a 3-column (left, folded-midrib, right) x 7-row gracefully arched ribbon
			var grid_p: Array[Vector3] = []
			var grid_uv: Array[Vector2] = []
			var grid_n: Array[Vector3] = []
			for si in range(segs + 1):
				var t := float(si) / float(segs)  # 0 at stem base -> 1 at frond tip
				var arch_y := sin(t * PI * 0.72) * rise + pow(t, 2.2) * drop
				var c_pt := dir * (t * f_len) + Vector3(0.0, arch_y, 0.0)
				# Slight natural V-droop on left/right leaflet halves
				var half_w := f_w * 0.5
				var v_dip := -0.14 * scale_k * sin(t * PI)
				var v_uv := 1.0 - t  # v=1.0 at petiole base, v=0.0 at tip

				var p_l := c_pt - side * half_w + Vector3(0.0, v_dip, 0.0)
				var p_m := c_pt + Vector3(0.0, 0.05 * scale_k * sin(t * PI), 0.0)
				var p_r := c_pt + side * half_w + Vector3(0.0, v_dip, 0.0)

				grid_p.append(p_l); grid_p.append(p_m); grid_p.append(p_r)
				grid_uv.append(Vector2(0.0, v_uv)); grid_uv.append(Vector2(0.5, v_uv)); grid_uv.append(Vector2(1.0, v_uv))

				var nl := (p_l - norm_origin + Vector3(0.0, 1.2 * scale_k, 0.0)).normalized()
				var nm := (p_m - norm_origin + Vector3(0.0, 1.6 * scale_k, 0.0)).normalized()
				var nr := (p_r - norm_origin + Vector3(0.0, 1.2 * scale_k, 0.0)).normalized()
				grid_n.append(nl); grid_n.append(nm); grid_n.append(nr)

			for si in range(segs):
				var row0 := si * 3
				var row1 := (si + 1) * 3
				for col in range(2):
					var i00 := row0 + col
					var i10 := row0 + col + 1
					var i01 := row1 + col
					var i11 := row1 + col + 1
					for idx in [i00, i01, i11, i00, i11, i10]:
						st.set_normal(grid_n[idx])
						st.set_uv(grid_uv[idx])
						st.add_vertex(grid_p[idx])

	return st.commit()


static func build_coconut_cluster_mesh() -> ArrayMesh:
	# Cluster of 6 plump green coconuts tucked snugly right under the palm crown
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nut_offsets: Array[Vector3] = [
		Vector3( 0.22, -0.26,  0.14),
		Vector3(-0.20, -0.24,  0.18),
		Vector3( 0.04, -0.32, -0.24),
		Vector3( 0.25, -0.14, -0.15),
		Vector3(-0.24, -0.16, -0.12),
		Vector3(-0.04, -0.40,  0.04),
	]
	var rings := 5
	var segs := 6
	for off in nut_offsets:
		var rx := 0.145
		var ry := 0.19
		for ri in range(rings):
			var th0 := (float(ri) / float(rings)) * PI
			var th1 := (float(ri + 1) / float(rings)) * PI
			for si in range(segs):
				var ph0 := (float(si) / float(segs)) * TAU
				var ph1 := (float(si + 1) / float(segs)) * TAU
				var p00 := off + Vector3(sin(th0) * cos(ph0) * rx, cos(th0) * ry, sin(th0) * sin(ph0) * rx)
				var p10 := off + Vector3(sin(th0) * cos(ph1) * rx, cos(th0) * ry, sin(th0) * sin(ph1) * rx)
				var p01 := off + Vector3(sin(th1) * cos(ph0) * rx, cos(th1) * ry, sin(th1) * sin(ph0) * rx)
				var p11 := off + Vector3(sin(th1) * cos(ph1) * rx, cos(th1) * ry, sin(th1) * sin(ph1) * rx)
				if ri > 0:
					st.add_vertex(p00); st.add_vertex(p11); st.add_vertex(p10)
				if ri < rings - 1:
					st.add_vertex(p00); st.add_vertex(p01); st.add_vertex(p11)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.28, 0.46, 0.18)
	mat.roughness = 0.72
	mat.metallic_specular = 0.18
	m.surface_set_material(0, mat)
	return m


static func build_grass_tuft_mesh() -> ArrayMesh:
	# 3-plane star crossed coastal grass tuft (12 triangles!), UV.y=1.0 pinned at ground base Y=-0.02
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.84
	var h := 0.50
	for i in range(3):
		var a := (float(i) / 3.0) * PI
		var r_v := Vector3(cos(a), 0.0, sin(a)) * (w * 0.5)
		var lean := Vector3(-sin(a), 0.0, cos(a)) * 0.05
		var p_bl := -r_v + Vector3(0.0, -0.02, 0.0)
		var p_br :=  r_v + Vector3(0.0, -0.02, 0.0)
		var p_tl := -r_v * 1.12 + lean + Vector3(0.0, h, 0.0)
		var p_tr :=  r_v * 1.12 + lean + Vector3(0.0, h, 0.0)
		# Soft upward-biased normal so grass blends smoothly with terrain lighting without harsh plane seams
		var n_bot := Vector3.UP
		var n_top := (Vector3.UP * 0.85 + lean.normalized() * 0.25).normalized()
		st.set_normal(n_top); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p_tl)
		st.set_normal(n_top); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p_tr)
		st.set_normal(n_bot); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p_br)
		st.set_normal(n_top); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p_tl)
		st.set_normal(n_bot); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p_br)
		st.set_normal(n_bot); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p_bl)
	return st.commit()


static func build_rau_muong_mat_mesh() -> ArrayMesh:
	# Ground-hugging 2-layer slightly domed alpha-cutout creeping vine card mat (hug sloped sand cleanly!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(0.0, -1.6, 0.0)
	_append_curved_card(st, Vector3(0.0, 0.08, 0.0), Vector3.RIGHT, Vector3.FORWARD, 2.35, 2.35, 0.16, norm_origin, 0.85)
	var d1 := Vector3(0.707, 0.0, 0.707)
	var d2 := Vector3(-0.707, 0.0, 0.707)
	_append_curved_card(st, Vector3(0.18, 0.15, -0.14), d1, d2, 1.85, 1.85, 0.18, norm_origin, 0.85)
	return st.commit()


static func build_faceted_coral_rock_mesh(seed_val: int, flatten_y: float = 0.62) -> ArrayMesh:
	# Organic irregular craggy Truong Sa coral limestone boulder (subdivided perturbed octa/icosphere)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var segs := 9
	var pts: Array[Vector3] = []
	for ri in range(rings + 1):
		var th := (float(ri) / float(rings)) * PI
		for si in range(segs):
			var ph := (float(si) / float(segs)) * TAU
			var dir := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			# Deterministic multi-harmonic craggy rock displacement
			var disp := (
				1.0
				+ 0.18 * sin(dir.x * 3.7 + float(seed_val)) * cos(dir.z * 3.1)
				+ 0.13 * cos(dir.y * 4.5 + dir.x * 2.8 - float(seed_val) * 0.7)
				+ 0.09 * sin((dir.x + dir.y + dir.z) * 6.2 + float(seed_val) * 1.3)
			)
			var p := Vector3(dir.x * disp, dir.y * disp * flatten_y, dir.z * disp)
			# Flatten underside slightly so rock sits firmly embedded in beach sand
			if p.y < -0.18 * flatten_y:
				p.y = lerpf(p.y, -0.22 * flatten_y, 0.55)
			pts.append(p)

	for ri in range(rings):
		for si in range(segs):
			var ns := (si + 1) % segs
			var i00 := ri * segs + si
			var i10 := ri * segs + ns
			var i01 := (ri + 1) * segs + si
			var i11 := (ri + 1) * segs + ns
			if ri > 0:
				st.add_vertex(pts[i00]); st.add_vertex(pts[i11]); st.add_vertex(pts[i10])
			if ri < rings - 1:
				st.add_vertex(pts[i00]); st.add_vertex(pts[i01]); st.add_vertex(pts[i11])
	st.generate_normals()
	var m := st.commit()
	var rock_mat := WorldBuilderUtils.get_mat("rock_breakwater").duplicate() as StandardMaterial3D
	rock_mat.vertex_color_use_as_albedo = true
	rock_mat.albedo_color = Color(0.96, 0.94, 0.89)
	m.surface_set_material(0, rock_mat)
	return m


# ==============================================================================
# CLEARANCE CHECKS (STRICTLY NO TREES OR GRASS ON ROADS, PLAZA, RUNWAY, BUILDINGS)
# ==============================================================================

func _is_clear_for_tree(wx: float, wz: float) -> bool:
	# Strictly preserve SE Chief's House coastal plot (120, -124) [x in [108,132], z in [-134,-114]]
	if OceanPhysics.is_inside_chief_house_reserve(wx, wz, 5.5):
		return false
	# Keep Central Parade Plaza, Airfield & Jogging Track interior clear
	if wx > -56.0 and wx < 56.0 and wz > -230.0 and wz < -110.0:
		return false
	if wx > -190.0 and wx < 190.0 and wz > -360.0 and wz < -246.0:
		return false
	# Keep relocated Airfield Main Gate approach avenue (center x=+24, z in [-256, -229]) clear of trees!
	if wx >= 14.5 and wx <= 33.5 and wz >= -256.0 and wz <= -229.0:
		return false
	# Keep Air Terminal Landside Forecourt (Plot P6: X[+62..+90], Z[-247..-233]), P6 Flare & Passenger Gate walkway clear!
	if wx >= 62.0 and wx <= 90.0 and wz >= -247.0 and wz <= -233.0:
		return false
	if wx >= 70.0 and wx <= 82.0 and wz >= -236.0 and wz <= -231.5:
		return false
	if wx >= 71.0 and wx <= 81.0 and wz >= -255.0 and wz <= -246.0:
		return false
	# Keep Oil & Gas & Aviation Blvd (X[57..143], Z[-233.5..-226.5]), HQ Apron, KamAZ Fuel Bay & East Ring Road North clear!
	if wx >= 55.5 and wx <= 144.5 and wz >= -235.5 and wz <= -224.5:
		return false
	if wx >= 124.5 and wx <= 138.0 and wz >= -235.0 and wz <= -224.0:
		return false
	if wx >= 134.0 and wx <= 145.0 and wz >= -235.5 and wz <= -170.5:
		return false
	# Keep Brigade 147 West Gate Flare (X[143..149.5], Z[-198.5..-185.5]) clear!
	if wx >= 141.5 and wx <= 151.0 and wz >= -200.0 and wz <= -184.0:
		return false
	# Keep S-400 NW & NE Military Technical Spurs, E-W Links & Gate Stubs clear!
	if wx >= -196.0 and wx <= -186.5 and wz >= -284.5 and wz <= -243.2:
		return false
	if wx >= -204.0 and wx <= -192.5 and wz >= -248.2 and wz <= -243.2:
		return false
	if wx >= 186.5 and wx <= 196.0 and wz >= -282.5 and wz <= -244.0:
		return false
	if wx >= 141.5 and wx <= 195.0 and wz >= -249.0 and wz <= -244.0:
		return false
	if wx >= 136.5 and wx <= 144.5 and wz >= -249.0 and wz <= -232.0:
		return false
	# Keep main E-W avenue z in [-202, -190], East Bypass Road, SW Promenade->Plaza, Chief's House walkway & Town lanes clear
	if absf(wz - (-196.0)) < 6.5 and wx > -230.0 and wx < 155.0:
		return false
	if wx >= 67.0 and wx <= 145.0 and wz >= -181.0 and wz <= -170.0:
		return false
	if wx >= -81.5 and wx <= -55.5 and wz >= -150.5 and wz <= -140.5:
		return false
	if wx >= 55.0 and wx <= 105.0 and wz >= -130.0 and wz <= -119.0:
		return false
	# Keep V7.9.2 Commander Jeep Driveway X[57..103], Z[-137.4..-132.8] & expanded Residence compound clear of trees
	if wx >= 55.0 and wx <= 105.0 and wz >= -139.0 and wz <= -131.5:
		return false
	if wx >= 102.0 and wx <= 136.5 and wz >= -143.0 and wz <= -111.0:
		return false
	# Keep West Town Service Lanes, Unified Culture East Spur, Cross-N/Cross-S, Cultural Complex & Extended Solar Connector clear
	if wx >= -235.0 and wx <= -225.0 and wz >= -185.0 and wz <= -146.0:
		return false
	if wx >= -254.0 and wx <= -208.0 and wz >= -231.0 and wz <= -188.0:
		return false
	if wx >= -246.5 and wx <= -238.0 and wz >= -239.0 and wz <= -228.5:
		return false
	if wx >= -255.5 and wx <= -250.5 and wz >= -249.5 and wz <= -228.5:
		return false
	if wx >= -210.8 and wx <= -201.2 and wz >= -245.5 and wz <= -147.0:
		return false
	if wx >= -210.5 and wx <= -174.5 and wz >= -211.0 and wz <= -202.0:
		return false
	if wx >= -234.0 and wx <= -174.5 and wz >= -190.5 and wz <= -181.5:
		return false
	if absf(wx - (-142.0)) < 7.0 and wz > -246.0 and wz < -140.0:
		return false
	# Keep Fishing Lock Concrete Quay & Breakwater clear of Phong Ba / coastal trees
	if wx >= -252.0 and wx <= -142.0 and wz >= -142.0 and wz <= -114.0:
		return false
	# Keep expanded Primary & Middle School campus (54m x 18m) clear of procedural trees
	if wx >= -171.0 and wx <= -115.0 and wz >= -246.0 and wz <= -226.0:
		return false
	# Keep Wave 2 Plot P-B Vegetable Garden (X[-202..-172], Z[-244..-224]) & Wave 1 Substations TBA-1/2/3 clear of trees!
	if wx >= -203.2 and wx <= -170.8 and wz >= -245.2 and wz <= -222.8:
		return false
	if wx >= -233.8 and wx <= -226.2 and wz >= -247.2 and wz <= -240.8:
		return false
	if wx >= 87.5 and wx <= 95.5 and wz >= -238.5 and wz <= -232.5:
		return false
	if wx >= 142.2 and wx <= 148.2 and wz >= -176.0 and wz <= -168.0:
		return false
	# Keep Civilian Houses #7..#11, all 8 Civilian House access paths & expanded Clinic Yard/Emergency Bay clear of trees
	if _is_in_civilian_house_path(wx, wz, 1.2):
		return false
	if wx >= -223.5 and wx <= -208.5 and wz >= -178.5 and wz <= -165.5:
		return false
	if wx >= -194.8 and wx <= -181.2 and wz >= -178.5 and wz <= -166.5:
		return false
	if wx >= -194.8 and wx <= -181.2 and wz >= -223.5 and wz <= -211.5:
		return false
	if wx >= -130.8 and wx <= -117.2 and wz >= -132.5 and wz <= -120.5:
		return false
	if wx >= -110.8 and wx <= -97.2 and wz >= -132.5 and wz <= -120.5:
		return false
	if wx >= -126.5 and wx <= -121.5 and wz >= -144.0 and wz <= -130.0:
		return false
	if wx >= -106.5 and wx <= -101.5 and wz >= -144.0 and wz <= -130.0:
		return false
	if wx >= -139.5 and wx <= -130.0 and wz >= -172.5 and wz <= -152.5:
		return false
	if wx >= -135.5 and wx <= -115.5 and wz >= -174.5 and wz <= -152.5:
		return false
	# Keep Cho Thi Tran Truong Sa hall, North entry forecourt & South veranda slab clear (preserves shade Bang Vuong at (-84, -162)!)
	if wx >= -93.5 and wx <= -72.5 and wz >= -192.5 and wz <= -170.5:
		return false
	if wx >= -91.0 and wx <= -75.0 and wz >= -172.5 and wz <= -166.8:
		return false
	# Keep Wave 2/5 military bases, expanded missile defense batteries, Helipad H & CommanderJeep spawn clear of trees
	if wx >= 146.5 and wx <= 249.0 and wz >= -248.5 and wz <= -147.5:
		return false
	if wx >= -250.0 and wx <= -192.0 and wz >= -302.0 and wz <= -258.0:
		return false
	if wx >= 192.0 and wx <= 250.0 and wz >= -302.0 and wz <= -254.0:
		return false
	if wx >= 140.0 and wx <= 198.0 and wz >= -149.0 and wz <= -119.0:
		return false
	# Keep Wave 4 AEW&C Command Bunker (Plot P5) & South concrete approach walkway clear of trees
	if wx >= -50.0 and wx <= 10.0 and wz >= -397.0 and wz <= -362.0:
		return false
	if wx >= -24.0 and wx <= -16.0 and wz >= -362.0 and wz <= -357.0:
		return false
	# Keep QRA Fighter Alert Complex (Lot P-I), North QRA Connecting Taxiway & Open Sliding Gate Leaves clear of trees
	if wx >= 24.0 and wx <= 94.0 and wz >= -394.5 and wz <= -358.5:
		return false
	if wx >= 49.0 and wx <= 71.0 and wz >= -361.0 and wz <= -337.0:
		return false
	if wx >= 39.2 and wx <= 80.8 and wz >= -349.5 and wz <= -347.8:
		return false
	# Keep V7.1.1 SE Lighthouse Cape (216, -138), stone terrace & SE coastal walkway clear of procedural trees
	var dx_lh := wx - 216.0
	var dz_lh := wz + 138.0
	if dx_lh * dx_lh + dz_lh * dz_lh < 14.5 * 14.5:
		return false
	if wx >= 201.5 and wx <= 238.5 and wz >= -150.5 and wz <= -121.0:
		return false
	if wx >= 134.5 and wx <= 207.5 and wz >= -151.0 and wz <= -146.0:
		return false
	# Keep East Ring SE Spur (X[136..143], Z[-172..-149.8]) & Bastion-P SE Concrete Spur (X[137..143], Z[-149.8..-138.0]) clear!
	if wx >= 134.5 and wx <= 145.0 and wz >= -173.5 and wz <= -136.5:
		return false
	# Keep V7.1.1 Bang Vuong Mini-Garden paved courtyard (86, -192) clear of random trees (centerpiece planted explicitly!)
	if wx >= 76.0 and wx <= 96.0 and wz >= -201.5 and wz <= -182.5:
		return false
	# Keep Offshore Oil & Gas Operations HQ slab, North Granite Apron, Fuel Skid & East Sidewalk (X[132.8..136.0]) clear of trees
	if wx >= 105.5 and wx <= 137.5 and wz >= -227.8 and wz <= -205.0:
		return false
	var dx_hp := wx - 128.0
	var dz_hp := wz + 266.0
	if dx_hp * dx_hp + dz_hp * dz_hp < 16.0 * 16.0:
		return false
	var dx_jp := wx - 108.0
	var dz_jp := wz + 135.0
	if dx_jp * dx_jp + dz_jp * dz_jp < 6.0 * 6.0:
		return false
	if not _is_clear_of_kamaz_and_furniture(wx, wz, 2.6, 2.6):
		return false
	return true


func _is_clear_of_kamaz_and_furniture(wx: float, wz: float, min_kamaz_dist: float = 2.6, min_furn_dist: float = 2.6) -> bool:
	var p2 := Vector2(wx, wz)
	if _dist_to_kamaz_sq(p2) < min_kamaz_dist * min_kamaz_dist:
		return false
	var f2 := min_furn_dist * min_furn_dist
	for sf in AVENUE_STREET_FURNITURE_2D:
		if p2.distance_squared_to(sf) < f2:
			return false
	return true


static func _dist_to_segment_sq(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_squared_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_squared_to(a + ab * t)


func _is_clear_for_grass(wx: float, wz: float) -> bool:
	# Must stay inside the flat island green grass plateau (strictly inside seawall stone coping t <= 0.882)
	if OceanPhysics.get_normalized_island_t(wx, wz) > 0.882:
		return false

	# 1. Central Parade Plaza concrete (x in [-57, 57], z in [-232, -108]) + 1m margin
	if wx >= -58.0 and wx <= 58.0 and wz >= -233.0 and wz <= -107.0:
		return false
	# 2. Airfield Apron, Runway 09/27, Hangar, ATC, Helipad H & MeteoStation (x in [-182, 182], z in [-348, -254])
	if wx >= -182.5 and wx <= 182.5 and wz >= -348.5 and wz <= -253.5:
		return false
	# 3. 1.05km Red Perimeter Jogging Track (half_w=1.8m + 1.0m margin -> 2.8m)
	var p2 := Vector2(wx, wz)
	var n_jog := JOG_TRACK_POINTS.size()
	for ji in range(n_jog):
		if _dist_to_segment_sq(p2, JOG_TRACK_POINTS[ji], JOG_TRACK_POINTS[(ji + 1) % n_jog]) < 2.8 * 2.8:
			return false

	# 4. Commander Residence expanded 32x30m compound (X[103..135], Z[-142..-112])
	if wx >= 102.5 and wx <= 135.5 and wz >= -142.5 and wz <= -111.5:
		return false

	# 5. Main Island Paved Roads, Forecourts & Causeways (truong_sa_island.gd)
	if wx >= -193.0 and wx <= -56.5 and wz >= -200.5 and wz <= -191.5:
		return false
	if wx >= 56.5 and wx <= 77.0 and wz >= -200.5 and wz <= -191.5:
		return false
	if wx >= 68.0 and wx <= 77.0 and wz >= -193.0 and wz <= -171.0:
		return false
	if wx >= 68.0 and wx <= 144.0 and wz >= -180.0 and wz <= -171.0:
		return false
	# Full East Ring Road (North Z[-233.5..-199.5] + Mid + SE Spur) & Brigade 147 West Gate Flare (Z[-199.5..-186.5])
	if wx >= 135.2 and wx <= 143.8 and wz >= -234.2 and wz <= -171.0:
		return false
	if wx >= 142.2 and wx <= 150.2 and wz >= -199.3 and wz <= -184.7:
		return false
	# Oil & Gas & Aviation Blvd (X[57..143], Z[-233.5..-226.5]), P6 Flare (X[71.5..80.5], Z[-234.5..-233.0]) & KamAZ Fuel Bay
	if wx >= 56.2 and wx <= 143.8 and wz >= -234.4 and wz <= -225.6:
		return false
	if wx >= 70.8 and wx <= 81.2 and wz >= -235.2 and wz <= -232.2:
		return false
	if wx >= 125.2 and wx <= 137.2 and wz >= -234.2 and wz <= -224.5:
		return false
	# S-400 NW & NE Military Technical Spurs, E-W Links & Gate Stubs
	if wx >= -195.5 and wx <= -187.7 and wz >= -283.8 and wz <= -243.6:
		return false
	if wx >= -203.6 and wx <= -192.8 and wz >= -247.8 and wz <= -243.6:
		return false
	if wx >= 187.7 and wx <= 195.5 and wz >= -281.8 and wz <= -244.7:
		return false
	if wx >= 142.2 and wx <= 194.3 and wz >= -248.2 and wz <= -244.8:
		return false
	if wx >= 137.2 and wx <= 143.8 and wz >= -248.2 and wz <= -232.8:
		return false
	# Bang Vuong Mini-Garden courtyard + entry footpaths (86, -192) & Pagoda courtyard pad (118, -192)
	if wx >= 77.5 and wx <= 94.5 and wz >= -200.5 and wz <= -183.5:
		return false
	if wx >= 83.0 and wx <= 89.0 and wz >= -184.5 and wz <= -178.5:
		return false
	if wx >= 75.5 and wx <= 78.5 and wz >= -194.8 and wz <= -189.2:
		return false
	if wx >= 93.5 and wx <= 96.5 and wz >= -194.8 and wz <= -189.2:
		return false
	if wx >= 95.0 and wx <= 132.2 and wz >= -204.2 and wz <= -178.5:
		return false
	# Radar pad & forecourt (-64, -226)
	if wx >= -73.0 and wx <= -56.5 and wz >= -233.5 and wz <= -215.0:
		return false
	# Commander Jeep Driveway (X[57..103], Z[-137.4..-132.8]) & shortened pedestrian walkway (X[57..103], Z[-128..-121])
	if wx >= 56.5 and wx <= 104.0 and wz >= -138.2 and wz <= -132.0:
		return false
	if wx >= 56.5 and wx <= 104.0 and wz >= -129.0 and wz <= -120.0:
		return false
	# Plaza-to-Airfield N-S connector (relocated to center x=+24.0!) & Air Terminal Landside Forecourt + Passenger Gate walkway
	if wx >= 16.5 and wx <= 31.5 and wz >= -255.5 and wz <= -231.5:
		return false
	if wx >= 62.0 and wx <= 90.0 and wz >= -247.0 and wz <= -233.0:
		return false
	if wx >= 71.0 and wx <= 81.0 and wz >= -255.0 and wz <= -246.0:
		return false
	if wx >= 5.0 and wx <= 23.0 and wz >= -110.0:
		return false
	if wx >= -30.0 and wx <= -18.0 and wz >= -110.0:
		return false

	# 6. Town Paved Roads, Courtyards, Fishing Quay & ALL Building Footprints (fishing_lock_and_town.gd)
	if wx >= -146.8 and wx <= -137.2 and wz >= -227.5 and wz <= -147.5:
		return false
	# Coastal Promenade + SW Coastal Promenade -> Plaza SW Connector (X[-80.0..-57.0], Z[-148.5..-142.5])
	if wx >= -233.5 and wx <= -56.2 and wz >= -149.5 and wz <= -141.7:
		return false
	if wx >= -193.0 and wx <= -175.0 and wz >= -205.0 and wz <= -187.0:
		return false
	# Expanded Primary & Middle School Courtyard (v7.9.2: X[-170..-116], Z[-245..-227])
	if wx >= -171.0 and wx <= -115.0 and wz >= -246.0 and wz <= -226.0:
		return false
	# West Town Cultural Hall + Relocated Volleyball Court + Open-Air Canteen Plaza & Extended Solar Park Connector
	if wx >= -254.0 and wx <= -208.0 and wz >= -231.0 and wz <= -188.0:
		return false
	if wx >= -245.8 and wx <= -238.7 and wz >= -238.2 and wz <= -229.2:
		return false
	if wx >= -254.8 and wx <= -251.0 and wz >= -249.0 and wz <= -229.2:
		return false
	# Unified Culture Cluster East Spur (X[-209..-203], Z[-244..-148.5]), West Lane, Cross-N & Cross-S
	if wx >= -233.5 and wx <= -226.5 and wz >= -184.0 and wz <= -147.5:
		return false
	if wx >= -209.8 and wx <= -202.2 and wz >= -244.8 and wz <= -147.7:
		return false
	if wx >= -209.8 and wx <= -175.2 and wz >= -210.3 and wz <= -202.7:
		return false
	if wx >= -233.3 and wx <= -175.2 and wz >= -189.8 and wz <= -182.2:
		return false
	# 8 Civilian House 2.6m concrete access paths (#1, #2, #3, #4, #5, #6, #8, #9)
	if _is_in_civilian_house_path(wx, wz, 0.6):
		return false
	# Fishing Lock Ramp & Quay
	if wx >= -247.0 and wx <= -146.0 and wz >= -145.5:
		return false
	# 11 Civilian Houses (#1..#6 + #7..#11) & front entry walkways (strictly outside footprints & porches)
	if wx >= -110.8 and wx <= -97.2 and wz >= -223.5 and wz <= -211.5:
		return false
	if wx >= -130.8 and wx <= -117.2 and wz >= -223.5 and wz <= -211.5:
		return false
	if wx >= -174.8 and wx <= -161.2 and wz >= -223.5 and wz <= -211.5:
		return false
	if wx >= -110.8 and wx <= -97.2 and wz >= -178.5 and wz <= -166.5:
		return false
	if wx >= -174.8 and wx <= -161.2 and wz >= -178.5 and wz <= -166.5:
		return false
	if wx >= -207.6 and wx <= -195.2 and wz >= -202.8 and wz <= -189.2:
		return false
	if wx >= -223.2 and wx <= -208.2 and wz >= -178.5 and wz <= -165.5:
		return false
	if wx >= -194.8 and wx <= -181.2 and wz >= -178.5 and wz <= -166.5:
		return false
	if wx >= -194.8 and wx <= -181.2 and wz >= -223.5 and wz <= -211.5:
		return false
	if wx >= -130.8 and wx <= -117.2 and wz >= -132.5 and wz <= -120.5:
		return false
	if wx >= -110.8 and wx <= -97.2 and wz >= -132.5 and wz <= -120.5:
		return false
	if wx >= -126.5 and wx <= -121.5 and wz >= -144.0 and wz <= -130.0:
		return false
	if wx >= -106.5 and wx <= -101.5 and wz >= -144.0 and wz <= -130.0:
		return false
	# Medical Clinic Concrete Yard (X[-138.2..-131.0], Z[-171..-154]) & Expanded Emergency Bay (X[-131..-118], Z[-163..-154])
	if wx >= -139.0 and wx <= -130.2 and wz >= -171.8 and wz <= -153.2:
		return false
	if wx >= -135.0 and wx <= -115.5 and wz >= -174.5 and wz <= -153.2:
		return false
	# Wave 2 Plot P-B Vegetable Garden (X[-202..-172], Z[-244..-224]) & Wave 1 Substations TBA-1/2/3 (old (-94,-246) garden removed -> grass regrows!)
	if wx >= -203.2 and wx <= -170.8 and wz >= -245.2 and wz <= -222.8:
		return false
	if wx >= -233.2 and wx <= -226.8 and wz >= -246.5 and wz <= -241.5:
		return false
	if wx >= 88.2 and wx <= 94.8 and wz >= -238.0 and wz <= -233.0:
		return false
	if wx >= 142.8 and wx <= 147.6 and wz >= -175.2 and wz <= -168.8:
		return false
	if wx >= -253.0 and wx <= -231.0 and wz >= -254.0 and wz <= -236.0:
		return false
	if wx >= -59.0 and wx <= -34.0 and wz >= -180.5 and wz <= -163.5:
		return false
	# Cho Thi Tran Truong Sa hall, North entry forecourt & South veranda slab (preserves shade Bang Vuong at (-84, -162)!)
	if wx >= -93.5 and wx <= -72.5 and wz >= -192.5 and wz <= -170.5:
		return false
	if wx >= -91.0 and wx <= -75.0 and wz >= -172.5 and wz <= -166.8:
		return false

	# 7. Marine Brigade 147 Concrete Apron & Expanded Wave 5 Missile Battery Compounds (marine_base_and_defense.gd)
	if wx >= 147.5 and wx <= 246.5 and wz >= -246.0 and wz <= -150.0:
		return false
	if wx >= -250.0 and wx <= -192.0 and wz >= -302.0 and wz <= -258.0:
		return false
	if wx >= 192.0 and wx <= 250.0 and wz >= -302.0 and wz <= -254.0:
		return false
	if wx >= 140.0 and wx <= 198.0 and wz >= -149.0 and wz <= -119.0:
		return false
	# 8. Wave 4 AEW&C Command Bunker Compound (Plot P5) & South concrete walkway connector (aewc_bunker_exterior.gd)
	if wx >= -50.0 and wx <= 10.0 and wz >= -397.0 and wz <= -362.0:
		return false
	if wx >= -24.0 and wx <= -16.0 and wz >= -362.0 and wz <= -357.0:
		return false
	# 8B. QRA Fighter Alert Complex (Lot P-I), North QRA Connecting Taxiway & Open Sliding Gate Rails/Leaves
	if wx >= 24.0 and wx <= 94.0 and wz >= -394.5 and wz <= -358.5:
		return false
	if wx >= 49.0 and wx <= 71.0 and wz >= -361.0 and wz <= -337.0:
		return false
	if wx >= 39.2 and wx <= 80.8 and wz >= -349.5 and wz <= -347.8:
		return false
	# 9. SE Lighthouse Cape Stone Terrace (216, -138), SE Coastal Walkway, East Ring SE Spur & Bastion-P SE Concrete Spur
	if wx >= 202.5 and wx <= 236.8 and wz >= -148.2 and wz <= -122.4:
		return false
	if wx >= 135.8 and wx <= 207.5 and wz >= -150.3 and wz <= -146.9:
		return false
	if wx >= 135.2 and wx <= 143.8 and wz >= -172.8 and wz <= -137.2:
		return false
	# 10. Offshore Oil & Gas Operations HQ slab, North Granite Apron, Fuel Skid & East Sidewalk (X[132.8..136.0])
	if wx >= 106.5 and wx <= 136.8 and wz >= -227.4 and wz <= -205.6:
		return false
	return true


# ==============================================================================
# V4.0 WAVE 5: FLIGHT-SAFE ROADSIDE AVENUE & FLOWER-BED CLEARANCE GUARDS
# ==============================================================================

static func is_in_casa212_corridor(wx: float, wz: float) -> bool:
	# STRICT FLIGHT SAFETY RULE: ZERO tall trees inside CASA-212 Runway 09/27 approach corridor!
	return absf(wz - (-326.0)) < 24.0 and (wx < -165.0 or wx > 165.0)


static func _is_in_worker1_welcome_zone(wx: float, wz: float) -> bool:
	# Keep West Port Causeway & Monumental Welcome Arch (-24, -106) 100% unobstructed for Worker 1
	return wx >= -34.0 and wx <= -14.0 and wz >= -114.0 and wz <= -44.0


static func _is_in_civilian_house_path(wx: float, wz: float, pad: float = 0.0) -> bool:
	# 8 Civilian House 2.6m concrete access paths (#1, #2, #3, #4, #5, #6, #8, #9) synced 1:1 with fishing_lock_and_town.gd
	# #1: X[-105.3..-102.7], Z[-213.5..-199.5] & #4: X[-105.3..-102.7], Z[-192.5..-176.5]
	if wx >= -105.3 - pad and wx <= -102.7 + pad:
		if (wz >= -213.5 - pad and wz <= -199.5 + pad) or (wz >= -192.5 - pad and wz <= -176.5 + pad):
			return true
	# #2: X[-125.3..-122.7], Z[-213.5..-199.5]
	if wx >= -125.3 - pad and wx <= -122.7 + pad and wz >= -213.5 - pad and wz <= -199.5 + pad:
		return true
	# #3: X[-169.3..-166.7], Z[-213.5..-199.5] & #5: X[-169.3..-166.7], Z[-192.5..-176.5]
	if wx >= -169.3 - pad and wx <= -166.7 + pad:
		if (wz >= -213.5 - pad and wz <= -199.5 + pad) or (wz >= -192.5 - pad and wz <= -176.5 + pad):
			return true
	# #6: X[-197.5..-192.0], Z[-197.3..-194.7]
	if wx >= -197.5 - pad and wx <= -192.0 + pad and wz >= -197.3 - pad and wz <= -194.7 + pad:
		return true
	# #8: X[-189.3..-186.7], Z[-183.0..-176.5] & #9: X[-189.3..-186.7], Z[-213.5..-209.5]
	if wx >= -189.3 - pad and wx <= -186.7 + pad:
		if (wz >= -183.0 - pad and wz <= -176.5 + pad) or (wz >= -213.5 - pad and wz <= -209.5 + pad):
			return true
	return false


static func _is_in_house_driveway(wx: float, wz: float) -> bool:
	# Civilian House #1..#6, #8, #9 concrete paths & driveways linking doors to road openings
	return _is_in_civilian_house_path(wx, wz, 1.5)


static func _dist_to_kamaz_sq(p2: Vector2) -> float:
	var best := INF
	var n := KAMAZ_ROUTE_2D.size()
	for i in range(n):
		best = minf(best, _dist_to_segment_sq(p2, KAMAZ_ROUTE_2D[i], KAMAZ_ROUTE_2D[(i + 1) % n]))
	return best


func _is_clear_for_avenue_tree(wx: float, wz: float, min_tree_sep: float = 5.0, allow_promenade_south_strip: bool = false) -> bool:
	if is_in_casa212_corridor(wx, wz):
		return false
	if _is_in_worker1_welcome_zone(wx, wz):
		return false
	if OceanPhysics.get_normalized_island_t(wx, wz) > 0.888:
		return false
	if OceanPhysics.sample_truong_sa_terrain_y(wx, wz) < 2.30:
		return false
	if OceanPhysics.is_inside_chief_house_reserve(wx, wz, 5.5):
		return false
	if _is_in_house_driveway(wx, wz):
		return false

	# Keep CommanderJeep parking pad (108, -135) strictly clear
	var dx_jp := wx - 108.0
	var dz_jp := wz + 135.0
	if dx_jp * dx_jp + dz_jp * dz_jp < 6.5 * 6.5:
		return false

	# Keep all paved roads, plazas, buildings, Jog Track & military bases clear
	if allow_promenade_south_strip and wx >= -245.0 and wx <= -146.0 and wz >= -142.0 and wz <= -139.6:
		# Strip between Coastal Promenade South edge (-143.5) and Fishing Quay North edge (-138.0)
		# Only exclude the Fishing Lock concrete ramp x in [-193.5, -178.5]
		if wx >= -193.5 and wx <= -178.5:
			return false
	else:
		if not _is_clear_for_grass(wx, wz):
			return false

	var p2 := Vector2(wx, wz)
	# Strictly >= 5.0m from all building doorways & returns
	for dw in AVENUE_DOORWAYS_2D:
		if p2.distance_squared_to(dw) < 5.0 * 5.0:
			return false
	# Strictly >= 5.0m from all streetlamps, utility poles, propaganda boards, benches & markers
	for sf in AVENUE_STREET_FURNITURE_2D:
		if p2.distance_squared_to(sf) < 5.0 * 5.0:
			return false
	# Strictly >= 4.5m from Kamaz 6x6 autonomous truck route
	if _dist_to_kamaz_sq(p2) < 4.5 * 4.5:
		return false
	# Strictly >= min_tree_sep from all existing & previously added trees
	var sep2 := min_tree_sep * min_tree_sep
	for tr in _tree_roots_2d:
		if p2.distance_squared_to(tr) < sep2:
			return false
	return true


func _is_clear_for_flower_bed(wx: float, wz: float, yaw: float) -> bool:
	if is_in_casa212_corridor(wx, wz):
		return false
	if _is_in_worker1_welcome_zone(wx, wz):
		return false
	if OceanPhysics.is_inside_chief_house_reserve(wx, wz, 3.0):
		return false
	var dx_jp := wx - 108.0
	var dz_jp := wz + 135.0
	if dx_jp * dx_jp + dz_jp * dz_jp < 5.2 * 5.2:
		return false

	# Check center AND both strip tips (+-0.95m along local +X) so hedges never poke onto roads or driveways!
	var axis := Vector2(cos(yaw), -sin(yaw))
	for s: float in [-0.95, 0.0, 0.95]:
		var sx := wx + axis.x * s
		var sz := wz + axis.y * s
		if _is_in_worker1_welcome_zone(sx, sz) or _is_in_house_driveway(sx, sz):
			return false
		if not _is_clear_for_grass(sx, sz):
			return false
		if OceanPhysics.sample_truong_sa_terrain_y(sx, sz) < 2.34:
			return false

	var p2 := Vector2(wx, wz)
	for dw in AVENUE_DOORWAYS_2D:
		if p2.distance_squared_to(dw) < 4.5 * 4.5:
			return false
	for sf in AVENUE_STREET_FURNITURE_2D:
		if p2.distance_squared_to(sf) < 2.2 * 2.2:
			return false
	if _dist_to_kamaz_sq(p2) < 4.0 * 4.0:
		return false
	for tr in _tree_roots_2d:
		if p2.distance_squared_to(tr) < 1.55 * 1.55:
			return false
	return true


# ==============================================================================
# SHARED TREE INSTANCE APPENDERS (+0 DRAW CALLS FOR ALL ROADSIDE AVENUE TREES!)
# ==============================================================================

func _append_bang_vuong_tree(wx: float, wz: float, wy: float, sc: float, yaw: float, shadow_y: float = NAN) -> void:
	var tilt_x := _rng.randf_range(-0.04, 0.04)
	var tilt_z := _rng.randf_range(-0.04, 0.04)
	var tree_basis := Basis.from_euler(Vector3(tilt_x, yaw, tilt_z)).scaled(Vector3(sc, sc, sc))
	var root_pos := Vector3(wx, wy, wz)

	_bv_trunk_xf.append(Transform3D(tree_basis, root_pos))
	_bv_canopy_xf.append(Transform3D(tree_basis, root_pos))
	_bv_canopy_col.append(Color(
		_rng.randf_range(0.91, 1.08),
		_rng.randf_range(0.94, 1.07),
		_rng.randf_range(0.88, 1.04)
	))
	_add_trunk_collider(wx, wz, 0.44, 3.0, wy)
	var sy := wy if is_nan(shadow_y) else shadow_y
	if sy >= 2.30:
		_append_contact_shadow(wx, sy, wz, 2.05 * sc, 2.05 * sc, yaw, 1.0)

	# 6 hanging square lantern fruits tucked cleanly under umbrella boughs
	for fi in range(6):
		var fa := (float(fi) / 6.0) * TAU + yaw + _rng.randf_range(-0.18, 0.18)
		var fr := _rng.randf_range(1.25, 2.25) * sc
		_bv_fruit_xf.append(Transform3D(
			Basis.from_euler(Vector3(0.0, fa, 0.0)).scaled(Vector3.ONE * sc),
			Vector3(wx + cos(fa) * fr, wy + 2.75 * sc, wz + sin(fa) * fr)
		))

	# 14 nocturnal Hoa Bang Vuong glowing star-burst blossoms crowning the outer canopy rim
	for bi in range(14):
		var ba := (float(bi) / 14.0) * TAU + _rng.randf_range(-0.18, 0.18)
		var br := _rng.randf_range(1.85, 3.20) * sc
		var by := _rng.randf_range(3.55, 5.05) * sc
		var fsc := _rng.randf_range(0.86, 1.28) * sc
		_bv_flower_xf.append(Transform3D(
			Basis.from_euler(Vector3(_rng.randf_range(-0.25, 0.25), ba, _rng.randf_range(-0.25, 0.25))).scaled(Vector3.ONE * fsc),
			Vector3(wx + cos(ba) * br, wy + by, wz + sin(ba) * br)
		))
		_bv_flower_col.append(Color(1.0, _rng.randf_range(0.88, 1.0), _rng.randf_range(0.93, 1.0)))


func _append_phong_ba_tree(wx: float, wz: float, wy: float, sc: float, yaw: float) -> void:
	var b := Basis(Vector3.UP, yaw).scaled(Vector3(sc * _rng.randf_range(0.92, 1.10), sc, sc * _rng.randf_range(0.92, 1.10)))
	var root_pos := Vector3(wx, wy, wz)
	_pb_trunk_xf.append(Transform3D(b, root_pos))
	_pb_crown_xf.append(Transform3D(b, root_pos))
	_add_trunk_collider(wx, wz, 0.30 * clampf(sc, 0.65, 1.15), 2.5, wy)
	if wy >= 2.30:
		_append_contact_shadow(wx, wy, wz, 1.55 * sc, 1.55 * sc, yaw, 0.86)
	_pb_crown_col.append(Color(
		_rng.randf_range(0.90, 1.08),
		_rng.randf_range(0.94, 1.07),
		_rng.randf_range(0.92, 1.08)
	))


func _append_phi_lao_tree(wx: float, wz: float, wy: float, sc: float, yaw: float) -> void:
	var b := Basis.from_euler(Vector3(_rng.randf_range(-0.05, 0.05), yaw, _rng.randf_range(-0.05, 0.05))).scaled(Vector3.ONE * sc)
	var root_pos := Vector3(wx, wy, wz)
	_pl_trunk_xf.append(Transform3D(b, root_pos))
	_pl_crown_xf.append(Transform3D(b, root_pos))
	_add_trunk_collider(wx, wz, 0.26, 3.0, wy)
	if wy >= 2.30:
		_append_contact_shadow(wx, wy, wz, 1.65 * sc, 1.65 * sc, yaw, 0.88)
	_pl_crown_col.append(Color(
		_rng.randf_range(0.86, 1.06),
		_rng.randf_range(0.92, 1.08),
		_rng.randf_range(0.88, 1.06)
	))


func _append_coconut_tree(wx: float, wz: float, wy: float, sc: float, yaw: float) -> void:
	var b := Basis.from_euler(Vector3(0.0, yaw, 0.0)).scaled(Vector3.ONE * sc)
	_coc_trunk_xf.append(Transform3D(b, Vector3(wx, wy, wz)))
	_add_trunk_collider(wx, wz, 0.32, 3.0, wy)
	if wy >= 2.30:
		_append_contact_shadow(wx, wy, wz, 1.60 * sc, 1.60 * sc, yaw, 0.84)
	# Curved trunk tip at local (1.22, 7.55, 0.0) rotated by yaw
	var tip := Vector3(1.22, 7.52, 0.0).rotated(Vector3.UP, yaw) * sc
	var tip_pos := Vector3(wx + tip.x, wy + tip.y, wz + tip.z)
	_coc_crown_xf.append(Transform3D(b, tip_pos))
	_coc_nut_xf.append(Transform3D(b, tip_pos))
	_coc_crown_col.append(Color(
		_rng.randf_range(0.92, 1.08),
		_rng.randf_range(0.94, 1.08),
		_rng.randf_range(0.88, 1.05)
	))


# ==============================================================================
# 1. CAY BANG VUONG (20 ICONIC TREES + ROADSIDE AVENUE TREES — 24-CARD CROWNS)
# ==============================================================================

func _build_bang_vuong() -> void:
	# Relocated hardcoded trees strictly clear of East Ring Road (138,-208 -> Plot P-C 98,-214),
	# SW Coastal Promenade->Plaza (-60,-142 -> -61.5,-138), and Culture East Spur (-202,-234 -> -214,-242)
	var tree_spots: Array[Vector2] = [
		Vector2(-61.5, -138.0), Vector2(-60.0, -184.0), Vector2(-60.0, -206.0),
		Vector2(65.5, -144.5), Vector2(62.0, -166.0), Vector2(62.0, -212.0),
		Vector2(98.0, -164.0), Vector2(102.0, -210.0), Vector2(131.5, -163.5),
		Vector2(98.0, -214.0), Vector2(-84.0, -162.0), Vector2(-84.0, -208.0),
		Vector2(-114.0, -206.0), Vector2(-156.0, -206.0), Vector2(-156.0, -184.0),
		Vector2(-214.0, -242.0), Vector2(-197.0, -164.0), Vector2(-256.0, -202.0),
		Vector2(-42.0, -104.5), Vector2(46.0, -106.0),
	]

	var gy := OceanPhysics.ISLAND_GROUND_Y
	for sp in tree_spots:
		if not _is_clear_of_kamaz_and_furniture(sp.x, sp.y, 2.6, 2.6):
			continue
		var sc := _rng.randf_range(0.92, 1.24)
		var yaw := _rng.randf_range(0.0, TAU)
		_append_bang_vuong_tree(sp.x, sp.y, gy, sc, yaw)
	# V7.1.1 Centerpiece Cay Bang Vuong in the raised stone planter at BangVuongMiniGarden (86, -192)
	_append_bang_vuong_tree(86.0, -192.0, gy + 0.46, 1.06, 0.45, gy + 0.095)


# ==============================================================================
# 2. CAY PHONG BA (38+ WIND-SCULPTED COASTAL TREES + ROADSIDE SHRUBS)
# ==============================================================================

func _build_phong_ba() -> void:
	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y
	var gy := OceanPhysics.ISLAND_GROUND_Y
	var samples := 64
	for i in range(samples):
		var ang := (float(i) / float(samples)) * TAU + 0.05
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var r := shore_r * 0.862
		var wx := cx + cos(ang) * r
		var wz := cz + sin(ang) * r
		if not _is_clear_for_tree(wx, wz):
			continue
		if is_in_casa212_corridor(wx, wz):
			continue
		if wz > -115.0 and wx > -45.0 and wx < 40.0:
			continue

		var sc := _rng.randf_range(0.84, 1.20)
		# Local -X in Phong Ba mesh leans inland -> orient local +X outward along sea radial angle!
		var yaw := -ang + _rng.randf_range(-0.22, 0.22)
		_append_phong_ba_tree(wx, wz, gy, sc, yaw)


# ==============================================================================
# 3. RUNG PHI LAO (65+ FEATHERY WEEPING CASUARINA WINDBREAKS — ZERO CONES!)
# ==============================================================================

func _build_phi_lao() -> void:
	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y
	var gy := OceanPhysics.ISLAND_GROUND_Y

	# Dense North windbreak belt behind Runway 09/27 & East/West windward rims (70+ trees!)
	var samples := 152
	for i in range(samples):
		var ang := (float(i) / float(samples)) * TAU
		if sin(ang) > 0.38:
			continue
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var r := shore_r * _rng.randf_range(0.79, 0.858)
		var wx := cx + cos(ang) * r
		var wz := cz + sin(ang) * r
		if not _is_clear_for_tree(wx, wz):
			continue
		# Avoid runway approach paths directly West/East of (-170..+170, -326)
		if is_in_casa212_corridor(wx, wz):
			continue

		var sc := _rng.randf_range(0.84, 1.34)
		var yaw := _rng.randf_range(0.0, TAU)
		_append_phi_lao_tree(wx, wz, gy, sc, yaw)


# ==============================================================================
# 4. CAY DUA BIEN (28+ CURVED RINGED COCONUT PALMS + ROADSIDE PALM AVENUES)
# ==============================================================================

func _build_coconut_palms() -> void:
	# Palms colliding with new roads (East Ring N/SE, Bastion-P spur, Oil & Gas Blvd, Culture Spur, Solar Connector) relocated to clear verges
	var spots: Array[Vector2] = [
		Vector2(131.5, -155.5), Vector2(132.5, -144.5), Vector2(108.0, -242.5),
		Vector2(102.0, -164.0), Vector2(74.0, -166.0), Vector2(76.0, -214.0),
		Vector2(-74.0, -152.0), Vector2(-92.0, -152.0), Vector2(-110.0, -152.0),
		Vector2(-156.0, -152.0), Vector2(-176.0, -152.0), Vector2(-199.0, -154.0),
		Vector2(-236.0, -162.0), Vector2(-246.0, -182.0), Vector2(-257.0, -218.0),
		Vector2(-72.0, -116.0), Vector2(-52.0, -102.0), Vector2(54.0, -112.0),
		Vector2(76.0, -116.0), Vector2(92.0, -114.0), Vector2(126.0, -145.5),
		Vector2(86.0, -148.0), Vector2(112.0, -148.5), Vector2(126.0, -152.0),
		# Relocated Plot P-B palms (-174,-232) & (-188,-234) -> South windbreak corners (-178,-219.5) & (-198,-219.5) outside fence!
		Vector2(-132.0, -188.0), Vector2(-178.0, -219.5), Vector2(-198.0, -219.5),
		Vector2(-224.0, -231.5), Vector2(-218.0, -236.0), Vector2(-78.0, -234.0),
		Vector2(96.0, -238.5),
	]

	var gy := OceanPhysics.ISLAND_GROUND_Y
	for sp in spots:
		if not _is_clear_for_tree(sp.x, sp.y):
			continue
		var sc := _rng.randf_range(0.88, 1.24)
		var yaw := _rng.randf_range(0.0, TAU)
		_append_coconut_tree(sp.x, sp.y, gy, sc, yaw)


# ==============================================================================
# 4B. V4.0 WAVE 5: ROADSIDE SHADED TREE AVENUES (~80-90 TREES, +0 DRAW CALLS!)
# ==============================================================================

func _try_add_avenue_tree(
	species: String,
	wx: float,
	wz: float,
	zone_tag: String,
	sc_min: float,
	sc_max: float,
	fixed_yaw: float = NAN,
	allow_promenade_south_strip: bool = false,
	nudge_axis: Vector2 = Vector2.ZERO
) -> bool:
	var px := wx
	var pz := wz
	var ok := _is_clear_for_avenue_tree(px, pz, 5.0, allow_promenade_south_strip)
	if not ok and nudge_axis.length_squared() > 0.01:
		for off: float in [2.5, -2.5, 4.5, -4.5]:
			var tx := wx + nudge_axis.x * off
			var tz := wz + nudge_axis.y * off
			if _is_clear_for_avenue_tree(tx, tz, 5.0, allow_promenade_south_strip):
				px = tx
				pz = tz
				ok = true
				break
	if not ok:
		return false

	var wy := OceanPhysics.sample_truong_sa_terrain_y(px, pz)
	var sc := _rng.randf_range(sc_min, sc_max)
	var yaw := _rng.randf_range(0.0, TAU) if is_nan(fixed_yaw) else fixed_yaw

	match species:
		"bang_vuong":
			_append_bang_vuong_tree(px, pz, wy, sc, yaw)
		"coconut":
			_append_coconut_tree(px, pz, wy, sc, yaw)
		"phong_ba":
			_append_phong_ba_tree(px, pz, wy, sc, yaw)
		"phi_lao":
			_append_phi_lao_tree(px, pz, wy, sc, yaw)
		_:
			return false

	_avenue_trees_added.append({
		"species": species,
		"zone": zone_tag,
		"x": px,
		"y": wy,
		"z": pz,
		"scale": sc,
	})
	return true


func _append_roadside_avenue_trees() -> void:
	_avenue_trees_added.clear()

	# 1. West Main Axis Avenue (z = -202.8 & z = -190.0, x in [-174, -70]):
	#    Alternating Bang Vuong & Dua Bien, strictly >= 5.0m clear of lamps, poles & house doors/driveways!
	var west_north_specs: Array[Array] = [
		[-162.5, "bang_vuong"],
		[-127.0, "coconut"],
		[-107.0, "bang_vuong"],
		[ -98.8, "coconut"],
		[ -86.2, "bang_vuong"],
		[ -77.2, "coconut"],
	]
	for sp in west_north_specs:
		var kind: String = sp[1]
		var smin := 0.90 if kind == "bang_vuong" else 0.94
		var smax := 1.08 if kind == "bang_vuong" else 1.16
		_try_add_avenue_tree(kind, float(sp[0]), -202.8, "west_main_axis_n", smin, smax, NAN, false, Vector2.RIGHT)

	var west_south_specs: Array[Array] = [
		[-165.0, "bang_vuong"],
		[-153.5, "coconut"],
		[-124.5, "bang_vuong"],
		[-114.5, "coconut"],
		[ -99.5, "bang_vuong"],
		[ -89.5, "coconut"],
		[ -73.0, "bang_vuong"],
	]
	for sp in west_south_specs:
		var kind: String = sp[1]
		var smin := 0.90 if kind == "bang_vuong" else 0.94
		var smax := 1.08 if kind == "bang_vuong" else 1.16
		_try_add_avenue_tree(kind, float(sp[0]), -190.0, "west_main_axis_s", smin, smax, NAN, false, Vector2.RIGHT)

	# 2. East Bypass Avenue around Bang Vuong Garden & Pagoda (x = 63.0, x = 66.5, z = -169.4, x = 133.4):
	#    Bang Vuong, Dua Bien & Phong Ba — Garden & Pagoda forecourts wide open, Kamaz z=-153 100% clear!
	var east_bypass_specs: Array[Array] = [
		[ 63.0, -221.5, "coconut",    0.94, 1.14, Vector2.DOWN],
		[ 63.0, -157.5, "coconut",    0.94, 1.14, Vector2.DOWN],
		[ 66.5, -189.0, "coconut",    0.94, 1.14, Vector2.DOWN],
		[ 66.5, -180.5, "bang_vuong", 0.90, 1.06, Vector2.DOWN],
		[ 66.5, -172.0, "phong_ba",   0.86, 1.04, Vector2.DOWN],
		[ 80.5, -169.4, "bang_vuong", 0.90, 1.06, Vector2.RIGHT],
		[ 89.5, -169.4, "coconut",    0.94, 1.14, Vector2.RIGHT],
		[108.5, -169.4, "coconut",    0.94, 1.14, Vector2.RIGHT],
		[116.5, -169.4, "bang_vuong", 0.90, 1.06, Vector2.RIGHT],
		[123.5, -169.4, "phong_ba",   0.86, 1.04, Vector2.RIGHT],
		[133.4, -182.5, "coconut",    0.94, 1.14, Vector2.DOWN],
		[133.4, -190.5, "phong_ba",   0.84, 1.00, Vector2.DOWN],
		[133.4, -198.5, "coconut",    0.94, 1.14, Vector2.DOWN],
	]
	for sp in east_bypass_specs:
		_try_add_avenue_tree(sp[2], float(sp[0]), float(sp[1]), "east_bypass", float(sp[3]), float(sp[4]), NAN, false, sp[5])

	# 3. Commander Residence Promenade (z = -139.6 North of Jeep driveway & z = -118.4 South of walkway, x in [65, 96]):
	#    Shaded Coconut Palm avenue — strictly clear of concrete Jeep driveway Z[-137.4..-132.8] & Residence reserve!
	for cx in [67.0, 75.5, 84.0, 92.5]:
		_try_add_avenue_tree("coconut", cx, -139.6, "residence_promenade_n", 0.96, 1.18, NAN, false, Vector2.RIGHT)
	for cx in [66.5, 83.5, 95.5]:
		_try_add_avenue_tree("coconut", cx, -118.4, "residence_promenade_s", 0.96, 1.18, NAN, false, Vector2.RIGHT)

	# 4. New Airfield Gate Entrance (x = 14.8 & x = 33.2, z = -237.5, -244.5):
	#    4 Tall ceremonial Coconut Palms framing both sides of the relocated Airfield Gate driveway!
	_try_add_avenue_tree("coconut", 14.8, -237.5, "airfield_gate", 1.12, 1.24, PI * 0.88)
	_try_add_avenue_tree("coconut", 14.8, -244.5, "airfield_gate", 1.14, 1.26, PI * 0.94)
	_try_add_avenue_tree("coconut", 33.2, -237.5, "airfield_gate", 1.12, 1.24, 0.14)
	_try_add_avenue_tree("coconut", 33.2, -244.5, "airfield_gate", 1.14, 1.26, -0.08)

	# 5. Town North-South Avenue (x = -149.2 & x = -135.8, z in [-224, -152]):
	#    Bang Vuong & Dua Bien — strictly clear of Medical Clinic, Primary School, E-W Spine, lamps & poles!
	var town_ns_specs: Array[Array] = [
		[-149.2, -214.0, "bang_vuong", 0.90, 1.06],
		[-150.5, -182.0, "coconut",    0.94, 1.14],
		[-149.2, -172.0, "coconut",    0.94, 1.14],
		[-135.8, -223.5, "coconut",    0.94, 1.14],
		[-135.8, -216.0, "bang_vuong", 0.90, 1.06],
		[-135.8, -204.4, "coconut",    0.94, 1.14],
		[-135.8, -177.8, "bang_vuong", 0.90, 1.06],
		[-135.8, -161.6, "coconut",    0.94, 1.14],
	]
	for sp in town_ns_specs:
		_try_add_avenue_tree(sp[2], float(sp[0]), float(sp[1]), "town_ns_avenue", float(sp[3]), float(sp[4]), NAN, false, Vector2.DOWN)

	# 6. Town Coastal Promenade (z = -150.8 Coconut Palms & z = -140.4 low Phong Ba shrubs):
	#    Interleaves seamlessly with existing palms along North verge & keeps ocean panorama wide open on South!
	for cx in [-222.5, -214.0, -191.5, -166.0, -128.0, -119.0, -101.0, -83.0]:
		_try_add_avenue_tree("coconut", cx, -150.8, "coastal_promenade_n", 0.95, 1.18, NAN, false, Vector2.RIGHT)
	for cx in [-207.0, -175.0, -161.8, -146.5, -131.0, -116.5]:
		# Low coastal Phong Ba shrubs (scale 0.62-0.74) leaning gently inland (-PI*0.5 -> local -X points -Z inland!)
		_try_add_avenue_tree("phong_ba", cx, -140.4, "coastal_promenade_s", 0.62, 0.74, -PI * 0.5 + _rng.randf_range(-0.22, 0.22), true, Vector2.RIGHT)

	# 7A. West Town Lanes (x = -235.5, -225.2, -201.5):
	var west_lanes_specs: Array[Array] = [
		[-235.5, -228.0, "coconut",    0.92, 1.12],
		[-235.5, -205.5, "bang_vuong", 0.88, 1.04],
		[-235.5, -184.5, "coconut",    0.92, 1.12],
		[-225.2, -231.5, "coconut",    0.92, 1.12],
		[-225.2, -196.5, "bang_vuong", 0.88, 1.04],
		[-225.2, -158.0, "phong_ba",   0.82, 0.98],
		[-201.5, -225.5, "coconut",    0.92, 1.12],
		[-201.5, -213.5, "phong_ba",   0.82, 0.98],
		[-201.5, -177.5, "bang_vuong", 0.88, 1.04],
		[-201.5, -165.5, "coconut",    0.92, 1.12],
	]
	for sp in west_lanes_specs:
		_try_add_avenue_tree(sp[2], float(sp[0]), float(sp[1]), "west_town_lanes", float(sp[3]), float(sp[4]), NAN, false, Vector2.DOWN)

	# 7B. 1.05km Perimeter Jogging Track (North z = -361.2 & South z = -245.5):
	#     STRICTLY OUTSIDE CASA-212 Runway 09/27 approach corridor (|z - (-326)| < 24 at |x| > 165)!
	#     Phong Ba along North track orient leaning North (-PI*0.5) so zero boughs overhang the red track!
	var jog_north_specs: Array[Array] = [
		[-134.0, "phi_lao"],
		[-102.0, "phong_ba"],
		[ -64.0, "phi_lao"],
		[  18.0, "phi_lao"],
		[ 100.0, "phi_lao"],
		[ 134.0, "phong_ba"],
	]
	for sp in jog_north_specs:
		var kind: String = sp[1]
		var smin := 0.88 if kind == "phi_lao" else 0.82
		var smax := 1.14 if kind == "phi_lao" else 0.98
		var fyaw := (-PI * 0.5 + _rng.randf_range(-0.25, 0.25)) if kind == "phong_ba" else NAN
		_try_add_avenue_tree(kind, float(sp[0]), -361.2, "jog_track_north", smin, smax, fyaw, false, Vector2.RIGHT)

	var jog_south_specs: Array[Array] = [
		[-162.5, -244.5, "coconut",    0.92, 1.14],
		[-120.5, -244.5, "phong_ba",   0.84, 1.02],
		[ -62.0, -245.5, "phong_ba",   0.84, 1.02],
		[ -40.0, -245.5, "bang_vuong", 0.90, 1.08],
		[  -5.5, -245.5, "coconut",    0.94, 1.14],
		[  45.0, -245.5, "bang_vuong", 0.90, 1.08],
		[  96.0, -245.5, "bang_vuong", 0.90, 1.08],
		[ 124.0, -245.5, "coconut",    0.94, 1.14],
	]
	for sp in jog_south_specs:
		_try_add_avenue_tree(sp[2], float(sp[0]), float(sp[1]), "jog_track_south", float(sp[3]), float(sp[4]), NAN, false, Vector2.RIGHT)


func _finalize_tree_multimeshes() -> void:
	# 1. Bang Vuong (+0 DC from roadside avenue trees!)
	var bv_trunk_mesh := build_bang_vuong_trunk_mesh()
	var bv_canopy_mesh := build_bang_vuong_canopy_mesh(1.0, 3.95)
	bv_canopy_mesh.surface_set_material(0, _make_wind_mat(
		Color(1.0, 1.0, 1.0),
		Color(0.36, 0.62, 0.26),
		0.10, 1.35, 0.74, 0.18,
		"bang_vuong_leaf.png", 0.44
	))
	var bv_fruit_mesh := build_bang_vuong_fruit_mesh(1.0)
	bv_fruit_mesh.surface_set_material(0, _make_wind_mat(
		Color(0.42, 0.58, 0.24),
		Color(0.50, 0.64, 0.28),
		0.12, 1.65, 0.74, 0.16
	))
	var bv_flower_mesh := build_bang_vuong_flower_mesh(0.34)
	_bang_vuong_flower_mat = _make_wind_mat(
		Color(1.0, 1.0, 1.0),
		Color(1.0, 0.80, 0.92),
		0.13, 1.85, 0.42, 0.28,
		"bang_vuong_flower.png", 0.34, false,
		0.28, 1.35, Color(1.0, 0.80, 0.94)
	)
	bv_flower_mesh.surface_set_material(0, _bang_vuong_flower_mat)

	var canopy_shadow := not (OS.has_feature("ios") or OS.has_feature("mobile"))
	WorldBuilderUtils.create_multimesh(self, "BangVuongTrunks", bv_trunk_mesh, _bv_trunk_xf, true, 560.0)
	WorldBuilderUtils.create_multimesh(self, "BangVuongCanopies", bv_canopy_mesh, _bv_canopy_xf, canopy_shadow, 620.0, _bv_canopy_col)
	_create_chunked_mm("BangVuongFruitsChunks", bv_fruit_mesh, _bv_fruit_xf, 160.0, 120.0)
	_bang_vuong_flowers_holder = _create_chunked_mm("BangVuongFlowersChunks", bv_flower_mesh, _bv_flower_xf, 160.0, 190.0, _bv_flower_col)
	if _bang_vuong_flowers_holder != null:
		_bang_vuong_flowers_holder.visible = false

	# 2. Phong Ba (+0 DC from roadside avenue trees!)
	var pb_trunk_mesh := build_phong_ba_trunk_mesh()
	var pb_crown_mesh := build_phong_ba_canopy_mesh()
	pb_crown_mesh.surface_set_material(0, _make_wind_mat(
		Color(0.74, 0.88, 0.76),
		Color(0.54, 0.74, 0.58),
		0.17, 1.85, 0.78, 0.18,
		"bang_vuong_leaf.png", 0.45
	))
	WorldBuilderUtils.create_multimesh(self, "PhongBaTrunks", pb_trunk_mesh, _pb_trunk_xf, false, 380.0)
	WorldBuilderUtils.create_multimesh(self, "PhongBaCanopies", pb_crown_mesh, _pb_crown_xf, false, 420.0, _pb_crown_col)

	# 3. Phi Lao (+0 DC from roadside avenue trees!)
	var pl_trunk_mesh := build_phi_lao_trunk_mesh()
	var pl_crown_mesh := build_phi_lao_crown_mesh()
	pl_crown_mesh.surface_set_material(0, _make_wind_mat(
		Color(0.90, 0.94, 0.90),
		Color(0.30, 0.54, 0.32),
		0.26, 2.15, 0.80, 0.18,
		"phi_lao_branch.png", 0.38
	))
	WorldBuilderUtils.create_multimesh(self, "PhiLaoTrunks", pl_trunk_mesh, _pl_trunk_xf, true, 440.0)
	WorldBuilderUtils.create_multimesh(self, "PhiLaoCrowns", pl_crown_mesh, _pl_crown_xf, canopy_shadow, 500.0, _pl_crown_col)

	# 4. Coconut Palms (+0 DC from roadside avenue trees!)
	var coc_trunk_mesh := build_coconut_trunk_mesh()
	var coc_crown_mesh := build_palm_fronds_mesh(1.0)
	coc_crown_mesh.surface_set_material(0, _make_wind_mat(
		Color(1.0, 1.0, 1.0),
		Color(0.40, 0.62, 0.26),
		0.22, 1.75, 0.76, 0.18,
		"palm_frond.png", 0.42
	))
	var coc_nut_mesh := build_coconut_cluster_mesh()
	WorldBuilderUtils.create_multimesh(self, "CoconutTrunks", coc_trunk_mesh, _coc_trunk_xf, true, 560.0)
	WorldBuilderUtils.create_multimesh(self, "CoconutFronds", coc_crown_mesh, _coc_crown_xf, canopy_shadow, 620.0, _coc_crown_col)
	_create_chunked_mm("CoconutFruitsChunks", coc_nut_mesh, _coc_nut_xf, 160.0, 130.0)


# ==============================================================================
# 5B. V4.0 WAVE 5: ROADSIDE FLOWER BEDS & ORNAMENTAL HEDGE STRIPS (CHUNKED 120M)
# ==============================================================================

static func build_roadside_hedge_bed_mesh() -> ArrayMesh:
	# Lush 2.1m x 0.85m x 0.54m low tropical ornamental coastal hedge strip built from
	# 10 curved, domed alpha-cutout bang_vuong_leaf.png spray cards (zero boxy primitives!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var norm_origin := Vector3(0.0, 0.05, 0.0)

	# Upper rounded hedge cushion (5 overlapping domed leaf-spray cards along X)
	for i in range(5):
		var fx := lerpf(-0.78, 0.78, float(i) / 4.0)
		var fy := 0.30 + (0.06 if i % 2 == 1 else 0.0)
		var fz := 0.05 if i % 2 == 0 else -0.05
		var tilt_z := 0.22 if i % 2 == 0 else -0.22
		var up_v := Vector3(0.0, 0.54, tilt_z).normalized()
		var right_v := Vector3(1.0, 0.0, 0.0)
		_append_curved_card(st, Vector3(fx, fy, fz), right_v, up_v, 0.84, 0.76, 0.18, norm_origin, 0.76)

	# Flanking oblique side-skirt cards giving full 3D depth from street-level & aerial angles
	var side_specs: Array[Array] = [
		[Vector3(-0.66, 0.24,  0.24), Vector3( 0.88, 0.0,  0.47).normalized(), Vector3(0.0, 0.82,  0.57).normalized(), 0.78],
		[Vector3( 0.66, 0.24, -0.24), Vector3( 0.88, 0.0, -0.47).normalized(), Vector3(0.0, 0.82, -0.57).normalized(), 0.78],
		[Vector3(-0.18, 0.25, -0.26), Vector3( 0.94, 0.0,  0.34).normalized(), Vector3(0.0, 0.80, -0.60).normalized(), 0.80],
		[Vector3( 0.18, 0.25,  0.26), Vector3( 0.94, 0.0, -0.34).normalized(), Vector3(0.0, 0.80,  0.60).normalized(), 0.80],
		[Vector3( 0.00, 0.36,  0.00), Vector3( 0.707, 0.0, 0.707), Vector3(-0.32, 0.88, 0.34).normalized(), 0.86],
	]
	for sp in side_specs:
		var pos: Vector3 = sp[0]
		var r_v: Vector3 = sp[1]
		var u_v: Vector3 = sp[2]
		var sz: float = float(sp[3])
		_append_curved_card(st, pos, r_v, u_v, sz, sz * 0.82, 0.15, norm_origin, 0.76)

	return st.commit()


static func _append_flower_rosette(st: SurfaceTool, center: Vector3, radius: float, up_dir: Vector3, phase_rot: float) -> void:
	# Crisp 5-petal cupped tropical blossom rosette (10 triangles) catching sunlight cleanly!
	var up_n := up_dir.normalized()
	var ref := Vector3.RIGHT if absf(up_n.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var u_ax := up_n.cross(ref).normalized()
	var v_ax := u_ax.cross(up_n).normalized()
	var p_center := center - up_n * (radius * 0.10)

	for pi in range(5):
		var a := phase_rot + (float(pi) / 5.0) * TAU
		var a_l := a - 0.34
		var a_r := a + 0.34
		var dir_m := u_ax * cos(a) + v_ax * sin(a)
		var dir_l := u_ax * cos(a_l) + v_ax * sin(a_l)
		var dir_r := u_ax * cos(a_r) + v_ax * sin(a_r)

		var p_tip := center + dir_m * radius + up_n * (radius * 0.12)
		var p_left := center + dir_l * (radius * 0.62) + up_n * (radius * 0.16)
		var p_right := center + dir_r * (radius * 0.62) + up_n * (radius * 0.16)

		var n_c := up_n
		var n_m := (up_n * 0.80 + dir_m * 0.42).normalized()
		var n_l := (up_n * 0.82 + dir_l * 0.38).normalized()
		var n_r := (up_n * 0.82 + dir_r * 0.38).normalized()

		st.set_normal(n_c); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(p_center)
		st.set_normal(n_l); st.set_uv(Vector2(0.2, 0.2)); st.add_vertex(p_left)
		st.set_normal(n_m); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(p_tip)

		st.set_normal(n_c); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(p_center)
		st.set_normal(n_m); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(p_tip)
		st.set_normal(n_r); st.set_uv(Vector2(0.8, 0.2)); st.add_vertex(p_right)


static func build_roadside_blossom_cluster_mesh() -> ArrayMesh:
	# 10 lush organically clustered 5-petal tropical island flower rosettes crowning each hedge strip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blossoms: Array[Array] = [
		[Vector3(-0.80, 0.48,  0.14), 0.19, Vector3(-0.26, 0.90,  0.30), 0.20],
		[Vector3(-0.62, 0.54, -0.18), 0.20, Vector3(-0.18, 0.94, -0.28), 1.05],
		[Vector3(-0.38, 0.59,  0.16), 0.21, Vector3(-0.10, 0.94,  0.28), 2.15],
		[Vector3(-0.14, 0.62, -0.12), 0.22, Vector3(-0.04, 0.98, -0.18), 0.65],
		[Vector3( 0.10, 0.64,  0.08), 0.22, Vector3( 0.04, 0.98,  0.14), 1.80],
		[Vector3( 0.34, 0.59, -0.17), 0.21, Vector3( 0.12, 0.94, -0.28), 2.95],
		[Vector3( 0.58, 0.55,  0.16), 0.20, Vector3( 0.18, 0.92,  0.28), 0.45],
		[Vector3( 0.80, 0.47, -0.10), 0.19, Vector3( 0.26, 0.90, -0.22), 1.45],
		[Vector3(-0.48, 0.44,  0.32), 0.18, Vector3(-0.14, 0.78,  0.60), 2.55],
		[Vector3( 0.44, 0.44, -0.32), 0.18, Vector3( 0.14, 0.78, -0.60), 0.95],
	]
	for bl in blossoms:
		_append_flower_rosette(st, bl[0], float(bl[1]), bl[2], float(bl[3]))
	return st.commit()


func _build_roadside_flower_beds() -> void:
	# 2 chunked MultiMeshInstance3D sets (chunk_size=120m, visibility_range_end=85m, cast_shadow=OFF)
	# Wave-1 matte PBR via shaders/foliage_wind.gdshader (roughness=0.80, specular=0.16)!
	var hedge_mesh := build_roadside_hedge_bed_mesh()
	hedge_mesh.surface_set_material(0, _make_wind_mat(
		Color(0.84, 0.90, 0.78),
		Color(0.28, 0.50, 0.24),
		0.048, 1.75, 0.80, 0.22,
		"bang_vuong_leaf.png", 0.44, false
	))

	var blossom_mesh := build_roadside_blossom_cluster_mesh()
	blossom_mesh.surface_set_material(0, _make_wind_mat(
		Color(1.0, 1.0, 1.0),
		Color(0.88, 0.84, 0.80),
		0.058, 1.95, 0.80, 0.24
	))

	# 4 Authentic natural Vietnamese island flower palettes:
	# 0: Deep magenta Bougainvillea (Hoa Giay hong dam)
	# 1: Coral-orange Hibiscus (Dam But cam san ho)
	# 2: Warm golden Marigold (Cuc vang)
	# 3: Soft ivory Frangipani (Hoa Su trang)
	var palettes: Array[Color] = [
		Color(0.88, 0.15, 0.46),
		Color(0.94, 0.34, 0.18),
		Color(0.96, 0.74, 0.14),
		Color(0.97, 0.94, 0.84),
	]

	var bed_xf: Array[Transform3D] = []
	var bed_col := PackedColorArray()
	var blos_xf: Array[Transform3D] = []
	var blos_col := PackedColorArray()

	var add_bed := func(wx: float, wz: float, yaw: float, pal_idx: int, len_sc: float = 1.0) -> void:
		if not _is_clear_for_flower_bed(wx, wz, yaw):
			return
		var wy := OceanPhysics.sample_truong_sa_terrain_y(wx, wz)
		var sx := len_sc * _rng.randf_range(0.92, 1.12)
		var sy := _rng.randf_range(0.88, 1.12)
		var sz := _rng.randf_range(0.92, 1.10)
		var b := Basis(Vector3.UP, yaw + _rng.randf_range(-0.06, 0.06)).scaled(Vector3(sx, sy, sz))
		var xf := Transform3D(b, Vector3(wx, wy, wz))
		bed_xf.append(xf)
		bed_col.append(Color(
			_rng.randf_range(0.86, 1.04),
			_rng.randf_range(0.90, 1.06),
			_rng.randf_range(0.84, 1.00)
		))
		blos_xf.append(xf)
		var base_p: Color = palettes[pal_idx % palettes.size()]
		var jitter := _rng.randf_range(0.93, 1.06)
		blos_col.append(Color(
			clampf(base_p.r * jitter, 0.0, 1.0),
			clampf(base_p.g * jitter, 0.0, 1.0),
			clampf(base_p.b * jitter, 0.0, 1.0)
		))

	var p_idx := 0

	# 1. Central Parade Plaza outer grass borders & corners (clears Airfield Gate x in [16.5,31.5], Kamaz & Worker 1!)
	for px in [-52.0, -40.0, -28.0, -16.0, -4.0, 8.0, 38.0, 51.5]:
		add_bed.call(px, -233.9, 0.0, p_idx, 1.10)
		p_idx += 1
	for px in [-51.0, -37.5, 30.0, 40.0, 50.0]:
		add_bed.call(px, -106.2, 0.0, p_idx, 1.05)
		p_idx += 1
	for pz in [-212.0, -203.0, -188.0, -161.0, -150.0, -135.0]:
		add_bed.call(-59.0, pz, PI * 0.5, p_idx, 1.05)
		p_idx += 1
	for pz in [-220.0, -205.0, -187.0, -176.0, -162.0]:
		add_bed.call(59.0, pz, PI * 0.5, p_idx, 1.05)
		p_idx += 1

	# 2. New Airfield Gate Entrance driveway flanks (x = 15.4 & 32.6, between Coconut Palms!)
	for gz in [-234.4, -239.2]:
		add_bed.call(15.4, gz, PI * 0.5, 0 if gz < -237.0 else 2, 1.08)
		add_bed.call(32.6, gz, PI * 0.5, 0 if gz < -237.0 else 2, 1.08)

	# 3. West Main Axis Avenue verges (North z = -202.0 & South z = -190.4, tucked between trees, lamps & driveways)
	for ax in [-159.0, -155.0, -135.0, -130.0, -116.5, -96.2, -89.5, -81.5, -75.0, -64.5]:
		add_bed.call(ax, -202.0, 0.0, p_idx, 1.02)
		p_idx += 1
	for ax in [-173.5, -163.5, -157.0, -150.5, -128.5, -120.0, -112.0, -96.0, -76.5, -67.5]:
		add_bed.call(ax, -190.4, 0.0, p_idx, 1.02)
		p_idx += 1

	# 4. East Bypass Avenue, Bang Vuong Garden & Pagoda paths (Bougainvillea, Frangipani & Marigold accents!)
	for ez in [-185.0, -176.2]:
		add_bed.call(67.0, ez, PI * 0.5, p_idx, 1.02)
		p_idx += 1
	for ex in [76.5, 85.0, 93.0, 104.0, 112.5, 120.0, 126.5]:
		add_bed.call(ex, -170.0, 0.0, p_idx, 1.02)
		p_idx += 1
	# Bang Vuong Garden South & North borders + Pagoda East garden borders
	add_bed.call(80.0, -182.2, 0.0, 1, 1.05)
	add_bed.call(92.0, -182.2, 0.0, 3, 1.05)
	add_bed.call(82.5, -201.6, 0.0, 2, 1.06)
	add_bed.call(89.5, -201.6, 0.0, 0, 1.06)
	add_bed.call(133.8, -186.5, PI * 0.5, 3, 1.02)
	add_bed.call(133.8, -194.5, PI * 0.5, 0, 1.02)

	# 5. Commander Residence Promenade (median z = -130.4 between Jeep driveway & walkway, plus South z = -119.4)
	var res_pal := [0, 3, 1, 2, 0]
	var rx_north := [62.5, 71.2, 79.8, 88.2, 96.2]
	for i in range(rx_north.size()):
		add_bed.call(rx_north[i], -130.4, 0.0, res_pal[i % res_pal.size()], 1.06)
	var rx_south := [62.5, 71.2, 79.8, 88.0, 95.5]
	for i in range(rx_south.size()):
		add_bed.call(rx_south[i], -119.4, 0.0, res_pal[(i + 1) % res_pal.size()], 1.06)

	# 6. Town North-South Avenue (West x = -148.4 & East x = -136.2, clearing Medical Clinic & School!)
	for tz in [-223.0, -210.5, -182.0, -174.5, -162.0, -154.0]:
		add_bed.call(-148.4, tz, PI * 0.5, p_idx, 1.0)
		p_idx += 1
	for tz in [-220.0, -213.0, -206.5, -180.5, -159.0, -152.5]:
		add_bed.call(-136.2, tz, PI * 0.5, p_idx, 1.0)
		p_idx += 1

	# 7. Town Coastal Promenade North Verge (z = -150.3, tucked between Coconut Palms overlooking sea!)
	for cx in [-225.5, -218.2, -196.5, -187.8, -171.0, -161.0, -132.5, -123.5, -114.5, -105.5, -96.5, -87.5]:
		add_bed.call(cx, -150.3, 0.0, p_idx, 1.04)
		p_idx += 1

	# 8. West Town Lanes (neatly framing Cultural Hall, Town Cafe & House 6 side verges)
	for wz in [-224.0, -209.5, -189.0, -179.0, -165.0]:
		add_bed.call(-234.8, wz, PI * 0.5, p_idx, 0.96)
		p_idx += 1
	for wz in [-229.0, -199.5, -193.5, -161.5, -154.5]:
		add_bed.call(-225.4, wz, PI * 0.5, p_idx, 0.96)
		p_idx += 1
	for wz in [-222.5, -212.5, -180.5, -168.5, -159.5]:
		add_bed.call(-201.6, wz, PI * 0.5, p_idx, 0.96)
		p_idx += 1

	_roadside_flower_bed_count = bed_xf.size()
	_roadside_blossom_count = blos_xf.size()

	# Align 120m chunk grid to island architectural zones (Plaza [-60..+60], Town [-180..-60], East [+60..+180], Z [-239.3..-119.3]) -> <= +4 DC live!
	_create_chunked_mm("RoadsideFlowerBedsChunks", hedge_mesh, bed_xf, 120.0, 85.0, bed_col, Vector2(-60.0, -119.3), true)
	_create_chunked_mm("RoadsideFlowerBlossomsChunks", blossom_mesh, blos_xf, 120.0, 85.0, blos_col, Vector2(-60.0, -119.3), true)


# ==============================================================================
# 5C. V4.0 WAVE 5: GROUND CONTACT SHADOW BLOBS (CHUNKED 140M, VIS 90M, +1 DC)
# ==============================================================================

static func build_contact_shadow_disc_mesh() -> ArrayMesh:
	# Unit-radius horizontal quad ([-1..+1] in XZ, CW facing +Y, UV [0..1]x[0..1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := Vector3.UP
	var p00 := Vector3(-1.0, 0.0, -1.0)
	var p10 := Vector3( 1.0, 0.0, -1.0)
	var p11 := Vector3( 1.0, 0.0,  1.0)
	var p01 := Vector3(-1.0, 0.0,  1.0)

	st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p00)
	st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p10)
	st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p11)

	st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p00)
	st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p11)
	st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p01)

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.30, 0.62, 0.86, 1.0])
	grad.colors = PackedColorArray([
		Color(0.04, 0.06, 0.05, 0.29),
		Color(0.04, 0.06, 0.05, 0.23),
		Color(0.04, 0.06, 0.05, 0.10),
		Color(0.04, 0.06, 0.05, 0.02),
		Color(0.04, 0.06, 0.05, 0.00),
	])
	var shadow_tex := GradientTexture2D.new()
	shadow_tex.width = 64
	shadow_tex.height = 64
	shadow_tex.fill = GradientTexture2D.FILL_RADIAL
	shadow_tex.fill_from = Vector2(0.5, 0.5)
	shadow_tex.fill_to = Vector2(0.98, 0.5)
	shadow_tex.gradient = grad

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	mat.albedo_texture = shadow_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = 0
	mat.no_depth_test = false
	mat.vertex_color_use_as_albedo = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	return mesh


func _build_ground_contact_shadows() -> void:
	# Add soft oval SSAO-like contact shadows beneath all 25 island stone park benches
	# (Plaza, Pagoda Forecourt, School Courtyard, Coastal Promenade & Mainland Port -> y = surface_y + 0.025)
	for bs in CONTACT_SHADOW_BENCHES:
		var bpos: Vector3 = bs[0]
		var byaw: float = float(bs[1])
		_append_contact_shadow(bpos.x, bpos.y, bpos.z, 1.32, 0.74, byaw, 0.92)

	var shadow_mesh := build_contact_shadow_disc_mesh()
	# Align 140m chunk grid to Town [-220..-80], Plaza/Gate [-80..+60], East Bypass/Residence [+60..+200], Z [-248..-108] -> +1 DC live!
	_create_chunked_mm("GroundContactShadows", shadow_mesh, _contact_shadow_xf, 140.0, 90.0, _contact_shadow_col, Vector2(-80.0, -108.0), true)


# ==============================================================================
# 5. DENSE 3D COASTAL GRASS TUFTS (3,000+ INSTANCES, 1 DRAW CALL, CULLED @ 55M)
# ==============================================================================

func _build_grass_tufts() -> void:
	var grass_mesh := build_grass_tuft_mesh()
	grass_mesh.surface_set_material(0, _make_wind_mat(
		Color(1.0, 1.0, 0.96),
		Color(0.46, 0.66, 0.30),
		0.15, 2.35, 0.84, 0.22,
		"grass_tuft.png", 0.42, true
	))

	var xforms: Array[Transform3D] = []
	var colors := PackedColorArray()
	var gy := OceanPhysics.ISLAND_GROUND_Y
	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y

	var append_tuft := func(wx: float, wz: float, min_s: float, max_s: float) -> void:
		if not _is_clear_for_grass(wx, wz):
			return
		var sx := _rng.randf_range(min_s, max_s)
		var sy := _rng.randf_range(min_s * 0.82, max_s * 1.15)
		var yaw := _rng.randf_range(0.0, TAU)
		var b := Basis(Vector3.UP, yaw).scaled(Vector3(sx, sy, sx))
		xforms.append(Transform3D(b, Vector3(wx, gy, wz)))
		# Organic tropical sunlit-green to warm coastal olive-gold variety
		var warm := _rng.randf_range(0.0, 1.0)
		colors.append(Color(
			lerpf(0.84, 1.12, warm),
			lerpf(0.90, 1.08, _rng.randf()),
			lerpf(0.76, 1.00, 1.0 - warm)
		))

	# Pass A: Lush grass rings hugging tree roots (~720 tufts)
	for tr in _tree_roots_2d:
		var count_ring := 5
		for ki in range(count_ring):
			var a := (float(ki) / float(count_ring)) * TAU + _rng.randf_range(-0.35, 0.35)
			var rr := _rng.randf_range(0.65, 2.15)
			append_tuft.call(tr.x + cos(a) * rr, tr.y + sin(a) * rr, 0.85, 1.32)

	# Pass B: Natural roadside, Plaza edge, Jogging Track edge & building border strips (~900 tufts)
	# Plaza perimeter borders
	for i in range(60):
		var px := lerpf(-58.0, 58.0, float(i) / 59.0) + _rng.randf_range(-1.2, 1.2)
		append_tuft.call(px, -106.2 + _rng.randf_range(0.0, 2.6), 0.78, 1.24)
		append_tuft.call(px, -233.8 - _rng.randf_range(0.0, 2.6), 0.78, 1.24)
	for i in range(52):
		var pz := lerpf(-232.0, -108.0, float(i) / 51.0) + _rng.randf_range(-1.2, 1.2)
		append_tuft.call(-59.2 - _rng.randf_range(0.0, 2.8), pz, 0.78, 1.24)
		append_tuft.call( 59.2 + _rng.randf_range(0.0, 2.8), pz, 0.78, 1.24)

	# E-W Spine & Town roadsides
	for i in range(90):
		var rx := lerpf(-230.0, 145.0, float(i) / 89.0) + _rng.randf_range(-1.4, 1.4)
		append_tuft.call(rx, -201.4 - _rng.randf_range(0.0, 2.8), 0.76, 1.20)
		append_tuft.call(rx, -190.6 + _rng.randf_range(0.0, 2.8), 0.76, 1.20)
	for i in range(44):
		var rx2 := lerpf(66.0, 144.0, float(i) / 43.0) + _rng.randf_range(-1.0, 1.0)
		append_tuft.call(rx2, -181.2 - _rng.randf_range(0.0, 2.4), 0.75, 1.18)
		append_tuft.call(rx2, -169.8 + _rng.randf_range(0.0, 2.4), 0.75, 1.18)
	for i in range(44):
		var rz := lerpf(-228.0, -150.0, float(i) / 43.0)
		append_tuft.call(-147.8 - _rng.randf_range(0.0, 2.6), rz, 0.76, 1.18)
		append_tuft.call(-136.2 + _rng.randf_range(0.0, 2.6), rz, 0.76, 1.18)

	# Flanking both sides of the 1.05km Perimeter Jogging Track
	var n_jog := JOG_TRACK_POINTS.size()
	for ji in range(n_jog):
		var a := JOG_TRACK_POINTS[ji]
		var b := JOG_TRACK_POINTS[(ji + 1) % n_jog]
		var seg := b - a
		var slen := seg.length()
		var nrm := Vector2(-seg.y, seg.x) / maxf(slen, 0.01)
		var steps := maxi(4, int(slen / 5.5))
		for si in range(steps):
			var pt := a.lerp(b, (float(si) + _rng.randf()) / float(steps))
			for side: float in [-1.0, 1.0]:
				var gp: Vector2 = pt + nrm * side * _rng.randf_range(3.0, 6.2)
				append_tuft.call(gp.x, gp.y, 0.80, 1.26)

	# Pass C: Organic clumped meadow scatter across all green town lawns, groves & seawall rim until ~3,150 tufts!
	var target_count := 3150
	var attempts := 0
	while xforms.size() < target_count and attempts < 6800:
		attempts += 1
		var ang := _rng.randf_range(0.0, TAU)
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		# Bias gently toward scenic coastal rim & mid-island lawns
		var t_r := sqrt(_rng.randf_range(0.04, 1.0)) * 0.878
		var bx := cx + cos(ang) * (shore_r * t_r)
		var bz := cz + sin(ang) * (shore_r * t_r)
		if not _is_clear_for_grass(bx, bz):
			continue
		# Plant a natural organic clump of 2-3 tufts
		var clump_n := _rng.randi_range(2, 3)
		for ci in range(clump_n):
			if xforms.size() >= target_count:
				break
			var ox := bx + _rng.randf_range(-1.8, 1.8)
			var oz := bz + _rng.randf_range(-1.8, 1.8)
			append_tuft.call(ox, oz, 0.76, 1.32)

	# Spatially chunk 3,150 grass tufts into 75m x 75m cells centered at each cell's centroid!
	# Godot evaluates visibility_range_end from each MultiMeshInstance3D's origin, so chunking gives
	# TRUE ~55-85m local distance & frustum culling across the entire 600m island on Apple Metal!
	const CELL_SIZE: float = 75.0
	var cell_xforms: Dictionary = {}
	var cell_colors: Dictionary = {}
	for i in range(xforms.size()):
		var xf := xforms[i]
		var key := Vector2i(int(floor(xf.origin.x / CELL_SIZE)), int(floor(xf.origin.z / CELL_SIZE)))
		if not cell_xforms.has(key):
			cell_xforms[key] = []
			cell_colors[key] = PackedColorArray()
		(cell_xforms[key] as Array).append(xf)
		(cell_colors[key] as PackedColorArray).append(colors[i])

	var grass_root := Node3D.new()
	grass_root.name = "CoastalGrassTuftsChunks"
	add_child(grass_root)
	for key in cell_xforms.keys():
		var raw_arr: Array = cell_xforms[key]
		var col_arr: PackedColorArray = cell_colors[key]
		var sum_p := Vector3.ZERO
		for t in raw_arr:
			sum_p += (t as Transform3D).origin
		var centroid := sum_p / float(raw_arr.size())
		var local_xf: Array[Transform3D] = []
		var max_r := 0.0
		for t in raw_arr:
			var t3 := t as Transform3D
			var rel := t3.origin - centroid
			max_r = maxf(max_r, rel.length())
			local_xf.append(Transform3D(t3.basis, rel))
		var mmi := WorldBuilderUtils.create_multimesh(
			grass_root,
			"GrassChunk_%d_%d" % [key.x, key.y],
			grass_mesh,
			local_xf,
			false,
			max_r + 55.0,
			col_arr,
			false
		)
		mmi.position = centroid


# ==============================================================================
# 6. RAU MUONG BIEN (CREEPING ALPHA-CUTOUT HEART-LEAF VINES + VIOLET BLOSSOMS)
# ==============================================================================

func _build_rau_muong_bien() -> void:
	var vine_mesh := build_rau_muong_mat_mesh()
	vine_mesh.surface_set_material(0, _make_wind_mat(
		Color(0.96, 0.96, 0.94),
		Color(0.30, 0.56, 0.26),
		0.035, 2.0, 0.78, 0.16,
		"rau_muong_vine.png", 0.42
	))

	# Raised 3D violet-pink trumpet blossoms peeking naturally above the creeping vine mat
	var flw_mesh := CylinderMesh.new()
	flw_mesh.top_radius = 0.13
	flw_mesh.bottom_radius = 0.03
	flw_mesh.height = 0.11
	flw_mesh.radial_segments = 6
	var flw_mat := StandardMaterial3D.new()
	flw_mat.albedo_color = Color(0.84, 0.38, 0.74)
	flw_mat.roughness = 0.78
	flw_mat.metallic_specular = 0.18
	flw_mesh.material = flw_mat

	var vine_xf: Array[Transform3D] = []
	var vine_col := PackedColorArray()
	var flw_xf: Array[Transform3D] = []

	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y

	for i in range(190):
		var ang := (float(i) / 190.0) * TAU + _rng.randf_range(-0.02, 0.02)
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var t := _rng.randf_range(0.952, 1.030)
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

		# Align vine mat gently to local coral sand beach slope!
		var eps := 1.2
		var hx := OceanPhysics.sample_truong_sa_terrain_y(wx + eps, wz) - OceanPhysics.sample_truong_sa_terrain_y(wx - eps, wz)
		var hz := OceanPhysics.sample_truong_sa_terrain_y(wx, wz + eps) - OceanPhysics.sample_truong_sa_terrain_y(wx, wz - eps)
		var slope_n := Vector3(-hx, 2.0 * eps, -hz).normalized()
		var yaw := _rng.randf_range(0.0, TAU)
		var f_dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var r_dir := slope_n.cross(f_dir).normalized()
		var f_ortho := r_dir.cross(slope_n).normalized()
		var sx := _rng.randf_range(0.90, 1.65)
		var sz := _rng.randf_range(0.90, 1.55)
		var mat_b := Basis(r_dir * sx, slope_n, f_ortho * sz)

		vine_xf.append(Transform3D(mat_b, Vector3(wx, wy + 0.03, wz)))
		vine_col.append(Color(
			_rng.randf_range(0.90, 1.08),
			_rng.randf_range(0.92, 1.08),
			_rng.randf_range(0.88, 1.06)
		))

		for _fi in range(2):
			var fx := wx + _rng.randf_range(-0.75, 0.75) * sx
			var fz := wz + _rng.randf_range(-0.75, 0.75) * sz
			var fy := OceanPhysics.sample_truong_sa_terrain_y(fx, fz) + 0.16
			flw_xf.append(Transform3D(
				Basis.from_euler(Vector3(_rng.randf_range(-0.22, 0.22), _rng.randf_range(0.0, TAU), _rng.randf_range(-0.22, 0.22))),
				Vector3(fx, fy, fz)
			))

	_create_chunked_mm("RauMuongVinesChunks", vine_mesh, vine_xf, 140.0, 140.0, vine_col)
	_create_chunked_mm("RauMuongFlowersChunks", flw_mesh, flw_xf, 120.0, 110.0)


# ==============================================================================
# 7. COASTAL CORAL BOULDERS & BEACH PEBBLES (MultiMeshInstance3D, CULLED @ 110M)
# ==============================================================================

func _build_coastal_rocks_and_pebbles() -> void:
	var rock_mesh := build_faceted_coral_rock_mesh(17, 0.62)
	var pebble_mesh := build_faceted_coral_rock_mesh(53, 0.48)

	var rock_xf: Array[Transform3D] = []
	var rock_col := PackedColorArray()
	var peb_xf: Array[Transform3D] = []
	var peb_col := PackedColorArray()

	var cx := OceanPhysics.ISLAND_CENTER.x
	var cz := OceanPhysics.ISLAND_CENTER.y

	var is_clear_beach := func(wx: float, wz: float) -> bool:
		# Skip Naval Pier, Mainland Port & SW Fishing Lock harbor mouths + Commander Residence beach view
		if wz > -114.0 and wx > -118.0 and wx < 136.0:
			return false
		if wz > -148.0 and wx < -136.0 and wx > -294.0:
			return false
		if OceanPhysics.is_inside_chief_house_reserve(wx, wz, 8.5):
			return false
		return true

	# ~110 Sculpted irregular coral boulders along the tide line t in [0.95, 1.04]
	for i in range(160):
		var ang := (float(i) / 160.0) * TAU + _rng.randf_range(-0.025, 0.025)
		var shore_r := OceanPhysics.truong_sa_shore_radius(ang)
		var t := _rng.randf_range(0.952, 1.040)
		var wx := cx + cos(ang) * (shore_r * t)
		var wz := cz + sin(ang) * (shore_r * t)
		if not is_clear_beach.call(wx, wz):
			continue
		var wy := OceanPhysics.sample_truong_sa_terrain_y(wx, wz)
		if wy < -0.25:
			continue

		var sx := _rng.randf_range(0.45, 1.45)
		var sy := _rng.randf_range(0.38, 1.15)
		var sz := _rng.randf_range(0.45, 1.38)
		var b := Basis.from_euler(Vector3(
			_rng.randf_range(-0.22, 0.22),
			_rng.randf_range(0.0, TAU),
			_rng.randf_range(-0.22, 0.22)
		)).scaled(Vector3(sx, sy, sz))
		rock_xf.append(Transform3D(b, Vector3(wx, wy + sy * 0.14, wz)))
		# Wet tide-line rocks darker grey-tan, higher sun-bleached coral limestone paler warm cream
		var wet_t := clampf((wy - 0.05) / 0.85, 0.0, 1.0)
		rock_col.append(Color(
			lerpf(0.60, 0.96, wet_t) * _rng.randf_range(0.94, 1.04),
			lerpf(0.58, 0.93, wet_t) * _rng.randf_range(0.94, 1.04),
			lerpf(0.54, 0.85, wet_t) * _rng.randf_range(0.94, 1.04)
		))

		# 2-3 clustered beach pebbles & coral rubble around each boulder
		for _pi in range(2):
			var px := wx + _rng.randf_range(-2.6, 2.6)
			var pz := wz + _rng.randf_range(-2.6, 2.6)
			if not is_clear_beach.call(px, pz):
				continue
			var py := OceanPhysics.sample_truong_sa_terrain_y(px, pz)
			var ps := _rng.randf_range(0.14, 0.38)
			var pb := Basis.from_euler(Vector3(
				_rng.randf_range(-0.35, 0.35),
				_rng.randf_range(0.0, TAU),
				_rng.randf_range(-0.35, 0.35)
			)).scaled(Vector3(ps * _rng.randf_range(0.8, 1.35), ps * 0.65, ps * _rng.randf_range(0.8, 1.35)))
			peb_xf.append(Transform3D(pb, Vector3(px, py + ps * 0.10, pz)))
			peb_col.append(Color(
				_rng.randf_range(0.74, 0.98),
				_rng.randf_range(0.72, 0.95),
				_rng.randf_range(0.66, 0.88)
			))

	_create_chunked_mm("CoastalCoralRocksChunks", rock_mesh, rock_xf, 140.0, 110.0, rock_col)
	_create_chunked_mm("BeachPebblesChunks", pebble_mesh, peb_xf, 140.0, 95.0, peb_col)


func _create_chunked_mm(
	group_name: String,
	mesh: Mesh,
	xforms: Array[Transform3D],
	cell_size: float,
	local_vis_end: float,
	colors: PackedColorArray = PackedColorArray(),
	grid_offset: Vector2 = Vector2.ZERO,
	use_strict_vis_end: bool = false
) -> Node3D:
	if xforms.is_empty():
		return null
	var use_col := colors.size() == xforms.size()
	var cell_xforms: Dictionary = {}
	var cell_colors: Dictionary = {}
	for i in range(xforms.size()):
		var xf := xforms[i]
		var key := Vector2i(
			int(floor((xf.origin.x - grid_offset.x) / cell_size)),
			int(floor((xf.origin.z - grid_offset.y) / cell_size))
		)
		if not cell_xforms.has(key):
			cell_xforms[key] = []
			cell_colors[key] = PackedColorArray()
		(cell_xforms[key] as Array).append(xf)
		if use_col:
			var ca: PackedColorArray = cell_colors[key]
			ca.append(colors[i])
			cell_colors[key] = ca
	var holder := Node3D.new()
	holder.name = group_name
	add_child(holder)
	for key in cell_xforms.keys():
		var raw_arr: Array = cell_xforms[key]
		var sum_p := Vector3.ZERO
		for t in raw_arr:
			sum_p += (t as Transform3D).origin
		var centroid := sum_p / float(raw_arr.size())
		var local_xf: Array[Transform3D] = []
		var max_r := 0.0
		for t in raw_arr:
			var t3 := t as Transform3D
			var rel := t3.origin - centroid
			max_r = maxf(max_r, rel.length())
			local_xf.append(Transform3D(t3.basis, rel))
		var col_arr: PackedColorArray = cell_colors[key] if use_col else PackedColorArray()
		var eff_vis := maxf(local_vis_end, max_r + 14.0) if use_strict_vis_end else (max_r + local_vis_end)
		var mmi := WorldBuilderUtils.create_multimesh(
			holder,
			"%s_%d_%d" % [group_name, key.x, key.y],
			mesh,
			local_xf,
			false,
			eff_vis,
			col_arr,
			false
		)
		mmi.position = centroid
	return holder


# ==============================================================================
# 8. BREAKWATER WAVE SPLASH SPRAY (3 LIGHTWEIGHT GPUParticles3D, 0 OMNILIGHTS!)
# ==============================================================================

func _build_breakwater_wave_splashes() -> void:
	# Soft radial foamy sea-spray puff billboard (zero square edges, 0 dynamic lights!)
	var puff_grad := Gradient.new()
	puff_grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	puff_grad.colors = PackedColorArray([
		Color(0.98, 1.0, 1.0, 0.86),
		Color(0.94, 0.98, 1.0, 0.54),
		Color(0.90, 0.96, 1.0, 0.18),
		Color(0.88, 0.95, 1.0, 0.0),
	])
	var puff_tex := GradientTexture2D.new()
	puff_tex.width = 64
	puff_tex.height = 64
	puff_tex.fill = GradientTexture2D.FILL_RADIAL
	puff_tex.fill_from = Vector2(0.5, 0.5)
	puff_tex.fill_to = Vector2(0.98, 0.5)
	puff_tex.gradient = puff_grad

	var spray_mat := StandardMaterial3D.new()
	spray_mat.albedo_color = Color(0.95, 0.99, 1.0, 0.68)
	spray_mat.albedo_texture = puff_tex
	spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spray_mat.vertex_color_use_as_albedo = true
	spray_mat.no_depth_test = false
	spray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var spray_quad := QuadMesh.new()
	spray_quad.size = Vector2(1.55, 1.55)
	spray_quad.material = spray_mat

	# Fade-in then soft-mist fade-out color ramp
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(0.96, 0.99, 1.0, 0.78),
		Color(0.92, 0.97, 1.0, 0.36),
		Color(0.90, 0.96, 1.0, 0.0),
	])
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 0.45))
	scale_curve.add_point(Vector2(0.45, 1.15))
	scale_curve.add_point(Vector2(1.0, 1.65))
	var scale_tex := CurveTexture.new()
	scale_tex.curve = scale_curve

	var tips: Array[Array] = [
		["SEBreakwaterWaveSplash", Vector3(361.5, 1.8, 122.0), Vector3(0.42, 1.0, 0.58).normalized()],
		["FishingLockNorthWaveSplash", Vector3(-285.0, 1.5, -94.0), Vector3(-0.55, 1.0, -0.25).normalized()],
		["FishingLockSouthWaveSplash", Vector3(-285.0, 1.5, -62.0), Vector3(-0.55, 1.0, 0.25).normalized()],
	]

	for spec in tips:
		var gp := GPUParticles3D.new()
		gp.name = spec[0]
		gp.position = spec[1]
		gp.amount = 24
		gp.lifetime = 1.85
		gp.explosiveness = 0.24
		gp.randomness = 0.45
		gp.emitting = true
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gp.visibility_range_end = 180.0
		gp.visibility_aabb = AABB(Vector3(-8.0, -3.0, -8.0), Vector3(16.0, 12.0, 16.0))

		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(3.2, 0.45, 3.2)
		pm.direction = spec[2]
		pm.spread = 46.0
		pm.initial_velocity_min = 2.6
		pm.initial_velocity_max = 5.4
		pm.gravity = Vector3(0.0, -5.8, 0.0)
		pm.damping_min = 0.4
		pm.damping_max = 0.9
		pm.scale_min = 0.75
		pm.scale_max = 1.45
		pm.scale_curve = scale_tex
		pm.color_ramp = grad_tex
		gp.process_material = pm
		gp.draw_pass_1 = spray_quad

		add_child(gp)
		_wave_splash_particles.append(gp)
