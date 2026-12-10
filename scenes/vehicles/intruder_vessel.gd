extends Node3D
class_name IntruderVessel

## v15.0.0 Exterior Foreign Surveillance Vessel ("Tau Trinh Sat / Giam Sat Nuoc Ngoai 4601")
## Dimensions: ~72.0 m long (bow -Z at -36.0, stern +Z at +36.0) x 12.5 m wide (x in [-6.25, +6.25])
## Exterior-only model with strictly <= 6 MeshInstance3D / Draw Calls when active, 0 DC when hidden:
##   DC 1: HullAndFendersMesh   - Lofted hull w/ bulbous bow, flared sides, raised forecastle, stern helideck,
##                                red-grey diagonal hull band, orange rubber fenders & lifebuoys (HullMat)
##   DC 2: SuperstructureMesh   - 3-tier superstructure, 2 bridge wings, twin funnels, white radar dome,
##                                lattice mast, bow anchor windlass & bow safety rails (SuperMat)
##   DC 3: BridgeGlassMesh      - Dark reflective opaque bridge windows across tiers & wings (DarkGlassMat)
##   DC 4: HullNumberMesh       - Crisp procedural "4601" & red-grey band plates on port/starboard hull (LiveryMat)
##   DC 5: BowWakeMesh          - Unshaded soft-alpha bow wave-cut & waterline foam ribbon (WakeMat)
##   DC 6: SprayImpactMesh      - Single water-cannon impact splash mesh toggled via visible + sin(t) wobble (SprayMat)
##
## Metal iOS 30/60 FPS Guardrails:
## - 0 interior, 0 dynamic point/spot lights, cast_shadow = SHADOW_CASTING_SETTING_OFF on ALL meshes,
##   visibility fade disabled, 0 particle emitters, 0 per-frame heap allocations in _process(),
##   collision_layer = 2 ONLY while visible (0 when hidden), set_process(false) when hidden, full _exit_tree() cleanup.

signal state_changed(new_state: int)
signal suppression_changed(pct: float)
signal retreated_offshore()

const STATE_HIDDEN: int = 0
const STATE_APPROACHING: int = 1
const STATE_LOITERING: int = 2
const STATE_RETREATING: int = 3

const HULL_LENGTH_M: float = 72.0
const HULL_HALF_LEN_M: float = 36.0
const HULL_BEAM_M: float = 12.5
const HULL_HALF_BEAM_M: float = 6.25
const FOOTPRINT_ID: String = "intruder_vessel_4601"

const APPROACH_SPEED_MPS: float = 6.67    # ~24.0 km/h
const LOITER_SPEED_MPS: float = 5.40      # ~19.4 km/h
const RETREAT_SPEED_MPS: float = 8.90     # ~32.0 km/h
const TURN_RATE_RAD: float = 0.42
const PERIMETER_MIN_M: float = 380.0
const PERIMETER_MAX_M: float = 460.0
const RETREAT_HIDE_DIST_M: float = 3250.0
const DEFAULT_APPROACH_DIST_M: float = 1400.0
const SPRAY_SUPPRESS_RATE_PCT_PER_SEC: float = 14.0
const SPRAY_HOLD_GRACE_SEC: float = 0.40
const VIS_RANGE_END_M: float = 2800.0

## 13-station hull loft from bow (-36.0m) to stern (+36.0m):
## [z, w_keel, w_wl, w_deck, y_keel, y_wl, y_deck, y_bulwark]
const HULL_STATIONS: Array[Array] = [
	[-36.0, 0.06, 0.14, 0.32, -1.55, 0.25, 5.40, 6.20], # 0: Sharp flared bow stem
	[-33.5, 0.55, 1.35, 2.35, -2.10, 0.20, 5.15, 5.90], # 1: Bow shoulder
	[-29.0, 1.85, 3.20, 4.30, -2.35, 0.16, 4.88, 5.58], # 2: Forward forecastle flare
	[-22.5, 3.65, 4.95, 5.65, -2.45, 0.14, 4.65, 5.30], # 3: Forecastle mid
	[-14.5, 4.85, 5.85, 6.18, -2.50, 0.12, 4.55, 5.15], # 4: Forecastle break
	[-11.5, 5.15, 6.08, 6.25, -2.50, 0.12, 3.65, 4.30], # 5: Main deck step-down
	[ -4.0, 5.35, 6.18, 6.25, -2.50, 0.12, 3.55, 4.20], # 6: Midships forward
	[  5.0, 5.35, 6.18, 6.25, -2.50, 0.12, 3.55, 4.20], # 7: Midships aft
	[ 14.5, 5.10, 5.95, 6.15, -2.40, 0.14, 3.55, 4.18], # 8: Aft hangar deck start
	[ 22.0, 4.55, 5.55, 5.90, -2.15, 0.16, 3.60, 4.12], # 9: Helideck forward
	[ 28.5, 3.85, 5.00, 5.55, -1.85, 0.18, 3.62, 4.08], # 10: Helideck mid
	[ 33.5, 3.25, 4.45, 5.10, -1.55, 0.22, 3.65, 4.05], # 11: Quarter stern
	[ 36.0, 2.95, 4.10, 4.80, -1.35, 0.25, 3.65, 4.02], # 12: Transom stern
]

var _state: int = STATE_HIDDEN
var _suppression_pct: float = 0.0
var _target_xz: Vector2 = Vector2(220.0, 2620.0)
var _target_label: String = "Giàn ĐẠI HÙNG-TS"
var _retreat_dir_xz: Vector2 = Vector2(0.7071, 0.7071)

var _pos_xz: Vector2 = Vector2(1200.0, 3400.0)
var _yaw: float = 0.0
var _speed_mps: float = 0.0
var _orbit_angle: float = 0.0
var _orbit_dir: float = 1.0
var _anim_t: float = 0.0
var _heave_y: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0

var _spray_active_timer: float = 0.0
var _spray_side_sign: float = 1.0
var _shudder_phase: float = 0.0

var _ocean_physics: Node = null
var _game_state: Node = null
var _footprint_registered: bool = false

## Visuals & Collider (strictly <= 6 MeshInstance3D total)
var _hull_pivot: Node3D = null
var _hull_mesh_inst: MeshInstance3D = null           # DC 1
var _super_mesh_inst: MeshInstance3D = null          # DC 2
var _glass_mesh_inst: MeshInstance3D = null          # DC 3
var _livery_mesh_inst: MeshInstance3D = null         # DC 4
var _wake_mesh_inst: MeshInstance3D = null           # DC 5
var _spray_impact_mesh: MeshInstance3D = null        # DC 6 (toggled via visible)
var _hull_body: StaticBody3D = null
var _hull_col_shape: CollisionShape3D = null
var _mesh_refs: Array[MeshInstance3D] = []

var _mat_hull: StandardMaterial3D = null
var _mat_super: StandardMaterial3D = null
var _mat_glass: StandardMaterial3D = null
var _mat_livery: StandardMaterial3D = null
var _mat_wake: StandardMaterial3D = null
var _mat_spray: StandardMaterial3D = null
var _livery_tex: ImageTexture = null


func _ready() -> void:
	name = "IntruderVessel4601"
	add_to_group("intruder_vessel")
	set_meta("no_batch", true)
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_game_state = get_node_or_null("/root/GameState")
	_build_vessel_geometry()
	hide_and_reset()


