extends Node
class_name HQMeetingManager

## V12.0.0 HQ Level-2 Conference Room Meeting & Mainland Delegation Director
## Manages:
## 1. 3 official conference types at Command HQ Level 2 (14-seat conference table):
##    - daily_briefing: Mon/Wed/Fri 07:30-08:30 (remind 07:15), 10 officers -> Diary d39
##    - party_committee: Fri or Day 1/15 of month 14:00-15:30 (remind 13:45), 10 party members -> Diary d40
##    - joint_ops_briefing: Wed 14:00-15:30 (remind 13:45), Storm Stage >= 2, or Manual Summon, 14 delegates -> Diary d41
## 2. Real-data briefing reports & 3 actionable directives per meeting with timed island buffs
## 3. Auto-close without penalty if the Commander does not preside before window end
## 4. Capital Guest House Mainland Delegation schedule (Tue/Fri 08:30-16:30 or HQ-571/C-295M arrival) -> Diary d42
## Zero per-frame heap allocations in _process(), full signal cleanup in _exit_tree(), 0 Unicode emojis.

signal meeting_state_changed(state: Dictionary)
signal delegation_state_changed(state: Dictionary)

const _AGENDA_DATA := preload("res://scenes/systems/hq_meeting_agenda_data.gd")

const MANUAL_SUMMON_COOLDOWN_SEC: float = 60.0
const MANUAL_MEETING_WINDOW_HOURS: float = 1.5
const SCHEDULE_POLL_INTERVAL_SEC: float = 1.0
const RECENT_ISSUE_HISTORY_MAX: int = 8

const OFFICER_FALLBACK_PROFILES: Dictionary = {
	"cmd_pol": {"rank": "Thượng tá", "base_name": "Trần Văn Bình", "title": "Chính ủy Quần đảo Trường Sa"},
	"cmd_cos": {"rank": "Trung tá", "base_name": "Nguyễn Quang Hùng", "title": "Phó Chỉ huy trưởng kiêm Tham mưu trưởng"},
	"cmd_dpol": {"rank": "Trung tá", "base_name": "Đỗ Mạnh Cường", "title": "Phó Chính ủy Đảo"},
	"cmd_dlog": {"rank": "Trung tá", "base_name": "Vũ Văn Quyết", "title": "Phó Chỉ huy trưởng Hậu cần - Kỹ thuật"},
	"cmd_pol_chief": {"rank": "Thiếu tá", "base_name": "Ngô Thanh Hải", "title": "Chủ nhiệm Chính trị · Sở Chỉ Huy"},
	"cmd_ops": {"rank": "Thiếu tá", "base_name": "Lê Minh Tuấn", "title": "Trưởng ban Tác chiến · Sở Chỉ Huy"},
	"hq_personnel": {"rank": "Thiếu tá", "base_name": "Hoàng Minh Đức", "title": "Trưởng ban Quân lực · Sở Chỉ Huy"},
	"cmd_log": {"rank": "Thiếu tá", "base_name": "Phạm Quốc Khánh", "title": "Trưởng ban Hậu cần · Kho Tiếp Tế"},
	"hq_c4isr": {"rank": "Đại úy", "base_name": "Bùi Quốc Anh", "title": "Trưởng ban Thông tin - C4ISR"},
	"hq_duty_off": {"rank": "Đại úy", "base_name": "Nguyễn Văn Hưng", "title": "Sĩ quan Trực ban Tác chiến · SCH"},
	"hq179_cpt": {"rank": "Trung tá", "base_name": "Phạm Minh Dũng", "title": "Thuyền trưởng Kỳ Hạm HQ-179"},
	"hq179_pol": {"rank": "Thiếu tá", "base_name": "Trần Quốc Thắng", "title": "Chính trị viên Tàu HQ-179"},
	"csb8002_cpt": {"rank": "Thiếu tá", "base_name": "Nguyễn Hữu Tùng", "title": "Thuyền trưởng CSB 8002"},
	"csb8002_pol": {"rank": "Đại úy", "base_name": "Phan Văn Khoa", "title": "Chính trị viên CSB 8002"},
	"csb8005_cpt": {"rank": "Thiếu tá", "base_name": "Đinh Xuân Trường", "title": "Thuyền trưởng CSB 8005 (OPV 1800)"},
	"csb8005_pol": {"rank": "Đại úy", "base_name": "Võ Hoàng Phúc", "title": "Chính trị viên CSB 8005"},
	"sub_6": {"rank": "Thiếu tá", "base_name": "Nguyễn Trọng Nghĩa", "title": "Thuyền trưởng Tàu Ngầm Kilo 636 HQ-182"},
	"pil_su30_8581_1": {"rank": "Trung tá", "base_name": "Vũ Quốc Khánh", "title": "Phi đội trưởng Tiêm kích Su-30MK2 8581"},
	"pil_ec225_1": {"rank": "Thiếu tá", "base_name": "Trần Hải Đăng", "title": "Cơ trưởng Trực thăng SAR EC-225"},
}

const MEETING_TYPE_ORDER: PackedStringArray = [
	"daily_briefing",
	"party_committee",
	"joint_ops_briefing",
]

const MEETING_DEFS: Dictionary = {
	"daily_briefing": {
		"title": "Họp Giao Ban Đảo Trường Sa",
		"short_title": "Họp Giao Ban Đảo",
		"remind_hour": 7.25,
		"start_hour": 7.50,
		"end_hour": 8.50,
		"diary_id": "d39",
		"attendees": [
			"cmd_pol",
			"cmd_cos",
			"cmd_dpol",
			"cmd_dlog",
			"cmd_pol_chief",
			"cmd_ops",
			"hq_personnel",
			"cmd_log",
			"hq_c4isr",
			"hq_duty_off",
		],
	},
	"party_committee": {
		"title": "Hội Nghị Đảng Ủy / Sinh Hoạt Cấp Ủy",
		"short_title": "Hội Nghị Đảng Ủy",
		"remind_hour": 13.75,
		"start_hour": 14.00,
		"end_hour": 15.50,
		"diary_id": "d40",
		"attendees": [
			"cmd_pol",
			"cmd_cos",
			"cmd_dpol",
			"cmd_dlog",
			"cmd_pol_chief",
			"hq_personnel",
			"hq179_pol",
			"csb8002_pol",
			"csb8005_pol",
			"sub_6",
		],
	},
	"joint_ops_briefing": {
		"title": "Họp Hiệp Đồng Tác Chiến Hải - Không Quân",
		"short_title": "Họp Hiệp Đồng",
		"remind_hour": 13.75,
		"start_hour": 14.00,
		"end_hour": 15.50,
		"diary_id": "d41",
		"attendees": [
			"cmd_pol",
			"cmd_cos",
			"cmd_dpol",
			"cmd_dlog",
			"cmd_ops",
			"hq_c4isr",
			"hq_personnel",
			"cmd_log",
			"hq179_cpt",
			"csb8002_cpt",
			"csb8005_cpt",
			"sub_6",
			"pil_su30_8581_1",
			"pil_ec225_1",
		],
	},
}

const BUFF_LABELS_VI: Dictionary = {
	"patrol_boost": "Tăng cường tuần tra & cảnh giới",
	"fuel_saver": "Tiết kiệm -30% nhiên liệu Dầu DO",
	"morale_shield": "Lá chắn tinh thần quân dân",
	"sar_fast_response": "Ứng trực cứu hộ nhanh SAR 115",
	"promotion_drive": "Đợt thi đua quyết thắng & thăng hàm",
}

const DELEGATION_THEMES: Array[Dictionary] = [
	{
		"title": "Đoàn Công Tác Bộ Tư Lệnh Vùng 4 Hải Quân",
		"leader_name": "Chuẩn Đô đốc Phạm Minh Khôi",
		"default_transport": "Tàu HQ-571",
	},
	{
		"title": "Đoàn Đại Biểu TP. Hà Nội & Báo Chí Trung Ương",
		"leader_name": "Nhà báo Trần Thanh Tùng",
		"default_transport": "Chuyên cơ C-295M 8901",
	},
	{
		"title": "Đoàn Văn Công & Thanh Niên Xung Phong TP.HCM",
		"leader_name": "NSƯT Phạm Ngọc Anh",
		"default_transport": "Tàu HQ-571",
	},
	{
		"title": "Đoàn Kỹ Sư Năng Lượng & Y Bác Sĩ Đất Liền",
		"leader_name": "PGS.TS Lê Hoàng Việt",
		"default_transport": "Chuyên cơ C-295M 8901",
	},
]

const DELEGATION_LOCATION_HINT: String = "Phòng Tiếp Khách Tầng 1 · Nhà Khách Thủ Đô (-31.8, -172.0)"

# --- Meeting State ---
var _active: bool = false
var _reminding: bool = false
var _active_type: String = ""
var _start_hour: float = 0.0
var _end_hour: float = 0.0
var _active_start_abs_hour: float = 0.0
var _active_end_abs_hour: float = 0.0
var _is_manual: bool = false
var _is_storm_emergency: bool = false
var _manual_cooldown_left: float = 0.0
var _meetings_concluded_total: int = 0
var _last_concluded_short_title: String = ""
var _in_save_load_emit: bool = false

var _tracked_day: int = 1
var _concluded_types_today: Dictionary = {}
var _rewarded_types_today: Dictionary = {}
var _auto_closed_types_today: Dictionary = {}
var _reminded_types_today: Dictionary = {}
var _storm_meeting_triggered_today: bool = false

# buff_id -> {"id": String, "label": String, "expires_day": int, "expires_hour": float}
var _active_buffs: Dictionary = {}

# --- V14.0.0 Live Debate FSM & Topic Ring Buffer ---
var _recent_issue_ids: PackedStringArray = PackedStringArray()
var _debate_active: bool = false
var _debate_phase: int = 0 # 0=idle, 1=Opener, 2=Proposal A, 3=Counter B, 4=Third C / Decision Ready, 5=Reaction & Ratified
var _debate_meeting_type: String = ""
var _debate_topic: Dictionary = {}
var _debate_third_requested: bool = false
var _debate_chosen_idx: int = -1
var _debate_commit_result: Dictionary = {}
var _debate_live_metrics: Dictionary = {}
var _pending_phase5_dismiss_emit: bool = false

# --- Mainland Delegation State ---
var _delegation_active: bool = false
var _delegation_manual_active: bool = false
var _delegation_manual_start_abs_hour: float = -1.0
var _delegation_received_today: bool = false
var _delegation_announced_today: bool = false
var _delegation_transport_override: String = ""
var _delegation_total_received: int = 0

var _poll_accum: float = 0.0


func _ready() -> void:
	add_to_group("hq_meeting_manager")
	_tracked_day = GameState.day_count if GameState != null else 1
	_connect_signals()
	_evaluate_schedules(false)


func _exit_tree() -> void:
	_disconnect_signals()
	_concluded_types_today.clear()
	_rewarded_types_today.clear()
	_auto_closed_types_today.clear()
	_reminded_types_today.clear()
	_active_buffs.clear()
	_recent_issue_ids = PackedStringArray()
	_debate_active = false
	_debate_phase = 0
	_debate_meeting_type = ""
	_debate_topic.clear()
	_debate_third_requested = false
	_debate_chosen_idx = -1
	_debate_commit_result.clear()
	_debate_live_metrics.clear()
	_pending_phase5_dismiss_emit = false


func _connect_signals() -> void:
	if GameState != null and is_instance_valid(GameState):
		if GameState.has_signal("day_changed") and not GameState.is_connected("day_changed", _on_day_changed):
			GameState.connect("day_changed", _on_day_changed)
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.has_signal("storm_stage_changed") and not IslandLifeEvents.is_connected("storm_stage_changed", _on_storm_stage_changed):
			IslandLifeEvents.connect("storm_stage_changed", _on_storm_stage_changed)


func _disconnect_signals() -> void:
	if GameState != null and is_instance_valid(GameState):
		if GameState.has_signal("day_changed") and GameState.is_connected("day_changed", _on_day_changed):
			GameState.disconnect("day_changed", _on_day_changed)
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.has_signal("storm_stage_changed") and IslandLifeEvents.is_connected("storm_stage_changed", _on_storm_stage_changed):
			IslandLifeEvents.disconnect("storm_stage_changed", _on_storm_stage_changed)


func _process(delta: float) -> void:
	if _manual_cooldown_left > 0.0:
		_manual_cooldown_left = maxf(0.0, _manual_cooldown_left - delta)

	if GameState != null and (GameState.title_screen_open or GameState.cinematic_playing):
		return

	_poll_accum += delta
	if _poll_accum < SCHEDULE_POLL_INTERVAL_SEC:
		return
	_poll_accum = 0.0
	_evaluate_schedules(true)


