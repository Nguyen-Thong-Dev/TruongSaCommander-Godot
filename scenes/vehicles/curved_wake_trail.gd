extends MeshInstance3D
class_name CurvedWakeTrail

## World-Space Curved Vessel Wake Ribbon (Strict 1 DC, 0 External Textures, 0 Heap Alloc in update_trail)
## - Pre-allocated 48-sample circular ring buffer & constant-size triangle-strip ArrayMesh
## - Anchored via top_level global_position at live stern XZ (safe frustum culling even 2+ km offshore)
## - Wave-conforming vertices hugging OceanPhysics 6-wave Gerstner crests & troughs
## - Procedural pure-ALU aerated stern prop-wash core + dual crisp Kelvin V-wake outer foam arms

const MAX_PTS: int = 48
const VERT_COUNT: int = MAX_PTS * 2
const INDEX_COUNT: int = (MAX_PTS - 1) * 6
const PARAM_TIME: StringName = &"u_time"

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

# Pre-allocated constant-size mesh buffers (zero per-frame heap allocations)
var _verts: PackedVector3Array = PackedVector3Array()
var _uvs: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
var _indices: PackedInt32Array = PackedInt32Array()
var _mesh_arrays: Array = []

# Owned GPU resources (released cleanly in _exit_tree)
var _arr_mesh: ArrayMesh = null
var _shader: Shader = null
var _mat: ShaderMaterial = null
var _ocean_physics: Node = null
var _time_sec: float = 0.0
var _mesh_ready: bool = false


func _init() -> void:
	name = "CurvedWakeTrail"
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 180.0
	visibility_range_end = 520.0
	visible = false

	_ring_pos_xz.resize(MAX_PTS)
	_ring_right_xz.resize(MAX_PTS)
	_ring_age.resize(MAX_PTS)
	_ring_width.resize(MAX_PTS)
	_ring_intensity.resize(MAX_PTS)
	_ring_drift.resize(MAX_PTS)
	_ring_u_dist.resize(MAX_PTS)

	_verts.resize(VERT_COUNT)
	_uvs.resize(VERT_COUNT)
	_colors.resize(VERT_COUNT)
	_indices.resize(INDEX_COUNT)

	for i in range(MAX_PTS - 1):
		var v0 := i * 2
		var v1 := v0 + 1
		var v2 := v0 + 2
		var v3 := v0 + 3
		var idx := i * 6
		_indices[idx] = v0
		_indices[idx + 1] = v1
		_indices[idx + 2] = v2
		_indices[idx + 3] = v1
		_indices[idx + 4] = v3
		_indices[idx + 5] = v2

	_mesh_arrays.resize(Mesh.ARRAY_MAX)
	_mesh_arrays[Mesh.ARRAY_INDEX] = _indices


func _ready() -> void:
	top_level = true
	global_rotation = Vector3.ZERO
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_ensure_mesh_ready()


func _exit_tree() -> void:
	visible = false
	if _arr_mesh != null:
		_arr_mesh.clear_surfaces()
	mesh = null
	material_override = null
	_arr_mesh = null
	_mat = null
	_shader = null
	_ocean_physics = null
	_mesh_ready = false
	_count = 0
	_mesh_arrays.clear()
	_verts.clear()
	_uvs.clear()
	_colors.clear()
	_indices.clear()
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


func clear_trail() -> void:
	_count = 0
	_head_slot = 0
	visible = false
	if _arr_mesh != null and _arr_mesh.get_surface_count() > 0:
		_arr_mesh.clear_surfaces()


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
	if dt <= 0.0 or _ring_pos_xz.size() < MAX_PTS:
		return
	if not _mesh_ready:
		_ensure_mesh_ready()
	if _ocean_physics == null and is_inside_tree():
		_ocean_physics = get_node_or_null("/root/OceanPhysics")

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

	# 1. Age existing ring samples
	var start_age_k := 1 if emitting else 0
	for k in range(start_age_k, _count):
		var slot := (_head_slot + k) % MAX_PTS
		_ring_age[slot] += dt_c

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

	# 3. Expire faded tail samples
	var min_keep := 2 if emitting else 0
	while _count > min_keep:
		var tail_slot := (_head_slot + _count - 1) % MAX_PTS
		if _ring_age[tail_slot] >= _fade_time_sec:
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

	# 5. Rebuild fixed-size ribbon mesh in-place (0 heap allocations)
	_rebuild_ribbon_mesh(anchor_xz)
	if _mat != null:
		_mat.set_shader_parameter(PARAM_TIME, _time_sec)
	visible = true


