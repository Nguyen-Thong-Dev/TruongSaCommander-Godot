extends Node3D
class_name IntruderAircraft

## v15.0.0 Exterior Maritime Patrol Aircraft / Foreign UAV ("May Bay Trinh Sat Bien / UAV La")
## Dimensions: ~26.0 m wingspan (x in [-13.0, +13.0]) x 17.5 m length (nose -Z at -8.75, tail +Z at +8.75)
## Exterior-only model with strictly <= 4 Draw Calls when active, 0 DC when hidden:
##   DC 1: AirframeMesh       - Streamlined dark military grey fuselage, high-aspect 26 m straight wing,
##                              2 wing engine nacelles & twin vertical tails (AirframeMat)
##   DC 2: RadomeSensorMesh   - Round ventral maritime search radome + dark EO/IR chin sensor turret (RadomeSensorMat)
##   DC 3: PropsMultiMesh     - 2 spinning propeller discs driven by _prop_l & _prop_r pivots (PropMat, 1 DC)
##   DC 4: ContrailAndNavMesh - Lightweight twin tail contrails + emissive port/starboard/tail nav lights (ContrailMat)
##
## Metal iOS 30/60 FPS Guardrails:
## - 0 interior, 0 dynamic point/spot lights, cast_shadow = SHADOW_CASTING_SETTING_OFF on ALL visuals,
##   visibility fade disabled, 0 per-frame heap allocations in _process(), set_process(false) when hidden,
##   full resource & MultiMesh cleanup in _exit_tree().

signal state_changed(new_state: int)
signal intercept_changed(pct: float)
signal departed_adiz()

const STATE_HIDDEN: int = 0
const STATE_INTRUDING: int = 1
const STATE_INTERCEPTED_TURNING: int = 2
const STATE_DEPARTING: int = 3

const WINGSPAN_M: float = 26.0
const LENGTH_M: float = 17.5
const CRUISE_SPEED_MPS: float = 86.11      # ~310.0 km/h
const DEPART_SPEED_MPS: float = 98.00      # ~352.8 km/h
const DEFAULT_ALT_M: float = 215.0
const DEPART_ALT_M: float = 290.0
const ESCORT_MAX_DIST_M: float = 520.0
const INTERCEPT_RATE_PCT_PER_SEC: float = 16.0
const INTERCEPT_TURN_BANK_RAD: float = 0.558505 # 32.0 deg
const MAX_PATROL_BANK_RAD: float = 0.453786     # 26.0 deg
const PATROL_TURN_RATE_RAD: float = 0.34
const INTERCEPT_TURN_RATE_RAD: float = 0.48
const DEPART_HIDE_DIST_M: float = 4100.0
const VIS_RANGE_END_M: float = 6500.0

const PROP_LEFT_LOCAL := Vector3(-4.20, 0.20, -3.55)
const PROP_RIGHT_LOCAL := Vector3(4.20, 0.20, -3.55)

var _state: int = STATE_HIDDEN
var _intercept_pct: float = 0.0
var _pos: Vector3 = Vector3(0.0, DEFAULT_ALT_M, -2300.0)
var _velocity: Vector3 = Vector3.ZERO
var _patrol_center_xz: Vector2 = Vector2(0.0, -950.0)
var _egress_dir_xz: Vector2 = Vector2(0.4226, -0.9063) # N-NE (~025 deg)
var _egress_yaw: float = 0.0

var _yaw: float = 0.0
var _pitch_rad: float = 0.0
var _bank_rad: float = 0.0
var _speed_mps: float = CRUISE_SPEED_MPS
var _target_alt_m: float = DEFAULT_ALT_M
var _in_patrol_orbit: bool = false
var _orbit_angle: float = 0.0
var _prop_spin_rad: float = 0.0
var _anim_t: float = 0.0

var _game_state: Node = null

## Visuals (strictly 4 Draw Calls total: 3 MeshInstance3D + 1 MultiMeshInstance3D)
var _airframe_pivot: Node3D = null
var _airframe_mi: MeshInstance3D = null          # DC 1
var _radome_mi: MeshInstance3D = null            # DC 2
var _props_mm_inst: MultiMeshInstance3D = null   # DC 3 (2 instances)
var _props_mm: MultiMesh = null
var _contrail_nav_mi: MeshInstance3D = null      # DC 4
var _prop_l: Node3D = null                       # 0-DC spin pivot (left prop)
var _prop_r: Node3D = null                       # 0-DC spin pivot (right prop)
var _mesh_refs: Array[MeshInstance3D] = []

