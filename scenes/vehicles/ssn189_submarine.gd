extends Node3D
class_name SSN189Submarine

## Tàu Ngầm Kilo 636 · HQ-182 Hà Nội (Project 636.1 Varshavyanka, Metal iOS 60 FPS, 0 Outdoor Dynamic Lights)
## - Procedural cached Kilo636Builder exterior (73.8m x 9.9m, matte anechoic rubber tiles, 6 bow torpedo doors,
##   articulated bow hydroplanes, 3 retractable sail masts, fold-down railings, 7-bladed skewed bronze propeller)
## - Moored rigidly at Finger Pier 2 West (133.5, 0.0, 58.0) facing South (+Z, HDG 180) with ZERO wave bobbing,
##   4 taut 3D mooring lines to west bollards & walkable boarding gangway from (142.0, 2.85, 52.0) onto dorsal deck!
## - Instant cast-off (hides ropes & gangway) into smooth 4-point ocean wave buoyancy when propulsion engages!
## - 100% API & Save compatibility: keeps node $SSN189Submarine, save key "ssn189", GameState.sub_*,
##   all public methods (enter_vehicle, exit_vehicle, launch_torpedo, launch_vls, start_autopilot_patrol, etc.)

signal submarine_announcement(msg: String)
signal gps_pin_needed()
signal interior_walk_requested()

const ShipBowWaveVFXScript := preload("res://scenes/vehicles/ship_bow_wave_vfx.gd")
const PARAM_FLAG_WIND_DIR: StringName = &"u_wind_dir"
const PARAM_FLAG_WIND_STR: StringName = &"u_wind_strength"
const PARAM_FLAG_PHASE: StringName = &"u_flag_phase"
const PARAM_FLAG_TEX: StringName = &"u_flag_tex"
const BERTH_POS := Vector3(133.5, 0.0, 58.0)
const BERTH_YAW: float = PI  # Local -Z (bow) rotated to +Z (South, HDG 180 deg) parallel to Finger Pier 2 West
const PIER_INTERACT_POS := Vector3(142.8, 2.85, 52.0)
const PIER_EXIT_POS := Vector3(144.2, 3.05, 52.0)
const DK1_CENTER := Vector2(1555.0, 1315.0)
const OIL_RIG_CENTER := Vector2(220.0, 2620.0)
const FSO_CENTER := Vector2(550.0, 2710.0)
const FSO_SPM_CENTER := Vector2(475.0, 2690.0)

const MAX_FORWARD_MPS: float = 16.5   # ~59.4 km/h submerged / surface flank
const MAX_REVERSE_MPS: float = 5.8    # ~20.9 km/h astern
const MAX_DEPTH_M: float = 360.0
const MAX_RUDDER_RAD: float = deg_to_rad(32.0)
const MAX_HYDROPLANE_RAD: float = deg_to_rad(25.0)
const HYDROPLANE_SLEW_RPS: float = deg_to_rad(28.0)
const MAX_SURF_TURN_HEEL_RAD: float = deg_to_rad(7.0)
const MAX_SUB_TURN_HEEL_RAD: float = deg_to_rad(6.0)
const WAKE_MAX_DEPTH_M: float = 3.5
const DRAFT_M: float = 6.0
const SEABED_CLEARANCE_M: float = 6.5
const MAX_EXIT_DEPTH_M: float = 2.5
const HALF_BEAM_M: float = 4.95
const OVERBOARD_SIDE_OFFSET: float = HALF_BEAM_M + 2.8
const DK1_WEST_LANDING := Vector3(1540.4, 3.35, 1317.5)
const OIL_RIG_BOAT_LANDING := Vector3(203.2, 3.35, 2620.0)
const OIL_RIG_LANDING_XZ := Vector2(203.2, 2620.0)
const SONG_TU_TAY_PIER_EXIT := Vector3(-720.0, 3.05, -1586.0)
const SONG_TU_TAY_APPROACH_XZ := Vector2(-712.2, -1584.0)
const SINH_TON_PIER_EXIT := Vector3(1320.0, 3.05, 395.0)
const SINH_TON_APPROACH_XZ := Vector2(1327.8, 397.0)
const NAM_YET_PIER_EXIT := Vector3(-1350.0, 3.05, -220.5)
const NAM_YET_APPROACH_XZ := Vector2(-1342.2, -218.5)
const DA_LON_LANDING_EXIT := Vector3(2734.0, 2.35, -2374.0)
const DA_LON_APPROACH_XZ := Vector2(2712.0, -2354.0)
const DA_TAY_LANDING_EXIT := Vector3(-2950.0, 2.15, 1512.0)
const DA_TAY_APPROACH_XZ := Vector2(-2950.0, 1534.0)
const AN_BANG_LANDING_EXIT := Vector3(3250.0, 2.10, 2096.0)
const AN_BANG_APPROACH_XZ := Vector2(3250.0, 2068.0)
const TRUONG_SA_BEACH_XZ := Vector2(116.0, -98.0)

# Pre-allocated 6 offshore island ellipse bounds [cx, cz, rx, rz] (0 per-frame alloc!)
const SATELLITE_ISLANDS: Array[Vector4] = [
	Vector4(-720.0, -1650.0, 120.0, 90.0),  # Song Tu Tay
	Vector4(1320.0, 340.0, 106.0, 78.0),    # Sinh Ton
	Vector4(-1350.0, -280.0, 114.0, 84.0),  # Nam Yet
	Vector4(2850.0, -2450.0, 213.0, 163.0), # Dao Da Lon
	Vector4(-2950.0, 1450.0, 143.0, 110.0), # Dao Da Tay
	Vector4(3250.0, 2150.0, 126.0, 100.0),  # Dao An Bang
]

const RETURN_OUTER_ALIGN := Vector2(133.5, 210.0)
const RETURN_BASIN_GATE := Vector2(133.5, 142.0)
const RETURN_BERTH_ALIGN := Vector2(133.5, 128.0)

const PATROL_WAYPOINTS: Array[Vector2] = [
	Vector2(133.5, 130.0),
	Vector2(133.5, 215.0),
	Vector2(345.0, 255.0),
	Vector2(488.0, 95.0),
	Vector2(475.0, 195.0),
	Vector2(280.0, 195.0),
	Vector2(133.5, 210.0),
	Vector2(133.5, 142.0),
	Vector2(133.5, 128.0),
]

const NORTH_PATROL_WAYPOINTS: Array[Vector2] = [
	Vector2(133.5, 130.0),
	Vector2(133.5, 215.0),
	Vector2(-120.0, 195.0),
	Vector2(-380.0, -80.0),
	Vector2(-580.0, -760.0),
	Vector2(-420.0, -1120.0),
	Vector2(180.0, -740.0),
	Vector2(495.0, -180.0),
	Vector2(495.0, 215.0),
	Vector2(133.5, 210.0),
	Vector2(133.5, 142.0),
	Vector2(133.5, 128.0),
]

const RESCUE_WAYPOINTS: Array[Vector2] = [
	Vector2(133.5, 130.0),
	Vector2(133.5, 215.0),
	Vector2(-240.0, 180.0),
	Vector2(-520.0, 180.0),
	Vector2(-340.0, 260.0),
	Vector2(133.5, 210.0),
	Vector2(133.5, 142.0),
	Vector2(133.5, 128.0),
]

## Public state for Inspector / external UI / AI XO integration
var autopilot_mission: bool = false
var _ap_mission_label: String = "Neo Quân Cảng"
var _ap_route_id: String = "patrol"
var _ap_route: Array[Vector2] = PATROL_WAYPOINTS
var _ap_silent: bool = false
var _throttle_override: float = 0.0
var _use_throttle_override: bool = false

var _is_controlling: bool = false
var _is_walking_interior: bool = false
var _is_moored_at_berth: bool = true
var _has_cleared_berth: bool = false
var _buoyancy_blend: float = 0.0
var _player_ref: Node3D = null
var _periscope_mode: bool = false
var _floodlight_manual: int = 0  # 0 = auto (on when submerged/night), 1 = forced ON, -1 = forced OFF

var _yaw: float = BERTH_YAW
var _speed_mps: float = 0.0
var _rudder: float = 0.0
var _active_throttle: float = 0.0
var _current_depth: float = 0.0
var _target_depth: float = 0.0
var _clamped_target_depth: float = 0.0
var _depth_rate_mps: float = 0.0
var _dive_cmd_norm: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _bow_slam_factor: float = 0.0
var _bow_encounter: float = 0.0
var _stern_planes_rad: float = 0.0
var _bow_planes_rad: float = 0.0
var _reactor_power_pct: float = 18.0  # Preserved internal var name; represents Diesel-Electric / Battery Load %
var _periscope_ext: float = 0.0
var _radar_mast_ext: float = 1.0
var _snorkel_mast_ext: float = 1.0
var _anim_t: float = 0.0
var _idle_phys_accum: float = 0.0

var _hydro: ShipHydrodynamics3DOF = null
var _curved_wake: CurvedWakeTrail = null
var _bow_wave_vfx: ShipBowWaveVFX = null
var _has_ocean_orb_slope: bool = false
var _has_ocean_wave_forces: bool = false
var _has_ocean_calm: bool = false
var _has_seabed_depth: bool = false
var _has_ukc: bool = false
var _last_exit_was_overboard: bool = false

# AI XO autopilot patrol state machine
var _ap_phase: int = 0  # 0=idle, 1=horn_depart, 2=patrolling, 3=docking, 4=gps_hold, 5=basin_pivot
var _ap_wp_idx: int = 0
var _ap_timer: float = 0.0
var _horn_pulse_t: float = 0.0
var _ap_route_cache: PackedVector2Array = PackedVector2Array()
var _ap_stall_timer: float = 0.0
var _ap_stall_anchor: Vector2 = Vector2.ZERO
var _ap_unstick_timer: float = 0.0
var _ap_hit_this_frame: bool = false

var _touch_move: Vector2 = Vector2.ZERO
var _touch_rudder: float = 0.0
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.18
var _cam_idle_timer: float = 0.0
var _cam_follow_yaw: float = BERTH_YAW
var _periscope_yaw: float = 0.0
var _periscope_pitch: float = 0.0
var _rmb_looking: bool = false

var _hull_root: Node3D = null
var _hull_collider: CollisionShape3D = null
var _sail_collider: CollisionShape3D = null
var _game_state: Node = null
var _ocean_physics: Node = null
var _propeller_pivot: Node3D = null
var _stern_rudder_pivot: Node3D = null
var _stern_planes_pivot: Node3D = null
var _bow_planes_pivot: Node3D = null
var _periscope_mast: Node3D = null
var _radar_mast: Node3D = null
var _snorkel_mast: Node3D = null
var _deck_railings: MeshInstance3D = null
var _sail_flag: MeshInstance3D = null
var _sail_flag_mat: ShaderMaterial = null
var _berth_mooring_root: Node3D = null
var _floodlight_cone: MeshInstance3D = null
var _floodlight_lens_mat: StandardMaterial3D = null
var _horn_ring: MeshInstance3D = null
var _horn_ring_mat: StandardMaterial3D = null

var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _periscope_cam: Camera3D = null

# Reusable weapon pools (zero runtime allocations / zero GPU leaks!)
var _vls_pool: Array[Dictionary] = []
var _torp_pool: Array[Dictionary] = []
var _vls_next_idx: int = 0
var _torp_next_idx: int = 0
var _cached_missile_sim: Node = null
var _cached_exercise_dir: Node = null
var _cached_psv: Node3D = null
var _psv_lookup_t: float = 0.0
var _ai_weapon_cd: float = 0.0

var _action_buttons: Array[Dictionary] = [
	{"id": "dive", "label": "Lặn -25m"},
	{"id": "surface", "label": "Nổi mặt nước"},
	{"id": "periscope", "label": "Kính tiềm vọng"},
	{"id": "vls", "label": "Phóng Klub-S"},
	{"id": "floodlight", "label": "Đèn đáy biển"},
	{"id": "autopilot", "label": "AI Tuần tra"},
]


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_has_ocean_orb_slope = (_ocean_physics != null and _ocean_physics.has_method("sample_wave_orbital_and_slope"))
	_has_ocean_wave_forces = (_ocean_physics != null and _ocean_physics.has_method("sample_vessel_wave_forces_4pt"))
	_has_ocean_calm = (_ocean_physics != null and _ocean_physics.has_method("get_ocean_calm_factor"))
	_has_seabed_depth = (_ocean_physics != null and _ocean_physics.has_method("sample_seabed_depth"))
	_has_ukc = (_ocean_physics != null and _ocean_physics.has_method("sample_under_keel_clearance"))
	rotation_order = EULER_ORDER_YXZ
	add_to_group("interactable_vehicles")
	add_to_group("ssn189_submarine")

	# Coupled 3-DOF + 6-DOF hydrodynamic model tuned for 2,350t Project 636.1 Kilo-class submarine (73.8m x 9.9m)
	_hydro = ShipHydrodynamics3DOF.new()
	_hydro.configure({
		"displacement_tons": 2350.0,
		"length_m": 73.8,
		"beam_m": 9.9,
		"rudder_arm_m": 33.5,
		"max_fwd_mps": MAX_FORWARD_MPS,
		"max_rev_mps": MAX_REVERSE_MPS,
		"max_rudder_rad": MAX_RUDDER_RAD,
		"rudder_slew_rps": deg_to_rad(14.0),
		"thrust_accel": 1.95,
		"drag_quad": 0.00655,
		"sway_drag_lin": 0.34,
		"sway_drag_quad": 0.26,
		"yaw_inertia_k": 3.7,
		"yaw_damp_lin": 0.44,
		"yaw_damp_quad": 10.2,
		"rudder_lift_k": 0.0205,
		"prop_wash_k": 18.0,
		"heel_rudder_k": 0.020,
		"heel_centripetal_k": 0.043,
		"is_planing_hull": false,
	})

	global_position = BERTH_POS
	_yaw = BERTH_YAW
	rotation = Vector3(0.0, _yaw, 0.0)
	_is_moored_at_berth = true
	_buoyancy_blend = 0.0

	_build_hull_and_subsystems()
	_build_berth_mooring_and_gangway()
	_build_weapon_pools()
	_build_cameras()
	_set_moored_at_berth(true)
	_sync_transform_and_wake(0.016)
	_sync_ocean_ship_footprint()


