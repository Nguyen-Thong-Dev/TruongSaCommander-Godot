extends RefCounted
class_name ShipHydrodynamics3DOF

## Coupled 3-DOF Naval Surface Vessel Hydrodynamics (Surge, Sway, Yaw + Two-Phase Heel)
## Zero heap allocations in step() and all helpers (Metal iOS 60 FPS safe).
##
## Coordinate & Sign Contract (Godot right-handed, rotation_order = EULER_ORDER_YXZ):
##   Local -Z = Bow (fwd_xz = (-sin(yaw), -cos(yaw)))
##   Local +Z = Stern
##   Local +X = Starboard (right_xz = (cos(yaw), -sin(yaw)))
##   Local -X = Port
##   steer_cmd / rudder_rad: + = Starboard (right turn), - = Port (left turn)
##   yaw_rate (rad/s):       - = Turning right (CW from +Y), + = Turning left (CCW from +Y)
##   sway_mps (m/s):         + = Starboard slip, - = Port slip
##   rotation.z (heel):      + = Starboard up / Port down (outward heel on right turn)
##                           - = Port up / Starboard down (inward heel on right turn)
##   drift_angle_rad:        atan2(-sway_mps, max(abs(surge_mps), 0.6)) when moving (> 0.35 m/s)
##                           + = Bow yawed starboard of ground track (right turn outward slip)
##                           - = Bow yawed port of ground track (left turn outward slip)

# Live 3-DOF hydrodynamic state
var surge_mps: float = 0.0
var sway_mps: float = 0.0
var yaw_rate: float = 0.0
var rudder_rad: float = 0.0
var heel_rudder_term: float = 0.0
var heel_centripetal_term: float = 0.0
var target_turn_heel_rad: float = 0.0
var drift_angle_rad: float = 0.0
var prop_wash_strength: float = 0.0
var world_vel_xz: Vector2 = Vector2.ZERO

# Vessel configuration (defaults tuned for 2,400t 80.0m x 12.5m CSB 8002 DN-2000 OPV)
var displacement_tons: float = 2400.0
var length_m: float = 80.0
var beam_m: float = 12.5
var rudder_arm_m: float = 37.3
var max_fwd_mps: float = 14.5
var max_rev_mps: float = 4.8
var max_rudder_rad: float = deg_to_rad(35.0)
var rudder_slew_rps: float = deg_to_rad(16.0)
var thrust_accel: float = 1.65
var drag_quad: float = 0.0072
var sway_drag_lin: float = 0.29
var sway_drag_quad: float = 0.22
var yaw_inertia_k: float = 3.9
var yaw_damp_lin: float = 0.44
var yaw_damp_quad: float = 10.9
var rudder_lift_k: float = 0.0188
var prop_wash_k: float = 20.0
var heel_rudder_k: float = 0.041
var heel_centripetal_k: float = 0.112
var is_planing_hull: bool = false

# Balanced wind & wave environmental coupling parameters (Metal iOS 1-hand friendly)
var windage_lat_k: float = 0.018
var windage_long_k: float = 0.008
var wind_yaw_k: float = 0.006
var wave_broach_k: float = 0.14
var head_sea_drag_k: float = 0.16

# Pre-allocated per-step external wind & wave inputs (0 heap allocations)
var _ext_wind_vel_xz: Vector2 = Vector2.ZERO
var _ext_yaw_broach: float = 0.0
var _ext_bow_encounter: float = 0.0
var _ext_wave_h_norm: float = -1.0
var _ext_disable_env_forces: bool = false


