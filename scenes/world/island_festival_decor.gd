extends Node3D
class_name IslandFestivalDecor

## V15.0.0 Island-Wide 3D Festival & Holiday Decor System
## Synced with GameState 365-day calendar & 14 holidays while enforcing Metal iOS guardrails:
## - Normal days: ALL 3 visual nodes hidden (0 Draw Calls, 0 CPU via set_process(false))
## - Festival bunting (_bunting_mesh): EXACTLY 1 MeshInstance3D / 1 DC, cast_shadow = OFF
## - Mid-Autumn & Tet lanterns (_lantern_mesh): EXACTLY 1 MeshInstance3D / 1 DC, unshaded warm emissive, 0 dynamic lights
## - National Day (02/09) & Tet Eve fireworks (_fireworks_mm): 1 MultiMeshInstance3D with 96 pre-allocated additive streaks
## - Zero per-frame heap allocations, no visibility-range self-fade, clean _exit_tree() teardown

const PLAZA_Y: float = 2.52
const ROAD_Y: float = 2.48
const FLAG_SQUARE_CENTER_Z: float = -155.0

const FW_INSTANCE_COUNT: int = 96
const FW_BURST_GROUPS: int = 3
const FW_SPARKS_PER_BURST: int = 32
const FW_GRAVITY: float = 11.5
const FW_DRAG: float = 0.92
const FW_AUTO_START_HOUR: float = 19.75 # 19:45
const FW_AUTO_END_HOUR: float = 21.50   # 21:30

const LANTERN_DIM_COLOR := Color(0.74, 0.68, 0.62, 1.0)
const LANTERN_GLOW_COLOR := Color(1.48, 1.32, 1.12, 1.0)

const FW_PALETTE_PRIMARY: PackedColorArray = [
	Color(1.00, 0.84, 0.24, 1.0), # Warm Gold
	Color(1.00, 0.24, 0.20, 1.0), # National Crimson
	Color(0.28, 0.92, 1.00, 1.0), # East Sea Turquoise
	Color(1.00, 0.52, 0.18, 1.0), # Festive Tangerine
	Color(1.00, 0.94, 0.78, 1.0), # Pearl Starlight
]
const FW_PALETTE_SECONDARY: PackedColorArray = [
	Color(1.00, 0.34, 0.18, 1.0),
	Color(1.00, 0.88, 0.26, 1.0),
	Color(1.00, 0.96, 0.72, 1.0),
	Color(1.00, 0.28, 0.42, 1.0),
	Color(0.38, 0.95, 0.72, 1.0),
]

var _bunting_mesh: MeshInstance3D = null
var _bunting_mat: StandardMaterial3D = null
var _lantern_mesh: MeshInstance3D = null
var _lantern_mat: StandardMaterial3D = null
var _fireworks_mm: MultiMeshInstance3D = null
var _fireworks_mat: StandardMaterial3D = null

# Active holiday cached state
var _active_holiday_id: String = ""
var _active_holiday_title: String = ""
var _active_decor_mode: String = ""
var _holiday_has_lanterns: bool = false
var _holiday_has_fireworks: bool = false
var _fireworks_active: bool = false
var _test_fireworks_timer: float = 0.0
var _env_poll_accum: float = 0.0
var _last_lantern_bright: float = -1.0

# Pre-allocated firework particle state arrays (zero per-frame heap allocations)
var _fw_pos: PackedVector3Array = PackedVector3Array()
var _fw_vel: PackedVector3Array = PackedVector3Array()
var _fw_color: PackedColorArray = PackedColorArray()
var _fw_age: PackedFloat32Array = PackedFloat32Array()
var _fw_life: PackedFloat32Array = PackedFloat32Array()
var _fw_burst_timer: PackedFloat32Array = PackedFloat32Array()
var _fw_burst_seq: int = 0
var _fw_rng_state: int = 2463534242


func _ready() -> void:
	_init_fireworks_buffers()
	_build_bunting_mesh()
	_build_lantern_mesh()
	_build_fireworks_multimesh()

	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		if gs.has_signal("calendar_date_changed") and not gs.is_connected("calendar_date_changed", _on_calendar_date_changed):
			gs.connect("calendar_date_changed", _on_calendar_date_changed)
		if gs.has_signal("day_changed") and not gs.is_connected("day_changed", _on_day_changed):
			gs.connect("day_changed", _on_day_changed)

	refresh_for_current_date()


func _exit_tree() -> void:
	set_process(false)
	var gs := get_node_or_null("/root/GameState")
	if gs != null and is_instance_valid(gs):
		if gs.has_signal("calendar_date_changed") and gs.is_connected("calendar_date_changed", _on_calendar_date_changed):
			gs.disconnect("calendar_date_changed", _on_calendar_date_changed)
		if gs.has_signal("day_changed") and gs.is_connected("day_changed", _on_day_changed):
			gs.disconnect("day_changed", _on_day_changed)

	if _bunting_mesh != null and is_instance_valid(_bunting_mesh):
		_bunting_mesh.material_override = null
		_bunting_mesh.mesh = null
	_bunting_mesh = null
	_bunting_mat = null

	if _lantern_mesh != null and is_instance_valid(_lantern_mesh):
		_lantern_mesh.material_override = null
		_lantern_mesh.mesh = null
	_lantern_mesh = null
	_lantern_mat = null

	if _fireworks_mm != null and is_instance_valid(_fireworks_mm):
		_fireworks_mm.material_override = null
		var mm: MultiMesh = _fireworks_mm.multimesh
		_fireworks_mm.multimesh = null
		if mm != null:
			mm.instance_count = 0
			mm.mesh = null
	_fireworks_mm = null
	_fireworks_mat = null

	_fw_pos.clear()
	_fw_vel.clear()
	_fw_color.clear()
	_fw_age.clear()
	_fw_life.clear()
	_fw_burst_timer.clear()
	_fireworks_active = false
	_test_fireworks_timer = 0.0


