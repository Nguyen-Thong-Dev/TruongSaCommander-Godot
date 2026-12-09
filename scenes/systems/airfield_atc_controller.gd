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
signal helipad_lock_changed(locked_by: String)
signal runway_lights_override_changed(forced_on: bool)

const MODE_CIVIL_MILITARY: String = "CIVIL_MILITARY"
const MODE_MILITARY_LOCKDOWN: String = "MILITARY_LOCKDOWN"
const MODE_STORM_HOLD: String = "STORM_HOLD"

const STORM_HOLD_ENTER_THRESHOLD: float = 0.60
const STORM_HOLD_CLEAR_THRESHOLD: float = 0.48
const RUNWAY_LOCK_TIMEOUT_SEC: float = 180.0
const HELIPAD_LOCK_TIMEOUT_SEC: float = 60.0
const POLL_INTERVAL_SEC: float = 0.25
const VIP_PRIORITY: int = 10
const KNOTS_TO_KMH: float = 1.852

const DEFAULT_FLEET_ORDER: PackedStringArray = ["casa212", "vn8618", "ec225", "uav01"]

var runway_locked_by: String = ""
var runway_lock_purpose: String = "" # "" | "TAKEOFF" | "LANDING"
var helipad_locked_by: String = ""
var helipad_lock_purpose: String = "" # "" | "TAKEOFF" | "LANDING"
var airspace_mode: String = MODE_CIVIL_MILITARY
var runway_lights_override: bool = false

var _user_airspace_mode: String = MODE_CIVIL_MILITARY
var _storm_hold_active: bool = false
var _runway_lock_timer: float = 0.0
var _helipad_lock_timer: float = 0.0
var _poll_accum: float = 0.0
var _anim_t: float = 0.0
var _wind_dir_deg: float = 45.0
var _wind_dir_rad: float = 0.78539816 # 045 deg NE monsoon (synced 1:1 with GameState)
var _wind_speed_kmh: float = 24.0

## Pre-allocated queue, Commander override & fleet records (mutated in-place during polling to keep _process zero-alloc)
var _runway_queue: Array[Dictionary] = []
var _helipad_queue: Array[Dictionary] = []
var _held_callsigns: Dictionary = {} # canonical callsign -> true
var _vip_callsigns: Dictionary = {} # canonical callsign -> true (priority = 10)
var _fleet_records: Dictionary = {} # aircraft_id -> Dictionary
var _fleet_order: Array[String] = []
var _aircraft_nodes: Dictionary = {} # aircraft_id -> Node

## World aircraft references for live polling
var _game_state: Node = null
var _casa212: Node = null
var _dk1_heli: Node = null
var _ec225: Node = null
var _airfield_uav: Node = null
var _ka27pl: Node = null
var _csb_sar: Node = null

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
	_update_wind()
	_sync_storm_hold_state(false)


func _exit_tree() -> void:
	_runway_queue.clear()
	_helipad_queue.clear()
	_held_callsigns.clear()
	_vip_callsigns.clear()
	_fleet_records.clear()
	_fleet_order.clear()
	_aircraft_nodes.clear()
	_game_state = null
	_casa212 = null
	_dk1_heli = null
	_ec225 = null
	_airfield_uav = null
	_ka27pl = null
	_csb_sar = null
	runway_locked_by = ""
	runway_lock_purpose = ""
	helipad_locked_by = ""
	helipad_lock_purpose = ""
	_landing_rwy09_id = ""
	_landing_rwy27_id = ""
	_uav01_poll_scratch.clear()


func reset_for_new_game() -> void:
	runway_locked_by = ""
	runway_lock_purpose = ""
	_runway_lock_timer = 0.0
	helipad_locked_by = ""
	helipad_lock_purpose = ""
	_helipad_lock_timer = 0.0
	_runway_queue.clear()
	_helipad_queue.clear()
	_held_callsigns.clear()
	_vip_callsigns.clear()
	_landing_rwy09_id = ""
	_landing_rwy27_id = ""
	_user_airspace_mode = MODE_CIVIL_MILITARY
	_storm_hold_active = false
	airspace_mode = MODE_CIVIL_MILITARY
	runway_lights_override = false
	_poll_accum = 0.0
	_update_wind()
	runway_lock_changed.emit("")
	helipad_lock_changed.emit("")
	airspace_mode_changed.emit(airspace_mode)
	runway_lights_override_changed.emit(false)
	_sync_storm_hold_state(false)
	_poll_bound_aircraft()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt

	_update_wind()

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

	if not helipad_locked_by.is_empty() and not cine_playing:
		_helipad_lock_timer += dt
		if _helipad_lock_timer >= HELIPAD_LOCK_TIMEOUT_SEC:
			var stale_h := helipad_locked_by
			helipad_locked_by = ""
			helipad_lock_purpose = ""
			_helipad_lock_timer = 0.0
			helipad_lock_changed.emit("")
			atc_clearance_issued.emit("[ATC SÂN ĐỖ H] Tự động giải phóng khóa vùng trời sân đỗ quá hạn (%s) -> TRỐNG." % stale_h)

	# Auto-prune stale un-refreshed queue entries (e.g. aborted takeoffs/approaches) after 15s so airfield can never deadlock
	if not _runway_queue.is_empty() and not cine_playing:
		for qi in range(_runway_queue.size() - 1, -1, -1):
			var last_t := float(_runway_queue[qi].get("last_seen_t", _anim_t))
			if _anim_t - last_t > 15.0:
				_runway_queue.remove_at(qi)

	if not _helipad_queue.is_empty() and not cine_playing:
		for hi in range(_helipad_queue.size() - 1, -1, -1):
			var h_last_t := float(_helipad_queue[hi].get("last_seen_t", _anim_t))
			if _anim_t - h_last_t > 15.0:
				_helipad_queue.remove_at(hi)

	_poll_accum += dt
	if _poll_accum >= POLL_INTERVAL_SEC:
		_poll_accum = 0.0
		_sync_storm_hold_state(true)
		_poll_bound_aircraft()


func _update_wind() -> void:
	var base_deg: float = GameState.wind_from_deg if GameState != null else 45.0
	var base_kmh: float = GameState.wind_speed_kmh if GameState != null else 24.0
	var gust_scale: float = clampf(base_kmh / 4.0, 0.0, 1.0)
	var gust_deg: float = (sin(_anim_t * 0.23) * 2.4 + cos(_anim_t * 0.41) * 1.1) * gust_scale
	var gust_kmh: float = (sin(_anim_t * 0.31) * 1.3 + cos(_anim_t * 0.53) * 0.7) * gust_scale
	_wind_dir_deg = fposmod(base_deg + gust_deg, 360.0)
	_wind_dir_rad = deg_to_rad(_wind_dir_deg)
	_wind_speed_kmh = maxf(0.0, base_kmh + gust_kmh)