func configure(params: Dictionary) -> void:
	if params.is_empty():
		return
	if params.has("displacement_tons"):
		displacement_tons = maxf(float(params["displacement_tons"]), 0.5)
	if params.has("length_m"):
		length_m = maxf(float(params["length_m"]), 1.0)
	if params.has("beam_m"):
		beam_m = maxf(float(params["beam_m"]), 0.5)
	if params.has("rudder_arm_m"):
		rudder_arm_m = maxf(float(params["rudder_arm_m"]), 0.2)
	if params.has("max_fwd_mps"):
		max_fwd_mps = maxf(float(params["max_fwd_mps"]), 0.5)
	if params.has("max_rev_mps"):
		max_rev_mps = maxf(float(params["max_rev_mps"]), 0.5)
	if params.has("max_rudder_rad"):
		max_rudder_rad = clampf(float(params["max_rudder_rad"]), 0.05, 1.25)
	if params.has("rudder_slew_rps"):
		rudder_slew_rps = maxf(float(params["rudder_slew_rps"]), 0.05)
	if params.has("thrust_accel"):
		thrust_accel = maxf(float(params["thrust_accel"]), 0.05)
	if params.has("drag_quad"):
		drag_quad = maxf(float(params["drag_quad"]), 0.0001)
	if params.has("sway_drag_lin"):
		sway_drag_lin = maxf(float(params["sway_drag_lin"]), 0.01)
	if params.has("sway_drag_quad"):
		sway_drag_quad = maxf(float(params["sway_drag_quad"]), 0.0)
	if params.has("yaw_inertia_k"):
		yaw_inertia_k = maxf(float(params["yaw_inertia_k"]), 0.05)
	if params.has("yaw_damp_lin"):
		yaw_damp_lin = maxf(float(params["yaw_damp_lin"]), 0.01)
	if params.has("yaw_damp_quad"):
		yaw_damp_quad = maxf(float(params["yaw_damp_quad"]), 0.0)
	if params.has("rudder_lift_k"):
		rudder_lift_k = maxf(float(params["rudder_lift_k"]), 0.0)
	if params.has("prop_wash_k"):
		prop_wash_k = maxf(float(params["prop_wash_k"]), 0.0)
	if params.has("heel_rudder_k"):
		heel_rudder_k = maxf(float(params["heel_rudder_k"]), 0.0)
	if params.has("heel_centripetal_k"):
		heel_centripetal_k = maxf(float(params["heel_centripetal_k"]), 0.0)
	if params.has("is_planing_hull"):
		is_planing_hull = bool(params["is_planing_hull"])
	if params.has("windage_lat_k"):
		windage_lat_k = maxf(float(params["windage_lat_k"]), 0.0)
	if params.has("windage_long_k"):
		windage_long_k = maxf(float(params["windage_long_k"]), 0.0)
	if params.has("wind_yaw_k"):
		wind_yaw_k = maxf(float(params["wind_yaw_k"]), 0.0)
	if params.has("wave_broach_k"):
		wave_broach_k = maxf(float(params["wave_broach_k"]), 0.0)
	if params.has("head_sea_drag_k"):
		head_sea_drag_k = maxf(float(params["head_sea_drag_k"]), 0.0)


## Feeds live wind velocity (m/s on XZ), 4-pt wave broaching torque & bow encounter into next step().
## Pass disable_env_forces = true when docked or in final Auto-Dock approach so berthing stays 100% exact.
func set_external_wind_wave(
	wind_vel_xz: Vector2,
	yaw_broach: float,
	bow_encounter: float,
	disable_env_forces: bool = false,
	wave_h_norm: float = -1.0
) -> void:
	_ext_disable_env_forces = disable_env_forces
	if disable_env_forces:
		_ext_wind_vel_xz = Vector2.ZERO
		_ext_yaw_broach = 0.0
		_ext_bow_encounter = 0.0
		_ext_wave_h_norm = 0.0
	else:
		_ext_wind_vel_xz = wind_vel_xz if wind_vel_xz.is_finite() else Vector2.ZERO
		_ext_yaw_broach = clampf(yaw_broach if is_finite(yaw_broach) else 0.0, -2.0, 2.0)
		_ext_bow_encounter = clampf(bow_encounter if is_finite(bow_encounter) else 0.0, 0.0, 1.5)
		_ext_wave_h_norm = clampf(wave_h_norm, 0.0, 2.2) if (wave_h_norm >= 0.0 and is_finite(wave_h_norm)) else -1.0


