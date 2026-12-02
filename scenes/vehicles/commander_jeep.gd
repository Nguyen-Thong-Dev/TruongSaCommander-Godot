extends VehicleBody3D
class_name CommanderJeep

## Drivable UAZ-469 Military Command Jeep (Jolt Physics VehicleBody3D, Metal 60 FPS).
## Features 4x4 suspension, rotating steering wheel, fluttering Commander fender flag,
## additive volumetric headlights + brake lights (0 dynamic lights!), horn signaling NPCs <15m,
## smooth 3rd-person orbit + 1st-person cabin cameras, PC WASD + iPhone touch driving,
## and full Shared Vehicle Contract ("interactable_vehicles").

signal horn_honked(world_pos: Vector3, radius: float)

const GLB_PATH := "res://assets/models/UAZ469_Jeep.glb"
const SPAWN_POS := Vector3(108.0, 2.65, -135.0)
const RESET_POS := Vector3(108.0, 2.75, -135.0)
const SPAWN_YAW := -1.85 # Local +Z forward points West-Northwest toward Central Plaza

const MAX_ENGINE_FORCE := 4900.0
const REVERSE_ENGINE_FORCE := 3200.0
const MAX_BRAKE_FORCE := 110.0
const HANDBRAKE_FORCE := 165.0
const MAX_STEER_RAD := 0.50
const STEER_SPEED := 3.6
const MAX_FORWARD_SPEED_MPS := 17.5 # ~63 km/h crisp island driving
const MAX_REVERSE_SPEED_MPS := 6.2  # ~22 km/h
const HORN_RADIUS := 15.0
const HORN_COOLDOWN := 0.65
const HORN_RING_DURATION := 0.85

@export var interact_radius: float = 5.5

var _is_controlled: bool = false
var _driver_player: Node3D = null
var _prev_camera: Camera3D = null
var _is_cabin_cam: bool = false

# Touch & PC driving state (zero allocations in _process/_physics_process)
var _touch_move: Vector2 = Vector2.ZERO
var _steer_current: float = 0.0
var _is_braking_visual: bool = false
var _is_reversing: bool = false
var _speed_kmh: float = 0.0
var _gear_label: String = "P"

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
var _seated_commander: Node3D = null
var _seated_commander_rig: Dictionary = {}
var _headlight_beams: Node3D = null
var _headlight_lens_mat: StandardMaterial3D = null
var _brakelight_mat: StandardMaterial3D = null
var _horn_ring_mesh: MeshInstance3D = null
var _horn_ring_mat: ShaderMaterial = null
var _action_buttons: Array[Dictionary] = [
	{"id": "horn", "label": "Còi (H)"},
	{"id": "cam", "label": "Cabin (V)"},
	{"id": "lights", "label": "Đèn pha"},
]


func _ready() -> void:
	add_to_group("interactable_vehicles")
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_configure_physics_and_wheels()
	_setup_visuals()
	_build_commander_flag()
	_build_seated_commander_avatar()
	_build_lights_and_volumetric_beams()
	_build_horn_sound_ring()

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


func _configure_physics_and_wheels() -> void:
	mass = 1550.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, 0.34, 0.04)
	linear_damp = 0.06
	angular_damp = 0.25

	var wheels: Array[VehicleWheel3D] = [_wheel_fl, _wheel_fr, _wheel_rl, _wheel_rr]
	for i in range(wheels.size()):
		var w := wheels[i]
		if w == null:
			continue
		w.wheel_radius = 0.40
		w.wheel_rest_length = 0.22
		w.suspension_travel = 0.28
		w.suspension_stiffness = 48.0
		w.suspension_max_force = 14500.0
		w.damping_compression = 3.2
		w.damping_relaxation = 4.2
		w.wheel_friction_slip = 3.2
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
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
	tire.top_radius = 0.40
	tire.bottom_radius = 0.40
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


