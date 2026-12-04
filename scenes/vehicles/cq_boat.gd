extends Node3D
class_name CQBoat

## Xuong CQ-01 High-Speed Naval Patrol RIB Craft (Metal iOS 60 FPS)
## - Moored cleanly at (106.0, 0.0, -17.6) with bow facing open NE (+X/-Z, yaw = -PI/4)
## - High-detail CQ01_Boat.glb V-hull + continuous RIB collar + transparent glass cabin
## - Emissive cyan dashboard gauges, rotating mini-radar bar, flashing blue beacon (0 dynamic lights!)
## - Articulated twin outboard engines pivoting with steering + spinning 3-blade propellers
## - Exact 6-wave Gerstner buoyancy + dynamic foam wake + GameState.aux_* Kelvin V-wake telemetry
## - Smooth obstacle avoidance keeping clear of Truong Sa island, piers, breakwaters & DK1 pilings

signal boat_announcement(msg: String)
signal gps_pin_needed()

const BERTH_POS := Vector3(106.0, 0.0, -17.6)
const BERTH_YAW: float = -PI * 0.25
const PIER_INTERACT_POS := Vector3(106.0, 2.85, -9.5)
const PIER_EXIT_POS := Vector3(106.0, 3.05, -7.5)
const DK1_CENTER := Vector2(1555.0, 1315.0)
const MAX_FORWARD_MPS: float = 18.5  # ~36 knots planing speed
const MAX_REVERSE_MPS: float = 5.5
const MPS_TO_KNOTS: float = 1.94384

var _is_controlling: bool = false
var _player_ref: Node3D = null
var _camera_mode: int = 0  # 0 = 3rd-person chase, 1 = 1st-person cabin helm
var _beacon_enabled: bool = true
var _auto_docking: bool = false
var _gps_autopilot: bool = false
var _gps_route: Array[Vector2] = []
var _gps_wp_idx: int = 0
var _gps_target_label: String = ""
var _dock_route: Array[Vector2] = []
var _dock_wp_idx: int = 0

var _yaw: float = BERTH_YAW
var _speed_mps: float = 0.0
var _steer_angle: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _head_sea_chop: float = 0.0
var _prop_spin_rad: float = 0.0
var _anim_t: float = 0.0

var _touch_move: Vector2 = Vector2.ZERO
var _touch_steer: float = 0.0
var _touch_gas_pedal: float = 0.0
var _touch_brake_pedal: float = 0.0
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.18
var _cam_idle_timer: float = 0.0
var _cam_follow_yaw: float = BERTH_YAW
var _rmb_looking: bool = false

var _hull_root: Node3D = null
var _hull_collider: CollisionShape3D = null
var _game_state: Node = null
var _ocean_physics: Node = null
var _radar_bar: Node3D = null
var _beacon_mat: StandardMaterial3D = null
var _beacon_halo: MeshInstance3D = null
var _port_engine: Node3D = null
var _stbd_engine: Node3D = null
var _port_prop: Node3D = null
var _stbd_prop: Node3D = null
var _wake_root: Node3D = null
var _wake_mat: StandardMaterial3D = null
var _bow_spray_l: MeshInstance3D = null
var _bow_spray_r: MeshInstance3D = null
var _bow_spray_particles_l: GPUParticles3D = null
var _bow_spray_particles_r: GPUParticles3D = null
var _dash_gauge_mat: StandardMaterial3D = null

var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _cabin_cam: Camera3D = null

# Preallocated reusable action button list (zero allocations)
var _action_buttons: Array[Dictionary] = [
	{"id": "cam", "label": "Góc nhìn"},
	{"id": "gps_auto", "label": "Chạy GPS"},
	{"id": "dock", "label": "Neo Cảng"},
	{"id": "beacon", "label": "Đèn"},
]


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	add_to_group("interactable_vehicles")
	global_position = BERTH_POS
	_yaw = BERTH_YAW
	rotation = Vector3(0.0, _yaw, 0.0)

	_build_hull_and_parts()
	_build_cameras()
	_sync_buoyancy_and_wake(0.016)


