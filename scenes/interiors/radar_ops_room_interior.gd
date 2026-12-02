extends Node3D
class_name RadarOpsRoomInterior

## High-Tech Octagonal Tactical CIC Radar Chamber ("Phòng Điều Hành Trạm Radar" — building_id: "radar_ops")
## Diameter ~13m x height 3.9m with dark naval slate walls, glowing cyan accent strips, LightmapGI + 3 non-shadow OmniLight3D,
## 3 Live Animated PPI Radar SubViewport Consoles (384x384 throttled ~10 Hz, owned internally for zero leak),
## Central Plotting Station with interactive Long-Range Radar Scan pulse animation ("radar_long_scan" -> modal="radar_scan"),
## 3 operator ActivitySlots ("radar_console_1..3") & Exit Door ("exit_to_island").

const APOTHEM: float = 6.50 # Octagon flat-to-flat diameter = 13.0m
const ROOM_H: float = 3.90
const SCREEN_REDRAW_INTERVAL: float = 0.10 # ~10 Hz Metal mobile throttle

var _building_id: String = "radar_ops"
var _building_name: String = "Phòng Điều Hành Trạm Radar"
var _spawn_point: Marker3D = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _ppi_canvases: Array[Control] = []
var _pulse_ring_mat: StandardMaterial3D = null
var _scan_pulse_timer: float = 0.0
var _sweep_t: float = 0.0
var _redraw_accum: float = 0.0

var _m_floor_cic: StandardMaterial3D = null
var _m_wall_slate: StandardMaterial3D = null
var _m_rib_steel: StandardMaterial3D = null
var _m_ceiling_dark: StandardMaterial3D = null
var _m_console_body: StandardMaterial3D = null
var _m_cyan_glow: StandardMaterial3D = null
var _m_emerald_glow: StandardMaterial3D = null
var _m_table_chart: StandardMaterial3D = null
var _m_chair: StandardMaterial3D = null


