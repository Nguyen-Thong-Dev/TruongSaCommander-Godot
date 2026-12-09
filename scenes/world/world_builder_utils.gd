extends RefCounted
class_name WorldBuilderUtils

## Shared PBR Material Cache (Real Albedo + Normal + Roughness Textures, Triplanar + Anisotropic 8x),
## Vietnamese Signage/Flag Helpers, Low-Poly Tetrapod Mesh, Ramp/Building Helpers & Metal GLB Normalizer.

const TEX_DIR: String = "res://assets/textures/"

static var _mats: Dictionary = {}
static var _tex_cache: Dictionary = {}
static var _flag_shader_mat: ShaderMaterial = null
static var _flag_wind_strength: float = 0.65
static var _flag_wind_dir: Vector2 = Vector2(-0.70710678, 0.70710678)
static var _flag_phase: float = 0.0
static var _wet_pavement_shader: Shader = null
static var _wet_pavement_mats: Array[ShaderMaterial] = []
static var _current_wetness: float = 0.0
static var _soft_puff_tex: GradientTexture2D = null

const WET_STD_DRY_ROUGH: Dictionary = {
	"rock_breakwater": 1.0,
	"tetrapod": 0.96,
	"granite_plinth": 0.86,
	"plinth_base": 0.94,
}


## Shared cached 64x64 soft radial alpha puff texture for GPUParticles3D (0 external files, zero square edges!)
static func get_soft_particle_tex() -> GradientTexture2D:
	if _soft_puff_tex != null:
		return _soft_puff_tex
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.35, 0.72, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.56),
		Color(1.0, 1.0, 1.0, 0.16),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.98, 0.5)
	tex.gradient = grad
	_soft_puff_tex = tex
	return _soft_puff_tex


static func load_tex(filename: String) -> Texture2D:
	if _tex_cache.has(filename):
		return _tex_cache[filename]
	var path := TEX_DIR + filename
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_tex_cache[filename] = tex
	return tex


const INTERIOR_EXTRA_EVICT_TEXS: PackedStringArray = [
	"stucco_white_normal.png",
	"foliage/bang_vuong_leaf.png",
	"tile_floor_vn_albedo.png",
	"tile_floor_vn_normal.png",
	"tile_floor_vn_rough.png",
]


static func clear_caches() -> void:
	_mats.clear()
	_tex_cache.clear()
	_flag_shader_mat = null
	_flag_wind_strength = 0.65
	_flag_wind_dir = Vector2(-0.70710678, 0.70710678)
	_flag_phase = 0.0
	_wet_pavement_shader = null
	_wet_pavement_mats.clear()
	_current_wetness = 0.0
	_soft_puff_tex = null


static func evict_interior_textures() -> void:
	var to_erase: Array[String] = []
	for key_var in _tex_cache.keys():
		var k: String = str(key_var)
		if (k.begins_with("interiors/") and k != "interiors/military/art_tactical_east_sea_map.png") or INTERIOR_EXTRA_EVICT_TEXS.has(k):
			to_erase.append(k)
	for k in to_erase:
		_tex_cache.erase(k)


static func apply_pbr_set(
	mat: StandardMaterial3D,
	prefix: String,
	uv_scale: Vector3 = Vector3(0.30, 0.30, 0.30),
	normal_scale: float = 1.0,
	rough_val: float = 1.0,
	use_triplanar: bool = true,
	metallic_specular: float = 0.22,
	use_rough_tex: bool = true
) -> StandardMaterial3D:
	var alb := load_tex(prefix + "_albedo.png")
	if alb != null:
		mat.albedo_texture = alb
	var nrm := load_tex(prefix + "_normal.png")
	if nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = nrm
		mat.normal_scale = normal_scale
	if use_rough_tex:
		var rgh := load_tex(prefix + "_rough.png")
		if rgh != null:
			mat.roughness_texture = rgh
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.roughness = rough_val
	mat.metallic_specular = metallic_specular
	mat.uv1_scale = uv_scale
	mat.uv1_triplanar = use_triplanar
	mat.uv1_triplanar_sharpness = 4.5
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat


static func make_decal_mat(
	filename: String,
	alpha_blend: bool = false,
	cull_off: bool = false,
	rough: float = 0.74
) -> StandardMaterial3D:
	var key := "decal_%s_%s_%s" % [filename, str(alpha_blend), str(cull_off)]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.88, 0.88, 0.87)
	m.albedo_texture = load_tex(filename)
	m.roughness = rough
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if alpha_blend:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if cull_off:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.set_meta("dry_roughness", m.roughness)
	_mats[key] = m
	return m


## Clean UV-mapped single-sided QuadMesh plaque (facing local +Z) for crisp Vietnamese signboards & steles
static func add_sign_panel(
	parent: Node3D,
	pos: Vector3,
	panel_size: Vector2,
	filename: String,
	rot_y: float = 0.0,
	alpha_blend: bool = false
) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = panel_size
	qm.material = make_decal_mat(filename, alpha_blend, false, 0.72)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Framed 3D signboard plaque (solid thin bezel + crisp Vietnamese sign face along local +Z)
static func add_framed_sign(
	parent: Node3D,
	pos: Vector3,
	panel_size: Vector2,
	filename: String,
	rot_y: float = 0.0,
	frame_mat: Material = null
) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = rot_y
	parent.add_child(holder)
	var fmat := frame_mat if frame_mat != null else get_mat("gold")
	add_box(holder, Vector3(0.0, 0.0, 0.03), Vector3(panel_size.x + 0.14, panel_size.y + 0.14, 0.06), fmat, false, false)
	add_sign_panel(holder, Vector3(0.0, 0.0, 0.072), panel_size, filename, 0.0, false)
	return holder


static func _get_flag_shader_mat() -> ShaderMaterial:
	if _flag_shader_mat != null:
		return _flag_shader_mat
	var sh := load("res://shaders/flag_wind.gdshader") as Shader
	if sh == null:
		return null
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var flag_tex := load_tex("vn_flag.png")
	if flag_tex != null:
		sm.set_shader_parameter("u_flag_tex", flag_tex)
	sm.set_shader_parameter("u_wind_strength", _flag_wind_strength)
	sm.set_shader_parameter("u_wind_dir", _flag_wind_dir)
	sm.set_shader_parameter("u_flag_phase", _flag_phase)
	_flag_shader_mat = sm
	return _flag_shader_mat


static func make_vehicle_flag_mat() -> ShaderMaterial:
	var sh := load("res://shaders/flag_wind.gdshader") as Shader
	if sh == null:
		return null
	var sm := ShaderMaterial.new()
	sm.shader = sh
	var flag_tex := load_tex("vn_flag.png")
	if flag_tex != null:
		sm.set_shader_parameter("u_flag_tex", flag_tex)
	sm.set_shader_parameter("u_wind_strength", _flag_wind_strength)
	sm.set_shader_parameter("u_wind_dir", _flag_wind_dir)
	sm.set_shader_parameter("u_flag_phase", _flag_phase)
	return sm


static func update_flag_wind(wind_strength: float, wind_dir_xz: Vector2 = Vector2(-0.7071, 0.7071), flag_phase: float = -1.0) -> void:
	_flag_wind_strength = clampf(wind_strength, 0.0, 3.0)
	if wind_dir_xz.is_finite() and wind_dir_xz.length_squared() > 1e-6:
		_flag_wind_dir = wind_dir_xz.normalized()
	if flag_phase >= 0.0:
		_flag_phase = flag_phase
	if _flag_shader_mat != null:
		_flag_shader_mat.set_shader_parameter("u_wind_strength", _flag_wind_strength)
		_flag_shader_mat.set_shader_parameter("u_wind_dir", _flag_wind_dir)
		if flag_phase >= 0.0:
			_flag_shader_mat.set_shader_parameter("u_flag_phase", _flag_phase)


## Exact 2:3 UV-mapped 16x10 subdivided waving cloth Vietnam National Flag (hoist anchored at x = -width*0.5)
static func add_vietnam_flag(
	parent: Node3D,
	offset: Vector3,
	width: float,
	height: float,
	cast_shadow: bool = true
) -> MeshInstance3D:
	const COLS := 16
	const ROWS := 10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w := width * 0.5
	var half_h := height * 0.5
	var dim_uv2 := Vector2(width, height)

	for iy in range(ROWS):
		var v0 := float(iy) / float(ROWS)
		var v1 := float(iy + 1) / float(ROWS)
		var y0 := lerpf(half_h, -half_h, v0)
		var y1 := lerpf(half_h, -half_h, v1)
		for ix in range(COLS):
			var u0 := float(ix) / float(COLS)
			var u1 := float(ix + 1) / float(COLS)
			var x0 := lerpf(-half_w, half_w, u0)
			var x1 := lerpf(-half_w, half_w, u1)

			var p00 := Vector3(x0, y0, 0.0)
			var p10 := Vector3(x1, y0, 0.0)
			var p01 := Vector3(x0, y1, 0.0)
			var p11 := Vector3(x1, y1, 0.0)

			# CW front-facing (+Z): tri 1 (p00, p10, p11), tri 2 (p00, p11, p01)
			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.set_uv(Vector2(u0, v0))
			st.set_uv2(dim_uv2)
			st.add_vertex(p00)

			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.set_uv(Vector2(u1, v0))
			st.set_uv2(dim_uv2)
			st.add_vertex(p10)

			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.set_uv(Vector2(u1, v1))
			st.set_uv2(dim_uv2)
			st.add_vertex(p11)

			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.set_uv(Vector2(u0, v0))
			st.set_uv2(dim_uv2)
			st.add_vertex(p00)

			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.set_uv(Vector2(u1, v1))
			st.set_uv2(dim_uv2)
			st.add_vertex(p11)

			st.set_normal(Vector3(0.0, 0.0, 1.0))
			st.set_uv(Vector2(u0, v1))
			st.set_uv2(dim_uv2)
			st.add_vertex(p01)

	var mesh := st.commit()
	var flag_mat: Material = _get_flag_shader_mat()
	if flag_mat == null:
		flag_mat = make_decal_mat("vn_flag.png", false, true, 0.72)
	mesh.surface_set_material(0, flag_mat)

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = offset
	mi.extra_cull_margin = maxf(width, height) * 1.15
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mi)
	return mi


static func _make_wet_pavement_mat(
	albedo_col: Color,
	prefix: String,
	uv_scale: float,
	normal_scale: float,
	dry_roughness: float = 0.91
) -> ShaderMaterial:
	if _wet_pavement_shader == null:
		_wet_pavement_shader = load("res://shaders/wet_pavement.gdshader") as Shader
	var sm := ShaderMaterial.new()
	sm.shader = _wet_pavement_shader
	var alb := load_tex(prefix + "_albedo.png")
	var nrm := load_tex(prefix + "_normal.png")
	var rgh := load_tex(prefix + "_rough.png")
	sm.set_shader_parameter("u_has_albedo", alb != null)
	if alb != null:
		sm.set_shader_parameter("u_albedo_tex", alb)
	sm.set_shader_parameter("u_has_normal", nrm != null)
	if nrm != null:
		sm.set_shader_parameter("u_normal_tex", nrm)
	sm.set_shader_parameter("u_has_rough", rgh != null)
	if rgh != null:
		sm.set_shader_parameter("u_rough_tex", rgh)
	sm.set_shader_parameter("u_albedo_color", albedo_col)
	sm.set_shader_parameter("u_uv_scale", uv_scale)
	sm.set_shader_parameter("u_normal_scale", normal_scale)
	sm.set_shader_parameter("u_dry_roughness", dry_roughness)
	sm.set_shader_parameter("u_wet_roughness", 0.12)
	sm.set_shader_parameter("u_wetness", _current_wetness)
	# World-space triplanar wet_pavement.gdshader is 100% safe for static mesh batching!
	sm.set_meta("batchable_wet_pavement", true)
	_wet_pavement_mats.append(sm)
	return sm