func _build_hull_and_parts() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "HullVisual"
	add_child(_hull_root)

	# Basic boat hull collider when moored/unoccupied (disabled while controlled!)
	var hull_body := StaticBody3D.new()
	hull_body.name = "CQ01HullCollider"
	hull_body.collision_layer = 1
	hull_body.collision_mask = 0
	hull_body.position = Vector3(0.0, 0.85, 0.2)
	var hull_col := CollisionShape3D.new()
	var hull_box := BoxShape3D.new()
	hull_box.size = Vector3(3.1, 2.0, 9.2)
	hull_col.shape = hull_box
	hull_body.add_child(hull_col)
	_hull_root.add_child(hull_body)
	_hull_collider = hull_col

	# 1. Load Blender PBR CQ01_Boat.glb (uncompressed, single multi-material mesh, bow = -Z)
	var glb_path := "res://assets/models/CQ01_Boat.glb"
	var loaded_glb := false
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "CQ01Model"
				_hull_root.add_child(inst)
				_configure_metal_meshes(inst)
				loaded_glb = true

	if not loaded_glb:
		_build_fallback_hull()

	# 2. Live Emissive Cyan Dashboard Gauges inside transparent glass cabin (0 OmniLights!)
	_dash_gauge_mat = StandardMaterial3D.new()
	_dash_gauge_mat.albedo_color = Color(0.10, 0.92, 1.0)
	_dash_gauge_mat.emission_enabled = true
	_dash_gauge_mat.emission = Color(0.12, 0.94, 1.0)
	_dash_gauge_mat.emission_energy_multiplier = 2.6
	_dash_gauge_mat.roughness = 0.25

	var dash_panel := Node3D.new()
	dash_panel.name = "CabinDashGauges"
	dash_panel.position = Vector3(0.0, 1.37, -0.64)
	dash_panel.rotation.x = -0.42
	_hull_root.add_child(dash_panel)

	var mfd_mesh := BoxMesh.new()
	mfd_mesh.size = Vector3(0.36, 0.20, 0.03)
	mfd_mesh.material = _dash_gauge_mat
	var mfd_l := MeshInstance3D.new()
	mfd_l.mesh = mfd_mesh
	mfd_l.position = Vector3(-0.34, 0.0, 0.0)
	mfd_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dash_panel.add_child(mfd_l)

	var gauge_mesh := CylinderMesh.new()
	gauge_mesh.top_radius = 0.075
	gauge_mesh.bottom_radius = 0.075
	gauge_mesh.height = 0.025
	gauge_mesh.radial_segments = 12
	gauge_mesh.material = _dash_gauge_mat
	for gx in [0.18, 0.36, 0.52]:
		var gmi := MeshInstance3D.new()
		gmi.mesh = gauge_mesh
		gmi.position = Vector3(gx, 0.02, 0.0)
		gmi.rotation.x = PI * 0.5
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dash_panel.add_child(gmi)

	# 3. Rotating Mini-Radar Bar on Radar Arch Pedestal (0, 2.86, +1.32)
	_radar_bar = Node3D.new()
	_radar_bar.name = "MiniRadarSpinner"
	_radar_bar.position = Vector3(0.0, 2.86, 1.32)
	_hull_root.add_child(_radar_bar)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	WorldBuilderUtils.add_box(_radar_bar, Vector3(0.0, 0.0, 0.0), Vector3(0.92, 0.08, 0.14), m_white, false, false)
	WorldBuilderUtils.add_box(_radar_bar, Vector3(0.0, 0.0, 0.0), Vector3(0.20, 0.12, 0.18), m_navy, false, false)

	# 4. Flashing Blue Naval Patrol Beacon on Cabin Roof (emissive + additive glow shell, 0 lights!)
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(0.12, 0.52, 1.0)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(0.15, 0.62, 1.0)
	_beacon_mat.emission_energy_multiplier = 3.8
	_beacon_mat.roughness = 0.20

	var beacon_base := Node3D.new()
	beacon_base.name = "PatrolBeacon"
	beacon_base.position = Vector3(0.0, 2.22, -0.35)
	_hull_root.add_child(beacon_base)
	WorldBuilderUtils.add_cylinder(beacon_base, Vector3(0.0, 0.0, 0.0), 0.11, 0.13, 0.10, m_navy, false, false, 10)
	WorldBuilderUtils.add_cylinder(beacon_base, Vector3(0.0, 0.13, 0.0), 0.095, 0.105, 0.18, _beacon_mat, false, false, 12)

	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = 0.36
	halo_mesh.height = 0.72
	halo_mesh.radial_segments = 12
	halo_mesh.rings = 6
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(0.18, 0.65, 1.0, 0.32)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo_mesh.material = halo_mat
	_beacon_halo = MeshInstance3D.new()
	_beacon_halo.mesh = halo_mesh
	_beacon_halo.position = Vector3(0.0, 0.14, 0.0)
	_beacon_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon_base.add_child(_beacon_halo)

	# Port (Red), Starboard (Green), and Masthead (White) nav light beads
	WorldBuilderUtils.add_box(_hull_root, Vector3(-0.98, 2.10, -0.55), Vector3(0.10, 0.10, 0.16), WorldBuilderUtils.get_mat("beacon_red"), false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3( 0.98, 2.10, -0.55), Vector3(0.10, 0.10, 0.16), WorldBuilderUtils.get_mat("beacon_green"), false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3( 0.00, 2.98,  1.32), Vector3(0.09, 0.12, 0.09), WorldBuilderUtils.get_mat("beacon_white"), false, false)

	# 5. Articulated Twin Outboard Engines with Steering Pivot & Spinning 3-Blade Propellers
	var port_pair := _build_outboard_engine("OutboardPort", Vector3(-0.54, 0.56, 4.46))
	_port_engine = port_pair[0]
	_port_prop = port_pair[1]
	var stbd_pair := _build_outboard_engine("OutboardStbd", Vector3( 0.54, 0.56, 4.46))
	_stbd_engine = stbd_pair[0]
	_stbd_prop = stbd_pair[1]

	# 6. Dynamic Speed-Scaled Surface Foam Wake & Bow Spray Ribbons (zero dynamic alloc!)
	_build_dynamic_wake_meshes()


func _build_outboard_engine(node_name: String, mount_pos: Vector3) -> Array[Node3D]:
	var pivot := Node3D.new()
	pivot.name = node_name
	pivot.position = mount_pos
	_hull_root.add_child(pivot)

	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("stainless")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")

	# Transom clamp bracket
	WorldBuilderUtils.add_box(pivot, Vector3(0.0, 0.12, -0.06), Vector3(0.24, 0.34, 0.18), m_steel, false, false)
	# Sleek contoured powerhead cowling (250HP naval outboard style)
	WorldBuilderUtils.add_box(pivot, Vector3(0.0, 0.34, 0.22), Vector3(0.42, 0.56, 0.68), m_dark, false, false)
	WorldBuilderUtils.add_box(pivot, Vector3(0.0, 0.42, 0.24), Vector3(0.44, 0.09, 0.58), m_red, false, false)
	# Mid-leg shaft housing + anti-ventilation cavitation plate + lower torpedo gearcase + skeg
	WorldBuilderUtils.add_box(pivot, Vector3(0.0, -0.26, 0.14), Vector3(0.18, 0.72, 0.30), m_dark, false, false)
	WorldBuilderUtils.add_box(pivot, Vector3(0.0, -0.58, 0.18), Vector3(0.36, 0.05, 0.46), m_dark, false, false)
	var gear := WorldBuilderUtils.add_cylinder(pivot, Vector3(0.0, -0.78, 0.16), 0.085, 0.075, 0.52, m_dark, false, false, 10)
	gear.rotation.x = PI * 0.5
	WorldBuilderUtils.add_box(pivot, Vector3(0.0, -0.94, 0.18), Vector3(0.04, 0.24, 0.26), m_dark, false, false)

	# 3-Blade Stainless Spinning Propeller at aft end of gearcase
	var prop := Node3D.new()
	prop.name = node_name + "_Propeller"
	prop.position = Vector3(0.0, -0.78, 0.44)
	pivot.add_child(prop)
	var hub := WorldBuilderUtils.add_cylinder(prop, Vector3.ZERO, 0.045, 0.055, 0.14, m_steel, false, false, 8)
	hub.rotation.x = PI * 0.5
	for bi in range(3):
		var a := (float(bi) / 3.0) * TAU
		var blade_holder := Node3D.new()
		blade_holder.rotation.z = a
		prop.add_child(blade_holder)
		var blade := WorldBuilderUtils.add_box(blade_holder, Vector3(0.0, 0.14, 0.0), Vector3(0.09, 0.22, 0.02), m_steel, false, false)
		blade.rotation.y = 0.42

	return [pivot, prop]


