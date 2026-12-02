extends CharacterBody3D
class_name PlayerController

## Naval Commander CharacterBody3D supporting FPP/TPP, iPhone touch joystick + right-half swipe look,
## PC WASD + right-drag look, clean active/inactive handoff for Wave 2 controllable vehicles,
## and Wave 3 interior safety guards, 4 naval outfits & buff speed bonus.

signal camera_mode_changed(is_tpp: bool)

const OUTFIT_PALETTES: Array[Dictionary] = [
	{
		# 0: Lễ phục Trắng (Ceremonial White Navy Officer Dress)
		"shirt": Color(0.95, 0.96, 0.98),
		"trousers": Color(0.08, 0.14, 0.25),
		"cap": Color(0.96, 0.97, 0.99),
		"epaulette": Color(0.92, 0.76, 0.22),
		"epaulette_metallic": 0.50,
		"show_epaulettes": true,
	},
	{
		# 1: Dã chiến K07 (Naval Infantry Tactical Olive Combat Uniform)
		"shirt": Color(0.24, 0.34, 0.21),
		"trousers": Color(0.18, 0.26, 0.16),
		"cap": Color(0.22, 0.31, 0.19),
		"epaulette": Color(0.42, 0.44, 0.24),
		"epaulette_metallic": 0.12,
		"show_epaulettes": true,
	},
	{
		# 2: Công tác Xanh (Navy Blue Sea-Duty Service Uniform)
		"shirt": Color(0.14, 0.28, 0.48),
		"trousers": Color(0.09, 0.16, 0.28),
		"cap": Color(0.10, 0.19, 0.34),
		"epaulette": Color(0.84, 0.78, 0.38),
		"epaulette_metallic": 0.38,
		"show_epaulettes": true,
	},
	{
		# 3: Thường phục Đảo (Coastal Teal Polo & Sand Khaki Off-Duty)
		"shirt": Color(0.22, 0.64, 0.72),
		"trousers": Color(0.68, 0.60, 0.45),
		"cap": Color(0.84, 0.76, 0.58),
		"epaulette": Color(0.22, 0.64, 0.72),
		"epaulette_metallic": 0.0,
		"show_epaulettes": false,
	},
]

@export var walk_speed: float = 6.2
@export var sprint_speed: float = 9.8
@export var jump_velocity: float = 5.4
@export var gravity: float = 16.0
@export var touch_look_sensitivity: float = 0.0048
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 68.0
@export var tpp_arm_length: float = 4.2
@export var respawn_position: Vector3 = Vector3(44.0, 3.05, -2.0)
@export var respawn_yaw_rad: float = -2.35

var is_third_person: bool = false
var _is_active: bool = true
var _virtual_move: Vector2 = Vector2.ZERO
var _jump_requested: bool = false
var _pitch_rad: float = -0.06
var _walk_cycle: float = 0.0
var _mat_shirt: StandardMaterial3D = null
var _mat_trousers: StandardMaterial3D = null
var _mat_cap: StandardMaterial3D = null
var _mat_epaulette: StandardMaterial3D = null

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _avatar_root: Node3D = $AvatarRoot
@onready var _torso_mesh: MeshInstance3D = $AvatarRoot/Torso
@onready var _epaulette_l: MeshInstance3D = $AvatarRoot/EpauletteL
@onready var _epaulette_r: MeshInstance3D = $AvatarRoot/EpauletteR
@onready var _naval_cap: MeshInstance3D = $AvatarRoot/NavalCap
@onready var _left_leg: Node3D = $AvatarRoot/LeftLeg
@onready var _right_leg: Node3D = $AvatarRoot/RightLeg
@onready var _left_arm: Node3D = $AvatarRoot/LeftArm
@onready var _right_arm: Node3D = $AvatarRoot/RightArm
@onready var _left_leg_mesh: MeshInstance3D = $AvatarRoot/LeftLeg/Mesh
@onready var _right_leg_mesh: MeshInstance3D = $AvatarRoot/RightLeg/Mesh
@onready var _left_arm_mesh: MeshInstance3D = $AvatarRoot/LeftArm/Mesh
@onready var _right_arm_mesh: MeshInstance3D = $AvatarRoot/RightArm/Mesh


