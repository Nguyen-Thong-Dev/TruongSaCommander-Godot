extends Node3D
class_name OPV1800Vessel

## Damen OPV 1800 — Vietnam Coast Guard Offshore Patrol Vessel CSB 8005 (v11.0.0)
## - Berthed at Finger Pier 3 West: BERTH_POS = (199.5, 0.0, 58.0), BERTH_YAW = PI (Bow -Z facing South +Z)
## - 3 Camera & Walk Modes: 360-deg Orbit Chase Cam, 360-deg Panoramic Bridge Helm Cam, Zero-Drift Onboard Walk
## - 3-DOF Hydrodynamics + 4-Point Wave Buoyancy + Sea Axe Bow Wave VFX + Curved Wake Trail (100% Metric km/h & m/km)
## - Open Aft Helideck (group "mobile_helideck", get_helideck_world_pose() -> EC-225 landing ready!)
## - Seaward (+X) Hydraulic RHIB Davit Crane paired with CSBRhibCano ("CSB 8005-01")
## - Autonomous Maritime SAR API (group "coast_guard_sar_ship"): depart -> standoff 35m -> RHIB pickup -> return Pier 3 West

signal vessel_announcement(msg: String)
signal disembark_requested()
signal nautical_chart_requested()
signal walk_mode_changed(is_walking: bool)
signal gps_pin_needed()
signal port_davit_toggled(deployed: bool)
signal port_davit_panel_requested()
signal sar_mission_state_changed(vessel_id: String, stage: String, detail: String)
signal sar_victim_docked_at_pier(vessel_id: String, pier_pickup_pos: Vector3, victim_info: Dictionary)

const ShipBowWaveVFXScript := preload("res://scenes/vehicles/ship_bow_wave_vfx.gd")
const PARAM_FLAG_WIND_DIR: StringName = &"u_wind_dir"
const PARAM_FLAG_WIND_STR: StringName = &"u_wind_strength"

# Fixed Berth & Pier 3 West Geometry
const VESSEL_ID: String = "csb8005"
const BERTH_POS := Vector3(199.5, 0.0, 58.0)
const BERTH_YAW: float = PI
const PIER_INTERACT_POS := Vector3(211.8, 2.85, 58.0)
const PIER_EXIT_POS := Vector3(211.4, 2.95, 56.2)
const SAR_PIER_PICKUP_POS := Vector3(216.5, 2.85, 54.0)
const DEPARTURE_WP_XZ := Vector2(199.5, 175.0)
const APPROACH_STAGING_XZ := Vector2(199.5, 175.0)
const APPROACH_OUTER_XZ := Vector2(199.5, 225.0)
const HELIDECK_PAD_LOCAL := Vector3(0.0, 4.65, 28.5)
const DK1_CENTER_XZ := Vector2(1555.0, 1315.0)
const FSO_SPM_CENTER_XZ := Vector2(475.0, 2690.0)

# RHIB Carrier Local Coordinates (Seaward +X side when moored at Pier 3 West -> 34.65m open water!)
const RHIB_STOWED_LOCAL := Vector3(6.25, 7.35, 8.20)
const RHIB_OUTBOARD_LOCAL := Vector3(9.10, 7.25, 8.20)
const RHIB_PICKUP_LOCAL := Vector3(11.60, 0.0, 8.20)

# Damen OPV 1800 Naval Kinematics (100% Metric)
const MAX_FORWARD_MPS: float = 13.8     # ~49.7 km/h Damen OPV 1800 sprint
const MAX_REVERSE_MPS: float = 4.6      # ~16.6 km/h astern
const HALF_BEAM_M: float = 6.85
const DRAFT_M: float = 3.6
const LENGTH_M: float = 83.0
const WALK_EYE_HEIGHT: float = 1.65
const WALK_SPEED: float = 4.3
const WALK_SPRINT_MULT: float = 1.68

const GUN_COOLDOWN_S: float = 0.85
const GUN_SHELL_SPEED: float = 285.0
const GUN_POOL_SIZE: int = 10
const WC_SEGMENTS: int = 14
const WC_GRAVITY: float = 14.5
const WC_SPEED: float = 34.0

# Autopilot & SAR Enums
enum ApPhase {
	AP_IDLE,
	AP_DEPART_PIER,
	AP_TRANSIT,
	AP_APPROACH_OUTER,
	AP_APPROACH_STAGING,
	AP_BACK_IN_BERTH,
}

enum SarStage {
	SAR_IDLE,
	SAR_TRANSIT,
	SAR_DECEL_ALIGN,
	SAR_RHIB_ACTIVE,
	SAR_RETURN_PORT,
}

# System & Autoload References
var _game_state: Node = null
var _ocean_physics: Node = null
var _audio_mgr: Node = null
var _hud_ref: Node = null
var _rhib_cano: Node = null
var _cached_ec225: Node3D = null
var _ec225_next_scan_t: float = 0.0
var _has_ocean_wave_forces: bool = false
var _has_ocean_orb_slope: bool = false
var _has_ocean_calm: bool = false
var _has_seabed_depth: bool = false
var _has_ukc: bool = false

# Visual & Articulated Rig References
var _model_root: Node3D = null
var _mooring_rig: Node3D = null
var _flag_mi: MeshInstance3D = null
var _flag_mat: ShaderMaterial = null
var _gun_yaw: Node3D = null
var _gun_pitch: Node3D = null
var _gun_barrel: Node3D = null
var _gun_muzzle: Node3D = null
var _wc_left_yaw: Node3D = null
var _wc_left_pitch: Node3D = null
var _wc_left_nozzle: Node3D = null
var _wc_right_yaw: Node3D = null
var _wc_right_pitch: Node3D = null
var _wc_right_nozzle: Node3D = null
var _radars: Array[Node3D] = []
var _davit_pivot: Node3D = null
var _davit_cables: MeshInstance3D = null
var _underwater_group: Node3D = null
var _propellers: Array[Node3D] = []
var _rudders: Array[Node3D] = []
var _deck_crew_group: Node3D = null
var _crew_rigs: Array[Dictionary] = []

# VFX & Audio
var _bow_wave_vfx: ShipBowWaveVFX = null
var _curved_wake: CurvedWakeTrail = null
var _wc_mesh_l: ImmediateMesh = null
var _wc_mesh_r: ImmediateMesh = null
var _wc_mi_l: MeshInstance3D = null
var _wc_mi_r: MeshInstance3D = null
var _wc_mat: StandardMaterial3D = null
var _gun_flash_mi: MeshInstance3D = null
var _gun_flash_timer: float = 0.0
var _gun_recoil_z: float = 0.0
var _gun_cooldown: float = 0.0
var _shell_pool: Array[Dictionary] = []
var _shell_mesh: SphereMesh = null
var _shell_mat: StandardMaterial3D = null
var _cannon_sfx_player: AudioStreamPlayer = null
var _water_jet_player: AudioStreamPlayer = null
var _wav_cannon: AudioStreamWAV = null
var _wav_water_jet: AudioStreamWAV = null

# Control, Camera & Walk Mode State
var _is_controlling: bool = false
var _is_moored_at_berth: bool = true
var _drone_remote_paused: bool = false
var _player_ref: Node3D = null
var _prev_camera: Camera3D = null
var _camera_mode: int = 0   # 0 = 360 Chase, 1 = 360 Bridge Helm, 2 = Onboard Walk
var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _bridge_cam: Camera3D = null
var _walk_cam: Camera3D = null
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.22
var _orbit_dist: float = 64.0
var _bridge_look_yaw: float = 0.0
var _bridge_look_pitch: float = -0.05
var _cam_follow_yaw: float = BERTH_YAW
var _rmb_looking: bool = false
var _binoculars_active: bool = false
var _bino_cam: Camera3D = null
var _bino_yaw: float = 0.0
var _bino_pitch: float = 0.0
var _look_sens_mult: float = 1.0
var _hud_sync_accum: float = 0.0

# Zero-Drift Onboard Walk State
var _onboard_local_pos := Vector3(0.0, 11.40, -7.20)
var _onboard_local_yaw: float = 0.0
var _onboard_local_pitch: float = -0.04
var _walk_bob_t: float = 0.0
var _touch_move: Vector2 = Vector2.ZERO
var _touch_sprint_active: bool = false
var _is_sprinting_now: bool = false

# Manual Throttle / Rudder / Hydrodynamics State
var _hydro: ShipHydrodynamics3DOF = null
var _yaw: float = BERTH_YAW
var _speed_mps: float = 0.0
var _rudder: float = 0.0
var _throttle_override: float = 0.0
var _use_throttle_override: bool = false
var _touch_rudder: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_y: float = 0.0
var _prev_world_pos := BERTH_POS
var _world_vel := Vector3.ZERO
var _anim_t: float = 0.0
var _crew_anim_accum: float = 0.0
var _lod_accum: float = 0.0

# Davit & Subsystems
var _port_davit_deployed: bool = false
var _port_davit_cables_active: bool = false
var _port_davit_swing_t: float = 0.0
var _water_cannon_on: bool = false
var _rhib_state_label: String = "Trên Giá Cẩu"
var _rhib_deployed_flag: bool = false
var _rhib_can_hoist_flag: bool = false

# XO Autopilot & Fleet Command State
var autopilot_mission: bool = false
var _ap_mode: String = ""
var _ap_label: String = "Neo Cầu Cảng 3 Tây"
var _ap_phase: int = ApPhase.AP_IDLE
var _ap_waypoints: Array[Vector2] = []
var _ap_wp_idx: int = 0
var _ap_loop_patrol: bool = false
var _ap_last_yaw_err: float = 0.0
var _ap_last_dist: float = 9999.0
var _fleet_speed_cap_mps: float = 0.0
var _active_route_cache: PackedVector2Array = PackedVector2Array()
var _telemetry_cache: Dictionary = {}
var _helideck_pose_cache: Dictionary = {
	"pos": Vector3.ZERO,
	"yaw": BERTH_YAW,
	"vel": Vector3.ZERO,
	"label": "Sân đáp CSB 8005",
}

# Autonomous Maritime SAR Mission State (Wave 2 Contract)
var _sar_stage: int = SarStage.SAR_IDLE
var _sar_target_xz: Vector2 = Vector2.ZERO
var _sar_standoff_xz: Vector2 = Vector2.ZERO
var _sar_victim_info: Dictionary = {}
var _sar_align_timer: float = 0.0
var _sar_rhib_launched: bool = false
var _sar_rhib_retry_timer: float = 0.0
var _sar_rhib_retry_elapsed: float = 0.0
var _sar_stage_label: String = ""

# Predefined Patrol / Mission Waypoints (Deep clear corridors)
const PATROL_LOOP_WPS: Array[Vector2] = [
	Vector2(199.5, 290.0),
	Vector2(620.0, 560.0),
	Vector2(980.0, -480.0),
	Vector2(260.0, -980.0),
	Vector2(-680.0, -640.0),
	Vector2(-460.0, 380.0),
]
const DK1_STANDOFF_XZ := Vector2(1465.0, 1295.0)
const RESCUE_PATROL_XZ := Vector2(720.0, 1180.0)


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_has_ocean_wave_forces = (_ocean_physics != null and _ocean_physics.has_method("sample_vessel_wave_forces_4pt"))
	_has_ocean_orb_slope = (_ocean_physics != null and _ocean_physics.has_method("sample_wave_orbital_and_slope"))
	_has_ocean_calm = (_ocean_physics != null and _ocean_physics.has_method("get_ocean_calm_factor"))
	_has_seabed_depth = (_ocean_physics != null and _ocean_physics.has_method("sample_seabed_depth"))
	_has_ukc = (_ocean_physics != null and _ocean_physics.has_method("sample_under_keel_clearance"))

	rotation_order = EULER_ORDER_YXZ
	global_position = BERTH_POS
	_prev_world_pos = BERTH_POS
	_yaw = BERTH_YAW
	_cam_follow_yaw = _yaw
	rotation = Vector3(0.0, _yaw, 0.0)

	add_to_group("opv1800_vessel")
	add_to_group("csb8005_vessel")
	add_to_group("coast_guard_sar_ship")
	add_to_group("mobile_helideck")
	add_to_group("interactable_vehicles")

	_hydro = ShipHydrodynamics3DOF.new()
	_hydro.configure({
		"displacement_tons": 1850.0,
		"length_m": LENGTH_M,
		"beam_m": HALF_BEAM_M * 2.0,
		"rudder_arm_m": 34.0,
		"max_fwd_mps": MAX_FORWARD_MPS,
		"max_rev_mps": MAX_REVERSE_MPS,
		"max_rudder_rad": deg_to_rad(32.0),
		"rudder_slew_rps": deg_to_rad(36.0),
		"thrust_accel": 1.38,
		"drag_quad": 0.0072,
		"sway_drag_lin": 0.48,
		"sway_drag_quad": 0.28,
		"yaw_inertia_k": 1.45,
		"yaw_damp_lin": 0.86,
		"yaw_damp_quad": 1.55,
		"rudder_lift_k": 0.032,
		"prop_wash_k": 24.0,
		"heel_rudder_k": 0.022,
		"heel_centripetal_k": 0.030,
		"is_planing_hull": false,
	})

	_build_vessel_visuals()
	_build_cameras()
	_build_weapons_and_water_cannons()
	_build_vfx_and_audio()

	rotation_order = EULER_ORDER_YXZ
	_set_moored_at_berth(true)
	_sync_lod_visibility(true)
	_sync_ocean_ship_footprint()


func _exit_tree() -> void:
	if _ocean_physics != null and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint(VESSEL_ID)
	if _binoculars_active:
		set_binoculars_view(false)
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	disconnect_hud(_hud_ref)
	_sar_stage = SarStage.SAR_IDLE
	_sar_rhib_launched = false
	_sar_rhib_retry_timer = 0.0
	_sar_rhib_retry_elapsed = 0.0
	_sar_victim_info.clear()
	if _wc_mesh_l != null:
		_wc_mesh_l.clear_surfaces()
	if _wc_mesh_r != null:
		_wc_mesh_r.clear_surfaces()
	for p: AudioStreamPlayer in [_cannon_sfx_player, _water_jet_player]:
		if p != null and is_instance_valid(p):
			p.stop()
			p.stream = null
	_wav_cannon = null
	_wav_water_jet = null
	_wc_mesh_l = null
	_wc_mesh_r = null
	_wc_mi_l = null
	_wc_mi_r = null
	_wc_mat = null
	_shell_pool.clear()
	_shell_mesh = null
	_shell_mat = null
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _flag_mi != null and is_instance_valid(_flag_mi):
		_flag_mi.material_override = null
	if _flag_mat != null:
		_flag_mat.set_shader_parameter(&"u_flag_tex", null)
		_flag_mat.shader = null
	_flag_mi = null
	_flag_mat = null
	_mooring_rig = null
	_curved_wake = null
	_bow_wave_vfx = null
	_radars.clear()
	_propellers.clear()
	_rudders.clear()
	_crew_rigs.clear()
	_ap_waypoints.clear()
	_active_route_cache.resize(0)
	_telemetry_cache.clear()
	_hydro = null
	_rhib_cano = null
	_cached_ec225 = null
	_player_ref = null
	_prev_camera = null
	_game_state = null
	_ocean_physics = null
	_audio_mgr = null
	_hud_ref = null


