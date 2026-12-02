extends CharacterBody3D
class_name IslandNPC

## V3.0 Wave 1 Lifelike Island NPC (`IslandNPC.tscn`):
## - CharacterBody3D on Jolt Physics Layer 4 (bit 8), colliding cleanly with World(1) + Player/Vehicles(2) + NPCs(4)
## - Moves via velocity + move_and_slide() with NavigationAgent3D RVO + multi-directional soft separation & Player yield
## - Supports all 4 smooth-skinned GLB variants (male_adult, female_adult, child, monk_elder)
## - Dynamic Student Outfit Swapping (school uniform 06:15-11:30 vs casual home clothes) & commute-only 3D backpack
## - Exact dynamic seat_height sitting poses (NEVER stands up inside chairs on reactions/alt_activity!)
## - Smooth < 5m Head/Neck/Shoulder gaze look-at toward Thủ Trưởng + 3-Tier Metal 60 FPS LOD

const LOD0_DIST_SQ: float = 45.0 * 45.0
const LOD1_DIST_SQ: float = 120.0 * 120.0
const BUBBLE_DIST_SQ: float = 22.0 * 22.0
const GAZE_DIST_SQ: float = 5.0 * 5.0
const INTERACT_RADIUS: float = 3.2
const LOD1_ANIM_INTERVAL: float = 0.066 # ~15 Hz
const LOD2_LOGIC_INTERVAL: float = 0.50 # 2 Hz
const NPC_GRAVITY: float = 18.0
const NPC_MIN_SEP_DIST: float = 0.72
const NPC_SOFT_SEP_DIST: float = 1.08

# Identity & profile (configured by LivingIslandAI before/at spawn)
var npc_id: String = ""
var display_name: String = "Chiến sĩ Hải quân"
var role_title: String = "Chiến sĩ"
var faction_group: String = "military" # military | marine | radar | aviation | fisherman | medical | school | civilian | visitor | cultural | sub_crew
var is_military: bool = true
var is_child: bool = false
var body_type: String = "male_adult"
var home_building: String = "marine_barracks"
var work_building: String = "hq_command"
var preferred_slot: String = ""
var appearance_spec: Dictionary = {}
var school_appearance_spec: Dictionary = {}
var casual_appearance_spec: Dictionary = {}
var _active_outfit_mode: String = "default"
var dialogue_pool: PackedStringArray = PackedStringArray()
var area_report: String = ""

# Live schedule goal state (updated by LivingIslandAI when time phase / shift changes)
var goal_mode: String = "outdoor_spot" # outdoor_spot | outdoor_loop | indoor | offshore | volleyball
var goal_building_id: String = ""
var goal_slot_name: String = ""
var goal_activity: String = "idle"
var goal_alt_activity: String = "idle"
var goal_prop: String = "none"
var goal_alt_prop: String = "none"
var goal_pos: Vector3 = Vector3.ZERO
var goal_yaw: float = 0.0
var goal_move_anim: String = "walk"
var goal_move_speed: float = 2.4
var goal_patrol_radius: float = 2.2
var goal_loop_points: PackedVector3Array = PackedVector3Array()
var goal_loop_index: int = 0
var volleyball_team: int = -1 # 0 = West team, 1 = East team, -1 = not playing
var volleyball_slot_idx: int = -1

# Runtime state (zero per-frame heap allocations!)
var _rig: Dictionary = {}
var _visual_root: Node3D = null
var _nav_agent: NavigationAgent3D = null
var _bubble_label: Label3D = null
var _body_collider: CollisionShape3D = null
var _nav_map: RID = RID()

var _lod_tier: int = 0
var _staged_indoors: bool = false
var _is_visible_context: bool = true
var _saved_outdoor_pos: Vector3 = Vector3.ZERO
var _saved_outdoor_yaw: float = 0.0

# Real Door-Walking Transition State: 0 = outdoor, 1 = walking_to_door, 2 = inside_building
var _indoor_state: int = 0
var _last_door_pos: Vector3 = Vector3.ZERO
var _door_pause_timer: float = 0.0
var _door_walk_timeout: float = 0.0

var _anim_phase: float = 0.0
var _anim_accum: float = 0.0
var _logic_accum: float = 0.0
var _current_anim: String = "idle"
var _current_prop: String = "none"

var _micro_timer: float = 10.0
var _micro_stage: int = 0
var _micro_subtarget: Vector3 = Vector3.ZERO
var _using_micro_subtarget: bool = false

var _reaction_timer: float = 0.0
var _reaction_anim: String = ""
var _reaction_yaw: float = 0.0
var _pair_timer: float = 0.0
var _pair_yaw: float = 0.0
var _bubble_timer: float = 0.0

var _vball_jump_t: float = 0.0
var _vball_jumping: bool = false
var _look_yaw_cur: float = 0.0
var _look_pitch_cur: float = 0.0
var _encouraged_day: int = -1
var _dialogue_cursor: int = 0

var _safe_velocity: Vector3 = Vector3.ZERO
var _has_safe_vel: bool = false
var _moving_speed: float = 0.0
var _player_ref: Node3D = null
var _peer_npcs: Array[IslandNPC] = []
var _rng_seed: int = 1
var _current_seat_height: float = 0.46
var _current_slot_is_seated: bool = false