var _mat_airframe: StandardMaterial3D = null
var _mat_radome: StandardMaterial3D = null
var _mat_prop: StandardMaterial3D = null
var _mat_contrail: StandardMaterial3D = null


func _ready() -> void:
	name = "IntruderAircraftADIZ"
	add_to_group("intruder_aircraft")
	set_meta("no_batch", true)
	_game_state = get_node_or_null("/root/GameState")
	_egress_yaw = atan2(-_egress_dir_xz.x, -_egress_dir_xz.y)
	_build_aircraft_geometry()
	hide_and_reset()


func _exit_tree() -> void:
	for mi: MeshInstance3D in _mesh_refs:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			mi.mesh = null
	_mesh_refs.clear()
	if _props_mm_inst != null and is_instance_valid(_props_mm_inst):
		_props_mm_inst.multimesh = null
		_props_mm_inst.material_override = null
	_props_mm = null
	_mat_airframe = null
	_mat_radome = null
	_mat_prop = null
	_mat_contrail = null
	_airframe_mi = null
	_radome_mi = null
	_props_mm_inst = null
	_contrail_nav_mi = null
	_prop_l = null
	_prop_r = null
	_airframe_pivot = null
	_game_state = null


# ==============================================================================
# PUBLIC API
# ==============================================================================
func deploy_adiz_intrusion(entry_pos: Vector3, patrol_center_xz: Vector2) -> void:
	_pos = entry_pos if entry_pos.is_finite() else Vector3(320.0, DEFAULT_ALT_M, -2300.0)
	if _pos.y < 120.0:
		_pos.y = DEFAULT_ALT_M
	_target_alt_m = _pos.y
	_patrol_center_xz = patrol_center_xz if patrol_center_xz.is_finite() else Vector2(0.0, -950.0)

	var to_patrol := _patrol_center_xz - Vector2(_pos.x, _pos.z)
	if to_patrol.length_squared() > 1.0:
		_yaw = atan2(-to_patrol.x, -to_patrol.y)
	else:
		_yaw = PI # Heading South (+Z)
	_pitch_rad = 0.0
	_bank_rad = 0.0
	_speed_mps = CRUISE_SPEED_MPS
	_in_patrol_orbit = false
	_orbit_angle = 0.0
	_intercept_pct = 0.0
	_velocity = Vector3(-sin(_yaw), 0.0, -cos(_yaw)) * _speed_mps

	_set_state(STATE_INTRUDING)
	visible = true
	_apply_aircraft_transform()
	_sync_prop_multimesh()
	set_process(true)


func apply_intercept_escort(dt: float, escort_dist_m: float) -> float:
	if _state != STATE_INTRUDING:
		return _intercept_pct
	var safe_dt := clampf(dt, 0.0, 0.5)
	if safe_dt <= 0.0:
		return _intercept_pct
	if escort_dist_m >= ESCORT_MAX_DIST_M:
		return _intercept_pct

	var closeness_bonus := 1.25 if escort_dist_m < 220.0 else 1.0
	_intercept_pct = clampf(_intercept_pct + INTERCEPT_RATE_PCT_PER_SEC * closeness_bonus * safe_dt, 0.0, 100.0)
	intercept_changed.emit(_intercept_pct)

	if _intercept_pct >= 100.0:
		_begin_intercept_turnback()
	return _intercept_pct


func hide_and_reset() -> void:
	_state = STATE_HIDDEN
	_intercept_pct = 0.0
	_velocity = Vector3.ZERO
	_bank_rad = 0.0
	_pitch_rad = 0.0
	_in_patrol_orbit = false
	visible = false
	set_process(false)


func get_world_pos() -> Vector3:
	if is_inside_tree():
		return global_position
	return _pos


func get_velocity() -> Vector3:
	return _velocity


func get_intercept_pct() -> float:
	return _intercept_pct


func is_active() -> bool:
	return _state != STATE_HIDDEN and visible


func get_state() -> int:
	return _state


func get_airspeed_kmh() -> float:
	return _speed_mps * 3.6


func get_state_label_vi() -> String:
	match _state:
		STATE_INTRUDING:
			return "Đang xâm nhập vùng nhận dạng phòng không ADIZ Bắc"
		STATE_INTERCEPTED_TURNING:
			return "Đang nghiêng cánh 32 độ chuyển hướng rời ADIZ"
		STATE_DEPARTING:
			return "Đang bay thoát ly hướng Đông Bắc ra khỏi không phận"
		_:
			return "Không có mục tiêu không phận"


