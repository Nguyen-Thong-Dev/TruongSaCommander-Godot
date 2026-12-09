extends MeshInstance3D
class_name CurvedWakeTrail

## World-Space Curved Vessel Wake Ribbon (Strict 1 DC, 3-Vertex Wave-Draped Strip, 4-Channel Foam Atlas, 0 Heap Alloc)
## - Pre-allocated 48-sample circular ring buffer & constant-size 3-vertex-wide ArrayMesh (in-place GPU region updates)
## - Anchored via top_level global_position at live stern XZ (safe frustum culling even 2+ km offshore)
## - Left-Center-Right wave-conforming vertices hugging OceanPhysics 6-wave Gerstner crests & troughs
## - Surface wind drift & Beaufort-adaptive wake lifetime (B0-B2 crisp long Kelvin wake; B8-B12 shredded surface / 1.5x subsurface)
## - 3-layer physical foam from ocean_foam.png (subsurface turquoise bubbles, eroded lace, raised creamy whitecaps)
## - Live GameState atmospheric lighting (day sunlit cream, golden sunset, cool silver-blue night, horizon haze)

const MAX_PTS: int = 48
const VERT_COUNT: int = MAX_PTS * 3
const INDEX_COUNT: int = (MAX_PTS - 1) * 12
const PARAM_TIME: StringName = &"u_time"
const PARAM_FOAM_TEX: StringName = &"u_foam_tex"
const PARAM_SUN_DIR: StringName = &"u_sun_dir"
const PARAM_SUN_COLOR: StringName = &"u_sun_color"
const PARAM_DAY_FACTOR: StringName = &"u_day_factor"
const PARAM_HORIZON_COLOR: StringName = &"u_horizon_color"
const PARAM_STORM_FACTOR: StringName = &"u_storm_factor"
const PARAM_SUB_PERSIST: StringName = &"u_sub_persist"
const WIDE_CUSTOM_AABB := AABB(Vector3(-240.0, -20.0, -240.0), Vector3(480.0, 40.0, 480.0))

# Shared compiled wake shader across all 13 vessels (prevents duplicate Metal PSOs at boot)
static var _shared_wake_shader: Shader = null


static func clear_caches() -> void:
	_shared_wake_shader = null

# Configurable ribbon shape parameters
var _base_half_width: float = 5.75
var _max_half_width: float = 15.0
var _step_dist_m: float = 3.2
var _fade_time_sec: float = 14.0

# Pre-allocated circular ring buffer (logical k=0 is newest/live head at _head_slot)
var _ring_pos_xz: PackedVector2Array = PackedVector2Array()
var _ring_right_xz: PackedVector2Array = PackedVector2Array()
var _ring_age: PackedFloat32Array = PackedFloat32Array()
var _ring_width: PackedFloat32Array = PackedFloat32Array()
var _ring_intensity: PackedFloat32Array = PackedFloat32Array()
var _ring_drift: PackedFloat32Array = PackedFloat32Array()
var _ring_u_dist: PackedFloat32Array = PackedFloat32Array()
var _head_slot: int = 0
var _count: int = 0

# Pre-allocated constant-size GPU region update buffers (zero per-frame heap/GPU allocations)
var _vertex_bytes: PackedByteArray = PackedByteArray()
var _attrib_bytes: PackedByteArray = PackedByteArray()
var _mesh_rid: RID = RID()
var _v_stride: int = 0
var _a_stride: int = 0
var _v_offset: int = 0
var _col_offset: int = 0
var _uv_offset: int = 0
var _col_is_rgba8: bool = true
var _can_update_regions: bool = false

# Owned GPU resources & cached refs (released cleanly in _exit_tree)
var _arr_mesh: ArrayMesh = null
var _shader: Shader = null
var _mat: ShaderMaterial = null
var _foam_tex: Texture2D = null
var _ocean_physics: Node = null
var _game_state: Node = null
var _time_sec: float = 0.0
var _sub_persist_mul: float = 1.0
var _mesh_ready: bool = false


func _init() -> void:
	name = "CurvedWakeTrail"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 180.0
	visibility_range_end = 520.0
	visible = false

	_ensure_ring_buffers()


func _ensure_ring_buffers() -> void:
	if _ring_pos_xz.size() < MAX_PTS:
		_ring_pos_xz.resize(MAX_PTS)
	if _ring_right_xz.size() < MAX_PTS:
		_ring_right_xz.resize(MAX_PTS)
	if _ring_age.size() < MAX_PTS:
		_ring_age.resize(MAX_PTS)
	if _ring_width.size() < MAX_PTS:
		_ring_width.resize(MAX_PTS)
	if _ring_intensity.size() < MAX_PTS:
		_ring_intensity.resize(MAX_PTS)
	if _ring_drift.size() < MAX_PTS:
		_ring_drift.resize(MAX_PTS)
	if _ring_u_dist.size() < MAX_PTS:
		_ring_u_dist.resize(MAX_PTS)


func _enter_tree() -> void:
	top_level = true
	global_rotation = Vector3.ZERO
	_ensure_ring_buffers()
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_game_state = get_node_or_null("/root/GameState")
	if not _mesh_ready:
		_ensure_mesh_ready()


func _ready() -> void:
	top_level = true
	global_rotation = Vector3.ZERO
	_ensure_ring_buffers()
	if _ocean_physics == null:
		_ocean_physics = get_node_or_null("/root/OceanPhysics")
	if _game_state == null:
		_game_state = get_node_or_null("/root/GameState")
	_ensure_mesh_ready()


