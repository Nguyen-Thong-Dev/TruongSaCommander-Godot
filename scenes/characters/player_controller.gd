extends CharacterBody3D
class_name PlayerController

## Naval Commander CharacterBody3D supporting FPP/TPP, iPhone touch joystick + right-half swipe look,
## PC WASD + right-drag look, and clean active/inactive handoff for Wave 2 controllable vehicles.

signal camera_mode_changed(is_tpp: bool)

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

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _avatar_root: Node3D = $AvatarRoot
@onready var _left_leg: Node3D = $AvatarRoot/LeftLeg
@onready var _right_leg: Node3D = $AvatarRoot/RightLeg
@onready var _left_arm: Node3D = $AvatarRoot/LeftArm
@onready var _right_arm: Node3D = $AvatarRoot/RightArm


func _ready() -> void:
	add_to_group("player")
	rotation.y = respawn_yaw_rad
	_camera_pivot.rotation.x = _pitch_rad
	_apply_camera_mode(true)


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
	var target_speed := sprint_speed if is_sprinting else walk_speed

	var move_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.0001:
		var strength := clampf(input_vec.length(), 0.0, 1.0)
		move_dir = move_dir.normalized() * (target_speed * strength)
		velocity.x = move_toward(velocity.x, move_dir.x, 28.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z, 28.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)

	move_and_slide()

	# Safety catch if player steps off the pier into open water
	if global_position.y < -1.5:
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
