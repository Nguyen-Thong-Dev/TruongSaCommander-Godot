extends Node
class_name AirfieldATCController

## V6.2.0 Wave 1 — Central Dual-Use Airfield ATC Controller for Truong Sa Runway 09/27.
## Manages conflict-free Runway 09/27 locking & queue, airspace modes
## ("CIVIL_MILITARY" | "MILITARY_LOCKDOWN" | "STORM_HOLD" auto-triggered when GameState.storm_factor > 0.60),
## live fleet registry & FIDS/Radar telemetry snapshots (CASA-212, VN-8618, EC-225, UAV-01, ready for C-295M / AEW&C),
## runway lighting override, synchronized airfield METAR/wind vectors, and Commander priority sortie dispatch.
## Metal iOS 60 FPS Guardrails: Zero per-frame allocations in _process(), full cleanup in _exit_tree(), 0 Unicode emoji.

signal atc_clearance_issued(msg: String)
signal airspace_mode_changed(mode: String)
signal runway_lock_changed(locked_by: String)
signal runway_lights_override_changed(forced_on: bool)

const MODE_CIVIL_MILITARY: String = "CIVIL_MILITARY"
const MODE_MILITARY_LOCKDOWN: String = "MILITARY_LOCKDOWN"
const MODE_STORM_HOLD: String = "STORM_HOLD"

const STORM_HOLD_ENTER_THRESHOLD: float = 0.60
const STORM_HOLD_CLEAR_THRESHOLD: float = 0.48
const RUNWAY_LOCK_TIMEOUT_SEC: float = 180.0
const POLL_INTERVAL_SEC: float = 0.25

const DEFAULT_FLEET_ORDER: PackedStringArray = ["casa212", "vn8618", "ec225", "uav01"]

var runway_locked_by: String = ""
var runway_lock_purpose: String = "" # "" | "TAKEOFF" | "LANDING"
var airspace_mode: String = MODE_CIVIL_MILITARY
var runway_lights_override: bool = false

var _user_airspace_mode: String = MODE_CIVIL_MILITARY
var _storm_hold_active: bool = false
var _runway_lock_timer: float = 0.0
var _poll_accum: float = 0.0
var _anim_t: float = 0.0
var _wind_dir_rad: float = 1.134464 # ~065 deg NE monsoon

## Pre-allocated queue & fleet records (mutated in-place during polling to keep _process zero-alloc)
var _runway_queue: Array[Dictionary] = []
var _fleet_records: Dictionary = {} # aircraft_id -> Dictionary
var _fleet_order: Array[String] = []
var _aircraft_nodes: Dictionary = {} # aircraft_id -> Node

## World aircraft references for live polling
var _game_state: Node = null
var _casa212: Node = null
var _dk1_heli: Node = null
var _ec225: Node = null
var _airfield_uav: Node = null

## Cached landing approach tracking for dynamic PAPI-4 lamps (Head 09 & Head 27)
var _landing_rwy09_id: String = ""
var _landing_rwy27_id: String = ""

## Pre-allocated zero-alloc scratch dictionary for UAV-01 polling via fill_uav01_c4isr_unit()
var _uav01_poll_scratch: Dictionary = {
	"pos": Vector3(-116.0, 2.52, -274.5),
	"alt_m": 0.0,
	"knots": 0.0,
	"active": false,
	"status": "STANDBY",
}


func _ready() -> void:
	add_to_group("airfield_atc_controller")
	_game_state = get_node_or_null("/root/GameState")
	_ensure_default_fleet_entries()
	_sync_storm_hold_state(false)


func _exit_tree() -> void:
	_runway_queue.clear()
	_fleet_records.clear()
	_fleet_order.clear()
	_aircraft_nodes.clear()
	_game_state = null
	_casa212 = null
	_dk1_heli = null
	_ec225 = null
	_airfield_uav = null
	runway_locked_by = ""
	runway_lock_purpose = ""
	_landing_rwy09_id = ""
	_landing_rwy27_id = ""
	_uav01_poll_scratch.clear()


