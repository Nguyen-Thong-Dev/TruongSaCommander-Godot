extends Node
class_name AirspaceC4ISRNetwork

## V7.2.0 Wave 4 - Island-Wide Integrated Air-Sea C4ISR Tactical Network ("Bo Nao Lien Ket Tac Chien Toan Dao")
## Connects all live Truong Sa sensors (C-295 AEW&C 8904, HQ-179 5P-20K Poliment AESA, Island Radar, UAV-01 EO/IR) ->
## Early Warning Bunker (aewc_bunker, Plot P5) -> Island HQ Command Hall (hq_command + 3D Sandtable) ->
## Firepower & Response Assets (S-400 NW/NE, Bastion-P SE, HQ-179 UKSK/Redut, CSB 8002, ATC Tower 09/27) into ONE live data stream.
##
## Metal iOS 30/60 FPS Guardrails:
## - 100% pre-allocated zero-alloc pools in _process(); C4ISR snapshot refreshed at 4 Hz (0.25s).
## - 0 new 3D SubViewports, 0 dynamic outdoor lights, 0 Unicode emoji or non-ASCII arrows.
## - Full signal disconnect & reference cleanup in _exit_tree() -> 0 ObjectDB leaks.

signal track_detected(track: Dictionary)
signal track_updated(track: Dictionary)
signal track_classified(track_id: String, iff: String)
signal hq_intel_received(packet: Dictionary)
signal hq_response_approved(track_id: String, action_type: String, summary: String)
signal c4isr_announced(msg: String)

const STAGE_DETECTED: String = "DETECTED_BY_AEWC"
const STAGE_CLASSIFIED: String = "CLASSIFIED_AT_BUNKER"
const STAGE_TRANSMITTED: String = "TRANSMITTED_TO_HQ"
const STAGE_ASSIGNED: String = "ASSIGNED_TO_ACTION"

const TRACK_BOGEY_AIR: String = "BOGEY-AIR"
const TRACK_CIVIL_UNID: String = "CIVIL-UNID"
const TRACK_BOGEY_SEA: String = "BOGEY-SEA"
const TRACK_RIG_INTRUDER: String = "BOGEY-RIG"

const OIL_RIG_XZ := Vector2(220.0, 2620.0)
const OIL_RIG_SAFETY_RADIUS_M: float = 500.0
const OIL_RIG_RADAR_RANGE_M: float = 1200.0

const IFF_UNKNOWN: String = "UNKNOWN"
const IFF_HOSTILE: String = "HOSTILE"
const IFF_CIVIL_SAFE: String = "CIVIL_SAFE"
const IFF_FRIENDLY: String = "FRIENDLY"

const SNAPSHOT_INTERVAL_SEC: float = 0.25 # 4 Hz C4ISR fusion tick
const AUTO_RELAY_HQ_DELAY_SEC: float = 10.0 # Auto-relay from Bunker P5 if Commander is inside hq_command
const MAX_TRACKS: int = 16
const ISLAND_REF_XZ := Vector2(0.0, -240.0)

## Authentic sensor horizon advantage: C-295 AEW&C 8904 at 260m detects 2x earlier than Island Radar!
## HQ-179 Flagship's 4-face 5P-20K Poliment AESA provides a mobile 3.6 km naval air-sea sensor dome wherever it patrols!
const GROUND_RADAR_RANGE_M: float = 2250.0
const GROUND_RADAR_BOOST_RANGE_M: float = 3100.0
const POLIMENT_AESA_RANGE_M: float = 3600.0
const BARS_N011M_RADAR_RANGE_M: float = 4000.0
const AEWC_RADAR_RANGE_M: float = 4500.0
const SU30_1_BAY_POS := Vector3(43.0, 2.585, -378.0)
const SU30_2_BAY_POS := Vector3(77.0, 2.585, -378.0)
const SU30_1_DEFAULT_HDG: float = 155.0
const SU30_2_DEFAULT_HDG: float = 205.0

const ORGANIC_INITIAL_DELAY_SEC: float = 150.0
const ORGANIC_INTERVAL_MIN_SEC: float = 240.0
const ORGANIC_INTERVAL_MAX_SEC: float = 360.0
const CSB_INTERCEPT_CLEAR_DIST_M: float = 190.0
const KNOTS_TO_KMH: float = 1.852

## Bound world references
var _game_state: Node = null
var _cmd_mgr: Node = null
var _interior_mgr: Node = null
var _ocean_phys: Node = null
var _audio_mgr: Node = null

var _atc_ref: AirfieldATCController = null
var _c295_transport_ref: Node = null
var _c295_aewc_ref: Node = null
var _casa212_ref: Node = null
var _airfield_uav_ref: Node = null
var _ec225_ref: Node = null
var _dk1_heli_ref: Node = null
var _csb8002_ref: Node = null
var _csb8005_ref: Node = null
var _ssn189_ref: Node = null
var _surface_fleet_ref: Node = null
var _missile_sim_ref: MissileDefenseSimulator = null
var _marine_base_ref: Node = null
var _hq179_ref: Node = null
var _ka27pl_ref: Node = null
var _su30_squadron_ref: Node = null

## Pre-allocated zero-alloc pools
var _friendly_units: Array[Dictionary] = []
var _track_pool: Array[Dictionary] = []
var _active_tracks_view: Array[Dictionary] = []
var _active_missiles_pos: Array[Vector3] = []
var _latest_hq_packet: Dictionary = {}
var _defense_status: Dictionary = {}
var _snapshot: Dictionary = {}

## Runtime counters & timers
var _rng := RandomNumberGenerator.new()
var _snapshot_accum: float = 0.0
var _organic_timer: float = ORGANIC_INITIAL_DELAY_SEC
var _type_bag: Array[String] = []
var _last_organic_type: String = ""
var _drill_cycle_idx: int = 0
var _track_seq: int = 0
var _packet_seq: int = 1000
var _hq_packets_sent: int = 0
var _uav_tags_count: int = 0
var _hq_banner_timer: float = 0.0
var _update_seq: int = 0
var _last_sam_handoff_time: String = "--:--"
var _sam_handoff_count: int = 0
var _cached_clock_min: int = -1
var _cached_clock_str: String = "06:45"

## Pooled lightweight 3D steel-hull intruder vessels (2 pooled meshes sharing 1 ArrayMesh & mat; 0 idle DC, 0 lights, cast_shadow OFF!)
const SEA_BOGEY_POOL_SIZE: int = 2
var _sea_bogey_mi: MeshInstance3D = null
var _sea_bogey_meshes: Array[MeshInstance3D] = []
var _sea_bogey_mat: StandardMaterial3D = null

## Pooled lightweight 3D airborne bogey / civil-unid silhouettes (2 slots, 1 DC each, cast_shadow OFF, 0 dynamic lights!)
const AIR_BOGEY_POOL_SIZE: int = 2
var _air_bogey_meshes: Array[MeshInstance3D] = []
var _air_bogey_mat: StandardMaterial3D = null
var _air_bogey_emissive_tex: ImageTexture = null


func _ready() -> void:
	add_to_group("airspace_c4isr_network")
	_rng.seed = 20260631
	_game_state = get_node_or_null("/root/GameState")
	_cmd_mgr = get_node_or_null("/root/IslandCommandManager")
	_interior_mgr = get_node_or_null("/root/InteriorManager")
	_ocean_phys = get_node_or_null("/root/OceanPhysics")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_init_preallocated_pools()
	_build_pooled_sea_bogey_visual()
	_build_pooled_air_bogey_visual()
	_organic_timer = ORGANIC_INITIAL_DELAY_SEC * (GameState.get_pacing_interval_scale() if GameState != null else 1.0)
	_refresh_c4isr_snapshot(0.0)


func _exit_tree() -> void:
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if _missile_sim_ref.missile_impacted.is_connected(_on_missile_impacted):
			_missile_sim_ref.missile_impacted.disconnect(_on_missile_impacted)
	for mi: MeshInstance3D in _sea_bogey_meshes:
		if mi != null and is_instance_valid(mi):
			mi.mesh = null
	_sea_bogey_meshes.clear()
	_sea_bogey_mi = null
	_sea_bogey_mat = null
	for ami: MeshInstance3D in _air_bogey_meshes:
		if ami != null and is_instance_valid(ami):
			ami.mesh = null
	_air_bogey_meshes.clear()
	_air_bogey_mat = null
	_air_bogey_emissive_tex = null
	_game_state = null
	_cmd_mgr = null
	_interior_mgr = null
	_ocean_phys = null
	_audio_mgr = null
	_atc_ref = null
	_c295_transport_ref = null
	_c295_aewc_ref = null
	_casa212_ref = null
	_airfield_uav_ref = null
	_ec225_ref = null
	_dk1_heli_ref = null
	_csb8002_ref = null
	_csb8005_ref = null
	_ssn189_ref = null
	_surface_fleet_ref = null
	_missile_sim_ref = null
	_marine_base_ref = null
	_hq179_ref = null
	_ka27pl_ref = null
	_su30_squadron_ref = null
	_friendly_units.clear()
	_track_pool.clear()
	_active_tracks_view.clear()
	_active_missiles_pos.clear()
	_type_bag.clear()
	_last_organic_type = ""
	_latest_hq_packet.clear()
	_defense_status.clear()
	_snapshot.clear()


# ==============================================================================
# WORLD BINDING & PRE-ALLOCATED POOL SETUP
# ==============================================================================

func bind_world_systems(
	atc: AirfieldATCController,
	c295_transport: Node,
	c295_aewc: Node,
	casa212: Node,
	airfield_uav: Node,
	ec225: Node,
	dk1_heli: Node,
	csb8002: Node,
	ssn189: Node,
	surface_fleet: Node,
	missile_sim: MissileDefenseSimulator,
	marine_base: Node
) -> void:
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if _missile_sim_ref.missile_impacted.is_connected(_on_missile_impacted):
			_missile_sim_ref.missile_impacted.disconnect(_on_missile_impacted)

	_atc_ref = atc
	_c295_transport_ref = c295_transport
	_c295_aewc_ref = c295_aewc
	_casa212_ref = casa212
	_airfield_uav_ref = airfield_uav
	_ec225_ref = ec225
	_dk1_heli_ref = dk1_heli
	_csb8002_ref = csb8002
	_ssn189_ref = ssn189
	_surface_fleet_ref = surface_fleet
	_missile_sim_ref = missile_sim
	_marine_base_ref = marine_base

	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if not _missile_sim_ref.missile_impacted.is_connected(_on_missile_impacted):
			_missile_sim_ref.missile_impacted.connect(_on_missile_impacted)

	_refresh_c4isr_snapshot(0.0)


func bind_hq179_assets(hq179: Node, ka27pl: Node = null) -> void:
	_hq179_ref = hq179
	_ka27pl_ref = ka27pl
	_refresh_c4isr_snapshot(0.0)


func bind_su30_squadron(sq: Node) -> void:
	_su30_squadron_ref = sq
	_refresh_c4isr_snapshot(0.0)


func reset_network() -> void:
	for i: int in range(_track_pool.size()):
		_clear_track_slot(_track_pool[i])
	_active_tracks_view.clear()
	_active_missiles_pos.clear()
	_track_seq = 0
	_packet_seq = 1000
	_hq_packets_sent = 0
	_uav_tags_count = 0
	_sam_handoff_count = 0
	_last_sam_handoff_time = "--:--"
	_hq_banner_timer = 0.0
	_type_bag.clear()
	_last_organic_type = ""
	_organic_timer = ORGANIC_INITIAL_DELAY_SEC * (GameState.get_pacing_interval_scale() if GameState != null else 1.0)
	_drill_cycle_idx = 0
	_reset_latest_hq_packet()
	for mi: MeshInstance3D in _sea_bogey_meshes:
		if mi != null and is_instance_valid(mi):
			mi.visible = false
	for ami: MeshInstance3D in _air_bogey_meshes:
		if ami != null and is_instance_valid(ami):
			ami.visible = false
	_refresh_c4isr_snapshot(0.0)


func mark_track_cinematic(track_id: String) -> void:
	if track_id.is_empty():
		return
	var tr := _find_track_by_id(track_id)
	if not tr.is_empty():
		tr["is_cinematic"] = true


func clear_cinematic_tracks() -> void:
	var cleared_any := false
	var reset_hq_pkt := false
	var latest_tid := str(_latest_hq_packet.get("track_id", ""))
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and bool(tr.get("is_cinematic", false)):
			var tid := str(tr["id"])
			if bool(_latest_hq_packet["has_packet"]) and latest_tid == tid:
				reset_hq_pkt = true
			_retire_track_cleanly(tr, false)
			cleared_any = true
	if reset_hq_pkt:
		_reset_latest_hq_packet()
		_hq_banner_timer = 0.0
	if cleared_any or reset_hq_pkt:
		_refresh_c4isr_snapshot(0.0)


func _init_preallocated_pools() -> void:
	_friendly_units.clear()
	var unit_specs: Array[Array] = [
		["c295m", "C-295M 8901", "C-295M", "AIR", Vector3(90.0, 2.585, -296.0)],
		["c295_aewc", "C-295 AEW&C 8904", "AEW&C", "AIR", Vector3(142.0, 2.585, -296.0)],
		["casa212", "CASA-212", "CASA-212", "AIR", Vector3(16.0, 2.57, -294.0)],
		["uav01", "UAV-01", "UAV-01", "AIR", Vector3(-116.0, 2.52, -274.5)],
		["ec225", "EC-225", "EC-225", "AIR", Vector3(128.0, 2.66, -266.0)],
		["vn8618", "VN-8618", "VN-8618", "AIR", Vector3(156.0, 2.66, -266.0)],
		["csb8002", "CSB 8002", "CSB 8002", "SEA", Vector3(236.5, 0.0, 58.0)],
		["kilo636", "Kilo 636 HQ-182", "HQ-182", "SUB", Vector3(133.5, 0.0, 58.0)],
		["hq571", "HQ-571", "HQ-571", "SEA", Vector3(-66.0, 0.0, 560.0)],
		["csb8005", "CSB 8005 · OPV 1800", "CSB 8005", "SEA", Vector3(199.5, 0.0, 58.0)],
		["hq375", "Molniya 375", "HQ-375", "SEA", Vector3(303.0, 0.0, 58.0)],
		["hq179", "HQ-179 Đinh Tiên Hoàng", "HQ-179", "SEA", Vector3(433.0, 0.0, 65.0)],
		["ka27pl", "Ka-27PL Săn Ngầm", "Ka-27PL", "AIR", Vector3(433.0, 5.44, 24.5)],
		["su30_1", "Su-30MK2 8581", "SU30-81", "AIR", SU30_1_BAY_POS],
		["su30_2", "Su-30MK2 8582", "SU30-82", "AIR", SU30_2_BAY_POS],
	]
	for spec: Array in unit_specs:
		var u_id := str(spec[0])
		var u_name := str(spec[1])
		var u_dom := str(spec[3])
		var def_hdg := 0.0
		if u_id == "hq179" or u_id == "kilo636":
			def_hdg = 180.0
		elif u_id == "su30_1":
			def_hdg = SU30_1_DEFAULT_HDG
		elif u_id == "su30_2":
			def_hdg = SU30_2_DEFAULT_HDG
		var def_status := "Sẵn sàng"
		if u_id == "ka27pl":
			def_status = "hangar_stowed"
		elif u_id == "su30_1":
			def_status = "Trực QRA Sân Đỗ F1"
		elif u_id == "su30_2":
			def_status = "Trực QRA Sân Đỗ F2"
		_friendly_units.append({
			"id": u_id,
			"callsign": u_name,
			"name": u_name,
			"short_name": str(spec[2]),
			"domain": u_dom,
			"kind": u_dom,
			"pos": spec[4] as Vector3,
			"heading_deg": def_hdg,
			"alt_m": 0.0,
			"knots": 0.0,
			"speed_kmh": 0.0,
			"active": false,
			"status": def_status,
			"sortie_state": "hangar_stowed" if u_id == "ka27pl" else "",
			"iff": IFF_FRIENDLY,
		})

	_track_pool.clear()
	for i: int in range(MAX_TRACKS):
		var slot := {
			"slot_idx": i,
			"active": false,
			"detected": false,
			"id": "",
			"callsign": "",
			"type": TRACK_BOGEY_AIR,
			"domain": "AIR",
			"iff": IFF_UNKNOWN,
			"stage": STAGE_DETECTED,
			"detected_by": "RADAR ĐẢO",
			"classified_by": "",
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"heading_deg": 180.0,
			"speed_mps": 0.0,
			"speed_kmh": 0.0,
			"alt_m": 0.0,
			"range_m": 0.0,
			"bearing_deg": 0.0,
			"age_s": 0.0,
			"ttl_s": 180.0,
			"auto_relay_t": 0.0,
			"retarget_t": 0.0,
			"packet_id": "",
			"assigned_action": "",
			"uav_tagged": false,
			"threat_level": 1,
			"retreating": false,
			"is_exercise": false,
			"is_cinematic": false,
			"hp_ratio": 1.0,
		}
		_track_pool.append(slot)

	_reset_latest_hq_packet()

	_defense_status = {
		"elev_s400_nw": 0.0,
		"elev_s400_ne": 0.0,
		"elev_bastion": 0.0,
		"elev_req_s400_nw": false,
		"elev_req_s400_ne": false,
		"elev_req_bastion": false,
		"ammo_s400_nw": 8,
		"ammo_s400_ne": 8,
		"ammo_bastion": 4,
		"drone_active": false,
		"drone_flying": false,
		"drone_route": "",
		"drone_pos": Vector3.ZERO,
		"drone_vel": Vector3.ZERO,
		"barge_active": false,
		"barge_floating": false,
		"barge_pos": Vector3.ZERO,
		"s400_locked": false,
		"bastion_locked": false,
		"c4isr_s400_assigned": false,
		"c4isr_bastion_assigned": false,
		"c4isr_hq179_sam_assigned": false,
		"c4isr_hq179_ssm_assigned": false,
		"active_missile_count": 0,
		"active_missiles_pos": _active_missiles_pos,
		"sam_handoff_count": 0,
		"last_sam_handoff_time": "--:--",
	}

	_snapshot = {
		"timestamp_str": "06:45",
		"update_seq": 0,
		"alert_level": 0,
		"aewc_on_station": false,
		"aewc_airborne": false,
		"aewc_pos": Vector3(142.0, 2.585, -296.0),
		"aewc_alt_m": 0.0,
		"aewc_link_status": "STANDBY",
		"sensor_range_m": GROUND_RADAR_RANGE_M,
		"ground_radar_range_m": GROUND_RADAR_RANGE_M,
		"poliment_aesa_active": false,
		"poliment_aesa_pos": Vector3(433.0, 0.0, 65.0),
		"poliment_aesa_range_m": 0.0,
		"hq179_available": false,
		"bars_radar_active": false,
		"su30_airborne_count": 0,
		"su30_1_airborne": false,
		"su30_1_pos": SU30_1_BAY_POS,
		"su30_1_radar_range_m": 0.0,
		"su30_2_airborne": false,
		"su30_2_pos": SU30_2_BAY_POS,
		"su30_2_radar_range_m": 0.0,
		"aewc_range_advantage": 1.0,
		"atc_mode": AirfieldATCController.MODE_CIVIL_MILITARY,
		"user_airspace_mode": AirfieldATCController.MODE_CIVIL_MILITARY,
		"atc_mode_short": "DÂN SỰ - QS",
		"runway_status": "TRỐNG · THÔNG THOÁNG",
		"friendly_units": _friendly_units,
		"friendly_air_count": 9,
		"friendly_sea_count": 7,
		"active_tracks": _active_tracks_view,
		"active_track_count": 0,
		"hostile_count": 0,
		"unknown_count": 0,
		"civil_safe_count": 0,
		"latest_hq_packet": _latest_hq_packet,
		"hq_packets_sent": 0,
		"hq_banner_active": false,
		"uav_tags_count": 0,
		"defense_status": _defense_status,
	}


func _clear_track_slot(tr: Dictionary) -> void:
	tr["active"] = false
	tr["detected"] = false
	tr["id"] = ""
	tr["callsign"] = ""
	tr["type"] = TRACK_BOGEY_AIR
	tr["domain"] = "AIR"
	tr["iff"] = IFF_UNKNOWN
	tr["stage"] = STAGE_DETECTED
	tr["detected_by"] = "RADAR ĐẢO"
	tr["classified_by"] = ""
	tr["pos"] = Vector3.ZERO
	tr["vel"] = Vector3.ZERO
	tr["heading_deg"] = 180.0
	tr["speed_mps"] = 0.0
	tr["speed_kmh"] = 0.0
	tr["alt_m"] = 0.0
	tr["range_m"] = 0.0
	tr["bearing_deg"] = 0.0
	tr["age_s"] = 0.0
	tr["ttl_s"] = 180.0
	tr["auto_relay_t"] = 0.0
	tr["retarget_t"] = 0.0
	tr["packet_id"] = ""
	tr["assigned_action"] = ""
	tr["uav_tagged"] = false
	tr["threat_level"] = 1
	tr["retreating"] = false
	tr["is_exercise"] = false
	tr["is_cinematic"] = false
	tr["hp_ratio"] = 1.0


func _reset_latest_hq_packet() -> void:
	_latest_hq_packet["has_packet"] = false
	_latest_hq_packet["packet_id"] = ""
	_latest_hq_packet["time_str"] = "--:--"
	_latest_hq_packet["track_id"] = ""
	_latest_hq_packet["callsign"] = ""
	_latest_hq_packet["type"] = ""
	_latest_hq_packet["domain"] = ""
	_latest_hq_packet["iff"] = IFF_UNKNOWN
	_latest_hq_packet["stage"] = ""
	_latest_hq_packet["detected_by"] = ""
	_latest_hq_packet["pos"] = Vector3.ZERO
	_latest_hq_packet["alt_m"] = 0.0
	_latest_hq_packet["speed_kmh"] = 0.0
	_latest_hq_packet["heading_deg"] = 0.0
	_latest_hq_packet["range_m"] = 0.0
	_latest_hq_packet["bearing_deg"] = 0.0
	_latest_hq_packet["summary_vi"] = "Chưa có gói tin cảnh báo sớm nào được truyền về HQ."
	_latest_hq_packet["assigned_action"] = ""
	_latest_hq_packet["auto_relayed"] = false
	_latest_hq_packet["uav_tagged"] = false
	_latest_hq_packet["resolved"] = false


# ==============================================================================
# MAIN ZERO-ALLOC SIMULATION LOOP (TRACK MOTION @ 60Hz, FUSION SNAPSHOT @ 4Hz)
# ==============================================================================

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _hq_banner_timer > 0.0:
		_hq_banner_timer = maxf(0.0, _hq_banner_timer - dt)

	var in_title := (_game_state != null and bool(_game_state.get("title_screen_open")))
	var in_cinematic := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	if not in_title or in_cinematic:
		_tick_dynamic_tracks(dt)
	if not in_title and not in_cinematic:
		_tick_organic_spawner(dt)

	_snapshot_accum += dt
	if _snapshot_accum >= SNAPSHOT_INTERVAL_SEC:
		var step_dt := _snapshot_accum
		_snapshot_accum = 0.0
		_refresh_c4isr_snapshot(step_dt)