func _build_dynamic_wake_meshes() -> void:
	_wake_root = Node3D.new()
	_wake_root.name = "DynamicFoamWake"
	_wake_root.position = Vector3(0.0, 0.0, 3.8)
	add_child(_wake_root)

	_wake_mat = StandardMaterial3D.new()
	_wake_mat.albedo_color = Color(0.96, 0.99, 1.0, 0.0)
	_wake_mat.albedo_texture = WorldBuilderUtils.load_tex("wake_v_foam.png")
	_wake_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_wake_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_wake_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wake_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_wake_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# Soft feathery alpha-textured Kelvin V-wake + propeller wash (pivoted at stern for smooth turn curve!)
	var wake_mesh := PlaneMesh.new()
	wake_mesh.size = Vector2(10.5, 22.0)
	wake_mesh.material = _wake_mat
	var wake_v := MeshInstance3D.new()
	wake_v.mesh = wake_mesh
	wake_v.position = Vector3(0.0, 0.09, 10.7)
	wake_v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wake_root.add_child(wake_v)

	# Dynamic bow spray sheets flaring off the chine at speed (soft lacy foam texture!)
	var spray_mesh := QuadMesh.new()
	spray_mesh.size = Vector2(2.6, 0.95)
	spray_mesh.material = _wake_mat

	_bow_spray_l = MeshInstance3D.new()
	_bow_spray_l.mesh = spray_mesh
	_bow_spray_l.position = Vector3(-1.55, 0.42, -2.55)
	_bow_spray_l.rotation = Vector3(0.25, -1.18, 0.35)
	_bow_spray_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(_bow_spray_l)

	_bow_spray_r = MeshInstance3D.new()
	_bow_spray_r.mesh = spray_mesh
	_bow_spray_r.position = Vector3(1.55, 0.42, -2.55)
	_bow_spray_r.rotation = Vector3(0.25, 1.18, -0.35)
	_bow_spray_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hull_root.add_child(_bow_spray_r)

	# V3.0 Wave 4 Bow Foam Spray GPUParticles3D (30 + 30 = 60 <= 64 particles total, Metal iOS 60 FPS safe!)
	_bow_spray_particles_l = _create_bow_spray_emitter("BowSprayParticlesL", Vector3(-1.35, 0.42, -3.15), -1.0)
	_bow_spray_particles_r = _create_bow_spray_emitter("BowSprayParticlesR", Vector3( 1.35, 0.42, -3.15),  1.0)


func _create_bow_spray_emitter(node_name: String, local_pos: Vector3, side_sign: float) -> GPUParticles3D:
	var gp := GPUParticles3D.new()
	gp.name = node_name
	gp.position = local_pos
	gp.amount = 30
	gp.lifetime = 0.65
	gp.emitting = false
	gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gp.visibility_aabb = AABB(Vector3(-4.5, -2.0, -4.5), Vector3(9.0, 6.0, 9.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(0.18, 0.12, 0.65)
	pmat.direction = Vector3(side_sign * 0.85, 0.72, 0.42).normalized()
	pmat.spread = 22.0
	pmat.initial_velocity_min = 2.6
	pmat.initial_velocity_max = 5.4
	pmat.gravity = Vector3(0.0, -9.2, 0.0)
	pmat.scale_min = 0.28
	pmat.scale_max = 0.72
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.72, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.85),
		Color(0.96, 0.99, 1.0, 0.42),
		Color(0.94, 0.98, 1.0, 0.0),
	])
	var ramp_tex := GradientTexture1D.new()
	ramp_tex.gradient = ramp
	pmat.color_ramp = ramp_tex
	gp.process_material = pmat

	var q := QuadMesh.new()
	q.size = Vector2(0.55, 0.55)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.98, 1.0, 0.72)
	smat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = smat
	gp.draw_pass_1 = q
	_hull_root.add_child(gp)
	return gp


func _exit_tree() -> void:
	if _bow_spray_particles_l != null:
		_bow_spray_particles_l.emitting = false
	if _bow_spray_particles_r != null:
		_bow_spray_particles_r.emitting = false


func _build_fallback_hull() -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 0.35, 0.0), Vector3(2.8, 0.9, 8.6), m_white, false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 0.72, -0.2), Vector3(3.15, 0.42, 9.2), m_rubber, false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 0.52, -2.4), Vector3(2.88, 0.22, 1.2), m_red, false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 1.48, 0.2), Vector3(1.9, 1.2, 2.7), m_navy, false, false)