func _build_seated_commander_avatar() -> void:
	# V2.0 Phase 5: Real smooth-skinned 17-bone HumanoidRigHelper avatar wearing Commander's live outfit!
	# Jeep drives +Z forward; HumanoidRig faces -Z -> rotate Y by PI so Commander faces windshield!
	var root := Node3D.new()
	root.name = "SeatedCommander"
	root.position = Vector3(0.38, 0.38, -0.22)
	root.rotation.y = PI
	root.visible = false
	_visual_root.add_child(root)

	_seated_commander_rig = HumanoidRigHelper.build_character_rig(root, true, "male_adult")
	_sync_seated_commander_outfit(GameState.current_outfit)
	if not GameState.outfit_changed.is_connected(_on_commander_outfit_changed):
		GameState.outfit_changed.connect(_on_commander_outfit_changed)
	HumanoidRigHelper.apply_pose(_seated_commander_rig, "steer_wheel", 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0)
	_seated_commander = root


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
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			else:
				GameState.release_mouse_capture()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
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
	# Safety water catch: never sink below sea surface
	if global_position.y < -0.5:
		_reset_to_spawn()
		return

	var fwd_dir := global_transform.basis.z
	var fwd_speed := linear_velocity.dot(fwd_dir)
	var horiz_speed := Vector2(linear_velocity.x, linear_velocity.z).length()
	_speed_kmh = horiz_speed * 3.6

	if not _is_controlled or GameState.is_gameplay_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		engine_force = 0.0
		brake = 65.0
		steering = move_toward(steering, 0.0, STEER_SPEED * delta)
		_steer_current = steering
		_is_braking_visual = false
		_is_reversing = false
		_gear_label = "P"
		return

	# Combine iPhone Virtual Joystick (_touch_move) + PC WASD/Arrows
	var throttle_in := -_touch_move.y
	var steer_in := -_touch_move.x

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
			# Braking out of reverse before accelerating forward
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
			# Braking from forward travel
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
		# Smooth engine braking coasting
		engine_force = 0.0
		brake = 14.0 if horiz_speed > 0.35 else 38.0
		_gear_label = "N" if horiz_speed > 0.35 else "P"

	# Anti-flip gentle stabilizing torque if Jeep ever tilts steeply on a curb/ramp
	var up_vec := global_transform.basis.y
	if up_vec.y < 0.82:
		var upright_torque := up_vec.cross(Vector3.UP) * 6500.0
		apply_torque(upright_torque)


func _process(delta: float) -> void:
	_anim_t += delta

	if _horn_cooldown_left > 0.0:
		_horn_cooldown_left = maxf(_horn_cooldown_left - delta, 0.0)

	# Animate rotating steering wheel around its column axis & seated Commander hands/head!
	if _steering_wheel != null:
		var wheel_turn := (_steer_current / MAX_STEER_RAD) * 2.8
		_steering_wheel.basis = _steering_base_basis * Basis(Vector3.UP, wheel_turn)
	if _seated_commander != null and _seated_commander.visible and not _seated_commander_rig.is_empty():
		var steer_norm := clampf(_steer_current / MAX_STEER_RAD, -1.0, 1.0)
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

	# Animate Commander fender pennant gentle yaw sway (GPU cloth shader drives fine ripples!)
	if _flag_cloth != null:
		var wind_str: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.45
		var airspeed := wind_str * 1.6 + (_speed_kmh * 0.06)
		var freq := 2.1 + airspeed * 1.4
		var amp := clampf(0.06 + airspeed * 0.028, 0.05, 0.18)
		_flag_cloth.rotation.y = sin(_anim_t * freq) * amp

	# Update auto/manual headlights & brake light emissives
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

	# Update follow & cabin cameras smoothly when player is driving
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


func _update_cameras(delta: float) -> void:
	if not GameState.is_gameplay_input_blocked():
		var kb_cam := float(Input.is_key_pressed(KEY_R)) - float(Input.is_key_pressed(KEY_Q))
		if absf(kb_cam) > 0.01:
			_cam_idle_timer = 0.0
			if _is_cabin_cam:
				_cabin_look_yaw = clampf(_cabin_look_yaw - kb_cam * 1.9 * delta, -1.15, 1.15)
			else:
				_cam_orbit_yaw = wrapf(_cam_orbit_yaw - kb_cam * 2.1 * delta, -PI, PI)
	if _is_cabin_cam:
		_cabin_camera.rotation = Vector3(_cabin_look_pitch, PI + _cabin_look_yaw, 0.0)
	else:
		# Gently recenter swipe orbit behind the jeep while moving if user stops swiping
		_cam_idle_timer += delta
		if not _rmb_looking and _cam_idle_timer > 2.6 and _speed_kmh > 3.5:
			_cam_orbit_yaw = lerpf(_cam_orbit_yaw, 0.0, clampf(delta * 2.4, 0.0, 1.0))
			_cam_orbit_pitch = lerpf(_cam_orbit_pitch, -0.22, clampf(delta * 2.0, 0.0, 1.0))

		var target_pos := global_position + Vector3(0.0, 1.55, 0.0)
		_camera_rig.global_position = _camera_rig.global_position.lerp(target_pos, clampf(delta * 11.0, 0.0, 1.0))

		var fwd := global_transform.basis.z
		var desired_yaw := atan2(fwd.x, fwd.z)
		_cam_rig_yaw = lerp_angle(_cam_rig_yaw, desired_yaw, clampf(delta * 5.2, 0.0, 1.0))
		# CameraRig faces -Z by default; add PI so SpringArm extends behind +Z vehicle tail!
		_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI + _cam_orbit_yaw, 0.0)


func _reset_to_spawn() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	engine_force = 0.0
	brake = 65.0
	steering = 0.0
	_steer_current = 0.0
	global_position = RESET_POS
	global_rotation = Vector3(0.0, SPAWN_YAW, 0.0)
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
		if _seated_commander != null:
			_seated_commander.visible = false
		return

	_follow_camera.current = not _is_cabin_cam
	_cabin_camera.current = _is_cabin_cam
	if _seated_commander != null:
		_seated_commander.visible = not _is_cabin_cam