func _ready() -> void:
	add_to_group("island_npcs")
	# Jolt Physics Layer Architecture: Layer 4 (bit 8) = NPCs; collide with World(1) + Player/Vehicles(2) + NPCs(8)
	collision_layer = 8
	collision_mask = 1 | 2 | 8
	floor_max_angle = deg_to_rad(45.0)
	floor_snap_length = 0.35
	slide_on_ceiling = false

	_visual_root = get_node_or_null("VisualRoot") as Node3D
	_nav_agent = get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	_bubble_label = get_node_or_null("SpeechBubble") as Label3D
	_body_collider = get_node_or_null("CollisionShape3D") as CollisionShape3D

	if _body_collider == null:
		_body_collider = CollisionShape3D.new()
		_body_collider.name = "CollisionShape3D"
		add_child(_body_collider)

	# Unscaled direct-child CapsuleShape3D (NEVER under scaled _visual_root!)
	if body_type == "child":
		var child_cap := CapsuleShape3D.new()
		child_cap.radius = 0.26
		child_cap.height = 1.24
		_body_collider.shape = child_cap
		_body_collider.position = Vector3(0.0, 0.62, 0.0)
	else:
		if _body_collider.shape == null:
			var adult_cap := CapsuleShape3D.new()
			adult_cap.radius = 0.32
			adult_cap.height = 1.72
			_body_collider.shape = adult_cap
		_body_collider.position = Vector3(0.0, 0.86, 0.0)

	if _visual_root == null:
		_visual_root = Node3D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

	if _nav_agent == null:
		_nav_agent = NavigationAgent3D.new()
		_nav_agent.name = "NavigationAgent3D"
		add_child(_nav_agent)

	_nav_agent.avoidance_enabled = true
	_nav_agent.radius = 0.42 if not is_child else 0.34
	_nav_agent.height = 1.75 if not is_child else 1.25
	_nav_agent.path_desired_distance = 0.90
	_nav_agent.target_desired_distance = 0.72
	_nav_agent.neighbor_distance = 4.6
	_nav_agent.max_neighbors = 6
	_nav_agent.time_horizon_agents = 1.0
	_nav_agent.time_horizon_obstacles = 0.9
	_nav_agent.max_speed = 4.6
	_nav_agent.avoidance_priority = 0.45 + float(_rng_seed % 5) * 0.06
	if not _nav_agent.velocity_computed.is_connected(_on_velocity_computed):
		_nav_agent.velocity_computed.connect(_on_velocity_computed)

	if _bubble_label == null:
		_bubble_label = Label3D.new()
		_bubble_label.name = "SpeechBubble"
		add_child(_bubble_label)
	_bubble_label.position = Vector3(0.0, 1.54 if body_type == "child" else 2.08, 0.0)
	_bubble_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble_label.font_size = 20
	_bubble_label.pixel_size = 0.0026
	_bubble_label.outline_size = 6
	_bubble_label.modulate = Color(0.98, 0.99, 1.0, 1.0)
	_bubble_label.outline_modulate = Color(0.03, 0.09, 0.16, 0.96)
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.width = 420.0
	_bubble_label.visible = false
	_bubble_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Build smooth-skinned 17-bone Skeleton3D humanoid rig (cast_shadow = false for Metal 60 FPS Rule #1!)
	_rig = HumanoidRigHelper.build_character_rig(_visual_root, false, body_type)
	# Subtle natural individual height variation (+/-3%; child GLB already has authentic 1.24m proportions!)
	var h_var := 0.97 + float(_rng_seed % 7) * 0.010
	_visual_root.scale = Vector3(h_var, h_var, h_var)

	if not appearance_spec.is_empty():
		HumanoidRigHelper.apply_appearance(_rig, appearance_spec)
	if is_child:
		sync_student_outfit_and_backpack(GameState.time_of_day)

	_anim_phase = float(_rng_seed % 100) * 0.17
	_micro_timer = 7.0 + float(_rng_seed % 9)
	_saved_outdoor_pos = global_position
	_saved_outdoor_yaw = rotation.y
	_last_door_pos = global_position
	_nav_map = get_world_3d().navigation_map if get_world_3d() != null else RID()


func set_peer_npcs_ref(peers: Array[IslandNPC]) -> void:
	_peer_npcs = peers


func swap_appearance(new_spec: Dictionary) -> void:
	if new_spec.is_empty():
		return
	appearance_spec = new_spec
	if not _rig.is_empty():
		HumanoidRigHelper.apply_appearance(_rig, new_spec)


func sync_student_outfit_and_backpack(hour: float) -> void:
	if not is_child or _rig.is_empty():
		return
	# 1. School uniform strictly during 06:15 - 11:30; bright casual home outfit outside school hours!
	if not school_appearance_spec.is_empty() and not casual_appearance_spec.is_empty():
		var in_school_hours := (hour >= 6.25 and hour < 11.50)
		var desired_mode := "school" if in_school_hours else "casual"
		if _active_outfit_mode != desired_mode:
			_active_outfit_mode = desired_mode
			swap_appearance(school_appearance_spec if in_school_hours else casual_appearance_spec)

	# 2. 3D Backpack ONLY outdoors during commute to school (06:15-07:10) or walking home (11:15-11:45)!
	var is_outdoors_now := (not _staged_indoors) and (goal_mode != "offshore") and not (goal_mode == "indoor" and _indoor_state == 2)
	var allow_bp := HumanoidRigHelper.should_child_wear_backpack(hour, is_outdoors_now)
	HumanoidRigHelper.set_backpack_visible(_rig, allow_bp)


func configure_profile(profile: Dictionary, player_ref: Node3D, seed_val: int) -> void:
	npc_id = str(profile.get("id", "npc_%d" % seed_val))
	name = "NPC_" + npc_id
	display_name = str(profile.get("name", "Chiến sĩ"))
	role_title = str(profile.get("role", "Cán bộ"))
	faction_group = str(profile.get("group", "military"))
	is_military = bool(profile.get("military", true))
	is_child = bool(profile.get("child", false))
	home_building = str(profile.get("home", "marine_barracks"))
	work_building = str(profile.get("work", "hq_command"))
	preferred_slot = str(profile.get("slot", ""))
	appearance_spec = profile.get("appearance", {})
	school_appearance_spec = profile.get("school_appearance", appearance_spec if is_child else {})
	casual_appearance_spec = profile.get("casual_appearance", {})
	_active_outfit_mode = "default"
	body_type = str(profile.get("body_type", appearance_spec.get("body_type", "child" if is_child else "male_adult")))
	dialogue_pool = profile.get("dialogues", PackedStringArray())
	area_report = str(profile.get("area_report", ""))
	_player_ref = player_ref
	_rng_seed = seed_val
	_dialogue_cursor = seed_val % maxi(1, dialogue_pool.size())


func set_schedule_goal(goal: Dictionary, immediate_snap: bool = false) -> void:
	var prev_mode := goal_mode
	var prev_indoor_state := _indoor_state

	goal_mode = str(goal.get("mode", "outdoor_spot"))
	goal_building_id = str(goal.get("building_id", ""))
	goal_slot_name = str(goal.get("slot_name", preferred_slot))
	goal_activity = str(goal.get("activity", "idle"))
	goal_alt_activity = str(goal.get("alt_activity", goal_activity))
	goal_prop = str(goal.get("prop", "none"))
	goal_alt_prop = str(goal.get("alt_prop", goal_prop))
	goal_pos = goal.get("pos", global_position)
	goal_yaw = float(goal.get("yaw", 0.0))
	goal_move_anim = str(goal.get("move_anim", "walk"))
	goal_move_speed = float(goal.get("speed", 2.4))
	goal_patrol_radius = float(goal.get("patrol_radius", 2.0))
	goal_loop_points = goal.get("loop_points", PackedVector3Array())
	volleyball_team = int(goal.get("volleyball_team", -1))
	volleyball_slot_idx = int(goal.get("volleyball_slot", -1))

	_using_micro_subtarget = false
	_micro_stage = 0
	_micro_timer = 8.5 + float((_rng_seed + int(GameState.time_of_day * 10.0)) % 8)

	if goal_mode == "outdoor_loop" and not goal_loop_points.is_empty():
		goal_loop_index = _rng_seed % goal_loop_points.size()
		goal_pos = goal_loop_points[goal_loop_index]

	# Snap goal position onto baked NavMesh cleanly when on island (skip submarine crew / offshore)
	if goal_mode != "offshore" and goal_building_id != "submarine_interior":
		goal_pos = _snap_to_navmesh(goal_pos)

	if _staged_indoors:
		_saved_outdoor_pos = goal_pos
		_saved_outdoor_yaw = goal_yaw
		_last_door_pos = goal_pos
		_indoor_state = 2 if goal_mode == "indoor" else 0
		if is_child:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		return

	if immediate_snap or goal_building_id == "submarine_interior":
		_reaction_timer = 0.0
		_pair_timer = 0.0
		_bubble_timer = 0.0
		_door_pause_timer = 0.0
		_door_walk_timeout = 0.0
		if _bubble_label != null:
			_bubble_label.visible = false
		global_position = goal_pos
		velocity = Vector3.ZERO
		rotation.y = goal_yaw
		_saved_outdoor_pos = goal_pos
		_saved_outdoor_yaw = goal_yaw
		_last_door_pos = goal_pos
		_indoor_state = 2 if goal_mode == "indoor" else 0
		if _nav_agent != null and goal_mode != "indoor" and goal_mode != "offshore":
			_nav_agent.target_position = goal_pos
		_apply_context_visibility(false)
		if is_child:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		return

	# REAL DOOR-WALKING TRANSITIONS (ZERO MID-AIR VANISHING OR POP-IN!)
	if goal_mode == "indoor":
		_last_door_pos = goal_pos
		if prev_indoor_state == 2 or prev_mode == "offshore" or InteriorManager.is_inside_interior:
			# Already indoors or player isn't watching outdoors -> directly inside
			_indoor_state = 2
			global_position = goal_pos
			velocity = Vector3.ZERO
			_apply_context_visibility(false)
		else:
			# Physically walk across the island via NavMesh all the way to the building's exterior door!
			_indoor_state = 1
			_door_pause_timer = 0.0
			_door_walk_timeout = 36.0
			if _nav_agent != null:
				_nav_agent.max_speed = maxf(goal_move_speed, 2.2)
				_nav_agent.target_position = goal_pos
			_apply_context_visibility(false)
	elif goal_mode == "offshore":
		_indoor_state = 0
		velocity = Vector3.ZERO
		_apply_context_visibility(false)
	else:
		# Transitioning BACK outdoors -> spawn cleanly right at the building's exterior door and walk out!
		if prev_indoor_state == 2 and _last_door_pos.length_squared() > 1.0:
			global_position = _snap_to_navmesh(_last_door_pos)
			velocity = Vector3.ZERO
		_indoor_state = 0
		_door_pause_timer = 0.0
		if _nav_agent != null:
			_nav_agent.max_speed = maxf(goal_move_speed, 1.8)
			_nav_agent.target_position = goal_pos
		_apply_context_visibility(false)
	if is_child:
		sync_student_outfit_and_backpack(GameState.time_of_day)


func _snap_to_navmesh(raw_pos: Vector3) -> Vector3:
	if not _nav_map.is_valid():
		var w3d := get_world_3d()
		if w3d != null:
			_nav_map = w3d.navigation_map
	if not _nav_map.is_valid() or NavigationServer3D.map_get_iteration_id(_nav_map) == 0:
		return raw_pos
	var closest := NavigationServer3D.map_get_closest_point(_nav_map, raw_pos)
	if closest.length_squared() < 0.001 and raw_pos.length_squared() > 1.0:
		return raw_pos
	if Vector2(closest.x - raw_pos.x, closest.z - raw_pos.z).length() > 24.0:
		return raw_pos
	# Guard against ever snapping below island seawall elevation into water!
	if closest.y < 2.22:
		closest.y = maxf(raw_pos.y, 2.48)
	return closest


## Called automatically by InteriorManager.sync_npcs_for_building() whenever player enters/transfers/exits!
func on_interior_context_changed(building_id: String, activity_slots: Array, room_node: Node3D) -> void:
	_reaction_timer = 0.0
	_pair_timer = 0.0
	_bubble_timer = 0.0
	if _bubble_label != null:
		_bubble_label.visible = false
	if building_id.is_empty() or room_node == null:
		if _staged_indoors:
			_staged_indoors = false
			_current_slot_is_seated = false
			_current_seat_height = 0.46
			global_position = _saved_outdoor_pos
			velocity = Vector3.ZERO
			rotation.y = _saved_outdoor_yaw
		_apply_context_visibility(false)
		if is_child:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		return

	# Check whether this NPC belongs inside the currently entered building right now
	if goal_mode == "indoor" and goal_building_id == building_id:
		if not _staged_indoors:
			_saved_outdoor_pos = global_position
			_saved_outdoor_yaw = rotation.y
		_staged_indoors = true
		_indoor_state = 2
		velocity = Vector3.ZERO
		_place_at_interior_slot(activity_slots, room_node)
		_apply_context_visibility(true)
		_current_anim = _sanitize_seated_anim(goal_activity)
		_set_prop_safe(goal_prop)
		if is_child:
			sync_student_outfit_and_backpack(GameState.time_of_day)
		var eff_seat_h := _get_local_seat_height()
		HumanoidRigHelper.apply_pose(_rig, _current_anim, _anim_phase, 1.0, 1.0, 0.0, 0.0, 0.0, 0.0, eff_seat_h)
		_sync_collider_enabled()
	else:
		if _staged_indoors:
			_staged_indoors = false
			_current_slot_is_seated = false
			_current_seat_height = 0.46
			global_position = _saved_outdoor_pos
			velocity = Vector3.ZERO
			rotation.y = _saved_outdoor_yaw
		_apply_context_visibility(false)
		if is_child:
			sync_student_outfit_and_backpack(GameState.time_of_day)


func _get_local_seat_height() -> float:
	var scale_y := _visual_root.scale.y if _visual_root != null else 1.0
	return _current_seat_height / maxf(scale_y, 0.5)


func _sanitize_seated_anim(anim_name: String) -> String:
	if not _current_slot_is_seated:
		return anim_name
	if HumanoidRigHelper.is_seated_activity(anim_name):
		return anim_name
	return "sit_talk"


func _place_at_interior_slot(activity_slots: Array, room_node: Node3D) -> void:
	var chosen_slot: Dictionary = {}
	var same_slot_count := 0

	# 1. Exact preferred slot name match
	for entry in activity_slots:
		if str(entry.get("name", "")) == goal_slot_name:
			chosen_slot = entry
			break

	# 2. Fallback by activity type or deterministic hash among room slots
	if chosen_slot.is_empty() and not activity_slots.is_empty():
		for entry in activity_slots:
			if str(entry.get("activity", "")) == goal_activity:
				chosen_slot = entry
				break
	if chosen_slot.is_empty() and not activity_slots.is_empty():
		chosen_slot = activity_slots[_rng_seed % activity_slots.size()]

	var slot_pos := room_node.global_position + Vector3(0.0, 0.02, 0.0)
	var slot_yaw := 0.0
	var slot_seat_h := 0.0
	var slot_default_act := ""
	if not chosen_slot.is_empty():
		slot_seat_h = float(chosen_slot.get("seat_height", 0.0))
		slot_default_act = str(chosen_slot.get("activity", ""))
		var m := chosen_slot.get("marker") as Marker3D
		if m != null and is_instance_valid(m):
			slot_pos = m.global_position
			slot_yaw = m.global_rotation.y
		elif chosen_slot.has("transform"):
			var xform: Transform3D = room_node.global_transform * (chosen_slot["transform"] as Transform3D)
			slot_pos = xform.origin
			slot_yaw = xform.basis.get_euler().y

		var tree := get_tree()
		if tree != null:
			for other in tree.get_nodes_in_group("island_npcs"):
				if other == self or not (other is IslandNPC):
					continue
				var onpc := other as IslandNPC
				if onpc._staged_indoors and onpc.global_position.distance_squared_to(slot_pos) < 0.40:
					same_slot_count += 1

	_current_slot_is_seated = (slot_seat_h > 0.05) or HumanoidRigHelper.is_seated_activity(slot_default_act) or HumanoidRigHelper.is_seated_activity(goal_activity)
	_current_seat_height = slot_seat_h if slot_seat_h > 0.05 else 0.46

	if same_slot_count > 0:
		var side_sign := 1.0 if (same_slot_count % 2 == 1) else -1.0
		var ring := float((same_slot_count + 1) / 2)
		var right_v := Vector3(cos(slot_yaw), 0.0, -sin(slot_yaw))
		slot_pos += right_v * (side_sign * 0.78 * ring)

	global_position = slot_pos
	rotation.y = slot_yaw


func _sync_collider_enabled() -> void:
	if _body_collider == null:
		return
	var vis := (_visual_root != null and _visual_root.visible)
	var disable_col := (not vis) or (_current_anim == "sleep_lie") or (goal_mode == "volleyball")
	if _body_collider.disabled != disable_col:
		_body_collider.disabled = disable_col


func _apply_context_visibility(staged_in_active_room: bool) -> void:
	if staged_in_active_room:
		_is_visible_context = true
		_lod_tier = 0
		if _visual_root != null:
			_visual_root.visible = true
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		_sync_collider_enabled()
		return

	if InteriorManager.is_inside_interior:
		_is_visible_context = false
		_lod_tier = 2
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		_sync_collider_enabled()
		return

	# Player is outdoors -> show outdoor NPCs AND NPCs currently walking to a building door (_indoor_state == 1)!
	var outdoors_now := (goal_mode != "offshore") and not (goal_mode == "indoor" and _indoor_state == 2)
	_is_visible_context = outdoors_now
	if not outdoors_now:
		_lod_tier = 2
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
	_sync_collider_enabled()


func _on_velocity_computed(safe_vel: Vector3) -> void:
	_safe_velocity = safe_vel
	_has_safe_vel = true


func _physics_process(delta: float) -> void:
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.0 and _bubble_label != null:
			_bubble_label.visible = false

	if _reaction_timer > 0.0:
		_reaction_timer -= delta
	if _pair_timer > 0.0:
		_pair_timer -= delta

	if _vball_jumping:
		_vball_jump_t += delta / 0.62
		if _vball_jump_t >= 1.0:
			_vball_jump_t = 0.0
			_vball_jumping = false

	# Case 1: Staged inside the active walkable interior room with the player
	if _staged_indoors:
		_update_staged_indoor(delta)
		return

	# Case 2: Player is indoors (in another room) OR NPC is already inside building / offshore -> hidden idle
	if InteriorManager.is_inside_interior or goal_mode == "offshore" or (goal_mode == "indoor" and _indoor_state == 2):
		_lod_tier = 2
		_is_visible_context = false
		if _visual_root != null and _visual_root.visible:
			_visual_root.visible = false
		if _bubble_label != null and _bubble_label.visible:
			_bubble_label.visible = false
		if _nav_agent != null and _nav_agent.avoidance_enabled:
			_nav_agent.avoidance_enabled = false
		_sync_collider_enabled()
		return

	# Case 3: Player & NPC are both outdoors (including walking toward exterior door!) -> 3-Tier Metal 60 FPS LOD
	_is_visible_context = true
	var dist_sq := 0.0
	if _player_ref != null and is_instance_valid(_player_ref):
		dist_sq = global_position.distance_squared_to(_player_ref.global_position)

	var new_tier := 0
	if dist_sq > LOD1_DIST_SQ:
		new_tier = 2
	elif dist_sq > LOD0_DIST_SQ:
		new_tier = 1
	else:
		new_tier = 0

	if new_tier != _lod_tier:
		_lod_tier = new_tier
		if _visual_root != null:
			_visual_root.visible = (_lod_tier < 2)
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = (_lod_tier < 2)
		if _bubble_label != null and _lod_tier > 0:
			_bubble_label.visible = false
		_sync_collider_enabled()
	elif _lod_tier < 2 and _visual_root != null and not _visual_root.visible:
		_visual_root.visible = true
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = true
		_sync_collider_enabled()

	if _lod_tier == 2:
		_logic_accum += delta
		if _logic_accum < LOD2_LOGIC_INTERVAL:
			return
		var step_dt := _logic_accum
		_logic_accum = 0.0
		_tick_outdoor_movement(step_dt, false)
		return

	if _bubble_label != null and _bubble_timer > 0.0:
		_bubble_label.visible = (dist_sq <= BUBBLE_DIST_SQ)

	_tick_outdoor_movement(delta, true)
	if _indoor_state == 0:
		_tick_micro_actions(delta)

	var anim_rate := 1.0
	if _lod_tier == 1:
		_anim_accum += delta
		if _anim_accum < LOD1_ANIM_INTERVAL:
			return
		anim_rate = _anim_accum / maxf(delta, 0.001)
		_anim_accum = 0.0

	var dt_pose := delta * anim_rate
	_advance_and_apply_pose(dt_pose, dist_sq)


func _update_staged_indoor(delta: float) -> void:
	_moving_speed = 0.0
	var dist_sq := 999.0
	if _player_ref != null and is_instance_valid(_player_ref):
		dist_sq = global_position.distance_squared_to(_player_ref.global_position)

	var is_seated_here := _current_slot_is_seated or HumanoidRigHelper.is_seated_activity(goal_activity)
	if _reaction_timer > 0.0:
		if goal_activity == "sleep_lie":
			_current_anim = "sleep_lie"
		elif is_seated_here:
			# Keep seated NPCs cleanly seated in their chair — head/shoulders turn naturally via gaze!
			_current_anim = "sit_talk"
		else:
			rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(delta * 8.0, 0.0, 1.0))
			_current_anim = _reaction_anim
	elif _pair_timer > 0.0:
		if goal_activity == "sleep_lie":
			_current_anim = "sleep_lie"
		elif is_seated_here:
			_current_anim = "sit_talk"
		else:
			rotation.y = lerp_angle(rotation.y, _pair_yaw, clampf(delta * 6.0, 0.0, 1.0))
			_current_anim = "talk_pair"
	else:
		_micro_timer -= delta
		if _micro_timer <= 0.0:
			_micro_stage = (_micro_stage + 1) % 2
			_micro_timer = 10.0 + float((_rng_seed + _micro_stage * 3) % 7)
		if _micro_stage == 1 and goal_alt_activity != goal_activity:
			_current_anim = _sanitize_seated_anim(goal_alt_activity)
			_set_prop_safe(goal_alt_prop)
		else:
			_current_anim = _sanitize_seated_anim(goal_activity)
			_set_prop_safe(goal_prop)

	if _bubble_label != null:
		_bubble_label.visible = (_bubble_timer > 0.0)
	_advance_and_apply_pose(delta, dist_sq)
	_sync_collider_enabled()