func _tick_dynamic_tracks(dt: float) -> void:
	var aewc_airborne := _is_aewc_radar_active()
	var ground_rng := _get_ground_radar_range_m()
	var aewc_rng := _get_aewc_radar_range_m()
	var poliment_active := _is_poliment_aesa_active()
	var hq179_valid := (_hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref is Node3D)
	var hq179_xz := _get_hq179_xz() if (poliment_active or hq179_valid) else Vector2.ZERO
	var poliment_r2 := POLIMENT_AESA_RANGE_M * POLIMENT_AESA_RANGE_M
	var su1_radar_r := _get_su30_radar_range_m(0)
	var su1_xz := _get_su30_xz(0) if su1_radar_r > 1.0 else Vector2.ZERO
	var su1_r2 := su1_radar_r * su1_radar_r
	var su2_radar_r := _get_su30_radar_range_m(1)
	var su2_xz := _get_su30_xz(1) if su2_radar_r > 1.0 else Vector2.ZERO
	var su2_r2 := su2_radar_r * su2_radar_r
	var rig_radar_r2 := OIL_RIG_RADAR_RANGE_M * OIL_RIG_RADAR_RANGE_M
	var csb_valid := (_csb8002_ref != null and is_instance_valid(_csb8002_ref) and _csb8002_ref is Node3D)
	var csb_pos := _get_csb8002_xz()
	var drone_c4_live := bool(_defense_status.get("drone_flying", false)) and str(_defense_status.get("drone_route", "")) == "c4isr"
	var barge_live := bool(_defense_status.get("barge_floating", false))
	var sea0_active := false
	var sea0_score: int = -1
	var sea0_pos := Vector3.ZERO
	var sea0_hdg := 0.0
	var sea1_active := false
	var sea1_score: int = -1
	var sea1_pos := Vector3.ZERO
	var sea1_hdg := 0.0
	var air0_active := false
	var air0_score: int = -1
	var air0_pos := Vector3.ZERO
	var air0_hdg := 0.0
	var air1_active := false
	var air1_score: int = -1
	var air1_pos := Vector3.ZERO
	var air1_hdg := 0.0
	var needs_snapshot_refresh := false

	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]):
			continue
		if bool(tr["is_exercise"]):
			continue

		var age_s := float(tr["age_s"]) + dt
		tr["age_s"] = age_s
		if age_s >= float(tr["ttl_s"]):
			_retire_track_cleanly(tr, false)
			continue

		var pos: Vector3 = tr["pos"] as Vector3
		var vel: Vector3 = tr["vel"] as Vector3
		var domain: String = str(tr["domain"])
		var t_type: String = str(tr["type"])
		var retreating: bool = bool(tr["retreating"])
		var assigned_act: String = str(tr["assigned_action"])

		# Keep tracks handed off to S-400 / Bastion-P 100% locked to the live 3D visual target!
		if assigned_act == "handoff_s400" and drone_c4_live:
			pos = _defense_status["drone_pos"] as Vector3
			vel = _defense_status["drone_vel"] as Vector3
			tr["pos"] = pos
			tr["vel"] = vel
		elif assigned_act == "handoff_bastion" and barge_live:
			pos = _defense_status["barge_pos"] as Vector3
			pos.y = 0.0
			vel = Vector3.ZERO
			tr["pos"] = pos
			tr["vel"] = vel
		else:
			# Keep BOGEY-AIR in northern ADIZ arc & curve gracefully so it doesn't cross straight over island
			if t_type == TRACK_BOGEY_AIR and not retreating:
				if pos.z > -760.0 and vel.z > 0.0:
					vel.z = -absf(vel.z) * 0.55
					var spd := maxf(float(tr["speed_mps"]), 68.0)
					vel = Vector3(vel.x, 0.0, vel.z).normalized() * spd
					tr["vel"] = vel
			elif domain == "SEA" and not retreating:
				if t_type == TRACK_RIG_INTRUDER:
					# Approach Oil Rig 500m safety zone while never clipping into the steel jacket (< 220m)!
					var dx_r := pos.x - OIL_RIG_XZ.x
					var dz_r := pos.z - OIL_RIG_XZ.y
					var dist_r := sqrt(dx_r * dx_r + dz_r * dz_r)
					if dist_r < 220.0 and dist_r > 1.0:
						var tang_r := Vector2(-dz_r / dist_r, dx_r / dist_r)
						var spd_r := clampf(float(tr["speed_mps"]), 5.0, 6.6)
						vel = Vector3(tang_r.x * spd_r, 0.0, tang_r.y * spd_r)
						tr["vel"] = vel
				else:
					# Prevent sea bogey from ever entering shallow island reef (< 540m from island center)
					var dx_i := pos.x - ISLAND_REF_XZ.x
					var dz_i := pos.z - ISLAND_REF_XZ.y
					var dist_i := sqrt(dx_i * dx_i + dz_i * dz_i)
					if dist_i < 540.0 and dist_i > 1.0:
						var tang := Vector2(-dz_i / dist_i, dx_i / dist_i)
						var spd_s := clampf(float(tr["speed_mps"]), 5.2, 7.0)
						vel = Vector3(tang.x * spd_s, 0.0, tang.y * spd_s)
						tr["vel"] = vel

			pos += vel * dt
			if domain == "SEA":
				pos.y = 0.0
			tr["pos"] = pos

		var spd_now := vel.length()
		tr["speed_mps"] = spd_now
		tr["speed_kmh"] = spd_now * GameState.MPS_TO_KMH
		if spd_now > 0.1:
			tr["heading_deg"] = fposmod(rad_to_deg(atan2(vel.x, -vel.z)), 360.0)
		tr["alt_m"] = maxf(pos.y, 0.0)

		var rel_x := pos.x - ISLAND_REF_XZ.x
		var rel_z := pos.z - ISLAND_REF_XZ.y
		var rng_m := sqrt(rel_x * rel_x + rel_z * rel_z)
		tr["range_m"] = rng_m
		tr["bearing_deg"] = fposmod(rad_to_deg(atan2(rel_x, -rel_z)), 360.0)

		# Retire naturally if flown/sailed far out of Truong Sa C4ISR sector
		if rng_m > 4900.0:
			_retire_track_cleanly(tr, false)
			continue

		# Prioritize highest-threat active (non-retreating) sea bogeys across 2 pooled meshes so a retreating bogey never steals a mesh!
		if domain == "SEA" and not (assigned_act == "handoff_bastion" and barge_live):
			var prio_score: int = (1000 if not retreating else 0) + int(tr["threat_level"]) * 100
			if t_type == TRACK_RIG_INTRUDER and not retreating:
				prio_score += 50
			prio_score -= mini(int(rng_m * 0.01), 49)
			var hdg_now := float(tr["heading_deg"])
			if not sea0_active or prio_score > sea0_score:
				if sea0_active:
					sea1_active = true
					sea1_score = sea0_score
					sea1_pos = sea0_pos
					sea1_hdg = sea0_hdg
				sea0_active = true
				sea0_score = prio_score
				sea0_pos = pos
				sea0_hdg = hdg_now
			elif not sea1_active or prio_score > sea1_score:
				sea1_active = true
				sea1_score = prio_score
				sea1_pos = pos
				sea1_hdg = hdg_now

		# Prioritize highest-threat active airborne bogeys / civil-unid across 2 pooled 3D aircraft meshes (1 DC each, 0 DC idle!)
		if domain == "AIR" and not (assigned_act == "handoff_s400" and drone_c4_live):
			var air_prio: int = (1000 if not retreating else 0) + int(tr["threat_level"]) * 100
			if t_type == TRACK_BOGEY_AIR and not retreating:
				air_prio += 60
			air_prio -= mini(int(rng_m * 0.01), 49)
			var air_hdg_now := float(tr["heading_deg"])
			if not air0_active or air_prio > air0_score:
				if air0_active:
					air1_active = true
					air1_score = air0_score
					air1_pos = air0_pos
					air1_hdg = air0_hdg
				air0_active = true
				air0_score = air_prio
				air0_pos = pos
				air0_hdg = air_hdg_now
			elif not air1_active or air_prio > air1_score:
				air1_active = true
				air1_score = air_prio
				air1_pos = pos
				air1_hdg = air_hdg_now

		# Check CSB 8002 / HQ-179 physical close intercept & live intercept course update on moving sea bogeys
		if domain == "SEA" and not retreating:
			if t_type == TRACK_RIG_INTRUDER:
				var d_csb_r := Vector2(pos.x - csb_pos.x, pos.z - csb_pos.y).length() if csb_valid else INF
				var d_hq_r := Vector2(pos.x - hq179_xz.x, pos.z - hq179_xz.y).length() if hq179_valid else INF
				if d_csb_r <= CSB_INTERCEPT_CLEAR_DIST_M or d_hq_r <= CSB_INTERCEPT_CLEAR_DIST_M:
					var by_hq179 := (d_hq_r <= CSB_INTERCEPT_CLEAR_DIST_M and d_hq_r <= d_csb_r)
					var defender_lbl := "HQ-179 Đinh Tiên Hoàng" if by_hq179 else "CSB 8002"
					tr["retreating"] = true
					tr["iff"] = IFF_CIVIL_SAFE
					tr["threat_level"] = 0
					var away_r := Vector2(pos.x - OIL_RIG_XZ.x, pos.z - OIL_RIG_XZ.y).normalized()
					if away_r.length_squared() < 0.01:
						away_r = Vector2(-1.0, 0.0)
					tr["vel"] = Vector3(away_r.x * 14.5, 0.0, away_r.y * 14.5)
					tr["ttl_s"] = age_s + 24.0
					var cs_r := str(tr["callsign"])
					if bool(_latest_hq_packet["has_packet"]) and str(_latest_hq_packet["track_id"]) == str(tr["id"]):
						_latest_hq_packet["iff"] = IFF_FRIENDLY
						_latest_hq_packet["resolved"] = true
						_latest_hq_packet["summary_vi"] = "%s | %s ĐÃ XUA ĐUỔI THÀNH CÔNG %s KHỎI GIÀN ĐẠI HÙNG-TS!" % [str(_latest_hq_packet["packet_id"]), defender_lbl, cs_r]
					if _game_state != null and _game_state.has_method("add_prestige"):
						_game_state.call("add_prestige", 4.0)
					needs_snapshot_refresh = true
					c4isr_announced.emit("[C4ISR · GIÀN ĐẠI HÙNG-TS] %s đã áp sát & xua đuổi thành công tàu xâm nhập %s khỏi vùng an toàn 500m Giàn Khoan (+4 Uy tín)!" % [defender_lbl, cs_r])
				elif assigned_act == "intercept_csb8002":
					var rt_csb_r := float(tr["retarget_t"]) + dt
					if rt_csb_r >= 4.5:
						rt_csb_r = 0.0
						_refresh_csb8002_intercept_course(pos, str(tr["callsign"]))
					tr["retarget_t"] = rt_csb_r
				elif assigned_act == "escort_hq179_rig":
					var rt_hq := float(tr["retarget_t"]) + dt
					if rt_hq >= 8.0 and d_hq_r > 260.0:
						rt_hq = 0.0
						if hq179_valid:
							if _hq179_ref.has_method("command_goto_world_xz"):
								_hq179_ref.call("command_goto_world_xz", Vector2(pos.x, pos.z), 0.90)
							elif _hq179_ref.has_method("start_gps_autopilot"):
								_hq179_ref.call("start_gps_autopilot", Vector2(pos.x, pos.z), "Bảo Vệ Giàn Đại Hùng-TS")
					tr["retarget_t"] = rt_hq
			elif assigned_act == "intercept_csb8002":
				var d_csb := Vector2(pos.x - csb_pos.x, pos.z - csb_pos.y).length()
				if d_csb <= CSB_INTERCEPT_CLEAR_DIST_M:
					tr["retreating"] = true
					tr["iff"] = IFF_CIVIL_SAFE
					tr["threat_level"] = 0
					var away := Vector2(rel_x, rel_z).normalized()
					if away.length_squared() < 0.01:
						away = Vector2(1.0, 0.0)
					tr["vel"] = Vector3(away.x * 14.0, 0.0, away.y * 14.0)
					tr["ttl_s"] = age_s + 22.0
					var cs_name := str(tr["callsign"])
					if bool(_latest_hq_packet["has_packet"]) and str(_latest_hq_packet["track_id"]) == str(tr["id"]):
						_latest_hq_packet["iff"] = IFF_FRIENDLY
						_latest_hq_packet["resolved"] = true
						_latest_hq_packet["summary_vi"] = "%s | CSB 8002 ĐÃ XUA ĐUỔI THÀNH CÔNG %s!" % [str(_latest_hq_packet["packet_id"]), cs_name]
					needs_snapshot_refresh = true
					c4isr_announced.emit("[C4ISR · CSB 8002] CSB 8002 đã tiếp cận áp sát & xua đuổi thành công %s rời khỏi vùng biển Trường Sa!" % cs_name)
				else:
					var rt_csb := float(tr["retarget_t"]) + dt
					if rt_csb >= 4.5:
						rt_csb = 0.0
						_refresh_csb8002_intercept_course(pos, str(tr["callsign"]))
					tr["retarget_t"] = rt_csb

		# Sensor detection check: C-295 AEW&C 8904 (4500m), Su-30MK2 Bars N011M (4000m mobile!), HQ-179 Poliment AESA (3600m), Rig Radar (1200m), & Ground Radar (2250m)!
		if not bool(tr["detected"]):
			var hit_aewc := aewc_airborne and rng_m <= aewc_rng
			var hit_ground := rng_m <= ground_rng
			var hit_poliment := false
			if poliment_active:
				var dx_h := pos.x - hq179_xz.x
				var dz_h := pos.z - hq179_xz.y
				hit_poliment = (dx_h * dx_h + dz_h * dz_h) <= poliment_r2
			var hit_su1 := false
			if su1_radar_r > 1.0:
				var dx_s1 := pos.x - su1_xz.x
				var dz_s1 := pos.z - su1_xz.y
				hit_su1 = (dx_s1 * dx_s1 + dz_s1 * dz_s1) <= su1_r2
			var hit_su2 := false
			if su2_radar_r > 1.0:
				var dx_s2 := pos.x - su2_xz.x
				var dz_s2 := pos.z - su2_xz.y
				hit_su2 = (dx_s2 * dx_s2 + dz_s2 * dz_s2) <= su2_r2
			var hit_rig_radar := false
			if t_type == TRACK_RIG_INTRUDER:
				var dx_rr := pos.x - OIL_RIG_XZ.x
				var dz_rr := pos.z - OIL_RIG_XZ.y
				hit_rig_radar = (dx_rr * dx_rr + dz_rr * dz_rr) <= rig_radar_r2
			if hit_aewc or hit_poliment or hit_su1 or hit_su2 or hit_ground or hit_rig_radar:
				tr["detected"] = true
				tr["stage"] = STAGE_DETECTED
				if hit_rig_radar and not hit_ground:
					tr["detected_by"] = "RADAR GIÀN ĐẠI HÙNG-TS"
				elif hit_su1 and rng_m > ground_rng and not (hit_aewc and rng_m > su1_radar_r):
					tr["detected_by"] = "SU-30MK2 8581 (BARS N011M)"
				elif hit_su2 and rng_m > ground_rng and not (hit_aewc and rng_m > su2_radar_r):
					tr["detected_by"] = "SU-30MK2 8582 (BARS N011M)"
				elif hit_poliment and rng_m > ground_rng and not (hit_aewc and rng_m > POLIMENT_AESA_RANGE_M):
					tr["detected_by"] = "HQ-179 5P-20K POLIMENT AESA"
				elif hit_aewc:
					tr["detected_by"] = "C-295 AEW&C 8904 (260m)"
				elif hit_ground:
					tr["detected_by"] = "RADAR ĐẢO TRƯỜNG SA"
				elif hit_su1:
					tr["detected_by"] = "SU-30MK2 8581 (BARS N011M)"
				elif hit_su2:
					tr["detected_by"] = "SU-30MK2 8582 (BARS N011M)"
				else:
					tr["detected_by"] = "HQ-179 5P-20K POLIMENT AESA"
				_on_track_newly_detected(tr)

	_update_pooled_sea_bogey_visuals(sea0_active, sea0_pos, sea0_hdg, sea1_active, sea1_pos, sea1_hdg)
	_update_pooled_air_bogey_visuals(air0_active, air0_pos, air0_hdg, air1_active, air1_pos, air1_hdg)
	if needs_snapshot_refresh:
		_refresh_c4isr_snapshot(0.0)


func _tick_organic_spawner(dt: float) -> void:
	_organic_timer -= dt
	if _organic_timer > 0.0:
		return
	var pacing_scale := GameState.get_pacing_interval_scale() if GameState != null else 1.0
	if _count_active_tracks() >= 3:
		_organic_timer = _rng.randf_range(ORGANIC_INTERVAL_MIN_SEC, ORGANIC_INTERVAL_MAX_SEC) * pacing_scale
		return
	if GameState != null and not GameState.can_trigger_major_event():
		_organic_timer = 30.0
		return

	var scen_type := _draw_next_organic_type()
	var spawned := _spawn_scenario_track(scen_type, false)
	_organic_timer = _rng.randf_range(ORGANIC_INTERVAL_MIN_SEC, ORGANIC_INTERVAL_MAX_SEC) * pacing_scale
	if not spawned.is_empty() and GameState != null:
		GameState.mark_major_event_triggered()


func _refill_type_bag() -> void:
	_type_bag.clear()
	_type_bag.append(TRACK_BOGEY_AIR)
	_type_bag.append(TRACK_CIVIL_UNID)
	_type_bag.append(TRACK_BOGEY_SEA)
	_type_bag.append(TRACK_RIG_INTRUDER)
	for i: int in range(_type_bag.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = _type_bag[i]
		_type_bag[i] = _type_bag[j]
		_type_bag[j] = tmp
	# Guarantee anti-repeat across bag refills (pop_back draws the last element first)
	var last_idx: int = _type_bag.size() - 1
	if not _last_organic_type.is_empty() and _type_bag[last_idx] == _last_organic_type:
		var swap_idx: int = _rng.randi_range(0, last_idx - 1)
		var t: String = _type_bag[last_idx]
		_type_bag[last_idx] = _type_bag[swap_idx]
		_type_bag[swap_idx] = t


func _draw_next_organic_type() -> String:
	if _type_bag.is_empty():
		_refill_type_bag()
	var chosen: String = _type_bag.pop_back()
	_last_organic_type = chosen
	return chosen


func _refresh_c4isr_snapshot(step_dt: float) -> void:
	_update_seq += 1
	_resolve_missing_world_refs()

	var clock_str := _get_clock_str()
	var aewc_on_st := false
	var aewc_airborne := false
	var aewc_pos := Vector3(142.0, 2.585, -296.0)
	var aewc_alt := 0.0
	var aewc_link := "STANDBY"

	if _c295_aewc_ref != null and is_instance_valid(_c295_aewc_ref):
		if _c295_aewc_ref.has_method("get_aewc_telemetry"):
			var tel_v: Variant = _c295_aewc_ref.call("get_aewc_telemetry")
			if tel_v is Dictionary:
				var tel := tel_v as Dictionary
				aewc_on_st = bool(tel.get("on_station", false))
				aewc_alt = float(tel.get("alt_m", 0.0))
				aewc_pos = tel.get("pos", aewc_pos) as Vector3
				aewc_link = str(tel.get("datalink_status", "STANDBY"))
		if _c295_aewc_ref.has_method("is_airborne"):
			aewc_airborne = bool(_c295_aewc_ref.call("is_airborne"))
		else:
			aewc_airborne = aewc_alt > 12.0

	var ground_rng := _get_ground_radar_range_m()
	var aewc_rng := _get_aewc_radar_range_m()
	var poliment_active := _is_poliment_aesa_active()
	var hq179_xz := _get_hq179_xz() if poliment_active else Vector2(433.0, 65.0)
	var su1_radar_r := _get_su30_radar_range_m(0)
	var su2_radar_r := _get_su30_radar_range_m(1)
	var bars_max_r := maxf(su1_radar_r, su2_radar_r)
	var eff_rng := maxf(
		maxf(aewc_rng if _is_aewc_radar_active() else ground_rng, POLIMENT_AESA_RANGE_M if poliment_active else 0.0),
		bars_max_r
	)

	# 1. Refresh all 16 friendly forces in-place (zero-alloc)
	_poll_friendly_units_in_place()

	# 2. Rebuild active detected track view & tick HQ 10s auto-relay when Commander is inside hq_command
	var commander_in_hq := (
		_interior_mgr != null
		and bool(_interior_mgr.get("is_inside_interior"))
		and str(_interior_mgr.get("current_building_id")) == "hq_command"
	)

	_active_tracks_view.clear()
	var auto_relay_candidate_id := ""
	for i: int in range(_track_pool.size()):
		var tr0: Dictionary = _track_pool[i]
		if not bool(tr0["active"]) or not bool(tr0["detected"]):
			continue
		var stg0 := str(tr0["stage"])
		if commander_in_hq and not bool(tr0["retreating"]) and not bool(tr0["is_exercise"]) and (stg0 == STAGE_DETECTED or stg0 == STAGE_CLASSIFIED):
			var rt := float(tr0["auto_relay_t"]) + step_dt
			tr0["auto_relay_t"] = rt
			if rt >= AUTO_RELAY_HQ_DELAY_SEC and auto_relay_candidate_id.is_empty():
				auto_relay_candidate_id = str(tr0["id"])

	# Auto-relay to HQ after 10s if Commander is standing in hq_command (BEFORE counting IFF so snapshot is 100% consistent!)
	if not auto_relay_candidate_id.is_empty():
		_auto_relay_track_to_hq(auto_relay_candidate_id)

	var hostile_cnt := 0
	var unknown_cnt := 0
	var civil_cnt := 0
	var s400_assigned := false
	var bastion_assigned := false
	var hq179_sam_assigned := false
	var hq179_ssm_assigned := false
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]) or not bool(tr["detected"]):
			continue
		_active_tracks_view.append(tr)
		var iff_s := str(tr["iff"])
		if iff_s == IFF_HOSTILE:
			hostile_cnt += 1
		elif iff_s == IFF_CIVIL_SAFE:
			civil_cnt += 1
		else:
			unknown_cnt += 1
		var act_s := str(tr["assigned_action"])
		if act_s == "handoff_s400":
			s400_assigned = true
		elif act_s == "handoff_bastion":
			bastion_assigned = true
		elif act_s == "handoff_hq179_sam":
			hq179_sam_assigned = true
		elif act_s == "handoff_hq179_ssm":
			hq179_ssm_assigned = true

	# 3. Poll Defense Simulator & MarineBase readiness in-place (zero-alloc!)
	_poll_defense_status_in_place()
	_defense_status["c4isr_s400_assigned"] = s400_assigned
	_defense_status["c4isr_bastion_assigned"] = bastion_assigned
	_defense_status["c4isr_hq179_sam_assigned"] = hq179_sam_assigned
	_defense_status["c4isr_hq179_ssm_assigned"] = hq179_ssm_assigned

	# 4. Sync ATC state
	var atc_mode := AirfieldATCController.MODE_CIVIL_MILITARY
	var user_atc_mode := AirfieldATCController.MODE_CIVIL_MILITARY
	var atc_short := "DÂN SỰ - QS"
	var rwy_status := "TRỐNG · THÔNG THOÁNG"
	if _atc_ref != null and is_instance_valid(_atc_ref):
		atc_mode = _atc_ref.airspace_mode
		user_atc_mode = _atc_ref.get_user_airspace_mode()
		atc_short = _atc_ref.get_airspace_mode_short_vi()
		rwy_status = _atc_ref.get_runway_status_vi()

	# 5. Keep latest HQ packet live position/range synced with its live track if still active
	var pkt_track_active := false
	if bool(_latest_hq_packet["has_packet"]):
		var p_tid := str(_latest_hq_packet["track_id"])
		var ptr := _find_track_by_id(p_tid)
		if not ptr.is_empty():
			pkt_track_active = bool(ptr["active"]) and not bool(ptr["retreating"])
			_latest_hq_packet["pos"] = ptr["pos"]
			_latest_hq_packet["alt_m"] = ptr["alt_m"]
			_latest_hq_packet["speed_kmh"] = ptr["speed_kmh"]
			_latest_hq_packet["heading_deg"] = ptr["heading_deg"]
			_latest_hq_packet["range_m"] = ptr["range_m"]
			_latest_hq_packet["bearing_deg"] = ptr["bearing_deg"]
			if not bool(_latest_hq_packet["resolved"]):
				_latest_hq_packet["iff"] = ptr["iff"]
			_latest_hq_packet["stage"] = ptr["stage"]
			_latest_hq_packet["assigned_action"] = ptr["assigned_action"]
			_latest_hq_packet["uav_tagged"] = ptr["uav_tagged"]

	var alert_lvl := 2 if hostile_cnt > 0 else (1 if unknown_cnt > 0 else 0)
	var air_cnt := 0
	var sea_cnt := 0
	for u: Dictionary in _friendly_units:
		if str(u["domain"]) == "AIR":
			air_cnt += 1
		else:
			sea_cnt += 1

	_snapshot["timestamp_str"] = clock_str
	_snapshot["update_seq"] = _update_seq
	_snapshot["alert_level"] = alert_lvl
	_snapshot["aewc_on_station"] = aewc_on_st
	_snapshot["aewc_airborne"] = aewc_airborne
	_snapshot["aewc_pos"] = aewc_pos
	_snapshot["aewc_alt_m"] = aewc_alt
	_snapshot["aewc_link_status"] = aewc_link
	_snapshot["sensor_range_m"] = eff_rng
	_snapshot["ground_radar_range_m"] = ground_rng
	var su1_air := bool(_friendly_units[13]["active"]) if _friendly_units.size() > 13 else false
	var su2_air := bool(_friendly_units[14]["active"]) if _friendly_units.size() > 14 else false
	var su1_pos_v: Vector3 = _friendly_units[13]["pos"] as Vector3 if _friendly_units.size() > 13 else SU30_1_BAY_POS
	var su2_pos_v: Vector3 = _friendly_units[14]["pos"] as Vector3 if _friendly_units.size() > 14 else SU30_2_BAY_POS

	_snapshot["poliment_aesa_active"] = poliment_active
	_snapshot["poliment_aesa_pos"] = Vector3(hq179_xz.x, 0.0, hq179_xz.y)
	_snapshot["poliment_aesa_range_m"] = POLIMENT_AESA_RANGE_M if poliment_active else 0.0
	_snapshot["hq179_available"] = poliment_active
	_snapshot["bars_radar_active"] = (su1_radar_r > 1.0 or su2_radar_r > 1.0)
	_snapshot["su30_airborne_count"] = int(su1_air) + int(su2_air)
	_snapshot["su30_1_airborne"] = su1_air
	_snapshot["su30_1_pos"] = su1_pos_v
	_snapshot["su30_1_radar_range_m"] = su1_radar_r
	_snapshot["su30_2_airborne"] = su2_air
	_snapshot["su30_2_pos"] = su2_pos_v
	_snapshot["su30_2_radar_range_m"] = su2_radar_r
	_snapshot["aewc_range_advantage"] = eff_rng / maxf(GROUND_RADAR_RANGE_M, 1.0)
	_snapshot["atc_mode"] = atc_mode
	_snapshot["user_airspace_mode"] = user_atc_mode
	_snapshot["atc_mode_short"] = atc_short
	_snapshot["runway_status"] = rwy_status
	_snapshot["friendly_air_count"] = air_cnt
	_snapshot["friendly_sea_count"] = sea_cnt
	_snapshot["active_track_count"] = _active_tracks_view.size()
	_snapshot["hostile_count"] = hostile_cnt
	_snapshot["unknown_count"] = unknown_cnt
	_snapshot["civil_safe_count"] = civil_cnt
	_snapshot["hq_packets_sent"] = _hq_packets_sent
	var has_unresolved_hq_pkt := (
		bool(_latest_hq_packet["has_packet"])
		and not bool(_latest_hq_packet["resolved"])
		and pkt_track_active
	)
	_snapshot["hq_banner_active"] = has_unresolved_hq_pkt and (_hq_banner_timer > 0.0 or _active_tracks_view.size() > 0)
	_snapshot["uav_tags_count"] = _uav_tags_count


