extends Node3D
class_name SurfaceFleet

## Truong Sa Naval Surface Fleet Orchestrator (Metal iOS 60 FPS, 0 Dynamic Lights)
## 1. HQ-015 Tran Hung Dao (TauKhuTruc.glb, 108m, waterline -4.8m, LOD 2400m):
##    Offshore patrol loop, SSN-189 escort mode, & East Naval Resupply Berth (210, 0, 58)
## 2. TT-400TP HQ-377 Fast Attack Missile Craft (TT400TP_HQ377.glb, 54m):
##    Moored at East Dockyard (178, 0, 16) with rotating radar + GPUParticles3D welding sparks,
##    plus dispatch_hq377_dk1_patrol() sailing past SE Breakwater (228, 34) to DK1/15 (1555, 1315) & back!
## 3. HQ-561 Supply & Passenger Ship (HQ561_Vessel.glb, 56m x 11m):
##    Live 24h schedule via GameState.time_of_day — sails from Southern horizon (z=760),
##    berths at Mainland Passenger Port (-66, 0, -18) during 08:30-11:30 & 15:00-18:00
##    with animated boarding gangway, swinging deck crane, and hq561_announcement signals!

signal hq561_announcement(msg: String)
signal fleet_announcement(msg: String)

const HQ015_RESUPPLY_BERTH := Vector2(210.0, 58.0)
const HQ015_RESUPPLY_YAW: float = PI * 0.5  # Facing West (-X) parallel to East Dockyard / SE channel
const HQ015_PATROL_LOOP: Array[Vector2] = [
	Vector2(520.0, -90.0),
	Vector2(440.0, 265.0),
	Vector2(-120.0, 325.0),
	Vector2(-540.0, 115.0),
	Vector2(-520.0, -335.0),
	Vector2(-90.0, -610.0),
	Vector2(430.0, -510.0),
]

const HQ015_SINHTON_LOOP: Array[Vector2] = [
	Vector2(540.0, 140.0),
	Vector2(1160.0, 480.0),
	Vector2(1480.0, 440.0),
	Vector2(1460.0, 140.0),
	Vector2(980.0, 110.0),
	Vector2(520.0, -60.0),
]

const HQ015_FISHER_ESCORT_LOOP: Array[Vector2] = [
	Vector2(-380.0, 95.0),
	Vector2(-680.0, 180.0),
	Vector2(-860.0, -140.0),
	Vector2(-640.0, -440.0),
	Vector2(-360.0, -180.0),
]

const HQ377_BERTH := Vector2(178.0, 16.0)
const HQ377_BERTH_YAW: float = PI * 0.5  # Facing West (-X) cleanly inside East Dockyard
const DK1_POS := Vector2(1555.0, 1315.0)
const HQ377_DK1_ROUTE: Array[Vector2] = [
	Vector2(146.0, 28.0),
	Vector2(198.0, 58.0),
	Vector2(266.0, 56.0),     # Cleanly past SE Breakwater (228, 34)
	Vector2(760.0, 480.0),
	Vector2(1435.0, 1245.0),  # Approach DK1/15
	Vector2(1660.0, 1250.0),  # Circle East of DK1/15 (radius ~115m)
	Vector2(1620.0, 1425.0),  # Circle South of DK1/15
	Vector2(1445.0, 1385.0),  # Circle West of DK1/15
	Vector2(820.0, 560.0),
	Vector2(266.0, 62.0),     # Return past SE Breakwater (228, 34)
	Vector2(204.0, 48.0),
	Vector2(198.0, 22.0),
	Vector2(178.0, 16.0),     # Final East Dockyard berth
]

const HQ561_BERTH := Vector2(-66.0, -18.0)
const HQ561_BERTH_YAW: float = PI * 0.5  # Facing West (-X): starboard side (+X local -> -Z North) faces Mainland Quay z=-32!
const HQ561_HORIZON_POS := Vector2(-66.0, 760.0)
const HQ561_APPROACH_TURN := Vector2(-18.0, 52.0)

var _anim_t: float = 0.0
var _game_state: Node = null
var _ocean_physics: Node = null