func _build_hull_and_subsystems() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "SubmarineHullRoot"
	_hull_root.rotation_order = EULER_ORDER_YXZ
	add_child(_hull_root)

	# Walkable dorsal deck + sail colliders when moored/surfaced and unoccupied (top of deck sits strictly at Y = 2.72m!)
	var hull_body := StaticBody3D.new()
	hull_body.name = "SSN189HullCollider"
	hull_body.collision_layer = 1
	hull_body.collision_mask = 0
	var hull_col := CollisionShape3D.new()
	var hull_box := BoxShape3D.new()
	hull_box.size = Vector3(6.6, 8.72, 66.0)
	hull_col.shape = hull_box
	hull_col.position = Vector3(0.0, -1.64, -1.0)
	hull_body.add_child(hull_col)

	var sail_col := CollisionShape3D.new()
	var sail_box := BoxShape3D.new()
	sail_box.size = Vector3(2.2, 4.95, 11.8)
	sail_col.shape = sail_box
	sail_col.position = Vector3(0.0, 5.18, Kilo636Builder.SAIL_CENTER_Z)
	hull_body.add_child(sail_col)

	_hull_root.add_child(hull_body)
	_hull_collider = hull_col
	_sail_collider = sail_col

	# 1. Procedural Vietnam People's Navy Project 636.1 Kilo-Class Exterior ("182" — HQ-182 Hà Nội)
	var refs := Kilo636Builder.spawn_kilo636(_hull_root, "182", Vector3.ZERO, 0.0, false)
	_propeller_pivot = refs.get("propeller") as Node3D
	_stern_rudder_pivot = refs.get("stern_rudder_pivot") as Node3D
	_stern_planes_pivot = refs.get("stern_planes_pivot") as Node3D
	_bow_planes_pivot = refs.get("bow_planes_pivot") as Node3D
	_periscope_mast = refs.get("periscope_mast") as Node3D
	_radar_mast = refs.get("radar_mast") as Node3D
	_snorkel_mast = refs.get("snorkel_mast") as Node3D
	_deck_railings = refs.get("deck_railings") as MeshInstance3D
	_sail_flag = refs.get("flag") as MeshInstance3D
	if _sail_flag != null:
		_sail_flag_mat = WorldBuilderUtils.make_vehicle_flag_mat()
		if _sail_flag_mat != null:
			_sail_flag.material_override = _sail_flag_mat
			_update_vehicle_flag_wind()

	# 1B. Persistent World-Space Curved Surface Wake Trail (1 DC when surfaced & moving, 0 DC moored/submerged!)
	_curved_wake = CurvedWakeTrail.new()
	_curved_wake.name = "Kilo636CurvedWake"
	_curved_wake.configure(4.65, 13.0, 3.0, 13.5)
	_curved_wake.set_visibility_range(620.0)
	add_child(_curved_wake)

	# 1C. Submarine 3D Bow Wave Mustache + Hull Collars + 2-Tier Spray (attached to pitched/rolled _hull_root!)
	# Replaces legacy KiloSurfaceSpray GPUParticles3D (0 DC when submerged >= 3.2m or moored!)
	_bow_wave_vfx = ShipBowWaveVFXScript.new()
	_bow_wave_vfx.name = "Kilo636BowWaveVFX"
	_bow_wave_vfx.configure(74.0, 5.0, -35.0, 0.10, true, 0.85)
	_bow_wave_vfx.set_visibility_range(460.0, 360.0)
	_hull_root.add_child(_bow_wave_vfx)

	# 2. Underwater Volumetric Bow Floodlight Cone cleanly below MGK-400 sonar grille (z = -35.98, y = -3.38; 0 SpotLight!)
	_floodlight_lens_mat = StandardMaterial3D.new()
	_floodlight_lens_mat.albedo_color = Color(0.75, 0.96, 1.0)
	_floodlight_lens_mat.emission_enabled = true
	_floodlight_lens_mat.emission = Color(0.70, 0.95, 1.0)
	_floodlight_lens_mat.emission_energy_multiplier = 3.5
	var lens_mi := WorldBuilderUtils.add_cylinder(_hull_root, Vector3(0.0, -3.38, -35.98), 0.34, 0.34, 0.18, _floodlight_lens_mat, false, false, 10)
	lens_mi.name = "SubFloodlight"
	lens_mi.rotation.x = PI * 0.5

	var cone_shader := Shader.new()
	cone_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(0.45, 0.88, 1.0, 0.26);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.55) * smoothstep(0.0, 0.07, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	var cone_mat := ShaderMaterial.new()
	cone_mat.shader = cone_shader
	var cone := CylinderMesh.new()
	cone.top_radius = 0.55
	cone.bottom_radius = 17.5
	cone.height = 95.0
	cone.radial_segments = 18
	cone.rings = 4
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = cone_mat

	_floodlight_cone = MeshInstance3D.new()
	_floodlight_cone.name = "UnderwaterBowFloodlightCone"
	_floodlight_cone.mesh = cone
	_floodlight_cone.position = Vector3(0.0, -5.2, -83.4)
	_floodlight_cone.rotation.x = PI * 0.5 - 0.04
	_floodlight_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floodlight_cone.visible = false
	_hull_root.add_child(_floodlight_cone)

	# 4. Lightweight Acoustic Departure Horn Pulse Ring above Kilo sail (reused, zero alloc!)
	_horn_ring_mat = StandardMaterial3D.new()
	_horn_ring_mat.albedo_color = Color(0.28, 0.88, 1.0, 0.0)
	_horn_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_horn_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_horn_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_horn_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_horn_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 3.6
	ring_mesh.bottom_radius = 3.6
	ring_mesh.height = 0.32
	ring_mesh.radial_segments = 24
	ring_mesh.cap_top = false
	ring_mesh.cap_bottom = false
	ring_mesh.material = _horn_ring_mat

	_horn_ring = MeshInstance3D.new()
	_horn_ring.name = "DepartureHornRing"
	_horn_ring.mesh = ring_mesh
	_horn_ring.position = Vector3(0.0, 8.85, Kilo636Builder.SAIL_CENTER_Z)
	_horn_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_horn_ring.visible = false
	_hull_root.add_child(_horn_ring)


func _exit_tree() -> void:
	if _ocean_physics != null and _ocean_physics.has_method("unregister_ship_footprint"):
		_ocean_physics.unregister_ship_footprint("kilo636")
	_is_controlling = false
	_is_walking_interior = false
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	_bow_wave_vfx = null
	_curved_wake = null
	_hydro = null
	_stern_rudder_pivot = null
	_stern_planes_pivot = null
	_bow_planes_pivot = null
	_propeller_pivot = null
	_periscope_mast = null
	_radar_mast = null
	_snorkel_mast = null
	_deck_railings = null
	if _sail_flag != null and is_instance_valid(_sail_flag):
		_sail_flag.material_override = null
	if _sail_flag_mat != null:
		_sail_flag_mat.set_shader_parameter(PARAM_FLAG_TEX, null)
		_sail_flag_mat.shader = null
	_sail_flag = null
	_sail_flag_mat = null
	_berth_mooring_root = null
	_floodlight_cone = null
	_floodlight_lens_mat = null
	_horn_ring = null
	_horn_ring_mat = null
	_hull_root = null
	_hull_collider = null
	_sail_collider = null
	_chase_pivot = null
	_chase_cam = null
	_periscope_cam = null
	_player_ref = null
	_game_state = null
	_ocean_physics = null
	_cached_missile_sim = null
	_cached_exercise_dir = null
	_cached_psv = null
	_vls_pool.clear()
	_torp_pool.clear()


func _build_berth_mooring_and_gangway() -> void:
	# Fixed in world space (top_level = true) at Finger Pier 2 West; hidden & colliders disabled the instant HQ-182 departs!
	var py := OceanPhysics.ISLAND_PIER_Y  # 2.85m
	var bol_y := py + 0.42
	# Exact yellow bollards along Finger Pier 2 West edge (x = 142.9, matching CLEAT_STATIONS for yaw = PI bow South!)
	var bollards: Array[Vector3] = [
		Vector3(142.9, bol_y, 88.5), # Bow line
		Vector3(142.9, bol_y, 67.5), # Forward spring
		Vector3(142.9, bol_y, 47.5), # Aft spring
		Vector3(142.9, bol_y, 26.0), # Stern line
	]
	_berth_mooring_root = Kilo636Builder.build_berth_mooring_and_gangway(
		self,
		"HQ182_BerthMooringAndGangway",
		BERTH_POS,
		BERTH_YAW,
		-1.0,  # Port (-X local) faces Finger Pier 2 West (+X world) when yaw = PI
		bollards,
		Vector3(142.0, py, 52.0),
		6.0,   # Maps to world z = 58.0 - 6.0 = 52.0 cleanly through the Kilo deck boarding railing gate!
		true
	)
	_berth_mooring_root.top_level = true
	_berth_mooring_root.global_position = Vector3.ZERO
	_berth_mooring_root.global_rotation = Vector3.ZERO


func _set_moored_at_berth(moored: bool) -> void:
	var changed := (_is_moored_at_berth != moored)
	_is_moored_at_berth = moored
	if moored:
		_has_cleared_berth = false
		_buoyancy_blend = 0.0
		_speed_mps = 0.0
		_rudder = 0.0
		_active_throttle = 0.0
		_bow_slam_factor = 0.0
		_clamped_target_depth = 0.0
		_depth_rate_mps = 0.0
		_dive_cmd_norm = 0.0
		_stern_planes_rad = 0.0
		_bow_planes_rad = 0.0
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		_pitch_rad = 0.0
		_roll_rad = 0.0
		if _hydro != null:
			_hydro.reset_motion(false)
		if _curved_wake != null and is_instance_valid(_curved_wake):
			_curved_wake.clear_trail()
		if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
			_bow_wave_vfx.reset_vfx()
		global_position = BERTH_POS
		_yaw = BERTH_YAW
		rotation = Vector3(0.0, BERTH_YAW, 0.0)
		if _hull_root != null:
			_hull_root.rotation = Vector3.ZERO
		if _stern_rudder_pivot != null and is_instance_valid(_stern_rudder_pivot):
			_stern_rudder_pivot.rotation = Vector3.ZERO
		if _stern_planes_pivot != null and is_instance_valid(_stern_planes_pivot):
			_stern_planes_pivot.rotation = Vector3.ZERO
		if _bow_planes_pivot != null and is_instance_valid(_bow_planes_pivot):
			_bow_planes_pivot.rotation = Vector3.ZERO
	Kilo636Builder.set_mooring_active(_berth_mooring_root, moored)
	if changed and not moored:
		_has_cleared_berth = false
		_buoyancy_blend = 0.0


func _build_weapon_pools() -> void:
	# Preallocate 4 reusable Klub-S (3M-54E) cruise missiles + 2 reusable 533mm heavyweight torpedoes (0 runtime alloc!)
	var m_body := WorldBuilderUtils.get_mat("white_paint")
	var m_band := WorldBuilderUtils.get_mat("navy_steel")
	var m_nose := WorldBuilderUtils.get_mat("red_crimson")
	var m_torp := WorldBuilderUtils.get_mat("navy_steel")

	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.62, 0.16, 0.88)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.55, 0.12)
	flame_mat.emission_energy_multiplier = 4.5
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var bubble_mat := StandardMaterial3D.new()
	bubble_mat.albedo_color = Color(0.55, 0.94, 1.0, 0.52)
	bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bubble_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(4):
		var m_root := Node3D.new()
		m_root.name = "KlubS_Missile_%d" % i
		m_root.top_level = true
		m_root.visible = false
		add_child(m_root)
		# Authentic banded Klub-S (3M-54E) 533mm submarine-launched cruise missile silhouette
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, 0.0, 0.0), 0.25, 0.25, 5.4, m_body, false, false, 10)
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, -1.65, 0.0), 0.27, 0.27, 1.2, m_band, false, false, 10)
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, 3.25, 0.0), 0.03, 0.25, 1.15, m_nose, false, false, 10)
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, -4.6, 0.0), 0.12, 0.68, 4.4, flame_mat, false, false, 10)
		_vls_pool.append({
			"node": m_root,
			"active": false,
			"age": 0.0,
			"pos": Vector3.ZERO,
			"dir": Vector3.UP,
			"horiz_dir": Vector3.FORWARD,
			"speed": 0.0,
		})

	for i in range(2):
		var t_root := Node3D.new()
		t_root.name = "BowTorpedo_%d" % i
		t_root.top_level = true
		t_root.visible = false
		add_child(t_root)
		var cyl := WorldBuilderUtils.add_cylinder(t_root, Vector3(0.0, 0.0, 0.0), 0.26, 0.26, 6.2, m_torp, false, false, 10)
		cyl.rotation.x = PI * 0.5
		var tip := WorldBuilderUtils.add_cylinder(t_root, Vector3(0.0, 0.0, -3.45), 0.05, 0.26, 0.75, m_nose, false, false, 10)
		tip.rotation.x = -PI * 0.5
		var wake := WorldBuilderUtils.add_cylinder(t_root, Vector3(0.0, 0.0, 9.2), 0.16, 0.72, 12.4, bubble_mat, false, false, 10)
		wake.rotation.x = -PI * 0.5
		_torp_pool.append({
			"node": t_root,
			"active": false,
			"age": 0.0,
			"max_age": 6.0,
			"pos": Vector3.ZERO,
			"dir": Vector3.FORWARD,
			"speed": 34.0,
			"has_target": false,
			"target_id": "",
			"target_xz": Vector2.ZERO,
		})


func _build_cameras() -> void:
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "SubChasePivot"
	_chase_pivot.position = Vector3(0.0, 8.5, -3.0)
	add_child(_chase_pivot)

	_chase_cam = Camera3D.new()
	_chase_cam.name = "SubChaseCamera"
	_chase_cam.fov = 66.0
	_chase_cam.far = 11000.0
	_chase_cam.position = Vector3(0.0, 12.5, 56.0)
	_chase_cam.rotation.x = -0.18
	_chase_pivot.add_child(_chase_cam)

	_periscope_cam = Camera3D.new()
	_periscope_cam.name = "PeriscopeCamera"
	_periscope_cam.fov = 48.0
	_periscope_cam.far = 11000.0
	_periscope_cam.position = Vector3(0.0, 3.60, -0.46)
	if _periscope_mast != null:
		_periscope_mast.add_child(_periscope_cam)
	else:
		_hull_root.add_child(_periscope_cam)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_controlling:
		return
	if GameState.is_gameplay_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				_cam_idle_timer = 0.0
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			else:
				GameState.release_mouse_capture()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_cam_idle_timer = 0.0
		set_touch_input(_touch_move, mm.relative * GameState.touch_sensitivity)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_controlling or GameState.is_gameplay_input_blocked() or InteriorManager.is_transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			trigger_action("periscope")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F or event.keycode == KEY_SPACE:
			trigger_action("vls")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_L:
			trigger_action("floodlight")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_P:
			trigger_action("autopilot")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_C:
			interior_walk_requested.emit()
			get_viewport().set_input_as_handled()


func _has_active_pooled_weapons() -> bool:
	for v: Dictionary in _vls_pool:
		if bool(v.get("active", false)):
			return true
	for t: Dictionary in _torp_pool:
		if bool(t.get("active", false)):
			return true
	return false


func _physics_process(delta: float) -> void:
	if not _is_controlling and not _is_walking_interior and not autopilot_mission and _is_moored_at_berth and _ai_weapon_cd <= 0.0 and not _has_active_pooled_weapons():
		var in_other_interior := (
			InteriorManager != null
			and InteriorManager.is_in_interior()
			and InteriorManager.current_building_id != "commander_home"
			and InteriorManager.current_building_id != "submarine_interior"
			and not InteriorManager.is_external_uav_pilot_view_active()
		)
		var is_far := false
		if not in_other_interior:
			var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
			if cam != null and is_instance_valid(cam):
				is_far = cam.global_position.distance_squared_to(global_position) > 1200.0 * 1200.0
		if in_other_interior or is_far:
			_idle_phys_accum += delta
			if _idle_phys_accum < 0.40:
				return
			_anim_t += _idle_phys_accum
			_idle_phys_accum = 0.0
			delta = minf(delta, 0.05)
		else:
			_idle_phys_accum = 0.0
			_anim_t += delta
	else:
		_idle_phys_accum = 0.0
		_anim_t += delta
	if _ai_weapon_cd > 0.0:
		_ai_weapon_cd = maxf(0.0, _ai_weapon_cd - delta)

	var throttle := 0.0
	var steer_in := 0.0
	var manual_override := false

	if _is_controlling and not GameState.is_gameplay_input_blocked():
		var kb_fwd := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
			- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var kb_steer := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var kb_depth := float(Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_PAGEDOWN)) \
			- float(Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_PAGEUP))

		# Independent rudder steering (PC A/D or RudderHelmControl) & EOT throttle (PC W/S or EOT Slider ONLY!)
		# Turning the rudder NEVER resets _throttle_override!
		if absf(kb_steer) > 0.01:
			steer_in = kb_steer
			manual_override = true
		elif absf(_touch_rudder) > 0.01:
			steer_in = _touch_rudder
			manual_override = true

		if absf(kb_fwd) > 0.01:
			throttle = kb_fwd
			_use_throttle_override = false
			_throttle_override = 0.0
			manual_override = true
		elif _use_throttle_override:
			throttle = _throttle_override
			manual_override = true

		if absf(kb_depth) > 0.01:
			_target_depth = clampf(_target_depth + kb_depth * 18.0 * delta, 0.0, MAX_DEPTH_M)
			manual_override = true

		if manual_override and autopilot_mission:
			autopilot_mission = false
			_ap_phase = 0
			submarine_announcement.emit("Chỉ Huy Trưởng tiếp quản quyền lái Kilo 636 HQ-182 Hà Nội trực tiếp.")
	elif _is_walking_interior and not autopilot_mission and _use_throttle_override:
		throttle = _throttle_override
	elif _rmb_looking:
		_rmb_looking = false
		GameState.release_mouse_capture()

	# [H7] Cast off mooring ropes & retract gangway ONLY on intentional player throttle/dive (clamp idle-moored _target_depth = 0.0!)
	if _is_moored_at_berth and not autopilot_mission:
		if not _is_controlling and not _is_walking_interior:
			_target_depth = 0.0
		if absf(throttle) > 0.02 or (_is_controlling and _target_depth > 0.5):
			_set_moored_at_berth(false)
			submarine_announcement.emit("Tháo dây neo & thu cầu lên tàu — Kilo 636 HQ-182 Hà Nội rời cầu cảng!")

	if autopilot_mission:
		_step_ai_autopilot(delta)
	else:
		_step_manual_dynamics(delta, throttle, steer_in)

	_step_ballast_and_propulsion(delta, throttle)
	_sync_transform_and_wake(delta)
	_sync_ocean_ship_footprint()
	_update_subsystems(delta, throttle)
	_update_weapons(delta)
	_update_cameras(delta)


