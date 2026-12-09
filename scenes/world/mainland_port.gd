extends Node3D
class_name MainlandPort

## V4.0 Wave 5 — Grand Mainland Passenger & Cargo Port Redesign (Metal iOS 60 FPS, 0 Dynamic Lights):
## - Monumental Island Welcome Arch at (-24.0, 2.52, -106.0): 12.0m+ clear drivable span, 6.45m clear height,
##   twin stone-clad cream-crimson pillars, curved coastal crown & 2-sided red-gold welcome signboard.
## - Grand Welcome Causeway Promenade (x in [-31.0, -17.0], z in [-108, -48]): widened 2.0m non-slip tiled
##   pedestrian walkways on E/W flanks, low curbs, coastal safety balustrades, trimmed planter boxes with
##   tropical bougainvillea/frangipani clusters, & waving Vietnam flags + crimson-gold welcome pennants (flag_wind.gdshader).
## - Upgraded Passenger Terminal & Arrival Plaza (-56.0, 2.85, -44.5): wide shaded arrival portico, waiting benches,
##   Seaside Waiting Pavilion, tropical planter beds, illustrated Truong Sa Lon Tourist & Map Board, & organized
##   Luggage/Cargo Staging Bay — 100% preserving terminal door (-56,-38.8), gift pickup (-56,-35.0) & Board #4 (-42,-45.5).
## - Batched with WorldBuilderUtils.batch_static_meshes(self, 0.0) so main_world.gd folds static meshes at 0 extra DC!

var occluder_boxes: Array[AABB] = []
var _crane_pivot: Node3D = null
var _flags_mm: MultiMeshInstance3D = null
var _flag_mm_origins: PackedVector3Array = PackedVector3Array()
var _pennant_shader_mat: ShaderMaterial = null
var _warm_led_mat: StandardMaterial3D = null
var _last_night_glow: float = -1.0
var _last_pennant_wind: float = -1.0
var _last_pennant_wind_dir: Vector2 = Vector2.ZERO
var _custom_mats: Dictionary = {}
var _anim_t: float = 0.0


func _ready() -> void:
	_build_quay_and_causeway()
	_build_welcome_arch()
	_build_terminal_and_crane()
	_build_arrival_plaza_amenities()
	_build_east_zone_and_express_pier()
	_build_north_dropoff_apron()
	_build_west_cargo_berth()
	_build_promenade_flora_and_flags()
	if _crane_pivot != null:
		WorldBuilderUtils.batch_static_meshes(_crane_pivot, 0.0)
		_crane_pivot.set_meta("no_batch", true)
	# Fold ALL static architecture into IslandMergedMajorBatches in main_world.gd (0 extra Draw Calls!)
	WorldBuilderUtils.batch_static_meshes(self, 0.0, true)
	_sync_night_emissives(true)


func _exit_tree() -> void:
	_crane_pivot = null
	_flags_mm = null
	_flag_mm_origins.clear()
	_pennant_shader_mat = null
	_warm_led_mat = null
	_custom_mats.clear()
	occluder_boxes.clear()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var cam := get_viewport().get_camera_3d()
	var cam_dist_sq := 0.0
	if cam != null:
		var dx := cam.global_position.x + 40.0
		var dz := cam.global_position.z + 60.0
		cam_dist_sq = dx * dx + dz * dz
		if cam_dist_sq > 1650.0 * 1650.0:
			return
	_anim_t += delta
	if _crane_pivot != null:
		_crane_pivot.rotation.y = sin(_anim_t * 0.22 + 1.1) * 0.45
	var wind_s := GameState.wind_strength
	var wd := GameState.wind_dir_xz
	if not wd.is_finite() or wd.length_squared() < 1e-6:
		wd = Vector2(-0.70710678, 0.70710678)
	else:
		wd = wd.normalized()
	var clamped_ws := clampf(wind_s, 0.0, 3.0)
	if absf(clamped_ws - WorldBuilderUtils._flag_wind_strength) > 0.002 or wd.distance_squared_to(WorldBuilderUtils._flag_wind_dir) > 1e-5:
		WorldBuilderUtils.update_flag_wind(wind_s, wd, OceanPhysics.flag_phase)
	if _flags_mm != null and _flags_mm.multimesh != null and cam_dist_sq < 380.0 * 380.0:
		var fmm := _flags_mm.multimesh
		var downwind_yaw := atan2(-wd.y, wd.x)
		var fcnt := mini(fmm.instance_count, _flag_mm_origins.size())
		var flag_gust_t := OceanPhysics.flag_phase * 0.65
		for fi in range(fcnt):
			var fyaw := downwind_yaw + sin(flag_gust_t + float(fi) * 0.7) * 0.08
			fmm.set_instance_transform(fi, Transform3D(Basis(Vector3.UP, fyaw), _flag_mm_origins[fi]))
	if _pennant_shader_mat != null:
		var wind := clampf(0.45 + wind_s * 1.15, 0.0, 3.0)
		if absf(wind - _last_pennant_wind) > 0.005 or wd.distance_squared_to(_last_pennant_wind_dir) > 0.0001:
			_last_pennant_wind = wind
			_last_pennant_wind_dir = wd
			_pennant_shader_mat.set_shader_parameter("u_wind_strength", wind)
			_pennant_shader_mat.set_shader_parameter("u_wind_dir", wd)
		_pennant_shader_mat.set_shader_parameter("u_flag_phase", OceanPhysics.flag_phase)
	_sync_night_emissives(false)


func _get_warm_led_mat() -> StandardMaterial3D:
	# Single shared warm coastal emissive strip/lantern material (1 merged static DC across whole port, 0 dynamic lights!)
	if _warm_led_mat != null:
		return _warm_led_mat
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.98, 0.94, 0.82)
	m.roughness = 0.40
	m.metallic = 0.0
	m.metallic_specular = 0.16
	m.emission_enabled = true
	m.emission = Color(1.0, 0.86, 0.56)
	m.emission_energy_multiplier = 0.24
	_warm_led_mat = m
	_custom_mats["port_warm_led"] = m
	return m


func _sync_night_emissives(force: bool) -> void:
	if _warm_led_mat == null:
		return
	var nf := clampf(GameState.night_factor, 0.0, 1.0)
	if force or absf(nf - _last_night_glow) > 0.012:
		_last_night_glow = nf
		_warm_led_mat.emission_energy_multiplier = lerpf(0.22, 2.55, nf)


func _add_port_label(
	parent: Node3D,
	node_name: String,
	text_val: String,
	pos: Vector3,
	rot_y: float = 0.0,
	font_sz: int = 44,
	px_sz: float = 0.0036,
	col: Color = Color(1.0, 0.92, 0.36),
	outline_col: Color = Color(0.18, 0.06, 0.06),
	vis_end: float = 85.0,
	wrap_w: float = 0.0
) -> Label3D:
	var lbl := Label3D.new()
	lbl.name = node_name
	lbl.text = text_val
	lbl.position = pos
	lbl.rotation.y = rot_y
	if wrap_w > 0.0:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.width = wrap_w
	lbl.font_size = font_sz
	lbl.pixel_size = px_sz
	lbl.modulate = col
	lbl.outline_size = 3
	lbl.outline_modulate = outline_col
	lbl.shaded = false
	lbl.double_sided = false
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.visibility_range_end = vis_end
	parent.add_child(lbl)
	return lbl


func _add_luggage_trolley(parent: Node3D, pos: Vector3, rot_y: float, with_collider: bool = false) -> void:
	# Reusable airport/port stainless baggage cart (shared mats -> folds into IslandMergedMajorBatches at 0 extra DC!)
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	var cart := Node3D.new()
	cart.position = pos
	cart.rotation.y = rot_y
	parent.add_child(cart)
	WorldBuilderUtils.add_box(cart, Vector3(0.0, 0.19, 0.0), Vector3(1.18, 0.06, 0.68), m_steel, with_collider, false)
	WorldBuilderUtils.add_box(cart, Vector3(-0.56, 0.62, 0.0), Vector3(0.05, 0.84, 0.66), m_stainless, false, false)
	WorldBuilderUtils.add_box(cart, Vector3( 0.56, 0.50, 0.0), Vector3(0.05, 0.60, 0.66), m_stainless, false, false)
	WorldBuilderUtils.add_box(cart, Vector3(-0.56, 1.03, 0.0), Vector3(0.07, 0.06, 0.68), m_red, false, false)
	WorldBuilderUtils.add_box(cart, Vector3(-0.32, 0.82, 0.0), Vector3(0.46, 0.24, 0.62), m_stainless, false, false)
	for wx: float in [-0.42, 0.42]:
		for wz: float in [-0.26, 0.26]:
			var wh := WorldBuilderUtils.add_cylinder(cart, Vector3(wx, 0.08, wz), 0.08, 0.08, 0.05, m_rubber, false, false, 8)
			wh.rotation.x = PI * 0.5


static func _add_3d_gold_star5(parent: Node3D, center: Vector3, r_outer: float, r_inner: float, face_z: float, mat: Material) -> void:
	# Sculpted 3D 5-pointed star committed with cpu_arrays so batch_static_meshes folds it into gold batch (0 extra DC!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out_dir := Vector3(0.0, 0.0, face_z)
	var apex := center + Vector3(0.0, 0.0, face_z * 0.045)
	var pts: Array[Vector3] = []
	for i in range(10):
		var ang := PI * 0.5 - float(i) * (TAU / 10.0)
		var r := r_outer if (i % 2 == 0) else r_inner
		pts.append(center + Vector3(cos(ang) * r, sin(ang) * r, 0.0))
	for i in range(10):
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[(i + 1) % 10]
		WorldBuilderUtils._st_add_tri_outward(st, apex, p0, p1, out_dir)
	st.generate_normals()
	var mesh := WorldBuilderUtils._commit_with_cpu_arrays(st, mat)
	var mi := MeshInstance3D.new()
	mi.name = "ArchCrownGoldStar_%s" % ("S" if face_z > 0.0 else "N")
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ==============================================================================
# 1. MAINLAND QUAY & GRAND WELCOME CAUSEWAY PROMENADE (x in [-31.0, -17.0])
# ==============================================================================
func _build_quay_and_causeway() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y        # 2.85m
	var plaza_y := OceanPhysics.ISLAND_PLAZA_Y  # 2.52m
	var walk_y := plaza_y + 0.08                # 2.60m crisp raised pedestrian promenade
	var m_conc := WorldBuilderUtils.get_mat("pier_concrete")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# Mainland Port Quay: extended smoothly East to x=-16.9 so East promenade lands flush on deck!
	# x in [-110.0, -16.9], z in [-48.0, -32.0] (width=93.1, depth=16.0, top Y=2.85m)
	var deck_h := py + 4.5
	var deck_cy := py - deck_h * 0.5
	WorldBuilderUtils.add_box(self, Vector3(-63.45, deck_cy, -40.0), Vector3(93.1, deck_h, 16.0), m_conc, true, false, "MainlandQuay")

	# Terminal North Apron deck (-74..-38, -56..-48)
	WorldBuilderUtils.add_box(self, Vector3(-56.0, deck_cy, -52.0), Vector3(36.0, deck_h, 8.0), m_conc, true, false, "TerminalApron")

	# Central West Branch Causeway Roadway: x in [-29.0, -19.0], z in [-108.0, -48.0] (Y=2.52m) + Ramp to 2.85m
	var c_h := plaza_y + 4.0
	WorldBuilderUtils.add_box(self, Vector3(-24.0, plaza_y - c_h * 0.5, -78.0), Vector3(10.0, c_h, 60.0), m_conc, true, false, "WestPortCauseway")
	# Smooth 0.90m transition ramp at West Mainland Port Causeway head (z=-108.0) bridging grass/plaza flush onto causeway!
	WorldBuilderUtils.add_collider_ramp(self, Vector3(-24.0, OceanPhysics.ISLAND_GROUND_Y, -108.9), Vector3(-24.0, plaza_y, -108.0), 10.0, 0.18)
	WorldBuilderUtils.add_ramp(
		self,
		Vector3(-24.0, plaza_y, -55.0),
		Vector3(-24.0, py, -47.5),
		10.0,
		m_conc
	)

	# Widened East & West Pedestrian Promenade Wings (2.0m wide each -> total causeway x in [-31.0, -17.0])
	# Clears existing streetlamps at (-28.4, 2.52, -92.0) and (-19.6, 2.52, -68.0) by >= 0.45m at curb & >= 2.35m at balustrade!
	var wing_h := walk_y + 4.0
	var wing_cy := walk_y - wing_h * 0.5
	for side_sign: float in [-1.0, 1.0]:
		var wing_x := -24.0 + side_sign * 6.0  # -30.0 (West [-31.0,-29.0]) & -18.0 (East [-19.0,-17.0])
		# Flat promenade deck wing (z in [-108.0, -55.0], top Y = 2.60m)
		WorldBuilderUtils.add_box(self, Vector3(wing_x, wing_cy, -81.5), Vector3(2.05, wing_h, 53.0), m_conc, true, false)
		# Non-slip warm coastal tiled walkway top finish (+1cm pride above structural base, zero Z-fighting)
		WorldBuilderUtils.add_box(self, Vector3(wing_x, walk_y - 0.03, -81.5), Vector3(1.94, 0.08, 52.8), m_plaza, false, false)
		# Gentle North threshold transition ramp connecting Plaza (z=-108.8, Y=2.52) -> Walkway (z=-107.6, Y=2.60)
		WorldBuilderUtils.add_ramp(self, Vector3(wing_x, plaza_y, -108.8), Vector3(wing_x, walk_y, -107.6), 2.0, m_plaza, 0.20)
		# South pedestrian ramp seamlessly matching main causeway rise (z=-55.0 Y=2.60 -> z=-47.5 Y=2.85)
		WorldBuilderUtils.add_ramp(self, Vector3(wing_x, walk_y, -55.0), Vector3(wing_x, py, -47.5), 2.05, m_plaza, 0.55)
		# Solid side retaining wall beneath the South pedestrian ramp down to seabed
		WorldBuilderUtils.add_box(self, Vector3(wing_x, py - deck_h * 0.5 - 0.14, -51.4), Vector3(2.05, deck_h - 0.20, 7.4), m_conc, true, false)

		# Crisp low bevelled walkway curb bordering inner roadway (x = -29.05 & -18.95 -> 0.45m clear of lamps at -28.4/-19.6!)
		var curb_x := -24.0 + side_sign * 5.06
		WorldBuilderUtils.add_box(self, Vector3(curb_x, plaza_y + 0.055, -81.5), Vector3(0.18, 0.12, 52.8), m_white, false, false)

		# Coastal Safety Balustrade along outer promenade edge (x = -30.88 & -17.12, z in [-104.2, -55.4])
		var bal_x := -24.0 + side_sign * 6.88
		WorldBuilderUtils.add_box(self, Vector3(bal_x, walk_y + 0.09, -79.8), Vector3(0.24, 0.18, 49.0), m_plinth, true, false)
		WorldBuilderUtils.add_box(self, Vector3(bal_x, walk_y + 0.96, -79.8), Vector3(0.18, 0.10, 49.0), m_white, false, false)
		WorldBuilderUtils.add_box(self, Vector3(bal_x, walk_y + 0.52, -79.8), Vector3(0.10, 0.06, 48.8), m_white, false, false)
		# Balustrade vertical concrete piers every 3.5m + intermediate balusters
		var z_p := -104.0
		while z_p <= -55.5:
			WorldBuilderUtils.add_box(self, Vector3(bal_x, walk_y + 0.52, z_p), Vector3(0.24, 1.04, 0.24), m_white, false, false)
			WorldBuilderUtils.add_box(self, Vector3(bal_x, walk_y + 1.06, z_p), Vector3(0.28, 0.08, 0.28), m_cream, false, false)
			if z_p + 1.75 <= -55.5:
				WorldBuilderUtils.add_box(self, Vector3(bal_x, walk_y + 0.54, z_p + 1.15), Vector3(0.08, 0.78, 0.08), m_white, false, false)
				WorldBuilderUtils.add_box(self, Vector3(bal_x, walk_y + 0.54, z_p + 2.35), Vector3(0.08, 0.78, 0.08), m_white, false, false)
			z_p += 3.5

		# Gently sloped balustrade continuing along South promenade ramp (z in [-55.2, -48.0])
		var ramp_a := Vector3(bal_x, walk_y + 0.96, -55.2)
		var ramp_b := Vector3(bal_x, py + 0.96, -48.0)
		WorldBuilderUtils._add_beam_between(self, ramp_a, ramp_b, 0.16, 0.10, m_white, false)
		WorldBuilderUtils._add_beam_between(self, ramp_a - Vector3(0, 0.44, 0), ramp_b - Vector3(0, 0.44, 0), 0.10, 0.06, m_white, false)
		for rz_t: float in [0.33, 0.67, 1.0]:
			var rp := ramp_a.lerp(ramp_b, rz_t)
			WorldBuilderUtils.add_box(self, Vector3(bal_x, rp.y - 0.48, rp.z), Vector3(0.22, 1.02, 0.22), m_white, false, false)

		# Trimmed stone planter boxes tucked cleanly along inner side of outer balustrade (leaves 1.32m clear walkway!)
		var box_x := -24.0 + side_sign * 6.46
		for pz: float in [-102.2, -95.2, -88.2, -81.2, -74.2, -67.2, -60.2]:
			WorldBuilderUtils.add_box(self, Vector3(box_x, walk_y + 0.21, pz), Vector3(0.56, 0.42, 2.30), m_cream, false, false)
			WorldBuilderUtils.add_box(self, Vector3(box_x, walk_y + 0.43, pz), Vector3(0.62, 0.06, 2.36), m_white, false, false)
			WorldBuilderUtils.add_box(self, Vector3(box_x, walk_y + 0.39, pz), Vector3(0.46, 0.06, 2.18), m_soil, false, false)

	# Safety Yellow Curbs along Mainland Quay edges (clean pedestrian cutout Z[-36.4..-33.2] on East edge for Express Floating Pier!)
	WorldBuilderUtils.add_box(self, Vector3(-63.45, py + 0.07, -32.22), Vector3(92.7, 0.14, 0.42), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-109.78, py + 0.07, -40.0), Vector3(0.42, 0.14, 15.6), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-17.12, py + 0.07, -42.1), Vector3(0.42, 0.14, 11.4), m_yellow, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-17.12, py + 0.07, -32.7), Vector3(0.42, 0.14, 1.0), m_yellow, false, false)

	# MultiMeshInstance3D: Bollards + Fenders (preserved exact X coordinates -104..-24 at z=-32.9 for HQ-561 mooring!)
	var bol_mesh := CylinderMesh.new()
	bol_mesh.top_radius = 0.24
	bol_mesh.bottom_radius = 0.28
	bol_mesh.height = 0.68
	bol_mesh.radial_segments = 10
	bol_mesh.material = m_yellow
	var bol_xforms: Array[Transform3D] = []
	var fend_xforms: Array[Transform3D] = []
	for ix in range(-104, -20, 10):
		bol_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), py + 0.34, -32.9)))
		fend_xforms.append(Transform3D(Basis.IDENTITY, Vector3(float(ix), 1.5, -31.74)))
	WorldBuilderUtils.create_multimesh(self, "MainlandBollards", bol_mesh, bol_xforms, false, 340.0)

	var fend_mesh := BoxMesh.new()
	fend_mesh.size = Vector3(1.1, 1.8, 0.55)
	fend_mesh.material = m_rubber
	WorldBuilderUtils.create_multimesh(self, "MainlandFenders", fend_mesh, fend_xforms, false, 340.0)


