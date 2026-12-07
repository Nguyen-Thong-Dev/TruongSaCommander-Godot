extends RefCounted
class_name RuggedTrainingIslandBuilder

## Wave 2 Offshore Archipelago Builder (v7.1.0, Metal iOS 30 FPS & Jetsam VRAM safe):
## Builds 3 distinct offshore islands with procedural vertex-colored terrain + exact CPU-built
## Jolt ConcavePolygonShape3D (backface_collision = true, ZERO GPU readbacks!), <= 8 DC per island,
## 0 dynamic OmniLight3D/SpotLight3D, matte PBR (roughness 0.74..0.84, specular 0.16..0.22):
##   1. Dao Da Lon (2850, 0, -2450), rx=185, rz=135: 30m/25m/18m volcanic hills, central canyon,
##      SW white-sand landing bay + jetty, 4 pre-placed shore live-fire training targets, ~140 boulders,
##      ~120 casuarina/coastal trees & scrub (7 DC total).
##   2. Dao Da Tay (-2950, 0, 1450), rx=115, rz=82: wide turquoise shallow coral reef shelf,
##      emerged white coral sandbar, batched Naval Sea Outpost (Nha Chot Bien) + Vietnam flag,
##      South low wooden landing jetty w/ water steps, coral rocks & coastal bushes (6 DC total).
##   3. Dao An Bang (3250, 0, 2150), rx=98, rz=72: stepped 14m dark basalt crag, walkable ridge
##      trail, North white-sand landing beach + stone landing ramp/steps, 18m Antique Stone
##      Lighthouse w/ emissive lantern & rotating volumetric light beam (6 DC total).

const POS_DA_LON := Vector3(2850.0, 0.0, -2450.0)
const RX_DA_LON: float = 185.0
const RZ_DA_LON: float = 135.0
const LANDING_DA_LON := Vector3(2734.0, 2.35, -2374.0)
const APPROACH_DA_LON := Vector2(2712.0, -2354.0)

const POS_DA_TAY := Vector3(-2950.0, 0.0, 1450.0)
const RX_DA_TAY: float = 115.0
const RZ_DA_TAY: float = 82.0
const LANDING_DA_TAY := Vector3(-2950.0, 2.15, 1512.0)
const APPROACH_DA_TAY := Vector2(-2950.0, 1534.0)

const POS_AN_BANG := Vector3(3250.0, 0.0, 2150.0)
const RX_AN_BANG: float = 98.0
const RZ_AN_BANG: float = 72.0
const LANDING_AN_BANG := Vector3(3250.0, 2.10, 2096.0)
const APPROACH_AN_BANG := Vector2(3250.0, 2068.0)

# Pre-defined local XZ positions & graded pad elevations for Dao Da Lon's 4 live-fire shore targets
const DA_LON_TARGET_SPECS: Array[Dictionary] = [
	{
		"id": "bunker_coastal",
		"name": "Lô Cốt Bê Tông Ven Đồi",
		"type": "bunker",
		"local_xz": Vector2(-36.0, 56.0),
		"pad_y": 9.20,
		"radius_m": 6.5,
		"yaw": -0.35,
	},
	{
		"id": "artillery_saddle",
		"name": "Trận Địa Pháo Giả Định Yên Ngựa",
		"type": "artillery",
		"local_xz": Vector2(26.0, 12.0),
		"pad_y": 16.00,
		"radius_m": 7.5,
		"yaw": -0.78,
	},
	{
		"id": "radar_summit",
		"name": "Trạm Radar Giả Định Đỉnh 28m",
		"type": "radar",
		"local_xz": Vector2(18.0, -44.0),
		"pad_y": 28.00,
		"radius_m": 7.0,
		"yaw": 0.40,
	},
	{
		"id": "logistics_bay",
		"name": "Kho Hậu Cần Ven Vịnh",
		"type": "logistics",
		"local_xz": Vector2(-76.0, 44.0),
		"pad_y": 4.20,
		"radius_m": 8.0,
		"yaw": -0.74,
	},
]

static var _cached_terrain_mat: StandardMaterial3D = null
static var _cached_struct_mat: StandardMaterial3D = null
static var _cached_emissive_mat: StandardMaterial3D = null
static var _cached_boulder_mesh: ArrayMesh = null
static var _cached_coral_rock_mesh: ArrayMesh = null
static var _cached_scrub_mesh: ArrayMesh = null
static var _cached_phi_lao_trunk_mesh: ArrayMesh = null
static var _cached_phi_lao_crown_mesh: ArrayMesh = null
static var _cached_beam_shader: Shader = null


static func clear_caches() -> void:
	_cached_terrain_mat = null
	_cached_struct_mat = null
	_cached_emissive_mat = null
	_cached_boulder_mesh = null
	_cached_coral_rock_mesh = null
	_cached_scrub_mesh = null
	_cached_phi_lao_trunk_mesh = null
	_cached_phi_lao_crown_mesh = null
	_cached_beam_shader = null


# ==============================================================================
# PUBLIC SHORE TARGET ANCHOR CONTRACT (DAO DA LON)
# ==============================================================================

static func get_shore_target_anchors() -> Array[Dictionary]:
	var anchors: Array[Dictionary] = []
	for spec in DA_LON_TARGET_SPECS:
		var xz: Vector2 = spec["local_xz"]
		var elev: float = sample_da_lon_height(xz.x, xz.y)
		var lpos := Vector3(xz.x, elev, xz.y)
		anchors.append({
			"id": str(spec["id"]),
			"name": str(spec["name"]),
			"type": str(spec["type"]),
			"local_pos": lpos,
			"world_pos": POS_DA_LON + lpos,
			"radius_m": float(spec["radius_m"]),
			"elevation_m": elev,
		})
	return anchors


# ==============================================================================
# EXACT DETERMINISTIC HEIGHTFIELDS (SHARED BY MESH, COLLIDER, PROPS & TARGETS)
# ==============================================================================

