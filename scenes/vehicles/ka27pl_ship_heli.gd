extends Node3D
class_name Ka27PLShipHeli

## Vietnam People's Navy Shipborne ASW Helicopter Kamov Ka-27PL aboard Flagship HQ-179 Dinh Tien Hoang
## Strict Metal iOS 30 FPS & Jetsam VRAM Guardrails:
## - Built with Ka27PLModelBuilder.build_ka27pl(self) (<= 8 DC, cast_shadow = OFF, 0 outdoor dynamic lights)
## - Full ASW state machine: "hangar_stowed" <-> "taxi_out" -> "takeoff" -> "asw_patrol" ->
##   "dipping_sonar" -> "torpedo_drop" -> "landing" -> "hangar_stowed"
## - Strictly contra-rotating coaxial rotors (rotor_upper += spin, rotor_lower -= spin)
## - Drives parent HQ179Vessel.set_hangar_door_open(bool) during taxi_out & landing hangar transitions
## - Zero per-frame heap allocations in _process(), complete resource/audio cleanup in _exit_tree() -> 0 leaks

signal status_changed(state: String, label: String)
signal heli_announcement(msg: String)
signal asw_contact_engaged(world_pos: Vector3)

const BUILDER_SCRIPT_PATH: String = "res://scenes/vehicles/ka27pl_model_builder.gd"
const DEFAULT_PAD_LOCAL := Vector3(0.0, 5.44, 57.0)
const DEFAULT_HANGAR_STOW_LOCAL := Vector3(0.0, 5.44, 40.5)
const DEFAULT_DIPPING_ORIGIN := Vector3(0.0, 0.72, 1.40)
const DEFAULT_TORP_BAY_ORIGIN := Vector3(0.0, 0.45, 0.25)

const PATROL_RADIUS_M: float = 285.0
const PATROL_ALTITUDE_M: float = 54.0
const TAKEOFF_CLIMB_M: float = 19.0
const DIPPING_HOVER_Y: float = 18.0
const TORPEDO_DROP_ALT_Y: float = 24.0
const CRUISE_SPEED_MPS: float = 44.0
const TAXI_DOOR_WAIT_SEC: float = 0.75
const TAXI_ROLL_DUR_SEC: float = 2.40
const SPOOL_DUR_SEC: float = 2.20
const SAMPLE_RATE: int = 22050

var _ship_ref: Node3D = null
var _helideck_pad_local: Vector3 = DEFAULT_PAD_LOCAL
var _hangar_stow_local: Vector3 = DEFAULT_HANGAR_STOW_LOCAL
var _dipping_sonar_origin: Vector3 = DEFAULT_DIPPING_ORIGIN
var _torpedo_bay_origin: Vector3 = DEFAULT_TORP_BAY_ORIGIN

var _game_state: Node = null
var _ocean_physics: Node = null
var _audio_mgr: Node = null
var _interior_mgr: Node = null
var _missile_sim: Node = null

var _state: String = "hangar_stowed"
var _state_timer: float = 0.0
var _anim_t: float = 0.0

# Taxi, Takeoff, Patrol, Dipping Sonar, Torpedo Drop & Landing Sub-states
var _taxi_phase: int = 0          # 0=door_open, 1=roll_to_pad, 2=unfold_and_spool_up
var _taxi_t: float = 0.0
var _taxi_cur_local: Vector3 = DEFAULT_HANGAR_STOW_LOCAL
var _taxi_in_start_local: Vector3 = DEFAULT_PAD_LOCAL
var _taxi_in_delay: float = 0.95
var _taxi_in_dur: float = TAXI_ROLL_DUR_SEC
var _landing_phase: int = 0       # 0=approach_pad, 1=vertical_descend, 2=spool_down_fold_and_taxi_in
var _landing_height_offset: float = 14.0
var _takeoff_height_offset: float = 0.0
var _patrol_angle: float = 0.0
var _patrol_cycle_timer: float = 0.0
var _has_explicit_asw_target: bool = false
var _asw_target_xz: Vector2 = Vector2(760.0, 260.0)
var _asw_target_label: String = "Tọa độ tuần tra ngầm"
var _asw_sortie_engaged: bool = false
var _rotors_folded: bool = true
var _rotor_unfold_scale: float = 1.0

# Dipping Sonar & Lightweight ASW Torpedo Drop State (0 alloc!)
var _sonar_phase: int = 0         # 0=lowering, 1=pinging, 2=reeling
var _sonar_cable_len: float = 0.0
var _sonar_ping_emitted: bool = false
var _torp_released: bool = false
var _torp_active: bool = false
var _torp_pos: Vector3 = Vector3.ZERO
var _torp_vel: Vector3 = Vector3.ZERO
var _torp_age: float = 0.0

# Flight Kinematics
var _rotor_rpm: float = 0.0
var _cur_yaw: float = PI
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _vel: Vector3 = Vector3.ZERO

# Visual References (from Ka27PLModelBuilder, <= 8 DC, 0 dynamic lights!)
var _visual_root: Node3D = null
var _rotor_upper_pivot: Node3D = null
var _rotor_lower_pivot: Node3D = null
var _rotor_upper_mi: MeshInstance3D = null
var _rotor_lower_mi: MeshInstance3D = null
var _rotor_upper_spread_mesh: ArrayMesh = null
var _rotor_lower_spread_mesh: ArrayMesh = null
var _rotor_upper_folded_mesh: ArrayMesh = null
var _rotor_lower_folded_mesh: ArrayMesh = null
var _rotor_blur_disc: MeshInstance3D = null
var _rotor_blur_mat: StandardMaterial3D = null
var _nav_lamps_root: Node3D = null
var _strobe_mat: StandardMaterial3D = null

# Dipping Sonar + Lightweight ASW Torpedo Visuals (1 ImmediateMesh <= 1 DC active, 0 DC stowed!)
var _asw_fx_mesh: ImmediateMesh = null
var _asw_fx_mi: MeshInstance3D = null
var _asw_fx_mat: StandardMaterial3D = null

# 3D Spatial Coaxial Rotor Audio (zero leaks on _exit_tree!)
var _rotor_audio_3d: AudioStreamPlayer3D = null
var _local_rotor_wav: AudioStreamWAV = null
var _is_headless: bool = false


func _ready() -> void:
	add_to_group("ka27pl_ship_heli")
	top_level = true
	rotation_order = EULER_ORDER_YXZ
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_interior_mgr = get_node_or_null("/root/InteriorManager")
	_build_visuals()
	_build_asw_fx_mesh()
	_setup_rotor_audio()
	_snap_to_ship_local(_hangar_stow_local)


func _exit_tree() -> void:
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
		_rotor_audio_3d.stop()
		_rotor_audio_3d.stream = null
	_local_rotor_wav = null
	if _asw_fx_mesh != null:
		_asw_fx_mesh.clear_surfaces()
	if _asw_fx_mi != null and is_instance_valid(_asw_fx_mi):
		_asw_fx_mi.visible = false
		_asw_fx_mi.mesh = null
		_asw_fx_mi.material_override = null
	_asw_fx_mesh = null
	_asw_fx_mi = null
	_asw_fx_mat = null
	_ship_ref = null
	_game_state = null
	_ocean_physics = null
	_audio_mgr = null
	_interior_mgr = null
	_missile_sim = null
	_visual_root = null
	_rotor_upper_pivot = null
	_rotor_lower_pivot = null
	_rotor_upper_mi = null
	_rotor_lower_mi = null
	_rotor_upper_spread_mesh = null
	_rotor_lower_spread_mesh = null
	_rotor_upper_folded_mesh = null
	_rotor_lower_folded_mesh = null
	_rotor_blur_disc = null
	_rotor_blur_mat = null
	_nav_lamps_root = null
	_strobe_mat = null


