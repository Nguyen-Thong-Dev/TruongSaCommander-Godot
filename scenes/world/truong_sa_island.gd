extends Node3D
class_name TruongSaIsland

## Dao Truong Sa Lon Core Terrain, Central Landmarks, Runway 09/27, Helipad H,
## 1.05km Perimeter Jogging Track, 30m Lighthouse with Rotating Beam, and Coastal Tetrapods.
## Reserves SE coastal plot (120, -124) [x in [108,132], z in [-134,-114]] strictly unobstructed.

const JOG_TRACK_Y: float = 2.488
const JOG_TRACK_POINTS: Array[Vector2] = [
	Vector2(-186.0, -249.0),
	Vector2(186.0, -249.0),
	Vector2(186.0, -347.0),
	Vector2(177.0, -356.0),
	Vector2(-177.0, -356.0),
	Vector2(-186.0, -347.0),
]

var occluder_boxes: Array[AABB] = []

var _flag_cloth: Node3D = null
var _radar_dish: Node3D = null
var _atc_radar: Node3D = null
var _atc_live_displays: Node = null
var _atc_controllers: Array = []
var _atc_controller: AirfieldATCController = null
var _atc_console_world_pos: Vector3 = Vector3(46.0, OceanPhysics.ISLAND_PLAZA_Y + 12.80, -277.20)
var _player_ref: Node3D = null
var _lighthouse_beam_pivot: Node3D = null
var _lighthouse_lantern_mat: StandardMaterial3D = null
var _night_uplight_mat: StandardMaterial3D = null
var _rwy_edge_light_mat: StandardMaterial3D = null
var _rwy_end_light_mat: StandardMaterial3D = null
var _stop_bar_mat: StandardMaterial3D = null
var _papi_mm: MultiMeshInstance3D = null
var _papi_mat: StandardMaterial3D = null
var _windsock_mm: MultiMeshInstance3D = null
var _windsock_anchors: PackedVector3Array = PackedVector3Array()
var _last_stop_bar_red: int = -1
var _last_rwy_lights_bright: int = -1
var _last_papi09_whites: int = -1
var _last_papi27_whites: int = -1
var _stele_tex: ImageTexture = null
var _hq_sign_tex: ImageTexture = null
var _west_wing_plaque_tex: ImageTexture = null
var _guest_house_sign_tex: ImageTexture = null
var _lighthouse_sign_tex: ImageTexture = null
var _warehouse_sign_tex: ImageTexture = null
var _anim_t: float = 0.0
var _windsock_phase: float = 0.0
var _last_lh_active: int = -1
var _last_uplight_energy: float = -1.0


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
		_atc_radar.set_meta("no_batch", true)
	if _lighthouse_beam_pivot != null:
		_lighthouse_beam_pivot.set_meta("no_batch", true)
	WorldBuilderUtils.batch_static_meshes(self, 95.0, true)
	_sync_airfield_dynamic_systems(0.0, true)


func _exit_tree() -> void:
	_flag_cloth = null
	_radar_dish = null
	_atc_radar = null
	_atc_live_displays = null
	_atc_controllers.clear()
	_atc_controller = null
	_player_ref = null
	_lighthouse_beam_pivot = null
	_lighthouse_lantern_mat = null
	_night_uplight_mat = null
	_rwy_edge_light_mat = null
	_rwy_end_light_mat = null
	_stop_bar_mat = null
	_papi_mm = null
	_papi_mat = null
	_windsock_mm = null
	_windsock_anchors.clear()
	_stele_tex = null
	_hq_sign_tex = null
	_west_wing_plaque_tex = null
	_guest_house_sign_tex = null
	_lighthouse_sign_tex = null
	_warehouse_sign_tex = null
	occluder_boxes.clear()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_anim_t += delta
	var wind_s := GameState.wind_strength
	var wd := GameState.wind_dir_xz
	if not wd.is_finite() or wd.length_squared() < 1e-6:
		wd = Vector2(-0.70710678, 0.70710678)
	else:
		wd = wd.normalized()
	var clamped_ws := clampf(wind_s, 0.0, 3.0)
	if absf(clamped_ws - WorldBuilderUtils._flag_wind_strength) > 0.002 or wd.distance_squared_to(WorldBuilderUtils._flag_wind_dir) > 1e-5:
		WorldBuilderUtils.update_flag_wind(wind_s, wd, OceanPhysics.flag_phase)
	if _flag_cloth != null:
		var downwind_yaw := atan2(-wd.y, wd.x)
		_flag_cloth.rotation.y = downwind_yaw + sin(OceanPhysics.flag_phase * 0.65) * 0.08
	if _radar_dish != null:
		_radar_dish.rotation.y += delta * 0.95
	if _atc_radar != null:
		_atc_radar.rotation.y += delta * 1.45
	var p_pos := Vector3(0.0, OceanPhysics.ISLAND_PLAZA_Y, -9999.0)
	if not _atc_controllers.is_empty() or _atc_live_displays != null:
		if _player_ref == null or not is_instance_valid(_player_ref):
			var tree := get_tree()
			if tree != null:
				var p := tree.get_first_node_in_group("player")
				if p is Node3D:
					_player_ref = p as Node3D
		if _player_ref != null and is_instance_valid(_player_ref):
			p_pos = _player_ref.global_position
	if not _atc_controllers.is_empty():
		ATCTowerBuilder.update_controllers(_atc_controllers, _anim_t, p_pos)
	if _atc_live_displays != null and is_instance_valid(_atc_live_displays):
		var rad_yaw := _atc_radar.rotation.y if _atc_radar != null else (_anim_t * 1.45)
		_atc_live_displays.call("tick_live_displays", delta, _anim_t, rad_yaw, p_pos)
	_sync_airfield_dynamic_systems(delta, false)
	var lh_on: int = 1 if GameState.lighthouse_active else 0
	if _lighthouse_beam_pivot != null:
		if _lighthouse_beam_pivot.visible != GameState.lighthouse_active:
			_lighthouse_beam_pivot.visible = GameState.lighthouse_active
		if GameState.lighthouse_active:
			_lighthouse_beam_pivot.rotation.y += delta * 0.65
	if _lighthouse_lantern_mat != null and lh_on != _last_lh_active:
		_last_lh_active = lh_on
		_lighthouse_lantern_mat.emission_energy_multiplier = 4.2 if GameState.lighthouse_active else 0.25
	if _night_uplight_mat != null:
		var glow := clampf(GameState.night_factor * 1.15 + GameState.storm_factor * 0.28, 0.0, 1.0)
		var target_e := lerpf(0.10, 2.85, glow)
		if absf(target_e - _last_uplight_energy) > 0.008:
			_last_uplight_energy = target_e
			_night_uplight_mat.emission_energy_multiplier = target_e


func set_atc_controller(atc: AirfieldATCController) -> void:
	_atc_controller = atc
	if _atc_live_displays != null and is_instance_valid(_atc_live_displays) and _atc_live_displays.has_method("set_atc_controller"):
		_atc_live_displays.call("set_atc_controller", atc)
	_sync_airfield_dynamic_systems(0.0, true)


func get_atc_console_world_pos() -> Vector3:
	return _atc_console_world_pos


