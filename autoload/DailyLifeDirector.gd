extends Node

## V15.0.0 Daily Island Life, Inbox, Multi-Day Story Arcs, Interactive Family Moments,
## End-of-Day Journal, Command Log & Career Milestones Director (Autoload: DailyLifeDirector)
## - Strictly event-driven: set_process(false), set_physics_process(false), 0 per-frame allocs
## - Connected cleanly to GameState.day_changed in _ready(), disconnected in _exit_tree()
## - Safe cross-module access (null-safe & has_method guarded across all external autoloads/nodes)
## - Standards: 0 Unicode emojis, 0 non-ASCII arrows, 0 U+2022 bullets, 100% metric units.

const _CATALOG = preload("res://scenes/systems/daily_life_catalog_data.gd")
const _STORY_DATA = preload("res://scenes/systems/story_arc_catalog_data.gd")

const MAX_RECENT_THEMES: int = 14
const MAX_RECENT_INBOX: int = 30
const MAX_UNREAD_INBOX: int = 5
const MAX_STORED_INBOX: int = 16
const MAX_CONCURRENT_ARCS: int = 2
const MAX_JOURNALS: int = 15
const MAX_COMMAND_LOG: int = 60
const MAX_SAVE_COMMAND_LOG: int = 20
const MAX_HIGHLIGHTS_PER_DAY: int = 12
const MAX_JOURNAL_HIGHLIGHTS: int = 5
const MAX_SAVE_JOURNAL_HIGHLIGHTS: int = 4
const MAX_SAVE_JSON_BYTES: int = 2150

const _LOG_CAT_TO_SHORT: Dictionary = {
	"command": "c",
	"morning": "m",
	"inbox": "i",
	"story": "s",
	"family": "f",
	"operation": "o",
	"navy": "n",
	"milestone": "k",
	"oil_gas": "g",
	"meeting": "e",
}
const _LOG_SHORT_TO_CAT: Dictionary = {
	"c": "command",
	"m": "morning",
	"i": "inbox",
	"s": "story",
	"f": "family",
	"o": "operation",
	"n": "navy",
	"k": "milestone",
	"g": "oil_gas",
	"e": "meeting",
}
const _INBOX_STATUS_TO_SHORT: Dictionary = {
	"unread": "u",
	"awaiting_meeting": "m",
	"resolved": "r",
}
const _INBOX_SHORT_TO_STATUS: Dictionary = {
	"u": "unread",
	"m": "awaiting_meeting",
	"r": "resolved",
}
const _INBOX_ACT_TO_SHORT: Dictionary = {
	"approve": "ap",
	"delegate": "dl",
	"read": "re",
	"meet_npc": "mn",
	"meet_npc_done": "md",
}
const _INBOX_SHORT_TO_ACT: Dictionary = {
	"ap": "approve",
	"dl": "delegate",
	"re": "read",
	"mn": "meet_npc",
	"md": "meet_npc_done",
}
const _ARC_STATUS_TO_SHORT: Dictionary = {
	"active": "a",
	"waiting": "w",
	"completed": "c",
}
const _ARC_SHORT_TO_STATUS: Dictionary = {
	"a": "active",
	"w": "waiting",
	"c": "completed",
}

const SOCIAL_HUB_NPCS: PackedStringArray = [
	"cmd_cos",
	"cmd_pol",
	"cmd_ops",
	"civ_1",
	"fish_1",
	"cafe_owner",
	"lib_guitar",
	"med_doc",
]

signal morning_bulletin_ready(bulletin: Dictionary)
signal inbox_updated()
signal daily_inbox_changed()
signal inbox_item_resolved(item_id: String, action: String, result: Dictionary)
signal story_arc_updated(arc_id: String, state: Dictionary)
signal family_outing_changed(active: bool)
signal command_log_added(entry: Dictionary)
signal milestone_unlocked(milestone: Dictionary)
signal day_journal_saved(journal_entry: Dictionary)
signal life_toast_requested(msg: String, duration: float, icon_id: String, source: String)

# Static catalog lookup caches (built once in _init)
var _theme_by_id: Dictionary = {}
var _theme_idx_by_id: Dictionary = {}
var _theme_idx_by_title: Dictionary = {}
var _inbox_by_id: Dictionary = {}
var _inbox_idx_by_id: Dictionary = {}
var _arc_by_id: Dictionary = {}
var _milestone_by_id: Dictionary = {}

# Live daily state
var _last_refreshed_day: int = 0
var _fallback_day: int = 1
var _today_theme: Dictionary = {}
var _recent_theme_ids: Array[String] = []
var _morning_bulletin: Dictionary = {}
var _bulletin_dismissed_day: int = 0

# Inbox & follow-up state
var _inbox_entries: Array[Dictionary] = []
var _recent_inbox_ids: Array[String] = []
var _pending_followups: Array[Dictionary] = []

# Multi-day story arcs state (arc_id -> state dict; zero failure deadlines)
var _arc_states: Dictionary = {}

# Daily family interaction reward caps & live today context
var _last_dinner_reward_day: int = 0
var _last_study_reward_day: int = 0
var _last_tea_reward_day: int = 0
var _family_outing_active: bool = false
var _today_completed_ops: Array[Dictionary] = []
var _today_fish_caught_count: int = 0

# Highlights & End-of-Day Journal (circular buffer max 15 days)
var _today_highlights: Array[Dictionary] = []
var _day_start_prestige: float = 85.0
var _day_start_morale: float = 80.0
var _day_start_family_bond: float = 82.0
var _prev_day_number: int = 0
var _prev_day_theme_title: String = ""
var _prev_day_highlights: Array[Dictionary] = []
var _prev_day_start_prestige: float = 85.0
var _prev_day_start_morale: float = 80.0
var _prev_day_start_family_bond: float = 82.0
var _journals: Array[Dictionary] = []

# Command Log (FIFO max 60 lines)
var _command_log: Array[Dictionary] = []
var _unread_log_count: int = 0

# Career stats & unlocked milestones
var _career_stats: Dictionary = {}
var _unlocked_milestones: Dictionary = {}

var _connected_gs: Node = null


func _init() -> void:
	_build_lookup_caches()
	_reset_state_silent()


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	_connect_game_state_signals()
	if _last_refreshed_day <= 0:
		refresh_daily_state(true)


func _exit_tree() -> void:
	_disconnect_game_state_signals()
	_connected_gs = null


func _build_lookup_caches() -> void:
	_theme_by_id.clear()
	_theme_idx_by_id.clear()
	_theme_idx_by_title.clear()
	for i: int in range(_CATALOG.DAILY_THEMES.size()):
		var theme: Dictionary = _CATALOG.DAILY_THEMES[i]
		var tid: String = str(theme.get("id", ""))
		if not tid.is_empty():
			_theme_by_id[tid] = theme
			_theme_idx_by_id[tid] = i
		var ttitle: String = str(theme.get("title", "")).strip_edges()
		if not ttitle.is_empty():
			_theme_idx_by_title[ttitle] = i

	_inbox_by_id.clear()
	_inbox_idx_by_id.clear()
	for i: int in range(_CATALOG.INBOX_CATALOG.size()):
		var item: Dictionary = _CATALOG.INBOX_CATALOG[i]
		var iid: String = str(item.get("id", ""))
		if not iid.is_empty():
			_inbox_by_id[iid] = item
			_inbox_idx_by_id[iid] = i

	_arc_by_id.clear()
	for arc: Dictionary in _STORY_DATA.STORY_ARCS:
		var aid: String = str(arc.get("id", ""))
		if not aid.is_empty():
			_arc_by_id[aid] = arc

	_milestone_by_id.clear()
	for ms: Dictionary in _CATALOG.CAREER_MILESTONES:
		var mid: String = str(ms.get("id", ""))
		if not mid.is_empty():
			_milestone_by_id[mid] = ms


# ==============================================================================
# SAFE EXTERNAL LOOKUPS (NULL-SAFE & STANDALONE-TEST SAFE)
# ==============================================================================
func _get_root_node(node_name: String) -> Node:
	if is_inside_tree():
		var direct: Node = get_node_or_null("/root/" + node_name)
		if direct != null:
			return direct
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var tree: SceneTree = ml as SceneTree
		if tree.root != null:
			return tree.root.get_node_or_null(node_name)
	return null


func _get_game_state() -> Node:
	return _get_root_node("GameState")


func _get_phys_ops() -> Node:
	return _get_root_node("PhysicalOperationsDirector")


func _get_life_events() -> Node:
	return _get_root_node("IslandLifeEvents")


func _get_command_mgr() -> Node:
	return _get_root_node("IslandCommandManager")


func _get_oil_gas() -> Node:
	return _get_root_node("OilGasManager")


func _get_living_ai() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var tree: SceneTree = ml as SceneTree
		var living_ai: Node = tree.get_first_node_in_group("living_island_ai")
		if living_ai != null and is_instance_valid(living_ai):
			return living_ai
	return null


func _get_social_memory() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		var tree: SceneTree = ml as SceneTree
		var sm: Node = tree.get_first_node_in_group("npc_social_memory")
		if sm != null:
			return sm
		var living_ai: Node = tree.get_first_node_in_group("living_island_ai")
		if living_ai != null:
			var ref_v: Variant = living_ai.get("_social_memory_ref")
			if ref_v is Node and is_instance_valid(ref_v):
				return ref_v as Node
	return null


func _emit_inbox_updated() -> void:
	inbox_updated.emit()
	daily_inbox_changed.emit()


func _connect_game_state_signals() -> void:
	var gs: Node = _get_game_state()
	if gs == null:
		return
	if gs.has_signal("day_changed") and not gs.is_connected("day_changed", _on_day_changed):
		gs.connect("day_changed", _on_day_changed)
		_connected_gs = gs


func _disconnect_game_state_signals() -> void:
	var gs: Node = _connected_gs if (_connected_gs != null and is_instance_valid(_connected_gs)) else _get_game_state()
	if gs != null and is_instance_valid(gs):
		if gs.has_signal("day_changed") and gs.is_connected("day_changed", _on_day_changed):
			gs.disconnect("day_changed", _on_day_changed)
	_connected_gs = null


func _on_day_changed(_new_day: int) -> void:
	refresh_daily_state(false)


func _get_current_day() -> int:
	var gs: Node = _get_game_state()
	if gs != null:
		var d_v: Variant = gs.get("day_count")
		if d_v is int or d_v is float:
			return maxi(1, int(d_v))
	return maxi(1, _fallback_day)


func _get_time_of_day() -> float:
	var gs: Node = _get_game_state()
	if gs != null:
		var t_v: Variant = gs.get("time_of_day")
		if t_v is float or t_v is int:
			return fposmod(float(t_v), 24.0)
	return 6.75


func _get_time_string() -> String:
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("get_time_string"):
		return str(gs.call("get_time_string"))
	var total_mins: int = int(floor(_get_time_of_day() * 60.0)) % 1440
	return "%02d:%02d" % [int(total_mins / 60), total_mins % 60]


func _get_weather() -> String:
	var gs: Node = _get_game_state()
	if gs != null:
		var w_v: Variant = gs.get("weather")
		if w_v != null:
			var ws: String = str(w_v).strip_edges().to_lower()
			if not ws.is_empty():
				return ws
	return "calm"


func _get_weather_label_vi() -> String:
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("get_weather_label_vi"):
		return str(gs.call("get_weather_label_vi"))
	match _get_weather():
		"rain":
			return "Mưa rào"
		"storm":
			return "Bão biển"
		_:
			return "Biển lặng"


func _get_wind_beaufort() -> int:
	var gs: Node = _get_game_state()
	if gs != null:
		var b_v: Variant = gs.get("wind_beaufort_level")
		if b_v is int or b_v is float:
			return clampi(int(b_v), 0, 12)
	return 4


func _get_stat_float(prop_name: String, default_val: float) -> float:
	var gs: Node = _get_game_state()
	if gs != null:
		var v: Variant = gs.get(prop_name)
		if v is float or v is int:
			var fv: float = float(v)
			if is_finite(fv):
				return fv
	return default_val


func _get_calendar_date(for_day: int = -1) -> Dictionary:
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("get_calendar_date"):
		var cal_v: Variant = gs.call("get_calendar_date", for_day)
		if cal_v is Dictionary:
			return cal_v as Dictionary
	var d: int = _get_current_day() if for_day < 0 else maxi(1, for_day)
	var day_in_may: int = 4 + ((d - 1) % 27)
	return {
		"day_count": d,
		"weekday_idx": (((d - 1) % 7) + 1),
		"weekday_label": "Thứ 2",
		"weekday_short": "T2",
		"day": day_in_may,
		"month": 5,
		"year": 2026,
		"date_short": "%02d/05" % day_in_may,
		"date_full": "%02d/05/2026" % day_in_may,
		"display_short": "T2 - %02d/05" % day_in_may,
		"display_full": "Thứ 2, %02d/05/2026" % day_in_may,
	}


func _is_weekend(for_day: int = -1) -> bool:
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("is_weekend"):
		return bool(gs.call("is_weekend", for_day))
	var cal: Dictionary = _get_calendar_date(for_day)
	return int(cal.get("weekday_idx", 1)) >= 6


