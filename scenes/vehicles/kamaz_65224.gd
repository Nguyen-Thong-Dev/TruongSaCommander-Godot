extends VehicleBody3D
class_name KamAZ65224

## Drivable KamAZ-65224 6x6 Military Heavy Logistics Truck (Jolt Physics VehicleBody3D, Metal iOS 30/60 FPS).
## Features 6x6 all-wheel traction, tuned 6200 kg diesel torque & suspension for Truong Sa roads,
## FlagshipApproachTrestle & OuterFrigatePier, merged SurfaceTool cabin interior + rotating steering wheel,
## dynamic tarped cargo bed visuals (0 DC empty / 2 DC loaded), emissive lights + additive light cones (0 dynamic lights!),
## procedural dual-tone air horn [H], full anti-loss freeze/watchdog protection, and Shared Vehicle Contract.

signal horn_honked(world_pos: Vector3, radius: float)
signal truck_recovered(reason: String)
signal cargo_op_requested(truck: Node)
signal cargo_state_changed(loaded: bool, label: String)

const GLB_PATH := "res://assets/models/Kamaz6x6.glb"
const SPAWN_POS := Vector3(225.65, 2.60, -214.20)
const RESET_POS := Vector3(225.65, 2.62, -214.20)
const SPAWN_YAW := -PI * 0.5 # Local +Z forward points straight West out of Marine Base 147 Motor Pool Bay 1

const CABIN_CAM_POS := Vector3(0.48, 2.45, 1.95)
const CHASE_CAM_HEIGHT := 2.55

const TRUCK_MASS_KG := 6200.0
const MAX_ENGINE_FORCE := 6400.0
const REVERSE_ENGINE_FORCE := 4200.0
const MAX_BRAKE_FORCE := 280.0
const HANDBRAKE_FORCE := 380.0
const PARKED_BRAKE_FORCE := 320.0
const MAX_STEER_RAD := 0.52
const STEER_SPEED := 3.0
const MAX_FORWARD_SPEED_MPS := 12.5 # 45 km/h heavy military truck cruise
const MAX_REVERSE_SPEED_MPS := 5.0  # 18 km/h reverse

const PARKED_FREEZE_SPEED_MPS := 0.12
const PARKED_FREEZE_DELAY_SEC := 0.65
const BEACH_STUCK_TIME_SEC := 2.5
const INVERTED_STUCK_TIME_SEC := 3.0
const HORN_RADIUS := 20.0
const HORN_COOLDOWN := 0.90
const HORN_RING_DURATION := 0.95

# Verified wide paved road & pier recovery anchors across Truong Sa Lon
const SAFE_RECOVERY_NODES: Array[Vector3] = [
	Vector3(225.65, 2.60, -214.20), # 0:  Marine Base 147 Motor Pool Bay 1
	Vector3(172.0,  2.54, -196.0),  # 1:  Marine Base 147 Internal Parade Avenue
	Vector3(145.0,  2.54, -196.0),  # 2:  Marine Base 147 West Gate Approach
	Vector3(132.0,  2.48, -229.0),  # 3:  Oil & Gas HQ KamAZ Fuel Bay (X[126..136], Z[-233.5..-225.2])
	Vector3( 76.0,  2.52, -175.5),  # 4:  East Spine South Bypass (100% centered on E-W asphalt)
	Vector3( 44.8,  2.56, -124.0),  # 5:  Logistics Warehouse Apron
	Vector3( 55.5,  2.56, -152.0),  # 6:  Central Plaza East Avenue (inside slab & clear of X=53.5 lamps)
	Vector3( 24.0,  2.56, -196.0),  # 7:  Central Plaza North Spine
	Vector3( 24.0,  2.56, -261.0),  # 8:  Airfield South Service Road
	Vector3( 76.0,  2.56, -240.0),  # 9:  Air Terminal Forecourt (Plot P6)
	Vector3(-56.0,  2.56, -196.0),  # 10: Plaza West Spine
	Vector3(-142.0, 2.54, -196.0),  # 11: Town Main Crossroads
	Vector3(-142.0, 2.54, -224.0),  # 12: Primary-Middle School Gate Road
	Vector3(-206.0, 2.48, -218.0),  # 13: Unified Culture Cluster East Spur North (X[-209..-203])
	Vector3(-124.0, 2.48, -155.5),  # 14: Expanded Medical Clinic Emergency Bay Apron (Z[-163..-154])
	Vector3(-174.0, 2.54, -146.0),  # 15: Fishing Lock Promenade
	Vector3(-24.0,  2.56,  -72.0),  # 16: Mainland Port Causeway
	Vector3(-34.0,  2.90,  -38.5),  # 17: Mainland Port Quay
	Vector3( 14.0,  2.56,  -72.0),  # 18: South Naval Causeway
	Vector3( 42.0,  2.90,   -2.0),  # 19: Main Naval Pier 1
	Vector3(180.0,  2.90,   -2.0),  # 20: Naval Dockyard Technical Apron
	Vector3(259.0,  2.90,   -2.0),  # 21: Zone B Heavy Apron (clear of dockyard building)
	Vector3(382.0,  3.00,   -3.0),  # 22: FlagshipApproachTrestle Mid
	Vector3(411.0,  3.00,   42.0),  # 23: OuterFrigatePier Mid
	Vector3( 96.0,  2.48, -230.0),  # 24: Oil & Gas & Aviation Blvd Mid
	Vector3(139.5,  2.48, -160.0),  # 25: East Ring SE Spur
	Vector3(-68.0,  2.48, -145.5),  # 26: SW Coastal Promenade -> Plaza SW Connector
]

# Road-segment tangent yaw (+Z forward) paired 1:1 with SAFE_RECOVERY_NODES so recovery always aligns along road/pier!
const SAFE_RECOVERY_YAWS: PackedFloat32Array = [
	-PI * 0.5,  # 0:  Bay 1 -> West out of bay
	-PI * 0.5,  # 1:  E-W Marine Base Parade Ave
	-PI * 0.5,  # 2:  E-W Marine Base West Gate
	-PI * 0.5,  # 3:  E-W Oil & Gas HQ KamAZ Fuel Bay
	 PI * 0.5,  # 4:  E-W East Spine South Bypass
	 PI * 0.5,  # 5:  E-W Logistics Warehouse Apron
	 0.0,       # 6:  N-S Plaza East Avenue
	-PI * 0.5,  # 7:  E-W Plaza North Spine
	-PI * 0.5,  # 8:  E-W Airfield South Service Road
	 PI,        # 9:  N-S Air Terminal Forecourt
	-PI * 0.5,  # 10: E-W Plaza West Spine
	-PI * 0.5,  # 11: E-W Town Main Crossroads
	 0.0,       # 12: N-S School Gate Road
	 0.0,       # 13: N-S Unified Culture Cluster East Spur
	 PI * 0.5,  # 14: E-W Medical Clinic Expanded Emergency Apron
	 PI * 0.5,  # 15: E-W Fishing Lock Promenade
	 0.0,       # 16: N-S Mainland Port Causeway
	 PI * 0.5,  # 17: E-W Mainland Port Quay (parallel to waterfront edge)
	 0.0,       # 18: N-S South Naval Causeway
	 PI * 0.5,  # 19: E-W Main Naval Pier 1
	 PI * 0.5,  # 20: E-W Naval Dockyard Apron
	 PI * 0.5,  # 21: E-W Zone B Heavy Apron
	 PI * 0.5,  # 22: E-W FlagshipApproachTrestle
	 0.0,       # 23: N-S OuterFrigatePier
	-PI * 0.5,  # 24: E-W Oil & Gas & Aviation Blvd
	 0.0,       # 25: N-S East Ring SE Spur
	 PI * 0.5,  # 26: E-W SW Coastal Promenade -> Plaza SW Connector
]

@export var interact_radius: float = 6.2

var _is_controlled: bool = false
var _driver_player: Node3D = null
var _prev_camera: Camera3D = null
var _is_cabin_cam: bool = false

# External anti-loss freeze flags & vertical stability tracking
var _intro_frozen: bool = false
var _interior_frozen: bool = false
var _park_forced_freeze: bool = false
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

# Dynamic cargo bed state
var _cargo_loaded: bool = false
var _cargo_label: String = ""

# Front wheel curb/ramp step suspension feedback (zero allocations)
var _fl_prev_contact_y: float = 0.0
var _fr_prev_contact_y: float = 0.0
var _fl_had_contact: bool = false
var _fr_had_contact: bool = false
var _curb_bump_cd: float = 0.0
var _cam_bump_y: float = 0.0
var _cam_bump_vel: float = 0.0

# Anti-loss & watchdog timers
var _parked_still_timer: float = 0.0
var _beach_stuck_timer: float = 0.0
var _inverted_stuck_timer: float = 0.0

# Headlights state: -1 = auto (night/storm), 0 = forced off, 1 = forced on
var _lights_override: int = -1
var _lights_active: bool = false

# Horn & sound-ring pulse state
var _horn_cooldown_left: float = 0.0
var _horn_ring_timer: float = -1.0

# Camera orbit state
var _cam_orbit_yaw: float = 0.0
var _cam_orbit_pitch: float = -0.20
var _cam_idle_timer: float = 0.0
var _cam_rig_yaw: float = SPAWN_YAW
var _cabin_look_yaw: float = 0.0
var _cabin_look_pitch: float = -0.04
var _rmb_looking: bool = false

var _anim_t: float = 0.0
var _idle_proc_accum: float = 0.0

# Cached scene nodes
@onready var _visual_root: Node3D = $VisualRoot
@onready var _wheel_fl: VehicleWheel3D = $WheelFL
@onready var _wheel_fr: VehicleWheel3D = $WheelFR
@onready var _wheel_ml: VehicleWheel3D = $WheelML
@onready var _wheel_mr: VehicleWheel3D = $WheelMR
@onready var _wheel_rl: VehicleWheel3D = $WheelRL
@onready var _wheel_rr: VehicleWheel3D = $WheelRR
@onready var _camera_rig: Node3D = $CameraRig
@onready var _follow_spring: SpringArm3D = $CameraRig/SpringArm3D
@onready var _follow_camera: Camera3D = $CameraRig/SpringArm3D/FollowCamera
@onready var _cabin_camera: Camera3D = $CabinCamera

var _game_state: Node = null
var _ocean_physics: Node = null
var _nav_obstacle: NavigationObstacle3D = null
var _disembark_ray_query: PhysicsRayQueryParameters3D = null
var _ray_exclude: Array[RID] = []