func get_atc_controllers() -> Array:
	return _atc_controllers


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
	tmat.set_shader_parameter("u_stone_albedo", WorldBuilderUtils.load_tex("seawall_stone_albedo.png"))
	tmat.set_shader_parameter("u_stone_normal", WorldBuilderUtils.load_tex("seawall_stone_normal.png"))
	tmat.set_shader_parameter("u_sand_albedo", WorldBuilderUtils.load_tex("coral_sand_albedo.png"))
	tmat.set_shader_parameter("u_sand_normal", WorldBuilderUtils.load_tex("coral_sand_normal.png"))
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

	# Direct CPU ConcavePolygonShape3D (ZERO GPU->CPU trimesh readback stall!)
	var col_faces := PackedVector3Array()
	col_faces.resize(indices.size())
	for ci in range(indices.size()):
		col_faces[ci] = verts[indices[ci]]
	var tri_shape := ConcavePolygonShape3D.new()
	tri_shape.set_faces(col_faces)
	tri_shape.backface_collision = true
	var col_shape := CollisionShape3D.new()
	col_shape.shape = tri_shape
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
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var py := OceanPhysics.ISLAND_PLAZA_Y # 2.520m
	var ry := OceanPhysics.ISLAND_BRANCH_ROAD_Y # 2.480m standardized Tier-1/Tier-2 asphalt
	var gy := OceanPhysics.ISLAND_GROUND_Y # 2.400m
	var ry_ped := ry + 0.008 # 2.488m (<= 8mm pedestrian courtyard transition)

	# Central Military Parade Plaza x in [-57, 57], z in [-232, -108] -- REAL Layer-1 collider + 0.45m beveled curbs
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -57.0, 57.0, -232.0, -108.0, py, 0.14, m_plaza, gy, 0.45, 15)

	# 1. West Spine Avenue: West Turnaround Square (-176) -> Central Plaza (-57), cleanly cut at Town N-S Ave (0 Z-fighting!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -176.0, -145.8, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -145.8, -138.2, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 0)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -138.2, -57.0, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 12)
	# SW Coastal Promenade -> Central Plaza SW Connector (W = 6.0m, Y = 2.480m)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -80.0, -57.0, -148.5, -142.5, ry, 0.10, m_road, gy, 0.45, 12)

	# 2. East Spine & South Bypass around Bang Vuong Garden & Pagoda (cleanly cut at Y = 2.480m -> 0 Z-fighting!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 57.0, 69.0, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 69.0, 76.0, -199.5, -192.5, ry, 0.10, m_road, gy, 0.45, 6)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 69.0, 76.0, -192.5, -179.0, ry, 0.10, m_road, gy, 0.45, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 69.0, 136.0, -179.0, -172.0, ry, 0.10, m_road, gy, 0.45, 13)

	# 3. Oil & Gas & Aviation Blvd (New North Axis X[57.0..143.0], Z[-233.5..-226.5], W = 7.0m, Y = 2.480m)
	# Cleanly cut around KamAZ concrete fuel bay X[126.0..136.0] so zero slabs overlap!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 57.0, 126.0, -233.5, -226.5, ry, 0.10, m_road, gy, 0.45, 12)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(56.55, gy, -232.75), Vector3(57.0, ry, -232.75), 1.5, 0.14)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 136.0, 143.0, -233.5, -226.5, ry, 0.10, m_road, gy, 0.45, 6)
	# 9.0m Flared Junction from Oil & Gas Blvd into Air Terminal P6 Forecourt (exact gap Z[-234.0..-233.5], Y = 2.480m)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 71.5, 80.5, -234.0, -233.5, ry, 0.10, m_road, gy, 0.45, 3)
	# Granite entry apron linking Oil & Gas HQ North gate (118, -226.45) cleanly to Oil & Gas Blvd (Y = 2.485m, stops flush at HQ carpet -225.16)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 115.0, 121.0, -226.8, -225.16, 2.485, 0.10, m_granite, gy, 0.35, 3)
	# Flat concrete KamAZ Fuel Bay covering fuel point (132.0, 2.48, -229.0) cleanly at Y = 2.482m (0 overlap w/ asphalt)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 126.0, 136.0, -233.5, -225.2, 2.482, 0.10, m_conc, gy, 0.45, 4)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(125.55, gy, -225.85), Vector3(126.0, 2.482, -225.85), 1.3, 0.14)

	# 4. East Ring Road (X[136.0..143.0], Z[-226.5..-149.8], W = 7.0m, Y = 2.480m) linking Oil & Gas Blvd -> Brigade 147 Flare -> East Bypass -> SE Spur
	# (Note: Brigade 147 West Gate flare X[143.0..149.5], Z[-199.5..-186.5] is built in marine_base_and_defense.gd -> 0 overlap!)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 136.0, 143.0, -226.5, -149.8, ry, 0.10, m_road, gy, 0.45, 3)
	# Sidewalk strip bridging Oil & Gas HQ East yard edge (X=132.8) to East Ring Road (X=136.0)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 132.8, 136.0, -225.2, -206.6, ry, 0.10, m_plaza, gy, 0.35, 8)
	# SE Military Concrete Spur -> Bastion-P SE gate (144.0, -138.0), W = 6.0m, Y = 2.480m
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 137.0, 143.0, -149.8, -138.0, ry, 0.10, m_conc, gy, 0.45, 11)
	# E-W coastal walkway along clear corridor between Brigade 147 South fence (z=-150.5) & Bastion-P SE North berm (z=-147.0), flush w/ spur at X=143.0
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 143.0, 207.0, -149.8, -147.4, ry, 0.10, m_plaza, gy, 0.26, 12)
	_build_lighthouse_cape_terrace(m_plaza, m_granite, WorldBuilderUtils.get_mat("white_paint"))

	# 5. Military Technical Concrete Spurs to S-400 NW & S-400 NE (6.20m corridor between Jog Track |X|=187.8 & S-400 sites |X|=194.0)
	# S-400 NW Spur (W = 5.0m, Y = 2.480m, trimmed North of Plot P-B at Z=-244.2) + E-W link to CultureSpur_N (-203..-193.5) + gate stub!
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -193.5, -188.5, -283.0, -244.2, ry, 0.10, m_conc, gy, 0.45, 14)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -203.0, -193.5, -247.2, -244.2, ry, 0.10, m_conc, gy, 0.35, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -194.8, -193.5, -283.0, -277.0, ry, 0.10, m_conc, gy, 0.35, 12)
	# S-400 NE Spur (W = 5.0m, Y = 2.480m, stops 0.2m clear North of Brigade 147 North fence Z=-245.5) + gate stub to S-400 NE pad X=194.8
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 188.5, 193.5, -281.0, -245.7, ry, 0.10, m_conc, gy, 0.45, 15)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 193.5, 194.8, -281.0, -275.0, ry, 0.10, m_conc, gy, 0.35, 12)
	# S-400 NE E-W concrete shoulder strictly North of Brigade 147 fence (Z=-245.5) & flush w/ Jog Track South (Z=-247.2) -> edges_mask=0 avoids fence overlap
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 143.0, 188.5, -247.2, -245.7, ry, 0.10, m_conc, gy, 0.35, 0)
	# S-400 NE West Link connecting Oil & Gas Blvd / East Ring (Z=-233.5) straight North to the Jog Track / S-400 NE corridor (Z=-247.2)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 138.0, 143.0, -247.2, -233.5, ry, 0.10, m_conc, gy, 0.45, 3)

	# 6. Non-piercing pedestrian forecourts to Bang Vuong Garden (86, -192), Pagoda Tam Quan (105, -192), Radar (-64, -226) & Commander Residence
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 83.5, 88.5, -184.0, -179.0, ry_ped, 0.10, m_plaza, gy, 0.45, 3)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 76.0, 78.0, -194.2, -189.8, ry_ped, 0.10, m_plaza, gy, 0.35, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 94.0, 96.0, -194.2, -189.8, ry_ped, 0.10, m_plaza, gy, 0.35, 12)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 96.0, 105.0, -196.0, -179.0, ry, 0.10, m_conc, gy, 0.45, 7)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -72.0, -57.0, -232.0, -216.0, ry, 0.10, m_conc, gy, 0.45, 13)
	# Concrete Jeep UAZ-469 driveway X[57.0..103.0], Z[-137.4..-132.8] from Plaza straight into Commander's carport gate (X=103.0)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 57.0, 103.0, -137.4, -132.8, ry, 0.10, m_conc, gy, 0.45, 12)
	# Synced 3.4m pedestrian walkway X[57.0..103.0], Z[-126.35..-122.95] matching commander_residence.gd:187 100%
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 57.0, 103.0, -126.35, -122.95, ry, 0.10, m_conc, gy, 0.45, 12)

	# 7. North-South asphalt approach from Plaza directly through relocated Airfield Main Gate (center x=+24.0, z=-254.0)
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 17.5, 30.5, -255.0, -232.0, ry, 0.10, m_road, gy, 0.45, 3)

	# Smooth 0.45m collider-only transition ramps (2.480 -> 2.520, 0 DC!) at all arterial Plaza gateways
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-57.45, ry, -196.0), Vector3(-57.0, py, -196.0), 7.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-57.45, ry, -145.5), Vector3(-57.0, py, -145.5), 6.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(24.0, ry, -232.45), Vector3(24.0, py, -232.0), 13.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(57.45, ry, -229.25), Vector3(57.0, py, -229.25), 5.5, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(57.45, ry, -196.0), Vector3(57.0, py, -196.0), 7.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(57.45, ry, -135.1), Vector3(57.0, py, -135.1), 4.6, 0.14)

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

	# Shared nocturnal architectural facade/pedestal uplight material (emissive only, 0 dynamic lights!)
	_night_uplight_mat = StandardMaterial3D.new()
	_night_uplight_mat.albedo_color = Color(0.96, 0.90, 0.74)
	_night_uplight_mat.roughness = 0.74
	_night_uplight_mat.metallic_specular = 0.20
	_night_uplight_mat.emission_enabled = true
	_night_uplight_mat.emission = Color(1.0, 0.86, 0.54)
	_night_uplight_mat.emission_energy_multiplier = 0.12

	# ------------------------------------------------------------------
	# 1. Cot Moc Chu Quyen (0, -138) — V5.0 Wave 6 Grand Sovereignty Monument:
	#    4-tier 10.4m granite plinth, 5-pointed star plaza apron relief,
	#    4 crimson-gold corner flower planters, 8 stainless bollards (+/-5.65m)
	#    with catenary chains (1.15m clear of Guard Post (6.8,-138)),
	#    4 emissive pedestal uplights (0 lights!), 13.8m tapered obelisk
	#    with crimson-white corner ribs, high-relief National Emblem,
	#    1024x2048 procedural N/S engraved steles & gilded spire finial!
	# ------------------------------------------------------------------
	var mon := Node3D.new()
	mon.name = "SovereigntyMonument"
	mon.position = Vector3(0.0, g, -138.0)
	add_child(mon)

	# 4-Tier Grand Granite Stepped Plinth (10.4m -> 8.4m -> 6.4m -> 4.6m) with white & brass-gold trim moldings
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 0.17, 0.0), Vector3(10.4, 0.34, 10.4), m_granite, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 0.355, 0.0), Vector3(10.52, 0.05, 10.52), m_white, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 0.325, 0.0), Vector3(10.58, 0.035, 10.58), m_gold, false, false)

	WorldBuilderUtils.add_box(mon, Vector3(0.0, 0.51, 0.0), Vector3(8.4, 0.34, 8.4), m_granite, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 0.695, 0.0), Vector3(8.52, 0.05, 8.52), m_white, false, false)

	WorldBuilderUtils.add_box(mon, Vector3(0.0, 0.85, 0.0), Vector3(6.4, 0.34, 6.4), m_granite, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 1.035, 0.0), Vector3(6.52, 0.05, 6.52), m_white, false, false)

	WorldBuilderUtils.add_box(mon, Vector3(0.0, 1.20, 0.0), Vector3(4.6, 0.36, 4.6), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 1.40, 0.0), Vector3(4.78, 0.08, 4.78), m_gold, false, false)

	# Embedded 5-Pointed Star Plaza Relief on South Forecourt Apron (local z = +7.60 -> world z = -130.40)
	_add_plaza_star_relief(mon, Vector3(0.0, 0.014, 7.60), 1.56, m_granite, m_red, m_gold)

	# 4 Neat Crimson-Gold Corner Flower Planters on Tier 1 Corner Platforms (+/-4.68, 0.34, +/-4.68)
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_bush := WorldBuilderUtils.get_mat("crop_green")
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_add_monument_corner_planter(
				mon,
				Vector3(sx * 4.68, 0.34, sz * 4.68),
				m_red,
				m_gold,
				m_soil,
				m_bush
			)

	# 8 Stainless Steel Bollards with Gold Ball Finials (2 per side along +/-5.65m perimeter) + Catenary Chains
	# Stays 1.15m strictly clear of Guard Post at world (6.8, 2.52, -138.0)!
	var b_edge := 5.65
	var b_off := 3.20
	var bollard_pts: Array[Vector3] = [
		Vector3(-b_off, 0.0, -b_edge),
		Vector3( b_off, 0.0, -b_edge),
		Vector3( b_edge, 0.0, -b_off),
		Vector3( b_edge, 0.0,  b_off),
		Vector3( b_off, 0.0,  b_edge),
		Vector3(-b_off, 0.0,  b_edge),
		Vector3(-b_edge, 0.0,  b_off),
		Vector3(-b_edge, 0.0, -b_off),
	]
	for bp: Vector3 in bollard_pts:
		WorldBuilderUtils.add_cylinder(mon, bp + Vector3(0.0, 0.08, 0.0), 0.16, 0.20, 0.16, m_granite, false, false, 10)
		WorldBuilderUtils.add_cylinder(mon, bp + Vector3(0.0, 0.58, 0.0), 0.068, 0.088, 0.92, m_inox, false, false, 10)
		WorldBuilderUtils.add_cylinder(mon, bp + Vector3(0.0, 1.01, 0.0), 0.084, 0.084, 0.045, m_gold, false, false, 10)
		var knob := MeshInstance3D.new()
		var ksm := SphereMesh.new()
		ksm.radius = 0.105
		ksm.height = 0.21
		ksm.radial_segments = 10
		ksm.rings = 6
		ksm.material = m_gold
		knob.mesh = ksm
		knob.position = bp + Vector3(0.0, 1.11, 0.0)
		knob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mon.add_child(knob)
	for bi: int in range(bollard_pts.size()):
		var a := bollard_pts[bi] + Vector3(0.0, 0.94, 0.0)
		var b := bollard_pts[(bi + 1) % bollard_pts.size()] + Vector3(0.0, 0.94, 0.0)
		WorldBuilderUtils.add_catenary_chain(mon, a, b, 0.24, 10, 0.028, m_inox)

	# 4 Classic Pedestal Uplights at Tier 3 Corners (emissive night glow only, 0 dynamic lights!)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var up_pos := Vector3(sx * 2.68, 1.02, sz * 2.68)
			var up_holder := Node3D.new()
			up_holder.position = up_pos
			up_holder.rotation.y = atan2(-sx, -sz)
			mon.add_child(up_holder)
			WorldBuilderUtils.add_box(up_holder, Vector3(0.0, 0.05, 0.0), Vector3(0.32, 0.10, 0.32), m_granite, false, false)
			var lamp_can := WorldBuilderUtils.add_cylinder(up_holder, Vector3(0.0, 0.20, 0.0), 0.11, 0.13, 0.26, m_steel, false, false, 10)
			lamp_can.rotation.x = 0.36
			var lamp_rim := WorldBuilderUtils.add_cylinder(up_holder, Vector3(0.0, 0.31, 0.045), 0.12, 0.12, 0.035, m_gold, false, false, 10)
			lamp_rim.rotation.x = 0.36
			var lamp_lens := WorldBuilderUtils.add_cylinder(up_holder, Vector3(0.0, 0.325, 0.052), 0.095, 0.095, 0.02, _night_uplight_mat, false, false, 10)
			lamp_lens.rotation.x = 0.36

	# Tapered Truong Sa Lon Sovereignty Obelisk (~13.84m Total Height)
	# Stepped square pedestal (y = 1.38 .. 2.52)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 1.69, 0.0), Vector3(3.20, 0.62, 3.20), m_white, true, true)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 2.07, 0.0), Vector3(3.38, 0.14, 3.38), m_red, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 2.18, 0.0), Vector3(3.46, 0.08, 3.46), m_gold, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 2.37, 0.0), Vector3(2.68, 0.30, 2.68), m_granite, true, true)

	# Gracefully tapered 4-sided obelisk column shaft (y = 2.52 .. 10.65: bottom 2.24m -> top 1.62m)
	var ob_y0 := 2.52
	var ob_y1 := 10.65
	var ob_hw0 := 1.12
	var ob_hw1 := 0.81
	_add_tapered_frustum_box(mon, ob_y0, ob_y1, ob_hw0, ob_hw1, m_white, true)
	# Invisible solid core collider matching tapered obelisk shaft
	var ob_col_body := StaticBody3D.new()
	ob_col_body.name = "ObeliskShaftCollider"
	ob_col_body.collision_layer = 1
	ob_col_body.collision_mask = 0
	ob_col_body.position = Vector3(0.0, (ob_y0 + ob_y1) * 0.5, 0.0)
	var ob_col := CollisionShape3D.new()
	var ob_shape := BoxShape3D.new()
	ob_shape.size = Vector3(2.05, ob_y1 - ob_y0, 2.05)
	ob_col.shape = ob_shape
	ob_col_body.add_child(ob_col)
	mon.add_child(ob_col_body)

	# 4 Crimson-White Chamfered Corner Ribs tracing the exact tapered obelisk silhouette
	# White inlay sits +0.10 (outer face ob_hw+0.155), 1.5cm proud of red rib (+0.02 -> ob_hw+0.140) to eliminate Z-fighting.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p_bot := Vector3(sx * (ob_hw0 + 0.02), ob_y0 + 0.04, sz * (ob_hw0 + 0.02))
			var p_top := Vector3(sx * (ob_hw1 + 0.02), ob_y1 - 0.04, sz * (ob_hw1 + 0.02))
			WorldBuilderUtils._add_beam_between(mon, p_bot, p_top, 0.24, 0.24, m_red, false)
			var p_bot_w := Vector3(sx * (ob_hw0 + 0.10), ob_y0 + 0.06, sz * (ob_hw0 + 0.10))
			var p_top_w := Vector3(sx * (ob_hw1 + 0.10), ob_y1 - 0.06, sz * (ob_hw1 + 0.10))
			WorldBuilderUtils._add_beam_between(mon, p_bot_w, p_top_w, 0.11, 0.11, m_white, false)

	# Mid-shaft ceremonial cornice belt separating engraved stele zone from National Emblem crown zone
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 7.68, 0.0), Vector3(2.08, 0.16, 2.08), m_red, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 7.80, 0.0), Vector3(2.18, 0.08, 2.18), m_gold, false, false)

	# Crisp High-Resolution 1024x2048 Procedural Engraved North & South Sovereignty Stele Plaques
	_stele_tex = _generate_sovereignty_stele_tex()
	var stele_mat := StandardMaterial3D.new()
	stele_mat.albedo_color = Color(0.95, 0.94, 0.92)
	stele_mat.albedo_texture = _stele_tex
	stele_mat.roughness = 0.74
	stele_mat.metallic_specular = 0.20
	stele_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var ob_tilt := atan2(ob_hw0 - ob_hw1, ob_y1 - ob_y0)
	var stele_y := 5.14
	var stele_t := (stele_y - ob_y0) / (ob_y1 - ob_y0)
	var stele_z := lerpf(ob_hw0, ob_hw1, stele_t) + 0.032
	for side_z: float in [1.0, -1.0]:
		var st_holder := Node3D.new()
		st_holder.position = Vector3(0.0, stele_y, side_z * stele_z)
		st_holder.rotation.y = 0.0 if side_z > 0.0 else PI
		st_holder.rotation.x = -ob_tilt
		mon.add_child(st_holder)
		WorldBuilderUtils.add_box(st_holder, Vector3(0.0, 0.0, 0.025), Vector3(1.56, 3.16, 0.055), m_gold, false, false)
		var qm_st := QuadMesh.new()
		qm_st.size = Vector2(1.44, 3.04)
		qm_st.material = stele_mat
		var mi_st := MeshInstance3D.new()
		mi_st.mesh = qm_st
		mi_st.position = Vector3(0.0, 0.0, 0.062)
		mi_st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st_holder.add_child(mi_st)

	# High-Relief Gold-Framed National Emblem (national_emblem.png) on South & North Upper Faces
	var emb_y := 9.08
	var emb_t := (emb_y - ob_y0) / (ob_y1 - ob_y0)
	var emb_z := lerpf(ob_hw0, ob_hw1, emb_t) + 0.036
	for side_z: float in [1.0, -1.0]:
		var emb_holder := Node3D.new()
		emb_holder.position = Vector3(0.0, emb_y, side_z * emb_z)
		emb_holder.rotation.y = 0.0 if side_z > 0.0 else PI
		emb_holder.rotation.x = -ob_tilt
		mon.add_child(emb_holder)
		var med_gold := WorldBuilderUtils.add_cylinder(emb_holder, Vector3(0.0, 0.0, 0.028), 0.72, 0.75, 0.06, m_gold, false, false, 16)
		med_gold.rotation.x = PI * 0.5
		var med_red := WorldBuilderUtils.add_cylinder(emb_holder, Vector3(0.0, 0.0, 0.056), 0.63, 0.64, 0.03, m_red, false, false, 16)
		med_red.rotation.x = PI * 0.5
		WorldBuilderUtils.add_sign_panel(emb_holder, Vector3(0.0, 0.0, 0.080), Vector2(1.18, 1.18), "national_emblem.png", 0.0, true)

	# Architectural Capital Cornice & Soaring Multi-Faceted Gilded Spire Finial (~13.84m total height!)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 10.78, 0.0), Vector3(2.04, 0.26, 2.04), m_white, false, true)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 10.99, 0.0), Vector3(2.22, 0.16, 2.22), m_red, false, false)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 11.16, 0.0), Vector3(2.38, 0.18, 2.38), m_gold, false, false)
	_add_tapered_frustum_box(mon, 11.25, 11.88, 0.74, 0.54, m_white, false)
	WorldBuilderUtils.add_box(mon, Vector3(0.0, 11.94, 0.0), Vector3(1.22, 0.12, 1.22), m_gold, false, false)
	# Octagonal gilded lotus collar + 4-faceted soaring gilded spire + golden apex orb (peak = 13.84m)
	WorldBuilderUtils.add_cylinder(mon, Vector3(0.0, 12.14, 0.0), 0.52, 0.64, 0.28, m_gold, false, false, 8)
	var spire_mi := WorldBuilderUtils.add_cylinder(mon, Vector3(0.0, 12.96, 0.0), 0.04, 0.56, 1.44, m_gold, false, false, 4)
	spire_mi.rotation.y = PI * 0.25
	var spire_orb := MeshInstance3D.new()
	var s_orb_m := SphereMesh.new()
	s_orb_m.radius = 0.14
	s_orb_m.height = 0.28
	s_orb_m.radial_segments = 10
	s_orb_m.rings = 6
	s_orb_m.material = m_gold
	spire_orb.mesh = s_orb_m
	spire_orb.position = Vector3(0.0, 13.70, 0.0)
	spire_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mon.add_child(spire_orb)

	# ------------------------------------------------------------------
	# 2. Cot Co To Quoc 22.5m (0, -155) — V5.0 Wave 6 Grand Flagpole:
	#    4-tier 8.4m granite ceremonial dais, crimson-gold moldings,
	#    West/North/East low stone balustrades with open South stairs,
	#    South Navy anchor & star relief emblem, 22.5m tapered stainless
	#    mast with gold orb + halyard pulley & 5.4m x 3.6m GPU flag!
	# ------------------------------------------------------------------
	var fp := Node3D.new()
	fp.name = "NationalFlagpole"
	fp.position = Vector3(0.0, g, -155.0)
	add_child(fp)

	# 4-Tier Granite Ceremonial Dais (8.4m -> 7.0m -> 5.6m -> 4.2m) with crimson-gold moldings
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.14, 0.0), Vector3(8.4, 0.28, 8.4), m_granite, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.295, 0.0), Vector3(8.52, 0.045, 8.52), m_gold, false, false)

	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.42, 0.0), Vector3(7.0, 0.28, 7.0), m_granite, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.575, 0.0), Vector3(7.10, 0.045, 7.10), m_red, false, false)

	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.70, 0.0), Vector3(5.6, 0.28, 5.6), m_white, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.855, 0.0), Vector3(5.70, 0.045, 5.70), m_gold, false, false)

	WorldBuilderUtils.add_box(fp, Vector3(0.0, 0.99, 0.0), Vector3(4.2, 0.30, 4.2), m_granite, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 1.16, 0.0), Vector3(4.34, 0.06, 4.34), m_gold, false, false)

	# [M4] Open Ceremonial Stair Entry from the South (+Z) with solid colliders & smooth walkable stair ramp!
	for si: int in range(4):
		var sy := 0.14 + float(si) * 0.28
		var sz := 4.35 - float(si) * 0.62
		WorldBuilderUtils.add_box(fp, Vector3(0.0, sy, sz), Vector3(2.85, 0.28, 0.66), m_white if (si % 2 == 1) else m_granite, true, false)
	WorldBuilderUtils.add_collider_ramp(fp, Vector3(0.0, 0.0, 4.72), Vector3(0.0, 1.14, 2.12), 2.82, 0.12)
	for sx: float in [-1.58, 1.58]:
		WorldBuilderUtils.add_box(fp, Vector3(sx, 0.42, 3.65), Vector3(0.28, 0.84, 2.25), m_granite, true, false)
		WorldBuilderUtils.add_box(fp, Vector3(sx, 0.86, 3.65), Vector3(0.34, 0.07, 2.32), m_gold, false, false)

	# Low Stone Balustrades on West, North & East (plus short South return wings outside stair opening!)
	_add_flagpole_balustrade_run(fp, Vector3(-3.98, 0.28, -3.98), Vector3( 3.98, 0.28, -3.98), 8, m_white, m_granite, m_gold)
	_add_flagpole_balustrade_run(fp, Vector3(-3.98, 0.28, -3.98), Vector3(-3.98, 0.28,  3.98), 8, m_white, m_granite, m_gold)
	_add_flagpole_balustrade_run(fp, Vector3( 3.98, 0.28, -3.98), Vector3( 3.98, 0.28,  3.98), 8, m_white, m_granite, m_gold)
	_add_flagpole_balustrade_run(fp, Vector3(-3.98, 0.28,  3.98), Vector3(-1.72, 0.28,  3.98), 3, m_white, m_granite, m_gold)
	_add_flagpole_balustrade_run(fp, Vector3( 1.72, 0.28,  3.98), Vector3( 3.98, 0.28,  3.98), 3, m_white, m_granite, m_gold)

	# Central Mast Pedestal + Sculpted South Navy Anchor & Star Relief Emblem
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 1.74, 0.0), Vector3(1.94, 1.16, 1.94), m_white, true, true)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 2.34, 0.0), Vector3(2.10, 0.10, 2.10), m_red, false, false)
	WorldBuilderUtils.add_box(fp, Vector3(0.0, 2.42, 0.0), Vector3(2.16, 0.07, 2.16), m_gold, false, false)
	_add_navy_anchor_star_relief(fp, Vector3(0.0, 1.74, 0.99), m_red, m_gold)

	# 22.5m Tapered Stainless Steel Mast + Golden Orb + Halyard Pulley Bracket & Halyard Line
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 2.68, 0.0), 0.42, 0.56, 0.48, m_granite, false, false, 12)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 12.60, 0.0), 0.095, 0.24, 19.90, m_inox, true, true, 14)
	# Decorative gold mast collars along shaft
	for cy: float in [6.5, 12.5, 18.2]:
		var cr := lerpf(0.24, 0.095, (cy - 2.65) / 19.90) + 0.025
		WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, cy, 0.0), cr, cr, 0.14, m_gold, false, false, 12)
	# Crown collar + golden orb at y = 22.78m (mast top = 22.55m)
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.0, 22.48, 0.0), 0.22, 0.18, 0.22, m_gold, false, false, 12)
	var fp_orb := MeshInstance3D.new()
	var fp_sm := SphereMesh.new()
	fp_sm.radius = 0.26
	fp_sm.height = 0.52
	fp_sm.radial_segments = 12
	fp_sm.rings = 8
	fp_sm.material = m_gold
	fp_orb.mesh = fp_sm
	fp_orb.position = Vector3(0.0, 22.80, 0.0)
	fp_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fp.add_child(fp_orb)
	# Halyard pulley bracket + pulley wheel + taut stainless halyard rope + brass cleat on pedestal
	WorldBuilderUtils.add_box(fp, Vector3(0.24, 22.24, 0.0), Vector3(0.36, 0.06, 0.08), m_inox, false, false)
	var pulley := WorldBuilderUtils.add_cylinder(fp, Vector3(0.38, 22.14, 0.0), 0.08, 0.08, 0.05, m_gold, false, false, 10)
	pulley.rotation.x = PI * 0.5
	WorldBuilderUtils.add_cylinder(fp, Vector3(0.38, 12.25, 0.0), 0.012, 0.012, 19.6, m_white, false, false, 6)
	WorldBuilderUtils.add_box(fp, Vector3(0.42, 2.48, 0.0), Vector3(0.14, 0.08, 0.24), m_gold, false, false)

	var flag_pivot := Node3D.new()
	flag_pivot.name = "FlagCloth"
	flag_pivot.position = Vector3(0.0, 20.15, 0.0)
	fp.add_child(flag_pivot)
	# Grand 2:3 ratio GPU wind-animated Vietnam National Flag (5.4m x 3.6m)
	WorldBuilderUtils.add_vietnam_flag(flag_pivot, Vector3(2.84, 0.0, 0.0), 5.4, 3.6, true)
	_flag_cloth = flag_pivot

	# ------------------------------------------------------------------
	# 3. So Chi Huy Quan Dao Truong Sa (0, -218) — V5.0 Wave 6 Majestic 3-Story
	#    Joint Command HQ (36.0m x 13.8m x 16.2m total height):
	#    - Raised 3-story central core + symmetrical 2.5-story East & West wings
	#    - Front wall strictly at local z = +6.9 (world -211.1), keeping BOTH
	#      existing InteriorManager doors 100% unobstructed:
	#        hq_command:       world (0.0, 2.52, -207.2) = local (0.0, 0.0, +10.8)
	#        commander_office: world (14.0, 2.52, -209.0) = local (14.0, 0.0, +9.0)
	#    - Grand granite South portico with 4 pairs of 2-story round columns,
	#      red-carpeted ceremonial steps, 2F & 3F white baluster balconies,
	#      2-tier hipped red-tile roofs, National Emblem + procedural gold signboard,
	#      2 rooftop VSAT domes, strategic lattice comms mast & emissive uplights!
	# ------------------------------------------------------------------
	var hq := Node3D.new()
	hq.name = "CommandHQ"
	hq.position = Vector3(0.0, g, -218.0)
	add_child(hq)

	# Lower 2-Story Main Wing & Core Volume: 36.0m x 9.6m x 13.8m (local x in [-18, +18], z in [-6.9, +6.9])
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 4.80, 0.0), Vector3(36.0, 9.60, 13.8), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(hq, 36.0, 9.60, 13.8, m_white, 0.64, 4.88)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 9.52, 0.0), Vector3(36.32, 0.16, 14.12), m_red, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 9.66, 0.0), Vector3(36.44, 0.10, 14.24), m_gold, false, false)

	# Raised 3rd-Story Central Core Pavilion (18.4m x 4.2m x 13.2m, y = 9.60..13.80)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 11.70, -0.15), Vector3(18.4, 4.20, 13.2), m_cream, true, true)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 13.72, -0.15), Vector3(18.76, 0.24, 13.56), m_white, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 13.52, -0.15), Vector3(18.66, 0.14, 13.46), m_red, false, false)
	for sx: float in [-9.2, 9.2]:
		for sz: float in [-6.75, 6.45]:
			WorldBuilderUtils.add_box(hq, Vector3(sx, 11.70, sz), Vector3(0.36, 4.20, 0.36), m_white, false, false)

	# Authentic 2-Tier Vietnamese Military Hipped Red-Tile Roof over Central 3-Story Pavilion (Peak = 16.20m!)
	WorldBuilderUtils.add_hip_roof(hq, Vector3(0.0, 13.80, -0.15), 18.8, 13.4, 1.50, m_roof, 1.05, true)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 14.95, -0.15), Vector3(12.2, 0.72, 7.6), m_white, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 14.95, -0.15), Vector3(12.34, 0.14, 7.74), m_red, false, false)
	WorldBuilderUtils.add_hip_roof(hq, Vector3(0.0, 15.26, -0.15), 12.4, 7.8, 0.94, m_roof, 0.82, true)

	# Symmetrical 2.5-Story East & West Wing Hipped Red-Tile Roofs (y = 9.68 .. 12.15)
	for side_x: float in [-1.0, 1.0]:
		var wx_c := side_x * 13.40
		WorldBuilderUtils.add_hip_roof(hq, Vector3(wx_c, 9.68, 0.0), 9.6, 13.8, 2.35, m_roof, 0.85, true)
		# Crisp South 2.5F architectural dormer pediment accent on each wing roof
		WorldBuilderUtils.add_box(hq, Vector3(wx_c, 10.55, 5.85), Vector3(3.2, 1.35, 1.6), m_cream, false, false)
		WorldBuilderUtils.add_pitched_gable_roof(hq, Vector3(wx_c, 11.20, 5.85), 3.3, 1.8, 0.78, m_roof, m_white, 0.25, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx_c, 10.58, 6.66), 0.0, 1.45, 0.95, false, false)

	# [M4] Grand Granite South Portico with solid colliders & smooth walkable stair ramp (no 32cm foot sinking!)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 0.16, 8.25), Vector3(11.6, 0.32, 2.70), m_granite, true, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 0.10, 9.80), Vector3(12.0, 0.20, 0.44), m_granite, true, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 0.045, 10.18), Vector3(12.4, 0.09, 0.38), m_granite, true, false)
	WorldBuilderUtils.add_collider_ramp(hq, Vector3(0.0, 0.0, 10.42), Vector3(0.0, 0.32, 9.56), 11.4, 0.08)
	# Red-carpeted ceremonial steps flowing from portico threshold down to South plaza approach!
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 0.332, 8.28), Vector3(3.30, 0.025, 2.66), m_red, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 0.212, 9.80), Vector3(3.30, 0.025, 0.46), m_red, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 0.102, 10.18), Vector3(3.30, 0.025, 0.40), m_red, false, false)
	for rx: float in [-1.56, 1.56]:
		WorldBuilderUtils.add_box(hq, Vector3(rx, 0.338, 8.28), Vector3(0.08, 0.022, 2.64), m_gold, false, false)
		WorldBuilderUtils.add_box(hq, Vector3(rx, 0.218, 9.80), Vector3(0.08, 0.022, 0.45), m_gold, false, false)
		WorldBuilderUtils.add_box(hq, Vector3(rx, 0.108, 10.18), Vector3(0.08, 0.022, 0.39), m_gold, false, false)

	# 4 Pairs of Tall 2-Story Round Portico Columns (8 columns total, non-colliding, cast_shadow = OFF!)
	var col_xs: Array[float] = [-5.30, -4.55, -2.58, -1.92, 1.92, 2.58, 4.55, 5.30]
	for cx: float in col_xs:
		WorldBuilderUtils.add_box(hq, Vector3(cx, 0.48, 9.28), Vector3(0.54, 0.32, 0.54), m_granite, false, false)
		WorldBuilderUtils.add_cylinder(hq, Vector3(cx, 4.78, 9.28), 0.18, 0.22, 8.32, m_white, false, false, 10)
		WorldBuilderUtils.add_box(hq, Vector3(cx, 8.98, 9.28), Vector3(0.50, 0.20, 0.50), m_white, false, false)
		WorldBuilderUtils.add_box(hq, Vector3(cx, 8.85, 9.28), Vector3(0.46, 0.07, 0.46), m_gold, false, false)

	# Portico Entablature Beam + Sunlit Crimson-Gold Signboard + Gabled Portico Pediment + National Emblem!
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 9.72, 8.26), Vector3(11.9, 1.38, 2.74), m_white, false, true)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 10.44, 8.26), Vector3(12.1, 0.12, 2.86), m_gold, false, false)
	WorldBuilderUtils.add_pitched_gable_roof(hq, Vector3(0.0, 10.50, 8.22), 11.8, 2.75, 1.55, m_roof, m_white, 0.38, true, false)

	# Crisp Procedural Golden Signboard "SỞ CHỈ HUY QUẦN ĐẢO TRƯỜNG SA" (1024x256, 0 emojis!)
	_hq_sign_tex = _generate_hq_signboard_tex()
	var hq_sign_mat := StandardMaterial3D.new()
	hq_sign_mat.albedo_color = Color(0.95, 0.94, 0.92)
	hq_sign_mat.albedo_texture = _hq_sign_tex
	hq_sign_mat.roughness = 0.72
	hq_sign_mat.metallic_specular = 0.20
	hq_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 9.72, 9.65), Vector3(9.64, 1.28, 0.08), m_gold, false, false)
	var hq_sign_qm := QuadMesh.new()
	hq_sign_qm.size = Vector2(9.48, 1.14)
	hq_sign_qm.material = hq_sign_mat
	var hq_sign_mi := MeshInstance3D.new()
	hq_sign_mi.mesh = hq_sign_qm
	hq_sign_mi.position = Vector3(0.0, 9.72, 9.705)
	hq_sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hq.add_child(hq_sign_mi)

	# Projecting Classical South Pediment Frontispiece proud of portico roof eave (z = 10.09 > roof eave 9.975 / fascia 10.035)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 11.38, 8.27), Vector3(3.24, 1.92, 3.64), m_white, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 10.45, 8.30), Vector3(3.40, 0.08, 3.66), m_gold, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 12.28, 8.28), Vector3(3.38, 0.12, 3.68), m_gold, false, false)
	for px: float in [-1.50, 1.50]:
		WorldBuilderUtils.add_box(hq, Vector3(px, 11.38, 10.10), Vector3(0.18, 1.72, 0.06), m_gold, false, false)
	WorldBuilderUtils.add_pitched_gable_roof(hq, Vector3(0.0, 12.34, 8.25), 3.24, 3.60, 0.76, m_roof, m_white, 0.24, false, false)

	# Large Vietnam National Emblem mounted cleanly proud on the flush South pediment face (100% unobstructed!)
	var ped_med := WorldBuilderUtils.add_cylinder(hq, Vector3(0.0, 11.38, 10.13), 0.78, 0.80, 0.08, m_gold, false, false, 16)
	ped_med.rotation.x = PI * 0.5
	WorldBuilderUtils.add_sign_panel(hq, Vector3(0.0, 11.38, 10.185), Vector2(1.42, 1.42), "national_emblem.png", 0.0, true)

	# 2nd & 3rd Floor White Baluster Balconies (all cast_shadow = OFF!)
	WorldBuilderUtils.add_balcony(hq, Vector3(0.0, 4.88, 6.90), 0.0, 10.6, 1.92, false, 0.0)
	WorldBuilderUtils.add_balcony(hq, Vector3(-13.4, 4.88, 6.90), 0.0, 5.4, 1.15, false, 0.0)
	WorldBuilderUtils.add_balcony(hq, Vector3( 13.4, 4.88, 6.90), 0.0, 5.4, 1.15, false, 0.0)
	# 3rd-Floor Ceremonial Balcony flanking the portico roof on the South 3F facade
	WorldBuilderUtils.add_balcony(hq, Vector3(-6.9, 9.76, 6.45), 0.0, 3.8, 1.10, false, 0.0)
	WorldBuilderUtils.add_balcony(hq, Vector3( 6.9, 9.76, 6.45), 0.0, 3.8, 1.10, false, 0.0)

	# Formal Double Doorways (Main HQ Hall & East Wing Commander Office 100% Unobstructed!)
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(0.0, 0.30, 6.90), 0.0, 3.10, 3.15, true, "wood", false, false)
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(0.0, 5.00, 6.90), 0.0, 2.30, 2.42, true, "glass", false, false)
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(14.0, 0.0, 6.90), 0.0, 1.95, 2.60, true, "wood", true, true, 0.52)
	WorldBuilderUtils.add_framed_doorway(hq, Vector3(-14.0, 0.0, 6.90), 0.0, 1.95, 2.60, true, "wood", true, true, 0.52)

	# Crisp Official Crimson-Gold Exterior Plaque above West Wing South Doorway (-14.0, 0.0, +6.90):
	# Y in [3.56..4.28] clears canopy peak (3.18m) by +0.38m and 2F balcony slab (4.76m) by +0.48m! Batched static.
	_west_wing_plaque_tex = _generate_west_wing_plaque_tex()
	var ww_plaque_mat := StandardMaterial3D.new()
	ww_plaque_mat.albedo_color = Color(0.95, 0.94, 0.92)
	ww_plaque_mat.albedo_texture = _west_wing_plaque_tex
	ww_plaque_mat.roughness = 0.70
	ww_plaque_mat.metallic_specular = 0.22
	ww_plaque_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	WorldBuilderUtils.add_box(hq, Vector3(-14.0, 3.92, 6.94), Vector3(3.16, 0.72, 0.08), m_gold, false, false)
	var ww_plaque_qm := QuadMesh.new()
	ww_plaque_qm.size = Vector2(3.04, 0.60)
	ww_plaque_qm.material = ww_plaque_mat
	var ww_plaque_mi := MeshInstance3D.new()
	ww_plaque_mi.mesh = ww_plaque_qm
	ww_plaque_mi.position = Vector3(-14.0, 3.92, 6.992)
	ww_plaque_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hq.add_child(ww_plaque_mi)

	# Recessed Shuttered Windows on ALL 4 Facades across Stories 1, 2 & 3 (cast_shadow = OFF!)
	for wx: float in [-9.6, 9.6]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 2.60, 6.90), 0.0, 1.85, 1.55, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 7.00, 6.90), 0.0, 1.85, 1.55, true, false)
	for wx: float in [-13.8, 13.8]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 7.00, 6.90), 0.0, 1.90, 1.55, true, false)
	for wx: float in [-6.8, -3.4, 3.4, 6.8]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 11.75, 6.45), 0.0, 1.65, 1.45, true, false)
	for wx: float in [-14.0, -9.2, -4.6, 0.0, 4.6, 9.2, 14.0]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 2.60, -6.90), PI, 1.85, 1.55, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 7.00, -6.90), PI, 1.85, 1.55, true, false)
	for wx: float in [-6.2, -2.1, 2.1, 6.2]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(wx, 11.75, -6.75), PI, 1.65, 1.45, true, false)
	for wz: float in [-3.4, 3.4]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(-18.0, 2.60, wz), -PI * 0.5, 1.75, 1.50, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3(-18.0, 7.00, wz), -PI * 0.5, 1.75, 1.50, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3( 18.0, 2.60, wz),  PI * 0.5, 1.75, 1.50, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3( 18.0, 7.00, wz),  PI * 0.5, 1.75, 1.50, true, false)
	for wz: float in [-3.2, 3.0]:
		WorldBuilderUtils.add_recessed_window(hq, Vector3(-9.20, 11.75, wz), -PI * 0.5, 1.60, 1.40, true, false)
		WorldBuilderUtils.add_recessed_window(hq, Vector3( 9.20, 11.75, wz),  PI * 0.5, 1.60, 1.40, true, false)

	# Rooftop Equipment: 2 White VSAT Satellite Domes + Strategic Lattice Comms Mast + Water Tanks + AC Units
	for side_x: float in [-1.0, 1.0]:
		var vx := side_x * 13.4
		var vz := -2.6
		WorldBuilderUtils.add_box(hq, Vector3(vx, 10.55, vz), Vector3(3.4, 1.85, 3.4), m_white, false, false)
		WorldBuilderUtils.add_cylinder(hq, Vector3(vx, 11.78, vz), 0.78, 0.94, 0.65, m_steel, false, false, 12)
		var vsat := MeshInstance3D.new()
		var vsm := SphereMesh.new()
		vsm.radius = 1.28
		vsm.height = 2.56
		vsm.radial_segments = 14
		vsm.rings = 8
		vsm.material = m_white
		vsat.mesh = vsm
		vsat.position = Vector3(vx, 12.92, vz)
		vsat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hq.add_child(vsat)
		WorldBuilderUtils.add_cylinder(hq, Vector3(vx, 12.08, vz), 1.05, 1.05, 0.14, m_gold, false, false, 12)

	# Tall Strategic Lattice Comms Mast behind 3rd-Floor Core (y = 13.8 .. 22.0m, 0 shadows!)
	_add_hq_lattice_comms_mast(hq, Vector3(0.0, 13.80, -5.60), m_steel, m_white, m_inox, WorldBuilderUtils.get_mat("beacon_red"))

	# Rear mechanical deck with stainless water tanks + exterior split AC condensers
	WorldBuilderUtils.add_box(hq, Vector3(-12.6, 10.15, -5.2), Vector3(4.8, 1.2, 2.4), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(hq, Vector3(-13.7, 10.75, -5.2), PI * 0.5, 0.88)
	WorldBuilderUtils.add_rooftop_water_tank(hq, Vector3(-11.5, 10.75, -5.2), PI * 0.5, 0.88)
	WorldBuilderUtils.add_ac_unit(hq, Vector3(-18.0, 4.35, 0.0), -PI * 0.5)
	WorldBuilderUtils.add_ac_unit(hq, Vector3( 18.0, 4.35, 0.0),  PI * 0.5)
	WorldBuilderUtils.add_ac_unit(hq, Vector3(-10.5, 4.35, -6.9), PI)
	WorldBuilderUtils.add_ac_unit(hq, Vector3( 10.5, 4.35, -6.9), PI)

	# Warm Nocturnal Architectural Facade Uplight Accent Strips (emissive only, 0 dynamic lights!)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 8.96, 9.48), Vector3(11.4, 0.07, 0.12), _night_uplight_mat, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 10.42, 9.66), Vector3(9.6, 0.06, 0.08), _night_uplight_mat, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(-13.4, 9.44, 7.04), Vector3(8.6, 0.07, 0.08), _night_uplight_mat, false, false)
	WorldBuilderUtils.add_box(hq, Vector3( 13.4, 9.44, 7.04), Vector3(8.6, 0.07, 0.08), _night_uplight_mat, false, false)
	WorldBuilderUtils.add_box(hq, Vector3(0.0, 13.46, 6.54), Vector3(17.8, 0.07, 0.08), _night_uplight_mat, false, false)
	for cx_u: float in [-4.92, -2.25, 2.25, 4.92]:
		WorldBuilderUtils.add_box(hq, Vector3(cx_u, 0.66, 9.28), Vector3(0.92, 0.05, 0.18), _night_uplight_mat, false, false)

	# V6.0 Wave 4: Dignified Command HQ Courtyard Fence, Grand Main Gate, 2 Guardhouses, Flowerbeds & Walkways
	_build_command_hq_courtyard_and_gate(
		hq,
		m_granite,
		m_white,
		m_cream,
		m_red,
		m_gold,
		m_roof,
		m_soil,
		m_bush,
		hq_sign_mat
	)

	# Updated Hardware Occluder Boxes matching exact 3-Story Command HQ massing
	occluder_boxes.append(AABB(Vector3(-17.4, g, -224.4), Vector3(34.8, 9.4, 13.0)))
	occluder_boxes.append(AABB(Vector3(-8.8, g + 9.4, -224.2), Vector3(17.6, 4.2, 12.6)))

	# ------------------------------------------------------------------
	# 4. Nha Khach Thu Do (-46, -172) — V12.0.0 Dignified 3-Story Military-Civilian
	#    Capital Guest House (20.0m x 11.8m x 14.6m, X[-56..-36], Z[-179.3..-164.7],
	#    2-tier hipped red-tile roof peaking ~14.8m, 4-column 2-story East portico,
	#    smooth ramp tam cap steps, 2F & 3F balconies, CPU signboard, flowerbeds,
	#    veranda tea sets & emissive uplights; East door (-34.2, -172.0) = local (+11.8, 0) 100% clear!)
	# ------------------------------------------------------------------
	var gh := Node3D.new()
	gh.name = "CapitalGuestHouse"
	gh.position = Vector3(-46.0, g, -172.0)
	add_child(gh)

	# 3-Story Main Massing (20.0m x 11.8m x 14.6m -> world X[-56.0..-36.0], Z[-179.3..-164.7], West trim -56.12 >= -56.2!)
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 5.90, 0.0), Vector3(20.0, 11.80, 14.6), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(gh, 20.0, 11.80, 14.6, m_white, 0.56, 4.00)
	# Additional 3-story white-red-gold horizontal belt courses matching CommandHQ architectural language
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 7.90, 0.0), Vector3(20.22, 0.20, 14.82), m_white, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 7.74, 0.0), Vector3(20.18, 0.09, 14.78), m_red, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 11.58, 0.0), Vector3(20.24, 0.14, 14.84), m_red, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 11.72, 0.0), Vector3(20.32, 0.09, 14.92), m_gold, false, false)

	# Authentic 2-Tier Hipped Red-Tile Roof (Y = 11.80 -> lower ridge 13.45 -> upper ridge 14.80m!)
	WorldBuilderUtils.add_hip_roof(gh, Vector3(0.0, 11.80, 0.0), 20.2, 14.8, 1.65, m_roof, 0.85, true)
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 13.05, 0.0), Vector3(12.6, 0.80, 8.2), m_white, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 13.05, 0.0), Vector3(12.74, 0.14, 8.34), m_red, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(0.0, 13.42, 0.0), Vector3(12.80, 0.08, 8.40), m_gold, false, false)
	WorldBuilderUtils.add_hip_roof(gh, Vector3(0.0, 13.45, 0.0), 12.8, 8.4, 1.35, m_roof, 0.65, true)

	# Grand East Portico (+X) Granite Steps + Red Carpet + Smooth Collider Ramp (door_pos local (+11.8, 0, 0) 100% clear!)
	WorldBuilderUtils.add_box(gh, Vector3(10.82, 0.14, 0.0), Vector3(1.66, 0.28, 6.80), m_granite, true, false)
	WorldBuilderUtils.add_box(gh, Vector3(11.84, 0.09, 0.0), Vector3(0.38, 0.18, 7.10), m_granite, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(12.22, 0.045, 0.0), Vector3(0.38, 0.09, 7.40), m_granite, false, false)
	WorldBuilderUtils.add_collider_ramp(gh, Vector3(12.48, 0.0, 0.0), Vector3(11.60, 0.28, 0.0), 6.60, 0.08)
	# Ceremonial red carpet runner + gold borders up East portico steps
	WorldBuilderUtils.add_box(gh, Vector3(10.84, 0.292, 0.0), Vector3(1.66, 0.022, 2.40), m_red, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(11.84, 0.192, 0.0), Vector3(0.40, 0.022, 2.40), m_red, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(12.22, 0.102, 0.0), Vector3(0.40, 0.022, 2.40), m_red, false, false)
	for gh_rz: float in [-1.14, 1.14]:
		WorldBuilderUtils.add_box(gh, Vector3(10.84, 0.298, gh_rz), Vector3(1.64, 0.020, 0.07), m_gold, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(11.84, 0.198, gh_rz), Vector3(0.39, 0.020, 0.07), m_gold, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(12.22, 0.108, gh_rz), Vector3(0.39, 0.020, 0.07), m_gold, false, false)

	# 4 Tall 2-Story Round White Portico Columns (non-colliding, cast_shadow = OFF!)
	for gh_cz: float in [-2.95, -1.48, 1.48, 2.95]:
		WorldBuilderUtils.add_box(gh, Vector3(11.42, 0.42, gh_cz), Vector3(0.50, 0.28, 0.50), m_granite, false, false)
		WorldBuilderUtils.add_cylinder(gh, Vector3(11.42, 4.08, gh_cz), 0.17, 0.20, 7.06, m_white, false, false, 10)
		WorldBuilderUtils.add_box(gh, Vector3(11.42, 7.66, gh_cz), Vector3(0.48, 0.18, 0.48), m_white, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(11.42, 7.52, gh_cz), Vector3(0.44, 0.06, 0.44), m_gold, false, false)

	# Formal East Entrance Doorway + 2F & 3F White Baluster Balconies + Overhead Arched Pediment Canopy
	WorldBuilderUtils.add_framed_doorway(gh, Vector3(10.0, 0.28, 0.0), PI * 0.5, 2.40, 2.72, true, "wood", false, false)
	WorldBuilderUtils.add_balcony(gh, Vector3(10.0, 4.00, 0.0), PI * 0.5, 6.20, 1.32, false, 0.0)
	WorldBuilderUtils.add_framed_doorway(gh, Vector3(10.0, 4.12, 0.0), PI * 0.5, 1.90, 2.25, true, "glass", false, false)
	WorldBuilderUtils.add_balcony(gh, Vector3(10.0, 7.90, 0.0), PI * 0.5, 6.80, 1.66, false, 0.0)
	WorldBuilderUtils.add_framed_doorway(gh, Vector3(10.0, 8.02, 0.0), PI * 0.5, 1.90, 2.25, true, "glass", false, false)
	# Overhead Arched/Gabled Portico Canopy crowning the 3F East Balcony (Y = 10.65..11.80)
	WorldBuilderUtils.add_box(gh, Vector3(10.80, 10.72, 0.0), Vector3(1.66, 0.34, 6.90), m_white, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(10.80, 10.92, 0.0), Vector3(1.74, 0.08, 7.00), m_gold, false, false)
	WorldBuilderUtils.add_pitched_gable_roof(gh, Vector3(10.80, 10.96, 0.0), 1.68, 6.84, 1.05, m_roof, m_white, 0.28, false, false)

	# Crisp CPU-Rasterized Signboard "NHÀ KHÁCH THỦ ĐÔ · QUÂN DÂN TRƯỜNG SA" mounted on Portico Entablature Fascia
	_guest_house_sign_tex = _generate_guest_house_signboard_tex()
	var gh_sign_mat := StandardMaterial3D.new()
	gh_sign_mat.albedo_color = Color(0.96, 0.95, 0.93)
	gh_sign_mat.albedo_texture = _guest_house_sign_tex
	gh_sign_mat.roughness = 0.70
	gh_sign_mat.metallic_specular = 0.22
	gh_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	WorldBuilderUtils.add_box(gh, Vector3(11.68, 7.66, 0.0), Vector3(0.08, 0.98, 5.56), m_gold, false, false)
	var gh_sign_qm := QuadMesh.new()
	gh_sign_qm.size = Vector2(5.42, 0.86)
	gh_sign_qm.material = gh_sign_mat
	var gh_sign_mi := MeshInstance3D.new()
	gh_sign_mi.mesh = gh_sign_qm
	gh_sign_mi.position = Vector3(11.735, 7.66, 0.0)
	gh_sign_mi.rotation.y = PI * 0.5
	gh_sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gh.add_child(gh_sign_mi)

	# 2 Symmetrical Porch Flowerbeds (Z = +-5.02, clearing door_pos & street pots at (+11.6, +-4.0)!)
	# + 2 Outdoor Veranda Tea Table Sets shifted North/West to (10.52, +-6.12) clearing IslandStreetLife trash bin at (-35.0, -164.5) = local (+11.0, +7.5) by >= 0.72m!
	for gh_sz: float in [-1.0, 1.0]:
		var gh_fz := gh_sz * 5.02
		WorldBuilderUtils.add_box(gh, Vector3(10.64, 0.22, gh_fz), Vector3(1.16, 0.44, 1.12), m_white, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(10.64, 0.45, gh_fz), Vector3(1.22, 0.05, 1.16), m_red, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(10.64, 0.42, gh_fz), Vector3(0.98, 0.08, 0.96), m_soil, false, false)
		for gh_boff: float in [-0.28, 0.0, 0.28]:
			var gh_bmi := MeshInstance3D.new()
			var gh_bsm := SphereMesh.new()
			gh_bsm.radius = 0.28 if absf(gh_boff) > 0.1 else 0.34
			gh_bsm.height = gh_bsm.radius * 1.75
			gh_bsm.radial_segments = 10
			gh_bsm.rings = 6
			gh_bsm.material = m_bush
			gh_bmi.mesh = gh_bsm
			gh_bmi.position = Vector3(10.64, 0.65, gh_fz + gh_boff)
			gh_bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gh.add_child(gh_bmi)
		# Outdoor coastal wooden tea table + 2 stools flanking veranda corners (local (10.52, +-6.12), >=0.72m clear of trash bin!)
		var gh_tz := gh_sz * 6.12
		WorldBuilderUtils.add_cylinder(gh, Vector3(10.52, 0.36, gh_tz), 0.06, 0.08, 0.70, m_wood, false, false, 8)
		WorldBuilderUtils.add_cylinder(gh, Vector3(10.52, 0.72, gh_tz), 0.40, 0.40, 0.05, m_wood, false, false, 12)
		WorldBuilderUtils.add_cylinder(gh, Vector3(11.08, 0.24, gh_tz - gh_sz * 0.26), 0.17, 0.17, 0.46, m_wood, false, false, 8)
		WorldBuilderUtils.add_cylinder(gh, Vector3(11.08, 0.24, gh_tz + gh_sz * 0.26), 0.17, 0.17, 0.46, m_wood, false, false, 8)

	# Recessed Shuttered Windows across ALL 3 Stories on ALL 4 Facades (cast_shadow = OFF!)
	var gh_floor_ys: Array[float] = [2.15, 5.95, 9.78]
	for gh_wy: float in gh_floor_ys:
		for gh_wz: float in [-4.9, 4.9]:
			WorldBuilderUtils.add_recessed_window(gh, Vector3( 10.0, gh_wy, gh_wz),  PI * 0.5, 1.65, 1.45, true, false)
			WorldBuilderUtils.add_recessed_window(gh, Vector3(-10.0, gh_wy, gh_wz), -PI * 0.5, 1.65, 1.45, true, false)
		WorldBuilderUtils.add_recessed_window(gh, Vector3(-10.0, gh_wy, 0.0), -PI * 0.5, 1.75, 1.45, true, false)
		for gh_wx: float in [-6.2, 0.0, 6.2]:
			WorldBuilderUtils.add_recessed_window(gh, Vector3(gh_wx, gh_wy,  7.3), 0.0, 1.75, 1.45, true, false)
			WorldBuilderUtils.add_recessed_window(gh, Vector3(gh_wx, gh_wy, -7.3), PI,  1.75, 1.45, true, false)

	# Nocturnal Architectural Emissive Facade Uplight Strips (0 dynamic lights!)
	WorldBuilderUtils.add_box(gh, Vector3(11.62, 7.12, 0.0), Vector3(0.08, 0.06, 6.20), _night_uplight_mat, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(11.62, 10.68, 0.0), Vector3(0.08, 0.06, 6.60), _night_uplight_mat, false, false)
	WorldBuilderUtils.add_box(gh, Vector3(10.08, 11.46, 0.0), Vector3(0.08, 0.06, 13.80), _night_uplight_mat, false, false)
	for gh_czu: float in [-2.95, -1.48, 1.48, 2.95]:
		WorldBuilderUtils.add_box(gh, Vector3(11.42, 0.58, gh_czu), Vector3(0.56, 0.05, 0.56), _night_uplight_mat, false, false)

	# Rooftop mechanical box + stainless water tank + split AC condensers
	WorldBuilderUtils.add_box(gh, Vector3(-6.2, 12.60, -3.4), Vector3(3.4, 1.6, 2.6), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(gh, Vector3(-6.2, 13.42, -3.4), 0.0, 0.88)
	WorldBuilderUtils.add_ac_unit(gh, Vector3(-3.0, 3.6,  7.3), 0.0)
	WorldBuilderUtils.add_ac_unit(gh, Vector3( 3.0, 3.6, -7.3), PI)
	WorldBuilderUtils.add_ac_unit(gh, Vector3(-10.0, 3.6, 2.2), -PI * 0.5)
	occluder_boxes.append(AABB(Vector3(-55.6, g, -179.0), Vector3(19.2, 11.4, 14.0)))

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
	# Sacred Chùa Trường Sa Lớn horizontal lacquer plaque proudly forward of central column & cleanly below capitals/roof soffit
	WorldBuilderUtils.add_framed_sign(pag, Vector3(hall_cx, 4.40, front_col_z + 0.28), Vector2(4.4, 1.10), "signs/sign_pagoda.png", 0.0, m_gold)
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
	# 7A. Vuon Hoa Bang Vuong Nho (86, -192) — Former lighthouse site
	#     transformed into a serene stone-paved Bang Vuong garden in front
	#     of Chua Truong Sa Lon with stone planters, benches & footpaths!
	# ------------------------------------------------------------------
	_build_bang_vuong_mini_garden(
		m_granite,
		m_white,
		WorldBuilderUtils.get_mat("plaza"),
		m_soil,
		m_bush,
		m_red,
		m_gold
	)

	# ------------------------------------------------------------------
	# 7B. Ngon Hai Dang Truong Sa 30m — Relocated to SE Coastal Cape
	#     (216.0, 2.40, -138.0), with walkable 30m Observation Balcony,
	#     solid 360-deg circular railing collider, 2 sightseeing naval
	#     binoculars, turret iron access door & rotating volumetric beam!
	# ------------------------------------------------------------------
	_build_se_cape_lighthouse(m_cream, m_white, m_red, m_roof, m_granite, m_steel, m_gold, m_win)

	# 8. San Bong Chuyen 3v3 relocated to West Town Community Complex (-240.0, 2.52, -203.0) in fishing_lock_and_town.gd
	#    (Former coastal plot (-116, -125) now houses CivilianHouse_10 & CivilianHouse_11!)

	# ------------------------------------------------------------------
	# 9. Kho Hau Can - Ky Thuat Quan Dao Truong Sa (41.0, 2.52, -138.0)
	#    Upgraded 22m x 6.8m x 13m naval logistics & technical warehouse
	#    (X[30.0..52.0], Z[-144.5..-131.5]), South loading canopy, 2 roll-up
	#    cargo bays, procedural signboard, 20ft container + static forklift on
	#    West flank, keeping main door X[40..47] at Z=-130.6 & KamAZ-65224
	#    parking (44.8, 2.52, -124.0) 100% unobstructed!
	# ------------------------------------------------------------------
	var wh := Node3D.new()
	wh.name = "LogisticsWarehouse"
	wh.position = Vector3(41.0, g, -138.0)
	add_child(wh)
	var m_roof_metal := WorldBuilderUtils.get_mat("roof_metal")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_teal := WorldBuilderUtils.get_mat("container_teal")
	var m_fork_y := WorldBuilderUtils.get_mat("crane_yellow")
	var m_wood_crate := WorldBuilderUtils.get_mat("wood_brown")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")

	# Main 22.0m x 6.8m x 13.0m warehouse hall + white structural trim & vertical pilasters
	WorldBuilderUtils.add_box(wh, Vector3(0.0, 3.4, 0.0), Vector3(22.0, 6.8, 13.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(wh, 22.0, 6.8, 13.0, m_white, 0.52, -1.0)
	for px_p: float in [-5.5, 0.0, 5.5]:
		WorldBuilderUtils.add_box(wh, Vector3(px_p, 3.4, -6.54), Vector3(0.32, 6.72, 0.14), m_white, false, false)
	WorldBuilderUtils.add_box(wh, Vector3(-1.2, 3.4, 6.54), Vector3(0.36, 6.72, 0.14), m_white, false, false)
	WorldBuilderUtils.add_pitched_gable_roof(wh, Vector3(0.0, 6.8, 0.0), 22.0, 13.0, 2.35, m_roof_metal, m_cream, 0.90, true, true)
	# Twin rooftop stainless turbine exhaust vents (cast_shadow = OFF)
	for vx_r: float in [-5.4, 5.4]:
		WorldBuilderUtils.add_cylinder(wh, Vector3(vx_r, 8.95, 0.0), 0.34, 0.38, 0.42, m_steel, false, false, 10)
		WorldBuilderUtils.add_cylinder(wh, Vector3(vx_r, 9.32, 0.0), 0.48, 0.44, 0.34, m_inox, false, false, 10)

	# South Loading Canopy (Z = -131.5..-128.5 -> local z in [+6.5..+9.5], clear headroom 4.45m!)
	# Support columns placed STRICTLY outside X[40..47] (local x in [-1.0..+6.0]) & clear of East pallet bay (x=48.1..50.8)!
	var can_col_xs: Array[float] = [-10.2, -2.2, 6.8, 10.8]
	for cx_c: float in can_col_xs:
		WorldBuilderUtils.add_box(wh, Vector3(cx_c, 0.24, 9.25), Vector3(0.42, 0.48, 0.42), m_granite, true, false)
		WorldBuilderUtils.add_box(wh, Vector3(cx_c, 2.46, 9.25), Vector3(0.24, 4.10, 0.24), m_steel, true, false)
		WorldBuilderUtils.add_cylinder(wh, Vector3(cx_c, 0.48, 9.56), 0.075, 0.075, 0.96, m_yellow, false, false, 8)
		# Diagonal steel knee-brace from column top back toward warehouse wall
		var brace := WorldBuilderUtils.add_box(wh, Vector3(cx_c, 4.02, 8.52), Vector3(0.10, 0.10, 1.55), m_steel, false, false)
		brace.rotation.x = 0.42
	# Canopy corrugated steel roof deck, navy fascia beam & 4 night-synced emissive bay strips (0 dynamic lights!)
	var can_roof := WorldBuilderUtils.add_box(wh, Vector3(0.0, 4.62, 8.05), Vector3(22.4, 0.14, 3.26), m_roof_metal, false, true)
	can_roof.rotation.x = 0.06
	WorldBuilderUtils.add_box(wh, Vector3(0.0, 4.52, 9.54), Vector3(22.48, 0.34, 0.16), m_steel, false, false)
	WorldBuilderUtils.add_box(wh, Vector3(0.0, 4.72, 9.54), Vector3(22.56, 0.08, 0.20), m_yellow, false, false)
	for lx_bay: float in [-7.2, -2.4, 2.5, 7.6]:
		WorldBuilderUtils.add_box(wh, Vector3(lx_bay, 4.46, 8.15), Vector3(1.65, 0.05, 0.18), _night_uplight_mat, false, false)

	# 2 Industrial Steel Roll-Up Cargo Doors on South Facade (local z = +6.5 -> world Z = -131.5)
	# Bay 1 (West, world X = 35.0): 4.0m x 3.8m ribbed roll-up door
	# Bay 2 (East, world X = 43.5): Main #30 logistics_warehouse entry (4.2m x 3.8m, 100% clear across X[40..47]!)
	var bay_specs: Array[Array] = [
		[-6.0, 4.0, 3.8],
		[ 2.5, 4.2, 3.8],
	]
	for bsp: Array in bay_specs:
		var bx: float = float(bsp[0])
		var bw: float = float(bsp[1])
		var bh: float = float(bsp[2])
		# Heavy steel jambs, overhead roller shutter box & recessed corrugated door leaf
		WorldBuilderUtils.add_box(wh, Vector3(bx - bw * 0.5 - 0.12, bh * 0.5, 6.56), Vector3(0.24, bh, 0.22), m_steel, false, false)
		WorldBuilderUtils.add_box(wh, Vector3(bx + bw * 0.5 + 0.12, bh * 0.5, 6.56), Vector3(0.24, bh, 0.22), m_steel, false, false)
		WorldBuilderUtils.add_box(wh, Vector3(bx, bh + 0.26, 6.66), Vector3(bw + 0.56, 0.52, 0.42), m_steel, false, false)
		WorldBuilderUtils.add_box(wh, Vector3(bx, bh * 0.5, 6.53), Vector3(bw, bh, 0.08), m_roof_b, false, false)
		for ri: int in range(7):
			var ry_s := 0.42 + float(ri) * 0.50
			WorldBuilderUtils.add_box(wh, Vector3(bx, ry_s, 6.585), Vector3(bw - 0.12, 0.045, 0.03), m_inox, false, false)
		# Safety yellow-black wheel bumper bollards flanking jambs & floor threshold stripe
		for bsx: float in [-1.0, 1.0]:
			var pol_x := bx + bsx * (bw * 0.5 + 0.34)
			WorldBuilderUtils.add_cylinder(wh, Vector3(pol_x, 0.42, 6.82), 0.08, 0.08, 0.84, m_yellow, false, false, 8)
			WorldBuilderUtils.add_cylinder(wh, Vector3(pol_x, 0.68, 6.82), 0.086, 0.086, 0.14, m_rubber, false, false, 8)
		WorldBuilderUtils.add_box(wh, Vector3(bx, 0.014, 6.90), Vector3(bw + 0.4, 0.024, 0.45), m_yellow, false, false)

	# Side Steel Personnel Access Door beside East Bay (world X = 46.7) & West Technical Service Door
	WorldBuilderUtils.add_framed_doorway(wh, Vector3(5.8, 0.0, 6.5), 0.0, 1.25, 2.32, false, "steel", false, false)
	WorldBuilderUtils.add_framed_doorway(wh, Vector3(-11.0, 0.0, 3.6), -PI * 0.5, 1.80, 2.45, true, "steel", true, false)

	# Crisp Procedural Military Logistics Signboard "KHO HẬU CẦN - KỸ THUẬT QUẦN ĐẢO TRƯỜNG SA"
	_warehouse_sign_tex = _generate_warehouse_signboard_tex()
	var wh_sign_mat := StandardMaterial3D.new()
	wh_sign_mat.albedo_color = Color(0.95, 0.94, 0.92)
	wh_sign_mat.albedo_texture = _warehouse_sign_tex
	wh_sign_mat.roughness = 0.74
	wh_sign_mat.metallic_specular = 0.20
	wh_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	WorldBuilderUtils.add_box(wh, Vector3(0.0, 5.42, 9.54), Vector3(11.40, 1.32, 0.12), m_gold, false, false)
	var wh_sign_qm := QuadMesh.new()
	wh_sign_qm.size = Vector2(11.20, 1.18)
	wh_sign_qm.material = wh_sign_mat
	var wh_sign_mi := MeshInstance3D.new()
	wh_sign_mi.name = "LogisticsWarehouseSignboard"
	wh_sign_mi.mesh = wh_sign_qm
	wh_sign_mi.position = Vector3(0.0, 5.42, 9.615)
	wh_sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wh.add_child(wh_sign_mi)

	# High industrial clerestory windows on North, East & West facades + South upper gables + East AC units
	for wx: float in [-8.0, -2.6, 2.6, 8.0]:
		WorldBuilderUtils.add_recessed_window(wh, Vector3(wx, 5.25, -6.5), PI, 2.2, 1.05, false, false)
	for wx: float in [-8.4, 8.4]:
		WorldBuilderUtils.add_recessed_window(wh, Vector3(wx, 5.45, 6.5), 0.0, 2.0, 0.95, false, false)
	for wz: float in [-3.4, 3.4]:
		WorldBuilderUtils.add_recessed_window(wh, Vector3(11.0, 5.25, wz), PI * 0.5, 2.0, 1.05, false, false)
	WorldBuilderUtils.add_recessed_window(wh, Vector3(-11.0, 5.25, -3.4), -PI * 0.5, 2.0, 1.05, false, false)
	WorldBuilderUtils.add_ac_unit(wh, Vector3(11.0, 2.5, -1.2), PI * 0.5)
	WorldBuilderUtils.add_ac_unit(wh, Vector3(11.0, 2.5,  1.8), PI * 0.5)

	# 20ft Naval Logistics Shipping Container on West Flank (world (28.25, g, -140.5), 2.44m x 2.59m x 6.06m)
	var cont := Node3D.new()
	cont.name = "Logistics20ftContainer"
	cont.position = Vector3(-12.75, 0.0, -2.5)
	wh.add_child(cont)
	WorldBuilderUtils.add_box(cont, Vector3(0.0, 1.30, 0.0), Vector3(2.44, 2.59, 6.06), m_teal, true, true)
	# Corner castings, vertical corrugated ribs & rear steel double locking bars (cast_shadow = OFF)
	for cz_rib: float in [-2.4, -1.6, -0.8, 0.0, 0.8, 1.6, 2.4]:
		WorldBuilderUtils.add_box(cont, Vector3(-1.23, 1.30, cz_rib), Vector3(0.04, 2.36, 0.14), m_teal, false, false)
		WorldBuilderUtils.add_box(cont, Vector3( 1.23, 1.30, cz_rib), Vector3(0.04, 2.36, 0.14), m_teal, false, false)
	WorldBuilderUtils.add_box(cont, Vector3(0.0, 2.56, 0.0), Vector3(2.48, 0.10, 6.10), m_steel, false, false)
	WorldBuilderUtils.add_box(cont, Vector3(0.0, 0.08, 0.0), Vector3(2.48, 0.14, 6.10), m_steel, false, false)
	for lb_x: float in [-0.45, -0.14, 0.14, 0.45]:
		WorldBuilderUtils.add_cylinder(cont, Vector3(lb_x, 1.30, 3.05), 0.025, 0.025, 2.28, m_inox, false, false, 6)

	# Static Yellow Logistics Forklift parked on SW Flank (world (28.6, g, -133.6), cast_shadow = OFF, compact collider!)
	var fl := Node3D.new()
	fl.name = "LogisticsStaticForklift"
	fl.position = Vector3(-12.4, 0.0, 4.4)
	fl.rotation.y = 0.28
	wh.add_child(fl)
	var fl_body := StaticBody3D.new()
	fl_body.collision_layer = 1
	fl_body.collision_mask = 0
	fl_body.position = Vector3(0.0, 1.05, 0.35)
	var fl_col := CollisionShape3D.new()
	var fl_sh := BoxShape3D.new()
	fl_sh.size = Vector3(1.42, 2.10, 3.45)
	fl_col.shape = fl_sh
	fl_body.add_child(fl_col)
	fl.add_child(fl_body)
	# Yellow body chassis + heavy rear counterweight + 4 rubber wheels
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 0.62, -0.22), Vector3(1.18, 0.64, 1.76), m_fork_y, false, false)
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 0.72, -1.04), Vector3(1.16, 0.78, 0.44), m_steel, false, false)
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 1.06, -0.42), Vector3(0.56, 0.24, 0.52), m_rubber, false, false)
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 1.34, -0.62), Vector3(0.54, 0.42, 0.12), m_rubber, false, false)
	var steer_col := WorldBuilderUtils.add_cylinder(fl, Vector3(0.0, 1.18, 0.26), 0.04, 0.04, 0.56, m_steel, false, false, 6)
	steer_col.rotation.x = -0.35
	var steer_whl := WorldBuilderUtils.add_cylinder(fl, Vector3(0.0, 1.42, 0.14), 0.16, 0.16, 0.04, m_rubber, false, false, 10)
	steer_whl.rotation.x = -0.35
	for wx_w: float in [-0.62, 0.62]:
		var fw := WorldBuilderUtils.add_cylinder(fl, Vector3(wx_w, 0.32, 0.48), 0.32, 0.32, 0.22, m_rubber, false, false, 10)
		fw.rotation.z = PI * 0.5
		var rw := WorldBuilderUtils.add_cylinder(fl, Vector3(wx_w, 0.25, -0.78), 0.25, 0.25, 0.18, m_rubber, false, false, 10)
		rw.rotation.z = PI * 0.5
	# ROPS overhead safety cage (4 slim steel posts + slatted guard roof)
	for rx_c: float in [-0.52, 0.52]:
		WorldBuilderUtils.add_box(fl, Vector3(rx_c, 1.52, -0.78), Vector3(0.065, 1.24, 0.065), m_steel, false, false)
		var fpost := WorldBuilderUtils.add_box(fl, Vector3(rx_c, 1.52, 0.40), Vector3(0.065, 1.24, 0.065), m_steel, false, false)
		fpost.rotation.x = -0.14
		WorldBuilderUtils.add_box(fl, Vector3(rx_c, 2.12, -0.18), Vector3(0.07, 0.07, 1.32), m_steel, false, false)
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 2.14, -0.18), Vector3(1.12, 0.06, 1.28), m_steel, false, false)
	# Twin hydraulic vertical mast rails, carriage & steel forks carrying a wooden naval supply crate!
	for mx_m: float in [-0.34, 0.34]:
		WorldBuilderUtils.add_box(fl, Vector3(mx_m, 1.48, 0.84), Vector3(0.11, 2.44, 0.12), m_steel, false, false)
		WorldBuilderUtils.add_box(fl, Vector3(mx_m, 0.18, 1.44), Vector3(0.12, 0.055, 1.18), m_steel, false, false)
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 0.56, 0.90), Vector3(0.92, 0.68, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 2.66, 0.84), Vector3(0.80, 0.10, 0.14), m_steel, false, false)
	WorldBuilderUtils.add_box(fl, Vector3(0.0, 0.58, 1.48), Vector3(1.06, 0.72, 0.96), m_wood_crate, false, false)

	# Neatly staged supply crate tucked under far West canopy edge (world X = 32.0, Z = -130.6 -> 8m clear of X[40..47]!)
	WorldBuilderUtils.add_box(wh, Vector3(-9.0, 0.65, 7.6), Vector3(1.5, 1.3, 1.4), m_wood_crate, true, false)

	occluder_boxes.append(AABB(Vector3(30.5, g, -144.0), Vector3(21.0, 6.6, 12.0)))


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


