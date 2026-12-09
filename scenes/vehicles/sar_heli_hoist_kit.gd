extends Node3D
class_name SarHeliHoistKit

## V11.0.0 — Maritime SAR Rescue Hoist Kit, Exterior SAR Equipment & Rotor Downwash VFX
## Attaches directly to _hull_root of HelicopterEC225 ("sar_island") & DK1ResupplyHeli ("navy_vn8618").
## Metal iOS 30/60 FPS Guardrails:
## - Strictly 2 Draw Calls idle (SarGearMesh + SlidingRescueDoor), 4 Draw Calls active hoist
##   (+ temporary sea downwash ring/spray when low hover < 26m over water & night/storm volumetric searchlight).
## - ZERO dynamic outdoor OmniLight3D / SpotLight3D; cast_shadow = OFF on all meshes & particles; 0 shader discard.
## - Wind-coupled 6-segment steel hoist cable (ImmediateMesh, zero per-frame allocations) clamped <= 12 deg.
## - Complete resource & static cache cleanup in _exit_tree() -> 0 ObjectDB leaks.

signal hoist_state_changed(state_name: String)
signal hoist_completed()

enum HoistState {
	IDLE,
	OPENING_DOOR,
	LOWERING,
	SECURING_VICTIM,
	RAISING,
	CLOSING_DOOR,
	COMPLETE,
}

const HOIST_BASE_LOCAL := Vector3(1.38, 2.38, -0.35)
const HOIST_TIP_LOCAL := Vector3(1.95, 2.48, -0.35)
const DOOR_CLOSED_LOCAL := Vector3(1.205, 1.88, -0.90)
const DOOR_SLIDE_DIST_M: float = 1.35
const SEARCHLIGHT_ORIGIN_LOCAL := Vector3(0.0, 0.56, -5.10)

const DOOR_ANIM_SEC: float = 1.4
const LOWER_DURATION_SEC: float = 7.5
const SECURE_DURATION_SEC: float = 3.5
const RAISE_DURATION_SEC: float = 7.5
const MAX_CABLE_LEN_M: float = 22.0
const MIN_CABLE_LEN_M: float = 1.2
const CABLE_SEGMENTS: int = 6
const MAX_WIND_TILT_RAD: float = 0.20943951 # deg_to_rad(12.0)
const DOWNWASH_MAX_AGL_M: float = 26.0
const DOWNWASH_RING_RADIUS_M: float = 9.5
const SPRAY_PARTICLE_AMOUNT: int = 40      # <= 48 guardrail

static var _live_instances: int = 0
static var _gear_mesh_cache: Dictionary = {}   # key -> ArrayMesh
static var _door_mesh_cache: Dictionary = {}   # livery_id -> ArrayMesh
static var _swimmer_empty_mesh: ArrayMesh = null
static var _swimmer_victim_mesh: ArrayMesh = null
static var _cached_pbr_mat: StandardMaterial3D = null
static var _cached_cable_mat: StandardMaterial3D = null
static var _cached_searchlight_mesh: CylinderMesh = null
static var _cached_searchlight_mat: ShaderMaterial = null
static var _cached_downwash_quad: PlaneMesh = null
static var _cached_downwash_shader: Shader = null
static var _cached_spray_tex: Texture2D = null
static var _cached_spray_quad: QuadMesh = null
static var _cached_spray_proc_mat: ParticleProcessMaterial = null

var _livery_id: String = "sar_island"
var _include_winch_boom: bool = true
var _is_built: bool = false
var _is_headless: bool = false

var _game_state: Node = null
var _ocean_physics: Node = null

var _state: HoistState = HoistState.IDLE
var _state_t: float = 0.0
var _anim_t: float = 0.0
var _rotor_rpm: float = 0.0
var _door_slide: float = 0.0
var _cable_len: float = 0.0
var _target_cable_len: float = 14.0
var _sea_target_xz: Vector2 = Vector2.ZERO
var _victim_in_basket: bool = false
var _victim_attached_called: bool = false
var _on_victim_attached: Callable = Callable()
var _on_hoist_complete: Callable = Callable()

# Damped pendulum state for wind-driven hoist cable (zero-alloc)
var _swing_ang_x: float = 0.0
var _swing_ang_z: float = 0.0
var _swing_vel_x: float = 0.0
var _swing_vel_z: float = 0.0
var _prev_tip_world: Vector3 = Vector3.ZERO
var _prev_tip_vel: Vector3 = Vector3.ZERO
var _has_prev_tip: bool = false
var _cable_pts: PackedVector3Array = PackedVector3Array()

# Child visual nodes
var _gear_mi: MeshInstance3D = null
var _door_mi: MeshInstance3D = null
var _searchlight_pivot: Node3D = null
var _searchlight_mi: MeshInstance3D = null
var _hoist_world_root: Node3D = null
var _cable_mesh: ImmediateMesh = null
var _cable_mi: MeshInstance3D = null
var _swimmer_basket_mi: MeshInstance3D = null
var _downwash_root: Node3D = null
var _downwash_ring_mi: MeshInstance3D = null
var _downwash_ring_mat: ShaderMaterial = null
var _downwash_particles: GPUParticles3D = null


static func clear_caches() -> void:
	_gear_mesh_cache.clear()
	_door_mesh_cache.clear()
	_swimmer_empty_mesh = null
	_swimmer_victim_mesh = null
	_cached_pbr_mat = null
	_cached_cable_mat = null
	_cached_searchlight_mesh = null
	_cached_searchlight_mat = null
	_cached_downwash_quad = null
	_cached_downwash_shader = null
	_cached_spray_tex = null
	_cached_spray_quad = null
	_cached_spray_proc_mat = null


func _ready() -> void:
	_live_instances += 1
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_cable_pts.resize(CABLE_SEGMENTS + 1)
	if not _is_built:
		_build_kit_nodes()


func _exit_tree() -> void:
	set_process(false)
	_on_victim_attached = Callable()
	_on_hoist_complete = Callable()
	if _cable_mesh != null:
		_cable_mesh.clear_surfaces()
	if _cable_mi != null and is_instance_valid(_cable_mi):
		_cable_mi.mesh = null
		_cable_mi.material_override = null
	if _downwash_particles != null and is_instance_valid(_downwash_particles):
		_downwash_particles.emitting = false
		_downwash_particles.process_material = null
		_downwash_particles.draw_pass_1 = null
	if _downwash_ring_mi != null and is_instance_valid(_downwash_ring_mi):
		_downwash_ring_mi.material_override = null
		_downwash_ring_mi.mesh = null
	_gear_mi = null
	_door_mi = null
	_searchlight_pivot = null
	_searchlight_mi = null
	_hoist_world_root = null
	_cable_mesh = null
	_cable_mi = null
	_swimmer_basket_mi = null
	_downwash_root = null
	_downwash_ring_mi = null
	_downwash_ring_mat = null
	_downwash_particles = null
	_game_state = null
	_ocean_physics = null
	_live_instances = maxi(_live_instances - 1, 0)
	if _live_instances == 0:
		clear_caches()


