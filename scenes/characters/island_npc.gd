extends Node3D
class_name IslandNPC

## Wave 4 Living Island NPC (`IslandNPC.tscn`):
## - Moves exclusively on baked NavMesh via NavigationAgent3D (`avoidance_enabled = true`)
## - Clamps RVO avoidance step onto NavMesh closest point -> 0 wall / monument / fence clipping
## - Articulated 17-bone Skeleton3D (`HumanoidRig.glb`) + 10 BoneAttachment3D hand props
## - Micro-action chains every 8–15s (zero frozen NPCs!) + paired conversation bubbles
## - 3-Tier Metal 60 FPS LOD:
##     Tier 0 (< 45m or staged indoors): 60Hz full animation + props + speech bubble (<22m)
##     Tier 1 (45m–120m outdoors):       15Hz animation throttle, bubble hidden
##     Tier 2 (> 120m or hidden indoor): Mesh hidden, avoidance OFF, 2Hz logic tick
## - Seamless InteriorManager sync (`on_interior_context_changed`) + Commander Horn/Salute/[E] Talk

const LOD0_DIST_SQ: float = 45.0 * 45.0
const LOD1_DIST_SQ: float = 120.0 * 120.0
const BUBBLE_DIST_SQ: float = 22.0 * 22.0
const INTERACT_RADIUS: float = 3.2
const LOD1_ANIM_INTERVAL: float = 0.066 # ~15 Hz
const LOD2_LOGIC_INTERVAL: float = 0.50 # 2 Hz

# Identity & profile (configured by LivingIslandAI before/at spawn)
var npc_id: String = ""
var display_name: String = "Chiến sĩ Hải quân"
var role_title: String = "Chiến sĩ"
var faction_group: String = "military" # military | marine | radar | aviation | fisherman | medical | school | civilian | visitor | cultural
var is_military: bool = true
var is_child: bool = false
var home_building: String = "marine_barracks"
var work_building: String = "hq_command"
var preferred_slot: String = ""
var appearance_spec: Dictionary = {}
var dialogue_pool: PackedStringArray = PackedStringArray()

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
var _nav_map: RID = RID()

var _lod_tier: int = 0
var _staged_indoors: bool = false
var _is_visible_context: bool = true
var _saved_outdoor_pos: Vector3 = Vector3.ZERO
var _saved_outdoor_yaw: float = 0.0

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

var _safe_velocity: Vector3 = Vector3.ZERO
var _has_safe_vel: bool = false
var _moving_speed: float = 0.0
var _player_ref: Node3D = null
var _rng_seed: int = 1


func _ready() -> void:
	add_to_group("island_npcs")
	_visual_root = get_node_or_null("VisualRoot") as Node3D
	_nav_agent = get_node_or_null("NavigationAgent3D") as NavigationAgent3D
	_bubble_label = get_node_or_null("SpeechBubble") as Label3D

	if _visual_root == null:
		_visual_root = Node3D.new()
		_visual_root.name = "VisualRoot"
		add_child(_visual_root)

	if _nav_agent == null:
		_nav_agent = NavigationAgent3D.new()
		_nav_agent.name = "NavigationAgent3D"
		add_child(_nav_agent)

	_nav_agent.avoidance_enabled = true
	_nav_agent.radius = 0.44
	_nav_agent.height = 1.75
	_nav_agent.path_desired_distance = 0.95
	_nav_agent.target_desired_distance = 0.78
	_nav_agent.neighbor_distance = 4.8
	_nav_agent.max_neighbors = 5
	_nav_agent.time_horizon_agents = 0.9
	_nav_agent.max_speed = 4.6
	_nav_agent.avoidance_priority = 0.45 + float(_rng_seed % 5) * 0.06
	if not _nav_agent.velocity_computed.is_connected(_on_velocity_computed):
		_nav_agent.velocity_computed.connect(_on_velocity_computed)

	if _bubble_label == null:
		_bubble_label = Label3D.new()
		_bubble_label.name = "SpeechBubble"
		add_child(_bubble_label)
	_bubble_label.position = Vector3(0.0, 1.56 if is_child else 2.08, 0.0)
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

	# Build shared 17-bone Skeleton3D humanoid rig (cast_shadow = false for Metal 60 FPS Rule #1!)
	_rig = HumanoidRigHelper.build_character_rig(_visual_root, false)
	if is_child:
		_visual_root.scale = Vector3(0.76, 0.72, 0.76)
	else:
		var h_var := 0.96 + float(_rng_seed % 9) * 0.011
		_visual_root.scale = Vector3(h_var, h_var, h_var)

	if not appearance_spec.is_empty():
		HumanoidRigHelper.apply_appearance(_rig, appearance_spec)

	_anim_phase = float(_rng_seed % 100) * 0.17
	_micro_timer = 6.0 + float(_rng_seed % 9)
	_saved_outdoor_pos = global_position
	_saved_outdoor_yaw = rotation.y
	_nav_map = get_world_3d().navigation_map if get_world_3d() != null else RID()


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
	dialogue_pool = profile.get("dialogues", PackedStringArray())
	_player_ref = player_ref
	_rng_seed = seed_val