# ==============================================================================
# V7.1.1 WAVE 3: SE LIGHTHOUSE CAPE TERRACE, BANG VUONG GARDEN & WALKABLE 30M LIGHTHOUSE
# ==============================================================================

func _build_lighthouse_cape_terrace(m_plaza: Material, m_granite: Material, m_white: Material) -> void:
	# Custom 8-vertex stone-paved cape terrace hugging the exact SE seawall lip (t <= 0.895, Y = 2.495m)
	# Strictly clear of Bastion-P SE (x <= 196.0) and Brigade 147 South fence (z <= -150.5)!
	var top_y: float = OceanPhysics.ISLAND_BRANCH_ROAD_Y + 0.015 # 2.495m
	var bot_y: float = 1.95 # Deeply grounded into plateau & seawall crest -> zero floating slabs
	var gy: float = OceanPhysics.ISLAND_GROUND_Y

	var poly: Array[Vector2] = [
		Vector2(203.0, -147.4),
		Vector2(236.0, -147.4),
		Vector2(236.0, -140.0),
		Vector2(231.0, -136.5),
		Vector2(223.0, -131.0),
		Vector2(216.0, -127.0),
		Vector2(208.0, -123.0),
		Vector2(203.0, -123.0),
	]
	var center_xz := Vector2(216.0, -138.0)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n_pts := poly.size()
	var uv_s := 0.22
	var c_top := Vector3(center_xz.x, top_y, center_xz.y)
	var c_uv := Vector2(center_xz.x * uv_s, center_xz.y * uv_s)

	for i: int in range(n_pts):
		var a2: Vector2 = poly[i]
		var b2: Vector2 = poly[(i + 1) % n_pts]
		var ta := Vector3(a2.x, top_y, a2.y)
		var tb := Vector3(b2.x, top_y, b2.y)
		var ba := Vector3(a2.x, bot_y, a2.y)
		var bb := Vector3(b2.x, bot_y, b2.y)
		var uva := Vector2(a2.x * uv_s, a2.y * uv_s)
		var uvb := Vector2(b2.x * uv_s, b2.y * uv_s)
		# Top walkable terrace fan
		WorldBuilderUtils._st_add_tri_outward(st, c_top, ta, tb, Vector3.UP, c_uv, uva, uvb)
		# Side stone retaining skirt
		var edge_d := b2 - a2
		var out_n := Vector3(edge_d.y, 0.0, -edge_d.x).normalized()
		if out_n.dot(Vector3(a2.x - center_xz.x, 0.0, a2.y - center_xz.y)) < 0.0:
			out_n = -out_n
		WorldBuilderUtils._st_add_quad_outward(
			st, ta, tb, bb, ba, out_n,
			Vector2(0.0, 0.0), Vector2(edge_d.length() * uv_s, 0.0),
			Vector2(edge_d.length() * uv_s, 0.6), Vector2(0.0, 0.6)
		)

	var terrace_mesh := _commit_batchable_st(st, m_plaza)
	var body := StaticBody3D.new()
	body.name = "LighthouseCapeTerraceBody"
	body.collision_layer = 1
	body.collision_mask = 0
	var mi := MeshInstance3D.new()
	mi.name = "LighthouseCapeTerraceMesh"
	mi.mesh = terrace_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)
	# Direct CPU ConcavePolygonShape3D from cpu_arrays (ZERO GPU->CPU trimesh readback stall!)
	var terrace_faces := PackedVector3Array()
	var terrace_arrs_v: Variant = terrace_mesh.get_meta("cpu_arrays", [])
	if terrace_arrs_v is Array and (terrace_arrs_v as Array).size() >= Mesh.ARRAY_MAX:
		var t_arrs := terrace_arrs_v as Array
		if t_arrs[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			var t_verts := t_arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var t_idxs_v: Variant = t_arrs[Mesh.ARRAY_INDEX]
			if t_idxs_v is PackedInt32Array and not (t_idxs_v as PackedInt32Array).is_empty():
				var t_idxs := t_idxs_v as PackedInt32Array
				terrace_faces.resize(t_idxs.size())
				for ci in range(t_idxs.size()):
					terrace_faces[ci] = t_verts[t_idxs[ci]]
			else:
				terrace_faces = t_verts
	var terrace_tri := ConcavePolygonShape3D.new()
	terrace_tri.set_faces(terrace_faces)
	terrace_tri.backface_collision = true
	var col := CollisionShape3D.new()
	col.shape = terrace_tri
	body.add_child(col)
	add_child(body)

	# Smooth beveled grass-to-terrace collider curbs along inland North & West edges (0 DC)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(219.5, gy, -147.85), Vector3(219.5, top_y, -147.4), 33.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(202.55, gy, -135.2), Vector3(203.0, top_y, -135.2), 24.4, 0.14)

	# Low granite coastal seawall coping curb along the seaward SE perimeter (edges 1..6)
	var curb_root := Node3D.new()
	curb_root.name = "LighthouseCapeSeawallCurb"
	add_child(curb_root)
	for ei: int in range(1, 7):
		var a2: Vector2 = poly[ei]
		var b2: Vector2 = poly[(ei + 1) % n_pts]
		var seg := b2 - a2
		var seg_len := seg.length()
		if seg_len < 0.2:
			continue
		var mid2 := (a2 + b2) * 0.5
		var yaw := atan2(seg.x, seg.y)
		var b_node := WorldBuilderUtils.add_box(
			curb_root,
			Vector3(mid2.x, top_y + 0.22, mid2.y),
			Vector3(0.36, 0.44, seg_len + 0.22),
			m_granite,
			true,
			false
		)
		b_node.rotation.y = yaw
		var cap_node := WorldBuilderUtils.add_box(
			curb_root,
			Vector3(mid2.x, top_y + 0.46, mid2.y),
			Vector3(0.42, 0.06, seg_len + 0.24),
			m_white,
			false,
			false
		)
		cap_node.rotation.y = yaw


func _build_bang_vuong_mini_garden(
	m_granite: Material,
	m_white: Material,
	m_plaza: Material,
	m_soil: Material,
	m_bush: Material,
	m_red: Material,
	m_gold: Material
) -> void:
	# Replaces old lighthouse site (86, -192) with a stone-paved Bang Vuong Flower Garden
	# (Vuon Hoa Bang Vuong Nho) facing Chua Truong Sa Lon across the East path!
	var gd := Node3D.new()
	gd.name = "BangVuongMiniGarden"
	gd.position = Vector3(86.0, OceanPhysics.ISLAND_GROUND_Y, -192.0)
	add_child(gd)

	var gy_loc := 0.0
	var py_loc := 0.095 # World Y = 2.495m matching adjacent East/West/South garden paths

	# 16m x 16m walkable stone-paved garden courtyard (world x in [78..94], z in [-200..-184])
	WorldBuilderUtils.add_slab_with_beveled_curbs(gd, -8.0, 8.0, -8.0, 8.0, py_loc, 0.14, m_plaza, gy_loc, 0.40, 15)

	# Decorative flush granite cross-path accent ribbons (North-South & East-West)
	WorldBuilderUtils.add_box(gd, Vector3(0.0, py_loc + 0.008, 0.0), Vector3(3.4, 0.014, 15.8), m_granite, false, false)
	WorldBuilderUtils.add_box(gd, Vector3(0.0, py_loc + 0.010, 0.0), Vector3(15.8, 0.014, 3.4), m_granite, false, false)

	# Central octagonal raised granite planter for the centerpiece Cay Bang Vuong (planted by FloraMultiMesh at (86, -192))
	WorldBuilderUtils.add_cylinder(gd, Vector3(0.0, py_loc + 0.22, 0.0), 2.08, 2.16, 0.44, m_granite, true, false, 8)
	WorldBuilderUtils.add_cylinder(gd, Vector3(0.0, py_loc + 0.455, 0.0), 2.18, 2.18, 0.06, m_white, false, false, 8)
	WorldBuilderUtils.add_cylinder(gd, Vector3(0.0, py_loc + 0.41, 0.0), 1.84, 1.84, 0.12, m_soil, false, false, 8)

	# 4 Quadrant low stone flowerbed planters with lush matte shrubs & tropical floral accents (0 dynamic lights!)
	var m_blossom_pink := StandardMaterial3D.new()
	m_blossom_pink.albedo_color = Color(0.86, 0.26, 0.46)
	m_blossom_pink.roughness = 0.80
	m_blossom_pink.metallic_specular = 0.18
	var m_blossom_gold := StandardMaterial3D.new()
	m_blossom_gold.albedo_color = Color(0.92, 0.72, 0.20)
	m_blossom_gold.roughness = 0.80
	m_blossom_gold.metallic_specular = 0.18

	var quad_centers: Array[Vector2] = [
		Vector2(-5.45, -5.45),
		Vector2( 5.45, -5.45),
		Vector2(-5.45,  5.45),
		Vector2( 5.45,  5.45),
	]
	for qi: int in range(quad_centers.size()):
		var qc: Vector2 = quad_centers[qi]
		WorldBuilderUtils.add_box(gd, Vector3(qc.x, py_loc + 0.17, qc.y), Vector3(3.70, 0.34, 3.70), m_granite, true, false)
		WorldBuilderUtils.add_box(gd, Vector3(qc.x, py_loc + 0.355, qc.y), Vector3(3.84, 0.05, 3.84), m_white, false, false)
		WorldBuilderUtils.add_box(gd, Vector3(qc.x, py_loc + 0.33, qc.y), Vector3(3.26, 0.08, 3.26), m_soil, false, false)
		# Layered low sculpted tropical foliage cushions & floral clusters (cast_shadow = OFF, auto-batched)
		WorldBuilderUtils.add_cylinder(gd, Vector3(qc.x, py_loc + 0.56, qc.y), 1.12, 1.32, 0.44, m_bush, false, false, 10)
		var accent_mat := m_blossom_pink if (qi % 2 == 0) else m_blossom_gold
		for fi: int in range(4):
			var fa := (float(fi) / 4.0) * TAU + float(qi) * 0.45
			var fx := qc.x + cos(fa) * 0.78
			var fz := qc.y + sin(fa) * 0.78
			WorldBuilderUtils.add_cylinder(gd, Vector3(fx, py_loc + 0.68, fz), 0.30, 0.42, 0.28, m_bush, false, false, 7)
			WorldBuilderUtils.add_cylinder(gd, Vector3(fx, py_loc + 0.85, fz), 0.16, 0.24, 0.14, accent_mat, false, false, 6)
		WorldBuilderUtils.add_cylinder(gd, Vector3(qc.x, py_loc + 0.86, qc.y), 0.28, 0.36, 0.18, m_red if (qi % 2 == 1) else m_gold, false, false, 7)

	# 2 Carved Granite Park Benches along North garden alcove facing South (+Z) toward centerpiece Bang Vuong tree
	# Solid Layer-1 colliders + sittable_anchors metadata so Commander & NPCs can sit cleanly!
	var bench_xs: Array[float] = [-1.65, 1.65]
	for bi: int in range(bench_xs.size()):
		var bx: float = bench_xs[bi]
		var bpos := Vector3(bx, py_loc, -5.85)
		var b_holder := Node3D.new()
		b_holder.name = "GardenStoneBench_%d" % (bi + 1)
		b_holder.position = bpos
		gd.add_child(b_holder)
		# Legs, granite seat slab & gently angled backrest
		WorldBuilderUtils.add_box(b_holder, Vector3(-0.62, 0.22, 0.02), Vector3(0.14, 0.44, 0.48), m_granite, false, false)
		WorldBuilderUtils.add_box(b_holder, Vector3( 0.62, 0.22, 0.02), Vector3(0.14, 0.44, 0.48), m_granite, false, false)
		WorldBuilderUtils.add_box(b_holder, Vector3(0.0, 0.46, 0.04), Vector3(1.68, 0.08, 0.48), m_white, false, false)
		var back_mi := WorldBuilderUtils.add_box(b_holder, Vector3(0.0, 0.72, -0.20), Vector3(1.66, 0.30, 0.07), m_white, false, false)
		back_mi.rotation.x = -0.20
		# Solid Layer-1 collider matching bench footprint
		var b_body := StaticBody3D.new()
		b_body.collision_layer = 1
		b_body.collision_mask = 0
		b_body.position = Vector3(0.0, 0.43, 0.0)
		var b_col := CollisionShape3D.new()
		var b_sh := BoxShape3D.new()
		b_sh.size = Vector3(1.70, 0.86, 0.56)
		b_col.shape = b_sh
		b_body.add_child(b_col)
		b_holder.add_child(b_body)
		# Sittable anchor facing South (+Z) -> sit_yaw = PI
		var world_seat := Vector3(86.0 + bx, OceanPhysics.ISLAND_GROUND_Y + py_loc, -192.0 - 5.85 + 0.08)
		var seat_m := Marker3D.new()
		seat_m.name = "GardenBenchSeat_%d" % (bi + 1)
		seat_m.position = Vector3(0.0, 0.0, 0.08)
		seat_m.rotation.y = PI
		seat_m.add_to_group("sittable_anchors")
		seat_m.set_meta("seat_pos", world_seat)
		seat_m.set_meta("yaw", PI)
		seat_m.set_meta("seat_height", 0.49)
		seat_m.set_meta("seat_type", "stone_bench")
		seat_m.set_meta("seat_name", "Ghế đá Vườn Hoa Bàng Vuông")
		b_holder.add_child(seat_m)


func _build_se_cape_lighthouse(
	m_cream: Material,
	m_white: Material,
	m_red: Material,
	m_roof: Material,
	m_granite: Material,
	m_steel: Material,
	m_gold: Material,
	m_win: Material
) -> void:
	# Relocated 30m Truong Sa Lighthouse at SE Coastal Cape (216.0, 2.40, -138.0)
	# - Ground entrance doorway faces South: world (216.0, 2.40, -133.0), return (216.0, 2.65, -130.6)
	# - Real Walkable 30m Observation Balcony: floor top strictly at world Y = 30.00m (local Y = 27.60m), r = 2.98m
	# - Solid 16-segment 360-deg Layer-1 perimeter safety railing collider -> impossible to fall off!
	# - Central Fresnel lantern housing r <= 1.38m -> spacious 1.54m circular 360-deg walkway
	# - Visible dark-iron access door on South face of turret: world (216.0, 30.00, -136.60)
	# - 2 sightseeing naval binoculars on pedestals along South/SE railing (cast_shadow = OFF)
	# - Strictly 0 dynamic lights outdoors!
	var lh := Node3D.new()
	lh.name = "TruongSaLighthouse"
	lh.position = Vector3(216.0, OceanPhysics.ISLAND_GROUND_Y, -138.0)
	add_child(lh)

	var base_y: float = 0.095 # Flush atop SE Cape Stone Terrace (world Y = 2.495m)

	# 1. Ground Keeper's Masonry Base House (10.0m x 2.95m x 10.0m, South face strictly at local z = +5.0 -> world z = -133.0!)
	WorldBuilderUtils.add_box(lh, Vector3(0.0, base_y + 1.475, 0.0), Vector3(10.0, 2.95, 10.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(lh, 10.0, 2.95 + base_y, 10.0, m_white, 0.50, -1.0)
	WorldBuilderUtils.add_box(lh, Vector3(0.0, base_y + 3.08, 0.0), Vector3(10.6, 0.28, 10.6), m_roof, false, true)
	WorldBuilderUtils.add_box(lh, Vector3(0.0, base_y + 3.24, 0.0), Vector3(10.72, 0.07, 10.72), m_white, false, false)

	# Keeper's entrance doorway facing South forecourt + warm brass sconces (emissive only, 0 lights!)
	WorldBuilderUtils.add_framed_doorway(lh, Vector3(0.0, base_y, 5.0), 0.0, 1.75, 2.38, false, "wood", true, true, 0.46)
	for sx: float in [-1.35, 1.35]:
		WorldBuilderUtils.add_box(lh, Vector3(sx, base_y + 1.88, 5.08), Vector3(0.16, 0.26, 0.16), m_steel, false, false)
		WorldBuilderUtils.add_box(lh, Vector3(sx, base_y + 1.88, 5.15), Vector3(0.11, 0.18, 0.06), _night_uplight_mat, false, false)

	# Crisp Vietnamese Lighthouse Nameplate Pediment above South Entrance ("HẢI ĐĂNG TRƯỜNG SA")
	WorldBuilderUtils.add_box(lh, Vector3(0.0, base_y + 3.68, 4.92), Vector3(4.10, 0.94, 0.36), m_white, false, false)
	WorldBuilderUtils.add_box(lh, Vector3(0.0, base_y + 4.18, 4.92), Vector3(4.24, 0.10, 0.42), m_red, false, false)
	WorldBuilderUtils.add_box(lh, Vector3(0.0, base_y + 3.68, 5.11), Vector3(3.76, 0.80, 0.05), m_gold, false, false)
	_lighthouse_sign_tex = _generate_lighthouse_signboard_tex()
	var lh_sign_mat := StandardMaterial3D.new()
	lh_sign_mat.albedo_color = Color(0.95, 0.94, 0.92)
	lh_sign_mat.albedo_texture = _lighthouse_sign_tex
	lh_sign_mat.roughness = 0.74
	lh_sign_mat.metallic_specular = 0.20
	lh_sign_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var lh_sign_qm := QuadMesh.new()
	lh_sign_qm.size = Vector2(3.64, 0.70)
	lh_sign_qm.material = lh_sign_mat
	var lh_sign_mi := MeshInstance3D.new()
	lh_sign_mi.mesh = lh_sign_qm
	lh_sign_mi.position = Vector3(0.0, base_y + 3.68, 5.145)
	lh_sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lh.add_child(lh_sign_mi)

	# Recessed shuttered windows on East/West/North facades + AC condenser unit
	WorldBuilderUtils.add_recessed_window(lh, Vector3( 5.0, base_y + 1.65, 0.0),  PI * 0.5, 1.50, 1.22, true, false)
	WorldBuilderUtils.add_recessed_window(lh, Vector3(-5.0, base_y + 1.65, 0.0), -PI * 0.5, 1.50, 1.22, true, false)
	WorldBuilderUtils.add_recessed_window(lh, Vector3( 0.0, base_y + 1.65, -5.0), PI, 1.65, 1.22, true, false)
	WorldBuilderUtils.add_ac_unit(lh, Vector3(5.0, base_y + 1.20, -3.2), PI * 0.5)

	# 2. Banded Tapered Vietnamese Masonry Tower (local Y = 3.05 .. 26.90m, 5 crisp white/crimson bands)
	var tower_y0: float = 3.05
	var band_h: float = 4.77
	for bi: int in range(5):
		var y_center := tower_y0 + (float(bi) + 0.5) * band_h
		var r_bot := lerpf(3.15, 2.02, float(bi) / 5.0)
		var r_top := lerpf(3.15, 2.02, float(bi + 1) / 5.0)
		var b_mat := m_white if (bi % 2 == 0) else m_red
		WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, y_center, 0.0), r_top, r_bot, band_h, b_mat, bi == 0, true, 18)
		var r_mid := (r_bot + r_top) * 0.5
		# Stairwell vertical porthole slit windows alternating N/S and E/W up the shaft
		if bi % 2 == 0:
			WorldBuilderUtils.add_box(lh, Vector3(0.0, y_center,  r_mid + 0.03), Vector3(0.38, 1.08, 0.08), m_win, false, false)
			WorldBuilderUtils.add_box(lh, Vector3(0.0, y_center, -(r_mid + 0.03)), Vector3(0.38, 1.08, 0.08), m_win, false, false)
		else:
			WorldBuilderUtils.add_box(lh, Vector3( r_mid + 0.03, y_center, 0.0), Vector3(0.08, 1.08, 0.38), m_win, false, false)
			WorldBuilderUtils.add_box(lh, Vector3(-(r_mid + 0.03), y_center, 0.0), Vector3(0.08, 1.08, 0.38), m_win, false, false)

	# Solid vertical tower shaft collider (r = 2.05m, local Y = 3.0..27.0m)
	var shaft_col_body := StaticBody3D.new()
	shaft_col_body.name = "LighthouseShaftCollider"
	shaft_col_body.collision_layer = 1
	shaft_col_body.collision_mask = 0
	shaft_col_body.position = Vector3(0.0, 15.0, 0.0)
	var shaft_col := CollisionShape3D.new()
	var shaft_sh := CylinderShape3D.new()
	shaft_sh.radius = 2.05
	shaft_sh.height = 24.0
	shaft_col.shape = shaft_sh
	shaft_col_body.add_child(shaft_col)
	lh.add_child(shaft_col_body)

	# 3. Real Walkable 30m Observation Balcony (EXACT top floor: local Y = 27.60m -> world Y = 30.00m!)
	var deck_top_y: float = 27.60 # 2.40 + 27.60 = 30.00m world exact!
	# Corbeled granite masonry support flare under balcony (local Y = 26.82 .. 27.30)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, 27.06, 0.0), 2.98, 2.02, 0.48, m_granite, false, false, 20)
	for ci: int in range(12):
		var c_ang := (float(ci) / 12.0) * TAU
		var corbel := WorldBuilderUtils.add_box(
			lh,
			Vector3(cos(c_ang) * 2.42, 27.02, sin(c_ang) * 2.42),
			Vector3(0.22, 0.46, 0.62),
			m_white,
			false,
			false
		)
		corbel.rotation.y = -c_ang + PI * 0.5
	# Walkable circular floor slab (r = 2.98m, height = 0.30m, top strictly at deck_top_y = 27.60m, SOLID Layer-1 collider!)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, deck_top_y - 0.15, 0.0), 2.98, 2.98, 0.30, m_granite, true, false, 24)
	# Subtle steel edge fascia & non-slip perimeter toe-kick trim (flush at deck edge, cast_shadow = OFF)
	var toe_ring := TorusMesh.new()
	toe_ring.inner_radius = 2.90
	toe_ring.outer_radius = 3.00
	toe_ring.rings = 24
	toe_ring.ring_segments = 6
	toe_ring.material = m_steel
	var toe_mi := MeshInstance3D.new()
	toe_mi.mesh = toe_ring
	toe_mi.position = Vector3(0.0, deck_top_y + 0.04, 0.0)
	toe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lh.add_child(toe_mi)

	# 4. Continuous 360-Degree Circular Perimeter Railing (Visual 1.15m + Solid 16-Segment Layer-1 Wall Collider 1.45m!)
	var rail_r: float = 2.94
	var rail_h: float = 1.15
	for ri: int in range(16):
		var ang := (float(ri) / 16.0) * TAU
		var px := cos(ang) * rail_r
		var pz := sin(ang) * rail_r
		WorldBuilderUtils.add_cylinder(lh, Vector3(px, deck_top_y + rail_h * 0.5, pz), 0.042, 0.046, rail_h, m_white, false, false, 6)
		WorldBuilderUtils.add_cylinder(lh, Vector3(px, deck_top_y + rail_h + 0.03, pz), 0.052, 0.052, 0.04, m_gold, false, false, 6)
	for rail_spec: Array in [
		[deck_top_y + 0.58, 2.91, 2.97, m_white],
		[deck_top_y + rail_h, 2.89, 2.99, m_white],
		[deck_top_y + rail_h + 0.045, 2.915, 2.965, m_gold],
	]:
		var tm := TorusMesh.new()
		tm.inner_radius = float(rail_spec[1])
		tm.outer_radius = float(rail_spec[2])
		tm.rings = 24
		tm.ring_segments = 6
		tm.material = rail_spec[3] as Material
		var tmi := MeshInstance3D.new()
		tmi.mesh = tm
		tmi.position = Vector3(0.0, float(rail_spec[0]), 0.0)
		tmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lh.add_child(tmi)

	# Solid 16-segment overlapping perimeter safety collision wall (inner face r = 2.92m, height = 1.45m -> impossible to fall/jump off!)
	var rail_col_body := StaticBody3D.new()
	rail_col_body.name = "BalconySafetyRailingCollider"
	rail_col_body.collision_layer = 1
	rail_col_body.collision_mask = 0
	lh.add_child(rail_col_body)
	var seg_col_shape := BoxShape3D.new()
	seg_col_shape.size = Vector3(1.34, 1.45, 0.14)
	for si: int in range(16):
		var a := (float(si) + 0.5) / 16.0 * TAU
		var c_node := CollisionShape3D.new()
		c_node.shape = seg_col_shape
		c_node.position = Vector3(cos(a) * 2.99, deck_top_y + 0.725, sin(a) * 2.99)
		c_node.rotation.y = atan2(cos(a), sin(a))
		rail_col_body.add_child(c_node)

	# 5. Central Fresnel Lantern Housing (r <= 1.38m -> spacious 1.54m-wide 360-deg walkway!)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, deck_top_y + 0.59, 0.0), 1.38, 1.38, 1.18, m_white, false, false, 18)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, deck_top_y + 1.19, 0.0), 1.42, 1.42, 0.12, m_red, false, false, 18)
	# Solid central lantern turret collider (r = 1.38m, height = 4.20m)
	var turret_col_body := StaticBody3D.new()
	turret_col_body.name = "LanternTurretCollider"
	turret_col_body.collision_layer = 1
	turret_col_body.collision_mask = 0
	turret_col_body.position = Vector3(0.0, deck_top_y + 2.10, 0.0)
	var turret_col := CollisionShape3D.new()
	var turret_sh := CylinderShape3D.new()
	turret_sh.radius = 1.38
	turret_sh.height = 4.20
	turret_col.shape = turret_sh
	turret_col_body.add_child(turret_col)
	lh.add_child(turret_col_body)

	# Visible Dark-Iron Access Door on South Face of Central Turret (local (0, 27.60, 1.38) -> world (216.0, 30.00, -136.62))
	var iron_door := Node3D.new()
	iron_door.name = "BalconyTurretAccessDoor"
	iron_door.position = Vector3(0.0, deck_top_y, 1.38)
	lh.add_child(iron_door)
	WorldBuilderUtils.add_box(iron_door, Vector3(0.0, 1.02, 0.02), Vector3(0.96, 2.04, 0.09), m_steel, false, false)
	WorldBuilderUtils.add_box(iron_door, Vector3(0.0, 1.00, 0.065), Vector3(0.80, 1.88, 0.045), WorldBuilderUtils.get_mat("rubber_black"), false, false)
	WorldBuilderUtils.add_box(iron_door, Vector3(0.0, 0.56, 0.092), Vector3(0.68, 0.06, 0.02), m_steel, false, false)
	WorldBuilderUtils.add_box(iron_door, Vector3(0.0, 1.48, 0.092), Vector3(0.68, 0.06, 0.02), m_steel, false, false)
	# Brass porthole viewport & watertight lever wheel handle on iron turret door
	var ph_rim := WorldBuilderUtils.add_cylinder(iron_door, Vector3(0.0, 1.56, 0.092), 0.16, 0.16, 0.04, m_gold, false, false, 12)
	ph_rim.rotation.x = PI * 0.5
	var ph_glass := WorldBuilderUtils.add_cylinder(iron_door, Vector3(0.0, 1.56, 0.106), 0.115, 0.115, 0.02, m_win, false, false, 12)
	ph_glass.rotation.x = PI * 0.5
	var wheel := WorldBuilderUtils.add_cylinder(iron_door, Vector3(0.24, 1.02, 0.115), 0.11, 0.11, 0.03, m_gold, false, false, 10)
	wheel.rotation.x = PI * 0.5
	WorldBuilderUtils.add_box(iron_door, Vector3(0.0, 2.09, 0.045), Vector3(0.76, 0.12, 0.05), m_red, false, false)
	WorldBuilderUtils.add_box(iron_door, Vector3(0.0, 2.09, 0.075), Vector3(0.68, 0.04, 0.02), m_gold, false, false)

	# 6. Glowing Fresnel Glass Lantern Room, Crimson Cupola & Golden Finial (0 dynamic lights!)
	_lighthouse_lantern_mat = StandardMaterial3D.new()
	_lighthouse_lantern_mat.albedo_color = Color(1.0, 0.96, 0.80)
	_lighthouse_lantern_mat.emission_enabled = true
	_lighthouse_lantern_mat.emission = Color(1.0, 0.92, 0.62)
	_lighthouse_lantern_mat.emission_energy_multiplier = 0.25
	var lantern_cy: float = deck_top_y + 2.34 # local 29.94 -> world 32.34m (overhead of Commander!)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, lantern_cy, 0.0), 1.24, 1.24, 2.24, _lighthouse_lantern_mat, false, false, 16)
	# Brass Fresnel prism rings & 8 dark-steel vertical lantern mullions (r = 1.35m)
	for fy_off: float in [-0.62, 0.0, 0.62]:
		WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, lantern_cy + fy_off, 0.0), 1.28, 1.28, 0.07, m_gold, false, false, 16)
	for mi_idx: int in range(8):
		var m_ang := (float(mi_idx) / 8.0) * TAU + PI * 0.125
		WorldBuilderUtils.add_box(lh, Vector3(cos(m_ang) * 1.34, lantern_cy, sin(m_ang) * 1.34), Vector3(0.075, 2.26, 0.075), m_steel, false, false)
	# Crimson cupola dome roof & gilded lightning finial
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, deck_top_y + 3.50, 0.0), 1.54, 1.54, 0.14, m_steel, false, false, 16)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, deck_top_y + 4.35, 0.0), 0.16, 1.72, 1.62, m_red, false, false, 16)
	WorldBuilderUtils.add_cylinder(lh, Vector3(0.0, deck_top_y + 5.75, 0.0), 0.03, 0.07, 1.48, m_gold, false, false, 8)

	# 7. Rotating Volumetric Lighthouse Beam Cones (unshaded additive shader, 0 dynamic lights, no_batch = true!)
	var beam_pivot := Node3D.new()
	beam_pivot.name = "LighthouseBeamPivot"
	beam_pivot.position = Vector3(0.0, lantern_cy, 0.0)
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
	for side_dir: float in [-1.0, 1.0]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.55
		cone.bottom_radius = 14.0
		cone.height = 155.0
		cone.radial_segments = 28
		cone.rings = 4
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = beam_mat
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = cone
		c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c_mi.position = Vector3(side_dir * 77.5, -3.6, 0.0)
		c_mi.rotation = Vector3(0.0, 0.0, side_dir * (PI * 0.5 - 0.05))
		beam_pivot.add_child(c_mi)
	_lighthouse_beam_pivot = beam_pivot

	# 8. Two Sightseeing Naval Binoculars on Pedestals along South-West & South-East Ocean-Facing Railing (cast_shadow = OFF!)
	_add_sightseeing_binoculars(lh, Vector3(-1.26, deck_top_y, 2.34), -0.46, m_steel, m_gold)
	_add_sightseeing_binoculars(lh, Vector3( 1.84, deck_top_y, 1.92),  0.76, m_steel, m_gold)

	occluder_boxes.append(AABB(Vector3(211.2, OceanPhysics.ISLAND_GROUND_Y, -142.8), Vector3(9.6, 3.0, 9.6)))


