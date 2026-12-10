extends Node3D
class_name Ka27PLShipHeli

## Vietnam People's Navy Shipborne ASW Helicopter Kamov Ka-27PL aboard Flagship HQ-179 Dinh Tien Hoang
## Strict Metal iOS 30 FPS & Jetsam VRAM Guardrails:
## - Built with Ka27PLModelBuilder.build_ka27pl(self) (<= 8 DC, ignore_occlusion_culling = true,
##   extra_cull_margin = 4.0, cast_shadow = OFF, 0 outdoor dynamic lights)
## - Clean 8-stage state machine (+ ASW sub-states), 0 teleport, 0 door clipping, 0 deck sink:
##   1) "hangar_stowed" -> 2) "taxi_out_to_pad" -> 3) "deck_spotted_ready" <-> 4) "taxi_in_to_hangar"
##   5) "spool_up" -> 6) "takeoff" -> 7) "asw_patrol" / "dipping_sonar" / "torpedo_drop"
##   8) "landing_approach" -> "landing_descend" -> "deck_spotted_ready" (optional auto-stow)
## - Fixed 1:1 coaxial rotor hubs/spinner; smooth zero-alloc individual blade articulation
## - Locked to HQ179 _hull_root in BOTH _physics_process & _process when deck/hangar-bound (0 drift!)
## - Tracks real stern helideck pad velocity (omega x 57m + 14m wave heave) during takeoff & landing
## - Zero per-frame heap allocations in _process()/_physics_process(), full cleanup in _exit_tree() -> 0 leaks

signal status_changed(state: String, label: String)
signal heli_announcement(msg: String)
signal asw_contact_engaged(world_pos: Vector3)

const AIRCRAFT_ID: String = "ka27pl"
const CALLSIGN: String = "Ka-27PL 7543"
const STAND_ID_DECK: String = "BOONG HQ-179"
const ATC_UPDATE_INTERVAL_SEC: float = 0.50

const BUILDER_SCRIPT_PATH: String = "res://scenes/vehicles/ka27pl_model_builder.gd"
const DEFAULT_PAD_LOCAL := Vector3(0.0, 5.44, 57.0)
const DEFAULT_HANGAR_STOW_LOCAL := Vector3(0.0, 5.44, 40.5)
const DEFAULT_DIPPING_ORIGIN := Vector3(0.0, 0.72, 1.40)
const DEFAULT_TORP_BAY_ORIGIN := Vector3(0.0, 0.45, 0.25)

const PATROL_RADIUS_M: float = 285.0
const PATROL_ALTITUDE_M: float = 54.0
const TAKEOFF_CLIMB_M: float = 5.5
const HOVER_CHECK_HOLD_SEC: float = 1.8
const APPROACH_HOVER_ALT_M: float = 7.0
const APPROACH_BRAKE_DIST_M: float = 320.0
const DIPPING_HOVER_Y: float = 18.0
const TORPEDO_DROP_ALT_Y: float = 24.0
const PATROL_SPEED_MPS: float = 28.5         # 103 km/h coordinated patrol (28-30 m/s, <= 0.29 G)
const CRUISE_SPEED_MPS: float = 40.0         # 144 km/h ASW dash max
const APPROACH_SPEED_MPS: float = 34.0       # Smooth approach braking from 320m @ 1.8 m/s^2
const APPROACH_DECEL_MPS2: float = 1.80

const TAXI_DOOR_FALLBACK_SEC: float = 1.15
const TAXI_ROLL_OUT_DUR_SEC: float = 8.50    # ~1.94 m/s (7 km/h) realistic deck spotting
const TAXI_ROLL_IN_DUR_SEC: float = 8.50
const BLADE_UNFOLD_DUR_SEC: float = 4.50     # Hydraulic coaxial blade spread
const BLADE_FOLD_DUR_SEC: float = 4.50
const SPOOL_UP_DUR_SEC: float = 6.00         # 6.0s S-curve turbine spool-up
const SPOOL_DOWN_DUR_SEC: float = 6.50       # 6.5s S-curve coast-down
const HELIDECK_OCCUPIED_MIN_Z: float = 49.0
const STORM_TOUCHDOWN_LOCK_SEC: float = 14.0
const STORM_TOUCHDOWN_FAILSAFE_SEC: float = 20.0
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
var _atc_ref: Node = null
var _atc_registered: bool = false
var _atc_telem_accum: float = 0.0

var _state: String = "hangar_stowed"
var _state_timer: float = 0.0
var _anim_t: float = 0.0
var _idle_phys_accum: float = 0.0
var _idle_proc_accum: float = 0.0

# Spotting, Auto-Launch/Stow, Taxi & Articulated Blade Fold State
var _auto_launch_after_spot: bool = false
var _auto_stow_after_landing: bool = false
var _taxi_phase: int = 0
var _taxi_t: float = 0.0
var _taxi_cur_local: Vector3 = DEFAULT_HANGAR_STOW_LOCAL
var _taxi_start_local: Vector3 = DEFAULT_HANGAR_STOW_LOCAL
var _taxi_roll_dur: float = TAXI_ROLL_OUT_DUR_SEC
var _blade_fold_t: float = 0.0          # 0.0 = folded aft inside hangar, 1.0 = full 15.9m spread
var _applied_blade_fold_t: float = -1.0 # dirty guard -> 0 MultiMesh uploads when steady!

# Real Stern Helideck Velocity Tracking (captures ship surge + yaw swing omega x 57m + wave heave!)
var _prev_pad_pos: Vector3 = Vector3.ZERO
var _has_prev_pad_pos: bool = false
var _pad_vel: Vector3 = Vector3.ZERO

# Flight, Takeoff, Patrol, Dipping Sonar, Torpedo Drop & Landing State
var _landing_height_offset: float = APPROACH_HOVER_ALT_M
var _takeoff_height_offset: float = 0.0
var _takeoff_sub_phase: int = 0
var _takeoff_hover_t: float = 0.0
var _patrol_angle: float = 0.0
var _patrol_cycle_timer: float = 0.0
var _has_explicit_asw_target: bool = false
var _asw_target_xz: Vector2 = Vector2(760.0, 260.0)
var _asw_target_label: String = "Tọa độ tuần tra ngầm"
var _asw_sortie_engaged: bool = false

# Dipping Sonar & Lightweight ASW Torpedo Drop State (0 alloc!)
var _sonar_phase: int = 0               # 0=lowering, 1=pinging, 2=reeling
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
var _cur_yaw_rate: float = 0.0
var _cur_pitch: float = 0.0
var _cur_roll: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _accel: Vector3 = Vector3.ZERO

# Visual References (from Ka27PLModelBuilder, <= 8 DC, 0 dynamic lights!)
var _visual_root: Node3D = null
var _hull_collider_data: Dictionary = {}
var _rotor_upper_pivot: Node3D = null
var _rotor_lower_pivot: Node3D = null
var _rotor_upper_mmi: MultiMeshInstance3D = null
var _rotor_lower_mmi: MultiMeshInstance3D = null
var _rotor_upper_mm: MultiMesh = null
var _rotor_lower_mm: MultiMesh = null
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
var _living_ai: Node = null
var _crew_mount: VehicleCrewVisualMount = null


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
	_set_blade_fold_immediate(0.0)
	_snap_to_ship_local(_hangar_stow_local)
	_tick_atc_telemetry(ATC_UPDATE_INTERVAL_SEC)


func _exit_tree() -> void:
	_clear_atc_vip_flag()
	_atc_ref = null
	_atc_registered = false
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
	AircraftColliderUtils.clear_compound_ref(_hull_collider_data)
	_rotor_upper_pivot = null
	_rotor_lower_pivot = null
	_rotor_upper_mmi = null
	_rotor_lower_mmi = null
	_rotor_upper_mm = null
	_rotor_lower_mm = null
	_rotor_blur_disc = null
	_rotor_blur_mat = null
	_nav_lamps_root = null
	_strobe_mat = null
	_crew_mount = null
	_living_ai = null


func bind_living_ai(living_ai: Node) -> void:
	_living_ai = living_ai
	if _crew_mount != null and is_instance_valid(_crew_mount):
		_crew_mount.bind_living_ai(living_ai)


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
	_has_prev_pad_pos = false
	_pad_vel = Vector3.ZERO
	if _state == "hangar_stowed":
		_snap_to_ship_local(_hangar_stow_local)
	elif _state == "deck_spotted_ready" or _state == "spool_up":
		_snap_to_ship_local(_helideck_pad_local)
	elif _is_deck_bound_state():
		_snap_to_ship_local(_taxi_cur_local)


func setup(ship: Node3D, pad_local: Vector3 = DEFAULT_PAD_LOCAL, hangar_local: Vector3 = DEFAULT_HANGAR_STOW_LOCAL) -> void:
	_helideck_pad_local = pad_local
	_hangar_stow_local = hangar_local
	bind_to_ship(ship)


func command_spot_or_stow_deck() -> void:
	match _state:
		"hangar_stowed":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_set_state("taxi_out_to_pad")
			heli_announcement.emit("[Ka-27PL] Mở cửa hầm đuôi HQ-179 — đẩy trực thăng Ka-27PL ra sàn đáp chữ H!")
		"deck_spotted_ready":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_set_state("taxi_in_to_hangar")
			heli_announcement.emit("[Ka-27PL] Gấp cánh quạt & mở cửa hầm — kéo trực thăng Ka-27PL vào hầm bảo quản HQ-179!")
		"taxi_out_to_pad":
			heli_announcement.emit("[Ka-27PL] Đang đẩy trực thăng Ka-27PL ra sàn đáp chữ H...")
		"taxi_in_to_hangar":
			heli_announcement.emit("[Ka-27PL] Đang gấp cánh & kéo trực thăng Ka-27PL vào hầm bảo quản...")
		"spool_up":
			heli_announcement.emit("[Ka-27PL] Động cơ Ka-27PL đang khởi động trên sàn đáp chữ H.")
		"takeoff", "asw_patrol", "dipping_sonar", "torpedo_drop", "landing_approach", "landing_descend":
			heli_announcement.emit("[Ka-27PL] Trực thăng đang bay tác chiến — hãy lệnh Hạ Cánh về sàn đáp H trước khi kéo vào hầm!")