func _on_day_changed(new_day: int) -> void:
	_rollover_day(maxi(1, new_day))
	_prune_expired_buffs()
	_evaluate_schedules(true)


func _on_storm_stage_changed(stage: int, _label: String) -> void:
	if stage >= 2 and stage <= 3:
		_try_trigger_storm_joint_ops(true)


func _rollover_day(new_day: int) -> void:
	if _tracked_day == new_day:
		return
	_tracked_day = new_day
	_concluded_types_today.clear()
	_rewarded_types_today.clear()
	_auto_closed_types_today.clear()
	_reminded_types_today.clear()
	_storm_meeting_triggered_today = false

	var had_deleg: bool = _delegation_active
	_delegation_received_today = false
	_delegation_manual_active = false
	_delegation_manual_start_abs_hour = -1.0
	_delegation_announced_today = false
	_delegation_transport_override = ""
	_delegation_active = false
	if had_deleg:
		delegation_state_changed.emit(get_delegation_state())


func _get_cur_day() -> int:
	return maxi(1, GameState.day_count) if GameState != null else _tracked_day


func _get_cur_hour() -> float:
	return GameState.time_of_day if GameState != null else 6.75


func _get_cur_abs_hour() -> float:
	return float(_get_cur_day()) * 24.0 + _get_cur_hour()


func _get_calendar_for_day(day_num: int) -> Dictionary:
	if GameState != null and GameState.has_method("get_calendar_date"):
		var cal_v: Variant = GameState.call("get_calendar_date", day_num)
		if cal_v is Dictionary:
			return cal_v as Dictionary
	var d: int = maxi(1, day_num)
	var w: int = ((d - 1) % 7) + 1
	return {
		"day_count": d,
		"weekday_idx": w,
		"weekday_label": "Thứ 2",
		"weekday_short": "T2",
		"day": 4,
		"month": 5,
		"year": 2026,
		"date_short": "04/05",
		"date_full": "04/05/2026",
		"display_short": "T2 · 04/05",
		"display_full": "Thứ 2, 04/05/2026",
	}


func _is_type_scheduled_on_date(meeting_type: String, weekday_idx: int, day_of_month: int) -> bool:
	match meeting_type:
		"daily_briefing":
			return weekday_idx == 1 or weekday_idx == 3 or weekday_idx == 5
		"party_committee":
			return weekday_idx == 5 or day_of_month == 1 or day_of_month == 15
		"joint_ops_briefing":
			# When Wednesday falls on Day 1 or Day 15, unify the single afternoon 14:00-15:30 slot to party_committee (matches get_upcoming_schedule!)
			return weekday_idx == 3 and (day_of_month != 1 and day_of_month != 15)
		_:
			return false


func _get_meeting_def(meeting_type: String) -> Dictionary:
	if MEETING_DEFS.has(meeting_type):
		return MEETING_DEFS[meeting_type] as Dictionary
	return MEETING_DEFS["joint_ops_briefing"] as Dictionary


func _get_attendees_for_type(meeting_type: String) -> Array:
	if meeting_type.is_empty() or not MEETING_DEFS.has(meeting_type):
		return []
	var def_d: Dictionary = MEETING_DEFS[meeting_type] as Dictionary
	var att_v: Variant = def_d.get("attendees", [])
	if att_v is Array:
		return (att_v as Array).duplicate()
	return []


func _format_hour_hm(hour_val: float) -> String:
	var wrapped: float = fposmod(hour_val, 24.0)
	var total_mins: int = int(floor(wrapped * 60.0 + 0.001)) % 1440
	var hh: int = int(total_mins / 60)
	var mm: int = total_mins % 60
	return "%02d:%02d" % [hh, mm]


func _announce(msg: String) -> void:
	if msg.is_empty():
		return
	if IslandCommandManager != null and is_instance_valid(IslandCommandManager) and IslandCommandManager.has_signal("command_announced"):
		IslandCommandManager.command_announced.emit(msg)


func _prune_expired_buffs() -> bool:
	if _active_buffs.is_empty():
		return false
	var cur_abs: float = _get_cur_abs_hour()
	var expired_keys: Array[String] = []
	for bid_v: Variant in _active_buffs.keys():
		var bid: String = str(bid_v)
		var b_v: Variant = _active_buffs[bid]
		if not (b_v is Dictionary):
			expired_keys.append(bid)
			continue
		var bd: Dictionary = b_v as Dictionary
		var exp_day: int = int(bd.get("expires_day", 0))
		var exp_hr: float = float(bd.get("expires_hour", 0.0))
		var exp_abs: float = float(exp_day) * 24.0 + exp_hr
		if cur_abs >= exp_abs:
			expired_keys.append(bid)
	if expired_keys.is_empty():
		return false
	for k: String in expired_keys:
		_active_buffs.erase(k)
	return true


func _grant_buff(buff_id: String, duration_days: int) -> void:
	if buff_id.is_empty():
		return
	var cur_day: int = _get_cur_day()
	var cur_hr: float = _get_cur_hour()
	var exp_day: int = cur_day + maxi(1, duration_days)
	var label_vi: String = str(BUFF_LABELS_VI.get(buff_id, buff_id))
	_active_buffs[buff_id] = {
		"id": buff_id,
		"label": label_vi,
		"expires_day": exp_day,
		"expires_hour": snappedf(cur_hr, 0.05),
	}


func _evaluate_schedules(allow_announce: bool) -> void:
	var cur_day: int = _get_cur_day()
	if cur_day != _tracked_day:
		_rollover_day(cur_day)

	var buffs_pruned: bool = _prune_expired_buffs()
	var cur_hour: float = _get_cur_hour()
	var cur_abs: float = float(cur_day) * 24.0 + cur_hour
	var meeting_changed: bool = buffs_pruned

	# 1. Check active meeting auto-close if window expired without Commander concluding
	# Keep meeting alive while Commander is actively presiding over a live debate session (phases 1..4)!
	if _active and not (_debate_active and _debate_phase >= 1 and _debate_phase <= 4):
		if cur_abs >= _active_end_abs_hour:
			var closed_type: String = _active_type
			var closed_def: Dictionary = _get_meeting_def(closed_type)
			var closed_title: String = str(closed_def.get("short_title", "Cuộc họp"))
			if not _is_manual and not _is_storm_emergency:
				_auto_closed_types_today[closed_type] = true
			_active = false
			_reminding = false
			_active_type = ""
			_start_hour = 0.0
			_end_hour = 0.0
			_active_start_abs_hour = 0.0
			_active_end_abs_hour = 0.0
			_is_manual = false
			_is_storm_emergency = false
			meeting_changed = true
			if allow_announce:
				if closed_type == "party_committee":
					_announce("[SỞ CHỈ HUY] Chính ủy Đảo đã chủ trì tổng kết thay %s và ghi nhận đầy đủ ý kiến cấp ủy (không ảnh hưởng chỉ số đảo)." % closed_title)
				else:
					_announce("[SỞ CHỈ HUY] Tham mưu trưởng đã chủ trì kết luận thay %s để các đơn vị về vị trí trực chiến đúng giờ." % closed_title)

	var holding_phase5: bool = (_debate_active and _debate_phase == 5)

	# 2. Check Storm Stage >= 2 automatic emergency Joint Ops meeting
	if not _active and not holding_phase5 and not _storm_meeting_triggered_today:
		if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
			var st: int = int(IslandLifeEvents.get("storm_stage"))
			if st >= 2 and st <= 3:
				if _try_trigger_storm_joint_ops(allow_announce):
					meeting_changed = false # already emitted inside _try_trigger_storm_joint_ops

	# 3. Check calendar-scheduled meetings when not currently in an active meeting
	if not _active and not holding_phase5:
		var cal: Dictionary = _get_calendar_for_day(cur_day)
		var weekday_idx: int = int(cal.get("weekday_idx", 1))
		var dom: int = int(cal.get("day", 4))
		var desired_type: String = ""
		var desired_mode: String = "" # "active" or "remind"

		# Priority order: daily_briefing (morning), party_committee (Fri or day 1/15), joint_ops_briefing (Wed)
		for mtype: String in MEETING_TYPE_ORDER:
			if not _is_type_scheduled_on_date(mtype, weekday_idx, dom):
				continue
			if bool(_concluded_types_today.get(mtype, false)) or bool(_auto_closed_types_today.get(mtype, false)):
				continue
			var mdef: Dictionary = MEETING_DEFS[mtype] as Dictionary
			var remind_h: float = float(mdef["remind_hour"])
			var start_h: float = float(mdef["start_hour"])
			var end_h: float = float(mdef["end_hour"])
			if cur_hour >= start_h and cur_hour < end_h:
				desired_type = mtype
				desired_mode = "active"
				break
			elif cur_hour >= remind_h and cur_hour < start_h:
				desired_type = mtype
				desired_mode = "remind"
				break

		if desired_mode == "active":
			var mdef: Dictionary = MEETING_DEFS[desired_type] as Dictionary
			var start_h: float = float(mdef["start_hour"])
			var end_h: float = float(mdef["end_hour"])
			_active = true
			_reminding = false
			_active_type = desired_type
			_start_hour = start_h
			_end_hour = end_h
			_active_start_abs_hour = float(cur_day) * 24.0 + start_h
			_active_end_abs_hour = float(cur_day) * 24.0 + end_h
			_is_manual = false
			_is_storm_emergency = false
			meeting_changed = true
			if allow_announce:
				var att_cnt: int = _get_attendees_for_type(desired_type).size()
				var cmd_lbl: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Thủ Trưởng"
				_announce("[SỞ CHỈ HUY · PHÒNG HỌP TẦNG 2] Đã đến giờ %s (%s - %s). %d đại biểu đã triệu tập đầy đủ, mời %s lên chủ trì!" % [
					str(mdef["title"]),
					_format_hour_hm(start_h),
					_format_hour_hm(end_h),
					att_cnt,
					cmd_lbl,
				])
		elif desired_mode == "remind":
			var mdef: Dictionary = MEETING_DEFS[desired_type] as Dictionary
			var start_h: float = float(mdef["start_hour"])
			var end_h: float = float(mdef["end_hour"])
			if not _reminding or _active_type != desired_type:
				_reminding = true
				_active = false
				_active_type = desired_type
				_start_hour = start_h
				_end_hour = end_h
				_active_start_abs_hour = float(cur_day) * 24.0 + start_h
				_active_end_abs_hour = float(cur_day) * 24.0 + end_h
				_is_manual = false
				_is_storm_emergency = false
				meeting_changed = true
				if allow_announce and not bool(_reminded_types_today.get(desired_type, false)):
					_reminded_types_today[desired_type] = true
					var att_cnt: int = _get_attendees_for_type(desired_type).size()
					_announce("[LỊCH HỌP TẦNG 2] Sắp đến giờ %s (%s) tại Phòng Họp Tầng 2 Sở Chỉ Huy. %d đại biểu đang cơ động vào phòng họp!" % [
						str(mdef["short_title"]),
						_format_hour_hm(start_h),
						att_cnt,
					])
		else:
			if _reminding:
				_reminding = false
				_active_type = ""
				_start_hour = 0.0
				_end_hour = 0.0
				_active_start_abs_hour = 0.0
				_active_end_abs_hour = 0.0
				meeting_changed = true

	if meeting_changed:
		meeting_state_changed.emit(get_meeting_state())

	# 4. Evaluate Mainland Delegation schedule (Tue/Fri 08:30-16:30 or transport arrival trigger)
	_evaluate_delegation(cur_day, cur_hour, allow_announce)


func _try_trigger_storm_joint_ops(allow_announce: bool) -> bool:
	if _active or (_debate_active and _debate_phase == 5) or _storm_meeting_triggered_today:
		return false
	var cur_day: int = _get_cur_day()
	var cur_hour: float = _get_cur_hour()
	_storm_meeting_triggered_today = true
	_active = true
	_reminding = false
	_active_type = "joint_ops_briefing"
	_start_hour = cur_hour
	_end_hour = fposmod(cur_hour + MANUAL_MEETING_WINDOW_HOURS, 24.0)
	_active_start_abs_hour = float(cur_day) * 24.0 + cur_hour
	_active_end_abs_hour = _active_start_abs_hour + MANUAL_MEETING_WINDOW_HOURS
	_is_manual = false
	_is_storm_emergency = true
	if allow_announce:
		_announce("[KHẨN · PHÒNG HỌP TẦNG 2] Bão lớn triển khai! 14 chỉ huy các đơn vị & tàu bay đã triệu tập Họp Hiệp Đồng Tác Chiến khẩn cấp tại Phòng Họp Tầng 2 Sở Chỉ Huy!")
	meeting_state_changed.emit(get_meeting_state())
	return true