class PPIRadarCanvas extends Control:
	var mode_index: int = 0 # 0 = Surface 360, 1 = Air Long-Range, 2 = Coastal/Subsurface
	var sweep_rad: float = 0.0
	var scan_boost: float = 0.0 # 0..1 active pulse during long-range radar scan
	var sub_pos: Vector2 = Vector2(68.0, 18.0)
	var aux_pos: Vector2 = Vector2(106.0, -16.5)
	var clock_str: String = "06:45"

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var sz := size
		var cx := sz.x * 0.5
		var cy := sz.y * 0.52
		var center := Vector2(cx, cy)
		var max_r := minf(sz.x, sz.y) * 0.40

		# Background phosphor tint per console mode
		var bg_col := Color(0.01, 0.06, 0.04)
		var primary := Color(0.14, 0.98, 0.48)
		var ring_col := Color(0.08, 0.45, 0.24, 0.65)
		var title := "PPI-1: MAT BIEN 360 DEG"
		if mode_index == 1:
			bg_col = Color(0.01, 0.05, 0.09)
			primary = Color(0.16, 0.90, 1.0)
			ring_col = Color(0.08, 0.42, 0.56, 0.65)
			title = "PPI-2: PHONG KHONG TAM XA"
		elif mode_index == 2:
			bg_col = Color(0.02, 0.06, 0.08)
			primary = Color(0.24, 0.96, 0.78)
			ring_col = Color(0.10, 0.44, 0.42, 0.65)
			title = "PPI-3: THUY AM & HAI LUU"

		draw_rect(Rect2(Vector2.ZERO, sz), bg_col)

		# Concentric PPI range rings & crosshairs
		for ri in range(1, 5):
			var rr := max_r * (float(ri) / 4.0)
			draw_arc(center, rr, 0.0, TAU, 48, ring_col, 1.4)
		for deg_i in range(0, 12):
			var a := (float(deg_i) / 12.0) * TAU
			draw_line(center, center + Vector2(cos(a), sin(a)) * max_r, Color(ring_col.r, ring_col.g, ring_col.b, 0.35), 1.0)

		# Phosphor rotating sweep trail
		var trail_steps := 10
		for ti in range(trail_steps):
			var frac := 1.0 - float(ti) / float(trail_steps)
			var a := sweep_rad - float(ti) * 0.065
			var col := Color(primary.r, primary.g, primary.b, frac * (0.28 + scan_boost * 0.30))
			draw_line(center, center + Vector2(cos(a), sin(a)) * max_r, col, 3.2)
		draw_line(center, center + Vector2(cos(sweep_rad), sin(sweep_rad)) * max_r, primary.lightened(0.35), 2.2)

		# Long-Range Scan Expanding Pulse Ring when activated!
		if scan_boost > 0.02:
			var pr := fmod(1.0 - scan_boost, 0.35) / 0.35
			var pulse_r := max_r * clampf(pr, 0.05, 1.0)
			draw_arc(center, pulse_r, 0.0, TAU, 48, Color(0.65, 1.0, 0.96, scan_boost * 0.95), 3.5)

		# Central Dao Truong Sa Lon echo
		draw_circle(center, 6.0, Color(0.35, 1.0, 0.60, 0.85))
		draw_arc(center, 11.0, 0.0, TAU, 16, primary, 1.2)

		# Live Blips: SSN-189, CQ-01, DK1/15, plus patrol/offshore tracks
		var ssn_ofs := Vector2(sub_pos.x, sub_pos.y + 240.0) * 0.14
		var cq_ofs := Vector2(aux_pos.x, aux_pos.y + 240.0) * 0.14
		var blips: Array[Array] = [
			[ssn_ofs, "SSN189", Color(0.25, 0.96, 1.0)],
			[cq_ofs, "CQ-01", Color(0.35, 1.0, 0.55)],
			[Vector2(max_r * 0.68, max_r * 0.56), "DK1/15", Color(1.0, 0.80, 0.22)],
			[Vector2(cos(sweep_rad * 0.25 + 1.2) * max_r * 0.52, sin(sweep_rad * 0.25 + 1.2) * max_r * 0.52), "HQ-377", primary],
			[Vector2(-max_r * 0.48, -max_r * 0.36), "TRK-04", Color(1.0, 0.42, 0.32) if mode_index == 1 else primary],
		]
		for b in blips:
			var ofs: Vector2 = b[0]
			if ofs.length() > max_r * 0.90:
				ofs = ofs.normalized() * (max_r * 0.90)
			var bp := center + ofs
			var bcol: Color = b[2]
			draw_circle(bp, 4.2, bcol)
			draw_arc(bp, 7.5, 0.0, TAU, 12, Color(bcol.r, bcol.g, bcol.b, 0.65), 1.1)
			draw_string(font, bp + Vector2(8, 4), str(b[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, bcol)

		# Header & Footer telemetry
		draw_rect(Rect2(0, 0, sz.x, 30), Color(0.02, 0.10, 0.14, 0.92))
		draw_string(font, Vector2(10, 20), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, primary)
		draw_string(font, Vector2(sz.x - 62, 20), clock_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.84, 0.96, 1.0))
		draw_rect(Rect2(0, sz.y - 24, sz.x, 24), Color(0.02, 0.09, 0.12, 0.92))
		var footer := "QUET TAM XA: KICH HOAT!" if scan_boost > 0.05 else "TRUC BAN 24/7 · PHAM VI 350 KM · 5 MUC TIEU"
		draw_string(font, Vector2(10, sz.y - 7), footer, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.75, 0.96, 0.90))
		draw_rect(Rect2(2, 2, sz.x - 4, sz.y - 4), primary, false, 2.5)


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_lighting_and_environment()
	_build_octagonal_cic_shell()
	_build_spawn_and_exit()
	_build_central_plotting_station()
	_build_three_ppi_radar_consoles()
	_build_cic_status_boards_and_racks()
	_update_ppi_screens()