func _on_calendar_date_changed(_date_dict: Dictionary) -> void:
	refresh_for_current_date()


func _on_day_changed(_day_number: int) -> void:
	refresh_for_current_date()


func refresh_for_current_date() -> void:
	var holiday: Dictionary = {}
	var gs := get_node_or_null("/root/GameState")
	if gs != null and gs.has_method("get_holiday_for_day"):
		var hv: Variant = gs.call("get_holiday_for_day")
		if hv is Dictionary:
			holiday = hv as Dictionary

	_active_holiday_id = str(holiday.get("id", ""))
	_active_holiday_title = str(holiday.get("title", ""))
	_active_decor_mode = str(holiday.get("decor_mode", ""))
	_holiday_has_lanterns = bool(holiday.get("has_lanterns", false))
	_holiday_has_fireworks = bool(holiday.get("has_fireworks", false))

	var show_bunting: bool = (
		_active_decor_mode == "bunting"
		or _active_decor_mode == "lanterns"
		or _active_decor_mode == "tet"
	)
	if _bunting_mesh != null and is_instance_valid(_bunting_mesh):
		_bunting_mesh.visible = show_bunting

	if _lantern_mesh != null and is_instance_valid(_lantern_mesh):
		_lantern_mesh.visible = _holiday_has_lanterns
	if _holiday_has_lanterns:
		_sync_lantern_brightness(true)

	var want_fw: bool = _should_fireworks_be_active()
	_set_fireworks_active(want_fw, false)
	_update_process_enabled()


func trigger_test_fireworks(duration_sec: float = 18.0) -> void:
	_test_fireworks_timer = maxf(duration_sec, 1.0)
	_set_fireworks_active(true, true)
	_update_process_enabled()


func get_active_decor_summary() -> Dictionary:
	var b_vis: bool = _bunting_mesh != null and is_instance_valid(_bunting_mesh) and _bunting_mesh.visible
	var l_vis: bool = _lantern_mesh != null and is_instance_valid(_lantern_mesh) and _lantern_mesh.visible
	var f_vis: bool = _fireworks_mm != null and is_instance_valid(_fireworks_mm) and _fireworks_mm.visible
	var dc: int = (1 if b_vis else 0) + (1 if l_vis else 0) + (1 if f_vis else 0)
	return {
		"holiday_id": _active_holiday_id,
		"holiday_title": _active_holiday_title,
		"decor_mode": _active_decor_mode,
		"bunting_visible": b_vis,
		"lanterns_visible": l_vis,
		"fireworks_active": _fireworks_active,
		"fireworks_visible": f_vis,
		"has_fireworks_today": _holiday_has_fireworks,
		"test_fireworks_remaining_s": maxf(_test_fireworks_timer, 0.0),
		"active_draw_calls": dc,
	}


func _update_process_enabled() -> void:
	var need_tick: bool = _holiday_has_lanterns or _holiday_has_fireworks or (_test_fireworks_timer > 0.0) or _fireworks_active
	set_process(need_tick)


func _should_fireworks_be_active() -> bool:
	if _test_fireworks_timer > 0.0:
		return true
	if not _holiday_has_fireworks:
		return false
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return false
	var hr: float = float(gs.get("time_of_day"))
	return hr >= FW_AUTO_START_HOUR and hr <= FW_AUTO_END_HOUR


func _set_fireworks_active(active: bool, immediate_burst: bool) -> void:
	var changed: bool = (_fireworks_active != active)
	_fireworks_active = active
	if _fireworks_mm != null and is_instance_valid(_fireworks_mm):
		_fireworks_mm.visible = active
	if active and (changed or immediate_burst):
		_clear_all_firework_sparks()
		_fw_burst_timer[0] = 0.05 if immediate_burst else 0.35
		_fw_burst_timer[1] = 0.95
		_fw_burst_timer[2] = 1.85
		if immediate_burst:
			_launch_firework_burst(0)
			_fw_burst_timer[0] = 2.35
	elif not active and changed:
		_clear_all_firework_sparks()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return

	if _test_fireworks_timer > 0.0:
		_test_fireworks_timer = maxf(0.0, _test_fireworks_timer - delta)

	_env_poll_accum += delta
	if _env_poll_accum >= 0.45:
		_env_poll_accum = 0.0
		if _holiday_has_lanterns:
			_sync_lantern_brightness(false)
		var want_fw: bool = _should_fireworks_be_active()
		if want_fw != _fireworks_active:
			_set_fireworks_active(want_fw, want_fw)
			_update_process_enabled()

	if _fireworks_active:
		_tick_fireworks(delta)


func _sync_lantern_brightness(force: bool) -> void:
	if _lantern_mat == null:
		return
	var gs := get_node_or_null("/root/GameState")
	var hr: float = float(gs.get("time_of_day")) if gs != null else 12.0
	var bright: float = 0.0
	if hr >= 18.0 or hr <= 5.25:
		bright = 1.0
	elif hr >= 17.25 and hr < 18.0:
		bright = (hr - 17.25) / 0.75
	elif hr > 5.25 and hr <= 6.0:
		bright = 1.0 - (hr - 5.25) / 0.75
	if force or absf(bright - _last_lantern_bright) > 0.02:
		_last_lantern_bright = bright
		_lantern_mat.albedo_color = LANTERN_DIM_COLOR.lerp(LANTERN_GLOW_COLOR, bright)