static func get_mat(key: String) -> Material:
	if _mats.has(key):
		return _mats[key]

	# V4.0 Wave 1: Matte weathered dry pavement (rough 0.90-0.93, specular 0.18) + wet-reflective rain puddles (+0 Draw Calls!)
	match key:
		"concrete":
			var sm := _make_wet_pavement_mat(Color(0.76, 0.77, 0.75), "concrete_plaza", 0.22, 0.42, 0.92)
			_mats[key] = sm
			return sm
		"pier_concrete":
			var sm := _make_wet_pavement_mat(Color(0.80, 0.81, 0.80), "pier_concrete", 0.18, 0.62, 0.91)
			_mats[key] = sm
			return sm
		"concrete_dark":
			var sm := _make_wet_pavement_mat(Color(0.68, 0.70, 0.71), "pier_concrete", 0.20, 0.62, 0.92)
			_mats[key] = sm
			return sm
		"plaza":
			var sm := _make_wet_pavement_mat(Color(0.82, 0.81, 0.78), "concrete_plaza", 0.15, 0.42, 0.91)
			_mats[key] = sm
			return sm
		"road_asphalt":
			var sm := _make_wet_pavement_mat(Color(0.84, 0.85, 0.86), "asphalt_road", 0.22, 0.55, 0.92)
			_mats[key] = sm
			return sm
		"runway_asphalt":
			var sm := _make_wet_pavement_mat(Color(0.78, 0.80, 0.83), "asphalt_road", 0.16, 0.50, 0.92)
			_mats[key] = sm
			return sm
		"jog_track":
			var sm := _make_wet_pavement_mat(Color(0.78, 0.72, 0.70), "jog_track_red", 0.42, 0.48, 0.93)
			_mats[key] = sm
			return sm

	var m := StandardMaterial3D.new()
	match key:
		"white_paint":
			# V4.0 Wave 1: Matte coastal lime-wash plaster (true roughness 0.92, specular 0.15 -> ZERO plastic shine!)
			m.albedo_color = Color(0.82, 0.83, 0.81)
			apply_pbr_set(m, "stucco_white", Vector3(0.32, 0.32, 0.32), 0.18, 0.92, true, 0.15, false)
		"yellow_paint":
			m.albedo_color = Color(0.82, 0.65, 0.16)
			m.roughness = 0.84
			m.metallic_specular = 0.20
		"stucco_cream":
			m.albedo_color = Color(0.86, 0.83, 0.77)
			apply_pbr_set(m, "stucco_cream", Vector3(0.28, 0.28, 0.28), 0.24, 0.92, true, 0.15, false)
		"stucco_mint":
			m.albedo_color = Color(0.68, 0.79, 0.72)
			apply_pbr_set(m, "stucco_white", Vector3(0.28, 0.28, 0.28), 0.22, 0.92, true, 0.15, false)
		"stucco_sky":
			m.albedo_color = Color(0.67, 0.77, 0.85)
			apply_pbr_set(m, "stucco_white", Vector3(0.28, 0.28, 0.28), 0.22, 0.92, true, 0.15, false)
		"stucco_peach":
			m.albedo_color = Color(0.86, 0.76, 0.67)
			apply_pbr_set(m, "stucco_cream", Vector3(0.28, 0.28, 0.28), 0.22, 0.92, true, 0.15, false)
		"roof_red":
			m.albedo_color = Color(0.84, 0.80, 0.78)
			apply_pbr_set(m, "red_clay_roof", Vector3(0.42, 0.42, 0.42), 0.95, 0.88, true, 0.22, false)
		"roof_pagoda":
			m.albedo_color = Color(0.84, 0.76, 0.72)
			apply_pbr_set(m, "red_clay_roof", Vector3(0.48, 0.48, 0.48), 0.95, 0.87, true, 0.22, false)
		"roof_blue":
			m.albedo_color = Color(0.26, 0.48, 0.72)
			m.metallic = 0.16
			apply_pbr_set(m, "corrugated_metal", Vector3(0.34, 0.34, 0.34), 0.95, 0.68, true, 0.32, false)
		"roof_metal":
			m.albedo_color = Color(0.76, 0.80, 0.84)
			m.metallic = 0.16
			apply_pbr_set(m, "corrugated_metal", Vector3(0.30, 0.30, 0.30), 0.95, 0.66, true, 0.32, false)
		"navy_steel":
			m.albedo_color = Color(0.84, 0.88, 0.92)
			m.metallic = 0.22
			apply_pbr_set(m, "naval_steel", Vector3(0.34, 0.34, 0.34), 0.90, 0.68, true, 0.32, false)
		"camo_military":
			m.albedo_color = Color(0.92, 0.92, 0.90)
			apply_pbr_set(m, "camo_military", Vector3(0.44, 0.44, 0.44), 0.85, 1.0, true, 0.18, true)
		"crane_yellow":
			m.albedo_color = Color(0.86, 0.66, 0.18)
			m.metallic = 0.16
			apply_pbr_set(m, "corrugated_metal", Vector3(0.35, 0.35, 0.35), 0.55, 0.68, true, 0.32, false)
		"crane_blue":
			m.albedo_color = Color(0.20, 0.44, 0.68)
			m.metallic = 0.16
			apply_pbr_set(m, "naval_steel", Vector3(0.35, 0.35, 0.35), 0.65, 0.70, true, 0.32, false)
		"red_crimson":
			m.albedo_color = Color(0.70, 0.13, 0.12)
			m.roughness = 0.84
			m.metallic_specular = 0.20
		"gold":
			m.albedo_color = Color(0.88, 0.72, 0.20)
			m.roughness = 0.36
			m.metallic = 0.56
			m.metallic_specular = 0.42
		"glass_navy":
			m.albedo_color = Color(0.10, 0.24, 0.36)
			m.roughness = 0.16
			m.metallic = 0.40
			m.metallic_specular = 0.48
		"window_glow":
			m.albedo_color = Color(0.18, 0.28, 0.38)
			m.roughness = 0.22
			m.metallic = 0.18
			m.metallic_specular = 0.42
			m.emission_enabled = true
			m.emission = Color(1.0, 0.82, 0.48)
			m.emission_energy_multiplier = 0.15
		"rubber_black":
			m.albedo_color = Color(0.12, 0.13, 0.14)
			m.roughness = 0.90
			m.metallic_specular = 0.18
		"rock_breakwater":
			m.albedo_color = Color(0.84, 0.84, 0.81)
			apply_pbr_set(m, "seawall_stone", Vector3(0.24, 0.24, 0.24), 1.20, 1.0, true, 0.18, true)
		"tetrapod":
			m.albedo_color = Color(0.84, 0.83, 0.80)
			apply_pbr_set(m, "seawall_stone", Vector3(0.45, 0.45, 0.45), 1.05, 0.96, true, 0.18, true)
		"solar_panel":
			m.albedo_color = Color(0.94, 0.94, 0.96)
			m.metallic = 0.34
			apply_pbr_set(m, "solar_cell", Vector3(0.55, 0.55, 0.55), 0.90, 0.92, true, 0.48, true)
		"stainless":
			m.albedo_color = Color(0.72, 0.76, 0.80)
			m.roughness = 0.32
			m.metallic = 0.68
			m.metallic_specular = 0.45
		"wood_brown":
			m.albedo_color = Color(0.90, 0.88, 0.84)
			apply_pbr_set(m, "bark_tropical", Vector3(0.55, 0.38, 0.55), 1.15, 1.0, true, 0.16, true)
		"wood_deck":
			m.albedo_color = Color(0.90, 0.87, 0.84)
			apply_pbr_set(m, "wood_deck", Vector3(0.45, 0.45, 0.45), 1.05, 0.86, true, 0.20, false)
		"wood_interior":
			m.albedo_color = Color(1.0, 0.98, 0.95)
			apply_pbr_set(m, "wood_interior", Vector3(0.48, 0.48, 0.48), 0.95, 1.0, true, 0.22, true)
		"tile_floor_vn":
			m.albedo_color = Color(0.94, 0.94, 0.93)
			apply_pbr_set(m, "tile_floor_vn", Vector3(0.52, 0.52, 0.52), 0.85, 1.0, true, 0.26, true)
		"soil_dark":
			m.albedo_color = Color(0.28, 0.20, 0.14)
			m.roughness = 0.96
			m.metallic_specular = 0.14
		"tropical_grass":
			m.albedo_color = Color(0.84, 0.84, 0.80)
			apply_pbr_set(m, "tropical_grass", Vector3(0.16, 0.16, 0.16), 0.28, 1.0, true, 0.16, true)
		"crop_green":
			m.albedo_color = Color(0.76, 0.82, 0.70)
			apply_pbr_set(m, "tropical_grass", Vector3(0.32, 0.32, 0.32), 0.32, 1.0, true, 0.16, true)
		"court_blue":
			m.albedo_color = Color(0.18, 0.40, 0.60)
			apply_pbr_set(m, "concrete_plaza", Vector3(0.25, 0.25, 0.25), 0.50, 0.90, true, 0.18, false)
		"beacon_red":
			m.albedo_color = Color(0.95, 0.15, 0.12)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.18, 0.12)
			m.emission_energy_multiplier = 2.6
		"beacon_green":
			m.albedo_color = Color(0.12, 0.92, 0.38)
			m.emission_enabled = true
			m.emission = Color(0.15, 1.0, 0.42)
			m.emission_energy_multiplier = 2.6
		"beacon_white":
			m.albedo_color = Color(1.0, 0.98, 0.88)
			m.emission_enabled = true
			m.emission = Color(1.0, 0.96, 0.80)
			m.emission_energy_multiplier = 2.8
		"container_orange":
			m.albedo_color = Color(0.78, 0.36, 0.15)
			m.metallic = 0.16
			apply_pbr_set(m, "corrugated_metal", Vector3(0.45, 0.45, 0.45), 0.95, 0.72, true, 0.32, false)
		"container_teal":
			m.albedo_color = Color(0.15, 0.46, 0.48)
			m.metallic = 0.16
			apply_pbr_set(m, "corrugated_metal", Vector3(0.45, 0.45, 0.45), 0.95, 0.72, true, 0.32, false)
		"fishing_net":
			m.albedo_color = Color(0.14, 0.44, 0.34)
			m.roughness = 0.92
			m.metallic_specular = 0.16
		"sand_beach":
			m.albedo_color = Color(0.86, 0.85, 0.82)
			apply_pbr_set(m, "coral_sand", Vector3(0.14, 0.14, 0.14), 0.95, 1.0, true, 0.16, true)
		"wood_door":
			m.albedo_color = Color(0.68, 0.52, 0.39)
			apply_pbr_set(m, "wood_interior", Vector3(0.55, 0.55, 0.55), 0.85, 0.84, true, 0.20, false)
		"shutter_green":
			m.albedo_color = Color(0.20, 0.42, 0.35)
			m.roughness = 0.84
			m.metallic_specular = 0.20
		"bronze_temple":
			m.albedo_color = Color(0.42, 0.33, 0.20)
			m.metallic = 0.72
			m.roughness = 0.42
			m.metallic_specular = 0.42
		"granite_plinth":
			m.albedo_color = Color(0.78, 0.79, 0.79)
			apply_pbr_set(m, "concrete_plaza", Vector3(0.32, 0.32, 0.32), 0.36, 0.86, true, 0.20, false)
		"plinth_base":
			m.albedo_color = Color(0.50, 0.52, 0.51)
			apply_pbr_set(m, "pier_concrete", Vector3(0.26, 0.26, 0.26), 0.48, 0.94, true, 0.16, false)
		"trim_terracotta":
			m.albedo_color = Color(0.56, 0.21, 0.15)
			m.roughness = 0.86
			m.metallic_specular = 0.20
		"ac_offwhite":
			m.albedo_color = Color(0.78, 0.79, 0.78)
			m.metallic = 0.12
			m.roughness = 0.68
			m.metallic_specular = 0.24
		"dark_grille":
			m.albedo_color = Color(0.14, 0.16, 0.18)
			m.metallic = 0.26
			m.roughness = 0.78
			m.metallic_specular = 0.24
		_:
			m.albedo_color = Color(0.72, 0.72, 0.70)
			m.roughness = 0.88
			m.metallic_specular = 0.20

	m.set_meta("dry_roughness", m.roughness)
	_mats[key] = m
	return m


static func update_night_window_glow(night_factor: float) -> void:
	var wm := get_mat("window_glow") as StandardMaterial3D
	if wm != null:
		wm.emission_energy_multiplier = lerpf(0.05, 1.85, clampf(night_factor, 0.0, 1.0))


## V3.0 Wave 4: Smoothly drives wet PBR reflectivity, puddle masks & raindrop ripples across all shared paved materials!
static func update_wet_surfaces(
	wetness: float,
	rain_factor: float = 0.0,
	night_factor: float = 0.0,
	time_sec: float = 0.0,
	horizon_col: Color = Color(0.48, 0.68, 0.84),
	zenith_col: Color = Color(0.075, 0.25, 0.56),
	sun_dir: Vector3 = Vector3(0.85, 0.28, -0.44),
	sun_col: Color = Color(1.0, 0.92, 0.78)
) -> void:
	var w := clampf(wetness, 0.0, 1.0)
	_current_wetness = w
	var rf := clampf(rain_factor, 0.0, 1.0)
	var nf := clampf(night_factor, 0.0, 1.0)
	for sm in _wet_pavement_mats:
		if sm == null:
			continue
		sm.set_shader_parameter("u_wetness", w)
		sm.set_shader_parameter("u_rain_factor", rf)
		sm.set_shader_parameter("u_night_factor", nf)
		sm.set_shader_parameter("u_time", time_sec)
		sm.set_shader_parameter("u_horizon_color", horizon_col)
		sm.set_shader_parameter("u_zenith_color", zenith_col)
		sm.set_shader_parameter("u_sun_dir", sun_dir)
		sm.set_shader_parameter("u_sun_color", sun_col)
	# Also subtly dampen coastal breakwater rocks, tetrapods & granite plinths while preserving exact dry roughness!
	for std_key: String in WET_STD_DRY_ROUGH.keys():
		if _mats.has(std_key) and _mats[std_key] is StandardMaterial3D:
			var m := _mats[std_key] as StandardMaterial3D
			var default_r: float = float(WET_STD_DRY_ROUGH[std_key])
			if not m.has_meta("dry_roughness"):
				m.set_meta("dry_roughness", default_r)
			var base_r: float = float(m.get_meta("dry_roughness", default_r))
			m.roughness = lerpf(base_r, 0.24, w)