# ==============================================================================
# 2. MONUMENTAL ISLAND WELCOME ARCH AT (-24.0, 2.52, -106.0)
#    Clear drivable span >= 12.1m (pillars centered +-6.80m -> inner faces +-6.06m!),
#    Clear height = 6.48m (>= 6.4m!), 2-sided crimson-gold signboard!
# ==============================================================================
func _build_welcome_arch() -> void:
	var base_y := OceanPhysics.ISLAND_PLAZA_Y # 2.52m
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_conc := WorldBuilderUtils.get_mat("pier_concrete")

	var arch := Node3D.new()
	arch.name = "IslandWelcomeArch"
	arch.position = Vector3(-24.0, base_y, -106.0)
	add_child(arch)

	# Twin Stone-Clad Cream & Crimson Ceremonial Pillars:
	# Center offset +-6.80m (world x = -30.80 & -17.20), plinth width 1.48m -> inner faces at +-6.06m (12.12m clear span!)
	for side_sign: float in [-1.0, 1.0]:
		var px := side_sign * 6.80
		# Solid concrete foundation pier extending below grade so outer shoulder never overhangs water
		WorldBuilderUtils.add_box(arch, Vector3(px, -2.20, 0.0), Vector3(1.90, 4.40, 2.10), m_conc, true, false)
		# Two-tier stone plinth base (0.0..1.36m, cast_shadow=false so plinth_base merges at 0 extra DC!)
		WorldBuilderUtils.add_box(arch, Vector3(px, 0.45, 0.0), Vector3(1.48, 0.90, 1.62), m_plinth, true, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 1.12, 0.0), Vector3(1.36, 0.44, 1.50), m_granite, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 1.38, 0.0), Vector3(1.44, 0.10, 1.58), m_gold, false, false)
		# Main cream-white ceremonial shaft (1.42..6.52m) with crisp collider
		WorldBuilderUtils.add_box(arch, Vector3(px, 3.98, 0.0), Vector3(1.18, 5.14, 1.32), m_white, true, true)
		# Inset crimson vertical ceremonial panels on South (+Z), North (-Z) & outer side faces
		WorldBuilderUtils.add_box(arch, Vector3(px, 4.00,  0.66), Vector3(0.56, 4.45, 0.06), m_red, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 4.00, -0.66), Vector3(0.56, 4.45, 0.06), m_red, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px + side_sign * 0.60, 4.00, 0.0), Vector3(0.06, 4.45, 0.62), m_red, false, false)
		# Mid-shaft decorative stone & gold belt moldings
		WorldBuilderUtils.add_box(arch, Vector3(px, 3.85, 0.0), Vector3(1.28, 0.16, 1.42), m_cream, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 3.98, 0.0), Vector3(1.32, 0.08, 1.46), m_gold, false, false)
		# Stepped upper capital supporting arch beam (y = 6.48..8.30m — strictly above 6.40m clear height!)
		WorldBuilderUtils.add_box(arch, Vector3(px, 6.62, 0.0), Vector3(1.38, 0.28, 1.52), m_granite, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 7.40, 0.0), Vector3(1.30, 1.36, 1.44), m_cream, false, true)
		WorldBuilderUtils.add_box(arch, Vector3(px, 8.16, 0.0), Vector3(1.52, 0.22, 1.66), m_white, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 8.32, 0.0), Vector3(1.58, 0.12, 1.72), m_gold, false, false)
		# Ceremonial stepped coastal pillar finial lantern cap (8.38..9.48m) + night emissive beacon globe (0 dynamic lights!)
		WorldBuilderUtils.add_box(arch, Vector3(px, 8.64, 0.0), Vector3(1.06, 0.52, 1.14), m_red, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 8.64,  0.58), Vector3(0.62, 0.34, 0.04), _get_warm_led_mat(), false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 8.64, -0.58), Vector3(0.62, 0.34, 0.04), _get_warm_led_mat(), false, false)
		WorldBuilderUtils.add_box(arch, Vector3(px, 8.98, 0.0), Vector3(1.24, 0.16, 1.30), m_gold, false, false)
		WorldBuilderUtils.add_cylinder(arch, Vector3(px, 9.26, 0.0), 0.14, 0.34, 0.42, m_gold, false, false, 8)
		# Pillar top warm coastal beacon lantern at Y = 9.48m + red coastal obstruction marker cap
		WorldBuilderUtils.add_cylinder(arch, Vector3(px, 9.52, 0.0), 0.18, 0.16, 0.24, _get_warm_led_mat(), false, false, 10)
		WorldBuilderUtils.add_cylinder(arch, Vector3(px, 9.69, 0.0), 0.08, 0.12, 0.12, WorldBuilderUtils.get_mat("beacon_red"), false, false, 8)

	# Main Overhead Ceremonial Portal Beam (clear underside height = 6.48m > 6.40m!)
	# Spans cleanly across both pillars (width = 14.8m, y in [6.48, 8.14], depth = 1.14m; cast_shadow=false -> 0 extra DC!)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 6.55, 0.0), Vector3(14.8, 0.14, 1.24), m_gold, false, false)
	# Warm night emissive LED down-strip recessed cleanly along Welcome Gate underside (Y = 6.48m, 0 dynamic lights!)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 6.465, 0.0), Vector3(11.8, 0.04, 0.34), _get_warm_led_mat(), false, false)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 6.66,  0.66), Vector3(13.4, 0.04, 0.05), _get_warm_led_mat(), false, false)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 6.66, -0.66), Vector3(13.4, 0.04, 0.05), _get_warm_led_mat(), false, false)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 7.31, 0.0), Vector3(14.5, 1.40, 1.14), m_red, false, false)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 8.08, 0.0), Vector3(15.0, 0.16, 1.32), m_gold, false, false)

	# Graceful Curved & Stepped Modern Coastal Island Arch Crown rising to y = 9.55m!
	const ARCH_SEGS := 9
	for si in range(ARCH_SEGS):
		var u0 := lerpf(-1.0, 1.0, float(si) / float(ARCH_SEGS))
		var u1 := lerpf(-1.0, 1.0, float(si + 1) / float(ARCH_SEGS))
		var um := (u0 + u1) * 0.5
		var x0 := u0 * 6.40
		var x1 := u1 * 6.40
		var xm := um * 6.40
		var y0 := 8.16 + 1.24 * cos(u0 * PI * 0.5)
		var y1 := 8.16 + 1.24 * cos(u1 * PI * 0.5)
		var ym := 8.16 + 1.24 * cos(um * PI * 0.5)
		# White swept upper arch rib + gold crown cap
		WorldBuilderUtils._add_beam_between(arch, Vector3(x0, y0, 0.0), Vector3(x1, y1, 0.0), 0.88, 0.34, m_white, false)
		WorldBuilderUtils._add_beam_between(arch, Vector3(x0, y0 + 0.20, 0.0), Vector3(x1, y1 + 0.20, 0.0), 0.96, 0.10, m_gold, false)
		# Stepped crimson spandrel infill cleanly sealing arch crown down to main beam (y = 8.14)
		var fill_h := maxf(ym - 8.14, 0.12)
		WorldBuilderUtils.add_box(arch, Vector3(xm, 8.14 + fill_h * 0.5, 0.0), Vector3(absf(x1 - x0) + 0.08, fill_h, 0.72), m_red, false, false)

	# Central Golden Sovereignty Medallion Crest atop Arch Crown (0 extra DC: 3D golden star folds into static gold batch!)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 9.64, 0.0), Vector3(2.50, 0.46, 0.62), m_red, false, false)
	WorldBuilderUtils.add_box(arch, Vector3(0.0, 9.91, 0.0), Vector3(2.68, 0.10, 0.72), m_gold, false, false)
	for face_z: float in [-1.0, 1.0]:
		var disc := WorldBuilderUtils.add_cylinder(arch, Vector3(0.0, 8.86, face_z * 0.44), 0.48, 0.48, 0.10, m_gold, false, false, 16)
		disc.rotation.x = PI * 0.5
		var inner_disc := WorldBuilderUtils.add_cylinder(arch, Vector3(0.0, 8.86, face_z * 0.48), 0.36, 0.36, 0.06, m_red, false, false, 16)
		inner_disc.rotation.x = PI * 0.5
		_add_3d_gold_star5(arch, Vector3(0.0, 8.86, face_z * 0.515), 0.29, 0.115, face_z, m_gold)

	# Crisp 2-Sided Red-Background Gold-Text Welcome Signboard proud of arch beam on BOTH North & South faces!
	# Reuses shared WorldBuilderUtils.get_mat("red_crimson") -> 0 unmerged static Draw Calls!
	for face_z: float in [1.0, -1.0]:
		WorldBuilderUtils.add_box(arch, Vector3(0.0, 7.31, face_z * 0.61), Vector3(13.86, 1.32, 0.08), m_gold, false, false)
		WorldBuilderUtils.add_box(arch, Vector3(0.0, 7.31, face_z * 0.65), Vector3(13.60, 1.14, 0.06), m_red, false, false)

		var lbl := Label3D.new()
		lbl.name = "WelcomeArchSign_%s" % ("South" if face_z > 0.0 else "North")
		lbl.text = "NHIỆT LIỆT CHÀO MỪNG ĐẾN VỚI ĐẢO TRƯỜNG SA LỚN · CHỦ QUYỀN THIÊNG LIÊNG CỦA TỔ QUỐC"
		lbl.position = Vector3(0.0, 7.31, face_z * 0.705)
		lbl.rotation.y = 0.0 if face_z > 0.0 else PI
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		lbl.width = 1820.0 # Cleanly wraps right after "ĐẢO TRƯỜNG SA LỚN ·" so "CHỦ QUYỀN" stays intact on line 2!
		lbl.font_size = 64
		lbl.pixel_size = 0.0056
		lbl.outline_size = 5
		lbl.modulate = Color(1.0, 0.90, 0.30)
		lbl.outline_modulate = Color(0.32, 0.05, 0.04)
		lbl.shaded = false
		lbl.double_sided = false
		lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lbl.visibility_range_end = 220.0
		arch.add_child(lbl)