func get_draw_call_count() -> int:
	if not visible or _state == STATE_HIDDEN:
		return 0
	var dc := 0
	for mi: MeshInstance3D in _mesh_refs:
		if mi != null and is_instance_valid(mi) and mi.visible and mi.mesh != null:
			dc += mi.mesh.get_surface_count()
	if _props_mm_inst != null and is_instance_valid(_props_mm_inst) and _props_mm_inst.visible and _props_mm != null and _props_mm.mesh != null:
		dc += _props_mm.mesh.get_surface_count()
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
	_prop_spin_rad = wrapf(_prop_spin_rad + dt * 38.0, 0.0, TAU)

	_step_flight(dt)
	if _state == STATE_HIDDEN:
		return

	_apply_aircraft_transform()
	_sync_prop_multimesh()


func _step_flight(dt: float) -> void:
	var prev_yaw := _yaw
	var desired_bank := 0.0
	var desired_pitch := 0.0

	match _state:
		STATE_INTRUDING:
			_speed_mps = move_toward(_speed_mps, CRUISE_SPEED_MPS, 14.0 * dt)
			var pos_xz := Vector2(_pos.x, _pos.z)
			if not _in_patrol_orbit:
				var to_center := _patrol_center_xz - pos_xz
				if to_center.length() <= 540.0:
					_in_patrol_orbit = true
					_orbit_angle = atan2(pos_xz.y - _patrol_center_xz.y, pos_xz.x - _patrol_center_xz.x)
				else:
					var aim_yaw := atan2(-to_center.x, -to_center.y)
					_yaw = _step_angle(_yaw, aim_yaw, PATROL_TURN_RATE_RAD * dt)
			else:
				# Realistic wide oval reconnaissance orbit over Northern ADIZ
				_orbit_angle = wrapf(_orbit_angle + dt * 0.16, -PI, PI)
				var orb_pt := Vector2(
					_patrol_center_xz.x + cos(_orbit_angle) * 560.0,
					_patrol_center_xz.y + sin(_orbit_angle) * 260.0
				)
				var to_orb := orb_pt - pos_xz
				if to_orb.length_squared() > 4.0:
					var orb_yaw := atan2(-to_orb.x, -to_orb.y)
					_yaw = _step_angle(_yaw, orb_yaw, PATROL_TURN_RATE_RAD * dt)

			var yaw_delta := wrapf(_yaw - prev_yaw, -PI, PI)
			var yaw_rate := yaw_delta / maxf(dt, 0.001)
			desired_bank = clampf(yaw_rate * 1.45, -MAX_PATROL_BANK_RAD, MAX_PATROL_BANK_RAD)
			var alt_err := (_target_alt_m + sin(_anim_t * 0.45) * 3.5) - _pos.y
			_pos.y += clampf(alt_err, -8.0, 8.0) * dt * 0.8
			desired_pitch = clampf(alt_err * 0.008, -0.07, 0.07)

		STATE_INTERCEPTED_TURNING:
			_speed_mps = move_toward(_speed_mps, DEPART_SPEED_MPS * 0.94, 16.0 * dt)
			var diff := wrapf(_egress_yaw - _yaw, -PI, PI)
			var turn_sign := 1.0 if diff >= 0.0 else -1.0
			_yaw = _step_angle(_yaw, _egress_yaw, INTERCEPT_TURN_RATE_RAD * dt)
			desired_bank = turn_sign * INTERCEPT_TURN_BANK_RAD # Authentic 32 deg escort breakaway bank!
			desired_pitch = 0.05
			_pos.y = move_toward(_pos.y, DEPART_ALT_M, 6.5 * dt)
			if absf(wrapf(_egress_yaw - _yaw, -PI, PI)) <= 0.14:
				_set_state(STATE_DEPARTING)

		STATE_DEPARTING:
			_speed_mps = move_toward(_speed_mps, DEPART_SPEED_MPS, 18.0 * dt)
			_yaw = _step_angle(_yaw, _egress_yaw, INTERCEPT_TURN_RATE_RAD * dt)
			desired_bank = 0.0
			desired_pitch = 0.04 if _pos.y < DEPART_ALT_M - 1.0 else 0.0
			_pos.y = move_toward(_pos.y, DEPART_ALT_M, 7.5 * dt)
			var island_dist := Vector2(_pos.x, _pos.z + 240.0).length()
			if island_dist >= DEPART_HIDE_DIST_M or _pos.z <= -3700.0:
				departed_adiz.emit()
				hide_and_reset()
				return

	_bank_rad = lerpf(_bank_rad, desired_bank, clampf(dt * 3.6, 0.0, 1.0))
	_pitch_rad = lerpf(_pitch_rad, desired_pitch, clampf(dt * 3.2, 0.0, 1.0))

	var fwd_x := -sin(_yaw)
	var fwd_z := -cos(_yaw)
	var climb_vy := sin(_pitch_rad) * _speed_mps * 0.45
	_velocity = Vector3(fwd_x * _speed_mps, climb_vy, fwd_z * _speed_mps)
	_pos.x += _velocity.x * dt
	_pos.z += _velocity.z * dt