# ==============================================================================
# PUBLIC SINGLE READ SNAPSHOT & TRACK QUERIES
# ==============================================================================

func get_c4isr_snapshot() -> Dictionary:
	return _snapshot


func get_active_tracks() -> Array[Dictionary]:
	return _active_tracks_view


func get_latest_hq_packet() -> Dictionary:
	return _latest_hq_packet


func get_hq_packets_sent() -> int:
	return _hq_packets_sent


## Zero-alloc live track query helpers for MissileDefenseSimulator ship VLS PN guidance
func is_track_active(track_id: String) -> bool:
	if track_id.is_empty():
		return false
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and not bool(tr["retreating"]) and str(tr["id"]) == track_id:
			return true
	return false


func is_track_resolved(track_id: String) -> bool:
	if track_id.is_empty():
		return true
	var tr := _find_track_by_id(track_id)
	if tr.is_empty():
		return true
	return bool(tr["retreating"]) or str(tr["iff"]) == IFF_CIVIL_SAFE


func get_track_by_id(track_id: String) -> Dictionary:
	return _find_track_by_id(track_id)


func get_track_live_pos(track_id: String, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if track_id.is_empty():
		return fallback
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and str(tr["id"]) == track_id:
			return tr["pos"] as Vector3
	return fallback


func get_track_live_vel(track_id: String) -> Vector3:
	if track_id.is_empty():
		return Vector3.ZERO
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and str(tr["id"]) == track_id:
			return tr["vel"] as Vector3
	return Vector3.ZERO


func has_active_track_near(domain: String, world_pos: Vector3, max_dist_m: float) -> bool:
	return not find_nearest_hostile_track_id(domain, world_pos, max_dist_m).is_empty()


func find_nearest_hostile_track_id(domain: String, world_pos: Vector3, max_dist_m: float) -> String:
	var want_dom := domain.strip_edges().to_upper()
	var best_d2 := max_dist_m * max_dist_m
	var best_id := ""
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]) or bool(tr["retreating"]):
			continue
		if str(tr["iff"]) == IFF_CIVIL_SAFE:
			continue
		if not want_dom.is_empty() and str(tr["domain"]) != want_dom:
			continue
		var tp: Vector3 = tr["pos"] as Vector3
		var d2 := 0.0
		if want_dom == "SEA":
			var dx := tp.x - world_pos.x
			var dz := tp.z - world_pos.z
			d2 = dx * dx + dz * dz
		else:
			d2 = tp.distance_squared_to(world_pos)
		if d2 <= best_d2:
			best_d2 = d2
			best_id = str(tr["id"])
	return best_id


## V7.4.0 Wave 6: Zero-alloc Live-Fire Exercise target track injection (max 14 exercise slots inside 16-track pool)
func upsert_exercise_track(track_id: String, kind: String, world_pos: Vector3, vel: Vector3, label: String, hp_ratio: float = 1.0) -> void:
	if track_id.is_empty():
		return
	var slot: Dictionary = {}
	for i: int in range(_track_pool.size()):
		var cand: Dictionary = _track_pool[i]
		if bool(cand["active"]) and str(cand["id"]) == track_id:
			slot = cand
			break
	if slot.is_empty():
		slot = _acquire_free_track_slot(true)
	if slot.is_empty():
		return

	var k_up := kind.strip_edges().to_upper()
	var dom := "SEA"
	var t_type := TRACK_BOGEY_SEA
	if k_up == "AIR":
		dom = "AIR"
		t_type = TRACK_BOGEY_AIR
	elif k_up == "SHORE":
		dom = "SHORE"
		t_type = "EX-SHORE"

	var rel_x := world_pos.x - ISLAND_REF_XZ.x
	var rel_z := world_pos.z - ISLAND_REF_XZ.y
	var rng_m := sqrt(rel_x * rel_x + rel_z * rel_z)
	var brg_deg := fposmod(rad_to_deg(atan2(rel_x, -rel_z)), 360.0)
	var spd_now := vel.length()
	var hdg_deg := float(slot["heading_deg"])
	if spd_now > 0.15:
		hdg_deg = fposmod(rad_to_deg(atan2(vel.x, -vel.z)), 360.0)

	slot["active"] = true
	slot["detected"] = true
	slot["is_exercise"] = true
	slot["id"] = track_id
	slot["callsign"] = label if not label.is_empty() else track_id
	slot["type"] = t_type
	slot["domain"] = dom
	slot["iff"] = IFF_HOSTILE
	slot["stage"] = STAGE_ASSIGNED
	slot["detected_by"] = "DIỄN TẬP BẮN ĐẠN THẬT"
	slot["classified_by"] = "CHỈ HUY DIỄN TẬP"
	slot["pos"] = world_pos
	slot["vel"] = vel
	slot["heading_deg"] = hdg_deg
	slot["speed_mps"] = spd_now
	slot["speed_kmh"] = spd_now * GameState.MPS_TO_KMH
	slot["alt_m"] = maxf(world_pos.y, 0.0)
	slot["range_m"] = rng_m
	slot["bearing_deg"] = brg_deg
	slot["age_s"] = 0.0
	slot["ttl_s"] = 99999.0
	slot["auto_relay_t"] = 0.0
	slot["retarget_t"] = 0.0
	slot["assigned_action"] = "live_fire_exercise"
	slot["threat_level"] = 2
	slot["retreating"] = false
	slot["hp_ratio"] = clampf(hp_ratio, 0.0, 1.0)


func remove_exercise_track(track_id: String) -> void:
	if track_id.is_empty():
		return
	var removed := false
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and bool(tr["is_exercise"]) and str(tr["id"]) == track_id:
			_clear_track_slot(tr)
			removed = true
			break
	if removed:
		_refresh_c4isr_snapshot(0.0)


func clear_exercise_tracks() -> void:
	var cleared := false
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and bool(tr["is_exercise"]):
			_clear_track_slot(tr)
			cleared = true
	if cleared:
		_refresh_c4isr_snapshot(0.0)


# ==============================================================================
# 4-STAGE C4ISR PIPELINE: DETECT -> CLASSIFY -> PUSH TO HQ -> APPROVE RESPONSE
# ==============================================================================

func trigger_adiz_drill(scenario_type: String = "", announce: bool = true) -> Dictionary:
	var st := scenario_type.strip_edges().to_upper()
	if st != TRACK_BOGEY_AIR and st != TRACK_CIVIL_UNID and st != TRACK_BOGEY_SEA and st != TRACK_RIG_INTRUDER:
		var idx := _drill_cycle_idx % 4
		_drill_cycle_idx += 1
		if idx == 0:
			st = TRACK_BOGEY_AIR
		elif idx == 1:
			st = TRACK_BOGEY_SEA
		elif idx == 2:
			st = TRACK_CIVIL_UNID
		else:
			st = TRACK_RIG_INTRUDER
	var tr := _spawn_scenario_track(st, true, Vector3.INF, false)
	if tr.is_empty():
		return {"ok": false, "toast": "[C4ISR] Mạng theo dõi đang quá tải mục tiêu."}
	_refresh_c4isr_snapshot(0.0)
	var tid := str(tr["id"])
	var cs := str(tr["callsign"])
	var rng_i := roundi(float(tr["range_m"]))
	var brg_i := roundi(float(tr["bearing_deg"]))
	var det_by := str(tr["detected_by"])
	var msg := ""
	if st == TRACK_BOGEY_AIR:
		msg = "[DIỄN TẬP ADIZ] Phát hiện mục tiêu bay lạ %s (%s) hướng Bắc · Cự ly %dm · Phương vị %03d° · Nguồn: %s!" % [cs, tid, rng_i, brg_i, det_by]
	elif st == TRACK_CIVIL_UNID:
		msg = "[DIỄN TẬP IFF] Phát hiện chuyến bay dân sự chưa khai báo IFF %s (%s) · Cự ly %dm · Cần Hầm P5 / ATC xác minh an toàn!" % [cs, tid, rng_i]
	elif st == TRACK_RIG_INTRUDER:
		msg = "[DIỄN TẬP GIÀN KHOAN] Phát hiện tàu lạ %s (%s) xâm nhập vùng an toàn 500m Giàn Đại Hùng-TS! Cử CSB 8002 hoặc HQ-179 Đinh Tiên Hoàng hộ tống!" % [cs, tid]
	else:
		msg = "[DIỄN TẬP BIỂN] Phát hiện tàu vỏ sắt lạ %s (%s) tiếp cận ngoài khơi · Cự ly %dm · Phương vị %03d° · Dùng UAV-01 [T] hoặc CSB 8002 / Bastion-P!" % [cs, tid, rng_i, brg_i]
	if announce:
		c4isr_announced.emit(msg)
	return {"ok": true, "track_id": tid, "track": tr, "toast": msg}


func classify_track_at_bunker(track_id: String = "", desired_iff: String = "") -> Dictionary:
	var tr := _resolve_target_track(track_id, true)
	if tr.is_empty():
		return {"ok": false, "toast": "[HẦM P5] Hiện chưa có mục tiêu lạ nào cần phân loại IFF."}

	var tid := str(tr["id"])
	var t_type := str(tr["type"])
	var next_iff := desired_iff.strip_edges().to_upper()
	if next_iff.is_empty():
		next_iff = IFF_CIVIL_SAFE if t_type == TRACK_CIVIL_UNID else IFF_HOSTILE

	tr["iff"] = next_iff
	tr["classified_by"] = "HẦM P5 C4ISR"
	if str(tr["stage"]) == STAGE_DETECTED:
		tr["stage"] = STAGE_CLASSIFIED
	if next_iff == IFF_CIVIL_SAFE:
		tr["threat_level"] = 0
	elif next_iff == IFF_HOSTILE:
		tr["threat_level"] = 2
	else:
		tr["threat_level"] = 1

	track_classified.emit(tid, next_iff)
	track_updated.emit(tr)
	_refresh_c4isr_snapshot(0.0)

	var iff_vi := "XANH (DÂN SỰ AN TOÀN)" if next_iff == IFF_CIVIL_SAFE else "ĐỎ (XÂM NHẬP / CẢNH BÁO)"
	var msg := "[HẦM P5 · PHÂN LOẠI IFF] %s (%s) -> %s. Sẵn sàng truyền gói tin về Sở Chỉ Huy (HQ)!" % [str(tr["callsign"]), tid, iff_vi]
	return {"ok": true, "track_id": tid, "iff": next_iff, "toast": msg}


func verify_civil_track_atc(track_id: String = "", announce: bool = true) -> Dictionary:
	var tr: Dictionary = {}
	if not track_id.is_empty():
		tr = _find_track_by_id(track_id)
	if tr.is_empty():
		for i: int in range(_track_pool.size()):
			var cand: Dictionary = _track_pool[i]
			if bool(cand["active"]) and bool(cand["detected"]) and str(cand["type"]) == TRACK_CIVIL_UNID and str(cand["iff"]) != IFF_CIVIL_SAFE:
				tr = cand
				break
	if tr.is_empty():
		return {"ok": false, "toast": "[ATC 09/27] Không có chuyến bay dân sự chưa khai báo IFF nào đang chờ xác minh."}

	var tid := str(tr["id"])
	tr["iff"] = IFF_CIVIL_SAFE
	tr["threat_level"] = 0
	tr["classified_by"] = "ĐÀI ATC 09/27 & HẦM P5"
	tr["stage"] = STAGE_ASSIGNED
	tr["assigned_action"] = "verify_civil_atc"
	if bool(_latest_hq_packet["has_packet"]) and str(_latest_hq_packet["track_id"]) == tid:
		_latest_hq_packet["iff"] = IFF_CIVIL_SAFE
		_latest_hq_packet["stage"] = STAGE_ASSIGNED
		_latest_hq_packet["assigned_action"] = "verify_civil_atc"
		_latest_hq_packet["resolved"] = true
		_latest_hq_packet["summary_vi"] = "%s | %s (XANH · DÂN SỰ AN TOÀN) | Đã xác minh IFF · Khóa an toàn S-400" % [str(_latest_hq_packet["packet_id"]), str(tr["callsign"])]
	if _game_state != null and _game_state.has_method("add_prestige"):
		_game_state.call("add_prestige", 2.0)

	track_classified.emit(tid, IFF_CIVIL_SAFE)
	track_updated.emit(tr)
	_refresh_c4isr_snapshot(0.0)

	var msg := "[ATC 09/27 · XÁC MINH IFF] %s (%s) đã xác thực mã đáp -> XANH (DÂN SỰ AN TOÀN)! Khóa an toàn S-400 chống bắn nhầm (+2 Uy tín)." % [str(tr["callsign"]), tid]
	if announce:
		c4isr_announced.emit(msg)
	return {"ok": true, "track_id": tid, "iff": IFF_CIVIL_SAFE, "toast": msg}


func push_intel_packet_to_hq(track_id: String = "", auto_classify_civil: bool = false, silent_hq_toast: bool = false) -> Dictionary:
	var tr := _resolve_target_track(track_id, false)
	var auto_spawned := false
	if tr.is_empty():
		# Always deliver a concrete live situation packet if triggered from Bunker P5 console
		tr = _spawn_scenario_track(TRACK_BOGEY_AIR, true, Vector3.INF, false)
		auto_spawned = true

	if tr.is_empty():
		return {"ok": false, "packet_id": "", "toast": "[HẦM P5 -> HQ] Không thể tạo gói tin C4ISR."}

	var tid := str(tr["id"])
	var t_type := str(tr["type"])
	if str(tr["iff"]) == IFF_UNKNOWN:
		if t_type == TRACK_CIVIL_UNID:
			if auto_classify_civil:
				tr["iff"] = IFF_CIVIL_SAFE
				tr["threat_level"] = 0
				if str(tr["classified_by"]).is_empty():
					tr["classified_by"] = "HẦM P5 C4ISR"
				track_classified.emit(tid, IFF_CIVIL_SAFE)
		else:
			tr["iff"] = IFF_HOSTILE
			tr["threat_level"] = 2
			if str(tr["classified_by"]).is_empty():
				tr["classified_by"] = "HẦM P5 C4ISR"
			track_classified.emit(tid, IFF_HOSTILE)

	_packet_seq += 1
	_hq_packets_sent += 1
	var pkt_id := "PKT-%04d" % _packet_seq
	var clock_s := _get_clock_str()

	tr["packet_id"] = pkt_id
	if str(tr["stage"]) != STAGE_ASSIGNED:
		tr["stage"] = STAGE_TRANSMITTED

	_write_hq_packet_in_place(pkt_id, clock_s, tr, false)
	_hq_banner_timer = 180.0
	_refresh_c4isr_snapshot(0.0)

	var emit_pkt := _latest_hq_packet.duplicate(false)
	if silent_hq_toast:
		emit_pkt["silent_toast"] = true
	hq_intel_received.emit(emit_pkt)
	track_updated.emit(tr)

	var extra := " (Tình huống ADIZ mới)" if auto_spawned else ""
	var toast := "[LINK-T HẦM P5 -> HQ] %s ĐÃ GỬI VỀ HQ! Mục tiêu %s (%s · %dm · %03d°) [%s].%s" % [
		pkt_id,
		str(tr["callsign"]),
		_iff_label_vi(str(tr["iff"])),
		roundi(float(tr["range_m"])),
		roundi(float(tr["bearing_deg"])),
		str(tr["detected_by"]),
		extra,
	]
	return {
		"ok": true,
		"packet_id": pkt_id,
		"track_id": tid,
		"auto_spawned": auto_spawned,
		"packet": emit_pkt,
		"toast": toast,
	}


## Backwards-compatible aliases expected by Wave 4 AEWCBunkerInterior hooks
func push_c4isr_picture_to_hq() -> Dictionary:
	return push_intel_packet_to_hq("")


func push_to_hq() -> Dictionary:
	return push_intel_packet_to_hq("")