func _get_season_info(for_day: int = -1) -> Dictionary:
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("get_season_info"):
		var s_v: Variant = gs.call("get_season_info", for_day)
		if s_v is Dictionary and not (s_v as Dictionary).is_empty():
			return s_v as Dictionary
	var cal: Dictionary = _get_calendar_date(for_day)
	var month: int = int(cal.get("month", 5))
	match month:
		3, 4, 5:
			return {
				"id": "dry",
				"name": "Mùa Khô Nắng Vàng",
				"summary": "Biển êm nắng trong, tầm nhìn xa tốt.",
				"month": month,
				"weather_hint": "Nắng đẹp, gió nhẹ cấp 3-4",
			}
		6, 7, 8:
			return {
				"id": "southwest",
				"name": "Mùa Gió Tây Nam",
				"summary": "Gió Tây Nam mát mẻ, thường có mưa rào chiều và cầu vồng.",
				"month": month,
				"weather_hint": "Gió Tây Nam cấp 4-5, có thể có mưa rào chiều",
			}
		9, 10, 11:
			return {
				"id": "storm",
				"name": "Mùa Mưa Bão Biển Đông",
				"summary": "Áp thấp nhiệt đới và sóng lớn, cần theo dõi sát biển khơi.",
				"month": month,
				"weather_hint": "Biển động vừa, đề phòng gió giật và áp thấp",
			}
		_:
			return {
				"id": "northeast",
				"name": "Mùa Gió Chướng & Hoa Bàng Vuông",
				"summary": "Gió mùa Đông Bắc, hoa Bàng Vuông nở rộ và không khí đón Xuân.",
				"month": month,
				"weather_hint": "Gió Đông Bắc mát lạnh cấp 5-6, trời trong",
			}


func _get_holiday_for_day(for_day: int = -1) -> Dictionary:
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("get_holiday_for_day"):
		var h_v: Variant = gs.call("get_holiday_for_day", for_day)
		if h_v is Dictionary:
			return h_v as Dictionary
	return {}