# ==============================================================================
# BUILD VISUALS, CAMERAS, WEAPONS & VFX
# ==============================================================================

func _build_vessel_visuals() -> void:
	var refs: Dictionary = OPV1800ModelBuilder.build_vessel(self)
	_model_root = refs.get("model_root") as Node3D
	_flag_mi = refs.get("flag_mi") as MeshInstance3D
	if _flag_mi != null:
		_flag_mat = WorldBuilderUtils.make_vehicle_flag_mat()
		if _flag_mat != null:
			_flag_mi.material_override = _flag_mat
	_gun_yaw = refs.get("gun_yaw") as Node3D
	_gun_pitch = refs.get("gun_pitch") as Node3D
	_gun_barrel = refs.get("gun_barrel") as Node3D
	_gun_muzzle = refs.get("gun_muzzle") as Node3D
	_wc_left_yaw = refs.get("wc_left_yaw") as Node3D
	_wc_left_pitch = refs.get("wc_left_pitch") as Node3D
	_wc_left_nozzle = refs.get("wc_left_nozzle") as Node3D
	_wc_right_yaw = refs.get("wc_right_yaw") as Node3D
	_wc_right_pitch = refs.get("wc_right_pitch") as Node3D
	_wc_right_nozzle = refs.get("wc_right_nozzle") as Node3D
	var rad_v: Variant = refs.get("radars")
	if rad_v is Array:
		for r in (rad_v as Array):
			if r is Node3D:
				_radars.append(r as Node3D)
	_davit_pivot = refs.get("davit_pivot") as Node3D
	_davit_cables = refs.get("davit_cables") as MeshInstance3D
	_underwater_group = refs.get("underwater_group") as Node3D
	var prop_v: Variant = refs.get("propellers")
	if prop_v is Array:
		for pr in (prop_v as Array):
			if pr is Node3D:
				_propellers.append(pr as Node3D)
	var rud_v: Variant = refs.get("rudders")
	if rud_v is Array:
		for ru in (rud_v as Array):
			if ru is Node3D:
				_rudders.append(ru as Node3D)
	_deck_crew_group = refs.get("deck_crew_group") as Node3D
	var crew_v: Variant = refs.get("crew_rigs")
	if crew_v is Array:
		for cr in (crew_v as Array):
			if cr is Dictionary:
				_crew_rigs.append(cr as Dictionary)

	# World-anchored Pier 3 West Mooring Lines & Walkable Gangway parented to self with top_level=true
	# (hides automatically with _csb8005 during InteriorManager transitions, and toggles collider off when unmoored!)
	_mooring_rig = OPV1800ModelBuilder.build_berth_mooring_and_gangway(self, BERTH_POS, 210.0, OceanPhysics.ISLAND_PIER_Y)
	if _mooring_rig != null:
		_mooring_rig.top_level = true
		_mooring_rig.global_transform = Transform3D.IDENTITY


func _build_cameras() -> void:
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "OPVChasePivot"
	_chase_pivot.position = Vector3(0.0, 9.5, 0.0)
	add_child(_chase_pivot)

	_chase_cam = Camera3D.new()
	_chase_cam.name = "OPVChaseCamera"
	_chase_cam.fov = 62.0
	_chase_cam.near = 0.35
	_chase_cam.far = 11000.0
	_chase_cam.current = false
	_chase_pivot.add_child(_chase_cam)

	_bridge_cam = Camera3D.new()
	_bridge_cam.name = "OPVBridgeCamera"
	_bridge_cam.fov = 72.0
	_bridge_cam.near = 0.12
	_bridge_cam.far = 11000.0
	_bridge_cam.position = Vector3(0.0, 13.15, -10.10)
	_bridge_cam.current = false
	add_child(_bridge_cam)

	_walk_cam = Camera3D.new()
	_walk_cam.name = "OPVWalkCamera"
	_walk_cam.fov = 72.0
	_walk_cam.near = 0.10
	_walk_cam.far = 11000.0
	_walk_cam.position = _onboard_local_pos + Vector3(0.0, WALK_EYE_HEIGHT, 0.0)
	_walk_cam.current = false
	add_child(_walk_cam)

	_bino_cam = Camera3D.new()
	_bino_cam.name = "OPVBinoCamera"
	_bino_cam.fov = 22.0
	_bino_cam.near = 0.25
	_bino_cam.far = 11000.0
	_bino_cam.current = false
	add_child(_bino_cam)


func _build_weapons_and_water_cannons() -> void:
	# Muzzle flash visual (unshaded, 0 dynamic lights!)
	if _gun_muzzle != null:
		var flash_mat := StandardMaterial3D.new()
		flash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		flash_mat.albedo_color = Color(1.0, 0.82, 0.34)
		var fmesh := SphereMesh.new()
		fmesh.radius = 0.42
		fmesh.height = 0.95
		fmesh.radial_segments = 8
		fmesh.rings = 4
		_gun_flash_mi = MeshInstance3D.new()
		_gun_flash_mi.name = "OPVGunFlash"
		_gun_flash_mi.mesh = fmesh
		_gun_flash_mi.material_override = flash_mat
		_gun_flash_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_gun_flash_mi.visible = false
		_gun_muzzle.add_child(_gun_flash_mi)

	# Zero-alloc shell tracer pool (top_level world space)
	_shell_mat = StandardMaterial3D.new()
	_shell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shell_mat.albedo_color = Color(1.0, 0.88, 0.42)
	_shell_mesh = SphereMesh.new()
	_shell_mesh.radius = 0.18
	_shell_mesh.height = 0.55
	_shell_mesh.radial_segments = 6
	_shell_mesh.rings = 4
	_shell_pool.clear()
	for i: int in range(GUN_POOL_SIZE):
		var smi := MeshInstance3D.new()
		smi.name = "OPVShell_%d" % i
		smi.mesh = _shell_mesh
		smi.material_override = _shell_mat
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smi.top_level = true
		smi.visible = false
		add_child(smi)
		_shell_pool.append({
			"node": smi,
			"active": false,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"life": 0.0,
		})

	# Twin Hangar-Roof Fire Water Cannon Streams (ImmediateMesh ribbons, hidden when off -> 0 DC!)
	_wc_mat = StandardMaterial3D.new()
	_wc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wc_mat.albedo_color = Color(0.86, 0.96, 1.0, 0.78)
	_wc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wc_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_wc_mesh_l = ImmediateMesh.new()
	_wc_mi_l = MeshInstance3D.new()
	_wc_mi_l.name = "OPVWaterJetL"
	_wc_mi_l.mesh = _wc_mesh_l
	_wc_mi_l.material_override = _wc_mat
	_wc_mi_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wc_mi_l.top_level = true
	_wc_mi_l.visible = false
	add_child(_wc_mi_l)

	_wc_mesh_r = ImmediateMesh.new()
	_wc_mi_r = MeshInstance3D.new()
	_wc_mi_r.name = "OPVWaterJetR"
	_wc_mi_r.mesh = _wc_mesh_r
	_wc_mi_r.material_override = _wc_mat
	_wc_mi_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wc_mi_r.top_level = true
	_wc_mi_r.visible = false
	add_child(_wc_mi_r)


func _build_vfx_and_audio() -> void:
	# Sea Axe Bow Wave VFX (attached to hull, 0 DC when moored!)
	_bow_wave_vfx = ShipBowWaveVFXScript.new()
	_bow_wave_vfx.name = "OPVBowWaveVFX"
	_bow_wave_vfx.configure(LENGTH_M, HALF_BEAM_M, -41.5, 0.0, false, 1.05)
	_bow_wave_vfx.set_visibility_range(1600.0, 900.0)
	add_child(_bow_wave_vfx)

	# World-Space Curved Ocean Wake Trail (0 DC when moored!)
	_curved_wake = CurvedWakeTrail.new()
	_curved_wake.name = "OPVCurvedWake"
	_curved_wake.configure(5.4, 15.0, 6.2, 24.0)
	_curved_wake.set_visibility_range(2400.0)
	add_child(_curved_wake)

	# Procedural naval cannon thump & pressurized fire-monitor hiss
	_wav_cannon = _synth_cannon_wav()
	_cannon_sfx_player = AudioStreamPlayer.new()
	_cannon_sfx_player.name = "OPVCannonSFX"
	_cannon_sfx_player.stream = _wav_cannon
	_cannon_sfx_player.volume_db = -4.0
	add_child(_cannon_sfx_player)

	_wav_water_jet = _synth_water_jet_wav()
	_water_jet_player = AudioStreamPlayer.new()
	_water_jet_player.name = "OPVWaterJetSFX"
	_water_jet_player.stream = _wav_water_jet
	_water_jet_player.volume_db = -10.0
	add_child(_water_jet_player)


static func _synth_cannon_wav() -> AudioStreamWAV:
	var sr := 22050
	var count := 9000
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 80051
	for i: int in range(count):
		var t: float = float(i) / float(sr)
		var env: float = exp(-t * 14.0)
		var boom: float = sin(TAU * (85.0 - 42.0 * minf(t * 4.0, 1.0)) * t) * 0.65
		var crack: float = rng.randf_range(-1.0, 1.0) * exp(-t * 36.0) * 0.55
		var s: int = clampi(int((boom + crack) * env * 28000.0), -32767, 32767)
		buf.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.data = buf
	return wav


static func _synth_water_jet_wav() -> AudioStreamWAV:
	var sr := 16000
	var count := 16000
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 80052
	var lp: float = 0.0
	for i: int in range(count):
		var n: float = rng.randf_range(-1.0, 1.0)
		lp = lp * 0.72 + n * 0.28
		var s: int = clampi(int((lp * 0.75 + n * 0.25) * 9500.0), -32767, 32767)
		buf.encode_s16(i * 2, s)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = buf
	return wav


# ==============================================================================
# MOBILE HELIDECK CONTRACT (FOR EC-225 MANUAL LANDING BY w1-air-sar!)
# ==============================================================================

func get_helideck_world_pose() -> Dictionary:
	_helideck_pose_cache["pos"] = to_global(HELIDECK_PAD_LOCAL)
	_helideck_pose_cache["yaw"] = _yaw
	_helideck_pose_cache["vel"] = _world_vel
	_helideck_pose_cache["label"] = "Sân đáp CSB 8005"
	return _helideck_pose_cache


# ==============================================================================
# RHIB BINDING & DAVIT CRANE INTERFACE (CALLED BY CSBRhibCano "CSB 8005-01")
# ==============================================================================

func bind_rhib_cano(rhib: Node) -> void:
	_rhib_cano = rhib


func get_rhib_cano() -> Node:
	return _rhib_cano


func set_port_davit_deployed(deployed: bool) -> void:
	_port_davit_deployed = deployed
	port_davit_toggled.emit(deployed)


func toggle_port_davit() -> void:
	set_port_davit_deployed(not _port_davit_deployed)
	vessel_announcement.emit("[CSB 8005] Cần cẩu xuồng RHIB CSB 8005-01: %s." % ("Vươn ra mạn ngoài" if _port_davit_deployed else "Thu về vị trí cố định"))


func set_port_davit_cables_visible(vis: bool) -> void:
	_port_davit_cables_active = vis
	if _davit_cables != null and is_instance_valid(_davit_cables):
		_davit_cables.visible = vis


func set_rhib_hud_status(state_label: String, deployed: bool, can_hoist: bool) -> void:
	_rhib_state_label = state_label
	_rhib_deployed_flag = deployed
	_rhib_can_hoist_flag = can_hoist


func _apply_davit_pose(dt: float) -> void:
	var target_t: float = 1.0 if _port_davit_deployed else 0.0
	_port_davit_swing_t = move_toward(_port_davit_swing_t, target_t, dt * 1.15)
	var ang: float = lerpf(0.0, -0.82, _port_davit_swing_t)
	if _davit_pivot != null and is_instance_valid(_davit_pivot):
		# Negative Z rotation (-0.82 rad) slews pulley tip from (6.25, 11.75) to (9.10, 9.51) directly over RHIB_OUTBOARD_LOCAL!
		_davit_pivot.rotation.z = ang
	if _davit_cables != null and is_instance_valid(_davit_cables):
		_davit_cables.visible = _port_davit_cables_active
		if _port_davit_cables_active:
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var tip_x: float = 1.15 * ca - 4.40 * sa
			var tip_y: float = 1.15 * sa + 4.40 * ca
			_davit_cables.position = Vector3(5.10 + tip_x, 7.35 + tip_y, 8.20)
			_davit_cables.rotation = Vector3.ZERO


# ==============================================================================
# MARITIME SAR AUTONOMOUS API (WAVE 2 CONTRACT — group "coast_guard_sar_ship")
# ==============================================================================

func is_busy_with_sar() -> bool:
	return _sar_stage != SarStage.SAR_IDLE


func dispatch_maritime_sar(target_xz: Vector2, victim_info: Dictionary = {}) -> bool:
	if is_busy_with_sar():
		return false
	if _is_controlling:
		return false
	_sar_target_xz = target_xz
	_sar_victim_info = victim_info.duplicate(true)
	_sar_align_timer = 0.0
	_sar_rhib_launched = false
	_sar_rhib_retry_timer = 0.0
	_sar_rhib_retry_elapsed = 0.0

	# Compute clean standoff point 72.0m from victim so 83m hull bow stays ~30m clear!
	var cur_xz := Vector2(global_position.x, global_position.z)
	var approach_dir := (cur_xz - target_xz)
	if approach_dir.length_squared() < 1.0:
		approach_dir = Vector2(-1.0, 0.0)
	approach_dir = approach_dir.normalized()
	var standoff := target_xz + approach_dir * 72.0
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		standoff = _ocean_physics.call("clamp_marine_destination", standoff, false, false)
	_sar_standoff_xz = standoff

	_sar_stage = SarStage.SAR_TRANSIT
	_sar_stage_label = "Cơ động ra hiện trường cứu hộ"
	_start_autopilot_to("sar_mission", "Cứu Hộ SAR (%.0f, %.0f)" % [target_xz.x, target_xz.y], [standoff], false)
	sar_mission_state_changed.emit(VESSEL_ID, "transit", "CSB 8005 rời Cầu Cảng 3 Tây cơ động ra hiện trường cứu hộ!")
	vessel_announcement.emit("[CSB 8005] Nhận lệnh cứu hộ khẩn cấp! Rời Cầu Cảng 3 Tây cơ động ra tọa độ (%.0f, %.0f)." % [target_xz.x, target_xz.y])
	return true


func abort_maritime_sar(auto_return: bool = true) -> void:
	if _sar_stage == SarStage.SAR_IDLE:
		return
	if _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("abort_sar_pickup_sortie"):
		_rhib_cano.call("abort_sar_pickup_sortie")
	_sar_stage = SarStage.SAR_IDLE
	_sar_stage_label = ""
	_sar_victim_info.clear()
	_sar_align_timer = 0.0
	_sar_rhib_launched = false
	_sar_rhib_retry_timer = 0.0
	_sar_rhib_retry_elapsed = 0.0
	sar_mission_state_changed.emit(VESSEL_ID, "aborted", "CSB 8005 đã hủy nhiệm vụ cứu hộ SAR.")
	if auto_return and not _is_moored_at_berth and not _is_controlling:
		command_return_port(true)