func _exit_tree() -> void:
	visible = false
	if _mat != null:
		_mat.set_shader_parameter(PARAM_FOAM_TEX, null)
	if _arr_mesh != null:
		_arr_mesh.clear_surfaces()
	mesh = null
	material_override = null
	_arr_mesh = null
	_mesh_rid = RID()
	_mat = null
	_shader = null
	_foam_tex = null
	_ocean_physics = null
	_game_state = null
	_sub_persist_mul = 1.0
	_mesh_ready = false
	_can_update_regions = false
	_head_slot = 0
	_count = 0
	_vertex_bytes.clear()
	_attrib_bytes.clear()
	_ring_pos_xz.clear()
	_ring_right_xz.clear()
	_ring_age.clear()
	_ring_width.clear()
	_ring_intensity.clear()
	_ring_drift.clear()
	_ring_u_dist.clear()


func configure(
	base_half_width: float = 5.75,
	max_half_width: float = 15.0,
	step_dist_m: float = 3.2,
	fade_time_sec: float = 14.0
) -> void:
	_base_half_width = maxf(base_half_width, 0.5)
	_max_half_width = maxf(max_half_width, _base_half_width)
	_step_dist_m = maxf(step_dist_m, 0.6)
	_fade_time_sec = maxf(fade_time_sec, 1.0)


func set_visibility_range(dist_m: float) -> void:
	visibility_range_end = maxf(dist_m, 80.0)


func clear_trail() -> void:
	_count = 0
	_head_slot = 0
	visible = false


