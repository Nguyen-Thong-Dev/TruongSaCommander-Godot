extends MeshInstance3D
class_name RadialOceanMesh

## v7.5.0 Wave 1 Camera-following concentric radial ocean grid (1.0m near camera, 128 sectors desktop & mobile, expanding to 13.5km horizon).
## SNAP_GRID_M = 2.0m matches exact multiple of inner vertex spacing -> zero wave-snap jitter when moving.
## Single draw call (1 DC), zero runtime allocations, full ARRAY_TANGENT for 4-octave normal sparkles, cast_shadow = OFF.

const RADIAL_SECTORS_DESKTOP: int = 128
const RADIAL_SECTORS_MOBILE: int = 128
const MAX_RADIUS: float = 13500.0
const SNAP_GRID_M: float = 2.0

var _ocean_mat: ShaderMaterial = null
var _shader_full: Shader = null
var _shader_fast: Shader = null
var _using_fast_shader: bool = false
var _ocean_normal_tex: Texture2D = null
var _foam_tex: Texture2D = null
var _hull_cutout_active: float = 0.0
var _hull_cutout_pose: Vector4 = Vector4(433.0, 65.0, 0.0, 1.0)
var _hull_cutout_box: Vector4 = Vector4(5.4, 34.0, 44.0, -14.0)


func _ready() -> void:
	add_to_group("radial_ocean")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 160.0
	mesh = _build_radial_grid_mesh()
	_shader_full = load("res://shaders/gerstner_ocean.gdshader") as Shader
	_shader_fast = load("res://shaders/gerstner_ocean_mobile_fast.gdshader") as Shader
	_ocean_normal_tex = WorldBuilderUtils.load_tex("ocean_normal.png")
	_foam_tex = WorldBuilderUtils.load_tex("ocean_foam.png")
	_ocean_mat = ShaderMaterial.new()
	_ocean_mat.render_priority = -10
	_using_fast_shader = GameState.should_use_fast_ocean_shader()
	_ocean_mat.shader = _shader_fast if _using_fast_shader else _shader_full
	_ocean_mat.set_shader_parameter("u_ocean_normal", _ocean_normal_tex)
	_ocean_mat.set_shader_parameter("u_foam_tex", _foam_tex)
	sync_satellite_island_masks()
	material_override = _ocean_mat
	if not GameState.settings_changed.is_connected(sync_shader_variant):
		GameState.settings_changed.connect(sync_shader_variant)
	_sync_uniforms()


func _exit_tree() -> void:
	if GameState != null and GameState.settings_changed.is_connected(sync_shader_variant):
		GameState.settings_changed.disconnect(sync_shader_variant)


func sync_satellite_island_masks() -> void:
	if _ocean_mat == null:
		return
	_ocean_mat.set_shader_parameter("u_sat_islands", OceanPhysics.SAT_ISLAND_MASKS)


func set_hull_cutout(
	active: bool,
	world_xz: Vector2 = Vector2.ZERO,
	fwd_xz: Vector2 = Vector2(0.0, 1.0),
	half_w: float = 5.4,
	fwd_len: float = 34.0,
	aft_len: float = 44.0,
	depress_y: float = -14.0
) -> void:
	_hull_cutout_active = 1.0 if active else 0.0
	if active:
		var f := fwd_xz.normalized() if fwd_xz.length_squared() > 1e-6 else Vector2(0.0, 1.0)
		_hull_cutout_pose = Vector4(world_xz.x, world_xz.y, f.x, f.y)
		_hull_cutout_box = Vector4(half_w, fwd_len, aft_len, depress_y)
	if _ocean_mat != null:
		_ocean_mat.set_shader_parameter("u_hull_cutout_active", _hull_cutout_active)
		_ocean_mat.set_shader_parameter("u_hull_cutout_pose", _hull_cutout_pose)
		_ocean_mat.set_shader_parameter("u_hull_cutout_box", _hull_cutout_box)


func sync_shader_variant() -> void:
	if _ocean_mat == null:
		return
	var want_fast := GameState.should_use_fast_ocean_shader()
	if want_fast == _using_fast_shader and _ocean_mat.shader != null:
		return
	_using_fast_shader = want_fast
	_ocean_mat.shader = _shader_fast if _using_fast_shader else _shader_full
	_ocean_mat.set_shader_parameter("u_ocean_normal", _ocean_normal_tex)
	_ocean_mat.set_shader_parameter("u_foam_tex", _foam_tex)
	_ocean_mat.set_shader_parameter("u_hull_cutout_active", _hull_cutout_active)
	_ocean_mat.set_shader_parameter("u_hull_cutout_pose", _hull_cutout_pose)
	_ocean_mat.set_shader_parameter("u_hull_cutout_box", _hull_cutout_box)
	sync_satellite_island_masks()
	_sync_uniforms()