static func _smoothstep(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(edge1 - edge0, 1e-5), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _da_lon_shore_mod(ang: float) -> float:
	# Rugged volcanic headlands on N/E/SE; calm indented crescent cove on SW landing bay (ang ~ 2.56 rad)
	var sw_ang := atan2(76.0, -116.0)
	var sw_d := absf(wrapf(ang - sw_ang, -PI, PI))
	var bay_indent := -0.105 * (1.0 - _smoothstep(0.08, 0.56, sw_d))
	var bay_damp := _smoothstep(0.18, 0.62, sw_d)
	var crag := (
		0.055 * sin(ang * 3.0 + 0.55)
		+ 0.038 * cos(ang * 5.0 - 1.15)
		+ 0.022 * sin(ang * 7.0 + 2.10)
		+ 0.014 * cos(ang * 11.0 - 0.40)
	)
	return 1.0 + crag * bay_damp + bay_indent


static func sample_da_lon_height(local_x: float, local_z: float) -> float:
	var ang := atan2(local_z, local_x)
	var smod := _da_lon_shore_mod(ang)
	var ex := local_x / (RX_DA_LON * smod)
	var ez := local_z / (RZ_DA_LON * smod)
	var el := sqrt(ex * ex + ez * ez)

	# Base volcanic island platform: dry shore out to el ~ 0.90, submerged reef to el ~ 1.50
	var base_y: float
	if el <= 0.64:
		base_y = 3.20 - 0.55 * (el / 0.64)
	elif el <= 0.88:
		var u := (el - 0.64) / 0.24
		base_y = lerpf(2.65, 0.15, u * u * (3.0 - 2.0 * u))
	elif el <= 1.08:
		var u2 := (el - 0.88) / 0.20
		base_y = lerpf(0.15, -2.15, u2 * u2 * (3.0 - 2.0 * u2))
	else:
		var u3 := clampf((el - 1.08) / 0.42, 0.0, 1.0)
		base_y = lerpf(-2.15, -5.80, u3)

	# Interior hill envelope (keeps hills strictly inside dry core & drives steeper N-E coastal cliffs!)
	var ne_cliff_bias := _smoothstep(-0.25, 0.55, (local_x / RX_DA_LON) * 0.45 - (local_z / RZ_DA_LON) * 0.75)
	var core_outer := lerpf(0.84, 0.91, ne_cliff_bias)
	var hill_env := 1.0 - _smoothstep(0.42, core_outer, el)

	# 3 Dramatic Rugged Peaks:
	# Peak 1: West-NW Ridge (~18.5m) around (-78, -34)
	var p1_dx := (local_x + 78.0) / 48.0
	var p1_dz := (local_z + 34.0) / 38.0
	var peak1 := 15.6 * exp(-(p1_dx * p1_dx + p1_dz * p1_dz))

	# Peak 2: East Ridge (~25.2m) around (92, 14) with rocky SE shoulder
	var p2_dx := (local_x - 92.0) / 50.0
	var p2_dz := (local_z - 14.0) / 42.0
	var peak2 := 22.8 * exp(-(p2_dx * p2_dx + p2_dz * p2_dz))
	var p2b_dx := (local_x - 62.0) / 38.0
	var p2b_dz := (local_z - 34.0) / 34.0
	var peak2_shoulder := 11.2 * exp(-(p2b_dx * p2b_dx + p2b_dz * p2b_dz))

	# Peak 3: North-NE Main Summit (~30.2m) around (28, -58) + upper summit ridge toward (18, -44)
	var p3_dx := (local_x - 28.0) / 54.0
	var p3_dz := (local_z + 58.0) / 38.0
	var peak3 := 27.8 * exp(-(p3_dx * p3_dx + p3_dz * p3_dz))
	var p3b_dx := (local_x - 16.0) / 40.0
	var p3b_dz := (local_z + 38.0) / 32.0
	var peak3_shoulder := 14.5 * exp(-(p3b_dx * p3b_dx + p3b_dz * p3b_dz))

	# Connecting central saddle ridge between Peak 2 & Peak 3 (around artillery_saddle (26, 12) at ~16m)
	var sad_dx := (local_x - 24.0) / 42.0
	var sad_dz := (local_z - 6.0) / 36.0
	var saddle := 12.8 * exp(-(sad_dx * sad_dx + sad_dz * sad_dz))

	# South-SW overlooking ridge for coastal pillbox (-36, 56) at ~9.2m
	var bun_dx := (local_x + 36.0) / 34.0
	var bun_dz := (local_z - 52.0) / 28.0
	var coastal_knoll := 7.6 * exp(-(bun_dx * bun_dx + bun_dz * bun_dz))

	# Multi-octave rocky crag micro-relief (dampened underwater & inside sandy bay)
	var rock_noise := (
		1.25 * sin(local_x * 0.068 + local_z * 0.049) * cos(local_z * 0.074 - local_x * 0.032)
		+ 0.65 * sin(local_x * 0.145 - local_z * 0.125 + 1.1)
		+ 0.30 * cos(local_x * 0.24 + local_z * 0.21)
	)

	var hills := maxf(maxf(peak1, maxf(peak2, peak2_shoulder)), maxf(maxf(peak3, peak3_shoulder), maxf(saddle, coastal_knoll)))
	# Subtle additive lift where ridges meet
	hills += 0.20 * (peak1 * 0.35 + peak2 * 0.35 + peak3 * 0.35 + saddle * 0.45)
	var y := base_y + (hills + rock_noise * 0.90) * hill_env

	# Carve dramatic Central Rocky Canyon / Pass cutting NW-to-SW between Peak 1 and Peaks 2/3 (Y ~ 6..11m)
	# Canyon spine segment from (-48, 28) through (-20, -2) to (-32, -60)
	var c_t1 := clampf(((local_x + 48.0) * 28.0 + (local_z - 28.0) * (-30.0)) / (28.0 * 28.0 + 30.0 * 30.0), 0.0, 1.0)
	var c_p1 := Vector2(-48.0 + 28.0 * c_t1, 28.0 - 30.0 * c_t1)
	var c_d1 := Vector2(local_x - c_p1.x, local_z - c_p1.y).length()
	var c_t2 := clampf(((local_x + 20.0) * (-12.0) + (local_z + 2.0) * (-58.0)) / (12.0 * 12.0 + 58.0 * 58.0), 0.0, 1.0)
	var c_p2 := Vector2(-20.0 - 12.0 * c_t2, -2.0 - 58.0 * c_t2)
	var c_d2 := Vector2(local_x - c_p2.x, local_z - c_p2.y).length()
	var canyon_dist := minf(c_d1, c_d2)
	var canyon_mask := (1.0 - _smoothstep(6.0, 34.0, canyon_dist)) * (1.0 - _smoothstep(0.66, 0.86, el))
	var canyon_floor_y := lerpf(6.8, 10.6, _smoothstep(24.0, -36.0, local_z)) + 0.35 * sin(local_x * 0.16)
	y = lerpf(y, minf(y, canyon_floor_y), canyon_mask * 0.86)

	# Gentle SW White-Sand Landing Bay carving around local (-116, 76) -> (-102, 62) -> (-138, 96)
	# Project onto bay axis from inland (-86, 50) outward to offshore (-142, 100)
	var bay_ax := Vector2(-56.0, 50.0)
	var bay_len2 := bay_ax.length_squared()
	var rel_bay := Vector2(local_x + 86.0, local_z - 50.0)
	var bay_u := rel_bay.dot(bay_ax) / bay_len2
	var bay_proj := bay_ax * clampf(bay_u, 0.0, 1.0)
	var bay_lat := (rel_bay - bay_proj).length()
	var bay_zone := (1.0 - _smoothstep(18.0, 44.0, bay_lat)) * _smoothstep(-0.22, 0.08, bay_u) * (1.0 - _smoothstep(0.95, 1.25, bay_u))
	if bay_zone > 0.001:
		# Smooth beach profile along bay axis:
		# u = 0.00 (-86, 50) -> +3.60m | u = 0.32 (-104, 66, jetty root) -> +2.25m
		# u = 0.53 (-116, 76, jetty mid) -> +0.55m | u = 0.72 (-126, 86, waterline) -> -0.55m
		# u = 0.93 (-138, 96, approach) -> -2.05m
		var bay_prof_y: float
		if bay_u <= 0.32:
			bay_prof_y = lerpf(3.60, 2.25, _smoothstep(0.0, 0.32, bay_u))
		elif bay_u <= 0.68:
			bay_prof_y = lerpf(2.25, -0.45, _smoothstep(0.32, 0.68, bay_u))
		else:
			bay_prof_y = lerpf(-0.45, -2.35, _smoothstep(0.68, 1.05, bay_u))
		y = lerpf(y, bay_prof_y, bay_zone)

	# Smoothly grade the 4 Shore Training Target pads so every target sits level with zero floating corners
	for spec in DA_LON_TARGET_SPECS:
		var txz: Vector2 = spec["local_xz"]
		var d_t := Vector2(local_x - txz.x, local_z - txz.y).length()
		var r_flat := float(spec["radius_m"]) + 1.2
		var r_blend := r_flat + 10.5
		if d_t < r_blend:
			var pad_w := 1.0 - _smoothstep(r_flat, r_blend, d_t)
			y = lerpf(y, float(spec["pad_y"]), pad_w)

	return y


static func _da_tay_shore_mod(ang: float) -> float:
	# Smooth around South wooden jetty (ang ~ PI * 0.5)
	var s_dist := absf(wrapf(ang - PI * 0.5, -PI, PI))
	var damp := _smoothstep(0.15, 0.55, s_dist)
	var ripple := 0.048 * sin(ang * 3.0 + 1.2) + 0.025 * cos(ang * 5.0 - 0.7)
	return 1.0 + ripple * damp


static func sample_da_tay_height(local_x: float, local_z: float) -> float:
	var ang := atan2(local_z, local_x)
	var smod := _da_tay_shore_mod(ang)
	var ex := local_x / (RX_DA_TAY * smod)
	var ez := local_z / (RZ_DA_TAY * smod)
	var el := sqrt(ex * ex + ez * ez)

	# Wide shallow coral reef shelf (-2.0..-5.0m) + bright emerged coral sandbar (0..+2.8m)
	var y: float
	if el <= 0.44:
		var u := el / 0.44
		y = lerpf(2.80, 2.48, u * u)
	elif el <= 0.72:
		var u2 := (el - 0.44) / 0.28
		y = lerpf(2.48, 0.25, u2 * u2 * (3.0 - 2.0 * u2))
	elif el <= 0.88:
		var u3 := (el - 0.72) / 0.16
		y = lerpf(0.25, -1.55, u3 * u3 * (3.0 - 2.0 * u3))
	elif el <= 1.38:
		# Broad luminous turquoise coral reef flat (-1.55m -> -2.75m)
		var u4 := (el - 0.88) / 0.50
		var reef_und := 0.22 * sin(local_x * 0.065) * cos(local_z * 0.072) + 0.12 * sin((local_x + local_z) * 0.11)
		y = lerpf(-1.55, -2.75, u4) + reef_und
	else:
		var u5 := clampf((el - 1.38) / 0.30, 0.0, 1.0)
		y = lerpf(-2.75, -5.20, u5)

	# Gentle natural coral dune micro-ripple on emerged sandbar (flat at Sea Outpost pad (0, -6))
	var d_outpost := Vector2(local_x, local_z + 6.0).length()
	var pad_flat := 1.0 - _smoothstep(12.0, 22.0, d_outpost)
	if el < 0.70:
		var dune := 0.14 * sin(local_x * 0.08 + 0.4) * cos(local_z * 0.09 - 0.3)
		y += dune * (1.0 - pad_flat)
	y = lerpf(y, 2.75, pad_flat)

	return y


static func _an_bang_shore_mod(ang: float) -> float:
	# Smooth around North landing beach (ang ~ -PI * 0.5)
	var n_dist := absf(wrapf(ang + PI * 0.5, -PI, PI))
	var damp := _smoothstep(0.16, 0.58, n_dist)
	var crag := 0.058 * sin(ang * 3.0 - 0.6) + 0.036 * cos(ang * 5.0 + 1.4) + 0.018 * sin(ang * 8.0)
	return 1.0 + crag * damp


static func sample_an_bang_height(local_x: float, local_z: float) -> float:
	var ang := atan2(local_z, local_x)
	var smod := _an_bang_shore_mod(ang)
	var ex := local_x / (RX_AN_BANG * smod)
	var ez := local_z / (RZ_AN_BANG * smod)
	var el := sqrt(ex * ex + ez * ez)

	# Base crag & submerged rocky apron
	var base_y: float
	if el <= 0.65:
		base_y = 2.60 - 0.35 * (el / 0.65)
	elif el <= 0.88:
		var u := (el - 0.65) / 0.23
		base_y = lerpf(2.25, -0.25, u * u * (3.0 - 2.0 * u))
	elif el <= 1.12:
		var u2 := (el - 0.88) / 0.24
		base_y = lerpf(-0.25, -2.55, u2 * u2 * (3.0 - 2.0 * u2))
	else:
		var u3 := clampf((el - 1.12) / 0.38, 0.0, 1.0)
		base_y = lerpf(-2.55, -5.40, u3)

	# South-Center stepped basalt crag rising to 14.0m around (0, +16)
	var crag_env := 1.0 - _smoothstep(0.45, 0.87, el)
	var dx1 := local_x / 46.0
	var dz1 := (local_z - 16.0) / 36.0
	var main_crag := 12.2 * exp(-(dx1 * dx1 + dz1 * dz1))
	var dx2 := (local_x + 28.0) / 28.0
	var dz2 := (local_z - 10.0) / 26.0
	var west_spur := 7.4 * exp(-(dx2 * dx2 + dz2 * dz2))
	var dx3 := (local_x - 30.0) / 28.0
	var dz3 := (local_z - 14.0) / 24.0
	var east_spur := 8.1 * exp(-(dx3 * dx3 + dz3 * dz3))

	var raw_crag := maxf(main_crag, maxf(west_spur, east_spur))
	# Stepped volcanic basalt terraces (subtle natural ledges every ~3.8m)
	var terraced := raw_crag + 0.42 * sin(raw_crag * 1.65)
	var rock_var := 0.65 * sin(local_x * 0.11 + local_z * 0.09) + 0.32 * cos(local_x * 0.21 - local_z * 0.17)
	var y := base_y + (terraced + rock_var) * crag_env

	# Gentle North White-Sand Landing Beach cove around local (0, -54) (z in [-68..-32], |x| < 30)
	var n_beach_x := 1.0 - _smoothstep(10.0, 32.0, absf(local_x))
	var n_beach_z := _smoothstep(-74.0, -56.0, local_z) * (1.0 - _smoothstep(-38.0, -22.0, local_z))
	var n_beach_w := n_beach_x * n_beach_z
	if n_beach_w > 0.001:
		# Smooth beach slope: z = -34 -> +2.90m | z = -50 -> +2.10m | z = -54 -> +1.75m | z = -64 -> -0.35m | z = -72 -> -1.95m
		var nb_y: float
		if local_z >= -50.0:
			nb_y = lerpf(2.10, 3.15, _smoothstep(-50.0, -32.0, local_z))
		elif local_z >= -64.0:
			nb_y = lerpf(2.10, -0.35, _smoothstep(-50.0, -64.0, local_z))
		else:
			nb_y = lerpf(-0.35, -2.10, _smoothstep(-64.0, -74.0, local_z))
		y = lerpf(y, nb_y, n_beach_w)

	# Continuous walkable North-to-South ridge trail climbing from North beach (-49, 2.15m) -> Lighthouse knoll (+16, 13.8m)
	var trail_x_w := 1.0 - _smoothstep(4.5, 13.5, absf(local_x))
	var trail_z_w := _smoothstep(-52.0, -44.0, local_z) * (1.0 - _smoothstep(10.0, 22.0, local_z))
	var trail_w := trail_x_w * trail_z_w
	if trail_w > 0.001:
		var tu := _smoothstep(-49.0, 14.0, local_z)
		var trail_y := lerpf(2.15, 13.80, tu)
		y = lerpf(y, trail_y, trail_w * 0.78)

	# Flat stone summit knoll pad for the 18m Antique Stone Lighthouse at (0, +16), Y = 13.80m
	var d_lh := Vector2(local_x, local_z - 16.0).length()
	if d_lh < 17.5:
		var lh_w := 1.0 - _smoothstep(7.5, 17.5, d_lh)
		y = lerpf(y, 13.80, lh_w)

	return y


# ==============================================================================
# 1. BUILD DAO DA LON (RUGGED LIVE-FIRE TRAINING ISLAND, <= 7 DC)
# ==============================================================================

static func build_da_lon_island(root: Node3D) -> Dictionary:
	# DC #1: High-detail vertex-color terrain + exact CPU ConcavePolygonShape3D (backface_collision = true)
	_build_grid_terrain_and_collider(root, "DaLonTerrain", RX_DA_LON, RZ_DA_LON, 78, 58, 0)

	# DC #2 + DC #3: Batched SW Landing Jetty + All 4 Shore Training Targets + Emissive Beacons
	var st_struct := SurfaceTool.new()
	st_struct.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_emit := SurfaceTool.new()
	st_emit.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_body := StaticBody3D.new()
	col_body.name = "DaLonStructuresColliders"
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	root.add_child(col_body)

	_append_da_lon_sw_jetty(st_struct, st_emit, col_body)
	var anchors := get_shore_target_anchors()
	_append_da_lon_shore_targets(st_struct, st_emit, col_body, anchors)

	_commit_vc_mesh(root, "DaLonStructuresAndTargets", st_struct, _get_struct_mat())
	_commit_vc_mesh(root, "DaLonBeaconsEmissive", st_emit, _get_emissive_mat())

	# DC #4: ~140 Angular Basalt & Limestone Boulders (MultiMeshInstance3D, 1 DC)
	_build_da_lon_boulders_mm(root, anchors)

	# DC #5 + DC #6 + DC #7: ~120 Casuarina / Coastal Trees (Trunks + Crowns) + ~90 Scrub Bushes (3 DC)
	_build_da_lon_flora_mm(root, anchors)

	return {
		"id": "da_lon",
		"name": "Đảo Đá Lớn",
		"center": POS_DA_LON,
		"rx": RX_DA_LON,
		"rz": RZ_DA_LON,
		"landing_pos": LANDING_DA_LON,
		"approach_xz": APPROACH_DA_LON,
		"shore_targets": anchors,
		"beam_pivot": null,
	}


static func _color_da_lon_vertex(lx: float, ly: float, lz: float, normal: Vector3) -> Color:
	var slope := 1.0 - clampf(normal.y, 0.0, 1.0)
	var v_noise := 0.5 + 0.5 * sin(lx * 0.055 + lz * 0.043) * cos(lz * 0.067 - lx * 0.029)

	var c_sub := Color(0.82, 0.78, 0.66)       # Sunlit submerged coral sand
	var c_wet_sand := Color(0.62, 0.57, 0.47)  # Damp tidal sand
	var c_dry_sand := Color(0.84, 0.79, 0.67)  # SW bay warm white coral sand
	var c_limestone := Color(0.55, 0.52, 0.46) # Weathered coastal limestone
	var c_basalt := Color(0.24, 0.25, 0.27)    # Dark volcanic basalt cliffs & crags
	var c_scrub := Color(0.27, 0.39, 0.21)     # Tropical coastal scrub green
	var c_highland := Color(0.42, 0.44, 0.26)  # Wind-swept olive-khaki ridge grass

	var col: Color
	if ly < -0.35:
		col = c_sub.lerp(c_wet_sand, _smoothstep(-1.6, -0.35, ly))
	elif ly < 1.15:
		col = c_wet_sand.lerp(c_dry_sand, _smoothstep(-0.35, 1.15, ly))
	elif ly < 3.4:
		var bay_prox := 1.0 - _smoothstep(28.0, 68.0, Vector2(lx + 106.0, lz - 64.0).length())
		var land_c := c_limestone.lerp(c_scrub, _smoothstep(2.2, 3.4, ly) * (1.0 - bay_prox * 0.75))
		col = c_dry_sand.lerp(land_c, _smoothstep(1.15, 3.3, ly) * (1.0 - bay_prox * 0.60))
	else:
		# Altitude transition: coastal limestone -> lush scrub -> khaki highland -> basalt peaks
		var veg := c_scrub.lerp(c_highland, _smoothstep(8.0, 22.0, ly) * (0.55 + 0.45 * v_noise))
		var base_rock := c_limestone.lerp(c_basalt, _smoothstep(5.0, 18.0, ly))
		var rock_w := _smoothstep(0.11, 0.28, slope)
		rock_w = maxf(rock_w, _smoothstep(21.5, 29.0, ly) * 0.78)
		col = veg.lerp(base_rock, rock_w)

	# Subtle striated dark volcanic rock bands on steep canyon walls & N-E cliffs
	if slope > 0.14 and ly > 1.5:
		var band := 0.5 + 0.5 * sin(ly * 1.4 + lx * 0.04)
		col = col.lerp(c_basalt * lerpf(0.84, 1.14, band), _smoothstep(0.14, 0.32, slope) * 0.75)

	# Slight natural organic tinting
	var tint := lerpf(0.92, 1.08, v_noise)
	return Color(clampf(col.r * tint, 0.0, 1.0), clampf(col.g * tint, 0.0, 1.0), clampf(col.b * tint, 0.0, 1.0))


static func _append_da_lon_sw_jetty(st: SurfaceTool, st_emit: SurfaceTool, col_body: StaticBody3D) -> void:
	# Concrete/timber SW landing jetty centered through local landing_pos (-116.0, 2.35, 76.0)
	# Oriented along SW bay axis from inland NE (-104.0, 65.0) out toward offshore SW (-125.0, 84.25)
	var p_in := Vector3(-104.0, 2.35, 65.0)
	var p_out := Vector3(-125.0, 2.35, 84.25)
	var axis_z := (p_out - p_in).normalized()  # +Z local = offshore SW
	var axis_x := Vector3.UP.cross(axis_z).normalized()  # +X local = SE (toward beach flank)
	var jetty_len := p_in.distance_to(p_out)  # ~28.5m
	var mid := (p_in + p_out) * 0.5
	var deck_y := 2.35
	var jetty_w := 6.4

	var j_basis := Basis(axis_x, Vector3.UP, axis_z)
	var j_xf := Transform3D(j_basis, Vector3(mid.x, 0.0, mid.z))

	var c_conc := Color(0.68, 0.69, 0.66)
	var c_conc_dark := Color(0.46, 0.48, 0.47)
	var c_timber := Color(0.48, 0.35, 0.23)
	var c_yellow := Color(0.82, 0.64, 0.16)
	var c_rubber := Color(0.13, 0.14, 0.15)
	var c_white := Color(0.84, 0.85, 0.83)

	# Main solid concrete/timber jetty deck (top strictly Y = 2.35m enclosing (-116, 2.35, 76)!)
	_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, deck_y - 0.30, 0.0)), Vector3(jetty_w, 0.60, jetty_len), c_conc)
	_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, deck_y + 0.015, 0.0)), Vector3(jetty_w - 0.72, 0.03, jetty_len - 0.8), c_timber)
	_add_col_box(col_body, Vector3(mid.x, deck_y - 0.30, mid.z), j_basis, Vector3(jetty_w, 0.60, jetty_len))

	# Concrete support pilings descending firmly into bay seabed
	for pi in range(6):
		var pz := lerpf(-jetty_len * 0.46, jetty_len * 0.46, float(pi) / 5.0)
		for sx: float in [-2.65, 2.65]:
			_st_add_cyl_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(sx, deck_y - 2.35, pz)), 0.32, 0.36, 4.1, c_conc_dark, 8)
		# Cross-beam cap
		_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, deck_y - 0.68, pz)), Vector3(jetty_w - 0.2, 0.34, 0.46), c_conc_dark)

	# Safety yellow edge curbs (leave clean 2.6m gap on +X SE side z in [-0.20, +2.40] for water-access stairs!)
	_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(-jetty_w * 0.5 + 0.16, deck_y + 0.07, 0.0)), Vector3(0.32, 0.14, jetty_len - 0.4), c_yellow)
	_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(jetty_w * 0.5 - 0.16, deck_y + 0.07, -7.1)), Vector3(0.32, 0.14, 13.8), c_yellow)
	_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(jetty_w * 0.5 - 0.16, deck_y + 0.07, 8.2)), Vector3(0.32, 0.14, 11.6), c_yellow)
	_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, deck_y + 0.07, jetty_len * 0.5 - 0.16)), Vector3(jetty_w - 0.3, 0.14, 0.32), c_yellow)

	# Mooring bollards & black rubber fenders on offshore/NW boat side
	for bi in range(4):
		var bz := lerpf(-jetty_len * 0.36, jetty_len * 0.42, float(bi) / 3.0)
		_st_add_cyl_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(-2.65, deck_y + 0.28, bz)), 0.18, 0.22, 0.56, c_yellow, 8)
		_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(-jetty_w * 0.5 - 0.16, 1.35, bz)), Vector3(0.34, 1.60, 0.72), c_rubber)
		if bi < 2:
			_st_add_cyl_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(2.65, deck_y + 0.28, bz)), 0.18, 0.22, 0.56, c_yellow, 8)

	# Walkable shoreward concrete/sand ramp from NE inland end of jetty onto dry SW sand beach
	var shore_end := p_in - axis_z * 5.2
	var shore_y := sample_da_lon_height(shore_end.x, shore_end.z)
	_append_flush_ramp_to_st(
		st, col_body,
		Vector3(shore_end.x, shore_y - 0.04, shore_end.z),
		Vector3(p_in.x, deck_y, p_in.z),
		jetty_w - 0.2, 0.32, c_conc
	)

	# Walkable water-access steps on +X (SE bay side) descending offshore from deck_y = 2.35m -> -0.45m (collider to -1.45m!)
	var step_top_local := Vector3(jetty_w * 0.5 + 0.95, deck_y, 2.2)
	var step_bot_local := Vector3(jetty_w * 0.5 + 0.95, -0.45, 9.4)
	var step_toe_local := Vector3(jetty_w * 0.5 + 0.95, -1.45, 11.9)
	var step_w := 1.90
	var p_st_top := j_xf * step_top_local
	var p_st_bot := j_xf * step_bot_local
	var p_st_toe := j_xf * step_toe_local
	# Small flush side landing connecting jetty deck to top of water steps
	_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(jetty_w * 0.5 + 0.95, deck_y - 0.25, 1.1)), Vector3(step_w, 0.50, 2.3), c_conc)
	_add_col_box(col_body, j_xf * Vector3(jetty_w * 0.5 + 0.95, deck_y - 0.25, 1.1), j_basis, Vector3(step_w, 0.50, 2.3))
	# Visual concrete steps + yellow non-slip nosings dipping into water
	const N_STEPS := 10
	for si in range(N_STEPS):
		var u0 := float(si) / float(N_STEPS)
		var u1 := float(si + 1) / float(N_STEPS)
		var sy := lerpf(deck_y, -0.45, u1)
		var sz_c := lerpf(step_top_local.z, step_bot_local.z, (u0 + u1) * 0.5)
		var tread_d := (step_bot_local.z - step_top_local.z) / float(N_STEPS) + 0.08
		_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(step_top_local.x, sy - 0.35, sz_c)), Vector3(step_w, 0.70, tread_d), c_conc)
		if si < N_STEPS - 2:
			_st_add_box_xf(st, j_xf * Transform3D(Basis.IDENTITY, Vector3(step_top_local.x, sy + 0.015, sz_c + tread_d * 0.38)), Vector3(step_w - 0.14, 0.03, 0.10), c_yellow)
	# Single smooth flush Layer-1 collider ramp from submerged swimmer toe (-1.45m) straight to deck top (+2.35m)!
	_add_flush_collider_ramp(col_body, p_st_toe, p_st_top, step_w + 0.12, 0.26)
	# Also add a subtle visual submerged ramp skirt below lowest step
	_append_visual_ramp_to_st(st, p_st_toe, p_st_bot, step_w, 0.24, c_conc_dark)

	# Pier head navigation beacon post (emissive green lens, 0 dynamic lights!)
	var tip_post := j_xf * Vector3(-2.45, deck_y + 1.55, jetty_len * 0.5 - 1.1)
	_st_add_cyl(st, tip_post, 0.16, 0.22, 3.1, c_white, 8)
	_st_add_cyl(st_emit, tip_post + Vector3(0.0, 1.72, 0.0), 0.22, 0.22, 0.38, Color(0.15, 1.0, 0.44), 8)


