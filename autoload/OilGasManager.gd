extends Node

## V8.4.0 Offshore Oil & Gas Operations System (Autoload: OilGasManager)
## Simulates the "ĐẠI HÙNG-TS" offshore platform (6 independent wells), "FSO Trường Sa-01"
## storage/offloading tanker, "PSV Trường Sa-09" platform supply vessel coordination,
## EC-225 offshore crew-change/medevac dispatch, ESD shut-in & BOP blowout safety loops.
## Zero per-frame heap allocations; 2 Hz (0.5s) deterministic simulation tick.

signal oil_state_changed()
signal blowout_alert_changed(active: bool, well_id: String)
signal fso_export_started(barrels: float)
signal fso_export_finished()
signal fso_export_completed(bn_vnd: float, total_exports: int)
signal psv_dispatch_requested()
signal crew_heli_dispatch_requested(mission_kind: String)

# ==============================================================================
# SHARED WORLD COORDINATE & CONTRACT LOCK (V8.4.0)
# ==============================================================================
const RIG_NAME: String = "ĐẠI HÙNG-TS"
const FSO_NAME: String = "FSO Trường Sa-01"
const PSV_NAME: String = "PSV Trường Sa-09"

const OIL_RIG_POS: Vector3 = Vector3(220.0, 0.0, 2620.0)
const OIL_RIG_BOAT_LANDING: Vector3 = Vector3(203.2, 3.35, 2620.0)
const OIL_RIG_DISEMBARK: Vector3 = Vector3(226.5, 24.58, 2606.0)
const OIL_RIG_HELIPAD: Vector3 = Vector3(220.0, 24.50, 2600.0)
const OIL_RIG_PSV_BERTH: Vector3 = Vector3(165.0, 0.0, 2580.0)

const FSO_POS: Vector3 = Vector3(550.0, 0.0, 2710.0)
const FSO_SPM_POS: Vector3 = Vector3(475.0, 0.0, 2690.0)

const PSV_PORT_BERTH: Vector3 = Vector3(391.5, 0.0, 72.0)
const PSV_PORT_YAW: float = PI

const OIL_HQ_POS: Vector3 = Vector3(120.0, 2.40, -215.0)
const OIL_HQ_DOOR_POS: Vector3 = Vector3(118.0, 2.48, -222.0)
const OIL_HQ_RETURN_POS: Vector3 = Vector3(118.0, 2.48, -224.4)
const OIL_HQ_RETURN_YAW: float = 0.0
const OIL_HQ_FUEL_PICKUP: Vector3 = Vector3(132.0, 2.48, -229.0)

const SCADA_ROOM_ACTION: String = "open_oil_scada_terminal"

# ==============================================================================
# SIMULATION CONSTANTS (PRE-ALLOCATED TYPED ARRAYS -> ZERO HOT-LOOP ALLOC)
# ==============================================================================
const WELL_COUNT: int = 6
const SIM_TICK_SEC: float = 0.50
const DEFAULT_CHOKE_PCT: int = 75
const MIN_FSO_EXPORT_PCT: float = 25.0
const FSO_OFFLOAD_VISUAL_SEC: float = 38.0
const FSO_HOOKUP_FALLBACK_SEC: float = 120.0
const FSO_CAPACITY_BARRELS: float = 150000.0
# Normal 75% choke across 6 wells produces ~7,425 BOPD -> 100% fill in ~15.0 min real time (900s).
const FSO_NOMINAL_BOPD_REF: float = 7425.0
const FSO_NOMINAL_FILL_SEC: float = 900.0
const EXPORT_BN_VND_PER_PCT: float = 0.42
const BLOWOUT_OVERDRIVE_CHOKE_PCT: int = 90
const BOP_CRITICAL_INTEGRITY_PCT: float = 60.0
const BOP_NEGLECT_GRACE_SEC: float = 120.0

const STATUS_ONLINE: String = "ONLINE"
const STATUS_SHUT_IN: String = "SHUT_IN"
const STATUS_OVERPRESSURE: String = "OVERPRESSURE"

const WELL_IDS: PackedStringArray = [
	"WELL-01",
	"WELL-02",
	"WELL-03",
	"WELL-04",
	"WELL-05",
	"WELL-06",
]

const WELL_NAMES: PackedStringArray = [
	"Giếng ĐH-01 (Miocen Hạ)",
	"Giếng ĐH-02 (Móng Nứt Nẻ Đông)",
	"Giếng ĐH-03 (Oligocen Bắc)",
	"Giếng ĐH-04 (Đới Dầu Chính Nam)",
	"Giếng ĐH-05 (Vỉa Khí Đồng Hành)",
	"Giếng ĐH-06 (Móng Granite Sâu)",
]

# Per-well nominal max output at 100% choke (BOPD, each <= 1850.0)
const WELL_MAX_BOPD: PackedFloat32Array = [
	1640.0, 1710.0, 1580.0, 1780.0, 1620.0, 1690.0,
]
# Per-well nominal operating pressure at 75% choke (PSI, within normal 2100..2650)
const WELL_BASE_PSI: PackedFloat32Array = [
	2240.0, 2375.0, 2190.0, 2465.0, 2310.0, 2515.0,
]
# Per-well nominal operating temperature at 75% choke (Celsius, within 68..118)
const WELL_BASE_TEMP: PackedFloat32Array = [
	82.5, 86.0, 79.5, 89.0, 84.0, 90.5,
]
const WELL_PHASE: PackedFloat32Array = [
	0.0, 1.05, 2.10, 3.15, 4.20, 5.25,
]

# ==============================================================================
# LIVE PUBLIC STATE
# ==============================================================================
var wells: Array[Dictionary] = []
var esd_active: bool = false
var flare_lit: bool = true
var flare_intensity: float = 1.0
var fso_cargo_pct: float = 38.0
var fso_visual_cargo_pct: float = 38.0
var fso_offloading: bool = false
var fso_export_active: bool:
	get:
		return fso_offloading
var exports_completed: int = 0
var energy_fund_bn_vnd: float = 12.5
var blowout_alert_active: bool = false
var blowout_well_idx: int = -1
var rig_evacuated: bool = false
var psv_status: String = "Neo Bến Dầu Khí"
var shift_rotations_completed: int = 0
var daily_bopd_total: float = 0.0
var bop_integrity: float = 92.0
var last_bop_maint_awarded: bool = false
var crew_heli_dispatch_handler: Callable = Callable()