func _add_sightseeing_binoculars(parent: Node3D, pos: Vector3, rot_y: float, m_steel: Material, m_gold: Material) -> void:
	var bino := Node3D.new()
	bino.position = pos
	bino.rotation.y = rot_y
	parent.add_child(bino)
	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	# Base flange, tapered naval-steel pedestal & brass azimuth collar
	WorldBuilderUtils.add_cylinder(bino, Vector3(0.0, 0.04, 0.0), 0.16, 0.20, 0.08, m_steel, false, false, 10)
	WorldBuilderUtils.add_cylinder(bino, Vector3(0.0, 0.62, 0.0), 0.055, 0.075, 1.12, m_steel, false, false, 10)
	WorldBuilderUtils.add_cylinder(bino, Vector3(0.0, 1.20, 0.0), 0.085, 0.085, 0.09, m_gold, false, false, 10)
	# Twin yoke arms holding optical housing tilted gently downward (-0.12 rad) toward ocean horizon (+Z)
	WorldBuilderUtils.add_box(bino, Vector3(0.0, 1.29, 0.0), Vector3(0.24, 0.05, 0.08), m_gold, false, false)
	for sx: float in [-0.10, 0.10]:
		WorldBuilderUtils.add_box(bino, Vector3(sx, 1.37, 0.0), Vector3(0.04, 0.14, 0.06), m_gold, false, false)
	var head := Node3D.new()
	head.position = Vector3(0.0, 1.42, 0.0)
	head.rotation.x = 0.10
	bino.add_child(head)
	WorldBuilderUtils.add_box(head, Vector3(0.0, 0.0, 0.02), Vector3(0.26, 0.13, 0.24), m_steel, false, false)
	for sx: float in [-0.075, 0.075]:
		var barrel := WorldBuilderUtils.add_cylinder(head, Vector3(sx, 0.0, 0.22), 0.056, 0.042, 0.26, m_steel, false, false, 10)
		barrel.rotation.x = PI * 0.5
		var lens_ring := WorldBuilderUtils.add_cylinder(head, Vector3(sx, 0.0, 0.355), 0.058, 0.058, 0.03, m_gold, false, false, 10)
		lens_ring.rotation.x = PI * 0.5
		var eyepiece := WorldBuilderUtils.add_cylinder(head, Vector3(sx, 0.0, -0.125), 0.030, 0.036, 0.08, m_dark, false, false, 8)
		eyepiece.rotation.x = PI * 0.5