## Wave 6: Boosted Ground Radar Long-Range Sweep (3.1 km) with immediate IFF classification & silent HQ packet push.
## NEVER emits `c4isr_announced` so callers (radar_ops_room_interior.gd / exploration_hud.gd) show returned `toast` cleanly ONCE.
func boost_ground_radar_scan(duration_sec: float = 45.0) -> Dictionary:
	_resolve_missing_world_refs()
	var dur := maxf(duration_sec, 10.0)
	if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
		_game_state.call("trigger_radar_long_scan", dur)

	var aewc_active := _is_aewc_radar_active()
	var poliment_active := _is_poliment_aesa_active()
	var hq179_xz := _get_hq179_xz() if poliment_active else Vector2.ZERO
	var poliment_r2 := POLIMENT_AESA_RANGE_M * POLIMENT_AESA_RANGE_M
	var su1_radar_r := _get_su30_radar_range_m(0)
	var su1_xz := _get_su30_xz(0) if su1_radar_r > 1.0 else Vector2.ZERO
	var su1_r2 := su1_radar_r * su1_radar_r
	var su2_radar_r := _get_su30_radar_range_m(1)
	var su2_xz := _get_su30_xz(1) if su2_radar_r > 1.0 else Vector2.ZERO
	var su2_r2 := su2_radar_r * su2_radar_r
	var eff_rng := maxf(GROUND_RADAR_BOOST_RANGE_M, _get_aewc_radar_range_m())
	var detected_count := 0
	var newly_detected_count := 0
	var classified_count := 0
	var civil_flagged_count := 0
	var best_tr: Dictionary = {}
	var best_score := -999999

	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]) or bool(tr["retreating"]):
			continue
		var pos: Vector3 = tr["pos"] as Vector3
		var rx := pos.x - ISLAND_REF_XZ.x
		var rz := pos.z - ISLAND_REF_XZ.y
		var rng_m := sqrt(rx * rx + rz * rz)
		tr["range_m"] = rng_m
		tr["bearing_deg"] = fposmod(rad_to_deg(atan2(rx, -rz)), 360.0)

		var hit_poliment := false
		if poliment_active:
			var dx_h := pos.x - hq179_xz.x
			var dz_h := pos.z - hq179_xz.y
			hit_poliment = (dx_h * dx_h + dz_h * dz_h) <= poliment_r2
		var hit_su1 := false
		if su1_radar_r > 1.0:
			var dx_s1 := pos.x - su1_xz.x
			var dz_s1 := pos.z - su1_xz.y
			hit_su1 = (dx_s1 * dx_s1 + dz_s1 * dz_s1) <= su1_r2
		var hit_su2 := false
		if su2_radar_r > 1.0:
			var dx_s2 := pos.x - su2_xz.x
			var dz_s2 := pos.z - su2_xz.y
			hit_su2 = (dx_s2 * dx_s2 + dz_s2 * dz_s2) <= su2_r2
		if not bool(tr["detected"]) and (rng_m <= eff_rng or hit_poliment or hit_su1 or hit_su2):
			tr["detected"] = true
			tr["stage"] = STAGE_DETECTED
			if hit_su1 and rng_m > GROUND_RADAR_BOOST_RANGE_M and not (aewc_active and rng_m > su1_radar_r):
				tr["detected_by"] = "SU-30MK2 8581 (BARS N011M)"
			elif hit_su2 and rng_m > GROUND_RADAR_BOOST_RANGE_M and not (aewc_active and rng_m > su2_radar_r):
				tr["detected_by"] = "SU-30MK2 8582 (BARS N011M)"
			elif hit_poliment and rng_m > GROUND_RADAR_BOOST_RANGE_M and not (aewc_active and rng_m > POLIMENT_AESA_RANGE_M):
				tr["detected_by"] = "HQ-179 5P-20K POLIMENT AESA"
			elif aewc_active and rng_m > GROUND_RADAR_BOOST_RANGE_M:
				tr["detected_by"] = "C-295 AEW&C 8904 (260m)"
			else:
				tr["detected_by"] = "RADAR ĐẢO 3.1KM"
			newly_detected_count += 1
			track_detected.emit(tr)

		if not bool(tr["detected"]):
			continue
		detected_count += 1

		var tid := str(tr["id"])
		var t_type := str(tr["type"])
		var cur_iff := str(tr["iff"])
		if cur_iff == IFF_UNKNOWN:
			if t_type == TRACK_CIVIL_UNID:
				civil_flagged_count += 1
				if str(tr["classified_by"]).is_empty():
					tr["classified_by"] = "RADAR ĐẢO -> CHỜ ATC/P5"
				track_updated.emit(tr)
			else:
				tr["iff"] = IFF_HOSTILE
				tr["threat_level"] = 2
				tr["classified_by"] = "RADAR ĐẢO 3.1KM"
				if str(tr["stage"]) == STAGE_DETECTED:
					tr["stage"] = STAGE_CLASSIFIED
				classified_count += 1
				track_classified.emit(tid, IFF_HOSTILE)
				track_updated.emit(tr)
		elif t_type == TRACK_CIVIL_UNID and cur_iff != IFF_CIVIL_SAFE:
			civil_flagged_count += 1

		var score := int(tr["threat_level"]) * 100
		if str(tr["iff"]) == IFF_HOSTILE:
			score += 80
		if str(tr["packet_id"]).is_empty():
			score += 30
		if str(tr["stage"]) != STAGE_ASSIGNED:
			score += 20
		score -= mini(int(rng_m * 0.01), 40)
		if score > best_score:
			best_score = score
			best_tr = tr

	var packet_id := ""
	var pkt_callsign := ""
	if not best_tr.is_empty():
		var push_res := push_intel_packet_to_hq(str(best_tr["id"]), false, true)
		packet_id = str(push_res.get("packet_id", ""))
		pkt_callsign = str(best_tr["callsign"])
	else:
		_refresh_c4isr_snapshot(0.0)

	_play_radar_chime()
	var dur_i := int(round(dur))
	var toast := ""
	if not packet_id.is_empty():
		var civil_note := (" · %d chuyến dân sự chờ ATC/P5 xác minh IFF" % civil_flagged_count) if civil_flagged_count > 0 else ""
		toast = "[RADAR ĐẢO -> P5 & HQ] Quét tầm xa 3.1km (%ds): theo dõi %d mục tiêu, phân loại IFF %d mục tiêu lạ -> truyền %s (%s) về Hầm P5 & HQ!%s" % [
			dur_i,
			detected_count,
			classified_count,
			packet_id,
			pkt_callsign,
			civil_note,
		]
	elif civil_flagged_count > 0:
		toast = "[RADAR ĐẢO -> ATC/P5] Quét tầm xa 3.1km (%ds): phát hiện %d chuyến bay dân sự chưa khai báo IFF -> cảnh báo Đài ATC / Hầm P5 xác minh an toàn!" % [
			dur_i,
			civil_flagged_count,
		]
	else:
		toast = "[RADAR ĐẢO 360°] Kích hoạt xung Quét Radar Tầm Xa 3.1km (%ds): Đã mở rộng tầm quét Radar đảo & đồng bộ toàn bộ cảm biến C4ISR (vùng trời/biển an toàn)." % dur_i

	return {
		"ok": true,
		"classified_count": classified_count,
		"detected_count": detected_count,
		"newly_detected_count": newly_detected_count,
		"packet_id": packet_id,
		"ground_radar_range_m": GROUND_RADAR_BOOST_RANGE_M,
		"toast": toast,
	}


func approve_hq_response(track_id: String, action_type: String, announce: bool = true) -> Dictionary:
	_resolve_missing_world_refs()
	var act := action_type.strip_edges().to_lower()
	var tr := _find_track_by_id(track_id) if not track_id.is_empty() else {}
	var msg := ""
	var ok := false

	match act:
		"handoff_s400":
			if tr.is_empty() or str(tr["domain"]) != "AIR":
				tr = _find_best_track_for_domain("AIR", false)
			# Protect civilian transit aircraft from S-400 fire! If a hostile air bogey also exists, target that instead!
			if not tr.is_empty() and str(tr["type"]) == TRACK_CIVIL_UNID:
				var air_bogey := _find_best_track_for_type(TRACK_BOGEY_AIR)
				if not air_bogey.is_empty():
					tr = air_bogey
				elif str(tr["iff"]) == IFF_CIVIL_SAFE:
					msg = "[AN TOÀN IFF] %s đã được xác minh DÂN SỰ AN TOÀN -> Từ chối bàn giao hỏa lực S-400!" % str(tr["callsign"])
					if announce:
						c4isr_announced.emit(msg)
					return {"ok": false, "action": act, "toast": msg}
				else:
					msg = "[CẢNH BÁO IFF] %s có tín hiệu dân sự chưa xác minh -> Hãy xác minh IFF với Đài ATC trước để tránh bắn nhầm!" % str(tr["callsign"])
					if announce:
						c4isr_announced.emit(msg)
					return {"ok": false, "action": act, "toast": msg}

			var t_pos := Vector3(180.0, 215.0, -1180.0)
			var t_hdg := 90.0
			var t_lbl := "Mục tiêu ADIZ Bắc (C4ISR)"
			if not tr.is_empty():
				_clear_prior_assigned_action("handoff_s400", str(tr["id"]))
				t_pos = tr["pos"] as Vector3
				t_hdg = float(tr["heading_deg"])
				t_lbl = "%s (%s)" % [str(tr["callsign"]), str(tr["id"])]
				tr["stage"] = STAGE_ASSIGNED
				tr["assigned_action"] = "handoff_s400"
				tr["iff"] = IFF_HOSTILE
				tr["threat_level"] = 2

			if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
				var air_res := _missile_sim_ref.assign_c4isr_air_target(t_pos, t_hdg, t_lbl, true)
				if not tr.is_empty() and air_res.has("target_pos") and air_res["target_pos"] is Vector3:
					var mapped_p := air_res["target_pos"] as Vector3
					tr["pos"] = mapped_p
					tr["alt_m"] = maxf(mapped_p.y, 0.0)
					var rx_m := mapped_p.x - ISLAND_REF_XZ.x
					var rz_m := mapped_p.z - ISLAND_REF_XZ.y
					tr["range_m"] = sqrt(rx_m * rx_m + rz_m * rz_m)
					tr["bearing_deg"] = fposmod(rad_to_deg(atan2(rx_m, -rz_m)), 360.0)
				_sam_handoff_count += 1
				_last_sam_handoff_time = _get_clock_str()
				ok = true
				msg = "[HQ -> S-400] Đã bàn giao tọa độ %s cho S-400 TB/ĐB! Nâng bệ phóng 90° & khóa chặt radar 92N6E!" % t_lbl
			else:
				msg = "[HQ -> S-400] Hệ thống S-400 chưa sẵn sàng tiếp nhận tham số."

		"handoff_bastion":
			var repelled_sea_cs := ""
			if not tr.is_empty() and str(tr["domain"]) == "SEA" and (bool(tr["retreating"]) or str(tr["iff"]) == IFF_CIVIL_SAFE):
				repelled_sea_cs = str(tr["callsign"])
				tr = {}
			if tr.is_empty() or str(tr["domain"]) != "SEA":
				tr = _find_best_track_for_domain("SEA", false)
			if tr.is_empty() and not repelled_sea_cs.is_empty():
				msg = "[HQ -> BASTION-P] %s đã bị CSB 8002 xua đuổi an toàn rời khỏi vùng biển Trường Sa!" % repelled_sea_cs
				if announce:
					c4isr_announced.emit(msg)
				return {"ok": false, "action": act, "toast": msg}
			var s_pos := Vector3(880.0, 0.0, -180.0)
			var s_lbl := "Tàu lạ ngoài khơi (C4ISR)"
			if not tr.is_empty():
				_clear_prior_assigned_action("handoff_bastion", str(tr["id"]))
				s_pos = tr["pos"] as Vector3
				s_lbl = "%s (%s)" % [str(tr["callsign"]), str(tr["id"])]
				tr["stage"] = STAGE_ASSIGNED
				tr["assigned_action"] = "handoff_bastion"
				tr["iff"] = IFF_HOSTILE
				tr["threat_level"] = 2

			if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
				var sea_res := _missile_sim_ref.assign_c4isr_sea_target(s_pos, s_lbl, true)
				if not tr.is_empty() and sea_res.has("target_xz") and sea_res["target_xz"] is Vector2:
					var sxz := sea_res["target_xz"] as Vector2
					tr["pos"] = Vector3(sxz.x, 0.0, sxz.y)
					tr["vel"] = Vector3.ZERO
					var rx_s := sxz.x - ISLAND_REF_XZ.x
					var rz_s := sxz.y - ISLAND_REF_XZ.y
					tr["range_m"] = sqrt(rx_s * rx_s + rz_s * rz_s)
					tr["bearing_deg"] = fposmod(rad_to_deg(atan2(rx_s, -rz_s)), 360.0)
				_sam_handoff_count += 1
				_last_sam_handoff_time = _get_clock_str()
				ok = true
				msg = "[HQ -> BASTION-P] Đã bàn giao mục tiêu biển %s cho Bastion-P SE! Nâng bệ K-340P 90° & khóa Monolit-B!" % s_lbl
			else:
				msg = "[HQ -> BASTION-P] Hệ thống Bastion-P SE chưa sẵn sàng tiếp nhận tham số."

		"handoff_hq179_sam":
			if tr.is_empty() or str(tr["domain"]) != "AIR":
				tr = _find_best_track_for_domain("AIR", false)
			# Protect civilian transit aircraft from Redut SAM fire!
			if not tr.is_empty() and str(tr["type"]) == TRACK_CIVIL_UNID:
				var air_bogey_h := _find_best_track_for_type(TRACK_BOGEY_AIR)
				if not air_bogey_h.is_empty():
					tr = air_bogey_h
				elif str(tr["iff"]) == IFF_CIVIL_SAFE:
					msg = "[AN TOÀN IFF] %s đã được xác minh DÂN SỰ AN TOÀN -> Từ chối bàn giao hỏa lực Redut HQ-179!" % str(tr["callsign"])
					if announce:
						c4isr_announced.emit(msg)
					return {"ok": false, "action": act, "toast": msg}
				else:
					msg = "[CẢNH BÁO IFF] %s có tín hiệu dân sự chưa xác minh -> Hãy xác minh IFF với Đài ATC trước để tránh bắn nhầm!" % str(tr["callsign"])
					if announce:
						c4isr_announced.emit(msg)
					return {"ok": false, "action": act, "toast": msg}

			if _hq179_ref == null or not is_instance_valid(_hq179_ref):
				msg = "[HQ -> HQ-179 REDUT] Chiến hạm HQ-179 Đinh Tiên Hoàng chưa sẵn sàng tiếp nhận tham số phòng không."
			else:
				var h_tid := ""
				var h_pos := Vector3(180.0, 220.0, -1180.0)
				var h_lbl := "Mục tiêu ADIZ Bắc (C4ISR)"
				if not tr.is_empty():
					_clear_prior_assigned_action("handoff_hq179_sam", str(tr["id"]))
					h_tid = str(tr["id"])
					h_pos = tr["pos"] as Vector3
					h_lbl = "%s (%s)" % [str(tr["callsign"]), h_tid]
					tr["stage"] = STAGE_ASSIGNED
					tr["assigned_action"] = "handoff_hq179_sam"
					tr["iff"] = IFF_HOSTILE
					tr["threat_level"] = 2
				elif bool(_defense_status.get("drone_flying", false)):
					h_tid = "drone"
					h_pos = _defense_status.get("drone_pos", h_pos) as Vector3
					h_lbl = "Máy bay bia ADIZ"

				var fired_sam := ""
				if _hq179_ref.has_method("fire_redut_sam"):
					if bool(_hq179_ref.call("fire_redut_sam", "9m96e2", h_tid, h_pos, false)):
						fired_sam = "9M96E2"
					elif bool(_hq179_ref.call("fire_redut_sam", "9m96d", h_tid, h_pos, false)):
						fired_sam = "9M96D"
				if not fired_sam.is_empty():
					_sam_handoff_count += 1
					_last_sam_handoff_time = _get_clock_str()
					ok = true
					msg = "[HQ -> HQ-179 REDUT] Bàn giao mục tiêu không phận %s cho HQ-179 Đinh Tiên Hoàng -> Khai hỏa tên lửa phòng không %s!" % [h_lbl, fired_sam]
				else:
					msg = "[HQ -> HQ-179 REDUT] Chiến hạm HQ-179 đã hết đạn phòng không 9M96E2/9M96D hoặc ống phóng đang bận!"

		"handoff_hq179_ssm":
			var repelled_h_cs := ""
			if not tr.is_empty() and str(tr["domain"]) == "SEA" and (bool(tr["retreating"]) or str(tr["iff"]) == IFF_CIVIL_SAFE):
				repelled_h_cs = str(tr["callsign"])
				tr = {}
			if tr.is_empty() or str(tr["domain"]) != "SEA":
				tr = _find_best_track_for_domain("SEA", false)
			if tr.is_empty() and not repelled_h_cs.is_empty():
				msg = "[HQ -> HQ-179 UKSK] %s đã bị CSB 8002 xua đuổi an toàn rời khỏi vùng biển Trường Sa!" % repelled_h_cs
				if announce:
					c4isr_announced.emit(msg)
				return {"ok": false, "action": act, "toast": msg}

			if _hq179_ref == null or not is_instance_valid(_hq179_ref):
				msg = "[HQ -> HQ-179 UKSK] Chiến hạm HQ-179 Đinh Tiên Hoàng chưa sẵn sàng tiếp nhận tham số đối hạm."
			else:
				var hs_pos := Vector3(880.0, 0.0, -180.0)
				var hs_lbl := "Tàu lạ ngoài khơi (C4ISR)"
				if not tr.is_empty():
					_clear_prior_assigned_action("handoff_hq179_ssm", str(tr["id"]))
					hs_pos = tr["pos"] as Vector3
					hs_lbl = "%s (%s)" % [str(tr["callsign"]), str(tr["id"])]
					tr["stage"] = STAGE_ASSIGNED
					tr["assigned_action"] = "handoff_hq179_ssm"
					tr["iff"] = IFF_HOSTILE
					tr["threat_level"] = 2
				elif bool(_defense_status.get("barge_floating", false)):
					hs_pos = _defense_status.get("barge_pos", hs_pos) as Vector3
					hs_lbl = "Bia tàu mục tiêu"

				var fired_ssm := ""
				if _hq179_ref.has_method("fire_uksk_oniks") and bool(_hq179_ref.call("fire_uksk_oniks", hs_pos, false)):
					fired_ssm = "P-800 Oniks"
				elif _hq179_ref.has_method("fire_uksk_kalibr") and bool(_hq179_ref.call("fire_uksk_kalibr", hs_pos, false)):
					fired_ssm = "Kalibr-NK"
				if not fired_ssm.is_empty():
					_sam_handoff_count += 1
					_last_sam_handoff_time = _get_clock_str()
					ok = true
					msg = "[HQ -> HQ-179 UKSK] Bàn giao mục tiêu biển %s cho HQ-179 Đinh Tiên Hoàng -> Khai hỏa tên lửa %s!" % [hs_lbl, fired_ssm]
				else:
					msg = "[HQ -> HQ-179 UKSK] Chiến hạm HQ-179 đã hết đạn P-800 Oniks / Kalibr-NK hoặc ống phóng đang bận!"

		"intercept_csb8002":
			var repelled_csb_cs := ""
			if not tr.is_empty() and str(tr["domain"]) == "SEA" and (bool(tr["retreating"]) or str(tr["iff"]) == IFF_CIVIL_SAFE):
				repelled_csb_cs = str(tr["callsign"])
				tr = {}
			if tr.is_empty() or str(tr["domain"]) != "SEA":
				tr = _find_best_track_for_domain("SEA", false)
			if tr.is_empty() and not repelled_csb_cs.is_empty():
				msg = "[HQ -> CSB 8002] %s đã bị xua đuổi an toàn rời khỏi vùng biển Trường Sa!" % repelled_csb_cs
				if announce:
					c4isr_announced.emit(msg)
				return {"ok": false, "action": act, "toast": msg}
			var dst_xz := Vector2(760.0, -140.0)
			var dst_lbl := "Tuần tra ngăn chặn C4ISR"
			if not tr.is_empty():
				var p3: Vector3 = tr["pos"] as Vector3
				dst_xz = Vector2(p3.x, p3.z)
				dst_lbl = "Ngăn chặn %s" % str(tr["callsign"])
				tr["stage"] = STAGE_ASSIGNED
				tr["assigned_action"] = "intercept_csb8002"
				tr["iff"] = IFF_HOSTILE
				tr["threat_level"] = 2

			if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
				dst_xz = _ocean_phys.call("clamp_marine_destination", dst_xz, false) as Vector2

			if _game_state != null and _game_state.has_method("set_gps_pin"):
				_game_state.call("set_gps_pin", dst_lbl, Vector3(dst_xz.x, 2.0, dst_xz.y), "csb")

			if _csb8002_ref != null and is_instance_valid(_csb8002_ref) and _csb8002_ref.has_method("start_gps_autopilot"):
				_csb8002_ref.call("start_gps_autopilot", dst_xz, dst_lbl, false)
				ok = true
				if not tr.is_empty() and str(tr.get("type", "")) == TRACK_RIG_INTRUDER:
					msg = "[HQ -> CSB 8002] Đã lệnh CSB 8002 cơ động ra Giàn Đại Hùng-TS ngăn chặn tàu xâm nhập %s tại (%.0f, %.0f)!" % [str(tr["callsign"]), dst_xz.x, dst_xz.y]
				else:
					msg = "[HQ -> CSB 8002] Đã cài GPS & lệnh CSB 8002 xuất kích ngăn chặn tại (%.0f, %.0f)!" % [dst_xz.x, dst_xz.y]
			elif _cmd_mgr != null and _cmd_mgr.has_method("issue_fleet_order"):
				_cmd_mgr.call("issue_fleet_order", "csb8002", "intercept")
				ok = true
				msg = "[HQ -> CSB 8002] Đã phát lệnh CSB 8002 xuất kích tuần tra ngăn chặn!"
			else:
				msg = "[HQ -> CSB 8002] Không tìm thấy Tàu CSB 8002."

		"escort_hq179_rig":
			var repelled_rig_cs := ""
			if not tr.is_empty() and str(tr["domain"]) == "SEA" and (bool(tr["retreating"]) or str(tr["iff"]) == IFF_CIVIL_SAFE):
				repelled_rig_cs = str(tr["callsign"])
				tr = {}
			if tr.is_empty() or str(tr["domain"]) != "SEA":
				tr = _find_best_track_for_type(TRACK_RIG_INTRUDER)
			if tr.is_empty():
				tr = _find_best_track_for_domain("SEA", false)
			if tr.is_empty() and not repelled_rig_cs.is_empty():
				msg = "[HQ -> HQ-179] %s đã bị xua đuổi an toàn khỏi vùng an toàn 500m Giàn Đại Hùng-TS!" % repelled_rig_cs
				if announce:
					c4isr_announced.emit(msg)
				return {"ok": false, "action": act, "toast": msg}
			var rig_dst := OIL_RIG_XZ
			var rig_lbl := "Bảo Vệ Giàn Đại Hùng-TS"
			if not tr.is_empty():
				tr["stage"] = STAGE_ASSIGNED
				tr["assigned_action"] = "escort_hq179_rig"
				tr["iff"] = IFF_HOSTILE
				tr["threat_level"] = 2
				var tp3: Vector3 = tr["pos"] as Vector3
				rig_dst = Vector2(tp3.x, tp3.z)
			if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
				rig_dst = _ocean_phys.call("clamp_marine_destination", rig_dst, false) as Vector2
			if _game_state != null and _game_state.has_method("set_gps_pin"):
				_game_state.call("set_gps_pin", rig_lbl, Vector3(rig_dst.x, 2.0, rig_dst.y), "hq179")
			if _hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref.has_method("start_gps_autopilot"):
				_hq179_ref.call("start_gps_autopilot", rig_dst, rig_lbl)
				ok = true
				msg = "[HQ -> HQ-179] Kỳ hạm HQ-179 Đinh Tiên Hoàng xuất kích bảo vệ vùng an toàn 500m Giàn Đại Hùng-TS (%.0f, %.0f)!" % [rig_dst.x, rig_dst.y]
			else:
				var fcm := get_tree().get_first_node_in_group("fleet_command_manager") if is_inside_tree() else null
				if fcm != null and fcm.has_method("command_formation"):
					fcm.call("command_formation", "SCREEN_PERIMETER", OIL_RIG_XZ)
					ok = true
					msg = "[HQ -> BIÊN ĐỘI] Đã triển khai đội hình SCREEN_PERIMETER bảo vệ Giàn Đại Hùng-TS (220, 2620)!"
				elif _cmd_mgr != null and _cmd_mgr.has_method("command_fleet_formation"):
					_cmd_mgr.call("command_fleet_formation", "SCREEN_PERIMETER", OIL_RIG_XZ)
					ok = true
					msg = "[HQ -> BIÊN ĐỘI] Đã triển khai đội hình SCREEN_PERIMETER bảo vệ Giàn Đại Hùng-TS (220, 2620)!"
				else:
					msg = "[HQ -> HQ-179] Chiến hạm HQ-179 chưa sẵn sàng xuất kích bảo vệ giàn khoan."

		"scramble_su30":
			if tr.is_empty() or bool(tr["retreating"]):
				tr = _find_best_track_for_domain("AIR", false)
			if tr.is_empty():
				tr = _find_best_track_for_domain("SEA", false)
			var su_tid := str(tr["id"]) if not tr.is_empty() else track_id
			var su_lbl := ("%s (%s)" % [str(tr["callsign"]), su_tid]) if not tr.is_empty() else "khu vực ADIZ Bắc"
			if _su30_squadron_ref != null and is_instance_valid(_su30_squadron_ref) and _su30_squadron_ref.has_method("scramble_intercept"):
				var storm_hold_su := (_atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.airspace_mode == AirfieldATCController.MODE_STORM_HOLD)
				var launched_su := bool(_su30_squadron_ref.call("scramble_intercept", su_tid, true))
				if launched_su:
					ok = true
					if not tr.is_empty():
						_clear_prior_assigned_action("scramble_su30", str(tr["id"]))
						tr["stage"] = STAGE_ASSIGNED
						tr["assigned_action"] = "scramble_su30"
					msg = "[HQ -> BIÊN ĐỘI SU-30MK2] Lệnh xuất kích khẩn cấp QRA biên đội Su-30MK2 (8581/8582) đánh chặn %s!" % su_lbl
				elif storm_hold_su:
					msg = "[HQ -> BIÊN ĐỘI SU-30MK2] Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ) -> Giữ biên đội Su-30MK2 trực chiến tại Sân đỗ QRA!"
				else:
					msg = "[HQ -> BIÊN ĐỘI SU-30MK2] Biên đội Su-30MK2 (8581/8582) đang nạp nhiên liệu/bận nhiệm vụ, chưa thể cất cánh ngay!"
			else:
				msg = "[HQ -> BIÊN ĐỘI SU-30MK2] Chưa kết nối được biên đội tiêm kích Su-30MK2."

		"scramble_aewc":
			if _c295_aewc_ref != null and is_instance_valid(_c295_aewc_ref):
				var storm_hold_a := (_atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.airspace_mode == AirfieldATCController.MODE_STORM_HOLD)
				var launched := false
				if _c295_aewc_ref.has_method("scramble_aewc"):
					launched = bool(_c295_aewc_ref.call("scramble_aewc", false))
				if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
					_game_state.call("trigger_radar_long_scan", 60.0)
				ok = true
				if launched:
					msg = "[HQ -> AEW&C 8904] Lệnh XUẤT KÍCH KHẨN C-295 AEW&C 8904 từ Nhà vòm S2! Mở rộng vùng quét lên 4.500m (2x Radar đảo)!"
				elif storm_hold_a:
					msg = "[HQ -> AEW&C 8904] Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ) -> Giữ AEW&C 8904 tại Nhà vòm S2, tăng cường Radar đảo 60s!"
				else:
					msg = "[HQ -> AEW&C 8904] C-295 AEW&C 8904 đang hoạt động -> Bật quét LINK-T tầm xa cường độ cao 60s!"
				if not tr.is_empty() and str(tr["stage"]) != STAGE_ASSIGNED:
					tr["stage"] = STAGE_ASSIGNED
					tr["assigned_action"] = "scramble_aewc"
			else:
				msg = "[HQ -> AEW&C 8904] Chưa kết nối được phi cơ C-295 AEW&C 8904."

		"lockdown_atc":
			if _atc_ref != null and is_instance_valid(_atc_ref):
				_atc_ref.set_airspace_mode(AirfieldATCController.MODE_MILITARY_LOCKDOWN, false)
				ok = true
				if _atc_ref.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
					msg = "[HQ -> ATC 09/27] Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)! Đã lưu lệnh PHONG TỎA QUÂN SỰ chờ sau bão."
				else:
					msg = "[HQ -> ATC 09/27] Đã PHONG TỎA KHÔNG PHẬN QUÂN SỰ! Đình chỉ bay dân sự, ưu tiên tuyệt đối AEW&C & S-400!"
				if not tr.is_empty() and str(tr["stage"]) != STAGE_ASSIGNED:
					tr["stage"] = STAGE_ASSIGNED
					tr["assigned_action"] = "lockdown_atc"
			else:
				msg = "[HQ -> ATC 09/27] Không kết nối được Đài ATC."

		"unlock_atc":
			if _atc_ref != null and is_instance_valid(_atc_ref):
				_atc_ref.set_airspace_mode(AirfieldATCController.MODE_CIVIL_MILITARY, false)
				ok = true
				if _atc_ref.airspace_mode == AirfieldATCController.MODE_STORM_HOLD:
					msg = "[HQ -> ATC 09/27] Không phận đang TẠM HOÃN DO BÃO (STOP BAR ĐỎ)! Đã lưu lệnh mở lại Dân Sự - Quân Sự sau bão."
				else:
					msg = "[HQ -> ATC 09/27] Đã MỞ KHÓA KHÔNG PHẬN DÂN SỰ - QUÂN SỰ! Khôi phục đường bay tiếp tế C-295M & VN-8618."
			else:
				msg = "[HQ -> ATC 09/27] Không kết nối được Đài ATC."

		"toggle_atc":
			if _atc_ref != null and is_instance_valid(_atc_ref):
				var new_mode := _atc_ref.toggle_civil_military_mode(false)
				ok = true
				msg = "[HQ -> ATC 09/27] Đã chuyển chế độ không phận -> %s." % _atc_ref.get_airspace_mode_label_vi(new_mode)
			else:
				msg = "[HQ -> ATC 09/27] Không kết nối được Đài ATC."

		"verify_civil_atc":
			return verify_civil_track_atc(track_id, announce)

		_:
			return {"ok": false, "action": act, "toast": "[HQ C4ISR] Lệnh không hợp lệ: %s" % action_type}

	if ok:
		_play_radar_chime()
		if _game_state != null and _game_state.has_method("add_prestige"):
			_game_state.call("add_prestige", 1.0)
	_refresh_c4isr_snapshot(0.0)
	var out_tid := str(tr.get("id", track_id))
	hq_response_approved.emit(out_tid, act, msg)
	if announce:
		c4isr_announced.emit(msg)
	return {"ok": ok, "track_id": out_tid, "action": act, "toast": msg}