func step(
	dt: float,
	throttle: float,
	steer_cmd: float,
	fwd_xz: Vector2,
	right_xz: Vector2,
	wave_orb_slope: Vector4,
	bow_slam: float,
	calm_factor: float
) -> void:
	if dt <= 0.0:
		return
	var dt_c := minf(dt, 0.05)
	var thr := clampf(throttle, -1.0, 1.0)
	var calm_c := clampf(calm_factor, 0.0, 1.0)

	# 1. Hydraulic steering gear slew
	var target_rud := clampf(steer_cmd, -1.0, 1.0) * max_rudder_rad
	rudder_rad = move_toward(rudder_rad, target_rud, rudder_slew_rps * dt_c)

	# 2. Water-relative surge/sway velocities & ocean wave slope projections
	var orb_fwd := wave_orb_slope.x * fwd_xz.x + wave_orb_slope.y * fwd_xz.y
	var orb_right := wave_orb_slope.x * right_xz.x + wave_orb_slope.y * right_xz.y
	var disp_norm := clampf(displacement_tons / 2400.0, 0.0, 1.0)
	var orb_coupling := 0.0 if _ext_disable_env_forces else (0.45 + 0.45 * (1.0 - disp_norm))
	var u_rel := surge_mps - orb_fwd * orb_coupling
	var v_rel := sway_mps - orb_right * orb_coupling

	var slope_fwd := wave_orb_slope.z * fwd_xz.x + wave_orb_slope.w * fwd_xz.y
	var slope_right := wave_orb_slope.z * right_xz.x + wave_orb_slope.w * right_xz.y
	var wave_slope_g := 0.0 if _ext_disable_env_forces else (calm_c * (1.35 if is_planing_hull else 0.55))
	var a_wave_surge := -slope_fwd * wave_slope_g * 0.85
	var a_wave_sway := -slope_right * wave_slope_g * 0.70

	# 2B. Apparent wind leeway/surge/weathercock, wave broaching & head-sea encounter drag
	var a_wind_surge := 0.0
	var a_wind_sway := 0.0
	var tau_wind_yaw := 0.0
	var tau_wave_broach := 0.0
	var a_head_sea_drag := 0.0
	if not _ext_disable_env_forces:
		var wind_spd := _ext_wind_vel_xz.length()
		if wind_spd > 1e-4:
			var env_wind_scale := lerpf(0.35, 1.0, calm_c)
			var wind_pres := clampf(wind_spd / 2.0, 0.0, 1.0)
			var ship_vx := fwd_xz.x * surge_mps + right_xz.x * sway_mps
			var ship_vz := fwd_xz.y * surge_mps + right_xz.y * sway_mps
			var app_wx := _ext_wind_vel_xz.x - ship_vx
			var app_wz := _ext_wind_vel_xz.y - ship_vz
			var app_w_fwd := app_wx * fwd_xz.x + app_wz * fwd_xz.y
			var app_w_right := app_wx * right_xz.x + app_wz * right_xz.y
			a_wind_sway = clampf(windage_lat_k * app_w_right * wind_pres * env_wind_scale, -0.35, 0.35)
			a_wind_surge = clampf(windage_long_k * app_w_fwd * wind_pres * env_wind_scale, -0.35, 0.35)
			# Wind from port -> starboard (app_w_right > 0) weathercocks bow into wind (+yaw_rate CCW)
			tau_wind_yaw = clampf(wind_yaw_k * app_w_right * wind_pres * env_wind_scale, -0.18, 0.18)
		if absf(_ext_yaw_broach) > 1e-5:
			# Positive bow-vs-stern starboard wave push turns bow CW (-yaw_rate)
			tau_wave_broach = clampf(-_ext_yaw_broach * wave_broach_k * calm_c, -0.28, 0.28)
		if _ext_bow_encounter > 1e-4 and u_rel > 0.05:
			var eff_wave_h_norm := _ext_wave_h_norm
			if eff_wave_h_norm < 0.0:
				var slope_mag := sqrt(wave_orb_slope.z * wave_orb_slope.z + wave_orb_slope.w * wave_orb_slope.w)
				eff_wave_h_norm = clampf(maxf(slope_mag * 2.4, wind_spd / 12.0), 0.50, 2.0)
			var fwd_enc_ratio := clampf(u_rel / maxf(max_fwd_mps, 1.0), 0.0, 1.2)
			a_head_sea_drag = minf(
				head_sea_drag_k * _ext_bow_encounter * eff_wave_h_norm * fwd_enc_ratio * thrust_accel,
				thrust_accel * 0.32
			)

	# 3. Stern rudder inflow speed (hull speed + propeller wash) & zero-speed guard
	prop_wash_strength = absf(thr)
	var prop_wash_rud := prop_wash_strength if thr > 0.02 else (prop_wash_strength * 0.25 if (thr < -0.02 and u_rel <= 0.05) else 0.0)
	var v_flow_sq := u_rel * u_rel + prop_wash_k * prop_wash_rud
	var v_flow := sqrt(v_flow_sq)
	var rudder_active := (absf(u_rel) >= 0.05) or (prop_wash_strength >= 0.02)
	var v_signed := u_rel + (sqrt(prop_wash_k * prop_wash_rud) if thr > 0.02 else (-sqrt(prop_wash_k * prop_wash_rud) if (thr < -0.02 and u_rel <= 0.05) else 0.0))
	var flow_sign := clampf(v_signed / 0.45, -1.0, 1.0)

	# 4. Stern rudder lateral lift with stern flow-straightening & high-speed saturation guard
	var f_rud := 0.0
	var f_rud_heel := 0.0
	var delta_eff := 0.0
	if rudder_active:
		delta_eff = rudder_rad
		if flow_sign > 0.0 and v_flow > 0.5:
			var v_stern_rel := v_rel + rudder_arm_m * yaw_rate
			var beta_rud := atan2(-v_stern_rel, maxf(v_flow, 1.0)) * 0.26
			delta_eff = clampf(rudder_rad - beta_rud, -0.78, 0.78)
		var v_ref := maxf(max_fwd_mps, 1.0)
		var v_eff_sq := v_flow_sq / (1.0 + 0.25 * (v_flow_sq / (v_ref * v_ref)))
		f_rud = rudder_lift_k * v_eff_sq * sin(delta_eff) * flow_sign
		var rud_heel_atten := 1.0 - 0.38 * clampf(absf(yaw_rate) / 0.20, 0.0, 1.0)
		f_rud_heel = rudder_lift_k * v_eff_sq * sin(rudder_rad) * flow_sign * rud_heel_atten

	# 5. Surge dynamics (thrust, quadratic+linear drag, turning induced drag, head-sea slam, Coriolis)
	var a_thrust := 0.0
	var a_drag_u := 0.0
	if thr >= 0.0:
		a_thrust = thr * thrust_accel
		a_drag_u = drag_quad * u_rel * absf(u_rel) + (drag_quad * max_fwd_mps * 0.09) * u_rel
	else:
		if u_rel > 0.0:
			# Crash-astern braking against forward headway
			a_thrust = thr * thrust_accel * 0.72
			a_drag_u = drag_quad * u_rel * absf(u_rel) + (drag_quad * max_fwd_mps * 0.09) * u_rel
		else:
			# Astern backing calibrated cleanly to max_rev_mps
			var rev_thrust_max := thrust_accel * 0.55
			var drag_quad_rev := rev_thrust_max / maxf(max_rev_mps * max_rev_mps * 1.09, 1.0)
			a_thrust = thr * rev_thrust_max
			a_drag_u = drag_quad_rev * u_rel * absf(u_rel) + (drag_quad_rev * max_rev_mps * 0.09) * u_rel

	var u_sign := 1.0 if u_rel >= 0.0 else -1.0
	var a_rud_drag := absf(f_rud * sin(delta_eff)) * 0.34 * u_sign
	var a_sway_ind := 0.011 * v_rel * v_rel * u_sign
	var a_slam_drag := clampf(bow_slam, 0.0, 2.0) * 0.42 * clampf(u_rel / maxf(max_fwd_mps, 1.0), 0.0, 1.2)
	var a_surge_ext := a_thrust - a_drag_u - a_rud_drag - a_sway_ind - a_slam_drag - a_head_sea_drag + a_wave_surge + a_wind_surge
	var du := a_surge_ext - sway_mps * yaw_rate

	# 6. Sway dynamics (Coriolis outward slip + stern rudder lateral force + hull cross-flow drag + wind leeway)
	var a_sway_ext := -f_rud * 0.14 - sway_drag_lin * v_rel - sway_drag_quad * v_rel * absf(v_rel) + a_wave_sway + a_wind_sway
	var dv := a_sway_ext + surge_mps * yaw_rate

	# 7. Yaw dynamics (stern rudder arm torque + skeg weathercock + wind weathercock + wave broaching + damping)
	var inv_len := 1.0 / maxf(length_m, 1.0)
	var arm_ratio := rudder_arm_m * inv_len
	var tau_rud := -f_rud * arm_ratio
	var tau_weathercock := -0.14 * maxf(u_rel, 0.0) * v_rel * inv_len
	var tau_damp := -yaw_damp_lin * yaw_rate - yaw_damp_quad * yaw_rate * absf(yaw_rate)
	var dr := (tau_rud + tau_weathercock + tau_wind_yaw + tau_wave_broach + tau_damp) / maxf(yaw_inertia_k, 0.05)

	# 8. Semi-implicit integration with safety guards
	surge_mps = clampf(surge_mps + du * dt_c, -max_rev_mps * 1.35, max_fwd_mps * 1.25)
	sway_mps = clampf(sway_mps + dv * dt_c, -max_fwd_mps * 0.65, max_fwd_mps * 0.65)
	yaw_rate = clampf(yaw_rate + dr * dt_c, -1.25, 1.25)

	# 9. Two-phase heel (displacement hull: brief inward rudder snap -> strong outward centripetal roll;
	#    planing hull: deep inward bank when planing forward)
	var a_cent_raw := -surge_mps * yaw_rate
	if is_planing_hull:
		var planing_fwd := clampf(surge_mps / maxf(max_fwd_mps * 0.25, 1.0), 0.0, 1.0)
		heel_rudder_term = -clampf(f_rud_heel * heel_rudder_k, -0.10, 0.10)
		heel_centripetal_term = -clampf(a_cent_raw * heel_centripetal_k * planing_fwd, -0.34, 0.34)
		target_turn_heel_rad = clampf(heel_rudder_term + heel_centripetal_term, -0.385, 0.385)
	else:
		# Centripetal overturning moment builds with submerged hull lateral resistance (drift development)
		var drift_ref := maxf(absf(surge_mps) * 0.155, 0.50)
		var cent_t := clampf(absf(sway_mps) / drift_ref, 0.0, 1.0)
		var cent_dev := cent_t * cent_t * (3.0 - 2.0 * cent_t)
		heel_rudder_term = -clampf(f_rud_heel * heel_rudder_k, -0.048, 0.048)
		heel_centripetal_term = clampf(a_cent_raw * cent_dev * heel_centripetal_k, -0.24, 0.24)
		target_turn_heel_rad = clampf(heel_rudder_term + heel_centripetal_term, -0.21, 0.21)

	# 10. Drift angle & world XZ velocity vector
	if absf(surge_mps) > 0.35:
		drift_angle_rad = atan2(-sway_mps, maxf(absf(surge_mps), 0.6))
	else:
		drift_angle_rad = 0.0

	world_vel_xz = Vector2(
		fwd_xz.x * surge_mps + right_xz.x * sway_mps,
		fwd_xz.y * surge_mps + right_xz.y * sway_mps
	)


