extends Node3D
class_name LiveFireExerciseDirector

## V7.4.0 Wave 6 - Joint Live-Fire Exercise Director ("Tong Dao Dien Dien Tap Ban Dan That Lien Quan")
## Orchestrates 4 customizable archipelago live-fire scenarios across Sea, Air (including low sea-skimmers),
## and Rugged Training Island (Dao Da Lon) shore targets with real-time C4ISR tracking, unified BDA scoring,
## participating force automation, and an Exercise Observer Camera (far = 11000m, Layer 1).
##
## Metal iOS 30/60 FPS & Jetsam Guardrails:
## - Fixed pre-allocated 14-slot target pool (4 Sea + 6 Air + 4 Shore) built ONCE in _ready().
## - Strictly <= 6 Draw Calls when active (4 MultiMeshInstance3D + 2 shared ImmediateMesh), 0 DC when idle!
## - Strictly 0 dynamic outdoor OmniLight3D/SpotLight3D, cast_shadow = OFF on all target & VFX visuals.
## - 0 per-frame heap allocations in _process(); complete RID/reference cleanup in _exit_tree() -> 0 leaks.
## - Strictly 0 Unicode emojis or non-ASCII arrows.

signal exercise_state_changed(active: bool)
signal bda_updated(bda: Dictionary)
signal exercise_announced(msg: String)
signal exercise_camera_changed(active: bool)

const MAX_SEA_TARGETS: int = 4
const MAX_AIR_TARGETS: int = 6
const MAX_SHORE_TARGETS: int = 4
const MAX_TOTAL_TARGETS: int = 14 # 0..3 Sea, 4..9 Air, 10..13 Shore

const ISLAND_REF_XZ := Vector2(0.0, -240.0)
const DA_LON_CENTER_XZ := Vector2(2850.0, -2450.0)
const BASTION_SITE_XZ := Vector2(174.0, -134.0)
const C4ISR_SYNC_INTERVAL: float = 0.25 # 4 Hz matching AirspaceC4ISRNetwork
const BDA_TICK_INTERVAL: float = 0.35

const SCENARIO_CONFIGS: Dictionary = {
	"OPEN_SEA_SE": {
		"label": "Diễn Tập Hải Chiến Đông Nam",
		"zone_center_xz": Vector2(1150.0, 920.0),
		"zone_radius_m": 850.0,
		"default_sea": 3,
		"default_air": 2,
		"default_shore": 0,
	},
	"RUGGED_ISLAND_ASSAULT": {
		"label": "Đột Kích & Công Phá Bờ Đảo Đá Lớn",
		"zone_center_xz": Vector2(2850.0, -2450.0),
		"zone_radius_m": 900.0,
		"default_sea": 2,
		"default_air": 2,
		"default_shore": 4,
	},
	"NORTH_ADIZ_AIR": {
		"label": "Phòng Không Đánh Chặn ADIZ Bắc",
		"zone_center_xz": Vector2(120.0, -1450.0),
		"zone_radius_m": 1100.0,
		"default_sea": 0,
		"default_air": 6,
		"default_shore": 0,
	},
	"JOINT_ALL_ARMS": {
		"label": "Hiệp Đồng Quân Binh Chủng Toàn Quần Đảo",
		"zone_center_xz": Vector2(1250.0, -650.0),
		"zone_radius_m": 2200.0,
		"default_sea": 4,
		"default_air": 6,
		"default_shore": 4,
	},
}

const FORCE_IDS: PackedStringArray = [
	"hq179", "csb8002", "kilo636", "s400", "bastion", "aewc", "uav01", "ka27pl", "su30mk2",
]

const TRANSIENT_CAM_NAMES: PackedStringArray = [
	"LiveFireObserverCamera",
	"DefenseGroundCam",
	"DefenseMissileChaseCam",
	"DefenseMissileNoseCam",
	"CinematicDirectorCamera",
	"FamilyLifeDirectorCamera",
	"HQ179CICLiveObsCamera",
	"AircraftObserverCamera",
	"TitleScenicCamera",
	"FlycamTPPCamera",
	"FlycamGimbalCamera",
	"UAV01PilotTPPCamera",
	"UAV01PilotEOIRCamera",
	"ChillOrbitCamera",
	"FishingShoulderCamera",
	"GuitarStageCamera",
	"VolleyballBroadcastCamera",
]

## Bound world systems
var _open_ocean: Node = null
var _missile_sim: Node = null
var _c4isr_net: Node = null
var _fleet_cmd: Node = null
var _hq179: Node = null
var _csb8002: Node = null
var _kilo636: Node = null
var _marine_base: Node = null
var _aewc: Node = null
var _uav01: Node = null
var _ka27pl: Node = null
var _su30_squadron: Node = null
var _phys_ops: Node = null
var _daily_life: Node = null

## Exercise state
var _active: bool = false
var _completed: bool = false
var _halfway_announced: bool = false
var _scenario_id: String = "OPEN_SEA_SE"
var _scenario_label: String = "Diễn Tập Hải Chiến Đông Nam"
var _zone_center_xz: Vector2 = Vector2(1150.0, 920.0)
var _zone_radius_m: float = 850.0
var _moving_targets: bool = true
var _sim_time: float = 0.0
var _elapsed_sec: float = 0.0
var _c4isr_accum: float = 0.0
var _bda_accum: float = 0.0
var _s400_fire_cd: float = 3.5
var _bastion_fire_cd: float = 5.0
var _damage_toast_cd: float = 0.0
var _auto_changed_roe: bool = false
var _prev_roe: String = "PEACEFUL"

## BDA Counters
var _total_targets: int = 0
var _destroyed_count: int = 0
var _shots_fired: int = 0
var _hits_count: int = 0
var _score: int = 0

## Pre-allocated participating force toggles
var _forces: Dictionary = {
	"hq179": true,
	"csb8002": true,
	"kilo636": true,
	"s400": true,
	"bastion": true,
	"aewc": true,
	"uav01": true,
	"ka27pl": true,
	"su30mk2": true,
}

## Pre-allocated 14-slot target pool & BDA snapshot views (0 runtime allocations)
var _targets: Array[Dictionary] = []
var _bda_targets_view: Array[Dictionary] = []
var _bda_snapshot: Dictionary = {}
var _fallback_shore_anchors: Array[Dictionary] = []

## Strictly <= 6 DC pooled visuals (0 DC when idle, cast_shadow = OFF, 0 dynamic lights!)
var _mat_matte_vc: StandardMaterial3D = null
var _mat_vfx_add: StandardMaterial3D = null
var _mat_vfx_smoke: StandardMaterial3D = null

var _sea_hulk_mm_inst: MultiMeshInstance3D = null  # DC 1 (0..3 barges)
var _sea_hulk_mm: MultiMesh = null
var _sea_usv_mm_inst: MultiMeshInstance3D = null   # DC 2 (0..3 fast USVs)
var _sea_usv_mm: MultiMesh = null
var _air_uav_mm_inst: MultiMeshInstance3D = null   # DC 3 (0..5 UAVs / orbit drones)
var _air_uav_mm: MultiMesh = null
var _air_skimmer_mm_inst: MultiMeshInstance3D = null # DC 4 (0..5 sea-skimming target missiles)
var _air_skimmer_mm: MultiMesh = null
var _vfx_add_mesh: ImmediateMesh = null
var _vfx_add_mi: MeshInstance3D = null             # DC 5 (shore beacons, skimmer flames, fire cores)
var _vfx_smoke_mesh: ImmediateMesh = null
var _vfx_smoke_mi: MeshInstance3D = null           # DC 6 (ship/shore/air smoke columns & trails)

## Exercise Observer Camera (Camera3D, far = 11000.0, Layer 1)
var _obs_cam: Camera3D = null
var _obs_cam_active: bool = false
var _obs_prev_cam: Camera3D = null
var _obs_took_interior_ext: bool = false
var _obs_focus_slot: int = -1 # -1 = zone overview, 0..13 = target slot
var _obs_orbit_yaw: float = 0.65
var _obs_orbit_pitch: float = 0.34
var _obs_smooth_pos: Vector3 = Vector3.ZERO
var _obs_smooth_look: Vector3 = Vector3.ZERO
var _obs_cam_initialized: bool = false
var _obs_dragging: bool = false
var _had_active_fx: bool = false


func _ready() -> void:
	add_to_group("live_fire_exercise_director")
	_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	_daily_life = get_node_or_null("/root/DailyLifeDirector")
	_fallback_shore_anchors = RuggedTrainingIslandBuilder.get_shore_target_anchors()
	_init_target_pool()
	_init_materials_and_visuals()
	_init_observer_camera()
	_refresh_bda_snapshot_in_place()


func _exit_tree() -> void:
	if _obs_cam_active:
		set_exercise_camera_active(false)
	if _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.current = false
	_obs_prev_cam = null
	if _vfx_add_mesh != null:
		_vfx_add_mesh.clear_surfaces()
	if _vfx_smoke_mesh != null:
		_vfx_smoke_mesh.clear_surfaces()
	if _sea_hulk_mm_inst != null and is_instance_valid(_sea_hulk_mm_inst):
		_sea_hulk_mm_inst.multimesh = null
	if _sea_usv_mm_inst != null and is_instance_valid(_sea_usv_mm_inst):
		_sea_usv_mm_inst.multimesh = null
	if _air_uav_mm_inst != null and is_instance_valid(_air_uav_mm_inst):
		_air_uav_mm_inst.multimesh = null
	if _air_skimmer_mm_inst != null and is_instance_valid(_air_skimmer_mm_inst):
		_air_skimmer_mm_inst.multimesh = null
	if _vfx_add_mi != null and is_instance_valid(_vfx_add_mi):
		_vfx_add_mi.mesh = null
	if _vfx_smoke_mi != null and is_instance_valid(_vfx_smoke_mi):
		_vfx_smoke_mi.mesh = null
	_sea_hulk_mm = null
	_sea_usv_mm = null
	_air_uav_mm = null
	_air_skimmer_mm = null
	_vfx_add_mesh = null
	_vfx_smoke_mesh = null
	_mat_matte_vc = null
	_mat_vfx_add = null
	_mat_vfx_smoke = null
	_open_ocean = null
	_missile_sim = null
	_c4isr_net = null
	_fleet_cmd = null
	_hq179 = null
	_csb8002 = null
	_kilo636 = null
	_marine_base = null
	_aewc = null
	_uav01 = null
	_ka27pl = null
	_su30_squadron = null
	_phys_ops = null
	_daily_life = null
	_targets.clear()
	_bda_targets_view.clear()
	_fallback_shore_anchors.clear()


# ==============================================================================
# PUBLIC BINDING & EXERCISE CONTROL API
# ==============================================================================
func bind_world_systems(
	open_ocean: Node,
	missile_sim: Node,
	c4isr_net: Node,
	fleet_cmd: Node,
	hq179: Node,
	csb8002: Node,
	kilo636: Node,
	marine_base: Node = null,
	aewc: Node = null,
	uav01: Node = null
) -> void:
	_open_ocean = open_ocean
	_missile_sim = missile_sim
	_c4isr_net = c4isr_net
	_fleet_cmd = fleet_cmd
	_hq179 = hq179
	_csb8002 = csb8002
	_kilo636 = kilo636
	_marine_base = marine_base
	_aewc = aewc
	_uav01 = uav01
	_ka27pl = null
	_resolve_missing_refs()


func bind_su30_squadron(sq: Node) -> void:
	_su30_squadron = sq


func is_exercise_active() -> bool:
	return _active


func is_force_enabled(force_id: String) -> bool:
	var key := force_id.strip_edges().to_lower()
	if not _forces.has(key):
		return false
	return bool(_forces[key])