func _compute_soft_npc_separation() -> Vector2:
	# Zero-allocation multi-directional soft separation (min_dist = 0.72m) between nearby visible outdoor NPCs
	var sep := Vector2.ZERO
	var count := _peer_npcs.size()
	if count == 0:
		return sep
	var my_x := global_position.x
	var my_z := global_position.z
	var soft_r2 := NPC_SOFT_SEP_DIST * NPC_SOFT_SEP_DIST
	for i in range(count):
		var other := _peer_npcs[i]
		if other == self or other == null or not other._is_visible_context or other._staged_indoors or other._lod_tier >= 2:
			continue
		var dx := my_x - other.global_position.x
		var dz := my_z - other.global_position.z
		var d2 := dx * dx + dz * dz
		if d2 >= soft_r2:
			continue
		if d2 < 0.0004:
			var ang := float((_rng_seed * 47 + i * 29) % 360) * (PI / 180.0)
			sep.x += cos(ang) * 2.2
			sep.y += sin(ang) * 2.2
			continue
		var d := sqrt(d2)
		var inv_d := 1.0 / d
		var nx := dx * inv_d
		var nz := dz * inv_d
		var push := 0.0
		if d < NPC_MIN_SEP_DIST:
			push = ((NPC_MIN_SEP_DIST - d) / NPC_MIN_SEP_DIST) * 2.6 + 0.55
		else:
			push = ((NPC_SOFT_SEP_DIST - d) / (NPC_SOFT_SEP_DIST - NPC_MIN_SEP_DIST)) * 0.45
		# Slight right-hand tangential slide so oncoming NPCs pass gracefully instead of deadlocking head-on
		sep.x += nx * push + nz * (push * 0.28)
		sep.y += nz * push - nx * (push * 0.28)
	if sep.length_squared() > 9.0:
		sep = sep.normalized() * 3.0
	return sep