func _step_manual_dynamics(delta: float, throttle: float, steer_in: float) -> void:
	if _is_moored_at_berth:
		_speed_mps = 0.0
		_active_throttle = 0.0
		_rudder = lerpf(_rudder, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		if _hydro != null:
			_hydro.reset_motion(false)
		return

	var dt := minf(delta, 0.05)
	_active_throttle = throttle if (_is_controlling or _is_walking_interior) else 0.0
	var cur_xz := Vector2(global_position.x, global_position.z)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))

	if _hydro != null:
		if not _is_controlling and not _is_walking_interior:
			# Unoccupied offshore: smoothly decelerate to 0 km/h and hold station (no wave drift away while swimming!)
			var has_motion := absf(_hydro.surge_mps) > 0.04 or absf(_hydro.sway_mps) > 0.04 or absf(_hydro.yaw_rate) > 0.015
			if not has_motion:
				_hydro.reset_motion(false)
				_speed_mps = 0.0
				_bow_encounter = 0.0
				_rudder = lerpf(_rudder, 0.0, clampf(dt * 4.0, 0.0, 1.0))
				return
			_bow_encounter = 0.0
			_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
			_hydro.step(dt, 0.0, 0.0, fwd2, right2, Vector4.ZERO, _bow_slam_factor, 1.0)
			_hydro.damp_lateral_and_yaw(dt, 4.0)
			_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 3.5 * dt)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		else:
			# Smoothly attenuate ocean wave orbital, slope & wind forces by submergence (full on surface, 0 below -8m)
			var surf_hydro_factor := 1.0 - smoothstep(1.5, 8.0, _current_depth)
			var wave_orb_slope := Vector4.ZERO
			var yaw_broach := 0.0
			var bow_enc := 0.0
			var calm_factor := 0.0
			if surf_hydro_factor > 0.001:
				if _has_ocean_wave_forces:
					var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur_xz, fwd2, right2, 31.0, 4.4)
					wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"])) * surf_hydro_factor
					yaw_broach = float(wf["yaw_broach_torque"]) * surf_hydro_factor
					bow_enc = float(wf["bow_encounter"]) * surf_hydro_factor
				elif _has_ocean_orb_slope:
					wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur_xz.x, cur_xz.y) * surf_hydro_factor
				if _has_ocean_calm:
					calm_factor = float(_ocean_physics.get_ocean_calm_factor(cur_xz.x, cur_xz.y)) * surf_hydro_factor
				else:
					calm_factor = surf_hydro_factor
			_bow_encounter = 0.0 if _is_moored_at_berth else bow_enc
			var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) * surf_hydro_factor) if GameState != null else Vector2.ZERO
			var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
			_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, _is_moored_at_berth or surf_hydro_factor <= 0.001, wave_h_norm)
			_hydro.step(dt, throttle, steer_in, fwd2, right2, wave_orb_slope, _bow_slam_factor, calm_factor)
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_rudder = _hydro.get_rudder_norm()
		var next_xz := cur_xz + _hydro.world_vel_xz * dt
		var safe_xz := _resolve_nav_boundaries(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
	else:
		var next_xz := cur_xz + fwd2 * _speed_mps * dt
		var safe_xz := _resolve_nav_boundaries(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y

	# Track departure clearance and auto-secure mooring lines once player returns & stops at Finger Pier 2 West berth
	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if d_berth > 7.0:
		_has_cleared_berth = true
	elif _has_cleared_berth and absf(throttle) < 0.02 and absf(_speed_mps) < 0.40 and _current_depth < 0.5 and _target_depth < 0.5:
		if d_berth < 4.0 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.25:
			_speed_mps = 0.0
			_current_depth = 0.0
			_set_moored_at_berth(true)
			submarine_announcement.emit("Kilo 636 HQ-182 Hà Nội đã cố định dây neo & hạ cầu lên tàu tại Bến Tây Cầu Cảng Nhánh 2!")


func _step_ai_autopilot(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _ap_phase == 1:
		# Departure horn & line-handling check pause before slipping lines
		_ap_timer += dt
		_active_throttle = 0.0
		_speed_mps = move_toward(_speed_mps, 0.0, 3.0 * dt)
		_rudder = lerpf(_rudder, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, 0.0, clampf(dt * 4.0, 0.0, 1.0))
			_hydro.prop_wash_strength = 0.0
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))
		if _ap_route_id != "gps":
			_target_depth = 0.0
		var wait_dur := 1.4 if _ap_route_id == "gps" else 2.0
		if _ap_timer >= wait_dur:
			_ap_phase = 2
			if _ap_route_id == "gps" or _ap_route_id == "return":
				_ap_wp_idx = 0
			else:
				_ap_wp_idx = _pick_starting_waypoint(_ap_route if not _ap_route.is_empty() else PATROL_WAYPOINTS)
			if _is_moored_at_berth:
				_set_moored_at_berth(false)
			if _ap_route_id == "gps":
				submarine_announcement.emit("[Kilo 636] Tháo dây neo rời Quân Cảng, bắt đầu hải trình tự lái GPS!")
			else:
				submarine_announcement.emit("Kilo 636 HQ-182 Hà Nội tháo dây neo rời Quân Cảng, bắt đầu hải trình tuần tra Trường Sa!")
		return

	if _ap_phase == 2:
		if _is_moored_at_berth:
			_set_moored_at_berth(false)
		var route := _ap_route if not _ap_route.is_empty() else PATROL_WAYPOINTS
		var cur := Vector2(global_position.x, global_position.z)
		var wp := route[clampi(_ap_wp_idx, 0, route.size() - 1)]
		var to_wp := wp - cur
		var dist := to_wp.length()

		# Depth trim: preserve user's chosen depth during GPS autopilot (works surfaced OR submerged!),
		# force surface (0m) for auto-docking ("return"), and showcase shallow trim on patrol routes.
		if _ap_route_id == "return":
			_target_depth = 0.0
		elif _ap_route_id != "gps":
			if _ap_wp_idx >= 2 and _ap_wp_idx <= 3:
				_target_depth = 2.0
			else:
				_target_depth = 0.0

		var is_last := (_ap_wp_idx >= route.size() - 1)
		var is_gate := (_ap_route_id != "gps") and (route.size() >= 2) and (_ap_wp_idx == route.size() - 2)
		var is_berth_return := (_ap_route_id != "gps") and (_ap_wp_idx >= maxi(0, route.size() - 3))
		var is_return_mode := (_ap_route_id == "return")

		# Phase 2.5 entry: approaching RETURN_BERTH_ALIGN (133.5, 128.0) within 24m or already inside Finger Pier 2 West channel/basin
		if _ap_route_id != "gps" and is_last:
			var in_basin := cur.x >= 55.0 and cur.x <= 136.5 and cur.y >= 46.0 and cur.y <= 145.0
			if dist <= 24.0 or in_basin:
				_ap_phase = 5
				_ap_stall_timer = 0.0
				_ap_unstick_timer = 0.0
				return

		# 3.5s Anti-Stall Watchdog during Phase 2 transit
		if _ap_unstick_timer > 0.0:
			_ap_unstick_timer -= dt
			var fwd_u := Vector2(-sin(_yaw), -cos(_yaw))
			var right_u := Vector2(cos(_yaw), -sin(_yaw))
			var esc_yaw := atan2(-to_wp.x, -to_wp.y)
			var esc_err := angle_difference(_yaw, esc_yaw)
			_active_throttle = -0.60
			if _hydro != null:
				_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
				_hydro.step(dt, _active_throttle, 0.0, fwd_u, right_u, Vector4.ZERO, 0.0, 0.25)
				_hydro.apply_harbor_thruster_assist(esc_err, dt, 0.36, 5.5)
				_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
				_speed_mps = _hydro.surge_mps
				_rudder = _hydro.get_rudder_norm()
				var u_safe := _resolve_nav_boundaries(cur, cur + _hydro.world_vel_xz * dt)
				global_position.x = u_safe.x
				global_position.z = u_safe.y
			if _ap_unstick_timer <= 0.0:
				_ap_stall_timer = 0.0
				_ap_stall_anchor = Vector2(global_position.x, global_position.z)
			return

		var yaw_rate_abs := absf(_hydro.yaw_rate) if _hydro != null else 0.0
		if cur.distance_to(_ap_stall_anchor) > 3.5:
			_ap_stall_anchor = cur
			_ap_stall_timer = 0.0
		elif yaw_rate_abs < 0.08 or _ap_hit_this_frame:
			_ap_stall_timer += dt
		if _ap_stall_timer > 3.5:
			_ap_unstick_timer = 2.2
			_ap_stall_timer = 0.0
			return

		var reach_r := 22.0 if (_ap_route_id == "gps" and is_last) else (24.0 if (is_gate or is_last) else 36.0)
		var gate_channel_ok := (not is_gate) or (cur.x >= 90.0 and cur.x <= 136.5)
		if dist < reach_r and gate_channel_ok:
			_ap_wp_idx += 1
			if _ap_route_id != "gps" and _ap_route_id != "return":
				if _ap_wp_idx == 2:
					submarine_announcement.emit("Kilo 636 HQ-182 (%s) đang hoạt động trên vùng biển Trường Sa." % _ap_mission_label)
				elif _ap_wp_idx == maxi(0, route.size() - 3):
					submarine_announcement.emit("Kilo 636 HQ-182 hoàn thành nhiệm vụ %s, đang quay về neo Bến Tây Cầu Cảng Nhánh 2 (133.5, 58)." % _ap_mission_label)
			if _ap_wp_idx >= route.size():
				if _ap_route_id == "gps":
					_ap_phase = 4
					_ap_mission_label = "Giữ Vị Trí GPS"
					if not _ap_silent:
						submarine_announcement.emit("[Kilo 636] Đã tới điểm định vị GPS! Tàu giữ vị trí 0 km/h, sẵn sàng chờ lệnh Thủ Trưởng.")
				else:
					_ap_phase = 5
				return
			wp = route[_ap_wp_idx]
			to_wp = wp - cur
			dist = to_wp.length()
			is_last = (_ap_wp_idx >= route.size() - 1)
			is_gate = (_ap_route_id != "gps") and (route.size() >= 2) and (_ap_wp_idx == route.size() - 2)
			is_berth_return = (_ap_route_id != "gps") and (_ap_wp_idx >= maxi(0, route.size() - 3))
			if _ap_route_id != "gps" and is_last and dist <= 24.0:
				_ap_phase = 5
				return

		var desired_yaw := atan2(-to_wp.x, -to_wp.y)
		var yaw_err := angle_difference(_yaw, desired_yaw)
		var abs_yaw_err := absf(yaw_err)
		var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
		var right2 := Vector2(cos(_yaw), -sin(_yaw))

		var max_thr := 0.86
		var brake_dist := 110.0
		if _ap_route_id == "gps":
			max_thr = 0.86
			brake_dist = 110.0 if is_last else 85.0
		elif is_berth_return or is_return_mode:
			if is_last:
				max_thr = 0.56
				brake_dist = 95.0
			elif is_gate:
				max_thr = 0.68
				brake_dist = 105.0
			else:
				max_thr = 0.85
				brake_dist = 110.0

		var surf_hydro_factor := 1.0 - smoothstep(1.5, 8.0, _current_depth)
		var wave_orb_slope := Vector4.ZERO
		var yaw_broach := 0.0
		var bow_enc := 0.0
		var calm_factor := 0.0
		if surf_hydro_factor > 0.001:
			if _has_ocean_wave_forces:
				var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 31.0, 4.4)
				wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"])) * surf_hydro_factor
				yaw_broach = float(wf["yaw_broach_torque"]) * surf_hydro_factor
				bow_enc = float(wf["bow_encounter"]) * surf_hydro_factor
			elif _has_ocean_orb_slope:
				wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y) * surf_hydro_factor
			if _has_ocean_calm:
				calm_factor = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) * surf_hydro_factor
			else:
				calm_factor = surf_hydro_factor
		_bow_encounter = bow_enc

		if _hydro != null:
			var ap_steer := _hydro.compute_pd_rudder(yaw_err, 1.45, 1.85)
			var ap_throttle := _hydro.compute_approach_throttle(dist, abs_yaw_err, max_thr, 0.08, brake_dist)
			_active_throttle = ap_throttle
			var disable_env: bool = _is_moored_at_berth or is_return_mode or is_berth_return or surf_hydro_factor <= 0.001
			var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) * surf_hydro_factor) if GameState != null else Vector2.ZERO
			var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
			_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, disable_env, wave_h_norm)
			_hydro.step(dt, ap_throttle, ap_steer, fwd2, right2, wave_orb_slope, _bow_slam_factor, calm_factor)
			var use_thruster := is_return_mode or is_berth_return or (_ap_route_id == "gps") or (dist < 110.0)
			if use_thruster and (abs_yaw_err > 0.35 or dist < 110.0):
				_hydro.apply_harbor_thruster_assist(yaw_err, dt, 0.34, 5.5)
			if (is_berth_return or _ap_route_id == "gps") and abs_yaw_err > 0.65 and absf(_hydro.surge_mps) < 4.5:
				_hydro.sway_mps *= exp(-2.6 * dt)
				_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
			_speed_mps = _hydro.surge_mps
			_rudder = _hydro.get_rudder_norm()
			var next_xz := cur + _hydro.world_vel_xz * dt
			var safe_xz := _resolve_nav_boundaries(cur, next_xz)
			global_position.x = safe_xz.x
			global_position.z = safe_xz.y
		else:
			var cruise_spd := MAX_FORWARD_MPS * max_thr
			_rudder = clampf(-yaw_err * 1.1, -1.0, 1.0)
			_yaw = wrapf(_yaw + clampf(yaw_err, -0.52 * dt, 0.52 * dt), -PI, PI)
			_speed_mps = move_toward(_speed_mps, cruise_spd, 3.2 * dt)
			var next_xz := cur + fwd2 * _speed_mps * dt
			var safe_xz := _resolve_nav_boundaries(cur, next_xz)
			global_position.x = safe_xz.x
			global_position.z = safe_xz.y
		return

	if _ap_phase == 5:
		# Phase 2.5 (Open-Channel Thruster Pivot at South Channel Z >= 141.5 or West Basin X <= 104.0, Z >= 56.0):
		# brake surge -> 0, glide smoothly to safe swing pocket (0 hard-clamp teleport), then pivot bow South to BERTH_YAW = PI!
		_target_depth = 0.0
		var cur := Vector2(global_position.x, global_position.z)
		var yaw_err := wrapf(BERTH_YAW - _yaw, -PI, PI)
		var abs_yaw_err := absf(yaw_err)
		var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
		var right2 := Vector2(cos(_yaw), -sin(_yaw))
		var brake_thr := clampf(-_speed_mps * 0.50, -0.75, 0.45) if absf(_speed_mps) > 0.20 else 0.0
		_active_throttle = brake_thr
		var next_xz := cur
		# Keep safe_to_pivot = false until hull has smoothly reached safe swing pocket (Z >= 141.5 OR X <= 104.0 & Z >= 56.0)!
		var safe_to_pivot := (abs_yaw_err < 0.22) or (cur.y >= 141.5) or (cur.x <= 104.0 and cur.y >= 56.0)
		if _hydro != null:
			_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
			_hydro.step(dt, brake_thr, 0.0, fwd2, right2, Vector4.ZERO, 0.0, 0.15)
			_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 3.2 * dt)
			_hydro.sway_mps *= exp(-4.0 * dt)
			if safe_to_pivot:
				_hydro.apply_harbor_thruster_assist(yaw_err, dt, 0.48, 5.5)
				var yaw_step := _hydro.yaw_rate * dt
				if yaw_step * yaw_err > 0.0 and absf(yaw_step) >= abs_yaw_err:
					_yaw = BERTH_YAW
					_hydro.yaw_rate = 0.0
				else:
					_yaw = wrapf(_yaw + yaw_step, -PI, PI)
			else:
				_hydro.yaw_rate = move_toward(_hydro.yaw_rate, 0.0, 1.2 * dt)
			_speed_mps = _hydro.surge_mps
			_rudder = lerpf(_rudder, clampf(-yaw_err * 0.8, -0.8, 0.8) if safe_to_pivot else 0.0, clampf(dt * 4.5, 0.0, 1.0))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			next_xz = cur + _hydro.world_vel_xz * dt
		else:
			_speed_mps = move_toward(_speed_mps, 0.0, 3.5 * dt)
			if safe_to_pivot:
				_yaw = wrapf(_yaw + clampf(yaw_err, -0.48 * dt, 0.48 * dt), -PI, PI)
			next_xz = cur + fwd2 * _speed_mps * dt

		var max_step := maxf(absf(_speed_mps), 4.5) * dt
		var max_geo_x_piv := BERTH_POS.x - maxf(0.0, absf(sin(_yaw)) * 31.0 - 2.0)
		if abs_yaw_err >= 0.22:
			if cur.y >= 112.0 or cur.x > 136.5:
				# Slide smoothly to open South channel swing pocket (133.5, >= 141.5) south of Finger Pier 2!
				var pivot_target_x := BERTH_POS.x if cur.y >= 141.5 else minf(BERTH_POS.x, max_geo_x_piv)
				next_xz.x = move_toward(next_xz.x, pivot_target_x, minf(3.6 * dt, max_step))
				next_xz.y = move_toward(next_xz.y, maxf(cur.y, 142.0), minf(4.2 * dt, max_step))
			else:
				# Inside inner basin west of Finger Pier 2: glide smoothly west to X <= 104.0, Z >= 56.0 before pivoting!
				var basin_target_x := minf(cur.x, minf(102.0, max_geo_x_piv))
				var basin_target_z := maxf(cur.y, 58.0)
				next_xz.x = move_toward(next_xz.x, basin_target_x, minf(4.0 * dt, max_step))
				next_xz.y = move_toward(next_xz.y, basin_target_z, minf(3.6 * dt, max_step))
		else:
			var align_target_x := BERTH_POS.x if cur.y >= 141.5 else minf(BERTH_POS.x, max_geo_x_piv)
			next_xz.x = move_toward(next_xz.x, align_target_x, minf(3.4 * dt, max_step))
			if cur.x > BERTH_POS.x + 1.0 and cur.y < 141.5:
				next_xz.y = move_toward(next_xz.y, 142.0, minf(3.8 * dt, max_step))

		var step_delta := next_xz - cur
		if step_delta.length() > max_step:
			next_xz = cur + step_delta.normalized() * max_step

		var safe_xz := _resolve_nav_boundaries(cur, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
		if absf(wrapf(BERTH_YAW - _yaw, -PI, PI)) < 0.14 and absf(_speed_mps) < 0.85 and safe_xz.x <= BERTH_POS.x + 0.5:
			_ap_phase = 3
		return

	if _ap_phase == 4:
		# Holding station cleanly at arrived GPS coordinate (preserves current surfaced/submerged depth!)
		_active_throttle = 0.0
		_speed_mps = move_toward(_speed_mps, 0.0, 3.0 * dt)
		_rudder = lerpf(_rudder, 0.0, clampf(dt * 3.5, 0.0, 1.0))
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, 0.0, clampf(dt * 3.5, 0.0, 1.0))
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_hydro.prop_wash_strength = 0.0
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
		return

	if _ap_phase == 3:
		# Phase 3 (Astern Parallel Glide & Berth Press into (133.5, 58.0)): bow points South (|sin(yaw)| < 0.16)
		_target_depth = 0.0
		if absf(sin(_yaw)) >= 0.16 or absf(angle_difference(_yaw, BERTH_YAW)) >= 0.25:
			_ap_phase = 5
			return
		_active_throttle = 0.0
		_yaw = lerp_angle(_yaw, BERTH_YAW, clampf(dt * 2.8, 0.0, 1.0))
		# Geometric Finger Pier 2 West clearance: smooth velocity-capped glide (0 hard-clamp teleport!)
		var cur := Vector2(global_position.x, global_position.z)
		var max_step := maxf(absf(_speed_mps), 4.5) * dt
		var max_safe_x := BERTH_POS.x - maxf(0.0, absf(sin(_yaw)) * 31.0 - 2.0)
		var target_x := BERTH_POS.x if cur.y >= 141.5 else minf(BERTH_POS.x, max_safe_x)
		var target_z := maxf(cur.y, 142.0) if (cur.x > BERTH_POS.x + 1.5 and cur.y > 110.0) else BERTH_POS.z
		var dx_rem := absf(cur.x - target_x)
		var dz_rem := absf(cur.y - target_z)
		var glide_vx := minf(clampf(dx_rem * 0.42, 0.75, 3.6) * dt, max_step)
		var glide_vz := minf(clampf(dz_rem * 0.38, 1.20, 4.5) * dt, max_step)
		var next_xz := Vector2(
			move_toward(cur.x, target_x, glide_vx),
			move_toward(cur.y, target_z, glide_vz)
		)
		var step_delta := next_xz - cur
		if step_delta.length() > max_step:
			next_xz = cur + step_delta.normalized() * max_step
		var safe_xz := _resolve_nav_boundaries(cur, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
		_speed_mps = move_toward(_speed_mps, 0.0, 4.0 * dt)
		_rudder = lerpf(_rudder, 0.0, clampf(dt * 4.0, 0.0, 1.0))
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 7.0)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, 0.0, clampf(dt * 4.5, 0.0, 1.0))
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
			_hydro.prop_wash_strength = 0.0
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 5.0, 0.0, 1.0))

		var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
		if d_berth < 0.25 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.04 and _current_depth < 0.25:
			global_position = BERTH_POS
			_yaw = BERTH_YAW
			rotation = Vector3(0.0, BERTH_YAW, 0.0)
			_speed_mps = 0.0
			_current_depth = 0.0
			autopilot_mission = false
			_ap_phase = 0
			_ap_route_id = "patrol"
			_ap_mission_label = "Neo Quân Cảng"
			_set_moored_at_berth(true)
			submarine_announcement.emit("Kilo 636 HQ-182 Hà Nội đã cập Bến Tây Cầu Cảng Nhánh 2 an toàn, cố định dây neo & hạ cầu lên tàu.")


