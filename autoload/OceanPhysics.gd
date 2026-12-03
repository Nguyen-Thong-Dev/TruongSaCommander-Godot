extends Node

## Shared 6-Wave Gerstner Ocean Physics & Truong Sa Superellipse Geography (Autoload: OceanPhysics)
## Formula matches shaders/gerstner_ocean.gdshader 1:1 so vessels, buoys & seafoam stay locked to waves.

const ISLAND_CENTER := Vector2(0.0, -240.0)
const ISLAND_GROUND_Y: float = 2.40
const ISLAND_BRANCH_ROAD_Y: float = 2.48
const ISLAND_PLAZA_Y: float = 2.52
const ISLAND_JOG_TRACK_Y: float = 2.58
const ISLAND_SEAWALL_TOP_Y: float = 2.60
const ISLAND_PIER_Y: float = 2.85
const FISHING_QUAY_Y: float = 2.65

## Reserved SE coastal plot for Chief's Private House (x in [108, 132], z in [-134, -114])
const CHIEF_HOUSE_MIN := Vector2(108.0, -134.0)
const CHIEF_HOUSE_MAX := Vector2(132.0, -114.0)

## 6 Incommensurate Gerstner Waves: [dir_x, dir_z, wavelength, steepness, amp_ratio, speed]
const W_DX: PackedFloat32Array = [0.891, -0.418, 0.276, -0.858, 0.642, -0.194]
const W_DZ: PackedFloat32Array = [0.454, 0.908, -0.961, -0.514, -0.767, 0.981]
const W_LEN: PackedFloat32Array = [146.0, 94.0, 58.0, 35.0, 19.5, 11.2]
const W_STEEP: PackedFloat32Array = [0.24, 0.21, 0.17, 0.14, 0.10, 0.08]
const W_RATIO: PackedFloat32Array = [0.56, 0.38, 0.25, 0.16, 0.09, 0.05]
const W_SPEED: PackedFloat32Array = [1.05, 1.24, 1.48, 1.82, 2.25, 2.75]

## Precomputed wave numbers & phase speeds (zero allocations in hot loops)
var _w_k: PackedFloat32Array = PackedFloat32Array()
var _w_c: PackedFloat32Array = PackedFloat32Array()
var _w_nx: PackedFloat32Array = PackedFloat32Array()
var _w_nz: PackedFloat32Array = PackedFloat32Array()

## Monotonic ocean simulation clock shared between CPU physics & GPU shader uniform u_time
var ocean_time: float = 0.0


func _ready() -> void:
	_w_k.resize(6)
	_w_c.resize(6)
	_w_nx.resize(6)
	_w_nz.resize(6)
	for i in range(6):
		var k := TAU / W_LEN[i]
		_w_k[i] = k
		_w_c[i] = sqrt(9.81 / k) * W_SPEED[i]
		var inv_l := 1.0 / sqrt(W_DX[i] * W_DX[i] + W_DZ[i] * W_DZ[i])
		_w_nx[i] = W_DX[i] * inv_l
		_w_nz[i] = W_DZ[i] * inv_l


func _process(delta: float) -> void:
	ocean_time += delta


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


## Sheltering attenuation near Truong Sa seawall & inside SW Fishing Lock basin
func get_ocean_calm_factor(wx: float, wz: float) -> float:
	var dx := wx - ISLAND_CENTER.x
	var dz := wz - ISLAND_CENTER.y
	var dist := sqrt(dx * dx + dz * dz)
	var shore_r := truong_sa_shore_radius(atan2(dz, dx))
	var island_calm := smoothstep(shore_r * 0.92, shore_r * 1.18, dist)

	var lock_dx := maxf(maxf(-285.0 - wx, wx - (-148.0)), 0.0)
	var lock_dz := maxf(maxf(-118.0 - wz, wz - (-42.0)), 0.0)
	var lock_dist := sqrt(lock_dx * lock_dx + lock_dz * lock_dz)
	var lock_calm := lerpf(0.22, 1.0, smoothstep(0.0, 26.0, lock_dist))

	return island_calm * lock_calm


const TROCHOIDAL_MAX_STEEPNESS: float = 0.72

