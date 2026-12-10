extends Node3D
class_name SarHeliHoistKit

## V11.0.0 — Maritime SAR Rescue Hoist Kit, Exterior SAR Equipment & Rotor Downwash VFX
## Attaches directly to _hull_root of HelicopterEC225 ("sar_island") & DK1ResupplyHeli ("navy_vn8618").
## Metal iOS 30/60 FPS Guardrails:
## - Unified 1-DC vertex-shader opaque rig (permanent SAR gear + sliding rescue door + 6-segment wind cable
##   + SAR swimmer/basket/victim via cached ArrayMesh swap -> 0 ImmediateMesh rebuilds, 0 per-frame allocs):
##   * Idle: 1 DC total
##   * Daytime sea SAR hoist (< 26m AGL): 3 DC total (UnifiedRig + DownwashRing + DownwashSpray)
##   * Peak night/storm sea SAR hoist: 4 DC total (+ volumetric SearchlightCone) -> ALWAYS <= 4 DCs!
## - ZERO dynamic outdoor OmniLight3D / SpotLight3D; cast_shadow = OFF on all meshes & particles; 0 shader discard.
## - Wind-coupled 6-segment steel hoist cable clamped <= 12 deg; basket floor kisses wave surface above waterline.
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
# Offset cleanly past EC225ModelBuilder starboard cabin glass (x=1.203) & handle (x=1.225) -> 0 Z-fighting!
const DOOR_CLOSED_LOCAL := Vector3(1.244, 1.88, -0.90)
const DOOR_SLIDE_DIST_M: float = 1.35
const SEARCHLIGHT_ORIGIN_LOCAL := Vector3(0.0, 0.56, -5.10)

const DOOR_ANIM_SEC: float = 1.4
const LOWER_DURATION_SEC: float = 7.5
const SECURE_DURATION_SEC: float = 3.5
const RAISE_DURATION_SEC: float = 7.5
const MAX_CABLE_LEN_M: float = 22.0
const MIN_CABLE_LEN_M: float = 1.2
const BASKET_FLOOR_LOCAL_Y: float = -1.28
const HOOK_SEA_TARGET_OFFSET_M: float = 1.77 # Raised +0.45m so rescue basket & swimmer stand proud above 1.3m wave crests!
const HOOK_SEA_FLOOR_OFFSET_M: float = 1.69  # Raised +0.45m floor clamp keeps basket cleanly above live sea troughs/crests
const CABLE_SEGMENTS: int = 6
const MAX_WIND_TILT_RAD: float = 0.20943951  # deg_to_rad(12.0)
const DOWNWASH_MAX_AGL_M: float = 26.0
const DOWNWASH_RING_RADIUS_M: float = 9.5
const SAT_ISLAND_EXTRA_MARGIN_M: float = 40.0
const DECK_EXCLUSION_RADIUS_M: float = 28.0
const SPRAY_PARTICLE_AMOUNT: int = 40        # <= 48 guardrail
const CREW_RIG_CULL_DIST_SQ: float = 85.0 * 85.0

const PART_STATIC: float = 0.0
const PART_DOOR: float = 1.0
const PART_CABLE: float = 2.0
const PART_BASKET: float = 3.0

static var _live_instances: int = 0
static var _rig_mesh_cache: Dictionary = {} # key -> ArrayMesh (1 unified opaque mesh per livery/boom/victim)
static var _cached_rig_shader: Shader = null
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
var _exclude_vessels: Array[Node3D] = []
var _vessel_scan_t: float = 2.0

var _state: HoistState = HoistState.IDLE
var _state_t: float = 0.0
var _anim_t: float = 0.0
var _rotor_rpm: float = 0.0
var _door_slide: float = 0.0
var _last_pushed_door_slide: float = -1.0
var _hoist_vis_active: bool = false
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

# Child visual nodes (1 DC idle, 3 DC day sea hoist, 4 DC peak night/storm sea hoist!)
var _rig_mi: MeshInstance3D = null
var _rig_mat: ShaderMaterial = null
var _hook_crew_pivot: Node3D = null
var _swimmer_holder: Node3D = null
var _victim_holder: Node3D = null
var _swimmer_rig: Dictionary = {}
var _victim_rig: Dictionary = {}
var _living_ai: Node = null
var _swimmer_npc_id: String = ""
var _swimmer_built_from_npc: bool = false
var _swimmer_retry_accum: float = 0.0
var _victim_appearance_seed: int = 14001
var _victim_built_seed: int = -1
var _searchlight_pivot: Node3D = null
var _searchlight_mi: MeshInstance3D = null
var _downwash_root: Node3D = null
var _downwash_ring_mi: MeshInstance3D = null
var _downwash_ring_mat: ShaderMaterial = null
var _downwash_particles: GPUParticles3D = null


static func clear_caches() -> void:
	_rig_mesh_cache.clear()
	_cached_rig_shader = null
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
	if _rig_mi != null and is_instance_valid(_rig_mi):
		_rig_mi.mesh = null
		_rig_mi.material_override = null
	if _searchlight_mi != null and is_instance_valid(_searchlight_mi):
		_searchlight_mi.mesh = null
		_searchlight_mi.material_override = null
	if _downwash_particles != null and is_instance_valid(_downwash_particles):
		_downwash_particles.emitting = false
		_downwash_particles.process_material = null
		_downwash_particles.draw_pass_1 = null
	if _downwash_ring_mi != null and is_instance_valid(_downwash_ring_mi):
		_downwash_ring_mi.material_override = null
		_downwash_ring_mi.mesh = null
	_rig_mi = null
	_rig_mat = null
	_swimmer_rig.clear()
	_victim_rig.clear()
	_swimmer_holder = null
	_victim_holder = null
	_hook_crew_pivot = null
	_living_ai = null
	_swimmer_npc_id = ""
	_swimmer_built_from_npc = false
	_victim_built_seed = -1
	_searchlight_pivot = null
	_searchlight_mi = null
	_downwash_root = null
	_downwash_ring_mi = null
	_downwash_ring_mat = null
	_downwash_particles = null
	_game_state = null
	_ocean_physics = null
	_exclude_vessels.clear()
	_live_instances = maxi(_live_instances - 1, 0)
	if _live_instances == 0:
		clear_caches()