func setup(livery_id: String = "sar_island", include_winch_boom: bool = true) -> void:
	_livery_id = "navy_vn8618" if livery_id == "navy_vn8618" else "sar_island"
	_include_winch_boom = include_winch_boom
	if _cable_pts.size() != CABLE_SEGMENTS + 1:
		_cable_pts.resize(CABLE_SEGMENTS + 1)
	if _is_built:
		if _gear_mi != null:
			_gear_mi.mesh = _get_or_build_gear_mesh(_livery_id, _include_winch_boom)
		if _door_mi != null:
			_door_mi.mesh = _get_or_build_door_mesh(_livery_id)
	else:
		_build_kit_nodes()


func set_rotor_rpm(rpm: float) -> void:
	_rotor_rpm = clampf(rpm, 0.0, 1.0)


func start_hoist_sequence(
	sea_target_xz: Vector2,
	on_victim_attached: Callable = Callable(),
	on_hoist_complete: Callable = Callable()
) -> bool:
	if is_hoisting():
		return false
	_sea_target_xz = sea_target_xz
	_on_victim_attached = on_victim_attached
	_on_hoist_complete = on_hoist_complete
	_victim_in_basket = false
	_victim_attached_called = false
	_cable_len = 0.0
	_swing_ang_x = 0.0
	_swing_ang_z = 0.0
	_swing_vel_x = 0.0
	_swing_vel_z = 0.0
	_has_prev_tip = false
	if _swimmer_basket_mi != null:
		_swimmer_basket_mi.mesh = _get_or_build_swimmer_basket_mesh(false)
	_set_state(HoistState.OPENING_DOOR)
	return true


func cancel_hoist() -> void:
	_on_victim_attached = Callable()
	_on_hoist_complete = Callable()
	_victim_in_basket = false
	_victim_attached_called = false
	_cable_len = 0.0
	_door_slide = 0.0
	_has_prev_tip = false
	_swing_ang_x = 0.0
	_swing_ang_z = 0.0
	_swing_vel_x = 0.0
	_swing_vel_z = 0.0
	if _door_mi != null:
		_door_mi.position = DOOR_CLOSED_LOCAL
	if _hoist_world_root != null:
		_hoist_world_root.visible = false
	if _cable_mesh != null:
		_cable_mesh.clear_surfaces()
	if _swimmer_basket_mi != null:
		_swimmer_basket_mi.mesh = _get_or_build_swimmer_basket_mesh(false)
	if _searchlight_mi != null:
		_searchlight_mi.visible = false
	if _state != HoistState.IDLE:
		_state = HoistState.IDLE
		_state_t = 0.0
		hoist_state_changed.emit("IDLE")


func is_hoisting() -> bool:
	return _state != HoistState.IDLE and _state != HoistState.COMPLETE


func get_hoist_state() -> int:
	return int(_state)


func get_hoist_state_name() -> String:
	match _state:
		HoistState.OPENING_DOOR:
			return "OPENING_DOOR"
		HoistState.LOWERING:
			return "LOWERING"
		HoistState.SECURING_VICTIM:
			return "SECURING_VICTIM"
		HoistState.RAISING:
			return "RAISING"
		HoistState.CLOSING_DOOR:
			return "CLOSING_DOOR"
		HoistState.COMPLETE:
			return "COMPLETE"
		_:
			return "IDLE"


func get_hoist_tip_world_pos() -> Vector3:
	return to_global(HOIST_TIP_LOCAL)


func get_basket_world_pos() -> Vector3:
	if _cable_pts.size() > CABLE_SEGMENTS and _hoist_world_root != null and _hoist_world_root.visible:
		return _cable_pts[CABLE_SEGMENTS]
	return get_hoist_tip_world_pos()


# ==============================================================================
# 60 HZ ZERO-ALLOC STATE MACHINE, WIND CABLE PHYSICS & DOWNWASH
# ==============================================================================

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0:
		return
	_anim_t += dt
	_state_t += dt

	_tick_hoist_state_machine(dt)
	_tick_searchlight(dt)
	_tick_downwash_vfx(dt)


func _tick_hoist_state_machine(dt: float) -> void:
	var tip_world := to_global(HOIST_TIP_LOCAL)
	var sea_y := _sample_wave_height(_sea_target_xz.x, _sea_target_xz.y)
	var want_max_len := clampf(tip_world.y - (sea_y + 0.55), MIN_CABLE_LEN_M, MAX_CABLE_LEN_M)
	_target_cable_len = want_max_len

	match _state:
		HoistState.IDLE, HoistState.COMPLETE:
			if _door_slide > 0.001:
				_door_slide = move_toward(_door_slide, 0.0, (DOOR_SLIDE_DIST_M / DOOR_ANIM_SEC) * dt)
				if _door_mi != null:
					_door_mi.position = DOOR_CLOSED_LOCAL + Vector3(0.0, 0.0, _door_slide)
			if _hoist_world_root != null and _hoist_world_root.visible:
				_hoist_world_root.visible = false
				if _cable_mesh != null:
					_cable_mesh.clear_surfaces()
			return

		HoistState.OPENING_DOOR:
			var u_open := clampf(_state_t / DOOR_ANIM_SEC, 0.0, 1.0)
			var s_open := u_open * u_open * (3.0 - 2.0 * u_open)
			_door_slide = DOOR_SLIDE_DIST_M * s_open
			if _door_mi != null:
				_door_mi.position = DOOR_CLOSED_LOCAL + Vector3(0.0, 0.0, _door_slide)
			if _hoist_world_root != null:
				_hoist_world_root.visible = false
			if u_open >= 1.0:
				_cable_len = 0.35
				_set_state(HoistState.LOWERING)

		HoistState.LOWERING:
			var u_dn := clampf(_state_t / LOWER_DURATION_SEC, 0.0, 1.0)
			var s_dn := u_dn * u_dn * (3.0 - 2.0 * u_dn)
			_cable_len = lerpf(0.35, _target_cable_len, s_dn)
			_update_cable_and_swimmer(tip_world, sea_y, dt, clampf(u_dn * 1.15, 0.0, 1.0))
			if u_dn >= 1.0:
				_cable_len = _target_cable_len
				_set_state(HoistState.SECURING_VICTIM)

		HoistState.SECURING_VICTIM:
			# Track live sea wave bob smoothly while swimmer straps victim into rescue basket!
			_cable_len = lerpf(_cable_len, _target_cable_len, clampf(dt * 5.0, 0.0, 1.0))
			if not _victim_attached_called and _state_t >= SECURE_DURATION_SEC * 0.50:
				_attach_victim_now()
			_update_cable_and_swimmer(tip_world, sea_y, dt, 1.0)
			if _state_t >= SECURE_DURATION_SEC:
				if not _victim_attached_called:
					_attach_victim_now()
				_set_state(HoistState.RAISING)

		HoistState.RAISING:
			var u_up := clampf(_state_t / RAISE_DURATION_SEC, 0.0, 1.0)
			var s_up := u_up * u_up * (3.0 - 2.0 * u_up)
			_cable_len = lerpf(_target_cable_len, 0.35, s_up)
			_update_cable_and_swimmer(tip_world, sea_y, dt, 0.0)
			if u_up >= 1.0:
				_cable_len = 0.0
				if _hoist_world_root != null:
					_hoist_world_root.visible = false
				if _cable_mesh != null:
					_cable_mesh.clear_surfaces()
				_set_state(HoistState.CLOSING_DOOR)

		HoistState.CLOSING_DOOR:
			var u_cl := clampf(_state_t / DOOR_ANIM_SEC, 0.0, 1.0)
			var s_cl := u_cl * u_cl * (3.0 - 2.0 * u_cl)
			_door_slide = DOOR_SLIDE_DIST_M * (1.0 - s_cl)
			if _door_mi != null:
				_door_mi.position = DOOR_CLOSED_LOCAL + Vector3(0.0, 0.0, _door_slide)
			if u_cl >= 1.0:
				_door_slide = 0.0
				if _door_mi != null:
					_door_mi.position = DOOR_CLOSED_LOCAL
				_set_state(HoistState.COMPLETE)
				var cb := _on_hoist_complete
				_on_hoist_complete = Callable()
				_on_victim_attached = Callable()
				if cb.is_valid():
					cb.call()
				hoist_completed.emit()