# ==============================================================================
# 3. PASSENGER TERMINAL WITH GRAND SHADED PORTICO, CONTAINER CRANE & CONTAINERS
#    Strictly preserves door (-56, 2.85, -38.8) & gift pickup (-56, 2.85, -35.0)!
# ==============================================================================
func _build_terminal_and_crane() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_cy := WorldBuilderUtils.get_mat("crane_yellow")
	var m_cb := WorldBuilderUtils.get_mat("crane_blue")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")

	# Passenger Terminal & Post Office at (-56, py, -44.5)
	var term := Node3D.new()
	term.name = "PassengerTerminal"
	term.position = Vector3(-56.0, py, -44.5)
	add_child(term)
	WorldBuilderUtils.add_box(term, Vector3(0, 2.8, 0), Vector3(24.0, 5.6, 9.2), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(term, 24.0, 5.6, 9.2, m_white, 0.48, -1.0)
	WorldBuilderUtils.add_hip_roof(term, Vector3(0.0, 5.6, 0.0), 24.0, 9.2, 2.35, m_roof_b, 1.05, true)
	# Glazed double terminal entrance doors + non-colliding low steps (door (-56,-38.8) = local (0,+5.7) 100% clear!)
	WorldBuilderUtils.add_framed_doorway(term, Vector3(0.0, 0.0, 4.6), 0.0, 2.8, 2.72, true, "glass", false, true, 0.52)

	# Upgraded Grand Shaded Arrival Canopy / Portico fronting the Terminal:
	# Spans 21.8m wide x 4.5m deep (local z in [4.6, 9.1] -> world z in [-39.9, -35.4], clear height 3.52m!)
	# 4 coastal columns at local x = -10.2, -4.8, +4.8, +10.2 (z = +8.8 -> world z = -35.7) leave 9.6m center aisle
	# wide open to mainland_terminal door (-56,-38.8) & hq561_gift_pickup (-56,-35.0)!
	WorldBuilderUtils.add_box(term, Vector3(0.0, 0.015, 7.25), Vector3(22.6, 0.03, 5.4), m_plaza, false, false)
	var portico_roof := WorldBuilderUtils.add_box(term, Vector3(0.0, 3.82, 6.85), Vector3(22.0, 0.22, 4.65), m_roof_b, false, true)
	portico_roof.rotation.x = 0.06
	WorldBuilderUtils.add_box(term, Vector3(0.0, 3.60, 6.85), Vector3(21.6, 0.12, 4.45), m_white, false, false)
	WorldBuilderUtils.add_box(term, Vector3(0.0, 3.56, 9.14), Vector3(22.1, 0.26, 0.14), m_white, false, false)
	WorldBuilderUtils.add_box(term, Vector3(0.0, 3.70, 9.18), Vector3(22.2, 0.08, 0.16), m_gold, false, false)
	# Central gabled welcome pediment crest over the portico entrance
	WorldBuilderUtils.add_box(term, Vector3(0.0, 4.02, 9.05), Vector3(7.4, 0.56, 0.34), m_white, false, false)
	WorldBuilderUtils.add_box(term, Vector3(0.0, 4.34, 9.05), Vector3(7.8, 0.14, 0.44), m_roof_b, false, false)
	WorldBuilderUtils.add_box(term, Vector3(0.0, 4.02, 9.24), Vector3(6.8, 0.10, 0.06), m_gold, false, false)
	# 4 Portico support columns with stone plinth pedestals + overhead longitudinal header beam (cast_shadow=false -> 0 extra DC!)
	WorldBuilderUtils.add_box(term, Vector3(0.0, 3.44, 8.80), Vector3(20.9, 0.24, 0.36), m_white, false, false)
	# Warm emissive LED strip recessed under Forecourt Portico canopy soffit (0 dynamic lights!)
	var m_led := _get_warm_led_mat()
	WorldBuilderUtils.add_box(term, Vector3(0.0, 3.53, 8.50), Vector3(20.4, 0.04, 0.16), m_led, false, false)
	WorldBuilderUtils.add_box(term, Vector3(-7.5, 3.53, 6.75), Vector3(0.14, 0.04, 3.40), m_led, false, false)
	WorldBuilderUtils.add_box(term, Vector3( 7.5, 3.53, 6.75), Vector3(0.14, 0.04, 3.40), m_led, false, false)
	# Hanging overhead Gate Signboards under Portico header beam ("CONG LEN TAU SO 1" & "CONG LEN TAU SO 2")
	for g_spec: Array in [
		[-7.5, "GateSign1", "CỔNG LÊN TÀU SỐ 1\nTÀU HQ-571"],
		[ 7.5, "GateSign2", "CỔNG LÊN TÀU SỐ 2\nTRƯỜNG SA EXPRESS"],
	]:
		var gx: float = float(g_spec[0])
		var gname: String = str(g_spec[1])
		var gtxt: String = str(g_spec[2])
		WorldBuilderUtils.add_box(term, Vector3(gx - 0.95, 3.30, 8.80), Vector3(0.04, 0.18, 0.04), m_steel, false, false)
		WorldBuilderUtils.add_box(term, Vector3(gx + 0.95, 3.30, 8.80), Vector3(0.04, 0.18, 0.04), m_steel, false, false)
		WorldBuilderUtils.add_box(term, Vector3(gx, 3.04, 8.80), Vector3(2.86, 0.46, 0.09), m_gold, false, false)
		WorldBuilderUtils.add_box(term, Vector3(gx, 3.04, 8.80), Vector3(2.74, 0.36, 0.11), m_roof_b, false, false)
		_add_port_label(term, gname, gtxt, Vector3(gx, 3.04, 8.87), 0.0, 34, 0.0029, Color(1.0, 0.94, 0.42), Color(0.06, 0.14, 0.28), 85.0)
	for cx: float in [-10.2, -4.8, 4.8, 10.2]:
		WorldBuilderUtils.add_box(term, Vector3(cx, 0.36, 8.80), Vector3(0.56, 0.72, 0.56), m_plinth, true, false)
		WorldBuilderUtils.add_cylinder(term, Vector3(cx, 2.02, 8.80), 0.19, 0.22, 2.66, m_white, false, false, 10)
		WorldBuilderUtils.add_box(term, Vector3(cx, 3.36, 8.80), Vector3(0.52, 0.14, 0.52), m_gold, false, false)
		# Clean tie beam back to terminal facade
		WorldBuilderUtils.add_box(term, Vector3(cx, 3.44, 6.70), Vector3(0.26, 0.24, 4.20), m_white, false, false)

	# Crisp framed Passenger Terminal signboard centered strictly inside clear gap Y[4.12..5.30] (frame Y[4.14..5.28], flush Z=4.61!)
	var sign_holder := WorldBuilderUtils.add_framed_sign(term, Vector3(0.0, 4.71, 4.61), Vector2(4.8, 1.00), "sign_mainland_port.png", 0.0, m_gold)
	for sch in sign_holder.get_children():
		if sch is MeshInstance3D and (sch as MeshInstance3D).mesh is QuadMesh:
			var sq := sch as MeshInstance3D
			sq.visibility_range_end = 155.0
			sq.set_meta("no_batch", true)
	# Recessed windows on ALL 4 facades
	for wx in [-8.6, -4.4, 4.4, 8.6]:
		WorldBuilderUtils.add_recessed_window(term, Vector3(wx, 2.15,  4.6), 0.0, 2.1, 1.65, false, false)
	for wx in [-8.4, -2.8, 2.8, 8.4]:
		WorldBuilderUtils.add_recessed_window(term, Vector3(wx, 2.45, -4.6), PI,  2.1, 1.55, false, true)
	for wz in [-1.8, 1.8]:
		WorldBuilderUtils.add_recessed_window(term, Vector3( 12.0, 2.45, wz),  PI * 0.5, 1.8, 1.55, false, true)
		WorldBuilderUtils.add_recessed_window(term, Vector3(-12.0, 2.45, wz), -PI * 0.5, 1.8, 1.55, false, true)
	# Wall-mounted AC units (batched with 95m detail culling -> 0 DC on distant/aerial views!) + rooftop stainless water tank
	var ac_grp := Node3D.new()
	ac_grp.name = "TerminalACUnits"
	term.add_child(ac_grp)
	WorldBuilderUtils.add_ac_unit(ac_grp, Vector3( 12.0, 1.8, -3.5),  PI * 0.5)
	WorldBuilderUtils.add_ac_unit(ac_grp, Vector3(-12.0, 1.8, -3.5), -PI * 0.5)
	WorldBuilderUtils.batch_static_meshes(ac_grp, 95.0)
	ac_grp.set_meta("no_batch", true)
	WorldBuilderUtils.add_box(term, Vector3(-7.6, 6.25, -2.4), Vector3(2.4, 1.35, 2.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(term, Vector3(-7.6, 6.92, -2.4), 0.0, 0.85)
	occluder_boxes.append(AABB(Vector3(-68.0, py, -49.0), Vector3(24.0, 5.6, 9.0)))

	# Container Crane at (-84, py, -39) — Refined pedestal, glazed operator cab & lattice boom
	var crane := Node3D.new()
	crane.name = "ContainerCrane"
	crane.position = Vector3(-84.0, py, -39.0)
	add_child(crane)
	WorldBuilderUtils.add_box(crane, Vector3(0, 2.5, 0), Vector3(4.2, 5.0, 4.2), m_cb, true, true)
	WorldBuilderUtils.add_box(crane, Vector3(0, 5.1, 0), Vector3(4.7, 0.32, 4.7), m_steel, false, false)
	WorldBuilderUtils.add_cylinder(crane, Vector3(0, 6.8, 0), 1.05, 1.28, 3.4, m_cy, false, true, 12)
	var piv := Node3D.new()
	piv.position = Vector3(0, 8.6, 0)
	crane.add_child(piv)
	WorldBuilderUtils.add_box(piv, Vector3(0, 1.15, -0.35), Vector3(3.0, 2.3, 4.1), m_cy, false, true)
	WorldBuilderUtils.add_box(piv, Vector3(0, 1.0, -2.65), Vector3(2.8, 1.4, 1.0), m_cb, false, false)
	WorldBuilderUtils.add_box(piv, Vector3(1.65, 1.1, 0.95), Vector3(1.15, 1.85, 1.75), m_cy, false, false)
	WorldBuilderUtils.add_box(piv, Vector3(1.65, 1.25, 1.85), Vector3(0.95, 1.15, 0.08), m_glass, false, false)
	WorldBuilderUtils.add_box(piv, Vector3(2.24, 1.25, 1.05), Vector3(0.08, 1.15, 1.25), m_glass, false, false)
	for bx in [-0.46, 0.46]:
		var chord := WorldBuilderUtils.add_box(piv, Vector3(bx, 4.9, 7.6), Vector3(0.24, 0.28, 17.6), m_cy, false, true)
		chord.rotation.x = -0.38
	for bi in range(6):
		var u := 0.14 + float(bi) * 0.15
		var by := lerpf(1.6, 8.2, u)
		var bz := lerpf(0.8, 15.2, u)
		WorldBuilderUtils.add_box(piv, Vector3(0.0, by, bz), Vector3(1.15, 0.18, 0.20), m_steel, false, false)
	WorldBuilderUtils.add_box(piv, Vector3(0.0, 3.4, -1.2), Vector3(1.6, 2.6, 0.24), m_steel, false, false)
	var stay := WorldBuilderUtils.add_box(piv, Vector3(0.0, 6.4, 7.1), Vector3(0.10, 0.10, 17.6), m_steel, false, false)
	stay.rotation.x = -0.22
	WorldBuilderUtils.add_box(piv, Vector3(0.0, 5.2, 15.4), Vector3(0.12, 6.2, 0.12), m_steel, false, false)
	WorldBuilderUtils.add_box(piv, Vector3(0.0, 2.0, 15.4), Vector3(1.4, 0.35, 0.75), m_cb, false, false)
	_crane_pivot = piv

	# MultiMeshInstance3D: Stacked Cargo Containers on West staging pad
	var cont_mesh := BoxMesh.new()
	cont_mesh.size = Vector3(6.0, 2.5, 2.4)
	cont_mesh.material = WorldBuilderUtils.get_mat("container_orange")
	var c_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-98.0, py + 1.25, -43.5)),
		Transform3D(Basis.IDENTITY, Vector3(-98.0, py + 1.25, -40.6)),
		Transform3D(Basis.IDENTITY, Vector3(-98.0, py + 3.75, -43.5)),
		Transform3D(Basis.IDENTITY, Vector3(-104.5, py + 1.25, -43.5)),
	]
	WorldBuilderUtils.create_multimesh(self, "PortContainersMultiMesh", cont_mesh, c_xforms, true, 380.0)
	WorldBuilderUtils.add_box(self, Vector3(-101.2, py + 2.5, -42.0), Vector3(13.0, 5.0, 5.6), m_white, true, false)
	get_child(get_child_count() - 1).get_child(0).visible = false


# ==============================================================================
# 4. ARRIVAL PLAZA AMENITIES: SHADED BENCHES, WAITING PAVILION, PLANTER BEDS,
#    ILLUSTRATED TRUONG SA TOURIST MAP BOARD & LUGGAGE/CARGO STAGING BAY
# ==============================================================================
func _add_coastal_waiting_bench(parent: Node3D, pos: Vector3, rot_y: float) -> void:
	var m_wood := WorldBuilderUtils.get_mat("wood_deck")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	var bn := Node3D.new()
	bn.position = pos
	bn.rotation.y = rot_y
	parent.add_child(bn)

	# Heavy coastal concrete/steel legs & armrests
	for lx: float in [-0.92, 0.0, 0.92]:
		WorldBuilderUtils.add_box(bn, Vector3(lx, 0.22, 0.0), Vector3(0.08, 0.44, 0.48), m_steel, false, false)
	for ax: float in [-1.02, 1.02]:
		WorldBuilderUtils.add_box(bn, Vector3(ax, 0.56, -0.02), Vector3(0.07, 0.26, 0.50), m_white, false, false)
	# Slatted tropical timber seat + gently angled backrest
	WorldBuilderUtils.add_box(bn, Vector3(0.0, 0.45,  0.10), Vector3(2.10, 0.06, 0.18), m_wood, true, false)
	WorldBuilderUtils.add_box(bn, Vector3(0.0, 0.45, -0.10), Vector3(2.10, 0.06, 0.18), m_wood, false, false)
	var back_lo := WorldBuilderUtils.add_box(bn, Vector3(0.0, 0.68, -0.24), Vector3(2.10, 0.15, 0.055), m_wood, false, false)
	back_lo.rotation.x = -0.18
	var back_hi := WorldBuilderUtils.add_box(bn, Vector3(0.0, 0.86, -0.27), Vector3(2.10, 0.15, 0.055), m_wood, false, false)
	back_hi.rotation.x = -0.18