func _apply_character_slide(horiz_vel: Vector2, delta: float) -> void:
	velocity.x = horiz_vel.x
	velocity.z = horiz_vel.y
	if is_on_floor():
		velocity.y = -0.35
	else:
		velocity.y = maxf(velocity.y - NPC_GRAVITY * delta, -12.0)
	move_and_slide()
	# Emergency seawall water guard ONLY (never overrides normal ground/collision!)
	if global_position.y < 2.15:
		var safe_pt := _snap_to_navmesh(global_position)
		if safe_pt.y >= 2.22:
			global_position = safe_pt + Vector3(0.0, 0.05, 0.0)
			velocity.y = 0.0


func _tick_outdoor_movement(delta: float, use_rvo: bool) -> void:
	# Handle door entry arrival pause cleanly before stepping inside building!
	if _indoor_state == 1:
		_door_walk_timeout -= delta
		var d_door := Vector2(goal_pos.x - global_position.x, goal_pos.z - global_position.z).length()
		if d_door <= 1.55 or _door_walk_timeout <= 0.0:
			_moving_speed = 0.0
			velocity = Vector3.ZERO
			if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
				_nav_agent.set_velocity(Vector3.ZERO)
			_door_pause_timer += delta
			if _door_pause_timer >= 0.40 or _door_walk_timeout <= 0.0:
				_indoor_state = 2
				global_position = goal_pos
				_apply_context_visibility(false)
				if is_child:
					sync_student_outfit_and_backpack(GameState.time_of_day)
			return

	if _reaction_timer > 0.0 or _pair_timer > 0.0:
		_moving_speed = 0.0
		if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
			_nav_agent.set_velocity(Vector3.ZERO)
		if use_rvo:
			var sep_idle := _compute_soft_npc_separation()
			if sep_idle.length_squared() > 0.04 or not is_on_floor():
				_apply_character_slide(sep_idle * 0.65, delta)
			else:
				velocity = Vector3.ZERO
		var look_yaw := _reaction_yaw if _reaction_timer > 0.0 else _pair_yaw
		rotation.y = lerp_angle(rotation.y, look_yaw, clampf(delta * 7.5, 0.0, 1.0))
		return

	if _nav_agent == null:
		return

	var target_now := _micro_subtarget if _using_micro_subtarget else goal_pos
	var dx_t := target_now.x - global_position.x
	var dz_t := target_now.z - global_position.z
	var dist_t := sqrt(dx_t * dx_t + dz_t * dz_t)

	# Continuous loop (e.g. 1.05km morning/afternoon jogging track or patrol loop)
	if goal_mode == "outdoor_loop" and not goal_loop_points.is_empty():
		if dist_t < 2.2:
			goal_loop_index = (goal_loop_index + 1) % goal_loop_points.size()
			goal_pos = _snap_to_navmesh(goal_loop_points[goal_loop_index])
			_nav_agent.target_position = goal_pos
			target_now = goal_pos
			dx_t = target_now.x - global_position.x
			dz_t = target_now.z - global_position.z
			dist_t = sqrt(dx_t * dx_t + dz_t * dz_t)

	if dist_t <= 0.85:
		_moving_speed = 0.0
		if _using_micro_subtarget:
			_using_micro_subtarget = false
		if use_rvo and _nav_agent.avoidance_enabled:
			_nav_agent.set_velocity(Vector3.ZERO)
		if use_rvo:
			var sep_stand := _compute_soft_npc_separation()
			if sep_stand.length_squared() > 0.04 or not is_on_floor():
				_apply_character_slide(sep_stand * 0.70, delta)
			else:
				velocity = Vector3.ZERO
		rotation.y = lerp_angle(rotation.y, goal_yaw, clampf(delta * 5.0, 0.0, 1.0))
		return

	if _nav_agent.target_position.distance_squared_to(target_now) > 0.25:
		_nav_agent.target_position = target_now

	var next_pt := _nav_agent.get_next_path_position()
	var step_vec := Vector3(next_pt.x - global_position.x, 0.0, next_pt.z - global_position.z)
	if step_vec.length_squared() < 0.01:
		step_vec = Vector3(dx_t, 0.0, dz_t)

	var desired_dir := step_vec.normalized()
	var spd := minf(goal_move_speed, dist_t / maxf(delta, 0.016))
	var desired_vel := desired_dir * spd

	# Far-away LOD2 (> 120m, hidden & collider disabled): advance lightweight NavMesh simulation at 2 Hz
	if not use_rvo:
		var far_candidate := global_position + desired_vel * delta
		global_position = _snap_to_navmesh(far_candidate)
		_moving_speed = Vector2(desired_vel.x, desired_vel.z).length()
		if _moving_speed > 0.14:
			rotation.y = lerp_angle(rotation.y, atan2(-desired_vel.x, -desired_vel.z), clampf(delta * 7.5, 0.0, 1.0))
		return

	var final_vel := desired_vel
	if _nav_agent.avoidance_enabled:
		_nav_agent.max_speed = maxf(goal_move_speed, 1.5)
		_nav_agent.set_velocity(desired_vel)
		if _has_safe_vel:
			# Respect RVO safe velocity cleanly (NO wall/player-penetrating 0.45 override!)
			final_vel = Vector3(_safe_velocity.x, 0.0, _safe_velocity.z)

	var move_2d := Vector2(final_vel.x, final_vel.z)
	# Multi-directional soft NPC separation (min_dist = 0.72m)
	move_2d += _compute_soft_npc_separation()

	# Polite yielding & steering around Thủ Trưởng (< 5m curve around; < 1.45m never walk into Player's face!)
	var near_player_yield := false
	var yaw_to_player := rotation.y
	if _player_ref != null and is_instance_valid(_player_ref) and not InteriorManager.is_inside_interior:
		var p_dx := global_position.x - _player_ref.global_position.x
		var p_dz := global_position.z - _player_ref.global_position.z
		var dp2 := p_dx * p_dx + p_dz * p_dz
		if dp2 < 25.0 and dp2 > 0.0004:
			var dp := sqrt(dp2)
			var away_dir := Vector2(p_dx / dp, p_dz / dp)
			var to_p_dir := -away_dir
			yaw_to_player = atan2(-to_p_dir.x, -to_p_dir.y)
			var approach := move_2d.dot(to_p_dir)
			if dp < 1.45:
				near_player_yield = true
				# Strip inward velocity toward Thủ Trưởng and step smoothly to the side
				if approach > 0.0:
					move_2d -= to_p_dir * approach
				var side_dir := Vector2(away_dir.y, -away_dir.x)
				if move_2d.dot(side_dir) < 0.0:
					side_dir = -side_dir
				if dp < 1.05:
					move_2d += away_dir * ((1.05 - dp) * 2.2) + side_dir * 0.85
				else:
					move_2d += side_dir * 0.65
			elif dp < 4.8 and approach > 0.20:
				# Gentle early detour curve around Thủ Trưởng
				var side_dir := Vector2(away_dir.y, -away_dir.x)
				var steer_w := ((4.8 - dp) / 3.35) * minf(approach, 1.8) * 0.72
				move_2d += side_dir * steer_w

	var max_v := maxf(goal_move_speed * 1.15, 2.2)
	if move_2d.length_squared() > max_v * max_v:
		move_2d = move_2d.normalized() * max_v

	# Move physically via Jolt CharacterBody3D velocity + move_and_slide() (ZERO ghosting/clipping!)
	_apply_character_slide(move_2d, delta)

	var real_v := get_real_velocity()
	_moving_speed = Vector2(real_v.x, real_v.z).length()
	if _moving_speed > 0.16:
		var move_yaw := atan2(-real_v.x, -real_v.z)
		rotation.y = lerp_angle(rotation.y, move_yaw, clampf(delta * 7.5, 0.0, 1.0))
	elif near_player_yield:
		# Face Thủ Trưởng politely while yielding instead of staring at a wall
		rotation.y = lerp_angle(rotation.y, yaw_to_player, clampf(delta * 5.0, 0.0, 1.0))


