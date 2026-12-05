extends Node3D
class_name SurfaceFleet

## Truong Sa Naval Surface Fleet Orchestrator (V5.0 Wave 3 — Metal iOS 60 FPS, 0 Dynamic Lights)
## - Vietnam Navy Transport Ship HQ-571 Truong Sa (Class K122, 68.0m x 12.6m, HQ571ModelBuilder):
##   Continuous 5-phase velocity-integrated maritime state machine with Cubic Bezier arc-length
##   splines (zero teleport, zero speed burst, zero mid-channel freeze):
##     1. offshore_cruise   (South patrol z ~ 420-680m at 10-12 kt)
##     2. channel_approach  (Live position -> channel buoy (-120, 140) -> graceful arc to (-66, 8) facing West)
##     3. berthing_lateral  (Bow/stern lateral thruster slide (-66, 8) -> (-66, -24.8) at 0.8-1.2 m/s + 10m horn blast)
##     4. berthed           (Wave-locked at (-66.0, 0.0, -24.8), 4 mooring ropes, gangway & twin live cargo cranes)
##     5. departing         (Stow gangway/ropes -> horn -> lateral unberth to (-66, 10) -> channel exit to offshore)
## - Preserves 100% of external APIs, signals, and SaveManager/IslandCommandManager/CommanderTablet keys!
## - Molniya 1241.8 Squadron (HQ-377, HQ-378, HQ-375 Drydock) are rendered inside NavalDockyard via Molniya12418Builder.

signal hq561_announcement(msg: String)
signal fleet_announcement(msg: String)

const DK1_POS := Vector2(1555.0, 1315.0)
const HQ561_BERTH := Vector2(-66.0, -24.8)
const HQ561_BERTH_YAW: float = PI * 0.5  # Facing West (-X): starboard (+X local -> -Z North) kisses Mainland Port fenders z=-31.46!
const HQ561_CHANNEL_BUOY := Vector2(-120.0, 140.0)
const HQ561_STAGE_POS := Vector2(-66.0, 8.0)
const HQ561_DEPART_STAGE_POS := Vector2(-66.0, 10.0)
const HQ561_HORIZON_POS := Vector2(-66.0, 560.0)

# Maritime speed calibration (1 kt = 0.514444 m/s)
const KNOT_TO_MPS: float = 0.514444
const MAX_OFFSHORE_MPS: float = 7.20         # 14.0 kt normal offshore ceiling
const URGENT_OFFSHORE_MPS: float = 9.26      # 18.0 kt urgent offshore ceiling
const CRUISE_PATROL_MPS: float = 5.66        # 11.0 kt steady offshore cruise (10-12 kt)
const CHANNEL_ENTRY_MPS: float = 5.14        # 10.0 kt entering harbor channel
const CHANNEL_MID_MPS: float = 2.06          # 4.0 kt inner harbor channel
const CHANNEL_STAGE_MPS: float = 1.80        # 3.5 kt approaching staging point
const LATERAL_BERTH_MAX_MPS: float = 1.15    # 0.8-1.2 m/s sideways thruster berthing
const LATERAL_UNBERTH_MPS: float = 1.05      # 0.8-1.2 m/s sideways thruster unberthing

const OFFSHORE_PATROL_CENTER := Vector2(-60.0, 550.0)
const OFFSHORE_PATROL_RX: float = 220.0
const OFFSHORE_PATROL_RZ: float = 130.0      # Spans z in [420.0 .. 680.0]

const LUT_SAMPLES: int = 32
const HQ561_STERN_WAKE_Z: float = 33.2        # 68.0m hull (bow -34.0, stern +34.0) -> transom wake anchor
const HQ561_WAKE_MAX_DIST_SQ: float = 540.0 * 540.0
const HQ561_TURN_HEEL_GAIN: float = 0.135     # Displacement-hull outward centripetal heel gain
const HQ561_MAX_TURN_HEEL_RAD: float = 0.14   # Safe outward heel clamp (+-8.0 deg)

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
var _hq561_pos: Vector2 = Vector2(-60.0, 680.0)
var _hq561_last_pos: Vector2 = Vector2(-60.0, 680.0)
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
var _hq561_prev_wake_pos: Vector2 = Vector2(-60.0, 680.0)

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


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_sp0_lut.resize(LUT_SAMPLES + 1)
	_sp1_lut.resize(LUT_SAMPLES + 1)
	_build_hq561_supply_ship()
	# Initial placement synchronized cleanly with live GameState.time_of_day
	_update_hq561(0.016, true)