# Internal pre-allocated simulation state (zero heap alloc in _process)
var _well_stress: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
var _sim_accum: float = 0.0
var _sim_clock: float = 0.0
var _fso_offload_timer: float = 0.0
var _fso_export_drain_rate_pct_per_sec: float = 0.0
var _fso_awaiting_tanker_hookup: bool = false
var _fso_hookup_wait_timer: float = 0.0
var _export_tanker_registered: bool = false
var _blowout_cooldown: float = 35.0
var _bop_neglect_timer: float = 0.0
var _last_bop_maint_day: int = -1
var _rng := RandomNumberGenerator.new()
var _snapshot: Dictionary = {}
var _wells_initialized: bool = false
var _phys_ops: Node = null
var _daily_life: Node = null
var _prev_overpress_cnt: int = 0


func _init() -> void:
	_rng.seed = 840179
	_init_wells_if_needed()
	_recompute_totals_and_snapshot()


func _ready() -> void:
	_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	_daily_life = get_node_or_null("/root/DailyLifeDirector")
	_init_wells_if_needed()
	_recompute_totals_and_snapshot()


func _exit_tree() -> void:
	crew_heli_dispatch_handler = Callable()
	_bop_neglect_timer = 0.0
	_export_tanker_registered = false
	_fso_awaiting_tanker_hookup = false
	_fso_hookup_wait_timer = 0.0
	_fso_export_drain_rate_pct_per_sec = 0.0
	_prev_overpress_cnt = 0
	_phys_ops = null
	_daily_life = null


func _init_wells_if_needed() -> void:
	if _wells_initialized and wells.size() == WELL_COUNT:
		return
	wells.clear()
	for i in range(WELL_COUNT):
		var out_bopd := _calc_well_output(i, DEFAULT_CHOKE_PCT, false)
		wells.append({
			"id": WELL_IDS[i],
			"name": WELL_NAMES[i],
			"choke_pct": DEFAULT_CHOKE_PCT,
			"pressure_psi": WELL_BASE_PSI[i],
			"temp_c": WELL_BASE_TEMP[i],
			"output_bopd": out_bopd,
			"status": STATUS_ONLINE,
		})
		_well_stress[i] = 0.0
	_wells_initialized = true


func _process(delta: float) -> void:
	if GameState != null and (GameState.title_screen_open or GameState.cinematic_playing or GameState.time_paused):
		return
	var dt := minf(delta, 0.25)
	_sim_accum += dt
	if _sim_accum < SIM_TICK_SEC:
		return
	var tick_dt := _sim_accum
	_sim_accum = 0.0
	_step_simulation(tick_dt)


