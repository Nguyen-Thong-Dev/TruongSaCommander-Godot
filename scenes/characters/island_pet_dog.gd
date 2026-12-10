extends Node3D
class_name IslandPetDog

## Authentic Vietnamese Phu Quoc Ridgeback ("Cho Phu Quoc long vang ven - Vang")
## - Single 7-bone procedural Skeleton3D + shared cached 2-surface ArrayMesh (2 Draw Calls, 0 extra textures,
##   cast_shadow = OFF, set_meta("no_batch", true)).
## - Signature golden-amber coat (#C2833A), brindle dorsal hair ridge ("xoay lung" #75471C), cream belly/paws
##   (#E6C896), dark tapered muzzle (#2B1F16), red collar (#B82222) with gleaming gold ID tag, alert pricked ears,
##   and curled sickle tail.
## - Standing/sitting skull crown top calibrated to Y = 0.552-0.556m (matches pet_dog_crouch palm FK 0.555m < 1cm!).
## - Dual-mode AI ("outdoor" Layer 1 yard patrol/follow & "indoor" Layer 2 daily schedule inside commander_home).
## - Zero per-frame heap allocations & clean _exit_tree() teardown.

enum DogBone {
	BODY = 0,
	HEAD = 1,
	TAIL = 2,
	LEG_FL = 3,
	LEG_FR = 4,
	LEG_BL = 5,
	LEG_BR = 6,
	COUNT = 7,
}

const BONE_NAMES: PackedStringArray = [
	"Body", "Head", "Tail", "LegFL", "LegFR", "LegBL", "LegBR",
]

const BODY_REST_POS := Vector3(0.0, 0.355, 0.0)
const BONE_REST_OFFSETS: Array[Vector3] = [
	Vector3(0.0, 0.355, 0.0),      # 0: Body (root)
	Vector3(0.0, 0.075, -0.215),   # 1: Head (pivot Y = 0.430, skull top Y = 0.552!)
	Vector3(0.0, 0.050, 0.220),    # 2: Tail (curled sickle base)
	Vector3(-0.072, -0.045, -0.155), # 3: LegFL (pivot Y = 0.310, sole Y = 0.000)
	Vector3( 0.072, -0.045, -0.155), # 4: LegFR
	Vector3(-0.074, -0.045,  0.165), # 5: LegBL
	Vector3( 0.074, -0.045,  0.165), # 6: LegBR
]

# Shared Phu Quoc Ridgeback PBR palette (0 textures!)
const COL_COAT := Color(0.761, 0.514, 0.227)      # #C2833A golden-amber coat
const COL_COAT_DARK := Color(0.640, 0.412, 0.168) # subtle shaded amber
const COL_BRINDLE := Color(0.459, 0.278, 0.110)   # #75471C brindle dorsal ridge & stripes
const COL_CREAM := Color(0.902, 0.784, 0.588)     # #E6C896 warm cream belly/chest/paws
const COL_MUZZLE := Color(0.169, 0.122, 0.086)    # #2B1F16 dark Phu Quoc mask & muzzle
const COL_COLLAR := Color(0.722, 0.133, 0.133)    # #B82222 red collar
const COL_GOLD := Color(0.950, 0.780, 0.220)      # gold ID tag
const COL_NOSE := Color(0.050, 0.045, 0.048)      # glossy wet black nose
const COL_EYE := Color(0.065, 0.042, 0.028)       # expressive dark amber-brown eyes
const COL_EYE_SPEC := Color(0.96, 0.96, 0.95)     # tiny catchlight sparkle
const COL_EAR_IN := Color(0.78, 0.56, 0.44)       # warm inner ear

# Indoor commander_home room-local routine spots
const INDOOR_DINING_POS := Vector3(-6.80, 0.0, 4.45)
const INDOOR_DINING_YAW: float = PI * 0.5
const INDOOR_TV_RUG_POS := Vector3(-0.20, 0.015, 1.85)
const INDOOR_TV_RUG_YAW: float = PI
const INDOOR_CUSHION_POS := Vector3(3.80, 0.02, 6.20)
const INDOOR_CUSHION_YAW: float = 0.65
const INDOOR_FOOD_BOWL_POS := Vector3(4.52, 0.0, 6.05)
const INDOOR_FEED_STAND_POS := Vector3(4.52, 0.0, 5.58)

const TROT_SPEED: float = 2.45
const RUN_SPEED: float = 4.95
const TURN_RATE: float = 7.5
const GREET_COOLDOWN_SEC: float = 26.0
const FAM_GREET_COOLDOWN_SEC: float = 24.0
const FAM_GREET_HOLD_SEC: float = 4.8
const FAM_OUTDOOR_DETECT_DIST: float = 12.0
const FAM_INDOOR_DETECT_DIST: float = 6.0
const FAM_SCAN_INTERVAL_SEC: float = 3.5
const NPC_PET_REACT_SEC: float = 2.5
const HAPPY_BOOST_FEED_SEC: float = 24.0
const HAPPY_BOOST_PET_SEC: float = 22.0
const DOG_VISIBILITY_END: float = 95.0
const STORY_PIER_WAIT_POS := Vector3(150.0, 2.85, 36.0)
const STORY_PIER_WAIT_YAW: float = 0.45
const FAMILY_OUTING_AHEAD_M: float = 2.55
const FAMILY_OUTING_SIDE_M: float = 1.45
const FAMILY_OUTING_MINH_ANH_CIRCLE_R: float = 1.65

static var _dog_mesh_cache: ArrayMesh = null
static var _fur_mat_cache: StandardMaterial3D = null
static var _gloss_mat_cache: StandardMaterial3D = null

# V13.0.0 Shared state synced seamlessly between PhuQuocDogOutdoor <-> PhuQuocDogIndoor
static var _shared_following: bool = false
static var _shared_happy_boost_t: float = 0.0
static var _shared_last_sync_msec: int = 0

var dog_name: String = "Vàng"
var following_commander: bool = false

var _mode: String = "outdoor"
var _home_anchor: Vector3 = Vector3.ZERO
var _bounds_min: Vector3 = Vector3(-12.0, 0.0, -12.0)
var _bounds_max: Vector3 = Vector3(12.0, 0.0, 12.0)
var _visual_layer: int = 1
var _has_setup: bool = false

var _skel: Skeleton3D = null
var _body_mi: MeshInstance3D = null

var _game_state: Node = null
var _player_ref: Node3D = null
var _ray_query: PhysicsRayQueryParameters3D = null

# V13.0.0 Zero-alloc cached Commander family refs (fam_wife, fam_son, fam_daughter)
var _fam_wife_ref: Node3D = null
var _fam_son_ref: Node3D = null
var _fam_daughter_ref: Node3D = null
var _fam_scan_timer: float = 0.0
var _fam_greet_cooldown: float = 0.0
var _fam_greet_target: Node3D = null
var _fam_greet_hold_timer: float = 0.0

# V13.0.0 NPC pet interaction & cached bond/weather state (zero per-frame heap alloc!)
var _npc_pet_timer: float = 0.0
var _npc_pet_pos: Vector3 = Vector3.ZERO
var _npc_pet_head_yaw: float = 0.0
var _cached_bond_ratio: float = 0.82
var _cached_is_raining: bool = false

# V15.0.0 Weekend Family Outing follow & Story Arc #4 (arc_anniv_vang) pier wait state (zero per-frame alloc!)
var _family_outing_follow: bool = false
var _family_outing_leader: Node3D = null
var _family_outing_orbit_phase: float = 0.0
var _family_outing_circle_timer: float = 0.0
var _family_outing_circle_cd: float = 12.0
var _story_lost_at_pier: bool = false
var _story_pier_greeted: bool = false

# State machine & movement (zero per-frame heap allocations!)
var _in_scene_pose: bool = false
var _scene_anim: String = "pet_happy"
var _cur_anim: String = "idle"
var _anim_t: float = 0.0
var _gait_phase: float = 0.0
var _move_speed_smooth: float = 0.0
var _feed_timer: float = 0.0
var _greet_cooldown: float = 0.0
var _patrol_wait_timer: float = 0.0
var _patrol_idx: int = 0
var _patrol_points: PackedVector3Array = PackedVector3Array()
var _target_yaw: float = 0.0
var _ground_sample_accum: float = 0.0
var _cached_ground_y: float = 0.0
var _has_ground_y: bool = false
var _body_cur_pos: Vector3 = BODY_REST_POS
var _bone_cur_rots: Array[Quaternion] = []


func _ready() -> void:
	set_meta("no_batch", true)
	if not is_in_group("island_pet_dogs"):
		add_to_group("island_pet_dogs")
	_game_state = get_node_or_null("/root/GameState")
	_ray_query = PhysicsRayQueryParameters3D.new()
	_ray_query.collision_mask = 1
	_cached_bond_ratio = _get_bond_ratio()

	_build_dog_rig()
	set_visual_layer_recursive(_visual_layer)

	if _has_setup:
		_apply_initial_placement()
	else:
		_home_anchor = position
		_build_patrol_waypoints()


func _exit_tree() -> void:
	_in_scene_pose = false
	following_commander = false
	_family_outing_follow = false
	_family_outing_leader = null
	_family_outing_circle_timer = 0.0
	_story_lost_at_pier = false
	_story_pier_greeted = false
	if _mode == "outdoor":
		reset_shared_state()
	_player_ref = null
	_game_state = null
	_ray_query = null
	_fam_wife_ref = null
	_fam_son_ref = null
	_fam_daughter_ref = null
	_fam_greet_target = null
	_fam_greet_hold_timer = 0.0
	_npc_pet_timer = 0.0
	if _body_mi != null and is_instance_valid(_body_mi):
		_body_mi.mesh = null
		_body_mi.skin = null
	_body_mi = null
	_skel = null
	_patrol_points = PackedVector3Array()
	_bone_cur_rots.clear()


static func reset_shared_state() -> void:
	_shared_following = false
	_shared_happy_boost_t = 0.0
	_shared_last_sync_msec = 0


static func _tick_shared_happy_boost(dt: float) -> void:
	if _shared_happy_boost_t <= 0.0:
		return
	var now_ms: int = Time.get_ticks_msec()
	if _shared_last_sync_msec == now_ms:
		return
	_shared_last_sync_msec = now_ms
	_shared_happy_boost_t = maxf(0.0, _shared_happy_boost_t - dt)


func setup(
	mode: String,
	home_anchor: Vector3,
	bounds_min: Vector3,
	bounds_max: Vector3,
	visual_layer: int = 1
) -> void:
	_mode = "indoor" if mode == "indoor" else "outdoor"
	_home_anchor = home_anchor
	_bounds_min = Vector3(minf(bounds_min.x, bounds_max.x), minf(bounds_min.y, bounds_max.y), minf(bounds_min.z, bounds_max.z))
	_bounds_max = Vector3(maxf(bounds_min.x, bounds_max.x), maxf(bounds_min.y, bounds_max.y), maxf(bounds_min.z, bounds_max.z))
	_visual_layer = visual_layer
	_has_setup = true
	following_commander = _shared_following if _mode == "outdoor" else false
	if is_inside_tree():
		_apply_initial_placement()
		set_visual_layer_recursive(_visual_layer)


func get_world_pos_if_outdoor_visible() -> Vector3:
	if _mode == "outdoor" and visible and is_inside_tree() and is_visible_in_tree():
		return global_position
	return Vector3.INF


