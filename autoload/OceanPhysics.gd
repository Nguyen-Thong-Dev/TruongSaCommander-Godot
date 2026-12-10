extends Node

## Shared 6-Wave Gerstner Ocean Physics & Truong Sa Superellipse Geography (Autoload: OceanPhysics)
## Formula matches shaders/gerstner_ocean.gdshader 1:1 so vessels, buoys & seafoam stay locked to waves.

const ISLAND_CENTER := Vector2(0.0, -240.0)
const ISLAND_GROUND_Y: float = 2.40
const ISLAND_BRANCH_ROAD_Y: float = 2.48
const ISLAND_PLAZA_Y: float = 2.52
const ISLAND_JOG_TRACK_Y: float = 2.488
const ISLAND_SEAWALL_TOP_Y: float = 2.60
const ISLAND_PIER_Y: float = 2.85
const FISHING_QUAY_Y: float = 2.65

## Reserved SE coastal plot for Chief's Private Compound (x in [103, 135], z in [-142, -112] -> 32 x 30m)
const CHIEF_HOUSE_MIN := Vector2(103.0, -142.0)
const CHIEF_HOUSE_MAX := Vector2(135.0, -112.0)

## Offshore Oil & Gas Complex (v8.4.0): Dai Hung-TS Platform & FSO Truong Sa-01 Tanker
const OIL_RIG_CENTER := Vector2(220.0, 2620.0)
const FSO_CENTER := Vector2(550.0, 2710.0)

## 6 Wind-Aligned Gerstner Waves: relative angles (deg) around prevailing ocean wind + wavelength/steepness/amp/speed
const W_REL_DEG: PackedFloat32Array = [0.0, -24.0, 56.0, 18.0, -34.0, 32.0]
const W_LEN: PackedFloat32Array = [146.0, 94.0, 58.0, 35.0, 19.5, 11.2]
const W_LEN_STORM: PackedFloat32Array = [245.0, 160.0, 98.0, 35.0, 19.5, 11.2]
const W_STEEP: PackedFloat32Array = [0.24, 0.21, 0.17, 0.14, 0.10, 0.08]
const W_RATIO: PackedFloat32Array = [0.56, 0.38, 0.25, 0.16, 0.09, 0.05]
const W_AMP_CAP: PackedFloat32Array = [1000.0, 1000.0, 1000.0, 0.65, 0.28, 0.14]
const W_SPEED: PackedFloat32Array = [1.05, 1.24, 1.48, 1.82, 2.25, 2.75]
const PHASE_WRAP_RAD: float = TAU * 1024.0

## Single source of truth for satellite island ocean anti-flood & bathymetry masks (8 slots: Vector4(cx, cz, rx, rz)).
## Slots 0..5: Song Tu Tay, Sinh Ton, Nam Yet, Dao Da Lon, Dao Da Tay, Dao An Bang; Slots 6..7: reserved (Vector4.ZERO).
const SAT_ISLAND_COUNT: int = 8
const SAT_ISLAND_MASKS: Array[Vector4] = [
	Vector4(-720.0,  -1650.0,  92.0,  62.0), # 0: Song Tu Tay
	Vector4(1320.0,    340.0,  78.0,  50.0), # 1: Sinh Ton
	Vector4(-1350.0,  -280.0,  86.0,  56.0), # 2: Nam Yet
	Vector4(2850.0,  -2450.0, 185.0, 135.0), # 3: Dao Da Lon (Training Island)
	Vector4(-2950.0,  1450.0, 115.0,  82.0), # 4: Dao Da Tay (Coral Reef Shoal)
	Vector4(3250.0,   2150.0,  98.0,  72.0), # 5: Dao An Bang (Antique Lighthouse)
	Vector4(0.0, 0.0, 0.0, 0.0),             # 6: Reserved
	Vector4(0.0, 0.0, 0.0, 0.0),             # 7: Reserved
]

## Precomputed wave numbers, phase speeds, wind-aligned directions & continuous phases (zero allocations in hot loops)
var _w_k: PackedFloat32Array = PackedFloat32Array()
var _w_c: PackedFloat32Array = PackedFloat32Array()
var _w_rel_rad: PackedFloat32Array = PackedFloat32Array()
var _w_dx: PackedFloat32Array = PackedFloat32Array()
var _w_dz: PackedFloat32Array = PackedFloat32Array()
var _w_phase: PackedFloat32Array = PackedFloat32Array()
var _last_wave_height_for_k: float = -1.0

## Pre-allocated shader uniform packs (0 heap allocations per frame)
var _wave_dir_uniforms: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _wave_phase_uniforms: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO]

## Pre-allocated 6-wave scratch buffers for fast 4-point vessel buoyancy & wave forces (0 heap allocations)
var _tmp_a: PackedFloat32Array = PackedFloat32Array()
var _tmp_qa: PackedFloat32Array = PackedFloat32Array()
var _tmp_kx: PackedFloat32Array = PackedFloat32Array()
var _tmp_kz: PackedFloat32Array = PackedFloat32Array()
var _tmp_ph: PackedFloat32Array = PackedFloat32Array()
var _wave_force_scratch: Dictionary = {
	"orb_vx": 0.0,
	"orb_vz": 0.0,
	"slope_x": 0.0,
	"slope_z": 0.0,
	"yaw_broach_torque": 0.0,
	"bow_encounter": 0.0,
	"roll_slope": 0.0,
}

## Fast squared-radius early-out bounds (exact parity with Truong Sa Lon & 6 satellite islands)
const TRUONG_SA_CALM_MAX_R_SQ: float = 270400.0       # 520.0^2 > max(shore_r * 1.62) ~= 511.9m
const TRUONG_SA_SHELF_MAX_R_SQ: float = 4000000.0     # 2000.0^2 > max(shore_r * 6.20) ~= 1959.2m
const SAT_CALM_INNER_R_SQ: float = 1440000.0          # 1200.0^2 < min(sat dist - 1.68*rx) ~= 1232m
const SAT_CALM_OUTER_R_SQ: float = 18500000.0         # 4301.0^2 > max(sat dist + 1.68*rx) ~= 4062m
const SAT_CALM_EL_SQ_LIMIT: float = 2.8224            # 1.68^2
const SAT_BATHY_INNER_R_SQ: float = 705600.0          # 840.0^2 < min(sat/reef/dk1/trench shelf) ~= 845m
const SAT_BATHY_EL_SQ_LIMIT: float = 38.44            # 6.20^2

## Monotonic ocean simulation clock shared between CPU physics & GPU shader uniform u_time
var ocean_time: float = 0.0
## Live prevailing ocean wind direction on XZ plane (always unit length; smoothly follows GameState.wind_dir_xz)
var wind_dir: Vector2 = Vector2(-0.70710678, 0.70710678)
## Smoothly integrated normal-map wind UV scroll phase (wrapped mod 1024.0 -> zero weather jump)
var wind_uv_phase: Vector2 = Vector2.ZERO
## Smoothly integrated scalar along-wind phase for Langmuir foam streaks (wrapped mod 1024.0 -> zero reverse drift on wind turn)
var wind_along_phase: float = 0.0
## Smoothly integrated cloth & foliage wind phases (exact period wrap -> zero jump at TIME >= 600s or Beaufort change)
var flag_phase: float = 0.0
var foliage_phase: float = 0.0
var foliage_flutter_phase: float = 0.0
## Live camera XZ anchor for Langmuir foam streaks (prevents far-field wind-rotation whip)
var ocean_anchor_xz: Vector2 = Vector2.ZERO
var _ocean_wind_angle: float = 2.35619449

## Shared live ship-to-ship collision footprint registry (Contract #1, zero per-frame alloc on update)
var _ship_footprints: Dictionary = {}


func _exit_tree() -> void:
	_ship_footprints.clear()


## Registers or updates an active vessel's 2D capsule footprint on the XZ sea plane.
func register_ship_footprint(ship_id: String, center_xz: Vector2, fwd_xz: Vector2, half_len: float, half_beam: float) -> void:
	if ship_id.is_empty() or not center_xz.is_finite():
		return
	var norm_fwd := Vector2(0.0, -1.0)
	if fwd_xz.is_finite() and fwd_xz.length_squared() > 1e-6:
		norm_fwd = fwd_xz.normalized()
	var hl := maxf(half_len, 0.5)
	var hb := maxf(half_beam, 0.5)
	if _ship_footprints.has(ship_id):
		var entry: Dictionary = _ship_footprints[ship_id]
		entry["center"] = center_xz
		entry["fwd"] = norm_fwd
		entry["half_len"] = hl
		entry["half_beam"] = hb
	else:
		_ship_footprints[ship_id] = {
			"center": center_xz,
			"fwd": norm_fwd,
			"half_len": hl,
			"half_beam": hb,
		}


## Removes a vessel's footprint from the active registry (must be called in vessel _exit_tree()).
func unregister_ship_footprint(ship_id: String) -> void:
	if ship_id.is_empty():
		return
	_ship_footprints.erase(ship_id)


## Resolves capsule/circle separation for a hull station against all other registered active ships.
func push_out_other_ships(self_id: String, pos_xz: Vector2, self_radius: float) -> Vector2:
	if _ship_footprints.is_empty() or not pos_xz.is_finite():
		return pos_xz
	var p := pos_xz
	var rad := maxf(self_radius, 0.5)
	for _pass in range(2):
		var pushed_any := false
		for sid_v: Variant in _ship_footprints.keys():
			var sid := str(sid_v)
			if sid == self_id:
				continue
			var entry: Dictionary = _ship_footprints[sid_v]
			var oc: Vector2 = entry["center"] as Vector2
			var fwd: Vector2 = entry["fwd"] as Vector2
			var hl: float = float(entry["half_len"])
			var hb: float = float(entry["half_beam"])
			var min_sep := hb + rad
			# Fast broadphase rejection before capsule projection
			var max_reach := hl + rad + 1.0
			if absf(p.x - oc.x) > max_reach or absf(p.y - oc.y) > max_reach:
				continue
			var seg_half := maxf(0.0, hl - hb)
			var rel := p - oc
			var proj := clampf(rel.dot(fwd), -seg_half, seg_half)
			var closest := oc + fwd * proj
			var diff := p - closest
			var d_sq := diff.length_squared()
			if d_sq < min_sep * min_sep:
				var push_n: Vector2
				if d_sq > 1e-6:
					push_n = diff / sqrt(d_sq)
				else:
					push_n = Vector2(-fwd.y, fwd.x)
					if push_n.length_squared() < 1e-6:
						push_n = Vector2(1.0, 0.0)
				p = closest + push_n * (min_sep + 0.05)
				pushed_any = true
		if not pushed_any:
			break
	return p