func _tick_micro_actions(delta: float) -> void:
	if _reaction_timer > 0.0 or _pair_timer > 0.0 or _moving_speed > 0.25:
		return
	if goal_mode == "outdoor_loop" or goal_mode == "volleyball":
		return
	if goal_activity == "salute" or goal_activity == "pushup" or goal_activity == "meditate_pray" or goal_activity == "climb_obstacle":
		return

	_micro_timer -= delta
	if _micro_timer > 0.0:
		return

	_micro_stage = (_micro_stage + 1) % 3
	_micro_timer = 10.5 + float((_rng_seed + _micro_stage * 5) % 8)

	# Purposeful short stroll within patrol radius ONLY if patrol_radius > 1.2m (no jitter spinning!)
	if _micro_stage == 2 and goal_patrol_radius > 1.2:
		var ang := float((_rng_seed * 37 + int(Time.get_ticks_msec() / 2000)) % 360) * PI / 180.0
		var r := clampf(goal_patrol_radius * 0.65, 1.1, 2.8)
		var probe := goal_pos + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var snapped := _snap_to_navmesh(probe)
		if snapped.distance_to(goal_pos) <= goal_patrol_radius + 0.8 and snapped.distance_to(global_position) > 1.0:
			_micro_subtarget = snapped
			_using_micro_subtarget = true
			if _nav_agent != null:
				_nav_agent.target_position = snapped