func _step_ballast_and_propulsion(delta: float, throttle: float) -> void:
	var dt := maxf(minf(delta, 0.05), 0.001)
	# Prevent deep diving over shallow coastal shelf & enforce seabed collision protection (never clip through seabed!)
	var island_t: float = _ocean_physics.get_normalized_island_t(global_position.x, global_position.z) if _ocean_physics != null else 2.0
	var max_safe_depth := MAX_DEPTH_M
	if island_t < 1.38:
		max_safe_depth = clampf((island_t - 1.12) * 140.0, 0.0, 28.0)
	if _has_seabed_depth:
		var water_depth_m: float = float(_ocean_physics.sample_seabed_depth(global_position.x, global_position.z))
		max_safe_depth = minf(max_safe_depth, maxf(0.0, water_depth_m - SEABED_CLEARANCE_M))
	var clamped_target := 0.0 if _is_moored_at_berth else clampf(_target_depth, 0.0, max_safe_depth)
	_clamped_target_depth = clamped_target

	var prev_depth := _current_depth
	var dive_rate := 4.4 + clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0) * 5.6
	_current_depth = move_toward(_current_depth, clamped_target, dive_rate * dt)
	if _has_seabed_depth and _current_depth > max_safe_depth:
		_current_depth = max_safe_depth
	_depth_rate_mps = (_current_depth - prev_depth) / dt
	_dive_cmd_norm = 0.0 if _is_moored_at_berth else clampf((clamped_target - _current_depth) / 10.0, -1.0, 1.0)

	# Smooth Diesel-Electric / Main Battery propulsion output % responding to speed, throttle & ballast pumps
	var spd_load := (absf(_speed_mps) / MAX_FORWARD_MPS) * 66.0
	var eff_thr := maxf(absf(throttle), absf(_active_throttle))
	var throt_load := eff_thr * 14.0
	var dive_load := 12.0 if absf(clamped_target - _current_depth) > 0.6 else 0.0
	var target_pwr := clampf(18.0 + spd_load + throt_load + dive_load, 18.0, 100.0)
	_reactor_power_pct = lerpf(_reactor_power_pct, target_pwr, clampf(dt * 2.2, 0.0, 1.0))


func _resolve_nav_boundaries(prev_xz: Vector2, next_xz: Vector2) -> Vector2:
	var p := next_xz
	# 1. Keep clear of Truong Sa island reef & shelf (t < 1.16)
	if _ocean_physics != null:
		var island_t: float = _ocean_physics.get_normalized_island_t(p.x, p.y)
		if island_t < 1.16:
			var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
			var rel := p - island_c
			var ang := atan2(rel.y, rel.x)
			var min_r: float = _ocean_physics.truong_sa_shore_radius(ang) * 1.165
			p = island_c + rel.normalized() * min_r

	# 2. Keep 73.8m x 9.9m Kilo hull cleanly clear of piers, HQ-183, Molniya squadron, Drydock & SE Breakwater
	# Main Naval Pier 1 [10..126, -10..6] -> keep z >= 15.5 when x in [2..134]
	p = _push_out_rect(p, 2.0, 134.0, -18.0, 15.5)
	# Extended Naval Port Spine [126..250, -10..6]
	p = _push_out_rect(p, 124.0, 258.0, -18.0, 15.5)
	# Finger Pier 2 solid concrete [142..158, 6..100] -> [137..166, 6..108] so Kilo slides cleanly into X = 133.5!
	p = _push_out_rect(p, 137.0, 166.0, 6.0, 108.0)
	# Finger Pier 3 solid concrete (Molniya 378 removed in v11.0.0; CSB 8005 at Pier 3 West (199.5, 58.0) tracked via live ship footprint) [202..234, 6..116]
	p = _push_out_rect(p, 202.0, 234.0, 6.0, 116.0)
	# Zone B Heavy Technical Apron [250..354, -14..14]
	p = _push_out_rect(p, 246.0, 362.0, -22.0, 22.0)
	# Floating Drydock [292..314, 14..96]
	p = _push_out_rect(p, 284.0, 322.0, 14.0, 104.0)
	# Expanded SE Breakwater [346..362, -14..118] + South Harbor Spur [322..362, 110..124]
	p = _push_out_rect(p, 338.0, 372.0, -22.0, 132.0)
	p = _push_out_rect(p, 314.0, 372.0, 102.0, 132.0)
	# Flagship Approach Trestle [354..402, -10..4] & Relocated Outer Deepwater Frigate Pier HQ-179 [402..420, -10..150] (x1=428 keeps HQ-179 berth x=433 unobstructed!)
	p = _push_out_rect(p, 346.0, 410.0, -18.0, 12.0)
	p = _push_out_rect(p, 394.0, 428.0, -18.0, 158.0)
	# South Naval Causeway [6..22, -108..-10] with submarine beam margin
	p = _push_out_rect(p, -2.0, 30.0, -116.0, -4.0)
	# Mainland Port [-118..-12, -56..-22] & East Express Floating Pier [-16.9..-9.5, -36.5..-25.0]
	p = _push_out_rect(p, -118.0, -12.0, -56.0, -22.0)
	p = _push_out_rect(p, -24.9, -1.5, -44.5, -17.0)
	# SW Fishing Lock [-298..-138, -144..-30]
	p = _push_out_rect(p, -298.0, -138.0, -144.0, -30.0)

	# 2b. Keep clear of all 6 Offshore Islands (oval shorelines + 28m deep draft margin; zero-alloc!)
	for i_isl in range(SATELLITE_ISLANDS.size()):
		var isl: Vector4 = SATELLITE_ISLANDS[i_isl]
		var dx := p.x - isl.x
		var dz := p.y - isl.y
		var norm_e := Vector2(dx / isl.z, dz / isl.w)
		var el := norm_e.length()
		if el < 1.0 and el > 0.0001:
			var push_n := norm_e / el
			p = Vector2(isl.x + push_n.x * isl.z, isl.y + push_n.y * isl.w)

	# 3. [C17] Upgrade Pier 1, DK1/15, Oil Rig, SPM, FSO & Ship-to-Ship obstacle push-out to 3 hull stations [-30, 0, +30]
	# Eliminates 7m DK1 piling & 50m FSO hull bow penetration and prevents Pier 1 concrete bow clipping!
	var fwd_sub := Vector2(-sin(_yaw), -cos(_yaw))
	var check_ships := (not _is_moored_at_berth) and (_current_depth < 12.0) and (_ocean_physics != null and _ocean_physics.has_method("push_out_other_ships"))
	for si in range(3):
		var st_off := fwd_sub * (float(si - 1) * 30.0)
		# Main Naval Pier 1 [10..126, -10..6] with 7.5m station margin (BERTH_POS z=16.5 stays 3.0m clear!)
		var st_p := p + st_off
		var pier1_pushed := _push_out_rect(st_p, 4.5, 131.5, -15.5, 13.5)
		if pier1_pushed.distance_squared_to(st_p) > 0.0001:
			p += pier1_pushed - st_p
		# Finger Pier 2 solid concrete [137..166, 6..108] across all 3 hull stations (clears Kilo berth X = 133.5!)
		st_p = p + st_off
		var pier2_pushed := _push_out_rect(st_p, 137.0, 166.0, 6.0, 108.0)
		if pier2_pushed.distance_squared_to(st_p) > 0.0001:
			p += pier2_pushed - st_p
		# DK1/15 offshore pilings (r = 48.0m across all 3 hull stations -> 0 piling penetration!)
		st_p = p + st_off
		var dk_rel := st_p - DK1_CENTER
		var dk_dist := dk_rel.length()
		if dk_dist < 48.0:
			var dk_n := (dk_rel / dk_dist) if dk_dist > 0.001 else Vector2(-1.0, 0.0)
			p += (DK1_CENTER + dk_n * 48.0) - st_p
		# Oil Rig Dai Hung-TS pilings (r = 46.0m across all 3 hull stations)
		st_p = p + st_off
		var rig_rel := st_p - OIL_RIG_CENTER
		var rig_dist := rig_rel.length()
		if rig_dist < 46.0:
			var rig_n := (rig_rel / rig_dist) if rig_dist > 0.001 else Vector2(-1.0, 0.0)
			p += (OIL_RIG_CENTER + rig_n * 46.0) - st_p
		# FSO SPM CALM Buoy (r = 15.5m; 15.5 + 61.0 = 76.5m < 77.62m FSO-SPM dist, 0 overlap!)
		st_p = p + st_off
		var spm_rel := st_p - FSO_SPM_CENTER
		var spm_dist := spm_rel.length()
		if spm_dist < 15.5:
			var spm_n := (spm_rel / spm_dist) if spm_dist > 0.001 else Vector2(-1.0, 0.0)
			p += (FSO_SPM_CENTER + spm_n * 15.5) - st_p
		# FSO Truong Sa-01 hull (r = 61.0m across all 3 hull stations -> 0 bow penetration & 0 SPM overlap!)
		st_p = p + st_off
		var fso_rel := st_p - FSO_CENTER
		var fso_dist := fso_rel.length()
		if fso_dist < 61.0:
			var fso_n := (fso_rel / fso_dist) if fso_dist > 0.001 else Vector2(-1.0, 0.0)
			p += (FSO_CENTER + fso_n * 61.0) - st_p
		# Shared ship-to-ship collision avoidance via OceanPhysics Contract #1
		if check_ships:
			st_p = p + st_off
			var ship_pushed: Vector2 = _ocean_physics.push_out_other_ships("kilo636", st_p, HALF_BEAM_M + 0.65)
			if ship_pushed.distance_squared_to(st_p) > 0.0001:
				p += ship_pushed - st_p
	var psv_xz := _get_psv_xz()
	if is_finite(psv_xz.x):
		var psv_rel := p - psv_xz
		var psv_dist := psv_rel.length()
		if psv_dist < 34.0:
			var psv_n := (psv_rel / psv_dist) if psv_dist > 0.001 else Vector2(-1.0, 0.0)
			p = psv_xz + psv_n * 34.0

	# 4. World outer patrol limit (Wave 2 13.6 km ocean envelope -> 6800m radius)
	var r := p.length()
	if r > 6800.0:
		p = p * (6800.0 / r)

	if p.distance_squared_to(next_xz) > 0.0002:
		_ap_hit_this_frame = true
		var moved := p.distance_to(prev_xz)
		if moved < 0.02:
			_speed_mps *= 0.72
		else:
			_speed_mps *= 0.96
		if _hydro != null:
			_hydro.sway_mps *= 0.45
			if _ap_phase != 5 and _ap_unstick_timer <= 0.0:
				_hydro.yaw_rate *= 0.55
			_hydro.surge_mps = _speed_mps
			var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
			var right2 := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
	else:
		_ap_hit_this_frame = false
	return p


func _sync_ocean_ship_footprint() -> void:
	if _ocean_physics == null:
		return
	if _current_depth >= 12.0:
		if _ocean_physics.has_method("unregister_ship_footprint"):
			_ocean_physics.unregister_ship_footprint("kilo636")
	elif _ocean_physics.has_method("register_ship_footprint"):
		_ocean_physics.register_ship_footprint(
			"kilo636",
			Vector2(global_position.x, global_position.z),
			Vector2(-sin(_yaw), -cos(_yaw)),
			36.9,
			HALF_BEAM_M
		)


func _get_psv_xz() -> Vector2:
	if _cached_psv == null or not is_instance_valid(_cached_psv):
		_psv_lookup_t -= 0.0167
		if _psv_lookup_t <= 0.0:
			_psv_lookup_t = 1.5
			var tree := get_tree()
			if tree != null:
				var node := tree.get_first_node_in_group("psv_supply_vessel")
				if node is Node3D:
					_cached_psv = node as Node3D
	if _cached_psv != null and is_instance_valid(_cached_psv):
		return Vector2(_cached_psv.global_position.x, _cached_psv.global_position.z)
	return Vector2(INF, INF)


func _push_out_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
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
		else:
			return Vector2(p.x, z1)
	return p


func _sync_transform_and_wake(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var wx := global_position.x
	var wz := global_position.z
	# Smooth submergence factor: 1.0 on surface (<= 1.5m), 0.0 fully submerged (>= 8.0m, sail completely under)
	var surf_factor := 1.0 - smoothstep(1.5, 8.0, _current_depth)
	var wave_h: float = float(_game_state.wave_height) if _game_state != null else 0.62
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var fwd2 := Vector2(fwd.x, fwd.z)
	var right2 := Vector2(right.x, right.z)

	var h_bow: float = 0.0
	var h_mid: float = 0.0
	var h_stern: float = 0.0
	var wave_roll_slope: float = 0.0
	if _is_moored_at_berth:
		# STRICT MOORED STABILITY LOCK: ZERO wave bobbing, pitch, or roll while tied to Main Pier 1!
		global_position = BERTH_POS
		_yaw = BERTH_YAW
		rotation = Vector3(0.0, BERTH_YAW, 0.0)
		_pitch_rad = 0.0
		_roll_rad = 0.0
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		_bow_slam_factor = 0.0
		_bow_encounter = 0.0
		if _hull_root != null:
			_hull_root.rotation = Vector3.ZERO
	else:
		# Smooth ramp from rigid berth lock into 4-Point Buoyancy (73.8m x 9.9m baseline: half_len=31.0, half_beam=4.4!)
		_buoyancy_blend = move_toward(_buoyancy_blend, 1.0, dt * 0.85)
		var b4 := Vector4.ZERO
		if _ocean_physics != null and surf_factor > 0.001:
			b4 = _ocean_physics.sample_vessel_buoyancy_4pt(Vector2(wx, wz), fwd2, right2, 31.0, 4.4)
			h_bow = b4.w
			h_stern = b4.w - tan(clampf(b4.y, -1.2, 1.2)) * 62.0
			h_mid = 2.0 * b4.x - 0.5 * (h_bow + h_stern)
			wave_roll_slope = tan(clampf(b4.z, -1.2, 1.2))
		var wave_blend := surf_factor * _buoyancy_blend
		var target_y := b4.x * wave_blend - _current_depth
		_heave_vel += ((target_y - global_position.y) * 9.5 - _heave_vel * 5.2) * dt
		global_position.y += _heave_vel * dt

		# Heavy semi-submerged cylindrical hull roll when surfaced (< 3.2m), fading cleanly to 0 below -8m!
		var shallow_surf := 1.0 - smoothstep(1.5, 3.2, _current_depth)
		var cyl_roll_gain := lerpf(0.50, 0.96 + clampf((wave_h - 0.55) * 0.24, 0.0, 0.44), shallow_surf)
		var cyl_sway := sin(_anim_t * 1.12 + wx * 0.025) * clampf((wave_h - 0.32) * 0.028, 0.0, 0.056) * shallow_surf * wave_blend
		var wave_pitch := clampf(b4.y * 0.68 * wave_blend, -0.125, 0.125)
		var wave_roll := clampf(b4.z * cyl_roll_gain * wave_blend + cyl_sway, -0.185, 0.185)
		if OceanPhysics != null and surf_factor > 0.01:
			var beam_dot: float = absf(right2.dot(OceanPhysics.wind_dir))
			if beam_dot > 0.65:
				var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
				wave_roll = clampf(wave_roll * (1.0 + 0.24 * beam_t * surf_factor), -0.21, 0.21)
		var raw_bow_slam := maxf(0.0, b4.w - b4.x) * clampf(maxf(_speed_mps, 0.0) / MAX_FORWARD_MPS, 0.0, 1.0) * shallow_surf * _buoyancy_blend
		_bow_slam_factor = lerpf(_bow_slam_factor, raw_bow_slam, clampf(dt * 4.5, 0.0, 1.0))

		# Authentic Hydroplane Dive/Surface Pitch:
		# - At 0 km/h (absf(surge_mps) < 0.6): pure ballast-tank vertical dive -> exact 0 deg nose pitch!
		# - Underway: pitch scales smoothly with depth command, depth rate & flow speed over hydroplanes!
		var surge_abs := absf(_speed_mps)
		var flow_pitch_gain := smoothstep(0.6, 5.5, surge_abs)
		var dir_pitch_scale := 1.0 if _speed_mps >= 0.0 else 0.35
		var flow_speed_scale := flow_pitch_gain * lerpf(0.58, 1.0, clampf((surge_abs - 2.0) / 12.0, 0.0, 1.0)) * dir_pitch_scale
		var rate_drive := clampf(_depth_rate_mps / 7.5, -1.0, 1.0)
		var dive_drive := clampf(_dive_cmd_norm * 0.55 + rate_drive * 0.45, -1.0, 1.0)
		var dive_pitch := -dive_drive * flow_speed_scale * 0.28

		# Coupled 6-DOF Turning Heel blended smoothly by submergence:
		# - Surfaced (surf_factor -> 1.0): 2-phase outward heel up to +7 deg on right turn (+rotation.z)
		# - Submerged (surf_factor -> 0.0): tall sail hydrodynamic lift inward bank up to -6 deg (-rotation.z)
		var surf_turn_heel := 0.0
		var sub_turn_heel := 0.0
		if _hydro != null:
			surf_turn_heel = clampf(_hydro.target_turn_heel_rad, -MAX_SURF_TURN_HEEL_RAD, MAX_SURF_TURN_HEEL_RAD)
			sub_turn_heel = clampf(
				_hydro.heel_rudder_term * 0.55 - _hydro.heel_centripetal_term * 0.62,
				-MAX_SUB_TURN_HEEL_RAD,
				MAX_SUB_TURN_HEEL_RAD
			)
		var turn_heel := lerpf(sub_turn_heel, surf_turn_heel, surf_factor) * _buoyancy_blend
		var target_pitch := wave_pitch + dive_pitch
		var target_roll := wave_roll + turn_heel

		var roll_k := lerpf(10.0, 7.6, shallow_surf)
		var roll_c := lerpf(5.6, 4.4, shallow_surf)
		_pitch_vel += ((target_pitch - _pitch_rad) * 9.5 - _pitch_vel * 5.4) * dt
		_roll_vel += ((target_roll - _roll_rad) * roll_k - _roll_vel * roll_c) * dt
		_pitch_rad = clampf(_pitch_rad + _pitch_vel * dt, -0.34, 0.34)
		_roll_rad = clampf(_roll_rad + _roll_vel * dt, -0.24, 0.24)

		rotation.y = _yaw
		if _hull_root != null:
			_hull_root.rotation.x = _pitch_rad
			_hull_root.rotation.z = _roll_rad

	# Persistent World-Space Curved Surface Wake Trail (1 DC; active ONLY when depth < 3.5m & moving!)
	var prop_wash_pwr := maxf(_hydro.prop_wash_strength if _hydro != null else 0.0, absf(_active_throttle))
	if _curved_wake != null and is_instance_valid(_curved_wake):
		if _is_moored_at_berth or _current_depth > 14.0:
			if _curved_wake.visible:
				_curved_wake.clear_trail()
		else:
			var wake_active := _current_depth < WAKE_MAX_DEPTH_M
			var wake_depth_fade := 1.0 - smoothstep(1.0, WAKE_MAX_DEPTH_M, _current_depth)
			var stern_world_xz := Vector2(global_position.x - fwd2.x * 30.0, global_position.z - fwd2.y * 30.0)
			var drift_rad: float = _hydro.drift_angle_rad if _hydro != null else 0.0
			_curved_wake.update_trail(
				dt,
				stern_world_xz,
				fwd2,
				right2,
				_speed_mps * wake_depth_fade,
				drift_rad,
				prop_wash_pwr * wake_depth_fade,
				wake_active
			)

	# Submarine 3D Bow Wave + Hull Foam Collars + 2-Tier Spray (dissolves smoothly with dive depth; 0 DC submerged/moored!)
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		var sub_surf_fade: float = clampf(1.0 - (_current_depth - 0.25) / 1.15, 0.0, 1.0)
		var is_surfaced := (not _is_moored_at_berth) and (_current_depth < 1.45)
		var sub_drift: float = _hydro.drift_angle_rad if _hydro != null else 0.0
		var sub_slam: float = 0.0
		if _speed_mps >= 0.0:
			var fwd_norm_s := clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
			var enc_boost: float = 0.0
			if _bow_encounter > 0.55 and _speed_mps > 1.0 and is_surfaced:
				enc_boost = clampf((_bow_encounter - 0.55) / 0.45, 0.0, 1.0) * clampf(fwd_norm_s, 0.25, 1.0) * 0.55 * sub_surf_fade
			sub_slam = clampf(_bow_slam_factor + fwd_norm_s * maxf(0.0, wave_h - 0.65) * 0.30 + enc_boost, 0.0, 1.6) * sub_surf_fade
		var fwd_n: Vector2 = fwd2.normalized() if fwd2.length_squared() > 1e-6 else Vector2(0.0, -1.0)
		var vfx_bow_enc: float = 0.5
		if OceanPhysics != null and OceanPhysics.wind_dir.length_squared() > 1e-6:
			vfx_bow_enc = clampf(0.5 - 0.5 * fwd_n.dot(OceanPhysics.wind_dir), 0.0, 1.0)
		var hull_y: float = global_position.y
		var pitch_sin: float = sin(_pitch_rad)
		var bow_world_y: float = hull_y + 31.0 * pitch_sin
		var stern_world_y: float = hull_y - 31.0 * pitch_sin
		var bow_submerge: float = maxf(0.0, h_bow - bow_world_y) if is_surfaced else 0.0
		var wind_side_signed: float = right2.dot(GameState.wind_dir_xz) if GameState != null else 0.0
		var roll_slope_local: float = clampf(wave_roll_slope - sin(_roll_rad), -0.45, 0.45)
		var hull_wave_profile: Vector4 = Vector4.ZERO
		if is_surfaced:
			hull_wave_profile = Vector4(
				h_bow - bow_world_y,
				h_mid - hull_y,
				h_stern - stern_world_y,
				roll_slope_local
			)
		_bow_wave_vfx.update_vfx(
			dt,
			_speed_mps * sub_surf_fade,
			sub_drift,
			sub_slam,
			is_surfaced,
			vfx_bow_enc,
			bow_submerge,
			wind_side_signed,
			0.0,
			hull_wave_profile
		)

	# Live Minimap / C4ISR / Interior Audio telemetry:
	# CurvedWakeTrail replaces the straight ocean-shader V-wake outdoors (sub_speed = 0.0 suppresses shader V-wake),
	# while exposing real speed inside submarine_interior (ocean hidden) for AudioManager compartment propulsion hum!
	if _game_state != null:
		_game_state.sub_pos = Vector2(global_position.x, global_position.z)
		_game_state.sub_dir = fwd2.normalized()
		_game_state.sub_speed = absf(_speed_mps) if _is_walking_interior else 0.0
		_game_state.sub_surf = surf_factor
		_game_state.sub_depth = _current_depth


func _update_vehicle_flag_wind() -> void:
	if _sail_flag_mat == null:
		return
	var wind_dir_xz: Vector2 = GameState.wind_dir_xz if GameState != null else Vector2(-0.70710678, 0.70710678)
	var wind_mps: float = (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) if GameState != null else 0.0
	var ship_vel_xz := Vector2.ZERO
	if not _is_moored_at_berth:
		if _hydro != null:
			ship_vel_xz = _hydro.world_vel_xz
		else:
			ship_vel_xz = Vector2(-sin(_yaw), -cos(_yaw)) * _speed_mps
	var apparent_w: Vector2 = wind_dir_xz * wind_mps - ship_vel_xz
	var app_spd_mps: float = apparent_w.length()
	var app_dir: Vector2 = (apparent_w / app_spd_mps) if app_spd_mps > 0.05 else wind_dir_xz
	if app_dir.length_squared() <= 1e-6:
		app_dir = Vector2(-0.70710678, 0.70710678)
	else:
		app_dir = app_dir.normalized()
	var app_str: float = GameState.wind_kmh_to_strength(app_spd_mps * 3.6) if GameState != null else 0.45
	var flag_ph: float = OceanPhysics.flag_phase if OceanPhysics != null else 0.0
	_sail_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_DIR, app_dir)
	_sail_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_STR, app_str)
	_sail_flag_mat.set_shader_parameter(PARAM_FLAG_PHASE, flag_ph)