func _process(delta: float) -> void:
	_sweep_t += delta
	if _scan_pulse_timer > 0.0:
		_scan_pulse_timer = maxf(0.0, _scan_pulse_timer - delta)
		if _pulse_ring_mat != null:
			var wave := 0.5 + 0.5 * sin(_sweep_t * 14.0)
			_pulse_ring_mat.emission_energy_multiplier = 2.6 + wave * 3.2
	elif _pulse_ring_mat != null:
		_pulse_ring_mat.emission_energy_multiplier = 1.45

	_redraw_accum += delta
	if _redraw_accum >= SCREEN_REDRAW_INTERVAL:
		_redraw_accum = 0.0
		_update_ppi_screens()


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 4.20))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func trigger_room_interact(action_id: String) -> Dictionary:
	match action_id:
		"exit_to_island":
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"radar_long_scan":
			_scan_pulse_timer = 3.5
			return {
				"toast": "Kích hoạt xung Quét Radar Tầm Xa 360° toàn quần đảo Trường Sa · Mọi mục tiêu đã khóa!",
				"modal": "radar_scan",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		_:
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _init_materials() -> void:
	_m_floor_cic = _make_mat(Color(0.14, 0.17, 0.22), 0.55, 0.15)
	_m_wall_slate = _make_mat(Color(0.16, 0.20, 0.26), 0.72, 0.18)
	_m_rib_steel = _make_mat(Color(0.24, 0.30, 0.38), 0.45, 0.42)
	_m_ceiling_dark = _make_mat(Color(0.12, 0.15, 0.20), 0.80)
	_m_console_body = _make_mat(Color(0.20, 0.25, 0.31), 0.48, 0.32)
	_m_chair = _make_mat(Color(0.13, 0.15, 0.18), 0.62)

	_m_cyan_glow = StandardMaterial3D.new()
	_m_cyan_glow.albedo_color = Color(0.20, 0.90, 1.0)
	_m_cyan_glow.emission_enabled = true
	_m_cyan_glow.emission = Color(0.16, 0.88, 1.0)
	_m_cyan_glow.emission_energy_multiplier = 2.0

	_m_emerald_glow = StandardMaterial3D.new()
	_m_emerald_glow.albedo_color = Color(0.18, 0.95, 0.52)
	_m_emerald_glow.emission_enabled = true
	_m_emerald_glow.emission = Color(0.15, 0.95, 0.48)
	_m_emerald_glow.emission_energy_multiplier = 1.8

	_m_table_chart = StandardMaterial3D.new()
	_m_table_chart.albedo_color = Color(0.08, 0.38, 0.48)
	_m_table_chart.roughness = 0.22
	_m_table_chart.emission_enabled = true
	_m_table_chart.emission = Color(0.10, 0.62, 0.74)
	_m_table_chart.emission_energy_multiplier = 0.95

	_pulse_ring_mat = StandardMaterial3D.new()
	_pulse_ring_mat.albedo_color = Color(0.26, 0.96, 1.0)
	_pulse_ring_mat.emission_enabled = true
	_pulse_ring_mat.emission = Color(0.22, 0.94, 1.0)
	_pulse_ring_mat.emission_energy_multiplier = 1.45


func _make_mat(col: Color, rough: float = 0.75, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _add_static_box(
	parent: Node3D,
	pos: Vector3,
	size: Vector3,
	mat: Material,
	with_collider: bool = true,
	node_name: String = ""
) -> Node3D:
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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


func _add_static_cyl(
	parent: Node3D,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	mat: Material,
	with_collider: bool = false,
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
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	add_child(m)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"marker": m,
		"transform": m.transform,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> Node3D:
	var anchor := Marker3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})
	return anchor


func _setup_lighting_and_environment() -> void:
	var lm := LightmapGI.new()
	lm.name = "LightmapGI"
	lm.interior = true
	lm.bounces = 2
	lm.quality = LightmapGI.BAKE_QUALITY_LOW
	lm.use_denoiser = true
	add_child(lm)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.08, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.44, 0.56)
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.name = "InteriorWorldEnvironment"
	we.environment = env
	add_child(we)

	# 3 Tactical CIC Non-Shadow OmniLight3D (BAKE_STATIC)
	var lights: Array[Array] = [
		[Vector3(0.0, 3.45, 0.35), Color(0.76, 0.94, 1.0), 1.45, 18.0],
		[Vector3(-3.0, 3.35, -2.4), Color(0.65, 0.96, 0.88), 1.10, 15.0],
		[Vector3( 3.0, 3.35, -2.4), Color(0.72, 0.92, 1.0), 1.10, 15.0],
	]
	for i in range(lights.size()):
		var l := OmniLight3D.new()
		l.name = "CICLight_%d" % (i + 1)
		l.position = lights[i][0]
		l.light_color = lights[i][1]
		l.light_energy = lights[i][2]
		l.omni_range = lights[i][3]
		l.shadow_enabled = false
		l.light_bake_mode = Light3D.BAKE_STATIC
		add_child(l)