func _ready() -> void:
	var init_wd := GameState.wind_dir_xz
	if init_wd.length_squared() > 1e-6:
		_ocean_wind_angle = atan2(init_wd.y, init_wd.x)
	else:
		_ocean_wind_angle = atan2(0.70710678, -0.70710678)
	wind_dir = Vector2(cos(_ocean_wind_angle), sin(_ocean_wind_angle))
	_w_k.resize(6)
	_w_c.resize(6)
	_w_rel_rad.resize(6)
	_w_dx.resize(6)
	_w_dz.resize(6)
	_w_phase.resize(6)
	_tmp_a.resize(6)
	_tmp_qa.resize(6)
	_tmp_kx.resize(6)
	_tmp_kz.resize(6)
	_tmp_ph.resize(6)
	for i in range(6):
		var k := TAU / W_LEN[i]
		_w_k[i] = k
		_w_c[i] = sqrt(9.81 / k) * W_SPEED[i]
		var rel_r := deg_to_rad(W_REL_DEG[i])
		_w_rel_rad[i] = rel_r
		var w_ang := _ocean_wind_angle + rel_r
		_w_dx[i] = cos(w_ang)
		_w_dz[i] = sin(w_ang)
		_w_phase[i] = 0.0
	_last_wave_height_for_k = -1.0
	_sync_effective_wave_params(GameState.wave_height)
	_sync_wave_uniform_caches()


func _sync_wave_uniform_caches() -> void:
	_wave_dir_uniforms[0] = Vector4(_w_dx[0], _w_dz[0], _w_dx[1], _w_dz[1])
	_wave_dir_uniforms[1] = Vector4(_w_dx[2], _w_dz[2], _w_dx[3], _w_dz[3])
	_wave_dir_uniforms[2] = Vector4(_w_dx[4], _w_dz[4], _w_dx[5], _w_dz[5])
	_wave_phase_uniforms[0] = Vector4(_w_phase[0], _w_phase[1], _w_phase[2], _w_phase[3])
	_wave_phase_uniforms[1] = Vector4(_w_phase[4], _w_phase[5], 0.0, 0.0)


func get_wave_dir_uniforms() -> Array[Vector4]:
	return _wave_dir_uniforms


func get_wave_phase_uniforms() -> Array[Vector4]:
	return _wave_phase_uniforms


## Immediately aligns ocean swell wave directions to GameState.wind_dir_xz (used after SaveManager load).
func snap_wind_to_target() -> void:
	if GameState == null:
		return
	var target_wd := GameState.wind_dir_xz
	if target_wd.length_squared() <= 1e-6:
		return
	_ocean_wind_angle = atan2(target_wd.y, target_wd.x)
	wind_dir.x = cos(_ocean_wind_angle)
	wind_dir.y = sin(_ocean_wind_angle)
	if _w_rel_rad.size() < 6 or _w_dx.size() < 6 or _w_dz.size() < 6:
		return
	for i in range(6):
		var w_ang := _ocean_wind_angle + _w_rel_rad[i]
		_w_dx[i] = cos(w_ang)
		_w_dz[i] = sin(w_ang)
	_sync_effective_wave_params(GameState.wave_height)
	_sync_wave_uniform_caches()


func _sync_effective_wave_params(h_global: float) -> void:
	if _w_k.size() < 6:
		return
	if absf(h_global - _last_wave_height_for_k) <= 1e-5:
		return
	_last_wave_height_for_k = h_global
	var swell_stretch := smoothstep(2.2, 6.6, h_global)
	for i in range(3):
		var eff_len := lerpf(W_LEN[i], W_LEN_STORM[i], swell_stretch)
		var k := TAU / eff_len
		_w_k[i] = k
		_w_c[i] = sqrt(9.81 / k) * W_SPEED[i]


func _process(delta: float) -> void:
	ocean_time += delta
	var old_k0 := _w_k[0]
	var old_k1 := _w_k[1]
	var old_k2 := _w_k[2]
	_sync_effective_wave_params(GameState.wave_height)

	# Smoothly rotate ocean wave train toward GameState.wind_dir_xz (max 0.035 rad/s, shortest arc -> low far-field drift)
	var rotated := false
	var target_wd := GameState.wind_dir_xz
	if target_wd.length_squared() > 1e-6:
		var target_ang := atan2(target_wd.y, target_wd.x)
		var ang_diff := wrapf(target_ang - _ocean_wind_angle, -PI, PI)
		if absf(ang_diff) > 1e-6:
			var max_step := 0.035 * delta
			if absf(ang_diff) <= max_step:
				_ocean_wind_angle = target_ang
			else:
				_ocean_wind_angle = wrapf(_ocean_wind_angle + signf(ang_diff) * max_step, -PI, PI)
			rotated = true
	wind_dir.x = cos(_ocean_wind_angle)
	wind_dir.y = sin(_ocean_wind_angle)

	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_3d()
		if cam != null:
			var cp := cam.global_position
			ocean_anchor_xz.x = cp.x
			ocean_anchor_xz.y = cp.z

	var k_changed := (
		absf(_w_k[0] - old_k0) > 1e-7
		or absf(_w_k[1] - old_k1) > 1e-7
		or absf(_w_k[2] - old_k2) > 1e-7
	)
	var anchor_x := ocean_anchor_xz.x if (rotated or k_changed) else 0.0
	var anchor_z := ocean_anchor_xz.y if (rotated or k_changed) else 0.0

	for i in range(6):
		var k_i := _w_k[i]
		var c_i := _w_c[i]
		var old_dx := _w_dx[i]
		var old_dz := _w_dz[i]
		var phase_comp := 0.0
		if rotated:
			var w_ang := _ocean_wind_angle + _w_rel_rad[i]
			var new_dx := cos(w_ang)
			var new_dz := sin(w_ang)
			_w_dx[i] = new_dx
			_w_dz[i] = new_dz
			phase_comp += k_i * ((old_dx - new_dx) * anchor_x + (old_dz - new_dz) * anchor_z)
		if k_changed and i < 3:
			var old_k_i := old_k0 if i == 0 else (old_k1 if i == 1 else old_k2)
			phase_comp += (old_k_i - k_i) * (old_dx * anchor_x + old_dz * anchor_z)
		_w_phase[i] = fposmod(_w_phase[i] + phase_comp - k_i * c_i * delta, PHASE_WRAP_RAD)

	_sync_wave_uniform_caches()

	var wind_spd_mul := 0.85 + GameState.wind_strength * 0.55
	var uv_step := delta * 0.0175 * wind_spd_mul
	wind_uv_phase.x = fposmod(wind_uv_phase.x + wind_dir.x * uv_step, 1024.0)
	wind_uv_phase.y = fposmod(wind_uv_phase.y + wind_dir.y * uv_step, 1024.0)
	wind_along_phase = fposmod(wind_along_phase + uv_step, 1024.0)

	var wind_clamped := clampf(GameState.wind_strength, 0.0, 3.0)
	flag_phase = fposmod(flag_phase + delta * (2.65 + wind_clamped * 3.45), TAU * 100.0)
	foliage_phase = fposmod(foliage_phase + delta * (0.88 + wind_clamped * 0.35), TAU * 2000.0)
	foliage_flutter_phase = fposmod(foliage_flutter_phase + delta * (3.8 + wind_clamped * 1.6), TAU * 2000.0)
	WorldBuilderUtils.update_flag_wind(GameState.wind_strength, GameState.wind_dir_xz, flag_phase)


## Exact superellipse coastline radius for Dao Truong Sa Lon (rx=304m, rz=162..184m, p=2.45)
func truong_sa_shore_radius(angle: float) -> float:
	var rx := 304.0
	var c := cos(angle)
	var s := sin(angle)
	var rz := 162.0 + (0.5 - 0.5 * s) * 22.0
	var p := 2.45
	var term_x := pow(maxf(absf(c) / rx, 1e-6), p)
	var term_z := pow(maxf(absf(s) / rz, 1e-6), p)
	var base_ellipse := 1.0 / pow(term_x + term_z, 1.0 / p)

	var organic := (
		sin(angle * 2.0 + 0.4) * 5.2
		+ cos(angle * 3.0 - 0.8) * 3.6
		+ sin(angle * 5.0 + 1.2) * 1.8
	)

	var d_ang := wrapf(angle - 1.38, -PI, PI)
	var harbor_indent := 0.0
	if absf(d_ang) < 0.48:
		harbor_indent = -cos((d_ang / 0.48) * (PI * 0.5)) * 9.5

	return base_ellipse + organic + harbor_indent


## Exact solid island elevation profile at world (wx, wz)
func sample_truong_sa_terrain_y(wx: float, wz: float) -> float:
	# Dredged deep navigable basin inside SW Fishing Lock x in [-285,-148], z in [-118,-42]
	if wx >= -285.0 and wx <= -148.0 and wz >= -120.0 and wz <= -42.0:
		var edge_n := smoothstep(-126.0, -114.0, wz)
		if edge_n > 0.01:
			return lerpf(0.8, -3.6, edge_n)

	var dx := wx - ISLAND_CENTER.x
	var dz := wz - ISLAND_CENTER.y
	var dist := sqrt(dx * dx + dz * dz)
	var ang := atan2(dz, dx)
	var shore_r := truong_sa_shore_radius(ang)
	var t := dist / shore_r

	if t <= 0.896:
		return ISLAND_GROUND_Y
	if t <= 0.942:
		var u := (t - 0.896) / 0.046
		return ISLAND_GROUND_Y + (1.15 - ISLAND_GROUND_Y) * u
	if t <= 1.08:
		var u := (t - 0.942) / 0.138
		var smooth := 0.5 + 0.5 * cos(u * PI)
		return smooth * 1.15
	var u_sub := minf(1.0, (t - 1.08) / 0.26)
	return -u_sub * 4.5


func get_normalized_island_t(wx: float, wz: float) -> float:
	var dx := wx - ISLAND_CENTER.x
	var dz := wz - ISLAND_CENTER.y
	var dist := sqrt(dx * dx + dz * dz)
	var shore_r := truong_sa_shore_radius(atan2(dz, dx))
	return dist / maxf(shore_r, 1.0)


func is_inside_island_plateau(wx: float, wz: float, margin_t: float = 0.0) -> bool:
	return get_normalized_island_t(wx, wz) <= (0.896 - margin_t)


func is_inside_chief_house_reserve(wx: float, wz: float, pad: float = 0.0) -> bool:
	return (
		wx >= CHIEF_HOUSE_MIN.x - pad
		and wx <= CHIEF_HOUSE_MAX.x + pad
		and wz >= CHIEF_HOUSE_MIN.y - pad
		and wz <= CHIEF_HOUSE_MAX.y + pad
	)