func _generate_lighthouse_signboard_tex() -> ImageTexture:
	var w := 512
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c_bg := Color(0.58, 0.08, 0.08, 1.0)
	var c_inner := Color(0.66, 0.10, 0.10, 1.0)
	var c_gold := Color(0.95, 0.78, 0.22, 1.0)
	var c_cream := Color(0.98, 0.94, 0.80, 1.0)
	img.fill(c_bg)
	img.fill_rect(Rect2i(6, 6, w - 12, h - 12), c_gold)
	img.fill_rect(Rect2i(11, 11, w - 22, h - 22), c_inner)
	_lm_draw_text_centered(img, "HẢI ĐĂNG TRƯỜNG SA", 256.0, 32.0, 18.5, 36.0, 4.5, 4.4, c_gold)
	_lm_draw_text_centered(img, "MŨI ĐÔNG NAM - 30M", 256.0, 82.0, 11.5, 22.0, 3.8, 3.0, c_cream)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_airfield_and_jog_track() -> void:
	var m_apron := WorldBuilderUtils.get_mat("plaza")
	var m_rwy := WorldBuilderUtils.get_mat("runway_asphalt")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_jog := WorldBuilderUtils.get_mat("jog_track")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")

	# Unified Airfield Concrete Foundation Pad (Y = 2.52, real Layer-1 collider, 0 added DC!)
	WorldBuilderUtils.add_slab(self, -180.0, 180.0, -347.0, -255.0, OceanPhysics.ISLAND_PLAZA_Y, 0.16, m_apron, true)
	# Smooth collider-only entrance ramps at Airfield Main Gate, Terminal Passenger Gate, MeteoStation & Heli Crew Gate (0 DC!)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(24.0, OceanPhysics.ISLAND_BRANCH_ROAD_Y, -254.55), Vector3(24.0, OceanPhysics.ISLAND_PLAZA_Y, -255.0), 13.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(76.0, 2.495, -254.55), Vector3(76.0, OceanPhysics.ISLAND_PLAZA_Y, -255.0), 8.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-172.0, OceanPhysics.ISLAND_GROUND_Y, -254.45), Vector3(-172.0, OceanPhysics.ISLAND_PLAZA_Y, -255.0), 16.0, 0.16)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(122.0, OceanPhysics.ISLAND_GROUND_Y, -254.55), Vector3(122.0, OceanPhysics.ISLAND_PLAZA_Y, -255.0), 3.6, 0.14)

	# Runway 09/27: 340m x 24m centered at (0, -326), Y = 2.60 (real Layer-1 collider!)
	var rwy_y := 2.60
	WorldBuilderUtils.add_slab(self, -170.0, 170.0, -338.0, -314.0, rwy_y, 0.08, m_rwy, true)

	# Taxiways linking Runway to Hangar/Apron (real Layer-1 colliders, clipped at z=-296 -> 0 Z-fighting!)
	WorldBuilderUtils.add_slab(self, -54.0, -38.0, -314.0, -296.0, 2.570, 0.06, m_rwy, true)
	WorldBuilderUtils.add_slab(self, 44.0, 60.0, -314.0, -296.0, 2.570, 0.06, m_rwy, true)
	WorldBuilderUtils.add_slab(self, -58.0, 60.0, -296.0, -284.0, 2.585, 0.06, m_rwy, true)

	# V6.2.0 Wave 1: East Heavy Apron Expansion X[+60.0..+172.0], Z[-311.0..-280.0] flush at Y = 2.585 (real Layer-1 collider!)
	WorldBuilderUtils.add_slab(self, 60.0, 172.0, -311.0, -280.0, 2.585, 0.065, m_rwy, true)
	# QRA Hard Apron Lot P-I: X[+28.0..+90.0], Z[-390.5..-360.5] (62m x 30m, Y = 2.585m, same apron material as East Heavy Apron)
	var gy_qra := OceanPhysics.ISLAND_GROUND_Y
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 28.0, 90.0, -390.5, -360.5, 2.585, 0.22, m_rwy, gy_qra, 0.45, 7)
	# South grass bevel curbs flanking QRA taxiway throat (clearing North Jog Track lamps at X=30,90 Z=-358.8)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(40.0, gy_qra, -360.05), Vector3(40.0, 2.585, -360.5), 24.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(79.0, gy_qra, -360.05), Vector3(79.0, 2.585, -360.5), 22.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(60.0, 2.570, -360.15), Vector3(60.0, 2.585, -360.5), 16.0, 0.12)
	# North QRA Connecting Taxiway: X[+52.0..+68.0], Z[-360.5..-338.0] (16m x 22.5m, CL X=+60.0, Y = 2.570m)
	# Cleanly split around North Jog Track granite crossing Z[-357.8..-354.2] (Y = 2.568m, flush with 2.570m taxiway!) -> 0 overlap / 0 z-fighting!
	# Threads cleanly between Runway Edge Lights X=+48 and X=+72 (Z=-339.2).
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 52.0, 68.0, -360.5, -357.8, 2.570, 0.21, m_rwy, gy_qra, 0.45, 3)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(60.0, 2.568, -357.40), Vector3(60.0, 2.570, -357.8), 16.0, 0.12)
	WorldBuilderUtils.add_slab(self, 52.0, 68.0, -354.2, -338.0, 2.570, 0.21, m_rwy, true)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(51.55, gy_qra, -350.6), Vector3(52.0, 2.570, -350.6), 7.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(68.45, gy_qra, -350.6), Vector3(68.0, 2.570, -350.6), 7.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(51.65, OceanPhysics.ISLAND_PLAZA_Y, -342.5), Vector3(52.0, 2.570, -342.5), 9.0, 0.12)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(68.35, OceanPhysics.ISLAND_PLAZA_Y, -342.5), Vector3(68.0, 2.570, -342.5), 9.0, 0.12)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(60.0, 2.568, -354.60), Vector3(60.0, 2.570, -354.2), 16.0, 0.12)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(60.0, 2.570, -338.35), Vector3(60.0, rwy_y, -338.0), 16.0, 0.12)
	# Smooth collider-only apron & taxiway transition ramps (0 DC!)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(1.0, OceanPhysics.ISLAND_PLAZA_Y, -283.55), Vector3(1.0, 2.585, -284.0), 118.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-58.45, OceanPhysics.ISLAND_PLAZA_Y, -290.0), Vector3(-58.0, 2.585, -290.0), 12.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(116.0, OceanPhysics.ISLAND_PLAZA_Y, -279.55), Vector3(116.0, 2.585, -280.0), 112.0, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-46.0, 2.570, -313.65), Vector3(-46.0, rwy_y, -314.0), 16.0, 0.12)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(52.0, 2.570, -313.65), Vector3(52.0, rwy_y, -314.0), 16.0, 0.12)

	# MultiMeshInstance3D: ICAO White Runway 09/27 Markings (centerline, piano bars, 09/27 designators, aiming & TDZ bars, edge stripes — 1 DC!)
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(1.0, 0.03, 1.0)
	stripe_mesh.material = m_white
	var stripe_xforms: Array[Transform3D] = []
	# Runway centerline dashes (symmetric inside [-126..+126] so 09/27 numbers at +/-150 stay crisp & unobstructed!)
	for ix in range(-126, 130, 18):
		stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(9.0, 1.0, 0.65)), Vector3(float(ix), rwy_y + 0.025, -326.0)))
	# Runway threshold piano bars at both ends (-163 & +163)
	for end_x in [-163.0, 163.0]:
		for iz in range(-4, 5):
			if iz == 0:
				continue
			stripe_xforms.append(Transform3D(
				Basis.IDENTITY.scaled(Vector3(9.0, 1.0, 1.1)),
				Vector3(end_x, rwy_y + 0.025, -326.0 + float(iz) * 2.2)
			))
	# White runway side-edge stripes (North Z = -337.2 cleanly split at QRA taxiway throat X[+52..+68], South Z = -314.8 continuous)
	stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(221.0, 1.0, 0.46)), Vector3(-58.5, rwy_y + 0.025, -337.2)))
	stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(101.0, 1.0, 0.46)), Vector3(118.5, rwy_y + 0.025, -337.2)))
	stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(338.0, 1.0, 0.46)), Vector3(0.0, rwy_y + 0.025, -314.8)))
	# ICAO Runway Designator Numbers: "09" at West (-150, -326) & "27" at East (+150, -326)
	_append_rwy_digit_xforms(stripe_xforms, "0", -150.0, -328.7, 1.0, rwy_y + 0.026)
	_append_rwy_digit_xforms(stripe_xforms, "9", -150.0, -323.3, 1.0, rwy_y + 0.026)
	_append_rwy_digit_xforms(stripe_xforms, "2",  150.0, -323.3, -1.0, rwy_y + 0.026)
	_append_rwy_digit_xforms(stripe_xforms, "7",  150.0, -328.7, -1.0, rwy_y + 0.026)
	# ICAO Touchdown Zone Aiming Point Bars (aligned with PAPI-4 at X = -124 & +124) + TDZ Pair Bars at X = +/-98
	for aim_x: float in [-124.0, 124.0]:
		stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(16.0, 1.0, 2.5)), Vector3(aim_x, rwy_y + 0.025, -331.8)))
		stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(16.0, 1.0, 2.5)), Vector3(aim_x, rwy_y + 0.025, -320.2)))
	for tdz_x: float in [-98.0, 98.0]:
		for z_off: float in [-7.0, -5.1, 5.1, 7.0]:
			stripe_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(9.0, 1.0, 1.0)), Vector3(tdz_x, rwy_y + 0.025, -326.0 + z_off)))
	WorldBuilderUtils.create_multimesh(self, "RunwayMarkingsMultiMesh", stripe_mesh, stripe_xforms, false, 750.0)

	# MultiMeshInstance3D: ICAO Yellow Hold-Short Lines, Taxiway Centerlines & Heavy Apron Stands 1 & 2 (1 DC!)
	_build_icao_taxiway_and_apron_markings(m_yellow)

	# MultiMeshInstance3D: Runway Edge Lights (1 DC, dynamic HDR emissive brightness controlled by ATC!)
	_rwy_edge_light_mat = StandardMaterial3D.new()
	_rwy_edge_light_mat.albedo_color = Color(1.0, 0.98, 0.88)
	_rwy_edge_light_mat.emission_enabled = true
	_rwy_edge_light_mat.emission = Color(1.0, 0.96, 0.80)
	_rwy_edge_light_mat.emission_energy_multiplier = 1.15
	_rwy_edge_light_mat.roughness = 0.35
	var light_mesh := CylinderMesh.new()
	light_mesh.top_radius = 0.16
	light_mesh.bottom_radius = 0.22
	light_mesh.height = 0.42
	light_mesh.radial_segments = 8
	light_mesh.material = _rwy_edge_light_mat
	var light_xforms: Array[Transform3D] = []
	for lx in range(-168, 172, 24):
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(lx), rwy_y + 0.21, -339.2)))
		light_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(lx), rwy_y + 0.21, -312.8)))
	WorldBuilderUtils.create_multimesh(self, "RunwayLightsMultiMesh", light_mesh, light_xforms, false, 750.0)

	# V6.2.0 Wave 1: Threshold Green (-170) & Runway End Red (+170), Hold-Short Stop Bars, PAPI-4 & 2 Animated Windsocks!
	_build_icao_runway_end_and_stop_bar_lights(rwy_y)
	_build_papi4_arrays(rwy_y)
	_build_airfield_windsocks()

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

	# V6.0 Wave 4 + V6.2.0 Wave 1: Walkable 4-Story 360-Degree Transparent Glass ATC Tower (46, 2.52, -274)
	var atc_res := ATCTowerBuilder.build_atc_tower(self, Vector3(46.0, OceanPhysics.ISLAND_PLAZA_Y, -274.0))
	_atc_radar = atc_res.get("radar") as Node3D
	_atc_live_displays = atc_res.get("live_displays") as Node
	_atc_controllers = atc_res.get("controllers", [])
	_atc_console_world_pos = atc_res.get("console_interact_world_pos", Vector3(46.0, OceanPhysics.ISLAND_PLAZA_Y + 12.80, -277.20))
	if _atc_controller != null and _atc_live_displays != null and _atc_live_displays.has_method("set_atc_controller"):
		_atc_live_displays.call("set_atc_controller", _atc_controller)

	# Helipad H (128, -266), top Y = 2.68m with real Layer-1 cylinder collider + 12 radial bevel ramps (eliminates 16cm walk-on snag!)
	var heli := Node3D.new()
	heli.name = "HelipadH"
	heli.position = Vector3(128.0, OceanPhysics.ISLAND_PLAZA_Y, -266.0)
	add_child(heli)
	WorldBuilderUtils.add_cylinder(heli, Vector3(0, 0.08, 0), 11.5, 11.8, 0.16, m_rwy, true, false, 24)
	for ri_h: int in range(12):
		var ha := float(ri_h) * (TAU / 12.0)
		var hdir := Vector3(cos(ha), 0.0, sin(ha))
		WorldBuilderUtils.add_collider_ramp(heli, hdir * 12.45, hdir * 11.65 + Vector3(0.0, 0.16, 0.0), 6.5, 0.16)
	WorldBuilderUtils.add_cylinder(heli, Vector3(0, 0.165, 0), 9.6, 9.6, 0.02, m_yellow, false, false, 24)
	WorldBuilderUtils.add_cylinder(heli, Vector3(0, 0.172, 0), 8.9, 8.9, 0.02, m_rwy, false, false, 24)
	# Bold Yellow 'H'
	WorldBuilderUtils.add_box(heli, Vector3(-2.6, 0.185, 0), Vector3(1.1, 0.02, 7.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(heli, Vector3( 2.6, 0.185, 0), Vector3(1.1, 0.02, 7.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(heli, Vector3( 0.0, 0.185, 0), Vector3(5.6, 0.02, 1.1), m_yellow, false, false)

	# [H9] Dedicated Resupply Helipad H_Supply (156, 2.52, -266) — top Y = 2.66m flush under VN-8618 wheels + radial bevel ramps!
	var heli_sup := Node3D.new()
	heli_sup.name = "HelipadH_Supply"
	heli_sup.position = Vector3(156.0, OceanPhysics.ISLAND_PLAZA_Y, -266.0)
	add_child(heli_sup)
	WorldBuilderUtils.add_cylinder(heli_sup, Vector3(0, 0.07, 0), 9.6, 9.9, 0.14, m_rwy, true, false, 24)
	for ri_s: int in range(12):
		var sa := float(ri_s) * (TAU / 12.0)
		var sdir := Vector3(cos(sa), 0.0, sin(sa))
		WorldBuilderUtils.add_collider_ramp(heli_sup, sdir * 10.45, sdir * 9.75 + Vector3(0.0, 0.14, 0.0), 5.5, 0.16)
	WorldBuilderUtils.add_cylinder(heli_sup, Vector3(0, 0.145, 0), 8.0, 8.0, 0.016, m_yellow, false, false, 24)
	WorldBuilderUtils.add_cylinder(heli_sup, Vector3(0, 0.151, 0), 7.4, 7.4, 0.016, m_rwy, false, false, 24)
	WorldBuilderUtils.add_box(heli_sup, Vector3(-2.1, 0.160, 0), Vector3(0.92, 0.016, 6.2), m_yellow, false, false)
	WorldBuilderUtils.add_box(heli_sup, Vector3( 2.1, 0.160, 0), Vector3(0.92, 0.016, 6.2), m_yellow, false, false)
	WorldBuilderUtils.add_box(heli_sup, Vector3( 0.0, 0.160, 0), Vector3(4.6, 0.016, 0.92), m_yellow, false, false)

	# Unified Perimeter Jogging Track (Y = 2.488m everywhere, real Layer-1 colliders, mitered corners -> 0 Z-fighting!)
	# Straight South leg along Z = -249.0 (Z[-250.8..-247.2]), cleanly split at Airfield Gate Road X[17.5..30.5] & P6 Walkway X[72.0..80.0]
	var track_y := JOG_TRACK_Y # 2.488m
	var gy_jog := OceanPhysics.ISLAND_GROUND_Y # 2.400m
	var half_w := 1.8
	var m_granite_jog := WorldBuilderUtils.get_mat("granite_plinth")

	# South Jog Track Segment A: West of Airfield Gate Road (X[-187.8..17.5])
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, -187.8, 17.5, -250.8, -247.2, track_y, 0.10, m_jog, gy_jog, 0.35, 13)
	# Airfield Gate Road Intersection Crosswalk Slab (X[17.5..30.5], granite Y = 2.495m + 8 zebra stripes Y = 2.502m)
	WorldBuilderUtils.add_slab(self, 17.5, 30.5, -250.8, -247.2, 2.495, 0.03, m_granite_jog, true)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(24.0, OceanPhysics.ISLAND_BRANCH_ROAD_Y, -251.10), Vector3(24.0, 2.495, -250.8), 13.0, 0.10)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(24.0, OceanPhysics.ISLAND_BRANCH_ROAD_Y, -246.90), Vector3(24.0, 2.495, -247.2), 13.0, 0.10)
	for z_idx: int in range(8):
		var zx := 19.1 + float(z_idx) * 1.40
		WorldBuilderUtils.add_box(self, Vector3(zx, 2.502, -249.0), Vector3(0.65, 0.008, 2.80), m_white, false, false)
	# South Jog Track Segment B: Between Airfield Gate Road & P6 Walkway (X[30.5..72.0])
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 30.5, 72.0, -250.8, -247.2, track_y, 0.10, m_jog, gy_jog, 0.35, 12)
	# (Gap X[72.0..80.0] is paved cleanly by AirfieldExpansionBuilder granite crosswalk Y = 2.495m + 5 zebra stripes Y = 2.502m)
	# South Jog Track Segment C: East of P6 Walkway (X[80.0..187.8])
	WorldBuilderUtils.add_slab_with_beveled_curbs(self, 80.0, 187.8, -250.8, -247.2, track_y, 0.10, m_jog, gy_jog, 0.35, 14)

	# Mitered East + NE Chamfer + North (split cleanly at QRA Crossing + Granite Ramps X[50.6..69.4]) + NW Chamfer + West Loop Strip (Y = 2.488m, 0 overlap!)
	var miter := half_w * 0.41421356 # half_w * tan(22.5 deg) = 0.745584m
	var jog_chains: Array[Array] = [
		# Chain A: East leg -> NE Chamfer -> North-East leg stopping cleanly at East ramp foot X = +69.4
		[
			[
				Vector2( 187.8, -250.8),
				Vector2( 187.8, -347.0 - miter),
				Vector2( 177.0 + miter, -357.8),
				Vector2(  69.4, -357.8),
			],
			[
				Vector2( 184.2, -250.8),
				Vector2( 184.2, -347.0 + miter),
				Vector2( 177.0 - miter, -354.2),
				Vector2(  69.4, -354.2),
			],
		],
		# Chain B: North-West leg resuming cleanly at West ramp foot X = +50.6 -> NW Chamfer -> West leg
		[
			[
				Vector2(  50.6, -357.8),
				Vector2(-177.0 - miter, -357.8),
				Vector2(-187.8, -347.0 - miter),
				Vector2(-187.8, -250.8),
			],
			[
				Vector2(  50.6, -354.2),
				Vector2(-177.0 + miter, -354.2),
				Vector2(-184.2, -347.0 + miter),
				Vector2(-184.2, -250.8),
			],
		],
	]
	var st_jog := SurfaceTool.new()
	st_jog.begin(Mesh.PRIMITIVE_TRIANGLES)
	var jog_bot_y := track_y - 0.10
	var jog_uv_s := 0.42
	for ch: Array in jog_chains:
		var outer_ring: Array = ch[0]
		var inner_ring: Array = ch[1]
		for qi: int in range(outer_ring.size() - 1):
			var o0: Vector2 = outer_ring[qi]
			var o1: Vector2 = outer_ring[qi + 1]
			var i0: Vector2 = inner_ring[qi]
			var i1: Vector2 = inner_ring[qi + 1]
			var to0 := Vector3(o0.x, track_y, o0.y)
			var to1 := Vector3(o1.x, track_y, o1.y)
			var ti0 := Vector3(i0.x, track_y, i0.y)
			var ti1 := Vector3(i1.x, track_y, i1.y)
			var bo0 := Vector3(o0.x, jog_bot_y, o0.y)
			var bo1 := Vector3(o1.x, jog_bot_y, o1.y)
			var bi0 := Vector3(i0.x, jog_bot_y, i0.y)
			var bi1 := Vector3(i1.x, jog_bot_y, i1.y)
			# Top walkable surface quad
			WorldBuilderUtils._st_add_quad_outward(
				st_jog, to0, to1, ti1, ti0, Vector3.UP,
				Vector2(o0.x * jog_uv_s, o0.y * jog_uv_s),
				Vector2(o1.x * jog_uv_s, o1.y * jog_uv_s),
				Vector2(i1.x * jog_uv_s, i1.y * jog_uv_s),
				Vector2(i0.x * jog_uv_s, i0.y * jog_uv_s)
			)
			# Outer & inner concrete/track vertical edge skirts
			var od := o1 - o0
			var o_out := Vector3(-od.y, 0.0, od.x).normalized()
			if o_out.dot(Vector3(o0.x - i0.x, 0.0, o0.y - i0.y)) < 0.0:
				o_out = -o_out
			WorldBuilderUtils._st_add_quad_outward(st_jog, to0, to1, bo1, bo0, o_out)
			WorldBuilderUtils._st_add_quad_outward(st_jog, ti1, ti0, bi0, bi1, -o_out)
	# Vertical end-cap skirts at North QRA granite transition ramp edges X=+69.4 (-X face) and X=+50.6 (+X face)
	WorldBuilderUtils._st_add_quad_outward(
		st_jog,
		Vector3(69.4, track_y, -357.8), Vector3(69.4, track_y, -354.2),
		Vector3(69.4, jog_bot_y, -354.2), Vector3(69.4, jog_bot_y, -357.8),
		Vector3(-1.0, 0.0, 0.0)
	)
	WorldBuilderUtils._st_add_quad_outward(
		st_jog,
		Vector3(50.6, track_y, -354.2), Vector3(50.6, track_y, -357.8),
		Vector3(50.6, jog_bot_y, -357.8), Vector3(50.6, jog_bot_y, -354.2),
		Vector3(1.0, 0.0, 0.0)
	)
	var jog_loop_mi := MeshInstance3D.new()
	jog_loop_mi.name = "JogTrackMiteredLoopMesh"
	jog_loop_mi.mesh = _commit_batchable_st(st_jog, m_jog)
	jog_loop_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(jog_loop_mi)

	# North QRA Taxiway Jog Track Crossing Slab (X[+52.0..+68.0], Z[-357.8..-354.2], flush granite Y = 2.568m + 5 white crosswalk stripes Y = 2.574m)
	var qra_cross_y: float = 2.568
	WorldBuilderUtils.add_slab(self, 52.0, 68.0, -357.8, -354.2, qra_cross_y, 0.20, m_granite_jog, true)
	for qz_i: int in range(5):
		var qzx := 54.4 + float(qz_i) * 2.80
		WorldBuilderUtils.add_box(self, Vector3(qzx, 2.574, -356.0), Vector3(1.20, 0.008, 2.80), m_white, false, false)

	# Smooth visual granite wedge ramps + Layer-1 collider ramps at West X[50.6..52.0] & East X[68.0..69.4] (2.488m -> 2.568m, +0 extra DC via batching!)
	var st_qra_ramps := SurfaceTool.new()
	st_qra_ramps.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ramp_specs: Array[Array] = [
		[50.6, track_y, 52.0, qra_cross_y],
		[68.0, qra_cross_y, 69.4, track_y],
	]
	for rs: Array in ramp_specs:
		var rx0: float = float(rs[0])
		var ry0: float = float(rs[1])
		var rx1: float = float(rs[2])
		var ry1: float = float(rs[3])
		var p_n0 := Vector3(rx0, ry0, -357.8)
		var p_n1 := Vector3(rx1, ry1, -357.8)
		var p_s1 := Vector3(rx1, ry1, -354.2)
		var p_s0 := Vector3(rx0, ry0, -354.2)
		var b_n0 := Vector3(rx0, jog_bot_y, -357.8)
		var b_n1 := Vector3(rx1, jog_bot_y, -357.8)
		var b_s1 := Vector3(rx1, jog_bot_y, -354.2)
		var b_s0 := Vector3(rx0, jog_bot_y, -354.2)
		var slope_n := Vector3(-(ry1 - ry0), rx1 - rx0, 0.0).normalized()
		WorldBuilderUtils._st_add_quad_outward(
			st_qra_ramps, p_n0, p_n1, p_s1, p_s0, slope_n,
			Vector2(rx0 * jog_uv_s, -357.8 * jog_uv_s),
			Vector2(rx1 * jog_uv_s, -357.8 * jog_uv_s),
			Vector2(rx1 * jog_uv_s, -354.2 * jog_uv_s),
			Vector2(rx0 * jog_uv_s, -354.2 * jog_uv_s)
		)
		WorldBuilderUtils._st_add_quad_outward(st_qra_ramps, p_n0, p_n1, b_n1, b_n0, Vector3(0.0, 0.0, -1.0))
		WorldBuilderUtils._st_add_quad_outward(st_qra_ramps, p_s1, p_s0, b_s0, b_s1, Vector3(0.0, 0.0, 1.0))
	var qra_ramps_mi := MeshInstance3D.new()
	qra_ramps_mi.name = "JogTrackQRAGraniteRampsMesh"
	qra_ramps_mi.mesh = _commit_batchable_st(st_qra_ramps, m_granite_jog)
	qra_ramps_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(qra_ramps_mi)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(50.6, track_y, -356.0), Vector3(52.0, qra_cross_y, -356.0), 3.6, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(69.4, track_y, -356.0), Vector3(68.0, qra_cross_y, -356.0), 3.6, 0.14)

	# Real Layer-1 lightweight box colliders for East, NE Chamfer, North (split at X=50.6..69.4), NW Chamfer & West Jog Track legs (0 added DC!)
	var jog_col_body := StaticBody3D.new()
	jog_col_body.name = "JogTrackPerimeterColliders"
	jog_col_body.collision_layer = 1
	jog_col_body.collision_mask = 0
	add_child(jog_col_body)
	var jog_col_segs: Array[Array] = [
		[Vector2(186.0, -250.8), Vector2(186.0, -347.0)],
		[Vector2(186.0, -347.0), Vector2(177.0, -356.0)],
		[Vector2(177.0, -356.0), Vector2(70.0, -356.0)],
		[Vector2(50.0, -356.0), Vector2(-177.0, -356.0)],
		[Vector2(-177.0, -356.0), Vector2(-186.0, -347.0)],
		[Vector2(-186.0, -347.0), Vector2(-186.0, -250.8)],
	]
	for cs: Array in jog_col_segs:
		var ca: Vector2 = cs[0]
		var cb: Vector2 = cs[1]
		var cd := cb - ca
		var clen := cd.length()
		var cmid := (ca + cb) * 0.5
		var ccol := CollisionShape3D.new()
		var csh := BoxShape3D.new()
		csh.size = Vector3(half_w * 2.0, 0.10, clen + 1.2)
		ccol.shape = csh
		ccol.position = Vector3(cmid.x, track_y - 0.05, cmid.y)
		ccol.rotation.y = atan2(cd.x, cd.y)
		jog_col_body.add_child(ccol)
	# Beveled grass-to-track collider ramps along East, NE/NW Chamfers, North (split around QRA crossing X[50.6..69.4]) & West perimeter legs (0 DC!)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(188.15, gy_jog, -298.9), Vector3(187.8, track_y, -298.9), 96.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(183.85, gy_jog, -298.9), Vector3(184.2, track_y, -298.9), 96.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(183.1, gy_jog, -353.1), Vector3(182.8, track_y, -352.8), 14.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(179.9, gy_jog, -349.9), Vector3(180.2, track_y, -350.2), 14.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-63.2, gy_jog, -358.15), Vector3(-63.2, track_y, -357.8), 227.6, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-63.2, gy_jog, -353.85), Vector3(-63.2, track_y, -354.2), 227.6, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(123.2, gy_jog, -358.15), Vector3(123.2, track_y, -357.8), 107.6, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(123.2, gy_jog, -353.85), Vector3(123.2, track_y, -354.2), 107.6, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(51.3, gy_jog, -358.15), Vector3(51.3, 2.528, -357.8), 1.4, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(51.3, gy_jog, -353.85), Vector3(51.3, 2.528, -354.2), 1.4, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(68.7, gy_jog, -358.15), Vector3(68.7, 2.528, -357.8), 1.4, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(68.7, gy_jog, -353.85), Vector3(68.7, 2.528, -354.2), 1.4, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-183.1, gy_jog, -353.1), Vector3(-182.8, track_y, -352.8), 14.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-179.9, gy_jog, -349.9), Vector3(-180.2, track_y, -350.2), 14.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-188.15, gy_jog, -298.9), Vector3(-187.8, track_y, -298.9), 96.2, 0.14)
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-183.85, gy_jog, -298.9), Vector3(-184.2, track_y, -298.9), 96.2, 0.14)

	# Place distance marker posts every 100m (up to 10 posts around loop), clear of crossings, QRA taxiway & S-400 spurs
	var n := JOG_TRACK_POINTS.size()
	var total_len := 0.0
	var post_xforms: Array[Transform3D] = []
	var next_marker_dist := 100.0
	for i in range(n):
		var a := JOG_TRACK_POINTS[i]
		var b := JOG_TRACK_POINTS[(i + 1) % n]
		var seg := b - a
		var seg_len := seg.length()
		var seg_dir := seg / maxf(seg_len, 0.01)
		var side_n := Vector2(-seg_dir.y, seg_dir.x)
		while next_marker_dist <= total_len + seg_len and post_xforms.size() < 10:
			var frac := (next_marker_dist - total_len) / maxf(seg_len, 0.01)
			var pt := a.lerp(b, frac) + side_n * 2.4
			# Shift any marker post clear of Airfield Gate Road X[15..33], P6 Walkway X[70..82], North QRA Taxiway X[49..71] & S-400 spurs
			if pt.y > -256.0 and pt.y < -244.0 and pt.x >= 15.0 and pt.x <= 33.0:
				pt = Vector2(14.0, -246.4)
			elif pt.y > -256.0 and pt.y < -244.0 and pt.x >= 70.0 and pt.x <= 82.0:
				pt = Vector2(83.5, -246.4)
			elif pt.y < -354.0 and pt.x >= 49.0 and pt.x <= 71.0:
				pt = Vector2(74.0, -358.4)
			elif pt.x > 187.5 and pt.y >= -285.0:
				pt.x = 183.6
			elif pt.x < -187.5 and pt.y >= -285.0:
				pt.x = -183.6
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(pt.x, gy_jog + 0.55, pt.y)))
			next_marker_dist += 100.0
		total_len += seg_len

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.24, 1.1, 0.24)
	post_mesh.material = m_white
	WorldBuilderUtils.create_multimesh(self, "JogTrackMarkersMultiMesh", post_mesh, post_xforms, false, 320.0)