func _step_simulation(tick_dt: float) -> void:
	_sim_clock += tick_dt
	if _blowout_cooldown > 0.0:
		_blowout_cooldown = maxf(0.0, _blowout_cooldown - tick_dt)
	if fso_offloading:
		if _fso_awaiting_tanker_hookup:
			_fso_hookup_wait_timer = maxf(0.0, _fso_hookup_wait_timer - tick_dt)
			if _fso_hookup_wait_timer <= 0.0 or not _export_tanker_registered:
				# Fallback: tanker unregistered or exceeded 120s wait -> start 38s offload & visual drain now
				_fso_awaiting_tanker_hookup = false
				_fso_hookup_wait_timer = 0.0
				_fso_offload_timer = FSO_OFFLOAD_VISUAL_SEC
				_fso_export_drain_rate_pct_per_sec = maxf(fso_visual_cargo_pct, 0.0) / FSO_OFFLOAD_VISUAL_SEC
		elif _fso_offload_timer > 0.0:
			if _fso_export_drain_rate_pct_per_sec > 0.0:
				fso_visual_cargo_pct = maxf(0.0, fso_visual_cargo_pct - _fso_export_drain_rate_pct_per_sec * tick_dt)
			_fso_offload_timer = maxf(0.0, _fso_offload_timer - tick_dt)
			if _fso_offload_timer <= 0.0:
				fso_visual_cargo_pct = fso_cargo_pct
				_fso_export_drain_rate_pct_per_sec = 0.0
				fso_offloading = false
				_log_oil_gas_quiet("[DẦU KHÍ] %s hoàn tất bơm xuất dầu thô sang tàu PVTrans Trường Sa." % FSO_NAME)
				fso_export_finished.emit()
		else:
			fso_visual_cargo_pct = fso_cargo_pct
			_fso_export_drain_rate_pct_per_sec = 0.0
			fso_offloading = false
			_log_oil_gas_quiet("[DẦU KHÍ] %s hoàn tất bơm xuất dầu thô." % FSO_NAME)
			fso_export_finished.emit()

	var triggered_blowout_idx := -1
	var total_bopd := 0.0
	var online_cnt := 0
	var overpress_cnt := 0
	var active_rate_blend := clampf(tick_dt * 0.45, 0.0, 1.0)

	for i in range(WELL_COUNT):
		var w: Dictionary = wells[i]
		var choke := int(w["choke_pct"])
		var psi := float(w["pressure_psi"])
		var temp := float(w["temp_c"])
		var stress := _well_stress[i]
		var ripple := sin(_sim_clock * 0.37 + WELL_PHASE[i])
		var is_blowout_well := blowout_alert_active and (blowout_well_idx == i)

		if esd_active or rig_evacuated:
			choke = 0
			w["choke_pct"] = 0
			stress = maxf(0.0, stress - tick_dt * 0.18)
			var shut_psi := 1710.0 + float(i) * 18.0 + ripple * 6.0
			var shut_temp := 70.0 + float(i) * 0.6
			psi = lerpf(psi, shut_psi, clampf(tick_dt * 0.55, 0.0, 1.0))
			temp = lerpf(temp, shut_temp, clampf(tick_dt * 0.32, 0.0, 1.0))
			w["output_bopd"] = 0.0
			w["status"] = STATUS_SHUT_IN
		elif is_blowout_well:
			stress = 1.0
			var surge_psi := 3460.0 + ripple * 65.0
			var surge_temp := 115.0 + ripple * 2.0
			psi = lerpf(psi, surge_psi, clampf(tick_dt * 0.65, 0.0, 1.0))
			temp = lerpf(temp, surge_temp, clampf(tick_dt * 0.50, 0.0, 1.0))
			var out_b := _calc_well_output(i, choke, false)
			w["output_bopd"] = out_b
			total_bopd += out_b
			if choke > 0:
				online_cnt += 1
			w["status"] = STATUS_OVERPRESSURE
			overpress_cnt += 1
		elif choke <= 0:
			stress = maxf(0.0, stress - tick_dt * 0.14)
			var idle_psi := 1740.0 + float(i) * 16.0 + ripple * 8.0
			var idle_temp := 71.0 + float(i) * 0.7
			psi = lerpf(psi, idle_psi, clampf(tick_dt * 0.40, 0.0, 1.0))
			temp = lerpf(temp, idle_temp, clampf(tick_dt * 0.25, 0.0, 1.0))
			w["output_bopd"] = 0.0
			w["status"] = STATUS_SHUT_IN
		else:
			if choke >= BLOWOUT_OVERDRIVE_CHOKE_PCT:
				# Overdrive at 90-100% choke steadily builds wellhead pressure & thermal stress
				stress = minf(1.0, stress + tick_dt * 0.024)
				var target_psi_hi := WELL_BASE_PSI[i] + 340.0 + stress * 820.0 + ripple * 26.0
				var target_temp_hi := WELL_BASE_TEMP[i] + 10.0 + stress * 19.5 + ripple * 0.8
				psi = lerpf(psi, target_psi_hi, clampf(tick_dt * 0.28, 0.0, 1.0))
				temp = lerpf(temp, target_temp_hi, clampf(tick_dt * 0.22, 0.0, 1.0))
			elif choke <= 50:
				stress = maxf(0.0, stress - tick_dt * 0.12)
				var target_psi_lo := WELL_BASE_PSI[i] - 260.0 + ripple * 14.0
				var target_temp_lo := WELL_BASE_TEMP[i] - 6.5 + ripple * 0.5
				psi = lerpf(psi, target_psi_lo, active_rate_blend)
				temp = lerpf(temp, target_temp_lo, clampf(tick_dt * 0.26, 0.0, 1.0))
			else:
				# Normal 75% operating regime stays cleanly inside 2100..2650 PSI (never auto-blowout!)
				stress = maxf(0.0, stress - tick_dt * 0.06)
				var target_psi_n := WELL_BASE_PSI[i] + stress * 240.0 + ripple * 18.0
				var target_temp_n := WELL_BASE_TEMP[i] + stress * 7.0 + ripple * 0.6
				psi = lerpf(psi, target_psi_n, active_rate_blend)
				temp = lerpf(temp, target_temp_n, clampf(tick_dt * 0.26, 0.0, 1.0))

			var out_val := _calc_well_output(i, choke, false) * (1.0 + ripple * 0.012)
			out_val = clampf(out_val, 0.0, 1850.0)
			w["output_bopd"] = out_val
			total_bopd += out_val
			online_cnt += 1

			if psi >= 3000.0 or temp >= 108.0:
				w["status"] = STATUS_OVERPRESSURE
				overpress_cnt += 1
				if (
					not blowout_alert_active
					and triggered_blowout_idx < 0
					and _blowout_cooldown <= 0.0
					and choke >= BLOWOUT_OVERDRIVE_CHOKE_PCT
					and psi >= 3250.0
				):
					var risk_t := clampf((psi - 3250.0) / 320.0, 0.0, 1.0)
					var chance := lerpf(0.012, 0.065, risk_t) * (tick_dt / SIM_TICK_SEC)
					if psi >= 3550.0 or _rng.randf() < chance:
						triggered_blowout_idx = i
			else:
				w["status"] = STATUS_ONLINE

		w["pressure_psi"] = clampf(psi, 1600.0, 3600.0)
		w["temp_c"] = clampf(temp, 68.0, 118.0)
		_well_stress[i] = stress

	daily_bopd_total = total_bopd

	# Smooth FSO cargo accumulation (~15.0 min real time 0->100% at normal 75% choke)
	if not esd_active and not rig_evacuated and daily_bopd_total > 0.0 and not fso_offloading:
		var fill_rate_pct_per_sec := (daily_bopd_total / FSO_NOMINAL_BOPD_REF) * (100.0 / FSO_NOMINAL_FILL_SEC)
		fso_cargo_pct = clampf(fso_cargo_pct + fill_rate_pct_per_sec * tick_dt, 0.0, 100.0)
	if not fso_offloading:
		fso_visual_cargo_pct = fso_cargo_pct

	# Gentle BOP integrity wear while wells are active (faster under overpressure/blowout)
	if not esd_active and not rig_evacuated and online_cnt > 0:
		var wear_rate := 0.012 + float(overpress_cnt) * 0.08 + (0.18 if blowout_alert_active else 0.0)
		bop_integrity = clampf(bop_integrity - wear_rate * tick_dt, 40.0, 100.0)

	# Real-physics BOP failure only when integrity < 60% is neglected too long while wells are online
	if not esd_active and not rig_evacuated and online_cnt > 0 and not blowout_alert_active:
		if bop_integrity < BOP_CRITICAL_INTEGRITY_PCT:
			_bop_neglect_timer += tick_dt
			if _bop_neglect_timer >= BOP_NEGLECT_GRACE_SEC and _blowout_cooldown <= 0.0 and triggered_blowout_idx < 0:
				var best_well_i := -1
				var best_well_psi := -1.0
				for wi in range(WELL_COUNT):
					var ww: Dictionary = wells[wi]
					var w_psi := float(ww["pressure_psi"])
					if int(ww["choke_pct"]) > 0 and w_psi > best_well_psi:
						best_well_psi = w_psi
						best_well_i = wi
				if best_well_i >= 0:
					var bop_risk_t := clampf((BOP_CRITICAL_INTEGRITY_PCT - bop_integrity) / 20.0, 0.0, 1.0)
					var bop_chance := lerpf(0.015, 0.065, bop_risk_t) * (tick_dt / SIM_TICK_SEC)
					if _bop_neglect_timer >= (BOP_NEGLECT_GRACE_SEC + 120.0) or _rng.randf() < bop_chance:
						triggered_blowout_idx = best_well_i
		else:
			_bop_neglect_timer = maxf(0.0, _bop_neglect_timer - tick_dt * 2.0)
	else:
		_bop_neglect_timer = 0.0

	_update_flare_intensity()
	_fill_snapshot_in_place(online_cnt, overpress_cnt)

	# Quietly log ambient overpressure edge transitions (0 per-tick allocation when steady)
	if overpress_cnt != _prev_overpress_cnt:
		var was_over := _prev_overpress_cnt
		_prev_overpress_cnt = overpress_cnt
		if overpress_cnt > 0 and was_over == 0 and not blowout_alert_active:
			_log_oil_gas_quiet("[DẦU KHÍ] Giàn %s ghi nhận %d giếng vượt ngưỡng áp suất cao (theo dõi SCADA)." % [RIG_NAME, overpress_cnt])
		elif overpress_cnt == 0 and was_over > 0 and not esd_active and not blowout_alert_active:
			_log_oil_gas_quiet("[DẦU KHÍ] Áp suất các giếng trên Giàn %s đã ổn định trở lại ngưỡng an toàn." % RIG_NAME)

	if triggered_blowout_idx >= 0:
		trigger_blowout_alert(triggered_blowout_idx)
		return

	oil_state_changed.emit()