func resolve_track_by_aircraft_escort(track_id: String, escorts_label: String) -> bool:
	var tr := _find_track_by_id(track_id)
	if tr.is_empty() or bool(tr["retreating"]):
		return false
	var label := escorts_label.strip_edges()
	if label.is_empty():
		label = "Biên đội Su-30MK2 (8581/8582)"
	var t_type := str(tr["type"])
	var cs := str(tr["callsign"])

	if t_type == TRACK_CIVIL_UNID:
		var ver_res := verify_civil_track_atc(track_id, false)
		tr["classified_by"] = label
		var msg_civ := "[C4ISR · %s] Đã bay kèm xác minh thị giác chuyến bay dân sự %s (%s) -> XANH (DÂN SỰ AN TOÀN · +2 Uy tín)!" % [label, cs, track_id]
		c4isr_announced.emit(msg_civ)
		return bool(ver_res.get("ok", false))

	if t_type == TRACK_BOGEY_AIR or t_type == TRACK_BOGEY_SEA or t_type == TRACK_RIG_INTRUDER:
		var prev_act := str(tr["assigned_action"])
		if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
			if prev_act == "handoff_s400" and _missile_sim_ref.has_method("despawn_c4isr_air_target"):
				_missile_sim_ref.call("despawn_c4isr_air_target")
			elif prev_act == "handoff_bastion" and _missile_sim_ref.has_method("despawn_c4isr_sea_target"):
				_missile_sim_ref.call("despawn_c4isr_sea_target")
		tr["retreating"] = true
		tr["iff"] = IFF_CIVIL_SAFE
		tr["threat_level"] = 0
		tr["stage"] = STAGE_ASSIGNED
		tr["classified_by"] = label

		var pos: Vector3 = tr["pos"] as Vector3
		var cur_vel: Vector3 = tr["vel"] as Vector3
		var is_air := (str(tr["domain"]) == "AIR")
		var origin_xz := OIL_RIG_XZ if t_type == TRACK_RIG_INTRUDER else ISLAND_REF_XZ
		var away_xz := Vector2(pos.x - origin_xz.x, pos.z - origin_xz.y)
		var min_spd := 84.0 if is_air else 14.5
		var inv_vel := Vector3(-cur_vel.x, 0.0, -cur_vel.z)
		if inv_vel.length_squared() < 0.25:
			var away_dir := away_xz.normalized() if away_xz.length_squared() > 1.0 else Vector2(0.0, -1.0)
			inv_vel = Vector3(away_dir.x * min_spd, 0.0, away_dir.y * min_spd)
		else:
			if away_xz.length_squared() > 1.0 and Vector2(inv_vel.x, inv_vel.z).dot(away_xz) < 0.0:
				var away_dir2 := away_xz.normalized()
				inv_vel = Vector3(away_dir2.x, 0.0, away_dir2.y) * maxf(cur_vel.length(), min_spd)
			else:
				inv_vel = inv_vel.normalized() * maxf(cur_vel.length(), min_spd)
		tr["vel"] = inv_vel
		var inv_spd := inv_vel.length()
		tr["speed_mps"] = inv_spd
		tr["speed_kmh"] = inv_spd * GameState.MPS_TO_KMH
		tr["heading_deg"] = fposmod(rad_to_deg(atan2(inv_vel.x, -inv_vel.z)), 360.0)
		tr["ttl_s"] = float(tr["age_s"]) + 26.0

		if _game_state != null and _game_state.has_method("add_prestige"):
			_game_state.call("add_prestige", 4.0)
		if bool(_latest_hq_packet["has_packet"]) and str(_latest_hq_packet["track_id"]) == track_id:
			_latest_hq_packet["stage"] = STAGE_ASSIGNED
			_latest_hq_packet["iff"] = IFF_FRIENDLY
			_latest_hq_packet["resolved"] = true
			_latest_hq_packet["summary_vi"] = "%s | %s ĐÃ XUA ĐUỔI THÀNH CÔNG %s!" % [str(_latest_hq_packet["packet_id"]), label, cs]
			_hq_banner_timer = minf(_hq_banner_timer, 12.0)

		track_updated.emit(tr)
		_refresh_c4isr_snapshot(0.0)
		c4isr_announced.emit("[C4ISR · %s] Đã áp sát hộ tống & xua đuổi thành công %s (%s) rời khỏi vùng trời/biển Trường Sa (+4 Uy tín)!" % [label, cs, track_id])
		return true

	return false


func neutralize_track_by_aircraft(track_id: String, shooter_label: String, weapon_label: String) -> bool:
	var tr := _find_track_by_id(track_id)
	if tr.is_empty():
		return false
	var cs := str(tr["callsign"])
	var pos: Vector3 = tr["pos"] as Vector3
	var domain := str(tr["domain"])
	var shooter := shooter_label.strip_edges()
	if shooter.is_empty():
		shooter = "Su-30MK2 8581"
	var wpn := weapon_label.strip_edges()
	if wpn.is_empty():
		wpn = "R-77" if domain == "AIR" else "Kh-31A"

	var prev_act_n := str(tr["assigned_action"])
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if prev_act_n == "handoff_s400" and _missile_sim_ref.has_method("despawn_c4isr_air_target"):
			_missile_sim_ref.call("despawn_c4isr_air_target")
		elif prev_act_n == "handoff_bastion" and _missile_sim_ref.has_method("despawn_c4isr_sea_target"):
			_missile_sim_ref.call("despawn_c4isr_sea_target")
	_retire_track_cleanly(tr, true)
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if domain == "SEA" and _missile_sim_ref.has_method("spawn_shore_or_water_impact"):
			_missile_sim_ref.call("spawn_shore_or_water_impact", pos, false, 1.2)
		elif _missile_sim_ref.has_method("spawn_airburst_impact"):
			_missile_sim_ref.call("spawn_airburst_impact", pos, 1.25)
	if _game_state != null and _game_state.has_method("add_prestige"):
		_game_state.call("add_prestige", 5.0)
	_refresh_c4isr_snapshot(0.0)
	c4isr_announced.emit("[C4ISR · %s] ĐÁNH CHẶN THÀNH CÔNG! %s khai hỏa %s tiêu diệt %s -> Khôi phục vùng trời/biển Trường Sa an toàn (+5 Uy tín)!" % [shooter, shooter, wpn, cs])
	return true


func handoff_to_sam_batteries(announce: bool = true) -> Dictionary:
	var air_tr := _find_best_track_for_type(TRACK_BOGEY_AIR)
	var sea_tr := _find_best_track_for_type(TRACK_BOGEY_SEA)
	var did_any := false
	var parts: PackedStringArray = PackedStringArray()

	if not air_tr.is_empty():
		var r_air := approve_hq_response(str(air_tr["id"]), "handoff_s400", announce)
		if bool(r_air.get("ok", false)):
			did_any = true
			parts.append("S-400 khóa %s" % str(air_tr["callsign"]))
	if not sea_tr.is_empty():
		var r_sea := approve_hq_response(str(sea_tr["id"]), "handoff_bastion", announce)
		if bool(r_sea.get("ok", false)):
			did_any = true
			parts.append("Bastion-P khóa %s" % str(sea_tr["callsign"]))

	if not did_any and _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		for sid: String in ["s400_nw", "s400_ne", "bastion_se"]:
			_missile_sim_ref.elevate_site(sid, true)
		_sam_handoff_count += 1
		_last_sam_handoff_time = _get_clock_str()
		did_any = true
		parts.append("Nâng thẳng bệ phóng S-400 TB/ĐB & Bastion-P 90°")

	_refresh_c4isr_snapshot(0.0)
	return {
		"ok": did_any,
		"summary": " | ".join(parts),
		"handoff_count": _sam_handoff_count,
	}


# ==============================================================================
# UAV-01 EO/IR [T] TARGET DESIGNATION & C4ISR UPLINK
# ==============================================================================

func tag_target_from_uav_eoir(cam_pos: Vector3, cam_forward: Vector3) -> Dictionary:
	var fwd := cam_forward.normalized()
	if fwd.length_squared() < 0.01:
		fwd = Vector3(0.0, -0.35, -0.94).normalized()

	# 1. Search all active dynamic tracks (even slightly beyond ground radar range, since UAV EO/IR sees visually!)
	var best_tr: Dictionary = {}
	var best_dot: float = -1.0
	var closest_any_tr: Dictionary = {}
	var closest_any_dist: float = INF

	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]) or bool(tr["retreating"]):
			continue
		var tpos: Vector3 = tr["pos"] as Vector3
		var to_t := tpos - cam_pos
		var d := to_t.length()
		if d < 10.0 or d > 4200.0:
			continue
		if d < closest_any_dist:
			closest_any_dist = d
			closest_any_tr = tr
		var dot_v := fwd.dot(to_t / d)
		# Prefer target closest to EO/IR crosshair within 38 deg cone (cos 38 deg ~ 0.788)
		if dot_v >= 0.788 and dot_v > best_dot:
			best_dot = dot_v
			best_tr = tr

	# 2. If no track directly inside tight cone, check if any active track is within broad 58-deg forward view
	if best_tr.is_empty() and not closest_any_tr.is_empty():
		var to_c := (closest_any_tr["pos"] as Vector3) - cam_pos
		var d_c := maxf(to_c.length(), 1.0)
		if fwd.dot(to_c / d_c) >= 0.52:
			best_tr = closest_any_tr

	# 3. If no active non-retreating track exists at all, spawn an immediate offshore EO/IR recon target along camera sightline!
	if best_tr.is_empty() and _count_active_non_retreating_tracks() == 0:
		var is_sea_aim := fwd.y < -0.04
		var spawn_pos := Vector3.ZERO
		if is_sea_aim:
			var t_hit := clampf((0.0 - cam_pos.y) / minf(fwd.y, -0.08), 320.0, 1450.0)
			var raw_pt := cam_pos + fwd * t_hit
			var safe_xz := Vector2(raw_pt.x, raw_pt.z)
			if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
				safe_xz = _ocean_phys.call("clamp_marine_destination", safe_xz, false) as Vector2
			if safe_xz.distance_to(ISLAND_REF_XZ) < 560.0:
				var out_dir := (safe_xz - ISLAND_REF_XZ).normalized()
				if out_dir.length_squared() < 0.01:
					out_dir = Vector2(1.0, 0.0)
				safe_xz = ISLAND_REF_XZ + out_dir * 860.0
			spawn_pos = Vector3(safe_xz.x, 0.0, safe_xz.y)
			best_tr = _spawn_scenario_track(TRACK_BOGEY_SEA, true, spawn_pos, false)
		else:
			var horiz := Vector3(fwd.x, 0.0, fwd.z).normalized()
			if horiz.length_squared() < 0.01:
				horiz = Vector3(0.0, 0.0, -1.0)
			spawn_pos = cam_pos + horiz * 1650.0
			spawn_pos.y = clampf(cam_pos.y + fwd.y * 800.0, 185.0, 250.0)
			best_tr = _spawn_scenario_track(TRACK_BOGEY_AIR, true, spawn_pos, false)

	if best_tr.is_empty():
		var hint := ""
		if not closest_any_tr.is_empty():
			var cpos := closest_any_tr["pos"] as Vector3
			var dir_c := cpos - cam_pos
			var brg := roundi(fposmod(rad_to_deg(atan2(dir_c.x, -dir_c.z)), 360.0))
			hint = " Mục tiêu gần nhất %s ở hướng %03d° (cự ly %dm) -> Xoay ống kính EO/IR về hướng đó rồi bấm [T]!" % [
				str(closest_any_tr["callsign"]), brg, roundi(dir_c.length())
			]
		return {
			"ok": false,
			"toast": "[UAV-01 EO/IR] Chưa thấy mục tiêu lạ trong tâm ngắm quang học.%s" % hint,
		}

	# Tag & classify immediately via UAV-01 EO/IR, then uplink PKT-XXXX to Bunker P5 & HQ!
	var tid := str(best_tr["id"])
	var t_type := str(best_tr["type"])
	var iff_res := IFF_CIVIL_SAFE if t_type == TRACK_CIVIL_UNID else IFF_HOSTILE
	best_tr["detected"] = true
	best_tr["uav_tagged"] = true
	best_tr["detected_by"] = "UAV-01 EO/IR"
	best_tr["classified_by"] = "UAV-01 EO/IR"
	best_tr["iff"] = iff_res
	best_tr["threat_level"] = 0 if iff_res == IFF_CIVIL_SAFE else 2
	if str(best_tr["stage"]) == STAGE_DETECTED:
		best_tr["stage"] = STAGE_CLASSIFIED
	_uav_tags_count += 1

	track_classified.emit(tid, iff_res)
	var push_res := push_intel_packet_to_hq(tid)
	var pkt_id := str(push_res.get("packet_id", "PKT-1001"))

	if _game_state != null and _game_state.has_method("add_prestige"):
		_game_state.call("add_prestige", 2.0)
	_play_radar_chime()

	var p3: Vector3 = best_tr["pos"] as Vector3
	var msg := "[UAV-01 EO/IR -> HẦM P5 & HQ] Đã đánh dấu IFF %s (%s) tại (%.0f, %.0f) -> Phát gói tin %s về Hầm Cảnh Báo Sớm & Sở Chỉ Huy! (+2 Uy tín)" % [
		str(best_tr["callsign"]),
		_iff_label_vi(iff_res),
		p3.x,
		p3.z,
		pkt_id,
	]
	return {
		"ok": true,
		"track_id": tid,
		"packet_id": pkt_id,
		"callsign": str(best_tr["callsign"]),
		"iff": iff_res,
		"toast": msg,
	}


# ==============================================================================
# INTERNAL SCENARIO SPAWNER, AUTO-RELAY & SENSOR POLLING HELPERS
# ==============================================================================