# --- HQ-015 Tran Hung Dao state ---
var _hq015_root: Node3D = null
var _hq015_hull: Node3D = null
var _hq015_wake: MeshInstance3D = null
var _hq015_wake_mat: StandardMaterial3D = null
var _hq015_mode: String = "patrol"  # "patrol", "escort", "resupply"
var _hq015_pos: Vector2 = Vector2(460.0, 180.0)
var _hq015_yaw: float = 0.0
var _hq015_speed: float = 10.5
var _hq015_wp_idx: int = 1
var _hq015_resupply_stage: int = 0  # 0=staging (315,115), 1=approach (258,72), 2=berthed (210,58)

# --- TT-400TP HQ-377 state ---
var _hq377_root: Node3D = null
var _hq377_hull: Node3D = null
var _hq377_radar: Node3D = null
var _hq377_welding_fx: GPUParticles3D = null
var _hq377_weld_glow_mat: StandardMaterial3D = null
var _hq377_wake: MeshInstance3D = null
var _hq377_wake_mat: StandardMaterial3D = null
var _hq377_pos: Vector2 = HQ377_BERTH
var _hq377_yaw: float = HQ377_BERTH_YAW
var _hq377_speed: float = 0.0
var _hq377_on_patrol: bool = false
var _hq377_wp_idx: int = 0
var _hq377_docking: bool = false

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
	_build_hq015_frigate()
	_build_hq377_missile_craft()
	_build_hq561_supply_ship()
	# Initial placement synchronized with live GameState.time_of_day
	_update_hq561(0.016, true)
	_apply_ship_buoyancy(_hq015_root, _hq015_hull, _hq015_pos, _hq015_yaw, 0.24, 0.06, 1.0)
	_apply_ship_buoyancy(_hq377_root, _hq377_hull, _hq377_pos, _hq377_yaw, 0.38, 0.10, 1.0)


func _process(delta: float) -> void:
	_anim_t += delta
	_update_hq015(delta)
	_update_hq377(delta)
	_update_hq561(delta, false)


# ==============================================================================
# 1. HQ-015 TRAN HUNG DAO (Gepard 3.9 Frigate - TauKhuTruc.glb)
# ==============================================================================
func _build_hq015_frigate() -> void:
	_hq015_root = Node3D.new()
	_hq015_root.name = "HQ015_TranHungDao"
	add_child(_hq015_root)

	_hq015_hull = Node3D.new()
	_hq015_hull.name = "HullPivot"
	_hq015_root.add_child(_hq015_hull)
	_add_basic_ship_collider(_hq015_hull, "HQ015HullCollider", Vector3(13.5, 9.0, 102.0), Vector3(0.0, 2.0, 0.0))

	var glb_path := "res://assets/models/TauKhuTruc.glb"
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "TauKhuTrucModel"
				_hq015_hull.add_child(inst)
				# Raw TauKhuTruc.glb bow is -X -> rot_y = -PI/2 aligns bow cleanly to -Z forward!
				WorldBuilderUtils.normalize_ship_glb(inst, 108.0, -4.8, -PI * 0.5, 2400.0)

	# Lightweight emissive nav light beads (0 dynamic lights)
	WorldBuilderUtils.add_box(_hq015_hull, Vector3(-5.8, 12.2, -10.0), Vector3(0.35, 0.35, 0.45), WorldBuilderUtils.get_mat("beacon_red"), false, false)
	WorldBuilderUtils.add_box(_hq015_hull, Vector3( 5.8, 12.2, -10.0), Vector3(0.35, 0.35, 0.45), WorldBuilderUtils.get_mat("beacon_green"), false, false)
	WorldBuilderUtils.add_box(_hq015_hull, Vector3( 0.0, 24.5,  -8.0), Vector3(0.32, 0.40, 0.32), WorldBuilderUtils.get_mat("beacon_white"), false, false)

	var wake_pair := _create_ship_wake_ribbon(_hq015_root, 12.0, 78.0, 92.0)
	_hq015_wake = wake_pair[0]
	_hq015_wake_mat = wake_pair[1]

	_hq015_pos = HQ015_PATROL_LOOP[0]
	var init_dir := HQ015_PATROL_LOOP[1] - _hq015_pos
	_hq015_yaw = atan2(-init_dir.x, -init_dir.y)