func command_launch_or_land_flight() -> void:
	match _state:
		"hangar_stowed":
			command_launch_asw(Vector2.INF)
		"taxi_out_to_pad":
			if _is_held_by_commander():
				_auto_launch_after_spot = false
				_clear_atc_vip_flag()
				heli_announcement.emit("[Ka-27PL] Đang ở trạng thái GIỮ CHỜ (HOLD) theo lệnh Thủ trưởng - giữ nguyên trên boong HQ-179!")
				return
			_resolve_asw_target(Vector2.INF)
			_auto_launch_after_spot = true
			_auto_stow_after_landing = false
			heli_announcement.emit("[Ka-27PL] Sẽ khởi động & cất cánh tuần tra ngay khi vào vị trí sàn đáp chữ H!")
		"deck_spotted_ready":
			command_launch_asw(Vector2.INF)
		"spool_up":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_set_state("deck_spotted_ready")
			heli_announcement.emit("[Ka-27PL] Hủy cất cánh — giảm vòng tua động cơ, giữ trực thăng Ka-27PL trên sàn đáp chữ H.")
		"takeoff":
			_auto_stow_after_landing = false
			_clear_asw_fx_immediate()
			var pad_pos := _get_ship_local_world_xform(_helideck_pad_local).origin
			var rel_y := global_position.y - pad_pos.y
			var hdist := Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length()
			if rel_y < 10.0 and hdist < 12.0:
				_set_state("landing_descend")
				heli_announcement.emit("[Ka-27PL] Hủy cất cánh ở độ cao thấp — hạ cánh êm trở lại sàn đáp chữ H HQ-179!")
			else:
				_set_state("landing_approach")
				heli_announcement.emit("[Ka-27PL] Lệnh hạ cánh! Ka-27PL quay về hạ cánh an toàn xuống sàn đáp chữ H HQ-179.")
		"asw_patrol", "dipping_sonar", "torpedo_drop":
			_auto_stow_after_landing = false
			_clear_asw_fx_immediate()
			_set_state("landing_approach")
			heli_announcement.emit("[Ka-27PL] Lệnh hạ cánh! Ka-27PL quay về hạ cánh an toàn xuống sàn đáp chữ H HQ-179.")
		"landing_approach", "landing_descend":
			_auto_stow_after_landing = false
			heli_announcement.emit("[Ka-27PL] Trực thăng Ka-27PL đang tiếp cận hạ cánh xuống sàn đáp chữ H HQ-179!")
		"taxi_in_to_hangar":
			command_launch_asw(Vector2.INF)


func command_launch_asw(target_xz: Vector2 = Vector2.INF) -> void:
	if _is_held_by_commander() and (_state == "hangar_stowed" or _state == "taxi_out_to_pad" or _state == "deck_spotted_ready" or _state == "taxi_in_to_hangar" or _state == "spool_up"):
		_auto_launch_after_spot = false
		if _state == "spool_up":
			_set_state("deck_spotted_ready")
		_clear_atc_vip_flag()
		heli_announcement.emit("[Ka-27PL] Đang ở trạng thái GIỮ CHỜ (HOLD) theo lệnh Thủ trưởng - giữ nguyên trên boong HQ-179!")
		return
	match _state:
		"hangar_stowed":
			_resolve_asw_target(target_xz)
			_auto_launch_after_spot = true
			_auto_stow_after_landing = false
			_set_state("taxi_out_to_pad")
			heli_announcement.emit("[Ka-27PL] Mở cửa hầm trực thăng HQ-179! Đưa Ka-27PL ra sàn đáp chữ H xuất kích săn ngầm tới %s!" % _asw_target_label)
		"taxi_out_to_pad":
			_resolve_asw_target(target_xz)
			_auto_launch_after_spot = true
			_auto_stow_after_landing = false
			heli_announcement.emit("[Ka-27PL] Đã nạp tọa độ tác chiến săn ngầm: %s — sẽ tự động cất cánh ngay khi vào sàn đáp!" % _asw_target_label)
		"deck_spotted_ready":
			_resolve_asw_target(target_xz)
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_set_state("spool_up")
			heli_announcement.emit("[Ka-27PL] Khởi động động cơ TV3-117 trên sàn đáp chữ H — chuẩn bị cất cánh săn ngầm tới %s!" % _asw_target_label)
		"spool_up", "takeoff":
			_resolve_asw_target(target_xz)
			_auto_stow_after_landing = false
			heli_announcement.emit("[Ka-27PL] Đã nạp tọa độ tác chiến săn ngầm: %s!" % _asw_target_label)
		"asw_patrol":
			_resolve_asw_target(target_xz)
			_auto_stow_after_landing = false
			_clear_asw_fx_immediate()
			_init_patrol_angle_from_current_pos()
			heli_announcement.emit("[Ka-27PL] Chuyển hướng bay săn ngầm tới %s!" % _asw_target_label)
		"dipping_sonar", "torpedo_drop":
			_auto_stow_after_landing = false
			heli_announcement.emit("[Ka-27PL] Đang thực hiện thả sonar / ngư lôi tại %s!" % _asw_target_label)
		"landing_approach":
			_resolve_asw_target(target_xz)
			_auto_stow_after_landing = false
			_clear_asw_fx_immediate()
			_init_patrol_angle_from_current_pos()
			_set_state("asw_patrol")
			heli_announcement.emit("[Ka-27PL] Hủy tiếp cận hạ cánh — cơ động bay săn ngầm tới %s!" % _asw_target_label)
		"landing_descend":
			var pad_pos := _get_ship_local_world_xform(_helideck_pad_local).origin
			var rel_y := global_position.y - pad_pos.y
			if rel_y >= 2.5:
				_resolve_asw_target(target_xz)
				_auto_stow_after_landing = false
				_set_state("takeoff")
				heli_announcement.emit("[Ka-27PL] Bay vòng lại khỏi sàn đáp HQ-179 — xuất kích săn ngầm tới %s!" % _asw_target_label)
			else:
				heli_announcement.emit("[Ka-27PL] Đang hạ cánh sát sàn đáp HQ-179 — chờ chạm boong an toàn trước khi xuất kích lại.")
		"taxi_in_to_hangar":
			# NEVER launch through hangar roof! Safely reverse taxi back out to Helideck H & launch!
			_resolve_asw_target(target_xz)
			_auto_stow_after_landing = false
			if _taxi_phase == 0 and _taxi_cur_local.distance_to(_helideck_pad_local) <= 0.15 and _blade_fold_t >= 0.99:
				_auto_launch_after_spot = false
				_set_state("spool_up")
				heli_announcement.emit("[Ka-27PL] Hủy kéo vào hầm — khởi động lại trên sàn đáp chữ H xuất kích tới %s!" % _asw_target_label)
			else:
				_auto_launch_after_spot = true
				_set_state("taxi_out_to_pad")
				heli_announcement.emit("[Ka-27PL] Hủy đưa vào hầm — đẩy Ka-27PL trở ra sàn đáp chữ H chuẩn bị xuất kích tới %s!" % _asw_target_label)


func command_return_and_stow() -> void:
	match _state:
		"hangar_stowed":
			heli_announcement.emit("[Ka-27PL] Trực thăng săn ngầm Ka-27PL hiện đang cất gọn an toàn trong hầm đuôi HQ-179.")
		"deck_spotted_ready":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_set_state("taxi_in_to_hangar")
			heli_announcement.emit("[Ka-27PL] Gấp cánh & kéo trực thăng Ka-27PL từ sàn đáp H vào hầm bảo quản HQ-179!")
		"taxi_out_to_pad":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_clear_asw_fx_immediate()
			if _taxi_cur_local.distance_to(_hangar_stow_local) <= 0.15 and _blade_fold_t <= 0.01 and _rotor_rpm <= 0.05:
				_set_state("hangar_stowed")
				heli_announcement.emit("[Ka-27PL] Hủy xuất kích — trực thăng Ka-27PL đã cố định an toàn trong hầm đuôi HQ-179!")
			else:
				_set_state("taxi_in_to_hangar")
				heli_announcement.emit("[Ka-27PL] Hủy xuất kích — kéo mượt trực thăng Ka-27PL trở lại hầm bảo quản đuôi tàu!")
		"spool_up":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_set_state("taxi_in_to_hangar")
			heli_announcement.emit("[Ka-27PL] Hủy cất cánh — giảm vòng tua, gấp cánh & kéo Ka-27PL vào hầm bảo quản HQ-179!")
		"taxi_in_to_hangar":
			heli_announcement.emit("[Ka-27PL] Trực thăng Ka-27PL đang gấp cánh & thu gọn vào hầm đuôi HQ-179!")
		"takeoff":
			_auto_stow_after_landing = true
			_clear_asw_fx_immediate()
			var pad_pos := _get_ship_local_world_xform(_helideck_pad_local).origin
			var rel_y := global_position.y - pad_pos.y
			var hdist := Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length()
			if rel_y < 10.0 and hdist < 12.0:
				_set_state("landing_descend")
				heli_announcement.emit("[Ka-27PL] Hủy cất cánh ở độ cao thấp — hạ cánh êm xuống sàn đáp H & thu về hầm HQ-179!")
			else:
				_set_state("landing_approach")
				heli_announcement.emit("[Ka-27PL] Lệnh thu hồi! Ka-27PL quay về hạ cánh trên sàn đáp chữ H & cất vào hầm HQ-179.")
		"asw_patrol", "dipping_sonar", "torpedo_drop":
			_auto_stow_after_landing = true
			_clear_asw_fx_immediate()
			_set_state("landing_approach")
			heli_announcement.emit("[Ka-27PL] Lệnh thu hồi! Ka-27PL quay về hạ cánh trên sàn đáp chữ H & cất vào hầm HQ-179.")
		"landing_approach", "landing_descend":
			_auto_stow_after_landing = true
			heli_announcement.emit("[Ka-27PL] Trực thăng Ka-27PL đang tiếp cận hạ cánh xuống sàn đáp HQ-179 để thu vào hầm!")