func _update_subsystems(delta: float, throttle: float) -> void:
	# 1. 7-Bladed Skewed Bronze Propeller spin proportional to propulsion speed & throttle
	if _propeller_pivot != null and not _is_moored_at_berth:
		var eff_thr := _active_throttle if absf(_active_throttle) > 0.02 else throttle
		var drive_rate := _speed_mps * 0.85 + eff_thr * 2.2
		if absf(drive_rate) > 0.02:
			_propeller_pivot.rotation.z = wrapf(_propeller_pivot.rotation.z + drive_rate * delta, -PI, PI)

	# 1B. Articulated Cruciform Stern Rudder & Bow/Stern Hydroplanes
	if _stern_rudder_pivot != null and is_instance_valid(_stern_rudder_pivot):
		var phys_rud_rad: float = 0.0 if _is_moored_at_berth else (_hydro.rudder_rad if _hydro != null else (_rudder * MAX_RUDDER_RAD))
		_stern_rudder_pivot.rotation.y = phys_rud_rad

	var target_stern_plane := 0.0
	var target_bow_plane := 0.0
	if not _is_moored_at_berth:
		var rate_drive := clampf(_depth_rate_mps / 7.5, -1.0, 1.0)
		var plane_cmd := clampf(_dive_cmd_norm * 0.72 + rate_drive * 0.28, -1.0, 1.0)
		# Gentle underway pitch-stabilization trim when holding level depth
		if absf(plane_cmd) < 0.04 and absf(_speed_mps) > 1.2:
			plane_cmd = clampf(_pitch_rad * 0.45, -0.22, 0.22)
		# Diving (plane_cmd > 0): Bow planes nose DOWN (-rotation.x), Stern planes trailing edge DOWN (+rotation.x)
		target_bow_plane = -plane_cmd * MAX_HYDROPLANE_RAD
		target_stern_plane = plane_cmd * MAX_HYDROPLANE_RAD
	var plane_step := HYDROPLANE_SLEW_RPS * minf(delta, 0.05)
	_stern_planes_rad = move_toward(_stern_planes_rad, target_stern_plane, plane_step)
	_bow_planes_rad = move_toward(_bow_planes_rad, target_bow_plane, plane_step)
	if _stern_planes_pivot != null and is_instance_valid(_stern_planes_pivot):
		_stern_planes_pivot.rotation.x = _stern_planes_rad
	if _bow_planes_pivot != null and is_instance_valid(_bow_planes_pivot):
		_bow_planes_pivot.rotation.x = _bow_planes_rad

	# 2. Three Retractable Sail Masts (Attack Periscope, Surface Search Radar, Diesel Snorkel)
	# Keep attack periscope stowed (0 DC) unless periscope mode is active -> 4-6 active DCs in every state!
	var desired_peri := 1.0 if _periscope_mode else 0.0
	_periscope_ext = lerpf(_periscope_ext, desired_peri, clampf(delta * 3.0, 0.0, 1.0))
	if _periscope_mast != null:
		_periscope_mast.position.y = lerpf(4.20, 7.80, _periscope_ext)
		_periscope_mast.rotation.y = _periscope_yaw if _periscope_mode else lerp_angle(_periscope_mast.rotation.y, 0.0, clampf(delta * 3.0, 0.0, 1.0))
		_periscope_mast.visible = (_periscope_ext > 0.04) or _periscope_mode

	var desired_radar := 1.0 if _current_depth < 3.5 else 0.0
	_radar_mast_ext = lerpf(_radar_mast_ext, desired_radar, clampf(delta * 2.4, 0.0, 1.0))
	if _radar_mast != null:
		_radar_mast.position.y = lerpf(4.15, 7.55, _radar_mast_ext)
		_radar_mast.visible = (_radar_mast_ext > 0.04)
		if _radar_mast.visible and (not _is_moored_at_berth or _is_controlling):
			_radar_mast.rotation.y = wrapf(_radar_mast.rotation.y + delta * 0.85, -PI, PI)

	var desired_snorkel := 1.0 if _current_depth <= 12.5 else 0.0
	_snorkel_mast_ext = lerpf(_snorkel_mast_ext, desired_snorkel, clampf(delta * 2.2, 0.0, 1.0))
	if _snorkel_mast != null:
		_snorkel_mast.position.y = lerpf(4.15, 7.15, _snorkel_mast_ext)
		_snorkel_mast.visible = (_snorkel_mast_ext > 0.04)

	# 3. Fold-down Dorsal Safety Railings & Aft Sail Vietnam National Flag (tuck/hide when diving!)
	var surfaced_trim := (_current_depth < 1.2)
	if _deck_railings != null:
		_deck_railings.visible = surfaced_trim
	if _sail_flag != null:
		_sail_flag.visible = surfaced_trim
		if surfaced_trim:
			_update_vehicle_flag_wind()

	# 4. Underwater Volumetric Bow Floodlight Cone (auto on when submerged > 6m or night, overrideable!)
	var nf: float = _game_state.night_factor if _game_state != null else 0.0
	var auto_on := _current_depth > 6.0 or nf > 0.55
	var flood_on := (_floodlight_manual == 1) or (_floodlight_manual == 0 and auto_on)
	if _floodlight_cone != null:
		_floodlight_cone.visible = flood_on
	if _floodlight_lens_mat != null:
		_floodlight_lens_mat.emission_energy_multiplier = 4.2 if flood_on else 0.2

	var disable_col := _is_controlling or _current_depth >= 6.0
	if _hull_collider != null:
		_hull_collider.disabled = disable_col
	if _sail_collider != null:
		_sail_collider.disabled = disable_col

	# 5. Departure horn acoustic pulse ring animation
	if _horn_pulse_t > 0.0:
		_horn_pulse_t = maxf(0.0, _horn_pulse_t - delta)
		var u := 1.0 - (_horn_pulse_t / 2.2)
		if _horn_ring != null:
			_horn_ring.visible = _horn_pulse_t > 0.01
			var s := 1.0 + u * 8.5
			_horn_ring.scale = Vector3(s, 1.0 + u * 2.0, s)
		if _horn_ring_mat != null:
			_horn_ring_mat.albedo_color.a = (1.0 - u) * 0.65
	elif _horn_ring != null and _horn_ring.visible:
		_horn_ring.visible = false


func _update_weapons(delta: float) -> void:
	# Update active Klub-S (3M-54E) cruise missiles (clean water/launch breach -> smooth pitchover -> supersonic cruise)
	for entry in _vls_pool:
		if not entry["active"]:
			continue
		var age: float = entry["age"] + delta
		entry["age"] = age
		var node: Node3D = entry["node"]
		if age >= 6.5:
			entry["active"] = false
			node.visible = false
			continue

		var pos: Vector3 = entry["pos"]
		var hdir: Vector3 = entry["horiz_dir"]
		var dir: Vector3 = Vector3.UP
		if age < 1.35:
			dir = Vector3.UP
			entry["speed"] = lerpf(18.0, 58.0, age / 1.35)
		else:
			var t := clampf((age - 1.35) / 1.45, 0.0, 1.0)
			dir = Vector3.UP.lerp((hdir + Vector3(0.0, 0.24, 0.0)).normalized(), t).normalized()
			entry["speed"] = minf(185.0, float(entry["speed"]) + 65.0 * delta)

		pos += dir * float(entry["speed"]) * delta
		entry["pos"] = pos
		entry["dir"] = dir
		node.global_position = pos
		# Cylinder mesh points along +Y, align +Y with velocity vector `dir`
		var up_axis := dir.normalized()
		var side_ref := Vector3.RIGHT if absf(up_axis.x) < 0.9 else Vector3.FORWARD
		var x_axis := side_ref.cross(up_axis).normalized()
		var z_axis := x_axis.cross(up_axis).normalized()
		node.basis = Basis(x_axis, up_axis, z_axis)

	# Update active 533mm heavyweight bow torpedoes (dynamic live-target homing + island collision guard!)
	for entry in _torp_pool:
		if not entry["active"]:
			continue
		var age: float = float(entry["age"]) + delta
		entry["age"] = age
		var max_age: float = float(entry.get("max_age", 6.0))
		var node: Node3D = entry["node"]
		var pos: Vector3 = entry["pos"] as Vector3
		var dir: Vector3 = entry["dir"] as Vector3
		var has_tgt: bool = bool(entry.get("has_target", false))
		var tid: String = str(entry.get("target_id", ""))

		if has_tgt:
			var txz: Vector2 = entry.get("target_xz", Vector2.ZERO) as Vector2
			var ex_live := _resolve_exercise_dir()
			if ex_live != null and ex_live.has_method("is_exercise_active") and bool(ex_live.call("is_exercise_active")):
				if not tid.is_empty():
					if ex_live.has_method("is_target_alive") and bool(ex_live.call("is_target_alive", tid)):
						var live_p: Vector3 = ex_live.call("get_target_live_pos", tid, Vector3(txz.x, 0.0, txz.y)) as Vector3
						txz = Vector2(live_p.x, live_p.z)
						entry["target_xz"] = txz
					elif ex_live.has_method("get_nearest_alive_target"):
						var next_t: Dictionary = ex_live.call("get_nearest_alive_target", pos, "SEA") as Dictionary
						if not next_t.is_empty():
							var np := next_t.get("pos", Vector3.ZERO) as Vector3
							if Vector2(np.x - pos.x, np.z - pos.z).length() <= 450.0:
								tid = str(next_t.get("id", ""))
								txz = Vector2(np.x, np.z)
								entry["target_id"] = tid
								entry["target_xz"] = txz
							else:
								tid = ""
								entry["target_id"] = ""

			var to_t := Vector3(txz.x - pos.x, 0.0, txz.y - pos.z)
			var dist_t := to_t.length()
			if age > 0.65 and dist_t > 1.0:
				var desired_h := to_t / dist_t
				var wy_t := float(_ocean_physics.sample_wave_height(pos.x, pos.z)) if (_ocean_physics != null and _ocean_physics.has_method("sample_wave_height")) else 0.0
				var target_y := (wy_t - 1.2) if dist_t < 280.0 else maxf(pos.y, wy_t - 14.0)
				var vy_dir := clampf((target_y - pos.y) * 0.08, -0.38, 0.38)
				var desired_3d := Vector3(desired_h.x, vy_dir, desired_h.z).normalized()
				dir = dir.lerp(desired_3d, clampf(delta * 2.2, 0.0, 1.0)).normalized()
				entry["dir"] = dir
			if dist_t < 26.0:
				entry["active"] = false
				entry["target_id"] = ""
				node.visible = false
				var wy_hit := float(_ocean_physics.sample_wave_height(pos.x, pos.z)) if (_ocean_physics != null and _ocean_physics.has_method("sample_wave_height")) else 0.0
				var hit_p := Vector3(pos.x, wy_hit, pos.z)
				var msim := _resolve_missile_sim()
				if msim != null and msim.has_method("spawn_shore_or_water_impact"):
					msim.call("spawn_shore_or_water_impact", hit_p, false, 1.45)
				if AudioManager != null and AudioManager.has_method("play_missile_explosion"):
					AudioManager.call("play_missile_explosion")
				if ex_live != null and ex_live.has_method("is_exercise_active") and bool(ex_live.call("is_exercise_active")) and ex_live.has_method("register_weapon_hit"):
					ex_live.call("register_weapon_hit", hit_p, 38.0, 100.0, "Ngư lôi 533mm", "Kilo 636 HQ-182")
				continue
			if age >= max_age:
				entry["active"] = false
				entry["target_id"] = ""
				node.visible = false
				continue
		elif age >= max_age:
			entry["active"] = false
			entry["target_id"] = ""
			node.visible = false
			continue

		pos += dir * float(entry["speed"]) * delta
		if _torpedo_hits_island(pos.x, pos.z):
			entry["active"] = false
			entry["target_id"] = ""
			node.visible = false
			var wy_isl := float(_ocean_physics.sample_wave_height(pos.x, pos.z)) if (_ocean_physics != null and _ocean_physics.has_method("sample_wave_height")) else 0.0
			var msim_i := _resolve_missile_sim()
			if msim_i != null and msim_i.has_method("spawn_shore_or_water_impact"):
				msim_i.call("spawn_shore_or_water_impact", Vector3(pos.x, maxf(wy_isl, 0.2), pos.z), false, 0.72)
			continue

		entry["pos"] = pos
		node.global_position = pos
		if dir.length_squared() > 0.01:
			node.look_at(pos + dir * 20.0, Vector3.UP)


func _torpedo_hits_island(wx: float, wz: float) -> bool:
	if _ocean_physics != null:
		if _ocean_physics.has_method("is_inside_island_plateau") and bool(_ocean_physics.call("is_inside_island_plateau", wx, wz, -0.10)):
			return true
		for sm: Vector4 in _ocean_physics.SAT_ISLAND_MASKS:
			if sm.z <= 0.001 or sm.w <= 0.001:
				continue
			var ex := (wx - sm.x) / sm.z
			var ez := (wz - sm.y) / sm.w
			if ex * ex + ez * ez <= 1.02 * 1.02:
				return true
	return false


