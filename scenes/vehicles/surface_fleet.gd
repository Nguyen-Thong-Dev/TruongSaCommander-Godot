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
var _hq561_crane_pivot: Node3D = null
var _hq561_crane_boom: Node3D = null
var _hq561_wake: MeshInstance3D = null
var _hq561_wake_mat: StandardMaterial3D = null
var _hq561_phase: String = "offshore"  # "offshore", "approaching", "berthed", "departing"
var _hq561_gangway_deploy: float = 0.0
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

	# Animated Starboard Boarding Gangway (deploys onto Mainland Port Quay z=-32 when berthed!)
	_hq561_gangway = Node3D.new()
	_hq561_gangway.name = "BoardingGangway"
	_hq561_gangway.position = Vector3(5.35, 3.45, -1.8)
	_hq561_hull.add_child(_hq561_gangway)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_conc := WorldBuilderUtils.get_mat("concrete_dark")
	WorldBuilderUtils.add_box(_hq561_gangway, Vector3(4.5, 0.0, 0.0), Vector3(9.2, 0.18, 2.0), m_conc, false, false)
	WorldBuilderUtils.add_box(_hq561_gangway, Vector3(4.5, 0.65, -0.95), Vector3(9.2, 0.10, 0.10), m_white, false, false)
	WorldBuilderUtils.add_box(_hq561_gangway, Vector3(4.5, 0.65,  0.95), Vector3(9.2, 0.10, 0.10), m_white, false, false)
	for px in [1.2, 4.5, 7.8]:
		WorldBuilderUtils.add_box(_hq561_gangway, Vector3(px, 0.35, -0.95), Vector3(0.08, 0.68, 0.08), m_white, false, false)
		WorldBuilderUtils.add_box(_hq561_gangway, Vector3(px, 0.35,  0.95), Vector3(0.08, 0.68, 0.08), m_white, false, false)
	# Stowed upright flush against starboard hull until berthed
	_hq561_gangway.rotation.z = PI * 0.46

	var wake_pair := _create_ship_wake_ribbon(_hq561_root, 9.5, 52.0, 56.0)
	_hq561_wake = wake_pair[0]
	_hq561_wake_mat = wake_pair[1]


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

	# Urgent supply call from Commander Tablet brings HQ-561 straight to Mainland Quay!
	if _hq561_urgent_timer > 0.0:
		_hq561_urgent_timer = maxf(0.0, _hq561_urgent_timer - delta)
		if _hq561_urgent_timer > 94.0:
			new_phase = "approaching"
			var u_urg := clampf((110.0 - _hq561_urgent_timer) / 16.0, 0.0, 1.0)
			var res_u := _eval_hq561_arrival_curve(u_urg)
			pos2 = Vector2(res_u.x, res_u.y)
			yaw = res_u.z
		else:
			new_phase = "berthed"
			pos2 = HQ561_BERTH
			yaw = HQ561_BERTH_YAW
	elif h >= 7.833 and h < 8.50:
		new_phase = "approaching"
		var u := (h - 7.833) / (8.50 - 7.833)
		var res := _eval_hq561_arrival_curve(u)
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
		var u := (h - 14.333) / (15.00 - 14.333)
		var res := _eval_hq561_arrival_curve(u)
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
			hq561_announcement.emit("Tàu HQ-561 đã cập Cảng Đất Liền an toàn — hạ cầu thang đón khách & bốc dỡ nhu yếu phẩm!")
		elif new_phase == "departing":
			hq561_announcement.emit("Tàu HQ-561 thu cầu thang, kéo còi rời Cảng Đất Liền trở về đất liền!")
	_hq561_phase = new_phase

	var move_speed := pos2.distance_to(_hq561_last_pos) / maxf(delta, 0.016) if not immediate else 0.0
	_hq561_last_pos = pos2
	if immediate:
		_hq561_yaw = yaw
	else:
		_hq561_yaw = lerp_angle(_hq561_yaw, yaw, clampf(delta * 3.5, 0.0, 1.0))

	# Animated boarding gangway & swinging deck crane active while berthed at Mainland Port!
	var is_berthed := (new_phase == "berthed")
	var target_deploy := 1.0 if is_berthed else 0.0
	if immediate:
		_hq561_gangway_deploy = target_deploy
	else:
		_hq561_gangway_deploy = move_toward(_hq561_gangway_deploy, target_deploy, delta * 0.65)

	if _hq561_gangway != null:
		# Smoothly lowers from stowed (+83 deg upright) down to slight downward ramp (-4 deg) onto quay!
		_hq561_gangway.rotation.z = lerpf(PI * 0.46, -0.06, _hq561_gangway_deploy)

	if _hq561_crane_pivot != null:
		if is_berthed:
			# Swings smoothly between forward cargo hold (0 deg) and Mainland Quay (-85 deg toward North/-Z)
			var swing := -0.72 + sin(_anim_t * 0.34) * 0.72
			_hq561_crane_pivot.rotation.y = lerpf(_hq561_crane_pivot.rotation.y, swing, clampf(delta * 2.5, 0.0, 1.0))
		else:
			_hq561_crane_pivot.rotation.y = lerpf(_hq561_crane_pivot.rotation.y, 0.0, clampf(delta * 2.0, 0.0, 1.0))

	_apply_ship_buoyancy(_hq561_root, _hq561_hull, pos2, _hq561_yaw, 0.28, 0.07, 1.0 if immediate else clampf(delta * 5.0, 0.0, 1.0))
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