func _calc_well_output(well_idx: int, choke_pct: int, blocked: bool) -> float:
	if blocked or choke_pct <= 0:
		return 0.0
	var frac := 0.0
	if choke_pct >= 100:
		frac = 1.0
	elif choke_pct >= 75:
		frac = 0.74
	elif choke_pct >= 50:
		frac = 0.50
	else:
		frac = clampf(float(choke_pct) / 100.0, 0.0, 1.0)
	return clampf(WELL_MAX_BOPD[well_idx] * frac, 0.0, 1850.0)


func _snap_choke_pct(raw_pct: int) -> int:
	if raw_pct <= 24:
		return 0
	if raw_pct <= 62:
		return 50
	if raw_pct <= 87:
		return 75
	return 100


func _update_flare_intensity() -> void:
	if esd_active or rig_evacuated:
		flare_intensity = 0.0
		return
	if blowout_alert_active:
		flare_intensity = 2.6
		return
	if not flare_lit:
		flare_intensity = 0.0
		return
	var prod_ratio := clampf(daily_bopd_total / FSO_NOMINAL_BOPD_REF, 0.0, 1.45)
	if prod_ratio <= 0.01:
		flare_intensity = 0.35
	else:
		flare_intensity = clampf(0.45 + prod_ratio * 0.55, 0.45, 1.35)


func _recompute_totals_and_snapshot() -> void:
	_init_wells_if_needed()
	var total := 0.0
	var online_cnt := 0
	var overpress_cnt := 0
	for i in range(WELL_COUNT):
		var w: Dictionary = wells[i]
		var out_v := float(w["output_bopd"])
		total += out_v
		var st := str(w["status"])
		if st == STATUS_OVERPRESSURE:
			overpress_cnt += 1
			if int(w["choke_pct"]) > 0:
				online_cnt += 1
		elif st == STATUS_ONLINE and int(w["choke_pct"]) > 0:
			online_cnt += 1
	daily_bopd_total = total
	_update_flare_intensity()
	_fill_snapshot_in_place(online_cnt, overpress_cnt)


func _fill_snapshot_in_place(online_cnt: int, overpress_cnt: int) -> void:
	var bo_id := ""
	if blowout_alert_active and blowout_well_idx >= 0 and blowout_well_idx < WELL_COUNT:
		bo_id = WELL_IDS[blowout_well_idx]
	_snapshot["rig_name"] = RIG_NAME
	_snapshot["fso_name"] = FSO_NAME
	_snapshot["psv_name"] = PSV_NAME
	_snapshot["wells"] = wells
	_snapshot["online_wells"] = online_cnt
	_snapshot["overpressure_wells"] = overpress_cnt
	_snapshot["daily_bopd_total"] = daily_bopd_total
	_snapshot["daily_fuel_feed"] = get_daily_fuel_feed()
	_snapshot["esd_active"] = esd_active
	_snapshot["flare_lit"] = flare_lit
	_snapshot["flare_intensity"] = flare_intensity
	_snapshot["fso_cargo_pct"] = fso_cargo_pct
	_snapshot["fso_visual_cargo_pct"] = fso_visual_cargo_pct
	_snapshot["fso_offloading"] = fso_offloading
	_snapshot["fso_export_active"] = fso_offloading
	_snapshot["fso_awaiting_tanker_hookup"] = _fso_awaiting_tanker_hookup
	_snapshot["exports_completed"] = exports_completed
	_snapshot["energy_fund_bn_vnd"] = energy_fund_bn_vnd
	_snapshot["blowout_alert_active"] = blowout_alert_active
	_snapshot["blowout_well_idx"] = blowout_well_idx
	_snapshot["blowout_well_id"] = bo_id
	_snapshot["rig_evacuated"] = rig_evacuated
	_snapshot["psv_status"] = psv_status
	_snapshot["shift_rotations_completed"] = shift_rotations_completed
	_snapshot["bop_integrity"] = snappedf(bop_integrity, 0.1)
	_snapshot["last_bop_maint_day"] = _last_bop_maint_day


func _play_valve_sfx_safe() -> void:
	if AudioManager != null and AudioManager.has_method("play_oil_valve_click"):
		AudioManager.call("play_oil_valve_click")


func _play_esd_alarm_safe() -> void:
	if AudioManager != null and AudioManager.has_method("play_oil_esd_alarm"):
		AudioManager.call("play_oil_esd_alarm")


func _get_phys_ops() -> Node:
	if _phys_ops != null and is_instance_valid(_phys_ops):
		return _phys_ops
	_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	return _phys_ops


func _get_daily_life() -> Node:
	if _daily_life != null and is_instance_valid(_daily_life):
		return _daily_life
	_daily_life = get_node_or_null("/root/DailyLifeDirector")
	return _daily_life


func _log_oil_gas_quiet(msg: String) -> void:
	var dl := _get_daily_life()
	if dl != null and dl.has_method("add_command_log"):
		dl.call("add_command_log", "oil_gas", msg, false)


func _notify_blowout_resolved(well_id: String, method: String, note: String) -> void:
	_log_oil_gas_quiet(note)
	var dl := _get_daily_life()
	if dl != null and dl.has_method("notify_story_world_event"):
		dl.call("notify_story_world_event", "oil_blowout_resolved", {
			"well_id": well_id,
			"method": method,
			"rig_name": RIG_NAME,
		})
	var po := _get_phys_ops()
	if po != null and po.has_method("report_external_op_progress"):
		var should_report := true
		if po.has_method("get_active_operation"):
			var op_v: Variant = po.call("get_active_operation")
			if op_v is Dictionary:
				var op_d := op_v as Dictionary
				should_report = bool(op_d.get("active", false)) and str(op_d.get("op_id", "")) == "op_oil_rig_fire" and int(op_d.get("stage", 0)) < 4
		if should_report:
			po.call("report_external_op_progress", "op_oil_rig_fire", 4, 100.0, note)


func _notify_fso_export_done(barrels: float, bn_vnd: float, total_exports: int) -> void:
	_log_oil_gas_quiet("[DẦU KHÍ] Xuất dầu thô từ %s: %.0f thùng (+%.1f tỷ VND, chuyến #%d)." % [FSO_NAME, barrels, bn_vnd, total_exports])
	var dl := _get_daily_life()
	if dl != null and dl.has_method("notify_story_world_event"):
		dl.call("notify_story_world_event", "oil_export_done", {
			"barrels": barrels,
			"bn_vnd": bn_vnd,
			"exports_completed": total_exports,
			"fso_name": FSO_NAME,
		})