var _steering_wheel: Node3D = null
var _steering_base_basis: Basis = Basis.IDENTITY
var _cabin_interior_root: Node3D = null
var _fpp_cabin_frame_root: Node3D = null
var _fpp_windshield_mat: StandardMaterial3D = null
var _glb_chassis_meshes: Array[MeshInstance3D] = []
var _cargo_bed_visual: Node3D = null
var _cab_glass_mat: StandardMaterial3D = null
var _headlight_beams: Node3D = null
var _headlight_lens_mat: StandardMaterial3D = null
var _brakelight_mat: StandardMaterial3D = null
var _marker_amber_mat: StandardMaterial3D = null
var _horn_ring_mesh: MeshInstance3D = null
var _horn_ring_mat: ShaderMaterial = null
var _rear_spray_l: GPUParticles3D = null
var _rear_spray_r: GPUParticles3D = null
var _rear_spray_mat: StandardMaterial3D = null
var _current_friction_slip: float = 3.40

var _action_buttons: Array[Dictionary] = [
	{"id": "horn", "label": "Còi Hơi"},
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
	_build_cabin_interior_and_steering()
	_build_dynamic_cargo_bed()
	_build_lights_and_volumetric_beams()
	_build_horn_sound_ring()
	_build_rear_wheel_particles()

	_ray_exclude = [get_rid()]
	_disembark_ray_query = PhysicsRayQueryParameters3D.new()
	_disembark_ray_query.collision_mask = 1
	_disembark_ray_query.exclude = _ray_exclude

	# Decouple chase camera rig for smooth damped tracking over curbs & trestle ramps
	_camera_rig.top_level = true
	_camera_rig.global_position = global_position + Vector3(0.0, CHASE_CAM_HEIGHT, 0.0)
	_cam_rig_yaw = global_rotation.y
	_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI, 0.0)
	if _follow_spring != null:
		_follow_spring.add_excluded_object(get_rid())

	_follow_camera.current = false
	_cabin_camera.current = false
	brake = PARKED_BRAKE_FORCE
	set_cargo_visual_loaded(false, "")
	_update_lights_state(true)


func _exit_tree() -> void:
	if _rear_spray_l != null:
		_rear_spray_l.emitting = false
	if _rear_spray_r != null:
		_rear_spray_r.emitting = false
	_rear_spray_mat = null
	_cab_glass_mat = null
	_fpp_windshield_mat = null
	_fpp_cabin_frame_root = null
	_glb_chassis_meshes.clear()
	_headlight_lens_mat = null
	_brakelight_mat = null
	_marker_amber_mat = null
	_horn_ring_mat = null
	_disembark_ray_query = null
	_ray_exclude.clear()
	_driver_player = null
	_prev_camera = null
	_game_state = null
	_ocean_physics = null


func _setup_navigation_obstacle() -> void:
	_nav_obstacle = get_node_or_null("KamazNavObstacle") as NavigationObstacle3D
	if _nav_obstacle == null:
		_nav_obstacle = NavigationObstacle3D.new()
		_nav_obstacle.name = "KamazNavObstacle"
		add_child(_nav_obstacle)
	_nav_obstacle.radius = 4.2
	_nav_obstacle.height = 3.2
	_nav_obstacle.avoidance_enabled = true
	_nav_obstacle.affect_navigation_mesh = false


func _configure_physics_and_wheels() -> void:
	mass = TRUCK_MASS_KG
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.58, 0.08)
	linear_damp = 0.05
	angular_damp = 0.30

	var wheels: Array[VehicleWheel3D] = [
		_wheel_fl, _wheel_fr,
		_wheel_ml, _wheel_mr,
		_wheel_rl, _wheel_rr,
	]
	for i in range(wheels.size()):
		var w := wheels[i]
		if w == null:
			continue
		w.position.y = 0.82
		w.wheel_radius = 0.583
		w.wheel_rest_length = 0.24
		w.suspension_travel = 0.20
		# V8.1.0: Tuned heavy 6x6 suspension matching GLB tire 0.5825m (0.0mm sink, stable damping N*c_relax*dt < 1.0)
		w.suspension_stiffness = 145.0
		w.suspension_max_force = 95000.0
		w.damping_compression = 3.8
		w.damping_relaxation = 4.8
		w.wheel_friction_slip = 3.4
		w.wheel_roll_influence = 0.08
		w.use_as_traction = true
		w.use_as_steering = (i < 2)


func _setup_visuals() -> void:
	var loaded_glb := false
	if ResourceLoader.exists(GLB_PATH):
		var packed := load(GLB_PATH) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "Kamaz6x6Model"
				# GLB is -Z forward; VehicleBody3D drives +Z forward -> rotate PI around Y
				inst.rotation.y = PI
				_visual_root.add_child(inst)
				_tune_glb_materials(inst)

				# Reparent all 6 sculpted Blender wheels directly into the 6 VehicleWheel3D nodes
				_attach_glb_wheel(inst, "Wheel_FL_0", _wheel_fl)
				_attach_glb_wheel(inst, "Wheel_FR_0", _wheel_fr)
				_attach_glb_wheel(inst, "Wheel_ML_1", _wheel_ml)
				_attach_glb_wheel(inst, "Wheel_MR_1", _wheel_mr)
				_attach_glb_wheel(inst, "Wheel_RL_2", _wheel_rl)
				_attach_glb_wheel(inst, "Wheel_RR_2", _wheel_rr)
				loaded_glb = true

	if not loaded_glb:
		_build_procedural_kamaz_fallback()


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
	# Disable wheel shadow casting to save 18 shadow DCs while ChassisBody retains crisp silhouette
	var stack: Array[Node] = [wn]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 360.0
			mi.visibility_range_end_margin = 30.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for c in n.get_children():
			stack.push_back(c)
	target_wheel.add_child(wn)


func _tune_glb_materials(root_node: Node) -> void:
	_glb_chassis_meshes.clear()
	_cab_glass_mat = StandardMaterial3D.new()
	_cab_glass_mat.albedo_color = Color(0.12, 0.24, 0.32, 0.42)
	_cab_glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cab_glass_mat.roughness = 0.12
	_cab_glass_mat.metallic = 0.24
	_cab_glass_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_cab_glass_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var tuned_cull_mats: Dictionary = {}
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var is_chassis := mi.name.contains("Chassis")
			if is_chassis:
				_glb_chassis_meshes.append(mi)
			mi.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if is_chassis
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			mi.visibility_range_end = 520.0 if is_chassis else 300.0
			mi.visibility_range_end_margin = 30.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			# Enforce CULL_BACK on cabin/body materials (GLB exports doubleSided=true) and clear tinted glass!
			if mi.mesh != null:
				var sc := mi.mesh.get_surface_count()
				for si in range(sc):
					var smat := mi.mesh.surface_get_material(si)
					if smat != null and (smat.resource_name.contains("Glass") or smat.resource_name.contains("glass")):
						mi.set_surface_override_material(si, _cab_glass_mat)
					elif smat is BaseMaterial3D:
						var tuned: BaseMaterial3D = tuned_cull_mats.get(smat, null)
						if tuned == null:
							tuned = (smat as BaseMaterial3D).duplicate() as BaseMaterial3D
							tuned.cull_mode = BaseMaterial3D.CULL_BACK
							tuned_cull_mats[smat] = tuned
						mi.set_surface_override_material(si, tuned)
		for c in n.get_children():
			stack.push_back(c)


func _build_procedural_kamaz_fallback() -> void:
	var m_olive := StandardMaterial3D.new()
	m_olive.albedo_color = Color(0.20, 0.27, 0.14)
	m_olive.roughness = 0.64
	m_olive.metallic = 0.14

	var m_dark := StandardMaterial3D.new()
	m_dark.albedo_color = Color(0.13, 0.18, 0.09)
	m_dark.roughness = 0.72
	m_dark.metallic = 0.18

	var m_canvas := StandardMaterial3D.new()
	m_canvas.albedo_color = Color(0.29, 0.33, 0.21)
	m_canvas.roughness = 0.88

	# Cab (+Z forward: z in [1.9..3.7]) + Cargo bed (z in [-3.7..1.35])
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.94,  2.80), Vector3(2.38, 1.48, 1.85), m_olive, false, true)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.00,  0.00), Vector3(2.34, 0.62, 7.50), m_dark, false, true)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 1.74, -1.20), Vector3(2.42, 0.72, 4.95), m_olive, false, true)
	WorldBuilderUtils.add_box(_visual_root, Vector3(0.0, 2.62, -1.20), Vector3(2.40, 1.08, 4.92), m_canvas, false, false)

	for w in [_wheel_fl, _wheel_fr, _wheel_ml, _wheel_mr, _wheel_rl, _wheel_rr]:
		_add_fallback_wheel_mesh(w)


func _add_fallback_wheel_mesh(wheel: VehicleWheel3D) -> void:
	if wheel == null:
		return
	var tire := CylinderMesh.new()
	tire.top_radius = 0.583
	tire.bottom_radius = 0.583
	tire.height = 0.36
	tire.radial_segments = 14
	tire.material = WorldBuilderUtils.get_mat("rubber_black")
	var mi := MeshInstance3D.new()
	mi.mesh = tire
	mi.rotation.z = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel.add_child(mi)