func _attach_victim_now() -> void:
	_victim_attached_called = true
	_victim_in_basket = true
	if _swimmer_basket_mi != null:
		_swimmer_basket_mi.mesh = _get_or_build_swimmer_basket_mesh(true)
	if _on_victim_attached.is_valid():
		_on_victim_attached.call()


func _set_state(next_state: HoistState) -> void:
	_state = next_state
	_state_t = 0.0
	hoist_state_changed.emit(get_hoist_state_name())


func _update_cable_and_swimmer(tip_world: Vector3, sea_y: float, dt: float, target_homing: float) -> void:
	if _hoist_world_root == null or _cable_mesh == null:
		return
	if _cable_len <= 0.15:
		_hoist_world_root.visible = false
		return

	_hoist_world_root.visible = true
	_hoist_world_root.global_position = Vector3.ZERO
	_hoist_world_root.global_basis = Basis.IDENTITY

	# 1. Estimate helicopter hoist-tip acceleration for authentic pendulum inertia
	var tip_accel := Vector3.ZERO
	if _has_prev_tip:
		var tip_vel := (tip_world - _prev_tip_world) / maxf(dt, 0.001)
		if tip_vel.length_squared() < 90.0 * 90.0:
			tip_accel = (tip_vel - _prev_tip_vel) / maxf(dt, 0.001)
			tip_accel.x = clampf(tip_accel.x, -8.0, 8.0)
			tip_accel.z = clampf(tip_accel.z, -8.0, 8.0)
			_prev_tip_vel = tip_vel
	else:
		_prev_tip_vel = Vector3.ZERO
		_has_prev_tip = true
	_prev_tip_world = tip_world

	# 2. Sample real v9.0.0 global wind vector -> steady wind lean + gust sway (strictly <= 12 deg!)
	var wind_xz := _sample_wind_vector_mps()
	var wind_spd := wind_xz.length()
	var gust := 1.0 + 0.18 * sin(_anim_t * 1.95) + 0.10 * cos(_anim_t * 3.30)
	var wind_scale := clampf(wind_spd / 22.0, 0.0, 1.0) * MAX_WIND_TILT_RAD * 0.78 * gust
	var wind_dir := (wind_xz / maxf(wind_spd, 0.001)) if wind_spd > 0.05 else Vector2.ZERO
	var eq_ang_x := wind_dir.x * wind_scale
	var eq_ang_z := wind_dir.y * wind_scale

	# Gently guide cable bottom toward exact sea victim within the 12-deg cone when lowering/securing
	if target_homing > 0.01 and _cable_len > 1.0:
		var to_vx := _sea_target_xz.x - tip_world.x
		var to_vz := _sea_target_xz.y - tip_world.z
		var req_ax := atan2(to_vx, _cable_len)
		var req_az := atan2(to_vz, _cable_len)
		eq_ang_x = lerpf(eq_ang_x, clampf(req_ax, -MAX_WIND_TILT_RAD, MAX_WIND_TILT_RAD), target_homing * 0.82)
		eq_ang_z = lerpf(eq_ang_z, clampf(req_az, -MAX_WIND_TILT_RAD, MAX_WIND_TILT_RAD), target_homing * 0.82)

	# Damped harmonic pendulum integration (0 alloc, unconditionally stable at 30-120 Hz)
	var omega_sq := 9.81 / maxf(_cable_len, 2.5)
	var damp := 2.35
	var acc_x := omega_sq * (eq_ang_x - _swing_ang_x) - damp * _swing_vel_x - (tip_accel.x / maxf(_cable_len, 3.0)) * 0.35
	var acc_z := omega_sq * (eq_ang_z - _swing_ang_z) - damp * _swing_vel_z - (tip_accel.z / maxf(_cable_len, 3.0)) * 0.35
	_swing_vel_x += acc_x * dt
	_swing_vel_z += acc_z * dt
	_swing_ang_x += _swing_vel_x * dt
	_swing_ang_z += _swing_vel_z * dt

	# Hard clamp total cable tilt angle strictly <= 12.0 deg (MAX_WIND_TILT_RAD)
	var tilt_mag := sqrt(_swing_ang_x * _swing_ang_x + _swing_ang_z * _swing_ang_z)
	if tilt_mag > MAX_WIND_TILT_RAD:
		var s_lim := MAX_WIND_TILT_RAD / tilt_mag
		_swing_ang_x *= s_lim
		_swing_ang_z *= s_lim
		_swing_vel_x *= 0.65
		_swing_vel_z *= 0.65

	# 3. Compute 7 smooth cable knot points (6 segments) with slight wind catenary bow
	var end_dx := sin(_swing_ang_x) * _cable_len
	var end_dz := sin(_swing_ang_z) * _cable_len
	var end_dy := -sqrt(maxf(_cable_len * _cable_len - end_dx * end_dx - end_dz * end_dz, 0.04))
	var end_world := Vector3(tip_world.x + end_dx, maxf(tip_world.y + end_dy, sea_y + 0.42), tip_world.z + end_dz)
	var bow_amp := clampf(wind_spd * 0.014, 0.0, 0.32) * (_cable_len / MAX_CABLE_LEN_M)

	for i in range(CABLE_SEGMENTS + 1):
		var frac := float(i) / float(CABLE_SEGMENTS)
		var base_p := tip_world.lerp(end_world, frac)
		var bow := sin(frac * PI) * bow_amp
		base_p.x += wind_dir.x * bow
		base_p.z += wind_dir.y * bow
		_cable_pts[i] = base_p

	# 4. Rebuild 6-segment steel cable mesh inside single ImmediateMesh (1 DC, zero heap alloc)
	_rebuild_cable_mesh()

	# 5. Position SAR Swimmer + Rescue Basket (+ Victim when secured) at bottom knot
	if _swimmer_basket_mi != null:
		_swimmer_basket_mi.global_position = _cable_pts[CABLE_SEGMENTS]
		var heli_yaw := global_transform.basis.get_euler(EULER_ORDER_YXZ).y
		var spin_sway := sin(_anim_t * 1.15) * 0.14
		var pitch_tilt := clampf(-_swing_ang_z * 0.65, -0.18, 0.18)
		var roll_tilt := clampf(_swing_ang_x * 0.65, -0.18, 0.18)
		_swimmer_basket_mi.rotation_order = EULER_ORDER_YXZ
		_swimmer_basket_mi.global_rotation = Vector3(pitch_tilt, heli_yaw + spin_sway, roll_tilt)