func set_hq015_mode(mode: String) -> void:
	var m := mode.to_lower()
	if not ["patrol", "sinhton_patrol", "escort", "escort_fishermen", "intercept", "resupply"].has(m):
		m = "patrol"
	_hq015_mode = m
	_hq015_wp_idx = 0
	match m:
		"resupply":
			_hq015_resupply_stage = 0
			fleet_announcement.emit("HQ-015 Trần Hưng Đạo quay về Quân Cảng Đông tiếp liệu (210, 58).")
		"sinhton_patrol":
			fleet_announcement.emit("HQ-015 Trần Hưng Đạo xuất kích tuần tra bảo vệ Đảo Sinh Tồn (1320, 340)!")
		"escort_fishermen":
			fleet_announcement.emit("HQ-015 Trần Hưng Đạo cơ động hộ tống đội tàu cá ngư dân khu Tây Nam!")
		"intercept":
			fleet_announcement.emit("HQ-015 Trần Hưng Đạo tăng tốc 28 hải lý/giờ đánh chặn mục tiêu lạ ngoài khơi!")
		"escort":
			fleet_announcement.emit("HQ-015 Trần Hưng Đạo vào đội hình hộ tống tàu ngầm SSN-189 Bạch Đằng!")
		_:
			fleet_announcement.emit("HQ-015 Trần Hưng Đạo thực hiện hải trình tuần tra vòng ngoài Trường Sa.")


func get_hq015_mode() -> String:
	return _hq015_mode


func get_fleet_world_positions() -> Dictionary:
	return {
		"hq015": _hq015_pos,
		"hq377": _hq377_pos,
		"hq561": _hq561_last_pos,
		"hq015_mode": _hq015_mode,
		"hq377_patrol": _hq377_on_patrol,
		"hq561_phase": _hq561_phase,
	}


func call_hq561_urgent_supply() -> void:
	_hq561_urgent_timer = 110.0
	hq561_announcement.emit("Tàu HQ-561 nhận lệnh khẩn! Đang cập Cảng Đất Liền (-66, -18) giao quà & hàng tiếp tế!")


func is_hq561_available_for_gifts() -> bool:
	return _hq561_phase == "berthed" or _hq561_urgent_timer > 0.0


func get_fleet_save_state() -> Dictionary:
	return {
		"hq015_mode": _hq015_mode,
		"hq015_pos": [_hq015_pos.x, _hq015_pos.y],
		"hq015_yaw": _hq015_yaw,
		"hq015_wp_idx": _hq015_wp_idx,
		"hq377_patrol": _hq377_on_patrol,
		"hq377_pos": [_hq377_pos.x, _hq377_pos.y],
		"hq377_yaw": _hq377_yaw,
		"hq377_wp_idx": _hq377_wp_idx,
		"hq377_docking": _hq377_docking,
	}


func restore_fleet_save_state(st: Dictionary) -> void:
	if st.is_empty():
		return
	_hq015_mode = str(st.get("hq015_mode", "patrol"))
	var p15: Array = st.get("hq015_pos", [])
	if p15.size() >= 2:
		_hq015_pos = Vector2(float(p15[0]), float(p15[1]))
	_hq015_yaw = float(st.get("hq015_yaw", _hq015_yaw))
	_hq015_wp_idx = int(st.get("hq015_wp_idx", 1))
	_hq377_on_patrol = bool(st.get("hq377_patrol", false))
	var p377: Array = st.get("hq377_pos", [])
	if p377.size() >= 2:
		_hq377_pos = Vector2(float(p377[0]), float(p377[1]))
	_hq377_yaw = float(st.get("hq377_yaw", HQ377_BERTH_YAW))
	_hq377_wp_idx = clampi(int(st.get("hq377_wp_idx", 0)), 0, HQ377_DK1_ROUTE.size() - 1)
	_hq377_docking = bool(st.get("hq377_docking", false))
	_hq015_speed = 0.0
	_hq377_speed = 0.0
	_apply_ship_buoyancy(_hq015_root, _hq015_hull, _hq015_pos, _hq015_yaw, 0.24, 0.06, 1.0)
	_apply_ship_buoyancy(_hq377_root, _hq377_hull, _hq377_pos, _hq377_yaw, 0.36, 0.10, 1.0)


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