func start_exercise(config: Dictionary) -> Dictionary:
	_resolve_missing_refs()

	# Clean any previous exercise targets & C4ISR tracks without announcing peacetime stop
	_reset_all_targets_hidden()
	if _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("clear_exercise_tracks"):
		_c4isr_net.call("clear_exercise_tracks")

	var raw_scen := str(config.get("scenario", "OPEN_SEA_SE")).strip_edges().to_upper()
	if not SCENARIO_CONFIGS.has(raw_scen):
		raw_scen = "OPEN_SEA_SE"
	var sc_def: Dictionary = SCENARIO_CONFIGS[raw_scen]

	_scenario_id = raw_scen
	_scenario_label = str(sc_def["label"])
	_zone_center_xz = sc_def["zone_center_xz"] as Vector2
	_zone_radius_m = float(sc_def["zone_radius_m"])
	_moving_targets = bool(config.get("moving_targets", true))

	var sea_cnt := clampi(int(config.get("sea_count", int(sc_def["default_sea"]))), 0, MAX_SEA_TARGETS)
	var air_cnt := clampi(int(config.get("air_count", int(sc_def["default_air"]))), 0, MAX_AIR_TARGETS)
	var shore_cnt := clampi(int(config.get("shore_count", int(sc_def["default_shore"]))), 0, MAX_SHORE_TARGETS)
	if sea_cnt + air_cnt + shore_cnt <= 0:
		sea_cnt = int(sc_def["default_sea"])
		air_cnt = int(sc_def["default_air"])
		shore_cnt = int(sc_def["default_shore"])
		if sea_cnt + air_cnt + shore_cnt <= 0:
			sea_cnt = 2

	# Apply participating force flags (defaults true unless explicitly false)
	var f_cfg_v: Variant = config.get("forces", {})
	var f_cfg: Dictionary = f_cfg_v as Dictionary if f_cfg_v is Dictionary else {}
	for fid: String in FORCE_IDS:
		_forces[fid] = bool(f_cfg.get(fid, true))

	# Reset scoring & timers
	_active = true
	_completed = false
	_halfway_announced = false
	_elapsed_sec = 0.0
	_c4isr_accum = 0.0
	_bda_accum = 0.0
	_s400_fire_cd = 3.2
	_bastion_fire_cd = 4.8
	_damage_toast_cd = 0.0
	_shots_fired = 0
	_hits_count = 0
	_destroyed_count = 0
	_score = 0
	_obs_focus_slot = -1

	# Populate fixed 14-slot target pool
	_spawn_sea_targets(sea_cnt)
	_spawn_air_targets(air_cnt)
	_spawn_shore_targets(shore_cnt)

	_total_targets = sea_cnt + air_cnt + shore_cnt
	_push_tracks_to_c4isr()
	_refresh_bda_snapshot_in_place()
	if not _should_hide_for_interior():
		_sync_target_multimeshes()
		_had_active_fx = true
	_orchestrate_participating_forces(sea_cnt, air_cnt, shore_cnt)

	if AudioManager != null and AudioManager.has_method("play_alert_siren"):
		AudioManager.play_alert_siren()

	var msg := "[DIỄN TẬP BẮN ĐẠN THẬT] Khai màn: %s (%d biển - %d không - %d bờ đảo = %d mục tiêu)!" % [
		_scenario_label, sea_cnt, air_cnt, shore_cnt, _total_targets
	]
	_log_exercise_quiet(msg)
	_report_op_combined_arms(2, 5.0, "Khai màn diễn tập bắn đạn thật %s (%d mục tiêu biển - không - bờ)." % [_scenario_label, _total_targets])
	exercise_state_changed.emit(true)
	bda_updated.emit(_bda_snapshot)
	exercise_announced.emit(msg)

	return {
		"ok": true,
		"scenario": _scenario_id,
		"scenario_label": _scenario_label,
		"total_targets": _total_targets,
		"bda": _bda_snapshot,
		"toast": msg,
	}


func stop_and_cleanup_exercise() -> void:
	var was_active := _active
	var had_any := _active or _total_targets > 0 or _completed
	_active = false
	_completed = false
	_halfway_announced = false
	_reset_all_targets_hidden()

	if _obs_cam_active:
		set_exercise_camera_active(false)

	_resolve_missing_refs()
	if _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("clear_exercise_tracks"):
		_c4isr_net.call("clear_exercise_tracks")

	# Silently abort active missiles/chase cam, clear vessel projectiles & restore shore battery ammo ([HIGH-9])
	if _missile_sim != null and is_instance_valid(_missile_sim):
		if _missile_sim.has_method("cancel_ship_missile_cam"):
			_missile_sim.call("cancel_ship_missile_cam")
		if _missile_sim.has_method("reset_active_engagements"):
			_missile_sim.call("reset_active_engagements", false)
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("clear_active_projectiles"):
		_hq179.call("clear_active_projectiles")
	if _csb8002 != null and is_instance_valid(_csb8002) and _csb8002.has_method("clear_active_projectiles"):
		_csb8002.call("clear_active_projectiles")
	if _kilo636 != null and is_instance_valid(_kilo636) and _kilo636.has_method("clear_active_projectiles"):
		_kilo636.call("clear_active_projectiles")
	_stow_and_reload_exercise_forces()

	# Restore peacetime ROE if we automatically raised it to WEAPONS_FREE
	if _auto_changed_roe and _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("set_roe"):
		_fleet_cmd.call("set_roe", _prev_roe)
	_auto_changed_roe = false

	_total_targets = 0
	_destroyed_count = 0
	_shots_fired = 0
	_hits_count = 0
	_score = 0
	_elapsed_sec = 0.0
	_refresh_bda_snapshot_in_place()
	_sync_target_multimeshes()
	_clear_vfx_meshes()

	if was_active:
		exercise_state_changed.emit(false)
	bda_updated.emit(_bda_snapshot)
	if had_any:
		exercise_announced.emit("[DIỄN TẬP BẮN ĐẠN THẬT] Đã kết thúc diễn tập, thu dọn toàn bộ mục tiêu, nạp lại cơ số đạn & khôi phục trạng thái thời bình!")


func register_shot_fired(_weapon_label: String, _source_name: String) -> void:
	if not _active:
		return
	_shots_fired += 1
	_refresh_bda_snapshot_in_place()
	bda_updated.emit(_bda_snapshot)


func report_weapon_impact(world_pos: Vector3, radius_m: float, damage: float, weapon_label: String, source_name: String = "Hạm Đội Trường Sa") -> bool:
	return register_weapon_hit(world_pos, radius_m, damage, weapon_label, source_name)


func register_weapon_hit(world_pos: Vector3, radius_m: float, damage: float, weapon_label: String, source_name: String) -> bool:
	if not _active or not world_pos.is_finite():
		return false
	var dmg := maxf(damage, 1.0)
	var rad := maxf(radius_m, 4.0)
	var any_hit := false
	var destroyed_now := false
	var last_hit_name := ""
	var last_hit_hp_pct := 0.0

	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]) or not bool(t["alive"]):
			continue
		var tp := t["pos"] as Vector3
		var kind := str(t["kind"])
		var hit_r := rad + float(t["hit_radius"])
		var dist := 0.0
		if kind == "SEA":
			if absf(world_pos.y - tp.y) > 42.0:
				continue
			var dx := world_pos.x - tp.x
			var dz := world_pos.z - tp.z
			dist = sqrt(dx * dx + dz * dz)
		else:
			dist = world_pos.distance_to(tp)

		if dist > hit_r:
			continue

		any_hit = true
		var prev_hp := float(t["hp"])
		var new_hp := maxf(0.0, prev_hp - dmg)
		var max_hp := maxf(float(t["max_hp"]), 1.0)
		t["hp"] = new_hp
		t["hit_flash_t"] = 0.70
		_score += int(round(minf(dmg, prev_hp)))
		last_hit_name = str(t["name"])
		last_hit_hp_pct = (new_hp / max_hp) * 100.0

		if new_hp <= 0.0:
			t["alive"] = false
			t["dead_t"] = 0.0
			_destroyed_count += 1
			destroyed_now = true
			var kill_bonus := 350 if str(t["subtype"]) == "skimmer" else 250
			_score += kill_bonus

			if _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("remove_exercise_track"):
				_c4isr_net.call("remove_exercise_track", str(t["id"]))

			# Ensure crisp visual impact even when killed by ship cannon / CIWS / torpedo
			if _missile_sim != null and is_instance_valid(_missile_sim):
				if kind == "AIR" and _missile_sim.has_method("spawn_airburst_impact"):
					_missile_sim.call("spawn_airburst_impact", tp, 1.05)
				elif kind == "SHORE" and _missile_sim.has_method("spawn_shore_or_water_impact"):
					_missile_sim.call("spawn_shore_or_water_impact", tp, true, 1.35)
				elif kind == "SEA" and _missile_sim.has_method("spawn_shore_or_water_impact"):
					_missile_sim.call("spawn_shore_or_water_impact", tp, false, 1.15)
		else:
			if _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("upsert_exercise_track"):
				_c4isr_net.call("upsert_exercise_track", str(t["id"]), kind, tp, t["vel"] as Vector3, str(t["name"]), new_hp / max_hp)

	if not any_hit:
		return false
	_hits_count += 1

	var remaining := maxi(_total_targets - _destroyed_count, 0)
	var src_s := source_name if not source_name.is_empty() else "Hạm Đội Trường Sa"
	var wpn_s := weapon_label if not weapon_label.is_empty() else "Hỏa lực"

	if destroyed_now:
		var kill_log := "[DIỄN TẬP - TIÊU DIỆT] %s (%s) hạ gục %s! Còn %d/%d mục tiêu | Điểm: %d" % [
			src_s, wpn_s, last_hit_name, remaining, _total_targets, _score
		]
		_log_exercise_quiet(kill_log)
		var is_first_kill := (_destroyed_count == 1 and _total_targets > 2)
		var is_halfway := (not _halfway_announced and _total_targets >= 4 and _destroyed_count * 2 >= _total_targets and remaining > 0)
		var is_last_remaining := (remaining == 1 and _total_targets >= 3)
		if is_halfway:
			_halfway_announced = true
		if is_first_kill or is_halfway or is_last_remaining:
			exercise_announced.emit(kill_log)
		if remaining > 0:
			var pct_k := clampf(10.0 + (float(_destroyed_count) / float(maxi(_total_targets, 1))) * 85.0, 10.0, 95.0)
			_report_op_combined_arms(3, pct_k, "Diễn tập %s: đã tiêu diệt %d/%d mục tiêu (Điểm: %d)." % [_scenario_label, _destroyed_count, _total_targets, _score])
	elif _damage_toast_cd <= 0.0:
		_damage_toast_cd = 1.8
		_log_exercise_quiet("[DIỄN TẬP - TRÚNG ĐÍCH] %s (%s) đánh trúng %s (còn %.0f%% HP)." % [
			src_s, wpn_s, last_hit_name, last_hit_hp_pct
		])
		if remaining > 0:
			var pct_h := clampf(10.0 + ((float(_destroyed_count) + clampf((100.0 - last_hit_hp_pct) * 0.005, 0.0, 0.5)) / float(maxi(_total_targets, 1))) * 85.0, 10.0, 94.0)
			_report_op_combined_arms(3, pct_h, "Hỏa lực hiệp đồng đang công phá %s (%d/%d mục tiêu bị tiêu diệt)." % [last_hit_name, _destroyed_count, _total_targets])

	if remaining <= 0 and _total_targets > 0:
		_on_exercise_completed()
	else:
		_refresh_bda_snapshot_in_place()
		bda_updated.emit(_bda_snapshot)
	return true


func get_bda_snapshot() -> Dictionary:
	return _bda_snapshot


func get_nearest_alive_target(from_pos: Vector3, kind_filter: String = "") -> Dictionary:
	if not _active:
		return {}
	var want := kind_filter.strip_edges().to_upper()
	var best_idx := -1
	var best_d2 := INF
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]) or not bool(t["alive"]):
			continue
		if not want.is_empty() and str(t["kind"]) != want:
			continue
		var tp := t["pos"] as Vector3
		var d2 := from_pos.distance_squared_to(tp)
		if d2 < best_d2:
			best_d2 = d2
			best_idx = i
	if best_idx < 0:
		return {}
	var res: Dictionary = _targets[best_idx]
	res["dist_m"] = sqrt(best_d2)
	return res


## Fast zero-alloc target lookup helpers used by MissileDefenseSimulator homing guidance
func is_target_alive(target_id: String) -> bool:
	if not _active or target_id.is_empty():
		return false
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if bool(t["enabled"]) and bool(t["alive"]) and str(t["id"]) == target_id:
			return true
	return false


func get_target_live_pos(target_id: String, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if target_id.is_empty():
		return fallback
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if bool(t["enabled"]) and str(t["id"]) == target_id:
			return t["pos"] as Vector3
	return fallback


func get_target_live_vel(target_id: String) -> Vector3:
	if target_id.is_empty():
		return Vector3.ZERO
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if bool(t["enabled"]) and bool(t["alive"]) and str(t["id"]) == target_id:
			return t["vel"] as Vector3
	return Vector3.ZERO


## Zero-alloc swept mid-air proximity check for 23mm/CIWS rounds against live Exercise AIR targets ([HIGH-12])
func check_air_proximity_hit(
	prev_pos: Vector3,
	cur_pos: Vector3,
	proximity_m: float,
	damage: float,
	weapon_label: String,
	source_name: String
) -> Vector3:
	if not _active or not cur_pos.is_finite():
		return Vector3.INF
	var seg := cur_pos - prev_pos
	var seg_len2 := seg.length_squared()
	var rad := maxf(proximity_m, 4.0)
	var best_pt := Vector3.INF
	var best_d := INF
	for i: int in range(MAX_SEA_TARGETS, MAX_SEA_TARGETS + MAX_AIR_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]) or not bool(t["alive"]):
			continue
		var tp := t["pos"] as Vector3
		var u := clampf((tp - prev_pos).dot(seg) / seg_len2, 0.0, 1.0) if seg_len2 > 1e-6 else 1.0
		var closest := prev_pos + seg * u
		var d := closest.distance_to(tp)
		if d <= rad and d < best_d:
			best_d = d
			best_pt = closest
	if best_pt.is_finite():
		register_weapon_hit(best_pt, rad, damage, weapon_label, source_name)
	return best_pt


# ==============================================================================
# EXERCISE OBSERVER CAMERA (Layer 1, far = 11000m, interior-safe)
# ==============================================================================
func toggle_exercise_camera() -> bool:
	set_exercise_camera_active(not _obs_cam_active)
	return _obs_cam_active


func is_exercise_camera_active() -> bool:
	return _obs_cam_active