# ==============================================================================
# 1. FLAG SQUARE BUNTING & BANNERS (EXACTLY 1 MeshInstance3D / 1 DC)
# ==============================================================================

func _build_bunting_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Anchored cleanly around Flag Square (NationalFlagpole at (0, 2.52, -155), SovereigntyMonument at (0, 2.52, -138)):
	# X in [-22..+22], Z in [-183..-127] (Flagpole Z = -155 +/- 28m, framing both Flagpole & Monument with zero overlap),
	# cable & pennant vertical band strictly Y = 5.4..7.2m (clearing all vehicles, pedestrians & guard posts).
	var z_north: float = FLAG_SQUARE_CENTER_Z - 28.0 # -183.0
	var z_mid: float = FLAG_SQUARE_CENTER_Z          # -155.0
	var z_south_inner: float = FLAG_SQUARE_CENTER_Z + 14.0 # -141.0
	var z_south: float = FLAG_SQUARE_CENTER_Z + 28.0       # -127.0
	var pole_top_y: float = 7.15

	var post_coords: Array[Vector2] = [
		Vector2(-22.0, z_north),
		Vector2(-10.5, z_north),
		Vector2( 10.5, z_north),
		Vector2( 22.0, z_north),
		Vector2(-22.0, z_mid),
		Vector2( 22.0, z_mid),
		Vector2(-22.0, z_south_inner),
		Vector2( 22.0, z_south_inner),
		Vector2(-22.0, z_south),
		Vector2(-10.5, z_south),
		Vector2( 10.5, z_south),
		Vector2( 22.0, z_south),
	]

	var col_post := Color(0.84, 0.16, 0.14, 1.0)
	var col_gold := Color(0.96, 0.80, 0.24, 1.0)
	var col_base := Color(0.88, 0.86, 0.82, 1.0)
	for pc: Vector2 in post_coords:
		_st_add_box(st, Vector3(pc.x, PLAZA_Y + 0.14, pc.y), Vector3(0.32, 0.28, 0.32), col_base)
		_st_add_box(st, Vector3(pc.x, (PLAZA_Y + pole_top_y) * 0.5, pc.y), Vector3(0.11, pole_top_y - PLAZA_Y, 0.11), col_post)
		_st_add_box(st, Vector3(pc.x, pole_top_y + 0.08, pc.y), Vector3(0.20, 0.16, 0.20), col_gold)

	# Ceremonial overhead festive crimson-gold banners flanking North & South Plaza gateways (Y = 5.65..7.05)
	_st_add_festival_banner(st, Vector3(-16.25, 6.45, z_north), Vector3(10.6, 0.78, 0.06), false)
	_st_add_festival_banner(st, Vector3( 16.25, 6.45, z_north), Vector3(10.6, 0.78, 0.06), false)
	_st_add_festival_banner(st, Vector3(-16.25, 6.45, z_south), Vector3(10.6, 0.78, 0.06), false)
	_st_add_festival_banner(st, Vector3( 16.25, 6.45, z_south), Vector3(10.6, 0.78, 0.06), false)

	# Perimeter & cross-courtyard catenary pennant lines (red-yellow-blue triangular flags, Y = 5.45..7.15)
	var spans: Array[Array] = [
		# North Flag Square edge (X = -22..+22, Z = -183)
		[Vector3(-22.0, pole_top_y, z_north), Vector3(-10.5, pole_top_y, z_north), 0.42, 11],
		[Vector3(-10.5, pole_top_y, z_north), Vector3( 10.5, pole_top_y, z_north), 0.72, 20],
		[Vector3( 10.5, pole_top_y, z_north), Vector3( 22.0, pole_top_y, z_north), 0.42, 11],
		# South Flag Square edge (X = -22..+22, Z = -127)
		[Vector3(-22.0, pole_top_y, z_south), Vector3(-10.5, pole_top_y, z_south), 0.42, 11],
		[Vector3(-10.5, pole_top_y, z_south), Vector3( 10.5, pole_top_y, z_south), 0.72, 20],
		[Vector3( 10.5, pole_top_y, z_south), Vector3( 22.0, pole_top_y, z_south), 0.42, 11],
		# West Flag Square edge (X = -22, Z = -183..-127)
		[Vector3(-22.0, pole_top_y, z_north),       Vector3(-22.0, pole_top_y, z_mid),         0.76, 24],
		[Vector3(-22.0, pole_top_y, z_mid),         Vector3(-22.0, pole_top_y, z_south_inner), 0.48, 13],
		[Vector3(-22.0, pole_top_y, z_south_inner), Vector3(-22.0, pole_top_y, z_south),       0.48, 13],
		# East Flag Square edge (X = +22, Z = -183..-127)
		[Vector3( 22.0, pole_top_y, z_north),       Vector3( 22.0, pole_top_y, z_mid),         0.76, 24],
		[Vector3( 22.0, pole_top_y, z_mid),         Vector3( 22.0, pole_top_y, z_south_inner), 0.48, 13],
		[Vector3( 22.0, pole_top_y, z_south_inner), Vector3( 22.0, pole_top_y, z_south),       0.48, 13],
		# Diagonal festival canopy strings framing the Flagpole & Monument without intersecting either!
		[Vector3(-22.0, pole_top_y, z_mid),         Vector3(-10.5, pole_top_y, z_north), 0.78, 22],
		[Vector3( 22.0, pole_top_y, z_mid),         Vector3( 10.5, pole_top_y, z_north), 0.78, 22],
		[Vector3(-22.0, pole_top_y, z_south_inner), Vector3(-10.5, pole_top_y, z_south), 0.56, 15],
		[Vector3( 22.0, pole_top_y, z_south_inner), Vector3( 10.5, pole_top_y, z_south), 0.56, 15],
	]

	var color_offset: int = 0
	for sp: Array in spans:
		var count: int = int(sp[3])
		if count <= 0:
			continue
		_st_add_bunting_span(st, sp[0] as Vector3, sp[1] as Vector3, float(sp[2]), count, color_offset)
		color_offset += count

	st.generate_normals()
	var arr_mesh := st.commit()

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.84
	mat.metallic = 0.0
	mat.metallic_specular = 0.16
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bunting_mat = mat

	var mi := MeshInstance3D.new()
	mi.name = "FlagSquareBuntingMesh"
	mi.mesh = arr_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 360.0
	mi.visible = false
	add_child(mi)
	_bunting_mesh = mi