# ==============================================================================
# PUBLIC OPERATIONS API
# ==============================================================================
func set_well_choke(well_idx: int, choke_pct: int) -> void:
	_init_wells_if_needed()
	if well_idx < 0 or well_idx >= WELL_COUNT:
		return
	var snapped := _snap_choke_pct(choke_pct)
	if (esd_active or rig_evacuated) and snapped > 0:
		return
	var w: Dictionary = wells[well_idx]
	w["choke_pct"] = snapped
	if snapped <= 0:
		w["output_bopd"] = 0.0
		w["status"] = STATUS_SHUT_IN
		_well_stress[well_idx] = maxf(0.0, _well_stress[well_idx] - 0.35)
		if blowout_alert_active and blowout_well_idx == well_idx:
			resolve_blowout_alert(true)
			return
	else:
		w["output_bopd"] = _calc_well_output(well_idx, snapped, false)
		if snapped <= 75:
			_well_stress[well_idx] = maxf(0.0, _well_stress[well_idx] - 0.25)
			if float(w["pressure_psi"]) < 3000.0:
				w["status"] = STATUS_ONLINE
		elif float(w["pressure_psi"]) < 3000.0:
			w["status"] = STATUS_ONLINE

	_play_valve_sfx_safe()
	_recompute_totals_and_snapshot()
	oil_state_changed.emit()


func set_flare_lit(lit: bool) -> void:
	if (esd_active or rig_evacuated) and lit:
		flare_lit = false
	else:
		flare_lit = lit
	_play_valve_sfx_safe()
	_recompute_totals_and_snapshot()
	oil_state_changed.emit()


func trigger_esd_shut_in(active: bool) -> void:
	_init_wells_if_needed()
	if not active:
		reset_from_esd()
		return
	var prev_blowout := blowout_alert_active
	var prev_well_id := WELL_IDS[blowout_well_idx] if (blowout_well_idx >= 0 and blowout_well_idx < WELL_COUNT) else ""

	esd_active = true
	flare_lit = false
	flare_intensity = 0.0
	blowout_alert_active = false
	blowout_well_idx = -1
	_blowout_cooldown = 90.0
	_bop_neglect_timer = 0.0

	for i in range(WELL_COUNT):
		var w: Dictionary = wells[i]
		w["choke_pct"] = 0
		w["output_bopd"] = 0.0
		w["pressure_psi"] = clampf(minf(float(w["pressure_psi"]), 2080.0), 1600.0, 3600.0)
		w["temp_c"] = clampf(minf(float(w["temp_c"]), 84.0), 68.0, 118.0)
		w["status"] = STATUS_SHUT_IN
		_well_stress[i] = 0.0

	_recompute_totals_and_snapshot()
	_play_esd_alarm_safe()
	if prev_blowout:
		blowout_alert_changed.emit(false, prev_well_id)
		_notify_blowout_resolved(prev_well_id, "esd_shut_in", "[DẦU KHÍ] Kích hoạt đóng van khẩn cấp ESD thành công -> khống chế sự cố %s trên Giàn %s." % [prev_well_id if not prev_well_id.is_empty() else "áp suất", RIG_NAME])
	else:
		_log_oil_gas_quiet("[DẦU KHÍ] Kích hoạt đóng van khẩn cấp ESD toàn bộ 6 giếng Giàn %s." % RIG_NAME)
	oil_state_changed.emit()


func reset_from_esd() -> void:
	_init_wells_if_needed()
	var prev_blowout := blowout_alert_active
	var prev_well_id := WELL_IDS[blowout_well_idx] if (blowout_well_idx >= 0 and blowout_well_idx < WELL_COUNT) else ""

	esd_active = false
	rig_evacuated = false
	flare_lit = true
	blowout_alert_active = false
	blowout_well_idx = -1
	_blowout_cooldown = 60.0
	_bop_neglect_timer = 0.0

	for i in range(WELL_COUNT):
		var w: Dictionary = wells[i]
		w["choke_pct"] = DEFAULT_CHOKE_PCT
		w["pressure_psi"] = WELL_BASE_PSI[i]
		w["temp_c"] = WELL_BASE_TEMP[i]
		w["output_bopd"] = _calc_well_output(i, DEFAULT_CHOKE_PCT, false)
		w["status"] = STATUS_ONLINE
		_well_stress[i] = 0.0

	_recompute_totals_and_snapshot()
	_play_valve_sfx_safe()
	if prev_blowout:
		blowout_alert_changed.emit(false, prev_well_id)
		_notify_blowout_resolved(prev_well_id, "esd_reset", "[DẦU KHÍ] Đã khôi phục vận hành an toàn Giàn %s sau sự cố áp suất." % RIG_NAME)
	else:
		_log_oil_gas_quiet("[DẦU KHÍ] Khôi phục khai thác ổn định 6 giếng Giàn %s ở chế độ 75%%." % RIG_NAME)
	oil_state_changed.emit()


func trigger_blowout_alert(well_idx: int = -1, force_manual: bool = false) -> void:
	_init_wells_if_needed()
	if esd_active or rig_evacuated:
		return
	if blowout_alert_active:
		return
	var target_idx := well_idx
	if target_idx < 0 or target_idx >= WELL_COUNT:
		target_idx = -1
		var max_psi := -1.0
		for i in range(WELL_COUNT):
			var w_scan: Dictionary = wells[i]
			var p_scan := float(w_scan["pressure_psi"])
			if int(w_scan["choke_pct"]) > 0 and p_scan > max_psi:
				max_psi = p_scan
				target_idx = i
		if target_idx < 0:
			if not force_manual:
				return
			target_idx = 0

	var w: Dictionary = wells[target_idx]
	if not force_manual:
		var ch_now := int(w["choke_pct"])
		var psi_now := float(w["pressure_psi"])
		var overpress_physics := (ch_now >= BLOWOUT_OVERDRIVE_CHOKE_PCT and psi_now >= 3000.0)
		var bop_neglect_physics := (ch_now > 0 and bop_integrity < BOP_CRITICAL_INTEGRITY_PCT)
		if not overpress_physics and not bop_neglect_physics:
			# Guard: never trigger a blowout while rig is safely operating at <= 75% choke with healthy BOP
			return

	blowout_alert_active = true
	blowout_well_idx = target_idx
	_bop_neglect_timer = 0.0
	if int(w["choke_pct"]) <= 0:
		w["choke_pct"] = 100
	w["pressure_psi"] = clampf(maxf(float(w["pressure_psi"]), 3420.0), 1600.0, 3600.0)
	w["temp_c"] = clampf(maxf(float(w["temp_c"]), 113.5), 68.0, 118.0)
	w["output_bopd"] = _calc_well_output(target_idx, int(w["choke_pct"]), false)
	w["status"] = STATUS_OVERPRESSURE
	_well_stress[target_idx] = 1.0
	bop_integrity = minf(bop_integrity, 78.0)
	flare_lit = true
	flare_intensity = 2.6

	_recompute_totals_and_snapshot()
	_play_esd_alarm_safe()
	_log_oil_gas_quiet("[DẦU KHÍ] Cảnh báo sự cố áp suất / trào dầu %s trên Giàn %s!" % [WELL_IDS[target_idx], RIG_NAME])
	blowout_alert_changed.emit(true, WELL_IDS[target_idx])
	oil_state_changed.emit()