func _build_arrival_plaza_amenities() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_wood := WorldBuilderUtils.get_mat("wood_deck")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# 4a. Neat Shaded Passenger Waiting Benches tucked under Terminal Portico wings
	#     (strictly clear of central door (-56,-38.8) & gift pickup (-56,-35.0)!)
	_add_coastal_waiting_bench(self, Vector3(-63.5, py, -38.6), 0.0)
	_add_coastal_waiting_bench(self, Vector3(-48.5, py, -38.6), 0.0)

	# 4b. Seaside Passenger Waiting Shelter Pavilion on East Arrival Plaza (-32.5, py, -43.4)
	#     Clears streetlamp (-36,-47.4) by 2.5m, Propaganda Board #4 (-42,-45.5) by 6.0m, & West Causeway ramp!
	var pav := Node3D.new()
	pav.name = "PassengerWaitingPavilion"
	pav.position = Vector3(-32.5, py, -43.4)
	add_child(pav)
	WorldBuilderUtils.add_box(pav, Vector3(0.0, 0.04, 0.0), Vector3(7.0, 0.08, 3.2), WorldBuilderUtils.get_mat("plaza"), false, false)
	for px: float in [-3.15, 3.15]:
		for pz: float in [-1.25, 1.25]:
			WorldBuilderUtils.add_box(pav, Vector3(px, 0.24, pz), Vector3(0.36, 0.48, 0.36), m_plinth, true, false)
			WorldBuilderUtils.add_cylinder(pav, Vector3(px, 1.62, pz), 0.11, 0.12, 2.48, m_white, false, false, 8)
	# Coastal blue pitched pavilion canopy + crisp white soffit + warm night emissive ceiling strip (0 dynamic lights!)
	WorldBuilderUtils.add_box(pav, Vector3(0.0, 2.86, 0.0), Vector3(7.2, 0.12, 3.3), m_white, false, false)
	WorldBuilderUtils.add_box(pav, Vector3(0.0, 2.79, 0.0), Vector3(5.6, 0.035, 0.18), _get_warm_led_mat(), false, false)
	WorldBuilderUtils.add_pitched_gable_roof(pav, Vector3(0.0, 2.94, 0.0), 6.8, 2.9, 0.86, m_roof_b, m_white, 0.52, true, false)
	_add_coastal_waiting_bench(pav, Vector3(-1.55, 0.08, -0.20), 0.0)
	_add_coastal_waiting_bench(pav, Vector3( 1.55, 0.08, -0.20), 0.0)

	# 4b2. Terminal Front Forecourt Queue Stanchion Barriers (X[-63..-60.8] & X[-51.2..-46.0]),
	#      strictly keeping HQ-571 boarding corridor X[-60.5..-51.5], door (-56,-38.8) & gift pickup (-56,-35.0) 100% open!
	var stanchion_runs: Array[Array] = [
		[-63.0, -61.9, -60.8],
		[-51.2, -49.9, -48.6, -47.3, -46.0],
	]
	for run_xs in stanchion_runs:
		var x_first: float = float(run_xs[0])
		var x_last: float = float(run_xs[run_xs.size() - 1])
		for sx_v in run_xs:
			var sx: float = float(sx_v)
			WorldBuilderUtils.add_cylinder(self, Vector3(sx, py + 0.025, -34.6), 0.14, 0.16, 0.05, m_steel, false, false, 8)
			WorldBuilderUtils.add_cylinder(self, Vector3(sx, py + 0.48,  -34.6), 0.028, 0.030, 0.90, m_stainless, false, false, 8)
			WorldBuilderUtils.add_cylinder(self, Vector3(sx, py + 0.95,  -34.6), 0.042, 0.042, 0.06, m_gold, false, false, 8)
		# Retractable crimson queue belt spanning posts + lightweight slim collider strictly outside center lane
		var run_len := absf(x_last - x_first)
		var run_cx := (x_first + x_last) * 0.5
		WorldBuilderUtils.add_box(self, Vector3(run_cx, py + 0.84, -34.6), Vector3(run_len, 0.065, 0.025), m_red, true, false)
		WorldBuilderUtils.add_box(self, Vector3(run_cx, py + 0.44, -34.6), Vector3(run_len, 0.035, 0.020), m_steel, false, false)
	# Short guide return belts framing inner corridor entry columns (-60.8 & -51.2), shifted +0.08m South to clear column plinth (-35.42)!
	for inner_x: float in [-60.8, -51.2]:
		WorldBuilderUtils.add_cylinder(self, Vector3(inner_x, py + 0.025, -35.22), 0.14, 0.16, 0.05, m_steel, false, false, 8)
		WorldBuilderUtils.add_cylinder(self, Vector3(inner_x, py + 0.48,  -35.22), 0.028, 0.030, 0.90, m_stainless, false, false, 8)
		WorldBuilderUtils.add_box(self, Vector3(inner_x, py + 0.84, -34.91), Vector3(0.025, 0.065, 0.62), m_red, false, false)

	# 4b3. Ferry Timetable Board on East Portico Pillar bay (-49.5, py, -36.5) — 0 SubViewport, crisp Label3D!
	var tt_board := Node3D.new()
	tt_board.name = "FerryTimetableBoard"
	tt_board.position = Vector3(-49.5, py, -36.5)
	add_child(tt_board)
	WorldBuilderUtils.add_box(tt_board, Vector3(0.0, 0.14, 0.0), Vector3(1.52, 0.28, 0.34), m_plinth, true, false)
	WorldBuilderUtils.add_box(tt_board, Vector3(-0.66, 1.15, 0.0), Vector3(0.08, 1.90, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(tt_board, Vector3( 0.66, 1.15, 0.0), Vector3(0.08, 1.90, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(tt_board, Vector3(0.0, 1.48, 0.0), Vector3(1.54, 1.18, 0.12), m_gold, true, false)
	WorldBuilderUtils.add_box(tt_board, Vector3(0.0, 1.48, 0.01), Vector3(1.44, 1.08, 0.12), m_roof_b, false, false)
	WorldBuilderUtils.add_box(tt_board, Vector3(0.0, 1.91, 0.02), Vector3(1.42, 0.20, 0.12), m_red, false, false)
	WorldBuilderUtils.add_box(tt_board, Vector3(0.0, 2.09, 0.06), Vector3(1.58, 0.05, 0.24), _get_warm_led_mat(), false, false)
	_add_port_label(tt_board, "TimetableHeader", "LỊCH TÀU CẬP & RỜI BẾN", Vector3(0.0, 1.91, 0.09), 0.0, 34, 0.0024, Color(1.0, 0.93, 0.38), Color(0.24, 0.04, 0.04), 68.0)
	_add_port_label(
		tt_board,
		"TimetableBody",
		"HQ-571 TRƯỜNG SA (CỔNG 1)\n08:30 - 11:30  |  15:00 - 18:00\n\nTRƯỜNG SA EXPRESS (CỔNG 2)\n06:00 - 07:30  |  11:45 - 14:00\nCHUYẾN TỐI: 18:15 - 22:00",
		Vector3(0.0, 1.38, 0.09),
		0.0,
		26,
		0.0021,
		Color(0.95, 0.98, 1.0),
		Color(0.04, 0.10, 0.20),
		65.0
	)

	# 4b4. 2 Extra Passenger Luggage Trolleys tucked cleanly on Forecourt flanks (strictly outside center corridor!)
	_add_luggage_trolley(self, Vector3(-64.2, py, -36.6),  0.22, true)
	_add_luggage_trolley(self, Vector3(-47.4, py, -36.6), -0.25, true)

	# 4c. Colorful Tropical Planter Beds framing Terminal Portico, Waiting Pavilion & North Apron
	var bed_specs: Array[Array] = [
		[Vector3(-66.6, py, -36.6), Vector3(1.15, 0.44, 2.20)], # Terminal West portico flank
		[Vector3(-45.4, py, -36.6), Vector3(1.15, 0.44, 2.20)], # Terminal East portico flank
		[Vector3(-36.6, py, -43.4), Vector3(0.95, 0.44, 2.40)], # Pavilion West flank
		[Vector3(-28.4, py, -43.4), Vector3(0.95, 0.44, 2.40)], # Pavilion East flank
		[Vector3(-71.8, py, -53.2), Vector3(2.40, 0.44, 1.15)], # Rear apron West corner
		[Vector3(-40.2, py, -53.2), Vector3(2.40, 0.44, 1.15)], # Rear apron East corner
	]
	for bs in bed_specs:
		var bp: Vector3 = bs[0]
		var sz: Vector3 = bs[1]
		WorldBuilderUtils.add_box(self, bp + Vector3(0.0, sz.y * 0.5, 0.0), sz, m_cream, true, false)
		WorldBuilderUtils.add_box(self, bp + Vector3(0.0, sz.y + 0.03, 0.0), Vector3(sz.x + 0.10, 0.06, sz.z + 0.10), m_white, false, false)
		WorldBuilderUtils.add_box(self, bp + Vector3(0.0, sz.y - 0.02, 0.0), Vector3(sz.x - 0.16, 0.06, sz.z - 0.16), m_soil, false, false)

	# 4d. Illustrated Truong Sa Lon Island Tourist & Map Board at (-38.2, py, -36.6)
	#     Facing disembarking passengers (rot_y = -0.24), cleanly clearing buoys (-39,-33), bench (-39.5,-41.5) & Board #4 (-42,-45.5)!
	_build_tourist_map_board(Vector3(-38.2, py, -36.6), -0.24)

	# 4e. Organized Luggage & Cargo Staging Bay at (-75.2, py, -37.6)
	#     Width 6.2m x Depth 3.8m (x in [-78.3, -72.1], z in [-39.5, -35.7]) — clears Crane, Pallets, Bench & Buoys!
	var bay := Node3D.new()
	bay.name = "LuggageCargoStagingBay"
	bay.position = Vector3(-75.2, py, -37.6)
	add_child(bay)

	# Yellow painted floor staging outline strips (non-colliding, +1.5cm above pier)
	WorldBuilderUtils.add_box(bay, Vector3( 0.0, 0.015,  1.88), Vector3(6.2, 0.02, 0.12), m_yellow, false, false)
	WorldBuilderUtils.add_box(bay, Vector3( 0.0, 0.015, -1.88), Vector3(6.2, 0.02, 0.12), m_yellow, false, false)
	WorldBuilderUtils.add_box(bay, Vector3(-3.04, 0.015, 0.0), Vector3(0.12, 0.02, 3.88), m_yellow, false, false)
	WorldBuilderUtils.add_box(bay, Vector3( 3.04, 0.015, 0.0), Vector3(0.12, 0.02, 3.88), m_yellow, false, false)

	# Light coastal open-frame rain awning over luggage bay (mono-pitch -0.05 rad down toward North:
	# columns match roof underside 0.0mm flush on both N/S, lifting eave +0.06m cleanly above red fascia & label!)
	for lx: float in [-2.85, 2.85]:
		WorldBuilderUtils.add_box(bay, Vector3(lx, 1.49, -1.65), Vector3(0.14, 2.98, 0.14), m_steel, true, false)
		WorldBuilderUtils.add_box(bay, Vector3(lx, 1.5725, 1.65), Vector3(0.14, 3.145, 0.14), m_steel, true, false)
	var bay_roof := WorldBuilderUtils.add_box(bay, Vector3(0.0, 3.133, 0.0), Vector3(6.40, 0.14, 4.00), m_roof_b, false, false)
	bay_roof.rotation.x = -0.05
	WorldBuilderUtils.add_box(bay, Vector3(0.0, 2.92, 1.76), Vector3(6.30, 0.34, 0.10), m_red, false, false)
	WorldBuilderUtils.add_box(bay, Vector3(0.0, 2.73, 1.76), Vector3(6.36, 0.06, 0.12), m_gold, false, false)
	var bay_lbl := Label3D.new()
	bay_lbl.name = "LuggageBayLabel"
	bay_lbl.text = "KHU HÀNH LÝ & HÀNG HÓA TÀU HQ-571"
	bay_lbl.position = Vector3(0.0, 2.92, 1.84)
	bay_lbl.font_size = 48
	bay_lbl.pixel_size = 0.0040
	bay_lbl.modulate = Color(1.0, 0.92, 0.38)
	bay_lbl.outline_size = 3
	bay_lbl.outline_modulate = Color(0.25, 0.04, 0.04)
	bay_lbl.shaded = false
	bay_lbl.double_sided = false
	bay_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bay_lbl.visibility_range_end = 95.0
	bay.add_child(bay_lbl)

	# Two-tier luggage staging rack (West half of bay) & wooden parcel duckboard (East half) — folds at 0 DC!
	WorldBuilderUtils.add_box(bay, Vector3(-1.55, 0.24, -0.55), Vector3(2.40, 0.08, 1.15), m_wood, true, false)
	WorldBuilderUtils.add_box(bay, Vector3(-1.55, 1.18, -0.55), Vector3(2.40, 0.06, 0.95), m_wood, false, false)
	for rx: float in [-2.68, -0.42]:
		for rz: float in [-1.05, -0.05]:
			WorldBuilderUtils.add_box(bay, Vector3(rx, 0.62, rz), Vector3(0.07, 1.24, 0.07), m_steel, false, false)
	WorldBuilderUtils.add_box(bay, Vector3(1.38, 0.08, -0.15), Vector3(2.45, 0.16, 2.30), m_wood, true, false)

	# Stainless Airport/Port Baggage Trolley Cart frame (shared steel/stainless/red mats -> 0 DC!)
	var cart := Node3D.new()
	cart.position = Vector3(-1.55, 0.0, 0.85)
	cart.rotation.y = 0.18
	bay.add_child(cart)
	WorldBuilderUtils.add_box(cart, Vector3(0.0, 0.20, 0.0), Vector3(1.28, 0.07, 0.72), m_steel, true, false)
	WorldBuilderUtils.add_box(cart, Vector3(-0.62, 0.64, 0.0), Vector3(0.06, 0.86, 0.70), m_stainless, false, false)
	WorldBuilderUtils.add_box(cart, Vector3( 0.62, 0.64, 0.0), Vector3(0.06, 0.86, 0.70), m_stainless, false, false)
	WorldBuilderUtils.add_box(cart, Vector3(-0.62, 1.06, 0.0), Vector3(0.08, 0.06, 0.72), m_red, false, false)
	for wx: float in [-0.46, 0.46]:
		for wz: float in [-0.28, 0.28]:
			var wh := WorldBuilderUtils.add_cylinder(cart, Vector3(wx, 0.0825, wz), 0.0825, 0.0825, 0.06, m_rubber, false, false, 8)
			wh.rotation.x = PI * 0.5

	# Pack ALL colorful suitcases, handles, straps, cart baggage & cardboard parcels into 1 single vertex-colored
	# SurfaceTool ArrayMesh (1 DC when <105m, 0 DC on Aerial/WelcomeArch views -> eliminates 6 unmerged static DCs!)
	var st_lug := SurfaceTool.new()
	st_lug.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_navy := Color(0.15, 0.28, 0.48)
	var c_red := Color(0.68, 0.18, 0.16)
	var c_teal := Color(0.16, 0.46, 0.44)
	var c_ochre := Color(0.76, 0.56, 0.22)
	var c_card := Color(0.68, 0.54, 0.36)
	var c_strap := Color(0.18, 0.20, 0.22)

	var suitcases: Array[Array] = [
		[Vector3(-2.30, 0.62, -0.52), Vector3(0.48, 0.68, 0.28),  0.10, c_navy],
		[Vector3(-1.74, 0.60, -0.58), Vector3(0.46, 0.64, 0.26), -0.08, c_red],
		[Vector3(-1.18, 0.58, -0.48), Vector3(0.44, 0.60, 0.26),  0.14, c_teal],
		[Vector3(-0.72, 0.54, -0.56), Vector3(0.38, 0.52, 0.24), -0.12, c_ochre],
		[Vector3(-2.10, 1.44, -0.55), Vector3(0.58, 0.44, 0.30),  0.04, c_teal],
		[Vector3(-1.26, 1.42, -0.55), Vector3(0.54, 0.40, 0.28), -0.06, c_navy],
	]
	for sc in suitcases:
		var sp: Vector3 = sc[0]
		var ssz: Vector3 = sc[1]
		var syaw: float = float(sc[2])
		var scol: Color = sc[3]
		var xf := Transform3D(Basis(Vector3.UP, syaw), sp)
		_st_box_xf(st_lug, xf, ssz, scol)
		_st_box_xf(st_lug, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, ssz.y * 0.5 + 0.08, 0.0)), Vector3(ssz.x * 0.36, 0.14, 0.04), c_strap)
		_st_box_xf(st_lug, xf, Vector3(ssz.x + 0.02, 0.05, ssz.z + 0.02), c_strap)

	# Baggage resting on the trolley cart
	var cart_xf := Transform3D(Basis(Vector3.UP, 0.18), Vector3(-1.55, 0.0, 0.85))
	_st_box_xf(st_lug, cart_xf * Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.52, 0.0)), Vector3(0.56, 0.56, 0.42), c_red)
	_st_box_xf(st_lug, cart_xf * Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.86, 0.0)), Vector3(0.20, 0.12, 0.04), c_strap)
	_st_box_xf(st_lug, cart_xf * Transform3D(Basis.IDENTITY, Vector3( 0.34, 0.46, 0.04)), Vector3(0.38, 0.44, 0.36), c_card)
	_st_box_xf(st_lug, cart_xf * Transform3D(Basis.IDENTITY, Vector3( 0.34, 0.46, 0.04)), Vector3(0.40, 0.04, 0.38), c_strap)

	# Mainland Mail & Gift Parcels stacked on East duckboard
	var parcels: Array[Array] = [
		[Vector3(0.76, 0.46, -0.68), Vector3(0.84, 0.60, 0.72),  0.04, c_card],
		[Vector3(1.74, 0.44, -0.64), Vector3(0.82, 0.56, 0.68), -0.05, c_card],
		[Vector3(1.22, 0.98, -0.66), Vector3(0.76, 0.46, 0.62),  0.08, c_card],
		[Vector3(0.82, 0.42,  0.34), Vector3(0.72, 0.52, 0.64), -0.06, c_card],
		[Vector3(1.72, 0.46,  0.36), Vector3(0.78, 0.60, 0.66),  0.05, c_ochre],
		[Vector3(1.68, 0.96,  0.34), Vector3(0.56, 0.42, 0.50), -0.10, c_card],
	]
	for pc in parcels:
		var pp: Vector3 = pc[0]
		var psz: Vector3 = pc[1]
		var pyaw: float = float(pc[2])
		var pcol: Color = pc[3]
		var xf := Transform3D(Basis(Vector3.UP, pyaw), pp)
		_st_box_xf(st_lug, xf, psz, pcol)
		_st_box_xf(st_lug, xf, Vector3(psz.x + 0.02, 0.05, psz.z + 0.02), c_strap)
		_st_box_xf(st_lug, xf, Vector3(0.05, psz.y + 0.02, psz.z + 0.02), c_strap)

	var lug_mat := StandardMaterial3D.new()
	lug_mat.vertex_color_use_as_albedo = true
	lug_mat.albedo_color = Color.WHITE
	lug_mat.roughness = 0.86
	lug_mat.metallic = 0.0
	lug_mat.metallic_specular = 0.18
	_custom_mats["luggage_vc"] = lug_mat
	var lug_mesh := st_lug.commit()
	lug_mesh.surface_set_material(0, lug_mat)
	var lug_mi := MeshInstance3D.new()
	lug_mi.name = "LuggageItemsMesh"
	lug_mi.mesh = lug_mesh
	lug_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lug_mi.visibility_range_end = 105.0
	lug_mi.visibility_range_end_margin = 12.0
	lug_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	lug_mi.set_meta("no_batch", true)
	bay.add_child(lug_mi)


func _build_tourist_map_board(world_pos: Vector3, rot_y: float) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")

	var kiosk := Node3D.new()
	kiosk.name = "TruongSaTouristMapBoard"
	kiosk.position = world_pos
	kiosk.rotation.y = rot_y
	add_child(kiosk)

	# Twin stone-footed ceremonial columns + framed double-supported board + coastal canopy cap
	for sx: float in [-1.62, 1.62]:
		WorldBuilderUtils.add_box(kiosk, Vector3(sx, 0.22, 0.0), Vector3(0.38, 0.44, 0.42), m_plinth, true, false)
		WorldBuilderUtils.add_box(kiosk, Vector3(sx, 1.48, 0.0), Vector3(0.16, 2.28, 0.16), m_white, false, false)
		WorldBuilderUtils.add_box(kiosk, Vector3(sx, 2.64, 0.0), Vector3(0.22, 0.08, 0.22), m_gold, false, false)

	# Board backing & golden frame (3.16 x 1.88m, centered at y = 1.68m)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 1.68, 0.0), Vector3(3.26, 1.98, 0.16), m_gold, true, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 1.68, 0.0), Vector3(3.10, 1.82, 0.18), m_white, false, false)
	# Crimson title header banner strip along top of map board (3.06m wide x 0.34m tall)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.40, 0.02), Vector3(3.06, 0.34, 0.18), m_red, false, false)
	# Crisp light cream legend footer strip inside gold border (high-contrast background for legend text, 0 extra DC!)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 0.91, 0.025), Vector3(2.96, 0.24, 0.18), m_cream, false, false)
	# Sloped coastal blue rain hood over kiosk
	var hood_f := WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.84,  0.22), Vector3(3.78, 0.10, 0.56), m_roof_b, false, false)
	hood_f.rotation.x = 0.28
	var hood_b := WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.84, -0.22), Vector3(3.78, 0.10, 0.56), m_roof_b, false, false)
	hood_b.rotation.x = -0.28
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.94, 0.0), Vector3(3.84, 0.10, 0.14), m_gold, false, false)

	# Illustrated programmatic Island Tourist Map texture (0 external files, crisp coastal diagram!)
	var map_tex := _generate_island_map_texture()
	var map_mat := StandardMaterial3D.new()
	map_mat.albedo_texture = map_tex
	map_mat.albedo_color = Color(0.94, 0.94, 0.93)
	map_mat.roughness = 0.82
	map_mat.metallic = 0.0
	map_mat.metallic_specular = 0.18
	map_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_custom_mats["island_tourist_map"] = map_mat

	var qm := QuadMesh.new()
	qm.size = Vector2(2.96, 1.16)
	qm.material = map_mat
	var mi := MeshInstance3D.new()
	mi.name = "TouristMapCanvas"
	mi.mesh = qm
	mi.position = Vector3(0.0, 1.63, 0.115)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 105.0
	mi.set_meta("no_batch", true)
	kiosk.add_child(mi)

	# Crisp Title Label3D — strictly sized to fit inside 3.06m crimson header bar with generous left/right margins!
	var title_lbl := Label3D.new()
	title_lbl.name = "TouristMapTitle"
	title_lbl.text = "SƠ ĐỒ THAM QUAN ĐẢO TRƯỜNG SA LỚN"
	title_lbl.position = Vector3(0.0, 2.40, 0.125)
	title_lbl.font_size = 44
	title_lbl.pixel_size = 0.0028
	title_lbl.modulate = Color(1.0, 0.92, 0.34)
	title_lbl.outline_size = 3
	title_lbl.outline_modulate = Color(0.26, 0.04, 0.04)
	title_lbl.shaded = false
	title_lbl.double_sided = false
	title_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	title_lbl.visibility_range_end = 95.0
	kiosk.add_child(title_lbl)

	# Crisp Wrapped Legend inside the light cream bottom bar (<= 2.76m wide, high-contrast navy on cream!)
	var legend_lbl := Label3D.new()
	legend_lbl.name = "TouristMapLegend"
	legend_lbl.text = "[VỊ TRÍ] BẠN ĐANG Ở ĐÂY: CẢNG ĐẤT LIỀN  ·  ĐƯỜNG BĂNG 09/27  ·  QUẢNG TRƯỜNG  ·  CHÙA  ·  HẢI ĐĂNG  ·  ÂU TÀU"
	legend_lbl.position = Vector3(0.0, 0.91, 0.128)
	legend_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	legend_lbl.width = 1420.0
	legend_lbl.font_size = 28
	legend_lbl.pixel_size = 0.0019
	legend_lbl.modulate = Color(0.08, 0.15, 0.28)
	legend_lbl.outline_size = 0
	legend_lbl.shaded = false
	legend_lbl.double_sided = false
	legend_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	legend_lbl.visibility_range_end = 70.0
	kiosk.add_child(legend_lbl)