static func _append_da_lon_shore_targets(
	st: SurfaceTool,
	st_emit: SurfaceTool,
	col_body: StaticBody3D,
	anchors: Array[Dictionary]
) -> void:
	var c_conc := Color(0.62, 0.63, 0.59)
	var c_conc_dark := Color(0.40, 0.42, 0.41)
	var c_olive := Color(0.32, 0.38, 0.26)
	var c_olive_dark := Color(0.22, 0.27, 0.19)
	var c_sandbag := Color(0.66, 0.58, 0.43)
	var c_steel := Color(0.38, 0.42, 0.45)
	var c_white := Color(0.86, 0.86, 0.83)
	var c_red := Color(0.76, 0.18, 0.14)
	var c_rust := Color(0.50, 0.29, 0.19)

	for i in range(anchors.size()):
		var a: Dictionary = anchors[i]
		var tid: String = str(a["id"])
		var base_p: Vector3 = a["local_pos"]
		var yaw: float = float(DA_LON_TARGET_SPECS[i]["yaw"])
		var xf := Transform3D(Basis(Vector3.UP, yaw), base_p)

		if tid == "bunker_coastal":
			# 1. Reinforced Concrete Coastal Pillbox ("Lo Cot Be Tong Ven Doi")
			# Deep foundation apron (extends -2.0m into hill so 0 floating corners!)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.85, 0.0)), Vector3(9.2, 2.1, 7.6), c_conc_dark)
			_add_col_box(col_body, xf * Vector3(0.0, 1.65, 0.0), xf.basis, Vector3(7.4, 3.3, 6.0))
			# Thick bunker walls + beveled roof overhang + dark recessed firing embrasure slit
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, 0.0)), Vector3(7.4, 2.7, 5.8), c_conc)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.05, 0.0)), Vector3(8.2, 0.58, 6.6), c_conc_dark)
			# Dark embrasure firing port facing sea (+Z local)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.88, 2.94)), Vector3(3.6, 0.62, 0.18), Color(0.09, 0.10, 0.11))
			# Tactical red-white live-fire target chevron band on roof & front flank
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.38, 0.0)), Vector3(3.2, 0.10, 3.2), c_white)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.43, 0.0)), Vector3(1.8, 0.08, 1.8), c_red)
			# Curved sandbag parapet revetment around front corners
			for sbi in range(7):
				var sx := lerpf(-4.0, 4.0, float(sbi) / 6.0)
				_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.45, 3.55)), Vector3(1.15, 0.85, 0.72), c_sandbag)
			# Side steel blast door & antenna stub
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.15, -2.94)), Vector3(1.4, 2.1, 0.14), c_steel)
			_st_add_cyl_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(2.8, 4.55, -1.8)), 0.04, 0.06, 2.5, c_steel, 6)

		elif tid == "artillery_saddle":
			# 2. Sandbagged Artillery Emplacement + Dummy Field Gun ("Tran Dia Phao Gia Dinh Yen Ngua")
			# Circular concrete firing pad + deep foundation skirt
			_st_add_cyl_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.75, 0.0)), 5.8, 6.2, 1.9, c_conc_dark, 12)
			_st_add_cyl_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, 0.0)), 5.4, 5.5, 0.22, c_conc, 12)
			_add_col_box(col_body, xf * Vector3(0.0, 0.95, 0.0), xf.basis, Vector3(5.6, 1.9, 5.6))
			# Horseshoe sandbag revetment wall (12 stacked curved blocks leaving rear ammo gap)
			for si in range(11):
				var ang := lerpf(-PI * 0.78, PI * 0.78, float(si) / 10.0)
				var sb_pos := Vector3(sin(ang) * 4.85, 0.92, cos(ang) * 4.85)
				var sb_xf := xf * Transform3D(Basis(Vector3.UP, ang), sb_pos)
				_st_add_box_xf(st, sb_xf, Vector3(2.35, 1.35, 1.05), c_sandbag)
				_st_add_box_xf(st, sb_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.78, 0.0)), Vector3(2.05, 0.42, 0.82), Color(c_sandbag.r * 0.92, c_sandbag.g * 0.92, c_sandbag.b * 0.92))
			# Dummy 130mm Field Artillery Piece: dual wheels, split trails, armored gun shield, elevated long barrel
			var wheel_xf_l := xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-1.35, 0.95, 0.2))
			var wheel_xf_r := xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3( 1.35, 0.95, 0.2))
			_st_add_cyl_xf(st, wheel_xf_l, 0.68, 0.68, 0.34, Color(0.14, 0.15, 0.15), 10)
			_st_add_cyl_xf(st, wheel_xf_r, 0.68, 0.68, 0.34, Color(0.14, 0.15, 0.15), 10)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.05, 0.2)), Vector3(2.5, 0.36, 0.55), c_olive_dark)
			# Sloped armored gun shield
			var sh_xf := xf * Transform3D(Basis(Vector3.RIGHT, -0.26), Vector3(0.0, 1.85, 0.62))
			_st_add_box_xf(st, sh_xf, Vector3(2.25, 1.55, 0.14), c_olive)
			# Elevated gun barrel + recoil cradle pointing toward +Z (elevated ~22 deg)
			var bar_xf := xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.38), Vector3(0.0, 2.62, 2.65))
			_st_add_cyl_xf(st, bar_xf, 0.11, 0.18, 6.2, c_olive_dark, 10)
			# Split carriage trail legs extending aft
			for sx: float in [-1.0, 1.0]:
				var tr_xf := xf * Transform3D(Basis(Vector3.UP, sx * 0.34), Vector3(sx * 1.15, 0.58, -1.95))
				_st_add_box_xf(st, tr_xf, Vector3(0.28, 0.34, 3.8), c_olive)
			# Stacked green military ammo crates inside pit
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-2.6, 0.68, -1.8)), Vector3(1.25, 0.68, 0.82), c_olive)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3( 2.6, 0.68, -1.6)), Vector3(1.25, 0.68, 0.82), c_olive)
			# Target panel marker
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.0)), Vector3(2.2, 0.06, 2.2), c_red)

		elif tid == "radar_summit":
			# 3. Summit Dummy Radar Station ("Tram Radar Gia Dinh Dinh 28m")
			# Anchored concrete pad (extends -2.4m deep into summit!)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -1.0, 0.0)), Vector3(8.4, 2.6, 8.4), c_conc_dark)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.0)), Vector3(8.0, 0.24, 8.0), c_conc)
			_add_col_box(col_body, xf * Vector3(0.0, 3.2, 0.0), xf.basis, Vector3(5.6, 6.4, 5.6))
			# Equipment shelter cabin beside lattice tower
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-2.1, 1.65, -1.6)), Vector3(3.2, 2.4, 3.6), c_olive)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-2.1, 2.92, -1.6)), Vector3(3.5, 0.18, 3.9), c_steel)
			# 4-leg steel open lattice tower (height 7.8m -> tower top at Y ~ 36m MSL!)
			var base_r := 1.85
			var top_r := 1.05
			var tw_h := 7.8
			for lx_s: float in [-1.0, 1.0]:
				for lz_s: float in [-1.0, 1.0]:
					var p0 := xf * Vector3(lx_s * base_r + 1.0, 0.45, lz_s * base_r + 0.6)
					var p1 := xf * Vector3(lx_s * top_r + 1.0, 0.45 + tw_h, lz_s * top_r + 0.6)
					_st_add_strut(st, p0, p1, 0.14, c_steel, 6)
			# Horizontal lattice braces at 3 tiers
			for tier in range(1, 4):
				var fu := float(tier) / 3.0
				var tr := lerpf(base_r, top_r, fu)
				var ty := 0.45 + tw_h * fu
				var c_pts: Array[Vector3] = [
					xf * Vector3(-tr + 1.0, ty, -tr + 0.6),
					xf * Vector3( tr + 1.0, ty, -tr + 0.6),
					xf * Vector3( tr + 1.0, ty,  tr + 0.6),
					xf * Vector3(-tr + 1.0, ty,  tr + 0.6),
				]
				for ci in range(4):
					_st_add_strut(st, c_pts[ci], c_pts[(ci + 1) % 4], 0.08, c_white if tier == 2 else c_red, 6)
			# Upper radar deck + white geodesic radome sphere + dummy lattice parabolic dish
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(1.0, 0.45 + tw_h + 0.18, 0.6)), Vector3(3.1, 0.36, 3.1), c_steel)
			_st_add_sphere_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(1.0, 0.45 + tw_h + 1.75, 0.6)), 1.55, c_white, 10, 6)
			# Aviation obstruction red beacon on radome apex (emissive, 0 dynamic lights!)
			_st_add_cyl(st_emit, xf * Vector3(1.0, 0.45 + tw_h + 3.45, 0.6), 0.18, 0.18, 0.32, Color(1.0, 0.18, 0.12), 8)

		elif tid == "logistics_bay":
			# 4. Corrugated Military Logistics Depot & Fuel Drums ("Kho Hau Can Ven Vinh")
			# Concrete loading apron extending deep into slope
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.75, 0.0)), Vector3(13.6, 1.9, 9.6), c_conc_dark)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.26, 0.0)), Vector3(13.2, 0.18, 9.2), c_conc)
			# Corrugated warehouse depot (9.4m x 3.8m x 6.0m) + pitched roof
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-1.2, 2.22, -0.4)), Vector3(9.4, 3.8, 6.0), c_olive)
			_add_col_box(col_body, xf * Vector3(-1.2, 2.22, -0.4), xf.basis, Vector3(9.4, 4.0, 6.0))
			# Pitched corrugated metal roof slopes
			var r_l := xf * Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(-1.2, 4.55, -1.95))
			var r_r := xf * Transform3D(Basis(Vector3.RIGHT, -0.28), Vector3(-1.2, 4.55, 1.15))
			_st_add_box_xf(st, r_l, Vector3(10.0, 0.22, 3.7), c_steel)
			_st_add_box_xf(st, r_r, Vector3(10.0, 0.22, 3.7), c_steel)
			# Double sliding steel depot doors facing SW bay
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-1.2, 1.85, 2.66)), Vector3(3.4, 2.9, 0.14), c_olive_dark)
			# Red-white tactical target roof panel
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-1.2, 5.12, -0.4)), Vector3(2.8, 0.12, 1.8), c_red)
			# Clustered fuel drums (red & olive) + stacked supply crates on East loading apron
			var drum_offsets: Array[Vector3] = [
				Vector3(4.5, 0.85, -1.8), Vector3(5.35, 0.85, -1.7), Vector3(4.9, 0.85, -0.95),
				Vector3(4.5, 0.85, 0.8), Vector3(5.35, 0.85, 0.9), Vector3(4.9, 1.85, -1.4),
			]
			for di in range(drum_offsets.size()):
				var dcol := c_red if (di % 2 == 0) else c_rust
				_st_add_cyl_xf(st, xf * Transform3D(Basis.IDENTITY, drum_offsets[di]), 0.34, 0.34, 0.98, dcol, 8)
			_st_add_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(4.8, 0.95, 2.4)), Vector3(2.2, 1.25, 1.6), c_sandbag)
			_add_col_box(col_body, xf * Vector3(4.9, 1.1, 0.2), xf.basis, Vector3(2.4, 2.2, 5.2))