func _exit_tree() -> void:
	_unregister_footprint()
	for mi: MeshInstance3D in _mesh_refs:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			mi.mesh = null
	_mesh_refs.clear()
	if _mat_livery != null:
		_mat_livery.albedo_texture = null
	_livery_tex = null
	_mat_hull = null
	_mat_super = null
	_mat_glass = null
	_mat_livery = null
	_mat_wake = null
	_mat_spray = null
	_hull_mesh_inst = null
	_super_mesh_inst = null
	_glass_mesh_inst = null
	_livery_mesh_inst = null
	_wake_mesh_inst = null
	_spray_impact_mesh = null
	_hull_col_shape = null
	_hull_body = null
	_hull_pivot = null
	_ocean_physics = null
	_game_state = null


# ==============================================================================
# PUBLIC API
# ==============================================================================
func deploy_near_target(target_xz: Vector2, approach_from_xz: Vector2, target_label: String = "") -> void:
	_target_xz = target_xz
	_target_label = target_label.strip_edges()
	if _target_label.is_empty():
		_target_label = "Giàn ĐẠI HÙNG-TS"

	var away_vec := approach_from_xz - target_xz
	var spawn_dist := away_vec.length()
	var away_dir := Vector2(0.76, 0.65).normalized()
	if spawn_dist > 10.0:
		away_dir = away_vec / spawn_dist
	if spawn_dist < 850.0 or spawn_dist > 2200.0:
		_pos_xz = target_xz + away_dir * DEFAULT_APPROACH_DIST_M
	else:
		_pos_xz = approach_from_xz

	_retreat_dir_xz = away_dir
	var to_target := _target_xz - _pos_xz
	_yaw = atan2(-to_target.x, -to_target.y)
	_orbit_angle = atan2(_pos_xz.y - _target_xz.y, _pos_xz.x - _target_xz.x)
	_orbit_dir = 1.0
	_speed_mps = APPROACH_SPEED_MPS * 0.85
	_suppression_pct = 0.0
	_spray_active_timer = 0.0
	_heave_y = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0

	_set_state(STATE_APPROACHING)
	visible = true
	if _hull_body != null and is_instance_valid(_hull_body):
		_hull_body.collision_layer = 2
	if _spray_impact_mesh != null and is_instance_valid(_spray_impact_mesh):
		_spray_impact_mesh.visible = false
	if _wake_mesh_inst != null and is_instance_valid(_wake_mesh_inst):
		_wake_mesh_inst.visible = true

	_apply_ocean_transform(0.016, true)
	_register_footprint()
	set_process(true)


func receive_water_cannon_spray(dt: float, impact_world_pos: Vector3, boost_mult: float = 1.0) -> float:
	if _state != STATE_APPROACHING and _state != STATE_LOITERING:
		return _suppression_pct
	var safe_dt := clampf(dt, 0.0, 0.5)
	if safe_dt <= 0.0:
		return _suppression_pct

	var mult := clampf(boost_mult, 0.5, 2.5)
	if absf(boost_mult - 1.0) < 0.01 and impact_world_pos.is_finite():
		var d_src := get_world_pos().distance_to(impact_world_pos)
		if d_src > 10.0 and d_src < 140.0:
			mult = 1.35
	_suppression_pct = clampf(_suppression_pct + SPRAY_SUPPRESS_RATE_PCT_PER_SEC * mult * safe_dt, 0.0, 100.0)
	_spray_active_timer = SPRAY_HOLD_GRACE_SEC

	if impact_world_pos.is_finite():
		var local_hit := to_local(impact_world_pos)
		_spray_side_sign = -1.0 if local_hit.x < 0.0 else 1.0
	if _spray_impact_mesh != null and is_instance_valid(_spray_impact_mesh):
		_spray_impact_mesh.visible = true
		_spray_impact_mesh.position.x = _spray_side_sign * (HULL_HALF_BEAM_M + 0.35)
		_spray_impact_mesh.scale.x = _spray_side_sign

	suppression_changed.emit(_suppression_pct)

	if _suppression_pct >= 100.0:
		_begin_retreat()
	return _suppression_pct


func hide_and_reset() -> void:
	_state = STATE_HIDDEN
	_suppression_pct = 0.0
	_speed_mps = 0.0
	_spray_active_timer = 0.0
	visible = false
	if _spray_impact_mesh != null and is_instance_valid(_spray_impact_mesh):
		_spray_impact_mesh.visible = false
	if _hull_body != null and is_instance_valid(_hull_body):
		_hull_body.collision_layer = 0
	_unregister_footprint()
	set_process(false)


func get_world_pos() -> Vector3:
	if is_inside_tree():
		return global_position
	return Vector3(_pos_xz.x, _heave_y, _pos_xz.y)


func get_suppression_pct() -> float:
	return _suppression_pct


func is_active() -> bool:
	return _state != STATE_HIDDEN and visible


func get_state() -> int:
	return _state


func get_target_label() -> String:
	return _target_label


func get_speed_kmh() -> float:
	return _speed_mps * 3.6


func get_state_label_vi() -> String:
	match _state:
		STATE_APPROACHING:
			return "Đang tiến áp sát %s" % _target_label
		STATE_LOITERING:
			return "Đang lượn vòng gây sức ép quanh %s" % _target_label
		STATE_RETREATING:
			return "Đang quay đầu rút chạy ra ngoài khơi"
		_:
			return "Không có mục tiêu"


func get_draw_call_count() -> int:
	if not visible or _state == STATE_HIDDEN:
		return 0
	var dc := 0
	for mi: MeshInstance3D in _mesh_refs:
		if mi != null and is_instance_valid(mi) and mi.visible and mi.mesh != null:
			dc += mi.mesh.get_surface_count()
	return dc


# ==============================================================================
# SIMULATION LOOP (ZERO PER-FRAME HEAP ALLOCATIONS)
# ==============================================================================
func _process(delta: float) -> void:
	if _state == STATE_HIDDEN or not visible:
		set_process(false)
		return
	if _game_state != null and (
		bool(_game_state.get("title_screen_open"))
		or bool(_game_state.get("cinematic_playing"))
		or bool(_game_state.get("time_paused"))
	):
		return

	var dt := minf(delta, 0.10)
	_anim_t = fmod(_anim_t + dt, TAU * 64.0)

	_step_kinematics(dt)
	if _state == STATE_HIDDEN:
		return

	_update_spray_and_wake(dt)
	_apply_ocean_transform(dt, false)
	_register_footprint()


func _step_kinematics(dt: float) -> void:
	var to_target := _target_xz - _pos_xz
	var dist_to_target := to_target.length()

	match _state:
		STATE_APPROACHING:
			if dist_to_target <= PERIMETER_MAX_M:
				_orbit_angle = atan2(_pos_xz.y - _target_xz.y, _pos_xz.x - _target_xz.x)
				_set_state(STATE_LOITERING)
			else:
				var aim_yaw := atan2(-to_target.x, -to_target.y)
				_yaw = _step_angle(_yaw, aim_yaw, TURN_RATE_RAD * dt)
				_speed_mps = move_toward(_speed_mps, APPROACH_SPEED_MPS, 1.8 * dt)

		STATE_LOITERING:
			# Circle & pressure target along 380-460 m perimeter smoothly
			var desired_r := lerpf(PERIMETER_MIN_M, PERIMETER_MAX_M, 0.5 + 0.5 * sin(_anim_t * 0.11))
			var ang_step := (LOITER_SPEED_MPS / maxf(desired_r, 380.0)) * dt * _orbit_dir
			_orbit_angle = wrapf(_orbit_angle + ang_step, -PI, PI)
			var orbit_pt := Vector2(
				_target_xz.x + cos(_orbit_angle) * desired_r,
				_target_xz.y + sin(_orbit_angle) * desired_r
			)
			var to_orb := orbit_pt - _pos_xz
			if to_orb.length_squared() > 1.0:
				var orb_yaw := atan2(-to_orb.x, -to_orb.y)
				_yaw = _step_angle(_yaw, orb_yaw, TURN_RATE_RAD * 1.15 * dt)
			_speed_mps = move_toward(_speed_mps, LOITER_SPEED_MPS, 1.6 * dt)

		STATE_RETREATING:
			var retreat_yaw := atan2(-_retreat_dir_xz.x, -_retreat_dir_xz.y)
			_yaw = _step_angle(_yaw, retreat_yaw, TURN_RATE_RAD * 1.35 * dt)
			_speed_mps = move_toward(_speed_mps, RETREAT_SPEED_MPS, 2.4 * dt)
			if dist_to_target >= RETREAT_HIDE_DIST_M:
				retreated_offshore.emit()
				hide_and_reset()
				return

	var fwd_x := -sin(_yaw)
	var fwd_z := -cos(_yaw)
	_pos_xz.x += fwd_x * _speed_mps * dt
	_pos_xz.y += fwd_z * _speed_mps * dt

	if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("push_out_other_ships"):
		_pos_xz = _ocean_physics.push_out_other_ships(FOOTPRINT_ID, _pos_xz, HULL_HALF_BEAM_M)