# ==============================================================================
# PUBLIC BINDING & COMMAND API
# ==============================================================================
func bind_to_ship(ship: Node3D) -> void:
	_ship_ref = ship
	if _ship_ref != null and is_instance_valid(_ship_ref):
		if _ship_ref.has_method("get_helideck_pad_local"):
			var pv: Variant = _ship_ref.call("get_helideck_pad_local")
			if pv is Vector3:
				_helideck_pad_local = pv as Vector3
		if _ship_ref.has_method("get_hangar_stow_local"):
			var hv: Variant = _ship_ref.call("get_hangar_stow_local")
			if hv is Vector3:
				_hangar_stow_local = hv as Vector3
	if _state == "hangar_stowed":
		_snap_to_ship_local(_hangar_stow_local)


func setup(ship: Node3D, pad_local: Vector3 = DEFAULT_PAD_LOCAL, hangar_local: Vector3 = DEFAULT_HANGAR_STOW_LOCAL) -> void:
	_helideck_pad_local = pad_local
	_hangar_stow_local = hangar_local
	bind_to_ship(ship)


func command_launch_asw(target_xz: Vector2 = Vector2.INF) -> void:
	var resolved_xz := target_xz
	var lbl := ""
	if not resolved_xz.is_finite():
		if _game_state != null and bool(_game_state.get("gps_active")):
			var gp_v: Variant = _game_state.get("gps_target")
			if gp_v is Vector3:
				var gp := gp_v as Vector3
				var g2 := Vector2(gp.x, gp.z)
				if g2.distance_to(_get_ship_xz()) > 55.0:
					resolved_xz = g2
					var glbl := str(_game_state.get("gps_label"))
					lbl = glbl if not glbl.is_empty() else ("Tọa độ GPS (%.0f, %.0f)" % [g2.x, g2.y])
		if not resolved_xz.is_finite():
			var s_xz := _get_ship_xz()
			var s_yaw := _get_ship_yaw()
			var fwd2 := Vector2(-sin(s_yaw), -cos(s_yaw))
			resolved_xz = s_xz + fwd2 * 380.0
			lbl = "Vùng biển phía trước (%.0f, %.0f)" % [resolved_xz.x, resolved_xz.y]
		_has_explicit_asw_target = true
	else:
		lbl = "Mục tiêu săn ngầm (%.0f, %.0f)" % [resolved_xz.x, resolved_xz.y]
		_has_explicit_asw_target = true

	_asw_target_xz = resolved_xz
	_asw_target_label = lbl
	_asw_sortie_engaged = false

	match _state:
		"hangar_stowed":
			_set_state("taxi_out")
			heli_announcement.emit("[Ka-27PL] Mở cửa hầm trực thăng HQ-179! Đưa Ka-27PL ra sàn đáp chuẩn bị xuất kích săn ngầm tới %s!" % _asw_target_label)
		"taxi_out", "takeoff":
			heli_announcement.emit("[Ka-27PL] Đã nạp tọa độ tác chiến săn ngầm: %s!" % _asw_target_label)
		"dipping_sonar", "torpedo_drop":
			heli_announcement.emit("[Ka-27PL] Đang thực hiện thả sonar / ngư lôi tại %s!" % _asw_target_label)
		_:
			_clear_asw_fx_immediate()
			_init_patrol_angle_from_current_pos()
			_set_state("asw_patrol")
			heli_announcement.emit("[Ka-27PL] Chuyển hướng bay săn ngầm tới %s!" % _asw_target_label)


func command_return_and_stow() -> void:
	if _state == "hangar_stowed":
		heli_announcement.emit("[Ka-27PL] Trực thăng săn ngầm Ka-27PL hiện đang cất gọn an toàn trong hầm đuôi HQ-179.")
		return
	if _state == "taxi_out":
		_clear_asw_fx_immediate()
		_taxi_in_start_local = _taxi_cur_local
		var cur_dist := _taxi_in_start_local.distance_to(_hangar_stow_local)
		if cur_dist <= 0.15 and _rotor_rpm <= 0.05:
			_rotor_rpm = 0.0
			_set_rotors_folded(true)
			_snap_to_ship_local(_hangar_stow_local)
			_set_ship_hangar_door(false)
			_set_state("hangar_stowed")
			heli_announcement.emit("[Ka-27PL] Hủy xuất kích — trực thăng Ka-27PL đã cố định an toàn trong hầm đuôi HQ-179!")
			return
		var full_dist := maxf(_helideck_pad_local.distance_to(_hangar_stow_local), 0.1)
		_taxi_in_delay = 0.85 if (not _rotors_folded or _rotor_rpm > 0.12) else 0.0
		_taxi_in_dur = maxf(0.45, TAXI_ROLL_DUR_SEC * clampf(cur_dist / full_dist, 0.15, 1.0))
		_set_state("landing")
		_landing_phase = 2
		_taxi_t = 0.0
		_set_ship_hangar_door(true)
		status_changed.emit(_state, get_status_label())
		heli_announcement.emit("[Ka-27PL] Hủy xuất kích — kéo mượt trực thăng Ka-27PL trở lại hầm bảo quản đuôi tàu!")
		return
	if _state == "landing":
		heli_announcement.emit("[Ka-27PL] Trực thăng Ka-27PL đang tiếp cận hạ cánh xuống sàn đáp HQ-179!")
		return
	_clear_asw_fx_immediate()
	_set_state("landing")
	heli_announcement.emit("[Ka-27PL] Lệnh thu hồi! Ka-27PL quay về hạ cánh trên sàn đáp chữ H & cất vào hầm HQ-179.")


func command_toggle_sortie() -> void:
	if _state == "hangar_stowed":
		command_launch_asw(Vector2.INF)
	elif _state == "landing":
		heli_announcement.emit("[Ka-27PL] Đang thu hồi trực thăng Ka-27PL vào hầm đuôi HQ-179.")
	else:
		command_return_and_stow()


func get_state() -> String:
	return _state


func get_status_label() -> String:
	match _state:
		"hangar_stowed":
			return "Trong Hầm"
		"taxi_out":
			return "Ra Sàn Đáp"
		"takeoff":
			return "Cất Cánh"
		"asw_patrol":
			return "Tuần Tra ASW"
		"dipping_sonar":
			return "Thả Sonar Nhúng"
		"torpedo_drop":
			return "Thả Ngư Lôi ASW"
		"landing":
			return "Về Sàn Đáp" if _landing_phase < 2 else "Cất Vào Hầm"
	return "Trong Hầm"


func is_airborne() -> bool:
	if _state == "hangar_stowed" or _state == "taxi_out":
		return false
	if _state == "landing" and _landing_phase == 2:
		return false
	return true


