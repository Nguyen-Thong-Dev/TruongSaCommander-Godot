extends CharacterBody3D
class_name PlayerCommander

## Wave 4 Articulated Island Commander (`PlayerCommander.tscn`):
## - 17-bone Skeleton3D humanoid rig (`HumanoidRig.glb`) with instant 4-outfit switching:
##   0: ceremonial_white | 1: tactical_khaki | 2: marine_camo | 3: casual_island
## - Smooth wall-safe FPP <-> TPP SpringArm3D (auto-retracts cleanly indoors!)
## - Walk, Sprint, Jump, Military Salute (`F`), Sit/Tea pose, and seamless Wave 2/3 vehicle & interior handoff.

signal camera_mode_changed(is_tpp: bool)
signal commander_saluted(world_pos: Vector3)

const OUTFIT_SPECS: Array[Dictionary] = [
	{
		# 0: ceremonial_white — Quân phục Lễ nghi Trắng
		"id": "ceremonial_white",
		"cache_key": "cmd_white",
		"skin_tone": "medium",
		"uniform_style": "ceremonial_white",
		"shirt": Color(0.96, 0.97, 0.99),
		"trousers": Color(0.08, 0.14, 0.26),
		"shoes": Color(0.08, 0.09, 0.11),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.94, 0.78, 0.22),
		"short_sleeves": false,
		"shorts": false,
		"hat": "peaked_cap",
		"hat_color": Color(0.96, 0.97, 0.99),
	},
	{
		# 1: tactical_khaki — Quân phục Kaki Công tác
		"id": "tactical_khaki",
		"cache_key": "cmd_khaki",
		"skin_tone": "medium",
		"uniform_style": "khaki",
		"shirt": Color(0.74, 0.66, 0.46),
		"trousers": Color(0.54, 0.47, 0.32),
		"shoes": Color(0.18, 0.13, 0.09),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.84, 0.68, 0.24),
		"short_sleeves": false,
		"shorts": false,
		"hat": "field_cap",
		"hat_color": Color(0.64, 0.56, 0.38),
	},
	{
		# 2: marine_camo — Quân phục Dã chiến Rằn ri HQĐB
		"id": "marine_camo",
		"cache_key": "cmd_camo",
		"skin_tone": "tanned",
		"uniform_style": "marine_camo",
		"shirt": Color(0.24, 0.36, 0.20),
		"trousers": Color(0.20, 0.30, 0.17),
		"shoes": Color(0.13, 0.12, 0.10),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.32, 0.38, 0.22),
		"short_sleeves": false,
		"shorts": false,
		"hat": "helmet",
		"hat_color": Color(0.22, 0.32, 0.18),
	},
	{
		# 3: casual_island — Thường phục Áo phông Hải quân + Quần short
		"id": "casual_island",
		"cache_key": "cmd_casual",
		"skin_tone": "medium",
		"uniform_style": "sailor_stripe",
		"shirt": Color.WHITE,
		"trousers": Color(0.72, 0.64, 0.48),
		"shoes": Color(0.92, 0.94, 0.96),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": Color(0.14, 0.28, 0.52),
		"short_sleeves": true,
		"shorts": true,
		"hat": "none",
		"hat_color": Color.WHITE,
	},
]

const WALK_SPEED: float = 3.4
const SPRINT_SPEED: float = 6.8

@export var walk_speed: float = WALK_SPEED
@export var sprint_speed: float = SPRINT_SPEED
@export var jump_velocity: float = 5.4
@export var gravity: float = 16.0
@export var touch_look_sensitivity: float = 0.0048
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 68.0
@export var tpp_arm_length: float = 3.8
@export var respawn_position: Vector3 = Vector3(116.8, 2.95, -119.6)
@export var respawn_yaw_rad: float = 2.801

var is_third_person: bool = false
var is_sitting_chill: bool = false
var is_chauffeur_passenger: bool = false
var suppress_weather_hotkey_g: bool = false
var _is_active: bool = true
var _virtual_move: Vector2 = Vector2.ZERO
var _jump_requested: bool = false
var _pitch_rad: float = -0.06
var _anim_phase: float = 0.0
var _emote_anim: String = ""
var _emote_timer: float = 0.0
var _sit_anim: String = "sit_chair"
var _sit_prop: String = "none"
var _sit_seat_height: float = 0.49
var _saved_tpp_before_sit: bool = false
var _coffee_cup_mesh: MeshInstance3D = null
var _coffee_cup_array_mesh: ArrayMesh = null
var _rig: Dictionary = {}
var _rmb_looking: bool = false
var _step_dist_accum: float = 0.0
var _restore_tpp_after_sub: bool = false