func command_toggle_sortie() -> void:
	match _state:
		"hangar_stowed", "deck_spotted_ready":
			command_launch_asw(Vector2.INF)
		"taxi_in_to_hangar":
			heli_announcement.emit("[Ka-27PL] Đang thu hồi trực thăng Ka-27PL về sàn đáp & hầm đuôi HQ-179.")
		"landing_approach", "landing_descend":
			_auto_stow_after_landing = true
			heli_announcement.emit("[Ka-27PL] Đang thu hồi trực thăng Ka-27PL về sàn đáp & hầm đuôi HQ-179.")
		"taxi_out_to_pad", "spool_up", "takeoff", "asw_patrol", "dipping_sonar", "torpedo_drop":
			command_return_and_stow()


func get_state() -> String:
	return _state


func get_status_label() -> String:
	match _state:
		"hangar_stowed":
			return "Trong Hầm (HOLD)" if _is_held_by_commander() else "Trong Hầm"
		"taxi_out_to_pad":
			return "Đang Đẩy Ra Boong"
		"deck_spotted_ready":
			return "Đậu Sân Đáp H (HOLD)" if _is_held_by_commander() else "Đậu Sân Đáp H"
		"taxi_in_to_hangar":
			return "Đang Kéo Vào Hầm"
		"spool_up":
			return "Khởi Động Cánh"
		"takeoff":
			return "Đang Cất Cánh"
		"asw_patrol":
			return "Tuần Tra ASW"
		"dipping_sonar":
			return "Thả Sonar Nhúng"
		"torpedo_drop":
			return "Thả Ngư Lôi ASW"
		"landing_approach":
			return "Tiếp Cận Sân Đáp"
		"landing_descend":
			return "Đang Hạ Cánh"
	return "Trong Hầm"


func is_on_helideck_pad() -> bool:
	match _state:
		"deck_spotted_ready", "spool_up":
			return true
		"taxi_out_to_pad", "taxi_in_to_hangar":
			return _taxi_cur_local.z >= HELIDECK_OCCUPIED_MIN_Z
	return false


func is_airborne() -> bool:
	return (
		_state == "takeoff"
		or _state == "asw_patrol"
		or _state == "dipping_sonar"
		or _state == "torpedo_drop"
		or _state == "landing_approach"
		or _state == "landing_descend"
	)


func get_airspeed_kmh() -> float:
	return (_vel.length() * GameState.MPS_TO_KMH) if is_airborne() else 0.0


func get_airspeed_knots() -> float:
	return get_airspeed_kmh() / 1.852


func trigger_priority_sortie() -> bool:
	if _is_held_by_commander():
		_clear_atc_vip_flag()
		heli_announcement.emit("[Ka-27PL] Đang ở trạng thái GIỮ CHỜ (HOLD) theo lệnh Thủ trưởng - giữ nguyên trên boong HQ-179!")
		return false
	if _state == "hangar_stowed" or _state == "deck_spotted_ready" or _state == "taxi_in_to_hangar":
		command_launch_asw(Vector2.INF)
		return true
	return false


func get_world_footprint_local() -> Vector3:
	if _is_deck_bound_state():
		return _taxi_cur_local
	return _get_ship_hull_world_xform().affine_inverse() * global_position


func get_save_state() -> Dictionary:
	return {
		"state": _state,
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": _cur_yaw,
		"patrol_angle": _patrol_angle,
		"asw_target_xz": [_asw_target_xz.x, _asw_target_xz.y],
		"asw_engaged": _asw_sortie_engaged,
		"blade_fold_t": _blade_fold_t,
	}


func export_save_state() -> Dictionary:
	return get_save_state()


func restore_save_state(data: Dictionary) -> void:
	_vel = Vector3.ZERO
	_state_timer = 0.0
	_patrol_cycle_timer = 0.0
	_auto_launch_after_spot = false
	_auto_stow_after_landing = false
	_taxi_phase = 0
	_taxi_t = 0.0
	_taxi_start_local = _hangar_stow_local
	_taxi_roll_dur = TAXI_ROLL_OUT_DUR_SEC
	_landing_height_offset = APPROACH_HOVER_ALT_M
	_takeoff_height_offset = 0.0
	_takeoff_sub_phase = 0
	_takeoff_hover_t = 0.0
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	_has_explicit_asw_target = false
	_has_prev_pad_pos = false
	_pad_vel = Vector3.ZERO
	_clear_asw_fx_immediate()

	if data.is_empty():
		_rotor_rpm = 0.0
		_asw_sortie_engaged = false
		_set_ship_hangar_door_request(false)
		_set_blade_fold_immediate(0.0)
		_reset_rotor_pivots_for_fold()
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

	if (
		saved_state == "asw_patrol"
		or saved_state == "dipping_sonar"
		or saved_state == "torpedo_drop"
		or saved_state == "takeoff"
		or saved_state == "landing_approach"
		or saved_state == "landing_descend"
	):
		var pv: Variant = data.get("pos")
		if pv is Array and (pv as Array).size() == 3:
			global_position = Vector3(float(pv[0]), maxf(float(pv[1]), 18.0), float(pv[2]))
		_cur_yaw = float(data.get("yaw", PI))
		_cur_pitch = 0.0
		_cur_roll = 0.0
		_rotor_rpm = 1.0
		_set_blade_fold_immediate(1.0)
		_set_rotor_pivots_spread()
		_set_ship_hangar_door_request(false)
		_set_state("asw_patrol")
		_apply_airborne_pose()
	elif saved_state == "deck_spotted_ready" or saved_state == "spool_up" or saved_state == "taxi_out_to_pad":
		_rotor_rpm = 0.0
		_set_blade_fold_immediate(1.0)
		_set_rotor_pivots_spread()
		_set_ship_hangar_door_request(false)
		_set_state("deck_spotted_ready")
		_snap_to_ship_local(_helideck_pad_local)
		_sync_parked_visuals()
	else:
		_rotor_rpm = 0.0
		_set_blade_fold_immediate(0.0)
		_reset_rotor_pivots_for_fold()
		_set_ship_hangar_door_request(false)
		_set_state("hangar_stowed")
		_snap_to_ship_local(_hangar_stow_local)
		_sync_parked_visuals()
	status_changed.emit(_state, get_status_label())


func reset_for_session() -> void:
	_vel = Vector3.ZERO
	_state_timer = 0.0
	_patrol_cycle_timer = 0.0
	_patrol_angle = 0.0
	_auto_launch_after_spot = false
	_auto_stow_after_landing = false
	_taxi_phase = 0
	_taxi_t = 0.0
	_taxi_cur_local = _hangar_stow_local
	_taxi_start_local = _hangar_stow_local
	_taxi_roll_dur = TAXI_ROLL_OUT_DUR_SEC
	_landing_height_offset = APPROACH_HOVER_ALT_M
	_takeoff_height_offset = 0.0
	_takeoff_sub_phase = 0
	_takeoff_hover_t = 0.0
	_accel = Vector3.ZERO
	_cur_yaw_rate = 0.0
	_has_explicit_asw_target = false
	_asw_sortie_engaged = false
	_has_prev_pad_pos = false
	_pad_vel = Vector3.ZERO
	_rotor_rpm = 0.0
	_cur_pitch = 0.0
	_cur_roll = 0.0
	_clear_asw_fx_immediate()
	_clear_atc_vip_flag()
	_set_ship_hangar_door_request(false)
	_set_blade_fold_immediate(0.0)
	_reset_rotor_pivots_for_fold()
	_set_state("hangar_stowed")
	_snap_to_ship_local(_hangar_stow_local)
	_sync_parked_visuals()
	if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d):
		_rotor_audio_3d.volume_db = -68.0
		if _rotor_audio_3d.playing:
			_rotor_audio_3d.stop()