func get_sar_observer_camera_pose() -> Dictionary:
	# During active RHIB pickup on water, track the agile RHIB + victims closely!
	if _sar_stage == SarStage.SAR_RHIB_ACTIVE and _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("is_deployed") and bool(_rhib_cano.call("is_deployed")):
		var rpos: Vector3 = (_rhib_cano as Node3D).global_position
		var ryaw: float = (_rhib_cano as Node3D).global_rotation.y
		var fwd := Vector3(-sin(ryaw), 0.0, -cos(ryaw))
		var side := Vector3(cos(ryaw), 0.0, -sin(ryaw))
		var cam_pos := rpos - fwd * 12.5 + side * 8.5 + Vector3(0.0, 5.2, 0.0)
		var stage_txt := str(_rhib_cano.call("get_sar_stage_name")) if _rhib_cano.has_method("get_sar_stage_name") else _sar_stage_label
		return {
			"pos": cam_pos,
			"look_at": rpos + Vector3(0.0, 1.0, 0.0),
			"label": "CSB 8005-01 · %s" % stage_txt,
			"stage": stage_txt,
			"vessel_id": VESSEL_ID,
		}
	# Otherwise dramatic 3/4 Sea Axe Bow tracking shot of CSB 8005
	var fwd_s := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right_s := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var cam_s := global_position + fwd_s * 54.0 + right_s * 42.0 + Vector3(0.0, 19.5, 0.0)
	return {
		"pos": cam_s,
		"look_at": global_position + Vector3(0.0, 6.5, 0.0),
		"label": "CSB 8005 · %s" % (_sar_stage_label if not _sar_stage_label.is_empty() else _ap_label),
		"stage": _sar_stage_label,
		"vessel_id": VESSEL_ID,
	}


func _step_sar_mission(dt: float) -> void:
	match _sar_stage:
		SarStage.SAR_TRANSIT:
			var dist_standoff := Vector2(global_position.x, global_position.z).distance_to(_sar_standoff_xz)
			if not autopilot_mission or dist_standoff <= 24.0:
				autopilot_mission = false
				_ap_phase = ApPhase.AP_IDLE
				_ap_waypoints.clear()
				_sar_stage = SarStage.SAR_DECEL_ALIGN
				_sar_align_timer = 0.0
				_sar_stage_label = "Giảm tốc & xoay mạn phải thuận thả xuồng"
				_ap_label = "Giữ vị trí SAR (72m)"
				sar_mission_state_changed.emit(VESSEL_ID, "aligning", "CSB 8005 tới cách nạn nhân 72m, giảm tốc về 0 km/h xoay mạn phải thuận thả xuồng!")
		SarStage.SAR_DECEL_ALIGN:
			_sar_align_timer += dt
			# Smoothly brake to 0 km/h and align Starboard (+X) RHIB davit broadside toward victim _sar_target_xz!
			var target_yaw := _yaw
			var to_vic := _sar_target_xz - Vector2(global_position.x, global_position.z)
			if to_vic.length_squared() > 1.0:
				var vdir := to_vic.normalized()
				target_yaw = atan2(-vdir.y, vdir.x)
			elif _game_state != null and _game_state.get("wind_dir_xz") is Vector2:
				var wd: Vector2 = _game_state.get("wind_dir_xz") as Vector2
				if wd.length_squared() > 0.01:
					target_yaw = atan2(wd.x, wd.y)
			var yaw_err := angle_difference(_yaw, target_yaw)
			_yaw = wrapf(_yaw + clampf(yaw_err, -0.68 * dt, 0.68 * dt), -PI, PI)
			_speed_mps = move_toward(_speed_mps, 0.0, 3.8 * dt)
			if _hydro != null:
				_hydro.surge_mps = _speed_mps
				_hydro.sway_mps = move_toward(_hydro.sway_mps, 0.0, 3.0 * dt)
				_hydro.yaw_rate = 0.0
				_hydro.world_vel_xz = Vector2(-sin(_yaw), -cos(_yaw)) * _speed_mps
			if (absf(_speed_mps) < 0.35 and absf(yaw_err) < 0.25) or _sar_align_timer >= 6.0:
				_speed_mps = 0.0
				if _hydro != null:
					_hydro.reset_motion(false)
				_sar_stage = SarStage.SAR_RHIB_ACTIVE
				_sar_rhib_launched = false
				_sar_rhib_retry_timer = 0.0
				_sar_rhib_retry_elapsed = 0.0
				if _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("start_sar_pickup_sortie"):
					var ok: bool = bool(_rhib_cano.call("start_sar_pickup_sortie", _sar_target_xz, Callable(self, "_on_sar_rhib_picked_up"), Callable(self, "_on_sar_rhib_recovered")))
					if ok:
						_sar_rhib_launched = true
						_sar_stage_label = "Hạ xuồng RHIB CSB 8005-01 vớt nạn nhân"
						_ap_label = "Đang hạ xuồng cứu hộ"
						sar_mission_state_changed.emit(VESSEL_ID, "rhib_launch", "CSB 8005 hạ xuồng RHIB CSB 8005-01 ra vớt nạn nhân!")
					else:
						_sar_stage_label = "Chờ xuồng RHIB CSB 8005-01 sẵn sàng xuất kích"
						_ap_label = "Chờ xuồng RHIB sẵn sàng"
				else:
					_sar_stage_label = "Chờ xuồng RHIB CSB 8005-01 sẵn sàng xuất kích"
					_ap_label = "Chờ xuồng RHIB sẵn sàng"
		SarStage.SAR_RHIB_ACTIVE:
			# Hold dead-stop station while RHIB CSB 8005-01 rescues victim & returns to davit
			_speed_mps = move_toward(_speed_mps, 0.0, 4.0 * dt)
			if _hydro != null:
				_hydro.reset_motion(false)
			if not _sar_rhib_launched:
				_sar_rhib_retry_timer += dt
				_sar_rhib_retry_elapsed += dt
				if _sar_rhib_retry_timer >= 0.5:
					_sar_rhib_retry_timer = 0.0
					if _rhib_cano != null and is_instance_valid(_rhib_cano) and _rhib_cano.has_method("start_sar_pickup_sortie"):
						var ok_retry: bool = bool(_rhib_cano.call("start_sar_pickup_sortie", _sar_target_xz, Callable(self, "_on_sar_rhib_picked_up"), Callable(self, "_on_sar_rhib_recovered")))
						if ok_retry:
							_sar_rhib_launched = true
							_sar_stage_label = "Hạ xuồng RHIB CSB 8005-01 vớt nạn nhân"
							_ap_label = "Đang hạ xuồng cứu hộ"
							sar_mission_state_changed.emit(VESSEL_ID, "rhib_launch", "CSB 8005 hạ xuồng RHIB CSB 8005-01 ra vớt nạn nhân!")
					if not _sar_rhib_launched and _sar_rhib_retry_elapsed >= 15.0:
						abort_maritime_sar(true)
		SarStage.SAR_RETURN_PORT:
			if _is_moored_at_berth:
				var done_info := _sar_victim_info.duplicate(true)
				_sar_stage = SarStage.SAR_IDLE
				_sar_stage_label = ""
				_sar_victim_info.clear()
				sar_mission_state_changed.emit(VESSEL_ID, "docked_at_pier", "CSB 8005 đã cập Cầu Cảng 3 Tây bàn giao nạn nhân cho Xe Cấp Cứu 115!")
				sar_victim_docked_at_pier.emit(VESSEL_ID, SAR_PIER_PICKUP_POS, done_info)
				vessel_announcement.emit("[CSB 8005] Đã cập chuẩn Cầu Cảng 3 Tây an toàn! Bàn giao nạn nhân cho lực lượng Quân Y 115.")


func _on_sar_rhib_picked_up() -> void:
	_sar_stage_label = "Xuồng CSB 8005-01 đã vớt nạn nhân lên xuồng"
	var ext_cb: Variant = _sar_victim_info.get("on_picked_up")
	if ext_cb is Callable and (ext_cb as Callable).is_valid():
		(ext_cb as Callable).call()
	sar_mission_state_changed.emit(VESSEL_ID, "victim_picked_up", "Xuồng CSB 8005-01 đã vớt nạn nhân mặc áo phao lên xuồng an toàn!")


func _on_sar_rhib_recovered() -> void:
	if _sar_stage != SarStage.SAR_RHIB_ACTIVE:
		return
	_sar_stage = SarStage.SAR_RETURN_PORT
	_sar_stage_label = "Đưa nạn nhân quay về Cầu Cảng 3 Tây"
	sar_mission_state_changed.emit(VESSEL_ID, "returning_port", "Đã thu hồi xuồng CSB 8005-01 lên tàu! CSB 8005 tăng tốc quay về Cầu Cảng 3 Tây.")
	command_return_port(true)


# ==============================================================================
# XO AUTOPILOT & FLEET COMMAND ORDERS
# ==============================================================================

func command_patrol() -> void:
	_start_autopilot_to("patrol", "Tuần Tra Quần Đảo Trường Sa", PATROL_LOOP_WPS, true)
	vessel_announcement.emit("[CSB 8005] Rõ! Rời Cầu Cảng 3 Tây triển khai tuần tra chủ quyền Quần Đảo Trường Sa.")


func command_dk1() -> void:
	_start_autopilot_to("dk1", "Hỗ Trợ Nhà Giàn DK1/15", [DK1_STANDOFF_XZ], false)
	vessel_announcement.emit("[CSB 8005] Rõ! Hành trình ra hỗ trợ & tiếp tế Nhà Giàn DK1/15.")


func command_rescue() -> void:
	_start_autopilot_to("rescue", "Tìm Kiếm Cứu Nạn Ngoài Khơi", [RESCUE_PATROL_XZ, Vector2(420.0, 1480.0)], true)
	vessel_announcement.emit("[CSB 8005] Rõ! Triển khai hải trình Tìm Kiếm Cứu Nạn & hỗ trợ ngư dân ngoài khơi.")


func command_return_port(silent: bool = false) -> void:
	if _is_moored_at_berth:
		if not silent:
			vessel_announcement.emit("[CSB 8005] Tàu hiện đang neo đậu chuẩn tại Cầu Cảng 3 Tây.")
		return
	autopilot_mission = true
	_ap_mode = "return"
	_ap_label = "Về Cầu Cảng 3 Tây"
	_ap_loop_patrol = false
	_use_throttle_override = false
	_ap_waypoints.clear()
	var cur := Vector2(global_position.x, global_position.z)
	if cur.x >= 170.0 and cur.x <= 206.5 and cur.y >= 42.0 and cur.y <= 156.0:
		# Already cleanly inside Finger Pier 3 West slip corridor -> back straight into berth
		_ap_phase = ApPhase.AP_BACK_IN_BERTH
	elif cur.x > 225.0:
		# East of Finger Pier 3: force a wide Southern swing (Z >= 220) before crossing West to berth axis X=199.5, Z=175!
		if cur.y < 210.0:
			var south_gate := Vector2(clampf(cur.x, 280.0, 465.0), 225.0)
			var safe_east := _build_safe_route(cur, south_gate)
			for wp in safe_east:
				if _ap_waypoints.is_empty() or _ap_waypoints[_ap_waypoints.size() - 1].distance_squared_to(wp) > 25.0:
					_ap_waypoints.append(wp)
		elif cur.x > 340.0:
			_ap_waypoints.append(Vector2(340.0, maxf(cur.y, 220.0)))
		var cross_pt := Vector2(BERTH_POS.x, 220.0)
		if _ap_waypoints.is_empty() or _ap_waypoints[_ap_waypoints.size() - 1].distance_squared_to(cross_pt) > 25.0:
			_ap_waypoints.append(cross_pt)
		_ap_phase = ApPhase.AP_APPROACH_OUTER
	elif cur.x >= 172.0 and cur.x <= 216.0 and cur.y > 156.0 and cur.y <= 210.0:
		_ap_waypoints.append(APPROACH_STAGING_XZ)
		_ap_phase = ApPhase.AP_APPROACH_STAGING
	elif cur.distance_to(APPROACH_OUTER_XZ) > 65.0:
		var safe_leg := _build_safe_route(cur, APPROACH_OUTER_XZ)
		for wp in safe_leg:
			if _ap_waypoints.is_empty() or _ap_waypoints[_ap_waypoints.size() - 1].distance_squared_to(wp) > 25.0:
				_ap_waypoints.append(wp)
		if _ap_waypoints.is_empty() or _ap_waypoints[_ap_waypoints.size() - 1].distance_squared_to(APPROACH_OUTER_XZ) > 25.0:
			_ap_waypoints.append(APPROACH_OUTER_XZ)
		_ap_phase = ApPhase.AP_APPROACH_OUTER
	else:
		_ap_waypoints.append(APPROACH_STAGING_XZ)
		_ap_phase = ApPhase.AP_APPROACH_STAGING
	_ap_wp_idx = 0
	if not silent:
		vessel_announcement.emit("[CSB 8005] Rõ! Tự động hành trình về cập Cầu Cảng 3 Tây (tránh đảo & tàu bạn).")


func command_stop_at_sea() -> void:
	autopilot_mission = false
	_ap_mode = ""
	_ap_phase = ApPhase.AP_IDLE
	_ap_waypoints.clear()
	_ap_wp_idx = 0
	_ap_loop_patrol = false
	_use_throttle_override = false
	_throttle_override = 0.0
	_ap_label = "Neo Cầu Cảng 3 Tây" if _is_moored_at_berth else "Dừng Máy Ngoài Khơi"
	vessel_announcement.emit("[CSB 8005] Đã hủy chế độ tự lái và dừng máy giữ vị trí.")


func command_gps_route(target_xz: Vector2, label: String = "Tọa độ GPS", silent: bool = false) -> void:
	var safe_t := target_xz
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		safe_t = _ocean_physics.call("clamp_marine_destination", target_xz, false, false)
	_start_autopilot_to("gps", "GPS: %s" % label, [safe_t], false)
	if not silent:
		vessel_announcement.emit("[CSB 8005] Bắt đầu hành trình tự lái tới %s (%.0f, %.0f)." % [label, safe_t.x, safe_t.y])


func command_fleet_waypoints(wps: Array[Vector2], label: String = "Hải trình Biên đội") -> void:
	if wps.is_empty():
		return
	_start_autopilot_to("fleet_wp", label, wps, false)


func start_autopilot_patrol(mode: String) -> void:
	match mode:
		"patrol":
			command_patrol()
		"dk1":
			command_dk1()
		"rescue":
			command_rescue()
		"return":
			command_return_port(false)
		"stop":
			command_stop_at_sea()


func start_gps_autopilot(target_xz: Vector2, label: String = "Tọa độ GPS", silent: bool = false) -> void:
	command_gps_route(target_xz, label, silent)