func update_trail(
	dt: float,
	stern_world_xz: Vector2,
	fwd_xz: Vector2,
	right_xz: Vector2,
	speed_mps: float,
	drift_angle_rad: float,
	throttle_abs: float,
	is_active: bool
) -> void:
	if dt <= 0.0:
		return
	if _ring_pos_xz.size() < MAX_PTS:
		_ensure_ring_buffers()
	if not _mesh_ready:
		_ensure_mesh_ready()
	if _ocean_physics == null and is_inside_tree():
		_ocean_physics = get_node_or_null("/root/OceanPhysics")
	if _game_state == null and is_inside_tree():
		_game_state = get_node_or_null("/root/GameState")

	var dt_c := minf(dt, 0.1)
	_time_sec = fmod(_time_sec + dt_c, 10000.0)

	var spd_abs := absf(speed_mps)
	var thr_c := clampf(throttle_abs, 0.0, 1.0)
	var emitting := is_active and (spd_abs > 0.45 or thr_c > 0.15)

	if not emitting and _count == 0:
		if visible:
			visible = false
		return

	var drift_norm := clampf(absf(drift_angle_rad) / 0.24, 0.0, 1.0)
	var live_intensity := clampf(spd_abs / 11.5, 0.0, 1.0) * 0.80 + thr_c * 0.26 + drift_norm * 0.18
	live_intensity = clampf(live_intensity, 0.0, 1.0)
	var live_width := _base_half_width * (1.0 + drift_norm * 0.14)

	# Surface wind drift & Beaufort-adaptive wake aging (0 heap allocations)
	var wind_dir_xz := Vector2.ZERO
	var wind_mps: float = 0.0
	var beaufort: int = 4
	if _game_state != null:
		wind_dir_xz = _game_state.wind_dir_xz
		wind_mps = float(_game_state.wind_speed_kmh) / 3.6
		beaufort = clampi(int(_game_state.wind_beaufort_level), 0, 12)

	var age_rate: float = 1.0
	if beaufort <= 2:
		age_rate = 0.65
	elif beaufort < 8:
		age_rate = lerpf(0.65, 1.80, float(beaufort - 2) / 6.0)
	else:
		age_rate = lerpf(1.80, 2.00, float(beaufort - 8) / 4.0)

	var rough_sea_t: float = clampf(float(beaufort - 5) / 3.0, 0.0, 1.0)
	_sub_persist_mul = lerpf(1.0, 1.5, rough_sea_t)
	var max_age_sec: float = _fade_time_sec * _sub_persist_mul
	var wind_drift_delta := wind_dir_xz * (wind_mps * 0.045 * dt_c)
	var do_wind_drift: bool = (wind_mps > 0.001)

	# 1. Age & downwind-drift existing ring samples
	var start_age_k := 1 if emitting else 0
	for k in range(start_age_k, _count):
		var slot := (_head_slot + k) % MAX_PTS
		_ring_age[slot] += dt_c * age_rate
		if do_wind_drift:
			_ring_pos_xz[slot] += wind_drift_delta

	# 2. Emit / advance live stern anchor when active & moving
	if emitting:
		if _count == 0:
			_head_slot = 0
			var tail_slot := 1
			var init_dir_sign := -1.0 if speed_mps < -0.45 else 1.0
			var init_back := Vector2(
				stern_world_xz.x - fwd_xz.x * (1.1 * init_dir_sign),
				stern_world_xz.y - fwd_xz.y * (1.1 * init_dir_sign)
			)
			_ring_pos_xz[tail_slot] = init_back
			_ring_right_xz[tail_slot] = right_xz
			_ring_age[tail_slot] = 0.05
			_ring_width[tail_slot] = live_width
			_ring_intensity[tail_slot] = live_intensity
			_ring_drift[tail_slot] = drift_norm
			_ring_u_dist[tail_slot] = 0.0

			_ring_pos_xz[_head_slot] = stern_world_xz
			_ring_right_xz[_head_slot] = right_xz
			_ring_age[_head_slot] = 0.0
			_ring_width[_head_slot] = live_width
			_ring_intensity[_head_slot] = live_intensity
			_ring_drift[_head_slot] = drift_norm
			_ring_u_dist[_head_slot] = 1.1
			_count = 2
		else:
			var prev_slot := (_head_slot + 1) % MAX_PTS
			var prev_pos := _ring_pos_xz[prev_slot]
			var dx := stern_world_xz.x - prev_pos.x
			var dz := stern_world_xz.y - prev_pos.y
			var seg_dist := sqrt(dx * dx + dz * dz)

			# Teleport / save-restore jump guard: never stretch wake ribbon across the map
			if seg_dist > 50.0:
				clear_trail()
				return

			var head_right := right_xz
			if seg_dist > 0.35:
				var inv_d := 1.0 / seg_dist
				var dir_x := dx * inv_d
				var dir_z := dz * inv_d
				# Right perpendicular to forward travel direction (dir_x, dir_z) in XZ
				var perp_x := -dir_z
				var perp_z := dir_x
				if perp_x * right_xz.x + perp_z * right_xz.y < 0.0:
					perp_x = -perp_x
					perp_z = -perp_z
				var rx := right_xz.x * 0.52 + perp_x * 0.48
				var rz := right_xz.y * 0.52 + perp_z * 0.48
				var rlen := sqrt(rx * rx + rz * rz)
				if rlen > 0.001:
					head_right = Vector2(rx / rlen, rz / rlen)

			_ring_pos_xz[_head_slot] = stern_world_xz
			_ring_right_xz[_head_slot] = head_right
			_ring_age[_head_slot] = 0.0
			_ring_width[_head_slot] = live_width
			_ring_intensity[_head_slot] = live_intensity
			_ring_drift[_head_slot] = drift_norm
			_ring_u_dist[_head_slot] = _ring_u_dist[prev_slot] + seg_dist

			if seg_dist >= _step_dist_m:
				var committed_u := _ring_u_dist[_head_slot]
				_head_slot = (_head_slot - 1 + MAX_PTS) % MAX_PTS
				if _count < MAX_PTS:
					_count += 1
				_ring_pos_xz[_head_slot] = stern_world_xz
				_ring_right_xz[_head_slot] = head_right
				_ring_age[_head_slot] = 0.0
				_ring_width[_head_slot] = live_width
				_ring_intensity[_head_slot] = live_intensity
				_ring_drift[_head_slot] = drift_norm
				_ring_u_dist[_head_slot] = committed_u

	# 3. Expire faded tail samples (accounts for 1.5x subsurface bubble persistence in rough seas)
	var min_keep := 2 if emitting else 0
	while _count > min_keep:
		var tail_slot := (_head_slot + _count - 1) % MAX_PTS
		if _ring_age[tail_slot] >= max_age_sec:
			_count -= 1
		else:
			break

	if _count < 2:
		clear_trail()
		return

	# 4. Anchor MeshInstance3D at live trail head XZ so AABB & frustum culling stay centered on vessel
	var anchor_xz := _ring_pos_xz[_head_slot]
	if is_inside_tree():
		global_position = Vector3(anchor_xz.x, 0.0, anchor_xz.y)
		global_rotation = Vector3.ZERO
	else:
		position = Vector3(anchor_xz.x, 0.0, anchor_xz.y)
		rotation = Vector3.ZERO

	# 5. Rebuild fixed-size 3-vertex-wide ribbon mesh in-place (0 heap allocations)
	_rebuild_ribbon_mesh(anchor_xz)
	if _mat != null:
		_mat.set_shader_parameter(PARAM_TIME, _time_sec)
		_mat.set_shader_parameter(PARAM_SUB_PERSIST, _sub_persist_mul)
		_sync_atmosphere_uniforms()
	visible = true


func _sync_atmosphere_uniforms() -> void:
	if _mat == null or _game_state == null:
		return
	var sun_dir: Vector3 = _game_state.active_light_direction
	var sun_col: Color = _game_state.light_color
	var day_f: float = float(_game_state.day_factor)
	var horiz_col: Color = _game_state.horizon_color
	var storm_f: float = float(_game_state.storm_factor)
	_mat.set_shader_parameter(PARAM_SUN_DIR, sun_dir)
	_mat.set_shader_parameter(PARAM_SUN_COLOR, sun_col)
	_mat.set_shader_parameter(PARAM_DAY_FACTOR, day_f)
	_mat.set_shader_parameter(PARAM_HORIZON_COLOR, horiz_col)
	_mat.set_shader_parameter(PARAM_STORM_FACTOR, storm_f)