func setup(livery_id: String = "sar_island", include_winch_boom: bool = true) -> void:
	_livery_id = "navy_vn8618" if livery_id == "navy_vn8618" else "sar_island"
	_include_winch_boom = include_winch_boom
	if _cable_pts.size() != CABLE_SEGMENTS + 1:
		_cable_pts.resize(CABLE_SEGMENTS + 1)
	if _is_built:
		if _rig_mi != null:
			_rig_mi.mesh = _get_or_build_unified_rig_mesh(_livery_id, _include_winch_boom, _victim_in_basket)
	else:
		_build_kit_nodes()


func set_rotor_rpm(rpm: float) -> void:
	_rotor_rpm = clampf(rpm, 0.0, 1.0)


func bind_living_ai(living_ai: Node, swimmer_npc_id: String = "") -> void:
	_living_ai = living_ai
	if not swimmer_npc_id.is_empty():
		_swimmer_npc_id = swimmer_npc_id
	elif _swimmer_npc_id.is_empty():
		_swimmer_npc_id = "pil_vn8618_2" if _livery_id == "navy_vn8618" else "pil_ec225_2"
	_swimmer_built_from_npc = false
	if _swimmer_holder != null and is_instance_valid(_swimmer_holder):
		_rebuild_swimmer_rig()


func set_victim_appearance_seed(seed_val: int) -> void:
	var clean_seed: int = absi(seed_val) if seed_val != 0 else 14001
	if clean_seed == _victim_appearance_seed and not _victim_rig.is_empty():
		return
	_victim_appearance_seed = clean_seed
	if _victim_holder != null and is_instance_valid(_victim_holder):
		_rebuild_victim_rig()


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
	if _rig_mi != null:
		_rig_mi.mesh = _get_or_build_unified_rig_mesh(_livery_id, _include_winch_boom, false)
	if _victim_holder != null and is_instance_valid(_victim_holder):
		_victim_holder.visible = false
	_set_hoist_collapsed()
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
	_push_door_slide(0.0)
	_set_hoist_collapsed()
	if _rig_mi != null:
		_rig_mi.mesh = _get_or_build_unified_rig_mesh(_livery_id, _include_winch_boom, false)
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
	if _hoist_vis_active and _cable_pts.size() > CABLE_SEGMENTS:
		return _cable_pts[CABLE_SEGMENTS] + Vector3(0.0, BASKET_FLOOR_LOCAL_Y * 0.72, 0.0)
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
	# Hook target = sea_y + 1.32m -> basket floor (-1.28m) kisses live wave crest cleanly above water!
	var want_max_len := clampf(tip_world.y - (sea_y + HOOK_SEA_TARGET_OFFSET_M), MIN_CABLE_LEN_M, MAX_CABLE_LEN_M)
	_target_cable_len = want_max_len

	match _state:
		HoistState.IDLE, HoistState.COMPLETE:
			if _door_slide > 0.001:
				_door_slide = move_toward(_door_slide, 0.0, (DOOR_SLIDE_DIST_M / DOOR_ANIM_SEC) * dt)
				_push_door_slide(_door_slide)
			if _hoist_vis_active:
				_set_hoist_collapsed()
			return

		HoistState.OPENING_DOOR:
			var u_open := clampf(_state_t / DOOR_ANIM_SEC, 0.0, 1.0)
			var s_open := u_open * u_open * (3.0 - 2.0 * u_open)
			_door_slide = DOOR_SLIDE_DIST_M * s_open
			_push_door_slide(_door_slide)
			if _hoist_vis_active:
				_set_hoist_collapsed()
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
				_set_hoist_collapsed()
				_set_state(HoistState.CLOSING_DOOR)

		HoistState.CLOSING_DOOR:
			var u_cl := clampf(_state_t / DOOR_ANIM_SEC, 0.0, 1.0)
			var s_cl := u_cl * u_cl * (3.0 - 2.0 * u_cl)
			_door_slide = DOOR_SLIDE_DIST_M * (1.0 - s_cl)
			_push_door_slide(_door_slide)
			if u_cl >= 1.0:
				_door_slide = 0.0
				_push_door_slide(0.0)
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
	if _victim_rig.is_empty() or _victim_built_seed != _victim_appearance_seed:
		_rebuild_victim_rig()
	if _victim_holder != null and is_instance_valid(_victim_holder):
		_victim_holder.visible = true
	if _on_victim_attached.is_valid():
		_on_victim_attached.call()


func _set_state(next_state: HoistState) -> void:
	_state = next_state
	_state_t = 0.0
	hoist_state_changed.emit(get_hoist_state_name())


func _push_door_slide(val: float) -> void:
	if _rig_mat == null:
		return
	if absf(val - _last_pushed_door_slide) < 0.0005:
		return
	_last_pushed_door_slide = val
	_rig_mat.set_shader_parameter("u_door_slide", val)


func _set_hoist_collapsed() -> void:
	_hoist_vis_active = false
	if _hook_crew_pivot != null and is_instance_valid(_hook_crew_pivot):
		_hook_crew_pivot.visible = false
	if _swimmer_holder != null and is_instance_valid(_swimmer_holder):
		_swimmer_holder.visible = false
	if _victim_holder != null and is_instance_valid(_victim_holder):
		_victim_holder.visible = false
	if _rig_mat == null:
		return
	_rig_mat.set_shader_parameter("u_hoist_vis", 0.0)
	_rig_mat.set_shader_parameter("u_cp0", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp1", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp2", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp3", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp4", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp5", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp6", HOIST_TIP_LOCAL)