func _update_spray_and_wake(dt: float) -> void:
	if _spray_active_timer > 0.0:
		_spray_active_timer = maxf(0.0, _spray_active_timer - dt)
		_shudder_phase = fmod(_shudder_phase + dt * 19.0, TAU * 16.0)
		if _spray_impact_mesh != null and is_instance_valid(_spray_impact_mesh):
			_spray_impact_mesh.visible = true
			var wobble_y := 1.0 + sin(_shudder_phase) * 0.14
			var wobble_z := 1.0 + cos(_shudder_phase * 0.78) * 0.12
			_spray_impact_mesh.scale = Vector3(_spray_side_sign * (0.94 + sin(_shudder_phase * 1.15) * 0.10), wobble_y, wobble_z)
			_spray_impact_mesh.position.y = 3.2 + sin(_shudder_phase * 0.65) * 0.35
	elif _spray_impact_mesh != null and is_instance_valid(_spray_impact_mesh) and _spray_impact_mesh.visible:
		_spray_impact_mesh.visible = false

	if _wake_mesh_inst != null and is_instance_valid(_wake_mesh_inst):
		var spd_ratio := clampf(_speed_mps / APPROACH_SPEED_MPS, 0.25, 1.35)
		_wake_mesh_inst.scale = Vector3(1.0 + sin(_anim_t * 2.6) * 0.03, 1.0, spd_ratio)


func _apply_ocean_transform(dt: float, snap: bool) -> void:
	var wave_y := 0.0
	var wave_n := Vector3.UP

	if _ocean_physics != null and is_instance_valid(_ocean_physics):
		wave_y = float(_ocean_physics.sample_wave_height(_pos_xz.x, _pos_xz.y))
		var wn: Vector3 = _ocean_physics.sample_wave_normal(_pos_xz.x, _pos_xz.y, 7.5)
		if wn.is_finite() and wn.length_squared() > 1e-6:
			wave_n = wn.normalized()

	# Project wave normal into ship-local pitch and roll
	var fwd_x := -sin(_yaw)
	var fwd_z := -cos(_yaw)
	var right_x := cos(_yaw)
	var right_z := -sin(_yaw)
	var slope_fwd := wave_n.x * fwd_x + wave_n.z * fwd_z
	var slope_right := wave_n.x * right_x + wave_n.z * right_z

	var shudder_roll := 0.0
	var shudder_pitch := 0.0
	if _spray_active_timer > 0.0:
		shudder_roll = -_spray_side_sign * 0.032 + sin(_shudder_phase * 0.9) * 0.012
		shudder_pitch = cos(_shudder_phase * 0.7) * 0.008

	var target_pitch := clampf(-slope_fwd * 0.55 + shudder_pitch, -0.18, 0.18)
	var target_roll := clampf(slope_right * 0.68 + shudder_roll, -0.24, 0.24)
	var target_y := wave_y - 0.18

	if snap:
		_heave_y = target_y
		_pitch_rad = target_pitch
		_roll_rad = target_roll
	else:
		var k := clampf(dt * 4.2, 0.0, 1.0)
		_heave_y = lerpf(_heave_y, target_y, k)
		_pitch_rad = lerpf(_pitch_rad, target_pitch, k)
		_roll_rad = lerpf(_roll_rad, target_roll, k)

	position = Vector3(_pos_xz.x, _heave_y, _pos_xz.y)
	rotation = Vector3(0.0, _yaw, 0.0)
	if _hull_pivot != null and is_instance_valid(_hull_pivot):
		_hull_pivot.rotation = Vector3(_pitch_rad, 0.0, _roll_rad)


func _begin_retreat() -> void:
	if _state == STATE_RETREATING:
		return
	var away_target := _pos_xz - _target_xz
	var away_island := _pos_xz - Vector2(0.0, -240.0)
	var dir_sum := Vector2.ZERO
	if away_target.length_squared() > 1.0:
		dir_sum += away_target.normalized()
	if away_island.length_squared() > 1.0:
		dir_sum += away_island.normalized() * 0.6
	_retreat_dir_xz = dir_sum.normalized() if dir_sum.length_squared() > 0.01 else Vector2(0.75, 0.66).normalized()
	_set_state(STATE_RETREATING)


func _set_state(new_state: int) -> void:
	if _state == new_state:
		return
	_state = new_state
	state_changed.emit(_state)


func _register_footprint() -> void:
	if _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("register_ship_footprint"):
		_ocean_physics.register_ship_footprint(
			FOOTPRINT_ID,
			_pos_xz,
			Vector2(-sin(_yaw), -cos(_yaw)),
			HULL_HALF_LEN_M,
			HULL_HALF_BEAM_M
		)
		_footprint_registered = true


func _unregister_footprint() -> void:
	if _footprint_registered and _ocean_physics != null and is_instance_valid(_ocean_physics) and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint(FOOTPRINT_ID)
	_footprint_registered = false


static func _step_angle(cur: float, target: float, max_step: float) -> float:
	var diff := wrapf(target - cur, -PI, PI)
	if absf(diff) <= max_step:
		return target
	return wrapf(cur + signf(diff) * max_step, -PI, PI)


# ==============================================================================
# PROCEDURAL 3D EXTERIOR BUILDER (STRICTLY 6 DRAW CALLS MAX, 0 DYNAMIC LIGHTS)
# ==============================================================================
func _build_vessel_geometry() -> void:
	_hull_pivot = Node3D.new()
	_hull_pivot.name = "HullPivot"
	add_child(_hull_pivot)

	_init_materials()
	_build_hull_and_fenders_dc1()
	_build_superstructure_dc2()
	_build_bridge_glass_dc3()
	_build_hull_number_livery_dc4()
	_build_bow_wake_dc5()
	_build_spray_impact_dc6()
	_mesh_refs.clear()
	_mesh_refs.append(_hull_mesh_inst)
	_mesh_refs.append(_super_mesh_inst)
	_mesh_refs.append(_glass_mesh_inst)
	_mesh_refs.append(_livery_mesh_inst)
	_mesh_refs.append(_wake_mesh_inst)
	_mesh_refs.append(_spray_impact_mesh)
	_build_hull_collider()