func _ready() -> void:
	add_to_group("player")
	rotation.y = respawn_yaw_rad
	_camera_pivot.rotation.x = _pitch_rad
	_init_outfit_materials()
	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	apply_outfit(GameState.current_outfit)
	_apply_camera_mode(true)


func _init_outfit_materials() -> void:
	_mat_shirt = StandardMaterial3D.new()
	_mat_shirt.roughness = 0.65

	_mat_trousers = StandardMaterial3D.new()
	_mat_trousers.roughness = 0.72

	_mat_cap = StandardMaterial3D.new()
	_mat_cap.roughness = 0.62

	_mat_epaulette = StandardMaterial3D.new()
	_mat_epaulette.roughness = 0.35

	if _torso_mesh != null:
		_torso_mesh.material_override = _mat_shirt
	if _left_arm_mesh != null:
		_left_arm_mesh.material_override = _mat_shirt
	if _right_arm_mesh != null:
		_right_arm_mesh.material_override = _mat_shirt
	if _left_leg_mesh != null:
		_left_leg_mesh.material_override = _mat_trousers
	if _right_leg_mesh != null:
		_right_leg_mesh.material_override = _mat_trousers
	if _naval_cap != null:
		_naval_cap.material_override = _mat_cap
	if _epaulette_l != null:
		_epaulette_l.material_override = _mat_epaulette
	if _epaulette_r != null:
		_epaulette_r.material_override = _mat_epaulette


func _on_outfit_changed(outfit_idx: int, _outfit_name: String) -> void:
	apply_outfit(outfit_idx)


func apply_outfit(outfit_idx: int) -> void:
	if _mat_shirt == null:
		_init_outfit_materials()
	var idx := clampi(outfit_idx, 0, OUTFIT_PALETTES.size() - 1)
	var pal: Dictionary = OUTFIT_PALETTES[idx]
	_mat_shirt.albedo_color = pal["shirt"]
	_mat_trousers.albedo_color = pal["trousers"]
	_mat_cap.albedo_color = pal["cap"]
	_mat_epaulette.albedo_color = pal["epaulette"]
	_mat_epaulette.metallic = float(pal["epaulette_metallic"])
	var show_ep: bool = bool(pal["show_epaulettes"])
	if _epaulette_l != null:
		_epaulette_l.visible = show_ep
	if _epaulette_r != null:
		_epaulette_r.visible = show_ep


func set_player_active(active: bool) -> void:
	_is_active = active
	_virtual_move = Vector2.ZERO
	_jump_requested = false
	velocity = Vector3.ZERO
	visible = active
	set_physics_process(active)
	if _collision_shape != null:
		_collision_shape.disabled = not active
	if _camera != null:
		_camera.current = active
		if active:
			_camera.make_current()
	if active:
		_apply_camera_mode(true)


func is_player_active() -> bool:
	return _is_active


func set_virtual_move(move_vec: Vector2) -> void:
	if not _is_active:
		_virtual_move = Vector2.ZERO
		return
	_virtual_move = move_vec.limit_length(1.0)