# ==============================================================================
# FLIGHT STATE MACHINE & KINEMATICS (ZERO PER-FRAME ALLOCS)
# ==============================================================================
func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0:
		return
	if _state == "hangar_stowed" and _rotor_rpm <= 0.001 and not _torp_active:
		var in_interior := (InteriorManager != null and InteriorManager.is_in_interior() and not InteriorManager.is_external_uav_pilot_view_active())
		var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
		var is_far := (cam != null and is_instance_valid(cam) and cam.global_position.distance_squared_to(global_position) > 350.0 * 350.0)
		if in_interior or is_far:
			_idle_phys_accum += dt
			if _idle_phys_accum < 0.25:
				return
			_idle_phys_accum = 0.0
		else:
			_idle_phys_accum = 0.0
		_has_prev_pad_pos = false
		_snap_to_ship_local(_hangar_stow_local)
		_sync_compound_collider()
		return
	_idle_phys_accum = 0.0
	# Sample real stern helideck world velocity on 60 Hz physics ticks (captures omega x 57m yaw swing + 14m storm wave heave!)
	var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
	var pad_pos := pad_xf.origin
	if _has_prev_pad_pos:
		var raw_vel := (pad_pos - _prev_pad_pos) / dt
		if raw_vel.length_squared() < 140.0 * 140.0:
			var track_gain := 26.0 if (_state == "landing_descend" or _state == "landing_approach" or _state == "takeoff") else 14.0
			_pad_vel = _pad_vel.lerp(raw_vel, clampf(dt * track_gain, 0.0, 1.0))
		else:
			_pad_vel = _estimate_ship_world_vel()
	else:
		_pad_vel = _estimate_ship_world_vel()
		_has_prev_pad_pos = true
	_prev_pad_pos = pad_pos

	# Keep all deck/hangar-bound states locked 1:1 to _hull_root in _physics_process (zero drift / zero lag!)
	if _is_deck_bound_state():
		_snap_to_ship_local(_taxi_cur_local)
	_sync_compound_collider()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if dt <= 0.0:
		return
	if _state == "hangar_stowed" and _rotor_rpm <= 0.001 and not _torp_active:
		_idle_proc_accum += dt
		if _idle_proc_accum < 0.50:
			return
		dt = _idle_proc_accum
		_idle_proc_accum = 0.0
		_anim_t += dt
		_state_timer += dt
		if _rotor_audio_3d != null and is_instance_valid(_rotor_audio_3d) and _rotor_audio_3d.playing:
			_rotor_audio_3d.stop()
		if _asw_fx_mi != null and is_instance_valid(_asw_fx_mi) and _asw_fx_mi.visible:
			_clear_asw_fx_immediate()
		if _crew_mount != null and is_instance_valid(_crew_mount):
			var vp_idle := get_viewport()
			var cam_idle := vp_idle.get_camera_3d() if vp_idle != null else null
			var obs_idle: Vector3 = cam_idle.global_position if cam_idle != null else Vector3.ZERO
			_crew_mount.sync_tick(dt, obs_idle)
		_tick_atc_telemetry(dt)
		return
	_idle_proc_accum = 0.0
	_anim_t += dt
	_state_timer += dt

	match _state:
		"hangar_stowed":
			_tick_hangar_stowed(dt)
		"taxi_out_to_pad":
			_tick_taxi_out_to_pad(dt)
		"deck_spotted_ready":
			_tick_deck_spotted_ready(dt)
		"taxi_in_to_hangar":
			_tick_taxi_in_to_hangar(dt)
		"spool_up":
			_tick_spool_up(dt)
		"takeoff":
			_tick_takeoff(dt)
		"asw_patrol":
			_tick_asw_patrol(dt)
		"dipping_sonar":
			_tick_dipping_sonar(dt)
		"torpedo_drop":
			_tick_torpedo_drop(dt)
		"landing_approach":
			_tick_landing_approach(dt)
		"landing_descend":
			_tick_landing_descend(dt)

	_tick_dropped_torpedo(dt)
	_update_coaxial_rotors_lights_and_audio(dt)
	_rebuild_asw_fx_mesh()
	if _crew_mount != null and is_instance_valid(_crew_mount):
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		var obs_pos: Vector3 = cam.global_position if cam != null else Vector3.ZERO
		_crew_mount.sync_tick(dt, obs_pos)
	_tick_atc_telemetry(dt)


func _ensure_atc_ref() -> Node:
	if _atc_ref != null and is_instance_valid(_atc_ref):
		return _atc_ref
	_atc_registered = false
	if is_inside_tree():
		var tree := get_tree()
		if tree != null:
			_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	return _atc_ref


func _is_held_by_commander() -> bool:
	var atc := _ensure_atc_ref()
	if atc != null and is_instance_valid(atc) and atc.has_method("is_aircraft_held"):
		return bool(atc.call("is_aircraft_held", CALLSIGN))
	return false


func _clear_atc_vip_flag() -> void:
	var atc := _ensure_atc_ref()
	if atc != null and is_instance_valid(atc) and atc.has_method("clear_vip_flag"):
		atc.call("clear_vip_flag", CALLSIGN)


func _tick_atc_telemetry(dt: float) -> void:
	_atc_telem_accum += dt
	if _atc_telem_accum < ATC_UPDATE_INTERVAL_SEC:
		return
	_atc_telem_accum = 0.0
	_ensure_atc_ref()
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		return
	var air := is_airborne()
	var alt_m := maxf(global_position.y, 0.0) if air else 0.0
	var spd_kmh := get_airspeed_kmh()
	var spd_kts := get_airspeed_knots()
	var stand := "AIR" if air else STAND_ID_DECK
	if not _atc_registered:
		_atc_registered = true
		if _atc_ref.has_method("register_ship_helis"):
			_atc_ref.call("register_ship_helis", self, null)
		if _atc_ref.has_method("register_aircraft"):
			_atc_ref.call("register_aircraft", AIRCRAFT_ID, {
				"callsign": CALLSIGN,
				"short_callsign": "KA-27PL",
				"role": "MILITARY",
				"schedule": "HẠM TÀU HQ-179",
				"mission_vi": "SĂN NGẦM HQ-179",
				"stand_id": stand,
				"phase_vi": get_status_label(),
				"pos": global_position,
				"alt_m": alt_m,
				"speed_kmh": spd_kmh,
				"knots": spd_kts,
				"node_ref": self,
			})
	if _atc_ref.has_method("update_aircraft_status"):
		_atc_ref.call("update_aircraft_status", AIRCRAFT_ID, get_status_label(), stand, global_position, alt_m, spd_kts, spd_kmh)


func _set_state(new_state: String) -> void:
	if _state == new_state:
		return
	var prev_state := _state
	_state = new_state
	_state_timer = 0.0
	match new_state:
		"hangar_stowed":
			_clear_atc_vip_flag()
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_vel = Vector3.ZERO
			_rotor_rpm = 0.0
			_set_blade_fold_immediate(0.0)
			_reset_rotor_pivots_for_fold()
			_snap_to_ship_local(_hangar_stow_local)
			_set_ship_hangar_door_request(false)
		"taxi_out_to_pad":
			_vel = Vector3.ZERO
			_taxi_start_local = _taxi_cur_local
			var full_out := maxf(_hangar_stow_local.distance_to(_helideck_pad_local), 0.1)
			var rem_out := _taxi_start_local.distance_to(_helideck_pad_local)
			_taxi_roll_dur = maxf(0.40, TAXI_ROLL_OUT_DUR_SEC * clampf(rem_out / full_out, 0.12, 1.0))
			_taxi_t = 0.0
			if rem_out <= 0.15:
				_taxi_phase = 2
				_set_ship_hangar_door_request(false)
			else:
				_taxi_phase = 0
				_set_ship_hangar_door_request(true)
		"deck_spotted_ready":
			_clear_atc_vip_flag()
			_auto_launch_after_spot = false
			_vel = Vector3.ZERO
			_set_blade_fold_immediate(1.0)
			_snap_to_ship_local(_helideck_pad_local)
			_set_ship_hangar_door_request(false)
		"taxi_in_to_hangar":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_vel = Vector3.ZERO
			_taxi_start_local = _taxi_cur_local
			var full_in := maxf(_helideck_pad_local.distance_to(_hangar_stow_local), 0.1)
			var rem_in := _taxi_start_local.distance_to(_hangar_stow_local)
			_taxi_roll_dur = maxf(0.40, TAXI_ROLL_IN_DUR_SEC * clampf(rem_in / full_in, 0.12, 1.0))
			_taxi_phase = 0
			_taxi_t = 0.0
			_set_ship_hangar_door_request(true)
		"spool_up":
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_vel = Vector3.ZERO
			_snap_to_ship_local(_helideck_pad_local)
			_set_ship_hangar_door_request(false)
		"takeoff":
			_clear_atc_vip_flag()
			_auto_launch_after_spot = false
			_auto_stow_after_landing = false
			_set_blade_fold_immediate(1.0)
			_set_ship_hangar_door_request(false)
			_takeoff_hover_t = 0.0
			_accel = Vector3.ZERO
			_cur_yaw_rate = 0.0
			var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
			if prev_state == "landing_descend" or prev_state == "landing_approach":
				# Clean airborne wave-off without teleporting back to deck!
				_takeoff_height_offset = maxf(global_position.y - pad_xf.origin.y, 0.25)
				_takeoff_sub_phase = 1 if _takeoff_height_offset >= TAKEOFF_CLIMB_M - 0.5 else 0
			else:
				var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
				_takeoff_height_offset = 0.0
				_takeoff_sub_phase = 0
				_cur_yaw = _get_xform_yaw(pad_xf)
				_cur_pitch = clampf(pad_eul.x, -0.35, 0.35)
				_cur_roll = clampf(pad_eul.z, -0.40, 0.40)
				global_position = pad_xf.origin
				_vel = _pad_vel
				_apply_airborne_pose()
		"asw_patrol":
			_clear_atc_vip_flag()
			_patrol_cycle_timer = 0.0
			_set_ship_hangar_door_request(false)
		"dipping_sonar":
			_sonar_phase = 0
			_sonar_cable_len = 0.0
			_sonar_ping_emitted = false
		"torpedo_drop":
			_torp_released = false
		"landing_approach":
			_set_blade_fold_immediate(1.0)
			_set_ship_hangar_door_request(false)
		"landing_descend":
			_set_blade_fold_immediate(1.0)
			_set_ship_hangar_door_request(false)
			var pad_pos := _get_ship_local_world_xform(_helideck_pad_local).origin
			_landing_height_offset = maxf(global_position.y - pad_pos.y, 0.20)
	status_changed.emit(_state, get_status_label())