func _update_cable_and_swimmer(tip_world: Vector3, sea_y: float, dt: float, target_homing: float) -> void:
	if _rig_mat == null:
		return
	if _cable_len <= 0.15:
		if _hoist_vis_active:
			_set_hoist_collapsed()
		return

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

	# 3. Compute 7 smooth world cable knot points (6 segments) with wind catenary bow & waterline clamp
	var end_dx := sin(_swing_ang_x) * _cable_len
	var end_dz := sin(_swing_ang_z) * _cable_len
	var end_dy := -sqrt(maxf(_cable_len * _cable_len - end_dx * end_dx - end_dz * end_dz, 0.04))
	var end_world := Vector3(
		tip_world.x + end_dx,
		maxf(tip_world.y + end_dy, sea_y + HOOK_SEA_FLOOR_OFFSET_M),
		tip_world.z + end_dz
	)
	var bow_amp := clampf(wind_spd * 0.014, 0.0, 0.32) * (_cable_len / MAX_CABLE_LEN_M)

	for i in range(CABLE_SEGMENTS + 1):
		var frac := float(i) / float(CABLE_SEGMENTS)
		var base_p := tip_world.lerp(end_world, frac)
		var bow := sin(frac * PI) * bow_amp
		base_p.x += wind_dir.x * bow
		base_p.z += wind_dir.y * bow
		_cable_pts[i] = base_p

	# 4. Push 7 hull-local cable knot uniforms + hull-local basket basis into the single unified 1-DC shader!
	var inv_xf := global_transform.affine_inverse()
	var hook_local_pos: Vector3 = inv_xf * _cable_pts[6]
	_rig_mat.set_shader_parameter("u_hoist_vis", 1.0)
	_rig_mat.set_shader_parameter("u_cp0", inv_xf * _cable_pts[0])
	_rig_mat.set_shader_parameter("u_cp1", inv_xf * _cable_pts[1])
	_rig_mat.set_shader_parameter("u_cp2", inv_xf * _cable_pts[2])
	_rig_mat.set_shader_parameter("u_cp3", inv_xf * _cable_pts[3])
	_rig_mat.set_shader_parameter("u_cp4", inv_xf * _cable_pts[4])
	_rig_mat.set_shader_parameter("u_cp5", inv_xf * _cable_pts[5])
	_rig_mat.set_shader_parameter("u_cp6", hook_local_pos)

	var heli_yaw := global_transform.basis.get_euler(EULER_ORDER_YXZ).y
	var spin_sway := sin(_anim_t * 1.15) * 0.14
	var pitch_tilt := clampf(-_swing_ang_z * 0.65, -0.18, 0.18)
	var roll_tilt := clampf(_swing_ang_x * 0.65, -0.18, 0.18)
	var world_basket_basis := Basis.from_euler(Vector3(pitch_tilt, heli_yaw + spin_sway, roll_tilt), EULER_ORDER_YXZ)
	var local_basket_basis := (global_transform.basis.orthonormalized().inverse() * world_basket_basis).orthonormalized()
	_rig_mat.set_shader_parameter("u_bx", local_basket_basis.x)
	_rig_mat.set_shader_parameter("u_by", local_basket_basis.y)
	_rig_mat.set_shader_parameter("u_bz", local_basket_basis.z)
	_hoist_vis_active = true

	# Sync real 25-bone rescue swimmer & hoisted survivor pivot 1:1 to live hook & basket transform (0 alloc!)
	if _hook_crew_pivot != null and is_instance_valid(_hook_crew_pivot):
		_hook_crew_pivot.position = hook_local_pos
		_hook_crew_pivot.basis = local_basket_basis
		_hook_crew_pivot.visible = true

		if _swimmer_rig.is_empty():
			_rebuild_swimmer_rig()
		elif not _swimmer_built_from_npc and _living_ai != null:
			_swimmer_retry_accum += dt
			if _swimmer_retry_accum >= 0.5:
				_swimmer_retry_accum = 0.0
				_rebuild_swimmer_rig()
		if _victim_in_basket and (_victim_rig.is_empty() or _victim_built_seed != _victim_appearance_seed):
			_rebuild_victim_rig()

		if _swimmer_holder != null and is_instance_valid(_swimmer_holder):
			_swimmer_holder.visible = true
		if _victim_holder != null and is_instance_valid(_victim_holder):
			_victim_holder.visible = _victim_in_basket

		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
		var d_sq: float = _hook_crew_pivot.global_position.distance_squared_to(obs_pos)
		if d_sq <= CREW_RIG_CULL_DIST_SQ:
			var far_lod: bool = d_sq > 2025.0
			if not _swimmer_rig.is_empty():
				HumanoidRigHelper.apply_pose(_swimmer_rig, "sar_hoist_rappel", _anim_t, 0.0, 0.28, 0.0, 0.0, 0.0, 0.0, 0.46, dt, far_lod)
			if _victim_in_basket and not _victim_rig.is_empty():
				HumanoidRigHelper.apply_pose(_victim_rig, "sit_chair", _anim_t + 0.6, 0.0, 0.28, 0.0, 0.0, 0.0, 0.0, 0.22, dt, far_lod)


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
		var max_water_len := dist
		if look_dir.y < -0.05:
			var ray_to_wave := maxf((orig.y - sea_y) / (-look_dir.y), 1.0)
			max_water_len = minf(dist, ray_to_wave)
		var beam_len := clampf(max_water_len, 2.0, 48.0)
		_searchlight_mi.scale = Vector3(1.0, beam_len / 32.0, 1.0)
		_searchlight_mi.position = Vector3(0.0, 0.0, -beam_len * 0.5)


func _tick_downwash_vfx(dt: float) -> void:
	if _downwash_root == null:
		return
	if _rotor_rpm >= 0.55:
		_refresh_exclude_vessels_if_needed(dt)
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

	_downwash_root.global_position = Vector3(wpos.x, wave_y + 0.28, wpos.z)
	_downwash_root.global_basis = Basis.IDENTITY

	var intensity := clampf(1.0 - (agl / DOWNWASH_MAX_AGL_M), 0.0, 1.0) * clampf((_rotor_rpm - 0.45) / 0.55, 0.0, 1.0)
	if _downwash_ring_mat != null:
		_downwash_ring_mat.set_shader_parameter("u_intensity", intensity)
		_downwash_ring_mat.set_shader_parameter("u_time", _anim_t)


func _refresh_exclude_vessels_if_needed(dt: float) -> void:
	_vessel_scan_t += dt
	var need_scan := _exclude_vessels.size() < 3
	if not need_scan:
		for v: Node3D in _exclude_vessels:
			if v == null or not is_instance_valid(v):
				need_scan = true
				break
	if not need_scan or _vessel_scan_t < 2.0:
		return
	_vessel_scan_t = 0.0
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	_exclude_vessels.clear()
	for grp: String in ["csb8005_vessel", "coast_guard_sar_ship", "hq179_vessel"]:
		var nodes := tree.get_nodes_in_group(grp)
		for n in nodes:
			if n is Node3D and is_instance_valid(n) and not _exclude_vessels.has(n as Node3D):
				_exclude_vessels.append(n as Node3D)


