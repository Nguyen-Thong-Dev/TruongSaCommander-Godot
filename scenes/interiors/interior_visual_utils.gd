extends RefCounted
class_name InteriorVisualUtils

## Shared V2.0 Phase 4 Interior Lighting, Real Soft Shadows, Scenic Coastal Windows,
## PBR Materials, Artwork Frames, Ceiling Fans & Indoor Plants Toolkit.
## - ZERO empty/fake LightmapGI nodes!
## - Real Dual-Paraboloid Soft-Shadow OmniLight3D / SpotLight3D (GPU has full headroom indoors
##   since InteriorManager isolates the entire exterior world!)
## - Shared live-synced Scenic Coastal Window materials + daytime angled sunbeam shafts
##   automatically updated by InteriorManager._process() -> 0 leaks, 0 per-frame allocations!

static var _window_mats: Dictionary = {} # int variant -> ShaderMaterial
static var _sunbeam_mat: ShaderMaterial = null
static var _indoor_leaf_mat: StandardMaterial3D = null


static func get_scenic_window_mat(view_variant: int = 0) -> ShaderMaterial:
	var v := clampi(view_variant, 0, 2)
	if _window_mats.has(v):
		return _window_mats[v] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/scenic_window.gdshader")
	mat.set_shader_parameter("u_view_variant", float(v))
	_window_mats[v] = mat
	sync_atmosphere()
	return mat