func _append_st_box(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var p000 := center + Vector3(-hx, -hy, -hz)
	var p100 := center + Vector3( hx, -hy, -hz)
	var p110 := center + Vector3( hx,  hy, -hz)
	var p010 := center + Vector3(-hx,  hy, -hz)
	var p001 := center + Vector3(-hx, -hy,  hz)
	var p101 := center + Vector3( hx, -hy,  hz)
	var p111 := center + Vector3( hx,  hy,  hz)
	var p011 := center + Vector3(-hx,  hy,  hz)

	st.set_color(col)
	# Godot 4 CW front-face winding ((c - a).cross(b - a) == outward normal)
	# +Z front
	st.set_normal(Vector3.BACK)
	st.add_vertex(p001); st.add_vertex(p011); st.add_vertex(p111)
	st.add_vertex(p001); st.add_vertex(p111); st.add_vertex(p101)
	# -Z back
	st.set_normal(Vector3.FORWARD)
	st.add_vertex(p100); st.add_vertex(p110); st.add_vertex(p010)
	st.add_vertex(p100); st.add_vertex(p010); st.add_vertex(p000)
	# +X left
	st.set_normal(Vector3.RIGHT)
	st.add_vertex(p101); st.add_vertex(p111); st.add_vertex(p110)
	st.add_vertex(p101); st.add_vertex(p110); st.add_vertex(p100)
	# -X right
	st.set_normal(Vector3.LEFT)
	st.add_vertex(p000); st.add_vertex(p010); st.add_vertex(p011)
	st.add_vertex(p000); st.add_vertex(p011); st.add_vertex(p001)
	# +Y top
	st.set_normal(Vector3.UP)
	st.add_vertex(p011); st.add_vertex(p010); st.add_vertex(p110)
	st.add_vertex(p011); st.add_vertex(p110); st.add_vertex(p111)
	# -Y bottom
	st.set_normal(Vector3.DOWN)
	st.add_vertex(p000); st.add_vertex(p001); st.add_vertex(p101)
	st.add_vertex(p000); st.add_vertex(p101); st.add_vertex(p100)


func _build_cabin_interior_and_steering() -> void:
	# Merged SurfaceTool Cabin Interior (2 DC) + rotating SteeringWheelPivot (1 DC) -> 3 DC total, 0 shadows!
	# Built inside KamAZ cab cavity (X[-1.18..+1.18], Y[1.26..2.62], Z[1.90..3.64]) for CabinCamera (0.48, 2.45, 1.95).
	_cabin_interior_root = Node3D.new()
	_cabin_interior_root.name = "CabinInteriorRoot"
	_cabin_interior_root.visible = false
	_visual_root.add_child(_cabin_interior_root)

	var st_trim := SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_dash := Color(0.11, 0.12, 0.13)
	var c_olive := Color(0.18, 0.23, 0.14)
	var c_metal := Color(0.22, 0.24, 0.26)
	var c_seat := Color(0.14, 0.12, 0.10)
	var c_roof := Color(0.24, 0.25, 0.22)
	var c_rubber := Color(0.08, 0.08, 0.09)

	# Full-width KamAZ military dashboard, upper cowling & instrument hood (Z = 3.16..3.60, Y = 1.62..1.94)
	_append_st_box(st_trim, Vector3(0.0, 1.76, 3.38), Vector3(2.28, 0.34, 0.44), c_dash)
	_append_st_box(st_trim, Vector3(0.48, 1.97, 3.36), Vector3(0.76, 0.12, 0.40), c_dash)
	_append_st_box(st_trim, Vector3(-0.56, 1.80, 3.32), Vector3(0.78, 0.24, 0.36), c_olive) # Passenger glovebox & grab rail
	_append_st_box(st_trim, Vector3(-0.56, 1.95, 3.16), Vector3(0.58, 0.04, 0.04), c_metal)

	# Center engine doghouse & gearbox console + tall KamAZ gear shift lever + transfer-case lever
	_append_st_box(st_trim, Vector3(0.0, 1.46, 2.74), Vector3(0.54, 0.38, 1.38), c_rubber)
	_append_st_box(st_trim, Vector3(0.06, 1.84, 2.74), Vector3(0.04, 0.42, 0.04), c_metal)
	_append_st_box(st_trim, Vector3(0.06, 2.06, 2.74), Vector3(0.08, 0.08, 0.08), c_dash)
	_append_st_box(st_trim, Vector3(-0.10, 1.78, 2.86), Vector3(0.035, 0.28, 0.035), c_metal)

	# Cab floor mat, rear inner bulkhead (pushed back to Z = 1.62 -> 0.33m behind CabinCamera!), ceiling & door panels
	_append_st_box(st_trim, Vector3(0.0, 1.28, 2.60), Vector3(2.26, 0.06, 1.96), c_rubber)
	_append_st_box(st_trim, Vector3(0.0, 1.94, 1.62), Vector3(2.28, 1.32, 0.05), c_olive)
	_append_st_box(st_trim, Vector3(0.0, 2.60, 2.60), Vector3(2.24, 0.05, 1.94), c_roof)
	_append_st_box(st_trim, Vector3( 1.14, 1.62, 2.60), Vector3(0.06, 0.66, 1.88), c_olive)
	_append_st_box(st_trim, Vector3(-1.14, 1.62, 2.60), Vector3(0.06, 0.66, 1.88), c_olive)
	# Rear B-pillars & upper side window rails framing side cabin vision cleanly
	_append_st_box(st_trim, Vector3( 1.13, 2.24, 1.66), Vector3(0.08, 0.68, 0.10), c_olive)
	_append_st_box(st_trim, Vector3(-1.13, 2.24, 1.66), Vector3(0.08, 0.68, 0.10), c_olive)
	_append_st_box(st_trim, Vector3( 1.13, 2.55, 2.60), Vector3(0.08, 0.08, 1.88), c_olive)
	_append_st_box(st_trim, Vector3(-1.13, 2.55, 2.60), Vector3(0.08, 0.08, 1.88), c_olive)

	# Windshield A-pillars, center windshield divider bar & overhead sun-visor bar
	_append_st_box(st_trim, Vector3( 1.13, 2.24, 3.55), Vector3(0.09, 0.68, 0.11), c_olive)
	_append_st_box(st_trim, Vector3(-1.13, 2.24, 3.55), Vector3(0.09, 0.68, 0.11), c_olive)
	_append_st_box(st_trim, Vector3( 0.00, 2.24, 3.58), Vector3(0.05, 0.66, 0.06), c_dash)
	_append_st_box(st_trim, Vector3( 0.00, 2.55, 3.48), Vector3(2.22, 0.09, 0.14), c_dash)

	# Driver & passenger heavy suspension seats (backrest behind CabinCamera at z = 1.95!)
	_append_st_box(st_trim, Vector3( 0.48, 1.58, 2.34), Vector3(0.56, 0.16, 0.56), c_seat)
	_append_st_box(st_trim, Vector3(-0.56, 1.58, 2.34), Vector3(0.56, 0.16, 0.56), c_seat)
	_append_st_box(st_trim, Vector3(-0.56, 1.98, 2.02), Vector3(0.54, 0.72, 0.14), c_seat)
	_append_st_box(st_trim, Vector3( 0.48, 1.72, 3.22), Vector3(0.11, 0.14, 0.42), c_metal) # Steering column shroud

	var trim_mesh := st_trim.commit()
	var trim_mat := StandardMaterial3D.new()
	trim_mat.vertex_color_use_as_albedo = true
	trim_mat.roughness = 0.80
	trim_mat.metallic = 0.12
	trim_mesh.surface_set_material(0, trim_mat)

	var trim_mi := MeshInstance3D.new()
	trim_mi.name = "CabinInteriorShell"
	trim_mi.mesh = trim_mesh
	trim_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trim_mi.visibility_range_end = 26.0
	_cabin_interior_root.add_child(trim_mi)

	# Surface 2 (1 DC): Subtle emissive KamAZ green/amber military instrument cluster & radio display
	var st_glow := SurfaceTool.new()
	st_glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_dial := Color(0.24, 0.88, 0.52)
	var c_amber := Color(0.96, 0.68, 0.18)
	var c_radio := Color(0.20, 0.76, 0.92)
	_append_st_box(st_glow, Vector3( 0.62, 1.90, 3.16), Vector3(0.14, 0.12, 0.02), c_dial)  # Speedometer dial
	_append_st_box(st_glow, Vector3( 0.44, 1.90, 3.16), Vector3(0.14, 0.12, 0.02), c_dial)  # Tachometer dial
	_append_st_box(st_glow, Vector3( 0.26, 1.90, 3.16), Vector3(0.12, 0.10, 0.02), c_amber) # Air brake PSI / Oil
	_append_st_box(st_glow, Vector3(-0.04, 1.84, 3.16), Vector3(0.24, 0.10, 0.02), c_radio) # Military VHF radio panel

	var glow_mesh := st_glow.commit()
	var glow_mat := StandardMaterial3D.new()
	glow_mat.vertex_color_use_as_albedo = true
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_mesh.surface_set_material(0, glow_mat)

	var glow_mi := MeshInstance3D.new()
	glow_mi.name = "CabinDashGlow"
	glow_mi.mesh = glow_mesh
	glow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow_mi.visibility_range_end = 26.0
	_cabin_interior_root.add_child(glow_mi)

	# Rotating SteeringWheelPivot (1 DC via SurfaceTool: 16-segment heavy truck wheel rim + 3 spokes + center hub)
	var sw_pivot := Node3D.new()
	sw_pivot.name = "SteeringWheelPivot"
	sw_pivot.position = Vector3(0.48, 1.96, 2.86)
	# Tilted upward toward driver's hands (~36 deg from vertical, authentic flat-ish KamAZ heavy wheel!)
	sw_pivot.rotation = Vector3(-0.92, 0.0, 0.0)
	_cabin_interior_root.add_child(sw_pivot)

	var st_sw := SurfaceTool.new()
	st_sw.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_rim := Color(0.10, 0.10, 0.11)
	var c_hub := Color(0.18, 0.19, 0.20)
	var segs := 16
	var tube_segs := 6
	var r_wheel := 0.24
	var r_tube := 0.019
	for si in range(segs):
		var a0 := TAU * float(si) / float(segs)
		var a1 := TAU * float(si + 1) / float(segs)
		var ca0 := cos(a0)
		var sa0 := sin(a0)
		var ca1 := cos(a1)
		var sa1 := sin(a1)
		for ti in range(tube_segs):
			var b0 := TAU * float(ti) / float(tube_segs)
			var b1 := TAU * float(ti + 1) / float(tube_segs)
			var cb0 := cos(b0)
			var sb0 := sin(b0)
			var cb1 := cos(b1)
			var sb1 := sin(b1)
			var n00 := Vector3(ca0 * cb0, sb0, sa0 * cb0)
			var n10 := Vector3(ca1 * cb0, sb0, sa1 * cb0)
			var n11 := Vector3(ca1 * cb1, sb1, sa1 * cb1)
			var n01 := Vector3(ca0 * cb1, sb1, sa0 * cb1)
			var v00 := Vector3(ca0 * r_wheel, 0.0, sa0 * r_wheel) + n00 * r_tube
			var v10 := Vector3(ca1 * r_wheel, 0.0, sa1 * r_wheel) + n10 * r_tube
			var v11 := Vector3(ca1 * r_wheel, 0.0, sa1 * r_wheel) + n11 * r_tube
			var v01 := Vector3(ca0 * r_wheel, 0.0, sa0 * r_wheel) + n01 * r_tube
			st_sw.set_color(c_rim)
			st_sw.set_normal(n00); st_sw.add_vertex(v00)
			st_sw.set_normal(n10); st_sw.add_vertex(v10)
			st_sw.set_normal(n11); st_sw.add_vertex(v11)
			st_sw.set_normal(n00); st_sw.add_vertex(v00)
			st_sw.set_normal(n11); st_sw.add_vertex(v11)
			st_sw.set_normal(n01); st_sw.add_vertex(v01)
	# Center horn hub & 3 spokes
	_append_st_box(st_sw, Vector3(0.0, 0.005, 0.0), Vector3(0.11, 0.055, 0.11), c_hub)
	_append_st_box(st_sw, Vector3(0.0, 0.0, 0.0), Vector3(r_wheel * 1.90, 0.026, 0.038), c_hub)
	_append_st_box(st_sw, Vector3(0.0, 0.0, -r_wheel * 0.48), Vector3(0.040, 0.026, r_wheel * 0.94), c_hub)

	var sw_mesh := st_sw.commit()
	var sw_mat := StandardMaterial3D.new()
	sw_mat.vertex_color_use_as_albedo = true
	sw_mat.roughness = 0.65
	sw_mat.metallic = 0.15
	sw_mesh.surface_set_material(0, sw_mat)

	var sw_mi := MeshInstance3D.new()
	sw_mi.name = "SteeringWheelMesh"
	sw_mi.mesh = sw_mesh
	sw_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sw_mi.visibility_range_end = 26.0
	sw_pivot.add_child(sw_mi)

	_steering_wheel = sw_pivot
	_steering_base_basis = sw_pivot.basis

	# FPP-only procedural exterior cabin frame (visible ONLY when _is_cabin_cam == true & GLB ChassisBody hidden):
	# Green KamAZ hood brow + left/right side mirrors (1 DC) + clear windshield glass alpha=0.12 (1 DC), 0 shadows!
	_fpp_cabin_frame_root = Node3D.new()
	_fpp_cabin_frame_root.name = "FppCabinExteriorFrame"
	_fpp_cabin_frame_root.visible = false
	_cabin_interior_root.add_child(_fpp_cabin_frame_root)

	var st_fpp := SurfaceTool.new()
	st_fpp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_hood := Color(0.20, 0.27, 0.14)
	var c_hood_dark := Color(0.14, 0.19, 0.10)
	var c_mirror_glass := Color(0.56, 0.72, 0.82)
	# Olive-green KamAZ front hood & lower windshield cowl visible over dashboard
	_append_st_box(st_fpp, Vector3(0.0, 1.82, 3.82), Vector3(2.24, 0.16, 0.56), c_hood)
	_append_st_box(st_fpp, Vector3(0.0, 1.74, 4.10), Vector3(2.14, 0.14, 0.24), c_hood_dark)
	_append_st_box(st_fpp, Vector3( 1.06, 1.78, 3.86), Vector3(0.18, 0.18, 0.52), c_hood)
	_append_st_box(st_fpp, Vector3(-1.06, 1.78, 3.86), Vector3(0.18, 0.18, 0.52), c_hood)
	# Twin resting windshield wiper arms at base of glass
	_append_st_box(st_fpp, Vector3( 0.52, 1.94, 3.59), Vector3(0.62, 0.024, 0.024), c_dash)
	_append_st_box(st_fpp, Vector3(-0.52, 1.94, 3.59), Vector3(0.62, 0.024, 0.024), c_dash)
	# Left & Right heavy KamAZ exterior side mirrors + tubular mounting arms
	for sx: float in [-1.0, 1.0]:
		_append_st_box(st_fpp, Vector3(sx * 1.24, 2.40, 3.44), Vector3(0.22, 0.028, 0.028), c_dash)
		_append_st_box(st_fpp, Vector3(sx * 1.24, 1.98, 3.44), Vector3(0.22, 0.028, 0.028), c_dash)
		_append_st_box(st_fpp, Vector3(sx * 1.34, 2.19, 3.44), Vector3(0.028, 0.44, 0.028), c_dash)
		_append_st_box(st_fpp, Vector3(sx * 1.32, 2.20, 3.35), Vector3(0.18, 0.36, 0.05), c_dash)
		_append_st_box(st_fpp, Vector3(sx * 1.32, 2.20, 3.32), Vector3(0.15, 0.32, 0.012), c_mirror_glass)

	var fpp_mesh := st_fpp.commit()
	var fpp_mat := StandardMaterial3D.new()
	fpp_mat.vertex_color_use_as_albedo = true
	fpp_mat.roughness = 0.64
	fpp_mat.metallic = 0.16
	fpp_mesh.surface_set_material(0, fpp_mat)

	var fpp_mi := MeshInstance3D.new()
	fpp_mi.name = "FppHoodAndMirrorsMesh"
	fpp_mi.mesh = fpp_mesh
	fpp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fpp_mi.visibility_range_end = 26.0
	_fpp_cabin_frame_root.add_child(fpp_mi)

	# Clear FPP windshield pane (alpha = 0.12, CULL_BACK, facing driver -Z -> 100% clear day & night!)
	_fpp_windshield_mat = StandardMaterial3D.new()
	_fpp_windshield_mat.albedo_color = Color(0.56, 0.78, 0.88, 0.12)
	_fpp_windshield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fpp_windshield_mat.roughness = 0.08
	_fpp_windshield_mat.metallic = 0.12
	_fpp_windshield_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_fpp_windshield_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var ws_quad := QuadMesh.new()
	ws_quad.size = Vector2(2.18, 0.60)
	ws_quad.material = _fpp_windshield_mat
	var ws_mi := MeshInstance3D.new()
	ws_mi.name = "FppWindshieldGlass"
	ws_mi.mesh = ws_quad
	ws_mi.position = Vector3(0.0, 2.24, 3.555)
	ws_mi.rotation.y = PI
	ws_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ws_mi.visibility_range_end = 26.0
	_fpp_cabin_frame_root.add_child(ws_mi)


func _build_dynamic_cargo_bed() -> void:
	# Dynamic Cargo Bed Supplies (2 DC when loaded, 0 DC when empty; cast_shadow = OFF!)
	# Sits cleanly inside KamAZ cargo bed X[-0.98..+0.98], Y[1.40..2.74], Z[-3.52..+0.95]
	_cargo_bed_visual = Node3D.new()
	_cargo_bed_visual.name = "CargoBedVisual"
	_cargo_bed_visual.visible = false
	_visual_root.add_child(_cargo_bed_visual)

	var st_crates := SurfaceTool.new()
	st_crates.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_wood := Color(0.46, 0.34, 0.18)
	var c_wood_dark := Color(0.34, 0.24, 0.12)
	var c_ammo := Color(0.24, 0.32, 0.16)
	var c_med := Color(0.86, 0.88, 0.90)
	var c_med_red := Color(0.82, 0.16, 0.14)
	var c_water := Color(0.18, 0.44, 0.66)

	# Rear-most high-visibility stacked crates (immediately visible through open canopy rear at Z = -3.65!)
	_append_st_box(st_crates, Vector3(-0.46, 1.78, -3.02), Vector3(0.88, 0.72, 0.92), c_wood)
	_append_st_box(st_crates, Vector3( 0.46, 1.78, -3.02), Vector3(0.88, 0.72, 0.92), c_ammo)
	_append_st_box(st_crates, Vector3(-0.42, 2.38, -2.96), Vector3(0.82, 0.48, 0.84), c_med)
	_append_st_box(st_crates, Vector3(-0.42, 2.38, -3.39), Vector3(0.26, 0.08, 0.02), c_med_red)
	_append_st_box(st_crates, Vector3(-0.42, 2.38, -3.39), Vector3(0.08, 0.26, 0.02), c_med_red)
	_append_st_box(st_crates, Vector3( 0.44, 2.40, -2.98), Vector3(0.80, 0.52, 0.86), c_wood_dark)

	# Mid & forward supply pallets
	_append_st_box(st_crates, Vector3(-0.48, 1.84, -1.78), Vector3(0.90, 0.84, 1.24), c_ammo)
	_append_st_box(st_crates, Vector3( 0.48, 1.84, -1.78), Vector3(0.90, 0.84, 1.24), c_wood)
	_append_st_box(st_crates, Vector3( 0.00, 2.46, -1.72), Vector3(1.54, 0.46, 1.12), c_wood_dark)
	_append_st_box(st_crates, Vector3(-0.48, 1.82, -0.35), Vector3(0.92, 0.80, 1.32), c_water)
	_append_st_box(st_crates, Vector3( 0.48, 1.82, -0.35), Vector3(0.92, 0.80, 1.32), c_wood)
	_append_st_box(st_crates, Vector3( 0.00, 1.80,  0.65), Vector3(1.80, 0.76, 0.62), c_ammo)

	var crates_mesh := st_crates.commit()
	var crates_mat := StandardMaterial3D.new()
	crates_mat.vertex_color_use_as_albedo = true
	crates_mat.roughness = 0.82
	crates_mat.metallic = 0.06
	crates_mesh.surface_set_material(0, crates_mat)

	var crates_mi := MeshInstance3D.new()
	crates_mi.name = "CargoCratesMesh"
	crates_mi.mesh = crates_mesh
	crates_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crates_mi.visibility_range_end = 190.0
	_cargo_bed_visual.add_child(crates_mi)

	# Mesh 2 (1 DC): Draped khaki tarp & yellow-amber lashing straps across cargo stack
	var st_tarp := SurfaceTool.new()
	st_tarp.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_tarp := Color(0.42, 0.44, 0.28)
	var c_strap := Color(0.84, 0.64, 0.14)
	_append_st_box(st_tarp, Vector3(0.0, 2.68, -1.65), Vector3(1.76, 0.12, 3.20), c_tarp)
	for sz: float in [-3.22, -2.62, -1.78, -0.35]:
		_append_st_box(st_tarp, Vector3(0.0, 2.08, sz), Vector3(1.84, 0.06, 0.07), c_strap)
	_append_st_box(st_tarp, Vector3(0.0, 2.12, -3.49), Vector3(1.74, 0.07, 0.04), c_strap)

	var tarp_mesh := st_tarp.commit()
	var tarp_mat := StandardMaterial3D.new()
	tarp_mat.vertex_color_use_as_albedo = true
	tarp_mat.roughness = 0.88
	tarp_mesh.surface_set_material(0, tarp_mat)

	var tarp_mi := MeshInstance3D.new()
	tarp_mi.name = "CargoTarpMesh"
	tarp_mi.mesh = tarp_mesh
	tarp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tarp_mi.visibility_range_end = 190.0
	_cargo_bed_visual.add_child(tarp_mi)


func _build_lights_and_volumetric_beams() -> void:
	# Strictly 0 OmniLight3D / 0 SpotLight3D! Pure emissive lenses + 2 additive volumetric light cones
	_headlight_lens_mat = StandardMaterial3D.new()
	_headlight_lens_mat.albedo_color = Color(1.0, 0.98, 0.88)
	_headlight_lens_mat.emission_enabled = true
	_headlight_lens_mat.emission = Color(1.0, 0.95, 0.76)
	_headlight_lens_mat.emission_energy_multiplier = 0.22

	var hl_st := SurfaceTool.new()
	hl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-0.86, 0.86]:
		_append_st_box(hl_st, Vector3(sx, 0.99, 3.938), Vector3(0.24, 0.14, 0.025), Color.WHITE)
	var hl_mesh := hl_st.commit()
	hl_mesh.surface_set_material(0, _headlight_lens_mat)
	var hl_mi := MeshInstance3D.new()
	hl_mi.name = "HeadlightLenses"
	hl_mi.mesh = hl_mesh
	hl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(hl_mi)

	# 2 Additive Volumetric Headlight Cones projecting forward along +Z (18m reach)
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.95, 0.78, 0.25);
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
	for sx: float in [-0.86, 0.86]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.13
		cone.bottom_radius = 2.65
		cone.height = 18.0
		cone.radial_segments = 14
		cone.rings = 3
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = beam_mat
		var c_mi := MeshInstance3D.new()
		c_mi.mesh = cone
		c_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c_mi.position = Vector3(sx, 0.56, 3.94 + 9.0)
		c_mi.rotation.x = -PI * 0.5 + 0.048
		beams_root.add_child(c_mi)
	_headlight_beams = beams_root

	# Rear Emissive Brake & Tail Lights (-Z rear fascia, merged 1 DC)
	_brakelight_mat = StandardMaterial3D.new()
	_brakelight_mat.albedo_color = Color(0.85, 0.08, 0.06)
	_brakelight_mat.emission_enabled = true
	_brakelight_mat.emission = Color(1.0, 0.12, 0.08)
	_brakelight_mat.emission_energy_multiplier = 0.25

	var bl_st := SurfaceTool.new()
	bl_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sx: float in [-0.91, 0.91]:
		_append_st_box(bl_st, Vector3(sx, 1.02, -3.815), Vector3(0.28, 0.12, 0.03), Color.WHITE)
	var bl_mesh := bl_st.commit()
	bl_mesh.surface_set_material(0, _brakelight_mat)
	var bl_mi := MeshInstance3D.new()
	bl_mi.name = "RearBrakeLights"
	bl_mi.mesh = bl_mesh
	bl_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(bl_mi)

	# 3 Cab Roof Amber Clearance Marker LEDs (merged 1 DC, bright at night/storm)
	_marker_amber_mat = StandardMaterial3D.new()
	_marker_amber_mat.albedo_color = Color(0.98, 0.62, 0.10)
	_marker_amber_mat.emission_enabled = true
	_marker_amber_mat.emission = Color(1.0, 0.64, 0.10)
	_marker_amber_mat.emission_energy_multiplier = 0.25

	var mk_st := SurfaceTool.new()
	mk_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mx: float in [-0.36, 0.0, 0.36]:
		_append_st_box(mk_st, Vector3(mx, 2.75, 3.55), Vector3(0.08, 0.06, 0.08), Color.WHITE)
	var mk_mesh := mk_st.commit()
	mk_mesh.surface_set_material(0, _marker_amber_mat)
	var mk_mi := MeshInstance3D.new()
	mk_mi.name = "CabRoofMarkers"
	mk_mi.mesh = mk_mesh
	mk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual_root.add_child(mk_mi)