func _evaluate_delegation(cur_day: int, cur_hour: float, allow_announce: bool) -> void:
	var was_active: bool = _delegation_active
	if _delegation_received_today:
		_delegation_active = false
		_delegation_manual_active = false
		_delegation_manual_start_abs_hour = -1.0
	else:
		# Auto-close manually arrived mainland delegations by 18:30 or after 3.0 in-game hours so vis_1..4 retire normally!
		if _delegation_manual_active:
			var cur_abs_h: float = float(cur_day) * 24.0 + cur_hour
			var elapsed_manual_h: float = (cur_abs_h - _delegation_manual_start_abs_hour) if _delegation_manual_start_abs_hour >= 0.0 else 0.0
			if cur_hour >= 18.5 or elapsed_manual_h >= 3.0:
				_delegation_manual_active = false
				_delegation_manual_start_abs_hour = -1.0
		var cal: Dictionary = _get_calendar_for_day(cur_day)
		var weekday_idx: int = int(cal.get("weekday_idx", 1))
		var scheduled_now: bool = (weekday_idx == 2 or weekday_idx == 5) and (cur_hour >= 8.5 and cur_hour < 16.5)
		_delegation_active = scheduled_now or _delegation_manual_active
		if _delegation_active and not _delegation_announced_today and allow_announce:
			_delegation_announced_today = true
			var d_st: Dictionary = get_delegation_state()
			_announce("[NHÀ KHÁCH THỦ ĐÔ] %s (Trưởng đoàn: %s) đã tới đảo bằng %s! Mời Thủ Trưởng ghé Phòng Tiếp Khách Tầng 1 Nhà Khách Thủ Đô đón tiếp." % [
				str(d_st["title"]),
				str(d_st["leader_name"]),
				str(d_st["transport_label"]),
			])
	if _delegation_active != was_active:
		delegation_state_changed.emit(get_delegation_state())


# ==============================================================================
# PUBLIC API — MEETINGS & BUFFS
# ==============================================================================
func get_meeting_state() -> Dictionary:
	var has_type: bool = (not _active_type.is_empty()) and MEETING_DEFS.has(_active_type)
	var title_str: String = ""
	var short_str: String = ""
	var attendees_arr: Array = []
	if has_type and (_active or _reminding):
		var mdef: Dictionary = MEETING_DEFS[_active_type] as Dictionary
		title_str = str(mdef["title"])
		short_str = str(mdef["short_title"])
		attendees_arr = _get_attendees_for_type(_active_type)
	var concluded_flag: bool = false
	if has_type:
		concluded_flag = bool(_concluded_types_today.get(_active_type, false))
	else:
		concluded_flag = not _concluded_types_today.is_empty()
	return {
		"active": _active,
		"reminding": _reminding,
		"type": _active_type if (_active or _reminding) else "",
		"title": title_str,
		"short_title": short_str,
		"last_concluded_short_title": _last_concluded_short_title,
		"from_save_load": _in_save_load_emit,
		"start_hour": _start_hour,
		"end_hour": _end_hour,
		"attendees": attendees_arr,
		"concluded_today": concluded_flag,
		"manual": _is_manual,
		"storm_emergency": _is_storm_emergency,
		"cooldown_left": snappedf(_manual_cooldown_left, 0.1),
		"meetings_concluded_total": _meetings_concluded_total,
		"active_buffs": get_active_buffs(),
	}


func is_meeting_active() -> bool:
	return _active


func get_active_meeting_type() -> String:
	return _active_type if _active else ""


func get_meeting_seat_slot(npc_id: String) -> String:
	var holding_phase5: bool = (_debate_active and _debate_phase == 5)
	if not _active and not _reminding and not holding_phase5:
		return ""
	var clean_id: String = npc_id.strip_edges()
	var seat_type: String = _active_type if (_active or _reminding) else _debate_meeting_type
	if clean_id.is_empty() or not MEETING_DEFS.has(seat_type):
		return ""
	var mdef: Dictionary = MEETING_DEFS[seat_type] as Dictionary
	var att_v: Variant = mdef.get("attendees", [])
	if att_v is Array:
		var att_arr: Array = att_v as Array
		var idx: int = att_arr.find(clean_id)
		if idx >= 0 and idx < 14:
			return "meeting_chair_%02d" % (idx + 1)
	return ""


func is_npc_summoned(npc_id: String) -> bool:
	return not get_meeting_seat_slot(npc_id).is_empty()


func summon_manual_meeting(meeting_type: String = "joint_ops_briefing") -> Dictionary:
	var norm_type: String = meeting_type.strip_edges().to_lower()
	if not MEETING_DEFS.has(norm_type):
		norm_type = "joint_ops_briefing"

	if _active:
		var cur_def: Dictionary = _get_meeting_def(_active_type)
		var busy_msg: String = "[SỞ CHỈ HUY] Hiện đang có phiên %s tại Phòng Họp Tầng 2! Mời Thủ Trưởng lên chủ trì hoặc kết thúc phiên hiện tại trước." % str(cur_def["short_title"])
		return {
			"ok": false,
			"already_active": true,
			"type": _active_type,
			"state": get_meeting_state(),
			"toast": busy_msg,
		}

	if _manual_cooldown_left > 0.0:
		var wait_s: int = maxi(1, int(ceilf(_manual_cooldown_left)))
		var cd_msg: String = "[SỞ CHỈ HUY] Các chỉ huy vừa hoàn tất triệu tập phiên trước — vui lòng chờ %d giây để triệu tập cuộc họp mới." % wait_s
		return {
			"ok": false,
			"cooldown_sec": wait_s,
			"state": get_meeting_state(),
			"toast": cd_msg,
		}

	var cur_day: int = _get_cur_day()
	var cur_hour: float = _get_cur_hour()
	var mdef: Dictionary = MEETING_DEFS[norm_type] as Dictionary
	_pending_phase5_dismiss_emit = false
	if _debate_active and _debate_phase == 5:
		_debate_active = false
		_debate_phase = 0
		_debate_meeting_type = ""
		_debate_topic.clear()
		_debate_third_requested = false
		_debate_chosen_idx = -1
		_debate_commit_result.clear()
		_debate_live_metrics.clear()
	_active = true
	_reminding = false
	_active_type = norm_type
	_start_hour = cur_hour
	_end_hour = fposmod(cur_hour + MANUAL_MEETING_WINDOW_HOURS, 24.0)
	_active_start_abs_hour = float(cur_day) * 24.0 + cur_hour
	_active_end_abs_hour = _active_start_abs_hour + MANUAL_MEETING_WINDOW_HOURS
	_is_manual = true
	_is_storm_emergency = false
	_manual_cooldown_left = MANUAL_SUMMON_COOLDOWN_SEC

	var att_cnt: int = _get_attendees_for_type(norm_type).size()
	var toast_msg: String = "[TRIỆU TẬP HỌP · PHÒNG HỌP TẦNG 2] Đã triệu tập %d đại biểu dự %s (khung 1.5 giờ: %s - %s). Mời Thủ Trưởng lên Tầng 2 Sở Chỉ Huy chủ trì!" % [
		att_cnt,
		str(mdef["title"]),
		_format_hour_hm(_start_hour),
		_format_hour_hm(_end_hour),
	]
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	_announce(toast_msg)
	var st: Dictionary = get_meeting_state()
	meeting_state_changed.emit(st)
	return {
		"ok": true,
		"type": norm_type,
		"state": st,
		"toast": toast_msg,
	}


