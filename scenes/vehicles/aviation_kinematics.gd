extends RefCounted
class_name AviationKinematics

## Shared Zero-Allocation Flight Kinematics Helpers (v8.8.1 -- Realistic-Balanced Rotorcraft & Metric km/h)
## Pure static math functions (0 heap allocations per frame, 60 Hz Metal iOS safe).
## Coordinate convention: Godot right-handed Y-up, EULER_ORDER_YXZ, nose = -Z, starboard = +X.
## - Positive pitch (+rotation.x) = NOSE UP (approach flare / braking).
## - Negative pitch (-rotation.x) = NOSE DOWN (forward accel / cruise).
## - Positive roll  (+rotation.z) = LEFT WING DOWN (banks INTO left turn, yaw_rate > 0).
## - Negative roll  (-rotation.z) = RIGHT WING DOWN (banks INTO right turn, yaw_rate < 0).

const GRAVITY_MPS2: float = 9.81
const MPS_TO_KMH: float = 3.6
const KMH_TO_MPS: float = 1.0 / 3.6
const MAX_PITCH_DOWN_RAD: float = 0.18325957   # 10.5 deg nose down
const MAX_PITCH_UP_RAD: float = 0.22689280     # 13.0 deg nose up flare
const MAX_BANK_RAD: float = 0.38397244         # 22.0 deg coordinated roll limit


## Converts airspeed / groundspeed from m/s to km/h (zero-alloc metric helper).
static func mps_to_kmh(speed_mps: float) -> float:
	return speed_mps * MPS_TO_KMH


## Converts airspeed / groundspeed from km/h to m/s (zero-alloc metric helper).
static func kmh_to_mps(speed_kmh: float) -> float:
	return speed_kmh * KMH_TO_MPS


## Smooth cosine S-curve rotor RPM spool-up / coast-down (slow start and slow governor settle).
## Traverses 0.0 -> 1.0 in exactly up_sec and 1.0 -> 0.0 in exactly down_sec with zero linear snap.
static func smooth_spool_rpm(cur_rpm: float, target_rpm: float, up_sec: float, down_sec: float, dt: float) -> float:
	if dt <= 0.0:
		return clampf(cur_rpm, 0.0, 1.0)
	var cur_c := clampf(cur_rpm, 0.0, 1.0)
	var tgt_c := clampf(target_rpm, 0.0, 1.0)
	if absf(tgt_c - cur_c) <= 0.00005:
		return tgt_c
	var t_cur := acos(clampf(1.0 - 2.0 * cur_c, -1.0, 1.0)) / PI
	var t_tgt := acos(clampf(1.0 - 2.0 * tgt_c, -1.0, 1.0)) / PI
	var dur := maxf(up_sec if t_tgt >= t_cur else down_sec, 0.05)
	var step := dt / dur
	if absf(t_tgt - t_cur) <= step:
		return tgt_c
	var t_next := move_toward(t_cur, t_tgt, step)
	return clampf(0.5 - 0.5 * cos(PI * t_next), 0.0, 1.0)


## Strictly acceleration-clamped 3D rotorcraft velocity integration step.
## Bounds horizontal accel (<= max_accel_h), horizontal braking decel (<= max_decel_h),
## and vertical accel (<= max_accel_v) to guarantee realistic G-loads and zero spikes.
static func step_heli_velocity(
	cur_vel: Vector3,
	desired_vel: Vector3,
	max_accel_h: float,
	max_decel_h: float,
	max_accel_v: float,
	dt: float
) -> Vector3:
	if dt <= 0.0:
		return cur_vel
	var cur_hx := cur_vel.x
	var cur_hz := cur_vel.z
	var dv_hx := desired_vel.x - cur_hx
	var dv_hz := desired_vel.z - cur_hz
	var dv_h_len := sqrt(dv_hx * dv_hx + dv_hz * dv_hz)
	var out_hx := cur_hx
	var out_hz := cur_hz

	if dv_h_len > 0.00001:
		var lim_h := maxf(max_accel_h, 0.05)
		var dec_h := maxf(max_decel_h, 0.05)
		var cur_h_sq := cur_hx * cur_hx + cur_hz * cur_hz
		if cur_h_sq > 0.01:
			var cur_h_len := sqrt(cur_h_sq)
			var des_h_len := sqrt(desired_vel.x * desired_vel.x + desired_vel.z * desired_vel.z)
			if des_h_len < cur_h_len:
				var along := (dv_hx * cur_hx + dv_hz * cur_hz) / cur_h_len
				if along < 0.0:
					var brake_ratio := clampf(-along / dv_h_len, 0.0, 1.0)
					lim_h = lerpf(lim_h, dec_h, brake_ratio)
		var max_step_h := lim_h * dt
		if dv_h_len > max_step_h:
			var inv_scale := max_step_h / dv_h_len
			dv_hx *= inv_scale
			dv_hz *= inv_scale
		out_hx = cur_hx + dv_hx
		out_hz = cur_hz + dv_hz

	var max_step_v := maxf(max_accel_v, 0.05) * dt
	var dv_y := clampf(desired_vel.y - cur_vel.y, -max_step_v, max_step_v)
	return Vector3(out_hx, cur_vel.y + dv_y, out_hz)