func _generate_island_map_texture() -> ImageTexture:
	var w := 512
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Deep turquoise-blue ocean background with subtle coastal depth rings
	var c_deep := Color(0.12, 0.38, 0.62)
	var c_shall := Color(0.24, 0.62, 0.78)
	var c_sand := Color(0.90, 0.85, 0.70)
	var c_land := Color(0.42, 0.66, 0.38)
	var c_road := Color(0.84, 0.82, 0.76)
	var c_runway := Color(0.32, 0.35, 0.40)
	var c_pier := Color(0.76, 0.77, 0.76)
	var c_red := Color(0.88, 0.16, 0.14)
	var c_gold := Color(0.96, 0.80, 0.18)
	var c_blue_roof := Color(0.16, 0.42, 0.72)

	var cx := float(w) * 0.50
	var cy := float(h) * 0.44
	for y in range(h):
		for x in range(w):
			var dx := (float(x) - cx) / 172.0
			var dy := (float(y) - cy) / 86.0
			var r := pow(pow(absf(dx), 2.4) + pow(absf(dy), 2.4), 1.0 / 2.4)
			var col := c_deep
			if r < 0.86:
				col = c_land
			elif r < 0.96:
				col = c_sand
			elif r < 1.24:
				col = c_shall
			# Crisp nautical chart grid lines
			if (x % 32 == 0 or y % 32 == 0) and r > 0.98:
				col = col.lerp(Color(0.82, 0.92, 0.98), 0.18)
			img.set_pixel(x, y, col)

	# Helper to paint filled rectangles cleanly onto map image
	var fill_rect := func(rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
		for yy in range(maxi(0, ry), mini(h, ry + rh)):
			for xx in range(maxi(0, rx), mini(w, rx + rw)):
				img.set_pixel(xx, yy, col)

	# Runway 09/27 (North strip)
	fill_rect.call(118, 52, 276, 18, c_runway)
	for sx in range(130, 384, 22):
		fill_rect.call(sx, 60, 12, 2, Color(0.95, 0.95, 0.92))
	# Central Parade Plaza & E-W Spine Avenue
	fill_rect.call(224, 108, 64, 54, c_road)
	fill_rect.call(122, 124, 260, 10, c_road)
	# South Naval Port & Finger Piers (SE)
	fill_rect.call(260, 162, 10, 44, c_pier)
	fill_rect.call(260, 198, 128, 12, c_pier)
	fill_rect.call(320, 210, 10, 30, c_pier)
	fill_rect.call(354, 210, 10, 32, c_pier)
	# SW Fishing Lock & Breakwater
	fill_rect.call(112, 174, 62, 12, c_pier)
	fill_rect.call(136, 186, 8, 22, c_pier)
	# Mainland Passenger Port & Grand Causeway (South-Center-West)
	fill_rect.call(234, 162, 10, 30, c_pier)
	fill_rect.call(186, 188, 60, 12, c_pier)
	# Landmark markers: Flagpole/HQ (gold), Pagoda/Lighthouse (gold), Terminal (blue), "YOU ARE HERE" pin (red+gold)!
	fill_rect.call(252, 130, 8, 8, c_gold)       # Monument & Flagpole
	fill_rect.call(374, 159, 8, 8, c_gold)       # Lighthouse (SE Cape 216, -138)
	fill_rect.call(324, 134, 8, 8, c_red)        # Pagoda
	fill_rect.call(214, 186, 14, 8, c_blue_roof) # Passenger Terminal
	# "YOU ARE HERE" bright crimson-gold bullseye on Mainland Port!
	for yy in range(180, 206):
		for xx in range(210, 236):
			var d := Vector2(float(xx - 223), float(yy - 193)).length()
			if d <= 9.0:
				img.set_pixel(xx, yy, c_gold if d <= 4.0 else c_red)
	# Crisp border inset
	fill_rect.call(0, 0, w, 4, c_gold)
	fill_rect.call(0, h - 4, w, 4, c_gold)
	fill_rect.call(0, 0, 4, h, c_gold)
	fill_rect.call(w - 4, 0, 4, h, c_gold)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ==============================================================================
# 4B. EAST ARRIVAL ZONE (TICKET KIOSK, SHADED NOOKS, TROLLEY BAY) &
#     EAST EXPRESS FLOATING PIER (X[-16.9..-9.5], Z[-36.5..-25.0])
#     Leaves 15.5m (>15m!) clear of Naval Port Causeway (X = 6.0)!
# ==============================================================================
func _build_east_zone_and_express_pier() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y # 2.85m
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_wood := WorldBuilderUtils.get_mat("wood_deck")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_conc_dk := WorldBuilderUtils.get_mat("concrete_dark")
	var m_led := _get_warm_led_mat()

	# 1. Ticket & Security Control Kiosk at East edge (-19.2, 2.85, -42.5) facing West — widens KamAZ truck corridor to >= 6.8m!
	var kiosk := Node3D.new()
	kiosk.name = "TicketSecurityKiosk"
	kiosk.position = Vector3(-19.2, py, -42.5)
	kiosk.rotation.y = -PI * 0.5
	add_child(kiosk)
	# Plinth base + lower stucco body (3.8 x 2.8m) + upper fascia collar + solid collider
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 0.12, 0.0), Vector3(3.94, 0.24, 2.94), m_plinth, true, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 0.64, 0.0), Vector3(3.80, 0.88, 2.80), m_cream, true, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.50, 0.0), Vector3(3.84, 0.56, 2.84), m_white, false, false)
	# 4 corner structural pilasters framing wrap-around panoramic service windows (Y = 1.08..2.22m)
	for kx: float in [-1.78, 1.78]:
		for kz: float in [-1.28, 1.28]:
			WorldBuilderUtils.add_box(kiosk, Vector3(kx, 1.65, kz), Vector3(0.24, 1.18, 0.24), m_white, true, false)
	# Recessed tinted glass panels on South (+Z), East (+X), West (-X) & North (-Z)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 1.65,  1.32), Vector3(3.32, 1.12, 0.08), m_glass, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 1.65, -1.32), Vector3(3.32, 1.12, 0.08), m_cream, true, false)
	WorldBuilderUtils.add_box(kiosk, Vector3( 1.82, 1.65, 0.0), Vector3(0.08, 1.12, 2.32), m_glass, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(-1.82, 1.65, 0.0), Vector3(0.08, 1.12, 2.32), m_glass, false, false)
	# Crisp stainless window mullions & ticket pass-through trays + external service counter shelves (South & East)
	for mx: float in [-0.62, 0.62]:
		WorldBuilderUtils.add_box(kiosk, Vector3(mx, 1.65, 1.36), Vector3(0.06, 1.14, 0.08), m_stainless, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 1.08,  1.54), Vector3(3.46, 0.08, 0.42), m_stainless, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(2.02, 1.08, 0.0), Vector3(0.38, 0.08, 2.36), m_stainless, false, false)
	# Night emissive counter LED strips under eaves & subtle glowing interior counter bar (0 dynamic lights!)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.36,  1.56), Vector3(3.40, 0.04, 0.14), m_led, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(2.04, 2.36, 0.0), Vector3(0.14, 0.04, 2.32), m_led, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 1.24,  1.22), Vector3(2.80, 0.06, 0.12), m_led, false, false)
	# Wide overhanging coastal navy-blue awning canopy & crisp crimson-gold signage fascia
	var k_roof := WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.94, 0.14), Vector3(4.86, 0.16, 4.02), m_roof_b, false, false)
	k_roof.rotation.x = 0.07
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.78, 0.14), Vector3(4.68, 0.08, 3.84), m_white, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.66, 2.08), Vector3(4.66, 0.34, 0.08), m_red, false, false)
	WorldBuilderUtils.add_box(kiosk, Vector3(0.0, 2.48, 2.09), Vector3(4.72, 0.06, 0.10), m_gold, false, false)
	_add_port_label(kiosk, "TicketKioskSignS", "KIỂM SOÁT AN NINH & VÉ TÀU", Vector3(0.0, 2.66, 2.15), 0.0, 38, 0.0033, Color(1.0, 0.93, 0.38), Color(0.24, 0.04, 0.04), 85.0)
	_add_port_label(kiosk, "TicketKioskSignE", "VÉ TÀU CAO TỐC", Vector3(2.38, 2.68, 0.10), PI * 0.5, 34, 0.0031, Color(1.0, 0.93, 0.38), Color(0.24, 0.04, 0.04), 75.0)

	# 2. Two Shaded Bench / Planter Nooks cleanly flanking East & SE quay edges (clear of Kiosk, Express Arch, bollards & >= 6.8m KamAZ corridor!)
	for nook_spec: Array in [
		[Vector3(-18.35, py, -38.30), 0.0],
		[Vector3(-21.20, py, -33.65), -PI * 0.5],
	]:
		var nook := Node3D.new()
		nook.position = nook_spec[0] as Vector3
		nook.rotation.y = float(nook_spec[1])
		add_child(nook)
		_add_coastal_waiting_bench(nook, Vector3(0.0, 0.0, 0.0), -PI * 0.5)
		# Compact coastal pergola shade roof + rear steel posts + warm night emissive ceiling strip
		for pz: float in [-1.10, 1.10]:
			WorldBuilderUtils.add_box(nook, Vector3(0.62, 1.32, pz), Vector3(0.12, 2.64, 0.12), m_white, true, false)
			WorldBuilderUtils.add_box(nook, Vector3(0.08, 2.60, pz), Vector3(1.24, 0.10, 0.12), m_white, false, false)
		var n_roof := WorldBuilderUtils.add_box(nook, Vector3(0.04, 2.72, 0.0), Vector3(1.44, 0.10, 2.64), m_roof_b, false, false)
		n_roof.rotation.z = 0.07
		WorldBuilderUtils.add_box(nook, Vector3(0.08, 2.58, 0.0), Vector3(0.12, 0.035, 1.96), m_led, false, false)
		# Flanking square tropical stone planter boxes (floral clusters instanced in PortFloralPlantersMM -> 0 DC!)
		for fl_z: float in [-1.35, 1.35]:
			WorldBuilderUtils.add_box(nook, Vector3(0.05, 0.21, fl_z), Vector3(0.62, 0.42, 0.62), m_cream, true, false)
			WorldBuilderUtils.add_box(nook, Vector3(0.05, 0.44, fl_z), Vector3(0.68, 0.06, 0.68), m_white, false, false)
			WorldBuilderUtils.add_box(nook, Vector3(0.05, 0.40, fl_z), Vector3(0.52, 0.05, 0.52), m_soil, false, false)

	# 3. Luggage Trolley Parking Bay relocated North-West beside terminal (-35.0, 2.85, -46.2) -> opens straight truck corridor to (-34, -39)!
	var tbay := Node3D.new()
	tbay.name = "LuggageTrolleyParkingBay"
	tbay.position = Vector3(-35.0, py, -46.2)
	add_child(tbay)
	WorldBuilderUtils.add_box(tbay, Vector3( 0.0, 0.015,  0.96), Vector3(3.40, 0.02, 0.10), m_yellow, false, false)
	WorldBuilderUtils.add_box(tbay, Vector3( 0.0, 0.015, -0.96), Vector3(3.40, 0.02, 0.10), m_yellow, false, false)
	WorldBuilderUtils.add_box(tbay, Vector3(-1.66, 0.015, 0.0), Vector3(0.10, 0.02, 2.02), m_yellow, false, false)
	WorldBuilderUtils.add_box(tbay, Vector3( 1.66, 0.015, 0.0), Vector3(0.10, 0.02, 2.02), m_yellow, false, false)
	# Stainless bay corral railing along North (-Z) & West (-X) edges
	for rx: float in [-1.62, 0.0, 1.62]:
		WorldBuilderUtils.add_cylinder(tbay, Vector3(rx, 0.44, -0.92), 0.035, 0.038, 0.88, m_stainless, false, false, 8)
	WorldBuilderUtils.add_cylinder(tbay, Vector3(-1.62, 0.44, 0.90), 0.035, 0.038, 0.88, m_stainless, false, false, 8)
	WorldBuilderUtils.add_box(tbay, Vector3(0.0, 0.84, -0.92), Vector3(3.26, 0.05, 0.05), m_stainless, true, false)
	WorldBuilderUtils.add_box(tbay, Vector3(-1.62, 0.84, 0.0), Vector3(0.05, 0.05, 1.84), m_stainless, true, false)
	# Overhead blue-gold trolley bay sign plate
	WorldBuilderUtils.add_box(tbay, Vector3(0.0, 1.44, -0.92), Vector3(0.07, 1.18, 0.07), m_steel, false, false)
	WorldBuilderUtils.add_box(tbay, Vector3(0.0, 1.98, -0.92), Vector3(1.66, 0.36, 0.08), m_gold, false, false)
	WorldBuilderUtils.add_box(tbay, Vector3(0.0, 1.98, -0.91), Vector3(1.56, 0.28, 0.09), m_roof_b, false, false)
	_add_port_label(tbay, "TrolleyBaySign", "XE ĐẨY HÀNH LÝ", Vector3(0.0, 1.98, -0.84), 0.0, 32, 0.0026, Color(1.0, 0.94, 0.42), Color(0.05, 0.12, 0.24), 65.0)
	# 3 neatly parked stainless passenger baggage trolleys (0 extra DC!)
	_add_luggage_trolley(tbay, Vector3(-0.92, 0.0, 0.06), PI * 0.5, false)
	_add_luggage_trolley(tbay, Vector3( 0.00, 0.0, 0.06), PI * 0.5, false)
	_add_luggage_trolley(tbay, Vector3( 0.92, 0.0, 0.06), PI * 0.5, false)

	# 4. East Express Floating Pier: X[-16.9..-9.5], Z[-36.5..-25.0] (15.5m clear of Naval Causeway X=6.0!)
	var pier := Node3D.new()
	pier.name = "EastExpressFloatingPier"
	add_child(pier)
	var pont_y: float = 1.55 # Floating pontoon boarding deck matching Truong Sa Express aft deck Y=1.55m!

	# 4a. Shore Entry Gateway Arch at X = -16.95, Z = -34.8 (3.04m clear walk opening)
	for gz: float in [-36.32, -33.28]:
		WorldBuilderUtils.add_box(pier, Vector3(-16.95, py + 0.24, gz), Vector3(0.42, 0.48, 0.42), m_plinth, true, false)
		WorldBuilderUtils.add_box(pier, Vector3(-16.95, py + 1.62, gz), Vector3(0.22, 2.38, 0.22), m_white, true, false)
		WorldBuilderUtils.add_box(pier, Vector3(-16.95, py + 2.82, gz), Vector3(0.30, 0.10, 0.30), m_gold, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(-16.95, py + 3.04, -34.80), Vector3(0.34, 0.44, 3.66), m_roof_b, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(-16.95, py + 3.29, -34.80), Vector3(0.42, 0.08, 3.78), m_gold, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(-16.95, py + 2.79, -34.80), Vector3(0.18, 0.04, 2.86), m_led, false, false)
	_add_port_label(pier, "ExpressPierArchW", "BẾN TÀU CAO TỐC · TRƯỜNG SA EXPRESS", Vector3(-17.16, py + 3.04, -34.80), -PI * 0.5, 36, 0.0028, Color(1.0, 0.93, 0.38), Color(0.06, 0.14, 0.28), 90.0)
	_add_port_label(pier, "ExpressPierArchE", "BẾN TÀU CAO TỐC · TRƯỜNG SA EXPRESS", Vector3(-16.74, py + 3.04, -34.80),  PI * 0.5, 36, 0.0028, Color(1.0, 0.93, 0.38), Color(0.06, 0.14, 0.28), 90.0)

	# 4b. Walkable Sloped Boarding Gangway Bridge: (-16.9, 2.85, -34.8) -> (-12.8, 1.55, -34.8), width 2.8m
	WorldBuilderUtils.add_ramp(pier, Vector3(-16.9, py, -34.8), Vector3(-12.8, pont_y, -34.8), 2.80, m_wood, 0.24)
	# Twin steel side stringers, angled guardrails & sloped safety colliders along gangway
	var gw_dx := 4.1
	var gw_dy := pont_y - py # -1.30m
	var gw_len := sqrt(gw_dx * gw_dx + gw_dy * gw_dy)
	var gw_tilt := atan2(gw_dy, gw_dx)
	for side_z: float in [-36.15, -33.45]:
		var ra := Vector3(-16.9, py + 1.02, side_z)
		var rb := Vector3(-12.8, pont_y + 1.02, side_z)
		WorldBuilderUtils._add_beam_between(pier, ra, rb, 0.08, 0.08, m_white, false)
		WorldBuilderUtils._add_beam_between(pier, ra - Vector3(0.0, 0.48, 0.0), rb - Vector3(0.0, 0.48, 0.0), 0.06, 0.06, m_stainless, false)
		WorldBuilderUtils._add_beam_between(pier, Vector3(-16.9, py - 0.08, side_z), Vector3(-12.8, pont_y - 0.08, side_z), 0.14, 0.24, m_steel, false)
		for rt: float in [0.0, 0.25, 0.50, 0.75, 1.0]:
			var rp := ra.lerp(rb, rt)
			WorldBuilderUtils.add_box(pier, Vector3(rp.x, rp.y - 0.50, side_z), Vector3(0.08, 1.02, 0.08), m_white, false, false)
		# Invisible sloped handrail collider preventing fall-off
		var gw_col_body := StaticBody3D.new()
		gw_col_body.collision_layer = 1
		gw_col_body.collision_mask = 0
		gw_col_body.position = Vector3(-14.85, (py + pont_y) * 0.5 + 0.52, side_z)
		gw_col_body.rotation.z = gw_tilt
		var gw_cs := CollisionShape3D.new()
		var gw_bx := BoxShape3D.new()
		gw_bx.size = Vector3(gw_len, 1.04, 0.16)
		gw_cs.shape = gw_bx
		gw_col_body.add_child(gw_cs)
		pier.add_child(gw_col_body)

	# 4c. Main Floating Pontoon Deck: X[-12.8..-9.5], Z[-36.5..-25.0] (3.3m x 11.5m, top Y = 1.55m, solid collider!)
	WorldBuilderUtils.add_box(pier, Vector3(-11.15, pont_y - 0.13, -30.75), Vector3(3.30, 0.26, 11.50), m_wood, true, false, "ExpressPontoonDeck")
	# Perimeter steel deck edging & yellow safety threshold stripe along South boarding gate X[-12.25..-10.05]
	WorldBuilderUtils.add_box(pier, Vector3(-11.15, pont_y - 0.28, -30.75), Vector3(3.42, 0.18, 11.62), m_steel, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(-11.15, pont_y + 0.015, -25.16), Vector3(2.20, 0.02, 0.24), m_yellow, false, false)
	# Twin heavy dark marine buoyancy pontoon hulls submerged cleanly into water (Y in [-1.15..1.20])
	WorldBuilderUtils.add_box(pier, Vector3(-12.18, 0.02, -30.75), Vector3(0.95, 2.34, 11.20), m_conc_dk, false, false)
	WorldBuilderUtils.add_box(pier, Vector3(-10.12, 0.02, -30.75), Vector3(0.95, 2.34, 11.20), m_conc_dk, false, false)
	# Heavy black rubber dock fender bumpers along South ferry boarding face (Z = -24.92, clear of SW/SE pilings!)
	for fx: float in [-12.05, -11.15, -10.25]:
		WorldBuilderUtils.add_box(pier, Vector3(fx, 0.72, -24.92), Vector3(0.68, 1.38, 0.22), m_rubber, false, false)

	# 4d. 4 Steel Guide Dolphin Pilings anchoring pontoon to seabed (-5.5m -> +3.10m) + Red/Green seaward beacon caps!
	var piling_specs: Array[Array] = [
		[Vector3(-12.60, 0.0, -36.30), false, false],
		[Vector3( -9.70, 0.0, -36.30), false, false],
		[Vector3(-12.60, 0.0, -25.20), true,  true],  # SW seaward tip: Green starboard harbor light
		[Vector3( -9.70, 0.0, -25.20), true,  false], # SE seaward tip: Red port warning light
	]
	for ps in piling_specs:
		var pp: Vector3 = ps[0]
		var has_beacon: bool = bool(ps[1])
		var is_green: bool = bool(ps[2])
		WorldBuilderUtils.add_cylinder(pier, Vector3(pp.x, -1.20, pp.z), 0.20, 0.22, 8.60, m_steel, true, false, 10)
		WorldBuilderUtils.add_cylinder(pier, Vector3(pp.x, 2.38, pp.z), 0.21, 0.21, 1.38, m_white, false, false, 10)
		WorldBuilderUtils.add_cylinder(pier, Vector3(pp.x, 1.62, pp.z), 0.28, 0.28, 0.22, m_yellow, false, false, 10)
		if has_beacon:
			var bmat := WorldBuilderUtils.get_mat("beacon_green" if is_green else "beacon_red")
			WorldBuilderUtils.add_cylinder(pier, Vector3(pp.x, 3.22, pp.z), 0.14, 0.16, 0.28, bmat, false, false, 8)
		else:
			WorldBuilderUtils.add_cylinder(pier, Vector3(pp.x, 3.16, pp.z), 0.22, 0.22, 0.14, m_gold, false, false, 8)

	# 4e. Pontoon Perimeter Safety Railings (with colliders, strictly leaving South Boarding Gate X[-12.25..-10.05] OPEN!)
	var rail_runs: Array[Array] = [
		# [center_pos, size_xz_len, is_along_z]
		[Vector3(-11.15, pont_y, -36.38), 3.10, false], # North edge
		[Vector3( -9.62, pont_y, -30.75), 11.20, true], # East edge
		[Vector3(-12.68, pont_y, -29.30), 8.20, true],  # West edge (Z[-33.4..-25.2], clear of gangway entry!)
	]
	for rr in rail_runs:
		var rc: Vector3 = rr[0]
		var rlen: float = float(rr[1])
		var along_z: bool = bool(rr[2])
		var top_sz := Vector3(0.08, 0.08, rlen) if along_z else Vector3(rlen, 0.08, 0.08)
		var mid_sz := Vector3(0.05, 0.05, rlen) if along_z else Vector3(rlen, 0.05, 0.05)
		var col_sz := Vector3(0.16, 1.06, rlen) if along_z else Vector3(rlen, 1.06, 0.16)
		WorldBuilderUtils.add_box(pier, rc + Vector3(0.0, 1.02, 0.0), top_sz, m_white, false, false)
		WorldBuilderUtils.add_box(pier, rc + Vector3(0.0, 0.54, 0.0), mid_sz, m_stainless, false, false)
		# Vertical stanchion posts every ~1.8m
		var segs := maxi(2, int(round(rlen / 1.85)))
		for si in range(segs + 1):
			var off := lerpf(-rlen * 0.5, rlen * 0.5, float(si) / float(segs))
			var ppos := rc + (Vector3(0.0, 0.52, off) if along_z else Vector3(off, 0.52, 0.0))
			WorldBuilderUtils.add_box(pier, ppos, Vector3(0.08, 1.04, 0.08), m_white, false, false)
		# Single clean collider per edge
		var r_body := StaticBody3D.new()
		r_body.collision_layer = 1
		r_body.collision_mask = 0
		r_body.position = rc + Vector3(0.0, 0.53, 0.0)
		var r_cs := CollisionShape3D.new()
		var r_bx := BoxShape3D.new()
		r_bx.size = col_sz
		r_cs.shape = r_bx
		r_body.add_child(r_cs)
		pier.add_child(r_body)

	# 4f. 4 Marine Yellow Mooring Bollards on Pontoon (bollards #3 & #4 match Truong Sa Express South-face mooring lines!)
	for bpos: Vector3 in [
		Vector3(-12.35, pont_y, -31.80),
		Vector3(-12.35, pont_y, -28.30),
		Vector3(-12.35, pont_y, -25.85),
		Vector3(-10.05, pont_y, -25.85),
	]:
		WorldBuilderUtils.add_box(pier, bpos + Vector3(0.0, 0.04, 0.0), Vector3(0.36, 0.08, 0.36), m_steel, false, false)
		WorldBuilderUtils.add_cylinder(pier, bpos + Vector3(0.0, 0.24, 0.0), 0.13, 0.15, 0.36, m_yellow, true, false, 8)
		WorldBuilderUtils.add_cylinder(pier, bpos + Vector3(0.0, 0.44, 0.0), 0.18, 0.15, 0.08, m_yellow, false, false, 8)