func clear_active_projectiles() -> void:
	for s: Dictionary in _shell_pool:
		s["active"] = false
		var n: MeshInstance3D = s["node"] as MeshInstance3D
		if n != null and is_instance_valid(n):
			n.visible = false
	if _gun_flash_mi != null and is_instance_valid(_gun_flash_mi):
		_gun_flash_mi.visible = false
	_gun_flash_timer = 0.0


func set_fleet_speed_cap(mps: float) -> void:
	_fleet_speed_cap_mps = maxf(0.0, mps)


func _start_autopilot_to(mode_id: String, label: String, goals: Array[Vector2], loop_patrol: bool) -> void:
	if mode_id == "return":
		command_return_port(true)
		return
	var was_moored := _is_moored_at_berth
	_set_moored_at_berth(false)
	autopilot_mission = true
	_ap_mode = mode_id
	_ap_label = label
	_ap_loop_patrol = loop_patrol
	_use_throttle_override = false
	_ap_waypoints.clear()

	var start_xz := Vector2(global_position.x, global_position.z)
	if was_moored or (start_xz.x > 155.0 and start_xz.x < 222.0 and start_xz.y < 145.0):
		_ap_waypoints.append(DEPARTURE_WP_XZ)
		_ap_phase = ApPhase.AP_DEPART_PIER
		start_xz = DEPARTURE_WP_XZ
	else:
		_ap_phase = ApPhase.AP_TRANSIT

	var cursor := start_xz
	for g in goals:
		var seg := _build_safe_route(cursor, g)
		for pt in seg:
			if _ap_waypoints.is_empty() or _ap_waypoints[_ap_waypoints.size() - 1].distance_squared_to(pt) > 25.0:
				_ap_waypoints.append(pt)
		cursor = g
	_ap_wp_idx = 0


func _build_safe_route(from_xz: Vector2, to_xz: Vector2) -> Array[Vector2]:
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		var r: Variant = _ocean_physics.call("build_safe_marine_route", from_xz, to_xz, false, false)
		if r is Array and not (r as Array).is_empty():
			var out: Array[Vector2] = []
			for pt in (r as Array):
				if pt is Vector2:
					out.append(pt as Vector2)
			if not out.is_empty():
				return out
	return [to_xz]


# ==============================================================================
# SIMULATION LOOP (ZERO-ALLOC _physics_process)
# ==============================================================================

func _physics_process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt

	# 1. Idle/Moored fast-path (keeps Pier 3 West moored ship razor-crisp at 0 physics jitter!)
	if _is_moored_at_berth and not autopilot_mission and _sar_stage == SarStage.SAR_IDLE:
		var want_depart := false
		if _is_controlling and not _drone_remote_paused and _camera_mode != 2:
			if _read_manual_throttle() > 0.05 or _read_manual_throttle() < -0.05:
				want_depart = true
		if want_depart:
			_set_moored_at_berth(false)
			vessel_announcement.emit("[CSB 8005] Tháo dây neo Cầu Cảng 3 Tây! Rời bến cơ động.")
		else:
			global_position = BERTH_POS
			rotation = Vector3(0.0, BERTH_YAW, 0.0)
			_yaw = BERTH_YAW
			_speed_mps = 0.0
			_world_vel = Vector3.ZERO
			_prev_world_pos = BERTH_POS
			_apply_davit_pose(dt)
			_update_visual_subsystems(dt)
			_update_weapons_and_water_cannons(dt)
			if _is_controlling and not _drone_remote_paused:
				if _camera_mode == 2:
					_step_onboard_walk(dt)
				_sync_player_onboard_transform()
				_update_cameras(dt)
				_push_hud_telemetry(dt)
			return

	# 2. Active Maritime SAR state machine tick
	if _sar_stage != SarStage.SAR_IDLE:
		_step_sar_mission(dt)

	# 3. Determine active helm commands (Player Manual vs XO Autopilot vs SAR Decel)
	var throttle_cmd := 0.0
	var rudder_cmd := 0.0
	if _sar_stage == SarStage.SAR_DECEL_ALIGN or _sar_stage == SarStage.SAR_RHIB_ACTIVE:
		throttle_cmd = 0.0
		rudder_cmd = 0.0
	elif autopilot_mission:
		var ap_ctrl := _compute_autopilot_controls(dt)
		throttle_cmd = ap_ctrl.x
		rudder_cmd = ap_ctrl.y
	elif _is_controlling and not _drone_remote_paused and _camera_mode != 2:
		throttle_cmd = _read_manual_throttle()
		rudder_cmd = _read_manual_rudder()
	else:
		# Coast gently to stop when unattended
		throttle_cmd = 0.0
		rudder_cmd = 0.0

	# 4. Step 3-DOF Hydrodynamics & Ocean Buoyancy (except during exact berth back-in alignment)
	if _ap_phase == ApPhase.AP_BACK_IN_BERTH:
		_step_berth_back_in(dt)
	elif not _is_moored_at_berth:
		_step_hydrodynamics_and_buoyancy(dt, throttle_cmd, rudder_cmd)

	# 5. Track World Velocity & Live OceanPhysics Ship Footprint
	_world_vel = (global_position - _prev_world_pos) / maxf(dt, 0.001)
	_prev_world_pos = global_position
	_sync_ocean_ship_footprint()

	# 6. Subsystems, Crew, Weapons, Water Cannons, Cameras
	_apply_davit_pose(dt)
	_update_visual_subsystems(dt)
	_update_weapons_and_water_cannons(dt)
	if _is_controlling and not _drone_remote_paused:
		if _camera_mode == 2:
			_step_onboard_walk(dt)
		_sync_player_onboard_transform()
		_update_cameras(dt)
		_push_hud_telemetry(dt)


func _push_hud_telemetry(dt: float) -> void:
	if _hud_ref == null or not is_instance_valid(_hud_ref) or not _hud_ref.has_method("update_telemetry"):
		return
	_hud_sync_accum += dt
	if _hud_sync_accum < 0.06:
		return
	_hud_sync_accum = 0.0
	_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


func _read_manual_throttle() -> float:
	if _game_state != null and bool(_game_state.call("is_gameplay_input_blocked")):
		return 0.0
	var kb := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	if absf(kb) > 0.01:
		_use_throttle_override = false
		return kb
	if _use_throttle_override:
		return _throttle_override
	return clampf(-_touch_move.y, -1.0, 1.0)


func _read_manual_rudder() -> float:
	if _game_state != null and bool(_game_state.call("is_gameplay_input_blocked")):
		return 0.0
	var kb := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	if absf(kb) > 0.01:
		return kb
	if absf(_touch_rudder) > 0.01:
		return _touch_rudder
	return clampf(_touch_move.x, -1.0, 1.0)


func _compute_autopilot_controls(_dt: float) -> Vector2:
	if _ap_phase == ApPhase.AP_BACK_IN_BERTH:
		return Vector2.ZERO
	if _ap_waypoints.is_empty():
		if _ap_mode == "return":
			_ap_phase = ApPhase.AP_BACK_IN_BERTH
		else:
			autopilot_mission = false
			_ap_phase = ApPhase.AP_IDLE
		return Vector2.ZERO

	var cur := Vector2(global_position.x, global_position.z)
	var target := _ap_waypoints[clampi(_ap_wp_idx, 0, _ap_waypoints.size() - 1)]
	var to_t := target - cur
	var dist := to_t.length()
	var reach_r: float = 22.0 if _ap_phase == ApPhase.AP_DEPART_PIER else (24.0 if _ap_phase == ApPhase.AP_APPROACH_STAGING else 32.0)

	if dist < reach_r:
		_ap_wp_idx += 1
		if _ap_wp_idx >= _ap_waypoints.size():
			if _ap_phase == ApPhase.AP_APPROACH_OUTER:
				_ap_waypoints.clear()
				_ap_waypoints.append(APPROACH_STAGING_XZ)
				_ap_wp_idx = 0
				_ap_phase = ApPhase.AP_APPROACH_STAGING
				return Vector2(0.45, 0.0)
			elif _ap_phase == ApPhase.AP_APPROACH_STAGING:
				_ap_waypoints.clear()
				_ap_wp_idx = 0
				_ap_phase = ApPhase.AP_BACK_IN_BERTH
				return Vector2.ZERO
			elif _ap_loop_patrol and not PATROL_LOOP_WPS.is_empty():
				_ap_waypoints.clear()
				for p in (PATROL_LOOP_WPS if _ap_mode == "patrol" else [RESCUE_PATROL_XZ, Vector2(420.0, 1480.0)]):
					_ap_waypoints.append(p)
				_ap_wp_idx = 0
				_ap_phase = ApPhase.AP_TRANSIT
				return Vector2(0.75, 0.0)
			else:
				autopilot_mission = false
				_ap_phase = ApPhase.AP_IDLE
				_ap_waypoints.clear()
				_ap_label = "Giữ Vị Trí Ngoài Khơi"
				return Vector2.ZERO
		elif _ap_phase == ApPhase.AP_DEPART_PIER and _ap_wp_idx >= 1:
			_ap_phase = ApPhase.AP_TRANSIT
		target = _ap_waypoints[_ap_wp_idx]
		to_t = target - cur
		dist = to_t.length()

	var desired_yaw := atan2(-to_t.x, -to_t.y)
	var yaw_err := angle_difference(_yaw, desired_yaw)
	_ap_last_yaw_err = yaw_err
	_ap_last_dist = dist
	var rudder_out: float = _hydro.compute_pd_rudder(yaw_err, 1.50, 1.65) if _hydro != null else clampf(-yaw_err * 1.4, -1.0, 1.0)

	var desired_mps: float = MAX_FORWARD_MPS * 0.86
	if _ap_phase == ApPhase.AP_DEPART_PIER:
		desired_mps = 6.8
	elif _ap_phase == ApPhase.AP_APPROACH_OUTER and _ap_wp_idx >= _ap_waypoints.size() - 1 and dist < 68.0:
		desired_mps = lerpf(5.8, MAX_FORWARD_MPS * 0.84, clampf(dist / 68.0, 0.0, 1.0))
	elif _ap_phase == ApPhase.AP_APPROACH_STAGING:
		if cur.y <= 185.0 and cur.x >= 178.0 and cur.x <= 216.0:
			_ap_waypoints.clear()
			_ap_wp_idx = 0
			_ap_phase = ApPhase.AP_BACK_IN_BERTH
			return Vector2.ZERO
		desired_mps = lerpf(3.8, 7.2, clampf(dist / 80.0, 0.0, 1.0))
	elif _fleet_speed_cap_mps > 0.5:
		desired_mps = minf(desired_mps, _fleet_speed_cap_mps)
	if absf(yaw_err) > 0.85:
		desired_mps = minf(desired_mps, 5.2)

	var spd_ratio := clampf(desired_mps / maxf(MAX_FORWARD_MPS, 1.0), 0.15, 1.0)
	var throttle_out := clampf(spd_ratio * spd_ratio + (desired_mps - _speed_mps) * 0.16, -0.35, 1.0)
	return Vector2(throttle_out, rudder_out)


func _step_berth_back_in(dt: float) -> void:
	# Smooth bow-thruster + twin-screw precision berthing into Finger Pier 3 West (199.5, 0.0, 58.0, yaw=PI)
	if _hydro != null:
		_hydro.reset_motion(false)
	var cur := Vector2(global_position.x, global_position.z)
	var berth_xz := Vector2(BERTH_POS.x, BERTH_POS.z)
	# Step 1: align straight on berth axis X=199.5 outside slip (Z=148) facing South (PI), then back straight North to Z=58!
	var align_pt := Vector2(BERTH_POS.x, 148.0)
	var goal_xz := align_pt if (cur.y > 136.0 and absf(cur.x - BERTH_POS.x) > 2.5) else berth_xz
	var to_g := goal_xz - cur
	var dist := to_g.length()
	var move_spd := clampf(dist * 0.45, 1.8, 5.6)
	var step_v := to_g.normalized() * minf(dist, move_spd * dt) if dist > 0.05 else Vector2.ZERO
	var next_x := global_position.x + step_v.x
	var next_z := global_position.z + step_v.y
	if next_z < 120.0:
		next_x = clampf(next_x, 174.0, 202.5)
	global_position.x = next_x
	global_position.z = next_z
	_yaw = lerp_angle(_yaw, BERTH_YAW, clampf(dt * 1.55, 0.0, 1.0))
	_speed_mps = -move_spd if goal_xz == berth_xz else move_spd
	_rudder = 0.0

	var wy: float = float(_ocean_physics.sample_wave_height(global_position.x, global_position.z)) if _ocean_physics != null else 0.0
	global_position.y = lerpf(global_position.y, wy * 0.15, clampf(dt * 4.0, 0.0, 1.0))
	rotation = Vector3(0.0, _yaw, 0.0)

	if Vector2(global_position.x, global_position.z).distance_to(berth_xz) < 1.6 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.08:
		autopilot_mission = false
		_ap_mode = ""
		_ap_phase = ApPhase.AP_IDLE
		_ap_waypoints.clear()
		_ap_label = "Neo Cầu Cảng 3 Tây"
		_set_moored_at_berth(true)
		if _sar_stage == SarStage.SAR_IDLE:
			vessel_announcement.emit("[CSB 8005] Đã cập chuẩn Cầu Cảng 3 Tây và buộc dây neo an toàn!")