func _is_over_open_sea(wx: float, wz: float) -> bool:
	if _exclude_vessels.is_empty():
		_refresh_exclude_vessels_if_needed(0.0)
	if _ocean_physics != null and is_instance_valid(_ocean_physics):
		if _ocean_physics.has_method("get_normalized_island_t"):
			var t_val := float(_ocean_physics.call("get_normalized_island_t", wx, wz))
			if t_val < 1.02:
				return false
	# Exclude all 6 satellite islands (OceanPhysics.SAT_ISLAND_MASKS + 40m coastal buffer)
	for sm: Vector4 in OceanPhysics.SAT_ISLAND_MASKS:
		if sm.z <= 0.0 or sm.w <= 0.0:
			continue
		var rx := sm.z + SAT_ISLAND_EXTRA_MARGIN_M
		var rz := sm.w + SAT_ISLAND_EXTRA_MARGIN_M
		var sdx := (wx - sm.x) / rx
		var sdz := (wz - sm.y) / rz
		if sdx * sdx + sdz * sdz <= 1.0:
			return false
	# Exclude DK1/15 deck footprint (1555, 1315) & Oil Rig DAI HUNG-TS helipad (220, 2600) + deck (220, 2620)
	var deck_r2 := DECK_EXCLUSION_RADIUS_M * DECK_EXCLUSION_RADIUS_M
	var dk1_d2 := (wx - 1555.0) * (wx - 1555.0) + (wz - 1315.0) * (wz - 1315.0)
	if dk1_d2 < deck_r2:
		return false
	var rig_pad_d2 := (wx - 220.0) * (wx - 220.0) + (wz - 2600.0) * (wz - 2600.0)
	if rig_pad_d2 < deck_r2:
		return false
	var rig_d2 := (wx - 220.0) * (wx - 220.0) + (wz - 2620.0) * (wz - 2620.0)
	if rig_d2 < 38.0 * 38.0:
		return false
	# Exclude CSB 8005, CSB 8002 & HQ-179 ship decks / helidecks within 28m
	for v: Node3D in _exclude_vessels:
		if v == null or not is_instance_valid(v):
			continue
		var vp := v.global_position
		var vdx := wx - vp.x
		var vdz := wz - vp.z
		var vd2 := vdx * vdx + vdz * vdz
		if vd2 > 82.0 * 82.0:
			continue
		if vd2 <= deck_r2:
			return false
		if v.has_method("get_helideck_world_pose"):
			var pose_v: Variant = v.call("get_helideck_world_pose")
			if pose_v is Dictionary:
				var hp_v: Variant = (pose_v as Dictionary).get("pos", null)
				if hp_v is Vector3:
					var hp := hp_v as Vector3
					var hdx := wx - hp.x
					var hdz := wz - hp.z
					if hdx * hdx + hdz * hdz <= deck_r2:
						return false
		var loc := v.to_local(Vector3(wx, vp.y, wz))
		var half_len := 72.0 if v.is_in_group("hq179_vessel") else 52.0
		if absf(loc.x) <= DECK_EXCLUSION_RADIUS_M and absf(loc.z) <= half_len:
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
# VISUAL ASSEMBLY (1 DC IDLE / 3 DC DAY SEA HOIST / 4 DC NIGHT PEAK, 0 DISCARD)
# ==============================================================================

func _build_kit_nodes() -> void:
	_is_built = true

	# 1. Unified 1-DC Opaque SAR Rig (Permanent Gear + Sliding Rescue Door + 6-Seg Cable + Swimmer/Basket/Victim!)
	_rig_mat = ShaderMaterial.new()
	_rig_mat.shader = _get_or_build_rig_shader()
	_rig_mat.set_shader_parameter("u_door_slide", 0.0)
	_rig_mat.set_shader_parameter("u_hoist_vis", 0.0)
	_rig_mat.set_shader_parameter("u_cp0", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp1", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp2", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp3", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp4", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp5", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_cp6", HOIST_TIP_LOCAL)
	_rig_mat.set_shader_parameter("u_bx", Vector3.RIGHT)
	_rig_mat.set_shader_parameter("u_by", Vector3.UP)
	_rig_mat.set_shader_parameter("u_bz", Vector3.BACK)

	_rig_mi = MeshInstance3D.new()
	_rig_mi.name = "SarUnifiedRigMesh"
	_rig_mi.mesh = _get_or_build_unified_rig_mesh(_livery_id, _include_winch_boom, false)
	_rig_mi.material_override = _rig_mat
	_rig_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig_mi.extra_cull_margin = 28.0
	_rig_mi.visibility_range_end = 900.0
	_rig_mi.visibility_range_end_margin = 80.0
	_rig_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_rig_mi.set_meta("no_batch", true)
	add_child(_rig_mi)

	# 1B. Live Hook/Basket 25-Bone Crew Pivot (Real NPC rescue swimmer + deterministic hoisted survivor)
	_hook_crew_pivot = Node3D.new()
	_hook_crew_pivot.name = "HoistHookCrewPivot"
	_hook_crew_pivot.visible = false
	_hook_crew_pivot.set_meta("no_batch", true)
	add_child(_hook_crew_pivot)

	_swimmer_holder = Node3D.new()
	_swimmer_holder.name = "HoistSwimmer25Bone"
	_swimmer_holder.position = Vector3(0.58, -1.68, 0.0)
	_swimmer_holder.rotation.y = PI * 0.5
	_swimmer_holder.scale = Vector3(0.92, 0.92, 0.92)
	_swimmer_holder.visible = false
	_swimmer_holder.set_meta("no_batch", true)
	_hook_crew_pivot.add_child(_swimmer_holder)

	_victim_holder = Node3D.new()
	_victim_holder.name = "HoistVictim25Bone"
	_victim_holder.position = Vector3(0.0, BASKET_FLOOR_LOCAL_Y + 0.05, 0.20)
	_victim_holder.rotation.y = 0.0
	_victim_holder.scale = Vector3(0.86, 0.86, 0.86)
	_victim_holder.visible = false
	_victim_holder.set_meta("no_batch", true)
	_hook_crew_pivot.add_child(_victim_holder)

	# 2. Nose Belly Volumetric SAR Searchlight Cone (0 DC idle/daytime, +1 DC night/storm hoist, 0 SpotLight3D!)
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

	# 3. Rotor Downwash Swirling Foam Ring (R=9.5m, +1 DC) + Sea Spray Particles (40 <= 48, +1 DC) ONLY when low over sea!
	_downwash_root = Node3D.new()
	_downwash_root.name = "RotorDownwashRoot"
	_downwash_root.top_level = true
	_downwash_root.visible = false
	add_child(_downwash_root)

	_downwash_ring_mat = ShaderMaterial.new()
	_downwash_ring_mat.shader = _get_or_build_downwash_shader()
	_downwash_ring_mat.render_priority = 3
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