func reset_motion(keep_rudder: bool = false) -> void:
	surge_mps = 0.0
	sway_mps = 0.0
	yaw_rate = 0.0
	if not keep_rudder:
		rudder_rad = 0.0
	heel_rudder_term = 0.0
	heel_centripetal_term = 0.0
	target_turn_heel_rad = 0.0
	drift_angle_rad = 0.0
	prop_wash_strength = 0.0
	world_vel_xz = Vector2.ZERO
	_ext_wind_vel_xz = Vector2.ZERO
	_ext_yaw_broach = 0.0
	_ext_bow_encounter = 0.0
	_ext_wave_h_norm = -1.0
	_ext_disable_env_forces = false


func damp_lateral_and_yaw(dt: float, rate: float = 6.0) -> void:
	if dt <= 0.0:
		return
	var decay := exp(-maxf(rate, 0.0) * minf(dt, 0.1))
	sway_mps *= decay
	yaw_rate *= decay
	heel_rudder_term *= decay
	heel_centripetal_term *= decay
	target_turn_heel_rad = heel_rudder_term + heel_centripetal_term
	drift_angle_rad *= decay
	if absf(sway_mps) < 0.0001:
		sway_mps = 0.0
	if absf(yaw_rate) < 0.0001:
		yaw_rate = 0.0
	if absf(target_turn_heel_rad) < 0.0001:
		heel_rudder_term = 0.0
		heel_centripetal_term = 0.0
		target_turn_heel_rad = 0.0
	if absf(drift_angle_rad) < 0.0001:
		drift_angle_rad = 0.0