static func _build_da_lon_boulders_mm(root: Node3D, anchors: Array[Dictionary]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7102026
	var xforms: Array[Transform3D] = []
	var colors := PackedColorArray()

	var attempts := 0
	while xforms.size() < 142 and attempts < 680:
		attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var rr := sqrt(rng.randf_range(0.08, 0.96))
		var smod := _da_lon_shore_mod(ang)
		var lx := cos(ang) * RX_DA_LON * smod * rr
		var lz := sin(ang) * RZ_DA_LON * smod * rr

		# Keep SW landing bay & jetty corridor clean
		if Vector2(lx + 114.0, lz - 74.0).length() < 28.0:
			continue
		if _is_near_any_anchor(lx, lz, anchors, 4.5):
			continue

		var ly := sample_da_lon_height(lx, lz)
		if ly < -0.25:
			continue

		# Bias larger angular basalt boulders onto steeper ridges, cliffs & canyon walls
		var eps := 2.0
		var gx := sample_da_lon_height(lx + eps, lz) - sample_da_lon_height(lx - eps, lz)
		var gz := sample_da_lon_height(lx, lz + eps) - sample_da_lon_height(lx, lz - eps)
		var slope_len := sqrt(gx * gx + gz * gz) / (2.0 * eps)
		var sc_base := lerpf(1.15, 3.65, clampf(slope_len * 0.85, 0.0, 1.0)) * rng.randf_range(0.68, 1.32)
		var sx := sc_base * rng.randf_range(0.82, 1.35)
		var sy := sc_base * rng.randf_range(0.55, 1.10)
		var sz := sc_base * rng.randf_range(0.82, 1.35)

		var b := Basis.from_euler(Vector3(
			rng.randf_range(-0.35, 0.35),
			rng.randf_range(0.0, TAU),
			rng.randf_range(-0.35, 0.35)
		)).scaled(Vector3(sx, sy, sz))
		# Embed base firmly into slope so zero floating boulders
		xforms.append(Transform3D(b, Vector3(lx, ly + sy * 0.14 - slope_len * 0.45, lz)))

		# Color transition: weathered coastal limestone near shore -> dark volcanic basalt on cliffs/peaks
		var dark_t := _smoothstep(2.5, 16.0, ly)
		var v := rng.randf_range(0.88, 1.12)
		var col := Color(0.58, 0.55, 0.49).lerp(Color(0.24, 0.25, 0.28), dark_t)
		colors.append(Color(clampf(col.r * v, 0.0, 1.0), clampf(col.g * v, 0.0, 1.0), clampf(col.b * v, 0.0, 1.0)))

	WorldBuilderUtils.create_multimesh(root, "DaLonBouldersMM", _get_boulder_mesh(), xforms, false, 2200.0, colors)


static func _build_da_lon_flora_mm(root: Node3D, anchors: Array[Dictionary]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7102099
	var trunk_xf: Array[Transform3D] = []
	var crown_xf: Array[Transform3D] = []
	var crown_col := PackedColorArray()
	var scrub_xf: Array[Transform3D] = []
	var scrub_col := PackedColorArray()

	# ~120 Casuarina (Phi Lao) trees climbing walkable slopes, canyon floor & bay borders
	var attempts := 0
	while trunk_xf.size() < 120 and attempts < 760:
		attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var rr := sqrt(rng.randf_range(0.05, 0.84))
		var smod := _da_lon_shore_mod(ang)
		var lx := cos(ang) * RX_DA_LON * smod * rr
		var lz := sin(ang) * RZ_DA_LON * smod * rr

		# Keep SW jetty, landing beach & all 4 shore targets completely clear
		if Vector2(lx + 114.0, lz - 74.0).length() < 26.0:
			continue
		if _is_near_any_anchor(lx, lz, anchors, 6.2):
			continue

		var ly := sample_da_lon_height(lx, lz)
		if ly < 2.2 or ly > 23.5:
			continue

		# Skip near-vertical rock faces so trees sit naturally on soil slopes
		var eps := 2.0
		var gx := sample_da_lon_height(lx + eps, lz) - sample_da_lon_height(lx - eps, lz)
		var gz := sample_da_lon_height(lx, lz + eps) - sample_da_lon_height(lx, lz - eps)
		var slope_len := sqrt(gx * gx + gz * gz) / (2.0 * eps)
		if slope_len > 0.56:
			continue

		var yaw := rng.randf_range(0.0, TAU)
		var sc := lerpf(1.05, 0.62, _smoothstep(4.0, 22.0, ly)) * rng.randf_range(0.84, 1.18)
		var tilt := Basis.from_euler(Vector3(rng.randf_range(-0.08, 0.08), yaw, rng.randf_range(-0.08, 0.08)))
		var xf := Transform3D(tilt.scaled(Vector3.ONE * sc), Vector3(lx, ly - 0.18, lz))
		trunk_xf.append(xf)
		crown_xf.append(xf)
		crown_col.append(Color(
			rng.randf_range(0.76, 0.98),
			rng.randf_range(0.84, 1.04),
			rng.randf_range(0.72, 0.90)
		))

	# ~90 Hardy coastal scrub bushes clinging to rocky ledges, canyon shoulders & ridges
	attempts = 0
	while scrub_xf.size() < 92 and attempts < 520:
		attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var rr := sqrt(rng.randf_range(0.04, 0.88))
		var smod := _da_lon_shore_mod(ang)
		var lx := cos(ang) * RX_DA_LON * smod * rr
		var lz := sin(ang) * RZ_DA_LON * smod * rr
		if Vector2(lx + 114.0, lz - 74.0).length() < 22.0:
			continue
		if _is_near_any_anchor(lx, lz, anchors, 4.5):
			continue
		var ly := sample_da_lon_height(lx, lz)
		if ly < 1.6 or ly > 27.0:
			continue
		var sx := rng.randf_range(0.95, 2.10)
		var sy := rng.randf_range(0.75, 1.55)
		var sz := rng.randf_range(0.95, 2.10)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sz))
		scrub_xf.append(Transform3D(b, Vector3(lx, ly - 0.12, lz)))
		scrub_col.append(Color(
			rng.randf_range(0.26, 0.40),
			rng.randf_range(0.38, 0.52),
			rng.randf_range(0.20, 0.30)
		))

	if not trunk_xf.is_empty():
		WorldBuilderUtils.create_multimesh(root, "DaLonTreeTrunksMM", _get_phi_lao_trunk_mesh(), trunk_xf, false, 1850.0)
		WorldBuilderUtils.create_multimesh(root, "DaLonTreeCrownsMM", _get_phi_lao_crown_mesh(), crown_xf, false, 1850.0, crown_col)
	if not scrub_xf.is_empty():
		WorldBuilderUtils.create_multimesh(root, "DaLonCoastalScrubMM", _get_scrub_mesh(), scrub_xf, false, 1150.0, scrub_col)


# ==============================================================================
# 2. BUILD DAO DA TAY (CORAL REEF SHOAL & SEA OUTPOST, <= 6 DC)
# ==============================================================================

static func build_da_tay_island(root: Node3D) -> Dictionary:
	# DC #1: Coral reef shelf + bright white coral sandbar terrain + exact CPU ConcavePolygonShape3D
	_build_grid_terrain_and_collider(root, "DaTayTerrain", RX_DA_TAY, RZ_DA_TAY, 62, 46, 1)

	# DC #2 + DC #3: Batched Naval Sea Outpost (Nha Chot Bien) + South Low Wooden Jetty + Emissive Beacons
	var st_struct := SurfaceTool.new()
	st_struct.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_emit := SurfaceTool.new()
	st_emit.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_body := StaticBody3D.new()
	col_body.name = "DaTayStructuresColliders"
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	root.add_child(col_body)

	_append_da_tay_outpost_and_jetty(st_struct, st_emit, col_body)
	_commit_vc_mesh(root, "DaTayOutpostAndJetty", st_struct, _get_struct_mat())
	_commit_vc_mesh(root, "DaTayBeaconsEmissive", st_emit, _get_emissive_mat())

	# DC #4: Waving Vietnam National Flag on the Sea Outpost flag mast (no_batch)
	var flag_piv := Node3D.new()
	flag_piv.name = "DaTayOutpostFlag"
	flag_piv.position = Vector3(11.5, 2.75 + 11.4, 2.0)
	flag_piv.set_meta("no_batch", true)
	root.add_child(flag_piv)
	WorldBuilderUtils.add_vietnam_flag(flag_piv, Vector3(1.55, 0.0, 0.0), 3.0, 2.0, false)

	# DC #5 + DC #6: Coral Reef Rocks & Hardy Coastal Bushes (2 DC -> 6 DC total!)
	_build_da_tay_props_mm(root)

	return {
		"id": "da_tay",
		"name": "Đảo Đá Tây",
		"center": POS_DA_TAY,
		"rx": RX_DA_TAY,
		"rz": RZ_DA_TAY,
		"landing_pos": LANDING_DA_TAY,
		"approach_xz": APPROACH_DA_TAY,
		"shore_targets": [],
		"beam_pivot": null,
	}


static func _color_da_tay_vertex(lx: float, ly: float, lz: float, _normal: Vector3) -> Color:
	var n := 0.5 + 0.5 * sin(lx * 0.07 + lz * 0.05) * cos(lz * 0.08 - lx * 0.04)
	var c_reef_deep := Color(0.68, 0.66, 0.55)
	var c_reef_bright := Color(0.88, 0.85, 0.74)
	var c_wet_sand := Color(0.72, 0.68, 0.58)
	var c_white_sand := Color(0.90, 0.87, 0.78)
	var c_scrub_tint := Color(0.66, 0.70, 0.52)

	var col: Color
	if ly < -2.6:
		col = c_reef_deep.lerp(c_reef_bright, _smoothstep(-4.8, -2.6, ly))
	elif ly < -0.35:
		col = c_reef_bright.lerp(c_wet_sand, _smoothstep(-2.6, -0.35, ly))
	elif ly < 1.25:
		col = c_wet_sand.lerp(c_white_sand, _smoothstep(-0.35, 1.25, ly))
	else:
		# Subtle sparse coastal grass/moss patches near center sandbar, crisp white coral sand elsewhere
		var patch := _smoothstep(0.60, 0.88, n) * _smoothstep(1.85, 2.65, ly)
		col = c_white_sand.lerp(c_scrub_tint, patch * 0.45)

	var tint := lerpf(0.95, 1.05, n)
	return Color(clampf(col.r * tint, 0.0, 1.0), clampf(col.g * tint, 0.0, 1.0), clampf(col.b * tint, 0.0, 1.0))