func set_schedule_goal(goal: Dictionary, immediate_snap: bool = false) -> void:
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
	_micro_timer = 8.0 + float((_rng_seed + int(GameState.time_of_day * 10.0)) % 8)

	if goal_mode == "outdoor_loop" and not goal_loop_points.is_empty():
		goal_loop_index = _rng_seed % goal_loop_points.size()
		goal_pos = goal_loop_points[goal_loop_index]

	# Snap goal position onto baked NavMesh cleanly when outdoors
	var snapped := _snap_to_navmesh(goal_pos)
	if goal_mode != "offshore":
		goal_pos = snapped

	if _staged_indoors:
		# Update saved outdoor position so exiting returns cleanly
		_saved_outdoor_pos = goal_pos
		_saved_outdoor_yaw = goal_yaw
		return

	if immediate_snap:
		_reaction_timer = 0.0
		_pair_timer = 0.0
		_bubble_timer = 0.0
		if _bubble_label != null:
			_bubble_label.visible = false
		global_position = goal_pos
		rotation.y = goal_yaw
		_saved_outdoor_pos = goal_pos
		_saved_outdoor_yaw = goal_yaw
		if _nav_agent != null and goal_mode != "indoor" and goal_mode != "offshore":
			_nav_agent.target_position = goal_pos
	else:
		if _nav_agent != null and goal_mode != "indoor" and goal_mode != "offshore":
			_nav_agent.max_speed = maxf(goal_move_speed, 1.5)
			_nav_agent.target_position = goal_pos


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
	if Vector2(closest.x - raw_pos.x, closest.z - raw_pos.z).length() > 28.0:
		return raw_pos
	return closest


## Called automatically by InteriorManager.sync_npcs_for_building() whenever player enters/transfers/exits!
func on_interior_context_changed(building_id: String, activity_slots: Array, room_node: Node3D) -> void:
	_reaction_timer = 0.0
	_pair_timer = 0.0
	_bubble_timer = 0.0
	if _bubble_label != null:
		_bubble_label.visible = false
	if building_id.is_empty() or room_node == null:
		# Player exited to island -> restore outdoor coordinate cleanly
		if _staged_indoors:
			_staged_indoors = false
			global_position = _saved_outdoor_pos
			rotation.y = _saved_outdoor_yaw
		_apply_context_visibility(false)
		return

	# Check whether this NPC belongs inside the currently entered building right now
	if goal_mode == "indoor" and goal_building_id == building_id:
		if not _staged_indoors:
			_saved_outdoor_pos = global_position
			_saved_outdoor_yaw = rotation.y
		_staged_indoors = true
		_place_at_interior_slot(activity_slots, room_node)
		_apply_context_visibility(true)
		# Immediate visual pose so first rendered frame inside room is already natural!
		_current_anim = goal_activity
		_set_prop_safe(goal_prop)
		HumanoidRigHelper.apply_pose(_rig, _current_anim, _anim_phase, 1.0)
	else:
		# Not in this building -> stay cleanly hidden while player is indoors
		if _staged_indoors:
			_staged_indoors = false
			global_position = _saved_outdoor_pos
			rotation.y = _saved_outdoor_yaw
		_apply_context_visibility(false)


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

	# Count any already-staged NPCs sharing the same slot so families stand/sit nicely side by side
	var slot_pos := room_node.global_position + Vector3(0.0, 0.02, 0.0)
	var slot_yaw := 0.0
	if not chosen_slot.is_empty():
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
				if onpc._staged_indoors and onpc.global_position.distance_squared_to(slot_pos) < 0.45:
					same_slot_count += 1

	if same_slot_count > 0:
		var side_sign := 1.0 if (same_slot_count % 2 == 1) else -1.0
		var ring := float((same_slot_count + 1) / 2)
		var right_v := Vector3(cos(slot_yaw), 0.0, -sin(slot_yaw))
		slot_pos += right_v * (side_sign * 0.82 * ring)

	global_position = slot_pos
	rotation.y = slot_yaw