func _build_horn_sound_ring() -> void:
	var ring_shader := Shader.new()
	ring_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 ring_color : source_color = vec4(1.0, 0.80, 0.28, 0.85);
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
	cyl.height = 0.65
	cyl.radial_segments = 28
	cyl.cap_top = false
	cyl.cap_bottom = false
	cyl.material = _horn_ring_mat

	_horn_ring_mesh = MeshInstance3D.new()
	_horn_ring_mesh.name = "HornPulseRing"
	_horn_ring_mesh.mesh = cyl
	_horn_ring_mesh.position = Vector3(0.0, 1.05, 0.0)
	_horn_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_horn_ring_mesh.visible = false
	add_child(_horn_ring_mesh)


func _build_rear_wheel_particles() -> void:
	_rear_spray_mat = StandardMaterial3D.new()
	_rear_spray_mat.albedo_color = Color(0.84, 0.89, 0.94, 0.52)
	_rear_spray_mat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	_rear_spray_mat.vertex_color_use_as_albedo = true
	_rear_spray_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rear_spray_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rear_spray_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_rear_spray_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES

	_rear_spray_l = _create_wheel_spray_emitter("RearWheelSprayL", Vector3( 1.08, 0.30, -2.55))
	_rear_spray_r = _create_wheel_spray_emitter("RearWheelSprayR", Vector3(-1.08, 0.30, -2.55))