func reset_for_new_game() -> void:
	runway_locked_by = ""
	runway_lock_purpose = ""
	_runway_lock_timer = 0.0
	_runway_queue.clear()
	_landing_rwy09_id = ""
	_landing_rwy27_id = ""
	_user_airspace_mode = MODE_CIVIL_MILITARY
	_storm_hold_active = false
	airspace_mode = MODE_CIVIL_MILITARY
	runway_lights_override = false
	_poll_accum = 0.0
	runway_lock_changed.emit("")
	airspace_mode_changed.emit(airspace_mode)
	runway_lights_override_changed.emit(false)
	_sync_storm_hold_state(false)
	_poll_bound_aircraft()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt

	# Smoothly drift Northeast monsoon wind vector (shared 1:1 by Windsocks, ATC Radar & HUD METAR)
	var storm_f := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
	var base_deg := 65.0 + storm_f * 20.0 + sin(_anim_t * 0.07) * 9.0
	_wind_dir_rad = deg_to_rad(base_deg)

	var cine_playing := _game_state != null and bool(_game_state.get("cinematic_playing"))
	if not runway_locked_by.is_empty() and not cine_playing:
		_runway_lock_timer += dt
		if _runway_lock_timer >= RUNWAY_LOCK_TIMEOUT_SEC:
			var stale := runway_locked_by
			runway_locked_by = ""
			runway_lock_purpose = ""
			_runway_lock_timer = 0.0
			runway_lock_changed.emit("")
			atc_clearance_issued.emit("[ATC 09/27] Tự động giải phóng khóa đường băng quá hạn (%s) -> TRỐNG." % stale)

	# Auto-prune stale un-refreshed queue entries (e.g. aborted takeoffs/approaches) after 15s so airfield can never deadlock
	if not _runway_queue.is_empty() and not cine_playing:
		for qi in range(_runway_queue.size() - 1, -1, -1):
			var last_t := float(_runway_queue[qi].get("last_seen_t", _anim_t))
			if _anim_t - last_t > 15.0:
				_runway_queue.remove_at(qi)

	_poll_accum += dt
	if _poll_accum >= POLL_INTERVAL_SEC:
		_poll_accum = 0.0
		_sync_storm_hold_state(true)
		_poll_bound_aircraft()


# ==============================================================================
# WORLD BINDING & AIRCRAFT REGISTRATION
# ==============================================================================
func bind_world_aircraft(casa212: Node, dk1_heli: Node, ec225: Node, airfield_uav: Node) -> void:
	_casa212 = casa212
	_dk1_heli = dk1_heli
	_ec225 = ec225
	_airfield_uav = airfield_uav

	if _casa212 != null:
		_aircraft_nodes["casa212"] = _casa212
	if _dk1_heli != null:
		_aircraft_nodes["vn8618"] = _dk1_heli
	if _ec225 != null:
		_aircraft_nodes["ec225"] = _ec225
	if _airfield_uav != null:
		_aircraft_nodes["uav01"] = _airfield_uav

	_ensure_default_fleet_entries()
	_poll_bound_aircraft()


func register_aircraft(id: String, meta: Dictionary) -> void:
	if id.is_empty():
		return
	var callsign := str(meta.get("callsign", id.to_upper()))
	var short_cs := str(meta.get("short_callsign", callsign))
	var role := str(meta.get("role", "MILITARY")).to_upper()
	var schedule := str(meta.get("schedule", "THEO LỆNH"))
	var mission_vi := str(meta.get("mission_vi", "NHIỆM VỤ KHÔNG LƯU"))
	var stand_id := str(meta.get("stand_id", "APRON"))
	var phase_vi := str(meta.get("phase_vi", "Đậu sân đỗ"))
	var pos: Vector3 = meta.get("pos", Vector3(16.0, 2.58, -294.0)) as Vector3
	var alt_m := float(meta.get("alt_m", 0.0))
	var knots := float(meta.get("knots", 0.0))

	if meta.has("node_ref") and meta["node_ref"] is Node:
		_aircraft_nodes[id] = meta["node_ref"] as Node

	if _fleet_records.has(id):
		var rec: Dictionary = _fleet_records[id] as Dictionary
		rec["callsign"] = callsign
		rec["short_callsign"] = short_cs
		rec["role"] = role
		rec["schedule"] = schedule
		rec["mission_vi"] = mission_vi
		rec["stand_id"] = stand_id
		if meta.has("phase_vi"):
			rec["phase_vi"] = phase_vi
		if meta.has("pos"):
			rec["pos"] = pos
		if meta.has("alt_m"):
			rec["alt_m"] = alt_m
		if meta.has("knots"):
			rec["knots"] = knots
		_refresh_derived_status(rec)
	else:
		var rec := {
			"id": id,
			"callsign": callsign,
			"short_callsign": short_cs,
			"role": role,
			"schedule": schedule,
			"mission_vi": mission_vi,
			"stand_id": stand_id,
			"phase_vi": phase_vi,
			"status_short": "SẴN SÀNG",
			"color_tag": "green",
			"pos": pos,
			"alt_m": alt_m,
			"knots": knots,
			"active": false,
		}
		_refresh_derived_status(rec)
		_fleet_records[id] = rec
		if not _fleet_order.has(id):
			_fleet_order.append(id)


func update_aircraft_status(id: String, phase_vi: String, stand_id: String, pos: Vector3, alt_m: float, knots: float) -> void:
	if id.is_empty():
		return
	if not _fleet_records.has(id):
		register_aircraft(id, {
			"callsign": id.to_upper(),
			"short_callsign": id.to_upper(),
			"stand_id": stand_id,
			"phase_vi": phase_vi,
			"pos": pos,
			"alt_m": alt_m,
			"knots": knots,
		})
		return
	var rec: Dictionary = _fleet_records[id] as Dictionary
	rec["phase_vi"] = phase_vi
	rec["stand_id"] = stand_id
	rec["pos"] = pos
	rec["alt_m"] = maxf(alt_m, 0.0)
	rec["knots"] = maxf(knots, 0.0)
	_refresh_derived_status(rec)