func _avoid_marine_obstacles(p: Vector2, ship_margin: float, check_main_shelf: bool = true) -> Vector2:
	var out := p
	# 1. Main Truong Sa island shelf
	if check_main_shelf and _ocean_physics != null and _ocean_physics.get_normalized_island_t(out.x, out.y) < 1.28:
		var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
		var rel := out - island_c
		var a := atan2(rel.y, rel.x)
		out = island_c + rel.normalized() * (float(_ocean_physics.truong_sa_shore_radius(a)) * 1.285)
	# 2. South Naval Causeway [6..22, -108..-10]
	var cx0 := 6.0 - ship_margin
	var cx1 := 22.0 + ship_margin
	var cz0 := -108.0 - ship_margin
	var cz1 := -10.0 + ship_margin
	if out.x > cx0 and out.x < cx1 and out.y > cz0 and out.y < cz1:
		var dl := out.x - cx0
		var dr := cx1 - out.x
		var ds := cz1 - out.y
		var m := minf(minf(dl, dr), ds)
		if m == dl:
			out.x = cx0
		elif m == dr:
			out.x = cx1
		else:
			out.y = cz1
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


func _update_hq015(delta: float) -> void:
	var target_pos := _hq015_pos
	var desired_speed := 10.5
	var docking_now := false

	# During midday 11:45-12:45 in patrol mode, HQ-015 naturally conducts a resupply call at East Berth
	var effective_mode := _hq015_mode
	var tod: float = _game_state.time_of_day if _game_state != null else 6.75
	if _hq015_mode == "patrol" and tod >= 11.75 and tod <= 12.75:
		effective_mode = "resupply"

	if effective_mode == "patrol" or effective_mode == "sinhton_patrol" or effective_mode == "escort_fishermen" or effective_mode == "intercept":
		_hq015_resupply_stage = 0
		var loop := HQ015_PATROL_LOOP
		if effective_mode == "sinhton_patrol":
			loop = HQ015_SINHTON_LOOP
		elif effective_mode == "escort_fishermen":
			loop = HQ015_FISHER_ESCORT_LOOP
		_hq015_wp_idx = _hq015_wp_idx % loop.size()
		target_pos = loop[_hq015_wp_idx]
		if _hq015_pos.distance_to(target_pos) < 42.0:
			_hq015_wp_idx = (_hq015_wp_idx + 1) % loop.size()
			target_pos = loop[_hq015_wp_idx]
		desired_speed = 16.0 if effective_mode == "intercept" else (13.5 if effective_mode == "sinhton_patrol" else 11.5)

	elif effective_mode == "escort":
		_hq015_resupply_stage = 0
		var sub_p: Vector2 = _game_state.sub_pos if _game_state != null else Vector2(68.0, 18.0)
		var raw_sub_d: Vector2 = _game_state.sub_dir if _game_state != null else Vector2(-1.0, 0.0)
		var sub_d := raw_sub_d.normalized() if raw_sub_d.length_squared() > 0.01 else Vector2(-1.0, 0.0)
		var sub_r := Vector2(-sub_d.y, sub_d.x)
		# Escort station 175m off starboard quarter, staying cleanly south/east of harbor if SSN-189 is moored
		if sub_p.distance_to(Vector2(68.0, 18.0)) < 110.0:
			var ang := _anim_t * 0.055
			target_pos = Vector2(280.0 + cos(ang) * 140.0, 235.0 + sin(ang) * 95.0)
			desired_speed = 9.5
		else:
			target_pos = sub_p + sub_r * 165.0 - sub_d * 85.0
			# Keep escort clear of Truong Sa island shelf
			if _ocean_physics != null and _ocean_physics.get_normalized_island_t(target_pos.x, target_pos.y) < 1.38:
				var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
				var rel := target_pos - island_c
				var a := atan2(rel.y, rel.x)
				target_pos = island_c + rel.normalized() * (float(_ocean_physics.truong_sa_shore_radius(a)) * 1.42)
			var dist_s := _hq015_pos.distance_to(target_pos)
			var sub_spd: float = _game_state.sub_speed if _game_state != null else 0.0
			desired_speed = clampf(maxf(sub_spd, 4.0) + dist_s * 0.06, 4.5, 16.0)

	elif effective_mode == "resupply":
		if _hq015_resupply_stage == 0:
			target_pos = Vector2(335.0, 125.0)
			desired_speed = 11.0
			if _hq015_pos.distance_to(target_pos) < 34.0:
				_hq015_resupply_stage = 1
		elif _hq015_resupply_stage == 1:
			target_pos = Vector2(262.0, 70.0)
			desired_speed = 7.0
			if _hq015_pos.distance_to(target_pos) < 22.0:
				_hq015_resupply_stage = 2
		else:
			target_pos = HQ015_RESUPPLY_BERTH
			var d := _hq015_pos.distance_to(target_pos)
			if d < 6.0:
				docking_now = true
			else:
				desired_speed = clampf(d * 0.16, 1.8, 5.5)

	if docking_now:
		_hq015_pos = _hq015_pos.lerp(HQ015_RESUPPLY_BERTH, clampf(delta * 1.2, 0.0, 1.0))
		_hq015_yaw = lerp_angle(_hq015_yaw, HQ015_RESUPPLY_YAW, clampf(delta * 1.4, 0.0, 1.0))
		_hq015_speed = move_toward(_hq015_speed, 0.0, 3.0 * delta)
	else:
		var to_t := target_pos - _hq015_pos
		if to_t.length_squared() > 0.1:
			var want_yaw := atan2(-to_t.x, -to_t.y)
			var err := angle_difference(_hq015_yaw, want_yaw)
			_hq015_yaw = wrapf(_hq015_yaw + clampf(err, -0.34 * delta, 0.34 * delta), -PI, PI)
			if absf(err) > 1.05:
				desired_speed *= 0.45
		_hq015_speed = move_toward(_hq015_speed, desired_speed, 2.8 * delta)
		var fwd := Vector2(-sin(_hq015_yaw), -cos(_hq015_yaw))
		var next_p := _hq015_pos + fwd * _hq015_speed * delta
		# Keep HQ-015 safely clear of Truong Sa shelf, South Causeway, DK1 & 3 Satellite Islands!
		_hq015_pos = _avoid_marine_obstacles(next_p, 28.0, true)

	_apply_ship_buoyancy(_hq015_root, _hq015_hull, _hq015_pos, _hq015_yaw, 0.24, 0.06, clampf(delta * 5.0, 0.0, 1.0))
	_update_wake_ribbon(_hq015_wake, _hq015_wake_mat, _hq015_speed, 14.0)


