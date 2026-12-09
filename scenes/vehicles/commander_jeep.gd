extends VehicleBody3D
class_name CommanderJeep

## Drivable UAZ-469 Military Command Jeep (Jolt Physics VehicleBody3D, Metal 60 FPS).
## Features 4x4 suspension, rotating steering wheel, fluttering Commander fender flag,
## additive volumetric headlights + brake lights (0 dynamic lights!), horn signaling NPCs <15m,
## smooth 3rd-person orbit + 1st-person cabin cameras, PC WASD + iPhone touch driving,
## and full Shared Vehicle Contract ("interactable_vehicles").

signal horn_honked(world_pos: Vector3, radius: float)
signal orderly_announcement(msg: String)
signal orderly_arrived_for_pickup
signal chauffeur_arrived(dest_name: String)
signal drive_mode_changed(new_mode: int)
signal jeep_recovered(reason: String)

enum DriveMode {
	PARKED,
	PLAYER_DRIVE,
	ORDERLY_SUMMON,
	ORDERLY_WAITING,
	CHAUFFEUR_IDLE,
	CHAUFFEUR_DRIVING,
}

const GLB_PATH := "res://assets/models/UAZ469_Jeep.glb"
const PARAM_FLAG_WIND_DIR: StringName = &"u_wind_dir"
const PARAM_FLAG_WIND_STR: StringName = &"u_wind_strength"
const PARAM_FLAG_PHASE: StringName = &"u_flag_phase"
const PARAM_FLAG_TEX: StringName = &"u_flag_tex"
const SPAWN_POS := Vector3(108.5, 2.52, -135.2)
const RESET_POS := Vector3(108.5, 2.52, -135.2)
const SPAWN_YAW := -PI * 0.5 # Local +Z forward points straight West out the 6m carport gate!

const DRIVER_SEAT_POS := Vector3(0.38, 0.38, -0.22)
const PASSENGER_SEAT_POS := Vector3(-0.38, 0.38, -0.22)
const DRIVER_CABIN_CAM_POS := Vector3(0.38, 1.54, -0.14)
const PASSENGER_CABIN_CAM_POS := Vector3(-0.38, 1.54, -0.14)

const MAX_ENGINE_FORCE := 4900.0
const REVERSE_ENGINE_FORCE := 3200.0
const MAX_BRAKE_FORCE := 110.0
const HANDBRAKE_FORCE := 165.0
const MAX_STEER_RAD := 0.50
const STEER_SPEED := 3.6
const MAX_FORWARD_SPEED_MPS := 17.5 # ~63 km/h crisp island driving
const MAX_REVERSE_SPEED_MPS := 6.2  # ~22 km/h
const ORDERLY_CRUISE_SPEED_MPS := 6.6 # ~24 km/h road-locked realistic military chauffeur cruise
const ORDERLY_OFFROAD_SPEED_MPS := 3.4 # <= 3.5 m/s slow final leg off arterial road
const ORDERLY_SUMMON_STOP_DIST := 5.15 # Parks cleanly 4.5-5.5m from Thủ Trưởng
const CHAUFFEUR_ARRIVE_DIST := 8.5
const STUCK_DIST_THRESHOLD := 0.45
const STUCK_TIME_THRESHOLD := 2.0
const RECOVERY_DURATION := 1.30
const PARKED_FREEZE_SPEED_MPS := 0.10
const PARKED_FREEZE_DELAY_SEC := 0.65
const BEACH_STUCK_TIME_SEC := 2.5
const INVERTED_STUCK_TIME_SEC := 3.0
const ORDERLY_MAX_STUCK_RETRIES := 3
const ORDERLY_SUMMON_STUCK_TIMEOUT := 28.0
const ORDERLY_PROGRESS_DIST_SQ := 64.0 # > 8.0m progress resets summon stuck timer & retries
const MILITARY_PIER_PICKUP_POS := Vector3(18.5, 2.88, -6.0) # Pier 1 head: clear of Kamaz U-turn (z=-26) & Security Gate (z=-14)
const AI_SENSE_INTERVAL := 0.066 # 15 Hz 2-tier 5-ray sensor
const AI_CENTER_STOP_DIST := 4.2
const AI_NPC_HORN_DIST := 12.0
const AI_NPC_HORN_COOLDOWN := 3.2
const HORN_RADIUS := 15.0
const HORN_COOLDOWN := 0.65
const HORN_RING_DURATION := 0.85

# Preallocated 2-tier 5-ray obstacle sensor layout (zero allocations in _physics_process!)
const AI_RAY_ANGLES: PackedFloat32Array = [-0.5585, -0.2443, 0.0, 0.2443, 0.5585] # -32, -14, 0, +14, +32 deg
const AI_RAY_LENGTHS: PackedFloat32Array = [7.8, 9.2, 10.5, 9.2, 7.8]
const AI_RAY_HEIGHTS: PackedFloat32Array = [0.45, 0.95] # Tier 1 low benches/planters/bollards, Tier 2 walls/trees/trucks
const AI_REAR_RAY_XS: PackedFloat32Array = [-0.65, 0.0, 0.65]

const ORDERLY_APPEARANCE: Dictionary = {
	"skin_tone": "medium",
	"uniform_style": "khaki",
	"shirt": Color(0.72, 0.64, 0.44),
	"trousers": Color(0.52, 0.45, 0.30),
	"shoes": Color(0.14, 0.11, 0.08),
	"hair": Color(0.09, 0.08, 0.07),
	"accent": Color(0.78, 0.62, 0.22),
	"short_sleeves": false,
	"shorts": false,
	"hat": "field_cap",
	"hat_color": Color(0.62, 0.54, 0.36),
}

const CHAUFFEUR_DESTINATIONS: Array[Dictionary] = [
	{"id": "home",          "short": "Nhà Riêng",   "name": "Nhà Riêng Thủ Trưởng",     "icon": "home",   "pos": Vector3(103.0, 2.48, -135.2)},
	{"id": "hq",            "short": "Đài Chỉ Huy", "name": "Đài Chỉ Huy",              "icon": "hq",     "pos": Vector3( 12.0, 2.52, -196.0)},
	{"id": "airfield",      "short": "Sân Bay",     "name": "Sân Bay / UAV",            "icon": "plane",  "pos": Vector3( 24.0, 2.52, -261.0)},
	{"id": "market",        "short": "Chợ Đảo",     "name": "Chợ Thị Trấn Trường Sa",   "icon": "market", "pos": Vector3(-83.0, 2.52, -196.0)},
	{"id": "town",          "short": "Thị Trấn",    "name": "Bệnh Xá / Thị Trấn",       "icon": "clinic", "pos": Vector3(-142.0, 2.48, -172.0)},
	{"id": "pier",          "short": "Quân Cảng",   "name": "Đầu Cầu Cảng Quân Sự",     "icon": "anchor", "pos": Vector3( 18.5, 2.88,   -6.0)},
	{"id": "mainland_port", "short": "Cảng Khách",  "name": "Cảng Hành Khách",          "icon": "port",   "pos": Vector3(-34.0, 2.85,  -38.5)},
	{"id": "lock",          "short": "Âu Tàu",      "name": "Âu Tàu",                   "icon": "fish",   "pos": Vector3(-174.0, 2.48, -146.0)},
	{"id": "oil_hq",        "short": "Dầu Khí",     "name": "Trụ Sở Dầu Khí Biển Đông", "icon": "fuel",   "pos": Vector3(118.0, 2.48, -230.0)},
]

# Verified 100% Asphalt & Causeway Centerline Road Graph (PRIMARY Dijkstra router!)
# ZERO diagonal grass shortcuts; strictly honors Welcome Gate (-24,-106), Airfield Gate (24,-254),
# Oil & Gas Blvd (57..143, -230), East Ring (139.5, -230..-138), and SW Promenade->Plaza (-80..-57, -145.5)!
const ROAD_GRAPH_NODES: Array[Vector3] = [
	Vector3(103.0, 2.48, -135.2),  # 0:  Commander Residence Carport West Gate & Driveway
	Vector3( 56.0, 2.52, -135.0),  # 1:  Plaza East-South Junction
	Vector3( 56.0, 2.52, -120.0),  # 2:  Plaza SE Corner
	Vector3( 14.0, 2.52, -114.0),  # 3:  Plaza South / South Naval Causeway Head
	Vector3( 14.0, 2.52,  -72.0),  # 4:  South Naval Causeway Mid
	Vector3( 14.0, 2.85,   -4.0),  # 5:  Main Naval Pier Entry
	Vector3( 42.0, 2.85,   -2.0),  # 6:  Main Naval Pier Kilo 636 Apron
	Vector3( 56.0, 2.52, -152.0),  # 7:  Plaza East Mid
	Vector3( 56.0, 2.52, -196.0),  # 8:  Plaza NE Spine Junction
	Vector3( 24.0, 2.52, -196.0),  # 9:  Plaza North-East / Airfield Axis Spine
	Vector3(-56.0, 2.52, -196.0),  # 10: Plaza West Spine Entry
	Vector3(-83.0, 2.48, -196.0),  # 11: Market Gate (Chợ Thị Trấn Trường Sa)
	Vector3(-142.0, 2.48, -196.0), # 12: Town Main Crossroads
	Vector3(-142.0, 2.48, -172.0), # 13: Town Medical Clinic Ave
	Vector3(-142.0, 2.48, -146.0), # 14: Coastal Promenade East
	Vector3(-174.0, 2.48, -146.0), # 15: Fishing Lock Promenade
	Vector3(-24.0, 2.52, -114.0),  # 16: Plaza SW / Mainland Port Axis
	Vector3(-24.0, 2.52, -106.0),  # 17: Grand Welcome Arch Center
	Vector3(-24.0, 2.52,  -72.0),  # 18: West Mainland Port Causeway Mid
	Vector3(-24.0, 2.85,  -38.5),  # 19: Mainland Port Quay Entry (clear South of Waiting Hall & flowerbed!)
	Vector3(-34.0, 2.85,  -38.5),  # 20: Mainland Passenger Port Stand (Cảng Hành Khách)
	Vector3( 24.0, 2.52, -232.0),  # 21: Plaza North Airfield Approach
	Vector3( 24.0, 2.52, -254.0),  # 22: Relocated Airfield Main Gate Center
	Vector3( 24.0, 2.52, -261.0),  # 23: Airfield South Service Road
	Vector3(-84.0, 2.52, -261.0),  # 24: UAV Battalion Apron Stand
	Vector3( 72.5, 2.48, -196.0),  # 25: East Spine Bypass NW (West of Bang Vuong Garden)
	Vector3( 72.5, 2.48, -175.5),  # 26: East Spine Bypass SW (South of Bang Vuong Garden)
	Vector3(139.5, 2.48, -175.5),  # 27: East Ring / South Bypass SE (South of Pagoda)
	Vector3(139.5, 2.48, -196.0),  # 28: East Ring Mid (Brigade 147 Gate Axis)
	Vector3(145.0, 2.48, -196.0),  # 29: Brigade 147 West Gate Approach
	Vector3( 24.0, 2.52, -226.0),  # 30: Plaza North / Air Terminal Turnoff
	Vector3( 44.0, 2.52, -228.5),  # 31: Plaza NE North Corridor (clears lamps & pots)
	Vector3( 76.0, 2.48, -230.0),  # 32: Oil & Gas Blvd / Air Terminal P6 Junction
	Vector3( 76.0, 2.48, -240.0),  # 33: Air Terminal Forecourt Drop-Off (Plot P6)
	Vector3( 76.0, 2.52, -258.0),  # 34: Air Terminal Passenger Gate Approach (through X[72..80], Z=-254)
	Vector3(118.0, 2.48, -230.0),  # 35: Oil & Gas Blvd / Oil & Gas HQ North Gate
	Vector3(139.5, 2.48, -230.0),  # 36: Oil & Gas Blvd / East Ring NE Corner
	Vector3(139.5, 2.48, -150.0),  # 37: East Ring SE Junction (Lighthouse & Bastion-P SE)
	Vector3(140.0, 2.48, -140.5),  # 38: Bastion-P SE Military Gate Approach (2.5m inside concrete slab!)
	Vector3(-92.0, 2.48, -145.5),  # 39: Coastal Promenade East-Mid
	Vector3(-64.0, 2.48, -145.5),  # 40: SW Coastal Promenade -> Plaza SW Connector
	Vector3(-52.0, 2.52, -145.5),  # 41: Plaza SW Entry
	Vector3(-38.0, 2.52, -135.0),  # 42: Plaza SW Clear Approach -> Node 16
]

const ROAD_GRAPH_EDGES: Array[Array] = [
	# Residence -> Plaza East & South Loop
	[0, 1], [1, 2], [2, 3], [1, 7], [7, 8],
	# South Naval Causeway & Main Pier 1
	[3, 4], [4, 5], [5, 6],
	# West Mainland Port Branch (via Grand Welcome Arch -24,-106)
	[3, 16], [16, 17], [17, 18], [18, 19], [19, 20],
	# Main E-W Asphalt Spine (Plaza -> Market -> Town -> Clinic -> Fishing Lock)
	[8, 9], [9, 10], [10, 11], [11, 12], [12, 13], [13, 14], [14, 15],
	# Airfield & UAV Battalion Branch (via Airfield Gate 24,-254)
	[9, 30], [30, 21], [21, 22], [22, 23], [23, 24],
	# Oil & Gas & Aviation Blvd + Air Terminal P6 Forecourt + East Ring North Loop
	[30, 31], [8, 31], [31, 32], [32, 33], [33, 34], [32, 35], [35, 36], [36, 28],
	# East Brigade 147 South Bypass + East Ring SE Spur -> Bastion-P SE
	[8, 25], [25, 26], [26, 27], [27, 28], [28, 29], [27, 37], [37, 38],
	# SW Coastal Promenade -> Plaza SW Connector Loop
	[14, 39], [39, 40], [40, 41], [41, 42], [42, 16],
]

@export var interact_radius: float = 5.5

var _is_controlled: bool = false
var _drive_mode: int = DriveMode.PARKED
var _driver_player: Node3D = null
var _prev_camera: Camera3D = null
var _is_cabin_cam: bool = false

# External anti-loss freeze flags & vertical stability tracking
var _intro_frozen: bool = false
var _interior_frozen: bool = false
var _ext_locked_freeze: bool = false
var _prev_parked_y: float = SPAWN_POS.y

# Touch & PC driving state (zero allocations in _process/_physics_process)
var _touch_move: Vector2 = Vector2.ZERO
var _touch_steer: float = 0.0
var _touch_gas_pedal: float = 0.0
var _touch_brake_pedal: float = 0.0
var _steer_current: float = 0.0
var _is_braking_visual: bool = false
var _is_reversing: bool = false
var _speed_kmh: float = 0.0
var _gear_label: String = "P"

# Terrain-curb front wheel suspension step feedback (0 allocations)
var _fl_prev_contact_y: float = 0.0
var _fr_prev_contact_y: float = 0.0
var _fl_had_contact: bool = false
var _fr_had_contact: bool = false
var _curb_bump_cd: float = 0.0
var _cam_bump_y: float = 0.0
var _cam_bump_vel: float = 0.0

# Orderly AI Driver ("Công vụ Hùng") & Chauffeur navigation state
var _nav_obstacle: NavigationObstacle3D = null
var _orderly_driver: Node3D = null
var _orderly_rig: Dictionary = {}
var _hazard_mat: StandardMaterial3D = null
var _summon_target_player: Node3D = null
var _ai_dest_pos: Vector3 = Vector3.ZERO
var _ai_dest_name: String = ""
var _ai_dest_idx: int = -1
var _ai_path: PackedVector3Array = PackedVector3Array()
var _ai_path_idx: int = 0
var _ai_final_leg_start_idx: int = 99999
var _ai_end_graph_node: int = -1
var _ai_replan_timer: float = 0.0
var _ai_sense_timer: float = 0.0
var _ai_avoid_steer: float = 0.0
var _ai_obstacle_slow: float = 1.0
var _ai_front_blocked: bool = false
var _ai_emergency_stop: bool = false
var _ai_blocked_by_dynamic: bool = false
var _ai_clearer_side: float = 1.0
var _ai_npc_horn_cd: float = 0.0
var _ai_braking_to_stop: bool = false
var _stuck_check_pos: Vector3 = Vector3.ZERO
var _stuck_timer: float = 0.0
var _stuck_retries: int = 0
var _summon_elapsed: float = 0.0
var _summon_progress_anchor: Vector3 = Vector3.ZERO
var _summon_relocated: bool = false
var _recovery_timer: float = 0.0
var _recovery_steer: float = 0.42
var _ai_rear_blocked: bool = false
var _parked_still_timer: float = 0.0
var _beach_stuck_timer: float = 0.0
var _inverted_stuck_timer: float = 0.0
var _ai_ray_query: PhysicsRayQueryParameters3D = null
var _ai_rear_ray_query: PhysicsRayQueryParameters3D = null
var _disembark_ray_query: PhysicsRayQueryParameters3D = null
var _ai_ray_exclude: Array[RID] = []

# Headlights state: -1 = auto (night/storm), 0 = forced off, 1 = forced on
var _lights_override: int = -1
var _lights_active: bool = false