func _rebuild_ribbon_mesh(anchor_xz: Vector2) -> void:
	if not _can_update_regions or not _mesh_rid.is_valid():
		return

	var inv_fade := 1.0 / maxf(_fade_time_sec * _sub_persist_mul, 1.0)
	var inv_max_dist := 1.0 / maxf(_step_dist_m * float(MAX_PTS - 1), 1.0)
	var head_u_dist := _ring_u_dist[_head_slot]
	var width_span := _max_half_width - _base_half_width
	var last_cx := 0.0
	var last_cy := 0.14
	var last_cz := 0.0
	var last_u := 0.0

	for k in range(_count):
		var slot := (_head_slot + k) % MAX_PTS
		var p_xz := _ring_pos_xz[slot]
		var r_xz := _ring_right_xz[slot]
		var age := _ring_age[slot]
		var base_w := _ring_width[slot]
		var inten := _ring_intensity[slot]
		var drift_v := _ring_drift[slot]
		var sample_u_dist := _ring_u_dist[slot]
		var dist_from_head := maxf(head_u_dist - sample_u_dist, 0.0)
		var u_coord := sample_u_dist * 0.10

		var age_t := clampf(age * inv_fade, 0.0, 1.0)
		var dist_t := clampf(dist_from_head * inv_max_dist, 0.0, 1.0)
		var life_t := maxf(age_t, dist_t)

		# Smooth Kelvin V-spread widening with age/distance + extra breadth during hard drifting turns
		var spread := pow(life_t, 0.72)
		var hw := (base_w + width_span * spread) * (1.0 + drift_v * 0.32 * spread)

		var lx := p_xz.x - r_xz.x * hw
		var lz := p_xz.y - r_xz.y * hw
		var cx := p_xz.x
		var cz := p_xz.y
		var rx := p_xz.x + r_xz.x * hw
		var rz := p_xz.y + r_xz.y * hw

		# 3-point wave height conformity (Left - Center - Right) so wide wakes drape over tall crests/troughs
		var y_lift := 0.14 + life_t * 0.08
		var yl := y_lift
		var yc := y_lift
		var yr := y_lift
		if _ocean_physics != null:
			yl = float(_ocean_physics.sample_wave_height(lx, lz)) + y_lift
			yc = float(_ocean_physics.sample_wave_height(cx, cz)) + y_lift
			yr = float(_ocean_physics.sample_wave_height(rx, rz)) + y_lift

		var v_left := k * 3
		var v_center := v_left + 1
		var v_right := v_left + 2
		var local_lx := lx - anchor_xz.x
		var local_lz := lz - anchor_xz.y
		var local_cx := cx - anchor_xz.x
		var local_cz := cz - anchor_xz.y
		var local_rx := rx - anchor_xz.x
		var local_rz := rz - anchor_xz.y

		var vo_l := v_left * _v_stride + _v_offset
		_vertex_bytes.encode_float(vo_l, local_lx)
		_vertex_bytes.encode_float(vo_l + 4, yl)
		_vertex_bytes.encode_float(vo_l + 8, local_lz)

		var vo_c := v_center * _v_stride + _v_offset
		_vertex_bytes.encode_float(vo_c, local_cx)
		_vertex_bytes.encode_float(vo_c + 4, yc)
		_vertex_bytes.encode_float(vo_c + 8, local_cz)

		var vo_r := v_right * _v_stride + _v_offset
		_vertex_bytes.encode_float(vo_r, local_rx)
		_vertex_bytes.encode_float(vo_r + 4, yr)
		_vertex_bytes.encode_float(vo_r + 8, local_rz)

		var head_fade := smoothstep(0.0, 1.1, dist_from_head)
		var tail_fade := 1.0 - smoothstep(0.55, 1.0, life_t)
		var buf_end_fade := 1.0
		if _count == MAX_PTS and k >= MAX_PTS - 4:
			buf_end_fade = clampf(float(MAX_PTS - 1 - k) / 3.0, 0.0, 1.0)
		var stop_head_fade := 1.0 - smoothstep(0.65, 1.0, age_t)
		var alpha_v := clampf(inten * head_fade * tail_fade * buf_end_fade * stop_head_fade, 0.0, 1.0)

		var a_l := v_left * _a_stride
		var a_c := v_center * _a_stride
		var a_r := v_right * _a_stride
		var uo_l := a_l + _uv_offset
		_attrib_bytes.encode_float(uo_l, 0.0)
		_attrib_bytes.encode_float(uo_l + 4, u_coord)
		var uo_c := a_c + _uv_offset
		_attrib_bytes.encode_float(uo_c, 0.5)
		_attrib_bytes.encode_float(uo_c + 4, u_coord)
		var uo_r := a_r + _uv_offset
		_attrib_bytes.encode_float(uo_r, 1.0)
		_attrib_bytes.encode_float(uo_r + 4, u_coord)

		var co_l := a_l + _col_offset
		var co_c := a_c + _col_offset
		var co_r := a_r + _col_offset
		if _col_is_rgba8:
			var cr := clampi(int(roundf(life_t * 255.0)), 0, 255)
			var cg := clampi(int(roundf(inten * 255.0)), 0, 255)
			var cb := clampi(int(roundf(drift_v * 255.0)), 0, 255)
			var ca := clampi(int(roundf(alpha_v * 255.0)), 0, 255)
			_attrib_bytes.encode_u8(co_l, cr)
			_attrib_bytes.encode_u8(co_l + 1, cg)
			_attrib_bytes.encode_u8(co_l + 2, cb)
			_attrib_bytes.encode_u8(co_l + 3, ca)
			_attrib_bytes.encode_u8(co_c, cr)
			_attrib_bytes.encode_u8(co_c + 1, cg)
			_attrib_bytes.encode_u8(co_c + 2, cb)
			_attrib_bytes.encode_u8(co_c + 3, ca)
			_attrib_bytes.encode_u8(co_r, cr)
			_attrib_bytes.encode_u8(co_r + 1, cg)
			_attrib_bytes.encode_u8(co_r + 2, cb)
			_attrib_bytes.encode_u8(co_r + 3, ca)
		else:
			_attrib_bytes.encode_float(co_l, life_t)
			_attrib_bytes.encode_float(co_l + 4, inten)
			_attrib_bytes.encode_float(co_l + 8, drift_v)
			_attrib_bytes.encode_float(co_l + 12, alpha_v)
			_attrib_bytes.encode_float(co_c, life_t)
			_attrib_bytes.encode_float(co_c + 4, inten)
			_attrib_bytes.encode_float(co_c + 8, drift_v)
			_attrib_bytes.encode_float(co_c + 12, alpha_v)
			_attrib_bytes.encode_float(co_r, life_t)
			_attrib_bytes.encode_float(co_r + 4, inten)
			_attrib_bytes.encode_float(co_r + 8, drift_v)
			_attrib_bytes.encode_float(co_r + 12, alpha_v)

		last_cx = local_cx
		last_cy = yc
		last_cz = local_cz
		last_u = u_coord

	# Degenerate unused tail vertices to last centerline point (zero raster area, constant buffer size)
	for k in range(_count, MAX_PTS):
		var v_left := k * 3
		var v_center := v_left + 1
		var v_right := v_left + 2

		var vo_l := v_left * _v_stride + _v_offset
		_vertex_bytes.encode_float(vo_l, last_cx)
		_vertex_bytes.encode_float(vo_l + 4, last_cy)
		_vertex_bytes.encode_float(vo_l + 8, last_cz)
		var vo_c := v_center * _v_stride + _v_offset
		_vertex_bytes.encode_float(vo_c, last_cx)
		_vertex_bytes.encode_float(vo_c + 4, last_cy)
		_vertex_bytes.encode_float(vo_c + 8, last_cz)
		var vo_r := v_right * _v_stride + _v_offset
		_vertex_bytes.encode_float(vo_r, last_cx)
		_vertex_bytes.encode_float(vo_r + 4, last_cy)
		_vertex_bytes.encode_float(vo_r + 8, last_cz)

		var a_l := v_left * _a_stride
		var a_c := v_center * _a_stride
		var a_r := v_right * _a_stride
		var uo_l := a_l + _uv_offset
		_attrib_bytes.encode_float(uo_l, 0.5)
		_attrib_bytes.encode_float(uo_l + 4, last_u)
		var uo_c := a_c + _uv_offset
		_attrib_bytes.encode_float(uo_c, 0.5)
		_attrib_bytes.encode_float(uo_c + 4, last_u)
		var uo_r := a_r + _uv_offset
		_attrib_bytes.encode_float(uo_r, 0.5)
		_attrib_bytes.encode_float(uo_r + 4, last_u)

		var co_l := a_l + _col_offset
		var co_c := a_c + _col_offset
		var co_r := a_r + _col_offset
		if _col_is_rgba8:
			_attrib_bytes.encode_u8(co_l, 255)
			_attrib_bytes.encode_u8(co_l + 1, 0)
			_attrib_bytes.encode_u8(co_l + 2, 0)
			_attrib_bytes.encode_u8(co_l + 3, 0)
			_attrib_bytes.encode_u8(co_c, 255)
			_attrib_bytes.encode_u8(co_c + 1, 0)
			_attrib_bytes.encode_u8(co_c + 2, 0)
			_attrib_bytes.encode_u8(co_c + 3, 0)
			_attrib_bytes.encode_u8(co_r, 255)
			_attrib_bytes.encode_u8(co_r + 1, 0)
			_attrib_bytes.encode_u8(co_r + 2, 0)
			_attrib_bytes.encode_u8(co_r + 3, 0)
		else:
			_attrib_bytes.encode_float(co_l, 1.0)
			_attrib_bytes.encode_float(co_l + 4, 0.0)
			_attrib_bytes.encode_float(co_l + 8, 0.0)
			_attrib_bytes.encode_float(co_l + 12, 0.0)
			_attrib_bytes.encode_float(co_c, 1.0)
			_attrib_bytes.encode_float(co_c + 4, 0.0)
			_attrib_bytes.encode_float(co_c + 8, 0.0)
			_attrib_bytes.encode_float(co_c + 12, 0.0)
			_attrib_bytes.encode_float(co_r, 1.0)
			_attrib_bytes.encode_float(co_r + 4, 0.0)
			_attrib_bytes.encode_float(co_r + 8, 0.0)
			_attrib_bytes.encode_float(co_r + 12, 0.0)

	# In-place GPU buffer updates (0 surface rebuilds, 0 heap/GPU reallocations)
	RenderingServer.mesh_surface_update_vertex_region(_mesh_rid, 0, 0, _vertex_bytes)
	RenderingServer.mesh_surface_update_attribute_region(_mesh_rid, 0, 0, _attrib_bytes)