func _rebuild_ribbon_mesh(anchor_xz: Vector2) -> void:
	# Release Array references to Packed*Arrays before in-place writes to guarantee zero CoW clones
	_mesh_arrays[Mesh.ARRAY_VERTEX] = null
	_mesh_arrays[Mesh.ARRAY_TEX_UV] = null
	_mesh_arrays[Mesh.ARRAY_COLOR] = null

	var inv_fade := 1.0 / _fade_time_sec
	var inv_max_dist := 1.0 / maxf(_step_dist_m * float(MAX_PTS - 1), 1.0)
	var head_u_dist := _ring_u_dist[_head_slot]
	var width_span := _max_half_width - _base_half_width
	var last_cx := 0.0
	var last_cy := 0.14
	var last_cz := 0.0
	var last_u := 0.0

	var prev_y_l := 0.14
	var prev_y_r := 0.14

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
		var rx := p_xz.x + r_xz.x * hw
		var rz := p_xz.y + r_xz.y * hw

		# Wave height conformity: dual-edge sampling near stern & even far rings; odd far rings use centerline+tilt
		var y_lift := 0.14 + life_t * 0.08
		var yl := y_lift
		var yr := y_lift
		if _ocean_physics != null:
			if k < 12 or (k & 1) == 0 or k == _count - 1:
				yl = float(_ocean_physics.sample_wave_height(lx, lz)) + y_lift
				yr = float(_ocean_physics.sample_wave_height(rx, rz)) + y_lift
				prev_y_l = yl
				prev_y_r = yr
			else:
				var yc: float = float(_ocean_physics.sample_wave_height(p_xz.x, p_xz.y)) + y_lift
				var tilt := (prev_y_r - prev_y_l) * 0.45
				yl = yc - tilt
				yr = yc + tilt

		var v_left := k * 2
		var v_right := v_left + 1
		var local_lx := lx - anchor_xz.x
		var local_lz := lz - anchor_xz.y
		var local_rx := rx - anchor_xz.x
		var local_rz := rz - anchor_xz.y

		_verts[v_left] = Vector3(local_lx, yl, local_lz)
		_verts[v_right] = Vector3(local_rx, yr, local_rz)
		_uvs[v_left] = Vector2(0.0, u_coord)
		_uvs[v_right] = Vector2(1.0, u_coord)

		var head_fade := smoothstep(0.0, 2.4, dist_from_head)
		var tail_fade := 1.0 - smoothstep(0.55, 1.0, life_t)
		var buf_end_fade := 1.0
		if _count == MAX_PTS and k >= MAX_PTS - 4:
			buf_end_fade = clampf(float(MAX_PTS - 1 - k) / 3.0, 0.0, 1.0)
		var stop_head_fade := 1.0 - smoothstep(0.65, 1.0, age_t)
		var alpha_v := clampf(inten * head_fade * tail_fade * buf_end_fade * stop_head_fade, 0.0, 1.0)
		var col := Color(life_t, inten, drift_v, alpha_v)
		_colors[v_left] = col
		_colors[v_right] = col

		last_cx = (local_lx + local_rx) * 0.5
		last_cy = (yl + yr) * 0.5
		last_cz = (local_lz + local_rz) * 0.5
		last_u = u_coord

	# Degenerate unused tail vertices to last centerline point (zero raster area, constant buffer size)
	var deg_pos := Vector3(last_cx, last_cy, last_cz)
	var deg_uv := Vector2(0.5, last_u)
	var deg_col := Color(1.0, 0.0, 0.0, 0.0)
	for k in range(_count, MAX_PTS):
		var v_left := k * 2
		var v_right := v_left + 1
		_verts[v_left] = deg_pos
		_verts[v_right] = deg_pos
		_uvs[v_left] = deg_uv
		_uvs[v_right] = deg_uv
		_colors[v_left] = deg_col
		_colors[v_right] = deg_col

	_mesh_arrays[Mesh.ARRAY_VERTEX] = _verts
	_mesh_arrays[Mesh.ARRAY_TEX_UV] = _uvs
	_mesh_arrays[Mesh.ARRAY_COLOR] = _colors

	_arr_mesh.clear_surfaces()
	_arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _mesh_arrays)

	# Drop extra references immediately so Packed*Arrays stay unique-owned for next frame
	_mesh_arrays[Mesh.ARRAY_VERTEX] = null
	_mesh_arrays[Mesh.ARRAY_TEX_UV] = null
	_mesh_arrays[Mesh.ARRAY_COLOR] = null