# ==============================================================================
# WORLD BINDING & AIRCRAFT REGISTRATION
# ==============================================================================
func bind_world_aircraft(
	casa212: Node,
	dk1_heli: Node,
	ec225: Node,
	airfield_uav: Node,
	ka27pl: Node = null,
	csb_sar: Node = null
) -> void:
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
	if ka27pl != null or csb_sar != null:
		register_ship_helis(ka27pl, csb_sar)
	else:
		_poll_bound_aircraft()


func register_ship_helis(ka27pl: Node, csb_sar: Node) -> void:
	if ka27pl != null and is_instance_valid(ka27pl):
		_ka27pl = ka27pl
		_aircraft_nodes["ka27pl"] = _ka27pl
	if csb_sar != null and is_instance_valid(csb_sar):
		_csb_sar = csb_sar
		_aircraft_nodes["csb_sar"] = _csb_sar
	_ensure_ship_heli_entries()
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
	var has_kmh := meta.has("speed_kmh")
	var has_kts := meta.has("knots")
	var speed_kmh := 0.0
	var knots := 0.0
	if has_kmh:
		speed_kmh = maxf(float(meta.get("speed_kmh", 0.0)), 0.0)
		knots = maxf(float(meta.get("knots", speed_kmh / KNOTS_TO_KMH)), 0.0) if has_kts else (speed_kmh / KNOTS_TO_KMH)
	else:
		knots = maxf(float(meta.get("knots", 0.0)), 0.0)
		speed_kmh = knots * KNOTS_TO_KMH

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
		if has_kmh or has_kts:
			rec["speed_kmh"] = speed_kmh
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
			"speed_kmh": speed_kmh,
			"active": false,
		}
		_refresh_derived_status(rec)
		_fleet_records[id] = rec
		if not _fleet_order.has(id):
			_fleet_order.append(id)


func update_aircraft_status(
	id: String,
	phase_vi: String,
	stand_id: String,
	pos: Vector3,
	alt_m: float,
	knots: float,
	speed_kmh_override: float = -1.0
) -> void:
	if id.is_empty():
		return
	var k_val := maxf(knots, 0.0)
	var kmh_val := maxf(speed_kmh_override, 0.0) if speed_kmh_override >= 0.0 else (k_val * KNOTS_TO_KMH)
	if not _fleet_records.has(id):
		register_aircraft(id, {
			"callsign": id.to_upper(),
			"short_callsign": id.to_upper(),
			"stand_id": stand_id,
			"phase_vi": phase_vi,
			"pos": pos,
			"alt_m": alt_m,
			"knots": k_val,
			"speed_kmh": kmh_val,
		})
		return
	var rec: Dictionary = _fleet_records[id] as Dictionary
	rec["phase_vi"] = phase_vi
	rec["stand_id"] = stand_id
	rec["pos"] = pos
	rec["alt_m"] = maxf(alt_m, 0.0)
	rec["knots"] = k_val
	rec["speed_kmh"] = kmh_val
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
# RUNWAY 09/27 & STREAM 2 HELIPAD LOCK, QUEUE & COMMANDER OVERRIDE MANAGEMENT
# ==============================================================================
func is_aircraft_held(callsign: String) -> bool:
	var cs := _normalize_callsign(callsign)
	if cs.is_empty():
		return false
	return bool(_held_callsigns.get(cs, false))


func request_takeoff_clearance(callsign: String, priority_override: int = -1) -> bool:
	var cs := _normalize_callsign(callsign)
	if cs.is_empty():
		return false

	# Already holds runway lock
	if runway_locked_by == cs:
		return true

	var is_vip := _vip_callsigns.has(cs)
	var base_prio := priority_override if priority_override >= 0 else 1
	var req_prio := VIP_PRIORITY if is_vip else base_prio

	# Commander Hold keeps aircraft at holding point in queue (updating last_seen_t)
	if is_aircraft_held(cs):
		_enqueue_unique(cs, "TAKEOFF", base_prio)
		return false

	# Storm hold blocks all new takeoffs for safety (do not enqueue deadlocked takeoff requests during storm hold)
	if airspace_mode == MODE_STORM_HOLD:
		_remove_from_queue(cs)
		return false

	# Military lockdown restricts civilian departures while allowing military sorties (or explicit VIP override)
	if airspace_mode == MODE_MILITARY_LOCKDOWN and not _is_military_callsign(cs) and not is_vip:
		_enqueue_unique(cs, "TAKEOFF", 0, true)
		return false

	if runway_locked_by.is_empty():
		if _runway_queue.is_empty() or _has_higher_or_equal_queue_turn(cs, req_prio):
			_remove_from_queue(cs)
			_vip_callsigns.erase(cs)
			runway_locked_by = cs
			runway_lock_purpose = "TAKEOFF"
			_runway_lock_timer = 0.0
			runway_lock_changed.emit(runway_locked_by)
			atc_clearance_issued.emit(
				"[ATC 09/27] %s: Đã cấp huấn lệnh cất cánh ĐB 09 (gió %03d°/%02d km/h)." % [cs, get_wind_dir_deg(), roundi(get_wind_kmh())]
			)
			return true

	_enqueue_unique(cs, "TAKEOFF", base_prio)
	return false


func request_landing_clearance(callsign: String, priority_override: int = -1) -> bool:
	var cs := _normalize_callsign(callsign)
	if cs.is_empty():
		return false

	if runway_locked_by == cs:
		return true

	var is_vip := _vip_callsigns.has(cs)
	var base_prio := _compute_landing_priority(priority_override)
	var req_prio := VIP_PRIORITY if is_vip else base_prio

	# Even emergency-landing aircraft hold in pattern if Commander explicitly enabled Hold
	if is_aircraft_held(cs):
		_enqueue_unique(cs, "LANDING", base_prio)
		return false

	# Landing aircraft receive top safety priority (even during STORM_HOLD so airborne craft can recover!)
	if runway_locked_by.is_empty():
		if _runway_queue.is_empty() or _has_higher_or_equal_queue_turn(cs, req_prio):
			_remove_from_queue(cs)
			_vip_callsigns.erase(cs)
			runway_locked_by = cs
			runway_lock_purpose = "LANDING"
			_runway_lock_timer = 0.0
			runway_lock_changed.emit(runway_locked_by)
			atc_clearance_issued.emit(
				"[ATC 09/27] %s: Đường băng 09 thông thoáng, cấp phép hạ cánh (gió %03d°/%02d km/h · QNH %d hPa)." % [
					cs, get_wind_dir_deg(), roundi(get_wind_kmh()), get_qnh_hpa()
				]
			)
			return true

	_enqueue_unique(cs, "LANDING", base_prio)
	return false