func set_aircraft_landing_state(id: String, landing_rwy09: bool, landing_rwy27: bool = false) -> void:
	if landing_rwy09:
		_landing_rwy09_id = id
	elif _landing_rwy09_id == id:
		_landing_rwy09_id = ""

	if landing_rwy27:
		_landing_rwy27_id = id
	elif _landing_rwy27_id == id:
		_landing_rwy27_id = ""


func get_landing_aircraft_pos(runway_end: int) -> Vector3:
	var lid := _landing_rwy09_id if runway_end == 9 else _landing_rwy27_id
	if lid.is_empty() or not _fleet_records.has(lid):
		return Vector3.INF
	var rec: Dictionary = _fleet_records[lid] as Dictionary
	return rec.get("pos", Vector3.INF) as Vector3


func has_landing_aircraft(runway_end: int) -> bool:
	var lid := _landing_rwy09_id if runway_end == 9 else _landing_rwy27_id
	return not lid.is_empty() and _fleet_records.has(lid)


# ==============================================================================
# RUNWAY 09/27 LOCK & QUEUE MANAGEMENT (ZERO CONFLICT)
# ==============================================================================
func request_takeoff_clearance(callsign: String, priority_override: int = -1) -> bool:
	var cs := callsign.strip_edges()
	if cs.is_empty():
		return false

	# Already holds runway lock
	if runway_locked_by == cs:
		return true

	# Storm hold blocks all new takeoffs for safety (do not enqueue deadlocked takeoff requests during storm hold)
	if airspace_mode == MODE_STORM_HOLD:
		_remove_from_queue(cs)
		return false

	# Military lockdown restricts civilian departures while allowing military sorties
	if airspace_mode == MODE_MILITARY_LOCKDOWN and not _is_military_callsign(cs):
		_enqueue_unique(cs, "TAKEOFF", 0, true)
		return false

	var req_prio := priority_override if priority_override >= 0 else 1

	if runway_locked_by.is_empty():
		if _runway_queue.is_empty() or _has_higher_or_equal_queue_turn(cs, req_prio):
			_remove_from_queue(cs)
			runway_locked_by = cs
			runway_lock_purpose = "TAKEOFF"
			_runway_lock_timer = 0.0
			runway_lock_changed.emit(runway_locked_by)
			atc_clearance_issued.emit(
				"[ATC 09/27] %s: Đã cấp huấn lệnh cất cánh ĐB 09 (gió %03d/%02dkt)." % [cs, get_wind_dir_deg(), get_wind_knots()]
			)
			return true

	_enqueue_unique(cs, "TAKEOFF", req_prio)
	return false


func request_landing_clearance(callsign: String) -> bool:
	var cs := callsign.strip_edges()
	if cs.is_empty():
		return false

	if runway_locked_by == cs:
		return true

	# Landing aircraft always receive top safety priority (even during STORM_HOLD so airborne craft can recover!)
	if runway_locked_by.is_empty():
		_remove_from_queue(cs)
		runway_locked_by = cs
		runway_lock_purpose = "LANDING"
		_runway_lock_timer = 0.0
		runway_lock_changed.emit(runway_locked_by)
		atc_clearance_issued.emit(
			"[ATC 09/27] %s: Đường băng 09 thông thoáng, cấp phép hạ cánh (QNH %d hPa)." % [cs, get_qnh_hpa()]
		)
		return true

	_enqueue_unique(cs, "LANDING", 3)
	return false


func release_runway(callsign: String) -> void:
	var cs := callsign.strip_edges()
	if not cs.is_empty():
		_remove_from_queue(cs)
	if runway_locked_by.is_empty():
		return
	if cs.is_empty() or runway_locked_by == cs:
		var prev := runway_locked_by
		runway_locked_by = ""
		runway_lock_purpose = ""
		_runway_lock_timer = 0.0
		runway_lock_changed.emit("")
		atc_clearance_issued.emit("[ATC 09/27] %s đã thoát đường băng -> ĐB 09/27 TRỐNG." % prev)


func refresh_runway_lock(callsign: String) -> void:
	if runway_locked_by.is_empty():
		return
	if runway_locked_by == callsign:
		_runway_lock_timer = 0.0
		return
	var cs := callsign.strip_edges()
	if not cs.is_empty() and runway_locked_by == cs:
		_runway_lock_timer = 0.0


func is_runway_busy() -> bool:
	return not runway_locked_by.is_empty()


func get_hold_short_red() -> bool:
	return is_runway_busy() or airspace_mode == MODE_STORM_HOLD


func get_runway_queue_count() -> int:
	return _runway_queue.size()