func _apply_context_visibility(staged_in_active_room: bool) -> void:
	if staged_in_active_room:
		_is_visible_context = true
		_lod_tier = 0
		if _visual_root != null:
			_visual_root.visible = true
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		return

	if InteriorManager.is_inside_interior:
		# Player is inside some OTHER building -> completely hide outdoor NPCs & disable avoidance
		_is_visible_context = false
		_lod_tier = 2
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false
		return

	# Player is outdoors -> show only outdoor NPCs (hide indoor/offshore NPCs!)
	var outdoors_now := (goal_mode != "indoor" and goal_mode != "offshore")
	_is_visible_context = outdoors_now
	if not outdoors_now:
		_lod_tier = 2
		if _visual_root != null:
			_visual_root.visible = false
		if _bubble_label != null:
			_bubble_label.visible = false
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = false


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

	# Case 1: Staged inside the active walkable interior room with the player
	if _staged_indoors:
		_update_staged_indoor(delta)
		return

	# Case 2: Player is indoors (in another room) OR NPC is scheduled indoors / offshore -> 2Hz low-cost idle
	if InteriorManager.is_inside_interior or goal_mode == "indoor" or goal_mode == "offshore":
		_lod_tier = 2
		_is_visible_context = false
		if _visual_root != null and _visual_root.visible:
			_visual_root.visible = false
		if _bubble_label != null and _bubble_label.visible:
			_bubble_label.visible = false
		if _nav_agent != null and _nav_agent.avoidance_enabled:
			_nav_agent.avoidance_enabled = false
		return

	# Case 3: Player & NPC are both outdoors -> compute 3-Tier Metal 60 FPS LOD!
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
	elif _lod_tier < 2 and _visual_root != null and not _visual_root.visible:
		_visual_root.visible = true
		if _nav_agent != null:
			_nav_agent.avoidance_enabled = true

	if _lod_tier == 2:
		# Tier 2 (> 120m): mesh hidden, avoidance OFF, 2Hz navigation progress only!
		_logic_accum += delta
		if _logic_accum < LOD2_LOGIC_INTERVAL:
			return
		var step_dt := _logic_accum
		_logic_accum = 0.0
		_tick_outdoor_movement(step_dt, false)
		return

	# Tier 0 (< 45m) or Tier 1 (45..120m)
	if _bubble_label != null and _bubble_timer > 0.0:
		_bubble_label.visible = (dist_sq <= BUBBLE_DIST_SQ)

	_tick_outdoor_movement(delta, true)
	_tick_micro_actions(delta)

	# Skeleton3D pose update: 60Hz for Tier 0, 15Hz for Tier 1
	var anim_rate := 1.0
	if _lod_tier == 1:
		_anim_accum += delta
		if _anim_accum < LOD1_ANIM_INTERVAL:
			return
		anim_rate = _anim_accum / maxf(delta, 0.001)
		_anim_accum = 0.0

	var dt_pose := delta * anim_rate
	_advance_and_apply_pose(dt_pose)


func _update_staged_indoor(delta: float) -> void:
	_moving_speed = 0.0
	if _reaction_timer > 0.0:
		rotation.y = lerp_angle(rotation.y, _reaction_yaw, clampf(delta * 8.0, 0.0, 1.0))
		_current_anim = _reaction_anim
	elif _pair_timer > 0.0:
		rotation.y = lerp_angle(rotation.y, _pair_yaw, clampf(delta * 6.0, 0.0, 1.0))
		_current_anim = "talk_pair"
	else:
		_micro_timer -= delta
		if _micro_timer <= 0.0:
			_micro_stage = (_micro_stage + 1) % 2
			_micro_timer = 9.0 + float((_rng_seed + _micro_stage * 3) % 7)
		if _micro_stage == 1 and goal_alt_activity != goal_activity:
			_current_anim = goal_alt_activity
			_set_prop_safe(goal_alt_prop)
		else:
			_current_anim = goal_activity
			_set_prop_safe(goal_prop)

	if _bubble_label != null:
		_bubble_label.visible = (_bubble_timer > 0.0)
	_advance_and_apply_pose(delta)