func _init_materials() -> void:
	_mat_hull = StandardMaterial3D.new()
	_mat_hull.vertex_color_use_as_albedo = true
	_mat_hull.albedo_color = Color.WHITE
	_mat_hull.roughness = 0.72
	_mat_hull.metallic = 0.14
	_mat_hull.metallic_specular = 0.24

	_mat_super = StandardMaterial3D.new()
	_mat_super.vertex_color_use_as_albedo = true
	_mat_super.albedo_color = Color.WHITE
	_mat_super.roughness = 0.68
	_mat_super.metallic = 0.18
	_mat_super.metallic_specular = 0.26

	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color(0.05, 0.10, 0.15)
	_mat_glass.roughness = 0.12
	_mat_glass.metallic = 0.38
	_mat_glass.metallic_specular = 0.65

	_livery_tex = _generate_hull_livery_texture()
	_mat_livery = StandardMaterial3D.new()
	_mat_livery.albedo_texture = _livery_tex
	_mat_livery.roughness = 0.64
	_mat_livery.metallic = 0.10
	_mat_livery.metallic_specular = 0.22
	_mat_livery.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	_mat_wake = StandardMaterial3D.new()
	_mat_wake.vertex_color_use_as_albedo = true
	_mat_wake.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_wake.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_wake.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_wake.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_spray = StandardMaterial3D.new()
	_mat_spray.vertex_color_use_as_albedo = true
	_mat_spray.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_spray.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_spray.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_spray.cull_mode = BaseMaterial3D.CULL_DISABLED


func _configure_mesh_instance(mi: MeshInstance3D, vis_end: float = VIS_RANGE_END_M) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vis_end
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	mi.set_meta("no_batch", true)


func _build_hull_and_fenders_dc1() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_bottom := Color(0.46, 0.14, 0.12)      # Antifouling dark oxide red
	var col_boot := Color(0.15, 0.18, 0.22)        # Dark waterline boot-top
	var col_hull := Color(0.84, 0.86, 0.89)        # Grey-white surveillance hull
	var col_stripe_red := Color(0.76, 0.16, 0.16)  # Fictional red-grey identification stripe
	var col_stripe_gry := Color(0.38, 0.43, 0.48)  # Companion grey diagonal band
	var col_deck := Color(0.32, 0.36, 0.40)        # Non-skid grey steel deck
	var col_heli_pad := Color(0.24, 0.27, 0.30)    # Stern helideck asphalt-grey
	var col_heli_ring := Color(0.92, 0.80, 0.22)   # Yellow helideck landing circle
	var col_fender := Color(0.92, 0.40, 0.08)      # International orange rubber fenders
	var col_buoy := Color(0.96, 0.32, 0.06)        # Orange lifebuoys

	# 1. Lofted hull shells (port and starboard) across 13 stations
	for i in range(HULL_STATIONS.size() - 1):
		var a: Array = HULL_STATIONS[i]
		var b: Array = HULL_STATIONS[i + 1]
		var za: float = float(a[0])
		var zb: float = float(b[0])
		var wka: float = float(a[1])
		var wkb: float = float(b[1])
		var wwa: float = float(a[2])
		var wwb: float = float(b[2])
		var wda: float = float(a[3])
		var wdb: float = float(b[3])
		var yka: float = float(a[4])
		var ykb: float = float(b[4])
		var ywa: float = float(a[5])
		var ywb: float = float(b[5])
		var yda: float = float(a[6])
		var ydb: float = float(b[6])
		var yba: float = float(a[7])
		var ybb: float = float(b[7])

		var side_col := col_hull
		if i == 2:
			side_col = col_stripe_red
		elif i == 3:
			side_col = col_stripe_gry

		for s_idx in range(2):
			var sgn := -1.0 if s_idx == 0 else 1.0
			var out_side := Vector3(sgn, 0.15, 0.0)
			# Keel to waterline (antifouling bottom)
			var p0 := Vector3(sgn * wka, yka, za)
			var p1 := Vector3(sgn * wwa, ywa, za)
			var p2 := Vector3(sgn * wwb, ywb, zb)
			var p3 := Vector3(sgn * wkb, ykb, zb)
			_add_quad_outward(st, p0, p1, p2, p3, col_bottom, Vector3(sgn, -0.35, 0.0))

			# Waterline boot-top strip (0.55m high)
			var bw0 := Vector3(sgn * wwa, ywa, za)
			var bw1 := Vector3(sgn * lerpf(wwa, wda, 0.16), ywa + 0.55, za)
			var bw2 := Vector3(sgn * lerpf(wwb, wdb, 0.16), ywb + 0.55, zb)
			var bw3 := Vector3(sgn * wwb, ywb, zb)
			_add_quad_outward(st, bw0, bw1, bw2, bw3, col_boot, out_side)

			# Main flared topsides (boot-top to deck edge)
			var ts0 := bw1
			var ts1 := Vector3(sgn * wda, yda, za)
			var ts2 := Vector3(sgn * wdb, ydb, zb)
			var ts3 := bw2
			_add_quad_outward(st, ts0, ts1, ts2, ts3, side_col, out_side)

			# Outer bulwark coaming (deck edge to gunwale)
			var bl0 := ts1
			var bl1 := Vector3(sgn * wda, yba, za)
			var bl2 := Vector3(sgn * wdb, ybb, zb)
			var bl3 := ts2
			_add_quad_outward(st, bl0, bl1, bl2, bl3, col_hull, out_side)

		# Flat keel bottom closure (outward -Y)
		_add_quad_outward(
			st,
			Vector3(-wka, yka, za),
			Vector3(-wkb, ykb, zb),
			Vector3(wkb, ykb, zb),
			Vector3(wka, yka, za),
			col_bottom,
			Vector3.DOWN
		)

		# Weather deck surface (outward +Y)
		var dk_col := col_heli_pad if za >= 19.0 else col_deck
		_add_quad_outward(
			st,
			Vector3(-wda, yda, za),
			Vector3(wda, yda, za),
			Vector3(wdb, ydb, zb),
			Vector3(-wdb, ydb, zb),
			dk_col,
			Vector3.UP
		)

	# Transom stern closure at station 12 (outward +Z)
	var st_end: Array = HULL_STATIONS[HULL_STATIONS.size() - 1]
	var ze: float = float(st_end[0])
	var wwe: float = float(st_end[2])
	var wde: float = float(st_end[3])
	var yke: float = float(st_end[4])
	var ywe: float = float(st_end[5])
	var yde: float = float(st_end[6])
	var ybe: float = float(st_end[7])
	_add_quad_outward(st, Vector3(-wwe, yke, ze), Vector3(wwe, yke, ze), Vector3(wwe, ywe, ze), Vector3(-wwe, ywe, ze), col_bottom, Vector3.BACK)
	_add_quad_outward(st, Vector3(-wwe, ywe, ze), Vector3(wwe, ywe, ze), Vector3(wde, yde, ze), Vector3(-wde, yde, ze), col_hull, Vector3.BACK)
	_add_quad_outward(st, Vector3(-wde, yde, ze), Vector3(wde, yde, ze), Vector3(wde, ybe, ze), Vector3(-wde, ybe, ze), col_hull, Vector3.BACK)

	# 2. Prominent bulbous bow below waterline (z = -37.8..-31.0)
	_add_tapered_prism(st, Vector3(0.0, -1.35, -34.2), 1.35, 1.45, 3.6, 0.72, col_bottom)
	_add_tapered_prism(st, Vector3(0.0, -1.30, -36.9), 0.72, 0.80, 1.9, 0.25, col_bottom)

	# 3. Stern helideck landing circle & H-markings (baked flat at y = 3.69m, z = 27.5m)
	var heli_z := 27.5
	var heli_y := 3.69
	var segs := 16
	for k in range(segs):
		var a0 := (float(k) / float(segs)) * TAU
		var a1 := (float(k + 1) / float(segs)) * TAU
		var r_in := 3.45
		var r_out := 3.85
		_add_quad_outward(
			st,
			Vector3(cos(a0) * r_in, heli_y, heli_z + sin(a0) * r_in),
			Vector3(cos(a0) * r_out, heli_y, heli_z + sin(a0) * r_out),
			Vector3(cos(a1) * r_out, heli_y, heli_z + sin(a1) * r_out),
			Vector3(cos(a1) * r_in, heli_y, heli_z + sin(a1) * r_in),
			col_heli_ring,
			Vector3.UP
		)
	# Painted 'H' bars on helideck
	_add_box(st, Vector3(-1.15, heli_y + 0.01, heli_z), Vector3(0.32, 0.02, 2.50), col_heli_ring)
	_add_box(st, Vector3(1.15, heli_y + 0.01, heli_z), Vector3(0.32, 0.02, 2.50), col_heli_ring)
	_add_box(st, Vector3(0.0, heli_y + 0.01, heli_z), Vector3(2.30, 0.02, 0.34), col_heli_ring)

	# 4. Heavy orange rubber fenders along both port and starboard sides + lifebuoys
	# Kept strictly clear of red-grey bow stripes (z = -29.0..-14.5) and "4601" livery plate (z = -11.0..+3.5)
	var fender_zs: PackedFloat32Array = [-13.0, 6.5, 14.0, 22.0]
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		# Longitudinal upper rubbing strake hugging full-beam midships (z = -10.5..+15.0)
		_add_box(st, Vector3(sgn * 6.22, 3.52, 2.25), Vector3(0.24, 0.24, 25.5), col_boot)
		for fz in fender_zs:
			var fx := _sample_hull_side_x(fz, 2.15) + 0.05
			_add_box(st, Vector3(sgn * fx, 2.15, fz), Vector3(0.46, 1.55, 0.92), col_fender)
		# 3 bright orange lifebuoys mounted on bulwarks per side
		_add_box(st, Vector3(sgn * 6.22, 4.18, -6.0), Vector3(0.18, 0.72, 0.72), col_buoy)
		_add_box(st, Vector3(sgn * 6.22, 4.18, 8.5), Vector3(0.18, 0.72, 0.72), col_buoy)
		_add_box(st, Vector3(sgn * 5.85, 4.02, 21.5), Vector3(0.18, 0.72, 0.72), col_buoy)

	_hull_mesh_inst = MeshInstance3D.new()
	_hull_mesh_inst.name = "HullAndFendersMesh"
	_hull_mesh_inst.mesh = st.commit()
	_hull_mesh_inst.material_override = _mat_hull
	_configure_mesh_instance(_hull_mesh_inst)
	_hull_pivot.add_child(_hull_mesh_inst)