func _begin_intercept_turnback() -> void:
	if _state == STATE_INTERCEPTED_TURNING or _state == STATE_DEPARTING:
		return
	_egress_dir_xz = Vector2(0.4226, -0.9063).normalized()
	_egress_yaw = atan2(-_egress_dir_xz.x, -_egress_dir_xz.y)
	_set_state(STATE_INTERCEPTED_TURNING)


func _set_state(new_state: int) -> void:
	if _state == new_state:
		return
	_state = new_state
	state_changed.emit(_state)


func _apply_aircraft_transform() -> void:
	position = _pos
	rotation = Vector3(0.0, _yaw, 0.0)
	if _airframe_pivot != null and is_instance_valid(_airframe_pivot):
		_airframe_pivot.rotation = Vector3(_pitch_rad, 0.0, _bank_rad)


func _sync_prop_multimesh() -> void:
	if _prop_l != null and is_instance_valid(_prop_l):
		_prop_l.rotation.z = _prop_spin_rad
	if _prop_r != null and is_instance_valid(_prop_r):
		_prop_r.rotation.z = -_prop_spin_rad
	if _props_mm != null and _prop_l != null and _prop_r != null:
		_props_mm.set_instance_transform(0, _prop_l.transform)
		_props_mm.set_instance_transform(1, _prop_r.transform)


static func _step_angle(cur: float, target: float, max_step: float) -> float:
	var diff := wrapf(target - cur, -PI, PI)
	if absf(diff) <= max_step:
		return target
	return wrapf(cur + signf(diff) * max_step, -PI, PI)


# ==============================================================================
# PROCEDURAL 3D EXTERIOR BUILDER (STRICTLY 4 DRAW CALLS TOTAL, 0 DYNAMIC LIGHTS)
# ==============================================================================
func _build_aircraft_geometry() -> void:
	_airframe_pivot = Node3D.new()
	_airframe_pivot.name = "AirframePivot"
	add_child(_airframe_pivot)

	_init_materials()
	_build_airframe_dc1()
	_build_radome_and_sensor_dc2()
	_build_props_dc3()
	_build_contrail_and_nav_dc4()
	_mesh_refs.clear()
	_mesh_refs.append(_airframe_mi)
	_mesh_refs.append(_radome_mi)
	_mesh_refs.append(_contrail_nav_mi)


func _init_materials() -> void:
	_mat_airframe = StandardMaterial3D.new()
	_mat_airframe.vertex_color_use_as_albedo = true
	_mat_airframe.albedo_color = Color.WHITE
	_mat_airframe.roughness = 0.56
	_mat_airframe.metallic = 0.24
	_mat_airframe.metallic_specular = 0.28

	_mat_radome = StandardMaterial3D.new()
	_mat_radome.vertex_color_use_as_albedo = true
	_mat_radome.albedo_color = Color.WHITE
	_mat_radome.roughness = 0.28
	_mat_radome.metallic = 0.26
	_mat_radome.metallic_specular = 0.45

	_mat_prop = StandardMaterial3D.new()
	_mat_prop.vertex_color_use_as_albedo = true
	_mat_prop.albedo_color = Color.WHITE
	_mat_prop.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_prop.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_prop.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_prop.roughness = 0.35

	_mat_contrail = StandardMaterial3D.new()
	_mat_contrail.vertex_color_use_as_albedo = true
	_mat_contrail.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_contrail.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_contrail.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_contrail.cull_mode = BaseMaterial3D.CULL_DISABLED


func _configure_vis(gi: GeometryInstance3D, vis_end: float = VIS_RANGE_END_M) -> void:
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi.visibility_range_end = vis_end
	gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	gi.set_meta("no_batch", true)