## Sheltering attenuation near Truong Sa seawall, SW Fishing Lock, Naval Harbor, Mainland Port & Satellite Islands (1:1 GPU)
func get_ocean_calm_factor(wx: float, wz: float) -> float:
	var dx := wx - ISLAND_CENTER.x
	var dz := wz - ISLAND_CENTER.y
	var ts_d2 := dx * dx + dz * dz
	var island_calm := 1.0
	if ts_d2 <= TRUONG_SA_CALM_MAX_R_SQ:
		var dist := sqrt(ts_d2)
		var shore_r := truong_sa_shore_radius(atan2(dz, dx))
		island_calm = smoothstep(shore_r * 1.04, shore_r * 1.62, dist)

	var lock_calm := 1.0
	var harbor_calm := 1.0
	if wx >= -311.0 and wx <= 508.0 and wz >= -144.0 and wz <= 206.0:
		if wx <= -122.0 and wz <= -16.0:
			var lock_dx := maxf(maxf(-285.0 - wx, wx - (-148.0)), 0.0)
			var lock_dz := maxf(maxf(-118.0 - wz, wz - (-42.0)), 0.0)
			var lock_dist := sqrt(lock_dx * lock_dx + lock_dz * lock_dz)
			lock_calm = lerpf(0.10, 1.0, smoothstep(0.0, 26.0, lock_dist))

		# V7.9.0: 1:1 Harbor Shelter (0.10 inside breakwaters & Relocated Outer Frigate Pier HQ-179 berth (433, 65) -> smooth 1.0 outside, safe at 14m Force-12 storms)
		var nav_calm := 1.0
		if wx >= -44.0 and wz >= -134.0:
			var nav_dx := maxf(maxf(4.0 - wx, wx - 460.0), 0.0)
			var nav_dz := maxf(maxf(-86.0 - wz, wz - 158.0), 0.0)
			nav_calm = lerpf(0.10, 1.0, smoothstep(0.0, 48.0, sqrt(nav_dx * nav_dx + nav_dz * nav_dz)))

		var civ_calm := 1.0
		if wx >= -168.0 and wx <= 46.0 and wz >= -134.0 and wz <= 54.0:
			var civ_dx := maxf(maxf(-126.0 - wx, wx - 4.0), 0.0)
			var civ_dz := maxf(maxf(-92.0 - wz, wz - 12.0), 0.0)
			civ_calm = lerpf(0.10, 1.0, smoothstep(0.0, 42.0, sqrt(civ_dx * civ_dx + civ_dz * civ_dz)))

		harbor_calm = minf(nav_calm, civ_calm)

	# Satellite islands anti-flood shelter (bounding-radius guard skips loop near Truong Sa & deep exterior!)
	var sat_calm := 1.0
	var r2_orig := wx * wx + wz * wz
	if r2_orig >= SAT_CALM_INNER_R_SQ and r2_orig <= SAT_CALM_OUTER_R_SQ:
		for i in range(SAT_ISLAND_COUNT):
			var sm := SAT_ISLAND_MASKS[i]
			if sm.z <= 0.001 or sm.w <= 0.001:
				continue
			var sdx := wx - sm.x
			var sdz := wz - sm.y
			if absf(sdx) >= sm.z * 1.68 or absf(sdz) >= sm.w * 1.68:
				continue
			var ex := sdx / sm.z
			var ez := sdz / sm.w
			var el_sq := ex * ex + ez * ez
			if el_sq < SAT_CALM_EL_SQ_LIMIT:
				sat_calm = minf(sat_calm, smoothstep(1.04, 1.68, sqrt(el_sq)))

	return island_calm * lock_calm * harbor_calm * sat_calm


const TROCHOIDAL_MAX_STEEPNESS: float = 0.72

## Evaluates exact 6-wave Gerstner sea surface height (Y) at world (x, z, time) with 1-step inverse horizontal shift.
## Pass time < 0.0 to use the live OceanPhysics continuous phase automatically (1:1 GPU parity).
func sample_wave_height(x: float, z: float, time_sec: float = -1.0) -> float:
	var h_global := GameState.wave_height
	_sync_effective_wave_params(h_global)
	var dt_offset := 0.0 if time_sec < 0.0 else (time_sec - ocean_time)
	var h_scale := h_global * get_ocean_calm_factor(x, z)
	if h_scale <= 0.0001:
		return 0.0

	var storm_gain := clampf(h_scale / 1.9, 0.20, 1.35)
	var q_compress := _compute_trochoidal_q_compress(h_scale)
	var dx := 0.0
	var dz := 0.0
	for i in range(6):
		var k := _w_k[i]
		var wdx := _w_dx[i]
		var wdz := _w_dz[i]
		var a := minf(h_scale * W_RATIO[i], W_AMP_CAP[i])
		var wa := k * a
		var q := minf((W_STEEP[i] * storm_gain) / maxf(wa, 1e-4), 2.8) * q_compress
		var f := k * (wdx * x + wdz * z) + _w_phase[i] - k * _w_c[i] * dt_offset
		var qa_cos := q * a * cos(f)
		dx += wdx * qa_cos
		dz += wdz * qa_cos

	var x_est := x - dx
	var z_est := z - dz
	var y := 0.0
	for i in range(6):
		var k2 := _w_k[i]
		var a2 := minf(h_scale * W_RATIO[i], W_AMP_CAP[i])
		var f2 := k2 * (_w_dx[i] * x_est + _w_dz[i] * z_est) + _w_phase[i] - k2 * _w_c[i] * dt_offset
		y += a2 * sin(f2)
	return y


## Convenience alias for Wave 2 Swimming & Water-Surface queries
func get_wave_height(x: float, z: float, time_sec: float = -1.0) -> float:
	return sample_wave_height(x, z, time_sec)


## Computes smooth trochoidal steepness compression ratio (identical 1:1 to both Gerstner ocean shaders).
## Guarantees sum(Q_i * k_i * A_i) <= 0.72 even at 14m Force-12 super-storm swells (zero inverted crests).
func _compute_trochoidal_q_compress(h_scale: float) -> float:
	var storm_gain := clampf(h_scale / 1.9, 0.20, 1.35)
	var sum_qka := 0.0
	for i in range(6):
		var a := minf(h_scale * W_RATIO[i], W_AMP_CAP[i])
		var wa := _w_k[i] * a
		var q_raw := minf((W_STEEP[i] * storm_gain) / maxf(wa, 1e-4), 2.8)
		sum_qka += q_raw * wa
	return (TROCHOIDAL_MAX_STEEPNESS / sum_qka) if sum_qka > TROCHOIDAL_MAX_STEEPNESS else 1.0


## Fast 3-point finite-difference Gerstner surface normal at world (wx, wz) over footprint `span` (0 heap allocations).
## Matches sample_wave_height() 1:1 including harbor/island calm gradients and inverse horizontal shift.
func sample_wave_normal(wx: float, wz: float, span: float = 3.5) -> Vector3:
	if GameState.wave_height <= 0.0001:
		return Vector3.UP
	var s := span if span > 0.05 else 3.5
	var h0 := sample_wave_height(wx, wz)
	var hx := sample_wave_height(wx + s, wz)
	var hz := sample_wave_height(wx, wz + s)
	var inv_s := 1.0 / s
	var dh_x := (h0 - hx) * inv_s
	var dh_z := (h0 - hz) * inv_s
	return Vector3(dh_x, 1.0, dh_z).normalized()


## Evaluates 6-wave Gerstner sea-surface horizontal orbital velocity + Stokes/wind drift
## and surface slopes (dy/dx, dy/dz) at world (x, z, time) with zero heap allocations.
## Returns Vector4(orb_vx, orb_vz, slope_x, slope_z).
func sample_wave_orbital_and_slope(x: float, z: float, time_sec: float = -1.0) -> Vector4:
	var h_global := GameState.wave_height
	_sync_effective_wave_params(h_global)
	var dt_offset := 0.0 if time_sec < 0.0 else (time_sec - ocean_time)
	var calm := get_ocean_calm_factor(x, z)
	var wind_drift := GameState.wind_strength * 0.65 * calm
	var orb_vx := wind_dir.x * wind_drift
	var orb_vz := wind_dir.y * wind_drift

	var h_scale := h_global * calm
	if h_scale <= 0.0001:
		return Vector4(orb_vx, orb_vz, 0.0, 0.0)

	var storm_gain := clampf(h_scale / 1.9, 0.20, 1.35)
	var q_compress := _compute_trochoidal_q_compress(h_scale)
	var slope_x := 0.0
	var slope_z := 0.0

	for i in range(6):
		var k := _w_k[i]
		var c := _w_c[i]
		var wdx := _w_dx[i]
		var wdz := _w_dz[i]
		var a := minf(h_scale * W_RATIO[i], W_AMP_CAP[i])
		var wa := k * a
		var q := minf((W_STEEP[i] * storm_gain) / maxf(wa, 1e-4), 2.8) * q_compress
		var f := k * (wdx * x + wdz * z) + _w_phase[i] - k * c * dt_offset
		var sin_f := sin(f)
		var cos_f := cos(f)

		var orb_mag := (q * wa * sin_f + wa * wa * 0.5) * c
		orb_vx += wdx * orb_mag
		orb_vz += wdz * orb_mag

		var slope_mag := wa * cos_f
		slope_x += wdx * slope_mag
		slope_z += wdz * slope_mag

	return Vector4(
		orb_vx,
		orb_vz,
		clampf(slope_x, -0.65, 0.65),
		clampf(slope_z, -0.65, 0.65)
	)


func _prepare_wave_frame_params(h_scale: float, dt_offset: float) -> void:
	if _tmp_a.size() < 6:
		_tmp_a.resize(6)
		_tmp_qa.resize(6)
		_tmp_kx.resize(6)
		_tmp_kz.resize(6)
		_tmp_ph.resize(6)
	var storm_gain := clampf(h_scale / 1.9, 0.20, 1.35)
	var sum_qka := 0.0
	for i in range(6):
		var k := _w_k[i]
		var a := minf(h_scale * W_RATIO[i], W_AMP_CAP[i])
		var wa := k * a
		var q_raw := minf((W_STEEP[i] * storm_gain) / maxf(wa, 1e-4), 2.8)
		sum_qka += q_raw * wa
		_tmp_a[i] = a
		_tmp_qa[i] = q_raw * a
		_tmp_kx[i] = k * _w_dx[i]
		_tmp_kz[i] = k * _w_dz[i]
		_tmp_ph[i] = _w_phase[i] - k * _w_c[i] * dt_offset
	if sum_qka > TROCHOIDAL_MAX_STEEPNESS:
		var q_compress := TROCHOIDAL_MAX_STEEPNESS / sum_qka
		for i in range(6):
			_tmp_qa[i] *= q_compress


func _sample_wave_height_fast(x: float, z: float) -> float:
	var dx := 0.0
	var dz := 0.0
	for i in range(6):
		var f := _tmp_kx[i] * x + _tmp_kz[i] * z + _tmp_ph[i]
		var qa_cos := _tmp_qa[i] * cos(f)
		dx += _w_dx[i] * qa_cos
		dz += _w_dz[i] * qa_cos

	var x_est := x - dx
	var z_est := z - dz
	var y := 0.0
	for i in range(6):
		var f2 := _tmp_kx[i] * x_est + _tmp_kz[i] * z_est + _tmp_ph[i]
		y += _tmp_a[i] * sin(f2)
	return y