func _is_transient_camera(cam: Camera3D) -> bool:
	if cam == null or not is_instance_valid(cam):
		return true
	if cam == _obs_cam:
		return true
	return TRANSIENT_CAM_NAMES.has(cam.name)


func _find_first_non_transient_camera(node: Node) -> Camera3D:
	if node == null or not is_instance_valid(node):
		return null
	if node is Camera3D:
		var c := node as Camera3D
		if c.is_inside_tree() and not _is_transient_camera(c):
			return c
	for child: Node in node.get_children():
		if child is SubViewport:
			continue
		var found := _find_first_non_transient_camera(child)
		if found != null:
			return found
	return null


func _is_vehicle_controlled(veh: Node) -> bool:
	if veh == null or not is_instance_valid(veh):
		return false
	if veh.has_method("is_controlled") and bool(veh.call("is_controlled")):
		return true
	if veh.has_method("is_controlling") and bool(veh.call("is_controlling")):
		return true
	if veh.has_method("is_player_controlling") and bool(veh.call("is_player_controlling")):
		return true
	return false


func _restore_prev_or_fallback_camera(prev_cam: Camera3D) -> void:
	var in_interior := (InteriorManager != null and InteriorManager.has_method("is_in_interior") and bool(InteriorManager.call("is_in_interior")))
	var tree := get_tree()
	if tree == null:
		return
	if in_interior:
		var p_in := tree.get_first_node_in_group("player")
		if p_in != null and is_instance_valid(p_in):
			var p_cam := p_in.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
			if p_cam != null and is_instance_valid(p_cam) and p_cam.is_inside_tree():
				p_cam.make_current()
				return
	# Resolve active controlled vehicle camera FIRST (covers all 9 vehicles via interactable_vehicles!)
	var veh_candidates: Array[Node] = []
	for vref: Node in [_hq179, _csb8002, _kilo636]:
		if vref != null and is_instance_valid(vref) and not veh_candidates.has(vref):
			veh_candidates.append(vref)
	for v_grp: Node in tree.get_nodes_in_group("interactable_vehicles"):
		if v_grp != null and is_instance_valid(v_grp) and not veh_candidates.has(v_grp):
			veh_candidates.append(v_grp)
	for grp_nm: String in ["hq179_vessel", "ssn189_submarine", "hq179_boat"]:
		var gn := tree.get_first_node_in_group(grp_nm)
		if gn != null and is_instance_valid(gn) and not veh_candidates.has(gn):
			veh_candidates.append(gn)
	for vnode: Node in veh_candidates:
		if not _is_vehicle_controlled(vnode):
			continue
		if vnode.has_method("get_active_camera"):
			var ac := vnode.call("get_active_camera") as Camera3D
			if ac != null and is_instance_valid(ac) and ac.is_inside_tree() and not _is_transient_camera(ac):
				ac.make_current()
				return
		if vnode.has_method("_activate_current_camera"):
			vnode.call("_activate_current_camera")
			return
		if vnode.has_method("_refresh_active_camera_and_lights"):
			vnode.call("_refresh_active_camera_and_lights")
			return
		var vc := _find_first_non_transient_camera(vnode)
		if vc != null:
			vc.make_current()
			return
	if prev_cam != null and is_instance_valid(prev_cam) and prev_cam.is_inside_tree() and not _is_transient_camera(prev_cam):
		prev_cam.make_current()
		return
	var player := tree.get_first_node_in_group("player")
	if player != null and is_instance_valid(player):
		var cam_p := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if cam_p != null and is_instance_valid(cam_p) and cam_p.is_inside_tree():
			cam_p.make_current()


func set_exercise_camera_active(active: bool) -> void:
	if active == _obs_cam_active:
		return
	if _obs_cam == null or not is_instance_valid(_obs_cam):
		return

	if active:
		_obs_prev_cam = null
		var vp := get_viewport()
		if vp != null:
			var cur_c := vp.get_camera_3d()
			if cur_c != null and is_instance_valid(cur_c) and not _is_transient_camera(cur_c):
				_obs_prev_cam = cur_c
		if InteriorManager != null and InteriorManager.has_method("is_in_interior") and bool(InteriorManager.call("is_in_interior")):
			var ext_already := InteriorManager.has_method("is_external_uav_pilot_view_active") and bool(InteriorManager.call("is_external_uav_pilot_view_active"))
			if not ext_already and InteriorManager.has_method("set_external_uav_pilot_view"):
				InteriorManager.call("set_external_uav_pilot_view", true)
				_obs_took_interior_ext = true
		_obs_cam_active = true
		_obs_cam_initialized = false
		_obs_dragging = false
		if _obs_focus_slot < 0 or not _is_slot_observable(_obs_focus_slot):
			_obs_focus_slot = _find_first_observable_slot()
		_update_observer_camera(0.016, true)
		_obs_cam.make_current()
		exercise_camera_changed.emit(true)
	else:
		_obs_cam_active = false
		_obs_dragging = false
		_obs_cam.current = false
		if _obs_took_interior_ext:
			_obs_took_interior_ext = false
			if InteriorManager != null and InteriorManager.has_method("set_external_uav_pilot_view"):
				InteriorManager.call("set_external_uav_pilot_view", false)
		var prev_c := _obs_prev_cam
		_obs_prev_cam = null
		_restore_prev_or_fallback_camera(prev_c)
		exercise_camera_changed.emit(false)


func cycle_exercise_camera_target() -> void:
	# Cycles: -1 (Zone Overview) -> each active/burning target slot -> wraps back to -1
	var start := _obs_focus_slot + 1
	for step: int in range(MAX_TOTAL_TARGETS + 1):
		var cand := start + step
		if cand >= MAX_TOTAL_TARGETS:
			_obs_focus_slot = -1
			_obs_cam_initialized = false
			exercise_announced.emit("[CAMERA DIỄN TẬP] Toàn cảnh khu vực: %s" % _scenario_label)
			return
		if _is_slot_observable(cand):
			_obs_focus_slot = cand
			_obs_cam_initialized = false
			var t: Dictionary = _targets[cand]
			var st_lbl := "Đang hoạt động" if bool(t["alive"]) else "Đã trúng đạn"
			exercise_announced.emit("[CAMERA DIỄN TẬP] Theo dõi %s (%s)" % [str(t["name"]), st_lbl])
			return
	_obs_focus_slot = -1
	_obs_cam_initialized = false


func _unhandled_input(event: InputEvent) -> void:
	if not _obs_cam_active:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_ESCAPE:
				set_exercise_camera_active(false)
				get_viewport().set_input_as_handled()
			elif ke.keycode == KEY_TAB:
				cycle_exercise_camera_target()
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_LEFT:
			_obs_dragging = mb.pressed
	elif event is InputEventMouseMotion and _obs_dragging:
		var mm := event as InputEventMouseMotion
		_obs_orbit_yaw = wrapf(_obs_orbit_yaw - mm.relative.x * 0.0055, -PI, PI)
		_obs_orbit_pitch = clampf(_obs_orbit_pitch + mm.relative.y * 0.0045, 0.12, 1.15)


# ==============================================================================
# MAIN ZERO-ALLOC SIMULATION LOOP
# ==============================================================================
func _process(delta: float) -> void:
	if not _active and not _obs_cam_active and _damage_toast_cd <= 0.0:
		var any_enabled := false
		for i: int in range(MAX_TOTAL_TARGETS):
			if bool(_targets[i]["enabled"]):
				any_enabled = true
				break
		if not any_enabled:
			if _had_active_fx:
				_had_active_fx = false
				_hide_all_visuals_idle()
			return

	var dt := minf(delta, 0.05)
	_sim_time += dt
	if _damage_toast_cd > 0.0:
		_damage_toast_cd = maxf(0.0, _damage_toast_cd - dt)

	var any_visual := _tick_targets(dt)

	if _active:
		_elapsed_sec += dt
		_c4isr_accum += dt
		if _c4isr_accum >= C4ISR_SYNC_INTERVAL:
			_c4isr_accum = 0.0
			_push_tracks_to_c4isr()
		_bda_accum += dt
		if _bda_accum >= BDA_TICK_INTERVAL:
			_bda_accum = 0.0
			_refresh_bda_snapshot_in_place()
			bda_updated.emit(_bda_snapshot)
		_tick_shore_batteries(dt)

	if _obs_cam_active:
		_update_observer_camera(dt, false)

	var hide_indoors := _should_hide_for_interior()
	if any_visual and not hide_indoors:
		_sync_target_multimeshes()
		_rebuild_vfx_immediate_meshes()
		_had_active_fx = true
	elif _had_active_fx:
		_had_active_fx = false
		_hide_all_visuals_idle()


func _tick_targets(dt: float) -> bool:
	var any_vis := false
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]):
			continue
		var flash_t := float(t["hit_flash_t"])
		if flash_t > 0.0:
			t["hit_flash_t"] = maxf(0.0, flash_t - dt)

		var kind := str(t["kind"])
		var alive := bool(t["alive"])
		if kind == "SEA":
			if _tick_sea_target(t, dt, alive):
				any_vis = true
		elif kind == "AIR":
			if _tick_air_target(t, dt, alive):
				any_vis = true
		else:
			if _tick_shore_target(t, dt, alive):
				any_vis = true
	return any_vis


func _tick_sea_target(t: Dictionary, dt: float, alive: bool) -> bool:
	var pos := t["pos"] as Vector3
	var vel := t["vel"] as Vector3
	var yaw := float(t["yaw"])
	var subtype := str(t["subtype"])

	if alive:
		if _moving_targets:
			var spd := float(t["speed"])
			var ph := float(t["phase"])
			var anchor := t["anchor_xz"] as Vector2
			var zig_freq := 0.24 if subtype == "usv" else 0.11
			var zig_amp := 175.0 if subtype == "usv" else 130.0
			var course_t := _sim_time * zig_freq + ph
			var desired_xz := Vector2(
				anchor.x + cos(course_t) * zig_amp,
				anchor.y + sin(course_t * 1.45) * zig_amp * 0.72
			)
			if OceanPhysics != null and OceanPhysics.has_method("clamp_marine_destination"):
				desired_xz = OceanPhysics.clamp_marine_destination(desired_xz, false)
			var to_d := desired_xz - Vector2(pos.x, pos.z)
			var dist_d := to_d.length()
			if dist_d > 4.0:
				var dir_2d := to_d / dist_d
				var target_yaw := atan2(-dir_2d.x, -dir_2d.y)
				yaw = lerp_angle(yaw, target_yaw, clampf(dt * (2.4 if subtype == "usv" else 1.1), 0.0, 1.0))
				var fwd_2d := Vector2(-sin(yaw), -cos(yaw))
				var next_xz := Vector2(pos.x, pos.z) + fwd_2d * spd * dt
				if OceanPhysics != null and OceanPhysics.has_method("clamp_marine_destination"):
					next_xz = OceanPhysics.clamp_marine_destination(next_xz, false)
				vel = Vector3((next_xz.x - pos.x) / maxf(dt, 0.001), 0.0, (next_xz.y - pos.z) / maxf(dt, 0.001))
				pos.x = next_xz.x
				pos.z = next_xz.y
			else:
				vel = Vector3.ZERO
		else:
			vel = Vector3.ZERO

		var fwd_xz := Vector2(-sin(yaw), -cos(yaw))
		var right_xz := Vector2(cos(yaw), -sin(yaw))
		var half_l := 5.5 if subtype == "usv" else 19.5
		var half_w := 2.0 if subtype == "usv" else 5.5
		var buoy := Vector4.ZERO
		if OceanPhysics != null and OceanPhysics.has_method("sample_vessel_buoyancy_4pt"):
			buoy = OceanPhysics.sample_vessel_buoyancy_4pt(Vector2(pos.x, pos.z), fwd_xz, right_xz, half_l, half_w)
		elif OceanPhysics != null and OceanPhysics.has_method("sample_wave_height"):
			buoy.x = OceanPhysics.sample_wave_height(pos.x, pos.z)
		pos.y = buoy.x
		t["pos"] = pos
		t["vel"] = vel
		t["yaw"] = yaw
		t["pitch"] = clampf(buoy.y, -0.26, 0.26)
		t["roll"] = clampf(buoy.z, -0.28, 0.28)
		t["visible"] = true
		return true

	# Sinking animation (0..9.0s -> hide cleanly)
	var dead_t := float(t["dead_t"]) + dt
	t["dead_t"] = dead_t
	t["vel"] = Vector3.ZERO
	if dead_t >= 9.2:
		t["visible"] = false
		return false
	var u := clampf(dead_t / 8.0, 0.0, 1.0)
	var ease_u := u * u * (3.0 - 2.0 * u)
	var wy := OceanPhysics.sample_wave_height(pos.x, pos.z) if (OceanPhysics != null and OceanPhysics.has_method("sample_wave_height")) else 0.0
	pos.y = wy - lerpf(0.0, 11.5, ease_u)
	t["pos"] = pos
	t["pitch"] = lerpf(0.0, deg_to_rad(-18.0), ease_u)
	t["roll"] = lerpf(0.0, deg_to_rad(42.0), clampf(dead_t / 4.2, 0.0, 1.0))
	t["visible"] = true
	return true