static func add_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	node_name: String = ""
) -> Node3D:
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat

	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	if with_collider:
		var body := StaticBody3D.new()
		if not node_name.is_empty():
			body.name = node_name
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		if not node_name.is_empty():
			mi.name = node_name
		mi.position = pos
		parent.add_child(mi)
		return mi


static func add_cylinder(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = true,
	cast_shadow: bool = true,
	radial_segs: int = 12
) -> Node3D:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = radial_segs
	cm.material = mat

	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)

	if with_collider:
		var body := StaticBody3D.new()
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 0
		body.add_child(mi)

		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(top_r, bot_r)
		shape.height = height
		col.shape = shape
		body.add_child(col)
		parent.add_child(body)
		return body
	else:
		mi.position = pos
		parent.add_child(mi)
		return mi


static func add_slab(
	parent: Node3D,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	top_y: float,
	thickness: float,
	mat: Material,
	with_collider: bool = false
) -> Node3D:
	var cx := (x0 + x1) * 0.5
	var cz := (z0 + z1) * 0.5
	var sx := absf(x1 - x0)
	var sz := absf(z1 - z0)
	return add_box(
		parent,
		Vector3(cx, top_y - thickness * 0.5, cz),
		Vector3(sx, thickness, sz),
		mat,
		with_collider,
		false
	)


static func add_ramp(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	mat: Material,
	thickness: float = 0.6
) -> StaticBody3D:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, maxf(horiz_len, 0.01))

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = mid - Vector3(0.0, thickness * 0.5, 0.0)
	body.rotation = Vector3(pitch, yaw, 0.0)

	var bm := BoxMesh.new()
	bm.size = Vector3(width, thickness, slope_len + 0.4)
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bm.size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body


## Collider-only sloped transition ramp (0 extra Draw Calls!) for beveled grass-to-asphalt curbs & causeway heads.
## Bridges cleanly from `start_pos` (low edge) up to `end_pos` (high edge) across `width` meters perpendicular to slope.
static func add_collider_ramp(
	parent: Node3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	thickness: float = 0.16
) -> StaticBody3D:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if horiz_len < 0.02 or width < 0.05:
		return null
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, horiz_len)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var local_up := Basis.from_euler(Vector3(pitch, yaw, 0.0)).y
	body.position = mid - local_up * (thickness * 0.5)
	body.rotation = Vector3(pitch, yaw, 0.0)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thickness, slope_len + 0.08)
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body


## Paved slab with REAL Layer-1 top collider + beveled curb ramps (0.45m wide, 0.08-0.12m rise) on selected grass edges!
## edges_mask bitfield: 1 = -X (West), 2 = +X (East), 4 = -Z (North), 8 = +Z (South).
static func add_slab_with_beveled_curbs(
	parent: Node3D,
	x0: float,
	x1: float,
	z0: float,
	z1: float,
	top_y: float,
	thickness: float,
	mat: Material,
	base_y: float = 2.40,
	curb_w: float = 0.45,
	edges_mask: int = 15
) -> Node3D:
	var slab := add_slab(parent, x0, x1, z0, z1, top_y, thickness, mat, true)
	var rise := top_y - base_y
	if rise <= 0.015 or curb_w <= 0.05:
		return slab
	var min_x := minf(x0, x1)
	var max_x := maxf(x0, x1)
	var min_z := minf(z0, z1)
	var max_z := maxf(z0, z1)
	var cx := (min_x + max_x) * 0.5
	var cz := (min_z + max_z) * 0.5
	var sx := max_x - min_x
	var sz := max_z - min_z
	if (edges_mask & 1) != 0 and sz > 0.2:
		add_collider_ramp(parent, Vector3(min_x - curb_w, base_y, cz), Vector3(min_x, top_y, cz), sz, 0.14)
	if (edges_mask & 2) != 0 and sz > 0.2:
		add_collider_ramp(parent, Vector3(max_x + curb_w, base_y, cz), Vector3(max_x, top_y, cz), sz, 0.14)
	if (edges_mask & 4) != 0 and sx > 0.2:
		add_collider_ramp(parent, Vector3(cx, base_y, min_z - curb_w), Vector3(cx, top_y, min_z), sx, 0.14)
	if (edges_mask & 8) != 0 and sx > 0.2:
		add_collider_ramp(parent, Vector3(cx, base_y, max_z + curb_w), Vector3(cx, top_y, max_z), sx, 0.14)
	return slab