func _step_hydrodynamics_and_buoyancy(dt: float, throttle_cmd: float, rudder_cmd: float) -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))

	var wave_orb_slope := Vector4.ZERO
	var yaw_broach := 0.0
	var bow_enc := 0.0
	if _has_ocean_wave_forces:
		var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 34.0, HALF_BEAM_M)
		wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
		yaw_broach = float(wf["yaw_broach_torque"])
		bow_enc = float(wf["bow_encounter"])
	elif _has_ocean_orb_slope:
		wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y)

	var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) if _has_ocean_calm else 1.0
	var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
	var wave_h_norm: float = clampf(GameState.wave_height / 3.5, 0.0, 2.0) if GameState != null else 0.3

	if _hydro != null:
		var disable_env: bool = autopilot_mission and _ap_mode == "return" and cur.y < 340.0 and cur.x > 40.0 and cur.x < 460.0
		_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, disable_env, wave_h_norm)
		_hydro.step(dt, throttle_cmd, rudder_cmd, fwd2, right2, wave_orb_slope, 0.0, calm_factor)
		if autopilot_mission:
			var abs_ye := absf(_ap_last_yaw_err)
			var use_thruster := (_ap_mode == "return" or _ap_mode == "gps" or _ap_mode == "sar_mission") or (abs_ye > 1.05)
			if use_thruster and (abs_ye > 0.28 or _ap_last_dist < 110.0):
				_hydro.apply_harbor_thruster_assist(_ap_last_yaw_err, dt, 0.38, 6.2)
				if abs_ye > 0.65 and absf(_hydro.surge_mps) < 5.5:
					_hydro.sway_mps *= exp(-2.8 * dt)
					_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_rudder = _hydro.get_rudder_norm()
		var next_xz := cur + _hydro.world_vel_xz * dt
		var safe_xz := _push_point_out_obstacles(next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
	else:
		_speed_mps = move_toward(_speed_mps, throttle_cmd * MAX_FORWARD_MPS, 2.0 * dt)
		_yaw = wrapf(_yaw - rudder_cmd * 0.45 * dt, -PI, PI)
		var next_xz := cur + fwd2 * _speed_mps * dt
		var safe_xz := _push_point_out_obstacles(next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y

	# 4-point ocean wave buoyancy (heave, pitch, roll)
	var h_bow := 0.0; var h_stern := 0.0; var h_port := 0.0; var h_stbd := 0.0
	if _ocean_physics != null and _ocean_physics.has_method("sample_wave_height"):
		var pos2 := Vector2(global_position.x, global_position.z)
		var p_bow := pos2 + fwd2 * 30.0
		var p_st := pos2 - fwd2 * 30.0
		var p_pt := pos2 - right2 * HALF_BEAM_M
		var p_sb := pos2 + right2 * HALF_BEAM_M
		h_bow = float(_ocean_physics.sample_wave_height(p_bow.x, p_bow.y))
		h_stern = float(_ocean_physics.sample_wave_height(p_st.x, p_st.y))
		h_port = float(_ocean_physics.sample_wave_height(p_pt.x, p_pt.y))
		h_stbd = float(_ocean_physics.sample_wave_height(p_sb.x, p_sb.y))

	var target_heave: float = (h_bow + h_stern + h_port + h_stbd) * 0.25
	var target_pitch: float = clampf(atan2(h_bow - h_stern, 60.0) * 0.82, -0.14, 0.14)
	var heel_turn: float = _hydro.target_turn_heel_rad if _hydro != null else 0.0
	var target_roll: float = clampf(atan2(h_port - h_stbd, HALF_BEAM_M * 2.0) * 0.72 + heel_turn, -0.18, 0.18)

	_heave_y = lerpf(_heave_y, target_heave, clampf(dt * 3.8, 0.0, 1.0))
	_pitch_rad = lerpf(_pitch_rad, target_pitch, clampf(dt * 3.2, 0.0, 1.0))
	_roll_rad = lerpf(_roll_rad, target_roll, clampf(dt * 3.2, 0.0, 1.0))

	global_position.y = _heave_y
	rotation_order = EULER_ORDER_YXZ
	rotation = Vector3(_pitch_rad, _yaw, _roll_rad)


func _push_point_out_obstacles(next_xz: Vector2) -> Vector2:
	var p := next_xz
	# Keep outside Truong Sa Lon shoreline (deep draft OPV 1800)
	if _ocean_physics != null and _ocean_physics.has_method("get_normalized_island_t"):
		var t_isl: float = float(_ocean_physics.get_normalized_island_t(p.x, p.y))
		if t_isl < 1.24:
			var ic: Vector2 = _ocean_physics.ISLAND_CENTER
			var rel := p - ic
			if rel.length_squared() < 1.0:
				rel = Vector2(0.0, 1.0)
			var ang := atan2(rel.y, rel.x)
			var min_r: float = float(_ocean_physics.truong_sa_shore_radius(ang)) * 1.245
			p = ic + rel.normalized() * min_r

	# Piers, Causeways, SW Fishing Lock & Breakwaters (leaves Finger Pier 3 West slip X in [165..202] open!)
	var pier3_x0: float = 207.2 if _ap_phase == ApPhase.AP_BACK_IN_BERTH else 202.0
	p = _push_rect(p, 2.0, 256.0, -24.0, 16.0)       # Main Naval Pier Spine
	p = _push_rect(p, 126.0, 165.0, 6.0, 108.0)      # Finger Pier 2 + Kilo 183
	p = _push_rect(p, pier3_x0, 234.0, 6.0, 114.0)   # Finger Pier 3 concrete (leaves HALF_BEAM_M=6.85m clearance!)
	p = _push_rect(p, 248.0, 366.0, -20.0, 128.0)    # Zone B + Drydock + SE Breakwater
	p = _push_rect(p, 352.0, 426.0, -16.0, 156.0)    # HQ-179 Trestle & Outer Pier
	p = _push_rect(p, -2.0, 30.0, -118.0, -4.0)      # South Naval Causeway
	p = _push_rect(p, -120.0, -10.0, -58.0, -20.0)   # Mainland Port
	p = _push_rect(p, -26.9, 0.5, -46.5, -15.0)      # Mainland East Express Pier
	p = _push_rect(p, -300.0, -136.0, -146.0, -28.0) # SW Fishing Lock & West Breakwater

	# 6 Offshore Satellite Islands (OceanPhysics SAT_ISLAND_MASKS + HALF_BEAM_M + 35m safety margin)
	var sat_margin: float = HALF_BEAM_M + 35.0
	for isl: Vector4 in OceanPhysics.SAT_ISLAND_MASKS:
		if isl.z > 0.0 and isl.w > 0.0:
			p = _push_ellipse(p, Vector2(isl.x, isl.y), isl.z + sat_margin, isl.w + sat_margin)

	# DK1/15 Platform (1555, 1315), Oil Rig Dai Hung-TS, FSO Truong Sa-01 & SPM Buoy (>= 85m clearance)
	p = _push_circle(p, DK1_CENTER_XZ, 86.0)
	p = _push_circle(p, OceanPhysics.OIL_RIG_CENTER, 86.0)
	p = _push_circle(p, OceanPhysics.FSO_CENTER, 102.0)
	p = _push_circle(p, FSO_SPM_CENTER_XZ, 85.0)

	# Ship-to-ship separation via OceanPhysics (avoids CSB 8002, HQ-179, Kilo 636, PSV, etc.)
	if not _is_moored_at_berth and _ocean_physics != null and _ocean_physics.has_method("push_out_other_ships"):
		p = _ocean_physics.push_out_other_ships(VESSEL_ID, p, HALF_BEAM_M + 2.5)

	# Keep within 6800m outer archipelago ocean envelope
	if p.length() > 6800.0:
		p = p.normalized() * 6800.0
	return p


static func _push_circle(p: Vector2, center: Vector2, radius: float) -> Vector2:
	var rel := p - center
	var dist := rel.length()
	if dist < radius:
		var dir := (rel / dist) if dist > 0.001 else Vector2(-1.0, 0.0)
		return center + dir * radius
	return p


static func _push_ellipse(p: Vector2, center: Vector2, rx: float, rz: float) -> Vector2:
	var rel := p - center
	var nx := rel.x / rx
	var nz := rel.y / rz
	var d_sq := nx * nx + nz * nz
	if d_sq < 1.0:
		if d_sq < 0.00001:
			return center + Vector2(-rx, 0.0)
		var inv_d := 1.0 / sqrt(d_sq)
		return Vector2(center.x + rel.x * inv_d, center.y + rel.y * inv_d)
	return p


static func _push_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1:
		var dl := p.x - x0
		var dr := x1 - p.x
		var dn := p.y - z0
		var ds := z1 - p.y
		var m := minf(minf(dl, dr), minf(dn, ds))
		if m == dl:
			return Vector2(x0, p.y)
		elif m == dr:
			return Vector2(x1, p.y)
		elif m == dn:
			return Vector2(p.x, z0)
		return Vector2(p.x, z1)
	return p


func _sync_ocean_ship_footprint() -> void:
	if _ocean_physics != null and _ocean_physics.has_method("register_ship_footprint"):
		_ocean_physics.register_ship_footprint(
			VESSEL_ID,
			Vector2(global_position.x, global_position.z),
			Vector2(-sin(_yaw), -cos(_yaw)),
			41.5,
			HALF_BEAM_M
		)


# ==============================================================================
# VISUAL SUBSYSTEMS, FLAG WIND, RADARS, PROPS, WAKE & 4 CREW NPCS
# ==============================================================================

func _update_visual_subsystems(dt: float) -> void:
	# 1. Integrated Mast X/S-Band Radar Rotation
	for rad: Node3D in _radars:
		if rad != null and is_instance_valid(rad):
			rad.rotation.y = wrapf(rad.rotation.y + dt * 2.4, -PI, PI)

	# 2. Vietnam Flag Wind Shader Sync
	if _flag_mat != null and GameState != null:
		var wd := GameState.wind_dir_xz
		var ws := clampf(GameState.wind_strength + absf(_speed_mps) * 0.08, 0.25, 2.5)
		_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_DIR, Vector2(wd.x, wd.y))
		_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_STR, ws)

	# 3. Propellers & Rudders
	if _underwater_group != null and _underwater_group.visible:
		var prop_spin: float = (_speed_mps * 2.4 + (1.2 if absf(_speed_mps) > 0.2 else 0.0)) * dt
		for pr: Node3D in _propellers:
			if pr != null and is_instance_valid(pr):
				pr.rotation.z = wrapf(pr.rotation.z + prop_spin, -PI, PI)
		for ru: Node3D in _rudders:
			if ru != null and is_instance_valid(ru):
				ru.rotation.y = lerpf(ru.rotation.y, -_rudder * 0.52, clampf(dt * 6.0, 0.0, 1.0))

	# 4. Sea Axe Bow Wave & Curved Wake VFX
	var spd_abs := absf(_speed_mps)
	var active_moving := (not _is_moored_at_berth and spd_abs > 0.45)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	var drift_rad: float = _hydro.drift_angle_rad if _hydro != null else 0.0
	var prop_wash_pwr := maxf(_hydro.prop_wash_strength if _hydro != null else 0.0, clampf(spd_abs / MAX_FORWARD_MPS, 0.0, 1.0))
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		if active_moving:
			var slam_str := clampf(absf(_pitch_rad) * 4.5, 0.0, 1.0)
			_bow_wave_vfx.update_vfx(dt, _speed_mps, drift_rad, slam_str, true)
		else:
			_bow_wave_vfx.reset_vfx()
	if _curved_wake != null and is_instance_valid(_curved_wake):
		if active_moving:
			var stern_w := to_global(Vector3(0.0, 0.0, 41.5))
			_curved_wake.update_trail(dt, Vector2(stern_w.x, stern_w.z), fwd2, right2, _speed_mps, drift_rad, prop_wash_pwr, true)
		elif _curved_wake.visible:
			_curved_wake.clear_trail()

	# 5. Periodic LOD visibility for Crew & Underwater Drive Group (0 alloc)
	_lod_accum += dt
	if _lod_accum >= 0.25:
		_lod_accum = 0.0
		_sync_lod_visibility(false)

	# 6. Live Animation of 4 Coast Guard Crew NPCs (throttled when off-ship)
	_update_crew_animations(dt)


func _sync_lod_visibility(force: bool) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	var dist_sq := 999999.0
	if cam != null and is_instance_valid(cam):
		dist_sq = cam.global_position.distance_squared_to(global_position)
	if _deck_crew_group != null and is_instance_valid(_deck_crew_group):
		_deck_crew_group.visible = (_is_controlling and not _drone_remote_paused) or (dist_sq <= 75.0 * 75.0)
	if _underwater_group != null and is_instance_valid(_underwater_group):
		_underwater_group.visible = (not _is_moored_at_berth) and (dist_sq <= 95.0 * 95.0)
	if force and _mooring_rig != null and is_instance_valid(_mooring_rig):
		_mooring_rig.visible = _is_moored_at_berth


func _update_crew_animations(dt: float) -> void:
	if _crew_rigs.is_empty() or _deck_crew_group == null or not _deck_crew_group.visible:
		return
	_crew_anim_accum += dt
	var min_step: float = 0.033 if _is_controlling else 0.08
	if _crew_anim_accum < min_step:
		return
	var step_dt := _crew_anim_accum
	_crew_anim_accum = 0.0
	var blend := clampf(step_dt * 8.0, 0.14, 0.45)

	for i: int in range(_crew_rigs.size()):
		var entry: Dictionary = _crew_rigs[i]
		var rig: Dictionary = entry.get("rig", {}) as Dictionary
		if rig.is_empty():
			continue
		var role := str(entry.get("role", ""))
		var t_off := _anim_t + float(i) * 1.15
		match role:
			"helmsman":
				var pose := "steer_wheel" if absf(_speed_mps) > 0.35 else "idle"
				HumanoidRigHelper.apply_pose(rig, pose, t_off, 1.0, blend, 0.0, _rudder * 0.38, -0.04, _rudder * 0.60, 0.46, step_dt)
			"radar_operator":
				HumanoidRigHelper.apply_pose(rig, "type_radar", t_off, 1.0, blend, 0.0, sin(_anim_t * 0.62) * 0.20, -0.06, 0.0, 0.525, step_dt)
			"rescue_watch":
				HumanoidRigHelper.apply_pose(rig, "binoculars_look", t_off, 1.0, blend, 0.0, sin(_anim_t * 0.42) * 0.45, 0.02, 0.0, 0.46, step_dt)
			"deck_medic":
				var mpose := "doctor_exam" if is_busy_with_sar() else "idle"
				HumanoidRigHelper.apply_pose(rig, mpose, t_off, 1.0, blend, 0.0, sin(_anim_t * 0.50) * 0.25, -0.05, 0.0, 0.46, step_dt)


# ==============================================================================
# BOW NAVAL GUN & TWIN HANGAR-ROOF FIRE WATER CANNONS
# ==============================================================================

func fire_bow_gun() -> bool:
	if _gun_cooldown > 0.0 or _gun_muzzle == null:
		return false
	_gun_cooldown = GUN_COOLDOWN_S
	_gun_recoil_z = 0.36
	_gun_flash_timer = 0.08
	if _gun_flash_mi != null:
		_gun_flash_mi.visible = true
	var spawn_pos: Vector3 = _gun_muzzle.global_position
	var shoot_dir: Vector3 = -_gun_muzzle.global_transform.basis.z.normalized()
	_spawn_shell_from_pool(spawn_pos, shoot_dir * GUN_SHELL_SPEED)
	if _cannon_sfx_player != null and is_instance_valid(_cannon_sfx_player):
		_cannon_sfx_player.play()
	return true


func ai_fire_76mm_at(world_target: Vector3, target_vel: Vector3 = Vector3.ZERO) -> bool:
	# Compatible with FleetCommandManager ROE combat director!
	if _gun_yaw == null or _gun_pitch == null:
		return false
	var lead_t := clampf(global_position.distance_to(world_target) / GUN_SHELL_SPEED, 0.0, 2.5)
	var lead_target := world_target + target_vel * lead_t
	var loc_t := to_local(lead_target) - Vector3(0.0, 6.2, -26.2)
	var target_yaw := atan2(-loc_t.x, -loc_t.z)
	var horiz := sqrt(loc_t.x * loc_t.x + loc_t.z * loc_t.z)
	var target_pitch := clampf(atan2(loc_t.y, maxf(horiz, 1.0)), -0.14, 0.82)
	_gun_yaw.rotation.y = target_yaw
	_gun_pitch.rotation.x = target_pitch
	return fire_bow_gun()


