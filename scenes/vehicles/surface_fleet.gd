extends Node3D
class_name SurfaceFleet

## Truong Sa Naval Surface Fleet Orchestrator (V5.0 Wave 3 — Metal iOS 60 FPS, 0 Dynamic Lights)
## - Vietnam Navy Transport Ship HQ-571 Truong Sa (Class K122, 68.0m x 12.6m, HQ571ModelBuilder):
##   Continuous 5-phase velocity-integrated maritime state machine with Cubic Bezier arc-length
##   splines (zero teleport, zero speed burst, zero mid-channel freeze):
##     1. offshore_cruise   (South patrol z ~ 420-680m at 19-22 km/h)
##     2. channel_approach  (Live position -> channel buoy (-120, 140) -> graceful arc to (-66, 8) facing West)
##     3. berthing_lateral  (Bow/stern lateral thruster slide (-66, 8) -> (-66, -24.8) at 0.8-1.2 m/s + 10m horn blast)
##     4. berthed           (Wave-locked at (-66.0, 0.0, -24.8), 4 mooring ropes, gangway & twin live cargo cranes)
##     5. departing         (Stow gangway/ropes -> horn -> lateral unberth to (-66, 10) -> channel exit to offshore)
## - Preserves 100% of external APIs, signals, and SaveManager/IslandCommandManager/CommanderTablet keys!
## - Molniya 1241.8 HQ-375 inside the Floating Drydock is rendered inside NavalDockyard via Molniya12418Builder (HQ-377/378 replaced by CSB 8005 in v11.0.0).

signal hq561_announcement(msg: String)
signal fleet_announcement(msg: String)

const DK1_POS := Vector2(1555.0, 1315.0)
const OIL_RIG_CENTER := Vector2(220.0, 2620.0)
const FSO_CENTER := Vector2(550.0, 2710.0)
const HQ561_BERTH := Vector2(-66.0, -24.8)
const HQ561_BERTH_YAW: float = PI * 0.5  # Facing West (-X): starboard (+X local -> -Z North) kisses Mainland Port fenders z=-31.46!
const HQ561_CHANNEL_BUOY := Vector2(-120.0, 140.0)
const HQ561_STAGE_POS := Vector2(-66.0, 8.0)
const HQ561_DEPART_STAGE_POS := Vector2(-66.0, 10.0)
const HQ561_HORIZON_POS := Vector2(-66.0, 560.0)

# Maritime speed calibration (metric m/s & km/h)
const MAX_OFFSHORE_MPS: float = 7.20         # ~25.9 km/h normal offshore ceiling
const URGENT_OFFSHORE_MPS: float = 9.26      # ~33.3 km/h urgent offshore ceiling
const CRUISE_PATROL_MPS: float = 5.66        # ~20.4 km/h steady offshore cruise
const CHANNEL_ENTRY_MPS: float = 5.14        # ~18.5 km/h entering harbor channel
const CHANNEL_MID_MPS: float = 2.06          # ~7.4 km/h inner harbor channel
const CHANNEL_STAGE_MPS: float = 1.80        # ~6.5 km/h approaching staging point
const LATERAL_BERTH_MAX_MPS: float = 1.15    # 0.8-1.2 m/s sideways thruster berthing
const LATERAL_UNBERTH_MPS: float = 1.05      # 0.8-1.2 m/s sideways thruster unberthing

const OFFSHORE_PATROL_CENTER := Vector2(-90.0, 625.0)
const OFFSHORE_PATROL_RX: float = 220.0
const OFFSHORE_PATROL_RZ: float = 115.0      # Spans X[-310..130], Z[510..740] (strictly 80m south of Express!)

const LUT_SAMPLES: int = 32
const HQ561_STERN_WAKE_Z: float = 33.2        # 68.0m hull (bow -34.0, stern +34.0) -> transom wake anchor
const HQ561_WAKE_MAX_DIST_SQ: float = 540.0 * 540.0
const HQ561_TURN_HEEL_GAIN: float = 0.135     # Displacement-hull outward centripetal heel gain
const HQ561_MAX_TURN_HEEL_RAD: float = 0.14   # Safe outward heel clamp (+-8.0 deg)

# --- Express Passenger Ferry "Truong Sa Express" (20.0m x 5.6m, <= 4 DC, 0 Dynamic Lights) ---
# Alternates cleanly with HQ-571: docked starboard-alongside East Express Floating Pier South face (Z = -25.0)
# during 06:00-07:30, 11:45-14:00, 18:15-22:00 (clears HQ-571 stern X<=-32.0 by 2.5m & pontoon Z<=-25.0 by 0.2m)!
const EXPRESS_BERTH := Vector2(-19.5, -22.0)
const EXPRESS_BERTH_YAW: float = PI * 0.5     # Facing West (-X): bow/stern X[-29.5..-9.5], starboard (-Z) meets Floating Pier Z=-25.0!
const EXPRESS_STAGE_POS := Vector2(-19.5, 3.0)
const EXPRESS_DEPART_STAGE_POS := Vector2(-20.0, 5.0)
const EXPRESS_ENTRY_WAYPOINT := Vector2(-38.0, 125.0)
const EXPRESS_PATROL_CENTER := Vector2(130.0, 345.0)
const EXPRESS_PATROL_RX: float = 185.0
const EXPRESS_PATROL_RZ: float = 85.0         # Spans X[-55..315], Z[260..430] (clears HQ-571 >= 80m & PSV X>=365!)
const EXPRESS_CRUISE_MPS: float = 9.45        # ~34.0 km/h brisk express passenger ferry cruise
const EXPRESS_APPROACH_MPS: float = 6.20      # ~22.3 km/h harbor approach
const EXPRESS_STAGE_MPS: float = 2.40         # ~8.6 km/h inner harbor alignment
const EXPRESS_LATERAL_MPS: float = 1.45       # Smooth final docking slide into East Floating Pier
const EXPRESS_STERN_WAKE_Z: float = 9.85      # 20.0m hull (bow -10.0, stern +10.0)
const EXPRESS_WAKE_MAX_DIST_SQ: float = 420.0 * 420.0
const EXPRESS_TURN_HEEL_GAIN: float = 0.085
const EXPRESS_MAX_TURN_HEEL_RAD: float = 0.13

# Zero-alloc satellite island obstacle parameters for _avoid_marine_obstacles()
const SAT_ISLAND_0_POS := Vector2(-720.0, -1650.0)
const SAT_ISLAND_0_RAD := Vector2(92.0, 62.0)
const SAT_ISLAND_1_POS := Vector2(1320.0, 340.0)
const SAT_ISLAND_1_RAD := Vector2(78.0, 50.0)
const SAT_ISLAND_2_POS := Vector2(-1350.0, -280.0)
const SAT_ISLAND_2_RAD := Vector2(86.0, 56.0)

var _anim_t: float = 0.0
var _game_state: Node = null
var _ocean_physics: Node = null
var _audio_mgr: Node = null

# --- HQ-571 Truong Sa (preserved internal/save contract names for SaveManager & IslandCommandManager) ---
var _hq561_root: Node3D = null
var _hq561_hull: Node3D = null
var _hq561_radar: Node3D = null
var _hq561_cranes: Array[Node3D] = []
var _hq561_gangway: Node3D = null
var _hq561_gangway_collider: CollisionShape3D = null
var _hq561_mooring_lines: MeshInstance3D = null
var _hq561_thruster_port: MeshInstance3D = null
var _hq561_thruster_port_mat: StandardMaterial3D = null
var _hq561_thruster_stbd: MeshInstance3D = null
var _hq561_thruster_stbd_mat: StandardMaterial3D = null
var _hq561_wake: CurvedWakeTrail = null

var _hq561_phase: String = "offshore_cruise"  # "offshore_cruise", "channel_approach", "berthing_lateral", "berthed", "departing"
var _hq561_gangway_deploy: float = 0.0
var _hq561_buoyancy_blend: float = 1.0
var _hq561_yaw: float = -PI * 0.5
var _hq561_pos: Vector2 = Vector2(-90.0, 740.0)
var _hq561_last_pos: Vector2 = Vector2(-90.0, 740.0)
var _hq561_speed: float = CRUISE_PATROL_MPS
var _hq561_urgent_timer: float = 0.0          # Preserved exact variable name for SaveManager.gd!

# 2nd-order damped spring-mass-damper buoyancy & turning curvature state (zero alloc in _process!)
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _hq561_pitch_rad: float = 0.0
var _hq561_roll_rad: float = 0.0
var _hq561_prev_yaw: float = -PI * 0.5
var _hq561_yaw_rate_smooth: float = 0.0
var _hq561_turn_heel: float = 0.0
var _hq561_prev_wake_pos: Vector2 = Vector2(-90.0, 740.0)
var _idle_proc_accum: float = 0.0

# Continuous 5-phase maritime navigation state (zero runtime allocations in _process!)
var _last_clock_h: float = -1.0
var _offshore_patrol_angle: float = 0.35
var _approach_has_leg0: bool = false
var _approach_on_leg1: bool = false
var _approach_dist: float = 0.0
var _depart_stage: int = 0                    # 0 = stowing, 1 = lateral unberth, 2 = channel exit spline
var _depart_stow_timer: float = 0.0
var _depart_dist: float = 0.0
var _arrival_horn_played: bool = false
var _urgent_announced_approach: bool = false

# Pre-allocated Cubic Bezier spline parameters & arc-length lookup tables (zero alloc in _process!)
var _sp0_p0: Vector2 = Vector2.ZERO
var _sp0_p1: Vector2 = Vector2.ZERO
var _sp0_p2: Vector2 = Vector2.ZERO
var _sp0_p3: Vector2 = Vector2.ZERO
var _sp0_len: float = 1.0
var _sp0_lut: PackedFloat32Array = PackedFloat32Array()

var _sp1_p0: Vector2 = Vector2.ZERO
var _sp1_p1: Vector2 = Vector2.ZERO
var _sp1_p2: Vector2 = Vector2.ZERO
var _sp1_p3: Vector2 = Vector2.ZERO
var _sp1_len: float = 1.0
var _sp1_lut: PackedFloat32Array = PackedFloat32Array()

# --- Truong Sa Express Fast Passenger Ferry state (zero allocations in _process!) ---
var _express_root: Node3D = null
var _express_hull: Node3D = null
var _express_mooring_rig: MeshInstance3D = null
var _express_gangway_collider: CollisionShape3D = null
var _express_wake: CurvedWakeTrail = null
var _express_hull_mat: StandardMaterial3D = null
var _express_nav_mat: StandardMaterial3D = null
var _express_mooring_mat: StandardMaterial3D = null
var _express_last_night_factor: float = -1.0
var _express_phase: String = "offshore_cruise"
var _express_pos: Vector2 = Vector2(130.0, 430.0)
var _express_last_pos: Vector2 = Vector2(130.0, 430.0)
var _express_yaw: float = -PI * 0.5
var _express_speed: float = EXPRESS_CRUISE_MPS
var _express_buoyancy_blend: float = 1.0
var _express_heave_vel: float = 0.0
var _express_pitch_vel: float = 0.0
var _express_roll_vel: float = 0.0
var _express_pitch_rad: float = 0.0
var _express_roll_rad: float = 0.0
var _express_prev_yaw: float = -PI * 0.5
var _express_yaw_rate_smooth: float = 0.0
var _express_turn_heel: float = 0.0
var _express_prev_wake_pos: Vector2 = Vector2(130.0, 430.0)
var _express_last_clock_h: float = -1.0
var _express_patrol_angle: float = 1.25
var _express_approach_has_leg0: bool = false
var _express_approach_on_leg1: bool = false
var _express_approach_dist: float = 0.0
var _express_depart_stage: int = 0
var _express_depart_stow_timer: float = 0.0
var _express_depart_dist: float = 0.0
var _exp_sp0_p0: Vector2 = Vector2.ZERO
var _exp_sp0_p1: Vector2 = Vector2.ZERO
var _exp_sp0_p2: Vector2 = Vector2.ZERO
var _exp_sp0_p3: Vector2 = Vector2.ZERO
var _exp_sp0_len: float = 1.0
var _exp_sp0_lut: PackedFloat32Array = PackedFloat32Array()
var _exp_sp1_p0: Vector2 = Vector2.ZERO
var _exp_sp1_p1: Vector2 = Vector2.ZERO
var _exp_sp1_p2: Vector2 = Vector2.ZERO
var _exp_sp1_p3: Vector2 = Vector2.ZERO
var _exp_sp1_len: float = 1.0
var _exp_sp1_lut: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_sp0_lut.resize(LUT_SAMPLES + 1)
	_sp1_lut.resize(LUT_SAMPLES + 1)
	_exp_sp0_lut.resize(LUT_SAMPLES + 1)
	_exp_sp1_lut.resize(LUT_SAMPLES + 1)
	_build_hq561_supply_ship()
	_build_express_passenger_ferry()
	# Initial placement synchronized cleanly with live GameState.time_of_day
	_update_hq561(0.016, true)
	_update_express_ferry(0.016, true)


func _exit_tree() -> void:
	if _ocean_physics != null and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint("hq571")
		_ocean_physics.unregister_ship_footprint("truong_sa_express")
	if _hq561_wake != null and is_instance_valid(_hq561_wake):
		_hq561_wake.clear_trail()
	_hq561_wake = null
	_hq561_root = null
	_hq561_hull = null
	_hq561_radar = null
	_hq561_cranes.clear()
	_hq561_gangway = null
	_hq561_gangway_collider = null
	_hq561_mooring_lines = null
	_hq561_thruster_port = null
	_hq561_thruster_port_mat = null
	_hq561_thruster_stbd = null
	_hq561_thruster_stbd_mat = null
	_sp0_lut.clear()
	_sp1_lut.clear()
	if _express_wake != null and is_instance_valid(_express_wake):
		_express_wake.clear_trail()
	_express_wake = null
	_express_root = null
	_express_hull = null
	_express_mooring_rig = null
	_express_gangway_collider = null
	_express_hull_mat = null
	_express_nav_mat = null
	_express_mooring_mat = null
	_express_last_night_factor = -1.0
	_exp_sp0_lut.clear()
	_exp_sp1_lut.clear()
	_game_state = null
	_ocean_physics = null
	_audio_mgr = null


func _process(delta: float) -> void:
	var dt := minf(delta, 0.10)
	var in_other_interior := (
		InteriorManager != null
		and InteriorManager.is_in_interior()
		and InteriorManager.current_building_id != "commander_home"
		and not InteriorManager.is_external_uav_pilot_view_active()
	)
	var far_away := false
	if not in_other_interior:
		var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
		if cam != null and is_instance_valid(cam):
			var cp := Vector2(cam.global_position.x, cam.global_position.z)
			if cp.distance_squared_to(_hq561_last_pos) > 1500.0 * 1500.0 and cp.distance_squared_to(_express_last_pos) > 1500.0 * 1500.0:
				far_away = true
	if in_other_interior or far_away:
		_idle_proc_accum += dt
		if _idle_proc_accum < 0.25:
			return
		dt = minf(_idle_proc_accum, 0.10)
		_idle_proc_accum = 0.0
	else:
		_idle_proc_accum = 0.0
	_anim_t += dt
	_update_hq561(dt, false)
	_update_express_ferry(dt, false)