func _update_cameras(delta: float) -> void:
	if _chase_pivot != null:
		var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
		if is_user_looking or _periscope_mode:
			_cam_idle_timer = 0.0
		elif _is_controlling:
			_cam_idle_timer += delta
		var moving_or_steering := (absf(_speed_mps) > 0.4) or (absf(_rudder) > 0.04) or (absf(_touch_rudder) > 0.04)
		if _is_controlling and not _periscope_mode and not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
			_orbit_yaw = lerp_angle(_orbit_yaw, 0.0, clampf(delta * 2.3, 0.0, 1.0))
			_orbit_pitch = lerpf(_orbit_pitch, -0.18, clampf(delta * 2.0, 0.0, 1.0))
		# Smooth hull-yaw chase pivot lag so submarine rudder turns glide gracefully behind stern!
		_cam_follow_yaw = lerp_angle(_cam_follow_yaw, _yaw, clampf(delta * 3.8, 0.0, 1.0))
		var yaw_lag := angle_difference(_yaw, _cam_follow_yaw)
		_chase_pivot.rotation.y = wrapf(yaw_lag + _orbit_yaw, -PI, PI)
		_chase_pivot.rotation.x = clampf(_orbit_pitch, -0.58, 0.32)
	if _periscope_cam != null:
		_periscope_cam.rotation.x = clampf(_periscope_pitch, -0.35, 0.35)


func _pick_starting_waypoint(route: Array[Vector2]) -> int:
	if route.size() <= 1:
		return 0
	var cur := Vector2(global_position.x, global_position.z)
	if cur.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0:
		return 0
	var best_idx := 0
	var best_d := INF
	for i in range(route.size() - 1):
		var d := cur.distance_to(route[i])
		if d < best_d:
			best_d = d
			best_idx = i
	if best_d < 35.0 and best_idx + 1 < route.size():
		best_idx += 1
	return best_idx


func _route_from_id(route_id: String) -> Array[Vector2]:
	match route_id:
		"north": return NORTH_PATROL_WAYPOINTS
		"rescue": return RESCUE_WAYPOINTS
		_: return PATROL_WAYPOINTS


# ==============================================================================
# PUBLIC TACTICAL & AI XO AUTOPILOT APIs (callable from Island, HUD, or Aboard!)
# ==============================================================================
func _reset_ap_stall_state() -> void:
	_ap_stall_timer = 0.0
	_ap_stall_anchor = Vector2(global_position.x, global_position.z)
	_ap_unstick_timer = 0.0
	_ap_hit_this_frame = false


func start_autopilot_patrol() -> void:
	_ap_route_id = "patrol"
	_ap_route = PATROL_WAYPOINTS
	_ap_mission_label = "Tuần tra AI"
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	var near_berth := Vector2(global_position.x, global_position.z).distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0
	_ap_phase = 1 if near_berth else 2
	_ap_wp_idx = _pick_starting_waypoint(_ap_route)
	_ap_timer = 0.0
	_reset_ap_stall_state()
	_horn_pulse_t = 2.2
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Kéo còi rời bến! Kilo 636 HQ-182 Hà Nội xuất kích tuần tra Trường Sa!")


func start_north_patrol() -> void:
	_ap_route_id = "north"
	_ap_route = NORTH_PATROL_WAYPOINTS
	_ap_mission_label = "Tuần tra Tuyến Bắc"
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	var near_berth := Vector2(global_position.x, global_position.z).distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0
	_ap_phase = 1 if near_berth else 2
	_ap_wp_idx = _pick_starting_waypoint(_ap_route)
	_ap_timer = 0.0
	_reset_ap_stall_state()
	_horn_pulse_t = 2.6
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Kéo còi rời cầu cảng! Kilo 636 HQ-182 xuất kích tuần tra Tuyến Bắc hướng Song Tử Tây!")


func start_rescue_mission() -> void:
	_ap_route_id = "rescue"
	_ap_route = RESCUE_WAYPOINTS
	_ap_mission_label = "Cứu hộ ngoài khơi"
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	var near_berth := Vector2(global_position.x, global_position.z).distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0
	_ap_phase = 1 if near_berth else 2
	_ap_wp_idx = _pick_starting_waypoint(_ap_route)
	_ap_timer = 0.0
	_reset_ap_stall_state()
	_horn_pulse_t = 2.6
	_floodlight_manual = 1
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Kilo 636 HQ-182 bật đèn hiệu xuất kích cứu hộ ngư dân ngoài khơi và sẽ tự quay về neo cầu cảng!")


func start_gps_autopilot(target_xz: Vector2, label: String = "") -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var route: Array[Vector2] = []
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, target_xz, false)
	if route.is_empty():
		route = [target_xz]
	var final_wp := route[route.size() - 1]
	_ap_route_id = "gps"
	_ap_route = route
	_ap_mission_label = "Tự Lái GPS" if label.is_empty() else ("GPS: " + label)
	_ap_silent = false
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	_ap_phase = 1 if _is_moored_at_berth else 2
	_ap_wp_idx = 0
	_ap_timer = 0.0
	_reset_ap_stall_state()
	_horn_pulse_t = 2.0 if _is_moored_at_berth else 0.0
	var tag := ("[%s] " % label) if not label.is_empty() else ""
	var depth_note := " (nổi mặt nước)" if _target_depth < 1.0 else (" (giữ độ sâu -%.0fm)" % _target_depth)
	submarine_announcement.emit("[Kilo 636] Phó Thuyền Trưởng AI: Bắt đầu tự hành tới điểm GPS %s(%.0f, %.0f)%s!" % [tag, final_wp.x, final_wp.y, depth_note])


func command_goto_world_xz(target_xz: Vector2) -> void:
	var clamped_xz := target_xz
	if _ocean_physics != null and _ocean_physics.has_method("clamp_marine_destination"):
		clamped_xz = _ocean_physics.call("clamp_marine_destination", target_xz, false) as Vector2
	if autopilot_mission and _ap_route_id == "gps" and _ap_phase == 2 and not _ap_route.is_empty():
		var cur_end := _ap_route[_ap_route.size() - 1]
		if cur_end.distance_to(clamped_xz) < 28.0:
			return
	var cur := Vector2(global_position.x, global_position.z)
	var route: Array[Vector2] = []
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, clamped_xz, false)
	if route.is_empty():
		route = [clamped_xz]
	if _is_moored_at_berth:
		_set_moored_at_berth(false)
	_ap_route_id = "gps"
	_ap_route = route
	_ap_mission_label = "Đội Hình Hạm Đội"
	_ap_silent = true
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	_ap_phase = 2
	_ap_wp_idx = 0
	_ap_timer = 0.0
	_reset_ap_stall_state()
	_horn_pulse_t = 0.0


func _build_safe_return_route(cur: Vector2) -> Array[Vector2]:
	var wps: Array[Vector2] = []
	# Approach via open South channel (133.5, 210) -> channel gate (133.5, 142) -> berth_align (133.5, 128)
	# -> Phase 2.5 open-channel thruster pivot South (yaw = PI) -> Phase 3 smooth astern glide into (133.5, 58.0)!
	var outer_align := RETURN_OUTER_ALIGN
	var gate := RETURN_BASIN_GATE
	var berth_align := RETURN_BERTH_ALIGN

	# Already inside Finger Pier 2 West approach channel or open Pier 1/2 basin (strictly West of Finger Pier 2 x = 137)
	if cur.x >= 40.0 and cur.x <= 136.5 and cur.y >= 32.0 and cur.y <= 148.0:
		wps.append(berth_align)
		return wps

	# Already in open South pocket aligned directly south of Finger Pier 2 West channel -> enter gate cleanly!
	if cur.x >= 50.0 and cur.x <= 155.0 and cur.y > 148.0 and cur.y <= 275.0:
		wps.append(gate)
		wps.append(berth_align)
		return wps

	# Open South / SW / SE sea corridors: direct obstacle-free routing south of Outer Pier (z <= 158) & SE Breakwater (z <= 132)
	var in_south_west_corridor := (cur.x >= -900.0 and cur.x <= 136.5 and cur.y >= 55.0 and cur.y <= 900.0)
	var in_south_east_corridor := (cur.x > 136.5 and cur.x <= 900.0 and cur.y >= 136.0 and cur.y <= 900.0)
	if in_south_west_corridor or in_south_east_corridor:
		# Approaching from East of Outer Frigate Pier (x > 410, z < 182): clear south of Outer Pier (Z=158) FIRST!
		if cur.x > 410.0 and cur.y < 182.0:
			wps.append(Vector2(470.0, 198.0))
			wps.append(Vector2(355.0, 192.0))
		elif cur.x > 330.0 and cur.y < 182.0:
			wps.append(Vector2(355.0, 192.0))
		if cur.distance_to(outer_align) > 36.0:
			wps.append(outer_align)
		wps.append(gate)
		wps.append(berth_align)
		return wps

	# General offshore / North / Inner East harbor fallback via OceanPhysics safe router to outer_align
	if cur.distance_to(outer_align) > 36.0 and _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		var routed: Array[Vector2] = _ocean_physics.call("build_safe_marine_route", cur, outer_align, false)
		for wp in routed:
			if wp.distance_to(outer_align) > 35.0 and wp.distance_to(gate) > 35.0:
				wps.append(wp)
	if wps.is_empty() or wps[wps.size() - 1].distance_to(outer_align) > 14.0:
		wps.append(outer_align)
	wps.append(gate)
	wps.append(berth_align)
	return wps


func recall_to_berth() -> void:
	var tree := get_tree()
	if tree != null:
		var fleet_mgr := tree.get_first_node_in_group("fleet_command_manager")
		if fleet_mgr != null and fleet_mgr.has_method("clear_ship_orders"):
			fleet_mgr.call("clear_ship_orders", "kilo636")

	if _is_moored_at_berth:
		autopilot_mission = false
		_ap_phase = 0
		_ap_mission_label = "Neo Quân Cảng"
		submarine_announcement.emit("[Kilo 636] Tàu ngầm HQ-182 Hà Nội hiện đã neo đậu an toàn tại Bến Tây Cầu Cảng Nhánh 2.")
		return
	var cur := Vector2(global_position.x, global_position.z)
	_ap_route_id = "return"
	_ap_route = _build_safe_return_route(cur)
	_ap_mission_label = "Tự Động Neo Cảng"
	_target_depth = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	_ap_wp_idx = 0
	_ap_timer = 0.0
	_ap_stall_timer = 0.0
	_ap_stall_anchor = cur
	_ap_unstick_timer = 0.0
	_ap_hit_this_frame = false
	var in_basin := cur.x >= 55.0 and cur.x <= 136.5 and cur.y >= 46.0 and cur.y <= 145.0
	if cur.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 26.0 and cur.x <= 136.5 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.16:
		_ap_phase = 3
	elif in_basin or cur.distance_to(RETURN_BERTH_ALIGN) <= 24.0:
		_ap_phase = 5
	else:
		_ap_phase = 2
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Nhận lệnh Neo Cảng! Kilo 636 HQ-182 nổi mặt nước & lùi cập Bến Tây Cầu Cảng Nhánh 2 (133.5, 58).")


func is_rth_active() -> bool:
	return autopilot_mission and (_ap_route_id == "return" or _ap_phase == 5 or _ap_phase == 3)


func get_active_route_xz() -> PackedVector2Array:
	_ap_route_cache.clear()
	if not autopilot_mission or _is_moored_at_berth or _ap_phase == 0 or _ap_phase == 4:
		return _ap_route_cache
	var berth_xz := Vector2(BERTH_POS.x, BERTH_POS.z)
	if _ap_phase == 3:
		_ap_route_cache.append(berth_xz)
		return _ap_route_cache
	if _ap_phase == 5:
		_ap_route_cache.append(RETURN_BERTH_ALIGN)
		_ap_route_cache.append(berth_xz)
		return _ap_route_cache
	var route := _ap_route if not _ap_route.is_empty() else PATROL_WAYPOINTS
	for i: int in range(_ap_wp_idx, route.size()):
		_ap_route_cache.append(route[i])
	if _ap_route_id != "gps":
		_ap_route_cache.append(berth_xz)
	return _ap_route_cache


func get_autopilot_save_state() -> Dictionary:
	return {
		"autopilot": autopilot_mission,
		"ap_phase": _ap_phase,
		"ap_wp_idx": _ap_wp_idx,
		"ap_route_id": _ap_route_id,
		"ap_mission_label": _ap_mission_label,
	}


func restore_autopilot_state(st: Dictionary) -> void:
	_ap_route_id = str(st.get("ap_route_id", "patrol"))
	_ap_mission_label = str(st.get("ap_mission_label", "Neo Quân Cảng"))
	autopilot_mission = bool(st.get("autopilot", false))
	_ap_phase = int(st.get("ap_phase", 2 if autopilot_mission else 0))
	var rebuilt_dynamic_route := false
	if _ap_route_id == "return":
		_ap_route = _build_safe_return_route(Vector2(global_position.x, global_position.z))
		rebuilt_dynamic_route = true
	elif _ap_route_id == "gps":
		if _game_state != null and bool(_game_state.gps_active):
			var gp: Vector3 = _game_state.gps_target
			_ap_route = _ocean_physics.call("build_safe_marine_route", Vector2(global_position.x, global_position.z), Vector2(gp.x, gp.z), false) if (_ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route")) else [Vector2(gp.x, gp.z)]
			rebuilt_dynamic_route = true
		else:
			autopilot_mission = false
			_ap_phase = 0
			_ap_route_id = "patrol"
			_ap_route = PATROL_WAYPOINTS
	else:
		_ap_route = _route_from_id(_ap_route_id)
	_ap_wp_idx = 0 if rebuilt_dynamic_route else clampi(int(st.get("ap_wp_idx", 0)), 0, maxi(0, _ap_route.size() - 1))
	_ap_timer = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_active_throttle = 0.0
	_touch_rudder = 0.0
	_rudder = 0.0
	_bow_slam_factor = 0.0
	_depth_rate_mps = 0.0
	_dive_cmd_norm = 0.0
	_stern_planes_rad = 0.0
	_bow_planes_rad = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	_cam_follow_yaw = _yaw
	if _hydro != null:
		_hydro.reset_motion(false)
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _stern_rudder_pivot != null and is_instance_valid(_stern_rudder_pivot):
		_stern_rudder_pivot.rotation = Vector3.ZERO
	if _stern_planes_pivot != null and is_instance_valid(_stern_planes_pivot):
		_stern_planes_pivot.rotation = Vector3.ZERO
	if _bow_planes_pivot != null and is_instance_valid(_bow_planes_pivot):
		_bow_planes_pivot.rotation = Vector3.ZERO

	# Re-evaluate moored state cleanly (also migrates legacy Pier 1 (68.0, 16.5..18.0) moored saves onto Finger Pier 2 West!)
	var legacy_pier1_moored := (
		(not autopilot_mission)
		and (_current_depth < 0.5)
		and (Vector2(global_position.x - 68.0, global_position.z - 16.5).length() < 3.0)
		and (absf(angle_difference(_yaw, PI * 0.5)) < 0.25)
	)
	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	var near_berth := legacy_pier1_moored or ((not autopilot_mission) and (_current_depth < 0.5) and (d_berth < 2.2) and (absf(angle_difference(_yaw, BERTH_YAW)) < 0.20))
	if near_berth:
		_set_moored_at_berth(true)
	else:
		_set_moored_at_berth(false)
		_buoyancy_blend = 1.0
	_sync_transform_and_wake(0.016)
	_sync_ocean_ship_footprint()


func import_save_dict(data: Dictionary) -> void:
	if data.is_empty():
		reset_for_session()
		return
	var sp: Variant = data.get("pos")
	if sp is Array and (sp as Array).size() == 3:
		global_position = Vector3(float(sp[0]), float(sp[1]), float(sp[2]))
	_yaw = float(data.get("yaw", BERTH_YAW))
	_current_depth = clampf(float(data.get("depth", 0.0)), 0.0, MAX_DEPTH_M)
	_target_depth = clampf(float(data.get("target_depth", 0.0)), 0.0, MAX_DEPTH_M)
	_speed_mps = 0.0
	clear_interior_walk_and_throttle()
	restore_autopilot_state({
		"autopilot": bool(data.get("autopilot", false)),
		"ap_phase": int(data.get("ap_phase", 2 if bool(data.get("autopilot", false)) else 0)),
		"ap_wp_idx": int(data.get("ap_wp_idx", 0)),
		"ap_route_id": str(data.get("ap_route_id", "patrol")),
		"ap_mission_label": str(data.get("ap_label", "Neo Quân Cảng")),
	})


func reset_for_session() -> void:
	clear_interior_walk_and_throttle()
	clear_active_projectiles()
	global_position = BERTH_POS
	_yaw = BERTH_YAW
	rotation = Vector3(0.0, BERTH_YAW, 0.0)
	_current_depth = 0.0
	_target_depth = 0.0
	_speed_mps = 0.0
	restore_autopilot_state({
		"autopilot": false,
		"ap_phase": 0,
		"ap_wp_idx": 0,
		"ap_route_id": "patrol",
		"ap_mission_label": "Neo Quân Cảng",
	})


func set_target_depth(depth_m: float) -> void:
	if autopilot_mission:
		autopilot_mission = false
		_ap_phase = 0
	if _is_moored_at_berth and not _is_controlling:
		_target_depth = 0.0
		return
	_target_depth = clampf(depth_m, 0.0, MAX_DEPTH_M)
	if _target_depth > 0.5 and _is_moored_at_berth:
		_set_moored_at_berth(false)


func set_ai_target_depth(depth_m: float) -> void:
	# [H7] Keep idle-moored submarine strictly surfaced (_target_depth = 0.0) at Pier 1 until underway!
	if _is_moored_at_berth and not autopilot_mission and absf(_speed_mps) <= 0.35 and not _use_throttle_override:
		_target_depth = 0.0
		return
	# Store desired tactical depth directly without truncating in shallow harbor water;
	# _step_ballast_and_propulsion() dynamically enforces real-time seabed clearance each tick ([HIGH-10])
	_target_depth = clampf(depth_m, 0.0, MAX_DEPTH_M)
	if _target_depth > 0.5 and _is_moored_at_berth:
		if autopilot_mission or absf(_speed_mps) > 0.35 or _use_throttle_override:
			_set_moored_at_berth(false)


func set_throttle_override(throttle_norm: float) -> void:
	_throttle_override = clampf(throttle_norm, -1.0, 1.0)
	_use_throttle_override = absf(_throttle_override) > 0.02
	if autopilot_mission:
		autopilot_mission = false
		_ap_phase = 0
		_ap_mission_label = "Thủ Trưởng Trực Tiếp Lái"
		submarine_announcement.emit("Chỉ Huy Trưởng chuyển sang lái trực tiếp (EOT) tàu ngầm Kilo 636 HQ-182!")
	if _use_throttle_override and _is_moored_at_berth:
		_set_moored_at_berth(false)
		submarine_announcement.emit("Tháo dây neo & thu cầu lên tàu — Kilo 636 HQ-182 Hà Nội rời cầu cảng!")


func set_touch_rudder(rudder_in: float) -> void:
	_touch_rudder = clampf(rudder_in, -1.0, 1.0)


func get_sub_telemetry_dict() -> Dictionary:
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var nf: float = _game_state.night_factor if _game_state != null else 0.0
	var flood_on := (_floodlight_manual == 1) or (_floodlight_manual == 0 and (_current_depth > 6.0 or nf > 0.55))
	var cur_draft_m: float = DRAFT_M + _current_depth
	var water_depth_m: float = float(_ocean_physics.sample_seabed_depth(global_position.x, global_position.z)) if _has_seabed_depth else 18.0
	var ukc_m: float = float(_ocean_physics.sample_under_keel_clearance(global_position.x, global_position.z, cur_draft_m)) if _has_ukc else maxf(0.0, water_depth_m - cur_draft_m)
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	return {
		"speed_kmh": spd_kmh,
		# Backward-compatible numeric key for Wave 3 HUD / CommandManager
		"knots": spd_kmh * 0.539957,
		"speed_mps": _speed_mps,
		"depth": _current_depth,
		"target_depth": _target_depth,
		"water_depth_m": water_depth_m,
		"ukc_m": ukc_m,
		"heading": hdg,
		"pwr_pct": _reactor_power_pct,
		"rudder": _rudder,
		"heel_deg": rad_to_deg(_roll_rad),
		"pitch_deg": rad_to_deg(_pitch_rad),
		"drift_deg": _hydro.get_drift_deg() if (_hydro != null and not _is_moored_at_berth) else 0.0,
		"yaw_rate_dps": _hydro.get_yaw_rate_dps() if (_hydro != null and not _is_moored_at_berth) else 0.0,
		"stern_planes_deg": rad_to_deg(_stern_planes_rad),
		"bow_planes_deg": rad_to_deg(_bow_planes_rad),
		"throttle": _throttle_override if _use_throttle_override else (clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0) if _speed_mps < 0.0 else clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)),
		"floodlight_on": flood_on,
		"periscope_on": _periscope_mode,
		"cam_mode": 1 if _periscope_mode else 0,
		"autopilot_active": autopilot_mission,
		"autopilot_mode": _ap_route_id if autopilot_mission else "",
		"moored": _is_moored_at_berth,
		"walking_interior": _is_walking_interior,
		"mission_label": _ap_mission_label if autopilot_mission else ("Đang đi trong khoang" if _is_walking_interior else ("Đang trực tiếp lái" if _is_controlling else "Neo Bến Tây Cầu 2 (HQ-182)")),
	}