func _st_add_bunting_span(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	sag: float,
	pennant_count: int,
	color_seed: int
) -> void:
	var cable_col := Color(0.18, 0.18, 0.20, 1.0)
	var pennant_cols: Array[Color] = [
		Color(0.90, 0.14, 0.14, 1.0), # Red
		Color(0.98, 0.82, 0.16, 1.0), # Yellow
		Color(0.14, 0.44, 0.88, 1.0), # Naval Blue
	]

	var segs: int = maxi(pennant_count, 8)
	var span_dir := (p1 - p0)
	span_dir.y = 0.0
	var side_n := Vector3(-span_dir.z, 0.0, span_dir.x)
	if side_n.length_squared() < 1e-6:
		side_n = Vector3(1.0, 0.0, 0.0)
	else:
		side_n = side_n.normalized()

	# Slim 2-plane catenary cable strip
	var cable_r: float = 0.022
	for i in range(segs):
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a := p0.lerp(p1, t0) - Vector3(0.0, 4.0 * sag * t0 * (1.0 - t0), 0.0)
		var b := p0.lerp(p1, t1) - Vector3(0.0, 4.0 * sag * t1 * (1.0 - t1), 0.0)
		_st_add_quad(
			st,
			a + Vector3(0.0, cable_r, 0.0),
			b + Vector3(0.0, cable_r, 0.0),
			b - Vector3(0.0, cable_r, 0.0),
			a - Vector3(0.0, cable_r, 0.0),
			cable_col
		)
		_st_add_quad(
			st,
			a + side_n * cable_r,
			b + side_n * cable_r,
			b - side_n * cable_r,
			a - side_n * cable_r,
			cable_col
		)

	# Triangular pennants hanging down along the catenary (staying within Y = 5.4..7.2)
	var drop_h: float = 0.46
	for pi in range(pennant_count):
		var ta: float = (float(pi) + 0.12) / float(pennant_count)
		var tb: float = (float(pi) + 0.88) / float(pennant_count)
		var tm: float = (ta + tb) * 0.5
		var top_a := p0.lerp(p1, ta) - Vector3(0.0, 4.0 * sag * ta * (1.0 - ta), 0.0)
		var top_b := p0.lerp(p1, tb) - Vector3(0.0, 4.0 * sag * tb * (1.0 - tb), 0.0)
		var tip := p0.lerp(p1, tm) - Vector3(0.0, 4.0 * sag * tm * (1.0 - tm) + drop_h, 0.0)
		# Gentle static breeze cant so pennants look crisp in sea air
		tip += side_n * (0.06 if (pi & 1) == 0 else -0.04)
		var col: Color = pennant_cols[(color_seed + pi) % pennant_cols.size()]
		st.set_color(col); st.add_vertex(top_a)
		st.set_color(col); st.add_vertex(top_b)
		st.set_color(col.darkened(0.08)); st.add_vertex(tip)


func _st_add_festival_banner(st: SurfaceTool, center: Vector3, size: Vector3, along_z: bool) -> void:
	var col_red := Color(0.84, 0.10, 0.12, 1.0)
	var col_gold := Color(0.98, 0.84, 0.22, 1.0)
	var b_size := Vector3(size.z, size.y, size.x) if along_z else size
	_st_add_box(st, center, b_size, col_red)
	var trim_h: float = 0.075
	var top_trim := Vector3(b_size.x + 0.06, trim_h, b_size.z + 0.04)
	_st_add_box(st, center + Vector3(0.0,  b_size.y * 0.5 + trim_h * 0.4, 0.0), top_trim, col_gold)
	_st_add_box(st, center + Vector3(0.0, -b_size.y * 0.5 - trim_h * 0.4, 0.0), top_trim, col_gold)
	# Central gold star diamond emblem on both sides of banner
	var star_s := Vector3(0.32, 0.32, b_size.z + 0.04) if not along_z else Vector3(b_size.x + 0.04, 0.32, 0.32)
	_st_add_box(st, center, star_s, col_gold)


# ==============================================================================
# 2. MID-AUTUMN & TET LANTERNS (EXACTLY 1 MeshInstance3D / 1 DC, UNSHADED)
# ==============================================================================