## Continuous constant-deceleration approach speed profile (v = sqrt(2 * a * d)).
## Smoothly brings groundspeed to min_crawl (0 km/h at pad center) without speed steps.
static func approach_speed_profile(
	dist_h: float,
	cruise_spd: float,
	decel_a: float,
	min_crawl: float = 0.0
) -> float:
	var spd := sqrt(maxf(2.0 * maxf(decel_a, 0.05) * maxf(dist_h, 0.0), 0.0))
	return clampf(spd, min_crawl, maxf(cruise_spd, min_crawl))


## Smooth In-Ground-Effect (IGE) vertical sink rate profile for cushioned touchdown.
## > 3.5 m: high_sink | 1.2..3.5 m: smooth ease to mid_sink | < 1.2 m: cushion to 0.45 m/s (~1.6 km/h vertical).
static func ground_effect_sink_rate(
	h_agl: float,
	high_sink: float = 1.65,
	mid_sink: float = 0.90,
	cushion_sink: float = 0.45
) -> float:
	if h_agl >= 3.5:
		return high_sink
	if h_agl >= 1.2:
		var u := clampf((h_agl - 1.2) / 2.3, 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		return lerpf(mid_sink, high_sink, s)
	var u_low := clampf(h_agl / 1.2, 0.0, 1.0)
	var s_low := u_low * u_low * (3.0 - 2.0 * u_low)
	return lerpf(cushion_sink, mid_sink, s_low)


## Computes physical helicopter pitch and roll from live velocity, acceleration, yaw, and yaw_rate.
## Returns Vector2(target_pitch_rad, target_roll_rad):
## - Forward accel / cruise pitches nose-down (-6..-10.5 deg).
## - Approach braking automatically pitches NOSE-UP FLARE (+8..+13 deg).
## - Coordinated turn roll leans INTO turns (+roll = left bank for yaw_rate > 0), clamped +-22 deg.
static func compute_heli_pitch_roll(
	vel: Vector3,
	accel: Vector3,
	yaw: float,
	yaw_rate: float,
	cruise_spd: float
) -> Vector2:
	var sy := sin(yaw)
	var cy := cos(yaw)
	# Godot -Z nose forward, +X starboard right
	var fwd_x := -sy
	var fwd_z := -cy
	var right_x := cy
	var right_z := -sy

	var fwd_spd := vel.x * fwd_x + vel.z * fwd_z
	var fwd_accel := accel.x * fwd_x + accel.z * fwd_z
	var lat_accel := accel.x * right_x + accel.z * right_z

	var spd_norm := clampf(fwd_spd / maxf(cruise_spd, 10.0), -0.45, 1.25)
	var target_pitch := 0.0
	if fwd_accel >= 0.0:
		# Nose-down pitch during forward acceleration and steady cruise (-6..-10.5 deg)
		target_pitch = -fwd_accel * 0.036 - spd_norm * 0.115
	else:
		# Physical deceleration flare: continuous at 0, pitches nose-up +8..+13 deg during braking
		var decel_mag := -fwd_accel
		var flare_blend := clampf(decel_mag / 1.20, 0.0, 1.0)
		var cruise_trim := -spd_norm * 0.115 * (1.0 - flare_blend * 0.72)
		target_pitch = decel_mag * 0.108 + cruise_trim
	target_pitch = clampf(target_pitch, -MAX_PITCH_DOWN_RAD, MAX_PITCH_UP_RAD)

	# Coordinated turn bank + pure lateral sidestep tilt (continuous, zero double-counting)
	var bank_turn := atan2(fwd_spd * yaw_rate, GRAVITY_MPS2)
	var bank_lat := atan2(-lat_accel, GRAVITY_MPS2) * 0.65
	var target_roll := 0.0
	if bank_turn >= 0.0 and bank_lat >= 0.0:
		target_roll = maxf(bank_turn, bank_lat)
	elif bank_turn <= 0.0 and bank_lat <= 0.0:
		target_roll = minf(bank_turn, bank_lat)
	else:
		target_roll = bank_turn + bank_lat
	target_roll = clampf(target_roll, -MAX_BANK_RAD, MAX_BANK_RAD)

	return Vector2(target_pitch, target_roll)


## Aerodynamic coordinated turn yaw rate limit: omega_phys = (g * tan(max_bank)) / max(V, 14.0).
static func compute_coordinated_turn_omega(
	speed_mps: float,
	yaw_err: float,
	max_bank_rad: float,
	max_omega: float = 0.55
) -> float:
	var bank := clampf(absf(max_bank_rad), 0.05, 0.78)
	var omega_phys := (GRAVITY_MPS2 * tan(bank)) / maxf(speed_mps, 14.0)
	var lim := minf(omega_phys, maxf(max_omega, 0.05))
	return clampf(yaw_err * 2.0, -lim, lim)


## Coordinated fixed-wing fighter turn step (60 Hz zero-alloc).
## Coordinate frame: Godot -Z nose forward, +X starboard right, +roll = left wing down (+omega).
## Returns Vector2(next_yaw_rad, next_roll_rad) using omega = (GRAVITY_MPS2 * tan(next_roll)) / max(speed_mps, 32.0).
static func compute_jet_turn_step(
	cur_yaw: float,
	desired_yaw: float,
	cur_roll: float,
	speed_mps: float,
	max_bank_rad: float,
	bank_rate: float,
	dt: float
) -> Vector2:
	if not is_finite(cur_yaw):
		cur_yaw = 0.0
	if not is_finite(desired_yaw):
		desired_yaw = cur_yaw
	if not is_finite(cur_roll):
		cur_roll = 0.0
	cur_roll = clampf(cur_roll, -1.25, 1.25)
	var cur_y := wrapf(cur_yaw, -PI, PI)
	if not is_finite(dt) or dt <= 0.0:
		return Vector2(cur_y, cur_roll)
	var yaw_err := angle_difference(cur_y, desired_yaw)
	var eff_v := maxf(speed_mps if is_finite(speed_mps) else 32.0, 32.0)
	var bank_lim := clampf(absf(max_bank_rad) if is_finite(max_bank_rad) else 0.78, 0.05, 1.25)
	var target_bank := clampf(yaw_err * 1.45, -bank_lim, bank_lim)
	var rate_c := maxf(bank_rate if is_finite(bank_rate) else 2.0, 0.1)
	var smooth_roll := lerpf(cur_roll, target_bank, clampf(1.0 - exp(-rate_c * 2.2 * dt), 0.0, 1.0))
	var next_roll := clampf(move_toward(cur_roll, smooth_roll, rate_c * dt), -1.25, 1.25)
	var omega := (GRAVITY_MPS2 * tan(next_roll)) / eff_v
	var yaw_step := omega * dt
	if absf(yaw_err) <= absf(yaw_step) and signf(yaw_err) == signf(omega):
		yaw_step = yaw_err
	return Vector2(wrapf(cur_y + yaw_step, -PI, PI), next_roll)


## Linear lead-pursuit intercept point avoiding high-speed overshoot circling (zero-alloc).
static func compute_lead_pursuit_point(
	shooter_pos: Vector3,
	target_pos: Vector3,
	target_vel: Vector3,
	shooter_speed: float,
	max_lead_s: float = 4.5
) -> Vector3:
	var cap_s := clampf(max_lead_s, 0.0, 12.0)
	if cap_s <= 0.0:
		return target_pos
	var rel := target_pos - shooter_pos
	var dist := rel.length()
	if dist < 1.0 or target_vel.length_squared() < 0.01:
		return target_pos
	var spd := maxf(shooter_speed, 32.0)
	var a := target_vel.length_squared() - spd * spd
	var b := 2.0 * rel.dot(target_vel)
	var c := dist * dist
	var t_lead := dist / spd
	if absf(a) < 0.001:
		if b < -0.001:
			t_lead = -c / b
	else:
		var disc := b * b - 4.0 * a * c
		if disc >= 0.0:
			var sqrt_d := sqrt(disc)
			var t1 := (-b - sqrt_d) / (2.0 * a)
			var t2 := (-b + sqrt_d) / (2.0 * a)
			if t1 > 0.0 and t2 > 0.0:
				t_lead = minf(t1, t2)
			elif t1 > 0.0:
				t_lead = t1
			elif t2 > 0.0:
				t_lead = t2
	var close_taper := clampf((dist - 40.0) / 140.0, 0.25, 1.0)
	t_lead = clampf(t_lead * close_taper, 0.0, cap_s)
	return target_pos + target_vel * t_lead


## Right-echelon formation slot coordinate in Godot -Z forward / +X right / +Y up frame (zero-alloc).
## Positive right_m = starboard (+X local), positive aft_m = behind leader (+Z local), positive up_m = above (+Y).
static func compute_formation_slot_pos(
	lead_pos: Vector3,
	lead_yaw: float,
	right_m: float,
	aft_m: float,
	up_m: float
) -> Vector3:
	var sy := sin(lead_yaw)
	var cy := cos(lead_yaw)
	var right_x := cy
	var right_z := -sy
	var aft_x := sy
	var aft_z := cy
	return Vector3(
		lead_pos.x + right_x * right_m + aft_x * aft_m,
		lead_pos.y + up_m,
		lead_pos.z + right_z * right_m + aft_z * aft_m
	)


## FMS turn-anticipation + abeam capture for high-speed fighter jet waypoints (zero-alloc).
static func should_advance_air_wp(
	pts: PackedVector3Array,
	idx: int,
	pos: Vector3,
	pass_rad: float,
	r_min: float
) -> bool:
	var count := pts.size()
	if idx < 0 or idx >= count:
		return false
	var wp := pts[idx]
	var dx := wp.x - pos.x
	var dz := wp.z - pos.z
	var dist := sqrt(dx * dx + dz * dz)
	if dist <= pass_rad:
		return true
	if idx >= count - 1:
		if idx > 0:
			var prev_f := pts[idx - 1]
			var sf := Vector2(wp.x - prev_f.x, wp.z - prev_f.z)
			var sfl := sf.length()
			if sfl > 1.0:
				var uf := sf / sfl
				var relf := Vector2(pos.x - wp.x, pos.z - wp.z)
				if relf.dot(uf) >= 0.0 and dist < maxf(pass_rad * 2.2, minf(r_min * 0.75, 520.0)):
					return true
		return false
	var nxt := pts[idx + 1]
	var out_v := Vector2(nxt.x - wp.x, nxt.z - wp.z)
	var out_len := out_v.length()
	if out_len > 1.0:
		var u_out := out_v / out_len
		var rel := Vector2(pos.x - wp.x, pos.z - wp.z)
		if idx == 0:
			var lead0 := maxf(pass_rad, minf(r_min * 0.45, out_len * 0.42))
			if dist <= lead0 or (rel.dot(u_out) >= 0.0 and dist < maxf(r_min * 1.45, 520.0)):
				return true
			return false
		var prev := pts[idx - 1]
		var in_v := Vector2(wp.x - prev.x, wp.z - prev.z)
		var in_len := in_v.length()
		if in_len > 1.0:
			var u_in := in_v / in_len
			var turn_ang := acos(clampf(u_in.dot(u_out), -1.0, 1.0))
			var max_lead := minf(in_len * 0.45, out_len * 0.45)
			var lead_d := clampf(
				r_min * 1.12 * tan(minf(turn_ang * 0.5, 1.22)),
				minf(pass_rad, max_lead),
				maxf(pass_rad, max_lead)
			)
			if dist <= lead_d:
				return true
			if rel.dot(u_in) >= 0.0 and dist < maxf(r_min * 1.7, 520.0):
				return true
	return false