func _build_superstructure_dc2() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_white := Color(0.88, 0.90, 0.92)       # Crisp marine superstructure white-grey
	var col_deck_gr := Color(0.36, 0.40, 0.44)     # Upper deck & bridge wing decks
	var col_dark := Color(0.20, 0.23, 0.27)        # Funnel caps, winches, anchor gear
	var col_red := Color(0.76, 0.16, 0.15)         # Funnel identification band
	var col_radome := Color(0.95, 0.96, 0.97)      # White SATCOM / radar dome
	var col_mast := Color(0.74, 0.77, 0.80)        # Steel lattice mast & rails

	# Tier 1: Main accommodation & hangar superstructure (z = -11.0..+17.5, y = 3.55..6.85)
	_add_box(st, Vector3(0.0, 5.20, 3.2), Vector3(9.4, 3.30, 28.5), col_white)
	_add_box(st, Vector3(0.0, 6.88, 3.2), Vector3(9.5, 0.14, 28.6), col_deck_gr)
	# Aft hangar door recess face
	_add_box(st, Vector3(0.0, 5.15, 17.52), Vector3(5.6, 3.0, 0.18), col_dark)

	# Tier 2: Operations deckhouse (z = -12.5..+7.5, y = 6.85..9.65)
	_add_box(st, Vector3(0.0, 8.25, -2.5), Vector3(8.0, 2.80, 20.0), col_white)
	_add_box(st, Vector3(0.0, 9.68, -2.5), Vector3(8.1, 0.14, 20.1), col_deck_gr)

	# Tier 3: Navigation bridge & wheelhouse (z = -13.5..-4.5, y = 9.65..12.35)
	_add_box(st, Vector3(0.0, 11.00, -9.0), Vector3(6.8, 2.70, 9.0), col_white)
	_add_box(st, Vector3(0.0, 12.40, -9.0), Vector3(7.1, 0.20, 9.4), col_deck_gr)

	# 2 Cantilevered Bridge Wings extending out to x = +-7.1m
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		_add_box(st, Vector3(sgn * 5.25, 10.20, -9.8), Vector3(3.7, 1.15, 3.2), col_white)
		_add_box(st, Vector3(sgn * 5.25, 10.85, -9.8), Vector3(3.8, 0.12, 3.3), col_deck_gr)
		# Support bracket underneath each bridge wing
		_add_box(st, Vector3(sgn * 4.50, 9.25, -9.8), Vector3(1.6, 0.85, 0.45), col_white)

	# Twin Exhaust Funnels (port and starboard at z = +4.2m, y = 9.65..14.6m)
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		_add_box(st, Vector3(sgn * 2.55, 11.85, 4.2), Vector3(1.65, 4.40, 3.80), col_white)
		_add_box(st, Vector3(sgn * 2.55, 13.05, 4.2), Vector3(1.70, 0.72, 3.86), col_red)
		_add_box(st, Vector3(sgn * 2.55, 14.30, 4.3), Vector3(1.55, 0.70, 3.55), col_dark)

	# Prominent White Spherical Radar Dome on bridge roof + secondary aft SATCOM dome
	_add_octa_dome(st, Vector3(0.0, 13.85, -10.4), 1.45, col_radome)
	_add_box(st, Vector3(0.0, 12.75, -10.4), Vector3(1.5, 0.75, 1.5), col_mast)
	_add_octa_dome(st, Vector3(0.0, 10.65, 9.8), 1.05, col_radome)
	_add_box(st, Vector3(0.0, 9.95, 9.8), Vector3(1.1, 0.55, 1.1), col_mast)

	# Tapered Steel Lattice Mast behind bridge (z = -6.2m, y = 12.4..22.8m)
	var mast_z := -6.2
	for c_i in range(4):
		var cx := -0.95 if (c_i % 2 == 0) else 0.95
		var cz := -0.85 if (c_i < 2) else 0.85
		_add_box(st, Vector3(cx * 0.72, 17.2, mast_z + cz * 0.72), Vector3(0.20, 9.6, 0.20), col_mast)
	# Crossbars & yardarms on lattice mast
	_add_box(st, Vector3(0.0, 15.2, mast_z), Vector3(2.1, 0.22, 1.8), col_mast)
	_add_box(st, Vector3(0.0, 18.0, mast_z), Vector3(5.8, 0.22, 0.26), col_mast)
	_add_box(st, Vector3(0.0, 20.6, mast_z), Vector3(3.6, 0.18, 0.22), col_mast)
	# Top surveillance radar scanner bar & topmast spire
	_add_box(st, Vector3(0.0, 22.1, mast_z), Vector3(3.4, 0.42, 0.48), col_white)
	_add_box(st, Vector3(0.0, 23.6, mast_z), Vector3(0.14, 2.4, 0.14), col_mast)

	# Bow Anchor Windlass, Twin Capstans, Mooring Bitts & Forward Water Monitor pedestal
	_add_box(st, Vector3(0.0, 5.15, -24.5), Vector3(3.2, 1.05, 2.1), col_dark)
	_add_box(st, Vector3(-1.35, 5.30, -28.0), Vector3(0.75, 0.85, 0.75), col_dark)
	_add_box(st, Vector3(1.35, 5.30, -28.0), Vector3(0.75, 0.85, 0.75), col_dark)
	_add_box(st, Vector3(0.0, 5.45, -18.5), Vector3(1.4, 1.35, 1.4), col_white)
	_add_box(st, Vector3(0.0, 6.25, -19.2), Vector3(0.32, 0.32, 1.6), col_dark)

	# Bow & Forecastle Safety Rails conforming 1:1 to HULL_STATIONS[0..4] deck width & bulwark sheer (+0 DC)
	const RAIL_H: float = 0.72
	const RAIL_MID_H: float = 0.36
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		var prev_base := Vector3.ZERO
		var prev_top := Vector3.ZERO
		var prev_mid := Vector3.ZERO
		for k in range(5):
			var stn: Array = HULL_STATIONS[k]
			var rz: float = float(stn[0])
			var rx: float = maxf(0.24, float(stn[3]) - 0.06)
			var ry_base: float = float(stn[7])
			var cur_base := Vector3(sgn * rx, ry_base, rz)
			var cur_top := Vector3(sgn * rx, ry_base + RAIL_H, rz)
			var cur_mid := Vector3(sgn * rx, ry_base + RAIL_MID_H, rz)
			_add_box(st, Vector3(cur_base.x, ry_base + RAIL_H * 0.5 - 0.03, rz), Vector3(0.08, RAIL_H + 0.06, 0.08), col_mast)
			if k > 0:
				_add_rail_segment(st, prev_top, cur_top, 0.045, col_mast)
				_add_rail_segment(st, prev_mid, cur_mid, 0.032, col_mast)
				if k >= 3:
					var mid_base := (prev_base + cur_base) * 0.5
					_add_box(st, Vector3(mid_base.x, mid_base.y + RAIL_H * 0.5 - 0.03, mid_base.z), Vector3(0.08, RAIL_H + 0.06, 0.08), col_mast)
			prev_base = cur_base
			prev_top = cur_top
			prev_mid = cur_mid
	# Close bow stem safety rail across Port <-> Starboard at station 0 (z = -36.0)
	var bow_stn: Array = HULL_STATIONS[0]
	var bow_z: float = float(bow_stn[0])
	var bow_rx: float = maxf(0.24, float(bow_stn[3]) - 0.06)
	var bow_yb: float = float(bow_stn[7])
	_add_rail_segment(st, Vector3(-bow_rx, bow_yb + RAIL_H, bow_z), Vector3(bow_rx, bow_yb + RAIL_H, bow_z), 0.045, col_mast)
	_add_rail_segment(st, Vector3(-bow_rx, bow_yb + RAIL_MID_H, bow_z), Vector3(bow_rx, bow_yb + RAIL_MID_H, bow_z), 0.032, col_mast)

	_super_mesh_inst = MeshInstance3D.new()
	_super_mesh_inst.name = "SuperstructureMesh"
	_super_mesh_inst.mesh = st.commit()
	_super_mesh_inst.material_override = _mat_super
	_configure_mesh_instance(_super_mesh_inst)
	_hull_pivot.add_child(_super_mesh_inst)