# Horn & sound-ring pulse state
var _horn_cooldown_left: float = 0.0
var _horn_ring_timer: float = -1.0

# Camera orbit state
var _cam_orbit_yaw: float = 0.0
var _cam_orbit_pitch: float = -0.22
var _cam_idle_timer: float = 0.0
var _cam_rig_yaw: float = SPAWN_YAW
var _cabin_look_yaw: float = 0.0
var _cabin_look_pitch: float = -0.05
var _rmb_looking: bool = false

var _anim_t: float = 0.0
var _idle_proc_accum: float = 0.0

# Cached scene nodes & materials
@onready var _visual_root: Node3D = $VisualRoot
@onready var _wheel_fl: VehicleWheel3D = $WheelFL
@onready var _wheel_fr: VehicleWheel3D = $WheelFR
@onready var _wheel_rl: VehicleWheel3D = $WheelRL
@onready var _wheel_rr: VehicleWheel3D = $WheelRR
@onready var _camera_rig: Node3D = $CameraRig
@onready var _follow_spring: SpringArm3D = $CameraRig/SpringArm3D
@onready var _follow_camera: Camera3D = $CameraRig/SpringArm3D/FollowCamera
@onready var _cabin_camera: Camera3D = $CabinCamera

var _game_state: Node = null
var _ocean_physics: Node = null
var _steering_wheel: Node3D = null
var _steering_base_basis: Basis = Basis.IDENTITY
var _flag_cloth: Node3D = null
var _flag_mi: MeshInstance3D = null
var _flag_mat: ShaderMaterial = null
var _seated_commander: Node3D = null
var _seated_commander_rig: Dictionary = {}
var _headlight_beams: Node3D = null
var _headlight_lens_mat: StandardMaterial3D = null
var _brakelight_mat: StandardMaterial3D = null
var _horn_ring_mesh: MeshInstance3D = null
var _horn_ring_mat: ShaderMaterial = null
var _rear_spray_l: GPUParticles3D = null
var _rear_spray_r: GPUParticles3D = null
var _rear_spray_mat: StandardMaterial3D = null
var _current_friction_slip: float = 3.20
var _action_buttons: Array[Dictionary] = [
	{"id": "horn", "label": "Còi (H)"},
	{"id": "cam", "label": "Cabin (V)"},
	{"id": "lights", "label": "Đèn pha"},
]


func _ready() -> void:
	add_to_group("interactable_vehicles")
	global_position = SPAWN_POS
	global_rotation = Vector3(0.0, SPAWN_YAW, 0.0)
	_prev_parked_y = global_position.y
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_configure_physics_and_wheels()
	_setup_navigation_obstacle()
	_setup_visuals()
	_build_commander_flag()
	_build_seated_commander_avatar()
	_build_orderly_driver_avatar()
	_build_lights_and_volumetric_beams()
	_build_horn_sound_ring()
	_build_rear_wheel_particles()

	_ai_ray_exclude = [get_rid()]
	_ai_ray_query = PhysicsRayQueryParameters3D.new()
	_ai_ray_query.collision_mask = 1 | 2
	_ai_ray_query.exclude = _ai_ray_exclude
	_ai_rear_ray_query = PhysicsRayQueryParameters3D.new()
	_ai_rear_ray_query.collision_mask = 1 | 2
	_ai_rear_ray_query.exclude = _ai_ray_exclude
	_disembark_ray_query = PhysicsRayQueryParameters3D.new()
	_disembark_ray_query.collision_mask = 1
	_disembark_ray_query.exclude = _ai_ray_exclude

	# Decouple follow camera rig for silky-smooth damped tracking (never jitters on suspension bumps)
	_camera_rig.top_level = true
	_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	_cam_rig_yaw = global_rotation.y
	_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI, 0.0)
	if _follow_spring != null:
		_follow_spring.add_excluded_object(get_rid())

	_follow_camera.current = false
	_cabin_camera.current = false
	brake = 65.0
	_update_lights_state(true)


func _exit_tree() -> void:
	if _rear_spray_l != null:
		_rear_spray_l.emitting = false
	if _rear_spray_r != null:
		_rear_spray_r.emitting = false
	_rear_spray_mat = null
	if _flag_mi != null and is_instance_valid(_flag_mi):
		_flag_mi.material_override = null
	if _flag_mat != null:
		_flag_mat.set_shader_parameter(PARAM_FLAG_TEX, null)
		_flag_mat.shader = null
	_flag_mi = null
	_flag_mat = null
	_flag_cloth = null
	_ai_ray_query = null
	_ai_rear_ray_query = null
	_disembark_ray_query = null
	_ai_ray_exclude.clear()
	_summon_target_player = null
	_driver_player = null
	_prev_camera = null
	_orderly_rig.clear()
	_seated_commander_rig.clear()


func _setup_navigation_obstacle() -> void:
	_nav_obstacle = get_node_or_null("JeepNavObstacle") as NavigationObstacle3D
	if _nav_obstacle == null:
		_nav_obstacle = NavigationObstacle3D.new()
		_nav_obstacle.name = "JeepNavObstacle"
		add_child(_nav_obstacle)
	_nav_obstacle.radius = 2.6
	_nav_obstacle.height = 2.1
	_nav_obstacle.avoidance_enabled = true
	_nav_obstacle.affect_navigation_mesh = false


func _configure_physics_and_wheels() -> void:
	mass = 1580.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.42, 0.06)
	linear_damp = 0.06
	angular_damp = 0.24

	var wheels: Array[VehicleWheel3D] = [_wheel_fl, _wheel_fr, _wheel_rl, _wheel_rr]
	for i in range(wheels.size()):
		var w := wheels[i]
		if w == null:
			continue
		w.position.y = 0.56
		w.wheel_radius = 0.418
		w.wheel_rest_length = 0.22
		w.suspension_travel = 0.18
		# V8.1.0: Synced Jolt 4x4 suspension matching GLB tire radius 0.4171m (0.0mm sink, +0.04m min travel clearance)
		w.suspension_stiffness = 62.0
		w.suspension_max_force = 22000.0
		w.damping_compression = 4.2
		w.damping_relaxation = 5.0
		w.wheel_friction_slip = 3.2
		w.wheel_roll_influence = 0.16
		w.use_as_traction = true
		w.use_as_steering = (i < 2)


func _build_rear_wheel_particles() -> void:
	_rear_spray_mat = StandardMaterial3D.new()
	_rear_spray_mat.albedo_color = Color(0.84, 0.89, 0.94, 0.54)
	_rear_spray_mat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	_rear_spray_mat.vertex_color_use_as_albedo = true
	_rear_spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rear_spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rear_spray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_rear_spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES

	_rear_spray_l = _create_wheel_spray_emitter("RearWheelSprayL", Vector3(-0.82, 0.22, -1.35))
	_rear_spray_r = _create_wheel_spray_emitter("RearWheelSprayR", Vector3( 0.82, 0.22, -1.35))


func _create_wheel_spray_emitter(node_name: String, local_pos: Vector3) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = node_name
	gp.position = local_pos
	gp.amount = 24
	gp.lifetime = 0.52
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-3.0, -1.0, -4.0), Vector3(6.0, 4.0, 8.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.14, 0.08, 0.16)
	pmat.direction = Vector3(0.0, 0.48, -0.88).normalized()
	pmat.spread = 20.0
	pmat.initial_velocity_min = 1.6
	pmat.initial_velocity_max = 3.4
	pmat.gravity = Vector3(0.0, -4.8, 0.0)
	pmat.scale_min = 0.22
	pmat.scale_max = 0.56
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.20, 0.72, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.82),
		Color(1.0, 1.0, 1.0, 0.36),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pmat.color_ramp = ramp_tex
	gp.process_material = pmat

	var q := QuadMesh.new()
	q.size = Vector2(0.42, 0.42)
	q.material = _rear_spray_mat
	gp.draw_pass_1 = q
	add_child(gp)
	return gp


func _is_on_paved_surface(px: float, pz: float) -> bool:
	# 1. Central Parade Plaza
	if px >= -58.0 and px <= 58.0 and pz >= -233.0 and pz <= -107.0:
		return true
	# 2. Airfield Runway, Apron, East Heavy Apron, UAV Battalion Complex & Straightened Jog Track + N-S connectors
	if px >= -190.0 and px <= 190.0 and pz >= -358.0 and pz <= -246.0:
		return true
	if px >= 60.0 and px <= 172.0 and pz >= -311.0 and pz <= -280.0:
		return true
	if px >= 17.0 and px <= 31.0 and pz >= -255.5 and pz <= -231.5:
		return true
	# 2B. Air Terminal Landside Forecourt (Plot P6), P6 Flare & Passenger Gate Drop-Off Connector
	if px >= 64.0 and px <= 88.0 and pz >= -246.0 and pz <= -234.0:
		return true
	if px >= 71.0 and px <= 81.0 and pz >= -235.0 and pz <= -232.5:
		return true
	if px >= 72.0 and px <= 80.0 and pz >= -260.0 and pz <= -246.0:
		return true
	# 2C. Oil & Gas & Aviation Blvd, Oil & Gas HQ Granite Apron, KamAZ Fuel Bay, Yard & East Sidewalk
	if px >= 56.5 and px <= 143.5 and pz >= -234.0 and pz <= -226.0:
		return true
	if px >= 114.5 and px <= 121.5 and pz >= -227.2 and pz <= -224.5:
		return true
	if px >= 125.5 and px <= 137.0 and pz >= -234.0 and pz <= -224.8:
		return true
	if px >= 107.0 and px <= 136.5 and pz >= -225.6 and pz <= -206.0:
		return true
	# 3. East-West Spine, East Bypass, East Ring N & SE, Bastion-P SE Spur, Brigade 147 Flare & Radar Forecourt
	if px >= -194.0 and px <= 78.0 and pz >= -201.0 and pz <= -191.0:
		return true
	if px >= 68.0 and px <= 144.0 and pz >= -180.0 and pz <= -171.0:
		return true
	if px >= 68.0 and px <= 78.0 and pz >= -194.0 and pz <= -171.0:
		return true
	# Full East Ring Road (North Z[-233.5..-199.5] + Mid + SE Ring Spur Z[-172.0..-149.8]) & Bastion-P SE Spur
	if px >= 135.5 and px <= 143.5 and pz >= -234.0 and pz <= -149.2:
		return true
	if px >= 136.5 and px <= 144.5 and pz >= -150.2 and pz <= -137.5:
		return true
	if px >= 136.0 and px <= 207.5 and pz >= -150.2 and pz <= -147.0:
		return true
	# Brigade 147 West Gate Flare & Internal E-W Road (Z[-198.5..-185.5], matching gate exactly!)
	if px >= 142.5 and px <= 218.5 and pz >= -199.0 and pz <= -185.0:
		return true
	if px >= 81.0 and px <= 106.0 and pz >= -197.0 and pz <= -178.0:
		return true
	if px >= -73.0 and px <= -56.0 and pz >= -233.0 and pz <= -215.0:
		return true
	# 3B. Military Technical Spurs to S-400 NW / S-400 NE + E-W Connector Links & Defense Concrete Pads
	if px >= -195.2 and px <= -188.0 and pz >= -283.5 and pz <= -243.8:
		return true
	if px >= -203.5 and px <= -193.0 and pz >= -247.8 and pz <= -243.8:
		return true
	if px >= 188.0 and px <= 195.2 and pz >= -281.5 and pz <= -245.2:
		return true
	if px >= 142.5 and px <= 194.0 and pz >= -247.8 and pz <= -245.2:
		return true
	if px >= 137.5 and px <= 143.5 and pz >= -247.8 and pz <= -233.0:
		return true
	if px >= -248.5 and px <= -193.5 and pz >= -300.5 and pz <= -259.5:
		return true
	if px >= 193.5 and px <= 248.5 and pz >= -300.5 and pz <= -255.5:
		return true
	if px >= 141.5 and px <= 196.5 and pz >= -147.5 and pz <= -120.5:
		return true
	# 4. Residential Town Roads, SW Promenade->Plaza, Turnaround, School, Cultural Plaza, Solar Connector & Clinic Yard
	if px >= -147.0 and px <= -137.0 and pz >= -230.0 and pz <= -147.0:
		return true
	# Coastal Promenade + SW Coastal Promenade -> Plaza SW Connector (X[-80.0..-57.0], Z[-148.5..-142.5])
	if px >= -234.0 and px <= -56.5 and pz >= -149.5 and pz <= -142.0:
		return true
	if px >= -193.0 and px <= -175.0 and pz >= -205.0 and pz <= -187.0:
		return true
	# Expanded Primary & Middle School Courtyard (X[-170..-116], Z[-245..-227]) + Gate Approach
	if px >= -171.0 and px <= -115.0 and pz >= -246.0 and pz <= -226.0:
		return true
	# West Town Cultural Hall + Volleyball Court + Open-Air Canteen Plaza & Extended Solar Park Connector
	if px >= -254.0 and px <= -208.0 and pz >= -231.0 and pz <= -188.0:
		return true
	if px >= -245.5 and px <= -239.0 and pz >= -238.0 and pz <= -229.5:
		return true
	if px >= -254.6 and px <= -251.0 and pz >= -249.0 and pz <= -229.5:
		return true
	# Unified Culture Cluster East Spur North/South + House #6 Rear Walkway, West Lane, Cross-N & Cross-S
	if px >= -209.5 and px <= -202.5 and pz >= -244.5 and pz <= -209.0:
		return true
	if px >= -209.5 and px <= -202.5 and pz >= -183.5 and pz <= -148.0:
		return true
	if px >= -209.5 and px <= -206.0 and pz >= -204.0 and pz <= -188.5:
		return true
	if px >= -233.5 and px <= -226.5 and pz >= -184.0 and pz <= -147.5:
		return true
	if px >= -209.5 and px <= -175.5 and pz >= -210.0 and pz <= -203.0:
		return true
	if px >= -233.0 and px <= -175.5 and pz >= -189.5 and pz <= -182.5:
		return true
	# Medical Clinic Concrete Yard (X[-138.2..-131.0], Z[-171..-154]) & Expanded Emergency Bay (X[-131..-118], Z[-163..-154])
	if px >= -138.8 and px <= -130.5 and pz >= -174.0 and pz <= -153.5:
		return true
	if px >= -131.5 and px <= -117.5 and pz >= -163.5 and pz <= -153.5:
		return true
	# 5. Commander Residence Paved Walkway, Concrete Jeep Driveway, Carport & Courtyard
	if px >= 56.0 and px <= 135.0 and pz >= -141.0 and pz <= -112.0:
		return true
	# 6. Marine Brigade 147 Paved Base & Defense Concrete Pads
	if px >= 147.0 and px <= 248.0 and pz >= -247.0 and pz <= -149.0:
		return true
	# 7. South/West Harbor Causeways, Main Naval Pier, East Dockyard & Mainland Port Quays
	if px >= 5.0 and px <= 24.0 and pz >= -109.0 and pz <= -8.0:
		return true
	if px >= 8.0 and px <= 228.0 and pz >= -16.0 and pz <= 10.0:
		return true
	if px >= -31.0 and px <= -17.0 and pz >= -110.0 and pz <= -46.0:
		return true
	if px >= -112.0 and px <= -16.0 and pz >= -50.0 and pz <= -30.0:
		return true
	return false


func _update_weather_grip_and_spray(delta: float) -> void:
	var rain_f: float = float(_game_state.rain_factor) if _game_state != null else 0.0
	var storm_f: float = float(_game_state.storm_factor) if _game_state != null else 0.0
	var wet: float = clampf(maxf(rain_f, storm_f), 0.0, 1.0)
	# Dynamic wet road grip: 3.20 dry -> 2.15 wet/storm (controlled subtle wet slide!)
	var target_slip := lerpf(3.20, 2.15, wet)
	if absf(_current_friction_slip - target_slip) > 0.005:
		_current_friction_slip = move_toward(_current_friction_slip, target_slip, delta * 1.4)
		if _wheel_fl != null:
			_wheel_fl.wheel_friction_slip = _current_friction_slip
		if _wheel_fr != null:
			_wheel_fr.wheel_friction_slip = _current_friction_slip
		if _wheel_rl != null:
			_wheel_rl.wheel_friction_slip = _current_friction_slip
		if _wheel_rr != null:
			_wheel_rr.wheel_friction_slip = _current_friction_slip

	# Rear wheel water spray (>15 km/h in rain) or fine off-road dust (>12 km/h ONLY on unpaved grass/sand!)
	var is_wet_spray := wet > 0.15 and _speed_kmh > 15.0
	var on_grass_sand := false
	if not is_wet_spray and _speed_kmh > 12.0:
		on_grass_sand = not _is_on_paved_surface(global_position.x, global_position.z)
	var emit_now := visible and (InteriorManager == null or not InteriorManager.is_in_interior()) and (is_wet_spray or on_grass_sand)
	if _rear_spray_mat != null:
		if is_wet_spray:
			_rear_spray_mat.albedo_color = Color(0.84, 0.90, 0.96, 0.56)
		else:
			_rear_spray_mat.albedo_color = Color(0.76, 0.68, 0.54, 0.40)
	var ratio := clampf((_speed_kmh - 10.0) / 30.0, 0.22, 1.0)
	var spd_scale := lerpf(0.8, 1.45, ratio)
	if _rear_spray_l != null:
		_rear_spray_l.emitting = emit_now
		if emit_now:
			_rear_spray_l.amount_ratio = ratio
			_rear_spray_l.speed_scale = spd_scale
	if _rear_spray_r != null:
		_rear_spray_r.emitting = emit_now
		if emit_now:
			_rear_spray_r.amount_ratio = ratio
			_rear_spray_r.speed_scale = spd_scale