func _build_octagonal_cic_shell() -> void:
	var shell := Node3D.new()
	shell.name = "OctagonalCICShell"
	add_child(shell)

	var wt := 0.40
	# Sealed Floor top strictly at Y = 0.0 (14.6m x 14.6m exceeds octagonal footprint cleanly)
	_add_static_box(shell, Vector3(0.0, -0.20, 0.0), Vector3(14.6, 0.40, 14.6), _m_floor_cic, true, "Floor")
	# Sealed Ceiling at Y = ROOM_H
	_add_static_box(shell, Vector3(0.0, ROOM_H + 0.18, 0.0), Vector3(14.6, 0.36, 14.6), _m_ceiling_dark, true, "Ceiling")

	# 8 Sealed Octagonal Walls (radius to wall inner face = APOTHEM = 6.50m, width 5.95m overlaps corners!)
	for si in range(8):
		var ang := (float(si) / 8.0) * TAU
		var wall_pivot := Node3D.new()
		wall_pivot.name = "OctWall_%d" % si
		wall_pivot.rotation.y = ang
		shell.add_child(wall_pivot)

		# Wall panel at local z = +(APOTHEM + wt*0.5)
		_add_static_box(wall_pivot, Vector3(0.0, ROOM_H * 0.5, APOTHEM + wt * 0.5), Vector3(6.00, ROOM_H, wt), _m_wall_slate, true)
		# Vertical steel corner rib
		_add_static_box(wall_pivot, Vector3(2.68, ROOM_H * 0.5, APOTHEM - 0.08), Vector3(0.28, ROOM_H, 0.24), _m_rib_steel, false)
		# Cool cyan upper & baseboard accent LED strips
		_add_static_box(wall_pivot, Vector3(0.0, 3.28, APOTHEM - 0.04), Vector3(5.30, 0.06, 0.06), _m_cyan_glow, false)
		_add_static_box(wall_pivot, Vector3(0.0, 0.10, APOTHEM - 0.04), Vector3(5.30, 0.05, 0.06), _m_cyan_glow, false)

	# Overhead Octagonal Illuminated Ceiling Halo Ring
	for ri in range(8):
		var ang := (float(ri) / 8.0) * TAU
		var rp := Node3D.new()
		rp.rotation.y = ang
		shell.add_child(rp)
		_add_static_box(rp, Vector3(0.0, ROOM_H - 0.06, 2.80), Vector3(2.35, 0.08, 0.22), _m_cyan_glow, false)
		_add_static_box(rp, Vector3(0.0, ROOM_H - 0.14, 4.40), Vector3(0.22, 0.22, 3.40), _m_rib_steel, false)


func _build_spawn_and_exit() -> void:
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 4.20)
	_spawn_point.rotation = Vector3.ZERO
	add_child(_spawn_point)

	# South Armored Radar Station Hatch Door ("exit_to_island") at (0.0, 0.0, +6.38)
	var door := Node3D.new()
	door.name = "ExitDoor"
	door.position = Vector3(0.0, 0.0, APOTHEM - 0.10)
	add_child(door)
	_add_static_box(door, Vector3(0.0, 1.24, 0.0), Vector3(1.86, 2.48, 0.16), _m_rib_steel, false)
	_add_static_box(door, Vector3(0.0, 1.18, -0.05), Vector3(1.56, 2.28, 0.08), _m_console_body, false)
	_add_static_box(door, Vector3(0.0, 2.56, -0.06), Vector3(0.68, 0.10, 0.08), _m_emerald_glow, false)
	_add_static_box(door, Vector3(-0.56, 1.12, -0.10), Vector3(0.08, 0.26, 0.08), WorldBuilderUtils.get_mat("stainless"), false)

	_register_interactable("exit_to_island", "[E] 🚪 Ra Ngoài Đảo", Vector3(0.0, 1.15, 5.75), 2.7)