func _rebuild_cable_mesh() -> void:
	_cable_mesh.clear_surfaces()
	var r := 0.024
	var c_steel := Color(0.72, 0.76, 0.82)
	var c_shade := Color(0.46, 0.50, 0.56)

	_cable_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _get_cable_mat())
	for i in range(CABLE_SEGMENTS):
		var p0 := _cable_pts[i]
		var p1 := _cable_pts[i + 1]
		var seg := p1 - p0
		if seg.length_squared() < 1e-6:
			continue
		var dir := seg.normalized()
		var ref_v := Vector3.RIGHT if absf(dir.x) < 0.85 else Vector3.FORWARD
		var u := dir.cross(ref_v).normalized() * r
		var v := dir.cross(u).normalized() * r

		var a0 := p0 + u
		var a1 := p0 + v
		var a2 := p0 - u
		var a3 := p0 - v
		var b0 := p1 + u
		var b1 := p1 + v
		var b2 := p1 - u
		var b3 := p1 - v

		# 4 faces per segment (8 tris x 6 segs = 48 tris, 1 DC total!)
		_imm_quad(_cable_mesh, a0, a1, b1, b0, c_steel)
		_imm_quad(_cable_mesh, a1, a2, b2, b1, c_shade)
		_imm_quad(_cable_mesh, a2, a3, b3, b2, c_steel)
		_imm_quad(_cable_mesh, a3, a0, b0, b3, c_shade)
	_cable_mesh.surface_end()