func toggle_water_cannons() -> void:
	_water_cannon_on = not _water_cannon_on
	if _wc_mi_l != null:
		_wc_mi_l.visible = _water_cannon_on
	if _wc_mi_r != null:
		_wc_mi_r.visible = _water_cannon_on
	if _water_jet_player != null and is_instance_valid(_water_jet_player):
		if _water_cannon_on:
			if not _water_jet_player.playing:
				_water_jet_player.play()
		else:
			_water_jet_player.stop()
	vessel_announcement.emit("[CSB 8005] %s hệ thống 2 vòi rồng chữa cháy cao áp trên nóc hangar!" % ("Đã bật" if _water_cannon_on else "Đã tắt"))


func _spawn_shell_from_pool(pos: Vector3, vel: Vector3) -> void:
	for s: Dictionary in _shell_pool:
		if not bool(s["active"]):
			s["active"] = true
			s["pos"] = pos
			s["vel"] = vel
			s["life"] = 4.5
			var n: MeshInstance3D = s["node"] as MeshInstance3D
			n.global_position = pos
			n.visible = true
			return


func _update_weapons_and_water_cannons(dt: float) -> void:
	if _gun_cooldown > 0.0:
		_gun_cooldown = maxf(0.0, _gun_cooldown - dt)
	if _gun_flash_timer > 0.0:
		_gun_flash_timer -= dt
		if _gun_flash_timer <= 0.0 and _gun_flash_mi != null:
			_gun_flash_mi.visible = false
	if _gun_recoil_z > 0.001 and _gun_barrel != null:
		_gun_recoil_z = move_toward(_gun_recoil_z, 0.0, dt * 1.4)
		_gun_barrel.position.z = _gun_recoil_z

	# Smooth bow gun & water cannon tracking toward active camera aim when player controls vessel
	if _is_controlling and not _drone_remote_paused and _gun_yaw != null and _gun_pitch != null:
		var aim_cam: Camera3D = _get_active_camera()
		if aim_cam != null:
			var aim_world := aim_cam.global_position - aim_cam.global_transform.basis.z * 260.0
			var loc_a := to_local(aim_world) - Vector3(0.0, 6.2, -26.2)
			var tyaw := clampf(atan2(-loc_a.x, -loc_a.z), -2.25, 2.25)
			var horiz := sqrt(loc_a.x * loc_a.x + loc_a.z * loc_a.z)
			var tpitch := clampf(atan2(loc_a.y, maxf(horiz, 1.0)), -0.14, 0.72)
			_gun_yaw.rotation.y = lerp_angle(_gun_yaw.rotation.y, tyaw, clampf(dt * 4.5, 0.0, 1.0))
			_gun_pitch.rotation.x = lerpf(_gun_pitch.rotation.x, tpitch, clampf(dt * 4.5, 0.0, 1.0))
			if _water_cannon_on:
				var wc_y := clampf(tyaw, -1.65, 1.65)
				var wc_p := clampf(tpitch + 0.14, 0.05, 0.55)
				if _wc_left_yaw != null:
					_wc_left_yaw.rotation.y = lerp_angle(_wc_left_yaw.rotation.y, wc_y, clampf(dt * 5.0, 0.0, 1.0))
				if _wc_left_pitch != null:
					_wc_left_pitch.rotation.x = lerpf(_wc_left_pitch.rotation.x, wc_p, clampf(dt * 5.0, 0.0, 1.0))
				if _wc_right_yaw != null:
					_wc_right_yaw.rotation.y = lerp_angle(_wc_right_yaw.rotation.y, wc_y, clampf(dt * 5.0, 0.0, 1.0))
				if _wc_right_pitch != null:
					_wc_right_pitch.rotation.x = lerpf(_wc_right_pitch.rotation.x, wc_p, clampf(dt * 5.0, 0.0, 1.0))

	# Step shell tracers
	for s: Dictionary in _shell_pool:
		if not bool(s["active"]):
			continue
		var life: float = float(s["life"]) - dt
		var vel: Vector3 = (s["vel"] as Vector3) + Vector3(0.0, -9.81 * dt, 0.0)
		var pos: Vector3 = (s["pos"] as Vector3) + vel * dt
		if life <= 0.0 or pos.y <= 0.0:
			s["active"] = false
			(s["node"] as MeshInstance3D).visible = false
		else:
			s["life"] = life
			s["vel"] = vel
			s["pos"] = pos
			(s["node"] as MeshInstance3D).global_position = pos

	# Rebuild parabolic water cannon ribbons while active
	if _water_cannon_on:
		if _wc_mesh_l != null and _wc_left_nozzle != null:
			_rebuild_water_stream(_wc_mesh_l, _wc_left_nozzle)
		if _wc_mesh_r != null and _wc_right_nozzle != null:
			_rebuild_water_stream(_wc_mesh_r, _wc_right_nozzle)


func _rebuild_water_stream(im: ImmediateMesh, nozzle: Node3D) -> void:
	im.clear_surfaces()
	var origin: Vector3 = nozzle.global_position
	var fwd: Vector3 = -nozzle.global_transform.basis.z.normalized()
	var vel0: Vector3 = fwd * WC_SPEED + _world_vel
	var right: Vector3 = nozzle.global_transform.basis.x.normalized()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in range(WC_SEGMENTS + 1):
		var t: float = float(i) * 0.14
		var pt: Vector3 = origin + vel0 * t + Vector3(0.0, -0.5 * WC_GRAVITY * t * t, 0.0)
		var w: float = 0.12 + float(i) * 0.055
		im.surface_add_vertex(pt - right * w)
		im.surface_add_vertex(pt + right * w)
		if pt.y < 0.0:
			break
	im.surface_end()


# ==============================================================================
# ZERO-DRIFT ONBOARD WALK MODE & 360 CAMERAS
# ==============================================================================

func _step_onboard_walk(dt: float) -> void:
	if _game_state != null and bool(_game_state.call("is_gameplay_input_blocked")):
		return
	var in_x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var in_z := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if absf(in_x) < 0.01 and absf(in_z) < 0.01:
		in_x = _touch_move.x
		in_z = _touch_move.y
	var move_2d := Vector2(in_x, in_z)
	if move_2d.length_squared() > 1.0:
		move_2d = move_2d.normalized()

	var shift_held := Input.is_key_pressed(KEY_SHIFT)
	_is_sprinting_now = (shift_held or _touch_sprint_active) and move_2d.length_squared() > 0.05
	var spd := WALK_SPEED * (WALK_SPRINT_MULT if _is_sprinting_now else 1.0)
	if move_2d.length_squared() > 0.002:
		var fwd := Vector3(-sin(_onboard_local_yaw), 0.0, -cos(_onboard_local_yaw))
		var right := Vector3(cos(_onboard_local_yaw), 0.0, -sin(_onboard_local_yaw))
		var delta_loc := (fwd * (-move_2d.y) + right * move_2d.x) * spd * dt
		var cand := _onboard_local_pos + delta_loc
		_onboard_local_pos = _clamp_onboard_walk_pos(cand)
		_walk_bob_t += dt * (11.0 if _is_sprinting_now else 7.8)


func _clamp_onboard_walk_pos(p: Vector3) -> Vector3:
	# Smooth multi-deck walkable envelope covering Bridge (Y=11.40), Stairs, Upper Deck (8.80), Main Walkways, Foredeck & Open Helideck (4.65)!
	var x := clampf(p.x, -6.50, 6.50)
	var z := clampf(p.z, -38.50, 39.50)
	var y := p.y

	# 1. On Bridge Deck & Bridge Wings (Y >= 10.2)
	if y >= 10.2:
		if z > -2.1 and z <= 1.8 and absf(x) <= 0.90:
			# Descending Aft Bridge Stairway (Z=-1.8 -> +1.65)
			var u := clampf((z + 1.8) / 3.45, 0.0, 1.0)
			return Vector3(clampf(x, -0.72, 0.72), lerpf(11.40, 8.80, u), z)
		if z >= -9.4 and z <= -6.4:
			x = clampf(x, -6.45, 6.45) # Bridge Wings open to full beam!
		else:
			x = clampf(x, -3.95, 3.95)
		z = clampf(z, -10.85, -1.75)
		return Vector3(x, 11.40, z)

	# 2. On Upper Deck, Port Stair 1 Catwalk Landing Bridge & Open-Air Stair 2 (7.2 <= Y < 10.2)
	if y >= 7.2:
		if z >= -1.85 and z <= 1.75 and absf(x) <= 0.88:
			var u := clampf((1.75 - z) / 3.60, 0.0, 1.0)
			return Vector3(clampf(x, -0.72, 0.72), lerpf(8.80, 11.40, u), z)
		# Stair 1 Top Catwalk Landing Bridge (Z in [+1.45..+5.70]): seamless walk from Stair 1 top (Z=+5.60) onto Upper Deck (Z=+1.45..+2.20)!
		if x < -4.55 and z >= 1.45 and z <= 2.35:
			return Vector3(clampf(x, -6.00, -4.55), 8.80, clampf(z, 1.48, 2.30))
		if x <= -4.95 and z > 2.35 and z <= 5.70:
			return Vector3(clampf(x, -6.00, -5.08), 8.80, z)
		if x <= -4.95 and z > 5.70 and z <= 10.55:
			# Descending Port Exterior Stairway #1 (Z=+5.60, Y=8.80 -> Z=+10.40, Y=4.65)
			var u := clampf((z - 5.60) / 4.80, 0.0, 1.0)
			return Vector3(clampf(x, -6.00, -5.08), lerpf(8.80, 4.65, u), z)
		var ux := clampf(x, -4.55, 4.55)
		var uz := clampf(z, -16.60, 2.20)
		# Walk cleanly around recessed Tier 2 solid cabin (X in [-3.45..+3.45], Z in [-12.85..-1.75])
		if absf(ux) < 3.45 and uz > -12.85 and uz < -1.75:
			var d_side := 3.45 - absf(ux)
			var d_aft := -1.75 - uz
			var d_fwd := uz - (-12.85)
			if d_side <= d_aft and d_side <= d_fwd:
				ux = -3.45 if ux < 0.0 else 3.45
			elif d_aft <= d_fwd:
				uz = -1.75
			else:
				uz = -12.85
		return Vector3(ux, 8.80, uz)

	# 3. Main Deck, Foredeck & Open Aft Helideck (Y < 7.2)
	# Relocated Port Exterior Stair #1 (Z=+10.40, Y=4.65 -> Z=+5.60, Y=8.80); boarding gate Z=+-0.50 stays strictly at Y=4.65m!
	if x <= -4.95 and z >= 5.55 and z <= 10.55 and p.y >= 4.55 and (_onboard_local_pos.y > 4.95 or _onboard_local_pos.z > z):
		var u := clampf((10.40 - z) / 4.80, 0.0, 1.0)
		return Vector3(clampf(x, -6.00, -5.08), lerpf(4.65, 8.80, u), z)

	# Open Aft Helideck (Z >= 18.0): full open landing area with dynamic EC-225 hull collision push-out!
	if z >= 18.0:
		var max_hx: float = lerpf(6.10, 5.20, clampf((z - 18.0) / 22.0, 0.0, 1.0))
		var h_pos := Vector3(clampf(x, -max_hx, max_hx), 4.65, clampf(z, 18.0, 39.2))
		h_pos = _push_out_docked_ec225(h_pos)
		var max_hx2: float = lerpf(6.10, 5.20, clampf((h_pos.z - 18.0) / 22.0, 0.0, 1.0))
		return Vector3(clampf(h_pos.x, -max_hx2, max_hx2), 4.65, clampf(h_pos.z, 18.0, 39.2))

	# Sea Axe Foredeck (Z <= -18.8)
	if z <= -18.8:
		var max_fx: float = lerpf(5.45, 0.90, clampf((-18.8 - z) / 20.0, 0.0, 1.0))
		var fy: float = lerpf(4.78, 5.36, clampf((-18.8 - z) / 20.0, 0.0, 1.0))
		return Vector3(clampf(x, -max_fx, max_fx), fy, clampf(z, -38.0, -18.8))

	# Midships Side Walkways around faceted stealth superstructure (X in [-6.5..-5.35] or [+5.35..+6.5])
	if x < 0.0:
		x = clampf(x, -6.45, -5.35)
	else:
		x = clampf(x, 5.35, 6.45)
	return Vector3(x, 4.65, z)


func _get_ec225_node() -> Node3D:
	if _cached_ec225 != null and is_instance_valid(_cached_ec225):
		return _cached_ec225
	if _anim_t < _ec225_next_scan_t:
		return null
	_ec225_next_scan_t = _anim_t + 1.5
	var tree := get_tree()
	if tree == null:
		return null
	for n: Node in tree.get_nodes_in_group("interactable_vehicles"):
		if n is HelicopterEC225:
			_cached_ec225 = n as Node3D
			return _cached_ec225
	return null


func _push_out_docked_ec225(cand: Vector3) -> Vector3:
	var ec225 := _get_ec225_node()
	if ec225 == null or not is_instance_valid(ec225):
		return cand
	var heli_loc := to_local(ec225.global_position)
	if heli_loc.z < 18.0 or heli_loc.z > 41.0 or heli_loc.y < 3.8 or heli_loc.y > 8.6 or absf(heli_loc.x) > 7.5:
		return cand
	var cand_w := to_global(cand)
	var h_loc := ec225.to_local(cand_w)
	# Cabin + nose + main gear sponsons: |x| <= 2.35, z in [-6.85 .. +3.25]; tail boom: |x| <= 1.25, z in [+3.25 .. +8.45]
	var bx: float = 2.35 if h_loc.z <= 3.25 else 1.25
	var z_min: float = -6.85
	var z_max: float = 8.45
	if absf(h_loc.x) < bx and h_loc.z > z_min and h_loc.z < z_max:
		var d_left := h_loc.x - (-bx)
		var d_right := bx - h_loc.x
		var d_fwd := h_loc.z - z_min
		var d_aft := z_max - h_loc.z
		var m := minf(minf(d_left, d_right), minf(d_fwd, d_aft))
		if m == d_left:
			h_loc.x = -bx
		elif m == d_right:
			h_loc.x = bx
		elif m == d_fwd:
			h_loc.z = z_min
		else:
			h_loc.z = z_max
		var pushed_loc := to_local(ec225.to_global(h_loc))
		return Vector3(pushed_loc.x, cand.y, pushed_loc.z)
	return cand


func _sync_player_onboard_transform() -> void:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return
	if _camera_mode == 2:
		_player_ref.global_transform = self.global_transform * Transform3D(Basis(Vector3.UP, _onboard_local_yaw), _onboard_local_pos)
	else:
		_player_ref.global_transform = self.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 11.40, -10.10))