func _build_airframe_dc1() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_body := Color(0.24, 0.27, 0.31)     # Dark military grey main airframe
	var col_upper := Color(0.28, 0.31, 0.36)    # Slightly lighter upper fuselage & wing top
	var col_dark := Color(0.14, 0.16, 0.19)     # Engine cowlings, intakes, leading edges
	var col_cockpit := Color(0.06, 0.10, 0.14)  # Dark tinted flight deck / sensor nose glazing
	var col_band := Color(0.58, 0.18, 0.16)     # Subtle muted tactical identification fin band

	# 1. Streamlined 7-section fuselage (length = 17.5 m, z from -8.75 nose to +8.75 tailcone)
	# [z, rx, ry_top, ry_bot, y_off]
	var fuse_rings: Array[Array] = [
		[-8.75, 0.10, 0.10, 0.10, -0.10], # Nose tip
		[-7.40, 0.62, 0.56, 0.52, -0.05], # Nose radome shoulder
		[-5.20, 0.96, 0.95, 0.78,  0.08], # Forward cockpit / electronics bay
		[-1.50, 1.08, 1.06, 0.88,  0.10], # Mid fuselage wing-root
		[ 2.80, 1.00, 0.96, 0.80,  0.12], # Aft mission cabin
		[ 6.40, 0.60, 0.62, 0.44,  0.25], # Tail taper
		[ 8.75, 0.16, 0.20, 0.14,  0.38], # Tailcone / MAD boom tip
	]
	var ring_segs := 10
	for i in range(fuse_rings.size() - 1):
		var a: Array = fuse_rings[i]
		var b: Array = fuse_rings[i + 1]
		var za: float = float(a[0]); var zb: float = float(b[0])
		var rxa: float = float(a[1]); var rxb: float = float(b[1])
		var rta: float = float(a[2]); var rtb: float = float(b[2])
		var rba: float = float(a[3]); var rbb: float = float(b[3])
		var ya: float = float(a[4]); var yb: float = float(b[4])
		for s in range(ring_segs):
			var ang0 := (float(s) / float(ring_segs)) * TAU
			var ang1 := (float(s + 1) / float(ring_segs)) * TAU
			var mid_a := 0.5 * (ang0 + ang1)
			var p0 := _fuse_pt(ang0, za, rxa, rta, rba, ya)
			var p1 := _fuse_pt(ang1, za, rxa, rta, rba, ya)
			var p2 := _fuse_pt(ang1, zb, rxb, rtb, rbb, yb)
			var p3 := _fuse_pt(ang0, zb, rxb, rtb, rbb, yb)
			var out_h := Vector3(cos(mid_a), sin(mid_a), 0.0)
			var seg_col := col_upper if sin(mid_a) > 0.15 else col_body
			if i == 1 and sin(mid_a) > 0.35:
				seg_col = col_cockpit
			_add_quad_outward(st, p0, p1, p2, p3, seg_col, out_h)

	# 2. Straight high-aspect 26.0 m wing (x in [-13.0, +13.0], slight 2.5 deg dihedral)
	# Center wing box + port & starboard tapered high-aspect outer panels
	_add_box(st, Vector3(0.0, 0.56, -0.60), Vector3(8.6, 0.42, 3.00), col_upper)
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		var x_in := sgn * 4.2
		var x_out := sgn * 13.0
		var y_in := 0.58
		var y_out := 0.94
		var z_le_in := -2.05
		var z_te_in := 0.95
		var z_le_out := -1.35
		var z_te_out := 0.40
		var th_in := 0.20
		var th_out := 0.08
		# Top wing skin (+Y)
		_add_quad_outward(st,
			Vector3(x_in, y_in + th_in, z_le_in),
			Vector3(x_out, y_out + th_out, z_le_out),
			Vector3(x_out, y_out + th_out, z_te_out),
			Vector3(x_in, y_in + th_in, z_te_in),
			col_upper, Vector3.UP
		)
		# Bottom wing skin (-Y)
		_add_quad_outward(st,
			Vector3(x_in, y_in - th_in, z_le_in),
			Vector3(x_out, y_out - th_out, z_le_out),
			Vector3(x_out, y_out - th_out, z_te_out),
			Vector3(x_in, y_in - th_in, z_te_in),
			col_body, Vector3.DOWN
		)
		# Leading edge (-Z)
		_add_quad_outward(st,
			Vector3(x_in, y_in - th_in, z_le_in),
			Vector3(x_in, y_in + th_in, z_le_in),
			Vector3(x_out, y_out + th_out, z_le_out),
			Vector3(x_out, y_out - th_out, z_le_out),
			col_dark, Vector3.FORWARD
		)
		# Trailing edge (+Z)
		_add_quad_outward(st,
			Vector3(x_in, y_in - th_in, z_te_in),
			Vector3(x_in, y_in + th_in, z_te_in),
			Vector3(x_out, y_out + th_out, z_te_out),
			Vector3(x_out, y_out - th_out, z_te_out),
			col_body, Vector3.BACK
		)
		# Wingtip cap
		_add_quad_outward(st,
			Vector3(x_out, y_out - th_out, z_le_out),
			Vector3(x_out, y_out + th_out, z_le_out),
			Vector3(x_out, y_out + th_out, z_te_out),
			Vector3(x_out, y_out - th_out, z_te_out),
			col_dark, Vector3(sgn, 0.0, 0.0)
		)

		# 3. Wing Engine Nacelles (x = +-4.2 m, under-wing turboprop pods)
		_add_box(st, Vector3(sgn * 4.20, 0.22, -1.25), Vector3(0.95, 0.92, 4.10), col_body)
		_add_box(st, Vector3(sgn * 4.20, 0.20, -3.38), Vector3(0.76, 0.72, 0.40), col_dark)
		_add_box(st, Vector3(sgn * 4.20, -0.05, -2.65), Vector3(0.42, 0.36, 1.35), col_dark)

	# 4. Horizontal Stabilizer (span = 7.4 m at z = 7.2 m) + Twin Vertical Tails (x = +-2.55 m)
	_add_box(st, Vector3(0.0, 0.56, 7.15), Vector3(7.40, 0.16, 1.65), col_upper)
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		var fx := sgn * 2.55
		# Vertical fin lower & upper tapered panels (twin H-tail silhouette)
		_add_box(st, Vector3(fx, 1.68, 7.35), Vector3(0.16, 2.35, 1.65), col_upper)
		_add_box(st, Vector3(fx, 2.75, 7.55), Vector3(0.17, 0.45, 1.30), col_band)
		# Small ventral stabilizer stub under each twin fin
		_add_box(st, Vector3(fx, 0.18, 7.35), Vector3(0.14, 0.65, 1.25), col_body)

	_airframe_mi = MeshInstance3D.new()
	_airframe_mi.name = "AirframeMesh"
	_airframe_mi.mesh = st.commit()
	_airframe_mi.material_override = _mat_airframe
	_configure_vis(_airframe_mi)
	_airframe_pivot.add_child(_airframe_mi)