func _tick_air_target(t: Dictionary, dt: float, alive: bool) -> bool:
	var pos := t["pos"] as Vector3
	var vel := t["vel"] as Vector3
	var subtype := str(t["subtype"])
	var spd := float(t["speed"])
	var ph := float(t["phase"])
	var anchor := t["anchor_xz"] as Vector2
	var base_alt := float(t["base_alt"])

	if alive:
		if subtype == "skimmer":
			# Sea-skimming anti-ship target missile: 140..175 m/s at Y = 14..22m inbound toward island defense ring,
			# then peels off gracefully before 650m so it never collides with Truong Sa buildings and loops back in!
			var cur_dir := vel.normalized() if vel.length_squared() > 1.0 else Vector3(0.0, 0.0, 1.0)
			var to_isl := Vector2(ISLAND_REF_XZ.x - pos.x, ISLAND_REF_XZ.y - pos.z)
			var d_isl := to_isl.length()
			var inbound := bool(t["inbound"])
			if inbound and d_isl < 660.0:
				inbound = false
				t["inbound"] = false
			elif not inbound and d_isl > 2450.0:
				inbound = true
				t["inbound"] = true
			var goal_2d := to_isl.normalized() if (inbound and d_isl > 1.0) else ((-to_isl).normalized() if d_isl > 1.0 else Vector2(0.0, -1.0))
			if not inbound:
				# Offset lateral arc so outbound/inbound legs look tactical
				var lat := Vector2(-goal_2d.y, goal_2d.x) * (0.42 if (int(t["slot"]) % 2 == 0) else -0.42)
				goal_2d = (goal_2d + lat).normalized()
			var desired_3d := Vector3(goal_2d.x, 0.0, goal_2d.y)
			var turn_rate := 1.45 if _moving_targets else 0.95
			var new_dir := cur_dir.lerp(desired_3d, clampf(dt * turn_rate, 0.0, 1.0))
			new_dir.y = 0.0
			new_dir = new_dir.normalized() if new_dir.length_squared() > 0.001 else desired_3d
			var eff_spd := spd if _moving_targets else (spd * 0.78)
			vel = new_dir * eff_spd
			pos += vel * dt
			var wy := OceanPhysics.sample_wave_height(pos.x, pos.z) if (OceanPhysics != null and OceanPhysics.has_method("sample_wave_height")) else 0.0
			var target_y := maxf(wy + 12.0, base_alt + sin(_sim_time * 1.9 + ph) * 2.4)
			pos.y = lerpf(pos.y, clampf(target_y, 12.0, 24.0), clampf(dt * 4.5, 0.0, 1.0))
			t["yaw"] = atan2(-new_dir.x, -new_dir.z)
			t["pitch"] = 0.0
			t["roll"] = clampf(cur_dir.cross(desired_3d).y * 1.4, -0.55, 0.55)
		else:
			# High-altitude UAV racetrack or orbiting recon drone
			var prev_pos := pos
			var orbit_r := float(t["orbit_r"])
			var ang_spd := (spd if _moving_targets else (spd * 0.52)) / maxf(orbit_r, 120.0)
			var theta := float(t["orbit_ang"]) + ang_spd * dt
			t["orbit_ang"] = theta
			if subtype == "uav":
				# Wide figure-8 / racetrack crossing pattern
				pos.x = anchor.x + sin(theta) * orbit_r
				pos.z = anchor.y + sin(theta * 2.0) * (orbit_r * 0.44)
				pos.y = base_alt + sin(theta * 1.5 + ph) * 16.0
			else:
				# Smooth circular orbit drone
				pos.x = anchor.x + cos(theta) * orbit_r
				pos.z = anchor.y + sin(theta) * orbit_r
				pos.y = base_alt + sin(theta * 2.0 + ph) * 12.0
			vel = (pos - prev_pos) / maxf(dt, 0.001)
			var h_vel := Vector2(vel.x, vel.z)
			if h_vel.length_squared() > 0.25:
				t["yaw"] = atan2(-h_vel.x, -h_vel.y)
			t["pitch"] = clampf(vel.y / maxf(vel.length(), 1.0), -0.25, 0.25)
			t["roll"] = 0.24 if subtype == "orbit_drone" else sin(theta) * 0.22

		t["pos"] = pos
		t["vel"] = vel
		t["visible"] = true
		return true

	# Shot-down fiery spiral crash to sea
	var dead_t := float(t["dead_t"]) + dt
	t["dead_t"] = dead_t
	if dead_t >= 4.6:
		t["visible"] = false
		return false
	vel.y -= 28.0 * dt
	vel.x *= maxf(0.0, 1.0 - dt * 0.35)
	vel.z *= maxf(0.0, 1.0 - dt * 0.35)
	pos += vel * dt
	var wy_c := OceanPhysics.sample_wave_height(pos.x, pos.z) if (OceanPhysics != null and OceanPhysics.has_method("sample_wave_height")) else 0.0
	if pos.y <= wy_c:
		if not bool(t["splashed"]):
			t["splashed"] = true
			if _missile_sim != null and is_instance_valid(_missile_sim) and _missile_sim.has_method("spawn_shore_or_water_impact"):
				_missile_sim.call("spawn_shore_or_water_impact", Vector3(pos.x, wy_c, pos.z), false, 0.72)
		t["visible"] = false
		return false
	t["pos"] = pos
	t["vel"] = vel
	t["yaw"] = float(t["yaw"]) + dt * 2.6
	t["pitch"] = -0.68
	t["roll"] = float(t["roll"]) + dt * 4.5
	t["visible"] = true
	return true


func _tick_shore_target(t: Dictionary, dt: float, alive: bool) -> bool:
	t["vel"] = Vector3.ZERO
	if alive:
		t["visible"] = true
		return true
	# Burn with dramatic smoke/fire column for 42s after destruction (or until cleanup)
	var dead_t := float(t["dead_t"]) + dt
	t["dead_t"] = dead_t
	if dead_t >= 42.0:
		t["visible"] = false
		return false
	t["visible"] = true
	return true


# ==============================================================================
# PARTICIPATING FORCE ORCHESTRATION
# ==============================================================================
func _orchestrate_participating_forces(sea_cnt: int, air_cnt: int, shore_cnt: int) -> void:
	# 1. C-295 AEW&C 8904 Airborne Early Warning
	if bool(_forces["aewc"]) and _aewc != null and is_instance_valid(_aewc):
		var is_air := bool(_aewc.call("is_airborne")) if _aewc.has_method("is_airborne") else false
		if not is_air and _aewc.has_method("scramble_aewc"):
			_aewc.call("scramble_aewc", false)

	# 2. UAV-01 Recon Patrol (launch silently into AUTO_PATROL without hijacking camera)
	if bool(_forces["uav01"]) and _uav01 != null and is_instance_valid(_uav01):
		var st_nm := str(_uav01.call("get_uav01_state_name")) if _uav01.has_method("get_uav01_state_name") else ""
		if st_nm == "STANDBY":
			_uav01.set("_post_manual_patrol_timer", 300.0)
			if _uav01.has_method("sync_uav01_state_immediate"):
				_uav01.call("sync_uav01_state_immediate")

	# 3. Ka-27PL Shipborne ASW Helicopter from HQ-179
	if bool(_forces["ka27pl"]) and _ka27pl != null and is_instance_valid(_ka27pl):
		var k_st := str(_ka27pl.call("get_state")) if _ka27pl.has_method("get_state") else ""
		if (k_st == "hangar_stowed" or k_st == "deck_spotted_ready" or k_st == "taxi_out_to_pad" or k_st == "taxi_in_to_hangar") and _ka27pl.has_method("command_launch_asw"):
			_ka27pl.call("command_launch_asw", _zone_center_xz)

	# 3b. Su-30MK2 QRA Fighter Pair (8581/8582) Live-Fire Air-Sea Exercise Support
	if bool(_forces.get("su30mk2", false)) and _su30_squadron != null and is_instance_valid(_su30_squadron):
		if _su30_squadron.has_method("scramble_exercise"):
			_su30_squadron.call("scramble_exercise", true)

	# 4. Pre-elevate Shore Missile Batteries if enabled and valid targets exist
	if _missile_sim != null and is_instance_valid(_missile_sim) and _missile_sim.has_method("elevate_site"):
		if bool(_forces["s400"]) and air_cnt > 0:
			_missile_sim.call("elevate_site", "s400_nw", true)
			_missile_sim.call("elevate_site", "s400_ne", true)
		if bool(_forces["bastion"]) and sea_cnt > 0:
			_missile_sim.call("elevate_site", "bastion_se", true)

	# 5. Coordinate FleetCommandManager ROE & staging waypoints for participating unoccupied ships
	var any_ship_enabled := bool(_forces["hq179"]) or bool(_forces["csb8002"]) or bool(_forces["kilo636"])
	if any_ship_enabled:
		if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("get_roe") and _fleet_cmd.has_method("set_roe"):
			var cur_roe := str(_fleet_cmd.call("get_roe"))
			if cur_roe != "WEAPONS_FREE":
				_prev_roe = cur_roe
				_auto_changed_roe = true
				_fleet_cmd.call("set_roe", "WEAPONS_FREE")
		# If conducting Dao Da Lon assault or distant sea drill, steer idle participating ships into weapons range!
		var stage_center := _compute_fleet_staging_center(sea_cnt, shore_cnt)
		_stage_ship_if_idle("hq179", _hq179, stage_center + Vector2(-140.0, 120.0), 2600.0)
		_stage_ship_if_idle("csb8002", _csb8002, stage_center + Vector2(120.0, 200.0), 1750.0)
		_stage_ship_if_idle("kilo636", _kilo636, stage_center + Vector2(-240.0, -110.0), 2500.0)


func _compute_fleet_staging_center(sea_cnt: int, shore_cnt: int) -> Vector2:
	if _scenario_id == "RUGGED_ISLAND_ASSAULT" or (shore_cnt > 0 and sea_cnt == 0):
		# ~1050m SW of Dao Da Lon: deep open water, inside 1900m 76mm & 2200m 130mm & 3600m Klub-S envelopes!
		return Vector2(2120.0, -1680.0)
	if _scenario_id == "OPEN_SEA_SE":
		return Vector2(680.0, 480.0)
	if _scenario_id == "NORTH_ADIZ_AIR":
		return Vector2(460.0, -480.0)
	# JOINT_ALL_ARMS: central maritime strike box between SE sea targets, North ADIZ, and Dao Da Lon
	return Vector2(1380.0, -520.0)


func _stage_ship_if_idle(ship_id: String, ship_node: Node, desired_xz: Vector2, engage_dist_m: float) -> void:
	if not bool(_forces.get(ship_id, false)):
		return
	if ship_node == null or not is_instance_valid(ship_node) or not (ship_node is Node3D):
		return
	var controlling := false
	if ship_node.has_method("is_controlling"):
		controlling = bool(ship_node.call("is_controlling"))
	elif ship_node.has_method("is_controlled"):
		controlling = bool(ship_node.call("is_controlled"))
	elif ship_node.has_method("is_player_controlling"):
		controlling = bool(ship_node.call("is_player_controlling"))
	if controlling:
		return
	if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("get_ship_waypoints"):
		var wps_v: Variant = _fleet_cmd.call("get_ship_waypoints", ship_id)
		if wps_v is Array and (wps_v as Array).size() > 0:
			return
	var cur_p := (ship_node as Node3D).global_position
	var cur_xz := Vector2(cur_p.x, cur_p.z)
	if cur_xz.distance_to(_zone_center_xz) <= engage_dist_m:
		return
	var safe_xz := desired_xz
	if OceanPhysics != null and OceanPhysics.has_method("clamp_marine_destination"):
		safe_xz = OceanPhysics.clamp_marine_destination(desired_xz, false)
	if _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("add_ship_waypoint"):
		_fleet_cmd.call("add_ship_waypoint", ship_id, safe_xz, true)
	elif ship_node.has_method("command_goto_world_xz"):
		ship_node.call("command_goto_world_xz", safe_xz)


func _tick_shore_batteries(dt: float) -> void:
	if _missile_sim == null or not is_instance_valid(_missile_sim):
		return

	# Periodic S-400 defensive fire against active exercise air targets (prioritizes sea-skimmers!)
	if bool(_forces["s400"]):
		_s400_fire_cd -= dt
		if _s400_fire_cd <= 0.0:
			var best_air := _pick_shore_s400_target()
			if best_air >= 0 and _missile_sim.has_method("fire_s400_at_exercise_target"):
				var t: Dictionary = _targets[best_air]
				if bool(_missile_sim.call("fire_s400_at_exercise_target", str(t["id"]), t["pos"] as Vector3, str(t["name"]))):
					_s400_fire_cd = 5.4
				else:
					_s400_fire_cd = 2.0
			else:
				_s400_fire_cd = 2.0

	# Periodic Bastion-P defensive fire against active exercise sea targets
	if bool(_forces["bastion"]):
		_bastion_fire_cd -= dt
		if _bastion_fire_cd <= 0.0:
			var best_sea := _pick_shore_bastion_target()
			if best_sea >= 0 and _missile_sim.has_method("fire_bastion_at_exercise_target"):
				var t_s: Dictionary = _targets[best_sea]
				if bool(_missile_sim.call("fire_bastion_at_exercise_target", str(t_s["id"]), t_s["pos"] as Vector3, str(t_s["name"]))):
					_bastion_fire_cd = 8.4
				else:
					_bastion_fire_cd = 2.5
			else:
				_bastion_fire_cd = 2.5