# ==============================================================================
# 4C. NORTH DROP-OFF APRON (TerminalApron: X[-70..-42], Z[-55.6..-49.5])
#     Jeep Pickup Canopy, Benches at (-56, -53.6), 4 Planters, Mailbox/Info Kiosk
#     & Continuous North Edge Safety Railing along Z = -55.8 (with collider)!
# ==============================================================================
func _build_north_dropoff_apron() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y # 2.85m
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_led := _get_warm_led_mat()

	# 1. Jeep Passenger Pickup / Drop-off Canopy centered at (-56.0, py, -53.2)
	#    Clear height 3.35m (>2.2m Jeep roof), cleanly clearing stone benches (-64,-52.4) & (-48,-52.4) & Terminal eave (-50.15)!
	var canopy := Node3D.new()
	canopy.name = "NorthJeepDropoffCanopy"
	canopy.position = Vector3(-56.0, py, -53.2)
	add_child(canopy)
	# Yellow pavement pickup bay lane stripe along South side of canopy
	WorldBuilderUtils.add_box(canopy, Vector3(0.0, 0.015, 2.25), Vector3(10.6, 0.02, 0.14), m_yellow, false, false)
	WorldBuilderUtils.add_box(canopy, Vector3(-5.25, 0.015, 1.35), Vector3(0.14, 0.02, 1.90), m_yellow, false, false)
	WorldBuilderUtils.add_box(canopy, Vector3( 5.25, 0.015, 1.35), Vector3(0.14, 0.02, 1.90), m_yellow, false, false)
	# 4 coastal plinth-and-steel columns spanning 10.0m wide x 3.6m deep (wide clear bay for pickup & waiting!)
	for cx: float in [-5.0, 5.0]:
		for cz: float in [-1.80, 1.80]:
			WorldBuilderUtils.add_box(canopy, Vector3(cx, 0.28, cz), Vector3(0.42, 0.56, 0.42), m_plinth, true, false)
			WorldBuilderUtils.add_cylinder(canopy, Vector3(cx, 1.96, cz), 0.12, 0.14, 2.86, m_white, false, false, 8)
			WorldBuilderUtils.add_box(canopy, Vector3(cx, 3.40, cz), Vector3(0.36, 0.10, 0.36), m_gold, false, false)
	# Sloped coastal blue canopy roof, crisp white soffit & warm night emissive LED strip (0 dynamic lights!)
	WorldBuilderUtils.add_box(canopy, Vector3(0.0, 3.46, 0.0), Vector3(10.7, 0.14, 4.10), m_white, false, false)
	WorldBuilderUtils.add_box(canopy, Vector3(0.0, 3.37, 0.0), Vector3(8.8, 0.04, 0.18), m_led, false, false)
	WorldBuilderUtils.add_pitched_gable_roof(canopy, Vector3(0.0, 3.54, 0.0), 10.6, 3.9, 0.78, m_roof_b, m_white, 0.46, true, false)
	WorldBuilderUtils.add_box(canopy, Vector3(0.0, 3.50, 2.08), Vector3(7.4, 0.34, 0.08), m_roof_b, false, false)
	WorldBuilderUtils.add_box(canopy, Vector3(0.0, 3.32, 2.09), Vector3(7.5, 0.05, 0.10), m_gold, false, false)
	_add_port_label(canopy, "NorthDropoffSignS", "KHU VỰC CHỜ & TIỄN KHÁCH HẬU SẢNH", Vector3(0.0, 3.50, 2.15), 0.0, 34, 0.0030, Color(1.0, 0.93, 0.38), Color(0.06, 0.14, 0.28), 80.0)
	_add_port_label(canopy, "NorthDropoffSignN", "KHU VỰC CHỜ & TIỄN KHÁCH HẬU SẢNH", Vector3(0.0, 3.50, -2.15), PI, 34, 0.0030, Color(1.0, 0.93, 0.38), Color(0.06, 0.14, 0.28), 80.0)

	# 2. Shaded Waiting Benches centered at (-56.0, py, -53.6) under canopy
	_add_coastal_waiting_bench(self, Vector3(-57.6, py, -53.6), 0.0)
	_add_coastal_waiting_bench(self, Vector3(-54.4, py, -53.6), 0.0)

	# 3. 4 Tropical Flowering Planters along North Apron (planters #2/#3 at -63.2/-48.8 cleanly clear canopy columns at -61/-51!)
	for px: float in [-67.2, -63.2, -48.8, -44.8]:
		var bp := Vector3(px, py, -54.8)
		WorldBuilderUtils.add_box(self, bp + Vector3(0.0, 0.22, 0.0), Vector3(1.85, 0.44, 0.92), m_cream, true, false)
		WorldBuilderUtils.add_box(self, bp + Vector3(0.0, 0.47, 0.0), Vector3(1.95, 0.06, 1.02), m_white, false, false)
		WorldBuilderUtils.add_box(self, bp + Vector3(0.0, 0.42, 0.0), Vector3(1.69, 0.06, 0.76), m_soil, false, false)

	# 4. Vietnamese Postal Mailbox & Info Kiosk at (-44.2, py, -52.2) (clear of bench -48,-52.4 & planter -40.2,-53.2!)
	var post_kiosk := Node3D.new()
	post_kiosk.name = "NorthApronMailboxInfoKiosk"
	post_kiosk.position = Vector3(-44.2, py, -52.2)
	post_kiosk.rotation.y = -0.32
	add_child(post_kiosk)
	# Bright yellow-and-red Vietnam Post coastal mailbox pillar (left side)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(-0.78, 0.14, 0.0), Vector3(0.56, 0.28, 0.52), m_plinth, true, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(-0.78, 0.74, 0.0), Vector3(0.46, 0.92, 0.42), m_yellow, true, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(-0.78, 1.24, 0.0), Vector3(0.52, 0.14, 0.48), m_red, false, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(-0.78, 0.98, 0.22), Vector3(0.32, 0.06, 0.04), m_steel, false, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(-0.78, 0.72, 0.22), Vector3(0.34, 0.18, 0.03), m_red, false, false)
	# Sleek coastal Info Stand with hooded roof & warm night LED bar (right side)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(0.36, 0.14, 0.0), Vector3(1.24, 0.28, 0.34), m_plinth, true, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(-0.18, 1.12, 0.0), Vector3(0.08, 1.76, 0.08), m_white, false, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3( 0.90, 1.12, 0.0), Vector3(0.08, 1.76, 0.08), m_white, false, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(0.36, 1.38, 0.0), Vector3(1.20, 0.96, 0.12), m_gold, true, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(0.36, 1.38, 0.01), Vector3(1.10, 0.86, 0.12), m_roof_b, false, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(0.36, 1.98, 0.05), Vector3(1.42, 0.10, 0.46), m_roof_b, false, false)
	WorldBuilderUtils.add_box(post_kiosk, Vector3(0.36, 1.90, 0.12), Vector3(1.16, 0.04, 0.10), m_led, false, false)
	_add_port_label(post_kiosk, "PostInfoLabel", "BƯU ĐIỆN TRƯỜNG SA\nHÒM THƯ & THÔNG TIN", Vector3(0.36, 1.40, 0.09), 0.0, 28, 0.0022, Color(1.0, 0.94, 0.44), Color(0.05, 0.12, 0.24), 60.0)

	# 5. North Edge Safety Railing along Z = -55.8 (X[-73.8..-38.2]) + East/West return railings (with solid colliders!)
	var n_rail_len := 35.6 # -73.8 to -38.2
	WorldBuilderUtils.add_box(self, Vector3(-56.0, py + 0.09, -55.80), Vector3(n_rail_len, 0.18, 0.22), m_plinth, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-56.0, py + 1.02, -55.80), Vector3(n_rail_len, 0.09, 0.12), m_white, false, false)
	WorldBuilderUtils.add_box(self, Vector3(-56.0, py + 0.56, -55.80), Vector3(n_rail_len, 0.05, 0.07), m_stainless, false, false)
	for pi in range(13):
		var rx := lerpf(-73.8, -38.2, float(pi) / 12.0)
		WorldBuilderUtils.add_box(self, Vector3(rx, py + 0.54, -55.80), Vector3(0.14, 1.04, 0.14), m_white, false, false)
		WorldBuilderUtils.add_box(self, Vector3(rx, py + 1.09, -55.80), Vector3(0.18, 0.06, 0.18), m_cream, false, false)
	var nr_body := StaticBody3D.new()
	nr_body.name = "NorthApronSafetyRailingCollider"
	nr_body.collision_layer = 1
	nr_body.collision_mask = 0
	nr_body.position = Vector3(-56.0, py + 0.56, -55.80)
	var nr_cs := CollisionShape3D.new()
	var nr_bx := BoxShape3D.new()
	nr_bx.size = Vector3(n_rail_len, 1.12, 0.24)
	nr_cs.shape = nr_bx
	nr_body.add_child(nr_cs)
	add_child(nr_body)

	# East & West short return safety railings along TerminalApron edges (Z[-55.8..-48.2])
	for side_x: float in [-73.80, -38.20]:
		WorldBuilderUtils.add_box(self, Vector3(side_x, py + 0.09, -52.0), Vector3(0.22, 0.18, 7.6), m_plinth, false, false)
		WorldBuilderUtils.add_box(self, Vector3(side_x, py + 1.02, -52.0), Vector3(0.12, 0.09, 7.6), m_white, false, false)
		WorldBuilderUtils.add_box(self, Vector3(side_x, py + 0.56, -52.0), Vector3(0.07, 0.05, 7.6), m_stainless, false, false)
		for rz: float in [-53.3, -50.8, -48.2]:
			WorldBuilderUtils.add_box(self, Vector3(side_x, py + 0.54, rz), Vector3(0.14, 1.04, 0.14), m_white, false, false)
		var sr_body := StaticBody3D.new()
		sr_body.collision_layer = 1
		sr_body.collision_mask = 0
		sr_body.position = Vector3(side_x, py + 0.56, -52.0)
		var sr_cs := CollisionShape3D.new()
		var sr_bx := BoxShape3D.new()
		sr_bx.size = Vector3(0.24, 1.12, 7.6)
		sr_cs.shape = sr_bx
		sr_body.add_child(sr_cs)
		add_child(sr_body)