# ==============================================================================
# COMMANDER CONTROLS (AIRSPACE MODE, LIGHTS OVERRIDE, PRIORITY SORTIE)
# ==============================================================================
func set_airspace_mode(mode: String, emit_notice: bool = true) -> void:
	var m := mode.strip_edges().to_upper()
	if m != MODE_CIVIL_MILITARY and m != MODE_MILITARY_LOCKDOWN and m != MODE_STORM_HOLD:
		return

	if m == MODE_CIVIL_MILITARY or m == MODE_MILITARY_LOCKDOWN:
		_user_airspace_mode = m
		var storm_f := float(_game_state.get("storm_factor")) if _game_state != null else 0.0
		if storm_f > STORM_HOLD_ENTER_THRESHOLD:
			_storm_hold_active = true
			if airspace_mode != MODE_STORM_HOLD:
				airspace_mode = MODE_STORM_HOLD
				airspace_mode_changed.emit(airspace_mode)
			if emit_notice:
				atc_clearance_issued.emit(
					"[ATC 09/27] Đang BÃO LỚN (Tạm Hoãn Do Bão)! Đã lưu chế độ chờ: %s." % get_airspace_mode_label_vi(_user_airspace_mode)
				)
			return
		_storm_hold_active = false
		if airspace_mode != m:
			airspace_mode = m
			if airspace_mode == MODE_MILITARY_LOCKDOWN:
				_downgrade_non_military_queue_for_lockdown()
			airspace_mode_changed.emit(airspace_mode)
			if emit_notice:
				atc_clearance_issued.emit("[ATC 09/27] Chuyển chế độ không phận -> %s." % get_airspace_mode_label_vi(airspace_mode))
		return

	# Explicit STORM_HOLD
	if airspace_mode != MODE_STORM_HOLD:
		airspace_mode = MODE_STORM_HOLD
		airspace_mode_changed.emit(airspace_mode)
		if emit_notice:
			atc_clearance_issued.emit("[ATC 09/27] Kích hoạt TẠM HOÃN KHÔNG PHẬN DO BÃO (STOP BAR ĐỎ).")


func toggle_civil_military_mode(emit_notice: bool = true) -> String:
	var next_mode := MODE_MILITARY_LOCKDOWN if _user_airspace_mode == MODE_CIVIL_MILITARY else MODE_CIVIL_MILITARY
	set_airspace_mode(next_mode, emit_notice)
	return airspace_mode


func get_user_airspace_mode() -> String:
	return _user_airspace_mode


func get_airspace_mode_label_vi(mode_override: String = "") -> String:
	var m := airspace_mode if mode_override.is_empty() else mode_override
	match m:
		MODE_MILITARY_LOCKDOWN:
			return "Phong Tỏa Quân Sự"
		MODE_STORM_HOLD:
			return "Tạm Hoãn Do Bão"
		_:
			return "Dân Sự - Quân Sự"


func get_airspace_mode_short_vi() -> String:
	match airspace_mode:
		MODE_MILITARY_LOCKDOWN:
			return "PHONG TỎA QS"
		MODE_STORM_HOLD:
			return "HOÃN BÃO"
		_:
			return "DÂN SỰ - QS"


func toggle_runway_lights_override() -> bool:
	runway_lights_override = not runway_lights_override
	runway_lights_override_changed.emit(runway_lights_override)
	if runway_lights_override:
		atc_clearance_issued.emit("[ATC 09/27] Đã BẬT CƯỠNG BỨC toàn bộ hệ thống đèn đường băng 09/27 & đèn xoay ATC.")
	else:
		atc_clearance_issued.emit("[ATC 09/27] Đèn đường băng 09/27 trở về chế độ TỰ ĐỘNG theo thời tiết/đêm.")
	return runway_lights_override


func is_runway_lights_forced() -> bool:
	return runway_lights_override


func are_runway_lights_bright() -> bool:
	if runway_lights_override:
		return true
	if _game_state == null:
		return false
	var nf := float(_game_state.get("night_factor"))
	var rf := float(_game_state.get("rain_factor"))
	var sf := float(_game_state.get("storm_factor"))
	return nf > 0.25 or rf > 0.35 or sf > 0.35


func dispatch_priority_sortie(aircraft_id: String) -> bool:
	var aid := aircraft_id.strip_edges().to_lower()
	if aid.is_empty():
		aid = "casa212"

	if airspace_mode == MODE_STORM_HOLD:
		atc_clearance_issued.emit("[ATC 09/27] Từ chối cất cánh khẩn: Không phận đang TẠM HOÃN DO BÃO (gió %d kt)!" % get_wind_knots())
		return false

	var target_node: Node = _aircraft_nodes.get(aid, null) as Node
	if target_node == null and (aid == "casa212" or aid.contains("casa")):
		target_node = _casa212
		aid = "casa212"
	elif target_node == null and (aid == "vn8618" or aid.contains("8618")):
		target_node = _dk1_heli
		aid = "vn8618"

	if target_node == null or not is_instance_valid(target_node):
		atc_clearance_issued.emit("[ATC 09/27] Không tìm thấy tàu bay '%s' để cấp lệnh xuất kích." % aircraft_id)
		return false

	var cs := aid.to_upper()
	if _fleet_records.has(aid):
		cs = str((_fleet_records[aid] as Dictionary).get("callsign", cs))

	if target_node.has_method("force_recon_sortie"):
		var res_v: Variant = target_node.call("force_recon_sortie")
		var ok_r := true if res_v == null else bool(res_v)
		if ok_r:
			atc_clearance_issued.emit("[ATC 09/27] Đã cấp lệnh CẤT CÁNH KHẨN cho %s -> Kiểm tra ĐB 09!" % cs)
		else:
			atc_clearance_issued.emit("[ATC 09/27] %s hiện đang thực hiện nhiệm vụ hoặc chưa sẵn sàng cất cánh." % cs)
		return ok_r
	if target_node.has_method("trigger_priority_sortie"):
		var ok := bool(target_node.call("trigger_priority_sortie"))
		if ok:
			atc_clearance_issued.emit("[ATC 09/27] Đã cấp lệnh CẤT CÁNH KHẨN cho %s!" % cs)
		else:
			atc_clearance_issued.emit("[ATC 09/27] %s hiện đang thực hiện nhiệm vụ trên không hoặc chưa sẵn sàng." % cs)
		return ok
	if target_node.has_method("trigger_supply_sortie_now"):
		var ok2 := bool(target_node.call("trigger_supply_sortie_now"))
		if ok2:
			atc_clearance_issued.emit("[ATC 09/27] Đã cấp lệnh cất cánh tiếp tế khẩn cho %s!" % cs)
		else:
			atc_clearance_issued.emit("[ATC 09/27] %s hiện đang thực hiện nhiệm vụ trên không." % cs)
		return ok2

	return false