func _pick_shore_s400_target() -> int:
	var best_idx := -1
	var best_score := -1e9
	for i: int in range(MAX_SEA_TARGETS, MAX_SEA_TARGETS + MAX_AIR_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]) or not bool(t["alive"]):
			continue
		var tp := t["pos"] as Vector3
		var d := Vector2(tp.x - ISLAND_REF_XZ.x, tp.z - ISLAND_REF_XZ.y).length()
		if d > 4400.0:
			continue
		var sc := (2000.0 if str(t["subtype"]) == "skimmer" else 500.0) - d * 0.45
		if sc > best_score:
			best_score = sc
			best_idx = i
	return best_idx


func _pick_shore_bastion_target() -> int:
	var best_idx := -1
	var best_d := 4400.0
	for i: int in range(MAX_SEA_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]) or not bool(t["alive"]):
			continue
		var tp := t["pos"] as Vector3
		var d := Vector2(tp.x - BASTION_SITE_XZ.x, tp.z - BASTION_SITE_XZ.y).length()
		if d < best_d:
			best_d = d
			best_idx = i
	return best_idx


# ==============================================================================
# TARGET SPAWNING (FIXED 14-SLOT POOL, ZERO RUNTIME ALLOCATIONS)
# ==============================================================================
func _spawn_sea_targets(count: int) -> void:
	var sea_center := _zone_center_xz
	if _scenario_id == "RUGGED_ISLAND_ASSAULT":
		sea_center = Vector2(2460.0, -1820.0)
	elif _scenario_id == "JOINT_ALL_ARMS":
		sea_center = Vector2(1180.0, 880.0)
	elif _scenario_id == "NORTH_ADIZ_AIR":
		sea_center = Vector2(520.0, -1180.0)

	var offsets: Array[Vector2] = [
		Vector2(-190.0, -120.0),
		Vector2(210.0, -160.0),
		Vector2(-160.0, 220.0),
		Vector2(240.0, 190.0),
	]

	for idx: int in range(MAX_SEA_TARGETS):
		var t: Dictionary = _targets[idx]
		if idx >= count:
			_disable_slot(t)
			continue
		var is_usv := (idx % 2 == 1)
		var raw_xz := sea_center + offsets[idx]
		var safe_xz := raw_xz
		if OceanPhysics != null and OceanPhysics.has_method("clamp_marine_destination"):
			safe_xz = OceanPhysics.clamp_marine_destination(raw_xz, false)
		var wy := OceanPhysics.sample_wave_height(safe_xz.x, safe_xz.y) if (OceanPhysics != null and OceanPhysics.has_method("sample_wave_height")) else 0.0
		t["enabled"] = true
		t["alive"] = true
		t["visible"] = true
		t["id"] = "EX-SEA-%d" % (idx + 1)
		t["kind"] = "SEA"
		t["subtype"] = "usv" if is_usv else "barge"
		t["name"] = ("Xuồng Bia Không Người Lái USV-%d" % (idx + 1)) if is_usv else ("Tàu Bia Thép HULK-%d" % (idx + 1))
		t["max_hp"] = 55.0 if is_usv else 100.0
		t["hp"] = float(t["max_hp"])
		t["hit_radius"] = 16.0 if is_usv else 28.0
		t["anchor_xz"] = safe_xz
		t["pos"] = Vector3(safe_xz.x, wy, safe_xz.y)
		t["vel"] = Vector3.ZERO
		t["speed"] = 18.0 if is_usv else 7.5
		t["yaw"] = float(idx) * 1.15
		t["pitch"] = 0.0
		t["roll"] = 0.0
		t["phase"] = float(idx) * 1.7
		t["dead_t"] = 0.0
		t["hit_flash_t"] = 0.0
		t["splashed"] = false


func _spawn_air_targets(count: int) -> void:
	var air_center := _zone_center_xz
	if _scenario_id == "JOINT_ALL_ARMS":
		air_center = Vector2(220.0, -1480.0)
	elif _scenario_id == "RUGGED_ISLAND_ASSAULT":
		air_center = Vector2(2680.0, -2250.0)

	var use_skimmers := (_scenario_id == "NORTH_ADIZ_AIR" or _scenario_id == "JOINT_ALL_ARMS")
	for j: int in range(MAX_AIR_TARGETS):
		var slot_idx := MAX_SEA_TARGETS + j
		var t: Dictionary = _targets[slot_idx]
		if j >= count:
			_disable_slot(t)
			continue

		var subtype := "uav"
		if use_skimmers and (j == 1 or j == 2 or (j == 4 and _scenario_id == "NORTH_ADIZ_AIR")):
			subtype = "skimmer"
		elif j == 3 or (j == 1 and not use_skimmers):
			subtype = "orbit_drone"

		t["enabled"] = true
		t["alive"] = true
		t["visible"] = true
		t["id"] = "EX-AIR-%d" % (j + 1)
		t["kind"] = "AIR"
		t["subtype"] = subtype
		t["dead_t"] = 0.0
		t["hit_flash_t"] = 0.0
		t["splashed"] = false
		t["phase"] = float(j) * 1.18

		if subtype == "skimmer":
			var az_deg := -45.0 + float(j) * 28.0
			var az_rad := deg_to_rad(az_deg)
			var start_dist := 1950.0 + float(j % 3) * 260.0
			var sx := ISLAND_REF_XZ.x + sin(az_rad) * start_dist
			var sz := ISLAND_REF_XZ.y - cos(az_rad) * start_dist
			var alt_sk := 14.0 + float(j % 3) * 3.0 # 14..20m sea-skimming!
			var spd_sk := 145.0 + float(j % 3) * 14.0 # 145..173 m/s!
			var to_i := Vector3(ISLAND_REF_XZ.x - sx, 0.0, ISLAND_REF_XZ.y - sz).normalized()
			t["name"] = "Tên Lửa Bia Bám Biển SKIM-%d" % (j + 1)
			t["max_hp"] = 45.0
			t["hp"] = 45.0
			t["hit_radius"] = 18.0
			t["anchor_xz"] = Vector2(sx, sz)
			t["base_alt"] = alt_sk
			t["speed"] = spd_sk
			t["pos"] = Vector3(sx, alt_sk, sz)
			t["vel"] = to_i * spd_sk
			t["yaw"] = atan2(-to_i.x, -to_i.z)
			t["pitch"] = 0.0
			t["roll"] = 0.0
			t["inbound"] = true
			t["orbit_r"] = 500.0
			t["orbit_ang"] = 0.0
		elif subtype == "orbit_drone":
			var orb_r := 360.0 + float(j) * 42.0
			var alt_o := 165.0 + float(j % 3) * 22.0
			var ang0 := float(j) * 1.4
			var ax := air_center.x + (float(j % 2) * 2.0 - 1.0) * 160.0
			var az := air_center.y + (float(j % 3) - 1.0) * 140.0
			t["name"] = "UAV Bia Quỹ Đạo DRN-%d" % (j + 1)
			t["max_hp"] = 55.0
			t["hp"] = 55.0
			t["hit_radius"] = 17.0
			t["anchor_xz"] = Vector2(ax, az)
			t["base_alt"] = alt_o
			t["speed"] = 64.0
			t["orbit_r"] = orb_r
			t["orbit_ang"] = ang0
			t["pos"] = Vector3(ax + cos(ang0) * orb_r, alt_o, az + sin(ang0) * orb_r)
			t["vel"] = Vector3(-sin(ang0) * 64.0, 0.0, cos(ang0) * 64.0)
			t["yaw"] = atan2(sin(ang0), -cos(ang0))
			t["pitch"] = 0.0
			t["roll"] = 0.2
			t["inbound"] = true
		else:
			var race_r := 520.0 + float(j % 3) * 140.0
			var alt_u := 190.0 + float(j % 3) * 28.0 # 190..246m high UAV
			var ang_u := float(j) * 1.05
			var ux := air_center.x + (float(j % 2) * 2.0 - 1.0) * 120.0
			var uz := air_center.y - 80.0 + float(j % 3) * 110.0
			t["name"] = "Máy Bay Bia Tầm Cao UAV-%d" % (j + 1)
			t["max_hp"] = 65.0
			t["hp"] = 65.0
			t["hit_radius"] = 18.0
			t["anchor_xz"] = Vector2(ux, uz)
			t["base_alt"] = alt_u
			t["speed"] = 82.0
			t["orbit_r"] = race_r
			t["orbit_ang"] = ang_u
			var vel_u := Vector3(cos(ang_u) * 82.0, 0.0, cos(ang_u * 2.0) * 72.0)
			t["pos"] = Vector3(ux + sin(ang_u) * race_r, alt_u, uz + sin(ang_u * 2.0) * (race_r * 0.44))
			t["vel"] = vel_u
			t["yaw"] = atan2(-vel_u.x, -vel_u.z)
			t["pitch"] = 0.0
			t["roll"] = 0.0
			t["inbound"] = true


func _spawn_shore_targets(count: int) -> void:
	var anchors: Array = _fallback_shore_anchors
	if _open_ocean != null and is_instance_valid(_open_ocean) and _open_ocean.has_method("get_training_shore_anchors"):
		var a_v: Variant = _open_ocean.call("get_training_shore_anchors")
		if a_v is Array and (a_v as Array).size() > 0:
			anchors = a_v as Array

	for k: int in range(MAX_SHORE_TARGETS):
		var slot_idx := MAX_SEA_TARGETS + MAX_AIR_TARGETS + k
		var t: Dictionary = _targets[slot_idx]
		if k >= count or k >= anchors.size():
			_disable_slot(t)
			continue
		var anc: Dictionary = anchors[k] as Dictionary
		var wp := anc.get("world_pos", Vector3(DA_LON_CENTER_XZ.x, 8.0, DA_LON_CENTER_XZ.y)) as Vector3
		var anc_id := str(anc.get("id", "shore_%d" % (k + 1)))
		var anc_nm := str(anc.get("name", "Mục Tiêu Bờ Đảo #%d" % (k + 1)))
		var anc_r := float(anc.get("radius_m", 24.0))
		t["enabled"] = true
		t["alive"] = true
		t["visible"] = true
		t["id"] = "EX-SHR-%d" % (k + 1)
		t["kind"] = "SHORE"
		t["subtype"] = anc_id
		t["name"] = anc_nm
		t["max_hp"] = 100.0
		t["hp"] = 100.0
		t["hit_radius"] = maxf(anc_r, 24.0)
		t["anchor_xz"] = Vector2(wp.x, wp.z)
		t["pos"] = wp
		t["vel"] = Vector3.ZERO
		t["speed"] = 0.0
		t["yaw"] = 0.0
		t["pitch"] = 0.0
		t["roll"] = 0.0
		t["phase"] = float(k) * 1.5
		t["dead_t"] = 0.0
		t["hit_flash_t"] = 0.0
		t["splashed"] = false


func _stow_and_reload_exercise_forces() -> void:
	if _missile_sim != null and is_instance_valid(_missile_sim):
		if _missile_sim.has_method("reload_all_sites_silent"):
			_missile_sim.call("reload_all_sites_silent")
		if _missile_sim.has_method("elevate_site"):
			_missile_sim.call("elevate_site", "bastion_se", false)
			_missile_sim.call("elevate_site", "s400_nw", false)
			_missile_sim.call("elevate_site", "s400_ne", false)
	if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("reload_all_weapons"):
		_hq179.call("reload_all_weapons", true)
	if _ka27pl != null and is_instance_valid(_ka27pl):
		var k_st := str(_ka27pl.call("get_state")) if _ka27pl.has_method("get_state") else ""
		if k_st != "hangar_stowed" and k_st != "taxi_in_to_hangar":
			if _ka27pl.has_method("command_recall"):
				_ka27pl.call("command_recall")
			elif _ka27pl.has_method("command_return_and_stow"):
				_ka27pl.call("command_return_and_stow")
	if bool(_forces.get("su30mk2", false)) and _su30_squadron != null and is_instance_valid(_su30_squadron):
		var su_mission := ""
		if _su30_squadron.has_method("get_squadron_status"):
			var st_v: Variant = _su30_squadron.call("get_squadron_status")
			if st_v is Dictionary:
				su_mission = str((st_v as Dictionary).get("active_mission_type", ""))
		if su_mission == "EXERCISE" and _su30_squadron.has_method("recall_to_base"):
			_su30_squadron.call("recall_to_base", false)