static func _append_da_tay_outpost_and_jetty(st: SurfaceTool, st_emit: SurfaceTool, col_body: StaticBody3D) -> void:
	var c_conc := Color(0.72, 0.73, 0.70)
	var c_conc_dark := Color(0.50, 0.52, 0.51)
	var c_cream := Color(0.88, 0.84, 0.75)
	var c_white := Color(0.86, 0.87, 0.85)
	var c_roof := Color(0.68, 0.24, 0.16)
	var c_shutter := Color(0.20, 0.42, 0.34)
	var c_glass := Color(0.14, 0.25, 0.34)
	var c_solar := Color(0.14, 0.22, 0.38)
	var c_steel := Color(0.66, 0.70, 0.74)
	var c_timber := Color(0.52, 0.37, 0.24)
	var c_timber_dark := Color(0.36, 0.25, 0.16)
	var c_yellow := Color(0.82, 0.64, 0.16)
	var c_rubber := Color(0.13, 0.14, 0.15)

	# --- 1. Naval Sea Outpost ("Nha Chot Bien") at local (0.0, 2.75, -6.0) ---
	var gy := 2.75
	var ox := 0.0
	var oz := -6.0
	# Elevated reinforced concrete plinth & 12 coastal stilts (deck top at Y = gy + 1.35 = 4.10m)
	var deck_y := gy + 1.35
	_st_add_box(st, Vector3(ox, deck_y - 0.22, oz), Vector3(15.2, 0.44, 11.4), c_conc)
	_add_col_box(col_body, Vector3(ox, deck_y - 0.22, oz), Basis.IDENTITY, Vector3(15.2, 0.44, 11.4))
	for px_i in range(4):
		var px := ox + lerpf(-6.6, 6.6, float(px_i) / 3.0)
		for pz_i in range(3):
			var pz := oz + lerpf(-4.8, 4.8, float(pz_i) / 2.0)
			_st_add_box(st, Vector3(px, gy + 0.35, pz), Vector3(0.55, 2.2, 0.55), c_conc_dark)
	# Perimeter veranda handrail posts (leaving South stair entry gap x in [-1.5..+1.5])
	for sx: float in [-7.4, 7.4]:
		_st_add_box(st, Vector3(ox + sx, deck_y + 0.92, oz), Vector3(0.10, 0.08, 11.0), c_white)
		for ri in range(5):
			var rz := oz + lerpf(-5.3, 5.3, float(ri) / 4.0)
			_st_add_box(st, Vector3(ox + sx, deck_y + 0.48, rz), Vector3(0.09, 0.96, 0.09), c_white)
	_st_add_box(st, Vector3(ox, deck_y + 0.92, oz - 5.5), Vector3(14.8, 0.08, 0.10), c_white)
	_st_add_box(st, Vector3(ox - 4.45, deck_y + 0.92, oz + 5.5), Vector3(5.9, 0.08, 0.10), c_white)
	_st_add_box(st, Vector3(ox + 4.45, deck_y + 0.92, oz + 5.5), Vector3(5.9, 0.08, 0.10), c_white)
	# Smooth South entry steps from sandbar (gy = 2.75m) up onto veranda deck (deck_y = 4.10m)
	_append_flush_ramp_to_st(st, col_body, Vector3(ox, gy, oz + 8.6), Vector3(ox, deck_y, oz + 5.7), 2.8, 0.24, c_conc)

	# Outpost main cabin block (11.6m x 4.2m x 7.6m) with white corner pilasters & trim
	_st_add_box(st, Vector3(ox, deck_y + 2.10, oz - 0.5), Vector3(11.6, 4.2, 7.6), c_cream)
	_add_col_box(col_body, Vector3(ox, deck_y + 2.10, oz - 0.5), Basis.IDENTITY, Vector3(11.6, 4.2, 7.6))
	_st_add_box(st, Vector3(ox, deck_y + 4.22, oz - 0.5), Vector3(12.0, 0.24, 8.0), c_white)
	for sx: float in [-5.8, 5.8]:
		for sz: float in [-4.3, 3.3]:
			_st_add_box(st, Vector3(ox + sx, deck_y + 2.10, oz + sz), Vector3(0.28, 4.2, 0.28), c_white)
	# South entrance door + flanking shuttered windows
	_st_add_box(st, Vector3(ox, deck_y + 1.25, oz + 3.34), Vector3(1.65, 2.45, 0.12), c_timber_dark)
	for wx: float in [-3.4, 3.4]:
		_st_add_box(st, Vector3(ox + wx, deck_y + 2.05, oz + 3.34), Vector3(1.55, 1.35, 0.10), c_glass)
		_st_add_box(st, Vector3(ox + wx - 1.02, deck_y + 2.05, oz + 3.36), Vector3(0.45, 1.35, 0.08), c_shutter)
		_st_add_box(st, Vector3(ox + wx + 1.02, deck_y + 2.05, oz + 3.36), Vector3(0.45, 1.35, 0.08), c_shutter)
		_st_add_box(st, Vector3(ox + wx, deck_y + 2.05, oz - 4.34), Vector3(1.55, 1.35, 0.10), c_glass)

	# Red-tiled hipped Vietnamese coastal roof (4 sloped faces built cleanly)
	var roof_y := deck_y + 4.34
	var rh := 2.15
	var hx := 6.65
	var hz := 4.65
	var rx_r := 2.4
	var r_w := Vector3(ox - rx_r, roof_y + rh, oz - 0.5)
	var r_e := Vector3(ox + rx_r, roof_y + rh, oz - 0.5)
	var c_nw := Vector3(ox - hx, roof_y, oz - 0.5 - hz)
	var c_ne := Vector3(ox + hx, roof_y, oz - 0.5 - hz)
	var c_se := Vector3(ox + hx, roof_y, oz - 0.5 + hz)
	var c_sw := Vector3(ox - hx, roof_y, oz - 0.5 + hz)
	_st_add_quad_vc(st, r_w, r_e, c_se, c_sw, Vector3(0.0, hz, rh), c_roof)
	_st_add_quad_vc(st, r_e, r_w, c_nw, c_ne, Vector3(0.0, hz, -rh), c_roof)
	_st_add_tri_vc(st, r_e, c_ne, c_se, Vector3(rh, hx - rx_r, 0.0), c_roof)
	_st_add_tri_vc(st, r_w, c_sw, c_nw, Vector3(-rh, hx - rx_r, 0.0), c_roof)
	_st_add_box(st, Vector3(ox, roof_y - 0.08, oz - 0.5), Vector3(hx * 2.0 - 0.1, 0.16, hz * 2.0 - 0.1), c_white)

	# Rooftop radar dome pedestal + tilted solar panel array + stainless water tank
	_st_add_box(st, Vector3(ox + 3.6, roof_y + 1.25, oz - 1.2), Vector3(1.5, 2.1, 1.5), c_white)
	_st_add_sphere_xf(st, Transform3D(Basis.IDENTITY, Vector3(ox + 3.6, roof_y + 3.05, oz - 1.2)), 1.05, c_white, 10, 6)
	_st_add_cyl(st_emit, Vector3(ox + 3.6, roof_y + 4.25, oz - 1.2), 0.12, 0.12, 0.22, Color(1.0, 0.22, 0.14), 8)
	# 2 tilted solar panels on sandbar rack East of outpost
	for spi in range(2):
		var sp_xf := Transform3D(Basis(Vector3.RIGHT, 0.34), Vector3(ox - 10.5, gy + 1.45, oz + float(spi) * 3.2 - 1.6))
		_st_add_box_xf(st, sp_xf, Vector3(3.6, 0.12, 2.2), c_solar)
		_st_add_cyl(st, Vector3(ox - 10.5, gy + 0.72, oz + float(spi) * 3.2 - 1.6), 0.12, 0.14, 1.5, c_steel, 8)
	# Stainless water tank beside West veranda
	_st_add_cyl_xf(st, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(ox - 5.2, gy + 1.95, oz + 7.2)), 0.65, 0.65, 2.1, c_steel, 10)

	# Sovereignty Flagpole plinth & mast at (11.5, gy, 2.0) supporting DaTayOutpostFlag
	_st_add_box(st, Vector3(11.5, gy + 0.25, 2.0), Vector3(2.8, 0.50, 2.8), c_conc)
	_st_add_cyl(st, Vector3(11.5, gy + 6.45, 2.0), 0.08, 0.14, 12.6, c_steel, 8)
	_st_add_cyl(st, Vector3(11.5, gy + 12.82, 2.0), 0.16, 0.16, 0.18, c_yellow, 8)

	# --- 2. South Low Wooden Landing Jetty covering local (0.0, 2.15, 62.0) ---
	# Runs x in [-3.4, +3.4], z in [44.0, 72.0] (length 28m), top strictly Y = 2.15m!
	var j_y := 2.15
	var j_z0 := 44.0
	var j_z1 := 72.0
	var j_cz := (j_z0 + j_z1) * 0.5
	var j_len := j_z1 - j_z0
	var j_w := 6.8

	# Concrete/timber deck & longitudinal stringers
	_st_add_box(st, Vector3(0.0, j_y - 0.18, j_cz), Vector3(j_w, 0.36, j_len), c_timber)
	_st_add_box(st, Vector3(-2.95, j_y - 0.44, j_cz), Vector3(0.32, 0.26, j_len), c_timber_dark)
	_st_add_box(st, Vector3( 2.95, j_y - 0.44, j_cz), Vector3(0.32, 0.26, j_len), c_timber_dark)
	_add_col_box(col_body, Vector3(0.0, j_y - 0.20, j_cz), Basis.IDENTITY, Vector3(j_w, 0.40, j_len))

	# Timber/concrete pilings rooted down into the shallow coral lagoon
	for pi in range(7):
		var pz := lerpf(j_z0 + 1.0, j_z1 - 1.0, float(pi) / 6.0)
		for sx: float in [-2.95, 2.95]:
			_st_add_cyl(st, Vector3(sx, j_y - 2.30, pz), 0.22, 0.26, 4.4, c_timber_dark, 8)
		_st_add_box(st, Vector3(0.0, j_y - 0.52, pz), Vector3(j_w - 0.2, 0.22, 0.28), c_timber_dark)
	# Mooring bollards & fenders along both jetty edges
	for bi in range(4):
		var bz := lerpf(j_z0 + 4.0, j_z1 - 2.5, float(bi) / 3.0)
		for sx: float in [-1.0, 1.0]:
			_st_add_cyl(st, Vector3(sx * 3.05, j_y + 0.26, bz), 0.15, 0.18, 0.52, c_yellow, 8)
			_st_add_box(st, Vector3(sx * 3.52, 1.15, bz), Vector3(0.28, 1.45, 0.64), c_rubber)

	# Shoreward wooden ramp connecting jetty North end (z = 44.0, Y = 2.15m) onto dry sandbar (z = 38.0, Y = 2.45m)
	var sb_y := sample_da_tay_height(0.0, 38.0)
	_append_flush_ramp_to_st(st, col_body, Vector3(0.0, j_y, j_z0), Vector3(0.0, sb_y - 0.02, 38.0), j_w - 0.4, 0.24, c_timber)

	# Walkable water-access steps dipping from jetty South end (z = 72.0, Y = 2.15m) into lagoon (Y = -0.35m -> -1.45m collider!)
	var sw := 3.4
	var st_z0 := j_z1
	var st_z1 := j_z1 + 6.2
	var st_z_toe := j_z1 + 8.8
	const DT_STEPS := 9
	for si in range(DT_STEPS):
		var u0 := float(si) / float(DT_STEPS)
		var u1 := float(si + 1) / float(DT_STEPS)
		var sy := lerpf(j_y, -0.35, u1)
		var sz_c := lerpf(st_z0, st_z1, (u0 + u1) * 0.5)
		var td := (st_z1 - st_z0) / float(DT_STEPS) + 0.08
		_st_add_box(st, Vector3(0.0, sy - 0.30, sz_c), Vector3(sw, 0.60, td), c_timber)
		if si < DT_STEPS - 2:
			_st_add_box(st, Vector3(0.0, sy + 0.015, sz_c + td * 0.38), Vector3(sw - 0.16, 0.03, 0.09), c_yellow)
	_append_visual_ramp_to_st(st, Vector3(0.0, -1.45, st_z_toe), Vector3(0.0, -0.35, st_z1), sw, 0.22, c_timber_dark)
	_add_flush_collider_ramp(col_body, Vector3(0.0, -1.45, st_z_toe), Vector3(0.0, j_y, st_z0), sw + 0.15, 0.26)

	# Jetty head green navigation beacon (emissive, 0 dynamic lights!)
	_st_add_cyl(st, Vector3(2.85, j_y + 1.45, j_z1 - 0.9), 0.14, 0.18, 2.9, c_white, 8)
	_st_add_cyl(st_emit, Vector3(2.85, j_y + 3.05, j_z1 - 0.9), 0.20, 0.20, 0.34, Color(0.16, 1.0, 0.45), 8)