# ==============================================================================
# V6.2.0 WAVE 1 — ICAO RUNWAY 09/27 MARKINGS, STOP BARS, PAPI-4 & WINDSOCKS
# ==============================================================================
func _append_rwy_digit_xforms(
	xforms: Array[Transform3D],
	digit: String,
	center_x: float,
	center_z: float,
	dir_x: float,
	y_pos: float
) -> void:
	# Digit dimensions: H = 7.6m along runway X, W = 3.8m across runway Z, stroke = 0.78m.
	# Each rect segment is [u0, v0, u1, v1] in normalized [-0.5..+0.5] where +v = approach_dir_x, +u = right of pilot.
	var h := 7.6
	var w := 3.8
	var t_u := 0.205 # ~0.78m stroke width along Z
	var t_v := 0.105 # ~0.80m stroke thickness along X
	var segs: Array[Array] = []
	match digit:
		"0":
			segs = [
				[-0.5,  0.5 - t_v,  0.5,  0.5],
				[-0.5, -0.5,        0.5, -0.5 + t_v],
				[-0.5, -0.5 + t_v, -0.5 + t_u, 0.5 - t_v],
				[ 0.5 - t_u, -0.5 + t_v, 0.5, 0.5 - t_v],
			]
		"9":
			segs = [
				[-0.5,  0.5 - t_v,  0.5,  0.5],
				[-0.5, -0.04,       0.5,  0.04 + t_v * 0.6],
				[-0.5, -0.5,        0.5, -0.5 + t_v],
				[-0.5,  0.04,      -0.5 + t_u, 0.5 - t_v],
				[ 0.5 - t_u, -0.5 + t_v, 0.5, 0.5 - t_v],
			]
		"2":
			segs = [
				[-0.5,  0.5 - t_v,  0.5,  0.5],
				[-0.5, -t_v * 0.5,  0.5,  t_v * 0.5],
				[-0.5, -0.5,        0.5, -0.5 + t_v],
				[ 0.5 - t_u,  t_v * 0.5,  0.5, 0.5 - t_v],
				[-0.5, -0.5 + t_v, -0.5 + t_u, -t_v * 0.5],
			]
		"7":
			segs = [
				[-0.5,  0.5 - t_v,  0.5,  0.5],
				[ 0.5 - t_u, -0.5,  0.5,  0.5 - t_v],
			]
	for sg: Array in segs:
		var u0: float = float(sg[0])
		var v0: float = float(sg[1])
		var u1: float = float(sg[2])
		var v1: float = float(sg[3])
		var cu := (u0 + u1) * 0.5
		var cv := (v0 + v1) * 0.5
		var su := absf(u1 - u0) * w
		var sv := absf(v1 - v0) * h
		var wx := center_x + cv * h * dir_x
		var wz := center_z + cu * w * dir_x
		xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sv, 1.0, su)), Vector3(wx, y_pos, wz)))


func _build_icao_taxiway_and_apron_markings(m_yellow: Material) -> void:
	var ym := BoxMesh.new()
	ym.size = Vector3(1.0, 0.025, 1.0)
	ym.material = m_yellow
	var y_xforms: Array[Transform3D] = []

	var twy_y := 2.592 # 2.2cm above taxiway slab 2.570
	var apr_y := 2.606 # 2.1cm above apron slab 2.585

	# 1. ICAO Pattern-A Hold-Short Lines at West Taxiway X[-54..-38] & East Taxiway X[+44..+60], Z = -312.0
	for hs_pair: Array in [[-54.0, -38.0], [44.0, 60.0]]:
		var hx0: float = float(hs_pair[0]) + 0.4
		var hx1: float = float(hs_pair[1]) - 0.4
		var hcx := (hx0 + hx1) * 0.5
		var hw := hx1 - hx0
		# Two solid yellow lines on taxiway/apron side (South)
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(hw, 1.0, 0.24)), Vector3(hcx, twy_y, -311.55)))
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(hw, 1.0, 0.24)), Vector3(hcx, twy_y, -311.95)))
		# Two dashed yellow lines on runway side (North)
		var dx := hx0 + 0.9
		while dx <= hx1 - 0.8:
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 1.0, 0.24)), Vector3(dx, twy_y, -312.35)))
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 1.0, 0.24)), Vector3(dx, twy_y, -312.75)))
			dx += 3.0

	# 2. Yellow Taxiway Centerlines (West Taxiway, East Taxiway, Main Apron Spine -> East Heavy Apron Stand 1 & Stand 2)
	# West Taxiway centerline (X = -46)
	y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, 1.0, 17.6)), Vector3(-46.0, twy_y, -304.8)))
	y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, 1.0, 2.2)),  Vector3(-46.0, apr_y, -294.9)))
	# East Taxiway centerline (X = +52)
	y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, 1.0, 17.6)), Vector3( 52.0, twy_y, -304.8)))
	y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, 1.0, 10.6)), Vector3( 52.0, apr_y, -290.7)))
	# Apron connecting taxi centerline (West <-> CASA-212 Stand <-> East Taxiway along Z = -294.0)
	y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(98.2, 1.0, 0.28)), Vector3(3.0, apr_y, -294.0)))
	# East Heavy Apron Lead-In Spine: straight East from East Taxiway (X = 52) along Z = -285.5 to Stand 1 (X=90) & Stand 2 (X=142)
	y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(90.4, 1.0, 0.28)), Vector3(97.0, apr_y, -285.5)))
	# Direct mid-apron taxiway centerline linking East Taxiway (X=52, Z=-296) smoothly into Stand 1 (+90,-296) & Stand 2 (+142,-296)
	y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(90.4, 1.0, 0.28)), Vector3(97.0, apr_y, -296.0)))

	# 3. Heavy Parking Stands: Stand 1 (+90, -296) & Stand 2 (+142, -296) for C-295M / AEW&C / Heavy Transport
	var stand_xs: Array[float] = [90.0, 142.0]
	for si in range(stand_xs.size()):
		var sx: float = stand_xs[si]
		# Lead-in centerline from South taxilane (-285.5) North to nose stop bar (-305.5)
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.28, 1.0, 20.2)), Vector3(sx, apr_y, -295.5)))
		# Nose-wheel stop bar & main-gear T-bar at stand center (-296.0)
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(4.8, 1.0, 0.34)), Vector3(sx, apr_y, -305.5)))
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(6.4, 1.0, 0.32)), Vector3(sx, apr_y, -296.0)))
		# Stand safety clearance box outline (34m wide x 24m deep, neatly inside Z[-309..-283])
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(34.0, 1.0, 0.22)), Vector3(sx, apr_y, -308.8)))
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(34.0, 1.0, 0.22)), Vector3(sx, apr_y, -283.2)))
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.22, 1.0, 25.8)), Vector3(sx - 17.0, apr_y, -296.0)))
		y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.22, 1.0, 25.8)), Vector3(sx + 17.0, apr_y, -296.0)))
		# Simple bold stand index glyph ("1" or "2") painted at South entrance of stand (Z = -287.8)
		if si == 0:
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.45, 1.0, 2.4)), Vector3(sx + 3.0, apr_y, -287.8)))
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.5, 1.0, 0.42)), Vector3(sx + 3.0, apr_y, -286.8)))
		else:
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 1.0, 0.38)), Vector3(sx + 3.0, apr_y, -288.9)))
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 1.0, 0.38)), Vector3(sx + 3.0, apr_y, -287.8)))
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.6, 1.0, 0.38)), Vector3(sx + 3.0, apr_y, -286.7)))
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.38, 1.0, 1.1)), Vector3(sx + 3.6, apr_y, -288.35)))
			y_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.38, 1.0, 1.1)), Vector3(sx + 2.4, apr_y, -287.25)))

	WorldBuilderUtils.create_multimesh(self, "TaxiwayMarkingsMultiMesh", ym, y_xforms, false, 650.0)


func _build_icao_runway_end_and_stop_bar_lights(rwy_y: float) -> void:
	# 1. Threshold Green (X = -170) & Runway End Red (X = +170) Lights + Windsock top beacon lamps (1 DC total!)
	_rwy_end_light_mat = StandardMaterial3D.new()
	_rwy_end_light_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rwy_end_light_mat.vertex_color_use_as_albedo = true
	_rwy_end_light_mat.albedo_color = Color(1.25, 1.25, 1.25)

	var end_cyl := CylinderMesh.new()
	end_cyl.top_radius = 0.22
	end_cyl.bottom_radius = 0.26
	end_cyl.height = 0.28
	end_cyl.radial_segments = 8
	end_cyl.material = _rwy_end_light_mat

	var end_xforms: Array[Transform3D] = []
	var end_cols := PackedColorArray()
	var c_green := Color(0.14, 1.0, 0.42)
	var c_red := Color(1.0, 0.14, 0.10)
	var c_warm := Color(1.0, 0.96, 0.80)

	for zi in range(8):
		var lz := -336.5 + float(zi) * 3.0
		# Runway 09 Threshold Green at X = -170.0
		end_xforms.append(Transform3D(Basis.IDENTITY, Vector3(-170.0, rwy_y + 0.14, lz)))
		end_cols.append(c_green)
		# Runway 27 End Red at X = +170.0
		end_xforms.append(Transform3D(Basis.IDENTITY, Vector3(170.0, rwy_y + 0.14, lz)))
		end_cols.append(c_red)

	# Emissive top obstruction/flood lamps crowning both Windsock masts (0 extra DC!)
	end_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.85, 0.85, 0.85)), Vector3(66.0, 2.52 + 6.08, -310.5)))
	end_cols.append(c_warm)
	end_xforms.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.85, 0.85, 0.85)), Vector3(-162.0, 2.52 + 6.08, -342.5)))
	end_cols.append(c_warm)

	WorldBuilderUtils.create_multimesh(self, "RunwayEndLightsMultiMesh", end_cyl, end_xforms, false, 780.0, end_cols)

	# 2. Dynamic Hold-Short Stop Bar Lights across West & East Taxiway Hold-Short Lines (1 DC, swaps Red <-> Green live!)
	_stop_bar_mat = StandardMaterial3D.new()
	_stop_bar_mat.albedo_color = Color(0.14, 0.98, 0.42)
	_stop_bar_mat.emission_enabled = true
	_stop_bar_mat.emission = Color(0.14, 0.98, 0.42)
	_stop_bar_mat.emission_energy_multiplier = 2.6
	_stop_bar_mat.roughness = 0.28

	var sb_mesh := CylinderMesh.new()
	sb_mesh.top_radius = 0.22
	sb_mesh.bottom_radius = 0.28
	sb_mesh.height = 0.12
	sb_mesh.radial_segments = 8
	sb_mesh.material = _stop_bar_mat

	var sb_xforms: Array[Transform3D] = []
	for si in range(7):
		var wx := -52.5 + float(si) * 2.16
		var ex := 45.5 + float(si) * 2.16
		sb_xforms.append(Transform3D(Basis.IDENTITY, Vector3(wx, 2.615, -311.25)))
		sb_xforms.append(Transform3D(Basis.IDENTITY, Vector3(ex, 2.615, -311.25)))

	var sb_mm := WorldBuilderUtils.create_multimesh(self, "HoldShortStopBarMultiMesh", sb_mesh, sb_xforms, false, 520.0)
	sb_mm.set_meta("no_batch", true)


func _build_papi4_arrays(rwy_y: float) -> void:
	# 2 PAPI-4 Precision Approach Path Indicator arrays at X = -124.0 (Head 09) and X = +124.0 (Head 27),
	# cleanly seated between Runway North edge lights (Z = -339.2) and North fence (Z = -348.0).
	# Matte steel housings & legs are auto-batched into self (+0 DC); all 8 glowing HDR lenses share 1 MultiMesh (+1 DC)!
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var base_y := OceanPhysics.ISLAND_PLAZA_Y # 2.52
	var lens_y := maxf(rwy_y + 0.46, base_y + 0.54)

	_papi_mat = StandardMaterial3D.new()
	_papi_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_papi_mat.vertex_color_use_as_albedo = true
	_papi_mat.albedo_color = Color(2.35, 2.35, 2.35)
	_papi_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var lens_mesh := BoxMesh.new()
	lens_mesh.size = Vector3(0.08, 0.30, 0.66)
	lens_mesh.material = _papi_mat

	var papi_xforms: Array[Transform3D] = []
	var papi_cols := PackedColorArray()
	var c_red := Color(1.0, 0.12, 0.08)
	var c_white := Color(1.0, 0.98, 0.90)

	# 4 horizontal units spaced perpendicular to runway (inner->outer Z = -340.5, -341.7, -342.9, -344.1; center ~ -341..344)
	var z_slots: PackedFloat32Array = PackedFloat32Array([-340.5, -341.7, -342.9, -344.1])

	for end_idx in range(2):
		var px := -124.0 if end_idx == 0 else 124.0
		var face_sign := -1.0 if end_idx == 0 else 1.0 # Head 09 faces West (-X); Head 27 faces East (+X)
		# Concrete mounting strip flush on airfield pad
		WorldBuilderUtils.add_box(self, Vector3(px, base_y + 0.04, -342.3), Vector3(0.95, 0.08, 4.90), m_white, false, false)
		for ui in range(4):
			var pz := z_slots[ui]
			# Twin steel mounting legs + hooded weatherproof PAPI housing (auto-batched -> 0 DC)
			WorldBuilderUtils.add_box(self, Vector3(px, base_y + 0.24, pz - 0.26), Vector3(0.08, 0.42, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(self, Vector3(px, base_y + 0.24, pz + 0.26), Vector3(0.08, 0.42, 0.08), m_steel, false, false)
			WorldBuilderUtils.add_box(self, Vector3(px, lens_y, pz), Vector3(0.54, 0.42, 0.82), m_steel, false, false)
			# Emissive optical lens pane on approach-facing front of box
			papi_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px + face_sign * 0.28, lens_y, pz)))
			# Default ICAO 2 Red (inner) / 2 White (outer)
			papi_cols.append(c_red if ui < 2 else c_white)

	_papi_mm = WorldBuilderUtils.create_multimesh(self, "PAPI4LightsMultiMesh", lens_mesh, papi_xforms, false, 950.0, papi_cols)
	_papi_mm.set_meta("no_batch", true)


func _build_airfield_windsocks() -> void:
	# 2 Illuminated ICAO Windsocks at (+66.0, 2.52, -310.5) [East Taxiway/ATC view] & (-162.0, 2.52, -342.5) [West RWY 09]
	# Striped masts are auto-batched into self (+0 DC); both animated fabric cones share 1 MultiMesh (+1 DC)!
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	_windsock_anchors.clear()
	var bases: Array[Vector3] = [
		Vector3(66.0, OceanPhysics.ISLAND_PLAZA_Y, -310.5),
		Vector3(-162.0, OceanPhysics.ISLAND_PLAZA_Y, -342.5),
	]

	for bpos: Vector3 in bases:
		# Concrete pedestal plinth grounded cleanly across both 2.52 pad & 2.585 East Apron
		WorldBuilderUtils.add_cylinder(self, bpos + Vector3(0.0, 0.14, 0.0), 0.42, 0.50, 0.28, m_white, true, false, 10)
		# Alternating Red / White ICAO striped steel mast (5.65m tall -> swivel at +5.55m, top lamp at +6.08m)
		for seg in range(6):
			var seg_y := 0.28 + float(seg) * 0.90 + 0.45
			var smat := m_red if (seg % 2 == 0) else m_white
			WorldBuilderUtils.add_cylinder(self, bpos + Vector3(0.0, seg_y, 0.0), 0.068, 0.082, 0.90, smat, false, false, 8)
		# Top swivel collar + lamp bracket mast
		WorldBuilderUtils.add_cylinder(self, bpos + Vector3(0.0, 5.84, 0.0), 0.032, 0.045, 0.40, m_steel, false, false, 6)
		_windsock_anchors.append(bpos + Vector3(0.0, 5.45, 0.0))

	# Procedural 5-band International Orange-Red / White tapered fabric cone extending along local +Z
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bands := 5
	var segs := 12
	var total_len := 2.75
	var r_mouth := 0.38
	var r_tail := 0.15
	var c_orange := Color(0.95, 0.24, 0.08)
	var c_white := Color(0.96, 0.96, 0.94)

	for bi in range(bands):
		var t0 := float(bi) / float(bands)
		var t1 := float(bi + 1) / float(bands)
		var z0 := 0.26 + t0 * total_len
		var z1 := 0.26 + t1 * total_len
		var r0 := lerpf(r_mouth, r_tail, t0)
		var r1 := lerpf(r_mouth, r_tail, t1)
		var col := c_orange if (bi % 2 == 0) else c_white
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var c0 := cos(a0); var s0 := sin(a0)
			var c1 := cos(a1); var s1 := sin(a1)
			var p00 := Vector3(c0 * r0, s0 * r0, z0)
			var p10 := Vector3(c1 * r0, s1 * r0, z0)
			var p01 := Vector3(c0 * r1, s0 * r1, z1)
			var p11 := Vector3(c1 * r1, s1 * r1, z1)
			var n0 := Vector3(c0, s0, 0.12).normalized()
			var n1 := Vector3(c1, s1, 0.12).normalized()
			st.set_color(col); st.set_normal(n0); st.add_vertex(p00)
			st.set_color(col); st.set_normal(n1); st.add_vertex(p10)
			st.set_color(col); st.set_normal(n1); st.add_vertex(p11)
			st.set_color(col); st.set_normal(n0); st.add_vertex(p00)
			st.set_color(col); st.set_normal(n1); st.add_vertex(p11)
			st.set_color(col); st.set_normal(n0); st.add_vertex(p01)

	var sock_mesh := st.commit()
	var sock_mat := StandardMaterial3D.new()
	sock_mat.vertex_color_use_as_albedo = true
	sock_mat.albedo_color = Color.WHITE
	sock_mat.roughness = 0.86
	sock_mat.metallic = 0.0
	sock_mat.metallic_specular = 0.16
	sock_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	sock_mesh.surface_set_material(0, sock_mat)

	var init_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, _windsock_anchors[0]),
		Transform3D(Basis.IDENTITY, _windsock_anchors[1]),
	]
	_windsock_mm = WorldBuilderUtils.create_multimesh(self, "WindsocksMultiMesh", sock_mesh, init_xforms, false, 680.0)
	_windsock_mm.extra_cull_margin = 2.0
	_windsock_mm.set_meta("no_batch", true)


func _sync_airfield_dynamic_systems(delta: float, force: bool) -> void:
	# 1. Hold-Short Stop Bar Lights (Red = Hold / Runway Busy / Storm Hold; Green = Runway Clear)
	if _stop_bar_mat != null:
		var red_flag := 1 if (_atc_controller != null and _atc_controller.get_hold_short_red()) else 0
		if force or red_flag != _last_stop_bar_red:
			_last_stop_bar_red = red_flag
			if red_flag == 1:
				_stop_bar_mat.albedo_color = Color(1.0, 0.16, 0.10)
				_stop_bar_mat.emission = Color(1.0, 0.14, 0.08)
				_stop_bar_mat.emission_energy_multiplier = 3.5
			else:
				_stop_bar_mat.albedo_color = Color(0.14, 0.98, 0.42)
				_stop_bar_mat.emission = Color(0.14, 0.98, 0.42)
				_stop_bar_mat.emission_energy_multiplier = 2.6

	# 2. Runway Edge & End Lights Brightness (auto bright at dusk/night/rain/storm OR Commander override!)
	var bright_bool := false
	if _atc_controller != null:
		bright_bool = _atc_controller.are_runway_lights_bright()
	else:
		bright_bool = GameState.night_factor > 0.25 or GameState.storm_factor > 0.35 or GameState.rain_factor > 0.35
	var bright_flag := 1 if bright_bool else 0
	if force or bright_flag != _last_rwy_lights_bright:
		_last_rwy_lights_bright = bright_flag
		if _rwy_edge_light_mat != null:
			_rwy_edge_light_mat.emission_energy_multiplier = 3.8 if bright_bool else 0.95
		if _rwy_end_light_mat != null:
			var m_val := 2.75 if bright_bool else 1.25
			_rwy_end_light_mat.albedo_color = Color(m_val, m_val, m_val)

	# 3. Dynamic PAPI-4 Approach Slope Lamps (default 2 White / 2 Red; tracks landing aircraft live!)
	if _papi_mm != null and _papi_mm.multimesh != null:
		var w09 := 2
		var w27 := 2
		if _atc_controller != null:
			if _atc_controller.has_landing_aircraft(9):
				var ap09 := _atc_controller.get_landing_aircraft_pos(9)
				if ap09.is_finite() and ap09.x < -124.0:
					var deg09 := rad_to_deg(atan2(maxf(ap09.y - 2.60, 0.0), maxf(-124.0 - ap09.x, 1.0)))
					w09 = _papi_whites_from_slope_deg(deg09)
			if _atc_controller.has_landing_aircraft(27):
				var ap27 := _atc_controller.get_landing_aircraft_pos(27)
				if ap27.is_finite() and ap27.x > 124.0:
					var deg27 := rad_to_deg(atan2(maxf(ap27.y - 2.60, 0.0), maxf(ap27.x - 124.0, 1.0)))
					w27 = _papi_whites_from_slope_deg(deg27)
		if force or w09 != _last_papi09_whites:
			_last_papi09_whites = w09
			_apply_papi_quad_colors(0, w09)
		if force or w27 != _last_papi27_whites:
			_last_papi27_whites = w27
			_apply_papi_quad_colors(4, w27)

	# 4. Animated Windsocks (zero-alloc downwind yaw from GameState.wind_dir_xz synced 1:1 with ATC + inflation from wind_speed_kmh)
	if _windsock_mm != null and _windsock_mm.multimesh != null and _windsock_anchors.size() >= 2:
		var ws := GameState.wind_strength
		var wd := GameState.wind_dir_xz
		if not wd.is_finite() or wd.length_squared() < 1e-6:
			wd = Vector2(-0.70710678, 0.70710678)
		else:
			wd = wd.normalized()
		# Local +Z maps to (sin(yaw), 0, cos(yaw)) under Y rotation, so atan2(wd.x, wd.y) streams tail strictly downwind.
		var downwind_yaw := atan2(wd.x, wd.y)
		if _atc_controller != null:
			var atc_from_rad := _atc_controller.get_wind_dir_rad()
			downwind_yaw = atan2(-sin(atc_from_rad), cos(atc_from_rad))
		var wind_kmh: float = _atc_controller.get_wind_kmh() if _atc_controller != null else GameState.wind_speed_kmh
		var inf := clampf(wind_kmh / 30.0, 0.08, 1.0)
		var base_droop := lerpf(1.02, 0.03, inf) # positive X rotation pitches local +Z downward!
		var rad_scale := lerpf(0.70, 1.08, inf)
		var len_scale := lerpf(0.84, 1.06, inf)
		var dt := clampf(delta, 0.0, 0.05)
		_windsock_phase = fposmod(_windsock_phase + dt * (2.6 + ws * 3.2), TAU * 100.0)
		var mm := _windsock_mm.multimesh
		var mm_origin: Vector3 = _windsock_mm.position
		for i in range(2):
			var phase := _windsock_phase + float(i) * 1.85
			var gust_yaw := sin(phase) * (0.05 + ws * 0.055)
			var gust_pitch := cos(phase * 1.35) * (0.03 + ws * 0.035)
			var b := Basis.from_euler(Vector3(base_droop + gust_pitch, downwind_yaw + gust_yaw, 0.0))
			b = b.scaled_local(Vector3(rad_scale, rad_scale, len_scale))
			mm.set_instance_transform(i, Transform3D(b, _windsock_anchors[i] - mm_origin))


func _papi_whites_from_slope_deg(slope_deg: float) -> int:
	if slope_deg >= 4.4:
		return 4
	if slope_deg >= 3.9:
		return 3
	if slope_deg >= 3.3:
		return 2
	if slope_deg >= 2.8:
		return 1
	return 0


func _apply_papi_quad_colors(base_idx: int, white_count: int) -> void:
	if _papi_mm == null or _papi_mm.multimesh == null:
		return
	var mm := _papi_mm.multimesh
	var c_red := Color(1.0, 0.12, 0.08)
	var c_white := Color(1.0, 0.98, 0.90)
	var red_count := 4 - clampi(white_count, 0, 4)
	for ui in range(4):
		# ICAO convention: inner lamps (ui < red_count) are Red; outer lamps are White!
		mm.set_instance_color(base_idx + ui, c_red if ui < red_count else c_white)


# ==============================================================================
# V5.0 WAVE 6 CENTRAL LANDMARKS HELPERS (Monument, Flagpole & 3-Story Command HQ)
# ==============================================================================

func _commit_batchable_st(st: SurfaceTool, mat: Material) -> ArrayMesh:
	st.generate_normals()
	var arrs := st.commit_to_arrays()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	if mat != null:
		am.surface_set_material(0, mat)
	am.set_meta("cpu_arrays", arrs)
	return am