func is_using_fast_shader() -> bool:
	return _using_fast_shader


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var cx := snappedf(cam.global_position.x, SNAP_GRID_M)
		var cz := snappedf(cam.global_position.z, SNAP_GRID_M)
		global_position = Vector3(cx, 0.0, cz)
	_sync_uniforms()


func _sync_uniforms() -> void:
	if _ocean_mat == null:
		return
	_ocean_mat.set_shader_parameter("u_time", OceanPhysics.ocean_time)
	_ocean_mat.set_shader_parameter("u_wave_height", GameState.wave_height)
	_ocean_mat.set_shader_parameter("u_sun_dir", GameState.sun_direction)
	_ocean_mat.set_shader_parameter("u_sun_color", GameState.light_color)
	_ocean_mat.set_shader_parameter("u_moon_dir", GameState.moon_direction)
	_ocean_mat.set_shader_parameter("u_light_energy", GameState.light_energy)
	_ocean_mat.set_shader_parameter("u_horizon_color", GameState.horizon_color)
	_ocean_mat.set_shader_parameter("u_zenith_color", GameState.zenith_color)
	_ocean_mat.set_shader_parameter("u_day_factor", GameState.day_factor)
	_ocean_mat.set_shader_parameter("u_storm_factor", GameState.storm_factor)
	_ocean_mat.set_shader_parameter("u_rain_factor", GameState.rain_factor)
	_ocean_mat.set_shader_parameter("u_wind_strength", GameState.wind_strength)
	_ocean_mat.set_shader_parameter("u_wind_dir", OceanPhysics.wind_dir)
	_ocean_mat.set_shader_parameter("u_wind_uv_phase", OceanPhysics.wind_uv_phase)
	_ocean_mat.set_shader_parameter("u_sub_pos", GameState.sub_pos)
	_ocean_mat.set_shader_parameter("u_sub_dir", GameState.sub_dir)
	_ocean_mat.set_shader_parameter("u_sub_speed", GameState.sub_speed)
	_ocean_mat.set_shader_parameter("u_sub_surf", GameState.sub_surf)
	_ocean_mat.set_shader_parameter("u_aux_pos", GameState.aux_pos)
	_ocean_mat.set_shader_parameter("u_aux_dir", GameState.aux_dir)
	_ocean_mat.set_shader_parameter("u_aux_speed", GameState.aux_speed)
	_ocean_mat.set_shader_parameter("u_battery_saver", 1.0 if GameState.ocean_battery_saver else 0.0)
	_ocean_mat.set_shader_parameter("u_hull_cutout_active", _hull_cutout_active)
	_ocean_mat.set_shader_parameter("u_hull_cutout_pose", _hull_cutout_pose)
	_ocean_mat.set_shader_parameter("u_hull_cutout_box", _hull_cutout_box)


func _build_radial_grid_mesh() -> ArrayMesh:
	var is_mobile := OS.has_feature("ios") or OS.has_feature("mobile")
	var sectors := RADIAL_SECTORS_MOBILE if is_mobile else RADIAL_SECTORS_DESKTOP
	# v7.5.0 Wave 1 high-resolution multi-tier concentric ring spacing aligned to SNAP_GRID_M = 2.0m
	var radii: PackedFloat32Array = PackedFloat32Array()
	var r: float = 0.0
	radii.append(0.0)
	while r < MAX_RADIUS:
		var step: float
		if r < 40.0:
			step = 1.0
		elif r < 100.0:
			step = 2.0
		elif r < 220.0:
			step = 4.0
		elif r < 540.0:
			step = 10.0
		elif r < 1420.0:
			step = 32.0
		elif r < 3660.0:
			step = 140.0
		elif r < 7760.0:
			step = 410.0
		else:
			step = 2870.0
		r = minf(r + step, MAX_RADIUS)
		radii.append(r)

	var ring_count: int = radii.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var default_tangent := PackedFloat32Array([1.0, 0.0, 0.0, 1.0])

	# Center vertex at index 0
	verts.append(Vector3.ZERO)
	normals.append(Vector3.UP)
	tangents.append_array(default_tangent)
	uvs.append(Vector2(0.5, 0.5))

	for ri in range(1, ring_count):
		var rad: float = radii[ri]
		for si in range(sectors):
			var ang: float = (float(si) / float(sectors)) * TAU
			var vx: float = cos(ang) * rad
			var vz: float = sin(ang) * rad
			verts.append(Vector3(vx, 0.0, vz))
			normals.append(Vector3.UP)
			tangents.append_array(default_tangent)
			uvs.append(Vector2(vx * 0.001, vz * 0.001))

	# Center triangle fan (winding CCW viewed from +Y -> front-face up)
	for si in range(sectors):
		var next_si := (si + 1) % sectors
		indices.append(0)
		indices.append(1 + si)
		indices.append(1 + next_si)

	# Concentric quad strips between rings
	for ri in range(1, ring_count - 1):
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

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	var arr_mesh := ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return arr_mesh