func get_save_state() -> Dictionary:
	return {
		"state": _state,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": _cur_yaw,
		"patrol_angle": _patrol_angle,
		"asw_target_xz": [_asw_target_xz.x, _asw_target_xz.y],
		"asw_engaged": _asw_sortie_engaged,
	}


func restore_save_state(data: Dictionary) -> void:
	_vel = Vector3.ZERO
	_state_timer = 0.0
	_patrol_cycle_timer = 0.0
	_taxi_phase = 0
	_taxi_t = 0.0
	_taxi_in_start_local = _helideck_pad_local
	_taxi_in_delay = 0.95
	_taxi_in_dur = TAXI_ROLL_DUR_SEC
	_landing_phase = 0
	_landing_height_offset = 14.0
	_takeoff_height_offset = 0.0
	_has_explicit_asw_target = false
	_clear_asw_fx_immediate()

	if data.is_empty():
		_rotor_rpm = 0.0
		_asw_sortie_engaged = false
		_set_ship_hangar_door(false)
		_set_rotors_folded(true)
		_set_state("hangar_stowed")
		_snap_to_ship_local(_hangar_stow_local)
		_sync_parked_visuals()
		return

	var saved_state := str(data.get("state", "hangar_stowed"))
	_patrol_angle = float(data.get("patrol_angle", 0.0))
	_asw_sortie_engaged = bool(data.get("asw_engaged", false))
	var txz: Variant = data.get("asw_target_xz")
	if txz is Array and (txz as Array).size() == 2:
		_asw_target_xz = Vector2(float(txz[0]), float(txz[1]))

	if saved_state == "asw_patrol" or saved_state == "dipping_sonar" or saved_state == "torpedo_drop":
		var pv: Variant = data.get("pos")
		if pv is Array and (pv as Array).size() == 3:
			global_position = Vector3(float(pv[0]), maxf(float(pv[1]), 18.0), float(pv[2]))
		_cur_yaw = float(data.get("yaw", PI))
		_cur_pitch = 0.0
		_cur_roll = 0.0
		_rotor_rpm = 1.0
		_set_rotors_folded(false)
		_rotor_unfold_scale = 1.0
		_apply_rotor_scale(1.0)
		_set_ship_hangar_door(false)
		_set_state("asw_patrol")
		_apply_airborne_pose()
	else:
		_rotor_rpm = 0.0
		_set_rotors_folded(true)
		_set_ship_hangar_door(false)
		_set_state("hangar_stowed")
		_snap_to_ship_local(_hangar_stow_local)
		_sync_parked_visuals()


func reset_for_session() -> void:
	_vel = Vector3.ZERO
	_state_timer = 0.0
	_patrol_cycle_timer = 0.0
	_patrol_angle = 0.0
	_taxi_phase = 0
	_taxi_t = 0.0
	_taxi_cur_local = _hangar_stow_local
	_taxi_in_start_local = _helideck_pad_local
	_taxi_in_delay = 0.95
	_taxi_in_dur = TAXI_ROLL_DUR_SEC
	_landing_phase = 0
	_landing_height_offset = 14.0
	_takeoff_height_offset = 0.0
	_has_explicit_asw_target = false
	_asw_sortie_engaged = false
	_rotor_rpm = 0.0
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_clear_asw_fx_immediate()
	_set_ship_hangar_door(false)
	_set_rotors_folded(true)
	_set_state("hangar_stowed")
	_snap_to_ship_local(_hangar_stow_local)
	_sync_parked_visuals()
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
		_rotor_audio_3d.volume_db = -68.0


# ==============================================================================
# FLIGHT STATE MACHINE & KINEMATICS (ZERO PER-FRAME ALLOCS)
# ==============================================================================
func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt
	_state_timer += dt

	match _state:
		"hangar_stowed":
			_tick_hangar_stowed(dt)
		"taxi_out":
			_tick_taxi_out(dt)
		"takeoff":
			_tick_takeoff(dt)
		"asw_patrol":
			_tick_asw_patrol(dt)
		"dipping_sonar":
			_tick_dipping_sonar(dt)
		"torpedo_drop":
			_tick_torpedo_drop(dt)
		"landing":
			_tick_landing(dt)

	_tick_dropped_torpedo(dt)
	_update_coaxial_rotors_lights_and_audio(dt)
	_rebuild_asw_fx_mesh()


func _set_state(new_state: String) -> void:
	if _state == new_state:
		return
	_state = new_state
	_state_timer = 0.0
	match new_state:
		"hangar_stowed":
			_set_ship_hangar_door(false)
		"taxi_out":
			_taxi_phase = 0
			_taxi_t = 0.0
			_set_ship_hangar_door(true)
		"takeoff":
			var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
			var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
			_takeoff_height_offset = 0.0
			_cur_yaw = _get_xform_yaw(pad_xf)
			_cur_pitch = clampf(pad_eul.x, -0.35, 0.35)
			_cur_roll = clampf(pad_eul.z, -0.40, 0.40)
			_set_rotors_folded(false)
			_rotor_unfold_scale = 1.0
			_apply_rotor_scale(1.0)
			global_position = pad_xf.origin
			_apply_airborne_pose()
		"asw_patrol":
			_patrol_cycle_timer = 0.0
		"dipping_sonar":
			_sonar_phase = 0
			_sonar_cable_len = 0.0
			_sonar_ping_emitted = false
		"torpedo_drop":
			_torp_released = false
		"landing":
			_landing_phase = 0
			var pad_pos := _get_ship_local_world_xform(_helideck_pad_local).origin
			_landing_height_offset = maxf(global_position.y - pad_pos.y, 8.0)
	status_changed.emit(_state, get_status_label())


func _tick_hangar_stowed(dt: float) -> void:
	if not _rotors_folded:
		_set_rotors_folded(true)
	_snap_to_ship_local(_hangar_stow_local)
	_rotor_rpm = move_toward(_rotor_rpm, 0.0, dt * 0.65)
	_vel = Vector3.ZERO