func _setup_visuals() -> void:
	var loaded_glb := false
	if ResourceLoader.exists(GLB_PATH):
		var packed := load(GLB_PATH) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "UAZ469Model"
				# GLB is -Z forward; VehicleBody3D drives +Z forward -> rotate 180 deg around Y
				inst.rotation.y = PI
				_visual_root.add_child(inst)
				_tune_glb_materials(inst)

				# Hook SteeringWheel for live rotation around its column axis
				var sw := inst.find_child("SteeringWheel", true, false) as Node3D
				if sw != null:
					_steering_wheel = sw
					_steering_base_basis = sw.basis

				# Reparent the 4 sculpted Blender wheels directly into the 4 VehicleWheel3D nodes!
				_attach_glb_wheel(inst, "Wheel_FL", _wheel_fl)
				_attach_glb_wheel(inst, "Wheel_FR", _wheel_fr)
				_attach_glb_wheel(inst, "Wheel_RL", _wheel_rl)
				_attach_glb_wheel(inst, "Wheel_RR", _wheel_rr)
				loaded_glb = true

	if not loaded_glb:
		_build_procedural_uaz_fallback()


func _attach_glb_wheel(glb_root: Node3D, node_name: String, target_wheel: VehicleWheel3D) -> void:
	if target_wheel == null:
		return
	var wn := glb_root.find_child(node_name, true, false) as Node3D
	if wn == null:
		_add_fallback_wheel_mesh(target_wheel)
		return
	if wn.get_parent() != null:
		wn.get_parent().remove_child(wn)
	wn.position = Vector3.ZERO
	wn.rotation = Vector3(0.0, PI, 0.0)
	wn.scale = Vector3.ONE
	target_wheel.add_child(wn)


func _tune_glb_materials(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var aabb := mi.get_aabb()
			var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
			var is_major := max_dim >= 0.45
			mi.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if is_major
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			mi.visibility_range_end = 520.0 if is_major else 280.0
			mi.visibility_range_end_margin = 30.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for c in n.get_children():
			stack.push_back(c)


func _build_procedural_uaz_fallback() -> void:
	var m_olive := StandardMaterial3D.new()
	m_olive.albedo_color = Color(0.21, 0.28, 0.15)
	m_olive.roughness = 0.64
	m_olive.metallic = 0.14

	var m_dark := StandardMaterial3D.new()
	m_dark.albedo_color = Color(0.14, 0.16, 0.15)
	m_dark.roughness = 0.72
	m_dark.metallic = 0.35

	var m_glass := StandardMaterial3D.new()
	m_glass.albedo_color = Color(0.14, 0.28, 0.36, 0.55)
	m_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_glass.roughness = 0.15

	# Lower tub & hood (+Z forward)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 0.74, -0.20), Vector3(1.64, 0.56, 3.65), m_olive, false, true)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.06,  1.26), Vector3(1.32, 0.34, 1.18), m_olive, false, true)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 0.58,  1.96), Vector3(1.76, 0.16, 0.18), m_dark, false, false)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 0.56, -1.94), Vector3(1.72, 0.16, 0.16), m_dark, false, false)
	# Windshield frame + glass
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.54,  0.60), Vector3(1.52, 0.54, 0.05), m_glass, false, false)
	# Rollbar hoops
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.84, -0.45), Vector3(1.48, 0.06, 0.06), m_dark, false, false)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.84, -1.66), Vector3(1.48, 0.06, 0.06), m_dark, false, false)

	# Fallback steering wheel at driver left (+X = +0.38 in +Z-forward space)
	var sw_pivot := Node3D.new()
	sw_pivot.name = "SteeringWheel"
	sw_pivot.position = Vector3(0.38, 1.18, 0.20)
	sw_pivot.rotation = Vector3(-1.02, 0.0, 0.0)
	_visual_root.add_child(sw_pivot)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.17
	tor.outer_radius = 0.21
	tor.rings = 16
	tor.ring_segments = 8
	tor.material = m_dark
	var sw_mi := MeshInstance3D.new()
	sw_mi.mesh = tor
	sw_pivot.add_child(sw_mi)
	_steering_wheel = sw_pivot
	_steering_base_basis = sw_pivot.basis

	for w in [_wheel_fl, _wheel_fr, _wheel_rl, _wheel_rr]:
		_add_fallback_wheel_mesh(w)


func _add_fallback_wheel_mesh(wheel: VehicleWheel3D) -> void:
	if wheel == null:
		return
	var tire := CylinderMesh.new()
	tire.top_radius = 0.418
	tire.bottom_radius = 0.418
	tire.height = 0.26
	tire.radial_segments = 14
	tire.material = WorldBuilderUtils.get_mat("rubber_black")
	var mi := MeshInstance3D.new()
	mi.mesh = tire
	mi.rotation.z = PI * 0.5
	wheel.add_child(mi)


func _build_commander_flag() -> void:
	# Iconic Naval Commander pennant staff mounted on front-right fender (-X = -0.82, +Z = +1.70)
	var staff := Node3D.new()
	staff.name = "CommanderFlagStaff"
	staff.position = Vector3(-0.82, 1.04, 1.72)
	_visual_root.add_child(staff)

	WorldBuilderUtils.add_cylinder(staff, Vector3(0.0, 0.34, 0.0), 0.011, 0.014, 0.68, WorldBuilderUtils.get_mat("stainless"), false, false, 8)
	WorldBuilderUtils.add_cylinder(staff, Vector3(0.0, 0.70, 0.0), 0.022, 0.022, 0.04, WorldBuilderUtils.get_mat("gold"), false, false, 8)

	var cloth_pivot := Node3D.new()
	cloth_pivot.name = "CommanderFlagCloth"
	cloth_pivot.position = Vector3(0.0, 0.56, 0.0)
	staff.add_child(cloth_pivot)

	# Flag streams backward along -Z when driving +Z (16x10 GPU cloth Vietnam National Flag anchored flush on staff!)
	var flag_mi := WorldBuilderUtils.add_vietnam_flag(cloth_pivot, Vector3(0.0, 0.0, -0.195), 0.39, 0.26, false)
	flag_mi.rotation.y = PI * 0.5
	_flag_cloth = cloth_pivot
	_flag_mi = flag_mi
	if _flag_mi != null:
		_flag_mat = WorldBuilderUtils.make_vehicle_flag_mat()
		if _flag_mat != null:
			_flag_mi.material_override = _flag_mat
			_update_vehicle_flag_wind()


func _build_seated_commander_avatar() -> void:
	# V2.0 Phase 5: Real smooth-skinned 17-bone HumanoidRigHelper avatar wearing Commander's live outfit!
	# Jeep drives +Z forward; HumanoidRig faces -Z -> rotate Y by PI so Commander faces windshield!
	var root := Node3D.new()
	root.name = "SeatedCommander"
	root.position = DRIVER_SEAT_POS
	root.rotation.y = PI
	root.visible = false
	_visual_root.add_child(root)

	_seated_commander_rig = HumanoidRigHelper.build_character_rig(root, false, "male_adult")
	_sync_seated_commander_outfit(GameState.current_outfit)
	if not GameState.outfit_changed.is_connected(_on_commander_outfit_changed):
		GameState.outfit_changed.connect(_on_commander_outfit_changed)
	HumanoidRigHelper.apply_pose(_seated_commander_rig, "steer_wheel", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0)
	_seated_commander = root


func _build_orderly_driver_avatar() -> void:
	# V3.0 Wave 2: Orderly AI Driver "Công vụ Hùng" (cast_shadow = false per Metal Rule #1!)
	var root := Node3D.new()
	root.name = "OrderlyDriverHung"
	root.position = DRIVER_SEAT_POS
	root.rotation.y = PI
	root.visible = false
	_visual_root.add_child(root)

	_orderly_rig = HumanoidRigHelper.build_character_rig(root, false, "male_adult")
	if not _orderly_rig.is_empty():
		HumanoidRigHelper.apply_appearance(_orderly_rig, ORDERLY_APPEARANCE)
		HumanoidRigHelper.apply_pose(_orderly_rig, "steer_wheel", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0)
	_orderly_driver = root


func _on_commander_outfit_changed(outfit_idx: int, _outfit_name: String) -> void:
	_sync_seated_commander_outfit(outfit_idx)


func _sync_seated_commander_outfit(outfit_idx: int) -> void:
	if _seated_commander_rig.is_empty():
		return
	var idx := clampi(outfit_idx, 0, PlayerCommander.OUTFIT_SPECS.size() - 1)
	HumanoidRigHelper.apply_appearance(_seated_commander_rig, PlayerCommander.OUTFIT_SPECS[idx])


func _build_lights_and_volumetric_beams() -> void:
	# 0 OmniLight3D / 0 SpotLight3D! Uses pure emissive lenses + additive volumetric light cones
	_headlight_lens_mat = StandardMaterial3D.new()
	_headlight_lens_mat.albedo_color = Color(1.0, 0.98, 0.88)
	_headlight_lens_mat.emission_enabled = true
	_headlight_lens_mat.emission = Color(1.0, 0.95, 0.76)
	_headlight_lens_mat.emission_energy_multiplier = 0.2

	for sx in [-0.60, 0.60]:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.105
		disc.bottom_radius = 0.105
		disc.height = 0.02
		disc.radial_segments = 12
		disc.material = _headlight_lens_mat
		var mi := MeshInstance3D.new()
		mi.mesh = disc
		mi.position = Vector3(sx, 0.96, 1.945)
		mi.rotation.x = PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(mi)

	# Additive Volumetric Headlight Cones projecting forward along +Z (16m reach)
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.95, 0.78, 0.26);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.75) * smoothstep(0.0, 0.06, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.45);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = beam_shader

	var beams_root := Node3D.new()
	beams_root.name = "VolumetricHeadlightBeams"
	_visual_root.add_child(beams_root)
	for sx in [-0.60, 0.60]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.11
		cone.bottom_radius = 2.35
		cone.height = 16.0
		cone.radial_segments = 14
		cone.rings = 3
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = beam_mat
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = cone
		c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# CylinderMesh +Y top_radius -> rotate -PI/2 around X so narrow tip sits at lens (+1.95, y=0.96) and widens downward along +Z
		c_mi.position = Vector3(sx, 0.60, 1.95 + 8.0)
		c_mi.rotation.x = -PI * 0.5 + 0.045
		beams_root.add_child(c_mi)
	_headlight_beams = beams_root

	# Rear Emissive Brake Lights (-Z rear fascia)
	_brakelight_mat = StandardMaterial3D.new()
	_brakelight_mat.albedo_color = Color(0.85, 0.08, 0.06)
	_brakelight_mat.emission_enabled = true
	_brakelight_mat.emission = Color(1.0, 0.12, 0.08)
	_brakelight_mat.emission_energy_multiplier = 0.25

	for sx in [-0.68, 0.68]:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.17, 0.10, 0.025)
		bm.material = _brakelight_mat
		var b_mi := MeshInstance3D.new()
		b_mi.mesh = bm
		b_mi.position = Vector3(sx, 0.86, -1.955)
		b_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(b_mi)

	# Amber Turn / Hazard Indicators for Orderly AI Driver (0 dynamic lights, emissive only!)
	_hazard_mat = StandardMaterial3D.new()
	_hazard_mat.albedo_color = Color(0.95, 0.56, 0.08)
	_hazard_mat.emission_enabled = true
	_hazard_mat.emission = Color(1.0, 0.62, 0.08)
	_hazard_mat.emission_energy_multiplier = 0.15

	var ind_mesh := BoxMesh.new()
	ind_mesh.size = Vector3(0.11, 0.075, 0.028)
	ind_mesh.material = _hazard_mat
	for pos_i: Vector3 in [
		Vector3(-0.74, 0.94,  1.945),
		Vector3( 0.74, 0.94,  1.945),
		Vector3(-0.74, 0.98, -1.955),
		Vector3( 0.74, 0.98, -1.955),
	]:
		var h_mi := MeshInstance3D.new()
		h_mi.mesh = ind_mesh
		h_mi.position = pos_i
		h_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual_root.add_child(h_mi)


func _build_horn_sound_ring() -> void:
	# Expanding acoustic pulse ring visual around Jeep when Commander honks horn (zero runtime alloc!)
	var ring_shader := Shader.new()
	ring_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 ring_color : source_color = vec4(0.32, 0.90, 1.0, 0.85);