func _exit_tree() -> void:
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
	_game_state = null
	_ocean_physics = null
	_audio_mgr = null


func _process(delta: float) -> void:
	var dt := minf(delta, 0.10)
	_anim_t += dt
	_update_hq561(dt, false)


func get_hq561_pos_xz() -> Vector2:
	return _hq561_last_pos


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
	if _game_state == null:
		_game_state = get_node_or_null("/root/GameState")
	_update_hq561(0.016, true)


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


func _avoid_marine_obstacles(p: Vector2, ship_margin: float, check_main_shelf: bool = true) -> Vector2:
	var out := p
	# 1. Main Truong Sa island shelf
	if check_main_shelf and _ocean_physics != null and _ocean_physics.get_normalized_island_t(out.x, out.y) < 1.28:
		var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
		var rel := out - island_c
		var a := atan2(rel.y, rel.x)
		out = island_c + rel.normalized() * (float(_ocean_physics.truong_sa_shore_radius(a)) * 1.285)
	# 2. South Naval Causeway & Expanded Naval Port Complex
	out = _push_out_rect_2d(out, 6.0 - ship_margin, 22.0 + ship_margin, -108.0 - ship_margin, -10.0 + ship_margin)
	out = _push_out_rect_2d(out, 10.0 - ship_margin, 250.0 + ship_margin, -10.0 - ship_margin, 6.0 + ship_margin)
	out = _push_out_rect_2d(out, 142.0 - ship_margin, 174.0 + ship_margin, 6.0 - ship_margin, 100.0 + ship_margin)
	out = _push_out_rect_2d(out, 194.0 - ship_margin, 226.0 + ship_margin, 6.0 - ship_margin, 108.0 + ship_margin)
	out = _push_out_rect_2d(out, 250.0 - ship_margin, 354.0 + ship_margin, -14.0 - ship_margin, 14.0 + ship_margin)
	out = _push_out_rect_2d(out, 292.0 - ship_margin, 314.0 + ship_margin, 14.0 - ship_margin, 96.0 + ship_margin)
	out = _push_out_rect_2d(out, 346.0 - ship_margin, 364.0 + ship_margin, -14.0 - ship_margin, 124.0 + ship_margin)
	out = _push_out_rect_2d(out, 322.0 - ship_margin, 364.0 + ship_margin, 110.0 - ship_margin, 124.0 + ship_margin)
	# 3. DK1/15 pilings
	var dk_rel := out - DK1_POS
	var dk_min := 28.0 + ship_margin
	if dk_rel.length() < dk_min and dk_rel.length() > 0.001:
		out = DK1_POS + dk_rel.normalized() * dk_min
	# 4. 3 Satellite Islands
	for isl: Array in [
		[Vector2(-720.0, -1650.0), 92.0 + ship_margin, 62.0 + ship_margin],
		[Vector2(1320.0, 340.0), 78.0 + ship_margin, 50.0 + ship_margin],
		[Vector2(-1350.0, -280.0), 86.0 + ship_margin, 56.0 + ship_margin],
	]:
		var ic: Vector2 = isl[0] as Vector2
		var irx: float = float(isl[1])
		var irz: float = float(isl[2])
		var d := out - ic
		var ne := Vector2(d.x / irx, d.y / irz)
		var el := ne.length()
		if el < 1.0 and el > 0.0001:
			var pn := ne / el
			out = ic + Vector2(pn.x * irx, pn.y * irz)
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
					# Smooth continuous oval patrol South of island (z in [420..680m]) at 10-12 kt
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
					_hq561_pos += fwd2 * (_hq561_speed * delta)
					target_buoy = 1.0

			"channel_approach":
				var rem_dist := (_sp0_len - _approach_dist) + _sp1_len if (_approach_has_leg0 and not _approach_on_leg1) else (_sp1_len - _approach_dist)
				var max_off_spd := URGENT_OFFSHORE_MPS if _hq561_urgent_timer > 0.0 else MAX_OFFSHORE_MPS
				# Continuous monotonic deceleration: 14-18 kt offshore -> 10 kt buoy -> 4 kt channel -> 3.5 kt -> 1.25 m/s staging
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
	var target_roll := clampf(b4.z * 0.58 * buoy_blend + turn_heel, -0.19, 0.19)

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
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		for child in node.get_children():
			stack.push_back(child)