## Non-locking waiting queue registration/heartbeat for aircraft waiting on a held partner,
## flying go-around, or holding orbit so they stay stably visible & preserve FIFO turn order
## without locking runway_locked_by or helipad_locked_by.
func register_waiting_queue(callsign: String, lane: String, op_type: String, priority: int = 1) -> void:
	var cs := _normalize_callsign(callsign)
	if cs.is_empty():
		return
	var lane_lo := lane.strip_edges().to_lower()
	var is_helipad := (lane_lo == "helipad" or lane_lo == "heli" or lane_lo == "pad" or lane_lo == "h")
	var purp := op_type.strip_edges().to_upper()
	if purp.is_empty():
		purp = "TAKEOFF"

	if is_helipad:
		if helipad_locked_by == cs:
			return
		var is_emerg := _is_helipad_emergency_exempt(cs, purp)
		if airspace_mode == MODE_STORM_HOLD and not is_emerg:
			_remove_from_queue_arr(_helipad_queue, cs)
			return
		if airspace_mode == MODE_MILITARY_LOCKDOWN and purp == "TAKEOFF" and not _is_military_callsign(cs) and not is_emerg and not _vip_callsigns.has(cs):
			_enqueue_queue_unique(_helipad_queue, cs, purp, 0, true)
			return
		var h_prio := 4 if (purp.contains("MEDEVAC") or purp.contains("EVAC") or purp.contains("EMERGENCY")) else (3 if purp == "LANDING" else maxi(priority, 0))
		_enqueue_queue_unique(_helipad_queue, cs, purp, h_prio, false)
		return

	if runway_locked_by == cs:
		return
	if airspace_mode == MODE_STORM_HOLD and purp == "TAKEOFF":
		_remove_from_queue(cs)
		return
	if airspace_mode == MODE_MILITARY_LOCKDOWN and purp == "TAKEOFF" and not _is_military_callsign(cs) and not _vip_callsigns.has(cs):
		_enqueue_unique(cs, purp, 0, true)
		return
	var r_prio := _compute_landing_priority(priority) if purp == "LANDING" else maxi(priority, 0)
	_enqueue_unique(cs, purp, r_prio, false)


func clear_vip_flag(callsign: String) -> void:
	var cs := _normalize_callsign(callsign)
	if not cs.is_empty():
		_vip_callsigns.erase(cs)
	var raw := callsign.strip_edges()
	if not raw.is_empty() and raw != cs:
		_vip_callsigns.erase(raw)


func release_runway(callsign: String) -> void:
	var cs := _normalize_callsign(callsign)
	if not cs.is_empty():
		_remove_from_queue(cs)
		_vip_callsigns.erase(cs)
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
	var cs := _normalize_callsign(callsign)
	if not cs.is_empty() and runway_locked_by == cs:
		_runway_lock_timer = 0.0


func request_helipad_clearance(callsign: String, purpose: String = "TAKEOFF") -> bool:
	var cs := _normalize_callsign(callsign)
	if cs.is_empty():
		return false

	if helipad_locked_by == cs:
		return true

	var purp := purpose.strip_edges().to_upper()
	if purp.is_empty():
		purp = "TAKEOFF"

	var is_vip := _vip_callsigns.has(cs)
	var is_emerg := _is_helipad_emergency_exempt(cs, purp)
	var base_prio := 4 if (purp.contains("MEDEVAC") or purp.contains("EVAC") or purp.contains("EMERGENCY")) else (3 if purp == "LANDING" else 1)
	var req_prio := VIP_PRIORITY if is_vip else base_prio

	# Commander explicit Hold overrides everything (keeps entry refreshed in helipad queue with base priority)
	if is_aircraft_held(cs):
		_enqueue_queue_unique(_helipad_queue, cs, purp, base_prio)
		return false

	# Storm hold blocks routine helipad departures, except emergency MEDEVAC / Storm Evac / airborne landings
	if airspace_mode == MODE_STORM_HOLD and not is_emerg:
		_remove_from_queue_arr(_helipad_queue, cs)
		return false

	# Military lockdown restricts routine civilian helipad departures unless emergency or explicit VIP
	if airspace_mode == MODE_MILITARY_LOCKDOWN and purp == "TAKEOFF" and not _is_military_callsign(cs) and not is_emerg and not is_vip:
		_enqueue_queue_unique(_helipad_queue, cs, purp, 0, true)
		return false

	if helipad_locked_by.is_empty():
		if _helipad_queue.is_empty() or _has_higher_or_equal_queue_turn_in(_helipad_queue, cs, req_prio, true):
			_remove_from_queue_arr(_helipad_queue, cs)
			_vip_callsigns.erase(cs)
			helipad_locked_by = cs
			helipad_lock_purpose = purp
			_helipad_lock_timer = 0.0
			helipad_lock_changed.emit(helipad_locked_by)
			if purp == "LANDING":
				atc_clearance_issued.emit(
					"[ATC SÂN ĐỖ H] %s: Vùng trời sân đỗ trực thăng thông thoáng, cấp phép hạ cánh (gió %03d°/%02d km/h)." % [
						cs, get_wind_dir_deg(), roundi(get_wind_kmh())
					]
				)
			else:
				atc_clearance_issued.emit(
					"[ATC SÂN ĐỖ H] %s: Đã cấp phép cất cánh sân đỗ trực thăng (gió %03d°/%02d km/h)." % [
						cs, get_wind_dir_deg(), roundi(get_wind_kmh())
					]
				)
			return true

	_enqueue_queue_unique(_helipad_queue, cs, purp, base_prio)
	return false


func release_helipad(callsign: String) -> void:
	var cs := _normalize_callsign(callsign)
	if not cs.is_empty():
		_remove_from_queue_arr(_helipad_queue, cs)
		_vip_callsigns.erase(cs)
	if helipad_locked_by.is_empty():
		return
	if cs.is_empty() or helipad_locked_by == cs:
		var prev := helipad_locked_by
		helipad_locked_by = ""
		helipad_lock_purpose = ""
		_helipad_lock_timer = 0.0
		helipad_lock_changed.emit("")
		atc_clearance_issued.emit("[ATC SÂN ĐỖ H] %s đã rời vùng trời sân đỗ -> SÂN ĐỖ H TRỐNG." % prev)


func refresh_helipad_lock(callsign: String) -> void:
	if helipad_locked_by.is_empty():
		return
	if helipad_locked_by == callsign:
		_helipad_lock_timer = 0.0
		return
	var cs := _normalize_callsign(callsign)
	if not cs.is_empty() and helipad_locked_by == cs:
		_helipad_lock_timer = 0.0


func is_runway_busy() -> bool:
	return not runway_locked_by.is_empty()