func react_to_npc_pet(npc_pos: Vector3) -> void:
	if _in_scene_pose or _feed_timer > 0.0:
		return
	if _mode != "outdoor" or not visible or not is_inside_tree() or not is_visible_in_tree():
		return
	# Do not stop if running urgently to catch up with Commander!
	if following_commander:
		var player: Node3D = _get_player()
		if player != null and is_instance_valid(player) and player.visible:
			var dx_p: float = player.global_position.x - global_position.x
			var dz_p: float = player.global_position.z - global_position.z
			if dx_p * dx_p + dz_p * dz_p > 3.2 * 3.2:
				return
	_npc_pet_pos = npc_pos
	_npc_pet_timer = NPC_PET_REACT_SEC
	_shared_happy_boost_t = maxf(_shared_happy_boost_t, 6.0)


func get_interact_prompt() -> String:
	return "[E] Chơi với chú chó Vàng (Chó Phú Quốc)"


func set_visual_layer_recursive(layer: int) -> void:
	_visual_layer = layer
	_apply_layer_recursive(self, layer)


func enter_scene_pose(world_pos: Vector3, yaw: float, anim_name: String) -> void:
	_in_scene_pose = true
	_scene_anim = anim_name if not anim_name.is_empty() else "pet_happy"
	_cur_anim = _scene_anim
	_move_speed_smooth = 0.0
	_npc_pet_timer = 0.0
	_fam_greet_target = null
	_fam_greet_hold_timer = 0.0
	if _scene_anim == "pet_happy" or _scene_anim == "feed_happy":
		_shared_happy_boost_t = maxf(_shared_happy_boost_t, HAPPY_BOOST_PET_SEC)
	var target_world := world_pos
	if _mode == "indoor" and get_parent() is Node3D:
		var p3 := get_parent() as Node3D
		if absf(world_pos.y - p3.global_position.y) > 50.0:
			target_world = p3.to_global(world_pos)
	if is_inside_tree():
		global_position = target_world
		global_rotation = Vector3(0.0, yaw, 0.0)
	else:
		position = target_world
		rotation = Vector3(0.0, yaw, 0.0)
	_apply_dog_pose(_scene_anim, _anim_t, 1.0)


func exit_scene_pose() -> void:
	_in_scene_pose = false
	_cur_anim = "idle"
	_patrol_wait_timer = 0.8
	_has_ground_y = false


func trigger_feed_reaction() -> void:
	_feed_timer = 5.5
	_greet_cooldown = maxf(_greet_cooldown, 6.0)
	_npc_pet_timer = 0.0
	_fam_greet_target = null
	_fam_greet_hold_timer = 0.0
	_shared_happy_boost_t = maxf(_shared_happy_boost_t, HAPPY_BOOST_FEED_SEC)
	if AudioManager != null and AudioManager.has_method("play_dog_bark"):
		AudioManager.call("play_dog_bark", global_position)
	if _game_state != null and is_instance_valid(_game_state):
		if _game_state.has_method("add_morale"):
			_game_state.call("add_morale", 1.0)


func toggle_follow_commander() -> bool:
	if _mode != "outdoor":
		following_commander = false
		return false
	following_commander = not following_commander
	_shared_following = following_commander
	if following_commander:
		_npc_pet_timer = 0.0
		_fam_greet_target = null
		_fam_greet_hold_timer = 0.0
		if AudioManager != null and AudioManager.has_method("play_dog_bark"):
			AudioManager.call("play_dog_bark", global_position)
	else:
		if AudioManager != null and AudioManager.has_method("play_dog_whimper"):
			AudioManager.call("play_dog_whimper", global_position)
		_patrol_wait_timer = 1.2
		_has_ground_y = false
		_ground_sample_accum = 0.0
	return following_commander


func set_family_outing_follow(active: bool, leader: Node3D = null) -> void:
	if _mode != "outdoor":
		_family_outing_follow = false
		_family_outing_leader = null
		return
	if active:
		if _story_lost_at_pier:
			return
		var target_leader: Node3D = leader if (leader != null and is_instance_valid(leader)) else _get_player()
		var leader_outdoors: bool = (
			target_leader != null
			and is_instance_valid(target_leader)
			and target_leader.visible
			and (InteriorManager == null or not InteriorManager.is_inside_interior)
		)
		if not leader_outdoors:
			_family_outing_follow = false
			_family_outing_leader = null
			return
		_family_outing_follow = true
		_family_outing_leader = target_leader
		_family_outing_orbit_phase = 0.0
		_family_outing_circle_timer = 0.0
		_family_outing_circle_cd = 10.0
		_npc_pet_timer = 0.0
		_fam_greet_target = null
		_fam_greet_hold_timer = 0.0
		_shared_happy_boost_t = maxf(_shared_happy_boost_t, 16.0)
		_has_ground_y = false
		_ground_sample_accum = 0.0
		if is_inside_tree():
			var d_sq: float = global_position.distance_squared_to(target_leader.global_position)
			if d_sq > 42.0 * 42.0:
				var ppos: Vector3 = target_leader.global_position
				var fwd: Vector3 = -target_leader.global_transform.basis.z
				fwd.y = 0.0
				fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
				var rgt: Vector3 = target_leader.global_transform.basis.x
				rgt.y = 0.0
				rgt = rgt.normalized() if rgt.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)
				var spawn_cand: Vector3 = ppos + fwd * FAMILY_OUTING_AHEAD_M + rgt * FAMILY_OUTING_SIDE_M
				var on_plateau: bool = Vector2(spawn_cand.x, spawn_cand.z + 240.0).length_squared() < 380.0 * 380.0
				if on_plateau and OceanPhysics != null and OceanPhysics.has_method("is_inside_island_plateau"):
					on_plateau = bool(OceanPhysics.call("is_inside_island_plateau", spawn_cand.x, spawn_cand.z, 0.0))
				if on_plateau:
					var gy: float = _sample_ground_y(spawn_cand.x, maxf(ppos.y, 2.5), spawn_cand.z)
					if gy > 1.35:
						global_position = Vector3(spawn_cand.x, gy, spawn_cand.z)
						_cached_ground_y = gy
						_has_ground_y = true
			if AudioManager != null and AudioManager.has_method("play_dog_bark"):
				AudioManager.call("play_dog_bark", global_position)
	else:
		_family_outing_follow = false
		_family_outing_leader = null
		_family_outing_circle_timer = 0.0
		_patrol_wait_timer = 1.0
		_has_ground_y = false
		_ground_sample_accum = 0.0


func is_family_outing_follow() -> bool:
	return _family_outing_follow


func set_story_lost_at_pier(active: bool) -> void:
	if _mode != "outdoor":
		_story_lost_at_pier = false
		return
	if active:
		_story_lost_at_pier = true
		_story_pier_greeted = false
		_family_outing_follow = false
		_family_outing_leader = null
		_family_outing_circle_timer = 0.0
		following_commander = false
		_shared_following = false
		_npc_pet_timer = 0.0
		_fam_greet_target = null
		_fam_greet_hold_timer = 0.0
		_move_speed_smooth = 0.0
		_cur_anim = "sit_wait"
		var safe_y: float = STORY_PIER_WAIT_POS.y
		if is_inside_tree():
			var gy: float = _sample_ground_y(STORY_PIER_WAIT_POS.x, STORY_PIER_WAIT_POS.y, STORY_PIER_WAIT_POS.z)
			if gy > 1.35 and gy < 8.0:
				safe_y = gy
			global_position = Vector3(STORY_PIER_WAIT_POS.x, safe_y, STORY_PIER_WAIT_POS.z)
			global_rotation = Vector3(0.0, STORY_PIER_WAIT_YAW, 0.0)
		else:
			position = Vector3(STORY_PIER_WAIT_POS.x, safe_y, STORY_PIER_WAIT_POS.z)
			rotation = Vector3(0.0, STORY_PIER_WAIT_YAW, 0.0)
		_cached_ground_y = safe_y
		_has_ground_y = true
		_ground_sample_accum = 0.0
	else:
		var was_lost: bool = _story_lost_at_pier
		_story_lost_at_pier = false
		_story_pier_greeted = false
		_patrol_wait_timer = 1.0
		_has_ground_y = false
		_ground_sample_accum = 0.0
		if was_lost and _has_setup and is_inside_tree():
			if global_position.distance_squared_to(_home_anchor) > 35.0 * 35.0:
				var home_y: float = _home_anchor.y
				var gy_h: float = _sample_ground_y(_home_anchor.x, _home_anchor.y, _home_anchor.z)
				if gy_h > 1.35 and gy_h < 8.0:
					home_y = gy_h
				global_position = Vector3(_home_anchor.x, home_y, _home_anchor.z)
				global_rotation = Vector3(0.0, PI - 0.35, 0.0)
				_cached_ground_y = home_y
				_has_ground_y = true
				_move_speed_smooth = 0.0
				_cur_anim = "idle"


func is_story_lost_at_pier() -> bool:
	return _story_lost_at_pier


func reset_for_new_game() -> void:
	_in_scene_pose = false
	_scene_anim = "pet_happy"
	_cur_anim = "idle"
	following_commander = false
	_family_outing_follow = false
	_family_outing_leader = null
	_family_outing_orbit_phase = 0.0
	_family_outing_circle_timer = 0.0
	_family_outing_circle_cd = 12.0
	_story_lost_at_pier = false
	_story_pier_greeted = false
	_feed_timer = 0.0
	_greet_cooldown = 0.0
	_fam_greet_cooldown = 0.0
	_fam_greet_target = null
	_fam_greet_hold_timer = 0.0
	_npc_pet_timer = 0.0
	_patrol_wait_timer = 0.0
	_patrol_idx = 0
	_move_speed_smooth = 0.0
	_has_ground_y = false
	_ground_sample_accum = 0.0
	if _mode == "outdoor":
		reset_shared_state()
	if _has_setup and is_inside_tree():
		_apply_initial_placement()


func _apply_layer_recursive(node: Node, layer: int) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layer
	for c in node.get_children():
		_apply_layer_recursive(c, layer)


func _apply_initial_placement() -> void:
	if _mode == "indoor":
		var init_pos := _get_indoor_schedule_target(_get_hour())
		position = init_pos
		rotation = Vector3(0.0, _target_yaw, 0.0)
		_cached_ground_y = init_pos.y
		_has_ground_y = true
	else:
		global_position = _home_anchor
		global_rotation = Vector3(0.0, PI - 0.35, 0.0)
		_cached_ground_y = _home_anchor.y
		_has_ground_y = true
	_build_patrol_waypoints()


func _build_patrol_waypoints() -> void:
	_patrol_points = PackedVector3Array()
	if _mode == "indoor":
		# Clear open floor waypoints inside commander_home (zero coffee-table / sofa overlap!)
		_patrol_points.append(INDOOR_CUSHION_POS)
		_patrol_points.append(Vector3(2.35, 0.0, 1.95))
		_patrol_points.append(Vector3(-0.20, 0.0, 0.55))
		_patrol_points.append(Vector3(2.40, 0.0, 5.45))
		_patrol_points.append(Vector3(-4.15, 0.0, 1.40))
	else:
		# Curated open lawn & stone-walkway loop strictly inside residence bounds, tracing around veranda/swing/doghouse!
		var b_min := _bounds_min
		var b_max := _bounds_max
		var base_y := _home_anchor.y
		var raw_pts: Array[Vector3] = [
			_home_anchor,
			Vector3(_home_anchor.x + 2.8, base_y, _home_anchor.z + 2.4),
			Vector3(_home_anchor.x + 9.2, base_y, _home_anchor.z + 2.3),
			Vector3(_home_anchor.x + 13.8, base_y, _home_anchor.z + 2.0),
			Vector3(_home_anchor.x + 9.2, base_y, _home_anchor.z + 2.3),
			Vector3(_home_anchor.x + 2.8, base_y, _home_anchor.z + 2.4),
			Vector3(_home_anchor.x - 3.6, base_y, _home_anchor.z + 1.8),
			Vector3(_home_anchor.x - 4.8, base_y, _home_anchor.z - 3.2),
			Vector3(_home_anchor.x - 7.4, base_y, _home_anchor.z - 7.2),
			Vector3(_home_anchor.x - 4.8, base_y, _home_anchor.z - 3.2),
			Vector3(_home_anchor.x - 3.4, base_y, _home_anchor.z + 1.4),
		]
		for pt in raw_pts:
			var cp := Vector3(
				clampf(pt.x, b_min.x + 0.6, b_max.x - 0.6),
				base_y,
				clampf(pt.z, b_min.z + 0.6, b_max.z - 0.6)
			)
			_patrol_points.append(cp)