func _configure_metal_meshes(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = 340.0
			mi.visibility_range_end_margin = 35.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		for child in node.get_children():
			stack.push_back(child)


func _build_cameras() -> void:
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "ChaseCamPivot"
	_chase_pivot.position = Vector3(0.0, 2.6, 0.0)
	add_child(_chase_pivot)

	_chase_cam = Camera3D.new()
	_chase_cam.name = "ChaseCamera"
	_chase_cam.fov = 68.0
	_chase_cam.far = 9000.0
	_chase_cam.position = Vector3(0.0, 3.6, 12.8)
	_chase_cam.rotation.x = -0.18
	_chase_pivot.add_child(_chase_cam)

	_cabin_cam = Camera3D.new()
	_cabin_cam.name = "CabinHelmCamera"
	_cabin_cam.fov = 74.0
	_cabin_cam.far = 9000.0
	_cabin_cam.position = Vector3(0.32, 1.66, 0.12)
	_hull_root.add_child(_cabin_cam)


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
	if not _is_controlling or GameState.is_gameplay_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			trigger_action("cam")
		elif event.keycode == KEY_L:
			trigger_action("beacon")


func _physics_process(delta: float) -> void:
	_anim_t += delta
	var throttle := 0.0
	var steer_in := 0.0

	if _is_controlling and not GameState.is_gameplay_input_blocked():
		var kb_fwd := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
			- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var kb_steer := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var pedal_thr := clampf(_touch_gas_pedal - _touch_brake_pedal, -1.0, 1.0)
		throttle = kb_fwd if absf(kb_fwd) > 0.01 else pedal_thr
		steer_in = kb_steer if absf(kb_steer) > 0.01 else _touch_steer
		if absf(throttle) > 0.01 or absf(steer_in) > 0.01:
			if _auto_docking:
				_auto_docking = false
			if _gps_autopilot:
				_gps_autopilot = false
	elif _rmb_looking:
		_rmb_looking = false
		GameState.release_mouse_capture()

	if _auto_docking:
		_step_auto_dock(delta)
	elif _gps_autopilot:
		_step_gps_autopilot(delta)
	else:
		_step_manual_dynamics(delta, throttle, steer_in)

	_sync_buoyancy_and_wake(delta)
	_update_animated_parts(delta)
	_update_cameras(delta)


func _step_manual_dynamics(delta: float, throttle: float, steer_in: float) -> void:
	var target_spd := 0.0
	if throttle > 0.02:
		target_spd = throttle * MAX_FORWARD_MPS
	elif throttle < -0.02:
		target_spd = throttle * MAX_REVERSE_MPS
	# Subtle head-sea wave chop resistance when punching into steep opposing swells
	target_spd *= (1.0 - clampf(_head_sea_chop * 0.16, 0.0, 0.14))

	var accel := 9.5 if absf(target_spd) > absf(_speed_mps) else 6.8
	if not _is_controlling and absf(throttle) < 0.01:
		accel = 4.2
	_speed_mps = move_toward(_speed_mps, target_spd, accel * delta)

	_steer_angle = lerpf(_steer_angle, clampf(steer_in, -1.0, 1.0), clampf(delta * 7.5, 0.0, 1.0))

	# Responsive rudder turn authority (waterjet/twin-outboard thrust vectoring works even at slow speed)
	var speed_norm := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var turn_authority := 0.55 + speed_norm * 1.05
	if absf(_speed_mps) > 0.15 or absf(throttle) > 0.08:
		var dir_sign := -1.0 if _speed_mps < -0.25 else 1.0
		_yaw = wrapf(_yaw - _steer_angle * turn_authority * dir_sign * delta, -PI, PI)

	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var next_x := global_position.x + fwd.x * _speed_mps * delta
	var next_z := global_position.z + fwd.z * _speed_mps * delta

	var safe_xz := _resolve_obstacle_avoidance(Vector2(global_position.x, global_position.z), Vector2(next_x, next_z))
	global_position.x = safe_xz.x
	global_position.z = safe_xz.y


func start_gps_autopilot(target_xz: Vector2, label: String = "") -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var route: Array[Vector2] = []
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, target_xz, true)
	if route.is_empty():
		route = [target_xz]
	var final_wp := route[route.size() - 1]
	_auto_docking = false
	_gps_autopilot = true
	_gps_route = route
	_gps_wp_idx = 0
	_gps_target_label = label
	var tag := ("[%s] " % label) if not label.is_empty() else ""
	boat_announcement.emit("[Xuồng CQ-01] Bắt đầu tự lái tới điểm định vị GPS %s(%.0f, %.0f)!" % [tag, final_wp.x, final_wp.y])


func start_auto_dock() -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var berth := Vector2(BERTH_POS.x, BERTH_POS.z)
	_gps_autopilot = false
	_auto_docking = true
	_dock_route.clear()
	_dock_wp_idx = 0
	var in_cq_cove := (cur.x >= 26.0 and cur.x <= 345.0 and cur.y >= -95.0 and cur.y <= -12.0)
	if not in_cq_cove and cur.distance_to(berth) > 45.0:
		if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
			var routed: Array[Vector2] = _ocean_physics.call("build_safe_marine_route", cur, Vector2(428.0, -52.0), true)
			for wp in routed:
				_dock_route.append(wp)
		else:
			_dock_route.append(Vector2(428.0, -52.0))
		_dock_route.append(Vector2(165.0, -52.0))
	elif cur.distance_to(berth) > 36.0:
		_dock_route.append(Vector2(138.0, -46.0))
	_dock_route.append(berth)
	boat_announcement.emit("[Xuồng CQ-01] Bắt đầu tự hành vòng tránh chướng ngại vật quay về neo Cầu Cảng!")


func _step_gps_autopilot(delta: float) -> void:
	if _gps_route.is_empty():
		_gps_autopilot = false
		return
	var cur := Vector2(global_position.x, global_position.z)
	var wp := _gps_route[clampi(_gps_wp_idx, 0, _gps_route.size() - 1)]
	var to_wp := wp - cur
	var dist := to_wp.length()
	var is_last := (_gps_wp_idx >= _gps_route.size() - 1)
	var reach_r := 14.0 if is_last else 22.0
	if dist < reach_r:
		_gps_wp_idx += 1
		if _gps_wp_idx >= _gps_route.size():
			_gps_autopilot = false
			_speed_mps = move_toward(_speed_mps, 0.0, 9.0 * delta)
			_steer_angle = 0.0
			boat_announcement.emit("[Xuồng CQ-01] Đã tới điểm định vị GPS! Dừng máy giữ vị trí an toàn.")
			return
		wp = _gps_route[_gps_wp_idx]
		to_wp = wp - cur
		dist = to_wp.length()
		is_last = (_gps_wp_idx >= _gps_route.size() - 1)

	var desired_yaw := atan2(-to_wp.x, -to_wp.y)
	var yaw_err := angle_difference(_yaw, desired_yaw)
	_steer_angle = clampf(-yaw_err * 1.4, -1.0, 1.0)
	_yaw = wrapf(_yaw + clampf(yaw_err, -1.65 * delta, 1.65 * delta), -PI, PI)

	var desired_spd := clampf(dist * 0.32, 3.0, 14.8) if (is_last and dist < 52.0) else 14.8
	if absf(yaw_err) > 0.8:
		desired_spd *= 0.45
	_speed_mps = move_toward(_speed_mps, desired_spd, 8.2 * delta)

	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var next_p := Vector2(global_position.x + fwd.x * _speed_mps * delta, global_position.z + fwd.z * _speed_mps * delta)
	var safe_p := _resolve_obstacle_avoidance(cur, next_p)
	global_position.x = safe_p.x
	global_position.z = safe_p.y