func _spawn_scenario_track(scenario_type: String, force_detect_now: bool, custom_pos: Vector3 = Vector3.INF, announce_detect: bool = true) -> Dictionary:
	var slot := _acquire_free_track_slot()
	if slot.is_empty():
		return {}

	_track_seq += 1
	var tid := "TRK-%02d" % _track_seq
	var aewc_active := _is_aewc_radar_active()
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var domain := "AIR"
	var callsign := ""
	var ttl := 210.0

	match scenario_type:
		TRACK_BOGEY_AIR:
			domain = "AIR"
			callsign = "BOGEY-A%d" % _track_seq
			ttl = 210.0
			if custom_pos != Vector3.INF:
				pos = custom_pos
				vel = Vector3(-42.0, 0.0, 54.0)
			else:
				# Spawn at northern ADIZ perimeter 2200..3500m (AEW&C at 260m detects immediately at 2x ground radar range!)
				var dist_m := _rng.randf_range(2650.0, 3420.0) if aewc_active else (_rng.randf_range(2200.0, 2240.0) if force_detect_now else _rng.randf_range(2450.0, 3350.0))
				var az_deg := _rng.randf_range(-44.0, 44.0) # North sector
				var az_rad := deg_to_rad(az_deg)
				pos = Vector3(
					ISLAND_REF_XZ.x + sin(az_rad) * dist_m,
					_rng.randf_range(195.0, 250.0),
					ISLAND_REF_XZ.y - cos(az_rad) * dist_m
				)
				# Fly inward/oblique crossing northern ADIZ at 72..82 m/s
				var aim_pt := Vector3(ISLAND_REF_XZ.x - sin(az_rad) * 420.0, pos.y, ISLAND_REF_XZ.y - 820.0)
				var spd := _rng.randf_range(70.0, 82.0)
				vel = (aim_pt - pos).normalized() * spd
		TRACK_CIVIL_UNID:
			domain = "AIR"
			callsign = "CIVIL-%02d" % _track_seq
			ttl = 195.0
			var side := -1.0 if (_track_seq % 2 == 0) else 1.0
			var z_corr := ISLAND_REF_XZ.y - _rng.randf_range(1150.0, 1750.0)
			var x_start := side * _rng.randf_range(1650.0, 2150.0)
			pos = Vector3(x_start, _rng.randf_range(315.0, 375.0), z_corr) if custom_pos == Vector3.INF else custom_pos
			var spd_c := _rng.randf_range(72.0, 80.0)
			vel = Vector3(-side * spd_c, 0.0, _rng.randf_range(-6.0, 6.0))
		TRACK_RIG_INTRUDER:
			domain = "SEA"
			callsign = "BOGEY-RIG%d" % _track_seq
			ttl = 280.0
			if custom_pos != Vector3.INF:
				pos = Vector3(custom_pos.x, 0.0, custom_pos.z)
			else:
				# Spawn 750-950m off OIL_RIG_XZ (220, 2620), avoiding FSO (550, 2710) ESE sector!
				var rig_dist := _rng.randf_range(750.0, 950.0)
				var rig_ang := deg_to_rad(_rng.randf_range(55.0, 335.0))
				var rig_xz := OIL_RIG_XZ + Vector2(cos(rig_ang), sin(rig_ang)) * rig_dist
				if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
					rig_xz = _ocean_phys.call("clamp_marine_destination", rig_xz, false) as Vector2
				pos = Vector3(rig_xz.x, 0.0, rig_xz.y)
			var to_rig := (OIL_RIG_XZ - Vector2(pos.x, pos.z)).normalized()
			if to_rig.length_squared() < 0.01:
				to_rig = Vector2(1.0, 0.0)
			var tang_r := Vector2(-to_rig.y, to_rig.x) * (0.24 if (_track_seq % 2 == 0) else -0.24)
			var rig_dir := (to_rig * 0.94 + tang_r).normalized()
			var spd_r := _rng.randf_range(5.0, 6.6)
			vel = Vector3(rig_dir.x * spd_r, 0.0, rig_dir.y * spd_r)
		_:
			scenario_type = TRACK_BOGEY_SEA
			domain = "SEA"
			callsign = "BOGEY-S%d" % _track_seq
			ttl = 240.0
			if custom_pos != Vector3.INF:
				pos = Vector3(custom_pos.x, 0.0, custom_pos.z)
			else:
				var sea_presets: Array[Vector2] = [
					Vector2(1180.0, -320.0),
					Vector2(1020.0, 460.0),
					Vector2(1140.0, -960.0),
					Vector2(-1080.0, 380.0),
				]
				var base_xz := sea_presets[_track_seq % sea_presets.size()]
				base_xz += Vector2(_rng.randf_range(-140.0, 140.0), _rng.randf_range(-140.0, 140.0))
				if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
					base_xz = _ocean_phys.call("clamp_marine_destination", base_xz, false) as Vector2
				pos = Vector3(base_xz.x, 0.0, base_xz.y)
			var to_island := Vector2(ISLAND_REF_XZ.x - pos.x, ISLAND_REF_XZ.y - pos.z).normalized()
			var tang := Vector2(-to_island.y, to_island.x) * (0.45 if (_track_seq % 2 == 0) else -0.45)
			var sea_dir := (to_island * 0.85 + tang).normalized()
			var spd_s := _rng.randf_range(5.2, 7.0)
			vel = Vector3(sea_dir.x * spd_s, 0.0, sea_dir.y * spd_s)

	var rel_x := pos.x - ISLAND_REF_XZ.x
	var rel_z := pos.z - ISLAND_REF_XZ.y
	var rng_m := sqrt(rel_x * rel_x + rel_z * rel_z)
	var brg_deg := fposmod(rad_to_deg(atan2(rel_x, -rel_z)), 360.0)
	var hdg_deg := fposmod(rad_to_deg(atan2(vel.x, -vel.z)), 360.0)

	var hit_aewc := aewc_active and rng_m <= _get_aewc_radar_range_m()
	var hit_ground := rng_m <= _get_ground_radar_range_m()
	var hit_poliment := false
	if _is_poliment_aesa_active():
		var hq_xz := _get_hq179_xz()
		var dx_hp := pos.x - hq_xz.x
		var dz_hp := pos.z - hq_xz.y
		hit_poliment = (dx_hp * dx_hp + dz_hp * dz_hp) <= (POLIMENT_AESA_RANGE_M * POLIMENT_AESA_RANGE_M)
	var su1_r := _get_su30_radar_range_m(0)
	var hit_su1 := false
	if su1_r > 1.0:
		var s1_xz := _get_su30_xz(0)
		var dx_s1 := pos.x - s1_xz.x
		var dz_s1 := pos.z - s1_xz.y
		hit_su1 = (dx_s1 * dx_s1 + dz_s1 * dz_s1) <= (su1_r * su1_r)
	var su2_r := _get_su30_radar_range_m(1)
	var hit_su2 := false
	if su2_r > 1.0:
		var s2_xz := _get_su30_xz(1)
		var dx_s2 := pos.x - s2_xz.x
		var dz_s2 := pos.z - s2_xz.y
		hit_su2 = (dx_s2 * dx_s2 + dz_s2 * dz_s2) <= (su2_r * su2_r)
	var hit_rig_radar := false
	if scenario_type == TRACK_RIG_INTRUDER:
		var dx_rr := pos.x - OIL_RIG_XZ.x
		var dz_rr := pos.z - OIL_RIG_XZ.y
		hit_rig_radar = (dx_rr * dx_rr + dz_rr * dz_rr) <= (OIL_RIG_RADAR_RANGE_M * OIL_RIG_RADAR_RANGE_M)
	var detected_now := force_detect_now or hit_aewc or hit_poliment or hit_su1 or hit_su2 or hit_ground or hit_rig_radar

	var det_src := "CẢNH GIỚI ADIZ"
	if hit_rig_radar and not hit_ground:
		det_src = "RADAR GIÀN ĐẠI HÙNG-TS"
	elif hit_su1 and not hit_ground and not (hit_aewc and rng_m > su1_r):
		det_src = "SU-30MK2 8581 (BARS N011M)"
	elif hit_su2 and not hit_ground and not (hit_aewc and rng_m > su2_r):
		det_src = "SU-30MK2 8582 (BARS N011M)"
	elif hit_poliment and not hit_ground and not (hit_aewc and rng_m > POLIMENT_AESA_RANGE_M):
		det_src = "HQ-179 5P-20K POLIMENT AESA"
	elif hit_aewc:
		det_src = "C-295 AEW&C 8904 (260m)"
	elif hit_ground:
		det_src = "RADAR ĐẢO TRƯỜNG SA"
	elif hit_su1:
		det_src = "SU-30MK2 8581 (BARS N011M)"
	elif hit_su2:
		det_src = "SU-30MK2 8582 (BARS N011M)"
	elif hit_poliment:
		det_src = "HQ-179 5P-20K POLIMENT AESA"

	slot["active"] = true
	slot["detected"] = detected_now
	slot["id"] = tid
	slot["callsign"] = callsign
	slot["type"] = scenario_type
	slot["domain"] = domain
	slot["iff"] = IFF_UNKNOWN
	slot["stage"] = STAGE_DETECTED
	slot["detected_by"] = det_src
	slot["classified_by"] = ""
	slot["pos"] = pos
	slot["vel"] = vel
	slot["heading_deg"] = hdg_deg
	var spawn_spd := vel.length()
	slot["speed_mps"] = spawn_spd
	slot["speed_kmh"] = spawn_spd * GameState.MPS_TO_KMH
	slot["alt_m"] = maxf(pos.y, 0.0)
	slot["range_m"] = rng_m
	slot["bearing_deg"] = brg_deg
	slot["age_s"] = 0.0
	slot["ttl_s"] = ttl
	slot["auto_relay_t"] = 0.0
	slot["packet_id"] = ""
	slot["assigned_action"] = ""
	slot["uav_tagged"] = false
	slot["threat_level"] = 2 if (scenario_type == TRACK_BOGEY_AIR or scenario_type == TRACK_RIG_INTRUDER) else 1
	slot["retreating"] = false

	if detected_now:
		_on_track_newly_detected(slot, announce_detect)
		if scenario_type == TRACK_RIG_INTRUDER and (not bool(_latest_hq_packet["has_packet"]) or bool(_latest_hq_packet["resolved"])):
			_auto_relay_track_to_hq(tid)
	return slot


func _on_track_newly_detected(tr: Dictionary, announce: bool = true) -> void:
	track_detected.emit(tr)
	var t_type := str(tr["type"])
	var det_by := str(tr["detected_by"])
	var rng_i := roundi(float(tr["range_m"]))
	var brg_i := roundi(float(tr["bearing_deg"]))
	var cs := str(tr["callsign"])
	var in_c4isr_room := (
		_interior_mgr != null
		and bool(_interior_mgr.get("is_inside_interior"))
		and str(_interior_mgr.get("current_building_id")) in ["aewc_bunker", "hq_command", "radar_ops", "commander_office", "oil_gas_hq"]
	)
	if announce and (in_c4isr_room or t_type == TRACK_RIG_INTRUDER):
		if t_type == TRACK_BOGEY_AIR:
			c4isr_announced.emit("[C4ISR · %s] Phát hiện sớm mục tiêu bay ADIZ %s (%dm · %03d°)! Đang chờ Hầm P5 phân loại & truyền về HQ." % [det_by, cs, rng_i, brg_i])
		elif t_type == TRACK_CIVIL_UNID:
			c4isr_announced.emit("[C4ISR · %s] Chuyến bay quá cảnh chưa khai báo IFF %s (%dm) -> Cần ATC / Hầm P5 xác minh dân sự!" % [det_by, cs, rng_i])
		elif t_type == TRACK_RIG_INTRUDER:
			c4isr_announced.emit("[C4ISR · %s] CẢNH BÁO GIÀN ĐẠI HÙNG-TS! Tàu lạ %s áp sát vùng an toàn 500m giàn khoan! Mở Tablet -> Chỉ Huy cử CSB 8002 hoặc HQ-179!" % [det_by, cs])
		else:
			c4isr_announced.emit("[C4ISR · %s] Phát hiện tàu vỏ sắt lạ %s ngoài khơi (%dm · %03d°)! Có thể trinh sát UAV-01 [T] hoặc bàn giao CSB 8002 / Bastion-P." % [det_by, cs, rng_i, brg_i])


func _auto_relay_track_to_hq(track_id: String) -> void:
	var tr := _find_track_by_id(track_id)
	if tr.is_empty():
		return
	var t_type := str(tr["type"])
	if str(tr["iff"]) == IFF_UNKNOWN and t_type != TRACK_CIVIL_UNID:
		tr["iff"] = IFF_HOSTILE
		tr["threat_level"] = 2
		tr["classified_by"] = "TRỰC BAN HẦM P5 (TỰ ĐỘNG)"
		track_classified.emit(track_id, IFF_HOSTILE)

	_packet_seq += 1
	_hq_packets_sent += 1
	var pkt_id := "PKT-%04d" % _packet_seq
	var clock_s := _get_clock_str()
	tr["packet_id"] = pkt_id
	tr["stage"] = STAGE_TRANSMITTED
	tr["auto_relay_t"] = 0.0

	_write_hq_packet_in_place(pkt_id, clock_s, tr, true)
	_hq_banner_timer = 180.0
	_play_radar_chime()
	var emit_pkt := _latest_hq_packet.duplicate(false)
	hq_intel_received.emit(emit_pkt)
	track_updated.emit(tr)


func _write_hq_packet_in_place(pkt_id: String, clock_s: String, tr: Dictionary, auto_relayed: bool) -> void:
	var cs := str(tr["callsign"])
	var iff_s := str(tr["iff"])
	var rng_i := roundi(float(tr["range_m"]))
	var brg_i := roundi(float(tr["bearing_deg"]))
	var alt_i := roundi(float(tr["alt_m"]))
	var spd_kmh_i := roundi(float(tr["speed_kmh"]))
	var det_by := str(tr["detected_by"])
	var summary := "%s | %s (%s) | Cự ly %dm · Hướng %03d° · Cao %dm · %d km/h | Nguồn: %s" % [
		pkt_id, cs, _iff_label_vi(iff_s), rng_i, brg_i, alt_i, spd_kmh_i, det_by
	]
	_latest_hq_packet["has_packet"] = true
	_latest_hq_packet["packet_id"] = pkt_id
	_latest_hq_packet["time_str"] = clock_s
	_latest_hq_packet["track_id"] = str(tr["id"])
	_latest_hq_packet["callsign"] = cs
	_latest_hq_packet["type"] = str(tr["type"])
	_latest_hq_packet["domain"] = str(tr["domain"])
	_latest_hq_packet["iff"] = iff_s
	_latest_hq_packet["stage"] = str(tr["stage"])
	_latest_hq_packet["detected_by"] = det_by
	_latest_hq_packet["pos"] = tr["pos"]
	_latest_hq_packet["alt_m"] = float(tr["alt_m"])
	_latest_hq_packet["speed_kmh"] = float(tr["speed_kmh"])
	_latest_hq_packet["heading_deg"] = float(tr["heading_deg"])
	_latest_hq_packet["range_m"] = float(tr["range_m"])
	_latest_hq_packet["bearing_deg"] = float(tr["bearing_deg"])
	_latest_hq_packet["summary_vi"] = summary
	_latest_hq_packet["assigned_action"] = str(tr["assigned_action"])
	_latest_hq_packet["auto_relayed"] = auto_relayed
	_latest_hq_packet["uav_tagged"] = bool(tr["uav_tagged"])
	_latest_hq_packet["resolved"] = false


func _on_missile_impacted(system_type: String, hit_target: bool, impact_pos: Vector3, _summary: String) -> void:
	if not hit_target:
		return
	var impact_tid := ""
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("get_last_impact_target_id"):
		impact_tid = str(_missile_sim_ref.call("get_last_impact_target_id"))
	# LiveFireExerciseDirector owns HP, BDA scoring, and track retirement for all "EX-*" exercise targets.
	if impact_tid.begins_with("EX-"):
		return

	var sys := system_type.strip_edges().to_lower()
	var is_ship_vls := (sys == "oniks" or sys == "kalibr" or sys == "klub_s" or sys == "9m96e2" or sys == "9m96d")

	if not is_ship_vls:
		if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("is_last_impact_c4isr_target"):
			if not bool(_missile_sim_ref.call("is_last_impact_c4isr_target", sys)):
				return
		var target_action := "handoff_s400" if sys == "s400" else "handoff_bastion"
		for i: int in range(_track_pool.size()):
			var tr: Dictionary = _track_pool[i]
			if not bool(tr["active"]) or bool(tr["is_exercise"]):
				continue
			if str(tr["assigned_action"]) == target_action:
				var cs := str(tr["callsign"])
				_retire_track_cleanly(tr, true)
				_refresh_c4isr_snapshot(0.0)
				if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("mark_c4isr_impact_announced"):
					_missile_sim_ref.call("mark_c4isr_impact_announced")
				if sys == "s400":
					c4isr_announced.emit("[S-400 · C4ISR] ĐÁNH CHẶN THÀNH CÔNG! 48N6E3 hạ gục %s ở độ cao %.0fm -> Khôi phục vùng trời Trường Sa an toàn!" % [cs, maxf(impact_pos.y, 0.0)])
				else:
					c4isr_announced.emit("[BASTION-P · C4ISR] TRÚNG ĐÍCH! P-800 Oniks tiêu diệt %s (cột nước 32m) -> Khôi phục vùng biển Trường Sa an toàn!" % cs)
				break
		return

	# Ship VLS kill credit (HQ-179 Oniks / Kalibr-NK / Klub-S / 9M96E2 / 9M96D)
	var is_air_msl := (sys == "9m96e2" or sys == "9m96d")
	var want_domain := "AIR" if is_air_msl else "SEA"
	var pref_action := "handoff_hq179_sam" if is_air_msl else "handoff_hq179_ssm"
	var alt_action := "handoff_s400" if is_air_msl else "handoff_bastion"

	var matched_idx := -1
	var best_score := -1
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]) or bool(tr["retreating"]) or bool(tr["is_exercise"]):
			continue
		if str(tr["domain"]) != want_domain:
			continue
		if str(tr["iff"]) == IFF_CIVIL_SAFE:
			continue
		var tp: Vector3 = tr["pos"] as Vector3
		var d := tp.distance_to(impact_pos) if is_air_msl else Vector2(tp.x - impact_pos.x, tp.z - impact_pos.z).length()
		var sc := -1
		if not impact_tid.is_empty() and str(tr["id"]) == impact_tid:
			sc = 1000
		elif str(tr["assigned_action"]) == pref_action and d <= 360.0:
			sc = 600 - mini(int(d), 360)
		elif str(tr["assigned_action"]) == alt_action and d <= 220.0:
			sc = 400 - mini(int(d), 220)
		elif d <= 185.0:
			sc = 250 - mini(int(d), 185)
		if sc > best_score:
			best_score = sc
			matched_idx = i

	if matched_idx >= 0:
		var mtr: Dictionary = _track_pool[matched_idx]
		var cs := str(mtr["callsign"])
		_retire_track_cleanly(mtr, true)
		_refresh_c4isr_snapshot(0.0)
		if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("mark_c4isr_impact_announced"):
			_missile_sim_ref.call("mark_c4isr_impact_announced")
		if is_air_msl:
			var sam_lbl := "9M96D" if sys == "9m96d" else "9M96E2"
			c4isr_announced.emit("[HQ-179 REDUT · C4ISR] ĐÁNH CHẶN THÀNH CÔNG! Tên lửa %s hạ gục %s ở độ cao %.0fm -> Khôi phục vùng trời Trường Sa an toàn!" % [sam_lbl, cs, maxf(impact_pos.y, 0.0)])
		elif sys == "klub_s":
			c4isr_announced.emit("[KILO 636 KLUB-S · C4ISR] TRÚNG ĐÍCH! Kilo 636 Klub-S tiêu diệt %s (cột nước 32m) -> Khôi phục vùng biển Trường Sa an toàn!" % cs)
		elif sys == "kalibr":
			c4isr_announced.emit("[HQ-179 UKSK · C4ISR] TRÚNG ĐÍCH! Kalibr-NK tiêu diệt %s -> Khôi phục vùng biển Trường Sa an toàn!" % cs)
		else:
			c4isr_announced.emit("[HQ-179 UKSK · C4ISR] TRÚNG ĐÍCH! P-800 Oniks tiêu diệt %s (cột nước 32m) -> Khôi phục vùng biển Trường Sa an toàn!" % cs)


func _retire_track_cleanly(tr: Dictionary, neutralized: bool) -> void:
	var tid := str(tr["id"])
	var cs := str(tr["callsign"])
	var assigned_act := str(tr["assigned_action"])
	if not neutralized and _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if assigned_act == "handoff_s400" and _missile_sim_ref.has_method("despawn_c4isr_air_target"):
			_missile_sim_ref.call("despawn_c4isr_air_target")
		elif assigned_act == "handoff_bastion" and _missile_sim_ref.has_method("despawn_c4isr_sea_target"):
			_missile_sim_ref.call("despawn_c4isr_sea_target")
	if bool(_latest_hq_packet["has_packet"]) and str(_latest_hq_packet["track_id"]) == tid:
		if not bool(_latest_hq_packet["resolved"]):
			_latest_hq_packet["resolved"] = true
			if neutralized or bool(tr["retreating"]):
				_latest_hq_packet["stage"] = STAGE_ASSIGNED
				_latest_hq_packet["iff"] = IFF_FRIENDLY
				_latest_hq_packet["summary_vi"] = "%s | %s ĐÃ XỬ LÝ AN TOÀN!" % [str(_latest_hq_packet["packet_id"]), cs]
			else:
				_latest_hq_packet["iff"] = IFF_CIVIL_SAFE
				_latest_hq_packet["summary_vi"] = "%s | %s đã rời khỏi vùng cảnh giới." % [str(_latest_hq_packet["packet_id"]), cs]
	_clear_track_slot(tr)
	if _count_active_tracks() == 0:
		_hq_banner_timer = minf(_hq_banner_timer, 12.0)


func _clear_prior_assigned_action(action_name: String, keep_track_id: String) -> void:
	for i: int in range(_track_pool.size()):
		var other: Dictionary = _track_pool[i]
		if not bool(other["active"]) or str(other["id"]) == keep_track_id:
			continue
		if str(other["assigned_action"]) == action_name:
			other["assigned_action"] = ""
			if str(other["stage"]) == STAGE_ASSIGNED:
				other["stage"] = STAGE_TRANSMITTED if not str(other["packet_id"]).is_empty() else STAGE_CLASSIFIED


func _acquire_free_track_slot(prefer_non_exercise: bool = true) -> Dictionary:
	for i: int in range(_track_pool.size()):
		if not bool(_track_pool[i]["active"]):
			return _track_pool[i]
	# Recycle oldest non-exercise track first so up to 14 exercise tracks are never evicted
	var oldest_idx := -1
	var max_age := -1.0
	if prefer_non_exercise:
		for i: int in range(_track_pool.size()):
			if bool(_track_pool[i]["is_exercise"]):
				continue
			var a := float(_track_pool[i]["age_s"])
			if a > max_age:
				max_age = a
				oldest_idx = i
	if oldest_idx < 0:
		oldest_idx = 0
		max_age = -1.0
		for i: int in range(_track_pool.size()):
			var a2 := float(_track_pool[i]["age_s"])
			if a2 > max_age:
				max_age = a2
				oldest_idx = i
	_retire_track_cleanly(_track_pool[oldest_idx], false)
	return _track_pool[oldest_idx]


func _count_active_tracks() -> int:
	var cnt := 0
	for i: int in range(_track_pool.size()):
		if bool(_track_pool[i]["active"]):
			cnt += 1
	return cnt


func _count_active_non_retreating_tracks() -> int:
	var cnt := 0
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and not bool(tr["retreating"]):
			cnt += 1
	return cnt


func _find_track_by_id(track_id: String) -> Dictionary:
	if track_id.is_empty():
		return {}
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and str(tr["id"]) == track_id:
			return tr
	return {}


func _find_best_track_for_type(track_type: String) -> Dictionary:
	var best: Dictionary = {}
	var best_rng := INF
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if bool(tr["active"]) and bool(tr["detected"]) and not bool(tr["retreating"]) and str(tr["type"]) == track_type:
			var r := float(tr["range_m"])
			if r < best_rng:
				best_rng = r
				best = tr
	return best


func _find_best_track_for_domain(domain: String, include_civil_safe: bool) -> Dictionary:
	var best: Dictionary = {}
	var best_prio := -1
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]) or not bool(tr["detected"]) or bool(tr["retreating"]):
			continue
		if str(tr["domain"]) != domain:
			continue
		if not include_civil_safe and str(tr["iff"]) == IFF_CIVIL_SAFE:
			continue
		var prio := int(tr["threat_level"]) * 10 + (5 if str(tr["stage"]) != STAGE_ASSIGNED else 0)
		if prio > best_prio:
			best_prio = prio
			best = tr
	return best


func _resolve_target_track(track_id: String, prefer_unclassified: bool) -> Dictionary:
	if not track_id.is_empty():
		var exact := _find_track_by_id(track_id)
		if not exact.is_empty() and not bool(exact["retreating"]):
			return exact
	var best: Dictionary = {}
	var best_score := -1
	for i: int in range(_track_pool.size()):
		var tr: Dictionary = _track_pool[i]
		if not bool(tr["active"]) or not bool(tr["detected"]) or bool(tr["retreating"]):
			continue
		var score := int(tr["threat_level"]) * 10
		var stg := str(tr["stage"])
		if prefer_unclassified and stg == STAGE_DETECTED:
			score += 50
		elif stg == STAGE_CLASSIFIED:
			score += 30
		elif stg == STAGE_DETECTED:
			score += 20
		elif stg == STAGE_TRANSMITTED:
			score += 10
		if score > best_score:
			best_score = score
			best = tr
	return best


