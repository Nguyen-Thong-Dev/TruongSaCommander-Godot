extends Node3D
class_name LivingIslandAI

## V12.0.0 GTA 24h Living Island AI Orchestrator (`LivingIslandAI.tscn`):
## - Spawns 144 uniquely named Vietnamese NPCs (88 military + 56 civilians across 14 Vietnamese coastal styles + Phuong Anh!)
## - Vehicle-Synchronized Crew AI (HQ-179, CSB 8002/8005, Kilo 636, 9 aircraft/helis): scramble -> board -> disembark
## - HQMeetingManager Level-2 Conference Summoning & Mainland Delegation Guest House Reception
## - Drives full 24h Living Island schedule + 3-shift 24/7 Radar + 4-hour rotating Guards + 24h Hospital + MainlandPort life
## - Runs real 3v3 Floodlit Volleyball (16:30-19:30) at Relocated West Town Court (-240, 2.52, -203) with parabolic flying ball
## - Coordinates Open-Air Military-Civilian Canteen (-218.5, 2.52, -198.0), Cultural Hall (-219, 2.65, -212.6) & Evening Hub (16:30-21:00)
## - Seamless InteriorManager sync & get_commander_family_live_status() API for CommanderTablet Tab 5!

const NPC_SCENE: PackedScene = preload("res://scenes/characters/IslandNPC.tscn")
const VOLLEYBALL_JERSEY_STYLES: PackedStringArray = ["civ_volleyball_red", "civ_volleyball_blue"]
const SUN_NON_LA_NPC_IDS: PackedStringArray = ["civ_2", "civ_4", "fam_6", "mkt_veggie"]

## Relocated West Town Volleyball Court (-240.0, 2.52, -203.0), X[-252..-228], Z[-211..-195], net along x = -240 (top y = 5.0m)
const VBALL_CENTER := Vector3(-240.0, 2.52, -203.0)
const VBALL_SLOTS: Array[Vector3] = [
	# Team 0 (West side, facing East: yaw = -PI/2)
	VBALL_CENTER + Vector3(-3.2, 0.0, -2.4),
	VBALL_CENTER + Vector3(-5.8, 0.0,  0.0),
	VBALL_CENTER + Vector3(-3.2, 0.0,  2.4),
	# Team 1 (East side, facing West: yaw = +PI/2)
	VBALL_CENTER + Vector3( 3.2, 0.0, -2.4),
	VBALL_CENTER + Vector3( 5.8, 0.0,  0.0),
	VBALL_CENTER + Vector3( 3.2, 0.0,  2.4),
]

## Open-Air Military-Civilian Canteen (-218.5, 2.52, -198.0) overlooking Relocated Volleyball Court (replaces retired town_cafe!)
const CANTEEN_CENTER := Vector3(-218.5, 2.52, -198.0)
const CANTEEN_BAR_POS := Vector3(-214.15, 2.52, -201.35)
const CANTEEN_SEATS: Array[Dictionary] = [
	# Uses decorative chairs + 4 of 6 sittable_anchors so 2 anchors stay open for Commander Quoc Thong!
	{"pos": Vector3(-221.82, 2.52, -200.10), "yaw": PI * 0.50}, # Anchor 1 (T1 East)
	{"pos": Vector3(-222.70, 2.52, -199.28), "yaw": PI * 0.28}, # T1 South extra chair
	{"pos": Vector3(-221.82, 2.52, -195.80), "yaw": PI * 0.50}, # Anchor 3 (T2 East)
	{"pos": Vector3(-222.70, 2.52, -196.62), "yaw": PI * 0.72}, # T2 North extra chair
	{"pos": Vector3(-218.90, 2.52, -196.62), "yaw": PI * 0.68}, # T3 North extra chair
	{"pos": Vector3(-218.90, 2.52, -194.98), "yaw": PI * 0.32}, # T3 South extra chair
	{"pos": Vector3(-215.10, 2.52, -196.62), "yaw": PI * 0.68}, # T4 North extra chair
	{"pos": Vector3(-215.10, 2.52, -194.98), "yaw": PI * 0.32}, # T4 South extra chair
	{"pos": Vector3(-222.70, 2.52, -200.92), "yaw": PI * 0.70}, # Anchor 2 (T1 North)
	{"pos": Vector3(-218.02, 2.52, -195.80), "yaw": PI * 0.50}, # Anchor 5 (T3 East)
]
const VBALL_EAST_PROMENADE_SPOTS: Array[Vector3] = [
	Vector3(-226.8, 2.52, -201.5),
	Vector3(-226.8, 2.52, -200.1),
	Vector3(-226.8, 2.52, -203.8),
	Vector3(-226.8, 2.52, -205.4),
]
const VBALL_NORTH_SPOTS: Array[Vector3] = [
	Vector3(-247.5, 2.52, -208.3),
	Vector3(-245.1, 2.52, -208.3),
	Vector3(-242.7, 2.52, -208.3),
	Vector3(-237.3, 2.52, -208.3),
	Vector3(-234.9, 2.52, -208.3),
	Vector3(-232.5, 2.52, -208.3),
]
const VBALL_SOUTH_EAST_SPOTS: Array[Vector3] = [
	# Strictly East of SW broadcast camera (-251.5, 6.8, -195.5) -> zero occlusion!
	Vector3(-239.0, 2.52, -196.0),
	Vector3(-236.8, 2.52, -196.0),
	Vector3(-234.6, 2.52, -196.0),
	Vector3(-232.4, 2.52, -196.0),
	Vector3(-230.2, 2.52, -196.0),
]

## Plot P-B West Town Vegetable Garden (-187.0, 2.40, -234.0), X[-202..-172], Z[-244..-224]
## 8 paved walkway spots (>= 2.2m apart, strictly on N-S X[-188..-186] and E-W Z[-234.8..-233.2] axes at Y = 2.46m)
const VEG_GARDEN_WORK_SPOTS: Array[Vector3] = [
	Vector3(-187.0, 2.46, -230.0), # 0: civ_1 (South-Central N-S walkway)
	Vector3(-187.0, 2.46, -237.5), # 1: civ_4 (North-Central N-S walkway)
	Vector3(-182.0, 2.46, -234.0), # 2: fam_4 (Inner-East E-W walkway)
	Vector3(-192.0, 2.46, -234.0), # 3: fam_6 (Inner-West E-W walkway)
	Vector3(-196.5, 2.46, -234.0), # 4: mstu_2 15:30-16:30 (Outer-West E-W walkway)
	Vector3(-178.5, 2.46, -234.0), # 5: mstu_4 15:30-16:30 (Outer-East E-W walkway)
	Vector3(-187.0, 2.46, -226.8), # 6: mar_1 civic_outreach (South Gate Lobby N-S walkway)
	Vector3(-187.0, 2.46, -240.5), # 7: mar_2 civic_outreach (North End N-S walkway)
]

## 5 Strategic 24/7 Guard Posts (rotated every 4 hours among Brigade 147 Marines — never empty!)
const GUARD_POSTS: Array[Dictionary] = [
	{"name": "Cột Mốc Chủ Quyền", "pos": Vector3(6.8, 2.52, -138.0), "yaw": 0.0},
	{"name": "Cổng Tây Lữ Đoàn 147", "pos": Vector3(151.05, 2.78, -198.35), "yaw": PI * 0.5},
	{"name": "Trận Địa S-400 Tây Bắc", "pos": Vector3(-194.0, 2.48, -280.0), "yaw": -PI * 0.5},
	{"name": "Trận Địa S-400 Đông Bắc", "pos": Vector3(194.0, 2.48, -278.0), "yaw": PI * 0.5},
	{"name": "Trận Địa Bastion-P Đông Nam", "pos": Vector3(143.0, 2.48, -138.0), "yaw": -0.45},
]

## V6.1.1: Command HQ Gate Sentries OUTSIDE gate on solid ceremonial podiums (top Y=2.58m, 3.30m clear of Kamaz centerline!) + Front Courtyard Patrol Loop (Y = 2.52)
const HQ_GATE_SENTRY_W := Vector3(-5.40, 2.582, -199.30)
const HQ_GATE_SENTRY_E := Vector3( 5.40, 2.582, -199.30)
const HQ_COURTYARD_PATROL_POINTS: Array[Vector3] = [
	Vector3(-17.80, 2.52, -206.40),
	Vector3( 17.80, 2.52, -206.40),
	Vector3( 17.80, 2.52, -204.50),
	Vector3(-17.80, 2.52, -204.50),
]

## V12.0.0 + V14.0.0 Standard NavMesh Boarding/Disembarking Points per assigned_vehicle_id
const VEHICLE_BOARDING_POINTS: Dictionary = {
	"ec225": Vector3(122.0, 2.52, -264.0),
	"vn8618": Vector3(150.0, 2.52, -264.0),
	"su30_8581": Vector3(43.0, 2.52, -365.0),
	"su30_8582": Vector3(77.0, 2.52, -365.0),
	"c295m": Vector3(84.0, 2.52, -284.0),
	"c295_aewc": Vector3(134.0, 2.52, -284.0),
	"casa212": Vector3(18.0, 2.52, -282.0),
	"hq179": Vector3(383.8, 3.15, 2.8),
	"ka27pl": Vector3(383.8, 3.15, 2.8),
	"csb8002": Vector3(223.5, 2.95, 54.0),
	"csb_sar": Vector3(223.5, 2.95, 54.0),
	"csb8005": Vector3(212.5, 2.95, 54.0),
	"ssn189": Vector3(144.2, 2.85, 52.0),
	"ambulance_115": Vector3(-124.0, 2.48, -158.25),
}
const VEHICLE_SYNC_IDS: PackedStringArray = [
	"ec225", "vn8618", "su30_8581", "su30_8582",
	"c295m", "c295_aewc", "casa212",
	"hq179", "ka27pl", "csb8002", "csb_sar", "csb8005", "ssn189",
	"ambulance_115",
]
const VEHICLE_POLL_INTERVAL: float = 0.50 # 2 Hz zero-alloc vehicle deployment sync
const VEHICLE_BOARD_RADIUS_SQ: float = 3.5 * 3.5
const VEHICLE_AUTO_BOARD_TIMEOUT_SEC: float = 18.0
const AMBULANCE_NIGHT_AUTO_BOARD_TIMEOUT_SEC: float = 1.2
const CREW_DISEMBARK_FREE_TIMEOUT_SEC: float = 4.0
const SHIP_WATCH_BOARD_TIMEOUT_SEC: float = 28.0

const VBALL_SHOUTS: PackedStringArray = [
	"Đập bóng đẹp quá đồng chí ơi!",
	"Chặn chắn tốt lắm!",
	"Cứu bóng hay quá! Lên lưới đi!",
	"Bỏ nhỏ hiểm hóc thật! 1 điểm nữa!",
	"Hoan hô! Trận bóng chiều Trường Sa sôi nổi quá!",
]

# V15.0.0 Weekend "Ca Nha Cung Di Dao Dao" cohesive formation offsets (+X right, +Z rear), home yard & landmark chats
const FAMILY_OUTING_WIFE_OFFSET := Vector3(1.35, 0.0, 1.26)     # 1.85 m right-rear
const FAMILY_OUTING_SON_OFFSET := Vector3(-1.45, 0.0, 1.85)     # 2.35 m left-rear
const FAMILY_OUTING_DAUGHTER_OFFSET := Vector3(0.0, 0.0, 2.85)  # 2.85 m center-rear
const FAMILY_OUTING_YARD_WIFE := Vector3(108.6, 2.52, -123.4)
const FAMILY_OUTING_YARD_SON := Vector3(107.2, 2.52, -121.8)
const FAMILY_OUTING_YARD_DAUGHTER := Vector3(109.4, 2.52, -121.2)
const FAMILY_OUTING_BUBBLE_COOLDOWN_SEC: float = 38.0
const FAMILY_OUTING_END_HOUR: float = 17.75  # 17:45 -> return home for dinner prep

const FAMILY_OUTING_LANDMARK_CENTERS: PackedVector2Array = [
	Vector2(0.0, -135.0),     # 0: Flag Square / Sovereignty Monument
	Vector2(86.0, -192.0),    # 1: Bang Vuong Garden
	Vector2(88.0, -118.0),    # 2: East Beach & Promenade
	Vector2(-150.0, -138.0),  # 3: West Beach Promenade
	Vector2(-83.0, -179.0),   # 4: Island Market
	Vector2(-142.0, -230.0),  # 5: School
	Vector2(-219.0, -212.0),  # 6: Cultural Hall & Volleyball Court
]
const FAMILY_OUTING_LANDMARK_RADII_SQ: PackedFloat32Array = [
	32.0 * 32.0,
	24.0 * 24.0,
	26.0 * 26.0,
	28.0 * 28.0,
	24.0 * 24.0,
	24.0 * 24.0,
	28.0 * 28.0,
]

# V15.0.0 Physical Op #4 Storm Fishing Escort (4 Brigade 147 marines on audited SW Fishing Basin Quay facing (-205, 85))
const STORM_ESCORT_MARINE_IDS: PackedStringArray = ["mar_1", "mar_2", "mar_6", "mar_7"]
const STORM_ESCORT_QUAY_SPOTS: PackedVector3Array = [
	Vector3(-208.0, 2.65, -123.5),
	Vector3(-200.0, 2.65, -123.5),
	Vector3(-190.0, 2.65, -123.5),
	Vector3(-180.0, 2.65, -123.5),
]
# V15.0.0 Physical Op #9 VIP Delegation Honor Guards (HQ Gate + Capital Guest House portico flanks)
const VIP_GUEST_HOUSE_GUARD_N := Vector3(-31.8, 2.52, -169.2)
const VIP_GUEST_HOUSE_GUARD_S := Vector3(-31.8, 2.52, -174.8)
const DEFAULT_RUMOR_HUB_NPCS: PackedStringArray = [
	"cmd_cos", "cmd_pol", "cmd_ops", "civ_1", "fish_1", "cafe_owner", "lib_guitar", "med_doc",
]

var npcs: Array[IslandNPC] = []
var _npcs_by_id: Dictionary = {}
var _player_ref: Node3D = null
var _jog_track_3d: PackedVector3Array = PackedVector3Array()
var _last_phase_key: String = ""
var _last_sched_int_key: int = -1
var _last_sched_order: String = ""
var _last_time_hours: float = -1.0
var _schedule_check_accum: float = 0.0
var _combat_alert_active: bool = false
var _garrison_order: String = ""
var _garrison_order_timer: float = 0.0

# 3D Parabolic Flying Volleyball State
var _vball_mesh: MeshInstance3D = null
var _vball_active: bool = false
var _vball_t: float = 0.0
var _vball_duration: float = 1.45
var _vball_from: Vector3 = VBALL_CENTER + Vector3(-3.2, 1.58, 0.0)
var _vball_to: Vector3 = VBALL_CENTER + Vector3(3.2, 1.58, 0.0)
var _vball_to_team: int = 1
var _vball_players: Array[IslandNPC] = []
var _vball_shout_cd: float = 5.0
var _vball_target_slot: int = 3
var _vball_jump_triggered: bool = false
var _parade_slot_counter: int = 0
var _cultural_lib_slot_counter: int = 0
var _assigned_post_counts: Dictionary = {}

# V3.0 Wave 3 + V6.0 Wave 4: Airfield & Command HQ Gate Guards automatic proximity salute tracker (zero allocations!)
var _gate_guards: Array[IslandNPC] = []
var _gate_guard_cd: Array[float] = []
var _gate_guard_scan_accum: float = 0.0
var _hq_patrol_loop_guard3: PackedVector3Array = PackedVector3Array()
var _hq_patrol_loop_guard4: PackedVector3Array = PackedVector3Array()

# V6.4.0 Wave 6: Cached live aviation refs for Air Terminal visitor routing (zero-alloc, cleared in _exit_tree)
var _c295_transport_ref: Node = null
var _atc_ref: Node = null

# V6.7.0 World-Reactive NPC Brain Director & Interior Sleep/Wake Sync
var _brain_director: NPCBrainDirector = null
var _pending_brain_ctx: Dictionary = {}
var _social_memory_ref: Node = null
var _last_hide_for_interior: bool = false

# V8.0.0 Cached Commander Family NPC refs (fam_wife, fam_son, fam_daughter) for zero-scan Tablet Tab 3 API
var _family_npcs: Array[IslandNPC] = []
# OPT-4 Zero-allocation caches & reusable scratch buffers (cleared in _exit_tree)
var _student_npcs: Array[IslandNPC] = []
var _crew_npcs: Array[IslandNPC] = []
var _crew_npc_world_indices: PackedInt32Array = PackedInt32Array()
var _crew_disembark_timers: PackedFloat32Array = PackedFloat32Array()

# V12.0.0 + V14.0.0 Vehicle-Sync & HQMeetingManager Integration State (cleared in _exit_tree -> 0 leaks)
var _vehicle_refs: Dictionary = {}
var _vehicle_deploy_elapsed: Dictionary = {}
var _csb8005_watch_scramble_elapsed: Dictionary = {}
var _vehicle_poll_accum: float = 0.0
var _hq_meeting_mgr: Node = null
var _hq_meeting_connected: bool = false

# V15.0.0 Weekend Family Outing & Physical 3D Ops Coordination State (zero per-frame heap alloc!)
var _family_outing_active: bool = false
var _family_outing_leader: Node3D = null
var _family_outing_tick_accum: float = 0.0
var _family_outing_bubble_cd: float = 0.0
var _family_outing_last_zone: int = -1
var _family_outing_bubble_cursor: int = 0
var _family_outing_prev_leader_pos: Vector3 = Vector3.ZERO
var _family_outing_has_prev_pos: bool = false
var _active_phys_op_id: String = ""
var _phys_op_applied_garrison: bool = false
var _phys_op_debrief_slot_counter: int = 0


func _ready() -> void:
	_build_jog_track_3d()
	_build_volleyball_prop()
	if GameState != null and not GameState.weather_changed.is_connected(_on_weather_changed):
		GameState.weather_changed.connect(_on_weather_changed)
	if InteriorManager != null and not InteriorManager.interior_exited.is_connected(_on_interior_exited):
		InteriorManager.interior_exited.connect(_on_interior_exited)
	call_deferred("_initialize_population")


func _exit_tree() -> void:
	if GameState != null and GameState.weather_changed.is_connected(_on_weather_changed):
		GameState.weather_changed.disconnect(_on_weather_changed)
	if InteriorManager != null and InteriorManager.interior_exited.is_connected(_on_interior_exited):
		InteriorManager.interior_exited.disconnect(_on_interior_exited)
	_disconnect_hq_meeting_manager()
	_gate_guards.clear()
	_gate_guard_cd.clear()
	_vball_players.clear()
	_family_npcs.clear()
	_student_npcs.clear()
	_crew_npcs.clear()
	_crew_npc_world_indices.clear()
	_crew_disembark_timers.clear()
	_assigned_post_counts.clear()
	_npcs_by_id.clear()
	_vehicle_refs.clear()
	_vehicle_deploy_elapsed.clear()
	_csb8005_watch_scramble_elapsed.clear()
	_hq_meeting_mgr = null
	_hq_meeting_connected = false
	_family_outing_active = false
	_family_outing_leader = null
	_family_outing_has_prev_pos = false
	_active_phys_op_id = ""
	_phys_op_applied_garrison = false
	_player_ref = null
	_c295_transport_ref = null
	_atc_ref = null
	_brain_director = null
	_social_memory_ref = null
	_pending_brain_ctx.clear()
	IslandNPC.clear_shared_shapes()


func _sync_sun_non_la_for_npc(npc: IslandNPC, is_sunny_day: bool) -> void:
	if not SUN_NON_LA_NPC_IDS.has(npc.npc_id) or npc._rig.is_empty():
		return
	var wear_non_la := is_sunny_day and npc.goal_mode != "indoor" and npc.goal_mode != "offshore" and not npc._staged_indoors
	var want_hat := "non_la" if wear_non_la else "none"
	if str(npc.appearance_spec.get("hat", "none")) != want_hat:
		npc.appearance_spec["hat"] = want_hat
		HumanoidRigHelper.set_hat_override(npc._rig, want_hat, Color(0.90, 0.82, 0.60))
		npc._enforce_npc_visual_hygiene()


func _on_weather_changed(weather_name: String) -> void:
	var is_rainy := (weather_name == "rain" or weather_name == "storm")
	if is_rainy and _vball_mesh != null:
		_vball_mesh.visible = false
	var hr := GameState.time_of_day if GameState != null else _last_time_hours
	var is_sunny_day := (weather_name == "calm") and (hr >= 6.5 and hr < 17.5)
	for npc in npcs:
		if npc != null and is_instance_valid(npc):
			npc.on_weather_changed(weather_name, false)
			_sync_sun_non_la_for_npc(npc, is_sunny_day)


func _initialize_population() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var players := tree.get_nodes_in_group("player")
	if not players.is_empty():
		_player_ref = players[0] as Node3D

	_spawn_all_56_npcs()
	if IslandCommandManager != null and IslandCommandManager.has_method("register_military_roster"):
		IslandCommandManager.call("register_military_roster", npcs)
	var sm_init: Node = _social_memory_ref
	if sm_init == null or not is_instance_valid(sm_init):
		var sm_ctx_v: Variant = _pending_brain_ctx.get("social_memory", _pending_brain_ctx.get("npc_social_memory", null))
		if sm_ctx_v is Node and is_instance_valid(sm_ctx_v as Node):
			sm_init = sm_ctx_v as Node
	if sm_init == null or not is_instance_valid(sm_init):
		sm_init = tree.get_first_node_in_group("npc_social_memory")
	if sm_init != null and is_instance_valid(sm_init):
		sync_social_memory_profiles(sm_init)
	_brain_director = NPCBrainDirector.new()
	_brain_director.name = "NPCBrainDirector"
	add_child(_brain_director)
	_brain_director.setup(npcs, _player_ref)
	for i in range(npcs.size()):
		npcs[i].set_brain_director(_brain_director)
	if not _pending_brain_ctx.is_empty():
		_brain_director.bind_world_refs(_pending_brain_ctx)
	_last_hide_for_interior = InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active() and not InteriorManager.is_cctv_outdoor_view_active()
	_last_time_hours = GameState.time_of_day
	_ensure_hq_meeting_manager_connected()

	# Wait for the baked NavigationRegion3D map to complete its initial synchronization cleanly
	var w3d := get_world_3d()
	if w3d != null:
		var nav_map := w3d.navigation_map
		for _f in range(6):
			if NavigationServer3D.map_get_iteration_id(nav_map) > 0:
				break
			await tree.physics_frame

	apply_schedule_for_hour(GameState.time_of_day, true)


## V13.0.0 Public Contract (MainWorld -> LivingIslandAI): register all 144 NPCs into NPCSocialMemory
func sync_social_memory_profiles(social_mem: Node) -> void:
	if social_mem == null or not is_instance_valid(social_mem):
		return
	_social_memory_ref = social_mem
	if not social_mem.has_method("register_npc_profile"):
		return
	if npcs.is_empty():
		return
	for i in range(npcs.size()):
		var npc: IslandNPC = npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		social_mem.call(
			"register_npc_profile",
			npc.npc_id,
			npc.faction_group,
			npc.home_building,
			npc.assigned_vehicle_id,
			npc.is_military,
			npc.is_child,
			npc.body_type
		)


func bind_brain_world_refs(ctx: Dictionary) -> void:
	for raw_k: Variant in ctx.keys():
		_pending_brain_ctx[raw_k] = ctx[raw_k]
	var sm_v: Variant = ctx.get("social_memory", ctx.get("npc_social_memory", null))
	if sm_v is Node and is_instance_valid(sm_v as Node):
		sync_social_memory_profiles(sm_v as Node)
	if _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.bind_world_refs(ctx)


func get_brain_director() -> NPCBrainDirector:
	return _brain_director


# ==============================================================================
# V12.0.0 + V14.0.0 VEHICLE-SYNCHRONIZED CREW AI & HQ MEETING / DELEGATION INTEGRATION
# ==============================================================================
## V14.0.0 Fast O(1) NPC lookup by id (backed by _npcs_by_id built once at spawn, 0 alloc!)
func get_npc_by_id(id: String) -> IslandNPC:
	if id.is_empty():
		return null
	var found: Variant = _npcs_by_id.get(id, null)
	if found is IslandNPC and is_instance_valid(found):
		return found as IslandNPC
	return null


## V14.0.0 Public Contract (OPV1800Vessel <-> LivingIslandAI):
## True when a CSB-8005 crew member is on onboard ship watch (either ship deployed/scrambling
## OR moored at Finger Pier 3 West on their active 4h ship-watch shift and not summoned ashore).
func is_npc_assigned_onboard_ship_watch(npc_id: String) -> bool:
	var hr := GameState.time_of_day if GameState != null else 8.0
	return _is_csb8005_onboard_watch_at_hour(npc_id, hr)


func _is_csb8005_onboard_watch_at_hour(npc_id: String, hr: float) -> bool:
	if not npc_id.begins_with("csb8005_"):
		return false
	if is_vehicle_deployed_or_scrambling("csb8005"):
		return true
	if _garrison_order == "flag_parade":
		return false
	var m_mgr := _ensure_hq_meeting_manager_connected()
	if m_mgr != null:
		if m_mgr.has_method("is_npc_summoned_to_meeting") and bool(m_mgr.call("is_npc_summoned_to_meeting", npc_id)):
			return false
		if m_mgr.has_method("is_npc_summoned") and bool(m_mgr.call("is_npc_summoned", npc_id)):
			return false
	var npc_chk := get_npc_by_id(npc_id)
	if npc_chk != null and not npc_chk.assigned_post_id.is_empty() and npc_chk.assigned_post_id != "default":
		return false
	var watch_shift := int(floor(hr / 4.0)) % 2
	if watch_shift == 0:
		# Shift 0 (00-04, 08-12, 16-20): Captain, XO & Medic on onboard ship watch; Pol & RHIB on shore leave!
		return npc_id == "csb8005_cpt" or npc_id == "csb8005_xo" or npc_id == "csb8005_med"
	# Shift 1 (04-08, 12-16, 20-24): Political Officer & RHIB Officer on onboard ship watch; Captain, XO & Medic on shore leave!
	return npc_id == "csb8005_pol" or npc_id == "csb8005_rhib"


func bind_vehicle_refs(refs: Dictionary) -> void:
	for raw_k: Variant in refs.keys():
		var k := str(raw_k).strip_edges()
		if k.is_empty():
			continue
		var v: Variant = refs[raw_k]
		if v != null and v is Node and is_instance_valid(v):
			_vehicle_refs[k] = v

	# Map Ambulance 115 fallback alias "hospital_ambulance" -> "ambulance_115"
	if not _vehicle_refs.has("ambulance_115") or not is_instance_valid(_vehicle_refs["ambulance_115"]):
		var amb_v: Variant = _vehicle_refs.get("hospital_ambulance", null)
		if amb_v != null and amb_v is Node and is_instance_valid(amb_v):
			_vehicle_refs["ambulance_115"] = amb_v

	# Map su30 squadron node -> su30_8581 & su30_8582 jet nodes gracefully
	var sq_v: Variant = _vehicle_refs.get("su30", null)
	if sq_v != null and is_instance_valid(sq_v) and (sq_v as Node).has_method("get_jet_node"):
		var sq_node := sq_v as Node
		if not _vehicle_refs.has("su30_8581") or not is_instance_valid(_vehicle_refs["su30_8581"]):
			var j0: Variant = sq_node.call("get_jet_node", 0)
			if j0 != null and j0 is Node and is_instance_valid(j0):
				_vehicle_refs["su30_8581"] = j0
		if not _vehicle_refs.has("su30_8582") or not is_instance_valid(_vehicle_refs["su30_8582"]):
			var j1: Variant = sq_node.call("get_jet_node", 1)
			if j1 != null and j1 is Node and is_instance_valid(j1):
				_vehicle_refs["su30_8582"] = j1

	# Map embarked helicopters from carrier ships if not explicitly supplied
	var hq_v: Variant = _vehicle_refs.get("hq179", null)
	if hq_v != null and is_instance_valid(hq_v) and (hq_v as Node).has_method("get_ka27_heli"):
		if not _vehicle_refs.has("ka27pl") or not is_instance_valid(_vehicle_refs["ka27pl"]):
			var ka_v: Variant = (hq_v as Node).call("get_ka27_heli")
			if ka_v != null and ka_v is Node and is_instance_valid(ka_v):
				_vehicle_refs["ka27pl"] = ka_v

	var csb_v: Variant = _vehicle_refs.get("csb8002", null)
	if csb_v != null and is_instance_valid(csb_v) and (csb_v as Node).has_method("get_sar_heli"):
		if not _vehicle_refs.has("csb_sar") or not is_instance_valid(_vehicle_refs["csb_sar"]):
			var sh_v: Variant = (csb_v as Node).call("get_sar_heli")
			if sh_v != null and sh_v is Node and is_instance_valid(sh_v):
				_vehicle_refs["csb_sar"] = sh_v


func _resolve_vehicle_node(vid: String) -> Node3D:
	if vid.is_empty():
		return null
	var existing: Variant = _vehicle_refs.get(vid, null)
	if existing != null and is_instance_valid(existing) and existing is Node3D:
		return existing as Node3D

	if vid == "su30_8581" or vid == "su30_8582":
		var sq_v: Variant = _vehicle_refs.get("su30", null)
		if sq_v != null and is_instance_valid(sq_v) and (sq_v as Node).has_method("get_jet_node"):
			var jet_idx := 0 if vid == "su30_8581" else 1
			var j_v: Variant = (sq_v as Node).call("get_jet_node", jet_idx)
			if j_v != null and is_instance_valid(j_v) and j_v is Node3D:
				_vehicle_refs[vid] = j_v
				return j_v as Node3D
	elif vid == "ka27pl":
		var hq_v: Variant = _vehicle_refs.get("hq179", null)
		if hq_v != null and is_instance_valid(hq_v) and (hq_v as Node).has_method("get_ka27_heli"):
			var ka_v: Variant = (hq_v as Node).call("get_ka27_heli")
			if ka_v != null and is_instance_valid(ka_v) and ka_v is Node3D:
				_vehicle_refs["ka27pl"] = ka_v
				return ka_v as Node3D
	elif vid == "csb_sar":
		var csb_v: Variant = _vehicle_refs.get("csb8002", null)
		if csb_v != null and is_instance_valid(csb_v) and (csb_v as Node).has_method("get_sar_heli"):
			var sh_v: Variant = (csb_v as Node).call("get_sar_heli")
			if sh_v != null and is_instance_valid(sh_v) and sh_v is Node3D:
				_vehicle_refs["csb_sar"] = sh_v
				return sh_v as Node3D
	elif vid == "ambulance_115":
		var amb_alias: Variant = _vehicle_refs.get("hospital_ambulance", null)
		if amb_alias != null and is_instance_valid(amb_alias) and amb_alias is Node3D:
			_vehicle_refs["ambulance_115"] = amb_alias
			return amb_alias as Node3D
		var tree_amb := get_tree()
		if tree_amb != null:
			var amb_node := tree_amb.get_first_node_in_group("hospital_ambulance")
			if amb_node != null and is_instance_valid(amb_node) and amb_node is Node3D:
				_vehicle_refs["ambulance_115"] = amb_node
				return amb_node as Node3D
	return null


func is_vehicle_deployed_or_scrambling(vid: String) -> bool:
	var v := _resolve_vehicle_node(vid)
	if v == null:
		return false
	match vid:
		"hq179":
			if v.has_method("is_controlling") and bool(v.call("is_controlling")):
				return true
			if v.has_method("is_berthed_at_home_pier"):
				return not bool(v.call("is_berthed_at_home_pier"))
			return false
		"csb8002":
			if v.has_method("is_busy_with_sar") and bool(v.call("is_busy_with_sar")):
				return true
			if v.has_method("is_player_controlling") and bool(v.call("is_player_controlling")):
				return true
			if bool(v.get("autopilot_mission")):
				return true
			if not bool(v.get("_is_moored_at_berth")):
				return true
			return absf(float(v.get("_speed_mps"))) > 0.6
		"csb8005":
			if v.has_method("is_busy_with_sar") and bool(v.call("is_busy_with_sar")):
				return true
			if v.has_method("is_player_controlling") and bool(v.call("is_player_controlling")):
				return true
			if v.has_method("is_moored") and not bool(v.call("is_moored")):
				return true
			if bool(v.get("autopilot_mission")):
				return true
			if v.has_method("get_speed_mps") and absf(float(v.call("get_speed_mps"))) > 0.6:
				return true
			return false
		"ssn189":
			if v.has_method("is_autopilot_active") and bool(v.call("is_autopilot_active")):
				return true
			if v.has_method("is_player_controlling") and bool(v.call("is_player_controlling")):
				return true
			if v.has_method("is_moored_at_berth") and not bool(v.call("is_moored_at_berth")):
				return true
			return float(v.get("_current_depth")) > 0.8
		"ec225":
			if v.has_method("is_busy_with_sar") and bool(v.call("is_busy_with_sar")):
				return true
			if v.has_method("is_player_controlling") and bool(v.call("is_player_controlling")):
				return true
			if int(v.get("_flight_mode")) != 0:
				return true
			return int(v.get("_phase")) != 0
		"vn8618":
			if v.has_method("get_phase"):
				return str(v.call("get_phase")) != "parked_island"
			return v.has_method("is_airborne") and bool(v.call("is_airborne"))
		"su30_8581", "su30_8582":
			if v.has_method("is_airborne") and bool(v.call("is_airborne")):
				return true
			var su_ph := int(v.get("_phase"))
			# Phase.PARKED_QRA = 0, Phase.REFUEL_REARM = 10
			return su_ph != 0 and su_ph != 10
		"c295m":
			if v.has_method("is_airborne") and bool(v.call("is_airborne")):
				return true
			var m_ph := int(v.get("_phase"))
			# Phase.PARKED_STAND1 = 0, Phase.CARGO_DELIVERED = 9
			return m_ph != 0 and m_ph != 9
		"c295_aewc":
			if v.has_method("is_airborne") and bool(v.call("is_airborne")):
				return true
			# Phase.PARKED_STAND2 = 0
			return int(v.get("_phase")) != 0
		"casa212":
			# Phase.PARKED_APRON = 0
			return int(v.get("_phase")) != 0
		"ka27pl":
			if v.has_method("is_airborne") and bool(v.call("is_airborne")):
				return true
			if v.has_method("get_state"):
				var ks := str(v.call("get_state"))
				if ks != "hangar_stowed" and ks != "deck_spotted_ready":
					return true
			return is_vehicle_deployed_or_scrambling("hq179")
		"csb_sar":
			if v.has_method("is_airborne") and bool(v.call("is_airborne")):
				return true
			if v.has_method("get_state") and str(v.call("get_state")) != "parked":
				return true
			return is_vehicle_deployed_or_scrambling("csb8002")
		"ambulance_115":
			if v.has_method("is_ambulance_active_on_mission"):
				return bool(v.call("is_ambulance_active_on_mission"))
			if v.has_method("is_busy"):
				return bool(v.call("is_busy"))
			return int(v.get("_state")) != 0
		_:
			return false


func _tick_vehicle_crew_sync(step_dt: float) -> void:
	if _crew_npcs.is_empty():
		return

	# Track per-vehicle continuous deployment duration (zero-alloc PackedStringArray loop, 18s auto-board fallback)
	for vi in range(VEHICLE_SYNC_IDS.size()):
		var vid_k := VEHICLE_SYNC_IDS[vi]
		if is_vehicle_deployed_or_scrambling(vid_k):
			_vehicle_deploy_elapsed[vid_k] = float(_vehicle_deploy_elapsed.get(vid_k, 0.0)) + step_dt
		else:
			_vehicle_deploy_elapsed[vid_k] = 0.0

	var hr := GameState.time_of_day if GameState != null else 8.0
	var phase := _get_time_phase(hr)
	var radar_shift := int(floor(hr / 8.0)) % 3
	var guard_shift := int(floor(hr / 4.0)) % 2
	var any_staged_scrambled: bool = false
	var any_sub_sync_needed: bool = false
	var any_clinic_sync_needed: bool = false

	if _crew_disembark_timers.size() != _crew_npcs.size():
		_crew_disembark_timers.resize(_crew_npcs.size())

	for i in range(_crew_npcs.size()):
		var npc := _crew_npcs[i]
		if npc == null or not is_instance_valid(npc):
			continue
		var vid := npc.assigned_vehicle_id
		if vid.is_empty():
			continue
		var deployed := is_vehicle_deployed_or_scrambling(vid)
		var moored_ship_watch := (vid == "csb8005") and (not deployed) and _is_csb8005_onboard_watch_at_hour(npc.npc_id, hr)
		var want_boarded := deployed or moored_ship_watch
		var board_pt: Vector3 = VEHICLE_BOARDING_POINTS.get(vid, Vector3(122.0, 2.52, -264.0)) as Vector3
		var v_node := _resolve_vehicle_node(vid)

		if want_boarded:
			_crew_disembark_timers[i] = 0.0
			if npc.crew_duty_state == IslandNPC.CREW_BOARDED_ON_DUTY:
				npc._boarded_vehicle_ref = v_node
				if moored_ship_watch:
					_csb8005_watch_scramble_elapsed.erase(npc.npc_id)
				continue
			if npc.crew_duty_state != IslandNPC.CREW_SCRAMBLE_TO_VEHICLE:
				var was_staged_indoors: bool = npc._staged_indoors
				if was_staged_indoors:
					any_staged_scrambled = true
				npc.crew_duty_state = IslandNPC.CREW_SCRAMBLE_TO_VEHICLE
				npc.clear_brain_reflex()
				if moored_ship_watch:
					var watch_goal := _outdoor(board_pt, 0.0, "walk", "salute", "clipboard", 0.4, "walk")
					watch_goal["speed"] = 2.6
					npc.set_schedule_goal(watch_goal, false)
					npc.compute_duty_lock()
					_csb8005_watch_scramble_elapsed[npc.npc_id] = 0.0
					npc.show_speech_bubble("Đến ca trực tàu CSB 8005 rồi, lên tàu nhận bàn giao ca ngay!", 4.2)
				else:
					var scr_goal := _outdoor(board_pt, 0.0, "run", "salute", "none", 0.4, "run")
					scr_goal["speed"] = 4.8
					npc.set_schedule_goal(scr_goal, false)
					npc.compute_duty_lock()
					var v_lbl := IslandNPC._get_vehicle_display_name(vid)
					npc.show_speech_bubble("Rõ lệnh! Khẩn trương ra %s nhận nhiệm vụ!" % v_lbl, 4.5)
			else:
				var dx_b := npc.global_position.x - board_pt.x
				var dz_b := npc.global_position.z - board_pt.z
				var d2_b := dx_b * dx_b + dz_b * dz_b
				var timed_out := false
				if moored_ship_watch:
					var w_el := float(_csb8005_watch_scramble_elapsed.get(npc.npc_id, 0.0)) + step_dt
					_csb8005_watch_scramble_elapsed[npc.npc_id] = w_el
					timed_out = w_el > SHIP_WATCH_BOARD_TIMEOUT_SEC
				else:
					var dep_elapsed := float(_vehicle_deploy_elapsed.get(vid, 0.0))
					var auto_timeout := VEHICLE_AUTO_BOARD_TIMEOUT_SEC
					if vid == "ambulance_115":
						var amb_en_route := (v_node != null and int(v_node.get("_state")) == 1)
						if amb_en_route and (npc._staged_indoors or npc._indoor_state != 0 or npc._indoor_departing or hr < 6.25 or hr >= 18.25 or npc.npc_id == "med_nurse_2"):
							auto_timeout = AMBULANCE_NIGHT_AUTO_BOARD_TIMEOUT_SEC
					timed_out = dep_elapsed >= auto_timeout
				if ((not npc._staged_indoors) and d2_b <= VEHICLE_BOARD_RADIUS_SQ) or timed_out:
					npc.enter_boarded_on_duty(v_node)
					if moored_ship_watch:
						_csb8005_watch_scramble_elapsed.erase(npc.npc_id)
					if vid == "ssn189" and InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "submarine_interior":
						any_sub_sync_needed = true
		else:
			if vid == "csb8005":
				_csb8005_watch_scramble_elapsed.erase(npc.npc_id)
			if npc.crew_duty_state == IslandNPC.CREW_BOARDED_ON_DUTY:
				var world_idx: int = _crew_npc_world_indices[i] if i < _crew_npc_world_indices.size() else -1
				if world_idx < 0 or world_idx >= npcs.size() or npcs[world_idx] != npc:
					world_idx = npcs.find(npc)
				var spread_x := (float(i % 3) - 1.0) * 1.15
				var spread_z := (float((i / 3) % 2) - 0.5) * 1.10
				if vid == "ambulance_115":
					spread_z = float(i % 2) * 0.75
				var spawn_pt := board_pt + Vector3(spread_x, 0.0, spread_z)
				npc.exit_boarded_disembark(spawn_pt, 0.0)
				_crew_disembark_timers[i] = 0.0
				var normal_goal := _resolve_goal_for_npc(npc, world_idx, phase, radar_shift, guard_shift, hr)
				npc.set_schedule_goal(normal_goal, false)
				npc.compute_duty_lock()
				if vid == "ssn189" and InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "submarine_interior":
					any_sub_sync_needed = true
				elif vid == "ambulance_115" and InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "medical_clinic":
					any_clinic_sync_needed = true
			elif npc.crew_duty_state == IslandNPC.CREW_SCRAMBLE_TO_VEHICLE:
				var world_idx_a: int = _crew_npc_world_indices[i] if i < _crew_npc_world_indices.size() else -1
				if world_idx_a < 0 or world_idx_a >= npcs.size() or npcs[world_idx_a] != npc:
					world_idx_a = npcs.find(npc)
				npc.crew_duty_state = IslandNPC.CREW_ASHORE_FREE
				_crew_disembark_timers[i] = 0.0
				var abort_goal := _resolve_goal_for_npc(npc, world_idx_a, phase, radar_shift, guard_shift, hr)
				npc.set_schedule_goal(abort_goal, false)
				npc.compute_duty_lock()
				if vid == "ambulance_115" and InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_building_id == "medical_clinic":
					any_clinic_sync_needed = true
			elif npc.crew_duty_state == IslandNPC.CREW_DISEMBARKING:
				_crew_disembark_timers[i] += step_dt
				var dx_d := npc.global_position.x - board_pt.x
				var dz_d := npc.global_position.z - board_pt.z
				if npc._staged_indoors or npc._indoor_state == 2 or (dx_d * dx_d + dz_d * dz_d > 5.0 * 5.0) or _crew_disembark_timers[i] >= CREW_DISEMBARK_FREE_TIMEOUT_SEC:
					npc.crew_duty_state = IslandNPC.CREW_ASHORE_FREE
					_crew_disembark_timers[i] = 0.0

	if (any_staged_scrambled or any_sub_sync_needed or any_clinic_sync_needed) and InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_room != null:
		var scr_slots: Array = []
		if InteriorManager.current_room.has_method("get_activity_slots"):
			scr_slots = InteriorManager.current_room.call("get_activity_slots")
		InteriorManager.sync_npcs_for_building(InteriorManager.current_building_id, scr_slots)


func _ensure_hq_meeting_manager_connected() -> Node:
	if _hq_meeting_mgr != null and is_instance_valid(_hq_meeting_mgr):
		return _hq_meeting_mgr
	var tree := get_tree()
	if tree == null:
		return null
	var found := tree.get_first_node_in_group("hq_meeting_manager")
	if found != null and is_instance_valid(found):
		_hq_meeting_mgr = found
		if not _hq_meeting_connected:
			if _hq_meeting_mgr.has_signal("meeting_state_changed") and not _hq_meeting_mgr.is_connected("meeting_state_changed", _on_hq_meeting_or_delegation_changed):
				_hq_meeting_mgr.connect("meeting_state_changed", _on_hq_meeting_or_delegation_changed)
			if _hq_meeting_mgr.has_signal("delegation_state_changed") and not _hq_meeting_mgr.is_connected("delegation_state_changed", _on_hq_meeting_or_delegation_changed):
				_hq_meeting_mgr.connect("delegation_state_changed", _on_hq_meeting_or_delegation_changed)
			_hq_meeting_connected = true
	return _hq_meeting_mgr


func _disconnect_hq_meeting_manager() -> void:
	if _hq_meeting_mgr != null and is_instance_valid(_hq_meeting_mgr):
		if _hq_meeting_mgr.has_signal("meeting_state_changed") and _hq_meeting_mgr.is_connected("meeting_state_changed", _on_hq_meeting_or_delegation_changed):
			_hq_meeting_mgr.disconnect("meeting_state_changed", _on_hq_meeting_or_delegation_changed)
		if _hq_meeting_mgr.has_signal("delegation_state_changed") and _hq_meeting_mgr.is_connected("delegation_state_changed", _on_hq_meeting_or_delegation_changed):
			_hq_meeting_mgr.disconnect("delegation_state_changed", _on_hq_meeting_or_delegation_changed)
	_hq_meeting_connected = false


func _on_hq_meeting_or_delegation_changed(_state: Dictionary) -> void:
	_last_sched_int_key = -1
	_last_phase_key = ""
	if not npcs.is_empty():
		var hr := GameState.time_of_day if GameState != null else 8.0
		apply_schedule_for_hour(hr, false)


func _is_hq_meeting_active_or_reminding() -> bool:
	var mgr := _ensure_hq_meeting_manager_connected()
	if mgr == null or not mgr.has_method("get_meeting_state"):
		return false
	var st_v: Variant = mgr.call("get_meeting_state")
	if st_v is Dictionary:
		var st := st_v as Dictionary
		return bool(st.get("active", false)) or bool(st.get("reminding", false))
	return false


func _is_delegation_active() -> bool:
	var mgr := _ensure_hq_meeting_manager_connected()
	if mgr == null or not mgr.has_method("get_delegation_state"):
		return false
	var st_v: Variant = mgr.call("get_delegation_state")
	if st_v is Dictionary:
		return bool((st_v as Dictionary).get("active", false))
	return false


func reset_for_session() -> void:
	_combat_alert_active = false
	_garrison_order = ""
	_garrison_order_timer = 0.0
	_family_outing_active = false
	_family_outing_leader = null
	_family_outing_tick_accum = 0.0
	_family_outing_bubble_cd = 0.0
	_family_outing_last_zone = -1
	_family_outing_bubble_cursor = 0
	_family_outing_has_prev_pos = false
	_active_phys_op_id = ""
	_phys_op_applied_garrison = false
	_phys_op_debrief_slot_counter = 0
	_last_phase_key = ""
	_last_sched_int_key = -1
	_last_sched_order = ""
	_schedule_check_accum = 0.0
	_gate_guard_scan_accum = 0.0
	for i in range(_gate_guard_cd.size()):
		_gate_guard_cd[i] = 0.0
	_vball_t = 0.0
	_vball_jump_triggered = false
	_vball_shout_cd = 5.0
	_vehicle_deploy_elapsed.clear()
	_csb8005_watch_scramble_elapsed.clear()
	for ci in range(_crew_disembark_timers.size()):
		_crew_disembark_timers[ci] = 0.0
	_vehicle_poll_accum = 0.0

	var hr := GameState.time_of_day if GameState != null else 6.75
	_last_time_hours = hr
	if not npcs.is_empty():
		for i in range(npcs.size()):
			var npc_rst := npcs[i]
			if npc_rst != null and is_instance_valid(npc_rst):
				if npc_rst._in_family_scene:
					npc_rst.exit_family_scene_pose()
				npc_rst.reset_family_outing_state()
				if npc_rst.is_military:
					npc_rst.reset_personnel_runtime_state()
		if IslandCommandManager != null and IslandCommandManager.has_method("register_military_roster"):
			IslandCommandManager.call("register_military_roster", npcs)
		apply_schedule_for_hour(hr, true)
		var cur_w := GameState.weather if GameState != null else "calm"
		for i in range(npcs.size()):
			var npc := npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.on_weather_changed(cur_w, true)

	if _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.reset_for_session()
	else:
		for i in range(npcs.size()):
			var npc := npcs[i]
			if npc != null and is_instance_valid(npc):
				npc.clear_brain_reflex()
				npc.clear_speech_bubble()
				npc.clear_episodic_memory()
				npc._gaze_override_timer = 0.0
				npc._gaze_override_priority = 0
				npc._reaction_timer = 0.0
				npc._reaction_anim = ""
				npc._pair_timer = 0.0
				npc._encouraged_day = -1


func _refresh_all_npc_context_visibility() -> void:
	for i in range(npcs.size()):
		var npc := npcs[i]
		if npc != null and is_instance_valid(npc):
			npc.refresh_context_visibility()


func _on_interior_exited(_building_id: String) -> void:
	_last_hide_for_interior = InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active() and not InteriorManager.is_cctv_outdoor_view_active()
	_refresh_all_npc_context_visibility()


func set_combat_alert_active(active: bool) -> void:
	if _combat_alert_active == active:
		return
	_combat_alert_active = active
	if active and _garrison_order.is_empty():
		_garrison_order = "combat_alert"
		_garrison_order_timer = 45.0
	elif not active and _garrison_order == "combat_alert":
		_garrison_order = ""
		_garrison_order_timer = 0.0
	if _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.set_garrison_order_state(_garrison_order, _combat_alert_active)
	_last_phase_key = ""
	_last_sched_int_key = -1
	_last_sched_order = ""
	apply_schedule_for_hour(GameState.time_of_day, false)
	if _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.on_combat_alert_changed(active)


## Wave 5 Garrison Order Override (combat_alert | flag_parade | brigade_training | civic_outreach | cultural_sports | "")
func set_garrison_order(order_id: String, duration_sec: float = 60.0) -> void:
	var prev_order := _garrison_order
	_garrison_order = order_id
	_garrison_order_timer = maxf(duration_sec, 0.0) if not order_id.is_empty() else 0.0
	if _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.set_garrison_order_state(_garrison_order, _combat_alert_active)
	_last_phase_key = ""
	_last_sched_int_key = -1
	_last_sched_order = ""
	apply_schedule_for_hour(GameState.time_of_day, false)
	if _brain_director != null and is_instance_valid(_brain_director):
		if order_id == "combat_alert" and prev_order != "combat_alert":
			_brain_director.on_combat_alert_changed(true)
		elif prev_order == "combat_alert" and order_id != "combat_alert" and not _combat_alert_active:
			_brain_director.on_combat_alert_changed(false)


func get_active_garrison_order() -> String:
	return _garrison_order


func is_combat_alert_active() -> bool:
	return _combat_alert_active


func is_volleyball_active() -> bool:
	return _vball_active


# ==============================================================================
# V15.0.0 WEEKEND FAMILY OUTING, PHYSICAL 3D OPS & ISLAND RUMOR INJECTION
# ==============================================================================
func is_family_outing_mode() -> bool:
	return _family_outing_active


func _get_family_outing_offset(npc_id: String) -> Vector3:
	if npc_id == "fam_wife":
		return FAMILY_OUTING_WIFE_OFFSET
	if npc_id == "fam_son":
		return FAMILY_OUTING_SON_OFFSET
	return FAMILY_OUTING_DAUGHTER_OFFSET


func _get_family_outing_yard_spot(npc_id: String) -> Vector3:
	if npc_id == "fam_wife":
		return FAMILY_OUTING_YARD_WIFE
	if npc_id == "fam_son":
		return FAMILY_OUTING_YARD_SON
	return FAMILY_OUTING_YARD_DAUGHTER


func set_family_outing_mode(active: bool, player_node: Node3D = null) -> void:
	if active:
		if InteriorManager != null and InteriorManager.is_inside_interior:
			return
		var leader: Node3D = player_node if (player_node != null and is_instance_valid(player_node)) else _player_ref
		if (leader == null or not is_instance_valid(leader)) and is_inside_tree():
			var p_found := get_tree().get_first_node_in_group("player")
			if p_found is Node3D:
				leader = p_found as Node3D
				_player_ref = leader
		if leader == null or not is_instance_valid(leader) or not leader.visible:
			return
		if leader.has_method("is_swimming") and bool(leader.call("is_swimming")):
			return
		_family_outing_active = true
		_family_outing_leader = leader
		_family_outing_tick_accum = 0.0
		_family_outing_bubble_cd = 8.0
		_family_outing_last_zone = -1
		_family_outing_prev_leader_pos = leader.global_position
		_family_outing_has_prev_pos = true

		var lpos: Vector3 = leader.global_position
		var lfwd: Vector3 = -leader.global_transform.basis.z
		lfwd.y = 0.0
		lfwd = lfwd.normalized() if lfwd.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
		var lrgt: Vector3 = leader.global_transform.basis.x
		lrgt.y = 0.0
		lrgt = lrgt.normalized() if lrgt.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)
		var face_yaw: float = atan2(-lfwd.x, -lfwd.z)

		for i in range(_family_npcs.size()):
			var fnpc: IslandNPC = _family_npcs[i]
			if fnpc == null or not is_instance_valid(fnpc):
				continue
			var was_indoors: bool = fnpc._staged_indoors or fnpc.goal_mode == "indoor" or fnpc._indoor_state == 2
			var off_loc: Vector3 = _get_family_outing_offset(fnpc.npc_id)
			fnpc.set_family_outing_follow(true, off_loc)
			if was_indoors:
				var yard_pt: Vector3 = fnpc.snap_point_to_navmesh(_get_family_outing_yard_spot(fnpc.npc_id))
				fnpc.global_position = yard_pt
				fnpc.velocity = Vector3.ZERO
				fnpc.rotation.y = face_yaw
			var form_target: Vector3 = lpos + lrgt * off_loc.x + (-lfwd) * off_loc.z
			fnpc.set_family_outing_target(form_target, face_yaw, 0.0)

		if _brain_director != null and is_instance_valid(_brain_director) and _brain_director.has_method("set_family_outing_active"):
			_brain_director.call("set_family_outing_active", true)
		if GameState == null or (not GameState.cinematic_playing and not GameState.title_screen_open):
			var wife_n: IslandNPC = get_npc_by_id("fam_wife")
			if wife_n != null and wife_n.is_physically_outdoors():
				wife_n.show_speech_bubble("Cả nhà mình cùng đi dạo quanh Đảo Trường Sa thôi anh Quốc Thông ơi!", 4.8)
		_last_sched_int_key = -1
		return

	# Clean release back to normal Utility AI schedules (returning home to prepare dinner / normal routine)
	var was_active: bool = _family_outing_active
	_family_outing_active = false
	_family_outing_leader = null
	_family_outing_has_prev_pos = false
	_family_outing_last_zone = -1
	if _brain_director != null and is_instance_valid(_brain_director) and _brain_director.has_method("set_family_outing_active"):
		_brain_director.call("set_family_outing_active", false)

	var hr: float = GameState.time_of_day if GameState != null else 16.0
	var lib_door: Vector3 = _get_door_return_pos("library_hall")
	var sch_door: Vector3 = _get_door_return_pos("school")
	var cli_door: Vector3 = _get_door_return_pos("medical_clinic")
	for i in range(_family_npcs.size()):
		var fnpc: IslandNPC = _family_npcs[i]
		if fnpc == null or not is_instance_valid(fnpc):
			continue
		fnpc.set_family_outing_follow(false)
		if was_active:
			var goal: Dictionary = _resolve_commander_family_goal(fnpc.npc_id, hr, lib_door, sch_door, cli_door)
			fnpc.set_schedule_goal(goal, false)
			fnpc.compute_duty_lock()
			if fnpc.is_student:
				fnpc.sync_student_outfit_and_backpack(hr)
			elif fnpc.npc_id == "fam_wife":
				fnpc.sync_dynamic_outfit(hr, fnpc.goal_activity, fnpc.is_physically_outdoors())
	_last_sched_int_key = -1


func _release_family_outing_and_notify(reason: String) -> void:
	set_family_outing_mode(false)
	var dl: Node = get_node_or_null("/root/DailyLifeDirector")
	if dl != null and dl.has_method("is_family_outing_active") and dl.has_method("set_family_outing_active"):
		if bool(dl.call("is_family_outing_active")):
			dl.call("set_family_outing_active", false, reason)


func _tick_family_outing(delta: float) -> void:
	if not _family_outing_active:
		return
	if _family_outing_bubble_cd > 0.0:
		_family_outing_bubble_cd = maxf(0.0, _family_outing_bubble_cd - delta)

	if InteriorManager != null and InteriorManager.is_inside_interior:
		_release_family_outing_and_notify("interior")
		return
	var leader: Node3D = _family_outing_leader if (_family_outing_leader != null and is_instance_valid(_family_outing_leader)) else _player_ref
	if leader == null or not is_instance_valid(leader) or not leader.visible:
		_release_family_outing_and_notify("vehicle")
		return
	if leader.has_method("is_swimming") and bool(leader.call("is_swimming")):
		_release_family_outing_and_notify("vehicle")
		return
	if GameState != null:
		var hr_now: float = GameState.time_of_day
		if hr_now > FAMILY_OUTING_END_HOUR or hr_now < 5.5:
			_release_family_outing_and_notify("evening")
			return

	_family_outing_tick_accum += delta
	if _family_outing_tick_accum < 0.15:
		return
	var step_dt: float = _family_outing_tick_accum
	_family_outing_tick_accum = 0.0

	var lpos: Vector3 = leader.global_position
	var leader_spd: float = 0.0
	if _family_outing_has_prev_pos and step_dt > 0.001:
		var dpx: float = lpos.x - _family_outing_prev_leader_pos.x
		var dpz: float = lpos.z - _family_outing_prev_leader_pos.z
		leader_spd = sqrt(dpx * dpx + dpz * dpz) / step_dt
	_family_outing_prev_leader_pos = lpos
	_family_outing_has_prev_pos = true

	var lfwd: Vector3 = -leader.global_transform.basis.z
	lfwd.y = 0.0
	lfwd = lfwd.normalized() if lfwd.length_squared() > 0.001 else Vector3(0.0, 0.0, -1.0)
	var lrgt: Vector3 = leader.global_transform.basis.x
	lrgt.y = 0.0
	lrgt = lrgt.normalized() if lrgt.length_squared() > 0.001 else Vector3(1.0, 0.0, 0.0)
	var face_yaw: float = atan2(-lfwd.x, -lfwd.z)

	for i in range(_family_npcs.size()):
		var fnpc: IslandNPC = _family_npcs[i]
		if fnpc == null or not is_instance_valid(fnpc):
			continue
		var off_loc: Vector3 = _get_family_outing_offset(fnpc.npc_id)
		var form_target: Vector3 = lpos + lrgt * off_loc.x + (-lfwd) * off_loc.z
		fnpc.set_family_outing_target(form_target, face_yaw, leader_spd)

	# Context-aware overhead NPC chat bubbles (NOT screen toast spam!, cooldown >= 35.0 s)
	if _family_outing_bubble_cd > 0.0:
		return
	if GameState != null and (GameState.cinematic_playing or GameState.title_screen_open):
		return
	var zone_hit: int = -1
	for zi in range(FAMILY_OUTING_LANDMARK_CENTERS.size()):
		var c: Vector2 = FAMILY_OUTING_LANDMARK_CENTERS[zi]
		var zdx: float = lpos.x - c.x
		var zdz: float = lpos.z - c.y
		if zdx * zdx + zdz * zdz <= FAMILY_OUTING_LANDMARK_RADII_SQ[zi]:
			zone_hit = zi
			break
	if zone_hit < 0 or zone_hit == _family_outing_last_zone:
		return

	_family_outing_last_zone = zone_hit
	_family_outing_bubble_cd = FAMILY_OUTING_BUBBLE_COOLDOWN_SEC
	var speaker_idx: int = _family_outing_bubble_cursor % 3
	_family_outing_bubble_cursor += 1
	var speaker_id: String = "fam_wife" if speaker_idx == 0 else ("fam_son" if speaker_idx == 1 else "fam_daughter")
	var speaker: IslandNPC = get_npc_by_id(speaker_id)
	if speaker == null or not speaker.is_physically_outdoors():
		return
	var bubble_txt: String = _pick_family_outing_landmark_bubble(zone_hit, speaker_id)
	if not bubble_txt.is_empty():
		speaker.show_speech_bubble(bubble_txt, 5.2)


func _pick_family_outing_landmark_bubble(zone_idx: int, speaker_id: String) -> String:
	match zone_idx:
		0: # Flag Square
			if speaker_id == "fam_wife":
				return "Đứng trước Cột Mốc Chủ Quyền nhìn cờ Tổ quốc tung bay lòng tự hào quá anh Quốc Thông ơi!"
			if speaker_id == "fam_son":
				return "Bố ơi! Chụp cho cả nhà mình một kiểu kỷ niệm bên Cột Mốc Chủ Quyền đi bố!"
			return "Bố ơi, lá cờ đỏ sao vàng trên Quảng trường bay cao đẹp quá ạ!"
		1: # Bang Vuong Garden
			if speaker_id == "fam_wife":
				return "Vườn Bàng Vuông xanh mát quá anh ơi, hương hoa biển dịu nhẹ làm lòng thư thái hẳn!"
			if speaker_id == "fam_son":
				return "Mấy cây Bàng Vuông ở đây tán rộng thật đấy bố, gió biển thổi mát rượi luôn!"
			return "Bố ơi nhìn nụ hoa Bàng Vuông tròn xoe kìa, tối nay hoa nở chắc thơm lắm!"
		2, 3: # Beach & Coastal Promenade
			if speaker_id == "fam_wife":
				return "Đi dạo ven bờ biển Trường Sa cùng anh và hai con cuối tuần thế này thật hạnh phúc!"
			if speaker_id == "fam_son":
				return "Bố ơi biển hôm nay xanh trong thấy tận đáy san hô luôn kìa, đẹp quá bố ơi!"
			return "Bố ơi sóng biển vỗ êm quá, cún Vàng cũng đang chạy vui bên bờ biển kìa!"
		4: # Island Market
			if speaker_id == "fam_wife":
				return "Chợ Thị Trấn hôm nay bà con bán nhiều cá tươi với rau xanh vườn đảo quá anh ạ!"
			if speaker_id == "fam_son":
				return "Đi qua Chợ Thị Trấn cô chú nào cũng tươi cười chào bố mẹ con mình thích thật!"
			return "Mẹ ơi lát về nhà mình nấu canh chua cá biển nóng cho bố ăn mẹ nhé!"
		5: # School
			if speaker_id == "fam_wife":
				return "Ngôi Trường Tiểu - Trung Học khang trang sạch đẹp thế này hai con đi học thích lắm anh ơi!"
			if speaker_id == "fam_son":
				return "Bố ơi kia là lớp 7 của thầy Quân đấy ạ, cuối tuần trường yên tĩnh ghê!"
			return "Bố ơi lớp Tiểu học của cô Thư có hàng cây trước sân đẹp lắm bố ạ!"
		_: # Cultural Hall & Volleyball Court
			if speaker_id == "fam_wife":
				return "Khu Nhà Văn Hóa và sân bóng chuyền lúc nào cũng rộn ràng tình quân dân anh nhỉ!"
			if speaker_id == "fam_son":
				return "Bố ơi sân bóng chuyền quen thuộc của con với các chú Lữ 147 kia rồi!"
			return "Bố ơi tối nay cả nhà lại ra Nhà Văn Hóa nghe chú Đạt đàn guitar nhé bố!"


func apply_physical_op_order(op_id: String, active: bool) -> void:
	var cid: String = op_id.strip_edges()
	if active:
		if cid.is_empty():
			return
		_active_phys_op_id = cid
		if _brain_director != null and is_instance_valid(_brain_director) and _brain_director.has_method("set_active_physical_op_id"):
			_brain_director.call("set_active_physical_op_id", cid)
		match cid:
			"op_combined_arms":
				_phys_op_applied_garrison = true
				set_garrison_order("brigade_training", 300.0)
				return
			"op_civic_action":
				_phys_op_applied_garrison = true
				set_garrison_order("civic_outreach", 300.0)
				return
			"op_volleyball_cultural":
				_phys_op_applied_garrison = true
				set_garrison_order("cultural_sports", 300.0)
				return
			"op_storm_fishing_escort", "op_vip_delegation":
				_phys_op_applied_garrison = false
				_last_phase_key = ""
				_last_sched_int_key = -1
				_last_sched_order = ""
				apply_schedule_for_hour(GameState.time_of_day if GameState != null else 8.0, false)
				return
			_:
				return

	# active == false: cleanly clear op override so garrison & Utility AI resume normal routines!
	if not cid.is_empty() and _active_phys_op_id != cid:
		return
	var prev_op: String = _active_phys_op_id
	_active_phys_op_id = ""
	if _brain_director != null and is_instance_valid(_brain_director) and _brain_director.has_method("set_active_physical_op_id"):
		_brain_director.call("set_active_physical_op_id", "")
	var should_clear_garrison: bool = (
		_phys_op_applied_garrison
		or (prev_op == "op_combined_arms" and _garrison_order == "brigade_training")
		or ((prev_op == "op_civic_action" or prev_op == "op_storm_fishing_escort") and _garrison_order == "civic_outreach")
		or (prev_op == "op_volleyball_cultural" and _garrison_order == "cultural_sports")
		or (prev_op == "op_vip_delegation" and _garrison_order == "flag_parade")
	)
	_phys_op_applied_garrison = false
	if should_clear_garrison:
		set_garrison_order("", 0.0)
	else:
		_last_phase_key = ""
		_last_sched_int_key = -1
		_last_sched_order = ""
		apply_schedule_for_hour(GameState.time_of_day if GameState != null else 8.0, false)


func _is_combined_arms_debrief_stage() -> bool:
	if _active_phys_op_id != "op_combined_arms":
		return false
	var po: Node = get_node_or_null("/root/PhysicalOperationsDirector")
	if po == null:
		return false
	var stage_v: Variant = po.get("_active_stage")
	var op_v: Variant = po.get("_active_op_id")
	if (stage_v is int) and (op_v is String):
		return str(op_v) == "op_combined_arms" and int(stage_v) >= 4
	if po.has_method("get_active_operation"):
		var dict_v: Variant = po.call("get_active_operation")
		if dict_v is Dictionary:
			var op_d: Dictionary = dict_v as Dictionary
			return str(op_d.get("op_id", "")) == "op_combined_arms" and int(op_d.get("stage", 0)) >= 4
	return false


func _resolve_physical_op_override(npc: IslandNPC, _idx: int, hr: float) -> Dictionary:
	if _active_phys_op_id.is_empty() or npc == null:
		return {}
	var id: String = npc.npc_id
	var grp: String = npc.faction_group

	match _active_phys_op_id:
		"op_combined_arms":
			# Stage 4 Debrief assembly at Flag Square for Brigade 147 marines (strictly non-overlapping ranks!)
			if grp == "marine" and _is_combined_arms_debrief_stage():
				var dslot: int = _phys_op_debrief_slot_counter
				_phys_op_debrief_slot_counter += 1
				var dcol: int = dslot % 5
				var drow: int = int(dslot / 5)
				return _plaza_ceremony(9.0 + float(dcol) * 3.4, -129.5 + float(drow) * 3.0)
		"op_storm_fishing_escort":
			# Direct 4 Brigade 147 marines to SW Fishing Basin / shelter basin quay (-205, 85 approach) to secure mooring lines!
			var esc_i: int = STORM_ESCORT_MARINE_IDS.find(id)
			if esc_i >= 0:
				var q_pos: Vector3 = STORM_ESCORT_QUAY_SPOTS[esc_i]
				var q_act: String = "pull_mooring_line" if esc_i < 3 else "radio_shoulder_check"
				var q_alt: String = "radio_shoulder_check" if esc_i < 3 else "pull_mooring_line"
				return _outdoor(q_pos, PI, q_act, q_alt, "none", 1.2, "run")
		"op_vip_delegation":
			# Position 4 honor-guard soldiers saluting crisply at HQ Gate (2) & Capital Guest House (2)!
			if id == "hq_guard_1":
				return _outdoor(HQ_GATE_SENTRY_W, PI, "salute", "salute", "rifle", 0.0, "march")
			if id == "hq_guard_2":
				return _outdoor(HQ_GATE_SENTRY_E, PI, "salute", "salute", "rifle", 0.0, "march")
			if id == "hq_guard_3":
				return _outdoor(VIP_GUEST_HOUSE_GUARD_N, -PI * 0.5, "salute", "salute", "rifle", 0.0, "march")
			if id == "hq_guard_4":
				return _outdoor(VIP_GUEST_HOUSE_GUARD_S, -PI * 0.5, "salute", "salute", "rifle", 0.0, "march")
		"op_civic_action":
			# Strictly OUTDOOR youth & civilian joint civic-action support across Garden, Fishing Basin, Beach & School!
			if hr >= 6.0 and hr < 21.0 and not npc.is_family_outing_follow():
				match id:
					"civ_1":
						return _outdoor(Vector3(-184.5, 2.46, -230.0), -PI * 0.5, "water_garden", "talk_pair", "watering_can", 1.2, "walk")
					"civ_2":
						return _outdoor(Vector3(-185.0, 2.65, -124.0), PI, "talk_pair", "wave", "none", 1.4, "walk")
					"mstu_1":
						return _outdoor(Vector3(-150.0, 2.48, -139.0), PI, "sweep_broom", "wave", "broom", 1.6, "walk")
					"mstu_2":
						return _outdoor(Vector3(-142.0, 2.52, -226.5), 0.0, "sweep_broom", "talk_pair", "broom", 1.6, "walk")
	return {}


func inject_daily_island_rumor(tag: String, text: String, npc_ids: Array = []) -> void:
	var clean_tag: String = tag.strip_edges().to_lower()
	var clean_text: String = text.strip_edges()
	if clean_tag.is_empty() or clean_text.is_empty():
		return
	var sm: Node = _social_memory_ref
	if (sm == null or not is_instance_valid(sm)) and _brain_director != null and is_instance_valid(_brain_director):
		sm = _brain_director.get_social_memory()
	if (sm == null or not is_instance_valid(sm)) and is_inside_tree():
		var tree: SceneTree = get_tree()
		if tree != null:
			sm = tree.get_first_node_in_group("npc_social_memory")
	var now_t: float = _brain_director._elapsed_t if (_brain_director != null and is_instance_valid(_brain_director)) else (float(Time.get_ticks_msec()) * 0.001)
	var targets := PackedStringArray()
	if npc_ids.is_empty():
		targets = DEFAULT_RUMOR_HUB_NPCS
	else:
		for raw_id: Variant in npc_ids:
			var cid: String = str(raw_id).strip_edges()
			if not cid.is_empty():
				targets.append(cid)
	if targets.is_empty():
		return
	if sm != null and is_instance_valid(sm):
		if sm.has_method("broadcast_memory_to_npcs"):
			sm.call("broadcast_memory_to_npcs", targets, clean_tag, clean_text, now_t, 0, "Nhịp sống Trường Sa")
		elif sm.has_method("record_memory"):
			for ti in range(targets.size()):
				sm.call("record_memory", targets[ti], clean_tag, clean_text, now_t, 0, "Nhịp sống Trường Sa")
	for ti in range(targets.size()):
		var t_npc: IslandNPC = get_npc_by_id(targets[ti])
		if t_npc != null:
			t_npc.record_episodic_event(clean_tag, 0.04)


func _build_jog_track_3d() -> void:
	_jog_track_3d.clear()
	for pt2: Vector2 in TruongSaIsland.JOG_TRACK_POINTS:
		_jog_track_3d.append(Vector3(pt2.x, TruongSaIsland.JOG_TRACK_Y, pt2.y))


func _build_volleyball_prop() -> void:
	var sph := SphereMesh.new()
	sph.radius = 0.16
	sph.height = 0.32
	sph.radial_segments = 12
	sph.rings = 8

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.86, 0.18)
	mat.roughness = 0.42
	mat.emission_enabled = true
	mat.emission = Color(0.95, 0.78, 0.12)
	mat.emission_energy_multiplier = 0.35
	sph.material = mat

	_vball_mesh = MeshInstance3D.new()
	_vball_mesh.name = "VolleyballBall"
	_vball_mesh.mesh = sph
	_vball_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vball_mesh.position = VBALL_CENTER + Vector3(0.0, 2.6, 0.0)
	_vball_mesh.visible = false
	add_child(_vball_mesh)


func _process(delta: float) -> void:
	if npcs.is_empty():
		return

	# V6.7.0 + V8.2.0 + V8.5.0 Contract #3: compute camera & interior context ONCE per frame and push to all IslandNPCs!
	var is_cctv_view := InteriorManager != null and InteriorManager.is_cctv_outdoor_view_active()
	var hide_for_interior := InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active() and not is_cctv_view
	if hide_for_interior != _last_hide_for_interior:
		_last_hide_for_interior = hide_for_interior
		_refresh_all_npc_context_visibility()

	var has_cam_cache := false
	var cam_pos := Vector3.ZERO
	var cam_fwd := Vector3.ZERO
	var is_aerial := false
	if is_cctv_view:
		cam_pos = InteriorManager.get_cctv_camera_world_pos()
		cam_fwd = Vector3.ZERO
		is_aerial = cam_pos.y > 18.0
		has_cam_cache = true
	else:
		var vp := get_viewport()
		var cam := vp.get_camera_3d() if vp != null else null
		if cam != null and is_instance_valid(cam):
			cam_pos = cam.global_position
			cam_fwd = -cam.global_transform.basis.z
			is_aerial = cam_pos.y > 18.0
			has_cam_cache = true
		elif _player_ref != null and is_instance_valid(_player_ref):
			cam_pos = _player_ref.global_position
			cam_fwd = Vector3.ZERO
			is_aerial = cam_pos.y > 18.0
			has_cam_cache = true
	if has_cam_cache:
		for i in range(npcs.size()):
			var npc_ref := npcs[i]
			if npc_ref != null and is_instance_valid(npc_ref):
				npc_ref.set_frame_camera_cache(cam_pos, cam_fwd, is_aerial, hide_for_interior)

	if _garrison_order_timer > 0.0:
		_garrison_order_timer -= delta
		if _garrison_order_timer <= 0.0 and not _garrison_order.is_empty():
			var ended_order := _garrison_order
			_garrison_order = ""
			if _brain_director != null and is_instance_valid(_brain_director):
				_brain_director.set_garrison_order_state(_garrison_order, _combat_alert_active)
			_last_phase_key = ""
			_last_sched_int_key = -1
			_last_sched_order = ""
			apply_schedule_for_hour(GameState.time_of_day, false)
			if ended_order == "combat_alert" and not _combat_alert_active and _brain_director != null and is_instance_valid(_brain_director):
				_brain_director.on_combat_alert_changed(false)

	# Check 24h schedule transitions (handles both natural clock & instant Sleep / T+2h jumps!)
	_schedule_check_accum += delta
	if _schedule_check_accum >= 0.40:
		_schedule_check_accum = 0.0
		var hr := GameState.time_of_day
		var hour_jump := absf(hr - _last_time_hours)
		if hour_jump > 12.0:
			hour_jump = 24.0 - hour_jump
		var sched_int := _compute_schedule_int_key(hr)
		if sched_int != _last_sched_int_key or _garrison_order != _last_sched_order or _last_phase_key.is_empty() or hour_jump > 0.75:
			var snap := (hour_jump > 0.75)
			apply_schedule_for_hour(hr, snap)
		else:
			for i in range(_student_npcs.size()):
				_student_npcs[i].sync_student_outfit_and_backpack(hr)
		_last_time_hours = hr

	# V12.0.0: 2 Hz Zero-Alloc Vehicle-Synchronized Crew Boarding / Scramble / Disembark Poll
	_vehicle_poll_accum += delta
	if _vehicle_poll_accum >= VEHICLE_POLL_INTERVAL:
		var v_step := _vehicle_poll_accum
		_vehicle_poll_accum = 0.0
		_tick_vehicle_crew_sync(v_step)

	# V15.0.0 Weekend Family Outing live formation & landmark overhead chat bubbles
	_tick_family_outing(delta)

	# Animate parabolic flying volleyball during 16:30-19:30 floodlit match when outdoors
	_update_volleyball(delta)

	# Crisp proximity salute & greeting from Airfield Gate Guards when Thủ Trưởng approaches Gate!
	_update_airfield_gate_guards(delta)
	# V13.0.0: Legacy _trigger_random_paired_conversation() removed; outdoor NPC-to-NPC dialogue runs exclusively via NPCBrainDirector 3-voice clusters.


func _update_airfield_gate_guards(delta: float) -> void:
	if _gate_guards.is_empty() or _player_ref == null or not is_instance_valid(_player_ref):
		return
	for i in range(_gate_guard_cd.size()):
		if _gate_guard_cd[i] > 0.0:
			_gate_guard_cd[i] = maxf(0.0, _gate_guard_cd[i] - delta)
	if InteriorManager.is_inside_interior:
		return
	if GameState != null and (GameState.cinematic_playing or GameState.title_screen_open):
		return
	_gate_guard_scan_accum += delta
	if _gate_guard_scan_accum < 0.25:
		return
	_gate_guard_scan_accum = 0.0
	var ppos := _player_ref.global_position
	for i in range(_gate_guards.size()):
		var guard := _gate_guards[i]
		if guard == null or not is_instance_valid(guard) or not guard.is_talkable_in_current_context():
			continue
		if guard.get_reflex_priority() >= 70:
			continue
		var d2 := guard.global_position.distance_squared_to(ppos)
		if d2 > 16.0 * 16.0:
			_gate_guard_cd[i] = minf(_gate_guard_cd[i], 0.5)
			continue
		if d2 <= 9.5 * 9.5 and _gate_guard_cd[i] <= 0.0:
			var dir := ppos - guard.global_position
			guard._reaction_yaw = atan2(-dir.x, -dir.z)
			guard._reaction_anim = "salute"
			guard._reaction_timer = 3.8
			guard.last_player_greet_t = float(Time.get_ticks_msec()) * 0.001
			if guard.faction_group == "hq_guard":
				guard.show_speech_bubble("Nghiêm! Chào Thủ Trưởng vào Sở Chỉ Huy Quần đảo Trường Sa!", 4.6)
			else:
				guard.show_speech_bubble("Nghiêm! Chào Thủ Trưởng vào kiểm tra Sân Bay & Tiểu đoàn UAV!", 4.6)
			_gate_guard_cd[i] = 20.0


func _get_market_vendor_window(hr: float) -> int:
	if hr >= 6.0 and hr < 11.5:
		return 1 # Morning vendor duty (06:00-11:30)
	if hr >= 15.0 and hr < 21.0:
		return 2 # Extended Afternoon & Evening vendor duty (15:00-21:00)
	return 0


func _get_market_shop_session(hr: float) -> int:
	if hr >= 6.5 and hr < 10.25:
		return 1 # Phien Cho Sang (06:30-10:15)
	if hr >= 15.0 and hr < 16.5:
		return 2 # Phien Cho Chieu (15:00-16:30, flows into 16:30 Evening Hub!)
	if hr >= 18.0 and hr < 20.5:
		return 3 # Phien Cho Toi (18:00-20:30)
	return 0


func _get_family_slot_key(hr: float) -> int:
	if hr >= 5.5 and hr < 6.25:
		return 1 # 05:30-06:15 mom cooks breakfast, kids ready at dining table
	if hr >= 6.25 and hr < 6.8333:
		return 2 # 06:15-06:50 family breakfast together at commander_home
	if hr >= 6.8333 and hr < 7.0:
		return 3 # 06:50-07:00 kids head to flag/school, mom preps market
	if hr >= 7.0 and hr < 8.0:
		return 4 # 07:00-08:00 school start & mom at Market
	if hr >= 8.0 and hr < 9.0:
		return 5 # 08:00-09:00 mom at Open-Air Canteen
	if hr >= 9.0 and hr < 10.25:
		return 6 # 09:00-10:15 mom visiting civilian houses
	if hr >= 10.25 and hr < 11.25:
		return 7 # 10:15-11:15 mom visiting Medical Clinic & soldiers
	if hr >= 11.25 and hr < 11.5:
		return 8 # 11:15-11:30 mom starts cooking lunch, kids finish class
	if hr >= 11.5 and hr < 11.75:
		return 9 # 11:30-11:45 kids walk home from school while mom finishes lunch
	if hr >= 11.75 and hr < 13.25:
		return 10 # 11:45-13:15 family lunch together at commander_home
	if hr >= 13.25 and hr < 14.5:
		return 11 # 13:15-14:30 kids study at desks, mom tea/read on sofa
	if hr >= 14.5 and hr < 15.3333:
		return 12 # 14:30-15:20 residence yard stroll & play near Vang!
	if hr >= 15.3333 and hr < 16.25:
		return 13 # 15:20-16:15 afternoon outdoor town & coastal promenade
	if hr >= 16.25 and hr < 16.5:
		return 14 # 16:15-16:30 coastal promenade stroll to West Town Hub
	if hr >= 16.5 and hr < 17.75:
		return 15 # 16:30-17:45 Volleyball match + Cultural Plaza social time
	if hr >= 17.75 and hr < 18.25:
		return 16 # 17:45-18:15 mom returns home to cook dinner; kids wrap up volleyball
	if hr >= 18.25 and hr < 18.4167:
		return 17 # 18:15-18:25 kids walk home to dining table; mom finishes dinner
	if hr >= 18.4167 and hr < 18.5:
		return 18 # 18:25-18:30 mom joins dining table for dinner
	if hr >= 18.5 and hr < 19.5:
		return 19 # 18:30-19:30 FAMILY DINNER TOGETHER at commander_home!
	if hr >= 19.5 and hr < 21.75:
		return 20 # 19:30-21:45 FAMILY TV TOGETHER (VTV1) with Vang on rug!
	return 0 # 21:45-05:30 sleeping peacefully at commander_home


func _is_c295m_terminal_rush() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	if _c295_transport_ref == null or not is_instance_valid(_c295_transport_ref):
		_c295_transport_ref = tree.get_first_node_in_group("c295_transport")
		if _c295_transport_ref == null:
			var air_nodes := tree.get_nodes_in_group("c295_aircraft")
			for an in air_nodes:
				if an != null and is_instance_valid(an) and str(an.get("AIRCRAFT_ID")) == "c295m":
					_c295_transport_ref = an
					break
	if _c295_transport_ref != null and is_instance_valid(_c295_transport_ref):
		var ph_v: Variant = _c295_transport_ref.get("_phase")
		if ph_v is int:
			var ph_i := int(ph_v)
			# CLOSE_RAMP_START(1), MAINLAND_INBOUND_APPROACH(6), LANDING_ROLLOUT(7), TAXI_IN_STAND1(8), CARGO_DELIVERED(9)
			return ph_i == 1 or ph_i == 6 or ph_i == 7 or ph_i == 8 or ph_i == 9
		if _c295_transport_ref.has_method("get_flight_phase"):
			var p_str := str(_c295_transport_ref.call("get_flight_phase"))
			return (
				p_str.contains("Tiếp cận")
				or p_str.contains("Tiếp đất")
				or p_str.contains("Lăn đường lăn Đông")
				or p_str.contains("Bốc dỡ")
				or p_str.contains("Khởi động")
			)
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")
	if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_fleet_count") and _atc_ref.has_method("get_fleet_record_at"):
		var fcnt := int(_atc_ref.call("get_fleet_count"))
		for fi in range(fcnt):
			var rec_v: Variant = _atc_ref.call("get_fleet_record_at", fi)
			if rec_v is Dictionary and str((rec_v as Dictionary).get("id", "")) == "c295m":
				var rph := str((rec_v as Dictionary).get("phase_vi", ""))
				return rph.contains("Tiếp cận") or rph.contains("Lăn đường lăn Đông") or rph.contains("Bốc dỡ") or rph.contains("Khởi động")
	return false


func _compute_schedule_int_key(hr: float) -> int:
	# OPT-4: Zero-allocation packed integer key for 0.40s schedule polling!
	var phase_idx := _get_time_phase_idx(hr)         # 0..9 (4 bits)
	var radar_shift := int(floor(hr / 8.0)) % 3      # 0..2 (2 bits)
	var guard_shift := int(floor(hr / 4.0)) % 2      # 0..1 (1 bit)
	var mkt_v := _get_market_vendor_window(hr)       # 0..2 (2 bits)
	var mkt_s := _get_market_shop_session(hr)        # 0..3 (2 bits)
	var fam_k := _get_family_slot_key(hr)            # 0..20 (5 bits)
	var alert_bit := 1 if _combat_alert_active else 0
	var c295_bit := 1 if _is_c295m_terminal_rush() else 0
	var rig_evac_bit := 1 if (OilGasManager != null and bool(OilGasManager.rig_evacuated)) else 0
	var garden_aft_bit := 1 if (hr >= 15.5 and hr < 16.5) else 0
	var taichi_bit := 1 if (hr >= 5.5 and hr < 6.75) else 0
	var midday_heat_bit := 1 if (hr >= 11.5 and hr < 14.0) else 0
	var meeting_bit := 1 if _is_hq_meeting_active_or_reminding() else 0
	var deleg_bit := 1 if _is_delegation_active() else 0
	var sub_dep_bit := 1 if is_vehicle_deployed_or_scrambling("ssn189") else 0
	var weekend_bit := 1 if (GameState != null and GameState.is_weekend()) else 0
	var op_debrief_bit := 1 if _is_combined_arms_debrief_stage() else 0
	var family_out_bit := 1 if _family_outing_active else 0
	return (
		phase_idx
		| (radar_shift << 4)
		| (guard_shift << 6)
		| (mkt_v << 7)
		| (mkt_s << 9)
		| (fam_k << 11)
		| (alert_bit << 16)
		| (c295_bit << 17)
		| (rig_evac_bit << 18)
		| (garden_aft_bit << 19)
		| (taichi_bit << 20)
		| (midday_heat_bit << 21)
		| (meeting_bit << 22)
		| (deleg_bit << 23)
		| (sub_dep_bit << 24)
		| (weekend_bit << 25)
		| (op_debrief_bit << 26)
		| (family_out_bit << 27)
	)


func _compute_schedule_key(hr: float) -> String:
	var phase := _get_time_phase(hr)
	var radar_shift := int(floor(hr / 8.0)) % 3
	var guard_shift := int(floor(hr / 4.0)) % 2
	var mkt_v := _get_market_vendor_window(hr)
	var mkt_s := _get_market_shop_session(hr)
	var fam_k := _get_family_slot_key(hr)
	var alert_tag := "A1" if _combat_alert_active else "A0"
	var c295_tag := "C1" if _is_c295m_terminal_rush() else "C0"
	var evac_tag := "E1" if (OilGasManager != null and bool(OilGasManager.rig_evacuated)) else "E0"
	var vg_tag := "VG1" if (hr >= 15.5 and hr < 16.5) else "VG0"
	var tc_tag := "TC1" if (hr >= 5.5 and hr < 6.75) else "TC0"
	var mh_tag := "MH1" if (hr >= 11.5 and hr < 14.0) else "MH0"
	var wk_tag := "WK1" if (GameState != null and GameState.is_weekend()) else "WK0"
	return "%s_R%d_G%d_MV%d_MS%d_F%d_%s_%s_%s_%s_%s_%s_%s_O:%s" % [phase, radar_shift, guard_shift, mkt_v, mkt_s, fam_k, alert_tag, c295_tag, evac_tag, vg_tag, tc_tag, mh_tag, wk_tag, _garrison_order]


func _get_time_phase_idx(hr: float) -> int:
	if hr >= 5.25 and hr < 6.25:
		return 1 # dawn_jog
	if hr >= 6.25 and hr < 7.0:
		return 2 # flag_ceremony
	if hr >= 7.0 and hr < 8.5:
		return 3 # morning_work
	if hr >= 8.5 and hr < 11.5:
		return 4 # hq561_morning
	if hr >= 11.5 and hr < 13.5:
		return 5 # noon_lunch
	if hr >= 13.5 and hr < 14.85:
		return 6 # afternoon_drill
	if hr >= 14.85 and hr < 16.25:
		return 7 # fleet_return
	if hr >= 16.25 and hr < 18.25:
		return 8 # sports_sunset
	if hr >= 18.25 and hr < 21.5:
		return 9 # cultural_night
	return 0 # night_watch


func _get_time_phase(hr: float) -> String:
	if hr >= 5.25 and hr < 6.25:
		return "dawn_jog"        # 05:15–06:15: 1.05km jogging + fishermen departure
	if hr >= 6.25 and hr < 7.0:
		return "flag_ceremony"   # 06:15–07:00: Flag Ceremony at Plaza + students to school
	if hr >= 7.0 and hr < 8.5:
		return "morning_work"    # 07:00–08:30: Work, school, radar, obstacle, repair, clinic
	if hr >= 8.5 and hr < 11.5:
		return "hq561_morning"   # 08:30–11:30: HQ-561 docks + visitors tour island + work
	if hr >= 11.5 and hr < 13.5:
		return "noon_lunch"      # 11:30–13:30: Lunch & noon rest inside homes & barracks
	if hr >= 13.5 and hr < 14.85:
		return "afternoon_drill" # 13:30–14:51: 14:00 S-400/Bastion drill + afternoon work
	if hr >= 14.85 and hr < 16.25:
		return "fleet_return"    # 14:51–16:15: 15:00 Fishermen return, weigh & unload fish
	if hr >= 16.25 and hr < 18.25:
		return "sports_sunset"   # 16:15–18:15: 3v3 Volleyball + perimeter jog + sunset stroll
	if hr >= 18.25 and hr < 21.5:
		return "cultural_night"  # 18:15–21:30: Cultural Night Guitar + reading + Bang Vuong walk
	return "night_watch"         # 21:30–05:15: Residents sleep + 4h rotating guards + 24/7 radar


func apply_schedule_for_hour(hr: float, immediate_snap: bool = false) -> void:
	_last_time_hours = hr
	_last_sched_int_key = _compute_schedule_int_key(hr)
	_last_sched_order = _garrison_order
	_last_phase_key = _compute_schedule_key(hr)
	var phase := _get_time_phase(hr)
	var radar_shift := int(floor(hr / 8.0)) % 3
	var guard_shift := int(floor(hr / 4.0)) % 2

	_vball_players.clear()
	_parade_slot_counter = 0
	_cultural_lib_slot_counter = 0
	_phys_op_debrief_slot_counter = 0
	_assigned_post_counts.clear()
	var prev_vball := _vball_active
	_vball_active = (hr >= 16.5 and hr < 19.5) or (_garrison_order == "cultural_sports" and hr >= 6.0 and hr < 19.5)

	if _brain_director != null and is_instance_valid(_brain_director):
		_brain_director.set_garrison_order_state(_garrison_order, _combat_alert_active)
		_brain_director.clear_all_utility_behaviors()

	var is_sunny_day := (hr >= 6.5 and hr < 17.5) and (GameState == null or (GameState.weather == "calm" and GameState.rain_factor < 0.25))
	var csb8005_node := _resolve_vehicle_node("csb8005")
	var csb8005_pier: Vector3 = VEHICLE_BOARDING_POINTS.get("csb8005", Vector3(212.5, 2.95, 54.0)) as Vector3
	for i in range(npcs.size()):
		var npc := npcs[i]
		# V14.0.0 CSB-8005 2-Shift Ship-Watch / Shore-Leave Sync (0 duplicate clones on Pier 3 West!)
		if npc.assigned_vehicle_id == "csb8005":
			var want_ship_watch := _is_csb8005_onboard_watch_at_hour(npc.npc_id, hr)
			if immediate_snap:
				if want_ship_watch:
					npc.enter_boarded_on_duty(csb8005_node)
					_csb8005_watch_scramble_elapsed.erase(npc.npc_id)
					continue
				elif npc.crew_duty_state == IslandNPC.CREW_BOARDED_ON_DUTY or npc.crew_duty_state == IslandNPC.CREW_SCRAMBLE_TO_VEHICLE:
					npc.crew_duty_state = IslandNPC.CREW_ASHORE_FREE
					npc._boarded_vehicle_ref = null
					npc.collision_layer = 8
					npc.visible = true
					_csb8005_watch_scramble_elapsed.erase(npc.npc_id)
			elif not want_ship_watch:
				if npc.crew_duty_state == IslandNPC.CREW_BOARDED_ON_DUTY:
					var sp_x := (float(i % 3) - 1.0) * 1.15
					var sp_z := (float((i / 3) % 2) - 0.5) * 1.10
					npc.exit_boarded_disembark(csb8005_pier + Vector3(sp_x, 0.0, sp_z), 0.0)
					_csb8005_watch_scramble_elapsed.erase(npc.npc_id)
				elif npc.crew_duty_state == IslandNPC.CREW_SCRAMBLE_TO_VEHICLE:
					npc.crew_duty_state = IslandNPC.CREW_ASHORE_FREE
					_csb8005_watch_scramble_elapsed.erase(npc.npc_id)
		if npc.crew_duty_state == IslandNPC.CREW_BOARDED_ON_DUTY or npc.crew_duty_state == IslandNPC.CREW_SCRAMBLE_TO_VEHICLE:
			continue
		if npc.get_reflex_priority() > 0 and npc.get_reflex_priority() <= 50:
			npc.clear_brain_reflex()
		var goal: Dictionary = {}
		# P1-4: Prioritize HQ Level-2 Meeting Summoning BEFORE _resolve_garrison_override()
		# (yields only to flag_parade; NEVER blocked by combat_alert / training / outreach / cultural_sports!)
		if _garrison_order != "flag_parade":
			goal = _resolve_meeting_summon_goal(npc)
		if goal.is_empty():
			goal = _resolve_physical_op_override(npc, i, hr)
		if goal.is_empty():
			goal = _resolve_garrison_override(npc, i, hr, radar_shift)
		if goal.is_empty():
			goal = _resolve_goal_for_npc(npc, i, phase, radar_shift, guard_shift, hr)
		npc.set_schedule_goal(goal, immediate_snap)
		npc.compute_duty_lock()
		if npc.is_student:
			npc.sync_student_outfit_and_backpack(hr)
		elif npc.npc_id == "fam_wife" or npc.volleyball_team >= 0 or npc._dyn_vball_team >= 0:
			# Sync Phuong Anh 4-outfit wardrobe & Red/Blue volleyball jerseys (civ_volleyball_red / civ_volleyball_blue) cleanly for hr!
			npc.sync_dynamic_outfit(hr, npc.goal_activity, npc.is_physically_outdoors())
		_sync_sun_non_la_for_npc(npc, is_sunny_day)
		if int(goal.get("volleyball_team", -1)) >= 0:
			_vball_players.append(npc)

	if _brain_director != null and is_instance_valid(_brain_director):
		if _vball_active and not prev_vball:
			_brain_director.on_volleyball_state_changed(true)
		elif not _vball_active and prev_vball:
			_brain_director.on_volleyball_state_changed(false)

	# If player is currently inside a walkable interior room, immediately re-sync room occupancy!
	if InteriorManager.is_inside_interior and InteriorManager.current_room != null:
		var slots: Array = []
		if InteriorManager.current_room.has_method("get_activity_slots"):
			slots = InteriorManager.current_room.call("get_activity_slots")
		InteriorManager.sync_npcs_for_building(InteriorManager.current_building_id, slots)


func _resolve_garrison_override(npc: IslandNPC, idx: int, hr: float, radar_shift: int) -> Dictionary:
	if _garrison_order.is_empty():
		return {}
	var grp := npc.faction_group
	var id := npc.npc_id

	match _garrison_order:
		"combat_alert":
			# S-400, Bastion-P & AEW&C C4ISR Bunker combat positions: dedicated operators man consoles while Brigade 147 Marines sprint into trenches!
			if grp == "marine":
				if id == "mar_8":
					return _indoor("bastion_ops", "bastion_console_2", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("bastion_ops"))
				elif id == "mar_4":
					return _indoor("s400_ops_ne", "s400_console_92n6e", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("s400_ops_ne"))
				elif id == "mar_9":
					return _indoor("aewc_bunker", "aewc_sam_4", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
				var m_idx := int(id.trim_prefix("mar_")) - 1
				var combat_pts := [
					Vector3(-200.0, 2.48, -282.0), Vector3(-194.0, 2.48, -286.0),
					Vector3(195.0, 2.48, -282.0),  Vector3(190.0, 2.48, -286.0),
					Vector3(156.0, 2.48, -135.0),  Vector3(158.0, 2.48, -137.0),
					Vector3(145.5, 2.48, -192.0),  Vector3(8.5, 2.52, -138.0),
					Vector3(184.0, 2.48, -184.0),  Vector3(218.0, 2.48, -186.0),
				]
				return _outdoor(combat_pts[m_idx % combat_pts.size()], 0.0, "salute", "idle", "rifle", 1.8, "run")
			elif grp == "radar":
				var alert_bunker := _resolve_radar_bunker_shift(id, radar_shift)
				if not alert_bunker.is_empty():
					return alert_bunker
			elif grp == "military":
				match id:
					"cmd_cos":
						return _indoor("hq_command", "office_cos_1", "read_tactical_map", "sit_talk", "clipboard", "clipboard", Vector3(0.0, 2.52, -204.5))
					"cmd_pol":
						return _indoor("hq_command", "office_pol_1", "sit_talk", "read_book_2hand", "clipboard", "open_book", Vector3(0.0, 2.52, -204.5))
					"cmd_dpol":
						return _indoor("hq_command", "office_pol_2", "sit_talk", "read_book_2hand", "clipboard", "open_book", Vector3(0.0, 2.52, -204.5))
					"cmd_dlog":
						return _indoor("hq_command", "office_log_1", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(0.0, 2.52, -204.5))
					"cmd_pol_chief":
						return _indoor("hq_command", "office_ops_1", "sit_talk", "read_book_2hand", "clipboard", "open_book", Vector3(0.0, 2.52, -204.5))
					"cmd_ops":
						return _indoor("hq_command", "office_ops_2", "type_console", "sit_talk", "none", "clipboard", Vector3(0.0, 2.52, -204.5))
					"hq_c4isr":
						return _indoor("hq_command", "office_c4isr_1", "type_console", "sit_talk", "none", "clipboard", Vector3(0.0, 2.52, -204.5))
					"hq_duty_off":
						return _indoor("hq_command", "briefing_1", "brief_tactical_map", "inspect_sandtable", "none", "none", Vector3(0.0, 2.52, -204.5))
					"hq_comms":
						return _indoor("hq_command", "hq_radio_slot", "type_console", "sit_talk", "none", "clipboard", Vector3(0.0, 2.52, -204.5))
					"hq_aide":
						return _indoor("hq_command", "hq_aide_slot", "patrol_talk", "idle", "clipboard", "tea_cup", Vector3(0.0, 2.52, -204.5))
					"hq_personnel":
						return _indoor("hq_command", "hq_personnel_slot", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(-14.0, 2.65, -206.6))
					_:
						return _indoor("hq_command", "office_log_2", "sit_talk", "read_book_2hand", "clipboard", "open_book", Vector3(0.0, 2.52, -204.5))
			elif id == "av_1":
				return _indoor("aewc_bunker", "aewc_atc_5", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
			elif grp == "airfield_guard":
				var gpos := Vector3(16.8, 2.52, -252.6) if id == "gate_guard_1" else Vector3(31.2, 2.52, -252.6)
				return _outdoor(gpos, PI, "salute", "idle", "rifle", 0.0, "march")
			elif grp == "hq_guard":
				return _resolve_hq_guard_goal(id, true, false)
			elif grp == "uav_battalion":
				if id == "uav_cmd_1":
					return _indoor("uav_ops", "uav_map_table", "inspect_sandtable", "patrol_talk", "clipboard", "clipboard", Vector3(-84.0, 2.65, -261.8))
				elif id == "uav_op_1":
					return _indoor("uav_ops", "uav_gcs_1", "type_console", "sit_talk", "none", "clipboard", Vector3(-84.0, 2.65, -261.8))
				elif id == "uav_op_2":
					return _indoor("uav_ops", "uav_gcs_4", "type_console", "sit_talk", "none", "clipboard", Vector3(-84.0, 2.65, -261.8))
				elif id == "uav_tech_2":
					return _indoor("uav_ops", "uav_gcs_3", "type_console", "sit_talk", "none", "clipboard", Vector3(-84.0, 2.65, -261.8))
				elif id == "uav_tech_1":
					return _indoor("aewc_bunker", "aewc_link_1", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
		"flag_parade":
			# Keep 24/7 critical watchposts staffed during Flag Parade (Gate Guards, Sub Crew, active-shift Radar Ops, senior Medical Clinic doctor & nurse)!
			if grp == "airfield_guard":
				var gpos_p := Vector3(16.8, 2.52, -252.6) if id == "gate_guard_1" else Vector3(31.2, 2.52, -252.6)
				return _outdoor(gpos_p, PI, "salute", "salute", "rifle", 0.0, "march")
			if grp == "hq_guard":
				return _resolve_hq_guard_goal(id, false, true)
			if grp == "sub_crew":
				return {}
			if grp == "radar":
				var parade_r_shift := 2
				if id.begins_with("radar_s1"):
					parade_r_shift = 0
				elif id.begins_with("radar_s2"):
					parade_r_shift = 1
				if parade_r_shift == radar_shift:
					return {}
			if id == "med_doc" or id == "med_nurse":
				return {}
			# [M5] All garrison & officers assemble in 2 wide East/West ceremonial wings (x in [-28..-8] & [+8..+28], z in [-130..-118]) -> 0 stacking!
			if npc.is_military:
				var pslot := _parade_slot_counter
				_parade_slot_counter += 1
				var wing := pslot % 2
				var wing_slot := int(pslot / 2)
				var col := wing_slot % 6
				var row := int(wing_slot / 6)
				var px := (-28.0 + float(col) * 4.0) if wing == 0 else (8.0 + float(col) * 4.0)
				var pz := -130.0 + float(row) * 3.0
				return _plaza_ceremony(px, pz)
		"brigade_training":
			# Brigade 147 runs exact pull-ups (all 3 bars), parallel bar dips, flat-sand pushups & armed 1.05km squad_morning_jog!
			if grp == "marine":
				var m_idx := int(id.trim_prefix("mar_")) - 1
				match m_idx:
					0, 1:
						var loop_goal := _loop_squad_jog(4.4)
						loop_goal["prop"] = "rifle"
						loop_goal["alt_prop"] = "rifle"
						return loop_goal
					2:
						return _outdoor(Vector3(178.1, 2.54, -178.5), 0.0, "pull_up", "pull_up", "none", 0.0, "run")
					3:
						return _outdoor(Vector3(180.3, 2.54, -178.5), 0.0, "pull_up_high", "pull_up_high", "none", 0.0, "run")
					4:
						return _outdoor(Vector3(182.5, 2.54, -178.5), 0.0, "pull_up", "pull_up", "none", 0.0, "run")
					5:
						return _outdoor(Vector3(191.5, 2.54, -185.5), PI * 0.5, "parallel_dips", "parallel_dips", "none", 0.0, "run")
					_:
						var push_xs := [176.5, 179.5, 182.5, 185.5]
						var px: float = push_xs[(m_idx - 6) % push_xs.size()]
						return _outdoor(Vector3(px, 2.54, -171.8), 0.0, "pushup", "pushup", "none", 0.0, "run")
		"civic_outreach":
			# Soldiers deploy across Town, Vegetable Garden & Fishing Lock helping families & fishermen!
			if grp == "marine":
				var m_idx := int(id.trim_prefix("mar_")) - 1
				var help_pts := [
					VEG_GARDEN_WORK_SPOTS[6], VEG_GARDEN_WORK_SPOTS[7],
					Vector3(-112.0, 2.48, -208.0), Vector3(-136.0, 2.48, -208.0),
					Vector3(-164.0, 2.48, -184.0), Vector3(-188.0, 2.48, -194.0),
					Vector3(-178.0, 2.65, -124.0), Vector3(-192.0, 2.65, -124.0),
					Vector3(-204.0, 2.65, -124.0), Vector3(-134.0, 2.48, -168.0),
				]
				var props := ["watering_can", "watering_can", "wrench", "clipboard", "wrench", "watering_can", "fish_tray", "fish_tray", "wrench", "clipboard"]
				var acts := ["water_garden", "water_garden", "repair_weld", "talk_pair", "repair_weld", "water_garden", "talk_pair", "repair_weld", "repair_weld", "talk_pair"]
				var slot_k := m_idx % help_pts.size()
				var help_yaw := -PI * 0.5 if slot_k < 2 else 0.0
				var help_rad := 0.85 if slot_k < 2 else 3.2
				return _outdoor(help_pts[slot_k], help_yaw, acts[slot_k], "wave", props[slot_k], help_rad, "walk")
		"cultural_sports":
			# Daytime & Sunset (06:00-19:30) -> instant 3v3 Volleyball Match at (-240,-203)! Evening -> Cultural Night Guitar inside library_hall!
			if hr >= 6.0 and hr < 19.5:
				var vball_ids := ["mar_6", "mar_7", "mar_8", "radar_s2a", "av_2", "fish_1"]
				var v_pos := vball_ids.find(id)
				if v_pos >= 0:
					return _vball(0 if v_pos < 3 else 1, v_pos)
				if grp == "marine" or grp == "visitor":
					var sp := VBALL_SOUTH_EAST_SPOTS[idx % VBALL_SOUTH_EAST_SPOTS.size()]
					return _outdoor(sp, 0.0, "wave", "talk_pair", "none", 1.2, "run")
			else:
				var lib_door_o := _get_door_return_pos("library_hall")
				if id == "lib_guitar":
					return _indoor("library_hall", "stage_guitar", "play_guitar", "play_guitar", "guitar", "guitar", lib_door_o)
				elif id == "vis_2":
					return _indoor("library_hall", "stage_singer", "sing", "talk_pair", "none", "none", lib_door_o)
				elif grp == "military" or grp == "visitor" or id == "mar_1" or id == "mar_2":
					var lib_slot_k := _cultural_lib_slot_counter
					_cultural_lib_slot_counter += 1
					if lib_slot_k < 4:
						return _indoor("library_hall", "audience_%d" % (1 + lib_slot_k), "sit_chair", "sit_talk", "none", "none", lib_door_o)
					elif lib_slot_k == 4:
						return _indoor("library_hall", "reading_table", "read_book_2hand", "sit_talk", "open_book", "open_book", lib_door_o)
					elif lib_slot_k == 5:
						return _indoor("library_hall", "bookshelf_browse", "patrol_talk", "idle", "open_book", "book", lib_door_o)
					elif lib_slot_k == 6:
						return _indoor("library_hall", "showcase_view", "idle", "talk_pair", "none", "none", lib_door_o)
					var extra_k := lib_slot_k - 7
					return _outdoor(Vector3(-223.8 + float(extra_k % 5) * 2.1, 2.52, -193.2 - float(extra_k / 5) * 1.4), 0.35, "talk_pair", "wave", "tea_cup", 1.4)
	return {}


func _update_volleyball(delta: float) -> void:
	if _vball_mesh == null:
		return
	var rainy := GameState != null and (GameState.weather == "rain" or GameState.weather == "storm")
	var show_ball := _vball_active and not rainy and not InteriorManager.is_inside_interior and not _vball_players.is_empty()
	_vball_mesh.visible = show_ball
	if not show_ball:
		return

	_vball_t += delta / _vball_duration
	# Trigger receiving/spiking player's jump RIGHT before ball reaches them (~0.38s lead time)!
	if not _vball_jump_triggered and _vball_t >= 0.68:
		_vball_jump_triggered = true
		for p in _vball_players:
			if p.volleyball_slot_idx == _vball_target_slot:
				p.trigger_volleyball_jump(_vball_from)
				break

	if _vball_t >= 1.0:
		_vball_t = 0.0
		_vball_jump_triggered = false
		_vball_from = _vball_to
		_vball_to_team = 1 - _vball_to_team
		var team_base := 0 if _vball_to_team == 0 else 3
		var pick_idx := team_base + (int(Time.get_ticks_msec() / 137) % 3)
		_vball_target_slot = pick_idx
		_vball_to = VBALL_SLOTS[pick_idx] + Vector3(0.0, 1.88, 0.0)
		_vball_duration = 1.25 + float(pick_idx % 3) * 0.16
		if AudioManager != null and AudioManager.has_method("play_volleyball_hit"):
			AudioManager.call("play_volleyball_hit", _vball_mesh.global_position)

	var u := clampf(_vball_t, 0.0, 1.0)
	var arc_h := 2.45 * 4.0 * u * (1.0 - u) # Peaks ~6.6m — clears 5.0m net cleanly!
	var pos := _vball_from.lerp(_vball_to, u)
	pos.y += arc_h
	_vball_mesh.position = pos
	_vball_mesh.rotate_x(delta * 5.2)
	_vball_mesh.rotate_z(delta * 3.4)

	if GameState == null or (not GameState.cinematic_playing and not GameState.title_screen_open):
		_vball_shout_cd -= delta
		if _vball_shout_cd <= 0.0:
			_vball_shout_cd = 8.5
			var speaker := _vball_players[int(Time.get_ticks_msec() / 1000) % _vball_players.size()]
			var shout := VBALL_SHOUTS[int(Time.get_ticks_msec() / 733) % VBALL_SHOUTS.size()]
			speaker.show_speech_bubble(shout, 3.8)


## Used by main_world.gd to scan talkable NPCs for [E] prompt both outdoors & indoors!
func find_nearest_talkable_npc(player_pos: Vector3, max_radius: float = 3.2) -> IslandNPC:
	var best: IslandNPC = null
	var best_d2: float = max_radius * max_radius
	for npc in npcs:
		if not npc.is_talkable_in_current_context():
			continue
		var npos := npc.global_position
		if absf(player_pos.y - npos.y) > 2.4:
			continue
		var dx := player_pos.x - npos.x
		var dz := player_pos.z - npos.z
		var d2 := dx * dx + dz * dz
		if d2 <= best_d2:
			best_d2 = d2
			best = npc
	return best


func get_living_stats_summary() -> Dictionary:
	var outdoors := 0
	var indoors := 0
	var offshore := 0
	var staged := 0
	var guards := 0
	var radar_on := 0
	for npc in npcs:
		if npc._staged_indoors:
			staged += 1
		if npc.goal_mode == "indoor":
			indoors += 1
		elif npc.goal_mode == "offshore":
			offshore += 1
		else:
			outdoors += 1
		if npc.goal_prop == "rifle" and npc.goal_mode == "outdoor_spot":
			guards += 1
		if npc.goal_building_id == "radar_ops" and npc.goal_mode == "indoor":
			radar_on += 1
	return {
		"total": npcs.size(),
		"outdoors": outdoors,
		"indoors": indoors,
		"offshore": offshore,
		"staged_in_room": staged,
		"active_guards": guards,
		"radar_on_duty": radar_on,
		"volleyball_players": _vball_players.size(),
		"volleyball_ball_visible": _vball_mesh != null and _vball_mesh.visible,
	}


## Shared API for CommanderTablet Tab 3 ("Ho So Thu Truong Quoc Thong"):
## Returns live location & activity records for fam_wife, fam_son, fam_daughter!
func get_commander_family_live_status() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for npc in _family_npcs:
		if npc == null or not is_instance_valid(npc):
			continue
		var relation := "Vợ Thủ Trưởng"
		if npc.npc_id == "fam_son":
			relation = "Con trai · Lớp 7 THCS"
		elif npc.npc_id == "fam_daughter":
			relation = "Con gái · Lớp 3 Tiểu học"
		var is_in := npc._staged_indoors or (npc.goal_mode == "indoor" and npc._indoor_state == 2)
		var r_id := npc.goal_building_id if is_in else ""
		var wpos := _get_door_return_pos(r_id) if (is_in and not r_id.is_empty()) else npc.global_position
		var loc_name := _resolve_family_location_label(npc, is_in, r_id, wpos)
		var act_label := _resolve_family_activity_label(npc, is_in, r_id, wpos)
		out.append({
			"id": npc.npc_id,
			"name": npc.display_name,
			"relation": relation,
			"activity": act_label,
			"location_name": loc_name,
			"world_pos": wpos,
			"is_indoors": is_in,
			"room_id": r_id,
		})
	return out


func _resolve_family_location_label(_npc: IslandNPC, is_in: bool, room_id: String, wpos: Vector3) -> String:
	if is_in:
		match room_id:
			"commander_home":
				return "Nhà Gia Đình Thủ Trưởng"
			"school":
				return "Trường Tiểu - Trung Học"
			"library_hall":
				return "Nhà Văn Hóa Trường Sa"
			"medical_clinic":
				return "Bệnh Viện Quân Dân Y"
			_:
				if room_id.begins_with("civilian_house_"):
					return "Nhà Dân Thị Trấn (#%s)" % room_id.trim_prefix("civilian_house_")
				var d := InteriorManager.get_door_by_id(room_id) if InteriorManager != null else {}
				if not d.is_empty():
					return str(d.get("name", "Đảo Trường Sa Lớn"))
				return "Trong nhà"
	if Vector2(wpos.x - VBALL_CENTER.x, wpos.z - VBALL_CENTER.z).length_squared() < 24.0 * 24.0:
		return "Sân Bóng Chuyền Ven Biển"
	if Vector2(wpos.x - CANTEEN_CENTER.x, wpos.z - CANTEEN_CENTER.z).length_squared() < 16.0 * 16.0:
		return "Quán Nước Mở Quân Dân"
	if Vector2(wpos.x + 219.0, wpos.z + 215.0).length_squared() < 18.0 * 18.0:
		return "Sân Nhà Văn Hóa"
	if Vector2(wpos.x + 83.0, wpos.z + 179.0).length_squared() < 20.0 * 20.0:
		return "Chợ Thị Trấn Trường Sa"
	if Vector2(wpos.x, wpos.z + 135.0).length_squared() < 32.0 * 32.0:
		return "Quảng Trường Chủ Quyền"
	if Vector2(wpos.x - 110.0, wpos.z + 125.0).length_squared() < 24.0 * 24.0:
		return "Khu Nhà Gia Đình"
	if Vector2(wpos.x + 132.0, wpos.z + 168.0).length_squared() < 20.0 * 20.0:
		return "Khu Bệnh Viện Quân Dân Y"
	if Vector2(wpos.x + 142.0, wpos.z + 230.0).length_squared() < 20.0 * 20.0:
		return "Sân Trường Tiểu - Trung Học"
	if wpos.z > -150.0 and wpos.x > -190.0 and wpos.x < 100.0:
		return "Đường Dạo Ven Biển"
	if wpos.x < -75.0:
		return "Khu Dân Cư Thị Trấn"
	return "Đảo Trường Sa Lớn"


func _resolve_family_activity_label(npc: IslandNPC, is_in: bool, room_id: String, wpos: Vector3) -> String:
	if npc.is_family_outing_follow():
		return "Cùng cả nhà đi dạo quanh Đảo Trường Sa"
	var cur_act := npc._indoor_slot_activity if npc._staged_indoors else npc.goal_activity
	var cur_slot := npc._indoor_current_slot_name if npc._staged_indoors else npc.goal_slot_name
	if cur_act == "sleep_lie":
		return "Đang ngủ nghỉ tại nhà"
	if npc.goal_mode == "volleyball" or cur_act == "volleyball_play" or cur_act == "volleyball_dig" or cur_act == "volleyball_set":
		return "Đang thi đấu bóng chuyền 3v3"
	if is_in:
		match room_id:
			"commander_home":
				if cur_act == "cook_stir" or cur_act == "cook_stir_2hand" or cur_act == "wife_tie_apron" or cur_act == "carry_meal_tray" or cur_slot == "cook":
					return "Đang nấu cơm gia đình"
				if cur_act == "eat_meal" or cur_slot.begins_with("dining_"):
					return "Dùng bữa cơm gia đình"
				if cur_act == "study_class" or cur_act == "study_write" or cur_slot.begins_with("study_"):
					return "Đang học bài tại nhà"
				if cur_act == "sit_watch_tv":
					return "Xem thời sự VTV1 cùng gia đình"
				return "Uống trà & xem VTV1 cùng gia đình"
			"school":
				return "Đang học trên lớp"
			"library_hall":
				return "Dự Đêm Văn Nghệ & nghe đàn guitar"
			"medical_clinic":
				return "Thăm hỏi y bác sĩ & bệnh nhân"
			_:
				if room_id.begins_with("civilian_house_"):
					return "Thăm hỏi gia đình bà con thị trấn"
				return "Đang sinh hoạt trong nhà"
	if npc._indoor_state == 1:
		var dest_lbl := _resolve_family_location_label(npc, true, npc.goal_building_id, npc.goal_pos)
		return "Đang đi bộ tới " + dest_lbl
	if cur_act == "salute":
		return "Dự lễ Chào cờ buổi sáng"
	if cur_act == "hold_child_hand":
		return "Nắm tay con đi dạo hóng gió biển" if npc.npc_id == "fam_wife" else "Nắm tay mẹ dạo chơi ven biển"
	if cur_act == "wife_greet_warm":
		return "Đón Thủ Trưởng & dạo chơi quanh đảo"
	if cur_act == "wind_hold_hat":
		return "Giữ nón tránh gió biển mạnh"
	if cur_act == "rain_dash_cover":
		return "Chạy vào mái hiên tránh mưa"
	if Vector2(wpos.x - VBALL_CENTER.x, wpos.z - VBALL_CENTER.z).length_squared() < 24.0 * 24.0:
		return "Cổ vũ bóng chuyền ven biển"
	if Vector2(wpos.x - CANTEEN_CENTER.x, wpos.z - CANTEEN_CENTER.z).length_squared() < 16.0 * 16.0:
		return "Uống trà đá & trò chuyện quân dân"
	if Vector2(wpos.x + 83.0, wpos.z + 179.0).length_squared() < 20.0 * 20.0:
		return "Đi chợ mua hải sản & rau tươi"
	if Vector2(wpos.x - 110.0, wpos.z + 121.0).length_squared() < 22.0 * 22.0:
		return "Dạo sân vườn & chơi cùng cún Vàng"
	if npc.npc_id == "fam_wife":
		return "Đi dạo & thăm hỏi quân dân đảo"
	return "Dạo chơi hóng gió biển cùng gia đình"


# ==============================================================================
# V8.2.0 FAMILY LIFE DIRECTOR HELPERS
# ==============================================================================
func get_family_npc(npc_id: String) -> Node:
	if npc_id.is_empty():
		return null
	for i in range(_family_npcs.size()):
		var fnpc := _family_npcs[i]
		if fnpc != null and is_instance_valid(fnpc) and fnpc.npc_id == npc_id:
			return fnpc
	for i in range(npcs.size()):
		var anpc := npcs[i]
		if anpc != null and is_instance_valid(anpc) and anpc.npc_id == npc_id:
			return anpc
	return null


func stage_family_for_home_activity(mode: String) -> Array:
	var staged: Array = []
	if InteriorManager == null or not InteriorManager.is_inside_interior or InteriorManager.current_building_id != "commander_home":
		return staged
	var room := InteriorManager.current_room as Node3D
	if room == null or not is_instance_valid(room):
		return staged
	var slots: Array = []
	if room.has_method("get_activity_slots"):
		slots = room.call("get_activity_slots")

	var slot_cfg: Dictionary = {}
	match mode:
		"dinner":
			slot_cfg = {
				"fam_wife": ["dining_wife", "eat_meal", "sit_talk", "none"],
				"fam_son": ["dining_son", "eat_meal", "sit_talk", "none"],
				"fam_daughter": ["dining_daughter", "eat_meal", "sit_talk", "none"],
			}
		"tv":
			slot_cfg = {
				"fam_wife": ["sofa_wife", "sit_watch_tv", "sit_talk", "tea_cup"],
				"fam_son": ["sofa_kid", "sit_watch_tv", "sit_talk", "none"],
				"fam_daughter": ["armchair", "sit_watch_tv", "sit_talk", "none"],
			}
		"sleep":
			slot_cfg = {
				"fam_wife": ["sleep_wife", "sleep_lie", "sleep_lie", "none"],
				"fam_son": ["sleep_son", "sleep_lie", "sleep_lie", "none"],
				"fam_daughter": ["sleep_daughter", "sleep_lie", "sleep_lie", "none"],
			}
		_:
			return staged

	for i in range(_family_npcs.size()):
		var fnpc := _family_npcs[i]
		if fnpc == null or not is_instance_valid(fnpc):
			continue
		if not slot_cfg.has(fnpc.npc_id):
			continue
		var cfg: Array = slot_cfg[fnpc.npc_id]
		if fnpc.force_stage_indoors_for_activity("commander_home", room, slots, str(cfg[0]), str(cfg[1]), str(cfg[2]), str(cfg[3])):
			staged.append(fnpc)
	return staged


func restore_family_after_home_activity() -> void:
	var hr := GameState.time_of_day if GameState != null else 8.0
	if _compute_schedule_int_key(hr) != _last_sched_int_key or absf(hr - _last_time_hours) > 0.75:
		apply_schedule_for_hour(hr, true)
		return
	var lib_door := _get_door_return_pos("library_hall")
	var sch_door := _get_door_return_pos("school")
	var cli_door := _get_door_return_pos("medical_clinic")
	for i in range(_family_npcs.size()):
		var fnpc := _family_npcs[i]
		if fnpc == null or not is_instance_valid(fnpc):
			continue
		var goal := _resolve_commander_family_goal(fnpc.npc_id, hr, lib_door, sch_door, cli_door)
		fnpc.set_schedule_goal(goal, true)
		fnpc.compute_duty_lock()
		if fnpc.is_student:
			fnpc.sync_student_outfit_and_backpack(hr)
		elif fnpc.npc_id == "fam_wife":
			fnpc.sync_dynamic_outfit(hr, fnpc.goal_activity, fnpc.is_physically_outdoors())
	_last_time_hours = hr
	_last_sched_int_key = _compute_schedule_int_key(hr)
	if InteriorManager != null and InteriorManager.is_inside_interior and InteriorManager.current_room != null:
		var slots: Array = []
		if InteriorManager.current_room.has_method("get_activity_slots"):
			slots = InteriorManager.current_room.call("get_activity_slots")
		InteriorManager.sync_npcs_for_building(InteriorManager.current_building_id, slots)


func _resolve_meeting_summon_goal(npc: IslandNPC) -> Dictionary:
	if npc == null or npc.crew_duty_state == IslandNPC.CREW_BOARDED_ON_DUTY or npc.crew_duty_state == IslandNPC.CREW_SCRAMBLE_TO_VEHICLE:
		return {}
	var m_mgr := _ensure_hq_meeting_manager_connected()
	if m_mgr == null:
		return {}
	var summoned: bool = false
	if m_mgr.has_method("is_npc_summoned_to_meeting"):
		summoned = bool(m_mgr.call("is_npc_summoned_to_meeting", npc.npc_id))
	elif m_mgr.has_method("is_npc_summoned"):
		summoned = bool(m_mgr.call("is_npc_summoned", npc.npc_id))
	if not summoned:
		return {}
	var m_slot := str(m_mgr.call("get_meeting_seat_slot", npc.npc_id)) if m_mgr.has_method("get_meeting_seat_slot") else ""
	if m_slot.is_empty():
		return {}
	return _indoor("hq_command", m_slot, "sit_talk", "read_book_2hand", "clipboard", "open_book", Vector3(0.0, 2.52, -204.5))


# ==============================================================================
# 24H SCHEDULE RESOLVER FOR ALL NAMED NPCS (INCLUDES TRUONG SA TOWN MARKET!)
# ==============================================================================
func _resolve_goal_for_npc(
	npc: IslandNPC,
	idx: int,
	phase: String,
	radar_shift: int,
	guard_shift: int,
	hr: float = -1.0
) -> Dictionary:
	var eff_hr := hr if hr >= 0.0 else (GameState.time_of_day if GameState != null else 8.0)
	var mkt_v := _get_market_vendor_window(eff_hr)
	var mkt_s := _get_market_shop_session(eff_hr)
	var id := npc.npc_id
	var grp := npc.faction_group
	var allow_normal_vball := (_garrison_order != "cultural_sports")
	var allow_normal_lib_eve := not (_garrison_order == "cultural_sports" and (eff_hr < 6.0 or eff_hr >= 19.5))
	var is_vball_hours := (eff_hr >= 16.5 and eff_hr < 19.5) and allow_normal_vball
	var is_evening_hub := (eff_hr >= 16.5 and eff_hr < 21.0)
	var is_weekend: bool = (GameState != null and GameState.is_weekend())
	var lib_door := _get_door_return_pos("library_hall")
	var sch_door := _get_door_return_pos("school")
	var cli_door := _get_door_return_pos("medical_clinic")
	var log_door := _get_door_return_pos("logistics_warehouse")

	# 0a. COMMANDER FAMILY (Phuong Anh, Quoc Minh, Minh Anh — realistic home <-> island routine!)
	if grp == "commander_family":
		return _resolve_commander_family_goal(id, eff_hr, lib_door, sch_door, cli_door)

	# 0a1. V12.0.0 HQ LEVEL-2 CONFERENCE SUMMONING (HQMeetingManager -> meeting_chair_01..14)
	if _garrison_order != "flag_parade":
		var meet_goal := _resolve_meeting_summon_goal(npc)
		if not meet_goal.is_empty():
			return meet_goal

	# 0a1b. V12.0.0 MAINLAND DELEGATION RECEPTION (vis_1..4 -> Guest House Floor 1 delegation_1..4!)
	if grp == "visitor" and _is_delegation_active():
		var d_idx := clampi(int(id.trim_prefix("vis_")) - 1, 0, 3)
		return _indoor("guest_house", "delegation_%d" % (d_idx + 1), "sit_talk", "drink_tea", "tea_cup", "clipboard", Vector3(-31.8, 2.52, -172.0))

	# 0a2. V8.2.0 REASSIGNED MILITARY POST OVERRIDE (Personnel Office post reassignment during duty/guard hours!)
	if npc.is_military and not npc.assigned_post_id.is_empty() and npc.assigned_post_id != "default":
		var post_goal := _resolve_assigned_post_goal(npc, idx, eff_hr, guard_shift, log_door, cli_door)
		if not post_goal.is_empty():
			return post_goal

	# 0d. 3 DEDICATED TRUONG SA TOWN MARKET VENDORS (Extended 06:00-11:30 & 15:00-21:00; Home rest noon & night!)
	if grp == "market_vendor":
		if mkt_v > 0:
			match id:
				"mkt_seafood":
					return _outdoor(Vector3(-89.8, 2.48, -182.2), -PI * 0.5, "sort_fish", "hand_over_bag", "fish_tray", 0.95)
				"mkt_veggie":
					return _outdoor(Vector3(-89.8, 2.48, -176.2), -PI * 0.5, "crouch_sort_produce", "hand_over_bag", "none", 0.95)
				_: # mkt_drinks (Chu Bay Nuoc Mia behind Stalls 6-7)
					return _outdoor(Vector3(-76.2, 2.48, -175.8), PI * 0.5, "cook_stir", "hand_over_bag", "tea_cup", 0.95)
		var v_home := npc.home_building if not npc.home_building.is_empty() else "civilian_house_4"
		var v_door := _get_door_return_pos(v_home)
		var is_h11 := (v_home == "civilian_house_11")
		if eff_hr >= 11.5 and eff_hr < 13.5:
			if is_h11:
				return _indoor(v_home, "eat_dinner", "eat_meal", "sit_talk", "none", "tea_cup", v_door)
			return _indoor(v_home, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", v_door)
		elif eff_hr >= 13.5 and eff_hr < 15.0:
			if is_h11:
				return _indoor(v_home, "sofa_tea", "drink_tea", "sit_talk", "tea_cup", "tea_cup", v_door)
			return _indoor(v_home, "eat_dinner", "drink_tea", "sit_talk", "tea_cup", "tea_cup", v_door)
		elif eff_hr >= 21.0 and eff_hr < 21.75:
			if is_h11:
				return _indoor(v_home, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", v_door)
			return _indoor(v_home, "eat_dinner", "drink_tea", "sit_talk", "tea_cup", "tea_cup", v_door)
		elif eff_hr >= 5.25 and eff_hr < 6.0:
			if is_h11:
				return _indoor(v_home, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", v_door)
			return _indoor(v_home, "eat_dinner_2", "eat_meal", "sit_talk", "none", "tea_cup", v_door)
		if is_h11:
			return _indoor(v_home, "sleep", "sleep_lie", "sleep_lie", "none", "none", v_door)
		return _indoor(v_home, "eat_dinner_2", "drink_tea", "sit_talk", "tea_cup", "tea_cup", v_door)

	# 0d2. 24H LIVING HOSPITAL PATIENTS (Always 1-2 inpatients in ward_bed_1..2 & 1-2 outpatients in wait_chair_1..2 / exam_patient!)
	var hosp_goal := _resolve_hospital_patient_goal(id, phase, cli_door, eff_hr)
	if not hosp_goal.is_empty():
		return hosp_goal

	# 0e. MORNING (06:30-10:15), AFTERNOON (15:00-16:30) & EVENING (18:00-20:30) MARKET SHOPPERS
	if mkt_s > 0:
		var mkt_goal := _resolve_market_shopper_goal(id, mkt_s, radar_shift, guard_shift)
		if not mkt_goal.is_empty():
			return mkt_goal

	# 0f. V8.4.0 8 OIL & GAS OPERATIONS STAFF (oil_gas — civilian branch HQ, Fuel Skid, Helipad H & offshore rotation!)
	if grp == "oil_gas":
		return _resolve_oil_gas_staff_goal(id, phase)

	# 0. KILO 636 HQ-182 HA NOI SUBMARINE CREW — 6 Officers & Crew (3 On Watch Inside Sub + 3 Ashore Rotation When Moored!)
	if grp == "sub_crew":
		var sub_door := _get_door_return_pos("submarine_interior")
		var gh_door_sub := Vector3(-31.8, 2.52, -172.0)
		var s_num := clampi(int(id.trim_prefix("sub_")), 1, 6)
		# Shift 0: sub_1, sub_2, sub_4 on watch inside submarine_interior; sub_3, sub_5, sub_6 ashore resting/strolling!
		# Shift 1: sub_3, sub_5, sub_6 on watch inside submarine_interior; sub_1, sub_2, sub_4 ashore resting/strolling!
		var on_sub_watch := ((guard_shift == 0) and (s_num == 1 or s_num == 2 or s_num == 4)) or ((guard_shift == 1) and (s_num == 3 or s_num == 5 or s_num == 6))
		if on_sub_watch:
			match id:
				"sub_1":
					return _indoor("submarine_interior", "torpedo_bay", "inspect_cargo", "patrol_talk", "clipboard", "wrench", sub_door)
				"sub_2":
					return _indoor("submarine_interior", "sub_cic_helm", "type_console", "sit_talk", "none", "none", sub_door)
				"sub_3":
					return _indoor("submarine_interior", "sub_cic_sonar", "type_console", "sit_talk", "none", "clipboard", sub_door)
				"sub_4":
					return _indoor("submarine_interior", "sub_galley_cook", "cook_stir_2hand", "cook_stir_2hand", "cooking_pan", "cooking_pan", sub_door)
				"sub_6":
					return _indoor("submarine_interior", "sub_cic_chart", "inspect_sandtable", "patrol_talk", "clipboard", "clipboard", sub_door)
				_:
					return _indoor("submarine_interior", "sub_reactor_watch", "inspect_cargo", "patrol_talk", "clipboard", "wrench", sub_door)
		# Ashore rest & island life rotation for the 3 off-watch submariners!
		match phase:
			"dawn_jog":
				return _loop_squad_jog(3.9)
			"flag_ceremony":
				return _plaza_ceremony(14.5 + float(s_num % 3) * 2.2, -124.0)
			"noon_lunch":
				match id:
					"sub_1":
						return _indoor("submarine_interior", "sub_galley_mess", "eat_meal", "sit_talk", "none", "tea_cup", sub_door)
					"sub_2":
						return _indoor("submarine_interior", "sub_galley_serve", "patrol_talk", "idle", "tea_cup", "clipboard", sub_door)
					"sub_3":
						return _indoor("submarine_interior", "sub_galley_prep", "patrol_talk", "idle", "tea_cup", "clipboard", sub_door)
					"sub_4":
						return _indoor("submarine_interior", "sub_captain_desk", "read_book_2hand", "sit_talk", "open_book", "tea_cup", sub_door)
					"sub_5":
						return _indoor("submarine_interior", "sub_diesel_stbd", "inspect_cargo", "patrol_talk", "clipboard", "wrench", sub_door)
					_:
						return _indoor("hq_command", "briefing_guest_1", "eat_meal", "sit_talk", "none", "tea_cup", Vector3(0.0, 2.52, -204.5))
			"sports_sunset":
				if is_evening_hub:
					return _outdoor(VBALL_SOUTH_EAST_SPOTS[(s_num + 1) % VBALL_SOUTH_EAST_SPOTS.size()], 0.0, "wave", "cheer_clap", "none", 1.2)
				return _outdoor(Vector3(46.0 + float(s_num % 3) * 4.5, 2.85, -16.0), PI, "patrol_talk", "idle", "clipboard", 2.4)
			"cultural_night":
				return _outdoor(Vector3(-224.2 + float(s_num % 3) * 2.2, 2.52, -193.5), 0.3, "canteen_laugh_pat", "talk_pair", "tea_cup", 1.6)
			"night_watch":
				# P1-1: Keep off-watch sub_1..5 resting/on-watch inside submarine_interior (15 slots); only sub_6 (CO) rests in guest_house!
				match id:
					"sub_1":
						return _indoor("submarine_interior", "sub_torpedo_port", "inspect_cargo", "patrol_talk", "clipboard", "wrench", sub_door)
					"sub_2":
						return _indoor("submarine_interior", "sub_cic_periscope", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", sub_door)
					"sub_3":
						return _indoor("submarine_interior", "sub_torpedo_stbd", "patrol_talk", "idle", "clipboard", "wrench", sub_door)
					"sub_4":
						return _indoor("submarine_interior", "sub_galley_prep", "patrol_talk", "idle", "tea_cup", "clipboard", sub_door)
					"sub_5":
						return _indoor("submarine_interior", "sub_diesel_stbd", "inspect_cargo", "patrol_talk", "clipboard", "wrench", sub_door)
					_:
						return _indoor("guest_house", "officer_desk_4", "read_book_2hand", "sit_talk", "open_book", "tea_cup", gh_door_sub)
			_:
				if s_num == 6:
					return _indoor("guest_house", "lounge_2", "drink_tea", "sit_talk", "tea_cup", "clipboard", gh_door_sub)
				if is_weekend and (phase == "hq561_morning" or phase == "fleet_return"):
					return _outdoor(Vector3(-28.0 + float(s_num) * 4.5, 2.52, -111.5), PI, "fish_cast_reel", "talk_pair", "fishing_rod", 0.6)
				return _outdoor(Vector3(-12.0 + float(s_num) * 4.8, 2.52, -132.0), 0.0, "talk_pair", "idle", "none", 3.5)

	# 0b. AIRFIELD MAIN GATE SECURITY GUARDS — 24/7 Armed Guards at (16.8 & 31.2, 2.52, -252.6) facing South!
	if grp == "airfield_guard":
		var is_west := (id == "gate_guard_1")
		var post_pos := Vector3(16.8, 2.52, -252.6) if is_west else Vector3(31.2, 2.52, -252.6)
		# Alternate slight patrol watch between shifts while keeping both gate posts anchored at (16.8 / 31.2, 2.52, -252.6)
		var patrol_r := 0.95 if ((guard_shift == 0 and is_west) or (guard_shift == 1 and not is_west)) else 0.0
		return _outdoor(post_pos, PI, "rifle_guard_shift", "radio_shoulder_check", "rifle", patrol_r, "march")

	# 0b2. V6.0 WAVE 4: COMMAND HQ HONOR GATE SENTRIES (hq_guard_1..2) & COURTYARD PERIMETER PATROL (hq_guard_3..4) — 24/7!
	if grp == "hq_guard":
		return _resolve_hq_guard_goal(id, false, false)

	# 0c. UAV BATTALION (6 Officers & Technicians — ALWAYS 2-3 active in uav_ops, >= 1 in uav_barracks & LINK-T liaison in aewc_bunker!)
	if grp == "uav_battalion":
		var ops_door := Vector3(-84.0, 2.65, -261.8)
		var bar_door := Vector3(-146.0, 2.65, -261.8)
		var aewc_door := _get_door_return_pos("aewc_bunker")
		match id:
			"uav_cmd_1":
				match phase:
					"noon_lunch":
						return _indoor("uav_barracks", "uav_tea_1", "drink_tea", "sit_talk", "tea_cup", "tea_cup", bar_door)
					"afternoon_drill", "fleet_return":
						return _indoor("aewc_bunker", "aewc_link_1", "type_console", "sit_talk", "none", "clipboard", aewc_door)
					"night_watch":
						return _indoor("uav_barracks", "uav_bunk_1", "sleep_lie", "sleep_lie", "none", "none", bar_door)
					_:
						return _indoor("uav_ops", "uav_map_table", "read_tactical_map", "inspect_sandtable", "clipboard", "clipboard", ops_door)
			"uav_op_1":
				match phase:
					"afternoon_drill", "fleet_return":
						return _indoor("uav_barracks", "uav_desk_study", "read_book_2hand", "sit_talk", "open_book", "open_book", bar_door)
					_:
						return _indoor("uav_ops", "uav_gcs_1", "type_console", "sit_talk", "none", "clipboard", ops_door)
			"uav_op_2":
				match phase:
					"dawn_jog", "sports_sunset":
						return _indoor("uav_barracks", "uav_tea_1", "drink_tea", "sit_talk", "tea_cup", "tea_cup", bar_door)
					"night_watch":
						return _indoor("uav_barracks", "uav_bunk_2", "sleep_lie", "sleep_lie", "none", "none", bar_door)
					_:
						# Dedicated EO/IR Photo-Analysis Console uav_gcs_4 (keeps uav_gcs_2 strictly reserved for Commander!)
						return _indoor("uav_ops", "uav_gcs_4", "type_console", "sit_talk", "none", "clipboard", ops_door)
			"uav_tech_1":
				match phase:
					"dawn_jog", "noon_lunch":
						return _outdoor(Vector3(-116.0, 2.52, -275.0), PI, "repair_weld", "idle", "wrench", 2.4)
					"flag_ceremony", "morning_work":
						return _outdoor(Vector3(-96.0, 2.52, -291.5), PI, "repair_weld", "idle", "wrench", 2.6)
					"hq561_morning":
						return _outdoor(Vector3(-132.0, 2.52, -291.5), PI, "repair_weld", "idle", "wrench", 2.6)
					"afternoon_drill", "fleet_return":
						return _outdoor(Vector3(-116.0, 2.52, -291.5), PI, "repair_weld", "idle", "wrench", 2.6)
					"sports_sunset":
						return _indoor("uav_barracks", "uav_tea_2", "drink_tea", "sit_talk", "tea_cup", "tea_cup", bar_door)
					"cultural_night":
						return _indoor("uav_barracks", "uav_tea_1", "drink_tea", "sit_talk", "tea_cup", "tea_cup", bar_door)
					_:
						return _indoor("uav_barracks", "uav_bunk_3", "sleep_lie", "sleep_lie", "none", "none", bar_door)
			"uav_tech_2":
				match phase:
					"afternoon_drill", "fleet_return", "night_watch":
						return _indoor("uav_ops", "uav_gcs_3", "type_console", "sit_talk", "none", "clipboard", ops_door)
					"cultural_night":
						return _indoor("aewc_bunker", "aewc_iff_3", "type_console", "sit_talk", "none", "clipboard", aewc_door)
					_:
						return _indoor("aewc_bunker", "aewc_link_1", "type_console", "sit_talk", "none", "clipboard", aewc_door)
			_: # uav_crew_1 — keeps uav_barracks lively across all daytime/evening phases!
				match phase:
					"dawn_jog", "sports_sunset":
						return _indoor("uav_barracks", "uav_board_inspect", "arms_crossed_brief", "patrol_talk", "clipboard", "clipboard", bar_door)
					"hq561_morning", "noon_lunch":
						return _indoor("uav_barracks", "uav_desk_study", "read_book_2hand", "sit_talk", "open_book", "open_book", bar_door)
					"cultural_night":
						return _indoor("uav_barracks", "uav_tea_2", "drink_tea", "sit_talk", "tea_cup", "tea_cup", bar_door)
					"night_watch":
						return _indoor("uav_barracks", "uav_bunk_4", "sleep_lie", "sleep_lie", "none", "none", bar_door)
					_:
						return _indoor("uav_barracks", "uav_tea_1", "drink_tea", "sit_talk", "tea_cup", "tea_cup", bar_door)

	# 1. RADAR OPS — STRICT 3-SHIFT 24/7 COVERAGE (Always 2 in radar_ops + 4 rotating 24/7 across S-400 NW/NE, Bastion-P & AEW&C Bunker!)
	if grp == "radar":
		var my_shift := 0
		var console_slot := "radar_console_1"
		if id.begins_with("radar_s1"):
			my_shift = 0
			console_slot = "radar_console_1" if id.ends_with("a") else "radar_console_2"
		elif id.begins_with("radar_s2"):
			my_shift = 1
			console_slot = "radar_console_1" if id.ends_with("a") else "radar_console_2"
		else:
			my_shift = 2
			console_slot = "radar_console_1" if id.ends_with("a") else "radar_console_3"

		if my_shift == radar_shift:
			return _indoor("radar_ops", console_slot, "type_console", "sit_talk", "none", "clipboard", Vector3(-64.0, 2.52, -217.0))

		# Preserve 3v3 Floodlit Volleyball (16:30-19:30) while Marine post_idx 4 seamlessly covers bastion_ops!
		if is_vball_hours and id == "radar_s2a":
			return _vball(1, 3)

		# 24/7 Continuous Air-Defense & Early-Warning Bunker Duty Rotation (NEVER empty in dawn_jog, cultural_night, or night_watch!)
		var bunker_goal := _resolve_radar_bunker_shift(id, radar_shift)
		if not bunker_goal.is_empty():
			return bunker_goal
		return _outdoor(Vector3(-56.0 + float(idx % 4) * 3.0, 2.52, -212.0), 0.2, "idle", "talk_pair", "clipboard", 3.0)

	# 2. BRIGADE 147 MARINES — 4-HOUR ROTATING GUARD SHIFTS (5 POSTS + 24/7 BASTION-P & AEW&C SAM BUNKERS + BARRACKS!)
	if grp == "marine":
		var m_idx := int(id.trim_prefix("mar_")) - 1 # 0..9
		var my_pool := 0 if m_idx < 5 else 1
		var post_idx := m_idx % 5

		# Active guard pool staffs all 5 strategic guard posts 24/7
		if my_pool == guard_shift:
			var post := GUARD_POSTS[post_idx]
			var post_rad := 0.0 if post_idx == 1 else 2.4
			var guard_alt := "rifle_guard_shift" if post_idx == 1 else "radio_shoulder_check"
			return _outdoor(post["pos"], float(post["yaw"]), "rifle_guard_shift", guard_alt, "rifle", post_rad, "march")

		# Off-guard Marines:
		# - post_idx 3 (mar_4/mar_9): 24/7 SAM Coordination console (aewc_sam_4) inside aewc_bunker!
		# - post_idx 2 (mar_3/mar_8): 24/7 Bastion-P console (bastion_console_2) except 16:30-18:30 volleyball (covered by post_idx 4)!
		# - post_idx 1 (mar_2/mar_7): marine_barracks duty_desk!
		# - post_idx 0 & 4: Brigade 147 exercises, ceremony, market, floodlit volleyball & Cultural Hall!
		if post_idx == 3:
			return _indoor("aewc_bunker", "aewc_sam_4", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
		if is_vball_hours:
			if post_idx == 4 and eff_hr < 18.5:
				return _indoor("bastion_ops", "bastion_console_2", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("bastion_ops"))
			if post_idx == 0:
				return _vball(0, 0)
			if post_idx == 2:
				if eff_hr < 18.5:
					return _vball(0, 1)
				return _indoor("bastion_ops", "bastion_console_2", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("bastion_ops"))
		elif post_idx == 2:
			return _indoor("bastion_ops", "bastion_console_2", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("bastion_ops"))

		match phase:
			"dawn_jog":
				if post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				elif post_idx == 4:
					return _loop_squad_jog(4.1)
				return _loop_squad_jog(4.2)
			"flag_ceremony":
				if post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				return _plaza_ceremony(8.5 + float(post_idx) * 2.4, -129.0)
			"morning_work":
				if post_idx == 0:
					return _outdoor(Vector3(178.1, 2.54, -178.5), 0.0, "pull_up", "pull_up", "none", 0.0, "run")
				elif post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				elif post_idx == 4:
					return _outdoor(Vector3(166.0, 2.52, -196.0), 0.2, "sweep_broom", "idle", "broom", 2.2)
				return _outdoor(Vector3(191.5, 2.54, -185.5), PI * 0.5, "parallel_dips", "parallel_dips", "none", 0.0, "run")
			"hq561_morning":
				if post_idx == 0:
					return _outdoor(Vector3(180.3, 2.54, -178.5), 0.0, "pull_up_high", "pull_up_high", "none", 0.0, "run")
				elif post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				return _outdoor(Vector3(191.5, 2.54, -185.5), PI * 0.5, "parallel_dips", "parallel_dips", "none", 0.0, "run")
			"noon_lunch":
				return _indoor("marine_barracks", "seat_%d" % (1 + post_idx), "eat_meal", "sit_chair", "none", "none", Vector3(196.0, 2.52, -216.6))
			"afternoon_drill":
				if post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				# 14:00 S-400 & Bastion-P Combat Drill!
				var drill_pts := [
					Vector3(-194.0, 2.48, -280.0),
					Vector3(189.0, 2.48, -280.0),
					Vector3(153.0, 2.48, -135.0),
					Vector3(184.0, 2.48, -186.0),
					Vector3(222.0, 2.48, -188.0),
				]
				var act := "repair_weld" if post_idx == 4 else ("read_tactical_map" if post_idx == 0 else "radio_shoulder_check")
				var alt_d := "radio_shoulder_check" if post_idx == 4 else "arms_crossed_brief"
				var prop := "wrench" if post_idx == 4 else ("clipboard" if post_idx == 0 else "rifle")
				return _outdoor(drill_pts[post_idx], 0.0, act, alt_d, prop, 2.4, "run")
			"fleet_return":
				if post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				elif post_idx == 4:
					return _outdoor(Vector3(191.5, 2.54, -185.5), PI * 0.5, "parallel_dips", "parallel_dips", "none", 0.0, "run")
				return _outdoor(Vector3(176.5, 2.54, -171.8), 0.0, "pushup", "pushup", "none", 0.0, "run")
			"sports_sunset":
				if post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				return _outdoor(VBALL_SOUTH_EAST_SPOTS[post_idx % VBALL_SOUTH_EAST_SPOTS.size()], 0.0, "wave", "talk_pair", "none", 1.2)
			"cultural_night":
				if post_idx == 0 and allow_normal_lib_eve:
					return _indoor("library_hall", "audience_1", "sit_chair", "sit_talk", "none", "none", lib_door)
				elif post_idx == 1:
					return _indoor("marine_barracks", "duty_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
				elif is_evening_hub:
					return _outdoor(Vector3(-214.0, 2.52, -193.2), 0.3, "canteen_laugh_pat", "talk_pair", "none", 1.6)
				return _outdoor(Vector3(14.0 + float(post_idx) * 4.5, 2.52, -130.0), 0.0, "idle", "talk_pair", "none", 3.5)
			_:
				return _indoor("marine_barracks", "bunk_%d" % (1 + post_idx), "sleep_lie", "sleep_lie", "none", "none", Vector3(196.0, 2.52, -216.6))

	# 3. COMMAND & STAFF (12 HQ Command Officers/Staff across 2-Story HQ Command + Logistics Warehouse #30 + Guest House F1/F2!)
	if grp == "military":
		var hq_door := Vector3(0.0, 2.52, -204.5)
		var gh_door_hq := Vector3(-31.8, 2.52, -172.0)
		match id:
			"cmd_cos":
				match phase:
					"dawn_jog":
						return _outdoor(Vector3(101.5, 2.52, -124.5), -PI * 0.5, "arms_crossed_brief", "salute_relax", "clipboard", 1.8)
					"flag_ceremony":
						return _outdoor(Vector3(101.5, 2.52, -124.5), -PI * 0.5, "salute_relax", "arms_crossed_brief", "clipboard", 1.6)
					"noon_lunch":
						return _indoor("guest_house", "dining_2", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_hq)
					"cultural_night":
						return _indoor("hq_command", "chief_of_staff_stand", "brief_tactical_map", "arms_crossed_brief", "none", "none", hq_door)
					"night_watch":
						return _indoor("guest_house", "officer_bed_2", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)
					_:
						return _indoor("hq_command", "office_cos_1", "read_book_2hand", "sit_talk", "clipboard", "open_book", hq_door)
			"cmd_pol":
				match phase:
					"dawn_jog":
						return _loop_squad_jog(3.8)
					"flag_ceremony":
						return _plaza_ceremony(-8.5, -133.5)
					"noon_lunch":
						return _indoor("guest_house", "dining_1", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_hq)
					"cultural_night":
						return _outdoor(Vector3(-12.0, 2.52, -132.0), 0.0, "talk_pair", "salute_relax", "clipboard", 3.2)
					"night_watch":
						return _indoor("guest_house", "officer_bed_1", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)
					_:
						return _indoor("hq_command", "office_pol_1", "sit_talk", "read_book_2hand", "clipboard", "open_book", hq_door)
			"cmd_dpol":
				match phase:
					"dawn_jog":
						return _loop_squad_jog(3.7)
					"flag_ceremony":
						return _plaza_ceremony(-10.8, -133.5)
					"noon_lunch":
						return _indoor("guest_house", "dining_3", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_hq)
					"sports_sunset":
						return _outdoor(Vector3(-232.0, 2.52, -196.2), 0.0, "wave", "cheer_clap", "none", 1.8)
					"cultural_night":
						return _outdoor(Vector3(-218.5, 2.52, -212.5), 0.3, "talk_pair", "wave", "tea_cup", 1.8)
					"night_watch":
						return _indoor("guest_house", "officer_bed_3", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)
					_:
						return _indoor("hq_command", "office_pol_2", "sit_talk", "read_book_2hand", "clipboard", "open_book", hq_door)
			"cmd_dlog":
				match phase:
					"dawn_jog":
						return _indoor("logistics_warehouse", "crate_check_2", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", log_door)
					"flag_ceremony":
						return _plaza_ceremony(10.8, -133.5)
					"noon_lunch":
						return _indoor("guest_house", "dining_4", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_hq)
					"fleet_return":
						return _outdoor(Vector3(41.5, 2.56, -124.5), PI, "inspect_cargo", "arms_crossed_brief", "clipboard", 2.0)
					"night_watch":
						return _indoor("guest_house", "officer_bed_4", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)
					_:
						return _indoor("hq_command", "office_log_1", "type_console", "sit_talk", "clipboard", "open_book", hq_door)
			"cmd_pol_chief":
				match phase:
					"dawn_jog":
						return _outdoor(Vector3(-20.0, 2.52, -135.0), 0.0, "patrol_talk", "idle", "clipboard", 2.8)
					"flag_ceremony":
						return _plaza_ceremony(-13.2, -133.5)
					"noon_lunch":
						return _indoor("guest_house", "dining_5", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_hq)
					"cultural_night":
						if allow_normal_lib_eve:
							return _indoor("library_hall", "showcase_view", "patrol_talk", "idle", "open_book", "book", lib_door)
						return _outdoor(Vector3(-216.5, 2.52, -212.5), 0.3, "talk_pair", "wave", "tea_cup", 1.8)
					"night_watch":
						return _indoor("guest_house", "officer_bed_5", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)
					_:
						return _indoor("hq_command", "office_ops_1", "sit_talk", "read_book_2hand", "clipboard", "open_book", hq_door)
			"cmd_ops":
				if phase == "morning_work" or phase == "fleet_return":
					return _outdoor(Vector3(34.0, 2.52, -102.0), PI, "binocular_sweep", "radio_shoulder_check", "binoculars", 1.2)
				if phase == "noon_lunch":
					return _indoor("hq_command", "briefing_3", "eat_meal", "sit_talk", "none", "tea_cup", hq_door)
				if phase == "night_watch":
					return _indoor("guest_house", "officer_bed_6", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)
				return _indoor("hq_command", "office_ops_2", "type_console", "sit_talk", "none", "clipboard", hq_door)
			"hq_c4isr":
				match phase:
					"afternoon_drill":
						return _indoor("aewc_bunker", "aewc_iff_3", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
					"noon_lunch":
						return _indoor("hq_command", "briefing_south_r", "eat_meal", "sit_talk", "none", "tea_cup", hq_door)
					"night_watch":
						return _indoor("guest_house", "officer_bed_8", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)
					_:
						return _indoor("hq_command", "office_c4isr_1", "type_console", "sit_talk", "none", "clipboard", hq_door)
			"hq_duty_off":
				if phase == "noon_lunch":
					return _indoor("hq_command", "briefing_south_l", "eat_meal", "sit_talk", "none", "tea_cup", hq_door)
				return _indoor("hq_command", "briefing_1", "brief_tactical_map", "inspect_sandtable", "none", "none", hq_door)
			"hq_comms":
				return _indoor("hq_command", "hq_radio_slot", "type_console", "sit_talk", "none", "clipboard", hq_door)
			"hq_aide":
				if phase == "dawn_jog":
					return _outdoor(Vector3(4.5, 2.52, -203.5), PI, "sweep_broom", "idle", "broom", 1.8)
				if phase == "hq561_morning":
					# Harbor sailor assisting ship mooring hawser lines along Naval Pier during HQ-571 docking!
					return _outdoor(Vector3(38.0, 2.52, -98.0), PI, "pull_mooring_line", "salute_relax", "none", 0.85)
				if phase == "night_watch":
					return _indoor("aewc_bunker", "aewc_hq_relay_6", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
				return _indoor("hq_command", "hq_aide_slot", "arms_crossed_brief", "patrol_talk", "tea_cup", "clipboard", hq_door)
			"hq_personnel":
				var hq_west_door := Vector3(-14.0, 2.65, -206.6)
				match phase:
					"dawn_jog":
						return _loop_squad_jog(3.7)
					"noon_lunch":
						return _indoor("hq_command", "briefing_west", "eat_meal", "sit_talk", "none", "tea_cup", hq_west_door)
					"night_watch":
						return _indoor("marine_barracks", "bunk_7", "sleep_lie", "sleep_lie", "none", "none", Vector3(196.0, 2.52, -216.6))
					_:
						return _indoor("hq_command", "hq_personnel_slot", "type_console", "sit_talk", "clipboard", "clipboard", hq_west_door)
			_: # cmd_log — Works daytime inside #30 logistics_warehouse & Floor 2 HQ office_log_2!
				match phase:
					"dawn_jog":
						return _indoor("logistics_warehouse", "crate_check_1", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", log_door)
					"flag_ceremony", "morning_work", "hq561_morning":
						return _indoor("logistics_warehouse", "logistics_desk", "type_console", "sit_talk", "clipboard", "clipboard", log_door)
					"afternoon_drill", "fleet_return", "sports_sunset":
						return _indoor("hq_command", "office_log_2", "type_console", "sit_talk", "clipboard", "open_book", hq_door)
					"noon_lunch":
						return _indoor("guest_house", "dining_6", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_hq)
					"cultural_night":
						return _indoor("hq_command", "briefing_guest_1", "sit_talk", "read_book_2hand", "clipboard", "open_book", hq_door)
					_:
						return _indoor("guest_house", "officer_bed_7", "sleep_lie", "sleep_lie", "none", "none", gh_door_hq)

	# 3b. HQ-179 DINH TIEN HOANG FRIGATE OFFICERS (6 Officers — Verified Flagship Trestle, HQ-179 Interior & Guest House!)
	if grp == "hq179":
		var gh_door_f := Vector3(-31.8, 2.52, -172.0)
		var h179_pier := Vector3(383.8, 3.15, 2.8)
		var h179_idx := 0
		match id:
			"hq179_cpt": h179_idx = 0
			"hq179_pol": h179_idx = 1
			"hq179_nav": h179_idx = 2
			"hq179_wpn": h179_idx = 3
			"hq179_eng": h179_idx = 4
			_: h179_idx = 5
		var trestle_spot := Vector3(376.8 + float(h179_idx) * 2.8, 3.15, -1.6 if (h179_idx % 2 == 0) else 2.2)
		match phase:
			"dawn_jog":
				if h179_idx < 3:
					return _loop_squad_jog(3.85)
				return _outdoor(trestle_spot, PI, "inspect_cargo", "patrol_talk", "clipboard", 1.8)
			"flag_ceremony":
				return _plaza_ceremony(12.5 + float(h179_idx % 3) * 2.4, -126.5 + float(h179_idx / 3) * 2.6)
			"morning_work", "hq561_morning":
				if h179_idx == 0:
					return _outdoor(h179_pier, -0.4, "binocular_sweep", "arms_crossed_brief", "binoculars", 1.6)
				elif h179_idx == 1:
					return _indoor("hq_command", "briefing_guest_2", "sit_talk", "read_book_2hand", "clipboard", "open_book", Vector3(0.0, 2.52, -204.5))
				return _outdoor(trestle_spot, -0.5, "inspect_cargo" if h179_idx != 4 else "repair_weld", "patrol_talk", "wrench" if h179_idx == 4 else "clipboard", 1.8)
			"noon_lunch":
				match id:
					"hq179_cpt":
						return _indoor("guest_house", "dining_7", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_f)
					"hq179_pol":
						return _indoor("guest_house", "lounge_4", "drink_tea", "sit_talk", "tea_cup", "clipboard", gh_door_f)
					"hq179_nav":
						return _indoor("hq179_interior", "cic_aesa_1", "type_console", "sit_talk", "none", "clipboard", h179_pier)
					"hq179_wpn":
						return _indoor("hq179_interior", "cic_aesa_2", "type_console", "sit_talk", "none", "clipboard", h179_pier)
					"hq179_eng":
						return _indoor("hq179_interior", "codag_console_eng", "type_console", "sit_talk", "none", "clipboard", h179_pier)
					_:
						return _indoor("hq179_interior", "crew_mess_bench", "read_book_2hand", "sit_talk", "open_book", "tea_cup", h179_pier)
			"afternoon_drill", "fleet_return":
				return _outdoor(trestle_spot, -0.4, "read_tactical_map" if h179_idx < 2 else "inspect_cargo", "radio_shoulder_check", "clipboard", 1.8)
			"sports_sunset":
				if h179_idx == 4 or h179_idx == 5:
					return _outdoor(VBALL_SOUTH_EAST_SPOTS[(h179_idx) % VBALL_SOUTH_EAST_SPOTS.size()], 0.0, "wave", "cheer_clap", "none", 1.4)
				if is_weekend and (h179_idx == 2 or h179_idx == 3):
					var wk_h179_x := -226.4 if h179_idx == 2 else -224.0
					return _outdoor(Vector3(wk_h179_x, 2.52, -190.2), 0.35, "canteen_laugh_pat", "talk_pair", "tea_cup", 1.2)
				return _outdoor(Vector3(-4.0 + float(h179_idx) * 4.0, 2.52, -134.0), 0.0, "talk_pair", "idle", "none", 3.0)
			"cultural_night":
				if id == "hq179_cpt":
					return _indoor("guest_house", "lounge_1", "drink_tea", "sit_talk", "tea_cup", "open_book", gh_door_f)
				elif id == "hq179_pol":
					return _indoor("guest_house", "lounge_2", "drink_tea", "sit_talk", "tea_cup", "open_book", gh_door_f)
				return _outdoor(Vector3(-216.0 - float(h179_idx - 2) * 2.0, 2.52, -193.5), 0.4, "canteen_laugh_pat", "talk_pair", "tea_cup", 1.6)
			_:
				# P1-1: hq179_cpt/pol sleep in guest_house officer_bed_9..10; 4 ship officers man night watch aboard hq179_interior (0 marine_barracks!)
				match id:
					"hq179_cpt":
						return _indoor("guest_house", "officer_bed_9", "sleep_lie", "sleep_lie", "none", "none", gh_door_f)
					"hq179_pol":
						return _indoor("guest_house", "officer_bed_10", "sleep_lie", "sleep_lie", "none", "none", gh_door_f)
					"hq179_nav":
						return _indoor("hq179_interior", "cic_aesa_1", "type_console", "sit_talk", "none", "clipboard", h179_pier)
					"hq179_wpn":
						return _indoor("hq179_interior", "cic_aesa_2", "type_console", "sit_talk", "none", "clipboard", h179_pier)
					"hq179_eng":
						return _indoor("hq179_interior", "codag_console_eng", "type_console", "sit_talk", "none", "clipboard", h179_pier)
					_:
						return _indoor("hq179_interior", "cic_aesa_3", "type_console", "sit_talk", "none", "clipboard", h179_pier)

	# 3c. COAST GUARD CSB 8002 & CSB 8005 OFFICERS (10 Officers — Verified Pier 3 East/West, Guest House, Clinic & Island Life!)
	if grp == "coast_guard":
		var gh_door_cg := Vector3(-31.8, 2.52, -172.0)
		var is_8005 := id.begins_with("csb8005_")
		var pier_base := Vector3(212.5, 2.95, 54.0) if is_8005 else Vector3(223.5, 2.95, 54.0)
		var cg_role := 0
		if id.ends_with("_cpt"):
			cg_role = 0
		elif id.ends_with("_pol"):
			cg_role = 1
		elif id.ends_with("_xo"):
			cg_role = 2
		elif id.ends_with("_rhib"):
			cg_role = 3
		else:
			cg_role = 4 # _med (female QNCN medic)
		# Spread strictly along Pier 3 Z axis (Z in [48.8..59.2]) so every officer stays solidly on Finger Pier 3 concrete!
		var spread_p := Vector3(0.0, 0.0, (float(cg_role) - 2.0) * 2.6)
		match phase:
			"dawn_jog":
				if cg_role == 2 or cg_role == 3:
					return _loop_squad_jog(3.9)
				if is_8005:
					return _outdoor(Vector3(-39.0 + float(cg_role) * 1.4, 2.52, -166.2), PI, "patrol_talk", "talk_pair", "clipboard", 2.0)
				return _outdoor(pier_base + spread_p, PI, "inspect_cargo", "patrol_talk", "clipboard", 1.8)
			"flag_ceremony":
				var fx := (18.0 if is_8005 else -18.0) + float(cg_role - 2) * 2.0
				return _plaza_ceremony(fx, -121.0)
			"morning_work", "hq561_morning":
				if is_8005:
					# V14.0.0 CSB-8005 shore-leave shift: Guest House Forecourt / Plaza / Hospital Forecourt (Utility AI 2.0 free!)
					if cg_role == 4:
						return _outdoor(Vector3(-121.2, 2.48, -161.2), PI, "patrol_talk", "inspect_cargo", "clipboard", 1.8)
					if cg_role == 0 or cg_role == 1:
						return _outdoor(Vector3(-39.5 + float(cg_role) * 3.8, 2.52, -166.0), PI, "talk_pair", "patrol_talk", "clipboard", 2.8)
					return _outdoor(Vector3(-24.0 + float(cg_role - 2) * 4.5, 2.52, -138.0), 0.0, "talk_pair", "idle", "none", 3.0)
				if cg_role == 4 and not is_8005:
					return _outdoor(Vector3(-127.0, 2.48, -161.2), PI, "patrol_talk", "inspect_cargo", "clipboard", 1.8)
				if cg_role == 0:
					return _outdoor(pier_base + Vector3(0.0, 0.0, -2.0), PI, "binocular_sweep", "arms_crossed_brief", "binoculars", 1.6)
				return _outdoor(pier_base + spread_p, PI, "inspect_cargo" if cg_role != 3 else "pull_mooring_line", "radio_shoulder_check", "clipboard" if cg_role != 3 else "none", 1.8)
			"noon_lunch":
				if cg_role == 0:
					return _indoor("guest_house", "dining_9" if is_8005 else "dining_8", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_cg)
				elif cg_role == 1:
					return _canteen_seat(1 if is_8005 else 0)
				elif cg_role == 2:
					return _indoor("marine_barracks", "seat_4" if is_8005 else "seat_3", "eat_meal", "sit_chair", "none", "none", Vector3(196.0, 2.52, -216.6))
				if is_8005:
					if cg_role == 4:
						return _outdoor(Vector3(-121.2, 2.48, -161.2), PI, "patrol_talk", "idle", "clipboard", 1.6)
					return _outdoor(Vector3(-36.5, 2.52, -166.2), PI, "talk_pair", "idle", "tea_cup", 2.2)
				return _outdoor(pier_base + spread_p, PI, "patrol_talk", "idle", "clipboard", 1.6)
			"afternoon_drill", "fleet_return":
				if cg_role == 4 and is_8005:
					return _outdoor(Vector3(-121.2, 2.48, -161.2), PI, "patrol_talk", "inspect_cargo", "clipboard", 1.8)
				if is_8005:
					if cg_role == 0 or cg_role == 1:
						return _outdoor(Vector3(-39.5 + float(cg_role) * 3.8, 2.52, -166.0), PI, "talk_pair", "patrol_talk", "clipboard", 2.8)
					return _outdoor(Vector3(-24.0 + float(cg_role - 2) * 4.5, 2.52, -138.0), 0.0, "talk_pair", "idle", "none", 3.0)
				return _outdoor(pier_base + spread_p, PI, "radio_shoulder_check", "inspect_cargo", "clipboard", 1.8)
			"sports_sunset":
				if cg_role == 3 or cg_role == 4:
					return _outdoor(VBALL_NORTH_SPOTS[(cg_role + (2 if is_8005 else 0)) % VBALL_NORTH_SPOTS.size()], PI, "wave", "cheer_clap", "none", 1.4)
				if is_weekend and cg_role == 2:
					var wk_cg_x := -219.2 if is_8005 else -221.6
					return _outdoor(Vector3(wk_cg_x, 2.52, -190.2), 0.35, "canteen_laugh_pat", "talk_pair", "tea_cup", 1.2)
				return _outdoor(Vector3(-22.0 + float(cg_role) * 4.2 + (14.0 if is_8005 else 0.0), 2.52, -135.5), 0.0, "talk_pair", "idle", "none", 3.0)
			"cultural_night":
				if cg_role == 0:
					return _indoor("guest_house", "lounge_4" if is_8005 else "lounge_3", "drink_tea", "sit_talk", "tea_cup", "open_book", gh_door_cg)
				elif cg_role == 1:
					return _indoor("guest_house", "officer_desk_2" if is_8005 else "officer_desk_1", "read_book_2hand", "sit_talk", "open_book", "clipboard", gh_door_cg)
				return _outdoor(Vector3(-214.0 - float(cg_role) * 1.9, 2.52, -193.0), 0.35, "canteen_laugh_pat", "talk_pair", "tea_cup", 1.6)
			_:
				# P1-1: Capt sleeps officer_bed_11/12, Pol studies officer_desk_1/2, XO & RHIB shore/pier watch, Medics assist medical_clinic (0 marine_barracks!)
				if cg_role == 0:
					return _indoor("guest_house", "officer_bed_12" if is_8005 else "officer_bed_11", "sleep_lie", "sleep_lie", "none", "none", gh_door_cg)
				elif cg_role == 1:
					return _indoor("guest_house", "officer_desk_2" if is_8005 else "officer_desk_1", "read_book_2hand", "sit_talk", "open_book", "clipboard", gh_door_cg)
				elif cg_role == 2:
					if is_8005:
						return _outdoor(Vector3(-37.0, 2.52, -166.5), PI, "patrol_talk", "radio_shoulder_check", "clipboard", 1.6)
					return _outdoor(pier_base + Vector3(0.0, 0.0, -2.0), PI, "patrol_talk", "radio_shoulder_check", "clipboard", 1.6)
				elif cg_role == 3:
					if is_8005:
						return _outdoor(Vector3(-39.5, 2.52, -166.5), PI, "patrol_talk", "radio_shoulder_check", "clipboard", 1.6)
					return _outdoor(pier_base + Vector3(0.0, 0.0, 2.0), PI, "inspect_cargo", "radio_shoulder_check", "clipboard", 1.6)
				else:
					if is_8005:
						return _indoor("medical_clinic", "pharmacy", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", cli_door)
					return _indoor("medical_clinic", "triage_desk", "sit_talk", "read_book_2hand", "clipboard", "open_book", cli_door)

	# 4. AVIATION, 18 AIRCREWS (9 AIRCRAFT), METEO, AIR TERMINAL & MAINLAND PORT / TERMINAL
	if grp == "aviation":
		var air_term_door := _get_door_return_pos("air_terminal")
		var gh_door_av := Vector3(-31.8, 2.52, -172.0)
		var bar_door_av := Vector3(-146.0, 2.65, -261.8)
		var aewc_door_av := _get_door_return_pos("aewc_bunker")
		var h179_pier_av := Vector3(383.8, 3.15, 2.8)
		var is_terminal_day := (phase != "dawn_jog" and phase != "cultural_night" and phase != "night_watch")
		if id.begins_with("pil_"):
			var vid_p := npc.assigned_vehicle_id
			var stand_pt: Vector3 = VEHICLE_BOARDING_POINTS.get(vid_p, Vector3(84.0, 2.52, -284.0)) as Vector3
			var is_copilot := id.ends_with("_2")
			var stand_ofs := Vector3(1.8 if is_copilot else -1.8, 0.0, 1.4 if is_copilot else -0.6)
			if vid_p == "ka27pl":
				stand_ofs = Vector3(2.0 if is_copilot else -2.0, 0.0, -1.6)
			elif vid_p == "csb_sar":
				stand_ofs = Vector3(0.0, 0.0, 4.5 if is_copilot else -4.5)
			var p_hash := absi(id.hash())
			var c295_rush_pil := _is_c295m_terminal_rush() and eff_hr >= 6.0 and eff_hr < 18.5
			var deleg_pil := _is_delegation_active()
			match phase:
				"dawn_jog":
					if is_copilot:
						return _loop_squad_jog(4.0)
					return _outdoor(stand_pt + stand_ofs, 0.0, "inspect_cargo", "radio_shoulder_check", "clipboard", 1.8)
				"flag_ceremony":
					if p_hash % 2 == 0:
						return _plaza_ceremony(-24.0 + float(p_hash % 6) * 2.2, -120.0 - float((p_hash / 6) % 2) * 2.5)
					return _outdoor(stand_pt + stand_ofs, 0.0, "inspect_cargo", "arms_crossed_brief", "clipboard", 1.8)
				"morning_work":
					# P1-1: Cap air_terminal <= 4 slots total (met_2 + term_2 + vis_2 + max 1 pilot when not c295_rush!)
					if id == "pil_c295m_1" and (not c295_rush_pil or deleg_pil):
						return _indoor("air_terminal", "terminal_wait_2", "read_book_2hand", "sit_talk", "clipboard", "open_book", air_term_door)
					if id == "pil_casa_1":
						return _outdoor(Vector3(74.5, 2.52, -256.5), PI, "read_tactical_map", "patrol_talk", "clipboard", 1.6)
					return _outdoor(stand_pt + stand_ofs, 0.0, "inspect_cargo", "read_tactical_map", "clipboard", 1.8)
				"hq561_morning":
					if id == "pil_casa_1" and (not c295_rush_pil or deleg_pil):
						return _indoor("air_terminal", "terminal_wait_2", "read_book_2hand", "sit_talk", "clipboard", "open_book", air_term_door)
					if id == "pil_c295m_1":
						return _outdoor(Vector3(77.5, 2.52, -256.5), PI, "read_tactical_map", "patrol_talk", "clipboard", 1.6)
					return _outdoor(stand_pt + stand_ofs, 0.0, "inspect_cargo", "read_tactical_map", "clipboard", 1.8)
				"noon_lunch":
					# P1-1: Deterministic 1-to-1 lunch spread across Guest House (dining_10), UAV Barracks (4 unique slots), Canteen (7 seats), HQ Command (2), HQ-179 (2), Apron (2)!
					match id:
						"pil_su30_8581_1":
							return _indoor("guest_house", "dining_10", "eat_meal", "sit_talk", "none", "tea_cup", gh_door_av)
						"pil_ec225_2":
							return _indoor("uav_barracks", "uav_tea_2", "drink_tea", "sit_talk", "tea_cup", "tea_cup", bar_door_av)
						"pil_vn8618_2":
							return _indoor("uav_barracks", "uav_board_inspect", "arms_crossed_brief", "patrol_talk", "clipboard", "clipboard", bar_door_av)
						"pil_su30_8581_2":
							return _indoor("uav_barracks", "uav_bunk_1", "sleep_lie", "sleep_lie", "none", "none", bar_door_av)
						"pil_su30_8582_2":
							return _indoor("uav_barracks", "uav_bunk_2", "sleep_lie", "sleep_lie", "none", "none", bar_door_av)
						"pil_ec225_1":
							return _canteen_seat(2)
						"pil_vn8618_1":
							return _canteen_seat(3)
						"pil_su30_8582_1":
							return _canteen_seat(5)
						"pil_c295m_1":
							return _canteen_seat(6)
						"pil_aewc_1":
							return _canteen_seat(7)
						"pil_casa_1":
							return _canteen_seat(8)
						"pil_csbsar_1":
							return _canteen_seat(9)
						"pil_aewc_2":
							return _indoor("hq_command", "briefing_2", "eat_meal", "sit_talk", "none", "tea_cup", Vector3(0.0, 2.52, -204.5))
						"pil_c295m_2":
							return _indoor("hq_command", "briefing_guest_2", "eat_meal", "sit_talk", "none", "tea_cup", Vector3(0.0, 2.52, -204.5))
						"pil_ka27_1":
							return _indoor("hq179_interior", "cic_aesa_3", "sit_talk", "read_book_2hand", "clipboard", "open_book", h179_pier_av)
						"pil_ka27_2":
							return _indoor("hq179_interior", "cic_aesa_4", "sit_talk", "read_book_2hand", "clipboard", "open_book", h179_pier_av)
						_:
							return _outdoor(stand_pt + stand_ofs, 0.0, "patrol_talk", "idle", "clipboard", 1.6)
				"afternoon_drill", "fleet_return":
					return _outdoor(stand_pt + stand_ofs, 0.0, "read_tactical_map" if not is_copilot else "inspect_cargo", "radio_shoulder_check", "clipboard", 1.8)
				"sports_sunset":
					if is_copilot and (p_hash % 2 == 0):
						return _outdoor(VBALL_EAST_PROMENADE_SPOTS[p_hash % VBALL_EAST_PROMENADE_SPOTS.size()], PI * 0.5, "wave", "cheer_clap", "none", 1.4)
					return _outdoor(Vector3(10.0 + float(p_hash % 8) * 3.5, 2.52, -133.0), 0.0, "talk_pair", "idle", "none", 3.0)
				"cultural_night":
					# P1-1: Spread evenly across officer_desk_3..4 & delegation_1..4 (when delegation not active) + lively Evening Hub!
					match id:
						"pil_su30_8581_1":
							return _indoor("guest_house", "officer_desk_3", "read_book_2hand", "sit_talk", "open_book", "clipboard", gh_door_av)
						"pil_aewc_1":
							return _indoor("guest_house", "officer_desk_4", "read_book_2hand", "sit_talk", "open_book", "clipboard", gh_door_av)
						"pil_ec225_1":
							if not deleg_pil:
								return _indoor("guest_house", "delegation_1", "sit_talk", "drink_tea", "tea_cup", "open_book", gh_door_av)
						"pil_vn8618_1":
							if not deleg_pil:
								return _indoor("guest_house", "delegation_2", "sit_talk", "drink_tea", "tea_cup", "open_book", gh_door_av)
						"pil_c295m_1":
							if not deleg_pil:
								return _indoor("guest_house", "delegation_3", "sit_talk", "drink_tea", "tea_cup", "open_book", gh_door_av)
						"pil_casa_1":
							if not deleg_pil:
								return _indoor("guest_house", "delegation_4", "sit_talk", "drink_tea", "tea_cup", "open_book", gh_door_av)
					return _outdoor(Vector3(-221.5 + float(p_hash % 5) * 1.8, 2.52, -193.8), 0.3, "canteen_laugh_pat", "talk_pair", "tea_cup", 1.6)
				_:
					# P1-1: Exactly 2 pilots fill uav_bunk_5..6 (6/6 bunks); others distribute cleanly to Guest House, AEW&C, Air Terminal, HQ-179 & 24/7 QRA/SAR flightline watch!
					match id:
						"pil_su30_8581_2":
							return _indoor("uav_barracks", "uav_bunk_5", "sleep_lie", "sleep_lie", "none", "none", bar_door_av)
						"pil_su30_8582_2":
							return _indoor("uav_barracks", "uav_bunk_6", "sleep_lie", "sleep_lie", "none", "none", bar_door_av)
						"pil_su30_8581_1":
							return _indoor("guest_house", "officer_desk_3", "read_book_2hand", "sit_talk", "open_book", "clipboard", gh_door_av)
						"pil_aewc_1":
							return _indoor("guest_house", "lounge_4", "read_book_2hand", "sit_talk", "open_book", "tea_cup", gh_door_av)
						"pil_aewc_2":
							return _indoor("aewc_bunker", "aewc_link_1", "type_console", "sit_talk", "none", "clipboard", aewc_door_av)
						"pil_c295m_2":
							return _indoor("aewc_bunker", "aewc_iff_3", "type_console", "sit_talk", "none", "clipboard", aewc_door_av)
						"pil_c295m_1":
							return _indoor("air_terminal", "terminal_wait_1", "read_book_2hand", "sit_talk", "clipboard", "open_book", air_term_door)
						"pil_casa_1":
							return _indoor("air_terminal", "terminal_wait_2", "read_book_2hand", "sit_talk", "clipboard", "open_book", air_term_door)
						"pil_ka27_1":
							return _indoor("hq179_interior", "cic_aesa_4", "type_console", "sit_talk", "none", "clipboard", h179_pier_av)
						"pil_ka27_2":
							return _indoor("hq179_interior", "crew_mess_bench", "read_book_2hand", "sit_talk", "open_book", "clipboard", h179_pier_av)
						_:
							return _outdoor(stand_pt + stand_ofs, 0.0, "inspect_cargo", "radio_shoulder_check", "clipboard", 1.6)
		match id:
			"av_1":
				# 24/7 Airspace & Dual-Use ATC 09/27 Liaison Officer inside aewc_bunker (aewc_atc_5)!
				return _indoor("aewc_bunker", "aewc_atc_5", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
			"av_2":
				# Multi-aircraft maintenance + Floodlit Volleyball (16:30-19:30) + Open-Air Canteen (19:30-21:00)!
				if is_vball_hours:
					return _vball(1, 4)
				if is_evening_hub:
					return _outdoor(Vector3(-223.8, 2.52, -206.2), 0.35, "canteen_laugh_pat", "talk_pair", "none", 1.8)
				match phase:
					"dawn_jog": return _loop_squad_jog(4.0)
					"flag_ceremony": return _plaza_ceremony(2.5, -132.0)
					"morning_work":
						return _outdoor(Vector3(82.0, 2.585, -298.5), -PI * 0.5, "repair_weld", "examine_med", "wrench", 1.6)
					"hq561_morning":
						return _outdoor(Vector3(8.0, 2.57, -288.0), -0.90, "repair_weld", "examine_med", "wrench", 1.8)
					"noon_lunch":
						return _indoor("marine_barracks", "seat_6", "eat_meal", "sit_chair", "none", "none", Vector3(196.0, 2.52, -216.6))
					"afternoon_drill":
						return _outdoor(Vector3(134.0, 2.585, -292.0), -PI * 0.5, "repair_weld", "examine_med", "wrench", 1.6)
					"fleet_return":
						return _outdoor(Vector3(82.0, 2.585, -298.5), -PI * 0.5, "inspect_cargo", "repair_weld", "wrench", 1.6)
					"sports_sunset":
						return _outdoor(Vector3(-223.8, 2.52, -206.2), 0.35, "talk_pair", "wave", "tea_cup", 1.8)
					"cultural_night":
						return _outdoor(Vector3(8.0, 2.57, -288.0), -0.90, "inspect_cargo", "patrol_talk", "clipboard", 1.8)
					_:
						return _indoor("marine_barracks", "bunk_11", "sleep_lie", "sleep_lie", "none", "none", Vector3(196.0, 2.52, -216.6))
			"met_1":
				if phase == "night_watch":
					return _indoor("meteo_station", "meteo_barograph", "sit_chair", "read_book", "clipboard", "none", Vector3(-174.0, 2.52, -250.4))
				return _indoor("meteo_station", "meteo_barograph", "type_console", "read_book", "clipboard", "clipboard", Vector3(-174.0, 2.52, -250.4))
			"met_2":
				if is_terminal_day:
					return _indoor("air_terminal", "terminal_checkin_mil", "type_console", "sit_talk", "clipboard", "clipboard", air_term_door)
				if eff_hr >= 19.5 and eff_hr < 21.0:
					return _outdoor(Vector3(-221.8, 2.52, -206.2), 0.25, "talk_pair", "wave", "tea_cup", 1.8)
				if phase == "night_watch":
					return _indoor("meteo_station", "meteo_radio", "type_console", "sit_talk", "clipboard", "none", Vector3(-174.0, 2.52, -250.4))
				return _indoor("meteo_station", "meteo_radio", "type_console", "sit_talk", "clipboard", "none", Vector3(-174.0, 2.52, -250.4))
			"term_1":
				# MainlandPort Daytime Life: Ticket Kiosk (-19.2,-42.5), Terminal Forecourt & Ticket Desk + Evening Hub!
				if eff_hr >= 18.5 and eff_hr < 21.0:
					return _outdoor(Vector3(-216.0, 2.52, -206.2), 0.4, "talk_pair", "wave", "tea_cup", 1.8)
				match phase:
					"morning_work":
						return _outdoor(Vector3(-21.8, 2.85, -42.5), -PI * 0.5, "patrol_talk", "wave", "clipboard", 1.5)
					"hq561_morning":
						return _outdoor(Vector3(-56.0, 2.85, -34.2), PI, "wave", "talk_pair", "clipboard", 2.4)
					"fleet_return":
						return _outdoor(Vector3(-21.8, 2.85, -42.5), -PI * 0.5, "wave", "talk_pair", "clipboard", 1.8)
					"night_watch":
						return _indoor("guest_house", "reception", "sit_chair", "read_book", "clipboard", "none", Vector3(-31.8, 2.52, -172.0))
					_:
						return _indoor("mainland_terminal", "ticket_desk", "type_console", "sit_talk", "clipboard", "clipboard", Vector3(-56.0, 2.85, -36.0))
			_: # term_2 postal & air-cargo check-in clerk (staffs air_terminal daytime + joins Evening Canteen 18:30-21:00!)
				if is_terminal_day:
					return _indoor("air_terminal", "terminal_checkin_civ", "type_console", "sit_talk", "clipboard", "mail_stamp", air_term_door)
				if eff_hr >= 18.5 and eff_hr < 21.0:
					return _outdoor(Vector3(-214.2, 2.52, -206.2), 0.5, "talk_pair", "wave", "tea_cup", 1.8)
				if phase == "night_watch":
					return _indoor("mainland_terminal", "postal_sort", "sort_mail", "patrol_talk", "mail_stamp", "clipboard", Vector3(-56.0, 2.85, -36.0))
				return _indoor("mainland_terminal", "postal_sort", "sort_mail", "patrol_talk", "mail_stamp", "clipboard", Vector3(-56.0, 2.85, -36.0))

	# 5. MAINLAND VISITORS (4 Guests — MainlandPort Waiting Pavilion / Ticket Kiosk / Map Board / Air Terminal + Evening Hub!)
	if grp == "visitor":
		var v_idx := int(id.trim_prefix("vis_")) - 1 # 0..3
		var air_term_door_v := _get_door_return_pos("air_terminal")
		var c295_rush := _is_c295m_terminal_rush() and eff_hr >= 6.0 and eff_hr < 18.5
		if c295_rush:
			if v_idx == 0:
				return _indoor("air_terminal", "terminal_wait_1", "sit_chair", "sit_talk", "clipboard", "book", air_term_door_v)
			elif v_idx == 1:
				return _indoor("air_terminal", "terminal_wait_2", "sit_chair", "sit_talk", "book", "none", air_term_door_v)
			elif v_idx == 2:
				return _indoor("guest_house", "reception", "sit_chair", "sit_talk", "clipboard", "none", Vector3(-31.8, 2.52, -172.0))
			elif v_idx == 3:
				return _indoor("guest_house", "lounge_3", "drink_tea", "sit_talk", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
		if eff_hr >= 18.5 and eff_hr < 21.0:
			if v_idx == 1 and allow_normal_lib_eve:
				return _indoor("library_hall", "stage_singer", "sing", "talk_pair", "none", "none", lib_door)
			elif v_idx == 0 and allow_normal_lib_eve:
				return _indoor("library_hall", "audience_3", "sit_chair", "sit_talk", "clipboard", "none", lib_door)
			elif v_idx == 2:
				return _outdoor(Vector3(-220.4, 2.52, -193.2), 0.35, "canteen_laugh_pat", "talk_pair", "none", 1.8)
			return _outdoor(Vector3(-222.5, 2.52, -193.2), 0.25, "canteen_laugh_pat", "wave", "none", 1.8)
		match phase:
			"dawn_jog", "flag_ceremony":
				if v_idx < 2:
					return _plaza_ceremony(-12.0 + float(v_idx) * 2.6, -129.0)
				elif v_idx == 2:
					return _indoor("guest_house", "reception", "sit_chair", "sit_talk", "clipboard", "none", Vector3(-31.8, 2.52, -172.0))
				return _indoor("guest_house", "lounge_1", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
			"morning_work":
				if v_idx == 0:
					return _outdoor(Vector3(-38.6, 2.85, -34.8), 0.24, "examine_med", "talk_pair", "clipboard", 1.6)
				elif v_idx == 1:
					return _indoor("air_terminal", "terminal_wait_1", "sit_chair", "sit_idle_relaxed", "book", "none", air_term_door_v)
				elif v_idx == 2:
					return _indoor("guest_house", "reception", "sit_chair", "read_book", "book", "book", Vector3(-31.8, 2.52, -172.0))
				return _outdoor(Vector3(-49.5, 2.85, -34.6), 0.0, "examine_med", "talk_pair", "none", 1.6)
			"hq561_morning":
				if v_idx == 0:
					# Photojournalist capturing souvenir moment by Sovereignty Monument!
					return _outdoor(Vector3(-8.4, 2.52, -135.5), -1.85, "monument_selfie", "photo_pose", "smartphone", 1.4)
				elif v_idx == 1:
					return _outdoor(Vector3(-33.8, 2.85, -40.8), PI, "wave", "talk_pair", "none", 1.8)
				elif v_idx == 2:
					return _indoor("air_terminal", "terminal_wait_1", "sit_chair", "sit_idle_relaxed", "clipboard", "none", air_term_door_v)
				# Delegation visitor offering reverent incense bow at Chua Truong Sa Lon!
				return _outdoor(Vector3(110.5, 2.48, -185.0), 0.0, "incense_bow", "meditate_pray", "none", 0.6)
			"noon_lunch":
				if v_idx == 0:
					return _indoor("guest_house", "lounge_1", "drink_tea", "sit_talk", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
				elif v_idx == 1:
					return _indoor("guest_house", "lounge_2", "drink_tea", "sit_talk", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
				elif v_idx == 2:
					return _outdoor(Vector3(-34.0, 2.85, -40.8), PI, "hand_fan_heat", "talk_pair", "none", 1.4)
				return _indoor("guest_house", "lounge_3", "drink_tea", "sit_talk", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
			"afternoon_drill":
				if v_idx == 0:
					return _indoor("guest_house", "reception", "sit_chair", "sit_talk", "clipboard", "none", Vector3(-31.8, 2.52, -172.0))
				elif v_idx == 1:
					return _indoor("air_terminal", "terminal_wait_1", "sit_chair", "sit_idle_relaxed", "book", "none", air_term_door_v)
				elif v_idx == 2:
					var vis_aft_act := "hand_fan_heat" if eff_hr < 14.0 else "talk_pair"
					return _outdoor(Vector3(-23.2, 2.85, -39.6), 0.0, vis_aft_act, "idle", "none", 1.5)
				return _indoor("guest_house", "lounge_1", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
			"fleet_return":
				if v_idx == 0:
					return _outdoor(Vector3(-32.5, 2.85, -40.8), PI, "talk_pair", "wave", "clipboard", 1.8)
				elif v_idx == 1:
					return _outdoor(Vector3(-38.4, 2.85, -34.6), 0.24, "talk_pair", "wave", "none", 1.8)
				elif v_idx == 2:
					return _outdoor(Vector3(-8.4, 2.52, -134.0), -2.05, "monument_selfie", "photo_pose", "smartphone", 1.2)
				return _outdoor(Vector3(-57.8, 2.85, -33.4), 0.15, "wave", "talk_pair", "none", 2.0)
			"sports_sunset":
				if v_idx == 0:
					return _outdoor(VBALL_EAST_PROMENADE_SPOTS[2], PI * 0.5, "wave", "cheer_clap", "clipboard", 1.2)
				elif v_idx == 1:
					return _outdoor(VBALL_EAST_PROMENADE_SPOTS[3], PI * 0.5, "wave", "cheer_clap", "none", 1.2)
				elif v_idx == 2:
					return _indoor("guest_house", "reception", "sit_chair", "sit_idle_relaxed", "none", "none", Vector3(-31.8, 2.52, -172.0))
				# Golden-hour souvenir selfie by Sovereignty Monument!
				return _outdoor(Vector3(8.4, 2.52, -134.0), 2.05, "monument_selfie", "photo_pose", "smartphone", 1.2)
			"cultural_night":
				if v_idx == 1 and allow_normal_lib_eve:
					return _indoor("library_hall", "stage_singer", "sing", "talk_pair", "none", "none", lib_door)
				elif v_idx == 0 and allow_normal_lib_eve:
					return _indoor("library_hall", "audience_3", "sit_chair", "sit_talk", "clipboard", "none", lib_door)
				elif v_idx == 2:
					return _indoor("guest_house", "reception", "sit_chair", "sit_talk", "none", "none", Vector3(-31.8, 2.52, -172.0))
				return _indoor("guest_house", "dining_1", "drink_tea", "sit_talk", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
			_:
				# P1-1: Mainland visitors NEVER overlap officer_bed_1..12 (vis_1 -> vip_bed_1, vis_2..4 -> lounge_1..3)!
				if v_idx == 0:
					return _indoor("guest_house", "vip_bed_1", "sleep_lie", "sleep_lie", "none", "none", Vector3(-31.8, 2.52, -172.0))
				elif v_idx == 1:
					return _indoor("guest_house", "lounge_1", "sit_chair", "drink_tea", "none", "tea_cup", Vector3(-31.8, 2.52, -172.0))
				elif v_idx == 2:
					return _indoor("guest_house", "lounge_2", "sit_chair", "drink_tea", "tea_cup", "none", Vector3(-31.8, 2.52, -172.0))
				return _indoor("guest_house", "lounge_3", "sit_chair", "drink_tea", "tea_cup", "none", Vector3(-31.8, 2.52, -172.0))

	# 6. 8 FISHING LOCK FISHERMEN (Ngu dan Au Tau — 0 indoor town_cafe, outdoor Open-Air Canteen & Evening Hub!)
	if grp == "fisherman":
		var f_idx := int(id.trim_prefix("fish_")) - 1 # 0..7
		if eff_hr >= 16.5 and eff_hr < 18.5:
			if f_idx == 0 and allow_normal_vball:
				return _vball(1, 5)
			elif f_idx == 1:
				return _canteen_seat(0)
			elif f_idx == 2:
				return _canteen_seat(1)
			return _outdoor(Vector3(-196.0 + float(f_idx - 3) * 6.5, 2.65, -132.0), 0.0, "talk_pair", "idle", "none", 3.5)
		if eff_hr >= 18.5 and eff_hr < 19.5:
			if f_idx == 0 and allow_normal_vball:
				return _vball(1, 5)
			elif f_idx == 1:
				return _outdoor(VBALL_EAST_PROMENADE_SPOTS[0], PI * 0.5, "wave", "talk_pair", "none", 1.2)
			elif f_idx == 2:
				return _outdoor(VBALL_EAST_PROMENADE_SPOTS[1], PI * 0.5, "wave", "talk_pair", "none", 1.2)
			elif f_idx == 3:
				return _outdoor(Vector3(-215.5, 2.52, -193.2), 0.35, "canteen_laugh_pat", "talk_pair", "none", 1.8)
			elif f_idx == 5:
				return _outdoor(Vector3(-217.8, 2.52, -193.2), 0.25, "canteen_laugh_pat", "wave", "none", 1.8)
			return _outdoor(Vector3(-188.0 + float(f_idx) * 3.8, 2.65, -130.0), 0.0, "idle", "talk_pair", "none", 3.0)
		if eff_hr >= 19.5 and eff_hr < 21.0:
			if f_idx == 0:
				return _canteen_seat(9)
			elif f_idx == 1:
				if eff_hr >= 19.75 and allow_normal_lib_eve:
					return _indoor("library_hall", "audience_2", "sit_chair", "sit_talk", "none", "none", lib_door)
				return _outdoor(Vector3(-213.8, 2.52, -193.2), 0.35, "canteen_laugh_pat", "talk_pair", "none", 1.8)
			elif f_idx == 2:
				return _outdoor(Vector3(-215.0, 2.52, -193.2), 0.35, "talk_pair", "canteen_laugh_pat", "none", 1.8)
			elif f_idx == 3:
				return _outdoor(Vector3(-217.2, 2.52, -193.2), 0.25, "canteen_laugh_pat", "wave", "none", 1.8)
			elif f_idx == 4:
				return _outdoor(Vector3(-219.4, 2.52, -193.2), 0.25, "talk_pair", "canteen_laugh_pat", "none", 1.8)
			elif f_idx == 5:
				return _outdoor(Vector3(-221.6, 2.52, -193.2), 0.25, "canteen_laugh_pat", "wave", "none", 1.8)
			return _outdoor(Vector3(-188.0 + float(f_idx) * 3.8, 2.65, -130.0), 0.0, "idle", "talk_pair", "none", 3.0)
		match phase:
			"dawn_jog":
				if f_idx == 3 or f_idx == 5 or f_idx == 7:
					return _outdoor(Vector3(-214.0 + float(f_idx) * 7.2, 2.65, -124.5), PI, "fish_cast_reel", "idle", "fishing_rod", 0.6)
				if f_idx == 4:
					return _outdoor(Vector3(-192.0, 2.65, -124.5), PI, "pull_mooring_line", "sort_fish", "none", 0.9)
				return _outdoor(Vector3(-214.0 + float(f_idx) * 7.2, 2.65, -124.5), PI, "sort_fish" if f_idx % 2 == 0 else "patrol_talk", "idle", "fish_tray", 3.2)
			"flag_ceremony", "morning_work", "hq561_morning", "noon_lunch", "afternoon_drill":
				if f_idx < 5:
					return {"mode": "offshore", "pos": Vector3(-210.0, 2.65, -124.0), "activity": "idle", "prop": "none"}
				elif f_idx == 5:
					return _indoor("seafood_house", "crate_sort", "sort_fish", "patrol_talk", "fish_tray", "fish_tray", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 6:
					if phase == "morning_work" or phase == "hq561_morning":
						return _outdoor(Vector3(-196.0, 2.65, -125.0), PI, "mend_fishing_net", "talk_pair", "none", 0.8)
					return _canteen_seat(4)
				else:
					return _outdoor(Vector3(-184.0, 2.65, -125.0), PI, "mend_fishing_net", "repair_weld", "none", 1.2)
			"fleet_return":
				if f_idx == 0:
					return _indoor("seafood_house", "weigh_station", "sort_fish", "patrol_talk", "fish_tray", "clipboard", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 1:
					return _indoor("seafood_house", "crate_sort", "sort_fish", "idle", "fish_tray", "fish_tray", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 2:
					return _indoor("seafood_house", "fisherman_chat", "sit_talk", "sit_idle_relaxed", "tea_cup", "tea_cup", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 3:
					return _outdoor(Vector3(-204.0, 2.65, -124.5), PI, "mend_fishing_net", "talk_pair", "none", 0.8)
				elif f_idx == 4:
					return _outdoor(Vector3(-196.0, 2.65, -124.5), PI, "pull_mooring_line", "patrol_talk", "none", 0.9)
				elif f_idx == 5:
					return _outdoor(Vector3(-190.0, 2.65, -124.5), PI, "fish_cast_reel", "patrol_talk", "fishing_rod", 0.6)
				return _outdoor(Vector3(-208.0 + float(f_idx - 3) * 9.0, 2.65, -124.5), 0.0, "patrol_talk", "sort_fish", "fish_tray", 3.5)
			"sports_sunset", "cultural_night":
				if f_idx == 6 or f_idx == 7:
					return _outdoor(Vector3(-188.0 + float(f_idx) * 3.8, 2.65, -124.5), PI, "fish_cast_reel", "talk_pair", "fishing_rod", 0.6)
				return _outdoor(Vector3(-188.0 + float(f_idx) * 3.8, 2.65, -130.0), 0.0, "idle", "talk_pair", "none", 3.0)
			_:
				if f_idx == 0:
					return _indoor("seafood_house", "fisherman_chat", "sit_chair", "drink_tea", "none", "tea_cup", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 1:
					return _indoor("seafood_house", "desk_log", "patrol_talk", "idle", "clipboard", "tea_cup", Vector3(-174.0, 2.65, -120.2))
				return {"mode": "offshore", "pos": Vector3(-190.0, 2.65, -124.0), "activity": "sleep_lie", "prop": "none"}

	# 7. PUBLIC SERVICES: 24H LIVING HOSPITAL (5 STAFF), DUAL-WING SCHOOL (12), CULTURAL HALL & OPEN-AIR CANTEEN
	if grp == "medical":
		match id:
			"med_doc":
				if phase == "night_watch":
					return _indoor("medical_clinic", "ward_check_1", "doctor_exam", "patrol_talk", "stethoscope", "clipboard", cli_door)
				return _indoor("medical_clinic", "doctor_desk", "sit_talk", "read_book_2hand", "stethoscope", "clipboard", cli_door)
			"med_doc_2":
				if phase == "night_watch":
					return _indoor("medical_clinic", "doctor_desk", "read_book_2hand", "sit_talk", "clipboard", "stethoscope", cli_door)
				elif phase == "hq561_morning" or phase == "noon_lunch" or phase == "fleet_return":
					return _indoor("medical_clinic", "ward_check_2", "doctor_exam", "patrol_talk", "stethoscope", "clipboard", cli_door)
				return _indoor("medical_clinic", "ultrasound_op", "doctor_exam", "patrol_talk", "stethoscope", "clipboard", cli_door)
			"med_nurse":
				if phase == "night_watch":
					return _indoor("medical_clinic", "ward_check_2", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", cli_door)
				elif phase == "afternoon_drill" or phase == "sports_sunset":
					return _indoor("medical_clinic", "cabinet_check", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", cli_door)
				return _indoor("medical_clinic", "pharmacy", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", cli_door)
			"med_nurse_2":
				if phase == "night_watch" or phase == "hq561_morning" or phase == "fleet_return" or phase == "cultural_night":
					return _indoor("medical_clinic", "iv_check", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", cli_door)
				return _indoor("medical_clinic", "triage_desk", "sit_talk", "read_book_2hand", "clipboard", "open_book", cli_door)
			_: # med_medic - daytime duty at exterior MEDEVAC ambulance canopy (-121.0, -158.25), night backup inside clinic!
				if eff_hr >= 6.25 and eff_hr < 18.25:
					return _outdoor(Vector3(-121.0, 2.48, -158.25), PI, "inspect_cargo", "patrol_talk", "clipboard", 1.6)
				return _indoor("medical_clinic", "stretcher_prep", "inspect_cargo", "patrol_talk", "clipboard", "clipboard", cli_door)

	if grp == "school":
		if id == "sch_teacher":
			var t1_door := _get_door_return_pos("civilian_house_2")
			if eff_hr >= 16.5 and eff_hr < 18.5:
				return _canteen_seat(8)
			if eff_hr >= 18.5 and eff_hr < 21.0:
				if allow_normal_lib_eve:
					return _indoor("library_hall", "reading_table", "read_book_2hand", "sit_talk", "open_book", "open_book", lib_door)
				return _outdoor(Vector3(-216.8, 2.52, -206.2), 0.35, "talk_pair", "wave", "tea_cup", 1.4)
			match phase:
				"dawn_jog": return _outdoor(Vector3(-142.0, 2.52, -226.4), 0.0, "idle", "patrol_talk", "book", 2.2)
				"flag_ceremony": return _plaza_ceremony(-16.0, -136.0)
				"morning_work":
					if is_weekend:
						return _outdoor(Vector3(-83.0, 2.48, -173.4), -PI * 0.5, "market_bargain", "talk_pair", "none", 1.2)
					return _indoor("school", "teacher", "chalk_teach", "talk_pair", "chalk", "open_book", sch_door)
				"hq561_morning":
					if is_weekend:
						return _outdoor(Vector3(99.5, 2.48, -186.0), 0.0, "patrol_talk", "talk_pair", "open_book", 1.8)
					return _indoor("school", "teacher", "chalk_teach", "talk_pair", "chalk", "open_book", sch_door)
				"noon_lunch": return _indoor("civilian_house_2", "watch_tv", "sit_talk", "drink_tea", "tea_cup", "none", t1_door)
				"afternoon_drill", "fleet_return":
					if is_weekend:
						return _outdoor(Vector3(-42.0, 2.52, -112.5), PI, "talk_pair", "idle", "open_book", 2.0)
					return _indoor("school", "teacher", "chalk_teach", "patrol_talk", "chalk", "open_book", sch_door)
				"sports_sunset":
					return _outdoor(Vector3(-140.0, 2.52, -222.0), 0.0, "talk_pair", "wave", "book", 2.5)
				"cultural_night":
					return _indoor("civilian_house_2", "sofa_tea", "read_book_2hand", "sit_talk", "open_book", "tea_cup", t1_door)
				_: return _indoor("civilian_house_2", "bookcase_browse", "patrol_talk", "idle", "open_book", "book", t1_door)

		elif id == "sch_teacher_2":
			var t2_door := _get_door_return_pos("civilian_house_7")
			if eff_hr >= 16.5 and eff_hr < 18.5:
				return _canteen_seat(9)
			if eff_hr >= 18.5 and eff_hr < 19.5:
				return _outdoor(VBALL_EAST_PROMENADE_SPOTS[3], PI * 0.5, "wave", "talk_pair", "none", 1.1)
			if eff_hr >= 19.75 and eff_hr < 21.0:
				if allow_normal_lib_eve:
					return _indoor("library_hall", "bookshelf_browse", "patrol_talk", "idle", "open_book", "book", lib_door)
				return _outdoor(Vector3(-216.2, 2.52, -206.2), 0.35, "talk_pair", "wave", "tea_cup", 1.4)
			if eff_hr >= 19.5 and eff_hr < 19.75:
				return _outdoor(Vector3(-216.2, 2.52, -206.2), 0.35, "talk_pair", "wave", "tea_cup", 1.4)
			match phase:
				"dawn_jog": return _outdoor(Vector3(-145.5, 2.52, -226.4), 0.0, "idle", "patrol_talk", "book", 2.0)
				"flag_ceremony": return _plaza_ceremony(-13.8, -136.0)
				"morning_work":
					if is_weekend:
						return _canteen_seat(6)
					return _indoor("school", "ms_teacher", "chalk_teach", "talk_pair", "chalk", "open_book", sch_door)
				"hq561_morning":
					if is_weekend:
						return _outdoor(Vector3(102.5, 2.48, -186.0), 0.0, "talk_pair", "wave", "tea_cup", 1.8)
					return _indoor("school", "ms_teacher", "chalk_teach", "talk_pair", "chalk", "open_book", sch_door)
				"noon_lunch": return _indoor("civilian_house_7", "eat_dinner", "eat_meal", "sit_talk", "none", "none", t2_door)
				"afternoon_drill", "fleet_return":
					if is_weekend:
						return _outdoor(Vector3(-38.0, 2.52, -112.5), PI, "talk_pair", "wave", "book", 2.0)
					return _indoor("school", "ms_teacher", "chalk_teach", "patrol_talk", "chalk", "open_book", sch_door)
				"sports_sunset":
					return _outdoor(Vector3(-145.0, 2.52, -222.0), 0.0, "talk_pair", "wave", "book", 2.5)
				_: return _indoor("civilian_house_7", "sofa_tea", "read_book_2hand", "sit_talk", "open_book", "tea_cup", t2_door)

		elif id.begins_with("mstu_"):
			# 4 Middle School Students (`mstu_1..4` -> `civilian_house_7..10` & `school` `ms_desk_2..5`)
			var ms_num := clampi(int(id.trim_prefix("mstu_")), 1, 4)
			var ms_house := "civilian_house_%d" % (6 + ms_num)
			var ms_door := _get_door_return_pos(ms_house)
			if eff_hr >= 15.5 and eff_hr < 16.5:
				if ms_num == 2:
					return _outdoor(VEG_GARDEN_WORK_SPOTS[4], PI, "water_garden", "talk_pair", "watering_can", 0.85)
				elif ms_num == 4:
					return _outdoor(VEG_GARDEN_WORK_SPOTS[5], 0.0, "water_garden", "talk_pair", "watering_can", 0.85)
			if eff_hr >= 16.5 and eff_hr < 18.25:
				if ms_num <= 2:
					return _outdoor(VBALL_NORTH_SPOTS[3 + ms_num], PI, "wave", "talk_pair", "none", 1.1, "run")
				return _outdoor(VBALL_SOUTH_EAST_SPOTS[ms_num], 0.0, "wave", "talk_pair", "none", 1.1, "run")
			if eff_hr >= 18.25 and eff_hr < 18.5:
				if ms_num == 3 and allow_normal_vball:
					return _vball(0, 2)
				if ms_num <= 2:
					return _outdoor(VBALL_NORTH_SPOTS[3 + ms_num], PI, "wave", "talk_pair", "none", 1.1, "run")
				return _outdoor(VBALL_SOUTH_EAST_SPOTS[ms_num], 0.0, "wave", "talk_pair", "none", 1.1, "run")
			if eff_hr >= 18.5 and eff_hr < 19.5:
				if ms_num == 1 and allow_normal_vball:
					return _vball(0, 1)
				elif ms_num == 3 and allow_normal_vball:
					return _vball(0, 2)
				elif ms_num == 1:
					return _outdoor(VBALL_NORTH_SPOTS[5], PI, "wave", "talk_pair", "none", 1.0, "run")
				elif ms_num == 3:
					return _outdoor(VBALL_SOUTH_EAST_SPOTS[3], 0.0, "wave", "talk_pair", "none", 1.0, "run")
				elif ms_num == 2:
					return _outdoor(VBALL_EAST_PROMENADE_SPOTS[2], PI * 0.5, "wave", "talk_pair", "none", 1.0, "run")
				return _outdoor(VBALL_NORTH_SPOTS[4], PI, "wave", "talk_pair", "none", 1.0, "run")
			if eff_hr >= 19.5 and eff_hr < 20.0:
				return _outdoor(Vector3(-223.8 + float(ms_num - 1) * 1.9, 2.52, -193.0), 0.25, "talk_pair", "wave", "tea_cup", 1.4)
			match phase:
				"dawn_jog":
					return _indoor(ms_house, "eat_dinner", "eat_meal", "sit_chair", "none", "none", ms_door)
				"flag_ceremony":
					return _plaza_ceremony(-20.5 + float(ms_num - 1) * 1.6, -133.5)
				"morning_work", "hq561_morning":
					if is_weekend:
						var wk_ms_slots: Array[int] = [0, 2, 3, 5]
						var wk_ms_pos: Vector3 = VBALL_SLOTS[wk_ms_slots[ms_num - 1]]
						var wk_ms_yaw := -PI * 0.5 if ms_num <= 2 else PI * 0.5
						var wk_ms_act := "kid_play_bounce" if (ms_num % 2 == 1) else "wave"
						var wk_ms_prop := "volleyball" if (ms_num % 2 == 1) else "none"
						return _outdoor(wk_ms_pos, wk_ms_yaw, wk_ms_act, "talk_pair", wk_ms_prop, 1.4, "run")
					return _indoor("school", "ms_desk_%d" % (ms_num + 1), "study_write", "read_book_2hand", "pen", "open_book", sch_door)
				"noon_lunch":
					return _indoor(ms_house, "eat_dinner_2", "eat_meal", "sit_chair", "none", "none", ms_door)
				"afternoon_drill":
					if is_weekend:
						var wk_aft_act := "kid_play_bounce" if (ms_num % 2 == 1) else "talk_pair"
						var wk_aft_prop := "volleyball" if (ms_num % 2 == 1) else "none"
						return _outdoor(VBALL_SOUTH_EAST_SPOTS[ms_num - 1], 0.0, wk_aft_act, "wave", wk_aft_prop, 1.4, "run")
					if ms_num == 2 or ms_num == 4:
						return _indoor(ms_house, "study", "study_write", "read_book_2hand", "pen", "open_book", ms_door)
					return _outdoor(Vector3(-151.0 + float(ms_num) * 2.2, 2.52, -226.8), 0.0, "kid_play_bounce" if ms_num == 1 else "talk_pair", "talk_pair", "volleyball" if ms_num == 1 else "book", 1.6, "run")
				"fleet_return":
					if is_weekend:
						var wk_fl_act := "kid_play_bounce" if (ms_num % 2 == 1) else "talk_pair"
						var wk_fl_prop := "volleyball" if (ms_num % 2 == 1) else "none"
						return _outdoor(VBALL_SOUTH_EAST_SPOTS[ms_num - 1], 0.0, wk_fl_act, "wave", wk_fl_prop, 1.4, "run")
					if ms_num == 1 or ms_num == 3:
						return _outdoor(Vector3(-164.0 + float(ms_num) * 3.5, 2.52, -206.0), 0.0, "kid_play_bounce", "talk_pair", "volleyball", 3.5, "run")
					return _indoor(ms_house, "study", "study_write", "read_book_2hand", "pen", "open_book", ms_door)
				"sports_sunset":
					return _outdoor(VBALL_NORTH_SPOTS[3 + (ms_num % 2)], PI, "wave", "talk_pair", "none", 1.1, "run")
				"cultural_night":
					return _indoor(ms_house, "study", "study_write", "read_book_2hand", "pen", "open_book", ms_door)
				_:
					return _indoor(ms_house, "sleep", "sleep_lie", "sleep_lie", "none", "none", ms_door)

		else:
			# 6 Primary School Students (`stu_1..6` -> `civilian_house_1..6` & `school` `pri_desk_1..6`)
			var s_num := clampi(int(id.trim_prefix("stu_")), 1, 6)
			var house_id := "civilian_house_%d" % s_num
			var house_door := _get_door_return_pos(house_id)
			if eff_hr >= 16.5 and eff_hr < 19.5:
				if s_num <= 4:
					return _outdoor(VBALL_NORTH_SPOTS[s_num - 1], PI, "wave", "talk_pair", "none", 1.1, "run")
				return _outdoor(Vector3(-223.0 + float(s_num - 5) * 2.4, 2.52, -193.0), 0.2, "wave", "talk_pair", "none", 1.5, "run")
			match phase:
				"dawn_jog":
					return _indoor(house_id, "eat_dinner", "eat_meal", "sit_chair", "none", "none", house_door)
				"flag_ceremony":
					return _plaza_ceremony(-18.5 + float(s_num - 1) * 1.4, -131.0)
				"morning_work", "hq561_morning":
					if is_weekend:
						var wk_stu_x: float = (-26.0 + float(s_num - 1) * 4.0) if s_num <= 3 else (18.0 + float(s_num - 4) * 4.0)
						var wk_stu_act := "kid_play_bounce" if (s_num == 1 or s_num == 4) else ("talk_pair" if (s_num == 2 or s_num == 5) else "wave")
						var wk_stu_prop := "volleyball" if (s_num == 1 or s_num == 4) else "none"
						return _outdoor(Vector3(wk_stu_x, 2.52, -120.5), 0.0, wk_stu_act, "wave", wk_stu_prop, 1.6, "run")
					return _indoor("school", "pri_desk_%d" % s_num, "study_write", "read_book_2hand", "pen", "open_book", sch_door)
				"noon_lunch":
					return _indoor(house_id, "eat_dinner_2", "eat_meal", "sit_chair", "none", "none", house_door)
				"afternoon_drill":
					if is_weekend:
						if s_num <= 3:
							return _outdoor(VBALL_NORTH_SPOTS[s_num - 1], PI, "kid_play_bounce" if s_num == 1 else "wave", "talk_pair", "volleyball" if s_num == 1 else "none", 1.2, "run")
						return _outdoor(Vector3(-158.0 + float(s_num - 4) * 3.5, 2.48, -206.0), 0.0, "kid_play_bounce" if s_num == 4 else "talk_pair", "wave", "volleyball" if s_num == 4 else "none", 1.6, "run")
					if s_num == 2 or s_num == 4 or s_num == 6:
						return _indoor(house_id, "study", "study_write", "read_book_2hand", "pen", "open_book", house_door)
					var yard_x := -145.6 if s_num == 1 else (-141.4 if s_num == 3 else -136.8)
					var yard_z := -226.4 if s_num == 1 else (-226.4 if s_num == 3 else -226.6)
					return _outdoor(Vector3(yard_x, 2.52, yard_z), 0.0, "kid_play_bounce" if s_num == 1 else "talk_pair", "talk_pair", "volleyball" if s_num == 1 else "book", 1.15, "run")
				"fleet_return":
					if is_weekend:
						if s_num <= 3:
							return _outdoor(VBALL_NORTH_SPOTS[s_num - 1], PI, "kid_play_bounce" if s_num == 1 else "wave", "talk_pair", "volleyball" if s_num == 1 else "none", 1.2, "run")
						return _outdoor(Vector3(-158.0 + float(s_num - 4) * 3.5, 2.48, -206.0), 0.0, "kid_play_bounce" if s_num == 4 else "talk_pair", "wave", "volleyball" if s_num == 4 else "none", 1.6, "run")
					if s_num == 3 or s_num == 6:
						return _indoor(house_id, "study", "study_write", "read_book_2hand", "pen", "open_book", house_door)
					if s_num == 2:
						return _outdoor(Vector3(-143.6, 2.48, -206.0), 0.0, "hold_child_hand", "wave", "none", 2.2)
					return _outdoor(Vector3(-152.0 + float(s_num) * 4.2, 2.48, -206.0), 0.0, "kid_play_bounce" if s_num == 1 else "talk_pair", "talk_pair", "volleyball" if s_num == 1 else "book", 4.0, "run")
				"sports_sunset":
					return _outdoor(VBALL_NORTH_SPOTS[(s_num - 1) % VBALL_NORTH_SPOTS.size()], PI, "wave", "talk_pair", "none", 1.1, "run")
				"cultural_night":
					return _indoor(house_id, "study", "study_write", "read_book_2hand", "pen", "open_book", house_door)
				_:
					return _indoor(house_id, "sleep", "sleep_lie", "sleep_lie", "none", "none", house_door)

	if grp == "cultural":
		if id == "lib_guitar":
			var guitar_start_hr := 15.5 if is_weekend else 16.5
			if eff_hr >= guitar_start_hr and eff_hr < 18.5:
				return _outdoor(Vector3(-224.0, 2.52, -194.0), 0.45, "play_guitar", "wave", "guitar", 1.2)
			if eff_hr >= 18.5 and eff_hr < 21.5:
				return _indoor("library_hall", "stage_guitar", "play_guitar", "play_guitar", "guitar", "guitar", lib_door)
			match phase:
				"flag_ceremony": return _plaza_ceremony(-14.0, -134.0)
				"night_watch":
					return _indoor("marine_barracks", "bunk_12", "sleep_lie", "sleep_lie", "none", "none", Vector3(196.0, 2.52, -216.6))
				_:
					return _indoor("library_hall", "reading_table", "read_book_2hand", "sit_talk", "open_book", "open_book", lib_door)
		else: # cafe_owner — staffs OUTDOOR Open-Air Military-Civilian Canteen (-218.5,-198.0) from 06:00 to 21:00 (0 indoor town_cafe!)
			if eff_hr >= 16.5 and eff_hr < 21.0:
				return _outdoor(CANTEEN_BAR_POS, 0.72, "carry_meal_tray", "barista", "tea_cup", 0.85)
			if eff_hr >= 11.5 and eff_hr < 14.0:
				return _outdoor(CANTEEN_BAR_POS, 0.72, "hand_fan_heat", "barista", "tea_cup", 0.85)
			if eff_hr >= 6.0 and eff_hr < 21.0:
				return _outdoor(CANTEEN_BAR_POS, 0.72, "barista", "cook_stir_2hand", "tea_cup", 0.85)
			var c_door := _get_door_return_pos("civilian_house_4")
			if eff_hr >= 5.25 and eff_hr < 6.0:
				return _indoor("civilian_house_4", "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", c_door)
			if eff_hr >= 21.0 and eff_hr < 21.5:
				return _indoor("civilian_house_4", "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", c_door)
			return _indoor("civilian_house_4", "bookcase_browse", "patrol_talk", "idle", "open_book", "book", c_door)

	# 8. 6 TOWN FAMILY HOMEMAKERS / ELDERS (`fam_1..6` -> lively homes daytime + Dawn Tai Chi + Vibrant Evening Hub 16:30-21:00!)
	if grp == "family":
		var f_num := clampi(int(id.trim_prefix("fam_")), 1, 6)
		var f_house := "civilian_house_%d" % f_num
		var f_door := _get_door_return_pos(f_house)
		# Early morning 05:30-06:45: Ong Do Van Bay (fam_5) & Ba Pham Thi Tu (fam_3) practice elder_taichi at the Square!
		if (f_num == 3 or f_num == 5) and eff_hr >= 5.5 and eff_hr < 6.75:
			var tc_pos := Vector3(-14.5, 2.52, -124.0) if f_num == 5 else Vector3(-11.5, 2.52, -124.0)
			return _outdoor(tc_pos, -PI * 0.5, "elder_taichi", "elder_taichi", "none", 0.0)
		if eff_hr >= 16.5 and eff_hr < 18.5:
			if f_num == 1:
				return _canteen_seat(5)
			elif f_num == 2:
				return _canteen_seat(6)
			elif f_num == 4:
				return _canteen_seat(7)
			elif f_num == 6:
				return _outdoor(Vector3(-218.2, 2.52, -206.2), 0.35, "canteen_laugh_pat", "talk_pair", "none", 1.8)
			return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
		if eff_hr >= 18.5 and eff_hr < 19.5:
			if f_num == 1:
				return _canteen_seat(5)
			elif f_num == 2:
				return _canteen_seat(6)
			elif f_num == 3:
				return _canteen_seat(7)
			elif f_num == 4:
				return _canteen_seat(8)
			elif f_num == 6:
				return _canteen_seat(9)
			return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
		if eff_hr >= 19.5 and eff_hr < 21.0:
			if f_num == 1:
				return _canteen_seat(0)
			elif f_num == 2:
				return _canteen_seat(1)
			elif f_num == 3:
				return _canteen_seat(2)
			elif f_num == 4:
				return _canteen_seat(3)
			elif f_num == 6:
				return _outdoor(Vector3(-218.2, 2.52, -206.2), 0.35, "canteen_laugh_pat", "wave", "none", 1.8)
			return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
		match phase:
			"dawn_jog":
				if f_num == 4:
					return _outdoor(VEG_GARDEN_WORK_SPOTS[2], 0.0, "water_garden", "idle", "watering_can", 0.85)
				elif f_num == 6:
					return _outdoor(VEG_GARDEN_WORK_SPOTS[3], PI, "water_garden", "idle", "watering_can", 0.85)
				return _indoor(f_house, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", f_door)
			"flag_ceremony":
				if f_num == 1:
					return _indoor(f_house, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", f_door)
				elif f_num == 2 or f_num == 3:
					return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
				elif f_num == 5:
					return _indoor(f_house, "watch_tv", "sit_chair", "sit_idle_relaxed", "tea_cup", "none", f_door)
				return _plaza_ceremony(-4.0 + float(f_num) * 1.8, -125.0)
			"morning_work":
				if f_num == 6:
					return _outdoor(Vector3(-126.0, 2.48, -196.0), 0.3, "talk_pair", "idle", "none", 3.5)
				elif f_num == 1:
					return _indoor(f_house, "cook", "cook_stir_2hand", "patrol_talk", "cooking_pan", "tea_cup", f_door)
				elif f_num == 2 or f_num == 3:
					return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
				return _indoor(f_house, "watch_tv", "sit_chair", "sit_idle_relaxed", "tea_cup", "none", f_door)
			"hq561_morning":
				if f_num == 6:
					# Hanging fresh island laundry beside House 6 in coastal morning sun!
					return _outdoor(Vector3(-190.5, 2.48, -196.0), 0.0, "laundry_hang", "talk_pair", "none", 0.6)
				elif f_num == 2:
					return _outdoor(Vector3(-138.0 - float(f_num) * 5.0, 2.48, -192.0), 0.0, "talk_pair", "wave", "none", 3.5)
				elif f_num == 1 or f_num == 4:
					return _indoor(f_house, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", f_door)
				return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
			"noon_lunch":
				return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
			"afternoon_drill":
				if f_num == 1:
					# Midday laundry hanging outside House 1 yard!
					return _outdoor(Vector3(-104.0, 2.48, -207.2), 0.0, "laundry_hang", "hand_fan_heat", "none", 0.6)
				elif f_num == 4:
					return _outdoor(VEG_GARDEN_WORK_SPOTS[2], 0.0, "water_garden", "hand_fan_heat", "watering_can", 0.85)
				elif f_num == 2 or f_num == 6:
					return _indoor(f_house, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", f_door)
				elif f_num == 5:
					return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
				return _indoor(f_house, "watch_tv", "sit_chair", "sit_idle_relaxed", "tea_cup", "none", f_door)
			"fleet_return":
				if f_num == 2:
					return _outdoor(Vector3(-144.8, 2.48, -206.0), 0.0, "hold_child_hand", "talk_pair", "none", 2.2)
				elif is_weekend and f_num == 1:
					return _canteen_seat(5)
				elif f_num == 1 or f_num == 4 or f_num == 6:
					return _indoor(f_house, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", f_door)
				elif f_num == 3:
					return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
				return _indoor(f_house, "watch_tv", "sit_chair", "sit_idle_relaxed", "tea_cup", "none", f_door)
			"sports_sunset":
				return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
			"cultural_night":
				if f_num == 1 or f_num == 3 or f_num == 5:
					return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)
				return _indoor(f_house, "bookcase_browse", "patrol_talk", "idle", "book", "tea_cup", f_door)
			_:
				return _indoor(f_house, "sofa_tea", "drink_tea", "sit_idle_relaxed", "tea_cup", "tea_cup", f_door)

	# 9. 6 TOWN FAMILIES + PAGODA MONK (Stands peacefully praying & bowing incense in front of Chua Truong Sa Lon!)
	if id == "pagoda_monk":
		match phase:
			"noon_lunch", "night_watch":
				return _outdoor(Vector3(113.5, 2.48, -193.5), 0.0, "meditate_pray", "incense_bow", "none", 0.0)
			"dawn_jog", "flag_ceremony", "cultural_night":
				return _outdoor(Vector3(113.0, 2.48, -184.5), 0.0, "incense_bow", "meditate_pray", "none", 1.2)
			_:
				return _outdoor(Vector3(113.0, 2.48, -184.5), PI, "meditate_pray", "incense_bow", "none", 1.8)

	# Civilian Town Residents `civ_1..6` -> `civilian_house_1..6` (0 town_cafe + MainlandPort daytime life + Evening Hub!)
	var c_num := clampi(int(id.trim_prefix("civ_")), 1, 6)
	var my_house := "civilian_house_%d" % c_num
	var my_door := _get_door_return_pos(my_house)

	if eff_hr >= 16.5 and eff_hr < 18.5:
		if c_num == 1:
			return _canteen_seat(2)
		elif c_num == 2:
			return _canteen_seat(3)
		elif c_num == 3:
			return _canteen_seat(4)
		elif c_num == 5:
			return _loop_jog(3.5)
		elif c_num == 6:
			return _outdoor(Vector3(-220.4, 2.52, -206.2), 0.35, "canteen_laugh_pat", "talk_pair", "none", 1.8)
		return _indoor(my_house, "cook", "cook_stir_2hand", "idle", "cooking_pan", "tea_cup", my_door)
	if eff_hr >= 18.5 and eff_hr < 19.5:
		if c_num == 1:
			return _outdoor(VBALL_NORTH_SPOTS[5], PI, "wave", "cheer_clap", "none", 1.1)
		elif c_num == 2:
			return _outdoor(VBALL_SOUTH_EAST_SPOTS[0], 0.0, "wave", "cheer_clap", "none", 1.1)
		elif c_num == 3:
			return _outdoor(Vector3(-219.6, 2.52, -206.2), 0.25, "canteen_laugh_pat", "talk_pair", "none", 1.6)
		elif c_num == 4:
			return _canteen_seat(3)
		elif c_num == 5:
			return _outdoor(VBALL_SOUTH_EAST_SPOTS[1], 0.0, "wave", "cheer_clap", "none", 1.1)
		return _canteen_seat(4)
	if eff_hr >= 19.5 and eff_hr < 21.0:
		if c_num == 1:
			return _canteen_seat(4)
		elif c_num == 2:
			return _canteen_seat(5)
		elif c_num == 3:
			if eff_hr >= 20.0 and allow_normal_lib_eve:
				return _indoor("library_hall", "audience_4", "sit_chair", "sit_talk", "none", "none", lib_door)
			return _canteen_seat(6)
		elif c_num == 4:
			return _canteen_seat(7)
		elif c_num == 5:
			return _canteen_seat(8)
		return _outdoor(Vector3(-220.4, 2.52, -206.2), 0.35, "canteen_laugh_pat", "talk_pair", "none", 1.8)

	match phase:
		"dawn_jog":
			if c_num == 1:
				return _outdoor(VEG_GARDEN_WORK_SPOTS[0], PI * 0.5, "water_garden", "idle", "watering_can", 0.85)
			elif c_num == 4:
				return _outdoor(VEG_GARDEN_WORK_SPOTS[1], -PI * 0.5, "water_garden", "idle", "watering_can", 0.85)
			elif c_num == 3:
				return _loop_jog(3.2)
			elif c_num == 6:
				return _canteen_seat(2)
			return _indoor(my_house, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", my_door)
		"flag_ceremony":
			if c_num == 3:
				return _indoor(my_house, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", my_door)
			return _plaza_ceremony(-8.0 + float(c_num) * 2.4, -126.5)
		"morning_work":
			if c_num == 1:
				return _outdoor(VEG_GARDEN_WORK_SPOTS[0], PI * 0.5, "water_garden", "talk_pair", "watering_can", 0.85)
			elif c_num == 4:
				return _outdoor(VEG_GARDEN_WORK_SPOTS[1], -PI * 0.5, "water_garden", "talk_pair", "watering_can", 0.85)
			elif c_num == 2:
				return _indoor(my_house, "cook", "cook_stir_2hand", "talk_pair", "cooking_pan", "tea_cup", my_door)
			elif c_num == 3:
				# MainlandPort Waiting Pavilion daytime passenger/resident!
				return _outdoor(Vector3(-31.2, 2.85, -40.8), PI, "talk_pair", "wave", "none", 1.8)
			elif c_num == 6:
				return _indoor(my_house, "sofa_tea", "drink_tea", "sit_talk", "tea_cup", "tea_cup", my_door)
			elif c_num == 5:
				return _outdoor(Vector3(-156.0, 2.48, -182.0), -0.4, "repair_weld", "idle", "wrench", 4.0)
			return _outdoor(Vector3(-186.0 + float(c_num) * 2.5, 2.48, -192.0), 0.0, "talk_pair", "idle", "none", 3.5)
		"hq561_morning":
			if c_num == 1:
				return _outdoor(VEG_GARDEN_WORK_SPOTS[0], PI * 0.5, "water_garden", "talk_pair", "watering_can", 0.85)
			elif c_num == 4:
				return _outdoor(VEG_GARDEN_WORK_SPOTS[1], -PI * 0.5, "water_garden", "talk_pair", "watering_can", 0.85)
			elif c_num == 2:
				return _indoor(my_house, "cook", "cook_stir_2hand", "talk_pair", "cooking_pan", "tea_cup", my_door)
			elif c_num == 3:
				if is_weekend:
					return _outdoor(Vector3(24.0, 2.52, -111.5), PI, "fish_cast_reel", "talk_pair", "fishing_rod", 0.6)
				return _indoor(my_house, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", my_door)
			elif c_num == 5:
				return _outdoor(Vector3(-156.0, 2.48, -182.0), -0.4, "repair_weld", "idle", "wrench", 4.0)
			if is_weekend:
				return _canteen_seat(7)
			# civ_6 greets mainland passengers at Terminal Forecourt!
			return _outdoor(Vector3(-58.8, 2.85, -33.6), 0.2, "wave", "talk_pair", "none", 2.0)
		"noon_lunch":
			return _indoor(my_house, "eat_dinner", "eat_meal", "sit_talk", "none", "tea_cup", my_door)
		"afternoon_drill":
			if c_num == 1:
				return _indoor(my_house, "watch_tv", "sit_chair", "sit_idle_relaxed", "tea_cup", "none", my_door)
			elif c_num == 2:
				# Offering midday incense at Chua Truong Sa Lon!
				return _outdoor(Vector3(110.5, 2.48, -185.0), 0.0, "incense_bow", "hand_fan_heat", "none", 0.6)
			elif c_num == 4:
				# Hanging laundry beside House 4 yard!
				return _outdoor(Vector3(-104.0, 2.48, -182.8), PI, "laundry_hang", "hand_fan_heat", "none", 0.6)
			elif c_num == 5:
				# MainlandPort Waiting Pavilion afternoon life (fans in midday heat 11:30-14:00)!
				var p_act := "hand_fan_heat" if eff_hr < 14.0 else "talk_pair"
				return _outdoor(Vector3(-34.0, 2.85, -41.0), PI, p_act, "idle", "none", 1.8)
			elif c_num == 6:
				return _canteen_seat(3)
			var c_aft_act := "hand_fan_heat" if eff_hr < 14.0 else "talk_pair"
			return _outdoor(Vector3(-130.0 - float(c_num) * 7.5, 2.48, -196.0), 0.4, c_aft_act, "idle", "none", 3.8)
		"fleet_return":
			if c_num == 2:
				return _canteen_seat(1)
			elif is_weekend and c_num == 1:
				return _canteen_seat(2)
			elif is_weekend and c_num == 5:
				return _canteen_seat(3)
			elif is_weekend and c_num == 3:
				return _outdoor(Vector3(24.0, 2.52, -111.5), PI, "fish_cast_reel", "talk_pair", "fishing_rod", 0.6)
			elif c_num == 4:
				return _indoor(my_house, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", my_door)
			elif c_num == 6:
				# MainlandPort quay South-West of Ticket Kiosk (clears kiosk footprint & KamAZ lane!)
				return _outdoor(Vector3(-24.5, 2.85, -35.8), 0.0, "talk_pair", "wave", "none", 1.6)
			return _outdoor(Vector3(-130.0 - float(c_num) * 7.5, 2.48, -196.0), 0.4, "talk_pair", "idle", "none", 3.8)
		"sports_sunset":
			return _indoor(my_house, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", my_door)
		"cultural_night":
			if c_num == 1 or c_num == 2 or c_num == 6:
				return _indoor(my_house, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", my_door)
			elif c_num == 3 and allow_normal_lib_eve:
				return _indoor("library_hall", "audience_4", "sit_chair", "sit_talk", "none", "none", lib_door)
			return _outdoor(Vector3(-34.0 + float(c_num) * 8.0, 2.52, -134.0), 0.0, "idle", "talk_pair", "none", 4.0)
		_:
			return _indoor(my_house, "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", my_door)


func _canteen_seat(seat_idx: int) -> Dictionary:
	var s: Dictionary = CANTEEN_SEATS[seat_idx % CANTEEN_SEATS.size()]
	var is_relaxed := (seat_idx % 2 == 1)
	var act := "sit_idle_relaxed" if is_relaxed else "drink_tea"
	var alt := "sit_talk" if is_relaxed else "sit_idle_relaxed"
	return _outdoor_seat(s["pos"] as Vector3, float(s["yaw"]), act, alt, "tea_cup", 0.45)


func _resolve_assigned_post_goal(
	npc: IslandNPC,
	idx: int,
	eff_hr: float,
	guard_shift: int,
	log_door: Vector3,
	cli_door: Vector3
) -> Dictionary:
	var post_id := npc.assigned_post_id
	var is_duty_hours := (eff_hr >= 6.5 and eff_hr < 11.5) or (eff_hr >= 13.5 and eff_hr < 17.5)
	var is_guard_post := post_id.begins_with("guard_")
	var is_guard_shift_active := is_guard_post and (is_duty_hours or ((idx % 2) == guard_shift))
	if not is_duty_hours and not is_guard_shift_active:
		return {}

	match post_id:
		"guard_monument":
			var mon_pts: Array[Vector3] = [
				Vector3(6.8, 2.52, -138.0),
				Vector3(-6.8, 2.52, -138.0),
				Vector3(8.6, 2.52, -134.5),
				Vector3(-8.6, 2.52, -134.5),
			]
			return _outdoor(mon_pts[idx % mon_pts.size()], 0.0, "salute", "idle", "rifle", 2.0, "march")
		"guard_b147":
			var b147_pts: Array[Vector3] = [
				Vector3(151.05, 2.52, -195.4),
				Vector3(151.05, 2.52, -201.2),
				Vector3(148.2, 2.52, -198.35),
			]
			return _outdoor(b147_pts[idx % b147_pts.size()], PI * 0.5, "salute", "idle", "rifle", 1.8, "march")
		"guard_s400_nw":
			var s400_pts: Array[Vector3] = [
				Vector3(-194.0, 2.48, -280.0),
				Vector3(-198.5, 2.48, -283.5),
				Vector3(-191.5, 2.48, -284.5),
			]
			return _outdoor(s400_pts[idx % s400_pts.size()], -PI * 0.5, "salute", "idle", "rifle", 2.4, "march")
		"guard_bastion":
			var bast_pts: Array[Vector3] = [
				Vector3(143.0, 2.48, -138.0),
				Vector3(147.0, 2.48, -136.0),
				Vector3(140.5, 2.48, -141.0),
			]
			return _outdoor(bast_pts[idx % bast_pts.size()], -0.45, "salute", "idle", "rifle", 2.4, "march")
		"post_hq_command":
			var hq_slots: Array[String] = ["briefing_west", "briefing_south_l", "briefing_south_r"]
			var hq_k := int(_assigned_post_counts.get(post_id, 0))
			_assigned_post_counts[post_id] = hq_k + 1
			if hq_k < hq_slots.size():
				return _indoor("hq_command", hq_slots[hq_k], "sit_talk", "read_book_2hand", "clipboard", "clipboard", Vector3(0.0, 2.52, -204.5))
			return _outdoor(Vector3(-10.0 + float((hq_k - hq_slots.size()) % 4) * 6.5, 2.52, -203.0), PI, "patrol_talk", "salute", "clipboard", 2.0, "march")
		"post_radar_ops":
			var rad_slots: Array[String] = ["plotting_west", "plotting_east", "status_board"]
			var rad_k := int(_assigned_post_counts.get(post_id, 0))
			_assigned_post_counts[post_id] = rad_k + 1
			if rad_k < rad_slots.size():
				return _indoor("radar_ops", rad_slots[rad_k], "inspect_sandtable", "patrol_talk", "clipboard", "clipboard", Vector3(-64.0, 2.52, -217.0))
			return _outdoor(Vector3(-64.0 + float((rad_k - rad_slots.size()) % 3) * 3.5, 2.52, -214.0), PI, "patrol_talk", "salute", "clipboard", 2.0, "march")
		"post_aewc":
			# Only unclaimed duty-hour consoles (aewc_link_1 & aewc_radar_2 stay staffed by UAV/Radar shifts!)
			var aewc_slots: Array[String] = ["aewc_iff_3", "aewc_hq_relay_6"]
			var aewc_k := int(_assigned_post_counts.get(post_id, 0))
			_assigned_post_counts[post_id] = aewc_k + 1
			var aewc_door_p := _get_door_return_pos("aewc_bunker")
			if aewc_k < aewc_slots.size():
				return _indoor("aewc_bunker", aewc_slots[aewc_k], "type_console", "sit_talk", "none", "clipboard", aewc_door_p)
			return _outdoor(aewc_door_p + Vector3(-3.5 + float((aewc_k - aewc_slots.size()) % 3) * 3.5, 0.0, 2.0), PI, "salute", "patrol_talk", "rifle", 2.2, "march")
		"post_logistics":
			# Strictly exclude logistics_desk (staffed by cmd_log during all duty hours!)
			var log_slots: Array[String] = ["crate_check_1", "crate_check_2", "forklift_bay"]
			var log_k := int(_assigned_post_counts.get(post_id, 0))
			_assigned_post_counts[post_id] = log_k + 1
			if log_k < log_slots.size():
				return _indoor("logistics_warehouse", log_slots[log_k], "inspect_cargo", "patrol_talk", "clipboard", "clipboard", log_door)
			return _outdoor(Vector3(41.5 + float((log_k - log_slots.size()) % 3) * 3.5, 2.56, -124.5), PI, "inspect_cargo", "patrol_talk", "clipboard", 2.0, "march")
		"post_clinic":
			# Strictly exclude cabinet_check & ward_check_2 (staffed by med_nurse & med_doc_2 during duty hours!)
			var cli_slots: Array[String] = ["stretcher_prep", "ward_check_1"]
			var cli_k := int(_assigned_post_counts.get(post_id, 0))
			_assigned_post_counts[post_id] = cli_k + 1
			if cli_k < cli_slots.size():
				return _indoor("medical_clinic", cli_slots[cli_k], "inspect_cargo", "patrol_talk", "clipboard", "clipboard", cli_door)
			return _outdoor(Vector3(-129.0 + float((cli_k - cli_slots.size()) % 3) * 2.6, 2.48, -162.8), PI, "patrol_talk", "idle", "clipboard", 1.8, "march")
		"post_guest_house":
			var gh_slots: Array[String] = ["lounge_1", "lounge_2"]
			var gh_k := int(_assigned_post_counts.get(post_id, 0))
			_assigned_post_counts[post_id] = gh_k + 1
			var gh_door_p := Vector3(-31.8, 2.52, -172.0)
			if gh_k < gh_slots.size():
				return _indoor("guest_house", gh_slots[gh_k], "sit_talk", "read_book_2hand", "clipboard", "tea_cup", gh_door_p)
			return _outdoor(gh_door_p + Vector3(-2.4 + float((gh_k - gh_slots.size()) % 3) * 2.4, 0.0, 1.8), PI, "patrol_talk", "salute", "clipboard", 2.0, "march")
		"post_pier_3":
			var p3_pts: Array[Vector3] = [
				Vector3(218.0, 2.95, 54.0),
				Vector3(212.5, 2.95, 54.0),
				Vector3(223.5, 2.95, 54.0),
			]
			return _outdoor(p3_pts[idx % p3_pts.size()], PI, "rifle_guard_shift", "radio_shoulder_check", "rifle", 2.0, "march")
	return {}


func _resolve_commander_family_goal(
	id: String,
	hr: float,
	_lib_door: Vector3,
	sch_door: Vector3,
	cli_door: Vector3
) -> Dictionary:
	# V15.0.0 Guardrail: while Family Outing is active, NEVER push the 3 family NPCs into any interior!
	if _family_outing_active:
		var out_base: Vector3 = _family_outing_leader.global_position if (_family_outing_leader != null and is_instance_valid(_family_outing_leader)) else _get_family_outing_yard_spot(id)
		var out_act: String = "wife_greet_warm" if id == "fam_wife" else "idle"
		var out_alt: String = "wife_greet_warm" if id == "fam_wife" else "wave"
		return _outdoor(out_base, 0.0, out_act, out_alt, "none", 0.0, "walk")

	var home_door := _get_door_return_pos("commander_home")
	var is_weekend: bool = (GameState != null and GameState.is_weekend())
	if id == "fam_wife":
		if hr >= 5.5 and hr < 6.25:
			return _indoor("commander_home", "cook", "wife_tie_apron", "cook_stir_2hand", "none", "cooking_pan", home_door)
		if hr >= 6.25 and hr < 6.8333:
			return _indoor("commander_home", "dining_wife", "eat_meal", "sit_talk", "none", "tea_cup", home_door)
		if hr >= 6.8333 and hr < 7.0:
			return _indoor("commander_home", "sofa_wife", "drink_tea", "sit_idle_relaxed", "tea_cup", "none", home_door)
		if hr >= 7.0 and hr < 8.0:
			return _outdoor(Vector3(-83.0, 2.48, -179.0), -PI * 0.5, "market_bargain", "hand_over_bag", "none", 1.4)
		if is_weekend:
			if hr >= 8.0 and hr < 9.0:
				return _outdoor(Vector3(107.6, 2.48, -121.4), -0.65, "wife_greet_warm", "talk_pair", "none", 2.0)
			if hr >= 9.0 and hr < 11.25:
				return _outdoor(Vector3(86.0, 2.48, -181.2), 0.0, "hold_child_hand", "wife_greet_warm", "none", 1.6)
		if hr >= 8.0 and hr < 9.0:
			return _canteen_seat(0)
		if hr >= 9.0 and hr < 10.25:
			return _indoor("civilian_house_7", "sofa_tea", "sit_talk", "sit_idle_relaxed", "tea_cup", "tea_cup", _get_door_return_pos("civilian_house_7"))
		if hr >= 10.25 and hr < 11.25:
			return _indoor("medical_clinic", "wait_chair_3", "sit_talk", "sit_idle_relaxed", "none", "none", cli_door)
		if hr >= 11.25 and hr < 11.75:
			return _indoor("commander_home", "cook", "cook_stir_2hand", "carry_meal_tray", "cooking_pan", "none", home_door)
		if hr >= 11.75 and hr < 13.25:
			return _indoor("commander_home", "dining_wife", "eat_meal", "sit_talk", "none", "tea_cup", home_door)
		if hr >= 13.25 and hr < 14.5:
			return _indoor("commander_home", "sofa_wife", "drink_tea", "sit_idle_relaxed", "tea_cup", "open_book", home_door)
		if hr >= 14.5 and hr < 15.3333:
			# Afternoon residence yard stroll & warm welcome near outdoor dog Vang!
			return _outdoor(Vector3(107.6, 2.48, -121.4), -0.65, "wife_greet_warm", "talk_pair", "none", 2.2)
		if hr >= 15.3333 and hr < 16.25:
			# Strolling hand-in-hand with daughter Minh Anh through West Town!
			return _outdoor(Vector3(-146.9, 2.52, -214.0), 0.0, "hold_child_hand", "wife_greet_warm", "none", 2.0)
		if hr >= 16.25 and hr < 16.5:
			return _outdoor(Vector3(-174.5, 2.52, -162.4), -0.4, "hold_child_hand", "wife_greet_warm", "none", 1.8)
		if hr >= 16.5 and hr < 17.75:
			return _outdoor(VBALL_EAST_PROMENADE_SPOTS[0], PI * 0.5, "wife_greet_warm", "cheer_clap", "none", 1.0)
		if hr >= 17.75 and hr < 18.4167:
			# 17:45-18:25 Phuong Anh returns home early to tie apron & cook warm family dinner!
			return _indoor("commander_home", "cook", "cook_stir_2hand", "wife_tie_apron", "cooking_pan", "none", home_door)
		if hr >= 18.4167 and hr < 19.5:
			# 18:30-19:30 FAMILY DINNER TOGETHER at commander_home!
			return _indoor("commander_home", "dining_wife", "eat_meal", "sit_talk", "none", "none", home_door)
		if hr >= 19.5 and hr < 21.75:
			# 19:30-21:45 FAMILY TV TOGETHER (VTV1) with Vang curled on rug!
			return _indoor("commander_home", "sofa_wife", "sit_watch_tv", "sit_idle_relaxed", "tea_cup", "tea_cup", home_door)
		return _indoor("commander_home", "sleep_wife", "sleep_lie", "sleep_lie", "none", "none", home_door)

	if id == "fam_son":
		if hr >= 5.5 and hr < 6.25:
			return _indoor("commander_home", "dining_son", "sit_talk", "sit_chair", "none", "none", home_door)
		if hr >= 6.25 and hr < 6.8333:
			return _indoor("commander_home", "dining_son", "eat_meal", "sit_talk", "none", "none", home_door)
		if hr >= 6.8333 and hr < 7.0:
			return _plaza_ceremony(-20.0, -133.2)
		if hr >= 7.0 and hr < 11.5:
			if is_weekend:
				if hr < 8.0:
					return _outdoor(Vector3(-83.0, 2.48, -176.4), -PI * 0.5, "talk_pair", "wave", "none", 1.2)
				if hr < 9.0:
					return _outdoor(Vector3(110.2, 2.48, -118.2), -0.4, "kid_play_bounce", "wave", "volleyball", 2.0, "run")
				return _outdoor(Vector3(84.2, 2.48, -182.8), 0.0, "kid_play_bounce", "talk_pair", "volleyball", 1.6, "run")
			return _indoor("school", "ms_desk_1", "study_write", "read_book_2hand", "pen", "open_book", sch_door)
		if hr >= 11.5 and hr < 13.25:
			return _indoor("commander_home", "dining_son", "eat_meal", "sit_talk", "none", "none", home_door)
		if hr >= 13.25 and hr < 14.5:
			if is_weekend:
				return _outdoor(Vector3(110.2, 2.48, -118.2), -0.4, "kid_play_bounce", "wave", "volleyball", 2.2, "run")
			return _indoor("commander_home", "study_son", "study_write", "read_book_2hand", "pen", "open_book", home_door)
		if hr >= 14.5 and hr < 15.3333:
			# Afternoon residence yard play near outdoor dog Vang!
			return _outdoor(Vector3(110.2, 2.48, -118.2), -0.4, "kid_play_bounce", "wave", "volleyball", 2.4, "run")
		if hr >= 15.3333 and hr < 16.25:
			return _outdoor(Vector3(-156.0, 2.52, -214.0), 0.0, "kid_play_bounce", "talk_pair", "volleyball", 3.0, "run")
		if hr >= 16.25 and hr < 16.5:
			return _outdoor(Vector3(-177.2, 2.52, -162.4), -0.4, "kid_play_bounce", "talk_pair", "volleyball", 2.0, "run")
		if hr >= 16.5 and hr < 18.25:
			if _garrison_order == "cultural_sports":
				return _outdoor(VBALL_EAST_PROMENADE_SPOTS[2], PI * 0.5, "wave", "talk_pair", "none", 1.0, "run")
			return _vball(0, 2)
		if hr >= 18.25 and hr < 18.5:
			return _indoor("commander_home", "dining_son", "sit_talk", "sit_chair", "none", "none", home_door)
		if hr >= 18.5 and hr < 19.5:
			# 18:30-19:30 FAMILY DINNER TOGETHER at commander_home!
			return _indoor("commander_home", "dining_son", "eat_meal", "sit_talk", "none", "none", home_door)
		if hr >= 19.5 and hr < 21.75:
			# 19:30-21:45 FAMILY TV TOGETHER (VTV1) with Vang curled on rug!
			return _indoor("commander_home", "sofa_kid", "sit_watch_tv", "sit_talk", "none", "none", home_door)
		return _indoor("commander_home", "sleep_son", "sleep_lie", "sleep_lie", "none", "none", home_door)

	# fam_daughter (Minh Anh — Primary School Class 3, pri_desk_7)
	if hr >= 5.5 and hr < 6.25:
		return _indoor("commander_home", "dining_daughter", "sit_talk", "sit_chair", "none", "none", home_door)
	if hr >= 6.25 and hr < 6.8333:
		return _indoor("commander_home", "dining_daughter", "eat_meal", "sit_talk", "none", "none", home_door)
	if hr >= 6.8333 and hr < 7.0:
		return _plaza_ceremony(-21.6, -131.0)
	if hr >= 7.0 and hr < 11.5:
		if is_weekend:
			if hr < 8.0:
				return _outdoor(Vector3(-83.0, 2.48, -181.6), -PI * 0.5, "wave", "talk_pair", "none", 1.2)
			if hr < 9.0:
				return _outdoor(Vector3(108.4, 2.48, -119.2), -0.55, "wave", "talk_pair", "none", 1.8, "run")
			return _outdoor(Vector3(87.8, 2.48, -182.6), 0.0, "hold_child_hand", "wave", "none", 1.6, "walk")
		return _indoor("school", "pri_desk_7", "study_write", "read_book_2hand", "pen", "open_book", sch_door)
	if hr >= 11.5 and hr < 13.25:
		return _indoor("commander_home", "dining_daughter", "eat_meal", "sit_talk", "none", "none", home_door)
	if hr >= 13.25 and hr < 14.5:
		if is_weekend:
			return _outdoor(Vector3(108.4, 2.48, -119.2), -0.55, "wave", "talk_pair", "none", 2.0, "run")
		return _indoor("commander_home", "study_daughter", "study_write", "read_book_2hand", "pen", "open_book", home_door)
	if hr >= 14.5 and hr < 15.3333:
		# Afternoon residence yard stroll & play near outdoor dog Vang!
		return _outdoor(Vector3(108.4, 2.48, -119.2), -0.55, "wave", "talk_pair", "none", 2.0, "run")
	if hr >= 15.3333 and hr < 16.25:
		return _outdoor(Vector3(-148.0, 2.52, -214.0), 0.0, "hold_child_hand", "wave", "none", 2.0, "walk")
	if hr >= 16.25 and hr < 16.5:
		return _outdoor(Vector3(-173.4, 2.52, -162.8), -0.4, "hold_child_hand", "talk_pair", "none", 1.8, "walk")
	if hr >= 16.5 and hr < 18.25:
		return _outdoor(VBALL_EAST_PROMENADE_SPOTS[1], PI * 0.5, "wave", "talk_pair", "none", 1.0, "run")
	if hr >= 18.25 and hr < 18.5:
		return _indoor("commander_home", "dining_daughter", "sit_talk", "sit_chair", "none", "none", home_door)
	if hr >= 18.5 and hr < 19.5:
		# 18:30-19:30 FAMILY DINNER TOGETHER at commander_home!
		return _indoor("commander_home", "dining_daughter", "eat_meal", "sit_talk", "none", "none", home_door)
	if hr >= 19.5 and hr < 21.75:
		# 19:30-21:45 FAMILY TV TOGETHER (VTV1) with Vang curled on rug!
		return _indoor("commander_home", "armchair", "sit_watch_tv", "sit_talk", "none", "none", home_door)
	return _indoor("commander_home", "sleep_daughter", "sleep_lie", "sleep_lie", "none", "none", home_door)


func _resolve_hospital_patient_goal(id: String, phase: String, cli_door: Vector3, eff_hr: float = 8.0) -> Dictionary:
	# 24h Living Hospital: ALWAYS 1-2 inpatients in ward_bed_1..2 & 1-2 outpatients in wait_chair_1..2 / exam_patient!
	# Daytime (07:00..21:00) -> awake relaxed bed_rest; Nighttime (21:00..07:00) -> sleep_lie!
	var bed_act := "bed_rest" if (eff_hr >= 7.0 and eff_hr < 21.0) else "sleep_lie"
	match phase:
		"dawn_jog", "flag_ceremony":
			if id == "fish_7":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fish_8":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "civ_5":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
		"morning_work":
			if id == "fish_7":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_3":
				return _indoor("medical_clinic", "ward_bed_2", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_5":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_4":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
			if id == "vis_3":
				return _indoor("medical_clinic", "wait_chair_2", "sit_chair", "sit_talk", "none", "none", cli_door)
		"hq561_morning":
			if id == "fish_7":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_3":
				return _indoor("medical_clinic", "ward_bed_2", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_5":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_4":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
			if id == "fish_8":
				return _indoor("medical_clinic", "wait_chair_2", "sit_chair", "sit_talk", "none", "none", cli_door)
		"noon_lunch":
			if id == "fish_7":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_3":
				return _indoor("medical_clinic", "ward_bed_2", bed_act, bed_act, "none", "none", cli_door)
			if id == "vis_3":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_5":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
		"afternoon_drill":
			if id == "fish_6":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_3":
				return _indoor("medical_clinic", "ward_bed_2", bed_act, bed_act, "none", "none", cli_door)
			if id == "civ_3":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
			if id == "vis_4":
				return _indoor("medical_clinic", "wait_chair_2", "sit_chair", "sit_talk", "none", "none", cli_door)
		"fleet_return":
			if id == "fish_6":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fish_7":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_3":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
			if id == "fam_5":
				return _indoor("medical_clinic", "wait_chair_2", "sit_chair", "sit_talk", "none", "none", cli_door)
		"sports_sunset":
			if id == "fish_6":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fish_8":
				return _indoor("medical_clinic", "ward_bed_2", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_5":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "civ_4":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
			if id == "fam_3":
				return _indoor("medical_clinic", "wait_chair_2", "sit_chair", "sit_talk", "none", "none", cli_door)
		"cultural_night":
			if id == "fish_6":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fish_8":
				return _indoor("medical_clinic", "ward_bed_2", bed_act, bed_act, "none", "none", cli_door)
			if id == "fish_7":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_5":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
		_:
			if id == "fish_6":
				return _indoor("medical_clinic", "ward_bed_1", bed_act, bed_act, "none", "none", cli_door)
			if id == "fish_8":
				return _indoor("medical_clinic", "ward_bed_2", bed_act, bed_act, "none", "none", cli_door)
			if id == "fam_5":
				return _indoor("medical_clinic", "exam_patient", bed_act, bed_act, "none", "none", cli_door)
			if id == "vis_4":
				return _indoor("medical_clinic", "wait_chair_1", "sit_chair", "sit_talk", "none", "none", cli_door)
	return {}


func _resolve_market_shopper_goal(id: String, mkt_s: int, _radar_shift: int, guard_shift: int) -> Dictionary:
	if mkt_s == 1:
		# Phien Cho Sang (06:30-10:15): 5 rotating civilians (4 aisle + 1 veranda tea stool) + 1 off-guard marine
		match id:
			"civ_1":
				return _outdoor(Vector3(-85.8, 2.48, -177.2), PI * 0.5, "market_bargain", "hand_over_bag", "none", 1.05)
			"civ_4":
				return _outdoor(Vector3(-85.8, 2.48, -182.8), PI * 0.5, "hand_over_bag", "market_bargain", "none", 1.05)
			"civ_5":
				return _outdoor(Vector3(-80.2, 2.48, -183.4), -PI * 0.5, "market_bargain", "crouch_sort_produce", "none", 1.05)
			"fam_2":
				return _outdoor(Vector3(-80.2, 2.48, -177.8), -PI * 0.5, "market_bargain", "hand_over_bag", "none", 1.05)
			"fam_6":
				return _outdoor_seat(Vector3(-85.4, 2.48, -170.68), PI, "drink_tea", "sit_idle_relaxed", "tea_cup", 0.38)
			"mar_5":
				if guard_shift == 1: # Strictly when off-guard so all 5 Guard Posts stay 100% staffed!
					return _outdoor(Vector3(-80.6, 2.48, -174.6), -PI * 0.5, "hand_over_bag", "market_bargain", "clipboard", 0.95)
			"mar_10":
				if guard_shift == 0:
					return _outdoor(Vector3(-80.6, 2.48, -174.6), -PI * 0.5, "hand_over_bag", "market_bargain", "clipboard", 0.95)
	elif mkt_s == 2:
		# Phien Cho Chieu (15:00-16:30): 5 civilians + 2 returning fishermen (2 on veranda tea stools)
		match id:
			"civ_2":
				return _outdoor(Vector3(-85.8, 2.48, -182.0), PI * 0.5, "market_bargain", "hand_over_bag", "none", 1.05)
			"civ_3":
				return _outdoor(Vector3(-80.2, 2.48, -180.6), -PI * 0.5, "hand_over_bag", "market_bargain", "none", 1.05)
			"fam_4":
				return _outdoor(Vector3(-85.8, 2.48, -175.6), PI * 0.5, "market_bargain", "hand_over_bag", "none", 1.05)
			"fam_6":
				return _outdoor(Vector3(-80.2, 2.48, -177.2), -PI * 0.5, "hand_over_bag", "market_bargain", "none", 1.05)
			"civ_6":
				return _outdoor_seat(Vector3(-85.4, 2.48, -170.68), PI, "drink_tea", "sit_idle_relaxed", "tea_cup", 0.38)
			"fish_4":
				return _outdoor_seat(Vector3(-80.6, 2.48, -170.68), PI, "drink_tea", "sit_idle_relaxed", "tea_cup", 0.38)
			"fish_5":
				return _outdoor(Vector3(-80.6, 2.48, -174.4), -PI * 0.5, "canteen_laugh_pat", "hand_over_bag", "none", 0.95)
	elif mkt_s == 3:
		# Phien Cho Toi (18:00-20:30): Evening shoppers keeping the lit market lively alongside Evening Hub!
		match id:
			"uav_crew_1":
				return _outdoor(Vector3(-85.4, 2.48, -178.4), PI * 0.5, "hand_over_bag", "market_bargain", "none", 1.05)
			"fish_5":
				return _outdoor_seat(Vector3(-80.6, 2.48, -170.68), PI, "drink_tea", "sit_idle_relaxed", "tea_cup", 0.38)
	return {}


# ==============================================================================
# GOAL BUILDER HELPERS
# ==============================================================================
func _outdoor(
	pos: Vector3,
	yaw: float,
	act: String,
	alt_act: String = "idle",
	prop: String = "none",
	patrol_r: float = 2.0,
	move_anim: String = "walk"
) -> Dictionary:
	return {
		"mode": "outdoor_spot",
		"pos": pos,
		"yaw": yaw,
		"activity": act,
		"alt_activity": alt_act,
		"prop": prop,
		"alt_prop": prop,
		"patrol_radius": patrol_r,
		"move_anim": move_anim,
		"speed": 3.8 if move_anim == "run" else 2.45,
	}


func _outdoor_seat(
	pos: Vector3,
	yaw: float,
	act: String,
	alt_act: String = "sit_talk",
	prop: String = "tea_cup",
	seat_h: float = 0.38
) -> Dictionary:
	return {
		"mode": "outdoor_spot",
		"pos": pos,
		"yaw": yaw,
		"activity": act,
		"alt_activity": alt_act,
		"prop": prop,
		"alt_prop": prop,
		"seat_height": seat_h,
		"patrol_radius": 0.0,
		"move_anim": "walk",
		"speed": 2.35,
	}


func _indoor(
	building_id: String,
	slot_name: String,
	act: String,
	alt_act: String,
	prop: String,
	alt_prop: String,
	door_pos: Vector3
) -> Dictionary:
	# Bidirectional Seated Guardrail: never mix standing/seated alt_activity on the same slot!
	var safe_alt_act := alt_act
	if HumanoidRigHelper.is_seated_activity(act) and not HumanoidRigHelper.is_seated_activity(safe_alt_act):
		safe_alt_act = "sit_talk"
	elif not HumanoidRigHelper.is_seated_activity(act) and act != "sleep_lie" and HumanoidRigHelper.is_seated_activity(safe_alt_act):
		safe_alt_act = "patrol_talk"
	return {
		"mode": "indoor",
		"building_id": building_id,
		"slot_name": slot_name,
		"activity": act,
		"alt_activity": safe_alt_act,
		"prop": prop,
		"alt_prop": alt_prop,
		"pos": door_pos,
		"yaw": 0.0,
		"move_anim": "walk",
		"speed": 2.4,
	}


func _resolve_hq_guard_goal(id: String, combat_alert: bool, parade_salute: bool) -> Dictionary:
	# IslandNPC local forward is -Z -> yaw = PI faces strictly South (+Z) out the Grand Main Gate toward Plaza!
	if id == "hq_guard_1" or id == "hq_guard_2":
		var sentry_pos := HQ_GATE_SENTRY_W if id == "hq_guard_1" else HQ_GATE_SENTRY_E
		var act := "salute" if (combat_alert or parade_salute) else "rifle_guard_shift"
		var alt := "salute" if parade_salute else "rifle_guard_shift"
		return _outdoor(sentry_pos, PI, act, alt, "rifle", 0.0, "march")

	# hq_guard_3 & hq_guard_4 walk steadily on opposite sides of the audited 4-waypoint front-courtyard loop!
	var loop_pts := _hq_patrol_loop_guard3 if id == "hq_guard_3" else _hq_patrol_loop_guard4
	if loop_pts.is_empty():
		loop_pts = PackedVector3Array(HQ_COURTYARD_PATROL_POINTS)
	return {
		"mode": "outdoor_loop",
		"loop_points": loop_pts,
		"activity": "march",
		"alt_activity": "march",
		"prop": "rifle",
		"alt_prop": "rifle",
		"move_anim": "march",
		"speed": 2.45 if combat_alert else 2.05,
		"patrol_radius": 0.0,
	}


func _build_shifted_hq_patrol_loop(rng_seed: int, start_wp_idx: int) -> PackedVector3Array:
	# Pre-aligns loop array so IslandNPC's `goal_loop_index = _rng_seed % size` starts strictly at `start_wp_idx`!
	var n := HQ_COURTYARD_PATROL_POINTS.size()
	var out := PackedVector3Array()
	out.resize(n)
	var seed_slot := rng_seed % n
	for j: int in range(n):
		out[(seed_slot + j) % n] = HQ_COURTYARD_PATROL_POINTS[(start_wp_idx + j) % n]
	return out


func _loop_jog(speed: float) -> Dictionary:
	return {
		"mode": "outdoor_loop",
		"loop_points": _jog_track_3d,
		"activity": "run",
		"alt_activity": "run",
		"prop": "none",
		"alt_prop": "none",
		"move_anim": "run",
		"speed": speed,
		"patrol_radius": 0.0,
	}


func _loop_squad_jog(speed: float) -> Dictionary:
	return {
		"mode": "outdoor_loop",
		"loop_points": _jog_track_3d,
		"activity": "squad_morning_jog",
		"alt_activity": "stretch_relax",
		"prop": "none",
		"alt_prop": "none",
		"move_anim": "squad_morning_jog",
		"speed": speed,
		"patrol_radius": 0.0,
	}


func _plaza_ceremony(px: float, pz: float) -> Dictionary:
	# [M5] Keep clear of Sovereignty Monument stepped plinth (x in [-6.8, 6.8], z in [-144.8, -131.2]) without collapsing distinct rows!
	var safe_x := px
	var safe_z := clampf(pz, -142.0, -116.0)
	if absf(safe_x) < 7.2 and safe_z < -130.8:
		safe_x = -8.5 if safe_x < 0.0 else 8.5
	# Face North toward National Flagpole at (0, -155)!
	var dir := Vector3(0.0, 2.52, -155.0) - Vector3(safe_x, 2.52, safe_z)
	var yaw := atan2(-dir.x, -dir.z)
	return _outdoor(Vector3(safe_x, 2.52, safe_z), yaw, "salute", "salute", "none", 0.0, "march")


func _vball(team: int, slot_idx: int) -> Dictionary:
	var yaw := -PI * 0.5 if team == 0 else PI * 0.5
	var role_in_team := slot_idx % 3
	var vb_act := "volleyball_set" if role_in_team == 0 else ("volleyball_dig" if role_in_team == 1 else "volleyball_play")
	var vb_alt := "volleyball_play" if role_in_team != 2 else "volleyball_dig"
	return {
		"mode": "volleyball",
		"pos": VBALL_SLOTS[slot_idx],
		"yaw": yaw,
		"activity": vb_act,
		"alt_activity": vb_alt,
		"prop": "none",
		"alt_prop": "none",
		"move_anim": "run",
		"speed": 3.8,
		"patrol_radius": 0.0,
		"volleyball_team": team,
		"volleyball_slot": slot_idx,
	}


func _resolve_oil_gas_staff_goal(id: String, phase: String) -> Dictionary:
	var og_door := _get_door_return_pos("oil_gas_hq")
	var h8_door := _get_door_return_pos("civilian_house_8")
	var h9_door := _get_door_return_pos("civilian_house_9")
	var h10_door := _get_door_return_pos("civilian_house_10")
	var h11_door := _get_door_return_pos("civilian_house_11")
	var rig_evac := (OilGasManager != null and bool(OilGasManager.get("rig_evacuated")))
	# Safe NavMesh staging points: Fuel Skid (130, 2.48, -225), Helipad H edge (122..124.5, 2.66, -260..-258.5), Naval Port PSV apron (256..264, 2.85, -6..-8)
	match id:
		"og_director":
			match phase:
				"dawn_jog":
					return _outdoor(Vector3(115.0, 2.48, -226.5), PI, "patrol_talk", "idle", "clipboard", 1.8)
				"flag_ceremony":
					return _plaza_ceremony(-10.5, -124.0)
				"noon_lunch":
					return _indoor("oil_gas_hq", "og_director_desk", "drink_tea", "sit_talk", "tea_cup", "open_book", og_door)
				"afternoon_drill":
					return _indoor("oil_gas_hq", "og_sandtable_n", "inspect_sandtable", "patrol_talk", "clipboard", "rugged_tablet", og_door)
				"sports_sunset":
					return _outdoor(Vector3(122.0, 2.48, -226.5), PI, "talk_pair", "patrol_talk", "clipboard", 2.2)
				"night_watch":
					# Distinct from mstu_2 ("sleep") and og_fso_admin ("watch_tv") in civilian_house_8
					return _indoor("civilian_house_8", "sofa_tea", "read_book_2hand", "sit_talk", "open_book", "tea_cup", h8_door)
				_:
					return _indoor("oil_gas_hq", "og_director_desk", "read_book_2hand", "sit_talk", "open_book", "tea_cup", og_door)
		"og_scada_chief":
			match phase:
				"dawn_jog":
					return _outdoor(Vector3(122.4, 2.48, -225.8), -0.45, "inspect_cargo", "patrol_talk", "rugged_tablet", 1.4)
				"noon_lunch":
					return _indoor("civilian_house_8", "eat_dinner", "eat_meal", "sit_talk", "none", "tea_cup", h8_door)
				"sports_sunset":
					return _outdoor(Vector3(114.0, 2.48, -226.5), PI, "talk_pair", "idle", "rugged_tablet", 2.0)
				_:
					return _indoor("oil_gas_hq", "og_scada_1", "type_console", "sit_talk", "none", "rugged_tablet", og_door)
		"og_geologist":
			match phase:
				"dawn_jog", "flag_ceremony":
					return _outdoor(Vector3(116.5, 2.48, -227.5), PI, "patrol_talk", "idle", "clipboard", 2.0)
				"hq561_morning":
					return _indoor("oil_gas_hq", "og_core_rack", "examine_med", "patrol_talk", "clipboard", "clipboard", og_door)
				"noon_lunch":
					return _indoor("civilian_house_9", "eat_dinner", "eat_meal", "sit_talk", "none", "tea_cup", h9_door)
				"sports_sunset":
					return _outdoor(Vector3(125.0, 2.48, -227.0), PI, "talk_pair", "wave", "clipboard", 2.2)
				"cultural_night":
					return _indoor("oil_gas_hq", "og_geology_desk", "read_book_2hand", "sit_talk", "open_book", "clipboard", og_door)
				"night_watch":
					# Distinct from mstu_3 ("sleep") in civilian_house_9
					return _indoor("civilian_house_9", "sofa_tea", "read_book_2hand", "sit_talk", "open_book", "tea_cup", h9_door)
				_:
					return _indoor("oil_gas_hq", "og_geology_desk", "type_console", "sit_talk", "none", "open_book", og_door)
		"og_hse":
			match phase:
				"dawn_jog", "flag_ceremony", "fleet_return", "sports_sunset":
					# 3.67m separated from og_logistics (128.4, -225.2) on clear Fuel Transfer apron
					return _outdoor(Vector3(131.6, 2.48, -223.4), -0.5, "radio_shoulder_check", "inspect_cargo", "walkie_talkie", 1.1)
				"morning_work":
					return _outdoor(Vector3(256.0, 2.85, -6.0), -PI * 0.5, "radio_shoulder_check", "patrol_talk", "walkie_talkie", 2.2)
				"noon_lunch":
					return _indoor("civilian_house_9", "sofa_tea", "drink_tea", "sit_talk", "tea_cup", "tea_cup", h9_door)
				_:
					return _indoor("oil_gas_hq", "og_scada_wall", "patrol_talk", "inspect_cargo", "walkie_talkie", "rugged_tablet", og_door)
		"og_drill_rot":
			match phase:
				"dawn_jog", "flag_ceremony", "sports_sunset":
					return _indoor("oil_gas_hq", "og_sandtable_n", "inspect_sandtable", "patrol_talk", "clipboard", "rugged_tablet", og_door)
				"morning_work", "fleet_return":
					return _outdoor(Vector3(122.0, 2.66, -260.0), -0.78, "patrol_talk", "wave", "rugged_tablet", 1.2)
				"hq561_morning", "noon_lunch", "afternoon_drill":
					if rig_evac:
						if phase == "afternoon_drill":
							# Avoid collision with og_director on og_sandtable_n during afternoon_drill
							return _indoor("oil_gas_hq", "og_scada_2", "type_console", "sit_talk", "none", "rugged_tablet", og_door)
						return _indoor("oil_gas_hq", "og_sandtable_n", "inspect_sandtable", "patrol_talk", "clipboard", "rugged_tablet", og_door)
					return {"mode": "offshore", "pos": Vector3(122.0, 2.66, -260.0), "activity": "idle", "prop": "none"}
				"cultural_night":
					return _indoor("oil_gas_hq", "og_scada_2", "type_console", "sit_talk", "none", "rugged_tablet", og_door)
				_:
					# Distinct from mstu_4 ("sleep") in civilian_house_10
					return _indoor("civilian_house_10", "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", h10_door)
		"og_mech_rot":
			match phase:
				"dawn_jog", "flag_ceremony":
					return _outdoor(Vector3(264.0, 2.85, -8.0), -PI * 0.5, "repair_weld", "inspect_cargo", "wrench", 1.8)
				"morning_work":
					return _indoor("oil_gas_hq", "og_sandtable_w", "inspect_sandtable", "patrol_talk", "wrench", "clipboard", og_door)
				"hq561_morning":
					return _outdoor(Vector3(124.5, 2.66, -258.5), -0.65, "patrol_talk", "idle", "wrench", 1.2)
				"noon_lunch":
					return _indoor("civilian_house_10", "eat_dinner", "eat_meal", "sit_talk", "none", "tea_cup", h10_door)
				"afternoon_drill", "fleet_return", "sports_sunset":
					if rig_evac:
						return _indoor("oil_gas_hq", "og_sandtable_w", "inspect_sandtable", "patrol_talk", "wrench", "clipboard", og_door)
					return {"mode": "offshore", "pos": Vector3(124.5, 2.66, -258.5), "activity": "idle", "prop": "none"}
				"cultural_night":
					return _outdoor(Vector3(264.0, 2.85, -8.0), -PI * 0.5, "inspect_cargo", "patrol_talk", "wrench", 1.6)
				_:
					return _indoor("oil_gas_hq", "og_scada_2", "type_console", "sit_talk", "none", "rugged_tablet", og_door)
		"og_logistics":
			match phase:
				"dawn_jog", "flag_ceremony", "morning_work", "fleet_return", "sports_sunset":
					# 3.67m separated from og_hse (131.6, -223.4) facing KamAZ fuel pickup lane
					return _outdoor(Vector3(128.4, 2.48, -225.2), -0.35, "inspect_cargo", "patrol_talk", "clipboard", 1.2)
				"hq561_morning":
					return _indoor("oil_gas_hq", "og_sandtable_w", "inspect_sandtable", "patrol_talk", "clipboard", "clipboard", og_door)
				"noon_lunch":
					# Distinct from mkt_drinks ("eat_dinner") in civilian_house_11
					return _indoor("civilian_house_11", "eat_dinner_2", "eat_meal", "sit_talk", "none", "tea_cup", h11_door)
				"night_watch":
					# Distinct from mkt_drinks ("watch_tv" 21:00-21:45 & "sleep" 21:45-05:15) in civilian_house_11
					return _indoor("civilian_house_11", "sofa_tea", "drink_tea", "sit_talk", "tea_cup", "none", h11_door)
				_:
					return _indoor("oil_gas_hq", "og_core_rack", "examine_med", "patrol_talk", "clipboard", "clipboard", og_door)
		_: # og_fso_admin
			match phase:
				"dawn_jog":
					return _outdoor(Vector3(117.0, 2.48, -226.5), PI, "talk_pair", "idle", "clipboard", 1.8)
				"noon_lunch":
					return _indoor("civilian_house_8", "sofa_tea", "drink_tea", "sit_talk", "tea_cup", "tea_cup", h8_door)
				"sports_sunset":
					return _outdoor(Vector3(112.0, 2.48, -225.5), PI, "talk_pair", "wave", "clipboard", 2.0)
				"night_watch":
					return _indoor("civilian_house_8", "watch_tv", "sit_chair", "sit_talk", "tea_cup", "none", h8_door)
				_:
					return _indoor("oil_gas_hq", "og_admin_desk", "type_console", "sit_talk", "none", "tea_cup", og_door)


func _resolve_radar_bunker_shift(id: String, radar_shift: int) -> Dictionary:
	var my_shift := 2
	if id.begins_with("radar_s1"):
		my_shift = 0
	elif id.begins_with("radar_s2"):
		my_shift = 1
	if my_shift == radar_shift:
		return {}
	var next_shift := (radar_shift + 1) % 3
	var prev_shift := (radar_shift + 2) % 3
	var is_b := id.ends_with("b")
	if my_shift == prev_shift and not is_b:
		return _indoor("bastion_ops", "bastion_console_1", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("bastion_ops"))
	if my_shift == next_shift and not is_b:
		return _indoor("s400_ops_nw", "s400_console_91n6e", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("s400_ops_nw"))
	if my_shift == prev_shift and is_b:
		return _indoor("aewc_bunker", "aewc_radar_2", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("aewc_bunker"))
	if my_shift == next_shift and is_b:
		return _indoor("s400_ops_ne", "s400_console_91n6e", "type_console", "sit_talk", "none", "clipboard", _get_door_return_pos("s400_ops_ne"))
	return {}


func _get_door_return_pos(building_id: String) -> Vector3:
	var door := InteriorManager.get_door_by_id(building_id)
	if not door.is_empty():
		return door["return_pos"]
	return Vector3(-124.0, 2.52, -200.0)


# ==============================================================================
# 61 NAMED NPC ROSTER GENERATOR (56 Island + 5 SSN-189 Submarine Crew!)
# ==============================================================================
func _spawn_all_56_npcs() -> void:
	# High-res V8.1.0 7-Faction PBR Palettes: 12 Faces, 13 Uniforms, 3D Uniform Gear, Hats & Hairstyles!
	var pal_officer_white := _make_palette("ceremonial_white", Color(0.96, 0.97, 0.99), Color(0.08, 0.14, 0.26), Color(0.94, 0.78, 0.22), "peaked_cap", Color(0.96, 0.97, 0.99), false, false, "male_adult", "fair", Color(0.20, 0.44, 0.78), "officer_k08", "", "male_fair")
	var pal_honor_guard := _make_palette("ceremonial_white", Color(0.96, 0.97, 0.99), Color(0.08, 0.14, 0.26), Color(0.96, 0.80, 0.20), "peaked_cap", Color(0.96, 0.97, 0.99), false, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "honor_guard", "", "male_tanned")
	var pal_navy_officer := _make_palette("navy_k82", Color(0.14, 0.24, 0.38), Color(0.08, 0.14, 0.26), Color(0.90, 0.76, 0.24), "field_cap", Color(0.10, 0.18, 0.32), false, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "officer_k08", "", "male_medium")
	var pal_navy_k82 := _make_palette("navy_k82", Color(0.14, 0.24, 0.38), Color(0.08, 0.14, 0.26), Color(0.88, 0.74, 0.24), "field_cap", Color(0.10, 0.18, 0.32), false, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_sailor := _make_palette("sailor_stripe", Color.WHITE, Color(0.10, 0.18, 0.32), Color(0.16, 0.38, 0.66), "sailor_cap", Color(0.95, 0.96, 0.98), true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_sub_tech := _make_palette("sailor_stripe", Color.WHITE, Color(0.08, 0.14, 0.26), Color(0.16, 0.36, 0.60), "sailor_cap", Color(0.95, 0.96, 0.98), true, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "none", "", "male_medium")
	var pal_sub_cook := _make_palette("sailor_stripe", Color.WHITE, Color(0.08, 0.14, 0.26), Color(0.16, 0.36, 0.60), "none", Color.WHITE, true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "vendor_apron", "", "male_tanned", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(0.94, 0.95, 0.96))

	# 147th Marine Brigade: Marine Camo + 3D Tactical Rig + Helmet (patrol/guard) & Pith Helmet (training/daily)
	var pal_marine := _make_palette("marine_camo", Color(0.24, 0.35, 0.20), Color(0.20, 0.30, 0.17), Color(0.32, 0.38, 0.22), "helmet", Color(0.22, 0.32, 0.18), false, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "marine_rig", "", "male_tanned")
	var pal_marine_deep := _make_palette("marine_camo", Color(0.24, 0.35, 0.20), Color(0.20, 0.30, 0.17), Color(0.32, 0.38, 0.22), "helmet", Color(0.22, 0.32, 0.18), false, false, "male_adult", "deep", Color(0.20, 0.44, 0.78), "marine_rig", "", "male_deep")
	var pal_marine_pith := _make_palette("marine_camo", Color(0.24, 0.35, 0.20), Color(0.20, 0.30, 0.17), Color(0.32, 0.38, 0.22), "pith_helmet", Color(0.26, 0.38, 0.22), true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "marine_rig", "", "male_tanned")

	# Air Defense-Air Force / Radar / S-400 / Bastion / UAV / Pilots (100% Air Force Steel-Blue, ZERO Khaki!)
	var pal_airforce_officer_headset := _make_palette("air_force", Color(0.24, 0.42, 0.62), Color(0.12, 0.20, 0.34), Color(0.92, 0.78, 0.22), "comms_headset", Color(0.16, 0.28, 0.44), false, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "officer_k08", "", "male_medium")
	var pal_airforce_tech_headset := _make_palette("air_force", Color(0.24, 0.42, 0.62), Color(0.12, 0.20, 0.34), Color(0.92, 0.78, 0.22), "comms_headset", Color(0.16, 0.28, 0.44), true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_airforce_cmd_cap := _make_palette("air_force", Color(0.24, 0.42, 0.62), Color(0.12, 0.20, 0.34), Color(0.92, 0.78, 0.22), "field_cap", Color(0.16, 0.28, 0.44), false, false, "male_adult", "fair", Color(0.20, 0.44, 0.78), "officer_k08", "", "male_fair")
	var pal_airforce_field := _make_palette("air_force", Color(0.24, 0.42, 0.62), Color(0.12, 0.20, 0.34), Color(0.92, 0.78, 0.22), "field_cap", Color(0.16, 0.28, 0.44), true, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "none", "", "male_medium")
	var pal_pilot_cmd := _make_palette("air_force", Color(0.24, 0.42, 0.62), Color(0.12, 0.20, 0.34), Color(0.95, 0.80, 0.24), "peaked_cap", Color(0.18, 0.32, 0.50), false, false, "male_adult", "fair", Color(0.20, 0.44, 0.78), "officer_k08", "", "male_fair")
	var pal_pilot_co := _make_palette("air_force", Color(0.24, 0.42, 0.62), Color(0.12, 0.20, 0.34), Color(0.92, 0.78, 0.22), "comms_headset", Color(0.16, 0.28, 0.44), false, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "officer_k08", "", "male_medium")

	# V12.0.0 Vietnam Coast Guard Palettes (Deep Maritime Navy Blue + Crisp White Cap & Gold Accents)
	var pal_csb_officer := _make_palette("coast_guard", Color(0.10, 0.24, 0.44), Color(0.08, 0.16, 0.30), Color(0.96, 0.80, 0.22), "peaked_cap", Color(0.96, 0.97, 0.99), false, false, "male_adult", "fair", Color(0.14, 0.32, 0.58), "officer_k08", "", "male_fair")
	var pal_csb_field := _make_palette("coast_guard", Color(0.10, 0.24, 0.44), Color(0.08, 0.16, 0.30), Color(0.94, 0.78, 0.22), "field_cap", Color(0.10, 0.22, 0.40), true, false, "male_adult", "tanned", Color(0.14, 0.32, 0.58), "none", "", "male_tanned")
	var pal_csb_med_fem := _make_palette("coast_guard", Color(0.10, 0.24, 0.44), Color(0.08, 0.16, 0.30), Color(0.94, 0.78, 0.22), "field_cap", Color(0.10, 0.22, 0.40), true, false, "female_adult", "fair", Color(0.14, 0.32, 0.58), "none", "hair_bun", "female_fair")

	# Military-Civilian Medical Clinic: Medical Blouse + 3D Medical Coat w/ Draped Stethoscope + Nurse Cap + Hair Bun
	var pal_doctor := _make_palette("medical_blouse", Color(0.96, 0.98, 0.99), Color(0.16, 0.32, 0.44), Color(0.86, 0.18, 0.18), "none", Color.WHITE, false, false, "male_adult", "fair", Color(0.20, 0.44, 0.78), "medical_coat", "", "male_fair")
	var pal_doctor_2 := _make_palette("medical_blouse", Color(0.94, 0.98, 0.99), Color(0.14, 0.28, 0.40), Color(0.84, 0.16, 0.18), "none", Color.WHITE, true, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "medical_coat", "", "male_medium")
	var pal_nurse_fem := _make_palette("medical_blouse", Color(0.96, 0.99, 0.99), Color(0.18, 0.40, 0.50), Color(0.86, 0.20, 0.22), "nurse_cap", Color.WHITE, true, false, "female_adult", "fair", Color(0.20, 0.44, 0.78), "medical_coat", "hair_bun", "female_fair")
	var pal_nurse_fem_2 := _make_palette("medical_blouse", Color(0.95, 0.99, 0.98), Color(0.16, 0.36, 0.48), Color(0.86, 0.18, 0.20), "nurse_cap", Color.WHITE, true, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "medical_coat", "hair_bun", "female_medium")
	var pal_medic := _make_palette("medical_blouse", Color(0.94, 0.98, 0.98), Color(0.16, 0.32, 0.38), Color(0.86, 0.18, 0.18), "field_cap", Color(0.14, 0.34, 0.42), true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "medical_coat", "", "male_tanned")

	# V10 8 Fishermen (civ_fisherman_sunshirt + khan_ran + waterproof rubber_boots + alternating non_la / boonie_hat) & Teachers / Pagoda Monk
	var pal_fisherman_nonla := _make_palette("civ_fisherman_sunshirt", Color(0.76, 0.88, 0.96), Color(0.18, 0.24, 0.30), Color(0.84, 0.72, 0.36), "non_la", Color(0.88, 0.80, 0.58), false, false, "male_adult", "deep", Color(0.20, 0.44, 0.78), "khan_ran", "", "male_deep", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "", true, Color(0.11, 0.22, 0.28))
	var pal_fisherman_boonie := _make_palette("civ_fisherman_sunshirt", Color(0.92, 0.86, 0.72), Color(0.20, 0.24, 0.28), Color(0.76, 0.64, 0.40), "boonie_hat", Color(0.38, 0.44, 0.34), false, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "khan_ran", "", "male_tanned", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "", true, Color(0.12, 0.20, 0.24))
	var pal_teacher := _make_palette("ao_dai", Color(0.76, 0.88, 0.96), Color(0.95, 0.96, 0.98), Color(0.94, 0.80, 0.34), "none", Color.WHITE, false, false, "female_adult", "fair", Color(0.20, 0.44, 0.78), "ao_dai_panels", "hair_bun", "female_fair", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_teacher_ms := _make_palette("civilian_shirt", Color(0.80, 0.90, 0.96), Color(0.16, 0.20, 0.30), Color(0.32, 0.22, 0.14), "none", Color.WHITE, false, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "none", "", "male_medium")
	var pal_monk := _make_palette("monk_robe", Color(0.56, 0.38, 0.20), Color(0.50, 0.34, 0.18), Color(0.84, 0.60, 0.18), "none", Color.WHITE, false, false, "monk_elder", "monk", Color(0.86, 0.58, 0.14), "none", "", "monk", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "elder")

	# V10 Commander Family Palettes (Phuong Anh exclusive HumanoidPhuongAnh.glb + 4 dynamic outfits; Quoc Minh & Minh Anh fresh casual homewear!)
	var pal_fam_wife := _make_palette("pa_ao_dai", Color(0.98, 0.99, 1.0), Color(0.95, 0.97, 0.99), Color(0.92, 0.80, 0.42), "none", Color.WHITE, false, false, "phuong_anh", "phuong_anh", Color(0.20, 0.44, 0.78), "pa_ao_dai", "pa_flowing_wave", "phuong_anh", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_fam_son_sch := _make_palette("school_student", Color.WHITE, Color(0.12, 0.20, 0.40), Color(0.16, 0.38, 0.74), "none", Color.WHITE, true, false, "teen_male", "fair", Color(0.16, 0.40, 0.78), "none", "", "teen_male")
	var pal_fam_son_cas := _make_palette("civ_coastal_stripe", Color(0.96, 0.98, 1.0), Color(0.16, 0.26, 0.42), Color(0.18, 0.44, 0.76), "none", Color.WHITE, true, true, "teen_male", "fair", Color(0.16, 0.40, 0.78), "none", "", "teen_male")
	var pal_fam_dau_sch := _make_palette("school_student", Color.WHITE, Color(0.14, 0.24, 0.48), Color(0.92, 0.42, 0.56), "none", Color.WHITE, true, true, "child", "child", Color(0.92, 0.44, 0.62), "school_skirt", "pigtails", "child", Color(0.08, 0.07, 0.07), Color(0.14, 0.24, 0.48))
	var pal_fam_dau_cas := _make_palette("civ_collar_blouse", Color(0.98, 0.84, 0.90), Color(0.22, 0.34, 0.56), Color(0.94, 0.46, 0.62), "none", Color.WHITE, true, true, "child", "child", Color(0.92, 0.44, 0.62), "school_skirt", "pigtails", "child", Color(0.08, 0.07, 0.07), Color(0.22, 0.34, 0.56))

	# V10 Middle-School Teen Palettes (school_student 06:15-11:30 -> fresh V10 Vietnamese coastal casual outside school!)
	var pal_mstu_m1_sch := _make_palette("school_student", Color.WHITE, Color(0.14, 0.22, 0.42), Color(0.18, 0.50, 0.34), "none", Color.WHITE, true, false, "teen_male", "medium", Color(0.18, 0.54, 0.36), "none", "", "teen_male")
	var pal_mstu_m1_cas := _make_palette("civ_coastal_stripe", Color(0.94, 0.98, 1.0), Color(0.20, 0.24, 0.32), Color(0.18, 0.50, 0.34), "none", Color.WHITE, true, true, "teen_male", "medium", Color(0.18, 0.54, 0.36), "none", "", "teen_male")
	var pal_mstu_f1_sch := _make_palette("school_student", Color.WHITE, Color(0.14, 0.22, 0.42), Color(0.88, 0.34, 0.44), "none", Color.WHITE, true, false, "teen_female", "fair", Color(0.86, 0.36, 0.48), "school_skirt", "ponytail", "teen_female", Color(0.08, 0.07, 0.07), Color(0.14, 0.22, 0.42), Color(-1.0, 0.0, 0.0), "female")
	var pal_mstu_f1_cas := _make_palette("civ_floral_midi", Color(0.98, 0.92, 0.86), Color(0.20, 0.26, 0.38), Color(0.88, 0.34, 0.44), "none", Color.WHITE, true, false, "teen_female", "fair", Color(0.86, 0.36, 0.48), "school_skirt", "ponytail", "teen_female", Color(0.08, 0.07, 0.07), Color(0.22, 0.30, 0.44), Color(-1.0, 0.0, 0.0), "female")
	var pal_mstu_m2_sch := _make_palette("school_student", Color.WHITE, Color(0.14, 0.22, 0.42), Color(0.86, 0.62, 0.18), "none", Color.WHITE, true, false, "teen_male", "tanned", Color(0.84, 0.58, 0.18), "none", "", "teen_male")
	var pal_mstu_m2_cas := _make_palette("civ_plaid_shirt", Color(0.94, 0.88, 0.78), Color(0.18, 0.24, 0.34), Color(0.86, 0.62, 0.18), "none", Color.WHITE, true, true, "teen_male", "tanned", Color(0.84, 0.58, 0.18), "none", "", "teen_male")
	var pal_mstu_f2_sch := _make_palette("school_student", Color.WHITE, Color(0.14, 0.22, 0.42), Color(0.24, 0.64, 0.72), "none", Color.WHITE, true, false, "teen_female", "medium", Color(0.22, 0.64, 0.76), "school_skirt", "bob_cut", "teen_female", Color(0.08, 0.07, 0.07), Color(0.14, 0.22, 0.42), Color(-1.0, 0.0, 0.0), "female")
	var pal_mstu_f2_cas := _make_palette("civ_ao_ba_ba_pastel", Color(0.96, 0.90, 0.64), Color(0.20, 0.26, 0.38), Color(0.24, 0.64, 0.72), "none", Color.WHITE, true, false, "teen_female", "medium", Color(0.22, 0.64, 0.76), "school_skirt", "bob_cut", "teen_female", Color(0.08, 0.07, 0.07), Color(0.20, 0.26, 0.38), Color(-1.0, 0.0, 0.0), "female")

	# V10 Vietnamese Coastal Female Adult, Delegation & Elder Palettes (100% authentic local wardrobe!)
	var pal_fem_artist := _make_palette("civ_artist_aodai_red", Color(0.68, 0.10, 0.15), Color(0.95, 0.93, 0.88), Color(0.96, 0.82, 0.26), "none", Color.WHITE, false, false, "female_adult", "fair", Color(0.20, 0.44, 0.78), "ao_dai_panels", "long_flowing", "female_fair", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_fem_lotus := _make_palette("ao_dai", Color(0.92, 0.64, 0.74), Color(0.94, 0.92, 0.95), Color(0.94, 0.78, 0.32), "none", Color.WHITE, false, false, "female_adult", "fair", Color(0.20, 0.44, 0.78), "ao_dai_panels", "bob_cut", "female_fair", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_fem_baba_lotus := _make_palette("civ_ao_ba_ba_pastel", Color(0.95, 0.74, 0.80), Color(0.18, 0.20, 0.26), Color(0.94, 0.82, 0.38), "non_la", Color(0.90, 0.82, 0.60), false, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "none", "hair_bun", "female_medium", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_fem_baba_jade := _make_palette("civ_ao_ba_ba_pastel", Color(0.64, 0.88, 0.78), Color(0.18, 0.20, 0.26), Color(0.88, 0.74, 0.30), "non_la", Color(0.90, 0.82, 0.60), false, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "none", "hair_bun", "female_medium", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_fem_floral_midi := _make_palette("civ_floral_midi", Color(0.98, 0.94, 0.88), Color(0.22, 0.26, 0.34), Color(0.92, 0.78, 0.36), "none", Color.WHITE, true, false, "female_adult", "fair", Color(0.20, 0.44, 0.78), "female_skirt", "ponytail", "female_fair", Color(0.08, 0.07, 0.07), Color(0.93, 0.87, 0.78), Color(-1.0, 0.0, 0.0), "female")
	var pal_fem_home_linen := _make_palette("civ_home_linen", Color(0.92, 0.88, 0.80), Color(0.22, 0.26, 0.32), Color(0.86, 0.72, 0.32), "non_la", Color(0.90, 0.82, 0.60), true, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "none", "bob_cut", "female_medium", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_fem_blouse_meteo := _make_palette("civ_collar_blouse", Color(0.92, 0.96, 1.0), Color(0.16, 0.22, 0.34), Color(0.24, 0.56, 0.82), "none", Color.WHITE, true, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "none", "bob_cut", "female_medium", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_fem_blouse_term := _make_palette("civ_collar_blouse", Color(0.88, 0.96, 0.96), Color(0.14, 0.20, 0.32), Color(0.18, 0.58, 0.64), "none", Color.WHITE, true, false, "female_adult", "fair", Color(0.20, 0.44, 0.78), "none", "hair_bun", "female_fair", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "female")
	var pal_elder_female := _make_palette("civ_elder_baba_female", Color(0.94, 0.88, 0.90), Color(0.18, 0.18, 0.22), Color(0.88, 0.76, 0.44), "none", Color.WHITE, false, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "none", "hair_bun", "elder_female", Color(0.60, 0.60, 0.62), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "elder")
	var pal_elder_male := _make_palette("civ_elder_linen_male", Color(0.92, 0.89, 0.82), Color(0.24, 0.26, 0.32), Color(0.46, 0.34, 0.20), "none", Color.WHITE, false, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "none", "", "elder_male", Color(0.60, 0.60, 0.62), Color(-1.0, 0.0, 0.0), Color(-1.0, 0.0, 0.0), "elder")

	# Distinct Primary-School Child Palettes (06:15-11:30 School Uniform: White shirt + Red Pioneer Scarf + Navy Trousers/School Skirt)
	var pal_stu_boy1 := _make_palette("school_student", Color.WHITE, Color(0.14, 0.24, 0.48), Color(0.16, 0.32, 0.62), "none", Color.WHITE, true, true, "child", "child", Color(0.18, 0.46, 0.84), "none", "", "child")
	var pal_stu_girl1 := _make_palette("school_student", Color.WHITE, Color(0.14, 0.24, 0.48), Color(0.86, 0.22, 0.26), "none", Color.WHITE, true, true, "child", "child", Color(0.88, 0.28, 0.38), "school_skirt", "pigtails", "child", Color(0.08, 0.07, 0.07), Color(0.14, 0.24, 0.48))
	var pal_stu_boy2 := _make_palette("school_student", Color.WHITE, Color(0.14, 0.24, 0.48), Color(0.18, 0.56, 0.34), "none", Color.WHITE, true, true, "child", "child", Color(0.20, 0.66, 0.38), "none", "", "child")
	var pal_stu_girl2 := _make_palette("school_student", Color.WHITE, Color(0.14, 0.24, 0.48), Color(0.92, 0.56, 0.18), "none", Color.WHITE, true, true, "child", "child", Color(0.94, 0.46, 0.58), "school_skirt", "ponytail", "child", Color(0.08, 0.07, 0.07), Color(0.14, 0.24, 0.48))
	var pal_stu_boy3 := _make_palette("school_student", Color.WHITE, Color(0.14, 0.24, 0.48), Color(0.88, 0.68, 0.16), "none", Color.WHITE, true, true, "child", "child", Color(0.94, 0.72, 0.18), "none", "", "child")
	var pal_stu_girl3 := _make_palette("school_student", Color.WHITE, Color(0.14, 0.24, 0.48), Color(0.24, 0.64, 0.78), "none", Color.WHITE, true, true, "child", "child", Color(0.28, 0.72, 0.86), "school_skirt", "bob_cut", "child", Color(0.08, 0.07, 0.07), Color(0.14, 0.24, 0.48))

	# V10 Casual Home/After-School Child Palettes (< 06:15 & >= 11:30: Coastal Stripes / Collar Blouse / Linen / Floral / Plaid / Taro Pastel!)
	var pal_stu_casual1 := _make_palette("civ_coastal_stripe", Color(0.96, 0.98, 1.0), Color(0.16, 0.34, 0.54), Color(0.18, 0.46, 0.80), "none", Color.WHITE, true, true, "child", "child", Color(0.18, 0.46, 0.84), "none", "", "child")
	var pal_stu_casual2 := _make_palette("civ_collar_blouse", Color(0.96, 0.78, 0.86), Color(0.24, 0.38, 0.62), Color(0.94, 0.38, 0.54), "none", Color.WHITE, true, true, "child", "child", Color(0.88, 0.28, 0.38), "school_skirt", "pigtails", "child", Color(0.08, 0.07, 0.07), Color(0.24, 0.38, 0.62))
	var pal_stu_casual3 := _make_palette("civ_home_linen", Color(0.96, 0.90, 0.74), Color(0.16, 0.40, 0.44), Color(0.92, 0.62, 0.14), "none", Color.WHITE, true, true, "child", "child", Color(0.20, 0.66, 0.38), "none", "", "child")
	var pal_stu_casual4 := _make_palette("civ_floral_midi", Color(0.98, 0.92, 0.84), Color(0.18, 0.28, 0.46), Color(0.94, 0.48, 0.22), "none", Color.WHITE, true, true, "child", "child", Color(0.94, 0.46, 0.58), "school_skirt", "ponytail", "child", Color(0.08, 0.07, 0.07), Color(0.18, 0.28, 0.46))
	var pal_stu_casual5 := _make_palette("civ_plaid_shirt", Color(0.86, 0.94, 1.0), Color(0.32, 0.36, 0.30), Color(0.22, 0.62, 0.88), "none", Color.WHITE, true, true, "child", "child", Color(0.94, 0.72, 0.18), "none", "", "child")
	var pal_stu_casual6 := _make_palette("civ_ao_ba_ba_pastel", Color(0.84, 0.74, 0.94), Color(0.30, 0.28, 0.50), Color(0.56, 0.42, 0.78), "none", Color.WHITE, true, true, "child", "child", Color(0.28, 0.72, 0.86), "school_skirt", "bob_cut", "child", Color(0.08, 0.07, 0.07), Color(0.30, 0.28, 0.50))

	# V10 Distinct Male Civilian, Technician, Press & Delegation Palettes (ZERO monotonous casual_polo!)
	var pal_civ_plaid_a := _make_palette("civ_plaid_shirt", Color(0.88, 0.94, 0.90), Color(0.26, 0.30, 0.36), Color(0.42, 0.28, 0.16), "none", Color.WHITE, true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_civ_plaid_b := _make_palette("civ_plaid_shirt", Color(0.94, 0.86, 0.78), Color(0.36, 0.34, 0.28), Color(0.42, 0.28, 0.16), "none", Color.WHITE, true, true, "male_adult", "medium", Color(0.20, 0.44, 0.78), "none", "", "male_medium")
	var pal_civ_plaid_c := _make_palette("civ_plaid_shirt", Color(0.84, 0.90, 0.96), Color(0.22, 0.26, 0.34), Color(0.40, 0.28, 0.18), "none", Color.WHITE, true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_civ_stripe_a := _make_palette("civ_coastal_stripe", Color(0.96, 0.98, 1.0), Color(0.42, 0.38, 0.32), Color(0.20, 0.42, 0.68), "none", Color.WHITE, true, true, "male_adult", "medium", Color(0.20, 0.44, 0.78), "none", "", "male_medium")
	var pal_civ_stripe_b := _make_palette("civ_coastal_stripe", Color(0.92, 0.96, 0.98), Color(0.18, 0.24, 0.34), Color(0.18, 0.46, 0.70), "none", Color.WHITE, true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_civ_util_elec := _make_palette("civilian_shirt", Color(0.42, 0.56, 0.70), Color(0.22, 0.26, 0.32), Color(0.42, 0.28, 0.16), "none", Color.WHITE, true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_civ_meteo_male := _make_palette("civilian_shirt", Color(0.46, 0.66, 0.58), Color(0.20, 0.25, 0.32), Color(0.36, 0.24, 0.14), "none", Color.WHITE, true, false, "male_adult", "medium", Color(0.20, 0.44, 0.78), "none", "", "male_medium")
	var pal_civ_postal_male := _make_palette("civilian_shirt", Color(0.88, 0.76, 0.38), Color(0.18, 0.24, 0.34), Color(0.36, 0.24, 0.14), "none", Color.WHITE, true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "none", "", "male_tanned")
	var pal_vis_press := _make_palette("civ_press_vest", Color(0.95, 0.95, 0.93), Color(0.22, 0.24, 0.28), Color(0.84, 0.68, 0.24), "none", Color.WHITE, true, false, "male_adult", "fair", Color(0.20, 0.44, 0.78), "press_camera", "", "male_fair")
	var pal_vis_delegate := _make_palette("civilian_shirt", Color(0.86, 0.91, 0.96), Color(0.18, 0.22, 0.30), Color(0.36, 0.24, 0.14), "none", Color.WHITE, false, false, "male_adult", "fair", Color(0.20, 0.44, 0.78), "none", "", "male_fair")

	# V10 Market Vendors & Open-Air Canteen Owner (civ_vendor_pattern + colorful 1-DC 3D vendor_apron + non_la for veggie vendor!)
	var pal_vendor_seafood := _make_palette("civ_vendor_pattern", Color(0.86, 0.94, 0.98), Color(0.18, 0.22, 0.30), Color(0.92, 0.78, 0.34), "none", Color.WHITE, true, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "vendor_apron", "hair_bun", "female_medium", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(0.14, 0.42, 0.68), "female")
	var pal_vendor_veggie := _make_palette("civ_vendor_pattern", Color(0.88, 0.96, 0.88), Color(0.20, 0.24, 0.28), Color(0.88, 0.76, 0.32), "non_la", Color(0.90, 0.82, 0.60), true, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "vendor_apron", "hair_bun", "female_medium", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(0.20, 0.50, 0.28), "female")
	var pal_vendor_drinks := _make_palette("civ_vendor_pattern", Color(0.96, 0.92, 0.82), Color(0.24, 0.28, 0.34), Color(0.76, 0.22, 0.20), "none", Color.WHITE, true, false, "male_adult", "tanned", Color(0.20, 0.44, 0.78), "vendor_apron", "", "male_tanned", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(0.70, 0.18, 0.18))
	var pal_canteen_owner := _make_palette("civ_vendor_pattern", Color(0.98, 0.86, 0.84), Color(0.20, 0.26, 0.36), Color(0.94, 0.82, 0.38), "none", Color.WHITE, true, false, "female_adult", "medium", Color(0.20, 0.44, 0.78), "vendor_apron", "ponytail", "female_medium", Color(0.08, 0.07, 0.07), Color(-1.0, 0.0, 0.0), Color(0.16, 0.48, 0.40), "female")

	# V8.4.0 Oil & Gas Branch & Offshore Rig Rotational Crew Palettes (Wave 1 oil_ops_navy / oil_engineer_orange + hard_hat_* + safety_vest!)
	var pal_og_ops_white := _make_palette("oil_ops_navy", Color(0.11, 0.20, 0.34), Color(0.08, 0.14, 0.24), Color(0.94, 0.74, 0.16), "hard_hat_white", Color(0.95, 0.96, 0.98), false, false, "male_adult", "fair", Color(0.14, 0.28, 0.48), "none", "", "male_fair")
	var pal_og_ops_fem_hat := _make_palette("oil_ops_navy", Color(0.11, 0.20, 0.34), Color(0.08, 0.14, 0.24), Color(0.94, 0.74, 0.16), "hard_hat_white", Color(0.95, 0.96, 0.98), false, false, "female_adult", "fair", Color(0.14, 0.28, 0.48), "none", "hair_bun", "female_fair")
	var pal_og_hse_red := _make_palette("oil_engineer_orange", Color(0.88, 0.36, 0.10), Color(0.76, 0.30, 0.08), Color(0.95, 0.96, 0.98), "hard_hat_red", Color(0.86, 0.18, 0.16), false, false, "male_adult", "tanned", Color(0.82, 0.34, 0.10), "safety_vest", "", "male_tanned")
	var pal_og_drill_yel := _make_palette("oil_engineer_orange", Color(0.88, 0.36, 0.10), Color(0.76, 0.30, 0.08), Color(0.95, 0.96, 0.98), "hard_hat_yellow", Color(0.95, 0.76, 0.14), false, false, "male_adult", "tanned", Color(0.82, 0.34, 0.10), "safety_vest", "", "male_tanned")
	var pal_og_mech_yel := _make_palette("oil_engineer_orange", Color(0.88, 0.36, 0.10), Color(0.76, 0.30, 0.08), Color(0.95, 0.96, 0.98), "hard_hat_yellow", Color(0.95, 0.76, 0.14), false, false, "male_adult", "medium", Color(0.82, 0.34, 0.10), "none", "", "male_medium")
	var pal_og_log_yel := _make_palette("oil_ops_navy", Color(0.11, 0.20, 0.34), Color(0.08, 0.14, 0.24), Color(0.94, 0.74, 0.16), "hard_hat_yellow", Color(0.95, 0.76, 0.14), false, false, "male_adult", "medium", Color(0.14, 0.28, 0.48), "safety_vest", "", "male_medium")
	var pal_og_fso_fem := _make_palette("oil_ops_navy", Color(0.11, 0.20, 0.34), Color(0.08, 0.14, 0.24), Color(0.94, 0.74, 0.16), "none", Color.WHITE, false, false, "female_adult", "medium", Color(0.14, 0.28, 0.48), "none", "ponytail", "female_medium")

	var roster: Array[Dictionary] = [
		# --- 1. Command & Staff (12 Continuous 24/7 HQ Officers & Staff across 2-Story HQ Command + Logistics + Personnel) ---
		{"id": "cmd_cos", "name": "Trung tá Nguyễn Quang Hùng", "role": "Phó Chỉ huy trưởng kiêm Tham mưu trưởng", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_cos_1", "appearance": pal_officer_white, "area_report": "Sở Chỉ Huy Liên Hợp 2 tầng vận hành 100%, 3 màn hình tác chiến cập nhật trực tiếp HQ-179, CSB 8002, CSB 8005, Kilo 636 HQ-182, UAV-01 và phi đội tiêm kích Su-30MK2!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Ban Tham mưu trực 24/24 tại Tầng 1 và Tầng 2 Sở Chỉ Huy, toàn đảo duy trì SSCĐ cấp 1!", "Các trận địa S-400 Tây Bắc, Đông Bắc và Bastion-P Đông Nam đều đồng bộ tọa độ với Sở Chỉ Huy!", "Mời Thủ Trưởng lên Phòng Họp Tầng 2 chủ trì giao ban hoặc kiểm tra 3 màn hình tác chiến lớn!"])},
		{"id": "cmd_pol", "name": "Thượng tá Trần Văn Bình", "role": "Chính ủy Quần đảo Trường Sa", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_pol_1", "appearance": pal_officer_white, "area_report": "Tinh thần 88 cán bộ chiến sĩ trên Đảo Trường Sa Lớn, kíp tàu, phi đội, Nhà Giàn DK1/15 và 11 hộ dân Thị trấn đạt mức rất cao!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng, tinh thần 88 cán bộ chiến sĩ toàn đảo, kíp tàu, phi đội và 5 chiến sĩ DK1/15 rất vững vàng!", "Phòng Chính ủy Tầng 2 P.201 luôn sẵn sàng chuẩn bị nghị quyết Đảng ủy và công tác đón đoàn đất liền!", "Tối nay 18h30 mời Thủ Trưởng dự Đêm Văn Nghệ giao lưu quân dân tại Nhà Văn Hóa!"])},
		{"id": "cmd_ops", "name": "Thiếu tá Lê Minh Tuấn", "role": "Trưởng ban Tác chiến · Sở Chỉ Huy", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_ops_2", "appearance": pal_navy_officer, "area_report": "Ban Tác chiến theo dõi chặt chẽ Kỳ hạm HQ-179, CSB 8002, CSB 8005 (Damen OPV 1800), Kilo 636 HQ-182 và toàn bộ không phận ADIZ!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hải đồ tác chiến cập nhật liên tục vị trí HQ-179, CSB 8002, CSB 8005, Kilo 636 HQ-182 và HQ-571!", "Biên đội Cảnh Sát Biển CSB 8002 & CSB 8005 cùng Kỳ hạm HQ-179 bảo vệ an toàn bà con ngư dân ngoài khơi!", "Mọi lệnh điều động hạm đội từ Bảng Chỉ Huy Chiến Thuật đều truyền thẳng tới đài chỉ huy tàu tức thì!"])},
		{"id": "hq_comms", "name": "Thượng sĩ Vũ Đức Mạnh", "role": "Chiến sĩ Thông tin Điện đài · Sở Chỉ Huy", "group": "military", "military": true, "home": "hq_command", "work": "hq_command", "slot": "hq_radio_slot", "appearance": pal_sailor, "area_report": "Đài vô tuyến HF/VHF kết nối thông suốt 24/24 với Nhà Giàn DK1/15, Song Tử Tây, Sinh Tồn và Bộ Tư lệnh Vùng 4 Hải quân!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Kênh vô tuyến HF/VHF với Nhà Giàn DK1/15 và Vùng 4 Hải quân rõ nét 100%!", "Tín hiệu liên lạc trực thăng tiếp tế VN-8618 và đài canh cứu hộ biển luôn giữ thông suốt từng giây!", "Thủ Trưởng có thể bấm [E] ngay tại Đài Radio để trao đổi trực tiếp với Đại úy Lê Văn Hùng ngoài DK1/15!"])},
		{"id": "hq_aide", "name": "Binh nhất Nguyễn Hữu Tài", "role": "Chiến sĩ Văn thư · Phục vụ Sở Chỉ Huy", "group": "military", "military": true, "home": "hq_command", "work": "hq_command", "slot": "hq_aide_slot", "appearance": pal_sailor, "area_report": "Sổ trực ban, điện mật từ Bộ Tư lệnh Vùng 4 và ấm trà nóng luôn sẵn sàng phục vụ Thủ Trưởng cùng kíp trực Sở Chỉ Huy!", "dialogues": PackedStringArray(["Em báo cáo Thủ Trưởng! Sổ trực ban tổng hợp và công điện mới từ Vùng 4 đã xếp gọn trên bàn Văn thư!", "Mời Thủ Trưởng dùng chén trà nóng Trường Sa, các đồng chí sĩ quan trực ban đang bám sát 3 màn hình tác chiến!", "Đường dây nóng màu đỏ Vùng 4 và máy in lệnh chiến thuật hoạt động ổn định 100% ạ!"])},
		{"id": "cmd_log", "name": "Thiếu tá Phạm Quốc Khánh", "role": "Trưởng ban Hậu cần · Kho Tiếp Tế", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_log_2", "appearance": pal_navy_officer, "area_report": "Kho Hậu Cần & Tiếp Tế dự trữ lương thực, nước ngọt RO, nhiên liệu DO & hàng DK1/15 đủ 90 ngày, xe tải KamAZ-65224 sẵn sàng chuyển hàng!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Kho Hậu Cần đã kiểm kê đủ 6 nhóm vật tư, xe tải KamAZ-65224 sẵn sàng lệnh điều vận!", "Rau xanh vườn đảo, hải sản Âu Tàu và hàng tàu HQ-571 vừa nhập kho bảo quản đạt chuẩn 100%!"])},
		{"id": "hq_personnel", "name": "Thiếu tá Hoàng Minh Đức", "role": "Trưởng ban Quân lực · Sở Chỉ Huy", "group": "military", "military": true, "home": "marine_barracks", "work": "hq_command", "slot": "hq_personnel_slot", "appearance": pal_officer_white, "area_report": "Phòng Quân Lực quản lý chặt chẽ hồ sơ 88 cán bộ chiến sĩ toàn đảo, kíp tàu và phi đội, theo dõi điểm thành tích rèn luyện và trình Thủ trưởng Quốc Thông ký quyết định thăng quân hàm, điều động vị trí công tác!", "dialogues": PackedStringArray(["Báo cáo Thủ trưởng Quốc Thông! Phòng Quân Lực quản lý đủ hồ sơ 88 cán bộ chiến sĩ toàn đảo, kíp tàu và phi đội, luôn cập nhật từng ngày trực và điểm thành tích!", "Tôi vừa rà soát danh sách thành tích thi đua của 88 cán bộ chiến sĩ toàn đảo, kíp tàu và phi đội để lập hồ sơ đề nghị thăng quân hàm chờ Thủ trưởng Quốc Thông phê duyệt!", "Mời Thủ trưởng xem Bảng Quân số trên tường hoặc bấm [E] tại Bàn Hồ sơ Quân lực để kiểm tra quân hàm, đề nghị thăng hàm và điều động chốt trực!"])},
		{"id": "cmd_dpol", "name": "Trung tá Đỗ Mạnh Cường", "role": "Phó Chính ủy Đảo", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_pol_2", "appearance": pal_officer_white, "area_report": "Công tác Đảng, công tác chính trị, tuyên truyền biển đảo và phong trào thi đua quyết thắng trên toàn đảo duy trì nền nếp vững chắc!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Công tác giáo dục chính trị tư tưởng cho 88 cán bộ chiến sĩ toàn đảo, kíp tàu và phi đội đạt kết quả rất tốt!", "Em vừa hoàn thiện báo cáo công tác dân vận và kế hoạch đón đoàn công tác đất liền trình Thủ Trưởng và Chính ủy xem xét!"])},
		{"id": "cmd_dlog", "name": "Trung tá Vũ Văn Quyết", "role": "Phó Chỉ huy trưởng Hậu cần - Kỹ thuật", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_log_1", "appearance": pal_officer_white, "area_report": "Bảo đảm hậu cần - kỹ thuật đồng bộ cho tàu chiến, máy bay, trạm điện mặt trời, máy lọc nước RO và kho dự trữ chiến lược 90 ngày!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hệ thống bảo đảm kỹ thuật tàu HQ-179, CSB 8002, CSB 8005, Kilo 636 và sân bay 09/27 đạt hệ số kỹ thuật 1.0!", "Nguồn dầu DO từ Cụm Dầu khí Đại Hùng-TS và Kho Hậu cần cân đối ổn định cho toàn bộ phương tiện!"])},
		{"id": "cmd_pol_chief", "name": "Thiếu tá Ngô Thanh Hải", "role": "Chủ nhiệm Chính trị · Sở Chỉ Huy", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_ops_1", "appearance": pal_officer_white, "area_report": "Ban Chính trị tổ chức tốt sinh hoạt văn hóa tinh thần, thư viện Nhà Văn Hóa, đêm văn nghệ và phong trào quân dân đoàn kết!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Đời sống văn hóa tinh thần của chiến sĩ và bà con thị trấn ngày càng phong phú, phấn khởi!", "Các ấn phẩm báo chí đất liền và kịch bản giao lưu văn nghệ đón đoàn công tác đã chuẩn bị chu đáo!"])},
		{"id": "hq_c4isr", "name": "Đại úy Bùi Quốc Anh", "role": "Trưởng ban Thông tin - C4ISR", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "office_c4isr_1", "appearance": pal_navy_officer, "area_report": "Mạng chỉ huy tự động C4ISR và đường truyền dữ liệu Link-T kết nối thời gian thực 16 mục tiêu giữa HQ-179, AEW&C 8904, S-400 và Sở Chỉ Huy!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Mạng C4ISR Link-T đồng bộ 100% radar Poliment HQ-179, C-295 AEW&C 8904 và Trạm Radar 11 không có độ trễ!", "Hệ thống camera an ninh toàn đảo và mã hóa đường truyền chỉ huy vận hành an toàn tuyệt đối!"])},
		{"id": "hq_duty_off", "name": "Đại úy Nguyễn Văn Hưng", "role": "Sĩ quan Trực ban Tác chiến · SCH", "group": "military", "military": true, "home": "guest_house", "work": "hq_command", "slot": "briefing_1", "appearance": pal_navy_officer, "area_report": "Kíp trực ban tác chiến Sở Chỉ Huy trực 24/7 tại Sa bàn 3D Tầng 1, sẵn sàng chuyển cấp báo động và điều động lực lượng SAR trong 30 giây!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Ca trực ban Tác chiến Tầng 1 theo dõi sát mọi diễn biến trên biển và trên không quanh quần đảo!", "Toàn bộ tín hiệu cấp cứu SAR, lịch bay ATC 09/27 và lịch họp giao ban Tầng 2 đều được cập nhật liên tục!"])},

		# --- 2. Radar Ops 3 Shifts × 2 (6 — Air Defense-Air Force Steel Blue + Comms Headset!) ---
		{"id": "radar_s1a", "name": "Thượng úy Đỗ Hoàng Nam", "role": "Trực Radar Ca 1 (00–08h)", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_1", "appearance": pal_airforce_officer_headset, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Ca trực đêm Radar quét 360° sạch mục tiêu lạ!", "Vòng quét PPI hiển thị rõ đường bay CASA-212 và tàu cá ngư dân ta!"])},
		{"id": "radar_s1b", "name": "Trung sĩ Vũ Đình Hải", "role": "Trắc thủ Radar Ca 1", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_2", "appearance": pal_airforce_tech_headset, "dialogues": PackedStringArray(["Thưa Thủ Trưởng, thiết bị máy hỏi – đáp hoạt động ổn định 100%!"])},
		{"id": "radar_s2a", "name": "Trung úy Bùi Văn Long", "role": "Trực Radar Ca 2 (08–16h)", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_1", "appearance": pal_airforce_officer_headset, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng, tàu HQ-571 đang bám đúng luồng dẫn thủy vào Cảng Đất Liền!"])},
		{"id": "radar_s2b", "name": "Hạ sĩ Ngô Quốc Bảo", "role": "Trắc thủ Radar Ca 2", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_2", "appearance": pal_airforce_tech_headset, "dialogues": PackedStringArray(["Báo cáo Thủ trưởng! Hết ca 16h em xin phép ra sân bóng chuyền cùng anh em ạ!"])},
		{"id": "radar_s3a", "name": "Thượng úy Nguyễn Tiến Dũng", "role": "Trực Radar Ca 3 (16–24h)", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_1", "appearance": pal_airforce_officer_headset, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Ca tối trực 100% quân số, theo dõi sát mọi hải trình ban đêm!"])},
		{"id": "radar_s3b", "name": "Trung sĩ Hoàng Mạnh Cường", "role": "Trắc thủ Radar Ca 3", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_3", "appearance": pal_airforce_tech_headset, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng, màn hình Sonar & Radar tầm xa đồng bộ hoàn hảo!"])},

		# --- 3. Brigade 147 Naval Infantry Marines (10 — Camo + Marine Rig + Helmet / Pith Helmet Mix!) ---
		{"id": "mar_1", "name": "Đại úy Trần Quốc Việt", "role": "Đại đội trưởng HQĐB 147", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Lữ đoàn 147 sẵn sàng cơ động chiến đấu trong 3 phút!", "14h chiều nay đơn vị phối hợp diễn tập nâng bệ S-400 và Bastion-P!"])},
		{"id": "mar_2", "name": "Thượng úy Lê Xuân Thành", "role": "Trung đội trưởng HQĐB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine_pith, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng, anh em vượt tường 2m và rào kẽm gai đạt thành tích giỏi!"])},
		{"id": "mar_3", "name": "Trung sĩ Nguyễn Văn Kiên", "role": "Chiến sĩ HQĐB 147", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Ca gác đảm bảo tuyệt đối an toàn mục tiêu!"])},
		{"id": "mar_4", "name": "Hạ sĩ Phạm Đức Mạnh", "role": "Xạ thủ S-400 / HQĐB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine_deep, "dialogues": PackedStringArray(["Báo cáo Thủ trưởng! Chốt trực luôn giữ vững tay súng bảo vệ bầu trời đảo!"])},
		{"id": "mar_5", "name": "Binh nhất Đặng Minh Hiếu", "role": "Kỹ thuật xe tăng PT-76", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine_pith, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng, động cơ PT-76 và BTR-60PB vừa được bảo dưỡng chống hơi muối biển!"])},
		{"id": "mar_6", "name": "Trung úy Hoàng Văn Lâm", "role": "Sĩ quan Bảo vệ Cột Mốc", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Đứng gác bên Cột Mốc Chủ Quyền Trường Sa là niềm tự hào lớn nhất đời lính ạ!"])},
		{"id": "mar_7", "name": "Thượng sĩ Vũ Quang Huy", "role": "Tiểu đội trưởng HQĐB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine_pith, "dialogues": PackedStringArray(["Sáng chạy 1.05km, chiều bóng chuyền 3v3 — lính Trường Sa dẻo dai lắm Thủ Trưởng ơi!"])},
		{"id": "mar_8", "name": "Trung sĩ Bùi Thanh Tùng", "role": "Chiến sĩ Bastion-P", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Bệ phóng tên lửa bờ Bastion-P sẵn sàng nhận lệnh!"])},
		{"id": "mar_9", "name": "Hạ sĩ Phan Trọng Nghĩa", "role": "Chiến sĩ HQĐB 147", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine_deep, "dialogues": PackedStringArray(["Nghiêm! Báo cáo Thủ Trưởng, ca trực thay phiên 4 tiếng chặt chẽ không rời vị trí!"])},
		{"id": "mar_10", "name": "Binh nhất Tạ Công Danh", "role": "Thợ máy BTR-60PB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine_pith, "dialogues": PackedStringArray(["Thủ Trưởng cứ yên tâm, đội xe Kamaz và BTR-60PB lúc nào cũng nổ máy êm ru!"])},

		# --- 4. Aviation, Meteo & Mainland Terminal (6) ---
		{"id": "av_1", "name": "Thiếu tá Nguyễn Hồng Phong", "role": "Sĩ quan Không phận & Cảnh báo sớm", "group": "aviation", "military": true, "home": "aewc_bunker", "work": "aewc_bunker", "slot": "aewc_atc_5", "appearance": pal_airforce_officer_headset, "area_report": "Hầm Chỉ Huy Cảnh Báo Sớm & Phòng Không hợp nhất 100% tín hiệu C-295 AEW&C 8904, Radar đảo, UAV-01 và điều hành bay ĐB 09/27!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Đài Hiệp đồng ATC trong Hầm Cảnh Báo Sớm bám sát C-295M 8901, C-295 AEW&C 8904, CASA-212 và UAV-01!", "Đường băng 09/27 và sân đỗ H sạch gọn, sẵn sàng đón tàu bay vận tải và xuất kích cảnh giới 24/7!", "Ba trận địa tên lửa S-400 và Bastion-P luôn đồng bộ tham số mục tiêu trực tiếp từ Hầm C4ISR!"])},
		{"id": "av_2", "name": "Thượng úy Lý Văn Quân", "role": "Kỹ thuật Hàng không C-295 & CASA-212", "group": "aviation", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_airforce_field, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng, tổ kỹ thuật vừa kiểm tra động cơ PW127G cho C-295M 8901 tại Stand 1 và CASA-212 trước Hangar!", "Đĩa radar EL/W-2090 của C-295 AEW&C 8904 trong Nhà vòm Stand 2 đã hiệu chuẩn đạt chuẩn sẵn sàng xuất kích!"])},
		{"id": "met_1", "name": "Kỹ sư Trịnh Văn Hậu", "role": "Trưởng Trạm Khí Tượng", "group": "aviation", "military": false, "home": "meteo_station", "work": "meteo_station", "slot": "meteo_barograph", "appearance": pal_civ_meteo_male, "dialogues": PackedStringArray(["Chào Thủ Trưởng! Khí áp kế báo thời tiết Trường Sa 24h tới rất thuận lợi cho tàu thuyền!", "Dữ liệu gió và sóng biển được phát điện về đất liền mỗi 3 tiếng ạ!"])},
		{"id": "met_2", "name": "Chị Đinh Thị Mai", "role": "Quan trắc viên Khí tượng", "group": "aviation", "military": false, "home": "guest_house", "work": "meteo_station", "slot": "meteo_radio", "appearance": pal_fem_blouse_meteo, "dialogues": PackedStringArray(["Em chào Thủ Trưởng! Em vừa đo tốc độ gió ngoài cầu cảng xong ạ!"])},
		{"id": "term_1", "name": "Chị Nguyễn Thị Thu Hà", "role": "Nhân viên Cảng Khách", "group": "aviation", "military": false, "home": "guest_house", "work": "mainland_terminal", "slot": "ticket_desk", "appearance": pal_fem_blouse_term, "dialogues": PackedStringArray(["Chào Thủ Trưởng! Bảng LED Nhà Ga đã cập nhật lịch tàu HQ-571 cập bến 08:30 và 15:00 rồi ạ!"])},
		{"id": "term_2", "name": "Anh Cao Minh Đức", "role": "Bưu tá Bưu cục Trường Sa", "group": "aviation", "military": false, "home": "guest_house", "work": "mainland_terminal", "slot": "postal_sort", "appearance": pal_civ_postal_male, "dialogues": PackedStringArray(["Thủ Trưởng ơi, tàu đất liền vừa mang hơn 200 lá thư tay và bưu kiện cho cán bộ chiến sĩ!"])},

		# --- 5. HQ-561 Mainland Visitors (4) ---
		{"id": "vis_1", "name": "Nhà báo Trần Thanh Tùng", "role": "Đoàn Công tác Đất liền", "group": "visitor", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_vis_press, "dialogues": PackedStringArray(["Chào Thủ Trưởng! Đặt chân lên Trường Sa Lớn xanh mát thế này thật sự xúc động quá!", "Tôi vừa chụp được bộ ảnh bình minh Cột Mốc Chủ Quyền tuyệt đẹp!"])},
		{"id": "vis_2", "name": "NSƯT Phạm Ngọc Anh", "role": "Đoàn Văn công Đất liền", "group": "visitor", "military": false, "home": "guest_house", "work": "library_hall", "appearance": pal_fem_artist, "dialogues": PackedStringArray(["Tối nay 18h30 mời Thủ Trưởng ghé Nhà Văn Hóa nghe bọn em hát Nơi Đảo Xa nhé!"])},
		{"id": "vis_3", "name": "Kỹ sư Lê Hoàng Việt", "role": "Đoàn Công tác Hà Nội", "group": "visitor", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_vis_delegate, "dialogues": PackedStringArray(["Hệ thống điện mặt trời và lọc nước ngọt trên đảo hiện đại ngoài sức tưởng tượng, thưa Thủ Trưởng!"])},
		{"id": "vis_4", "name": "Chị Võ Thị Kim Ngân", "role": "Đoàn Đại biểu TP.HCM", "group": "visitor", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_fem_lotus, "dialogues": PackedStringArray(["Các em nhỏ ở Trường Tiểu - Trung Học Trường Sa lễ phép và học giỏi lắm anh Thủ Trưởng ạ!"])},

		# --- 6. 8 Fishing Lock Fishermen (Ngư dân Âu Tàu) ---
		{"id": "fish_1", "name": "Thuyền trưởng Huỳnh Văn Ba", "role": "Ngư dân Bình Định", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_nonla, "dialogues": PackedStringArray(["Cảm ơn Thủ Trưởng và bộ đội nhiều lắm! Có Âu Tàu Trường Sa bà con yên tâm vươn khơi!", "Chiều nay 15h tàu cá tụi tôi cập bến đầy khoang cá ngừ đại dương luôn!"])},
		{"id": "fish_2", "name": "Anh Nguyễn Văn Tèo", "role": "Ngư dân Quảng Ngãi", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_boonie, "dialogues": PackedStringArray(["Thủ Trưởng ơi, nước ngọt và đá cây ở Âu Tàu cấp miễn phí quý hơn vàng giữa biển khơi!"])},
		{"id": "fish_3", "name": "Chú Võ Minh Tâm", "role": "Ngư dân Phú Yên", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_nonla, "dialogues": PackedStringArray(["Tàu tôi vừa vào Trạm Thu Mua cân xong mẻ mực lá tươi rói, mời Thủ Trưởng thưởng thức!"])},
		{"id": "fish_4", "name": "Anh Lê Thanh Hải", "role": "Ngư dân Khánh Hòa", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_boonie, "dialogues": PackedStringArray(["Chào Thủ Trưởng! Gió lặng thế này mai 5h sáng tụi em lại ra khơi bám ngư trường!"])},
		{"id": "fish_5", "name": "Anh Trần Văn Khá", "role": "Ngư dân Bình Thuận", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_nonla, "dialogues": PackedStringArray(["Nghe đài khí tượng đảo báo biển êm nên anh em thuyền viên phấn khởi lắm!"])},
		{"id": "fish_6", "name": "Chú Phan Văn Sáu", "role": "Ngư dân Quảng Nam", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_boonie, "dialogues": PackedStringArray(["Mỗi lần vào Âu Tàu Trường Sa gặp bộ đội là thấy ấm lòng như về tới nhà!"])},
		{"id": "fish_7", "name": "Anh Đặng Quốc Đạt", "role": "Ngư dân Ninh Thuận", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_nonla, "dialogues": PackedStringArray(["Bác sĩ Bệnh Viện Quân Dân Y khám bệnh phát thuốc tận tình lắm anh Thủ Trưởng ạ!"])},
		{"id": "fish_8", "name": "Anh Trương Văn Lợi", "role": "Thợ máy tàu cá Bà Rịa", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman_boonie, "dialogues": PackedStringArray(["Em đang sửa lại chân vịt tàu cá, cảm ơn xưởng kỹ thuật đảo cho mượn đồ nghề!"])},

		# --- 7. Public Services: Living Hospital (5), Dual-Wing School (12), Library/Guitar, Open-Air Canteen (19) ---
		{"id": "med_doc", "name": "Bác sĩ Thiếu tá Nguyễn Hữu Phước", "role": "Giám đốc Bệnh Viện Quân Dân Y", "group": "medical", "military": true, "home": "medical_clinic", "work": "medical_clinic", "slot": "doctor_desk", "appearance": pal_doctor, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Bệnh Viện Quân Dân Y sẵn sàng cấp cứu 24/7 cho quân, dân và ngư dân!", "Máy ECG, siêu âm di động và tủ thuốc dã chiến đều đầy đủ, Thủ Trưởng nhớ giữ gìn sức khỏe nhé!"])},
		{"id": "med_doc_2", "name": "Bác sĩ Đại úy Trần Quang Huy", "role": "Bác sĩ Siêu âm & Trực Đêm · Bệnh Viện Quân Dân Y", "group": "medical", "military": true, "home": "medical_clinic", "work": "medical_clinic", "slot": "ultrasound_op", "appearance": pal_doctor_2, "area_report": "Phòng khám & máy siêu âm di động 3.5 MHz vận hành 24/24, đảm bảo chẩn đoán nhanh cho chiến sĩ, bà con và ngư dân Âu Tàu!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Em vừa kiểm tra siêu âm cho ngư dân vào Âu Tàu, các chỉ số sinh tồn đều ổn định tốt!", "Ca trực đêm luôn duy trì đủ bác sĩ, điều dưỡng và cáng MEDEVAC sẵn sàng chuyển tuyến ra C-295M 8901!"])},
		{"id": "med_nurse", "name": "Y tá Đại úy Lê Thị Hồng Nhung", "role": "Điều dưỡng Quân Dân Y", "group": "medical", "military": true, "home": "medical_clinic", "work": "medical_clinic", "slot": "pharmacy", "appearance": pal_nurse_fem, "dialogues": PackedStringArray(["Em chào Thủ Trưởng! Tủ thuốc, tủ lạnh vắc-xin và phòng điều trị nội trú luôn ngăn nắp sạch sẽ ạ!"])},
		{"id": "med_nurse_2", "name": "Điều dưỡng Trung úy Phạm Thị Mai", "role": "Điều dưỡng Tiếp đón & Theo dõi ECG", "group": "medical", "military": true, "home": "medical_clinic", "work": "medical_clinic", "slot": "triage_desk", "assigned_vehicle_id": "ambulance_115", "appearance": pal_nurse_fem_2, "area_report": "Quầy tiếp đón, dây truyền dịch và màn hình theo dõi nhịp tim ECG 3 giường bệnh hoạt động liên tục 24/7!", "dialogues": PackedStringArray(["Em chào Thủ Trưởng! Các bệnh nhân nội trú ở khu giường bệnh đều ổn định nhịp tim và được chăm sóc chu đáo ạ!", "Quầy tiếp đón luôn sẵn sàng hướng dẫn bà con và ngư dân khám bệnh bất cứ lúc nào!"])},
		{"id": "med_medic", "name": "Quân y sĩ Thượng sĩ Đỗ Văn Khải", "role": "Quân y Cấp cứu MEDEVAC", "group": "medical", "military": true, "home": "medical_clinic", "work": "medical_clinic", "slot": "stretcher_prep", "assigned_vehicle_id": "ambulance_115", "appearance": pal_medic, "area_report": "Xe cứu thương 115 MEDEVAC và khoang cáng cấp cứu trước sảnh Bệnh Viện Quân Dân Y luôn sẵn sàng xuất kích trong 60 giây!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Xe cứu thương 115 và bộ cáng MEDEVAC ngoài mái che luôn kiểm tra sẵn sàng chuyển bệnh nhân ra đường băng 09/27!", "Ban ngày em trực sảnh cấp cứu ngoài trời, tối vào hỗ trợ kíp trực trong Bệnh Viện Quân Dân Y ạ!"])},
		{"id": "sch_teacher", "name": "Cô giáo Nguyễn Minh Thư", "role": "Giáo viên Tiểu học Trường Sa", "group": "school", "military": false, "body_type": "female_adult", "home": "civilian_house_2", "work": "school", "slot": "teacher", "appearance": pal_teacher, "area_report": "Khối Tiểu Học (lớp 1-5) có các em chăm ngoan, bé Minh Anh và các bạn đang học bài Địa lý Biển Đảo rất sôi nổi!", "dialogues": PackedStringArray(["Chào Thủ Trưởng Quốc Thông! Sáng nay lớp Tiểu học của bé Minh Anh học bài Địa lý Biển Đảo hào hứng lắm ạ!", "Các cháu Tiểu học rất ngoan và tự hào về biển đảo quê hương, mời Thủ Trưởng ghé thăm lớp khi có thời gian nhé!"])},
		{"id": "sch_teacher_2", "name": "Thầy Trần Minh Quân", "role": "Giáo viên THCS Trường Sa", "group": "school", "military": false, "home": "civilian_house_7", "work": "school", "slot": "ms_teacher", "appearance": pal_teacher_ms, "area_report": "Khối Trung Học Cơ Sở (lớp 6-9) học tập nghiêm túc với bản đồ Quần đảo Trường Sa và mô hình Hệ Mặt Trời mới!", "dialogues": PackedStringArray(["Chào Thủ Trưởng Quốc Thông! Em Quốc Minh và các em lớp THCS học môn Khoa học và Địa lý Biển Đảo rất xuất sắc ạ!", "Chiều nay dạy xong thầy trò tụi em ra sân bóng chuyền cổ vũ các chiến sĩ và học sinh thi đấu!"])},
		{"id": "stu_1", "name": "Bé Minh Khang", "role": "Học sinh Lớp 4 (Nhà 1)", "group": "school", "military": false, "child": true, "is_student": true, "school_level": "primary", "home": "civilian_house_1", "work": "school", "slot": "pri_desk_1", "appearance": pal_stu_boy1, "school_appearance": pal_stu_boy1, "casual_appearance": pal_stu_casual1, "dialogues": PackedStringArray(["Cháu chào bác Thủ Trưởng ạ! Lớn lên cháu muốn lái tàu ngầm Kilo 636 giống bác!"])},
		{"id": "stu_2", "name": "Bé Ngọc Hân", "role": "Học sinh Lớp 3 (Nhà 2)", "group": "school", "military": false, "child": true, "is_student": true, "school_level": "primary", "home": "civilian_house_2", "work": "school", "slot": "pri_desk_2", "appearance": pal_stu_girl1, "school_appearance": pal_stu_girl1, "casual_appearance": pal_stu_casual2, "dialogues": PackedStringArray(["Cháu chào chú Thủ Trưởng! Hôm nay cháu với bạn Minh Anh đều được điểm 10 môn Tập đọc đấy ạ!"])},
		{"id": "stu_3", "name": "Bé Gia Huy", "role": "Học sinh Lớp 5 (Nhà 3)", "group": "school", "military": false, "child": true, "is_student": true, "school_level": "primary", "home": "civilian_house_3", "work": "school", "slot": "pri_desk_3", "appearance": pal_stu_boy2, "school_appearance": pal_stu_boy2, "casual_appearance": pal_stu_casual3, "dialogues": PackedStringArray(["Chú Thủ Trưởng ơi, chiều nay cháu đi cổ vũ các chú bộ đội đánh bóng chuyền nhé!"])},
		{"id": "stu_4", "name": "Bé Bảo Trâm", "role": "Học sinh Lớp 2 (Nhà 4)", "group": "school", "military": false, "child": true, "is_student": true, "school_level": "primary", "home": "civilian_house_4", "work": "school", "slot": "pri_desk_4", "appearance": pal_stu_girl2, "school_appearance": pal_stu_girl2, "casual_appearance": pal_stu_casual4, "dialogues": PackedStringArray(["Cháu chào bác Thủ Trưởng! Hoa Bàng Vuông trước trường đẹp lắm bác ơi!"])},
		{"id": "stu_5", "name": "Bé Tuấn Kiệt", "role": "Học sinh Lớp 4 (Nhà 5)", "group": "school", "military": false, "child": true, "is_student": true, "school_level": "primary", "home": "civilian_house_5", "work": "school", "slot": "pri_desk_5", "appearance": pal_stu_boy3, "school_appearance": pal_stu_boy3, "casual_appearance": pal_stu_casual5, "dialogues": PackedStringArray(["Bác Thủ Trưởng ơi, cháu thích xem trực thăng EC-225 cất cánh nhất!"])},
		{"id": "stu_6", "name": "Bé Thảo Nhi", "role": "Học sinh Lớp 1 (Nhà 6)", "group": "school", "military": false, "child": true, "is_student": true, "school_level": "primary", "home": "civilian_house_6", "work": "school", "slot": "pri_desk_6", "appearance": pal_stu_girl3, "school_appearance": pal_stu_girl3, "casual_appearance": pal_stu_casual6, "dialogues": PackedStringArray(["Cháu chào bác Thủ Trưởng ạ! Cháu thuộc bài hát Cháu yêu Trường Sa rồi!"])},
		{"id": "mstu_1", "name": "Nguyễn Hoàng Nam", "role": "Học sinh Lớp 8 THCS (Nhà 7)", "group": "school", "military": false, "child": false, "is_student": true, "school_level": "middle", "body_type": "teen_male", "home": "civilian_house_7", "work": "school", "slot": "ms_desk_2", "appearance": pal_mstu_m1_sch, "school_appearance": pal_mstu_m1_sch, "casual_appearance": pal_mstu_m1_cas, "dialogues": PackedStringArray(["Em chào chú Thủ Trưởng ạ! Chiều tối nay em với bạn Quốc Minh ra sân bóng chuyền ven biển giao lưu với các chú Lữ đoàn 147!"])},
		{"id": "mstu_2", "name": "Lê Thị Khánh Linh", "role": "Học sinh Lớp 7 THCS (Nhà 8)", "group": "school", "military": false, "child": false, "is_student": true, "school_level": "middle", "body_type": "teen_female", "home": "civilian_house_8", "work": "school", "slot": "ms_desk_3", "appearance": pal_mstu_f1_sch, "school_appearance": pal_mstu_f1_sch, "casual_appearance": pal_mstu_f1_cas, "dialogues": PackedStringArray(["Em chào chú Thủ Trưởng Quốc Thông ạ! Lớp THCS mới có bản đồ Trường Sa và mô hình Hệ Mặt Trời thích lắm ạ!"])},
		{"id": "mstu_3", "name": "Phạm Gia Bảo", "role": "Học sinh Lớp 9 THCS (Nhà 9)", "group": "school", "military": false, "child": false, "is_student": true, "school_level": "middle", "body_type": "teen_male", "home": "civilian_house_9", "work": "school", "slot": "ms_desk_4", "appearance": pal_mstu_m2_sch, "school_appearance": pal_mstu_m2_sch, "casual_appearance": pal_mstu_m2_cas, "dialogues": PackedStringArray(["Em chào chú Thủ Trưởng! Em đang ôn thi lớp 10 và ước mơ thi vào Học viện Hải quân Nha Trang ạ!"])},
		{"id": "mstu_4", "name": "Trần Phương Thảo", "role": "Học sinh Lớp 6 THCS (Nhà 10)", "group": "school", "military": false, "child": false, "is_student": true, "school_level": "middle", "body_type": "teen_female", "home": "civilian_house_10", "work": "school", "slot": "ms_desk_5", "appearance": pal_mstu_f2_sch, "school_appearance": pal_mstu_f2_sch, "casual_appearance": pal_mstu_f2_cas, "dialogues": PackedStringArray(["Em chào chú Thủ Trưởng! Nhà mới khu Nam gần biển mát rượi, tối nào em cũng sang Nhà Văn Hóa nghe hát ạ!"])},
		{"id": "lib_guitar", "name": "Thượng úy Đỗ Thành Đạt", "role": "Thủ thư & Nghệ sĩ Guitar Đảo", "group": "cultural", "military": true, "home": "marine_barracks", "work": "library_hall", "slot": "stage_guitar", "appearance": pal_sailor, "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tối nay 18h30 em lên dây đàn guitar sẵn sàng cho Đêm Văn Nghệ rồi!", "Thư viện Nhà Văn Hóa mới khang trang, nhận thêm 300 đầu sách hay từ đất liền gửi ra ạ!"])},
		{"id": "cafe_owner", "name": "Cô Nguyễn Thị Bích Ngọc", "role": "Chủ Quán Nước Mở Quân Dân", "group": "cultural", "military": false, "home": "civilian_house_4", "work": "civilian_house_4", "slot": "cook", "appearance": pal_canteen_owner, "dialogues": PackedStringArray(["Mời anh Thủ Trưởng ghé Quán Nước Mở sát sân bóng chuyền làm ly trà đá mát lạnh giải nhiệt gió biển nhé!", "Chiều tối nay bà con, chiến sĩ với các cháu tụ tập xem bóng chuyền uống nước mía đông vui lắm anh ạ!"])},

		# --- 8. 6 Town Families + Pagoda Monk (7) ---
		{"id": "civ_1", "name": "Anh Phạm Văn Minh", "role": "Hộ dân Nhà Số 1", "group": "civilian", "military": false, "home": "civilian_house_1", "work": "civilian_house_1", "appearance": pal_civ_plaid_a, "dialogues": PackedStringArray(["Chào anh Thủ Trưởng! Vườn rau cải và mồng tơi nhà em xanh tốt lắm, tí em biếu nhà Thủ Trưởng một rổ!"])},
		{"id": "civ_2", "name": "Chị Trần Thị Lan", "role": "Hộ dân Nhà Số 2", "group": "civilian", "military": false, "home": "civilian_house_2", "work": "civilian_house_2", "appearance": pal_fem_baba_lotus, "dialogues": PackedStringArray(["Anh Thủ Trưởng đi tuần về ghé nhà em dùng bữa cơm cá biển nóng hổi nhé!"])},
		{"id": "civ_3", "name": "Chú Nguyễn Văn Hải", "role": "Hộ dân Nhà Số 3", "group": "civilian", "military": false, "home": "civilian_house_3", "work": "civilian_house_3", "appearance": pal_civ_stripe_a, "dialogues": PackedStringArray(["Sáng nào chú cũng đi bộ vòng đường chạy 1.05km, gió Trường Sa khỏe người lắm cháu Thủ Trưởng!"])},
		{"id": "civ_4", "name": "Cô Lê Thị Hoa", "role": "Hộ dân Nhà Số 4", "group": "civilian", "military": false, "home": "civilian_house_4", "work": "civilian_house_4", "appearance": pal_fem_baba_jade, "dialogues": PackedStringArray(["Đảo mình ngày càng khang trang, tối nào bà con cũng ra ngắm Hoa Bàng Vuông nở thơm phức!"])},
		{"id": "civ_5", "name": "Anh Đỗ Quốc Tuấn", "role": "Kỹ thuật điện nước · Nhà Số 5", "group": "civilian", "military": false, "home": "civilian_house_5", "work": "civilian_house_5", "appearance": pal_civ_util_elec, "dialogues": PackedStringArray(["Báo cáo anh Thủ Trưởng, dàn pin mặt trời 11 hộ dân và đèn đường chạy ổn định 100%!"])},
		{"id": "civ_6", "name": "Chú Võ Văn Sơn", "role": "Hộ dân Nhà Số 6", "group": "civilian", "military": false, "home": "civilian_house_6", "work": "civilian_house_6", "appearance": pal_civ_plaid_b, "dialogues": PackedStringArray(["Sống giữa tình quân dân Trường Sa ấm áp thế này, gia đình chú gắn bó mãi với đảo!"])},
		# --- 8b. 6 Town Family Homemakers & Elders (`fam_1..6` -> warm lived-in family homes all day!) ---
		{"id": "fam_1", "name": "Chị Nguyễn Thị Hương", "role": "Nội trợ · Gia đình Nhà Số 1", "group": "family", "military": false, "home": "civilian_house_1", "work": "civilian_house_1", "appearance": pal_fem_floral_midi, "dialogues": PackedStringArray(["Mời Thủ Trưởng vào nhà ngồi uống chén trà nóng và thưởng thức đĩa trái cây tươi nhé!", "Nhà cửa sáng sủa mát gió biển, các cháu đi học về lúc nào cũng vui rộn ràng!"])},
		{"id": "fam_2", "name": "Anh Lê Quốc Hùng", "role": "Gia đình Nhà Số 2", "group": "family", "military": false, "home": "civilian_house_2", "work": "civilian_house_2", "appearance": pal_civ_stripe_b, "dialogues": PackedStringArray(["Chào anh Thủ Trưởng! Em vừa đi thăm lưới về, mời anh ngồi chơi uống trà với vợ chồng em!"])},
		{"id": "fam_3", "name": "Bà Phạm Thị Tư", "role": "Người cao tuổi · Gia đình Nhà Số 3", "group": "family", "military": false, "home": "civilian_house_3", "work": "civilian_house_3", "appearance": pal_elder_female, "dialogues": PackedStringArray(["Chào cháu Thủ Trưởng ghé chơi! Bà vừa pha ấm trà mới, nhà cửa nay khang trang thoáng mát quá!"])},
		{"id": "fam_4", "name": "Anh Trần Văn Nam", "role": "Gia đình Nhà Số 4", "group": "family", "military": false, "home": "civilian_house_4", "work": "civilian_house_4", "appearance": pal_civ_plaid_c, "dialogues": PackedStringArray(["Chào Thủ Trưởng! Em đang phụ mẹ chuẩn bị bữa cơm trưa với canh chua cá biển nóng hổi!"])},
		{"id": "fam_5", "name": "Ông Đỗ Văn Bảy", "role": "Người cao tuổi · Gia đình Nhà Số 5", "group": "family", "military": false, "home": "civilian_house_5", "work": "civilian_house_5", "appearance": pal_elder_male, "dialogues": PackedStringArray(["Chào Thủ Trưởng! Ông đang xem thời sự VTV1 thấy đảo mình ngày càng xanh đẹp phấn khởi quá!"])},
		{"id": "fam_6", "name": "Chị Hoàng Thị Nga", "role": "Nội trợ · Gia đình Nhà Số 6", "group": "family", "military": false, "home": "civilian_house_6", "work": "civilian_house_6", "appearance": pal_fem_home_linen, "dialogues": PackedStringArray(["Mời Thủ Trưởng ghé thăm gia đình em! Bé Thảo Nhi vừa vẽ bức tranh tàu hải quân đẹp lắm ạ!"])},
		{"id": "pagoda_monk", "name": "Thầy Thích Minh Tâm", "role": "Trụ trì Chùa Trường Sa Lớn", "group": "civilian", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_monk, "area_report": "Chùa Trường Sa Lớn hương khói thanh tịnh, tiếng chuông sớm chiều cầu quốc thái dân an!", "dialogues": PackedStringArray(["A Di Đà Phật! Nguyện cầu mưa thuận gió hòa, sóng yên biển lặng cho quân dân Trường Sa bình an!", "Chào Thủ Trưởng! Sáng nay hoa Bàng Vuông trước sân chùa tỏa hương thật thanh khiết!", "Thầy cầu chúc các chiến sĩ vững tay súng, bà con ngư dân đi biển bình an!", "Mỗi tiếng chuông chùa ngân vang là thêm một nhịp nối Trường Sa với đất liền thân yêu!"])},

		# --- 9. 6 Dedicated Kilo 636 HQ-182 Hà Nội Diesel-Electric Submarine Crew (assigned_vehicle_id: "ssn189"!) ---
		{"id": "sub_1", "name": "Thượng úy Vũ Đức Anh", "role": "Sĩ quan Ngư lôi · Kilo 636 HQ-182", "group": "sub_crew", "military": true, "home": "submarine_interior", "work": "submarine_interior", "slot": "torpedo_bay", "assigned_vehicle_id": "ssn189", "appearance": pal_navy_officer, "area_report": "Khoang 1 Ngư lôi: 6 ống phóng 533mm (2 hàng x 3 ống), 2 ngư lôi & 2 tên lửa hành trình Klub-S đạt chuẩn niêm phong sẵn sàng chiến đấu!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Cả 6 ống phóng ngư lôi 533mm mũi tàu Kilo 636 đã kiểm tra áp suất đạt chuẩn 100%!", "Hai quả ngư lôi xanh và hai tên lửa Klub-S 3M-54E trên giá đã chốt an toàn, palăng xích nạp đạn hoạt động êm!"])},
		{"id": "sub_2", "name": "Thiếu úy Nguyễn Quang Minh", "role": "Sĩ quan Lái tàu CIC · Kilo 636 HQ-182", "group": "sub_crew", "military": true, "home": "submarine_interior", "work": "submarine_interior", "slot": "sub_cic_helm", "assigned_vehicle_id": "ssn189", "appearance": pal_navy_officer, "area_report": "Khoang 2 CIC Lái tàu: Hai cần lái độ sâu, giàn van khí nén dằn cân bằng và chân vịt 7 cánh tĩnh âm sẵn sàng xuất kích!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hệ thống lái thủy lực, bánh lái độ sâu và van khí nén dằn Kilo 636 sẵn sàng lệnh lặn khẩn cấp!", "Tàu ngầm HQ-182 Hà Nội neo êm tại Quân Cảng, chờ lệnh Thủ Trưởng xuất kích tuần tra Trường Sa!"])},
		{"id": "sub_3", "name": "Trung úy Trần Quốc Bảo", "role": "Trực Sonar CIC · Kilo 636 HQ-182", "group": "sub_crew", "military": true, "home": "submarine_interior", "work": "submarine_interior", "slot": "sub_cic_sonar", "assigned_vehicle_id": "ssn189", "appearance": pal_sub_tech, "area_report": "Khoang 2 CIC Sonar: Kính tiềm vọng quang học, bàn hải đồ Biển Đông & tổ hợp Sonar MGK-400EM giám sát sạch mục tiêu lạ!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Sonar thụ động Kilo 636 bắt rõ tiếng chân vịt tàu mặt nước trong bán kính 74 km!", "Kính tiềm vọng quang học và bàn hải đồ Biển Đông đã đồng bộ tọa độ tác chiến với Sở Chỉ Huy Đảo!"])},
		{"id": "sub_4", "name": "Chiến sĩ Lê Văn Hùng", "role": "Đầu bếp Tàu ngầm · Kilo 636 HQ-182", "group": "sub_crew", "military": true, "home": "submarine_interior", "work": "submarine_interior", "slot": "sub_galley_cook", "assigned_vehicle_id": "ssn189", "appearance": pal_sub_cook, "area_report": "Khoang 4 Bếp Tàu ngầm: Nồi hải sản nóng hổi, cá biển kho & cà phê phin sẵn sàng tiếp sức kíp trực Lữ đoàn 189!", "dialogues": PackedStringArray(["Mời Thủ Trưởng dùng bữa hải sản nóng hổi tại Bếp tàu ngầm Kilo 636 ạ! Nồi canh chua cá biển đang sôi thơm lừng!", "Anh em thủy thủ Lữ đoàn 189 đi biển sâu vất vả nên em luôn nấu đủ chất nóng sốt cho cả tàu!"])},
		{"id": "sub_5", "name": "Đại úy Phạm Hoàng Long", "role": "Kỹ sư Cơ Điện Diesel-Ắc quy · Kilo 636 HQ-182", "group": "sub_crew", "military": true, "home": "submarine_interior", "work": "submarine_interior", "slot": "sub_reactor_watch", "assigned_vehicle_id": "ssn189", "appearance": pal_navy_k82, "area_report": "Khoang 5 Cơ Điện Diesel-Điện: 2 tổ máy phát 30DG, tủ điện cao thế & giàn ắc quy sạc đầy 98.4%, độ ồn cực thấp!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hai tổ máy phát Diesel-Điện Kilo 636 và tủ điện cao thế vận hành ổn định 100%, giàn ắc quy đạt 98.4%!", "Hệ thống đường ống làm mát, nhiên liệu, khí nén và nắp hầm ắc quy dưới sàn đã kiểm tra kín tuyệt đối, sẵn sàng lặn tĩnh âm!"])},
		{"id": "sub_6", "name": "Thiếu tá Nguyễn Trọng Nghĩa", "role": "Thuyền trưởng Tàu Ngầm Kilo 636 HQ-182", "group": "sub_crew", "military": true, "home": "guest_house", "work": "submarine_interior", "slot": "sub_cic_chart", "assigned_vehicle_id": "ssn189", "appearance": pal_officer_white, "area_report": "Tàu ngầm Kilo 636 HQ-182 Hà Nội duy trì 100% khả năng lặn sâu tĩnh âm, 6 ống phóng 533mm & Klub-S sẵn sàng nhận lệnh tuần tra Trường Sa!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Kíp tàu ngầm Kilo 636 HQ-182 chia ca trực chặt chẽ, có lệnh là toàn bộ 6 đồng chí cơ động xuống tàu ngay lập tức!", "Khi neo Cầu Nhánh 2 Tây, anh em thay phiên trực khoang và lên bờ rèn thể lực, nghỉ tại Nhà Khách để luôn giữ tinh thần sung mãn nhất!"])},

		# --- 10. V3.0 Wave 3: 2 Airfield Gate Guards + 6 UAV Battalion Crew (8 New NPCs -> 75 Total!) ---
		{"id": "gate_guard_1", "name": "Hạ sĩ Trần Quang Khải", "role": "Vệ Binh Cổng Tây Sân Bay", "group": "airfield_guard", "military": true, "home": "uav_barracks", "work": "uav_ops", "appearance": pal_marine, "area_report": "Cổng Tây Sân Bay Trường Sa kiểm soát nghiêm ngặt 24/24, hàng rào bảo vệ đường băng & Tiểu đoàn UAV an toàn tuyệt đối!", "dialogues": PackedStringArray(["Nghiêm! Chào Thủ Trưởng vào kiểm tra Sân Bay & Tiểu đoàn UAV!", "Báo cáo Thủ Trưởng, thanh chắn tự động và vọng gác Cổng Tây hoạt động chuẩn xác 100%!"])},
		{"id": "gate_guard_2", "name": "Hạ sĩ Lê Minh Hiếu", "role": "Vệ Binh Cổng Đông Sân Bay", "group": "airfield_guard", "military": true, "home": "uav_barracks", "work": "uav_ops", "appearance": pal_marine_deep, "area_report": "Cổng Đông & Chòi Gác Sân Bay trực chiến 100%, luồng xe công vụ và kíp trực bay EC-225, UAV thông suốt an toàn!", "dialogues": PackedStringArray(["Nghiêm! Chào Thủ Trưởng vào kiểm tra Sân Bay & Tiểu đoàn UAV!", "Báo cáo Thủ Trưởng, khu vực Sân Bay & Tiểu đoàn UAV bảo đảm tuyệt đối an ninh!"])},
		{"id": "uav_cmd_1", "name": "Thiếu tá Vũ Hoàng Sơn", "role": "Tiểu đoàn trưởng Tiểu đoàn UAV", "group": "uav_battalion", "military": true, "home": "uav_barracks", "work": "uav_ops", "slot": "uav_map_table", "appearance": pal_airforce_cmd_cap, "area_report": "Tiểu đoàn UAV duy trì UAV-01 tuần tra độ cao 128m khung 06h00–10h30 & 18h30–22h00, 3 UAV dự bị sẵn sàng cất cánh!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tiểu đoàn UAV sẵn sàng truyền hình ảnh trinh sát biển đảo trực tiếp về màn hình trung tâm!", "Mời Thủ Trưởng vào Nhà Điều Hành xem trực tiếp camera quang điện EO/IR từ UAV-01!"])},
		{"id": "uav_op_1", "name": "Thượng úy Nguyễn Đình Khôi", "role": "Trắc thủ điều khiển bay UAV #1", "group": "uav_battalion", "military": true, "home": "uav_barracks", "work": "uav_ops", "slot": "uav_gcs_1", "appearance": pal_airforce_officer_headset, "area_report": "Đường truyền điều khiển GCS-1 và quỹ đạo tuần tra UAV-01 ổn định 100%, độ cao 128m, vận tốc 135 km/h!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Đường truyền dữ liệu UAV-01 sắc nét, gió ngang nhẹ rất thuận lợi cho tuần tra!", "Hệ thống dẫn đường vệ tinh GCS-1 bám sát hành trình UAV-01 quanh quần đảo Trường Sa!"])},
		{"id": "uav_op_2", "name": "Trung úy Phạm Gia Hưng", "role": "Trắc thủ quang điện EO/IR #2", "group": "uav_battalion", "military": true, "home": "uav_barracks", "work": "uav_ops", "slot": "uav_gcs_4", "appearance": pal_airforce_officer_headset, "area_report": "Cụm cảm biến quang điện EO/IR dưới mũi UAV-01 quét rõ toàn cảnh đường băng, quân cảng & tàu cá ngư dân!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Camera quang điện EO/IR hoạt động mượt mà cả ban ngày lẫn tuần tra đêm!", "Thủ Trưởng có thể bấm [E] trước màn hình lớn để xem toàn màn hình camera trực tiếp từ UAV-01!"])},
		{"id": "uav_tech_1", "name": "Đại úy QNCN Bùi Trọng Tấn", "role": "Kỹ thuật viên khung cánh UAV", "group": "uav_battalion", "military": true, "home": "uav_barracks", "work": "uav_ops", "appearance": pal_airforce_field, "area_report": "Khung cánh sải 8.8m và càng đáp 3 chiếc UAV-02, UAV-03, UAV-04 trên sân đỗ đã hiệu chỉnh đạt chuẩn bay!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Cả 3 chiếc UAV trên sân đỗ và Hangar đều được kiểm tra khung cánh chống ăn mòn muối biển!", "Chỉ cần có lệnh, tổ kỹ thuật nạp pin & kiểm tra tiền bay trong vòng 8 phút là xuất kích ngay!"])},
		{"id": "uav_tech_2", "name": "Trung úy QNCN Hoàng Đức Anh", "role": "Kỹ thuật viên động cơ & dữ liệu UAV", "group": "uav_battalion", "military": true, "home": "uav_barracks", "work": "uav_ops", "slot": "uav_gcs_3", "appearance": pal_airforce_tech_headset, "area_report": "Động cơ cánh quạt đẩy và trạm máy chủ dữ liệu GCS-3 đồng bộ tín hiệu độ trễ cực thấp!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Động cơ đẩy UAV-01 vận hành cực êm, hệ thống máy chủ lưu trữ dữ liệu bay ổn định 100%!", "Tín hiệu anten vệ tinh trên mái Nhà Điều Hành khóa vững mục tiêu suốt hành trình!"])},
		{"id": "uav_crew_1", "name": "Chiến sĩ Đặng Quốc Huy", "role": "Hậu cần & Nội vụ Tiểu đoàn UAV", "group": "uav_battalion", "military": true, "home": "uav_barracks", "work": "uav_barracks", "slot": "uav_tea_1", "appearance": pal_airforce_field, "area_report": "Nhà ở Tiểu đoàn UAV sạch thoáng chính quy, chăn màn gấp vuông 100%, nước trà nóng luôn sẵn sàng đón kíp trực!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Nhà ở Tiểu đoàn UAV gọn gàng sáng sủa, mời Thủ Trưởng ghé uống chén trà nóng!", "Bảng Thi Đua Tiểu đoàn UAV tháng này dẫn đầu toàn đảo về 420 giờ bay an toàn tuyệt đối ạ!"])},

		# --- 11. V5.0 Wave 5: 3 Dedicated Truong Sa Town Market Vendors ---
		{"id": "mkt_seafood", "name": "Cô Ba Hải Sản", "role": "Tiểu thương Hải Sản · Chợ Trường Sa", "group": "market_vendor", "military": false, "home": "civilian_house_4", "work": "civilian_house_4", "appearance": pal_vendor_seafood, "area_report": "Quầy Hải Sản Chợ Thị Trấn Trường Sa sáng nào cũng ngập cá thu, cá ngừ, mực ống và tôm hùm tươi từ Âu Tàu!", "dialogues": PackedStringArray(["Chào Thủ Trưởng đi chợ sáng! Cá thu, mực ống tàu cá vừa cập Âu Tàu tươi roi rói luôn ạ!", "Cô vừa cân Nhơn Hòa xong mẻ tôm hùm đỏ au, Thủ Trưởng ghé chọn đãi anh em chiến sĩ nhé!"])},
		{"id": "mkt_veggie", "name": "Chị Tư Rau Xanh", "role": "Tiểu thương Rau Xanh · Chợ Trường Sa", "group": "market_vendor", "military": false, "home": "civilian_house_1", "work": "civilian_house_1", "appearance": pal_vendor_veggie, "area_report": "Sạp Rau Xanh Vườn Đảo cung cấp đầy đủ rau muống, cải xanh, bầu bí tươi hái tận vườn tăng gia mỗi sáng!", "dialogues": PackedStringArray(["Em chào anh Thủ Trưởng! Rau muống và cải xanh vườn đảo mới tưới sương sớm xanh mướt đây ạ!", "Mùa này bầu bí và rau xanh trên đảo tốt lắm, bà con với bộ đội tha hồ nấu canh ngọt!"])},
		{"id": "mkt_drinks", "name": "Chú Bảy Nước Mía", "role": "Quầy Nước Mía & Tạp Hóa · Chợ Trường Sa", "group": "market_vendor", "military": false, "home": "civilian_house_11", "work": "civilian_house_11", "appearance": pal_vendor_drinks, "area_report": "Quầy Nước Mía, Trà Đá & Nhu Yếu Phẩm Đất Liền luôn đủ gạo ngon, nước mắm, trái cây và giải khát mát lạnh!", "dialogues": PackedStringArray(["Mời Thủ Trưởng ra hiên ngồi ghế nhựa dưới tán Bàng Vuông làm ly nước mía trà đá giải nhiệt nhé!", "Gạo thơm, mì tôm, nước mắm và dưa hấu tàu HQ-571 vừa mang từ đất liền ra đầy sạp luôn Thủ Trưởng ơi!"])},

		# --- 12. V6.0 Wave 4: 4 Command HQ Honor Sentries & Courtyard Perimeter Patrol Guards ---
		{"id": "hq_guard_1", "name": "Hạ sĩ Nguyễn Thanh Hải", "role": "Vệ Binh Danh Dự Cổng Tây · Sở Chỉ Huy", "group": "hq_guard", "military": true, "home": "marine_barracks", "work": "hq_command", "appearance": pal_honor_guard, "area_report": "Cổng Chính Sở Chỉ Huy Quần đảo Trường Sa bảo vệ nghiêm ngặt 24/24, vọng gác Tây luôn giữ nghiêm điều lệnh!", "dialogues": PackedStringArray(["Nghiêm! Chào Thủ Trưởng vào Sở Chỉ Huy Quần đảo Trường Sa!", "Báo cáo Thủ Trưởng, cổng chính Sở Chỉ Huy và khu vực sân tiền sảnh an toàn tuyệt đối!"])},
		{"id": "hq_guard_2", "name": "Hạ sĩ Phạm Minh Đức", "role": "Vệ Binh Danh Dự Cổng Đông · Sở Chỉ Huy", "group": "hq_guard", "military": true, "home": "marine_barracks", "work": "hq_command", "appearance": pal_honor_guard, "area_report": "Vọng gác Đông Cổng Sở Chỉ Huy kiểm soát chặt chẽ người và phương tiện ra vào 24/7!", "dialogues": PackedStringArray(["Nghiêm! Chào Thủ Trưởng vào Sở Chỉ Huy Quần đảo Trường Sa!", "Báo cáo Thủ Trưởng, ca trực vệ binh danh dự đảm bảo 100% quân số và kỷ luật!"])},
		{"id": "hq_guard_3", "name": "Trung sĩ Lê Quốc Anh", "role": "Tuần Tra Khuôn Viên · Sở Chỉ Huy", "group": "hq_guard", "military": true, "home": "marine_barracks", "work": "hq_command", "appearance": pal_navy_k82, "area_report": "Tổ tuần tra vòng trong khuôn viên Sở Chỉ Huy kiểm tra liên tục hàng rào, sảnh chính và cánh Đông phòng Thủ Trưởng!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tổ tuần tra khuôn viên Sở Chỉ Huy đang kiểm tra vòng ngoài an toàn 100%!", "Hàng rào chu vi, hai chòi gác và hệ thống thông tin liên lạc Sở Chỉ Huy đều bình thường ạ!"])},
		{"id": "hq_guard_4", "name": "Hạ sĩ Trần Văn Tùng", "role": "Tuần Tra Khuôn Viên · Sở Chỉ Huy", "group": "hq_guard", "military": true, "home": "marine_barracks", "work": "hq_command", "appearance": pal_navy_k82, "area_report": "Hai tổ tuần tra đối xứng luân phiên khép kín toàn bộ khuôn viên Sở Chỉ Huy ngày đêm!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Khuôn viên Sở Chỉ Huy Quần đảo Trường Sa giữ vững an ninh tuyệt đối 24/7!", "Nghiêm! Chúc Thủ Trưởng một ngày chỉ huy công tác thật nhiều sức khỏe!"])},

		# --- 13. V8.0.0 Commander Family Living on Truong Sa Island (+3 -> 95 Total!) ---
		{"id": "fam_wife", "name": "Phương Anh", "role": "Vợ Thủ Trưởng Quốc Thông", "group": "commander_family", "military": false, "child": false, "is_student": false, "body_type": "phuong_anh", "home": "commander_home", "work": "commander_home", "slot": "cook", "appearance": pal_fam_wife, "area_report": "Nhà Công Vụ Chỉ Huy Trưởng luôn ấm cúng gọn gàng, Quốc Minh và Minh Anh chăm ngoan học giỏi chờ bố Quốc Thông về ăn cơm!", "dialogues": PackedStringArray(["Anh Quốc Thông ơi, công việc trên đảo bận rộn nhưng anh nhớ ăn uống đầy đủ và nghỉ trưa nhé!", "Sáng nay em đi chợ mua được cá mú tươi từ Âu Tàu với rau xanh vườn đảo, trưa anh về sớm ăn cơm với hai con nhé!", "Chiều nay hai mẹ con ra sân bóng chuyền cổ vũ Quốc Minh, anh Quốc Thông xong việc ghé xem với cả nhà nha anh ơi!"])},
		{"id": "fam_son", "name": "Quốc Minh", "role": "Con trai · Học sinh Lớp 7 THCS", "group": "commander_family", "military": false, "child": false, "is_student": true, "school_level": "middle", "body_type": "teen_male", "home": "commander_home", "work": "school", "slot": "ms_desk_1", "appearance": pal_fam_son_sch, "school_appearance": pal_fam_son_sch, "casual_appearance": pal_fam_son_cas, "area_report": "Con học lớp 7 thầy Quân vui lắm bố ơi, chiều nay con được các chú Lữ đoàn 147 rủ đánh bóng chuyền 3v3 đấy ạ!", "dialogues": PackedStringArray(["Bố ơi! Hôm nay thầy Quân khen con thuộc hết tên các đảo trong quần đảo Trường Sa đấy ạ!", "Bố Quốc Thông ơi, chiều nay bố rảnh nhớ ra sân bóng chuyền ven biển xem con đập bóng nhé!", "Tối con làm xong bài tập Toán rồi sẽ cùng em Minh Anh ra phòng khách xem thời sự VTV1 với bố mẹ ạ!"])},
		{"id": "fam_daughter", "name": "Minh Anh", "role": "Con gái · Học sinh Lớp 3 Tiểu học", "group": "commander_family", "military": false, "child": true, "is_student": true, "school_level": "primary", "body_type": "child", "home": "commander_home", "work": "school", "slot": "pri_desk_7", "appearance": pal_fam_dau_sch, "school_appearance": pal_fam_dau_sch, "casual_appearance": pal_fam_dau_cas, "area_report": "Ở lớp Tiểu học con học ngoan lắm bố ơi, chiều nào con cũng đi cùng mẹ Phương Anh cổ vũ anh Quốc Minh!", "dialogues": PackedStringArray(["Bố ơi! Con vẽ bức tranh bố Quốc Thông đứng bên Cột Mốc Chủ Quyền tặng bố treo ở phòng khách đấy ạ!", "Bố ơi chiều nay bố nắm tay con đi dạo ven biển với mẹ và anh Quốc Minh nhé!", "Con yêu bố Quốc Thông nhất trên đảo Trường Sa luôn ạ!"])},

		# --- 14. V8.4.0 8 Civilian Oil & Gas Branch & Rotational Offshore Rig Engineers (+8 -> 103 Total; Military Roster Stays Strictly 48!) ---
		{"id": "og_director", "name": "KS. Nguyễn Thành Công", "role": "Giám đốc Chi nhánh Dầu khí", "group": "oil_gas", "military": false, "home": "civilian_house_8", "work": "oil_gas_hq", "slot": "og_director_desk", "appearance": pal_og_ops_white, "area_report": "Trụ sở Điều hành Dầu khí Biển Đông giám sát 24/7 cụm Giàn Đại Hùng-TS, tàu kho nổi FSO Trường Sa-01 và tuyến cấp nhiên liệu cho toàn đảo!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Cụm Giàn Đại Hùng-TS và tàu kho nổi FSO Trường Sa-01 đang vận hành an toàn, duy trì nguồn nhiên liệu ổn định cho toàn đảo!", "Mọi lệnh điều chỉnh van choke, khóa khẩn cấp ESD hay xuất bán dầu thô FSO đều đồng bộ trực tiếp về Phòng SCADA Trụ sở Dầu khí!", "Cảm ơn Thủ Trưởng và Quân Cảng luôn bảo đảm hộ tống an toàn cho tàu tiếp tế PSV Trường Sa-09 và trực thăng đổi ca EC-225!"])},
		{"id": "og_scada_chief", "name": "KS. Trần Minh Quân", "role": "Kỹ sư trưởng SCADA", "group": "oil_gas", "military": false, "home": "civilian_house_8", "work": "oil_gas_hq", "slot": "og_scada_1", "appearance": pal_og_ops_white, "area_report": "Hệ thống SCADA 6 giếng khai thác WELL-01 đến WELL-06 truyền thông số áp suất PSI, nhiệt độ và lưu lượng BOPD trực tiếp từng giây!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Bảng SCADA 6 giếng WELL-01..06 cập nhật theo thời gian thực, áp suất đầu giếng và van chống phun trào BOP đều trong ngưỡng xanh!", "Thủ Trưởng có thể kiểm tra trực tiếp màn hình SCADA tại Trụ sở Dầu khí hoặc ra Phòng Điều khiển Trung tâm trên Giàn Đại Hùng-TS!", "Kênh vô tuyến giám sát từ xa luôn kết nối liên tục với bến phao SPM và tàu kho nổi FSO Trường Sa-01!"])},
		{"id": "og_geologist", "name": "KS. Lê Thị Thu Hà", "role": "Kỹ sư Địa chất Dầu khí", "group": "oil_gas", "military": false, "body_type": "female_adult", "home": "civilian_house_9", "work": "oil_gas_hq", "slot": "og_geology_desk", "appearance": pal_og_ops_fem_hat, "area_report": "Phòng Địa chất & Mẫu lõi đang phân tích tầng chứa dầu khí thềm lục địa Trường Sa, chất lượng dầu thô ngọt hàm lượng lưu huỳnh rất thấp!", "dialogues": PackedStringArray(["Chào Thủ Trưởng! Các mẫu lõi địa chất mới lấy từ tầng chứa Mỏ Đại Hùng-TS cho chất lượng dầu thô rất tốt, ít lưu huỳnh!", "Em đang đối chiếu dữ liệu áp suất vỉa cùng Phòng SCADA để giữ khai thác bền vững và an toàn tối đa cho cả 6 giếng ạ!", "Mời Thủ Trưởng ghé Phòng Thí nghiệm Địa chất xem các mẫu lõi đá trầm tích lấy từ độ sâu hơn 2.400 mét dưới đáy biển!"])},
		{"id": "og_hse", "name": "KS. Phạm Văn Dũng", "role": "Kỹ sư An toàn HSE", "group": "oil_gas", "military": false, "home": "civilian_house_9", "work": "oil_gas_hq", "slot": "og_scada_wall", "appearance": pal_og_hse_red, "area_report": "Công tác an toàn phòng chống cháy nổ HSE tại Bến cấp nhiên liệu Dầu khí, Quân Cảng PSV và Giàn Đại Hùng-TS duy trì nghiêm ngặt cấp độ cao nhất!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hệ thống khóa khẩn cấp ESD, van chống phun trào BOP và quy trình sơ tán giàn khi có bão lớn luôn kiểm tra định kỳ!", "Tôi vừa kiểm tra đồng hồ áp suất tại Trạm Cấp Dầu Khí để xe KamAZ-65224 bơm tiếp nhiên liệu an toàn cho Sân bay, Quân Cảng và Lữ đoàn 147!", "An toàn tính mạng kỹ sư và môi trường Biển Đông luôn là nguyên tắc số một của đội ngũ HSE chúng tôi!"])},
		{"id": "og_drill_rot", "name": "KS. Võ Hoàng Long", "role": "Kỹ sư Khoan ca luân phiên", "group": "oil_gas", "military": false, "home": "civilian_house_10", "work": "oil_gas_hq", "slot": "og_sandtable_n", "appearance": pal_og_drill_yel, "area_report": "Tổ kỹ sư khoan luân phiên đổi ca giữa Đảo Trường Sa Lớn và Giàn Đại Hùng-TS qua trực thăng EC-225 tại Bãi đáp H!", "dialogues": PackedStringArray(["Chào Thủ Trưởng! Đến giờ đổi ca là anh em tôi mang đồ bảo hộ ra Bãi đáp H đón chuyến bay EC-225 ra Giàn Đại Hùng-TS!", "Ngoài giàn sóng gió mạnh nhưng nhìn về phía Đảo Trường Sa Lớn sáng đèn là anh em kỹ sư thấy vững dạ vô cùng!", "Hệ thống cần khoan, tháp đuốc khí đồng hành và 6 đầu giếng ngoài giàn đều được tổ ca trước bàn giao gọn gàng 100%!"])},
		{"id": "og_mech_rot", "name": "KS. Đỗ Quốc Bảo", "role": "Kỹ sư Cơ điện Giàn khoan", "group": "oil_gas", "military": false, "home": "civilian_house_10", "work": "oil_gas_hq", "slot": "og_sandtable_w", "appearance": pal_og_mech_yel, "area_report": "Đội Cơ điện bảo dưỡng tua-bin phát điện, bơm cao áp, cẩu giàn khoan và phối hợp tiếp nhận vật tư từ tàu PSV Trường Sa-09!", "dialogues": PackedStringArray(["Chào Thủ Trưởng! Tôi vừa kiểm tra thiết bị phụ tùng trên cầu cảng tàu PSV Trường Sa-09 chuẩn bị chở ra bảo dưỡng cụm van BOP ngoài giàn!", "Tua-bin phát điện và bơm cao áp trên Giàn Đại Hùng-TS chịu hơi muối biển nên tổ cơ điện bảo dưỡng định kỳ cực kỳ cẩn thận!", "Mỗi khi tàu PSV cập bến kỹ thuật giàn hay trực thăng đổi ca hạ cánh, anh em cơ điện đều có mặt hỗ trợ kịp thời!"])},
		{"id": "og_logistics", "name": "KS. Bùi Thanh Hải", "role": "Điều phối Hậu cần Dầu khí", "group": "oil_gas", "military": false, "home": "civilian_house_11", "work": "oil_gas_hq", "slot": "og_core_rack", "appearance": pal_og_log_yel, "area_report": "Trạm Bơm & Điều phối Hậu cần Dầu khí bảo đảm cung cấp nhiên liệu ổn định cho xe KamAZ-65224 vận chuyển tới Sân bay, Quân Cảng và Lữ đoàn 147!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Các bồn chứa nhiên liệu tại Trụ sở Dầu khí luôn sẵn sàng cấp dầu cho 3 tuyến xe KamAZ-65224 phục vụ toàn đảo!", "Vật tư khoan, hóa phẩm và đồ bảo hộ cho Giàn Đại Hùng-TS đã đóng kiện gọn gàng chờ tàu PSV Trường Sa-09 vận chuyển ra khơi!", "Nhờ nguồn nhiên liệu tại chỗ từ Cụm Dầu khí mà kho dự trữ nhiên liệu Đảo Trường Sa Lớn luôn giữ cân bằng vững chắc!"])},
		{"id": "og_fso_admin", "name": "Chị Hoàng Ngọc Lan", "role": "Chuyên viên Tổng hợp & Xuất dầu FSO", "group": "oil_gas", "military": false, "body_type": "female_adult", "home": "civilian_house_8", "work": "oil_gas_hq", "slot": "og_admin_desk", "appearance": pal_og_fso_fem, "area_report": "Bộ phận Tổng hợp theo dõi mức chứa tàu kho nổi FSO Trường Sa-01, lập hồ sơ xuất bán dầu thô và điều tiết Quỹ Năng lượng Biển Đông!", "dialogues": PackedStringArray(["Chào Thủ Trưởng! Em đang theo dõi mức chứa bồn tàu kho nổi FSO Trường Sa-01 và chuẩn bị hồ sơ phê duyệt xuất bán dầu thô!", "Khi tồn kho FSO đạt trên 25%, Thủ Trưởng có thể phê duyệt xuất dầu trực tiếp trên Máy tính bảng Chỉ huy để tăng ngân sách và uy tín toàn đảo!", "Mọi chứng từ cấp bù nhiên liệu cho đảo và lịch luân chuyển kỹ sư ra giàn đều được cập nhật đầy đủ trên bàn điều phối ạ!"])},

		# --- 15. V12.0.0 HQ-179 Đinh Tiên Hoàng Frigate Officer Crew (+6 -> group: "hq179") ---
		{"id": "hq179_cpt", "name": "Trung tá Phạm Minh Dũng", "role": "Thuyền trưởng Tàu HQ-179", "group": "hq179", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "hq179", "appearance": pal_officer_white, "area_report": "Kỳ hạm HQ-179 Đinh Tiên Hoàng neo chuẩn Cầu Cảng Kỳ Hạm, radar Poliment AESA 4 mặt, 48 ống VLS và hệ thống CODAG đạt 100% sẵn sàng!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Kỳ hạm HQ-179 Đinh Tiên Hoàng luôn trong trạng thái sẵn sàng rời bến tuần tra Biển Đông trong 5 phút!", "Kíp sĩ quan tàu phối hợp chặt chẽ cùng tổ bay Ka-27PL bảo vệ vững chắc chủ quyền quần đảo Trường Sa!"])},
		{"id": "hq179_pol", "name": "Thiếu tá Trần Quốc Thắng", "role": "Chính trị viên Tàu HQ-179", "group": "hq179", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "hq179", "appearance": pal_officer_white, "area_report": "Tập thể cán bộ chiến sĩ Kỳ hạm HQ-179 đoàn kết, kỷ luật nghiêm, 100% làm chủ vũ khí trang bị hiện đại!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tinh thần thủy thủ đoàn Kỳ hạm HQ-179 rất phấn khởi, sẵn sàng đi biển dài ngày bất kể sóng lớn!", "Khi tàu neo cảng, anh em tranh thủ giao lưu cùng quân dân trên đảo và dự sinh hoạt chính trị tại Sở Chỉ Huy!"])},
		{"id": "hq179_nav", "name": "Đại úy Lê Hoàng Nam", "role": "Phó Thuyền trưởng Hàng hải · HQ-179", "group": "hq179", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "hq179", "appearance": pal_navy_officer, "area_report": "Hải đồ điện tử ECDIS, tuyến luồng ra vào Cầu Cảng Kỳ Hạm và điểm chuẩn tránh bãi cạn đều được cập nhật chuẩn xác từng mét!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hệ thống hải đồ điện tử ECDIS và radar hàng hải trên Đài Chỉ Huy Kính 360° HQ-179 hiệu chuẩn chính xác tuyệt đối!", "Mọi tuyến tuần tra quanh Đảo Đá Lớn, Đảo An Bang và Nhà Giàn DK1/15 đã nạp sẵn vào máy tính hàng hải!"])},
		{"id": "hq179_wpn", "name": "Đại úy Nguyễn Tiến Đạt", "role": "Trưởng ngành Vũ khí - Tên lửa · HQ-179", "group": "hq179", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "hq179", "appearance": pal_navy_officer, "area_report": "Hầm phóng thẳng đứng 48 ống VLS (16 UKSK + 32 Redut), pháo hạm A-192M 130mm và tổ hợp phòng thủ tầm gần Palash nạp đủ đạn 100%!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Toàn bộ 48 ống phóng VLS và pháo hạm 130mm trên HQ-179 đều báo xanh sẵn sàng khai hỏa khi có lệnh!", "Ngành Vũ khí vừa hoàn tất kiểm tra điện tử hệ thống kiểm soát hỏa lực đa mục tiêu!"])},
		{"id": "hq179_eng", "name": "Thượng úy Hoàng Gia Bảo", "role": "Trưởng ngành Cơ điện · HQ-179", "group": "hq179", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "hq179", "appearance": pal_navy_k82, "area_report": "Phòng máy CODAG gồm 2 tua-bin khí M90FR và 2 diesel 10D49 vận hành êm mượt, giúp HQ-179 tăng tốc lên 54 km/h nhẹ nhàng!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hai tổ tua-bin khí M90FR và hộp số RO55 của Kỳ hạm HQ-179 vừa kiểm tra dầu áp suất đạt chuẩn 100%!", "Kíp cơ điện đảm bảo nguồn điện sạch liên tục cho hệ thống radar Poliment AESA và toàn bộ khoang tàu!"])},
		{"id": "hq179_cic", "name": "Thượng úy Vũ Minh Quân", "role": "Sĩ quan Tác chiến CIC · HQ-179", "group": "hq179", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "hq179", "appearance": pal_navy_k82, "area_report": "Phòng Tác chiến CIC HQ-179 hòa mạng Link-T trực tiếp với Sở Chỉ Huy Đảo và C-295 AEW&C 8904, bám sát 360° không gian biển trời!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Bốn bàn điều khiển Poliment AESA trong Phòng CIC HQ-179 theo dõi sắc nét mọi mục tiêu tầm xa!", "Chỉ cần Thủ Trưởng hạ lệnh từ CIC hay Đài Chỉ Huy, toàn tàu triển khai đội hình tác chiến ngay tức khắc!"])},

		# --- 16. V12.0.0 Coast Guard Officers: CSB 8002 (DN-2000) & CSB 8005 (Damen OPV 1800) (+10 -> group: "coast_guard") ---
		{"id": "csb8002_cpt", "name": "Thiếu tá Nguyễn Hữu Tùng", "role": "Thuyền trưởng CSB 8002", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8002", "appearance": pal_csb_officer, "area_report": "Tàu Cảnh sát biển CSB 8002 (DN-2000) neo Cầu Cảng 3 Đông sẵn sàng tuần tra thực thi pháp luật và cứu hộ cứu nạn 24/7!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tàu CSB 8002 cùng xuồng RHIB và trực thăng SAR trên boong đuôi sẵn sàng xuất kích bất cứ lúc nào!", "Kíp tàu luôn coi việc cứu hộ bà con ngư dân gặp nạn trên biển là mệnh lệnh từ trái tim!"])},
		{"id": "csb8002_pol", "name": "Đại úy Phan Văn Khoa", "role": "Chính trị viên CSB 8002", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8002", "appearance": pal_csb_officer, "area_report": "Cán bộ chiến sĩ CSB 8002 giữ vững bản lĩnh thực thi pháp luật trên biển, kiên quyết, kiên trì bảo vệ ngư trường Trường Sa!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Mỗi chuyến tuần tra của CSB 8002 đều kết hợp tuyên truyền pháp luật và trao tặng cờ Tổ quốc cho ngư dân!", "Anh em trên tàu rất tự hào được sát cánh cùng quân dân Đảo Trường Sa Lớn!"])},
		{"id": "csb8002_xo", "name": "Đại úy Trần Đức Mạnh", "role": "Phó Thuyền trưởng CSB 8002", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8002", "appearance": pal_csb_officer, "area_report": "Hệ thống pháo 76mm, 23mm, 2 vòi rồng cao áp trái-phải và thang dây mạn trái CSB 8002 kiểm tra kỹ thuật hoàn hảo!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hai vòi rồng áp lực cao và đài chỉ huy tự lái của CSB 8002 vận hành trơn tru 100%!", "Khi Thủ Trưởng thả Flycam từ sàn đáp đuôi tàu, tôi sẽ trực tiếp giữ hải trình ổn định và tránh đảo an toàn!"])},
		{"id": "csb8002_rhib", "name": "Thượng úy Đặng Quang Vinh", "role": "Sĩ quan Xuồng RHIB & SAR · CSB 8002", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8002", "appearance": pal_csb_field, "area_report": "Cần cẩu davit mạn trái và xuồng cao tốc RHIB CSB 8002-01 sẵn sàng hạ thủy áp sát tàu bị nạn trong 90 giây!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Xuồng cao tốc RHIB CSB 8002-01 nạp đầy nhiên liệu, động cơ đẩy phản lực nổ máy ngay lần đề đầu tiên!", "Sóng cấp 6-7 anh em tổ RHIB vẫn áp sát vớt người bị nạn an toàn tuyệt đối!"])},
		{"id": "csb8002_med", "name": "Trung úy QNCN Lê Thị Thu Trang", "role": "Quân y & Cứu hộ · CSB 8002", "group": "coast_guard", "military": true, "body_type": "female_adult", "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8002", "appearance": pal_csb_med_fem, "area_report": "Túi cấp cứu chống đuối nước, bình oxy y tế và khoang sơ cứu trên CSB 8002 đồng bộ chặt chẽ với Bệnh Viện Quân Dân Y đảo!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Cơ số thuốc cấp cứu trên biển và cáng nổi của CSB 8002 luôn kiểm tra đầy đủ từng ngày!", "Khi đưa nạn nhân SAR về Cầu Cảng 3, em phối hợp ngay với xe cấp cứu 115 chuyển vào Bệnh Viện Quân Dân Y ạ!"])},
		{"id": "csb8005_cpt", "name": "Thiếu tá Đinh Xuân Trường", "role": "Thuyền trưởng CSB 8005 (OPV 1800)", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8005", "appearance": pal_csb_officer, "area_report": "Tàu CSB 8005 (Damen OPV 1800) neo Cầu Cảng 3 Tây sẵn sàng tuần tra dài ngày và mở sàn đáp trực thăng đón EC-225!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tàu CSB 8005 thiết kế mũi rìu Damen OPV 1800 vượt sóng cực êm, sàn đáp đuôi luôn mở sẵn đón trực thăng EC-225!", "Chỉ cần có tín hiệu cấp cứu SAR ngoài khơi, CSB 8005 nhổ neo tăng tốc ứng cứu ngay lập tức!"])},
		{"id": "csb8005_pol", "name": "Đại úy Võ Hoàng Phúc", "role": "Chính trị viên CSB 8005", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8005", "appearance": pal_csb_officer, "area_report": "Cán bộ chiến sĩ CSB 8005 quyết tâm hoàn thành xuất sắc nhiệm vụ tuần tra bảo vệ chủ quyền và cứu hộ hàng hải vùng biển Trường Sa!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Biên chế mới trên tàu CSB 8005 làm chủ hoàn toàn trang thiết bị hiện đại, tinh thần thi đua rất cao!", "Hai tàu CSB 8002 và CSB 8005 phối hợp nhịp nhàng thành điểm tựa vững chắc cho bà con ngư dân!"])},
		{"id": "csb8005_xo", "name": "Đại úy Bùi Thanh Lâm", "role": "Phó Thuyền trưởng CSB 8005", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8005", "appearance": pal_csb_officer, "area_report": "Pháo 76mm, pháo tự động 30mm, hệ thống định vị và đèn hiệu sàn đáp trực thăng CSB 8005 kiểm tra đạt chuẩn 100%!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Sàn đáp mở đuôi tàu CSB 8005 đã kẻ vạch chuẩn và kiểm tra hệ thống lưới chống trượt đón EC-225!", "Hệ thống pháo 76mm và 30mm cùng bộ định vị hàng hải luôn duy trì sẵn sàng chiến đấu cao nhất!"])},
		{"id": "csb8005_rhib", "name": "Thượng úy Phạm Công Minh", "role": "Sĩ quan Tuần tra & RHIB · CSB 8005", "group": "coast_guard", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8005", "appearance": pal_csb_field, "area_report": "Xuồng cao tốc RHIB CSB 8005-01 cùng dây kéo, phao cứu sinh tự bơm đã sẵn sàng cho mọi tình huống cứu nạn!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tổ xuồng RHIB CSB 8005-01 luyện tập hạ thủy cứu hộ liên tục để rút ngắn tối đa thời gian tiếp cận nạn nhân!", "Thủ Trưởng cứ yên tâm, mọi phao tròn, đèn hiệu và bộ đàm chống nước trên xuồng đều đầy pin 100%!"])},
		{"id": "csb8005_med", "name": "Trung úy QNCN Nguyễn Ngọc Ánh", "role": "Quân y & Cứu hộ · CSB 8005", "group": "coast_guard", "military": true, "body_type": "female_adult", "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb8005", "appearance": pal_csb_med_fem, "area_report": "Khoang quân y CSB 8005 trang bị đủ bộ hồi sức cấp cứu, cáng nâng trực thăng và thuốc men phục vụ cứu hộ hàng hải!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Em vừa kiểm kê xong tủ thuốc cấp cứu và máy đo SpO2 trên tàu CSB 8005, sẵn sàng tiếp nhận bệnh nhân SAR!", "Nếu cần chuyển gấp bằng trực thăng EC-225, sân đáp đuôi CSB 8005 rất thuận tiện cho việc bàn giao nạn nhân ạ!"])},

		# --- 17. V12.0.0 Full Aircrews for All 9 Aircraft & Helicopters (+18 -> group: "aviation", total 20 military aviation!) ---
		{"id": "pil_ec225_1", "name": "Thiếu tá Trần Hải Đăng", "role": "Cơ trưởng Trực thăng SAR EC-225", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "ec225", "appearance": pal_pilot_cmd, "area_report": "Trực thăng EC-225 Super Puma tại Sân đỗ H luôn đầy nhiên liệu, sẵn sàng đưa Thủ Trưởng công tác hoặc bay SAR cẩu nạn nhân!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Trực thăng EC-225 kiểm tra động cơ Makila 2A1 đạt chuẩn 100%, sẵn sàng cất cánh ra DK1/15, Giàn Đại Hùng-TS hay sàn đáp CSB 8005!", "Hệ thống tự cân bằng hạ cánh và bộ tời cứu hộ SAR mới trên EC-225 hoạt động cực kỳ chính xác ạ!"])},
		{"id": "pil_ec225_2", "name": "Đại úy Lê Quang Trung", "role": "Cơ phó & Vận hành Tời SAR EC-225", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "ec225", "appearance": pal_pilot_co, "area_report": "Hệ thống cáp tời cứu hộ SarHeliHoistKit, giỏ cứu hộ và dây an toàn trên EC-225 kiểm định chịu tải an toàn tuyệt đối!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Bộ cáp tời cứu hộ điện trên EC-225 vận hành êm mượt, sẵn sàng treo lơ lửng cẩu ngư dân trong sóng lớn!", "Khi có lệnh bay SAR, tổ bay EC-225 chỉ mất chưa đầy 2 phút để cơ động ra sân đỗ H và khởi động cánh quạt!"])},
		{"id": "pil_vn8618_1", "name": "Đại úy Nguyễn Xuân Bắc", "role": "Cơ trưởng Trực thăng VN-8618", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "vn8618", "appearance": pal_pilot_cmd, "area_report": "Trực thăng tiếp tế VN-8618 bảo đảm tuyến bay định kỳ và cấp cứu MEDEVAC giữa Đảo Trường Sa Lớn, Nhà Giàn DK1/15 và Giàn Đại Hùng-TS!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Trực thăng VN-8618 luôn sẵn sàng cất cánh tiếp tế hàng tươi sống, đổi ca kỹ sư và bay cấp cứu khẩn cấp!", "Tổ bay thuộc lòng từng hướng gió tại sàn đáp Nhà Giàn DK1/15 và Giàn khoan Đại Hùng-TS!"])},
		{"id": "pil_vn8618_2", "name": "Thượng úy Phạm Nhật Minh", "role": "Cơ phó Trực thăng VN-8618", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "vn8618", "appearance": pal_pilot_co, "area_report": "Hệ thống cẩu hàng treo ngoài, thông số khí tượng tuyến bay và kênh ATC sân đỗ tiếp tế của VN-8618 hoạt động hoàn hảo!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Hàng tiếp tế cho DK1/15 và Giàn khoan đã cân tải chuẩn tâm, đảm bảo cất hạ cánh êm ái an toàn!", "Mỗi khi bay SAR, chúng em phối hợp chặt với xe cấp cứu 115 đón ngay cạnh sân đỗ H!"])},
		{"id": "pil_su30_8581_1", "name": "Trung tá Vũ Quốc Khánh", "role": "Phi đội trưởng Tiêm kích Su-30MK2 8581", "group": "aviation", "military": true, "home": "guest_house", "work": "aewc_bunker", "assigned_vehicle_id": "su30_8581", "appearance": pal_pilot_cmd, "area_report": "Biên đội tiêm kích đa năng Su-30MK2 8581 & 8582 trực chiến QRA Lô P-I sẵn sàng xuất kích đánh chặn mục tiêu ADIZ trong vài phút!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tiêm kích Su-30MK2 số hiệu 8581 và biên đội trực chiến QRA sẵn sàng bật tăng lực rời đường băng 09/27 ngay khi có lệnh!", "Động cơ AL-31FP và tên lửa R-77, Kh-31A trên chiếc 8581 đã kiểm tra thông mạch hoàn hảo!"])},
		{"id": "pil_su30_8581_2", "name": "Đại úy Hoàng Anh Tuấn", "role": "Sĩ quan Vũ khí WSO Su-30MK2 8581", "group": "aviation", "military": true, "home": "guest_house", "work": "aewc_bunker", "assigned_vehicle_id": "su30_8581", "appearance": pal_pilot_co, "area_report": "Radar điều khiển hỏa lực N001VEP, đường truyền dữ liệu Link-T và hệ thống tác chiến điện tử trên Su-30MK2 8581 hoạt động 100%!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Buồng lái sau Su-30MK2 8581 đồng bộ trực tiếp mục tiêu không và biển từ mạng C4ISR và máy bay AEW&C 8904!", "Sẵn sàng cơ động đội hình biên đội 2 chiếc bảo vệ tuyệt đối vùng trời Quần đảo Trường Sa!"])},
		{"id": "pil_su30_8582_1", "name": "Thiếu tá Đỗ Minh Hiếu", "role": "Phi công chính Tiêm kích Su-30MK2 8582", "group": "aviation", "military": true, "home": "guest_house", "work": "aewc_bunker", "assigned_vehicle_id": "su30_8582", "appearance": pal_pilot_cmd, "area_report": "Tiêm kích Su-30MK2 số hiệu 8582 tại Bay F2 Sân đỗ QRA nạp đủ nhiên liệu, dù giảm tốc và pháo sáng cảnh báo sẵn sàng xuất kích!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Số 2 biên đội Su-30MK2 8582 sẵn sàng cất cánh giữ đội hình bậc thang phải cùng Phi đội trưởng 8581!", "Được bay giữ bầu trời Trường Sa là vinh dự lớn nhất của người phi công Không quân Nhân dân Việt Nam!"])},
		{"id": "pil_su30_8582_2", "name": "Thượng úy Ngô Văn Toàn", "role": "Sĩ quan Vũ khí WSO Su-30MK2 8582", "group": "aviation", "military": true, "home": "guest_house", "work": "aewc_bunker", "assigned_vehicle_id": "su30_8582", "appearance": pal_pilot_co, "area_report": "Hệ thống dẫn đường quán tính, nhận diện địch-ta IFF và treo vũ khí của Su-30MK2 8582 đạt trạng thái sẵn sàng chiến đấu cấp 1!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tham số bay tuần tra CAP và trinh sát chuỗi đảo ngoài khơi đã nạp sẵn vào máy tính bay Su-30MK2 8582!", "Hệ thống thông tin chỉ huy với Tháp ATC và Hầm AEW&C cực kỳ rõ nét ạ!"])},
		{"id": "pil_c295m_1", "name": "Thiếu tá Bùi Mạnh Hùng", "role": "Cơ trưởng Vận tải C-295M 8901", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "c295m", "appearance": pal_pilot_cmd, "area_report": "Máy bay vận tải quân sự C-295M 8901 tại Stand 1 sẵn sàng cầu hàng không chở vật tư, đoàn công tác và cấp cứu MEDEVAC về đất liền!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! C-295M 8901 đã kiểm tra khoang hàng đuôi và hệ thống cáng y tế, sẵn sàng bay tuyến Cam Ranh - Trường Sa!", "Đèn PAPI-4 góc 3.6° trên đường băng 09/27 giúp chúng em hạ cánh cực chuẩn ngay cả lúc chiều tối!"])},
		{"id": "pil_c295m_2", "name": "Đại úy Trịnh Quốc Việt", "role": "Cơ phó Vận tải C-295M 8901", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "c295m", "appearance": pal_pilot_co, "area_report": "Hồ sơ tải trọng, nhiên liệu dự phòng và kế hoạch bay khí tượng hành lang đất liền của C-295M 8901 đã phê duyệt đầy đủ!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tổ bay C-295M 8901 vừa hoàn tất kiểm tra hệ thống điện tử buồng lái và phanh đảo chiều cánh quạt!", "Mỗi chuyến hạ cánh mang thư từ và nhu yếu phẩm ra cho anh em trên đảo là niềm vui lớn nhất của tổ bay!"])},
		{"id": "pil_aewc_1", "name": "Thiếu tá Phan Thanh Sơn", "role": "Cơ trưởng Cảnh báo sớm AEW&C 8904", "group": "aviation", "military": true, "home": "guest_house", "work": "aewc_bunker", "assigned_vehicle_id": "c295_aewc", "appearance": pal_pilot_cmd, "area_report": "Máy bay cảnh báo sớm C-295 AEW&C 8904 trực trong Nhà vòm Stand 2, sẵn sàng lên độ cao 260m mở vòng quét radar 360° tầm xa!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! C-295 AEW&C 8904 trong Nhà vòm S2 luôn sẵn sàng lăn ra đường băng 09/27 bay cảnh giới bầu trời Trường Sa!", "Khi chúng em lên vị trí trực ban trên không, mọi mục tiêu bay thấp ngoài tầm radar mặt đất đều hiện rõ trên màn hình Sở Chỉ Huy!"])},
		{"id": "pil_aewc_2", "name": "Đại úy Lưu Đức Huy", "role": "Sĩ quan Radar bay AEW&C 8904", "group": "aviation", "military": true, "home": "guest_house", "work": "aewc_bunker", "assigned_vehicle_id": "c295_aewc", "appearance": pal_pilot_co, "area_report": "Đĩa radar AESA EL/W-2090 trên lưng C-295 AEW&C 8904 và đường truyền Link-T đồng bộ tuyệt đối với Hầm C4ISR & Su-30MK2!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Tổ hợp radar bay 360° trên chiếc 8904 đã hiệu chỉnh sạch nhiễu mặt biển, sẵn sàng dẫn đường đánh chặn!", "Tín hiệu IFF nhận diện tàu cá và máy bay dân dụng được phân loại tự động cực nhanh!"])},
		{"id": "pil_casa_1", "name": "Đại úy Đặng Hoàng Long", "role": "Cơ trưởng Tuần thám CASA-212", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "casa212", "appearance": pal_pilot_cmd, "area_report": "Máy bay tuần thám biển CASA-212 8981 sẵn sàng xuất kích trinh sát các đảo nổi, đảo chìm và hỗ trợ tìm kiếm cứu nạn trên biển!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! CASA-212 8981 kiểm tra tiền bay hoàn tất, sẵn sàng tuần thám độ cao 95m chụp ảnh quang học toàn vùng biển!", "Cửa sổ quan sát lồi hai bên thân máy bay giúp tổ bay phát hiện phao cứu sinh từ cự ly rất xa!"])},
		{"id": "pil_casa_2", "name": "Thượng úy Mai Văn Kiên", "role": "Cơ phó Tuần thám CASA-212", "group": "aviation", "military": true, "home": "guest_house", "work": "air_terminal", "assigned_vehicle_id": "casa212", "appearance": pal_pilot_co, "area_report": "Radar biển MSS-6000, hệ thống liên lạc VHF hàng hải và bản đồ ngư trường trên CASA-212 8981 vận hành ổn định 100%!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Radar quét mặt biển của CASA-212 cập nhật vị trí tàu thuyền liên tục về Trung tâm Chỉ huy!", "Thời tiết hôm nay tầm nhìn tốt, rất thuận lợi cho chuyến bay tuần thám quanh quần đảo Trường Sa!"])},
		{"id": "pil_ka27_1", "name": "Đại úy Cao Hữu Nghĩa", "role": "Cơ trưởng Trực thăng Ka-27PL 7543", "group": "aviation", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "ka27pl", "appearance": pal_pilot_cmd, "area_report": "Trực thăng săn ngầm đồng trục Ka-27PL 7543 biên chế trong hầm đuôi Kỳ hạm HQ-179, sẵn sàng xuất kích săn ngầm ASW mọi cấp sóng!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Cánh quạt đồng trục ngược chiều giúp Ka-27PL 7543 giữ ổn định tuyệt vời khi cất hạ cánh trên boong HQ-179 trong gió lớn!", "Có lệnh từ Kỳ hạm là tổ bay đẩy máy bay ra sàn đáp H và cất cánh tuần tra chống ngầm ngay!"])},
		{"id": "pil_ka27_2", "name": "Thượng úy Tạ Minh Đức", "role": "Hoa tiêu Sonar Ka-27PL 7543", "group": "aviation", "military": true, "home": "guest_house", "work": "hq179_interior", "assigned_vehicle_id": "ka27pl", "appearance": pal_pilot_co, "area_report": "Hệ thống sonar nhúng VGS-3, phao thủy âm và khoang ngư lôi chống ngầm của Ka-27PL 7543 đồng bộ chặt chẽ với CIC HQ-179!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Bộ tời sonar nhúng và máy phân tích thủy âm trên Ka-27PL 7543 vừa kiểm tra đạt độ nhạy chuẩn 100%!", "Tổ bay phối hợp nhịp nhàng với Thuyền trưởng Phạm Minh Dũng và Phòng CIC HQ-179 trong mọi bài diễn tập ASW!"])},
		{"id": "pil_csbsar_1", "name": "Đại úy Trương Công Thành", "role": "Cơ trưởng Trực thăng CSB SAR", "group": "aviation", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb_sar", "appearance": pal_pilot_cmd, "area_report": "Trực thăng CSB SAR-01 trên sàn đáp đuôi tàu CSB 8002 sẵn sàng cất cánh bay tuần tra bảo vệ tàu và cẩu cứu hộ khẩn cấp!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Trực thăng CSB SAR-01 chốt dây neo an toàn trên sàn đáp CSB 8002, mở máy cất cánh ngay khi có tín hiệu cứu nạn!", "Tổ bay tập luyện thường xuyên các phương án hạ cánh boong tàu đang chạy trên sóng cấp 5-6!"])},
		{"id": "pil_csbsar_2", "name": "Thượng úy Hồ Quang Huy", "role": "Cơ phó Trực thăng CSB SAR", "group": "aviation", "military": true, "home": "guest_house", "work": "guest_house", "assigned_vehicle_id": "csb_sar", "appearance": pal_pilot_co, "area_report": "Đèn rọi tìm kiếm ban đêm, bộ đàm kênh 16 hàng hải và giỏ cứu sinh của CSB SAR-01 luôn trong trạng thái sẵn sàng 100%!", "dialogues": PackedStringArray(["Báo cáo Thủ Trưởng! Đèn tìm kiếm và bộ đàm cứu nạn kênh 16 trên trực thăng CSB SAR-01 đã kiểm tra rõ nét 100%!", "Khi tàu CSB 8002 nhổ neo rời Cầu Cảng 3 Đông, tổ bay chúng em cơ động lên tàu đồng hành ngay lập tức!"])},
	]

	var group_extra_lines: Dictionary = {
		"military": PackedStringArray([
			"Sáng nay cờ Tổ quốc trên Quảng trường tung bay đẹp quá, Thủ Trưởng ạ!",
			"Mọi điện lệnh từ Thủ Trưởng đều được quán triệt tức thì tới từng phân đội!",
			"Quân dân Trường Sa luôn đoàn kết một lòng, sẵn sàng bảo vệ từng tấc đảo!",
		]),
		"marine": PackedStringArray([
			"Anh em Lữ đoàn HQĐB 147 rèn thể lực đều đặn, gió biển càng mạnh tinh thần càng thép!",
			"Chiều nay 16h15 xong ca gác anh em lại ra sân làm kèo bóng chuyền 3v3 Thủ Trưởng nhé!",
			"Vũ khí trang bị được lau dầu chống muối biển kỹ lưỡng mỗi ngày, sẵn sàng chiến đấu 100%!",
		]),
		"radar": PackedStringArray([
			"Mắt thần Trường Sa quét liên tục 24/24, không để sót bất kỳ mục tiêu lạ nào!",
			"Tín hiệu Radar & dẫn đường đường băng 09/27 hoạt động chính xác tuyệt đối!",
			"Bầu trời và vùng biển quanh đảo hôm nay yên bình lắm, thưa Thủ Trưởng!",
		]),
		"aviation": PackedStringArray([
			"Đường băng Trường Sa sạch gọn, gió ngang nhẹ rất lý tưởng cho EC-225 và CASA-212!",
			"Thư từ và hàng tiếp tế từ đất liền được chuyển tận tay cán bộ chiến sĩ ngay trong ngày!",
			"Trạm Khí tượng và Nhà Ga cảng luôn phối hợp nhịp nhàng phục vụ tàu thuyền cập bến!",
		]),
		"visitor": PackedStringArray([
			"Về đất liền tôi sẽ kể cho mọi người nghe Trường Sa Lớn xanh tươi và hiện đại thế nào!",
			"Tình cảm quân dân trên đảo thật ấm áp, ai cũng hiếu khách và kiên cường!",
			"Chuyến tàu HQ-571 ra thăm Trường Sa là kỷ niệm không thể nào quên trong đời tôi!",
		]),
		"fisherman": PackedStringArray([
			"Trường Sa là ngôi nhà thứ hai giữa biển khơi của bà con ngư dân miền Trung chúng tôi!",
			"Nhờ nước ngọt, đá lạnh và Bệnh Viện Quân Dân Y đảo mà mỗi chuyến ra khơi tụi em vững tâm hẳn!",
			"Mùa này cá ngừ đại dương và mực ống trúng đậm, bà con ai cũng phấn khởi!",
		]),
		"medical": PackedStringArray([
			"Bệnh Viện Quân Dân Y luôn sáng đèn 24/7 chăm lo sức khỏe cho chiến sĩ, bà con và ngư dân!",
			"Thủ Trưởng đi kiểm tra ngoài nắng nhớ uống đủ nước và giữ gìn sức khỏe nhé!",
			"Tủ thuốc cấp cứu và máy theo dõi sinh tồn đã kiểm định đầy đủ, sẵn sàng mọi tình huống!",
		]),
		"school": PackedStringArray([
			"Em rất thích học về lịch sử biển đảo Việt Nam và hát cùng các chú bộ đội!",
			"Hoa Bàng Vuông và cây Phong Ba quanh sân trường nở rộ đẹp lắm Thủ Trưởng ơi!",
			"Mỗi sáng chào cờ cùng các chú Hải quân là giờ phút em tự hào nhất!",
		]),
		"cultural": PackedStringArray([
			"Tiếng đàn guitar giữa biển đêm Trường Sa giúp anh em vơi nỗi nhớ nhà biết bao!",
			"Mời Thủ Trưởng ghé Nhà Văn Hóa và Quán Nước giao lưu cùng bà con, chiến sĩ nhé!",
			"Sách báo đất liền gửi ra lúc nào cũng được anh em chuyền tay nhau đọc say mê!",
		]),
		"civilian": PackedStringArray([
			"Điện mặt trời sáng cả đêm, nước ngọt dồi dào, đời sống bà con trên đảo ngày càng sung túc!",
			"Cảm ơn Thủ Trưởng và các chú bộ đội luôn giúp bà con chăm sóc vườn rau, sửa mái nhà!",
			"Tối mát gió biển thổi lồng lộng, cả thị trấn ra dạo Quảng trường vui lắm anh Thủ Trưởng!",
		]),
		"family": PackedStringArray([
			"Nhà cửa ngập nắng biển, quạt quay mát rượi, mời Thủ Trưởng ngồi chơi uống nước trà nhé!",
			"Bà con thị trấn Trường Sa lúc nào cũng sum vầy đầm ấm, thương quý bộ đội như người nhà!",
			"Hôm nay rau vườn đảo xanh tốt, cá biển tươi ngon lắm, Thủ Trưởng ở lại dùng cơm nhé!",
		]),
		"sub_crew": PackedStringArray([
			"Thủy thủ đoàn Tàu ngầm Kilo 636 HQ-182 Hà Nội luôn giữ kỷ luật thép, sẵn sàng lặn sâu tuần tra dài ngày!",
			"Mọi cửa khoang kín nước, van khí nén áp suất và máy phát Diesel-Điện đều được kiểm tra định kỳ mỗi giờ!",
			"Tự hào mang trên vai truyền thống Lữ đoàn Tàu ngầm 189, kiên cường bảo vệ chủ quyền Trường Sa!",
		]),
		"airfield_guard": PackedStringArray([
			"Nghiêm! Chào Thủ Trưởng vào kiểm tra Sân Bay & Tiểu đoàn UAV!",
			"Cổng kiểm soát Sân Bay 09/27 bảo vệ nghiêm ngặt 24/24, không để lọt bất kỳ vi phạm nào!",
			"Thanh chắn tự động luôn sẵn sàng mở đón Thủ Trưởng và kíp trực bay EC-225, CASA-212, UAV!",
		]),
		"uav_battalion": PackedStringArray([
			"Đôi mắt trên không của Tiểu đoàn UAV giúp bảo vệ trọn vẹn vùng trời và vùng biển Trường Sa!",
			"Hình ảnh trực tiếp từ UAV-01 truyền thẳng về màn hình trung tâm sắc nét từng chi tiết!",
			"Cán bộ chiến sĩ Tiểu đoàn UAV làm chủ hoàn toàn công nghệ trinh sát hiện đại ngày đêm!",
		]),
		"market_vendor": PackedStringArray([
			"Chợ Thị Trấn Trường Sa sáng chiều lúc nào cũng rộn ràng tiếng cười quân dân!",
			"Cảm ơn Thủ Trưởng xây khu chợ mái tôn thoáng mát sạch sẽ cho bà con yên tâm buôn bán!",
			"Cá biển Âu Tàu, rau vườn đảo với hàng đất liền về đủ cả, sống giữa trùng khơi mà ấm áp như quê nhà!",
		]),
		"hq_guard": PackedStringArray([
			"Nghiêm! Chào Thủ Trưởng vào Sở Chỉ Huy Quần đảo Trường Sa!",
			"Vệ binh Sở Chỉ Huy giữ vững kỷ luật thép, bảo vệ tuyệt đối an toàn Trung tâm Chỉ huy 24/24!",
			"Báo cáo Thủ Trưởng, khuôn viên, cổng chính và các tuyến tuần tra đều bảo đảm an ninh 100%!",
		]),
		"commander_family": PackedStringArray([
			"Ở Trường Sa cả gia đình mình quây quần bên nhau thế này thật ấm áp và hạnh phúc!",
			"Gió biển chiều Trường Sa mát lành, nghe tiếng sóng vỗ bờ thấy lòng bình yên quá!",
		]),
		"oil_gas": PackedStringArray([
			"Ngọn đuốc trên Giàn Đại Hùng-TS sáng rực giữa Biển Đông là niềm tự hào của anh em ngành Dầu khí Trường Sa!",
			"Nguồn nhiên liệu ổn định từ Cụm Dầu khí giúp tàu thuyền, máy bay và doanh trại trên đảo luôn vững vàng!",
			"Cảm ơn Thủ Trưởng cùng lực lượng Hải quân và Cảnh sát biển luôn bảo vệ an toàn vùng biển quanh giàn khoan!",
		]),
		"hq179": PackedStringArray([
			"Kỳ hạm HQ-179 Đinh Tiên Hoàng là lá chắn thép trên mặt biển bảo vệ chủ quyền Quần đảo Trường Sa!",
			"Cán bộ chiến sĩ tàu HQ-179 rèn luyện chính quy, làm chủ hoàn toàn hệ thống Poliment AESA và 48 ống VLS!",
			"Hải trình dài ngày trên Biển Đông càng thêm vững tin khi có Sở Chỉ Huy Trường Sa luôn sát cánh!",
		]),
		"coast_guard": PackedStringArray([
			"Cảnh sát biển Việt Nam kiên quyết, kiên trì thực thi pháp luật và làm điểm tựa vững chắc cho bà con ngư dân!",
			"Biên đội CSB 8002 và CSB 8005 luôn duy trì trực cứu hộ cứu nạn SAR 24/7 trên vùng biển Trường Sa!",
			"Mỗi chuyến cứu nạn thành công đưa ngư dân về Bệnh Viện Quân Dân Y an toàn là niềm hạnh phúc lớn nhất của anh em!",
		]),
	}

	_gate_guards.clear()
	_gate_guard_cd.clear()
	_family_npcs.clear()
	_student_npcs.clear()
	_crew_npcs.clear()
	_crew_npc_world_indices.clear()
	_crew_disembark_timers.clear()
	_npcs_by_id.clear()
	_hq_patrol_loop_guard3.clear()
	_hq_patrol_loop_guard4.clear()

	for i in range(roster.size()):
		var profile := roster[i]
		# Merge faction-rich extra lines so EVERY NPC has 4–6 rotating contextual Vietnamese lines!
		var base_lines: PackedStringArray = profile.get("dialogues", PackedStringArray())
		var extra: PackedStringArray = group_extra_lines.get(str(profile.get("group", "")), PackedStringArray())
		var merged := PackedStringArray()
		for ln in base_lines:
			merged.append(ln)
		for ln in extra:
			if merged.size() >= 5:
				break
			merged.append(ln)
		profile["dialogues"] = merged

		# V8.5.0 OPT-5: pre-populate initial rank_code/is_qncn BEFORE add_child() so 48 military rigs build once at boot!
		if bool(profile.get("military", true)) and IslandCommandManager != null and IslandCommandManager.has_method("parse_initial_military_identity"):
			var parsed_id: Dictionary = IslandCommandManager.call("parse_initial_military_identity", str(profile.get("name", "")))
			profile["rank_code"] = str(parsed_id.get("rank_code", ""))
			profile["is_qncn"] = bool(parsed_id.get("is_qncn", false))
			profile["base_name"] = str(parsed_id.get("base_name", ""))
			profile["title_prefix"] = str(parsed_id.get("title_prefix", ""))

		var npc := NPC_SCENE.instantiate() as IslandNPC
		var seed_val := 100 + i * 17
		npc.configure_profile(profile, _player_ref, seed_val)
		add_child(npc)
		npcs.append(npc)
		if not npc.npc_id.is_empty():
			_npcs_by_id[npc.npc_id] = npc
		if npc.faction_group == "commander_family":
			_family_npcs.append(npc)
		if npc.is_student:
			_student_npcs.append(npc)
		if not npc.assigned_vehicle_id.is_empty():
			_crew_npcs.append(npc)
			_crew_npc_world_indices.append(npcs.size() - 1)
			_crew_disembark_timers.append(0.0)
		if npc.faction_group == "airfield_guard" or npc.npc_id == "hq_guard_1" or npc.npc_id == "hq_guard_2":
			_gate_guards.append(npc)
			_gate_guard_cd.append(0.0)
		elif npc.npc_id == "hq_guard_3":
			_hq_patrol_loop_guard3 = _build_shifted_hq_patrol_loop(seed_val, 0)
		elif npc.npc_id == "hq_guard_4":
			_hq_patrol_loop_guard4 = _build_shifted_hq_patrol_loop(seed_val, 2)

	# Wire zero-allocation peer reference for multi-directional soft NPC separation!
	for npc in npcs:
		npc.set_peer_npcs_ref(npcs)


static func _make_palette(
	uniform_style: String,
	shirt: Color,
	trousers: Color,
	accent: Color,
	hat: String = "none",
	hat_col: Color = Color.WHITE,
	short_sleeves: bool = false,
	shorts: bool = false,
	body_type: String = "male_adult",
	skin_tone: String = "medium",
	backpack_col: Color = Color(0.20, 0.44, 0.78),
	gear: String = "none",
	hair_style: String = "",
	face_style: String = "",
	hair_col: Color = Color(0.08, 0.07, 0.07),
	skirt_col: Color = Color(-1.0, 0.0, 0.0),
	apron_col: Color = Color(-1.0, 0.0, 0.0),
	gait_style: String = "",
	rubber_boots: bool = false,
	boot_col: Color = Color(0.11, 0.22, 0.28)
) -> Dictionary:
	var eff_face := face_style
	if eff_face.is_empty():
		if body_type == "phuong_anh":
			eff_face = "phuong_anh"
		elif body_type == "monk_elder":
			eff_face = "monk"
		elif body_type == "child":
			eff_face = "child"
		elif body_type == "teen_male":
			eff_face = "teen_male"
		elif body_type == "teen_female":
			eff_face = "teen_female"
		elif body_type == "female_adult":
			eff_face = "female_fair" if skin_tone == "fair" else "female_medium"
		elif skin_tone == "fair" or skin_tone == "medium" or skin_tone == "tanned" or skin_tone == "deep":
			eff_face = "male_" + skin_tone
		else:
			eff_face = "male_medium"
	var eff_gait := gait_style
	if eff_gait.is_empty():
		if eff_face.begins_with("elder_") or body_type == "monk_elder":
			eff_gait = "elder"
		elif body_type == "phuong_anh" or body_type == "female_adult" or body_type == "teen_female":
			eff_gait = "female"
		elif body_type == "child":
			eff_gait = "child"
	var d: Dictionary = {
		"body_type": body_type,
		"face_style": eff_face,
		"skin_tone": skin_tone,
		"uniform_style": uniform_style,
		"gear": gear,
		"shirt": shirt,
		"trousers": trousers,
		"shoes": Color(0.11, 0.12, 0.14),
		"hair": hair_col,
		"accent": accent,
		"short_sleeves": short_sleeves,
		"shorts": shorts,
		"hat": hat,
		"hat_color": hat_col,
		"backpack_color": backpack_col,
	}
	if not hair_style.is_empty():
		d["hair_style"] = hair_style
	if not eff_gait.is_empty():
		d["gait_style"] = eff_gait
	if rubber_boots:
		d["rubber_boots"] = true
		d["boot_color"] = boot_col
	if skirt_col.r >= 0.0:
		d["skirt_color"] = skirt_col
	if apron_col.r >= 0.0:
		d["apron_color"] = apron_col
	return d