func get_meeting_briefing_report() -> Dictionary:
	var eff_type: String = _active_type if ((_active or _reminding) and MEETING_DEFS.has(_active_type)) else "daily_briefing"
	var mdef: Dictionary = _get_meeting_def(eff_type)

	# Gather real live island metrics safely
	var cal_str: String = GameState.get_full_calendar_string() if (GameState != null and GameState.has_method("get_full_calendar_string")) else "Thứ 2, 04/05/2026 (Ngày 1)"
	var cmd_title: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Đại tá Quốc Thông"
	var prestige_i: int = int(roundf(GameState.prestige)) if GameState != null else 85
	var morale_i: int = int(roundf(GameState.morale)) if GameState != null else 80
	var weather_vi: String = GameState.get_weather_label_vi() if (GameState != null and GameState.has_method("get_weather_label_vi")) else "Biển lặng"
	var wind_vi: String = GameState.get_wind_beaufort_label() if (GameState != null and GameState.has_method("get_wind_beaufort_label")) else "Cấp 4 Gió Vừa"
	var wave_m: float = GameState.get_display_wave_height_m() if (GameState != null and GameState.has_method("get_display_wave_height_m")) else 1.2

	var fuel_pct: int = GameState.get_warehouse_stock("fuel") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 80
	var rations_pct: int = GameState.get_warehouse_stock("rations") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 85
	var water_pct: int = GameState.get_warehouse_stock("water") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 90

	var pers_total: int = 88
	var pers_eligible: int = 0
	var pers_pending: int = 0
	var pers_promoted: int = 0
	var urgent_cnt: int = 0
	var pending_cnt: int = 0
	var su30_ready: int = 2
	var active_patrols: int = 0
	var c4isr_cnt: int = 0
	var hq179_st: String = "Neo Cầu Cảng HQ-179"
	var csb8002_st: String = "Neo Cầu Cảng 3"
	var csb8005_st: String = "Neo Cầu Cảng 3 Tây"
	var sub_st: String = "Neo Cầu Cảng 1"

	if IslandCommandManager != null and is_instance_valid(IslandCommandManager):
		if IslandCommandManager.has_method("get_personnel_summary"):
			var ps_v: Variant = IslandCommandManager.call("get_personnel_summary")
			if ps_v is Dictionary:
				var ps: Dictionary = ps_v as Dictionary
				var live_tot: int = int(ps.get("total", 0))
				if live_tot > 0:
					pers_total = live_tot
				pers_eligible = int(ps.get("eligible_count", 0))
				pers_pending = int(ps.get("pending_dossiers", 0))
				pers_promoted = int(ps.get("promoted_total", 0))
		if IslandCommandManager.has_method("get_approval_counts"):
			var ac_v: Variant = IslandCommandManager.call("get_approval_counts")
			if ac_v is Dictionary:
				var ac: Dictionary = ac_v as Dictionary
				urgent_cnt = int(ac.get("urgent", 0))
				pending_cnt = int(ac.get("pending", 0))
		if IslandCommandManager.has_method("get_fleet_snapshot"):
			var fs_v: Variant = IslandCommandManager.call("get_fleet_snapshot")
			if fs_v is Dictionary:
				var fs: Dictionary = fs_v as Dictionary
				su30_ready = int(fs.get("su30_ready_count", 2))
				hq179_st = str(fs.get("hq179_state", hq179_st))
				csb8002_st = str(fs.get("csb8002_state", csb8002_st))
				csb8005_st = str(fs.get("csb8005_state", csb8005_st))
				sub_st = str(fs.get("ssn189_status", sub_st))
				var ap_v: Variant = fs.get("active_patrol_missions")
				if ap_v is Array:
					active_patrols = (ap_v as Array).size()
				var tr_v: Variant = fs.get("c4isr_tracks")
				if tr_v is Array:
					c4isr_cnt = (tr_v as Array).size()

	var civic_done: int = 0
	var civic_total: int = 10
	var storm_st: int = 0
	var medevac_active: bool = false
	var has_sar_patient: bool = false
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		civic_done = IslandLifeEvents.get_completed_civic_count() if IslandLifeEvents.has_method("get_completed_civic_count") else 0
		civic_total = IslandLifeEvents.get_total_civic_count() if IslandLifeEvents.has_method("get_total_civic_count") else 10
		storm_st = int(IslandLifeEvents.get("storm_stage"))
		medevac_active = IslandLifeEvents.has_active_medevac() if IslandLifeEvents.has_method("has_active_medevac") else false
		if IslandLifeEvents.has_method("get_active_sar_patient"):
			var sp_v: Variant = IslandLifeEvents.call("get_active_sar_patient")
			has_sar_patient = (sp_v is Dictionary) and not (sp_v as Dictionary).is_empty()

	var sar_active: bool = false
	var sar_completed: int = 0
	var tree: SceneTree = get_tree() if is_inside_tree() else null
	if tree != null:
		var sar_node: Node = tree.get_first_node_in_group("maritime_sar_manager")
		if sar_node != null and is_instance_valid(sar_node):
			if sar_node.has_method("is_mission_active"):
				sar_active = bool(sar_node.call("is_mission_active"))
			if sar_node.has_method("get_completed_count"):
				sar_completed = int(sar_node.call("get_completed_count"))

	var oil_feed: int = 0
	var fso_pct: float = 0.0
	if OilGasManager != null and is_instance_valid(OilGasManager):
		if OilGasManager.has_method("get_daily_fuel_feed"):
			oil_feed = int(OilGasManager.call("get_daily_fuel_feed"))
		fso_pct = float(OilGasManager.get("fso_cargo_pct"))

	var report_items: Array[Dictionary] = []
	match eff_type:
		"daily_briefing":
			report_items = [
				{
					"section": "1. Tham mưu - Tác chiến & Khí tượng",
					"speaker": "Phó CHT / Tham mưu trưởng",
					"text": "Thời tiết: %s · %s · Sóng %.1f m. Radar C4ISR bám %d mục tiêu, %d nhiệm vụ tuần tra đang mở, %d tiêm kích Su-30MK2 trực QRA." % [weather_vi, wind_vi, wave_m, c4isr_cnt, active_patrols, su30_ready],
				},
				{
					"section": "2. Hậu cần - Dầu khí & Kho dự trữ",
					"speaker": "Phó CHT Hậu cần - Kỹ thuật",
					"text": "Kho đảo: Lương thực %d%% · Nước RO %d%% · Dầu DO %d%%. Giàn Đại Hùng-TS cấp bù +%d%%/ngày (FSO %.0f%%). Hồ sơ chờ duyệt: %d (%d khẩn)." % [rations_pct, water_pct, fuel_pct, oil_feed, fso_pct, pending_cnt, urgent_cnt],
				},
				{
					"section": "3. Cứu hộ SAR 115 & Dân vận",
					"speaker": "Chính ủy Đảo",
					"text": "Uy tín %d/100 · Tình Quân Dân %d/100 · Sổ Dân Vận %d/%d. Cứu hộ SAR hoàn thành %d ca (%s)%s." % [
						prestige_i,
						morale_i,
						civic_done,
						civic_total,
						sar_completed,
						"Đang triển khai ca SOS" if sar_active else "Sẵn sàng 24/7",
						" · Có bệnh nhân SAR tại Giường 1" if has_sar_patient else (" · Chờ MEDEVAC C-295M" if medevac_active else ""),
					],
				},
			]
		"party_committee":
			report_items = [
				{
					"section": "1. Công tác Đảng - Công tác Chính trị",
					"speaker": "Chính ủy Đảo",
					"text": "Tư tưởng %d cán bộ chiến sĩ toàn đảo và 11 hộ dân Thị trấn vững vàng. Tình Quân Dân đạt %d/100, Uy tín chỉ huy %d/100." % [pers_total, morale_i, prestige_i],
				},
				{
					"section": "2. Công tác Cán bộ & Quân lực",
					"speaker": "Trợ lý Quân lực",
					"text": "Quân số quản lý: %d đồng chí · Đã thăng hàm %d lượt · %d quân nhân đủ điểm thi đua xét thăng hàm (%d tờ trình chờ ký)." % [pers_total, pers_promoted, pers_eligible, pers_pending],
				},
				{
					"section": "3. Đời sống Quân Dân & Hậu cần Tự chủ",
					"speaker": "Phó Chính ủy Đảo",
					"text": "Hoàn thành %d/%d công tác Dân Vận · Dự trữ Lương thực %d%%, Nước RO %d%%, Dầu DO %d%%. Tiếp đón %d đoàn công tác đất liền." % [civic_done, civic_total, rations_pct, water_pct, fuel_pct, _delegation_total_received],
				},
			]
		_:
			var storm_note: String = ("Bão cấp %d đang ảnh hưởng vùng biển! " % storm_st) if (storm_st >= 1 and storm_st <= 3) else ""
			report_items = [
				{
					"section": "1. Thế trận Hải quân Mặt nước & Tàu ngầm",
					"speaker": "Thuyền trưởng Kỳ Hạm HQ-179",
					"text": "HQ-179: %s | Kilo 636: %s | CSB 8002: %s | CSB 8005: %s." % [hq179_st, sub_st, csb8002_st, csb8005_st],
				},
				{
					"section": "2. Không quân Tiêm kích & Cảnh báo sớm",
					"speaker": "Phi đội trưởng Su-30MK2",
					"text": "%sBiên đội Su-30MK2 sẵn sàng %d/2 chiếc · Mạng Link-T C4ISR theo dõi %d mục tiêu · %d hành trình tuần tra hiệp đồng đang hoạt động." % [storm_note, su30_ready, c4isr_cnt, active_patrols],
				},
				{
					"section": "3. Hiệp đồng SAR 115 & Bảo đảm Nhiên liệu",
					"speaker": "Trưởng ban TT-C4ISR",
					"text": "Cứu hộ SAR hoàn tất %d ca (%s) · Dầu DO kho đảo %d%% (+%d%%/ngày từ Giàn Đại Hùng-TS) · Sóng %.1f m (%s)." % [
						sar_completed,
						"Đang cứu nạn khẩn" if sar_active else "Ứng trực 24/7",
						fuel_pct,
						oil_feed,
						wave_m,
						wind_vi,
					],
				},
			]

	return {
		"active": _active,
		"reminding": _reminding,
		"type": eff_type,
		"title": str(mdef["title"]),
		"short_title": str(mdef["short_title"]),
		"calendar_label": cal_str,
		"commander_title": cmd_title,
		"attendee_count": _get_attendees_for_type(eff_type).size(),
		"attendees": _get_attendees_for_type(eff_type),
		"report_items": report_items,
		"directives": _get_directives_for_type(eff_type),
	}


func _get_directives_for_type(meeting_type: String) -> Array[Dictionary]:
	match meeting_type:
		"daily_briefing":
			return [
				{
					"idx": 0,
					"id": "daily_patrol_boost",
					"title": "Tăng Cường Tuần Tra & Cảnh Giới Biển Trời",
					"desc": "Siết chặt trực chiến mặt nước, radar và không quân trên toàn quần đảo Trường Sa.",
					"effect_summary": "+4 Uy tín · +3 Quân dân · +10 Thi đua toàn quân · Buff Tăng cường tuần tra (24h)",
				},
				{
					"idx": 1,
					"id": "daily_fuel_saver",
					"title": "Thực Hành Tiết Kiệm Nhiên Liệu & Bảo Đảm Hậu Cần",
					"desc": "Tối ưu vận hành máy phát, xe tải và tiếp dầu, giảm 30% mức tiêu thụ Dầu DO hằng ngày.",
					"effect_summary": "+3 Uy tín · +3 Quân dân · +6% Dầu DO · Buff Tiết kiệm nhiên liệu -30% (2 ngày)",
				},
				{
					"idx": 2,
					"id": "daily_sar_readiness",
					"title": "Nâng Cấp Ứng Trực Cứu Hộ SAR 115 & Quân Dân Y",
					"desc": "Đặt EC-225, CSB 8002/8005, Xe Cấp Cứu 115 và Bệnh Viện Quân Dân Y ở trạng thái cơ động nhanh.",
					"effect_summary": "+3 Uy tín · +5 Quân dân · +12 Thi đua CSB & Quân Y · Buff Cứu hộ nhanh SAR (24h)",
				},
			]
		"party_committee":
			return [
				{
					"idx": 0,
					"id": "party_promotion_drive",
					"title": "Nghị Quyết Thi Đua Quyết Thắng & Bồi Dưỡng Cán Bộ",
					"desc": "Phát động đợt thi đua toàn đảo, cộng điểm rèn luyện và đẩy nhanh đề nghị thăng quân hàm.",
					"effect_summary": "+5 Uy tín · +4 Quân dân · +18 Thi đua toàn quân · Buff Đợt thi đua thăng hàm (2 ngày)",
				},
				{
					"idx": 1,
					"id": "party_morale_shield",
					"title": "Nghị Quyết Chăm Lo Đời Sống & Đoàn Kết Quân Dân",
					"desc": "Tăng cường thăm hỏi 11 hộ dân Thị trấn, Trường Học và ngư dân Âu Tàu, củng cố tinh thần toàn đảo.",
					"effect_summary": "+4 Uy tín · +7 Quân dân · +10 Thi đua toàn quân · Buff Lá chắn tinh thần (2 ngày)",
				},
				{
					"idx": 2,
					"id": "party_discipline_thrift",
					"title": "Nghị Quyết Xây Dựng Chính Quy & Tự Chủ Hậu Cần",
					"desc": "Tăng gia sản xuất, củng cố kho dự trữ đảo và thực hành tiết kiệm 30% nhiên liệu Dầu DO.",
					"effect_summary": "+4 Uy tín · +4 Quân dân · +8% Lương thực & Nước RO · Buff Tiết kiệm nhiên liệu -30% (2 ngày)",
				},
			]
		_:
			return [
				{
					"idx": 0,
					"id": "ops_joint_patrol",
					"title": "Phương Án Hiệp Đồng Hải - Không Quân & Radar C4ISR",
					"desc": "Đồng bộ mạng Link-T giữa HQ-179, Kilo 636, CSB 8002/8005, Su-30MK2 và quét radar tầm xa.",
					"effect_summary": "+6 Uy tín · +3 Quân dân · Quét Radar 60s · +14 Thi đua Tàu & Không Quân · Buff Tuần tra (2 ngày)",
				},
				{
					"idx": 1,
					"id": "ops_sar_storm_shield",
					"title": "Phương Án Cứu Hộ Khẩn Cấp & Ứng Phó Biển Động",
					"desc": "Mở hành lang SAR nhanh giữa CSB 8002/8005, EC-225, VN-8618 và Bệnh Viện Quân Dân Y.",
					"effect_summary": "+5 Uy tín · +6 Quân dân · +15 Thi đua CSB & Quân Y · Buff SAR nhanh & Lá chắn tinh thần (2 ngày)",
				},
				{
					"idx": 2,
					"id": "ops_endurance_logistics",
					"title": "Phương Án Bảo Đảm Nhiên Liệu & Sức Bền Dài Ngày",
					"desc": "Tối ưu hành trình tiết kiệm nhiên liệu cho toàn hạm đội và củng cố kho dự trữ chiến đấu.",
					"effect_summary": "+5 Uy tín · +4 Quân dân · +8% Dầu DO · +10 Thi đua toàn quân · Buff Tiết kiệm -30% (2 ngày)",
				},
			]