func _build_radome_and_sensor_dc2() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_radome := Color(0.18, 0.20, 0.24)   # Matte dark radar radome housing
	var col_sensor := Color(0.08, 0.10, 0.13)   # Dark optical EO/IR chin turret
	var col_lens := Color(0.04, 0.16, 0.22)     # Deep coated optical lens window

	# 1. Round flattened ventral maritime search radome under mid-belly (y = -0.95m, z = -0.8m)
	_add_ellipsoid(st, Vector3(0.0, -0.92, -0.85), Vector3(1.18, 0.44, 1.25), col_radome)

	# 2. Chin EO/IR gyro-stabilized sensor turret ball (z = -6.1m, y = -0.78m)
	_add_ellipsoid(st, Vector3(0.0, -0.76, -6.15), Vector3(0.42, 0.42, 0.42), col_sensor)
	_add_box(st, Vector3(0.0, -0.76, -6.54), Vector3(0.28, 0.22, 0.12), col_lens)
	_add_box(st, Vector3(0.0, -0.44, -6.15), Vector3(0.32, 0.30, 0.36), col_radome)

	# 3. Dorsal SATCOM fairing hump above mid-cabin
	_add_ellipsoid(st, Vector3(0.0, 1.16, -2.45), Vector3(0.52, 0.34, 1.35), col_radome)

	_radome_mi = MeshInstance3D.new()
	_radome_mi.name = "RadomeSensorMesh"
	_radome_mi.mesh = st.commit()
	_radome_mi.material_override = _mat_radome
	_configure_vis(_radome_mi, 4500.0)
	_airframe_pivot.add_child(_radome_mi)