func get_hq561_pos_xz() -> Vector2:
	return _hq561_last_pos


func get_express_ferry_pos_xz() -> Vector2:
	return _express_last_pos


func get_express_ferry_status() -> String:
	match _express_phase:
		"channel_approach", "berthing_lateral":
			return "Tàu Cao Tốc Trường Sa Express đang tiến vào Bến Đông Cảng Đất Liền"
		"berthed":
			return "Tàu Cao Tốc Trường Sa Express đang neo đón khách tại Bến Đông Cảng Đất Liền"
		"departing":
			return "Tàu Cao Tốc Trường Sa Express đang rời Bến Đông Cảng Đất Liền ra khơi"
		_:
			return "Tàu Cao Tốc Trường Sa Express đang hải trình ngoài khơi (Cập bến 06:00-07:30, 11:45-14:00 & 18:15-22:00)"


func get_fleet_world_positions() -> Dictionary:
	return {
		"hq561": _hq561_last_pos,
		"hq561_phase": _hq561_phase,
		"express_ferry": _express_last_pos,
		"express_ferry_phase": _express_phase,
		"hq375": Vector2(303.0, 58.0),
		"csb8005": Vector2(OPV1800Vessel.BERTH_POS.x, OPV1800Vessel.BERTH_POS.z),
		"csb8002": Vector2(CSB8002Vessel.BERTH_POS.x, CSB8002Vessel.BERTH_POS.z),
		"csb8002_mode": "standby",
	}


func call_hq561_urgent_supply() -> void:
	_hq561_urgent_timer = 110.0
	if _hq561_phase == "berthed":
		hq561_announcement.emit("Tàu Vận Tải Hải Quân HQ-571 Trường Sa đang neo tại Cảng Đất Liền — sẵn sàng bàn giao quà & nhu yếu phẩm khẩn cấp!")
		return
	if _hq561_phase == "departing" and _depart_stage == 0:
		_hq561_phase = "berthed"
		hq561_announcement.emit("Tàu Vận Tải Hải Quân HQ-571 Trường Sa hủy lệnh rời bến — tiếp tục neo tại Cảng Đất Liền giao hàng khẩn cấp!")
		return
	if _hq561_phase == "departing" and _depart_stage == 1:
		_hq561_phase = "berthing_lateral"
		_arrival_horn_played = false
		hq561_announcement.emit("Tàu Vận Tải Hải Quân HQ-571 Trường Sa đảo chiều chân vịt mạn, cập trở lại Cảng Đất Liền giao hàng khẩn cấp!")
		return
	if _hq561_phase == "channel_approach" or _hq561_phase == "berthing_lateral":
		hq561_announcement.emit("Tàu Vận Tải Hải Quân HQ-571 Trường Sa nhận lệnh khẩn! Đang tăng tốc vào luồng cập Cảng Đất Liền!")
		return
	# Smoothly transition into channel_approach from exact current live position (ZERO teleport!)
	_urgent_announced_approach = true
	_begin_channel_approach_from_live(false)
	hq561_announcement.emit("Tàu Vận Tải Hải Quân HQ-571 Trường Sa nhận lệnh khẩn! Đang chuyển hướng tiến vào Cảng Đất Liền giao quà & hàng tiếp tế!")


func is_hq561_available_for_gifts() -> bool:
	return _hq561_phase == "berthed" or _hq561_urgent_timer > 0.0


func get_fleet_save_state() -> Dictionary:
	return {
		"hq561_urgent": _hq561_urgent_timer,
	}


func restore_fleet_save_state(st: Dictionary) -> void:
	if st.is_empty():
		return
	# Safely ignore any legacy V3 surface_fleet keys (hq015_*, hq377_*) without error!
	_hq561_urgent_timer = float(st.get("hq561_urgent", 0.0))
	if _hq561_urgent_timer > 0.0 and _hq561_phase == "offshore_cruise":
		_urgent_announced_approach = true
		_begin_channel_approach_from_live(false)


func reset_for_session_sync() -> void:
	_hq561_urgent_timer = 0.0
	_urgent_announced_approach = false
	_arrival_horn_played = false
	_depart_stage = 0
	_depart_stow_timer = 0.0
	_depart_dist = 0.0
	_approach_has_leg0 = false
	_approach_on_leg1 = false
	_approach_dist = 0.0
	_last_clock_h = -1.0
	_express_depart_stage = 0
	_express_depart_stow_timer = 0.0
	_express_depart_dist = 0.0
	_express_approach_has_leg0 = false
	_express_approach_on_leg1 = false
	_express_approach_dist = 0.0
	_express_last_clock_h = -1.0
	if _game_state == null:
		_game_state = get_node_or_null("/root/GameState")
	_update_hq561(0.016, true)
	_update_express_ferry(0.016, true)


func get_hq561_status() -> String:
	match _hq561_phase:
		"channel_approach":
			return "Tàu Vận Tải Hải Quân HQ-571 Trường Sa đang tiến vào luồng Cảng Đất Liền"
		"berthing_lateral":
			return "Tàu Vận Tải Hải Quân HQ-571 Trường Sa đang dùng chân vịt mũi/lái cập mạn Cảng Đất Liền"
		"berthed":
			return "Tàu Vận Tải Hải Quân HQ-571 Trường Sa đang neo tại Cảng Đất Liền (Lên/xuống tàu & bốc dỡ hàng)"
		"departing":
			return "Tàu Vận Tải Hải Quân HQ-571 Trường Sa đang rời Cảng Đất Liền ra hải trình"
		_:
			return "Tàu Vận Tải Hải Quân HQ-571 Trường Sa đang hải trình ngoài khơi (Cập bến 08:30-11:30 & 15:00-18:00)"


func _play_ship_horn() -> void:
	if _audio_mgr != null and _audio_mgr.has_method("play_ship_horn"):
		_audio_mgr.call("play_ship_horn")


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


func _push_out_ellipse_2d(p: Vector2, center: Vector2, rx: float, rz: float) -> Vector2:
	var d := p - center
	var ne := Vector2(d.x / rx, d.y / rz)
	var el := ne.length()
	if el < 1.0 and el > 0.0001:
		var pn := ne / el
		return center + Vector2(pn.x * rx, pn.y * rz)
	return p


func _avoid_marine_obstacles(p: Vector2, ship_margin: float, check_main_shelf: bool = true, self_ship_id: String = "") -> Vector2:
	var out := p
	# 1. Main Truong Sa island shelf
	if check_main_shelf and _ocean_physics != null and _ocean_physics.get_normalized_island_t(out.x, out.y) < 1.28:
		var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
		var rel := out - island_c
		var a := atan2(rel.y, rel.x)
		out = island_c + rel.normalized() * (float(_ocean_physics.truong_sa_shore_radius(a)) * 1.285)
	# 2. South Naval Causeway & Expanded Naval Port Complex + Relocated HQ-179 Deepwater Pier
	out = _push_out_rect_2d(out, 6.0 - ship_margin, 22.0 + ship_margin, -108.0 - ship_margin, -10.0 + ship_margin)
	out = _push_out_rect_2d(out, 10.0 - ship_margin, 250.0 + ship_margin, -10.0 - ship_margin, 6.0 + ship_margin)
	out = _push_out_rect_2d(out, 142.0 - ship_margin, 174.0 + ship_margin, 6.0 - ship_margin, 100.0 + ship_margin)
	out = _push_out_rect_2d(out, 194.0 - ship_margin, 226.0 + ship_margin, 6.0 - ship_margin, 108.0 + ship_margin)
	out = _push_out_rect_2d(out, 250.0 - ship_margin, 354.0 + ship_margin, -14.0 - ship_margin, 14.0 + ship_margin)
	out = _push_out_rect_2d(out, 292.0 - ship_margin, 314.0 + ship_margin, 14.0 - ship_margin, 96.0 + ship_margin)
	out = _push_out_rect_2d(out, 346.0 - ship_margin, 364.0 + ship_margin, -14.0 - ship_margin, 124.0 + ship_margin)
	out = _push_out_rect_2d(out, 322.0 - ship_margin, 364.0 + ship_margin, 110.0 - ship_margin, 124.0 + ship_margin)
	# Relocated HQ-179 Approach Trestle X[354..402], Z[-10..4] & OuterFrigatePier X[402..420], Z[-10..150]
	out = _push_out_rect_2d(out, 354.0 - ship_margin, 402.0 + ship_margin, -10.0 - ship_margin, 4.0 + ship_margin)
	out = _push_out_rect_2d(out, 402.0 - ship_margin, 420.0 + ship_margin, -10.0 - ship_margin, 150.0 + ship_margin)
	# Mainland Port Quay & East Express Floating Pier X[-16.9..-9.5], Z[-36.5..-25.0]
	out = _push_out_rect_2d(out, -110.0 - ship_margin, -16.9 + ship_margin, -48.0 - ship_margin, -32.0 + ship_margin)
	out = _push_out_rect_2d(out, -16.9 - ship_margin, -9.5 + ship_margin, -36.5 - ship_margin, -25.0 + ship_margin)
	# 3. DK1/15 pilings, Offshore Oil Rig Dai Hung-TS & FSO Truong Sa-01
	var dk_rel := out - DK1_POS
	var dk_min := 28.0 + ship_margin
	var dk_len := dk_rel.length()
	if dk_len < dk_min and dk_len > 0.001:
		out = DK1_POS + (dk_rel / dk_len) * dk_min
	var rig_rel := out - OIL_RIG_CENTER
	var rig_min := 36.0 + ship_margin
	var rig_len := rig_rel.length()
	if rig_len < rig_min:
		out = OIL_RIG_CENTER + ((rig_rel / rig_len) if rig_len > 0.001 else Vector2(-1.0, 0.0)) * rig_min
	var fso_rel := out - FSO_CENTER
	var fso_min := 56.0 + ship_margin
	var fso_len := fso_rel.length()
	if fso_len < fso_min:
		out = FSO_CENTER + ((fso_rel / fso_len) if fso_len > 0.001 else Vector2(0.0, 1.0)) * fso_min
	# 4. 3 Satellite Islands (zero heap allocation!)
	out = _push_out_ellipse_2d(out, SAT_ISLAND_0_POS, SAT_ISLAND_0_RAD.x + ship_margin, SAT_ISLAND_0_RAD.y + ship_margin)
	out = _push_out_ellipse_2d(out, SAT_ISLAND_1_POS, SAT_ISLAND_1_RAD.x + ship_margin, SAT_ISLAND_1_RAD.y + ship_margin)
	out = _push_out_ellipse_2d(out, SAT_ISLAND_2_POS, SAT_ISLAND_2_RAD.x + ship_margin, SAT_ISLAND_2_RAD.y + ship_margin)
	# 5. Dynamic two-way ship-to-ship avoidance via OceanPhysics Contract #1
	if not self_ship_id.is_empty() and _ocean_physics != null and _ocean_physics.has_method("push_out_other_ships"):
		out = _ocean_physics.push_out_other_ships(self_ship_id, out, maxf(6.5, ship_margin * 0.42))
	return out


# ==============================================================================
# HQ-571 TRUONG SA BUILDER HOOKUP (Procedural K122, < 8 DC, 0 Dynamic Lights)
# ==============================================================================
func _build_hq561_supply_ship() -> void:
	_hq561_root = Node3D.new()
	_hq561_root.name = "HQ561_SupplyShip"
	add_child(_hq561_root)

	_hq561_hull = Node3D.new()
	_hq561_hull.name = "HullPivot"
	_hq561_hull.rotation_order = EULER_ORDER_YXZ
	_hq561_root.add_child(_hq561_hull)
	# Solid Layer-1 hull collider fitted to 68.0m x 12.6m K122 hull
	_add_basic_ship_collider(_hq561_hull, "HQ561HullCollider", Vector3(12.2, 8.2, 66.0), Vector3(0.0, 2.8, 0.0))

	var pier_y: float = float(_ocean_physics.get("ISLAND_PIER_Y")) if _ocean_physics != null else 2.85
	var built: Dictionary = HQ571ModelBuilder.build_hq571(_hq561_hull, pier_y)

	_hq561_radar = built.get("radar_pivot", null) as Node3D

	_hq561_cranes.clear()
	var raw_cranes: Variant = built.get("crane_pivots", [])
	if raw_cranes is Array:
		for c_item: Variant in (raw_cranes as Array):
			if c_item is Node3D:
				_hq561_cranes.append(c_item as Node3D)

	var rig_v: Variant = built.get("mooring_rig", {})
	if rig_v is Dictionary:
		var rig := rig_v as Dictionary
		_hq561_mooring_lines = rig.get("ropes", null) as MeshInstance3D
		_hq561_gangway = rig.get("gangway_pivot", null) as Node3D
		_hq561_gangway_collider = rig.get("gangway_collider", null) as CollisionShape3D

	var foam_v: Variant = built.get("thruster_foam", {})
	if foam_v is Dictionary:
		var foam := foam_v as Dictionary
		_hq561_thruster_port = foam.get("port_mesh", null) as MeshInstance3D
		_hq561_thruster_port_mat = foam.get("port_mat", null) as StandardMaterial3D
		_hq561_thruster_stbd = foam.get("stbd_mesh", null) as MeshInstance3D
		_hq561_thruster_stbd_mat = foam.get("stbd_mat", null) as StandardMaterial3D

	# Persistent World-Space Curved Wake Trail (1 DC active underway < 540m, 0 DC moored/far, cast_shadow OFF)
	_hq561_wake = CurvedWakeTrail.new()
	_hq561_wake.name = "HQ571CurvedWake"
	_hq561_wake.set_meta("no_batch", true)
	_hq561_wake.configure(5.4, 14.0, 2.8, 14.0)
	_hq561_wake.visibility_range_end = 540.0
	_hq561_root.add_child(_hq561_wake)