# ==============================================================================
# LIVE FIDS, SNAPSHOT & METAR DATA ACCESSORS
# ==============================================================================
func get_fids_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for aid in _fleet_order:
		if _fleet_records.has(aid):
			out.append(_fleet_records[aid] as Dictionary)
	return out


func get_active_flights_snapshot() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for aid in _fleet_order:
		if _fleet_records.has(aid):
			out.append(_fleet_records[aid] as Dictionary)
	return out


func get_fleet_count() -> int:
	return _fleet_order.size()


func get_fleet_record_at(idx: int) -> Dictionary:
	if idx < 0 or idx >= _fleet_order.size():
		return {}
	return _fleet_records.get(_fleet_order[idx], {}) as Dictionary


func get_wind_dir_rad() -> float:
	return _wind_dir_rad


func get_wind_dir_deg() -> int:
	return int(round(fposmod(rad_to_deg(_wind_dir_rad), 360.0))) % 360


func get_wind_knots() -> int:
	var ws := float(_game_state.get("wind_strength")) if _game_state != null else 0.45
	return maxi(2, roundi(ws * 20.0))


func get_qnh_hpa() -> int:
	if _game_state == null:
		return 1013
	var rf := float(_game_state.get("rain_factor"))
	var sf := float(_game_state.get("storm_factor"))
	return roundi(1013.0 - rf * 4.0 - sf * 14.0)


func get_visibility_str() -> String:
	if _game_state == null:
		return "10KM CLR"
	var sf := float(_game_state.get("storm_factor"))
	var rf := float(_game_state.get("rain_factor"))
	if sf > 0.55:
		return "2KM TS"
	if rf > 0.35:
		return "5KM RA"
	return "10KM CLR"


func get_metar_summary() -> String:
	return "GIÓ %03d/%02dKT | QNH %d HPA | TẦM NHÌN %s" % [
		get_wind_dir_deg(),
		get_wind_knots(),
		get_qnh_hpa(),
		get_visibility_str(),
	]


func get_runway_status_vi() -> String:
	if airspace_mode == MODE_STORM_HOLD:
		if is_runway_busy():
			return "HOÃN BÃO · ĐANG HẠ: %s" % runway_locked_by
		return "TẠM HOÃN DO BÃO (STOP BAR ĐỎ)"
	if is_runway_busy():
		var verb := "HẠ CÁNH" if runway_lock_purpose == "LANDING" else "CẤT CÁNH"
		return "ĐANG BẬN (%s: %s)" % [verb, runway_locked_by]
	return "TRỐNG · THÔNG THOÁNG"