func _build_props_dc3() -> void:
	# 2 spinning propeller discs merged into 1 MultiMeshInstance3D (1 DC total!)
	# driven by _prop_l and _prop_r Node3D pivots rotated smoothly in _process().
	_prop_l = Node3D.new()
	_prop_l.name = "PropPivotLeft"
	_prop_l.position = PROP_LEFT_LOCAL
	_airframe_pivot.add_child(_prop_l)

	_prop_r = Node3D.new()
	_prop_r.name = "PropPivotRight"
	_prop_r.position = PROP_RIGHT_LOCAL
	_airframe_pivot.add_child(_prop_r)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_disc := Color(0.16, 0.18, 0.20, 0.34)
	var col_tip := Color(0.84, 0.72, 0.18, 0.56)
	var col_blade := Color(0.10, 0.11, 0.13, 0.85)

	# Translucent blurred spinner disc (radius = 1.55 m)
	var segs := 14
	for k in range(segs):
		var a0 := (float(k) / float(segs)) * TAU
		var a1 := (float(k + 1) / float(segs)) * TAU
		_add_colored_tri(st,
			Vector3.ZERO,
			Vector3(cos(a0) * 1.42, sin(a0) * 1.42, 0.0),
			Vector3(cos(a1) * 1.42, sin(a1) * 1.42, 0.0),
			col_disc, col_disc, col_disc
		)
		# Yellow safety tip ring
		_add_colored_tri(st,
			Vector3(cos(a0) * 1.42, sin(a0) * 1.42, 0.0),
			Vector3(cos(a0) * 1.56, sin(a0) * 1.56, 0.0),
			Vector3(cos(a1) * 1.56, sin(a1) * 1.56, 0.0),
			col_tip, col_tip, col_tip
		)
		_add_colored_tri(st,
			Vector3(cos(a0) * 1.42, sin(a0) * 1.42, 0.0),
			Vector3(cos(a1) * 1.56, sin(a1) * 1.56, 0.0),
			Vector3(cos(a1) * 1.42, sin(a1) * 1.42, 0.0),
			col_tip, col_tip, col_tip
		)

	# 4 dark radial propeller blades for clear spin visibility
	for b_i in range(4):
		var ba := float(b_i) * (PI * 0.5)
		var dx := cos(ba)
		var dy := sin(ba)
		var px := -dy * 0.11
		var py := dx * 0.11
		_add_colored_tri(st, Vector3(px, py, -0.02), Vector3(-px, -py, -0.02), Vector3(dx * 1.52, dy * 1.52, -0.02), col_blade, col_blade, col_blade)

	var prop_mesh := st.commit()
	_props_mm = MultiMesh.new()
	_props_mm.transform_format = MultiMesh.TRANSFORM_3D
	_props_mm.instance_count = 2
	_props_mm.mesh = prop_mesh

	_props_mm_inst = MultiMeshInstance3D.new()
	_props_mm_inst.name = "PropsMultiMesh"
	_props_mm_inst.multimesh = _props_mm
	_props_mm_inst.material_override = _mat_prop
	_configure_vis(_props_mm_inst, 3200.0)
	_airframe_pivot.add_child(_props_mm_inst)
	_sync_prop_multimesh()


func _build_contrail_and_nav_dc4() -> void:
	# 1 single unshaded translucent mesh holding BOTH twin engine contrails AND emissive nav lights!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_trail_start := Color(0.92, 0.96, 1.0, 0.34)
	var c_trail_end := Color(0.88, 0.94, 1.0, 0.0)

	# Twin lightweight engine contrail ribbons extending 34 m behind nacelles (crossed vertical + horizontal planes)
	for s_i in range(2):
		var sgn := -1.0 if s_i == 0 else 1.0
		var ex := sgn * 4.20
		var ey := 0.22
		var z0 := 1.15
		var z1 := 35.0
		var w0 := 0.32
		var w1 := 1.85
		# Horizontal ribbon
		_add_colored_tri(st, Vector3(ex - w0, ey, z0), Vector3(ex + w0, ey, z0), Vector3(ex + w1, ey, z1), c_trail_start, c_trail_start, c_trail_end)
		_add_colored_tri(st, Vector3(ex - w0, ey, z0), Vector3(ex + w1, ey, z1), Vector3(ex - w1, ey, z1), c_trail_start, c_trail_end, c_trail_end)
		# Vertical ribbon
		_add_colored_tri(st, Vector3(ex, ey - w0, z0), Vector3(ex, ey + w0, z0), Vector3(ex, ey + w1, z1), c_trail_start, c_trail_start, c_trail_end)
		_add_colored_tri(st, Vector3(ex, ey - w0, z0), Vector3(ex, ey + w1, z1), Vector3(ex, ey - w1, z1), c_trail_start, c_trail_end, c_trail_end)

	# Emissive unshaded nav beacons (port red, starboard green, dorsal red anti-collision, tail white)
	_add_unshaded_diamond(st, Vector3(-13.05, 0.94, -0.55), 0.28, Color(1.0, 0.16, 0.12, 1.0))
	_add_unshaded_diamond(st, Vector3(13.05, 0.94, -0.55), 0.28, Color(0.14, 1.0, 0.28, 1.0))
	_add_unshaded_diamond(st, Vector3(0.0, 1.30, 1.20), 0.24, Color(1.0, 0.20, 0.12, 1.0))
	_add_unshaded_diamond(st, Vector3(0.0, 0.56, 8.85), 0.26, Color(1.0, 0.98, 0.90, 1.0))

	_contrail_nav_mi = MeshInstance3D.new()
	_contrail_nav_mi.name = "ContrailAndNavMesh"
	_contrail_nav_mi.mesh = st.commit()
	_contrail_nav_mi.material_override = _mat_contrail
	_configure_vis(_contrail_nav_mi)
	_airframe_pivot.add_child(_contrail_nav_mi)