func _lookup_living_npc(npc_id: String) -> Object:
	if _living_ai == null or not is_instance_valid(_living_ai) or npc_id.is_empty():
		return null
	if _living_ai.has_method("get_npc_by_id"):
		var found_v: Variant = _living_ai.call("get_npc_by_id", npc_id)
		if found_v is Object and is_instance_valid(found_v):
			return found_v as Object
	var npcs_v: Variant = _living_ai.get("npcs")
	if npcs_v is Array:
		var arr := npcs_v as Array
		for i in range(arr.size()):
			var cand_v: Variant = arr[i]
			if cand_v is Object and is_instance_valid(cand_v):
				var cand := cand_v as Object
				if str(cand.get("npc_id")) == npc_id:
					return cand
	return null


func _rebuild_swimmer_rig() -> void:
	if _swimmer_holder == null or not is_instance_valid(_swimmer_holder):
		return
	var target_id: String = _swimmer_npc_id
	if target_id.is_empty():
		target_id = "pil_vn8618_2" if _livery_id == "navy_vn8618" else "pil_ec225_2"
	var npc_obj: Object = _lookup_living_npc(target_id)
	if _swimmer_built_from_npc and not _swimmer_rig.is_empty():
		return
	if npc_obj == null and not _swimmer_rig.is_empty():
		return
	for c in _swimmer_holder.get_children():
		c.queue_free()
	_swimmer_rig.clear()
	var fallback_seed: int = 86182 if _livery_id == "navy_vn8618" else 22502
	var src: Variant = npc_obj if npc_obj != null else fallback_seed
	_swimmer_rig = VehicleCrewVisualMount.build_standalone_avatar(_swimmer_holder, src, "sar_hoist_rappel", "sar_swimmer")
	_swimmer_built_from_npc = (npc_obj != null)


func _rebuild_victim_rig() -> void:
	if _victim_holder == null or not is_instance_valid(_victim_holder):
		return
	if _victim_built_seed == _victim_appearance_seed and not _victim_rig.is_empty():
		return
	for c in _victim_holder.get_children():
		c.queue_free()
	_victim_rig.clear()
	_victim_rig = VehicleCrewVisualMount.build_standalone_avatar(_victim_holder, _victim_appearance_seed, "sit_chair", "solas_lifejacket")
	_victim_built_seed = _victim_appearance_seed


# ==============================================================================
# CACHED PROCEDURAL MESH & SHADER BUILDERS (100% ZERO-DISCARD, 1-DC UNIFIED RIG)
# ==============================================================================

static func _get_or_build_rig_shader() -> Shader:
	if _cached_rig_shader != null:
		return _cached_rig_shader
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform float u_door_slide = 0.0;
uniform float u_hoist_vis = 0.0;
uniform vec3 u_cp0 = vec3(1.95, 2.48, -0.35);
uniform vec3 u_cp1 = vec3(1.95, 2.48, -0.35);
uniform vec3 u_cp2 = vec3(1.95, 2.48, -0.35);
uniform vec3 u_cp3 = vec3(1.95, 2.48, -0.35);
uniform vec3 u_cp4 = vec3(1.95, 2.48, -0.35);
uniform vec3 u_cp5 = vec3(1.95, 2.48, -0.35);
uniform vec3 u_cp6 = vec3(1.95, 2.48, -0.35);
uniform vec3 u_bx = vec3(1.0, 0.0, 0.0);
uniform vec3 u_by = vec3(0.0, 1.0, 0.0);
uniform vec3 u_bz = vec3(0.0, 0.0, 1.0);

varying float v_emissive;