func _build_bridge_glass_dc3() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_g := Color.WHITE
	# Tier 3 Wrap-around bridge panoramic windows (front + port/starboard)
	_add_box(st, Vector3(0.0, 11.35, -13.54), Vector3(6.2, 1.05, 0.12), col_g)
	_add_box(st, Vector3(-3.44, 11.35, -10.8), Vector3(0.12, 1.05, 5.2), col_g)
	_add_box(st, Vector3(3.44, 11.35, -10.8), Vector3(0.12, 1.05, 5.2), col_g)
	# Bridge wing windscreens
	_add_box(st, Vector3(-5.25, 11.20, -11.42), Vector3(3.2, 0.72, 0.10), col_g)
	_add_box(st, Vector3(5.25, 11.20, -11.42), Vector3(3.2, 0.72, 0.10), col_g)
	# Tier 2 Operations room forward & side porthole window bands
	_add_box(st, Vector3(0.0, 8.55, -12.54), Vector3(6.6, 0.80, 0.12), col_g)
	_add_box(st, Vector3(-4.04, 8.55, -4.5), Vector3(0.12, 0.72, 13.0), col_g)
	_add_box(st, Vector3(4.04, 8.55, -4.5), Vector3(0.12, 0.72, 13.0), col_g)
	# Tier 1 Main deckhouse side windows
	_add_box(st, Vector3(-4.74, 5.65, 1.0), Vector3(0.12, 0.65, 17.5), col_g)
	_add_box(st, Vector3(4.74, 5.65, 1.0), Vector3(0.12, 0.65, 17.5), col_g)

	_glass_mesh_inst = MeshInstance3D.new()
	_glass_mesh_inst.name = "BridgeGlassMesh"
	_glass_mesh_inst.mesh = st.commit()
	_glass_mesh_inst.material_override = _mat_glass
	_configure_mesh_instance(_glass_mesh_inst, 1800.0)
	_hull_pivot.add_child(_glass_mesh_inst)


func _build_hull_number_livery_dc4() -> void:
	# Conformal hull side livery plates ("4601" + red-grey diagonal stripe) flush on port & starboard mid-bow
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Starboard plate (x > 0, outward normal +X): looking from +X toward -X, screen-right is -Z,
	# so u = 0.0 at stern (+3.5) and u = 1.0 at bow (-11.0) reads "4601" left-to-right!
	_add_uv_quad_outward(
		st,
		Vector3(6.28, 1.55,   3.5), Vector2(0.0, 1.0),
		Vector3(6.28, 1.55, -11.0), Vector2(1.0, 1.0),
		Vector3(6.28, 3.45, -11.0), Vector2(1.0, 0.0),
		Vector3(6.28, 3.45,   3.5), Vector2(0.0, 0.0),
		Vector3.RIGHT
	)
	# Port plate (x < 0, outward normal -X): looking from -X toward +X, screen-right is +Z,
	# so u = 0.0 at bow (-11.0) and u = 1.0 at stern (+3.5) reads "4601" left-to-right!
	_add_uv_quad_outward(
		st,
		Vector3(-6.28, 1.55, -11.0), Vector2(0.0, 1.0),
		Vector3(-6.28, 1.55,   3.5), Vector2(1.0, 1.0),
		Vector3(-6.28, 3.45,   3.5), Vector2(1.0, 0.0),
		Vector3(-6.28, 3.45, -11.0), Vector2(0.0, 0.0),
		Vector3.LEFT
	)

	_livery_mesh_inst = MeshInstance3D.new()
	_livery_mesh_inst.name = "HullNumberMesh"
	_livery_mesh_inst.mesh = st.commit()
	_livery_mesh_inst.material_override = _mat_livery
	_configure_mesh_instance(_livery_mesh_inst, 1600.0)
	_hull_pivot.add_child(_livery_mesh_inst)