func _compute_player_gaze(delta: float, dist_sq: float) -> void:
	var target_yaw := 0.0
	var target_pitch := 0.0
	if dist_sq <= GAZE_DIST_SQ and _player_ref != null and is_instance_valid(_player_ref) and _current_anim != "sleep_lie" and _current_anim != "pushup":
		var eye_h := 1.10 if body_type == "child" else 1.58
		var npc_eye := global_position + Vector3(0.0, eye_h, 0.0)
		var player_eye := _player_ref.global_position + Vector3(0.0, 1.56, 0.0)
		var to_p := player_eye - npc_eye
		var horiz := Vector2(to_p.x, to_p.z).length()
		if horiz > 0.35:
			var world_yaw := atan2(-to_p.x, -to_p.z)
			var rel_yaw := wrapf(world_yaw - rotation.y, -PI, PI)
			# Only glance smoothly if player is within natural front 130-degree visual cone!
			if absf(rel_yaw) <= 1.15:
				target_yaw = clampf(rel_yaw, -0.78, 0.78)
				target_pitch = clampf(atan2(to_p.y, horiz), -0.26, 0.26)
	_look_yaw_cur = lerpf(_look_yaw_cur, target_yaw, clampf(delta * 6.5, 0.0, 1.0))
	_look_pitch_cur = lerpf(_look_pitch_cur, target_pitch, clampf(delta * 6.5, 0.0, 1.0))