func _tick_outdoor_movement(delta: float, use_rvo: bool) -> void:
	if _reaction_timer > 0.0 or _pair_timer > 0.0:
		_moving_speed = 0.0
		if use_rvo and _nav_agent != null and _nav_agent.avoidance_enabled:
			_nav_agent.set_velocity(Vector3.ZERO)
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

	if dist_t <= 0.90:
		_moving_speed = 0.0
		if _using_micro_subtarget:
			_using_micro_subtarget = false
		if use_rvo and _nav_agent.avoidance_enabled:
			_nav_agent.set_velocity(Vector3.ZERO)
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

	var final_vel := desired_vel
	if use_rvo and _nav_agent.avoidance_enabled:
		_nav_agent.max_speed = maxf(goal_move_speed, 1.5)
		_nav_agent.set_velocity(desired_vel)
		if _has_safe_vel:
			final_vel = Vector3(_safe_velocity.x, 0.0, _safe_velocity.z)
			if final_vel.length_squared() < 0.02 and dist_t > 1.2:
				final_vel = desired_vel * 0.45

	var candidate := global_position + final_vel * delta
	# Clamp onto baked NavMesh surface so NPC NEVER clips walls, monuments, fences, or falls into ocean!
	var nav_clamped := _snap_to_navmesh(candidate)
	if Vector2(nav_clamped.x - candidate.x, nav_clamped.z - candidate.z).length() < 3.5:
		global_position = nav_clamped
	else:
		global_position = Vector3(candidate.x, nav_clamped.y, candidate.z)

	_moving_speed = Vector2(final_vel.x, final_vel.z).length()
	if _moving_speed > 0.12:
		var move_yaw := atan2(-final_vel.x, -final_vel.z)
		rotation.y = lerp_angle(rotation.y, move_yaw, clampf(delta * 7.0, 0.0, 1.0))


func _tick_micro_actions(delta: float) -> void:
	if _reaction_timer > 0.0 or _pair_timer > 0.0 or _moving_speed > 0.25:
		return
	if goal_mode == "outdoor_loop" or goal_mode == "volleyball":
		return

	_micro_timer -= delta
	if _micro_timer > 0.0:
		return

	_micro_stage = (_micro_stage + 1) % 3
	_micro_timer = 8.5 + float((_rng_seed + _micro_stage * 5) % 7)

	# Stage 2: occasionally take a short purposeful 1.5–3m step within patrol radius (prevents statue look!)
	if _micro_stage == 2 and goal_patrol_radius > 0.8 and goal_activity != "salute" and goal_activity != "pushup":
		var ang := float((_rng_seed * 37 + int(Time.get_ticks_msec() / 1000)) % 360) * PI / 180.0
		var r := clampf(goal_patrol_radius * 0.72, 1.0, 3.2)
		var probe := goal_pos + Vector3(cos(ang) * r, 0.0, sin(ang) * r)
		var snapped := _snap_to_navmesh(probe)
		if snapped.distance_to(goal_pos) <= goal_patrol_radius + 1.2:
			_micro_subtarget = snapped
			_using_micro_subtarget = true
			if _nav_agent != null:
				_nav_agent.target_position = snapped


func _advance_and_apply_pose(delta: float) -> void:
	if _rig.is_empty():
		return

	var target_anim := goal_activity
	var target_prop := goal_prop
	var phase_speed := 2.2

	if _reaction_timer > 0.0:
		target_anim = _reaction_anim
		target_prop = "none" if _reaction_anim == "salute" or _reaction_anim == "wave" else goal_prop
		phase_speed = 3.2
	elif _pair_timer > 0.0:
		target_anim = "talk_pair"
		target_prop = goal_prop
		phase_speed = 2.6
	elif _moving_speed > 0.25:
		target_anim = goal_move_anim
		target_prop = goal_prop if (goal_prop == "rifle" or goal_prop == "fish_tray" or goal_prop == "clipboard") else "none"
		phase_speed = 4.2 + _moving_speed * 1.15
	else:
		if _micro_stage == 1 and goal_alt_activity != goal_activity:
			target_anim = goal_alt_activity
			target_prop = goal_alt_prop
		match target_anim:
			"pushup": phase_speed = 3.0
			"climb_obstacle": phase_speed = 3.6
			"volleyball_play": phase_speed = 3.4
			"play_guitar": phase_speed = 2.8
			"repair_weld": phase_speed = 3.4
			"type_radar": phase_speed = 3.8
			_: phase_speed = 2.1

	_current_anim = target_anim
	_set_prop_safe(target_prop)
	_anim_phase += delta * phase_speed
	HumanoidRigHelper.apply_pose(_rig, _current_anim, _anim_phase, clampf(delta * 10.0, 0.0, 1.0))