func _build_lantern_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Lantern clusters along Flag Square -> Civilian Quarter Gate (West Spine Ave) -> Cultural Hall:
	# 1. Flag Square North/South ceremonial lantern accents (anchored to _bunting_mesh posts at +/-22, +/-10.5, Z = -183 / -127)
	var lantern_spans: Array[Array] = [
		[Vector3(-22.0, 6.75, FLAG_SQUARE_CENTER_Z - 28.0), Vector3(-10.5, 6.75, FLAG_SQUARE_CENTER_Z - 28.0), 0.42, 4],
		[Vector3( 10.5, 6.75, FLAG_SQUARE_CENTER_Z - 28.0), Vector3( 22.0, 6.75, FLAG_SQUARE_CENTER_Z - 28.0), 0.42, 4],
		[Vector3(-22.0, 6.75, FLAG_SQUARE_CENTER_Z + 28.0), Vector3(-10.5, 6.75, FLAG_SQUARE_CENTER_Z + 28.0), 0.42, 4],
		[Vector3( 10.5, 6.75, FLAG_SQUARE_CENTER_Z + 28.0), Vector3( 22.0, 6.75, FLAG_SQUARE_CENTER_Z + 28.0), 0.42, 4],
		# 2. Flag Square West Gate -> West Spine Avenue (Z = -196.0, road span Z[-199.5..-192.5], verges Z = -200.2 / -191.8)
		#    X = -126.2 clears CivilianHouse_2 walkway X[-125.3..-122.7] cleanly.
		[Vector3(-56.0, 6.80, -200.2), Vector3(-56.0, 6.80, -191.8), 0.42, 5],
		[Vector3(-76.0, 6.80, -200.2), Vector3(-76.0, 6.80, -191.8), 0.42, 5],
		[Vector3(-100.0, 6.80, -200.2), Vector3(-100.0, 6.80, -191.8), 0.42, 5],
		[Vector3(-126.2, 6.80, -200.2), Vector3(-126.2, 6.80, -191.8), 0.42, 5],
		# 3. Civilian Quarter Gate / Town Crossroads East curb (X = -137.5, clearing Town N-S Ave X[-145.8..-138.2]) & North Town Gate
		[Vector3(-137.5, 6.85, -200.2), Vector3(-137.5, 6.85, -191.8), 0.45, 5],
		[Vector3(-146.5, 6.75, -206.0), Vector3(-137.5, 6.75, -206.0), 0.42, 5],
		[Vector3(-164.0, 6.80, -200.2), Vector3(-164.0, 6.80, -191.8), 0.42, 5],
		# 4. West Turnaround East Gate (X = -176.0, framing entrance cleanly off driving circle) & Cultural Hall Forecourt (-219, 2.52, -222)
		[Vector3(-176.0, 6.65, -200.2), Vector3(-176.0, 6.65, -191.8), 0.42, 5],
		[Vector3(-209.5, 6.45, -212.5), Vector3(-209.5, 6.45, -205.5), 0.34, 3],
		[Vector3(-209.5, 6.45, -205.5), Vector3(-209.5, 6.45, -197.5), 0.38, 4],
		[Vector3(-227.6, 6.45, -212.5), Vector3(-209.5, 6.45, -212.5), 0.56, 7],
		[Vector3(-227.6, 6.45, -205.5), Vector3(-209.5, 6.45, -205.5), 0.56, 7],
	]

	# Collect deduplicated anchor posts for every lantern span endpoint outside Flag Square
	# (Flag Square +/-22 / +/-10.5 at Z = -183 / -127 already attach to _bunting_mesh posts!)
	var support_anchors: Dictionary = {}
	var lantern_idx: int = 0
	for sp: Array in lantern_spans:
		var a: Vector3 = sp[0] as Vector3
		var b: Vector3 = sp[1] as Vector3
		var sag: float = float(sp[2])
		var count: int = int(sp[3])
		_st_add_lantern_span(st, a, b, sag, count, lantern_idx)
		lantern_idx += count
		for ep: Vector3 in [a, b]:
			if _is_flag_square_bunting_post(ep):
				continue
			var key := "%d_%d" % [roundi(ep.x * 10.0), roundi(ep.z * 10.0)]
			if support_anchors.has(key):
				var prev: Vector3 = support_anchors[key] as Vector3
				if ep.y > prev.y:
					support_anchors[key] = ep
			else:
				support_anchors[key] = ep

	for anchor_v: Variant in support_anchors.values():
		var anchor_top: Vector3 = anchor_v as Vector3
		var ground_y: float = _resolve_lantern_post_ground_y(anchor_top)
		_st_add_lantern_support_post(st, anchor_top, ground_y)

	st.generate_normals()
	var arr_mesh := st.commit()

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = LANTERN_DIM_COLOR
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_lantern_mat = mat

	var mi := MeshInstance3D.new()
	mi.name = "FestivalLanternsMesh"
	mi.mesh = arr_mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 420.0
	mi.visible = false
	add_child(mi)
	_lantern_mesh = mi


