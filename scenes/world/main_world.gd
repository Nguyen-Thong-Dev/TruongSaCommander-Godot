extends Node3D

## Wave 1 Main World Orchestrator:
## - Syncs single DirectionalLight3D, Atmospheric Sky Shader & Fog with 24h GameState
## - Builds hardware ArrayOccluder3D from major island buildings for OcclusionInstance3D
## - Manages lightweight camera-attached Rain/Storm GPU particles (0 cost when calm)
## - Connects TouchHUD <-> PlayerController & GameState controls

@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _sun_light: DirectionalLight3D = $SunLight
@onready var _nav_region: NavigationRegion3D = $IslandNavRegion
@onready var _island: TruongSaIsland = $IslandNavRegion/TruongSaIsland
@onready var _naval_dockyard: NavalDockyard = $IslandNavRegion/NavalDockyard
@onready var _mainland_port: MainlandPort = $IslandNavRegion/MainlandPort
@onready var _fishing_town: FishingLockAndTown = $IslandNavRegion/FishingLockAndTown
@onready var _occluder_inst: OccluderInstance3D = $IslandOccluder
@onready var _player: PlayerController = $Player
@onready var _hud: TouchHUD = $TouchHUD

var _sky_mat: ShaderMaterial = null
var _rain_particles: GPUParticles3D = null


func _ready() -> void:
	if _world_env != null and _world_env.environment != null and _world_env.environment.sky != null:
		_sky_mat = _world_env.environment.sky.sky_material as ShaderMaterial

	_build_hardware_occluder()
	_setup_rain_particles()
	_connect_hud_and_player()
	_sync_atmosphere()

	if OS.get_cmdline_user_args().has("--bake-navmesh"):
		call_deferred("_run_offline_navmesh_bake")


func _run_offline_navmesh_bake() -> void:
	await get_tree().process_frame
	await get_tree().physics_frame

	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_collision_mask = 1
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.cell_size = 0.55
	nav_mesh.cell_height = 0.25
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_radius = 0.55
	nav_mesh.agent_max_climb = 0.5
	nav_mesh.agent_max_slope = 36.0
	nav_mesh.filter_baking_aabb = AABB(Vector3(-340.0, 0.35, -435.0), Vector3(680.0, 12.0, 465.0))

	var src_data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, src_data, _nav_region)
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, src_data)

	var poly_count := nav_mesh.get_polygon_count()
	var vert_count := nav_mesh.get_vertices().size()
	print("[NavBake] Baked Truong Sa NavMesh: polygons=%d, vertices=%d" % [poly_count, vert_count])
	if poly_count < 100:
		push_error("[NavBake] Unexpectedly low polygon count: %d" % poly_count)
		get_tree().quit(1)
		return

	var save_path := "res://scenes/world/truong_sa_navmesh.tres"
	var err := ResourceSaver.save(nav_mesh, save_path)
	if err != OK:
		push_error("[NavBake] Save failed: %d" % err)
		get_tree().quit(1)
		return
	print("[NavBake] Saved -> %s" % save_path)

	_nav_region.navigation_mesh = nav_mesh
	var nav_map := _nav_region.get_navigation_map()
	NavigationServer3D.map_force_update(nav_map)
	for _i in range(4):
		await get_tree().physics_frame
	var routes: Array[Array] = [
		["Naval Pier -> Sovereignty Plaza", Vector3(60, 2.85, -2), Vector3(0, 2.47, -126)],
		["Plaza -> Medical Clinic", Vector3(0, 2.47, -148), Vector3(-135, 2.44, -168)],
		["Plaza -> 1.05km Jogging Track", Vector3(0, 2.47, -195), Vector3(0, 2.495, -249.5)],
		["Plaza -> Mainland Port Terminal", Vector3(-16, 2.47, -112), Vector3(-56, 2.85, -36)],
		["Town Road -> Fishing Lock Quay", Vector3(-186, 2.44, -146), Vector3(-186, 2.65, -124)],
		["Plaza -> Chief House Reserve Edge", Vector3(30, 2.47, -125), Vector3(118, 2.40, -124)],
	]

	var all_ok := true
	for r in routes:
		var label: String = r[0]
		var p_start: Vector3 = r[1]
		var p_end: Vector3 = r[2]
		var path := NavigationServer3D.map_get_path(nav_map, p_start, p_end, true)
		var end_err := path[path.size() - 1].distance_to(p_end) if path.size() > 0 else 9999.0
		print("  Route %-36s | pts=%3d | end_dist=%.2fm" % [label, path.size(), end_err])
		if path.size() < 2 or end_err > 5.0:
			push_error("[NavBake] Disconnected route: %s" % label)
			all_ok = false

	get_tree().quit(0 if all_ok else 1)