func is_autopilot_active() -> bool:
	return autopilot_mission


func is_moored_at_berth() -> bool:
	return _is_moored_at_berth


func is_walking_interior() -> bool:
	return _is_walking_interior


func is_near_berth_surface(max_dist_m: float = 28.0, max_depth_m: float = 1.5, max_speed_mps: float = 0.8) -> bool:
	if _is_moored_at_berth:
		return true
	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	return d_berth < max_dist_m and _current_depth < max_depth_m and absf(_speed_mps) < max_speed_mps


func clear_interior_walk_and_throttle() -> void:
	_is_walking_interior = false
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0


func enter_interior_walk_mode() -> void:
	_is_controlling = false
	_is_walking_interior = true
	_periscope_mode = false
	_periscope_ext = 0.0
	_periscope_yaw = 0.0
	_periscope_pitch = 0.0
	if _periscope_mast != null and is_instance_valid(_periscope_mast):
		_periscope_mast.position.y = 4.20
		_periscope_mast.rotation.y = 0.0
		_periscope_mast.visible = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	if _chase_cam != null:
		_chase_cam.current = false
	if _periscope_cam != null:
		_periscope_cam.current = false
		_periscope_cam.rotation.x = 0.0
	if not autopilot_mission and absf(_speed_mps) > 0.45 and not _use_throttle_override:
		if _speed_mps < 0.0:
			var rev_r := clampf(absf(_speed_mps) / MAX_REVERSE_MPS, 0.0, 1.0)
			_throttle_override = -clampf(rev_r * rev_r * 0.85 + rev_r * 0.15, 0.08, 1.0)
		else:
			var fwd_r := clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
			_throttle_override = clampf(fwd_r * fwd_r * 0.85 + fwd_r * 0.15, 0.08, 1.0)
		_use_throttle_override = true


func exit_interior_walk_mode(player: Node3D = null) -> void:
	_is_walking_interior = false
	if player != null and is_instance_valid(player):
		_player_ref = player
		player.global_position = global_position + Vector3(0.0, 4.0, 0.0)
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = Vector3.ZERO
	_is_controlling = true
	_rmb_looking = false
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	_apply_active_camera()


func clear_active_projectiles() -> void:
	for entry in _vls_pool:
		entry["active"] = false
		entry["age"] = 0.0
		var node := entry.get("node") as Node3D
		if node != null and is_instance_valid(node):
			node.visible = false
	for entry in _torp_pool:
		entry["active"] = false
		entry["age"] = 0.0
		entry["has_target"] = false
		entry["target_id"] = ""
		var tnode := entry.get("node") as Node3D
		if tnode != null and is_instance_valid(tnode):
			tnode.visible = false
	_ai_weapon_cd = 0.0


func _is_shore_target(target_pos: Vector3, target_id: String = "", target_kind: String = "") -> bool:
	var k := target_kind.strip_edges().to_upper()
	if k == "SHORE":
		return true
	if k == "SEA" or k == "AIR":
		return false
	var tid := target_id.strip_edges()
	if tid.begins_with("EX-SHR"):
		return true
	if tid.begins_with("EX-SEA") or tid.begins_with("EX-AIR") or tid == "drone":
		return false
	var dl_x := target_pos.x - 2850.0
	var dl_z := target_pos.z + 2450.0
	if dl_x * dl_x + dl_z * dl_z < 240.0 * 240.0:
		if RuggedTrainingIslandBuilder.sample_da_lon_height(dl_x, dl_z) > 0.5:
			return true
	if _ocean_physics != null:
		if _ocean_physics.has_method("is_inside_island_plateau") and bool(_ocean_physics.call("is_inside_island_plateau", target_pos.x, target_pos.z, -0.04)):
			return true
		for sm: Vector4 in _ocean_physics.SAT_ISLAND_MASKS:
			if sm.z <= 0.001 or sm.w <= 0.001:
				continue
			var ex := (target_pos.x - sm.x) / sm.z
			var ez := (target_pos.z - sm.y) / sm.w
			if ex * ex + ez * ez <= 1.0:
				return true
	return false


func launch_vls() -> void:
	# [M10] Naval harbor safety interlock: never launch live cruise missiles while tied to Finger Pier 2 West!
	if _is_moored_at_berth:
		submarine_announcement.emit("[AN TOÀN QUÂN CẢNG] Kilo 636 HQ-182 đang neo Bến Tây Cầu Cảng Nhánh 2 — hãy rời bến ra vùng biển thoáng trước khi phóng tên lửa Klub-S!")
		return
	# [MEDIUM-9] Klub-S missile launch requires surfaced or periscope depth (<= 22m) so manual launches always score real BDA!
	if _current_depth > 22.0:
		submarine_announcement.emit("[Kilo 636] Đang ở độ sâu -%.0fm! Hãy nổi lên độ sâu <= 22m để phóng tên lửa hành trình Klub-S (3M-54E)!" % _current_depth)
		return

	# 1. If Live-Fire Exercise is active, fire real tracked Klub-S at nearest SEA or SHORE exercise target
	var ex_d := _resolve_exercise_dir()
	if ex_d != null and ex_d.has_method("is_exercise_active") and bool(ex_d.call("is_exercise_active")) and ex_d.has_method("get_nearest_alive_target"):
		var ex_t: Dictionary = ex_d.call("get_nearest_alive_target", global_position, "SEA") as Dictionary
		if ex_t.is_empty():
			ex_t = ex_d.call("get_nearest_alive_target", global_position, "SHORE") as Dictionary
		if not ex_t.is_empty() and float(ex_t.get("dist_m", 99999.0)) <= 5200.0:
			var prev_cd := _ai_weapon_cd
			_ai_weapon_cd = 0.0
			if ai_fire_weapon_at(ex_t.get("pos", Vector3.ZERO) as Vector3, str(ex_t.get("id", "")), str(ex_t.get("kind", ""))):
				return
			_ai_weapon_cd = prev_cd

	# 2. Outside exercise: still launch real tracked Klub-S via MissileDefenseSimulator (GPS pin or forward sea point)
	var msim := _resolve_missile_sim()
	if msim != null and msim.has_method("launch_ship_vls_missile"):
		var bow_w := _hull_root.to_global(Vector3(0.0, 1.5, -33.0))
		var wy := float(_ocean_physics.sample_wave_height(bow_w.x, bow_w.z)) if (_ocean_physics != null and _ocean_physics.has_method("sample_wave_height")) else 0.0
		var launch_pos_m := Vector3(bow_w.x, maxf(wy + 1.4, bow_w.y), bow_w.z)
		var launch_xf := Transform3D(Basis.IDENTITY, launch_pos_m)
		var fwd_h := Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()
		var manual_tgt := launch_pos_m + fwd_h * 1600.0
		manual_tgt.y = 0.0
		if _game_state != null and bool(_game_state.gps_active):
			var gp: Vector3 = _game_state.gps_target
			if gp.is_finite():
				manual_tgt = gp
		var m_slot := int(msim.call("launch_ship_vls_missile", launch_xf, "klub_s", manual_tgt, "", "Kilo 636 HQ-182", false))
		if m_slot >= 0:
			return

	# Fallback visual launch only if MissileDefenseSimulator is unavailable or all slots busy
	var entry := _vls_pool[_vls_next_idx]
	var slot := _vls_next_idx
	_vls_next_idx = (_vls_next_idx + 1) % _vls_pool.size()
	var side_x := -1.25 if (slot % 2 == 0) else 1.25
	var local_y := 1.4 if _current_depth < 3.0 else -0.6
	var launch_pos := _hull_root.to_global(Vector3(side_x, local_y, -33.5))
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()

	var node: Node3D = entry["node"]
	entry["active"] = true
	entry["age"] = 0.0
	entry["pos"] = launch_pos
	entry["dir"] = Vector3.UP
	entry["horiz_dir"] = fwd
	entry["speed"] = 20.0
	node.global_position = launch_pos
	node.basis = Basis.IDENTITY
	node.visible = true
	if AudioManager != null and AudioManager.has_method("play_vls_launch"):
		AudioManager.call("play_vls_launch")
	submarine_announcement.emit("Phóng tên lửa hành trình Klub-S (3M-54E) từ tàu ngầm Kilo 636 HQ-182!")


func launch_torpedo() -> void:
	# [M10] Naval harbor safety interlock: never launch 533mm torpedoes while tied to Finger Pier 2 West!
	if _is_moored_at_berth:
		submarine_announcement.emit("[AN TOÀN QUÂN CẢNG] Kilo 636 HQ-182 đang neo Bến Tây Cầu Cảng Nhánh 2 — hãy rời bến ra vùng biển thoáng trước khi phóng ngư lôi 533mm!")
		return
	var entry := _torp_pool[_torp_next_idx]
	var slot := _torp_next_idx
	_torp_next_idx = (_torp_next_idx + 1) % _torp_pool.size()
	var side_x := -1.3 if (slot % 2 == 0) else 1.3
	var launch_pos := _hull_root.to_global(Vector3(side_x, -1.6, -36.5))
	var fwd := (-_hull_root.global_transform.basis.z).normalized()

	var has_ex_tgt := false
	var ex_tid := ""
	var ex_txz := Vector2.ZERO
	var ex_d := _resolve_exercise_dir()
	if ex_d != null and ex_d.has_method("is_exercise_active") and bool(ex_d.call("is_exercise_active")) and ex_d.has_method("get_nearest_alive_target"):
		var ex_s: Dictionary = ex_d.call("get_nearest_alive_target", global_position, "SEA") as Dictionary
		if not ex_s.is_empty():
			var ep := ex_s.get("pos", Vector3.ZERO) as Vector3
			var d_h := Vector2(ep.x - launch_pos.x, ep.z - launch_pos.z).length()
			if d_h <= 1650.0:
				has_ex_tgt = true
				ex_tid = str(ex_s.get("id", ""))
				ex_txz = Vector2(ep.x, ep.z)
		if ex_d.has_method("register_shot_fired"):
			ex_d.call("register_shot_fired", "Ngư lôi 533mm", "Kilo 636 HQ-182")

	var node: Node3D = entry["node"]
	entry["active"] = true
	entry["age"] = 0.0
	entry["max_age"] = 48.0 if has_ex_tgt else 8.0
	entry["pos"] = launch_pos
	entry["dir"] = fwd
	entry["speed"] = 36.0
	entry["has_target"] = has_ex_tgt
	entry["target_id"] = ex_tid
	entry["target_xz"] = ex_txz
	node.global_position = launch_pos
	node.look_at(launch_pos + fwd * 20.0, Vector3.UP)
	node.visible = true
	if AudioManager != null and AudioManager.has_method("play_torpedo_launch"):
		AudioManager.call("play_torpedo_launch")
	submarine_announcement.emit("Phóng ngư lôi hạng nặng 533mm từ ống phóng mũi Kilo 636 HQ-182!")


func ai_fire_weapon_at(target_pos: Vector3, target_id: String = "", target_kind: String = "") -> bool:
	if _is_moored_at_berth or not target_pos.is_finite() or _ai_weapon_cd > 0.0:
		return false

	var is_shore := _is_shore_target(target_pos, target_id, target_kind)
	var tid := target_id.strip_edges()

	# Surfaced or periscope depth (<= 22m): launch real 3M-54 Klub-S cruise missile via MissileDefenseSimulator!
	if _current_depth <= 22.0:
		var msim := _resolve_missile_sim()
		if msim == null or not msim.has_method("launch_ship_vls_missile"):
			return false
		var bow_w := _hull_root.to_global(Vector3(0.0, 1.5, -33.0))
		var wy := float(_ocean_physics.sample_wave_height(bow_w.x, bow_w.z)) if (_ocean_physics != null and _ocean_physics.has_method("sample_wave_height")) else 0.0
		var launch_pos := Vector3(bow_w.x, maxf(wy + 1.4, bow_w.y), bow_w.z)
		var launch_xf := Transform3D(Basis.IDENTITY, launch_pos)
		if tid.is_empty():
			var ex_d := _resolve_exercise_dir()
			if ex_d != null and ex_d.has_method("is_exercise_active") and bool(ex_d.call("is_exercise_active")) and ex_d.has_method("get_nearest_alive_target"):
				var ex_sea: Dictionary = ex_d.call("get_nearest_alive_target", target_pos, "SEA") as Dictionary
				var ex_shr: Dictionary = ex_d.call("get_nearest_alive_target", target_pos, "SHORE") as Dictionary
				var d_sea := INF
				var d_shr := INF
				if not ex_sea.is_empty():
					var sp := ex_sea.get("pos", target_pos) as Vector3
					d_sea = Vector2(sp.x - target_pos.x, sp.z - target_pos.z).length()
				if not ex_shr.is_empty():
					var shp := ex_shr.get("pos", target_pos) as Vector3
					d_shr = Vector2(shp.x - target_pos.x, shp.z - target_pos.z).length()
				if d_shr <= 220.0 and d_shr <= d_sea:
					tid = str(ex_shr.get("id", ""))
				elif d_sea <= 220.0:
					tid = str(ex_sea.get("id", ""))
		var m_slot := int(msim.call("launch_ship_vls_missile", launch_xf, "klub_s", target_pos, tid, "Kilo 636 HQ-182", false))
		if m_slot < 0:
			return false
		_ai_weapon_cd = 6.5
		return true

	# Deep submerged (> 22m): launch guided 533mm heavyweight torpedo strictly against SEA targets <= 1650m ([HIGH-11 & MEDIUM-2])
	if is_shore or _torp_pool.is_empty():
		return false
	var entry := _torp_pool[_torp_next_idx]
	var slot := _torp_next_idx
	var side_x := -1.3 if (slot % 2 == 0) else 1.3
	var launch_pos := _hull_root.to_global(Vector3(side_x, -1.6, -36.5))
	var to_t := Vector3(target_pos.x - launch_pos.x, 0.0, target_pos.z - launch_pos.z)
	if to_t.length() > 1650.0:
		return false
	_torp_next_idx = (_torp_next_idx + 1) % _torp_pool.size()
	var fwd := to_t.normalized() if to_t.length_squared() > 1.0 else (-_hull_root.global_transform.basis.z).normalized()

	var ex_td := _resolve_exercise_dir()
	if tid.is_empty() and ex_td != null and ex_td.has_method("is_exercise_active") and bool(ex_td.call("is_exercise_active")) and ex_td.has_method("get_nearest_alive_target"):
		var ex_s: Dictionary = ex_td.call("get_nearest_alive_target", target_pos, "SEA") as Dictionary
		if not ex_s.is_empty():
			var esp := ex_s.get("pos", target_pos) as Vector3
			if Vector2(esp.x - target_pos.x, esp.z - target_pos.z).length() <= 220.0:
				tid = str(ex_s.get("id", ""))

	var node: Node3D = entry["node"]
	entry["active"] = true
	entry["age"] = 0.0
	entry["max_age"] = 48.0
	entry["pos"] = launch_pos
	entry["dir"] = fwd
	entry["speed"] = 36.0
	entry["has_target"] = true
	entry["target_id"] = tid
	entry["target_xz"] = Vector2(target_pos.x, target_pos.z)
	node.global_position = launch_pos
	node.look_at(launch_pos + fwd * 20.0, Vector3.UP)
	node.visible = true
	_ai_weapon_cd = 7.5
	if AudioManager != null and AudioManager.has_method("play_torpedo_launch"):
		AudioManager.call("play_torpedo_launch")
	if ex_td != null and ex_td.has_method("is_exercise_active") and bool(ex_td.call("is_exercise_active")) and ex_td.has_method("register_shot_fired"):
		ex_td.call("register_shot_fired", "Ngư lôi 533mm", "Kilo 636 HQ-182")
	submarine_announcement.emit("[Kilo 636] Phóng ngư lôi dẫn đường 533mm tấn công mục tiêu mặt biển từ độ sâu -%.0fm!" % _current_depth)
	return true


func _resolve_missile_sim() -> Node:
	if _cached_missile_sim == null or not is_instance_valid(_cached_missile_sim):
		var tree := get_tree()
		if tree != null:
			_cached_missile_sim = tree.get_first_node_in_group("missile_defense_simulator")
	return _cached_missile_sim