# ==============================================================================
# 2. TT-400TP HQ-377 FAST ATTACK MISSILE CRAFT (East Dockyard + DK1/15 Patrol)
# ==============================================================================
func _build_hq377_missile_craft() -> void:
	_hq377_root = Node3D.new()
	_hq377_root.name = "TT400TP_HQ377"
	add_child(_hq377_root)

	_hq377_hull = Node3D.new()
	_hq377_hull.name = "HullPivot"
	_hq377_root.add_child(_hq377_hull)
	_add_basic_ship_collider(_hq377_hull, "HQ377HullCollider", Vector3(9.4, 6.5, 52.0), Vector3(0.0, 2.0, 0.0))

	var glb_path := "res://assets/models/TT400TP_HQ377.glb"
	var loaded_glb := false
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "TT400TPModel"
				_hq377_hull.add_child(inst)
				_configure_metal_meshes(inst, 2000.0)
				loaded_glb = true

	if not loaded_glb:
		var m_grey := WorldBuilderUtils.get_mat("roof_metal")
		var m_navy := WorldBuilderUtils.get_mat("navy_steel")
		WorldBuilderUtils.add_box(_hq377_hull, Vector3(0.0, 1.0, 0.0), Vector3(9.2, 4.2, 54.0), m_grey, false, false)
		WorldBuilderUtils.add_box(_hq377_hull, Vector3(0.0, 5.2, -4.0), Vector3(6.2, 4.5, 16.0), m_navy, false, false)

	# Rotating masthead search radar bar at Blender (0, 2.35, 16.65) -> Godot (0, 16.75, -2.35)
	_hq377_radar = Node3D.new()
	_hq377_radar.name = "HQ377RadarBar"
	_hq377_radar.position = Vector3(0.0, 16.75, -2.35)
	_hq377_hull.add_child(_hq377_radar)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	WorldBuilderUtils.add_box(_hq377_radar, Vector3.ZERO, Vector3(3.1, 0.24, 0.34), m_white, false, false)

	# Emissive bridge navigation light beads (0 dynamic lights!)
	WorldBuilderUtils.add_box(_hq377_hull, Vector3(-4.2, 7.1, -6.4), Vector3(0.22, 0.22, 0.30), WorldBuilderUtils.get_mat("beacon_red"), false, false)
	WorldBuilderUtils.add_box(_hq377_hull, Vector3( 4.2, 7.1, -6.4), Vector3(0.22, 0.22, 0.30), WorldBuilderUtils.get_mat("beacon_green"), false, false)
	WorldBuilderUtils.add_box(_hq377_hull, Vector3( 0.0, 17.2, -2.35), Vector3(0.22, 0.26, 0.22), WorldBuilderUtils.get_mat("beacon_white"), false, false)

	# Lightweight GPUParticles3D Dockyard Maintenance Welding Sparks (active when moored!)
	_hq377_welding_fx = GPUParticles3D.new()
	_hq377_welding_fx.name = "DockyardWeldingSparks"
	_hq377_welding_fx.position = Vector3(3.8, 3.3, -4.5)  # Starboard side facing East Dockyard pier
	_hq377_welding_fx.amount = 36
	_hq377_welding_fx.lifetime = 0.65
	_hq377_welding_fx.explosiveness = 0.32
	_hq377_welding_fx.emitting = true
	_hq377_welding_fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hq377_welding_fx.visibility_range_end = 260.0
	_hq377_welding_fx.visibility_aabb = AABB(Vector3(-3.0, -3.0, -3.0), Vector3(6.0, 6.0, 6.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0.65, 1.0, 0.15)
	pmat.spread = 42.0
	pmat.initial_velocity_min = 2.6
	pmat.initial_velocity_max = 6.2
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	pmat.scale_min = 0.6
	pmat.scale_max = 1.25
	_hq377_welding_fx.process_material = pmat

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.06, 0.18, 0.06)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.82, 0.28)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.68, 0.16)
	spark_mat.emission_energy_multiplier = 5.0
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mesh.material = spark_mat
	_hq377_welding_fx.draw_pass_1 = spark_mesh
	_hq377_hull.add_child(_hq377_welding_fx)

	# Emissive welding arc bead (flickers without any OmniLight!)
	_hq377_weld_glow_mat = StandardMaterial3D.new()
	_hq377_weld_glow_mat.albedo_color = Color(0.75, 0.92, 1.0)
	_hq377_weld_glow_mat.emission_enabled = true
	_hq377_weld_glow_mat.emission = Color(0.65, 0.88, 1.0)
	_hq377_weld_glow_mat.emission_energy_multiplier = 4.0
	var arc_bead := WorldBuilderUtils.add_box(_hq377_hull, Vector3(3.8, 3.25, -4.5), Vector3(0.22, 0.22, 0.22), _hq377_weld_glow_mat, false, false)
	arc_bead.name = "WeldingArcBead"

	var wake_pair := _create_ship_wake_ribbon(_hq377_root, 7.5, 42.0, 48.0)
	_hq377_wake = wake_pair[0]
	_hq377_wake_mat = wake_pair[1]