func resolve_blowout_alert(manual_override: bool = false) -> void:
	_init_wells_if_needed()
	if not blowout_alert_active:
		return
	var prev_idx := blowout_well_idx
	var well_id := WELL_IDS[prev_idx] if (prev_idx >= 0 and prev_idx < WELL_COUNT) else ""

	blowout_alert_active = false
	blowout_well_idx = -1
	_blowout_cooldown = 90.0
	_bop_neglect_timer = 0.0

	if prev_idx >= 0 and prev_idx < WELL_COUNT:
		var w: Dictionary = wells[prev_idx]
		var ch := int(w["choke_pct"])
		if ch >= 100:
			ch = DEFAULT_CHOKE_PCT
			w["choke_pct"] = ch
		w["pressure_psi"] = clampf(WELL_BASE_PSI[prev_idx] + 80.0, 1600.0, 3600.0)
		w["temp_c"] = clampf(WELL_BASE_TEMP[prev_idx] + 3.0, 68.0, 118.0)
		w["output_bopd"] = _calc_well_output(prev_idx, ch, esd_active or rig_evacuated)
		w["status"] = STATUS_SHUT_IN if (ch <= 0 or esd_active or rig_evacuated) else STATUS_ONLINE
		_well_stress[prev_idx] = 0.0

	if manual_override and GameState != null:
		GameState.add_prestige(5.0)
		GameState.add_morale(4.0)

	_recompute_totals_and_snapshot()
	_play_valve_sfx_safe()
	blowout_alert_changed.emit(false, well_id)
	_notify_blowout_resolved(
		well_id,
		"valve_shut_in" if manual_override else "fifi_secured",
		"[DẦU KHÍ] Đã khống chế hoàn toàn sự cố áp suất %s trên Giàn %s." % [well_id if not well_id.is_empty() else "sàn khoan", RIG_NAME]
	)
	oil_state_changed.emit()


func register_export_tanker(registered: bool = true) -> void:
	_export_tanker_registered = registered
	if not registered and fso_offloading and _fso_awaiting_tanker_hookup:
		_fso_awaiting_tanker_hookup = false
		_fso_hookup_wait_timer = 0.0
		_fso_offload_timer = FSO_OFFLOAD_VISUAL_SEC
		_fso_export_drain_rate_pct_per_sec = maxf(fso_visual_cargo_pct, 0.0) / FSO_OFFLOAD_VISUAL_SEC


func notify_export_tanker_hooked() -> void:
	if not fso_offloading or not _fso_awaiting_tanker_hookup:
		return
	_fso_awaiting_tanker_hookup = false
	_fso_hookup_wait_timer = 0.0
	_fso_offload_timer = FSO_OFFLOAD_VISUAL_SEC
	_fso_export_drain_rate_pct_per_sec = maxf(fso_visual_cargo_pct, 0.0) / FSO_OFFLOAD_VISUAL_SEC
	_recompute_totals_and_snapshot()
	oil_state_changed.emit()


func is_awaiting_tanker_hookup() -> bool:
	return _fso_awaiting_tanker_hookup


func start_fso_export() -> bool:
	if fso_offloading or fso_cargo_pct < MIN_FSO_EXPORT_PCT:
		return false
	var exported_pct := clampf(fso_cargo_pct, MIN_FSO_EXPORT_PCT, 100.0)
	var barrels := snappedf((exported_pct / 100.0) * FSO_CAPACITY_BARRELS, 1.0)
	var bn_vnd := snappedf(exported_pct * EXPORT_BN_VND_PER_PCT, 0.1)

	# Clear logical cargo immediately to preserve external IslandCommandManager / Tablet contracts;
	# drive FSO 3D draft & tank-level bar drain from fso_visual_cargo_pct synced to tanker hookup!
	fso_cargo_pct = 0.0
	fso_visual_cargo_pct = exported_pct
	fso_offloading = true
	if _export_tanker_registered:
		_fso_awaiting_tanker_hookup = true
		_fso_hookup_wait_timer = FSO_HOOKUP_FALLBACK_SEC
		_fso_offload_timer = 0.0
		_fso_export_drain_rate_pct_per_sec = exported_pct / FSO_OFFLOAD_VISUAL_SEC
	else:
		_fso_awaiting_tanker_hookup = false
		_fso_hookup_wait_timer = 0.0
		_fso_offload_timer = FSO_OFFLOAD_VISUAL_SEC
		_fso_export_drain_rate_pct_per_sec = exported_pct / FSO_OFFLOAD_VISUAL_SEC
	exports_completed += 1
	energy_fund_bn_vnd = snappedf(energy_fund_bn_vnd + bn_vnd, 0.1)

	if GameState != null:
		GameState.add_prestige(5.0)
		GameState.add_morale(5.0)
		GameState.add_warehouse_stock("fuel", 12)

	_play_valve_sfx_safe()
	_recompute_totals_and_snapshot()
	fso_export_started.emit(barrels)
	fso_export_completed.emit(bn_vnd, exports_completed)
	_notify_fso_export_done(barrels, bn_vnd, exports_completed)
	oil_state_changed.emit()
	return true


func is_esd_or_emergency_active() -> bool:
	return esd_active or blowout_alert_active or rig_evacuated