## Procedural 4-legged coastal concrete Tetrapod ArrayMesh for MultiMeshInstance3D instancing
static func build_tetrapod_mesh(scale_r: float = 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var dirs: Array[Vector3] = [
		Vector3(0.0, 1.0, 0.0).normalized(),
		Vector3(0.9428, -0.3333, 0.0).normalized(),
		Vector3(-0.4714, -0.3333, 0.8165).normalized(),
		Vector3(-0.4714, -0.3333, -0.8165).normalized(),
	]

	var segs := 6
	var r_base := 0.44 * scale_r
	var r_tip := 0.24 * scale_r
	var leg_len := 1.18 * scale_r

	for d in dirs:
		var up_ref := Vector3.FORWARD if absf(d.y) > 0.9 else Vector3.UP
		var right := d.cross(up_ref).normalized()
		var fwd := right.cross(d).normalized()
		var tip_center := d * leg_len

		for s in range(segs):
			var a0 := (float(s) / float(segs)) * TAU
			var a1 := (float(s + 1) / float(segs)) * TAU
			var dir0 := right * cos(a0) + fwd * sin(a0)
			var dir1 := right * cos(a1) + fwd * sin(a1)

			var b0 := dir0 * r_base
			var b1 := dir1 * r_base
			var t0 := tip_center + dir0 * r_tip
			var t1 := tip_center + dir1 * r_tip

			# Side quad (CW viewed from outside -> outward normals with CULL_BACK)
			st.add_vertex(b0)
			st.add_vertex(t1)
			st.add_vertex(t0)

			st.add_vertex(b0)
			st.add_vertex(b1)
			st.add_vertex(t1)

			# Tip cap triangle (outward normal along +d)
			st.add_vertex(tip_center + d * (0.06 * scale_r))
			st.add_vertex(t0)
			st.add_vertex(t1)

	st.generate_normals()
	var arr_mesh := st.commit()
	arr_mesh.surface_set_material(0, get_mat("tetrapod"))
	return arr_mesh


## Helper to build a MultiMeshInstance3D from an array of Transform3D
static func create_multimesh(
	parent: Node3D,
	node_name: String,
	mesh: Mesh,
	transforms: Array[Transform3D],
	cast_shadow: bool = false,
	vis_end: float = 0.0,
	colors: PackedColorArray = PackedColorArray(),
	auto_center: bool = true
) -> MultiMeshInstance3D:
	var centroid := Vector3.ZERO
	var do_center := auto_center and not transforms.is_empty()
	if do_center:
		var min_p: Vector3 = transforms[0].origin
		var max_p: Vector3 = transforms[0].origin
		for i in range(1, transforms.size()):
			var p: Vector3 = transforms[i].origin
			min_p = min_p.min(p)
			max_p = max_p.max(p)
		centroid = (min_p + max_p) * 0.5

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	if colors.size() == transforms.size() and colors.size() > 0:
		mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		var t: Transform3D = transforms[i]
		if do_center:
			t = Transform3D(t.basis, t.origin - centroid)
		mm.set_instance_transform(i, t)
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	if do_center:
		mmi.position = centroid
	mmi.multimesh = mm
	if not transforms.is_empty() and mesh != null:
		mmi.custom_aabb = mm.get_aabb().grow(1.5)
	mmi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	if vis_end > 0.0:
		mmi.visibility_range_end = vis_end
		mmi.visibility_range_end_margin = vis_end * 0.12
	parent.add_child(mmi)
	return mmi


## Computes combined local AABB of all MeshInstance3D descendants
static func compute_local_aabb(root: Node) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				if not has_any:
					combined = aabb
					has_any = true
				else:
					combined = combined.merge(aabb)
		for child in node.get_children():
			stack.push_back(child)
	return combined


## Normalizes imported ship GLB (scale, waterline, Metal-safe PBR, shadow off, optional LOD distance)
static func normalize_ship_glb(
	model_node: Node3D,
	target_length: float,
	waterline_y: float,
	rot_y: float = 0.0,
	visibility_end: float = 0.0
) -> void:
	model_node.rotation.y = rot_y
	var bounds := compute_local_aabb(model_node)
	var longest := maxf(bounds.size.x, bounds.size.z)
	if longest > 0.001:
		var s := target_length / longest
		model_node.scale = Vector3.ONE * s
		var center := bounds.get_center() * s
		var min_y := bounds.position.y * s
		var rotated_center := center.rotated(Vector3.UP, rot_y)
		model_node.position = Vector3(
			-rotated_center.x,
			waterline_y - min_y,
			-rotated_center.z
		)

	var stack: Array[Node] = [model_node]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if visibility_end > 0.0:
				mi.visibility_range_end = visibility_end
				mi.visibility_range_end_margin = visibility_end * 0.12
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			if mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					var src := mi.get_active_material(si)
					if src is StandardMaterial3D:
						var dup := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
						# Preserve crisp naval hull contrast (NO .lightened(0.15) washout!)
						dup.metallic = minf(dup.metallic, 0.34)
						dup.roughness = clampf(dup.roughness, 0.36, 0.85)
						dup.cull_mode = BaseMaterial3D.CULL_DISABLED
						mi.set_surface_override_material(si, dup)
		for child in node.get_children():
			stack.push_back(child)


## Appends an opaque box into ArrayOccluder3D vertex/index buffers for hardware occlusion culling
static func append_occluder_box(
	verts: PackedVector3Array,
	indices: PackedInt32Array,
	center: Vector3,
	size: Vector3
) -> void:
	var base := verts.size()
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5

	verts.append(center + Vector3(-hx, -hy, -hz))
	verts.append(center + Vector3( hx, -hy, -hz))
	verts.append(center + Vector3( hx,  hy, -hz))
	verts.append(center + Vector3(-hx,  hy, -hz))
	verts.append(center + Vector3(-hx, -hy,  hz))
	verts.append(center + Vector3( hx, -hy,  hz))
	verts.append(center + Vector3( hx,  hy,  hz))
	verts.append(center + Vector3(-hx,  hy,  hz))

	var box_tris: PackedInt32Array = [
		0, 1, 2, 0, 2, 3, # -Z (CW outward)
		4, 6, 5, 4, 7, 6, # +Z (CW outward)
		0, 5, 1, 0, 4, 5, # -Y (CW outward)
		3, 6, 7, 3, 2, 6, # +Y (CW outward)
		0, 7, 4, 0, 3, 7, # -X (CW outward)
		1, 6, 2, 1, 5, 6, # +X (CW outward)
	]
	for idx in box_tris:
		indices.append(base + idx)


# ==============================================================================
# PHASE 3 REUSABLE ARCHITECTURAL HELPERS (0 Dynamic Lights, Metal 60 FPS PBR)
# ==============================================================================

static func _st_add_tri_outward(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	outward_hint: Vector3,
	uv_a: Vector2 = Vector2.ZERO,
	uv_b: Vector2 = Vector2(1.0, 0.0),
	uv_c: Vector2 = Vector2(1.0, 1.0)
) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(outward_hint) >= 0.0:
		st.set_uv(uv_a)
		st.add_vertex(a)
		st.set_uv(uv_b)
		st.add_vertex(b)
		st.set_uv(uv_c)
		st.add_vertex(c)
	else:
		st.set_uv(uv_a)
		st.add_vertex(a)
		st.set_uv(uv_c)
		st.add_vertex(c)
		st.set_uv(uv_b)
		st.add_vertex(b)


static func _st_add_quad_outward(
	st: SurfaceTool,
	p00: Vector3,
	p10: Vector3,
	p11: Vector3,
	p01: Vector3,
	outward_hint: Vector3,
	uv00: Vector2 = Vector2(0.0, 0.0),
	uv10: Vector2 = Vector2(1.0, 0.0),
	uv11: Vector2 = Vector2(1.0, 1.0),
	uv01: Vector2 = Vector2(0.0, 1.0)
) -> void:
	_st_add_tri_outward(st, p00, p10, p11, outward_hint, uv00, uv10, uv11)
	_st_add_tri_outward(st, p00, p11, p01, outward_hint, uv00, uv11, uv01)


static func _add_beam_between(
	parent: Node3D,
	a: Vector3,
	b: Vector3,
	thickness_w: float,
	thickness_h: float,
	mat: Material,
	cast_shadow: bool = false
) -> MeshInstance3D:
	var diff := b - a
	var length := diff.length()
	if length < 0.01:
		return null
	var bm := BoxMesh.new()
	bm.size = Vector3(thickness_w, thickness_h, length)
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = (a + b) * 0.5
	var dir := diff / length
	var up_ref := Vector3.RIGHT if absf(dir.y) > 0.96 else Vector3.UP
	var x_axis := up_ref.cross(dir).normalized()
	var y_axis := dir.cross(x_axis).normalized()
	mi.basis = Basis(x_axis, y_axis, dir)
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(mi)
	return mi


## Grounded architectural plinth skirt, horizontal floor band & 4 corner pilasters (no flat boxy edges)
static func add_building_trim(
	parent: Node3D,
	width: float,
	height: float,
	depth: float,
	trim_mat: Material = null,
	plinth_h: float = 0.52,
	mid_band_y: float = -1.0
) -> Node3D:
	var grp := Node3D.new()
	parent.add_child(grp)
	var m_plinth := get_mat("plinth_base")
	var m_trim := trim_mat if trim_mat != null else get_mat("white_paint")

	# Grounded concrete plinth base skirt (+0.08m relief around perimeter)
	add_box(grp, Vector3(0.0, plinth_h * 0.5, 0.0), Vector3(width + 0.18, plinth_h, depth + 0.18), m_plinth, false, false)
	# Upper cornice molding right below eave line
	add_box(grp, Vector3(0.0, height - 0.14, 0.0), Vector3(width + 0.24, 0.24, depth + 0.24), m_trim, false, false)
	# Optional 2nd-floor horizontal belt course
	if mid_band_y > 0.5 and mid_band_y < height - 0.5:
		add_box(grp, Vector3(0.0, mid_band_y, 0.0), Vector3(width + 0.22, 0.20, depth + 0.22), m_trim, false, false)
	# 4 vertical corner pilasters framing the facade
	var hx := width * 0.5
	var hz := depth * 0.5
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add_box(grp, Vector3(sx * hx, height * 0.5, sz * hz), Vector3(0.32, height, 0.32), m_trim, false, false)
	return grp


## Pitched 2-slope Vietnamese gable roof with overhanging eaves, thick rafters, gable end walls & ridge cap
static func add_pitched_gable_roof(
	parent: Node3D,
	pos: Vector3,
	width: float,
	depth: float,
	ridge_h: float,
	roof_mat: Material,
	wall_mat: Material,
	overhang: float = 0.78,
	along_x: bool = true,
	cast_shadow: bool = true
) -> Node3D:
	var roof := Node3D.new()
	roof.position = pos
	if not along_x:
		roof.rotation.y = PI * 0.5
	parent.add_child(roof)

	var span_x := width if along_x else depth
	var span_z := depth if along_x else width
	var hx := span_x * 0.5 + overhang
	var hz := span_z * 0.5 + overhang
	var wall_hx := span_x * 0.5
	var wall_hz := span_z * 0.5
	var slab_t := 0.16
	var eave_drop := -0.08

	# Solid pitched roof slopes (top tiled faces + underside soffit + edge fascia)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var top_w := Vector3(-hx, ridge_h, 0.0)
	var top_e := Vector3( hx, ridge_h, 0.0)
	var se_w := Vector3(-hx, eave_drop,  hz)
	var se_e := Vector3( hx, eave_drop,  hz)
	var ne_w := Vector3(-hx, eave_drop, -hz)
	var ne_e := Vector3( hx, eave_drop, -hz)

	var drop_v := Vector3(0.0, -slab_t, 0.0)
	# South & North outer tiled slopes
	_st_add_quad_outward(st, top_w, top_e, se_e, se_w, Vector3(0.0, hz, ridge_h), Vector2(0, 0), Vector2(hx * 0.5, 0), Vector2(hx * 0.5, hz * 0.5), Vector2(0, hz * 0.5))
	_st_add_quad_outward(st, top_e, top_w, ne_w, ne_e, Vector3(0.0, hz, -ridge_h), Vector2(0, 0), Vector2(hx * 0.5, 0), Vector2(hx * 0.5, hz * 0.5), Vector2(0, hz * 0.5))
	# Underside roof planes (so eaves are solid from below)
	_st_add_quad_outward(st, top_w + drop_v, top_e + drop_v, se_e + drop_v, se_w + drop_v, Vector3(0.0, -1.0, -0.3))
	_st_add_quad_outward(st, top_e + drop_v, top_w + drop_v, ne_w + drop_v, ne_e + drop_v, Vector3(0.0, -1.0,  0.3))
	# Eave & gable fascia rim edges
	_st_add_quad_outward(st, se_w, se_e, se_e + drop_v, se_w + drop_v, Vector3(0.0, 0.0,  1.0))
	_st_add_quad_outward(st, ne_e, ne_w, ne_w + drop_v, ne_e + drop_v, Vector3(0.0, 0.0, -1.0))
	_st_add_quad_outward(st, top_w, se_w, se_w + drop_v, top_w + drop_v, Vector3(-1.0, 0.0, 0.0))
	_st_add_quad_outward(st, ne_w, top_w, top_w + drop_v, ne_w + drop_v, Vector3(-1.0, 0.0, 0.0))
	_st_add_quad_outward(st, se_e, top_e, top_e + drop_v, se_e + drop_v, Vector3( 1.0, 0.0, 0.0))
	_st_add_quad_outward(st, top_e, ne_e, ne_e + drop_v, top_e + drop_v, Vector3( 1.0, 0.0, 0.0))

	st.generate_normals()
	var roof_mesh := _commit_with_cpu_arrays(st, roof_mat)
	var roof_mi := MeshInstance3D.new()
	roof_mi.mesh = roof_mesh
	roof_mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	roof.add_child(roof_mi)

	# Triangular gable end walls (recessed cleanly at +-wall_hx)
	var st_g := SurfaceTool.new()
	st_g.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gw_top := Vector3(-wall_hx, ridge_h - 0.08, 0.0)
	var gw_s := Vector3(-wall_hx, -0.05,  wall_hz)
	var gw_n := Vector3(-wall_hx, -0.05, -wall_hz)
	var ge_top := Vector3( wall_hx, ridge_h - 0.08, 0.0)
	var ge_s := Vector3( wall_hx, -0.05,  wall_hz)
	var ge_n := Vector3( wall_hx, -0.05, -wall_hz)
	_st_add_tri_outward(st_g, gw_top, gw_n, gw_s, Vector3(-1.0, 0.0, 0.0))
	_st_add_tri_outward(st_g, ge_top, ge_s, ge_n, Vector3( 1.0, 0.0, 0.0))
	st_g.generate_normals()
	var gable_mesh := _commit_with_cpu_arrays(st_g, wall_mat)
	var gable_mi := MeshInstance3D.new()
	gable_mi.mesh = gable_mesh
	gable_mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	roof.add_child(gable_mi)

	# Molded ridge cap beam + clean white eave fascia strips
	var m_ridge := get_mat("trim_terracotta") if roof_mat == get_mat("roof_red") or roof_mat == get_mat("roof_pagoda") else get_mat("white_paint")
	add_box(roof, Vector3(0.0, ridge_h + 0.07, 0.0), Vector3(hx * 2.0 + 0.14, 0.22, 0.28), m_ridge, false, false)
	var m_fascia := get_mat("white_paint")
	add_box(roof, Vector3(0.0, eave_drop - 0.09,  hz + 0.02), Vector3(hx * 2.0 + 0.04, 0.18, 0.08), m_fascia, false, false)
	add_box(roof, Vector3(0.0, eave_drop - 0.09, -hz - 0.02), Vector3(hx * 2.0 + 0.04, 0.18, 0.08), m_fascia, false, false)
	return roof


## 4-slope authentic Vietnamese hipped tiled roof with overhanging eaves, soffit, hip ribs & ridge finials
static func add_hip_roof(
	parent: Node3D,
	pos: Vector3,
	width: float,
	depth: float,
	ridge_h: float,
	roof_mat: Material,
	overhang: float = 0.88,
	cast_shadow: bool = true
) -> Node3D:
	var roof := Node3D.new()
	roof.position = pos
	var rot_swap := depth > width
	if rot_swap:
		roof.rotation.y = PI * 0.5
	parent.add_child(roof)

	var major := maxf(width, depth)
	var minor := minf(width, depth)
	var hx := major * 0.5 + overhang
	var hz := minor * 0.5 + overhang
	var rx := maxf(hx - hz * 0.85, 0.35)
	var eave_y := -0.06
	var soffit_y := eave_y - 0.16

	var rw := Vector3(-rx, ridge_h, 0.0)
	var re := Vector3( rx, ridge_h, 0.0)
	var c_nw := Vector3(-hx, eave_y, -hz)
	var c_ne := Vector3( hx, eave_y, -hz)
	var c_se := Vector3( hx, eave_y,  hz)
	var c_sw := Vector3(-hx, eave_y,  hz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 4 outward roof slopes
	_st_add_quad_outward(st, rw, re, c_se, c_sw, Vector3(0.0, hz,  ridge_h))
	_st_add_quad_outward(st, re, rw, c_nw, c_ne, Vector3(0.0, hz, -ridge_h))
	_st_add_tri_outward(st, re, c_ne, c_se, Vector3( ridge_h, hx - rx, 0.0))
	_st_add_tri_outward(st, rw, c_sw, c_nw, Vector3(-ridge_h, hx - rx, 0.0))
	# Thin vertical eave edge rim
	var drop := Vector3(0.0, -0.16, 0.0)
	_st_add_quad_outward(st, c_sw, c_se, c_se + drop, c_sw + drop, Vector3(0.0, 0.0,  1.0))
	_st_add_quad_outward(st, c_ne, c_nw, c_nw + drop, c_ne + drop, Vector3(0.0, 0.0, -1.0))
	_st_add_quad_outward(st, c_se, c_ne, c_ne + drop, c_se + drop, Vector3( 1.0, 0.0, 0.0))
	_st_add_quad_outward(st, c_nw, c_sw, c_sw + drop, c_nw + drop, Vector3(-1.0, 0.0, 0.0))
	st.generate_normals()

	var roof_mesh := _commit_with_cpu_arrays(st, roof_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = roof_mesh
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	roof.add_child(mi)

	# Crisp underside white eave soffit slab (zero gaps under overhang!)
	add_box(roof, Vector3(0.0, soffit_y + 0.05, 0.0), Vector3(hx * 2.0 - 0.06, 0.12, hz * 2.0 - 0.06), get_mat("white_paint"), false, false)

	# Molded ridge cap + 4 diagonal hip rib caps + ridge end finials
	var m_trim := get_mat("trim_terracotta") if (roof_mat == get_mat("roof_red") or roof_mat == get_mat("roof_pagoda")) else get_mat("white_paint")
	add_box(roof, Vector3(0.0, ridge_h + 0.07, 0.0), Vector3(rx * 2.0 + 0.28, 0.22, 0.28), m_trim, false, false)
	add_box(roof, Vector3(-rx - 0.08, ridge_h + 0.22, 0.0), Vector3(0.24, 0.24, 0.24), m_trim, false, false)
	add_box(roof, Vector3( rx + 0.08, ridge_h + 0.22, 0.0), Vector3(0.24, 0.24, 0.24), m_trim, false, false)
	_add_beam_between(roof, rw + Vector3(0, 0.05, 0), c_sw + Vector3(0, 0.05, 0), 0.18, 0.16, m_trim, false)
	_add_beam_between(roof, rw + Vector3(0, 0.05, 0), c_nw + Vector3(0, 0.05, 0), 0.18, 0.16, m_trim, false)
	_add_beam_between(roof, re + Vector3(0, 0.05, 0), c_se + Vector3(0, 0.05, 0), 0.18, 0.16, m_trim, false)
	_add_beam_between(roof, re + Vector3(0, 0.05, 0), c_ne + Vector3(0, 0.05, 0), 0.18, 0.16, m_trim, false)
	return roof


static func _eval_pagoda_point(side_idx: int, s: float, t: float, hx: float, hz: float, rx: float, height: float, curve_lift: float) -> Vector3:
	var xb := 0.0
	var zb := 0.0
	match side_idx:
		0: # South (+Z)
			xb = lerpf(s * rx, s * hx, t)
			zb = lerpf(0.0, hz, t)
		1: # North (-Z)
			xb = lerpf(s * rx, s * hx, t)
			zb = lerpf(0.0, -hz, t)
		2: # East (+X)
			xb = lerpf(rx, hx, t)
			zb = lerpf(0.0, s * hz, t)
		3: # West (-X)
			xb = lerpf(-rx, -hx, t)
			zb = lerpf(0.0, s * hz, t)
	var corner := pow(absf(s), 2.5) * pow(t, 1.85)
	var flare := 1.0 + 0.075 * corner
	var yb := height * pow(1.0 - t, 1.55) + curve_lift * corner
	return Vector3(xb * flare, yb, zb * flare)


## Authentic Vietnamese curved temple roof ("mai dao cong") with upturned sweeping corners,
## dark-wood underside soffit, curved hip ribs & golden lotus ridge finials!
static func add_curved_pagoda_roof(
	parent: Node3D,
	pos: Vector3,
	width: float,
	depth: float,
	height: float,
	roof_mat: Material = null,
	overhang: float = 1.45,
	curve_lift: float = 0.78,
	cast_shadow: bool = true,
	with_ridge_finials: bool = true
) -> Node3D:
	var roof := Node3D.new()
	roof.position = pos
	var rot_swap := depth > width
	if rot_swap:
		roof.rotation.y = PI * 0.5
	parent.add_child(roof)

	var r_mat := roof_mat if roof_mat != null else get_mat("roof_pagoda")
	var m_soffit := get_mat("wood_door")
	var m_gold := get_mat("gold")
	var m_trim := get_mat("trim_terracotta")

	var major := maxf(width, depth)
	var minor := minf(width, depth)
	var hx := major * 0.5 + overhang
	var hz := minor * 0.5 + overhang
	var rx := maxf(hx - hz * 0.82, 0.45)

	const U_SEGS := 10
	const T_SEGS := 6
	var soffit_off := Vector3(0.0, -0.18, 0.0)

	var st_top := SurfaceTool.new()
	st_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_bot := SurfaceTool.new()
	st_bot.begin(Mesh.PRIMITIVE_TRIANGLES)

	var side_hints: Array[Vector3] = [
		Vector3(0.0, 0.7,  0.8),
		Vector3(0.0, 0.7, -0.8),
		Vector3( 0.8, 0.7, 0.0),
		Vector3(-0.8, 0.7, 0.0),
	]

	for side_idx in range(4):
		var hint := side_hints[side_idx]
		for ti in range(T_SEGS):
			var t0 := float(ti) / float(T_SEGS)
			var t1 := float(ti + 1) / float(T_SEGS)
			for ui in range(U_SEGS):
				var s0 := lerpf(-1.0, 1.0, float(ui) / float(U_SEGS))
				var s1 := lerpf(-1.0, 1.0, float(ui + 1) / float(U_SEGS))

				var p00 := _eval_pagoda_point(side_idx, s0, t0, hx, hz, rx, height, curve_lift)
				var p10 := _eval_pagoda_point(side_idx, s1, t0, hx, hz, rx, height, curve_lift)
				var p11 := _eval_pagoda_point(side_idx, s1, t1, hx, hz, rx, height, curve_lift)
				var p01 := _eval_pagoda_point(side_idx, s0, t1, hx, hz, rx, height, curve_lift)

				var uv00 := Vector2((s0 + 1.0) * 1.4, t0 * 2.2)
				var uv10 := Vector2((s1 + 1.0) * 1.4, t0 * 2.2)
				var uv11 := Vector2((s1 + 1.0) * 1.4, t1 * 2.2)
				var uv01 := Vector2((s0 + 1.0) * 1.4, t1 * 2.2)

				_st_add_quad_outward(st_top, p00, p10, p11, p01, hint, uv00, uv10, uv11, uv01)
				_st_add_quad_outward(st_bot, p00 + soffit_off, p10 + soffit_off, p11 + soffit_off, p01 + soffit_off, -hint, uv00, uv10, uv11, uv01)

				# Outer eave rim closing top & dark-wood soffit seamlessly
				if ti == T_SEGS - 1:
					var rim_hint := Vector3(hint.x, 0.0, hint.z).normalized()
					_st_add_quad_outward(st_bot, p01, p11, p11 + soffit_off, p01 + soffit_off, rim_hint)

	st_top.generate_normals()
	var top_mesh := _commit_with_cpu_arrays(st_top, r_mat)
	var top_mi := MeshInstance3D.new()
	top_mi.mesh = top_mesh
	top_mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	roof.add_child(top_mi)

	st_bot.generate_normals()
	var bot_mesh := _commit_with_cpu_arrays(st_bot, m_soffit)
	var bot_mi := MeshInstance3D.new()
	bot_mi.mesh = bot_mesh
	bot_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roof.add_child(bot_mi)

	# 4 Swept corner hip ribs ("bo chay" curving upward into ornate upturned corner tips!)
	var hip_specs: Array[Array] = [[0, -1.0], [0, 1.0], [1, -1.0], [1, 1.0]]
	for hs in hip_specs:
		var s_idx: int = hs[0]
		var s_val: float = hs[1]
		var prev_p := _eval_pagoda_point(s_idx, s_val, 0.0, hx, hz, rx, height, curve_lift) + Vector3(0.0, 0.06, 0.0)
		for k in range(1, 6):
			var tk := float(k) / 5.0
			var cur_p := _eval_pagoda_point(s_idx, s_val, tk, hx, hz, rx, height, curve_lift) + Vector3(0.0, 0.06, 0.0)
			_add_beam_between(roof, prev_p, cur_p, 0.18, 0.16, m_trim, false)
			prev_p = cur_p
		# Upturned golden/terracotta corner blade tip ("dau dao")
		var tip_dir := Vector3(prev_p.x, 0.0, prev_p.z).normalized()
		var tip_end := prev_p + tip_dir * 0.42 + Vector3(0.0, 0.46, 0.0)
		_add_beam_between(roof, prev_p, tip_end, 0.14, 0.16, m_gold, false)

	# Central pagoda ridge beam ("bo noc") + golden end scrolls & center lotus pearl finial
	if with_ridge_finials:
		add_box(roof, Vector3(0.0, height + 0.12, 0.0), Vector3(rx * 2.0 + 0.36, 0.28, 0.30), m_trim, false, false)
		add_box(roof, Vector3(0.0, height + 0.28, 0.0), Vector3(rx * 2.0 + 0.16, 0.10, 0.16), m_gold, false, false)
		# Upturned traditional dragon-tail ridge end crests
		for ex in [-1.0, 1.0]:
			add_box(roof, Vector3(ex * (rx + 0.16), height + 0.40, 0.0), Vector3(0.24, 0.44, 0.22), m_gold, false, false)
			add_box(roof, Vector3(ex * (rx + 0.30), height + 0.56, 0.0), Vector3(0.20, 0.24, 0.18), m_trim, false, false)
		# Center sacred golden pearl / lotus crest ("hoa sen dinh mai")
		add_cylinder(roof, Vector3(0.0, height + 0.46, 0.0), 0.18, 0.28, 0.30, m_gold, false, false, 10)
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		sm.radial_segments = 10
		sm.rings = 6
		sm.material = m_gold
		orb.mesh = sm
		orb.position = Vector3(0.0, height + 0.72, 0.0)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		roof.add_child(orb)
	return roof


## Recessed framed doorway with jambs, lintel, transom glass, brass handles, optional canopy & steps.
## Placed flush on exterior wall (+Z outward after rot_y). Strictly non-colliding so InteriorManager doors stay 100% clear!
static func add_framed_doorway(
	parent: Node3D,
	pos: Vector3,
	rot_y: float = 0.0,
	width: float = 2.0,
	height: float = 2.55,
	double_door: bool = true,
	style: String = "wood",
	add_canopy: bool = true,
	add_steps: bool = true,
	step_depth: float = 0.52
) -> Node3D:
	var door := Node3D.new()
	door.position = pos
	door.rotation.y = rot_y
	parent.add_child(door)

	var m_frame := get_mat("white_paint")
	var m_gold := get_mat("gold")
	var m_glass := get_mat("window_glow")
	var m_conc := get_mat("granite_plinth")
	var m_leaf: Material
	match style:
		"glass":
			m_leaf = get_mat("glass_navy")
		"steel":
			m_leaf = get_mat("navy_steel")
		"temple":
			m_leaf = get_mat("red_crimson")
			m_frame = get_mat("wood_door")
		_:
			m_leaf = get_mat("wood_door")

	var jamb_w := 0.14
	var jamb_d := 0.16
	var leaf_h := height - 0.34 # Leave room for top glazed transom fanlight
	var base_y := 0.12 if add_steps else 0.02

	# Outer recessed casing (left jamb, right jamb, heavy top lintel header)
	add_box(door, Vector3(-width * 0.5 - jamb_w * 0.5, base_y + height * 0.5, jamb_d * 0.5), Vector3(jamb_w, height, jamb_d), m_frame, false, false)
	add_box(door, Vector3( width * 0.5 + jamb_w * 0.5, base_y + height * 0.5, jamb_d * 0.5), Vector3(jamb_w, height, jamb_d), m_frame, false, false)
	add_box(door, Vector3(0.0, base_y + height + 0.09, jamb_d * 0.62), Vector3(width + jamb_w * 2.0 + 0.18, 0.18, jamb_d + 0.06), m_frame, false, false)
	# Transom mullion bar & glowing transom fanlight glass above door leaf
	add_box(door, Vector3(0.0, base_y + leaf_h + 0.04, jamb_d * 0.45), Vector3(width, 0.08, 0.10), m_frame, false, false)
	add_box(door, Vector3(0.0, base_y + leaf_h + 0.21, 0.045), Vector3(width - 0.06, 0.26, 0.04), m_glass, false, false)

	# Door leaf panel(s) recessed inside jamb depth (z = 0.045 vs jamb outer z = 0.16 -> authentic shadow reveal!)
	if double_door:
		var lw := width * 0.5 - 0.03
		for sx: float in [-1.0, 1.0]:
			var lx: float = sx * (width * 0.25)
			add_box(door, Vector3(lx, base_y + leaf_h * 0.5, 0.055), Vector3(lw, leaf_h, 0.055), m_leaf, false, false)
			# Upper glass inset lite on each door leaf (or carved gold frame on temple doors)
			if style == "temple":
				add_box(door, Vector3(lx, base_y + leaf_h * 0.58, 0.092), Vector3(lw * 0.64, leaf_h * 0.42, 0.025), m_gold, false, false)
			elif style != "steel":
				add_box(door, Vector3(lx, base_y + leaf_h * 0.66, 0.090), Vector3(lw * 0.60, leaf_h * 0.36, 0.024), m_glass, false, false)
			# Brass vertical door handle
			add_box(door, Vector3(sx * 0.11, base_y + 1.02, 0.115), Vector3(0.035, 0.24, 0.05), m_gold, false, false)
		# Center astragal trim strip
		add_box(door, Vector3(0.0, base_y + leaf_h * 0.5, 0.088), Vector3(0.05, leaf_h, 0.035), m_frame, false, false)
	else:
		add_box(door, Vector3(0.0, base_y + leaf_h * 0.5, 0.055), Vector3(width - 0.04, leaf_h, 0.055), m_leaf, false, false)
		if style != "steel":
			add_box(door, Vector3(0.0, base_y + leaf_h * 0.66, 0.090), Vector3(width * 0.56, leaf_h * 0.36, 0.024), m_glass, false, false)
		add_box(door, Vector3(width * 0.34, base_y + 1.02, 0.115), Vector3(0.035, 0.24, 0.05), m_gold, false, false)

	# Low 2-tier concrete/granite entry steps (visual only, <= step_depth so zero door collider blockage!)
	if add_steps:
		var sd := clampf(step_depth, 0.32, 0.72)
		add_box(door, Vector3(0.0, 0.09, sd * 0.32), Vector3(width + 0.55, 0.18, sd * 0.64), m_conc, false, false)
		add_box(door, Vector3(0.0, 0.045, sd * 0.68), Vector3(width + 0.80, 0.09, sd * 0.64), m_conc, false, false)

	# Overhead sloped porch canopy & wall brackets (y > 2.75m overhead, zero collision!)
	if add_canopy:
		var cw := width + 0.95
		var cd := 1.05
		var cy := base_y + height + 0.28
		var canopy_mat := get_mat("roof_blue") if style == "glass" else (get_mat("roof_metal") if style == "steel" else get_mat("roof_red"))
		var roof_slab := add_box(door, Vector3(0.0, cy, cd * 0.48), Vector3(cw, 0.12, cd), canopy_mat, false, false)
		roof_slab.rotation.x = 0.22
		add_box(door, Vector3(0.0, cy - 0.10, cd * 0.44), Vector3(cw - 0.12, 0.08, cd * 0.88), m_frame, false, false)
		for bx in [-width * 0.46, width * 0.46]:
			var br := add_box(door, Vector3(bx, cy - 0.32, 0.34), Vector3(0.10, 0.12, 0.72), m_frame, false, false)
			br.rotation.x = -0.58
	return door


## Recessed framed architectural window with sill, lintel, mullions, night-glow glass & optional louvered shutters/awning
static func add_recessed_window(
	parent: Node3D,
	pos: Vector3,
	rot_y: float = 0.0,
	width: float = 1.65,
	height: float = 1.40,
	with_shutters: bool = true,
	with_awning: bool = false,
	shutter_mat_key: String = "shutter_green"
) -> Node3D:
	var win := Node3D.new()
	win.position = pos
	win.rotation.y = rot_y
	parent.add_child(win)

	var m_frame := get_mat("white_paint")
	var m_win := get_mat("window_glow")
	var m_shutter := get_mat(shutter_mat_key)
	var fw := 0.09

	# Outer protruding perimeter casing + deep bottom sill & top lintel
	add_box(win, Vector3(0.0, -height * 0.5 - 0.06, 0.10), Vector3(width + 0.28, 0.11, 0.20), m_frame, false, false)
	add_box(win, Vector3(0.0,  height * 0.5 + 0.06, 0.08), Vector3(width + 0.22, 0.11, 0.16), m_frame, false, false)
	add_box(win, Vector3(-width * 0.5 - fw * 0.5, 0.0, 0.065), Vector3(fw, height, 0.13), m_frame, false, false)
	add_box(win, Vector3( width * 0.5 + fw * 0.5, 0.0, 0.065), Vector3(fw, height, 0.13), m_frame, false, false)

	# Recessed night-glowing glass pane + crisp center cross mullions
	add_box(win, Vector3(0.0, 0.0, 0.032), Vector3(width - 0.02, height - 0.02, 0.035), m_win, false, false)
	add_box(win, Vector3(0.0, 0.0, 0.068), Vector3(0.055, height - 0.02, 0.045), m_frame, false, false)
	add_box(win, Vector3(0.0, height * 0.14, 0.068), Vector3(width - 0.02, 0.05, 0.045), m_frame, false, false)

	# Optional open louvered Vietnamese coastal shutters flanking left & right
	if with_shutters:
		var sw := clampf(width * 0.34, 0.36, 0.62)
		for sx: float in [-1.0, 1.0]:
			var sh_x: float = sx * (width * 0.5 + fw + sw * 0.5 + 0.02)
			add_box(win, Vector3(sh_x, 0.0, 0.06), Vector3(sw, height - 0.04, 0.055), m_shutter, false, false)
			# Subtle horizontal louver slat trim lines
			add_box(win, Vector3(sh_x, 0.0, 0.092), Vector3(sw - 0.08, 0.045, 0.02), m_frame, false, false)

	# Optional coastal sun/rain awning canopy overhead
	if with_awning:
		var awn := add_box(win, Vector3(0.0, height * 0.5 + 0.24, 0.32), Vector3(width + 0.34, 0.08, 0.62), get_mat("roof_red"), false, false)
		awn.rotation.x = 0.32
	return win


## 2nd-floor architectural balcony deck with balustrade posts, handrail & optional ground columns
static func add_balcony(
	parent: Node3D,
	pos: Vector3,
	rot_y: float = 0.0,
	width: float = 8.0,
	depth: float = 1.55,
	with_columns: bool = false,
	column_height: float = 4.2
) -> Node3D:
	var bal := Node3D.new()
	bal.position = pos
	bal.rotation.y = rot_y
	parent.add_child(bal)

	var m_white := get_mat("white_paint")
	var m_conc := get_mat("granite_plinth")
	var rail_h := 0.96

	# Balcony floor slab extending along local +Z from wall at z = 0
	add_box(bal, Vector3(0.0, 0.0, depth * 0.5), Vector3(width, 0.24, depth), m_conc, false, false)
	# Top & bottom horizontal rails (front + both return sides)
	add_box(bal, Vector3(0.0, rail_h, depth - 0.08), Vector3(width, 0.09, 0.11), m_white, false, false)
	add_box(bal, Vector3(0.0, rail_h * 0.48, depth - 0.08), Vector3(width, 0.06, 0.07), m_white, false, false)
	for sx in [-1.0, 1.0]:
		add_box(bal, Vector3(sx * (width * 0.5 - 0.06), rail_h, depth * 0.5), Vector3(0.11, 0.09, depth), m_white, false, false)
		add_box(bal, Vector3(sx * (width * 0.5 - 0.06), rail_h * 0.48, depth * 0.5), Vector3(0.07, 0.06, depth), m_white, false, false)
	# Evenly spaced balustrade vertical posts
	var post_count := maxi(int(round(width / 1.15)), 4)
	for i in range(post_count + 1):
		var px := lerpf(-width * 0.5 + 0.08, width * 0.5 - 0.08, float(i) / float(post_count))
		var is_corner := (i == 0 or i == post_count)
		var ps := 0.16 if is_corner else 0.08
		add_box(bal, Vector3(px, rail_h * 0.5, depth - 0.08), Vector3(ps, rail_h, ps), m_white, false, false)
	# Optional supporting portico columns below balcony
	if with_columns and column_height > 1.0:
		var col_n := maxi(int(round(width / 3.8)), 2)
		for i in range(col_n):
			var cx := lerpf(-width * 0.46, width * 0.46, float(i) / float(maxi(col_n - 1, 1)))
			add_cylinder(bal, Vector3(cx, -column_height * 0.5 - 0.10, depth - 0.18), 0.17, 0.20, column_height, m_white, false, false, 10)
			add_box(bal, Vector3(cx, -column_height + 0.12, depth - 0.18), Vector3(0.50, 0.26, 0.50), m_conc, false, false)
	return bal


## Wall-mounted split-AC outdoor condenser unit with fan grille, L-brackets & refrigerant pipe
static func add_ac_unit(parent: Node3D, pos: Vector3, rot_y: float = 0.0) -> Node3D:
	var ac := Node3D.new()
	ac.position = pos
	ac.rotation.y = rot_y
	parent.add_child(ac)

	var m_body := get_mat("ac_offwhite")
	var m_grille := get_mat("dark_grille")
	var m_steel := get_mat("stainless")

	# Main condenser cabinet (+Z outward from wall)
	add_box(ac, Vector3(0.0, 0.0, 0.22), Vector3(0.84, 0.56, 0.32), m_body, false, false)
	# Circular fan grille + hub on front face
	var fan := add_cylinder(ac, Vector3(-0.12, 0.0, 0.39), 0.21, 0.21, 0.03, m_grille, false, false, 12)
	fan.rotation.x = PI * 0.5
	# Side service valve cover & insulated pipe curving back into wall
	add_box(ac, Vector3(0.45, -0.08, 0.16), Vector3(0.08, 0.24, 0.12), m_grille, false, false)
	add_box(ac, Vector3(0.47, 0.12, 0.09), Vector3(0.06, 0.42, 0.06), m_body, false, false)
	# Wall L-brackets below unit
	for bx in [-0.28, 0.28]:
		add_box(ac, Vector3(bx, -0.30, 0.18), Vector3(0.05, 0.05, 0.36), m_steel, false, false)
		add_box(ac, Vector3(bx, -0.42, 0.025), Vector3(0.05, 0.28, 0.05), m_steel, false, false)
	return ac


## Iconic Vietnamese rooftop horizontal stainless-steel water tank ("bon nuoc inox") on steel cradle stand
static func add_rooftop_water_tank(parent: Node3D, pos: Vector3, rot_y: float = 0.0, scale_f: float = 1.0) -> Node3D:
	var tk := Node3D.new()
	tk.position = pos
	tk.rotation.y = rot_y
	tk.scale = Vector3.ONE * scale_f
	parent.add_child(tk)

	var m_inox := get_mat("stainless")
	var m_steel := get_mat("navy_steel")

	# Horizontal cylindrical stainless tank with domed ends & top fill lid
	var cyl := add_cylinder(tk, Vector3(0.0, 0.96, 0.0), 0.56, 0.56, 1.85, m_inox, false, false, 14)
	cyl.rotation.z = PI * 0.5
	# Subtle reinforcing ribs around stainless barrel
	for rx in [-0.55, 0.0, 0.55]:
		var rib := add_cylinder(tk, Vector3(rx, 0.96, 0.0), 0.585, 0.585, 0.06, m_inox, false, false, 14)
		rib.rotation.z = PI * 0.5
	add_cylinder(tk, Vector3(0.0, 1.56, 0.0), 0.16, 0.18, 0.12, m_steel, false, false, 10)
	# 4-leg steel cradle stand
	for lx in [-0.62, 0.62]:
		for lz in [-0.42, 0.42]:
			add_box(tk, Vector3(lx, 0.36, lz), Vector3(0.07, 0.72, 0.07), m_steel, false, false)
		add_box(tk, Vector3(lx, 0.48, 0.0), Vector3(0.07, 0.07, 0.92), m_steel, false, false)
	add_box(tk, Vector3(0.0, 0.26, -0.42), Vector3(1.30, 0.06, 0.06), m_steel, false, false)
	add_box(tk, Vector3(0.0, 0.26,  0.42), Vector3(1.30, 0.06, 0.06), m_steel, false, false)
	return tk


## Smooth draping catenary chain tube between two local points (1 draw call, non-colliding)
static func add_catenary_chain(
	parent: Node3D,
	p_start: Vector3,
	p_end: Vector3,
	sag: float = 0.32,
	segments: int = 10,
	radius: float = 0.032,
	mat: Material = null
) -> MeshInstance3D:
	var segs := maxi(segments, 4)
	var ring_segs := 6
	var pts: Array[Vector3] = []
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var p := p_start.lerp(p_end, u)
		# Parabolic catenary droop (max sag at u = 0.5, 0 at ends)
		p.y -= 4.0 * sag * u * (1.0 - u)
		pts.append(p)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array[Array] = []
	for i in range(pts.size()):
		var tang: Vector3
		if i == 0:
			tang = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tang = (pts[i] - pts[i - 1]).normalized()
		else:
			tang = (pts[i + 1] - pts[i - 1]).normalized()
		var up_ref := Vector3.RIGHT if absf(tang.y) > 0.95 else Vector3.UP
		var side := tang.cross(up_ref).normalized()
		var ortho := side.cross(tang).normalized()
		var ring: Array[Vector3] = []
		for r in range(ring_segs):
			var a := (float(r) / float(ring_segs)) * TAU
			ring.append(pts[i] + (side * cos(a) + ortho * sin(a)) * radius)
		rings.append(ring)

	for i in range(segs):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var c0 := pts[i]
		var c1 := pts[i + 1]
		for r in range(ring_segs):
			var rn := (r + 1) % ring_segs
			var a0: Vector3 = r0[r]
			var a1: Vector3 = r0[rn]
			var b1: Vector3 = r1[rn]
			var b0: Vector3 = r1[r]
			var hint := ((a0 + a1 + b0 + b1) * 0.25 - (c0 + c1) * 0.5).normalized()
			_st_add_quad_outward(st, a0, a1, b1, b0, hint)

	st.generate_normals()
	var mesh := _commit_with_cpu_arrays(st, mat if mat != null else get_mat("stainless"))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


# ==============================================================================
# V2.1 METAL 60 FPS STATIC MESH BATCHING (ZERO VULKAN/METAL GPU READBACK STALLS)
# ==============================================================================

## Commits a SurfaceTool into an ArrayMesh while keeping a temporary CPU-side copy
## of its geometry arrays so `batch_static_meshes()` NEVER calls `surface_get_arrays()`
## (which triggers synchronous Vulkan/Metal GPU->CPU buffer readback stalls!).
static func _commit_with_cpu_arrays(st: SurfaceTool, mat: Material) -> ArrayMesh:
	var arrs := st.commit_to_arrays()
	var arr_mesh := ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrs)
	if mat != null:
		arr_mesh.surface_set_material(0, mat)
	arr_mesh.set_meta("cpu_arrays", arrs)
	return arr_mesh


static func _gen_box_arrays(bm: BoxMesh) -> Array:
	var hx := bm.size.x * 0.5
	var hy := bm.size.y * 0.5
	var hz := bm.size.z * 0.5
	var v := PackedVector3Array([
		# +Z front
		Vector3(-hx,  hy,  hz), Vector3( hx,  hy,  hz), Vector3( hx, -hy,  hz), Vector3(-hx, -hy,  hz),
		# -Z back
		Vector3( hx,  hy, -hz), Vector3(-hx,  hy, -hz), Vector3(-hx, -hy, -hz), Vector3( hx, -hy, -hz),
		# +X right
		Vector3( hx,  hy,  hz), Vector3( hx,  hy, -hz), Vector3( hx, -hy, -hz), Vector3( hx, -hy,  hz),
		# -X left
		Vector3(-hx,  hy, -hz), Vector3(-hx,  hy,  hz), Vector3(-hx, -hy,  hz), Vector3(-hx, -hy, -hz),
		# +Y top
		Vector3(-hx,  hy, -hz), Vector3( hx,  hy, -hz), Vector3( hx,  hy,  hz), Vector3(-hx,  hy,  hz),
		# -Y bottom
		Vector3(-hx, -hy,  hz), Vector3( hx, -hy,  hz), Vector3( hx, -hy, -hz), Vector3(-hx, -hy, -hz),
	])
	var n := PackedVector3Array([
		Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1),
		Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1),
		Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0),
		Vector3(-1, 0, 0), Vector3(-1, 0, 0), Vector3(-1, 0, 0), Vector3(-1, 0, 0),
		Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0),
		Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(0, -1, 0),
	])
	var uv := PackedVector2Array([
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
	])
	var tan := PackedFloat32Array([
		1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,
		-1, 0, 0, 1, -1, 0, 0, 1, -1, 0, 0, 1, -1, 0, 0, 1,
		0, 0, -1, 1, 0, 0, -1, 1, 0, 0, -1, 1, 0, 0, -1, 1,
		0, 0, 1, 1,  0, 0, 1, 1,  0, 0, 1, 1,  0, 0, 1, 1,
		1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,
		1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,
	])
	var idx := PackedInt32Array([
		0, 1, 2, 0, 2, 3,
		4, 5, 6, 4, 6, 7,
		8, 9, 10, 8, 10, 11,
		12, 13, 14, 12, 14, 15,
		16, 17, 18, 16, 18, 19,
		20, 21, 22, 20, 22, 23,
	])
	var arrs: Array = []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = v
	arrs[Mesh.ARRAY_NORMAL] = n
	arrs[Mesh.ARRAY_TEX_UV] = uv
	arrs[Mesh.ARRAY_TANGENT] = tan
	arrs[Mesh.ARRAY_INDEX] = idx
	return arrs