static func _imm_quad(imm: ImmediateMesh, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	imm.surface_set_color(col)
	imm.surface_add_vertex(p0)
	imm.surface_set_color(col)
	imm.surface_add_vertex(p1)
	imm.surface_set_color(col)
	imm.surface_add_vertex(p2)
	imm.surface_set_color(col)
	imm.surface_add_vertex(p0)
	imm.surface_set_color(col)
	imm.surface_add_vertex(p2)
	imm.surface_set_color(col)
	imm.surface_add_vertex(p3)


func _tick_searchlight(_dt: float) -> void:
	if _searchlight_mi == null or _searchlight_pivot == null:
		return
	var night_f := float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var storm_f := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var rain_f := float(_game_state.get("rain_factor")) if _game_state != null else 0.0
	var show_beam := is_hoisting() and (night_f > 0.25 or storm_f > 0.30 or rain_f > 0.35)
	if _searchlight_mi.visible != show_beam:
		_searchlight_mi.visible = show_beam
	if not show_beam:
		return

	var orig := _searchlight_pivot.global_position
	var sea_y := _sample_wave_height(_sea_target_xz.x, _sea_target_xz.y)
	var target_w := Vector3(_sea_target_xz.x, sea_y + 0.35, _sea_target_xz.y)
	var diff := target_w - orig
	var dist := diff.length()
	if dist > 1.0:
		var look_dir := diff / dist
		var up_v := Vector3.UP if absf(look_dir.y) < 0.96 else Vector3.FORWARD
		_searchlight_pivot.global_basis = Basis.looking_at(look_dir, up_v)
		var beam_len := clampf(dist + 4.0, 10.0, 48.0)
		_searchlight_mi.scale = Vector3(1.0, beam_len / 32.0, 1.0)
		_searchlight_mi.position = Vector3(0.0, 0.0, -beam_len * 0.5)


func _tick_downwash_vfx(_dt: float) -> void:
	if _downwash_root == null:
		return
	var wpos := global_position
	var over_water := _is_over_open_sea(wpos.x, wpos.z)
	var wave_y := _sample_wave_height(wpos.x, wpos.z) if over_water else 0.0
	var agl := wpos.y - wave_y
	var active := over_water and _rotor_rpm >= 0.55 and agl > 0.5 and agl < DOWNWASH_MAX_AGL_M

	if _downwash_root.visible != active:
		_downwash_root.visible = active
	if _downwash_particles != null and _downwash_particles.emitting != (active and not _is_headless):
		_downwash_particles.emitting = active and not _is_headless
	if not active:
		return

	_downwash_root.global_position = Vector3(wpos.x, wave_y + 0.14, wpos.z)
	_downwash_root.global_basis = Basis.IDENTITY

	var intensity := clampf(1.0 - (agl / DOWNWASH_MAX_AGL_M), 0.0, 1.0) * clampf((_rotor_rpm - 0.45) / 0.55, 0.0, 1.0)
	if _downwash_ring_mat != null:
		_downwash_ring_mat.set_shader_parameter("u_intensity", intensity)
		_downwash_ring_mat.set_shader_parameter("u_time", _anim_t)


func _is_over_open_sea(wx: float, wz: float) -> bool:
	if _ocean_physics != null and is_instance_valid(_ocean_physics):
		if _ocean_physics.has_method("get_normalized_island_t"):
			var t_val := float(_ocean_physics.call("get_normalized_island_t", wx, wz))
			if t_val < 1.02:
				return false
	# Exclude DK1/15 deck footprint (1555, 1315) & Oil Rig deck footprint (220, 2620)
	var dk1_d2 := (wx - 1555.0) * (wx - 1555.0) + (wz - 1315.0) * (wz - 1315.0)
	if dk1_d2 < 18.0 * 18.0:
		return false
	var rig_d2 := (wx - 220.0) * (wx - 220.0) + (wz - 2620.0) * (wz - 2620.0)
	if rig_d2 < 36.0 * 36.0:
		return false
	return true


func _sample_wave_height(wx: float, wz: float) -> float:
	if _ocean_physics != null and is_instance_valid(_ocean_physics):
		if _ocean_physics.has_method("get_wave_height"):
			return float(_ocean_physics.call("get_wave_height", wx, wz))
		if _ocean_physics.has_method("sample_wave_height"):
			return float(_ocean_physics.call("sample_wave_height", wx, wz))
	return 0.0


func _sample_wind_vector_mps() -> Vector2:
	if _ocean_physics != null and is_instance_valid(_ocean_physics):
		if _ocean_physics.has_method("get_wind_vector"):
			var v: Variant = _ocean_physics.call("get_wind_vector")
			if v is Vector2:
				return v as Vector2
			if v is Vector3:
				return Vector2((v as Vector3).x, (v as Vector3).z)
		var wd_v: Variant = _ocean_physics.get("wind_dir")
		if wd_v is Vector2:
			var spd_mps := 6.6
			if _game_state != null and is_instance_valid(_game_state):
				spd_mps = float(_game_state.get("wind_speed_kmh")) / 3.6
			return (wd_v as Vector2) * spd_mps
	if _game_state != null and is_instance_valid(_game_state):
		var wd2_v: Variant = _game_state.get("wind_dir_xz")
		if wd2_v is Vector2:
			return (wd2_v as Vector2) * (float(_game_state.get("wind_speed_kmh")) / 3.6)
	return Vector2(-4.7, 4.7)


# ==============================================================================
# VISUAL ASSEMBLY (2 DC IDLE / 4 DC ACTIVE HOIST, 0 DYNAMIC LIGHTS, 0 DISCARD)
# ==============================================================================

func _build_kit_nodes() -> void:
	_is_built = true

	# 1. Permanent Exterior SAR Equipment Mesh (1 DC: Hoist Boom, Drum, Lamp, Emergency Floats, Liferafts, Doorway Recess)
	_gear_mi = MeshInstance3D.new()
	_gear_mi.name = "SarExteriorGearMesh"
	_gear_mi.mesh = _get_or_build_gear_mesh(_livery_id, _include_winch_boom)
	_gear_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gear_mi.visibility_range_end = 900.0
	_gear_mi.visibility_range_end_margin = 80.0
	_gear_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_gear_mi.set_meta("no_batch", true)
	add_child(_gear_mi)

	# 2. Animated Starboard Sliding Rescue Door (1 DC, slides +1.35m aft during SAR hoist)
	_door_mi = MeshInstance3D.new()
	_door_mi.name = "SlidingRescueDoor"
	_door_mi.mesh = _get_or_build_door_mesh(_livery_id)
	_door_mi.position = DOOR_CLOSED_LOCAL
	_door_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_door_mi.visibility_range_end = 900.0
	_door_mi.visibility_range_end_margin = 80.0
	_door_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_door_mi.set_meta("no_batch", true)
	add_child(_door_mi)

	# 3. Nose Belly Volumetric SAR Searchlight Cone (0 DC idle/daytime, +1 DC night/storm rescue, 0 SpotLight3D!)
	_searchlight_pivot = Node3D.new()
	_searchlight_pivot.name = "SearchlightPivot"
	_searchlight_pivot.position = SEARCHLIGHT_ORIGIN_LOCAL
	add_child(_searchlight_pivot)

	_searchlight_mi = MeshInstance3D.new()
	_searchlight_mi.name = "SearchlightCone"
	_searchlight_mi.mesh = _get_or_build_searchlight_mesh()
	_searchlight_mi.rotation.x = PI * 0.5
	_searchlight_mi.position = Vector3(0.0, 0.0, -16.0)
	_searchlight_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_searchlight_mi.visible = false
	_searchlight_pivot.add_child(_searchlight_mi)

	# 4. World-Space Hoist Cable (ImmediateMesh, 1 DC active / 0 DC idle) + Swimmer & Rescue Basket (1 DC active / 0 DC idle)
	_hoist_world_root = Node3D.new()
	_hoist_world_root.name = "HoistWorldRig"
	_hoist_world_root.top_level = true
	_hoist_world_root.visible = false
	add_child(_hoist_world_root)

	_cable_mesh = ImmediateMesh.new()
	_cable_mi = MeshInstance3D.new()
	_cable_mi.name = "HoistCableMesh"
	_cable_mi.mesh = _cable_mesh
	_cable_mi.material_override = _get_cable_mat()
	_cable_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cable_mi.extra_cull_margin = 28.0
	_cable_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hoist_world_root.add_child(_cable_mi)

	_swimmer_basket_mi = MeshInstance3D.new()
	_swimmer_basket_mi.name = "SarSwimmerAndBasket"
	_swimmer_basket_mi.mesh = _get_or_build_swimmer_basket_mesh(false)
	_swimmer_basket_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swimmer_basket_mi.visibility_range_end = 420.0
	_swimmer_basket_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hoist_world_root.add_child(_swimmer_basket_mi)

	# 5. Rotor Downwash Swirling Foam Ring (R=9.5m) + Sea Spray Particles (<= 40 particles, 0 DC unless low hover over sea!)
	_downwash_root = Node3D.new()
	_downwash_root.name = "RotorDownwashRoot"
	_downwash_root.top_level = true
	_downwash_root.visible = false
	add_child(_downwash_root)

	_downwash_ring_mat = ShaderMaterial.new()
	_downwash_ring_mat.shader = _get_or_build_downwash_shader()
	_downwash_ring_mat.render_priority = 2
	_downwash_ring_mat.set_shader_parameter("u_intensity", 0.0)
	_downwash_ring_mat.set_shader_parameter("u_time", 0.0)

	_downwash_ring_mi = MeshInstance3D.new()
	_downwash_ring_mi.name = "RotorDownwashRing"
	_downwash_ring_mi.mesh = _get_or_build_downwash_quad()
	_downwash_ring_mi.material_override = _downwash_ring_mat
	_downwash_ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_downwash_ring_mi.extra_cull_margin = 4.0
	_downwash_ring_mi.visibility_range_end = 450.0
	_downwash_ring_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_downwash_root.add_child(_downwash_ring_mi)

	_downwash_particles = GPUParticles3D.new()
	_downwash_particles.name = "RotorDownwashSpray"
	_downwash_particles.amount = SPRAY_PARTICLE_AMOUNT
	_downwash_particles.lifetime = 1.15
	_downwash_particles.preprocess = 0.0
	_downwash_particles.emitting = false
	_downwash_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_downwash_particles.visibility_aabb = AABB(Vector3(-14.0, -2.0, -14.0), Vector3(28.0, 10.0, 28.0))
	_downwash_particles.process_material = _get_or_build_spray_proc_mat()
	_downwash_particles.draw_pass_1 = _get_or_build_spray_quad()
	_downwash_root.add_child(_downwash_particles)


# ==============================================================================
# CACHED PROCEDURAL MESH & SHADER BUILDERS (100% ZERO-DISCARD, MATTE PBR)
# ==============================================================================

static func _get_pbr_mat() -> StandardMaterial3D:
	if _cached_pbr_mat != null:
		return _cached_pbr_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.74
	m.metallic = 0.16
	m.metallic_specular = 0.22
	_cached_pbr_mat = m
	return m


static func _get_cable_mat() -> StandardMaterial3D:
	if _cached_cable_mat != null:
		return _cached_cable_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cached_cable_mat = m
	return m


static func _get_or_build_gear_mesh(livery_id: String, include_boom: bool) -> ArrayMesh:
	var key := "%s_%s" % [livery_id, "1" if include_boom else "0"]
	if _gear_mesh_cache.has(key):
		return _gear_mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_orange := Color(0.95, 0.36, 0.06)
	var c_yellow := Color(0.95, 0.74, 0.10)
	var c_steel := Color(0.32, 0.37, 0.43)
	var c_chrome := Color(0.76, 0.80, 0.85)
	var c_dark := Color(0.14, 0.16, 0.19)
	var c_grey := Color(0.48, 0.52, 0.56)
	var c_lamp := Color(1.0, 0.96, 0.82)
	var c_bay := Color(0.08, 0.10, 0.13)

	# 1. Hydraulic L-shaped Rescue Hoist Crane + Winch Drum + Work Lamp (base (+1.38,2.38,-0.35) -> tip (+1.95,2.48,-0.35))
	if include_boom:
		# Roof anchor plate & vertical hydraulic riser
		_st_box(st, Vector3(1.18, 2.52, -0.35), Vector3(0.14, 0.26, 0.44), c_steel)
		_st_beam(st, Vector3(1.16, 2.46, -0.35), HOIST_BASE_LOCAL, 0.09, 0.09, c_steel)
		# Main L-arm cantilever extending out to pulley tip (+1.95, 2.48, -0.35)
		_st_beam(st, HOIST_BASE_LOCAL, HOIST_TIP_LOCAL, 0.095, 0.105, c_steel)
		# Upper diagonal support strut anchored cleanly above window rail
		_st_beam(st, Vector3(1.14, 2.74, -0.35), Vector3(1.76, 2.47, -0.35), 0.055, 0.055, c_steel)
		# Forward & aft anti-sway gusset braces
		_st_beam(st, Vector3(1.18, 2.56, -0.56), Vector3(1.56, 2.42, -0.35), 0.042, 0.042, c_steel)
		_st_beam(st, Vector3(1.18, 2.56, -0.14), Vector3(1.56, 2.42, -0.35), 0.042, 0.042, c_steel)
		# Winch drum housing (high-vis SAR orange-yellow)
		_st_cyl(st, Vector3(1.42, 2.54, -0.35), 0.14, 0.14, 0.36, c_yellow, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(1.42, 2.54, -0.35), 0.155, 0.155, 0.06, c_orange, 10, Vector3(PI * 0.5, 0.0, 0.0))
		# Pulley sheave assembly & rubber bumper cone at tip (+1.95, 2.48, -0.35)
		_st_box(st, HOIST_TIP_LOCAL + Vector3(0.0, 0.02, 0.0), Vector3(0.18, 0.18, 0.16), c_orange)
		_st_cyl(st, HOIST_TIP_LOCAL + Vector3(0.0, -0.12, 0.0), 0.055, 0.085, 0.12, c_dark, 8)
		_st_cyl(st, HOIST_TIP_LOCAL, 0.085, 0.085, 0.05, c_chrome, 10, Vector3(PI * 0.5, 0.0, 0.0))
		# Hoist work lamp pod aimed downward toward water/door
		_st_box(st, Vector3(1.72, 2.38, -0.35), Vector3(0.14, 0.09, 0.14), c_dark)
		_st_box(st, Vector3(1.72, 2.33, -0.35), Vector3(0.11, 0.025, 0.11), c_lamp)

	# 2. Pair of Emergency Float Pods (orange-grey inflatable floatation packs flanking landing gear sponsons)
	for sx: float in [-1.0, 1.0]:
		var fx := sx * 1.84
		_st_cyl(st, Vector3(fx, 0.94, -0.28), 0.195, 0.195, 1.92, c_orange, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(fx, 0.94, -1.38), 0.09, 0.195, 0.30, c_grey, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(fx, 0.94,  0.82), 0.195, 0.09, 0.30, c_grey, 10, Vector3(PI * 0.5, 0.0, 0.0))
		# Retention straps & inflation manifold pipes
		for sz: float in [-0.90, -0.28, 0.34]:
			_st_cyl(st, Vector3(fx, 0.94, sz), 0.208, 0.208, 0.075, c_dark, 10, Vector3(PI * 0.5, 0.0, 0.0))
		# Forward nose-gear emergency float canisters
		_st_cyl(st, Vector3(sx * 0.78, 0.68, -4.55), 0.125, 0.125, 0.88, c_orange, 8, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st, Vector3(sx * 0.78, 0.68, -4.55), 0.135, 0.135, 0.09, c_grey, 8, Vector3(PI * 0.5, 0.0, 0.0))

		# 3. Yellow-Orange Liferaft Canister Boxes on cabin lower aft flanks
		_st_box(st, Vector3(sx * 1.24, 1.06, 1.44), Vector3(0.24, 0.32, 1.06), c_yellow)
		_st_box(st, Vector3(sx * 1.25, 1.06, 1.44), Vector3(0.25, 0.10, 1.08), c_orange)
		_st_box(st, Vector3(sx * 1.36, 1.06, 1.10), Vector3(0.03, 0.24, 0.06), c_dark)
		_st_box(st, Vector3(sx * 1.36, 1.06, 1.78), Vector3(0.03, 0.24, 0.06), c_dark)

	# 4. Dark Recessed Starboard Rescue Cabin Doorway Backing (revealed when SlidingRescueDoor opens +1.35m!)
	_st_box(st, Vector3(1.192, 1.88, -0.90), Vector3(0.024, 1.22, 2.04), c_bay)
	_st_box(st, Vector3(1.202, 1.29, -0.90), Vector3(0.028, 0.05, 2.04), c_yellow) # Cabin sill hazard strip

	# 5. Nose Belly Searchlight Gimbal Housing at SEARCHLIGHT_ORIGIN_LOCAL
	_st_cyl(st, SEARCHLIGHT_ORIGIN_LOCAL + Vector3(0.0, 0.08, 0.0), 0.12, 0.15, 0.14, c_dark, 10)
	_st_cyl(st, SEARCHLIGHT_ORIGIN_LOCAL + Vector3(0.0, -0.02, -0.04), 0.11, 0.11, 0.16, c_steel, 10, Vector3(0.45, 0.0, 0.0))
	_st_cyl(st, SEARCHLIGHT_ORIGIN_LOCAL + Vector3(0.0, -0.06, -0.10), 0.095, 0.095, 0.03, c_lamp, 10, Vector3(0.45, 0.0, 0.0))

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_pbr_mat())
	_gear_mesh_cache[key] = mesh
	return mesh