# ==============================================================================
# GEOMETRY HELPERS (GODOT CW OUTWARD WINDING)
# ==============================================================================
static func _fuse_pt(ang: float, z: float, rx: float, r_top: float, r_bot: float, y_off: float) -> Vector3:
	var c := cos(ang)
	var s := sin(ang)
	var ry := r_top if s >= 0.0 else r_bot
	return Vector3(c * rx, y_off + s * ry, z)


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


static func _add_colored_tri(
	st: SurfaceTool,
	p0: Vector3, p1: Vector3, p2: Vector3,
	c0: Color, c1: Color, c2: Color
) -> void:
	st.set_color(c0); st.add_vertex(p0)
	st.set_color(c1); st.add_vertex(p1)
	st.set_color(c2); st.add_vertex(p2)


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
	_add_quad(st, v0, v1, v2, v3, col)
	_add_quad(st, v7, v6, v5, v4, col)
	_add_quad(st, v3, v2, v6, v7, col)
	_add_quad(st, v4, v5, v1, v0, col)
	_add_quad(st, v1, v5, v6, v2, col)
	_add_quad(st, v4, v0, v3, v7, col)


static func _add_ellipsoid(st: SurfaceTool, center: Vector3, radii: Vector3, col: Color) -> void:
	var rings := 5
	var segs := 10
	for r in range(rings):
		var p0 := -PI * 0.48 + (float(r) / float(rings)) * PI * 0.96
		var p1 := -PI * 0.48 + (float(r + 1) / float(rings)) * PI * 0.96
		var y0 := center.y + sin(p0) * radii.y
		var y1 := center.y + sin(p1) * radii.y
		var c0 := cos(p0)
		var c1 := cos(p1)
		var mid_p := 0.5 * (p0 + p1)
		for s in range(segs):
			var a0 := (float(s) / float(segs)) * TAU
			var a1 := (float(s + 1) / float(segs)) * TAU
			var mid_a := 0.5 * (a0 + a1)
			var out_h := Vector3(cos(mid_a) * cos(mid_p), sin(mid_p), sin(mid_a) * cos(mid_p))
			var v0 := Vector3(center.x + cos(a0) * c0 * radii.x, y0, center.z + sin(a0) * c0 * radii.z)
			var v1 := Vector3(center.x + cos(a1) * c0 * radii.x, y0, center.z + sin(a1) * c0 * radii.z)
			var v2 := Vector3(center.x + cos(a1) * c1 * radii.x, y1, center.z + sin(a1) * c1 * radii.z)
			var v3 := Vector3(center.x + cos(a0) * c1 * radii.x, y1, center.z + sin(a0) * c1 * radii.z)
			_add_quad_outward(st, v0, v1, v2, v3, col, out_h)


static func _add_unshaded_diamond(st: SurfaceTool, center: Vector3, r: float, col: Color) -> void:
	var top := center + Vector3(0.0, r, 0.0)
	var bot := center + Vector3(0.0, -r, 0.0)
	var e := center + Vector3(r, 0.0, 0.0)
	var w := center + Vector3(-r, 0.0, 0.0)
	var n := center + Vector3(0.0, 0.0, -r)
	var s := center + Vector3(0.0, 0.0, r)
	_add_colored_tri(st, top, e, s, col, col, col)
	_add_colored_tri(st, top, s, w, col, col, col)
	_add_colored_tri(st, top, w, n, col, col, col)
	_add_colored_tri(st, top, n, e, col, col, col)
	_add_colored_tri(st, bot, s, e, col, col, col)
	_add_colored_tri(st, bot, w, s, col, col, col)
	_add_colored_tri(st, bot, n, w, col, col, col)
	_add_colored_tri(st, bot, e, n, col, col, col)