func _tick_hangar_stowed(dt: float) -> void:
	if _blade_fold_t > 0.001:
		_set_blade_fold_immediate(0.0)
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 0.0, SPOOL_UP_DUR_SEC, SPOOL_DOWN_DUR_SEC, dt)
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_snap_to_ship_local(_hangar_stow_local)


func _tick_taxi_out_to_pad(dt: float) -> void:
	_taxi_t += dt
	_vel = Vector3.ZERO
	if _taxi_phase == 0:
		# Phase 0: Request hangar door open and WAIT until >= 0.92 clear BEFORE rolling 1 cm!
		_set_ship_hangar_door_request(true)
		_rotor_rpm = 0.0
		if _blade_fold_t > 0.001:
			_set_blade_fold_immediate(0.0)
		_snap_to_ship_local(_taxi_start_local)
		if _is_ship_hangar_door_clear():
			_taxi_phase = 1
			_taxi_t = 0.0
	elif _taxi_phase == 1:
		# Phase 1: Smoothstep roll 40.5 -> 57.0 (2.6s) with blades neatly folded aft!
		_set_ship_hangar_door_request(true)
		_rotor_rpm = 0.0
		if _blade_fold_t > 0.001:
			_set_blade_fold_immediate(0.0)
		var u := clampf(_taxi_t / maxf(_taxi_roll_dur, 0.25), 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		_snap_to_ship_local(_taxi_start_local.lerp(_helideck_pad_local, s))
		if u >= 1.0:
			_taxi_phase = 2
			_taxi_t = 0.0
			_snap_to_ship_local(_helideck_pad_local)
			_reset_rotor_pivots_for_fold()
			# Safely clear of hangar doorway on open Helideck H: release heli door request (respecting manual open!)
			_set_ship_hangar_door_request(false)
	else:
		# Phase 2: Safely on Helideck H (z = 57.0) — smoothly unfold individual blades (ZERO hub squash!)
		_snap_to_ship_local(_helideck_pad_local)
		_rotor_rpm = move_toward(_rotor_rpm, 0.0, dt * 1.25)
		if _rotor_rpm > 0.04:
			return
		_blade_fold_t = move_toward(_blade_fold_t, 1.0, dt / BLADE_UNFOLD_DUR_SEC)
		_sync_blade_fold_visual()
		if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
			var u_fold := _blade_fold_t * _blade_fold_t * (3.0 - 2.0 * _blade_fold_t)
			_rotor_lower_pivot.rotation.y = lerpf(0.0, PI / 3.0, u_fold)
		if _blade_fold_t >= 0.999:
			_set_blade_fold_immediate(1.0)
			_set_rotor_pivots_spread()
			_set_ship_hangar_door_request(false)
			if _auto_launch_after_spot:
				_auto_launch_after_spot = false
				if _is_held_by_commander():
					_set_state("deck_spotted_ready")
					heli_announcement.emit("[Ka-27PL] Đang ở trạng thái GIỮ CHỜ (HOLD) theo lệnh Thủ trưởng - giữ nguyên trên sàn đáp chữ H HQ-179!")
				else:
					_set_state("spool_up")
			else:
				_set_state("deck_spotted_ready")
				heli_announcement.emit("[Ka-27PL] Đã đẩy trực thăng Ka-27PL ra sàn đáp chữ H & mở cánh quạt — sẵn sàng cất cánh!")


func _tick_deck_spotted_ready(dt: float) -> void:
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_snap_to_ship_local(_helideck_pad_local)
	if _blade_fold_t < 0.999:
		_blade_fold_t = move_toward(_blade_fold_t, 1.0, dt / BLADE_UNFOLD_DUR_SEC)
		_sync_blade_fold_visual()
	if _rotor_rpm > 0.0:
		_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 0.0, SPOOL_UP_DUR_SEC, SPOOL_DOWN_DUR_SEC, dt)
	if _auto_stow_after_landing and _rotor_rpm <= 0.04:
		_auto_stow_after_landing = false
		_set_state("taxi_in_to_hangar")


func _tick_taxi_in_to_hangar(dt: float) -> void:
	_taxi_t += dt
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_set_ship_hangar_door_request(true)
	if _taxi_phase == 0:
		# Phase 0: Smooth coast-down RPM -> 0, align & fold blades completely AT z = 57.0 AND wait for door clear >= 0.92!
		_snap_to_ship_local(_taxi_start_local)
		_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 0.0, SPOOL_UP_DUR_SEC, SPOOL_DOWN_DUR_SEC, dt)
		var pivots_aligned := false
		if _rotor_rpm <= 0.04:
			pivots_aligned = true
			if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
				var du := angle_difference(_rotor_upper_pivot.rotation.y, 0.0)
				if absf(du) > 0.03:
					_rotor_upper_pivot.rotation.y = wrapf(_rotor_upper_pivot.rotation.y + clampf(du, -4.5 * dt, 4.5 * dt), -PI, PI)
					pivots_aligned = false
				else:
					_rotor_upper_pivot.rotation.y = 0.0
			if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
				var dl := angle_difference(_rotor_lower_pivot.rotation.y, 0.0)
				if absf(dl) > 0.03:
					_rotor_lower_pivot.rotation.y = wrapf(_rotor_lower_pivot.rotation.y + clampf(dl, -4.5 * dt, 4.5 * dt), -PI, PI)
					pivots_aligned = false
				else:
					_rotor_lower_pivot.rotation.y = 0.0
			if pivots_aligned or _blade_fold_t < 0.99:
				_blade_fold_t = move_toward(_blade_fold_t, 0.0, dt / BLADE_FOLD_DUR_SEC)
				_sync_blade_fold_visual()
		# Strictly hold position until RPM == 0, blades 100% folded aft, AND hangar door >= 0.92 clear!
		if _rotor_rpm <= 0.01 and _blade_fold_t <= 0.001 and pivots_aligned and _is_ship_hangar_door_clear():
			_rotor_rpm = 0.0
			_set_blade_fold_immediate(0.0)
			_reset_rotor_pivots_for_fold()
			if _taxi_start_local.distance_to(_hangar_stow_local) <= 0.12:
				_set_state("hangar_stowed")
				heli_announcement.emit("[Ka-27PL] Trực thăng săn ngầm Ka-27PL đã cố định an toàn trong hầm đuôi HQ-179!")
			else:
				_taxi_phase = 1
				_taxi_t = 0.0
	else:
		# Phase 1: Smoothstep roll inward 57.0 -> 40.5 (8.5s ~7 km/h) with blades 100% folded!
		_rotor_rpm = 0.0
		if _blade_fold_t > 0.001:
			_set_blade_fold_immediate(0.0)
		var u := clampf(_taxi_t / maxf(_taxi_roll_dur, 0.25), 0.0, 1.0)
		var s := u * u * (3.0 - 2.0 * u)
		_snap_to_ship_local(_taxi_start_local.lerp(_hangar_stow_local, s))
		if u >= 1.0:
			_snap_to_ship_local(_hangar_stow_local)
			_set_state("hangar_stowed")
			heli_announcement.emit("[Ka-27PL] Trực thăng săn ngầm Ka-27PL đã thu gọn an toàn vào hầm đuôi HQ-179!")


func _tick_spool_up(dt: float) -> void:
	_vel = Vector3.ZERO
	_accel = Vector3.ZERO
	_snap_to_ship_local(_helideck_pad_local)
	if _blade_fold_t < 0.999:
		_blade_fold_t = move_toward(_blade_fold_t, 1.0, dt / BLADE_UNFOLD_DUR_SEC)
		_sync_blade_fold_visual()
		if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
			var u_fold := _blade_fold_t * _blade_fold_t * (3.0 - 2.0 * _blade_fold_t)
			_rotor_lower_pivot.rotation.y = lerpf(0.0, PI / 3.0, u_fold)
		return
	_rotor_rpm = AviationKinematics.smooth_spool_rpm(_rotor_rpm, 1.0, SPOOL_UP_DUR_SEC, SPOOL_DOWN_DUR_SEC, dt)
	if _rotor_rpm >= 0.999:
		_rotor_rpm = 1.0
		if _is_held_by_commander():
			_set_state("deck_spotted_ready")
			heli_announcement.emit("[Ka-27PL] Tạm hoãn cất cánh do lệnh GIỮ CHỜ (HOLD) của Thủ trưởng - giữ nguyên trên sàn đáp HQ-179!")
		else:
			_set_state("takeoff")