func _find_safe_disembark_position() -> Vector3:
	# Candidate offsets in local +Z-forward Jeep space: driver left (+X), passenger right (-X), rear (-Z)
	var candidates: Array[Vector3] = [
		Vector3(2.15, 0.35,  0.15),
		Vector3(-2.15, 0.35, 0.15),
		Vector3(0.0, 0.35, -3.20),
		Vector3(0.0, 0.35,  3.20),
	]
	var space_state: PhysicsDirectSpaceState3D = null
	var world := get_world_3d()
	if world != null:
		space_state = world.direct_space_state

	var jeep_mid := global_position + Vector3(0.0, 1.15, 0.0)
	for local_off in candidates:
		var world_pt := to_global(local_off)
		if space_state != null:
			# 1. Horizontal clearance ray from Jeep center to disembark point (never clip through walls/fences!)
			var horiz_end := Vector3(world_pt.x, jeep_mid.y, world_pt.z)
			var h_query := PhysicsRayQueryParameters3D.create(jeep_mid, horiz_end, 1, [get_rid()])
			var h_hit := space_state.intersect_ray(h_query)
			if not h_hit.is_empty():
				continue
			# 2. Ground raycast checking flat walkable surface within ±1.15m of Jeep height (never onto rooftops!)
			var query := PhysicsRayQueryParameters3D.create(
				Vector3(world_pt.x, global_position.y + 1.45, world_pt.z),
				Vector3(world_pt.x, global_position.y - 2.6, world_pt.z),
				1,
				[get_rid()]
			)
			var hit := space_state.intersect_ray(query)
			if not hit.is_empty():
				var hit_pos: Vector3 = hit["position"]
				var hit_norm: Vector3 = hit.get("normal", Vector3.UP)
				if hit_pos.y >= 1.2 and hit_norm.y > 0.70 and absf(hit_pos.y - global_position.y) <= 1.15:
					# 3. Vertical headroom check so player doesn't spawn inside a low overhang
					var head_q := PhysicsRayQueryParameters3D.create(
						hit_pos + Vector3(0.0, 0.25, 0.0),
						hit_pos + Vector3(0.0, 1.95, 0.0),
						1,
						[get_rid()]
					)
					if space_state.intersect_ray(head_q).is_empty():
						return Vector3(hit_pos.x, hit_pos.y + 0.18, hit_pos.z)
		else:
			var ground_y: float = 2.40
			if _ocean_physics != null and _ocean_physics.has_method("sample_truong_sa_terrain_y"):
				ground_y = float(_ocean_physics.call("sample_truong_sa_terrain_y", world_pt.x, world_pt.z))
			if ground_y >= 1.6:
				return Vector3(world_pt.x, maxf(ground_y, global_position.y) + 0.15, world_pt.z)
	return RESET_POS + Vector3(2.2, 0.25, 0.0)


# ==============================================================================
# SHARED VEHICLE CONTRACT (group "interactable_vehicles")
# ==============================================================================

func get_interact_prompt() -> String:
	return "Lái xe Chỉ huy UAZ-469 [E]"


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.0, 0.0)


func get_interact_radius() -> float:
	return interact_radius


func enter_vehicle(player: Node3D) -> void:
	_driver_player = player
	_is_controlled = true
	_touch_move = Vector2.ZERO
	_cam_orbit_yaw = 0.0
	_cam_orbit_pitch = -0.22
	_cabin_look_yaw = 0.0
	_cabin_look_pitch = -0.05
	_cam_idle_timer = 0.0
	brake = 0.0

	var vp := get_viewport()
	if vp != null:
		_prev_camera = vp.get_camera_3d()

	var fwd := global_transform.basis.z
	_cam_rig_yaw = atan2(fwd.x, fwd.z)
	_camera_rig.global_position = global_position + Vector3(0.0, 1.55, 0.0)
	_camera_rig.rotation = Vector3(_cam_orbit_pitch, _cam_rig_yaw + PI, 0.0)
	_apply_active_camera()


func exit_vehicle() -> Vector3:
	var disembark_pos := _find_safe_disembark_position()
	_is_controlled = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_driver_player = null
	_touch_move = Vector2.ZERO
	engine_force = 0.0
	brake = 75.0
	steering = 0.0
	_steer_current = 0.0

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
			_cabin_look_yaw = clampf(_cabin_look_yaw - look_delta.x * 0.0045, -1.15, 1.15)
			_cabin_look_pitch = clampf(_cabin_look_pitch - look_delta.y * 0.0038, -0.45, 0.42)
		else:
			_cam_orbit_yaw = wrapf(_cam_orbit_yaw - look_delta.x * 0.0052, -PI, PI)
			_cam_orbit_pitch = clampf(_cam_orbit_pitch - look_delta.y * 0.0040, -0.68, 0.14)


func get_hud_telemetry() -> String:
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
