extends Node3D
class_name SurfaceFleet

## Truong Sa Naval Surface Fleet Orchestrator (V4.0 Wave 2 — Metal iOS 60 FPS, 0 Dynamic Lights)
## - HQ-561 Supply & Passenger Ship (HQ561_Vessel.glb, 56m x 11m):
##   Live 24h schedule via GameState.time_of_day — sails from Southern horizon (z=760),
##   berths at Mainland Passenger Port (-66, 0, -18) during 08:30-11:30 & 15:00-18:00
##   with animated boarding gangway, swinging deck crane, and hq561_announcement signals!
## - Cleanly prepared for Wave 4 CSB 8002 (DN-2000) Coast Guard vessel at Finger Pier 3 East Berth (236.5, 58.0).
## - Molniya 1241.8 Squadron (HQ-377, HQ-378, HQ-375 Drydock) are rendered inside NavalDockyard via Molniya12418Builder.

signal hq561_announcement(msg: String)
signal fleet_announcement(msg: String)

const DK1_POS := Vector2(1555.0, 1315.0)
const HQ561_BERTH := Vector2(-66.0, -18.0)
const HQ561_BERTH_YAW: float = PI * 0.5  # Facing West (-X): starboard side (+X local -> -Z North) faces Mainland Quay z=-32!
const HQ561_HORIZON_POS := Vector2(-66.0, 760.0)
const HQ561_APPROACH_TURN := Vector2(-18.0, 52.0)

var _anim_t: float = 0.0
var _game_state: Node = null
var _ocean_physics: Node = null

# --- HQ-561 Supply & Passenger Ship state ---
var _hq561_root: Node3D = null
var _hq561_hull: Node3D = null
var _hq561_radar: Node3D = null
var _hq561_gangway: Node3D = null
var _hq561_gangway_collider: CollisionShape3D = null
var _hq561_mooring_lines: MeshInstance3D = null
var _hq561_crane_pivot: Node3D = null
var _hq561_crane_boom: Node3D = null
var _hq561_wake: MeshInstance3D = null
var _hq561_wake_mat: StandardMaterial3D = null
var _hq561_phase: String = "offshore"  # "offshore", "approaching", "berthed", "departing"
var _hq561_gangway_deploy: float = 0.0
var _hq561_buoyancy_blend: float = 0.0
var _hq561_yaw: float = HQ561_BERTH_YAW
var _hq561_last_pos: Vector2 = HQ561_HORIZON_POS
var _hq561_urgent_timer: float = 0.0


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_build_hq561_supply_ship()
	# Initial placement synchronized with live GameState.time_of_day
	_update_hq561(0.016, true)


func _process(delta: float) -> void:
	_anim_t += delta
	_update_hq561(delta, false)


func get_fleet_world_positions() -> Dictionary:
	return {
		"hq561": _hq561_last_pos,
		"hq561_phase": _hq561_phase,
		"hq377": Vector2(166.5, 52.0),
		"hq378": Vector2(201.5, 52.0),
		"hq375": Vector2(303.0, 58.0),
		"csb8002": Vector2(236.5, 58.0),
		"csb8002_mode": "standby",
	}


func call_hq561_urgent_supply() -> void:
	_hq561_urgent_timer = 110.0
	hq561_announcement.emit("Tàu HQ-561 nhận lệnh khẩn! Đang cập Cảng Đất Liền (-66, -18) giao quà & hàng tiếp tế!")


func is_hq561_available_for_gifts() -> bool:
	return _hq561_phase == "berthed" or _hq561_urgent_timer > 0.0


func get_fleet_save_state() -> Dictionary:
	return {
		"hq561_urgent": _hq561_urgent_timer,
	}


func restore_fleet_save_state(st: Dictionary) -> void:
	if st.is_empty():
		return
	# V4.0 Wave 2: Safely ignore any legacy V3 surface_fleet keys (hq015_*, hq377_*) without error!
	_hq561_urgent_timer = float(st.get("hq561_urgent", 0.0))