func _update_cameras(dt: float) -> void:
	if _binoculars_active and _bino_cam != null:
		_bino_cam.global_position = get_binoculars_anchor_world_pos()
		_bino_cam.global_rotation = Vector3(_bino_pitch, _bino_yaw, 0.0)
		return
	if _camera_mode == 0 and _chase_pivot != null and _chase_cam != null:
		_cam_follow_yaw = lerp_angle(_cam_follow_yaw, _yaw, clampf(dt * 3.0, 0.0, 1.0))
		_chase_pivot.global_rotation = Vector3(0.0, _cam_follow_yaw + _orbit_yaw, 0.0)
		var horiz := cos(_orbit_pitch) * _orbit_dist
		var vert := -sin(_orbit_pitch) * _orbit_dist
		_chase_cam.position = Vector3(0.0, maxf(4.5, vert + 9.0), horiz)
		_chase_cam.look_at(_chase_pivot.global_position + Vector3(0.0, 2.0, 0.0), Vector3.UP)
	elif _camera_mode == 1 and _bridge_cam != null:
		_bridge_cam.rotation = Vector3(_bridge_look_pitch, _bridge_look_yaw, 0.0)
	elif _camera_mode == 2 and _walk_cam != null:
		var bob := sin(_walk_bob_t) * 0.04 if _walk_bob_t > 0.0 else 0.0
		_walk_cam.position = _onboard_local_pos + Vector3(0.0, WALK_EYE_HEIGHT + bob, 0.0)
		_walk_cam.rotation = Vector3(_onboard_local_pitch, _onboard_local_yaw, 0.0)


func _get_active_camera() -> Camera3D:
	if _binoculars_active and _bino_cam != null:
		return _bino_cam
	if _camera_mode == 1:
		return _bridge_cam
	if _camera_mode == 2:
		return _walk_cam
	return _chase_cam


func _refresh_active_camera() -> void:
	if not _is_controlling or _drone_remote_paused:
		for c: Camera3D in [_chase_cam, _bridge_cam, _walk_cam, _bino_cam]:
			if c != null:
				c.current = false
		return
	if _chase_cam != null:
		_chase_cam.current = (not _binoculars_active and _camera_mode == 0)
	if _bridge_cam != null:
		_bridge_cam.current = (not _binoculars_active and _camera_mode == 1)
	if _walk_cam != null:
		_walk_cam.current = (not _binoculars_active and _camera_mode == 2)
	if _bino_cam != null:
		_bino_cam.current = _binoculars_active


# ==============================================================================
# INPUT & TOUCH HANDLERS
# ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if not _is_controlling or _drone_remote_paused:
		return
	if _game_state != null and bool(_game_state.call("is_gameplay_input_blocked")):
		if _rmb_looking:
			_rmb_looking = false
			_game_state.call("release_mouse_capture")
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			elif _game_state != null:
				_game_state.call("release_mouse_capture")
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and _camera_mode == 0:
			_orbit_dist = clampf(_orbit_dist - 5.0, 34.0, 118.0)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and _camera_mode == 0:
			_orbit_dist = clampf(_orbit_dist + 5.0, 34.0, 118.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		var sens: float = float(_game_state.touch_sensitivity) if _game_state != null else 1.0
		set_touch_input(_touch_move, mm.relative * sens)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_controlling or _drone_remote_paused:
		return
	if _game_state != null and bool(_game_state.call("is_gameplay_input_blocked")):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_V:
				trigger_action("cam")
				get_viewport().set_input_as_handled()
			KEY_SPACE:
				trigger_action("fire_76mm")
				get_viewport().set_input_as_handled()
			KEY_Q:
				trigger_action("water_cannon")
				get_viewport().set_input_as_handled()


func _handle_onboard_walk_interact() -> void:
	# Check context points: Bridge Helm, Gangway (when moored), RHIB Davit Panel
	if _onboard_local_pos.y >= 10.5 and _onboard_local_pos.distance_to(Vector3(0.0, 11.40, -10.2)) < 3.6:
		_camera_mode = 1
		_refresh_active_camera()
		walk_mode_changed.emit(false)
		vessel_announcement.emit("[CSB 8005] Vào vị trí Đài Chỉ Huy Kính 360°!")
		return
	if _onboard_local_pos.distance_to(Vector3(5.40, 4.65, 4.25)) < 4.5:
		port_davit_panel_requested.emit()
		return
	if _is_moored_at_berth and _onboard_local_pos.distance_to(Vector3(-5.90, 4.65, -0.50)) < 4.2:
		disembark_requested.emit()
		return


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	_touch_move = move_vec.limit_length(1.0)
	if look_delta.length_squared() > 0.0001:
		if _binoculars_active:
			set_binoculars_look_delta(look_delta)
			return
		if _camera_mode == 0:
			_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * 0.0052, -PI, PI)
			_orbit_pitch = clampf(_orbit_pitch - look_delta.y * 0.0042, -0.68, 0.16)
		elif _camera_mode == 1:
			_bridge_look_yaw = wrapf(_bridge_look_yaw - look_delta.x * 0.0048, -PI, PI)
			_bridge_look_pitch = clampf(_bridge_look_pitch - look_delta.y * 0.0040, -0.45, 0.45)
		elif _camera_mode == 2:
			_onboard_local_yaw = wrapf(_onboard_local_yaw - look_delta.x * 0.0052, -PI, PI)
			_onboard_local_pitch = clampf(_onboard_local_pitch - look_delta.y * 0.0046, -1.10, 1.05)


func set_throttle_override(val: float) -> void:
	_use_throttle_override = true
	_throttle_override = clampf(val, -1.0, 1.0)
	if absf(val) > 0.05 and autopilot_mission:
		autopilot_mission = false
		_ap_phase = ApPhase.AP_IDLE
		_ap_mode = ""
		_ap_label = "Tự Lái Thủ Công"


func set_touch_rudder(val: float) -> void:
	_touch_rudder = clampf(val, -1.0, 1.0)


func set_touch_sprint_active(active: bool) -> void:
	_touch_sprint_active = active


func set_touch_sprint(active: bool) -> void:
	_touch_sprint_active = active and _is_controlling and not _drone_remote_paused


func is_sprinting() -> bool:
	return _is_sprinting_now and _camera_mode == 2


func set_look_sensitivity_mult(mult: float) -> void:
	_look_sens_mult = clampf(mult, 0.05, 2.0)


func is_binoculars_active() -> bool:
	return _binoculars_active


func toggle_touch_sprint() -> bool:
	_touch_sprint_active = not _touch_sprint_active
	return _touch_sprint_active


func is_touch_sprint_active() -> bool:
	return _touch_sprint_active


func is_onboard_walk_active() -> bool:
	return _is_controlling and not _drone_remote_paused and _camera_mode == 2


func is_walking_onboard() -> bool:
	return is_onboard_walk_active()


func is_rth_active() -> bool:
	return autopilot_mission and _ap_mode == "return"


# ==============================================================================
# HUD CONNECTION & ACTIONS (COMPATIBLE WITH CSB8002HUD)
# ==============================================================================

func set_hud(hud: Node) -> void:
	if hud == null:
		disconnect_hud(_hud_ref)
	else:
		connect_hud(hud)


func connect_hud(hud: Node) -> void:
	disconnect_hud(_hud_ref)
	_hud_ref = hud
	if _hud_ref == null or not is_instance_valid(_hud_ref):
		return
	if _hud_ref.has_signal("action_pressed") and not _hud_ref.is_connected("action_pressed", trigger_action):
		_hud_ref.connect("action_pressed", trigger_action)
	if _hud_ref.has_signal("throttle_selected") and not _hud_ref.is_connected("throttle_selected", set_throttle_override):
		_hud_ref.connect("throttle_selected", set_throttle_override)
	if _hud_ref.has_signal("rudder_changed") and not _hud_ref.is_connected("rudder_changed", set_touch_rudder):
		_hud_ref.connect("rudder_changed", set_touch_rudder)


func disconnect_hud(hud: Node) -> void:
	if hud == null or not is_instance_valid(hud):
		return
	if hud.has_signal("action_pressed") and hud.is_connected("action_pressed", trigger_action):
		hud.disconnect("action_pressed", trigger_action)
	if hud.has_signal("throttle_selected") and hud.is_connected("throttle_selected", set_throttle_override):
		hud.disconnect("throttle_selected", set_throttle_override)
	if hud.has_signal("rudder_changed") and hud.is_connected("rudder_changed", set_touch_rudder):
		hud.disconnect("rudder_changed", set_touch_rudder)
	if _hud_ref == hud:
		_hud_ref = null


func trigger_action(action_id: String) -> void:
	match action_id:
		"cam", "toggle_cam":
			var was_walk := (_camera_mode == 2)
			_camera_mode = (_camera_mode + 1) % 3
			_refresh_active_camera()
			if was_walk != (_camera_mode == 2):
				walk_mode_changed.emit(_camera_mode == 2)
			var c_names: Array[String] = ["Camera 360° Theo Tàu", "Đài Chỉ Huy Kính 360°", "Đi Bộ Tự Do Trên Boong"]
			vessel_announcement.emit("[CSB 8005] Góc nhìn: %s" % c_names[_camera_mode])
		"walk_toggle", "toggle_walk", "walk_mode":
			_camera_mode = 0 if _camera_mode == 2 else 2
			_refresh_active_camera()
			walk_mode_changed.emit(_camera_mode == 2)
			vessel_announcement.emit("[CSB 8005] %s" % ("Chế độ Đi Bộ Tự Do trên boong Damen OPV 1800!" if _camera_mode == 2 else "Quay về góc nhìn điều khiển tàu CSB 8005."))
		"fire_76mm", "fire_primary", "autocannon", "fire_23mm":
			fire_bow_gun()
		"water_cannon", "wc_toggle_both":
			toggle_water_cannons()
		"horn":
			if _audio_mgr != null and _audio_mgr.has_method("play_ship_horn"):
				_audio_mgr.call("play_ship_horn")
			vessel_announcement.emit("[CSB 8005] Còi tàu Cảnh Sát Biển vang rền trên mặt biển Trường Sa!")
		"rhib_davit", "port_davit", "toggle_port_davit", "port_davit_panel":
			port_davit_panel_requested.emit()
		"autopilot", "autopilot_cycle":
			if not autopilot_mission:
				command_patrol()
			elif _ap_mode == "patrol":
				command_dk1()
			elif _ap_mode == "dk1":
				command_rescue()
			elif _ap_mode == "rescue":
				command_return_port(false)
			else:
				command_stop_at_sea()
		"ap_patrol", "autopilot_patrol":
			command_patrol()
		"ap_dk1", "autopilot_dk1":
			command_dk1()
		"ap_rescue", "autopilot_rescue":
			command_rescue()
		"ap_return", "autopilot_return", "return_berth":
			command_return_port(false)
		"ap_stop", "autopilot_stop":
			command_stop_at_sea()
		"ap_gps", "gps_auto", "autopilot_gps":
			if autopilot_mission and _ap_mode == "gps":
				command_stop_at_sea()
			elif _game_state != null and bool(_game_state.gps_active):
				var gp: Vector3 = _game_state.gps_target
				var glbl: String = str(_game_state.gps_label) if not str(_game_state.gps_label).is_empty() else "Điểm GPS"
				command_gps_route(Vector2(gp.x, gp.z), glbl)
			else:
				gps_pin_needed.emit()
				vessel_announcement.emit("[CSB 8005] Chưa có điểm GPS! Hãy chọn tọa độ trên Bản Đồ ECDIS.")
		"throttle_full":
			set_throttle_override(1.0)
		"throttle_half":
			set_throttle_override(0.55)
		"throttle_stop":
			set_throttle_override(0.0)
		"throttle_rev":
			set_throttle_override(-0.55)
		"onboard_interact":
			_handle_onboard_walk_interact()
		"disembark", "exit", "onboard_disembark":
			disembark_requested.emit()
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("update_telemetry"):
		_hud_ref.call("update_telemetry", get_vessel_telemetry_dict())


# ==============================================================================
# SHARED VEHICLE CONTRACT, BINOCULARS, FLYCAM & TELEMETRY
# ==============================================================================

func get_vehicle_hud_kind() -> String:
	return "csb8002"


func get_interact_prompt() -> String:
	return "[E] Lên Tàu CSB 8005 · Damen OPV 1800"


func get_interact_world_pos() -> Vector3:
	return PIER_INTERACT_POS if _is_moored_at_berth else (global_position + Vector3(0.0, 4.65, 0.0))


func get_interact_radius() -> float:
	return 11.5 if _is_moored_at_berth else 48.0


func is_player_in_boarding_zone(world_pos: Vector3) -> bool:
	if _is_moored_at_berth:
		return world_pos.distance_squared_to(PIER_INTERACT_POS) <= 11.5 * 11.5
	var loc := to_local(world_pos)
	return absf(loc.x) <= 13.0 and absf(loc.z) <= 44.0 and loc.y >= -2.5 and loc.y <= 15.0


func get_boarding_distance_sq(world_pos: Vector3) -> float:
	if _is_moored_at_berth:
		return world_pos.distance_squared_to(PIER_INTERACT_POS)
	return world_pos.distance_squared_to(global_position + Vector3(0.0, 4.65, 0.0))


func enter_vehicle(player: Node3D, initial_cam_mode: int = 0) -> void:
	if is_busy_with_sar():
		abort_maritime_sar(false)
	_player_ref = player
	_is_controlling = true
	_drone_remote_paused = false
	_camera_mode = clampi(initial_cam_mode, 0, 2)
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_touch_sprint_active = false
	_onboard_local_pos = Vector3(0.0, 11.40, -7.20)
	_onboard_local_yaw = 0.0
	_onboard_local_pitch = -0.04
	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()
	_sync_lod_visibility(true)
	_sync_player_onboard_transform()
	_refresh_active_camera()
	vessel_announcement.emit("[CSB 8005] Thủ Trưởng đã lên tàu tuần tra Damen OPV 1800 CSB 8005! [V] Đổi góc nhìn/Đi bộ · [Space] Pháo mũi · [Q] Vòi rồng.")


func board_from_rhib_hoist(player: Node3D) -> void:
	enter_vehicle(player, 2)
	_onboard_local_pos = Vector3(5.65, 4.65, 4.60)
	_onboard_local_yaw = PI * 0.5
	_onboard_local_pitch = -0.04
	_sync_player_onboard_transform()
	_update_cameras(0.016)
	walk_mode_changed.emit(true)
	vessel_announcement.emit("[CSB 8005] Đã cẩu xuồng CSB 8005-01 lên boong! Thủ Trưởng đứng cạnh bảng điều khiển cần cẩu (Chế độ Đi Bộ).")


func enter_onboard_walk_from_helideck(player_node: Node3D, world_pos: Vector3) -> bool:
	if player_node == null or not is_instance_valid(player_node):
		return false
	if is_busy_with_sar():
		abort_maritime_sar(false)
	_player_ref = player_node
	_is_controlling = true
	_drone_remote_paused = false
	_camera_mode = 2
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_touch_sprint_active = false
	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()
	var loc := to_local(world_pos)
	loc.y = 4.65
	loc.z = clampf(loc.z, 18.2, 38.8)
	loc.x = clampf(loc.x, -5.6, 5.6)
	_onboard_local_pos = _clamp_onboard_walk_pos(loc)
	_onboard_local_yaw = 0.0
	_onboard_local_pitch = -0.04
	_sync_lod_visibility(true)
	_sync_player_onboard_transform()
	_update_cameras(0.016)
	_refresh_active_camera()
	walk_mode_changed.emit(true)
	vessel_announcement.emit("[CSB 8005] Thủ Trưởng đã xuống sân đáp trực thăng CSB 8005 (Chế độ Đi Bộ Trên Tàu)!")
	return true