func _resolve_exercise_dir() -> Node:
	if _cached_exercise_dir == null or not is_instance_valid(_cached_exercise_dir):
		var tree := get_tree()
		if tree != null:
			_cached_exercise_dir = tree.get_first_node_in_group("live_fire_exercise_director")
	return _cached_exercise_dir


# ==============================================================================
# SHARED VEHICLE CONTRACT (group: "interactable_vehicles")
# ==============================================================================
func get_interact_prompt() -> String:
	return "[E] Cầm Lái Tàu Ngầm Kilo 636 · HQ-182"


func get_interact_world_pos() -> Vector3:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 28.0 and _current_depth < 6.0:
		return PIER_INTERACT_POS
	return global_position + Vector3(0.0, 4.5, 0.0)


func get_interact_radius() -> float:
	return 24.0


func _is_oil_rig_boat_landing_transfer(ppos: Vector3) -> bool:
	if _current_depth > 8.0 or ppos.y < 1.2 or ppos.y > 6.5:
		return false
	if Vector2(ppos.x, ppos.z).distance_squared_to(OIL_RIG_LANDING_XZ) > 10.0 * 10.0:
		return false
	var pos2 := Vector2(global_position.x, global_position.z)
	var bow_xz := pos2 + Vector2(-sin(_yaw), -cos(_yaw)) * 30.0
	return pos2.distance_to(OIL_RIG_LANDING_XZ) <= 54.0 or bow_xz.distance_to(OIL_RIG_LANDING_XZ) <= 42.0


## Expanded multi-zone boarding check: Finger Pier 2 West apron, dorsal deck, OR swimming beside surfaced hull!
func is_player_in_boarding_zone(ppos: Vector3) -> bool:
	if _current_depth > 8.0:
		return false
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 28.0:
		# Finger Pier 2 West boarding apron (x in [138.0..152.0], z in [24.0..92.0], y >= 1.5)
		if ppos.x >= 138.0 and ppos.x <= 152.0 and ppos.z >= 24.0 and ppos.z <= 92.0 and ppos.y >= 1.5:
			return true
	if _is_oil_rig_boat_landing_transfer(ppos):
		return true
	# Dorsal deck or swimming close alongside the 73.8m x 9.9m Kilo 636 hull in local hull space
	var local_p := to_local(ppos)
	if absf(local_p.x) <= 13.5 and absf(local_p.z) <= 40.0 and local_p.y >= -7.5 and local_p.y <= 9.5:
		return true
	return ppos.distance_squared_to(get_interact_world_pos()) <= 20.0 * 20.0


func get_boarding_distance_sq(ppos: Vector3) -> float:
	# Return a tight virtual distance on Finger Pier 2 West apron (yielding right at gangway door (142.5, 52.0)), dorsal deck, or swimming beside hull!
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 28.0 and ppos.x >= 138.0 and ppos.x <= 152.0 and ppos.z >= 24.0 and ppos.z <= 92.0 and ppos.y >= 1.5:
		if ppos.x >= 139.0 and ppos.x <= 146.2 and absf(ppos.z - 52.0) <= 3.6:
			return 14.0
		return 1.2
	if _is_oil_rig_boat_landing_transfer(ppos):
		return 16.0
	var local_p := to_local(ppos)
	if absf(local_p.x) <= 13.5 and absf(local_p.z) <= 40.0 and local_p.y >= -7.5 and local_p.y <= 9.5:
		return 1.5
	return ppos.distance_squared_to(get_interact_world_pos())


func enter_vehicle(player: Node3D) -> void:
	_player_ref = player
	if not _is_walking_interior:
		clear_interior_walk_and_throttle()
	else:
		_is_walking_interior = false
	if player != null and is_instance_valid(player):
		player.global_position = global_position + Vector3(0.0, 4.0, 0.0)
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = Vector3.ZERO
	_is_controlling = true
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.18
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	_apply_active_camera()


func can_exit_vehicle() -> bool:
	return _current_depth < MAX_EXIT_DEPTH_M


func exit_vehicle(force: bool = false) -> Vector3:
	if not force and _current_depth >= MAX_EXIT_DEPTH_M:
		submarine_announcement.emit("[AN TOÀN LẶN] Đang ở độ sâu -%.1fm! Hãy nổi lên dưới 2.5m trước khi mở nắp hầm rời tàu!" % _current_depth)
		return Vector3.INF

	var exiting_player := _player_ref
	_is_controlling = false
	_is_walking_interior = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_active_throttle = 0.0
	_periscope_mode = false
	if _chase_cam != null:
		_chase_cam.current = false
	if _periscope_cam != null:
		_periscope_cam.current = false
	_player_ref = null

	if force and _current_depth >= MAX_EXIT_DEPTH_M:
		autopilot_mission = false
		_ap_phase = 0
		_ap_route_id = "patrol"
		return PIER_EXIT_POS

	var pos2 := Vector2(global_position.x, global_position.z)
	# If exiting close to Main Pier 1 berth while surfaced and idle, secure mooring lines & gangway cleanly!
	if not autopilot_mission and _current_depth < 1.0 and pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 6.5:
		_speed_mps = 0.0
		_current_depth = 0.0
		_target_depth = 0.0
		_set_moored_at_berth(true)

	var disembark_pos := _find_smart_disembark_position()
	if _last_exit_was_overboard:
		autopilot_mission = false
		_ap_phase = 0
		_ap_route_id = "patrol"
		_ap_mission_label = "Giữ Vị Trí Nổi"
		_target_depth = 0.0
		# [H2] Immediately brake residual surge/sway so Kilo 636 never coasts far away from swimming Commander!
		_speed_mps = clampf(_speed_mps, -1.8, 1.8)
		if _hydro != null:
			_hydro.surge_mps = _speed_mps
			_hydro.sway_mps = 0.0
			_hydro.yaw_rate = 0.0
			var brake_fwd := Vector2(-sin(_yaw), -cos(_yaw))
			_hydro.world_vel_xz = brake_fwd * _hydro.surge_mps
		if exiting_player != null and is_instance_valid(exiting_player) and exiting_player.has_method("prepare_overboard_swim"):
			exiting_player.call("prepare_overboard_swim")
		submarine_announcement.emit("[HẠM ĐỘI] Thủ Trưởng mở nắp hầm Kilo 636 HQ-182 xuống biển bơi tự do! Bơi lại gần thân tàu và nhấn [E] để leo lên tàu.")
	return disembark_pos


func _find_smart_disembark_position() -> Vector3:
	_last_exit_was_overboard = false
	var pos2 := Vector2(global_position.x, global_position.z)

	# 1. All 6 Offshore Island Landing Piers / Beaches (< 28m for large vessels, supporting broadside & bow-in approaches!)
	var fwd_xz := Vector2(-sin(_yaw), -cos(_yaw))
	var bow_xz := pos2 + fwd_xz * 30.0
	var stern_xz := pos2 - fwd_xz * 30.0
	if _dist_to_rect(pos2, -725.3, -714.7, -1604.1, -1578.1) < 28.0 or pos2.distance_to(SONG_TU_TAY_APPROACH_XZ) < 28.0 or bow_xz.distance_to(SONG_TU_TAY_APPROACH_XZ) < 22.0:
		return SONG_TU_TAY_PIER_EXIT
	if _dist_to_rect(pos2, 1314.7, 1325.3, 377.0, 403.0) < 28.0 or pos2.distance_to(SINH_TON_APPROACH_XZ) < 28.0 or bow_xz.distance_to(SINH_TON_APPROACH_XZ) < 22.0:
		return SINH_TON_PIER_EXIT
	if _dist_to_rect(pos2, -1355.3, -1344.7, -238.6, -212.6) < 28.0 or pos2.distance_to(NAM_YET_APPROACH_XZ) < 28.0 or bow_xz.distance_to(NAM_YET_APPROACH_XZ) < 22.0:
		return NAM_YET_PIER_EXIT
	if pos2.distance_to(Vector2(DA_LON_LANDING_EXIT.x, DA_LON_LANDING_EXIT.z)) < 28.0 or pos2.distance_to(DA_LON_APPROACH_XZ) < 28.0 or bow_xz.distance_to(DA_LON_APPROACH_XZ) < 22.0:
		return DA_LON_LANDING_EXIT
	if pos2.distance_to(Vector2(DA_TAY_LANDING_EXIT.x, DA_TAY_LANDING_EXIT.z)) < 28.0 or pos2.distance_to(DA_TAY_APPROACH_XZ) < 28.0 or bow_xz.distance_to(DA_TAY_APPROACH_XZ) < 22.0:
		return DA_TAY_LANDING_EXIT
	if pos2.distance_to(Vector2(AN_BANG_LANDING_EXIT.x, AN_BANG_LANDING_EXIT.z)) < 28.0 or pos2.distance_to(AN_BANG_APPROACH_XZ) < 28.0 or bow_xz.distance_to(AN_BANG_APPROACH_XZ) < 22.0:
		return AN_BANG_LANDING_EXIT

	# 2. DK1/15 West Boat Landing (<= 45m checking center, bow & stern to clear 48m DK1 piling push-out!)
	var dk1_xz := Vector2(DK1_WEST_LANDING.x, DK1_WEST_LANDING.z)
	if minf(pos2.distance_to(dk1_xz), minf(bow_xz.distance_to(dk1_xz), stern_xz.distance_to(dk1_xz))) <= 45.0:
		return DK1_WEST_LANDING

	# 2b. Oil Rig Dai Hung-TS West Boat Landing (< 54m midship or < 42m bow clears 3-station 46m push-out!)
	if pos2.distance_to(OIL_RIG_LANDING_XZ) < 54.0 or bow_xz.distance_to(OIL_RIG_LANDING_XZ) < 42.0:
		return OIL_RIG_BOAT_LANDING

	# 3. Truong Sa Harbor Piers (< 22m)
	if pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 22.0:
		return PIER_EXIT_POS
	if _dist_to_rect(pos2, 142.0, 158.0, 6.0, 100.0) < 22.0:
		if pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 30.0:
			return PIER_EXIT_POS
		return Vector3(145.5, 3.05, clampf(pos2.y, 12.0, 94.0))
	if _dist_to_rect(pos2, 10.0, 126.0, -12.7, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 18.0, 120.0), 3.05, 2.0)
	if _dist_to_rect(pos2, 126.0, 250.0, -10.0, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 130.0, 244.0), 3.05, 2.0)
	if _dist_to_rect(pos2, 210.0, 226.0, 6.0, 108.0) < 22.0:
		return Vector3(218.0, 3.05, clampf(pos2.y, 12.0, 102.0))
	if _dist_to_rect(pos2, 402.0, 420.0, -10.0, 150.0) < 22.0 and (pos2.x >= 394.0 or pos2.y >= 115.0 or pos2.y <= -6.0):
		return Vector3(415.0, 3.05, clampf(pos2.y, 4.0, 142.0))
	if _dist_to_rect(pos2, 354.0, 402.0, -10.0, 4.0) < 22.0:
		return Vector3(clampf(pos2.x, 358.0, 398.0), 3.05, -3.0)
	if _dist_to_rect(pos2, -110.0, -17.0, -48.0, -32.0) < 22.0:
		return Vector3(clampf(pos2.x, -102.0, -24.0), 3.05, -36.0)
	if _dist_to_rect(pos2, -214.0, -206.0, -118.0, -74.0) < 22.0:
		return Vector3(-210.0, 2.85, clampf(pos2.y, -114.0, -76.5))
	if _dist_to_rect(pos2, -245.0, -148.0, -138.0, -118.0) < 22.0:
		return Vector3(clampf(pos2.x, -240.0, -154.0), 2.85, -122.0)

	# 4. Truong Sa Sandy Beach (< 22m from waterline t = 1.08)
	if _ocean_physics != null:
		var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
		var rel: Vector2 = pos2 - island_c
		var r_cur: float = rel.length()
		var ang: float = atan2(rel.y, rel.x)
		var shore_r: float = float(_ocean_physics.truong_sa_shore_radius(ang))
		var water_edge_r := shore_r * 1.08
		if (r_cur - water_edge_r) < 22.0:
			if pos2.x >= 55.0 and pos2.x <= 185.0 and pos2.y >= -135.0 and pos2.y <= -45.0:
				var by: float = float(_ocean_physics.sample_truong_sa_terrain_y(TRUONG_SA_BEACH_XZ.x, TRUONG_SA_BEACH_XZ.y))
				return Vector3(TRUONG_SA_BEACH_XZ.x, maxf(0.95, by + 0.14), TRUONG_SA_BEACH_XZ.y)
			var land_r := shore_r * 0.96
			var land_xz: Vector2 = island_c + rel.normalized() * land_r
			var ly: float = float(_ocean_physics.sample_truong_sa_terrain_y(land_xz.x, land_xz.y))
			return Vector3(land_xz.x, maxf(0.95, ly + 0.14), land_xz.y)

	# 5. Open Ocean: drop directly into the sea right beside Kilo 636 hull (never teleport back to harbor!)
	_last_exit_was_overboard = true
	var right_xz := Vector2(cos(_yaw), -sin(_yaw))
	var swim_xz := pos2 + right_xz * OVERBOARD_SIDE_OFFSET
	var wave_y := float(_ocean_physics.sample_wave_height(swim_xz.x, swim_xz.y)) if _ocean_physics != null else 0.0
	return Vector3(swim_xz.x, wave_y - 0.55, swim_xz.y)


static func _dist_to_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - p.x, p.x - x1), 0.0)
	var dz := maxf(maxf(z0 - p.y, p.y - z1), 0.0)
	return sqrt(dx * dx + dz * dz)


func is_player_controlling() -> bool:
	return _is_controlling


func is_controlling() -> bool:
	return _is_controlling


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	_touch_move = move_vec.limit_length(1.0)
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
		if _periscope_mode:
			_periscope_yaw = wrapf(_periscope_yaw - look_delta.x * 0.0045, -PI, PI)
			_periscope_pitch = clampf(_periscope_pitch - look_delta.y * 0.0038, -0.35, 0.35)
		else:
			_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * 0.0052, -PI, PI)
			_orbit_pitch = clampf(_orbit_pitch - look_delta.y * 0.0042, -0.58, 0.32)


func get_hud_telemetry() -> String:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var mode_tag := "AI TUẦN TRA" if autopilot_mission else ("KÍNH TIỀM VỌNG" if _periscope_mode else "CHỈ HUY")
	var pwr_label := "Ắc Quy" if _current_depth > 12.0 else "Diesel-Điện"
	return "Tàu Ngầm Kilo 636 · HQ-182 Hà Nội · %.1f km/h · Sâu %.0fm · %s %d%% · HDG %03d° · %s" % [
		spd_kmh,
		_current_depth,
		pwr_label,
		int(round(_reactor_power_pct)),
		hdg,
		mode_tag,
	]


func get_action_buttons() -> Array[Dictionary]:
	return _action_buttons


func trigger_action(action_id: String) -> void:
	match action_id:
		"dive":
			if autopilot_mission:
				autopilot_mission = false
				_ap_phase = 0
			_target_depth = clampf(_target_depth + 25.0, 0.0, MAX_DEPTH_M)
			if _is_moored_at_berth:
				_set_moored_at_berth(false)
			submarine_announcement.emit("Bơm két dằn: Lặn xuống độ sâu mục tiêu -%.0fm!" % _target_depth)
		"surface":
			if autopilot_mission:
				autopilot_mission = false
				_ap_phase = 0
			_target_depth = 0.0
			submarine_announcement.emit("Xả khí nén két dằn: Nổi lên mặt nước!")
		"periscope":
			_periscope_mode = not _periscope_mode
			if _periscope_mode:
				_periscope_yaw = 0.0
				_periscope_pitch = 0.0
				if _current_depth > 18.0:
					_target_depth = 12.5
				submarine_announcement.emit("Nâng kính tiềm vọng tiến công Kilo 636!")
			_apply_active_camera()
		"vls":
			launch_vls()
		"torpedo":
			launch_torpedo()
		"sonar_ping":
			if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
				_game_state.call("trigger_radar_long_scan", 30.0)
			submarine_announcement.emit("Sonar MGK-400 Kilo 636 HQ-182: Phát xung quét 360° phát hiện mục tiêu & sinh vật biển!")
		"depth_up":
			set_target_depth(_target_depth - 20.0)
			submarine_announcement.emit("Tăng độ nổi: Mục tiêu -%.0fm" % _target_depth)
		"depth_down":
			set_target_depth(_target_depth + 20.0)
			submarine_announcement.emit("Bơm két dằn lặn sâu: Mục tiêu -%.0fm" % _target_depth)
		"depth_abyss":
			set_target_depth(182.0)
			_floodlight_manual = 1
			submarine_announcement.emit("Lặn thám hiểm Rãnh Đại Dương (-182m) & bật đèn pha đáy biển!")
		"floodlight":
			if _floodlight_manual == 1:
				_floodlight_manual = -1
			else:
				_floodlight_manual = 1
			submarine_announcement.emit("Đèn pha đáy biển Kilo 636 HQ-182: %s" % ("BẬT" if _floodlight_manual == 1 else "TẮT"))
		"autopilot":
			if autopilot_mission:
				recall_to_berth()
			else:
				start_autopilot_patrol()
		"gps_auto", "autopilot_gps":
			if autopilot_mission and _ap_route_id == "gps":
				autopilot_mission = false
				_ap_phase = 0
				_ap_route_id = "patrol"
				_ap_mission_label = "Thủ Trưởng Trực Tiếp Lái"
				submarine_announcement.emit("[Kilo 636] Đã tắt chế độ Tự Lái GPS.")
			elif _game_state != null and bool(_game_state.gps_active):
				var gp: Vector3 = _game_state.gps_target
				start_gps_autopilot(Vector2(gp.x, gp.z), str(_game_state.gps_label))
			else:
				gps_pin_needed.emit()
		"return_berth", "dock":
			if is_rth_active():
				autopilot_mission = false
				_ap_phase = 0
				_ap_route_id = "patrol"
				_ap_mission_label = "Thủ Trưởng Trực Tiếp Lái"
				submarine_announcement.emit("[Kilo 636] Đã hủy chế độ Tự Động Neo Cảng.")
			else:
				recall_to_berth()
		"interior_walk", "enter_interior":
			interior_walk_requested.emit()


func _apply_active_camera() -> void:
	if not _is_controlling:
		return
	if _chase_cam != null:
		_chase_cam.current = not _periscope_mode
		if not _periscope_mode:
			_chase_cam.make_current()
	if _periscope_cam != null:
		_periscope_cam.current = _periscope_mode
		if _periscope_mode:
			_periscope_cam.make_current()