func _on_exercise_completed() -> void:
	_active = false
	_completed = true
	if _obs_cam_active:
		set_exercise_camera_active(false)
	_resolve_missing_refs()
	if _c4isr_net != null and is_instance_valid(_c4isr_net) and _c4isr_net.has_method("clear_exercise_tracks"):
		_c4isr_net.call("clear_exercise_tracks")
	_stow_and_reload_exercise_forces()
	if _auto_changed_roe and _fleet_cmd != null and is_instance_valid(_fleet_cmd) and _fleet_cmd.has_method("set_roe"):
		_fleet_cmd.call("set_roe", _prev_roe)
	_auto_changed_roe = false
	if GameState != null and GameState.has_method("add_prestige"):
		GameState.call("add_prestige", 5.0)
	if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
		AudioManager.play_radar_lock_tone()
	_refresh_bda_snapshot_in_place()
	var final_msg := "[HOÀN THÀNH DIỄN TẬP] Toàn bộ %d/%d mục tiêu (%s) đã bị tiêu diệt! Độ chính xác %.0f%% | Tổng điểm: %d (+5 Uy tín)!" % [
		_destroyed_count, _total_targets, _scenario_label, float(_bda_snapshot["accuracy_pct"]), _score
	]
	_log_exercise_quiet(final_msg)
	exercise_state_changed.emit(false)
	bda_updated.emit(_bda_snapshot)
	exercise_announced.emit(final_msg)
	_report_op_combined_arms(4, 100.0, "Hoàn thành diễn tập %s: tiêu diệt %d/%d mục tiêu, chính xác %.0f%%, điểm %d." % [
		_scenario_label, _destroyed_count, _total_targets, float(_bda_snapshot["accuracy_pct"]), _score
	])


func _push_tracks_to_c4isr() -> void:
	if _c4isr_net == null or not is_instance_valid(_c4isr_net) or not _c4isr_net.has_method("upsert_exercise_track"):
		return
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]) or not bool(t["alive"]):
			continue
		var max_hp := maxf(float(t["max_hp"]), 1.0)
		_c4isr_net.call(
			"upsert_exercise_track",
			str(t["id"]),
			str(t["kind"]),
			t["pos"] as Vector3,
			t["vel"] as Vector3,
			str(t["name"]),
			float(t["hp"]) / max_hp
		)


func _refresh_bda_snapshot_in_place() -> void:
	_bda_targets_view.clear()
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if bool(t["enabled"]):
			_bda_targets_view.append(t)
	var rem := maxi(_total_targets - _destroyed_count, 0)
	var acc := 0.0
	if _shots_fired > 0:
		acc = clampf((float(_hits_count) * 100.0) / float(_shots_fired), 0.0, 100.0)
	elif _hits_count > 0:
		acc = 100.0

	_bda_snapshot["active"] = _active
	_bda_snapshot["completed"] = _completed
	_bda_snapshot["scenario"] = _scenario_id
	_bda_snapshot["scenario_label"] = _scenario_label
	_bda_snapshot["zone_center_xz"] = _zone_center_xz
	_bda_snapshot["zone_radius_m"] = _zone_radius_m
	_bda_snapshot["total_targets"] = _total_targets
	_bda_snapshot["destroyed"] = _destroyed_count
	_bda_snapshot["remaining"] = rem
	_bda_snapshot["shots_fired"] = _shots_fired
	_bda_snapshot["hits"] = _hits_count
	_bda_snapshot["accuracy_pct"] = acc
	_bda_snapshot["score"] = _score
	_bda_snapshot["elapsed_sec"] = _elapsed_sec
	_bda_snapshot["targets"] = _bda_targets_view


# ==============================================================================
# OBSERVER CAMERA MOTION
# ==============================================================================
func _init_observer_camera() -> void:
	_obs_cam = Camera3D.new()
	_obs_cam.name = "LiveFireObserverCamera"
	_obs_cam.fov = 52.0
	_obs_cam.near = 0.5
	_obs_cam.far = 11000.0
	_obs_cam.cull_mask = 1
	_obs_cam.current = false
	add_child(_obs_cam)


func _is_slot_observable(idx: int) -> bool:
	if idx < 0 or idx >= MAX_TOTAL_TARGETS:
		return false
	var t: Dictionary = _targets[idx]
	return bool(t["enabled"]) and bool(t["visible"])


func _find_first_observable_slot() -> int:
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if bool(t["enabled"]) and bool(t["alive"]):
			return i
	return -1


func _update_observer_camera(dt: float, snap: bool) -> void:
	if _obs_cam == null or not is_instance_valid(_obs_cam):
		return
	if not _obs_dragging:
		_obs_orbit_yaw = wrapf(_obs_orbit_yaw + dt * 0.14, -PI, PI)

	var look_pt := Vector3(_zone_center_xz.x, 12.0, _zone_center_xz.y)
	var orbit_dist := clampf(_zone_radius_m * 0.55, 220.0, 560.0)
	if _obs_focus_slot >= 0 and _is_slot_observable(_obs_focus_slot):
		var t: Dictionary = _targets[_obs_focus_slot]
		var tp := t["pos"] as Vector3
		var k := str(t["kind"])
		look_pt = tp + Vector3(0.0, 5.0 if k != "AIR" else 0.0, 0.0)
		orbit_dist = 95.0 if k == "AIR" else (145.0 if k == "SEA" else 175.0)
	elif _obs_focus_slot >= 0:
		# Focused target finished sinking/disappearing -> auto-advance cleanly
		_obs_focus_slot = _find_first_observable_slot()

	var cos_p := cos(_obs_orbit_pitch)
	var cam_off := Vector3(
		sin(_obs_orbit_yaw) * cos_p * orbit_dist,
		sin(_obs_orbit_pitch) * orbit_dist,
		cos(_obs_orbit_yaw) * cos_p * orbit_dist
	)
	var desired_pos := look_pt + cam_off
	var wy := OceanPhysics.sample_wave_height(desired_pos.x, desired_pos.z) if (OceanPhysics != null and OceanPhysics.has_method("sample_wave_height")) else 0.0
	var ground_y := maxf(wy + 12.0, 12.0)
	var dl_lx := desired_pos.x - DA_LON_CENTER_XZ.x
	var dl_lz := desired_pos.z - DA_LON_CENTER_XZ.y
	if dl_lx * dl_lx + dl_lz * dl_lz < 460.0 * 460.0:
		ground_y = maxf(ground_y, RuggedTrainingIslandBuilder.sample_da_lon_height(dl_lx, dl_lz) + 14.0)
	desired_pos.y = maxf(desired_pos.y, ground_y)

	if snap or not _obs_cam_initialized:
		_obs_smooth_pos = desired_pos
		_obs_smooth_look = look_pt
		_obs_cam_initialized = true
	else:
		var a := clampf(dt * 5.2, 0.0, 1.0)
		_obs_smooth_pos = _obs_smooth_pos.lerp(desired_pos, a)
		_obs_smooth_look = _obs_smooth_look.lerp(look_pt, clampf(dt * 7.5, 0.0, 1.0))

	var diff := _obs_smooth_look - _obs_smooth_pos
	if diff.length_squared() > 0.01:
		var dir := diff.normalized()
		var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
		_obs_cam.look_at_from_position(_obs_smooth_pos, _obs_smooth_look, up)


# ==============================================================================
# ULTRA-LEAN VISUAL PIPELINE (<= 6 DC ACTIVE, 0 DC IDLE, 0 DYNAMIC LIGHTS!)
# ==============================================================================
func _init_target_pool() -> void:
	_targets.clear()
	for i: int in range(MAX_TOTAL_TARGETS):
		var kind := "SEA" if i < MAX_SEA_TARGETS else ("AIR" if i < MAX_SEA_TARGETS + MAX_AIR_TARGETS else "SHORE")
		_targets.append({
			"slot": i,
			"enabled": false,
			"alive": false,
			"visible": false,
			"id": "",
			"kind": kind,
			"subtype": "",
			"name": "",
			"hp": 0.0,
			"max_hp": 100.0,
			"hit_radius": 20.0,
			"anchor_xz": Vector2.ZERO,
			"base_alt": 0.0,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"speed": 0.0,
			"yaw": 0.0,
			"pitch": 0.0,
			"roll": 0.0,
			"phase": 0.0,
			"orbit_r": 400.0,
			"orbit_ang": 0.0,
			"inbound": true,
			"dead_t": 0.0,
			"hit_flash_t": 0.0,
			"splashed": false,
			"dist_m": 0.0,
		})
	_bda_snapshot = {
		"active": false,
		"completed": false,
		"scenario": _scenario_id,
		"scenario_label": _scenario_label,
		"zone_center_xz": _zone_center_xz,
		"zone_radius_m": _zone_radius_m,
		"total_targets": 0,
		"destroyed": 0,
		"remaining": 0,
		"shots_fired": 0,
		"hits": 0,
		"accuracy_pct": 0.0,
		"score": 0,
		"elapsed_sec": 0.0,
		"targets": _bda_targets_view,
	}


func _disable_slot(t: Dictionary) -> void:
	t["enabled"] = false
	t["alive"] = false
	t["visible"] = false
	t["id"] = ""
	t["hp"] = 0.0
	t["vel"] = Vector3.ZERO
	t["dead_t"] = 0.0
	t["hit_flash_t"] = 0.0
	t["splashed"] = false


func _reset_all_targets_hidden() -> void:
	for i: int in range(MAX_TOTAL_TARGETS):
		_disable_slot(_targets[i])


func _init_materials_and_visuals() -> void:
	# Matte PBR vertex-color material (GEMINI.md roughness 0.72-0.84, metallic_specular 0.16-0.24)
	_mat_matte_vc = StandardMaterial3D.new()
	_mat_matte_vc.vertex_color_use_as_albedo = true
	_mat_matte_vc.roughness = 0.80
	_mat_matte_vc.metallic = 0.20
	_mat_matte_vc.metallic_specular = 0.20

	# Additive unshaded VFX (beacons, skimmer exhaust, fire cores -> 0 dynamic lights!)
	_mat_vfx_add = StandardMaterial3D.new()
	_mat_vfx_add.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_vfx_add.vertex_color_use_as_albedo = true
	_mat_vfx_add.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_vfx_add.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_vfx_add.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_vfx_add.no_depth_test = false
	_mat_vfx_add.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# Alpha-blended unshaded smoke columns & trails
	_mat_vfx_smoke = StandardMaterial3D.new()
	_mat_vfx_smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_vfx_smoke.vertex_color_use_as_albedo = true
	_mat_vfx_smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_vfx_smoke.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	_mat_vfx_smoke.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_vfx_smoke.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# DC 1: Sea Target Hulk Barges (4 instances)
	_sea_hulk_mm = MultiMesh.new()
	_sea_hulk_mm.transform_format = MultiMesh.TRANSFORM_3D
	_sea_hulk_mm.instance_count = MAX_SEA_TARGETS
	_sea_hulk_mm.mesh = _build_sea_hulk_mesh()
	_sea_hulk_mm_inst = _make_mm_inst("ExerciseSeaHulksMM", _sea_hulk_mm)

	# DC 2: Sea Fast Unmanned Surface Drones (USV, 4 instances)
	_sea_usv_mm = MultiMesh.new()
	_sea_usv_mm.transform_format = MultiMesh.TRANSFORM_3D
	_sea_usv_mm.instance_count = MAX_SEA_TARGETS
	_sea_usv_mm.mesh = _build_sea_usv_mesh()
	_sea_usv_mm_inst = _make_mm_inst("ExerciseSeaUSVsMM", _sea_usv_mm)

	# DC 3: Air High-Altitude UAVs & Orbit Drones (6 instances)
	_air_uav_mm = MultiMesh.new()
	_air_uav_mm.transform_format = MultiMesh.TRANSFORM_3D
	_air_uav_mm.instance_count = MAX_AIR_TARGETS
	_air_uav_mm.mesh = _build_air_uav_mesh()
	_air_uav_mm_inst = _make_mm_inst("ExerciseAirUAVsMM", _air_uav_mm)

	# DC 4: Air Sea-Skimming Anti-Ship Target Missiles (6 instances)
	_air_skimmer_mm = MultiMesh.new()
	_air_skimmer_mm.transform_format = MultiMesh.TRANSFORM_3D
	_air_skimmer_mm.instance_count = MAX_AIR_TARGETS
	_air_skimmer_mm.mesh = _build_air_skimmer_mesh()
	_air_skimmer_mm_inst = _make_mm_inst("ExerciseAirSkimmersMM", _air_skimmer_mm)

	# DC 5: Shared Additive VFX ImmediateMesh (shore beacons, skimmer flames, fire cores)
	_vfx_add_mesh = ImmediateMesh.new()
	_vfx_add_mi = MeshInstance3D.new()
	_vfx_add_mi.name = "ExerciseVfxAddIM"
	_vfx_add_mi.mesh = _vfx_add_mesh
	_vfx_add_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_add_mi.layers = 1
	_vfx_add_mi.extra_cull_margin = 4000.0
	_vfx_add_mi.visible = false
	add_child(_vfx_add_mi)

	# DC 6: Shared Smoke VFX ImmediateMesh (ship/shore/air smoke columns)
	_vfx_smoke_mesh = ImmediateMesh.new()
	_vfx_smoke_mi = MeshInstance3D.new()
	_vfx_smoke_mi.name = "ExerciseVfxSmokeIM"
	_vfx_smoke_mi.mesh = _vfx_smoke_mesh
	_vfx_smoke_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_smoke_mi.layers = 1
	_vfx_smoke_mi.extra_cull_margin = 4000.0
	_vfx_smoke_mi.visible = false
	add_child(_vfx_smoke_mi)

	_hide_all_visuals_idle()


func _make_mm_inst(node_name: String, mm: MultiMesh) -> MultiMeshInstance3D:
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.layers = 1
	inst.extra_cull_margin = 4000.0
	inst.visible = false
	add_child(inst)
	return inst