func _create_wheel_spray_emitter(node_name: String, local_pos: Vector3) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = node_name
	gp.position = local_pos
	gp.amount = 20
	gp.lifetime = 0.54
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-3.5, -1.0, -4.5), Vector3(7.0, 4.5, 9.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.20, 0.10, 0.22)
	pmat.direction = Vector3(0.0, 0.42, -0.90).normalized()
	pmat.spread = 22.0
	pmat.initial_velocity_min = 1.4
	pmat.initial_velocity_max = 3.2
	pmat.gravity = Vector3(0.0, -4.8, 0.0)
	pmat.scale_min = 0.28
	pmat.scale_max = 0.68
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.20, 0.72, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.80),
		Color(1.0, 1.0, 1.0, 0.34),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pmat.color_ramp = ramp_tex
	gp.process_material = pmat

	var q := QuadMesh.new()
	q.size = Vector2(0.48, 0.48)
	q.material = _rear_spray_mat
	gp.draw_pass_1 = q
	add_child(gp)
	return gp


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


func _is_on_paved_surface(px: float, pz: float) -> bool:
	if _is_on_pier_deck_surface(px, pz):
		return true
	# 1. Central Parade Plaza
	if px >= -58.0 and px <= 58.0 and pz >= -233.0 and pz <= -107.0:
		return true
	# 2. Airfield Runway, Apron, East Heavy Apron, Air Terminal P6 Forecourt, P6 Flare & N-S connectors
	if px >= -190.0 and px <= 190.0 and pz >= -358.0 and pz <= -246.0:
		return true
	if px >= 60.0 and px <= 172.0 and pz >= -311.0 and pz <= -280.0:
		return true
	if px >= 17.0 and px <= 31.0 and pz >= -255.5 and pz <= -231.5:
		return true
	if px >= 64.0 and px <= 88.0 and pz >= -246.0 and pz <= -234.0:
		return true
	if px >= 71.0 and px <= 81.0 and pz >= -235.0 and pz <= -232.5:
		return true
	if px >= 72.0 and px <= 80.0 and pz >= -260.0 and pz <= -246.0:
		return true
	# 2B. Oil & Gas & Aviation Blvd, Oil & Gas HQ Granite Apron, KamAZ Fuel Bay, Yard & East Sidewalk
	if px >= 56.5 and px <= 143.5 and pz >= -234.0 and pz <= -226.0:
		return true
	if px >= 114.5 and px <= 121.5 and pz >= -227.2 and pz <= -224.5:
		return true
	if px >= 125.5 and px <= 137.0 and pz >= -234.0 and pz <= -224.8:
		return true
	if px >= 107.0 and px <= 136.5 and pz >= -225.6 and pz <= -206.0:
		return true
	# 3. East-West Spine, East Bypass, Full East Ring (N & SE), Bastion-P SE Spur & Brigade 147 Flare
	if px >= -194.0 and px <= 78.0 and pz >= -201.0 and pz <= -191.0:
		return true
	if px >= 68.0 and px <= 144.0 and pz >= -180.0 and pz <= -171.0:
		return true
	if px >= 68.0 and px <= 78.0 and pz >= -194.0 and pz <= -171.0:
		return true
	if px >= 135.5 and px <= 143.5 and pz >= -234.0 and pz <= -149.2:
		return true
	if px >= 136.5 and px <= 144.5 and pz >= -150.2 and pz <= -137.5:
		return true
	if px >= 136.0 and px <= 207.5 and pz >= -150.2 and pz <= -147.0:
		return true
	if px >= 142.5 and px <= 218.5 and pz >= -199.0 and pz <= -185.0:
		return true
	if px >= 81.0 and px <= 106.0 and pz >= -197.0 and pz <= -178.0:
		return true
	if px >= -73.0 and px <= -56.0 and pz >= -233.0 and pz <= -215.0:
		return true
	# 3B. Military Technical Spurs to S-400 NW / S-400 NE + Connector/West Link & Defense Concrete Pads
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
	# 4. Residential Town Asphalt Roads, SW Promenade->Plaza, School, Cultural Plaza, Solar Connector & Clinic Yard
	if px >= -147.0 and px <= -137.0 and pz >= -232.0 and pz <= -147.0:
		return true
	if px >= -234.0 and px <= -56.5 and pz >= -149.5 and pz <= -142.0:
		return true
	if px >= -193.0 and px <= -175.0 and pz >= -205.0 and pz <= -187.0:
		return true
	# Expanded Primary & Middle School Courtyard (X[-170..-116], Z[-245..-227]) + Gate Approach
	if px >= -171.0 and px <= -115.0 and pz >= -246.0 and pz <= -220.0:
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
	# 5. Commander Residence Driveway & Courtyard
	if px >= 56.0 and px <= 135.0 and pz >= -141.0 and pz <= -112.0:
		return true
	# 6. Marine Brigade 147 Paved Base & Motor Pool
	if px >= 147.0 and px <= 248.0 and pz >= -247.0 and pz <= -149.0:
		return true
	return false


func _update_weather_grip_and_spray(delta: float) -> void:
	var rain_f: float = float(_game_state.rain_factor) if _game_state != null else 0.0
	var storm_f: float = float(_game_state.storm_factor) if _game_state != null else 0.0
	var wet: float = clampf(maxf(rain_f, storm_f), 0.0, 1.0)
	var target_slip := lerpf(3.40, 2.35, wet)
	if absf(_current_friction_slip - target_slip) > 0.005:
		_current_friction_slip = move_toward(_current_friction_slip, target_slip, delta * 1.4)
		if _wheel_fl != null:
			_wheel_fl.wheel_friction_slip = _current_friction_slip
		if _wheel_fr != null:
			_wheel_fr.wheel_friction_slip = _current_friction_slip
		if _wheel_ml != null:
			_wheel_ml.wheel_friction_slip = _current_friction_slip
		if _wheel_mr != null:
			_wheel_mr.wheel_friction_slip = _current_friction_slip
		if _wheel_rl != null:
			_wheel_rl.wheel_friction_slip = _current_friction_slip
		if _wheel_rr != null:
			_wheel_rr.wheel_friction_slip = _current_friction_slip

	var is_wet_spray := wet > 0.15 and _speed_kmh > 14.0
	var on_grass_sand := false
	if not is_wet_spray and _speed_kmh > 12.0:
		on_grass_sand = not _is_on_paved_surface(global_position.x, global_position.z)
	var emit_now := visible and (InteriorManager == null or not InteriorManager.is_in_interior()) and (is_wet_spray or on_grass_sand)
	if _rear_spray_mat != null:
		if is_wet_spray:
			_rear_spray_mat.albedo_color = Color(0.84, 0.90, 0.96, 0.54)
		else:
			_rear_spray_mat.albedo_color = Color(0.76, 0.68, 0.54, 0.38)
	var ratio := clampf((_speed_kmh - 10.0) / 28.0, 0.22, 1.0)
	var spd_scale := lerpf(0.8, 1.40, ratio)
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