# ==============================================================================
# 4D. WEST CARGO BERTH (X[-109.2..-88.5], Z[-38.8..-33.5])
#     Cargo Tally Booth at (-91.5, 2.85, -43.5), 2 Flatbed Handcarts,
#     Batched Strapped Cargo Crates (1 DC <115m) & Safety Cones/Bollards (1 DC)!
# ==============================================================================
func _build_safety_cone_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_base := Color(0.14, 0.15, 0.16)
	var c_org := Color(0.92, 0.34, 0.08)
	var c_wht := Color(0.95, 0.96, 0.96)
	# Weighted rubber base + 3-tier reflective orange-white-orange coastal safety cone (height 0.68m)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.025, 0.0)), Vector3(0.36, 0.05, 0.36), c_base)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)), Vector3(0.24, 0.22, 0.24), c_org)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.36, 0.0)), Vector3(0.18, 0.18, 0.18), c_wht)
	_st_box_xf(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.56, 0.0)), Vector3(0.11, 0.22, 0.11), c_org)
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.72
	mat.metallic = 0.0
	mat.metallic_specular = 0.20
	_custom_mats["safety_cone_vc"] = mat
	mesh.surface_set_material(0, mat)
	return mesh


func _build_west_cargo_berth() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y # 2.85m
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof_b := WorldBuilderUtils.get_mat("roof_blue")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	var m_plinth := WorldBuilderUtils.get_mat("plinth_base")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_wood := WorldBuilderUtils.get_mat("wood_deck")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_led := _get_warm_led_mat()

	# 1. Cargo Tally Booth at (-91.5, 2.85, -43.5) — clears Containers (X<=-94.7), Pallets (X>=-88.2) & Crane!
	var tally := Node3D.new()
	tally.name = "CargoTallyBooth"
	tally.position = Vector3(-91.5, py, -43.5)
	add_child(tally)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 0.10, 0.0), Vector3(2.94, 0.20, 2.54), m_plinth, true, false)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 0.62, 0.0), Vector3(2.80, 0.86, 2.40), m_cream, true, false)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 2.36, 0.0), Vector3(2.84, 0.42, 2.44), m_white, false, false)
	for tx: float in [-1.28, 1.28]:
		for tz: float in [-1.08, 1.08]:
			WorldBuilderUtils.add_box(tally, Vector3(tx, 1.60, tz), Vector3(0.22, 1.12, 0.22), m_steel, true, false)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 1.60,  1.12), Vector3(2.34, 1.06, 0.08), m_glass, false, false)
	WorldBuilderUtils.add_box(tally, Vector3( 1.32, 1.60, 0.0), Vector3(0.08, 1.06, 1.94), m_glass, false, false)
	WorldBuilderUtils.add_box(tally, Vector3(-1.32, 1.60, 0.0), Vector3(0.08, 1.06, 1.94), m_cream, true, false)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 1.60, -1.12), Vector3(2.34, 1.06, 0.08), m_cream, true, false)
	# External tally counter ledge & warm night LED overhang strip (0 dynamic lights!)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 1.05, 1.34), Vector3(2.40, 0.07, 0.36), m_steel, false, false)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 2.46, 1.36), Vector3(2.40, 0.04, 0.12), m_led, false, false)
	var t_roof := WorldBuilderUtils.add_box(tally, Vector3(0.0, 2.74, 0.12), Vector3(3.46, 0.14, 3.24), m_roof_b, false, false)
	t_roof.rotation.x = 0.08
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 2.52, 1.56), Vector3(3.26, 0.28, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(tally, Vector3(0.0, 2.37, 1.57), Vector3(3.30, 0.05, 0.09), m_yellow, false, false)
	_add_port_label(tally, "TallyBoothSign", "KIỂM ĐẾM HÀNG HÓA", Vector3(0.0, 2.52, 1.63), 0.0, 34, 0.0029, Color(1.0, 0.92, 0.34), Color(0.08, 0.12, 0.18), 75.0)

	# 2. Two Industrial Cargo Handcarts / Flatbeds inside X[-109.2..-88.5], Z[-38.8..-33.5] (0 extra DC frames!)
	var flatbeds: Array[Array] = [
		[Vector3(-91.2, py, -36.8),  0.14],
		[Vector3(-102.6, py, -36.2), -0.18],
	]
	for fb in flatbeds:
		var fpos: Vector3 = fb[0]
		var fyaw: float = float(fb[1])
		var cart := Node3D.new()
		cart.position = fpos
		cart.rotation.y = fyaw
		add_child(cart)
		WorldBuilderUtils.add_box(cart, Vector3(0.0, 0.28, 0.0), Vector3(1.90, 0.10, 1.04), m_steel, true, false)
		WorldBuilderUtils.add_box(cart, Vector3(0.0, 0.35, 0.0), Vector3(1.82, 0.04, 0.96), m_wood, false, false)
		WorldBuilderUtils.add_box(cart, Vector3(-0.92, 0.78, -0.44), Vector3(0.06, 0.92, 0.06), m_yellow, false, false)
		WorldBuilderUtils.add_box(cart, Vector3(-0.92, 0.78,  0.44), Vector3(0.06, 0.92, 0.06), m_yellow, false, false)
		WorldBuilderUtils.add_box(cart, Vector3(-0.92, 1.22,  0.00), Vector3(0.06, 0.06, 0.94), m_yellow, false, false)
		WorldBuilderUtils.add_box(cart, Vector3(-0.92, 0.86,  0.00), Vector3(0.05, 0.05, 0.88), m_stainless, false, false)
		for wx: float in [-0.68, 0.68]:
			for wz: float in [-0.42, 0.42]:
				var wh := WorldBuilderUtils.add_cylinder(cart, Vector3(wx, 0.12, wz), 0.12, 0.12, 0.08, m_rubber, false, false, 8)
				wh.rotation.x = PI * 0.5

	# 3. Strapped Cargo Crate Staging Pallets + Flatbed Cargo Loads (batched into 1 single vertex-colored ArrayMesh -> 1 DC!)
	# Wooden duckboard bases (batched at 0 DC) + solid colliders
	WorldBuilderUtils.add_box(self, Vector3(-106.8, py + 0.08, -36.8), Vector3(2.40, 0.16, 1.75), m_wood, true, false)
	WorldBuilderUtils.add_box(self, Vector3( -96.2, py + 0.08, -36.6), Vector3(2.20, 0.16, 1.55), m_wood, true, false)
	# Invisible crate stack colliders matching the stacked crate heights
	for col_spec: Array in [
		[Vector3(-106.8, py + 0.72, -36.8), Vector3(2.35, 1.28, 1.65)],
		[Vector3( -96.2, py + 0.68, -36.6), Vector3(2.10, 1.20, 1.45)],
	]:
		var cb := StaticBody3D.new()
		cb.collision_layer = 1
		cb.collision_mask = 0
		cb.position = col_spec[0] as Vector3
		var ccs := CollisionShape3D.new()
		var cbx := BoxShape3D.new()
		cbx.size = col_spec[1] as Vector3
		ccs.shape = cbx
		cb.add_child(ccs)
		add_child(cb)

	var st_cargo := SurfaceTool.new()
	st_cargo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_timber := Color(0.72, 0.56, 0.34)
	var c_olive := Color(0.28, 0.38, 0.24)
	var c_tarp := Color(0.18, 0.42, 0.58)
	var c_ochre := Color(0.78, 0.60, 0.24)
	var c_strap := Color(0.15, 0.16, 0.18)

	var crate_items: Array[Array] = [
		# West cargo staging stack (-106.8, py, -36.8)
		[Vector3(-107.40, py + 0.54, -37.10), Vector3(0.96, 0.76, 0.86),  0.04, c_timber],
		[Vector3(-106.25, py + 0.50, -37.05), Vector3(0.92, 0.68, 0.82), -0.05, c_olive],
		[Vector3(-107.30, py + 0.46, -36.28), Vector3(0.84, 0.60, 0.66),  0.06, c_tarp],
		[Vector3(-106.30, py + 0.48, -36.32), Vector3(0.80, 0.64, 0.64), -0.04, c_timber],
		[Vector3(-106.85, py + 1.14, -37.05), Vector3(0.98, 0.48, 0.76),  0.08, c_olive],
		# Mid cargo staging stack (-96.2, py, -36.6)
		[Vector3( -96.72, py + 0.52, -36.82), Vector3(0.94, 0.72, 0.84), -0.04, c_timber],
		[Vector3( -95.68, py + 0.50, -36.74), Vector3(0.88, 0.68, 0.80),  0.05, c_tarp],
		[Vector3( -96.24, py + 1.08, -36.76), Vector3(0.82, 0.44, 0.68), -0.06, c_ochre],
		[Vector3( -96.10, py + 0.42, -36.02), Vector3(0.76, 0.52, 0.54),  0.04, c_olive],
		# Cargo loads resting cleanly on the 2 flatbed handcarts
		[Vector3( -90.96, py + 0.68, -36.78), Vector3(0.86, 0.62, 0.78),  0.14, c_timber],
		[Vector3( -91.68, py + 0.62, -36.88), Vector3(0.54, 0.50, 0.72),  0.14, c_olive],
		[Vector3(-102.32, py + 0.66, -36.24), Vector3(0.82, 0.58, 0.76), -0.18, c_tarp],
		[Vector3(-103.05, py + 0.60, -36.12), Vector3(0.52, 0.46, 0.68), -0.18, c_ochre],
	]
	var cargo_origin := Vector3(-99.0, py, -36.6)
	for ci in crate_items:
		var cp: Vector3 = (ci[0] as Vector3) - cargo_origin
		var csz: Vector3 = ci[1]
		var cyaw: float = float(ci[2])
		var ccol: Color = ci[3]
		var cxf := Transform3D(Basis(Vector3.UP, cyaw), cp)
		_st_box_xf(st_cargo, cxf, csz, ccol)
		_st_box_xf(st_cargo, cxf, Vector3(csz.x + 0.025, 0.045, csz.z + 0.025), c_strap)
		_st_box_xf(st_cargo, cxf, Vector3(0.045, csz.y + 0.025, csz.z + 0.025), c_strap)

	var cargo_mat := StandardMaterial3D.new()
	cargo_mat.vertex_color_use_as_albedo = true
	cargo_mat.albedo_color = Color.WHITE
	cargo_mat.roughness = 0.85
	cargo_mat.metallic = 0.0
	cargo_mat.metallic_specular = 0.18
	_custom_mats["west_cargo_vc"] = cargo_mat
	var cargo_mesh := st_cargo.commit()
	cargo_mesh.surface_set_material(0, cargo_mat)
	var cargo_mi := MeshInstance3D.new()
	cargo_mi.name = "WestCargoPropsMesh"
	cargo_mi.position = cargo_origin
	cargo_mi.mesh = cargo_mesh
	cargo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cargo_mi.visibility_range_end = 115.0
	cargo_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	cargo_mi.set_meta("no_batch", true)
	add_child(cargo_mi)

	# 4. Industrial Safety Guard Bollards (0 extra DC) & Reflective Safety Cones (1 MM DC <100m!)
	for bpos: Vector3 in [
		Vector3(-93.2, py, -42.0),
		Vector3(-89.8, py, -42.0),
		Vector3(-89.2, py, -38.4),
		Vector3(-108.6, py, -38.4),
		Vector3(-108.6, py, -34.4),
		Vector3(-89.2, py, -34.4),
	]:
		WorldBuilderUtils.add_cylinder(self, bpos + Vector3(0.0, 0.44, 0.0), 0.085, 0.095, 0.88, m_yellow, true, false, 8)
		WorldBuilderUtils.add_cylinder(self, bpos + Vector3(0.0, 0.74, 0.0), 0.092, 0.092, 0.14, m_rubber, false, false, 8)
		WorldBuilderUtils.add_cylinder(self, bpos + Vector3(0.0, 0.90, 0.0), 0.085, 0.085, 0.05, m_gold, false, false, 8)

	var cone_pts: Array[Vector3] = [
		Vector3(-108.4, py, -36.4),
		Vector3(-104.8, py, -38.5),
		Vector3(-100.4, py, -38.5),
		Vector3( -94.2, py, -38.5),
		Vector3( -89.4, py, -36.5),
		Vector3(-105.0, py, -34.3),
		Vector3(-100.8, py, -34.3),
		Vector3( -95.2, py, -34.3),
		Vector3( -90.4, py, -34.3),
		Vector3( -87.4, py, -38.2),
		Vector3( -87.4, py, -35.4),
	]
	var cone_xf: Array[Transform3D] = []
	for cp: Vector3 in cone_pts:
		cone_xf.append(Transform3D(Basis.IDENTITY, cp))
	var cones_mm := WorldBuilderUtils.create_multimesh(self, "PortCargoSafetyConesMM", _build_safety_cone_mesh(), cone_xf, false, 100.0)
	cones_mm.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED


# ==============================================================================
# 5. PROMENADE TROPICAL FLOWERS, WAVING VIETNAM FLAGS & CRIMSON-GOLD PENNANTS
#    3 Shared MultiMeshInstance3D Draw Calls TOTAL (1 Flora + 1 Flags + 1 Pennants)!
# ==============================================================================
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


static func _st_add_ellipsoid(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color, lon_segs: int = 7, lat_segs: int = 4) -> void:
	for li in range(lat_segs):
		var th0 := lerpf(-PI * 0.5, PI * 0.5, float(li) / float(lat_segs))
		var th1 := lerpf(-PI * 0.5, PI * 0.5, float(li + 1) / float(lat_segs))
		var c0 := cos(th0); var s0 := sin(th0)
		var c1 := cos(th1); var s1 := sin(th1)
		for si in range(lon_segs):
			var ph0 := (float(si) / float(lon_segs)) * TAU
			var ph1 := (float(si + 1) / float(lon_segs)) * TAU
			var p00 := center + Vector3(c0 * cos(ph0) * radii.x, s0 * radii.y, c0 * sin(ph0) * radii.z)
			var p10 := center + Vector3(c0 * cos(ph1) * radii.x, s0 * radii.y, c0 * sin(ph1) * radii.z)
			var p01 := center + Vector3(c1 * cos(ph0) * radii.x, s1 * radii.y, c1 * sin(ph0) * radii.z)
			var p11 := center + Vector3(c1 * cos(ph1) * radii.x, s1 * radii.y, c1 * sin(ph1) * radii.z)
			if li > 0 and li < lat_segs - 1:
				_st_quad_cw(st, p10, p11, p01, p00, col)
			elif li == 0:
				var n := (p01 - p10).cross(p11 - p10).normalized()
				st.set_color(col); st.set_normal(n); st.add_vertex(p10)
				st.set_color(col); st.set_normal(n); st.add_vertex(p11)
				st.set_color(col); st.set_normal(n); st.add_vertex(p01)
			else:
				var n := (p00 - p10).cross(p11 - p10).normalized()
				st.set_color(col); st.set_normal(n); st.add_vertex(p10)
				st.set_color(col); st.set_normal(n); st.add_vertex(p11)
				st.set_color(col); st.set_normal(n); st.add_vertex(p00)


func _build_floral_cluster_mesh() -> ArrayMesh:
	# Lush trimmed coastal shrub + cascading Bougainvillea & Frangipani flower blossoms (Wave-1 matte PBR!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_leaf_a := Color(0.14, 0.42, 0.17)
	var c_leaf_b := Color(0.22, 0.52, 0.21)
	var c_boug_m := Color(0.88, 0.16, 0.48)
	var c_boug_p := Color(0.94, 0.42, 0.66)
	var c_frang  := Color(0.96, 0.93, 0.78)
	var c_gold_c := Color(0.96, 0.78, 0.20)

	# Dense trimmed shrub lobes along Z (fits inside 2.2m planter boxes & wider beds cleanly)
	_st_add_ellipsoid(st, Vector3(0.0, 0.26, -0.58), Vector3(0.26, 0.22, 0.36), c_leaf_a)
	_st_add_ellipsoid(st, Vector3(0.0, 0.30,  0.00), Vector3(0.28, 0.25, 0.40), c_leaf_b)
	_st_add_ellipsoid(st, Vector3(0.0, 0.26,  0.58), Vector3(0.26, 0.22, 0.36), c_leaf_a)
	_st_add_ellipsoid(st, Vector3( 0.08, 0.38, -0.26), Vector3(0.20, 0.18, 0.26), c_leaf_b)
	_st_add_ellipsoid(st, Vector3(-0.08, 0.38,  0.28), Vector3(0.20, 0.18, 0.26), c_leaf_a)

	# Colorful bougainvillea & frangipani flower tufts crowning the hedge
	var blossoms: Array[Array] = [
		[Vector3( 0.04, 0.54, -0.62), 0.11, c_boug_m],
		[Vector3(-0.10, 0.48, -0.34), 0.10, c_frang],
		[Vector3( 0.12, 0.52, -0.10), 0.12, c_boug_p],
		[Vector3(-0.06, 0.58,  0.08), 0.12, c_boug_m],
		[Vector3( 0.14, 0.48,  0.34), 0.10, c_gold_c],
		[Vector3(-0.08, 0.52,  0.60), 0.11, c_boug_p],
		[Vector3( 0.06, 0.46,  0.78), 0.09, c_frang],
		[Vector3(-0.12, 0.44, -0.78), 0.09, c_boug_m],
		[Vector3( 0.18, 0.36,  0.02), 0.09, c_frang],
		[Vector3(-0.18, 0.36, -0.04), 0.09, c_boug_p],
	]
	for bl in blossoms:
		var bp: Vector3 = bl[0]
		var r: float = float(bl[1])
		var bc: Color = bl[2]
		_st_add_ellipsoid(st, bp, Vector3(r * 1.12, r * 0.85, r * 1.12), bc, 6, 3)

	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.84
	mat.metallic = 0.0
	mat.metallic_specular = 0.16
	mesh.surface_set_material(0, mat)
	return mesh


func _build_cloth_mesh(width: float, height: float, mat: Material, cols: int = 12, rows: int = 8) -> ArrayMesh:
	# Hoist strictly anchored at local x = 0.0 (UV.x = 0.0) -> fly extends to local x = +width (UV.x = 1.0)!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_h := height * 0.5
	var dim_uv2 := Vector2(width, height)

	for iy in range(rows):
		var v0 := float(iy) / float(rows)
		var v1 := float(iy + 1) / float(rows)
		var y0 := lerpf(half_h, -half_h, v0)
		var y1 := lerpf(half_h, -half_h, v1)
		for ix in range(cols):
			var u0 := float(ix) / float(cols)
			var u1 := float(ix + 1) / float(cols)
			var x0 := u0 * width
			var x1 := u1 * width

			var p00 := Vector3(x0, y0, 0.0)
			var p10 := Vector3(x1, y0, 0.0)
			var p01 := Vector3(x0, y1, 0.0)
			var p11 := Vector3(x1, y1, 0.0)

			st.set_normal(Vector3(0.0, 0.0, 1.0)); st.set_uv(Vector2(u0, v0)); st.set_uv2(dim_uv2); st.add_vertex(p00)
			st.set_normal(Vector3(0.0, 0.0, 1.0)); st.set_uv(Vector2(u1, v0)); st.set_uv2(dim_uv2); st.add_vertex(p10)
			st.set_normal(Vector3(0.0, 0.0, 1.0)); st.set_uv(Vector2(u1, v1)); st.set_uv2(dim_uv2); st.add_vertex(p11)

			st.set_normal(Vector3(0.0, 0.0, 1.0)); st.set_uv(Vector2(u0, v0)); st.set_uv2(dim_uv2); st.add_vertex(p00)
			st.set_normal(Vector3(0.0, 0.0, 1.0)); st.set_uv(Vector2(u1, v1)); st.set_uv2(dim_uv2); st.add_vertex(p11)
			st.set_normal(Vector3(0.0, 0.0, 1.0)); st.set_uv(Vector2(u0, v1)); st.set_uv2(dim_uv2); st.add_vertex(p01)

	var mesh := st.commit()
	if mat != null:
		mesh.surface_set_material(0, mat)
	return mesh


func _generate_welcome_pennant_texture() -> ImageTexture:
	# Ceremonial Crimson-Gold Vietnamese Welcome Vertical Pennant Banner (128x384, matte rich fabric!)
	var w := 128
	var h := 384
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c_crim := Color(0.76, 0.11, 0.10)
	var c_crim_dk := Color(0.62, 0.08, 0.08)
	var c_gold := Color(0.98, 0.84, 0.22)
	var c_gold_hi := Color(1.00, 0.92, 0.45)

	for y in range(h):
		var vy := float(y) / float(h)
		for x in range(w):
			var ux := float(x) / float(w)
			var col := c_crim.lerp(c_crim_dk, absf(ux - 0.5) * 0.55)
			# Crisp double golden vertical border trim & top/bottom ceremonial bands
			var near_edge := (x < 7 or x >= w - 7 or y < 10 or y >= h - 10)
			var inner_line := (x == 12 or x == 13 or x == w - 13 or x == w - 14 or y == 18 or y == h - 19)
			if near_edge:
				col = c_gold
			elif inner_line:
				col = c_gold_hi
			# Ceremonial golden chevron / coastal wave divider bands
			elif (y >= 116 and y <= 122) or (y >= 262 and y <= 268):
				col = c_gold
			# Stylized vertical calligraphy gold emblem blocks in center panel (y in 136..248)
			elif y >= 140 and y <= 244 and x >= 38 and x <= 90:
				var slot := (y - 140) % 26
				if slot >= 6 and slot <= 17:
					var dx := absf(float(x - 64))
					if dx <= 16.0 and (slot <= 10 or dx <= 7.0):
						col = c_gold
			# Stylized golden ocean waves along lower panel (y in 284..352)
			elif vy >= 0.75 and vy <= 0.91 and x >= 18 and x <= w - 18:
				var w1 := sin(ux * TAU * 2.5) * 6.0
				var dy1 := absf(float(y) - (306.0 + w1))
				var dy2 := absf(float(y) - (328.0 - w1))
				if dy1 < 3.2 or dy2 < 3.2:
					col = c_gold_hi
			img.set_pixel(x, y, col)

	# Crisp 5-pointed Golden Star Emblem in upper medallion (center 64, 66, radius 28)
	var scx := 64.0
	var scy := 66.0
	var r_out := 27.0
	var r_in := 10.8
	for y in range(36, 98):
		for x in range(34, 96):
			var dx := float(x) - scx
			var dy := float(y) - scy
			var r := sqrt(dx * dx + dy * dy)
			if r <= r_out:
				var ang := fposmod(atan2(dy, dx) + PI * 0.5, TAU)
				var sector := fmod(ang, TAU / 5.0)
				var half_sec := PI / 5.0
				var frac := absf(sector - half_sec) / half_sec
				var edge_r := (r_out * r_in) / (r_in * frac + r_out * (1.0 - frac))
				if r <= edge_r:
					img.set_pixel(x, y, c_gold_hi)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_promenade_flora_and_flags() -> void:
	var py := OceanPhysics.ISLAND_PIER_Y
	var walk_y := OceanPhysics.ISLAND_PLAZA_Y + 0.08
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# 1. Shared MultiMeshInstance3D: Tropical Bougainvillea & Frangipani Planter Clusters (1 DC!)
	var floral_xf: Array[Transform3D] = []
	var floral_cols := PackedColorArray()
	var tints: Array[Color] = [
		Color(1.00, 0.96, 1.00), # Vibrant Magenta Bougainvillea
		Color(1.00, 0.94, 0.88), # Warm Coral-Pink & Frangipani
		Color(0.95, 0.98, 1.00), # Lush Emerald & Rose
		Color(1.00, 1.00, 0.92), # Sunlit Ivory Frangipani
	]
	var fi := 0
	for side_sign: float in [-1.0, 1.0]:
		var box_x := -24.0 + side_sign * 6.46
		for pz: float in [-102.2, -95.2, -88.2, -81.2, -74.2, -67.2, -60.2]:
			var yaw := 0.0 if side_sign > 0.0 else PI
			floral_xf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(0.92, 0.95, 1.02)), Vector3(box_x, walk_y + 0.36, pz)))
			floral_cols.append(tints[fi % tints.size()])
			fi += 1

	# Arrival Plaza, North Drop-off Apron (4 beds) & East Nook (4 beds) floral clusters — all share 1 MultiMesh DC!
	var plaza_floral_specs: Array[Array] = [
		[Vector3(-66.6, py + 0.40, -36.6), 0.0, Vector3(1.45, 1.12, 1.08)],
		[Vector3(-45.4, py + 0.40, -36.6), PI,  Vector3(1.45, 1.12, 1.08)],
		[Vector3(-36.6, py + 0.40, -43.4), 0.0, Vector3(1.25, 1.05, 1.12)],
		[Vector3(-28.4, py + 0.40, -43.4), PI,  Vector3(1.25, 1.05, 1.12)],
		[Vector3(-71.8, py + 0.40, -53.2), PI * 0.5, Vector3(1.35, 1.10, 1.12)],
		[Vector3(-40.2, py + 0.40, -53.2), PI * 0.5, Vector3(1.35, 1.10, 1.12)],
		# 4 North Drop-off Apron flowering planters (Z = -54.8, long axis along world X -> rotated PI/2)
		[Vector3(-67.2, py + 0.40, -54.8), PI * 0.5, Vector3(0.92, 1.02, 1.15)],
		[Vector3(-63.2, py + 0.40, -54.8), PI * 0.5, Vector3(0.92, 1.02, 1.15)],
		[Vector3(-48.8, py + 0.40, -54.8), PI * 0.5, Vector3(0.92, 1.02, 1.15)],
		[Vector3(-44.8, py + 0.40, -54.8), PI * 0.5, Vector3(0.92, 1.02, 1.15)],
		# 4 East & SE shaded bench nook flanking square planters
		[Vector3(-18.30, py + 0.38, -39.65), 0.0,      Vector3(0.76, 0.92, 0.42)],
		[Vector3(-18.30, py + 0.38, -36.95), PI,       Vector3(0.76, 0.92, 0.42)],
		[Vector3(-22.55, py + 0.38, -33.60), PI * 0.5, Vector3(0.76, 0.92, 0.42)],
		[Vector3(-19.85, py + 0.38, -33.60), -PI * 0.5, Vector3(0.76, 0.92, 0.42)],
	]
	for pf in plaza_floral_specs:
		var pp: Vector3 = pf[0]
		var pyaw: float = float(pf[1])
		var psc: Vector3 = pf[2]
		floral_xf.append(Transform3D(Basis(Vector3.UP, pyaw).scaled(psc), pp))
		floral_cols.append(tints[fi % tints.size()])
		fi += 1

	# Centered on cluster centroid (-44.6, 2.85, -69.4) without double-offsetting WBU.create_multimesh(auto_center=true)!
	var floral_mm := WorldBuilderUtils.create_multimesh(self, "PortFloralPlantersMM", _build_floral_cluster_mesh(), floral_xf, false, 155.0, floral_cols)
	if floral_mm.position.length_squared() < 0.01 and floral_mm.multimesh != null:
		var fallback_c := Vector3(-44.6, py, -69.4)
		floral_mm.position = fallback_c
		var fmm := floral_mm.multimesh
		for k in range(fmm.instance_count):
			var tx := fmm.get_instance_transform(k)
			fmm.set_instance_transform(k, Transform3D(tx.basis, tx.origin - fallback_c))
		floral_mm.custom_aabb = fmm.get_aabb().grow(1.5)
	floral_mm.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

	# 2. Waving Vietnam National Flags & Crimson-Gold Vertical Welcome Pennants (2 Shared DCs!)
	#    Causeway poles at z = -100, -86, -72, -58 (both sides -> strictly clear of lamps at z=-92 & z=-68!)
	#    + 4 Passenger Terminal Arrival Plaza front poles (all clear of gangway x=-61, buoys & door!)
	var pole_specs: Array[Array] = []
	for pz: float in [-100.0, -86.0, -72.0, -58.0]:
		pole_specs.append([Vector3(-30.72, walk_y, pz), 1.0,  true])  # West promenade (pennant faces inward +X)
		pole_specs.append([Vector3(-17.28, walk_y, pz), -1.0, true])  # East promenade (pennant faces inward -X)
	# Passenger Terminal & Arrival Plaza front ceremonial flagpoles
	pole_specs.append([Vector3(-67.2, py, -35.2),  1.0, true])
	pole_specs.append([Vector3(-44.8, py, -35.2), -1.0, true])
	pole_specs.append([Vector3(-35.6, py, -34.4),  1.0, false])
	pole_specs.append([Vector3(-26.4, py, -34.4), -1.0, false])

	var flag_xforms: Array[Transform3D] = []
	var pennant_xforms: Array[Transform3D] = []
	var flag_basis := Basis(Vector3.UP, -0.35) # Gently streaming East-Southeast in coastal sea breeze

	for ps in pole_specs:
		var base_p: Vector3 = ps[0]
		var inward_x: float = float(ps[1])
		var has_pennant: bool = bool(ps[2])

		# Tapered white ceremonial flagpole + golden ball finial (folds into IslandMergedMajorBatches = 0 DC!)
		WorldBuilderUtils.add_box(self, base_p + Vector3(0.0, 0.14, 0.0), Vector3(0.32, 0.28, 0.32), m_white, false, false)
		WorldBuilderUtils.add_cylinder(self, base_p + Vector3(0.0, 3.12, 0.0), 0.042, 0.068, 6.24, m_white, false, false, 8)
		WorldBuilderUtils.add_cylinder(self, base_p + Vector3(0.0, 6.32, 0.0), 0.085, 0.085, 0.16, m_gold, false, false, 8)

		# Vietnam National Flag (1.56m x 1.04m) hoisted right below finial
		flag_xforms.append(Transform3D(flag_basis, base_p + Vector3(0.0, 5.62, 0.0)))

		# Crimson-Gold Welcome Vertical Pennant Banner (0.62m x 2.04m) mounted on golden crossbar bracket
		if has_pennant:
			var arm_off_x := inward_x * 0.38
			WorldBuilderUtils.add_box(self, base_p + Vector3(arm_off_x, 4.44, 0.0), Vector3(0.76, 0.045, 0.045), m_gold, false, false)
			WorldBuilderUtils.add_box(self, base_p + Vector3(inward_x * 0.78, 4.44, 0.0), Vector3(0.08, 0.08, 0.08), m_gold, false, false)
			var pen_yaw := 0.0 if inward_x > 0.0 else PI
			pennant_xforms.append(Transform3D(Basis(Vector3.UP, pen_yaw), base_p + Vector3(inward_x * 0.08, 3.38, 0.0)))

	# 1 DC: Shared waving Vietnam National Flags (reusing WorldBuilderUtils's live flag_wind.gdshader!)
	var vn_flag_mat: Material = WorldBuilderUtils._get_flag_shader_mat()
	if vn_flag_mat == null:
		vn_flag_mat = WorldBuilderUtils.make_decal_mat("vn_flag.png", false, true, 0.72)
	var flag_mesh := _build_cloth_mesh(1.56, 1.04, vn_flag_mat, 12, 8)
	var flags_mm := WorldBuilderUtils.create_multimesh(self, "PortVietnamFlagsMM", flag_mesh, flag_xforms, false, 360.0)
	flags_mm.extra_cull_margin = 1.6
	_flags_mm = flags_mm
	_flag_mm_origins.clear()
	if flags_mm.multimesh != null:
		var fmm_init := flags_mm.multimesh
		for fk in range(fmm_init.instance_count):
			_flag_mm_origins.append(fmm_init.get_instance_transform(fk).origin)

	# 1 DC: Shared waving Crimson-Gold Welcome Vertical Pennants (using flag_wind.gdshader!)
	var flag_sh := load("res://shaders/flag_wind.gdshader") as Shader
	var pen_mat: Material = null
	if flag_sh != null:
		_pennant_shader_mat = ShaderMaterial.new()
		_pennant_shader_mat.shader = flag_sh
		_pennant_shader_mat.set_shader_parameter("u_flag_tex", _generate_welcome_pennant_texture())
		_pennant_shader_mat.set_shader_parameter("u_wind_strength", 0.55)
		_pennant_shader_mat.set_shader_parameter("u_wind_dir", GameState.wind_dir_xz)
		_pennant_shader_mat.set_shader_parameter("u_flag_phase", OceanPhysics.flag_phase)
		pen_mat = _pennant_shader_mat
	else:
		pen_mat = WorldBuilderUtils.get_mat("red_crimson")
	var pennant_mesh := _build_cloth_mesh(0.62, 2.04, pen_mat, 8, 12)
	var pennants_mm := WorldBuilderUtils.create_multimesh(self, "PortWelcomePennantsMM", pennant_mesh, pennant_xforms, false, 280.0)
	pennants_mm.extra_cull_margin = 1.2