func _step_auto_dock(delta: float) -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var berth := Vector2(BERTH_POS.x, BERTH_POS.z)
	var dist := cur.distance_to(berth)

	if dist < 2.4:
		# Smooth final berth alignment to exact position & NE bow heading
		global_position.x = lerpf(global_position.x, BERTH_POS.x, clampf(delta * 4.5, 0.0, 1.0))
		global_position.z = lerpf(global_position.z, BERTH_POS.z, clampf(delta * 4.5, 0.0, 1.0))
		_yaw = lerp_angle(_yaw, BERTH_YAW, clampf(delta * 4.2, 0.0, 1.0))
		_speed_mps = move_toward(_speed_mps, 0.0, 8.0 * delta)
		_steer_angle = lerpf(_steer_angle, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		if dist < 0.35 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.04:
			global_position.x = BERTH_POS.x
			global_position.z = BERTH_POS.z
			_yaw = BERTH_YAW
			_speed_mps = 0.0
			_auto_docking = false
			_dock_route.clear()
			boat_announcement.emit("Xuồng CQ-01 đã cập bến Quân Cảng an toàn.")
		return

	if _dock_route.is_empty():
		_dock_route = [Vector2(138.0, -46.0), berth] if dist > 38.0 else [berth]
		_dock_wp_idx = 0

	var goal := _dock_route[clampi(_dock_wp_idx, 0, _dock_route.size() - 1)]
	var to_goal := goal - cur
	var d_goal := to_goal.length()
	if _dock_wp_idx < _dock_route.size() - 1 and d_goal < 20.0:
		_dock_wp_idx += 1
		goal = _dock_route[_dock_wp_idx]
		to_goal = goal - cur
		d_goal = to_goal.length()

	var desired_yaw := atan2(-to_goal.x, -to_goal.y)
	var yaw_err := angle_difference(_yaw, desired_yaw)
	_steer_angle = clampf(-yaw_err * 1.4, -1.0, 1.0)
	_yaw = wrapf(_yaw + clampf(yaw_err, -1.55 * delta, 1.55 * delta), -PI, PI)

	var desired_spd := clampf(d_goal * 0.45, 2.5, 14.2)
	if absf(yaw_err) > 0.8:
		desired_spd *= 0.45
	_speed_mps = move_toward(_speed_mps, desired_spd, 7.8 * delta)

	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var next_p := Vector2(global_position.x + fwd.x * _speed_mps * delta, global_position.z + fwd.z * _speed_mps * delta)
	var safe_p := _resolve_obstacle_avoidance(cur, next_p)
	global_position.x = safe_p.x
	global_position.z = safe_p.y


func _resolve_obstacle_avoidance(prev_xz: Vector2, next_xz: Vector2) -> Vector2:
	var p := next_xz
	var collided := false

	# 1. Keep clear of Truong Sa dry island & shallow tetrapod armor rim (t < 1.115)
	if _ocean_physics != null:
		var island_t: float = _ocean_physics.get_normalized_island_t(p.x, p.y)
		if island_t < 1.115:
			var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
			var rel := p - island_c
			var ang := atan2(rel.y, rel.x)
			var min_r: float = _ocean_physics.truong_sa_shore_radius(ang) * 1.118
			p = island_c + rel.normalized() * min_r
			collided = true

	# 2. Keep clear of solid rectangular marine structures (piers, breakwaters, fishing lock)
	# Each AABB: [min_x, max_x, min_z, max_z] with 3.2m hull clearance margin
	# Main Naval Pier [10..126, -10..6] + CQ boarding step [101..111, -12.7..-10] -> safe z <= -14.2 or z >= 9.4
	p = _push_out_rect(p, 7.0, 127.5, -13.6, 9.2)
	# V4.0 Wave 2: Extended Naval Port Spine [126..250, -10..6]
	p = _push_out_rect(p, 124.0, 253.0, -13.2, 9.2)
	# Finger Pier 2 [142..158, 6..100] + Molniya 377 [161.4..171.6, 23.5..80.5]
	p = _push_out_rect(p, 138.8, 175.0, 6.0, 103.5)
	# Finger Pier 3 [210..226, 6..108] + Molniya 378 [196.4..206.6, 23.5..80.5]
	p = _push_out_rect(p, 193.0, 229.5, 6.0, 111.5)
	# Zone B Heavy Technical Apron [250..354, -14..14]
	p = _push_out_rect(p, 247.0, 357.5, -17.2, 17.2)
	# Floating Drydock [292..314, 20..96] + Access Bridge [296..310, 14..20]
	p = _push_out_rect(p, 288.8, 317.5, 14.0, 99.5)
	# Expanded SE Breakwater [346..362, -14..118] + South Harbor Spur [322..362, 110..124]
	p = _push_out_rect(p, 342.8, 366.0, -17.2, 127.5)
	p = _push_out_rect(p, 318.8, 366.0, 106.8, 127.5)
	# South Naval Causeway [6..22, -108..-10] with hull margin
	p = _push_out_rect(p, 2.5, 25.5, -111.5, -6.5)
	# Mainland Port Quay [-110..-18, -48..-32] + West Causeway [-29..-19, -108..-48]
	p = _push_out_rect(p, -113.5, -14.5, -51.5, -28.5)
	p = _push_out_rect(p, -32.5, -15.5, -112.0, -45.0)
	# SW Fishing Lock Breakwaters [-285..-148, -138..-42]
	p = _push_out_rect(p, -295.0, -141.0, -142.0, -34.0)

	# 2b. Keep clear of 3 Satellite Islands (oval shorelines + 14m shallow reef margin)
	for isl in [
		[Vector2(-720.0, -1650.0), 106.0, 76.0],  # Song Tu Tay
		[Vector2(1320.0, 340.0), 92.0, 64.0],     # Sinh Ton
		[Vector2(-1350.0, -280.0), 100.0, 70.0],  # Nam Yet
	]:
		var ic: Vector2 = isl[0]
		var irx: float = isl[1]
		var irz: float = isl[2]
		var d := p - ic
		var norm_e := Vector2(d.x / irx, d.y / irz)
		var el := norm_e.length()
		if el < 1.0 and el > 0.0001:
			var push_n := norm_e / el
			p = ic + Vector2(push_n.x * irx, push_n.y * irz)
			collided = true

	# 3. Keep clear of DK1/15 offshore steel-jacket pilings (Block A (1555,1315) R=24.5m + Block B (1555,1285) R=14.5m!)
	var dk_rel := p - DK1_CENTER
	var dk_dist := dk_rel.length()
	if dk_dist < 24.5 and dk_dist > 0.001:
		p = DK1_CENTER + (dk_rel / dk_dist) * 24.5
		collided = true
	var dk_b_center := Vector2(1555.0, 1285.0)
	var dk_b_rel := p - dk_b_center
	var dk_b_dist := dk_b_rel.length()
	if dk_b_dist < 14.5 and dk_b_dist > 0.001:
		p = dk_b_center + (dk_b_rel / dk_b_dist) * 14.5
		collided = true

	# 4. Soft outer world boundary (2800m radius)
	var world_r := p.length()
	if world_r > 2800.0:
		p = p * (2800.0 / world_r)
		collided = true

	if collided or p.distance_squared_to(next_xz) > 0.002:
		# Damp forward impact speed gracefully so sliding feels marine & smooth
		var move_len := p.distance_to(prev_xz)
		if move_len < 0.01:
			_speed_mps *= 0.65
		else:
			_speed_mps *= 0.92
	return p


func _push_out_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1:
		var d_left := p.x - x0
		var d_right := x1 - p.x
		var d_north := p.y - z0
		var d_south := z1 - p.y
		var m := minf(minf(d_left, d_right), minf(d_north, d_south))
		if m == d_left:
			return Vector2(x0, p.y)
		elif m == d_right:
			return Vector2(x1, p.y)
		elif m == d_north:
			return Vector2(p.x, z0)
		else:
			return Vector2(p.x, z1)
	return p


func _sync_buoyancy_and_wake(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var wx := global_position.x
	var wz := global_position.z
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var fwd2 := Vector2(fwd.x, fwd.z)
	var right2 := Vector2(right.x, right.z)

	# V3.0 Wave 4: True 4-Point Buoyancy (Bow, Stern, Port, Starboard) + Spring-Damper Inertia!
	var b4 := Vector4.ZERO
	if _ocean_physics != null:
		b4 = _ocean_physics.sample_vessel_buoyancy_4pt(Vector2(wx, wz), fwd2, right2, 4.1, 1.45)
	var target_wy: float = b4.x
	var wave_pitch: float = clampf(b4.y * 0.92, -0.32, 0.34)
	var wave_roll: float = clampf(b4.z * 0.88, -0.32, 0.32)
	var bow_wave_y: float = b4.w

	# V6.0.1: Berth mooring line damping when CQ-01 is unattended alongside Naval Pier berth!
	var moored_idle := (not _is_controlling) and (not _auto_docking) and (not _gps_autopilot) and absf(_speed_mps) < 0.55 and Vector2(wx - BERTH_POS.x, wz - BERTH_POS.z).length() < 12.0
	if moored_idle:
		target_wy *= 0.28
		wave_pitch *= 0.22
		wave_roll *= 0.22
		bow_wave_y *= 0.28

	# Hydrodynamic planing trim, V-hull wave-crest hop & head-sea chop at high speed (Level 3-4 swells!)
	var wave_h: float = float(_game_state.wave_height) if _game_state != null else 0.62
	var speed_norm := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var fwd_norm := clampf(_speed_mps / MAX_FORWARD_MPS, -0.3, 1.0)
	var crest_diff := maxf(0.0, bow_wave_y - target_wy)
	_head_sea_chop = lerpf(_head_sea_chop, crest_diff * maxf(fwd_norm, 0.0), clampf(dt * 4.5, 0.0, 1.0))

	var crest_hop := 0.0
	if speed_norm > 0.55 and wave_h > 0.85 and fwd_norm > 0.45:
		var swell_scale := clampf((wave_h - 0.72) * 0.85, 0.0, 1.65)
		crest_hop = clampf(crest_diff * (speed_norm - 0.50) * 1.35 * swell_scale, 0.0, 0.92)
		if crest_hop > 0.12 and global_position.y < target_wy + 0.65:
			_heave_vel += crest_hop * 6.8 * dt

	var plane_lift := speed_norm * speed_norm * 0.28 + crest_diff * speed_norm * 0.22 + crest_hop * 0.42
	var target_y := target_wy + plane_lift

	# 2nd-order spring-damper heave (fluid rebound off crest, cushioned splashdown on landing!)
	var heave_k := 26.0 + speed_norm * 14.0
	var heave_c := 7.6 + speed_norm * 2.2
	_heave_vel += ((target_y - global_position.y) * heave_k - _heave_vel * heave_c) * dt
	global_position.y += _heave_vel * dt

	var planing_pitch := fwd_norm * (0.115 + speed_norm * 0.055) + crest_hop * 0.14
	# Bank INWARD into turn: right turn (_steer_angle > 0, -yaw) dips starboard (+X) -> negative rotation.z!
	var turn_bank := -_steer_angle * fwd_norm * 0.22
	var target_pitch := clampf(wave_pitch + planing_pitch, -0.32, 0.40)
	var target_roll := clampf(wave_roll + turn_bank, -0.36, 0.36)

	var ang_k := 22.0 + speed_norm * 10.0
	var ang_c := 6.8 + speed_norm * 1.8
	_pitch_vel += ((target_pitch - _pitch_rad) * ang_k - _pitch_vel * ang_c) * dt
	_roll_vel += ((target_roll - _roll_rad) * ang_k - _roll_vel * ang_c) * dt
	_pitch_rad = clampf(_pitch_rad + _pitch_vel * dt, -0.38, 0.44)
	_roll_rad = clampf(_roll_rad + _roll_vel * dt, -0.40, 0.40)

	rotation.y = _yaw
	if _hull_root != null:
		_hull_root.rotation.x = _pitch_rad
		_hull_root.rotation.z = _roll_rad

	# Scale GPUParticles3D side/bow spray strongly by speed x wave height + crest landing splash!
	var landing_slap := maxf(0.0, -_heave_vel) * 0.24 * speed_norm
	var spray_intensity := clampf(speed_norm * (0.38 + wave_h * 0.68) + landing_slap + _head_sea_chop * 0.55, 0.0, 1.40)
	var spray_on := speed_norm > 0.15 and spray_intensity > 0.12
	for sp in [_bow_spray_particles_l, _bow_spray_particles_r]:
		if sp != null:
			sp.emitting = spray_on
			if spray_on:
				sp.amount_ratio = clampf(spray_intensity, 0.22, 1.0)
				sp.speed_scale = lerpf(0.85, 1.85, clampf(spray_intensity / 1.35, 0.0, 1.0))

	# Update ocean shader Kelvin V-wake uniforms via GameState
	if _game_state != null:
		_game_state.aux_pos = Vector2(wx, wz)
		_game_state.aux_dir = fwd2.normalized()
		_game_state.aux_speed = absf(_speed_mps)


func _update_animated_parts(delta: float) -> void:
	# 1. Continuously rotating mini-radar bar
	if _radar_bar != null:
		_radar_bar.rotation.y += delta * 4.4

	# 2. Flashing blue naval patrol beacon (double-strobe pattern, 0 OmniLight!)
	if _beacon_mat != null:
		var pulse := 0.0
		if _beacon_enabled:
			var cyc := fmod(_anim_t * 2.4, 1.0)
			if cyc < 0.16 or (cyc > 0.26 and cyc < 0.44):
				pulse = 1.0
			else:
				pulse = 0.18
		_beacon_mat.emission_energy_multiplier = 0.15 + pulse * 5.2
		if _beacon_halo != null:
			_beacon_halo.visible = _beacon_enabled and pulse > 0.5
			var hs := 0.85 + pulse * 0.45
			_beacon_halo.scale = Vector3(hs, hs, hs)

	# 3. Dashboard emissive brightness boosted smoothly at night
	if _dash_gauge_mat != null:
		var nf: float = _game_state.night_factor if _game_state != null else 0.0
		_dash_gauge_mat.emission_energy_multiplier = lerpf(2.2, 4.2, nf)

	# 4. Twin outboard engines pivot visibly with steering + spinning 3-blade propellers
	var engine_yaw := -_steer_angle * 0.48  # ~27.5 deg realistic outboard deflection
	var engine_trim := clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0) * 0.08
	if _port_engine != null:
		_port_engine.rotation.y = engine_yaw
		_port_engine.rotation.x = -engine_trim
	if _stbd_engine != null:
		_stbd_engine.rotation.y = engine_yaw
		_stbd_engine.rotation.x = -engine_trim

	var rpm_rate := 4.0 + absf(_speed_mps) * 2.8
	var spin_dir := -1.0 if _speed_mps < -0.1 else 1.0
	_prop_spin_rad = wrapf(_prop_spin_rad + delta * rpm_rate * spin_dir, -PI, PI)
	if _port_prop != null:
		_port_prop.rotation.z = _prop_spin_rad
	if _stbd_prop != null:
		_stbd_prop.rotation.z = -_prop_spin_rad  # counter-rotating twin outboards!

	# 5. Dynamic curved foam wake & wave-scaled bow spray sheets
	var spd_ratio := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var fwd_sign_ratio := clampf(_speed_mps / MAX_FORWARD_MPS, -0.45, 1.0)
	var wave_h_vis: float = float(_game_state.wave_height) if _game_state != null else 0.62
	if _wake_mat != null:
		_wake_mat.albedo_color.a = clampf(spd_ratio * 0.68, 0.0, 0.68)
	if _wake_root != null:
		_wake_root.visible = spd_ratio > 0.04
		var len_s := 0.45 + spd_ratio * 1.15
		var wid_s := 0.72 + spd_ratio * 0.55
		_wake_root.scale = Vector3(wid_s, 1.0, len_s)
		_wake_root.rotation.y = lerpf(_wake_root.rotation.y, -_steer_angle * fwd_sign_ratio * 0.24, clampf(delta * 4.5, 0.0, 1.0))
	var spray_s := clampf((spd_ratio - 0.15) * (1.10 + clampf(wave_h_vis * 0.24, 0.0, 0.55)), 0.0, 1.45)
	if _bow_spray_l != null:
		_bow_spray_l.visible = spray_s > 0.05
		_bow_spray_l.scale = Vector3(spray_s, spray_s, 1.0)
	if _bow_spray_r != null:
		_bow_spray_r.visible = spray_s > 0.05
		_bow_spray_r.scale = Vector3(spray_s, spray_s, 1.0)


func _update_cameras(delta: float) -> void:
	if _chase_pivot == null:
		return
	var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
	if _is_controlling and not GameState.is_gameplay_input_blocked():
		var kb_cam := float(Input.is_key_pressed(KEY_R)) - float(Input.is_key_pressed(KEY_Q))
		if absf(kb_cam) > 0.01:
			_cam_idle_timer = 0.0
			is_user_looking = true
			_orbit_yaw = wrapf(_orbit_yaw - kb_cam * 2.0 * delta, -PI, PI)
	if is_user_looking or _camera_mode != 0:
		_cam_idle_timer = 0.0
	elif _is_controlling:
		_cam_idle_timer += delta
	# Smooth auto-follow behind stern after 1.35s idle when moving or steering (lerp_angle!)
	var moving_or_steering := (absf(_speed_mps) > 0.4) or (absf(_steer_angle) > 0.04) or (absf(_touch_steer) > 0.04)
	if _is_controlling and _camera_mode == 0 and not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
		_orbit_yaw = lerp_angle(_orbit_yaw, 0.0, clampf(delta * 2.8, 0.0, 1.0))
		_orbit_pitch = lerpf(_orbit_pitch, -0.18, clampf(delta * 2.2, 0.0, 1.0))
	# Smooth hull-yaw chase pivot follow so sharp RIB turns glide silkily without stiff snapping!
	_cam_follow_yaw = lerp_angle(_cam_follow_yaw, _yaw, clampf(delta * 5.2, 0.0, 1.0))
	var yaw_lag := angle_difference(_yaw, _cam_follow_yaw)
	_chase_pivot.rotation.y = wrapf(yaw_lag + _orbit_yaw, -PI, PI)
	_chase_pivot.rotation.x = clampf(_orbit_pitch, -0.58, 0.28)


# ==============================================================================
# SHARED VEHICLE CONTRACT (group: "interactable_vehicles")
# ==============================================================================
func get_interact_prompt() -> String:
	return "[E] Lên Xuồng CQ-01 Tuần Tra"


func get_interact_world_pos() -> Vector3:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 16.0:
		return PIER_INTERACT_POS
	return global_position + Vector3(0.0, 1.5, 0.0)


func get_interact_radius() -> float:
	return 12.0


## [H5] Allow boarding CQ-01 from either pier berth OR anywhere within 12m around its live hull (e.g. swimming)!
func is_player_in_boarding_zone(world_pos: Vector3) -> bool:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 16.0 and world_pos.distance_squared_to(PIER_INTERACT_POS) <= 12.0 * 12.0:
		return true
	var hull_ref := global_position + Vector3(0.0, 1.0, 0.0)
	return world_pos.distance_squared_to(hull_ref) <= 12.0 * 12.0


func get_boarding_distance_sq(world_pos: Vector3) -> float:
	var hull_d2 := world_pos.distance_squared_to(global_position + Vector3(0.0, 1.0, 0.0))
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 16.0:
		return minf(world_pos.distance_squared_to(PIER_INTERACT_POS), hull_d2)
	return hull_d2


func enter_vehicle(player: Node3D) -> void:
	_player_ref = player
	_is_controlling = true
	_auto_docking = false
	_gps_autopilot = false
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.18
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	if _hull_collider != null:
		_hull_collider.disabled = true
	_apply_active_camera()


func exit_vehicle() -> Vector3:
	_is_controlling = false
	_auto_docking = false
	_gps_autopilot = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	if _hull_collider != null:
		_hull_collider.disabled = false
	if _chase_cam != null:
		_chase_cam.current = false
	if _cabin_cam != null:
		_cabin_cam.current = false
	_player_ref = null

	var pos2 := Vector2(global_position.x, global_position.z)
	# 1. Near CQ-01 berth at Naval Pier
	if pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 32.0:
		return PIER_EXIT_POS
	# 2. Near Main Naval Pier
	if pos2.x >= 8.0 and pos2.x <= 128.0 and pos2.y >= -22.0 and pos2.y <= 26.0:
		return Vector3(clampf(pos2.x, 16.0, 120.0), 3.05, -2.0)
	# 3. Near Mainland Passenger Port
	if pos2.x >= -114.0 and pos2.x <= -14.0 and pos2.y >= -58.0 and pos2.y <= 2.0:
		return Vector3(clampf(pos2.x, -104.0, -24.0), 3.05, -36.0)
	# 4. Near DK1/15 Offshore Platform -> disembark onto open West DK1 boat-landing pier!
	if pos2.distance_to(DK1_CENTER) < 48.0:
		return Vector3(1541.2, 3.35, 1320.0)
	# 5. Open-sea fallback: return cleanly to Naval Pier CQ berth landing
	return PIER_EXIT_POS


func is_player_controlling() -> bool:
	return _is_controlling


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	_touch_move = move_vec.limit_length(1.0)
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
		_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * 0.0055, -PI, PI)
		_orbit_pitch = clampf(_orbit_pitch - look_delta.y * 0.0045, -0.58, 0.28)