func _add_tapered_frustum_box(
	parent: Node3D,
	y0: float,
	y1: float,
	hw0: float,
	hw1: float,
	mat: Material,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var b0 := Vector3(-hw0, y0,  hw0)
	var b1 := Vector3( hw0, y0,  hw0)
	var b2 := Vector3( hw0, y0, -hw0)
	var b3 := Vector3(-hw0, y0, -hw0)
	var t0 := Vector3(-hw1, y1,  hw1)
	var t1 := Vector3( hw1, y1,  hw1)
	var t2 := Vector3( hw1, y1, -hw1)
	var t3 := Vector3(-hw1, y1, -hw1)

	var h := maxf(y1 - y0, 0.1)
	var u_max := hw0 * 2.0 * 0.5
	var v_max := h * 0.5

	WorldBuilderUtils._st_add_quad_outward(st, t0, t1, b1, b0, Vector3(0.0, 0.0,  1.0), Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
	WorldBuilderUtils._st_add_quad_outward(st, t2, t3, b3, b2, Vector3(0.0, 0.0, -1.0), Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
	WorldBuilderUtils._st_add_quad_outward(st, t1, t2, b2, b1, Vector3( 1.0, 0.0, 0.0), Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
	WorldBuilderUtils._st_add_quad_outward(st, t3, t0, b0, b3, Vector3(-1.0, 0.0, 0.0), Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
	WorldBuilderUtils._st_add_quad_outward(st, t3, t2, t1, t0, Vector3(0.0,  1.0, 0.0))
	WorldBuilderUtils._st_add_quad_outward(st, b0, b1, b2, b3, Vector3(0.0, -1.0, 0.0))

	var mi := MeshInstance3D.new()
	mi.mesh = _commit_batchable_st(st, mat)
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mi)
	return mi


func _add_plaza_star_relief(
	parent: Node3D,
	pos: Vector3,
	outer_r: float,
	m_granite: Material,
	m_red: Material,
	m_gold: Material
) -> void:
	var holder := Node3D.new()
	holder.position = pos
	parent.add_child(holder)
	# Embedded circular granite apron frame + crimson inlay disc + 3D raised brass-gold 5-pointed star!
	WorldBuilderUtils.add_cylinder(holder, Vector3(0.0, 0.008, 0.0), outer_r, outer_r * 1.03, 0.016, m_granite, false, false, 24)
	WorldBuilderUtils.add_cylinder(holder, Vector3(0.0, 0.016, 0.0), outer_r * 0.88, outer_r * 0.88, 0.012, m_gold, false, false, 24)
	WorldBuilderUtils.add_cylinder(holder, Vector3(0.0, 0.022, 0.0), outer_r * 0.82, outer_r * 0.82, 0.012, m_red, false, false, 24)

	# 3D sculpted raised 5-pointed golden star relief (batchable ArrayMesh, cast_shadow = OFF!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r_tip := outer_r * 0.74
	var r_in := outer_r * 0.29
	var y_base := 0.028
	var y_peak := 0.068
	var c_peak := Vector3(0.0, y_peak, 0.0)
	var pts: Array[Vector3] = []
	for i: int in range(10):
		# Point 0 points North (-Z) toward Sovereignty Monument
		var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
		var r := r_tip if (i % 2 == 0) else r_in
		pts.append(Vector3(cos(ang) * r, y_base, sin(ang) * r))
	for i: int in range(10):
		var a := pts[i]
		var b := pts[(i + 1) % 10]
		WorldBuilderUtils._st_add_tri_outward(st, c_peak, a, b, Vector3(0.0, 1.0, 0.0))
	var star_mi := MeshInstance3D.new()
	star_mi.mesh = _commit_batchable_st(st, m_gold)
	star_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(star_mi)


func _add_monument_corner_planter(
	parent: Node3D,
	pos: Vector3,
	m_red: Material,
	m_gold: Material,
	m_soil: Material,
	m_bush: Material
) -> void:
	var pl := Node3D.new()
	pl.position = pos
	parent.add_child(pl)
	WorldBuilderUtils.add_box(pl, Vector3(0.0, 0.18, 0.0), Vector3(0.82, 0.36, 0.82), m_red, false, false)
	WorldBuilderUtils.add_box(pl, Vector3(0.0, 0.38, 0.0), Vector3(0.90, 0.06, 0.90), m_gold, false, false)
	WorldBuilderUtils.add_box(pl, Vector3(0.0, 0.04, 0.0), Vector3(0.88, 0.06, 0.88), m_gold, false, false)
	WorldBuilderUtils.add_box(pl, Vector3(0.0, 0.385, 0.0), Vector3(0.74, 0.04, 0.74), m_soil, false, false)
	# Neat manicured green ornamental shrub + crimson/gold floral buds (cast_shadow = OFF)
	var bush_mi := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.36
	bsm.height = 0.44
	bsm.radial_segments = 10
	bsm.rings = 6
	bsm.material = m_bush
	bush_mi.mesh = bsm
	bush_mi.position = Vector3(0.0, 0.56, 0.0)
	bush_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pl.add_child(bush_mi)
	for fi: int in range(4):
		var a := float(fi) * (PI * 0.5) + 0.4
		WorldBuilderUtils.add_box(pl, Vector3(cos(a) * 0.22, 0.74, sin(a) * 0.22), Vector3(0.09, 0.08, 0.09), m_red if (fi % 2 == 0) else m_gold, false, false)


func _add_flagpole_balustrade_run(
	parent: Node3D,
	p_start: Vector3,
	p_end: Vector3,
	baluster_count: int,
	m_white: Material,
	m_granite: Material,
	m_gold: Material
) -> void:
	var diff := p_end - p_start
	var run_len := diff.length()
	if run_len < 0.2:
		return
	var rail_h := 0.84
	# Bottom granite curb + white top rail + subtle gold cap accent
	WorldBuilderUtils._add_beam_between(parent, p_start + Vector3(0.0, 0.09, 0.0), p_end + Vector3(0.0, 0.09, 0.0), 0.22, 0.18, m_granite, false)
	WorldBuilderUtils._add_beam_between(parent, p_start + Vector3(0.0, rail_h, 0.0), p_end + Vector3(0.0, rail_h, 0.0), 0.18, 0.10, m_white, false)
	WorldBuilderUtils._add_beam_between(parent, p_start + Vector3(0.0, rail_h + 0.06, 0.0), p_end + Vector3(0.0, rail_h + 0.06, 0.0), 0.12, 0.03, m_gold, false)
	# End stone piers with gold caps
	for ep: Vector3 in [p_start, p_end]:
		WorldBuilderUtils.add_box(parent, ep + Vector3(0.0, rail_h * 0.52, 0.0), Vector3(0.32, rail_h + 0.08, 0.32), m_granite, false, false)
		WorldBuilderUtils.add_box(parent, ep + Vector3(0.0, rail_h + 0.11, 0.0), Vector3(0.36, 0.06, 0.36), m_gold, false, false)
	# Vertical white balusters along the span
	var count := maxi(baluster_count, 2)
	for i: int in range(1, count):
		var u := float(i) / float(count)
		var bp := p_start.lerp(p_end, u)
		WorldBuilderUtils.add_cylinder(parent, bp + Vector3(0.0, rail_h * 0.5, 0.0), 0.055, 0.070, rail_h - 0.16, m_white, false, false, 8)


func _add_navy_anchor_star_relief(parent: Node3D, pos: Vector3, m_red: Material, m_gold: Material) -> void:
	var em := Node3D.new()
	em.position = pos
	parent.add_child(em)
	# Crimson-gold rectangular relief tablet facing +Z on South pedestal face
	WorldBuilderUtils.add_box(em, Vector3(0.0, 0.0, 0.015), Vector3(1.12, 0.92, 0.03), m_gold, false, false)
	WorldBuilderUtils.add_box(em, Vector3(0.0, 0.0, 0.032), Vector3(1.00, 0.80, 0.02), m_red, false, false)
	# Sculpted brass-gold Vietnam People's Navy Anchor (shank, ring, stock, curved fluke arms & arrow tips)
	WorldBuilderUtils.add_box(em, Vector3(0.0, -0.02, 0.052), Vector3(0.07, 0.58, 0.03), m_gold, false, false)
	WorldBuilderUtils.add_box(em, Vector3(0.0,  0.14, 0.052), Vector3(0.38, 0.055, 0.03), m_gold, false, false)
	WorldBuilderUtils.add_cylinder(em, Vector3(0.0, 0.28, 0.052), 0.065, 0.065, 0.03, m_gold, false, false, 10).rotation.x = PI * 0.5
	# Lower anchor crown & curved left/right fluke arms
	WorldBuilderUtils._add_beam_between(em, Vector3(-0.28, -0.14, 0.052), Vector3(0.0, -0.31, 0.052), 0.055, 0.03, m_gold, false)
	WorldBuilderUtils._add_beam_between(em, Vector3( 0.28, -0.14, 0.052), Vector3(0.0, -0.31, 0.052), 0.055, 0.03, m_gold, false)
	WorldBuilderUtils.add_box(em, Vector3(-0.30, -0.12, 0.052), Vector3(0.10, 0.10, 0.035), m_gold, false, false).rotation.z = 0.65
	WorldBuilderUtils.add_box(em, Vector3( 0.30, -0.12, 0.052), Vector3(0.10, 0.10, 0.035), m_gold, false, false).rotation.z = -0.65
	# Gleaming golden 5-pointed star crowning the anchor center
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var center_p := Vector3(0.0, 0.01, 0.092)
	var s_pts: Array[Vector3] = []
	for i: int in range(10):
		var ang := PI * 0.5 + float(i) * (TAU / 10.0)
		var r := 0.18 if (i % 2 == 0) else 0.072
		s_pts.append(Vector3(cos(ang) * r, 0.01 + sin(ang) * r, 0.068))
	for i: int in range(10):
		WorldBuilderUtils._st_add_tri_outward(st, center_p, s_pts[i], s_pts[(i + 1) % 10], Vector3(0.0, 0.0, 1.0))
	var s_mi := MeshInstance3D.new()
	s_mi.mesh = _commit_batchable_st(st, m_gold)
	s_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	em.add_child(s_mi)


func _add_hq_lattice_comms_mast(
	parent: Node3D,
	base_pos: Vector3,
	m_steel: Material,
	m_white: Material,
	m_inox: Material,
	m_beacon_red: Material
) -> void:
	var mast := Node3D.new()
	mast.position = base_pos
	parent.add_child(mast)
	var h := 8.20
	var hw_b := 0.72
	var hw_t := 0.24
	# 4 tapered corner steel legs
	var leg_b: Array[Vector3] = [
		Vector3(-hw_b, 0.0, -hw_b), Vector3( hw_b, 0.0, -hw_b),
		Vector3( hw_b, 0.0,  hw_b), Vector3(-hw_b, 0.0,  hw_b),
	]
	var leg_t: Array[Vector3] = [
		Vector3(-hw_t, h, -hw_t), Vector3( hw_t, h, -hw_t),
		Vector3( hw_t, h,  hw_t), Vector3(-hw_t, h,  hw_t),
	]
	for li: int in range(4):
		WorldBuilderUtils._add_beam_between(mast, leg_b[li], leg_t[li], 0.09, 0.09, m_steel, false)
	# 4 tiers of horizontal struts & diagonal X-braces
	var tiers := 4
	for ti: int in range(tiers):
		var u0 := float(ti) / float(tiers)
		var u1 := float(ti + 1) / float(tiers)
		for si: int in range(4):
			var sn := (si + 1) % 4
			var a0 := leg_b[si].lerp(leg_t[si], u0)
			var b0 := leg_b[sn].lerp(leg_t[sn], u0)
			var a1 := leg_b[si].lerp(leg_t[si], u1)
			var b1 := leg_b[sn].lerp(leg_t[sn], u1)
			WorldBuilderUtils._add_beam_between(mast, a1, b1, 0.055, 0.055, m_steel, false)
			WorldBuilderUtils._add_beam_between(mast, a0, b1, 0.042, 0.042, m_steel, false)
	# Strategic microwave relay drum dish facing South-East (toward DK1/15) + twin VHF/UHF crossbars & whips
	var dish_drum := WorldBuilderUtils.add_cylinder(mast, Vector3(0.45, 5.85, 0.45), 0.62, 0.62, 0.22, m_white, false, false, 14)
	dish_drum.rotation = Vector3(PI * 0.5, 0.55, 0.0)
	WorldBuilderUtils.add_box(mast, Vector3(0.0, 7.65, 0.0), Vector3(2.8, 0.08, 0.08), m_inox, false, false)
	WorldBuilderUtils.add_cylinder(mast, Vector3(-1.32, 8.65, 0.0), 0.022, 0.036, 2.2, m_inox, false, false, 6)
	WorldBuilderUtils.add_cylinder(mast, Vector3( 1.32, 8.65, 0.0), 0.022, 0.036, 2.2, m_inox, false, false, 6)
	WorldBuilderUtils.add_cylinder(mast, Vector3(0.0, 9.10, 0.0), 0.030, 0.055, 1.9, m_inox, false, false, 8)
	# Emissive red aviation obstruction beacon at tip (0 dynamic lights!)
	var bcn := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 0.14
	bsm.height = 0.28
	bsm.radial_segments = 8
	bsm.rings = 5
	bsm.material = m_beacon_red
	bcn.mesh = bsm
	bcn.position = Vector3(0.0, 10.12, 0.0)
	bcn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mast.add_child(bcn)


# ==============================================================================
# V6.0 WAVE 4: COMMAND HQ COURTYARD FENCE, GRAND GATE, GUARDHOUSES & WALKWAYS
# ==============================================================================

func _build_command_hq_courtyard_and_gate(
	hq: Node3D,
	m_granite: Material,
	m_white: Material,
	m_cream: Material,
	m_red: Material,
	m_gold: Material,
	m_roof: Material,
	m_soil: Material,
	m_bush: Material,
	hq_sign_mat: StandardMaterial3D
) -> void:
	# Audited clear perimeter rectangle around CommandHQ (world center 0, 2.52, -218):
	# World x in [-20.8 .. +20.8], z in [-228.8 .. -200.4] -> local x in [-20.8 .. +20.8], z in [-10.8 .. +17.6]
	# Grand Main Gate at world (0.0, 2.52, -200.4) -> local (0.0, 0.0, +17.6), clear 9.0m opening x in [-4.5 .. +4.5]!
	var cy_root := Node3D.new()
	cy_root.name = "CommandHQCourtyardAndGate"
	hq.add_child(cy_root)

	# Matte PBR dark naval-green military iron railing material (0 outdoor dynamic lights!)
	var m_fence_iron := StandardMaterial3D.new()
	m_fence_iron.albedo_color = Color(0.11, 0.24, 0.18)
	m_fence_iron.roughness = 0.76
	m_fence_iron.metallic = 0.22
	m_fence_iron.metallic_specular = 0.20

	# Transparent guardhouse window glass (no_batch -> preserves exact alpha transparency after island batching!)
	var m_gh_glass := StandardMaterial3D.new()
	m_gh_glass.albedo_color = Color(0.62, 0.84, 0.92, 0.26)
	m_gh_glass.roughness = 0.10
	m_gh_glass.metallic = 0.12
	m_gh_glass.metallic_specular = 0.24
	m_gh_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_gh_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_gh_glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var x_min := -20.8
	var x_max :=  20.8
	var z_north := -10.8
	var z_south :=  17.6
	var gate_pillar_x := 4.85
	var gate_pillar_hw := 0.35 # Inner face strictly at +/-4.50 -> exact 9.0m clear opening!
	var plinth_h := 0.75
	var total_h := 2.40 # Plinth 0.75m + iron railing 1.65m -> top Y = 2.52 + 2.40 = 4.92m!

	# ------------------------------------------------------------------
	# 1. PERIMETER COURTYARD FENCE (Granite Plinth 0.75m + Iron Railing 1.65m + Night-Glowing Post Globes)
	# ------------------------------------------------------------------
	var fence_segments: Array[Array] = [
		[Vector2(x_min, z_north), Vector2(x_max, z_north), 8], # North wall (41.6m)
		[Vector2(x_min, z_north), Vector2(x_min, z_south), 6], # West wall (28.4m)
		[Vector2(x_max, z_north), Vector2(x_max, z_south), 6], # East wall (28.4m)
		[Vector2(x_min, z_south), Vector2(-(gate_pillar_x + gate_pillar_hw), z_south), 3], # South-West wing (15.6m)
		[Vector2(gate_pillar_x + gate_pillar_hw, z_south), Vector2(x_max, z_south), 3],    # South-East wing (15.6m)
	]

	var picket_xforms: Array[Transform3D] = []
	var post_positions: Array[Vector2] = []

	for seg: Array in fence_segments:
		var a: Vector2 = seg[0]
		var b: Vector2 = seg[1]
		var bays: int = int(seg[2])
		var diff := b - a
		var seg_len := diff.length()
		var mid := (a + b) * 0.5
		var yaw := atan2(diff.x, diff.y)
		var basis := Basis(Vector3.UP, yaw)

		# Solid perimeter collider along segment (NEVER intruding into 9.0m gate opening!)
		var col_body := StaticBody3D.new()
		col_body.name = "HQFenceCollider"
		col_body.collision_layer = 1
		col_body.collision_mask = 0
		col_body.position = Vector3(mid.x, total_h * 0.5, mid.y)
		col_body.rotation.y = yaw
		var col_shape := CollisionShape3D.new()
		var box_sh := BoxShape3D.new()
		box_sh.size = Vector3(0.40, total_h, seg_len)
		col_shape.shape = box_sh
		col_body.add_child(col_shape)
		cy_root.add_child(col_body)

		# Granite plinth base wall (height = 0.75m) + crisp white stone coping ledge
		var plinth_mi := WorldBuilderUtils.add_box(cy_root, Vector3(mid.x, plinth_h * 0.5, mid.y), Vector3(0.34, plinth_h, seg_len), m_granite, false, true)
		plinth_mi.rotation.y = yaw
		var cope_mi := WorldBuilderUtils.add_box(cy_root, Vector3(mid.x, plinth_h + 0.03, mid.y), Vector3(0.40, 0.06, seg_len), m_white, false, false)
		cope_mi.rotation.y = yaw

		# Horizontal dark naval-green & white military iron railing bars (y = 0.75 .. 2.40m)
		for rail_y: float in [0.92, 2.04, 2.34]:
			var rmat: Material = m_white if is_equal_approx(rail_y, 2.04) else m_fence_iron
			var rail_mi := WorldBuilderUtils.add_box(cy_root, Vector3(mid.x, rail_y, mid.y), Vector3(0.06, 0.06, seg_len), rmat, false, false)
			rail_mi.rotation.y = yaw

		# Vertical iron pickets batched via MultiMeshInstance3D (1 Draw Call, cast_shadow = OFF!)
		var n_pickets := maxi(4, int(floor(seg_len / 0.34)))
		for ki: int in range(1, n_pickets):
			var u := float(ki) / float(n_pickets)
			var pt := a.lerp(b, u)
			picket_xforms.append(Transform3D(basis, Vector3(pt.x, plinth_h + 0.825, pt.y)))

		# Fence post locations along bays (deduplicated at corners)
		for bi: int in range(bays + 1):
			var u := float(bi) / float(bays)
			var pt := a.lerp(b, u)
			# Skip posts right adjacent to the monumental gate pillars
			if is_equal_approx(pt.y, z_south) and absf(pt.x) < gate_pillar_x + 1.0:
				continue
			var dup := false
			for ex_p: Vector2 in post_positions:
				if ex_p.distance_squared_to(pt) < 0.25:
					dup = true
					break
			if not dup:
				post_positions.append(pt)

	# 1 MultiMesh draw call for all vertical iron fence pickets!
	var picket_mesh := BoxMesh.new()
	picket_mesh.size = Vector3(0.035, 1.65, 0.035)
	picket_mesh.material = m_fence_iron
	WorldBuilderUtils.create_multimesh(cy_root, "HQFenceIronPicketsMM", picket_mesh, picket_xforms, false, 220.0)

	# Masonry Fence Posts with Emissive Night-Glowing Globes (0 dynamic lights!)
	for pp: Vector2 in post_positions:
		WorldBuilderUtils.add_box(cy_root, Vector3(pp.x, 0.40, pp.y), Vector3(0.50, 0.80, 0.50), m_granite, false, false)
		WorldBuilderUtils.add_box(cy_root, Vector3(pp.x, 1.60, pp.y), Vector3(0.42, 1.64, 0.42), m_white, false, false)
		WorldBuilderUtils.add_box(cy_root, Vector3(pp.x, 2.44, pp.y), Vector3(0.50, 0.08, 0.50), m_gold, false, false)
		WorldBuilderUtils.add_cylinder(cy_root, Vector3(pp.x, 2.54, pp.y), 0.06, 0.09, 0.12, m_fence_iron, false, false, 8)
		var globe_mi := MeshInstance3D.new()
		var gsm := SphereMesh.new()
		gsm.radius = 0.145
		gsm.height = 0.29
		gsm.radial_segments = 10
		gsm.rings = 6
		gsm.material = _night_uplight_mat
		globe_mi.mesh = gsm
		globe_mi.position = Vector3(pp.x, 2.72, pp.y)
		globe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cy_root.add_child(globe_mi)

	# ------------------------------------------------------------------
	# 2. GRAND MAIN GATE AT (0.0, 2.52, -200.4) -> LOCAL (0.0, 0.0, +17.6)
	#    Clear 9.0m Opening (x in [-4.50 .. +4.50]), Monumental Stone Pillars at x = +/-4.85,
	#    Ceremonial Arch up to height 5.20m + Procedural Signboard "SO CHI HUY QUAN DAO TRUONG SA"
	# ------------------------------------------------------------------
	var gate_root := Node3D.new()
	gate_root.name = "CommandHQMainGate"
	gate_root.position = Vector3(0.0, 0.0, z_south)
	cy_root.add_child(gate_root)

	for side: float in [-1.0, 1.0]:
		var px := side * gate_pillar_x # +/-4.85
		# Monumental square stone gate pillar (0.70m wide -> inner face strictly at +/-4.50 -> 9.0m clear!)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 0.42, 0.0), Vector3(0.70, 0.84, 0.78), m_granite, true, true, "HQGatePillarBase")
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 2.52, 0.0), Vector3(0.68, 3.36, 0.72), m_white, true, true, "HQGatePillarShaft")
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 4.24, 0.0), Vector3(0.78, 0.16, 0.84), m_red, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 4.38, 0.0), Vector3(0.84, 0.12, 0.90), m_gold, false, false)
		# Ceremonial lantern urn & emissive globe crowning gate pillar cleanly atop arch roof cap (Y = 5.25m, 0 dynamic lights!)
		WorldBuilderUtils.add_box(gate_root, Vector3(px, 5.43, 0.0), Vector3(0.56, 0.36, 0.56), m_white, false, false)
		WorldBuilderUtils.add_cylinder(gate_root, Vector3(px, 5.67, 0.0), 0.09, 0.13, 0.12, m_fence_iron, false, false, 8)
		var g_orb := MeshInstance3D.new()
		var g_sm := SphereMesh.new()
		g_sm.radius = 0.21
		g_sm.height = 0.42
		g_sm.radial_segments = 10
		g_sm.rings = 6
		g_sm.material = _night_uplight_mat
		g_orb.mesh = g_sm
		g_orb.position = Vector3(px, 5.92, 0.0)
		g_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate_root.add_child(g_orb)

		# Gold Star / National Emblem Medallion on South outward face of each monumental pillar
		var med_g := WorldBuilderUtils.add_cylinder(gate_root, Vector3(px, 2.58, 0.39), 0.30, 0.31, 0.05, m_gold, false, false, 14)
		med_g.rotation.x = PI * 0.5
		var med_r := WorldBuilderUtils.add_cylinder(gate_root, Vector3(px, 2.58, 0.42), 0.25, 0.25, 0.025, m_red, false, false, 14)
		med_r.rotation.x = PI * 0.5
		WorldBuilderUtils.add_sign_panel(gate_root, Vector3(px, 2.58, 0.445), Vector2(0.46, 0.46), "national_emblem.png", 0.0, true)

		# Wrought-Iron Gate Leaf Swung Wide Open to the side (NO collider blocking 9.0m entrance or patrol!)
		# Hinged at x = side * 4.58, z = -0.35 (world -200.75), swinging North-inward to local z = -3.15 (world -203.55)
		var leaf := Node3D.new()
		leaf.name = "GateLeafOpen_%s" % ("West" if side < 0.0 else "East")
		leaf.position = Vector3(side * 4.58, 0.0, -0.35)
		leaf.rotation.y = -side * 0.06 # Angled cleanly outward away from 9.0m gate opening (strictly outside [-4.50..+4.50]!)
		gate_root.add_child(leaf)
		var leaf_len := 2.75
		var leaf_h := 2.08
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 0.22, -leaf_len * 0.5), Vector3(0.06, 0.08, leaf_len), m_fence_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h, -leaf_len * 0.5), Vector3(0.06, 0.08, leaf_len), m_fence_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.15, -leaf_len * 0.5), Vector3(0.05, 0.06, leaf_len), m_gold, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.11, -0.04), Vector3(0.07, leaf_h, 0.07), m_fence_iron, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.11, -leaf_len + 0.04), Vector3(0.07, leaf_h, 0.07), m_fence_iron, false, false)
		for li: int in range(1, 9):
			var lz := -float(li) * (leaf_len / 9.0)
			WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h * 0.5 + 0.11, lz), Vector3(0.032, leaf_h - 0.08, 0.032), m_fence_iron, false, false)
			WorldBuilderUtils.add_box(leaf, Vector3(0.0, leaf_h + 0.10, lz), Vector3(0.045, 0.12, 0.045), m_gold, false, false)
		# Golden center star crest on each wrought-iron gate leaf
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.15, -leaf_len * 0.5), Vector3(0.08, 0.34, 0.34), m_red, false, false)
		WorldBuilderUtils.add_box(leaf, Vector3(0.0, 1.15, -leaf_len * 0.5), Vector3(0.09, 0.20, 0.20), m_gold, false, false)

	# 2 Ceremonial Red-Yellow Guard Podiums IN FRONT OF (outside) HQ Gate at world (+/-5.40, 2.52, -199.30)
	# Relative to gate_root (world 0, 2.52, -200.4): local (+/-5.40, 0.0, +1.10), solid top Y = 2.58m, CPU batched (+0 DC!)
	for side_p: float in [-1.0, 1.0]:
		var pod_x := side_p * 5.40
		var pod_z := 1.10
		WorldBuilderUtils.add_box(gate_root, Vector3(pod_x, 0.030, pod_z), Vector3(0.88, 0.06, 0.88), m_red, true, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(pod_x, 0.062, pod_z - 0.39), Vector3(0.84, 0.008, 0.06), m_gold, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(pod_x, 0.062, pod_z + 0.39), Vector3(0.84, 0.008, 0.06), m_gold, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(pod_x - 0.39, 0.062, pod_z), Vector3(0.06, 0.008, 0.72), m_gold, false, false)
		WorldBuilderUtils.add_box(gate_root, Vector3(pod_x + 0.39, 0.062, pod_z), Vector3(0.06, 0.008, 0.72), m_gold, false, false)

	# Ceremonial Gate Arch Beam spanning across both pillars (clear headroom 4.02m, peak height 5.20m!)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 4.54, 0.0), Vector3(10.50, 1.04, 0.72), m_white, false, true)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 4.00, 0.0), Vector3(10.66, 0.08, 0.80), m_gold, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 5.08, 0.0), Vector3(10.76, 0.10, 0.84), m_gold, false, false)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 5.18, 0.0), Vector3(10.90, 0.14, 0.96), m_roof, false, false)
	# Subtle night-glowing strip under the arch cornice (emissive only, 0 dynamic lights!)
	WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 3.95, 0.0), Vector3(8.60, 0.04, 0.16), _night_uplight_mat, false, false)

	# Crisp Procedural Texture Signboard "SO CHI HUY QUAN DAO TRUONG SA" on South & North arch faces
	for face_s: float in [1.0, -1.0]:
		WorldBuilderUtils.add_box(gate_root, Vector3(0.0, 4.54, face_s * 0.375), Vector3(8.38, 1.00, 0.05), m_gold, false, false)
		var gsign_qm := QuadMesh.new()
		gsign_qm.size = Vector2(8.22, 0.88)
		gsign_qm.material = hq_sign_mat
		var gsign_mi := MeshInstance3D.new()
		gsign_mi.name = "HQGateSignboard_%s" % ("South" if face_s > 0.0 else "North")
		gsign_mi.mesh = gsign_qm
		gsign_mi.position = Vector3(0.0, 4.54, face_s * 0.415)
		gsign_mi.rotation.y = 0.0 if face_s > 0.0 else PI
		gsign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate_root.add_child(gsign_mi)

	# ------------------------------------------------------------------
	# 3. TWO CEREMONIAL GUARDHOUSES (2.0m x 2.0m) AT WORLD (+/-7.0, 2.52, -201.8) -> LOCAL (+/-7.0, 0.0, +16.2)
	# ------------------------------------------------------------------
	var st_gh_glass := SurfaceTool.new()
	st_gh_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	for side: float in [-1.0, 1.0]:
		var gh_pos := Vector3(side * 7.0, 0.0, 16.2)
		var gh := Node3D.new()
		gh.name = "HQGuardhouse_%s" % ("West" if side < 0.0 else "East")
		gh.position = gh_pos
		cy_root.add_child(gh)

		# Solid booth core collider (1.90m x 2.45m x 1.90m -> keeps sentries at +/-5.6 completely clear!)
		var gh_body := StaticBody3D.new()
		gh_body.collision_layer = 1
		gh_body.collision_mask = 0
		gh_body.position = Vector3(0.0, 1.225, 0.0)
		var gh_col := CollisionShape3D.new()
		var gh_sh := BoxShape3D.new()
		gh_sh.size = Vector3(1.90, 2.45, 1.90)
		gh_col.shape = gh_sh
		gh_body.add_child(gh_col)
		gh.add_child(gh_body)

		# Granite base plinth + lower cream masonry waist wall (2.0m x 2.0m)
		WorldBuilderUtils.add_box(gh, Vector3(0.0, 0.07, 0.0), Vector3(2.12, 0.14, 2.12), m_granite, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(0.0, 0.58, 0.0), Vector3(2.00, 0.96, 2.00), m_cream, false, true)
		WorldBuilderUtils.add_box(gh, Vector3(0.0, 1.08, 0.0), Vector3(2.08, 0.07, 2.08), m_white, false, false)

		# 4 White corner structural posts + upper window header cornice
		for cx: float in [-0.92, 0.92]:
			for cz: float in [-0.92, 0.92]:
				WorldBuilderUtils.add_box(gh, Vector3(cx, 1.24, cz), Vector3(0.16, 2.24, 0.16), m_white, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(0.0, 2.30, 0.0), Vector3(2.12, 0.20, 2.12), m_white, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(0.0, 2.22, 0.0), Vector3(2.16, 0.05, 2.16), m_red, false, false)

		# Transparent glass windows on all 4 upper faces merged into 1 Draw Call (no_batch -> preserves exact alpha!)
		var gw := 0.83
		var gh_y0 := 1.12
		var gh_y1 := 2.18
		var g_off := 0.95
		# South (+Z), North (-Z), East (+X), West (-X)
		WorldBuilderUtils._st_add_quad_outward(st_gh_glass, gh_pos + Vector3(-gw, gh_y1,  g_off), gh_pos + Vector3( gw, gh_y1,  g_off), gh_pos + Vector3( gw, gh_y0,  g_off), gh_pos + Vector3(-gw, gh_y0,  g_off), Vector3(0.0, 0.0,  1.0))
		WorldBuilderUtils._st_add_quad_outward(st_gh_glass, gh_pos + Vector3( gw, gh_y1, -g_off), gh_pos + Vector3(-gw, gh_y1, -g_off), gh_pos + Vector3(-gw, gh_y0, -g_off), gh_pos + Vector3( gw, gh_y0, -g_off), Vector3(0.0, 0.0, -1.0))
		WorldBuilderUtils._st_add_quad_outward(st_gh_glass, gh_pos + Vector3( g_off, gh_y1,  gw), gh_pos + Vector3( g_off, gh_y1, -gw), gh_pos + Vector3( g_off, gh_y0, -gw), gh_pos + Vector3( g_off, gh_y0,  gw), Vector3( 1.0, 0.0, 0.0))
		WorldBuilderUtils._st_add_quad_outward(st_gh_glass, gh_pos + Vector3(-g_off, gh_y1, -gw), gh_pos + Vector3(-g_off, gh_y1,  gw), gh_pos + Vector3(-g_off, gh_y0,  gw), gh_pos + Vector3(-g_off, gh_y0, -gw), Vector3(-1.0, 0.0, 0.0))

		# Interior guard desk & subtle emissive ceiling strip (visible through glass, 0 dynamic lights!)
		WorldBuilderUtils.add_box(gh, Vector3(0.0, 0.92, 0.45), Vector3(1.50, 0.08, 0.52), m_granite, false, false)
		WorldBuilderUtils.add_box(gh, Vector3(0.0, 2.16, 0.0), Vector3(0.85, 0.04, 0.24), _night_uplight_mat, false, false)

		# Red-Tiled Hip Roof + Golden Finial
		WorldBuilderUtils.add_hip_roof(gh, Vector3(0.0, 2.40, 0.0), 2.12, 2.12, 0.78, m_roof, 0.34, false)
		WorldBuilderUtils.add_cylinder(gh, Vector3(0.0, 3.24, 0.0), 0.04, 0.12, 0.22, m_gold, false, false, 8)

		# Raised Red-and-White Striped Security Barrier Arm mounted beside inner front corner (raised +76 deg upward -> 0 obstruction!)
		var bar_ped := Node3D.new()
		bar_ped.position = Vector3(-side * 1.18, 0.0, 0.92) # World x = +/-5.82, z = -200.88 (outside 9.0m opening!)
		gh.add_child(bar_ped)
		WorldBuilderUtils.add_box(bar_ped, Vector3(0.0, 0.48, 0.0), Vector3(0.32, 0.96, 0.32), m_red, false, false)
		WorldBuilderUtils.add_box(bar_ped, Vector3(0.0, 0.98, 0.0), Vector3(0.36, 0.08, 0.36), m_white, false, false)
		var bar_arm := Node3D.new()
		bar_arm.position = Vector3(0.0, 0.84, 0.0)
		bar_arm.rotation.z = -side * deg_to_rad(76.0) # Right-hand rule: +76 deg lifts +X arm up, -76 deg lifts -X arm up!
		bar_ped.add_child(bar_arm)
		for bi: int in range(6):
			var bmat: Material = m_red if (bi % 2 == 0) else m_white
			var bx := -side * (0.30 + float(bi) * 0.52)
			WorldBuilderUtils.add_box(bar_arm, Vector3(bx, 0.0, 0.0), Vector3(0.50, 0.09, 0.06), bmat, false, false)

	st_gh_glass.generate_normals()
	var gh_glass_mesh := st_gh_glass.commit()
	gh_glass_mesh.surface_set_material(0, m_gh_glass)
	var gh_glass_mi := MeshInstance3D.new()
	gh_glass_mi.name = "HQGuardhousesGlassMerged"
	gh_glass_mi.set_meta("no_batch", true)
	gh_glass_mi.mesh = gh_glass_mesh
	gh_glass_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gh_glass_mi.visibility_range_end = 140.0
	cy_root.add_child(gh_glass_mi)

	# ------------------------------------------------------------------
	# 4. TWO ORNAMENTAL FLOWERBEDS + PAVED STONE WALKWAYS TO BOTH ENTRANCES
	#    Flowerbeds at local (+/-9.6, 0.0, +8.4) -> well clear of Portico, Doors & Patrol Loop!
	# ------------------------------------------------------------------
	for side: float in [-1.0, 1.0]:
		var fb := Node3D.new()
		fb.name = "HQFlowerbed_%s" % ("West" if side < 0.0 else "East")
		fb.position = Vector3(side * 9.6, 0.0, 8.4)
		cy_root.add_child(fb)
		WorldBuilderUtils.add_box(fb, Vector3(0.0, 0.21, 0.0), Vector3(3.20, 0.42, 1.40), m_granite, true, false)
		WorldBuilderUtils.add_box(fb, Vector3(0.0, 0.44, 0.0), Vector3(3.32, 0.06, 1.52), m_white, false, false)
		WorldBuilderUtils.add_box(fb, Vector3(0.0, 0.43, 0.0), Vector3(2.94, 0.05, 1.14), m_soil, false, false)
		for si: int in range(3):
			var sx := -0.95 + float(si) * 0.95
			var bush_mi := MeshInstance3D.new()
			var bsm := SphereMesh.new()
			bsm.radius = 0.42
			bsm.height = 0.56
			bsm.radial_segments = 10
			bsm.rings = 6
			bsm.material = m_bush
			bush_mi.mesh = bsm
			bush_mi.position = Vector3(sx, 0.64, 0.0)
			bush_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fb.add_child(bush_mi)
			for fi: int in range(4):
				var a := float(fi) * (PI * 0.5) + float(si) * 0.4
				WorldBuilderUtils.add_box(fb, Vector3(sx + cos(a) * 0.26, 0.86, sin(a) * 0.24), Vector3(0.11, 0.09, 0.11), m_red if (fi % 2 == 0) else m_gold, false, false)

	# Paved Stone Walkways from Main Gate (local z=+17.6) -> hq_command portico (0, +10.4) & commander_office (+14.0, +9.0)!
	# Kept at local y = 0.008 (top 0.016) cleanly above Plaza (0.0) and strictly below CW1 crosswalk stripes (+0.019..0.031)!
	WorldBuilderUtils.add_box(cy_root, Vector3(0.0, 0.007, 14.1), Vector3(5.40, 0.014, 7.40), m_granite, false, false)
	for edge_x: float in [-2.82, 2.82]:
		WorldBuilderUtils.add_box(cy_root, Vector3(edge_x, 0.010, 14.1), Vector3(0.24, 0.018, 7.40), m_white, false, false)
	# East & West paved courtyard connecting arms leading cleanly to commander_office (+14, +9.0) & West wing (-14, +9.0)
	for side: float in [-1.0, 1.0]:
		WorldBuilderUtils.add_box(cy_root, Vector3(side * 9.0, 0.007, 11.4), Vector3(12.12, 0.014, 2.20), m_granite, false, false)
		WorldBuilderUtils.add_box(cy_root, Vector3(side * 14.0, 0.007, 8.85), Vector3(2.40, 0.014, 2.90), m_granite, false, false)