func is_helipad_busy() -> bool:
	return not helipad_locked_by.is_empty()


func get_hold_short_red() -> bool:
	return is_runway_busy() or airspace_mode == MODE_STORM_HOLD


func get_runway_queue_count() -> int:
	return _runway_queue.size()


func get_helipad_queue_count() -> int:
	return _helipad_queue.size()


func get_runway_queue_snapshot() -> Array[Dictionary]:
	return _build_queue_snapshot(_runway_queue)


func get_helipad_queue_snapshot() -> Array[Dictionary]:
	return _build_queue_snapshot(_helipad_queue)


func promote_aircraft_to_front(callsign: String) -> bool:
	var cs := _normalize_callsign(callsign)
	if cs.is_empty():
		return false

	_held_callsigns.erase(cs)

	# Shipboard helicopters operate off HQ-179 / CSB 8002 decks (never leave permanent VIP flags in _vip_callsigns!)
	if _is_ship_heli_callsign(cs):
		_vip_callsigns.erase(cs)
		atc_clearance_issued.emit("[ATC HẠM TÀU] %s: Đã bỏ giữ chờ và ưu tiên sẵn sàng trên boong tàu!" % cs)
		return true

	# Stream 2 Helipad H lane (EC-225, VN-8618): compute rank & signals strictly against _helipad_queue!
	if _is_helipad_callsign(cs):
		var old_h_rank := _find_rank_in_snapshot(get_helipad_queue_snapshot(), cs)
		if old_h_rank <= 0:
			old_h_rank = maxi(_helipad_queue.size() + 1, 1)
		_vip_callsigns[cs] = true
		atc_clearance_issued.emit("[ATC SÂN ĐỖ H] Thủ trưởng ưu tiên #%d -> #1 cho %s!" % [old_h_rank, cs])
		helipad_lock_changed.emit(helipad_locked_by)
		return true

	# Stream 1 Runway 09/27 lane: compute rank & signals against _runway_queue
	var old_r_rank := _find_rank_in_snapshot(get_runway_queue_snapshot(), cs)
	if old_r_rank <= 0:
		old_r_rank = maxi(_runway_queue.size() + 1, 1)
	_vip_callsigns[cs] = true
	atc_clearance_issued.emit("[ATC 09/27] Thủ trưởng ưu tiên #%d -> #1 cho %s!" % [old_r_rank, cs])
	runway_lock_changed.emit(runway_locked_by)
	return true


func toggle_hold_aircraft(callsign: String) -> bool:
	var cs := _normalize_callsign(callsign)
	if cs.is_empty():
		return false
	if _held_callsigns.has(cs):
		_held_callsigns.erase(cs)
		atc_clearance_issued.emit("[ATC] Thủ trưởng hủy lệnh GIỮ CHỜ cho %s -> Tiếp tục vào hàng đợi!" % cs)
		return false
	_held_callsigns[cs] = true
	_vip_callsigns.erase(cs)
	atc_clearance_issued.emit("[ATC] Thủ trưởng lệnh GIỮ CHỜ tại điểm chờ cho %s!" % cs)
	return true


func force_release_runway_emergency() -> bool:
	if runway_locked_by.is_empty():
		atc_clearance_issued.emit("[ATC 09/27 · KHẨN CẤP] Đường băng 09/27 hiện đã TRỐNG · Sẵn sàng tiếp nhận ưu tiên #1!")
		return false
	var prev := runway_locked_by
	runway_locked_by = ""
	runway_lock_purpose = ""
	_runway_lock_timer = 0.0
	runway_lock_changed.emit("")
	atc_clearance_issued.emit("[ATC 09/27 · KHẨN CẤP] Thủ trưởng cưỡng bức GIẢI PHÓNG KHÓA ĐƯỜNG BĂNG 09/27 (hủy khóa %s) -> ĐB 09/27 TRỐNG!" % prev)
	return true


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