func _advance_and_apply_pose(delta: float, dist_sq: float) -> void:
	if _rig.is_empty():
		return

	var target_anim := goal_activity
	var target_prop := goal_prop
	var move_ratio := 1.0
	var stride_coupled := false

	if _indoor_state == 1 and _moving_speed > 0.20:
		target_anim = goal_move_anim
		target_prop = goal_prop if (goal_prop == "rifle" or goal_prop == "fish_tray" or goal_prop == "clipboard") else "none"
		stride_coupled = true
	elif _reaction_timer > 0.0:
		if goal_activity == "sleep_lie":
			target_anim = "sleep_lie"
			target_prop = goal_prop
		elif _staged_indoors and _current_slot_is_seated:
			target_anim = "sit_talk"
			target_prop = goal_prop
		else:
			target_anim = _reaction_anim
			# Keep rifle prop during salute so HumanoidRigHelper auto-slings it cleanly onto back!
			if (_reaction_anim == "salute" or _reaction_anim == "wave") and goal_prop != "rifle":
				target_prop = "none"
			else:
				target_prop = goal_prop
	elif _pair_timer > 0.0 and goal_activity != "sleep_lie":
		target_anim = "sit_talk" if (_staged_indoors and _current_slot_is_seated) else "talk_pair"
		target_prop = goal_prop
	elif _moving_speed > 0.22:
		target_anim = goal_move_anim
		target_prop = goal_prop if (goal_prop == "rifle" or goal_prop == "fish_tray" or goal_prop == "clipboard") else "none"
		stride_coupled = true
	else:
		if _micro_stage == 1 and goal_alt_activity != goal_activity:
			target_anim = goal_alt_activity
			target_prop = goal_alt_prop

	if _staged_indoors and _current_slot_is_seated:
		target_anim = _sanitize_seated_anim(target_anim)

	_current_anim = target_anim
	_set_prop_safe(target_prop)

	if stride_coupled:
		var is_run := (target_anim == "run" or target_anim == "jog")
		var is_march := (target_anim == "march")
		var base_stride := 1.04 if is_run else (0.76 if is_march else 0.68)
		if body_type == "child":
			base_stride *= 0.72
		move_ratio = clampf(_moving_speed / maxf(goal_move_speed, 1.8), 0.35, 1.0)
		# EXACT velocity-coupled stride radians -> 0% foot skating!
		_anim_phase += (_moving_speed / base_stride) * PI * delta
	else:
		var phase_speed := 1.6
		match target_anim:
			"pushup": phase_speed = 2.6
			"climb_obstacle": phase_speed = 3.2
			"volleyball_play": phase_speed = 2.8
			"play_guitar": phase_speed = 2.6
			"repair_weld": phase_speed = 3.0
			"cook_stir", "sort_fish", "sort_mail": phase_speed = 2.4
			"type_radar", "type_console", "study_class": phase_speed = 2.8
			"sit_talk": phase_speed = 1.8
			"meditate_pray", "sleep_lie": phase_speed = 1.0
			_: phase_speed = 1.6
		_anim_phase += delta * phase_speed

	_compute_player_gaze(delta, dist_sq)
	var jt := _vball_jump_t if _vball_jumping else 0.0
	var eff_seat_h := _get_local_seat_height()
	HumanoidRigHelper.apply_pose(
		_rig,
		_current_anim,
		_anim_phase,
		move_ratio,
		clampf(delta * 12.0, 0.0, 1.0),
		jt,
		_look_yaw_cur,
		_look_pitch_cur,
		0.0,
		eff_seat_h
	)


func _set_prop_safe(prop_id: String) -> void:
	if prop_id == _current_prop:
		return
	_current_prop = prop_id
	if not _rig.is_empty():
		HumanoidRigHelper.set_prop(_rig, prop_id)


func show_speech_bubble(text: String, duration: float = 4.8) -> void:
	if _bubble_label == null or text.is_empty():
		return
	_bubble_label.text = "%s:\n\"%s\"" % [display_name, text]
	_bubble_timer = duration
	if _staged_indoors:
		_bubble_label.visible = true
	elif _lod_tier == 0 and _visual_root != null and _visual_root.visible:
		if _player_ref == null or global_position.distance_squared_to(_player_ref.global_position) <= BUBBLE_DIST_SQ:
			_bubble_label.visible = true


func start_pair_conversation(partner_pos: Vector3, line: String, duration: float = 5.5) -> void:
	if _reaction_timer > 0.0 or _moving_speed > 0.35 or _indoor_state == 1:
		return
	var dir := partner_pos - global_position
	_pair_yaw = atan2(-dir.x, -dir.z)
	_pair_timer = duration
	if not line.is_empty():
		show_speech_bubble(line, duration - 0.3)


func trigger_volleyball_jump(ball_target_pos: Vector3) -> void:
	var dir := ball_target_pos - global_position
	goal_yaw = atan2(-dir.x, -dir.z)
	_vball_jumping = true
	_vball_jump_t = 0.01


## Wave 2 Commander Jeep Horn Hook (< 15m)
func on_commander_horn(world_pos: Vector3, radius: float) -> void:
	if _staged_indoors or InteriorManager.is_inside_interior or not _is_visible_context or _indoor_state != 0:
		return
	var d2 := global_position.distance_squared_to(world_pos)
	if d2 > radius * radius:
		return
	var dir := world_pos - global_position
	_reaction_yaw = atan2(-dir.x, -dir.z)
	_reaction_anim = "salute" if is_military else "wave"
	_reaction_timer = 3.2
	if d2 < 9.0 * 9.0 or (_rng_seed % 4 == 0):
		if is_military:
			show_speech_bubble("Báo cáo Thủ Trưởng! Chúc chuyến công tác an toàn!", 3.6)
		else:
			show_speech_bubble("Chào anh Thủ Trưởng! Đường đảo nay sạch đẹp quá!", 3.6)


## Wave 4 Commander Salute (`F`) Hook (< 18m)
func on_commander_salute(world_pos: Vector3, radius: float) -> void:
	if not is_talkable_in_current_context():
		return
	var d2 := global_position.distance_squared_to(world_pos)
	if d2 > radius * radius:
		return
	var dir := world_pos - global_position
	_reaction_yaw = atan2(-dir.x, -dir.z)
	_reaction_anim = "salute" if is_military else "wave"
	_reaction_timer = 2.6
	if d2 < 6.5 * 6.5 and (_rng_seed % 3 == 0):
		if is_military:
			show_speech_bubble("Nghiêm! Chào Thủ Trưởng!", 3.2)
		else:
			show_speech_bubble("Chào anh Thủ Trưởng ạ!", 3.2)


func is_talkable_in_current_context() -> bool:
	if InteriorManager.is_inside_interior:
		return _staged_indoors and _visual_root != null and _visual_root.visible
	return (not _staged_indoors) and _is_visible_context and _visual_root != null and _visual_root.visible


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 0.85 if body_type == "child" else 1.0, 0.0)