func _process(_delta: float) -> void:
	_sync_atmosphere()
	_update_rain_particles()


func _connect_hud_and_player() -> void:
	_hud.bind_player(_player)
	_hud.set_camera_mode_label(_player.is_third_person)
	_hud.move_changed.connect(_player.set_virtual_move)
	_hud.look_dragged.connect(_player.apply_look_delta)
	_hud.jump_pressed.connect(_player.request_jump)
	_hud.reset_pier_pressed.connect(_player.reset_to_pier)
	_hud.camera_toggle_pressed.connect(_on_toggle_camera)
	_hud.time_advance_pressed.connect(func() -> void: GameState.advance_time_hours(2.0))
	_hud.weather_cycle_pressed.connect(func() -> void: GameState.cycle_weather())


func _on_toggle_camera() -> void:
	var is_tpp := _player.toggle_camera_mode()
	_hud.set_camera_mode_label(is_tpp)


func _sync_atmosphere() -> void:
	# 1. Single DirectionalLight3D tracks Sun by day, Moon by night (Rule #1)
	if _sun_light != null:
		var dir := GameState.active_light_direction
		if dir.length_squared() > 0.001:
			var up_ref := Vector3.FORWARD if absf(dir.y) > 0.97 else Vector3.UP
			_sun_light.basis = Basis.looking_at(-dir, up_ref)
		_sun_light.light_color = GameState.light_color
		_sun_light.light_energy = GameState.light_energy

	# 2. Native Godot 4 Atmospheric Sky Shader uniforms (Rayleigh/Mie + Moon + Stars + Clouds)
	if _sky_mat != null:
		_sky_mat.set_shader_parameter("u_sun_dir", GameState.sun_direction)
		_sky_mat.set_shader_parameter("u_moon_dir", GameState.moon_direction)
		_sky_mat.set_shader_parameter("u_day_factor", GameState.day_factor)
		_sky_mat.set_shader_parameter("u_sunset_factor", GameState.sunset_factor)
		_sky_mat.set_shader_parameter("u_storm_factor", GameState.storm_factor)
		_sky_mat.set_shader_parameter("u_horizon_color", GameState.horizon_color)
		_sky_mat.set_shader_parameter("u_zenith_color", GameState.zenith_color)
		_sky_mat.set_shader_parameter("u_time", OceanPhysics.ocean_time)

	# 3. Environment ambient & horizon-matched fog
	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		env.ambient_light_energy = GameState.ambient_energy
		env.fog_light_color = GameState.horizon_color
		env.fog_density = GameState.fog_density

	# 4. Warm building windows softly illuminate after dusk
	WorldBuilderUtils.update_night_window_glow(GameState.night_factor)


func _build_hardware_occluder() -> void:
	if _occluder_inst == null:
		return
	var verts := PackedVector3Array()
	var indices := PackedInt32Array()

	for src in [_island, _naval_dockyard, _mainland_port, _fishing_town]:
		if src == null:
			continue
		for box: AABB in src.occluder_boxes:
			WorldBuilderUtils.append_occluder_box(verts, indices, box.get_center(), box.size)

	if verts.size() > 0:
		var occ := ArrayOccluder3D.new()
		occ.set_arrays(verts, indices)
		_occluder_inst.occluder = occ


func _setup_rain_particles() -> void:
	var p := GPUParticles3D.new()
	p.name = "RainParticles"
	p.amount = 360
	p.lifetime = 0.85
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-24, -22, -24), Vector3(48, 30, 48))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(20.0, 1.0, 20.0)
	pmat.direction = Vector3(-0.18, -1.0, 0.12)
	pmat.spread = 3.5
	pmat.initial_velocity_min = 24.0
	pmat.initial_velocity_max = 32.0
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	p.process_material = pmat

	var drop := BoxMesh.new()
	drop.size = Vector3(0.025, 0.85, 0.025)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.82, 0.90, 0.98, 0.42)
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = dmat
	p.draw_pass_1 = drop

	add_child(p)
	_rain_particles = p


func _update_rain_particles() -> void:
	if _rain_particles == null:
		return
	var active := GameState.rain_factor > 0.08
	_rain_particles.emitting = active
	if active:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			_rain_particles.global_position = cam.global_position + Vector3(0.0, 14.0, 0.0)
		_rain_particles.amount_ratio = clampf(GameState.rain_factor, 0.25, 1.0)