func dispatch_aircraft_now(aircraft_id: String) -> bool:
	var aid := _normalize_aircraft_id(aircraft_id)
	if aid.is_empty():
		aid = "casa212"

	if airspace_mode == MODE_STORM_HOLD:
		atc_clearance_issued.emit(
			"[ATC 09/27] Từ chối cất cánh khẩn: Không phận đang TẠM HOÃN DO BÃO (gió %03d°/%02d km/h)!" % [
				get_wind_dir_deg(), roundi(get_wind_kmh())
			]
		)
		return false

	var target_node := _resolve_aircraft_node(aid)
	if target_node == null or not is_instance_valid(target_node):
		atc_clearance_issued.emit("[ATC 09/27] Không tìm thấy tàu bay '%s' để cấp lệnh xuất kích." % aircraft_id)
		return false

	var cs := aid.to_upper()
	if _fleet_records.has(aid):
		cs = str((_fleet_records[aid] as Dictionary).get("callsign", cs))

	var is_ship_heli := _is_ship_heli_callsign(cs) or aid == "ka27pl" or aid == "csb_sar"
	var is_helipad := _is_helipad_callsign(cs) or aid == "ec225" or aid == "vn8618"

	# Clear any hold & promote to #1 BEFORE calling trigger so immediate clearance requests see VIP priority 10!
	# Shipboard helicopters do not use Runway/Helipad queues and must NEVER retain a permanent VIP flag.
	_held_callsigns.erase(cs)
	if is_ship_heli:
		_vip_callsigns.erase(cs)
	else:
		_vip_callsigns[cs] = true

	var ok := false
	match aid:
		"su30_1", "su30_2":
			if target_node.has_method("trigger_priority_sortie"):
				ok = bool(target_node.call("trigger_priority_sortie"))
			elif target_node.has_method("scramble_cap"):
				ok = bool(target_node.call("scramble_cap", "north_adiz", true))
		"c295m":
			if target_node.has_method("dispatch_supply_flight"):
				ok = bool(target_node.call("dispatch_supply_flight", false, false))
			elif target_node.has_method("force_recon_sortie"):
				ok = bool(target_node.call("force_recon_sortie"))
		"c295_aewc":
			if target_node.has_method("scramble_aewc"):
				ok = bool(target_node.call("scramble_aewc", false))
			elif target_node.has_method("trigger_priority_sortie"):
				ok = bool(target_node.call("trigger_priority_sortie"))
		"casa212":
			if target_node.has_method("force_recon_sortie"):
				var res_c: Variant = target_node.call("force_recon_sortie")
				ok = true if res_c == null else bool(res_c)
		"uav01":
			if target_node.has_method("trigger_priority_sortie"):
				ok = bool(target_node.call("trigger_priority_sortie"))
			elif target_node.has_method("force_recon_sortie"):
				var res_u: Variant = target_node.call("force_recon_sortie")
				ok = true if res_u == null else bool(res_u)
			else:
				var st_u := str(target_node.call("get_uav01_state_name")) if target_node.has_method("get_uav01_state_name") else "STANDBY"
				var cur_t := float(target_node.get("_post_manual_patrol_timer"))
				target_node.set("_post_manual_patrol_timer", maxf(cur_t, 240.0))
				ok = (st_u == "STANDBY" or st_u == "APPROACH_LANDING" or st_u == "TAXI_OUT" or st_u == "TAXI_IN")
		"vn8618":
			if target_node.has_method("trigger_supply_sortie_now"):
				ok = bool(target_node.call("trigger_supply_sortie_now"))
			elif target_node.has_method("trigger_sortie"):
				ok = bool(target_node.call("trigger_sortie", "dk1", "supply"))
		"ec225":
			var ec_mode := int(target_node.get("_flight_mode"))
			if ec_mode == 0 and target_node.has_method("start_island_tour"):
				target_node.call("start_island_tour")
				ok = true
		_:
			if target_node.has_method("force_recon_sortie"):
				var res_v: Variant = target_node.call("force_recon_sortie")
				ok = true if res_v == null else bool(res_v)
			elif target_node.has_method("trigger_priority_sortie"):
				ok = bool(target_node.call("trigger_priority_sortie"))
			elif target_node.has_method("trigger_supply_sortie_now"):
				ok = bool(target_node.call("trigger_supply_sortie_now"))

	if ok:
		if is_ship_heli:
			_vip_callsigns.erase(cs)
			atc_clearance_issued.emit("[ATC HẠM TÀU] Thủ trưởng lệnh XUẤT KÍCH KHẨN cho %s!" % cs)
		elif is_helipad:
			atc_clearance_issued.emit("[ATC SÂN ĐỖ H] Thủ trưởng lệnh XUẤT KÍCH KHẨN & ưu tiên #1 cho %s!" % cs)
			helipad_lock_changed.emit(helipad_locked_by)
		else:
			atc_clearance_issued.emit("[ATC 09/27] Thủ trưởng lệnh XUẤT KÍCH KHẨN & ưu tiên #1 cho %s!" % cs)
		return true

	# If aircraft is already queued at holding point / approach, still honor promotion to #1!
	if not is_ship_heli:
		var lane_rank := (
			_find_rank_in_snapshot(get_helipad_queue_snapshot(), cs)
			if is_helipad
			else _find_rank_in_snapshot(get_runway_queue_snapshot(), cs)
		)
		if lane_rank > 0:
			if is_helipad:
				atc_clearance_issued.emit("[ATC SÂN ĐỖ H] %s đang trong hàng đợi -> Thủ trưởng nâng ưu tiên #1!" % cs)
				helipad_lock_changed.emit(helipad_locked_by)
			else:
				atc_clearance_issued.emit("[ATC 09/27] %s đang trong hàng đợi -> Thủ trưởng nâng ưu tiên #1!" % cs)
				runway_lock_changed.emit(runway_locked_by)
			return true

	_vip_callsigns.erase(cs)
	var tag := "[ATC HẠM TÀU]" if is_ship_heli else ("[ATC SÂN ĐỖ H]" if is_helipad else "[ATC 09/27]")
	atc_clearance_issued.emit("%s %s hiện đang thực hiện nhiệm vụ trên không hoặc chưa sẵn sàng cất cánh." % [tag, cs])
	return false


func dispatch_priority_sortie(aircraft_id: String) -> bool:
	return dispatch_aircraft_now(aircraft_id)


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
	return int(round(_wind_dir_deg)) % 360


func get_wind_kmh() -> float:
	return _wind_speed_kmh