static func _build_da_tay_props_mm(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7103011
	var rock_xf: Array[Transform3D] = []
	var rock_col := PackedColorArray()
	var bush_xf: Array[Transform3D] = []
	var bush_col := PackedColorArray()

	# ~76 coral reef heads & tide-line boulders across shallow shelf & sandbar edge
	for i in range(95):
		if rock_xf.size() >= 76:
			break
		var ang := (float(i) / 95.0) * TAU + rng.randf_range(-0.04, 0.04)
		var rr := rng.randf_range(0.60, 1.26)
		var smod := _da_tay_shore_mod(ang)
		var lx := cos(ang) * RX_DA_TAY * smod * rr
		var lz := sin(ang) * RZ_DA_TAY * smod * rr
		# Keep South landing jetty & approach channel clear!
		if lz > 34.0 and absf(lx) < 16.0:
			continue
		var ly := sample_da_tay_height(lx, lz)
		var sx := rng.randf_range(0.75, 2.35)
		var sy := rng.randf_range(0.42, 1.15)
		var sz := rng.randf_range(0.75, 2.25)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))).scaled(Vector3(sx, sy, sz))
		rock_xf.append(Transform3D(b, Vector3(lx, ly + sy * 0.12, lz)))
		# Sun-bleached coral limestone above water, muted reef-ochre/olive coral heads underwater
		var sub_t := _smoothstep(0.2, -1.8, ly)
		var col := Color(0.84, 0.80, 0.70).lerp(Color(0.58, 0.56, 0.42), sub_t)
		var v := rng.randf_range(0.90, 1.08)
		rock_col.append(Color(clampf(col.r * v, 0.0, 1.0), clampf(col.g * v, 0.0, 1.0), clampf(col.b * v, 0.0, 1.0)))

	# ~48 hardy coastal bushes on emerged sandbar (clear of outpost & South walkway/jetty)
	var attempts := 0
	while bush_xf.size() < 48 and attempts < 300:
		attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var rr := sqrt(rng.randf_range(0.06, 0.58))
		var smod := _da_tay_shore_mod(ang)
		var lx := cos(ang) * RX_DA_TAY * smod * rr
		var lz := sin(ang) * RZ_DA_TAY * smod * rr
		if absf(lx) < 13.0 and lz > -16.0 and lz < 7.0:
			continue
		if absf(lx) < 7.5 and lz >= 6.0:
			continue
		var ly := sample_da_tay_height(lx, lz)
		if ly < 1.35:
			continue
		var sx := rng.randf_range(0.90, 1.95)
		var sy := rng.randf_range(0.68, 1.35)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sx))
		bush_xf.append(Transform3D(b, Vector3(lx, ly - 0.10, lz)))
		bush_col.append(Color(rng.randf_range(0.25, 0.36), rng.randf_range(0.42, 0.56), rng.randf_range(0.20, 0.30)))

	WorldBuilderUtils.create_multimesh(root, "DaTayCoralRocksMM", _get_coral_rock_mesh(), rock_xf, false, 1500.0, rock_col)
	WorldBuilderUtils.create_multimesh(root, "DaTayCoastalBushesMM", _get_scrub_mesh(), bush_xf, false, 1200.0, bush_col)


# ==============================================================================
# 3. BUILD DAO AN BANG (ROCKY CRAG & ANTIQUE STONE LIGHTHOUSE, <= 6 DC)
# ==============================================================================

static func build_an_bang_island(root: Node3D) -> Dictionary:
	# DC #1: Stepped 14m basalt crag + North white-sand landing beach + exact CPU ConcavePolygonShape3D
	_build_grid_terrain_and_collider(root, "AnBangTerrain", RX_AN_BANG, RZ_AN_BANG, 64, 50, 2)

	# DC #2 + DC #3: Batched 18m Antique Stone Lighthouse + North Stone Landing Ramp/Steps + Emissive Lantern
	var st_struct := SurfaceTool.new()
	st_struct.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_emit := SurfaceTool.new()
	st_emit.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_body := StaticBody3D.new()
	col_body.name = "AnBangStructuresColliders"
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	root.add_child(col_body)

	var lantern_local_pos := _append_an_bang_lighthouse_and_landing(st_struct, st_emit, col_body)
	_commit_vc_mesh(root, "AnBangLighthouseAndLanding", st_struct, _get_struct_mat())
	_commit_vc_mesh(root, "AnBangLanternEmissive", st_emit, _get_emissive_mat())

	# DC #4: Rotating unshaded volumetric light beam (1 merged dual-cone ArrayMesh, no_batch = true)
	var beam_pivot := _build_an_bang_beam_pivot(root, lantern_local_pos)

	# DC #5 + DC #6: ~95 Basalt Crag Boulders + ~65 Hardy Coastal Scrub Bushes (2 DC -> 6 DC total!)
	_build_an_bang_props_mm(root)

	return {
		"id": "an_bang",
		"name": "Đảo An Bang",
		"center": POS_AN_BANG,
		"rx": RX_AN_BANG,
		"rz": RZ_AN_BANG,
		"landing_pos": LANDING_AN_BANG,
		"approach_xz": APPROACH_AN_BANG,
		"shore_targets": [],
		"beam_pivot": beam_pivot,
	}


static func _color_an_bang_vertex(lx: float, ly: float, lz: float, normal: Vector3) -> Color:
	var slope := 1.0 - clampf(normal.y, 0.0, 1.0)
	var n := 0.5 + 0.5 * sin(lx * 0.08 + lz * 0.06) * cos(lz * 0.09 - lx * 0.05)

	var c_sub := Color(0.76, 0.72, 0.62)
	var c_wet_sand := Color(0.64, 0.59, 0.49)
	var c_white_sand := Color(0.87, 0.82, 0.70)
	var c_basalt_dark := Color(0.22, 0.23, 0.25)
	var c_basalt_mid := Color(0.36, 0.35, 0.33)
	var c_moss_scrub := Color(0.28, 0.38, 0.22)

	var north_cove := (1.0 - _smoothstep(14.0, 34.0, absf(lx))) * _smoothstep(-16.0, -44.0, lz)
	var col: Color
	if ly < -0.45:
		col = c_sub.lerp(c_wet_sand, _smoothstep(-2.0, -0.45, ly))
	elif ly < 2.65 and north_cove > 0.25:
		col = c_wet_sand.lerp(c_white_sand, _smoothstep(-0.25, 1.55, ly))
		col = col.lerp(c_basalt_mid, (1.0 - north_cove) * 0.75)
	else:
		# Rugged stepped dark basalt crag with weathered olive moss on flatter terrace tops
		var terrace_veg := _smoothstep(0.18, 0.04, slope) * _smoothstep(1.8, 5.0, ly)
		var band := 0.5 + 0.5 * sin(ly * 1.65)
		var rock_c := c_basalt_dark.lerp(c_basalt_mid, band * 0.65 + n * 0.35)
		col = rock_c.lerp(c_moss_scrub, terrace_veg * 0.58)

	var tint := lerpf(0.92, 1.08, n)
	return Color(clampf(col.r * tint, 0.0, 1.0), clampf(col.g * tint, 0.0, 1.0), clampf(col.b * tint, 0.0, 1.0))


static func _append_an_bang_lighthouse_and_landing(st: SurfaceTool, st_emit: SurfaceTool, col_body: StaticBody3D) -> Vector3:
	var c_stone_light := Color(0.74, 0.71, 0.64)
	var c_stone_dark := Color(0.46, 0.44, 0.40)
	var c_ochre := Color(0.68, 0.48, 0.30)
	var c_terracotta := Color(0.58, 0.24, 0.17)
	var c_iron := Color(0.20, 0.23, 0.25)
	var c_copper := Color(0.24, 0.44, 0.38)  # Oxidized antique sea-copper dome
	var c_brass := Color(0.78, 0.64, 0.24)
	var c_wood := Color(0.38, 0.25, 0.16)
	var c_yellow := Color(0.80, 0.64, 0.18)

	# --- 1. 18m Antique Stone Lighthouse on South-Center 13.8m Rocky Knoll at (0.0, 13.80, +16.0) ---
	var lh_x := 0.0
	var lh_z := 16.0
	var base_y := 13.80

	# Deep stone masonry bastion foundation (sinks -3.2m into crag so ZERO floating gaps!)
	_st_add_cyl(st, Vector3(lh_x, base_y - 1.30, lh_z), 5.4, 6.1, 3.2, c_stone_dark, 12)
	_st_add_box(st, Vector3(lh_x, base_y + 0.35, lh_z), Vector3(8.6, 0.70, 8.6), c_stone_dark)
	_add_col_box(col_body, Vector3(lh_x, base_y + 1.9, lh_z), Basis.IDENTITY, Vector3(7.6, 3.8, 7.6))

	# Weathered antique stone keeper's base cottage (height 3.4m) with North-facing doorway toward trail
	_st_add_box(st, Vector3(lh_x, base_y + 2.25, lh_z), Vector3(7.4, 3.3, 7.4), c_stone_light)
	_st_add_box(st, Vector3(lh_x, base_y + 4.02, lh_z), Vector3(8.0, 0.28, 8.0), c_terracotta)
	# Recessed arched wooden doorway facing North (-Z toward approaching trail)
	_st_add_box(st, Vector3(lh_x, base_y + 1.75, lh_z - 3.74), Vector3(1.45, 2.25, 0.16), c_wood)
	_st_add_box(st, Vector3(lh_x, base_y + 2.95, lh_z - 3.76), Vector3(1.80, 0.24, 0.22), c_stone_dark)
	# Small deep-set keeper's windows on E/W/S
	_st_add_box(st, Vector3(lh_x + 3.74, base_y + 2.20, lh_z), Vector3(0.14, 1.15, 0.95), c_iron)
	_st_add_box(st, Vector3(lh_x - 3.74, base_y + 2.20, lh_z), Vector3(0.14, 1.15, 0.95), c_iron)
	_st_add_box(st, Vector3(lh_x, base_y + 2.20, lh_z + 3.74), Vector3(0.95, 1.15, 0.14), c_iron)

	# Tapered 11.4m Antique Weathered Stone Masonry Shaft (base_y + 4.0 -> base_y + 15.4m, 5 stone bands!)
	var shaft_y0 := base_y + 4.0
	var band_h := 2.28
	var band_cols: Array[Color] = [c_stone_light, c_ochre, c_stone_light, c_terracotta, c_stone_light]
	for bi in range(5):
		var yc := shaft_y0 + (float(bi) + 0.5) * band_h
		var r_bot := lerpf(2.85, 1.78, float(bi) / 5.0)
		var r_top := lerpf(2.85, 1.78, float(bi + 1) / 5.0)
		_st_add_cyl(st, Vector3(lh_x, yc, lh_z), r_top, r_bot, band_h, band_cols[bi], 14)
		# Small stone stairwell slit windows on N & S faces
		var rm := (r_bot + r_top) * 0.5 + 0.04
		_st_add_box(st, Vector3(lh_x, yc, lh_z - rm), Vector3(0.32, 0.78, 0.08), c_iron)
		_st_add_box(st, Vector3(lh_x, yc, lh_z + rm), Vector3(0.32, 0.78, 0.08), c_iron)
	_add_col_box(col_body, Vector3(lh_x, shaft_y0 + 5.7, lh_z), Basis.IDENTITY, Vector3(4.6, 11.4, 4.6))

	# Corbeled stone observation gallery deck (base_y + 15.6m) + wrought-iron railing stanchions & handrail
	var gal_y := base_y + 15.55
	_st_add_cyl(st, Vector3(lh_x, gal_y - 0.15, lh_z), 2.55, 1.88, 0.55, c_stone_dark, 14)
	_st_add_cyl(st, Vector3(lh_x, gal_y + 0.18, lh_z), 2.58, 2.58, 0.14, c_iron, 14)
	const RAIL_SEGS := 12
	for ri in range(RAIL_SEGS):
		var a0 := (float(ri) / float(RAIL_SEGS)) * TAU
		var a1 := (float(ri + 1) / float(RAIL_SEGS)) * TAU
		var p0 := Vector3(lh_x + cos(a0) * 2.42, gal_y + 1.15, lh_z + sin(a0) * 2.42)
		var p1 := Vector3(lh_x + cos(a1) * 2.42, gal_y + 1.15, lh_z + sin(a1) * 2.42)
		_st_add_cyl(st, Vector3(p0.x, gal_y + 0.68, p0.z), 0.045, 0.045, 0.96, c_iron, 6)
		_st_add_strut(st, p0, p1, 0.05, c_iron, 6)

	# Lantern Room (center at base_y + 16.95 = 30.75m MSL!): emissive warm glass + 8 iron mullions + oxidized copper cupola
	var lantern_y := base_y + 16.95
	_st_add_cyl(st_emit, Vector3(lh_x, lantern_y, lh_z), 1.46, 1.46, 2.35, Color(1.0, 0.90, 0.58), 14)
	for mi in range(8):
		var a := (float(mi) / 8.0) * TAU
		_st_add_box(st, Vector3(lh_x + cos(a) * 1.49, lantern_y, lh_z + sin(a) * 1.49), Vector3(0.08, 2.38, 0.08), c_iron)
	# Oxidized antique copper dome + brass spire finial (total lighthouse height ~19.8m above 13.8m knoll!)
	_st_add_cyl(st, Vector3(lh_x, lantern_y + 1.85, lh_z), 0.26, 1.92, 1.55, c_copper, 14)
	_st_add_cyl(st, Vector3(lh_x, lantern_y + 3.25, lh_z), 0.04, 0.08, 1.45, c_brass, 8)

	# --- 2. North Stone Landing Apron & Walkable Water Steps covering local (0.0, 2.10, -54.0) ---
	var land_y := 2.10
	# Solid stone landing platform (x in [-5.4, +5.4], z in [-58.0, -49.5], top strictly Y = 2.10m!)
	_st_add_box(st, Vector3(0.0, land_y - 0.65, -53.75), Vector3(10.8, 1.30, 8.5), c_stone_light)
	_add_col_box(col_body, Vector3(0.0, land_y - 0.65, -53.75), Basis.IDENTITY, Vector3(10.8, 1.30, 8.5))
	# Low flanking stone bollards on apron corners
	for sx: float in [-4.7, 4.7]:
		_st_add_cyl(st, Vector3(sx, land_y + 0.34, -57.2), 0.20, 0.24, 0.68, c_stone_dark, 8)
		_st_add_cyl(st, Vector3(sx, land_y + 0.72, -57.2), 0.21, 0.21, 0.08, c_yellow, 8)

	# Flush South beach transition ramp from landing apron (z = -49.5, Y = 2.10m) onto North sand beach (z = -45.5)
	var beach_y := sample_an_bang_height(0.0, -45.5)
	_append_flush_ramp_to_st(st, col_body, Vector3(0.0, land_y, -49.5), Vector3(0.0, beach_y - 0.03, -45.5), 8.2, 0.28, c_stone_light)

	# Walkable North Stone Landing Steps descending into calm North cove (z = -58.0 -> -66.8, Y = 2.10m -> -0.40m, collider to -1.45m!)
	var step_w := 6.2
	const AB_STEPS := 9
	for si in range(AB_STEPS):
		var u0 := float(si) / float(AB_STEPS)
		var u1 := float(si + 1) / float(AB_STEPS)
		var sy := lerpf(land_y, -0.40, u1)
		var sz_c := lerpf(-58.0, -66.8, (u0 + u1) * 0.5)
		var td := (66.8 - 58.0) / float(AB_STEPS) + 0.08
		_st_add_box(st, Vector3(0.0, sy - 0.45, sz_c), Vector3(step_w, 0.90, td), c_stone_dark if (si % 2 == 0) else c_stone_light)
		if si < AB_STEPS - 2:
			_st_add_box(st, Vector3(0.0, sy + 0.015, sz_c - td * 0.38), Vector3(step_w - 0.24, 0.03, 0.09), c_yellow)
	_append_visual_ramp_to_st(st, Vector3(0.0, -1.45, -70.6), Vector3(0.0, -0.40, -66.8), step_w, 0.26, c_stone_dark)
	_add_flush_collider_ramp(col_body, Vector3(0.0, -1.45, -70.6), Vector3(0.0, land_y, -58.0), step_w + 0.2, 0.28)

	# Subtle stone trail curb markers guiding the walk up from North beach to the Antique Lighthouse
	for ti in range(7):
		var tz := lerpf(-41.0, 5.0, float(ti) / 6.0)
		var ty := sample_an_bang_height(2.4, tz)
		_st_add_box(st, Vector3(2.4, ty + 0.22, tz), Vector3(0.36, 0.55, 0.36), c_stone_light)
		_st_add_box(st, Vector3(2.4, ty + 0.52, tz), Vector3(0.38, 0.08, 0.38), c_ochre)

	# North landing green beacon post (emissive, 0 dynamic lights!)
	_st_add_cyl(st, Vector3(-4.6, land_y + 1.50, -57.2), 0.14, 0.20, 3.0, c_stone_light, 8)
	_st_add_cyl(st_emit, Vector3(-4.6, land_y + 3.16, -57.2), 0.20, 0.20, 0.34, Color(0.16, 1.0, 0.46), 8)

	return Vector3(lh_x, lantern_y, lh_z)