## 4-point vessel buoyancy sampler with separate Bow & Stern calm factors (smooth harbor breakwater entry/exit!)
## Evaluates Bow, Stern, Port, Starboard via _sample_wave_height_fast() with 0 heap allocations.
## Returns Vector4(avg_y, pitch_rad, roll_rad, max_bow_wave_y).
## Right-handed Godot coords (-Z bow, +X stbd): rotation.z > 0 lifts +X (stbd), so roll_rad = atan2(stbd_y - port_y, beam).
func sample_vessel_buoyancy_4pt(
	center_xz: Vector2,
	fwd_xz: Vector2,
	right_xz: Vector2,
	half_len: float,
	half_beam: float,
	time_sec: float = -1.0
) -> Vector4:
	var h_global := GameState.wave_height
	_sync_effective_wave_params(h_global)
	var dt_offset := 0.0 if time_sec < 0.0 else (time_sec - ocean_time)
	var fx := fwd_xz.x * half_len
	var fz := fwd_xz.y * half_len
	var rx := right_xz.x * half_beam
	var rz := right_xz.y * half_beam
	var bow_x := center_xz.x + fx
	var bow_z := center_xz.y + fz
	var stern_x := center_xz.x - fx
	var stern_z := center_xz.y - fz

	var calm_bow := get_ocean_calm_factor(bow_x, bow_z)
	var calm_stern := get_ocean_calm_factor(stern_x, stern_z)
	var calm_mid := (calm_bow + calm_stern) * 0.5
	var h_max := h_global * maxf(calm_bow, calm_stern)
	if h_max <= 0.0001:
		return Vector4.ZERO

	var bow_y := 0.0
	var stern_y := 0.0
	var port_y := 0.0
	var stbd_y := 0.0
	if absf(calm_bow - calm_stern) < 0.01:
		_prepare_wave_frame_params(h_global * calm_mid, dt_offset)
		bow_y = _sample_wave_height_fast(bow_x, bow_z)
		stern_y = _sample_wave_height_fast(stern_x, stern_z)
		port_y = _sample_wave_height_fast(center_xz.x - rx, center_xz.y - rz)
		stbd_y = _sample_wave_height_fast(center_xz.x + rx, center_xz.y + rz)
	else:
		var h_bow := h_global * calm_bow
		if h_bow > 0.0001:
			_prepare_wave_frame_params(h_bow, dt_offset)
			bow_y = _sample_wave_height_fast(bow_x, bow_z)
		var h_stern := h_global * calm_stern
		if h_stern > 0.0001:
			_prepare_wave_frame_params(h_stern, dt_offset)
			stern_y = _sample_wave_height_fast(stern_x, stern_z)
		var h_mid := h_global * calm_mid
		if h_mid > 0.0001:
			_prepare_wave_frame_params(h_mid, dt_offset)
			port_y = _sample_wave_height_fast(center_xz.x - rx, center_xz.y - rz)
			stbd_y = _sample_wave_height_fast(center_xz.x + rx, center_xz.y + rz)

	var avg_y := (bow_y + stern_y + port_y + stbd_y) * 0.25
	var pitch_rad := atan2(bow_y - stern_y, maxf(half_len * 2.0, 0.5))
	var roll_rad := atan2(stbd_y - port_y, maxf(half_beam * 2.0, 0.5))
	return Vector4(avg_y, pitch_rad, roll_rad, bow_y)


## Zero-alloc 4-point wave orbital force, slope, yaw broaching torque & bow wave encounter sampler.
## Samples true Bow, Stern, Port & Starboard stations using half_beam and individual harbor calm factors.
## Reuses pre-allocated `_wave_force_scratch` Dictionary (callers must read fields before next call).
func sample_vessel_wave_forces_4pt(
	center_xz: Vector2,
	fwd_xz: Vector2,
	right_xz: Vector2,
	half_len: float,
	half_beam: float,
	time_sec: float = -1.0
) -> Dictionary:
	var arm_len := maxf(half_len * 0.72, 1.0)
	var arm_beam := maxf(half_beam * 0.85, 1.2)
	var bow_xz := center_xz + fwd_xz * arm_len
	var stern_xz := center_xz - fwd_xz * arm_len
	var stbd_xz := center_xz + right_xz * arm_beam
	var port_xz := center_xz - right_xz * arm_beam

	var calm_bow := get_ocean_calm_factor(bow_xz.x, bow_xz.y)
	var calm_stern := get_ocean_calm_factor(stern_xz.x, stern_xz.y)
	var calm_stbd := get_ocean_calm_factor(stbd_xz.x, stbd_xz.y)
	var calm_port := get_ocean_calm_factor(port_xz.x, port_xz.y)

	var bow_os := sample_wave_orbital_and_slope(bow_xz.x, bow_xz.y, time_sec)
	var stern_os := sample_wave_orbital_and_slope(stern_xz.x, stern_xz.y, time_sec)
	var stbd_os := sample_wave_orbital_and_slope(stbd_xz.x, stbd_xz.y, time_sec)
	var port_os := sample_wave_orbital_and_slope(port_xz.x, port_xz.y, time_sec)

	var avg_orb_vx := (bow_os.x + stern_os.x + stbd_os.x + port_os.x) * 0.25
	var avg_orb_vz := (bow_os.y + stern_os.y + stbd_os.y + port_os.y) * 0.25
	var avg_slope_x := (bow_os.z + stern_os.z + stbd_os.z + port_os.z) * 0.25
	var avg_slope_z := (bow_os.w + stern_os.w + stbd_os.w + port_os.w) * 0.25

	var lat_force_bow := (
		(bow_os.x * right_xz.x + bow_os.y * right_xz.y) * 0.55
		- (bow_os.z * right_xz.x + bow_os.w * right_xz.y) * 1.80
	) * calm_bow
	var lat_force_stern := (
		(stern_os.x * right_xz.x + stern_os.y * right_xz.y) * 0.55
		- (stern_os.z * right_xz.x + stern_os.w * right_xz.y) * 1.80
	) * calm_stern
	var fwd_force_stbd := (
		(stbd_os.x * fwd_xz.x + stbd_os.y * fwd_xz.y) * 0.55
		- (stbd_os.z * fwd_xz.x + stbd_os.w * fwd_xz.y) * 1.80
	) * calm_stbd
	var fwd_force_port := (
		(port_os.x * fwd_xz.x + port_os.y * fwd_xz.y) * 0.55
		- (port_os.z * fwd_xz.x + port_os.w * fwd_xz.y) * 1.80
	) * calm_port
	var beam_lever := clampf(arm_beam / maxf(arm_len, 1.0), 0.12, 0.65)
	var yaw_broach_torque := clampf(
		(lat_force_bow - lat_force_stern) * 0.5 + (fwd_force_port - fwd_force_stbd) * 0.35 * beam_lever,
		-1.6,
		1.6
	)
	var roll_slope := clampf(
		((stbd_os.z + port_os.z) * right_xz.x + (stbd_os.w + port_os.w) * right_xz.y) * 0.5,
		-0.65,
		0.65
	)

	var head_sea := clampf(fwd_xz.dot(-wind_dir) * 0.5 + 0.5, 0.0, 1.0)
	var bow_wave_y := sample_wave_height(bow_xz.x, bow_xz.y, time_sec)
	var bow_crest := clampf(maxf(bow_wave_y, 0.0) / maxf(GameState.wave_height * 0.85, 0.65), 0.0, 1.0)
	var sea_factor := clampf(GameState.wave_height / 2.2, 0.15, 1.25)
	var bow_encounter := clampf(
		head_sea * (0.45 + 0.55 * bow_crest) * clampf(0.35 + sea_factor * 0.65, 0.0, 1.2) * clampf(calm_bow, 0.0, 1.0),
		0.0,
		1.0
	)

	_wave_force_scratch["orb_vx"] = avg_orb_vx
	_wave_force_scratch["orb_vz"] = avg_orb_vz
	_wave_force_scratch["slope_x"] = avg_slope_x
	_wave_force_scratch["slope_z"] = avg_slope_z
	_wave_force_scratch["yaw_broach_torque"] = yaw_broach_torque
	_wave_force_scratch["bow_encounter"] = bow_encounter
	_wave_force_scratch["roll_slope"] = roll_slope
	return _wave_force_scratch