# ==============================================================================
# CUBIC BEZIER ARC-LENGTH SPLINE MATH (Zero Allocations in _process!)
# ==============================================================================
static func _eval_cubic(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u := clampf(t, 0.0, 1.0)
	var omt := 1.0 - u
	var omt2 := omt * omt
	var u2 := u * u
	return p0 * (omt2 * omt) + p1 * (3.0 * omt2 * u) + p2 * (3.0 * omt * u2) + p3 * (u2 * u)


static func _eval_cubic_deriv(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, t: float) -> Vector2:
	var u := clampf(t, 0.0, 1.0)
	var omt := 1.0 - u
	return (p1 - p0) * (3.0 * omt * omt) + (p2 - p1) * (6.0 * omt * u) + (p3 - p2) * (3.0 * u * u)


static func _rebuild_arc_lut(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, lut: PackedFloat32Array) -> float:
	lut[0] = 0.0
	var prev := p0
	var accum := 0.0
	for i in range(1, LUT_SAMPLES + 1):
		var u := float(i) / float(LUT_SAMPLES)
		var cur := _eval_cubic(p0, p1, p2, p3, u)
		accum += prev.distance_to(cur)
		lut[i] = accum
		prev = cur
	return maxf(accum, 0.01)


static func _dist_to_u(lut: PackedFloat32Array, total_len: float, dist: float) -> float:
	var d := clampf(dist, 0.0, total_len)
	for i in range(1, LUT_SAMPLES + 1):
		var s1 := lut[i]
		if d <= s1:
			var s0 := lut[i - 1]
			var seg := maxf(s1 - s0, 0.0001)
			var frac := (d - s0) / seg
			return (float(i - 1) + frac) / float(LUT_SAMPLES)
	return 1.0


func _build_final_channel_arc_leg1() -> void:
	# Wide graceful port-turning arc from Channel Buoy (-120, 140) sweeping out to x~-38, z~35
	# and aligning bow dead West (yaw = PI * 0.5) at parallel staging point (-66.0, 8.0)!
	_sp1_p0 = HQ561_CHANNEL_BUOY
	_sp1_p1 = Vector2(-36.0, 96.0)
	_sp1_p2 = Vector2(-14.0, 8.0)
	_sp1_p3 = HQ561_STAGE_POS
	_sp1_len = _rebuild_arc_lut(_sp1_p0, _sp1_p1, _sp1_p2, _sp1_p3, _sp1_lut)


func _begin_channel_approach_from_live(silent: bool) -> void:
	_hq561_phase = "channel_approach"
	_approach_dist = 0.0
	_arrival_horn_played = false

	# Check if ship is already positioned gracefully East-South-East of staging point in inner channel
	var live_fwd := Vector2(-sin(_hq561_yaw), -cos(_hq561_yaw))
	if _hq561_pos.x > -46.0 and _hq561_pos.y > 12.0 and _hq561_pos.y < 108.0:
		# Direct graceful arc into (-66.0, 8.0) aligned West
		_approach_has_leg0 = false
		_approach_on_leg1 = true
		var d_stage := _hq561_pos.distance_to(HQ561_STAGE_POS)
		_sp1_p0 = _hq561_pos
		_sp1_p1 = _hq561_pos + live_fwd * clampf(d_stage * 0.36, 16.0, 52.0)
		_sp1_p1.y = maxf(_sp1_p1.y, 12.0)
		_sp1_p2 = Vector2(-18.0, 8.0)
		_sp1_p3 = HQ561_STAGE_POS
		_sp1_len = _rebuild_arc_lut(_sp1_p0, _sp1_p1, _sp1_p2, _sp1_p3, _sp1_lut)
	else:
		# Full 2-leg approach: Leg 0 (exact live pos -> Channel Buoy (-120, 140)) + Leg 1 (Buoy -> Staging (-66, 8))
		_build_final_channel_arc_leg1()
		var d_buoy := _hq561_pos.distance_to(HQ561_CHANNEL_BUOY)
		if d_buoy < 18.0:
			_approach_has_leg0 = false
			_approach_on_leg1 = true
			# Blend start seamlessly from exact live position onto Leg 1
			_sp1_p0 = _hq561_pos
			_sp1_len = _rebuild_arc_lut(_sp1_p0, _sp1_p1, _sp1_p2, _sp1_p3, _sp1_lut)
		else:
			_approach_has_leg0 = true
			_approach_on_leg1 = false
			var buoy_exit_dir := (_sp1_p1 - _sp1_p0).normalized()
			_sp0_p0 = _hq561_pos
			_sp0_p1 = _hq561_pos + live_fwd * clampf(d_buoy * 0.34, 24.0, 130.0)
			_sp0_p1.y = maxf(_sp0_p1.y, 68.0)
			_sp0_p2 = HQ561_CHANNEL_BUOY - buoy_exit_dir * clampf(d_buoy * 0.32, 28.0, 115.0)
			_sp0_p2.y = maxf(_sp0_p2.y, 155.0)
			_sp0_p3 = HQ561_CHANNEL_BUOY
			_sp0_len = _rebuild_arc_lut(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, _sp0_lut)

	if not silent and not _urgent_announced_approach:
		hq561_announcement.emit("Loa Cảng Đất Liền: Tàu Vận Tải Hải Quân HQ-571 Trường Sa từ đất liền đang tiến vào luồng Cảng Đất Liền!")
	_urgent_announced_approach = false


func _begin_departing_from_berth(silent: bool) -> void:
	_hq561_phase = "departing"
	_depart_stage = 0
	_depart_stow_timer = 0.0
	_depart_dist = 0.0
	_hq561_speed = 0.0
	# Precompute graceful channel exit spline from (-66, 10) facing West -> South-West -> Southern channel (-108, 230)
	_sp0_p0 = HQ561_DEPART_STAGE_POS
	_sp0_p1 = Vector2(-124.0, 10.0)
	_sp0_p2 = Vector2(-132.0, 88.0)
	_sp0_p3 = Vector2(-108.0, 230.0)
	_sp0_len = _rebuild_arc_lut(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, _sp0_lut)
	if not silent:
		hq561_announcement.emit("Tàu Vận Tải Hải Quân HQ-571 Trường Sa tháo dây neo, thu cầu thang, kéo còi rời Cảng Đất Liền!")


func _sync_to_clock_immediate(h: float) -> void:
	# Strictly called ONLY on initial scene spawn (_ready) or player sleep/time-skip jump!
	# Normal live gameplay NEVER jumps or teleports.
	_arrival_horn_played = false
	_urgent_announced_approach = false
	var in_morning_berth := (h >= 8.50 and h <= 11.50)
	var in_afternoon_berth := (h >= 15.00 and h <= 18.00)
	var in_morning_approach := (h >= 7.833 and h < 8.50)
	var in_afternoon_approach := (h >= 14.333 and h < 15.00)
	var in_morning_depart := (h > 11.50 and h <= 12.15)
	var in_afternoon_depart := (h > 18.00 and h <= 18.65)

	if in_morning_berth or in_afternoon_berth:
		_hq561_phase = "berthed"
		_hq561_pos = HQ561_BERTH
		_hq561_last_pos = HQ561_BERTH
		_hq561_yaw = HQ561_BERTH_YAW
		_hq561_speed = 0.0
		_hq561_buoyancy_blend = 0.0
		_hq561_gangway_deploy = 1.0
	elif in_morning_approach or in_afternoon_approach:
		var prog := (h - 7.833) / (8.50 - 7.833) if in_morning_approach else (h - 14.333) / (15.00 - 14.333)
		_build_final_channel_arc_leg1()
		if prog < 0.72:
			_hq561_phase = "channel_approach"
			_approach_has_leg0 = false
			_approach_on_leg1 = true
			var arc_frac := clampf(prog / 0.72, 0.05, 0.90)
			_approach_dist = _sp1_len * arc_frac
			var u := _dist_to_u(_sp1_lut, _sp1_len, _approach_dist)
			_hq561_pos = _eval_cubic(_sp1_p0, _sp1_p1, _sp1_p2, _sp1_p3, u)
			var tang := _eval_cubic_deriv(_sp1_p0, _sp1_p1, _sp1_p2, _sp1_p3, u)
			_hq561_yaw = atan2(-tang.x, -tang.y) if tang.length_squared() > 0.001 else HQ561_BERTH_YAW
			_hq561_speed = lerpf(CHANNEL_ENTRY_MPS, CHANNEL_STAGE_MPS, arc_frac)
			_hq561_buoyancy_blend = 1.0
		else:
			_hq561_phase = "berthing_lateral"
			var lat_u := clampf((prog - 0.72) / 0.28, 0.0, 0.85)
			_hq561_pos = HQ561_STAGE_POS.lerp(HQ561_BERTH, lat_u)
			_hq561_yaw = HQ561_BERTH_YAW
			_hq561_speed = LATERAL_BERTH_MAX_MPS * 0.85
			_hq561_buoyancy_blend = smoothstep(0.0, 8.0, _hq561_pos.y - HQ561_BERTH.y)
		_hq561_last_pos = _hq561_pos
		_hq561_gangway_deploy = 0.0
	elif in_morning_depart or in_afternoon_depart:
		_begin_departing_from_berth(true)
		var dprog := (h - 11.50) / 0.65 if in_morning_depart else (h - 18.00) / 0.65
		_depart_stage = 2
		_depart_dist = _sp0_len * clampf(dprog, 0.10, 0.85)
		var du := _dist_to_u(_sp0_lut, _sp0_len, _depart_dist)
		_hq561_pos = _eval_cubic(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, du)
		var dtang := _eval_cubic_deriv(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, du)
		_hq561_yaw = atan2(-dtang.x, -dtang.y) if dtang.length_squared() > 0.001 else PI
		_hq561_speed = lerpf(2.2, CRUISE_PATROL_MPS, clampf(dprog, 0.0, 1.0))
		_hq561_last_pos = _hq561_pos
		_hq561_buoyancy_blend = 1.0
		_hq561_gangway_deploy = 0.0
	else:
		_hq561_phase = "offshore_cruise"
		_offshore_patrol_angle = fposmod(h * 0.52, TAU)
		_hq561_pos = Vector2(
			OFFSHORE_PATROL_CENTER.x + cos(_offshore_patrol_angle) * OFFSHORE_PATROL_RX,
			OFFSHORE_PATROL_CENTER.y + sin(_offshore_patrol_angle) * OFFSHORE_PATROL_RZ
		)
		var tangent := Vector2(
			-sin(_offshore_patrol_angle) * OFFSHORE_PATROL_RX,
			cos(_offshore_patrol_angle) * OFFSHORE_PATROL_RZ
		)
		_hq561_yaw = atan2(-tangent.x, -tangent.y)
		_hq561_speed = CRUISE_PATROL_MPS
		_hq561_last_pos = _hq561_pos
		_hq561_buoyancy_blend = 1.0
		_hq561_gangway_deploy = 0.0


# ==============================================================================
# CONTINUOUS 5-PHASE VELOCITY-INTEGRATED MARITIME STATE MACHINE
# ==============================================================================
func _update_hq561(delta: float, immediate: bool) -> void:
	if _hq561_radar != null:
		_hq561_radar.rotation.y += delta * 2.1

	var h: float = float(_game_state.time_of_day) if _game_state != null else 6.75
	var dh := absf(h - _last_clock_h) if _last_clock_h >= 0.0 else 0.0
	if dh > 12.0:
		dh = 24.0 - dh
	var clock_jumped := (not immediate) and (_last_clock_h >= 0.0) and (dh > 0.25)
	_last_clock_h = h

	var snap_reset := immediate or clock_jumped
	if snap_reset:
		_sync_to_clock_immediate(h)
		_reset_hq561_hydro_state(true)

	# Scheduled port-call windows (08:30-11:30 & 15:00-18:00; approach begins 40 in-game mins early)
	var want_approach := (
		(h >= 7.833 and h < 11.25)
		or (h >= 14.333 and h < 17.75)
		or _hq561_urgent_timer > 0.0
	)
	var want_stay_berthed := (
		(h >= 7.833 and h <= 11.50)
		or (h >= 14.333 and h <= 18.00)
		or _hq561_urgent_timer > 0.0
	)

	# Urgent timer counts down strictly while berthed (held >= 95s during approach so urgent ship never aborts!)
	if _hq561_urgent_timer > 0.0 and not immediate:
		if _hq561_phase == "berthed":
			_hq561_urgent_timer = maxf(0.0, _hq561_urgent_timer - delta)
		else:
			_hq561_urgent_timer = maxf(95.0, _hq561_urgent_timer - delta * 0.10)

	var lateral_port_thrust := 0.0
	var lateral_stbd_thrust := 0.0
	var target_buoy := _hq561_buoyancy_blend if snap_reset else 1.0

	if not snap_reset:
		match _hq561_phase:
			"offshore_cruise":
				if want_approach:
					_begin_channel_approach_from_live(false)
				else:
					# Smooth continuous oval patrol South of island (z in [420..680m]) at 19-22 km/h
					var target_spd := clampf(CRUISE_PATROL_MPS + sin(_anim_t * 0.15) * 0.36, 5.14, MAX_OFFSHORE_MPS)
					_hq561_speed = move_toward(_hq561_speed, target_spd, 0.55 * delta)
					var look_ang := _offshore_patrol_angle + 0.34
					var target_pt := Vector2(
						OFFSHORE_PATROL_CENTER.x + cos(look_ang) * OFFSHORE_PATROL_RX,
						OFFSHORE_PATROL_CENTER.y + sin(look_ang) * OFFSHORE_PATROL_RZ
					)
					var to_t := target_pt - _hq561_pos
					var ex := -sin(_offshore_patrol_angle) * OFFSHORE_PATROL_RX
					var ez := cos(_offshore_patrol_angle) * OFFSHORE_PATROL_RZ
					var arc_spd := maxf(sqrt(ex * ex + ez * ez), 60.0)
					if to_t.length() < 110.0:
						_offshore_patrol_angle = fposmod(_offshore_patrol_angle + (_hq561_speed / arc_spd) * delta, TAU)
					var desired_yaw := atan2(-to_t.x, -to_t.y) if to_t.length_squared() > 1.0 else _hq561_yaw
					_hq561_yaw = _step_angle(_hq561_yaw, desired_yaw, 0.24 * delta)
					var fwd2 := Vector2(-sin(_hq561_yaw), -cos(_hq561_yaw))
					_hq561_pos = _avoid_marine_obstacles(_hq561_pos + fwd2 * (_hq561_speed * delta), 34.0, true, "hq571")
					target_buoy = 1.0

			"channel_approach":
				var rem_dist := (_sp0_len - _approach_dist) + _sp1_len if (_approach_has_leg0 and not _approach_on_leg1) else (_sp1_len - _approach_dist)
				var max_off_spd := URGENT_OFFSHORE_MPS if _hq561_urgent_timer > 0.0 else MAX_OFFSHORE_MPS
				# Continuous monotonic deceleration: 26-33 km/h offshore -> 18.5 km/h buoy -> 7.4 km/h channel -> 6.5 km/h -> 4.5 km/h staging
				var target_spd := max_off_spd
				if rem_dist <= 260.0:
					if rem_dist > 155.0:
						target_spd = lerpf(CHANNEL_ENTRY_MPS, max_off_spd, smoothstep(155.0, 260.0, rem_dist))
					elif rem_dist > 55.0:
						target_spd = lerpf(CHANNEL_MID_MPS, CHANNEL_ENTRY_MPS, smoothstep(55.0, 155.0, rem_dist))
					else:
						target_spd = lerpf(1.25, CHANNEL_MID_MPS, smoothstep(0.0, 55.0, rem_dist))
				var accel := 0.85 if target_spd < _hq561_speed else 0.65
				_hq561_speed = move_toward(_hq561_speed, target_spd, accel * delta)
				_approach_dist += _hq561_speed * delta

				if _approach_has_leg0 and not _approach_on_leg1:
					if _approach_dist >= _sp0_len:
						_approach_dist -= _sp0_len
						_approach_on_leg1 = true
				if _approach_has_leg0 and not _approach_on_leg1:
					var u0 := _dist_to_u(_sp0_lut, _sp0_len, _approach_dist)
					_hq561_pos = _eval_cubic(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, u0)
					var t0 := _eval_cubic_deriv(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, u0)
					if t0.length_squared() > 0.001:
						_hq561_yaw = _step_angle(_hq561_yaw, atan2(-t0.x, -t0.y), 0.36 * delta)
				else:
					if _approach_dist >= _sp1_len:
						# Seamless handover at parallel staging (-66.0, 8.0) -> berthing_lateral!
						_hq561_pos = HQ561_STAGE_POS
						_hq561_yaw = lerp_angle(_hq561_yaw, HQ561_BERTH_YAW, 0.5)
						_hq561_phase = "berthing_lateral"
						_arrival_horn_played = false
					else:
						var u1 := _dist_to_u(_sp1_lut, _sp1_len, _approach_dist)
						_hq561_pos = _eval_cubic(_sp1_p0, _sp1_p1, _sp1_p2, _sp1_p3, u1)
						var t1 := _eval_cubic_deriv(_sp1_p0, _sp1_p1, _sp1_p2, _sp1_p3, u1)
						var curve_yaw := atan2(-t1.x, -t1.y) if t1.length_squared() > 0.001 else HQ561_BERTH_YAW
						var align_blend := smoothstep(0.84, 1.0, u1)
						var desired_yaw := lerp_angle(curve_yaw, HQ561_BERTH_YAW, align_blend)
						_hq561_yaw = _step_angle(_hq561_yaw, desired_yaw, 0.42 * delta)
				target_buoy = 1.0

			"berthing_lateral":
				# Bow & stern lateral thruster sideways slide from (-66.0, 8.0) onto fenders at (-66.0, -24.8)!
				var clear_z := maxf(0.0, _hq561_pos.y - HQ561_BERTH.y)
				if clear_z <= 10.0 and not _arrival_horn_played:
					_arrival_horn_played = true
					_play_ship_horn()

				var lat_target := lerpf(0.34, LATERAL_BERTH_MAX_MPS, smoothstep(0.0, 6.5, clear_z))
				_hq561_speed = move_toward(_hq561_speed, lat_target, 0.65 * delta)
				_hq561_pos.x = move_toward(_hq561_pos.x, HQ561_BERTH.x, 0.90 * delta)
				_hq561_pos.y = maxf(HQ561_BERTH.y, _hq561_pos.y - _hq561_speed * delta)
				_hq561_yaw = _step_angle(_hq561_yaw, HQ561_BERTH_YAW, 0.55 * delta)

				lateral_port_thrust = clampf(_hq561_speed / LATERAL_BERTH_MAX_MPS, 0.25, 1.0)
				target_buoy = smoothstep(0.0, 8.5, clear_z)

				if _hq561_pos.y <= HQ561_BERTH.y + 0.04 and absf(_hq561_pos.x - HQ561_BERTH.x) <= 0.12:
					_hq561_pos = HQ561_BERTH
					_hq561_yaw = HQ561_BERTH_YAW
					_hq561_speed = 0.0
					_hq561_buoyancy_blend = 0.0
					_hq561_phase = "berthed"
					hq561_announcement.emit("Tàu Vận Tải Hải Quân HQ-571 Trường Sa đã cập Cảng Đất Liền an toàn — buộc dây neo, hạ cầu thang đón khách & bốc dỡ nhu yếu phẩm!")

			"berthed":
				_hq561_pos = HQ561_BERTH
				_hq561_yaw = HQ561_BERTH_YAW
				_hq561_speed = 0.0
				target_buoy = 0.0
				if not want_stay_berthed:
					_begin_departing_from_berth(false)

			"departing":
				if _depart_stage == 0:
					# Sub-stage 0: Stow gangway & mooring lines cleanly before easing off pier
					_hq561_pos = HQ561_BERTH
					_hq561_yaw = HQ561_BERTH_YAW
					_hq561_speed = 0.0
					target_buoy = 0.0
					_depart_stow_timer += delta
					if _depart_stow_timer >= 1.8 and _hq561_gangway_deploy <= 0.01:
						_depart_stage = 1
				elif _depart_stage == 1:
					# Sub-stage 1: Ease laterally South (+Z) off fenders to (-66.0, 10.0) using starboard thrusters
					var dist_from_pier := maxf(0.0, _hq561_pos.y - HQ561_BERTH.y)
					var rem_lat := maxf(0.0, HQ561_DEPART_STAGE_POS.y - _hq561_pos.y)
					var target_lat := lerpf(0.45, LATERAL_UNBERTH_MPS, smoothstep(0.0, 4.5, dist_from_pier))
					if rem_lat < 4.0:
						target_lat = lerpf(0.75, target_lat, smoothstep(0.0, 4.0, rem_lat))
					_hq561_speed = move_toward(_hq561_speed, target_lat, 0.55 * delta)
					_hq561_pos.y = minf(HQ561_DEPART_STAGE_POS.y, _hq561_pos.y + _hq561_speed * delta)
					_hq561_yaw = HQ561_BERTH_YAW
					lateral_stbd_thrust = clampf(_hq561_speed / LATERAL_UNBERTH_MPS, 0.25, 1.0)
					target_buoy = smoothstep(3.0, 14.0, dist_from_pier)
					if _hq561_pos.y >= HQ561_DEPART_STAGE_POS.y - 0.05:
						_hq561_pos = HQ561_DEPART_STAGE_POS
						_depart_stage = 2
						_depart_dist = 0.0
				else:
					# Sub-stage 2: Swing bow cleanly West -> SW -> South out into Southern channel!
					var prog := clampf(_depart_dist / maxf(_sp0_len, 1.0), 0.0, 1.0)
					var target_exit_spd := lerpf(CHANNEL_STAGE_MPS, CRUISE_PATROL_MPS, smoothstep(0.0, 0.85, prog))
					_hq561_speed = move_toward(_hq561_speed, target_exit_spd, 0.55 * delta)
					_depart_dist += _hq561_speed * delta
					if _depart_dist >= _sp0_len:
						_hq561_phase = "offshore_cruise"
						# Aim patrol angle cleanly ahead on Southern offshore oval
						_offshore_patrol_angle = atan2(
							(_hq561_pos.y - OFFSHORE_PATROL_CENTER.y) / OFFSHORE_PATROL_RZ,
							(_hq561_pos.x - OFFSHORE_PATROL_CENTER.x) / OFFSHORE_PATROL_RX
						)
					else:
						var du := _dist_to_u(_sp0_lut, _sp0_len, _depart_dist)
						_hq561_pos = _eval_cubic(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, du)
						var dtang := _eval_cubic_deriv(_sp0_p0, _sp0_p1, _sp0_p2, _sp0_p3, du)
						if dtang.length_squared() > 0.001:
							_hq561_yaw = _step_angle(_hq561_yaw, atan2(-dtang.x, -dtang.y), 0.36 * delta)
					target_buoy = 1.0

	_hq561_last_pos = _hq561_pos
	if _ocean_physics != null and _ocean_physics.has_method("register_ship_footprint"):
		_ocean_physics.register_ship_footprint(
			"hq571",
			_hq561_pos,
			Vector2(-sin(_hq561_yaw), -cos(_hq561_yaw)),
			34.0,
			6.3
		)
	var is_berthed := (_hq561_phase == "berthed")
	var is_stowing_at_berth := (_hq561_phase == "departing" and _depart_stage == 0)
	var is_moored_locked := is_berthed or is_stowing_at_berth

	# Teleport / external state-restore jump guard (zero wake stretch or spring spike)
	if not snap_reset and _hq561_pos.distance_squared_to(_hq561_prev_wake_pos) > 2500.0:
		snap_reset = true
		_reset_hq561_hydro_state(true)

	# Deploy/stow 4 Taut Mooring Lines & Walkable Passenger Gangway strictly when berthed!
	if _hq561_mooring_lines != null:
		_hq561_mooring_lines.visible = is_berthed
	if _hq561_gangway_collider != null:
		_hq561_gangway_collider.disabled = not (is_berthed and _hq561_gangway_deploy > 0.92)

	if is_berthed:
		_hq561_gangway_deploy = 1.0 if snap_reset else move_toward(_hq561_gangway_deploy, 1.0, delta * 0.72)
		if _hq561_gangway != null:
			_hq561_gangway.visible = true
			# Lowers smoothly from stowed (+83 deg upright) down to -14 deg walkway meeting Mainland Quay z=-32.0!
			_hq561_gangway.rotation.z = lerpf(PI * 0.46, -0.245, _hq561_gangway_deploy)
	elif is_stowing_at_berth:
		_hq561_gangway_deploy = move_toward(_hq561_gangway_deploy, 0.0, delta * 0.95)
		if _hq561_gangway != null:
			_hq561_gangway.rotation.z = lerpf(PI * 0.46, -0.245, _hq561_gangway_deploy)
			_hq561_gangway.visible = _hq561_gangway_deploy > 0.01
	else:
		_hq561_gangway_deploy = 0.0
		if _hq561_gangway != null:
			_hq561_gangway.rotation.z = PI * 0.46
			_hq561_gangway.visible = false

	# Animate Twin Forward Hydraulic Cargo Cranes (live unloading slew while berthed, neatly stowed underway!)
	if _hq561_cranes.size() >= 1:
		var stbd_crane: Node3D = _hq561_cranes[0]
		if is_berthed:
			# Starboard crane smoothly slews between forward cargo hold (+0.48) and Mainland Quay apron (-1.32)
			var swing_s := -0.42 + sin(_anim_t * 0.30) * 0.90
			stbd_crane.rotation.y = lerpf(stbd_crane.rotation.y, swing_s, clampf(delta * 2.2, 0.0, 1.0))
		else:
			stbd_crane.rotation.y = lerpf(stbd_crane.rotation.y, 0.0, clampf(delta * 2.0, 0.0, 1.0))
	if _hq561_cranes.size() >= 2:
		var port_crane: Node3D = _hq561_cranes[1]
		if is_berthed:
			# Port crane slews in counter-phase across forward cargo hold staging pallets
			var swing_p := -0.72 + cos(_anim_t * 0.24) * 0.42
			port_crane.rotation.y = lerpf(port_crane.rotation.y, swing_p, clampf(delta * 2.2, 0.0, 1.0))
		else:
			port_crane.rotation.y = lerpf(port_crane.rotation.y, 0.0, clampf(delta * 2.0, 0.0, 1.0))

	# Update Lateral Bow/Stern Thruster Foam Plumes
	_update_thruster_foam(_hq561_thruster_port, _hq561_thruster_port_mat, lateral_port_thrust)
	_update_thruster_foam(_hq561_thruster_stbd, _hq561_thruster_stbd_mat, lateral_stbd_thrust)

	# Forward sailing check (wake & centrifugal turning heel disabled during lateral thruster slide / berthed)
	var is_forward_sailing := (
		_hq561_phase == "offshore_cruise"
		or _hq561_phase == "channel_approach"
		or (_hq561_phase == "departing" and _depart_stage == 2)
	)
	var wake_spd := _hq561_speed if is_forward_sailing else 0.0
	var fwd2 := Vector2(-sin(_hq561_yaw), -cos(_hq561_yaw))
	var right2 := Vector2(cos(_hq561_yaw), -sin(_hq561_yaw))

	# STRICT MOORED WAVE-LOCK (buoyancy_blend -> 0.0, zero clipping into pier!)
	if is_moored_locked:
		_hq561_buoyancy_blend = 0.0
		_reset_hq561_hydro_state(false)
		if _hq561_root != null:
			_hq561_root.position = Vector3(HQ561_BERTH.x, 0.0, HQ561_BERTH.y)
			_hq561_root.rotation = Vector3(0.0, HQ561_BERTH_YAW, 0.0)
		if _hq561_hull != null:
			_hq561_hull.rotation = Vector3.ZERO
	else:
		if snap_reset:
			_hq561_buoyancy_blend = target_buoy
			_hq561_prev_yaw = _hq561_yaw
			_hq561_yaw_rate_smooth = 0.0
			_hq561_turn_heel = 0.0
		else:
			_hq561_buoyancy_blend = move_toward(_hq561_buoyancy_blend, target_buoy, delta * 0.85)
			# Live Bezier/patrol turning yaw rate -> authentic displacement-hull outward turning heel!
			# Godot right-handed (-Z bow, +X stbd): turning right decreases yaw (yaw_rate < 0),
			# so -fwd_speed * yaw_rate > 0 -> rotation.z > 0 (stbd up, port down = outward heel to Port).
			var yaw_diff := angle_difference(_hq561_prev_yaw, _hq561_yaw)
			var raw_yaw_rate := 0.0
			if delta > 0.0001 and absf(yaw_diff) < 0.50:
				raw_yaw_rate = clampf(yaw_diff / delta, -0.55, 0.55)
			var yaw_alpha := 1.0 - exp(-4.0 * delta)
			_hq561_yaw_rate_smooth = lerpf(_hq561_yaw_rate_smooth, raw_yaw_rate, yaw_alpha)
			_hq561_prev_yaw = _hq561_yaw
			var raw_turn_heel := clampf(
				-wake_spd * _hq561_yaw_rate_smooth * HQ561_TURN_HEEL_GAIN,
				-HQ561_MAX_TURN_HEEL_RAD,
				HQ561_MAX_TURN_HEEL_RAD
			) * _hq561_buoyancy_blend
			_hq561_turn_heel = lerpf(_hq561_turn_heel, raw_turn_heel, 1.0 - exp(-4.5 * delta))

		_apply_hq561_buoyancy_damped(
			fwd2,
			right2,
			26.5,
			5.8,
			_hq561_buoyancy_blend,
			_hq561_turn_heel,
			delta,
			snap_reset
		)

	# Persistent World-Space Curved Wake Trail (1 DC underway & camera < 540m, 0 DC moored/far/teleported)
	if _hq561_wake != null and is_instance_valid(_hq561_wake):
		var in_wake_range := false
		if not snap_reset and not is_moored_locked:
			var vp := get_viewport()
			if vp != null:
				var cam := vp.get_camera_3d()
				if cam != null:
					var ship_wp := _hq561_root.global_position if (_hq561_root != null and _hq561_root.is_inside_tree()) else Vector3(_hq561_pos.x, 0.0, _hq561_pos.y)
					in_wake_range = cam.global_position.distance_squared_to(ship_wp) < HQ561_WAKE_MAX_DIST_SQ
		if snap_reset or is_moored_locked or not in_wake_range:
			if _hq561_wake.visible:
				_hq561_wake.clear_trail()
		else:
			var wake_active := is_forward_sailing and (wake_spd > 0.45)
			if wake_active or _hq561_wake.visible:
				var stern_world_xz := Vector2(
					_hq561_pos.x - fwd2.x * HQ561_STERN_WAKE_Z,
					_hq561_pos.y - fwd2.y * HQ561_STERN_WAKE_Z
				)
				var est_drift := clampf(-_hq561_yaw_rate_smooth * 1.15, -0.22, 0.22) if wake_active else 0.0
				var thr_abs := clampf(wake_spd / MAX_OFFSHORE_MPS, 0.0, 1.0) if wake_active else 0.0
				_hq561_wake.update_trail(
					delta,
					stern_world_xz,
					fwd2,
					right2,
					wake_spd if wake_active else 0.0,
					est_drift,
					thr_abs,
					wake_active
				)

	_hq561_prev_wake_pos = _hq561_pos


static func _step_angle(from_ang: float, to_ang: float, max_step: float) -> float:
	var diff := wrapf(to_ang - from_ang, -PI, PI)
	if absf(diff) <= max_step:
		return to_ang
	return from_ang + signf(diff) * max_step


func _update_thruster_foam(mi: MeshInstance3D, mat: StandardMaterial3D, thrust: float) -> void:
	if mi == null or mat == null:
		return
	var active := thrust > 0.05
	mi.visible = active
	if active:
		var pulse := 0.84 + 0.16 * sin(_anim_t * 6.5)
		mat.albedo_color.a = clampf(thrust * 0.62 * pulse, 0.0, 0.72)
		mi.scale = Vector3(0.85 + 0.25 * thrust * pulse, 1.0, 0.90 + 0.14 * sin(_anim_t * 4.2))


# ==============================================================================
# 2ND-ORDER DAMPED SPRING-MASS-DAMPER BUOYANCY & METAL MESH HELPERS (Zero Alloc!)
# ==============================================================================
func _reset_hq561_hydro_state(clear_wake: bool) -> void:
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	_hq561_pitch_rad = 0.0
	_hq561_roll_rad = 0.0
	_hq561_prev_yaw = _hq561_yaw
	_hq561_yaw_rate_smooth = 0.0
	_hq561_turn_heel = 0.0
	_hq561_prev_wake_pos = _hq561_pos
	if clear_wake and _hq561_wake != null and is_instance_valid(_hq561_wake):
		_hq561_wake.clear_trail()


func _apply_hq561_buoyancy_damped(
	fwd2: Vector2,
	right2: Vector2,
	half_len: float,
	half_beam: float,
	buoy_blend: float,
	turn_heel: float,
	dt: float,
	snap: bool
) -> void:
	if _hq561_root == null or _hq561_hull == null:
		return
	var b4 := Vector4.ZERO
	if _ocean_physics != null and buoy_blend > 0.0001:
		b4 = _ocean_physics.sample_vessel_buoyancy_4pt(_hq561_pos, fwd2, right2, half_len, half_beam)
	var target_y := b4.x * buoy_blend
	var target_pitch := clampf(b4.y * 0.62 * buoy_blend, -0.10, 0.10)
	var wave_roll: float = b4.z * 0.58 * buoy_blend
	if OceanPhysics != null and buoy_blend > 0.1:
		var beam_dot: float = absf(right2.dot(OceanPhysics.wind_dir))
		if beam_dot > 0.65:
			var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
			wave_roll *= (1.0 + 0.22 * beam_t)
	var target_roll := clampf(wave_roll + turn_heel, -0.19, 0.19)

	if snap or dt <= 0.0:
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		_hq561_pitch_rad = target_pitch
		_hq561_roll_rad = target_roll
		_hq561_root.position = Vector3(_hq561_pos.x, target_y, _hq561_pos.y)
	else:
		# 2nd-order damped spring-mass-damper tuned for ~2,000t 68m K122 transport hull
		var sub_dt := minf(dt, 0.05)
		var cur_y := _hq561_root.position.y
		_heave_vel += ((target_y - cur_y) * 7.2 - _heave_vel * 4.5) * sub_dt
		cur_y += _heave_vel * sub_dt
		_pitch_vel += ((target_pitch - _hq561_pitch_rad) * 7.0 - _pitch_vel * 4.6) * sub_dt
		_roll_vel += ((target_roll - _hq561_roll_rad) * 6.2 - _roll_vel * 4.1) * sub_dt
		_hq561_pitch_rad = clampf(_hq561_pitch_rad + _pitch_vel * sub_dt, -0.14, 0.14)
		_hq561_roll_rad = clampf(_hq561_roll_rad + _roll_vel * sub_dt, -0.21, 0.21)
		_hq561_root.position = Vector3(_hq561_pos.x, cur_y, _hq561_pos.y)

	_hq561_root.rotation = Vector3(0.0, _hq561_yaw, 0.0)
	_hq561_hull.rotation = Vector3(_hq561_pitch_rad, 0.0, _hq561_roll_rad)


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
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for child in node.get_children():
			stack.push_back(child)


# ==============================================================================
# EXPRESS PASSENGER FERRY "TRUONG SA EXPRESS" (20.0m x 5.6m, <= 4 DC, 0 Lights)
#   DC #1: ExpressFerryHullMesh (merged hull + white/navy livery + wheelhouse + seats)
#   DC #2: ExpressFerryNavLights (unshaded nav beacons + warm night cabin glow)
#   DC #3: ExpressFerrySternFlag (shared flag_wind.gdshader Vietnam National Flag)
#   DC #4: ExpressFerryWake (underway only) OR ExpressFerryMooringRig (berthed only)
# ==============================================================================
static func _exp_add_quad_outward(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	out_hint: Vector3,
	col: Color
) -> void:
	var n := (p2 - p0).cross(p1 - p0)
	if n.length_squared() < 1e-10:
		n = (p3 - p0).cross(p2 - p0)
	if n.length_squared() < 1e-10:
		return
	var flip := n.dot(out_hint) < 0.0
	var nn := (-n if flip else n).normalized()
	if not flip:
		st.set_color(col); st.set_normal(nn); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p1)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p3)
	else:
		st.set_color(col); st.set_normal(nn); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p3)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p0)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p2)
		st.set_color(col); st.set_normal(nn); st.add_vertex(p1)