func _poll_friendly_units_in_place() -> void:
	# 0: C-295M 8901
	_update_air_unit_from_node(_friendly_units[0], _c295_transport_ref, Vector3(90.0, 2.585, -296.0))
	# 1: C-295 AEW&C 8904
	_update_air_unit_from_node(_friendly_units[1], _c295_aewc_ref, Vector3(142.0, 2.585, -296.0))
	# 2: CASA-212
	if _casa212_ref != null and is_instance_valid(_casa212_ref):
		var c_root: Variant = _casa212_ref.get("_aircraft_root")
		var cpos := (c_root as Node3D).global_position if (c_root is Node3D and is_instance_valid(c_root)) else (_casa212_ref as Node3D).global_position
		_friendly_units[2]["pos"] = cpos
		_friendly_units[2]["alt_m"] = maxf(cpos.y - 2.6, 0.0)
		var c_kmh := 0.0
		if _casa212_ref.has_method("get_airspeed_kmh"):
			c_kmh = maxf(float(_casa212_ref.call("get_airspeed_kmh")), 0.0)
		elif _casa212_ref.has_method("get_airspeed_knots"):
			c_kmh = maxf(float(_casa212_ref.call("get_airspeed_knots")), 0.0) * KNOTS_TO_KMH
		_friendly_units[2]["speed_kmh"] = c_kmh
		_friendly_units[2]["knots"] = c_kmh / KNOTS_TO_KMH
		_friendly_units[2]["active"] = cpos.y > 8.0
	# 3: UAV-01 (zero-alloc in-place fill!)
	if _airfield_uav_ref != null and is_instance_valid(_airfield_uav_ref):
		if _airfield_uav_ref.has_method("fill_uav01_c4isr_unit"):
			_airfield_uav_ref.call("fill_uav01_c4isr_unit", _friendly_units[3])
			var u_kts := maxf(float(_friendly_units[3].get("knots", 0.0)), 0.0)
			_friendly_units[3]["speed_kmh"] = u_kts * KNOTS_TO_KMH
		elif _airfield_uav_ref.has_method("get_uav01_telemetry"):
			var ut_v: Variant = _airfield_uav_ref.call("get_uav01_telemetry")
			if ut_v is Dictionary:
				var ut := ut_v as Dictionary
				var u_kmh := maxf(float(ut.get("speed_kmh", 0.0)), 0.0)
				_friendly_units[3]["pos"] = ut.get("pos", Vector3(-116.0, 2.52, -274.5)) as Vector3
				_friendly_units[3]["alt_m"] = float(ut.get("altitude_m", 0.0))
				_friendly_units[3]["speed_kmh"] = u_kmh
				_friendly_units[3]["knots"] = u_kmh / KNOTS_TO_KMH
				_friendly_units[3]["active"] = bool(ut.get("active", false))
				_friendly_units[3]["status"] = str(ut.get("mode", "STANDBY"))
	# 4: EC-225 (supports Pad 0 Truong Sa, Pad 1 DK1/15 & Pad 2 Oil Rig Dai Hung-TS!)
	if _ec225_ref != null and is_instance_valid(_ec225_ref) and _ec225_ref is Node3D:
		var ep := (_ec225_ref as Node3D).global_position
		var ec_pad_v: Variant = _ec225_ref.get("_current_pad")
		var ec_pad_i := int(ec_pad_v) if ec_pad_v != null else -1
		var ec_mode_v: Variant = _ec225_ref.get("_flight_mode")
		var ec_on_rig := (ec_pad_i == 2 or ep.z > 2000.0)
		var ec_on_dk1 := (not ec_on_rig) and (ec_pad_i == 1 or ep.z > 600.0)
		var ec_ground_y := 24.50 if ec_on_rig else (17.50 if ec_on_dk1 else 2.66)
		var ec_air := (int(ec_mode_v) != 0) if ec_mode_v != null else (ep.y > ec_ground_y + 4.0)
		var ec_spd_mps := maxf(float(_ec225_ref.get("_cur_speed_mps")), 0.0)
		var ec_kmh := ec_spd_mps * GameState.MPS_TO_KMH
		_friendly_units[4]["pos"] = ep
		_friendly_units[4]["alt_m"] = maxf(ep.y - ec_ground_y, 0.0) if ec_air else 0.0
		_friendly_units[4]["speed_kmh"] = ec_kmh
		_friendly_units[4]["knots"] = ec_kmh / KNOTS_TO_KMH
		_friendly_units[4]["active"] = ec_air
		if ec_air:
			_friendly_units[4]["status"] = "GIÀN ĐẠI HÙNG-TS" if ep.z > 2000.0 else ("DK1/15" if ep.z > 600.0 else "BAY")
		elif ec_on_rig:
			_friendly_units[4]["status"] = "GIÀN ĐẠI HÙNG-TS"
		elif ec_on_dk1:
			_friendly_units[4]["status"] = "DK1/15"
		else:
			_friendly_units[4]["status"] = "TRƯỜNG SA"
	# 5: VN-8618 (Truong Sa / DK1/15 / Oil Rig Dai Hung-TS resupply & crew rotation helicopter)
	if _dk1_heli_ref != null and is_instance_valid(_dk1_heli_ref) and _dk1_heli_ref is Node3D:
		var vp := (_dk1_heli_ref as Node3D).global_position
		var vn_on_rig := vp.z > 2000.0
		var vn_on_dk1 := (not vn_on_rig) and vp.z > 600.0
		var vn_ground_y := 24.50 if vn_on_rig else (17.50 if vn_on_dk1 else 2.66)
		var vn_air := bool(_dk1_heli_ref.call("is_airborne")) if _dk1_heli_ref.has_method("is_airborne") else (vp.y > vn_ground_y + 4.0)
		var vn_kmh := 0.0
		if _dk1_heli_ref.has_method("get_airspeed_kmh"):
			vn_kmh = maxf(float(_dk1_heli_ref.call("get_airspeed_kmh")), 0.0)
		elif _dk1_heli_ref.has_method("get_airspeed_knots"):
			vn_kmh = maxf(float(_dk1_heli_ref.call("get_airspeed_knots")), 0.0) * KNOTS_TO_KMH
		_friendly_units[5]["pos"] = vp
		_friendly_units[5]["alt_m"] = maxf(vp.y - vn_ground_y, 0.0) if vn_air else 0.0
		_friendly_units[5]["speed_kmh"] = vn_kmh
		_friendly_units[5]["knots"] = vn_kmh / KNOTS_TO_KMH
		_friendly_units[5]["active"] = vn_air
		if vn_on_rig:
			_friendly_units[5]["status"] = "GIÀN ĐẠI HÙNG-TS"
		elif vn_on_dk1:
			_friendly_units[5]["status"] = "DK1/15"
		elif vn_air:
			_friendly_units[5]["status"] = "BAY TIẾP TẾ"
		else:
			_friendly_units[5]["status"] = "TRƯỜNG SA"
	# 6: CSB 8002
	if _csb8002_ref != null and is_instance_valid(_csb8002_ref) and _csb8002_ref is Node3D:
		var gp := (_csb8002_ref as Node3D).global_position
		_friendly_units[6]["pos"] = Vector3(gp.x, 0.0, gp.z)
		_friendly_units[6]["active"] = true
	# 7: Kilo 636 HQ-182
	if _ssn189_ref != null and is_instance_valid(_ssn189_ref) and _ssn189_ref is Node3D:
		var sp := (_ssn189_ref as Node3D).global_position
		_friendly_units[7]["pos"] = Vector3(sp.x, sp.y, sp.z)
		_friendly_units[7]["active"] = true
	elif _game_state != null and _game_state.get("sub_pos") is Vector2:
		var s2 := _game_state.get("sub_pos") as Vector2
		_friendly_units[7]["pos"] = Vector3(s2.x, 0.0, s2.y)
		_friendly_units[7]["active"] = true
	# 8 & 10: HQ-571 & Molniya 375 (Floating Drydock 01, zero-alloc direct getter!)
	if _surface_fleet_ref != null and is_instance_valid(_surface_fleet_ref):
		if _surface_fleet_ref.has_method("get_hq561_pos_xz"):
			var p571 := _surface_fleet_ref.call("get_hq561_pos_xz") as Vector2
			_friendly_units[8]["pos"] = Vector3(p571.x, 0.0, p571.y)
			_friendly_units[8]["active"] = true
			_friendly_units[10]["active"] = true
		elif _surface_fleet_ref.has_method("get_fleet_world_positions"):
			var fp_v: Variant = _surface_fleet_ref.call("get_fleet_world_positions")
			if fp_v is Dictionary:
				var fp := fp_v as Dictionary
				if fp.has("hq561") and fp["hq561"] is Vector2:
					var p571_fb := fp["hq561"] as Vector2
					_friendly_units[8]["pos"] = Vector3(p571_fb.x, 0.0, p571_fb.y)
					_friendly_units[8]["active"] = true
				if fp.has("hq375") and fp["hq375"] is Vector2:
					var p375 := fp["hq375"] as Vector2
					_friendly_units[10]["pos"] = Vector3(p375.x, 0.0, p375.y)
					_friendly_units[10]["active"] = true
	# 9: CSB 8005 Damen OPV 1800 (live world node tracked via group "csb8005_vessel")
	if (_csb8005_ref == null or not is_instance_valid(_csb8005_ref)) and is_inside_tree():
		var c5_tree := get_tree()
		if c5_tree != null:
			_csb8005_ref = c5_tree.get_first_node_in_group("csb8005_vessel")
	if _csb8005_ref != null and is_instance_valid(_csb8005_ref) and _csb8005_ref is Node3D:
		var c5_node := _csb8005_ref as Node3D
		var c5p := c5_node.global_position
		var c5fwd := -c5_node.global_transform.basis.z
		var c5_hdg := fposmod(rad_to_deg(atan2(c5fwd.x, -c5fwd.z)), 360.0)
		var c5_spd_mps := absf(float(_csb8005_ref.get("_speed_mps")))
		var c5_kmh := c5_spd_mps * GameState.MPS_TO_KMH
		_friendly_units[9]["pos"] = Vector3(c5p.x, 0.0, c5p.z)
		_friendly_units[9]["heading_deg"] = c5_hdg
		_friendly_units[9]["alt_m"] = 0.0
		_friendly_units[9]["speed_kmh"] = c5_kmh
		_friendly_units[9]["knots"] = c5_kmh / KNOTS_TO_KMH
		_friendly_units[9]["active"] = true
		_friendly_units[9]["status"] = str(_csb8005_ref.call("get_vessel_state_label")) if _csb8005_ref.has_method("get_vessel_state_label") else "OPV 1800"
	# 11: HQ-179 Đinh Tiên Hoàng (Project 22350 Guided-Missile Frigate + 5P-20K Poliment AESA!)
	if _friendly_units.size() > 11:
		if _hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref is Node3D:
			var h_node := _hq179_ref as Node3D
			var hp := h_node.global_position
			var hfwd := -h_node.global_transform.basis.z
			var h_hdg := fposmod(rad_to_deg(atan2(hfwd.x, -hfwd.z)), 360.0)
			_friendly_units[11]["pos"] = Vector3(hp.x, 0.0, hp.z)
			_friendly_units[11]["heading_deg"] = h_hdg
			_friendly_units[11]["alt_m"] = 0.0
			_friendly_units[11]["active"] = true
			var h_kts := 0.0
			var h_kmh := 0.0
			var h_st := "Poliment AESA 3.6km"
			if _hq179_ref.has_method("get_vessel_telemetry_dict"):
				var ht_v: Variant = _hq179_ref.call("get_vessel_telemetry_dict")
				if ht_v is Dictionary:
					var ht := ht_v as Dictionary
					if ht.has("speed_kmh"):
						h_kmh = maxf(float(ht["speed_kmh"]), 0.0)
						h_kts = h_kmh / KNOTS_TO_KMH
					elif ht.has("speed_knots"):
						h_kts = maxf(float(ht["speed_knots"]), 0.0)
						h_kmh = h_kts * KNOTS_TO_KMH
					elif ht.has("knots"):
						h_kts = maxf(float(ht["knots"]), 0.0)
						h_kmh = h_kts * KNOTS_TO_KMH
					elif ht.has("speed_kt"):
						h_kts = maxf(float(ht["speed_kt"]), 0.0)
						h_kmh = h_kts * KNOTS_TO_KMH
					var ap_m := str(ht.get("autopilot_mode", ""))
					if not ap_m.is_empty() and ap_m != "manual" and ap_m != "none":
						h_st = "Poliment AESA · " + ap_m
			_friendly_units[11]["knots"] = h_kts
			_friendly_units[11]["speed_kmh"] = h_kmh
			_friendly_units[11]["status"] = h_st
		else:
			_friendly_units[11]["active"] = false
			_friendly_units[11]["knots"] = 0.0
			_friendly_units[11]["speed_kmh"] = 0.0
			_friendly_units[11]["status"] = "Chưa biên chế"
	# 12: Ka-27PL Săn Ngầm (HQ-179 Shipborne ASW Helicopter)
	if _friendly_units.size() > 12:
		if _ka27pl_ref != null and is_instance_valid(_ka27pl_ref) and _ka27pl_ref is Node3D:
			var k_node := _ka27pl_ref as Node3D
			var kp := k_node.global_position
			var kfwd := -k_node.global_transform.basis.z
			var k_hdg := fposmod(rad_to_deg(atan2(kfwd.x, -kfwd.z)), 360.0)
			var k_state := str(_ka27pl_ref.call("get_state")) if _ka27pl_ref.has_method("get_state") else ("asw_patrol" if kp.y > 10.0 else "hangar_stowed")
			var k_air := false
			if _ka27pl_ref.has_method("is_airborne"):
				k_air = bool(_ka27pl_ref.call("is_airborne"))
			else:
				k_air = (
					k_state != "hangar_stowed"
					and k_state != "stowed"
					and k_state != "deck_parked"
					and k_state != "deck_spotted_ready"
					and k_state != "taxi_out_to_pad"
					and k_state != "taxi_in_to_hangar"
					and k_state != "spool_up"
				) and (
					kp.y > 7.5
					or k_state == "takeoff"
					or k_state == "asw_patrol"
					or k_state == "dipping_sonar"
					or k_state == "torpedo_drop"
					or k_state == "landing_approach"
					or k_state == "landing_descend"
					or k_state == "landing"
				)
			var k_status := str(_ka27pl_ref.call("get_status_label")) if _ka27pl_ref.has_method("get_status_label") else ("Đậu Sân Đáp H" if k_state == "deck_spotted_ready" else ("Trong hầm chứa" if not k_air else k_state))
			var k_vel_v: Variant = _ka27pl_ref.get("_vel")
			var k_kmh := ((k_vel_v as Vector3).length() * GameState.MPS_TO_KMH) if (k_air and k_vel_v is Vector3) else 0.0
			_friendly_units[12]["pos"] = kp
			_friendly_units[12]["heading_deg"] = k_hdg
			_friendly_units[12]["alt_m"] = maxf(kp.y, 0.0) if k_air else 0.0
			_friendly_units[12]["speed_kmh"] = k_kmh
			_friendly_units[12]["knots"] = k_kmh / KNOTS_TO_KMH
			_friendly_units[12]["active"] = k_air
			_friendly_units[12]["status"] = k_status
			_friendly_units[12]["sortie_state"] = k_state
		elif _hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref is Node3D:
			var hp2 := (_hq179_ref as Node3D).global_position
			_friendly_units[12]["pos"] = Vector3(hp2.x, 5.44, hp2.z)
			_friendly_units[12]["alt_m"] = 0.0
			_friendly_units[12]["speed_kmh"] = 0.0
			_friendly_units[12]["knots"] = 0.0
			_friendly_units[12]["active"] = false
			_friendly_units[12]["status"] = "Trong hầm chứa"
			_friendly_units[12]["sortie_state"] = "hangar_stowed"
		else:
			_friendly_units[12]["active"] = false
			_friendly_units[12]["alt_m"] = 0.0
			_friendly_units[12]["speed_kmh"] = 0.0
			_friendly_units[12]["knots"] = 0.0
			_friendly_units[12]["status"] = "Trong hầm chứa"
			_friendly_units[12]["sortie_state"] = "hangar_stowed"
	# 13 & 14: Su-30MK2 8581 & 8582 QRA Fighter Pair (Bars N011M 4,000m mobile airborne radar!)
	if _friendly_units.size() > 13:
		_update_su30_unit_slot(_friendly_units[13], _get_su30_jet(0), SU30_1_BAY_POS, SU30_1_DEFAULT_HDG, "Trực QRA Sân Đỗ F1")
	if _friendly_units.size() > 14:
		_update_su30_unit_slot(_friendly_units[14], _get_su30_jet(1), SU30_2_BAY_POS, SU30_2_DEFAULT_HDG, "Trực QRA Sân Đỗ F2")


func _update_su30_unit_slot(unit_slot: Dictionary, jet: Node, bay_pos: Vector3, default_hdg: float, default_status: String) -> void:
	if jet == null or not is_instance_valid(jet):
		unit_slot["pos"] = bay_pos
		unit_slot["heading_deg"] = default_hdg
		unit_slot["alt_m"] = 0.0
		unit_slot["knots"] = 0.0
		unit_slot["speed_kmh"] = 0.0
		unit_slot["active"] = false
		unit_slot["status"] = default_status
		return
	var pos := bay_pos
	if jet.has_method("get_aircraft_world_pos"):
		var pv: Variant = jet.call("get_aircraft_world_pos")
		if pv is Vector3:
			pos = pv as Vector3
	elif jet is Node3D:
		pos = (jet as Node3D).global_position
	var hdg_deg := default_hdg
	if jet.has_method("get_aircraft_yaw"):
		hdg_deg = fposmod(rad_to_deg(-float(jet.call("get_aircraft_yaw"))), 360.0)
	elif jet is Node3D:
		var jfwd := -(jet as Node3D).global_transform.basis.z
		hdg_deg = fposmod(rad_to_deg(atan2(jfwd.x, -jfwd.z)), 360.0)
	var alt_m := float(jet.call("get_altitude_m")) if jet.has_method("get_altitude_m") else maxf(pos.y - 2.585, 0.0)
	var kmh := 0.0
	if jet.has_method("get_airspeed_kmh"):
		kmh = maxf(float(jet.call("get_airspeed_kmh")), 0.0)
	elif jet.has_method("get_airspeed_knots"):
		kmh = maxf(float(jet.call("get_airspeed_knots")), 0.0) * KNOTS_TO_KMH
	var airborne := bool(jet.call("is_airborne")) if jet.has_method("is_airborne") else (alt_m > 8.0)
	var phase_s := str(jet.call("get_flight_phase")) if jet.has_method("get_flight_phase") else (default_status if not airborne else "BAY QRA")
	unit_slot["pos"] = pos
	unit_slot["heading_deg"] = hdg_deg
	unit_slot["alt_m"] = maxf(alt_m, 0.0)
	unit_slot["speed_kmh"] = kmh
	unit_slot["knots"] = kmh / KNOTS_TO_KMH
	unit_slot["active"] = airborne
	unit_slot["status"] = phase_s if not phase_s.is_empty() else default_status


func _update_air_unit_from_node(unit_slot: Dictionary, node: Node, fallback_pos: Vector3) -> void:
	if node == null or not is_instance_valid(node):
		unit_slot["pos"] = fallback_pos
		unit_slot["alt_m"] = 0.0
		unit_slot["knots"] = 0.0
		unit_slot["speed_kmh"] = 0.0
		unit_slot["active"] = false
		return
	var pos := fallback_pos
	if node.has_method("get_aircraft_world_pos"):
		var pv: Variant = node.call("get_aircraft_world_pos")
		if pv is Vector3:
			pos = pv as Vector3
	elif node is Node3D:
		pos = (node as Node3D).global_position
	var kmh := 0.0
	if node.has_method("get_airspeed_kmh"):
		kmh = maxf(float(node.call("get_airspeed_kmh")), 0.0)
	elif node.has_method("get_airspeed_knots"):
		kmh = maxf(float(node.call("get_airspeed_knots")), 0.0) * KNOTS_TO_KMH
	unit_slot["pos"] = pos
	unit_slot["alt_m"] = maxf(pos.y - 2.6, 0.0)
	unit_slot["speed_kmh"] = kmh
	unit_slot["knots"] = kmh / KNOTS_TO_KMH
	unit_slot["active"] = bool(node.call("is_airborne")) if node.has_method("is_airborne") else (pos.y > 10.0)
	if node.has_method("get_flight_phase"):
		unit_slot["status"] = str(node.call("get_flight_phase"))


func _poll_defense_status_in_place() -> void:
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if _missile_sim_ref.has_method("fill_c4isr_defense_status"):
			_missile_sim_ref.fill_c4isr_defense_status(_defense_status, _active_missiles_pos)
		else:
			_active_missiles_pos.clear()
			_defense_status["elev_s400_nw"] = _missile_sim_ref.get_site_elevation_deg("s400_nw")
			_defense_status["elev_s400_ne"] = _missile_sim_ref.get_site_elevation_deg("s400_ne")
			_defense_status["elev_bastion"] = _missile_sim_ref.get_site_elevation_deg("bastion_se")
			_defense_status["ammo_s400_nw"] = _missile_sim_ref.get_site_ammo("s400_nw")
			_defense_status["ammo_s400_ne"] = _missile_sim_ref.get_site_ammo("s400_ne")
			_defense_status["ammo_bastion"] = _missile_sim_ref.get_site_ammo("bastion_se")
			_defense_status["active_missile_count"] = 0
	else:
		_active_missiles_pos.clear()
		_defense_status["active_missile_count"] = 0
	_defense_status["sam_handoff_count"] = _sam_handoff_count
	_defense_status["last_sam_handoff_time"] = _last_sam_handoff_time


func _refresh_csb8002_intercept_course(target_pos: Vector3, callsign: String) -> void:
	if _csb8002_ref == null or not is_instance_valid(_csb8002_ref):
		return
	var dst_xz := Vector2(target_pos.x, target_pos.z)
	if _ocean_phys != null and _ocean_phys.has_method("clamp_marine_destination"):
		dst_xz = _ocean_phys.call("clamp_marine_destination", dst_xz, false) as Vector2
	if _csb8002_ref.has_method("update_gps_intercept_target"):
		var updated := bool(_csb8002_ref.call("update_gps_intercept_target", dst_xz, "Ngăn chặn " + callsign))
		if updated and _game_state != null and bool(_game_state.get("gps_active")):
			_game_state.set("gps_target", Vector3(dst_xz.x, 2.0, dst_xz.y))