# ==============================================================================
# V7.0.0 — ZERO-ALLOC ANALYTICAL ARCHIPELAGO BATHYMETRY & UNDER-KEEL CLEARANCE
# ==============================================================================
## Continuous, deterministic seabed depth in positive meters below mean sea level (Y = 0), zero heap allocations.
## Models Truong Sa Lon nearshore shelf, dredged Naval/Civilian harbors & Fishing Lock,
## 8-slot Satellite Island atolls, Shallow Coral Reef (-1275, -1515), DK1/15 continental shoal (1555, 1315),
## Offshore Oil & Gas continental shelf (220, 2620)-(550, 2710),
## Abyssal Ancient Shipwreck Trench (2260, -2500), and deep South China Sea abyssal plain (420..1250m).
func sample_seabed_depth(wx: float, wz: float) -> float:
	var ts_dx := wx - ISLAND_CENTER.x
	var ts_dz := wz - ISLAND_CENTER.y
	var ts_d2 := ts_dx * ts_dx + ts_dz * ts_dz
	var ts_dist := sqrt(ts_d2)

	# Low-frequency deterministic trigonometric seabed undulation (zero allocations)
	var undul := sin(wx * 0.0021 + wz * 0.0017) * 0.55 + cos(wx * 0.0011 - wz * 0.0027) * 0.45
	var micro_u := sin(wx * 0.0072 - wz * 0.0058)

	# 1. Base radial Truong Sa Lon nearshore (1.5..8.0m) -> continental shelf (30..160m) -> deep South China Sea (420..1250m)
	var depth: float
	var water_mask: float
	if ts_d2 > TRUONG_SA_SHELF_MAX_R_SQ:
		# Beyond 2000m from Truong Sa Lon: t_ts > 6.20 at every angle -> exact closed-form shelf sum = 160.0m!
		var d_deep_sea := 920.0 * smoothstep(1850.0, 4400.0, ts_dist)
		var undul_scale := 18.0 + 135.0 * smoothstep(2200.0, 4400.0, ts_dist)
		depth = 160.0 + d_deep_sea + undul * undul_scale
		water_mask = 1.0
	else:
		var ts_shore := truong_sa_shore_radius(atan2(ts_dz, ts_dx))
		var t_ts := ts_dist / maxf(ts_shore, 1.0)
		var d_shore := lerpf(0.0, 1.5, smoothstep(0.94, 1.04, t_ts))
		var d_near := 6.5 * smoothstep(1.04, 1.35, t_ts)
		var d_inner_shelf := 42.0 * smoothstep(1.35, 2.75, t_ts)
		var d_outer_shelf := 110.0 * smoothstep(2.75, 6.20, t_ts)
		var d_deep_sea := 920.0 * smoothstep(1850.0, 4400.0, ts_dist)
		var undul_scale := lerpf(0.35, 18.0, smoothstep(1.2, 4.0, t_ts)) + 135.0 * smoothstep(2200.0, 4400.0, ts_dist)
		depth = d_shore + d_near + d_inner_shelf + d_outer_shelf + d_deep_sea + undul * undul_scale * smoothstep(1.02, 1.20, t_ts)
		water_mask = smoothstep(1.01, 1.09, t_ts)

	# 2 & 3. Dredged Naval Harbor, Frigate Basin, Fairway & SW Fishing Lock (guarded by combined harbor AABB)
	if wx >= -309.0 and wx <= 625.0 and wz >= -172.0 and wz <= 385.0:
		if wx >= -202.0 and wx <= 542.0 and wz <= 252.0:
			var hb_dx := maxf(maxf(-130.0 - wx, wx - 470.0), 0.0)
			var hb_dz := maxf(maxf(-100.0 - wz, wz - 180.0), 0.0)
			var hb_mask := (1.0 - smoothstep(0.0, 72.0, sqrt(hb_dx * hb_dx + hb_dz * hb_dz))) * water_mask
			if hb_mask > 0.001:
				var frigate_basin := smoothstep(395.0, 424.0, wx) * smoothstep(-45.0, -10.0, wz)
				var dredge_depth := 12.6 + smoothstep(-95.0, 155.0, wz) * 2.8 + frigate_basin * 3.0 + micro_u * 0.30
				depth = lerpf(depth, dredge_depth, hb_mask)

		if wx >= -155.0 and wz >= -165.0:
			var app_dx := maxf(maxf(-60.0 - wx, wx - 530.0), 0.0)
			var app_dz := maxf(maxf(-70.0 - wz, wz - 290.0), 0.0)
			var app_mask := (1.0 - smoothstep(0.0, 95.0, sqrt(app_dx * app_dx + app_dz * app_dz))) * water_mask
			if app_mask > 0.001:
				var min_fairway := 14.2 + smoothstep(395.0, 424.0, wx) * 1.4
				depth = maxf(depth, lerpf(depth, min_fairway, app_mask))

		if wx <= -124.0 and wz >= -142.0 and wz <= -18.0:
			var lk_dx := maxf(maxf(-285.0 - wx, wx - (-148.0)), 0.0)
			var lk_dz := maxf(maxf(-120.0 - wz, wz - (-42.0)), 0.0)
			var lk_d2 := lk_dx * lk_dx + lk_dz * lk_dz
			if lk_d2 < 576.0:
				var lk_mask := 1.0 - smoothstep(0.0, 22.0, sqrt(lk_d2))
				# Align SW Fishing Lock dredged seabed depth strictly to 3.6m matching sample_truong_sa_terrain_y()
				var lock_depth := 3.6
				depth = lerpf(depth, lock_depth, lk_mask)

	# 4..7. Offshore Satellite Islands, Coral Reef, DK1/15 & Abyssal Trench (all strictly beyond R >= 840m from origin!)
	var r2_orig := wx * wx + wz * wz
	if r2_orig >= SAT_BATHY_INNER_R_SQ:
		# 4. Satellite Island Atoll Shelves (6 active islands + 2 reserved)
		var sat_island_protect := 0.0
		for i in range(SAT_ISLAND_COUNT):
			var sm := SAT_ISLAND_MASKS[i]
			if sm.z <= 0.001 or sm.w <= 0.001:
				continue
			var sdx := wx - sm.x
			var sdz := wz - sm.y
			if absf(sdx) >= sm.z * 6.2 or absf(sdz) >= sm.w * 6.2:
				continue
			var ex := sdx / sm.z
			var ez := sdz / sm.w
			var el_sq := ex * ex + ez * ez
			if el_sq < SAT_BATHY_EL_SQ_LIMIT:
				var el := sqrt(el_sq)
				# Protect island cores & nearshore reefs from neighboring deep trenches (e.g. Abyssal Wreck west of Dao Da Lon)
				sat_island_protect = maxf(sat_island_protect, 1.0 - smoothstep(1.35, 2.50, el))
				var sat_d: float
				if i == 4:
					# Dao Da Tay (-2950, 1450): extra gentle turquoise coral lagoon shelf (2.0..5.0m out to el ~ 1.38)
					sat_d = (
						lerpf(0.0, 2.0, smoothstep(0.90, 1.04, el))
						+ 3.0 * smoothstep(1.04, 1.38, el)
						+ 88.0 * smoothstep(1.38, 3.40, el)
						+ micro_u * 0.25 * smoothstep(1.00, 1.35, el)
					)
				else:
					sat_d = (
						lerpf(0.0, 1.6, smoothstep(0.90, 1.04, el))
						+ 6.4 * smoothstep(1.04, 1.35, el)
						+ 88.0 * smoothstep(1.35, 3.20, el)
						+ micro_u * 0.35 * smoothstep(1.02, 1.30, el)
					)
				var sat_w := 1.0 - smoothstep(2.4, 6.0, el)
				depth = lerpf(depth, minf(depth, sat_d), sat_w)

		# 5. Shallow Coral Reef at (-1275.0, -1515.0): smooth shoal rising to 4.5m depth
		var cr_dx := wx + 1275.0
		var cr_dz := wz + 1515.0
		var cr_d2 := cr_dx * cr_dx + cr_dz * cr_dz
		if cr_d2 < 176400.0:
			var cr_dist := sqrt(cr_d2)
			var cr_w := 1.0 - smoothstep(75.0, 400.0, cr_dist)
			var reef_d := 4.5 + smoothstep(35.0, 210.0, cr_dist) * 14.0 + micro_u * 0.20 * smoothstep(20.0, 80.0, cr_dist)
			depth = lerpf(depth, minf(depth, reef_d), cr_w)

		# 6. DK1/15 Platform at (1555.0, 1315.0): continental shelf reef shoal around 22..38m
		var dk_dx := wx - 1555.0
		var dk_dz := wz - 1315.0
		var dk_d2 := dk_dx * dk_dx + dk_dz * dk_dz
		if dk_d2 < 270400.0:
			var dk_dist := sqrt(dk_d2)
			var dk_w := 1.0 - smoothstep(90.0, 490.0, dk_dist)
			var dk_d := 24.0 + smoothstep(0.0, 220.0, dk_dist) * 13.0 + undul * 1.5
			depth = lerpf(depth, minf(depth, dk_d), dk_w)

		# 7. Abyssal Ancient Shipwreck Trench at (2260.0, -2500.0): deep canyon plunging to 246..250m (safe Kilo 636 dive to -182m wreck)
		var tr_dx := wx - 2260.0
		var tr_dz := wz + 2500.0
		var tr_d2 := tr_dx * tr_dx + tr_dz * tr_dz
		if tr_d2 < 518400.0:
			var tr_dist := sqrt(tr_d2)
			var tr_w := (1.0 - smoothstep(140.0, 680.0, tr_dist)) * (1.0 - sat_island_protect)
			if tr_w > 0.001:
				var trench_d := 248.0 - smoothstep(60.0, 240.0, tr_dist) * 46.0 + undul * 2.0
				depth = lerpf(depth, trench_d, tr_w)

	# 8. Offshore Oil & Gas Continental Shelf: Dai Hung-TS (220, 2620) & FSO Truong Sa-01 (550, 2710) (~62..78m depth)
	if wx > -440.0 and wx < 1210.0 and wz > 1960.0 and wz < 3370.0:
		var og_ab_x := FSO_CENTER.x - OIL_RIG_CENTER.x
		var og_ab_z := FSO_CENTER.y - OIL_RIG_CENTER.y
		var og_ab_len_sq := og_ab_x * og_ab_x + og_ab_z * og_ab_z
		var og_t := clampf(((wx - OIL_RIG_CENTER.x) * og_ab_x + (wz - OIL_RIG_CENTER.y) * og_ab_z) / maxf(og_ab_len_sq, 1.0), 0.0, 1.0)
		var og_dx := wx - (OIL_RIG_CENTER.x + og_ab_x * og_t)
		var og_dz := wz - (OIL_RIG_CENTER.y + og_ab_z * og_t)
		var og_dist_sq := og_dx * og_dx + og_dz * og_dz
		if og_dist_sq < 409600.0:
			var og_dist := sqrt(og_dist_sq)
			var og_w := 1.0 - smoothstep(140.0, 620.0, og_dist)
			var og_d := lerpf(64.0, 72.0, og_t) + smoothstep(0.0, 240.0, og_dist) * 8.0 + undul * 2.0
			depth = lerpf(depth, minf(depth, og_d), og_w)

	return clampf(depth, 0.0, 1250.0)


## Zero-alloc Under-Keel Clearance (UKC) in meters: seabed depth + live wave surface height - vessel draft.
func sample_under_keel_clearance(wx: float, wz: float, draft_m: float, time_sec: float = -1.0) -> float:
	return maxf(0.0, sample_seabed_depth(wx, wz) + sample_wave_height(wx, wz, time_sec) - draft_m)


# ==============================================================================
# V7.1.0 WAVE 2 — SHARED SAFE MARINE GPS ROUTER (CSB 8002, KILO 636, CQ-01, RHIB)
# Avoids Truong Sa Island, Naval Piers/SE Breakwater, 6 Offshore Islands & DK1/15
# ==============================================================================
const MARINE_RING_LARGE: Array[Vector2] = [
	Vector2(-455.0, -220.0), # 0: W
	Vector2(-385.0, -485.0), # 1: NW
	Vector2(   0.0, -535.0), # 2: N
	Vector2( 445.0, -475.0), # 3: NE
	Vector2( 550.0, -165.0), # 4: E (clears relocated pier X=420, HQ-179 berth X=433 & RTH hold X=472!)
	Vector2( 550.0,  245.0), # 5: SE
	Vector2( 160.0,  265.0), # 6: S
	Vector2(-380.0,  125.0), # 7: SW
]

const MARINE_RING_SMALL: Array[Vector2] = [
	Vector2(-415.0, -220.0), # 0: W
	Vector2(-355.0, -455.0), # 1: NW
	Vector2(   0.0, -495.0), # 2: N
	Vector2( 415.0, -445.0), # 3: NE
	Vector2( 505.0, -165.0), # 4: E
	Vector2( 505.0,  225.0), # 5: SE
	Vector2( 150.0,  220.0), # 6: S
	Vector2(-350.0,  105.0), # 7: SW
]


func _is_point_in_truong_sa_complex(p: Vector2, is_small_boat: bool) -> bool:
	var min_t := 1.21 if is_small_boat else 1.36
	if get_normalized_island_t(p.x, p.y) < min_t:
		return true
	var pad := 16.0 if is_small_boat else 36.0
	var east_pad := 16.0 if is_small_boat else 22.0
	# Actual east edge of HQ-179 Outer Pier is X=420.0; keep 424.0 + 22.0 = 446.0 so berth corridor & staging (496, 65) have clear LOS
	var port_max_x := 424.0
	# Main Naval Port, Finger Piers 2 & 3, Zone B, Floating Drydock, SE Breakwater, Trestle & Relocated Outer Frigate Pier
	if p.x >= (4.0 - pad) and p.x <= (port_max_x + east_pad) and p.y >= (-16.0 - pad) and p.y <= (154.0 + pad):
		return true
	# South Naval Causeway & Mainland Port & SW Fishing Lock
	if p.x >= (-296.0 - pad) and p.x <= (24.0 + pad) and p.y >= (-142.0 - pad) and p.y <= (-16.0 + pad):
		return true
	return false