func _get_upcoming_holidays(limit: int = 3, from_day: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("get_upcoming_holidays"):
		var arr_v: Variant = gs.call("get_upcoming_holidays", limit, from_day)
		if arr_v is Array:
			for raw: Variant in (arr_v as Array):
				if raw is Dictionary:
					out.append((raw as Dictionary).duplicate(true))
	return out


func _apply_stat_rewards(prestige_delta: float = 0.0, morale_delta: float = 0.0, bond_delta: float = 0.0, stamina_delta: float = 0.0) -> void:
	var gs: Node = _get_game_state()
	if gs == null:
		return
	if not is_zero_approx(prestige_delta) and gs.has_method("add_prestige"):
		gs.call("add_prestige", prestige_delta)
	if not is_zero_approx(morale_delta) and gs.has_method("add_morale"):
		gs.call("add_morale", morale_delta)
	if not is_zero_approx(bond_delta) and gs.has_method("add_family_bond"):
		gs.call("add_family_bond", bond_delta)
	if not is_zero_approx(stamina_delta) and gs.has_method("add_stamina"):
		gs.call("add_stamina", stamina_delta)


func _add_npc_rapport(npc_id: String, delta: float) -> void:
	var clean_id: String = npc_id.strip_edges()
	if clean_id.is_empty() or is_zero_approx(delta):
		return
	var sm: Node = _get_social_memory()
	if sm != null and sm.has_method("add_commander_rapport"):
		sm.call("add_commander_rapport", clean_id, delta)


func _inject_rumor_to_social_memory(tag: String, text: String, seed_npcs: PackedStringArray = SOCIAL_HUB_NPCS) -> void:
	var clean_tag: String = tag.strip_edges()
	var clean_text: String = text.strip_edges()
	if clean_tag.is_empty() or clean_text.is_empty():
		return
	var living_ai: Node = _get_living_ai()
	if living_ai != null and living_ai.has_method("inject_daily_island_rumor"):
		var npc_ids_arr: Array = []
		for cid: String in seed_npcs:
			npc_ids_arr.append(cid)
		living_ai.call("inject_daily_island_rumor", clean_tag, clean_text, npc_ids_arr)
		return
	var sm: Node = _get_social_memory()
	if sm == null:
		return
	var now_t: float = float(Time.get_ticks_msec()) * 0.001
	if sm.has_method("broadcast_memory_to_npcs"):
		sm.call("broadcast_memory_to_npcs", seed_npcs, clean_tag, clean_text, now_t, 0, "Nhịp sống Trường Sa")
	elif sm.has_method("record_memory"):
		for cid: String in seed_npcs:
			sm.call("record_memory", cid, clean_tag, clean_text, now_t, 0, "Nhịp sống Trường Sa")


# ==============================================================================
# LIFECYCLE & DAILY ROLLOVER
# ==============================================================================
func _reset_state_silent() -> void:
	_last_refreshed_day = 0
	_fallback_day = 1
	_today_theme = {}
	_recent_theme_ids.clear()
	_morning_bulletin = {}
	_bulletin_dismissed_day = 0
	_inbox_entries.clear()
	_recent_inbox_ids.clear()
	_pending_followups.clear()
	_arc_states.clear()
	for arc: Dictionary in _STORY_DATA.STORY_ARCS:
		var aid: String = str(arc.get("id", ""))
		if not aid.is_empty():
			_arc_states[aid] = {
				"status": "locked",
				"chapter_idx": 0,
				"unlock_day": 0,
				"choices_made": [],
				"last_outcome": "",
				"completed_day": 0,
			}
	_last_dinner_reward_day = 0
	_last_study_reward_day = 0
	_last_tea_reward_day = 0
	_family_outing_active = false
	_today_completed_ops.clear()
	_today_fish_caught_count = 0
	_today_highlights.clear()
	_day_start_prestige = _get_stat_float("prestige", 85.0)
	_day_start_morale = _get_stat_float("morale", 80.0)
	_day_start_family_bond = _get_stat_float("family_bond", 82.0)
	_prev_day_number = 0
	_prev_day_theme_title = ""
	_prev_day_highlights.clear()
	_prev_day_start_prestige = _day_start_prestige
	_prev_day_start_morale = _day_start_morale
	_prev_day_start_family_bond = _day_start_family_bond
	_journals.clear()
	_command_log.clear()
	_unread_log_count = 0
	_career_stats = {
		"days_commanded": 0,
		"inbox_resolved": 0,
		"ops_completed": 0,
		"arcs_completed": 0,
		"family_moments": 0,
		"npc_meetings": 0,
	}
	_unlocked_milestones.clear()


func reset_for_new_game() -> void:
	var was_outing: bool = _family_outing_active
	_reset_state_silent()
	if was_outing:
		family_outing_changed.emit(false)
	refresh_daily_state(true)


func refresh_daily_state(force: bool = false) -> void:
	var cur_day: int = _get_current_day()
	if not force and _last_refreshed_day == cur_day and not _today_theme.is_empty():
		return

	var is_rollover: bool = (_last_refreshed_day > 0 and cur_day != _last_refreshed_day)
	if is_rollover:
		_prev_day_number = _last_refreshed_day
		_prev_day_theme_title = str(_today_theme.get("title", ""))
		_prev_day_highlights = _today_highlights.duplicate(true)
		_prev_day_start_prestige = _day_start_prestige
		_prev_day_start_morale = _day_start_morale
		_prev_day_start_family_bond = _day_start_family_bond
		_today_highlights.clear()
		_today_completed_ops.clear()
		_today_fish_caught_count = 0
		if _family_outing_active:
			_family_outing_active = false
			family_outing_changed.emit(false)

	_last_refreshed_day = cur_day
	_day_start_prestige = _get_stat_float("prestige", 85.0)
	_day_start_morale = _get_stat_float("morale", 80.0)
	_day_start_family_bond = _get_stat_float("family_bond", 82.0)

	# 1. Update days_commanded career stat cleanly
	var prev_days_stat: int = int(_career_stats.get("days_commanded", 0))
	if cur_day > prev_days_stat:
		increment_career_stat("days_commanded", cur_day - prev_days_stat)

	# 2. Pick today's island theme (anti-repeat 14 days) & inject rumor into NPCSocialMemory
	_today_theme = _pick_today_theme(cur_day)
	var theme_title: String = str(_today_theme.get("title", ""))
	if not theme_title.is_empty():
		_inject_rumor_to_social_memory(
			str(_today_theme.get("rumor_tag", "daily_theme")),
			str(_today_theme.get("rumor_text", theme_title))
		)

	# 3. Spawn 2-3 new inbox items (due follow-ups + 1 dossier + 1 letter, cap unread <= 5)
	var spawned_titles: Array[String] = _spawn_daily_inbox_items(cur_day)

	# 4. Unlock waiting chapters and maintain 1-2 concurrent story arcs (zero failure deadlines)
	_advance_daily_story_arc_unlocks(cur_day)

	# 5. Build morning bulletin & emit signal
	_morning_bulletin = _build_morning_bulletin_dict(cur_day, spawned_titles)
	add_command_log("morning", "Ngày %d - %s." % [cur_day, str(_morning_bulletin.get("headline", theme_title))], false)
	morning_bulletin_ready.emit(_morning_bulletin.duplicate(true))


func _pick_today_theme(cur_day: int) -> Dictionary:
	var cur_weather: String = _get_weather()
	var preferred: Array[Dictionary] = []
	var fallback: Array[Dictionary] = []

	for theme: Dictionary in _CATALOG.DAILY_THEMES:
		var tid: String = str(theme.get("id", ""))
		if _recent_theme_ids.has(tid):
			continue
		var bias: String = str(theme.get("weather_bias", "calm"))
		if bias == cur_weather or bias == "any":
			preferred.append(theme)
		fallback.append(theme)

	var pool: Array[Dictionary] = preferred if not preferred.is_empty() else fallback
	if pool.is_empty():
		_recent_theme_ids.clear()
		pool = _CATALOG.DAILY_THEMES.duplicate()

	var rng := RandomNumberGenerator.new()
	rng.seed = int(cur_day * 977 + _recent_theme_ids.size() * 31 + 15001)
	var pick_idx: int = rng.randi_range(0, pool.size() - 1)
	var chosen: Dictionary = pool[pick_idx].duplicate(true)
	var chosen_id: String = str(chosen.get("id", ""))
	if not chosen_id.is_empty():
		_recent_theme_ids.append(chosen_id)
		while _recent_theme_ids.size() > MAX_RECENT_THEMES:
			_recent_theme_ids.remove_at(0)
	return chosen


func _spawn_daily_inbox_items(cur_day: int) -> Array[String]:
	var spawned_titles: Array[String] = []
	var unread_now: int = get_unread_inbox_count()
	var capacity: int = mini(3, maxi(0, MAX_UNREAD_INBOX - unread_now))
	if capacity <= 0:
		return spawned_titles

	var cur_season_id: String = str(_get_season_info(cur_day).get("id", "dry"))
	var active_ids: Dictionary = {}
	for entry: Dictionary in _inbox_entries:
		if str(entry.get("status", "resolved")) != "resolved":
			active_ids[str(entry.get("id", ""))] = true

	var spawned_count: int = 0

	# Priority 1: Due consequence follow-ups
	var remaining_followups: Array[Dictionary] = []
	for fup: Dictionary in _pending_followups:
		var fid: String = str(fup.get("id", ""))
		var due_day: int = int(fup.get("due_day", cur_day))
		if spawned_count < capacity and due_day <= cur_day and _inbox_by_id.has(fid) and not active_ids.has(fid):
			_append_inbox_entry(fid, cur_day)
			active_ids[fid] = true
			spawned_count += 1
			spawned_titles.append(str((_inbox_by_id[fid] as Dictionary).get("title", fid)))
		else:
			remaining_followups.append(fup)
	_pending_followups = remaining_followups

	# Priority 2: 1 island dossier
	if spawned_count < capacity:
		var dos_id: String = _pick_inbox_catalog_id("dossier", cur_season_id, cur_day, active_ids, 17)
		if not dos_id.is_empty():
			_append_inbox_entry(dos_id, cur_day)
			active_ids[dos_id] = true
			spawned_count += 1
			spawned_titles.append(str((_inbox_by_id[dos_id] as Dictionary).get("title", dos_id)))

	# Priority 3: 1 mainland/homefront letter
	if spawned_count < capacity:
		var let_id: String = _pick_inbox_catalog_id("letter", cur_season_id, cur_day, active_ids, 53)
		if not let_id.is_empty():
			_append_inbox_entry(let_id, cur_day)
			active_ids[let_id] = true
			spawned_count += 1
			spawned_titles.append(str((_inbox_by_id[let_id] as Dictionary).get("title", let_id)))

	# Priority 4: Optional 3rd item on Day 1 or if fewer than 2 spawned and room permits
	if spawned_count < 2 and spawned_count < capacity:
		var extra_kind: String = "dossier" if (cur_day % 2 == 1) else "letter"
		var extra_id: String = _pick_inbox_catalog_id(extra_kind, cur_season_id, cur_day, active_ids, 89)
		if not extra_id.is_empty():
			_append_inbox_entry(extra_id, cur_day)
			active_ids[extra_id] = true
			spawned_count += 1
			spawned_titles.append(str((_inbox_by_id[extra_id] as Dictionary).get("title", extra_id)))

	_prune_inbox_entries()
	if spawned_count > 0:
		_emit_inbox_updated()
	return spawned_titles


func _pick_inbox_catalog_id(kind: String, cur_season_id: String, cur_day: int, active_ids: Dictionary, salt: int) -> String:
	var season_candidates: Array[String] = []
	var fresh_candidates: Array[String] = []
	var fallback_candidates: Array[String] = []

	for raw: Dictionary in _CATALOG.INBOX_CATALOG:
		if str(raw.get("kind", "")) != kind:
			continue
		var iid: String = str(raw.get("id", ""))
		if iid.is_empty() or active_ids.has(iid):
			continue
		var s_filter: String = str(raw.get("season_filter", ""))
		var season_ok: bool = s_filter.is_empty() or s_filter == cur_season_id
		var is_recent: bool = _recent_inbox_ids.has(iid)
		if not is_recent and season_ok:
			season_candidates.append(iid)
		if not is_recent:
			fresh_candidates.append(iid)
		fallback_candidates.append(iid)

	var pool: Array[String] = season_candidates
	if pool.is_empty():
		pool = fresh_candidates
	if pool.is_empty():
		pool = fallback_candidates
	if pool.is_empty():
		return ""

	var rng := RandomNumberGenerator.new()
	rng.seed = int(cur_day * 131 + salt + _recent_inbox_ids.size() * 19)
	var chosen_id: String = pool[rng.randi_range(0, pool.size() - 1)]
	return chosen_id


func _append_inbox_entry(item_id: String, cur_day: int) -> void:
	_inbox_entries.insert(0, {
		"id": item_id,
		"day_received": cur_day,
		"status": "unread",
		"action_taken": "",
		"resolved_day": 0,
		"result_text": "",
	})
	if not _recent_inbox_ids.has(item_id):
		_recent_inbox_ids.append(item_id)
	while _recent_inbox_ids.size() > MAX_RECENT_INBOX:
		_recent_inbox_ids.remove_at(0)


func _prune_inbox_entries() -> void:
	if _inbox_entries.size() <= MAX_STORED_INBOX:
		return
	var kept: Array[Dictionary] = []
	var resolved_kept: int = 0
	var max_resolved: int = maxi(4, MAX_STORED_INBOX - MAX_UNREAD_INBOX - 2)
	for entry: Dictionary in _inbox_entries:
		if str(entry.get("status", "resolved")) != "resolved":
			kept.append(entry)
		elif resolved_kept < max_resolved:
			kept.append(entry)
			resolved_kept += 1
	_inbox_entries = kept


func _advance_daily_story_arc_unlocks(cur_day: int) -> void:
	# 1. Promote waiting arcs whose wait_days have elapsed (never expire or fail!)
	for aid: String in _arc_states.keys():
		var st: Dictionary = _arc_states[aid] as Dictionary
		if str(st.get("status", "locked")) == "waiting" and cur_day >= int(st.get("unlock_day", 0)):
			st["status"] = "active"
			story_arc_updated.emit(aid, _build_arc_summary(aid))

	# 2. Count currently running (active or waiting) arcs
	var running_count: int = 0
	var running_categories: Dictionary = {}
	for aid: String in _arc_states.keys():
		var st: Dictionary = _arc_states[aid] as Dictionary
		var status_s: String = str(st.get("status", "locked"))
		if status_s == "active" or status_s == "waiting":
			running_count += 1
			var cat: String = str((_arc_by_id.get(aid, {}) as Dictionary).get("category", ""))
			running_categories[cat] = int(running_categories.get(cat, 0)) + 1

	# 3. Maintain 1-2 concurrent arcs, balancing categories (family + community/maritime)
	while running_count < MAX_CONCURRENT_ARCS:
		var next_id: String = _pick_next_locked_arc(running_categories)
		if next_id.is_empty():
			break
		var st: Dictionary = _arc_states[next_id] as Dictionary
		st["status"] = "active"
		st["chapter_idx"] = 0
		st["unlock_day"] = cur_day
		running_count += 1
		var cat: String = str((_arc_by_id[next_id] as Dictionary).get("category", ""))
		running_categories[cat] = int(running_categories.get(cat, 0)) + 1
		story_arc_updated.emit(next_id, _build_arc_summary(next_id))


func _pick_next_locked_arc(running_categories: Dictionary) -> String:
	var preferred_order: PackedStringArray = ["family", "community", "maritime"]
	for cat: String in preferred_order:
		if int(running_categories.get(cat, 0)) > 0:
			continue
		for arc: Dictionary in _STORY_DATA.STORY_ARCS:
			if str(arc.get("category", "")) != cat:
				continue
			var aid: String = str(arc.get("id", ""))
			var st: Dictionary = _arc_states.get(aid, {}) as Dictionary
			if str(st.get("status", "locked")) == "locked":
				return aid

	for arc: Dictionary in _STORY_DATA.STORY_ARCS:
		var aid: String = str(arc.get("id", ""))
		var st: Dictionary = _arc_states.get(aid, {}) as Dictionary
		if str(st.get("status", "locked")) == "locked":
			return aid
	return ""


func _build_morning_bulletin_dict(cur_day: int, new_inbox_titles: Array[String]) -> Dictionary:
	var cal: Dictionary = _get_calendar_date(cur_day)
	var season: Dictionary = _get_season_info(cur_day)
	var holiday: Dictionary = _get_holiday_for_day(cur_day)
	var upcoming: Array[Dictionary] = _get_upcoming_holidays(3, cur_day)
	var active_titles: Array[String] = []
	for arc_sum: Dictionary in get_active_story_arcs():
		if bool(arc_sum.get("ready_today", false)):
			active_titles.append(str(arc_sum.get("title", "")))

	var theme_title: String = str(_today_theme.get("title", "Ngày mới trên Đảo Trường Sa Lớn"))
	var headline: String = theme_title
	if not holiday.is_empty():
		var h_title: String = str(holiday.get("title", ""))
		if not h_title.is_empty():
			headline = "%s | %s" % [h_title, theme_title]

	return {
		"day_count": cur_day,
		"date_full": str(cal.get("display_full", "Ngày %d" % cur_day)),
		"date_short": str(cal.get("display_short", "Ngày %d" % cur_day)),
		"is_weekend": _is_weekend(cur_day),
		"season": season.duplicate(true),
		"holiday": holiday.duplicate(true),
		"upcoming_holidays": upcoming,
		"theme": _today_theme.duplicate(true),
		"weather_label": _get_weather_label_vi(),
		"unread_inbox_count": get_unread_inbox_count(),
		"new_inbox_titles": new_inbox_titles.duplicate(),
		"active_arc_titles": active_titles,
		"headline": headline,
		"dismissed": (_bulletin_dismissed_day == cur_day),
	}


# ==============================================================================
# PUBLIC API: MORNING BULLETIN & TODAY THEME
# ==============================================================================
func get_today_theme() -> Dictionary:
	if _today_theme.is_empty():
		refresh_daily_state(true)
	return _today_theme.duplicate(true)


func get_morning_bulletin() -> Dictionary:
	var cur_day: int = _get_current_day()
	if _morning_bulletin.is_empty() or int(_morning_bulletin.get("day_count", 0)) != cur_day:
		refresh_daily_state(true)
	var out: Dictionary = _morning_bulletin.duplicate(true)
	out["unread_inbox_count"] = get_unread_inbox_count()
	out["dismissed"] = (_bulletin_dismissed_day == cur_day)
	out["weather_label"] = _get_weather_label_vi()
	return out


func dismiss_morning_bulletin() -> void:
	var cur_day: int = _get_current_day()
	_bulletin_dismissed_day = cur_day
	if not _morning_bulletin.is_empty():
		_morning_bulletin["dismissed"] = true


# ==============================================================================
# PUBLIC API: COMMAND INBOX & DIRECT 3D NPC MEETINGS
# ==============================================================================
func _hydrate_inbox_entry(entry: Dictionary) -> Dictionary:
	var iid: String = str(entry.get("id", ""))
	var st: String = str(entry.get("status", "unread"))
	if _inbox_by_id.has(iid):
		var base: Dictionary = (_inbox_by_id[iid] as Dictionary).duplicate(true)
		base["day_received"] = int(entry.get("day_received", 1))
		base["status"] = st
		base["is_unread"] = (st == "unread")
		base["awaiting_meeting"] = (st == "awaiting_meeting")
		base["action_taken"] = str(entry.get("action_taken", ""))
		base["resolved_day"] = int(entry.get("resolved_day", 0))
		base["result_text"] = str(entry.get("result_text", ""))
		return base
	if bool(entry.get("_custom", false)):
		var custom_out: Dictionary = entry.duplicate(true)
		custom_out.erase("_custom")
		custom_out["status"] = st
		custom_out["is_unread"] = (st == "unread")
		custom_out["awaiting_meeting"] = (st == "awaiting_meeting")
		return custom_out
	return {}


func get_inbox_items(include_resolved: bool = false) -> Array[Dictionary]:
	if _last_refreshed_day <= 0:
		refresh_daily_state(true)
	var out: Array[Dictionary] = []
	for entry: Dictionary in _inbox_entries:
		var st: String = str(entry.get("status", "unread"))
		if not include_resolved and st == "resolved":
			continue
		var full: Dictionary = _hydrate_inbox_entry(entry)
		if not full.is_empty():
			out.append(full)
	return out


func get_daily_inbox(include_resolved: bool = false) -> Array[Dictionary]:
	return get_inbox_items(include_resolved)


func get_unread_inbox_count() -> int:
	var cnt: int = 0
	for entry: Dictionary in _inbox_entries:
		if str(entry.get("status", "unread")) == "unread":
			cnt += 1
	return cnt


func get_inbox_item(item_id: String) -> Dictionary:
	var clean_id: String = item_id.strip_edges()
	if clean_id.is_empty():
		return {}
	for entry: Dictionary in _inbox_entries:
		if str(entry.get("id", "")) == clean_id:
			return _hydrate_inbox_entry(entry)
	return {}


func _schedule_followup_if_any(base: Dictionary, cur_day: int) -> void:
	var fid: String = str(base.get("followup_id", "")).strip_edges()
	if fid.is_empty() or not _inbox_by_id.has(fid):
		return
	for existing: Dictionary in _pending_followups:
		if str(existing.get("id", "")) == fid:
			return
	var delay: int = clampi(int(base.get("followup_delay_days", 2)), 1, 3)
	_pending_followups.append({
		"id": fid,
		"due_day": cur_day + delay,
	})


func resolve_inbox_item(item_id: String, action: String) -> Dictionary:
	var clean_id: String = item_id.strip_edges()
	var clean_act: String = action.strip_edges().to_lower()
	if clean_id.is_empty():
		return {"ok": false, "reason": "invalid_id"}

	var target_entry: Dictionary = {}
	var found: bool = false
	for entry: Dictionary in _inbox_entries:
		if str(entry.get("id", "")) == clean_id:
			target_entry = entry
			found = true
			break
	var is_custom_item: bool = found and not _inbox_by_id.has(clean_id) and bool(target_entry.get("_custom", false))
	if not found or (not _inbox_by_id.has(clean_id) and not is_custom_item):
		return {"ok": false, "reason": "not_found", "item_id": clean_id}

	var cur_status: String = str(target_entry.get("status", "unread"))
	if cur_status == "resolved":
		return {"ok": false, "reason": "already_resolved", "item_id": clean_id}

	var base: Dictionary = target_entry if is_custom_item else (_inbox_by_id[clean_id] as Dictionary)
	var cur_day: int = _get_current_day()
	var npc_id: String = str(base.get("npc_id", ""))
	var sender_name: String = str(base.get("sender_name", ""))
	var title: String = str(base.get("title", ""))
	var base_prestige: float = float(base.get("prestige_approve", 2.0))
	var base_morale: float = float(base.get("morale_approve", 2.0))
	var base_rapport: float = float(base.get("rapport_npc", 3.0))

	if clean_act == "meet_npc":
		target_entry["status"] = "awaiting_meeting"
		target_entry["action_taken"] = "meet_npc"
		var meet_note: String = str(base.get("meet_prompt", "Gặp trực tiếp %s trên đảo để trao đổi." % sender_name))
		target_entry["result_text"] = meet_note
		var meet_res: Dictionary = {
			"ok": true,
			"item_id": clean_id,
			"action": "meet_npc",
			"status": "awaiting_meeting",
			"npc_id": npc_id,
			"sender_name": sender_name,
			"title": title,
			"meet_prompt": meet_note,
			"result_text": meet_note,
			"prestige_delta": 0.0,
			"morale_delta": 0.0,
			"rapport_delta": 0.0,
		}
		add_command_log("inbox", "Hẹn gặp trực tiếp %s: %s." % [sender_name, title], false)
		inbox_item_resolved.emit(clean_id, "meet_npc", meet_res.duplicate(true))
		_emit_inbox_updated()
		return meet_res

	var prestige_gain: float = 0.0
	var morale_gain: float = 0.0
	var rapport_gain: float = 0.0
	var res_text: String = ""

	match clean_act:
		"approve":
			prestige_gain = base_prestige
			morale_gain = base_morale
			rapport_gain = base_rapport
			res_text = str(base.get("approve_result", "Đã phê duyệt và triển khai."))
			_schedule_followup_if_any(base, cur_day)
		"delegate":
			prestige_gain = maxf(1.0, snappedf(base_prestige * 0.6, 0.5))
			morale_gain = maxf(1.0, snappedf(base_morale * 0.6, 0.5))
			rapport_gain = maxf(1.0, snappedf(base_rapport * 0.5, 0.5))
			res_text = str(base.get("delegate_result", "Đã bàn giao đơn vị phụ trách xử lý."))
		"read":
			prestige_gain = 0.5
			morale_gain = maxf(1.0, snappedf(base_morale * 0.5, 0.5))
			rapport_gain = maxf(1.0, snappedf(base_rapport * 0.5, 0.5))
			res_text = str(base.get("approve_result", "Đã đọc và ghi nhận nội dung."))
			if str(base.get("kind", "")) == "dossier":
				_schedule_followup_if_any(base, cur_day)
		_:
			return {"ok": false, "reason": "unknown_action", "item_id": clean_id, "action": clean_act}

	target_entry["status"] = "resolved"
	target_entry["action_taken"] = clean_act
	target_entry["resolved_day"] = cur_day
	target_entry["result_text"] = res_text

	_apply_stat_rewards(prestige_gain, morale_gain, 0.0, 0.0)
	_add_npc_rapport(npc_id, rapport_gain)
	increment_career_stat("inbox_resolved", 1)
	record_day_highlight("inbox", "Xử lý công văn/thư: %s (%s)." % [title, sender_name])
	add_command_log("inbox", "%s -> %s" % [title, res_text], false)

	var result: Dictionary = {
		"ok": true,
		"item_id": clean_id,
		"action": clean_act,
		"status": "resolved",
		"npc_id": npc_id,
		"sender_name": sender_name,
		"title": title,
		"result_text": res_text,
		"prestige_delta": prestige_gain,
		"morale_delta": morale_gain,
		"rapport_delta": rapport_gain,
	}
	inbox_item_resolved.emit(clean_id, clean_act, result.duplicate(true))
	_emit_inbox_updated()
	return result


func try_complete_npc_meeting_for_inbox(npc_id: String) -> Dictionary:
	var clean_npc: String = npc_id.strip_edges()
	if clean_npc.is_empty():
		return {}

	var matched_entry: Dictionary = {}
	var matched_base: Dictionary = {}
	for entry: Dictionary in _inbox_entries:
		if str(entry.get("status", "")) != "awaiting_meeting":
			continue
		var iid: String = str(entry.get("id", ""))
		var base: Dictionary = _inbox_by_id.get(iid, {}) as Dictionary
		if str(base.get("npc_id", "")) == clean_npc:
			matched_entry = entry
			matched_base = base
			break

	if matched_entry.is_empty() or matched_base.is_empty():
		return {}

	var cur_day: int = _get_current_day()
	var item_id: String = str(matched_entry.get("id", ""))
	var sender_name: String = str(matched_base.get("sender_name", ""))
	var title: String = str(matched_base.get("title", ""))
	var dialogue: String = str(matched_base.get("meet_dialogue", "Báo cáo Thủ trưởng, chúng tôi đã nắm rõ chỉ đạo trực tiếp ạ!"))
	var res_text: String = str(matched_base.get("approve_result", "Đã trao đổi trực tiếp và triển khai gọn gàng."))
	var prestige_gain: float = float(matched_base.get("prestige_approve", 2.0)) + 1.0
	var morale_gain: float = float(matched_base.get("morale_approve", 2.0)) + 1.0
	var rapport_gain: float = float(matched_base.get("rapport_npc", 3.5)) * 2.0

	matched_entry["status"] = "resolved"
	matched_entry["action_taken"] = "meet_npc_done"
	matched_entry["resolved_day"] = cur_day
	matched_entry["result_text"] = res_text

	_schedule_followup_if_any(matched_base, cur_day)
	_apply_stat_rewards(prestige_gain, morale_gain, 0.0, 0.0)
	_add_npc_rapport(clean_npc, rapport_gain)
	increment_career_stat("inbox_resolved", 1)
	increment_career_stat("npc_meetings", 1)
	record_day_highlight("meeting", "Gặp trực tiếp %s giải quyết: %s." % [sender_name, title])
	add_command_log("inbox", "Gặp trực tiếp %s (2x Gắn bó): %s." % [sender_name, title], false)

	var out: Dictionary = {
		"completed": true,
		"ok": true,
		"item_id": item_id,
		"npc_id": clean_npc,
		"speaker": sender_name,
		"sender_name": sender_name,
		"title": title,
		"dialogue": dialogue,
		"result_text": res_text,
		"prestige_bonus": prestige_gain,
		"morale_bonus": morale_gain,
		"rapport_bonus": rapport_gain,
	}
	inbox_item_resolved.emit(item_id, "meet_npc_done", out.duplicate(true))
	_emit_inbox_updated()
	return out


# ==============================================================================
# PUBLIC API: MULTI-DAY STORY ARCS (ZERO FAILURE DEADLINES)
# ==============================================================================
func _build_arc_summary(arc_id: String) -> Dictionary:
	if not _arc_by_id.has(arc_id):
		return {}
	var arc: Dictionary = _arc_by_id[arc_id] as Dictionary
	var st: Dictionary = _arc_states.get(arc_id, {
		"status": "locked",
		"chapter_idx": 0,
		"unlock_day": 0,
		"choices_made": [],
		"last_outcome": "",
		"completed_day": 0,
	}) as Dictionary
	var chapters: Array = arc.get("chapters", []) as Array
	var ch_idx: int = clampi(int(st.get("chapter_idx", 0)), 0, maxi(0, chapters.size()))
	var status_s: String = str(st.get("status", "locked"))
	var cur_day: int = _get_current_day()
	var unlock_day: int = int(st.get("unlock_day", 0))
	if status_s == "waiting" and cur_day >= unlock_day:
		status_s = "active"
		st["status"] = "active"
	var ready_today: bool = (status_s == "active" and ch_idx < chapters.size())
	var days_remaining: int = maxi(0, unlock_day - cur_day) if status_s == "waiting" else 0
	var cur_ch_title: String = ""
	if ch_idx >= 0 and ch_idx < chapters.size():
		cur_ch_title = str((chapters[ch_idx] as Dictionary).get("title", ""))

	return {
		"id": arc_id,
		"category": str(arc.get("category", "community")),
		"title": str(arc.get("title", "")),
		"summary": str(arc.get("summary", "")),
		"key_npcs": (arc.get("key_npcs", []) as Array).duplicate(),
		"linked_op_id": str(arc.get("linked_op_id", "")),
		"status": status_s,
		"completed": (status_s == "completed"),
		"ready_today": ready_today,
		"chapter_idx": ch_idx,
		"chapter_count": chapters.size(),
		"current_chapter_title": cur_ch_title,
		"unlock_day": unlock_day,
		"days_remaining": days_remaining,
		"choices_made": (st.get("choices_made", []) as Array).duplicate(),
		"last_outcome": str(st.get("last_outcome", "")),
		"completed_day": int(st.get("completed_day", 0)),
	}


func get_story_arc_state(arc_id: String) -> Dictionary:
	var clean_id: String = arc_id.strip_edges()
	if clean_id.is_empty():
		return {}
	if _last_refreshed_day <= 0:
		refresh_daily_state(true)
	return _build_arc_summary(clean_id)


func get_active_story_arcs() -> Array[Dictionary]:
	if _last_refreshed_day <= 0:
		refresh_daily_state(true)
	var out: Array[Dictionary] = []
	for arc: Dictionary in _STORY_DATA.STORY_ARCS:
		var aid: String = str(arc.get("id", ""))
		var sum: Dictionary = _build_arc_summary(aid)
		var st_s: String = str(sum.get("status", "locked"))
		if st_s == "active" or st_s == "waiting":
			if bool(sum.get("ready_today", false)):
				sum["current_chapter"] = get_story_arc_current_chapter(aid)
			out.append(sum)
	return out


func get_all_story_arc_summaries() -> Array[Dictionary]:
	if _last_refreshed_day <= 0:
		refresh_daily_state(true)
	var out: Array[Dictionary] = []
	for arc: Dictionary in _STORY_DATA.STORY_ARCS:
		var aid: String = str(arc.get("id", ""))
		var sum: Dictionary = _build_arc_summary(aid)
		if not sum.is_empty():
			out.append(sum)
	return out


func get_story_arc_current_chapter(arc_id: String) -> Dictionary:
	var clean_id: String = arc_id.strip_edges()
	if not _arc_by_id.has(clean_id):
		return {}
	var sum: Dictionary = _build_arc_summary(clean_id)
	var status_s: String = str(sum.get("status", "locked"))
	if status_s == "completed" or status_s == "locked":
		return {}
	var arc: Dictionary = _arc_by_id[clean_id] as Dictionary
	var chapters: Array = arc.get("chapters", []) as Array
	var ch_idx: int = int(sum.get("chapter_idx", 0))
	if ch_idx < 0 or ch_idx >= chapters.size():
		return {}
	var ch: Dictionary = (chapters[ch_idx] as Dictionary).duplicate(true)
	ch["arc_id"] = clean_id
	ch["arc_title"] = str(arc.get("title", ""))
	ch["category"] = str(arc.get("category", ""))
	ch["linked_op_id"] = str(arc.get("linked_op_id", ""))
	ch["status"] = status_s
	ch["ready_today"] = bool(sum.get("ready_today", false))
	ch["unlock_day"] = int(sum.get("unlock_day", 0))
	ch["chapter_idx"] = ch_idx
	ch["chapter_count"] = chapters.size()
	return ch


func advance_story_arc_choice(arc_id: String, choice_idx: int) -> Dictionary:
	var clean_id: String = arc_id.strip_edges()
	if not _arc_by_id.has(clean_id):
		return {"ok": false, "reason": "unknown_arc", "arc_id": clean_id}
	var st: Dictionary = _arc_states.get(clean_id, {}) as Dictionary
	var cur_day: int = _get_current_day()
	var status_s: String = str(st.get("status", "locked"))
	if status_s == "waiting" and cur_day >= int(st.get("unlock_day", 0)):
		status_s = "active"
		st["status"] = "active"
	if status_s != "active":
		return {
			"ok": false,
			"reason": "not_ready",
			"arc_id": clean_id,
			"status": status_s,
			"unlock_day": int(st.get("unlock_day", 0)),
		}

	var arc: Dictionary = _arc_by_id[clean_id] as Dictionary
	var chapters: Array = arc.get("chapters", []) as Array
	var ch_idx: int = int(st.get("chapter_idx", 0))
	if ch_idx < 0 or ch_idx >= chapters.size():
		return {"ok": false, "reason": "no_chapter", "arc_id": clean_id}

	var ch: Dictionary = chapters[ch_idx] as Dictionary
	var choices: Array = ch.get("choices", []) as Array
	if choices.is_empty():
		return {"ok": false, "reason": "no_choices", "arc_id": clean_id}
	var safe_idx: int = clampi(choice_idx, 0, choices.size() - 1)
	var chosen: Dictionary = choices[safe_idx] as Dictionary

	var prestige_g: float = float(chosen.get("prestige", 1.5))
	var bond_g: float = float(chosen.get("family_bond", 0.0))
	var rapport_g: float = float(chosen.get("rapport", 4.0))
	var outcome_text: String = str(chosen.get("outcome_text", ""))
	var branch_tag: String = str(chosen.get("branch_tag", ""))
	var trigger_op_id: String = str(chosen.get("trigger_op_id", "")).strip_edges()
	var rumor_text: String = str(chosen.get("rumor_text", "")).strip_edges()
	var speaker_npc: String = str(ch.get("npc_id", ""))

	_apply_stat_rewards(prestige_g, 1.5, bond_g, 0.0)
	_add_npc_rapport(speaker_npc, rapport_g)
	if not rumor_text.is_empty():
		var rumor_targets: PackedStringArray = SOCIAL_HUB_NPCS.duplicate()
		if not speaker_npc.is_empty() and not rumor_targets.has(speaker_npc):
			rumor_targets.append(speaker_npc)
		_inject_rumor_to_social_memory("story_" + clean_id + "_" + str(ch_idx), rumor_text, rumor_targets)

	var triggered_op_started: bool = false
	if not trigger_op_id.is_empty():
		var po: Node = _get_phys_ops()
		if po != null and po.has_method("start_operation"):
			po.call("start_operation", trigger_op_id, true, "command")
			triggered_op_started = true

	var made: Array = st.get("choices_made", []) as Array
	if not branch_tag.is_empty():
		made.append(branch_tag)
	st["choices_made"] = made
	st["last_outcome"] = outcome_text

	var next_idx: int = ch_idx + 1
	var is_completed: bool = (next_idx >= chapters.size())
	var next_unlock_day: int = cur_day
	if is_completed:
		st["status"] = "completed"
		st["chapter_idx"] = chapters.size()
		st["completed_day"] = cur_day
		increment_career_stat("arcs_completed", 1)
		record_day_highlight("story", "Hoàn thành câu chuyện: %s." % str(arc.get("title", clean_id)))
		add_command_log("story", "Hoàn thành chuỗi câu chuyện: %s." % str(arc.get("title", clean_id)), true)
	else:
		st["chapter_idx"] = next_idx
		var next_ch: Dictionary = chapters[next_idx] as Dictionary
		var wait_d: int = clampi(int(next_ch.get("wait_days", 1)), 0, 2)
		next_unlock_day = cur_day + wait_d
		st["unlock_day"] = next_unlock_day
		st["status"] = "active" if wait_d <= 0 else "waiting"
		record_day_highlight("story", "%s - %s" % [str(arc.get("title", clean_id)), str(ch.get("title", ""))])
		add_command_log("story", "Câu chuyện %s: %s" % [str(arc.get("title", clean_id)), outcome_text], false)

	var updated_summary: Dictionary = _build_arc_summary(clean_id)
	story_arc_updated.emit(clean_id, updated_summary)
	var arc_title_s: String = str(arc.get("title", clean_id))
	if is_completed:
		life_toast_requested.emit("[TRUYỆN] Hoàn thành chuỗi câu chuyện: %s!" % arc_title_s, 4.5, "story", "story")
	elif not outcome_text.is_empty():
		life_toast_requested.emit("[TRUYỆN] %s: %s" % [arc_title_s, _trim_text(outcome_text, 96)], 4.2, "story", "story")

	return {
		"ok": true,
		"arc_id": clean_id,
		"completed": is_completed,
		"outcome_text": outcome_text,
		"branch_tag": branch_tag,
		"prestige": prestige_g,
		"family_bond": bond_g,
		"rapport": rapport_g,
		"trigger_op_id": trigger_op_id,
		"triggered_op_id": trigger_op_id,
		"triggered_op_started": triggered_op_started,
		"next_chapter_idx": int(st.get("chapter_idx", 0)),
		"next_unlock_day": next_unlock_day,
		"status": str(st.get("status", "active")),
	}


func notify_story_world_event(event_tag: String, payload: Dictionary = {}) -> void:
	var clean_tag: String = event_tag.strip_edges().to_lower()
	if clean_tag.is_empty():
		return
	var cur_day: int = _get_current_day()

	if clean_tag == "fish_caught":
		_today_fish_caught_count += maxi(1, int(payload.get("count", 1)))
		return

	if clean_tag.begins_with("op_done_"):
		var op_id: String = clean_tag.trim_prefix("op_done_")
		var op_title: String = str(payload.get("title", op_id))
		_today_completed_ops.insert(0, {
			"op_id": op_id,
			"title": op_title,
			"day": cur_day,
		})
		while _today_completed_ops.size() > 8:
			_today_completed_ops.pop_back()

		# Immediately unlock any waiting story arc linked to this completed 3D operation
		for arc: Dictionary in _STORY_DATA.STORY_ARCS:
			if str(arc.get("linked_op_id", "")) != op_id:
				continue
			var aid: String = str(arc.get("id", ""))
			var st: Dictionary = _arc_states.get(aid, {}) as Dictionary
			if str(st.get("status", "")) == "waiting":
				st["status"] = "active"
				st["unlock_day"] = cur_day
				story_arc_updated.emit(aid, _build_arc_summary(aid))
				var unlocked_arc_title: String = str(arc.get("title", aid))
				add_command_log("story", "Chiến dịch %s hoàn tất -> mở tiếp chương mới câu chuyện %s." % [op_title, unlocked_arc_title], true)
				life_toast_requested.emit("[TRUYỆN] Mở chương mới: %s." % unlocked_arc_title, 4.0, "story", "story")
		return

	if clean_tag == "oil_blowout_resolved" or clean_tag == "oil_export_done":
		if clean_tag == "oil_export_done":
			record_day_highlight("oil_gas", "Tàu PVTrans Trường Sa hoàn thành xuất dầu an toàn từ phao FSO.")
		else:
			record_day_highlight("oil_gas", "Khống chế thành công sự cố áp suất Giàn ĐẠI HÙNG-TS ngoài khơi.")
		var rig_st: Dictionary = _arc_states.get("arc_rig_valve", {}) as Dictionary
		if str(rig_st.get("status", "")) == "waiting":
			rig_st["status"] = "active"
			rig_st["unlock_day"] = cur_day
			var rig_sum: Dictionary = _build_arc_summary("arc_rig_valve")
			story_arc_updated.emit("arc_rig_valve", rig_sum)
			var rig_title: String = str(rig_sum.get("title", "Giàn ĐẠI HÙNG-TS"))
			add_command_log("story", "Tiến triển Dầu khí ngoài khơi -> mở tiếp chương mới: %s." % rig_title, true)
			life_toast_requested.emit("[TRUYỆN] Mở chương mới: %s." % rig_title, 4.0, "story", "story")


# ==============================================================================
# PUBLIC API: INTERACTIVE FAMILY DINNER, HOME STUDY & EVENING SOFA TEA
# ==============================================================================
func _get_today_completed_op_title() -> String:
	var cur_day: int = _get_current_day()
	for rec: Dictionary in _today_completed_ops:
		if int(rec.get("day", cur_day)) == cur_day:
			var t: String = str(rec.get("title", "")).strip_edges()
			if not t.is_empty():
				return t
	var po: Node = _get_phys_ops()
	if po != null and po.has_method("get_recent_completed_ops"):
		var rec_v: Variant = po.call("get_recent_completed_ops", 3)
		if rec_v is Array:
			for raw: Variant in (rec_v as Array):
				if raw is Dictionary:
					var d: Dictionary = raw as Dictionary
					if int(d.get("day", -1)) == cur_day:
						var t2: String = str(d.get("title", "")).strip_edges()
						if not t2.is_empty():
							return t2
	return ""


func _get_today_fish_count() -> int:
	var cnt: int = _today_fish_caught_count
	var le: Node = _get_life_events()
	if le != null:
		var bag_v: Variant = le.get("caught_fish_bag")
		if bag_v is Array:
			var cur_day: int = _get_current_day()
			var bag_today: int = 0
			for raw: Variant in (bag_v as Array):
				if raw is Dictionary and int((raw as Dictionary).get("day", -1)) == cur_day:
					bag_today += 1
			cnt = maxi(cnt, bag_today)
	return cnt


func _get_active_family_arc_title() -> String:
	for sum: Dictionary in get_active_story_arcs():
		if str(sum.get("category", "")) == "family":
			return str(sum.get("title", ""))
	return ""


func _select_dinner_template_with_context() -> Dictionary:
	var cur_day: int = _get_current_day()
	var holiday: Dictionary = _get_holiday_for_day(cur_day)
	var op_title: String = _get_today_completed_op_title()
	var weather: String = _get_weather()
	var fish_cnt: int = _get_today_fish_count()
	var fam_arc_title: String = _get_active_family_arc_title()
	var theme_title: String = str(get_today_theme().get("title", "Ngày mới bình yên"))

	var desired_tag: String = "peaceful"
	if not holiday.is_empty() and (bool(holiday.get("is_major", false)) or str(holiday.get("kind", "")).begins_with("family_")):
		desired_tag = "holiday"
	elif not op_title.is_empty():
		desired_tag = "completed_op"
	elif weather == "storm" or weather == "rain":
		desired_tag = "weather_storm"
	elif fish_cnt > 0:
		desired_tag = "caught_fish"
	elif not fam_arc_title.is_empty():
		desired_tag = "family_arc"

	var tpl: Dictionary = _CATALOG.DINNER_TOPIC_TEMPLATES[_CATALOG.DINNER_TOPIC_TEMPLATES.size() - 1].duplicate(true)
	for candidate: Dictionary in _CATALOG.DINNER_TOPIC_TEMPLATES:
		if str(candidate.get("context_tag", "")) == desired_tag:
			tpl = candidate.duplicate(true)
			break

	var holiday_title: String = str(holiday.get("title", "Ngày Lễ Đảo"))
	var replace_map: Dictionary = {
		"{holiday_title}": holiday_title,
		"{op_title}": op_title if not op_title.is_empty() else "Tuần tra Biển Đông",
		"{fish_count}": str(maxi(1, fish_cnt)),
		"{arc_title}": fam_arc_title if not fam_arc_title.is_empty() else "kế hoạch cuối tuần của gia đình",
		"{theme_title}": theme_title,
	}
	for k: String in ["title", "opening_line", "kids_line"]:
		var txt: String = str(tpl.get(k, ""))
		for token: String in replace_map.keys():
			txt = txt.replace(token, str(replace_map[token]))
		tpl[k] = txt

	var reward_avail: bool = (_last_dinner_reward_day != cur_day)
	tpl["day_count"] = cur_day
	tpl["reward_available"] = reward_avail
	tpl["already_done_today"] = not reward_avail
	return tpl


func get_interactive_dinner_script() -> Dictionary:
	return _select_dinner_template_with_context()


func submit_dinner_choice(choice_key: Variant) -> Dictionary:
	var script: Dictionary = _select_dinner_template_with_context()
	var options: Array = script.get("options", []) as Array
	if options.is_empty():
		return {"ok": false, "reason": "no_options"}

	var picked: Dictionary = options[0] as Dictionary
	var matched: bool = false
	if choice_key is int or choice_key is float:
		var num_idx: int = clampi(int(choice_key), 0, options.size() - 1)
		picked = options[num_idx] as Dictionary
		matched = true
	else:
		var clean_key: String = str(choice_key).strip_edges().to_lower()
		for opt_v: Variant in options:
			if opt_v is Dictionary:
				var opt: Dictionary = opt_v as Dictionary
				if str(opt.get("key", "")).to_lower() == clean_key:
					picked = opt
					matched = true
					break
		if not matched and clean_key.is_valid_int():
			var str_idx: int = clampi(int(clean_key), 0, options.size() - 1)
			picked = options[str_idx] as Dictionary
			matched = true

	var cur_day: int = _get_current_day()
	var reward_applied: bool = (_last_dinner_reward_day != cur_day)
	var bond_g: float = 0.0
	var morale_g: float = 0.0
	var prestige_g: float = 0.0
	if reward_applied:
		_last_dinner_reward_day = cur_day
		bond_g = float(picked.get("bond_delta", 4.5))
		morale_g = float(picked.get("morale_delta", 2.5))
		prestige_g = float(picked.get("prestige_delta", 0.5))
		_apply_stat_rewards(prestige_g, morale_g, bond_g, 8.0)
		_add_npc_rapport("fam_wife", 3.0)
		_add_npc_rapport("fam_son", 2.5)
		_add_npc_rapport("fam_daughter", 2.5)
		increment_career_stat("family_moments", 1)
		record_day_highlight("family", "Quây quần Bữa Cơm Gia Đình: %s." % str(script.get("title", "Bữa cơm tối")))
		add_command_log("family", "Bữa cơm gia đình ấm áp cùng Phương Anh, Quốc Minh và Minh Anh.", false)

	return {
		"ok": true,
		"topic_id": str(script.get("id", "")),
		"choice_key": str(picked.get("key", "approve")),
		"father_line": str(picked.get("father_line", "")),
		"family_reply_speaker": str(picked.get("family_reply_speaker", "Phương Anh")),
		"family_reply_line": str(picked.get("family_reply_line", "")),
		"reward_applied": reward_applied,
		"bond_delta": bond_g,
		"morale_delta": morale_g,
		"prestige_delta": prestige_g,
	}


func get_home_study_prompt() -> Dictionary:
	var cur_day: int = _get_current_day()
	var count: int = _CATALOG.HOME_STUDY_SESSIONS.size()
	var idx: int = (cur_day - 1) % maxi(1, count)
	var session: Dictionary = _CATALOG.HOME_STUDY_SESSIONS[idx].duplicate(true)
	var reward_avail: bool = (_last_study_reward_day != cur_day)
	session["day_count"] = cur_day
	session["session_index"] = idx
	session["reward_available"] = reward_avail
	session["already_done_today"] = not reward_avail
	var qm_state: Dictionary = _arc_states.get("arc_qm_exam", {}) as Dictionary
	if str(qm_state.get("status", "")) == "active" or str(qm_state.get("status", "")) == "waiting":
		session["context_note"] = "Quốc Minh đang tích cực chuẩn bị cho kỳ thi Học sinh giỏi cụm hải đảo."
	else:
		session["context_note"] = "Buổi kèm bài buổi tối giúp hai con thêm tự tin trên lớp."
	return session


func complete_home_study_session(choice_idx: int = 0) -> Dictionary:
	var session: Dictionary = get_home_study_prompt()
	var options: Array = session.get("options", []) as Array
	if options.is_empty():
		return {"ok": false, "reason": "no_options"}
	var safe_idx: int = clampi(choice_idx, 0, options.size() - 1)
	var picked: Dictionary = options[safe_idx] as Dictionary
	var cur_day: int = _get_current_day()
	var reward_applied: bool = (_last_study_reward_day != cur_day)
	var bond_g: float = 0.0
	var morale_g: float = 0.0

	if reward_applied:
		_last_study_reward_day = cur_day
		bond_g = float(picked.get("bond_delta", 4.5))
		morale_g = float(picked.get("morale_delta", 2.0))
		_apply_stat_rewards(0.5, morale_g, bond_g, 0.0)
		_add_npc_rapport("fam_son", 3.5)
		_add_npc_rapport("fam_daughter", 3.5)
		increment_career_stat("family_moments", 1)
		record_day_highlight("family", "Kèm Quốc Minh và Minh Anh học bài: %s." % str(session.get("title", "Học bài tối")))
		add_command_log("family", "Kèm hai con học môn %s tại Nhà Công Vụ." % str(session.get("subject", "Học tập")), false)

	return {
		"ok": true,
		"session_id": str(session.get("id", "")),
		"subject": str(session.get("subject", "")),
		"choice_idx": safe_idx,
		"father_line": str(picked.get("father_line", "")),
		"child_reply": str(picked.get("child_reply", "")),
		"reward_applied": reward_applied,
		"bond_delta": bond_g,
		"morale_delta": morale_g,
	}


func get_home_tea_prompt() -> Dictionary:
	var cur_day: int = _get_current_day()
	var count: int = _CATALOG.HOME_TEA_SESSIONS.size()
	var idx: int = (cur_day + 2) % maxi(1, count)
	var session: Dictionary = _CATALOG.HOME_TEA_SESSIONS[idx].duplicate(true)
	var reward_avail: bool = (_last_tea_reward_day != cur_day)
	session["day_count"] = cur_day
	session["session_index"] = idx
	session["reward_available"] = reward_avail
	session["already_done_today"] = not reward_avail
	var holiday: Dictionary = _get_holiday_for_day(cur_day)
	if not holiday.is_empty():
		session["context_note"] = "Tối nay càng thêm ý nghĩa nhân dịp %s." % str(holiday.get("title", "ngày lễ đặc biệt"))
	else:
		session["context_note"] = "Khung cảnh yên bình cuối ngày: %s." % str(get_today_theme().get("title", "Đêm Trường Sa"))
	return session


func complete_home_tea_session(choice_idx: int = 0) -> Dictionary:
	var session: Dictionary = get_home_tea_prompt()
	var options: Array = session.get("options", []) as Array
	if options.is_empty():
		return {"ok": false, "reason": "no_options"}
	var safe_idx: int = clampi(choice_idx, 0, options.size() - 1)
	var picked: Dictionary = options[safe_idx] as Dictionary
	var cur_day: int = _get_current_day()
	var reward_applied: bool = (_last_tea_reward_day != cur_day)
	var bond_g: float = 0.0
	var prestige_g: float = 0.0
	var stamina_g: float = 0.0

	if reward_applied:
		_last_tea_reward_day = cur_day
		bond_g = float(picked.get("bond_delta", 5.0))
		prestige_g = float(picked.get("prestige_delta", 1.0))
		stamina_g = float(picked.get("stamina_delta", 12.0))
		_apply_stat_rewards(prestige_g, 2.0, bond_g, stamina_g)
		_add_npc_rapport("fam_wife", 4.0)
		increment_career_stat("family_moments", 1)
		record_day_highlight("family", "Uống trà sen và tâm sự buổi tối cùng Phương Anh.")
		add_command_log("family", "Thư giãn bên ấm trà sen cùng Phương Anh tại phòng khách.", false)

	return {
		"ok": true,
		"session_id": str(session.get("id", "")),
		"choice_idx": safe_idx,
		"father_line": str(picked.get("father_line", "")),
		"wife_reply": str(picked.get("wife_reply", "")),
		"reward_applied": reward_applied,
		"bond_delta": bond_g,
		"prestige_delta": prestige_g,
		"stamina_delta": stamina_g,
	}


# ==============================================================================
# PUBLIC API: FAMILY OUTING (WEEKEND / BIRTHDAY / ANNIVERSARY)
# ==============================================================================
func can_start_family_outing() -> Dictionary:
	var cur_day: int = _get_current_day()
	var weekend: bool = _is_weekend(cur_day)
	var holiday: Dictionary = _get_holiday_for_day(cur_day)
	var h_kind: String = str(holiday.get("kind", ""))
	var is_family_occasion: bool = (h_kind == "family_birthday" or h_kind == "family_anniversary" or h_kind == "festival")

	if not weekend and not is_family_occasion:
		return {
			"allowed": false,
			"reason": "Chỉ mở dạo chơi gia đình vào cuối tuần (Thứ 7, Chủ Nhật) hoặc dịp sinh nhật, kỷ niệm gia đình.",
		}

	var hr: float = _get_time_of_day()
	if hr < 7.0 or hr > 17.5:
		return {
			"allowed": false,
			"reason": "Khung giờ thích hợp để đưa cả nhà đi dạo quanh đảo là từ 07:00 đến 17:30.",
		}

	var weather: String = _get_weather()
	var beaufort: int = _get_wind_beaufort()
	if weather == "storm" or beaufort >= 8:
		return {
			"allowed": false,
			"reason": "Thời tiết đang có bão hoặc gió cấp %d trở lên, cả nhà nên ở trong nhà bảo đảm an toàn." % beaufort,
		}

	return {
		"allowed": true,
		"reason": "Trời đẹp và đang là ngày nghỉ, Phương Anh cùng hai con sẵn sàng đi dạo Trường Sa!",
	}


func is_family_outing_active() -> bool:
	return _family_outing_active


func set_family_outing_active(active: bool, reason: String = "") -> bool:
	var clean_reason: String = reason.strip_edges()
	var reason_key: String = clean_reason.to_lower()
	if active:
		var check: Dictionary = can_start_family_outing()
		if not bool(check.get("allowed", false)):
			if reason_key == "player" or reason_key == "manual" or reason_key == "ui":
				var deny_msg: String = str(check.get("reason", "Hiện chưa phù hợp để đưa cả nhà đi dạo."))
				life_toast_requested.emit("[GIA ĐÌNH] " + deny_msg, 4.0, "family", "family")
			return false
		if not _family_outing_active:
			_family_outing_active = true
			record_day_highlight("family", "Đưa Phương Anh, Quốc Minh và Minh Anh đi dạo quanh đảo Trường Sa.")
			add_command_log("family", "Bắt đầu chuyến dạo chơi gia đình cuối tuần trên Đảo Trường Sa Lớn.", false)
			family_outing_changed.emit(true)
			life_toast_requested.emit("[GIA ĐÌNH] Phương Anh, Quốc Minh và Minh Anh cùng đi dạo quanh đảo!", 4.2, "family", "family")
		return true

	if _family_outing_active:
		_family_outing_active = false
		if reason_key != "reset_new_game":
			var note: String = clean_reason
			if note.is_empty() or reason_key == "player" or reason_key == "manual" or reason_key == "ui":
				note = "Cả gia đình trở về Nhà Công Vụ sau chuyến dạo chơi vui vẻ."
			elif reason_key == "vehicle":
				note = "Cả gia đình tạm về Nhà Công Vụ khi Chỉ Huy Trưởng lên phương tiện."
			elif reason_key == "interior":
				note = "Cả gia đình tạm về Nhà Công Vụ khi Chỉ Huy Trưởng vào khu vực nội thất."
			elif reason_key == "evening" or reason_key == "late":
				note = "Trời đã ngả chiều, cả gia đình trở về Nhà Công Vụ chuẩn bị bữa cơm tối."
			add_command_log("family", note, false)
			life_toast_requested.emit("[GIA ĐÌNH] " + note, 3.8, "family", "family")
		family_outing_changed.emit(false)
	return true


# ==============================================================================
# PUBLIC API: HIGHLIGHTS, END-OF-DAY JOURNAL, COMMAND LOG & CAREER MILESTONES
# ==============================================================================
func record_day_highlight(category: String, text: String) -> void:
	var clean_text: String = text.strip_edges()
	if clean_text.is_empty():
		return
	var clean_cat: String = category.strip_edges().to_lower()
	if clean_cat.is_empty():
		clean_cat = "general"
	for existing: Dictionary in _today_highlights:
		if str(existing.get("text", "")) == clean_text:
			return
	_today_highlights.append({
		"category": clean_cat,
		"text": clean_text,
		"time": _get_time_string(),
	})
	while _today_highlights.size() > MAX_HIGHLIGHTS_PER_DAY:
		_today_highlights.remove_at(0)


func build_and_store_end_of_day_journal() -> Dictionary:
	var cur_day: int = _get_current_day()
	var use_prev_day: bool = (
		_today_highlights.is_empty()
		and _prev_day_number > 0
		and _prev_day_number == cur_day - 1
		and not _has_journal_for_day(_prev_day_number)
	)

	var target_day: int = _prev_day_number if use_prev_day else cur_day
	var src_highlights: Array[Dictionary] = _prev_day_highlights if use_prev_day else _today_highlights
	var theme_title: String = _prev_day_theme_title if use_prev_day else str(get_today_theme().get("title", "Một ngày bình yên"))
	var base_p: float = _prev_day_start_prestige if use_prev_day else _day_start_prestige
	var base_m: float = _prev_day_start_morale if use_prev_day else _day_start_morale
	var base_b: float = _prev_day_start_family_bond if use_prev_day else _day_start_family_bond

	var cal: Dictionary = _get_calendar_date(target_day)
	var highlights_out: Array[String] = []
	for h: Dictionary in src_highlights:
		if highlights_out.size() >= MAX_JOURNAL_HIGHLIGHTS:
			break
		var txt: String = str(h.get("text", "")).strip_edges()
		if not txt.is_empty():
			highlights_out.append(txt)

	if highlights_out.is_empty():
		highlights_out.append("Một ngày chỉ huy bình yên trên Đảo Trường Sa Lớn (%s)." % theme_title)

	var now_p: float = _get_stat_float("prestige", base_p)
	var now_m: float = _get_stat_float("morale", base_m)
	var now_b: float = _get_stat_float("family_bond", base_b)

	var tomorrow_day: int = target_day + 1
	var tom_cal: Dictionary = _get_calendar_date(tomorrow_day)
	var tom_season: Dictionary = _get_season_info(tomorrow_day)
	var tom_holiday: Dictionary = _get_holiday_for_day(tomorrow_day)
	var tomorrow_preview: String = "%s - %s" % [
		str(tom_cal.get("display_short", "Ngày %d" % tomorrow_day)),
		str(tom_season.get("weather_hint", tom_season.get("summary", "Biển êm nắng nhẹ"))),
	]
	if not tom_holiday.is_empty():
		tomorrow_preview = "%s | Dịp đặc biệt: %s" % [
			str(tom_cal.get("display_short", "Ngày %d" % tomorrow_day)),
			str(tom_holiday.get("title", "")),
		]

	var entry: Dictionary = {
		"day_count": target_day,
		"date_full": str(cal.get("display_full", "Ngày %d" % target_day)),
		"date_short": str(cal.get("display_short", "Ngày %d" % target_day)),
		"theme_title": theme_title,
		"highlights": highlights_out,
		"prestige_delta": snappedf(now_p - base_p, 0.1),
		"morale_delta": snappedf(now_m - base_m, 0.1),
		"family_bond_delta": snappedf(now_b - base_b, 0.1),
		"tomorrow_forecast": tomorrow_preview,
		"tomorrow_holiday_title": str(tom_holiday.get("title", "")),
	}

	# Upsert by day_count into circular buffer (max 15 days, newest first)
	var replaced: bool = false
	for i: int in range(_journals.size()):
		if int(_journals[i].get("day_count", -1)) == target_day:
			_journals[i] = entry
			replaced = true
			break
	if not replaced:
		_journals.insert(0, entry)
	while _journals.size() > MAX_JOURNALS:
		_journals.pop_back()

	day_journal_saved.emit(entry.duplicate(true))
	return entry.duplicate(true)


func _has_journal_for_day(day_num: int) -> bool:
	for j: Dictionary in _journals:
		if int(j.get("day_count", -1)) == day_num:
			return true
	return false


func get_recent_journals(limit: int = 15) -> Array[Dictionary]:
	var lim: int = clampi(limit, 1, MAX_JOURNALS)
	var out: Array[Dictionary] = []
	var count: int = mini(lim, _journals.size())
	for i: int in range(count):
		out.append(_journals[i].duplicate(true))
	return out


func add_command_log(category: String, message: String, highlight_unread: bool = false) -> void:
	var clean_msg: String = message.strip_edges()
	if clean_msg.is_empty():
		return
	var clean_cat: String = category.strip_edges().to_lower()
	if clean_cat.is_empty():
		clean_cat = "command"

	var entry: Dictionary = {
		"day": _get_current_day(),
		"time": _get_time_string(),
		"category": clean_cat,
		"message": clean_msg,
		"unread": highlight_unread,
	}
	_command_log.insert(0, entry)
	while _command_log.size() > MAX_COMMAND_LOG:
		var removed: Dictionary = _command_log.pop_back() as Dictionary
		if bool(removed.get("unread", false)) and _unread_log_count > 0:
			_unread_log_count -= 1

	if highlight_unread:
		_unread_log_count = mini(_unread_log_count + 1, MAX_COMMAND_LOG)

	command_log_added.emit(entry.duplicate(true))


func get_command_log(limit: int = 60) -> Array[Dictionary]:
	var lim: int = clampi(limit, 1, MAX_COMMAND_LOG)
	var out: Array[Dictionary] = []
	var count: int = mini(lim, _command_log.size())
	for i: int in range(count):
		out.append(_command_log[i].duplicate(true))
	return out


func get_unread_log_count() -> int:
	return maxi(0, _unread_log_count)


func mark_command_log_read() -> void:
	_unread_log_count = 0
	for entry: Dictionary in _command_log:
		entry["unread"] = false


func get_career_milestones() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ms: Dictionary in _CATALOG.CAREER_MILESTONES:
		var mid: String = str(ms.get("id", ""))
		var skey: String = str(ms.get("stat_key", ""))
		var target_val: int = maxi(1, int(ms.get("target_val", 1)))
		var cur_val: int = maxi(0, int(_career_stats.get(skey, 0)))
		var unlocked: bool = _unlocked_milestones.has(mid)
		out.append({
			"id": mid,
			"title": str(ms.get("title", "")),
			"desc": str(ms.get("desc", "")),
			"stat_key": skey,
			"target_val": target_val,
			"current_val": cur_val,
			"progress_pct": clampf(float(cur_val) / float(target_val) * 100.0, 0.0, 100.0),
			"unlocked": unlocked,
			"unlocked_day": int(_unlocked_milestones.get(mid, 0)),
		})
	return out


func increment_career_stat(stat_key: String, delta: int = 1) -> void:
	var clean_key: String = stat_key.strip_edges()
	if clean_key.is_empty() or delta <= 0:
		return
	var cur_val: int = int(_career_stats.get(clean_key, 0)) + delta
	_career_stats[clean_key] = cur_val
	_check_unlock_milestones(clean_key, cur_val)


func _check_unlock_milestones(stat_key: String, cur_val: int) -> void:
	var cur_day: int = _get_current_day()
	for ms: Dictionary in _CATALOG.CAREER_MILESTONES:
		if str(ms.get("stat_key", "")) != stat_key:
			continue
		var mid: String = str(ms.get("id", ""))
		if _unlocked_milestones.has(mid):
			continue
		var target_val: int = maxi(1, int(ms.get("target_val", 1)))
		if cur_val >= target_val:
			_unlocked_milestones[mid] = cur_day
			_apply_stat_rewards(2.0, 2.0, 1.0, 0.0)
			var unlocked_dict: Dictionary = {
				"id": mid,
				"title": str(ms.get("title", "")),
				"desc": str(ms.get("desc", "")),
				"stat_key": stat_key,
				"target_val": target_val,
				"current_val": cur_val,
				"unlocked": true,
				"unlocked_day": cur_day,
			}
			var ms_title: String = str(ms.get("title", mid))
			record_day_highlight("milestone", "Đạt dấu mốc sự nghiệp: %s." % ms_title)
			add_command_log("milestone", "Mở khóa dấu mốc: %s!" % ms_title, true)
			milestone_unlocked.emit(unlocked_dict)
			life_toast_requested.emit("[HỒ SƠ] Mở khóa dấu mốc sự nghiệp: %s!" % ms_title, 4.5, "star", "daily_life")


# ==============================================================================
# COMPACT SAVE / LOAD PERSISTENCE (JSON STRICTLY <= 2.2 KB, SAFE v1..v15 MIGRATION)
# ==============================================================================
static func _trim_text(txt: String, max_chars: int) -> String:
	var clean: String = txt.strip_edges()
	if clean.length() <= max_chars:
		return clean
	return clean.left(maxi(1, max_chars - 3)) + "..."


func _compute_tomorrow_forecast(day_num: int) -> Dictionary:
	var tomorrow_day: int = day_num + 1
	var tom_cal: Dictionary = _get_calendar_date(tomorrow_day)
	var tom_season: Dictionary = _get_season_info(tomorrow_day)
	var tom_holiday: Dictionary = _get_holiday_for_day(tomorrow_day)
	var tom_holiday_title: String = str(tom_holiday.get("title", ""))
	var tomorrow_preview: String = "%s - %s" % [
		str(tom_cal.get("display_short", "Ngày %d" % tomorrow_day)),
		str(tom_season.get("weather_hint", tom_season.get("summary", "Biển êm nắng nhẹ"))),
	]
	if not tom_holiday.is_empty() and not tom_holiday_title.is_empty():
		tomorrow_preview = "%s | Dịp đặc biệt: %s" % [
			str(tom_cal.get("display_short", "Ngày %d" % tomorrow_day)),
			tom_holiday_title,
		]
	return {
		"forecast": tomorrow_preview,
		"holiday_title": tom_holiday_title,
	}


func _resolve_arc_last_outcome(arc_id: String, choices_made: Array) -> String:
	if choices_made.is_empty() or not _arc_by_id.has(arc_id):
		return ""
	var last_tag: String = str(choices_made[choices_made.size() - 1]).strip_edges()
	if last_tag.is_empty():
		return ""
	var arc: Dictionary = _arc_by_id[arc_id] as Dictionary
	var chapters: Array = arc.get("chapters", []) as Array
	for ch_v: Variant in chapters:
		if not (ch_v is Dictionary):
			continue
		var choices: Array = (ch_v as Dictionary).get("choices", []) as Array
		for opt_v: Variant in choices:
			if opt_v is Dictionary and str((opt_v as Dictionary).get("branch_tag", "")) == last_tag:
				return str((opt_v as Dictionary).get("outcome_text", ""))
	return ""


func export_save_dict() -> Dictionary:
	var saved_recent_themes: Array = []
	for tid_s: String in _recent_theme_ids:
		if _theme_idx_by_id.has(tid_s):
			saved_recent_themes.append(int(_theme_idx_by_id[tid_s]))
		elif not tid_s.is_empty():
			saved_recent_themes.append(tid_s)

	var saved_recent_inbox: Array = []
	for iid_s: String in _recent_inbox_ids:
		if _inbox_idx_by_id.has(iid_s):
			saved_recent_inbox.append(int(_inbox_idx_by_id[iid_s]))
		elif not iid_s.is_empty():
			saved_recent_inbox.append(iid_s)

	var saved_inbox: Array[Dictionary] = []
	for i: int in range(mini(_inbox_entries.size(), MAX_STORED_INBOX)):
		var e: Dictionary = _inbox_entries[i]
		var iid: String = str(e.get("id", "")).strip_edges()
		if iid.is_empty():
			continue
		var st_full: String = str(e.get("status", "unread"))
		var act_full: String = str(e.get("action_taken", ""))
		var rd_i: int = int(e.get("resolved_day", 0))
		var row: Dictionary = {
			"id": iid,
			"d": maxi(1, int(e.get("day_received", 1))),
		}
		if st_full != "unread":
			row["s"] = str(_INBOX_STATUS_TO_SHORT.get(st_full, st_full))
		if not act_full.is_empty():
			row["a"] = str(_INBOX_ACT_TO_SHORT.get(act_full, act_full))
		if rd_i > 0:
			row["rd"] = rd_i
		if bool(e.get("_custom", false)) and not _inbox_by_id.has(iid):
			row["_custom"] = true
			for ck: String in ["kind", "sender_name", "sender_role", "npc_id", "title", "body", "result_text"]:
				var cv: String = str(e.get(ck, ""))
				if not cv.is_empty():
					row[ck] = _trim_text(cv, 120)
		saved_inbox.append(row)

	var saved_followups: Array[Dictionary] = []
	for f: Dictionary in _pending_followups:
		saved_followups.append({
			"id": str(f.get("id", "")),
			"due": int(f.get("due_day", 1)),
		})

	var saved_arcs: Dictionary = {}
	for aid: String in _arc_states.keys():
		var st: Dictionary = _arc_states[aid] as Dictionary
		var status_s: String = str(st.get("status", "locked"))
		if status_s == "locked":
			continue
		var a_out: Dictionary = {
			"s": str(_ARC_STATUS_TO_SHORT.get(status_s, status_s)),
		}
		var ch_i: int = int(st.get("chapter_idx", 0))
		if ch_i > 0:
			a_out["ch"] = ch_i
		var ud_i: int = int(st.get("unlock_day", 0))
		if ud_i > 0:
			a_out["u"] = ud_i
		var cd_i: int = int(st.get("completed_day", 0))
		if cd_i > 0:
			a_out["c"] = cd_i
		var br_arr: Array = st.get("choices_made", []) as Array
		if not br_arr.is_empty():
			a_out["b"] = br_arr.duplicate()
		saved_arcs[aid] = a_out

	var saved_stats: Dictionary = {}
	for sk: Variant in _career_stats.keys():
		var sv: int = maxi(0, int(_career_stats[sk]))
		if sv > 0:
			saved_stats[str(sk)] = sv

	var saved_caps: Dictionary = {}
	if _last_dinner_reward_day > 0:
		saved_caps["din"] = _last_dinner_reward_day
	if _last_study_reward_day > 0:
		saved_caps["stu"] = _last_study_reward_day
	if _last_tea_reward_day > 0:
		saved_caps["tea"] = _last_tea_reward_day
	if _bulletin_dismissed_day > 0:
		saved_caps["bdis"] = _bulletin_dismissed_day

	var saved_journals: Array[Dictionary] = []
	for i: int in range(mini(_journals.size(), MAX_JOURNALS)):
		var j: Dictionary = _journals[i]
		var day_num: int = maxi(1, int(j.get("day_count", 1)))
		var th_str: String = str(j.get("theme_title", "")).strip_edges()
		var default_hl: String = "Một ngày chỉ huy bình yên trên Đảo Trường Sa Lớn (%s)." % th_str
		var hl_compact: Array[String] = []
		var raw_hl: Variant = j.get("highlights", [])
		if raw_hl is Array:
			var raw_arr: Array = raw_hl as Array
			var is_only_default: bool = (raw_arr.size() == 1 and str(raw_arr[0]).strip_edges() == default_hl)
			if not is_only_default:
				for h_v: Variant in raw_arr:
					if hl_compact.size() >= MAX_SAVE_JOURNAL_HIGHLIGHTS:
						break
					var hs: String = _trim_text(str(h_v), 64)
					if not hs.is_empty():
						hl_compact.append(hs)
		var j_out: Dictionary = {"d": day_num}
		if _theme_idx_by_title.has(th_str):
			j_out["ti"] = int(_theme_idx_by_title[th_str])
		elif not th_str.is_empty():
			j_out["th"] = _trim_text(th_str, 48)
		if not hl_compact.is_empty():
			j_out["hl"] = hl_compact
		var dp: float = snappedf(float(j.get("prestige_delta", 0.0)), 0.1)
		var dm: float = snappedf(float(j.get("morale_delta", 0.0)), 0.1)
		var db: float = snappedf(float(j.get("family_bond_delta", 0.0)), 0.1)
		if not is_zero_approx(dp):
			j_out["dp"] = dp
		if not is_zero_approx(dm):
			j_out["dm"] = dm
		if not is_zero_approx(db):
			j_out["db"] = db
		saved_journals.append(j_out)

	var saved_logs: Array[Array] = []
	for i: int in range(mini(_command_log.size(), MAX_SAVE_COMMAND_LOG)):
		var lg: Dictionary = _command_log[i]
		var cat_s: String = str(lg.get("category", "command"))
		saved_logs.append([
			int(lg.get("day", 1)),
			str(lg.get("time", "06:45")),
			str(_LOG_CAT_TO_SHORT.get(cat_s, cat_s)),
			_trim_text(str(lg.get("message", "")), 96),
		])

	var out: Dictionary = {
		"v": 15,
		"ld": _last_refreshed_day,
	}
	var today_tid: String = str(_today_theme.get("id", ""))
	if not today_tid.is_empty():
		out["tid"] = today_tid
	if not saved_recent_themes.is_empty():
		out["rt"] = saved_recent_themes
	if not saved_recent_inbox.is_empty():
		out["ri"] = saved_recent_inbox
	if not saved_inbox.is_empty():
		out["ib"] = saved_inbox
	if not saved_followups.is_empty():
		out["fu"] = saved_followups
	if not saved_arcs.is_empty():
		out["ar"] = saved_arcs
	if not saved_stats.is_empty():
		out["st"] = saved_stats
	if not _unlocked_milestones.is_empty():
		out["ms"] = _unlocked_milestones.duplicate()
	if not saved_caps.is_empty():
		out["cp"] = saved_caps
	if not saved_journals.is_empty():
		out["jn"] = saved_journals
	if not saved_logs.is_empty():
		out["lg"] = saved_logs

	# Hard byte-budget guard (<= 2.15 KB guaranteed even after long 365-day careers)
	if JSON.stringify(out).to_utf8_buffer().size() > MAX_SAVE_JSON_BYTES:
		for max_len: int in [72, 54]:
			if JSON.stringify(out).to_utf8_buffer().size() <= MAX_SAVE_JSON_BYTES:
				break
			for row: Array in saved_logs:
				if row.size() >= 4:
					row[3] = _trim_text(str(row[3]), max_len)
		if JSON.stringify(out).to_utf8_buffer().size() > MAX_SAVE_JSON_BYTES:
			for j_ent: Dictionary in saved_journals:
				var h_v: Variant = j_ent.get("hl")
				if h_v is Array:
					var h_arr: Array = h_v as Array
					while h_arr.size() > 3:
						h_arr.pop_back()
					for hi: int in range(h_arr.size()):
						h_arr[hi] = _trim_text(str(h_arr[hi]), 48)
		while JSON.stringify(out).to_utf8_buffer().size() > MAX_SAVE_JSON_BYTES:
			if not saved_logs.is_empty():
				saved_logs.pop_back()
				if saved_logs.is_empty():
					out.erase("lg")
			elif saved_journals.size() > 6:
				saved_journals.pop_back()
			elif saved_inbox.size() > MAX_UNREAD_INBOX:
				var popped_res: bool = false
				for idx: int in range(saved_inbox.size() - 1, -1, -1):
					var s_code: String = str(saved_inbox[idx].get("s", "u"))
					if s_code == "r" or s_code == "resolved":
						saved_inbox.remove_at(idx)
						popped_res = true
						break
				if not popped_res:
					saved_inbox.pop_back()
			elif saved_journals.size() > 2:
				saved_journals.pop_back()
			else:
				break

	return out


func import_save_dict(d: Dictionary) -> void:
	_reset_state_silent()
	if d.is_empty():
		refresh_daily_state(true)
		return

	_last_refreshed_day = maxi(0, int(d.get("ld", d.get("last_day", d.get("last_refreshed_day", 0)))))

	var rt_v: Variant = d.get("rt", d.get("recent_theme_ids", []))
	if rt_v is Array:
		for raw: Variant in (rt_v as Array):
			var sid: String = ""
			if raw is int or raw is float:
				var r_idx: int = int(raw)
				if r_idx >= 0 and r_idx < _CATALOG.DAILY_THEMES.size():
					sid = str(_CATALOG.DAILY_THEMES[r_idx].get("id", ""))
			else:
				sid = str(raw).strip_edges()
			if not sid.is_empty() and _theme_by_id.has(sid):
				_recent_theme_ids.append(sid)
		while _recent_theme_ids.size() > MAX_RECENT_THEMES:
			_recent_theme_ids.remove_at(0)

	var tid_v: Variant = d.get("tid", d.get("today_theme_id", ""))
	var tid: String = ""
	if tid_v is int or tid_v is float:
		var t_idx: int = int(tid_v)
		if t_idx >= 0 and t_idx < _CATALOG.DAILY_THEMES.size():
			tid = str(_CATALOG.DAILY_THEMES[t_idx].get("id", ""))
	else:
		tid = str(tid_v).strip_edges()
	if tid.is_empty() and d.get("today_theme") is Dictionary:
		tid = str((d["today_theme"] as Dictionary).get("id", "")).strip_edges()
	if not tid.is_empty() and _theme_by_id.has(tid):
		_today_theme = (_theme_by_id[tid] as Dictionary).duplicate(true)

	var ri_v: Variant = d.get("ri", d.get("recent_inbox_ids", []))
	if ri_v is Array:
		for raw: Variant in (ri_v as Array):
			var sid: String = ""
			if raw is int or raw is float:
				var i_idx: int = int(raw)
				if i_idx >= 0 and i_idx < _CATALOG.INBOX_CATALOG.size():
					sid = str(_CATALOG.INBOX_CATALOG[i_idx].get("id", ""))
			else:
				sid = str(raw).strip_edges()
			if not sid.is_empty() and _inbox_by_id.has(sid):
				_recent_inbox_ids.append(sid)
		while _recent_inbox_ids.size() > MAX_RECENT_INBOX:
			_recent_inbox_ids.remove_at(0)

	var ib_v: Variant = d.get("ib", d.get("active_inbox", d.get("inbox", [])))
	if ib_v is Array:
		for raw: Variant in (ib_v as Array):
			if raw is Dictionary:
				var e: Dictionary = raw as Dictionary
				var iid: String = str(e.get("id", "")).strip_edges()
				if iid.is_empty():
					continue
				var raw_st: String = str(e.get("s", e.get("status", "unread"))).strip_edges()
				var st_s: String = str(_INBOX_SHORT_TO_STATUS.get(raw_st, raw_st))
				if st_s != "unread" and st_s != "awaiting_meeting" and st_s != "resolved":
					st_s = "unread"
				var raw_act: String = str(e.get("a", e.get("action_taken", e.get("resolved_action", "")))).strip_edges()
				var act_s: String = str(_INBOX_SHORT_TO_ACT.get(raw_act, raw_act))
				var day_rec: int = maxi(1, int(e.get("d", e.get("day_received", e.get("received_day", 1)))))
				var res_day: int = maxi(0, int(e.get("rd", e.get("resolved_day", 0))))
				if _inbox_by_id.has(iid):
					var base: Dictionary = _inbox_by_id[iid] as Dictionary
					var res_txt: String = str(e.get("result_text", "")).strip_edges()
					if res_txt.is_empty():
						if st_s == "awaiting_meeting":
							res_txt = str(base.get("meet_prompt", ""))
						elif st_s == "resolved":
							res_txt = str(base.get("delegate_result", "")) if act_s == "delegate" else str(base.get("approve_result", ""))
					_inbox_entries.append({
						"id": iid,
						"day_received": day_rec,
						"status": st_s,
						"action_taken": act_s,
						"resolved_day": res_day,
						"result_text": res_txt,
					})
				elif e.has("title") or bool(e.get("_custom", false)):
					var custom_e: Dictionary = e.duplicate(true)
					custom_e["_custom"] = true
					custom_e["id"] = iid
					custom_e["day_received"] = day_rec
					custom_e["status"] = st_s
					custom_e["action_taken"] = act_s
					custom_e["resolved_day"] = res_day
					custom_e["result_text"] = str(e.get("result_text", ""))
					_inbox_entries.append(custom_e)

	var fu_v: Variant = d.get("fu", d.get("pending_followups", []))
	if fu_v is Array:
		for raw: Variant in (fu_v as Array):
			if raw is Dictionary:
				var f: Dictionary = raw as Dictionary
				var fid: String = str(f.get("id", "")).strip_edges()
				if not fid.is_empty() and _inbox_by_id.has(fid):
					_pending_followups.append({
						"id": fid,
						"due_day": maxi(1, int(f.get("due", f.get("due_day", 1)))),
					})

	var ar_v: Variant = d.get("ar", d.get("arc_states", {}))
	if ar_v is Dictionary:
		var ar_d: Dictionary = ar_v as Dictionary
		for raw_k: Variant in ar_d.keys():
			var aid: String = str(raw_k).strip_edges()
			if not _arc_by_id.has(aid) or not (ar_d[raw_k] is Dictionary):
				continue
			var saved_st: Dictionary = ar_d[raw_k] as Dictionary
			var raw_as: String = str(saved_st.get("s", saved_st.get("st", saved_st.get("status", "locked")))).strip_edges()
			var st_s: String = str(_ARC_SHORT_TO_STATUS.get(raw_as, raw_as))
			if st_s != "locked" and st_s != "active" and st_s != "waiting" and st_s != "completed":
				st_s = "locked"
			var chapters: Array = (_arc_by_id[aid] as Dictionary).get("chapters", []) as Array
			var ch_i: int = clampi(int(saved_st.get("ch", saved_st.get("chapter_idx", 0))), 0, chapters.size())
			var br_list: Array = []
			var br_v: Variant = saved_st.get("b", saved_st.get("br", saved_st.get("choices_made", [])))
			if br_v is Array:
				for b_raw: Variant in (br_v as Array):
					br_list.append(str(b_raw))
			var last_out_s: String = str(saved_st.get("last_outcome", "")).strip_edges()
			if last_out_s.is_empty() and not br_list.is_empty():
				last_out_s = _resolve_arc_last_outcome(aid, br_list)
			_arc_states[aid] = {
				"status": st_s,
				"chapter_idx": ch_i,
				"unlock_day": maxi(0, int(saved_st.get("u", saved_st.get("ud", saved_st.get("unlock_day", 0))))),
				"choices_made": br_list,
				"last_outcome": last_out_s,
				"completed_day": maxi(0, int(saved_st.get("c", saved_st.get("cd", saved_st.get("completed_day", 0))))),
			}

	var st_v: Variant = d.get("st", d.get("career_stats", {}))
	if st_v is Dictionary:
		for k: Variant in (st_v as Dictionary).keys():
			var ks: String = str(k).strip_edges()
			if not ks.is_empty():
				_career_stats[ks] = maxi(0, int((st_v as Dictionary)[k]))

	var ms_v: Variant = d.get("ms", d.get("unlocked_milestones", {}))
	if ms_v is Dictionary:
		for k: Variant in (ms_v as Dictionary).keys():
			var mid: String = str(k).strip_edges()
			if _milestone_by_id.has(mid):
				_unlocked_milestones[mid] = maxi(1, int((ms_v as Dictionary)[k]))

	var cp_v: Variant = d.get("cp", {})
	if cp_v is Dictionary:
		var cp_d: Dictionary = cp_v as Dictionary
		_last_dinner_reward_day = maxi(0, int(cp_d.get("din", 0)))
		_last_study_reward_day = maxi(0, int(cp_d.get("stu", 0)))
		_last_tea_reward_day = maxi(0, int(cp_d.get("tea", 0)))
		_bulletin_dismissed_day = maxi(0, int(cp_d.get("bdis", 0)))

	var jn_v: Variant = d.get("jn", d.get("recent_journals", []))
	if jn_v is Array:
		for raw: Variant in (jn_v as Array):
			if _journals.size() >= MAX_JOURNALS:
				break
			if raw is Dictionary:
				var j: Dictionary = raw as Dictionary
				var day_num: int = maxi(1, int(j.get("d", j.get("day_count", 1))))
				var cal: Dictionary = _get_calendar_date(day_num)
				var th_title: String = ""
				var ti_v: Variant = j.get("ti")
				if ti_v is int or ti_v is float:
					var ti_i: int = int(ti_v)
					if ti_i >= 0 and ti_i < _CATALOG.DAILY_THEMES.size():
						th_title = str(_CATALOG.DAILY_THEMES[ti_i].get("title", ""))
				if th_title.is_empty():
					th_title = str(j.get("th", j.get("theme_title", "")))
				var hls: Array[String] = []
				var hl_v: Variant = j.get("hl", j.get("highlights", []))
				if hl_v is Array:
					for h_item: Variant in (hl_v as Array):
						var h_str: String = str(h_item).strip_edges()
						if not h_str.is_empty():
							hls.append(h_str)
				if hls.is_empty() and not th_title.is_empty():
					hls.append("Một ngày chỉ huy bình yên trên Đảo Trường Sa Lớn (%s)." % th_title)
				var tom_info: Dictionary = _compute_tomorrow_forecast(day_num)
				var saved_tf: String = str(j.get("tf", j.get("tomorrow_forecast", ""))).strip_edges()
				var fc_text: String = str(tom_info.get("forecast", ""))
				if fc_text.is_empty():
					fc_text = saved_tf
				var tom_hol_s: String = str(j.get("tomorrow_holiday_title", tom_info.get("holiday_title", "")))
				_journals.append({
					"day_count": day_num,
					"date_full": str(cal.get("display_full", "Ngày %d" % day_num)),
					"date_short": str(j.get("ds", j.get("date_short", cal.get("display_short", "Ngày %d" % day_num)))),
					"theme_title": th_title,
					"highlights": hls,
					"prestige_delta": float(j.get("dp", j.get("prestige_delta", 0.0))),
					"morale_delta": float(j.get("dm", j.get("morale_delta", 0.0))),
					"family_bond_delta": float(j.get("db", j.get("family_bond_delta", 0.0))),
					"tomorrow_forecast": fc_text,
					"tomorrow_holiday_title": tom_hol_s,
				})

	var lg_v: Variant = d.get("lg", d.get("command_log", []))
	if lg_v is Array:
		for raw: Variant in (lg_v as Array):
			if _command_log.size() >= MAX_COMMAND_LOG:
				break
			if raw is Array:
				var row_a: Array = raw as Array
				if row_a.size() >= 4:
					var raw_cat: String = str(row_a[2]).strip_edges()
					_command_log.append({
						"day": maxi(1, int(row_a[0])),
						"time": str(row_a[1]),
						"category": str(_LOG_SHORT_TO_CAT.get(raw_cat, raw_cat)),
						"message": str(row_a[3]),
						"unread": false,
					})
			elif raw is Dictionary:
				var lg: Dictionary = raw as Dictionary
				var raw_cat_d: String = str(lg.get("c", lg.get("category", "command"))).strip_edges()
				_command_log.append({
					"day": maxi(1, int(lg.get("d", lg.get("day", 1)))),
					"time": str(lg.get("t", lg.get("time", "06:45"))),
					"category": str(_LOG_SHORT_TO_CAT.get(raw_cat_d, raw_cat_d)),
					"message": str(lg.get("m", lg.get("message", ""))),
					"unread": false,
				})

	var cur_day: int = _get_current_day()
	if _last_refreshed_day != cur_day or _today_theme.is_empty():
		refresh_daily_state(true)
	else:
		_morning_bulletin = _build_morning_bulletin_dict(cur_day, [])
		_emit_inbox_updated()