func set_touch_pedal(gas: float, brake: float) -> void:
	_touch_gas_pedal = clampf(gas, 0.0, 1.0)
	_touch_brake_pedal = clampf(brake, 0.0, 1.0)


func set_touch_steer(steer_x: float) -> void:
	_touch_steer = clampf(steer_x, -1.0, 1.0)


func is_gps_autopilot_active() -> bool:
	return _gps_autopilot


func is_auto_docking() -> bool:
	return _auto_docking


func get_hud_telemetry() -> String:
	var knots := absf(_speed_mps) * MPS_TO_KNOTS
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var mode_str := "NEO CẢNG" if _auto_docking else ("TỰ LÁI GPS" if _gps_autopilot else ("CẦU LÁI" if _camera_mode == 1 else "TUẦN TRA"))
	var bcn_str := "ĐÈN XANH" if _beacon_enabled else "TẮT ĐÈN"
	return "Xuồng CQ-01 · %.1f kt · HDG %03d° · %s · %s" % [knots, hdg, mode_str, bcn_str]


func get_action_buttons() -> Array[Dictionary]:
	return _action_buttons


func trigger_action(action_id: String) -> void:
	match action_id:
		"cam":
			_camera_mode = (_camera_mode + 1) % 2
			_apply_active_camera()
		"beacon":
			_beacon_enabled = not _beacon_enabled
		"gps_auto", "autopilot_gps":
			if _gps_autopilot:
				_gps_autopilot = false
				boat_announcement.emit("[Xuồng CQ-01] Đã tắt chế độ Tự Lái GPS.")
			elif _game_state != null and bool(_game_state.gps_active):
				var gp: Vector3 = _game_state.gps_target
				start_gps_autopilot(Vector2(gp.x, gp.z), str(_game_state.gps_label))
			else:
				gps_pin_needed.emit()
		"dock", "return_berth":
			if _auto_docking:
				# Second press while already auto-docking -> immediate crisp mooring at CQ berth
				var berth_wy: float = _ocean_physics.sample_wave_height(BERTH_POS.x, BERTH_POS.z) if _ocean_physics != null else 0.0
				global_position = Vector3(BERTH_POS.x, berth_wy, BERTH_POS.z)
				_yaw = BERTH_YAW
				_speed_mps = 0.0
				_steer_angle = 0.0
				_auto_docking = false
				_dock_route.clear()
				boat_announcement.emit("Xuồng CQ-01 đã cập bến Quân Cảng (106, -17.6).")
			else:
				start_auto_dock()


func _apply_active_camera() -> void:
	if not _is_controlling:
		return
	if _chase_cam != null:
		_chase_cam.current = (_camera_mode == 0)
	if _cabin_cam != null:
		_cabin_cam.current = (_camera_mode == 1)