func _build_pooled_sea_bogey_visual() -> void:
	# Lightweight 24m steel-hull offshore intruder silhouette (1 DC when active, 0 DC idle, 0 dynamic lights!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_hull := Color(0.24, 0.27, 0.30)
	var c_rust := Color(0.42, 0.22, 0.16)
	var c_deck := Color(0.32, 0.34, 0.36)
	var c_bridge := Color(0.56, 0.58, 0.56)
	var c_warn := Color(0.86, 0.22, 0.14)
	_append_vc_box(st, Vector3(0.0, 0.9, 0.0), Vector3(6.4, 2.8, 22.0), c_hull)
	_append_vc_box(st, Vector3(0.0, 2.35, 0.0), Vector3(6.6, 0.3, 22.4), c_deck)
	_append_vc_box(st, Vector3(0.0, 0.25, 0.0), Vector3(6.5, 0.9, 22.2), c_rust)
	_append_vc_box(st, Vector3(0.0, 2.6, -11.4), Vector3(4.2, 1.8, 3.2), c_hull)
	_append_vc_box(st, Vector3(0.0, 4.1, 3.2), Vector3(5.0, 3.4, 6.8), c_bridge)
	_append_vc_box(st, Vector3(0.0, 5.9, 3.6), Vector3(4.6, 0.4, 6.2), c_deck)
	_append_vc_box(st, Vector3(0.0, 8.2, 2.4), Vector3(0.45, 4.4, 0.45), c_hull)
	_append_vc_box(st, Vector3(0.0, 9.6, 2.4), Vector3(3.4, 0.3, 0.3), c_hull)
	_append_vc_box(st, Vector3(0.0, 10.6, 2.4), Vector3(0.75, 0.75, 0.75), c_warn)
	st.generate_normals()

	_sea_bogey_mat = StandardMaterial3D.new()
	_sea_bogey_mat.vertex_color_use_as_albedo = true
	_sea_bogey_mat.roughness = 0.80
	_sea_bogey_mat.metallic = 0.24
	_sea_bogey_mat.metallic_specular = 0.20

	var mesh := st.commit()
	mesh.surface_set_material(0, _sea_bogey_mat)
	_sea_bogey_meshes.clear()
	for idx: int in range(SEA_BOGEY_POOL_SIZE):
		var mi := MeshInstance3D.new()
		mi.name = "C4ISRSeaBogeyPooled" if idx == 0 else ("C4ISRSeaBogeyPooled_%d" % idx)
		mi.mesh = mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 1
		mi.visible = false
		add_child(mi)
		_sea_bogey_meshes.append(mi)
	_sea_bogey_mi = _sea_bogey_meshes[0] if not _sea_bogey_meshes.is_empty() else null


func _update_pooled_sea_bogey_visual(active: bool, pos: Vector3, heading_deg: float) -> void:
	_update_pooled_sea_bogey_visuals(active, pos, heading_deg, false, Vector3.ZERO, 0.0)


func _update_pooled_sea_bogey_visuals(
	active0: bool, pos0: Vector3, hdg0: float,
	active1: bool, pos1: Vector3, hdg1: float
) -> void:
	if _sea_bogey_meshes.is_empty():
		return
	var hide_indoors := false
	if (
		_interior_mgr != null
		and bool(_interior_mgr.get("is_inside_interior"))
		and not (_interior_mgr.has_method("is_external_uav_pilot_view_active") and bool(_interior_mgr.call("is_external_uav_pilot_view_active")))
	):
		var bid := str(_interior_mgr.get("current_building_id"))
		if bid != "uav_ops" and bid != "bastion_ops" and bid != "s400_ops_nw" and bid != "s400_ops_ne" and bid != "commander_home":
			hide_indoors = true
	_sync_sea_bogey_slot(_sea_bogey_meshes[0], active0 and not hide_indoors, pos0, hdg0)
	if _sea_bogey_meshes.size() > 1:
		_sync_sea_bogey_slot(_sea_bogey_meshes[1], active1 and not hide_indoors, pos1, hdg1)


func _build_pooled_air_bogey_visual() -> void:
	# Lightweight 18m swept-wing intruder / unidentified aircraft silhouette (1 DC per visible slot, 0 DC idle, 0 dynamic lights!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var uv_matte := Vector2(0.25, 0.5)
	var uv_strobe := Vector2(0.75, 0.5)
	var c_body := Color(0.32, 0.36, 0.42)
	var c_belly := Color(0.56, 0.60, 0.65)
	var c_nose := Color(0.22, 0.25, 0.30)
	var c_canopy := Color(0.12, 0.18, 0.26)
	var c_wing := Color(0.38, 0.42, 0.48)
	var c_tail := Color(0.64, 0.24, 0.18)
	var c_nozzle := Color(0.18, 0.19, 0.22)
	var c_strobe := Color(1.0, 0.32, 0.16)

	# Fuselage, tapered radar nose, belly keel, dark canopy & twin aft exhausts (nose along -Z)
	_append_vc_uv_box(st, Vector3(0.0, 0.05, 0.2), Vector3(1.55, 1.25, 13.6), c_body, uv_matte)
	_append_vc_uv_box(st, Vector3(0.0, -0.45, 0.0), Vector3(1.35, 0.38, 12.2), c_belly, uv_matte)
	_append_vc_uv_box(st, Vector3(0.0, 0.0, -8.1), Vector3(1.02, 0.90, 3.2), c_nose, uv_matte)
	_append_vc_uv_box(st, Vector3(0.0, -0.04, -10.3), Vector3(0.46, 0.44, 1.8), c_nose, uv_matte)
	_append_vc_uv_box(st, Vector3(0.0, 0.84, -3.2), Vector3(1.05, 0.66, 3.8), c_canopy, uv_matte)
	_append_vc_uv_box(st, Vector3(-0.62, -0.05, 7.4), Vector3(0.68, 0.66, 1.5), c_nozzle, uv_matte)
	_append_vc_uv_box(st, Vector3(0.62, -0.05, 7.4), Vector3(0.68, 0.66, 1.5), c_nozzle, uv_matte)

	# Genuine swept main wings (left & right swept trapezoids, 14.6m span)
	_append_vc_uv_swept_slab(
		st,
		Vector3(-0.75, 0.0, -2.2), Vector3(-0.75, 0.0, 2.4),
		Vector3(-7.30, 0.0, 2.3), Vector3(-7.30, 0.0, 4.1),
		0.24, c_wing, uv_matte
	)
	_append_vc_uv_swept_slab(
		st,
		Vector3(0.75, 0.0, -2.2), Vector3(0.75, 0.0, 2.4),
		Vector3(7.30, 0.0, 2.3), Vector3(7.30, 0.0, 4.1),
		0.24, c_wing, uv_matte
	)

	# Swept horizontal tailplanes (8.0m span)
	_append_vc_uv_swept_slab(
		st,
		Vector3(-0.75, 0.05, 5.2), Vector3(-0.75, 0.05, 7.4),
		Vector3(-4.00, 0.05, 7.1), Vector3(-4.00, 0.05, 8.3),
		0.16, c_body, uv_matte
	)
	_append_vc_uv_swept_slab(
		st,
		Vector3(0.75, 0.05, 5.2), Vector3(0.75, 0.05, 7.4),
		Vector3(4.00, 0.05, 7.1), Vector3(4.00, 0.05, 8.3),
		0.16, c_body, uv_matte
	)

	# Twin vertical tail fins with red-orange high-vis warning tips
	_append_vc_uv_box(st, Vector3(-1.35, 1.55, 6.2), Vector3(0.20, 2.45, 2.2), c_body, uv_matte)
	_append_vc_uv_box(st, Vector3(1.35, 1.55, 6.2), Vector3(0.20, 2.45, 2.2), c_body, uv_matte)
	_append_vc_uv_box(st, Vector3(-1.35, 2.65, 6.5), Vector3(0.22, 0.55, 1.5), c_tail, uv_matte)
	_append_vc_uv_box(st, Vector3(1.35, 2.65, 6.5), Vector3(0.22, 0.55, 1.5), c_tail, uv_matte)

	# Small emissive navigation strobes (wingtips + dorsal anti-collision beacon -> same 1 DC via emission texture!)
	_append_vc_uv_box(st, Vector3(-7.35, 0.02, 3.2), Vector3(0.42, 0.34, 0.68), c_strobe, uv_strobe)
	_append_vc_uv_box(st, Vector3(7.35, 0.02, 3.2), Vector3(0.42, 0.34, 0.68), c_strobe, uv_strobe)
	_append_vc_uv_box(st, Vector3(0.0, 0.86, 1.9), Vector3(0.38, 0.34, 0.52), c_strobe, uv_strobe)
	st.generate_normals()

	var em_img := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	em_img.set_pixel(0, 0, Color(0.0, 0.0, 0.0, 1.0))
	em_img.set_pixel(1, 0, Color(1.0, 0.28, 0.12, 1.0))
	_air_bogey_emissive_tex = ImageTexture.create_from_image(em_img)

	_air_bogey_mat = StandardMaterial3D.new()
	_air_bogey_mat.vertex_color_use_as_albedo = true
	_air_bogey_mat.roughness = 0.74
	_air_bogey_mat.metallic = 0.22
	_air_bogey_mat.metallic_specular = 0.20
	_air_bogey_mat.emission_enabled = true
	_air_bogey_mat.emission = Color(1.0, 1.0, 1.0, 1.0)
	_air_bogey_mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_air_bogey_mat.emission_texture = _air_bogey_emissive_tex
	_air_bogey_mat.emission_energy_multiplier = 2.8
	_air_bogey_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	var air_mesh := st.commit()
	air_mesh.surface_set_material(0, _air_bogey_mat)
	_air_bogey_meshes.clear()
	for idx: int in range(AIR_BOGEY_POOL_SIZE):
		var ami := MeshInstance3D.new()
		ami.name = "C4ISRAirBogeyPooled" if idx == 0 else ("C4ISRAirBogeyPooled_%d" % idx)
		ami.mesh = air_mesh
		ami.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ami.layers = 1
		ami.extra_cull_margin = 120.0
		ami.visible = false
		add_child(ami)
		_air_bogey_meshes.append(ami)


func _update_pooled_air_bogey_visuals(
	active0: bool, pos0: Vector3, hdg0: float,
	active1: bool, pos1: Vector3, hdg1: float
) -> void:
	if _air_bogey_meshes.is_empty():
		return
	var hide_indoors := false
	if (
		_interior_mgr != null
		and bool(_interior_mgr.get("is_inside_interior"))
		and not (_interior_mgr.has_method("is_external_uav_pilot_view_active") and bool(_interior_mgr.call("is_external_uav_pilot_view_active")))
	):
		var bid := str(_interior_mgr.get("current_building_id"))
		if bid != "uav_ops" and bid != "bastion_ops" and bid != "s400_ops_nw" and bid != "s400_ops_ne" and bid != "commander_home" and bid != "hq179_interior":
			hide_indoors = true
	_sync_air_bogey_slot(_air_bogey_meshes[0], active0 and not hide_indoors, pos0, hdg0)
	if _air_bogey_meshes.size() > 1:
		_sync_air_bogey_slot(_air_bogey_meshes[1], active1 and not hide_indoors, pos1, hdg1)


func _sync_air_bogey_slot(mi: MeshInstance3D, show_slot: bool, pos: Vector3, heading_deg: float) -> void:
	if mi == null or not is_instance_valid(mi):
		return
	if not show_slot:
		if mi.visible:
			mi.visible = false
		return
	mi.global_position = Vector3(pos.x, maxf(pos.y, 45.0), pos.z)
	mi.rotation = Vector3(0.0, -deg_to_rad(heading_deg), 0.0)
	if not mi.visible:
		mi.visible = true


func _sync_sea_bogey_slot(mi: MeshInstance3D, show_slot: bool, pos: Vector3, heading_deg: float) -> void:
	if mi == null or not is_instance_valid(mi):
		return
	if not show_slot:
		if mi.visible:
			mi.visible = false
		return
	var wy := 0.0
	if _ocean_phys != null and _ocean_phys.has_method("sample_wave_height"):
		wy = float(_ocean_phys.call("sample_wave_height", pos.x, pos.z))
	mi.global_position = Vector3(pos.x, wy, pos.z)
	mi.rotation = Vector3(0.0, -deg_to_rad(heading_deg), 0.0)
	if not mi.visible:
		mi.visible = true


static func _append_vc_box(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color) -> void:
	var h := sz * 0.5
	var corners: Array[Vector3] = [
		center + Vector3(-h.x, -h.y, -h.z),
		center + Vector3( h.x, -h.y, -h.z),
		center + Vector3( h.x,  h.y, -h.z),
		center + Vector3(-h.x,  h.y, -h.z),
		center + Vector3(-h.x, -h.y,  h.z),
		center + Vector3( h.x, -h.y,  h.z),
		center + Vector3( h.x,  h.y,  h.z),
		center + Vector3(-h.x,  h.y,  h.z),
	]
	var faces: Array[Array] = [
		[0, 1, 2, 3], [5, 4, 7, 6], [4, 0, 3, 7],
		[1, 5, 6, 2], [3, 2, 6, 7], [4, 5, 1, 0],
	]
	st.set_color(col)
	for f: Array in faces:
		var a: Vector3 = corners[int(f[0])]
		var b: Vector3 = corners[int(f[1])]
		var c: Vector3 = corners[int(f[2])]
		var d: Vector3 = corners[int(f[3])]
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(d)


static func _append_vc_uv_box(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color, uv: Vector2) -> void:
	var h := sz * 0.5
	var c0 := center + Vector3(-h.x, -h.y, -h.z)
	var c1 := center + Vector3( h.x, -h.y, -h.z)
	var c2 := center + Vector3( h.x,  h.y, -h.z)
	var c3 := center + Vector3(-h.x,  h.y, -h.z)
	var c4 := center + Vector3(-h.x, -h.y,  h.z)
	var c5 := center + Vector3( h.x, -h.y,  h.z)
	var c6 := center + Vector3( h.x,  h.y,  h.z)
	var c7 := center + Vector3(-h.x,  h.y,  h.z)
	_append_vc_uv_quad(st, c0, c1, c2, c3, col, uv)
	_append_vc_uv_quad(st, c5, c4, c7, c6, col, uv)
	_append_vc_uv_quad(st, c4, c0, c3, c7, col, uv)
	_append_vc_uv_quad(st, c1, c5, c6, c2, col, uv)
	_append_vc_uv_quad(st, c3, c2, c6, c7, col, uv)
	_append_vc_uv_quad(st, c4, c5, c1, c0, col, uv)


static func _append_vc_uv_swept_slab(
	st: SurfaceTool,
	root_le: Vector3, root_te: Vector3,
	tip_le: Vector3, tip_te: Vector3,
	thickness: float, col: Color, uv: Vector2
) -> void:
	var hy := Vector3(0.0, thickness * 0.5, 0.0)
	var rle_t := root_le + hy
	var rte_t := root_te + hy
	var tle_t := tip_le + hy
	var tte_t := tip_te + hy
	var rle_b := root_le - hy
	var rte_b := root_te - hy
	var tle_b := tip_le - hy
	var tte_b := tip_te - hy
	if tip_le.x < root_le.x:
		# Port wing (-X): outward CW winding matching Godot SurfaceTool
		_append_vc_uv_quad(st, rle_t, rte_t, tte_t, tle_t, col, uv)
		_append_vc_uv_quad(st, rle_b, tle_b, tte_b, rte_b, col, uv)
		_append_vc_uv_quad(st, tle_b, rle_b, rle_t, tle_t, col, uv)
		_append_vc_uv_quad(st, rte_b, tte_b, tte_t, rte_t, col, uv)
		_append_vc_uv_quad(st, tte_b, tle_b, tle_t, tte_t, col, uv)
	else:
		# Starboard wing (+X): outward CW winding matching Godot SurfaceTool
		_append_vc_uv_quad(st, rle_t, tle_t, tte_t, rte_t, col, uv)
		_append_vc_uv_quad(st, rle_b, rte_b, tte_b, tle_b, col, uv)
		_append_vc_uv_quad(st, rle_b, tle_b, tle_t, rle_t, col, uv)
		_append_vc_uv_quad(st, tte_b, rte_b, rte_t, tte_t, col, uv)
		_append_vc_uv_quad(st, tle_b, tte_b, tte_t, tle_t, col, uv)


static func _append_vc_uv_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, uv: Vector2) -> void:
	st.set_color(col)
	st.set_uv(uv); st.add_vertex(a)
	st.set_uv(uv); st.add_vertex(b)
	st.set_uv(uv); st.add_vertex(c)
	st.set_uv(uv); st.add_vertex(a)
	st.set_uv(uv); st.add_vertex(c)
	st.set_uv(uv); st.add_vertex(d)


func _resolve_missing_world_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller") as AirfieldATCController
	if _c295_aewc_ref == null or not is_instance_valid(_c295_aewc_ref):
		_c295_aewc_ref = tree.get_first_node_in_group("c295_aewc")
	if _airfield_uav_ref == null or not is_instance_valid(_airfield_uav_ref):
		_airfield_uav_ref = tree.get_first_node_in_group("uav_airfield_system")
	if _missile_sim_ref == null or not is_instance_valid(_missile_sim_ref):
		var m := tree.get_first_node_in_group("missile_defense_simulator") as MissileDefenseSimulator
		if m != null:
			_missile_sim_ref = m
			if not _missile_sim_ref.missile_impacted.is_connected(_on_missile_impacted):
				_missile_sim_ref.missile_impacted.connect(_on_missile_impacted)
	if _marine_base_ref == null or not is_instance_valid(_marine_base_ref):
		_marine_base_ref = tree.get_first_node_in_group("marine_base_defense")
	if _hq179_ref == null or not is_instance_valid(_hq179_ref):
		_hq179_ref = tree.get_first_node_in_group("hq179_vessel")
	if _ka27pl_ref == null or not is_instance_valid(_ka27pl_ref):
		_ka27pl_ref = tree.get_first_node_in_group("ka27pl_ship_heli")
	if _su30_squadron_ref == null or not is_instance_valid(_su30_squadron_ref):
		_su30_squadron_ref = tree.get_first_node_in_group("su30_squadron")


func _get_su30_jet(idx: int) -> Node:
	if _su30_squadron_ref != null and is_instance_valid(_su30_squadron_ref):
		if _su30_squadron_ref.has_method("get_jet_node"):
			var jv: Variant = _su30_squadron_ref.call("get_jet_node", idx)
			if jv is Node and is_instance_valid(jv as Node):
				return jv as Node
	return null


func _get_su30_radar_range_m(idx: int) -> float:
	var jet := _get_su30_jet(idx)
	if jet == null or not is_instance_valid(jet):
		return 0.0
	var airborne := bool(jet.call("is_airborne")) if jet.has_method("is_airborne") else false
	if not airborne:
		return 0.0
	if jet.has_method("get_radar_range_m"):
		var r := float(jet.call("get_radar_range_m"))
		return r if r > 1.0 else BARS_N011M_RADAR_RANGE_M
	return BARS_N011M_RADAR_RANGE_M


func _get_su30_xz(idx: int) -> Vector2:
	var jet := _get_su30_jet(idx)
	if jet != null and is_instance_valid(jet):
		if jet.has_method("get_aircraft_world_pos"):
			var pv: Variant = jet.call("get_aircraft_world_pos")
			if pv is Vector3:
				var p3 := pv as Vector3
				return Vector2(p3.x, p3.z)
		elif jet is Node3D:
			var gp := (jet as Node3D).global_position
			return Vector2(gp.x, gp.z)
	return Vector2(SU30_1_BAY_POS.x, SU30_1_BAY_POS.z) if idx == 0 else Vector2(SU30_2_BAY_POS.x, SU30_2_BAY_POS.z)


func _is_poliment_aesa_active() -> bool:
	return _hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref is Node3D


func _get_hq179_xz() -> Vector2:
	if _hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref is Node3D:
		var gp := (_hq179_ref as Node3D).global_position
		return Vector2(gp.x, gp.z)
	return Vector2(433.0, 65.0)


func _is_aewc_radar_active() -> bool:
	if _c295_aewc_ref == null or not is_instance_valid(_c295_aewc_ref):
		return false
	if _c295_aewc_ref.has_method("is_on_station") and bool(_c295_aewc_ref.call("is_on_station")):
		return true
	if _c295_aewc_ref.has_method("is_airborne") and bool(_c295_aewc_ref.call("is_airborne")):
		return true
	return false


func _get_aewc_radar_range_m() -> float:
	if not _is_aewc_radar_active():
		return 0.0
	if _c295_aewc_ref != null and is_instance_valid(_c295_aewc_ref):
		if _c295_aewc_ref.has_method("is_on_station") and bool(_c295_aewc_ref.call("is_on_station")):
			return AEWC_RADAR_RANGE_M
		if _c295_aewc_ref.has_method("get_aircraft_world_pos"):
			var p: Vector3 = _c295_aewc_ref.call("get_aircraft_world_pos") as Vector3
			var alt_f := clampf((p.y - 20.0) / 220.0, 0.25, 1.0)
			return lerpf(GROUND_RADAR_RANGE_M, AEWC_RADAR_RANGE_M, alt_f)
	return AEWC_RADAR_RANGE_M


func _get_ground_radar_range_m() -> float:
	if _game_state != null and float(_game_state.get("radar_long_scan_timer")) > 0.0:
		return GROUND_RADAR_BOOST_RANGE_M
	return GROUND_RADAR_RANGE_M


func _get_csb8002_xz() -> Vector2:
	if _csb8002_ref != null and is_instance_valid(_csb8002_ref) and _csb8002_ref is Node3D:
		var gp := (_csb8002_ref as Node3D).global_position
		return Vector2(gp.x, gp.z)
	return Vector2(236.5, 58.0)


func _get_clock_str() -> String:
	if _game_state != null:
		var tod: float = float(_game_state.get("time_of_day"))
		var total_m: int = int(floor(fposmod(tod, 24.0) * 60.0))
		if total_m != _cached_clock_min:
			_cached_clock_min = total_m
			if _game_state.has_method("get_time_string"):
				_cached_clock_str = str(_game_state.call("get_time_string"))
			else:
				_cached_clock_str = "%02d:%02d" % [int(total_m / 60) % 24, total_m % 60]
		return _cached_clock_str
	return "06:45"


func _play_radar_chime() -> void:
	if _audio_mgr != null and is_instance_valid(_audio_mgr) and _audio_mgr.has_method("play_radar_lock_tone"):
		_audio_mgr.call("play_radar_lock_tone")


static func _iff_label_vi(iff: String) -> String:
	match iff:
		IFF_HOSTILE:
			return "ĐỎ · MỤC TIÊU LẠ"
		IFF_CIVIL_SAFE:
			return "XANH · DÂN SỰ AN TOÀN"
		IFF_FRIENDLY:
			return "XANH · LỰC LƯỢNG TA"
		_:
			return "VÀNG · CHƯA XÁC MINH IFF"


static func stage_label_vi(stage: String) -> String:
	match stage:
		STAGE_DETECTED:
			return "1. PHÁT HIỆN CẢM BIẾN"
		STAGE_CLASSIFIED:
			return "2. HẦM P5 ĐÃ PHÂN LOẠI"
		STAGE_TRANSMITTED:
			return "3. ĐÃ TRUYỀN VỀ HQ"
		STAGE_ASSIGNED:
			return "4. ĐÃ BÀN GIAO TÁC CHIẾN"
		_:
			return "TRỰC CẢNH GIỚI"