static func _build_an_bang_beam_pivot(root: Node3D, lantern_local_pos: Vector3) -> Node3D:
	var beam_pivot := Node3D.new()
	beam_pivot.name = "AnBangBeamPivot"
	beam_pivot.position = lantern_local_pos
	beam_pivot.set_meta("no_batch", true)
	root.add_child(beam_pivot)

	if _cached_beam_shader == null:
		_cached_beam_shader = Shader.new()
		_cached_beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.90, 0.62, 0.22);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.55) * smoothstep(0.0, 0.08, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = _cached_beam_shader

	# Merge both opposing volumetric light cones into 1 single ArrayMesh (1 DC total!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SEGS := 14
	const RINGS := 3
	var r_near := 0.55
	var r_far := 14.5
	var b_len := 155.0

	for side_dir: float in [-1.0, 1.0]:
		var pitch_drop := -0.06
		for ri in range(RINGS):
			var v0 := float(ri) / float(RINGS)
			var v1 := float(ri + 1) / float(RINGS)
			var x0 := side_dir * lerpf(1.2, b_len, v0)
			var x1 := side_dir * lerpf(1.2, b_len, v1)
			var y0 := pitch_drop * lerpf(0.0, b_len, v0)
			var y1 := pitch_drop * lerpf(0.0, b_len, v1)
			var rad0 := lerpf(r_near, r_far, v0)
			var rad1 := lerpf(r_near, r_far, v1)
			for si in range(SEGS):
				var a0 := (float(si) / float(SEGS)) * TAU
				var a1 := (float(si + 1) / float(SEGS)) * TAU
				var n0 := Vector3(0.0, cos(a0), sin(a0))
				var n1 := Vector3(0.0, cos(a1), sin(a1))
				var p00 := Vector3(x0, y0 + n0.y * rad0, n0.z * rad0)
				var p10 := Vector3(x0, y0 + n1.y * rad0, n1.z * rad0)
				var p11 := Vector3(x1, y1 + n1.y * rad1, n1.z * rad1)
				var p01 := Vector3(x1, y1 + n0.y * rad1, n0.z * rad1)
				var u0 := float(si) / float(SEGS)
				var u1 := float(si + 1) / float(SEGS)
				st.set_normal(n0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_normal(n1); st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
				st.set_normal(n1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_normal(n0); st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
				st.set_normal(n1); st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)
				st.set_normal(n0); st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)

	var mesh := st.commit()
	mesh.surface_set_material(0, beam_mat)
	var mi := MeshInstance3D.new()
	mi.name = "AnBangDualBeamMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	beam_pivot.add_child(mi)
	return beam_pivot


static func _build_an_bang_props_mm(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7104021
	var rock_xf: Array[Transform3D] = []
	var rock_col := PackedColorArray()
	var scrub_xf: Array[Transform3D] = []
	var scrub_col := PackedColorArray()

	# ~95 Angular Dark Basalt Boulders & Sea-Stacks around crag cliffs & shoreline
	var attempts := 0
	while rock_xf.size() < 95 and attempts < 460:
		attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var rr := sqrt(rng.randf_range(0.14, 0.96))
		var smod := _an_bang_shore_mod(ang)
		var lx := cos(ang) * RX_AN_BANG * smod * rr
		var lz := sin(ang) * RZ_AN_BANG * smod * rr
		# Keep North sandy landing beach, stone apron, trail corridor & lighthouse terrace clear!
		if absf(lx) < 12.5 and lz < -28.0:
			continue
		if absf(lx) < 6.5 and lz >= -48.0 and lz <= 22.0:
			continue
		if Vector2(lx, lz - 16.0).length() < 9.5:
			continue
		var ly := sample_an_bang_height(lx, lz)
		if ly < -0.5:
			continue
		var sc := rng.randf_range(0.95, 2.95)
		var sx := sc * rng.randf_range(0.82, 1.32)
		var sy := sc * rng.randf_range(0.65, 1.25)
		var sz := sc * rng.randf_range(0.82, 1.32)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.0, TAU), rng.randf_range(-0.3, 0.3))).scaled(Vector3(sx, sy, sz))
		rock_xf.append(Transform3D(b, Vector3(lx, ly + sy * 0.12 - 0.35, lz)))
		var v := rng.randf_range(0.82, 1.15)
		rock_col.append(Color(0.26 * v, 0.27 * v, 0.29 * v))

	# ~65 Hardy windswept coastal scrub bushes along stepped ledges & behind North sand beach
	attempts = 0
	while scrub_xf.size() < 65 and attempts < 360:
		attempts += 1
		var ang := rng.randf_range(0.0, TAU)
		var rr := sqrt(rng.randf_range(0.08, 0.80))
		var smod := _an_bang_shore_mod(ang)
		var lx := cos(ang) * RX_AN_BANG * smod * rr
		var lz := sin(ang) * RZ_AN_BANG * smod * rr
		if absf(lx) < 9.0 and lz < -40.0:
			continue
		if absf(lx) < 5.0 and lz <= 20.0:
			continue
		if Vector2(lx, lz - 16.0).length() < 8.5:
			continue
		var ly := sample_an_bang_height(lx, lz)
		if ly < 1.5 or ly > 12.8:
			continue
		var sx := rng.randf_range(0.85, 1.80)
		var sy := rng.randf_range(0.62, 1.25)
		var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(sx, sy, sx))
		scrub_xf.append(Transform3D(b, Vector3(lx, ly - 0.12, lz)))
		scrub_col.append(Color(rng.randf_range(0.24, 0.36), rng.randf_range(0.37, 0.49), rng.randf_range(0.20, 0.29)))

	WorldBuilderUtils.create_multimesh(root, "AnBangBasaltRocksMM", _get_boulder_mesh(), rock_xf, false, 1750.0, rock_col)
	WorldBuilderUtils.create_multimesh(root, "AnBangCoastalScrubMM", _get_scrub_mesh(), scrub_xf, false, 1300.0, scrub_col)


# ==============================================================================
# PROCEDURAL GRID TERRAIN + EXACT CPU CONCAVE POLYGON COLLIDER (0 GPU READBACKS)
# ==============================================================================

static func _build_grid_terrain_and_collider(
	root: Node3D,
	base_name: String,
	rx: float,
	rz: float,
	nx: int,
	nz: int,
	island_kind: int
) -> void:
	var half_x := rx * 1.52
	var half_z := rz * 1.52
	var cols := nx + 1
	var rows := nz + 1
	var total_v := cols * rows

	var grid_pos := PackedVector3Array()
	grid_pos.resize(total_v)
	var grid_nrm := PackedVector3Array()
	grid_nrm.resize(total_v)
	var grid_col := PackedColorArray()
	grid_col.resize(total_v)
	var grid_uv := PackedVector2Array()
	grid_uv.resize(total_v)
	var grid_el := PackedFloat32Array()
	grid_el.resize(total_v)

	var dx_step := (2.0 * half_x) / float(nx)
	var dz_step := (2.0 * half_z) / float(nz)
	var uv_scale := 0.08

	for iz in range(rows):
		var lz := lerpf(-half_z, half_z, float(iz) / float(nz))
		var row_off := iz * cols
		for ix in range(cols):
			var lx := lerpf(-half_x, half_x, float(ix) / float(nx))
			var ly: float
			if island_kind == 0:
				ly = sample_da_lon_height(lx, lz)
			elif island_kind == 1:
				ly = sample_da_tay_height(lx, lz)
			else:
				ly = sample_an_bang_height(lx, lz)
			var idx := row_off + ix
			grid_pos[idx] = Vector3(lx, ly, lz)
			grid_uv[idx] = Vector2(lx * uv_scale, lz * uv_scale)
			grid_el[idx] = sqrt((lx / rx) * (lx / rx) + (lz / rz) * (lz / rz))

	# Central-difference smooth vertex normals & biome vertex colors
	for iz in range(rows):
		var iz0 := maxi(iz - 1, 0)
		var iz1 := mini(iz + 1, nz)
		var dz_span := float(iz1 - iz0) * dz_step
		var row_off := iz * cols
		for ix in range(cols):
			var ix0 := maxi(ix - 1, 0)
			var ix1 := mini(ix + 1, nx)
			var dx_span := float(ix1 - ix0) * dx_step
			var h_l := grid_pos[row_off + ix0].y
			var h_r := grid_pos[row_off + ix1].y
			var h_d := grid_pos[iz0 * cols + ix].y
			var h_u := grid_pos[iz1 * cols + ix].y
			var nrm := Vector3(-(h_r - h_l) / maxf(dx_span, 0.01), 1.0, -(h_u - h_d) / maxf(dz_span, 0.01)).normalized()
			var idx := row_off + ix
			grid_nrm[idx] = nrm
			var p := grid_pos[idx]
			if island_kind == 0:
				grid_col[idx] = _color_da_lon_vertex(p.x, p.y, p.z, nrm)
			elif island_kind == 1:
				grid_col[idx] = _color_da_tay_vertex(p.x, p.y, p.z, nrm)
			else:
				grid_col[idx] = _color_an_bang_vertex(p.x, p.y, p.z, nrm)

	# Build indexed triangles strictly CW when viewed from +Y (Godot 4 outward +Y front-face!)
	# Clip far ocean corners beyond ellipse radius 1.54 so mesh & Jolt collider stay compact
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col_faces := PackedVector3Array()
	var quad_idxs := PackedInt32Array([0, 0, 0, 0, 0, 0])

	for iz in range(nz):
		var r0 := iz * cols
		var r1 := (iz + 1) * cols
		for ix in range(nx):
			var i00 := r0 + ix
			var i10 := r0 + ix + 1
			var i01 := r1 + ix
			var i11 := r1 + ix + 1
			if minf(minf(grid_el[i00], grid_el[i10]), minf(grid_el[i01], grid_el[i11])) > 1.54:
				continue

			# Tri 1: (i00, i10, i11) -> (p11 - p00) x (p10 - p00) points +Y UP!
			# Tri 2: (i00, i11, i01) -> (p01 - p00) x (p11 - p00) points +Y UP!
			quad_idxs[0] = i00
			quad_idxs[1] = i10
			quad_idxs[2] = i11
			quad_idxs[3] = i00
			quad_idxs[4] = i11
			quad_idxs[5] = i01
			for qi in range(6):
				var vi := quad_idxs[qi]
				st.set_normal(grid_nrm[vi])
				st.set_color(grid_col[vi])
				st.set_uv(grid_uv[vi])
				st.add_vertex(grid_pos[vi])
				col_faces.append(grid_pos[vi])

	var terrain_mesh := st.commit()
	terrain_mesh.surface_set_material(0, _get_terrain_mat())

	var body := StaticBody3D.new()
	body.name = base_name + "Body"
	body.collision_layer = 1
	body.collision_mask = 0

	var mi := MeshInstance3D.new()
	mi.name = base_name + "Mesh"
	mi.mesh = terrain_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	body.add_child(mi)

	# Exact CPU-built ConcavePolygonShape3D (ZERO GPU readbacks, backface_collision = true for Jolt!)
	var tri_shape := ConcavePolygonShape3D.new()
	tri_shape.set_faces(col_faces)
	tri_shape.backface_collision = true
	var col := CollisionShape3D.new()
	col.name = base_name + "Collider"
	col.shape = tri_shape
	body.add_child(col)
	root.add_child(body)


# ==============================================================================
# SHARED CACHED MATERIALS & PROPS MESHES (MATTE PBR, ZERO EXTRA VRAM!)
# ==============================================================================

static func _get_terrain_mat() -> StandardMaterial3D:
	if _cached_terrain_mat != null:
		return _cached_terrain_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.84
	m.metallic = 0.0
	m.metallic_specular = 0.16
	# Reuse already-resident seawall_stone normal map via triplanar projection (+0 VRAM!)
	var nrm := WorldBuilderUtils.load_tex("seawall_stone_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.34
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.08, 0.08, 0.08)
		m.uv1_triplanar_sharpness = 3.5
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_terrain_mat = m
	return _cached_terrain_mat