func _st_add_lantern_span(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	sag: float,
	lantern_count: int,
	seed_idx: int
) -> void:
	var wire_col := Color(0.24, 0.14, 0.10, 1.0)
	var wire_segs: int = maxi(lantern_count + 2, 6)
	var dir_xz := Vector3(p1.x - p0.x, 0.0, p1.z - p0.z)
	var side_n := Vector3(-dir_xz.z, 0.0, dir_xz.x)
	if side_n.length_squared() < 1e-6:
		side_n = Vector3(1.0, 0.0, 0.0)
	else:
		side_n = side_n.normalized()

	# Slim suspension festoon cord
	var r_wire: float = 0.018
	for wi in range(wire_segs):
		var t0: float = float(wi) / float(wire_segs)
		var t1: float = float(wi + 1) / float(wire_segs)
		var wa := p0.lerp(p1, t0) - Vector3(0.0, 4.0 * sag * t0 * (1.0 - t0), 0.0)
		var wb := p0.lerp(p1, t1) - Vector3(0.0, 4.0 * sag * t1 * (1.0 - t1), 0.0)
		_st_add_quad(
			st,
			wa + Vector3(0.0, r_wire, 0.0),
			wb + Vector3(0.0, r_wire, 0.0),
			wb - Vector3(0.0, r_wire, 0.0),
			wa - Vector3(0.0, r_wire, 0.0),
			wire_col
		)
		_st_add_quad(
			st,
			wa + side_n * r_wire,
			wb + side_n * r_wire,
			wb - side_n * r_wire,
			wa - side_n * r_wire,
			wire_col
		)

	# Alternating crimson-red & golden-amber sculpted octagonal Hoi An / Mid-Autumn lanterns
	var col_red_glow := Color(1.00, 0.26, 0.16, 1.0)
	var col_gold_glow := Color(1.00, 0.80, 0.24, 1.0)
	var col_cap := Color(0.86, 0.66, 0.18, 1.0)
	var col_tassel := Color(0.95, 0.18, 0.14, 1.0)

	for li in range(lantern_count):
		var t: float = (float(li) + 0.5) / float(lantern_count)
		var hook := p0.lerp(p1, t) - Vector3(0.0, 4.0 * sag * t * (1.0 - t), 0.0)
		var body_c := hook - Vector3(0.0, 0.34, 0.0)
		var is_gold: bool = ((seed_idx + li) % 2) == 1
		var body_col: Color = col_gold_glow if is_gold else col_red_glow
		# Short hanging cord
		_st_add_box(st, hook - Vector3(0.0, 0.09, 0.0), Vector3(0.022, 0.18, 0.022), col_cap)
		# Lantern sculpted 3-band octagonal bulb (top taper -> glowing belly -> bottom taper)
		_st_add_prism(st, body_c + Vector3(0.0,  0.14, 0.0), 0.13, 0.22, 0.12, 6, body_col.lightened(0.08))
		_st_add_prism(st, body_c,                             0.22, 0.22, 0.16, 6, body_col)
		_st_add_prism(st, body_c + Vector3(0.0, -0.14, 0.0), 0.22, 0.13, 0.12, 6, body_col.darkened(0.10))
		# Top & bottom golden rims + crimson silk tassel
		_st_add_box(st, body_c + Vector3(0.0,  0.22, 0.0), Vector3(0.16, 0.05, 0.16), col_cap)
		_st_add_box(st, body_c + Vector3(0.0, -0.22, 0.0), Vector3(0.16, 0.05, 0.16), col_cap)
		_st_add_box(st, body_c + Vector3(0.0, -0.37, 0.0), Vector3(0.045, 0.24, 0.045), col_tassel)


static func _is_flag_square_bunting_post(pt: Vector3) -> bool:
	return (
		absf(pt.x) <= 23.0
		and pt.z >= FLAG_SQUARE_CENTER_Z - 30.0
		and pt.z <= FLAG_SQUARE_CENTER_Z + 30.0
	)


static func _resolve_lantern_post_ground_y(pt: Vector3) -> float:
	# Central Parade Plaza (X >= -57.2), West Turnaround rim (X[-192.2..-175.8]), Cultural Hall Plaza (X <= -208.8)
	if pt.x >= -57.2 or pt.x <= -208.8 or (pt.x >= -192.2 and pt.x <= -175.8):
		return PLAZA_Y
	return 2.40


static func _st_add_lantern_support_post(st: SurfaceTool, anchor_top: Vector3, ground_y: float) -> void:
	# Slim crimson-gold festival support post baked into the same _lantern_mesh SurfaceTool (+0 DC, 0 lights).
	# Subdued vertex colors keep poles realistic under the unshaded night-boosted lantern material.
	var col_base := Color(0.52, 0.50, 0.47, 1.0)
	var col_shaft := Color(0.56, 0.10, 0.09, 1.0)
	var col_gold := Color(0.68, 0.52, 0.14, 1.0)

	var base_bot: float = ground_y - 0.14
	var base_top: float = ground_y + 0.24
	var base_h: float = base_top - base_bot
	_st_add_box(st, Vector3(anchor_top.x, base_bot + base_h * 0.5, anchor_top.z), Vector3(0.26, base_h, 0.26), col_base)

	var shaft_bot: float = base_top - 0.04
	var shaft_top: float = anchor_top.y + 0.08
	var shaft_h: float = maxf(0.50, shaft_top - shaft_bot)
	_st_add_box(st, Vector3(anchor_top.x, shaft_bot + shaft_h * 0.5, anchor_top.z), Vector3(0.09, shaft_h, 0.09), col_shaft)

	# Decorative gold base collar, wire anchor ring & tapered hexagonal finial cap
	_st_add_box(st, Vector3(anchor_top.x, base_top + 0.04, anchor_top.z), Vector3(0.14, 0.07, 0.14), col_gold)
	_st_add_box(st, Vector3(anchor_top.x, anchor_top.y, anchor_top.z), Vector3(0.15, 0.09, 0.15), col_gold)
	_st_add_prism(st, Vector3(anchor_top.x, shaft_top + 0.11, anchor_top.z), 0.020, 0.095, 0.22, 6, col_gold)


# ==============================================================================
# 3. NATIONAL DAY 02/09 & TET EVE FIREWORKS (1 MultiMeshInstance3D, 96 STREAKS)
# ==============================================================================

func _init_fireworks_buffers() -> void:
	_fw_pos.resize(FW_INSTANCE_COUNT)
	_fw_vel.resize(FW_INSTANCE_COUNT)
	_fw_color.resize(FW_INSTANCE_COUNT)
	_fw_age.resize(FW_INSTANCE_COUNT)
	_fw_life.resize(FW_INSTANCE_COUNT)
	for i in range(FW_INSTANCE_COUNT):
		_fw_pos[i] = Vector3(85.0, 65.0, -80.0)
		_fw_vel[i] = Vector3.ZERO
		_fw_color[i] = Color(0.0, 0.0, 0.0, 0.0)
		_fw_age[i] = 10.0
		_fw_life[i] = 1.0
	_fw_burst_timer.resize(FW_BURST_GROUPS)
	for g in range(FW_BURST_GROUPS):
		_fw_burst_timer[g] = 0.4 + float(g) * 0.85