static func _get_or_build_door_mesh(livery_id: String) -> ArrayMesh:
	if _door_mesh_cache.has(livery_id):
		return _door_mesh_cache[livery_id] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_upper := Color(0.90, 0.92, 0.93)
	var c_lower := Color(0.08, 0.17, 0.34) if livery_id == "navy_vn8618" else Color(0.09, 0.19, 0.36)
	var c_accent := Color(0.78, 0.13, 0.14) if livery_id == "navy_vn8618" else Color(0.92, 0.34, 0.08)
	var c_dark := Color(0.14, 0.16, 0.19)
	var c_metal := Color(0.68, 0.72, 0.76)
	var c_glass := Color(0.14, 0.24, 0.34)

	# Door slab centered at local (0, 0, 0): width 2.08m (Z), height 1.24m (Y), thickness 0.045m (X)
	_st_box(st, Vector3(0.0,  0.22, 0.0), Vector3(0.042, 0.78, 2.06), c_upper)
	_st_box(st, Vector3(0.0, -0.40, 0.0), Vector3(0.042, 0.44, 2.06), c_lower)
	# High-vis stripe across door panel
	_st_box(st, Vector3(0.008, -0.14, 0.0), Vector3(0.036, 0.16, 2.04), c_accent)
	# Perimeter rubber door seal frame
	_st_box(st, Vector3(0.0,  0.61, 0.0), Vector3(0.048, 0.04, 2.08), c_dark)
	_st_box(st, Vector3(0.0, -0.61, 0.0), Vector3(0.048, 0.04, 2.08), c_dark)
	_st_box(st, Vector3(0.0,  0.0, -1.02), Vector3(0.048, 1.24, 0.04), c_dark)
	_st_box(st, Vector3(0.0,  0.0,  1.02), Vector3(0.048, 1.24, 0.04), c_dark)
	# 2 Cabin Door Windows + Recessed Handle
	for wz: float in [-0.38, 0.56]:
		_st_box(st, Vector3(0.018, 0.16, wz), Vector3(0.024, 0.48, 0.58), c_dark)
		_st_box(st, Vector3(0.025, 0.16, wz), Vector3(0.018, 0.38, 0.48), c_glass)
	_st_box(st, Vector3(0.034, -0.22, -0.78), Vector3(0.032, 0.06, 0.26), c_metal)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_pbr_mat())
	_door_mesh_cache[livery_id] = mesh
	return mesh