func exit_vehicle() -> Vector3:
	_is_controlling = false
	_drone_remote_paused = false
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_touch_sprint_active = false
	if _binoculars_active:
		set_binoculars_view(false)
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	_refresh_active_camera()
	if _prev_camera != null and is_instance_valid(_prev_camera):
		_prev_camera.current = true
	_prev_camera = null
	_player_ref = null
	if _is_moored_at_berth:
		return PIER_EXIT_POS
	# At sea: place Commander safely in water beside port waist to swim
	var side_w := to_global(Vector3(-HALF_BEAM_M - 3.6, 0.0, 0.0))
	var wy: float = float(_ocean_physics.sample_wave_height(side_w.x, side_w.z)) if _ocean_physics != null else 0.0
	return Vector3(side_w.x, wy - 0.55, side_w.z)


func is_player_controlling() -> bool:
	return _is_controlling


func is_moored() -> bool:
	return _is_moored_at_berth


func get_speed_mps() -> float:
	return _speed_mps


func get_world_velocity() -> Vector3:
	return _world_vel


func get_heading_deg() -> int:
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	return int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360


func get_autopilot_mode() -> String:
	return _ap_mode


func get_autopilot_label() -> String:
	return _sar_stage_label if is_busy_with_sar() else _ap_label


func get_active_route_xz() -> PackedVector2Array:
	if not autopilot_mission or _ap_waypoints.is_empty():
		if not _active_route_cache.is_empty():
			_active_route_cache.resize(0)
		return _active_route_cache
	var start_i := clampi(_ap_wp_idx, 0, _ap_waypoints.size() - 1)
	var cnt := _ap_waypoints.size() - start_i
	if _active_route_cache.size() != cnt:
		_active_route_cache.resize(cnt)
	for i: int in range(cnt):
		_active_route_cache[i] = _ap_waypoints[start_i + i]
	return _active_route_cache


func get_fleet_status_dict() -> Dictionary:
	return {
		"id": VESSEL_ID,
		"name": "CSB 8005",
		"pos": Vector2(global_position.x, global_position.z),
		"yaw": _yaw,
		"heading": get_heading_deg(),
		"speed_mps": _speed_mps,
		"speed_kmh": absf(_speed_mps) * GameState.MPS_TO_KMH,
		"moored": _is_moored_at_berth,
		"autopilot": autopilot_mission,
		"mode": _ap_mode,
		"label": get_autopilot_label(),
		"sar_busy": is_busy_with_sar(),
	}


func get_vessel_telemetry_dict() -> Dictionary:
	return get_hud_telemetry_dict()


func get_hud_telemetry() -> String:
	var tel := get_hud_telemetry_dict()
	return "CSB 8005 · DAMEN OPV 1800 | %.1f km/h | HDG %03d° | %s" % [
		float(tel["speed_kmh"]),
		int(tel["heading"]),
		str(tel["mission_label"]),
	]


func get_hud_telemetry_dict() -> Dictionary:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	var water_depth_m: float = float(_ocean_physics.sample_seabed_depth(global_position.x, global_position.z)) if _has_seabed_depth else 14.0
	var ukc_m: float = float(_ocean_physics.sample_under_keel_clearance(global_position.x, global_position.z, DRAFT_M)) if _has_ukc else maxf(0.0, water_depth_m - DRAFT_M)
	var spd_norm := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var onboard_prompt := ""
	var onboard_action := ""
	if _camera_mode == 2:
		if _onboard_local_pos.y >= 10.5 and _onboard_local_pos.distance_to(Vector3(0.0, 11.40, -10.2)) < 3.6:
			onboard_prompt = "[E] Vào Đài Chỉ Huy Kính 360°"
			onboard_action = "onboard_interact"
		elif _onboard_local_pos.distance_to(Vector3(5.40, 4.65, 4.25)) < 4.5:
			onboard_prompt = "[E] Bảng Điều Khiển Cần Cẩu RHIB CSB 8005-01"
			onboard_action = "port_davit_panel"
		elif _is_moored_at_berth and _onboard_local_pos.distance_to(Vector3(-5.90, 4.65, -0.50)) < 4.2:
			onboard_prompt = "[E] Rời Tàu Lên Cầu Cảng 3 Tây"
			onboard_action = "onboard_disembark"
	_telemetry_cache["vessel_id"] = VESSEL_ID
	_telemetry_cache["vessel_title"] = "CSB 8005"
	_telemetry_cache["vessel_subtitle"] = "DAMEN OPV 1800"
	_telemetry_cache["has_ship_heli"] = false
	_telemetry_cache["has_rope_ladder"] = false
	_telemetry_cache["has_interior_rooms"] = false
	_telemetry_cache["rhib_callsign"] = "CSB 8005-01"
	_telemetry_cache["speed_kmh"] = spd_kmh
	_telemetry_cache["speed_mps"] = _speed_mps
	_telemetry_cache["heading"] = get_heading_deg()
	_telemetry_cache["rudder"] = _rudder
	_telemetry_cache["heel_deg"] = rad_to_deg(_roll_rad)
	_telemetry_cache["drift_deg"] = _hydro.get_drift_deg() if (_hydro != null and not _is_moored_at_berth) else 0.0
	_telemetry_cache["yaw_rate_dps"] = _hydro.get_yaw_rate_dps() if (_hydro != null and not _is_moored_at_berth) else 0.0
	_telemetry_cache["throttle"] = _throttle_override if _use_throttle_override else clampf(_speed_mps / maxf(MAX_FORWARD_MPS, 1.0), -1.0, 1.0)
	_telemetry_cache["water_depth_m"] = water_depth_m
	_telemetry_cache["ukc_m"] = ukc_m
	_telemetry_cache["draft_m"] = DRAFT_M
	_telemetry_cache["moored"] = _is_moored_at_berth
	_telemetry_cache["cam_mode"] = _camera_mode
	_telemetry_cache["camera_mode"] = _camera_mode
	_telemetry_cache["walking_onboard"] = (_camera_mode == 2)
	_telemetry_cache["walk_mode"] = (_camera_mode == 2)
	_telemetry_cache["cic_station"] = ""
	_telemetry_cache["autopilot"] = autopilot_mission
	_telemetry_cache["autopilot_active"] = autopilot_mission
	_telemetry_cache["autopilot_mode"] = _ap_mode
	_telemetry_cache["ap_mode"] = _ap_mode
	_telemetry_cache["ap_label"] = get_autopilot_label()
	_telemetry_cache["xo_temp_hold"] = false
	_telemetry_cache["drone_remote_paused"] = _drone_remote_paused
	_telemetry_cache["mission_label"] = get_autopilot_label() if (autopilot_mission or is_busy_with_sar()) else ("Đang trực tiếp lái" if _is_controlling else ("Neo Cầu Cảng 3 Tây" if _is_moored_at_berth else "Trực chiến ngoài khơi"))
	_telemetry_cache["water_cannon_on"] = _water_cannon_on
	_telemetry_cache["wc_active_l"] = _water_cannon_on
	_telemetry_cache["wc_active_r"] = _water_cannon_on
	_telemetry_cache["gun76_ready"] = (_gun_cooldown <= 0.01)
	_telemetry_cache["gun76_cooldown_pct"] = clampf(1.0 - (_gun_cooldown / GUN_COOLDOWN_S), 0.0, 1.0)
	_telemetry_cache["gun_ready"] = (_gun_cooldown <= 0.01)
	_telemetry_cache["firing_23mm"] = false
	_telemetry_cache["in_engine_room"] = false
	_telemetry_cache["engine_rpm"] = int(round(lerpf(500.0, 1920.0, spd_norm))) if not _is_moored_at_berth else 450
	_telemetry_cache["engine_load_pct"] = int(round(lerpf(10.0, 95.0, spd_norm))) if not _is_moored_at_berth else 6
	_telemetry_cache["engine_temp_c"] = lerpf(58.0, 82.0, spd_norm) if not _is_moored_at_berth else 54.0
	_telemetry_cache["heli_state"] = "open_deck"
	_telemetry_cache["heli_status"] = "Sân Đáp Mở EC-225"
	_telemetry_cache["heli_airborne"] = false
	_telemetry_cache["onboard_prompt"] = onboard_prompt
	_telemetry_cache["onboard_action"] = onboard_action
	_telemetry_cache["rope_ladder_deployed"] = false
	_telemetry_cache["port_davit_deployed"] = _port_davit_deployed
	_telemetry_cache["rhib_state_label"] = _rhib_state_label
	_telemetry_cache["rhib_deployed"] = _rhib_deployed_flag
	_telemetry_cache["rhib_can_hoist"] = _rhib_can_hoist_flag
	_telemetry_cache["helideck_status"] = "Sân Đáp Mở EC-225"
	_telemetry_cache["sar_busy"] = is_busy_with_sar()
	_telemetry_cache["world_pos"] = Vector2(global_position.x, global_position.z)
	return _telemetry_cache


# Binoculars & Commander Flycam Handover Hooks
func set_binoculars_view(active: bool, target_fov: float = 0.0) -> void:
	_binoculars_active = active
	if active:
		var src_cam := _bridge_cam if _camera_mode == 1 else (_walk_cam if _camera_mode == 2 else _chase_cam)
		if src_cam != null:
			_bino_yaw = src_cam.global_rotation.y
			_bino_pitch = clampf(src_cam.global_rotation.x, -0.65, 0.65)
		if target_fov > 1.0 and _bino_cam != null:
			_bino_cam.fov = target_fov
	else:
		if _bino_cam != null:
			_bino_cam.fov = 22.0
	_refresh_active_camera()


func apply_binoculars_look_delta(delta_px: Vector2, sens_mult: float = 1.0) -> void:
	set_binoculars_look_delta(delta_px * clampf(sens_mult, 0.05, 2.0))


func get_binoculars_camera() -> Camera3D:
	return _bino_cam


func get_binoculars_anchor_world_pos() -> Vector3:
	if _camera_mode == 2 and _walk_cam != null:
		return _walk_cam.global_position
	return to_global(Vector3(0.0, 13.45, -10.0))


func get_binoculars_forward_dir() -> Vector3:
	if _bino_cam != null:
		return -_bino_cam.global_transform.basis.z
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw))


func set_binoculars_look_delta(delta_px: Vector2) -> void:
	_bino_yaw = wrapf(_bino_yaw - delta_px.x * 0.0022, -PI, PI)
	_bino_pitch = clampf(_bino_pitch - delta_px.y * 0.0020, -0.68, 0.68)


func set_drone_remote_handover(paused: bool) -> void:
	_drone_remote_paused = paused
	_refresh_active_camera()


func is_drone_remote_paused() -> bool:
	return _drone_remote_paused


func get_drone_launch_local_pad() -> Vector3:
	return Vector3(0.0, 5.10, 28.5)


func _set_moored_at_berth(moored: bool) -> void:
	_is_moored_at_berth = moored
	if moored:
		global_position = BERTH_POS
		_prev_world_pos = BERTH_POS
		_yaw = BERTH_YAW
		_cam_follow_yaw = _yaw
		_speed_mps = 0.0
		_rudder = 0.0
		_pitch_rad = 0.0
		_roll_rad = 0.0
		_heave_y = 0.0
		_world_vel = Vector3.ZERO
		rotation = Vector3(0.0, BERTH_YAW, 0.0)
		if _hydro != null:
			_hydro.reset_motion(false)
		if _bow_wave_vfx != null:
			_bow_wave_vfx.reset_vfx()
		if _curved_wake != null:
			_curved_wake.clear_trail()
	if _mooring_rig != null and is_instance_valid(_mooring_rig):
		_mooring_rig.visible = moored
		var gw_sb := _mooring_rig.get_node_or_null("OPV1800GangwayCollider") as StaticBody3D
		if gw_sb != null:
			gw_sb.collision_layer = 1 if moored else 0
			for ch: Node in gw_sb.get_children():
				if ch is CollisionShape3D:
					(ch as CollisionShape3D).disabled = not moored


# ==============================================================================
# SAVE / LOAD & SESSION RESET (100% BACKWARD COMPATIBLE)
# ==============================================================================

func get_save_state() -> Dictionary:
	return {
		"pos": [global_position.x, global_position.y, global_position.z],
		"yaw": _yaw,
		"moored": _is_moored_at_berth,
		"autopilot": autopilot_mission,
		"ap_mode": _ap_mode,
		"ap_label": _ap_label,
		"port_davit_deployed": _port_davit_deployed,
	}


func restore_save_state(data: Dictionary) -> void:
	abort_maritime_sar(false)
	_water_cannon_on = false
	if _wc_mi_l != null:
		_wc_mi_l.visible = false
	if _wc_mi_r != null:
		_wc_mi_r.visible = false
	if _water_jet_player != null and is_instance_valid(_water_jet_player):
		_water_jet_player.stop()
	for s: Dictionary in _shell_pool:
		s["active"] = false
		(s["node"] as MeshInstance3D).visible = false
	if _hydro != null:
		_hydro.reset_motion(false)
	_speed_mps = 0.0
	_rudder = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0
	_heave_y = 0.0
	_world_vel = Vector3.ZERO

	if data.is_empty() or bool(data.get("moored", true)):
		autopilot_mission = false
		_ap_mode = ""
		_ap_phase = ApPhase.AP_IDLE
		_ap_waypoints.clear()
		_ap_label = "Neo Cầu Cảng 3 Tây"
		_port_davit_deployed = false
		_port_davit_cables_active = false
		_port_davit_swing_t = 0.0
		_set_moored_at_berth(true)
		_apply_davit_pose(0.016)
		_sync_ocean_ship_footprint()
		return

	_set_moored_at_berth(false)
	var pv: Variant = data.get("pos")
	if pv is Array and (pv as Array).size() == 3:
		global_position = Vector3(float(pv[0]), float(pv[1]), float(pv[2]))
		_prev_world_pos = global_position
	_yaw = float(data.get("yaw", BERTH_YAW))
	_cam_follow_yaw = _yaw
	rotation = Vector3(0.0, _yaw, 0.0)
	_port_davit_deployed = bool(data.get("port_davit_deployed", false))
	_port_davit_cables_active = false
	_port_davit_swing_t = 1.0 if _port_davit_deployed else 0.0
	_apply_davit_pose(0.016)
	var saved_ap := bool(data.get("autopilot", false))
	var saved_mode := str(data.get("ap_mode", ""))
	if saved_ap:
		match saved_mode:
			"patrol":
				command_patrol()
			"dk1":
				command_dk1()
			"rescue":
				command_rescue()
			"return":
				command_return_port(true)
			_:
				autopilot_mission = false
				_ap_label = str(data.get("ap_label", "Ngoài Khơi"))
	else:
		autopilot_mission = false
		_ap_mode = ""
		_ap_label = str(data.get("ap_label", "Ngoài Khơi"))
	_sync_ocean_ship_footprint()


func import_save_dict(data: Dictionary) -> void:
	restore_save_state(data)


func reset_for_session() -> void:
	restore_save_state({})