func _add_basic_ship_collider(parent: Node3D, body_name: String, box_size: Vector3, offset: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.name = body_name
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = offset
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = box_size
	col.shape = sh
	sb.add_child(col)
	parent.add_child(sb)


func _push_out_rect_2d(p: Vector2, min_x: float, max_x: float, min_z: float, max_z: float) -> Vector2:
	if p.x > min_x and p.x < max_x and p.y > min_z and p.y < max_z:
		var dl := p.x - min_x
		var dr := max_x - p.x
		var dn := p.y - min_z
		var ds := max_z - p.y
		var m := minf(minf(dl, dr), minf(dn, ds))
		if m == dl:
			p.x = min_x
		elif m == dr:
			p.x = max_x
		elif m == dn:
			p.y = min_z
		else:
			p.y = max_z
	return p


func _avoid_marine_obstacles(p: Vector2, ship_margin: float, check_main_shelf: bool = true) -> Vector2:
	var out := p
	# 1. Main Truong Sa island shelf
	if check_main_shelf and _ocean_physics != null and _ocean_physics.get_normalized_island_t(out.x, out.y) < 1.28:
		var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
		var rel := out - island_c
		var a := atan2(rel.y, rel.x)
		out = island_c + rel.normalized() * (float(_ocean_physics.truong_sa_shore_radius(a)) * 1.285)
	# 2. South Naval Causeway [6..22, -108..-10]
	out = _push_out_rect_2d(out, 6.0 - ship_margin, 22.0 + ship_margin, -108.0 - ship_margin, -10.0 + ship_margin)
	# 2b. V4.0 Wave 2 Expanded Naval Port & Maintenance Complex:
	#     Main Naval Pier + Spine [10..250, -10..6]
	out = _push_out_rect_2d(out, 10.0 - ship_margin, 250.0 + ship_margin, -10.0 - ship_margin, 6.0 + ship_margin)
	#     Finger Pier 2 [142..158, 6..100] + Molniya 377 East Berth [158..174, 20..84]
	out = _push_out_rect_2d(out, 142.0 - ship_margin, 174.0 + ship_margin, 6.0 - ship_margin, 100.0 + ship_margin)
	#     Finger Pier 3 [210..226, 6..108] + Molniya 378 West Berth [194..210, 20..84]
	out = _push_out_rect_2d(out, 194.0 - ship_margin, 226.0 + ship_margin, 6.0 - ship_margin, 108.0 + ship_margin)
	#     Zone B Heavy Apron [250..354, -14..14] & Floating Drydock [292..314, 14..96]
	out = _push_out_rect_2d(out, 250.0 - ship_margin, 354.0 + ship_margin, -14.0 - ship_margin, 14.0 + ship_margin)
	out = _push_out_rect_2d(out, 292.0 - ship_margin, 314.0 + ship_margin, 14.0 - ship_margin, 96.0 + ship_margin)
	#     Expanded SE Breakwater [346..364, -14..124] & South Entrance Spur [322..364, 110..124]
	out = _push_out_rect_2d(out, 346.0 - ship_margin, 364.0 + ship_margin, -14.0 - ship_margin, 124.0 + ship_margin)
	out = _push_out_rect_2d(out, 322.0 - ship_margin, 364.0 + ship_margin, 110.0 - ship_margin, 124.0 + ship_margin)
	# 3. DK1/15 pilings
	var dk_rel := out - DK1_POS
	var dk_min := 28.0 + ship_margin
	if dk_rel.length() < dk_min and dk_rel.length() > 0.001:
		out = DK1_POS + dk_rel.normalized() * dk_min
	# 4. 3 Satellite Islands (oval shoreline + ship draft margin)
	for isl in [
		[Vector2(-720.0, -1650.0), 92.0 + ship_margin, 62.0 + ship_margin],
		[Vector2(1320.0, 340.0), 78.0 + ship_margin, 50.0 + ship_margin],
		[Vector2(-1350.0, -280.0), 86.0 + ship_margin, 56.0 + ship_margin],
	]:
		var ic: Vector2 = isl[0]
		var irx: float = isl[1]
		var irz: float = isl[2]
		var d := out - ic
		var ne := Vector2(d.x / irx, d.y / irz)
		var el := ne.length()
		if el < 1.0 and el > 0.0001:
			var pn := ne / el
			out = ic + Vector2(pn.x * irx, pn.y * irz)
	return out


# ==============================================================================
# HQ-561 SUPPLY & PASSENGER SHIP (24h Live Schedule: 08:30-11:30 & 15:00-18:00)
# ==============================================================================
func _build_hq561_supply_ship() -> void:
	_hq561_root = Node3D.new()
	_hq561_root.name = "HQ561_SupplyShip"
	add_child(_hq561_root)

	_hq561_hull = Node3D.new()
	_hq561_hull.name = "HullPivot"
	_hq561_root.add_child(_hq561_hull)
	_add_basic_ship_collider(_hq561_hull, "HQ561HullCollider", Vector3(11.0, 7.5, 54.0), Vector3(0.0, 2.5, 0.0))

	var glb_path := "res://assets/models/HQ561_Vessel.glb"
	var loaded_glb := false
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "HQ561Model"
				_hq561_hull.add_child(inst)
				_configure_metal_meshes(inst, 2400.0)
				loaded_glb = true

	if not loaded_glb:
		var m_white := WorldBuilderUtils.get_mat("white_paint")
		var m_navy := WorldBuilderUtils.get_mat("navy_steel")
		WorldBuilderUtils.add_box(_hq561_hull, Vector3(0.0, 1.0, 0.0), Vector3(11.0, 4.6, 56.0), m_navy, false, false)
		WorldBuilderUtils.add_box(_hq561_hull, Vector3(0.0, 6.2, 4.0), Vector3(9.4, 6.4, 24.0), m_white, false, false)

	# Rotating masthead radar bar at Blender (0, 3.6, 18.45) -> Godot (0, 18.55, -3.6)
	_hq561_radar = Node3D.new()
	_hq561_radar.name = "HQ561RadarBar"
	_hq561_radar.position = Vector3(0.0, 18.55, -3.6)
	_hq561_hull.add_child(_hq561_radar)
	WorldBuilderUtils.add_box(_hq561_radar, Vector3.ZERO, Vector3(2.8, 0.22, 0.30), WorldBuilderUtils.get_mat("white_paint"), false, false)

	# Emissive navigation light beads (0 dynamic lights!)
	WorldBuilderUtils.add_box(_hq561_hull, Vector3(-5.6, 10.6, -4.4), Vector3(0.24, 0.24, 0.32), WorldBuilderUtils.get_mat("beacon_red"), false, false)
	WorldBuilderUtils.add_box(_hq561_hull, Vector3( 5.6, 10.6, -4.4), Vector3(0.24, 0.24, 0.32), WorldBuilderUtils.get_mat("beacon_green"), false, false)
	WorldBuilderUtils.add_box(_hq561_hull, Vector3( 0.0, 18.9, -3.6), Vector3(0.24, 0.28, 0.24), WorldBuilderUtils.get_mat("beacon_white"), false, false)

	# Animated Swinging Yellow Deck Crane mounted onto HQ561_CranePedestal (Blender y=+10.8 -> Godot z=-10.8, y=5.85)
	var m_cy := WorldBuilderUtils.get_mat("crane_yellow")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_orange := WorldBuilderUtils.get_mat("container_orange")
	_hq561_crane_pivot = Node3D.new()
	_hq561_crane_pivot.name = "HQ561DeckCrane"
	_hq561_crane_pivot.position = Vector3(0.0, 5.85, -10.8)
	_hq561_hull.add_child(_hq561_crane_pivot)
	WorldBuilderUtils.add_box(_hq561_crane_pivot, Vector3(0.0, 0.95, 0.0), Vector3(1.6, 1.9, 2.2), m_cy, false, false)

	_hq561_crane_boom = Node3D.new()
	_hq561_crane_boom.name = "CraneBoom"
	_hq561_crane_boom.position = Vector3(0.0, 1.65, -0.6)
	_hq561_crane_pivot.add_child(_hq561_crane_boom)
	var jib := WorldBuilderUtils.add_box(_hq561_crane_boom, Vector3(0.0, 2.8, -5.8), Vector3(0.55, 0.55, 13.0), m_cy, false, false)
	jib.rotation.x = 0.42
	WorldBuilderUtils.add_box(_hq561_crane_boom, Vector3(0.0, 1.6, -11.4), Vector3(0.10, 6.2, 0.10), m_steel, false, false)
	WorldBuilderUtils.add_box(_hq561_crane_boom, Vector3(0.0, -1.8, -11.4), Vector3(1.4, 1.1, 1.4), m_orange, false, false)

	# Animated Starboard Boarding Gangway (1 batched DC! Connects Mainland Quay z=-32, Y=2.85 <-> HQ-561 open starboard waist)
	# Ship berthed at (-66, 0, -18), yaw=PI*0.5 -> local (5.55, 3.30, 5.0) maps to world (-61.0, 3.30, -23.55).
	# Extending 9.10m along local +X at -0.044 rad lands cleanly at world (-61.0, 2.90, -32.64) onto Mainland Quay!
	_hq561_gangway = _build_hq561_boarding_gangway()
	_hq561_gangway.position = Vector3(5.55, 3.30, 5.0)
	_hq561_gangway.rotation.z = PI * 0.46
	_hq561_gangway.visible = false
	_hq561_hull.add_child(_hq561_gangway)

	# 4 Taut 3D White-Yellow Mooring Lines (Single Batched Mesh Container = 1 DC!)
	# Tied from Mainland Port bollards at x = -94, -74, -54, -34 (z = -32.9) directly to HQ-561 starboard chocks!
	_hq561_mooring_lines = _build_hq561_mooring_lines()
	_hq561_mooring_lines.visible = false
	add_child(_hq561_mooring_lines)

	var wake_pair := _create_ship_wake_ribbon(_hq561_root, 9.5, 52.0, 56.0)
	_hq561_wake = wake_pair[0]
	_hq561_wake_mat = wake_pair[1]


static func _st_quad_cw(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


static func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := Basis.from_euler(rot_euler)
	var v: Array[Vector3] = [
		center + b * Vector3(-hx, -hy,  hz),
		center + b * Vector3(-hx,  hy,  hz),
		center + b * Vector3( hx,  hy,  hz),
		center + b * Vector3( hx, -hy,  hz),
		center + b * Vector3(-hx, -hy, -hz),
		center + b * Vector3(-hx,  hy, -hz),
		center + b * Vector3( hx,  hy, -hz),
		center + b * Vector3( hx, -hy, -hz),
	]
	_st_quad_cw(st, v[0], v[1], v[2], v[3], col)
	_st_quad_cw(st, v[7], v[6], v[5], v[4], col)
	_st_quad_cw(st, v[3], v[2], v[6], v[7], col)
	_st_quad_cw(st, v[4], v[5], v[1], v[0], col)
	_st_quad_cw(st, v[1], v[5], v[6], v[2], col)
	_st_quad_cw(st, v[4], v[0], v[3], v[7], col)


static func _st_rope_span(st: SurfaceTool, a: Vector3, b: Vector3, radius: float, sag: float, col_a: Color, col_b: Color) -> void:
	const SEGS := 5
	const RING := 6
	var pts: Array[Vector3] = []
	for i in range(SEGS + 1):
		var u := float(i) / float(SEGS)
		var p := a.lerp(b, u)
		p.y -= 4.0 * sag * u * (1.0 - u)
		pts.append(p)
	var rings: Array[Array] = []
	for i in range(pts.size()):
		var tang := (pts[1] - pts[0]).normalized() if i == 0 else ((pts[i] - pts[i - 1]).normalized() if i == pts.size() - 1 else (pts[i + 1] - pts[i - 1]).normalized())
		var up_ref := Vector3.RIGHT if absf(tang.y) > 0.95 else Vector3.UP
		var side := tang.cross(up_ref).normalized()
		var ortho := side.cross(tang).normalized()
		var ring: Array[Vector3] = []
		for r in range(RING):
			var ang := (float(r) / float(RING)) * TAU
			ring.append(pts[i] + (side * cos(ang) + ortho * sin(ang)) * radius)
		rings.append(ring)
	for i in range(SEGS):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for r in range(RING):
			var rn := (r + 1) % RING
			var c := col_a if ((i + r) % 2 == 0) else col_b
			_st_quad_cw(st, r0[rn] as Vector3, r1[rn] as Vector3, r1[r] as Vector3, r0[r] as Vector3, c)


static func _st_bollard_wrap(st: SurfaceTool, center: Vector3, rad: float, tube_r: float, col: Color) -> void:
	const SEG := 10
	for i in range(SEG):
		var a0 := (float(i) / float(SEG)) * TAU
		var a1 := (float(i + 1) / float(SEG)) * TAU
		var p0 := center + Vector3(cos(a0) * rad, 0.0, sin(a0) * rad)
		var p1 := center + Vector3(cos(a1) * rad, 0.0, sin(a1) * rad)
		var d := p1 - p0
		var mid := (p0 + p1) * 0.5
		var yaw := atan2(d.x, d.z)
		_st_box(st, mid, Vector3(tube_r * 2.0, tube_r * 2.2, d.length() + 0.02), col, Vector3(0.0, yaw, 0.0))


func _build_hq561_boarding_gangway() -> Node3D:
	var gw := Node3D.new()
	gw.name = "BoardingGangway"

	var gw_len := 9.10
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_deck := Color(0.54, 0.41, 0.27)
	var c_cleat := Color(0.42, 0.31, 0.20)
	var c_steel := Color(0.24, 0.30, 0.36)
	var c_white := Color(0.90, 0.91, 0.90)
	var c_yellow := Color(0.86, 0.68, 0.18)

	# Non-slip timber-tread walkway deck + steel side stringers + quay landing apron
	_st_box(st, Vector3(gw_len * 0.5, 0.0, 0.0), Vector3(gw_len, 0.14, 1.92), c_deck)
	_st_box(st, Vector3(gw_len * 0.5, 0.04, -1.00), Vector3(gw_len + 0.12, 0.24, 0.10), c_steel)
	_st_box(st, Vector3(gw_len * 0.5, 0.04,  1.00), Vector3(gw_len + 0.12, 0.24, 0.10), c_steel)
	_st_box(st, Vector3(gw_len + 0.14, -0.04, 0.0), Vector3(0.42, 0.06, 1.96), c_yellow, Vector3(0.0, 0.0, -0.18))
	_st_box(st, Vector3(-0.14, -0.02, 0.0), Vector3(0.36, 0.06, 1.96), c_yellow)
	# Anti-slip wooden foot cleats along deck
	for ci in range(15):
		var cx := 0.45 + float(ci) * 0.58
		_st_box(st, Vector3(cx, 0.085, 0.0), Vector3(0.07, 0.03, 1.76), c_cleat)
	# Twin marine white safety handrails + mid rails + vertical stanchion posts
	for rz: float in [-0.96, 0.96]:
		_st_box(st, Vector3(gw_len * 0.5, 0.98, rz), Vector3(gw_len + 0.08, 0.07, 0.07), c_white)
		_st_box(st, Vector3(gw_len * 0.5, 0.54, rz), Vector3(gw_len + 0.04, 0.045, 0.045), c_white)
		for si in range(7):
			var sx := lerpf(0.25, gw_len - 0.25, float(si) / 6.0)
			_st_box(st, Vector3(sx, 0.52, rz), Vector3(0.06, 0.98, 0.06), c_white)

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.84
	mat.metallic = 0.06
	mat.metallic_specular = 0.20
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = "HQ561GangwayMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 280.0
	gw.add_child(mi)

	# Walkable Layer-1 deck collider (automatically disabled whenever HQ-561 is not berthed!)
	var sb := StaticBody3D.new()
	sb.name = "HQ561GangwayColliderBody"
	sb.collision_layer = 1
	sb.collision_mask = 0
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(gw_len + 0.30, 0.18, 2.04)
	col.shape = sh
	col.position = Vector3(gw_len * 0.5, 0.0, 0.0)
	col.disabled = true
	sb.add_child(col)
	gw.add_child(sb)
	_hq561_gangway_collider = col
	return gw


func _build_hq561_mooring_lines() -> MeshInstance3D:
	# Single batched ArrayMesh (1 DC!) for all 4 taut white-yellow mooring hawsers + bollard collars
	# Matches MainlandPort bollards at x = -94, -74, -54, -34 along z = -32.9 (Y = 2.85 + 0.42 = 3.27m)
	# directly onto HQ-561 starboard bow, forward spring, aft spring & stern chocks!
	var py := float(_ocean_physics.get("ISLAND_PIER_Y")) if _ocean_physics != null else 2.85
	var bol_y := py + 0.42
	var lines: Array[Array] = [
		[Vector3(-94.0, bol_y, -32.9), Vector3(-87.8, 4.55, -21.25)], # 1. Starboard Bow Line
		[Vector3(-74.0, bol_y, -32.9), Vector3(-78.5, 3.30, -23.45)], # 2. Starboard Forward Spring
		[Vector3(-54.0, bol_y, -32.9), Vector3(-52.0, 3.30, -23.70)], # 3. Starboard Aft Spring
		[Vector3(-34.0, bol_y, -32.9), Vector3(-44.0, 3.30, -23.40)], # 4. Starboard Stern Line
	]

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rope_white := Color(0.92, 0.90, 0.78)
	var c_rope_yellow := Color(0.88, 0.76, 0.34)

	for lp in lines:
		var bol_pt: Vector3 = lp[0]
		var chock_pt: Vector3 = lp[1]
		_st_rope_span(st, bol_pt, chock_pt, 0.062, 0.08, c_rope_white, c_rope_yellow)
		_st_bollard_wrap(st, bol_pt, 0.29, 0.052, c_rope_yellow)

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.88
	mat.metallic = 0.0
	mat.metallic_specular = 0.16
	var mesh := st.commit()
	mesh.surface_set_material(0, mat)

	var mi := MeshInstance3D.new()
	mi.name = "HQ561MooringLines"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 260.0
	return mi


func get_hq561_status() -> String:
	match _hq561_phase:
		"approaching":
			return "HQ-561 đang cập Cảng Đất Liền"
		"berthed":
			return "HQ-561 đang neo tại Cảng Đất Liền (Lên/xuống tàu & tiếp tế)"
		"departing":
			return "HQ-561 đang rời bến hướng về đất liền"
		_:
			return "HQ-561 đang hải trình ngoài khơi (Cập bến 08:30–11:30 & 15:00–18:00)"


func _update_hq561(delta: float, immediate: bool) -> void:
	if _hq561_radar != null:
		_hq561_radar.rotation.y += delta * 2.2

	var h: float = _game_state.time_of_day if _game_state != null else 6.75
	var new_phase := "offshore"
	var pos2 := HQ561_HORIZON_POS
	var yaw := HQ561_BERTH_YAW
	var approach_u := 0.0

	# Urgent supply call from Commander Tablet brings HQ-561 straight to Mainland Quay!
	if _hq561_urgent_timer > 0.0:
		_hq561_urgent_timer = maxf(0.0, _hq561_urgent_timer - delta)
		if _hq561_urgent_timer > 94.0:
			new_phase = "approaching"
			approach_u = clampf((110.0 - _hq561_urgent_timer) / 16.0, 0.0, 1.0)
			var res_u := _eval_hq561_arrival_curve(approach_u)
			pos2 = Vector2(res_u.x, res_u.y)
			yaw = res_u.z
		else:
			new_phase = "berthed"
			pos2 = HQ561_BERTH
			yaw = HQ561_BERTH_YAW
	elif h >= 7.833 and h < 8.50:
		new_phase = "approaching"
		approach_u = (h - 7.833) / (8.50 - 7.833)
		var res := _eval_hq561_arrival_curve(approach_u)
		pos2 = Vector2(res.x, res.y)
		yaw = res.z
	elif h >= 8.50 and h <= 11.50:
		new_phase = "berthed"
		pos2 = HQ561_BERTH
		yaw = HQ561_BERTH_YAW
	elif h > 11.50 and h <= 12.25:
		new_phase = "departing"
		var u := (h - 11.50) / (12.25 - 11.50)
		var res := _eval_hq561_departure_curve(u)
		pos2 = Vector2(res.x, res.y)
		yaw = res.z
	elif h >= 14.333 and h < 15.00:
		new_phase = "approaching"
		approach_u = (h - 14.333) / (15.00 - 14.333)
		var res := _eval_hq561_arrival_curve(approach_u)
		pos2 = Vector2(res.x, res.y)
		yaw = res.z
	elif h >= 15.00 and h <= 18.00:
		new_phase = "berthed"
		pos2 = HQ561_BERTH
		yaw = HQ561_BERTH_YAW
	elif h > 18.00 and h <= 18.75:
		new_phase = "departing"
		var u := (h - 18.00) / (18.75 - 18.00)
		var res := _eval_hq561_departure_curve(u)
		pos2 = Vector2(res.x, res.y)
		yaw = res.z
	else:
		new_phase = "offshore"
		# Gently patrols distant southern horizon line (z = 760) off-schedule
		pos2 = Vector2(-66.0 + sin(h * 0.45) * 260.0, 760.0)
		yaw = -PI * 0.5 if cos(h * 0.45) >= 0.0 else PI * 0.5

	# Emit authentic port PA announcements on state transitions (never spam!)
	if new_phase != _hq561_phase and not immediate:
		if new_phase == "approaching":
			hq561_announcement.emit("Loa Cảng Đất Liền: Tàu khách & tiếp tế HQ-561 từ đất liền đang tiến vào cầu cảng!")
		elif new_phase == "berthed":
			hq561_announcement.emit("Tàu HQ-561 đã cập Cảng Đất Liền an toàn — buộc dây neo, hạ cầu thang đón khách & bốc dỡ nhu yếu phẩm!")
		elif new_phase == "departing":
			hq561_announcement.emit("Tàu HQ-561 tháo dây neo, thu cầu thang, kéo còi rời Cảng Đất Liền trở về đất liền!")
	_hq561_phase = new_phase

	var move_speed := pos2.distance_to(_hq561_last_pos) / maxf(delta, 0.016) if not immediate else 0.0
	_hq561_last_pos = pos2
	var is_berthed := (new_phase == "berthed")
	if immediate or is_berthed:
		_hq561_yaw = yaw
	else:
		_hq561_yaw = lerp_angle(_hq561_yaw, yaw, clampf(delta * 3.5, 0.0, 1.0))

	# Auto-deploy/hide 4 Mooring Lines & Starboard Boarding Gangway strictly when berthed!
	if _hq561_mooring_lines != null:
		_hq561_mooring_lines.visible = is_berthed
	if _hq561_gangway_collider != null:
		_hq561_gangway_collider.disabled = not is_berthed

	if is_berthed:
		_hq561_gangway_deploy = 1.0 if immediate else move_toward(_hq561_gangway_deploy, 1.0, delta * 0.85)
		if _hq561_gangway != null:
			_hq561_gangway.visible = true
			# Smoothly lowers from stowed (+83 deg upright) down to gentle -2.5 deg ramp onto Mainland Quay!
			_hq561_gangway.rotation.z = lerpf(PI * 0.46, -0.044, _hq561_gangway_deploy)
	else:
		# Retract & hide gangway immediately whenever not berthed so it never clips the pier when departing!
		_hq561_gangway_deploy = 0.0
		if _hq561_gangway != null:
			_hq561_gangway.rotation.z = PI * 0.46
			_hq561_gangway.visible = false

	if _hq561_crane_pivot != null:
		if is_berthed:
			# Swings smoothly between forward cargo hold (0 deg) and Mainland Quay (-85 deg toward North/-Z)
			var swing := -0.72 + sin(_anim_t * 0.34) * 0.72
			_hq561_crane_pivot.rotation.y = lerpf(_hq561_crane_pivot.rotation.y, swing, clampf(delta * 2.5, 0.0, 1.0))
		else:
			_hq561_crane_pivot.rotation.y = lerpf(_hq561_crane_pivot.rotation.y, 0.0, clampf(delta * 2.0, 0.0, 1.0))

	# V4.0 Wave 5: STRICT MOORED WAVE-LOCK (Y=0.0, pitch=0.0, roll=0.0 when berthed!)
	# Smoothly enables 4-point ocean buoyancy ONLY when departing / approaching / offshore!
	if is_berthed:
		_hq561_buoyancy_blend = 0.0
		if _hq561_root != null:
			_hq561_root.position = Vector3(HQ561_BERTH.x, 0.0, HQ561_BERTH.y)
			_hq561_root.rotation = Vector3(0.0, HQ561_BERTH_YAW, 0.0)
		if _hq561_hull != null:
			_hq561_hull.rotation = Vector3.ZERO
	else:
		var target_buoy := 1.0
		if new_phase == "approaching" and approach_u > 0.90:
			target_buoy = 1.0 - smoothstep(0.90, 1.0, approach_u)
		if immediate:
			_hq561_buoyancy_blend = target_buoy
		else:
			_hq561_buoyancy_blend = move_toward(_hq561_buoyancy_blend, target_buoy, minf(delta, 0.1) * 0.85)
		_apply_ship_buoyancy_4pt(
			_hq561_root,
			_hq561_hull,
			pos2,
			_hq561_yaw,
			22.0,
			5.2,
			_hq561_buoyancy_blend,
			1.0 if immediate else clampf(delta * 5.0, 0.0, 1.0)
		)
	_update_wake_ribbon(_hq561_wake, _hq561_wake_mat, 0.0 if is_berthed else clampf(move_speed, 4.0, 14.0), 14.0)


func _eval_hq561_arrival_curve(u: float) -> Vector3:
	var t := clampf(u, 0.0, 1.0)
	if t < 0.72:
		# Cruise straight North from Southern horizon (-66, 760) to port approach (-18, 52)
		var k := smoothstep(0.0, 0.72, t)
		var p := HQ561_HORIZON_POS.lerp(HQ561_APPROACH_TURN, k)
		var d := HQ561_APPROACH_TURN - HQ561_HORIZON_POS
		return Vector3(p.x, p.y, atan2(-d.x, -d.y))
	else:
		# Smooth curved port turn aligning neatly alongside Mainland Port (-66, -18) facing West
		var k := smoothstep(0.72, 1.0, t)
		var p0 := HQ561_APPROACH_TURN
		var p1 := Vector2(-24.0, -14.0)
		var p2 := HQ561_BERTH
		var omt := 1.0 - k
		var p := p0 * (omt * omt) + p1 * (2.0 * omt * k) + p2 * (k * k)
		var tang := (p1 - p0) * (2.0 * omt) + (p2 - p1) * (2.0 * k)
		var y := atan2(-tang.x, -tang.y) if tang.length_squared() > 0.01 else HQ561_BERTH_YAW
		return Vector3(p.x, p.y, lerp_angle(y, HQ561_BERTH_YAW, smoothstep(0.75, 1.0, k)))


func _eval_hq561_departure_curve(u: float) -> Vector3:
	var t := clampf(u, 0.0, 1.0)
	if t < 0.30:
		# Pull forward West and curve smoothly South away from Mainland Port quay
		var k := smoothstep(0.0, 0.30, t)
		var p0 := HQ561_BERTH
		var p1 := Vector2(-118.0, -14.0)
		var p2 := Vector2(-96.0, 62.0)
		var omt := 1.0 - k
		var p := p0 * (omt * omt) + p1 * (2.0 * omt * k) + p2 * (k * k)
		var tang := (p1 - p0) * (2.0 * omt) + (p2 - p1) * (2.0 * k)
		var y := atan2(-tang.x, -tang.y) if tang.length_squared() > 0.01 else PI
		return Vector3(p.x, p.y, y)
	else:
		# Sail smoothly South out toward Southern horizon (-66, 760)
		var k := smoothstep(0.30, 1.0, t)
		var start_p := Vector2(-96.0, 62.0)
		var p := start_p.lerp(HQ561_HORIZON_POS, k)
		var d := HQ561_HORIZON_POS - start_p
		return Vector3(p.x, p.y, atan2(-d.x, -d.y))


# ==============================================================================
# SHARED BUOYANCY, METAL MESH CONFIG & WAKE HELPERS (Zero Alloc in _process!)
# ==============================================================================
func _apply_ship_buoyancy_4pt(
	root_node: Node3D,
	hull_node: Node3D,
	pos2: Vector2,
	yaw: float,
	half_len: float,
	half_beam: float,
	buoy_blend: float,
	smooth_a: float
) -> void:
	if root_node == null or hull_node == null:
		return
	var fwd2 := Vector2(-sin(yaw), -cos(yaw))
	var right2 := Vector2(cos(yaw), -sin(yaw))
	var b4 := Vector4.ZERO
	if _ocean_physics != null and buoy_blend > 0.0001:
		b4 = _ocean_physics.sample_vessel_buoyancy_4pt(pos2, fwd2, right2, half_len, half_beam)
	var target_y := b4.x * buoy_blend
	var target_pitch := clampf(b4.y * 0.58 * buoy_blend, -0.09, 0.09)
	var target_roll := clampf(b4.z * 0.52 * buoy_blend, -0.10, 0.10)

	var cur_y := lerpf(root_node.position.y, target_y, smooth_a)
	root_node.position = Vector3(pos2.x, cur_y, pos2.y)
	root_node.rotation = Vector3(0.0, yaw, 0.0)
	hull_node.rotation.x = lerpf(hull_node.rotation.x, target_pitch, smooth_a)
	hull_node.rotation.z = lerpf(hull_node.rotation.z, target_roll, smooth_a)


func _apply_ship_buoyancy(
	root_node: Node3D,
	hull_node: Node3D,
	pos2: Vector2,
	yaw: float,
	wave_tilt_gain: float,
	max_tilt: float,
	blend: float
) -> void:
	if root_node == null or hull_node == null:
		return
	var wy: float = _ocean_physics.sample_wave_height(pos2.x, pos2.y) if _ocean_physics != null else 0.0
	var wn: Vector3 = _ocean_physics.sample_wave_normal(pos2.x, pos2.y) if _ocean_physics != null else Vector3.UP

	root_node.position = Vector3(pos2.x, wy, pos2.y)
	root_node.rotation.y = yaw

	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var target_pitch := clampf(-wn.dot(fwd) * wave_tilt_gain, -max_tilt, max_tilt)
	var target_roll := clampf(wn.dot(right) * wave_tilt_gain * 1.35, -max_tilt * 1.35, max_tilt * 1.35)
	hull_node.rotation.x = lerpf(hull_node.rotation.x, target_pitch, blend)
	hull_node.rotation.z = lerpf(hull_node.rotation.z, target_roll, blend)


func _create_ship_wake_ribbon(parent: Node3D, width: float, length: float, z_offset: float) -> Array:
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.95, 0.98, 1.0, 0.0)
	wmat.albedo_texture = WorldBuilderUtils.load_tex("wake_v_foam.png")
	wmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	wmat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var pm := PlaneMesh.new()
	pm.size = Vector2(width * 2.4, length * 1.15)
	pm.material = wmat

	var mi := MeshInstance3D.new()
	mi.name = "SurfaceWakeRibbon"
	mi.mesh = pm
	mi.position = Vector3(0.0, 0.11, z_offset)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 1600.0
	mi.visible = false
	parent.add_child(mi)
	return [mi, wmat]


func _update_wake_ribbon(wake_node: MeshInstance3D, wake_mat: StandardMaterial3D, speed: float, ref_speed: float) -> void:
	if wake_node == null or wake_mat == null:
		return
	var ratio := clampf(speed / maxf(ref_speed, 1.0), 0.0, 1.0)
	wake_node.visible = ratio > 0.06
	if wake_node.visible:
		wake_mat.albedo_color.a = ratio * 0.72
		wake_node.scale = Vector3(0.78 + ratio * 0.42, 1.0, 0.48 + ratio * 0.85)


func _configure_metal_meshes(root: Node, vis_end: float) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var aabb := mi.get_aabb()
			var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			var eff_vis := vis_end
			if max_dim < 2.2:
				eff_vis = minf(vis_end, 250.0) if vis_end > 0.0 else 250.0
			if eff_vis > 0.0:
				mi.visibility_range_end = eff_vis
				mi.visibility_range_end_margin = eff_vis * 0.12
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		for child in node.get_children():
			stack.push_back(child)