@onready var _collision_shape: CollisionShape3D = $CollisionShape3D
@onready var _nav_obstacle: NavigationObstacle3D = get_node_or_null("PlayerNavObstacle") as NavigationObstacle3D
@onready var _camera_pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var _camera: Camera3D = $CameraPivot/SpringArm3D/Camera3D
@onready var _avatar_root: Node3D = $AvatarRoot


func _ready() -> void:
	add_to_group("player")
	# Jolt Physics Layer Architecture: Player (Layer 2) collides with World(1) + Vehicles(2) + NPCs(4/bit8)
	collision_layer = 2
	collision_mask = 1 | 2 | 8
	# Keep TPP camera SpringArm strictly on Layer 1 (World) so walking near NPCs never jitters the camera!
	if _spring_arm != null:
		_spring_arm.collision_mask = 1
	if _nav_obstacle == null:
		_nav_obstacle = NavigationObstacle3D.new()
		_nav_obstacle.name = "PlayerNavObstacle"
		add_child(_nav_obstacle)
	_nav_obstacle.radius = 0.55
	_nav_obstacle.height = 1.8
	_nav_obstacle.avoidance_enabled = true
	_nav_obstacle.affect_navigation_mesh = false
	rotation.y = respawn_yaw_rad
	_camera_pivot.rotation.x = _pitch_rad

	_rig = HumanoidRigHelper.build_character_rig(_avatar_root, true)

	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	if InteriorManager != null:
		if not InteriorManager.interior_entered.is_connected(_on_interior_entered_cam):
			InteriorManager.interior_entered.connect(_on_interior_entered_cam)
		if not InteriorManager.interior_exited.is_connected(_on_interior_exited_cam):
			InteriorManager.interior_exited.connect(_on_interior_exited_cam)
	apply_outfit(GameState.current_outfit)
	_apply_camera_mode(true)


func _exit_tree() -> void:
	if _coffee_cup_mesh != null and is_instance_valid(_coffee_cup_mesh):
		_coffee_cup_mesh.queue_free()
	_coffee_cup_mesh = null
	_coffee_cup_array_mesh = null


func _on_interior_entered_cam(building_id: String, _room_node: Node3D, _slots: Array) -> void:
	if building_id == "submarine_interior":
		_restore_tpp_after_sub = is_third_person
		if is_third_person:
			set_camera_mode(false)
	else:
		_apply_camera_mode(true)


func _on_interior_exited_cam(building_id: String) -> void:
	if building_id == "submarine_interior" and _restore_tpp_after_sub:
		_restore_tpp_after_sub = false
		set_camera_mode(true)
	else:
		_apply_camera_mode(false)


func _on_outfit_changed(outfit_idx: int, _outfit_name: String) -> void:
	apply_outfit(outfit_idx)


func apply_outfit(outfit_idx: int) -> void:
	if _rig.is_empty():
		return
	var idx := clampi(outfit_idx, 0, OUTFIT_SPECS.size() - 1)
	HumanoidRigHelper.apply_appearance(_rig, OUTFIT_SPECS[idx])


func apply_outfit_by_id(outfit_id: String) -> void:
	for i in range(OUTFIT_SPECS.size()):
		if str(OUTFIT_SPECS[i]["id"]) == outfit_id:
			GameState.set_outfit(i)
			return
	GameState.set_outfit(0)


func trigger_salute() -> void:
	if not _is_active or is_sitting_chill:
		return
	_emote_anim = "salute"
	_emote_timer = 1.9
	HumanoidRigHelper.set_hand_prop(_rig, "none")
	commander_saluted.emit(global_position)
	var tree := get_tree()
	if tree != null:
		tree.call_group("island_npcs", "on_commander_salute", global_position, 18.0)


func start_sit_tea(duration_sec: float = 4.5) -> void:
	_emote_anim = "drink_tea"
	_emote_timer = duration_sec
	_apply_handheld_prop("tea_cup")