func _hide_all_visuals_idle() -> void:
	if _sea_hulk_mm_inst != null and _sea_hulk_mm_inst.visible:
		_sea_hulk_mm_inst.visible = false
	if _sea_usv_mm_inst != null and _sea_usv_mm_inst.visible:
		_sea_usv_mm_inst.visible = false
	if _air_uav_mm_inst != null and _air_uav_mm_inst.visible:
		_air_uav_mm_inst.visible = false
	if _air_skimmer_mm_inst != null and _air_skimmer_mm_inst.visible:
		_air_skimmer_mm_inst.visible = false
	_clear_vfx_meshes()


func _clear_vfx_meshes() -> void:
	if _vfx_add_mesh != null:
		_vfx_add_mesh.clear_surfaces()
	if _vfx_add_mi != null and _vfx_add_mi.visible:
		_vfx_add_mi.visible = false
	if _vfx_smoke_mesh != null:
		_vfx_smoke_mesh.clear_surfaces()
	if _vfx_smoke_mi != null and _vfx_smoke_mi.visible:
		_vfx_smoke_mi.visible = false


func _sync_target_multimeshes() -> void:
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0.0, -900.0, 0.0))

	# Sea Targets (slots 0..3 -> split between Hulk Barge MM and Fast USV MM)
	var any_hulk := false
	var any_usv := false
	for i: int in range(MAX_SEA_TARGETS):
		var t: Dictionary = _targets[i]
		var show := bool(t["enabled"]) and bool(t["visible"])
		var xf := hidden_xf
		if show:
			var b := Basis.from_euler(Vector3(float(t["pitch"]), float(t["yaw"]), float(t["roll"])))
			xf = Transform3D(b, t["pos"] as Vector3)
		if show and str(t["subtype"]) == "usv":
			_sea_usv_mm.set_instance_transform(i, xf)
			_sea_hulk_mm.set_instance_transform(i, hidden_xf)
			any_usv = true
		elif show:
			_sea_hulk_mm.set_instance_transform(i, xf)
			_sea_usv_mm.set_instance_transform(i, hidden_xf)
			any_hulk = true
		else:
			_sea_hulk_mm.set_instance_transform(i, hidden_xf)
			_sea_usv_mm.set_instance_transform(i, hidden_xf)
	_sea_hulk_mm_inst.visible = any_hulk
	_sea_usv_mm_inst.visible = any_usv

	# Air Targets (slots 4..9 -> split between High UAV/Drone MM and Sea-Skimmer MM)
	var any_uav := false
	var any_skim := false
	for j: int in range(MAX_AIR_TARGETS):
		var t_a: Dictionary = _targets[MAX_SEA_TARGETS + j]
		var show_a := bool(t_a["enabled"]) and bool(t_a["visible"])
		var xf_a := hidden_xf
		if show_a:
			var b_a := Basis.from_euler(Vector3(float(t_a["pitch"]), float(t_a["yaw"]), float(t_a["roll"])))
			xf_a = Transform3D(b_a, t_a["pos"] as Vector3)
		if show_a and str(t_a["subtype"]) == "skimmer":
			_air_skimmer_mm.set_instance_transform(j, xf_a)
			_air_uav_mm.set_instance_transform(j, hidden_xf)
			any_skim = true
		elif show_a:
			_air_uav_mm.set_instance_transform(j, xf_a)
			_air_skimmer_mm.set_instance_transform(j, hidden_xf)
			any_uav = true
		else:
			_air_uav_mm.set_instance_transform(j, hidden_xf)
			_air_skimmer_mm.set_instance_transform(j, hidden_xf)
	_air_uav_mm_inst.visible = any_uav
	_air_skimmer_mm_inst.visible = any_skim


func _rebuild_vfx_immediate_meshes() -> void:
	_vfx_add_mesh.clear_surfaces()
	_vfx_smoke_mesh.clear_surfaces()

	var has_add := false
	var has_smoke := false
	for i: int in range(MAX_TOTAL_TARGETS):
		var t: Dictionary = _targets[i]
		if not bool(t["enabled"]) or not bool(t["visible"]):
			continue
		var kind := str(t["kind"])
		var alive := bool(t["alive"])
		var hp_ratio := float(t["hp"]) / maxf(float(t["max_hp"]), 1.0)
		var flash := float(t["hit_flash_t"]) > 0.0
		var dead_t := float(t["dead_t"])
		if kind == "SHORE":
			if alive or dead_t < 41.5:
				has_add = true
			if (not alive and dead_t < 41.5) or (alive and hp_ratio < 0.65):
				has_smoke = true
		elif kind == "AIR":
			if (alive and str(t["subtype"]) == "skimmer") or not alive or flash:
				has_add = true
			if not alive or hp_ratio < 0.65:
				has_smoke = true
		else:
			if (not alive and dead_t < 8.35) or (alive and (hp_ratio < 0.60 or flash)):
				has_add = true
			if (not alive and dead_t < 8.90) or (alive and hp_ratio < 0.60):
				has_smoke = true

	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	var cam_pos := cam.global_position if (cam != null and is_instance_valid(cam)) else Vector3(0.0, 50.0, 0.0)

	# DC 5: Additive VFX (shore red-orange tactical beacons, sea-skimmer exhaust tails, burning fire cores)
	if has_add:
		_vfx_add_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_vfx_add)
		var pulse := 0.78 + 0.22 * sin(_sim_time * 5.2)
		for i: int in range(MAX_TOTAL_TARGETS):
			var t: Dictionary = _targets[i]
			if not bool(t["enabled"]) or not bool(t["visible"]):
				continue
			var pos := t["pos"] as Vector3
			var kind := str(t["kind"])
			var alive := bool(t["alive"])
			var hp_ratio := float(t["hp"]) / maxf(float(t["max_hp"]), 1.0)
			var flash := float(t["hit_flash_t"])

			if kind == "SHORE":
				if alive:
					# Tactical red-orange ground target ring + elevated beacon chevron (0 dynamic lights!)
					var ring_col := Color(1.0, 0.34, 0.08, 0.72 * pulse)
					var core_col := Color(1.0, 0.56, 0.14, 0.85 * pulse)
					_im_flat_ring(_vfx_add_mesh, pos + Vector3(0.0, 1.4, 0.0), 11.0, 14.5, ring_col, 14)
					_im_plume_column(_vfx_add_mesh, pos + Vector3(0.0, 1.5, 0.0), 18.0 + 4.0 * pulse, 2.2, 0.35, core_col, Color(1.0, 0.25, 0.04, 0.0), 6)
					if hp_ratio < 0.65 or flash > 0.0:
						_im_plume_column(_vfx_add_mesh, pos + Vector3(0.0, 1.0, 0.0), 13.0, 4.5, 1.2, Color(1.0, 0.55, 0.12, 0.75), Color(0.95, 0.22, 0.04, 0.0), 6)
				else:
					var fade_b := clampf(1.0 - float(t["dead_t"]) / 42.0, 0.0, 1.0)
					var fh := (16.0 + 4.5 * sin(_sim_time * 9.0 + float(i))) * fade_b
					_im_plume_column(_vfx_add_mesh, pos + Vector3(0.0, 0.8, 0.0), fh, 6.2, 1.8, Color(1.0, 0.62, 0.14, 0.88 * fade_b), Color(1.0, 0.20, 0.03, 0.0), 6)
			elif kind == "AIR":
				if alive and str(t["subtype"]) == "skimmer":
					var fwd := (t["vel"] as Vector3).normalized() if (t["vel"] as Vector3).length_squared() > 1.0 else Vector3.FORWARD
					var fl_len := 13.5 + 3.0 * sin(_sim_time * 34.0 + float(i))
					_im_flame_cone(_vfx_add_mesh, pos - fwd * 3.8, -fwd, 0.85, 0.08, fl_len, Color(1.0, 0.52, 0.12, 0.92), Color(1.0, 0.18, 0.03, 0.0), 6)
				if not alive or flash > 0.0:
					var r_f := 8.5 if not alive else (7.0 * flash)
					_im_billboard_disc(_vfx_add_mesh, pos, cam_pos, r_f, Color(1.0, 0.58, 0.14, 0.85), 8)
			else:
				if not alive or hp_ratio < 0.60 or flash > 0.0:
					var fade_s := clampf(1.0 - float(t["dead_t"]) / 8.5, 0.0, 1.0) if not alive else 1.0
					var h_fire := (12.0 if not alive else 7.5) * fade_s
					_im_plume_column(_vfx_add_mesh, pos + Vector3(0.0, 2.2, 0.0), h_fire, 4.4, 1.2, Color(1.0, 0.55, 0.12, 0.84 * fade_s), Color(1.0, 0.18, 0.04, 0.0), 6)
		_vfx_add_mesh.surface_end()
		_vfx_add_mi.visible = true
	else:
		_vfx_add_mi.visible = false

	# DC 6: Alpha-Blended Dark Smoke Columns & Air Crash Smoke Trails
	if has_smoke:
		_vfx_smoke_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_vfx_smoke)
		var wind_drift := Vector3(12.0, 0.0, 6.0)
		for i: int in range(MAX_TOTAL_TARGETS):
			var t: Dictionary = _targets[i]
			if not bool(t["enabled"]) or not bool(t["visible"]):
				continue
			var pos := t["pos"] as Vector3
			var kind := str(t["kind"])
			var alive := bool(t["alive"])
			var hp_ratio := float(t["hp"]) / maxf(float(t["max_hp"]), 1.0)
			if kind == "SHORE" and (not alive or hp_ratio < 0.65):
				var fade_sh := clampf(1.0 - float(t["dead_t"]) / 42.0, 0.0, 1.0) if not alive else 0.72
				var col_h := (46.0 if not alive else 26.0) * fade_sh
				_im_drifting_smoke_column(_vfx_smoke_mesh, pos + Vector3(0.0, 2.0, 0.0), col_h, 4.8, 16.5, wind_drift, Color(0.14, 0.13, 0.13, 0.78 * fade_sh), Color(0.24, 0.24, 0.25, 0.0), 6)
			elif kind == "SEA" and (not alive or hp_ratio < 0.60):
				var fade_se := clampf(1.0 - float(t["dead_t"]) / 9.0, 0.0, 1.0) if not alive else 0.78
				var col_h2 := (34.0 if not alive else 22.0) * fade_se
				_im_drifting_smoke_column(_vfx_smoke_mesh, pos + Vector3(0.0, 2.5, 0.0), col_h2, 3.8, 12.5, wind_drift, Color(0.15, 0.15, 0.16, 0.76 * fade_se), Color(0.26, 0.27, 0.28, 0.0), 6)
			elif kind == "AIR" and (not alive or hp_ratio < 0.65):
				var vel := t["vel"] as Vector3
				var back_d := -vel.normalized() if vel.length_squared() > 1.0 else Vector3.UP
				_im_flame_cone(_vfx_smoke_mesh, pos, back_d, 1.6, 7.5, 42.0 if not alive else 24.0, Color(0.16, 0.15, 0.15, 0.78), Color(0.28, 0.28, 0.29, 0.0), 6)
		_vfx_smoke_mesh.surface_end()
		_vfx_smoke_mi.visible = true
	else:
		_vfx_smoke_mi.visible = false


func _should_hide_for_interior() -> bool:
	if _obs_cam_active:
		return false
	if InteriorManager == null or not InteriorManager.has_method("is_in_interior"):
		return false
	if not bool(InteriorManager.call("is_in_interior")):
		return false
	if InteriorManager.has_method("is_external_uav_pilot_view_active") and bool(InteriorManager.call("is_external_uav_pilot_view_active")):
		return false
	var bid := str(InteriorManager.get("current_building_id"))
	return bid != "uav_ops" and bid != "bastion_ops" and bid != "s400_ops_nw" and bid != "s400_ops_ne" and bid != "commander_home" and bid != "hq179_interior"


func _resolve_missing_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _open_ocean == null or not is_instance_valid(_open_ocean):
		_open_ocean = tree.get_first_node_in_group("open_ocean_world")
	if _missile_sim == null or not is_instance_valid(_missile_sim):
		_missile_sim = tree.get_first_node_in_group("missile_defense_simulator")
	if _c4isr_net == null or not is_instance_valid(_c4isr_net):
		_c4isr_net = tree.get_first_node_in_group("airspace_c4isr_network")
	if _fleet_cmd == null or not is_instance_valid(_fleet_cmd):
		_fleet_cmd = tree.get_first_node_in_group("fleet_command_manager")
	if _hq179 == null or not is_instance_valid(_hq179):
		_hq179 = tree.get_first_node_in_group("hq179_vessel")
	if _csb8002 == null or not is_instance_valid(_csb8002):
		_csb8002 = tree.get_first_node_in_group("csb8002_vessel")
		if (_csb8002 == null or not is_instance_valid(_csb8002)) and IslandCommandManager != null:
			var cv: Variant = IslandCommandManager.get("_csb8002")
			if cv is Node and is_instance_valid(cv as Node):
				_csb8002 = cv as Node
	if _kilo636 == null or not is_instance_valid(_kilo636):
		_kilo636 = tree.get_first_node_in_group("ssn189_submarine")
		if (_kilo636 == null or not is_instance_valid(_kilo636)) and IslandCommandManager != null:
			var kv: Variant = IslandCommandManager.get("_ssn189")
			if kv is Node and is_instance_valid(kv as Node):
				_kilo636 = kv as Node
	if _marine_base == null or not is_instance_valid(_marine_base):
		_marine_base = tree.get_first_node_in_group("marine_base_defense")
	if _aewc == null or not is_instance_valid(_aewc):
		_aewc = tree.get_first_node_in_group("c295_aewc")
	if _uav01 == null or not is_instance_valid(_uav01):
		_uav01 = tree.get_first_node_in_group("uav_airfield_system")
	if _ka27pl == null or not is_instance_valid(_ka27pl):
		if _hq179 != null and is_instance_valid(_hq179) and _hq179.has_method("get_ka27_heli"):
			_ka27pl = _hq179.call("get_ka27_heli") as Node
		if _ka27pl == null or not is_instance_valid(_ka27pl):
			_ka27pl = tree.get_first_node_in_group("ka27pl_ship_heli")
	if _su30_squadron == null or not is_instance_valid(_su30_squadron):
		_su30_squadron = tree.get_first_node_in_group("su30_squadron")
	if _phys_ops == null or not is_instance_valid(_phys_ops):
		_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	if _daily_life == null or not is_instance_valid(_daily_life):
		_daily_life = get_node_or_null("/root/DailyLifeDirector")