func perform_bop_maintenance() -> bool:
	_init_wells_if_needed()
	var prev_blowout := blowout_alert_active
	var prev_well_id := WELL_IDS[blowout_well_idx] if (blowout_well_idx >= 0 and blowout_well_idx < WELL_COUNT) else ""
	var prev_integrity := bop_integrity

	blowout_alert_active = false
	blowout_well_idx = -1
	_blowout_cooldown = 120.0
	_bop_neglect_timer = 0.0
	bop_integrity = 100.0

	for i in range(WELL_COUNT):
		var w: Dictionary = wells[i]
		var ch := int(w["choke_pct"])
		if ch >= 100:
			ch = DEFAULT_CHOKE_PCT
			w["choke_pct"] = ch
		_well_stress[i] = 0.0
		if esd_active or rig_evacuated or ch <= 0:
			w["pressure_psi"] = clampf(minf(float(w["pressure_psi"]), 1850.0), 1600.0, 3600.0)
			w["temp_c"] = clampf(minf(float(w["temp_c"]), 75.0), 68.0, 118.0)
			w["output_bopd"] = 0.0
			w["status"] = STATUS_SHUT_IN
		else:
			w["pressure_psi"] = clampf(WELL_BASE_PSI[i] - 40.0, 1600.0, 3600.0)
			w["temp_c"] = clampf(WELL_BASE_TEMP[i] - 2.5, 68.0, 118.0)
			w["output_bopd"] = _calc_well_output(i, ch, false)
			w["status"] = STATUS_ONLINE

	var cur_day := GameState.day_count if GameState != null else 1
	var awarded := false
	if prev_integrity < 95.0 and cur_day != _last_bop_maint_day:
		_last_bop_maint_day = cur_day
		awarded = true
		if GameState != null:
			GameState.add_prestige(4.0)
	last_bop_maint_awarded = awarded

	_recompute_totals_and_snapshot()
	_play_valve_sfx_safe()
	if prev_blowout:
		blowout_alert_changed.emit(false, prev_well_id)
		_notify_blowout_resolved(prev_well_id, "bop_maintenance", "[DẦU KHÍ] Hoàn tất bảo dưỡng van BOP và khống chế sự cố áp suất Giàn %s." % RIG_NAME)
	else:
		_log_oil_gas_quiet("[DẦU KHÍ] Bảo dưỡng van chống phun trào BOP Giàn %s đạt 100%% độ tin cậy." % RIG_NAME)
	oil_state_changed.emit()
	return awarded


func request_psv_dispatch() -> void:
	psv_dispatch_requested.emit()


func request_crew_heli_sortie(mission_kind: String = "crew_change") -> bool:
	var kind := mission_kind.strip_edges().to_lower()
	if kind.is_empty():
		kind = "crew_change"
	if crew_heli_dispatch_handler.is_valid():
		return bool(crew_heli_dispatch_handler.call(kind))
	crew_heli_dispatch_requested.emit(kind)
	return false


func set_psv_status(status_text: String) -> void:
	var clean := status_text.strip_edges()
	if clean.is_empty() or clean == psv_status:
		return
	psv_status = clean
	_snapshot["psv_status"] = psv_status
	_log_oil_gas_quiet("[DẦU KHÍ] %s: %s." % [PSV_NAME, psv_status])
	oil_state_changed.emit()


func notify_shift_rotation_completed() -> void:
	shift_rotations_completed += 1
	_snapshot["shift_rotations_completed"] = shift_rotations_completed
	_log_oil_gas_quiet("[DẦU KHÍ] Hoàn tất luân chuyển kíp trực Giàn %s (lượt #%d)." % [RIG_NAME, shift_rotations_completed])
	oil_state_changed.emit()


func get_daily_fuel_feed() -> int:
	if esd_active or rig_evacuated:
		return 0
	if daily_bopd_total <= 0.0:
		return 0
	return clampi(int(roundf(daily_bopd_total / 550.0)), 6, 16)


func get_snapshot() -> Dictionary:
	if _snapshot.is_empty():
		_recompute_totals_and_snapshot()
	return _snapshot


# ==============================================================================
# SAVE / LOAD PERSISTENCE & NEW GAME RESET
# ==============================================================================
func serialize_state() -> Dictionary:
	_init_wells_if_needed()
	var saved_wells: Array[Dictionary] = []
	for i in range(WELL_COUNT):
		var w: Dictionary = wells[i]
		saved_wells.append({
			"id": str(w["id"]),
			"choke_pct": int(w["choke_pct"]),
			"pressure_psi": snappedf(float(w["pressure_psi"]), 0.1),
			"temp_c": snappedf(float(w["temp_c"]), 0.1),
			"status": str(w["status"]),
			"stress": snappedf(_well_stress[i], 0.001),
		})
	return {
		"wells": saved_wells,
		"esd_active": esd_active,
		"flare_lit": flare_lit,
		"flare_intensity": snappedf(flare_intensity, 0.01),
		"fso_cargo_pct": snappedf(fso_cargo_pct, 0.01),
		"fso_visual_cargo_pct": snappedf(fso_visual_cargo_pct, 0.01),
		"fso_offloading": fso_offloading,
		"fso_awaiting_tanker_hookup": _fso_awaiting_tanker_hookup,
		"fso_offload_timer": snappedf(_fso_offload_timer, 0.1),
		"exports_completed": exports_completed,
		"energy_fund_bn_vnd": snappedf(energy_fund_bn_vnd, 0.1),
		"blowout_alert_active": blowout_alert_active,
		"blowout_well_idx": blowout_well_idx,
		"rig_evacuated": rig_evacuated,
		"psv_status": psv_status,
		"shift_rotations_completed": shift_rotations_completed,
		"bop_integrity": snappedf(bop_integrity, 0.1),
		"last_bop_maint_day": _last_bop_maint_day,
	}