# ==============================================================================
# PROCEDURAL HIGH-RES VIETNAMESE STELE (1024x2048) & HQ SIGNBOARD (1024x256)
# ==============================================================================

static func _generate_sovereignty_stele_tex() -> ImageTexture:
	const W := 1024
	const H := 2048
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_ivory := Color(0.95, 0.93, 0.88, 1.0)
	var c_marble_border := Color(0.86, 0.82, 0.74, 1.0)
	var c_crimson := Color(0.68, 0.11, 0.11, 1.0)
	var c_crimson_deep := Color(0.54, 0.08, 0.09, 1.0)
	var c_gold := Color(0.84, 0.65, 0.16, 1.0)
	var c_ink_navy := Color(0.10, 0.16, 0.26, 1.0)

	img.fill(c_ivory)
	# Carved marble bevel & double crimson-gold ornamental frame
	img.fill_rect(Rect2i(0, 0, W, 32), c_marble_border)
	img.fill_rect(Rect2i(0, H - 32, W, 32), c_marble_border)
	img.fill_rect(Rect2i(0, 0, 32, H), c_marble_border)
	img.fill_rect(Rect2i(W - 32, 0, 32, H), c_marble_border)

	img.fill_rect(Rect2i(36, 36, W - 72, 16), c_crimson)
	img.fill_rect(Rect2i(36, H - 52, W - 72, 16), c_crimson)
	img.fill_rect(Rect2i(36, 36, 16, H - 72), c_crimson)
	img.fill_rect(Rect2i(W - 52, 36, 16, H - 72), c_crimson)

	img.fill_rect(Rect2i(62, 62, W - 124, 8), c_gold)
	img.fill_rect(Rect2i(62, H - 70, W - 124, 8), c_gold)
	img.fill_rect(Rect2i(62, 62, 8, H - 124), c_gold)
	img.fill_rect(Rect2i(W - 70, 62, 8, H - 124), c_gold)

	# Crimson top banner header + golden 5-pointed star
	img.fill_rect(Rect2i(78, 86, W - 156, 196), c_crimson_deep)
	_lm_fill_star5(img, 512.0, 184.0, 68.0, 28.0, Color(0.98, 0.84, 0.24, 1.0))

	# Republic Title
	_lm_draw_text_centered(img, "CỘNG HÒA XÃ HỘI CHỦ NGHĨA", 512.0, 345.0, 29.0, 56.0, 7.0, 6.4, c_crimson)
	_lm_draw_text_centered(img, "VIỆT NAM", 512.0, 445.0, 54.0, 96.0, 14.0, 10.5, c_crimson)
	img.fill_rect(Rect2i(212, 586, 600, 8), c_gold)
	_lm_fill_star5(img, 512.0, 590.0, 24.0, 10.0, c_crimson)

	# Archipelago & Island Sovereignty Title
	_lm_draw_text_centered(img, "QUẦN ĐẢO", 512.0, 680.0, 62.0, 112.0, 15.0, 12.0, c_crimson_deep)
	_lm_draw_text_centered(img, "TRƯỜNG SA", 512.0, 860.0, 66.0, 124.0, 14.0, 13.0, c_crimson_deep)
	_lm_draw_text_centered(img, "ĐẢO TRƯỜNG SA LỚN", 512.0, 1055.0, 34.0, 64.0, 8.5, 7.2, c_ink_navy)

	img.fill_rect(Rect2i(192, 1175, 640, 8), c_gold)

	# Province Title
	_lm_draw_text_centered(img, "TỈNH KHÁNH HÒA", 512.0, 1255.0, 46.0, 86.0, 11.0, 9.2, c_crimson)

	# Engraved Latitude / Longitude Coordinates Box
	img.fill_rect(Rect2i(98, 1430, W - 196, 440), Color(0.91, 0.88, 0.81, 1.0))
	img.fill_rect(Rect2i(98, 1430, W - 196, 7), c_gold)
	img.fill_rect(Rect2i(98, 1863, W - 196, 7), c_gold)
	img.fill_rect(Rect2i(98, 1430, 7, 440), c_gold)
	img.fill_rect(Rect2i(W - 105, 1430, 7, 440), c_gold)

	_lm_draw_text_centered(img, "KINH ĐỘ - VĨ ĐỘ", 512.0, 1475.0, 28.0, 50.0, 7.0, 5.6, c_ink_navy)
	_lm_draw_text_centered(img, "08°38'30\"B", 512.0, 1575.0, 48.0, 90.0, 10.5, 9.6, c_crimson_deep)
	_lm_draw_text_centered(img, "111°55'55\"Đ", 512.0, 1715.0, 46.0, 90.0, 10.0, 9.6, c_crimson_deep)

	# 2x supersampled Lanczos downsample -> 512x1024 (strictly <=1024^2 Metal VRAM budget, -8MB!)
	img.resize(512, 1024, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _generate_hq_signboard_tex() -> ImageTexture:
	const W := 1024
	const H := 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_crimson := Color(0.62, 0.09, 0.10, 1.0)
	var c_navy := Color(0.08, 0.16, 0.30, 1.0)
	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_cream := Color(0.98, 0.94, 0.82, 1.0)

	img.fill(c_crimson)
	img.fill_rect(Rect2i(0, 0, W, 18), c_navy)
	img.fill_rect(Rect2i(0, H - 18, W, 18), c_navy)
	img.fill_rect(Rect2i(12, 22, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, H - 27, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, 22, 5, H - 44), c_gold)
	img.fill_rect(Rect2i(W - 17, 22, 5, H - 44), c_gold)

	_lm_fill_star5(img, 62.0, 128.0, 26.0, 11.0, c_gold)
	_lm_fill_star5(img, 962.0, 128.0, 26.0, 11.0, c_gold)

	_lm_draw_text_centered(img, "SỞ CHỈ HUY QUẦN ĐẢO TRƯỜNG SA", 512.0, 68.0, 23.0, 56.0, 5.8, 5.6, c_gold)
	_lm_draw_text_centered(img, "BỘ TƯ LỆNH VÙNG 4 HẢI QUÂN", 512.0, 168.0, 15.0, 30.0, 4.4, 3.2, c_cream)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _generate_west_wing_plaque_tex() -> ImageTexture:
	const W := 1024
	const H := 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_crimson := Color(0.62, 0.09, 0.10, 1.0)
	var c_navy := Color(0.08, 0.16, 0.30, 1.0)
	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_cream := Color(0.98, 0.94, 0.82, 1.0)

	img.fill(c_crimson)
	img.fill_rect(Rect2i(0, 0, W, 18), c_navy)
	img.fill_rect(Rect2i(0, H - 18, W, 18), c_navy)
	img.fill_rect(Rect2i(12, 22, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, H - 27, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, 22, 5, H - 44), c_gold)
	img.fill_rect(Rect2i(W - 17, 22, 5, H - 44), c_gold)

	_lm_fill_star5(img, 58.0, 128.0, 24.0, 10.5, c_gold)
	_lm_fill_star5(img, 966.0, 128.0, 24.0, 10.5, c_gold)

	_lm_draw_text_centered(img, "PHÒNG QUÂN LỰC · SỞ CHỈ HUY", 512.0, 66.0, 23.0, 56.0, 5.4, 5.4, c_gold)
	_lm_draw_text_centered(img, "QUẢN LÝ QUÂN SỐ · PHONG THĂNG CẤP BẬC", 512.0, 168.0, 14.0, 28.0, 3.8, 3.0, c_cream)

	# 2x supersampled Lanczos downsample -> 512x128 for crisp Vietnamese lettering & minimal Metal VRAM!
	img.resize(512, 128, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _generate_guest_house_signboard_tex() -> ImageTexture:
	const W := 1024
	const H := 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_crimson := Color(0.64, 0.09, 0.10, 1.0)
	var c_navy := Color(0.08, 0.16, 0.30, 1.0)
	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_cream := Color(0.98, 0.94, 0.82, 1.0)

	img.fill(c_crimson)
	img.fill_rect(Rect2i(0, 0, W, 18), c_navy)
	img.fill_rect(Rect2i(0, H - 18, W, 18), c_navy)
	img.fill_rect(Rect2i(12, 22, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, H - 27, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, 22, 5, H - 44), c_gold)
	img.fill_rect(Rect2i(W - 17, 22, 5, H - 44), c_gold)

	_lm_fill_star5(img, 54.0, 128.0, 23.0, 10.0, c_gold)
	_lm_fill_star5(img, 970.0, 128.0, 23.0, 10.0, c_gold)

	_lm_draw_text_centered(img, "NHÀ KHÁCH THỦ ĐÔ · QUÂN DÂN TRƯỜNG SA", 512.0, 68.0, 18.0, 52.0, 4.6, 4.6, c_gold)
	_lm_draw_text_centered(img, "ĐÓN TIẾP ĐOÀN CÔNG TÁC ĐẤT LIỀN & SĨ QUAN ĐẢO", 512.0, 168.0, 12.6, 28.0, 3.4, 2.8, c_cream)

	img.resize(512, 128, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _generate_warehouse_signboard_tex() -> ImageTexture:
	const W := 1024
	const H := 256
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)

	var c_navy := Color(0.08, 0.18, 0.34, 1.0)
	var c_crimson := Color(0.62, 0.10, 0.11, 1.0)
	var c_gold := Color(0.98, 0.84, 0.24, 1.0)
	var c_cream := Color(0.97, 0.94, 0.84, 1.0)

	img.fill(c_navy)
	img.fill_rect(Rect2i(0, 0, W, 18), c_crimson)
	img.fill_rect(Rect2i(0, H - 18, W, 18), c_crimson)
	img.fill_rect(Rect2i(12, 22, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, H - 27, W - 24, 5), c_gold)
	img.fill_rect(Rect2i(12, 22, 5, H - 44), c_gold)
	img.fill_rect(Rect2i(W - 17, 22, 5, H - 44), c_gold)

	_lm_fill_star5(img, 54.0, 128.0, 22.0, 9.5, c_gold)
	_lm_fill_star5(img, 970.0, 128.0, 22.0, 9.5, c_gold)

	_lm_draw_text_centered(img, "KHO HẬU CẦN - KỸ THUẬT QUẦN ĐẢO TRƯỜNG SA", 512.0, 72.0, 17.0, 50.0, 4.4, 4.4, c_gold)
	_lm_draw_text_centered(img, "BẢO ĐẢM HẬU CẦN · VẬT TƯ · TIẾP TẾ ĐẢO & NHÀ GIÀN", 512.0, 168.0, 11.8, 28.0, 3.2, 2.8, c_cream)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _lm_blend(img: Image, x: int, y: int, col: Color, cov: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var a := clampf(col.a * cov, 0.0, 1.0)
	if a <= 0.01:
		return
	if a >= 0.98:
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.lerp(Color(col.r, col.g, col.b, 1.0), a))


static func _lm_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r + 1.0)))
	var max_d := r + 0.65
	var max_d2 := max_d * max_d
	for y: int in range(iy0, iy1 + 1):
		var dy := float(y) - cy
		var dy2 := dy * dy
		for x: int in range(ix0, ix1 + 1):
			var dx := float(x) - cx
			var d2 := dx * dx + dy2
			if d2 < max_d2:
				var cov := clampf(max_d - sqrt(d2), 0.0, 1.0)
				_lm_blend(img, x, y, col, cov)


static func _lm_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var abx := x1 - x0
	var aby := y1 - y0
	var len_sq := maxf(abx * abx + aby * aby, 0.0001)
	var inv_len_sq := 1.0 / len_sq
	var rad := half_t + 0.55
	var rad2 := rad * rad
	var pad := half_t + 1.2
	var ix0 := maxi(0, int(floorf(minf(x0, x1) - pad)))
	var iy0 := maxi(0, int(floorf(minf(y0, y1) - pad)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(x0, x1) + pad)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(y0, y1) + pad)))
	for y: int in range(iy0, iy1 + 1):
		var py := float(y) - y0
		for x: int in range(ix0, ix1 + 1):
			var px := float(x) - x0
			var t := clampf((px * abx + py * aby) * inv_len_sq, 0.0, 1.0)
			var dx := px - abx * t
			var dy := py - aby * t
			var d2 := dx * dx + dy * dy
			if d2 < rad2:
				var cov := clampf(rad - sqrt(d2), 0.0, 1.0)
				_lm_blend(img, x, y, col, cov)


static func _lm_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i: int in range(10):
		var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
		var r := r_outer if (i % 2 == 0) else r_inner
		poly.append(Vector2(cx + cos(ang) * r, cy + sin(ang) * r))
	var ix0 := maxi(0, int(floorf(cx - r_outer - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r_outer - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r_outer + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r_outer + 1.0)))
	for y: int in range(iy0, iy1 + 1):
		for x: int in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


static func _lm_decompose_vn_char(ch: String) -> Array:
	match ch:
		"Á": return ["A", "", "acute"]
		"À": return ["A", "", "grave"]
		"Ả": return ["A", "", "hook"]
		"Ã": return ["A", "", "tilde"]
		"Ạ": return ["A", "", "dot"]
		"Ă": return ["A", "breve", ""]
		"Ắ": return ["A", "breve", "acute"]
		"Ằ": return ["A", "breve", "grave"]
		"Ẳ": return ["A", "breve", "hook"]
		"Ẵ": return ["A", "breve", "tilde"]
		"Ặ": return ["A", "breve", "dot"]
		"Â": return ["A", "circ", ""]
		"Ấ": return ["A", "circ", "acute"]
		"Ầ": return ["A", "circ", "grave"]
		"Ẩ": return ["A", "circ", "hook"]
		"Ẫ": return ["A", "circ", "tilde"]
		"Ậ": return ["A", "circ", "dot"]
		"Đ": return ["D", "bar", ""]
		"É": return ["E", "", "acute"]
		"È": return ["E", "", "grave"]
		"Ẻ": return ["E", "", "hook"]
		"Ẽ": return ["E", "", "tilde"]
		"Ẹ": return ["E", "", "dot"]
		"Ê": return ["E", "circ", ""]
		"Ế": return ["E", "circ", "acute"]
		"Ề": return ["E", "circ", "grave"]
		"Ể": return ["E", "circ", "hook"]
		"Ễ": return ["E", "circ", "tilde"]
		"Ệ": return ["E", "circ", "dot"]
		"Í": return ["I", "", "acute"]
		"Ì": return ["I", "", "grave"]
		"Ỉ": return ["I", "", "hook"]
		"Ĩ": return ["I", "", "tilde"]
		"Ị": return ["I", "", "dot"]
		"Ó": return ["O", "", "acute"]
		"Ò": return ["O", "", "grave"]
		"Ỏ": return ["O", "", "hook"]
		"Õ": return ["O", "", "tilde"]
		"Ọ": return ["O", "", "dot"]
		"Ô": return ["O", "circ", ""]
		"Ố": return ["O", "circ", "acute"]
		"Ồ": return ["O", "circ", "grave"]
		"Ổ": return ["O", "circ", "hook"]
		"Ỗ": return ["O", "circ", "tilde"]
		"Ộ": return ["O", "circ", "dot"]
		"Ơ": return ["O", "horn", ""]
		"Ớ": return ["O", "horn", "acute"]
		"Ờ": return ["O", "horn", "grave"]
		"Ở": return ["O", "horn", "hook"]
		"Ỡ": return ["O", "horn", "tilde"]
		"Ợ": return ["O", "horn", "dot"]
		"Ú": return ["U", "", "acute"]
		"Ù": return ["U", "", "grave"]
		"Ủ": return ["U", "", "hook"]
		"Ũ": return ["U", "", "tilde"]
		"Ụ": return ["U", "", "dot"]
		"Ư": return ["U", "horn", ""]
		"Ứ": return ["U", "horn", "acute"]
		"Ừ": return ["U", "horn", "grave"]
		"Ử": return ["U", "horn", "hook"]
		"Ữ": return ["U", "horn", "tilde"]
		"Ự": return ["U", "horn", "dot"]
		"Ý": return ["Y", "", "acute"]
		"Ỳ": return ["Y", "", "grave"]
		"Ỷ": return ["Y", "", "hook"]
		"Ỹ": return ["Y", "", "tilde"]
		"Ỵ": return ["Y", "", "dot"]
		_: return [ch, "", ""]


static func _lm_char_width_scale(base_ch: String) -> float:
	if base_ch == "I" or base_ch == "'" or base_ch == "·":
		return 0.40
	if base_ch == "°" or base_ch == "\"":
		return 0.58
	if base_ch == "1":
		return 0.68
	return 1.0


static func _lm_measure_text_width(text: String, char_w: float, gap: float) -> float:
	var total := 0.0
	for i: int in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			total += char_w * 0.56
			continue
		var info := _lm_decompose_vn_char(ch)
		var base_ch: String = str(info[0])
		total += char_w * _lm_char_width_scale(base_ch) + gap
	return maxf(0.0, total - gap)


static func _lm_draw_text_centered(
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
	var tw := _lm_measure_text_width(text, char_w, gap)
	var cx := center_x - tw * 0.5
	var ht := stroke_w * 0.5

	for i: int in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.56
			continue
		var info := _lm_decompose_vn_char(ch)
		var base_ch: String = str(info[0])
		var mod: String = str(info[1])
		var tone: String = str(info[2])
		var w := char_w * _lm_char_width_scale(base_ch)

		_lm_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)

		var mx := cx + w * 0.5
		var ah := char_h * 0.19
		var tone_y := start_y - ah * 0.35

		if mod == "bar":
			_lm_thick_line(img, cx - w * 0.14, start_y + char_h * 0.50, cx + w * 0.54, start_y + char_h * 0.50, ht * 0.85, col)
		elif mod == "circ":
			_lm_thick_line(img, mx - w * 0.28, start_y - ah * 0.28, mx, start_y - ah * 1.05, ht * 0.72, col)
			_lm_thick_line(img, mx, start_y - ah * 1.05, mx + w * 0.28, start_y - ah * 0.28, ht * 0.72, col)
			tone_y = start_y - ah * 1.18
		elif mod == "breve":
			_lm_thick_line(img, mx - w * 0.26, start_y - ah * 0.92, mx, start_y - ah * 0.30, ht * 0.72, col)
			_lm_thick_line(img, mx, start_y - ah * 0.30, mx + w * 0.26, start_y - ah * 0.92, ht * 0.72, col)
			tone_y = start_y - ah * 1.12
		elif mod == "horn":
			_lm_thick_line(img, cx + w * 0.88, start_y + char_h * 0.10, cx + w * 1.12, start_y - ah * 0.25, ht * 0.72, col)
			_lm_thick_line(img, cx + w * 1.12, start_y - ah * 0.25, cx + w * 1.04, start_y + char_h * 0.24, ht * 0.65, col)

		if tone == "acute":
			var tx := mx + (w * 0.20 if mod == "circ" else 0.0)
			_lm_thick_line(img, tx - w * 0.10, tone_y, tx + w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "grave":
			var tx := mx - (w * 0.20 if mod == "circ" else 0.0)
			_lm_thick_line(img, tx + w * 0.10, tone_y, tx - w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "hook":
			var tx := mx + (w * 0.18 if mod == "circ" else 0.0)
			_lm_thick_line(img, tx - w * 0.12, tone_y - ah * 0.85, tx + w * 0.14, tone_y - ah * 0.95, ht * 0.65, col)
			_lm_thick_line(img, tx + w * 0.14, tone_y - ah * 0.95, tx + w * 0.04, tone_y - ah * 0.10, ht * 0.65, col)
		elif tone == "tilde":
			var tx := mx
			_lm_thick_line(img, tx - w * 0.26, tone_y - ah * 0.20, tx - w * 0.06, tone_y - ah * 0.78, ht * 0.66, col)
			_lm_thick_line(img, tx - w * 0.06, tone_y - ah * 0.78, tx + w * 0.08, tone_y - ah * 0.26, ht * 0.66, col)
			_lm_thick_line(img, tx + w * 0.08, tone_y - ah * 0.26, tx + w * 0.26, tone_y - ah * 0.82, ht * 0.66, col)
		elif tone == "dot":
			_lm_fill_circle(img, mx, start_y + char_h + ah * 0.72, ht * 0.92, col)

		cx += w + gap


static func _lm_draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	if ch == "·":
		_lm_fill_circle(img, x + w * 0.5, y + h * 0.50, ht * 1.15, col)
		return
	var segs: Array[Array] = []
	match ch:
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"B":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.76, 0.0], [0.76, 0.0, 0.94, 0.16], [0.94, 0.16, 0.94, 0.36],
				[0.94, 0.36, 0.76, 0.48], [0.0, 0.48, 0.82, 0.48], [0.82, 0.48, 1.0, 0.62], [1.0, 0.62, 1.0, 0.86],
				[1.0, 0.86, 0.82, 1.0], [0.82, 1.0, 0.0, 1.0]]
		"C":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0], [0.78, 1.0, 0.96, 0.82]]
		"D":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.68, 0.0], [0.68, 0.0, 1.0, 0.24], [1.0, 0.24, 1.0, 0.76],
				[1.0, 0.76, 0.68, 1.0], [0.68, 1.0, 0.0, 1.0]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.82, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52],
				[1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"K":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.96, 0.0, 0.06, 0.52], [0.28, 0.42, 1.0, 1.0]]
		"L":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.96, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.68], [0.50, 0.68, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"P":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.54], [0.78, 0.54, 0.0, 0.54]]
		"Q":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0],
				[0.64, 0.72, 1.04, 1.04]]
		"R":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52], [0.56, 0.52, 1.0, 1.0]]
		"S":
			segs = [[0.94, 0.14, 0.78, 0.0], [0.78, 0.0, 0.20, 0.0], [0.20, 0.0, 0.02, 0.16], [0.02, 0.16, 0.02, 0.34],
				[0.02, 0.34, 0.20, 0.46], [0.20, 0.46, 0.80, 0.54], [0.80, 0.54, 0.98, 0.68], [0.98, 0.68, 0.98, 0.84],
				[0.98, 0.84, 0.80, 1.0], [0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.02, 0.84]]
		"T":
			segs = [[0.0, 0.0, 1.0, 0.0], [0.50, 0.0, 0.50, 1.0]]
		"U":
			segs = [[0.0, 0.0, 0.0, 0.80], [0.0, 0.80, 0.20, 1.0], [0.20, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.80], [1.0, 0.80, 1.0, 0.0]]
		"V":
			segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		"X":
			segs = [[0.0, 0.0, 1.0, 1.0], [1.0, 0.0, 0.0, 1.0]]
		"Y":
			segs = [[0.0, 0.0, 0.50, 0.52], [1.0, 0.0, 0.50, 0.52], [0.50, 0.52, 0.50, 1.0]]
		"0":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"1":
			segs = [[0.18, 0.22, 0.55, 0.0], [0.55, 0.0, 0.55, 1.0], [0.15, 1.0, 0.92, 1.0]]
		"3":
			segs = [[0.08, 0.14, 0.26, 0.0], [0.26, 0.0, 0.80, 0.0], [0.80, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.36],
				[0.98, 0.36, 0.76, 0.48], [0.36, 0.48, 0.78, 0.48], [0.78, 0.48, 1.0, 0.64], [1.0, 0.64, 1.0, 0.84],
				[1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.84]]
		"4":
			segs = [[0.76, 1.0, 0.76, 0.0], [0.76, 0.0, 0.04, 0.68], [0.04, 0.68, 1.0, 0.68]]
		"5":
			segs = [[0.94, 0.0, 0.08, 0.0], [0.08, 0.0, 0.06, 0.44], [0.06, 0.44, 0.78, 0.44], [0.78, 0.44, 0.98, 0.60],
				[0.98, 0.60, 0.98, 0.84], [0.98, 0.84, 0.78, 1.0], [0.78, 1.0, 0.20, 1.0], [0.20, 1.0, 0.04, 0.84]]
		"8":
			segs = [[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.16], [0.96, 0.16, 0.96, 0.34], [0.96, 0.34, 0.78, 0.48],
				[0.78, 0.48, 0.22, 0.48], [0.22, 0.48, 0.04, 0.34], [0.04, 0.34, 0.04, 0.16], [0.04, 0.16, 0.22, 0.0],
				[0.22, 0.48, 0.02, 0.64], [0.02, 0.64, 0.02, 0.84], [0.02, 0.84, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0],
				[0.78, 1.0, 0.98, 0.84], [0.98, 0.84, 0.98, 0.64], [0.98, 0.64, 0.78, 0.48]]
		"°":
			segs = [[0.32, 0.02, 0.68, 0.02], [0.68, 0.02, 0.84, 0.16], [0.84, 0.16, 0.68, 0.32],
				[0.68, 0.32, 0.32, 0.32], [0.32, 0.32, 0.16, 0.16], [0.16, 0.16, 0.32, 0.02]]
		"'":
			segs = [[0.50, 0.02, 0.44, 0.28]]
		"\"":
			segs = [[0.28, 0.02, 0.24, 0.28], [0.72, 0.02, 0.68, 0.28]]
		"-":
			segs = [[0.14, 0.50, 0.86, 0.50]]
		"&":
			segs = [[0.92, 1.0, 0.16, 0.26], [0.16, 0.26, 0.26, 0.04], [0.26, 0.04, 0.62, 0.04], [0.62, 0.04, 0.70, 0.24],
				[0.70, 0.24, 0.08, 0.72], [0.08, 0.72, 0.24, 1.0], [0.24, 1.0, 0.64, 1.0], [0.64, 1.0, 0.96, 0.60]]
		"/":
			segs = [[0.86, 0.0, 0.14, 1.0]]
	for sg: Array in segs:
		_lm_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)