func _ensure_mesh_ready() -> void:
	if _mesh_ready:
		return
	_arr_mesh = ArrayMesh.new()
	mesh = _arr_mesh

	_shader = Shader.new()
	_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float u_time = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	float life_t = clamp(COLOR.r, 0.0, 1.0);
	float inten = clamp(COLOR.g, 0.0, 1.0);
	float drift_f = clamp(COLOR.b, 0.0, 1.0);
	float v_alpha = clamp(COLOR.a, 0.0, 1.0);

	float side = abs(UV.x - 0.5);

	// World-anchored cellular foam turbulence (zero external textures)
	vec2 flow_uv1 = vec2(UV.x * 7.5, UV.y * 2.15 + u_time * 0.24);
	vec2 flow_uv2 = vec2(UV.x * 15.0 + 3.1, UV.y * 4.4 - u_time * 0.36);
	float n_coarse = vnoise(flow_uv1);
	float n_fine = vnoise(flow_uv2);
	float foam_cells = n_coarse * 0.58 + n_fine * 0.42;

	// Organic edge jitter so ribbon never reads as a straight geometric strip
	float side_w = side + (n_coarse - 0.5) * (0.032 + 0.045 * life_t);

	// 1. Bright aerated stern prop-wash core (abs(UV.x - 0.5) < 0.22)
	float core_w = 0.20 + 0.06 * life_t + 0.05 * drift_f;
	float core_env = 1.0 - smoothstep(core_w * 0.35, core_w + 0.07, side_w);
	float d_twin = (side_w - 0.085) / 0.045;
	float twin_streak = exp(-(d_twin * d_twin)) * (1.0 - smoothstep(0.0, 0.45, life_t));
	float core_cells = smoothstep(0.24 + life_t * 0.28, 0.78, foam_cells + 0.14 * inten);
	float prop_core = (core_env * (0.45 + 0.55 * core_cells) + twin_streak * 0.38) * (1.0 - life_t * 0.68);

	// 2. Dual crisp Kelvin V-wake outer foam arms (abs(UV.x - 0.5) ~ 0.38..0.46)
	float arm_center = mix(0.39, 0.435, life_t);
	float d_arm = (side_w - arm_center) / (0.048 + 0.022 * life_t);
	float arm_band = exp(-(d_arm * d_arm));
	float div_wave = 0.72 + 0.28 * sin(UV.y * 13.5 - side * 26.0 - u_time * 1.9);
	float arm_cells = smoothstep(0.20 + life_t * 0.25, 0.76, foam_cells * div_wave + 0.12);
	float kelvin_arms = arm_band * (0.48 + 0.52 * arm_cells) * (1.0 - life_t * 0.42);

	// 3. Translucent aerated turquoise wash bed between core and Kelvin V-arms
	float wash_bed = (1.0 - smoothstep(0.34, 0.48, side_w)) * (0.20 + 0.14 * drift_f) * (1.0 - life_t * 0.62) * (0.65 + 0.35 * n_coarse);

	// Lacy wisps as wake ages toward tail
	float tail_dissolve = smoothstep(life_t * 0.52, life_t * 0.52 + 0.36, foam_cells + 0.26);
	float total_foam = clamp((prop_core + kelvin_arms * 1.05 + wash_bed) * mix(1.0, tail_dissolve, life_t * 0.75), 0.0, 1.0);

	// Crisp foam white over pale seafoam-cyan aerated subsurface wash
	float white_mix = clamp((prop_core * 0.92 + kelvin_arms * 1.08) * 1.15, 0.0, 1.0);
	vec3 cyan_wash = vec3(0.68, 0.89, 0.94);
	vec3 foam_white = vec3(0.96, 0.99, 1.0);
	ALBEDO = mix(cyan_wash, foam_white, white_mix);

	float edge_fade = 1.0 - smoothstep(0.43, 0.50, side);
	ALPHA = clamp(total_foam * edge_fade * v_alpha * 0.88, 0.0, 0.88);
}
"""
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.render_priority = 1
	_mat.set_shader_parameter(PARAM_TIME, 0.0)
	material_override = _mat
	_mesh_ready = true