uniform float alpha_scale = 0.0;
void fragment() {
	float v_fade = sin(UV.y * 3.14159265);
	ALBEDO = ring_color.rgb;
	ALPHA = ring_color.a * v_fade * alpha_scale;
}
"""
	_horn_ring_mat = ShaderMaterial.new()
	_horn_ring_mat.shader = ring_shader

	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.0
	cyl.bottom_radius = 1.0
	cyl.height = 0.55
	cyl.radial_segments = 32
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = _horn_ring_mat

	_horn_ring_mesh = MeshInstance3D.new()
	_horn_ring_mesh.name = "HornPulseRing"
	_horn_ring_mesh.mesh = cyl
	_horn_ring_mesh.position = Vector3(0.0, 0.65, 0.0)
	_horn_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_horn_ring_mesh.visible = false
	add_child(_horn_ring_mesh)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_controlled:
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
		var allow_btn := (mb.button_index == MOUSE_BUTTON_RIGHT) or (is_chauffeur_mode() and mb.button_index == MOUSE_BUTTON_LEFT)
		if allow_btn:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				_cam_idle_timer = 0.0
			if mb.button_index == MOUSE_BUTTON_RIGHT:
				if _rmb_looking:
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
	if not _is_controlled or GameState.is_gameplay_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_H:
				trigger_action("horn")
				get_viewport().set_input_as_handled()
			KEY_V:
				trigger_action("cam")
				get_viewport().set_input_as_handled()
			KEY_L:
				trigger_action("lights")
				get_viewport().set_input_as_handled()


func _is_on_pier_deck_surface(px: float, pz: float) -> bool:
	# Main Naval Pier 1 & Spine [10..250, -10..6] + South Naval Causeway [6..22, -108..-10]
	if px >= 8.0 and px <= 252.0 and pz >= -12.0 and pz <= 8.0:
		return true
	if px >= 5.0 and px <= 23.0 and pz >= -110.0 and pz <= -8.0:
		return true
	# Finger Pier 2 [142..158, 6..100] & Finger Pier 3 [210..226, 6..108]
	if px >= 141.0 and px <= 159.0 and pz >= 5.0 and pz <= 101.0:
		return true
	if px >= 209.0 and px <= 227.0 and pz >= 5.0 and pz <= 109.0:
		return true
	# Zone B Apron, SE Breakwater, FlagshipApproachTrestle [354..402, -10..4] & OuterFrigatePier [402..420, -10..150]
	if px >= 249.0 and px <= 355.0 and pz >= -15.0 and pz <= 15.0:
		return true
	if px >= 345.0 and px <= 363.0 and pz >= -14.0 and pz <= 125.0:
		return true
	if px >= 353.0 and px <= 403.0 and pz >= -11.0 and pz <= 5.0:
		return true
	if px >= 401.0 and px <= 421.0 and pz >= -11.0 and pz <= 151.0:
		return true
	# West Mainland Causeway & Port Quays + Fishing Lock Quays
	if px >= -32.0 and px <= -16.0 and pz >= -110.0 and pz <= -32.0:
		return true
	if px >= -112.0 and px <= -16.0 and pz >= -50.0 and pz <= -30.0:
		return true
	if px >= -295.0 and px <= -140.0 and pz >= -148.0 and pz <= -116.0:
		return true
	return false


func _physics_process(delta: float) -> void:
	# Comprehensive watchdog: NaN/Inf, fell into ocean, abnormal altitude
	if not global_position.is_finite() or not global_transform.basis.is_finite():
		_recover_to_nearest_safe_road("tọa độ không hợp lệ")
		return
	if global_position.y < -0.5:
		_recover_to_nearest_safe_road("rơi xuống biển")
		return
	if global_position.y > 18.0:
		_recover_to_nearest_safe_road("lệch cao độ bất thường")
		return

	var in_interior := _interior_frozen or (InteriorManager != null and InteriorManager.is_inside_interior)
	var in_cinematic := _intro_frozen or (GameState != null and GameState.cinematic_playing)

	# Freeze RigidBody completely when hidden, inside interior, or playing cinematic (prevents truck ramming or ramp drift!)
	if not visible or in_interior or in_cinematic:
		if _ext_locked_freeze and freeze and (_nav_obstacle == null or not _nav_obstacle.avoidance_enabled):
			return
		if _nav_obstacle != null and _nav_obstacle.avoidance_enabled:
			_nav_obstacle.avoidance_enabled = false
		engine_force = 0.0
		brake = 75.0
		_is_braking_visual = false
		_is_reversing = false
		_gear_label = "P"
		_speed_kmh = 0.0
		_beach_stuck_timer = 0.0
		_inverted_stuck_timer = 0.0
		_parked_still_timer = 0.0
		_ext_locked_freeze = true
		_prev_parked_y = global_position.y
		_update_weather_grip_and_spray(delta)
		if not freeze:
			linear_velocity = Vector3.ZERO
			angular_velocity = Vector3.ZERO
			freeze = true
		return

	if _ext_locked_freeze:
		_ext_locked_freeze = false
		_parked_still_timer = 0.0
		_prev_parked_y = global_position.y
		if freeze:
			freeze = false
			sleeping = false

	if _nav_obstacle != null:
		if not _nav_obstacle.avoidance_enabled:
			_nav_obstacle.avoidance_enabled = true
		_nav_obstacle.velocity = Vector3.ZERO if freeze else Vector3(linear_velocity.x, 0.0, linear_velocity.z)

	var fwd_dir := global_transform.basis.z
	var fwd_speed := 0.0 if freeze else linear_velocity.dot(fwd_dir)
	var horiz_speed := 0.0 if freeze else Vector2(linear_velocity.x, linear_velocity.z).length()
	var total_speed := 0.0 if freeze else linear_velocity.length()
	_speed_kmh = horiz_speed * 3.6
	_update_weather_grip_and_spray(delta)
	_update_curb_bump_feedback(delta)

	# Watchdog: stationary/stuck on beach sand or shallow water (y < 2.0) outside pier deck surface > 2.5s
	if global_position.y < 2.0 and not _is_on_pier_deck_surface(global_position.x, global_position.z):
		if horiz_speed < 1.8 or global_position.y < 1.2:
			_beach_stuck_timer += delta
			if _beach_stuck_timer > BEACH_STUCK_TIME_SEC:
				_recover_to_nearest_safe_road("mắc kẹt bãi cát/nước nông")
				return
		else:
			_beach_stuck_timer = maxf(0.0, _beach_stuck_timer - delta * 0.5)
	else:
		_beach_stuck_timer = 0.0

	# Watchdog: stuck upside-down (up_dot < -0.5) at low speed for > 3.0s -> auto-recover to nearest safe road
	var up_dot_wd := global_transform.basis.y.dot(Vector3.UP)
	if up_dot_wd < -0.5 and total_speed < 1.2:
		_inverted_stuck_timer += delta
		if _inverted_stuck_timer > INVERTED_STUCK_TIME_SEC:
			_recover_to_nearest_safe_road("lật xe")
			return
	else:
		_inverted_stuck_timer = 0.0

	# Branch 1: Orderly AI Driver ("Công vụ Hùng") autonomous driving!
	if _drive_mode == DriveMode.ORDERLY_SUMMON or _drive_mode == DriveMode.CHAUFFEUR_DRIVING:
		if GameState.is_gameplay_input_blocked():
			if _rmb_looking:
				_rmb_looking = false
				GameState.release_mouse_capture()
			engine_force = 0.0
			brake = 85.0
			_is_braking_visual = true
			_gear_label = "B"
			return
		_parked_still_timer = 0.0
		_prev_parked_y = global_position.y
		if freeze:
			freeze = false
			sleeping = false
		_physics_process_orderly_ai(delta, fwd_dir, fwd_speed, horiz_speed)
		_apply_anti_flip_stabilizer()
		return

	# Branch 2: Parked, Waiting for pickup, or Chauffeur idle awaiting destination
	if _drive_mode != DriveMode.PLAYER_DRIVE or not _is_controlled or GameState.is_gameplay_input_blocked():
		if _rmb_looking and (not _is_controlled or GameState.is_gameplay_input_blocked()):
			_rmb_looking = false
			GameState.release_mouse_capture()
		engine_force = 0.0
		brake = 75.0
		steering = move_toward(steering, 0.0, STEER_SPEED * delta)
		_steer_current = steering
		_is_braking_visual = false
		_is_reversing = false
		_gear_label = "P"
		if not _is_controlled and (_drive_mode == DriveMode.PARKED or _drive_mode == DriveMode.ORDERLY_WAITING):
			var upright_now := global_transform.basis.y.dot(Vector3.UP) > 0.96
			var cur_y := global_position.y
			if freeze:
				_prev_parked_y = cur_y
				if not upright_now:
					_parked_still_timer = 0.0
					freeze = false
					sleeping = false
			else:
				var all_wheels_contact := (
					_wheel_fl != null and _wheel_fl.is_in_contact()
					and _wheel_fr != null and _wheel_fr.is_in_contact()
					and _wheel_rl != null and _wheel_rl.is_in_contact()
					and _wheel_rr != null and _wheel_rr.is_in_contact()
				)
				var vert_stable := absf(cur_y - _prev_parked_y) < 0.003
				_prev_parked_y = cur_y
				if (
					all_wheels_contact
					and upright_now
					and cur_y >= 2.0
					and horiz_speed < PARKED_FREEZE_SPEED_MPS
					and vert_stable
					and angular_velocity.length() < 0.12
				):
					_parked_still_timer += delta
					if _parked_still_timer > PARKED_FREEZE_DELAY_SEC:
						linear_velocity = Vector3.ZERO
						angular_velocity = Vector3.ZERO
						freeze = true
				else:
					_parked_still_timer = 0.0
					_apply_anti_flip_stabilizer()
		else:
			_parked_still_timer = 0.0
			_prev_parked_y = global_position.y
			if not freeze:
				_apply_anti_flip_stabilizer()
		return

	# Branch 3: Player Manual Driving (Dedicated Touch Pedals & Left/Right Steer + PC WASD/Arrows)
	_parked_still_timer = 0.0
	_prev_parked_y = global_position.y
	if freeze:
		freeze = false
		sleeping = false
	var throttle_in := clampf(_touch_gas_pedal - _touch_brake_pedal, -1.0, 1.0)
	var steer_in := _touch_steer

	var kb_fwd := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
		- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	var kb_steer := float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)) \
		- float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))
	if absf(kb_fwd) > 0.01:
		throttle_in = kb_fwd
	if absf(kb_steer) > 0.01:
		steer_in = kb_steer

	var handbrake := Input.is_key_pressed(KEY_SPACE)

	# Speed-sensitive steering (full tight lock at low speed, steady at top speed)
	var speed_steer_scale := lerpf(1.0, 0.48, clampf(horiz_speed / MAX_FORWARD_SPEED_MPS, 0.0, 1.0))
	var target_steer := clampf(steer_in, -1.0, 1.0) * MAX_STEER_RAD * speed_steer_scale
	_steer_current = move_toward(_steer_current, target_steer, STEER_SPEED * delta)
	steering = _steer_current

	_is_braking_visual = false
	_is_reversing = false

	if handbrake:
		engine_force = 0.0
		brake = HANDBRAKE_FORCE
		_is_braking_visual = true
		_gear_label = "B"
	elif throttle_in > 0.06:
		if fwd_speed < -0.6:
			engine_force = 0.0
			brake = MAX_BRAKE_FORCE
			_is_braking_visual = true
			_gear_label = "B"
		else:
			brake = 0.0
			var speed_ratio := clampf(fwd_speed / MAX_FORWARD_SPEED_MPS, 0.0, 1.0)
			engine_force = throttle_in * MAX_ENGINE_FORCE * (1.0 - speed_ratio * 0.88)
			_gear_label = "D"
	elif throttle_in < -0.06:
		if fwd_speed > 0.8:
			engine_force = 0.0
			brake = MAX_BRAKE_FORCE * clampf(-throttle_in, 0.25, 1.0)
			_is_braking_visual = true
			_gear_label = "B"
		else:
			brake = 0.0
			var rev_ratio := clampf(-fwd_speed / MAX_REVERSE_SPEED_MPS, 0.0, 1.0)
			engine_force = throttle_in * REVERSE_ENGINE_FORCE * (1.0 - rev_ratio * 0.90)
			_is_braking_visual = true
			_is_reversing = true
			_gear_label = "R"
	else:
		engine_force = 0.0
		brake = 14.0 if horiz_speed > 0.35 else 38.0
		_gear_label = "N" if horiz_speed > 0.35 else "P"

	_apply_anti_flip_stabilizer()


func _apply_anti_flip_stabilizer() -> void:
	if freeze:
		return
	var up_vec := global_transform.basis.y
	var up_dot := up_vec.dot(Vector3.UP)
	if up_dot < -0.6:
		# Break 180-deg upside-down cross-product singularity using local forward axis (+Z) so Jeep always self-rights!
		var roll_axis := global_transform.basis.z
		if roll_axis.length_squared() < 0.001:
			roll_axis = Vector3.BACK
		else:
			roll_axis = roll_axis.normalized()
		apply_torque(roll_axis * 24000.0)
	elif up_dot < 0.82:
		var upright_torque := up_vec.cross(Vector3.UP) * 6500.0
		apply_torque(upright_torque)


func _update_curb_bump_feedback(delta: float) -> void:
	if _curb_bump_cd > 0.0:
		_curb_bump_cd = maxf(0.0, _curb_bump_cd - delta)
	# Damped harmonic decay for subtle cabin camera jolt (~0.015m)
	_cam_bump_vel += (-_cam_bump_y * 145.0 - _cam_bump_vel * 18.0) * delta
	_cam_bump_y = clampf(_cam_bump_y + _cam_bump_vel * delta, -0.024, 0.024)
	if absf(_cam_bump_y) < 0.0004 and absf(_cam_bump_vel) < 0.004:
		_cam_bump_y = 0.0
		_cam_bump_vel = 0.0

	var max_step := 0.0
	if _wheel_fl != null:
		if _wheel_fl.is_in_contact():
			var cy := _wheel_fl.get_contact_point().y
			if _fl_had_contact:
				max_step = maxf(max_step, absf(cy - _fl_prev_contact_y))
			_fl_prev_contact_y = cy
			_fl_had_contact = true
		else:
			_fl_had_contact = false
	if _wheel_fr != null:
		if _wheel_fr.is_in_contact():
			var cy := _wheel_fr.get_contact_point().y
			if _fr_had_contact:
				max_step = maxf(max_step, absf(cy - _fr_prev_contact_y))
			_fr_prev_contact_y = cy
			_fr_had_contact = true
		else:
			_fr_had_contact = false

	if max_step > 0.04 and _speed_kmh > 3.0 and _curb_bump_cd <= 0.0:
		_curb_bump_cd = 0.24
		var intensity := clampf(max_step / 0.11, 0.45, 1.0)
		_cam_bump_vel += clampf(max_step * 2.4, 0.14, 0.34)
		if _is_controlled and AudioManager != null and AudioManager.has_method("play_curb_bump"):
			AudioManager.call("play_curb_bump", intensity)


# ==============================================================================
# ORDERLY AI DRIVER ("CÔNG VỤ HÙNG") — PATHFINDING, VEHICLE CONTROL & RECOVERY
# ==============================================================================

func _is_rear_reverse_safe(fwd_dir: Vector3) -> bool:
	_ai_rear_blocked = false
	var rear_flat := Vector3(-fwd_dir.x, 0.0, -fwd_dir.z)
	var rlen_sq := rear_flat.length_squared()
	if rlen_sq < 0.0001:
		_ai_rear_blocked = true
		return false
	rear_flat /= sqrt(rlen_sq)

	# Never reverse off dry island plateau toward beach/ocean (strict island_t <= 0.90 unless on pier/causeway deck!)
	var probe_far_x := global_position.x + rear_flat.x * 4.5
	var probe_far_z := global_position.z + rear_flat.z * 4.5
	var probe_near_x := global_position.x + rear_flat.x * 2.4
	var probe_near_z := global_position.z + rear_flat.z * 2.4
	if _ocean_physics != null and _ocean_physics.has_method("get_normalized_island_t"):
		var t_far := float(_ocean_physics.call("get_normalized_island_t", probe_far_x, probe_far_z))
		var t_near := float(_ocean_physics.call("get_normalized_island_t", probe_near_x, probe_near_z))
		var far_unsafe := (t_far > 0.90 and not _is_on_pier_deck_surface(probe_far_x, probe_far_z))
		var near_unsafe := (t_near > 0.90 and not _is_on_pier_deck_surface(probe_near_x, probe_near_z))
		if far_unsafe or near_unsafe:
			_ai_rear_blocked = true
			return false

	# Zero-alloc rear raycast obstacle + solid ground check using preallocated _ai_rear_ray_query
	var world := get_world_3d()
	if world != null and _ai_rear_ray_query != null:
		var space := world.direct_space_state
		if space != null:
			for ri in range(AI_REAR_RAY_XS.size()):
				var origin := to_global(Vector3(AI_REAR_RAY_XS[ri], 0.72, -2.05))
				_ai_rear_ray_query.from = origin
				_ai_rear_ray_query.to = origin + rear_flat * 4.2
				var hit := space.intersect_ray(_ai_rear_ray_query)
				if not hit.is_empty():
					var hnorm: Vector3 = hit.get("normal", Vector3.ZERO) as Vector3
					if hnorm.y <= 0.62:
						if origin.distance_squared_to(hit["position"] as Vector3) < 3.6 * 3.6:
							_ai_rear_blocked = true
							return false
			# Verify solid drivable ground behind rear bumper (never back over drop-offs!)
			_ai_rear_ray_query.from = Vector3(probe_far_x, global_position.y + 1.5, probe_far_z)
			_ai_rear_ray_query.to = Vector3(probe_far_x, global_position.y - 2.0, probe_far_z)
			var ghit := space.intersect_ray(_ai_rear_ray_query)
			if ghit.is_empty():
				_ai_rear_blocked = true
				return false
			var gpos: Vector3 = ghit["position"] as Vector3
			if gpos.y < 2.0:
				_ai_rear_blocked = true
				return false
	return true


func _sample_safe_ground_y(x: float, z: float, fallback_y: float) -> float:
	var world := get_world_3d()
	if world != null:
		var space := world.direct_space_state
		if space != null:
			var ray_q := _disembark_ray_query
			if ray_q == null:
				ray_q = PhysicsRayQueryParameters3D.new()
				ray_q.collision_mask = 1
				if _ai_ray_exclude.is_empty():
					_ai_ray_exclude = [get_rid()]
				ray_q.exclude = _ai_ray_exclude
				_disembark_ray_query = ray_q
			var start_y := maxf(fallback_y, 6.0) + 4.0
			ray_q.collision_mask = 1
			ray_q.from = Vector3(x, start_y, z)
			ray_q.to = Vector3(x, -2.0, z)
			var hit := space.intersect_ray(ray_q)
			if not hit.is_empty():
				var hit_pos: Vector3 = hit["position"] as Vector3
				var hit_norm: Vector3 = hit.get("normal", Vector3.UP) as Vector3
				if hit_pos.is_finite() and hit_pos.y > fallback_y + 1.5 and hit_pos.y > 4.2:
					ray_q.from = Vector3(x, fallback_y + 1.2, z)
					hit = space.intersect_ray(ray_q)
					if not hit.is_empty():
						hit_pos = hit["position"] as Vector3
						hit_norm = hit.get("normal", Vector3.UP) as Vector3
				if not hit.is_empty() and hit_pos.is_finite() and hit_pos.y >= 1.5 and hit_norm.y > 0.5:
					return hit_pos.y + 0.04
	return fallback_y


func _relocate_orderly_near_goal(goal_world: Vector3) -> void:
	if not goal_world.is_finite():
		cancel_orderly()
		return

	if (_drive_mode == DriveMode.ORDERLY_SUMMON or _drive_mode == DriveMode.CHAUFFEUR_DRIVING) and _summon_relocated:
		# Second stuck after already relocating ~16m away -> complete leg cleanly at nearest clear road node!
		var finish_idx := _find_nearest_safe_road_node(goal_world)
		var fin_pt := ROAD_GRAPH_NODES[finish_idx]
		var d_fin := Vector2(fin_pt.x - goal_world.x, fin_pt.z - goal_world.z).length()
		if d_fin < 4.0:
			# Offset >= 4.0m along an adjacent clear road edge so Jeep never overlaps Commander's goal_world!
			var shifted := false
			for edge in ROAD_GRAPH_EDGES:
				var a := int(edge[0])
				var b := int(edge[1])
				var nbr := -1
				if a == finish_idx and b != 4:
					nbr = b
				elif b == finish_idx and a != 4:
					nbr = a
				if nbr >= 0:
					var nb_pt := ROAD_GRAPH_NODES[nbr]
					var seg_len := Vector2(nb_pt.x - fin_pt.x, nb_pt.z - fin_pt.z).length()
					if seg_len >= 4.5:
						var cand_pt := fin_pt.lerp(nb_pt, clampf(4.6 / seg_len, 0.1, 1.0))
						if Vector2(cand_pt.x - goal_world.x, cand_pt.z - goal_world.z).length() >= 4.0:
							fin_pt = cand_pt
							shifted = true
							break
						var cand_far := fin_pt.lerp(nb_pt, clampf(8.5 / seg_len, 0.1, 1.0))
						if Vector2(cand_far.x - goal_world.x, cand_far.z - goal_world.z).length() >= 4.0:
							fin_pt = cand_far
							shifted = true
							break
			if not shifted:
				var away := Vector2(fin_pt.x - goal_world.x, fin_pt.z - goal_world.z)
				if away.length_squared() > 0.001:
					away = away.normalized() * 4.5
				else:
					away = Vector2(4.5, 0.0)
				fin_pt = Vector3(goal_world.x + away.x, fin_pt.y, goal_world.z + away.y)
		var fin_yaw := atan2(goal_world.x - fin_pt.x, goal_world.z - fin_pt.z)
		freeze = false
		sleeping = false
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		_inverted_stuck_timer = 0.0
		var fin_y := _sample_safe_ground_y(fin_pt.x, fin_pt.z, fin_pt.y)
		global_position = Vector3(fin_pt.x, fin_y, fin_pt.z)
		global_rotation = Vector3(0.0, fin_yaw, 0.0)
		_prev_parked_y = global_position.y
		visible = true
		if _is_controlled and _camera_rig != null:
			_cam_rig_yaw = fin_yaw
			_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)
		_finish_orderly_leg()
		return

	# Find a clear road node ~16m from Commander/goal (skipping Node 4 Kamaz causeway lane)
	var best_idx := -1
	var best_score := INF
	for i in range(ROAD_GRAPH_NODES.size()):
		if i == 4:
			continue
		var np := ROAD_GRAPH_NODES[i]
		var d := Vector2(np.x - goal_world.x, np.z - goal_world.z).length()
		if d >= 8.5 and d <= 38.0:
			var sc := absf(d - 16.0)
			if sc < best_score:
				best_score = sc
				best_idx = i
	if best_idx < 0:
		best_idx = _find_nearest_safe_road_node(goal_world)

	var reloc_pos := ROAD_GRAPH_NODES[best_idx]
	var d_reloc := Vector2(reloc_pos.x - goal_world.x, reloc_pos.z - goal_world.z).length()
	if d_reloc < 7.0:
		# Step ~15m back along an adjacent clear road edge so Jeep drives smoothly up to Commander
		for edge in ROAD_GRAPH_EDGES:
			var a := int(edge[0])
			var b := int(edge[1])
			var nbr := -1
			if a == best_idx and b != 4:
				nbr = b
			elif b == best_idx and a != 4:
				nbr = a
			if nbr >= 0:
				var nb_pt := ROAD_GRAPH_NODES[nbr]
				var seg_len := Vector2(nb_pt.x - reloc_pos.x, nb_pt.z - reloc_pos.z).length()
				if seg_len >= 8.0:
					var u := clampf(15.5 / seg_len, 0.25, 1.0)
					reloc_pos = reloc_pos.lerp(nb_pt, u)
					break

	var yaw_to_goal := atan2(goal_world.x - reloc_pos.x, goal_world.z - reloc_pos.z)
	freeze = false
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	_steer_current = 0.0
	var reloc_y := _sample_safe_ground_y(reloc_pos.x, reloc_pos.z, reloc_pos.y)
	global_position = Vector3(reloc_pos.x, reloc_y, reloc_pos.z)
	global_rotation = Vector3(0.0, yaw_to_goal, 0.0)
	_prev_parked_y = global_position.y
	visible = true
	if _is_controlled and _camera_rig != null:
		_cam_rig_yaw = yaw_to_goal
		_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)

	_stuck_retries = 0
	_stuck_timer = 0.0
	_recovery_timer = 0.0
	_summon_elapsed = 0.0
	_inverted_stuck_timer = 0.0
	_stuck_check_pos = global_position
	_summon_progress_anchor = global_position
	_summon_relocated = true

	if _drive_mode == DriveMode.CHAUFFEUR_DRIVING:
		var rem_d := Vector2(goal_world.x - global_position.x, goal_world.z - global_position.z).length()
		if rem_d <= CHAUFFEUR_ARRIVE_DIST + 1.5:
			_finish_orderly_leg()
			return
	_plan_route_to(goal_world, false)


func _physics_process_orderly_ai(delta: float, fwd_dir: Vector3, fwd_speed: float, horiz_speed: float) -> void:
	if _ai_npc_horn_cd > 0.0:
		_ai_npc_horn_cd = maxf(0.0, _ai_npc_horn_cd - delta)
	if _ai_replan_timer > 0.0:
		_ai_replan_timer = maxf(0.0, _ai_replan_timer - delta)

	# 1. Live goal tracking, offshore safety abort & arrival checks (zero heap allocations!)
	var goal_world := _ai_dest_pos
	var stop_dist := CHAUFFEUR_ARRIVE_DIST
	if _drive_mode == DriveMode.ORDERLY_SUMMON:
		stop_dist = ORDERLY_SUMMON_STOP_DIST
		if _summon_target_player == null or not is_instance_valid(_summon_target_player):
			cancel_orderly()
			return
		var live_p := _summon_target_player.global_position
		if not live_p.is_finite():
			cancel_orderly()
			return
		if _ocean_physics != null and _ocean_physics.has_method("get_normalized_island_t"):
			var live_t := float(_ocean_physics.call("get_normalized_island_t", live_p.x, live_p.z))
			if live_t > 2.60 or live_p.y < 2.0:
				cancel_orderly()
				orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Thủ Trưởng đã rời đảo ra biển, em tạm dừng đánh xe ạ!'")
				return
		var resolved_pos := _resolve_orderly_land_pos(live_p, true, false)
		if not resolved_pos.is_finite():
			cancel_orderly()
			orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Thủ Trưởng đã rời khu vực đường bộ, em tạm dừng đánh xe ạ!'")
			return
		goal_world = resolved_pos
		var moved_dx := goal_world.x - _ai_dest_pos.x
		var moved_dz := goal_world.z - _ai_dest_pos.z
		if (moved_dx * moved_dx + moved_dz * moved_dz) > 64.0 and _ai_replan_timer <= 0.0:
			_ai_dest_pos = _resolve_orderly_land_pos(live_p, true, true)
			if not _ai_dest_pos.is_finite():
				_ai_dest_pos = goal_world
			goal_world = _ai_dest_pos
			_plan_route_to(_ai_dest_pos, true)
			_ai_replan_timer = 1.5

	var dx_goal := goal_world.x - global_position.x
	var dz_goal := goal_world.z - global_position.z
	var dist_goal := sqrt(dx_goal * dx_goal + dz_goal * dz_goal)

	if dist_goal <= stop_dist:
		_ai_braking_to_stop = true
		engine_force = 0.0
		brake = HANDBRAKE_FORCE
		steering = move_toward(steering, 0.0, STEER_SPEED * delta)
		_steer_current = steering
		_is_braking_visual = true
		_is_reversing = false
		_gear_label = "B"
		if horiz_speed < 0.55 or dist_goal <= (stop_dist - 0.55):
			_finish_orderly_leg()
		return

	_ai_braking_to_stop = false

	# 1B. Anti-infinite-stuck progress monitor (>8m progress resets timeout & retry counter!)
	_summon_elapsed += delta
	var anch_dx := global_position.x - _summon_progress_anchor.x
	var anch_dz := global_position.z - _summon_progress_anchor.z
	if (anch_dx * anch_dx + anch_dz * anch_dz) > ORDERLY_PROGRESS_DIST_SQ:
		_summon_progress_anchor = global_position
		_summon_elapsed = 0.0
		_stuck_retries = 0
	var timeout_limit := ORDERLY_SUMMON_STUCK_TIMEOUT if _drive_mode == DriveMode.ORDERLY_SUMMON else 36.0
	if _stuck_retries >= ORDERLY_MAX_STUCK_RETRIES or _summon_elapsed > timeout_limit:
		_relocate_orderly_near_goal(goal_world)
		return

	# 2. 2-Tier 5-Ray obstacle & NPC sensor at 15 Hz (0 heap allocations!)
	_ai_sense_timer += delta
	var ran_sense := false
	if _ai_sense_timer >= AI_SENSE_INTERVAL:
		_ai_sense_timer = 0.0
		ran_sense = true
		_sense_ai_obstacles_and_npcs(fwd_dir)

	# 3. Stuck detection (>2.0s blocked/stalled -> guarded reverse ONLY when rear ray + island_t <= 0.90 are safe!)
	if _recovery_timer > 0.0:
		if ran_sense and not _is_rear_reverse_safe(fwd_dir):
			_recovery_timer = 0.0
			engine_force = 0.0
			brake = MAX_BRAKE_FORCE
			_is_braking_visual = true
			_is_reversing = false
			_gear_label = "B"
			_stuck_retries += 1
			_stuck_timer = 0.0
			_stuck_check_pos = global_position
			if _stuck_retries >= ORDERLY_MAX_STUCK_RETRIES:
				_relocate_orderly_near_goal(goal_world)
			else:
				_plan_route_to(goal_world, false)
			return
		_recovery_timer -= delta
		_steer_current = move_toward(_steer_current, _recovery_steer, STEER_SPEED * 1.2 * delta)
		steering = _steer_current
		brake = 0.0
		var rev_ratio := clampf(-fwd_speed / (MAX_REVERSE_SPEED_MPS * 0.65), 0.0, 1.0)
		engine_force = -REVERSE_ENGINE_FORCE * 0.68 * (1.0 - rev_ratio * 0.85)
		_is_braking_visual = true
		_is_reversing = true
		_gear_label = "R"
		if _recovery_timer <= 0.0:
			_stuck_timer = 0.0
			_stuck_check_pos = global_position
			_plan_route_to(goal_world, false)
		return

	var prog_dx := global_position.x - _stuck_check_pos.x
	var prog_dz := global_position.z - _stuck_check_pos.z
	if (prog_dx * prog_dx + prog_dz * prog_dz) >= STUCK_DIST_THRESHOLD * STUCK_DIST_THRESHOLD:
		_stuck_check_pos = global_position
		_stuck_timer = 0.0
	else:
		# Do not trigger reverse recovery while politely yielding to a moving NPC/vehicle unless stalled > 4.5s
		var eff_stuck_limit := 4.5 if _ai_blocked_by_dynamic else STUCK_TIME_THRESHOLD
		_stuck_timer += delta
		if _stuck_timer >= eff_stuck_limit:
			_stuck_retries += 1
			_stuck_timer = 0.0
			_stuck_check_pos = global_position
			if _stuck_retries >= ORDERLY_MAX_STUCK_RETRIES:
				_relocate_orderly_near_goal(goal_world)
				return
			if _is_rear_reverse_safe(fwd_dir):
				_recovery_timer = RECOVERY_DURATION
				# Backing up with front wheels steered opposite to _ai_clearer_side swings nose toward clearer side!
				_recovery_steer = -_ai_clearer_side * 0.44
			else:
				_plan_route_to(goal_world, false)
			return

	# 4. Advance waypoint cursor & compute lookahead + upcoming corner bend pre-deceleration
	var lookahead_pt := goal_world
	var upcoming_bend_rad := 0.0
	var psize := _ai_path.size()
	if psize > 0:
		while _ai_path_idx < psize - 1:
			var wp := _ai_path[_ai_path_idx]
			var wdx := wp.x - global_position.x
			var wdz := wp.z - global_position.z
			if (wdx * wdx + wdz * wdz) <= 13.69: # 3.7m tight centerline waypoint radius
				_ai_path_idx += 1
			else:
				break
		lookahead_pt = _ai_path[mini(_ai_path_idx, psize - 1)]
		if _ai_path_idx < psize - 1:
			var w_cur := _ai_path[_ai_path_idx]
			var w_nxt := _ai_path[_ai_path_idx + 1]
			var d_cur := Vector2(w_cur.x - global_position.x, w_cur.z - global_position.z).length()
			# Look ahead at turn bend angle BEFORE entering the turn (>30 deg -> pre-decelerate to 2.8-3.5 m/s!)
			var seg_a := Vector2(w_cur.x - global_position.x, w_cur.z - global_position.z)
			var seg_b := Vector2(w_nxt.x - w_cur.x, w_nxt.z - w_cur.z)
			if seg_a.length_squared() > 0.25 and seg_b.length_squared() > 0.25 and d_cur < 15.0:
				upcoming_bend_rad = absf(seg_a.angle_to(seg_b))
			# Also scan 1 step further for sharp 90-degree corners coming up within 14m
			if _ai_path_idx + 2 < psize and d_cur < 8.0:
				var w_nxt2 := _ai_path[_ai_path_idx + 2]
				var seg_c := Vector2(w_nxt2.x - w_nxt.x, w_nxt2.z - w_nxt.z)
				if seg_b.length_squared() > 0.25 and seg_c.length_squared() > 0.25:
					upcoming_bend_rad = maxf(upcoming_bend_rad, absf(seg_b.angle_to(seg_c)) * 0.85)
			if d_cur < 5.2:
				lookahead_pt = w_cur.lerp(w_nxt, clampf(1.0 - d_cur / 5.2, 0.0, 0.55))

	# 5. Pure-pursuit steering in local Jeep space (+Z forward, +X left!)
	var to_wp := Vector3(lookahead_pt.x - global_position.x, 0.0, lookahead_pt.z - global_position.z)
	var local_wp := global_transform.basis.inverse() * to_wp
	var angle_err := atan2(local_wp.x, local_wp.z)

	# Smart 3-point turn if waypoint is behind us and front bumper is near an obstacle (guarded by rear safety!)
	if local_wp.z < -0.5 and absf(angle_err) > 2.05 and _ai_front_blocked and horiz_speed < 2.0:
		if _is_rear_reverse_safe(fwd_dir):
			_recovery_timer = RECOVERY_DURATION
			_recovery_steer = -0.44 if local_wp.x >= 0.0 else 0.44
			_stuck_timer = 0.0
			return

	var desired_steer := clampf(angle_err * 0.96 + _ai_avoid_steer, -MAX_STEER_RAD, MAX_STEER_RAD)
	var speed_steer_scale := lerpf(1.0, 0.62, clampf(horiz_speed / ORDERLY_CRUISE_SPEED_MPS, 0.0, 1.0))
	_steer_current = move_toward(_steer_current, desired_steer * speed_steer_scale, STEER_SPEED * 1.25 * delta)
	steering = _steer_current

	# 6. Target cruise speed (6.6 m/s ~24 km/h), pre-decelerating before >30 deg turns & FULL STOP on <4.2m block!
	var target_speed := ORDERLY_CRUISE_SPEED_MPS
	var corner_scale := lerpf(1.0, 0.44, clampf(absf(angle_err) / 1.05, 0.0, 1.0))
	var approach_scale := clampf((dist_goal - stop_dist) / 12.0, 0.24, 1.0)
	target_speed = ORDERLY_CRUISE_SPEED_MPS * corner_scale * approach_scale * _ai_obstacle_slow

	# Pre-decelerate to 2.8-3.5 m/s before entering turns > 30 deg
	if upcoming_bend_rad > 0.5236: # > 30 deg
		var bend_cap := lerpf(3.5, 2.8, clampf((upcoming_bend_rad - 0.5236) / 1.05, 0.0, 1.0))
		target_speed = minf(target_speed, bend_cap)
	# Slow respectful cap on final off-road leg from arterial road to summoned Commander
	if _ai_path_idx >= _ai_final_leg_start_idx:
		target_speed = minf(target_speed, ORDERLY_OFFROAD_SPEED_MPS)

	# CRITICAL: FULL BRAKE STOP (0.0 m/s) when center obstacle < 4.2m (NO floor clamp!)
	if _ai_emergency_stop:
		target_speed = 0.0

	_is_braking_visual = false
	_is_reversing = false

	if _ai_emergency_stop or target_speed <= 0.10:
		engine_force = 0.0
		brake = MAX_BRAKE_FORCE
		_is_braking_visual = true
		_gear_label = "B"
	elif fwd_speed < -0.5:
		engine_force = 0.0
		brake = MAX_BRAKE_FORCE
		_is_braking_visual = true
		_gear_label = "B"
	elif fwd_speed > target_speed + 0.55:
		engine_force = 0.0
		brake = clampf((fwd_speed - target_speed) * 32.0, 22.0, MAX_BRAKE_FORCE)
		_is_braking_visual = true
		_gear_label = "B"
	else:
		brake = 0.0
		var throttle_cmd := clampf((target_speed - fwd_speed) * 0.48 + 0.30, 0.16, 1.0)
		var spd_ratio := clampf(fwd_speed / ORDERLY_CRUISE_SPEED_MPS, 0.0, 1.0)
		engine_force = throttle_cmd * MAX_ENGINE_FORCE * 0.78 * (1.0 - spd_ratio * 0.58)
		_gear_label = "D"


func _sense_ai_obstacles_and_npcs(fwd_dir: Vector3) -> void:
	_ai_avoid_steer = 0.0
	_ai_obstacle_slow = 1.0
	_ai_front_blocked = false
	_ai_emergency_stop = false
	_ai_blocked_by_dynamic = false

	var min_c := 10.5
	var min_l := 9.2
	var min_r := 9.2
	var hit_dynamic_center := false

	var world := get_world_3d()
	if world != null and _ai_ray_query != null:
		var space := world.direct_space_state
		if space != null:
			var fwd_flat := Vector3(fwd_dir.x, 0.0, fwd_dir.z)
			if fwd_flat.length_squared() > 0.001:
				fwd_flat = fwd_flat.normalized()
			else:
				fwd_flat = Vector3.BACK
			# 5 rays x 2 height tiers (y=0.45m benches/planters/bollards & y=0.95m walls/trees/trucks)
			for hi in range(AI_RAY_HEIGHTS.size()):
				var origin := to_global(Vector3(0.0, AI_RAY_HEIGHTS[hi], 2.08))
				for ri in range(AI_RAY_ANGLES.size()):
					var ang := AI_RAY_ANGLES[ri]
					var rlen := AI_RAY_LENGTHS[ri]
					var rdir := fwd_flat if ang == 0.0 else fwd_flat.rotated(Vector3.UP, ang)
					_ai_ray_query.from = origin
					_ai_ray_query.to = origin + rdir * rlen
					var hit := space.intersect_ray(_ai_ray_query)
					if hit.is_empty():
						continue
					# Ignore flat upward-facing ground/curb/ramp slopes (normal.y > 0.62) so beveled curbs NEVER trigger brake!
					var hnorm: Vector3 = hit.get("normal", Vector3.ZERO) as Vector3
					if hnorm.y > 0.62:
						continue
					var d := origin.distance_to(hit["position"] as Vector3)
					if ri == 2: # Center 0 deg
						if d < min_c:
							min_c = d
							var col_obj: Object = hit.get("collider")
							hit_dynamic_center = (col_obj is RigidBody3D or col_obj is CharacterBody3D)
					elif ri > 2: # +14, +32 deg -> Jeep LEFT (+X)
						min_l = minf(min_l, d)
						if ri == 3 and d < 3.6:
							min_c = minf(min_c, d + 0.35)
					else: # -14, -32 deg -> Jeep RIGHT (-X)
						min_r = minf(min_r, d)
						if ri == 1 and d < 3.6:
							min_c = minf(min_c, d + 0.35)

			_ai_clearer_side = 1.0 if min_l >= min_r else -1.0
			if min_c < AI_CENTER_STOP_DIST:
				_ai_front_blocked = true
				_ai_emergency_stop = true
				_ai_obstacle_slow = 0.0
				_ai_blocked_by_dynamic = hit_dynamic_center
				if hit_dynamic_center and _ai_npc_horn_cd <= 0.0:
					_ai_npc_horn_cd = AI_NPC_HORN_COOLDOWN
					_beep_orderly_horn()
			elif min_c < 7.8:
				_ai_front_blocked = (min_c < 5.4)
				_ai_obstacle_slow = minf(_ai_obstacle_slow, clampf((min_c - AI_CENTER_STOP_DIST) / 4.2, 0.18, 1.0))

			if min_l < 6.8 or min_r < 6.8:
				var steer_bias := (min_l - min_r) / 8.5
				_ai_avoid_steer = clampf(steer_bias * 0.44, -0.34, 0.34)
			elif min_c < 6.4:
				_ai_avoid_steer = _ai_clearer_side * 0.30

	# Beep light polite horn & yield/stop if any island NPC is directly ahead in bumper cone!
	var tree := get_tree()
	if tree == null:
		return
	var npcs := tree.get_nodes_in_group("island_npcs")
	var fwd_xz := Vector2(fwd_dir.x, fwd_dir.z)
	if fwd_xz.length_squared() < 0.001:
		return
	fwd_xz = fwd_xz.normalized()
	var npc_ahead := false
	var npc_very_close := false
	var npc_immediate := false
	for i in range(npcs.size()):
		var n := npcs[i]
		if n == null or not is_instance_valid(n) or not (n is Node3D):
			continue
		var n3 := n as Node3D
		if n3.has_method("is_physically_outdoors"):
			if not bool(n3.call("is_physically_outdoors")):
				continue
		elif not n3.visible:
			continue
		var dx := n3.global_position.x - global_position.x
		var dz := n3.global_position.z - global_position.z
		var d2 := dx * dx + dz * dz
		if d2 > AI_NPC_HORN_DIST * AI_NPC_HORN_DIST or d2 < 0.25:
			continue
		var d := sqrt(d2)
		var dot_f := (dx * fwd_xz.x + dz * fwd_xz.y) / d
		if dot_f > 0.72:
			npc_ahead = true
			if d < 3.8 and dot_f > 0.84:
				npc_immediate = true
				break
			elif d < 6.2:
				npc_very_close = true

	if npc_immediate:
		_ai_emergency_stop = true
		_ai_obstacle_slow = 0.0
		_ai_blocked_by_dynamic = true
	elif npc_very_close:
		_ai_obstacle_slow = minf(_ai_obstacle_slow, 0.36)
	if npc_ahead and _ai_npc_horn_cd <= 0.0:
		_ai_npc_horn_cd = AI_NPC_HORN_COOLDOWN
		_beep_orderly_horn()


func _beep_orderly_horn() -> void:
	_horn_ring_timer = 0.0
	if _horn_ring_mesh != null:
		_horn_ring_mesh.visible = true
		_horn_ring_mesh.scale = Vector3(1.4, 1.0, 1.4)
	if _horn_ring_mat != null:
		_horn_ring_mat.set_shader_parameter("alpha_scale", 1.0)
	horn_honked.emit(global_position, HORN_RADIUS)
	var tree := get_tree()
	if tree != null:
		tree.call_group("island_npcs", "on_commander_horn", global_position, HORN_RADIUS)


func _finish_orderly_leg() -> void:
	engine_force = 0.0
	brake = 85.0
	steering = 0.0
	_steer_current = 0.0
	_is_braking_visual = false
	_is_reversing = false
	_gear_label = "P"
	_ai_path = PackedVector3Array()
	_ai_path_idx = 0
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_parked_still_timer = 0.0

	if _drive_mode == DriveMode.ORDERLY_SUMMON:
		_set_drive_mode(DriveMode.ORDERLY_WAITING)
		orderly_arrived_for_pickup.emit()
		orderly_announcement.emit("[CÔNG VỤ] Xe công vụ đã tới nơi! [E] Tự Lái Xe · [G] Ngồi Ghế Phụ (Công Vụ Chở Đi)")
	elif _drive_mode == DriveMode.CHAUFFEUR_DRIVING:
		var arrived_name := _ai_dest_name if not _ai_dest_name.is_empty() else "điểm đến"
		if GameState.gps_active and _ai_dest_pos.distance_to(GameState.gps_target) < 18.0:
			GameState.clear_gps_pin()
		_set_drive_mode(DriveMode.CHAUFFEUR_IDLE)
		chauffeur_arrived.emit(arrived_name)
		orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Đã tới %s rồi thưa Thủ Trưởng! Mời Thủ Trưởng chọn điểm tiếp theo hoặc xuống xe.'" % arrived_name)


func _find_nearest_road_node(pos: Vector3) -> int:
	var best_idx := 0
	var best_d2 := INF
	for i in range(ROAD_GRAPH_NODES.size()):
		var np := ROAD_GRAPH_NODES[i]
		var d2 := Vector2(np.x - pos.x, np.z - pos.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best_idx = i
	return best_idx


func _find_nearest_safe_road_node(pos: Vector3) -> int:
	var ref_pos := pos if pos.is_finite() else SPAWN_POS
	var best_idx := 0
	var best_d2 := INF
	for i in range(ROAD_GRAPH_NODES.size()):
		if i == 4:
			continue # Skip Kamaz causeway lane mid-point for parking/recovery
		var np := ROAD_GRAPH_NODES[i]
		var d2 := Vector2(np.x - ref_pos.x, np.z - ref_pos.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best_idx = i
	return best_idx


func _recover_to_nearest_safe_road(reason: String) -> void:
	var ref_pos := global_position if global_position.is_finite() else SPAWN_POS
	var safe_idx := _find_nearest_safe_road_node(ref_pos)
	var safe_node := ROAD_GRAPH_NODES[safe_idx]
	var safe_yaw := SPAWN_YAW
	if global_transform.basis.is_finite():
		var fwd := global_transform.basis.z
		if fwd.x * fwd.x + fwd.z * fwd.z > 0.01:
			safe_yaw = atan2(fwd.x, fwd.z)
	else:
		for edge in ROAD_GRAPH_EDGES:
			var a := int(edge[0])
			var b := int(edge[1])
			var nbr := -1
			if a == safe_idx:
				nbr = b
			elif b == safe_idx:
				nbr = a
			if nbr >= 0:
				var nb := ROAD_GRAPH_NODES[nbr]
				safe_yaw = atan2(nb.x - safe_node.x, nb.z - safe_node.z)
				break

	var in_interior := _interior_frozen or (InteriorManager != null and InteriorManager.is_inside_interior)
	freeze = false
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 75.0
	steering = 0.0
	_steer_current = 0.0
	_summon_target_player = null
	_ai_path = PackedVector3Array()
	_ai_path_idx = 0
	_ai_dest_idx = -1
	_ai_dest_name = ""
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_beach_stuck_timer = 0.0
	_inverted_stuck_timer = 0.0
	_parked_still_timer = 0.0
	if _is_controlled:
		_set_drive_mode(DriveMode.CHAUFFEUR_IDLE if is_chauffeur_mode() else DriveMode.PLAYER_DRIVE)
	else:
		_set_drive_mode(DriveMode.PARKED)

	var safe_y := _sample_safe_ground_y(safe_node.x, safe_node.z, safe_node.y)
	global_transform = Transform3D(
		Basis.from_euler(Vector3(0.0, safe_yaw, 0.0)),
		Vector3(safe_node.x, safe_y, safe_node.z)
	)
	_prev_parked_y = global_position.y
	visible = not in_interior
	if in_interior:
		freeze = true
	_cam_rig_yaw = safe_yaw
	_cam_orbit_yaw = 0.0
	if _camera_rig != null:
		_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	jeep_recovered.emit(reason)


func _plan_route_to(target_world_pos: Vector3, preserve_progress: bool = false) -> void:
	var end_idx := _find_nearest_road_node(target_world_pos)
	# When Commander shifts slightly during summon, update only the final leg without resetting _ai_path_idx!
	if preserve_progress and end_idx == _ai_end_graph_node and _ai_path.size() >= 2 and _ai_path_idx < _ai_path.size():
		var trimmed := PackedVector3Array()
		var keep_end := mini(_ai_final_leg_start_idx, _ai_path.size())
		for i in range(keep_end):
			trimmed.append(_ai_path[i])
		var anchor_pt := ROAD_GRAPH_NODES[end_idx] if trimmed.is_empty() else trimmed[trimmed.size() - 1]
		_append_final_connector(trimmed, anchor_pt, target_world_pos)
		_ai_path = trimmed
		_ai_path_idx = clampi(_ai_path_idx, 0, maxi(0, _ai_path.size() - 1))
		return

	_ai_end_graph_node = end_idx
	var built := _build_road_graph_dijkstra_path(global_position, target_world_pos)
	_ai_path = built["path"] as PackedVector3Array
	_ai_final_leg_start_idx = int(built["final_leg_idx"])
	_ai_path_idx = 0


func _append_subdivided_segment(out: PackedVector3Array, p_from: Vector3, p_to: Vector3, step_m: float = 8.0) -> void:
	var horiz_d := Vector2(p_to.x - p_from.x, p_to.z - p_from.z).length()
	if horiz_d < 1.0:
		return
	var segs := maxi(1, int(ceil(horiz_d / step_m)))
	for s in range(1, segs + 1):
		var u := float(s) / float(segs)
		out.append(p_from.lerp(p_to, u))


func _append_final_connector(out: PackedVector3Array, road_end_pos: Vector3, target_pos: Vector3) -> void:
	var dist_end := Vector2(target_pos.x - road_end_pos.x, target_pos.z - road_end_pos.z).length()
	if dist_end <= 1.2:
		return
	if dist_end <= 16.0:
		_append_subdivided_segment(out, road_end_pos, target_pos, 6.0)
		return
	# Off-road > 16m from arterial graph: query NavMesh ONLY for the final off-road leg!
	var world := get_world_3d()
	if world != null:
		var nav_map := world.navigation_map
		if nav_map.is_valid():
			var s_snap := NavigationServer3D.map_get_closest_point(nav_map, road_end_pos)
			var g_snap := NavigationServer3D.map_get_closest_point(nav_map, target_pos)
			if s_snap.distance_squared_to(road_end_pos) < 400.0 and g_snap.distance_squared_to(target_pos) < 400.0:
				var nav_pts := NavigationServer3D.map_get_path(nav_map, s_snap, g_snap, true)
				if nav_pts.size() >= 2:
					var last_pt := road_end_pos
					for i in range(1, nav_pts.size()):
						var pt := nav_pts[i]
						if Vector2(pt.x - last_pt.x, pt.z - last_pt.z).length_squared() >= 6.25 or i == nav_pts.size() - 1:
							out.append(pt)
							last_pt = pt
					return
	_append_subdivided_segment(out, road_end_pos, target_pos, 6.5)


func _build_road_graph_dijkstra_path(start_pos: Vector3, end_pos: Vector3) -> Dictionary:
	var n := ROAD_GRAPH_NODES.size()
	var start_idx := _find_nearest_road_node(start_pos)
	var end_idx := _find_nearest_road_node(end_pos)

	var result := PackedVector3Array()
	var horiz_direct := Vector2(end_pos.x - start_pos.x, end_pos.z - start_pos.z).length()
	if start_idx == end_idx and horiz_direct <= 16.0:
		_append_subdivided_segment(result, start_pos, end_pos, 6.0)
		if result.is_empty():
			result.append(end_pos)
		return {"path": result, "final_leg_idx": 0}

	# Euclidean Dijkstra across verified asphalt & causeway centerline road graph!
	var dist_arr: PackedFloat32Array = PackedFloat32Array()
	dist_arr.resize(n)
	var visited: Array[bool] = []
	visited.resize(n)
	var parent_idx: Array[int] = []
	parent_idx.resize(n)
	for i in range(n):
		dist_arr[i] = INF
		visited[i] = false
		parent_idx[i] = -1
	dist_arr[start_idx] = 0.0
	parent_idx[start_idx] = start_idx

	for _step in range(n):
		var cur := -1
		var best_d := INF
		for i in range(n):
			if not visited[i] and dist_arr[i] < best_d:
				best_d = dist_arr[i]
				cur = i
		if cur == -1 or cur == end_idx:
			break
		visited[cur] = true
		var cur_p := ROAD_GRAPH_NODES[cur]
		for edge in ROAD_GRAPH_EDGES:
			var a: int = int(edge[0])
			var b: int = int(edge[1])
			var nxt := -1
			if a == cur:
				nxt = b
			elif b == cur:
				nxt = a
			if nxt < 0 or visited[nxt]:
				continue
			var nxt_p := ROAD_GRAPH_NODES[nxt]
			var w := Vector2(nxt_p.x - cur_p.x, nxt_p.z - cur_p.z).length()
			var cand := best_d + w
			if cand < dist_arr[nxt]:
				dist_arr[nxt] = cand
				parent_idx[nxt] = cur

	var chain: Array[Vector3] = []
	if parent_idx[end_idx] != -1:
		var walk := end_idx
		while walk != start_idx and walk >= 0:
			chain.append(ROAD_GRAPH_NODES[walk])
			walk = parent_idx[walk]
		chain.append(ROAD_GRAPH_NODES[start_idx])
		chain.reverse()
	else:
		chain.append(ROAD_GRAPH_NODES[start_idx])
		chain.append(ROAD_GRAPH_NODES[end_idx])

	# Prevent backtracking if Jeep is already forward along the first centerline segment!
	if chain.size() >= 2:
		var seg := Vector2(chain[1].x - chain[0].x, chain[1].z - chain[0].z)
		var rel := Vector2(start_pos.x - chain[0].x, start_pos.z - chain[0].z)
		var seg_len_sq := seg.length_squared()
		if seg_len_sq > 1.0:
			var proj_t := rel.dot(seg) / seg_len_sq
			var perp := (rel - seg * clampf(proj_t, 0.0, 1.0)).length()
			if proj_t > 0.05 and proj_t < 1.0 and perp < 12.0:
				chain.remove_at(0)

	# Subdivide every centerline road segment every 8m so Pure-Pursuit stays locked on asphalt!
	var prev_pt := start_pos
	for node_pt in chain:
		_append_subdivided_segment(result, prev_pt, node_pt, 8.0)
		prev_pt = node_pt

	var final_leg_idx := result.size()
	_append_final_connector(result, prev_pt, end_pos)
	if result.is_empty():
		result.append(end_pos)
	return {"path": result, "final_leg_idx": final_leg_idx}


func _set_drive_mode(new_mode: int) -> void:
	if _drive_mode == new_mode:
		_sync_occupant_rigs()
		return
	_drive_mode = new_mode
	_sync_occupant_rigs()
	drive_mode_changed.emit(_drive_mode)


func _sync_occupant_rigs() -> void:
	var show_orderly := (
		_drive_mode == DriveMode.ORDERLY_SUMMON
		or _drive_mode == DriveMode.ORDERLY_WAITING
		or _drive_mode == DriveMode.CHAUFFEUR_IDLE
		or _drive_mode == DriveMode.CHAUFFEUR_DRIVING
	)
	if _orderly_driver != null:
		_orderly_driver.visible = show_orderly

	if _seated_commander != null:
		if _drive_mode == DriveMode.PLAYER_DRIVE:
			_seated_commander.position = DRIVER_SEAT_POS
			_seated_commander.visible = not _is_cabin_cam
		elif is_chauffeur_mode():
			_seated_commander.position = PASSENGER_SEAT_POS
			_seated_commander.visible = not _is_cabin_cam
		else:
			_seated_commander.visible = false

	if _cabin_camera != null:
		_cabin_camera.position = PASSENGER_CABIN_CAM_POS if is_chauffeur_mode() else DRIVER_CABIN_CAM_POS


func _update_vehicle_flag_wind() -> void:
	if _flag_mat == null:
		return
	var wind_dir_xz: Vector2 = GameState.wind_dir_xz if GameState != null else Vector2(-0.70710678, 0.70710678)
	var wind_mps: float = (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) if GameState != null else 0.0
	var jeep_vel_xz: Vector2 = Vector2.ZERO if freeze else Vector2(linear_velocity.x, linear_velocity.z)
	var apparent_w: Vector2 = wind_dir_xz * wind_mps - jeep_vel_xz
	var app_spd_mps: float = apparent_w.length()
	var app_dir: Vector2 = (apparent_w / app_spd_mps) if app_spd_mps > 0.05 else wind_dir_xz
	if app_dir.length_squared() <= 1e-6:
		app_dir = Vector2(-0.70710678, 0.70710678)
	else:
		app_dir = app_dir.normalized()
	var app_str: float = GameState.wind_kmh_to_strength(app_spd_mps * 3.6) if GameState != null else 0.45
	var flag_ph: float = OceanPhysics.flag_phase if OceanPhysics != null else 0.0
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_DIR, app_dir)
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_STR, app_str)
	_flag_mat.set_shader_parameter(PARAM_FLAG_PHASE, flag_ph)


func _process(delta: float) -> void:
	if _horn_cooldown_left > 0.0:
		_horn_cooldown_left = maxf(_horn_cooldown_left - delta, 0.0)
	var in_interior := _interior_frozen or (InteriorManager != null and InteriorManager.is_inside_interior)
	var in_cinematic := _intro_frozen or (GameState != null and GameState.cinematic_playing)
	if not visible or in_interior or in_cinematic:
		return
	_update_vehicle_flag_wind()
	if not _is_controlled and freeze and _horn_ring_timer < 0.0:
		_idle_proc_accum += delta
		if _idle_proc_accum < 0.35:
			return
		_anim_t += _idle_proc_accum
		_idle_proc_accum = 0.0
		_update_lights_state(false)
		return
	_idle_proc_accum = 0.0
	_anim_t += delta

	# Animate rotating steering wheel around its column axis & seated occupant hands/head!
	var steer_norm := clampf(_steer_current / MAX_STEER_RAD, -1.0, 1.0)
	if _steering_wheel != null:
		var wheel_turn := steer_norm * 2.8
		_steering_wheel.basis = _steering_base_basis * Basis(Vector3.UP, wheel_turn)

	if _orderly_driver != null and _orderly_driver.visible and not _orderly_rig.is_empty():
		HumanoidRigHelper.apply_pose(
			_orderly_rig,
			"steer_wheel",
			_anim_t,
			1.0,
			clampf(delta * 10.0, 0.0, 1.0),
			0.0,
			0.0,
			0.0,
			steer_norm * 0.55
		)

	if _seated_commander != null and _seated_commander.visible and not _seated_commander_rig.is_empty():
		if is_chauffeur_mode():
			HumanoidRigHelper.apply_pose(
				_seated_commander_rig,
				"sit_chair",
				_anim_t,
				1.0,
				clampf(delta * 10.0, 0.0, 1.0),
				0.0,
				sin(_anim_t * 0.45) * 0.35,
				0.0,
				0.0,
				0.48
			)
		else:
			HumanoidRigHelper.apply_pose(
				_seated_commander_rig,
				"steer_wheel",
				_anim_t,
				1.0,
				clampf(delta * 10.0, 0.0, 1.0),
				0.0,
				0.0,
				0.0,
				steer_norm * 0.55
			)

	# Keep cloth pivot neutral so apparent-wind GPU cloth shader aligns cleanly to v_wind - v_jeep
	if _flag_cloth != null and absf(_flag_cloth.rotation.y) > 1e-4:
		_flag_cloth.rotation.y = 0.0

	# Update auto/manual headlights, brake lights & Orderly hazard/turn indicator glow
	_update_lights_state(false)

	# Animate expanding horn pulse ring
	if _horn_ring_timer >= 0.0 and _horn_ring_mesh != null:
		_horn_ring_timer += delta
		var u := _horn_ring_timer / HORN_RING_DURATION
		if u >= 1.0:
			_horn_ring_timer = -1.0
			_horn_ring_mesh.visible = false
		else:
			var rad := lerpf(1.4, HORN_RADIUS, u)
			_horn_ring_mesh.scale = Vector3(rad, 1.0 + u * 0.4, rad)
			if _horn_ring_mat != null:
				_horn_ring_mat.set_shader_parameter("alpha_scale", (1.0 - u) * (1.0 - u))

	# Update follow & cabin cameras smoothly when player is driving OR riding as Chauffeur passenger
	if _is_controlled:
		_update_cameras(delta)


func _update_lights_state(force_update: bool) -> void:
	var want_lights := false
	if _lights_override == 1:
		want_lights = true
	elif _lights_override == 0:
		want_lights = false
	else:
		if _game_state != null:
			var nf: float = float(_game_state.get("night_factor"))
			var sf: float = float(_game_state.get("storm_factor"))
			want_lights = (nf > 0.35 or sf > 0.45)
		else:
			want_lights = false

	if want_lights != _lights_active or force_update:
		_lights_active = want_lights
		if _headlight_beams != null:
			_headlight_beams.visible = _lights_active
		if _headlight_lens_mat != null:
			_headlight_lens_mat.emission_energy_multiplier = 4.2 if _lights_active else 0.18

	if _brakelight_mat != null:
		if _is_braking_visual:
			_brakelight_mat.emission_energy_multiplier = 4.5
		elif _lights_active:
			_brakelight_mat.emission_energy_multiplier = 1.05
		else:
			_brakelight_mat.emission_energy_multiplier = 0.20

	if _hazard_mat != null:
		var blink_active := (
			_drive_mode == DriveMode.ORDERLY_SUMMON
			or _drive_mode == DriveMode.ORDERLY_WAITING
			or _recovery_timer > 0.0
			or (_drive_mode == DriveMode.CHAUFFEUR_DRIVING and absf(_steer_current) > 0.16)
		)
		if blink_active and sin(_anim_t * 9.0) > 0.0:
			_hazard_mat.emission_energy_multiplier = 3.6
		else:
			_hazard_mat.emission_energy_multiplier = 0.14


func _update_cameras(delta: float) -> void:
	var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
	if not GameState.is_gameplay_input_blocked():
		var kb_cam := float(Input.is_key_pressed(KEY_R)) - float(Input.is_key_pressed(KEY_Q))
		if absf(kb_cam) > 0.01:
			_cam_idle_timer = 0.0
			is_user_looking = true
			if _is_cabin_cam:
				_cabin_look_yaw = clampf(_cabin_look_yaw - kb_cam * 1.9 * delta, -1.25, 1.25)
			else:
				_cam_orbit_yaw = wrapf(_cam_orbit_yaw - kb_cam * 2.1 * delta, -PI, PI)
	if _is_cabin_cam:
		_cam_idle_timer = 0.0
		var base_cam := PASSENGER_CABIN_CAM_POS if is_chauffeur_mode() else DRIVER_CABIN_CAM_POS
		_cabin_camera.position = base_cam + Vector3(0.0, _cam_bump_y, 0.0)
		_cabin_camera.rotation = Vector3(_cabin_look_pitch, PI + _cabin_look_yaw, 0.0)
	else:
		# Smooth auto-follow behind Jeep after 1.35s idle when moving or steering (lerp_angle, never fights user touch!)
		if is_user_looking:
			_cam_idle_timer = 0.0
		else:
			_cam_idle_timer += delta
		var speed_mps := Vector2(linear_velocity.x, linear_velocity.z).length()
		var moving_or_steering := (absf(speed_mps) > 0.4) or (absf(_steer_current) > 0.04) or (absf(_touch_steer) > 0.04)
		if not is_chauffeur_mode() and not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
			_cam_orbit_yaw = lerp_angle(_cam_orbit_yaw, 0.0, clampf(delta * 3.4, 0.0, 1.0))
			_cam_orbit_pitch = lerpf(_cam_orbit_pitch, -0.22, clampf(delta * 2.4, 0.0, 1.0))

		var target_pos := global_position + Vector3(0.0, 1.55 + _cam_bump_y * 0.75, 0.0)
		_camera_rig.global_position = _camera_rig.global_position.lerp(target_pos, clampf(delta * 11.0, 0.0, 1.0))

		var fwd := global_transform.basis.z
		var desired_yaw := atan2(fwd.x, fwd.z)
		_cam_rig_yaw = lerp_angle(_cam_rig_yaw, desired_yaw, clampf(delta * 5.2, 0.0, 1.0))
		# CameraRig faces -Z by default; add PI so SpringArm extends behind +Z vehicle tail!
		_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI + _cam_orbit_yaw, 0.0)


func _reset_to_spawn() -> void:
	freeze = false
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 65.0
	steering = 0.0
	_steer_current = 0.0
	_summon_target_player = null
	_ai_path = PackedVector3Array()
	_ai_path_idx = 0
	_ai_dest_idx = -1
	_ai_dest_name = ""
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_beach_stuck_timer = 0.0
	_inverted_stuck_timer = 0.0
	_parked_still_timer = 0.0
	if _is_controlled:
		_set_drive_mode(DriveMode.CHAUFFEUR_IDLE if is_chauffeur_mode() else DriveMode.PLAYER_DRIVE)
	else:
		_set_drive_mode(DriveMode.PARKED)
	global_position = RESET_POS
	global_rotation = Vector3(0.0, SPAWN_YAW, 0.0)
	_prev_parked_y = global_position.y
	_cam_rig_yaw = SPAWN_YAW
	_cam_orbit_yaw = 0.0
	_camera_rig.global_position = RESET_POS + Vector3(0.0, 1.55, 0.0)


func _honk_horn() -> void:
	if _horn_cooldown_left > 0.0:
		return
	_horn_cooldown_left = HORN_COOLDOWN
	_horn_ring_timer = 0.0
	if _horn_ring_mesh != null:
		_horn_ring_mesh.visible = true
		_horn_ring_mesh.scale = Vector3(1.4, 1.0, 1.4)
	if _horn_ring_mat != null:
		_horn_ring_mat.set_shader_parameter("alpha_scale", 1.0)

	horn_honked.emit(global_position, HORN_RADIUS)
	get_tree().call_group("island_npcs", "on_commander_horn", global_position, HORN_RADIUS)


func _apply_active_camera() -> void:
	if not _is_controlled:
		_follow_camera.current = false
		_cabin_camera.current = false
		_sync_occupant_rigs()
		return

	_follow_camera.current = not _is_cabin_cam
	_cabin_camera.current = _is_cabin_cam
	_sync_occupant_rigs()


func get_safe_fast_travel_pos() -> Vector3:
	return _find_safe_disembark_position(false)


func _find_safe_disembark_position(prefer_passenger_side: bool = false) -> Vector3:
	if not global_position.is_finite():
		return SPAWN_POS + Vector3(0.0, 0.25, 2.2)
	# Candidate offsets in local +Z-forward Jeep space: sides, rear, front & extended diagonal fallbacks
	var candidates: Array[Vector3]
	if prefer_passenger_side:
		candidates = [
			Vector3(-2.15, 0.35,  0.15),
			Vector3( 2.15, 0.35,  0.15),
			Vector3( 0.0,  0.35, -3.20),
			Vector3( 0.0,  0.35,  3.20),
			Vector3(-2.25, 0.35, -2.50),
			Vector3( 2.25, 0.35, -2.50),
			Vector3(-2.25, 0.35,  2.50),
			Vector3( 2.25, 0.35,  2.50),
		]
	else:
		candidates = [
			Vector3( 2.15, 0.35,  0.15),
			Vector3(-2.15, 0.35,  0.15),
			Vector3( 0.0,  0.35, -3.20),
			Vector3( 0.0,  0.35,  3.20),
			Vector3( 2.25, 0.35, -2.50),
			Vector3(-2.25, 0.35, -2.50),
			Vector3( 2.25, 0.35,  2.50),
			Vector3(-2.25, 0.35,  2.50),
		]
	var space_state: PhysicsDirectSpaceState3D = null
	var world := get_world_3d()
	if world != null:
		space_state = world.direct_space_state

	var jeep_mid := global_position + Vector3(0.0, 1.15, 0.0)
	var ray_q := _disembark_ray_query
	if space_state != null and ray_q == null:
		ray_q = PhysicsRayQueryParameters3D.new()
		ray_q.collision_mask = 1
		if _ai_ray_exclude.is_empty():
			_ai_ray_exclude = [get_rid()]
		ray_q.exclude = _ai_ray_exclude
		_disembark_ray_query = ray_q

	# Run wall, ground, dry-land (y >= 1.5) & headroom raycasts on ALL perimeter candidates
	for local_off in candidates:
		var world_pt := to_global(local_off)
		if space_state != null:
			ray_q.from = jeep_mid
			ray_q.to = Vector3(world_pt.x, jeep_mid.y, world_pt.z)
			if not space_state.intersect_ray(ray_q).is_empty():
				continue
			ray_q.from = Vector3(world_pt.x, global_position.y + 1.80, world_pt.z)
			ray_q.to = Vector3(world_pt.x, global_position.y - 3.0, world_pt.z)
			var hit := space_state.intersect_ray(ray_q)
			if not hit.is_empty():
				var hit_pos: Vector3 = hit["position"]
				var hit_norm: Vector3 = hit.get("normal", Vector3.UP)
				if hit_pos.is_finite() and hit_pos.y >= 1.5 and hit_norm.y > 0.65 and absf(hit_pos.y - global_position.y) <= 1.35:
					ray_q.from = hit_pos + Vector3(0.0, 0.25, 0.0)
					ray_q.to = hit_pos + Vector3(0.0, 1.95, 0.0)
					if space_state.intersect_ray(ray_q).is_empty():
						return Vector3(hit_pos.x, hit_pos.y + 0.18, hit_pos.z)
		else:
			var ground_y: float = 2.40
			if _ocean_physics != null and _ocean_physics.has_method("sample_truong_sa_terrain_y"):
				ground_y = float(_ocean_physics.call("sample_truong_sa_terrain_y", world_pt.x, world_pt.z))
			if ground_y >= 1.5:
				return Vector3(world_pt.x, maxf(ground_y, global_position.y) + 0.15, world_pt.z)

	# Secondary fallback: flat front/rear clear-wall raycasts with strict dry-land (y >= 1.5) & headroom checks
	var fwd_flat := Vector3(global_transform.basis.z.x, 0.0, global_transform.basis.z.z)
	if fwd_flat.length_squared() > 0.001:
		fwd_flat = fwd_flat.normalized()
	else:
		fwd_flat = Vector3.BACK
	if space_state != null:
		for signed_dist: float in [2.8, -3.4]:
			var probe_pt := global_position + fwd_flat * signed_dist
			ray_q.from = jeep_mid
			ray_q.to = Vector3(probe_pt.x, jeep_mid.y, probe_pt.z)
			if not space_state.intersect_ray(ray_q).is_empty():
				continue
			ray_q.from = Vector3(probe_pt.x, global_position.y + 2.2, probe_pt.z)
			ray_q.to = Vector3(probe_pt.x, global_position.y - 3.2, probe_pt.z)
			var f_hit := space_state.intersect_ray(ray_q)
			if not f_hit.is_empty():
				var f_pos: Vector3 = f_hit["position"]
				var f_norm: Vector3 = f_hit.get("normal", Vector3.UP)
				if f_pos.is_finite() and f_pos.y >= 1.5 and f_norm.y > 0.65:
					ray_q.from = f_pos + Vector3(0.0, 0.25, 0.0)
					ray_q.to = f_pos + Vector3(0.0, 1.95, 0.0)
					if space_state.intersect_ray(ray_q).is_empty():
						return Vector3(f_pos.x, f_pos.y + 0.18, f_pos.z)

		# Roof/hood fallback ONLY when vehicle is upright on dry land (y >= 1.5) AND roof headroom is clear!
		if global_position.y >= 1.5 and global_transform.basis.y.y > 0.65:
			var roof_pt := global_position + Vector3(0.0, 1.95, 0.0)
			if roof_pt.is_finite():
				ray_q.from = roof_pt + Vector3(0.0, 0.15, 0.0)
				ray_q.to = roof_pt + Vector3(0.0, 1.85, 0.0)
				if space_state.intersect_ray(ray_q).is_empty():
					return roof_pt

	# Final guaranteed dry-land fallback: nearest paved road graph node (never drops into water or walls!)
	var safe_idx := _find_nearest_road_node(global_position)
	var safe_node := ROAD_GRAPH_NODES[safe_idx]
	if space_state != null:
		ray_q.from = Vector3(safe_node.x, safe_node.y + 3.0, safe_node.z)
		ray_q.to = Vector3(safe_node.x, -1.0, safe_node.z)
		var r_hit := space_state.intersect_ray(ray_q)
		if not r_hit.is_empty():
			var r_pos: Vector3 = r_hit["position"]
			var r_norm: Vector3 = r_hit.get("normal", Vector3.UP)
			if r_pos.is_finite() and r_pos.y >= 1.5 and r_norm.y > 0.65:
				return Vector3(r_pos.x, r_pos.y + 0.18, r_pos.z)
	return Vector3(safe_node.x, maxf(safe_node.y, 1.65) + 0.18, safe_node.z)


# ==============================================================================
# ORDERLY CALL & CHAUFFEUR MODE PUBLIC API
# ==============================================================================

func _resolve_orderly_land_pos(raw_pos: Vector3, check_live_height: bool, snap_navmesh: bool = true, exempt_mainland_port: bool = false) -> Vector3:
	if not raw_pos.is_finite():
		return Vector3.INF
	if _ocean_physics == null or not _ocean_physics.has_method("get_normalized_island_t"):
		return raw_pos
	var island_t := float(_ocean_physics.call("get_normalized_island_t", raw_pos.x, raw_pos.z))
	if island_t > 2.75:
		return Vector3.INF
	if check_live_height and raw_pos.y < 2.0:
		return Vector3.INF
	if island_t <= 1.15 or exempt_mainland_port:
		return raw_pos

	# Player or target is on Military Piers 1/2/3, Zone B Dockyard, HQ-179 Flagship Pier, Mainland Port or Fishing Quays (island_t in (1.15, 2.60])!
	if check_live_height and raw_pos.y < 2.2:
		return Vector3.INF

	var entry_pos := MILITARY_PIER_PICKUP_POS # Pier 1 head (18.5, 2.88, -6.0), completely clear of Kamaz lane & Security Gate!
	if raw_pos.x < -8.0 and raw_pos.x >= -125.0:
		entry_pos = Vector3(-24.0, 2.52, -72.0) # West Mainland Port Causeway entrance (clear of Kamaz)
	elif raw_pos.x < -125.0:
		entry_pos = Vector3(-174.0, 2.48, -146.0) # Fishing Lock promenade entrance

	if snap_navmesh:
		var world := get_world_3d()
		if world != null and world.navigation_map.is_valid():
			var snapped := NavigationServer3D.map_get_closest_point(world.navigation_map, entry_pos)
			if snapped.is_finite() and snapped.y >= 2.2 and snapped.distance_squared_to(entry_pos) < 36.0:
				entry_pos = snapped
	return entry_pos


func _resolve_orderly_land_target(raw_pos: Vector3, check_live_height: bool, exempt_mainland_port: bool = false) -> Dictionary:
	var resolved_pos := _resolve_orderly_land_pos(raw_pos, check_live_height, true, exempt_mainland_port)
	if not resolved_pos.is_finite():
		return {"valid": false, "pos": raw_pos, "redirected": false}
	var redirected := false
	if not exempt_mainland_port and _ocean_physics != null and _ocean_physics.has_method("get_normalized_island_t"):
		redirected = float(_ocean_physics.call("get_normalized_island_t", raw_pos.x, raw_pos.z)) > 1.15
	return {"valid": true, "pos": resolved_pos, "redirected": redirected}


func call_orderly_jeep(target_player: Node3D) -> bool:
	if target_player == null or not is_instance_valid(target_player):
		return false
	if _is_controlled:
		return false
	var p := target_player.global_position
	var resolved := _resolve_orderly_land_target(p, true)
	if not bool(resolved["valid"]):
		orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Báo cáo Thủ Trưởng, xe UAZ-469 chỉ di chuyển trên Đảo Trường Sa Lớn và đầu các Cầu Cảng ạ!'")
		return false
	var pickup_pos: Vector3 = resolved["pos"] as Vector3
	var redirected_pier: bool = bool(resolved["redirected"])

	_summon_target_player = target_player
	_ai_dest_pos = pickup_pos
	_ai_dest_name = "Đầu Cầu Cảng Quân Sự" if redirected_pier else "Vị trí Thủ Trưởng"
	_ai_dest_idx = -1
	_stuck_check_pos = global_position
	_summon_progress_anchor = global_position
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_parked_still_timer = 0.0
	_ai_replan_timer = 1.0
	_ai_braking_to_stop = false
	_ai_rear_blocked = false
	freeze = false
	sleeping = false

	# Play brief radio/UI cue
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")

	var dist := Vector2(pickup_pos.x - global_position.x, pickup_pos.z - global_position.z).length()
	if dist <= ORDERLY_SUMMON_STOP_DIST + 0.35:
		_set_drive_mode(DriveMode.ORDERLY_WAITING)
		_update_lights_state(true)
		orderly_arrived_for_pickup.emit()
		if redirected_pier:
			orderly_announcement.emit("[CÔNG VỤ] Xe công vụ đã đỗ chờ sẵn ở đầu Cầu Cảng! [E] Tự Lái Xe · [G] Ngồi Ghế Phụ")
		else:
			orderly_announcement.emit("[CÔNG VỤ] Xe công vụ đã tới nơi! [E] Tự Lái Xe · [G] Ngồi Ghế Phụ (Công Vụ Chở Đi)")
		return true

	_set_drive_mode(DriveMode.ORDERLY_SUMMON)
	_plan_route_to(_ai_dest_pos)
	_update_lights_state(true)
	if redirected_pier:
		orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Rõ thưa Thủ Trưởng! Em đánh xe UAZ-469 ra đỗ chờ ngay đầu Cầu Cảng ạ!'")
	else:
		orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Rõ thưa Thủ Trưởng! Em đánh xe UAZ-469 tới đón Thủ Trưởng ngay!'")
	return true


func cancel_orderly() -> void:
	_summon_target_player = null
	_ai_path = PackedVector3Array()
	_ai_path_idx = 0
	_ai_final_leg_start_idx = 99999
	_ai_end_graph_node = -1
	_ai_dest_idx = -1
	_ai_dest_name = ""
	_ai_replan_timer = 0.0
	_ai_braking_to_stop = false
	_ai_rear_blocked = false
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_parked_still_timer = 0.0
	_inverted_stuck_timer = 0.0
	if not _is_controlled:
		engine_force = 0.0
		brake = 75.0
		steering = 0.0
		_steer_current = 0.0
		if freeze and visible and not _interior_frozen and not _intro_frozen and (InteriorManager == null or not InteriorManager.is_inside_interior) and (GameState == null or not GameState.cinematic_playing):
			_prev_parked_y = global_position.y
			freeze = false
			sleeping = false
		_set_drive_mode(DriveMode.PARKED)
	elif _drive_mode == DriveMode.CHAUFFEUR_DRIVING:
		engine_force = 0.0
		brake = 75.0
		steering = 0.0
		_steer_current = 0.0
		_set_drive_mode(DriveMode.CHAUFFEUR_IDLE)


func enter_chauffeur_mode(player: Node3D) -> void:
	_driver_player = player
	_is_controlled = true
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_cam_orbit_yaw = 0.45
	_cam_orbit_pitch = -0.20
	_cabin_look_yaw = 0.0
	_cabin_look_pitch = -0.04
	_cam_idle_timer = 0.0
	_is_cabin_cam = false
	_action_buttons[1]["label"] = "Cabin (V)"
	_stuck_check_pos = global_position
	_summon_progress_anchor = global_position
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_parked_still_timer = 0.0
	freeze = false
	sleeping = false

	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()

	var fwd := global_transform.basis.z
	_cam_rig_yaw = atan2(fwd.x, fwd.z)
	_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI + _cam_orbit_yaw, 0.0)

	_set_drive_mode(DriveMode.CHAUFFEUR_IDLE)
	_apply_active_camera()

	# If GPS pin is already active on the island or pier, Orderly drives there immediately!
	if GameState.gps_active:
		var gpos := GameState.gps_target
		var resolved_gps := _resolve_orderly_land_target(gpos, false)
		if bool(resolved_gps["valid"]):
			var glabel := GameState.gps_label if not GameState.gps_label.is_empty() else "Điểm GPS đã ghim"
			set_chauffeur_destination(resolved_gps["pos"] as Vector3, glabel, -1)
			return
	orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Mời Thủ Trưởng chọn điểm đến bên dưới hoặc ghim GPS trên bản đồ!'")


func set_chauffeur_destination(world_pos: Vector3, dest_name: String, dest_idx: int = -1) -> bool:
	if not is_chauffeur_mode():
		return false
	var is_explicit_mainland_port := (
		dest_idx >= 0
		and dest_idx < CHAUFFEUR_DESTINATIONS.size()
		and str(CHAUFFEUR_DESTINATIONS[dest_idx].get("id", "")) == "mainland_port"
	)
	var resolved := _resolve_orderly_land_target(world_pos, false, is_explicit_mainland_port)
	if not bool(resolved["valid"]):
		orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Điểm GPS ngoài đảo xa, em không thể lái xe ra biển thưa Thủ Trưởng!'")
		return false
	_ai_dest_pos = resolved["pos"] as Vector3
	_ai_dest_name = dest_name
	_ai_dest_idx = dest_idx
	_stuck_check_pos = global_position
	_summon_progress_anchor = global_position
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_parked_still_timer = 0.0
	_ai_braking_to_stop = false
	_ai_rear_blocked = false
	freeze = false
	sleeping = false
	_plan_route_to(_ai_dest_pos)
	_set_drive_mode(DriveMode.CHAUFFEUR_DRIVING)
	orderly_announcement.emit("[CÔNG VỤ] Công vụ Hùng: 'Rõ thưa Thủ Trưởng! Xuất phát tới %s!'" % dest_name)
	return true


func select_quick_destination(dest_idx: int) -> bool:
	if dest_idx < 0 or dest_idx >= CHAUFFEUR_DESTINATIONS.size():
		return false
	var d: Dictionary = CHAUFFEUR_DESTINATIONS[dest_idx]
	return set_chauffeur_destination(d["pos"] as Vector3, str(d["name"]), dest_idx)


func select_quick_destination_by_id(dest_id: String) -> bool:
	for i in range(CHAUFFEUR_DESTINATIONS.size()):
		if str(CHAUFFEUR_DESTINATIONS[i].get("id", "")) == dest_id:
			return select_quick_destination(i)
	return false


func get_quick_destinations() -> Array[Dictionary]:
	return CHAUFFEUR_DESTINATIONS


func get_chauffeur_profile_defs() -> Array:
	var defs: Array = []
	for d in CHAUFFEUR_DESTINATIONS:
		defs.append([str(d.get("short", "")), str(d.get("icon", "gps"))])
	return defs


func is_chauffeur_mode() -> bool:
	return _drive_mode == DriveMode.CHAUFFEUR_IDLE or _drive_mode == DriveMode.CHAUFFEUR_DRIVING


func is_orderly_summoning() -> bool:
	return _drive_mode == DriveMode.ORDERLY_SUMMON


func is_orderly_active() -> bool:
	return _drive_mode != DriveMode.PARKED and _drive_mode != DriveMode.PLAYER_DRIVE


func get_drive_mode() -> int:
	return _drive_mode


func get_active_destination_index() -> int:
	return _ai_dest_idx


func get_orderly_status_text() -> String:
	if _drive_mode == DriveMode.CHAUFFEUR_DRIVING:
		var dist_m := int(round(Vector2(_ai_dest_pos.x - global_position.x, _ai_dest_pos.z - global_position.z).length()))
		return "Công vụ Hùng · %d km/h · -> %s (%dm)" % [int(round(_speed_kmh)), _ai_dest_name, dist_m]
	if _drive_mode == DriveMode.CHAUFFEUR_IDLE:
		return "Ghế Phụ UAZ-469 · Công vụ Hùng chờ lệnh điểm đến"
	if _drive_mode == DriveMode.ORDERLY_SUMMON:
		return "Công vụ Hùng đang đánh xe tới (%d km/h)..." % int(round(_speed_kmh))
	return get_hud_telemetry()


# ==============================================================================
# EXTERNAL INTRO & INTERIOR FREEZE API (matching KamAZ65224 contract)
# ==============================================================================

func set_intro_freeze(frozen: bool) -> void:
	_intro_frozen = frozen
	if frozen:
		engine_force = 0.0
		brake = 75.0
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		_ext_locked_freeze = true
		freeze = true
	elif not _interior_frozen:
		_parked_still_timer = 0.0
		_prev_parked_y = global_position.y
		_ext_locked_freeze = false
		freeze = false
		sleeping = false


func set_interior_freeze(frozen: bool) -> void:
	_interior_frozen = frozen
	if frozen:
		engine_force = 0.0
		brake = 75.0
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		_ext_locked_freeze = true
		freeze = true
	elif not _intro_frozen:
		_parked_still_timer = 0.0
		_prev_parked_y = global_position.y
		_ext_locked_freeze = false
		freeze = false
		sleeping = false


# ==============================================================================
# SHARED VEHICLE CONTRACT (group "interactable_vehicles")
# ==============================================================================

func get_interact_prompt() -> String:
	return "[E] Tự Lái Xe UAZ-469"


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.0, 0.0)


func get_interact_radius() -> float:
	return interact_radius


func enter_vehicle(player: Node3D) -> void:
	_summon_target_player = null
	_ai_path = PackedVector3Array()
	_ai_path_idx = 0
	_ai_dest_idx = -1
	_driver_player = player
	_is_controlled = true
	_is_cabin_cam = false
	_action_buttons[1]["label"] = "Cabin (V)"
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = -0.22
	_cabin_look_yaw = 0.0
	_cabin_look_pitch = -0.05
	_cam_idle_timer = 0.0
	_stuck_timer = 0.0
	_stuck_retries = 0
	_summon_elapsed = 0.0
	_summon_relocated = false
	_recovery_timer = 0.0
	_parked_still_timer = 0.0
	brake = 0.0
	freeze = false
	sleeping = false

	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()

	var fwd := global_transform.basis.z
	_cam_rig_yaw = atan2(fwd.x, fwd.z)
	_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI, 0.0)
	_set_drive_mode(DriveMode.PLAYER_DRIVE)
	_apply_active_camera()


func exit_vehicle() -> Vector3:
	var was_chauffeur := is_chauffeur_mode()
	var disembark_pos := _find_safe_disembark_position(was_chauffeur)
	_is_controlled = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_driver_player = null
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_ai_path = PackedVector3Array()
	_ai_path_idx = 0
	_ai_dest_idx = -1
	engine_force = 0.0
	brake = HANDBRAKE_FORCE
	steering = 0.0
	_steer_current = 0.0
	_is_braking_visual = true
	_is_reversing = false
	_gear_label = "P"
	if linear_velocity.length_squared() < 1.0:
		linear_velocity = Vector3.ZERO
	else:
		linear_velocity *= 0.15
	angular_velocity *= 0.15
	_parked_still_timer = 0.0
	_prev_parked_y = global_position.y

	_set_drive_mode(DriveMode.ORDERLY_WAITING if was_chauffeur else DriveMode.PARKED)
	_apply_active_camera()
	if _prev_camera != null and is_instance_valid(_prev_camera):
		_prev_camera.current = true
	_prev_camera = null
	return disembark_pos


func is_player_controlling() -> bool:
	return _is_controlled


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	_touch_move = move_vec.limit_length(1.0)
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
		if _is_cabin_cam:
			_cabin_look_yaw = clampf(_cabin_look_yaw - look_delta.x * 0.0045, -1.25, 1.25)
			_cabin_look_pitch = clampf(_cabin_look_pitch - look_delta.y * 0.0038, -0.45, 0.42)
		else:
			_cam_orbit_yaw = wrapf(_cam_orbit_yaw - look_delta.x * 0.0052, -PI, PI)
			_cam_orbit_pitch = clampf(_cam_orbit_pitch - look_delta.y * 0.0040, -0.68, 0.14)


func set_touch_pedal(gas: float, brake_in: float) -> void:
	_touch_gas_pedal = clampf(gas, 0.0, 1.0)
	_touch_brake_pedal = clampf(brake_in, 0.0, 1.0)


func set_touch_steer(steer_x: float) -> void:
	_touch_steer = clampf(steer_x, -1.0, 1.0)


func get_hud_telemetry() -> String:
	if is_chauffeur_mode():
		return get_orderly_status_text()
	var light_tag := " · ĐÈN" if _lights_active else ""
	return "UAZ-469 · %d km/h · %s%s" % [int(round(_speed_kmh)), _gear_label, light_tag]


func get_action_buttons() -> Array[Dictionary]:
	return _action_buttons


func trigger_action(action_id: String) -> void:
	match action_id:
		"horn":
			_honk_horn()
		"cam":
			_is_cabin_cam = not _is_cabin_cam
			_action_buttons[1]["label"] = "Góc 3 (V)" if _is_cabin_cam else "Cabin (V)"
			_apply_active_camera()
		"lights":
			_lights_override = 0 if _lights_active else 1
			_update_lights_state(true)