# ==============================================================================
# INTERNAL HELPERS (ZERO-ALLOC POLLING & QUEUE)
# ==============================================================================
func _ensure_default_fleet_entries() -> void:
	if not _fleet_records.has("casa212"):
		register_aircraft("casa212", {
			"callsign": "CASA-212 8981",
			"short_callsign": "CASA-212",
			"role": "MILITARY",
			"schedule": "07:30",
			"mission_vi": "TUẦN TRA BIỂN",
			"stand_id": "APRON-W",
			"phase_vi": "Đậu sân đỗ",
			"pos": Vector3(16.0, 2.57, -294.0),
			"alt_m": 0.0,
			"knots": 0.0,
		})
	if not _fleet_records.has("vn8618"):
		register_aircraft("vn8618", {
			"callsign": "VN-8618",
			"short_callsign": "VN-8618",
			"role": "MILITARY",
			"schedule": "09:30/15:30",
			"mission_vi": "TIẾP TẾ DK1/15",
			"stand_id": "PAD-E2",
			"phase_vi": "Đậu Sân Đỗ Tiếp Tế",
			"pos": Vector3(156.0, 2.66, -266.0),
			"alt_m": 0.0,
			"knots": 0.0,
		})
	if not _fleet_records.has("ec225"):
		register_aircraft("ec225", {
			"callsign": "EC-225",
			"short_callsign": "EC-225",
			"role": "MILITARY",
			"schedule": "TRỰC 24/7",
			"mission_vi": "CỨU HỘ - CƠ ĐỘNG",
			"stand_id": "PAD-E1",
			"phase_vi": "Sẵn sàng tại Sân đỗ H",
			"pos": Vector3(128.0, 2.66, -266.0),
			"alt_m": 0.0,
			"knots": 0.0,
		})
	if not _fleet_records.has("uav01"):
		register_aircraft("uav01", {
			"callsign": "UAV-01",
			"short_callsign": "UAV-01",
			"role": "MILITARY",
			"schedule": "TRỰC CHIẾN",
			"mission_vi": "TRINH SÁT KHÔNG LƯU",
			"stand_id": "UAV-H1",
			"phase_vi": "Trực sẵn sàng",
			"pos": Vector3(-116.0, 2.52, -274.5),
			"alt_m": 0.0,
			"knots": 0.0,
		})


func _sync_storm_hold_state(emit_notice: bool) -> void:
	if _game_state == null:
		return
	var sf := float(_game_state.get("storm_factor"))
	if not _storm_hold_active and sf > STORM_HOLD_ENTER_THRESHOLD:
		_storm_hold_active = true
		if airspace_mode != MODE_STORM_HOLD:
			airspace_mode = MODE_STORM_HOLD
			airspace_mode_changed.emit(airspace_mode)
			if emit_notice:
				atc_clearance_issued.emit("[ATC 09/27] CẢNH BÁO BÃO LỚN: Tự động kích hoạt TẠM HOÃN KHÔNG PHẬN (STOP BAR ĐỎ).")
	elif _storm_hold_active and sf < STORM_HOLD_CLEAR_THRESHOLD:
		_storm_hold_active = false
		if airspace_mode == MODE_STORM_HOLD:
			airspace_mode = _user_airspace_mode
			if airspace_mode == MODE_MILITARY_LOCKDOWN:
				_downgrade_non_military_queue_for_lockdown()
			airspace_mode_changed.emit(airspace_mode)
			if emit_notice:
				atc_clearance_issued.emit("[ATC 09/27] Bão đã tan: Khôi phục không phận -> %s." % get_airspace_mode_label_vi(airspace_mode))