# ==============================================================================
# PROCEDURAL 7-BONE SKINNED PHU QUOC DOG RIG (2 DRAW CALLS, 0 TEXTURES!)
# ==============================================================================
func _build_dog_rig() -> void:
	_skel = Skeleton3D.new()
	_skel.name = "PhuQuocSkeleton"
	_skel.set_meta("no_batch", true)
	add_child(_skel)

	_bone_cur_rots.resize(DogBone.COUNT)
	for bi in range(DogBone.COUNT):
		_skel.add_bone(BONE_NAMES[bi])
		if bi > 0:
			_skel.set_bone_parent(bi, DogBone.BODY)
		var rpos: Vector3 = BONE_REST_OFFSETS[bi]
		_skel.set_bone_rest(bi, Transform3D(Basis.IDENTITY, rpos))
		_bone_cur_rots[bi] = Quaternion.IDENTITY
	_skel.reset_bone_poses()

	var skin := Skin.new()
	for bi in range(DogBone.COUNT):
		var g_rest: Transform3D = _skel.get_bone_global_rest(bi)
		skin.add_bind(bi, g_rest.affine_inverse())

	_body_mi = MeshInstance3D.new()
	_body_mi.name = "PhuQuocMesh"
	_body_mi.mesh = _get_or_build_dog_mesh()
	_body_mi.skin = skin
	_body_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body_mi.visibility_range_end = DOG_VISIBILITY_END
	_body_mi.extra_cull_margin = 0.65
	_body_mi.set_meta("no_batch", true)
	_skel.add_child(_body_mi)
	_body_mi.skeleton = NodePath("..")


static func _get_or_build_dog_mesh() -> ArrayMesh:
	if _dog_mesh_cache != null:
		return _dog_mesh_cache

	if _fur_mat_cache == null:
		var mf := StandardMaterial3D.new()
		mf.albedo_color = Color.WHITE
		mf.roughness = 0.86
		mf.metallic = 0.0
		mf.vertex_color_use_as_albedo = true
		_fur_mat_cache = mf

	if _gloss_mat_cache == null:
		var mg := StandardMaterial3D.new()
		mg.albedo_color = Color.WHITE
		mg.roughness = 0.18
		mg.metallic = 0.34
		mg.vertex_color_use_as_albedo = true
		_gloss_mat_cache = mg

	var mesh := ArrayMesh.new()
	var st_fur := SurfaceTool.new()
	st_fur.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_fur.set_material(_fur_mat_cache)

	var st_gloss := SurfaceTool.new()
	st_gloss.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_gloss.set_material(_gloss_mat_cache)

	# Compute exact skeleton-space bind origins for each bone
	var o_body: Vector3 = BONE_REST_OFFSETS[DogBone.BODY]
	var o_head: Vector3 = o_body + BONE_REST_OFFSETS[DogBone.HEAD]
	var o_tail: Vector3 = o_body + BONE_REST_OFFSETS[DogBone.TAIL]
	var o_fl: Vector3 = o_body + BONE_REST_OFFSETS[DogBone.LEG_FL]
	var o_fr: Vector3 = o_body + BONE_REST_OFFSETS[DogBone.LEG_FR]
	var o_bl: Vector3 = o_body + BONE_REST_OFFSETS[DogBone.LEG_BL]
	var o_br: Vector3 = o_body + BONE_REST_OFFSETS[DogBone.LEG_BR]

	# --- BONE 0: ATHLETIC PHU QUOC BODY TORSO + XOAY LUNG RIDGE + BRINDLE STRIPES + RED COLLAR ---
	# Deep barrel chest & athletic tucked loin
	_add_ellipsoid(st_fur, o_body + Vector3(0.0, 0.005, -0.095), Vector3(0.102, 0.092, 0.145), COL_COAT, DogBone.BODY, 14, 8)
	_add_ellipsoid(st_fur, o_body + Vector3(0.0, 0.014, 0.055), Vector3(0.088, 0.076, 0.135), COL_COAT, DogBone.BODY, 12, 8)
	_add_ellipsoid(st_fur, o_body + Vector3(0.0, 0.004, 0.165), Vector3(0.086, 0.078, 0.092), COL_COAT_DARK, DogBone.BODY, 12, 7)
	# Warm cream chest bib & soft underside belly
	_add_ellipsoid(st_fur, o_body + Vector3(0.0, -0.022, -0.172), Vector3(0.068, 0.068, 0.072), COL_CREAM, DogBone.BODY, 10, 6)
	_add_ellipsoid(st_fur, o_body + Vector3(0.0, -0.048, -0.035), Vector3(0.070, 0.044, 0.145), COL_CREAM, DogBone.BODY, 10, 6)

	# Signature Phu Quoc Dorsal Hair Ridge ("Xoay Lung") running cleanly along spine (z = -0.12..+0.15)
	_add_box_skinned(st_fur, o_body + Vector3(0.0, 0.088, -0.065), Vector3(0.036, 0.024, 0.115), COL_BRINDLE, DogBone.BODY, Vector3(-0.08, 0.0, 0.0))
	_add_box_skinned(st_fur, o_body + Vector3(0.0, 0.093,  0.035), Vector3(0.030, 0.026, 0.115), COL_BRINDLE, DogBone.BODY, Vector3(0.02, 0.0, 0.0))
	_add_box_skinned(st_fur, o_body + Vector3(0.0, 0.084,  0.125), Vector3(0.022, 0.020, 0.078), COL_BRINDLE, DogBone.BODY, Vector3(0.14, 0.0, 0.0))
	# Characteristic Phu Quoc brindle flank stripes ("long vang ven")
	for side_s: float in [-1.0, 1.0]:
		for sz_s: float in [-0.115, -0.040, 0.035, 0.110]:
			var rx_s: float = 0.096 if sz_s < 0.0 else 0.084
			_add_box_skinned(
				st_fur,
				o_body + Vector3(side_s * rx_s, 0.022, sz_s),
				Vector3(0.012, 0.076, 0.022),
				COL_BRINDLE,
				DogBone.BODY,
				Vector3(0.16, 0.0, side_s * 0.14)
			)

	# Red collar + gleaming gold ID tag around neck base
	_add_cyl_skinned(st_fur, o_body + Vector3(0.0, 0.056, -0.205), 0.062, 0.070, 0.034, COL_COLLAR, DogBone.BODY, 14, Vector3(0.68, 0.0, 0.0))
	_add_cyl_skinned(st_gloss, o_body + Vector3(0.0, 0.012, -0.252), 0.015, 0.015, 0.006, COL_GOLD, DogBone.BODY, 10, Vector3(0.25, 0.0, 0.0))

	# --- BONE 1: SCULPTED HEAD, PRICKED EARS, DARK MUZZLE, BLACK NOSE & EXPRESSIVE EYES ---
	# Muscular arched neck rising forward-up
	_add_cyl_skinned(st_fur, o_head + Vector3(0.0, 0.026, -0.022), 0.050, 0.062, 0.118, COL_COAT, DogBone.HEAD, 12, Vector3(0.56, 0.0, 0.0))
	# Sculpted cranium (center Y = 0.430 + 0.062 = 0.492, radius_y = 0.060 -> crown top = 0.552 m!)
	_add_ellipsoid(st_fur, o_head + Vector3(0.0, 0.062, -0.056), Vector3(0.060, 0.060, 0.072), COL_COAT, DogBone.HEAD, 14, 9)
	# Subtle dark brindle forehead/crown accent
	_add_ellipsoid(st_fur, o_head + Vector3(0.0, 0.098, -0.054), Vector3(0.036, 0.022, 0.050), COL_COAT_DARK, DogBone.HEAD, 10, 6)
	# Cream cheeks & lower jaw fur
	_add_ellipsoid(st_fur, o_head + Vector3(0.0, 0.034, -0.076), Vector3(0.054, 0.030, 0.048), COL_CREAM, DogBone.HEAD, 10, 6)
	# Tapered dark Phu Quoc muzzle & lower jaw
	_add_box_skinned(st_fur, o_head + Vector3(0.0, 0.044, -0.130), Vector3(0.046, 0.036, 0.078), COL_MUZZLE, DogBone.HEAD, Vector3(0.08, 0.0, 0.0))
	_add_box_skinned(st_fur, o_head + Vector3(0.0, 0.024, -0.122), Vector3(0.038, 0.018, 0.066), COL_MUZZLE.lightened(0.08), DogBone.HEAD, Vector3(0.04, 0.0, 0.0))
	# Glossy wet black nose tip
	_add_ellipsoid(st_gloss, o_head + Vector3(0.0, 0.052, -0.172), Vector3(0.017, 0.014, 0.014), COL_NOSE, DogBone.HEAD, 10, 6)
	# Expressive dark eyes + tiny warm catchlight dots
	for sx_e: float in [-1.0, 1.0]:
		_add_ellipsoid(st_gloss, o_head + Vector3(sx_e * 0.036, 0.070, -0.106), Vector3(0.011, 0.012, 0.010), COL_EYE, DogBone.HEAD, 10, 6)
		_add_ellipsoid(st_gloss, o_head + Vector3(sx_e * 0.038, 0.074, -0.114), Vector3(0.0038, 0.0040, 0.0032), COL_EYE_SPEC, DogBone.HEAD, 6, 4)
		# Pricked alert triangular Phu Quoc ears angled gently outward (crown center clear for palm pat!)
		var ear_rot := Vector3(0.14, sx_e * -0.22, -sx_e * 0.24)
		_add_cyl_skinned(st_fur, o_head + Vector3(sx_e * 0.046, 0.128, -0.040), 0.005, 0.026, 0.074, COL_COAT_DARK, DogBone.HEAD, 6, ear_rot)
		_add_cyl_skinned(st_fur, o_head + Vector3(sx_e * 0.045, 0.122, -0.047), 0.003, 0.015, 0.052, COL_EAR_IN, DogBone.HEAD, 5, ear_rot)

	# --- BONE 2: CURLED PHU QUOC SICKLE TAIL ---
	var t_pts: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		Vector3(0.0, 0.045, 0.078),
		Vector3(0.0, 0.128, 0.102),
		Vector3(0.0, 0.192, 0.055),
		Vector3(0.0, 0.212, -0.018),
	]
	var t_rads: Array[float] = [0.025, 0.022, 0.018, 0.014, 0.008]
	for ti in range(4):
		var tc: Color = COL_BRINDLE if ti >= 2 else COL_COAT
		_add_tapered_seg(st_fur, o_tail + t_pts[ti], o_tail + t_pts[ti + 1], t_rads[ti], t_rads[ti + 1], tc, DogBone.TAIL, 8)
	_add_ellipsoid(st_fur, o_tail + t_pts[4], Vector3(0.010, 0.010, 0.012), COL_CREAM, DogBone.TAIL, 6, 5)

	# --- BONES 3..6: 4 ARTICULATED LEGS WITH CREAM PAWS (SOLES STRICTLY AT Y = 0.000m!) ---
	# Front legs (pivots at Y = 0.310m -> upper 0.155m + lower 0.130m + paw pad 0.025m -> Y = 0.000m!)
	for fi in range(2):
		var fb: int = DogBone.LEG_FL if fi == 0 else DogBone.LEG_FR
		var fo: Vector3 = o_fl if fi == 0 else o_fr
		_add_cyl_skinned(st_fur, fo + Vector3(0.0, -0.068, 0.004), 0.032, 0.024, 0.155, COL_COAT, fb, 8, Vector3(0.05, 0.0, 0.0))
		_add_cyl_skinned(st_fur, fo + Vector3(0.0, -0.210, 0.002), 0.022, 0.017, 0.140, COL_COAT.lerp(COL_CREAM, 0.35), fb, 8, Vector3(-0.04, 0.0, 0.0))
		_add_ellipsoid(st_fur, fo + Vector3(0.0, -0.292, -0.014), Vector3(0.024, 0.018, 0.032), COL_CREAM, fb, 8, 6)

	# Hind legs (muscular thigh + angled hock + cream paw -> Y = 0.000m!)
	for hi in range(2):
		var hb: int = DogBone.LEG_BL if hi == 0 else DogBone.LEG_BR
		var ho: Vector3 = o_bl if hi == 0 else o_br
		_add_ellipsoid(st_fur, ho + Vector3(0.0, -0.052, 0.008), Vector3(0.038, 0.072, 0.048), COL_COAT, hb, 9, 6)
		_add_cyl_skinned(st_fur, ho + Vector3(0.0, -0.148, 0.024), 0.025, 0.019, 0.110, COL_COAT_DARK, hb, 8, Vector3(-0.24, 0.0, 0.0))
		_add_cyl_skinned(st_fur, ho + Vector3(0.0, -0.238, 0.018), 0.019, 0.016, 0.108, COL_COAT.lerp(COL_CREAM, 0.40), hb, 8, Vector3(0.18, 0.0, 0.0))
		_add_ellipsoid(st_fur, ho + Vector3(0.0, -0.292, -0.008), Vector3(0.025, 0.018, 0.033), COL_CREAM, hb, 8, 6)

	st_fur.commit(mesh)
	st_gloss.commit(mesh)
	_dog_mesh_cache = mesh
	return mesh