func _build_fireworks_multimesh() -> void:
	# Tapered double-crossed diamond streak oriented along local +Y (tail at -0.5, bright head at +0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip_top := Vector3(0.0,  0.55, 0.0)
	var tip_bot := Vector3(0.0, -0.75, 0.0)
	var hw: float = 0.26
	var c_head := Color(1.0, 1.0, 1.0, 1.0)
	var c_mid := Color(0.95, 0.92, 0.86, 0.88)
	var c_tail := Color(0.06, 0.04, 0.02, 0.0)

	# Plane 1 (XY)
	var l1 := Vector3(-hw, 0.18, 0.0)
	var r1 := Vector3( hw, 0.18, 0.0)
	st.set_color(c_head); st.add_vertex(tip_top)
	st.set_color(c_mid);  st.add_vertex(r1)
	st.set_color(c_mid);  st.add_vertex(l1)
	st.set_color(c_mid);  st.add_vertex(l1)
	st.set_color(c_mid);  st.add_vertex(r1)
	st.set_color(c_tail); st.add_vertex(tip_bot)

	# Plane 2 (ZY) for crisp 360-degree visibility from every viewing angle
	var l2 := Vector3(0.0, 0.18, -hw)
	var r2 := Vector3(0.0, 0.18,  hw)
	st.set_color(c_head); st.add_vertex(tip_top)
	st.set_color(c_mid);  st.add_vertex(r2)
	st.set_color(c_mid);  st.add_vertex(l2)
	st.set_color(c_mid);  st.add_vertex(l2)
	st.set_color(c_mid);  st.add_vertex(r2)
	st.set_color(c_tail); st.add_vertex(tip_bot)

	var streak_mesh := st.commit()

	var fmat := StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.vertex_color_use_as_albedo = true
	fmat.albedo_color = Color.WHITE
	_fireworks_mat = fmat

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = streak_mesh
	mm.instance_count = FW_INSTANCE_COUNT
	var zero_xf := Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(85.0, 65.0, -80.0))
	var zero_col := Color(0.0, 0.0, 0.0, 0.0)
	for i in range(FW_INSTANCE_COUNT):
		mm.set_instance_transform(i, zero_xf)
		mm.set_instance_color(i, zero_col)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "FestivalFireworksMultiMesh"
	mmi.multimesh = mm
	mmi.material_override = fmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(10.0, 15.0, -155.0), Vector3(155.0, 110.0, 145.0))
	mmi.visible = false
	add_child(mmi)
	_fireworks_mm = mmi


func _clear_all_firework_sparks() -> void:
	if _fireworks_mm == null or _fireworks_mm.multimesh == null:
		return
	var mm := _fireworks_mm.multimesh
	var zero_xf := Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(85.0, 65.0, -80.0))
	var zero_col := Color(0.0, 0.0, 0.0, 0.0)
	for i in range(FW_INSTANCE_COUNT):
		_fw_age[i] = _fw_life[i] + 1.0
		mm.set_instance_transform(i, zero_xf)
		mm.set_instance_color(i, zero_col)


func _fw_randf() -> float:
	# Fast allocation-free xorshift32 PRNG returning [0.0, 1.0)
	var x: int = _fw_rng_state
	x = (x ^ ((x << 13) & 0x7FFFFFFF)) & 0x7FFFFFFF
	x = (x ^ (x >> 17)) & 0x7FFFFFFF
	x = (x ^ ((x << 5) & 0x7FFFFFFF)) & 0x7FFFFFFF
	if x == 0:
		x = 135792468
	_fw_rng_state = x
	return float(x & 0xFFFF) / 65536.0


func _launch_firework_burst(group_idx: int) -> void:
	# SE sky above Flag Square: X = 40..130, Y = 48..88, Z = -120..-40
	var cx: float = lerpf(42.0, 128.0, _fw_randf())
	var cy: float = lerpf(50.0, 86.0, _fw_randf())
	var cz: float = lerpf(-118.0, -42.0, _fw_randf())
	var center := Vector3(cx, cy, cz)

	var pal_idx: int = _fw_burst_seq % FW_PALETTE_PRIMARY.size()
	_fw_burst_seq += 1
	var col_a: Color = FW_PALETTE_PRIMARY[pal_idx]
	var col_b: Color = FW_PALETTE_SECONDARY[pal_idx]
	var base_speed: float = lerpf(15.5, 22.5, _fw_randf())
	var start_i: int = group_idx * FW_SPARKS_PER_BURST
	var golden_angle: float = 2.39996323

	for k in range(FW_SPARKS_PER_BURST):
		var idx: int = start_i + k
		# Fibonacci sphere distribution with gentle organic jitter -> crisp spherical burst shell!
		var fy: float = 1.0 - (2.0 * (float(k) + 0.5) / float(FW_SPARKS_PER_BURST))
		var rad_xz: float = sqrt(maxf(0.0, 1.0 - fy * fy))
		var theta: float = golden_angle * float(k) + (_fw_randf() - 0.5) * 0.24
		var dir := Vector3(cos(theta) * rad_xz, fy, sin(theta) * rad_xz)
		var spd: float = base_speed * lerpf(0.76, 1.18, _fw_randf())

		_fw_pos[idx] = center
		_fw_vel[idx] = dir * spd + Vector3(0.0, 3.2, 0.0)
		_fw_color[idx] = col_a if ((k & 1) == 0) else col_b
		_fw_age[idx] = 0.0
		_fw_life[idx] = lerpf(1.55, 2.35, _fw_randf())