## Evaluates exact 6-wave Gerstner sea surface height (Y) at world (x, z, time).
## Pass time < 0.0 to use the live OceanPhysics.ocean_time automatically.
func sample_wave_height(x: float, z: float, time_sec: float = -1.0) -> float:
	var t := ocean_time if time_sec < 0.0 else time_sec
	var h_scale := GameState.wave_height * get_ocean_calm_factor(x, z)
	if h_scale <= 0.0001:
		return 0.0

	var y := 0.0
	for i in range(6):
		var f := _w_k[i] * (_w_nx[i] * x + _w_nz[i] * z - _w_c[i] * t)
		y += (h_scale * W_RATIO[i]) * sin(f)
	return y


## Convenience alias for Wave 2 Swimming & Water-Surface queries
func get_wave_height(x: float, z: float, time_sec: float = -1.0) -> float:
	return sample_wave_height(x, z, time_sec)


## Computes smooth trochoidal steepness compression ratio (identical 1:1 to gerstner_ocean.gdshader).
## Guarantees sum(Q_i * k_i * A_i) <= 0.72 even at 3.2m storm swells (zero inverted crests!).
func _compute_trochoidal_q_compress(h_scale: float) -> float:
	var storm_gain := clampf(h_scale / 1.9, 0.20, 1.35)
	var sum_qka := 0.0
	for i in range(6):
		var wa := _w_k[i] * (h_scale * W_RATIO[i])
		var q_raw := minf((W_STEEP[i] * storm_gain) / maxf(wa, 1e-4), 2.8)
		sum_qka += q_raw * wa
	return (TROCHOIDAL_MAX_STEEPNESS / sum_qka) if sum_qka > TROCHOIDAL_MAX_STEEPNESS else 1.0


## Analytic 6-wave Gerstner surface normal at world (x, z, time) with 1:1 Trochoidal Steepness Limiter.
func sample_wave_normal(x: float, z: float, time_sec: float = -1.0) -> Vector3:
	var t := ocean_time if time_sec < 0.0 else time_sec
	var h_scale := GameState.wave_height * get_ocean_calm_factor(x, z)
	if h_scale <= 0.0001:
		return Vector3.UP

	var storm_gain := clampf(h_scale / 1.9, 0.20, 1.35)
	var q_compress := _compute_trochoidal_q_compress(h_scale)

	var tx := 1.0
	var ty := 0.0
	var tz := 0.0
	var bx := 0.0
	var by := 0.0
	var bz := 1.0

	for i in range(6):
		var k := _w_k[i]
		var nx := _w_nx[i]
		var nz := _w_nz[i]
		var a := h_scale * W_RATIO[i]
		var wa := k * a
		var q := minf((W_STEEP[i] * storm_gain) / maxf(wa, 1e-4), 2.8) * q_compress
		var f := k * (nx * x + nz * z - _w_c[i] * t)
		var sin_f := sin(f)
		var cos_f := cos(f)

		tx -= nx * nx * (q * wa * sin_f)
		ty += nx * (wa * cos_f)
		tz -= nx * nz * (q * wa * sin_f)

		bx -= nx * nz * (q * wa * sin_f)
		by += nz * (wa * cos_f)
		bz -= nz * nz * (q * wa * sin_f)

	return Vector3(bx, by, bz).cross(Vector3(tx, ty, tz)).normalized()


## 4-point vessel buoyancy sampler: evaluates Bow, Stern, Port, Starboard wave heights with zero heap allocations.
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
	var bow_y := sample_wave_height(center_xz.x + fwd_xz.x * half_len, center_xz.y + fwd_xz.y * half_len, time_sec)
	var stern_y := sample_wave_height(center_xz.x - fwd_xz.x * half_len, center_xz.y - fwd_xz.y * half_len, time_sec)
	var port_y := sample_wave_height(center_xz.x - right_xz.x * half_beam, center_xz.y - right_xz.y * half_beam, time_sec)
	var stbd_y := sample_wave_height(center_xz.x + right_xz.x * half_beam, center_xz.y + right_xz.y * half_beam, time_sec)
	var avg_y := (bow_y + stern_y + port_y + stbd_y) * 0.25
	var pitch_rad := atan2(bow_y - stern_y, maxf(half_len * 2.0, 0.5))
	var roll_rad := atan2(stbd_y - port_y, maxf(half_beam * 2.0, 0.5))
	return Vector4(avg_y, pitch_rad, roll_rad, bow_y)