static func _add_box_skinned(
	st: SurfaceTool,
	pos: Vector3,
	sz: Vector3,
	col: Color,
	bone_idx: int,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	_append_prim_skinned(st, bm, Transform3D(Basis.from_euler(rot_euler), pos), col, bone_idx)


static func _add_cyl_skinned(
	st: SurfaceTool,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	bone_idx: int,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	_append_prim_skinned(st, cm, Transform3D(Basis.from_euler(rot_euler), pos), col, bone_idx)


static func _add_ellipsoid(
	st: SurfaceTool,
	pos: Vector3,
	radii: Vector3,
	col: Color,
	bone_idx: int,
	segs: int = 12,
	rings: int = 8
) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = segs
	sm.rings = rings
	var b := Basis.from_scale(radii)
	_append_prim_skinned(st, sm, Transform3D(b, pos), col, bone_idx)


static func _add_tapered_seg(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	r0: float,
	r1: float,
	col: Color,
	bone_idx: int,
	segs: int = 8
) -> void:
	var d := p1 - p0
	var ln := d.length()
	if ln < 0.001:
		return
	var y_ax := d / ln
	var ref := Vector3.RIGHT if absf(y_ax.dot(Vector3.RIGHT)) < 0.92 else Vector3.FORWARD
	var x_ax := y_ax.cross(ref).normalized()
	var z_ax := x_ax.cross(y_ax).normalized()
	var cm := CylinderMesh.new()
	cm.bottom_radius = r0
	cm.top_radius = r1
	cm.height = ln
	cm.radial_segments = segs
	cm.rings = 1
	_append_prim_skinned(st, cm, Transform3D(Basis(x_ax, y_ax, z_ax), (p0 + p1) * 0.5), col, bone_idx)


static func _append_prim_skinned(
	st: SurfaceTool,
	prim: PrimitiveMesh,
	xform: Transform3D,
	col: Color,
	bone_idx: int
) -> void:
	var arrs := prim.get_mesh_arrays()
	if arrs.size() < Mesh.ARRAY_MAX:
		return
	var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
	if not (verts_v is PackedVector3Array):
		return
	var verts := verts_v as PackedVector3Array
	var nrms_v: Variant = arrs[Mesh.ARRAY_NORMAL]
	var has_nrm := (nrms_v is PackedVector3Array) and (nrms_v as PackedVector3Array).size() == verts.size()
	var nrms: PackedVector3Array = (nrms_v as PackedVector3Array) if has_nrm else PackedVector3Array()
	var idxs_v: Variant = arrs[Mesh.ARRAY_INDEX]
	var has_idx := (idxs_v is PackedInt32Array) and not (idxs_v as PackedInt32Array).is_empty()
	var idxs: PackedInt32Array = (idxs_v as PackedInt32Array) if has_idx else PackedInt32Array()
	var norm_basis := xform.basis.inverse().transposed()
	var bones := PackedInt32Array([bone_idx, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	if has_idx:
		for k in range(idxs.size()):
			var vi := idxs[k]
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.set_bones(bones)
			st.set_weights(weights)
			st.add_vertex(xform * verts[vi])
	else:
		for vi in range(verts.size()):
			st.set_color(col)
			if has_nrm:
				st.set_normal((norm_basis * nrms[vi]).normalized())
			st.set_bones(bones)
			st.set_weights(weights)
			st.add_vertex(xform * verts[vi])


# ==============================================================================
# DUAL-MODE AI & ZERO-ALLOC PROCEDURAL ANIMATION LOOP
# ==============================================================================
func _should_skip_tick() -> bool:
	if _in_scene_pose:
		return false
	if not is_visible_in_tree():
		return true
	if _mode == "outdoor":
		var cctv_on := false
		if InteriorManager != null and InteriorManager.is_inside_interior:
			var ext_uav := InteriorManager.has_method("is_external_uav_pilot_view_active") and bool(InteriorManager.call("is_external_uav_pilot_view_active"))
			cctv_on = InteriorManager.has_method("is_cctv_outdoor_view_active") and bool(InteriorManager.call("is_cctv_outdoor_view_active"))
			if not ext_uav and not cctv_on:
				return true
		if not following_commander and not _family_outing_follow:
			var ref_pos := Vector3.ZERO
			var has_ref := false
			if cctv_on and InteriorManager != null and InteriorManager.has_method("get_cctv_camera_world_pos"):
				ref_pos = InteriorManager.call("get_cctv_camera_world_pos") as Vector3
				has_ref = true
			else:
				var vp := get_viewport()
				var cam := vp.get_camera_3d() if vp != null else null
				if cam != null and is_instance_valid(cam):
					ref_pos = cam.global_position
					has_ref = true
			if has_ref and ref_pos.distance_squared_to(global_position) > DOG_VISIBILITY_END * DOG_VISIBILITY_END:
				return true
	return false


func _physics_process(delta: float) -> void:
	if _in_scene_pose or _should_skip_tick():
		return
	var dt := minf(delta, 0.06)
	_tick_shared_happy_boost(dt)
	_cached_bond_ratio = _get_bond_ratio()
	if _mode == "outdoor":
		_shared_following = following_commander
		_cached_is_raining = _is_rain_or_storm()
	if _greet_cooldown > 0.0:
		_greet_cooldown = maxf(0.0, _greet_cooldown - dt)
	if _fam_greet_cooldown > 0.0:
		_fam_greet_cooldown = maxf(0.0, _fam_greet_cooldown - dt)
	if _feed_timer > 0.0:
		_feed_timer = maxf(0.0, _feed_timer - dt)
	if _npc_pet_timer > 0.0:
		_npc_pet_timer = maxf(0.0, _npc_pet_timer - dt)
	_refresh_family_refs(dt)

	if _mode == "indoor":
		_update_indoor_ai(dt)
	else:
		_update_outdoor_ai(dt)


func _process(delta: float) -> void:
	if _should_skip_tick():
		return
	var dt := minf(delta, 0.06)
	_anim_t = fmod(_anim_t + dt, 10000.0)

	if _in_scene_pose:
		_apply_dog_pose(_scene_anim, _anim_t, clampf(1.0 - exp(-10.0 * dt), 0.05, 1.0))
		return

	if _move_speed_smooth > 0.15:
		_gait_phase = fmod(_gait_phase + dt * (5.5 + _move_speed_smooth * 2.2), TAU)
	_apply_dog_pose(_cur_anim, _anim_t, clampf(1.0 - exp(-9.5 * dt), 0.04, 1.0))


func _get_hour() -> float:
	if _game_state != null and is_instance_valid(_game_state):
		var tod_v: Variant = _game_state.get("time_of_day")
		if tod_v != null:
			return float(tod_v)
	return 9.0


func _get_bond_ratio() -> float:
	if _game_state != null and is_instance_valid(_game_state):
		var bond_v: Variant = _game_state.get("pet_dog_bond")
		if bond_v != null:
			return clampf(float(bond_v) / 100.0, 0.0, 1.0)
	return 0.82


func _get_greet_speed_mul() -> float:
	var boost: float = 0.12 if _shared_happy_boost_t > 0.0 else 0.0
	return lerpf(0.95, 1.24, _cached_bond_ratio) + boost


func _is_rain_or_storm() -> bool:
	if _game_state == null or not is_instance_valid(_game_state):
		return false
	var w_v: Variant = _game_state.get("weather")
	var w_str: String = str(w_v) if w_v != null else "calm"
	if w_str == "storm":
		return true
	var rf_v: Variant = _game_state.get("rain_factor")
	var rf: float = float(rf_v) if rf_v != null else 0.0
	return rf > 0.35


func _refresh_family_refs(dt: float) -> void:
	var w_ok: bool = _fam_wife_ref != null and is_instance_valid(_fam_wife_ref)
	var s_ok: bool = _fam_son_ref != null and is_instance_valid(_fam_son_ref)
	var d_ok: bool = _fam_daughter_ref != null and is_instance_valid(_fam_daughter_ref)
	if w_ok and s_ok and d_ok:
		return
	_fam_scan_timer -= dt
	if _fam_scan_timer > 0.0:
		return
	_fam_scan_timer = FAM_SCAN_INTERVAL_SEC
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var nodes: Array[Node] = tree.get_nodes_in_group("island_npcs")
	for n: Node in nodes:
		if not (n is Node3D) or not is_instance_valid(n):
			continue
		var nid_v: Variant = n.get("npc_id")
		if nid_v == null:
			continue
		var nid: String = str(nid_v)
		if nid == "fam_wife":
			_fam_wife_ref = n as Node3D
		elif nid == "fam_son":
			_fam_son_ref = n as Node3D
		elif nid == "fam_daughter":
			_fam_daughter_ref = n as Node3D


func _eval_family_outdoor_dist_sq(cand: Node3D, gpos: Vector3) -> float:
	if cand == null or not is_instance_valid(cand):
		return 1e18
	if not cand.visible or not cand.is_visible_in_tree():
		return 1e18
	var staged_v: Variant = cand.get("_staged_indoors")
	if staged_v != null and bool(staged_v):
		return 1e18
	var fpos: Vector3 = cand.global_position
	if absf(fpos.y - gpos.y) > 4.5:
		return 1e18
	if (
		fpos.x < _bounds_min.x - 2.5 or fpos.x > _bounds_max.x + 2.5
		or fpos.z < _bounds_min.z - 2.5 or fpos.z > _bounds_max.z + 2.5
	):
		return 1e18
	var dx: float = fpos.x - gpos.x
	var dz: float = fpos.z - gpos.z
	var d2: float = dx * dx + dz * dz
	if d2 > FAM_OUTDOOR_DETECT_DIST * FAM_OUTDOOR_DETECT_DIST:
		return 1e18
	return d2


func _find_nearest_family_outdoor(gpos: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d2: float = 1e17
	var d_w: float = _eval_family_outdoor_dist_sq(_fam_wife_ref, gpos)
	if d_w < best_d2:
		best_d2 = d_w
		best = _fam_wife_ref
	var d_s: float = _eval_family_outdoor_dist_sq(_fam_son_ref, gpos)
	if d_s < best_d2:
		best_d2 = d_s
		best = _fam_son_ref
	var d_d: float = _eval_family_outdoor_dist_sq(_fam_daughter_ref, gpos)
	if d_d < best_d2:
		best = _fam_daughter_ref
	return best


func _eval_family_indoor_dist_sq(cand: Node3D, cur_local: Vector3, parent_n3: Node3D) -> float:
	if cand == null or not is_instance_valid(cand) or parent_n3 == null:
		return 1e18
	if not cand.visible or not cand.is_visible_in_tree():
		return 1e18
	var fworld: Vector3 = cand.global_position
	if absf(fworld.y - global_position.y) > 4.0:
		return 1e18
	var f_local: Vector3 = parent_n3.to_local(fworld)
	if f_local.x < -6.2 or f_local.x > 5.2 or f_local.z < -2.2 or f_local.z > 7.2:
		return 1e18
	var dx: float = f_local.x - cur_local.x
	var dz: float = f_local.z - cur_local.z
	var d2: float = dx * dx + dz * dz
	if d2 > FAM_INDOOR_DETECT_DIST * FAM_INDOOR_DETECT_DIST:
		return 1e18
	return d2


func _find_nearest_family_indoor(cur_local: Vector3, parent_n3: Node3D) -> Node3D:
	var best: Node3D = null
	var best_d2: float = 1e17
	var d_w: float = _eval_family_indoor_dist_sq(_fam_wife_ref, cur_local, parent_n3)
	if d_w < best_d2:
		best_d2 = d_w
		best = _fam_wife_ref
	var d_s: float = _eval_family_indoor_dist_sq(_fam_son_ref, cur_local, parent_n3)
	if d_s < best_d2:
		best_d2 = d_s
		best = _fam_son_ref
	var d_d: float = _eval_family_indoor_dist_sq(_fam_daughter_ref, cur_local, parent_n3)
	if d_d < best_d2:
		best = _fam_daughter_ref
	return best


func _get_player() -> Node3D:
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref
	var tree := get_tree()
	if tree != null:
		var p := tree.get_first_node_in_group("player")
		if p is Node3D:
			_player_ref = p as Node3D
	return _player_ref


func _get_indoor_schedule_slot(hour: float) -> int:
	# 0: Meal time (dining), 1: Evening TV (living room rug), 2: Night (pet cushion), 3: Daytime free/greet
	if (hour >= 6.25 and hour < 7.0) or (hour >= 11.75 and hour < 13.25) or (hour >= 18.5 and hour < 19.5):
		return 0
	if hour >= 19.5 and hour < 21.75:
		return 1
	if hour >= 21.75 or hour < 5.5:
		return 2
	return 3


func _get_indoor_schedule_target(hour: float) -> Vector3:
	var slot := _get_indoor_schedule_slot(hour)
	match slot:
		0:
			_target_yaw = INDOOR_DINING_YAW
			return INDOOR_DINING_POS
		1:
			_target_yaw = INDOOR_TV_RUG_YAW
			return INDOOR_TV_RUG_POS
		2:
			_target_yaw = INDOOR_CUSHION_YAW
			return INDOOR_CUSHION_POS
		_:
			_target_yaw = 0.35
			return INDOOR_CUSHION_POS


func _steer_indoor_waypoint(cur_p: Vector3, final_goal: Vector3) -> Vector3:
	# Route cleanly around central coffee table (-0.20, 2.85) & sofa (-0.20, 4.35) without furniture clipping!
	var crossing_living := (cur_p.x > 1.2 and final_goal.x < -3.5) or (cur_p.x < -3.5 and final_goal.x > 1.2)
	if crossing_living and cur_p.z > 2.2 and final_goal.z > 2.2:
		if cur_p.x > 1.2:
			return Vector3(1.85, 0.0, 1.55)
		return Vector3(-3.80, 0.0, 1.55)
	if absf(cur_p.x - (-0.20)) < 1.35 and ((cur_p.z < 2.2 and final_goal.z > 4.6) or (cur_p.z > 4.6 and final_goal.z < 2.2)):
		return Vector3(2.10, 0.0, cur_p.z)
	return final_goal


func _update_indoor_ai(dt: float) -> void:
	var cur_p := position
	var hour := _get_hour()
	var slot := _get_indoor_schedule_slot(hour)

	if _feed_timer > 0.0:
		var d_bowl := Vector2(INDOOR_FEED_STAND_POS.x - cur_p.x, INDOOR_FEED_STAND_POS.z - cur_p.z).length()
		if d_bowl > 0.24:
			if _move_indoor_toward(_steer_indoor_waypoint(cur_p, INDOOR_FEED_STAND_POS), TROT_SPEED * 1.15, dt):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			position.y = lerpf(position.y, 0.0, clampf(dt * 8.0, 0.0, 1.0))
			rotation.y = lerp_angle(rotation.y, atan2(-(INDOOR_FOOD_BOWL_POS.x - cur_p.x), -(INDOOR_FOOD_BOWL_POS.z - cur_p.z)), clampf(dt * TURN_RATE, 0.0, 1.0))
			_cur_anim = "feed_happy"
		return

	if slot == 0:
		# Meal times: sit attentively beside dining table wagging tail!
		var d := Vector2(INDOOR_DINING_POS.x - cur_p.x, INDOOR_DINING_POS.z - cur_p.z).length()
		if d > 0.30:
			if _move_indoor_toward(_steer_indoor_waypoint(cur_p, INDOOR_DINING_POS), TROT_SPEED, dt):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			position.y = lerpf(position.y, INDOOR_DINING_POS.y, clampf(dt * 8.0, 0.0, 1.0))
			rotation.y = lerp_angle(rotation.y, INDOOR_DINING_YAW, clampf(dt * TURN_RATE, 0.0, 1.0))
			_cur_anim = "sit_wait"
		return

	if slot == 1:
		# Evening TV: curl up happily on living room rug facing family!
		var d := Vector2(INDOOR_TV_RUG_POS.x - cur_p.x, INDOOR_TV_RUG_POS.z - cur_p.z).length()
		if d > 0.30:
			if _move_indoor_toward(_steer_indoor_waypoint(cur_p, INDOOR_TV_RUG_POS), TROT_SPEED * 0.9, dt):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			position.y = lerpf(position.y, INDOOR_TV_RUG_POS.y, clampf(dt * 8.0, 0.0, 1.0))
			rotation.y = lerp_angle(rotation.y, INDOOR_TV_RUG_YAW, clampf(dt * TURN_RATE, 0.0, 1.0))
			_cur_anim = "curl_rug"
		return

	if slot == 2:
		# Night: sleep curled on pet cushion!
		var d := Vector2(INDOOR_CUSHION_POS.x - cur_p.x, INDOOR_CUSHION_POS.z - cur_p.z).length()
		if d > 0.30:
			if _move_indoor_toward(_steer_indoor_waypoint(cur_p, INDOOR_CUSHION_POS), TROT_SPEED * 0.85, dt):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			position.y = lerpf(position.y, INDOOR_CUSHION_POS.y, clampf(dt * 8.0, 0.0, 1.0))
			rotation.y = lerp_angle(rotation.y, INDOOR_CUSHION_YAW, clampf(dt * TURN_RATE, 0.0, 1.0))
			_cur_anim = "sleep"
		return

	# Slot 3 (daytime): warmly greet commander in living room/hallway, then family members, or stroll gently
	var player := _get_player()
	var parent_n3 := get_parent() as Node3D
	var greet_spd_mul: float = _get_greet_speed_mul()
	if player != null and parent_n3 != null and player.visible:
		var p_local := parent_n3.to_local(player.global_position)
		if p_local.x >= -5.6 and p_local.x <= 5.2 and p_local.z >= -2.2 and p_local.z <= 7.2:
			var dx := p_local.x - cur_p.x
			var dz := p_local.z - cur_p.z
			var dist := sqrt(dx * dx + dz * dz)
			var cmd_detect_r: float = 7.4 if _shared_following else 5.5
			if dist < cmd_detect_r:
				_fam_greet_target = null
				_fam_greet_hold_timer = 0.0
				if _greet_cooldown <= 0.0:
					_greet_cooldown = GREET_COOLDOWN_SEC * (0.75 if _shared_following else 1.0)
					if AudioManager != null and AudioManager.has_method("play_dog_bark"):
						AudioManager.call("play_dog_bark", global_position)
				if dist > 1.55:
					if _move_indoor_toward(_steer_indoor_waypoint(cur_p, p_local), TROT_SPEED * greet_spd_mul, dt):
						_cur_anim = "trot"
				else:
					_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
					rotation.y = lerp_angle(rotation.y, atan2(-dx, -dz), clampf(dt * TURN_RATE, 0.0, 1.0))
					_cur_anim = "sit_wait"
				return

	# V13.0.0 Greet Commander family members (Phuong Anh, Quoc Minh, Minh Anh) in living room (< 6m, CD 24s)
	if parent_n3 != null:
		if _fam_greet_target != null:
			if _eval_family_indoor_dist_sq(_fam_greet_target, cur_p, parent_n3) < 1e17 and _fam_greet_hold_timer > 0.0:
				var f_loc: Vector3 = parent_n3.to_local(_fam_greet_target.global_position)
				var fdx: float = f_loc.x - cur_p.x
				var fdz: float = f_loc.z - cur_p.z
				var fdist: float = sqrt(fdx * fdx + fdz * fdz)
				if fdist > 1.45:
					if _move_indoor_toward(_steer_indoor_waypoint(cur_p, f_loc), TROT_SPEED * greet_spd_mul, dt):
						_cur_anim = "trot"
						_fam_greet_hold_timer = maxf(0.0, _fam_greet_hold_timer - dt * 0.35)
					else:
						_fam_greet_hold_timer = maxf(0.0, _fam_greet_hold_timer - dt * 1.5)
				else:
					_fam_greet_hold_timer = maxf(0.0, _fam_greet_hold_timer - dt)
					_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
					rotation.y = lerp_angle(rotation.y, atan2(-fdx, -fdz), clampf(dt * TURN_RATE, 0.0, 1.0))
					_cur_anim = "family_greet_sit"
				return
			else:
				_fam_greet_target = null
				_fam_greet_hold_timer = 0.0
		elif _fam_greet_cooldown <= 0.0:
			var fam_cand: Node3D = _find_nearest_family_indoor(cur_p, parent_n3)
			if fam_cand != null:
				_fam_greet_target = fam_cand
				_fam_greet_hold_timer = FAM_GREET_HOLD_SEC
				_fam_greet_cooldown = FAM_GREET_COOLDOWN_SEC
				var f_loc_i: Vector3 = parent_n3.to_local(fam_cand.global_position)
				if _move_indoor_toward(_steer_indoor_waypoint(cur_p, f_loc_i), TROT_SPEED * greet_spd_mul, dt):
					_cur_anim = "trot"
				return

	# Gentle indoor patrol between living room, hallway & cushion
	if _patrol_points.is_empty():
		_build_patrol_waypoints()
	if _patrol_wait_timer > 0.0:
		_patrol_wait_timer -= dt
		_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 7.0)
		_cur_anim = "sit_wait" if (_patrol_idx % 2 == 0) else "idle"
		return
	var wp: Vector3 = _patrol_points[_patrol_idx % _patrol_points.size()]
	var d_wp := Vector2(wp.x - cur_p.x, wp.z - cur_p.z).length()
	if d_wp < 0.35:
		_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()
		_patrol_wait_timer = 4.5 + float(_patrol_idx % 3) * 1.8
		_cur_anim = "sit_wait"
	else:
		if _move_indoor_toward(_steer_indoor_waypoint(cur_p, wp), TROT_SPEED * 0.78, dt):
			_cur_anim = "trot"


func _move_indoor_toward(target_local: Vector3, max_spd: float, dt: float) -> bool:
	var dx := target_local.x - position.x
	var dz := target_local.z - position.z
	var dist := sqrt(dx * dx + dz * dz)
	if dist < 0.04:
		_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
		return false
	var local_dir := Vector3(dx / dist, 0.0, dz / dist)
	var parent_n3 := get_parent() as Node3D
	var world_dir := local_dir
	if parent_n3 != null:
		world_dir = parent_n3.global_basis * local_dir
		world_dir.y = 0.0
		if world_dir.length_squared() > 0.0001:
			world_dir = world_dir.normalized()
		else:
			world_dir = local_dir
	var steer_world := _avoid_obstacles_xz(global_position, world_dir, 0.72)
	if steer_world.length_squared() < 0.001:
		_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
		_cur_anim = "sit_wait"
		return false
	var steer_local := steer_world
	if parent_n3 != null:
		steer_local = parent_n3.global_basis.inverse() * steer_world
		steer_local.y = 0.0
		if steer_local.length_squared() > 0.0001:
			steer_local = steer_local.normalized()
		else:
			steer_local = local_dir
	var step := minf(max_spd * dt, dist)
	var next_x := clampf(position.x + steer_local.x * step, _bounds_min.x, _bounds_max.x)
	var next_z := clampf(position.z + steer_local.z * step, _bounds_min.z, _bounds_max.z)
	position.x = next_x
	position.z = next_z
	position.y = lerpf(position.y, target_local.y, clampf(dt * 8.0, 0.0, 1.0))
	_move_speed_smooth = lerpf(_move_speed_smooth, max_spd, clampf(dt * 8.0, 0.0, 1.0))
	rotation.y = lerp_angle(rotation.y, atan2(-steer_local.x, -steer_local.z), clampf(dt * TURN_RATE, 0.0, 1.0))
	return true


func _update_outdoor_ai(dt: float) -> void:
	var gpos := global_position
	var hour := _get_hour()
	var player := _get_player()
	var player_on_foot := (
		player != null
		and is_instance_valid(player)
		and player.visible
		and (InteriorManager == null or not InteriorManager.is_inside_interior)
	)
	if player_on_foot and player.has_method("is_swimming") and bool(player.call("is_swimming")):
		player_on_foot = false

	# 1. Feed reaction priority
	if _feed_timer > 0.0:
		var d_home := Vector2(_home_anchor.x - gpos.x, _home_anchor.z - gpos.z).length()
		if d_home > 0.55:
			if _move_outdoor_toward(_home_anchor, TROT_SPEED * 1.2, dt, true):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			# Face NE toward outdoor food/water bowls beside rotated doghouse entrance
			var bowl_world := _home_anchor + Vector3(0.68, 0.0, -0.74)
			global_rotation.y = lerp_angle(global_rotation.y, atan2(-(bowl_world.x - gpos.x), -(bowl_world.z - gpos.z)), clampf(dt * TURN_RATE, 0.0, 1.0))
			_cur_anim = "feed_happy"
		return

	# 1b. V15.0.0 Story Arc #4 (arc_anniv_vang Ch 2-3): sit obediently at Military Pier entrance (150.0, 2.85, 36.0)
	if _story_lost_at_pier:
		var d_pier: float = Vector2(STORY_PIER_WAIT_POS.x - gpos.x, STORY_PIER_WAIT_POS.z - gpos.z).length()
		if d_pier > 1.35:
			if _move_outdoor_toward(STORY_PIER_WAIT_POS, TROT_SPEED * 0.95, dt, false):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			if player_on_foot:
				var pdx_s: float = player.global_position.x - gpos.x
				var pdz_s: float = player.global_position.z - gpos.z
				var pd2_s: float = pdx_s * pdx_s + pdz_s * pdz_s
				if pd2_s <= 11.0 * 11.0:
					global_rotation.y = lerp_angle(global_rotation.y, atan2(-pdx_s, -pdz_s), clampf(dt * TURN_RATE, 0.0, 1.0))
					_cur_anim = "family_greet_sit" if pd2_s <= 6.5 * 6.5 else "sit_wait"
					if not _story_pier_greeted and pd2_s <= 8.5 * 8.5:
						_story_pier_greeted = true
						_shared_happy_boost_t = maxf(_shared_happy_boost_t, 12.0)
						if AudioManager != null and AudioManager.has_method("play_dog_bark"):
							AudioManager.call("play_dog_bark", global_position)
					return
			global_rotation.y = lerp_angle(global_rotation.y, STORY_PIER_WAIT_YAW, clampf(dt * TURN_RATE * 0.7, 0.0, 1.0))
			_cur_anim = "sit_wait"
		return

	# 1c. V15.0.0 Weekend "Ca Nha Cung Di Dao Dao": trot 2.5..4.0 m ahead-beside family & circle playfully near Minh Anh!
	if _family_outing_follow:
		var leader_n: Node3D = _family_outing_leader if (_family_outing_leader != null and is_instance_valid(_family_outing_leader)) else player
		var leader_on_foot: bool = (
			leader_n != null
			and is_instance_valid(leader_n)
			and leader_n.visible
			and (InteriorManager == null or not InteriorManager.is_inside_interior)
		)
		if leader_on_foot and leader_n.has_method("is_swimming") and bool(leader_n.call("is_swimming")):
			leader_on_foot = false
		if not leader_on_foot:
			# Cleanly disengage when Commander boards a vehicle, swims, or enters an interior
			_family_outing_follow = false
			_family_outing_leader = null
			_family_outing_circle_timer = 0.0
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			_patrol_wait_timer = 1.0
			_has_ground_y = false
			_ground_sample_accum = 0.0
			_cur_anim = "sit_wait"
			return

		_shared_happy_boost_t = maxf(_shared_happy_boost_t, 2.5)
		var lpos: Vector3 = leader_n.global_position
		var lfwd: Vector3 = -leader_n.global_transform.basis.z
		lfwd.y = 0.0
		lfwd = lfwd.normalized() if lfwd.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
		var lrgt: Vector3 = leader_n.global_transform.basis.x
		lrgt.y = 0.0
		lrgt = lrgt.normalized() if lrgt.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)

		# Periodically circle joyfully near Minh Anh (fam_daughter) when she is outdoors nearby!
		var has_minh_anh: bool = (
			_fam_daughter_ref != null
			and is_instance_valid(_fam_daughter_ref)
			and _fam_daughter_ref.visible
			and _fam_daughter_ref.is_visible_in_tree()
			and _fam_daughter_ref.global_position.distance_squared_to(lpos) <= 12.0 * 12.0
		)
		if _family_outing_circle_timer > 0.0:
			_family_outing_circle_timer = maxf(0.0, _family_outing_circle_timer - dt)
			_family_outing_orbit_phase = fmod(_family_outing_orbit_phase + dt * 1.95, TAU)
			if not has_minh_anh:
				_family_outing_circle_timer = 0.0
		else:
			if _family_outing_circle_cd > 0.0:
				_family_outing_circle_cd = maxf(0.0, _family_outing_circle_cd - dt)
			elif has_minh_anh and gpos.distance_squared_to(lpos) <= 9.0 * 9.0:
				_family_outing_circle_timer = 4.2
				_family_outing_circle_cd = 16.0
				_family_outing_orbit_phase = 0.0

		var desired_pos: Vector3 = lpos + lfwd * FAMILY_OUTING_AHEAD_M + lrgt * FAMILY_OUTING_SIDE_M
		var look_target: Vector3 = lpos
		if _family_outing_circle_timer > 0.0 and has_minh_anh:
			var ma_pos: Vector3 = _fam_daughter_ref.global_position
			desired_pos = Vector3(
				ma_pos.x + cos(_family_outing_orbit_phase) * FAMILY_OUTING_MINH_ANH_CIRCLE_R,
				ma_pos.y,
				ma_pos.z + sin(_family_outing_orbit_phase) * FAMILY_OUTING_MINH_ANH_CIRCLE_R
			)
			look_target = ma_pos

		var ldx: float = lpos.x - gpos.x
		var ldz: float = lpos.z - gpos.z
		var dist_leader: float = sqrt(ldx * ldx + ldz * ldz)
		if dist_leader > 48.0:
			var rel_isl_o := Vector2(desired_pos.x, desired_pos.z + 240.0)
			var on_truong_sa_o: bool = (rel_isl_o.length_squared() < 380.0 * 380.0)
			if on_truong_sa_o and OceanPhysics != null and OceanPhysics.has_method("is_inside_island_plateau"):
				on_truong_sa_o = bool(OceanPhysics.call("is_inside_island_plateau", desired_pos.x, desired_pos.z, 0.0))
			if on_truong_sa_o and lpos.y >= 1.8:
				var gy_o: float = _sample_ground_y(desired_pos.x, lpos.y, desired_pos.z)
				if gy_o > 1.35:
					global_position = Vector3(desired_pos.x, gy_o, desired_pos.z)
					_cached_ground_y = gy_o
					_has_ground_y = true
					_cur_anim = "family_greet_sit"
					return
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			_cur_anim = "sit_wait"
			return

		var tdx: float = desired_pos.x - gpos.x
		var tdz: float = desired_pos.z - gpos.z
		var dist_target: float = sqrt(tdx * tdx + tdz * tdz)
		var stop_r: float = 0.65 if _family_outing_circle_timer > 0.0 else 1.25
		if dist_target > stop_r:
			var spd_o: float = (RUN_SPEED * 0.96 if dist_target > 5.8 else TROT_SPEED * 1.24) * lerpf(0.98, 1.12, _cached_bond_ratio)
			if _move_outdoor_toward(desired_pos, spd_o, dt, false):
				_cur_anim = "run" if dist_target > 5.8 else "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			var kdx: float = look_target.x - gpos.x
			var kdz: float = look_target.z - gpos.z
			if kdx * kdx + kdz * kdz > 0.04:
				global_rotation.y = lerp_angle(global_rotation.y, atan2(-kdx, -kdz), clampf(dt * TURN_RATE, 0.0, 1.0))
			_cur_anim = "family_greet_sit"
		return

	# 2. Optional follow commander mode (outdoors around compound / island neighborhood!)
	var greet_spd_mul: float = _get_greet_speed_mul()
	if following_commander:
		if not player_on_foot:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			_cur_anim = "sit_wait"
			return
		var ppos := player.global_position
		var dx := ppos.x - gpos.x
		var dz := ppos.z - gpos.z
		var dist := sqrt(dx * dx + dz * dz)
		if _npc_pet_timer > 0.0:
			if dist > 4.0:
				_npc_pet_timer = 0.0
			else:
				_apply_outdoor_npc_pet_reaction(gpos, dt)
				return
		if dist > 48.0:
			# Safety teleport gently behind commander ONLY within Truong Sa island plateau (r < 380m)!
			var behind := ppos + player.global_transform.basis.z * 2.2
			var rel_isl := Vector2(behind.x, behind.z + 240.0)
			var on_truong_sa := (rel_isl.length_squared() < 380.0 * 380.0)
			if on_truong_sa and OceanPhysics != null and OceanPhysics.has_method("is_inside_island_plateau"):
				on_truong_sa = bool(OceanPhysics.call("is_inside_island_plateau", behind.x, behind.z, 0.0))
			if on_truong_sa and behind.y >= 1.8:
				var g_y := _sample_ground_y(behind.x, behind.y, behind.z)
				if g_y > 1.35:
					global_position = Vector3(behind.x, g_y, behind.z)
					_cached_ground_y = g_y
					_has_ground_y = true
					_cur_anim = "idle"
					return
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			_cur_anim = "sit_wait"
			return
		if dist > 2.15:
			var spd := (RUN_SPEED if dist > 5.5 else TROT_SPEED * 1.18) * lerpf(0.98, 1.12, _cached_bond_ratio)
			if _move_outdoor_toward(ppos, spd, dt, false):
				_cur_anim = "run" if dist > 5.5 else "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			global_rotation.y = lerp_angle(global_rotation.y, atan2(-dx, -dz), clampf(dt * TURN_RATE, 0.0, 1.0))
			_cur_anim = "sit_wait"
		return

	# 2b. V13.0.0 NPC stopped to wave/pet Vang -> look warmly at NPC & wag tail briskly (2.5s)
	if _npc_pet_timer > 0.0:
		_apply_outdoor_npc_pet_reaction(gpos, dt)
		return

	# 3. Heavy rain / storm shelter reflex: seek cover beside doghouse / covered porch eaves instead of roaming in rain!
	if _cached_is_raining:
		_fam_greet_target = null
		_fam_greet_hold_timer = 0.0
		if player_on_foot:
			var ppos_r: Vector3 = player.global_position
			var dx_r: float = ppos_r.x - gpos.x
			var dz_r: float = ppos_r.z - gpos.z
			if dx_r * dx_r + dz_r * dz_r < 3.2 * 3.2:
				_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
				global_rotation.y = lerp_angle(global_rotation.y, atan2(-dx_r, -dz_r), clampf(dt * TURN_RATE, 0.0, 1.0))
				_cur_anim = "sit_wait"
				return
		var d_sh: float = Vector2(_home_anchor.x - gpos.x, _home_anchor.z - gpos.z).length()
		if d_sh > 0.65:
			if _move_outdoor_toward(_home_anchor, TROT_SPEED * 1.25, dt, true):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			global_rotation.y = lerp_angle(global_rotation.y, PI - 0.35, clampf(dt * TURN_RATE * 0.7, 0.0, 1.0))
			_cur_anim = "rain_shelter"
		return

	# 4. Nighttime rest near doghouse (22:00 - 05:30) unless player approaches closely
	var is_night := (hour >= 22.0 or hour < 5.5)
	if player_on_foot:
		var ppos := player.global_position
		var in_yard := (
			ppos.x >= _bounds_min.x - 1.5 and ppos.x <= _bounds_max.x + 1.5
			and ppos.z >= _bounds_min.z - 1.5 and ppos.z <= _bounds_max.z + 1.5
		)
		var dx := ppos.x - gpos.x
		var dz := ppos.z - gpos.z
		var dist := sqrt(dx * dx + dz * dz)
		if in_yard and dist < 11.5:
			_fam_greet_target = null
			_fam_greet_hold_timer = 0.0
			if _greet_cooldown <= 0.0:
				_greet_cooldown = GREET_COOLDOWN_SEC
				if AudioManager != null and AudioManager.has_method("play_dog_bark"):
					AudioManager.call("play_dog_bark", global_position)
			if dist > 1.75:
				var clamped_p := Vector3(
					clampf(ppos.x, _bounds_min.x, _bounds_max.x),
					gpos.y,
					clampf(ppos.z, _bounds_min.z, _bounds_max.z)
				)
				if _move_outdoor_toward(clamped_p, TROT_SPEED * 1.25 * greet_spd_mul, dt, true):
					_cur_anim = "trot"
			else:
				_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
				global_rotation.y = lerp_angle(global_rotation.y, atan2(-dx, -dz), clampf(dt * TURN_RATE, 0.0, 1.0))
				_cur_anim = "sit_wait"
			return

	if is_night:
		_fam_greet_target = null
		_fam_greet_hold_timer = 0.0
		var d_rest := Vector2(_home_anchor.x - gpos.x, _home_anchor.z - gpos.z).length()
		if d_rest > 0.65:
			if _move_outdoor_toward(_home_anchor, TROT_SPEED * 0.85, dt, true):
				_cur_anim = "trot"
		else:
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			_cur_anim = "sleep"
		return

	# 5. V13.0.0 Greet Commander family members (Phuong Anh, Quoc Minh, Minh Anh) in yard (< 12m, CD 24s)
	if _fam_greet_target != null:
		if _eval_family_outdoor_dist_sq(_fam_greet_target, gpos) < 1e17 and _fam_greet_hold_timer > 0.0:
			var fpos: Vector3 = _fam_greet_target.global_position
			var fdx: float = fpos.x - gpos.x
			var fdz: float = fpos.z - gpos.z
			var fdist: float = sqrt(fdx * fdx + fdz * fdz)
			if fdist > 1.65:
				var clamped_f: Vector3 = Vector3(
					clampf(fpos.x, _bounds_min.x, _bounds_max.x),
					gpos.y,
					clampf(fpos.z, _bounds_min.z, _bounds_max.z)
				)
				if _move_outdoor_toward(clamped_f, TROT_SPEED * 1.15 * greet_spd_mul, dt, true):
					_cur_anim = "trot"
					_fam_greet_hold_timer = maxf(0.0, _fam_greet_hold_timer - dt * 0.35)
				else:
					_fam_greet_hold_timer = maxf(0.0, _fam_greet_hold_timer - dt * 1.5)
			else:
				_fam_greet_hold_timer = maxf(0.0, _fam_greet_hold_timer - dt)
				_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
				global_rotation.y = lerp_angle(global_rotation.y, atan2(-fdx, -fdz), clampf(dt * TURN_RATE, 0.0, 1.0))
				_cur_anim = "family_greet_sit"
			return
		else:
			_fam_greet_target = null
			_fam_greet_hold_timer = 0.0
	elif _fam_greet_cooldown <= 0.0:
		var fam_out: Node3D = _find_nearest_family_outdoor(gpos)
		if fam_out != null:
			_fam_greet_target = fam_out
			_fam_greet_hold_timer = FAM_GREET_HOLD_SEC
			_fam_greet_cooldown = FAM_GREET_COOLDOWN_SEC
			if player_on_foot and player.global_position.distance_squared_to(gpos) < 26.0 * 26.0:
				if AudioManager != null and AudioManager.has_method("play_dog_bark"):
					AudioManager.call("play_dog_bark", global_position)
			var fpos_i: Vector3 = fam_out.global_position
			var clamped_fi: Vector3 = Vector3(
				clampf(fpos_i.x, _bounds_min.x, _bounds_max.x),
				gpos.y,
				clampf(fpos_i.z, _bounds_min.z, _bounds_max.z)
			)
			if _move_outdoor_toward(clamped_fi, TROT_SPEED * 1.15 * greet_spd_mul, dt, true):
				_cur_anim = "trot"
			return

	# 6. Daytime sunny lawn patrol within compound bounds
	if _patrol_points.is_empty():
		_build_patrol_waypoints()
	if _patrol_wait_timer > 0.0:
		_patrol_wait_timer -= dt
		_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 7.0)
		_cur_anim = "sit_wait" if (_patrol_idx % 3 == 0) else "idle"
		return

	var wp: Vector3 = _patrol_points[_patrol_idx % _patrol_points.size()]
	var d_wp := Vector2(wp.x - gpos.x, wp.z - gpos.z).length()
	if d_wp < 0.65:
		_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()
		_patrol_wait_timer = 3.2 + float(_patrol_idx % 4) * 1.5
		_cur_anim = "idle"
	else:
		if _move_outdoor_toward(wp, TROT_SPEED, dt, true):
			_cur_anim = "trot"


func _move_outdoor_toward(target_world: Vector3, max_spd: float, dt: float, clamp_to_bounds: bool) -> bool:
	var gpos := global_position
	var dx := target_world.x - gpos.x
	var dz := target_world.z - gpos.z
	var dist := sqrt(dx * dx + dz * dz)
	if dist < 0.05:
		_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
		return false
	var dir := Vector3(dx / dist, 0.0, dz / dist)
	var steer := _avoid_obstacles_xz(gpos, dir, 0.92)
	if steer.length_squared() < 0.001:
		_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
		_cur_anim = "sit_wait"
		return false
	var step := minf(max_spd * dt, dist)
	var next_x := gpos.x + steer.x * step
	var next_z := gpos.z + steer.z * step
	# Only clamp to yard bounds if the dog is already inside the yard (so toggling follow OFF far away walks smoothly home instead of 1-frame teleporting!)
	var cur_inside_yard := (
		gpos.x >= _bounds_min.x and gpos.x <= _bounds_max.x
		and gpos.z >= _bounds_min.z and gpos.z <= _bounds_max.z
	)
	if clamp_to_bounds and cur_inside_yard:
		next_x = clampf(next_x, _bounds_min.x, _bounds_max.x)
		next_z = clampf(next_z, _bounds_min.z, _bounds_max.z)

	# Keep dog strictly on dry land / deck via throttled ground raycast
	_ground_sample_accum += dt
	var target_y := _cached_ground_y if _has_ground_y else _home_anchor.y
	if not _has_ground_y or _ground_sample_accum >= 0.14:
		_ground_sample_accum = 0.0
		var sampled_y := _sample_ground_y(next_x, gpos.y, next_z)
		if sampled_y > 1.35:
			_cached_ground_y = sampled_y
			_has_ground_y = true
			target_y = sampled_y
		else:
			# Ground ray missed or dropped below seawall -> halt horizontal move cleanly!
			_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.0)
			_cur_anim = "sit_wait"
			return false

	global_position = Vector3(next_x, lerpf(gpos.y, target_y, clampf(dt * 12.0, 0.0, 1.0)), next_z)
	_move_speed_smooth = lerpf(_move_speed_smooth, max_spd, clampf(dt * 8.0, 0.0, 1.0))
	global_rotation.y = lerp_angle(global_rotation.y, atan2(-steer.x, -steer.z), clampf(dt * TURN_RATE, 0.0, 1.0))
	return true


func _sample_ground_y(wx: float, cur_y: float, wz: float) -> float:
	if _ray_query == null:
		return cur_y
	var world := get_world_3d()
	if world == null:
		return cur_y
	var space := world.direct_space_state
	if space == null:
		return cur_y
	_ray_query.from = Vector3(wx, cur_y + 1.15, wz)
	_ray_query.to = Vector3(wx, cur_y - 1.35, wz)
	var hit := space.intersect_ray(_ray_query)
	if hit.is_empty():
		return -999.0
	return (hit["position"] as Vector3).y


func _avoid_obstacles_xz(origin_w: Vector3, desired_dir: Vector3, probe_len: float) -> Vector3:
	if _ray_query == null:
		return desired_dir
	var world := get_world_3d()
	if world == null:
		return desired_dir
	var space := world.direct_space_state
	if space == null:
		return desired_dir

	var start := Vector3(origin_w.x, origin_w.y + 0.30, origin_w.z)
	_ray_query.from = start
	_ray_query.to = start + desired_dir * probe_len
	if space.intersect_ray(_ray_query).is_empty():
		return desired_dir

	# Try left (+40 deg) and right (-40 deg) whisker probes to glide cleanly around obstacles
	var left_dir := desired_dir.rotated(Vector3.UP, 0.72)
	_ray_query.from = start
	_ray_query.to = start + left_dir * probe_len
	var hit_l := space.intersect_ray(_ray_query)
	if hit_l.is_empty():
		return left_dir

	var right_dir := desired_dir.rotated(Vector3.UP, -0.72)
	_ray_query.from = start
	_ray_query.to = start + right_dir * probe_len
	var hit_r := space.intersect_ray(_ray_query)
	if hit_r.is_empty():
		return right_dir

	# Both front whiskers blocked -> probe +perp and -perp; stop cleanly if both are blocked
	var perp_pos := desired_dir.rotated(Vector3.UP, 1.48)
	_ray_query.from = start
	_ray_query.to = start + perp_pos * probe_len
	if space.intersect_ray(_ray_query).is_empty():
		return perp_pos

	var perp_neg := desired_dir.rotated(Vector3.UP, -1.48)
	_ray_query.from = start
	_ray_query.to = start + perp_neg * probe_len
	if space.intersect_ray(_ray_query).is_empty():
		return perp_neg

	return Vector3.ZERO


func _apply_outdoor_npc_pet_reaction(gpos: Vector3, dt: float) -> void:
	_move_speed_smooth = lerpf(_move_speed_smooth, 0.0, dt * 8.5)
	var dx_n: float = _npc_pet_pos.x - gpos.x
	var dz_n: float = _npc_pet_pos.z - gpos.z
	if dx_n * dx_n + dz_n * dz_n > 0.01:
		var want_yaw: float = atan2(-dx_n, -dz_n)
		global_rotation.y = lerp_angle(global_rotation.y, want_yaw, clampf(dt * TURN_RATE * 1.25, 0.0, 1.0))
		_npc_pet_head_yaw = clampf(angle_difference(global_rotation.y, want_yaw), -0.58, 0.58)
	else:
		_npc_pet_head_yaw = 0.0
	_cur_anim = "npc_pet_happy"


func _apply_dog_pose(anim_name: String, t: float, blend: float) -> void:
	if _skel == null:
		return
	var breath := sin(t * 2.2)
	var happy_boost: float = 1.0 if _shared_happy_boost_t > 0.0 else 0.0
	var wag_freq_mul: float = lerpf(0.86, 1.24, _cached_bond_ratio) + happy_boost * 0.24
	var wag_amp_mul: float = lerpf(0.84, 1.18, _cached_bond_ratio) + happy_boost * 0.16
	var body_off := Vector3.ZERO
	var body_e := Vector3.ZERO
	var head_e := Vector3.ZERO
	var tail_e := Vector3.ZERO
	var fl_e := Vector3.ZERO
	var fr_e := Vector3.ZERO
	var bl_e := Vector3.ZERO
	var br_e := Vector3.ZERO

	match anim_name:
		"trot", "walk", "run":
			var is_run := (anim_name == "run")
			var g := sin(_gait_phase)
			var c := cos(_gait_phase)
			var leg_amp := 0.56 if is_run else 0.40
			body_off = Vector3(0.0, absf(g) * (0.030 if is_run else 0.018), 0.0)
			body_e = Vector3(c * (0.07 if is_run else 0.04), 0.0, g * 0.032)
			head_e = Vector3(-0.07 - absf(g) * 0.04, 0.0, -g * 0.035)
			var tw := sin(t * 8.5 * wag_freq_mul)
			tail_e = Vector3(-0.10, tw * 0.28 * wag_amp_mul, tw * 0.18 * wag_amp_mul)
			fl_e = Vector3( g * leg_amp, 0.0, 0.0)
			br_e = Vector3( g * leg_amp * 0.92, 0.0, 0.0)
			fr_e = Vector3(-g * leg_amp, 0.0, 0.0)
			bl_e = Vector3(-g * leg_amp * 0.92, 0.0, 0.0)

		"pet_happy":
			# Exact grounded sit (front/hind paws Y=0.003m, skull top Y=0.555m) + joyful tail wag overdrive!
			var wag := sin(t * 15.0 * wag_freq_mul)
			var nuzzle := sin(t * 6.0)
			body_off = Vector3(0.0, -0.052 + breath * 0.004, 0.014)
			body_e = Vector3(0.34, 0.0, nuzzle * 0.042)
			head_e = Vector3(-0.28 + nuzzle * 0.05, sin(t * 3.2) * 0.14, nuzzle * 0.085)
			tail_e = Vector3(0.06, wag * minf(0.76, 0.68 * wag_amp_mul), wag * minf(0.50, 0.44 * wag_amp_mul))
			fl_e = Vector3(-0.34, 0.0, 0.03)
			fr_e = Vector3(-0.34, 0.0, -0.03)
			bl_e = Vector3(0.52, 0.0, 0.08)
			br_e = Vector3(0.52, 0.0, -0.08)

		"npc_pet_happy":
			# V13.0.0 Friendly reaction when an island NPC waves/pets Vang: turn head to NPC & wag tail fast!
			var wag_np: float = sin(t * 14.5 * wag_freq_mul)
			var nuz_np: float = sin(t * 5.2)
			body_off = Vector3(0.0, -0.052 + breath * 0.004, 0.014)
			body_e = Vector3(0.34, 0.0, nuz_np * 0.034)
			head_e = Vector3(-0.24 + nuz_np * 0.04, _npc_pet_head_yaw + sin(t * 3.4) * 0.10, 0.08 + nuz_np * 0.06)
			tail_e = Vector3(0.06, wag_np * minf(0.74, 0.64 * wag_amp_mul), wag_np * minf(0.48, 0.42 * wag_amp_mul))
			fl_e = Vector3(-0.34, 0.0, 0.03)
			fr_e = Vector3(-0.34, 0.0, -0.03)
			bl_e = Vector3(0.52, 0.0, 0.08)
			br_e = Vector3(0.52, 0.0, -0.08)

		"family_greet_sit":
			# V13.0.0 Warm affectionate greeting sit for Phuong Anh, Quoc Minh, Minh Anh with curious head tilt & lively wag!
			var wag_fg: float = sin(t * 11.5 * wag_freq_mul)
			body_off = Vector3(0.0, -0.052 + breath * 0.004, 0.014)
			body_e = Vector3(0.34, 0.0, sin(t * 2.4) * 0.025)
			head_e = Vector3(-0.26 + breath * 0.02, sin(t * 1.8) * 0.14, 0.18 + sin(t * 2.4) * 0.05)
			tail_e = Vector3(0.05, wag_fg * minf(0.68, 0.54 * wag_amp_mul), wag_fg * minf(0.44, 0.36 * wag_amp_mul))
			fl_e = Vector3(-0.34, 0.0, 0.03)
			fr_e = Vector3(-0.34, 0.0, -0.03)
			bl_e = Vector3(0.52, 0.0, 0.07)
			br_e = Vector3(0.52, 0.0, -0.07)

		"sit_wait", "sit":
			# Attentive Phu Quoc sit (skull top Y=0.555m, paws planted flush on floor, bond-scaled friendly wag)
			var wag_s := sin(t * 6.8 * wag_freq_mul)
			body_off = Vector3(0.0, -0.052 + breath * 0.004, 0.014)
			body_e = Vector3(0.34, 0.0, 0.0)
			head_e = Vector3(-0.30 + breath * 0.02, sin(t * 1.1) * 0.15, sin(t * 0.85) * 0.05)
			tail_e = Vector3(0.04, wag_s * minf(0.58, 0.36 * wag_amp_mul), wag_s * minf(0.38, 0.24 * wag_amp_mul))
			fl_e = Vector3(-0.34, 0.0, 0.03)
			fr_e = Vector3(-0.34, 0.0, -0.03)
			bl_e = Vector3(0.52, 0.0, 0.07)
			br_e = Vector3(0.52, 0.0, -0.07)

		"feed_happy", "bounce":
			# Excited joyful bounce & vigorous tail wag when fed!
			var hop := absf(sin(t * 8.5))
			var wag_f := sin(t * 14.0 * wag_freq_mul)
			body_off = Vector3(0.0, hop * 0.052, 0.0)
			body_e = Vector3(-0.10 + hop * 0.14, 0.0, sin(t * 4.2) * 0.04)
			head_e = Vector3(0.10 - hop * 0.12, sin(t * 4.2) * 0.12, sin(t * 4.2) * 0.06)
			tail_e = Vector3(-0.08, wag_f * minf(0.72, 0.62 * wag_amp_mul), wag_f * minf(0.48, 0.42 * wag_amp_mul))
			fl_e = Vector3(0.18 - hop * 0.38, 0.0, 0.0)
			fr_e = Vector3(0.18 - hop * 0.38, 0.0, 0.0)
			bl_e = Vector3(-0.14 + hop * 0.28, 0.0, 0.0)
			br_e = Vector3(-0.14 + hop * 0.28, 0.0, 0.0)

		"rain_shelter":
			# V13.0.0 Sheltered huddle beside doghouse / covered eaves during rain & storm (tucked low head & paws!)
			var rb: float = sin(t * 1.6)
			body_off = Vector3(0.0, -0.205 + rb * 0.004, 0.0)
			body_e = Vector3(-0.04, 0.0, 0.08)
			head_e = Vector3(-0.22 + rb * 0.015, sin(t * 0.55) * 0.14, 0.08)
			tail_e = Vector3(-0.28, -0.42 + sin(t * 1.8) * 0.08, 0.20)
			fl_e = Vector3(1.12, 0.0, 0.08)
			fr_e = Vector3(1.12, 0.0, -0.06)
			bl_e = Vector3(1.14, 0.0, -0.06)
			br_e = Vector3(1.14, 0.0, 0.06)

		"sleep", "curl_rug":
			# Cozy curled-up rest on living room rug, pet cushion, or beside doghouse
			var sb := sin(t * 1.4)
			var is_rug := (anim_name == "curl_rug")
			body_off = Vector3(0.0, -0.228 + sb * 0.005, 0.0)
			body_e = Vector3(-0.03, 0.0, 0.20 if is_rug else 0.26)
			head_e = Vector3(0.04 if is_rug else -0.22, 0.32 if is_rug else 0.62, -0.14 if is_rug else -0.20)
			tail_e = Vector3(-0.34, (-0.52 + sin(t * 2.4) * 0.12) if is_rug else -0.78, 0.24)
			fl_e = Vector3(1.18, 0.0, 0.12)
			fr_e = Vector3(1.18, 0.0, -0.06)
			bl_e = Vector3(1.16, 0.0, -0.08)
			br_e = Vector3(1.16, 0.0, 0.08)

		_:
			# Alert standing idle with bond-scaled friendly wag & curious head glance (skull top Y = 0.552m!)
			var wag_i := sin(t * 5.2 * wag_freq_mul)
			body_off = Vector3(0.0, breath * 0.005, 0.0)
			body_e = Vector3(breath * 0.012, 0.0, 0.0)
			head_e = Vector3(-0.03 + breath * 0.018, sin(t * 0.9) * 0.18, sin(t * 0.7) * 0.05)
			tail_e = Vector3(0.0, wag_i * minf(0.46, 0.26 * wag_amp_mul), wag_i * minf(0.32, 0.18 * wag_amp_mul))

	# Smoothly apply all 7 bones (zero Dictionary lookups, zero allocations!)
	var target_body_pos := BODY_REST_POS + body_off
	_body_cur_pos = target_body_pos if blend >= 0.99 else _body_cur_pos.lerp(target_body_pos, blend)
	_skel.set_bone_pose_position(DogBone.BODY, _body_cur_pos)

	_apply_dog_bone_rot(DogBone.BODY, body_e, blend)
	_apply_dog_bone_rot(DogBone.HEAD, head_e, blend)
	_apply_dog_bone_rot(DogBone.TAIL, tail_e, blend)
	_apply_dog_bone_rot(DogBone.LEG_FL, fl_e, blend)
	_apply_dog_bone_rot(DogBone.LEG_FR, fr_e, blend)
	_apply_dog_bone_rot(DogBone.LEG_BL, bl_e, blend)
	_apply_dog_bone_rot(DogBone.LEG_BR, br_e, blend)


func _apply_dog_bone_rot(slot: int, euler: Vector3, blend: float) -> void:
	var target_q := Quaternion.from_euler(euler)
	var next_q: Quaternion = target_q if blend >= 0.99 else _bone_cur_rots[slot].slerp(target_q, blend)
	_bone_cur_rots[slot] = next_q
	_skel.set_bone_pose_rotation(slot, next_q)