static func _get_or_build_swimmer_basket_mesh(with_victim: bool) -> ArrayMesh:
	if with_victim and _swimmer_victim_mesh != null:
		return _swimmer_victim_mesh
	if not with_victim and _swimmer_empty_mesh != null:
		return _swimmer_empty_mesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_inox := Color(0.76, 0.80, 0.85)
	var c_orange := Color(0.96, 0.36, 0.06)
	var c_vest_or := Color(1.0, 0.42, 0.04)
	var c_yellow := Color(0.95, 0.76, 0.12)
	var c_black := Color(0.12, 0.14, 0.17)
	var c_white := Color(0.94, 0.96, 0.98)
	var c_skin := Color(0.84, 0.66, 0.52)
	var c_navy := Color(0.14, 0.22, 0.34)

	# Origin (0,0,0) = Hoist Hook Block at cable bottom knot!
	# 1. Yellow Hoist Hook Block & Swivel Bumper
	_st_box(st, Vector3(0.0, -0.08, 0.0), Vector3(0.16, 0.20, 0.16), c_yellow)
	_st_cyl(st, Vector3(0.0, -0.22, 0.0), 0.035, 0.035, 0.12, c_inox, 6)

	# 2. 4 Stainless Bridle Cables suspending Inox-Orange Rescue Basket at Y = -1.25m
	var basket_y := -1.28
	var b_hw := 0.44
	var b_hl := 0.68
	var hook_pt := Vector3(0.0, -0.24, 0.0)
	for cx: float in [-b_hw, b_hw]:
		for cz: float in [-b_hl, b_hl]:
			_st_beam(st, hook_pt, Vector3(cx, basket_y + 0.42, cz), 0.018, 0.018, c_inox)

	# 3. Inox-Orange Rescue Basket (Tubular Stainless Cage + Orange Flotation Rim + Grate Floor)
	_st_box(st, Vector3(0.0, basket_y, 0.0), Vector3(b_hw * 2.0, 0.08, b_hl * 2.0), c_inox)
	# Bright orange upper & lower flotation rails
	_st_box(st, Vector3(-b_hw, basket_y + 0.42, 0.0), Vector3(0.06, 0.09, b_hl * 2.04), c_orange)
	_st_box(st, Vector3( b_hw, basket_y + 0.42, 0.0), Vector3(0.06, 0.09, b_hl * 2.04), c_orange)
	_st_box(st, Vector3(0.0, basket_y + 0.42, -b_hl), Vector3(b_hw * 2.04, 0.09, 0.06), c_orange)
	_st_box(st, Vector3(0.0, basket_y + 0.42,  b_hl), Vector3(b_hw * 2.04, 0.09, 0.06), c_orange)
	# Mid stainless perimeter cage bars & vertical stanchions
	_st_box(st, Vector3(-b_hw, basket_y + 0.21, 0.0), Vector3(0.035, 0.04, b_hl * 2.0), c_inox)
	_st_box(st, Vector3( b_hw, basket_y + 0.21, 0.0), Vector3(0.035, 0.04, b_hl * 2.0), c_inox)
	_st_box(st, Vector3(0.0, basket_y + 0.21, -b_hl), Vector3(b_hw * 2.0, 0.04, 0.035), c_inox)
	_st_box(st, Vector3(0.0, basket_y + 0.21,  b_hl), Vector3(b_hw * 2.0, 0.04, 0.035), c_inox)
	for vx: float in [-b_hw, b_hw]:
		for vz: float in [-b_hl, 0.0, b_hl]:
			_st_box(st, Vector3(vx, basket_y + 0.21, vz), Vector3(0.04, 0.42, 0.04), c_inox)

	# 4. SAR Swimmer riding the hoist harness right beside/above the basket (+X side, orange-black wetsuit + white helmet!)
	var sx := 0.56
	var sy := -0.82
	# Safety harness sling from hook down to swimmer chest D-ring
	_st_beam(st, hook_pt, Vector3(sx, sy + 0.36, 0.0), 0.032, 0.032, c_yellow)
	# Orange-black immersion wetsuit torso + black harness vest
	_st_box(st, Vector3(sx, sy + 0.20, 0.0), Vector3(0.32, 0.44, 0.22), c_orange)
	_st_box(st, Vector3(sx, sy + 0.22, 0.0), Vector3(0.34, 0.24, 0.24), c_black)
	# White SAR helmet + dark visor
	_st_box(st, Vector3(sx, sy + 0.54, 0.0), Vector3(0.22, 0.22, 0.23), c_white)
	_st_box(st, Vector3(sx - 0.08, sy + 0.54, -0.06), Vector3(0.10, 0.10, 0.16), c_black)
	# Arms: left arm holding basket rail/victim, right arm holding harness strop
	_st_beam(st, Vector3(sx - 0.16, sy + 0.34, 0.0), Vector3(0.26, basket_y + 0.44, 0.05), 0.085, 0.085, c_orange)
	_st_beam(st, Vector3(sx + 0.16, sy + 0.34, 0.0), Vector3(sx * 0.55, sy + 0.56, 0.0), 0.085, 0.085, c_orange)
	# Legs in black-orange wetsuit + rescue swim fins
	for lz: float in [-0.09, 0.09]:
		_st_box(st, Vector3(sx, sy - 0.16, lz), Vector3(0.14, 0.34, 0.13), c_black)
		_st_box(st, Vector3(sx + 0.04, sy - 0.46, lz), Vector3(0.12, 0.30, 0.12), c_orange)
		_st_box(st, Vector3(sx + 0.08, sy - 0.65, lz), Vector3(0.24, 0.05, 0.13), c_black)

	# 5. Rescued Victim seated securely inside basket wearing bright orange SOLAS lifejacket (only in occupied mesh!)
	if with_victim:
		var vy := basket_y + 0.06
		# Seated legs & wet trousers
		_st_box(st, Vector3(0.0, vy + 0.12, 0.12), Vector3(0.36, 0.16, 0.34), c_navy)
		_st_box(st, Vector3(-0.10, vy + 0.14, -0.24), Vector3(0.14, 0.14, 0.42), c_navy)
		_st_box(st, Vector3( 0.10, vy + 0.14, -0.24), Vector3(0.14, 0.14, 0.42), c_navy)
		# Torso + bright fluorescent orange SOLAS lifejacket + white reflective strips
		_st_box(st, Vector3(0.0, vy + 0.36, 0.22), Vector3(0.36, 0.40, 0.22), c_vest_or, Vector3(-0.22, 0.0, 0.0))
		_st_box(st, Vector3(0.0, vy + 0.54, 0.26), Vector3(0.34, 0.12, 0.26), c_vest_or) # Buoyancy collar
		_st_box(st, Vector3(-0.12, vy + 0.42, 0.11), Vector3(0.07, 0.18, 0.03), c_white)
		_st_box(st, Vector3( 0.12, vy + 0.42, 0.11), Vector3(0.07, 0.18, 0.03), c_white)
		# Head & dark hair
		_st_box(st, Vector3(0.0, vy + 0.68, 0.24), Vector3(0.19, 0.20, 0.20), c_skin)
		_st_box(st, Vector3(0.0, vy + 0.76, 0.25), Vector3(0.20, 0.08, 0.21), c_black)
		# Arms gripping basket rim
		_st_beam(st, Vector3(-0.18, vy + 0.44, 0.20), Vector3(-b_hw + 0.04, vy + 0.36, -0.02), 0.075, 0.075, c_skin)
		_st_beam(st, Vector3( 0.18, vy + 0.44, 0.20), Vector3( b_hw - 0.04, vy + 0.36, -0.02), 0.075, 0.075, c_skin)

	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, _get_pbr_mat())

	if with_victim:
		_swimmer_victim_mesh = mesh
	else:
		_swimmer_empty_mesh = mesh
	return mesh