func _physics_process(delta: float) -> void:
	# Watchdog: NaN/Inf, fell into sea, abnormal altitude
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

	# Lock RigidBody completely when hidden, inside interior, during cinematic intro, or forced park freeze
	if not visible or in_interior or in_cinematic or (_park_forced_freeze and not _is_controlled):
		if _ext_locked_freeze and freeze and (_nav_obstacle == null or not _nav_obstacle.avoidance_enabled):
			return
		if _nav_obstacle != null and _nav_obstacle.avoidance_enabled:
			_nav_obstacle.avoidance_enabled = false
		engine_force = 0.0
		brake = PARKED_BRAKE_FORCE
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

	# Watchdog: stuck on beach sand or shallow water (y < 2.0) outside pier deck surface > 2.5s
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

	# Watchdog: upside-down (up_dot < -0.5) at low speed for > 3.0s -> auto-rescue onto nearest safe road/pier
	var up_dot_wd := global_transform.basis.y.dot(Vector3.UP)
	if up_dot_wd < -0.5 and total_speed < 1.2:
		_inverted_stuck_timer += delta
		if _inverted_stuck_timer > INVERTED_STUCK_TIME_SEC:
			_recover_to_nearest_safe_road("lật xe")
			return
	else:
		_inverted_stuck_timer = 0.0

	# Parked / input-blocked state -> lock freeze = true when >= 4 wheels grounded & vertically stable > 0.65s
	if not _is_controlled or GameState.is_gameplay_input_blocked():
		if _rmb_looking and (not _is_controlled or GameState.is_gameplay_input_blocked()):
			_rmb_looking = false
			GameState.release_mouse_capture()
		engine_force = 0.0
		brake = PARKED_BRAKE_FORCE
		steering = move_toward(steering, 0.0, STEER_SPEED * delta)
		_steer_current = steering
		_is_braking_visual = false
		_is_reversing = false
		_gear_label = "P"
		if not _is_controlled:
			var upright_now := global_transform.basis.y.dot(Vector3.UP) > 0.96
			var cur_y := global_position.y
			if freeze:
				_prev_parked_y = cur_y
				if not upright_now:
					_parked_still_timer = 0.0
					freeze = false
					sleeping = false
			else:
				var wheels_in_contact := 0
				if _wheel_fl != null and _wheel_fl.is_in_contact():
					wheels_in_contact += 1
				if _wheel_fr != null and _wheel_fr.is_in_contact():
					wheels_in_contact += 1
				if _wheel_ml != null and _wheel_ml.is_in_contact():
					wheels_in_contact += 1
				if _wheel_mr != null and _wheel_mr.is_in_contact():
					wheels_in_contact += 1
				if _wheel_rl != null and _wheel_rl.is_in_contact():
					wheels_in_contact += 1
				if _wheel_rr != null and _wheel_rr.is_in_contact():
					wheels_in_contact += 1
				var vert_stable := absf(cur_y - _prev_parked_y) < 0.004
				_prev_parked_y = cur_y
				if (
					wheels_in_contact >= 4
					and upright_now
					and cur_y >= 2.0
					and horiz_speed < PARKED_FREEZE_SPEED_MPS
					and vert_stable
					and angular_velocity.length() < 0.14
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

	# Manual Player Driving (Dedicated Touch Pedals & Left/Right Steer + PC WASD/Arrows)
	_parked_still_timer = 0.0
	_prev_parked_y = global_position.y
	_park_forced_freeze = false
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

	# Speed-sensitive power steering (tight lock at low speed for Motor Pool/gates, planted at 45 km/h)
	var speed_steer_scale := lerpf(1.0, 0.54, clampf(horiz_speed / MAX_FORWARD_SPEED_MPS, 0.0, 1.0))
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
		if fwd_speed < -0.5:
			engine_force = 0.0
			brake = MAX_BRAKE_FORCE
			_is_braking_visual = true
			_gear_label = "B"
		else:
			brake = 0.0
			var speed_ratio := clampf(fwd_speed / MAX_FORWARD_SPEED_MPS, 0.0, 1.0)
			# Strong low-end diesel torque curve: full pull 0..25 km/h, smooth governor taper to 45 km/h
			var torque_curve := 1.0 - pow(speed_ratio, 1.35) * 0.94
			engine_force = throttle_in * MAX_ENGINE_FORCE * maxf(torque_curve, 0.0)
			if fwd_speed > MAX_FORWARD_SPEED_MPS:
				engine_force = 0.0
				brake = clampf((fwd_speed - MAX_FORWARD_SPEED_MPS) * 45.0, 10.0, 120.0)
			_gear_label = "D"
	elif throttle_in < -0.06:
		if fwd_speed > 0.7:
			engine_force = 0.0
			brake = MAX_BRAKE_FORCE * clampf(-throttle_in, 0.25, 1.0)
			_is_braking_visual = true
			_gear_label = "B"
		else:
			brake = 0.0
			var rev_ratio := clampf(-fwd_speed / MAX_REVERSE_SPEED_MPS, 0.0, 1.0)
			engine_force = throttle_in * REVERSE_ENGINE_FORCE * (1.0 - rev_ratio * 0.92)
			_is_braking_visual = true
			_is_reversing = true
			_gear_label = "R"
	else:
		engine_force = 0.0
		brake = 38.0 if horiz_speed > 0.35 else 140.0
		_gear_label = "N" if horiz_speed > 0.35 else "P"

	_apply_anti_flip_stabilizer()


func _apply_anti_flip_stabilizer() -> void:
	if freeze:
		return
	var up_vec := global_transform.basis.y
	var up_dot := up_vec.dot(Vector3.UP)
	if up_dot < -0.6:
		# Scaled for 6200 kg chassis: breaks 180-deg upside-down singularity cleanly
		var roll_axis := global_transform.basis.z
		if roll_axis.length_squared() < 0.001:
			roll_axis = Vector3.BACK
		else:
			roll_axis = roll_axis.normalized()
		apply_torque(roll_axis * 98000.0)
	elif up_dot < 0.86:
		var upright_torque := up_vec.cross(Vector3.UP) * 28000.0
		apply_torque(upright_torque)


func _update_curb_bump_feedback(delta: float) -> void:
	if _curb_bump_cd > 0.0:
		_curb_bump_cd = maxf(0.0, _curb_bump_cd - delta)
	_cam_bump_vel += (-_cam_bump_y * 120.0 - _cam_bump_vel * 16.0) * delta
	_cam_bump_y = clampf(_cam_bump_y + _cam_bump_vel * delta, -0.022, 0.022)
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

	if max_step > 0.05 and _speed_kmh > 3.5 and _curb_bump_cd <= 0.0:
		_curb_bump_cd = 0.28
		var intensity := clampf(max_step / 0.12, 0.45, 1.0)
		_cam_bump_vel += clampf(max_step * 1.9, 0.12, 0.28)
		if _is_controlled and AudioManager != null and AudioManager.has_method("play_curb_bump"):
			AudioManager.call("play_curb_bump", intensity)


func _process(delta: float) -> void:
	if _horn_cooldown_left > 0.0:
		_horn_cooldown_left = maxf(_horn_cooldown_left - delta, 0.0)
	var in_interior := _interior_frozen or (InteriorManager != null and InteriorManager.is_inside_interior)
	var in_cinematic := _intro_frozen or (GameState != null and GameState.cinematic_playing)
	if not visible or in_interior or in_cinematic:
		return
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

	# Animate rotating steering wheel around its column axis
	var steer_norm := clampf(_steer_current / MAX_STEER_RAD, -1.0, 1.0)
	if _steering_wheel != null:
		var wheel_turn := steer_norm * 3.2
		_steering_wheel.basis = _steering_base_basis * Basis(Vector3.UP, wheel_turn)

	_update_lights_state(false)

	# Animate expanding air horn acoustic pulse ring
	if _horn_ring_timer >= 0.0 and _horn_ring_mesh != null:
		_horn_ring_timer += delta
		var u := _horn_ring_timer / HORN_RING_DURATION
		if u >= 1.0:
			_horn_ring_timer = -1.0
			_horn_ring_mesh.visible = false
		else:
			var rad := lerpf(2.0, HORN_RADIUS, u)
			_horn_ring_mesh.scale = Vector3(rad, 1.0 + u * 0.45, rad)
			if _horn_ring_mat != null:
				_horn_ring_mat.set_shader_parameter("alpha_scale", (1.0 - u) * (1.0 - u))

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

	if want_lights != _lights_active or force_update:
		_lights_active = want_lights
		if _headlight_beams != null:
			_headlight_beams.visible = _lights_active
		if _headlight_lens_mat != null:
			_headlight_lens_mat.emission_energy_multiplier = 4.4 if _lights_active else 0.20
		if _marker_amber_mat != null:
			_marker_amber_mat.emission_energy_multiplier = 3.2 if _lights_active else 0.22

	if _brakelight_mat != null:
		if _is_braking_visual:
			_brakelight_mat.emission_energy_multiplier = 4.6
		elif _lights_active:
			_brakelight_mat.emission_energy_multiplier = 1.10
		else:
			_brakelight_mat.emission_energy_multiplier = 0.22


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
		_cabin_camera.position = CABIN_CAM_POS + Vector3(0.0, _cam_bump_y, 0.0)
		_cabin_camera.rotation = Vector3(_cabin_look_pitch, PI + _cabin_look_yaw, 0.0)
	else:
		if is_user_looking:
			_cam_idle_timer = 0.0
		else:
			_cam_idle_timer += delta
		var speed_mps := Vector2(linear_velocity.x, linear_velocity.z).length()
		var moving_or_steering := (absf(speed_mps) > 0.4) or (absf(_steer_current) > 0.04) or (absf(_touch_steer) > 0.04)
		if not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
			_cam_orbit_yaw = lerp_angle(_cam_orbit_yaw, 0.0, clampf(delta * 3.2, 0.0, 1.0))
			_cam_orbit_pitch = lerpf(_cam_orbit_pitch, -0.20, clampf(delta * 2.4, 0.0, 1.0))

		var target_pos := global_position + Vector3(0.0, CHASE_CAM_HEIGHT + _cam_bump_y * 0.75, 0.0)
		_camera_rig.global_position = _camera_rig.global_position.lerp(target_pos, clampf(delta * 10.5, 0.0, 1.0))

		var fwd := global_transform.basis.z
		var desired_yaw := atan2(fwd.x, fwd.z)
		_cam_rig_yaw = lerp_angle(_cam_rig_yaw, desired_yaw, clampf(delta * 5.0, 0.0, 1.0))
		_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI + _cam_orbit_yaw, 0.0)


func _find_nearest_safe_road_node(pos: Vector3) -> int:
	var ref_pos := pos if pos.is_finite() else SPAWN_POS
	var best_idx := 0
	var best_d2 := INF
	for i in range(SAFE_RECOVERY_NODES.size()):
		var np := SAFE_RECOVERY_NODES[i]
		var d2 := Vector2(np.x - ref_pos.x, np.z - ref_pos.z).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best_idx = i
	return best_idx