func apply_look_delta(delta_px: Vector2) -> void:
	if not _is_active:
		return
	rotate_y(-delta_px.x * touch_look_sensitivity)
	_pitch_rad = clampf(
		_pitch_rad - delta_px.y * touch_look_sensitivity,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	_camera_pivot.rotation.x = _pitch_rad


func request_jump() -> void:
	if _is_active:
		_jump_requested = true


func toggle_camera_mode() -> bool:
	is_third_person = not is_third_person
	_apply_camera_mode(false)
	camera_mode_changed.emit(is_third_person)
	return is_third_person


func teleport_to(world_pos: Vector3, yaw_rad: float = NAN) -> void:
	global_position = world_pos
	velocity = Vector3.ZERO
	if not is_nan(yaw_rad):
		rotation.y = yaw_rad
	_pitch_rad = -0.06
	if _camera_pivot != null:
		_camera_pivot.rotation.x = _pitch_rad


func reset_to_pier() -> void:
	teleport_to(respawn_position, respawn_yaw_rad)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active:
		return
	# Desktop right-mouse drag look helper (left-drag already emulates touch for mobile parity)
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			apply_look_delta(mm.relative)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T:
			GameState.advance_time_hours(2.0)
		elif event.keycode == KEY_Y:
			GameState.cycle_time_speed()
		elif event.keycode == KEY_G:
			GameState.cycle_weather()
		elif _is_active:
			if event.keycode == KEY_V:
				toggle_camera_mode()
			elif event.keycode == KEY_R:
				if not InteriorManager.is_inside_interior:
					reset_to_pier()


func _apply_camera_mode(immediate: bool) -> void:
	if _avatar_root != null:
		_avatar_root.visible = is_third_person
	if _spring_arm != null and immediate:
		_spring_arm.spring_length = tpp_arm_length if is_third_person else 0.0
	if _camera != null:
		_camera.fov = 68.0 if is_third_person else 72.0


func _physics_process(delta: float) -> void:
	# Gravity & jump
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		var wants_jump := _jump_requested or Input.is_key_pressed(KEY_SPACE)
		if wants_jump:
			velocity.y = jump_velocity
	_jump_requested = false

	# Combine Virtual Joystick + PC WASD/Arrows
	var input_vec := _virtual_move
	var kb_x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
		- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var kb_y := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
		- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if absf(kb_x) > 0.01 or absf(kb_y) > 0.01:
		input_vec = Vector2(kb_x, kb_y).limit_length(1.0)

	# KEY_E is exclusively dedicated to Interact / Board / Exit; desktop look uses right-drag or Q left-glance
	if Input.is_key_pressed(KEY_Q):
		rotate_y(1.8 * delta)

	var is_sprinting := Input.is_key_pressed(KEY_SHIFT) or input_vec.length() > 0.92
	var speed_mult := 1.15 if GameState.buff_timer > 0.0 else 1.0
	var target_speed := (sprint_speed if is_sprinting else walk_speed) * speed_mult

	var move_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.0001:
		var strength := clampf(input_vec.length(), 0.0, 1.0)
		move_dir = move_dir.normalized() * (target_speed * strength)
		velocity.x = move_toward(velocity.x, move_dir.x, 28.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z, 28.0 * delta)
		if is_sprinting and not InteriorManager.is_inside_interior and GameState.stamina > 15.0:
			GameState.add_stamina(-1.2 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)

	move_and_slide()

	# Safety catch if player steps off the pier into open water (MANDATORY guard while staged indoors at Y = -180!)
	if not InteriorManager.is_inside_interior and global_position.y < -1.5:
		reset_to_pier()

	# Smooth FPP <-> TPP camera arm transition
	var desired_arm := tpp_arm_length if is_third_person else 0.0
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, desired_arm, clampf(delta * 10.0, 0.0, 1.0))

	# Subtle procedural walk swing for TPP commander avatar
	if is_third_person:
		var horiz_speed := Vector2(velocity.x, velocity.z).length()
		if horiz_speed > 0.25 and is_on_floor():
			_walk_cycle += delta * (4.5 + horiz_speed * 0.75)
			var swing := sin(_walk_cycle) * 0.45
			_left_leg.rotation.x = swing
			_right_leg.rotation.x = -swing
			_left_arm.rotation.x = -swing * 0.65
			_right_arm.rotation.x = swing * 0.65
		else:
			_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, delta * 10.0)
			_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, delta * 10.0)
			_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, delta * 10.0)
			_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, delta * 10.0)