func _step_airborne_kinematics(
	desired_vel: Vector3,
	max_accel_h: float,
	max_decel_h: float,
	max_accel_v: float,
	desired_yaw: float,
	cruise_spd: float,
	pedal_yaw_only: bool,
	dt: float
) -> void:
	var prev_v := _vel
	_vel = AviationKinematics.step_heli_velocity(_vel, desired_vel, max_accel_h, max_decel_h, max_accel_v, dt)
	global_position += _vel * dt
	var raw_accel := (_vel - prev_v) / maxf(dt, 0.001)
	_accel = _accel.lerp(raw_accel, clampf(dt * 8.0, 0.0, 1.0))

	var yaw_err := angle_difference(_cur_yaw, desired_yaw)
	var h_spd := Vector2(_vel.x, _vel.z).length()
	var omega := 0.0
	if pedal_yaw_only or h_spd < 6.0:
		omega = clampf(yaw_err * 1.9, -0.52, 0.52)
	else:
		omega = AviationKinematics.compute_coordinated_turn_omega(h_spd, yaw_err, deg_to_rad(22.0), 0.50)
	_cur_yaw_rate = lerpf(_cur_yaw_rate, omega, clampf(dt * 6.0, 0.0, 1.0))
	_cur_yaw = wrapf(_cur_yaw + _cur_yaw_rate * dt, -PI, PI)

	var att := AviationKinematics.compute_heli_pitch_roll(_vel, _accel, _cur_yaw, _cur_yaw_rate, cruise_spd)
	_cur_pitch = lerpf(_cur_pitch, att.x, clampf(dt * 3.8, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, att.y, clampf(dt * 3.8, 0.0, 1.0))


func _tick_takeoff(dt: float) -> void:
	_rotor_rpm = 1.0
	var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
	var pad_pos := pad_xf.origin
	var pad_yaw := _get_xform_yaw(pad_xf)

	if _takeoff_sub_phase == 0:
		# Sub-phase 0: Gentle 1.1 m/s lift to +5.5m IGE hover check for 1.8s (tracking real 60 Hz stern _pad_vel!)
		_takeoff_height_offset = move_toward(_takeoff_height_offset, TAKEOFF_CLIMB_M, 1.10 * dt)
		var target_pos := pad_pos + Vector3(0.0, _takeoff_height_offset, 0.0)
		var pos_err := target_pos - global_position
		var rel_des := Vector3(
			clampf(pos_err.x * 2.2, -3.5, 3.5),
			clampf(pos_err.y * 2.4, -1.2, 2.0),
			clampf(pos_err.z * 2.2, -3.5, 3.5)
		)
		var cur_rel := _vel - _pad_vel
		var next_rel := AviationKinematics.step_heli_velocity(cur_rel, rel_des, 2.2, 2.0, 1.8, dt)
		var prev_v := _vel
		_vel = _pad_vel + next_rel
		global_position += _vel * dt
		_accel = _accel.lerp((_vel - prev_v) / maxf(dt, 0.001), clampf(dt * 8.0, 0.0, 1.0))

		# Anti-sink tilted flight-deck clamp during storm swell liftoff
		var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
		global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 0.02)

		var deck_match := clampf(1.0 - _takeoff_height_offset / 3.5, 0.0, 1.0)
		var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
		_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * 2.4, 0.0, 1.0))
		_cur_pitch = lerpf(_cur_pitch, clampf(pad_eul.x, -0.35, 0.35) * deck_match, clampf(dt * 4.2, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, clampf(pad_eul.z, -0.40, 0.40) * deck_match, clampf(dt * 4.2, 0.0, 1.0))
		_apply_airborne_pose()

		if _takeoff_height_offset >= TAKEOFF_CLIMB_M - 0.10 and (global_position.y - pad_pos.y) >= TAKEOFF_CLIMB_M - 0.60:
			_takeoff_hover_t += dt
			if _takeoff_hover_t >= HOVER_CHECK_HOLD_SEC:
				_takeoff_sub_phase = 1
				_takeoff_hover_t = 0.0
		return

	# Sub-phase 1: -6 deg nose-down translational lift accel (2.4 m/s^2) climbing forward at 3.2 m/s to 54m patrol alt
	var depart_yaw := wrapf(pad_yaw - 0.72, -PI, PI)  # Starboard clear of HQ-179 hangar & main mast
	var climb_goal_y := PATROL_ALTITUDE_M
	if _has_explicit_asw_target:
		var to_asw := Vector2(_asw_target_xz.x - global_position.x, _asw_target_xz.y - global_position.z)
		if to_asw.length() > 15.0:
			depart_yaw = atan2(-to_asw.x, -to_asw.y)
		if to_asw.length() < 180.0:
			climb_goal_y = maxf(pad_pos.y + 22.0, 32.0)

	var fwd_x := -sin(depart_yaw)
	var fwd_z := -cos(depart_yaw)
	var lift_ramp := clampf(0.55 + Vector2(_vel.x, _vel.z).length() / 16.0, 0.55, 1.0)
	var des_vy := clampf((climb_goal_y - global_position.y) * 0.75, 0.6, 3.20 * lift_ramp)
	var des_hspd := PATROL_SPEED_MPS if not _has_explicit_asw_target else CRUISE_SPEED_MPS
	var desired_vel := Vector3(fwd_x * des_hspd, des_vy, fwd_z * des_hspd)
	_step_airborne_kinematics(desired_vel, 2.4, 1.8, 1.8, depart_yaw, CRUISE_SPEED_MPS, false, dt)

	var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
	if Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length() < 28.0:
		global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 2.0)
	_apply_airborne_pose()

	if global_position.y >= climb_goal_y - 1.5:
		_init_patrol_angle_from_current_pos()
		_set_state("asw_patrol")
		heli_announcement.emit("[Ka-27PL] Đã cất cánh khỏi sàn đáp HQ-179 — bay cơ động tuần tra săn ngầm!")


func _tick_asw_patrol(dt: float) -> void:
	_rotor_rpm = 1.0
	_patrol_cycle_timer += dt

	if _has_explicit_asw_target and not _asw_sortie_engaged:
		var to_xz := Vector2(_asw_target_xz.x - global_position.x, _asw_target_xz.y - global_position.z)
		var hdist := to_xz.length()
		var dir := to_xz / maxf(hdist, 0.001)
		var des_hspd := AviationKinematics.approach_speed_profile(hdist, CRUISE_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
		if hdist < 6.0:
			des_hspd = minf(des_hspd, hdist * 0.85)
		var glide_y := minf(DIPPING_HOVER_Y + hdist * 0.14054, PATROL_ALTITUDE_M)
		var des_vy := clampf((glide_y - global_position.y) * 0.85, -3.0, 2.4)
		var desired_vel := Vector3(dir.x * des_hspd, des_vy, dir.y * des_hspd)
		var target_yaw := atan2(-dir.x, -dir.y) if hdist > 8.0 else _cur_yaw
		_step_airborne_kinematics(desired_vel, 2.4, 2.0, 1.8, target_yaw, CRUISE_SPEED_MPS, hdist <= 16.0, dt)
		_apply_airborne_pose()

		var h_spd := Vector2(_vel.x, _vel.z).length()
		if hdist < 4.5 and absf(global_position.y - DIPPING_HOVER_Y) < 2.2 and h_spd < 3.0:
			_set_state("dipping_sonar")
			heli_announcement.emit("[Ka-27PL] Treo ổn định ở độ cao 18m tại %s — bắt đầu thả Sonar nhúng VGS-3 xuống biển!" % _asw_target_label)
		return

	# Protective ASW orbit around Flagship HQ-179 (28.5 m/s, physical coordinated bank atan(v*omega/g)!)
	var ship_xz := _get_ship_xz()
	var ship_vel := _estimate_ship_world_vel()
	var omega_orbit := PATROL_SPEED_MPS / PATROL_RADIUS_M
	_patrol_angle = wrapf(_patrol_angle - omega_orbit * dt, -PI, PI)
	var look_ang := _patrol_angle - 0.28
	var orbit_target := Vector3(
		ship_xz.x + cos(look_ang) * PATROL_RADIUS_M,
		PATROL_ALTITUDE_M + sin(_anim_t * 0.55) * 1.4,
		ship_xz.y + sin(look_ang) * PATROL_RADIUS_M
	)
	var to_t := orbit_target - global_position
	var to_h := Vector2(to_t.x, to_t.z)
	var h_dir := to_h / maxf(to_h.length(), 0.001)
	var des_h := h_dir * PATROL_SPEED_MPS + Vector2(ship_vel.x, ship_vel.z) * 0.35
	var des_h_len := des_h.length()
	if des_h_len > CRUISE_SPEED_MPS:
		des_h = (des_h / des_h_len) * CRUISE_SPEED_MPS
	var des_vy := clampf(to_t.y * 0.80, -2.2, 2.6)
	var desired_vel := Vector3(des_h.x, des_vy, des_h.y)
	var hvel := Vector2(_vel.x, _vel.z)
	var tyaw := atan2(-hvel.x, -hvel.y) if hvel.length() > 3.0 else atan2(-h_dir.x, -h_dir.y)
	_step_airborne_kinematics(desired_vel, 2.9, 2.0, 1.3, tyaw, PATROL_SPEED_MPS, false, dt)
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
	var diff := hover_pos - global_position
	var des_vel := Vector3(clampf(diff.x * 1.4, -3.5, 3.5), clampf(diff.y * 1.4, -2.0, 2.0), clampf(diff.z * 1.4, -3.5, 3.5))
	_step_airborne_kinematics(des_vel, 1.8, 1.8, 1.6, _cur_yaw, CRUISE_SPEED_MPS, true, dt)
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
		_asw_target_xz.x + fwd2.x * 65.0,
		TORPEDO_DROP_ALT_Y,
		_asw_target_xz.y + fwd2.y * 65.0
	)
	var diff := pass_goal - global_position
	var h_dir := Vector2(diff.x, diff.z)
	var h_len := h_dir.length()
	var dir_n := h_dir / maxf(h_len, 0.001)
	var des_vel := Vector3(dir_n.x * 20.0, clampf(diff.y * 0.9, -1.8, 2.4), dir_n.y * 20.0)
	_step_airborne_kinematics(des_vel, 2.2, 1.8, 1.6, _cur_yaw, CRUISE_SPEED_MPS, false, dt)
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