func dispatch_hq377_dk1_patrol() -> void:
	if _hq377_on_patrol:
		return
	_hq377_on_patrol = true
	_hq377_docking = false
	_hq377_wp_idx = 0
	if _hq377_welding_fx != null:
		_hq377_welding_fx.emitting = false
	fleet_announcement.emit("Tàu tên lửa TT-400TP HQ-377 ngừng bảo dưỡng, rời Xưởng Đông xuất kích tuần tra Nhà Giàn DK1/15!")


func recall_hq377_to_dockyard() -> void:
	if not _hq377_on_patrol:
		return
	_hq377_wp_idx = maxi(_hq377_wp_idx, 9)  # Jump onto return leg via SE Breakwater (266, 62)
	fleet_announcement.emit("TT-400TP HQ-377 nhận lệnh rút về Xưởng Bảo Dưỡng Đông.")


func is_hq377_on_patrol() -> bool:
	return _hq377_on_patrol


func _update_hq377(delta: float) -> void:
	if _hq377_radar != null:
		_hq377_radar.rotation.y += delta * (3.6 if _hq377_on_patrol else 1.4)

	if not _hq377_on_patrol:
		# Moored at East Dockyard (178, 0, 16) with intermittent welding sparks
		var weld_burst := sin(_anim_t * 1.7) > -0.15
		if _hq377_welding_fx != null:
			_hq377_welding_fx.emitting = weld_burst
		if _hq377_weld_glow_mat != null:
			var flicker := 0.5 + 0.5 * sin(_anim_t * 37.0)
			_hq377_weld_glow_mat.emission_energy_multiplier = (2.5 + flicker * 4.5) if weld_burst else 0.0
		_hq377_speed = move_toward(_hq377_speed, 0.0, 4.0 * delta)
	else:
		if _hq377_welding_fx != null and _hq377_welding_fx.emitting:
			_hq377_welding_fx.emitting = false
		if _hq377_weld_glow_mat != null:
			_hq377_weld_glow_mat.emission_energy_multiplier = 0.0

		if _hq377_docking:
			_hq377_pos = _hq377_pos.lerp(HQ377_BERTH, clampf(delta * 1.8, 0.0, 1.0))
			_hq377_yaw = lerp_angle(_hq377_yaw, HQ377_BERTH_YAW, clampf(delta * 2.0, 0.0, 1.0))
			_hq377_speed = move_toward(_hq377_speed, 0.0, 5.0 * delta)
			if _hq377_pos.distance_to(HQ377_BERTH) < 0.45 and absf(angle_difference(_hq377_yaw, HQ377_BERTH_YAW)) < 0.03:
				_hq377_pos = HQ377_BERTH
				_hq377_yaw = HQ377_BERTH_YAW
				_hq377_speed = 0.0
				_hq377_on_patrol = false
				_hq377_docking = false
				fleet_announcement.emit("TT-400TP HQ-377 đã cập Xưởng Đông an toàn, tiếp tục bảo dưỡng kỹ thuật.")
		else:
			var wp := HQ377_DK1_ROUTE[_hq377_wp_idx]
			var to_wp := wp - _hq377_pos
			var reach := 28.0 if (_hq377_wp_idx >= 3 and _hq377_wp_idx <= 8) else 10.0
			if to_wp.length() < reach:
				_hq377_wp_idx += 1
				if _hq377_wp_idx == 4:
					fleet_announcement.emit("HQ-377 tiến vào vùng biển Nhà Giàn DK1/15 thực hiện tuần tra bảo vệ!")
				elif _hq377_wp_idx == 8:
					fleet_announcement.emit("HQ-377 hoàn thành tuần tra DK1/15, hành trình quay về Đảo Trường Sa Lớn.")
				if _hq377_wp_idx >= HQ377_DK1_ROUTE.size():
					_hq377_docking = true
				else:
					wp = HQ377_DK1_ROUTE[_hq377_wp_idx]
					to_wp = wp - _hq377_pos

			if not _hq377_docking and to_wp.length_squared() > 0.05:
				var want_yaw := atan2(-to_wp.x, -to_wp.y)
				var err := angle_difference(_hq377_yaw, want_yaw)
				_hq377_yaw = wrapf(_hq377_yaw + clampf(err, -0.78 * delta, 0.78 * delta), -PI, PI)

				# Slow carefully inside dockyard channel, sprint 24 m/s (~46 kt) across open sea to DK1!
				var target_spd := 24.0 if (_hq377_wp_idx >= 3 and _hq377_wp_idx <= 8) else 7.5
				if _hq377_wp_idx >= 11:
					target_spd = clampf(to_wp.length() * 0.25, 2.5, 6.0)
				if absf(err) > 0.85:
					target_spd *= 0.45
				_hq377_speed = move_toward(_hq377_speed, target_spd, 6.0 * delta)
				var fwd := Vector2(-sin(_hq377_yaw), -cos(_hq377_yaw))
				var next_377 := _hq377_pos + fwd * _hq377_speed * delta
				# Guard offshore patrol legs against Satellite Islands, South Causeway & DK1 pilings
				_hq377_pos = _avoid_marine_obstacles(next_377, 18.0, _hq377_wp_idx >= 3 and _hq377_wp_idx <= 8)

	_apply_ship_buoyancy(_hq377_root, _hq377_hull, _hq377_pos, _hq377_yaw, 0.36, 0.10, clampf(delta * 6.0, 0.0, 1.0))
	_update_wake_ribbon(_hq377_wake, _hq377_wake_mat, _hq377_speed, 22.0)


# ==============================================================================
# 3. HQ-561 SUPPLY & PASSENGER SHIP (24h Live Schedule: 08:30-11:30 & 15:00-18:00)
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
	# When HQ-561 faces West (yaw = +PI/2), local +X points North (-Z) right onto the Mainland Quay!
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
	# Generous V-wake footprint so soft feathery Kelvin arms spread organically astern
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