func conclude_meeting(directive_idx: int) -> Dictionary:
	if not _active and not _reminding:
		return {
			"ok": false,
			"toast": "[PHÒNG HỌP TẦNG 2] Hiện chưa có cuộc họp nào đang diễn ra. Thủ Trưởng có thể triệu tập họp thủ công hoặc xem lịch họp định kỳ!",
			"summary": "",
		}

	var mtype: String = _active_type if MEETING_DEFS.has(_active_type) else "daily_briefing"
	var mdef: Dictionary = _get_meeting_def(mtype)
	var dirs: Array[Dictionary] = _get_directives_for_type(mtype)
	var clamped_idx: int = clampi(directive_idx, 0, dirs.size() - 1)
	var chosen: Dictionary = dirs[clamped_idx]
	var dir_id: String = str(chosen["id"])
	var dir_title: String = str(chosen["title"])
	var effect_summary: String = str(chosen["effect_summary"])
	var diary_id: String = str(mdef["diary_id"])
	var already_rewarded_today: bool = bool(_rewarded_types_today.get(mtype, false)) or bool(_concluded_types_today.get(mtype, false))

	if not already_rewarded_today:
		match dir_id:
			"daily_patrol_boost":
				if GameState != null:
					GameState.add_prestige(4.0)
					GameState.add_morale(3.0)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 10, "all", "Họp Giao Ban Đảo")
				_grant_buff("patrol_boost", 1)
			"daily_fuel_saver":
				if GameState != null:
					GameState.add_prestige(3.0)
					GameState.add_morale(3.0)
					GameState.add_warehouse_stock("fuel", 6)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 6, "hq", "Tiết kiệm Hậu cần")
				_grant_buff("fuel_saver", 2)
			"daily_sar_readiness":
				if GameState != null:
					GameState.add_prestige(3.0)
					GameState.add_morale(5.0)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 12, "coast_guard", "Ứng trực SAR")
					IslandCommandManager.call("grant_bulk_merit", 12, "medical", "Ứng trực SAR 115")
				_grant_buff("sar_fast_response", 1)
			"party_promotion_drive":
				if GameState != null:
					GameState.add_prestige(5.0)
					GameState.add_morale(4.0)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 18, "all", "Nghị quyết Đảng ủy")
				_grant_buff("promotion_drive", 2)
			"party_morale_shield":
				if GameState != null:
					GameState.add_prestige(4.0)
					GameState.add_morale(7.0)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 10, "all", "Đoàn kết Quân Dân")
				_grant_buff("morale_shield", 2)
			"party_discipline_thrift":
				if GameState != null:
					GameState.add_prestige(4.0)
					GameState.add_morale(4.0)
					GameState.add_warehouse_stock("rations", 8)
					GameState.add_warehouse_stock("water", 8)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 8, "all", "Xây dựng chính quy")
				_grant_buff("fuel_saver", 2)
			"ops_joint_patrol":
				if GameState != null:
					GameState.add_prestige(6.0)
					GameState.add_morale(3.0)
					GameState.trigger_radar_long_scan(60.0)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 14, "hq179", "Hiệp đồng Tác chiến")
					IslandCommandManager.call("grant_bulk_merit", 14, "aviation", "Hiệp đồng Không quân")
					IslandCommandManager.call("grant_bulk_merit", 14, "sub_crew", "Hiệp đồng Tàu ngầm")
				_grant_buff("patrol_boost", 2)
			"ops_sar_storm_shield":
				if GameState != null:
					GameState.add_prestige(5.0)
					GameState.add_morale(6.0)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 15, "coast_guard", "Hiệp đồng SAR")
					IslandCommandManager.call("grant_bulk_merit", 15, "medical", "Hiệp đồng Cấp cứu 115")
				_grant_buff("sar_fast_response", 2)
				_grant_buff("morale_shield", 2)
			_:
				if GameState != null:
					GameState.add_prestige(5.0)
					GameState.add_morale(4.0)
					GameState.add_warehouse_stock("fuel", 8)
				if IslandCommandManager != null and IslandCommandManager.has_method("grant_bulk_merit"):
					IslandCommandManager.call("grant_bulk_merit", 10, "all", "Bảo đảm tác chiến dài ngày")
				_grant_buff("fuel_saver", 2)

		if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
			if IslandLifeEvents.has_method("unlock_diary_entry"):
				IslandLifeEvents.call("unlock_diary_entry", diary_id)
			elif IslandLifeEvents.has_method("unlock_diary"):
				IslandLifeEvents.call("unlock_diary", diary_id)
		_rewarded_types_today[mtype] = true
		_meetings_concluded_total += 1
	else:
		effect_summary = "Đã hoàn thành chỉ đạo trong ngày - không cộng thưởng lặp lại"

	# Always mark concluded today for BOTH manual & scheduled meetings so neither rewards nor scheduled sessions repeat same day!
	_concluded_types_today[mtype] = true
	_last_concluded_short_title = str(mdef.get("short_title", ""))

	_active = false
	_reminding = false
	_active_type = ""
	_start_hour = 0.0
	_end_hour = 0.0
	_active_start_abs_hour = 0.0
	_active_end_abs_hour = 0.0
	_is_manual = false
	_is_storm_emergency = false
	_debate_active = false
	_debate_phase = 0
	_debate_meeting_type = ""
	_debate_topic.clear()
	_debate_third_requested = false
	_debate_chosen_idx = -1
	_debate_commit_result.clear()
	_debate_live_metrics.clear()
	_pending_phase5_dismiss_emit = false

	var cmd_lbl: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Thủ Trưởng"
	var toast_msg: String = (
		"[KẾT LUẬN %s] %s tổng kết phiên họp bổ sung: %s (%s)."
		if already_rewarded_today
		else "[KẾT LUẬN %s] %s ban hành chỉ đạo: %s (%s)!"
	) % [
		str(mdef["short_title"]).to_upper(),
		cmd_lbl,
		dir_title,
		effect_summary,
	]
	_announce(toast_msg)
	meeting_state_changed.emit(get_meeting_state())
	return {
		"ok": true,
		"type": mtype,
		"title": str(mdef["title"]),
		"directive_id": dir_id,
		"directive_title": dir_title,
		"diary_id": diary_id,
		"summary": effect_summary,
		"already_rewarded_today": already_rewarded_today,
		"toast": toast_msg,
	}


func has_active_buff(buff_id: String) -> bool:
	_prune_expired_buffs()
	return _active_buffs.has(buff_id.strip_edges())


func get_active_buffs() -> Dictionary:
	_prune_expired_buffs()
	return _active_buffs.duplicate(true)


# ==============================================================================
# V14.0.0 LIVE DEBATE FSM (24 CONTEXTUAL TOPICS, 3-OPTION DECISION & REACTIONS)
# ==============================================================================
func _gather_live_debate_metrics() -> Dictionary:
	var fuel_pct: int = GameState.get_warehouse_stock("fuel") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 80
	var rations_pct: int = GameState.get_warehouse_stock("rations") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 85
	var water_pct: int = GameState.get_warehouse_stock("water") if (GameState != null and GameState.has_method("get_warehouse_stock")) else 90
	var prestige_i: int = int(roundf(GameState.prestige)) if GameState != null else 85
	var morale_i: int = int(roundf(GameState.morale)) if GameState != null else 80
	var weather_vi: String = GameState.get_weather_label_vi() if (GameState != null and GameState.has_method("get_weather_label_vi")) else "Biển lặng"
	var wind_vi: String = GameState.get_wind_beaufort_label() if (GameState != null and GameState.has_method("get_wind_beaufort_label")) else "Cấp 4 Gió Vừa"
	var wind_bf: int = 4
	if GameState != null:
		var bf_v: Variant = GameState.get("wind_beaufort_level")
		if bf_v != null:
			wind_bf = int(bf_v)
	var wave_m: float = GameState.get_display_wave_height_m() if (GameState != null and GameState.has_method("get_display_wave_height_m")) else 1.2

	var promo_cnt: int = 0
	var active_patrols: int = 0
	var urgent_cnt: int = 0
	if IslandCommandManager != null and is_instance_valid(IslandCommandManager):
		if IslandCommandManager.has_method("get_personnel_summary"):
			var ps_v: Variant = IslandCommandManager.call("get_personnel_summary")
			if ps_v is Dictionary:
				var ps := ps_v as Dictionary
				promo_cnt = int(ps.get("eligible_count", 0))
		if IslandCommandManager.has_method("get_approval_counts"):
			var ac_v: Variant = IslandCommandManager.call("get_approval_counts")
			if ac_v is Dictionary:
				urgent_cnt = int((ac_v as Dictionary).get("urgent", 0))
		if IslandCommandManager.has_method("get_fleet_snapshot"):
			var fs_v: Variant = IslandCommandManager.call("get_fleet_snapshot")
			if fs_v is Dictionary:
				var ap_v: Variant = (fs_v as Dictionary).get("active_patrol_missions")
				if ap_v is Array:
					active_patrols = (ap_v as Array).size()

	var storm_st: int = 0
	var medevac_active: bool = false
	var has_sar_patient: bool = false
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		var st_v: Variant = IslandLifeEvents.get("storm_stage")
		if st_v != null:
			storm_st = int(st_v)
		if IslandLifeEvents.has_method("has_active_medevac"):
			medevac_active = bool(IslandLifeEvents.call("has_active_medevac"))
		if IslandLifeEvents.has_method("get_active_sar_patient"):
			var sp_v: Variant = IslandLifeEvents.call("get_active_sar_patient")
			has_sar_patient = (sp_v is Dictionary) and not (sp_v as Dictionary).is_empty()

	var sar_active: bool = false
	var tree: SceneTree = get_tree() if is_inside_tree() else null
	if tree != null:
		var sar_node: Node = tree.get_first_node_in_group("maritime_sar_manager")
		if sar_node != null and is_instance_valid(sar_node) and sar_node.has_method("is_mission_active"):
			sar_active = bool(sar_node.call("is_mission_active"))

	var fso_pct: float = 0.0
	var fso_exporting: bool = false
	if OilGasManager != null and is_instance_valid(OilGasManager):
		var fso_v: Variant = OilGasManager.get("fso_cargo_pct")
		if fso_v != null:
			fso_pct = float(fso_v)
		var off_v: Variant = OilGasManager.get("fso_offloading")
		var exp_v: Variant = OilGasManager.get("fso_export_active")
		fso_exporting = (off_v != null and bool(off_v)) or (exp_v != null and bool(exp_v))

	return {
		"fuel": fuel_pct,
		"rations": rations_pct,
		"water": water_pct,
		"prestige": prestige_i,
		"morale": morale_i,
		"weather": weather_vi,
		"wind": wind_vi,
		"wind_beaufort": wind_bf,
		"wave_m": snappedf(wave_m, 0.1),
		"promo_cnt": promo_cnt,
		"active_patrols": active_patrols,
		"urgent_cnt": urgent_cnt,
		"storm_stage": storm_st,
		"sar_active": sar_active or medevac_active or has_sar_patient,
		"fso_pct": snappedf(fso_pct, 0.1),
		"fso_export_active": fso_exporting,
		"delegation_active": _delegation_active and not _delegation_received_today,
	}


func _format_debate_tokens(raw_line: String, metrics: Dictionary) -> String:
	if raw_line.is_empty():
		return ""
	var out: String = raw_line
	out = out.replace("{fuel}", str(int(metrics.get("fuel", 80))))
	out = out.replace("{rations}", str(int(metrics.get("rations", 85))))
	out = out.replace("{morale}", str(int(metrics.get("morale", 80))))
	out = out.replace("{weather}", str(metrics.get("weather", "Biển lặng")))
	out = out.replace("{promo_cnt}", str(int(metrics.get("promo_cnt", 0))))
	return out


func _resolve_attending_npc_id(raw_npc_id: String, attendees: Array, used_ids: Array[String]) -> String:
	var clean_id: String = raw_npc_id.strip_edges()
	if not clean_id.is_empty() and attendees.has(clean_id):
		return clean_id
	for att_v: Variant in attendees:
		var att_id: String = str(att_v).strip_edges()
		if not att_id.is_empty() and not used_ids.has(att_id):
			return att_id
	if not attendees.is_empty():
		return str(attendees[0])
	return "cmd_cos"


func _resolve_officer_profile(npc_id: String) -> Dictionary:
	var cid: String = npc_id.strip_edges()
	var fb: Dictionary = OFFICER_FALLBACK_PROFILES.get(cid, {}) as Dictionary if OFFICER_FALLBACK_PROFILES.has(cid) else {}
	var rank_str: String = str(fb.get("rank", "Sĩ quan"))
	var base_name: String = str(fb.get("base_name", "Chỉ huy đơn vị"))
	var title_str: String = str(fb.get("title", "Cán bộ Ban Chỉ Huy Đảo"))
	var display_name: String = ("%s %s" % [rank_str, base_name]).strip_edges()

	if IslandCommandManager != null and is_instance_valid(IslandCommandManager):
		var recs_v: Variant = IslandCommandManager.get("_personnel_records")
		if recs_v is Dictionary and (recs_v as Dictionary).has(cid):
			var rec_v: Variant = (recs_v as Dictionary)[cid]
			if rec_v is Dictionary:
				var rec := rec_v as Dictionary
				var live_disp: String = str(rec.get("display_name", "")).strip_edges()
				var live_rank: String = str(rec.get("rank_label", "")).strip_edges()
				var live_base: String = str(rec.get("base_name", "")).strip_edges()
				var live_role: String = str(rec.get("role_title", "")).strip_edges()
				if not live_disp.is_empty():
					display_name = live_disp
				if not live_rank.is_empty():
					rank_str = live_rank
				if not live_base.is_empty():
					base_name = live_base
				if not live_role.is_empty():
					title_str = live_role

	var tree: SceneTree = get_tree() if is_inside_tree() else null
	if tree != null and title_str == "Cán bộ Ban Chỉ Huy Đảo":
		for n: Node in tree.get_nodes_in_group("island_npcs"):
			if n == null or not is_instance_valid(n):
				continue
			if str(n.get("npc_id")) == cid:
				var nr: String = str(n.get("npc_role")).strip_edges()
				var nn: String = str(n.get("npc_name")).strip_edges()
				if not nr.is_empty():
					title_str = nr
				if not nn.is_empty() and fb.is_empty():
					display_name = nn
				break

	return {
		"npc_id": cid,
		"name": display_name,
		"rank": rank_str,
		"base_name": base_name,
		"title": title_str,
	}


func _record_recent_issue_id(topic_id: String) -> void:
	var clean_id: String = topic_id.strip_edges()
	if clean_id.is_empty():
		return
	var next_arr: PackedStringArray = PackedStringArray()
	for i: int in range(_recent_issue_ids.size()):
		if _recent_issue_ids[i] != clean_id:
			next_arr.append(_recent_issue_ids[i])
	next_arr.append(clean_id)
	while next_arr.size() > RECENT_ISSUE_HISTORY_MAX:
		next_arr.remove_at(0)
	_recent_issue_ids = next_arr