func _tick_taxi_out(dt: float) -> void:
	_taxi_t += dt
	_vel = Vector3.ZERO
	if _taxi_phase == 0:
		if not _rotors_folded:
			_set_rotors_folded(true)
		_rotor_rpm = 0.0
		_snap_to_ship_local(_hangar_stow_local)
		if _taxi_t >= TAXI_DOOR_WAIT_SEC:
			_taxi_phase = 1
			_taxi_t = 0.0
	elif _taxi_phase == 1:
		# Keep coaxial blades neatly folded aft while rolling through the 9m hangar doorway!
		if not _rotors_folded:
			_set_rotors_folded(true)
		_rotor_rpm = 0.0
		var u := clampf(_taxi_t / TAXI_ROLL_DUR_SEC, 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		var loc := _hangar_stow_local.lerp(_helideck_pad_local, s)
		_snap_to_ship_local(loc)
		if u >= 1.0:
			_taxi_phase = 2
			_taxi_t = 0.0
			_set_rotors_folded(false)
			_rotor_unfold_scale = 0.42
			_apply_rotor_scale(_rotor_unfold_scale)
	else:
		# Safely on open H helideck pad: smoothly unfold 15.9m coaxial blades then spool up to liftoff!
		_snap_to_ship_local(_helideck_pad_local)
		if _rotor_unfold_scale < 0.999:
			_rotor_unfold_scale = move_toward(_rotor_unfold_scale, 1.0, dt * 1.15)
			_apply_rotor_scale(_rotor_unfold_scale)
		if _taxi_t >= 0.45:
			_rotor_rpm = move_toward(_rotor_rpm, 1.0, dt * (1.0 / maxf(SPOOL_DUR_SEC - 0.45, 0.6)))
		if _rotor_unfold_scale >= 0.999 and _rotor_rpm >= 0.99 and _taxi_t >= SPOOL_DUR_SEC:
			_set_state("takeoff")


func _tick_takeoff(dt: float) -> void:
	_rotor_rpm = 1.0
	var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
	var ship_vel := _estimate_ship_world_vel()
	global_position += Vector3(ship_vel.x, 0.0, ship_vel.z) * dt
	_takeoff_height_offset = move_toward(_takeoff_height_offset, TAKEOFF_CLIMB_M, 6.0 * dt)
	var target_pos := pad_xf.origin + Vector3(0.0, _takeoff_height_offset, 0.0)
	global_position = global_position.lerp(target_pos, clampf(dt * 8.0, 0.0, 1.0))

	if _takeoff_height_offset > 6.5:
		_set_ship_hangar_door(false)

	_cur_yaw = lerp_angle(_cur_yaw, _get_xform_yaw(pad_xf), clampf(dt * 2.6, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, -0.05, clampf(dt * 3.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
	_apply_airborne_pose()

	if _takeoff_height_offset >= TAKEOFF_CLIMB_M - 0.15:
		_init_patrol_angle_from_current_pos()
		_set_state("asw_patrol")
		heli_announcement.emit("[Ka-27PL] Đã cất cánh khỏi sàn đáp HQ-179 — bay cơ động tuần tra săn ngầm!")


func _tick_asw_patrol(dt: float) -> void:
	_rotor_rpm = 1.0
	_patrol_cycle_timer += dt

	if _has_explicit_asw_target and not _asw_sortie_engaged:
		# Fly directly to ASW search point and initiate dipping sonar hover
		var cur_xz := Vector2(global_position.x, global_position.z)
		var to_xz := _asw_target_xz - cur_xz
		var hdist := to_xz.length()
		var target_y := DIPPING_HOVER_Y if hdist < 85.0 else lerpf(DIPPING_HOVER_Y, PATROL_ALTITUDE_M, clampf((hdist - 85.0) / 140.0, 0.0, 1.0))
		var goal := Vector3(_asw_target_xz.x, target_y, _asw_target_xz.y)
		var diff := goal - global_position
		var dist := diff.length()
		var spd := clampf(dist * 0.62, 4.0, CRUISE_SPEED_MPS)
		if hdist < 38.0:
			spd = clampf(dist * 0.72, 2.2, 16.0)
		var desired_vel := (diff / maxf(dist, 0.001)) * spd
		_vel = _vel.lerp(desired_vel, clampf(dt * 3.2, 0.0, 1.0))
		global_position += _vel * dt

		if hdist > 6.0:
			var target_yaw := atan2(-to_xz.x, -to_xz.y)
			var yaw_err := angle_difference(_cur_yaw, target_yaw)
			_cur_yaw = lerp_angle(_cur_yaw, target_yaw, clampf(dt * 3.2, 0.0, 1.0))
			_cur_roll = lerpf(_cur_roll, clampf(yaw_err * 0.60, -0.28, 0.28), clampf(dt * 3.0, 0.0, 1.0))
		else:
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
		var fwd_ratio := clampf(Vector2(_vel.x, _vel.z).length() / CRUISE_SPEED_MPS, 0.0, 1.0)
		_cur_pitch = lerpf(_cur_pitch, 0.07 if hdist < 32.0 else -0.13 * fwd_ratio, clampf(dt * 2.8, 0.0, 1.0))
		_apply_airborne_pose()

		if hdist < 5.5 and absf(global_position.y - DIPPING_HOVER_Y) < 2.4:
			_set_state("dipping_sonar")
			heli_announcement.emit("[Ka-27PL] Treo ổn định ở độ cao 18m tại %s — bắt đầu thả Sonar nhúng VGS-3 xuống biển!" % _asw_target_label)
		return

	# Protective ASW orbit around Flagship HQ-179
	var ship_xz := _get_ship_xz()
	_patrol_angle = wrapf(_patrol_angle - 0.140 * dt, -PI, PI)
	var orbit_target := Vector3(
		ship_xz.x + cos(_patrol_angle) * PATROL_RADIUS_M,
		PATROL_ALTITUDE_M + sin(_anim_t * 0.55) * 1.4,
		ship_xz.y + sin(_patrol_angle) * PATROL_RADIUS_M
	)
	var to_t := orbit_target - global_position
	var d := to_t.length()
	var spd := clampf(d * 1.30, 24.0, CRUISE_SPEED_MPS + 4.0)
	_vel = _vel.lerp((to_t / maxf(d, 0.01)) * spd, clampf(dt * 2.4, 0.0, 1.0))
	global_position += _vel * dt

	var hvel := Vector2(_vel.x, _vel.z)
	if hvel.length() > 1.5:
		var tyaw := atan2(-hvel.x, -hvel.y)
		var yerr := angle_difference(_cur_yaw, tyaw)
		_cur_yaw = lerp_angle(_cur_yaw, tyaw, clampf(dt * 2.8, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(yerr * 0.80 + 0.16, -0.32, 0.34), clampf(dt * 2.5, 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, -0.11, clampf(dt * 2.5, 0.0, 1.0))
	_apply_airborne_pose()

	if _patrol_cycle_timer >= 36.0:
		_patrol_cycle_timer = 0.0
		heli_announcement.emit("[Ka-27PL] Báo cáo tuần tra ASW: Độ cao %.0fm quanh kỳ hạm HQ-179, khu vực biển an toàn!" % global_position.y)


func _tick_dipping_sonar(dt: float) -> void:
	_rotor_rpm = 1.0
	var wave_y := _sample_wave_y(_asw_target_xz.x, _asw_target_xz.y)
	var hover_y := maxf(DIPPING_HOVER_Y, wave_y + 16.5)
	var hover_pos := Vector3(
		_asw_target_xz.x + sin(_anim_t * 0.85) * 0.32,
		hover_y + sin(_anim_t * 1.35) * 0.24,
		_asw_target_xz.y + cos(_anim_t * 0.72) * 0.32
	)
	global_position = global_position.lerp(hover_pos, clampf(dt * 4.5, 0.0, 1.0))
	_vel = Vector3.ZERO
	_cur_pitch = lerpf(_cur_pitch, 0.015, clampf(dt * 3.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
	_apply_airborne_pose()

	var sonar_anchor_y := global_position.y + _dipping_sonar_origin.y
	var max_cable := maxf(sonar_anchor_y - (wave_y - 4.0), 14.0)

	if _sonar_phase == 0:
		_sonar_cable_len = move_toward(_sonar_cable_len, max_cable, 6.2 * dt)
		if _sonar_cable_len >= max_cable - 0.12:
			_sonar_phase = 1
			_state_timer = 0.0
			if not _sonar_ping_emitted:
				_sonar_ping_emitted = true
				if _audio_mgr != null and _audio_mgr.has_method("play_sonar_ping"):
					_audio_mgr.call("play_sonar_ping")
				heli_announcement.emit("[Ka-27PL · SONAR VGS-3] Phát xung thủy âm chủ động tại %s — khóa chặt tín hiệu mục tiêu ngầm! Chuẩn bị công kích ngư lôi!" % _asw_target_label)
	elif _sonar_phase == 1:
		_sonar_cable_len = max_cable + sin(_anim_t * 2.4) * 0.18
		if _state_timer >= 2.8:
			_sonar_phase = 2
			_state_timer = 0.0
	else:
		_sonar_cable_len = move_toward(_sonar_cable_len, 0.0, 7.5 * dt)
		if _sonar_cable_len <= 0.08:
			_sonar_cable_len = 0.0
			_set_state("torpedo_drop")


func _tick_torpedo_drop(dt: float) -> void:
	_rotor_rpm = 1.0
	var fwd2 := Vector2(-sin(_cur_yaw), -cos(_cur_yaw))
	var pass_goal := Vector3(
		_asw_target_xz.x + fwd2.x * 45.0,
		TORPEDO_DROP_ALT_Y,
		_asw_target_xz.y + fwd2.y * 45.0
	)
	var diff := pass_goal - global_position
	var dist := diff.length()
	var desired_vel := (diff / maxf(dist, 0.01)) * 18.0
	_vel = _vel.lerp(desired_vel, clampf(dt * 3.0, 0.0, 1.0))
	global_position += _vel * dt
	_cur_pitch = lerpf(_cur_pitch, -0.06, clampf(dt * 3.0, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 3.5, 0.0, 1.0))
	_apply_airborne_pose()

	if not _torp_released and _state_timer >= 0.75:
		_torp_released = true
		_torp_active = true
		_torp_age = 0.0
		_torp_pos = to_global(_torpedo_bay_origin)
		_torp_vel = Vector3(fwd2.x * 16.0, -3.5, fwd2.y * 16.0)
		if _audio_mgr != null and _audio_mgr.has_method("play_torpedo_launch"):
			_audio_mgr.call("play_torpedo_launch")
		heli_announcement.emit("[Ka-27PL] Phóng ngư lôi săn ngầm AT-1M từ khoang bụng xuống %s!" % _asw_target_label)

	if _torp_released and _state_timer >= 3.2:
		_asw_sortie_engaged = true
		_has_explicit_asw_target = false
		_init_patrol_angle_from_current_pos()
		_set_state("asw_patrol")
		heli_announcement.emit("[Ka-27PL] Đã hoàn tất công kích săn ngầm — chuyển sang vòng tuần tra bảo vệ quanh HQ-179!")


func _tick_dropped_torpedo(dt: float) -> void:
	if not _torp_active:
		return
	_torp_age += dt
	_torp_vel.y -= 9.81 * dt
	_torp_pos += _torp_vel * dt
	var wy := _sample_wave_y(_torp_pos.x, _torp_pos.z)
	if _torp_pos.y <= wy or _torp_age >= 5.5:
		_torp_active = false
		var hit_pos := Vector3(_torp_pos.x, wy, _torp_pos.z)
		_spawn_water_plume(hit_pos, 0.85)
		if _audio_mgr != null and _audio_mgr.has_method("play_missile_explosion"):
			_audio_mgr.call("play_missile_explosion")
		asw_contact_engaged.emit(hit_pos)


func _tick_landing(dt: float) -> void:
	var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
	var pad_pos := pad_xf.origin
	var pad_yaw := _get_xform_yaw(pad_xf)
	var ship_vel := _estimate_ship_world_vel()

	if _landing_phase == 0:
		# Phase 0: Approach above moving HQ-179 stern helideck
		_rotor_rpm = 1.0
		var hover_goal := pad_pos + Vector3(0.0, 14.0, 0.0)
		var cur_xz := Vector2(global_position.x, global_position.z)
		var goal_xz := Vector2(hover_goal.x, hover_goal.z)
		var to_xz := goal_xz - cur_xz
		var hdist := to_xz.length()
		var cruise_y := lerpf(hover_goal.y, 48.0, clampf((hdist - 36.0) / 145.0, 0.0, 1.0))
		var nav_goal := Vector3(hover_goal.x, cruise_y, hover_goal.z)
		var diff := nav_goal - global_position
		var dist := diff.length()
		var approach_spd := clampf(dist * 1.15, 0.0, CRUISE_SPEED_MPS + 8.0)
		var ff := Vector3(ship_vel.x, 0.0, ship_vel.z) * clampf(1.0 - hdist / 150.0, 0.0, 1.0)
		_vel = _vel.lerp((diff / maxf(dist, 0.001)) * approach_spd + ff, clampf(dt * 4.5, 0.0, 1.0))
		global_position += _vel * dt
		if hdist < 14.0:
			global_position = global_position.lerp(hover_goal, clampf(dt * 3.8, 0.0, 1.0))

		if hdist > 20.0:
			var tyaw := atan2(-to_xz.x, -to_xz.y)
			var yerr := angle_difference(_cur_yaw, tyaw)
			_cur_yaw = lerp_angle(_cur_yaw, tyaw, clampf(dt * 3.0, 0.0, 1.0))
			_cur_roll = lerpf(_cur_roll, clampf(yerr * 0.55, -0.25, 0.25), clampf(dt * 3.0, 0.0, 1.0))
			_cur_pitch = lerpf(_cur_pitch, -0.10, clampf(dt * 2.5, 0.0, 1.0))
		else:
			_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * 3.6, 0.0, 1.0))
			_cur_roll = lerpf(_cur_roll, 0.0, clampf(dt * 4.0, 0.0, 1.0))
			_cur_pitch = lerpf(_cur_pitch, 0.04, clampf(dt * 3.5, 0.0, 1.0))
		_apply_airborne_pose()

		if hdist < 4.2 and absf(global_position.y - hover_goal.y) < 2.6:
			_landing_phase = 1
			_landing_height_offset = maxf(global_position.y - pad_pos.y, 4.0)
			_set_ship_hangar_door(true)
	elif _landing_phase == 1:
		# Phase 1: Vertical descent onto moving & rolling stern helideck H pad (blends toward live hull pitch/roll!)
		_rotor_rpm = 1.0
		global_position += Vector3(ship_vel.x, 0.0, ship_vel.z) * dt
		var desc_rate := 3.4 if _landing_height_offset > 3.0 else 1.85
		_landing_height_offset = move_toward(_landing_height_offset, 0.0, desc_rate * dt)
		var target_pos := pad_pos + Vector3(0.0, _landing_height_offset, 0.0)
		global_position = global_position.lerp(target_pos, clampf(dt * 8.5, 0.0, 1.0))
		var deck_match := clampf(1.0 - _landing_height_offset / 3.5, 0.0, 1.0)
		var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
		_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * 4.5, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, clampf(pad_eul.x, -0.35, 0.35) * deck_match, clampf(dt * 6.0, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(pad_eul.z, -0.40, 0.40) * deck_match, clampf(dt * 6.0, 0.0, 1.0))
		_apply_airborne_pose()
		if _landing_height_offset <= 0.06:
			_landing_phase = 2
			_taxi_t = 0.0
			_taxi_in_start_local = _helideck_pad_local
			_taxi_in_delay = 0.95
			_taxi_in_dur = TAXI_ROLL_DUR_SEC
			_snap_to_ship_local(_helideck_pad_local)
			status_changed.emit(_state, get_status_label())
	else:
		# Phase 2: Spool down & fold coaxial blades on open H pad, then roll smoothly into enclosed aft hangar!
		_vel = Vector3.ZERO
		_taxi_t += dt
		_rotor_rpm = move_toward(_rotor_rpm, 0.0, dt * 1.15)
		if not _rotors_folded and _rotor_rpm <= 0.14 and _taxi_t >= _taxi_in_delay * 0.55:
			_set_rotors_folded(true)
		var u := clampf((_taxi_t - _taxi_in_delay) / maxf(_taxi_in_dur, 0.25), 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		var loc := _taxi_in_start_local.lerp(_hangar_stow_local, s)
		if loc.z < 52.0 and not _rotors_folded:
			_set_rotors_folded(true)
		_snap_to_ship_local(loc)
		if u >= 1.0 and _rotor_rpm <= 0.02:
			_rotor_rpm = 0.0
			_set_rotors_folded(true)
			_snap_to_ship_local(_hangar_stow_local)
			_set_ship_hangar_door(false)
			_set_state("hangar_stowed")
			heli_announcement.emit("[Ka-27PL] Trực thăng săn ngầm Ka-27PL đã hạ cánh và cất gọn an toàn vào hầm đuôi HQ-179!")


# ==============================================================================
# COAXIAL ROTORS, NAVIGATION LAMPS, DIPPING SONAR FX & SPATIAL AUDIO
# ==============================================================================
func _update_coaxial_rotors_lights_and_audio(dt: float) -> void:
	var spin := lerpf(0.0, 24.5, _rotor_rpm) * dt
	if not _rotors_folded and _rotor_rpm > 0.005:
		# Coaxial contra-rotating 3-blade Kamov rotor system: STRICTLY OPPOSITE DIRECTIONS!
		if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
			_rotor_upper_pivot.rotation.y = wrapf(_rotor_upper_pivot.rotation.y + spin, -PI, PI)
		if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
			_rotor_lower_pivot.rotation.y = wrapf(_rotor_lower_pivot.rotation.y - spin, -PI, PI)

	if _rotor_blur_disc != null and is_instance_valid(_rotor_blur_disc):
		var show_blur := (_rotor_rpm >= 0.45)
		_rotor_blur_disc.visible = show_blur
		if show_blur and _rotor_blur_mat != null:
			var blur_alpha := clampf((_rotor_rpm - 0.45) * 0.42, 0.0, 0.24)
			_rotor_blur_mat.albedo_color = Color(0.14, 0.17, 0.20, blur_alpha)

	var active_lights := (_state != "hangar_stowed")
	if _nav_lamps_root != null and is_instance_valid(_nav_lamps_root):
		_nav_lamps_root.visible = active_lights
	if _strobe_mat != null:
		var cyc := fposmod(_anim_t, 1.10)
		var flash := 1.0 if (active_lights and (cyc < 0.08 or (cyc > 0.14 and cyc < 0.22))) else 0.0
		_strobe_mat.emission_energy_multiplier = 0.2 + flash * 6.5

	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d) and not _is_headless:
		var cam := get_viewport().get_camera_3d()
		var underwater := (cam != null and cam.global_position.y < -1.2)
		var in_interior := (_interior_mgr != null and _interior_mgr.has_method("is_in_interior") and bool(_interior_mgr.call("is_in_interior")))
		if underwater or in_interior or _rotor_rpm < 0.04:
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, -68.0, clampf(dt * 6.0, 0.0, 1.0))
		else:
			var target_db := clampf(-24.0 + _rotor_rpm * 15.0, -45.0, -8.0)
			_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, target_db, clampf(dt * 4.5, 0.0, 1.0))
			_rotor_audio_3d.pitch_scale = clampf(0.56 + _rotor_rpm * 0.66, 0.50, 1.30)


func _clear_asw_fx_immediate() -> void:
	_sonar_cable_len = 0.0
	_sonar_phase = 0
	_sonar_ping_emitted = false
	_torp_active = false
	_torp_released = false
	if _asw_fx_mesh != null:
		_asw_fx_mesh.clear_surfaces()
	if _asw_fx_mi != null and is_instance_valid(_asw_fx_mi):
		_asw_fx_mi.visible = false


func _rebuild_asw_fx_mesh() -> void:
	if _asw_fx_mesh == null or _asw_fx_mi == null:
		return
	var need_sonar := (_state == "dipping_sonar" and _sonar_cable_len > 0.12)
	var need_torp := _torp_active
	if not need_sonar and not need_torp:
		if _asw_fx_mi.visible:
			_asw_fx_mesh.clear_surfaces()
			_asw_fx_mi.visible = false
		return

	_asw_fx_mesh.clear_surfaces()
	_asw_fx_mi.global_position = global_position
	_asw_fx_mi.global_basis = Basis.IDENTITY
	_asw_fx_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _asw_fx_mat)

	if need_sonar:
		var top_p := to_global(_dipping_sonar_origin) - global_position
		var bot_p := top_p + Vector3(0.0, -_sonar_cable_len, 0.0)
		var c_cable := Color(0.14, 0.18, 0.22, 0.95)
		var c_dome := Color(0.92, 0.62, 0.14, 0.96)
		_imm_add_ribbon_seg(_asw_fx_mesh, top_p, bot_p, 0.045, c_cable)
		_imm_add_box(_asw_fx_mesh, bot_p, Vector3(0.36, 0.72, 0.36), c_dome)
		if _sonar_phase == 1:
			# Expanding cyan sonar ping ring on water surface
			var wy := _sample_wave_y(global_position.x, global_position.z) - global_position.y + 0.18
			var ping_u := fposmod(_anim_t * 0.9, 1.0)
			var r0 := 1.2 + ping_u * 14.0
			var r1 := r0 + 0.55
			var ring_col := Color(0.26, 0.94, 1.0, (1.0 - ping_u) * 0.72)
			_imm_add_ring_xz(_asw_fx_mesh, Vector3(top_p.x, wy, top_p.z), r0, r1, ring_col)

	if need_torp:
		var tp := _torp_pos - global_position
		var c_body := Color(0.18, 0.26, 0.32, 1.0)
		var c_nose := Color(0.94, 0.36, 0.12, 1.0)
		_imm_add_box(_asw_fx_mesh, tp, Vector3(0.34, 0.34, 2.2), c_body)
		_imm_add_box(_asw_fx_mesh, tp + Vector3(0.0, -0.35, 0.0), Vector3(0.28, 0.32, 0.45), c_nose)

	_asw_fx_mesh.surface_end()
	_asw_fx_mi.visible = true


static func _imm_add_ribbon_seg(im: ImmediateMesh, a: Vector3, b: Vector3, hw: float, col: Color) -> void:
	for pass_i in range(2):
		var side := Vector3(hw, 0.0, 0.0) if pass_i == 0 else Vector3(0.0, 0.0, hw)
		im.surface_set_color(col); im.surface_add_vertex(a - side)
		im.surface_set_color(col); im.surface_add_vertex(a + side)
		im.surface_set_color(col); im.surface_add_vertex(b + side)
		im.surface_set_color(col); im.surface_add_vertex(a - side)
		im.surface_set_color(col); im.surface_add_vertex(b + side)
		im.surface_set_color(col); im.surface_add_vertex(b - side)


static func _imm_add_box(im: ImmediateMesh, c: Vector3, s: Vector3, col: Color) -> void:
	var hx := s.x * 0.5; var hy := s.y * 0.5; var hz := s.z * 0.5
	var p0 := c + Vector3(-hx, -hy,  hz); var p1 := c + Vector3(-hx,  hy,  hz)
	var p2 := c + Vector3( hx,  hy,  hz); var p3 := c + Vector3( hx, -hy,  hz)
	var p4 := c + Vector3(-hx, -hy, -hz); var p5 := c + Vector3(-hx,  hy, -hz)
	var p6 := c + Vector3( hx,  hy, -hz); var p7 := c + Vector3( hx, -hy, -hz)
	_imm_quad(im, p0, p1, p2, p3, col)
	_imm_quad(im, p7, p6, p5, p4, col)
	_imm_quad(im, p3, p2, p6, p7, col)
	_imm_quad(im, p4, p5, p1, p0, col)
	_imm_quad(im, p1, p5, p6, p2, col)
	_imm_quad(im, p4, p0, p3, p7, col)


static func _imm_quad(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	im.surface_set_color(col); im.surface_add_vertex(a)
	im.surface_set_color(col); im.surface_add_vertex(b)
	im.surface_set_color(col); im.surface_add_vertex(c)
	im.surface_set_color(col); im.surface_add_vertex(a)
	im.surface_set_color(col); im.surface_add_vertex(c)
	im.surface_set_color(col); im.surface_add_vertex(d)


static func _imm_add_ring_xz(im: ImmediateMesh, center: Vector3, r0: float, r1: float, col: Color) -> void:
	const SEGS: int = 16
	for i in range(SEGS):
		var a0 := (float(i) / float(SEGS)) * TAU
		var a1 := (float(i + 1) / float(SEGS)) * TAU
		var p0 := center + Vector3(cos(a0) * r0, 0.0, sin(a0) * r0)
		var p1 := center + Vector3(cos(a0) * r1, 0.0, sin(a0) * r1)
		var p2 := center + Vector3(cos(a1) * r1, 0.0, sin(a1) * r1)
		var p3 := center + Vector3(cos(a1) * r0, 0.0, sin(a1) * r0)
		_imm_quad(im, p0, p1, p2, p3, col)


# ==============================================================================
# HELPERS & VISUAL / AUDIO SETUP
# ==============================================================================
func _build_visuals() -> void:
	var builder_script: Resource = null
	if ResourceLoader.exists(BUILDER_SCRIPT_PATH):
		builder_script = load(BUILDER_SCRIPT_PATH)

	if builder_script != null and builder_script.has_method("build_ka27pl"):
		var built_v: Variant = builder_script.call("build_ka27pl", self)
		if built_v is Dictionary:
			var refs := built_v as Dictionary
			_visual_root = refs.get("visual_root") as Node3D
			_rotor_upper_pivot = refs.get("rotor_upper_pivot") as Node3D
			_rotor_lower_pivot = refs.get("rotor_lower_pivot") as Node3D
			_rotor_upper_mi = refs.get("rotor_upper_mi") as MeshInstance3D
			_rotor_lower_mi = refs.get("rotor_lower_mi") as MeshInstance3D
			_rotor_upper_spread_mesh = refs.get("rotor_upper_spread_mesh") as ArrayMesh
			_rotor_lower_spread_mesh = refs.get("rotor_lower_spread_mesh") as ArrayMesh
			_rotor_upper_folded_mesh = refs.get("rotor_upper_folded_mesh") as ArrayMesh
			_rotor_lower_folded_mesh = refs.get("rotor_lower_folded_mesh") as ArrayMesh
			_rotor_blur_disc = refs.get("rotor_blur_disc") as MeshInstance3D
			_rotor_blur_mat = refs.get("rotor_blur_mat") as StandardMaterial3D
			_nav_lamps_root = refs.get("nav_lamps_root") as Node3D
			_strobe_mat = refs.get("strobe_mat") as StandardMaterial3D
			var dip_v: Variant = refs.get("dipping_sonar_origin")
			if dip_v is Vector3:
				_dipping_sonar_origin = dip_v as Vector3
			var torp_v: Variant = refs.get("torpedo_bay_origin")
			if torp_v is Vector3:
				_torpedo_bay_origin = torp_v as Vector3
			_set_rotors_folded(true)
			_sync_parked_visuals()
			return

	# Clean lightweight procedural Kamov Ka-27PL fallback if builder is not yet present
	_visual_root = Node3D.new()
	_visual_root.name = "Ka27PLFallbackRoot"
	add_child(_visual_root)
	var m_grey := WorldBuilderUtils.get_mat("navy_steel")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.85, 0.0), Vector3(2.4, 2.0, 6.2), m_grey, false, false)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 2.0, 4.6), Vector3(0.95, 0.95, 4.2), m_grey, false, false)
	WorldBuilderUtils.add_box(_visual_root, Vector3(-1.35, 2.4, 6.4), Vector3(0.14, 1.8, 1.2), m_grey, false, false)
	WorldBuilderUtils.add_box(_visual_root, Vector3( 1.35, 2.4, 6.4), Vector3(0.14, 1.8, 1.2), m_grey, false, false)

	_rotor_upper_pivot = Node3D.new()
	_rotor_upper_pivot.name = "RotorUpperPivot"
	_rotor_upper_pivot.position = Vector3(0.0, 3.95, -0.4)
	_visual_root.add_child(_rotor_upper_pivot)
	_rotor_lower_pivot = Node3D.new()
	_rotor_lower_pivot.name = "RotorLowerPivot"
	_rotor_lower_pivot.position = Vector3(0.0, 3.15, -0.4)
	_visual_root.add_child(_rotor_lower_pivot)
	for piv: Node3D in [_rotor_upper_pivot, _rotor_lower_pivot]:
		for bi in range(3):
			var ang := float(bi) * TAU / 3.0
			var b := Node3D.new()
			b.rotation.y = ang
			piv.add_child(b)
			WorldBuilderUtils.add_box(b, Vector3(0.0, 0.0, -3.8), Vector3(0.32, 0.05, 7.4), m_dark, false, false)
	_sync_parked_visuals()


