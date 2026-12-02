extends Node3D
class_name LivingIslandAI

## Wave 4 GTA 24h Living Island AI Orchestrator (`LivingIslandAI.tscn`):
## - Spawns 56 uniquely named Vietnamese NPCs across all island factions & civilian families
## - Drives full 8-phase 24h Living Island schedule + 3-shift 24/7 Radar + 4-hour rotating Guards
## - Runs real 3v3 Volleyball match (16:15–18:15) at Court (-16, 2.52, -153) with parabolic flying ball
## - Coordinates spontaneous paired conversations & contextual Vietnamese speech bubbles
## - Seamless InteriorManager sync: re-stages NPCs inside rooms if clock changes while indoors!

const NPC_SCENE: PackedScene = preload("res://scenes/characters/IslandNPC.tscn")

## Volleyball court (-16, 2.52, -153), net along x = -16 (top y = 5.0m)
const VBALL_CENTER := Vector3(-16.0, 2.52, -153.0)
const VBALL_SLOTS: Array[Vector3] = [
	# Team 0 (West side, facing East: yaw = -PI/2)
	Vector3(-19.2, 2.52, -155.4),
	Vector3(-21.8, 2.52, -153.0),
	Vector3(-19.2, 2.52, -150.6),
	# Team 1 (East side, facing West: yaw = +PI/2)
	Vector3(-12.8, 2.52, -155.4),
	Vector3(-10.2, 2.52, -153.0),
	Vector3(-12.8, 2.52, -150.6),
]

## 5 Strategic 24/7 Guard Posts (rotated every 4 hours among Brigade 147 Marines — never empty!)
const GUARD_POSTS: Array[Dictionary] = [
	{"name": "Cột Mốc Chủ Quyền", "pos": Vector3(6.8, 2.52, -138.0), "yaw": 0.0},
	{"name": "Cổng Tây Lữ Đoàn 147", "pos": Vector3(145.2, 2.48, -192.0), "yaw": PI * 0.5},
	{"name": "Trận Địa S-400 Tây Bắc", "pos": Vector3(-197.5, 2.48, -284.0), "yaw": -0.6},
	{"name": "Trận Địa S-400 Đông Bắc", "pos": Vector3(192.5, 2.48, -284.0), "yaw": 0.6},
	{"name": "Trận Địa Bastion-P Đông Nam", "pos": Vector3(155.5, 2.48, -138.0), "yaw": -0.35},
]

const PAIR_LINES_CALM: PackedStringArray = [
	"Sóng hôm nay êm quá, nhìn ra tận Nhà Giàn DK1 luôn!",
	"Chiều nay 16h15 ra sân làm trận bóng chuyền 3v3 nhé!",
	"Vườn rau cải xanh tốt ghê, tối nay canh ngon rồi!",
	"Tàu HQ-561 chuyến này mang nhiều thư đất liền lắm!",
	"Đảo Trưởng dạo này đi kiểm tra sát sao anh em yên tâm hẳn!",
	"Tối nay 19h Nhà Văn Hóa có đàn guitar hát về Trường Sa đấy!",
	"Hoa Bàng Vuông đêm nay nở thơm khắp sân luôn!",
	"Đường chạy bộ ven biển 1.05km sáng nay mát thật sự!",
]

const PAIR_LINES_WEATHER: PackedStringArray = [
	"Gió biển đổi hướng mạnh rồi, nhớ kiểm tra dây neo tàu nhé!",
	"Mưa rào xuống vườn rau xanh mơn mởn ngay!",
	"Bão gió thế này anh em trực trận địa vất vả quá!",
]

const VBALL_SHOUTS: PackedStringArray = [
	"Đập bóng đẹp quá đồng chí ơi!",
	"Chặn chắn tốt lắm!",
	"Cứu bóng hay quá! Lên lưới đi!",
	"Bỏ nhỏ hiểm hóc thật! 1 điểm nữa!",
	"Hoan hô! Trận bóng chiều Trường Sa sôi nổi quá!",
]

var npcs: Array[IslandNPC] = []
var _player_ref: Node3D = null
var _jog_track_3d: PackedVector3Array = PackedVector3Array()
var _last_phase_key: String = ""
var _last_time_hours: float = -1.0
var _schedule_check_accum: float = 0.0
var _pair_chat_timer: float = 4.0
var _combat_alert_active: bool = false
var _garrison_order: String = ""
var _garrison_order_timer: float = 0.0

# 3D Parabolic Flying Volleyball State
var _vball_mesh: MeshInstance3D = null
var _vball_active: bool = false
var _vball_t: float = 0.0
var _vball_duration: float = 1.45
var _vball_from: Vector3 = Vector3(-19.2, 4.1, -153.0)
var _vball_to: Vector3 = Vector3(-12.8, 4.1, -153.0)
var _vball_to_team: int = 1
var _vball_players: Array[IslandNPC] = []
var _vball_shout_cd: float = 5.0


func _ready() -> void:
	_build_jog_track_3d()
	_build_volleyball_prop()
	call_deferred("_initialize_population")


func _initialize_population() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var players := tree.get_nodes_in_group("player")
	if not players.is_empty():
		_player_ref = players[0] as Node3D

	_spawn_all_56_npcs()
	_last_time_hours = GameState.time_of_day

	# Wait for the baked NavigationRegion3D map to complete its initial synchronization cleanly
	var w3d := get_world_3d()
	if w3d != null:
		var nav_map := w3d.navigation_map
		for _f in range(6):
			if NavigationServer3D.map_get_iteration_id(nav_map) > 0:
				break
			await tree.physics_frame

	apply_schedule_for_hour(GameState.time_of_day, true)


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
	_last_phase_key = ""
	apply_schedule_for_hour(GameState.time_of_day, false)


## Wave 5 Garrison Order Override (combat_alert | flag_parade | brigade_training | civic_outreach | cultural_sports | "")
func set_garrison_order(order_id: String, duration_sec: float = 60.0) -> void:
	_garrison_order = order_id
	_garrison_order_timer = maxf(duration_sec, 0.0) if not order_id.is_empty() else 0.0
	_last_phase_key = ""
	apply_schedule_for_hour(GameState.time_of_day, false)


func get_active_garrison_order() -> String:
	return _garrison_order


func _build_jog_track_3d() -> void:
	_jog_track_3d.clear()
	for pt2: Vector2 in TruongSaIsland.JOG_TRACK_POINTS:
		_jog_track_3d.append(Vector3(pt2.x, 2.58, pt2.y))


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

	if _garrison_order_timer > 0.0:
		_garrison_order_timer -= delta
		if _garrison_order_timer <= 0.0 and not _garrison_order.is_empty():
			_garrison_order = ""
			_last_phase_key = ""
			apply_schedule_for_hour(GameState.time_of_day, false)

	# Check 24h schedule transitions (handles both natural clock & instant Sleep / T+2h jumps!)
	_schedule_check_accum += delta
	if _schedule_check_accum >= 0.40:
		_schedule_check_accum = 0.0
		var hr := GameState.time_of_day
		var hour_jump := absf(hr - _last_time_hours)
		if hour_jump > 12.0:
			hour_jump = 24.0 - hour_jump
		var phase_key := _compute_schedule_key(hr)
		if phase_key != _last_phase_key or hour_jump > 0.75:
			var snap := (hour_jump > 0.75)
			apply_schedule_for_hour(hr, snap)
		_last_time_hours = hr

	# Animate parabolic flying volleyball during 16:15–18:15 when outdoors
	_update_volleyball(delta)

	# Trigger periodic spontaneous paired conversations among nearby idle NPCs
	_pair_chat_timer -= delta
	if _pair_chat_timer <= 0.0:
		_pair_chat_timer = 7.5
		_trigger_random_paired_conversation()


func _compute_schedule_key(hr: float) -> String:
	var phase := _get_time_phase(hr)
	var radar_shift := int(floor(hr / 8.0)) % 3
	var guard_shift := int(floor(hr / 4.0)) % 2
	var alert_tag := "A1" if _combat_alert_active else "A0"
	return "%s_R%d_G%d_%s_O:%s" % [phase, radar_shift, guard_shift, alert_tag, _garrison_order]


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
	_last_phase_key = _compute_schedule_key(hr)
	var phase := _get_time_phase(hr)
	var radar_shift := int(floor(hr / 8.0)) % 3
	var guard_shift := int(floor(hr / 4.0)) % 2

	_vball_players.clear()
	_vball_active = (phase == "sports_sunset") or (_garrison_order == "cultural_sports" and hr >= 6.0 and hr < 18.0)

	for i in range(npcs.size()):
		var npc := npcs[i]
		var goal := _resolve_garrison_override(npc, i, hr, radar_shift)
		if goal.is_empty():
			goal = _resolve_goal_for_npc(npc, i, phase, radar_shift, guard_shift)
		npc.set_schedule_goal(goal, immediate_snap)
		if int(goal.get("volleyball_team", -1)) >= 0:
			_vball_players.append(npc)

	# If player is currently inside a walkable interior room, immediately re-sync room occupancy!
	if InteriorManager.is_inside_interior and InteriorManager.current_room != null:
		var slots: Array = []
		if InteriorManager.current_room.has_method("get_activity_slots"):
			slots = InteriorManager.current_room.call("get_activity_slots")
		InteriorManager.sync_npcs_for_building(InteriorManager.current_building_id, slots)