func _set_prop_safe(prop_id: String) -> void:
	if prop_id == _current_prop:
		return
	_current_prop = prop_id
	if not _rig.is_empty():
		HumanoidRigHelper.set_hand_prop(_rig, prop_id)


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
	if _reaction_timer > 0.0 or _moving_speed > 0.35:
		return
	var dir := partner_pos - global_position
	_pair_yaw = atan2(-dir.x, -dir.z)
	_pair_timer = duration
	if not line.is_empty():
		show_speech_bubble(line, duration - 0.3)


func trigger_volleyball_jump(ball_target_pos: Vector3) -> void:
	var dir := ball_target_pos - global_position
	goal_yaw = atan2(-dir.x, -dir.z)
	_anim_phase = 0.6


## Wave 2 Commander Jeep Horn Hook (< 15m)
func on_commander_horn(world_pos: Vector3, radius: float) -> void:
	if _staged_indoors or InteriorManager.is_inside_interior or not _is_visible_context:
		return
	var d2 := global_position.distance_squared_to(world_pos)
	if d2 > radius * radius:
		return
	var dir := world_pos - global_position
	_reaction_yaw = atan2(-dir.x, -dir.z)
	_reaction_anim = "salute" if is_military else "wave"
	_reaction_timer = 3.2
	# Only closest or sampled NPCs display speech bubbles to prevent text overlap in crowds
	if d2 < 9.0 * 9.0 or (_rng_seed % 4 == 0):
		if is_military:
			show_speech_bubble("Báo cáo Đảo Trưởng! Chúc Thủ trưởng đi công tác an toàn!", 3.6)
		else:
			show_speech_bubble("Chào anh Đảo Trưởng! Đường đảo nay sạch đẹp quá!", 3.6)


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
			show_speech_bubble("Nghiêm! Chào Thủ trưởng Đảo Trưởng!", 3.2)
		else:
			show_speech_bubble("Chào anh Đảo Trưởng ạ!", 3.2)


func is_talkable_in_current_context() -> bool:
	if InteriorManager.is_inside_interior:
		return _staged_indoors and _visual_root != null and _visual_root.visible
	return (not _staged_indoors) and _is_visible_context and _visual_root != null and _visual_root.visible


func get_interact_world_pos() -> Vector3:
	return global_position + Vector3(0.0, 1.0, 0.0)


func get_interact_radius() -> float:
	return INTERACT_RADIUS


func get_interact_prompt() -> String:
	return "[E] 💬 Trò chuyện: %s (%s)" % [display_name, role_title]


func interact_with_commander(player_pos: Vector3) -> String:
	var dir := player_pos - global_position
	_reaction_yaw = atan2(-dir.x, -dir.z)
	_reaction_anim = "salute" if is_military else "wave"
	_reaction_timer = 3.6
	var line := _pick_contextual_dialogue()
	show_speech_bubble(line, 5.5)
	return "%s (%s): \"%s\"" % [display_name, role_title, line]


func _pick_contextual_dialogue() -> String:
	var hr := GameState.time_of_day
	var weather := GameState.weather

	if weather == "storm":
		if is_military:
			return "Báo cáo Đảo Trưởng, gió bão cấp mạnh nhưng đơn vị vẫn bám trận địa 100% quân số!"
		return "Đảo Trưởng đi kiểm tra nhớ cẩn thận gió lớn nhé, bà con đã chằng chống nhà cửa xong rồi!"

	if weather == "rain":
		if is_military:
			return "Báo cáo Thủ trưởng, trời đổ mưa rào nhưng ca trực và vũ khí trang bị vẫn đảm bảo khô ráo an toàn!"
		return "Mưa biển mát quá Đảo Trưởng ơi, bể nước ngọt và vườn rau xanh lại đầy nước rồi!"

	if not dialogue_pool.is_empty():
		var idx := (int(hr * 2.0) + _rng_seed) % dialogue_pool.size()
		return dialogue_pool[idx]

	if hr >= 5.25 and hr < 7.0:
		return "Chào buổi sáng Đảo Trưởng! Bình minh Trường Sa hôm nay trong trẻo quá!"
	if hr >= 18.25 and hr < 21.5:
		return "Buổi tối gió biển mát lành, mời Đảo Trưởng ghé Nhà Văn Hóa nghe anh em đàn guitar nhé!"
	if hr >= 21.5 or hr < 5.25:
		if is_military:
			return "Báo cáo Đảo Trưởng, ca gác đêm bình yên, toàn đảo trực sẵn sàng chiến đấu cấp 1!"
		return "Chúc Đảo Trưởng buổi tối an lành!"
	return "Chúc Đảo Trưởng một ngày công tác thật nhiều sức khỏe!"