static func _get_or_build_searchlight_mesh() -> CylinderMesh:
	if _cached_searchlight_mesh != null:
		return _cached_searchlight_mesh
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.55) * smoothstep(0.0, 0.08, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	ALBEDO = vec3(0.96, 0.98, 1.0);
	ALPHA = 0.24 * len_fade * edge_fade;
}
"""
	_cached_searchlight_mat = ShaderMaterial.new()
	_cached_searchlight_mat.shader = sh
	_cached_searchlight_mat.render_priority = 2

	var cone := CylinderMesh.new()
	cone.top_radius = 0.20
	cone.bottom_radius = 5.4
	cone.height = 32.0
	cone.radial_segments = 14
	cone.rings = 2
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = _cached_searchlight_mat
	_cached_searchlight_mesh = cone
	return cone


static func _get_or_build_downwash_quad() -> PlaneMesh:
	if _cached_downwash_quad != null:
		return _cached_downwash_quad
	var pm := PlaneMesh.new()
	pm.size = Vector2(DOWNWASH_RING_RADIUS_M * 2.0, DOWNWASH_RING_RADIUS_M * 2.0)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	_cached_downwash_quad = pm
	return pm


static func _get_or_build_downwash_shader() -> Shader:
	if _cached_downwash_shader != null:
		return _cached_downwash_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;
uniform float u_intensity = 0.0;
uniform float u_time = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - vec2(1.0);
	float r = length(p);
	float ang = atan(p.y, p.x);
	float outer_fade = 1.0 - smoothstep(0.72, 1.0, r);
	float inner_fade = smoothstep(0.14, 0.42, r);
	float ring_band = outer_fade * inner_fade;
	float ripple1 = 0.5 + 0.5 * sin(r * 22.0 - u_time * 9.5 + sin(ang * 5.0 - u_time * 4.2) * 1.2);
	float spiral = 0.5 + 0.5 * sin(ang * 7.0 - r * 12.0 - u_time * 6.8);
	float foam = ring_band * (0.45 + 0.35 * ripple1 + 0.20 * spiral);
	float core_mist = (1.0 - smoothstep(0.0, 0.55, r)) * 0.16;
	ALBEDO = mix(vec3(0.78, 0.92, 0.96), vec3(0.97, 0.99, 1.0), foam);
	ALPHA = clamp((foam * 0.72 + core_mist) * u_intensity, 0.0, 0.78);
}
"""
	_cached_downwash_shader = sh
	return sh


static func _get_or_build_spray_tex() -> Texture2D:
	if _cached_spray_tex != null:
		return _cached_spray_tex
	var res_path := "res://assets/textures/ocean_spray_puff.png"
	if ResourceLoader.exists(res_path):
		var loaded := load(res_path) as Texture2D
		if loaded != null:
			_cached_spray_tex = loaded
			return _cached_spray_tex
	# Lightweight 32x32 soft radial mist puff fallback
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var dx := (float(x) + 0.5) / 16.0 - 1.0
			var dy := (float(y) + 0.5) / 16.0 - 1.0
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - smoothstep(0.18, 0.96, d), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.95, 0.98, 1.0, a * a))
	_cached_spray_tex = ImageTexture.create_from_image(img)
	return _cached_spray_tex


static func _get_or_build_spray_quad() -> QuadMesh:
	if _cached_spray_quad != null:
		return _cached_spray_quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.92, 0.97, 1.0, 0.52)
	mat.albedo_texture = _get_or_build_spray_tex()
	mat.render_priority = 2

	var qm := QuadMesh.new()
	qm.size = Vector2(2.4, 2.4)
	qm.material = mat
	_cached_spray_quad = qm
	return qm


static func _get_or_build_spray_proc_mat() -> ParticleProcessMaterial:
	if _cached_spray_proc_mat != null:
		return _cached_spray_proc_mat
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.25
	pm.emission_ring_radius = 6.8
	pm.emission_ring_inner_radius = 2.6
	pm.direction = Vector3(0.0, 1.0, 0.0)
	pm.spread = 35.0
	pm.initial_velocity_min = 1.6
	pm.initial_velocity_max = 3.2
	pm.radial_velocity_min = 3.2
	pm.radial_velocity_max = 6.0
	pm.gravity = Vector3(0.0, -2.4, 0.0)
	pm.scale_min = 0.85
	pm.scale_max = 1.65
	pm.color = Color(0.94, 0.98, 1.0, 0.45)
	_cached_spray_proc_mat = pm
	return pm


# ==============================================================================
# SURFACETOOL GEOMETRY HELPERS (STATIC BUILD ONLY)
# ==============================================================================

static func _st_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot: Vector3 = Vector3.ZERO) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	var arrs := bm.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var b := Basis.from_euler(rot) if rot != Vector3.ZERO else Basis.IDENTITY
	var xf := Transform3D(b, pos)
	for i in range(idxs.size()):
		var vi := idxs[i]
		st.set_color(col)
		st.set_normal((b * nrms[vi]).normalized())
		st.add_vertex(xf * verts[vi])


static func _st_cyl(
	st: SurfaceTool,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	height: float,
	col: Color,
	segs: int = 8,
	rot: Vector3 = Vector3.ZERO
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	cm.rings = 1
	var arrs := cm.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var b := Basis.from_euler(rot) if rot != Vector3.ZERO else Basis.IDENTITY
	var xf := Transform3D(b, pos)
	for i in range(idxs.size()):
		var vi := idxs[i]
		st.set_color(col)
		st.set_normal((b * nrms[vi]).normalized())
		st.add_vertex(xf * verts[vi])


static func _st_beam(st: SurfaceTool, p_a: Vector3, p_b: Vector3, w: float, h: float, col: Color) -> void:
	var diff := p_b - p_a
	var length := diff.length()
	if length < 0.001:
		return
	var dir := diff / length
	var up_v := Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD
	var b := Basis.looking_at(dir, up_v)
	var mid := (p_a + p_b) * 0.5
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, length)
	var arrs := bm.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var xf := Transform3D(b, mid)
	for i in range(idxs.size()):
		var vi := idxs[i]
		st.set_color(col)
		st.set_normal((b * nrms[vi]).normalized())
		st.add_vertex(xf * verts[vi])