static func get_sunbeam_mat() -> ShaderMaterial:
	if _sunbeam_mat != null:
		return _sunbeam_mat
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 u_color : source_color = vec4(1.0, 0.93, 0.78, 0.13);
uniform float u_strength = 0.85;
void fragment() {
	float along = smoothstep(0.0, 0.14, UV.y) * pow(clamp(1.0 - UV.y, 0.0, 1.0), 1.45);
	float side = smoothstep(0.0, 0.24, UV.x) * smoothstep(1.0, 0.76, UV.x);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.65);
	ALBEDO = u_color.rgb;
	ALPHA = u_color.a * u_strength * along * side * edge;
}
"""
	_sunbeam_mat = ShaderMaterial.new()
	_sunbeam_mat.shader = sh
	sync_atmosphere()
	return _sunbeam_mat


## Called automatically every frame while indoors by InteriorManager._process() (0 allocations!)
static func sync_atmosphere() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var gs: Node = tree.root.get_node_or_null("GameState") if tree != null else null
	var op: Node = tree.root.get_node_or_null("OceanPhysics") if tree != null else null
	var o_time: float = float(op.get("ocean_time")) if op != null else float(Time.get_ticks_msec()) * 0.001
	var day_f: float = float(gs.get("day_factor")) if gs != null else 0.85
	var sunset_f: float = float(gs.get("sunset_factor")) if gs != null else 0.25
	var night_f: float = float(gs.get("night_factor")) if gs != null else 0.0
	var rain_f: float = float(gs.get("rain_factor")) if gs != null else 0.0
	var storm_f: float = float(gs.get("storm_factor")) if gs != null else 0.0
	var hor_c: Color = gs.get("horizon_color") if gs != null else Color(0.56, 0.77, 0.91)
	var zen_c: Color = gs.get("zenith_color") if gs != null else Color(0.10, 0.34, 0.70)
	var sun_c: Color = gs.get("light_color") if gs != null else Color(1.0, 0.90, 0.72)

	for k in _window_mats.keys():
		var wm := _window_mats[k] as ShaderMaterial
		if wm == null:
			continue
		wm.set_shader_parameter("u_time", o_time)
		wm.set_shader_parameter("u_day_factor", day_f)
		wm.set_shader_parameter("u_sunset_factor", sunset_f)
		wm.set_shader_parameter("u_night_factor", night_f)
		wm.set_shader_parameter("u_rain_factor", rain_f)
		wm.set_shader_parameter("u_storm_factor", storm_f)
		wm.set_shader_parameter("u_horizon_color", hor_c)
		wm.set_shader_parameter("u_zenith_color", zen_c)
		wm.set_shader_parameter("u_sun_color", sun_c)

	if _sunbeam_mat != null:
		var beam_str := clampf(day_f * (1.0 - storm_f * 0.82 - rain_f * 0.55), 0.0, 1.0)
		var beam_col := Color(1.0, 0.94, 0.80, 0.13).lerp(Color(1.0, 0.72, 0.42, 0.15), sunset_f)
		_sunbeam_mat.set_shader_parameter("u_strength", beam_str)
		_sunbeam_mat.set_shader_parameter("u_color", beam_col)


## Creates a rich interior WorldEnvironment with ACES tonemap, balanced ambient (0.28..0.38),
## warm Bloom glow, and safe SSAO (auto-guarded on Mobile renderer to avoid console warnings).
static func setup_interior_environment(
	parent: Node3D,
	bg_col: Color = Color(0.11, 0.10, 0.09),
	ambient_col: Color = Color(0.76, 0.71, 0.64),
	ambient_energy: float = 0.34,
	glow_intensity: float = 0.40,
	glow_bloom: float = 0.10
) -> WorldEnvironment:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = bg_col
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient_col
	env.ambient_light_energy = clampf(ambient_energy, 0.18, 0.46)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = false
	env.glow_normalized = true
	env.glow_intensity = glow_intensity
	env.glow_bloom = glow_bloom
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 1.05
	# SSAO enabled on renderers that support it without warnings (Forward+/Compatibility)
	if RenderingServer.get_current_rendering_method() != "mobile":
		env.ssao_enabled = true
		env.ssao_radius = 0.85
		env.ssao_intensity = 1.15

	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	parent.add_child(we)
	return we


## Primary real soft-shadow OmniLight3D (Dual-Paraboloid soft shadow map for crisp furniture grounding!)
static func add_shadow_omni_light(
	parent: Node3D,
	pos: Vector3,
	color: Color,
	energy: float,
	light_range: float,
	shadow_blur: float = 2.0,
	attenuation: float = 1.12
) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = attenuation
	l.shadow_enabled = true
	l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
	l.shadow_blur = shadow_blur
	l.shadow_bias = 0.045
	l.shadow_normal_bias = 1.25
	l.light_bake_mode = Light3D.BAKE_DYNAMIC
	parent.add_child(l)
	return l


## Focused soft-shadow SpotLight3D (desk pools, cultural stage, sun-through-window accent, reactor shaft)
static func add_shadow_spot_light(
	parent: Node3D,
	pos: Vector3,
	target_pos: Vector3,
	color: Color,
	energy: float,
	spot_range: float,
	spot_angle: float = 52.0,
	shadow_blur: float = 2.0
) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.spot_range = spot_range
	l.spot_angle = spot_angle
	l.spot_attenuation = 1.05
	l.shadow_enabled = true
	l.shadow_blur = shadow_blur
	l.shadow_bias = 0.035
	l.shadow_normal_bias = 1.2
	l.light_bake_mode = Light3D.BAKE_DYNAMIC
	parent.add_child(l)
	var up_ref := Vector3.FORWARD if absf((target_pos - pos).normalized().y) > 0.96 else Vector3.UP
	l.look_at_from_position(pos, target_pos, up_ref)
	return l


## Gentle shadowless fill bounce light for natural multi-bounce interior warmth
static func add_fill_omni_light(
	parent: Node3D,
	pos: Vector3,
	color: Color,
	energy: float,
	light_range: float,
	attenuation: float = 1.08
) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = attenuation
	l.shadow_enabled = false
	l.light_bake_mode = Light3D.BAKE_DYNAMIC
	parent.add_child(l)
	return l


## Shadow-aware PBR interior box builder (cast_shadow = true by default for grounded furniture & opaque bulkheads!)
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
	if not node_name.is_empty():
		mi.name = node_name
	mi.position = pos
	parent.add_child(mi)
	return mi


static func add_cyl(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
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
	mi.position = pos
	parent.add_child(mi)
	return mi


## PBR textured material helper wrapping WorldBuilderUtils.apply_pbr_set
static func make_pbr_mat(
	prefix: String,
	tint: Color = Color.WHITE,
	uv_scale: Vector3 = Vector3(0.45, 0.45, 0.45),
	normal_scale: float = 0.72,
	rough: float = 0.95,
	metal: float = 0.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.metallic = metal
	WorldBuilderUtils.apply_pbr_set(m, prefix, uv_scale, normal_scale, rough, true)
	return m


## Tactile woven fabric / upholstery / curtain / rug PBR material (subtle micro-normal grain!)
static func make_fabric_mat(col: Color, rough: float = 0.90) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	var nrm := WorldBuilderUtils.load_tex("stucco_white_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.16
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(1.6, 1.6, 1.6)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Emissive interior lamp / indicator material
static func make_emissive_mat(albedo: Color, emit_col: Color, energy: float = 2.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = emit_col
	m.emission_energy_multiplier = energy
	return m


## Recessed Scenic Coastal Window facing local +Z INTO the room!
## Includes deep wooden/white frame, protruding sill, muntin grille bars, draped pleated fabric curtains,
## live time-of-day/weather ocean+sky shader backdrop, and optional angled daytime sunbeam shaft!
static func add_scenic_window(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	width: float,
	height: float,
	curtain_color: Color = Color(0.86, 0.82, 0.74),
	view_variant: int = 0,
	add_sunbeam: bool = true,
	with_curtains: bool = true,
	with_bars: bool = true,
	frame_mat: Material = null
) -> Node3D:
	var win := Node3D.new()
	win.name = "ScenicWindow"
	win.position = pos
	win.rotation.y = rot_y
	parent.add_child(win)

	var m_frame := frame_mat if frame_mat != null else make_pbr_mat("wood_interior", Color(0.88, 0.85, 0.80), Vector3(0.5, 0.5, 0.5), 0.35, 0.65)
	var m_bar := make_pbr_mat("stucco_white", Color(0.92, 0.93, 0.94), Vector3(0.5, 0.5, 0.5), 0.12, 0.45, 0.15)
	var m_rod := WorldBuilderUtils.get_mat("stainless")
	var m_curtain := make_fabric_mat(curtain_color, 0.92)

	var depth := 0.18
	var fw := 0.10
	# Outer recessed window casing & deep wooden sill (+Z protrudes gently into room)
	add_box(win, Vector3(0.0,  height * 0.5 + fw * 0.5, depth * 0.5), Vector3(width + fw * 2.0 + 0.08, fw, depth), m_frame, false, false)
	add_box(win, Vector3(0.0, -height * 0.5 - fw * 0.5, depth * 0.65), Vector3(width + fw * 2.0 + 0.18, fw * 1.15, depth + 0.12), m_frame, false, true)
	add_box(win, Vector3(-width * 0.5 - fw * 0.5, 0.0, depth * 0.5), Vector3(fw, height, depth), m_frame, false, false)
	add_box(win, Vector3( width * 0.5 + fw * 0.5, 0.0, depth * 0.5), Vector3(fw, height, depth), m_frame, false, false)

	# Live time-of-day / weather animated ocean & sky backdrop pane recessed cleanly inside frame
	var qm := QuadMesh.new()
	qm.size = Vector2(width, height)
	qm.material = get_scenic_window_mat(view_variant)
	var view_mi := MeshInstance3D.new()
	view_mi.name = "WindowOceanBackdrop"
	view_mi.mesh = qm
	view_mi.position = Vector3(0.0, 0.0, 0.03)
	view_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	win.add_child(view_mi)

	# Crisp window muntins / coastal storm grille bars
	if with_bars:
		add_box(win, Vector3(0.0, 0.0, 0.095), Vector3(0.045, height, 0.045), m_bar, false, false)
		add_box(win, Vector3(0.0, height * 0.18, 0.095), Vector3(width, 0.04, 0.045), m_bar, false, false)
		if width >= 2.2:
			add_box(win, Vector3(-width * 0.25, 0.0, 0.095), Vector3(0.035, height, 0.04), m_bar, false, false)
			add_box(win, Vector3( width * 0.25, 0.0, 0.095), Vector3(0.035, height, 0.04), m_bar, false, false)

	# Curtain rod + softly pleated fabric curtains tied open on both sides
	if with_curtains:
		var rod_y := height * 0.5 + fw + 0.14
		var rod_len := width + 0.72
		var rod := add_cyl(win, Vector3(0.0, rod_y, depth + 0.06), 0.018, 0.018, rod_len, m_rod, false, false, 8)
		rod.rotation.z = PI * 0.5
		for sx: float in [-1.0, 1.0]:
			add_cyl(win, Vector3(sx * (rod_len * 0.5 + 0.03), rod_y, depth + 0.06), 0.035, 0.035, 0.07, WorldBuilderUtils.get_mat("gold"), false, false, 8)
			var curt_h := height + 0.52
			var curt_w := clampf(width * 0.18, 0.24, 0.46)
			var cx := sx * (width * 0.5 + curt_w * 0.30)
			# 3 sculpted vertical fabric pleats per side
			for pi in range(3):
				var px := cx + (float(pi) - 1.0) * (curt_w * 0.30)
				var pz := depth + 0.06 + (0.035 if pi == 1 else 0.0)
				add_cyl(win, Vector3(px, rod_y - curt_h * 0.5 - 0.03, pz), curt_w * 0.22, curt_w * 0.27, curt_h, m_curtain, false, true, 8)

	# Slanted daytime volumetric sunbeam shaft streaming into the room (auto-fades at night/storm!)
	if add_sunbeam:
		var beam_len := 2.85
		var beam_mesh := PlaneMesh.new()
		beam_mesh.size = Vector2(width * 0.88, beam_len)
		beam_mesh.material = get_sunbeam_mat()
		var beam_mi := MeshInstance3D.new()
		beam_mi.name = "DaytimeSunbeam"
		beam_mi.mesh = beam_mesh
		# PlaneMesh lies in XZ by default (normal +Y); tilt downward into room along +Z / -Y
		beam_mi.position = Vector3(0.0, -0.58, 1.18)
		beam_mi.rotation.x = 0.52
		beam_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		win.add_child(beam_mi)

	return win


## Framed wall artwork / Vietnam map / Ho Chi Minh portrait / Truong Sa painting (facing local +Z)
static func add_framed_artwork(
	parent: Node3D,
	pos: Vector3,
	rot_y: float,
	panel_size: Vector2,
	tex_rel_path: String,
	frame_mat: Material = null,
	emissive_boost: float = 0.0
) -> Node3D:
	var art := Node3D.new()
	art.position = pos
	art.rotation.y = rot_y
	parent.add_child(art)

	var fm := frame_mat if frame_mat != null else WorldBuilderUtils.get_mat("gold")
	var fw := 0.065
	var fd := 0.045
	# 4-sided raised picture frame surround
	add_box(art, Vector3(0.0,  panel_size.y * 0.5 + fw * 0.5, fd * 0.5), Vector3(panel_size.x + fw * 2.0, fw, fd), fm, false, false)
	add_box(art, Vector3(0.0, -panel_size.y * 0.5 - fw * 0.5, fd * 0.5), Vector3(panel_size.x + fw * 2.0, fw, fd), fm, false, false)
	add_box(art, Vector3(-panel_size.x * 0.5 - fw * 0.5, 0.0, fd * 0.5), Vector3(fw, panel_size.y, fd), fm, false, false)
	add_box(art, Vector3( panel_size.x * 0.5 + fw * 0.5, 0.0, fd * 0.5), Vector3(fw, panel_size.y, fd), fm, false, false)
	# Backing board
	add_box(art, Vector3(0.0, 0.0, 0.012), Vector3(panel_size.x + 0.02, panel_size.y + 0.02, 0.018), fm, false, false)

	var tex := WorldBuilderUtils.load_tex(tex_rel_path)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.95, 0.95, 0.95)
	pmat.albedo_texture = tex
	pmat.roughness = 0.42
	pmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if emissive_boost > 0.001 and tex != null:
		pmat.emission_enabled = true
		pmat.emission_texture = tex
		pmat.emission_energy_multiplier = emissive_boost

	var qm := QuadMesh.new()
	qm.size = panel_size
	qm.material = pmat
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.position = Vector3(0.0, 0.0, 0.026)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.add_child(mi)
	return art


## Sculpted ceiling lamp fixture (warm glowing frosted diffuser + brass/steel trim)
static func add_ceiling_fixture(
	parent: Node3D,
	pos: Vector3,
	emit_col: Color = Color(1.0, 0.88, 0.64),
	radius: float = 0.34,
	energy: float = 2.6
) -> Node3D:
	var fix := Node3D.new()
	fix.position = pos
	parent.add_child(fix)
	var m_trim := WorldBuilderUtils.get_mat("gold")
	var m_glow := make_emissive_mat(Color(1.0, 0.97, 0.90), emit_col, energy)
	add_cyl(fix, Vector3(0.0, -0.025, 0.0), radius * 1.08, radius * 1.02, 0.05, m_trim, false, false, 16)
	add_cyl(fix, Vector3(0.0, -0.068, 0.0), radius * 0.92, radius * 0.82, 0.06, m_glow, false, false, 16)
	return fix


## Sculpted 3-blade Vietnamese coastal ceiling fan (returns blade rotor Node3D for smooth _process spin)
static func add_ceiling_fan(
	parent: Node3D,
	pos: Vector3,
	blade_mat: Material = null,
	metal_mat: Material = null
) -> Node3D:
	var bm := blade_mat if blade_mat != null else make_pbr_mat("wood_interior", Color(0.55, 0.36, 0.22), Vector3(0.6, 0.6, 0.6), 0.45, 0.55)
	var mm := metal_mat if metal_mat != null else WorldBuilderUtils.get_mat("stainless")
	var fan := Node3D.new()
	fan.position = pos
	fan.set_meta("no_batch", true)
	parent.add_child(fan)
	add_cyl(fan, Vector3(0.0, -0.03, 0.0), 0.10, 0.08, 0.06, mm, false, false, 10)
	add_cyl(fan, Vector3(0.0, -0.22, 0.0), 0.022, 0.022, 0.36, mm, false, false, 8)
	var rotor := Node3D.new()
	rotor.name = "FanRotor"
	rotor.position = Vector3(0.0, -0.40, 0.0)
	fan.add_child(rotor)
	add_cyl(rotor, Vector3.ZERO, 0.14, 0.15, 0.10, mm, false, true, 12)
	add_cyl(rotor, Vector3(0.0, -0.065, 0.0), 0.10, 0.09, 0.05, make_emissive_mat(Color(1.0, 0.96, 0.88), Color(1.0, 0.88, 0.64), 1.8), false, false, 12)
	for bi in range(3):
		var ang := float(bi) * (TAU / 3.0)
		var arm := Node3D.new()
		arm.rotation.y = ang
		rotor.add_child(arm)
		var blade := add_box(arm, Vector3(0.0, 0.0, 0.46), Vector3(0.14, 0.016, 0.72), bm, false, true)
		blade.rotation.z = 0.08
	return rotor


## Potted tropical indoor plant using real alpha-cutout bang_vuong_leaf.png foliage!
static func add_potted_plant(parent: Node3D, pos: Vector3, plant_scale: float = 1.0) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	p.scale = Vector3.ONE * plant_scale
	parent.add_child(p)

	var m_pot := make_pbr_mat("stucco_cream", Color(0.76, 0.42, 0.28), Vector3(0.6, 0.6, 0.6), 0.35, 0.72)
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	add_cyl(p, Vector3(0.0, 0.22, 0.0), 0.24, 0.17, 0.44, m_pot, true, true, 12)
	add_cyl(p, Vector3(0.0, 0.44, 0.0), 0.26, 0.24, 0.04, m_pot, false, false, 12)
	add_cyl(p, Vector3(0.0, 0.42, 0.0), 0.21, 0.21, 0.02, m_soil, false, false, 10)

	if _indoor_leaf_mat == null:
		_indoor_leaf_mat = StandardMaterial3D.new()
		_indoor_leaf_mat.albedo_color = Color(0.95, 1.0, 0.92)
		_indoor_leaf_mat.albedo_texture = WorldBuilderUtils.load_tex("foliage/bang_vuong_leaf.png")
		_indoor_leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_indoor_leaf_mat.alpha_scissor_threshold = 0.42
		_indoor_leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_indoor_leaf_mat.roughness = 0.48
		_indoor_leaf_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var m_stem := WorldBuilderUtils.get_mat("wood_brown")
	add_cyl(p, Vector3(0.0, 0.62, 0.0), 0.025, 0.04, 0.42, m_stem, false, true, 6)
	for li in range(4):
		var qm := QuadMesh.new()
		qm.size = Vector2(0.76, 0.76)
		qm.material = _indoor_leaf_mat
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		var a := float(li) * (PI * 0.25)
		mi.position = Vector3(0.0, 0.86 + float(li % 2) * 0.14, 0.0)
		mi.rotation = Vector3(0.28 * (1.0 if li % 2 == 0 else -1.0), a, 0.15)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		p.add_child(mi)
	return p