func get_wind_knots() -> int:
	return maxi(0, roundi(_wind_speed_kmh / KNOTS_TO_KMH))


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
	return "GIÓ %03d°/%02d KM/H | QNH %d HPA | TẦM NHÌN %s" % [
		get_wind_dir_deg(),
		roundi(get_wind_kmh()),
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


func _ensure_ship_heli_entries() -> void:
	if not _fleet_records.has("ka27pl"):
		register_aircraft("ka27pl", {
			"callsign": "Ka-27PL 7543",
			"short_callsign": "KA-27PL",
			"role": "MILITARY",
			"schedule": "HẠM TÀU HQ-179",
			"mission_vi": "SĂN NGẦM HQ-179",
			"stand_id": "HQ-179 DECK",
			"phase_vi": "Trong hầm chứa HQ-179",
			"pos": Vector3(433.0, 5.44, 24.5),
			"alt_m": 0.0,
			"knots": 0.0,
			"speed_kmh": 0.0,
		})
	if not _fleet_records.has("csb_sar"):
		register_aircraft("csb_sar", {
			"callsign": "CSB SAR-01",
			"short_callsign": "CSB SAR",
			"role": "MILITARY",
			"schedule": "HẠM TÀU CSB 8002",
			"mission_vi": "CỨU HỘ SAR BIỂN",
			"stand_id": "CSB 8002 DECK",
			"phase_vi": "Đậu Sàn Đáp CSB 8002",
			"pos": Vector3(236.5, 4.65, 87.5),
			"alt_m": 0.0,
			"knots": 0.0,
			"speed_kmh": 0.0,
		})


func _resolve_ship_helis_if_needed() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var found_new := false
	if _ka27pl == null or not is_instance_valid(_ka27pl):
		var ka := tree.get_first_node_in_group("ka27pl_ship_heli")
		if ka != null and is_instance_valid(ka):
			_ka27pl = ka
			_aircraft_nodes["ka27pl"] = _ka27pl
			found_new = true
	if _csb_sar == null or not is_instance_valid(_csb_sar):
		var vessels := tree.get_nodes_in_group("interactable_vehicles")
		for v in vessels:
			if v != null and is_instance_valid(v) and v.has_method("get_sar_heli"):
				var sar_v: Variant = v.call("get_sar_heli")
				if sar_v is Node and is_instance_valid(sar_v as Node):
					_csb_sar = sar_v as Node
					_aircraft_nodes["csb_sar"] = _csb_sar
					found_new = true
					break
	if found_new:
		_ensure_ship_heli_entries()


func _poll_bound_aircraft() -> void:
	# VN-8618 Autonomous DK1/15 & Oil Rig Resupply / Crew Helicopter
	if _dk1_heli != null and is_instance_valid(_dk1_heli):
		var vn_pos := (_dk1_heli as Node3D).global_position
		var vn_alt := maxf(vn_pos.y - 2.66, 0.0)
		var vn_lbl := str(_dk1_heli.call("get_status_label")) if _dk1_heli.has_method("get_status_label") else "Đậu Sân Đỗ Tiếp Tế"
		var vn_air := bool(_dk1_heli.call("is_airborne")) if _dk1_heli.has_method("is_airborne") else false
		var vn_phase := str(_dk1_heli.call("get_phase")) if _dk1_heli.has_method("get_phase") else "parked_island"
		var vn_kmh := 0.0
		var vn_kts := 0.0
		if _dk1_heli.has_method("get_airspeed_kmh"):
			vn_kmh = maxf(float(_dk1_heli.call("get_airspeed_kmh")), 0.0)
			vn_kts = vn_kmh / KNOTS_TO_KMH
		elif _dk1_heli.has_method("get_airspeed_knots"):
			vn_kts = maxf(float(_dk1_heli.call("get_airspeed_knots")), 0.0)
			vn_kmh = vn_kts * KNOTS_TO_KMH
		else:
			vn_kts = 70.0 if vn_air else 0.0
			if vn_phase == "unloading_dk1" or vn_phase == "landing_island" or vn_phase == "takeoff_island":
				vn_kts = 12.0 if vn_phase != "unloading_dk1" else 0.0
			vn_kmh = vn_kts * KNOTS_TO_KMH
		var vn_stand := "AIR" if vn_air else "PAD-E2"
		if vn_phase == "unloading_dk1":
			vn_stand = "GIÀN ĐẠI HÙNG-TS" if vn_pos.z > 2000.0 else "DK1/15"
		update_aircraft_status("vn8618", vn_lbl, vn_stand, vn_pos, vn_alt, vn_kts, vn_kmh)

	# EC-225 Commander Helicopter
	if _ec225 != null and is_instance_valid(_ec225):
		var ec_pos := (_ec225 as Node3D).global_position
		var ec_mode := int(_ec225.get("_flight_mode"))
		var ec_alt := 0.0 if ec_mode == 0 else maxf(ec_pos.y - 2.66, 0.0)
		var ec_lbl := str(_ec225.call("get_status_label")) if _ec225.has_method("get_status_label") else "Sẵn sàng tại Sân đỗ H"
		var ec_spd_mps := maxf(float(_ec225.get("_cur_speed_mps")), 0.0)
		var ec_kmh := ec_spd_mps * GameState.MPS_TO_KMH
		var ec_kts := ec_kmh / KNOTS_TO_KMH
		var ec_pad_stand := "GIÀN ĐẠI HÙNG-TS" if ec_pos.z > 2000.0 else ("DK1/15" if ec_pos.z > 600.0 else "PAD-E1")
		var ec_stand := ec_pad_stand if (ec_mode == 0 or ec_alt <= 3.5) else "AIR"
		update_aircraft_status("ec225", ec_lbl, ec_stand, ec_pos, ec_alt, ec_kts, ec_kmh)

	# UAV-01 Reconnaissance Drone (zero-alloc in-place fill!)
	if _airfield_uav != null and is_instance_valid(_airfield_uav):
		if _airfield_uav.has_method("fill_uav01_c4isr_unit"):
			_airfield_uav.call("fill_uav01_c4isr_unit", _uav01_poll_scratch)
			var uav_active := bool(_uav01_poll_scratch.get("active", false))
			var uav_pos: Vector3 = _uav01_poll_scratch.get("pos", Vector3(-116.0, 2.52, -274.5)) as Vector3
			var uav_alt := float(_uav01_poll_scratch.get("alt_m", 0.0))
			var uav_kts := maxf(float(_uav01_poll_scratch.get("knots", 0.0)), 0.0)
			var uav_kmh := uav_kts * KNOTS_TO_KMH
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
			update_aircraft_status("uav01", uav_phase, uav_stand, uav_pos, uav_alt, uav_kts, uav_kmh)
		elif _airfield_uav.has_method("get_uav01_telemetry"):
			var uav_tel_v: Variant = _airfield_uav.call("get_uav01_telemetry")
			if uav_tel_v is Dictionary:
				var uav_tel := uav_tel_v as Dictionary
				var uav_active := bool(uav_tel.get("active", false))
				var uav_pos: Vector3 = uav_tel.get("pos", Vector3(-116.0, 2.52, -274.5)) as Vector3
				var uav_alt := float(uav_tel.get("altitude_m", 0.0))
				var uav_kmh := maxf(float(uav_tel.get("speed_kmh", 0.0)), 0.0)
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
				update_aircraft_status("uav01", uav_phase, uav_stand, uav_pos, uav_alt, uav_kmh / KNOTS_TO_KMH, uav_kmh)

	# Auto-bind & poll shipborne helicopters (Ka-27PL 7543 on HQ-179 & CSB SAR-01 on CSB 8002) for 10/10 fleet visibility
	if _ka27pl == null or not is_instance_valid(_ka27pl) or _csb_sar == null or not is_instance_valid(_csb_sar):
		_resolve_ship_helis_if_needed()

	if _ka27pl != null and is_instance_valid(_ka27pl) and _ka27pl is Node3D:
		if not _fleet_records.has("ka27pl"):
			_ensure_ship_heli_entries()
		var k_pos := (_ka27pl as Node3D).global_position
		var k_air := bool(_ka27pl.call("is_airborne")) if _ka27pl.has_method("is_airborne") else (k_pos.y > 7.5)
		var k_lbl := str(_ka27pl.call("get_status_label")) if _ka27pl.has_method("get_status_label") else "Trong hầm chứa HQ-179"
		var k_vel_v: Variant = _ka27pl.get("_vel")
		var k_kmh := ((k_vel_v as Vector3).length() * GameState.MPS_TO_KMH) if (k_air and k_vel_v is Vector3) else 0.0
		var k_stand := "AIR" if k_air else "HQ-179 DECK"
		var k_alt := maxf(k_pos.y, 0.0) if k_air else 0.0
		update_aircraft_status("ka27pl", k_lbl, k_stand, k_pos, k_alt, k_kmh / KNOTS_TO_KMH, k_kmh)

	if _csb_sar != null and is_instance_valid(_csb_sar) and _csb_sar is Node3D:
		if not _fleet_records.has("csb_sar"):
			_ensure_ship_heli_entries()
		var s_pos := (_csb_sar as Node3D).global_position
		var s_air := bool(_csb_sar.call("is_airborne")) if _csb_sar.has_method("is_airborne") else (s_pos.y > 7.5)
		var s_lbl := str(_csb_sar.call("get_status_label")) if _csb_sar.has_method("get_status_label") else "Đậu Sàn Đáp CSB 8002"
		var s_vel_v: Variant = _csb_sar.get("_vel")
		var s_kmh := ((s_vel_v as Vector3).length() * GameState.MPS_TO_KMH) if (s_air and s_vel_v is Vector3) else 0.0
		var s_stand := "AIR" if s_air else "CSB 8002 DECK"
		var s_alt := maxf(s_pos.y, 0.0) if s_air else 0.0
		update_aircraft_status("csb_sar", s_lbl, s_stand, s_pos, s_alt, s_kmh / KNOTS_TO_KMH, s_kmh)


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
	if up.contains("KA-27") or up.contains("KA27") or up.contains("7543") or up.contains("CSB SAR") or up.contains("SAR-01"):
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


func _is_helipad_emergency_exempt(cs: String, purpose: String) -> bool:
	var p_up := purpose.to_upper()
	var c_up := cs.to_upper()
	if p_up == "LANDING" or p_up.contains("MEDEVAC") or p_up.contains("EVAC") or p_up.contains("EMERGENCY") or p_up.contains("RESCUE"):
		return true
	if c_up.contains("MEDEVAC") or c_up.contains("EVAC") or c_up.contains("SAR"):
		return true
	var aid := _resolve_aircraft_id_for_callsign(cs)
	if not aid.is_empty() and _fleet_records.has(aid):
		var rec: Dictionary = _fleet_records[aid] as Dictionary
		var mis := str(rec.get("mission_vi", "")).to_upper()
		var ph := str(rec.get("phase_vi", "")).to_upper()
		if mis.contains("MEDEVAC") or mis.contains("SƠ TÁN") or mis.contains("CẤP CỨU") or ph.contains("MEDEVAC") or ph.contains("SƠ TÁN") or ph.contains("CẤP CỨU"):
			return true
	if aid == "vn8618" or aid == "ec225":
		var life := get_node_or_null("/root/IslandLifeEvents")
		if life != null and (bool(life.get("oil_medevac_active")) or bool(life.get("storm_prep_rig_evac"))):
			return true
	return false


func _normalize_callsign(cs_or_id: String) -> String:
	var raw := cs_or_id.strip_edges()
	if raw.is_empty():
		return ""
	var low := raw.to_lower()
	if _fleet_records.has(low):
		return str((_fleet_records[low] as Dictionary).get("callsign", raw))
	var up := raw.to_upper()
	for aid in _fleet_order:
		var rec: Dictionary = _fleet_records.get(aid, {}) as Dictionary
		var r_cs := str(rec.get("callsign", ""))
		var r_short := str(rec.get("short_callsign", ""))
		if r_cs.to_upper() == up or (not r_short.is_empty() and r_short.to_upper() == up):
			return r_cs
	return raw


func _normalize_aircraft_id(raw_id: String) -> String:
	var low := raw_id.strip_edges().to_lower()
	if low.is_empty():
		return ""
	if _fleet_records.has(low):
		return low
	if low.contains("su30_1") or low.contains("8581"):
		return "su30_1"
	if low.contains("su30_2") or low.contains("8582"):
		return "su30_2"
	if low.contains("aew") or low.contains("8904"):
		return "c295_aewc"
	if low.contains("c295") or low.contains("8901"):
		return "c295m"
	if low.contains("casa") or low.contains("8981"):
		return "casa212"
	if low.contains("uav"):
		return "uav01"
	if low.contains("8618"):
		return "vn8618"
	if low.contains("ec225") or low.contains("ec-225"):
		return "ec225"
	if low.contains("ka27") or low.contains("ka-27") or low.contains("7543"):
		return "ka27pl"
	if low.contains("csb_sar") or low.contains("sar-01"):
		return "csb_sar"
	var mapped := _resolve_aircraft_id_for_callsign(raw_id)
	return mapped if not mapped.is_empty() else low


func _resolve_aircraft_id_for_callsign(cs: String) -> String:
	var raw := cs.strip_edges()
	if raw.is_empty():
		return ""
	var low := raw.to_lower()
	if _fleet_records.has(low):
		return low
	var up := raw.to_upper()
	for aid in _fleet_order:
		var rec: Dictionary = _fleet_records.get(aid, {}) as Dictionary
		if str(rec.get("callsign", "")).to_upper() == up or str(rec.get("short_callsign", "")).to_upper() == up:
			return aid
	return ""


func _resolve_aircraft_node(aid: String) -> Node:
	var node: Node = _aircraft_nodes.get(aid, null) as Node
	if node != null and is_instance_valid(node):
		return node
	match aid:
		"casa212":
			if _casa212 != null and is_instance_valid(_casa212):
				return _casa212
		"vn8618":
			if _dk1_heli != null and is_instance_valid(_dk1_heli):
				return _dk1_heli
		"ec225":
			if _ec225 != null and is_instance_valid(_ec225):
				return _ec225
		"uav01":
			if _airfield_uav != null and is_instance_valid(_airfield_uav):
				return _airfield_uav
			if is_inside_tree():
				var u := get_tree().get_first_node_in_group("uav_airfield_system")
				if u != null:
					_airfield_uav = u
					_aircraft_nodes["uav01"] = u
					return u
		"c295m":
			if is_inside_tree():
				var c1 := get_tree().get_first_node_in_group("c295_transport")
				if c1 != null:
					_aircraft_nodes["c295m"] = c1
					return c1
		"c295_aewc":
			if is_inside_tree():
				var c2 := get_tree().get_first_node_in_group("c295_aewc")
				if c2 != null:
					_aircraft_nodes["c295_aewc"] = c2
					return c2
		"su30_1", "su30_2":
			if is_inside_tree():
				var sq := get_tree().get_first_node_in_group("su30_squadron")
				if sq != null and is_instance_valid(sq):
					var j_idx := 0 if aid == "su30_1" else 1
					if sq.has_method("get_jet_node"):
						var jv: Variant = sq.call("get_jet_node", j_idx)
						if jv is Node and is_instance_valid(jv as Node):
							_aircraft_nodes[aid] = jv as Node
							return jv as Node
					return sq
		"ka27pl", "csb_sar":
			_resolve_ship_helis_if_needed()
			var sh_node: Node = _aircraft_nodes.get(aid, null) as Node
			if sh_node != null and is_instance_valid(sh_node):
				return sh_node
	return null


static func _compute_landing_priority(priority_override: int = -1) -> int:
	var tier := priority_override if priority_override >= 0 else 1
	return 3 + clampi(tier, 0, 3)


func _is_helipad_callsign(cs: String) -> bool:
	var aid := _normalize_aircraft_id(cs)
	if aid == "ec225" or aid == "vn8618":
		return true
	var up := cs.to_upper()
	return up.contains("EC-225") or up.contains("EC225") or up.contains("VN-8618") or up.contains("VN8618")


func _is_ship_heli_callsign(cs: String) -> bool:
	var aid := _normalize_aircraft_id(cs)
	if aid == "ka27pl" or aid == "csb_sar":
		return true
	var up := cs.to_upper()
	return up.contains("KA-27") or up.contains("KA27") or up.contains("7543") or up.contains("CSB SAR") or up.contains("SAR-01")


func _downgrade_non_military_queue_for_lockdown() -> void:
	for i in range(_runway_queue.size()):
		var entry: Dictionary = _runway_queue[i]
		if str(entry.get("purpose", "")) != "TAKEOFF":
			continue
		var cs := str(entry.get("callsign", ""))
		if not _is_military_callsign(cs) and not _vip_callsigns.has(cs):
			entry["priority"] = 0
	for j in range(_helipad_queue.size()):
		var hentry: Dictionary = _helipad_queue[j]
		if str(hentry.get("purpose", "")) != "TAKEOFF":
			continue
		var hcs := str(hentry.get("callsign", ""))
		if not _is_military_callsign(hcs) and not _is_helipad_emergency_exempt(hcs, "TAKEOFF") and not _vip_callsigns.has(hcs):
			hentry["priority"] = 0


func _enqueue_unique(callsign: String, purpose: String, priority: int, allow_downgrade: bool = false) -> void:
	_enqueue_queue_unique(_runway_queue, callsign, purpose, priority, allow_downgrade)


func _enqueue_queue_unique(queue: Array[Dictionary], callsign: String, purpose: String, priority: int, allow_downgrade: bool = false) -> void:
	if allow_downgrade and priority < 0:
		_remove_from_queue_arr(queue, callsign)
		return
	for i in range(queue.size()):
		if str(queue[i].get("callsign", "")) == callsign:
			queue[i]["last_seen_t"] = _anim_t
			if not queue[i].has("enqueued_at_t"):
				queue[i]["enqueued_at_t"] = _anim_t
			var cur_prio := int(queue[i].get("priority", 0))
			if allow_downgrade or priority > cur_prio:
				queue[i]["priority"] = priority
				queue[i]["purpose"] = purpose
			return
	queue.append({
		"callsign": callsign,
		"purpose": purpose,
		"priority": priority,
		"enqueued_at_t": _anim_t,
		"last_seen_t": _anim_t,
	})


func _remove_from_queue(callsign: String) -> void:
	_remove_from_queue_arr(_runway_queue, callsign)


func _remove_from_queue_arr(queue: Array[Dictionary], callsign: String) -> void:
	for i in range(queue.size() - 1, -1, -1):
		if str(queue[i].get("callsign", "")) == callsign:
			queue.remove_at(i)


static func _find_rank_in_snapshot(snap: Array[Dictionary], callsign: String) -> int:
	for row in snap:
		if str(row.get("callsign", "")) == callsign:
			return int(row.get("rank", 1))
	return 0


func _find_rank_in_queues(callsign: String) -> int:
	if _is_helipad_callsign(callsign):
		return _find_rank_in_snapshot(get_helipad_queue_snapshot(), callsign)
	var r_rank := _find_rank_in_snapshot(get_runway_queue_snapshot(), callsign)
	if r_rank > 0:
		return r_rank
	return _find_rank_in_snapshot(get_helipad_queue_snapshot(), callsign)


func _build_queue_snapshot(queue: Array[Dictionary]) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for idx in range(queue.size()):
		var entry: Dictionary = queue[idx]
		var cs := str(entry.get("callsign", ""))
		var held := is_aircraft_held(cs)
		var is_vip := _vip_callsigns.has(cs)
		var eff_prio := VIP_PRIORITY if is_vip else int(entry.get("priority", 0))
		var enq_t := float(entry.get("enqueued_at_t", _anim_t))
		items.append({
			"rank": idx + 1,
			"callsign": cs,
			"aircraft_id": _resolve_aircraft_id_for_callsign(cs),
			"purpose": str(entry.get("purpose", "TAKEOFF")),
			"priority": eff_prio,
			"is_held": held,
			"is_vip_override": is_vip,
			"wait_sec": maxf(_anim_t - enq_t, 0.0),
			"_sort_enq_t": enq_t,
			"_sort_idx": idx,
		})
	items.sort_custom(_compare_queue_snapshot_items)
	for i in range(items.size()):
		var row: Dictionary = items[i]
		row["rank"] = i + 1
		row.erase("_sort_enq_t")
		row.erase("_sort_idx")
	return items


static func _compare_queue_snapshot_items(a: Dictionary, b: Dictionary) -> bool:
	var held_a := 1 if bool(a["is_held"]) else 0
	var held_b := 1 if bool(b["is_held"]) else 0
	if held_a != held_b:
		return held_a < held_b
	var prio_a := int(a["priority"])
	var prio_b := int(b["priority"])
	if prio_a != prio_b:
		return prio_a > prio_b
	var et_a := float(a["_sort_enq_t"])
	var et_b := float(b["_sort_enq_t"])
	if not is_equal_approx(et_a, et_b):
		return et_a < et_b
	return int(a["_sort_idx"]) < int(b["_sort_idx"])


func _has_higher_or_equal_queue_turn(callsign: String, priority: int) -> bool:
	return _has_higher_or_equal_queue_turn_in(_runway_queue, callsign, priority, false)


func _has_higher_or_equal_queue_turn_in(queue: Array[Dictionary], callsign: String, priority: int, is_helipad: bool) -> bool:
	if is_aircraft_held(callsign):
		return false

	var self_idx := -1
	var self_enq_t := _anim_t
	for i in range(queue.size()):
		if str(queue[i].get("callsign", "")) == callsign:
			self_idx = i
			self_enq_t = float(queue[i].get("enqueued_at_t", _anim_t))
			break

	for i in range(queue.size()):
		if i == self_idx:
			continue
		var entry: Dictionary = queue[i]
		var cs := str(entry.get("callsign", ""))
		# Held aircraft never block unheld aircraft behind them
		if is_aircraft_held(cs):
			continue
		var purp := str(entry.get("purpose", "TAKEOFF"))
		var e_vip := _vip_callsigns.has(cs)
		if airspace_mode == MODE_STORM_HOLD:
			if is_helipad:
				if not _is_helipad_emergency_exempt(cs, purp):
					continue
			elif purp == "TAKEOFF":
				continue
		if airspace_mode == MODE_MILITARY_LOCKDOWN and purp == "TAKEOFF" and not _is_military_callsign(cs) and not e_vip:
			if not is_helipad or not _is_helipad_emergency_exempt(cs, purp):
				continue
		var e_prio := VIP_PRIORITY if e_vip else int(entry.get("priority", 0))
		if e_prio > priority:
			return false
		if e_prio == priority:
			if self_idx < 0:
				return false
			var e_enq_t := float(entry.get("enqueued_at_t", _anim_t))
			if e_enq_t < self_enq_t - 0.0001:
				return false
			if is_equal_approx(e_enq_t, self_enq_t) and i < self_idx:
				return false
	return true