func _segment_hits_truong_sa_complex(a: Vector2, b: Vector2, is_small_boat: bool) -> bool:
	var d := a.distance_to(b)
	if d < 1.0:
		return false
	var steps := clampi(int(ceilf(d / 18.0)), 2, 160)
	for i in range(1, steps):
		var t := float(i) / float(steps)
		if _is_point_in_truong_sa_complex(a.lerp(b, t), is_small_boat):
			return true
	return false


func _is_inside_fishing_lock_basin(p: Vector2) -> bool:
	return p.x >= -278.0 and p.x <= -155.0 and p.y >= -115.5 and p.y <= -49.0


func _push_out_rect_xz(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1:
		var d_left := p.x - x0
		var d_right := x1 - p.x
		var d_north := p.y - z0
		var d_south := z1 - p.y
		var m := minf(minf(d_left, d_right), minf(d_north, d_south))
		if m == d_left:
			return Vector2(x0, p.y)
		elif m == d_right:
			return Vector2(x1, p.y)
		elif m == d_north:
			return Vector2(p.x, z0)
		else:
			return Vector2(p.x, z1)
	return p


const OFFSHORE_OBSTACLES_RHIB: Array[Vector4] = [
	Vector4(-720.0,  -1650.0,  92.0 * 1.07,  62.0 * 1.07), # Song Tu Tay t_min = 1.07
	Vector4(1320.0,    340.0,  78.0 * 1.07,  50.0 * 1.07), # Sinh Ton t_min = 1.07
	Vector4(-1350.0,  -280.0,  86.0 * 1.07,  56.0 * 1.07), # Nam Yet t_min = 1.07
	Vector4(2850.0,  -2450.0, 185.0 * 0.98, 135.0 * 0.98), # Dao Da Lon dry core (SW cove approach_xz clear)
	Vector4(-2950.0,  1450.0, 115.0 * 0.98,  82.0 * 0.98), # Dao Da Tay dry core (South jetty approach_xz clear)
	Vector4(3250.0,   2150.0,  98.0 * 0.98,  72.0 * 0.98), # Dao An Bang dry core (North beach approach_xz clear)
	Vector4(1555.0,   1315.0,  19.5,         19.5),        # DK1/15 Block A R = 19.5m (West boat landing!)
	Vector4(1555.0,   1285.0,  13.5,         13.5),        # DK1/15 Block B pilings
	Vector4(220.0,    2620.0,  24.0,         24.0),        # Oil Rig Dai Hung-TS West fender 20.8m + 3.2m clear berth
	Vector4(475.0,    2690.0,  14.0,         14.0),        # FSO SPM CALM Buoy R = 14.0m
	Vector4(550.0,    2710.0,  58.0,         58.0),        # FSO Truong Sa-01 R = 58.0m
]

const OFFSHORE_OBSTACLES_SMALL: Array[Vector4] = [
	Vector4(-720.0,  -1650.0, 124.0,  94.0), # Song Tu Tay + 32m
	Vector4(1320.0,    340.0, 110.0,  82.0), # Sinh Ton + 32m
	Vector4(-1350.0,  -280.0, 118.0,  88.0), # Nam Yet + 32m
	Vector4(2850.0,  -2450.0, 217.0, 167.0), # Dao Da Lon + 32m
	Vector4(-2950.0,  1450.0, 147.0, 114.0), # Dao Da Tay + 32m
	Vector4(3250.0,   2150.0, 130.0, 104.0), # Dao An Bang + 32m
	Vector4(1555.0,   1305.0,  42.0,  48.0), # DK1/15 Block A+B + ~32m
	Vector4(220.0,    2620.0,  30.0,  30.0), # Oil Rig Dai Hung-TS R = 30.0m (clamped 34m -> dLand=17.2m < 26m)
	Vector4(542.0,    2708.0,  88.0,  70.0), # Combined FSO Truong Sa-01 + SPM CALM Buoy envelope (zero overlap/hawser trap)
]

const OFFSHORE_OBSTACLES_LARGE: Array[Vector4] = [
	Vector4(-720.0,  -1650.0, 152.0, 122.0), # Song Tu Tay + 60m
	Vector4(1320.0,    340.0, 138.0, 110.0), # Sinh Ton + 60m
	Vector4(-1350.0,  -280.0, 146.0, 116.0), # Nam Yet + 60m
	Vector4(2850.0,  -2450.0, 245.0, 195.0), # Dao Da Lon + 60m
	Vector4(-2950.0,  1450.0, 175.0, 142.0), # Dao Da Tay + 60m
	Vector4(3250.0,   2150.0, 158.0, 132.0), # Dao An Bang + 60m
	Vector4(1555.0,   1305.0,  72.0,  78.0), # DK1/15 Block A+B + ~62m
	Vector4(220.0,    2620.0,  54.0,  54.0), # Oil Rig Dai Hung-TS R = 54.0m (clamped 58m -> West X=162, dLand=41.2m)
	Vector4(544.0,    2708.0, 104.0,  86.0), # Combined FSO Truong Sa-01 + SPM CALM Buoy envelope (zero overlap/hawser trap)
]

const LOCK_EXIT_WPS: Array[Vector2] = [
	Vector2(-248.0, -78.0),
	Vector2(-285.0, -78.0),
	Vector2(-322.0, -78.0),
]


func _get_offshore_obstacles(is_small_boat: bool, is_shallow_rhib: bool = false) -> Array[Vector4]:
	# Each entry: Vector4(center_x, center_z, rx, rz) — zero-allocation const tables!
	if is_shallow_rhib:
		return OFFSHORE_OBSTACLES_RHIB
	if is_small_boat:
		return OFFSHORE_OBSTACLES_SMALL
	return OFFSHORE_OBSTACLES_LARGE


## Clamps any user GPS pin (even inside Truong Sa Island, piers, satellite islands or DK1/15)
## to safe navigable offshore water (48-65m offshore for large ships, 26-35m for CQ-01,
## or shallow-draft RHIB beach/pier/DK1-landing limits when is_shallow_rhib == true).
func clamp_marine_destination(raw_target_xz: Vector2, is_small_boat: bool = false, is_shallow_rhib: bool = false) -> Vector2:
	var p := raw_target_xz
	var max_r := 5200.0 if (is_small_boat or is_shallow_rhib) else 6800.0
	var r_len := p.length()
	if r_len > max_r and r_len > 0.001:
		p = p * (max_r / r_len)

	if is_shallow_rhib:
		for _pass in range(2):
			# 1. Truong Sa Lon shallow sandy beach shelf (t_min = 1.095 -> depth ~= -0.26m; preserve dredged SW Fishing Lock!)
			if not _is_inside_fishing_lock_basin(p):
				var t_isl := get_normalized_island_t(p.x, p.y)
				if t_isl < 1.095:
					var rel := p - ISLAND_CENTER
					if rel.length_squared() < 1.0:
						rel = Vector2(0.0, 1.0)
					var ang := atan2(rel.y, rel.x)
					var safe_r := truong_sa_shore_radius(ang) * 1.0955
					p = ISLAND_CENTER + rel.normalized() * safe_r

			# 2. Tight pier & breakwater footprints (2.4m RHIB clearance -> allows docking alongside all piers & inside Fishing Lock!)
			p = _push_out_rect_xz(p, 7.6, 252.4, -14.8, 8.4)          # Main Naval Pier + CQ step + Extended Spine
			p = _push_out_rect_xz(p, 139.6, 160.4, 6.0, 102.5)        # Finger Pier 2 (Molniya 377 removed in v11.0.0)
			p = _push_out_rect_xz(p, 207.6, 228.5, 6.0, 110.5)        # Finger Pier 3 (Molniya 378 removed; CSB 8005 dynamic footprint)
			p = _push_out_rect_xz(p, 247.6, 356.5, -16.5, 16.5)       # Zone B Technical Apron
			p = _push_out_rect_xz(p, 289.5, 316.5, 14.0, 98.5)        # Floating Drydock
			p = _push_out_rect_xz(p, 343.5, 364.5, -16.5, 126.5)      # SE Breakwater
			p = _push_out_rect_xz(p, 319.5, 364.5, 107.5, 126.5)      # SE Breakwater South Spur
			p = _push_out_rect_xz(p, 351.6, 404.4, -12.4, 6.4)        # Flagship Approach Trestle [354..402, -10..4]
			p = _push_out_rect_xz(p, 399.6, 422.4, -12.4, 152.4)      # Relocated Outer Deepwater Frigate Pier (HQ-179) [402..420, -10..150]
			p = _push_out_rect_xz(p, 3.5, 24.5, -110.5, -7.5)         # South Naval Causeway
			p = _push_out_rect_xz(p, -112.4, -14.5, -50.4, -29.6)     # Mainland Passenger Port Quay
			p = _push_out_rect_xz(p, -19.3, -7.1, -38.9, -22.6)       # East Express Floating Pier [-16.9..-9.5, -36.5..-25.0]
			p = _push_out_rect_xz(p, -76.4, -35.6, -58.4, -47.0)      # Mainland Terminal North Apron
			p = _push_out_rect_xz(p, -31.4, -16.6, -110.4, -46.0)     # West Port Causeway
			# SW Fishing Lock breakwaters & quays (26m West mouth x=-285, z in [-88.5..-67.5] stays open!)
			p = _push_out_rect_xz(p, -281.5, -242.5, -141.5, -124.5)  # LockArmNW_Horiz
			p = _push_out_rect_xz(p, -293.5, -276.5, -141.5, -88.5)   # LockArmNW_Vert
			p = _push_out_rect_xz(p, -293.5, -276.5, -67.5, -45.5)    # LockArmSW_Vert
			p = _push_out_rect_xz(p, -293.5, -139.5, -50.5, -33.5)    # LockArmSouth
			p = _push_out_rect_xz(p, -156.5, -139.5, -120.5, -45.5)   # LockArmEast
			p = _push_out_rect_xz(p, -247.5, -145.5, -140.5, -115.5)  # Main Fishing Quay
			p = _push_out_rect_xz(p, -214.8, -205.2, -118.0, -72.5)   # Fishing Jetty Spur

			# 3. 6 Offshore Islands (shallow beach/pier/cove clearance) & DK1/15 (R = 19.5m West boat landing!)
			for obs: Vector4 in OFFSHORE_OBSTACLES_RHIB:
				var oc := Vector2(obs.x, obs.y)
				var orx: float = obs.z
				var orz: float = obs.w
				var d := p - oc
				var en := Vector2(d.x / orx, d.y / orz)
				var el := en.length()
				if el < 1.0:
					var dir_n: Vector2
					if el < 0.001:
						if orx < 25.0 and oc.x > 1400.0 and oc.y > 1000.0:
							dir_n = Vector2(-1.0, 0.0) # DK1/15 West landing
						elif oc.distance_squared_to(OIL_RIG_CENTER) < 16.0:
							dir_n = Vector2(-1.0, 0.0) # Dai Hung-TS West boat landing
						elif oc.x > 3000.0 and oc.y > 1800.0:
							dir_n = Vector2(0.0, -1.0) # Dao An Bang North beach
						elif oc.x > 2500.0 and oc.y < -2000.0:
							dir_n = Vector2(-0.745, 0.667) # Dao Da Lon SW cove
						else:
							dir_n = Vector2(0.0, 1.0) # South pier/jetty
					else:
						dir_n = en / el
					p = oc + Vector2(dir_n.x * (orx + 0.10), dir_n.y * (orz + 0.10))

			# 4. Keep clear of solid Satellite Island South Concrete Piers while allowing alongside berthing (x_local = +-7.8)
			p = _push_out_rect_xz(p, -726.8, -713.2, -1604.5, -1577.2) # Song Tu Tay South Pier
			p = _push_out_rect_xz(p, 1313.2, 1326.8, 376.5, 404.2)     # Sinh Ton South Pier
			p = _push_out_rect_xz(p, -1356.8, -1343.2, -239.0, -211.5) # Nam Yet South Pier
		return p

	# V7.9.0: Preserve navigable North-of-Pier CQ Cove targets for small boats (and gate large vessels cleanly to East Gate (510, -52)!)
	if p.x >= 18.0 and p.x <= 402.0 and p.y >= -95.0 and p.y <= -12.0:
		if is_small_boat:
			return Vector2(clampf(p.x, 82.0, 402.0), clampf(p.y, -72.0, -24.0))
		return Vector2(510.0, -52.0)

	var min_t := 1.26 if is_small_boat else 1.42
	var pad := 28.0 if is_small_boat else 54.0

	for _pass in range(2):
		# 1. Push out of Truong Sa Island & shallow reef shelf
		var t_isl := get_normalized_island_t(p.x, p.y)
		if t_isl < min_t:
			var rel := p - ISLAND_CENTER
			if rel.length_squared() < 1.0:
				rel = Vector2(0.0, 1.0)
			var ang := atan2(rel.y, rel.x)
			var safe_r := truong_sa_shore_radius(ang) * (min_t + 0.02)
			p = ISLAND_CENTER + rel.normalized() * safe_r

		# 2. Push out of Naval Port / Finger Piers / Zone B / SE Breakwater / Trestle / Relocated Outer Frigate Pier (X=420)
		var port_max_x := 424.0
		var px0 := 4.0 - pad
		var px1 := port_max_x + pad
		var pz0 := -16.0 - pad
		var pz1 := 154.0 + pad
		if p.x > px0 and p.x < px1 and p.y > pz0 and p.y < pz1:
			# Choose closest seaward exit (South or East; allow North only for CQ-01 if clearly north of pier)
			var d_s := pz1 - p.y
			var d_e := px1 - p.x
			var d_w := p.x - px0
			if is_small_boat and p.y < -18.0:
				p.y = minf(p.y, -48.0)
			elif d_s <= d_e and d_s <= d_w:
				p.y = pz1 + 6.0
			elif d_e <= d_w:
				p.x = px1 + 6.0
			else:
				p.x = px0 - 6.0

		# 3. Push out of Mainland Port & SW Fishing Lock
		var fx0 := -296.0 - pad
		var fx1 := 24.0 + pad
		var fz0 := -142.0 - pad
		var fz1 := -16.0 + pad
		if p.x > fx0 and p.x < fx1 and p.y > fz0 and p.y < fz1:
			var dw := p.x - fx0
			var ds := fz1 - p.y
			if ds <= dw:
				p.y = fz1 + 8.0
			else:
				p.x = fx0 - 8.0

		# 4. Push out of 6 Offshore Islands & DK1/15
		for obs: Vector4 in _get_offshore_obstacles(is_small_boat, false):
			var oc := Vector2(obs.x, obs.y)
			var orx: float = obs.z
			var orz: float = obs.w
			var d := p - oc
			var en := Vector2(d.x / orx, d.y / orz)
			var el := en.length()
			if el < 1.0:
				var dir_n: Vector2
				if el < 0.001:
					if oc.distance_squared_to(Vector2(220.0, 2620.0)) < 16.0:
						dir_n = Vector2(-1.0, 0.0) # Dai Hung-TS West boat landing flank
					else:
						dir_n = Vector2(0.0, 1.0)
				else:
					dir_n = en / el
				p = oc + Vector2(dir_n.x * (orx + 4.0), dir_n.y * (orz + 4.0))

	return p


## Builds a safe obstacle-avoidance marine waypoint route from `from_xz` to `raw_target_xz`.
## Handles harbor departure clearance, Truong Sa / Breakwater perimeter detour, and tangent bypass
## around all 6 offshore islands & DK1/15 (with shallow-draft RHIB gates when is_shallow_rhib == true).
func build_safe_marine_route(from_xz: Vector2, raw_target_xz: Vector2, is_small_boat: bool = false, is_shallow_rhib: bool = false) -> Array[Vector2]:
	var small_mode := is_small_boat or is_shallow_rhib
	var goal_xz := clamp_marine_destination(raw_target_xz, small_mode, is_shallow_rhib)
	var route: Array[Vector2] = []
	var cur := from_xz

	# 1. Harbor Departure & Bidirectional Shallow-Harbor Gates
	var cove_min_z := -115.0 if is_shallow_rhib else -95.0
	var start_in_north_cove := cur.x >= 18.0 and cur.x <= 402.0 and cur.y >= cove_min_z and cur.y <= -10.0
	var goal_in_north_cove := goal_xz.x >= 18.0 and goal_xz.x <= 402.0 and goal_xz.y >= cove_min_z and goal_xz.y <= -10.0
	var start_in_lock := is_shallow_rhib and _is_inside_fishing_lock_basin(cur)
	var goal_in_lock := is_shallow_rhib and _is_inside_fishing_lock_basin(goal_xz)
	var start_in_mainland := is_shallow_rhib and cur.x >= -135.0 and cur.x <= 6.0 and cur.y >= -34.0 and cur.y <= 14.0
	var goal_in_mainland := is_shallow_rhib and goal_xz.x >= -135.0 and goal_xz.x <= 6.0 and goal_xz.y >= -34.0 and goal_xz.y <= 14.0
	var start_in_south_harbor := cur.x >= -24.0 and cur.x <= 355.0 and cur.y >= -10.0 and cur.y <= 152.0
	var goal_in_south_harbor := is_shallow_rhib and goal_xz.x >= -10.0 and goal_xz.x <= 344.0 and goal_xz.y >= 6.0 and goal_xz.y <= 152.0

	var route_goal := goal_xz
	var post_waypoints: Array[Vector2] = []

	if start_in_lock:
		if not goal_in_lock:
			for wp_l: Vector2 in LOCK_EXIT_WPS:
				if cur.distance_to(wp_l) > 10.0:
					route.append(wp_l)
					cur = wp_l
	elif start_in_north_cove:
		# Departing North-of-Pier CQ cove / SE Beach: ALWAYS route East around Trestle & Relocated Outer Frigate Pier via (165, -52) -> (510, -52)
		if not goal_in_north_cove:
			var stage_cq := Vector2(165.0, -52.0)
			if cur.distance_to(stage_cq) > 18.0:
				route.append(stage_cq)
				cur = stage_cq
			var east_exit := Vector2(510.0, -52.0)
			if cur.distance_to(east_exit) > 18.0:
				route.append(east_exit)
				cur = east_exit
	elif start_in_mainland:
		if not goal_in_mainland:
			var ml_exit := Vector2(clampf(cur.x, -112.0, -28.0), 28.0)
			if cur.distance_to(ml_exit) > 14.0:
				route.append(ml_exit)
				cur = ml_exit
	elif start_in_south_harbor:
		# South Naval Harbor Basin (CSB 8002 Finger Pier 3 East, Kilo 636 Finger Pier 2 West, etc.)
		if not (goal_in_south_harbor and cur.distance_to(goal_xz) < 95.0 and not _segment_hits_truong_sa_complex(cur, goal_xz, small_mode)):
			var exit_pt: Vector2
			if cur.x >= 224.0:
				exit_pt = Vector2(maxf(cur.x, 246.0), 198.0)
			elif cur.x >= 166.0:
				exit_pt = Vector2(184.0, 196.0)
			else:
				exit_pt = Vector2(clampf(cur.x, 42.0, 134.5), 202.0)
			if cur.distance_to(exit_pt) > 20.0 and (goal_xz.distance_to(cur) > 35.0):
				route.append(exit_pt)
				cur = exit_pt
	elif not small_mode and cur.x >= 424.0 and cur.x <= 450.0 and cur.y >= -15.0 and cur.y <= 155.0:
		# Departing HQ-179 Outer Pier berth corridor: step cleanly east to X=480 when direct leg hits complex pad
		if goal_xz.distance_to(cur) > 40.0 and _segment_hits_truong_sa_complex(cur, route_goal, false):
			var hq_exit := Vector2(480.0, clampf(cur.y + (55.0 if route_goal.y >= cur.y - 30.0 else -55.0), -60.0, 175.0))
			if hq_exit.distance_to(route_goal) >= 45.0:
				route.append(hq_exit)
				cur = hq_exit
			elif route_goal.x >= 455.0:
				# Target is already cleanly east of HQ-179 pier; advance `cur` past the complex pad so Step 2 does not insert a 450m false outer-ring detour!
				cur = Vector2(455.0, cur.y)

	# Entry gates when target is inside a sheltered harbor / cove / basin
	if goal_in_lock and not start_in_lock:
		route_goal = Vector2(-322.0, -78.0)
		post_waypoints.append(Vector2(-322.0, -78.0))
		post_waypoints.append(Vector2(-285.0, -78.0))
		post_waypoints.append(Vector2(-248.0, -78.0))
		post_waypoints.append(goal_xz)
	elif goal_in_north_cove and not start_in_north_cove:
		route_goal = Vector2(510.0, -52.0)
		post_waypoints.append(Vector2(510.0, -52.0))
		post_waypoints.append(Vector2(165.0, -52.0))
		post_waypoints.append(goal_xz)
	elif goal_in_mainland and not start_in_mainland:
		var ml_gate := Vector2(clampf(goal_xz.x, -112.0, -28.0), 28.0)
		route_goal = ml_gate
		post_waypoints.append(ml_gate)
		post_waypoints.append(goal_xz)
	elif goal_in_south_harbor and not start_in_south_harbor:
		var sh_gate := Vector2(clampf(goal_xz.x, 42.0, 268.0), 192.0)
		route_goal = sh_gate
		post_waypoints.append(sh_gate)
		post_waypoints.append(goal_xz)

	# 2. Truong Sa Island + Breakwater Perimeter Detour (if direct open leg crosses the island/piers)
	if not (start_in_north_cove and goal_in_north_cove) and not (start_in_lock and goal_in_lock) and not (start_in_mainland and goal_in_mainland):
		if _segment_hits_truong_sa_complex(cur, route_goal, small_mode):
			var ring: Array[Vector2] = MARINE_RING_SMALL if small_mode else MARINE_RING_LARGE
			var n := ring.size()
			var s_idx := _find_best_ring_entry(cur, ring, small_mode)
			var e_idx := _find_best_ring_entry(route_goal, ring, small_mode)

			var cw_pts := _collect_ring_arc(ring, s_idx, e_idx, 1, n)
			var ccw_pts := _collect_ring_arc(ring, s_idx, e_idx, -1, n)
			var cw_len := _polyline_length(cur, cw_pts, route_goal)
			var ccw_len := _polyline_length(cur, ccw_pts, route_goal)
			var best_arc: Array[Vector2] = cw_pts if cw_len <= ccw_len else ccw_pts

			# Trim redundant start/end ring vertices when direct leg is already unobstructed!
			while best_arc.size() >= 2 and not _segment_hits_truong_sa_complex(cur, best_arc[1], small_mode):
				best_arc.remove_at(0)
			while best_arc.size() >= 2 and not _segment_hits_truong_sa_complex(best_arc[best_arc.size() - 2], route_goal, small_mode):
				best_arc.remove_at(best_arc.size() - 1)
			if best_arc.size() == 1 and not _segment_hits_truong_sa_complex(cur, route_goal, small_mode):
				best_arc.clear()
			# Drop any backtracking or near-destination (< 45.0 m) trailing outer-ring waypoint
			while not best_arc.is_empty():
				var last_ring: Vector2 = best_arc[best_arc.size() - 1]
				var prev_pt: Vector2 = best_arc[best_arc.size() - 2] if best_arc.size() >= 2 else cur
				var d_to_goal: float = last_ring.distance_to(route_goal)
				var seg_in: Vector2 = last_ring - prev_pt
				var seg_out: Vector2 = route_goal - last_ring
				var is_backtracking: bool = seg_in.length_squared() > 1.0 and seg_out.length_squared() > 1.0 and seg_in.dot(seg_out) < 0.0
				if (d_to_goal < 45.0 or is_backtracking) and not _segment_hits_truong_sa_complex(prev_pt, route_goal, small_mode):
					best_arc.remove_at(best_arc.size() - 1)
				else:
					break

			for wp in best_arc:
				route.append(wp)

	if not post_waypoints.is_empty():
		for pw in post_waypoints:
			route.append(pw)
	else:
		route.append(goal_xz)

	# 3. Offshore Tangent Bypass around all 6 Offshore Islands, DK1/15, Oil Rig & FSO/SPM (2 passes for clean clearance)
	var obstacles := _get_offshore_obstacles(small_mode, is_shallow_rhib)
	for pass_i in range(2):
		var refined: Array[Vector2] = []
		var prev := from_xz
		for nxt in route:
			var safe_nxt := nxt
			if pass_i == 1 and not is_marine_point_clear(safe_nxt, small_mode, is_shallow_rhib):
				safe_nxt = clamp_marine_destination(safe_nxt, small_mode, is_shallow_rhib)
			var detour := _find_offshore_detour(prev, safe_nxt, obstacles, is_shallow_rhib, small_mode)
			if detour != Vector2.INF:
				refined.append(detour)
			refined.append(safe_nxt)
			prev = safe_nxt
		route = refined

	# 4. Deduplicate near-coincident consecutive waypoints
	var cleaned: Array[Vector2] = []
	var last_p := from_xz
	var dedup_min := 8.0 if is_shallow_rhib else 12.0
	for wp in route:
		if wp.distance_to(last_p) > dedup_min or wp == route[route.size() - 1]:
			cleaned.append(wp)
			last_p = wp
	if cleaned.is_empty():
		cleaned.append(goal_xz)
	return cleaned


func _find_best_ring_entry(pt: Vector2, ring: Array[Vector2], is_small_boat: bool) -> int:
	var best_idx := 0
	var best_score := INF
	for i in range(ring.size()):
		var d := pt.distance_to(ring[i])
		var penalty := 10000.0 if _segment_hits_truong_sa_complex(pt, ring[i], is_small_boat) else 0.0
		var score := d + penalty
		if score < best_score:
			best_score = score
			best_idx = i
	return best_idx


func _collect_ring_arc(ring: Array[Vector2], s_idx: int, e_idx: int, step: int, n: int) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var idx := s_idx
	for _i in range(n + 1):
		pts.append(ring[idx])
		if idx == e_idx:
			break
		idx = posmod(idx + step, n)
	return pts


func _polyline_length(start_p: Vector2, mid: Array[Vector2], end_p: Vector2) -> float:
	var total := 0.0
	var prev := start_p
	for p in mid:
		total += prev.distance_to(p)
		prev = p
	total += prev.distance_to(end_p)
	return total


## Returns true iff `pt` lies in safe navigable water outside all offshore obstacles, Truong Sa island shelf,
## and solid port/breakwater structures for the requested vessel class.
func is_marine_point_clear(pt: Vector2, is_small_boat: bool = false, is_shallow_rhib: bool = false) -> bool:
	if not pt.is_finite():
		return false
	var obstacles := _get_offshore_obstacles(is_small_boat, is_shallow_rhib)
	for obs: Vector4 in obstacles:
		var dx := (pt.x - obs.x) / maxf(obs.z, 0.1)
		var dz := (pt.y - obs.y) / maxf(obs.w, 0.1)
		if dx * dx + dz * dz < 0.985 * 0.985:
			return false
	if is_shallow_rhib:
		if not _is_inside_fishing_lock_basin(pt) and get_normalized_island_t(pt.x, pt.y) < 1.090:
			return false
		if _point_in_rect_xz(pt, 7.6, 252.4, -14.8, 8.4):
			return false
		if _point_in_rect_xz(pt, 139.6, 174.5, 6.0, 102.5):
			return false
		if _point_in_rect_xz(pt, 193.5, 228.5, 6.0, 110.5):
			return false
		if _point_in_rect_xz(pt, 247.6, 356.5, -16.5, 16.5):
			return false
		if _point_in_rect_xz(pt, 289.5, 316.5, 14.0, 98.5):
			return false
		if _point_in_rect_xz(pt, 343.5, 364.5, -16.5, 126.5):
			return false
		if _point_in_rect_xz(pt, 319.5, 364.5, 107.5, 126.5):
			return false
		if _point_in_rect_xz(pt, 351.6, 404.4, -12.4, 6.4):
			return false
		if _point_in_rect_xz(pt, 399.6, 422.4, -12.4, 152.4):
			return false
		if _point_in_rect_xz(pt, 3.5, 24.5, -110.5, -7.5):
			return false
		if _point_in_rect_xz(pt, -112.4, -14.5, -50.4, -29.6):
			return false
		if _point_in_rect_xz(pt, -19.3, -7.1, -38.9, -22.6):
			return false
		if _point_in_rect_xz(pt, -76.4, -35.6, -58.4, -47.0):
			return false
		if _point_in_rect_xz(pt, -31.4, -16.6, -110.4, -46.0):
			return false
		if _point_in_rect_xz(pt, -281.5, -242.5, -141.5, -124.5):
			return false
		if _point_in_rect_xz(pt, -293.5, -276.5, -141.5, -88.5):
			return false
		if _point_in_rect_xz(pt, -293.5, -276.5, -67.5, -45.5):
			return false
		if _point_in_rect_xz(pt, -293.5, -139.5, -50.5, -33.5):
			return false
		if _point_in_rect_xz(pt, -156.5, -139.5, -120.5, -45.5):
			return false
		if _point_in_rect_xz(pt, -247.5, -145.5, -140.5, -115.5):
			return false
		if _point_in_rect_xz(pt, -214.8, -205.2, -118.0, -72.5):
			return false
		if _point_in_rect_xz(pt, -726.8, -713.2, -1604.5, -1577.2):
			return false
		if _point_in_rect_xz(pt, 1313.2, 1326.8, 376.5, 404.2):
			return false
		if _point_in_rect_xz(pt, -1356.8, -1343.2, -239.0, -211.5):
			return false
		return true

	# Small-boat North-of-Pier CQ Cove stays navigable while still respecting dry island shoreline
	var in_north_cove := is_small_boat and pt.x >= 18.0 and pt.x <= 402.0 and pt.y >= -95.0 and pt.y <= -12.0
	if in_north_cove:
		return get_normalized_island_t(pt.x, pt.y) >= 1.095
	var min_t := 1.12 if is_small_boat else 1.16
	if get_normalized_island_t(pt.x, pt.y) < min_t:
		return false
	var pad := 12.0 if is_small_boat else 22.0
	var port_max_x := 424.0
	if _point_in_rect_xz(pt, 4.0 - pad, port_max_x + pad, -16.0 - pad, 152.0 + pad):
		return false
	if _point_in_rect_xz(pt, -296.0 - pad, 24.0 + pad, -142.0 - pad, -16.0 + pad):
		return false
	return true


static func _point_in_rect_xz(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> bool:
	return p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1


func _find_offshore_detour(a: Vector2, b: Vector2, obstacles: Array[Vector4], is_shallow_rhib: bool = false, is_small_boat: bool = false) -> Vector2:
	var ab := b - a
	var ab_len_sq := ab.length_squared()
	if ab_len_sq < 4.0:
		return Vector2.INF
	var max_t := 0.94 if is_shallow_rhib else 1.0
	var hit_thresh := 0.92 if is_shallow_rhib else 0.96
	var clear_pad := 14.0 if is_shallow_rhib else 32.0
	var ab_len := sqrt(ab_len_sq)
	var ab_dir := ab / ab_len
	for obs: Vector4 in obstacles:
		var oc := Vector2(obs.x, obs.y)
		var orx: float = obs.z
		var orz: float = obs.w
		var r_max := maxf(orx, orz)
		# If start point `a` is already inside this offshore obstacle and `b` leads outward, leave straight along `ab` (no backward loop)
		var a_rel := a - oc
		var a_norm_sq := (a_rel.x / orx) * (a_rel.x / orx) + (a_rel.y / orz) * (a_rel.y / orz)
		if a_norm_sq < 1.04 and (oc - a).dot(ab_dir) <= 0.0:
			continue
		var t := clampf((oc - a).dot(ab) / ab_len_sq, 0.0, max_t)
		var closest := a + ab * t
		var rel := closest - oc
		var norm_e := Vector2(rel.x / orx, rel.y / orz)
		if norm_e.length() < hit_thresh:
			var perp := Vector2(-ab.y, ab.x).normalized()
			if rel.length() > 1.0 and rel.dot(perp) < 0.0:
				perp = -perp
			# Validate detour candidate against ALL obstacles and Truong Sa complex before accepting
			var base_r := r_max + clear_pad
			for step_i in range(3):
				var try_r := base_r + float(step_i) * 36.0
				var cand_pos := oc + perp * try_r
				if is_marine_point_clear(cand_pos, is_small_boat, is_shallow_rhib):
					return cand_pos
				var cand_neg := oc - perp * try_r
				if is_marine_point_clear(cand_neg, is_small_boat, is_shallow_rhib):
					return cand_neg
			return clamp_marine_destination(oc + perp * base_r, is_small_boat, is_shallow_rhib)
	return Vector2.INF