func _tick_landing_approach(dt: float) -> void:
	_rotor_rpm = 1.0
	var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
	var pad_pos := pad_xf.origin
	var pad_yaw := _get_xform_yaw(pad_xf)

	# Smooth braking from 320m via approach_speed_profile(hdist, 34.0, 1.8) + ship _pad_vel tracking -> +9..+12 deg flare -> 7.0m hover!
	var hover_goal := pad_pos + Vector3(0.0, APPROACH_HOVER_ALT_M, 0.0)
	var to_xz := Vector2(hover_goal.x - global_position.x, hover_goal.z - global_position.z)
	var hdist := to_xz.length()
	var dir := to_xz / maxf(hdist, 0.001)

	var approach_spd := AviationKinematics.approach_speed_profile(hdist, APPROACH_SPEED_MPS, APPROACH_DECEL_MPS2, 0.0)
	if hdist < 6.0:
		approach_spd = minf(approach_spd, hdist * 0.90)
	var ff_w := clampf(1.0 - maxf(hdist - 40.0, 0.0) / 180.0, 0.0, 1.0)
	var glide_y := minf(hover_goal.y + hdist * 0.135, maxf(pad_pos.y + 48.0, PATROL_ALTITUDE_M))
	var des_vy := clampf((glide_y - global_position.y) * 0.95, -3.2, 2.6) + _pad_vel.y * ff_w
	var desired_vel := Vector3(dir.x * approach_spd + _pad_vel.x * ff_w, des_vy, dir.y * approach_spd + _pad_vel.z * ff_w)

	var target_yaw := pad_yaw
	var pedal_only := true
	if hdist > 24.0:
		target_yaw = atan2(-dir.x, -dir.y)
		pedal_only = false

	# Inside 110m step SHIP-RELATIVE velocity so a hard-turning 37 km/h frigate's centripetal stern acceleration never starves closing authority!
	var capture_boost := 1.0 + clampf((_state_timer - 25.0) / 15.0, 0.0, 1.0) * (1.2 if hdist < 40.0 else 0.0)
	if hdist < 110.0:
		var ship_ff := _pad_vel * ff_w
		var cur_rel := _vel - ship_ff
		var rel_des := desired_vel - ship_ff
		var next_rel := AviationKinematics.step_heli_velocity(cur_rel, rel_des, 2.4 * capture_boost, 2.1 * capture_boost, 2.2 * capture_boost, dt)
		var prev_v := _vel
		_vel = ship_ff + next_rel
		global_position += _vel * dt
		_accel = _accel.lerp((_vel - prev_v) / maxf(dt, 0.001), clampf(dt * 8.0, 0.0, 1.0))
		var yaw_err := angle_difference(_cur_yaw, target_yaw)
		var h_spd := Vector2(_vel.x, _vel.z).length()
		var omega := clampf(yaw_err * 1.9, -0.52, 0.52) if (pedal_only or h_spd < 6.0) else AviationKinematics.compute_coordinated_turn_omega(h_spd, yaw_err, deg_to_rad(22.0), 0.50)
		_cur_yaw_rate = lerpf(_cur_yaw_rate, omega, clampf(dt * 6.0, 0.0, 1.0))
		_cur_yaw = wrapf(_cur_yaw + _cur_yaw_rate * dt, -PI, PI)
		var att := AviationKinematics.compute_heli_pitch_roll(_vel, _accel, _cur_yaw, _cur_yaw_rate, APPROACH_SPEED_MPS)
		_cur_pitch = lerpf(_cur_pitch, att.x, clampf(dt * 3.8, 0.0, 1.0))
		_cur_roll = lerpf(_cur_roll, att.y, clampf(dt * 3.8, 0.0, 1.0))
	else:
		_step_airborne_kinematics(desired_vel, 2.4, 2.0, 1.8, target_yaw, APPROACH_SPEED_MPS, pedal_only, dt)

	# Keep safely above superstructure & hangar roof while closing horizontally
	if hdist < 35.0:
		var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
		global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 4.5)
	_apply_airborne_pose()

	var rel_hspd := Vector2(_vel.x - _pad_vel.x, _vel.z - _pad_vel.z).length()
	var dy_gate := 2.6 if _state_timer >= 25.0 else 1.8
	if hdist < 2.8 and absf(global_position.y - hover_goal.y) < dy_gate and rel_hspd < 2.6:
		_set_state("landing_descend")


func _compute_deck_plane_y(pad_xf: Transform3D, world_pos: Vector3) -> float:
	var n := pad_xf.basis.y.normalized()
	if n.y < 0.35:
		return pad_xf.origin.y
	var dx := clampf(world_pos.x - pad_xf.origin.x, -10.0, 10.0)
	var dz := clampf(world_pos.z - pad_xf.origin.z, -12.0, 12.0)
	var plane_y := pad_xf.origin.y - (n.x * dx + n.z * dz) / n.y
	return maxf(plane_y, pad_xf.origin.y - 1.5)


func _tick_landing_descend(dt: float) -> void:
	_rotor_rpm = 1.0
	var pad_xf := _get_ship_local_world_xform(_helideck_pad_local)
	var pad_pos := pad_xf.origin
	var pad_yaw := _get_xform_yaw(pad_xf)

	# Track real stern pad velocity (omega x 57m + 14m Force-12 storm wave heave) with 14s Bear-Trap touchdown lock!
	var cur_hdist := Vector2(pad_pos.x - global_position.x, pad_pos.z - global_position.z).length()
	var storm_lock_active := _state_timer >= STORM_TOUCHDOWN_LOCK_SEC
	var wave_off_dist := 55.0 if storm_lock_active else 28.0
	if cur_hdist > wave_off_dist:
		_set_state("landing_approach")
		return

	# Engage Bear-Trap lock only after 8.0s so calm/moderate IGE landings touch down gently at 0.45 m/s!
	var lock_alpha := clampf((_state_timer - 8.0) / maxf(STORM_TOUCHDOWN_LOCK_SEC - 8.0, 1.0), 0.0, 1.0)
	var desc_rate := AviationKinematics.ground_effect_sink_rate(_landing_height_offset, 1.65, 0.90, 0.45)
	if storm_lock_active:
		# 14s storm touchdown lock engaged: bypass cushion hold so Force-12 swells never trap Ka-27PL hovering forever!
		desc_rate = maxf(desc_rate, 1.45)
	elif cur_hdist > 0.65 and _landing_height_offset < 1.0:
		# Hold brief cushion height while centering cleanly over the H aiming circle
		desc_rate = 0.0
	_landing_height_offset = move_toward(_landing_height_offset, 0.0, desc_rate * dt)

	var target_pos := pad_pos + Vector3(0.0, _landing_height_offset, 0.0)
	var pos_err := target_pos - global_position
	var h_gain := lerpf(2.2, 8.5, lock_alpha)
	var v_gain := lerpf(2.4, 9.5, lock_alpha)
	var rel_cap := lerpf(4.5, 18.0, lock_alpha)
	var rel_des := Vector3(pos_err.x * h_gain, pos_err.y * v_gain, pos_err.z * h_gain)
	var rel_len := rel_des.length()
	if rel_len > rel_cap:
		rel_des = (rel_des / rel_len) * rel_cap
	var cur_rel := _vel - _pad_vel
	var lim_h := lerpf(2.0, 12.0, lock_alpha)
	var lim_v := lerpf(1.8, 12.0, lock_alpha)
	var next_rel := AviationKinematics.step_heli_velocity(cur_rel, rel_des, lim_h, lim_h, lim_v, dt)
	var prev_v := _vel
	_vel = _pad_vel + next_rel
	global_position += _vel * dt
	_accel = _accel.lerp((_vel - prev_v) / maxf(dt, 0.001), clampf(dt * 8.0, 0.0, 1.0))

	# HARD ANTI-SINK TILTED DECK CLAMP: NEVER sink through pitching/rolling stern deck into HQ179Occluder!
	var deck_plane_y := _compute_deck_plane_y(pad_xf, global_position)
	global_position.y = maxf(global_position.y, maxf(pad_pos.y, deck_plane_y) + 0.02)

	# Smoothly blend attitude into live rolling/pitching stern deck
	var deck_match := maxf(clampf(1.0 - maxf(global_position.y - pad_pos.y, 0.0) / 3.2, 0.0, 1.0), lock_alpha * 0.85)
	var pad_eul := pad_xf.basis.get_euler(EULER_ORDER_YXZ)
	_cur_yaw = lerp_angle(_cur_yaw, pad_yaw, clampf(dt * lerpf(3.2, 8.5, lock_alpha), 0.0, 1.0))
	_cur_pitch = lerpf(_cur_pitch, clampf(pad_eul.x, -0.35, 0.35) * deck_match, clampf(dt * 6.5, 0.0, 1.0))
	_cur_roll = lerpf(_cur_roll, clampf(pad_eul.z, -0.40, 0.40) * deck_match, clampf(dt * 6.5, 0.0, 1.0))
	_apply_airborne_pose()

	# Calm zero-teleport touchdown gate + 14s storm lock gate + 20s Force-12 failsafe
	var final_dy := absf(global_position.y - pad_pos.y)
	var final_hdist := Vector2(global_position.x - pad_pos.x, global_position.z - pad_pos.z).length()
	var calm_touchdown := (_landing_height_offset <= 0.05 and final_dy <= 0.16 and final_hdist <= 0.45)
	var storm_touchdown := (storm_lock_active and _landing_height_offset <= 0.08 and final_dy <= 0.45 and final_hdist <= 1.25)
	var failsafe_touchdown := (_state_timer >= STORM_TOUCHDOWN_FAILSAFE_SEC and final_hdist <= 4.0)
	if calm_touchdown or storm_touchdown or failsafe_touchdown:
		_vel = Vector3.ZERO
		_accel = Vector3.ZERO
		_snap_to_ship_local(_helideck_pad_local)
		_set_state("deck_spotted_ready")
		if _auto_stow_after_landing:
			heli_announcement.emit("[Ka-27PL] Đã chạm sàn đáp chữ H HQ-179 — giảm vòng tua, gấp cánh & đưa vào hầm bảo quản!")
		else:
			heli_announcement.emit("[Ka-27PL] Đã hạ cánh êm ái xuống sàn đáp chữ H HQ-179 — trực thăng sẵn sàng trên boong!")