func _sync_parked_visuals() -> void:
	if _rotor_blur_disc != null and is_instance_valid(_rotor_blur_disc):
		_rotor_blur_disc.visible = false
	if _nav_lamps_root != null and is_instance_valid(_nav_lamps_root):
		_nav_lamps_root.visible = false


func _build_asw_fx_mesh() -> void:
	_asw_fx_mat = StandardMaterial3D.new()
	_asw_fx_mat.vertex_color_use_as_albedo = true
	_asw_fx_mat.albedo_color = Color.WHITE
	_asw_fx_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_asw_fx_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_asw_fx_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_asw_fx_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_asw_fx_mat.render_priority = 2

	_asw_fx_mesh = ImmediateMesh.new()
	_asw_fx_mi = MeshInstance3D.new()
	_asw_fx_mi.name = "Ka27PL_ASW_FX"
	_asw_fx_mi.mesh = _asw_fx_mesh
	_asw_fx_mi.material_override = _asw_fx_mat
	_asw_fx_mi.top_level = true
	_asw_fx_mi.extra_cull_margin = 90.0
	_asw_fx_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_asw_fx_mi.visible = false
	add_child(_asw_fx_mi)


func _setup_rotor_audio() -> void:
	var stream_to_use: AudioStreamWAV = null
	if _audio_mgr != null:
		var wav_v: Variant = _audio_mgr.get("_wav_heli_rotor")
		if wav_v is AudioStreamWAV:
			stream_to_use = wav_v as AudioStreamWAV
	if stream_to_use == null:
		_local_rotor_wav = _gen_coaxial_rotor_loop(1.0)
		stream_to_use = _local_rotor_wav

	_rotor_audio_3d = AudioStreamPlayer3D.new()
	_rotor_audio_3d.name = "Ka27PLRotorAudio3D"
	_rotor_audio_3d.stream = stream_to_use
	_rotor_audio_3d.unit_size = 20.0
	_rotor_audio_3d.max_distance = 340.0
	_rotor_audio_3d.volume_db = -68.0
	add_child(_rotor_audio_3d)
	if not _is_headless:
		_rotor_audio_3d.play()