func _sample_ground_restore_y(x: float, loaded_y: float, z: float, fallback_min_y: float) -> float:
	var world := get_world_3d()
	if world != null:
		var space := world.direct_space_state
		if space != null:
			var ray_q := _disembark_ray_query
			if ray_q == null:
				ray_q = PhysicsRayQueryParameters3D.new()
				ray_q.collision_mask = 1
				if _ray_exclude.is_empty():
					_ray_exclude = [get_rid()]
				ray_q.exclude = _ray_exclude
				_disembark_ray_query = ray_q
			var start_y := maxf(loaded_y, 6.0) + 4.0
			ray_q.collision_mask = 1
			ray_q.from = Vector3(x, start_y, z)
			ray_q.to = Vector3(x, -2.0, z)
			var hit := space.intersect_ray(ray_q)
			if not hit.is_empty():
				var hit_pos: Vector3 = hit["position"] as Vector3
				var hit_norm: Vector3 = hit.get("normal", Vector3.UP) as Vector3
				if hit_pos.is_finite() and hit_pos.y > loaded_y + 1.5 and hit_pos.y > 4.2:
					ray_q.from = Vector3(x, loaded_y + 1.2, z)
					hit = space.intersect_ray(ray_q)
					if not hit.is_empty():
						hit_pos = hit["position"] as Vector3
						hit_norm = hit.get("normal", Vector3.UP) as Vector3
				if not hit.is_empty() and hit_pos.is_finite() and hit_pos.y >= 1.5 and hit_norm.y > 0.5:
					return maxf(loaded_y, hit_pos.y + 0.04)
	return maxf(loaded_y, fallback_min_y)


func _recover_to_nearest_safe_road(reason: String) -> void:
	var ref_pos := global_position if global_position.is_finite() else SPAWN_POS
	var safe_idx := _find_nearest_safe_road_node(ref_pos)
	var safe_node := SAFE_RECOVERY_NODES[safe_idx]
	# Align yaw strictly along the road/pier segment direction (choosing closest +/-PI direction except Bay 1)
	var seg_yaw := SAFE_RECOVERY_YAWS[safe_idx] if safe_idx < SAFE_RECOVERY_YAWS.size() else SPAWN_YAW
	var safe_yaw := seg_yaw
	if safe_idx != 0 and global_transform.basis.is_finite():
		var fwd := global_transform.basis.z
		if fwd.x * fwd.x + fwd.z * fwd.z > 0.01:
			var cur_yaw := atan2(fwd.x, fwd.z)
			var opp_yaw := wrapf(seg_yaw + PI, -PI, PI)
			if absf(angle_difference(cur_yaw, opp_yaw)) < absf(angle_difference(cur_yaw, seg_yaw)):
				safe_yaw = opp_yaw

	var in_interior := _interior_frozen or (InteriorManager != null and InteriorManager.is_inside_interior)
	freeze = false
	sleeping = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = PARKED_BRAKE_FORCE
	steering = 0.0
	_steer_current = 0.0
	_beach_stuck_timer = 0.0
	_inverted_stuck_timer = 0.0
	_parked_still_timer = 0.0

	var rec_y := _sample_ground_restore_y(safe_node.x, safe_node.y, safe_node.z, safe_node.y + 0.04)
	global_transform = Transform3D(
		Basis.from_euler(Vector3(0.0, safe_yaw, 0.0)),
		Vector3(safe_node.x, rec_y, safe_node.z)
	)
	_prev_parked_y = global_position.y
	visible = not in_interior
	if in_interior:
		freeze = true
	_cam_rig_yaw = safe_yaw
	_cam_orbit_yaw = 0.0
	if _camera_rig != null:
		_camera_rig.global_position = global_position + Vector3(0.0, CHASE_CAM_HEIGHT, 0.0)
	truck_recovered.emit(reason)


func _honk_horn() -> void:
	if _horn_cooldown_left > 0.0:
		return
	_horn_cooldown_left = HORN_COOLDOWN
	_horn_ring_timer = 0.0
	if _horn_ring_mesh != null:
		_horn_ring_mesh.visible = true
		_horn_ring_mesh.scale = Vector3(2.0, 1.0, 2.0)
	if _horn_ring_mat != null:
		_horn_ring_mat.set_shader_parameter("alpha_scale", 1.0)

	if AudioManager != null and AudioManager.has_method("play_truck_horn"):
		AudioManager.call("play_truck_horn")
	horn_honked.emit(global_position, HORN_RADIUS)
	var tree := get_tree()
	if tree != null:
		tree.call_group("island_npcs", "on_commander_horn", global_position, HORN_RADIUS)


func _apply_active_camera() -> void:
	var in_fpp := _is_controlled and _is_cabin_cam
	for mi in _glb_chassis_meshes:
		if mi != null and is_instance_valid(mi):
			mi.visible = not in_fpp
	if _cabin_interior_root != null and is_instance_valid(_cabin_interior_root):
		_cabin_interior_root.visible = in_fpp
	if _fpp_cabin_frame_root != null and is_instance_valid(_fpp_cabin_frame_root):
		_fpp_cabin_frame_root.visible = in_fpp
	if _cab_glass_mat != null:
		_cab_glass_mat.albedo_color = (
			Color(0.18, 0.30, 0.36, 0.12)
			if in_fpp
			else Color(0.12, 0.24, 0.32, 0.42)
		)
	if not _is_controlled:
		_follow_camera.current = false
		_cabin_camera.current = false
		return
	_follow_camera.current = not _is_cabin_cam
	_cabin_camera.current = _is_cabin_cam


func _find_safe_disembark_position() -> Vector3:
	if not global_position.is_finite():
		return SPAWN_POS + Vector3(0.0, 0.25, 4.8)
	# Local +Z-forward offsets: driver left (+X), passenger right (-X), mid-sides, rear (-Z), front (+Z) + diagonal fallbacks
	var candidates: Array[Vector3] = [
		Vector3( 2.45, 0.45,  2.55),
		Vector3(-2.45, 0.45,  2.55),
		Vector3( 2.55, 0.45,  0.00),
		Vector3(-2.55, 0.45,  0.00),
		Vector3( 0.00, 0.45, -4.95),
		Vector3( 0.00, 0.45,  5.10),
		Vector3( 2.75, 0.45, -3.40),
		Vector3(-2.75, 0.45, -3.40),
		Vector3( 2.75, 0.45,  4.20),
		Vector3(-2.75, 0.45,  4.20),
	]
	var space_state: PhysicsDirectSpaceState3D = null
	var world := get_world_3d()
	if world != null:
		space_state = world.direct_space_state

	var truck_mid := global_position + Vector3(0.0, 1.35, 0.0)
	var ray_q := _disembark_ray_query
	if space_state != null and ray_q == null:
		ray_q = PhysicsRayQueryParameters3D.new()
		ray_q.collision_mask = 1
		if _ray_exclude.is_empty():
			_ray_exclude = [get_rid()]
		ray_q.exclude = _ray_exclude
		_disembark_ray_query = ray_q

	# Run wall, ground, dry-land (y >= 1.5) & headroom raycasts on ALL disembark candidates
	for local_off in candidates:
		var world_pt := to_global(local_off)
		if space_state != null:
			ray_q.from = truck_mid
			ray_q.to = Vector3(world_pt.x, truck_mid.y, world_pt.z)
			if not space_state.intersect_ray(ray_q).is_empty():
				continue
			ray_q.from = Vector3(world_pt.x, global_position.y + 2.00, world_pt.z)
			ray_q.to = Vector3(world_pt.x, global_position.y - 3.00, world_pt.z)
			var hit := space_state.intersect_ray(ray_q)
			if not hit.is_empty():
				var hit_pos: Vector3 = hit["position"]
				var hit_norm: Vector3 = hit.get("normal", Vector3.UP)
				if hit_pos.is_finite() and hit_pos.y >= 1.5 and hit_norm.y > 0.65 and absf(hit_pos.y - global_position.y) <= 1.45:
					ray_q.from = hit_pos + Vector3(0.0, 0.25, 0.0)
					ray_q.to = hit_pos + Vector3(0.0, 1.95, 0.0)
					if space_state.intersect_ray(ray_q).is_empty():
						return Vector3(hit_pos.x, hit_pos.y + 0.18, hit_pos.z)
		else:
			var ground_y := 2.52
			if _ocean_physics != null and _ocean_physics.has_method("sample_truong_sa_terrain_y"):
				ground_y = float(_ocean_physics.call("sample_truong_sa_terrain_y", world_pt.x, world_pt.z))
			if ground_y >= 1.5:
				return Vector3(world_pt.x, maxf(ground_y, global_position.y) + 0.15, world_pt.z)

	# Secondary fallback: flat front/rear raycasts with strict wall, ground, dry-land (y >= 1.5) & headroom checks
	var fwd_flat := Vector3(global_transform.basis.z.x, 0.0, global_transform.basis.z.z)
	if fwd_flat.length_squared() > 0.001:
		fwd_flat = fwd_flat.normalized()
	else:
		fwd_flat = Vector3.LEFT
	if space_state != null:
		for signed_dist: float in [5.2, -5.2]:
			var probe_pt := global_position + fwd_flat * signed_dist
			ray_q.from = truck_mid
			ray_q.to = Vector3(probe_pt.x, truck_mid.y, probe_pt.z)
			if not space_state.intersect_ray(ray_q).is_empty():
				continue
			ray_q.from = Vector3(probe_pt.x, global_position.y + 2.40, probe_pt.z)
			ray_q.to = Vector3(probe_pt.x, global_position.y - 3.20, probe_pt.z)
			var f_hit := space_state.intersect_ray(ray_q)
			if not f_hit.is_empty():
				var f_pos: Vector3 = f_hit["position"]
				var f_norm: Vector3 = f_hit.get("normal", Vector3.UP)
				if f_pos.is_finite() and f_pos.y >= 1.5 and f_norm.y > 0.65:
					ray_q.from = f_pos + Vector3(0.0, 0.25, 0.0)
					ray_q.to = f_pos + Vector3(0.0, 1.95, 0.0)
					if space_state.intersect_ray(ray_q).is_empty():
						return Vector3(f_pos.x, f_pos.y + 0.18, f_pos.z)

		# Cab roof fallback ONLY when truck is upright on dry land (y >= 1.5) & roof headroom is clear!
		if global_position.y >= 1.5 and global_transform.basis.y.y > 0.65:
			var roof_pt := global_position + fwd_flat * 1.40 + Vector3(0.0, 3.05, 0.0)
			if roof_pt.is_finite():
				ray_q.from = roof_pt + Vector3(0.0, 0.15, 0.0)
				ray_q.to = roof_pt + Vector3(0.0, 1.85, 0.0)
				if space_state.intersect_ray(ray_q).is_empty():
					return roof_pt

	# Final guaranteed dry-land fallback: nearest safe paved road/pier anchor (never drops into water or walls!)
	var safe_idx := _find_nearest_safe_road_node(global_position)
	var safe_node := SAFE_RECOVERY_NODES[safe_idx]
	var safe_y := _sample_ground_restore_y(safe_node.x, safe_node.y, safe_node.z, maxf(safe_node.y, 1.65))
	return Vector3(safe_node.x, maxf(safe_y, 1.65) + 0.18, safe_node.z)