func get_rudder_norm() -> float:
	return clampf(rudder_rad / maxf(max_rudder_rad, 0.01), -1.0, 1.0)


func get_drift_deg() -> float:
	return rad_to_deg(drift_angle_rad)


func get_yaw_rate_dps() -> float:
	return rad_to_deg(yaw_rate)


func compute_pd_rudder(yaw_err: float, kp: float = 1.45, kd: float = 1.85) -> float:
	# yaw_err = angle_difference(cur_yaw, desired_yaw).
	# Target to starboard -> yaw_err < 0 -> +steer_cmd; turning right -> yaw_rate < 0 -> damps +steer_cmd.
	return clampf(-yaw_err * kp + yaw_rate * kd, -1.0, 1.0)


func apply_harbor_thruster_assist(yaw_err: float, dt: float, max_yaw_rate_rps: float = 0.32, speed_cutoff_mps: float = 5.5) -> void:
	if dt <= 0.0 or max_yaw_rate_rps <= 0.0 or not is_finite(yaw_err):
		return
	var spd_abs: float = absf(surge_mps)
	if spd_abs < speed_cutoff_mps:
		var blend: float = clampf(1.0 - spd_abs / maxf(speed_cutoff_mps, 0.5), 0.0, 1.0)
		var target_r: float = clampf(yaw_err * 1.15, -max_yaw_rate_rps, max_yaw_rate_rps)
		yaw_rate = move_toward(yaw_rate, target_r, max_yaw_rate_rps * 1.8 * blend * minf(dt, 0.05))


func compute_approach_throttle(dist_m: float, abs_yaw_err: float, max_thr: float, min_crawl_thr: float = 0.08, brake_dist_m: float = 110.0) -> float:
	if not is_finite(dist_m) or not is_finite(abs_yaw_err):
		return 0.0
	# Smooth proportional hold/deadband eliminates 7.5 Hz bang-bang chatter (-0.65 <-> +0.08) during tight harbor turns!
	if abs_yaw_err > 1.35:
		if surge_mps > 2.2:
			return clampf((1.8 - surge_mps) * 0.45, -0.65, 0.0)
		return 0.0 if surge_mps > 1.4 else min_crawl_thr
	if abs_yaw_err > 0.95:
		if surge_mps > 3.2:
			return clampf((2.7 - surge_mps) * 0.35, -0.35, 0.0)
		return 0.0 if surge_mps > 2.4 else min_crawl_thr
	return clampf(sqrt(maxf(dist_m, 0.0) / maxf(brake_dist_m, 1.0)) * max_thr, min_crawl_thr, maxf(max_thr, min_crawl_thr))