func _gen_coaxial_rotor_loop(duration: float) -> AudioStreamWAV:
	var n := int(duration * float(SAMPLE_RATE))
	var buf := PackedByteArray()
	buf.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 270179
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(SAMPLE_RATE)
		var blade_env := pow(0.5 + 0.5 * sin(TAU * 15.0 * t), 2.2)
		var w := rng.randf_range(-1.0, 1.0)
		lp += (w - lp) * (0.048 + blade_env * 0.14)
		var thump := sin(TAU * 56.0 * t) * blade_env * 0.42 + lp * (0.34 + blade_env * 0.56)
		var sample := clampi(int(roundf(clampf(thump * 0.72, -0.9, 0.9) * 32767.0)), -32767, 32767)
		buf[i * 2] = sample & 0xFF
		buf[i * 2 + 1] = (sample >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav


func _set_ship_hangar_door(open_door: bool) -> void:
	if _ship_ref != null and is_instance_valid(_ship_ref) and _ship_ref.has_method("set_hangar_door_open"):
		_ship_ref.call("set_hangar_door_open", open_door)


func _set_rotors_folded(folded: bool) -> void:
	_rotors_folded = folded
	if folded:
		_rotor_unfold_scale = 1.0
		if _rotor_upper_mi != null and is_instance_valid(_rotor_upper_mi) and _rotor_upper_folded_mesh != null:
			_rotor_upper_mi.mesh = _rotor_upper_folded_mesh
		if _rotor_lower_mi != null and is_instance_valid(_rotor_lower_mi) and _rotor_lower_folded_mesh != null:
			_rotor_lower_mi.mesh = _rotor_lower_folded_mesh
		if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
			_rotor_upper_pivot.rotation.y = 0.0
			_rotor_upper_pivot.scale = Vector3.ONE if _rotor_upper_folded_mesh != null else Vector3(0.32, 1.0, 0.32)
		if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
			_rotor_lower_pivot.rotation.y = 0.0
			_rotor_lower_pivot.scale = Vector3.ONE if _rotor_lower_folded_mesh != null else Vector3(0.32, 1.0, 0.32)
		if _rotor_blur_disc != null and is_instance_valid(_rotor_blur_disc):
			_rotor_blur_disc.visible = false
	else:
		if _rotor_upper_mi != null and is_instance_valid(_rotor_upper_mi) and _rotor_upper_spread_mesh != null:
			_rotor_upper_mi.mesh = _rotor_upper_spread_mesh
		if _rotor_lower_mi != null and is_instance_valid(_rotor_lower_mi) and _rotor_lower_spread_mesh != null:
			_rotor_lower_mi.mesh = _rotor_lower_spread_mesh
		if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
			_rotor_upper_pivot.scale = Vector3(_rotor_unfold_scale, 1.0, _rotor_unfold_scale)
		if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
			_rotor_lower_pivot.rotation.y = wrapf((_rotor_upper_pivot.rotation.y if _rotor_upper_pivot != null else 0.0) + PI / 3.0, -PI, PI)
			_rotor_lower_pivot.scale = Vector3(_rotor_unfold_scale, 1.0, _rotor_unfold_scale)


func _apply_rotor_scale(s: float) -> void:
	var sv := Vector3(s, 1.0, s)
	if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
		_rotor_upper_pivot.scale = sv
	if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
		_rotor_lower_pivot.scale = sv


func _get_ship_local_world_xform(local_pt: Vector3) -> Transform3D:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		var ship_xf: Transform3D = _ship_ref.call("get_hull_world_transform") as Transform3D if _ship_ref.has_method("get_hull_world_transform") else _ship_ref.global_transform
		return ship_xf * Transform3D(Basis.IDENTITY, local_pt)
	return Transform3D(Basis(Vector3.UP, PI), Vector3(392.0, local_pt.y, 62.0 - local_pt.z))


func _get_xform_yaw(xf: Transform3D) -> float:
	var fwd := -xf.basis.z
	return atan2(-fwd.x, -fwd.z)


func _get_ship_xz() -> Vector2:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		return Vector2(_ship_ref.global_position.x, _ship_ref.global_position.z)
	return Vector2(392.0, 62.0)


func _get_ship_yaw() -> float:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		return _get_xform_yaw(_ship_ref.global_transform)
	return PI


func _snap_to_ship_local(local_pt: Vector3) -> void:
	_taxi_cur_local = local_pt
	var xf := _get_ship_local_world_xform(local_pt)
	global_transform = xf
	_cur_yaw = _get_xform_yaw(xf)
	_cur_pitch = 0.0
	_cur_roll = 0.0
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.rotation = Vector3.ZERO


func _apply_airborne_pose() -> void:
	rotation_order = EULER_ORDER_YXZ
	global_rotation = Vector3(_cur_pitch, _cur_yaw, _cur_roll)
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.rotation = Vector3.ZERO


func _estimate_ship_world_vel() -> Vector3:
	if _ship_ref != null and is_instance_valid(_ship_ref) and _ship_ref.has_method("get_world_velocity"):
		var v: Variant = _ship_ref.call("get_world_velocity")
		if v is Vector3:
			return v as Vector3
	return Vector3.ZERO


func _init_patrol_angle_from_current_pos() -> void:
	var ship_xz := _get_ship_xz()
	var rel := Vector2(global_position.x - ship_xz.x, global_position.z - ship_xz.y)
	if rel.length_squared() > 9.0:
		_patrol_angle = atan2(rel.y, rel.x)
	else:
		_patrol_angle = _cur_yaw


func _sample_wave_y(wx: float, wz: float) -> float:
	if _ocean_physics != null and _ocean_physics.has_method("sample_wave_height"):
		return float(_ocean_physics.call("sample_wave_height", wx, wz))
	return 0.0


func _spawn_water_plume(world_pos: Vector3, scale_v: float) -> void:
	if _missile_sim == null or not is_instance_valid(_missile_sim):
		var tree := get_tree()
		if tree != null:
			var sims := tree.get_nodes_in_group("missile_defense_simulator")
			if not sims.is_empty():
				_missile_sim = sims[0]
	if _missile_sim != null and is_instance_valid(_missile_sim) and _missile_sim.has_method("spawn_shore_or_water_impact"):
		_missile_sim.call("spawn_shore_or_water_impact", world_pos, false, scale_v)