void vertex() {
	float tag = UV.x;
	v_emissive = UV2.y;
	if (tag > 0.5 && tag < 1.5) {
		VERTEX.z += u_door_slide;
	} else if (tag >= 1.5 && tag < 2.5) {
		int seg = int(round(UV.y));
		vec3 p0 = u_cp0;
		vec3 p1 = u_cp1;
		if (seg == 1) { p0 = u_cp1; p1 = u_cp2; }
		else if (seg == 2) { p0 = u_cp2; p1 = u_cp3; }
		else if (seg == 3) { p0 = u_cp3; p1 = u_cp4; }
		else if (seg == 4) { p0 = u_cp4; p1 = u_cp5; }
		else if (seg >= 5) { p0 = u_cp5; p1 = u_cp6; }
		vec3 seg_v = p1 - p0;
		float seg_len = length(seg_v);
		vec3 d = seg_len > 0.0001 ? (seg_v / seg_len) : vec3(0.0, -1.0, 0.0);
		vec3 ref_v = abs(d.x) < 0.85 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, -1.0);
		vec3 u_ax = normalize(cross(d, ref_v));
		vec3 v_ax = normalize(cross(u_ax, d));
		vec3 center = mix(p0, p1, UV2.x);
		VERTEX = center + (u_ax * VERTEX.x + v_ax * VERTEX.z) * u_hoist_vis;
		NORMAL = normalize(u_ax * NORMAL.x + v_ax * NORMAL.z);
	} else if (tag >= 2.5) {
		vec3 ps = VERTEX * u_hoist_vis;
		VERTEX = u_cp6 + u_bx * ps.x + u_by * ps.y + u_bz * ps.z;
		NORMAL = normalize(u_bx * NORMAL.x + u_by * NORMAL.y + u_bz * NORMAL.z);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.74;
	METALLIC = 0.16;
	SPECULAR = 0.24;
	EMISSION = COLOR.rgb * (v_emissive * 3.4);
}
"""
	_cached_rig_shader = sh
	return sh


static func _get_or_build_unified_rig_mesh(livery_id: String, include_boom: bool, _with_victim: bool = false) -> ArrayMesh:
	var key := "%s_%s" % [livery_id, "1" if include_boom else "0"]
	if _rig_mesh_cache.has(key):
		return _rig_mesh_cache[key] as ArrayMesh

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	_append_static_sar_gear(st, include_boom)
	_append_sliding_door(st, livery_id)
	_append_cable_segments(st)
	_append_swimmer_and_basket(st)

	var mesh := st.commit()
	_rig_mesh_cache[key] = mesh
	return mesh


static func _append_static_sar_gear(st: SurfaceTool, include_boom: bool) -> void:
	var c_orange := Color(0.95, 0.36, 0.06)
	var c_yellow := Color(0.95, 0.74, 0.10)
	var c_steel := Color(0.32, 0.37, 0.43)
	var c_chrome := Color(0.76, 0.80, 0.85)
	var c_dark := Color(0.14, 0.16, 0.19)
	var c_grey := Color(0.48, 0.52, 0.56)
	var c_lamp := Color(1.0, 0.96, 0.82)
	var c_bay := Color(0.08, 0.10, 0.13)

	# 1. Hydraulic L-shaped Rescue Hoist Crane + Winch Drum + Emissive Work Lamp
	if include_boom:
		_st_box(st, Vector3(1.18, 2.52, -0.35), Vector3(0.14, 0.26, 0.44), c_steel, Vector3.ZERO, PART_STATIC)
		_st_beam(st, Vector3(1.16, 2.46, -0.35), HOIST_BASE_LOCAL, 0.09, 0.09, c_steel, PART_STATIC)
		_st_beam(st, HOIST_BASE_LOCAL, HOIST_TIP_LOCAL, 0.095, 0.105, c_steel, PART_STATIC)
		_st_beam(st, Vector3(1.14, 2.74, -0.35), Vector3(1.76, 2.47, -0.35), 0.055, 0.055, c_steel, PART_STATIC)
		_st_beam(st, Vector3(1.18, 2.56, -0.56), Vector3(1.56, 2.42, -0.35), 0.042, 0.042, c_steel, PART_STATIC)
		_st_beam(st, Vector3(1.18, 2.56, -0.14), Vector3(1.56, 2.42, -0.35), 0.042, 0.042, c_steel, PART_STATIC)
		_st_cyl(st, Vector3(1.42, 2.54, -0.35), 0.14, 0.14, 0.36, c_yellow, 10, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		_st_cyl(st, Vector3(1.42, 2.54, -0.35), 0.155, 0.155, 0.06, c_orange, 10, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		_st_box(st, HOIST_TIP_LOCAL + Vector3(0.0, 0.02, 0.0), Vector3(0.18, 0.18, 0.16), c_orange, Vector3.ZERO, PART_STATIC)
		_st_cyl(st, HOIST_TIP_LOCAL + Vector3(0.0, -0.12, 0.0), 0.055, 0.085, 0.12, c_dark, 8, Vector3.ZERO, PART_STATIC)
		_st_cyl(st, HOIST_TIP_LOCAL, 0.085, 0.085, 0.05, c_chrome, 10, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		# Hoist work lamp pod aimed downward (emissive lens = 1.0, 0 SpotLight3D!)
		_st_box(st, Vector3(1.72, 2.38, -0.35), Vector3(0.14, 0.09, 0.14), c_dark, Vector3.ZERO, PART_STATIC)
		_st_box(st, Vector3(1.72, 2.33, -0.35), Vector3(0.11, 0.025, 0.11), c_lamp, Vector3.ZERO, PART_STATIC, 1.0)

	# 2. Pair of Emergency Float Pods (orange-grey inflatable floatation packs flanking landing gear sponsons)
	for sx: float in [-1.0, 1.0]:
		var fx := sx * 1.84
		_st_cyl(st, Vector3(fx, 0.94, -0.28), 0.195, 0.195, 1.92, c_orange, 10, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		_st_cyl(st, Vector3(fx, 0.94, -1.38), 0.09, 0.195, 0.30, c_grey, 10, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		_st_cyl(st, Vector3(fx, 0.94,  0.82), 0.195, 0.09, 0.30, c_grey, 10, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		for sz: float in [-0.90, -0.28, 0.34]:
			_st_cyl(st, Vector3(fx, 0.94, sz), 0.208, 0.208, 0.075, c_dark, 10, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		_st_cyl(st, Vector3(sx * 0.78, 0.68, -4.55), 0.125, 0.125, 0.88, c_orange, 8, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)
		_st_cyl(st, Vector3(sx * 0.78, 0.68, -4.55), 0.135, 0.135, 0.09, c_grey, 8, Vector3(PI * 0.5, 0.0, 0.0), PART_STATIC)

		# 3. Yellow-Orange Liferaft Canister Boxes on cabin lower aft flanks
		_st_box(st, Vector3(sx * 1.24, 1.06, 1.44), Vector3(0.24, 0.32, 1.06), c_yellow, Vector3.ZERO, PART_STATIC)
		_st_box(st, Vector3(sx * 1.25, 1.06, 1.44), Vector3(0.25, 0.10, 1.08), c_orange, Vector3.ZERO, PART_STATIC)
		_st_box(st, Vector3(sx * 1.36, 1.06, 1.10), Vector3(0.03, 0.24, 0.06), c_dark, Vector3.ZERO, PART_STATIC)
		_st_box(st, Vector3(sx * 1.36, 1.06, 1.78), Vector3(0.03, 0.24, 0.06), c_dark, Vector3.ZERO, PART_STATIC)

	# 4. Dark Recessed Starboard Rescue Cabin Doorway Backing (x=1.210..1.216 -> strictly outside EC-225 glass x=1.203!)
	_st_box(st, Vector3(1.211, 1.88, -0.90), Vector3(0.012, 1.22, 2.04), c_bay, Vector3.ZERO, PART_STATIC)
	_st_box(st, Vector3(1.214, 1.29, -0.90), Vector3(0.016, 0.05, 2.04), c_yellow, Vector3.ZERO, PART_STATIC)

	# 5. Nose Belly Searchlight Gimbal Housing at SEARCHLIGHT_ORIGIN_LOCAL
	_st_cyl(st, SEARCHLIGHT_ORIGIN_LOCAL + Vector3(0.0, 0.08, 0.0), 0.12, 0.15, 0.14, c_dark, 10, Vector3.ZERO, PART_STATIC)
	_st_cyl(st, SEARCHLIGHT_ORIGIN_LOCAL + Vector3(0.0, -0.02, -0.04), 0.11, 0.11, 0.16, c_steel, 10, Vector3(0.45, 0.0, 0.0), PART_STATIC)
	_st_cyl(st, SEARCHLIGHT_ORIGIN_LOCAL + Vector3(0.0, -0.06, -0.10), 0.095, 0.095, 0.03, c_lamp, 10, Vector3(0.45, 0.0, 0.0), PART_STATIC, 1.0)


static func _append_sliding_door(st: SurfaceTool, livery_id: String) -> void:
	var c_upper := Color(0.90, 0.92, 0.93)
	var c_lower := Color(0.08, 0.17, 0.34) if livery_id == "navy_vn8618" else Color(0.09, 0.19, 0.36)
	var c_accent := Color(0.78, 0.13, 0.14) if livery_id == "navy_vn8618" else Color(0.92, 0.34, 0.08)
	var c_dark := Color(0.14, 0.16, 0.19)
	var c_metal := Color(0.68, 0.72, 0.76)
	var c_glass := Color(0.14, 0.24, 0.34)

	# Door slab baked at DOOR_CLOSED_LOCAL (x=1.244, slab x in [1.226..1.262] -> strictly outside handle x=1.225!)
	var o := DOOR_CLOSED_LOCAL
	_st_box(st, o + Vector3(0.0,  0.22, 0.0), Vector3(0.036, 0.78, 2.06), c_upper, Vector3.ZERO, PART_DOOR)
	_st_box(st, o + Vector3(0.0, -0.40, 0.0), Vector3(0.036, 0.44, 2.06), c_lower, Vector3.ZERO, PART_DOOR)
	_st_box(st, o + Vector3(0.008, -0.14, 0.0), Vector3(0.028, 0.16, 2.04), c_accent, Vector3.ZERO, PART_DOOR)
	# Perimeter rubber door seal frame
	_st_box(st, o + Vector3(0.0,  0.61, 0.0), Vector3(0.042, 0.04, 2.08), c_dark, Vector3.ZERO, PART_DOOR)
	_st_box(st, o + Vector3(0.0, -0.61, 0.0), Vector3(0.042, 0.04, 2.08), c_dark, Vector3.ZERO, PART_DOOR)
	_st_box(st, o + Vector3(0.0,  0.0, -1.02), Vector3(0.042, 1.24, 0.04), c_dark, Vector3.ZERO, PART_DOOR)
	_st_box(st, o + Vector3(0.0,  0.0,  1.02), Vector3(0.042, 1.24, 0.04), c_dark, Vector3.ZERO, PART_DOOR)
	# 2 Cabin Door Windows + Recessed Handle
	for wz: float in [-0.38, 0.56]:
		_st_box(st, o + Vector3(0.014, 0.16, wz), Vector3(0.020, 0.48, 0.58), c_dark, Vector3.ZERO, PART_DOOR)
		_st_box(st, o + Vector3(0.020, 0.16, wz), Vector3(0.016, 0.38, 0.48), c_glass, Vector3.ZERO, PART_DOOR)
	_st_box(st, o + Vector3(0.028, -0.22, -0.78), Vector3(0.026, 0.06, 0.26), c_metal, Vector3.ZERO, PART_DOOR)


static func _append_cable_segments(st: SurfaceTool) -> void:
	# 6 smooth steel cable cylinder tubes (r=0.024m, 6-sided) driven by u_cp0..u_cp6 in vertex shader (0 alloc!)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.024
	cm.bottom_radius = 0.024
	cm.height = 1.0
	cm.radial_segments = 6
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	var arrs := cm.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var c_cable := Color(0.68, 0.73, 0.79)

	for seg in range(CABLE_SEGMENTS):
		var uv_tag := Vector2(PART_CABLE, float(seg))
		for k in range(idxs.size()):
			var vi := idxs[k]
			var v := verts[vi]
			var end_t := clampf(v.y + 0.5, 0.0, 1.0)
			st.set_color(c_cable)
			st.set_uv(uv_tag)
			st.set_uv2(Vector2(end_t, 0.0))
			st.set_normal(nrms[vi])
			st.add_vertex(Vector3(v.x, 0.0, v.z))


static func _append_swimmer_and_basket(st: SurfaceTool) -> void:
	var c_inox := Color(0.76, 0.80, 0.85)
	var c_orange := Color(0.96, 0.36, 0.06)
	var c_yellow := Color(0.95, 0.76, 0.12)

	# Origin (0,0,0) = Hoist Hook Block at cable bottom knot u_cp6!
	_st_box(st, Vector3(0.0, -0.08, 0.0), Vector3(0.16, 0.20, 0.16), c_yellow, Vector3.ZERO, PART_BASKET)
	_st_cyl(st, Vector3(0.0, -0.22, 0.0), 0.035, 0.035, 0.12, c_inox, 6, Vector3.ZERO, PART_BASKET)

	# 4 Stainless Bridle Cables suspending Inox-Orange Rescue Basket at Y = -1.28m
	var basket_y := BASKET_FLOOR_LOCAL_Y
	var b_hw := 0.44
	var b_hl := 0.68
	var hook_pt := Vector3(0.0, -0.24, 0.0)
	for cx: float in [-b_hw, b_hw]:
		for cz: float in [-b_hl, b_hl]:
			_st_beam(st, hook_pt, Vector3(cx, basket_y + 0.42, cz), 0.018, 0.018, c_inox, PART_BASKET)

	# Yellow swimmer safety harness tether from winch hook to real 25-bone rescue swimmer rig
	_st_beam(st, hook_pt, Vector3(0.56, -0.46, 0.0), 0.030, 0.030, c_yellow, PART_BASKET)

	# Inox-Orange Rescue Basket (Tubular Stainless Cage + Orange Flotation Rim + Grate Floor)
	_st_box(st, Vector3(0.0, basket_y, 0.0), Vector3(b_hw * 2.0, 0.08, b_hl * 2.0), c_inox, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3(-b_hw, basket_y + 0.42, 0.0), Vector3(0.06, 0.09, b_hl * 2.04), c_orange, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3( b_hw, basket_y + 0.42, 0.0), Vector3(0.06, 0.09, b_hl * 2.04), c_orange, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3(0.0, basket_y + 0.42, -b_hl), Vector3(b_hw * 2.04, 0.09, 0.06), c_orange, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3(0.0, basket_y + 0.42,  b_hl), Vector3(b_hw * 2.04, 0.09, 0.06), c_orange, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3(-b_hw, basket_y + 0.21, 0.0), Vector3(0.035, 0.04, b_hl * 2.0), c_inox, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3( b_hw, basket_y + 0.21, 0.0), Vector3(0.035, 0.04, b_hl * 2.0), c_inox, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3(0.0, basket_y + 0.21, -b_hl), Vector3(b_hw * 2.0, 0.04, 0.035), c_inox, Vector3.ZERO, PART_BASKET)
	_st_box(st, Vector3(0.0, basket_y + 0.21,  b_hl), Vector3(b_hw * 2.0, 0.04, 0.035), c_inox, Vector3.ZERO, PART_BASKET)
	for vx: float in [-b_hw, b_hw]:
		for vz: float in [-b_hl, 0.0, b_hl]:
			_st_box(st, Vector3(vx, basket_y + 0.21, vz), Vector3(0.04, 0.42, 0.04), c_inox, Vector3.ZERO, PART_BASKET)


static func _get_or_build_searchlight_mesh() -> CylinderMesh:
	if _cached_searchlight_mesh != null:
		return _cached_searchlight_mesh
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
void fragment() {
	float v_norm = clamp(UV.y * 2.0, 0.0, 1.0);
	float along = clamp(1.0 - UV.y * 2.0, 0.0, 1.0);
	float len_fade = pow(along, 1.55) * smoothstep(0.0, 0.08, v_norm);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	ALBEDO = vec3(0.96, 0.98, 1.0);
	ALPHA = 0.24 * len_fade * edge_fade;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.render_priority = 3
	_cached_searchlight_mat = mat

	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 4.6
	cm.height = 32.0
	cm.radial_segments = 16
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	cm.material = mat
	_cached_searchlight_mesh = cm
	return cm


static func _get_or_build_downwash_quad() -> PlaneMesh:
	if _cached_downwash_quad != null:
		return _cached_downwash_quad
	var pm := PlaneMesh.new()
	pm.size = Vector2(DOWNWASH_RING_RADIUS_M * 2.2, DOWNWASH_RING_RADIUS_M * 2.2)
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
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);

	float ring_outer = smoothstep(1.0, 0.62, r) * smoothstep(0.18, 0.56, r);
	float ring_inner = smoothstep(0.68, 0.36, r) * smoothstep(0.05, 0.32, r) * 0.55;

	float spiral_a = sin(ang * 5.0 - u_time * 7.5 + r * 9.0) * 0.5 + 0.5;
	float spiral_b = cos(ang * 8.0 - u_time * 10.5 - r * 14.0) * 0.5 + 0.5;
	float ripples = sin(r * 24.0 - u_time * 8.5) * 0.5 + 0.5;

	float foam = (ring_outer * (0.58 + 0.52 * spiral_a) + ring_inner * (0.58 + 0.50 * spiral_b)) * (0.72 + 0.36 * ripples);
	float alpha = clamp(foam * u_intensity * 0.92, 0.0, 0.88);
	ALBEDO = mix(vec3(0.84, 0.94, 0.99), vec3(1.0, 1.0, 1.0), clamp(spiral_a * 0.60 + ripples * 0.40 + 0.15, 0.0, 1.0));
	ALPHA = alpha;
}
"""
	_cached_downwash_shader = sh
	return sh