func enter_sit_chill(
	seat_pos: Vector3,
	seat_yaw: float,
	seat_height: float = 0.49,
	anim_name: String = "sit_chair",
	prop_name: String = "none"
) -> void:
	is_sitting_chill = true
	_sit_anim = anim_name if not anim_name.is_empty() else "sit_chair"
	_sit_prop = prop_name if not prop_name.is_empty() else "none"
	_sit_seat_height = seat_height if seat_height > 0.05 else 0.49
	_saved_tpp_before_sit = is_third_person

	_virtual_move = Vector2.ZERO
	_jump_requested = false
	_rmb_looking = false
	_emote_anim = ""
	_emote_timer = 0.0
	velocity = Vector3.ZERO
	GameState.release_mouse_capture()

	global_position = seat_pos
	rotation = Vector3(0.0, seat_yaw, 0.0)
	visible = true
	if _collision_shape != null:
		_collision_shape.disabled = true
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = not InteriorManager.is_inside_interior
		_nav_obstacle.velocity = Vector3.ZERO
	if _avatar_root != null:
		_avatar_root.visible = true
		_avatar_root.rotation = Vector3.ZERO
	if _camera != null:
		_camera.current = false

	_apply_handheld_prop(_sit_prop)
	if not _rig.is_empty():
		var eff_seat_h := _get_scale_compensated_seat_height(_sit_seat_height)
		HumanoidRigHelper.apply_pose(_rig, _sit_anim, _anim_phase, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, eff_seat_h)


func exit_sit_chill(stand_pos: Vector3, stand_yaw: float = NAN) -> void:
	is_sitting_chill = false
	_sit_anim = "sit_chair"
	_sit_prop = "none"
	_apply_handheld_prop("none")

	global_position = stand_pos
	velocity = Vector3.ZERO
	if not is_nan(stand_yaw):
		rotation.y = stand_yaw
	if _collision_shape != null:
		_collision_shape.disabled = not _is_active
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = _is_active and not InteriorManager.is_inside_interior
		_nav_obstacle.velocity = Vector3.ZERO
	if not _rig.is_empty():
		HumanoidRigHelper.apply_pose(_rig, "idle", _anim_phase, 1.0, 1.0)

	is_third_person = _saved_tpp_before_sit
	_apply_camera_mode(true)
	if _is_active and _camera != null:
		_camera.current = true
		_camera.make_current()


func get_sit_chill_state() -> Dictionary:
	return {
		"sitting": is_sitting_chill,
		"anim": _sit_anim,
		"prop": _sit_prop,
		"seat_height": _sit_seat_height,
	}


func set_chauffeur_passenger_state(active: bool) -> void:
	is_chauffeur_passenger = active
	if active:
		set_player_active(false)
		is_chauffeur_passenger = true


func is_in_chauffeur_mode() -> bool:
	return is_chauffeur_passenger


func _get_scale_compensated_seat_height(world_seat_h: float) -> float:
	var scale_y := _avatar_root.scale.y if _avatar_root != null else 1.0
	return world_seat_h / maxf(scale_y, 0.5)


func _clear_custom_coffee_prop() -> void:
	if _coffee_cup_mesh != null and is_instance_valid(_coffee_cup_mesh):
		var p := _coffee_cup_mesh.get_parent()
		if p != null:
			p.remove_child(_coffee_cup_mesh)
		_coffee_cup_mesh.queue_free()
	_coffee_cup_mesh = null


func _get_or_build_coffee_cup_mesh() -> ArrayMesh:
	if _coffee_cup_array_mesh != null:
		return _coffee_cup_array_mesh
	var mesh := ArrayMesh.new()
	var m_glass := StandardMaterial3D.new()
	m_glass.albedo_color = Color(0.90, 0.96, 0.98, 0.55)
	m_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_glass.roughness = 0.14
	var m_coffee := StandardMaterial3D.new()
	m_coffee.albedo_color = Color(0.24, 0.13, 0.06)
	m_coffee.roughness = 0.22
	var m_straw := StandardMaterial3D.new()
	m_straw.albedo_color = Color(0.96, 0.97, 0.98)
	m_straw.roughness = 0.45

	var st := SurfaceTool.new()
	var c_glass := CylinderMesh.new()
	c_glass.top_radius = 0.036
	c_glass.bottom_radius = 0.028
	c_glass.height = 0.105
	c_glass.radial_segments = 12
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m_glass)
	st.append_from(c_glass, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.052, -0.02)))
	st.commit(mesh)

	var c_liq := CylinderMesh.new()
	c_liq.top_radius = 0.031
	c_liq.bottom_radius = 0.024
	c_liq.height = 0.072
	c_liq.radial_segments = 10
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m_coffee)
	st.append_from(c_liq, 0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.042, -0.02)))
	st.commit(mesh)

	var c_str := CylinderMesh.new()
	c_str.top_radius = 0.004
	c_str.bottom_radius = 0.004
	c_str.height = 0.085
	c_str.radial_segments = 6
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(m_straw)
	st.append_from(c_str, 0, Transform3D(Basis(Vector3(0.18, 0.0, 0.12).normalized(), 0.15), Vector3(0.010, 0.098, -0.02)))
	st.commit(mesh)

	_coffee_cup_array_mesh = mesh
	return mesh