func _resolve_garrison_override(npc: IslandNPC, idx: int, hr: float, _radar_shift: int) -> Dictionary:
	if _garrison_order.is_empty():
		return {}
	var grp := npc.faction_group
	var id := npc.npc_id

	match _garrison_order:
		"combat_alert":
			# S-400 & Bastion-P combat positions: all Brigade 147 Marines sprint with rifles into trenches & batteries!
			if grp == "marine":
				var m_idx := int(id.trim_prefix("mar_")) - 1
				var combat_pts := [
					Vector3(-200.0, 2.48, -282.0), Vector3(-194.0, 2.48, -286.0),
					Vector3(195.0, 2.48, -282.0),  Vector3(190.0, 2.48, -286.0),
					Vector3(156.0, 2.48, -135.0),  Vector3(160.0, 2.48, -140.0),
					Vector3(145.5, 2.48, -192.0),  Vector3(8.5, 2.52, -138.0),
					Vector3(184.0, 2.48, -184.0),  Vector3(218.0, 2.48, -186.0),
				]
				return _outdoor(combat_pts[m_idx % combat_pts.size()], 0.0, "salute", "idle", "rifle", 1.8, "run")
			elif grp == "military":
				return _indoor("hq_command", "briefing_%d" % (1 + idx % 4), "type_radar", "talk_pair", "clipboard", "clipboard", Vector3(0.0, 2.52, -204.5))
		"flag_parade":
			# All garrison & officers assemble in crisp ranks at Sovereignty Monument Plaza!
			if npc.is_military:
				var col := idx % 8
				var row := int(idx / 8)
				var px := -14.0 + float(col) * 4.0
				var pz := -124.0 - float(row) * 3.2
				return _plaza_ceremony(px, pz)
		"brigade_training":
			# Brigade 147 runs obstacle course, pushups & armed 1.05km jogging around the Runway!
			if grp == "marine":
				var m_idx := int(id.trim_prefix("mar_")) - 1
				if m_idx < 4:
					var loop_goal := _loop_jog(4.4)
					loop_goal["prop"] = "rifle"
					loop_goal["alt_prop"] = "rifle"
					return loop_goal
				elif m_idx < 7:
					return _outdoor(Vector3(178.0 + float(m_idx - 4) * 4.2, 2.48, -183.5), 0.0, "climb_obstacle", "pushup", "none", 1.6, "run")
				else:
					return _outdoor(Vector3(172.0 + float(m_idx - 7) * 3.8, 2.48, -188.5), 0.2, "pushup", "march", "none", 1.5, "run")
		"civic_outreach":
			# Soldiers deploy across Town, Vegetable Garden & Fishing Lock helping families & fishermen!
			if grp == "marine":
				var m_idx := int(id.trim_prefix("mar_")) - 1
				var help_pts := [
					Vector3(-94.0, 2.42, -244.0), Vector3(-98.0, 2.42, -246.0),
					Vector3(-112.0, 2.48, -208.0), Vector3(-136.0, 2.48, -208.0),
					Vector3(-164.0, 2.48, -184.0), Vector3(-188.0, 2.48, -194.0),
					Vector3(-178.0, 2.65, -124.0), Vector3(-192.0, 2.65, -124.0),
					Vector3(-204.0, 2.65, -124.0), Vector3(-134.0, 2.48, -168.0),
				]
				var props := ["watering_can", "watering_can", "wrench", "clipboard", "wrench", "watering_can", "fish_tray", "fish_tray", "wrench", "clipboard"]
				var acts := ["water_garden", "water_garden", "repair_weld", "talk_pair", "repair_weld", "water_garden", "talk_pair", "repair_weld", "repair_weld", "talk_pair"]
				return _outdoor(help_pts[m_idx % help_pts.size()], 0.0, acts[m_idx % acts.size()], "wave", props[m_idx % props.size()], 3.2, "walk")
		"cultural_sports":
			# Daytime -> instant 3v3 Volleyball Match! Evening -> Cultural Night Guitar inside library_hall!
			if hr >= 6.0 and hr < 18.0:
				var vball_ids := ["mar_6", "mar_7", "mar_8", "radar_s2a", "av_2", "fish_1"]
				var v_pos := vball_ids.find(id)
				if v_pos >= 0:
					return _vball(0 if v_pos < 3 else 1, v_pos)
				if grp == "marine" or grp == "visitor":
					return _outdoor(Vector3(-24.0 + float(idx % 6) * 2.6, 2.52, -145.5), 0.0, "wave", "talk_pair", "none", 2.4, "run")
			else:
				if id == "lib_guitar":
					return _indoor("library_hall", "stage_guitar", "play_guitar", "play_guitar", "guitar", "guitar", Vector3(-206.4, 2.52, -218.0))
				elif id == "vis_2":
					return _indoor("library_hall", "stage_singer", "wave", "talk_pair", "none", "none", Vector3(-206.4, 2.52, -218.0))
				elif grp == "military" or grp == "visitor" or id == "mar_1" or id == "mar_2":
					return _indoor("library_hall", "audience_%d" % (1 + (idx % 4)), "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
	return {}


func _update_volleyball(delta: float) -> void:
	if _vball_mesh == null:
		return
	var show_ball := _vball_active and not InteriorManager.is_inside_interior and not _vball_players.is_empty()
	_vball_mesh.visible = show_ball
	if not show_ball:
		return

	_vball_t += delta / _vball_duration
	if _vball_t >= 1.0:
		_vball_t = 0.0
		_vball_from = _vball_to
		_vball_to_team = 1 - _vball_to_team
		var team_base := 0 if _vball_to_team == 0 else 3
		var pick_idx := team_base + (int(Time.get_ticks_msec() / 137) % 3)
		_vball_to = VBALL_SLOTS[pick_idx] + Vector3(0.0, 1.75, 0.0)
		_vball_duration = 1.25 + float(pick_idx % 3) * 0.16

		# Sync receiving/spiking player jump animation!
		for p in _vball_players:
			if p.volleyball_slot_idx == pick_idx:
				p.trigger_volleyball_jump(_vball_from)
				break

	var u := clampf(_vball_t, 0.0, 1.0)
	var arc_h := 2.45 * 4.0 * u * (1.0 - u) # Peaks ~6.6m — clears 5.0m net cleanly!
	var pos := _vball_from.lerp(_vball_to, u)
	pos.y += arc_h
	_vball_mesh.position = pos
	_vball_mesh.rotate_x(delta * 5.2)
	_vball_mesh.rotate_z(delta * 3.4)

	_vball_shout_cd -= delta
	if _vball_shout_cd <= 0.0:
		_vball_shout_cd = 8.5
		var speaker := _vball_players[int(Time.get_ticks_msec() / 1000) % _vball_players.size()]
		var shout := VBALL_SHOUTS[int(Time.get_ticks_msec() / 733) % VBALL_SHOUTS.size()]
		speaker.show_speech_bubble(shout, 3.8)


func _trigger_random_paired_conversation() -> void:
	if npcs.size() < 2 or _player_ref == null or not is_instance_valid(_player_ref):
		return
	var ppos := _player_ref.global_position
	var candidates: Array[IslandNPC] = []
	for npc in npcs:
		if not npc.is_talkable_in_current_context():
			continue
		if npc.goal_mode == "outdoor_loop" or npc.goal_mode == "volleyball":
			continue
		if npc.goal_activity == "sleep_lie" or npc.goal_activity == "pushup" or npc.goal_activity == "salute":
			continue
		if npc.global_position.distance_squared_to(ppos) <= 28.0 * 28.0:
			candidates.append(npc)

	if candidates.size() < 2:
		return

	for i in range(candidates.size()):
		var a := candidates[i]
		for j in range(i + 1, candidates.size()):
			var b := candidates[j]
			var d2 := a.global_position.distance_squared_to(b.global_position)
			if d2 >= 0.8 * 0.8 and d2 <= 5.2 * 5.2:
				var line := _pick_pair_line(a)
				a.start_pair_conversation(b.global_position, line, 5.2)
				b.start_pair_conversation(a.global_position, "", 5.2)
				return


func _pick_pair_line(npc: IslandNPC) -> String:
	if GameState.weather != "calm":
		return PAIR_LINES_WEATHER[int(Time.get_ticks_msec() / 500) % PAIR_LINES_WEATHER.size()]
	if not npc.dialogue_pool.is_empty():
		return npc.dialogue_pool[int(Time.get_ticks_msec() / 900) % npc.dialogue_pool.size()]
	return PAIR_LINES_CALM[int(Time.get_ticks_msec() / 700) % PAIR_LINES_CALM.size()]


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


# ==============================================================================
# 24H SCHEDULE RESOLVER FOR ALL 56 NAMED NPCS
# ==============================================================================
func _resolve_goal_for_npc(npc: IslandNPC, idx: int, phase: String, radar_shift: int, guard_shift: int) -> Dictionary:
	var id := npc.npc_id
	var grp := npc.faction_group

	# 1. RADAR OPS — STRICT 3-SHIFT 24/7 COVERAGE (Always 2 operators active inside radar_ops!)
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
			return _indoor("radar_ops", console_slot, "type_radar", "idle", "none", "clipboard", Vector3(-64.0, 2.52, -217.0))

		# Off-duty Radar Ops join island life!
		match phase:
			"dawn_jog":
				return _loop_jog(3.8)
			"flag_ceremony":
				return _plaza_ceremony(-8.0 + float(idx % 6) * 2.2, -133.5)
			"sports_sunset":
				if id == "radar_s2a":
					return _vball(1, 3)
				return _outdoor(Vector3(-25.0 + float(idx % 3) * 2.4, 2.52, -147.0), -0.3, "wave", "idle", "none")
			"cultural_night":
				if id == "radar_s2b":
					return _indoor("library_hall", "audience_1", "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
				return _indoor("town_cafe", "table_2", "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
			"night_watch", "noon_lunch":
				return _indoor("marine_barracks", "bunk_%d" % (1 + idx % 5), "sleep_lie", "sit_chair", "none", "none", Vector3(196.0, 2.52, -216.6))
			_:
				return _outdoor(Vector3(-56.0 + float(idx % 4) * 3.0, 2.52, -212.0), 0.2, "idle", "talk_pair", "clipboard", 3.0)

	# 2. BRIGADE 147 MARINES — 4-HOUR ROTATING GUARD SHIFTS (5 POSTS NEVER EMPTY 24/7!)
	if grp == "marine":
		var m_idx := int(id.trim_prefix("mar_")) - 1 # 0..9
		var my_pool := 0 if m_idx < 5 else 1
		var post_idx := m_idx % 5

		# Combat alert puts extra readiness on defense batteries
		if my_pool == guard_shift:
			var post := GUARD_POSTS[post_idx]
			return _outdoor(post["pos"], float(post["yaw"]), "idle", "salute", "rifle", 2.4, "march")

		# Off-guard Marines train, run, salute, repair vehicles, play volleyball & sleep!
		match phase:
			"dawn_jog":
				return _loop_jog(4.2)
			"flag_ceremony":
				return _plaza_ceremony(6.0 + float(post_idx) * 2.1, -134.0)
			"morning_work", "hq561_morning":
				if post_idx == 4:
					return _outdoor(Vector3(219.0, 2.48, -186.0), -1.5, "repair_weld", "idle", "wrench", 2.6)
				elif post_idx == 0 or post_idx == 1:
					return _outdoor(Vector3(180.0 + float(post_idx) * 4.5, 2.48, -183.0), 0.0, "climb_obstacle", "pushup", "none", 1.8)
				elif post_idx == 2:
					return _outdoor(Vector3(172.0, 2.48, -188.0), 0.4, "pushup", "march", "none", 2.0)
				else:
					return _indoor("marine_barracks", "duty_desk", "talk_pair", "idle", "clipboard", "clipboard", Vector3(196.0, 2.52, -216.6))
			"noon_lunch":
				return _indoor("marine_barracks", "bunk_%d" % (1 + post_idx), "eat_meal", "sit_chair", "none", "none", Vector3(196.0, 2.52, -216.6))
			"afternoon_drill":
				# 14:00 S-400 & Bastion-P Combat Drill!
				var drill_pts := [
					Vector3(-194.0, 2.48, -280.0),
					Vector3(189.0, 2.48, -280.0),
					Vector3(153.0, 2.48, -135.0),
					Vector3(184.0, 2.48, -186.0),
					Vector3(222.0, 2.48, -188.0),
				]
				var act := "repair_weld" if post_idx == 4 else "salute"
				var prop := "wrench" if post_idx == 4 else "rifle"
				return _outdoor(drill_pts[post_idx], 0.0, act, "idle", prop, 2.4, "run")
			"fleet_return":
				if post_idx == 4:
					return _outdoor(Vector3(221.0, 2.48, -186.0), -1.2, "repair_weld", "idle", "wrench", 2.2)
				return _outdoor(Vector3(176.0 + float(post_idx) * 3.8, 2.48, -186.0), 0.0, "pushup", "climb_obstacle", "none", 2.0)
			"sports_sunset":
				if post_idx < 3:
					return _vball(0, post_idx)
				return _loop_jog(3.9)
			"cultural_night":
				if post_idx == 0:
					return _indoor("library_hall", "audience_2", "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
				elif post_idx == 1:
					return _indoor("town_cafe", "table_3", "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
				return _outdoor(Vector3(14.0 + float(post_idx) * 4.5, 2.52, -130.0), 0.0, "idle", "talk_pair", "none", 3.5)
			_:
				return _indoor("marine_barracks", "bunk_%d" % (1 + post_idx), "sleep_lie", "sleep_lie", "none", "none", Vector3(196.0, 2.52, -216.6))

	# 3. COMMAND & STAFF (4 Officers — incl. Thiếu tá Tham mưu trưởng Nguyễn Quang Hùng!)
	if grp == "military":
		match id:
			"cmd_cos":
				match phase:
					"dawn_jog":
						return _outdoor(Vector3(106.0, 2.52, -126.0), -1.4, "idle", "salute", "clipboard", 2.5)
					"flag_ceremony":
						return _plaza_ceremony(3.2, -138.5)
					"morning_work", "hq561_morning", "fleet_return":
						return _indoor("commander_office", "chief_of_staff_stand", "idle", "talk_pair", "clipboard", "clipboard", Vector3(14.0, 2.52, -206.6))
					"noon_lunch":
						return _indoor("hq_command", "briefing_1", "eat_meal", "sit_chair", "none", "none", Vector3(0.0, 2.52, -204.5))
					"afternoon_drill":
						return _outdoor(Vector3(-191.0, 2.48, -278.0), -0.8, "talk_pair", "salute", "clipboard", 2.8)
					"sports_sunset":
						return _outdoor(Vector3(-6.0, 2.52, -153.0), PI * 0.5, "wave", "idle", "clipboard", 2.0)
					"cultural_night":
						return _indoor("commander_office", "chief_of_staff_stand", "idle", "talk_pair", "clipboard", "clipboard", Vector3(14.0, 2.52, -206.6))
					_:
						return _indoor("hq_command", "briefing_1", "idle", "type_radar", "clipboard", "none", Vector3(0.0, 2.52, -204.5))
			"cmd_pol":
				match phase:
					"dawn_jog": return _loop_jog(3.6)
					"flag_ceremony": return _plaza_ceremony(-3.2, -138.5)
					"morning_work", "hq561_morning":
						return _indoor("hq_command", "briefing_2", "talk_pair", "idle", "clipboard", "clipboard", Vector3(0.0, 2.52, -204.5))
					"noon_lunch":
						return _indoor("hq_command", "briefing_2", "eat_meal", "sit_chair", "none", "none", Vector3(0.0, 2.52, -204.5))
					"cultural_night":
						return _indoor("library_hall", "audience_1", "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
					"night_watch":
						return _indoor("marine_barracks", "bunk_1", "sleep_lie", "sleep_lie", "none", "none", Vector3(196.0, 2.52, -216.6))
					_:
						return _outdoor(Vector3(-10.0, 2.52, -172.0), 0.3, "talk_pair", "idle", "clipboard", 3.5)
			"cmd_ops":
				if phase == "flag_ceremony":
					return _plaza_ceremony(6.2, -138.5)
				elif phase == "hq561_morning":
					return _indoor("commander_office", "briefing_guest_1", "talk_pair", "idle", "clipboard", "clipboard", Vector3(14.0, 2.52, -206.6))
				return _indoor("hq_command", "briefing_3", "type_radar", "talk_pair", "clipboard", "clipboard", Vector3(0.0, 2.52, -204.5))
			_: # cmd_log
				match phase:
					"flag_ceremony": return _plaza_ceremony(-6.2, -138.5)
					"hq561_morning": return _outdoor(Vector3(-52.0, 2.85, -38.0), 0.0, "talk_pair", "idle", "clipboard", 3.2)
					"morning_work": return _indoor("commander_office", "briefing_guest_2", "talk_pair", "idle", "clipboard", "clipboard", Vector3(14.0, 2.52, -206.6))
					"fleet_return": return _outdoor(Vector3(-92.0, 2.48, -242.0), 0.5, "idle", "talk_pair", "clipboard", 3.0)
					"night_watch": return _indoor("hq_command", "briefing_4", "idle", "sit_chair", "clipboard", "none", Vector3(0.0, 2.52, -204.5))
					_: return _indoor("hq_command", "briefing_4", "talk_pair", "idle", "clipboard", "clipboard", Vector3(0.0, 2.52, -204.5))

	# 4. AVIATION, METEO & MAINLAND TERMINAL (6 Staff)
	if grp == "aviation":
		match id:
			"av_1":
				match phase:
					"dawn_jog": return _loop_jog(3.8)
					"flag_ceremony": return _plaza_ceremony(0.0, -132.0)
					"morning_work", "hq561_morning", "afternoon_drill", "fleet_return":
						return _outdoor(Vector3(119.0, 2.52, -258.0), -0.8, "idle", "talk_pair", "clipboard", 3.2)
					"sports_sunset": return _outdoor(Vector3(122.0, 2.52, -255.0), -1.0, "idle", "wave", "clipboard", 2.8)
					_: return _indoor("hq_command", "briefing_4", "sit_chair", "idle", "clipboard", "none", Vector3(0.0, 2.52, -204.5))
			"av_2":
				match phase:
					"dawn_jog": return _loop_jog(4.0)
					"flag_ceremony": return _plaza_ceremony(2.5, -132.0)
					"sports_sunset": return _vball(1, 4)
					"noon_lunch", "night_watch":
						return _indoor("marine_barracks", "bunk_3", "sleep_lie" if phase == "night_watch" else "eat_meal", "sit_chair", "none", "none", Vector3(196.0, 2.52, -216.6))
					_:
						return _outdoor(Vector3(106.0, 2.52, -264.0), -0.4, "repair_weld", "idle", "wrench", 2.8)
			"met_1":
				match phase:
					"flag_ceremony": return _plaza_ceremony(-11.0, -136.0)
					"cultural_night": return _indoor("library_hall", "reading_table", "read_book", "sit_chair", "book", "book", Vector3(-206.4, 2.52, -218.0))
					"night_watch": return _indoor("meteo_station", "meteo_barograph", "idle", "sit_chair", "clipboard", "none", Vector3(-174.0, 2.52, -250.4))
					_: return _indoor("meteo_station", "meteo_barograph", "type_radar", "idle", "clipboard", "clipboard", Vector3(-174.0, 2.52, -250.4))
			"met_2":
				match phase:
					"dawn_jog": return _outdoor(Vector3(-168.0, 2.48, -248.0), 0.2, "idle", "talk_pair", "clipboard", 3.0)
					"sports_sunset": return _outdoor(Vector3(-148.0, 2.48, -242.0), 0.8, "idle", "wave", "none", 3.5)
					"cultural_night": return _indoor("town_cafe", "table_1", "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
					"night_watch": return _indoor("guest_house", "sleep_1", "sleep_lie", "sleep_lie", "none", "none", Vector3(-31.8, 2.52, -172.0))
					_: return _indoor("meteo_station", "meteo_radio", "type_radar", "talk_pair", "clipboard", "none", Vector3(-174.0, 2.52, -250.4))
			"term_1":
				match phase:
					"hq561_morning": return _outdoor(Vector3(-58.0, 2.85, -35.0), PI, "wave", "talk_pair", "clipboard", 2.5)
					"night_watch": return _indoor("guest_house", "reception", "sit_chair", "idle", "clipboard", "none", Vector3(-31.8, 2.52, -172.0))
					_: return _indoor("mainland_terminal", "ticket_desk", "type_radar", "talk_pair", "clipboard", "clipboard", Vector3(-56.0, 2.85, -36.0))
			_: # term_2 postal courier
				match phase:
					"hq561_morning": return _outdoor(Vector3(-54.0, 2.85, -42.0), 0.2, "talk_pair", "idle", "clipboard", 3.0)
					"fleet_return": return _outdoor(Vector3(108.0, 2.48, -126.0), -1.5, "idle", "wave", "clipboard", 3.0)
					"night_watch": return _indoor("guest_house", "sleep_2", "sleep_lie", "sleep_lie", "none", "none", Vector3(-31.8, 2.52, -172.0))
					_: return _indoor("mainland_terminal", "postal_sort", "repair_weld", "idle", "clipboard", "book", Vector3(-56.0, 2.85, -36.0))

	# 5. HQ-561 MAINLAND VISITORS (4 Guests)
	if grp == "visitor":
		var v_idx := int(id.trim_prefix("vis_")) - 1 # 0..3
		match phase:
			"dawn_jog", "flag_ceremony":
				if v_idx < 2:
					return _plaza_ceremony(-12.0 + float(v_idx) * 2.6, -129.0)
				return _indoor("guest_house", "sit_tea", "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-31.8, 2.52, -172.0))
			"morning_work":
				var w_slots := ["wait_1", "wait_2", "wait_3", "sit_tea"]
				if v_idx < 3:
					return _indoor("mainland_terminal", w_slots[v_idx], "sit_chair", "talk_pair", "book", "none", Vector3(-56.0, 2.85, -36.0))
				return _indoor("guest_house", "sit_tea", "drink_tea", "read_book", "tea_cup", "book", Vector3(-31.8, 2.52, -172.0))
			"hq561_morning":
				# 08:30 HQ-561 arrives -> visitors tour Sovereignty Monument, Pagoda & Town!
				var tour_pts := [
					Vector3(-56.0, 2.85, -40.0),
					Vector3(-5.0, 2.52, -134.0),
					Vector3(111.0, 2.48, -190.0),
					Vector3(-24.0, 2.52, -172.0),
				]
				return _outdoor(tour_pts[v_idx], 0.0, "talk_pair", "wave", "clipboard" if v_idx == 0 else "none", 3.5)
			"noon_lunch":
				return _indoor("guest_house", "sit_tea" if v_idx < 2 else "reception", "eat_meal", "talk_pair", "none", "tea_cup", Vector3(-31.8, 2.52, -172.0))
			"afternoon_drill", "fleet_return":
				var pm_pts := [
					Vector3(4.0, 2.52, -132.0),
					Vector3(-124.0, 2.48, -168.0),
					Vector3(114.0, 2.48, -186.0),
					Vector3(-164.0, 2.65, -124.0),
				]
				return _outdoor(pm_pts[v_idx], 0.4, "idle", "talk_pair", "book" if v_idx == 2 else "none", 3.5)
			"sports_sunset":
				return _outdoor(Vector3(-26.0 + float(v_idx) * 2.2, 2.52, -146.5), -0.4, "wave", "talk_pair", "none", 2.5)
			"cultural_night":
				# Nghệ sĩ ưu tú Phạm Ngọc Anh sings on Cultural Hall stage!
				if v_idx == 1:
					return _indoor("library_hall", "stage_singer", "wave", "talk_pair", "none", "none", Vector3(-206.4, 2.52, -218.0))
				elif v_idx == 0:
					return _indoor("library_hall", "audience_3", "sit_chair", "wave", "clipboard", "none", Vector3(-206.4, 2.52, -218.0))
				elif v_idx == 2:
					return _indoor("library_hall", "audience_4", "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
				return _outdoor(Vector3(106.0, 2.48, -124.0), -1.2, "idle", "wave", "none", 3.2) # Admiring night Bang Vuong!
			_:
				var sleep_slots := ["sleep_1", "sleep_2", "sit_tea", "reception"]
				return _indoor("guest_house", sleep_slots[v_idx], "sleep_lie" if v_idx < 2 else "sit_chair", "sleep_lie", "none", "none", Vector3(-31.8, 2.52, -172.0))

	# 6. 8 FISHING LOCK FISHERMEN (Ngư dân Âu Tàu)
	if grp == "fisherman":
		var f_idx := int(id.trim_prefix("fish_")) - 1 # 0..7
		match phase:
			"dawn_jog":
				# 05:15 Loading ice & preparing fishing boats at Fishing Lock Quay!
				return _outdoor(Vector3(-214.0 + float(f_idx) * 7.2, 2.65, -124.5), PI, "repair_weld" if f_idx % 2 == 0 else "talk_pair", "idle", "fish_tray", 3.2)
			"flag_ceremony", "morning_work", "hq561_morning", "noon_lunch", "afternoon_drill":
				# 5 go offshore fishing; 3 stay lively at Seafood House / Clinic / Cafe / Quay!
				if f_idx < 5:
					return {"mode": "offshore", "pos": Vector3(-210.0, 2.65, -124.0), "activity": "idle", "prop": "none"}
				elif f_idx == 5:
					return _indoor("seafood_house", "crate_sort", "repair_weld", "talk_pair", "fish_tray", "fish_tray", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 6:
					if phase == "morning_work" or phase == "hq561_morning":
						return _indoor("medical_clinic", "bed_1", "sit_chair", "talk_pair", "none", "none", Vector3(-134.8, 2.52, -168.0))
					return _indoor("town_cafe", "table_1", "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
				else:
					return _outdoor(Vector3(-184.0, 2.65, -125.0), PI, "repair_weld", "idle", "wrench", 3.2)
			"fleet_return":
				# 15:00 ALL 8 Fishermen return! Unloading fresh fish at Quay & Seafood House!
				if f_idx == 0:
					return _indoor("seafood_house", "weigh_station", "talk_pair", "repair_weld", "fish_tray", "clipboard", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 1:
					return _indoor("seafood_house", "crate_sort", "repair_weld", "idle", "fish_tray", "fish_tray", Vector3(-174.0, 2.65, -120.2))
				elif f_idx == 2:
					return _indoor("seafood_house", "fisherman_chat", "talk_pair", "drink_tea", "tea_cup", "tea_cup", Vector3(-174.0, 2.65, -120.2))
				return _outdoor(Vector3(-208.0 + float(f_idx - 3) * 9.0, 2.65, -124.5), 0.0, "talk_pair", "repair_weld", "fish_tray", 3.5)
			"sports_sunset":
				if f_idx == 0:
					return _vball(1, 5)
				elif f_idx < 4:
					return _indoor("town_cafe", "table_%d" % (1 + (f_idx % 3)), "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
				return _outdoor(Vector3(-196.0 + float(f_idx - 4) * 6.5, 2.65, -132.0), 0.0, "talk_pair", "idle", "none", 3.5)
			"cultural_night":
				if f_idx < 2:
					return _indoor("town_cafe", "table_%d" % (1 + f_idx), "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
				elif f_idx == 2:
					return _indoor("library_hall", "audience_2", "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
				return _outdoor(Vector3(-188.0 + float(f_idx) * 3.8, 2.65, -130.0), 0.0, "idle", "talk_pair", "none", 3.0)
			_:
				if f_idx < 2:
					return _indoor("seafood_house", "fisherman_chat", "sit_chair", "sleep_lie", "none", "none", Vector3(-174.0, 2.65, -120.2))
				return {"mode": "offshore", "pos": Vector3(-190.0, 2.65, -124.0), "activity": "sleep_lie", "prop": "none"}

	# 7. PUBLIC SERVICES: MEDICAL CLINIC, SCHOOL, LIBRARY/GUITARIST, CAFE
	if grp == "medical":
		if id == "med_doc":
			match phase:
				"flag_ceremony": return _plaza_ceremony(-10.0, -136.0)
				"cultural_night": return _indoor("town_cafe", "table_2", "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
				"night_watch": return _indoor("medical_clinic", "doctor_desk", "read_book", "sit_chair", "book", "stethoscope", Vector3(-134.8, 2.52, -168.0))
				_: return _indoor("medical_clinic", "doctor_desk", "examine_med", "talk_pair", "stethoscope", "clipboard", Vector3(-134.8, 2.52, -168.0))
		else: # med_nurse
			match phase:
				"dawn_jog": return _outdoor(Vector3(-126.0, 2.48, -168.0), 0.5, "water_garden", "idle", "watering_can", 2.8)
				"cultural_night": return _indoor("library_hall", "audience_3", "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
				"night_watch": return _indoor("medical_clinic", "bed_2", "sleep_lie", "sit_chair", "none", "none", Vector3(-134.8, 2.52, -168.0))
				_: return _indoor("medical_clinic", "pharmacy", "examine_med", "idle", "clipboard", "none", Vector3(-134.8, 2.52, -168.0))

	if grp == "school":
		if id == "sch_teacher":
			match phase:
				"dawn_jog": return _outdoor(Vector3(-142.0, 2.48, -226.0), 0.0, "idle", "read_book", "book", 2.5)
				"flag_ceremony": return _plaza_ceremony(-16.0, -136.0)
				"morning_work", "hq561_morning":
					return _indoor("school", "teacher", "talk_pair", "read_book", "book", "clipboard", Vector3(-142.0, 2.52, -230.0))
				"noon_lunch": return _indoor("civilian_house_2", "eat_dinner", "eat_meal", "talk_pair", "none", "none", Vector3(-124.0, 2.48, -210.4))
				"afternoon_drill", "fleet_return":
					return _indoor("school", "teacher", "read_book", "idle", "book", "book", Vector3(-142.0, 2.52, -230.0))
				"sports_sunset": return _outdoor(Vector3(-140.0, 2.48, -220.0), 0.0, "talk_pair", "wave", "book", 3.0)
				"cultural_night": return _indoor("library_hall", "reading_table", "read_book", "talk_pair", "book", "book", Vector3(-206.4, 2.52, -218.0))
				_: return _indoor("civilian_house_2", "sleep", "sleep_lie", "sleep_lie", "none", "none", Vector3(-124.0, 2.48, -210.4))
		else:
			# 6 Primary School Students (`stu_1..6` -> `civilian_house_1..6` & `school` `desk_1..6`)
			var s_num := int(id.trim_prefix("stu_")) # 1..6
			var house_id := "civilian_house_%d" % s_num
			var house_door := _get_door_return_pos(house_id)
			match phase:
				"dawn_jog":
					return _indoor(house_id, "eat_dinner", "eat_meal", "sit_chair", "none", "none", house_door)
				"flag_ceremony":
					return _plaza_ceremony(-18.5 + float(s_num - 1) * 1.4, -131.0)
				"morning_work", "hq561_morning":
					return _indoor("school", "desk_%d" % s_num, "read_book", "sit_chair", "book", "book", Vector3(-142.0, 2.52, -230.0))
				"noon_lunch":
					return _indoor(house_id, "eat_dinner", "eat_meal", "sit_chair", "none", "none", house_door)
				"afternoon_drill", "fleet_return":
					return _outdoor(Vector3(-152.0 + float(s_num) * 4.2, 2.48, -206.0), 0.0, "wave", "talk_pair", "volleyball" if s_num == 1 else "book", 4.5, "run")
				"sports_sunset":
					return _outdoor(Vector3(-24.0 + float(s_num) * 2.2, 2.52, -160.0), 0.0, "wave", "talk_pair", "none", 3.0, "run")
				"cultural_night":
					return _indoor(house_id, "study", "read_book", "sit_chair", "book", "book", house_door)
				_:
					return _indoor(house_id, "sleep", "sleep_lie", "sleep_lie", "none", "none", house_door)

	if grp == "cultural":
		if id == "lib_guitar":
			match phase:
				"flag_ceremony": return _plaza_ceremony(-14.0, -134.0)
				"sports_sunset": return _outdoor(Vector3(-21.0, 2.52, -145.0), 0.2, "play_guitar", "wave", "guitar", 1.8)
				"cultural_night":
					# Đêm Văn Nghệ — plays Guitar on Stage inside library_hall!
					return _indoor("library_hall", "stage_guitar", "play_guitar", "play_guitar", "guitar", "guitar", Vector3(-206.4, 2.52, -218.0))
				"night_watch":
					return _indoor("marine_barracks", "bunk_4", "sleep_lie", "sleep_lie", "none", "none", Vector3(196.0, 2.52, -216.6))
				_:
					return _indoor("library_hall", "reading_table", "read_book", "play_guitar", "book", "guitar", Vector3(-206.4, 2.52, -218.0))
		else: # cafe_owner
			match phase:
				"dawn_jog": return _outdoor(Vector3(-204.0, 2.48, -172.0), 1.5, "water_garden", "idle", "watering_can", 2.5)
				"night_watch": return _indoor("civilian_house_4", "sleep", "sleep_lie", "sleep_lie", "none", "none", _get_door_return_pos("civilian_house_4"))
				_: return _indoor("town_cafe", "barista", "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))

	# 8. 6 TOWN FAMILIES + PAGODA CARETAKER
	if id == "pagoda_monk":
		match phase:
			"noon_lunch", "night_watch":
				return _outdoor(Vector3(114.0, 2.45, -196.0), 0.0, "sit_chair", "idle", "book", 1.5)
			_:
				return _outdoor(Vector3(113.0, 2.45, -184.0), PI, "idle", "wave", "none", 4.0)

	# Civilian Town Residents `civ_1..6` -> `civilian_house_1..6`
	var c_num := clampi(int(id.trim_prefix("civ_")), 1, 6)
	var my_house := "civilian_house_%d" % c_num
	var my_door := _get_door_return_pos(my_house)

	match phase:
		"dawn_jog":
			if c_num == 1 or c_num == 4:
				return _outdoor(Vector3(-94.0 + float(c_num) * 1.4, 2.42, -245.0), 0.0, "water_garden", "idle", "watering_can", 3.5)
			elif c_num == 3:
				return _loop_jog(3.2)
			return _indoor(my_house, "cook", "repair_weld", "idle", "none", "tea_cup", my_door)
		"flag_ceremony":
			return _plaza_ceremony(-8.0 + float(c_num) * 2.4, -126.5)
		"morning_work", "hq561_morning":
			if c_num == 1 or c_num == 4:
				return _outdoor(Vector3(-96.0 + float(c_num) * 1.8, 2.42, -244.0), 0.2, "water_garden", "talk_pair", "watering_can", 3.5)
			elif c_num == 2:
				return _indoor(my_house, "cook", "repair_weld", "talk_pair", "none", "tea_cup", my_door)
			elif c_num == 5:
				return _outdoor(Vector3(-156.0, 2.48, -182.0), -0.4, "repair_weld", "idle", "wrench", 4.0)
			else:
				return _outdoor(Vector3(-186.0 + float(c_num) * 2.5, 2.48, -192.0), 0.0, "talk_pair", "idle", "none", 3.5)
		"noon_lunch":
			return _indoor(my_house, "eat_dinner", "eat_meal", "talk_pair", "none", "tea_cup", my_door)
		"afternoon_drill", "fleet_return":
			if c_num == 2 or c_num == 6:
				return _indoor("town_cafe", "table_%d" % (1 + (c_num % 3)), "drink_tea", "talk_pair", "tea_cup", "tea_cup", Vector3(-208.2, 2.52, -172.0))
			return _outdoor(Vector3(-130.0 - float(c_num) * 7.5, 2.48, -196.0), 0.4, "talk_pair", "idle", "watering_can" if c_num == 4 else "none", 3.8)
		"sports_sunset":
			if c_num == 1:
				return _outdoor(Vector3(-12.0, 2.52, -145.0), 0.0, "wave", "talk_pair", "none", 2.5)
			elif c_num == 5:
				return _loop_jog(3.5)
			return _outdoor(Vector3(-90.0 - float(c_num) * 8.0, 2.48, -174.0), 0.0, "talk_pair", "wave", "none", 4.0)
		"cultural_night":
			if c_num == 1 or c_num == 2 or c_num == 6:
				return _indoor(my_house, "watch_tv", "sit_chair", "talk_pair", "tea_cup", "none", my_door)
			elif c_num == 3:
				return _indoor("library_hall", "audience_4", "sit_chair", "wave", "none", "none", Vector3(-206.4, 2.52, -218.0))
			# Evening walk admiring night-blooming Hoa Bang Vuong!
			return _outdoor(Vector3(-34.0 + float(c_num) * 8.0, 2.52, -134.0), 0.0, "idle", "talk_pair", "none", 4.0)
		_:
			return _indoor(my_house, "sleep", "sleep_lie", "sleep_lie", "none", "none", my_door)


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


func _indoor(
	building_id: String,
	slot_name: String,
	act: String,
	alt_act: String,
	prop: String,
	alt_prop: String,
	door_pos: Vector3
) -> Dictionary:
	return {
		"mode": "indoor",
		"building_id": building_id,
		"slot_name": slot_name,
		"activity": act,
		"alt_activity": alt_act,
		"prop": prop,
		"alt_prop": alt_prop,
		"pos": door_pos,
		"yaw": 0.0,
		"move_anim": "walk",
		"speed": 2.4,
	}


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


func _plaza_ceremony(px: float, pz: float) -> Dictionary:
	# Keep clear of Sovereignty Monument stepped plinth (x in [-4.5, 4.5], z in [-142.5, -133.5])!
	var safe_z := pz
	if absf(px) < 5.0 and safe_z < -131.5:
		safe_z = -129.5
	elif safe_z < -132.5:
		safe_z = -131.0
	# Face North toward National Flagpole at (0, -155)!
	var dir := Vector3(0.0, 2.52, -155.0) - Vector3(px, 2.52, safe_z)
	var yaw := atan2(-dir.x, -dir.z)
	return _outdoor(Vector3(px, 2.52, safe_z), yaw, "salute", "salute", "none", 0.0, "march")


func _vball(team: int, slot_idx: int) -> Dictionary:
	var yaw := -PI * 0.5 if team == 0 else PI * 0.5
	return {
		"mode": "volleyball",
		"pos": VBALL_SLOTS[slot_idx],
		"yaw": yaw,
		"activity": "volleyball_play",
		"alt_activity": "volleyball_play",
		"prop": "none",
		"alt_prop": "none",
		"move_anim": "run",
		"speed": 3.8,
		"patrol_radius": 0.0,
		"volleyball_team": team,
		"volleyball_slot": slot_idx,
	}


func _get_door_return_pos(building_id: String) -> Vector3:
	var door := InteriorManager.get_door_by_id(building_id)
	if not door.is_empty():
		return door["return_pos"]
	return Vector3(-124.0, 2.52, -200.0)


# ==============================================================================
# 56 NAMED NPC ROSTER GENERATOR
# ==============================================================================
func _spawn_all_56_npcs() -> void:
	var pal_officer_white := _make_palette("npc_off_w", Color(0.95, 0.96, 0.98), Color(0.08, 0.15, 0.28), Color(0.92, 0.76, 0.22), "peaked_cap", Color(0.96, 0.97, 0.99), true)
	var pal_officer_khaki := _make_palette("npc_off_k", Color(0.72, 0.64, 0.45), Color(0.55, 0.48, 0.33), Color(0.84, 0.68, 0.24), "field_cap", Color(0.64, 0.56, 0.38), true)
	var pal_sailor := _make_palette("npc_sailor", Color.WHITE, Color(0.10, 0.18, 0.32), Color(0.16, 0.38, 0.66), "field_cap", Color(0.95, 0.96, 0.98), false, true, false, "sailor_stripe")
	var pal_marine := _make_palette("npc_marine", Color(0.24, 0.35, 0.20), Color(0.20, 0.30, 0.17), Color(0.42, 0.46, 0.24), "helmet", Color(0.22, 0.32, 0.18), true, false, false, "camo")
	var pal_aviation := _make_palette("npc_av", Color(0.18, 0.32, 0.48), Color(0.14, 0.22, 0.34), Color(0.92, 0.78, 0.22), "field_cap", Color(0.18, 0.30, 0.46), true)
	var pal_doctor := _make_palette("npc_doc", Color(0.96, 0.98, 0.99), Color(0.16, 0.32, 0.44), Color(0.86, 0.18, 0.18), "none", Color.WHITE, false)
	var pal_nurse := _make_palette("npc_nurse", Color(0.86, 0.96, 0.95), Color(0.22, 0.46, 0.52), Color(0.86, 0.22, 0.24), "none", Color.WHITE, false, true)
	var pal_fisherman := _make_palette("npc_fish", Color(0.24, 0.48, 0.66), Color(0.24, 0.28, 0.34), Color(0.82, 0.68, 0.32), "fisherman_hat", Color(0.76, 0.66, 0.44), false, true, true)
	var pal_fisherman2 := _make_palette("npc_fish2", Color(0.68, 0.34, 0.24), Color(0.22, 0.26, 0.30), Color(0.74, 0.64, 0.42), "fisherman_hat", Color(0.78, 0.68, 0.46), false, true, true)
	var pal_teacher := _make_palette("npc_teach", Color(0.88, 0.92, 0.98), Color(0.18, 0.24, 0.36), Color(0.82, 0.32, 0.24), "none", Color.WHITE, false, true)
	var pal_student := _make_palette("npc_stu", Color(0.96, 0.97, 0.99), Color(0.14, 0.24, 0.48), Color(0.88, 0.14, 0.14), "none", Color.WHITE, false, true, true)
	var pal_monk := _make_palette("npc_monk", Color(0.66, 0.46, 0.24), Color(0.56, 0.38, 0.18), Color(0.84, 0.66, 0.22), "none", Color.WHITE, false)
	var pal_civ_a := _make_palette("npc_civa", Color(0.28, 0.56, 0.44), Color(0.30, 0.34, 0.40), Color(0.86, 0.72, 0.32), "none", Color.WHITE, false, true)
	var pal_civ_b := _make_palette("npc_civb", Color(0.84, 0.48, 0.36), Color(0.22, 0.28, 0.38), Color(0.92, 0.80, 0.40), "none", Color.WHITE, false, true)
	var pal_civ_c := _make_palette("npc_civc", Color(0.32, 0.48, 0.74), Color(0.46, 0.42, 0.34), Color(0.80, 0.64, 0.28), "none", Color.WHITE, false, true, true)
	var pal_visitor := _make_palette("npc_vis", Color(0.90, 0.78, 0.32), Color(0.18, 0.24, 0.32), Color(0.86, 0.18, 0.18), "none", Color.WHITE, false, true)
	var pal_artist := _make_palette("npc_art", Color(0.82, 0.20, 0.24), Color(0.16, 0.18, 0.24), Color(0.96, 0.82, 0.26), "none", Color.WHITE, false, true)

	var roster: Array[Dictionary] = [
		# --- 1. Command & Staff (4) ---
		{"id": "cmd_cos", "name": "Thiếu tá Nguyễn Quang Hùng", "role": "Tham mưu trưởng Đảo", "group": "military", "military": true, "home": "hq_command", "work": "commander_office", "slot": "chief_of_staff_stand", "appearance": pal_officer_white, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Toàn đảo duy trì trực SSCĐ cấp 1, biên đội tàu neo đậu an toàn!", "Mời Đảo Trưởng kiểm tra bản đồ tác chiến và điện mật Vùng 4 trên bàn làm việc!"])},
		{"id": "cmd_pol", "name": "Trung tá Trần Văn Bình", "role": "Chính trị viên Đảo", "group": "military", "military": true, "home": "marine_barracks", "work": "hq_command", "slot": "briefing_2", "appearance": pal_officer_white, "dialogues": PackedStringArray(["Tinh thần quân và dân trên đảo rất phấn khởi, Đảo Trưởng ạ!", "Tối nay 18h30 có Đêm Văn Nghệ giao lưu đất liền tại Nhà Văn Hóa!"])},
		{"id": "cmd_ops", "name": "Đại úy Lê Minh Tuấn", "role": "Trực ban Tác chiến", "group": "military", "military": true, "home": "hq_command", "work": "hq_command", "slot": "briefing_3", "appearance": pal_officer_khaki, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng, sóng liên lạc với Nhà Giàn DK1/15 và tàu SSN-189 rất rõ nét!", "Mọi mục tiêu mặt nước và không phận đều trong tầm kiểm soát!"])},
		{"id": "cmd_log", "name": "Đại úy Phạm Quốc Khánh", "role": "Chủ nhiệm Hậu cần", "group": "military", "military": true, "home": "hq_command", "work": "hq_command", "slot": "briefing_4", "appearance": pal_officer_khaki, "dialogues": PackedStringArray(["Rau xanh vườn đảo và nguồn nước ngọt dự trữ đạt 100% chỉ tiêu tháng này!", "Chuyến tàu HQ-561 cập cảng sáng nay bổ sung đầy đủ quân nhu rồi ạ!"])},

		# --- 2. Radar Ops 3 Shifts × 2 (6) ---
		{"id": "radar_s1a", "name": "Thượng úy Đỗ Hoàng Nam", "role": "Trực Radar Ca 1 (00–08h)", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_1", "appearance": pal_officer_khaki, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Ca trực đêm Radar quét 360° sạch mục tiêu lạ!", "Vòng quét PPI hiển thị rõ đường bay CASA-212 và tàu cá ngư dân ta!"])},
		{"id": "radar_s1b", "name": "Trung sĩ Vũ Đình Hải", "role": "Trắc thủ Radar Ca 1", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_2", "appearance": pal_sailor, "dialogues": PackedStringArray(["Thưa Đảo Trưởng, thiết bị máy hỏi – đáp hoạt động ổn định 100%!"])},
		{"id": "radar_s2a", "name": "Trung úy Bùi Văn Long", "role": "Trực Radar Ca 2 (08–16h)", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_1", "appearance": pal_officer_khaki, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng, tàu HQ-561 đang bám đúng luồng dẫn thủy vào Cảng Đất Liền!"])},
		{"id": "radar_s2b", "name": "Hạ sĩ Ngô Quốc Bảo", "role": "Trắc thủ Radar Ca 2", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_2", "appearance": pal_sailor, "dialogues": PackedStringArray(["Báo cáo Thủ trưởng! Hết ca 16h em xin phép ra sân bóng chuyền cùng anh em ạ!"])},
		{"id": "radar_s3a", "name": "Thượng úy Nguyễn Tiến Dũng", "role": "Trực Radar Ca 3 (16–24h)", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_1", "appearance": pal_officer_khaki, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Ca tối trực 100% quân số, theo dõi sát mọi hải trình ban đêm!"])},
		{"id": "radar_s3b", "name": "Trung sĩ Hoàng Mạnh Cường", "role": "Trắc thủ Radar Ca 3", "group": "radar", "military": true, "home": "marine_barracks", "work": "radar_ops", "slot": "radar_console_3", "appearance": pal_sailor, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng, màn hình Sonar & Radar tầm xa đồng bộ hoàn hảo!"])},

		# --- 3. Brigade 147 Naval Infantry Marines (10) ---
		{"id": "mar_1", "name": "Đại úy Trần Quốc Việt", "role": "Đại đội trưởng HQĐB 147", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Lữ đoàn 147 sẵn sàng cơ động chiến đấu trong 3 phút!", "14h chiều nay đơn vị phối hợp diễn tập nâng bệ S-400 và Bastion-P!"])},
		{"id": "mar_2", "name": "Thượng úy Lê Xuân Thành", "role": "Trung đội trưởng HQĐB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng, anh em vượt tường 2m và rào kẽm gai đạt thành tích giỏi!"])},
		{"id": "mar_3", "name": "Trung sĩ Nguyễn Văn Kiên", "role": "Chiến sĩ HQĐB 147", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Ca gác đảm bảo tuyệt đối an toàn mục tiêu!"])},
		{"id": "mar_4", "name": "Hạ sĩ Phạm Đức Mạnh", "role": "Xạ thủ S-400 / HQĐB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Thủ trưởng! Chốt trực luôn giữ vững tay súng bảo vệ bầu trời đảo!"])},
		{"id": "mar_5", "name": "Binh nhất Đặng Minh Hiếu", "role": "Kỹ thuật xe tăng PT-76", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng, động cơ PT-76 và BTR-60PB vừa được bảo dưỡng chống hơi muối biển!"])},
		{"id": "mar_6", "name": "Trung úy Hoàng Văn Lâm", "role": "Sĩ quan Bảo vệ Cột Mốc", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Đứng gác bên Cột Mốc Chủ Quyền Trường Sa là niềm tự hào lớn nhất đời lính ạ!"])},
		{"id": "mar_7", "name": "Thượng sĩ Vũ Quang Huy", "role": "Tiểu đội trưởng HQĐB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Sáng chạy 1.05km, chiều bóng chuyền 3v3 — lính Trường Sa dẻo dai lắm Đảo Trưởng ơi!"])},
		{"id": "mar_8", "name": "Trung sĩ Bùi Thanh Tùng", "role": "Chiến sĩ Bastion-P", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Bệ phóng tên lửa bờ Bastion-P sẵn sàng nhận lệnh!"])},
		{"id": "mar_9", "name": "Hạ sĩ Phan Trọng Nghĩa", "role": "Chiến sĩ HQĐB 147", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Nghiêm! Báo cáo Đảo Trưởng, ca trực thay phiên 4 tiếng chặt chẽ không rời vị trí!"])},
		{"id": "mar_10", "name": "Binh nhất Tạ Công Danh", "role": "Thợ máy BTR-60PB", "group": "marine", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_marine, "dialogues": PackedStringArray(["Đảo Trưởng cứ yên tâm, đội xe Kamaz và BTR-60PB lúc nào cũng nổ máy êm ru!"])},

		# --- 4. Aviation, Meteo & Mainland Terminal (6) ---
		{"id": "av_1", "name": "Thiếu tá Nguyễn Hồng Phong", "role": "Chỉ huy Không lưu", "group": "aviation", "military": true, "home": "hq_command", "work": "hq_command", "appearance": pal_aviation, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng, đường băng 09/27 thông thoáng, trực thăng EC-225 sẵn sàng cất cánh đi DK1/15!"])},
		{"id": "av_2", "name": "Thượng úy Lý Văn Quân", "role": "Kỹ thuật Hàng không CASA-212", "group": "aviation", "military": true, "home": "marine_barracks", "work": "marine_barracks", "appearance": pal_aviation, "dialogues": PackedStringArray(["Báo cáo Thủ trưởng, xe bồn vừa tiếp đầy dầu cho máy bay tuần thám CASA-212!"])},
		{"id": "met_1", "name": "Kỹ sư Trịnh Văn Hậu", "role": "Trưởng Trạm Khí Tượng", "group": "aviation", "military": false, "home": "meteo_station", "work": "meteo_station", "slot": "meteo_barograph", "appearance": pal_civ_a, "dialogues": PackedStringArray(["Chào Đảo Trưởng! Khí áp kế báo thời tiết Trường Sa 24h tới rất thuận lợi cho tàu thuyền!", "Dữ liệu gió và sóng biển được phát điện về đất liền mỗi 3 tiếng ạ!"])},
		{"id": "met_2", "name": "Chị Đinh Thị Mai", "role": "Quan trắc viên Khí tượng", "group": "aviation", "military": false, "home": "guest_house", "work": "meteo_station", "slot": "meteo_radio", "appearance": pal_civ_b, "dialogues": PackedStringArray(["Em chào Đảo Trưởng! Em vừa đo tốc độ gió ngoài cầu cảng xong ạ!"])},
		{"id": "term_1", "name": "Chị Nguyễn Thị Thu Hà", "role": "Nhân viên Cảng Khách", "group": "aviation", "military": false, "home": "guest_house", "work": "mainland_terminal", "slot": "ticket_desk", "appearance": pal_civ_c, "dialogues": PackedStringArray(["Chào Đảo Trưởng! Bảng LED Nhà Ga đã cập nhật lịch tàu HQ-561 cập bến 08:30 và 15:00 rồi ạ!"])},
		{"id": "term_2", "name": "Anh Cao Minh Đức", "role": "Bưu tá Bưu cục Trường Sa", "group": "aviation", "military": false, "home": "guest_house", "work": "mainland_terminal", "slot": "postal_sort", "appearance": pal_civ_a, "dialogues": PackedStringArray(["Đảo Trưởng ơi, tàu đất liền vừa mang hơn 200 lá thư tay và bưu kiện cho cán bộ chiến sĩ!"])},

		# --- 5. HQ-561 Mainland Visitors (4) ---
		{"id": "vis_1", "name": "Nhà báo Trần Thanh Tùng", "role": "Đoàn Công tác Đất liền", "group": "visitor", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_visitor, "dialogues": PackedStringArray(["Chào Đảo Trưởng! Đặt chân lên Trường Sa Lớn xanh mát thế này thật sự xúc động quá!", "Tôi vừa chụp được bộ ảnh bình minh Cột Mốc Chủ Quyền tuyệt đẹp!"])},
		{"id": "vis_2", "name": "NSƯT Phạm Ngọc Anh", "role": "Đoàn Văn công Đất liền", "group": "visitor", "military": false, "home": "guest_house", "work": "library_hall", "appearance": pal_artist, "dialogues": PackedStringArray(["Tối nay 18h30 mời Đảo Trưởng ghé Nhà Văn Hóa nghe bọn em hát Nơi Đảo Xa nhé!"])},
		{"id": "vis_3", "name": "Kỹ sư Lê Hoàng Việt", "role": "Đoàn Công tác Hà Nội", "group": "visitor", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_civ_c, "dialogues": PackedStringArray(["Hệ thống điện mặt trời và lọc nước ngọt trên đảo hiện đại ngoài sức tưởng tượng, thưa Đảo Trưởng!"])},
		{"id": "vis_4", "name": "Chị Võ Thị Kim Ngân", "role": "Đoàn Đại biểu TP.HCM", "group": "visitor", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_civ_b, "dialogues": PackedStringArray(["Các em nhỏ ở Trường Tiểu học Trường Sa lễ phép và học giỏi lắm anh Đảo Trưởng ạ!"])},

		# --- 6. 8 Fishing Lock Fishermen (Ngư dân Âu Tàu) ---
		{"id": "fish_1", "name": "Thuyền trưởng Huỳnh Văn Ba", "role": "Ngư dân Bình Định", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman, "dialogues": PackedStringArray(["Cảm ơn Đảo Trưởng và bộ đội nhiều lắm! Có Âu Tàu Trường Sa bà con yên tâm vươn khơi!", "Chiều nay 15h tàu cá tụi tôi cập bến đầy khoang cá ngừ đại dương luôn!"])},
		{"id": "fish_2", "name": "Anh Nguyễn Văn Tèo", "role": "Ngư dân Quảng Ngãi", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman2, "dialogues": PackedStringArray(["Đảo Trưởng ơi, nước ngọt và đá cây ở Âu Tàu cấp miễn phí quý hơn vàng giữa biển khơi!"])},
		{"id": "fish_3", "name": "Chú Võ Minh Tâm", "role": "Ngư dân Phú Yên", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman, "dialogues": PackedStringArray(["Tàu tôi vừa vào Trạm Thu Mua cân xong mẻ mực lá tươi rói, mời Đảo Trưởng thưởng thức!"])},
		{"id": "fish_4", "name": "Anh Lê Thanh Hải", "role": "Ngư dân Khánh Hòa", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman2, "dialogues": PackedStringArray(["Chào Đảo Trưởng! Gió lặng thế này mai 5h sáng tụi em lại ra khơi bám ngư trường!"])},
		{"id": "fish_5", "name": "Anh Trần Văn Khá", "role": "Ngư dân Bình Thuận", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman, "dialogues": PackedStringArray(["Nghe đài khí tượng đảo báo biển êm nên anh em thuyền viên phấn khởi lắm!"])},
		{"id": "fish_6", "name": "Chú Phan Văn Sáu", "role": "Ngư dân Quảng Nam", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman2, "dialogues": PackedStringArray(["Mỗi lần vào Âu Tàu Trường Sa gặp bộ đội là thấy ấm lòng như về tới nhà!"])},
		{"id": "fish_7", "name": "Anh Đặng Quốc Đạt", "role": "Ngư dân Ninh Thuận", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman, "dialogues": PackedStringArray(["Bác sĩ Trạm Y tế khám bệnh phát thuốc tận tình lắm anh Đảo Trưởng ạ!"])},
		{"id": "fish_8", "name": "Anh Trương Văn Lợi", "role": "Thợ máy tàu cá Bà Rịa", "group": "fisherman", "military": false, "home": "seafood_house", "work": "seafood_house", "appearance": pal_fisherman2, "dialogues": PackedStringArray(["Em đang sửa lại chân vịt tàu cá, cảm ơn xưởng kỹ thuật đảo cho mượn đồ nghề!"])},

		# --- 7. Public Services: Clinic, School, 6 Students, Library/Guitar, Cafe (11) ---
		{"id": "med_doc", "name": "Bác sĩ Thiếu tá Nguyễn Hữu Phước", "role": "Bệnh xá trưởng Quân Dân Y", "group": "medical", "military": true, "home": "medical_clinic", "work": "medical_clinic", "slot": "doctor_desk", "appearance": pal_doctor, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Trạm Y tế sẵn sàng cấp cứu 24/7 cho quân, dân và ngư dân!", "Máy ECG và tủ thuốc dã chiến đều đầy đủ, Đảo Trưởng nhớ giữ gìn sức khỏe nhé!"])},
		{"id": "med_nurse", "name": "Y tá Đại úy Lê Thị Hồng Nhung", "role": "Điều dưỡng Quân Dân Y", "group": "medical", "military": true, "home": "medical_clinic", "work": "medical_clinic", "slot": "pharmacy", "appearance": pal_nurse, "dialogues": PackedStringArray(["Em chào Đảo Trưởng! Hôm nay sức khỏe các bé và bà con thị trấn đều rất tốt ạ!"])},
		{"id": "sch_teacher", "name": "Thầy giáo Trần Minh Khôi", "role": "Giáo viên Tiểu học Trường Sa", "group": "school", "military": false, "home": "civilian_house_2", "work": "school", "slot": "teacher", "appearance": pal_teacher, "dialogues": PackedStringArray(["Chào Đảo Trưởng! Sáng nay lớp học Địa lý Biển Đảo các cháu hào hứng lắm ạ!", "Mời Đảo Trưởng ghé thăm lớp học khi có thời gian nhé!"])},
		{"id": "stu_1", "name": "Bé Minh Khang", "role": "Học sinh Lớp 4 (Nhà 1)", "group": "school", "military": false, "child": true, "home": "civilian_house_1", "work": "school", "slot": "desk_1", "appearance": pal_student, "dialogues": PackedStringArray(["Cháu chào bác Đảo Trưởng ạ! Lớn lên cháu muốn lái tàu ngầm SSN-189 giống bác!"])},
		{"id": "stu_2", "name": "Bé Ngọc Hân", "role": "Học sinh Lớp 3 (Nhà 2)", "group": "school", "military": false, "child": true, "home": "civilian_house_2", "work": "school", "slot": "desk_2", "appearance": pal_student, "dialogues": PackedStringArray(["Cháu chào chú Đảo Trưởng! Hôm nay cháu được điểm 10 môn Tập đọc đấy ạ!"])},
		{"id": "stu_3", "name": "Bé Gia Huy", "role": "Học sinh Lớp 5 (Nhà 3)", "group": "school", "military": false, "child": true, "home": "civilian_house_3", "work": "school", "slot": "desk_3", "appearance": pal_student, "dialogues": PackedStringArray(["Chú Đảo Trưởng ơi, chiều nay cháu đi cổ vũ các chú bộ đội đánh bóng chuyền nhé!"])},
		{"id": "stu_4", "name": "Bé Bảo Trâm", "role": "Học sinh Lớp 2 (Nhà 4)", "group": "school", "military": false, "child": true, "home": "civilian_house_4", "work": "school", "slot": "desk_4", "appearance": pal_student, "dialogues": PackedStringArray(["Cháu chào bác Đảo Trưởng! Hoa Bàng Vuông trước trường đẹp lắm bác ơi!"])},
		{"id": "stu_5", "name": "Bé Tuấn Kiệt", "role": "Học sinh Lớp 4 (Nhà 5)", "group": "school", "military": false, "child": true, "home": "civilian_house_5", "work": "school", "slot": "desk_5", "appearance": pal_student, "dialogues": PackedStringArray(["Bác Đảo Trưởng ơi, cháu thích xem trực thăng EC-225 cất cánh nhất!"])},
		{"id": "stu_6", "name": "Bé Thảo Nhi", "role": "Học sinh Lớp 1 (Nhà 6)", "group": "school", "military": false, "child": true, "home": "civilian_house_6", "work": "school", "slot": "desk_6", "appearance": pal_student, "dialogues": PackedStringArray(["Cháu chào bác Đảo Trưởng ạ! Cháu thuộc bài hát Cháu yêu Trường Sa rồi!"])},
		{"id": "lib_guitar", "name": "Thượng úy Đỗ Thành Đạt", "role": "Thủ thư & Nghệ sĩ Guitar Đảo", "group": "cultural", "military": true, "home": "marine_barracks", "work": "library_hall", "slot": "stage_guitar", "appearance": pal_sailor, "dialogues": PackedStringArray(["Báo cáo Đảo Trưởng! Tối nay 18h30 em lên dây đàn guitar sẵn sàng cho Đêm Văn Nghệ rồi!", "Thư viện mới nhận thêm 300 đầu sách hay từ đất liền gửi ra ạ!"])},
		{"id": "cafe_owner", "name": "Cô Nguyễn Thị Bích Ngọc", "role": "Chủ Quán Nước Quân Dân", "group": "cultural", "military": false, "home": "civilian_house_4", "work": "town_cafe", "slot": "barista", "appearance": pal_civ_b, "dialogues": PackedStringArray(["Mời anh Đảo Trưởng ghé quán làm ly trà đá mát lạnh giải nhiệt gió biển nhé!", "Chiều nay bà con với ngư dân tụ tập quán đông vui lắm anh ạ!"])},

		# --- 8. 6 Town Families + Pagoda Caretaker (7) ---
		{"id": "civ_1", "name": "Anh Phạm Văn Minh", "role": "Hộ dân Nhà Số 1", "group": "civilian", "military": false, "home": "civilian_house_1", "work": "civilian_house_1", "appearance": pal_civ_a, "dialogues": PackedStringArray(["Chào anh Đảo Trưởng! Vườn rau cải và mồng tơi nhà em xanh tốt lắm, tí em biếu nhà Đảo Trưởng một rổ!"])},
		{"id": "civ_2", "name": "Chị Trần Thị Lan", "role": "Hộ dân Nhà Số 2", "group": "civilian", "military": false, "home": "civilian_house_2", "work": "civilian_house_2", "appearance": pal_civ_b, "dialogues": PackedStringArray(["Anh Đảo Trưởng đi tuần về ghé nhà em dùng bữa cơm cá biển nóng hổi nhé!"])},
		{"id": "civ_3", "name": "Chú Nguyễn Văn Hải", "role": "Hộ dân Nhà Số 3", "group": "civilian", "military": false, "home": "civilian_house_3", "work": "civilian_house_3", "appearance": pal_civ_c, "dialogues": PackedStringArray(["Sáng nào chú cũng đi bộ vòng đường chạy 1.05km, gió Trường Sa khỏe người lắm cháu Đảo Trưởng!"])},
		{"id": "civ_4", "name": "Cô Lê Thị Hoa", "role": "Hộ dân Nhà Số 4", "group": "civilian", "military": false, "home": "civilian_house_4", "work": "civilian_house_4", "appearance": pal_civ_b, "dialogues": PackedStringArray(["Đảo mình ngày càng khang trang, tối nào bà con cũng ra ngắm Hoa Bàng Vuông nở thơm phức!"])},
		{"id": "civ_5", "name": "Anh Đỗ Quốc Tuấn", "role": "Kỹ thuật điện nước · Nhà Số 5", "group": "civilian", "military": false, "home": "civilian_house_5", "work": "civilian_house_5", "appearance": pal_civ_a, "dialogues": PackedStringArray(["Báo cáo anh Đảo Trưởng, dàn pin mặt trời 6 hộ dân và đèn đường chạy ổn định 100%!"])},
		{"id": "civ_6", "name": "Chú Võ Văn Sơn", "role": "Hộ dân Nhà Số 6", "group": "civilian", "military": false, "home": "civilian_house_6", "work": "civilian_house_6", "appearance": pal_civ_c, "dialogues": PackedStringArray(["Sống giữa tình quân dân Trường Sa ấm áp thế này, gia đình chú gắn bó mãi với đảo!"])},
		{"id": "pagoda_monk", "name": "Thầy Thích Minh Tâm", "role": "Trụ trì Chùa Trường Sa Lớn", "group": "civilian", "military": false, "home": "guest_house", "work": "guest_house", "appearance": pal_monk, "dialogues": PackedStringArray(["A Di Đà Phật! Nguyện cầu mưa thuận gió hòa, sóng yên biển lặng cho quân dân Trường Sa bình an!"])},
	]

	for i in range(roster.size()):
		var profile := roster[i]
		var npc := NPC_SCENE.instantiate() as IslandNPC
		npc.configure_profile(profile, _player_ref, 100 + i * 17)
		add_child(npc)
		npcs.append(npc)


static func _make_palette(
	cache_key: String,
	shirt: Color,
	trousers: Color,
	accent: Color,
	headgear: String = "none",
	cap_col: Color = Color.WHITE,
	epaulettes: bool = false,
	short_sleeve: bool = false,
	shorts: bool = false,
	pattern: String = ""
) -> Dictionary:
	return {
		"cache_key": cache_key,
		"skin": Color(0.84, 0.65, 0.50),
		"shirt": shirt,
		"trousers": trousers,
		"shoes": Color(0.12, 0.13, 0.15),
		"hair": Color(0.10, 0.09, 0.08),
		"accent": accent,
		"short_sleeve": short_sleeve,
		"shorts": shorts,
		"pattern": pattern,
		"epaulettes": epaulettes,
		"headgear": headgear,
		"cap_color": cap_col,
	}