static func _get_or_build_spray_proc_mat() -> ParticleProcessMaterial:
	if _cached_spray_proc_mat != null:
		return _cached_spray_proc_mat
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3.UP
	pm.emission_ring_height = 0.4
	pm.emission_ring_radius = 6.2
	pm.emission_ring_inner_radius = 2.8
	pm.direction = Vector3(0.0, 0.35, 0.0)
	pm.spread = 85.0
	pm.initial_velocity_min = 3.2
	pm.initial_velocity_max = 6.8
	pm.radial_velocity_min = 3.5
	pm.radial_velocity_max = 7.2
	pm.gravity = Vector3(0.0, -3.4, 0.0)
	pm.damping_min = 1.6
	pm.damping_max = 2.8
	pm.scale_min = 1.6
	pm.scale_max = 3.6
	pm.color = Color(0.94, 0.98, 1.0, 0.54)
	_cached_spray_proc_mat = pm
	return pm


static func _get_or_build_spray_quad() -> QuadMesh:
	if _cached_spray_quad != null:
		return _cached_spray_quad
	if _cached_spray_tex == null and ResourceLoader.exists("res://assets/textures/ocean_spray_puff.png"):
		_cached_spray_tex = load("res://assets/textures/ocean_spray_puff.png") as Texture2D

	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(0.96, 0.99, 1.0, 0.62)
	if _cached_spray_tex != null:
		mat.albedo_texture = _cached_spray_tex
	mat.render_priority = 3

	var qm := QuadMesh.new()
	qm.size = Vector2(1.4, 1.4)
	qm.material = mat
	_cached_spray_quad = qm
	return qm