func _apply_handheld_prop(prop_name: String) -> void:
	_clear_custom_coffee_prop()
	if _rig.is_empty():
		return
	if prop_name == "coffee_cup":
		HumanoidRigHelper.set_hand_prop(_rig, "none")
		var holder := _rig.get("prop_holder", null) as Node3D
		if holder != null and is_instance_valid(holder):
			var mi := MeshInstance3D.new()
			mi.name = "PropMesh_coffee_cup"
			mi.mesh = _get_or_build_coffee_cup_mesh()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3(0.0, 0.05, -0.02)
			holder.add_child(mi)
			_coffee_cup_mesh = mi
	else:
		HumanoidRigHelper.set_hand_prop(_rig, prop_name)


func set_player_active(active: bool) -> void:
	_is_active = active
	if active:
		is_chauffeur_passenger = false
	if is_sitting_chill and not active:
		is_sitting_chill = false
		_apply_handheld_prop("none")
	_virtual_move = Vector2.ZERO
	_jump_requested = false
	_rmb_looking = false
	_step_dist_accum = 0.0
	_emote_anim = ""
	_emote_timer = 0.0
	velocity = Vector3.ZERO
	visible = active
	set_physics_process(active)
	if not active:
		GameState.release_mouse_capture()
	if _collision_shape != null:
		_collision_shape.disabled = not active
	if _nav_obstacle != null:
		_nav_obstacle.avoidance_enabled = active and not InteriorManager.is_inside_interior
		_nav_obstacle.velocity = Vector3.ZERO
	if _camera != null:
		_camera.current = active
		if active:
			_camera.make_current()
	if active:
		_apply_camera_mode(true)


func is_player_active() -> bool:
	return _is_active


func set_virtual_move(move_vec: Vector2) -> void:
	if not _is_active or is_sitting_chill:
		_virtual_move = Vector2.ZERO
		return
	_virtual_move = move_vec.limit_length(1.0)