func deserialize_state(d: Dictionary) -> void:
	if d.is_empty():
		reset_for_new_game()
		return
	var prev_blowout := blowout_alert_active
	var prev_well_id := WELL_IDS[blowout_well_idx] if (blowout_well_idx >= 0 and blowout_well_idx < WELL_COUNT) else ""
	var prev_offloading := fso_offloading
	var should_emit_export_started := false

	_init_wells_if_needed()
	_sim_accum = 0.0
	_fso_offload_timer = 0.0
	_fso_export_drain_rate_pct_per_sec = 0.0
	_fso_awaiting_tanker_hookup = false
	_fso_hookup_wait_timer = 0.0
	_blowout_cooldown = 35.0
	_bop_neglect_timer = 0.0
	_prev_overpress_cnt = 0

	esd_active = bool(d.get("esd_active", false))
	flare_lit = bool(d.get("flare_lit", not esd_active))
	fso_cargo_pct = clampf(float(d.get("fso_cargo_pct", 38.0)), 0.0, 100.0)
	fso_visual_cargo_pct = clampf(float(d.get("fso_visual_cargo_pct", fso_cargo_pct)), 0.0, 100.0)
	fso_offloading = bool(d.get("fso_offloading", false))
	if fso_offloading:
		if fso_visual_cargo_pct <= 0.1:
			# Already drained when saved -> finish offload cleanly with zero ghost pumping
			fso_offloading = false
			fso_visual_cargo_pct = fso_cargo_pct
			_fso_awaiting_tanker_hookup = false
			_fso_hookup_wait_timer = 0.0
			_fso_offload_timer = 0.0
			_fso_export_drain_rate_pct_per_sec = 0.0
		else:
			var was_waiting := bool(d.get("fso_awaiting_tanker_hookup", false))
			if was_waiting and _export_tanker_registered:
				_fso_awaiting_tanker_hookup = true
				_fso_hookup_wait_timer = FSO_HOOKUP_FALLBACK_SEC
				_fso_offload_timer = 0.0
				_fso_export_drain_rate_pct_per_sec = maxf(fso_visual_cargo_pct, 0.0) / FSO_OFFLOAD_VISUAL_SEC
			else:
				var saved_rem := float(d.get("fso_offload_timer", -1.0))
				var rem_t := clampf(saved_rem, 2.0, FSO_OFFLOAD_VISUAL_SEC) if saved_rem > 0.0 else clampf(FSO_OFFLOAD_VISUAL_SEC * (fso_visual_cargo_pct / 100.0), 8.0, FSO_OFFLOAD_VISUAL_SEC)
				_fso_awaiting_tanker_hookup = false
				_fso_hookup_wait_timer = 0.0
				_fso_offload_timer = rem_t
				_fso_export_drain_rate_pct_per_sec = maxf(fso_visual_cargo_pct, 0.0) / rem_t
			should_emit_export_started = true
	else:
		fso_visual_cargo_pct = fso_cargo_pct
	exports_completed = maxi(0, int(d.get("exports_completed", 0)))
	energy_fund_bn_vnd = maxf(0.0, float(d.get("energy_fund_bn_vnd", 12.5)))
	rig_evacuated = bool(d.get("rig_evacuated", false))
	if esd_active or rig_evacuated:
		flare_lit = false
	psv_status = str(d.get("psv_status", "Neo Bến Dầu Khí"))
	if psv_status.strip_edges().is_empty():
		psv_status = "Neo Bến Dầu Khí"
	shift_rotations_completed = maxi(0, int(d.get("shift_rotations_completed", 0)))
	bop_integrity = clampf(float(d.get("bop_integrity", 92.0)), 40.0, 100.0)
	_last_bop_maint_day = int(d.get("last_bop_maint_day", -1))
	last_bop_maint_awarded = false

	blowout_alert_active = bool(d.get("blowout_alert_active", false)) and not esd_active and not rig_evacuated
	blowout_well_idx = int(d.get("blowout_well_idx", -1))
	if blowout_alert_active and (blowout_well_idx < 0 or blowout_well_idx >= WELL_COUNT):
		blowout_well_idx = 0
	elif not blowout_alert_active:
		blowout_well_idx = -1

	var raw_wells_v: Variant = d.get("wells", [])
	var raw_wells: Array = raw_wells_v if raw_wells_v is Array else []
	for i in range(WELL_COUNT):
		var w: Dictionary = wells[i]
		var src: Dictionary = {}
		if i < raw_wells.size() and raw_wells[i] is Dictionary:
			src = raw_wells[i] as Dictionary
		var ch := _snap_choke_pct(int(src.get("choke_pct", 0 if (esd_active or rig_evacuated) else DEFAULT_CHOKE_PCT)))
		if esd_active or rig_evacuated:
			ch = 0
		var psi := clampf(float(src.get("pressure_psi", WELL_BASE_PSI[i])), 1600.0, 3600.0)
		var temp := clampf(float(src.get("temp_c", WELL_BASE_TEMP[i])), 68.0, 118.0)
		var out_v := _calc_well_output(i, ch, esd_active or rig_evacuated)
		var st := STATUS_SHUT_IN
		if not esd_active and not rig_evacuated and ch > 0:
			st = STATUS_OVERPRESSURE if (psi >= 3000.0 or temp >= 108.0 or (blowout_alert_active and blowout_well_idx == i)) else STATUS_ONLINE
		w["id"] = WELL_IDS[i]
		w["name"] = WELL_NAMES[i]
		w["choke_pct"] = ch
		w["pressure_psi"] = psi
		w["temp_c"] = temp
		w["output_bopd"] = out_v
		w["status"] = st
		_well_stress[i] = clampf(float(src.get("stress", 0.0)), 0.0, 1.0)

	_recompute_totals_and_snapshot()
	if should_emit_export_started:
		var rem_barrels := snappedf((fso_visual_cargo_pct / 100.0) * FSO_CAPACITY_BARRELS, 1.0)
		fso_export_started.emit(rem_barrels)
	elif prev_offloading and not fso_offloading:
		fso_export_finished.emit()
	var blowout_well_id := WELL_IDS[blowout_well_idx] if (blowout_alert_active and blowout_well_idx >= 0 and blowout_well_idx < WELL_COUNT) else ""
	if blowout_alert_active != prev_blowout or blowout_well_id != prev_well_id:
		var emit_id := blowout_well_id if blowout_alert_active else prev_well_id
		blowout_alert_changed.emit(blowout_alert_active, emit_id)
	oil_state_changed.emit()


func reset_for_new_game() -> void:
	var prev_blowout := blowout_alert_active
	var prev_well_id := WELL_IDS[blowout_well_idx] if (blowout_well_idx >= 0 and blowout_well_idx < WELL_COUNT) else ""
	var prev_offloading := fso_offloading

	esd_active = false
	flare_lit = true
	flare_intensity = 1.0
	fso_cargo_pct = 38.0
	fso_visual_cargo_pct = 38.0
	fso_offloading = false
	exports_completed = 0
	energy_fund_bn_vnd = 12.5
	blowout_alert_active = false
	blowout_well_idx = -1
	rig_evacuated = false
	psv_status = "Neo Bến Dầu Khí"
	shift_rotations_completed = 0
	bop_integrity = 92.0
	_last_bop_maint_day = -1
	last_bop_maint_awarded = false
	_sim_accum = 0.0
	_sim_clock = 0.0
	_fso_offload_timer = 0.0
	_fso_export_drain_rate_pct_per_sec = 0.0
	_fso_awaiting_tanker_hookup = false
	_fso_hookup_wait_timer = 0.0
	_blowout_cooldown = 35.0
	_bop_neglect_timer = 0.0
	_prev_overpress_cnt = 0
	_wells_initialized = false
	_init_wells_if_needed()
	_recompute_totals_and_snapshot()

	if prev_offloading:
		fso_export_finished.emit()
	if prev_blowout:
		blowout_alert_changed.emit(false, prev_well_id)
	oil_state_changed.emit()