func _ensure_mesh_ready() -> void:
	if _mesh_ready:
		return
	_arr_mesh = ArrayMesh.new()

	var init_verts := PackedVector3Array()
	var init_uvs := PackedVector2Array()
	var init_colors := PackedColorArray()
	var init_indices := PackedInt32Array()
	init_verts.resize(VERT_COUNT)
	init_uvs.resize(VERT_COUNT)
	init_colors.resize(VERT_COUNT)
	init_indices.resize(INDEX_COUNT)
	init_verts.fill(Vector3.ZERO)
	init_verts[0] = Vector3(-1.0, 0.0, -1.0)
	init_verts[1] = Vector3(0.0, 0.05, 0.0)
	init_verts[2] = Vector3(1.0, 0.1, 1.0)
	init_uvs.fill(Vector2(0.5, 0.0))
	init_colors.fill(Color(1.0, 0.0, 0.0, 0.0))
	for i in range(MAX_PTS - 1):
		var l0 := i * 3
		var c0 := l0 + 1
		var r0 := l0 + 2
		var l1 := l0 + 3
		var c1 := l0 + 4
		var r1 := l0 + 5
		var idx := i * 12
		# Left-Center triangle strip quad
		init_indices[idx] = l0
		init_indices[idx + 1] = c0
		init_indices[idx + 2] = l1
		init_indices[idx + 3] = c0
		init_indices[idx + 4] = c1
		init_indices[idx + 5] = l1
		# Center-Right triangle strip quad
		init_indices[idx + 6] = c0
		init_indices[idx + 7] = r0
		init_indices[idx + 8] = c1
		init_indices[idx + 9] = r0
		init_indices[idx + 10] = r1
		init_indices[idx + 11] = c1

	var init_arrays: Array = []
	init_arrays.resize(Mesh.ARRAY_MAX)
	init_arrays[Mesh.ARRAY_VERTEX] = init_verts
	init_arrays[Mesh.ARRAY_TEX_UV] = init_uvs
	init_arrays[Mesh.ARRAY_COLOR] = init_colors
	init_arrays[Mesh.ARRAY_INDEX] = init_indices

	# Allocate GPU surface ONCE ONLY with dynamic update hint & wide static AABB (never rebuild per frame)
	_arr_mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES,
		init_arrays,
		[],
		{},
		Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE
	)
	_arr_mesh.custom_aabb = WIDE_CUSTOM_AABB
	custom_aabb = WIDE_CUSTOM_AABB
	mesh = _arr_mesh

	_mesh_rid = _arr_mesh.get_rid()
	_can_update_regions = false
	if _arr_mesh.get_surface_count() > 0 and _mesh_rid.is_valid():
		var surf_fmt: int = _arr_mesh.surface_get_format(0)
		var v_count: int = _arr_mesh.surface_get_array_len(0)
		var is_compressed: bool = (surf_fmt & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES) != 0
		var has_nrm_or_tan: bool = (surf_fmt & (Mesh.ARRAY_FORMAT_NORMAL | Mesh.ARRAY_FORMAT_TANGENT)) != 0
		var has_req_arrays: bool = (
			(surf_fmt & Mesh.ARRAY_FORMAT_VERTEX) != 0
			and (surf_fmt & Mesh.ARRAY_FORMAT_COLOR) != 0
			and (surf_fmt & Mesh.ARRAY_FORMAT_TEX_UV) != 0
		)
		_v_stride = RenderingServer.mesh_surface_get_format_vertex_stride(surf_fmt, v_count)
		_a_stride = RenderingServer.mesh_surface_get_format_attribute_stride(surf_fmt, v_count)
		_v_offset = RenderingServer.mesh_surface_get_format_offset(surf_fmt, v_count, RenderingServer.ARRAY_VERTEX)
		_col_offset = RenderingServer.mesh_surface_get_format_offset(surf_fmt, v_count, RenderingServer.ARRAY_COLOR)
		_uv_offset = RenderingServer.mesh_surface_get_format_offset(surf_fmt, v_count, RenderingServer.ARRAY_TEX_UV)

		var col_bytes: int = 0
		var uv_bytes: int = 0
		if _a_stride > 0 and _col_offset >= 0 and _uv_offset >= 0 and _col_offset < _a_stride and _uv_offset < _a_stride:
			if _uv_offset > _col_offset:
				col_bytes = _uv_offset - _col_offset
				uv_bytes = _a_stride - _uv_offset
			elif _col_offset > _uv_offset:
				uv_bytes = _col_offset - _uv_offset
				col_bytes = _a_stride - _col_offset

		var expected_v_bytes: int = _v_stride * v_count
		var expected_a_bytes: int = _a_stride * v_count
		var layout_ok: bool = (
			has_req_arrays
			and not is_compressed
			and not has_nrm_or_tan
			and v_count == VERT_COUNT
			and _v_stride >= 12
			and _v_offset >= 0
			and (_v_offset + 12) <= _v_stride
			and expected_v_bytes > 0
			and expected_a_bytes > 0
			and (col_bytes == 4 or col_bytes == 16)
			and uv_bytes == 8
		)
		if layout_ok:
			_col_is_rgba8 = (col_bytes == 4)
			_vertex_bytes.resize(expected_v_bytes)
			_attrib_bytes.resize(expected_a_bytes)
			_vertex_bytes.fill(0)
			_attrib_bytes.fill(0)
			_can_update_regions = true

	_foam_tex = WorldBuilderUtils.load_tex("ocean_foam.png")

	if _shared_wake_shader == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D u_foam_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float u_time = 0.0;