func _poll_bound_aircraft() -> void:
	# VN-8618 Autonomous DK1/15 & Oil Rig Resupply / Crew Helicopter
	if _dk1_heli != null and is_instance_valid(_dk1_heli):
		var vn_pos := (_dk1_heli as Node3D).global_position
		var vn_alt := maxf(vn_pos.y - 2.66, 0.0)
		var vn_lbl := str(_dk1_heli.call("get_status_label")) if _dk1_heli.has_method("get_status_label") else "Đậu Sân Đỗ Tiếp Tế"
		var vn_air := bool(_dk1_heli.call("is_airborne")) if _dk1_heli.has_method("is_airborne") else false
		var vn_phase := str(_dk1_heli.call("get_phase")) if _dk1_heli.has_method("get_phase") else "parked_island"
		var vn_kts := float(_dk1_heli.call("get_airspeed_knots")) if _dk1_heli.has_method("get_airspeed_knots") else (70.0 if vn_air else 0.0)
		if not _dk1_heli.has_method("get_airspeed_knots") and (vn_phase == "unloading_dk1" or vn_phase == "landing_island" or vn_phase == "takeoff_island"):
			vn_kts = 12.0 if vn_phase != "unloading_dk1" else 0.0
		var vn_stand := "AIR" if vn_air else "PAD-E2"
		if vn_phase == "unloading_dk1":
			vn_stand = "GIÀN ĐẠI HÙNG-TS" if vn_pos.z > 2000.0 else "DK1/15"
		update_aircraft_status("vn8618", vn_lbl, vn_stand, vn_pos, vn_alt, vn_kts)

	# EC-225 Commander Helicopter
	if _ec225 != null and is_instance_valid(_ec225):
		var ec_pos := (_ec225 as Node3D).global_position
		var ec_mode := int(_ec225.get("_flight_mode"))
		var ec_alt := 0.0 if ec_mode == 0 else maxf(ec_pos.y - 2.66, 0.0)
		var ec_lbl := str(_ec225.call("get_status_label")) if _ec225.has_method("get_status_label") else "Sẵn sàng tại Sân đỗ H"
		var ec_spd_mps := float(_ec225.get("_cur_speed_mps"))
		var ec_kts := ec_spd_mps * 1.94384
		var ec_pad_stand := "GIÀN ĐẠI HÙNG-TS" if ec_pos.z > 2000.0 else ("DK1/15" if ec_pos.z > 600.0 else "PAD-E1")
		var ec_stand := ec_pad_stand if (ec_mode == 0 or ec_alt <= 3.5) else "AIR"
		update_aircraft_status("ec225", ec_lbl, ec_stand, ec_pos, ec_alt, ec_kts)

	# UAV-01 Reconnaissance Drone (zero-alloc in-place fill!)
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		if _airfield_uav.has_method("fill_uav01_c4isr_unit"):
			_airfield_uav.call("fill_uav01_c4isr_unit", _uav01_poll_scratch)
			var uav_active := bool(_uav01_poll_scratch.get("active", false))
			var uav_pos: Vector3 = _uav01_poll_scratch.get("pos", Vector3(-116.0, 2.52, -274.5)) as Vector3
			var uav_alt := float(_uav01_poll_scratch.get("alt_m", 0.0))
			var uav_kts := float(_uav01_poll_scratch.get("knots", 0.0))
			var uav_mode := str(_uav01_poll_scratch.get("status", "STANDBY"))
			var uav_phase := "Trực sẵn sàng"
			var uav_stand := "UAV-H1"
			if uav_active:
				if uav_mode == "MANUAL":
					uav_phase = "Điều khiển tay"
					uav_stand = "AIR"
				elif uav_mode == "RTH":
					uav_phase = "Quay về quỹ đạo"
					uav_stand = "AIR"
				elif uav_mode == "TAXI_OUT":
					uav_phase = "Lăn ra đường băng 09"
					uav_stand = "TWY"
				elif uav_mode == "TAKEOFF":
					uav_phase = "Chạy đà cất cánh ĐB 09"
					uav_stand = "RWY-09"
				elif uav_mode == "CLIMB":
					uav_phase = "Lấy độ cao tuần tra"
					uav_stand = "AIR"
				elif uav_mode == "APPROACH":
					uav_phase = "Tiếp cận hạ cánh ĐB 09"
					uav_stand = "AIR"
				elif uav_mode == "LANDING":
					uav_phase = "Tiếp đất giảm tốc ĐB 09"
					uav_stand = "RWY-09"
				elif uav_mode == "TAXI_IN":
					uav_phase = "Lăn về Hangar UAV"
					uav_stand = "TWY"
				else:
					uav_phase = "Tuần tra biển đảo"
					uav_stand = "AIR"
			update_aircraft_status("uav01", uav_phase, uav_stand, uav_pos, uav_alt, uav_kts)
		elif _airfield_uav.has_method("get_uav01_telemetry"):
			var uav_tel_v: Variant = _airfield_uav.call("get_uav01_telemetry")
			if uav_tel_v is Dictionary:
				var uav_tel := uav_tel_v as Dictionary
				var uav_active := bool(uav_tel.get("active", false))
				var uav_pos: Vector3 = uav_tel.get("pos", Vector3(-116.0, 2.52, -274.5)) as Vector3
				var uav_alt := float(uav_tel.get("altitude_m", 0.0))
				var uav_kmh := float(uav_tel.get("speed_kmh", 0.0))
				var uav_mode := str(uav_tel.get("mode", "STANDBY"))
				var uav_phase := "Trực sẵn sàng"
				var uav_stand := "UAV-H1"
				if uav_active:
					if uav_mode == "MANUAL":
						uav_phase = "Điều khiển tay"
						uav_stand = "AIR"
					elif uav_mode == "RTH":
						uav_phase = "Quay về quỹ đạo"
						uav_stand = "AIR"
					elif uav_mode == "TAXI_OUT":
						uav_phase = "Lăn ra đường băng 09"
						uav_stand = "TWY"
					elif uav_mode == "TAKEOFF":
						uav_phase = "Chạy đà cất cánh ĐB 09"
						uav_stand = "RWY-09"
					elif uav_mode == "CLIMB":
						uav_phase = "Lấy độ cao tuần tra"
						uav_stand = "AIR"
					elif uav_mode == "APPROACH":
						uav_phase = "Tiếp cận hạ cánh ĐB 09"
						uav_stand = "AIR"
					elif uav_mode == "LANDING":
						uav_phase = "Tiếp đất giảm tốc ĐB 09"
						uav_stand = "RWY-09"
					elif uav_mode == "TAXI_IN":
						uav_phase = "Lăn về Hangar UAV"
						uav_stand = "TWY"
					else:
						uav_phase = "Tuần tra biển đảo"
						uav_stand = "AIR"
				update_aircraft_status("uav01", uav_phase, uav_stand, uav_pos, uav_alt, uav_kmh * 0.539957)