# ==============================================================================
# SURFACETOOL GEOMETRY HELPERS (WITH PART TAG UV & EMISSIVE FLAG UV2)
# ==============================================================================

static func _st_append_prim(st: SurfaceTool, mesh: PrimitiveMesh, xform: Transform3D, col: Color, part_tag: float, emissive_f: float = 0.0) -> void:
	var arrs := mesh.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var n_basis := xform.basis.inverse().transposed()
	var uv_v := Vector2(part_tag, 0.0)
	var uv2_v := Vector2(0.0, emissive_f)
	for k in range(idxs.size()):
		var vi := idxs[k]
		st.set_color(col)
		st.set_uv(uv_v)
		st.set_uv2(uv2_v)
		st.set_normal((n_basis * nrms[vi]).normalized())
		st.add_vertex(xform * verts[vi])


static func _st_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_eul: Vector3 = Vector3.ZERO, part_tag: float = 0.0, emissive_f: float = 0.0) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	var b := Basis.from_euler(rot_eul) if rot_eul != Vector3.ZERO else Basis.IDENTITY
	_st_append_prim(st, bm, Transform3D(b, pos), col, part_tag, emissive_f)


static func _st_cyl(st: SurfaceTool, pos: Vector3, r_top: float, r_bot: float, h: float, col: Color, segs: int = 8, rot_eul: Vector3 = Vector3.ZERO, part_tag: float = 0.0, emissive_f: float = 0.0) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	var b := Basis.from_euler(rot_eul) if rot_eul != Vector3.ZERO else Basis.IDENTITY
	_st_append_prim(st, cm, Transform3D(b, pos), col, part_tag, emissive_f)


static func _st_beam(st: SurfaceTool, p0: Vector3, p1: Vector3, w: float, h: float, col: Color, part_tag: float = 0.0, emissive_f: float = 0.0) -> void:
	var d := p1 - p0
	var seg_len := d.length()
	if seg_len < 0.001:
		return
	var mid := (p0 + p1) * 0.5
	var dir := d / seg_len
	var up := Vector3.UP if absf(dir.y) < 0.94 else Vector3.RIGHT
	var b := Basis.looking_at(dir, up)
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, seg_len)
	_st_append_prim(st, bm, Transform3D(b, mid), col, part_tag, emissive_f)