static func _get_struct_mat() -> StandardMaterial3D:
	if _cached_struct_mat != null:
		return _cached_struct_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	m.roughness = 0.78
	m.metallic = 0.06
	m.metallic_specular = 0.20
	var nrm := WorldBuilderUtils.load_tex("pier_concrete_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = 0.26
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.18, 0.18, 0.18)
		m.uv1_triplanar_sharpness = 4.0
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cached_struct_mat = m
	return _cached_struct_mat


static func _get_emissive_mat() -> StandardMaterial3D:
	if _cached_emissive_mat != null:
		return _cached_emissive_mat
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color.WHITE
	_cached_emissive_mat = m
	return _cached_emissive_mat


static func _get_boulder_mesh() -> ArrayMesh:
	if _cached_boulder_mesh != null:
		return _cached_boulder_mesh
	var m := _build_angular_rock_mesh(37, 0.76)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.84
	mat.metallic_specular = 0.16
	var nrm := WorldBuilderUtils.load_tex("seawall_stone_normal.png")
	if nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = nrm
		mat.normal_scale = 0.45
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
	m.surface_set_material(0, mat)
	_cached_boulder_mesh = m
	return _cached_boulder_mesh


static func _get_coral_rock_mesh() -> ArrayMesh:
	if _cached_coral_rock_mesh != null:
		return _cached_coral_rock_mesh
	var m := _build_angular_rock_mesh(83, 0.56)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.82
	mat.metallic_specular = 0.18
	m.surface_set_material(0, mat)
	_cached_coral_rock_mesh = m
	return _cached_coral_rock_mesh


static func _get_scrub_mesh() -> ArrayMesh:
	if _cached_scrub_mesh != null:
		return _cached_scrub_mesh
	# Multi-lobe faceted hardy coastal scrub bush (0 spheres, 1 DC instanced, crisp silhouette!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lobes: Array[Array] = [
		[Vector3(0.0, 0.52, 0.0), 0.72, 0.62, 11],
		[Vector3(0.46, 0.38, 0.28), 0.52, 0.48, 23],
		[Vector3(-0.42, 0.40, 0.24), 0.50, 0.46, 31],
		[Vector3(0.10, 0.36, -0.44), 0.54, 0.46, 47],
	]
	for lb in lobes:
		var c: Vector3 = lb[0]
		var r: float = float(lb[1])
		var ry: float = float(lb[2])
		var sd: int = int(lb[3])
		var rings := 4
		var segs := 7
		var pts: Array[Vector3] = []
		for ri in range(rings + 1):
			var th := (float(ri) / float(rings)) * PI
			for si in range(segs):
				var ph := (float(si) / float(segs)) * TAU
				var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
				var jitter := 1.0 + 0.16 * sin(d.x * 4.5 + float(sd)) * cos(d.z * 4.1)
				pts.append(c + Vector3(d.x * r * jitter, d.y * ry * jitter, d.z * r * jitter))
		for ri in range(rings):
			for si in range(segs):
				var ns := (si + 1) % segs
				var i00 := ri * segs + si
				var i10 := ri * segs + ns
				var i01 := (ri + 1) * segs + si
				var i11 := (ri + 1) * segs + ns
				if ri > 0:
					_st_add_tri_vc(st, pts[i00], pts[i10], pts[i11], (pts[i00] - c).normalized(), Color.WHITE)
				if ri < rings - 1:
					_st_add_tri_vc(st, pts[i00], pts[i11], pts[i01], (pts[i00] - c).normalized(), Color.WHITE)
	st.generate_normals()
	var m := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.82
	mat.metallic_specular = 0.16
	m.surface_set_material(0, mat)
	_cached_scrub_mesh = m
	return _cached_scrub_mesh


static func _get_phi_lao_trunk_mesh() -> ArrayMesh:
	if _cached_phi_lao_trunk_mesh != null:
		return _cached_phi_lao_trunk_mesh
	_cached_phi_lao_trunk_mesh = FloraMultiMesh.build_phi_lao_trunk_mesh()
	return _cached_phi_lao_trunk_mesh


static func _get_phi_lao_crown_mesh() -> ArrayMesh:
	if _cached_phi_lao_crown_mesh != null:
		return _cached_phi_lao_crown_mesh
	var m := FloraMultiMesh.build_phi_lao_crown_mesh()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.90, 0.94, 0.88)
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.42
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.80
	mat.metallic_specular = 0.16
	var tex := FloraMultiMesh.load_foliage_tex("phi_lao_branch.png")
	if tex != null:
		mat.albedo_texture = tex
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.surface_set_material(0, mat)
	_cached_phi_lao_crown_mesh = m
	return _cached_phi_lao_crown_mesh


static func _build_angular_rock_mesh(seed_val: int, flatten_y: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 5
	var segs := 8
	var pts: Array[Vector3] = []
	for ri in range(rings + 1):
		var th := (float(ri) / float(rings)) * PI
		for si in range(segs):
			var ph := (float(si) / float(segs)) * TAU
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			var disp := (
				1.0
				+ 0.24 * sin(d.x * 3.9 + float(seed_val)) * cos(d.z * 3.3)
				+ 0.16 * cos(d.y * 4.8 + d.x * 2.5 - float(seed_val) * 0.6)
				+ 0.10 * sin((d.x - d.z) * 6.4 + float(seed_val))
			)
			var p := Vector3(d.x * disp, d.y * disp * flatten_y, d.z * disp)
			if p.y < -0.20 * flatten_y:
				p.y = lerpf(p.y, -0.24 * flatten_y, 0.55)
			pts.append(p)
	for ri in range(rings):
		for si in range(segs):
			var ns := (si + 1) % segs
			var i00 := ri * segs + si
			var i10 := ri * segs + ns
			var i01 := (ri + 1) * segs + si
			var i11 := (ri + 1) * segs + ns
			if ri > 0:
				_st_add_tri_vc(st, pts[i00], pts[i10], pts[i11], pts[i00].normalized(), Color.WHITE)
			if ri < rings - 1:
				_st_add_tri_vc(st, pts[i00], pts[i11], pts[i01], pts[i00].normalized(), Color.WHITE)
	st.generate_normals()
	return st.commit()


# ==============================================================================
# GEOMETRY, COLLIDER & SURFACE TOOL HELPERS (STRICT CW OUTWARD WINDING)
# ==============================================================================

static func _is_near_any_anchor(lx: float, lz: float, anchors: Array[Dictionary], extra_pad: float) -> bool:
	for a in anchors:
		var lp: Vector3 = a["local_pos"]
		var r := float(a["radius_m"]) + extra_pad
		var dx := lx - lp.x
		var dz := lz - lp.z
		if dx * dx + dz * dz < r * r:
			return true
	return false


static func _commit_vc_mesh(parent: Node3D, node_name: String, st: SurfaceTool, mat: Material) -> MeshInstance3D:
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	parent.add_child(mi)
	return mi


static func _add_col_box(body: StaticBody3D, pos: Vector3, rot_basis: Basis, size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	col.shape = shp
	col.transform = Transform3D(rot_basis, pos)
	body.add_child(col)


static func _add_flush_collider_ramp(
	body: StaticBody3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	thickness: float = 0.24
) -> void:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if horiz_len < 0.02 or width < 0.05:
		return
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, horiz_len)
	var rot_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var local_up := rot_basis.y
	_add_col_box(body, mid - local_up * (thickness * 0.5), rot_basis, Vector3(width, thickness, slope_len + 0.10))


static func _append_visual_ramp_to_st(
	st: SurfaceTool,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	thickness: float,
	col: Color
) -> void:
	var diff := end_pos - start_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if horiz_len < 0.02:
		return
	var mid := (start_pos + end_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, horiz_len)
	var rot_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))
	var local_up := rot_basis.y
	var xf := Transform3D(rot_basis, mid - local_up * (thickness * 0.5))
	_st_add_box_xf(st, xf, Vector3(width, thickness, slope_len + 0.06), col)


static func _append_flush_ramp_to_st(
	st: SurfaceTool,
	body: StaticBody3D,
	start_pos: Vector3,
	end_pos: Vector3,
	width: float,
	thickness: float,
	col: Color
) -> void:
	_append_visual_ramp_to_st(st, start_pos, end_pos, width, thickness, col)
	_add_flush_collider_ramp(body, start_pos, end_pos, width, thickness)


static func _st_add_tri_vc(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_hint: Vector3, col: Color) -> void:
	# Godot 4 front-face winding is CW: (c - a) x (b - a) points outward!
	var n := (c - a).cross(b - a)
	st.set_color(col)
	if n.dot(outward_hint) >= 0.0:
		st.add_vertex(a)
		st.set_color(col); st.add_vertex(b)
		st.set_color(col); st.add_vertex(c)
	else:
		st.add_vertex(a)
		st.set_color(col); st.add_vertex(c)
		st.set_color(col); st.add_vertex(b)


static func _st_add_quad_vc(
	st: SurfaceTool,
	p00: Vector3,
	p10: Vector3,
	p11: Vector3,
	p01: Vector3,
	outward_hint: Vector3,
	col: Color
) -> void:
	_st_add_tri_vc(st, p00, p10, p11, outward_hint, col)
	_st_add_tri_vc(st, p00, p11, p01, outward_hint, col)


static func _st_add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	_st_add_box_xf(st, Transform3D(Basis.IDENTITY, center), size, col)


static func _st_add_box_xf(st: SurfaceTool, xf: Transform3D, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var c000 := xf * Vector3(-hx, -hy, -hz)
	var c100 := xf * Vector3( hx, -hy, -hz)
	var c110 := xf * Vector3( hx,  hy, -hz)
	var c010 := xf * Vector3(-hx,  hy, -hz)
	var c001 := xf * Vector3(-hx, -hy,  hz)
	var c101 := xf * Vector3( hx, -hy,  hz)
	var c111 := xf * Vector3( hx,  hy,  hz)
	var c011 := xf * Vector3(-hx,  hy,  hz)
	var bx := xf.basis.x
	var by := xf.basis.y
	var bz := xf.basis.z
	_st_add_quad_vc(st, c011, c111, c101, c001,  bz, col)
	_st_add_quad_vc(st, c110, c010, c000, c100, -bz, col)
	_st_add_quad_vc(st, c111, c110, c100, c101,  bx, col)
	_st_add_quad_vc(st, c010, c011, c001, c000, -bx, col)
	_st_add_quad_vc(st, c010, c110, c111, c011,  by, col)
	_st_add_quad_vc(st, c001, c101, c100, c000, -by, col)


static func _st_add_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_top: float,
	r_bot: float,
	height: float,
	col: Color,
	segs: int = 10
) -> void:
	_st_add_cyl_xf(st, Transform3D(Basis.IDENTITY, center), r_top, r_bot, height, col, segs)


static func _st_add_cyl_xf(
	st: SurfaceTool,
	xf: Transform3D,
	r_top: float,
	r_bot: float,
	height: float,
	col: Color,
	segs: int = 10
) -> void:
	var hh := height * 0.5
	var top_c := xf * Vector3(0.0, hh, 0.0)
	var bot_c := xf * Vector3(0.0, -hh, 0.0)
	var up_n := xf.basis.y
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var ca0 := cos(a0); var sa0 := sin(a0)
		var ca1 := cos(a1); var sa1 := sin(a1)
		var t0 := xf * Vector3(ca0 * r_top, hh, sa0 * r_top)
		var t1 := xf * Vector3(ca1 * r_top, hh, sa1 * r_top)
		var b0 := xf * Vector3(ca0 * r_bot, -hh, sa0 * r_bot)
		var b1 := xf * Vector3(ca1 * r_bot, -hh, sa1 * r_bot)
		var mid_out := xf.basis * Vector3((ca0 + ca1) * 0.5, 0.0, (sa0 + sa1) * 0.5)
		_st_add_quad_vc(st, t0, t1, b1, b0, mid_out, col)
		if r_top > 0.002:
			_st_add_tri_vc(st, top_c, t0, t1, up_n, col)
		if r_bot > 0.002:
			_st_add_tri_vc(st, bot_c, b1, b0, -up_n, col)


static func _st_add_sphere_xf(
	st: SurfaceTool,
	xf: Transform3D,
	radius: float,
	col: Color,
	segs: int = 10,
	rings: int = 6
) -> void:
	var center := xf.origin
	for ri in range(rings):
		var th0 := (float(ri) / float(rings)) * PI
		var th1 := (float(ri + 1) / float(rings)) * PI
		for si in range(segs):
			var ph0 := (float(si) / float(segs)) * TAU
			var ph1 := (float(si + 1) / float(segs)) * TAU
			var p00 := xf * Vector3(sin(th0) * cos(ph0) * radius, cos(th0) * radius, sin(th0) * sin(ph0) * radius)
			var p10 := xf * Vector3(sin(th0) * cos(ph1) * radius, cos(th0) * radius, sin(th0) * sin(ph1) * radius)
			var p01 := xf * Vector3(sin(th1) * cos(ph0) * radius, cos(th1) * radius, sin(th1) * sin(ph0) * radius)
			var p11 := xf * Vector3(sin(th1) * cos(ph1) * radius, cos(th1) * radius, sin(th1) * sin(ph1) * radius)
			var hint := ((p00 + p10 + p01 + p11) * 0.25 - center).normalized()
			if ri > 0:
				_st_add_tri_vc(st, p00, p10, p11, hint, col)
			if ri < rings - 1:
				_st_add_tri_vc(st, p00, p11, p01, hint, col)


static func _st_add_strut(st: SurfaceTool, p0: Vector3, p1: Vector3, radius: float, col: Color, segs: int = 6) -> void:
	var diff := p1 - p0
	var length := diff.length()
	if length < 0.01:
		return
	var y_axis := diff / length
	var up_ref := Vector3.RIGHT if absf(y_axis.y) > 0.95 else Vector3.UP
	var x_axis := y_axis.cross(up_ref).normalized()
	var z_axis := x_axis.cross(y_axis).normalized()
	var xf := Transform3D(Basis(x_axis, y_axis, z_axis), (p0 + p1) * 0.5)
	_st_add_cyl_xf(st, xf, radius, radius, length, col, segs)