func _refresh_derived_status(rec: Dictionary) -> void:
	var ph := str(rec.get("phase_vi", "")).to_lower()
	var alt := float(rec.get("alt_m", 0.0))
	var kts := float(rec.get("knots", 0.0))
	var active := alt > 2.0 or kts > 2.5
	rec["active"] = active

	if ph.contains("chờ") or ph.contains("hoãn"):
		rec["status_short"] = "CHỜ ATC"
		rec["color_tag"] = "amber"
	elif ph.contains("cất cánh") or ph.contains("chạy đà") or ph.contains("tăng lực"):
		rec["status_short"] = "CẤT CÁNH"
		rec["color_tag"] = "amber"
	elif ph.contains("hạ cánh") or ph.contains("tiếp cận") or ph.contains("tiếp đất") or ph.contains("xả đà"):
		rec["status_short"] = "HẠ CÁNH"
		rec["color_tag"] = "cyan"
	elif ph.contains("lăn"):
		rec["status_short"] = "LĂN ĐÀ"
		rec["color_tag"] = "amber"
	elif ph.contains("bốc dỡ") or ph.contains("thả hàng") or ph.contains("đón/trả") or ph.contains("đón/giao") or ph.contains("tiếp nhận") or ph.contains("đón kíp"):
		rec["status_short"] = "TẠI GIÀN" if str(rec.get("stand_id", "")).contains("ĐẠI HÙNG") else "BỐC DỠ DK1"
		rec["color_tag"] = "amber"
	elif active or ph.contains("tuần") or ph.contains("bay") or ph.contains("điều khiển"):
		rec["status_short"] = "ĐANG BAY"
		rec["color_tag"] = "green"
	elif ph.contains("khởi động"):
		rec["status_short"] = "KHỞI ĐỘNG"
		rec["color_tag"] = "amber"
	elif ph.contains("nạp dầu") or ph.contains("tái trang bị"):
		rec["status_short"] = "TÁI TRANG BỊ"
		rec["color_tag"] = "amber"
	else:
		rec["status_short"] = "SẴN SÀNG"
		rec["color_tag"] = "green"


func _is_military_callsign(cs: String) -> bool:
	var up := cs.to_upper()
	# Priority military combat/recon/SAR/MEDEVAC flights cleared during MODE_MILITARY_LOCKDOWN
	if up.contains("SU-30") or up.contains("SU30") or up.contains("8581") or up.contains("8582"):
		return true
	if up.contains("AEW") or up.contains("CASA") or up.contains("UAV") or up.contains("EC-225") or up.contains("EC225") or up.contains("MEDEVAC"):
		return true
	# Routine resupply helicopter VN-8618 held during MODE_MILITARY_LOCKDOWN
	if up.contains("VN-8618") or up.contains("VN8618"):
		return false
	# Routine C-295M transport held during MODE_MILITARY_LOCKDOWN unless operating urgent MEDEVAC mission
	if up.contains("C-295") or up.contains("C295") or up.contains("8901"):
		var c295_node: Node = _aircraft_nodes.get("c295m", null) as Node
		if c295_node != null and is_instance_valid(c295_node) and c295_node.has_method("is_medevac_mission"):
			return bool(c295_node.call("is_medevac_mission"))
		if _fleet_records.has("c295m"):
			return str((_fleet_records["c295m"] as Dictionary).get("mission_vi", "")).to_upper().contains("MEDEVAC")
		return false
	for aid in _fleet_order:
		var rec: Dictionary = _fleet_records.get(aid, {}) as Dictionary
		if str(rec.get("callsign", "")).to_upper() == up:
			var role := str(rec.get("role", "MILITARY")).to_upper()
			if role == "CIVIL" or role == "TRANSPORT":
				return str(rec.get("mission_vi", "")).to_upper().contains("MEDEVAC")
			return true
	return false


func _downgrade_non_military_queue_for_lockdown() -> void:
	for i in range(_runway_queue.size()):
		var entry: Dictionary = _runway_queue[i]
		if str(entry.get("purpose", "")) != "TAKEOFF":
			continue
		var cs := str(entry.get("callsign", ""))
		if not _is_military_callsign(cs):
			entry["priority"] = 0


func _enqueue_unique(callsign: String, purpose: String, priority: int, allow_downgrade: bool = false) -> void:
	if allow_downgrade and priority < 0:
		_remove_from_queue(callsign)
		return
	for i in range(_runway_queue.size()):
		if str(_runway_queue[i].get("callsign", "")) == callsign:
			_runway_queue[i]["last_seen_t"] = _anim_t
			var cur_prio := int(_runway_queue[i].get("priority", 0))
			if allow_downgrade or priority > cur_prio:
				_runway_queue[i]["priority"] = priority
				_runway_queue[i]["purpose"] = purpose
			return
	_runway_queue.append({
		"callsign": callsign,
		"purpose": purpose,
		"priority": priority,
		"last_seen_t": _anim_t,
	})


func _remove_from_queue(callsign: String) -> void:
	for i in range(_runway_queue.size() - 1, -1, -1):
		if str(_runway_queue[i].get("callsign", "")) == callsign:
			_runway_queue.remove_at(i)


func _has_higher_or_equal_queue_turn(callsign: String, priority: int) -> bool:
	var seen_self := false
	for entry in _runway_queue:
		var cs := str(entry.get("callsign", ""))
		if cs == callsign:
			seen_self = true
			continue
		if airspace_mode == MODE_MILITARY_LOCKDOWN and str(entry.get("purpose", "")) == "TAKEOFF" and not _is_military_callsign(cs):
			continue
		var e_prio := int(entry.get("priority", 0))
		if not seen_self:
			if e_prio >= priority:
				return false
		else:
			if e_prio > priority:
				return false
	return true