func apply_look_delta(delta_px: Vector2) -> void:
	if not _is_active or is_sitting_chill:
		return
	rotate_y(-delta_px.x * touch_look_sensitivity)
	_pitch_rad = clampf(
		_pitch_rad - delta_px.y * touch_look_sensitivity,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	_camera_pivot.rotation.x = _pitch_rad


func request_jump() -> void:
	if _is_active and not is_sitting_chill:
		_jump_requested = true


func toggle_camera_mode() -> bool:
	return set_camera_mode(not is_third_person)


func set_camera_mode(third_person: bool) -> bool:
	if is_third_person == third_person:
		_apply_camera_mode(false)
		return is_third_person
	is_third_person = third_person
	_apply_camera_mode(false)
	camera_mode_changed.emit(is_third_person)
	return is_third_person


func teleport_to(world_pos: Vector3, yaw_rad: float = NAN) -> void:
	global_position = world_pos
	velocity = Vector3.ZERO
	_emote_anim = ""
	_emote_timer = 0.0
	if not is_nan(yaw_rad):
		rotation.y = yaw_rad
	_pitch_rad = -0.06
	if _camera_pivot != null:
		_camera_pivot.rotation.x = _pitch_rad


func reset_to_pier() -> void:
	teleport_to(respawn_position, respawn_yaw_rad)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_active or is_sitting_chill or GameState.is_gameplay_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.device != InputEvent.DEVICE_ID_EMULATION:
			_rmb_looking = mb.pressed
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if mb.pressed else Input.MOUSE_MODE_VISIBLE
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if _rmb_looking or (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0 or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			apply_look_delta(mm.relative * GameState.touch_sensitivity)


func _unhandled_key_input(event: InputEvent) -> void:
	if GameState.is_gameplay_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T:
			GameState.advance_time_hours(2.0)
		elif event.keycode == KEY_Y:
			GameState.cycle_time_speed()
		elif event.keycode == KEY_G:
			if not suppress_weather_hotkey_g and not is_sitting_chill and not is_chauffeur_passenger:
				GameState.cycle_weather()
		elif _is_active and not is_sitting_chill:
			if event.keycode == KEY_V:
				toggle_camera_mode()
			elif event.keycode == KEY_F:
				trigger_salute()
			elif event.keycode == KEY_R:
				if not InteriorManager.is_inside_interior:
					reset_to_pier()


func _apply_camera_mode(immediate: bool) -> void:
	if _avatar_root != null:
		_avatar_root.visible = is_third_person or is_sitting_chill
	if _spring_arm != null and immediate:
		var target_arm := _desired_spring_length()
		_spring_arm.spring_length = target_arm
	if _camera != null:
		_camera.fov = 68.0 if is_third_person else 72.0


func _desired_spring_length() -> float:
	if not is_third_person:
		return 0.0
	if InteriorManager.is_indoors:
		return 0.0 if InteriorManager.current_building_id == "submarine_interior" else 1.35
	return tpp_arm_length


func _physics_process(delta: float) -> void:
	if is_sitting_chill:
		velocity = Vector3.ZERO
		if _nav_obstacle != null:
			_nav_obstacle.velocity = Vector3.ZERO
		if _avatar_root != null:
			if not _avatar_root.visible:
				_avatar_root.visible = true
			_avatar_root.rotation.y = 0.0
		if not _rig.is_empty():
			_anim_phase += delta * 1.55
			var eff_seat_h := _get_scale_compensated_seat_height(_sit_seat_height)
			HumanoidRigHelper.apply_pose(
				_rig,
				_sit_anim,
				_anim_phase,
				1.0,
				clampf(delta * 10.0, 0.0, 1.0),
				0.0,
				0.0,
				0.0,
				0.0,
				eff_seat_h
			)
		return

	var blocked := GameState.is_gameplay_input_blocked()
	if blocked:
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		_jump_requested = false
		if not is_on_floor():
			velocity.y -= gravity * delta
		velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
		move_and_slide()
		if _nav_obstacle != null:
			_nav_obstacle.velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		var wants_jump := _jump_requested or Input.is_key_pressed(KEY_SPACE)
		if wants_jump:
			velocity.y = jump_velocity
			_emote_anim = ""
			_emote_timer = 0.0
	_jump_requested = false

	var kb_x := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
		- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var kb_y := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) \
		- float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	var kb_active := absf(kb_x) > 0.01 or absf(kb_y) > 0.01
	var input_vec := Vector2(kb_x, kb_y).limit_length(1.0) if kb_active else _virtual_move

	if Input.is_key_pressed(KEY_Q):
		rotate_y(1.8 * delta)
	elif Input.is_key_pressed(KEY_E) and not GameState.has_interact_prompt:
		rotate_y(-1.8 * delta)

	# Strictly separate Walk (3.4 m/s) vs Sprint (6.8 m/s ONLY when holding Shift on PC or joystick > 0.90 on Mobile,
	# and MUST stop sprinting whenever stamina <= 10.0!)
	var wants_sprint := Input.is_key_pressed(KEY_SHIFT) if kb_active else (_virtual_move.length() > 0.90)
	var is_sprinting := wants_sprint and GameState.stamina > 10.0
	var speed_mult := 1.15 if GameState.buff_timer > 0.0 else 1.0
	var target_speed := (sprint_speed if is_sprinting else walk_speed) * speed_mult

	var move_dir := (transform.basis * Vector3(input_vec.x, 0.0, input_vec.y))
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.0001:
		var strength := clampf(input_vec.length(), 0.0, 1.0)
		move_dir = move_dir.normalized() * (target_speed * strength)
		velocity.x = move_toward(velocity.x, move_dir.x, 28.0 * delta)
		velocity.z = move_toward(velocity.z, move_dir.z, 28.0 * delta)
		if _emote_anim == "drink_tea":
			_emote_anim = ""
			_emote_timer = 0.0
			HumanoidRigHelper.set_hand_prop(_rig, "none")
		if is_sprinting:
			GameState.add_stamina(-2.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)

	move_and_slide()
	if _nav_obstacle != null:
		var obs_active := _is_active and not InteriorManager.is_inside_interior
		if _nav_obstacle.avoidance_enabled != obs_active:
			_nav_obstacle.avoidance_enabled = obs_active
		if obs_active:
			var real_v := get_real_velocity()
			_nav_obstacle.velocity = Vector3(real_v.x, 0.0, real_v.z)

	# Footstep cadence audio (grass / concrete / wood)
	var horiz_spd := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_spd > 0.65:
		_step_dist_accum += horiz_spd * delta
		var stride_m := 2.35 if is_sprinting else 1.75
		if _step_dist_accum >= stride_m:
			_step_dist_accum = 0.0
			if AudioManager != null and AudioManager.has_method("play_footstep"):
				AudioManager.call("play_footstep", _detect_footstep_surface())
	else:
		_step_dist_accum = minf(_step_dist_accum, 1.1)

	# Mandatory indoor guard (interiors are staged at Y = -180.0!)
	if not InteriorManager.is_inside_interior and global_position.y < -1.5:
		reset_to_pier()

	# Smooth wall-safe SpringArm3D transition (auto-retracts in tight indoor rooms!)
	var desired_arm := _desired_spring_length()
	_spring_arm.spring_length = lerpf(_spring_arm.spring_length, desired_arm, clampf(delta * 10.0, 0.0, 1.0))

	if _emote_timer > 0.0:
		_emote_timer -= delta
		if _emote_timer <= 0.0:
			_emote_anim = ""
			HumanoidRigHelper.set_hand_prop(_rig, "none")

	# Update articulated 17-bone Skeleton3D animation & smooth movement facing when visible in TPP
	if is_third_person and not _rig.is_empty():
		var anim_name := "idle"
		var move_ratio := 1.0
		if not _emote_anim.is_empty():
			anim_name = _emote_anim
			_anim_phase += delta * 2.4
			_avatar_root.rotation.y = lerp_angle(_avatar_root.rotation.y, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		elif not is_on_floor():
			anim_name = "jump" if velocity.y > 0.25 else "fall"
			_anim_phase += delta * 2.5
		elif horiz_spd > 4.6:
			anim_name = "run"
			move_ratio = clampf(horiz_spd / sprint_speed, 0.55, 1.0)
			# Exact stride-coupled phase: 1.08m per half-stride -> ZERO foot skating!
			_anim_phase += (horiz_spd / 1.08) * PI * delta
		elif horiz_spd > 0.25:
			anim_name = "walk"
			move_ratio = clampf(horiz_spd / walk_speed, 0.30, 1.0)
			# Exact stride-coupled phase: 0.72m per half-stride -> ZERO foot skating!
			_anim_phase += (horiz_spd / 0.72) * PI * delta
		else:
			_anim_phase += delta * 1.4

		# Smoothly face horizontal movement direction in TPP (eliminates backward moonwalk!)
		if _emote_anim.is_empty() and horiz_spd > 0.35:
			var local_vel := global_transform.basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
			if local_vel.length_squared() > 0.04:
				var desired_avatar_yaw := atan2(-local_vel.x, -local_vel.z)
				_avatar_root.rotation.y = lerp_angle(_avatar_root.rotation.y, desired_avatar_yaw, clampf(delta * 11.0, 0.0, 1.0))

		HumanoidRigHelper.apply_pose(_rig, anim_name, _anim_phase, move_ratio, clampf(delta * 14.0, 0.0, 1.0))
	elif _avatar_root != null:
		_avatar_root.rotation.y = 0.0


func _detect_footstep_surface() -> String:
	if InteriorManager.is_inside_interior:
		var bid := InteriorManager.current_building_id
		if bid == "commander_home" or bid == "commander_office" or bid.begins_with("civilian_house_") or bid == "guest_house" or bid == "library_hall":
			return "wood"
		return "concrete"
	var p := global_position
	# Commander Residence wooden porch & sea-view deck
	if p.x >= 113.8 and p.x <= 129.0 and p.z >= -128.0 and p.z <= -117.0 and p.y >= 2.72:
		return "wood"
	# Concrete plazas, roads, airfield, piers, Marine Base, DK1
	if p.y >= 2.46 or p.z > -112.0:
		return "concrete"
	return "grass"