func _build_bow_wake_dc5() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_core := Color(0.93, 0.97, 1.0, 0.42)
	var c_mid := Color(0.90, 0.96, 1.0, 0.18)
	var c_soft := Color(0.88, 0.95, 1.0, 0.08)
	var c_edge := Color(0.86, 0.94, 1.0, 0.0)
	var wy := 0.06

	# Port & Starboard multi-band feathered bow wave-cut ribbons + stern trail foam
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		var bow_tip := Vector3(sgn * 0.25, wy + 0.04, -36.6)
		var bow_out := Vector3(sgn * 2.2, wy + 0.01, -34.0)

		var fwd_in := Vector3(sgn * 4.4, wy + 0.02, -23.5)
		var fwd_mid := Vector3(sgn * 6.8, wy, -21.0)
		var fwd_out := Vector3(sgn * 10.2, wy - 0.02, -18.0)

		var mid_in := Vector3(sgn * 6.3, wy, -8.0)
		var mid_mid := Vector3(sgn * 9.8, wy - 0.01, -4.0)
		var mid_out := Vector3(sgn * 14.8, wy - 0.03, 0.0)

		var stern_in := Vector3(sgn * 5.2, wy, 36.2)
		var stern_mid := Vector3(sgn * 11.5, wy - 0.02, 43.0)
		var stern_out := Vector3(sgn * 20.5, wy - 0.04, 54.0)

		var tail_in := Vector3(sgn * 4.6, wy - 0.02, 58.0)
		var tail_out := Vector3(sgn * 16.5, wy - 0.04, 66.0)

		# Bow wave-cut entry feathered softly from tip -> core -> mid -> transparent edge
		_add_colored_tri(st, bow_tip, fwd_in, fwd_mid, c_soft, c_core, c_mid)
		_add_colored_tri(st, bow_tip, fwd_mid, bow_out, c_soft, c_mid, c_edge)
		_add_colored_tri(st, bow_out, fwd_mid, fwd_out, c_edge, c_mid, c_edge)

		# Forward-to-midships inner band (core -> mid) & outer feather skirt (mid -> 0)
		_add_colored_tri(st, fwd_in, mid_in, mid_mid, c_core, c_core, c_mid)
		_add_colored_tri(st, fwd_in, mid_mid, fwd_mid, c_core, c_mid, c_mid)
		_add_colored_tri(st, fwd_mid, mid_mid, mid_out, c_mid, c_mid, c_edge)
		_add_colored_tri(st, fwd_mid, mid_out, fwd_out, c_mid, c_edge, c_edge)

		# Midships-to-stern inner band (core -> mid) & outer feather skirt (mid -> 0)
		_add_colored_tri(st, mid_in, stern_in, stern_mid, c_core, c_mid, c_mid)
		_add_colored_tri(st, mid_in, stern_mid, mid_mid, c_core, c_mid, c_mid)
		_add_colored_tri(st, mid_mid, stern_mid, stern_out, c_mid, c_mid, c_edge)
		_add_colored_tri(st, mid_mid, stern_out, mid_out, c_mid, c_edge, c_edge)

		# Aft trailing dissipation feather
		_add_colored_tri(st, stern_in, tail_in, stern_mid, c_mid, c_edge, c_mid)
		_add_colored_tri(st, tail_in, tail_out, stern_mid, c_edge, c_edge, c_mid)
		_add_colored_tri(st, stern_mid, tail_out, stern_out, c_mid, c_edge, c_edge)

	# Centerline stern prop wash with smooth lateral + longitudinal alpha fade
	var sp_c0 := Vector3(0.0, wy, 36.0)
	var sp_c1 := Vector3(0.0, wy - 0.01, 50.0)
	var sp_c2 := Vector3(0.0, wy - 0.03, 66.0)
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		var sp_e0 := Vector3(sgn * 3.8, wy, 36.0)
		var sp_e1 := Vector3(sgn * 5.2, wy - 0.02, 50.0)
		var sp_e2 := Vector3(sgn * 6.8, wy - 0.04, 66.0)
		_add_colored_tri(st, sp_c0, sp_e0, sp_e1, c_core, c_soft, c_edge)
		_add_colored_tri(st, sp_c0, sp_e1, sp_c1, c_core, c_edge, c_mid)
		_add_colored_tri(st, sp_c1, sp_e1, sp_e2, c_mid, c_edge, c_edge)
		_add_colored_tri(st, sp_c1, sp_e2, sp_c2, c_mid, c_edge, c_edge)

	_wake_mesh_inst = MeshInstance3D.new()
	_wake_mesh_inst.name = "BowWakeMesh"
	_wake_mesh_inst.mesh = st.commit()
	_wake_mesh_inst.material_override = _mat_wake
	_configure_mesh_instance(_wake_mesh_inst, 2000.0)
	_hull_pivot.add_child(_wake_mesh_inst)


func _build_spray_impact_dc6() -> void:
	# Single lightweight crossed splash-fan mesh toggled via visible + subtle sin(t) wobble (0 particle emitters!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_center := Color(0.95, 0.99, 1.0, 0.86)
	var c_rim := Color(0.84, 0.95, 1.0, 0.0)
	var fan_segs := 10
	for k in range(fan_segs):
		var a0 := (float(k) / float(fan_segs)) * TAU
		var a1 := (float(k + 1) / float(fan_segs)) * TAU
		# Vertical splash curtain along hull flank (YZ plane)
		var r_y := 4.4
		var r_z := 5.6
		_add_colored_tri(
			st,
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.8, sin(a0) * r_y, cos(a0) * r_z),
			Vector3(0.8, sin(a1) * r_y, cos(a1) * r_z),
			c_center, c_rim, c_rim
		)
		# Outward rebounding water cone (XY plane)
		_add_colored_tri(
			st,
			Vector3(0.0, 0.0, 0.0),
			Vector3(4.6, sin(a0) * 3.8 + 1.2, cos(a0) * 2.8),
			Vector3(4.6, sin(a1) * 3.8 + 1.2, cos(a1) * 2.8),
			c_center, c_rim, c_rim
		)

	_spray_impact_mesh = MeshInstance3D.new()
	_spray_impact_mesh.name = "SprayImpactMesh"
	_spray_impact_mesh.mesh = st.commit()
	_spray_impact_mesh.material_override = _mat_spray
	_spray_impact_mesh.position = Vector3(HULL_HALF_BEAM_M + 0.35, 3.2, -3.5)
	_spray_impact_mesh.visible = false
	_configure_mesh_instance(_spray_impact_mesh, 1500.0)
	_hull_pivot.add_child(_spray_impact_mesh)


func _build_hull_collider() -> void:
	_hull_body = StaticBody3D.new()
	_hull_body.name = "HullCollider"
	_hull_body.collision_layer = 0
	_hull_body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(HULL_BEAM_M, 12.0, HULL_LENGTH_M)
	_hull_col_shape = CollisionShape3D.new()
	_hull_col_shape.shape = box
	_hull_col_shape.position = Vector3(0.0, 4.0, 0.0)
	_hull_body.add_child(_hull_col_shape)
	add_child(_hull_body)


# ==============================================================================
# PROCEDURAL "4601" HULL LIVERY TEXTURE (ZERO EXTERNAL ASSETS, 256x64 RGB8)
# ==============================================================================
static func _generate_hull_livery_texture() -> ImageTexture:
	var w := 256
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var bg := Color(0.84, 0.86, 0.89)
	var red_band := Color(0.76, 0.16, 0.16)
	var grey_band := Color(0.38, 0.43, 0.48)
	var ink := Color(0.14, 0.16, 0.20)
	img.fill(bg)

	# Draw red-grey diagonal surveillance bands on the forward third
	for y in range(h):
		var slant := int(float(y) * 0.42)
		for x in range(w):
			var u := x + slant
			if u >= 18 and u < 48:
				img.set_pixel(x, y, red_band)
			elif u >= 54 and u < 70:
				img.set_pixel(x, y, grey_band)

	# Crisp blocky 5x7 bitmap digits "4601" in dark navy-charcoal
	var glyphs: Array[PackedStringArray] = [
		PackedStringArray(["10010", "10010", "10010", "11111", "00010", "00010", "00010"]), # 4
		PackedStringArray(["01110", "10000", "10000", "11110", "10001", "10001", "01110"]), # 6
		PackedStringArray(["01110", "10001", "10011", "10101", "11001", "10001", "01110"]), # 0
		PackedStringArray(["00100", "01100", "00100", "00100", "00100", "00100", "01110"]), # 1
	]
	var scale_px := 5
	var start_x := 102
	var start_y := 14
	for g_i in range(glyphs.size()):
		var g: PackedStringArray = glyphs[g_i]
		var gx := start_x + g_i * 34
		for row in range(7):
			var line := g[row]
			for col in range(5):
				if line[col] == "1":
					for sy in range(scale_px):
						for sx in range(scale_px):
							var px := gx + col * scale_px + sx
							var py := start_y + row * scale_px + sy
							if px >= 0 and px < w and py >= 0 and py < h:
								img.set_pixel(px, py, ink)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ==============================================================================