func _execute_default_cargo_op() -> void:
	if IslandCommandManager == null or not IslandCommandManager.has_method("check_truck_logistics_zone"):
		return
	var zone_v: Variant = IslandCommandManager.call("check_truck_logistics_zone", global_position)
	if not (zone_v is Dictionary):
		return
	var zone := zone_v as Dictionary
	var can_load := bool(zone.get("can_load", false))
	var can_unload := bool(zone.get("can_unload", false))
	if can_load and IslandCommandManager.has_method("complete_logistics_pickup"):
		var res_v: Variant = IslandCommandManager.call("complete_logistics_pickup")
		var cargo_lbl := ""
		if res_v is Dictionary:
			cargo_lbl = str((res_v as Dictionary).get("cargo_label", ""))
		if cargo_lbl.is_empty():
			var m_v: Variant = zone.get("mission", {})
			if m_v is Dictionary:
				cargo_lbl = str((m_v as Dictionary).get("cargo_label", "Hàng Hậu Cần"))
		set_cargo_visual_loaded(true, cargo_lbl)
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", false)
	elif can_unload and IslandCommandManager.has_method("complete_logistics_dropoff"):
		IslandCommandManager.call("complete_logistics_dropoff")
		set_cargo_visual_loaded(false, "")
		if AudioManager != null and AudioManager.has_method("play_door_sound"):
			AudioManager.call("play_door_sound", true)


# ==============================================================================
# ANTI-LOSS FREEZE, CARGO BED & SAVE/LOAD PUBLIC API
# ==============================================================================

func set_intro_freeze(frozen: bool) -> void:
	_intro_frozen = frozen
	if frozen:
		engine_force = 0.0
		brake = PARKED_BRAKE_FORCE
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		_ext_locked_freeze = true
		freeze = true
	elif not _interior_frozen and not _park_forced_freeze:
		_parked_still_timer = 0.0
		_prev_parked_y = global_position.y
		_ext_locked_freeze = false
		freeze = false
		sleeping = false


func set_interior_freeze(frozen: bool) -> void:
	_interior_frozen = frozen
	if frozen:
		engine_force = 0.0
		brake = PARKED_BRAKE_FORCE
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		_ext_locked_freeze = true
		freeze = true
	elif not _intro_frozen and not _park_forced_freeze:
		_parked_still_timer = 0.0
		_prev_parked_y = global_position.y
		_ext_locked_freeze = false
		freeze = false
		sleeping = false


func force_park_freeze(frozen: bool = true) -> void:
	_park_forced_freeze = frozen
	if frozen:
		engine_force = 0.0
		brake = PARKED_BRAKE_FORCE
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		freeze = true
		_parked_still_timer = PARKED_FREEZE_DELAY_SEC
	else:
		_parked_still_timer = 0.0
		if visible and not _intro_frozen and not _interior_frozen:
			freeze = false
			sleeping = false


func set_cargo_visual_loaded(loaded: bool, label: String = "") -> void:
	_cargo_loaded = loaded
	_cargo_label = label if loaded else ""
	if _cargo_bed_visual != null:
		_cargo_bed_visual.visible = _cargo_loaded
	cargo_state_changed.emit(_cargo_loaded, _cargo_label)


func is_cargo_loaded() -> bool:
	return _cargo_loaded


func get_cargo_label() -> String:
	return _cargo_label


func is_player_driving() -> bool:
	return _is_controlled


func get_speed_kmh() -> float:
	return _speed_kmh


func get_safe_fast_travel_pos() -> Vector3:
	return _find_safe_disembark_position()


func reset_to_spawn() -> void:
	freeze = false
	sleeping = false
	_park_forced_freeze = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = PARKED_BRAKE_FORCE
	steering = 0.0
	_steer_current = 0.0
	_beach_stuck_timer = 0.0
	_inverted_stuck_timer = 0.0
	_parked_still_timer = 0.0
	global_transform = Transform3D(
		Basis.from_euler(Vector3(0.0, SPAWN_YAW, 0.0)),
		RESET_POS
	)
	_prev_parked_y = global_position.y
	_cam_rig_yaw = SPAWN_YAW
	_cam_orbit_yaw = 0.0
	if _camera_rig != null:
		_camera_rig.global_position = RESET_POS + Vector3(0.0, CHASE_CAM_HEIGHT, 0.0)


func export_save_dict() -> Dictionary:
	var pos := global_position
	var yaw := global_rotation.y
	if not pos.is_finite() or pos.y < 1.5 or pos.y > 16.0:
		pos = SPAWN_POS
		yaw = SPAWN_YAW
	elif not is_finite(yaw):
		yaw = SPAWN_YAW
	return {
		"pos": [pos.x, pos.y, pos.z],
		"yaw": yaw,
		"lights_override": _lights_override,
		"headlights": _lights_override == 1,
		"cargo_loaded": _cargo_loaded,
		"cargo_label": _cargo_label,
	}


func import_save_dict(d: Dictionary) -> void:
	if d.is_empty():
		reset_to_spawn()
		set_cargo_visual_loaded(false, "")
		return

	var target_pos := SPAWN_POS
	var pos_v: Variant = d.get("pos", null)
	if pos_v is Array and (pos_v as Array).size() >= 3:
		var pa := pos_v as Array
		var cand := Vector3(float(pa[0]), float(pa[1]), float(pa[2]))
		if cand.is_finite() and cand.y >= 1.6 and cand.y <= 14.0 and absf(cand.x) <= 500.0 and absf(cand.z) <= 500.0:
			var safe_y := _sample_ground_restore_y(cand.x, cand.y, cand.z, 2.60)
			target_pos = Vector3(cand.x, safe_y, cand.z)

	var target_yaw := float(d.get("yaw", SPAWN_YAW))
	if not is_finite(target_yaw):
		target_yaw = SPAWN_YAW

	freeze = false
	sleeping = false
	_park_forced_freeze = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = PARKED_BRAKE_FORCE
	steering = 0.0
	_steer_current = 0.0
	_beach_stuck_timer = 0.0
	_inverted_stuck_timer = 0.0
	_parked_still_timer = 0.0

	global_transform = Transform3D(
		Basis.from_euler(Vector3(0.0, target_yaw, 0.0)),
		target_pos
	)
	_prev_parked_y = global_position.y
	_cam_rig_yaw = target_yaw
	_cam_orbit_yaw = 0.0
	if _camera_rig != null:
		_camera_rig.global_position = target_pos + Vector3(0.0, CHASE_CAM_HEIGHT, 0.0)

	if d.has("lights_override"):
		_lights_override = clampi(int(d["lights_override"]), -1, 1)
	elif d.has("headlights"):
		var auto_night := false
		if _game_state != null:
			var nf: float = float(_game_state.get("night_factor"))
			var sf: float = float(_game_state.get("storm_factor"))
			auto_night = (nf > 0.35 or sf > 0.45)
		_lights_override = 1 if (bool(d["headlights"]) and not auto_night) else -1
	else:
		_lights_override = -1
	_update_lights_state(true)

	var loaded := bool(d.get("cargo_loaded", false))
	var label := str(d.get("cargo_label", ""))
	set_cargo_visual_loaded(loaded, label)


# ==============================================================================
# SHARED VEHICLE CONTRACT (group "interactable_vehicles", VehicleHUD "truck")
# ==============================================================================

func get_vehicle_hud_kind() -> String:
	return "truck"


func get_interact_prompt() -> String:
	if _cargo_loaded and not _cargo_label.is_empty():
		return "[E] Lái Xe Tải KamAZ-65224 (%s)" % _cargo_label
	return "[E] Lái Xe Tải KamAZ-65224 6x6"


func get_interaction_prompt() -> String:
	return get_interact_prompt()


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.45, 0.0)


func get_interact_radius() -> float:
	return interact_radius


func is_player_in_boarding_zone(player_pos: Vector3) -> bool:
	if not visible or not player_pos.is_finite():
		return false
	var lp := to_local(player_pos)
	return absf(lp.x) <= 3.6 and lp.z >= -4.8 and lp.z <= 5.2 and lp.y >= -1.2 and lp.y <= 3.8


func get_boarding_distance_sq(player_pos: Vector3) -> float:
	return player_pos.distance_squared_to(get_interact_world_pos())


func enter_vehicle(player: Node3D) -> void:
	_driver_player = player
	_is_controlled = true
	_is_cabin_cam = false
	_action_buttons[1]["label"] = "Cabin (V)"
	_park_forced_freeze = false
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = -0.20
	_cabin_look_yaw = 0.0
	_cabin_look_pitch = -0.04
	_cam_idle_timer = 0.0
	_parked_still_timer = 0.0
	brake = 0.0
	freeze = false
	sleeping = false

	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()

	var fwd := global_transform.basis.z
	_cam_rig_yaw = atan2(fwd.x, fwd.z)
	_camera_rig.global_position = global_position + Vector3(0.0, CHASE_CAM_HEIGHT, 0.0)
	_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI, 0.0)
	_apply_active_camera()


func exit_vehicle() -> Vector3:
	var disembark_pos := _find_safe_disembark_position()
	_is_controlled = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_driver_player = null
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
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
			_cabin_look_pitch = clampf(_cabin_look_pitch - look_delta.y * 0.0038, -0.42, 0.36)
		else:
			_cam_orbit_yaw = wrapf(_cam_orbit_yaw - look_delta.x * 0.0052, -PI, PI)
			_cam_orbit_pitch = clampf(_cam_orbit_pitch - look_delta.y * 0.0040, -0.64, 0.14)


func set_touch_pedal(gas: float, brake_in: float) -> void:
	_touch_gas_pedal = clampf(gas, 0.0, 1.0)
	_touch_brake_pedal = clampf(brake_in, 0.0, 1.0)


func set_touch_steer(steer_x: float) -> void:
	_touch_steer = clampf(steer_x, -1.0, 1.0)


func set_touch_controls(steer: float, gas: float, brake_in: float, look_delta: Vector2 = Vector2.ZERO) -> void:
	set_touch_steer(steer)
	set_touch_pedal(gas, brake_in)
	if look_delta.length_squared() > 0.0001:
		set_touch_input(_touch_move, look_delta)


func get_hud_telemetry() -> String:
	var light_tag := " · ĐÈN" if _lights_active else ""
	var cargo_tag := (" · HÀNG: %s" % _cargo_label) if (_cargo_loaded and not _cargo_label.is_empty()) else (" · CÓ HÀNG" if _cargo_loaded else " · THÙNG TRỐNG")
	return "KamAZ-65224 6x6 · %d km/h · %s%s%s" % [int(round(_speed_kmh)), _gear_label, light_tag, cargo_tag]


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
		"cargo_op":
			if cargo_op_requested.get_connections().size() > 0:
				cargo_op_requested.emit(self)
			else:
				_execute_default_cargo_op()