static func _exp_add_box(
	st: SurfaceTool,
	center: Vector3,
	size: Vector3,
	col: Color,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var xf := Transform3D(Basis.from_euler(rot_euler), center)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v0 := xf * Vector3(-hx, -hy,  hz)
	var v1 := xf * Vector3(-hx,  hy,  hz)
	var v2 := xf * Vector3( hx,  hy,  hz)
	var v3 := xf * Vector3( hx, -hy,  hz)
	var v4 := xf * Vector3(-hx, -hy, -hz)
	var v5 := xf * Vector3(-hx,  hy, -hz)
	var v6 := xf * Vector3( hx,  hy, -hz)
	var v7 := xf * Vector3( hx, -hy, -hz)
	var bz := xf.basis.z
	var bx := xf.basis.x
	var by := xf.basis.y
	_exp_add_quad_outward(st, v0, v1, v2, v3,  bz, col)
	_exp_add_quad_outward(st, v7, v6, v5, v4, -bz, col)
	_exp_add_quad_outward(st, v3, v2, v6, v7,  bx, col)
	_exp_add_quad_outward(st, v4, v5, v1, v0, -bx, col)
	_exp_add_quad_outward(st, v1, v5, v6, v2,  by, col)
	_exp_add_quad_outward(st, v4, v0, v3, v7, -by, col)


static func _exp_add_beam(st: SurfaceTool, a: Vector3, b: Vector3, thick: float, col: Color) -> void:
	var diff := b - a
	var seg_len := diff.length()
	if seg_len < 0.01:
		return
	var dir := diff / seg_len
	var up_ref := Vector3.RIGHT if absf(dir.y) > 0.94 else Vector3.UP
	var x_ax := up_ref.cross(dir).normalized()
	var y_ax := dir.cross(x_ax).normalized()
	var xf := Transform3D(Basis(x_ax, y_ax, dir), (a + b) * 0.5)
	var ht := thick * 0.5
	var hl := seg_len * 0.5
	var v0 := xf * Vector3(-ht, -ht,  hl)
	var v1 := xf * Vector3(-ht,  ht,  hl)
	var v2 := xf * Vector3( ht,  ht,  hl)
	var v3 := xf * Vector3( ht, -ht,  hl)
	var v4 := xf * Vector3(-ht, -ht, -hl)
	var v5 := xf * Vector3(-ht,  ht, -hl)
	var v6 := xf * Vector3( ht,  ht, -hl)
	var v7 := xf * Vector3( ht, -ht, -hl)
	_exp_add_quad_outward(st, v0, v1, v2, v3,  dir, col)
	_exp_add_quad_outward(st, v7, v6, v5, v4, -dir, col)
	_exp_add_quad_outward(st, v3, v2, v6, v7,  x_ax, col)
	_exp_add_quad_outward(st, v4, v5, v1, v0, -x_ax, col)
	_exp_add_quad_outward(st, v1, v5, v6, v2,  y_ax, col)
	_exp_add_quad_outward(st, v4, v0, v3, v7, -y_ax, col)


func _build_express_hull_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# White & Navy Blue Express Livery Palette
	var c_antifoul := Color(0.54, 0.14, 0.12)
	var c_boottop  := Color(0.11, 0.12, 0.14)
	var c_navy     := Color(0.10, 0.24, 0.48)
	var c_navy_dk  := Color(0.07, 0.17, 0.36)
	var c_gold     := Color(0.92, 0.74, 0.18)
	var c_white    := Color(0.92, 0.94, 0.96)
	var c_cream    := Color(0.86, 0.88, 0.90)
	var c_deck     := Color(0.38, 0.44, 0.50)
	var c_teak     := Color(0.58, 0.44, 0.28)
	var c_glass    := Color(0.08, 0.20, 0.32)
	var c_seat     := Color(0.14, 0.34, 0.62)
	var c_red      := Color(0.84, 0.18, 0.14)
	var c_orange   := Color(0.94, 0.36, 0.10)
	var c_steel    := Color(0.36, 0.40, 0.44)

	# 1. Smooth 9-Station 20.0m x 5.6m Wave-Piercing Fast Ferry Hull Loft (bow z=-10.0, stern z=+10.0)
	# [z, w_keel, w_chine, w_sheer, y_keel, y_chine, y_sheer]
	var stations: Array[Array] = [
		[-10.0, 0.02, 0.04, 0.08,  0.10, 0.42, 2.08],
		[ -8.4, 0.08, 0.94, 1.42, -0.76, 0.12, 1.98],
		[ -6.4, 0.24, 1.76, 2.18, -1.08, 0.05, 1.88],
		[ -4.0, 0.48, 2.36, 2.66, -1.15, 0.02, 1.78],
		[ -1.2, 0.64, 2.58, 2.80, -1.15, 0.00, 1.70],
		[  2.0, 0.65, 2.58, 2.80, -1.15, 0.00, 1.64],
		[  5.4, 0.60, 2.52, 2.74, -1.10, 0.00, 1.60],
		[  8.2, 0.54, 2.40, 2.62, -0.96, 0.02, 1.58],
		[ 10.0, 0.48, 2.30, 2.50, -0.82, 0.06, 1.56],
	]

	for i in range(stations.size() - 1):
		var s0: Array = stations[i]
		var s1: Array = stations[i + 1]
		var z0: float = float(s0[0]); var z1: float = float(s1[0])
		var wk0: float = float(s0[1]); var wk1: float = float(s1[1])
		var wc0: float = float(s0[2]); var wc1: float = float(s1[2])
		var ws0: float = float(s0[3]); var ws1: float = float(s1[3])
		var yk0: float = float(s0[4]); var yk1: float = float(s1[4])
		var yc0: float = float(s0[5]); var yc1: float = float(s1[5])
		var ys0: float = float(s0[6]); var ys1: float = float(s1[6])

		# Keel bottom strip
		_exp_add_quad_outward(
			st,
			Vector3(-wk0, yk0, z0), Vector3(wk0, yk0, z0),
			Vector3(wk1, yk1, z1), Vector3(-wk1, yk1, z1),
			Vector3.DOWN, c_antifoul
		)
		# Main weather deck strip (slightly recessed inside sheer bulwark lip)
		var yd0 := minf(ys0 - 0.14, 1.62)
		var yd1 := minf(ys1 - 0.14, 1.62)
		_exp_add_quad_outward(
			st,
			Vector3(-ws0 * 0.96, yd0, z0), Vector3(ws0 * 0.96, yd0, z0),
			Vector3(ws1 * 0.96, yd1, z1), Vector3(-ws1 * 0.96, yd1, z1),
			Vector3.UP, c_deck
		)

		for side: float in [-1.0, 1.0]:
			var out_s := Vector3(side, 0.08, 0.0)
			# Underwater deadrise panel (keel -> chine)
			var pk0 := Vector3(side * wk0, yk0, z0)
			var pk1 := Vector3(side * wk1, yk1, z1)
			var pc0 := Vector3(side * wc0, yc0, z0)
			var pc1 := Vector3(side * wc1, yc1, z1)
			_exp_add_quad_outward(st, pk0, pc0, pc1, pk1, Vector3(side, -0.45, 0.0), c_antifoul)

			# Boot-top waterline stripe (0.00..0.14 frac of freeboard)
			var p_bt0 := Vector3(side * lerpf(wc0, ws0, 0.14), lerpf(yc0, ys0, 0.14), z0)
			var p_bt1 := Vector3(side * lerpf(wc1, ws1, 0.14), lerpf(yc1, ys1, 0.14), z1)
			_exp_add_quad_outward(st, pc0, p_bt0, p_bt1, pc1, out_s, c_boottop)

			# Bold Navy Blue lower topside band (0.14..0.54)
			var p_nv0 := Vector3(side * lerpf(wc0, ws0, 0.54), lerpf(yc0, ys0, 0.54), z0)
			var p_nv1 := Vector3(side * lerpf(wc1, ws1, 0.54), lerpf(yc1, ys1, 0.54), z1)
			_exp_add_quad_outward(st, p_bt0, p_nv0, p_nv1, p_bt1, out_s, c_navy)

			# Golden express racing accent stripe (0.54..0.63)
			var p_gd0 := Vector3(side * lerpf(wc0, ws0, 0.63), lerpf(yc0, ys0, 0.63), z0)
			var p_gd1 := Vector3(side * lerpf(wc1, ws1, 0.63), lerpf(yc1, ys1, 0.63), z1)
			_exp_add_quad_outward(st, p_nv0, p_gd0, p_gd1, p_nv1, out_s, c_gold)

			# Pearl White upper hull & flared sheer (0.63..1.00)
			var ps0 := Vector3(side * ws0, ys0, z0)
			var ps1 := Vector3(side * ws1, ys1, z1)
			_exp_add_quad_outward(st, p_gd0, ps0, ps1, p_gd1, out_s, c_white)

	# Closed Transom Stern (z = +10.0) with twin stainless waterjet/exhaust nozzles
	_exp_add_quad_outward(
		st,
		Vector3(-2.30, 0.06, 10.0), Vector3(-2.50, 1.56, 10.0),
		Vector3( 2.50, 1.56, 10.0), Vector3( 2.30, 0.06, 10.0),
		Vector3.BACK, c_navy
	)
	_exp_add_quad_outward(
		st,
		Vector3(-0.48, -0.82, 10.0), Vector3(-2.30, 0.06, 10.0),
		Vector3( 2.30,  0.06, 10.0), Vector3( 0.48, -0.82, 10.0),
		Vector3.BACK, c_antifoul
	)
	_exp_add_box(st, Vector3(-1.15, 0.44, 10.06), Vector3(0.42, 0.34, 0.14), c_steel)
	_exp_add_box(st, Vector3( 1.15, 0.44, 10.06), Vector3(0.42, 0.34, 0.14), c_steel)
	# Heavy black rub-rail bumper along stern & hull sides
	_exp_add_box(st, Vector3(0.0, 1.46, 10.05), Vector3(4.96, 0.14, 0.12), c_boottop)
	for side_r: float in [-1.0, 1.0]:
		_exp_add_box(st, Vector3(side_r * 2.76, 1.52, 2.2), Vector3(0.12, 0.12, 14.8), c_boottop)

	# 2. Foredeck Anchor Windlass, Bow Pulpit Rail & Aft Teak Boarding Deck
	_exp_add_box(st, Vector3(0.0, 1.72, -7.85), Vector3(0.75, 0.30, 0.65), c_steel)
	_exp_add_beam(st, Vector3(0.0, 2.58, -9.85), Vector3(-1.45, 2.48, -7.2), 0.055, c_white)
	_exp_add_beam(st, Vector3(0.0, 2.58, -9.85), Vector3( 1.45, 2.48, -7.2), 0.055, c_white)
	_exp_add_beam(st, Vector3(-1.45, 2.48, -7.2), Vector3(-2.45, 2.40, -5.2), 0.055, c_white)
	_exp_add_beam(st, Vector3( 1.45, 2.48, -7.2), Vector3( 2.45, 2.40, -5.2), 0.055, c_white)
	for px_p: Array in [
		[Vector3(0.0, 2.08, -9.85), Vector3(0.0, 2.58, -9.85)],
		[Vector3(-1.45, 1.92, -7.2), Vector3(-1.45, 2.48, -7.2)],
		[Vector3( 1.45, 1.92, -7.2), Vector3( 1.45, 2.48, -7.2)],
	]:
		_exp_add_beam(st, px_p[0] as Vector3, px_p[1] as Vector3, 0.045, c_white)
	# Aft boarding deck teak non-slip pad (z in [5.8..9.9], y=1.56) + Port/Stern rails (Starboard-aft lz[7.15..9.85] open for South Floating Pier!)
	_exp_add_box(st, Vector3(0.0, 1.56, 7.85), Vector3(4.65, 0.06, 4.05), c_teak)
	_exp_add_box(st, Vector3(-2.46, 2.02, 7.85), Vector3(0.10, 0.88, 4.00), c_white)
	_exp_add_box(st, Vector3( 2.46, 2.02, 6.50), Vector3(0.10, 0.88, 1.30), c_white)
	_exp_add_box(st, Vector3( 0.00, 2.02, 9.86), Vector3(4.92, 0.88, 0.10), c_white)
	# Aft boarding deck port passenger bench
	_exp_add_box(st, Vector3(-1.72, 1.94, 7.65), Vector3(0.56, 0.10, 2.50), c_seat)
	_exp_add_box(st, Vector3(-1.98, 2.26, 7.65), Vector3(0.10, 0.56, 2.50), c_seat)

	# 3. Main Aerodynamic Passenger Cabin (z in [-5.8..+5.8], width 4.64m, y = 1.56..3.52m)
	_exp_add_box(st, Vector3(0.0, 2.54, 0.25), Vector3(4.64, 1.94, 11.10), c_white)
	# Swept forward-raked bow cabin brow & panoramic front passenger window
	_exp_add_box(st, Vector3(0.0, 2.48, -5.58), Vector3(4.36, 1.72, 0.72), c_white, Vector3(-0.32, 0.0, 0.0))
	_exp_add_box(st, Vector3(0.0, 2.66, -5.88), Vector3(3.72, 0.92, 0.10), c_glass, Vector3(-0.32, 0.0, 0.0))
	# Bold Navy Blue side window-ribbon + recessed panoramic tinted cabin windows & angled white mullions
	for side_c: float in [-1.0, 1.0]:
		_exp_add_box(st, Vector3(side_c * 2.34, 2.66, 0.15), Vector3(0.06, 0.96, 10.40), c_navy_dk)
		_exp_add_box(st, Vector3(side_c * 2.36, 2.66, 0.15), Vector3(0.05, 0.76, 9.80), c_glass)
		for mz: float in [-4.0, -2.3, -0.6, 1.1, 2.8, 4.5]:
			_exp_add_box(st, Vector3(side_c * 2.37, 2.66, mz), Vector3(0.07, 0.82, 0.16), c_white, Vector3(-0.14, 0.0, 0.0))
		# Crisp navy & red-gold express accent stripe along upper cabin roofline
		_exp_add_box(st, Vector3(side_c * 2.34, 3.36, 0.20), Vector3(0.07, 0.16, 11.15), c_navy)
		_exp_add_box(st, Vector3(side_c * 2.35, 3.24, 0.20), Vector3(0.06, 0.07, 11.15), c_red)
		_exp_add_box(st, Vector3(side_c * 2.35, 3.17, 0.20), Vector3(0.06, 0.05, 11.15), c_gold)
	# Aft cabin glass double entrance door + twin orange marine lifebuoys
	_exp_add_box(st, Vector3(0.0, 2.48, 5.83), Vector3(1.56, 1.66, 0.08), c_glass)
	_exp_add_box(st, Vector3(0.0, 2.48, 5.86), Vector3(0.08, 1.68, 0.06), c_white)
	for lbx: float in [-1.62, 1.62]:
		_exp_add_box(st, Vector3(lbx, 2.62, 5.85), Vector3(0.56, 0.56, 0.12), c_orange)
		_exp_add_box(st, Vector3(lbx, 2.62, 5.88), Vector3(0.24, 0.24, 0.12), c_white)

	# 4. Elevated Panoramic Glass Wheelhouse (z in [-4.2..-0.4], width 3.46m, y = 3.52..4.68m)
	_exp_add_box(st, Vector3(0.0, 4.08, -2.25), Vector3(3.46, 1.12, 3.50), c_white)
	# Forward-sloped 3-pane bridge windshield & dark helm interior console
	_exp_add_box(st, Vector3(0.0, 4.10, -4.10), Vector3(3.26, 0.96, 0.36), c_navy_dk, Vector3(-0.34, 0.0, 0.0))
	_exp_add_box(st, Vector3(0.0, 4.12, -4.25), Vector3(3.04, 0.78, 0.10), c_glass, Vector3(-0.34, 0.0, 0.0))
	for wmx: float in [-0.95, 0.95]:
		_exp_add_box(st, Vector3(wmx, 4.12, -4.27), Vector3(0.10, 0.80, 0.10), c_white, Vector3(-0.34, 0.0, 0.0))
	# Wrap-around port & starboard bridge glass windows + overhanging white brow visor roof
	for side_b: float in [-1.0, 1.0]:
		_exp_add_box(st, Vector3(side_b * 1.75, 4.14, -2.30), Vector3(0.06, 0.68, 2.95), c_glass)
		_exp_add_box(st, Vector3(side_b * 1.76, 4.14, -2.40), Vector3(0.07, 0.72, 0.12), c_white)
		# Navigation wing light pod brackets
		_exp_add_box(st, Vector3(side_b * 2.04, 3.82, -3.55), Vector3(0.56, 0.14, 0.32), c_navy)
	_exp_add_box(st, Vector3(0.0, 4.68, -2.42), Vector3(3.84, 0.16, 4.24), c_white)
	_exp_add_box(st, Vector3(0.0, 4.77, -2.35), Vector3(3.40, 0.06, 3.60), c_navy)

	# Sleek Swept-Back Aerodynamic Radar Arch + Closed White Marine Radome + Twin VHF Antennas
	for side_a: float in [-1.0, 1.0]:
		_exp_add_beam(st, Vector3(side_a * 1.65, 4.68, -0.55), Vector3(side_a * 1.38, 5.56, 0.25), 0.16, c_white)
	_exp_add_box(st, Vector3(0.0, 5.56, 0.25), Vector3(2.96, 0.16, 0.44), c_white)
	_exp_add_box(st, Vector3(0.0, 5.56, 0.25), Vector3(2.86, 0.06, 0.48), c_navy)
	# Closed marine radome dome centered atop arch
	_exp_add_box(st, Vector3(0.0, 5.76, 0.25), Vector3(0.76, 0.26, 0.76), c_white)
	_exp_add_box(st, Vector3(0.0, 5.91, 0.25), Vector3(0.58, 0.08, 0.58), c_cream)
	for vx: float in [-1.12, 1.12]:
		_exp_add_beam(st, Vector3(vx, 5.62, 0.28), Vector3(vx * 1.06, 6.72, 0.46), 0.035, c_white)

	# 5. Upper Open Observation Passenger Deck Seating (z in [0.1..5.4], y = 3.52m)
	_exp_add_box(st, Vector3(0.0, 3.53, 2.75), Vector3(4.42, 0.06, 5.30), c_teak)
	# Perimeter white marine guardrails enclosing upper passenger deck
	for side_u: float in [-1.0, 1.0]:
		_exp_add_box(st, Vector3(side_u * 2.18, 4.34, 2.75), Vector3(0.07, 0.07, 5.40), c_white)
		_exp_add_box(st, Vector3(side_u * 2.18, 3.94, 2.75), Vector3(0.05, 0.05, 5.40), c_cream)
		for uz: float in [0.1, 1.4, 2.75, 4.1, 5.4]:
			_exp_add_box(st, Vector3(side_u * 2.18, 3.94, uz), Vector3(0.06, 0.82, 0.06), c_white)
		# White cylindrical inflatable liferaft canister mounted cleanly on cabin shoulder
		_exp_add_box(st, Vector3(side_u * 2.28, 3.74, 4.65), Vector3(0.36, 0.36, 0.96), c_white)
		_exp_add_box(st, Vector3(side_u * 2.28, 3.74, 4.65), Vector3(0.38, 0.38, 0.08), c_boottop)
	_exp_add_box(st, Vector3(0.0, 4.34, 5.42), Vector3(4.42, 0.07, 0.07), c_white)
	_exp_add_box(st, Vector3(0.0, 3.94, 5.42), Vector3(4.42, 0.05, 0.05), c_cream)
	for ux: float in [-1.1, 0.0, 1.1]:
		_exp_add_box(st, Vector3(ux, 3.94, 5.42), Vector3(0.06, 0.82, 0.06), c_white)

	# 6 Navy-Blue Cushioned Passenger Deck Benches (2 columns x 3 rows facing forward!)
	for sz: float in [0.95, 2.55, 4.15]:
		for sx: float in [-1.15, 1.15]:
			_exp_add_box(st, Vector3(sx, 3.84, sz), Vector3(1.42, 0.10, 0.48), c_seat)
			_exp_add_box(st, Vector3(sx, 4.14, sz + 0.22), Vector3(1.42, 0.50, 0.10), c_seat, Vector3(0.14, 0.0, 0.0))
			_exp_add_box(st, Vector3(sx - 0.62, 3.68, sz), Vector3(0.07, 0.30, 0.42), c_white)
			_exp_add_box(st, Vector3(sx + 0.62, 3.68, sz), Vector3(0.07, 0.30, 0.42), c_white)

	# Stern Vietnam Flag Jackstaff pole (Port-aft so Starboard-aft boarding opening stays 100% clear!)
	_exp_add_beam(st, Vector3(-1.85, 2.02, 9.65), Vector3(-1.85, 3.55, 9.65), 0.05, c_white)

	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.64
	mat.metallic = 0.12
	mat.metallic_specular = 0.24
	var nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		mat.normal_enabled = true
		mat.normal_texture = nrm
		mat.normal_scale = 0.24
		mat.uv1_scale = Vector3(0.28, 0.28, 0.28)
		mat.uv1_triplanar = true
		mat.uv1_triplanar_sharpness = 4.0
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_express_hull_mat = mat
	mesh.surface_set_material(0, mat)
	return mesh


func _build_express_nav_lights_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_port := Color(1.0, 0.18, 0.14)
	var c_stbd := Color(0.16, 1.0, 0.42)
	var c_white := Color(1.0, 0.98, 0.86)
	var c_cabin := Color(1.0, 0.86, 0.56)

	# Port red, Starboard green, Masthead white, Stern white navigation lights (0 dynamic lights!)
	_exp_add_box(st, Vector3(-2.32, 3.92, -3.55), Vector3(0.16, 0.16, 0.18), c_port)
	_exp_add_box(st, Vector3( 2.32, 3.92, -3.55), Vector3(0.16, 0.16, 0.18), c_stbd)
	_exp_add_box(st, Vector3( 0.00, 6.02,  0.25), Vector3(0.16, 0.16, 0.16), c_white)
	_exp_add_box(st, Vector3( 0.00, 2.02, 10.04), Vector3(0.14, 0.14, 0.10), c_white)
	# Subtle warm glowing cabin soffit strips visible along passenger window lintels (0 dynamic lights!)
	for side_l: float in [-1.0, 1.0]:
		_exp_add_box(st, Vector3(side_l * 2.385, 2.98, 0.15), Vector3(0.02, 0.08, 9.40), c_cabin)

	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_express_nav_mat = mat
	mesh.surface_set_material(0, mat)
	return mesh


func _build_express_mooring_rig_mesh() -> ArrayMesh:
	# Lowered starboard-aft wooden/aluminum boarding gangway + 2 catenary mooring hawsers aligned 1:1 with East Floating Pier South face!
	# When berthed at (-19.5, 0.0, -22.0) with yaw = PI * 0.5:
	#   world = (-19.5 + lz, ly, -22.0 - lx)
	#   South boarding gate center local (lx=+2.10..+3.35, ly=1.58, lz=+8.35) -> world X=-11.15, Z[-25.35..-24.10]!
	#   SW Dolphin Piling (-12.60, -25.20) -> local (+3.20, +6.90); SE Dolphin Piling (-9.70, -25.20) -> local (+3.20, +9.80)
	#   Bollard #3 (-12.35, 1.78, -25.85) -> local (+3.85, 1.78, +7.15)
	#   Bollard #4 (-10.05, 1.78, -25.85) -> local (+3.85, 1.78, +9.45)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_wood := Color(0.58, 0.42, 0.25)
	var c_alu := Color(0.74, 0.78, 0.82)
	var c_grip := Color(0.28, 0.32, 0.36)
	var c_yellow := Color(0.92, 0.74, 0.16)
	var c_rope := Color(0.76, 0.64, 0.44)

	# Starboard-aft wooden boarding gangway bridge & low yellow guide kerbs (zero gap between deck lx=+2.35 and pontoon lx=+3.00!)
	_exp_add_box(st, Vector3(2.725, 1.56, 8.35), Vector3(1.28, 0.08, 1.66), c_alu)
	_exp_add_box(st, Vector3(2.725, 1.605, 8.35), Vector3(1.22, 0.04, 1.50), c_wood)
	_exp_add_box(st, Vector3(2.725, 1.63, 8.35), Vector3(1.16, 0.015, 1.32), c_grip)
	_exp_add_box(st, Vector3(2.725, 1.68, 7.56), Vector3(1.28, 0.16, 0.08), c_yellow)
	_exp_add_box(st, Vector3(2.725, 1.68, 9.14), Vector3(1.28, 0.16, 0.08), c_yellow)
	# Twin slightly slackened catenary mooring lines clearing SW (+3.20, +6.90) & SE (+3.20, +9.80) Dolphin Pilings cleanly!
	_exp_add_beam(st, Vector3(2.52, 1.72, 7.22), Vector3(3.20, 1.64, 7.28), 0.065, c_rope)
	_exp_add_beam(st, Vector3(3.20, 1.64, 7.28), Vector3(3.85, 1.78, 7.15), 0.065, c_rope)
	_exp_add_beam(st, Vector3(2.52, 1.72, 9.48), Vector3(3.20, 1.64, 9.38), 0.065, c_rope)
	_exp_add_beam(st, Vector3(3.20, 1.64, 9.38), Vector3(3.85, 1.78, 9.45), 0.065, c_rope)

	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color.WHITE
	mat.roughness = 0.82
	mat.metallic = 0.08
	mat.metallic_specular = 0.20
	_express_mooring_mat = mat
	mesh.surface_set_material(0, mat)
	return mesh


func _build_express_passenger_ferry() -> void:
	_express_root = Node3D.new()
	_express_root.name = "TruongSaExpressFerry"
	add_child(_express_root)

	_express_hull = Node3D.new()
	_express_hull.name = "ExpressHullPivot"
	_express_hull.rotation_order = EULER_ORDER_YXZ
	_express_root.add_child(_express_hull)

	# Solid Layer-1 colliders fitted cleanly to 20.0m x 5.6m express ferry (walkable aft teak boarding deck Y=1.58m!)
	_add_basic_ship_collider(_express_hull, "ExpressFerryCabinCollider", Vector3(5.4, 4.4, 15.6), Vector3(0.0, 1.5, -2.0))
	_add_basic_ship_collider(_express_hull, "ExpressFerryAftDeckCollider", Vector3(5.0, 2.2, 4.1), Vector3(0.0, 0.48, 7.85))

	# DC #1: Merged Express Ferry Hull, Livery, Glass Wheelhouse & Passenger Deck Seating
	var hull_mi := MeshInstance3D.new()
	hull_mi.name = "ExpressFerryHullMesh"
	hull_mi.mesh = _build_express_hull_mesh()
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hull_mi.visibility_range_end = 1900.0
	hull_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_express_hull.add_child(hull_mi)

	# DC #2: Emissive Navigation Lights & Warm Cabin Accent Glow (0 dynamic lights!)
	var nav_mi := MeshInstance3D.new()
	nav_mi.name = "ExpressFerryNavLights"
	nav_mi.mesh = _build_express_nav_lights_mesh()
	nav_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nav_mi.visibility_range_end = 1500.0
	nav_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_express_hull.add_child(nav_mi)

	# DC #3: Waving Vietnam National Flag on Port-Aft Stern Jackstaff (shared flag_wind.gdshader)
	var flag := WorldBuilderUtils.add_vietnam_flag(_express_hull, Vector3(-1.85, 3.05, 9.65), 1.35, 0.90, false)
	flag.name = "ExpressFerrySternFlag"
	flag.rotation.y = PI * 0.5
	flag.visibility_range_end = 420.0
	flag.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

	# DC #4A (berthed only): Starboard-Aft Wooden Boarding Gangway + Layer-1 StaticBody3D Collider + Mooring Lines!
	_express_mooring_rig = MeshInstance3D.new()
	_express_mooring_rig.name = "ExpressFerryMooringRig"
	_express_mooring_rig.mesh = _build_express_mooring_rig_mesh()
	_express_mooring_rig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_express_mooring_rig.visibility_range_end = 220.0
	_express_mooring_rig.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_express_mooring_rig.visible = false
	_express_hull.add_child(_express_mooring_rig)

	var exp_gw_sb := StaticBody3D.new()
	exp_gw_sb.name = "ExpressGangwayColliderBody"
	exp_gw_sb.collision_layer = 1
	exp_gw_sb.collision_mask = 0
	exp_gw_sb.position = Vector3(2.725, 1.56, 8.35)
	var exp_gw_cs := CollisionShape3D.new()
	var exp_gw_bx := BoxShape3D.new()
	exp_gw_bx.size = Vector3(1.36, 0.16, 1.70)
	exp_gw_cs.shape = exp_gw_bx
	exp_gw_cs.disabled = true
	exp_gw_sb.add_child(exp_gw_cs)
	_express_mooring_rig.add_child(exp_gw_sb)
	_express_gangway_collider = exp_gw_cs

	# DC #4B (underway only): Lightweight World-Space Curved Wake Trail (visible = false berthed!)
	_express_wake = CurvedWakeTrail.new()
	_express_wake.name = "ExpressFerryCurvedWake"
	_express_wake.set_meta("no_batch", true)
	_express_wake.configure(2.1, 6.2, 2.0, 9.5)
	_express_wake.visibility_range_end = 420.0
	_express_root.add_child(_express_wake)


func _build_express_approach_leg1() -> void:
	# Clean approach arc from harbor entry (-38, 125) staying strictly West of Naval Pier (X>=10) & South of Floating Pier!
	_exp_sp1_p0 = EXPRESS_ENTRY_WAYPOINT
	_exp_sp1_p1 = Vector2(-8.0, 72.0)
	_exp_sp1_p2 = Vector2(-4.0, 3.0)
	_exp_sp1_p3 = EXPRESS_STAGE_POS
	_exp_sp1_len = _rebuild_arc_lut(_exp_sp1_p0, _exp_sp1_p1, _exp_sp1_p2, _exp_sp1_p3, _exp_sp1_lut)


func _begin_express_approach_from_live(silent: bool) -> void:
	_express_phase = "channel_approach"
	_express_approach_dist = 0.0
	_build_express_approach_leg1()

	var live_fwd := Vector2(-sin(_express_yaw), -cos(_express_yaw))
	var d_entry := _express_pos.distance_to(EXPRESS_ENTRY_WAYPOINT)
	if d_entry < 24.0:
		_express_approach_has_leg0 = false
		_express_approach_on_leg1 = true
		_exp_sp1_p0 = _express_pos
		_exp_sp1_len = _rebuild_arc_lut(_exp_sp1_p0, _exp_sp1_p1, _exp_sp1_p2, _exp_sp1_p3, _exp_sp1_lut)
	else:
		_express_approach_has_leg0 = true
		_express_approach_on_leg1 = false
		var entry_exit_dir := (_exp_sp1_p1 - _exp_sp1_p0).normalized()
		_exp_sp0_p0 = _express_pos
		_exp_sp0_p1 = _express_pos + live_fwd * clampf(d_entry * 0.34, 20.0, 105.0)
		_exp_sp0_p1.y = maxf(_exp_sp0_p1.y, 145.0)
		_exp_sp0_p2 = EXPRESS_ENTRY_WAYPOINT - entry_exit_dir * clampf(d_entry * 0.30, 24.0, 95.0)
		_exp_sp0_p2.y = maxf(_exp_sp0_p2.y, 155.0)
		_exp_sp0_p3 = EXPRESS_ENTRY_WAYPOINT
		_exp_sp0_len = _rebuild_arc_lut(_exp_sp0_p0, _exp_sp0_p1, _exp_sp0_p2, _exp_sp0_p3, _exp_sp0_lut)

	if not silent:
		fleet_announcement.emit("Tàu Cao Tốc Trường Sa Express đang tiến vào Bến Đông Cảng Đất Liền đón khách!")


func _begin_express_departing(silent: bool) -> void:
	_express_phase = "departing"
	_express_depart_stage = 0
	_express_depart_stow_timer = 0.0
	_express_depart_dist = 0.0
	_express_speed = 0.0
	# Graceful South-West -> South exit clearing Naval Piers (X>=10) and Mainland Quay (Z<=-32)
	_exp_sp0_p0 = EXPRESS_DEPART_STAGE_POS
	_exp_sp0_p1 = Vector2(-48.0, 4.0)
	_exp_sp0_p2 = Vector2(-52.0, 65.0)
	_exp_sp0_p3 = Vector2(-15.0, 185.0)
	_exp_sp0_len = _rebuild_arc_lut(_exp_sp0_p0, _exp_sp0_p1, _exp_sp0_p2, _exp_sp0_p3, _exp_sp0_lut)
	if not silent:
		fleet_announcement.emit("Tàu Cao Tốc Trường Sa Express rời Bến Đông Cảng Đất Liền ra hải trình!")


func _should_express_yield_to_hq571() -> bool:
	# Yield East Berth smoothly for BOTH scheduled and emergency HQ-571 sorties starting from approach phase!
	return (
		_hq561_phase == "channel_approach"
		or _hq561_phase == "berthing_lateral"
		or _hq561_phase == "berthed"
		or _hq561_urgent_timer > 0.0
	)


func _is_express_berth_window(h: float) -> bool:
	# Strictly alternating with HQ-571 (approach 07:50/14:20, berthed 08:30-11:30 & 15:00-18:00):
	# Express departs before 07:35 & 14:05 -> berthed 06:00-07:30, 11:45-14:00, 18:15-22:00!
	return (
		(h >= 6.00 and h <= 7.50)
		or (h >= 11.75 and h <= 14.00)
		or (h >= 18.25 and h <= 22.00)
	)


func _is_express_approach_window(h: float) -> bool:
	return (
		(h >= 5.75 and h < 7.45)
		or (h >= 11.583 and h < 13.95)
		or (h >= 18.083 and h < 21.95)
	)


func _sync_express_to_clock_immediate(h: float) -> void:
	var hq_blocking := _should_express_yield_to_hq571()
	if _is_express_berth_window(h) and not hq_blocking:
		_express_phase = "berthed"
		_express_pos = EXPRESS_BERTH
		_express_last_pos = EXPRESS_BERTH
		_express_yaw = EXPRESS_BERTH_YAW
		_express_speed = 0.0
		_express_buoyancy_blend = 0.0
	elif _is_express_approach_window(h) and not hq_blocking:
		_build_express_approach_leg1()
		_express_phase = "channel_approach"
		_express_approach_has_leg0 = false
		_express_approach_on_leg1 = true
		_express_approach_dist = _exp_sp1_len * 0.55
		var u := _dist_to_u(_exp_sp1_lut, _exp_sp1_len, _express_approach_dist)
		_express_pos = _eval_cubic(_exp_sp1_p0, _exp_sp1_p1, _exp_sp1_p2, _exp_sp1_p3, u)
		var tang := _eval_cubic_deriv(_exp_sp1_p0, _exp_sp1_p1, _exp_sp1_p2, _exp_sp1_p3, u)
		_express_yaw = atan2(-tang.x, -tang.y) if tang.length_squared() > 0.001 else EXPRESS_BERTH_YAW
		_express_speed = EXPRESS_APPROACH_MPS
		_express_last_pos = _express_pos
		_express_buoyancy_blend = 1.0
	else:
		_express_phase = "offshore_cruise"
		_express_patrol_angle = fposmod(h * 0.78 + 1.15, TAU)
		_express_pos = Vector2(
			EXPRESS_PATROL_CENTER.x + cos(_express_patrol_angle) * EXPRESS_PATROL_RX,
			EXPRESS_PATROL_CENTER.y + sin(_express_patrol_angle) * EXPRESS_PATROL_RZ
		)
		var tangent := Vector2(
			-sin(_express_patrol_angle) * EXPRESS_PATROL_RX,
			cos(_express_patrol_angle) * EXPRESS_PATROL_RZ
		)
		_express_yaw = atan2(-tangent.x, -tangent.y)
		_express_speed = EXPRESS_CRUISE_MPS
		_express_last_pos = _express_pos
		_express_buoyancy_blend = 1.0


func _reset_express_hydro_state(clear_wake: bool) -> void:
	_express_heave_vel = 0.0
	_express_pitch_vel = 0.0
	_express_roll_vel = 0.0
	_express_pitch_rad = 0.0
	_express_roll_rad = 0.0
	_express_prev_yaw = _express_yaw
	_express_yaw_rate_smooth = 0.0
	_express_turn_heel = 0.0
	_express_prev_wake_pos = _express_pos
	if clear_wake and _express_wake != null and is_instance_valid(_express_wake):
		_express_wake.clear_trail()


func _apply_express_buoyancy_damped(
	fwd2: Vector2,
	right2: Vector2,
	buoy_blend: float,
	turn_heel: float,
	dt: float,
	snap: bool
) -> void:
	if _express_root == null or _express_hull == null:
		return
	var b4 := Vector4.ZERO
	if _ocean_physics != null and buoy_blend > 0.0001:
		b4 = _ocean_physics.sample_vessel_buoyancy_4pt(_express_pos, fwd2, right2, 8.4, 2.5)
	var target_y := b4.x * buoy_blend
	var target_pitch := clampf(b4.y * 0.68 * buoy_blend, -0.14, 0.14)
	var wave_roll: float = b4.z * 0.64 * buoy_blend
	if OceanPhysics != null and buoy_blend > 0.1:
		var beam_dot: float = absf(right2.dot(OceanPhysics.wind_dir))
		if beam_dot > 0.65:
			var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
			wave_roll *= (1.0 + 0.22 * beam_t)
	var target_roll := clampf(wave_roll + turn_heel, -0.22, 0.22)

	if snap or dt <= 0.0:
		_express_heave_vel = 0.0
		_express_pitch_vel = 0.0
		_express_roll_vel = 0.0
		_express_pitch_rad = target_pitch
		_express_roll_rad = target_roll
		_express_root.position = Vector3(_express_pos.x, target_y, _express_pos.y)
	else:
		var sub_dt := minf(dt, 0.05)
		var cur_y := _express_root.position.y
		_express_heave_vel += ((target_y - cur_y) * 11.0 - _express_heave_vel * 5.6) * sub_dt
		cur_y += _express_heave_vel * sub_dt
		_express_pitch_vel += ((target_pitch - _express_pitch_rad) * 10.5 - _express_pitch_vel * 5.4) * sub_dt
		_express_roll_vel += ((target_roll - _express_roll_rad) * 9.5 - _express_roll_vel * 5.0) * sub_dt
		_express_pitch_rad = clampf(_express_pitch_rad + _express_pitch_vel * sub_dt, -0.18, 0.18)
		_express_roll_rad = clampf(_express_roll_rad + _express_roll_vel * sub_dt, -0.24, 0.24)
		_express_root.position = Vector3(_express_pos.x, cur_y, _express_pos.y)

	_express_root.rotation = Vector3(0.0, _express_yaw, 0.0)
	_express_hull.rotation = Vector3(_express_pitch_rad, 0.0, _express_roll_rad)


func _update_express_ferry(delta: float, immediate: bool) -> void:
	if _express_root == null:
		return
	var h: float = float(_game_state.time_of_day) if _game_state != null else 6.75
	var dh := absf(h - _express_last_clock_h) if _express_last_clock_h >= 0.0 else 0.0
	if dh > 12.0:
		dh = 24.0 - dh
	var clock_jumped := (not immediate) and (_express_last_clock_h >= 0.0) and (dh > 0.25)
	_express_last_clock_h = h

	var snap_reset := immediate or clock_jumped
	if snap_reset:
		_sync_express_to_clock_immediate(h)
		_reset_express_hydro_state(true)

	# Yield East Berth smoothly for BOTH scheduled & emergency HQ-571 sorties starting from approach phase!
	var hq_yield := _should_express_yield_to_hq571()
	var want_approach := _is_express_approach_window(h) and not hq_yield
	var want_stay_berthed := (_is_express_berth_window(h) or _is_express_approach_window(h)) and not hq_yield
	var target_buoy := _express_buoyancy_blend if snap_reset else 1.0

	if not snap_reset:
		match _express_phase:
			"offshore_cruise":
				if want_approach:
					_begin_express_approach_from_live(false)
				else:
					var target_spd := clampf(EXPRESS_CRUISE_MPS + sin(_anim_t * 0.22 + 0.8) * 0.55, 8.6, 10.4)
					_express_speed = move_toward(_express_speed, target_spd, 0.95 * delta)
					var look_ang := _express_patrol_angle + 0.30
					var target_pt := Vector2(
						EXPRESS_PATROL_CENTER.x + cos(look_ang) * EXPRESS_PATROL_RX,
						EXPRESS_PATROL_CENTER.y + sin(look_ang) * EXPRESS_PATROL_RZ
					)
					var to_t := target_pt - _express_pos
					var ex := -sin(_express_patrol_angle) * EXPRESS_PATROL_RX
					var ez := cos(_express_patrol_angle) * EXPRESS_PATROL_RZ
					var arc_spd := maxf(sqrt(ex * ex + ez * ez), 50.0)
					if to_t.length() < 110.0:
						_express_patrol_angle = fposmod(_express_patrol_angle + (_express_speed / arc_spd) * delta, TAU)
					var desired_yaw := atan2(-to_t.x, -to_t.y) if to_t.length_squared() > 1.0 else _express_yaw
					_express_yaw = _step_angle(_express_yaw, desired_yaw, 0.36 * delta)
					var fwd_step := Vector2(-sin(_express_yaw), -cos(_express_yaw))
					_express_pos = _avoid_marine_obstacles(_express_pos + fwd_step * (_express_speed * delta), 16.0, true, "truong_sa_express")
					target_buoy = 1.0

			"channel_approach":
				if hq_yield:
					_express_phase = "offshore_cruise"
					# Compute abort patrol angle from live position relative to ellipse center (never cuts across Pier 1!)
					_express_patrol_angle = atan2(
						(_express_pos.y - EXPRESS_PATROL_CENTER.y) / EXPRESS_PATROL_RZ,
						(_express_pos.x - EXPRESS_PATROL_CENTER.x) / EXPRESS_PATROL_RX
					)
				else:
					var rem_dist := (_exp_sp0_len - _express_approach_dist) + _exp_sp1_len if (_express_approach_has_leg0 and not _express_approach_on_leg1) else (_exp_sp1_len - _express_approach_dist)
					var target_spd := EXPRESS_CRUISE_MPS
					if rem_dist <= 220.0:
						if rem_dist > 110.0:
							target_spd = lerpf(EXPRESS_APPROACH_MPS, EXPRESS_CRUISE_MPS, smoothstep(110.0, 220.0, rem_dist))
						elif rem_dist > 36.0:
							target_spd = lerpf(EXPRESS_STAGE_MPS, EXPRESS_APPROACH_MPS, smoothstep(36.0, 110.0, rem_dist))
						else:
							target_spd = lerpf(1.40, EXPRESS_STAGE_MPS, smoothstep(0.0, 36.0, rem_dist))
					_express_speed = move_toward(_express_speed, target_spd, 1.25 * delta)
					_express_approach_dist += _express_speed * delta

					if _express_approach_has_leg0 and not _express_approach_on_leg1:
						if _express_approach_dist >= _exp_sp0_len:
							_express_approach_dist -= _exp_sp0_len
							_express_approach_on_leg1 = true
					if _express_approach_has_leg0 and not _express_approach_on_leg1:
						var u0 := _dist_to_u(_exp_sp0_lut, _exp_sp0_len, _express_approach_dist)
						_express_pos = _eval_cubic(_exp_sp0_p0, _exp_sp0_p1, _exp_sp0_p2, _exp_sp0_p3, u0)
						var t0 := _eval_cubic_deriv(_exp_sp0_p0, _exp_sp0_p1, _exp_sp0_p2, _exp_sp0_p3, u0)
						if t0.length_squared() > 0.001:
							_express_yaw = _step_angle(_express_yaw, atan2(-t0.x, -t0.y), 0.55 * delta)
					else:
						if _express_approach_dist >= _exp_sp1_len:
							_express_pos = EXPRESS_STAGE_POS
							_express_yaw = lerp_angle(_express_yaw, EXPRESS_BERTH_YAW, 0.5)
							_express_phase = "berthing_lateral"
						else:
							var u1 := _dist_to_u(_exp_sp1_lut, _exp_sp1_len, _express_approach_dist)
							_express_pos = _eval_cubic(_exp_sp1_p0, _exp_sp1_p1, _exp_sp1_p2, _exp_sp1_p3, u1)
							var t1 := _eval_cubic_deriv(_exp_sp1_p0, _exp_sp1_p1, _exp_sp1_p2, _exp_sp1_p3, u1)
							var curve_yaw := atan2(-t1.x, -t1.y) if t1.length_squared() > 0.001 else EXPRESS_BERTH_YAW
							var align_blend := smoothstep(0.80, 1.0, u1)
							_express_yaw = _step_angle(_express_yaw, lerp_angle(curve_yaw, EXPRESS_BERTH_YAW, align_blend), 0.62 * delta)
				target_buoy = 1.0

			"berthing_lateral":
				if hq_yield:
					_begin_express_departing(true)
					_express_depart_stage = 1
				else:
					var clear_z := maxf(0.0, _express_pos.y - EXPRESS_BERTH.y)
					var lat_target := lerpf(0.42, EXPRESS_LATERAL_MPS, smoothstep(0.0, 5.5, clear_z))
					_express_speed = move_toward(_express_speed, lat_target, 0.90 * delta)
					_express_pos.x = move_toward(_express_pos.x, EXPRESS_BERTH.x, 0.85 * delta)
					_express_pos.y = maxf(EXPRESS_BERTH.y, _express_pos.y - _express_speed * delta)
					_express_yaw = _step_angle(_express_yaw, EXPRESS_BERTH_YAW, 0.72 * delta)
					target_buoy = smoothstep(0.0, 7.0, clear_z)
					if _express_pos.y <= EXPRESS_BERTH.y + 0.04 and absf(_express_pos.x - EXPRESS_BERTH.x) <= 0.08:
						_express_pos = EXPRESS_BERTH
						_express_yaw = EXPRESS_BERTH_YAW
						_express_speed = 0.0
						_express_buoyancy_blend = 0.0
						_express_phase = "berthed"
						fleet_announcement.emit("Tàu Cao Tốc Trường Sa Express đã cập Bến Đông Cảng Đất Liền — mở cầu lên tàu đón hành khách!")

			"berthed":
				_express_pos = EXPRESS_BERTH
				_express_yaw = EXPRESS_BERTH_YAW
				_express_speed = 0.0
				target_buoy = 0.0
				if not want_stay_berthed:
					_begin_express_departing(false)

			"departing":
				if _express_depart_stage == 0:
					_express_pos = EXPRESS_BERTH
					_express_yaw = EXPRESS_BERTH_YAW
					_express_speed = 0.0
					target_buoy = 0.0
					_express_depart_stow_timer += delta
					if _express_depart_stow_timer >= 1.2:
						_express_depart_stage = 1
				elif _express_depart_stage == 1:
					var dist_from_pier := maxf(0.0, _express_pos.y - EXPRESS_BERTH.y)
					var target_lat := lerpf(0.55, EXPRESS_LATERAL_MPS, smoothstep(0.0, 4.0, dist_from_pier))
					_express_speed = move_toward(_express_speed, target_lat, 0.85 * delta)
					_express_pos.x = move_toward(_express_pos.x, EXPRESS_DEPART_STAGE_POS.x, 0.75 * delta)
					_express_pos.y = minf(EXPRESS_DEPART_STAGE_POS.y, _express_pos.y + _express_speed * delta)
					_express_yaw = EXPRESS_BERTH_YAW
					target_buoy = smoothstep(2.0, 11.0, dist_from_pier)
					if _express_pos.y >= EXPRESS_DEPART_STAGE_POS.y - 0.05:
						_express_pos = EXPRESS_DEPART_STAGE_POS
						_express_depart_stage = 2
						_express_depart_dist = 0.0
				else:
					var prog := clampf(_express_depart_dist / maxf(_exp_sp0_len, 1.0), 0.0, 1.0)
					var target_exit_spd := lerpf(EXPRESS_STAGE_MPS, EXPRESS_CRUISE_MPS, smoothstep(0.0, 0.82, prog))
					_express_speed = move_toward(_express_speed, target_exit_spd, 1.10 * delta)
					_express_depart_dist += _express_speed * delta
					if _express_depart_dist >= _exp_sp0_len:
						_express_phase = "offshore_cruise"
						_express_patrol_angle = atan2(
							(_express_pos.y - EXPRESS_PATROL_CENTER.y) / EXPRESS_PATROL_RZ,
							(_express_pos.x - EXPRESS_PATROL_CENTER.x) / EXPRESS_PATROL_RX
						)
					else:
						var du := _dist_to_u(_exp_sp0_lut, _exp_sp0_len, _express_depart_dist)
						_express_pos = _eval_cubic(_exp_sp0_p0, _exp_sp0_p1, _exp_sp0_p2, _exp_sp0_p3, du)
						var dtang := _eval_cubic_deriv(_exp_sp0_p0, _exp_sp0_p1, _exp_sp0_p2, _exp_sp0_p3, du)
						if dtang.length_squared() > 0.001:
							_express_yaw = _step_angle(_express_yaw, atan2(-dtang.x, -dtang.y), 0.55 * delta)
					target_buoy = 1.0

	_express_last_pos = _express_pos
	if _ocean_physics != null and _ocean_physics.has_method("register_ship_footprint"):
		_ocean_physics.register_ship_footprint(
			"truong_sa_express",
			_express_pos,
			Vector2(-sin(_express_yaw), -cos(_express_yaw)),
			10.0,
			2.8
		)
	var is_berthed := (_express_phase == "berthed")
	var is_stowing := (_express_phase == "departing" and _express_depart_stage == 0)
	var is_moored := is_berthed or is_stowing

	if not snap_reset and _express_pos.distance_squared_to(_express_prev_wake_pos) > 2500.0:
		snap_reset = true
		_reset_express_hydro_state(true)

	if _express_mooring_rig != null:
		_express_mooring_rig.visible = is_berthed
	if _express_gangway_collider != null:
		_express_gangway_collider.disabled = not is_berthed

	# Scale Express Ferry unshaded nav lights & cabin glow cleanly by GameState.night_factor (zero alloc!)
	if _express_nav_mat != null:
		var nf := clampf(float(_game_state.night_factor), 0.0, 1.0) if _game_state != null else 0.0
		if immediate or absf(nf - _express_last_night_factor) > 0.012:
			_express_last_night_factor = nf
			var nav_gain := lerpf(0.42, 2.55, nf)
			_express_nav_mat.albedo_color = Color(nav_gain, nav_gain, nav_gain, 1.0)

	var is_forward_sailing := (
		_express_phase == "offshore_cruise"
		or _express_phase == "channel_approach"
		or (_express_phase == "departing" and _express_depart_stage == 2)
	)
	var wake_spd := _express_speed if is_forward_sailing else 0.0
	var fwd2 := Vector2(-sin(_express_yaw), -cos(_express_yaw))
	var right2 := Vector2(cos(_express_yaw), -sin(_express_yaw))

	if is_moored:
		_express_buoyancy_blend = 0.0
		_reset_express_hydro_state(false)
		_express_root.position = Vector3(EXPRESS_BERTH.x, 0.0, EXPRESS_BERTH.y)
		_express_root.rotation = Vector3(0.0, EXPRESS_BERTH_YAW, 0.0)
		if _express_hull != null:
			_express_hull.rotation = Vector3.ZERO
	else:
		if snap_reset:
			_express_buoyancy_blend = target_buoy
			_express_prev_yaw = _express_yaw
			_express_yaw_rate_smooth = 0.0
			_express_turn_heel = 0.0
		else:
			_express_buoyancy_blend = move_toward(_express_buoyancy_blend, target_buoy, delta * 0.95)
			var yaw_diff := angle_difference(_express_prev_yaw, _express_yaw)
			var raw_yaw_rate := 0.0
			if delta > 0.0001 and absf(yaw_diff) < 0.65:
				raw_yaw_rate = clampf(yaw_diff / delta, -0.75, 0.75)
			_express_yaw_rate_smooth = lerpf(_express_yaw_rate_smooth, raw_yaw_rate, 1.0 - exp(-4.8 * delta))
			_express_prev_yaw = _express_yaw
			var raw_heel := clampf(
				-wake_spd * _express_yaw_rate_smooth * EXPRESS_TURN_HEEL_GAIN,
				-EXPRESS_MAX_TURN_HEEL_RAD,
				EXPRESS_MAX_TURN_HEEL_RAD
			) * _express_buoyancy_blend
			_express_turn_heel = lerpf(_express_turn_heel, raw_heel, 1.0 - exp(-5.0 * delta))
		_apply_express_buoyancy_damped(fwd2, right2, _express_buoyancy_blend, _express_turn_heel, delta, snap_reset)

	# Lightweight World-Space Curved Wake Trail (mutually exclusive with MooringRig -> peak <= 4 DC!)
	if _express_wake != null and is_instance_valid(_express_wake):
		var in_wake_range := false
		if not snap_reset and not is_moored:
			var vp := get_viewport()
			if vp != null:
				var cam := vp.get_camera_3d()
				if cam != null:
					var ship_wp := _express_root.global_position if _express_root.is_inside_tree() else Vector3(_express_pos.x, 0.0, _express_pos.y)
					in_wake_range = cam.global_position.distance_squared_to(ship_wp) < EXPRESS_WAKE_MAX_DIST_SQ
		if snap_reset or is_moored or not in_wake_range:
			if _express_wake.visible:
				_express_wake.clear_trail()
		else:
			var wake_active := is_forward_sailing and (wake_spd > 0.65)
			if wake_active or _express_wake.visible:
				var stern_xz := Vector2(
					_express_pos.x - fwd2.x * EXPRESS_STERN_WAKE_Z,
					_express_pos.y - fwd2.y * EXPRESS_STERN_WAKE_Z
				)
				var est_drift := clampf(-_express_yaw_rate_smooth * 0.90, -0.20, 0.20) if wake_active else 0.0
				var thr_abs := clampf(wake_spd / EXPRESS_CRUISE_MPS, 0.0, 1.0) if wake_active else 0.0
				_express_wake.update_trail(
					delta,
					stern_xz,
					fwd2,
					right2,
					wake_spd if wake_active else 0.0,
					est_drift,
					thr_abs,
					wake_active
				)

	_express_prev_wake_pos = _express_pos