# GEOMETRY HELPERS (CONSISTENT GODOT CW OUTWARD WINDING)
# ==============================================================================
static func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	n = n.normalized()
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _add_quad_outward(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
	col: Color,
	outward_hint: Vector3
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	if n.dot(outward_hint) >= 0.0:
		_add_quad(st, p0, p1, p2, p3, col)
	else:
		_add_quad(st, p0, p3, p2, p1, col)


static func _add_uv_quad_outward(
	st: SurfaceTool,
	p0: Vector3, uv0: Vector2,
	p1: Vector3, uv1: Vector2,
	p2: Vector3, uv2: Vector2,
	p3: Vector3, uv3: Vector2,
	outward_hint: Vector3
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-8:
		return
	if n.dot(outward_hint) >= 0.0:
		n = n.normalized()
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
	else:
		n = (-n).normalized()
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)


static func _add_colored_tri(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3,
	c0: Color, c1: Color, c2: Color
) -> void:
	st.set_color(c0)
	st.add_vertex(p0)
	st.set_color(c1)
	st.add_vertex(p1)
	st.set_color(c2)
	st.add_vertex(p2)


static func _sample_hull_side_x(z: float, y: float) -> float:
	var n_st := HULL_STATIONS.size()
	for i in range(n_st - 1):
		var a: Array = HULL_STATIONS[i]
		var b: Array = HULL_STATIONS[i + 1]
		var za: float = float(a[0])
		var zb: float = float(b[0])
		if z <= zb or i == n_st - 2:
			var tz := clampf((z - za) / maxf(zb - za, 0.001), 0.0, 1.0)
			var w_wl := lerpf(float(a[2]), float(b[2]), tz)
			var w_dk := lerpf(float(a[3]), float(b[3]), tz)
			var y_wl := lerpf(float(a[5]), float(b[5]), tz)
			var y_dk := lerpf(float(a[6]), float(b[6]), tz)
			var ty := clampf((y - y_wl) / maxf(y_dk - y_wl, 0.01), 0.0, 1.0)
			return lerpf(w_wl, w_dk, ty)
	return HULL_HALF_BEAM_M


static func _add_rail_segment(st: SurfaceTool, p0: Vector3, p1: Vector3, half_thick: float, col: Color) -> void:
	var dir := p1 - p0
	if dir.length_squared() < 1e-6:
		return
	dir = dir.normalized()
	var side := dir.cross(Vector3.UP)
	if side.length_squared() < 1e-6:
		side = Vector3.RIGHT
	else:
		side = side.normalized()
	var up_v := side.cross(dir).normalized()
	var s := side * half_thick
	var u := up_v * half_thick
	var a0 := p0 - s - u
	var a1 := p0 + s - u
	var a2 := p0 + s + u
	var a3 := p0 - s + u
	var b0 := p1 - s - u
	var b1 := p1 + s - u
	var b2 := p1 + s + u
	var b3 := p1 - s + u
	_add_quad_outward(st, a3, a2, b2, b3, col, up_v)
	_add_quad_outward(st, a0, a1, b1, b0, col, -up_v)
	_add_quad_outward(st, a1, a2, b2, b1, col, side)
	_add_quad_outward(st, a0, a3, b3, b0, col, -side)


static func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v0 := center + Vector3(-hx, -hy,  hz)
	var v1 := center + Vector3(-hx,  hy,  hz)
	var v2 := center + Vector3( hx,  hy,  hz)
	var v3 := center + Vector3( hx, -hy,  hz)
	var v4 := center + Vector3(-hx, -hy, -hz)
	var v5 := center + Vector3(-hx,  hy, -hz)
	var v6 := center + Vector3( hx,  hy, -hz)
	var v7 := center + Vector3( hx, -hy, -hz)
	_add_quad(st, v0, v1, v2, v3, col) # +Z
	_add_quad(st, v7, v6, v5, v4, col) # -Z
	_add_quad(st, v3, v2, v6, v7, col) # +X
	_add_quad(st, v4, v5, v1, v0, col) # -X
	_add_quad(st, v1, v5, v6, v2, col) # +Y
	_add_quad(st, v4, v0, v3, v7, col) # -Y


static func _add_tapered_prism(
	st: SurfaceTool,
	center: Vector3,
	rx_back: float,
	ry_back: float,
	length_z: float,
	taper: float,
	col: Color
) -> void:
	var hz := length_z * 0.5
	var zb := center.z + hz
	var zf := center.z - hz
	var rx_f := rx_back * taper
	var ry_f := ry_back * taper
	var segs := 8
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var mid_a := 0.5 * (a0 + a1)
		var out_h := Vector3(cos(mid_a), sin(mid_a), -0.15)
		var b0 := Vector3(center.x + cos(a0) * rx_back, center.y + sin(a0) * ry_back, zb)
		var b1 := Vector3(center.x + cos(a1) * rx_back, center.y + sin(a1) * ry_back, zb)
		var f1 := Vector3(center.x + cos(a1) * rx_f, center.y + sin(a1) * ry_f, zf)
		var f0 := Vector3(center.x + cos(a0) * rx_f, center.y + sin(a0) * ry_f, zf)
		_add_quad_outward(st, b0, b1, f1, f0, col, out_h)


static func _add_octa_dome(st: SurfaceTool, center: Vector3, radius: float, col: Color) -> void:
	var rings := 4
	var segs := 10
	for r in range(rings):
		var p0 := -PI * 0.45 + (float(r) / float(rings)) * PI * 0.95
		var p1 := -PI * 0.45 + (float(r + 1) / float(rings)) * PI * 0.95
		var y0 := center.y + sin(p0) * radius
		var y1 := center.y + sin(p1) * radius
		var rad0 := cos(p0) * radius
		var rad1 := cos(p1) * radius
		var mid_p := 0.5 * (p0 + p1)
		for s in range(segs):
			var a0 := (float(s) / float(segs)) * TAU
			var a1 := (float(s + 1) / float(segs)) * TAU
			var mid_a := 0.5 * (a0 + a1)
			var out_h := Vector3(cos(mid_a) * cos(mid_p), sin(mid_p), sin(mid_a) * cos(mid_p))
			var v0 := Vector3(center.x + cos(a0) * rad0, y0, center.z + sin(a0) * rad0)
			var v1 := Vector3(center.x + cos(a1) * rad0, y0, center.z + sin(a1) * rad0)
			var v2 := Vector3(center.x + cos(a1) * rad1, y1, center.z + sin(a1) * rad1)
			var v3 := Vector3(center.x + cos(a0) * rad1, y1, center.z + sin(a0) * rad1)
			_add_quad_outward(st, v0, v1, v2, v3, col, out_h)