func _log_exercise_quiet(msg: String) -> void:
	if _daily_life == null or not is_instance_valid(_daily_life):
		_daily_life = get_node_or_null("/root/DailyLifeDirector")
	if _daily_life != null and is_instance_valid(_daily_life) and _daily_life.has_method("add_command_log"):
		_daily_life.call("add_command_log", "exercise", msg, false)


func _report_op_combined_arms(stage: int, progress_pct: float, note: String) -> void:
	if _phys_ops == null or not is_instance_valid(_phys_ops):
		_phys_ops = get_node_or_null("/root/PhysicalOperationsDirector")
	if _phys_ops != null and is_instance_valid(_phys_ops) and _phys_ops.has_method("report_external_op_progress"):
		_phys_ops.call("report_external_op_progress", "op_combined_arms", stage, progress_pct, note)


# ==============================================================================
# BUILD-TIME BATCHED MATTE PBR MESHES (CALLED ONCE IN _ready())
# ==============================================================================
func _build_sea_hulk_mesh() -> ArrayMesh:
	# 42m grey steel target hulk barge with high-vis orange target panels & radar corner reflector
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_hull := Color(0.32, 0.35, 0.38)
	var c_rust := Color(0.46, 0.24, 0.16)
	var c_deck := Color(0.42, 0.44, 0.46)
	var c_orange := Color(0.88, 0.34, 0.10)
	var c_white := Color(0.86, 0.88, 0.88)
	_st_box(st, Vector3(0.0, 1.2, 0.0), Vector3(11.0, 3.8, 40.0), c_hull)
	_st_box(st, Vector3(0.0, -0.3, 0.0), Vector3(11.2, 1.3, 40.4), c_rust)
	_st_box(st, Vector3(0.0, 3.25, 0.0), Vector3(11.3, 0.35, 40.6), c_deck)
	# Bow & stern high-contrast orange target panels
	_st_box(st, Vector3(0.0, 3.55, -13.5), Vector3(8.2, 0.22, 6.0), c_orange)
	_st_box(st, Vector3(0.0, 3.55, 13.5), Vector3(8.2, 0.22, 6.0), c_orange)
	_st_box(st, Vector3(0.0, 3.65, 0.0), Vector3(6.6, 0.22, 6.6), c_white)
	_st_box(st, Vector3(0.0, 3.78, 0.0), Vector3(3.6, 0.22, 3.6), c_orange)
	# Target superstructure & corner reflector mast
	_st_box(st, Vector3(0.0, 6.4, 7.5), Vector3(7.6, 6.0, 9.5), c_hull)
	_st_box(st, Vector3(0.0, 10.6, 7.5), Vector3(0.8, 5.2, 0.8), c_deck)
	_st_box(st, Vector3(0.0, 12.6, 7.5), Vector3(3.8, 2.2, 0.4), c_orange)
	_st_box(st, Vector3(0.0, 12.6, 7.5), Vector3(0.4, 2.2, 3.8), c_white)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_matte_vc)
	return mesh


func _build_sea_usv_mesh() -> ArrayMesh:
	# 12m fast orange-grey unmanned surface target drone (low stealth silhouette)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_grey := Color(0.28, 0.32, 0.36)
	var c_orange := Color(0.90, 0.36, 0.09)
	var c_dark := Color(0.18, 0.20, 0.24)
	_st_box(st, Vector3(0.0, 0.65, 0.4), Vector3(3.4, 1.5, 9.6), c_grey)
	_st_box(st, Vector3(0.0, 0.82, -5.2), Vector3(2.2, 1.2, 2.8), c_orange)
	_st_box(st, Vector3(0.0, 1.65, 1.2), Vector3(2.4, 1.1, 4.2), c_orange)
	_st_box(st, Vector3(0.0, 2.75, 1.6), Vector3(0.35, 1.8, 0.35), c_dark)
	_st_box(st, Vector3(0.0, 3.55, 1.6), Vector3(1.4, 0.55, 1.4), c_orange)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_matte_vc)
	return mesh


func _build_air_uav_mesh() -> ArrayMesh:
	# 8.5m high-visibility orange & white target UAV / orbiting drone (nose -Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_orange := Color(0.92, 0.34, 0.09)
	var c_white := Color(0.88, 0.90, 0.92)
	var c_dark := Color(0.22, 0.25, 0.28)
	_st_box(st, Vector3(0.0, 0.0, 0.0), Vector3(1.15, 0.95, 7.6), c_orange)
	_st_box(st, Vector3(0.0, 0.0, -4.4), Vector3(0.65, 0.65, 1.6), c_dark)
	_st_box(st, Vector3(0.0, 0.08, -0.4), Vector3(10.8, 0.22, 1.65), c_white)
	_st_box(st, Vector3(-4.6, 0.08, -0.4), Vector3(1.6, 0.24, 1.68), c_orange)
	_st_box(st, Vector3(4.6, 0.08, -0.4), Vector3(1.6, 0.24, 1.68), c_orange)
	_st_box(st, Vector3(0.0, 0.95, 3.2), Vector3(0.22, 1.9, 1.45), c_orange)
	_st_box(st, Vector3(0.0, 0.15, 3.2), Vector3(3.8, 0.18, 1.05), c_white)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_matte_vc)
	return mesh


func _build_air_skimmer_mesh() -> ArrayMesh:
	# 7.5m dark-red/grey sea-skimming anti-ship target missile (nose -Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_red := Color(0.84, 0.18, 0.12)
	var c_grey := Color(0.32, 0.34, 0.38)
	var c_yellow := Color(0.94, 0.68, 0.12)
	_st_box(st, Vector3(0.0, 0.0, 0.0), Vector3(0.82, 0.82, 6.4), c_grey)
	_st_box(st, Vector3(0.0, 0.0, -3.9), Vector3(0.46, 0.46, 1.6), c_red)
	_st_box(st, Vector3(0.0, 0.0, -1.5), Vector3(0.86, 0.86, 0.7), c_yellow)
	_st_box(st, Vector3(0.0, 0.0, 0.6), Vector3(4.2, 0.16, 1.35), c_red)
	_st_box(st, Vector3(0.0, 0.0, 2.7), Vector3(2.2, 0.14, 0.95), c_grey)
	_st_box(st, Vector3(0.0, 0.0, 2.7), Vector3(0.14, 2.2, 0.95), c_grey)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_matte_vc)
	return mesh


# ==============================================================================
# LOW-LEVEL ZERO-ALLOC GEOMETRY HELPERS
# ==============================================================================
static func _st_box(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color) -> void:
	var h := sz * 0.5
	var c0 := center + Vector3(-h.x, -h.y, -h.z)
	var c1 := center + Vector3( h.x, -h.y, -h.z)
	var c2 := center + Vector3( h.x,  h.y, -h.z)
	var c3 := center + Vector3(-h.x,  h.y, -h.z)
	var c4 := center + Vector3(-h.x, -h.y,  h.z)
	var c5 := center + Vector3( h.x, -h.y,  h.z)
	var c6 := center + Vector3( h.x,  h.y,  h.z)
	var c7 := center + Vector3(-h.x,  h.y,  h.z)
	st.set_color(col)
	_st_quad(st, c0, c1, c2, c3)
	_st_quad(st, c5, c4, c7, c6)
	_st_quad(st, c4, c0, c3, c7)
	_st_quad(st, c1, c5, c6, c2)
	_st_quad(st, c3, c2, c6, c7)
	_st_quad(st, c4, c5, c1, c0)


static func _st_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	st.add_vertex(a); st.add_vertex(b); st.add_vertex(c)
	st.add_vertex(a); st.add_vertex(c); st.add_vertex(d)


static func _im_quad_grad(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, c_ab: Color, c_cd: Color) -> void:
	im.surface_set_color(c_ab); im.surface_add_vertex(a)
	im.surface_set_color(c_ab); im.surface_add_vertex(b)
	im.surface_set_color(c_cd); im.surface_add_vertex(c)
	im.surface_set_color(c_ab); im.surface_add_vertex(a)
	im.surface_set_color(c_cd); im.surface_add_vertex(c)
	im.surface_set_color(c_cd); im.surface_add_vertex(d)


static func _im_flat_ring(im: ImmediateMesh, center: Vector3, r_in: float, r_out: float, col: Color, segs: int) -> void:
	var c_edge := Color(col.r, col.g, col.b, 0.0)
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var i0 := center + Vector3(cos(a0) * r_in, 0.0, sin(a0) * r_in)
		var i1 := center + Vector3(cos(a1) * r_in, 0.0, sin(a1) * r_in)
		var o0 := center + Vector3(cos(a0) * r_out, 0.0, sin(a0) * r_out)
		var o1 := center + Vector3(cos(a1) * r_out, 0.0, sin(a1) * r_out)
		_im_quad_grad(im, i0, i1, o1, o0, col, c_edge)


static func _im_plume_column(im: ImmediateMesh, base_pos: Vector3, height: float, r_bot: float, r_top: float, c_bot: Color, c_top: Color, segs: int) -> void:
	if height <= 0.1:
		return
	var top_pos := base_pos + Vector3(0.0, height, 0.0)
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var b0 := base_pos + Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
		var b1 := base_pos + Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
		var t0 := top_pos + Vector3(cos(a0) * r_top, 0.0, sin(a0) * r_top)
		var t1 := top_pos + Vector3(cos(a1) * r_top, 0.0, sin(a1) * r_top)
		_im_quad_grad(im, b0, b1, t1, t0, c_bot, c_top)


static func _im_drifting_smoke_column(im: ImmediateMesh, base_pos: Vector3, height: float, r_bot: float, r_top: float, drift: Vector3, c_bot: Color, c_top: Color, segs: int) -> void:
	if height <= 0.1:
		return
	var top_pos := base_pos + Vector3(drift.x, height, drift.z)
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var b0 := base_pos + Vector3(cos(a0) * r_bot, 0.0, sin(a0) * r_bot)
		var b1 := base_pos + Vector3(cos(a1) * r_bot, 0.0, sin(a1) * r_bot)
		var t0 := top_pos + Vector3(cos(a0) * r_top, 0.0, sin(a0) * r_top)
		var t1 := top_pos + Vector3(cos(a1) * r_top, 0.0, sin(a1) * r_top)
		_im_quad_grad(im, b0, b1, t1, t0, c_bot, c_top)


static func _im_flame_cone(im: ImmediateMesh, origin: Vector3, dir: Vector3, r0: float, r1: float, length: float, c0: Color, c1: Color, segs: int) -> void:
	var d := dir.normalized()
	var up := Vector3.UP if absf(d.dot(Vector3.UP)) < 0.94 else Vector3.RIGHT
	var ax := d.cross(up).normalized()
	var ay := d.cross(ax).normalized()
	var tip := origin + d * length
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var dir0 := ax * cos(a0) + ay * sin(a0)
		var dir1 := ax * cos(a1) + ay * sin(a1)
		_im_quad_grad(im, origin + dir0 * r0, origin + dir1 * r0, tip + dir1 * r1, tip + dir0 * r1, c0, c1)


static func _im_billboard_disc(im: ImmediateMesh, center: Vector3, cam_pos: Vector3, r: float, col: Color, segs: int) -> void:
	var to_cam := (cam_pos - center).normalized()
	if to_cam.length_squared() < 0.001:
		to_cam = Vector3.BACK
	var up := Vector3.UP if absf(to_cam.dot(Vector3.UP)) < 0.94 else Vector3.RIGHT
	var ax := up.cross(to_cam).normalized()
	var ay := to_cam.cross(ax).normalized()
	var c_out := Color(col.r, col.g, col.b, 0.0)
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p0 := center + (ax * cos(a0) + ay * sin(a0)) * r
		var p1 := center + (ax * cos(a1) + ay * sin(a1)) * r
		im.surface_set_color(col); im.surface_add_vertex(center)
		im.surface_set_color(c_out); im.surface_add_vertex(p0)
		im.surface_set_color(c_out); im.surface_add_vertex(p1)