static func _gen_quad_arrays(qm: QuadMesh) -> Array:
	if qm.orientation != PlaneMesh.FACE_Z:
		return []
	var hx := qm.size.x * 0.5
	var hy := qm.size.y * 0.5
	var c := qm.center_offset
	var arrs: Array = []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = PackedVector3Array([
		Vector3(-hx,  hy, 0.0) + c,
		Vector3( hx,  hy, 0.0) + c,
		Vector3( hx, -hy, 0.0) + c,
		Vector3(-hx, -hy, 0.0) + c,
	])
	arrs[Mesh.ARRAY_NORMAL] = PackedVector3Array([
		Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1),
	])
	arrs[Mesh.ARRAY_TEX_UV] = PackedVector2Array([
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
	])
	arrs[Mesh.ARRAY_TANGENT] = PackedFloat32Array([
		1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,  1, 0, 0, 1,
	])
	arrs[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	return arrs


static func _gen_cylinder_arrays(cm: CylinderMesh) -> Array:
	var segs := maxi(cm.radial_segments, 3)
	var rt := cm.top_radius
	var rb := cm.bottom_radius
	var hh := cm.height * 0.5
	var slope_y := (rb - rt) / maxf(cm.height, 0.0001)

	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	# Side strip (segs + 1 columns x 2 rows: top, bottom)
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var a := u * TAU
		var ca := cos(a)
		var sa := sin(a)
		var sn := Vector3(ca, slope_y, sa).normalized()
		v.append(Vector3(rt * ca,  hh, rt * sa))
		n.append(sn)
		uv.append(Vector2(u, 0.0))
		v.append(Vector3(rb * ca, -hh, rb * sa))
		n.append(sn)
		uv.append(Vector2(u, 1.0))

	for i in range(segs):
		var top0 := i * 2
		var bot0 := top0 + 1
		var top1 := top0 + 2
		var bot1 := top0 + 3
		idx.append(top0)
		idx.append(bot0)
		idx.append(top1)
		idx.append(top1)
		idx.append(bot0)
		idx.append(bot1)

	if cm.cap_top and rt > 0.0001:
		var c_idx := v.size()
		v.append(Vector3(0.0, hh, 0.0))
		n.append(Vector3.UP)
		uv.append(Vector2(0.5, 0.5))
		var ring_start := v.size()
		for i in range(segs + 1):
			var a := (float(i) / float(segs)) * TAU
			var ca := cos(a)
			var sa := sin(a)
			v.append(Vector3(rt * ca, hh, rt * sa))
			n.append(Vector3.UP)
			uv.append(Vector2(0.5 + 0.5 * ca, 0.5 + 0.5 * sa))
		for i in range(segs):
			idx.append(c_idx)
			idx.append(ring_start + i)
			idx.append(ring_start + i + 1)

	if cm.cap_bottom and rb > 0.0001:
		var c_idx := v.size()
		v.append(Vector3(0.0, -hh, 0.0))
		n.append(Vector3.DOWN)
		uv.append(Vector2(0.5, 0.5))
		var ring_start := v.size()
		for i in range(segs + 1):
			var a := (float(i) / float(segs)) * TAU
			var ca := cos(a)
			var sa := sin(a)
			v.append(Vector3(rb * ca, -hh, rb * sa))
			n.append(Vector3.DOWN)
			uv.append(Vector2(0.5 + 0.5 * ca, 0.5 - 0.5 * sa))
		for i in range(segs):
			idx.append(c_idx)
			idx.append(ring_start + i + 1)
			idx.append(ring_start + i)

	var arrs: Array = []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = v
	arrs[Mesh.ARRAY_NORMAL] = n
	arrs[Mesh.ARRAY_TEX_UV] = uv
	arrs[Mesh.ARRAY_INDEX] = idx
	return arrs


static func _gen_sphere_arrays(sm: SphereMesh) -> Array:
	var segs := maxi(sm.radial_segments, 4)
	var rings := maxi(sm.rings, 2)
	var r := sm.radius
	var hy := sm.height * 0.5
	var inv_r2 := 1.0 / maxf(r * r, 0.000001)
	var inv_y2 := 1.0 / maxf(hy * hy, 0.000001)

	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()

	var row_stride := segs + 1
	for yi in range(rings + 2):
		var vf := float(yi) / float(rings + 1)
		var phi := vf * PI
		var sp := sin(phi)
		var cp := cos(phi)
		var py := cp * hy
		var rr := sp * r
		for xi in range(segs + 1):
			var uf := float(xi) / float(segs)
			var a := uf * TAU
			var px := cos(a) * rr
			var pz := sin(a) * rr
			v.append(Vector3(px, py, pz))
			var nv := Vector3(px * inv_r2, py * inv_y2, pz * inv_r2)
			n.append(nv.normalized() if nv.length_squared() > 1e-10 else Vector3.UP)
			uv.append(Vector2(uf, vf))

	for yi in range(rings + 1):
		var r0 := yi * row_stride
		var r1 := r0 + row_stride
		for xi in range(segs):
			var p00 := r0 + xi
			var p01 := p00 + 1
			var p10 := r1 + xi
			var p11 := p10 + 1
			if yi > 0:
				idx.append(p00)
				idx.append(p10)
				idx.append(p01)
			if yi < rings:
				idx.append(p01)
				idx.append(p10)
				idx.append(p11)

	var arrs: Array = []
	arrs.resize(Mesh.ARRAY_MAX)
	arrs[Mesh.ARRAY_VERTEX] = v
	arrs[Mesh.ARRAY_NORMAL] = n
	arrs[Mesh.ARRAY_TEX_UV] = uv
	arrs[Mesh.ARRAY_INDEX] = idx
	return arrs


static func _get_cpu_mesh_arrays(src_mesh: Mesh) -> Array:
	# Strictly 100% pure-CPU geometry generation: NEVER calls RenderingServer
	# `surface_get_arrays()` OR `PrimitiveMesh.get_mesh_arrays()` (both trigger
	# ~19ms Vulkan/Metal GPU buffer readback stalls per mesh!).
	if src_mesh is BoxMesh:
		return _gen_box_arrays(src_mesh as BoxMesh)
	if src_mesh is CylinderMesh:
		return _gen_cylinder_arrays(src_mesh as CylinderMesh)
	if src_mesh is QuadMesh:
		return _gen_quad_arrays(src_mesh as QuadMesh)
	if src_mesh is SphereMesh:
		return _gen_sphere_arrays(src_mesh as SphereMesh)
	if src_mesh.has_meta("cpu_arrays"):
		var cached: Variant = src_mesh.get_meta("cpu_arrays")
		if cached is Array:
			return cached as Array
	return []


static func _compute_world_aabb_from_verts(verts: PackedVector3Array, xform: Transform3D) -> AABB:
	if verts.is_empty():
		return AABB(xform.origin, Vector3.ZERO)
	var min_v := xform * verts[0]
	var max_v := min_v
	for i in range(1, verts.size()):
		var wp := xform * verts[i]
		min_v = min_v.min(wp)
		max_v = max_v.max(wp)
	return AABB(min_v, max_v - min_v)


static func _append_arrays_transformed(
	out_verts: PackedVector3Array,
	out_norms: PackedVector3Array,
	out_uvs: PackedVector2Array,
	out_tans: PackedFloat32Array,
	out_idxs: PackedInt32Array,
	arrs: Array,
	xform: Transform3D,
	need_tangents: bool
) -> bool:
	if arrs.size() < Mesh.ARRAY_MAX:
		return false
	var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
	if not (verts_v is PackedVector3Array):
		return false
	var verts: PackedVector3Array = verts_v as PackedVector3Array
	var vcount := verts.size()
	if vcount < 3:
		return false

	var det := xform.basis.determinant()
	if absf(det) < 1e-8:
		return false
	var flip := det < 0.0
	var norm_basis := xform.basis.inverse().transposed()

	var nrms_v: Variant = arrs[Mesh.ARRAY_NORMAL]
	var has_nrm := (nrms_v is PackedVector3Array) and (nrms_v as PackedVector3Array).size() == vcount
	var nrms: PackedVector3Array = (nrms_v as PackedVector3Array) if has_nrm else PackedVector3Array()

	var uvs_v: Variant = arrs[Mesh.ARRAY_TEX_UV]
	var has_uv := (uvs_v is PackedVector2Array) and (uvs_v as PackedVector2Array).size() == vcount
	var uvs: PackedVector2Array = (uvs_v as PackedVector2Array) if has_uv else PackedVector2Array()

	var tans_v: Variant = arrs[Mesh.ARRAY_TANGENT]
	var has_tan := need_tangents and (tans_v is PackedFloat32Array) and (tans_v as PackedFloat32Array).size() == vcount * 4
	var tans: PackedFloat32Array = (tans_v as PackedFloat32Array) if has_tan else PackedFloat32Array()

	var idxs_v: Variant = arrs[Mesh.ARRAY_INDEX]
	var has_idx := (idxs_v is PackedInt32Array) and not (idxs_v as PackedInt32Array).is_empty()
	var idxs: PackedInt32Array = (idxs_v as PackedInt32Array) if has_idx else PackedInt32Array()

	var base_v := out_verts.size()
	var basis := xform.basis

	for vi in range(vcount):
		out_verts.append(xform * verts[vi])
		var nv := (norm_basis * nrms[vi]).normalized() if has_nrm else Vector3.UP
		out_norms.append(nv)
		out_uvs.append(uvs[vi] if has_uv else Vector2.ZERO)
		if need_tangents:
			var tv := Vector3.RIGHT
			var tw := 1.0
			if has_tan:
				var ti4 := vi * 4
				tv = basis * Vector3(tans[ti4], tans[ti4 + 1], tans[ti4 + 2])
				tv = tv - nv * tv.dot(nv)
				if tv.length_squared() > 1e-8:
					tv = tv.normalized()
				else:
					var ref_a := Vector3.UP if absf(nv.y) < 0.9 else Vector3.RIGHT
					tv = ref_a.cross(nv).normalized()
				tw = -tans[ti4 + 3] if flip else tans[ti4 + 3]
			else:
				var ref_b := Vector3.UP if absf(nv.y) < 0.9 else Vector3.RIGHT
				tv = ref_b.cross(nv).normalized()
				tw = -1.0 if flip else 1.0
			out_tans.append(tv.x)
			out_tans.append(tv.y)
			out_tans.append(tv.z)
			out_tans.append(tw)

	if has_idx:
		var icount := idxs.size()
		if not flip:
			for k in range(icount):
				out_idxs.append(base_v + idxs[k])
		else:
			var t := 0
			while t + 2 < icount:
				out_idxs.append(base_v + idxs[t])
				out_idxs.append(base_v + idxs[t + 2])
				out_idxs.append(base_v + idxs[t + 1])
				t += 3
	else:
		var t := 0
		while t + 2 < vcount:
			out_idxs.append(base_v + t)
			out_idxs.append(base_v + (t + 2 if flip else t + 1))
			out_idxs.append(base_v + (t + 1 if flip else t + 2))
			t += 3
	return true


static func _collect_batch_candidates(
	node: Node,
	rel_xform: Transform3D,
	out_list: Array[Dictionary]
) -> void:
	for child in node.get_children():
		if child.get_meta("no_batch", false):
			continue
		if child is MultiMeshInstance3D or child is GPUParticles3D or child is Skeleton3D or child is Label3D or child is Sprite3D or child is OccluderInstance3D:
			continue
		var next_xform := rel_xform
		if child is Node3D:
			next_xform = rel_xform * (child as Node3D).transform

		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.visible and mi.mesh != null and mi.skin == null:
				if mi.mesh is PrimitiveMesh or mi.mesh.has_meta("cpu_arrays"):
					out_list.append({
						"mi": mi,
						"xform": next_xform,
					})
		_collect_batch_candidates(child, next_xform, out_list)


## Merges all static non-animated MeshInstance3D descendants under `root_node` by Material + Shadow mode
## using 100% CPU-side indexed buffer concatenation (ZERO RenderingDevice GPU readback stalls,
## ZERO SurfaceTool.index() stalls -> <100ms total across the entire island on Vulkan & Metal!).
## Automatically places small architectural details into cast_shadow=OFF spatially-chunked batches
## with `visibility_range_end = detail_vis_end`, while leaving ALL colliders & animated pivots untouched.
static func batch_static_meshes(root_node: Node3D, detail_vis_end: float = 0.0, keep_cpu_arrays: bool = false) -> Dictionary:
	if root_node == null:
		return {"before": 0, "after": 0}

	var candidates: Array[Dictionary] = []
	_collect_batch_candidates(root_node, Transform3D.IDENTITY, candidates)
	if candidates.is_empty():
		return {"before": 0, "after": 0}

	var buckets: Dictionary = {}
	var to_consume: Array[MeshInstance3D] = []
	var consumed_count := 0

	for entry: Dictionary in candidates:
		var mi: MeshInstance3D = entry["mi"]
		var xform: Transform3D = entry["xform"]
		var src_mesh: Mesh = mi.mesh

		var mat: Material = mi.material_override
		if mat == null and mi.get_surface_override_material_count() > 0:
			mat = mi.get_surface_override_material(0)
		if mat == null:
			if src_mesh is PrimitiveMesh:
				mat = (src_mesh as PrimitiveMesh).material
			elif src_mesh.get_surface_count() > 0:
				mat = src_mesh.surface_get_material(0)
		if mat == null:
			continue
		if mat is ShaderMaterial and not bool(mat.get_meta("batchable_wet_pavement", false)):
			continue
		if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			continue

		var arrs := _get_cpu_mesh_arrays(src_mesh)
		if arrs.size() < Mesh.ARRAY_MAX:
			continue
		var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
		if not (verts_v is PackedVector3Array):
			continue
		var verts: PackedVector3Array = verts_v as PackedVector3Array
		if verts.size() < 3:
			continue

		var world_aabb := _compute_world_aabb_from_verts(verts, xform)
		var ext := world_aabb.size
		var max_dim := maxf(ext.x, maxf(ext.y, ext.z))
		var vol := ext.x * ext.y * ext.z
		var center := world_aabb.get_center()
		var radius := ext.length() * 0.5
		var is_sign := (src_mesh is QuadMesh)
		var is_detail := (detail_vis_end > 0.0) and (not is_sign) and (max_dim < 2.45) and (vol < 2.40)
		var is_outdoor_sign := (detail_vis_end > 0.0) and is_sign
		var use_spatial_vis := is_detail or is_outdoor_sign
		var bucket_vis_end := 155.0 if is_outdoor_sign else detail_vis_end

		var mat_id := mat.get_instance_id()
		var want_shadow := (not use_spatial_vis) and (mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var key := ""
		if use_spatial_vis:
			var cx := int(floor(center.x / 120.0))
			var cz := int(floor(center.z / 120.0))
			var prefix := "sgn" if is_outdoor_sign else "det"
			key = "%s_%d_%d_%d" % [prefix, mat_id, cx, cz]
		else:
			key = "maj_%d_%d" % [mat_id, 1 if want_shadow else 0]

		if not buckets.has(key):
			buckets[key] = {
				"mat": mat,
				"shadow": want_shadow,
				"is_detail": use_spatial_vis,
				"vis_end": bucket_vis_end,
				"items": [],
			}
		(buckets[key]["items"] as Array).append({
			"arrs": arrs,
			"xform": xform,
			"center": center,
			"radius": radius,
		})

		to_consume.append(mi)
		consumed_count += 1

	if buckets.is_empty():
		return {"before": 0, "after": 0}

	var batch_holder := Node3D.new()
	batch_holder.name = "StaticBatchedMeshes"
	batch_holder.set_meta("no_batch", true)
	root_node.add_child(batch_holder)

	var created_count := 0
	for key_str: String in buckets.keys():
		var b: Dictionary = buckets[key_str]
		var mat: Material = b["mat"]
		var want_shadow: bool = bool(b["shadow"])
		var is_detail: bool = bool(b["is_detail"])
		var b_vis_end: float = float(b.get("vis_end", detail_vis_end))
		var items: Array = b["items"]
		if items.is_empty():
			continue

		var centroid := Vector3.ZERO
		var max_r := 0.0
		if is_detail:
			for it: Dictionary in items:
				centroid += it["center"] as Vector3
			centroid /= float(items.size())
			for it: Dictionary in items:
				var d := (it["center"] as Vector3).distance_to(centroid) + float(it["radius"])
				max_r = maxf(max_r, d)

		var need_tangents := false
		if mat is StandardMaterial3D:
			var smat := mat as StandardMaterial3D
			need_tangents = smat.normal_enabled and not smat.uv1_triplanar
		elif mat is ShaderMaterial and bool(mat.get_meta("batchable_wet_pavement", false)):
			need_tangents = true

		var out_verts := PackedVector3Array()
		var out_norms := PackedVector3Array()
		var out_uvs := PackedVector2Array()
		var out_tans := PackedFloat32Array()
		var out_idxs := PackedInt32Array()

		var shift_xf := Transform3D(Basis.IDENTITY, -centroid)
		for it: Dictionary in items:
			var item_xf: Transform3D = (shift_xf * (it["xform"] as Transform3D)) if is_detail else (it["xform"] as Transform3D)
			_append_arrays_transformed(
				out_verts, out_norms, out_uvs, out_tans, out_idxs,
				it["arrs"] as Array, item_xf, need_tangents
			)

		if out_verts.size() < 3 or out_idxs.size() < 3:
			continue

		var mesh_arrs: Array = []
		mesh_arrs.resize(Mesh.ARRAY_MAX)
		mesh_arrs[Mesh.ARRAY_VERTEX] = out_verts
		mesh_arrs[Mesh.ARRAY_NORMAL] = out_norms
		mesh_arrs[Mesh.ARRAY_TEX_UV] = out_uvs
		if need_tangents:
			mesh_arrs[Mesh.ARRAY_TANGENT] = out_tans
		mesh_arrs[Mesh.ARRAY_INDEX] = out_idxs

		var arr_mesh := ArrayMesh.new()
		arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh_arrs)
		arr_mesh.surface_set_material(0, mat)
		if keep_cpu_arrays and not is_detail:
			arr_mesh.set_meta("cpu_arrays", mesh_arrs)

		var bmi := MeshInstance3D.new()
		bmi.name = "Batch_" + key_str
		bmi.mesh = arr_mesh
		bmi.position = centroid
		if not is_detail:
			bmi.set_meta("is_major_batch", true)
		bmi.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if want_shadow
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
		if is_detail and b_vis_end > 0.0:
			bmi.visibility_range_end = max_r + b_vis_end
			bmi.visibility_range_end_margin = b_vis_end * 0.12
			bmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		batch_holder.add_child(bmi)
		created_count += 1

	# Free/clear original static MeshInstance3D nodes while preserving all StaticBody3D colliders & children!
	for mi in to_consume:
		if not is_instance_valid(mi):
			continue
		if mi.mesh != null and mi.mesh.has_meta("cpu_arrays"):
			mi.mesh.remove_meta("cpu_arrays")
		if mi.get_child_count() == 0:
			var p := mi.get_parent()
			if p != null:
				p.remove_child(mi)
			mi.queue_free()
		else:
			mi.mesh = null
			mi.visible = false

	return {"before": consumed_count, "after": created_count}


## V3.1A: Cross-module pass merging identical-material `Batch_maj_*` meshes across sibling island modules
## into a single shared draw call per (Material, Shadow) under `target_parent` (ZERO GPU readbacks!).
static func merge_island_static_batches(source_roots: Array[Node3D], target_parent: Node3D) -> Dictionary:
	if target_parent == null or source_roots.is_empty():
		return {"before": 0, "after": 0}

	var buckets: Dictionary = {}
	var all_major_meshes: Array[MeshInstance3D] = []

	for src_root in source_roots:
		if src_root == null or not is_instance_valid(src_root):
			continue
		# Recursively locate all StaticBatchedMeshes containers (e.g., nested _fence_root / _buildings_root)
		var holders: Array[Node3D] = []
		var scan_stack: Array[Node] = [src_root]
		while not scan_stack.is_empty():
			var sn: Node = scan_stack.pop_back()
			if sn.name == "StaticBatchedMeshes" and sn is Node3D:
				holders.append(sn as Node3D)
			elif sn.get_meta("no_batch", false):
				continue
			else:
				for ch_s in sn.get_children():
					scan_stack.push_back(ch_s)

		for holder in holders:
			# Compute transform from holder into target_parent space
			var holder_xf := Transform3D.IDENTITY
			var cur: Node = holder
			while cur != null and cur != target_parent:
				if cur is Node3D:
					holder_xf = (cur as Node3D).transform * holder_xf
				cur = cur.get_parent()

			for ch in holder.get_children():
				if not (ch is MeshInstance3D):
					continue
				var mi := ch as MeshInstance3D
				if not bool(mi.get_meta("is_major_batch", false)) or mi.visibility_range_end > 0.0:
					continue
				if not (mi.mesh is ArrayMesh):
					continue
				var am := mi.mesh as ArrayMesh
				if am.get_surface_count() < 1 or not am.has_meta("cpu_arrays"):
					continue
				var mat := am.surface_get_material(0)
				if mat == null:
					continue
				all_major_meshes.append(mi)
				var want_shadow := (mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
				var key := "isl_%d_%d" % [mat.get_instance_id(), 1 if want_shadow else 0]
				if not buckets.has(key):
					buckets[key] = {
						"mat": mat,
						"shadow": want_shadow,
						"items": [],
					}
				(buckets[key]["items"] as Array).append({
					"mi": mi,
					"arrs": am.get_meta("cpu_arrays") as Array,
					"xform": holder_xf * mi.transform,
				})

	var merged_holder := Node3D.new()
	merged_holder.name = "IslandMergedMajorBatches"
	merged_holder.set_meta("no_batch", true)
	target_parent.add_child(merged_holder)

	var before_count := 0
	var after_count := 0
	for key_str: String in buckets.keys():
		var b: Dictionary = buckets[key_str]
		var items: Array = b["items"]
		if items.size() < 2:
			continue
		var mat: Material = b["mat"]
		var want_shadow: bool = bool(b["shadow"])
		var need_tangents := false
		if mat is StandardMaterial3D:
			var smat := mat as StandardMaterial3D
			need_tangents = smat.normal_enabled and not smat.uv1_triplanar
		elif mat is ShaderMaterial and bool(mat.get_meta("batchable_wet_pavement", false)):
			need_tangents = true

		var out_verts := PackedVector3Array()
		var out_norms := PackedVector3Array()
		var out_uvs := PackedVector2Array()
		var out_tans := PackedFloat32Array()
		var out_idxs := PackedInt32Array()

		for it: Dictionary in items:
			_append_arrays_transformed(
				out_verts, out_norms, out_uvs, out_tans, out_idxs,
				it["arrs"] as Array, it["xform"] as Transform3D, need_tangents
			)

		if out_verts.size() < 3 or out_idxs.size() < 3:
			continue

		var mesh_arrs: Array = []
		mesh_arrs.resize(Mesh.ARRAY_MAX)
		mesh_arrs[Mesh.ARRAY_VERTEX] = out_verts
		mesh_arrs[Mesh.ARRAY_NORMAL] = out_norms
		mesh_arrs[Mesh.ARRAY_TEX_UV] = out_uvs
		if need_tangents:
			mesh_arrs[Mesh.ARRAY_TANGENT] = out_tans
		mesh_arrs[Mesh.ARRAY_INDEX] = out_idxs

		var arr_mesh := ArrayMesh.new()
		arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh_arrs)
		arr_mesh.surface_set_material(0, mat)

		var bmi := MeshInstance3D.new()
		bmi.name = "Merged_" + key_str
		bmi.mesh = arr_mesh
		bmi.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if want_shadow
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
		merged_holder.add_child(bmi)
		after_count += 1

		for it: Dictionary in items:
			var old_mi: MeshInstance3D = it["mi"] as MeshInstance3D
			if is_instance_valid(old_mi):
				if old_mi.mesh != null and old_mi.mesh.has_meta("cpu_arrays"):
					old_mi.mesh.remove_meta("cpu_arrays")
				var p := old_mi.get_parent()
				if p != null:
					p.remove_child(old_mi)
				old_mi.queue_free()
				before_count += 1

	# Free any remaining cpu_arrays metadata on unmerged single-module batches (0 RAM overhead!)
	for mi in all_major_meshes:
		if is_instance_valid(mi) and mi.mesh != null and mi.mesh.has_meta("cpu_arrays"):
			mi.mesh.remove_meta("cpu_arrays")

	return {"before": before_count, "after": after_count}