func _is_recent_issue(topic_id: String) -> bool:
	for i: int in range(_recent_issue_ids.size()):
		if _recent_issue_ids[i] == topic_id:
			return true
	return false


func _select_contextual_issue(mtype: String) -> Dictionary:
	var norm_type: String = mtype.strip_edges().to_lower()
	if not MEETING_DEFS.has(norm_type):
		norm_type = "daily_briefing"

	var topics: Array[Dictionary] = _AGENDA_DATA.get_topics_for_type(norm_type)
	if topics.is_empty():
		return {}

	var metrics: Dictionary = _gather_live_debate_metrics()
	var fuel_pct: int = int(metrics.get("fuel", 80))
	var morale_i: int = int(metrics.get("morale", 80))
	var prestige_i: int = int(metrics.get("prestige", 85))
	var storm_st: int = int(metrics.get("storm_stage", 0))
	var wind_bf: int = int(metrics.get("wind_beaufort", 4))
	var wave_m: float = float(metrics.get("wave_m", 1.2))
	var promo_cnt: int = int(metrics.get("promo_cnt", 0))
	var sar_now: bool = bool(metrics.get("sar_active", false))
	var fso_pct: float = float(metrics.get("fso_pct", 0.0))
	var fso_exporting: bool = bool(metrics.get("fso_export_active", false))
	var deleg_now: bool = bool(metrics.get("delegation_active", false))
	var active_patrols: int = int(metrics.get("active_patrols", 0))
	var seed_salt: int = _get_cur_day() * 31 + _meetings_concluded_total * 17

	var eligible: Array[Dictionary] = []
	for t: Dictionary in topics:
		var tid: String = str(t.get("id", ""))
		if not _is_recent_issue(tid):
			eligible.append(t)

	# Safety fallback if all 8 topics of this category somehow sit in the 8-item ring buffer
	if eligible.is_empty():
		var last_id: String = _recent_issue_ids[_recent_issue_ids.size() - 1] if _recent_issue_ids.size() > 0 else ""
		for t2: Dictionary in topics:
			if str(t2.get("id", "")) != last_id:
				eligible.append(t2)
		if eligible.is_empty():
			eligible = topics

	var best_topic: Dictionary = eligible[0]
	var best_score: float = -1e9
	for idx: int in range(eligible.size()):
		var cand: Dictionary = eligible[idx]
		var tag: String = str(cand.get("context_tag", "general"))
		var score: float = 14.0
		match tag:
			"low_fuel":
				if fuel_pct <= 55:
					score += 46.0
				elif fuel_pct <= 70:
					score += 24.0
				else:
					score += 8.0
			"storm":
				if storm_st >= 1 or wind_bf >= 7 or wave_m >= 3.0:
					score += 52.0
				elif wind_bf >= 6 or wave_m >= 2.2:
					score += 22.0
				else:
					score += 6.0
			"sar":
				if sar_now:
					score += 52.0
				else:
					score += 10.0
			"promo_ready":
				if promo_cnt >= 3:
					score += 48.0
				elif promo_cnt >= 1:
					score += 36.0
				else:
					score += 8.0
			"oil_ops":
				if fso_exporting or fso_pct >= 65.0:
					score += 44.0
				elif active_patrols >= 1:
					score += 20.0
				else:
					score += 10.0
			"delegation":
				if deleg_now:
					score += 46.0
				else:
					score += 8.0
			"morale":
				if morale_i <= 72 or prestige_i <= 75:
					score += 42.0
				elif morale_i <= 84:
					score += 18.0
				else:
					score += 9.0
			_:
				score += 16.0

		var tid_hash: int = absi((str(cand.get("id", "")) + "_" + str(seed_salt)).hash())
		score += float(tid_hash % 11) * 0.75 + float(idx) * 0.05
		if score > best_score:
			best_score = score
			best_topic = cand

	# Deep duplicate & sanitize every speaker_npc_id strictly against active meeting attendees
	var sanitized: Dictionary = best_topic.duplicate(true)
	var attendees: Array = _get_attendees_for_type(norm_type)
	var used_ids: Array[String] = []
	for key_name: String in ["opener_npc_id", "speaker_a_npc_id", "speaker_b_npc_id", "speaker_c_npc_id"]:
		var resolved_id: String = _resolve_attending_npc_id(str(sanitized.get(key_name, "")), attendees, used_ids)
		sanitized[key_name] = resolved_id
		if not used_ids.has(resolved_id):
			used_ids.append(resolved_id)
	return sanitized


func _choose_default_debate_meeting_type(preferred_type: String = "") -> String:
	var pref: String = preferred_type.strip_edges().to_lower()
	if not pref.is_empty() and MEETING_DEFS.has(pref):
		return pref
	if (_active or _reminding) and MEETING_DEFS.has(_active_type):
		return _active_type

	var metrics: Dictionary = _gather_live_debate_metrics()
	if int(metrics.get("storm_stage", 0)) >= 2 or bool(metrics.get("sar_active", false)):
		return "joint_ops_briefing"

	var cur_day: int = _get_cur_day()
	var cur_hour: float = _get_cur_hour()
	var cal: Dictionary = _get_calendar_for_day(cur_day)
	var weekday_idx: int = int(cal.get("weekday_idx", 1))
	var dom: int = int(cal.get("day", 4))

	if cur_hour < 11.5 and not bool(_concluded_types_today.get("daily_briefing", false)):
		return "daily_briefing"
	if _is_type_scheduled_on_date("party_committee", weekday_idx, dom) and not bool(_concluded_types_today.get("party_committee", false)):
		return "party_committee"
	if _is_type_scheduled_on_date("joint_ops_briefing", weekday_idx, dom) and not bool(_concluded_types_today.get("joint_ops_briefing", false)):
		return "joint_ops_briefing"
	for mtype: String in MEETING_TYPE_ORDER:
		if not bool(_concluded_types_today.get(mtype, false)):
			return mtype
	return "daily_briefing"


func start_live_debate_session(preferred_type: String = "") -> Dictionary:
	var target_type: String = _choose_default_debate_meeting_type(preferred_type)
	var cur_day: int = _get_cur_day()
	var cur_hour: float = _get_cur_hour()

	# If idle or still in reminder window, convene/activate cleanly from the Commander Chair
	_pending_phase5_dismiss_emit = false
	if not _active:
		_active = true
		_reminding = false
		_active_type = target_type
		_start_hour = cur_hour
		_end_hour = fposmod(cur_hour + MANUAL_MEETING_WINDOW_HOURS, 24.0)
		_active_start_abs_hour = float(cur_day) * 24.0 + cur_hour
		_active_end_abs_hour = _active_start_abs_hour + MANUAL_MEETING_WINDOW_HOURS
		_is_manual = true
		_is_storm_emergency = false
		meeting_state_changed.emit(get_meeting_state())
	else:
		target_type = _active_type if MEETING_DEFS.has(_active_type) else target_type

	_debate_meeting_type = target_type
	_debate_live_metrics = _gather_live_debate_metrics()
	_debate_topic = _select_contextual_issue(target_type)
	_debate_active = not _debate_topic.is_empty()
	_debate_phase = 1 if _debate_active else 0
	_debate_third_requested = false
	_debate_chosen_idx = -1
	_debate_commit_result.clear()
	return get_live_debate_state()


func get_live_debate_state() -> Dictionary:
	if not _debate_active or _debate_topic.is_empty():
		return {
			"active": false,
			"phase": 0,
			"phase_label": "Chưa bắt đầu phiên thảo luận",
			"meeting_type": _active_type if _active else "",
			"meeting_title": "",
			"meeting_short_title": "",
			"topic_id": "",
			"topic_title": "",
			"context_tag": "",
			"speaker_npc_id": "",
			"speaker_name": "",
			"speaker_rank": "",
			"speaker_base_name": "",
			"speaker_title": "",
			"dialogue_line": "",
			"camera_mode": "wide",
			"can_ask_third": false,
			"third_requested": false,
			"choices": [],
			"chosen_idx": -1,
			"live_metrics": _gather_live_debate_metrics(),
			"attendees": _get_attendees_for_type(_active_type) if _active else [],
		}

	var mtype: String = _debate_meeting_type if MEETING_DEFS.has(_debate_meeting_type) else "daily_briefing"
	var mdef: Dictionary = _get_meeting_def(mtype)
	var metrics: Dictionary = _debate_live_metrics if not _debate_live_metrics.is_empty() else _gather_live_debate_metrics()

	var opener_id: String = str(_debate_topic.get("opener_npc_id", "cmd_cos"))
	var sp_a_id: String = str(_debate_topic.get("speaker_a_npc_id", "cmd_ops"))
	var sp_b_id: String = str(_debate_topic.get("speaker_b_npc_id", "cmd_log"))
	var sp_c_id: String = str(_debate_topic.get("speaker_c_npc_id", "cmd_pol"))

	var opener_prof: Dictionary = _resolve_officer_profile(opener_id)
	var sp_a_prof: Dictionary = _resolve_officer_profile(sp_a_id)
	var sp_b_prof: Dictionary = _resolve_officer_profile(sp_b_id)
	var sp_c_prof: Dictionary = _resolve_officer_profile(sp_c_id)

	var opener_line: String = _format_debate_tokens(str(_debate_topic.get("opener_line", "")), metrics)
	var line_a: String = _format_debate_tokens(str(_debate_topic.get("speaker_a_line", "")), metrics)
	var line_b: String = _format_debate_tokens(str(_debate_topic.get("speaker_b_line", "")), metrics)
	var line_c: String = _format_debate_tokens(str(_debate_topic.get("speaker_c_line", "")), metrics)

	var raw_choices_v: Variant = _debate_topic.get("choices", [])
	var raw_choices: Array = raw_choices_v as Array if raw_choices_v is Array else []
	var formatted_choices: Array[Dictionary] = []
	var choice_keys: PackedStringArray = ["A", "B", "C"]
	for ci: int in range(mini(3, raw_choices.size())):
		if not (raw_choices[ci] is Dictionary):
			continue
		var ch: Dictionary = raw_choices[ci] as Dictionary
		var eff_d: Dictionary = (ch.get("effects", {}) as Dictionary).duplicate(true) if ch.get("effects") is Dictionary else {}
		formatted_choices.append({
			"idx": ci,
			"key": choice_keys[ci],
			"label": str(ch.get("label", "Phương án %s" % choice_keys[ci])),
			"directive_title": str(ch.get("directive_title", "")),
			"summary": str(ch.get("summary", "")),
			"reaction_a": _format_debate_tokens(str(ch.get("reaction_a", "")), metrics),
			"reaction_b": _format_debate_tokens(str(ch.get("reaction_b", "")), metrics),
			"effects": eff_d,
			"highlighted_by_third": (ci == 2 and _debate_third_requested),
		})

	var active_prof: Dictionary = opener_prof
	var active_line: String = opener_line
	var phase_label: String = "1. Báo Cáo Tình Hình"
	var cam_mode: String = "speaker"
	var cmd_title: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Đại tá Quốc Thông"

	match _debate_phase:
		1:
			phase_label = "1. Báo Cáo Mở Đầu"
			active_prof = opener_prof
			active_line = opener_line
			cam_mode = "speaker"
		2:
			phase_label = "2. Đề Xuất Phương Án A"
			active_prof = sp_a_prof
			active_line = line_a
			cam_mode = "speaker"
		3:
			phase_label = "3. Phản Biện & Phương Án B"
			active_prof = sp_b_prof
			active_line = line_b
			cam_mode = "speaker"
		4:
			if _debate_third_requested:
				phase_label = "4. Ý Kiến Thứ 3 & Chốt Nghị Quyết"
				active_prof = sp_c_prof
				active_line = line_c
				cam_mode = "speaker"
			else:
				phase_label = "4. Tổng Hợp & Quyết Định Chủ Tọa"
				active_prof = {
					"npc_id": "",
					"name": cmd_title,
					"rank": "Đại tá",
					"base_name": "Quốc Thông",
					"title": "Chỉ huy trưởng Quần đảo Trường Sa",
				}
				active_line = "Các đồng chí đã nêu rõ hai luồng ý kiến. Chủ tọa có thể nghe thêm ý kiến thứ 3 hoặc quyết định ban hành Phương án A, B, C ngay lúc này."
				cam_mode = "commander"
		5:
			phase_label = "5. Đã Thông Qua Nghị Quyết"
			active_prof = {
				"npc_id": "",
				"name": cmd_title,
				"rank": "Đại tá",
				"base_name": "Quốc Thông",
				"title": "Chỉ huy trưởng Quần đảo Trường Sa",
			}
			active_line = str(_debate_commit_result.get("toast", ""))
			cam_mode = "wide"

	var react_a_dict: Dictionary = {}
	var react_b_dict: Dictionary = {}
	if _debate_phase == 5 and _debate_chosen_idx >= 0 and _debate_chosen_idx < formatted_choices.size():
		var chosen_ch: Dictionary = formatted_choices[_debate_chosen_idx]
		react_a_dict = {
			"npc_id": sp_a_id,
			"name": str(sp_a_prof["name"]),
			"rank": str(sp_a_prof["rank"]),
			"title": str(sp_a_prof["title"]),
			"line": str(chosen_ch["reaction_a"]),
		}
		react_b_dict = {
			"npc_id": sp_b_id,
			"name": str(sp_b_prof["name"]),
			"rank": str(sp_b_prof["rank"]),
			"title": str(sp_b_prof["title"]),
			"line": str(chosen_ch["reaction_b"]),
		}

	var opener_pack: Dictionary = opener_prof.duplicate()
	opener_pack["line"] = opener_line
	var sp_a_pack: Dictionary = sp_a_prof.duplicate()
	sp_a_pack["line"] = line_a
	var sp_b_pack: Dictionary = sp_b_prof.duplicate()
	sp_b_pack["line"] = line_b
	var sp_c_pack: Dictionary = sp_c_prof.duplicate()
	sp_c_pack["line"] = line_c

	return {
		"active": _debate_active,
		"phase": _debate_phase,
		"phase_label": phase_label,
		"meeting_type": mtype,
		"meeting_title": str(mdef["title"]),
		"meeting_short_title": str(mdef["short_title"]),
		"topic_id": str(_debate_topic.get("id", "")),
		"topic_title": str(_debate_topic.get("title", "")),
		"context_tag": str(_debate_topic.get("context_tag", "general")),
		"speaker_npc_id": str(active_prof.get("npc_id", "")),
		"speaker_name": str(active_prof.get("name", "")),
		"speaker_rank": str(active_prof.get("rank", "")),
		"speaker_base_name": str(active_prof.get("base_name", "")),
		"speaker_title": str(active_prof.get("title", "")),
		"dialogue_line": active_line,
		"camera_mode": cam_mode,
		"can_ask_third": ((_debate_phase == 3 or _debate_phase == 4) and not _debate_third_requested),
		"third_requested": _debate_third_requested,
		"opener": opener_pack,
		"speaker_a": sp_a_pack,
		"speaker_b": sp_b_pack,
		"speaker_c": sp_c_pack,
		"choices": formatted_choices,
		"chosen_idx": _debate_chosen_idx,
		"chosen_directive_title": str(_debate_commit_result.get("directive_title", "")),
		"chosen_summary": str(_debate_commit_result.get("summary", "")),
		"reaction_a": react_a_dict,
		"reaction_b": react_b_dict,
		"already_rewarded_today": bool(_debate_commit_result.get("already_rewarded_today", false)),
		"toast": str(_debate_commit_result.get("toast", "")),
		"live_metrics": metrics.duplicate(true),
		"attendees": _get_attendees_for_type(mtype),
	}