func _tick_fireworks(delta: float) -> void:
	if _fireworks_mm == null or _fireworks_mm.multimesh == null:
		return
	var mm := _fireworks_mm.multimesh
	var dt: float = minf(delta, 0.05)

	# Staggered burst launcher across 3 burst groups (zero allocations)
	for g in range(FW_BURST_GROUPS):
		var t_left: float = _fw_burst_timer[g] - dt
		if t_left <= 0.0:
			_launch_firework_burst(g)
			t_left = lerpf(2.15, 3.25, _fw_randf())
		_fw_burst_timer[g] = t_left

	var drag_f: float = pow(FW_DRAG, dt * 6.0)
	var hidden_xf := Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(85.0, 65.0, -80.0))
	var hidden_col := Color(0.0, 0.0, 0.0, 0.0)

	for i in range(FW_INSTANCE_COUNT):
		var age: float = _fw_age[i]
		var life: float = _fw_life[i]
		if age >= life:
			continue
		age += dt
		_fw_age[i] = age
		if age >= life:
			mm.set_instance_transform(i, hidden_xf)
			mm.set_instance_color(i, hidden_col)
			continue

		var v: Vector3 = _fw_vel[i]
		v.x *= drag_f
		v.z *= drag_f
		v.y = v.y * drag_f - FW_GRAVITY * dt
		_fw_vel[i] = v

		var p: Vector3 = _fw_pos[i] + v * dt
		_fw_pos[i] = p

		var frac: float = clampf(age / maxf(life, 0.01), 0.0, 1.0)
		var fade: float = (1.0 - frac) * (1.0 - frac * 0.45)
		var flicker: float = 0.84 + 0.16 * sin(age * 28.0 + float(i) * 1.7)
		var spd: float = v.length()
		var up_axis: Vector3 = (v / spd) if spd > 0.05 else Vector3.UP
		var ref_axis: Vector3 = Vector3.RIGHT if absf(up_axis.x) < 0.85 else Vector3.FORWARD
		var x_axis: Vector3 = up_axis.cross(ref_axis).normalized()
		var z_axis: Vector3 = x_axis.cross(up_axis).normalized()

		var streak_w: float = lerpf(1.15, 0.42, frac)
		var streak_l: float = clampf(spd * 0.20, 0.75, 3.80) * lerpf(1.0, 0.45, frac)
		var b := Basis(x_axis * streak_w, up_axis * streak_l, z_axis * streak_w)
		mm.set_instance_transform(i, Transform3D(b, p))

		var base_c: Color = _fw_color[i]
		var lum: float = fade * flicker * 2.15
		mm.set_instance_color(i, Color(base_c.r * lum, base_c.g * lum, base_c.b * lum, fade))


# ==============================================================================
# COMPACT SURFACETOOL GEOMETRY HELPERS (STATIC BUILD-TIME ONLY)
# ==============================================================================

static func _st_add_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	col: Color
) -> void:
	st.set_color(col); st.add_vertex(a)
	st.set_color(col); st.add_vertex(b)
	st.set_color(col); st.add_vertex(c)
	st.set_color(col); st.add_vertex(a)
	st.set_color(col); st.add_vertex(c)
	st.set_color(col); st.add_vertex(d)


static func _st_add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var p000 := center + Vector3(-hx, -hy, -hz)
	var p100 := center + Vector3( hx, -hy, -hz)
	var p110 := center + Vector3( hx,  hy, -hz)
	var p010 := center + Vector3(-hx,  hy, -hz)
	var p001 := center + Vector3(-hx, -hy,  hz)
	var p101 := center + Vector3( hx, -hy,  hz)
	var p111 := center + Vector3( hx,  hy,  hz)
	var p011 := center + Vector3(-hx,  hy,  hz)
	_st_add_quad(st, p011, p111, p101, p001, col) # +Z
	_st_add_quad(st, p110, p010, p000, p100, col) # -Z
	_st_add_quad(st, p111, p110, p100, p101, col) # +X
	_st_add_quad(st, p010, p011, p001, p000, col) # -X
	_st_add_quad(st, p010, p110, p111, p011, col) # +Y
	_st_add_quad(st, p001, p101, p100, p000, col) # -Y


static func _st_add_prism(
	st: SurfaceTool,
	center: Vector3,
	r_top: float,
	r_bot: float,
	height: float,
	sides: int,
	col: Color
) -> void:
	var hy: float = height * 0.5
	var top_c := center + Vector3(0.0,  hy, 0.0)
	var bot_c := center + Vector3(0.0, -hy, 0.0)
	for i in range(sides):
		var a0: float = float(i) * (TAU / float(sides))
		var a1: float = float(i + 1) * (TAU / float(sides))
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)
		var t0 := Vector3(center.x + c0 * r_top, center.y + hy, center.z + s0 * r_top)
		var t1 := Vector3(center.x + c1 * r_top, center.y + hy, center.z + s1 * r_top)
		var b0 := Vector3(center.x + c0 * r_bot, center.y - hy, center.z + s0 * r_bot)
		var b1 := Vector3(center.x + c1 * r_bot, center.y - hy, center.z + s1 * r_bot)
		_st_add_quad(st, t0, t1, b1, b0, col)
		st.set_color(col); st.add_vertex(top_c)
		st.set_color(col); st.add_vertex(t1)
		st.set_color(col); st.add_vertex(t0)
		st.set_color(col); st.add_vertex(bot_c)
		st.set_color(col); st.add_vertex(b0)
		st.set_color(col); st.add_vertex(b1)