func _build_central_plotting_station() -> void:
	# Central Illuminated Plotting Table & Long-Range Scan Trigger
	var plot := Node3D.new()
	plot.name = "CentralPlottingStation"
	plot.position = Vector3(0.0, 0.0, 0.35)
	add_child(plot)

	_add_static_cyl(plot, Vector3(0.0, 0.44, 0.0), 0.72, 0.92, 0.88, _m_console_body, true, 8)
	_add_static_cyl(plot, Vector3(0.0, 0.92, 0.0), 1.18, 1.12, 0.14, _m_rib_steel, true, 8)
	# Glowing backlit tactical plotting chart surface
	_add_static_cyl(plot, Vector3(0.0, 1.00, 0.0), 0.98, 0.98, 0.03, _m_table_chart, false, 16)
	# Animated pulse emitter ring that flashes bright during Long-Range Radar Scan!
	var ring_mi := MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.84
	ring_m.outer_radius = 0.94
	ring_m.rings = 16
	ring_m.ring_segments = 10
	ring_m.material = _pulse_ring_mat
	ring_mi.mesh = ring_m
	ring_mi.position = Vector3(0.0, 1.03, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plot.add_child(ring_mi)

	# Central holo-beacon spire on plotting table
	_add_static_cyl(plot, Vector3(0.0, 1.09, 0.0), 0.14, 0.22, 0.14, _m_rib_steel, false, 10)
	_add_static_cyl(plot, Vector3(0.0, 1.19, 0.0), 0.10, 0.10, 0.06, _pulse_ring_mat, false, 12)

	_register_interactable("radar_long_scan", "[E] 📡 Quét Radar Tầm Xa Toàn Quần Đảo", Vector3(0.0, 1.10, 0.35), 3.0)


func _build_three_ppi_radar_consoles() -> void:
	# 3 Angled Live PPI Radar SubViewport Consoles around the North CIC arc
	var defs: Array[Array] = [
		[0, Vector3(-3.35, 0.0, -2.55),  0.54, "radar_console_1", Vector3(-2.50, 0.0, -1.40)],
		[1, Vector3( 0.00, 0.0, -3.70),  0.00, "radar_console_2", Vector3( 0.00, 0.0, -2.35)],
		[2, Vector3( 3.35, 0.0, -2.55), -0.54, "radar_console_3", Vector3( 2.50, 0.0, -1.40)],
	]

	var m_keys := WorldBuilderUtils.get_mat("rubber_black")
	var m_btn_g := WorldBuilderUtils.get_mat("beacon_green")
	var m_btn_r := WorldBuilderUtils.get_mat("beacon_red")

	for d in defs:
		var mode_idx: int = d[0]
		var c_pos: Vector3 = d[1]
		var c_yaw: float = d[2]
		var slot_name: String = d[3]
		var slot_pos: Vector3 = d[4]

		# Owned compact SubViewport (384x384, disable_3d=true, UPDATE_ALWAYS, throttled ~10 Hz)
		var vp := SubViewport.new()
		vp.name = "PPIRadarViewport_%d" % (mode_idx + 1)
		vp.size = Vector2i(384, 384)
		vp.disable_3d = true
		vp.transparent_bg = false
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
		add_child(vp)

		var ppi := PPIRadarCanvas.new()
		ppi.mode_index = mode_idx
		ppi.size = Vector2(384.0, 384.0)
		vp.add_child(ppi)
		_ppi_canvases.append(ppi)

		var con := Node3D.new()
		con.name = "PPIRadarConsole_%d" % (mode_idx + 1)
		con.position = c_pos
		con.rotation.y = c_yaw
		add_child(con)

		# Ruggedized Naval Console Cabinet (local +Z faces inward toward center of room!)
		_add_static_box(con, Vector3(0.0, 0.42, 0.0), Vector3(2.25, 0.84, 1.05), _m_console_body, true)
		_add_static_box(con, Vector3(0.0, 0.87, 0.14), Vector3(2.30, 0.08, 0.72), _m_rib_steel, false)
		# Upper display hood housing
		_add_static_box(con, Vector3(0.0, 1.48, -0.22), Vector3(2.22, 1.18, 0.62), _m_console_body, true)
		_add_static_box(con, Vector3(0.0, 2.09, -0.18), Vector3(2.28, 0.08, 0.70), _m_cyan_glow, false)

		# Live Glowing PPI Radar Display Quad facing +Z inward toward operator
		var scr_mat := StandardMaterial3D.new()
		scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		scr_mat.albedo_texture = vp.get_texture()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.12, 1.02)
		qm.material = scr_mat
		var smi := MeshInstance3D.new()
		smi.mesh = qm
		smi.position = Vector3(0.0, 1.48, 0.11)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		con.add_child(smi)

		# Keyboard, trackball & illuminated status buttons on desk ledge
		_add_static_box(con, Vector3(-0.22, 0.93, 0.28), Vector3(0.86, 0.04, 0.28), m_keys, false)
		_add_static_cyl(con, Vector3(0.45, 0.94, 0.28), 0.06, 0.07, 0.05, WorldBuilderUtils.get_mat("white_paint"))
		_add_static_box(con, Vector3(-0.82, 0.93, 0.24), Vector3(0.10, 0.03, 0.08), m_btn_g, false)
		_add_static_box(con, Vector3(-0.68, 0.93, 0.24), Vector3(0.10, 0.03, 0.08), m_btn_r, false)

		# Swivel Radar Operator Chair in front of console
		_add_static_cyl(con, Vector3(0.0, 0.22, 1.08), 0.05, 0.28, 0.44, m_keys, true)
		_add_static_box(con, Vector3(0.0, 0.48, 1.08), Vector3(0.54, 0.10, 0.52), _m_chair, false)
		_add_static_box(con, Vector3(0.0, 0.84, 1.32), Vector3(0.52, 0.64, 0.10), _m_chair, false)

		# Register operator ActivitySlot facing console (-Z rotated by c_yaw points toward console!)
		_register_slot(slot_name, "operate_radar", slot_pos, c_yaw)