uniform vec3 u_sun_dir = vec3(0.85, 0.28, -0.44);
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_horizon_color : source_color = vec3(0.48, 0.68, 0.84);
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;
uniform float u_sub_persist : hint_range(1.0, 1.5) = 1.0;

varying float v_cam_dist;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	v_cam_dist = length(cam_pos - wp);
}

void fragment() {
	float life_t = clamp(COLOR.r, 0.0, 1.0);
	float inten = clamp(COLOR.g, 0.0, 1.0);
	float drift_f = clamp(COLOR.b, 0.0, 1.0);
	float v_alpha = clamp(COLOR.a, 0.0, 1.0);
	float sub_persist = clamp(u_sub_persist, 1.0, 1.5);
	float surf_life = clamp(life_t * sub_persist, 0.0, 1.0);
	float rough_shred_w = clamp((sub_persist - 1.0) * 2.0, 0.0, 1.0);
	float surf_shred_fade = mix(1.0, 1.0 - smoothstep(0.62, 1.0, surf_life), rough_shred_w);

	float side = abs(UV.x - 0.5);

	// Two flow-scrolled non-resonant rotated samples of 4-channel ocean_foam.png
	// R = dense creamy whitecap, G = organic eroded lace, B = subsurface bubble cloud, A = micro-bubbles/height
	mat2 rot_b = mat2(vec2(0.80, -0.60), vec2(0.60, 0.80));
	vec2 uv_a = vec2((UV.x - 0.5) * 2.55, UV.y * 0.72 + u_time * 0.055);
	vec2 base_b = vec2((UV.x - 0.5) * 5.10, UV.y * 1.48 + u_time * 0.095);
	vec2 uv_b = rot_b * base_b + vec2(0.37, -0.21);

	vec4 f_a = texture(u_foam_tex, uv_a);
	vec4 f_b = texture(u_foam_tex, uv_b);

	float foam_thick_tex = clamp(f_a.r * 0.58 + f_b.r * 0.42, 0.0, 1.0);
	float foam_lace_tex = clamp(f_a.g * 0.54 + f_b.g * 0.46, 0.0, 1.0);
	float foam_sub_tex = clamp(f_a.b * 0.62 + f_b.b * 0.38, 0.0, 1.0);
	float foam_h_tex = clamp(f_a.a * 0.56 + f_b.a * 0.44, 0.0, 1.0);

	// Organic edge warp from foam atlas so ribbon never reads as a geometric strip
	float side_w = side + (foam_sub_tex - 0.5) * (0.045 + 0.052 * life_t) + (foam_lace_tex - 0.5) * 0.020;

	// Shared hydrodynamic wake envelopes (subsurface persists 1.5x longer than shredded surface foam in B8-B12)
	float twin_off = mix(0.082, 0.132, life_t) + drift_f * 0.032;
	float d_twin = (side_w - twin_off) / (0.064 + 0.044 * life_t);
	float twin_vortex = exp(-(d_twin * d_twin)) * (1.0 - smoothstep(0.0, 0.84, life_t));
	float twin_vortex_surf = exp(-(d_twin * d_twin)) * (1.0 - smoothstep(0.0, 0.84, surf_life));

	float arm_center = mix(0.382, 0.435, life_t);
	float d_arm = (side_w - arm_center) / (0.048 + 0.026 * life_t);
	float arm_band = exp(-(d_arm * d_arm));
	float div_wave = 0.76 + 0.24 * sin(UV.y * 12.0 - side * 24.0 - u_time * 1.85);

	// Layer 1: Subsurface aerated turquoise bubble cloud (foam.b)
	// Twin aerated propeller vortex streams glowing softly below water, persisting 1.5x longer in rough seas
	float core_sub_w = 0.27 + 0.10 * life_t + 0.06 * drift_f;
	float core_sub = (1.0 - smoothstep(core_sub_w * 0.44, core_sub_w + 0.14, side_w)) * (1.0 - life_t * 0.50);
	float d_arm_sub = (side_w - arm_center) / (0.078 + 0.036 * life_t);
	float arm_sub = exp(-(d_arm_sub * d_arm_sub)) * (1.0 - life_t * 0.46) * 0.68;
	float sub_env = clamp((core_sub * 0.66 + twin_vortex * 0.80 + arm_sub * 0.55) * (0.80 + 0.26 * drift_f), 0.0, 1.0);
	float layer_sub = clamp(sub_env * (0.38 + 0.62 * foam_sub_tex), 0.0, 0.92);

	// Layer 2: Organic eroded foam lace (foam.g via smoothstep erosion, shredded faster by B8-B12 seas)
	float kelvin_env = arm_band * div_wave * (1.0 - surf_life * 0.42);
	float core_lace_w = 0.21 + 0.07 * surf_life + 0.05 * drift_f;
	float core_lace_env = (1.0 - smoothstep(core_lace_w * 0.30, core_lace_w + 0.09, side_w)) * (1.0 - surf_life * 0.56) + twin_vortex_surf * 0.34;
	float lace_env = clamp(max(kelvin_env * 1.06, core_lace_env * 0.92), 0.0, 1.0);
	float erode_t = clamp(mix(0.76, 0.16, lace_env) + surf_life * 0.22, 0.12, 0.84);
	float layer_lace = smoothstep(erode_t, erode_t + 0.16, foam_lace_tex) * smoothstep(0.05, 0.24, lace_env) * surf_shred_fade;

	// Layer 3: Dense creamy whitecap (foam.r + foam.a, shredded faster by B8-B12 seas)
	float prop_thick_env = (1.0 - smoothstep(0.05, 0.19 + 0.04 * drift_f, side_w)) * (1.0 - smoothstep(0.04, 0.56, surf_life));
	prop_thick_env = clamp(prop_thick_env + twin_vortex_surf * 0.50 * (1.0 - smoothstep(0.0, 0.44, surf_life)), 0.0, 1.0);
	float arm_thick_env = arm_band * div_wave * (1.0 - smoothstep(0.10, 0.70, surf_life)) * 0.88;
	float thick_env = clamp(max(prop_thick_env, arm_thick_env) * (0.68 + 0.32 * inten), 0.0, 1.0);
	float thick_thresh = mix(0.68, 0.18, thick_env);
	float layer_thick = smoothstep(thick_thresh, thick_thresh + 0.26, foam_thick_tex * 0.78 + foam_h_tex * 0.22) * smoothstep(0.14, 0.42, thick_env) * surf_shred_fade;

	// Directional micro-relief shading from u_sun_dir & foam.a (computed in uniform control flow!)
	vec3 active_l_world = (dot(u_sun_dir, u_sun_dir) > 1e-6) ? normalize(u_sun_dir) : vec3(0.85, 0.28, -0.44);
	active_l_world = normalize(vec3(active_l_world.x, max(active_l_world.y, 0.16), active_l_world.z));
	vec3 active_l_view = normalize((VIEW_MATRIX * vec4(active_l_world, 0.0)).xyz);
	float foam_elev = foam_h_tex * (layer_thick * 0.88 + layer_lace * 0.28);
	float bevel_fade = 1.0 - smoothstep(22.0, 125.0, v_cam_dist);
	float df_x = dFdx(foam_elev);
	float df_y = dFdy(foam_elev);
	float bevel_dot = clamp((-df_x * active_l_view.x + df_y * active_l_view.y) * (18.0 * bevel_fade), -0.34, 0.34);
	float sun_elev_lit = clamp(active_l_world.y * 0.55 + 0.45, 0.36, 1.0);
	float foam_shade = clamp(sun_elev_lit * 0.62 + (0.58 + bevel_dot) * 0.38 + (foam_h_tex - 0.5) * 0.18 * layer_thick, 0.22, 1.12);

	// Linear-calibrated atmospheric lighting (unshaded -> matches PBR ocean foam day, sunset, storm & night!)
	vec3 sub_day = mix(vec3(0.045, 0.31, 0.34), vec3(0.11, 0.48, 0.49), 0.45 + 0.35 * inten);
	vec3 sub_day_lit = sub_day * mix(vec3(1.0), u_sun_color * 0.55 + vec3(0.45), 0.40);
	vec3 sub_night = vec3(0.008, 0.028, 0.052);
	vec3 sub_col = mix(sub_night, sub_day_lit, u_day_factor) * (1.0 - u_storm_factor * 0.28);

	vec3 day_lit = mix(vec3(0.76, 0.78, 0.77), u_sun_color * 0.88 + vec3(0.08, 0.08, 0.07), 0.56);
	vec3 night_lit = vec3(0.036, 0.062, 0.112) + u_sun_color * 0.022;
	vec3 foam_lit = mix(night_lit, day_lit, u_day_factor);

	vec3 day_shadow = mix(vec3(0.24, 0.34, 0.44), u_horizon_color * 0.72 + vec3(0.05, 0.08, 0.11), 0.42);
	vec3 night_shadow = vec3(0.012, 0.024, 0.048);
	vec3 foam_shadow = mix(night_shadow, day_shadow, u_day_factor);

	vec3 storm_tint = mix(vec3(1.0), vec3(0.76, 0.82, 0.88), u_storm_factor * 0.48);
	vec3 lace_col = mix(foam_shadow, foam_lit, clamp(foam_shade * 0.82 + 0.14, 0.0, 1.0)) * storm_tint;
	vec3 thick_col = mix(foam_shadow, foam_lit * 1.08, clamp(foam_shade, 0.0, 1.0)) * storm_tint;

	// Composite 3 physical foam layers
	float a_sub = layer_sub * 0.60;
	float a_lace = layer_lace * 0.80;
	float a_thick = layer_thick * 0.92;

	vec3 col = sub_col;
	float lace_blend = clamp(a_lace * 0.88 + (a_lace / max(a_sub + a_lace, 1e-4)) * 0.22, 0.0, 1.0);
	col = mix(col, lace_col, lace_blend * smoothstep(0.01, 0.08, a_lace));
	col = mix(col, thick_col, clamp(a_thick * 1.05, 0.0, 1.0));

	// Smooth distance atmospheric haze toward u_horizon_color
	float dist_haze = smoothstep(220.0, 1800.0, v_cam_dist) * 0.40 + smoothstep(2600.0, 10800.0, v_cam_dist) * 0.56;
	float storm_haze = smoothstep(180.0, 1500.0, v_cam_dist) * u_storm_factor * 0.46;
	float total_haze = clamp(max(dist_haze, storm_haze), 0.0, 0.92);
	col = mix(col, u_horizon_color, total_haze);

	float edge_fade = 1.0 - smoothstep(0.42, 0.50, side);
	float combined_alpha = clamp(max(a_thick, max(a_lace, a_sub)), 0.0, 0.92);
	float night_alpha_mul = mix(0.78, 1.0, u_day_factor);
	ALBEDO = col;
	ALPHA = clamp(combined_alpha * edge_fade * v_alpha * night_alpha_mul * (1.0 - total_haze * 0.52), 0.0, 0.90);
}
"""
		_shared_wake_shader = sh
	_shader = _shared_wake_shader
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.render_priority = 1
	_mat.set_shader_parameter(PARAM_TIME, 0.0)
	_mat.set_shader_parameter(PARAM_SUB_PERSIST, 1.0)
	if _foam_tex != null:
		_mat.set_shader_parameter(PARAM_FOAM_TEX, _foam_tex)
	_sync_atmosphere_uniforms()
	material_override = _mat
	_mesh_ready = true