# ==============================================================================
# COAXIAL ROTORS, NAVIGATION LAMPS, DIPPING SONAR FX & SPATIAL AUDIO
# ==============================================================================
func _update_coaxial_rotors_lights_and_audio(dt: float) -> void:
	var spin := lerpf(0.0, 24.5, _rotor_rpm) * dt
	var allow_spin := _blade_fold_t >= 0.995 and _rotor_rpm > 0.005 and not (_state == "taxi_in_to_hangar" and _rotor_rpm <= 0.04)
	if allow_spin:
		# Coaxial contra-rotating 3-blade Kamov rotor system: STRICTLY OPPOSITE DIRECTIONS!
		if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
			_rotor_upper_pivot.rotation.y = wrapf(_rotor_upper_pivot.rotation.y + spin, -PI, PI)
		if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
			_rotor_lower_pivot.rotation.y = wrapf(_rotor_lower_pivot.rotation.y - spin, -PI, PI)

	if _rotor_blur_disc != null and is_instance_valid(_rotor_blur_disc):
		var show_blur := (_blade_fold_t >= 0.99 and _rotor_rpm >= 0.45)
		_rotor_blur_disc.visible = show_blur
		if show_blur and _rotor_blur_mat != null:
			var blur_alpha := clampf((_rotor_rpm - 0.45) * 0.42, 0.0, 0.24)
			_rotor_blur_mat.albedo_color = Color(0.14, 0.17, 0.20, blur_alpha)

	var active_lights := (_state != "hangar_stowed" and not (_state == "deck_spotted_ready" and _rotor_rpm <= 0.04))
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
		var should_silence := underwater or in_interior or _state == "hangar_stowed" or _rotor_rpm < 0.04
		if should_silence:
			if _rotor_audio_3d.playing:
				_rotor_audio_3d.volume_db = lerpf(_rotor_audio_3d.volume_db, -68.0, clampf(dt * 6.0, 0.0, 1.0))
				if _rotor_audio_3d.volume_db <= -55.0 or (_state == "hangar_stowed" and _rotor_rpm < 0.01):
					_rotor_audio_3d.volume_db = -68.0
					_rotor_audio_3d.stop()
		else:
			if not _rotor_audio_3d.playing:
				_rotor_audio_3d.volume_db = -52.0
				_rotor_audio_3d.play()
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
func _resolve_asw_target(target_xz: Vector2) -> void:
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


func _is_deck_bound_state() -> bool:
	return (
		_state == "hangar_stowed"
		or _state == "taxi_out_to_pad"
		or _state == "deck_spotted_ready"
		or _state == "taxi_in_to_hangar"
		or _state == "spool_up"
	)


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
			_rotor_upper_mmi = refs.get("rotor_upper_mmi") as MultiMeshInstance3D
			_rotor_lower_mmi = refs.get("rotor_lower_mmi") as MultiMeshInstance3D
			_rotor_upper_mm = refs.get("rotor_upper_mm") as MultiMesh
			_rotor_lower_mm = refs.get("rotor_lower_mm") as MultiMesh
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
			_set_blade_fold_immediate(0.0)
			_reset_rotor_pivots_for_fold()
			_sync_parked_visuals()
			_build_compound_collider()
			_setup_crew_mount()
			return

	# Clean lightweight procedural Kamov Ka-27PL fallback if builder is unavailable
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
	_apply_cull_guards_recursive(_visual_root)
	_sync_parked_visuals()
	_build_compound_collider()
	_setup_crew_mount()


func _setup_crew_mount() -> void:
	var mount_parent: Node3D = _visual_root if _visual_root != null else self
	if mount_parent == null or not is_instance_valid(mount_parent):
		return
	var pilot_ids: PackedStringArray = PackedStringArray(["pil_ka27_1", "pil_ka27_2"])
	var slot_defs: Array[Dictionary] = []
	for si in range(Ka27PLModelBuilder.COCKPIT_SEAT_SLOTS.size()):
		var sd: Dictionary = Ka27PLModelBuilder.COCKPIT_SEAT_SLOTS[si].duplicate()
		sd["npc_id"] = pilot_ids[si] if si < pilot_ids.size() else ""
		sd["pose"] = "sit_pilot_stick"
		sd["helmet"] = "heli_helmet"
		sd["force_visible"] = false
		slot_defs.append(sd)
	_crew_mount = VehicleCrewVisualMount.new()
	_crew_mount.name = "Ka27PL_CrewMount"
	add_child(_crew_mount)
	_crew_mount.setup_slots(mount_parent, slot_defs)
	if _living_ai != null and is_instance_valid(_living_ai):
		_crew_mount.bind_living_ai(_living_ai)


func _build_compound_collider() -> void:
	if not _hull_collider_data.is_empty():
		return
	var host: Node3D = _visual_root if _visual_root != null else self
	var box_specs: Array[Dictionary] = [
		{"pos": Vector3(0.0, 1.88, -1.45), "size": Vector3(2.45, 2.40, 7.10)},
		{"pos": Vector3(0.0, 2.18, 4.15), "size": Vector3(3.92, 2.05, 4.25)},
		{"pos": Vector3(0.0, 0.56, -0.85), "size": Vector3(3.65, 1.10, 5.10)},
	]
	_hull_collider_data = AircraftColliderUtils.build_compound_body(host, "Ka27PL_CompoundCollider", box_specs)
	_sync_compound_collider()


func _sync_compound_collider() -> void:
	if _hull_collider_data.is_empty():
		return
	var enable_col := _is_deck_bound_state()
	if not enable_col:
		var pad_y := _get_ship_local_world_xform(_helideck_pad_local).origin.y
		enable_col = (global_position.y - pad_y) <= 4.0
	AircraftColliderUtils.set_compound_enabled(_hull_collider_data, enable_col)


func _apply_cull_guards_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.ignore_occlusion_culling = true
		gi.extra_cull_margin = maxf(gi.extra_cull_margin, 4.0)
	for c: Node in node.get_children():
		_apply_cull_guards_recursive(c)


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
	_asw_fx_mi.ignore_occlusion_culling = true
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
	# Idle voice stays stopped until spin-up/flight (zero idle mixer voices on Metal iOS)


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


func _set_ship_hangar_door_request(open_door: bool) -> void:
	if _ship_ref == null or not is_instance_valid(_ship_ref):
		return
	if _ship_ref.has_method("set_hangar_door_heli_request"):
		_ship_ref.call("set_hangar_door_heli_request", open_door)
	elif _ship_ref.has_method("set_hangar_door_open"):
		_ship_ref.call("set_hangar_door_open", open_door)


func _is_ship_hangar_door_clear() -> bool:
	if _ship_ref == null or not is_instance_valid(_ship_ref):
		return _taxi_t >= TAXI_DOOR_FALLBACK_SEC
	if _ship_ref.has_method("is_hangar_door_clear"):
		return bool(_ship_ref.call("is_hangar_door_clear"))
	return _taxi_t >= TAXI_DOOR_FALLBACK_SEC


func _set_blade_fold_immediate(fold_t: float) -> void:
	_blade_fold_t = clampf(fold_t, 0.0, 1.0)
	_sync_blade_fold_visual()
	if _blade_fold_t <= 0.01 and _rotor_blur_disc != null and is_instance_valid(_rotor_blur_disc):
		_rotor_blur_disc.visible = false


func _sync_blade_fold_visual() -> void:
	if absf(_blade_fold_t - _applied_blade_fold_t) <= 0.0002:
		return
	_applied_blade_fold_t = _blade_fold_t
	# Rotor pivots stay strictly at 1:1 scale FOREVER; only individual MultiMesh blades fold/unfold smoothly!
	if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
		_rotor_upper_pivot.scale = Vector3.ONE
	if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
		_rotor_lower_pivot.scale = Vector3.ONE
	if _rotor_upper_mm != null or _rotor_lower_mm != null:
		Ka27PLModelBuilder.apply_coaxial_blade_fold(_rotor_upper_mm, _rotor_lower_mm, _blade_fold_t)


func _reset_rotor_pivots_for_fold() -> void:
	if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
		_rotor_upper_pivot.rotation.y = 0.0
		_rotor_upper_pivot.scale = Vector3.ONE
	if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
		_rotor_lower_pivot.rotation.y = 0.0
		_rotor_lower_pivot.scale = Vector3.ONE


func _set_rotor_pivots_spread() -> void:
	if _rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot):
		_rotor_upper_pivot.scale = Vector3.ONE
	if _rotor_lower_pivot != null and is_instance_valid(_rotor_lower_pivot):
		var u_yaw := _rotor_upper_pivot.rotation.y if (_rotor_upper_pivot != null and is_instance_valid(_rotor_upper_pivot)) else 0.0
		_rotor_lower_pivot.rotation.y = wrapf(u_yaw + PI / 3.0, -PI, PI)
		_rotor_lower_pivot.scale = Vector3.ONE


func _get_ship_hull_world_xform() -> Transform3D:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		if _ship_ref.has_method("get_hull_world_transform"):
			return _ship_ref.call("get_hull_world_transform") as Transform3D
		return _ship_ref.global_transform
	return Transform3D(Basis(Vector3.UP, PI), Vector3(433.0, 0.0, 65.0))


func _get_ship_local_world_xform(local_pt: Vector3) -> Transform3D:
	return _get_ship_hull_world_xform() * Transform3D(Basis.IDENTITY, local_pt)


func _get_xform_yaw(xf: Transform3D) -> float:
	var fwd := -xf.basis.z
	return atan2(-fwd.x, -fwd.z)


func _get_ship_xz() -> Vector2:
	if _ship_ref != null and is_instance_valid(_ship_ref):
		return Vector2(_ship_ref.global_position.x, _ship_ref.global_position.z)
	return Vector2(433.0, 65.0)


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