func get_interact_radius() -> float:
	return INTERACT_RADIUS


func get_interact_prompt() -> String:
	return "[E] 💬 Trò chuyện: %s (%s)" % [display_name, role_title]


func interact_with_commander(player_pos: Vector3) -> String:
	var dir := player_pos - global_position
	_reaction_yaw = atan2(-dir.x, -dir.z)
	_reaction_anim = "salute" if is_military else "wave"
	_reaction_timer = 4.2
	var line := _pick_contextual_dialogue()
	show_speech_bubble(line, 5.5)
	return line


func get_dialogue_data(player_pos: Vector3) -> Dictionary:
	var line := interact_with_commander(player_pos)
	return {
		"npc": self,
		"name": display_name,
		"role": role_title,
		"speech": line,
		"is_military": is_military,
		"can_boost": (_encouraged_day != GameState.day_count),
	}


func respond_encourage() -> Dictionary:
	_reaction_anim = "salute" if is_military else "wave"
	_reaction_timer = 3.6
	var awarded := false
	if _encouraged_day != GameState.day_count:
		_encouraged_day = GameState.day_count
		GameState.add_prestige(1.0)
		GameState.add_morale(2.0)
		awarded = true

	var reply := ""
	if body_type == "child":
		reply = "Cháu cảm ơn chú Thủ Trưởng nhiều ạ! Cháu hứa sẽ chăm ngoan, học thật giỏi!"
	elif body_type == "monk_elder":
		reply = "A Di Đà Phật! Cảm ơn tấm lòng của Thủ Trưởng, chúc quân dân toàn đảo bình an!"
	elif is_military:
		reply = "Rõ! Xin cảm ơn Thủ trưởng động viên — toàn đơn vị quyết tâm giữ vững chủ quyền biển đảo!"
	else:
		reply = "Cảm ơn Thủ Trưởng luôn quan tâm bà con! Quân dân Trường Sa một lòng gắn bó!"

	show_speech_bubble(reply, 4.8)
	return {
		"reply": reply,
		"awarded": awarded,
		"toast": "⭐ +1 Uy tín · ❤️ +2 Tinh thần — %s phấn khởi cảm ơn Thủ Trưởng!" % display_name if awarded else "💬 %s mỉm cười chào Thủ Trưởng!" % display_name,
	}


func respond_area_report() -> String:
	_reaction_anim = "patrol_talk"
	_reaction_timer = 4.2
	var hr_str := GameState.get_time_string()
	var w_vi := "Biển êm, tầm nhìn tốt" if GameState.weather == "calm" else ("Mưa biển rải rác" if GameState.weather == "rain" else "Gió giông mạnh cấp 7-8")
	var rep := area_report
	if rep.is_empty():
		match faction_group:
			"sub_crew":
				rep = "Báo cáo lúc %s: Tàu ngầm hạt nhân SSN-189 Bạch Đằng ổn định 100%, lò PWR 98.4%%, 4 ống ngư lôi sẵn sàng xuất kích!" % hr_str
			"marine":
				rep = "Báo cáo lúc %s: Trận địa Lữ đoàn HQĐB 147 bảo đảm 100%% quân số trực, tổ hợp S-400 & Bastion-P sẵn sàng chiến đấu!" % hr_str
			"radar":
				rep = "Báo cáo lúc %s: Trạm Radar 11 bắt mục tiêu ổn định bán kính 300km, vùng biển Trường Sa hoàn toàn yên bình (%s)." % [hr_str, w_vi]
			"medical":
				rep = "Báo cáo lúc %s: Bệnh xá Trường Sa đủ cơ số thuốc men, sức khỏe quân dân và ngư dân đều ổn định!" % hr_str
			"school":
				rep = "Báo cáo lúc %s: Trường Tiểu học Trường Sa duy trì sỹ số 100%%, các em học tập sôi nổi và ngoan ngoãn!" % hr_str
			"fisherman":
				rep = "Báo cáo Thủ Trưởng lúc %s: Âu tàu Trường Sa đón tàu cá tránh gió an toàn, nước ngọt và đá lạnh đầy đủ (%s)." % [hr_str, w_vi]
			"aviation":
				rep = "Báo cáo lúc %s: Đường băng 09/27 sạch thoáng, trực thăng EC-225 và máy bay CASA-212 đạt chuẩn kỹ thuật bay (%s)." % [hr_str, w_vi]
			"cultural":
				rep = "Báo cáo lúc %s: Khu vực Chùa Trường Sa Lớn & Nhà Văn Hóa khang trang, quân dân phấn khởi chuẩn bị giao lưu tối nay!" % hr_str
			_:
				rep = "Báo cáo Thủ Trưởng lúc %s: Khu vực dân cư & điện mặt trời, nước ngọt RO hoạt động thông suốt (%s)!" % [hr_str, w_vi]
	else:
		rep = "[%s · %s] %s" % [hr_str, w_vi, rep]
	show_speech_bubble(rep, 5.4)
	return rep


func _pick_contextual_dialogue() -> String:
	var hr := GameState.time_of_day
	var weather := GameState.weather

	if weather == "storm":
		if is_military:
			return "Báo cáo Thủ Trưởng, gió bão cấp mạnh nhưng đơn vị vẫn bám trận địa 100% quân số!"
		if body_type == "child":
			return "Chú Thủ Trưởng ơi, ngoài trời mưa gió to quá, bố mẹ dặn cháu ở trong nhà!"
		return "Thủ Trưởng đi kiểm tra nhớ cẩn thận gió lớn nhé, bà con đã chằng chống nhà cửa xong rồi!"

	if weather == "rain":
		if is_military:
			return "Báo cáo Thủ trưởng, trời đổ mưa rào nhưng ca trực và vũ khí trang bị vẫn đảm bảo khô ráo an toàn!"
		return "Mưa biển mát quá Thủ Trưởng ơi, bể nước ngọt và vườn rau xanh lại đầy nước rồi!"

	if not dialogue_pool.is_empty():
		var idx := _dialogue_cursor % dialogue_pool.size()
		_dialogue_cursor += 1
		return dialogue_pool[idx]

	if hr >= 5.25 and hr < 7.0:
		return "Chào buổi sáng Thủ Trưởng! Bình minh Trường Sa hôm nay trong trẻo quá!"
	if hr >= 18.25 and hr < 21.5:
		return "Buổi tối gió biển mát lành, mời Thủ Trưởng ghé Nhà Văn Hóa nghe anh em đàn guitar nhé!"
	if hr >= 21.5 or hr < 5.25:
		if is_military:
			return "Báo cáo Thủ Trưởng, ca gác đêm bình yên, toàn đảo trực sẵn sàng chiến đấu cấp 1!"
		return "Chúc Thủ Trưởng buổi tối an lành!"
	return "Chúc Thủ Trưởng một ngày công tác thật nhiều sức khỏe!"