func _build_cic_status_boards_and_racks() -> void:
	# Side Naval Server / Signal Processing Racks flanking West & East walls
	var m_btn_g := WorldBuilderUtils.get_mat("beacon_green")
	var m_btn_w := WorldBuilderUtils.get_mat("beacon_white")
	for side_x: float in [-1.0, 1.0]:
		var rx: float = side_x * 5.75
		_add_static_box(self, Vector3(rx, 1.15, 0.45), Vector3(0.82, 2.30, 2.20), _m_console_body, true, "RadarServerRack")
		for li in range(5):
			var ly := 0.55 + float(li) * 0.34
			_add_static_box(self, Vector3(rx - side_x * 0.43, ly, 0.05), Vector3(0.03, 0.06, 0.45), _m_cyan_glow, false)
			_add_static_box(self, Vector3(rx - side_x * 0.43, ly, 0.72), Vector3(0.03, 0.06, 0.12), m_btn_g if li % 2 == 0 else m_btn_w, false)


func _update_ppi_screens() -> void:
	var clock_s := "06:45"
	var s_pos := Vector2(68.0, 18.0)
	var a_pos := Vector2(106.0, -16.5)
	if _game_state != null:
		if _game_state.has_method("get_time_string"):
			clock_s = str(_game_state.call("get_time_string"))
		s_pos = _game_state.get("sub_pos") as Vector2
		a_pos = _game_state.get("aux_pos") as Vector2

	var boost := clampf(_scan_pulse_timer / 3.5, 0.0, 1.0)
	for i in range(_ppi_canvases.size()):
		var c := _ppi_canvases[i] as PPIRadarCanvas
		if c == null:
			continue
		var speed := 1.25 + float(i) * 0.35 + boost * 1.4
		c.sweep_rad = fposmod(_sweep_t * speed + float(i) * 2.1, TAU)
		c.scan_boost = boost
		c.sub_pos = s_pos
		c.aux_pos = a_pos
		c.clock_str = clock_s
		c.queue_redraw()