func advance_debate_step() -> Dictionary:
	if not _debate_active or _debate_topic.is_empty():
		return get_live_debate_state()
	if _debate_phase < 4:
		_debate_phase += 1
	return get_live_debate_state()


func request_third_opinion() -> Dictionary:
	if not _debate_active or _debate_topic.is_empty():
		return get_live_debate_state()
	if _debate_phase >= 1 and _debate_phase <= 4:
		_debate_third_requested = true
		_debate_phase = 4
	return get_live_debate_state()


func commit_debate_decision(choice_idx: int) -> Dictionary:
	if not _debate_active or _debate_topic.is_empty():
		return {
			"ok": false,
			"phase": 0,
			"toast": "[PHÒNG HỌP TẦNG 2] Chưa có phiên thảo luận trực tiếp nào đang mở.",
		}
	if _debate_phase == 5 and not _debate_commit_result.is_empty():
		var already_out: Dictionary = get_live_debate_state()
		already_out["ok"] = true
		already_out["directive_title"] = str(_debate_commit_result.get("directive_title", ""))
		already_out["summary"] = str(_debate_commit_result.get("summary", ""))
		already_out["diary_id"] = str(_debate_commit_result.get("diary_id", ""))
		already_out["already_rewarded_today"] = bool(_debate_commit_result.get("already_rewarded_today", false))
		already_out["toast"] = str(_debate_commit_result.get("toast", ""))
		return already_out

	var raw_choices_v: Variant = _debate_topic.get("choices", [])
	var raw_choices: Array = raw_choices_v as Array if raw_choices_v is Array else []
	if raw_choices.is_empty():
		return {
			"ok": false,
			"phase": _debate_phase,
			"toast": "[PHÒNG HỌP TẦNG 2] Dữ liệu phương án nghị quyết không hợp lệ.",
		}

	var mtype: String = _debate_meeting_type if MEETING_DEFS.has(_debate_meeting_type) else "daily_briefing"
	var mdef: Dictionary = _get_meeting_def(mtype)
	var clamped_idx: int = clampi(choice_idx, 0, raw_choices.size() - 1)
	var chosen: Dictionary = raw_choices[clamped_idx] as Dictionary
	var dir_title: String = str(chosen.get("directive_title", chosen.get("label", "Nghị quyết Sở Chỉ Huy")))
	var effect_summary: String = str(chosen.get("summary", ""))
	var diary_id: String = str(mdef.get("diary_id", "d39"))
	var topic_id: String = str(_debate_topic.get("id", ""))
	var already_rewarded_today: bool = bool(_rewarded_types_today.get(mtype, false)) or bool(_concluded_types_today.get(mtype, false))

	if not already_rewarded_today:
		var eff_v: Variant = chosen.get("effects", {})
		var eff: Dictionary = eff_v as Dictionary if eff_v is Dictionary else {}
		var p_delta: float = float(eff.get("prestige", 0.0))
		var m_delta: float = float(eff.get("morale", 0.0))
		var fuel_d: int = int(eff.get("fuel_delta", 0))
		var rat_d: int = int(eff.get("rations_delta", 0))
		var wat_d: int = int(eff.get("water_delta", 0))
		var buff_id: String = str(eff.get("buff_id", "")).strip_edges()
		var buff_days: int = int(eff.get("buff_days", 0))
		var merit_amt: int = int(eff.get("merit_amount", 0))
		var merit_grp: String = str(eff.get("merit_group", "all")).strip_edges()
		var radar_sec: float = float(eff.get("radar_scan_sec", 0.0))

		if GameState != null:
			if absf(p_delta) > 0.001:
				GameState.add_prestige(p_delta)
			if absf(m_delta) > 0.001:
				GameState.add_morale(m_delta)
			if fuel_d != 0:
				GameState.add_warehouse_stock("fuel", fuel_d)
			if rat_d != 0:
				GameState.add_warehouse_stock("rations", rat_d)
			if wat_d != 0:
				GameState.add_warehouse_stock("water", wat_d)
			if radar_sec > 0.0:
				GameState.trigger_radar_long_scan(radar_sec)
		if merit_amt != 0 and IslandCommandManager != null and is_instance_valid(IslandCommandManager):
			if IslandCommandManager.has_method("grant_bulk_merit"):
				IslandCommandManager.call("grant_bulk_merit", merit_amt, merit_grp if not merit_grp.is_empty() else "all", dir_title)
		if not buff_id.is_empty() and buff_days > 0:
			_grant_buff(buff_id, buff_days)

		if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
			if IslandLifeEvents.has_method("unlock_diary_entry"):
				IslandLifeEvents.call("unlock_diary_entry", diary_id)
			elif IslandLifeEvents.has_method("unlock_diary"):
				IslandLifeEvents.call("unlock_diary", diary_id)
		_rewarded_types_today[mtype] = true
		_meetings_concluded_total += 1
	else:
		effect_summary = "Đã hoàn thành chỉ đạo trong ngày - không cộng thưởng lặp lại"

	_record_recent_issue_id(topic_id)
	_concluded_types_today[mtype] = true
	_last_concluded_short_title = str(mdef.get("short_title", ""))

	_active = false
	_reminding = false
	_active_type = ""
	_start_hour = 0.0
	_end_hour = 0.0
	_active_start_abs_hour = 0.0
	_active_end_abs_hour = 0.0
	_is_manual = false
	_is_storm_emergency = false

	var cmd_lbl: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Thủ Trưởng"
	var toast_msg: String = (
		"[NGHỊ QUYẾT %s] %s tổng kết phiên bổ sung: %s (%s)."
		if already_rewarded_today
		else "[NGHỊ QUYẾT %s] %s ban hành: %s (%s)!"
	) % [
		str(mdef["short_title"]).to_upper(),
		cmd_lbl,
		dir_title,
		effect_summary,
	]
	_debate_chosen_idx = clamped_idx
	_debate_phase = 5
	_pending_phase5_dismiss_emit = true
	_debate_commit_result = {
		"ok": true,
		"type": mtype,
		"topic_id": topic_id,
		"directive_title": dir_title,
		"diary_id": diary_id,
		"summary": effect_summary,
		"already_rewarded_today": already_rewarded_today,
		"toast": toast_msg,
	}
	_announce(toast_msg)

	var state_out: Dictionary = get_live_debate_state()
	state_out["ok"] = true
	state_out["directive_title"] = dir_title
	state_out["summary"] = effect_summary
	state_out["diary_id"] = diary_id
	state_out["already_rewarded_today"] = already_rewarded_today
	state_out["toast"] = toast_msg
	return state_out


func cancel_live_debate_session() -> void:
	var should_emit_dismiss: bool = _pending_phase5_dismiss_emit
	_pending_phase5_dismiss_emit = false
	_debate_active = false
	_debate_phase = 0
	_debate_meeting_type = ""
	_debate_topic.clear()
	_debate_third_requested = false
	_debate_chosen_idx = -1
	_debate_commit_result.clear()
	_debate_live_metrics.clear()
	if should_emit_dismiss:
		meeting_state_changed.emit(get_meeting_state())


# ==============================================================================
# PUBLIC API — MAINLAND DELEGATION SCHEDULE (CAPITAL GUEST HOUSE)
# ==============================================================================
func _get_delegation_theme_for_day(day_num: int) -> Dictionary:
	var idx: int = int(maxi(0, day_num - 1) / 3) % DELEGATION_THEMES.size()
	return DELEGATION_THEMES[idx]


func get_delegation_state() -> Dictionary:
	var cur_day: int = _get_cur_day()
	var theme: Dictionary = _get_delegation_theme_for_day(cur_day)
	var transport: String = _delegation_transport_override if not _delegation_transport_override.is_empty() else str(theme["default_transport"])
	return {
		"active": _delegation_active and not _delegation_received_today,
		"title": str(theme["title"]),
		"leader_name": str(theme["leader_name"]),
		"transport_label": transport,
		"received_today": _delegation_received_today,
		"location_hint": DELEGATION_LOCATION_HINT,
		"total_received": _delegation_total_received,
		"from_save_load": _in_save_load_emit,
	}


func trigger_delegation_arrival(transport_label: String = "") -> void:
	var cur_day: int = _get_cur_day()
	if cur_day != _tracked_day:
		_rollover_day(cur_day)
	if _delegation_received_today:
		return
	var cur_hour: float = _get_cur_hour()
	if cur_hour >= 18.5:
		return
	var clean_tr: String = transport_label.strip_edges()
	if not clean_tr.is_empty():
		_delegation_transport_override = clean_tr
	_delegation_manual_active = true
	_delegation_manual_start_abs_hour = float(cur_day) * 24.0 + cur_hour
	var was_active: bool = _delegation_active
	_delegation_active = true
	if not was_active or not _delegation_announced_today:
		_delegation_announced_today = true
		var st: Dictionary = get_delegation_state()
		_announce("[NHÀ KHÁCH THỦ ĐÔ] %s (Trưởng đoàn: %s) vừa cập đảo bằng %s! Mời Thủ Trưởng ghé Phòng Tiếp Khách Tầng 1 Nhà Khách Thủ Đô đón tiếp." % [
			str(st["title"]),
			str(st["leader_name"]),
			str(st["transport_label"]),
		])
	delegation_state_changed.emit(get_delegation_state())


func conduct_delegation_reception() -> Dictionary:
	var cur_day: int = _get_cur_day()
	if cur_day != _tracked_day:
		_rollover_day(cur_day)
	_evaluate_delegation(cur_day, _get_cur_hour(), false)

	if _delegation_received_today:
		return {
			"ok": false,
			"already_received": true,
			"toast": "[NHÀ KHÁCH THỦ ĐÔ] Hôm nay Thủ Trưởng đã đón tiếp đoàn công tác đất liền chu đáo rồi! Đoàn đang tham quan đảo và nghỉ ngơi tại Nhà Khách.",
		}

	if not _delegation_active:
		return {
			"ok": false,
			"no_delegation": true,
			"toast": "[NHÀ KHÁCH THỦ ĐÔ] Hiện chưa có đoàn công tác đất liền nào mới tới đảo. Lịch đón đoàn định kỳ vào Thứ 3 & Thứ 6 (08:30 - 16:30) hoặc khi tàu HQ-571 / chuyên cơ C-295M cập đảo!",
		}

	var st_before: Dictionary = get_delegation_state()
	if GameState != null:
		GameState.add_prestige(4.0)
		GameState.add_morale(3.0)
	if IslandLifeEvents != null and is_instance_valid(IslandLifeEvents):
		if IslandLifeEvents.has_method("unlock_diary_entry"):
			IslandLifeEvents.call("unlock_diary_entry", "d42")
		elif IslandLifeEvents.has_method("unlock_diary"):
			IslandLifeEvents.call("unlock_diary", "d42")

	_delegation_received_today = true
	_delegation_manual_active = false
	_delegation_manual_start_abs_hour = -1.0
	_delegation_active = false
	_delegation_total_received += 1

	var cmd_lbl: String = GameState.get_commander_titled_name() if (GameState != null and GameState.has_method("get_commander_titled_name")) else "Thủ Trưởng"
	var toast_msg: String = "[NHÀ KHÁCH THỦ ĐÔ] %s đã đón tiếp trọng thị %s (Trưởng đoàn: %s · %s)! (+4 Uy tín · +3 Quân dân)" % [
		cmd_lbl,
		str(st_before["title"]),
		str(st_before["leader_name"]),
		str(st_before["transport_label"]),
	]
	_announce(toast_msg)
	delegation_state_changed.emit(get_delegation_state())
	return {
		"ok": true,
		"title": str(st_before["title"]),
		"leader_name": str(st_before["leader_name"]),
		"transport_label": str(st_before["transport_label"]),
		"prestige_delta": 4.0,
		"morale_delta": 3.0,
		"diary_id": "d42",
		"toast": toast_msg,
	}


# ==============================================================================
# PUBLIC API — UPCOMING CALENDAR SCHEDULE
# ==============================================================================
func get_upcoming_schedule(days_ahead: int = 7) -> Array[Dictionary]:
	var count: int = clampi(days_ahead, 1, 30)
	var base_day: int = _get_cur_day()
	var out: Array[Dictionary] = []

	for offset: int in range(count):
		var d: int = base_day + offset
		var cal: Dictionary = _get_calendar_for_day(d)
		var weekday_idx: int = int(cal.get("weekday_idx", 1))
		var dom: int = int(cal.get("day", 4))
		var day_events: Array[Dictionary] = []

		if _is_type_scheduled_on_date("daily_briefing", weekday_idx, dom):
			day_events.append({
				"kind": "meeting",
				"type": "daily_briefing",
				"time_label": "07:30 - 08:30",
				"title": str((MEETING_DEFS["daily_briefing"] as Dictionary)["title"]),
				"short_title": str((MEETING_DEFS["daily_briefing"] as Dictionary)["short_title"]),
				"location": "Phòng Họp Tầng 2 · Sở Chỉ Huy",
				"done": (offset == 0) and bool(_concluded_types_today.get("daily_briefing", false)),
			})

		if weekday_idx == 2 or weekday_idx == 5:
			var theme: Dictionary = _get_delegation_theme_for_day(d)
			day_events.append({
				"kind": "delegation",
				"type": "mainland_delegation",
				"time_label": "08:30 - 16:30",
				"title": str(theme["title"]),
				"short_title": "Đón Đoàn Công Tác Đất Liền",
				"location": "Nhà Khách Thủ Đô (Tầng 1)",
				"done": (offset == 0) and _delegation_received_today,
			})

		if _is_type_scheduled_on_date("party_committee", weekday_idx, dom):
			day_events.append({
				"kind": "meeting",
				"type": "party_committee",
				"time_label": "14:00 - 15:30",
				"title": str((MEETING_DEFS["party_committee"] as Dictionary)["title"]),
				"short_title": str((MEETING_DEFS["party_committee"] as Dictionary)["short_title"]),
				"location": "Phòng Họp Tầng 2 · Sở Chỉ Huy",
				"done": (offset == 0) and bool(_concluded_types_today.get("party_committee", false)),
			})
		elif _is_type_scheduled_on_date("joint_ops_briefing", weekday_idx, dom):
			day_events.append({
				"kind": "meeting",
				"type": "joint_ops_briefing",
				"time_label": "14:00 - 15:30",
				"title": str((MEETING_DEFS["joint_ops_briefing"] as Dictionary)["title"]),
				"short_title": str((MEETING_DEFS["joint_ops_briefing"] as Dictionary)["short_title"]),
				"location": "Phòng Họp Tầng 2 · Sở Chỉ Huy",
				"done": (offset == 0) and bool(_concluded_types_today.get("joint_ops_briefing", false)),
			})

		out.append({
			"day_count": d,
			"is_today": offset == 0,
			"weekday_idx": weekday_idx,
			"weekday_label": str(cal.get("weekday_label", "")),
			"weekday_short": str(cal.get("weekday_short", "")),
			"date_short": str(cal.get("date_short", "")),
			"date_full": str(cal.get("date_full", "")),
			"display_short": str(cal.get("display_short", "")),
			"display_full": str(cal.get("display_full", "")),
			"events": day_events,
		})

	return out


# ==============================================================================
# SERIALIZATION & NEW-GAME RESET (SCHEMA v12, 100% BACKWARD COMPATIBLE)
# ==============================================================================
func export_save_dict() -> Dictionary:
	_prune_expired_buffs()
	var concluded_list: Array[String] = []
	for k_v: Variant in _concluded_types_today.keys():
		if bool(_concluded_types_today[k_v]):
			concluded_list.append(str(k_v))
	var rewarded_list: Array[String] = []
	for rk_v: Variant in _rewarded_types_today.keys():
		if bool(_rewarded_types_today[rk_v]):
			rewarded_list.append(str(rk_v))
	var closed_list: Array[String] = []
	for k_v: Variant in _auto_closed_types_today.keys():
		if bool(_auto_closed_types_today[k_v]):
			closed_list.append(str(k_v))
	var recent_issues_list: Array[String] = []
	for ri: int in range(_recent_issue_ids.size()):
		recent_issues_list.append(_recent_issue_ids[ri])
	return {
		"tracked_day": _tracked_day,
		"concluded_types_today": concluded_list,
		"rewarded_types_today": rewarded_list,
		"auto_closed_types_today": closed_list,
		"storm_meeting_triggered_today": _storm_meeting_triggered_today,
		"meetings_concluded_total": _meetings_concluded_total,
		"active_buffs": _active_buffs.duplicate(true),
		"recent_issue_ids": recent_issues_list,
		"delegation_received_today": _delegation_received_today,
		"delegation_manual_active": _delegation_manual_active,
		"delegation_manual_start_abs_hour": _delegation_manual_start_abs_hour,
		"delegation_transport_override": _delegation_transport_override,
		"delegation_total_received": _delegation_total_received,
		"active_manual": _active and _is_manual,
		"active_type": _active_type if (_active and _is_manual) else "",
		"active_start_abs_hour": _active_start_abs_hour if (_active and _is_manual) else 0.0,
		"active_end_abs_hour": _active_end_abs_hour if (_active and _is_manual) else 0.0,
	}


func import_save_dict(data: Dictionary) -> void:
	_active = false
	_reminding = false
	_active_type = ""
	_start_hour = 0.0
	_end_hour = 0.0
	_active_start_abs_hour = 0.0
	_active_end_abs_hour = 0.0
	_is_manual = false
	_is_storm_emergency = false
	_manual_cooldown_left = 0.0
	_meetings_concluded_total = 0
	_last_concluded_short_title = ""
	_tracked_day = _get_cur_day()
	_concluded_types_today.clear()
	_rewarded_types_today.clear()
	_auto_closed_types_today.clear()
	_reminded_types_today.clear()
	_storm_meeting_triggered_today = false
	_active_buffs.clear()
	_recent_issue_ids = PackedStringArray()
	_pending_phase5_dismiss_emit = false
	cancel_live_debate_session()
	_delegation_active = false
	_delegation_manual_active = false
	_delegation_manual_start_abs_hour = -1.0
	_delegation_received_today = false
	_delegation_announced_today = false
	_delegation_transport_override = ""
	_delegation_total_received = 0
	_poll_accum = 0.0

	if not data.is_empty():
		var saved_day: int = maxi(1, int(data.get("tracked_day", _tracked_day)))
		_meetings_concluded_total = maxi(0, int(data.get("meetings_concluded_total", 0)))
		_delegation_total_received = maxi(0, int(data.get("delegation_total_received", 0)))

		var ri_v: Variant = data.get("recent_issue_ids")
		if ri_v is Array:
			for ri_item: Variant in (ri_v as Array):
				var ri_str: String = str(ri_item).strip_edges()
				if not ri_str.is_empty():
					_record_recent_issue_id(ri_str)
		elif ri_v is PackedStringArray:
			for ri_item2: String in (ri_v as PackedStringArray):
				var ri_str2: String = ri_item2.strip_edges()
				if not ri_str2.is_empty():
					_record_recent_issue_id(ri_str2)

		var buffs_v: Variant = data.get("active_buffs")
		if buffs_v is Dictionary:
			var bd_all: Dictionary = buffs_v as Dictionary
			for bk_v: Variant in bd_all.keys():
				var bk: String = str(bk_v).strip_edges()
				var bv: Variant = bd_all[bk_v]
				if not bk.is_empty() and bv is Dictionary:
					var b_entry: Dictionary = bv as Dictionary
					_active_buffs[bk] = {
						"id": bk,
						"label": str(b_entry.get("label", BUFF_LABELS_VI.get(bk, bk))),
						"expires_day": maxi(1, int(b_entry.get("expires_day", saved_day))),
						"expires_hour": float(b_entry.get("expires_hour", 0.0)),
					}

		if saved_day == _tracked_day:
			var ct_v: Variant = data.get("concluded_types_today")
			if ct_v is Array:
				for item: Variant in (ct_v as Array):
					var ts: String = str(item).strip_edges()
					if MEETING_DEFS.has(ts):
						_concluded_types_today[ts] = true
						_rewarded_types_today[ts] = true
			var rt_v: Variant = data.get("rewarded_types_today")
			if rt_v is Array:
				for item_r: Variant in (rt_v as Array):
					var tsr: String = str(item_r).strip_edges()
					if MEETING_DEFS.has(tsr):
						_rewarded_types_today[tsr] = true
			var ac_v: Variant = data.get("auto_closed_types_today")
			if ac_v is Array:
				for item2: Variant in (ac_v as Array):
					var ts2: String = str(item2).strip_edges()
					if MEETING_DEFS.has(ts2):
						_auto_closed_types_today[ts2] = true
			_storm_meeting_triggered_today = bool(data.get("storm_meeting_triggered_today", false))
			_delegation_received_today = bool(data.get("delegation_received_today", false))
			_delegation_manual_active = bool(data.get("delegation_manual_active", false)) and not _delegation_received_today
			_delegation_manual_start_abs_hour = float(data.get("delegation_manual_start_abs_hour", -1.0)) if _delegation_manual_active else -1.0
			_delegation_transport_override = str(data.get("delegation_transport_override", "")).strip_edges()

			var saved_manual: bool = bool(data.get("active_manual", false))
			var saved_type: String = str(data.get("active_type", "")).strip_edges()
			var saved_end_abs: float = float(data.get("active_end_abs_hour", 0.0))
			var saved_start_abs: float = float(data.get("active_start_abs_hour", 0.0))
			if saved_manual and MEETING_DEFS.has(saved_type) and saved_end_abs > _get_cur_abs_hour():
				_active = true
				_reminding = false
				_active_type = saved_type
				_is_manual = true
				_active_start_abs_hour = saved_start_abs
				_active_end_abs_hour = saved_end_abs
				_start_hour = fposmod(saved_start_abs, 24.0)
				_end_hour = fposmod(saved_end_abs, 24.0)

	_prune_expired_buffs()
	_in_save_load_emit = true
	_evaluate_schedules(false)
	meeting_state_changed.emit(get_meeting_state())
	delegation_state_changed.emit(get_delegation_state())
	_in_save_load_emit = false


func reset_for_new_game() -> void:
	import_save_dict({})
