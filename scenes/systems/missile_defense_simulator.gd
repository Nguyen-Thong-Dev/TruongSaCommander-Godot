extends Node3D
class_name MissileDefenseSimulator

## V7.2.0 Wave 4 - Cold-Launch & Ship VLS Vector Missile Simulation Engine
## (Bastion-P P-800 Oniks, S-400 48N6E3, HQ-179 UKSK Oniks/Kalibr-NK & Redut 9M96E2/9M96D)
## Strict Metal iOS 30/60 FPS Guardrails:
## - Strictly 2 missile MultiMesh Draw Calls total (_bastion_mm: 10 slots, _s400_mm: 14 slots = 24 slots, +0 extra DC!)
## - Strictly 0 dynamic OmniLight3D / SpotLight3D outdoors (unshaded/emissive/additive ImmediateMesh + Matte PBR)
## - 100% pre-allocated reusable object pools (0 runtime allocations in _process, full cleanup in _exit_tree -> 0 leaks)
## - Authentic Bastion-P / Oniks (Cold Launch -> Pitchover -> Nose Cap Jettison + Ramjet -> Sea-Skimming -> 32m Water Plume),
##   Kalibr-NK (Vertical Booster -> Low-Alt Cruise 16-24m -> Terminal Dive -> Shore Explosion / Water Plume),
##   S-400 / 9M96E2 / 9M96D (Cold Launch -> Pitchover -> High-G 3D PN Intercept -> Proximity Airburst).
## - 3 Layer-1 Live Observation Cameras (GROUND_CAM, MISSILE_CHASE_CAM, MISSILE_NOSE_CAM, cull_mask=1, far=11000).

signal live_observation_changed(active: bool, cam_mode: int)
signal site_state_changed(site_id: String)
signal missile_launched(system_type: String, site_id: String, missile_idx: int)
signal missile_phase_changed(system_type: String, phase_name: String)
signal missile_impacted(system_type: String, hit_target: bool, impact_pos: Vector3, summary: String)
signal announcement_requested(msg: String)
signal telemetry_updated(telemetry: Dictionary)

enum CameraView {
	GROUND_CAM = 0,
	MISSILE_CHASE_CAM = 1,
	MISSILE_NOSE_CAM = 2,
}

enum BargeState {
	INACTIVE = 0,
	FLOATING = 1,
	SINKING = 2,
	RECOVERING = 3,
}

enum DroneState {
	INACTIVE = 0,
	FLYING = 1,
	SHOT_DOWN = 2,
}

enum MissilePhase {
	IDLE = 0,
	COLD_LAUNCH = 1,
	PITCH_OVER_THRUSTERS = 2,
	NOSE_CAP_JETTISON = 3,
	SEA_SKIMMING_CRUISE = 4,
	BOOSTER_IGNITION_INTERCEPT = 5,
	DETONATED_LINGER = 6,
}

const BASTION_POOL_SIZE: int = 10
const S400_POOL_SIZE: int = 14
const TOTAL_MISSILE_SLOTS: int = 24
const CAP_POOL_SIZE: int = 10
const VFX_EVENT_POOL_SIZE: int = 16
const COLD_RING_POOL_SIZE: int = 16
const TRAIL_MAX_PTS: int = 72
const DRONE_TRAIL_MAX_PTS: int = 40
const TRAIL_SAMPLE_INTERVAL: float = 0.042
const TRAIL_MAX_AGE: float = 4.6
const SPEED_OF_SOUND_MPS: float = 340.3

const BASTION_MAX_AMMO: int = 4
const S400_MAX_AMMO_PER_SITE: int = 8

## Bastion-P 6-phase timings & flight constants
const BASTION_COLD_DUR: float = 1.05
const BASTION_PITCH_END: float = 1.95
const BASTION_JETTISON_END: float = 2.25
const BASTION_CRUISE_SPEED: float = 240.0
const BASTION_IMPACT_RADIUS: float = 14.0
const BASTION_BARGE_HIT_RADIUS: float = 34.0
const BASTION_CAP_LIFETIME: float = 2.5

## S-400 5-phase timings & flight constants
const S400_COLD_DUR: float = 0.85
const S400_PITCH_END: float = 1.45
const S400_INTERCEPT_SPEED: float = 320.0
const S400_PN_GAIN: float = 3.8
const S400_PROXIMITY_FUSE_M: float = 9.5

## Ship VLS profile flight constants (HQ-179 UKSK Oniks/Kalibr-NK & Redut 9M96E2/9M96D)
const ONIKS_SHIP_CRUISE_SPEED: float = 260.0
const KALIBR_CRUISE_SPEED: float = 185.0
const KALIBR_DIVE_SPEED: float = 215.0
const KLUB_S_CRUISE_SPEED: float = 210.0
const KLUB_S_SPRINT_SPEED: float = 255.0
const KALIBR_CRUISE_ALT_MIN: float = 16.0
const KALIBR_CRUISE_ALT_MAX: float = 24.0
const SAM_9M96E2_SPEED: float = 300.0
const SAM_9M96E2_PN_GAIN: float = 4.0
const SAM_9M96E2_FUSE_M: float = 10.0
const SAM_9M96D_SPEED: float = 360.0
const SAM_9M96D_PN_GAIN: float = 4.2
const SAM_9M96D_FUSE_M: float = 11.0

## Safe offshore target barge presets (always passed through OceanPhysics.clamp_marine_destination)
const BARGE_PRESETS: Dictionary = {
	"east": Vector2(880.0, -180.0),
	"se": Vector2(720.0, 520.0),
	"ne": Vector2(820.0, -820.0),
}
const BARGE_PRESET_LABELS: Dictionary = {
	"east": "Bia Tàu Đông (880, -180)",
	"se": "Bia Tàu Đông Nam (720, 520)",
	"ne": "Bia Tàu Đông Bắc (820, -820)",
}

## Safe north offshore airspace corridor for S-400 Target Practice Drone
## Strictly Y in [165, 260] and Z in [-1650, -650] -> 100% clear of UAV-01, CASA-212, EC-225 & VN-8618!
const DRONE_MIN_Y: float = 165.0
const DRONE_MAX_Y: float = 260.0
const DRONE_MIN_Z: float = -1650.0
const DRONE_MAX_Z: float = -650.0
const DRONE_ROUTE_LABELS: Dictionary = {
	"crossing": "Bay Ngang Biển Bắc",
	"inbound": "Lao Vào Trận Địa",
	"orbit": "Bay Vòng Ngoài Khơi",
	"c4isr": "Mục Tiêu ADIZ (C4ISR)",
}

## Unobstructed Ground Observation Camera vantage points (~24m from active TEL launchers, looking up!)
const GROUND_CAM_POSITIONS: Dictionary = {
	"bastion_se": Vector3(158.0, 7.8, -114.5),
	"s400_nw": Vector3(-210.0, 9.2, -264.0),
	"s400_ne": Vector3(210.0, 9.2, -262.0),
}
const SITE_DEFAULT_LOOK_POS: Dictionary = {
	"bastion_se": Vector3(178.0, 9.5, -133.5),
	"s400_nw": Vector3(-231.0, 9.5, -282.0),
	"s400_ne": Vector3(231.0, 9.5, -280.0),
}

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

## World references (bound by MainWorld)
var _marine_base: MarineBaseAndDefense = null
var _airfield_uav_ref: Node = null
var _casa212_ref: Node = null
var _ec225_ref: Node = null
var _dk1_heli_ref: Node = null
var _csb8002_ref: Node = null
var _c295_transport_ref: Node = null
var _c295_aewc_ref: Node = null
var _su30_fighter_1_ref: Node = null
var _su30_fighter_2_ref: Node = null
var _c4isr_ref: Node = null
var _exercise_dir_ref: Node = null

## Shared materials (0 dynamic lights, cleaned up cleanly in _exit_tree)
var _mat_solid_vc: StandardMaterial3D = null
var _mat_smoke_ribbon: StandardMaterial3D = null
var _mat_additive_vfx: StandardMaterial3D = null

## Pre-allocated pooled 3D visual nodes (Strictly < 8 DC combined when active!)
var _barge_mi: MeshInstance3D = null            # 1 DC (0 when inactive)
var _drone_mi: MeshInstance3D = null            # 1 DC (0 when inactive)
var _bastion_mm_inst: MultiMeshInstance3D = null # 1 DC (0 when no Bastion active)
var _bastion_mm: MultiMesh = null
var _s400_mm_inst: MultiMeshInstance3D = null   # 1 DC (0 when no S-400 active)
var _s400_mm: MultiMesh = null
var _parts_mesh: ImmediateMesh = null
var _parts_mi: MeshInstance3D = null            # 1 DC (Bastion fins + tumbling nose caps)
var _smoke_mesh: ImmediateMesh = null
var _smoke_mi: MeshInstance3D = null            # 1 DC (all ribbons + cold rings + 32m water plume)
var _vfx_mesh: ImmediateMesh = null
var _vfx_mi: MeshInstance3D = null              # 1 DC (thrusters + ramjet/booster flames + explosions)

## 3 Pre-allocated Layer-1 Live Observation Cameras (cull_mask = 1, far = 11000)
var _cam_ground: Camera3D = null
var _cam_chase: Camera3D = null
var _cam_nose: Camera3D = null
var _live_obs_active: bool = false
var _live_obs_system: String = "bastion" # "bastion" | "s400"
var _cam_view: int = CameraView.GROUND_CAM
var _focus_missile_slot: int = -1
var _last_impact_pos: Vector3 = Vector3.ZERO
var _last_impact_timer: float = 0.0
var _last_impact_system: String = "bastion"
var _last_impact_target_id: String = ""
var _last_impact_was_ship_vls: bool = false
var _cam_chase_smooth_pos: Vector3 = Vector3.ZERO
var _cam_chase_smooth_look: Vector3 = Vector3.ZERO
var _cam_chase_initialized: bool = false
var _cam_ground_smooth_look: Vector3 = Vector3.ZERO
var _cam_ground_initialized: bool = false

## Standalone Ship VLS Chase Camera state (works outdoors without entering bastion_ops / s400_ops!)
var _ship_cam_active: bool = false
var _ship_cam_slot: int = -1
var _ship_cam_prev_camera: Camera3D = null
var _ship_cam_linger_timer: float = 0.0
var _ship_cam_impact_pos: Vector3 = Vector3.ZERO

## Site & Ammo state
var _selected_s400_site: String = "s400_nw"
var _site_ammo: Dictionary = {
	"bastion_se": BASTION_MAX_AMMO,
	"s400_nw": S400_MAX_AMMO_PER_SITE,
	"s400_ne": S400_MAX_AMMO_PER_SITE,
}
var _site_tube_cursor: Dictionary = {
	"bastion_se": 0,
	"s400_nw": 0,
	"s400_ne": 0,
}

## Pending queued launches per site (when waiting for ELEVATING -> 90 deg or salvo stagger; 0 runtime allocs)
const PENDING_SITE_IDS: PackedStringArray = ["bastion_se", "s400_nw", "s400_ne"]
var _pending_by_site: Dictionary = {
	"bastion_se": {
		"active": false,
		"system": "bastion",
		"site_id": "bastion_se",
		"count": 0,
		"stagger": 0.0,
		"target_is_barge": false,
		"target_xz": Vector2.ZERO,
		"target_pos": Vector3.ZERO,
		"target_id": "",
		"target_label": "",
	},
	"s400_nw": {
		"active": false,
		"system": "s400",
		"site_id": "s400_nw",
		"count": 0,
		"stagger": 0.0,
		"target_is_barge": false,
		"target_xz": Vector2.ZERO,
		"target_pos": Vector3.ZERO,
		"target_id": "",
		"target_label": "",
	},
	"s400_ne": {
		"active": false,
		"system": "s400",
		"site_id": "s400_ne",
		"count": 0,
		"stagger": 0.0,
		"target_is_barge": false,
		"target_xz": Vector2.ZERO,
		"target_pos": Vector3.ZERO,
		"target_id": "",
		"target_label": "",
	},
}

## Floating Target Barge state (48m high-contrast target vessel)
var _barge_state: int = BargeState.INACTIVE
var _barge_xz: Vector2 = Vector2(880.0, -180.0)
var _barge_yaw: float = 0.35
var _barge_pos: Vector3 = Vector3(880.0, 0.0, -180.0)
var _barge_preset_id: String = "east"
var _barge_label: String = "Bia Tàu Đông"
var _barge_state_t: float = 0.0
var _barge_sink_depth: float = 0.0
var _barge_heel_rad: float = 0.0
var _barge_pitch_extra: float = 0.0
var _barge_is_c4isr: bool = false
var _c4isr_impact_announced: bool = false

## Bastion-P GPS Target Lock
var _bastion_locked: bool = false
var _bastion_lock_is_barge: bool = false
var _bastion_lock_xz: Vector2 = Vector2(880.0, -180.0)
var _bastion_lock_label: String = ""

## S-400 Target Practice Drone state (North offshore safe corridor)
var _drone_state: int = DroneState.INACTIVE
var _drone_route: String = "crossing"
var _drone_t: float = 0.0
var _drone_pos: Vector3 = Vector3(0.0, 210.0, -1100.0)
var _drone_prev_pos: Vector3 = Vector3(0.0, 210.0, -1100.0)
var _drone_vel: Vector3 = Vector3(75.0, 0.0, 0.0)
var _drone_yaw: float = 0.0
var _drone_pitch: float = 0.0
var _drone_roll: float = 0.0
var _drone_shot_t: float = 0.0
var _s400_locked: bool = false
var _c4isr_air_origin: Vector3 = Vector3(0.0, 215.0, -1120.0)
var _c4isr_air_heading_rad: float = 1.5707963
var _c4isr_air_label: String = ""

## Pre-allocated Drone smoke trail ring buffer
var _drone_trail_pts: PackedVector3Array = PackedVector3Array()
var _drone_trail_ages: PackedFloat32Array = PackedFloat32Array()
var _drone_trail_head: int = 0
var _drone_trail_count: int = 0
var _drone_trail_accum: float = 0.0

## Pre-allocated Missile Slots (0..9 = Bastion-P / Oniks / Kalibr, 10..23 = S-400 / 9M96E2 / 9M96D)
var _missiles: Array[Dictionary] = []

## Pre-allocated Jettisonable Bastion / Oniks Red Nose Caps (pool of 10)
var _caps: Array[Dictionary] = []

## Pre-allocated Cold-Launch White Smoke Ring Pool
var _cold_rings: Array[Dictionary] = []

## Pre-allocated Explosion / Water Plume / Airburst VFX Pool
var _vfx_events: Array[Dictionary] = []

var _sim_time: float = 0.0
var _had_active_fx: bool = false
var _telemetry_emit_accum: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("missile_defense_simulator")
	_rng.seed = 20260604
	_init_materials()
	_init_pools()
	_build_pooled_visuals()
	_build_cameras()


func _exit_tree() -> void:
	_live_obs_active = false
	_ship_cam_active = false
	_ship_cam_slot = -1
	_ship_cam_linger_timer = 0.0
	_ship_cam_prev_camera = null
	_clear_all_pending_launches()
	for cam: Camera3D in [_cam_ground, _cam_chase, _cam_nose]:
		if cam != null and is_instance_valid(cam):
			cam.current = false
	if _parts_mesh != null:
		_parts_mesh.clear_surfaces()
	if _smoke_mesh != null:
		_smoke_mesh.clear_surfaces()
	if _vfx_mesh != null:
		_vfx_mesh.clear_surfaces()
	if _barge_mi != null and is_instance_valid(_barge_mi):
		_barge_mi.mesh = null
	if _drone_mi != null and is_instance_valid(_drone_mi):
		_drone_mi.mesh = null
	if _bastion_mm_inst != null and is_instance_valid(_bastion_mm_inst):
		_bastion_mm_inst.multimesh = null
	if _s400_mm_inst != null and is_instance_valid(_s400_mm_inst):
		_s400_mm_inst.multimesh = null
	if _parts_mi != null and is_instance_valid(_parts_mi):
		_parts_mi.mesh = null
	if _smoke_mi != null and is_instance_valid(_smoke_mi):
		_smoke_mi.mesh = null
	if _vfx_mi != null and is_instance_valid(_vfx_mi):
		_vfx_mi.mesh = null
	_bastion_mm = null
	_s400_mm = null
	_parts_mesh = null
	_smoke_mesh = null
	_vfx_mesh = null
	_mat_solid_vc = null
	_mat_smoke_ribbon = null
	_mat_additive_vfx = null
	_marine_base = null
	_airfield_uav_ref = null
	_casa212_ref = null
	_ec225_ref = null
	_dk1_heli_ref = null
	_csb8002_ref = null
	_c295_transport_ref = null
	_c295_aewc_ref = null
	_su30_fighter_1_ref = null
	_su30_fighter_2_ref = null
	_c4isr_ref = null
	_exercise_dir_ref = null
	_missiles.clear()
	_caps.clear()
	_cold_rings.clear()
	_vfx_events.clear()


# ==============================================================================
# PUBLIC BINDING & CONTROL API
# ==============================================================================
func bind_marine_base(marine_base: MarineBaseAndDefense) -> void:
	_marine_base = marine_base


func bind_world_aircraft_sources(
	airfield_uav: Node = null,
	casa212: Node = null,
	ec225: Node = null,
	dk1_heli: Node = null,
	csb8002: Node = null
) -> void:
	_airfield_uav_ref = airfield_uav
	_casa212_ref = casa212
	_ec225_ref = ec225
	_dk1_heli_ref = dk1_heli
	_csb8002_ref = csb8002


func bind_c295_aircraft(c295_transport: Node = null, c295_aewc: Node = null) -> void:
	_c295_transport_ref = c295_transport
	_c295_aewc_ref = c295_aewc


func bind_su30_fighters(j1: Node = null, j2: Node = null) -> void:
	_su30_fighter_1_ref = j1
	_su30_fighter_2_ref = j2


func spawn_target_barge(preset_id: String = "east") -> Vector2:
	var key := preset_id.strip_edges().to_lower()
	var raw_xz: Vector2 = BARGE_PRESETS.get(key, BARGE_PRESETS["east"]) as Vector2
	_barge_preset_id = key if BARGE_PRESETS.has(key) else "east"
	_barge_label = str(BARGE_PRESET_LABELS.get(_barge_preset_id, "Bia Tàu Mục Tiêu"))
	return spawn_target_barge_at(raw_xz, _barge_label)


func spawn_target_barge_at(raw_xz: Vector2, label: String = "", silent: bool = false) -> Vector2:
	var safe_xz := raw_xz
	if OceanPhysics != null:
		safe_xz = OceanPhysics.clamp_marine_destination(raw_xz, false)
	_barge_xz = safe_xz
	_barge_state = BargeState.FLOATING
	_barge_state_t = 0.0
	_barge_sink_depth = 0.0
	_barge_heel_rad = 0.0
	_barge_pitch_extra = 0.0
	_barge_is_c4isr = false
	_barge_yaw = atan2(169.0 - safe_xz.x, -134.0 - safe_xz.y) + PI * 0.42
	if not label.is_empty():
		_barge_label = label
	else:
		_barge_label = "Bia Tàu (%.0f, %.0f)" % [safe_xz.x, safe_xz.y]
	var wy: float = OceanPhysics.sample_wave_height(safe_xz.x, safe_xz.y) if OceanPhysics != null else 0.0
	_barge_pos = Vector3(safe_xz.x, wy, safe_xz.y)
	if _barge_mi != null:
		_barge_mi.visible = true
		_barge_mi.global_position = _barge_pos
	# Automatically lock Bastion-P onto newly deployed barge for quick 1-tap flow
	_bastion_locked = true
	_bastion_lock_is_barge = true
	_bastion_lock_xz = safe_xz
	_bastion_lock_label = _barge_label
	if not silent:
		if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
			AudioManager.play_radar_lock_tone()
		announcement_requested.emit("[BASTION-P] Đã thả %s và khóa mục tiêu Monolit-B!" % _barge_label)
	return safe_xz


func despawn_target_barge() -> void:
	_barge_state = BargeState.INACTIVE
	_barge_is_c4isr = false
	if _barge_mi != null:
		_barge_mi.visible = false
	if _bastion_lock_is_barge:
		_bastion_lock_is_barge = false


func lock_bastion_gps(raw_xz: Vector2, label: String = "") -> Vector2:
	var safe_xz := raw_xz
	if OceanPhysics != null:
		safe_xz = OceanPhysics.clamp_marine_destination(raw_xz, false)
	_bastion_locked = true
	_bastion_lock_is_barge = false
	_bastion_lock_xz = safe_xz
	if not label.is_empty():
		_bastion_lock_label = label
	else:
		_bastion_lock_label = "GPS Biển (%.0f, %.0f)" % [safe_xz.x, safe_xz.y]
	if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
		AudioManager.play_radar_lock_tone()
	return safe_xz


func lock_bastion_to_barge() -> bool:
	if _barge_state == BargeState.INACTIVE:
		return false
	_bastion_locked = true
	_bastion_lock_is_barge = true
	_bastion_lock_xz = _barge_xz
	_bastion_lock_label = _barge_label
	if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
		AudioManager.play_radar_lock_tone()
	return true


func spawn_target_drone(route_id: String = "crossing") -> void:
	var key := route_id.strip_edges().to_lower()
	if not DRONE_ROUTE_LABELS.has(key):
		key = "crossing"
	_drone_route = key
	_drone_state = DroneState.FLYING
	_drone_t = 0.0
	_drone_shot_t = 0.0
	_drone_trail_head = 0
	_drone_trail_count = 0
	_drone_trail_accum = 0.0
	_s400_locked = false
	_evaluate_drone_route_position(0.0, true)
	if _drone_mi != null:
		_drone_mi.visible = true
	announcement_requested.emit("[S-400] Đã thả Máy Bay Bia (%s) ngoài khơi phía Bắc! Quét 91N6E/92N6E để khóa." % str(DRONE_ROUTE_LABELS[key]))


func despawn_target_drone() -> void:
	_drone_state = DroneState.INACTIVE
	_s400_locked = false
	_drone_trail_count = 0
	_drone_trail_head = 0
	_drone_trail_accum = 0.0
	_drone_trail_ages.fill(99.0)
	if _drone_mi != null:
		_drone_mi.visible = false


func lock_s400_target_drone() -> bool:
	if _drone_state != DroneState.FLYING:
		announcement_requested.emit("[S-400] Chưa có máy bay bia đang bay! Hãy bấm Thả Máy Bay Bia trước.")
		return false
	_s400_locked = true
	if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
		AudioManager.play_radar_lock_tone()
	announcement_requested.emit("[S-400] Radar 92N6E đã khóa chặt Máy Bay Bia (%s · Độ cao %.0fm)!" % [str(DRONE_ROUTE_LABELS.get(_drone_route, "")), _drone_pos.y])
	return true


func assign_c4isr_air_target(world_pos: Vector3, heading: float = 0.0, label: String = "", silent: bool = false) -> Dictionary:
	# Map C4ISR ADIZ world coordinates smoothly into the safe northern S-400 engagement corridor
	var origin_xz := Vector2(world_pos.x, world_pos.z)
	if origin_xz.y > DRONE_MAX_Z:
		origin_xz.y = -1120.0
	if origin_xz.y < DRONE_MIN_Z:
		var rel := origin_xz - Vector2(0.0, -240.0)
		var r_len := rel.length()
		if r_len > 1.0:
			var sc := minf(1.0, 1280.0 / r_len)
			origin_xz = Vector2(0.0, -240.0) + rel * sc
	var safe_pos := Vector3(
		clampf(origin_xz.x, -1150.0, 1150.0),
		clampf(world_pos.y if world_pos.y > 40.0 else 215.0, DRONE_MIN_Y, DRONE_MAX_Y),
		clampf(origin_xz.y, DRONE_MIN_Z + 80.0, DRONE_MAX_Z - 60.0)
	)
	_c4isr_air_origin = safe_pos
	_c4isr_air_heading_rad = deg_to_rad(fposmod(heading, 360.0))
	_c4isr_air_label = label if not label.is_empty() else "Mục Tiêu ADIZ (C4ISR)"

	_drone_route = "c4isr"
	_drone_state = DroneState.FLYING
	_drone_t = 0.0
	_drone_shot_t = 0.0
	_drone_trail_head = 0
	_drone_trail_count = 0
	_drone_trail_accum = 0.0
	_s400_locked = true
	_evaluate_drone_route_position(0.0, true)
	if _drone_mi != null:
		_drone_mi.visible = true
		_drone_mi.global_position = _drone_pos

	var best_site := "s400_nw" if safe_pos.x <= 0.0 else "s400_ne"
	select_s400_site(best_site)
	elevate_site("s400_nw", true)
	elevate_site("s400_ne", true)
	if not silent:
		if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
			AudioManager.play_radar_lock_tone()
		announcement_requested.emit("[S-400 · C4ISR] Tiếp nhận %s tại (%.0f, %.0f · cao %.0fm) -> Nâng bệ phóng 90° & khóa chặt 92N6E!" % [
			_c4isr_air_label, safe_pos.x, safe_pos.z, safe_pos.y
		])
	return {
		"ok": true,
		"site_id": best_site,
		"target_pos": _drone_pos,
		"locked": true,
	}


func assign_c4isr_sea_target(world_pos: Vector3, label: String = "", silent: bool = false) -> Dictionary:
	var raw_xz := Vector2(world_pos.x, world_pos.z)
	var site_xz := Vector2(174.0, -134.0)
	var delta_xz := raw_xz - site_xz
	if delta_xz.length() > 1680.0:
		raw_xz = site_xz + delta_xz.normalized() * 1550.0
	var use_lbl := label if not label.is_empty() else "Tàu Lạ C4ISR (%.0f, %.0f)" % [raw_xz.x, raw_xz.y]
	var safe_xz := spawn_target_barge_at(raw_xz, use_lbl, silent)
	_barge_is_c4isr = true
	elevate_site("bastion_se", true)
	return {
		"ok": true,
		"site_id": "bastion_se",
		"target_xz": safe_xz,
		"locked": true,
	}


func mark_c4isr_impact_announced() -> void:
	_c4isr_impact_announced = true


func is_last_impact_c4isr_target(system_type: String) -> bool:
	var sys := system_type.strip_edges().to_lower()
	if sys == "s400":
		return _drone_route == "c4isr" and _drone_state != DroneState.INACTIVE
	if sys == "bastion":
		return _barge_is_c4isr and _barge_state != BargeState.INACTIVE
	if sys == "9m96e2" or sys == "9m96d":
		return _last_impact_was_ship_vls or not _last_impact_target_id.is_empty() or (_drone_route == "c4isr" and _drone_state != DroneState.INACTIVE)
	if sys == "oniks" or sys == "kalibr" or sys == "klub_s":
		return _last_impact_was_ship_vls or not _last_impact_target_id.is_empty() or (_barge_is_c4isr and _barge_state != BargeState.INACTIVE)
	return false


func get_last_impact_target_id() -> String:
	return _last_impact_target_id


func despawn_c4isr_air_target() -> void:
	if _drone_state != DroneState.INACTIVE and _drone_route == "c4isr":
		despawn_target_drone()


func despawn_c4isr_sea_target() -> void:
	if _barge_state != BargeState.INACTIVE and _barge_is_c4isr:
		var was_locked_barge := _bastion_lock_is_barge
		despawn_target_barge()
		if was_locked_barge:
			_bastion_locked = false


func fill_c4isr_defense_status(out_status: Dictionary, out_missiles_pos: Array[Vector3]) -> void:
	out_missiles_pos.clear()
	out_status["elev_s400_nw"] = get_site_elevation_deg("s400_nw")
	out_status["elev_s400_ne"] = get_site_elevation_deg("s400_ne")
	out_status["elev_bastion"] = get_site_elevation_deg("bastion_se")
	out_status["elev_req_s400_nw"] = is_site_elevated_requested("s400_nw")
	out_status["elev_req_s400_ne"] = is_site_elevated_requested("s400_ne")
	out_status["elev_req_bastion"] = is_site_elevated_requested("bastion_se")
	out_status["ammo_s400_nw"] = int(_site_ammo["s400_nw"])
	out_status["ammo_s400_ne"] = int(_site_ammo["s400_ne"])
	out_status["ammo_bastion"] = int(_site_ammo["bastion_se"])
	out_status["drone_active"] = (_drone_state != DroneState.INACTIVE)
	out_status["drone_flying"] = (_drone_state == DroneState.FLYING)
	out_status["drone_route"] = _drone_route
	out_status["drone_pos"] = _drone_pos
	out_status["drone_vel"] = _drone_vel
	out_status["barge_active"] = (_barge_state != BargeState.INACTIVE)
	out_status["barge_floating"] = (_barge_state == BargeState.FLOATING)
	out_status["barge_pos"] = _barge_pos
	out_status["s400_locked"] = _s400_locked and (_drone_state == DroneState.FLYING)
	out_status["bastion_locked"] = _bastion_locked
	for i: int in range(_missiles.size()):
		var m: Dictionary = _missiles[i]
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			out_missiles_pos.append(m["pos"] as Vector3)
	out_status["active_missile_count"] = out_missiles_pos.size()


func select_s400_site(site_id: String) -> void:
	var key := site_id.strip_edges().to_lower()
	if key != "s400_nw" and key != "s400_ne":
		return
	_selected_s400_site = key
	site_state_changed.emit(key)


func get_selected_s400_site() -> String:
	return _selected_s400_site


func elevate_site(site_id: String, elevated: bool = true) -> void:
	var key := site_id.strip_edges().to_lower()
	if key != "bastion_se" and key != "s400_nw" and key != "s400_ne":
		return
	if not elevated:
		_cancel_pending_for_site(key)
	if _marine_base != null and is_instance_valid(_marine_base):
		_marine_base.set_site_combat_override(key, elevated)
	if elevated and not GameState.cinematic_playing and AudioManager != null and AudioManager.has_method("play_alert_siren"):
		AudioManager.play_alert_siren()
	site_state_changed.emit(key)


func is_site_elevated_requested(site_id: String) -> bool:
	if _marine_base != null and is_instance_valid(_marine_base):
		return _marine_base.get_site_combat_override(site_id)
	return false


func is_site_ready(site_id: String) -> bool:
	if _marine_base != null and is_instance_valid(_marine_base):
		return _marine_base.is_site_ready_to_fire(site_id)
	return true


func get_site_elevation_deg(site_id: String) -> float:
	if _marine_base != null and is_instance_valid(_marine_base):
		return _marine_base.get_site_elevation_deg(site_id)
	return 90.0


func get_site_ammo(site_id: String) -> int:
	return int(_site_ammo.get(site_id, 0))


func get_site_max_ammo(site_id: String) -> int:
	return BASTION_MAX_AMMO if site_id == "bastion_se" else S400_MAX_AMMO_PER_SITE


func reload_bastion() -> void:
	_site_ammo["bastion_se"] = BASTION_MAX_AMMO
	_site_tube_cursor["bastion_se"] = 0
	site_state_changed.emit("bastion_se")
	if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
		AudioManager.play_radar_lock_tone()
	announcement_requested.emit("[BASTION-P] Xe tiếp đạn K-342P đã nạp đầy 4/4 ống phóng P-800 Oniks!")


func reload_s400(site_id: String = "") -> void:
	var key := _selected_s400_site if site_id.is_empty() else site_id.strip_edges().to_lower()
	if key != "s400_nw" and key != "s400_ne":
		key = _selected_s400_site
	_site_ammo[key] = S400_MAX_AMMO_PER_SITE
	_site_tube_cursor[key] = 0
	site_state_changed.emit(key)
	if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
		AudioManager.play_radar_lock_tone()
	var nm := "S-400 Tây Bắc" if key == "s400_nw" else "S-400 Đông Bắc"
	announcement_requested.emit("[%s] Đã nạp đầy 8/8 ống phóng tên lửa đánh chặn 48N6E3!" % nm)


func fire_bastion(salvo_count: int = 1) -> bool:
	var req_count := clampi(salvo_count, 1, BASTION_MAX_AMMO)
	var avail_ammo: int = int(_site_ammo["bastion_se"])
	if avail_ammo <= 0:
		announcement_requested.emit("[BASTION-P] Đã hết đạn trong 4 ống phóng! Hãy bấm Nạp Đạn trước khi phóng.")
		return false
	var free_slots := _count_free_missile_slots("bastion")
	if free_slots <= 0:
		announcement_requested.emit("[BASTION-P] Tên lửa P-800 Oniks đang bay tới mục tiêu, vui lòng đợi hoàn tất!")
		return false
	req_count = mini(req_count, mini(avail_ammo, free_slots))

	# Auto-resolve target cleanly if player hasn't tapped radar yet
	if not _bastion_locked:
		if _barge_state != BargeState.INACTIVE:
			lock_bastion_to_barge()
		elif GameState != null and GameState.gps_active:
			lock_bastion_gps(Vector2(GameState.gps_target.x, GameState.gps_target.z), GameState.gps_label)
		else:
			spawn_target_barge("east")

	_live_obs_system = "bastion"
	var tgt_is_barge := _bastion_lock_is_barge and (_barge_state != BargeState.INACTIVE)
	var q: Dictionary = _pending_by_site["bastion_se"]
	q["active"] = true
	q["system"] = "bastion"
	q["site_id"] = "bastion_se"
	q["count"] = req_count
	q["stagger"] = 0.0
	q["target_is_barge"] = tgt_is_barge
	q["target_xz"] = _barge_xz if tgt_is_barge else _bastion_lock_xz
	var txz_b := q["target_xz"] as Vector2
	q["target_pos"] = Vector3(txz_b.x, 0.0, txz_b.y)
	q["target_id"] = ""
	q["target_label"] = _barge_label if tgt_is_barge else _bastion_lock_label

	if not is_site_ready("bastion_se"):
		elevate_site("bastion_se", true)
		missile_phase_changed.emit("bastion", "ELEVATING")
		announcement_requested.emit("[BASTION-P] Đang nâng bệ phóng K-340P lên 90° -> Tự động phóng lạnh %d quả P-800 Oniks!" % req_count)
	else:
		# Launch first missile immediately on next tick (stagger = 0.0)
		_tick_pending_site("bastion_se", 0.0)
	return true


func fire_s400(site_id: String = "") -> bool:
	var key := _selected_s400_site if site_id.is_empty() else site_id.strip_edges().to_lower()
	if key != "s400_nw" and key != "s400_ne":
		key = _selected_s400_site
	_selected_s400_site = key

	if _drone_state != DroneState.FLYING:
		announcement_requested.emit("[S-400] Chưa có Máy Bay Bia hợp lệ (IFF bảo vệ tuyệt đối máy bay ta)! Hãy thả Máy Bay Bia.")
		return false
	if not _s400_locked:
		lock_s400_target_drone()

	var avail_ammo: int = int(_site_ammo[key])
	if avail_ammo <= 0:
		announcement_requested.emit("[S-400] Trận địa đã hết đạn 48N6E3! Hãy bấm Nạp Đạn.")
		return false
	if _count_free_missile_slots("s400") <= 0:
		announcement_requested.emit("[S-400] Đã đạt tối đa %d tên lửa đánh chặn đang hoạt động đồng thời!" % S400_POOL_SIZE)
		return false

	_live_obs_system = "s400"
	var q: Dictionary = _pending_by_site[key]
	q["active"] = true
	q["system"] = "s400"
	q["site_id"] = key
	q["count"] = 1
	q["stagger"] = 0.0
	q["target_is_barge"] = false
	q["target_xz"] = Vector2(_drone_pos.x, _drone_pos.z)
	q["target_pos"] = _drone_pos
	q["target_id"] = ""
	q["target_label"] = "Máy Bay Bia (%s)" % str(DRONE_ROUTE_LABELS.get(_drone_route, ""))

	if not is_site_ready(key):
		elevate_site(key, true)
		missile_phase_changed.emit("s400", "ELEVATING")
		var nm := "S-400 Tây Bắc" if key == "s400_nw" else "S-400 Đông Bắc"
		announcement_requested.emit("[%s] Đang nâng ống phóng 90° -> Khai hỏa tên lửa đánh chặn 48N6E3!" % nm)
	else:
		_tick_pending_site(key, 0.0)
	return true


## V7.4.0 Wave 6: Live-Fire Exercise shore battery orchestration (Bastion-P & S-400)
func fire_bastion_at_exercise_target(target_id: String, target_pos: Vector3, target_label: String = "") -> bool:
	var avail_ammo: int = int(_site_ammo["bastion_se"])
	if avail_ammo <= 0:
		return false
	# Keep at least 2 slots open for ship/sub VLS salvos
	if _count_free_missile_slots("bastion") < 2:
		return false
	var q: Dictionary = _pending_by_site["bastion_se"]
	if bool(q["active"]) and int(q["count"]) > 0:
		return false
	q["active"] = true
	q["system"] = "bastion"
	q["site_id"] = "bastion_se"
	q["count"] = 1
	q["stagger"] = 0.0
	q["target_is_barge"] = false
	q["target_xz"] = Vector2(target_pos.x, target_pos.z)
	q["target_pos"] = target_pos
	q["target_id"] = target_id
	q["target_label"] = target_label if not target_label.is_empty() else target_id
	if not is_site_ready("bastion_se"):
		elevate_site("bastion_se", true)
	else:
		_tick_pending_site("bastion_se", 0.0)
	return true


func fire_s400_at_exercise_target(target_id: String, target_pos: Vector3, target_label: String = "", site_id: String = "") -> bool:
	var key := site_id.strip_edges().to_lower()
	if key != "s400_nw" and key != "s400_ne":
		key = "s400_nw" if target_pos.x <= 0.0 else "s400_ne"
	if int(_site_ammo.get(key, 0)) <= 0:
		var alt := "s400_ne" if key == "s400_nw" else "s400_nw"
		if int(_site_ammo.get(alt, 0)) <= 0:
			return false
		key = alt
	if _count_free_missile_slots("s400") < 2:
		return false
	var q: Dictionary = _pending_by_site[key]
	if bool(q["active"]) and int(q["count"]) > 0:
		return false
	q["active"] = true
	q["system"] = "s400"
	q["site_id"] = key
	q["count"] = 1
	q["stagger"] = 0.0
	q["target_is_barge"] = false
	q["target_xz"] = Vector2(target_pos.x, target_pos.z)
	q["target_pos"] = target_pos
	q["target_id"] = target_id
	q["target_label"] = target_label if not target_label.is_empty() else target_id
	if not is_site_ready(key):
		elevate_site(key, true)
	else:
		_tick_pending_site(key, 0.0)
	return true


func reload_all_sites_silent() -> void:
	_site_ammo["bastion_se"] = BASTION_MAX_AMMO
	_site_tube_cursor["bastion_se"] = 0
	_site_ammo["s400_nw"] = S400_MAX_AMMO_PER_SITE
	_site_tube_cursor["s400_nw"] = 0
	_site_ammo["s400_ne"] = S400_MAX_AMMO_PER_SITE
	_site_tube_cursor["s400_ne"] = 0
	site_state_changed.emit("bastion_se")
	site_state_changed.emit("s400_nw")
	site_state_changed.emit("s400_ne")


# ==============================================================================
# PUBLIC SHIP VLS LAUNCH API & SHARED 0-DC IMPACT VFX (HQ-179 / FUTURE VESSELS)
# ==============================================================================
func launch_ship_vls_missile(
	launch_xf: Transform3D,
	profile: String,
	target_pos: Vector3,
	target_id: String = "",
	source_name: String = "HQ-179 Đinh Tiên Hoàng",
	enable_chase_cam: bool = false
) -> int:
	if GameState != null and GameState.cinematic_playing:
		return -1
	if InteriorManager != null and InteriorManager.is_inside_interior:
		var in_hq179_cic := (InteriorManager.current_building_id == "hq179_interior")
		var ext_view := InteriorManager.has_method("is_external_uav_pilot_view_active") and bool(InteriorManager.call("is_external_uav_pilot_view_active"))
		if not in_hq179_cic and not ext_view:
			return -1
	var raw_prof := profile.strip_edges().to_lower()
	var prof := ""
	match raw_prof:
		"oniks", "p800", "p800_oniks":
			prof = "oniks"
		"kalibr", "kalibr_nk", "3m14":
			prof = "kalibr"
		"klub_s", "klubs", "3m54", "3m54e":
			prof = "klub_s"
		"9m96e2":
			prof = "9m96e2"
		"9m96d":
			prof = "9m96d"
		_:
			return -1

	var is_sam := (prof == "9m96e2" or prof == "9m96d")
	var pool_sys := "s400" if is_sam else "bastion"
	var chosen := _acquire_missile_slot(pool_sys)
	if chosen < 0:
		return -1

	var launch_pos := launch_xf.origin
	var launch_dir := launch_xf.basis.y
	if launch_dir.length_squared() < 0.01:
		launch_dir = Vector3.UP
	else:
		launch_dir = launch_dir.normalized()
	if launch_dir.y < 0.35:
		launch_dir = Vector3.UP

	var safe_target := target_pos
	if not safe_target.is_finite():
		var ship_fwd := -launch_xf.basis.z
		ship_fwd.y = 0.0
		if ship_fwd.length_squared() < 0.01:
			ship_fwd = Vector3(0.0, 0.0, 1.0)
		else:
			ship_fwd = ship_fwd.normalized()
		if is_sam:
			safe_target = launch_pos + ship_fwd * 1400.0 + Vector3(0.0, 220.0, 0.0)
		else:
			safe_target = launch_pos + ship_fwd * 1200.0
			safe_target.y = 0.0

	var tid := target_id.strip_edges()
	var can_be_shore := (prof == "kalibr" or prof == "klub_s")
	var is_shore_launch := false
	if can_be_shore:
		if tid.begins_with("EX-SHR"):
			is_shore_launch = true
		elif tid.begins_with("EX-SEA") or tid.begins_with("EX-AIR") or tid == "drone":
			is_shore_launch = false
		else:
			is_shore_launch = _is_shore_terrain_point(safe_target)
	if tid.is_empty():
		var ex_auto := _resolve_exercise_dir()
		if ex_auto != null and ex_auto.has_method("is_exercise_active") and bool(ex_auto.call("is_exercise_active")) and ex_auto.has_method("get_nearest_alive_target"):
			if is_sam:
				var ex_air: Dictionary = ex_auto.call("get_nearest_alive_target", safe_target, "AIR") as Dictionary
				if not ex_air.is_empty():
					var ex_ap := ex_air.get("pos", safe_target) as Vector3
					if ex_ap.distance_to(safe_target) <= 240.0:
						tid = str(ex_air.get("id", ""))
						safe_target = ex_ap
			else:
				var ex_sea: Dictionary = ex_auto.call("get_nearest_alive_target", safe_target, "SEA") as Dictionary
				var ex_shr: Dictionary = ex_auto.call("get_nearest_alive_target", safe_target, "SHORE") as Dictionary if can_be_shore else {}
				var d_sea := INF
				var d_shr := INF
				if not ex_sea.is_empty():
					var ex_sp := ex_sea.get("pos", safe_target) as Vector3
					d_sea = Vector2(ex_sp.x - safe_target.x, ex_sp.z - safe_target.z).length()
				if not ex_shr.is_empty():
					var ex_shp := ex_shr.get("pos", safe_target) as Vector3
					d_shr = Vector2(ex_shp.x - safe_target.x, ex_shp.z - safe_target.z).length()
				if d_shr <= 240.0 and d_shr <= d_sea:
					tid = str(ex_shr.get("id", ""))
					safe_target = ex_shr.get("pos", safe_target) as Vector3
					is_shore_launch = true
				elif d_sea <= 240.0:
					tid = str(ex_sea.get("id", ""))
					safe_target = ex_sea.get("pos", safe_target) as Vector3
					is_shore_launch = false
	if tid.is_empty() and not is_shore_launch:
		if is_sam and _drone_state == DroneState.FLYING and safe_target.distance_to(_drone_pos) <= 180.0:
			tid = "drone"
		else:
			var c4_auto := _resolve_c4isr_ref()
			if c4_auto != null and c4_auto.has_method("find_nearest_hostile_track_id"):
				tid = str(c4_auto.call("find_nearest_hostile_track_id", "AIR" if is_sam else "SEA", safe_target, 180.0))
	var src_lbl := source_name if not source_name.is_empty() else ("Kilo 636 HQ-182" if prof == "klub_s" else "HQ-179 Đinh Tiên Hoàng")
	var m: Dictionary = _missiles[chosen]
	m["active"] = true
	m["system"] = pool_sys
	m["profile"] = prof
	m["site_id"] = "kilo636_vls" if prof == "klub_s" else "hq179_vls"
	m["is_ship_vls"] = true
	m["source_name"] = src_lbl
	m["target_id"] = tid
	m["target_pos"] = safe_target
	m["launch_dir"] = launch_dir
	m["phase"] = MissilePhase.COLD_LAUNCH
	m["phase_t"] = 0.0
	m["flight_t"] = 0.0
	m["linger_t"] = 0.0
	m["pos"] = launch_pos
	m["prev_pos"] = launch_pos
	m["launch_pos"] = launch_pos
	m["dir"] = launch_dir
	m["fin_deploy"] = 0.0
	m["thruster_active"] = false
	m["thruster_sign"] = 1.0
	m["trail_head"] = 0
	m["trail_count"] = 0
	m["trail_accum"] = 0.0
	m["target_xz"] = Vector2(safe_target.x, safe_target.z)
	m["target_label"] = tid if not tid.is_empty() else ("(%.0f, %.0f)" % [safe_target.x, safe_target.z])

	var tgt_is_barge := false
	if not is_sam and not is_shore_launch and _barge_state == BargeState.FLOATING:
		var db := Vector2(safe_target.x - _barge_xz.x, safe_target.z - _barge_xz.y).length()
		if db <= 60.0:
			tgt_is_barge = true
	m["target_is_barge"] = tgt_is_barge

	var ej_speed := 28.0
	if prof == "oniks":
		ej_speed = 28.0
		m["has_nose_cap"] = true
		m["has_cap_jettison"] = true
		m["exhaust_active"] = false
		m["exhaust_power"] = 0.0
		m["is_shore_target"] = false
		m["cruise_speed"] = ONIKS_SHIP_CRUISE_SPEED
		m["cold_dur"] = 0.95
		m["pitch_end"] = 1.80
		m["jettison_end"] = 2.10
		m["max_flight_t"] = 38.0
		m["pn_gain"] = 0.0
		m["fuse_radius"] = BASTION_IMPACT_RADIUS
		m["boost_burn_end"] = 0.0
	elif prof == "kalibr":
		ej_speed = 30.0
		m["has_nose_cap"] = false
		m["has_cap_jettison"] = false
		m["exhaust_active"] = true
		m["exhaust_power"] = 1.28
		m["is_shore_target"] = is_shore_launch
		m["cruise_speed"] = KALIBR_CRUISE_SPEED
		m["cold_dur"] = 0.85
		m["pitch_end"] = 1.85
		m["jettison_end"] = 1.85
		m["max_flight_t"] = 52.0
		m["pn_gain"] = 0.0
		m["fuse_radius"] = 14.0
		m["boost_burn_end"] = 1.85
	elif prof == "klub_s":
		ej_speed = 29.0
		m["has_nose_cap"] = false
		m["has_cap_jettison"] = false
		m["exhaust_active"] = true
		m["exhaust_power"] = 1.24
		m["is_shore_target"] = is_shore_launch
		m["cruise_speed"] = KLUB_S_CRUISE_SPEED
		m["cold_dur"] = 0.80
		m["pitch_end"] = 1.70
		m["jettison_end"] = 1.70
		m["max_flight_t"] = 48.0
		m["pn_gain"] = 0.0
		m["fuse_radius"] = 15.0
		m["boost_burn_end"] = 1.70
	elif prof == "9m96e2":
		ej_speed = 32.0
		m["has_nose_cap"] = false
		m["has_cap_jettison"] = false
		m["exhaust_active"] = false
		m["exhaust_power"] = 0.0
		m["is_shore_target"] = false
		m["cruise_speed"] = SAM_9M96E2_SPEED
		m["cold_dur"] = 0.65
		m["pitch_end"] = 1.15
		m["jettison_end"] = 1.15
		m["max_flight_t"] = 28.0
		m["pn_gain"] = SAM_9M96E2_PN_GAIN
		m["fuse_radius"] = SAM_9M96E2_FUSE_M
		m["boost_burn_end"] = 6.5
	else:
		# "9m96d" extended-range high-speed SAM
		ej_speed = 34.0
		m["has_nose_cap"] = false
		m["has_cap_jettison"] = false
		m["exhaust_active"] = false
		m["exhaust_power"] = 0.0
		m["is_shore_target"] = false
		m["cruise_speed"] = SAM_9M96D_SPEED
		m["cold_dur"] = 0.70
		m["pitch_end"] = 1.20
		m["jettison_end"] = 1.20
		m["max_flight_t"] = 36.0
		m["pn_gain"] = SAM_9M96D_PN_GAIN
		m["fuse_radius"] = SAM_9M96D_FUSE_M
		m["boost_burn_end"] = 13.0

	m["vel"] = launch_dir * ej_speed
	m["speed"] = ej_speed

	var live_tgt := _get_missile_target_pos(m)
	var d_xz := Vector2(live_tgt.x - launch_pos.x, live_tgt.z - launch_pos.z)
	if d_xz.length_squared() < 1.0:
		var fallback_fwd := -launch_xf.basis.z
		d_xz = Vector2(fallback_fwd.x, fallback_fwd.z)
		if d_xz.length_squared() < 0.01:
			d_xz = Vector2(1.0, 0.0)
	d_xz = d_xz.normalized()
	m["az_dir"] = Vector3(d_xz.x, 0.0, d_xz.y)
	m["pitch_rad"] = PI * 0.5
	m["up"] = -(m["az_dir"] as Vector3)

	_focus_missile_slot = chosen
	_spawn_cold_launch_ring(launch_pos)
	if not GameState.cinematic_playing and AudioManager != null:
		if (prof == "kalibr" or prof == "klub_s") and AudioManager.has_method("play_vls_launch"):
			AudioManager.play_vls_launch()
		elif AudioManager.has_method("play_cold_launch_thump"):
			AudioManager.play_cold_launch_thump()

	var ex_shot := _resolve_exercise_dir()
	if ex_shot != null and ex_shot.has_method("is_exercise_active") and bool(ex_shot.call("is_exercise_active")) and ex_shot.has_method("register_shot_fired"):
		var wpn_nm := "P-800 Oniks"
		if prof == "kalibr":
			wpn_nm = "Kalibr-NK"
		elif prof == "klub_s":
			wpn_nm = "3M-54 Klub-S"
		elif prof == "9m96e2":
			wpn_nm = "9M96E2 Redut"
		elif prof == "9m96d":
			wpn_nm = "9M96D Redut"
		ex_shot.call("register_shot_fired", wpn_nm, src_lbl)

	missile_launched.emit(prof, str(m["site_id"]), chosen)
	missile_phase_changed.emit(prof, "VERTICAL_BOOST" if (prof == "kalibr" or prof == "klub_s") else "COLD_LAUNCH")
	match prof:
		"oniks":
			announcement_requested.emit("[%s] PHÓNG LẠNH P-800 Oniks từ cụm UKSK! Đang xoay hướng bám mặt biển siêu thanh!" % src_lbl)
		"kalibr":
			var tgt_kind := "mục tiêu bờ đảo" if bool(m["is_shore_target"]) else "mục tiêu mặt biển"
			announcement_requested.emit("[%s] KHAI HỎA Kalibr-NK từ cụm UKSK! Hành trình bay thấp công phá %s!" % [src_lbl, tgt_kind])
		"klub_s":
			var tgt_kind_k := "mục tiêu bờ đảo" if bool(m["is_shore_target"]) else "mục tiêu mặt biển"
			announcement_requested.emit("[%s] PHÓNG TÊN LỬA HÀNH TRÌNH 3M-54 Klub-S! Bám mặt biển tăng tốc công phá %s!" % [src_lbl, tgt_kind_k])
		"9m96e2":
			announcement_requested.emit("[%s] PHÓNG LẠNH phòng không 9M96E2 (Redut)! Dẫn đường tỉ lệ 3D đánh chặn mục tiêu bay!" % src_lbl)
		_:
			announcement_requested.emit("[%s] PHÓNG LẠNH phòng không tầm xa 9M96D (Redut)! Tăng tốc đánh chặn siêu thanh!" % src_lbl)

	if enable_chase_cam and not _live_obs_active:
		var allow_chase := (GameState == null or (not GameState.cinematic_playing and not GameState.title_screen_open))
		if allow_chase and InteriorManager != null and InteriorManager.is_inside_interior:
			allow_chase = InteriorManager.has_method("is_external_uav_pilot_view_active") and bool(InteriorManager.call("is_external_uav_pilot_view_active"))
		if allow_chase:
			_activate_ship_chase_cam(chosen)

	return chosen


func _is_shore_terrain_point(p: Vector3) -> bool:
	var dl_x := p.x - 2850.0
	var dl_z := p.z + 2450.0
	if dl_x * dl_x + dl_z * dl_z < 240.0 * 240.0:
		if RuggedTrainingIslandBuilder.sample_da_lon_height(dl_x, dl_z) > 0.5:
			return true
	if OceanPhysics != null:
		if OceanPhysics.has_method("is_inside_island_plateau") and bool(OceanPhysics.call("is_inside_island_plateau", p.x, p.z, -0.04)):
			return true
		for sm: Vector4 in OceanPhysics.SAT_ISLAND_MASKS:
			if sm.z <= 0.001 or sm.w <= 0.001:
				continue
			var ex := (p.x - sm.x) / sm.z
			var ez := (p.z - sm.y) / sm.w
			if ex * ex + ez * ez <= 1.0:
				return true
	return false


func cancel_ship_missile_cam() -> void:
	if not _ship_cam_active:
		return
	_ship_cam_active = false
	_ship_cam_slot = -1
	_ship_cam_linger_timer = 0.0
	if _cam_chase != null and is_instance_valid(_cam_chase):
		_cam_chase.current = false
	var prev_c := _ship_cam_prev_camera
	_ship_cam_prev_camera = null
	_restore_ship_cam_or_fallback(prev_c)


func is_ship_missile_cam_active() -> bool:
	return _ship_cam_active


func spawn_shore_or_water_impact(world_pos: Vector3, is_shore: bool = false, scale: float = 1.0) -> void:
	var sc := clampf(scale, 0.35, 2.5)
	if is_shore:
		_spawn_vfx_event(world_pos, "shore_explosion", sc)
	else:
		var wy := OceanPhysics.sample_wave_height(world_pos.x, world_pos.z) if OceanPhysics != null else world_pos.y
		_spawn_vfx_event(Vector3(world_pos.x, wy, world_pos.z), "water_plume", sc)


func spawn_airburst_impact(world_pos: Vector3, scale: float = 1.0) -> void:
	_spawn_vfx_event(world_pos, "airburst", clampf(scale, 0.35, 2.5))


func enter_live_observation(system_type: String = "", cam_mode: int = CameraView.GROUND_CAM) -> void:
	cancel_ship_missile_cam()
	if not system_type.is_empty():
		_live_obs_system = "s400" if system_type.to_lower().begins_with("s400") else "bastion"
	_live_obs_active = true
	_cam_chase_initialized = false
	_cam_ground_initialized = false
	_cam_view = clampi(cam_mode, CameraView.GROUND_CAM, CameraView.MISSILE_NOSE_CAM)
	_update_observation_cameras(0.016, true)
	_apply_active_camera()
	live_observation_changed.emit(true, _cam_view)


func set_camera_view(cam_mode: int) -> void:
	_cam_view = clampi(cam_mode, CameraView.GROUND_CAM, CameraView.MISSILE_NOSE_CAM)
	_cam_chase_initialized = false
	if _live_obs_active:
		_update_observation_cameras(0.016, true)
		_apply_active_camera()
		live_observation_changed.emit(true, _cam_view)


func get_camera_view() -> int:
	return _cam_view


func is_live_observation_active() -> bool:
	return _live_obs_active


func exit_live_observation() -> void:
	if not _live_obs_active:
		return
	_live_obs_active = false
	for cam: Camera3D in [_cam_ground, _cam_chase, _cam_nose]:
		if cam != null and is_instance_valid(cam):
			cam.current = false
	live_observation_changed.emit(false, _cam_view)


func reset_active_engagements(reset_ammo_and_targets: bool = false) -> void:
	cancel_ship_missile_cam()
	exit_live_observation()
	_clear_all_pending_launches()
	_focus_missile_slot = -1
	_last_impact_timer = 0.0
	_last_impact_target_id = ""
	_last_impact_was_ship_vls = false
	_drone_trail_count = 0
	_drone_trail_head = 0
	_drone_trail_accum = 0.0
	_drone_trail_ages.fill(99.0)
	for m: Dictionary in _missiles:
		m["active"] = false
		m["is_ship_vls"] = false
		m["target_id"] = ""
		m["source_name"] = ""
		m["is_shore_target"] = false
		m["phase"] = MissilePhase.IDLE
		m["phase_t"] = 0.0
		m["flight_t"] = 0.0
		m["linger_t"] = 0.0
		m["trail_count"] = 0
		m["trail_head"] = 0
		m["trail_accum"] = 0.0
		m["thruster_active"] = false
		m["exhaust_active"] = false
		m["has_nose_cap"] = false
		m["fin_deploy"] = 0.0
		var ages_v: Variant = m.get("trail_ages")
		if ages_v is PackedFloat32Array:
			(ages_v as PackedFloat32Array).fill(99.0)
	for cap: Dictionary in _caps:
		cap["active"] = false
	for cr: Dictionary in _cold_rings:
		cr["active"] = false
	for ev: Dictionary in _vfx_events:
		ev["active"] = false
	if _bastion_mm_inst != null:
		_bastion_mm_inst.visible = false
	if _s400_mm_inst != null:
		_s400_mm_inst.visible = false
	if _parts_mesh != null:
		_parts_mesh.clear_surfaces()
	if _parts_mi != null:
		_parts_mi.visible = false
	if _smoke_mesh != null:
		_smoke_mesh.clear_surfaces()
	if _smoke_mi != null:
		_smoke_mi.visible = false
	if _vfx_mesh != null:
		_vfx_mesh.clear_surfaces()
	if _vfx_mi != null:
		_vfx_mi.visible = false
	if reset_ammo_and_targets:
		despawn_target_barge()
		despawn_target_drone()
		_bastion_locked = false
		_bastion_lock_is_barge = false
		_bastion_lock_label = ""
		_s400_locked = false
		# Silent full reload across all 3 sites (no sound / no toast spam on New Game or Load)
		_site_ammo["bastion_se"] = BASTION_MAX_AMMO
		_site_tube_cursor["bastion_se"] = 0
		_site_ammo["s400_nw"] = S400_MAX_AMMO_PER_SITE
		_site_tube_cursor["s400_nw"] = 0
		_site_ammo["s400_ne"] = S400_MAX_AMMO_PER_SITE
		_site_tube_cursor["s400_ne"] = 0
		elevate_site("bastion_se", false)
		elevate_site("s400_nw", false)
		elevate_site("s400_ne", false)


func get_active_camera() -> Camera3D:
	match _cam_view:
		CameraView.MISSILE_CHASE_CAM:
			return _cam_chase
		CameraView.MISSILE_NOSE_CAM:
			return _cam_nose
		_:
			return _cam_ground


func get_friendly_aircraft_contacts() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var snap: Dictionary = IslandCommandManager.get_fleet_snapshot() if IslandCommandManager != null else {}

	# 1. UAV-01 Recon Drone
	if _airfield_uav_ref != null and is_instance_valid(_airfield_uav_ref):
		var uav_root_v: Variant = _airfield_uav_ref.get("_uav01_root")
		if uav_root_v is Node3D and is_instance_valid(uav_root_v):
			var upos: Vector3 = (uav_root_v as Node3D).global_position
			list.append({
				"id": "uav01",
				"name": "UAV-01",
				"pos": upos,
				"icon": "uav",
				"airborne": upos.y > 8.0,
				"iff": "FRIENDLY",
			})

	# 2. CASA-212 Maritime Patrol Aircraft
	if _casa212_ref != null and is_instance_valid(_casa212_ref):
		var croot_v: Variant = _casa212_ref.get("_aircraft_root")
		var cpos: Vector3 = (croot_v as Node3D).global_position if (croot_v is Node3D and is_instance_valid(croot_v)) else (_casa212_ref as Node3D).global_position
		list.append({
			"id": "casa212",
			"name": "CASA-212",
			"pos": cpos,
			"icon": "plane",
			"airborne": cpos.y > 10.0,
			"iff": "FRIENDLY",
		})

	# 3. EC-225 Commander Helicopter
	if _ec225_ref != null and is_instance_valid(_ec225_ref) and _ec225_ref is Node3D:
		var epos: Vector3 = (_ec225_ref as Node3D).global_position
		list.append({
			"id": "ec225",
			"name": "EC-225",
			"pos": epos,
			"icon": "helicopter",
			"airborne": epos.y > 10.0,
			"iff": "FRIENDLY",
		})

	# 4. VN-8618 DK1 Supply Helicopter
	var dk1_pos: Vector3 = Vector3(156.0, 2.66, -266.0)
	var dk1_air: bool = false
	if _dk1_heli_ref != null and is_instance_valid(_dk1_heli_ref) and _dk1_heli_ref is Node3D:
		dk1_pos = (_dk1_heli_ref as Node3D).global_position
		dk1_air = dk1_pos.y > 10.0
	elif snap.has("dk1_heli_pos"):
		var dp_v: Variant = snap.get("dk1_heli_pos")
		if dp_v is Vector3:
			dk1_pos = dp_v as Vector3
		dk1_air = bool(snap.get("dk1_heli_airborne", false))
	list.append({
		"id": "vn8618",
		"name": "VN-8618",
		"pos": dk1_pos,
		"icon": "helicopter",
		"airborne": dk1_air,
		"iff": "FRIENDLY",
	})

	# 5. CSB 8002 SAR Helicopter (when airborne)
	if bool(snap.get("csb_heli_airborne", false)):
		var sh_v: Variant = snap.get("csb_heli_pos", Vector3.ZERO)
		if sh_v is Vector3:
			list.append({
				"id": "sar8002",
				"name": "SAR 8002",
				"pos": sh_v as Vector3,
				"icon": "helicopter",
				"airborne": true,
				"iff": "FRIENDLY",
			})

	# 6. C-295M Tactical Transport (8901) - Friendly IFF
	if _c295_transport_ref != null and is_instance_valid(_c295_transport_ref):
		var c295m_pos: Vector3 = Vector3(90.0, 2.585, -296.0)
		if _c295_transport_ref.has_method("get_aircraft_world_pos"):
			var mp_v: Variant = _c295_transport_ref.call("get_aircraft_world_pos")
			if mp_v is Vector3:
				c295m_pos = mp_v as Vector3
		elif _c295_transport_ref is Node3D:
			c295m_pos = (_c295_transport_ref as Node3D).global_position
		var c295m_air: bool = bool(_c295_transport_ref.call("is_airborne")) if _c295_transport_ref.has_method("is_airborne") else (c295m_pos.y > 10.0)
		list.append({
			"id": "c295m",
			"name": "C295-8901",
			"callsign": "C295-8901",
			"pos": c295m_pos,
			"alt_m": maxf(c295m_pos.y - 2.6, 0.0),
			"icon": "plane",
			"airborne": c295m_air,
			"active": c295m_air,
			"iff": "FRIENDLY",
		})

	# 7. C-295 AEW&C Airborne Early Warning (8904) - Friendly IFF
	if _c295_aewc_ref != null and is_instance_valid(_c295_aewc_ref):
		var aewc_pos: Vector3 = Vector3(142.0, 2.585, -296.0)
		if _c295_aewc_ref.has_method("get_aircraft_world_pos"):
			var ap_v: Variant = _c295_aewc_ref.call("get_aircraft_world_pos")
			if ap_v is Vector3:
				aewc_pos = ap_v as Vector3
		elif _c295_aewc_ref is Node3D:
			aewc_pos = (_c295_aewc_ref as Node3D).global_position
		var aewc_air: bool = bool(_c295_aewc_ref.call("is_airborne")) if _c295_aewc_ref.has_method("is_airborne") else (aewc_pos.y > 10.0)
		list.append({
			"id": "c295_aewc",
			"name": "AEWC-8904",
			"callsign": "AEWC-8904",
			"pos": aewc_pos,
			"alt_m": maxf(aewc_pos.y - 2.6, 0.0),
			"icon": "radar",
			"airborne": aewc_air,
			"active": aewc_air,
			"iff": "FRIENDLY",
		})

	# 8 & 9. Su-30MK2 QRA Fighter Pair (8581 & 8582) - Friendly IFF (lazy group "su30_fighter" / "su30_squadron" fallback)
	var j1: Node = _su30_fighter_1_ref if (_su30_fighter_1_ref != null and is_instance_valid(_su30_fighter_1_ref)) else null
	var j2: Node = _su30_fighter_2_ref if (_su30_fighter_2_ref != null and is_instance_valid(_su30_fighter_2_ref)) else null
	var tree_f := get_tree()
	if (j1 == null or j2 == null) and tree_f != null:
		var f_nodes := tree_f.get_nodes_in_group("su30_fighter")
		for fn: Node in f_nodes:
			if fn == null or not is_instance_valid(fn):
				continue
			if j1 == null and fn != j2:
				j1 = fn
			elif j2 == null and fn != j1:
				j2 = fn
		if j1 == null or j2 == null:
			var sq := tree_f.get_first_node_in_group("su30_squadron")
			if sq != null and is_instance_valid(sq) and sq.has_method("get_jet_node"):
				if j1 == null:
					var j1v: Variant = sq.call("get_jet_node", 0)
					if j1v is Node and is_instance_valid(j1v as Node) and (j1v as Node) != j2:
						j1 = j1v as Node
				if j2 == null:
					var j2v: Variant = sq.call("get_jet_node", 1)
					if j2v is Node and is_instance_valid(j2v as Node) and (j2v as Node) != j1:
						j2 = j2v as Node

	if j1 != null and is_instance_valid(j1):
		var s1_pos: Vector3 = Vector3(43.0, 2.585, -378.0)
		if j1.has_method("get_aircraft_world_pos"):
			var p1v: Variant = j1.call("get_aircraft_world_pos")
			if p1v is Vector3:
				s1_pos = p1v as Vector3
		elif j1 is Node3D:
			s1_pos = (j1 as Node3D).global_position
		var s1_alt: float = float(j1.call("get_altitude_m")) if j1.has_method("get_altitude_m") else maxf(s1_pos.y - 2.585, 0.0)
		var s1_air: bool = bool(j1.call("is_airborne")) if j1.has_method("is_airborne") else (s1_alt > 8.0)
		list.append({
			"id": "su30_1",
			"name": "SU30-8581",
			"callsign": "SU30-8581",
			"pos": s1_pos,
			"alt_m": maxf(s1_alt, 0.0),
			"icon": "fighter",
			"airborne": s1_air,
			"active": s1_air,
			"iff": "FRIENDLY",
		})

	if j2 != null and is_instance_valid(j2):
		var s2_pos: Vector3 = Vector3(77.0, 2.585, -378.0)
		if j2.has_method("get_aircraft_world_pos"):
			var p2v: Variant = j2.call("get_aircraft_world_pos")
			if p2v is Vector3:
				s2_pos = p2v as Vector3
		elif j2 is Node3D:
			s2_pos = (j2 as Node3D).global_position
		var s2_alt: float = float(j2.call("get_altitude_m")) if j2.has_method("get_altitude_m") else maxf(s2_pos.y - 2.585, 0.0)
		var s2_air: bool = bool(j2.call("is_airborne")) if j2.has_method("is_airborne") else (s2_alt > 8.0)
		list.append({
			"id": "su30_2",
			"name": "SU30-8582",
			"callsign": "SU30-8582",
			"pos": s2_pos,
			"alt_m": maxf(s2_alt, 0.0),
			"icon": "fighter",
			"airborne": s2_air,
			"active": s2_air,
			"iff": "FRIENDLY",
		})

	return list


func get_telemetry_snapshot() -> Dictionary:
	var slot := _get_primary_active_missile_slot()
	var sys := _live_obs_system
	var site_id := "bastion_se" if sys == "bastion" else _selected_s400_site
	var phase_id := "STANDBY"
	var phase_label := "Sẵn sàng khai hỏa"
	var speed_mps := 0.0
	var alt_m := 0.0
	var range_m := 0.0
	var active_flight := false

	var pending_q := _get_primary_pending_queue()
	var any_pending := not pending_q.is_empty()

	if slot >= 0 and slot < _missiles.size():
		var m: Dictionary = _missiles[slot]
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			active_flight = true
			sys = str(m["system"])
			site_id = str(m["site_id"])
			var pos: Vector3 = m["pos"] as Vector3
			var vel: Vector3 = m["vel"] as Vector3
			speed_mps = vel.length()
			alt_m = maxf(pos.y, 0.0)
			var tgt: Vector3 = _get_missile_target_pos(m)
			range_m = pos.distance_to(tgt)
			phase_id = _phase_to_id(sys, ph)
			phase_label = _phase_to_vi_label(sys, ph)
	elif any_pending:
		sys = str(pending_q["system"])
		site_id = str(pending_q["site_id"])
		phase_id = "ELEVATING"
		var el := get_site_elevation_deg(site_id)
		phase_label = "Đang nâng bệ %.0f° / 90°" % el
		if sys == "bastion":
			range_m = Vector2(174.0, -133.5).distance_to(pending_q["target_xz"] as Vector2)
		else:
			var sc := _get_site_center_xz(site_id)
			range_m = sc.distance_to(Vector2(_drone_pos.x, _drone_pos.z))
	elif _last_impact_timer > 0.0:
		sys = _last_impact_system
		phase_id = "IMPACT_DETONATION" if sys == "bastion" else "AIRBURST_DETONATION"
		phase_label = "Nổ chạm mục tiêu (32m)" if sys == "bastion" else "Đánh chặn nổ trên không!"
		alt_m = maxf(_last_impact_pos.y, 0.0)
	else:
		if sys == "bastion" and _bastion_locked:
			var txz := _barge_xz if (_bastion_lock_is_barge and _barge_state != BargeState.INACTIVE) else _bastion_lock_xz
			range_m = Vector2(174.0, -133.5).distance_to(txz)
		elif sys == "s400" and _drone_state == DroneState.FLYING:
			range_m = _get_site_center_xz(site_id).distance_to(Vector2(_drone_pos.x, _drone_pos.z))
			alt_m = _drone_pos.y

	var locked := _bastion_locked if sys == "bastion" else (_s400_locked and _drone_state == DroneState.FLYING)
	var t_label := ""
	if sys == "bastion":
		t_label = _barge_label if (_bastion_lock_is_barge and _barge_state != BargeState.INACTIVE) else _bastion_lock_label
	else:
		if _drone_state == DroneState.FLYING:
			t_label = _c4isr_air_label if (_drone_route == "c4isr" and not _c4isr_air_label.is_empty()) else ("Máy Bay Bia (%s)" % str(DRONE_ROUTE_LABELS.get(_drone_route, "")))
		else:
			t_label = "Chưa thả bia bay"

	return {
		"active": active_flight or any_pending,
		"system_type": sys,
		"site_id": site_id,
		"phase_id": phase_id,
		"phase_label": phase_label,
		"speed_mps": speed_mps,
		"mach": speed_mps / SPEED_OF_SOUND_MPS,
		"altitude_m": alt_m,
		"range_to_target_m": range_m,
		"target_locked": locked,
		"target_label": t_label,
		"cam_view": _cam_view,
		"ammo_bastion": int(_site_ammo["bastion_se"]),
		"ammo_s400_nw": int(_site_ammo["s400_nw"]),
		"ammo_s400_ne": int(_site_ammo["s400_ne"]),
		"elev_bastion": get_site_elevation_deg("bastion_se"),
		"elev_s400_nw": get_site_elevation_deg("s400_nw"),
		"elev_s400_ne": get_site_elevation_deg("s400_ne"),
		"barge_state": _barge_state,
		"drone_state": _drone_state,
		"drone_route": _drone_route,
	}


func get_radar_snapshot() -> Dictionary:
	var active_ms: Array[Dictionary] = []
	for m: Dictionary in _missiles:
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			active_ms.append({
				"system": str(m["system"]),
				"site_id": str(m["site_id"]),
				"pos": m["pos"] as Vector3,
				"vel": m["vel"] as Vector3,
				"phase": ph,
			})
	return {
		"barge_active": _barge_state != BargeState.INACTIVE,
		"barge_state": _barge_state,
		"barge_pos": _barge_pos,
		"barge_label": _barge_label,
		"bastion_locked": _bastion_locked,
		"bastion_lock_is_barge": _bastion_lock_is_barge,
		"bastion_lock_xz": _barge_xz if (_bastion_lock_is_barge and _barge_state != BargeState.INACTIVE) else _bastion_lock_xz,
		"bastion_lock_label": _bastion_lock_label,
		"drone_active": _drone_state != DroneState.INACTIVE,
		"drone_state": _drone_state,
		"drone_pos": _drone_pos,
		"drone_vel": _drone_vel,
		"drone_route": _drone_route,
		"s400_locked": _s400_locked and _drone_state == DroneState.FLYING,
		"selected_s400_site": _selected_s400_site,
		"active_missiles": active_ms,
		"friendly_aircraft": get_friendly_aircraft_contacts(),
	}


func get_active_draw_call_estimate() -> int:
	var dc: int = 0
	if _barge_mi != null and _barge_mi.visible:
		dc += 1
	if _drone_mi != null and _drone_mi.visible:
		dc += 1
	if _bastion_mm_inst != null and _bastion_mm_inst.visible:
		dc += 1
	if _s400_mm_inst != null and _s400_mm_inst.visible:
		dc += 1
	if _parts_mi != null and _parts_mi.visible:
		dc += 1
	if _smoke_mi != null and _smoke_mi.visible:
		dc += 1
	if _vfx_mi != null and _vfx_mi.visible:
		dc += 1
	return dc


# ==============================================================================
# MAIN SIMULATION LOOP (0 RUNTIME ALLOCATIONS!)
# ==============================================================================
func _has_any_active_simulation() -> bool:
	if _live_obs_active or _ship_cam_active or _last_impact_timer > 0.0:
		return true
	if _barge_state != BargeState.INACTIVE:
		return true
	if _drone_state != DroneState.INACTIVE or _drone_trail_count > 0:
		return true
	if _has_any_pending_launch() or _has_any_active_missile():
		return true
	for cap: Dictionary in _caps:
		if bool(cap["active"]):
			return true
	for ring: Dictionary in _cold_rings:
		if bool(ring["active"]):
			return true
	for ev: Dictionary in _vfx_events:
		if bool(ev["active"]):
			return true
	return false


func _clear_dynamic_fx_idle_once() -> void:
	if _parts_mesh != null:
		_parts_mesh.clear_surfaces()
	if _parts_mi != null and _parts_mi.visible:
		_parts_mi.visible = false
	if _smoke_mesh != null:
		_smoke_mesh.clear_surfaces()
	if _smoke_mi != null and _smoke_mi.visible:
		_smoke_mi.visible = false
	if _vfx_mesh != null:
		_vfx_mesh.clear_surfaces()
	if _vfx_mi != null and _vfx_mi.visible:
		_vfx_mi.visible = false
	if _bastion_mm_inst != null and _bastion_mm_inst.visible:
		_bastion_mm_inst.visible = false
	if _s400_mm_inst != null and _s400_mm_inst.visible:
		_s400_mm_inst.visible = false


func _process(delta: float) -> void:
	if not _has_any_active_simulation():
		if _had_active_fx:
			_had_active_fx = false
			_clear_dynamic_fx_idle_once()
		return
	_had_active_fx = true
	var dt := minf(delta, 0.05)
	_sim_time += dt
	if _last_impact_timer > 0.0:
		_last_impact_timer = maxf(0.0, _last_impact_timer - dt)

	_tick_pending_launch(dt)
	_tick_target_barge(dt)
	_tick_target_drone(dt)
	_tick_missiles(dt)
	_tick_jettisoned_caps(dt)
	_tick_cold_rings(dt)
	_tick_vfx_events(dt)

	if _live_obs_active:
		_update_observation_cameras(dt, false)
	elif _ship_cam_active:
		_update_ship_chase_camera(dt, false)

	_sync_missile_multimeshes()
	_rebuild_dynamic_immediate_meshes()

	_telemetry_emit_accum += dt
	if _telemetry_emit_accum >= 0.08:
		_telemetry_emit_accum = 0.0
		if _live_obs_active or _has_any_pending_launch() or _has_any_active_missile():
			telemetry_updated.emit(get_telemetry_snapshot())


func _has_any_pending_launch() -> bool:
	for site_id: String in PENDING_SITE_IDS:
		var q: Dictionary = _pending_by_site[site_id]
		if bool(q["active"]) and int(q["count"]) > 0:
			return true
	return false


func _get_primary_pending_queue() -> Dictionary:
	var preferred_site := "bastion_se" if _live_obs_system == "bastion" else _selected_s400_site
	if _pending_by_site.has(preferred_site):
		var pq: Dictionary = _pending_by_site[preferred_site]
		if bool(pq["active"]) and int(pq["count"]) > 0:
			return pq
	for site_id: String in PENDING_SITE_IDS:
		var q: Dictionary = _pending_by_site[site_id]
		if bool(q["active"]) and int(q["count"]) > 0:
			return q
	return {}


func _cancel_pending_for_site(site_id: String) -> void:
	if not _pending_by_site.has(site_id):
		return
	var q: Dictionary = _pending_by_site[site_id]
	q["active"] = false
	q["count"] = 0
	q["stagger"] = 0.0
	q["target_id"] = ""
	q["target_pos"] = Vector3.ZERO


func _clear_all_pending_launches() -> void:
	for site_id: String in PENDING_SITE_IDS:
		_cancel_pending_for_site(site_id)


func _tick_pending_launch(dt: float) -> void:
	for site_id: String in PENDING_SITE_IDS:
		_tick_pending_site(site_id, dt)


func _tick_pending_site(site_id: String, dt: float) -> void:
	if not _pending_by_site.has(site_id):
		return
	var q: Dictionary = _pending_by_site[site_id]
	if not bool(q["active"]) or int(q["count"]) <= 0:
		q["active"] = false
		return
	if not is_site_ready(site_id):
		return
	var stag: float = float(q["stagger"])
	if stag > 0.0:
		q["stagger"] = maxf(0.0, stag - dt)
		return
	var q_txz := q["target_xz"] as Vector2
	var q_tpos := q.get("target_pos", Vector3(q_txz.x, 0.0, q_txz.y)) as Vector3
	var q_tid := str(q.get("target_id", ""))
	var launched := _spawn_missile_from_pool(
		str(q["system"]),
		site_id,
		bool(q["target_is_barge"]),
		q_txz,
		str(q["target_label"]),
		q_tid,
		q_tpos
	)
	if launched:
		var rem: int = int(q["count"]) - 1
		q["count"] = rem
		if rem > 0:
			q["stagger"] = 0.78
		else:
			q["active"] = false
	else:
		q["active"] = false


func _acquire_missile_slot(pool_sys: String) -> int:
	var start_idx := 0 if pool_sys == "bastion" else BASTION_POOL_SIZE
	var end_idx := BASTION_POOL_SIZE if pool_sys == "bastion" else TOTAL_MISSILE_SLOTS
	# Pass 1: Prefer completely IDLE slot so lingering smoke trails are preserved
	for i: int in range(start_idx, end_idx):
		if int(_missiles[i]["phase"]) == MissilePhase.IDLE:
			return i
	# Pass 2: Reuse oldest DETONATED_LINGER slot if pool is busy
	var oldest_idx := -1
	var oldest_linger := -1.0
	for i: int in range(start_idx, end_idx):
		if int(_missiles[i]["phase"]) == MissilePhase.DETONATED_LINGER:
			var lt: float = float(_missiles[i]["linger_t"])
			if lt > oldest_linger:
				oldest_linger = lt
				oldest_idx = i
	return oldest_idx


func _spawn_missile_from_pool(
	sys_type: String,
	site_id: String,
	target_is_barge: bool,
	target_xz: Vector2,
	target_label: String,
	target_id: String = "",
	target_pos: Vector3 = Vector3.ZERO
) -> bool:
	var chosen := _acquire_missile_slot(sys_type)
	if chosen < 0:
		return false
	var ammo: int = int(_site_ammo.get(site_id, 0))
	if ammo <= 0:
		return false

	# Advance tube cursor across the site's 2 TEL launchers
	var cursor: int = int(_site_tube_cursor.get(site_id, 0))
	var tel_idx: int = 0
	var tube_idx: int = 0
	if sys_type == "bastion":
		# Alternate TEL 0 & TEL 1 so a 2-missile salvo launches cleanly from both trucks!
		tel_idx = cursor % 2
		tube_idx = (cursor / 2) % 2
	else:
		tel_idx = (cursor / 4) % 2
		tube_idx = cursor % 4
	_site_tube_cursor[site_id] = cursor + 1
	_site_ammo[site_id] = ammo - 1
	site_state_changed.emit(site_id)

	var muzzle_xf := Transform3D(Basis.IDENTITY, Vector3(174.0, 12.98, -133.5))
	if _marine_base != null and is_instance_valid(_marine_base):
		muzzle_xf = _marine_base.get_tube_muzzle_world_transform(site_id, tel_idx, tube_idx)
	elif sys_type == "s400":
		var sx: float = -231.0 if site_id == "s400_nw" else 231.0
		muzzle_xf = Transform3D(Basis.IDENTITY, Vector3(sx, 12.33, -281.0))

	var m: Dictionary = _missiles[chosen]
	var is_ex_tgt := target_id.begins_with("EX-")
	m["active"] = true
	m["system"] = sys_type
	m["profile"] = sys_type
	m["site_id"] = site_id
	m["is_ship_vls"] = false
	m["source_name"] = "BASTION-P" if sys_type == "bastion" else "S-400"
	m["target_id"] = target_id
	m["target_pos"] = target_pos if (is_ex_tgt or target_pos.length_squared() > 0.01) else Vector3(target_xz.x, 0.0, target_xz.y)
	m["launch_dir"] = Vector3.UP
	m["is_shore_target"] = false
	m["has_cap_jettison"] = (sys_type == "bastion")
	m["cruise_speed"] = BASTION_CRUISE_SPEED if sys_type == "bastion" else S400_INTERCEPT_SPEED
	m["cold_dur"] = BASTION_COLD_DUR if sys_type == "bastion" else S400_COLD_DUR
	m["pitch_end"] = BASTION_PITCH_END if sys_type == "bastion" else S400_PITCH_END
	m["jettison_end"] = BASTION_JETTISON_END if sys_type == "bastion" else S400_PITCH_END
	m["pn_gain"] = S400_PN_GAIN
	m["fuse_radius"] = BASTION_IMPACT_RADIUS if sys_type == "bastion" else S400_PROXIMITY_FUSE_M
	m["max_flight_t"] = (34.0 if is_ex_tgt else 28.0) if sys_type == "bastion" else (28.0 if is_ex_tgt else 20.0)
	m["boost_burn_end"] = 0.0
	m["phase"] = MissilePhase.COLD_LAUNCH
	m["phase_t"] = 0.0
	m["flight_t"] = 0.0
	m["pos"] = muzzle_xf.origin
	m["prev_pos"] = muzzle_xf.origin
	m["launch_pos"] = muzzle_xf.origin
	var ej_speed: float = 26.8 if sys_type == "bastion" else 32.0
	m["vel"] = Vector3(0.0, ej_speed, 0.0)
	m["dir"] = Vector3.UP
	m["up"] = Vector3.FORWARD
	m["speed"] = ej_speed
	m["fin_deploy"] = 0.0
	m["has_nose_cap"] = (sys_type == "bastion")
	m["thruster_active"] = false
	m["thruster_sign"] = 1.0
	m["exhaust_active"] = false
	m["exhaust_power"] = 0.0
	m["target_is_barge"] = target_is_barge
	m["target_xz"] = target_xz
	m["target_label"] = target_label
	m["trail_head"] = 0
	m["trail_count"] = 0
	m["trail_accum"] = 0.0
	m["linger_t"] = 0.0

	# Compute initial azimuth toward target for clean vertical -> pitchover basis
	var tgt_p := _get_missile_target_pos(m)
	var d_xz := Vector2(tgt_p.x - muzzle_xf.origin.x, tgt_p.z - muzzle_xf.origin.z)
	if d_xz.length_squared() < 1.0:
		d_xz = Vector2(1.0, 0.0) if sys_type == "bastion" else Vector2(0.0, -1.0)
	else:
		d_xz = d_xz.normalized()
	m["az_dir"] = Vector3(d_xz.x, 0.0, d_xz.y)
	m["pitch_rad"] = PI * 0.5
	m["up"] = -(m["az_dir"] as Vector3)

	_focus_missile_slot = chosen
	_spawn_cold_launch_ring(muzzle_xf.origin)
	if not GameState.cinematic_playing and AudioManager != null and AudioManager.has_method("play_cold_launch_thump"):
		AudioManager.play_cold_launch_thump()

	var ex_dir_s := _resolve_exercise_dir()
	if ex_dir_s != null and ex_dir_s.has_method("is_exercise_active") and bool(ex_dir_s.call("is_exercise_active")) and ex_dir_s.has_method("register_shot_fired"):
		if sys_type == "bastion":
			ex_dir_s.call("register_shot_fired", "Bastion-P Oniks", "BASTION-P SE")
		else:
			ex_dir_s.call("register_shot_fired", "S-400 48N6E3", "S-400 TB" if site_id == "s400_nw" else "S-400 ĐB")

	missile_launched.emit(sys_type, site_id, chosen)
	missile_phase_changed.emit(sys_type, "COLD_LAUNCH")
	if sys_type == "bastion":
		announcement_requested.emit("[BASTION-P] PHÓNG LẠNH P-800 Oniks từ ống #%d! Đang bật động cơ xoay hướng!" % (tube_idx + 1))
	else:
		announcement_requested.emit("[S-400] PHÓNG LẠNH tên lửa đánh chặn 48N6E3! Đang khóa dẫn đường tỉ lệ 3D!")
	return true


# ==============================================================================
# TARGET BARGE (4-PT BUOYANCY + SINKING + CLEAN AUTO-RECOVERY)
# ==============================================================================
func _tick_target_barge(dt: float) -> void:
	if _barge_state == BargeState.INACTIVE or _barge_mi == null:
		return
	_barge_state_t += dt

	if _barge_state == BargeState.SINKING:
		var u := clampf(_barge_state_t / 7.5, 0.0, 1.0)
		var ease_u := u * u * (3.0 - 2.0 * u)
		_barge_heel_rad = lerpf(0.0, deg_to_rad(38.0), clampf(_barge_state_t / 3.8, 0.0, 1.0))
		_barge_pitch_extra = lerpf(0.0, deg_to_rad(-16.0), ease_u)
		_barge_sink_depth = lerpf(0.0, 10.8, ease_u)
		if _barge_state_t >= 9.2:
			if _barge_is_c4isr:
				despawn_target_barge()
				return
			_barge_state = BargeState.RECOVERING
			_barge_state_t = 0.0
	elif _barge_state == BargeState.RECOVERING:
		var u := clampf(_barge_state_t / 2.8, 0.0, 1.0)
		var ease_u := u * u * (3.0 - 2.0 * u)
		_barge_heel_rad = lerpf(deg_to_rad(38.0), 0.0, ease_u)
		_barge_pitch_extra = lerpf(deg_to_rad(-16.0), 0.0, ease_u)
		_barge_sink_depth = lerpf(10.8, 0.0, ease_u)
		if u >= 1.0:
			_barge_state = BargeState.FLOATING
			_barge_state_t = 0.0
			_barge_heel_rad = 0.0
			_barge_pitch_extra = 0.0
			_barge_sink_depth = 0.0
			announcement_requested.emit("[BASTION-P] Bia tàu mục tiêu đã nổi cân bằng trở lại, sẵn sàng đợt bắn mới!")

	var fwd_xz := Vector2(-sin(_barge_yaw), -cos(_barge_yaw))
	var right_xz := Vector2(cos(_barge_yaw), -sin(_barge_yaw))
	var buoy := Vector4.ZERO
	if OceanPhysics != null:
		buoy = OceanPhysics.sample_vessel_buoyancy_4pt(_barge_xz, fwd_xz, right_xz, 22.0, 6.0)
	_barge_pos = Vector3(_barge_xz.x, buoy.x - _barge_sink_depth, _barge_xz.y)
	_barge_mi.global_position = _barge_pos
	var pitch_r := clampf(buoy.y, -0.22, 0.22) + _barge_pitch_extra
	var roll_r := clampf(buoy.z, -0.24, 0.24) + _barge_heel_rad
	_barge_mi.rotation = Vector3(pitch_r, _barge_yaw, roll_r)


# ==============================================================================
# TARGET PRACTICE DRONE (SAFE NORTH OFFSHORE CORRIDOR + SHOT-DOWN SPIRAL)
# ==============================================================================
func _evaluate_drone_route_position(t: float, reset_prev: bool = false) -> void:
	var target_p := Vector3(0.0, 210.0, -1100.0)
	match _drone_route:
		"crossing":
			# Smooth wide East <-> West crossing racetrack in north offshore corridor z in [-1260, -900]
			var w := t * 0.088
			var x := sin(w) * 900.0
			var z := -1080.0 + sin(w * 2.0) * 165.0
			var y := 208.0 + sin(w * 1.5 + 0.4) * 22.0
			target_p = Vector3(x, clampf(y, DRONE_MIN_Y, DRONE_MAX_Y), clampf(z, DRONE_MIN_Z, DRONE_MAX_Z))
		"inbound":
			# Loops from deep north (-1580) diving inbound toward -690, then banks smoothly back north
			var cyc := fposmod(t * 0.048, 1.0)
			var ang := cyc * TAU
			var z := -1135.0 - cos(ang) * 445.0
			var x := sin(ang) * 460.0
			var y := 215.0 - cos(ang) * 36.0
			target_p = Vector3(x, clampf(y, DRONE_MIN_Y, DRONE_MAX_Y), clampf(z, DRONE_MIN_Z, DRONE_MAX_Z))
		"c4isr":
			# Starts right at C4ISR handoff origin & heading, smoothly orbiting inside safe north corridor
			var w := t * 0.145
			var fwd := Vector2(sin(_c4isr_air_heading_rad), -cos(_c4isr_air_heading_rad))
			var right := Vector2(-fwd.y, fwd.x)
			var rx := 340.0
			var rz := 210.0
			var off_2d := fwd * (sin(w) * rx) + right * ((1.0 - cos(w)) * rz * 0.5)
			var x := clampf(_c4isr_air_origin.x + off_2d.x, -1250.0, 1250.0)
			var z := clampf(_c4isr_air_origin.z + off_2d.y, DRONE_MIN_Z, DRONE_MAX_Z)
			var y := clampf(_c4isr_air_origin.y + sin(w * 1.6) * 18.0, DRONE_MIN_Y, DRONE_MAX_Y)
			target_p = Vector3(x, y, z)
		_:
			# "orbit": smooth circular offshore north orbit centered at (0, 215, -1120)
			var w := t * 0.145
			var x := cos(w) * 520.0
			var z := -1120.0 + sin(w) * 350.0
			var y := 215.0 + sin(w * 2.0) * 24.0
			target_p = Vector3(x, clampf(y, DRONE_MIN_Y, DRONE_MAX_Y), clampf(z, DRONE_MIN_Z, DRONE_MAX_Z))

	if reset_prev:
		_drone_pos = target_p
		_drone_prev_pos = target_p
		var next_t := t + 0.05
		_drone_t = next_t
		_evaluate_drone_route_position(next_t, false)
		var est_vel := (_drone_pos - target_p) / 0.05
		_drone_pos = target_p
		_drone_prev_pos = target_p
		_drone_vel = est_vel
		_drone_t = t
	else:
		_drone_pos = target_p


func _tick_target_drone(dt: float) -> void:
	# Age drone damage smoke trail points BEFORE DroneState.INACTIVE early return so smoke always fades cleanly!
	if _drone_trail_count > 0:
		var any_alive := false
		for i: int in range(_drone_trail_count):
			var idx := posmod(_drone_trail_head - 1 - i, DRONE_TRAIL_MAX_PTS)
			var next_age := _drone_trail_ages[idx] + dt
			_drone_trail_ages[idx] = next_age
			if next_age < 3.8:
				any_alive = true
		if not any_alive:
			_drone_trail_count = 0

	if _drone_state == DroneState.INACTIVE or _drone_mi == null:
		return

	if _drone_state == DroneState.FLYING:
		_drone_prev_pos = _drone_pos
		_drone_t += dt
		_evaluate_drone_route_position(_drone_t, false)
		if dt > 0.0001:
			var new_vel := (_drone_pos - _drone_prev_pos) / dt
			var old_horiz := Vector2(_drone_vel.x, _drone_vel.z).normalized()
			var new_horiz := Vector2(new_vel.x, new_vel.z).normalized()
			var turn_cross := old_horiz.x * new_horiz.y - old_horiz.y * new_horiz.x
			var target_roll := clampf(turn_cross * 16.0, -0.68, 0.68)
			_drone_roll = lerpf(_drone_roll, target_roll, clampf(dt * 4.5, 0.0, 1.0))
			_drone_vel = new_vel
		if _drone_vel.length_squared() > 1.0:
			var d := _drone_vel.normalized()
			_drone_yaw = atan2(-d.x, -d.z)
			_drone_pitch = asin(clampf(d.y, -0.95, 0.95))
		_drone_mi.global_position = _drone_pos
		_drone_mi.basis = _make_dir_basis(_drone_vel.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, _drone_roll)
	elif _drone_state == DroneState.SHOT_DOWN:
		_drone_shot_t += dt
		_drone_vel.y -= 28.0 * dt
		# Spiraling loss of control toward northern sea
		var spin_basis := Basis(Vector3.UP, dt * 1.35)
		var h_vel := Vector3(_drone_vel.x, 0.0, _drone_vel.z) * (1.0 - minf(dt * 0.25, 0.2))
		h_vel = spin_basis * h_vel
		_drone_vel = Vector3(h_vel.x, _drone_vel.y, h_vel.z)
		_drone_pos += _drone_vel * dt
		_drone_roll += dt * 4.6
		_drone_mi.global_position = _drone_pos
		_drone_mi.basis = _make_dir_basis(_drone_vel.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, _drone_roll)

		# Sample dense burning smoke ribbon behind falling target drone
		_drone_trail_accum += dt
		if _drone_trail_accum >= 0.055:
			_drone_trail_accum = 0.0
			_drone_trail_pts[_drone_trail_head] = _drone_pos
			_drone_trail_ages[_drone_trail_head] = 0.0
			_drone_trail_head = (_drone_trail_head + 1) % DRONE_TRAIL_MAX_PTS
			_drone_trail_count = mini(_drone_trail_count + 1, DRONE_TRAIL_MAX_PTS)

		var wave_y := OceanPhysics.sample_wave_height(_drone_pos.x, _drone_pos.z) if OceanPhysics != null else 0.0
		if _drone_pos.y <= wave_y + 1.0 or _drone_shot_t > 9.5:
			_spawn_vfx_event(Vector3(_drone_pos.x, wave_y, _drone_pos.z), "splash")
			_drone_state = DroneState.INACTIVE
			_drone_mi.visible = false
			_s400_locked = false


# ==============================================================================
# AUTHENTIC COLD-LAUNCH VECTOR MISSILE PHYSICS (BASTION-P 6-PHASE & S-400 5-PHASE)
# ==============================================================================
func _tick_missiles(dt: float) -> void:
	for i: int in range(_missiles.size()):
		var m: Dictionary = _missiles[i]
		var ph: int = int(m["phase"])
		if ph == MissilePhase.IDLE:
			continue

		# Age existing smoke trail points
		var ages: PackedFloat32Array = m["trail_ages"]
		var cnt: int = int(m["trail_count"])
		var head: int = int(m["trail_head"])
		for k: int in range(cnt):
			var idx := posmod(head - 1 - k, TRAIL_MAX_PTS)
			ages[idx] += dt

		if ph == MissilePhase.DETONATED_LINGER:
			var lt: float = float(m["linger_t"]) + dt
			m["linger_t"] = lt
			if lt >= TRAIL_MAX_AGE:
				m["phase"] = MissilePhase.IDLE
				m["active"] = false
				m["trail_count"] = 0
			continue

		var sys: String = str(m["system"])
		if sys == "bastion":
			_tick_bastion_missile(i, m, dt)
		else:
			_tick_s400_missile(i, m, dt)


func _tick_bastion_missile(slot_idx: int, m: Dictionary, dt: float) -> void:
	var ft: float = float(m["flight_t"]) + dt
	m["flight_t"] = ft
	var pos: Vector3 = m["pos"] as Vector3
	m["prev_pos"] = pos
	var az: Vector3 = m["az_dir"] as Vector3
	var ph: int = int(m["phase"])
	var prof: String = str(m["profile"])
	var is_kalibr: bool = (prof == "kalibr" or prof == "klub_s")
	var is_shore: bool = bool(m["is_shore_target"])
	var cold_dur: float = float(m["cold_dur"])
	var pitch_end: float = float(m["pitch_end"])
	var jettison_end: float = float(m["jettison_end"])
	var cruise_spd: float = float(m["cruise_speed"])
	var max_ft: float = float(m["max_flight_t"])
	var launch_dir: Vector3 = (m["launch_dir"] as Vector3).normalized()

	# Dynamically update azimuth toward target (barge / C4ISR sea bogey / shore GPS)
	var tgt_pos := _get_missile_target_pos(m)
	var to_tgt_xz := Vector3(tgt_pos.x - pos.x, 0.0, tgt_pos.z - pos.z)
	var dist_xz := to_tgt_xz.length()
	if dist_xz > 4.0:
		az = to_tgt_xz / dist_xz
		m["az_dir"] = az

	# PHASE 2: COLD_LAUNCH / KALIBR VERTICAL_BOOST
	if ft < cold_dur:
		var vel: Vector3 = m["vel"] as Vector3
		if is_kalibr:
			# Hot vertical UKSK booster launch accelerating cleanly above flagship mast
			vel += launch_dir * 34.0 * dt
			vel.y -= 9.81 * dt
			pos += vel * dt
			var cur_d := vel.normalized() if vel.length_squared() > 0.25 else launch_dir
			m["pos"] = pos
			m["vel"] = vel
			m["speed"] = vel.length()
			m["dir"] = cur_d
			m["up"] = -az
			m["pitch_rad"] = PI * 0.5
			m["thruster_active"] = false
			m["exhaust_active"] = true
			m["exhaust_power"] = 1.28 + 0.12 * sin(_sim_time * 40.0)
			_sample_missile_trail(m, pos - cur_d * 4.3, 0.95, 1, dt)
		else:
			# Vertical pneumatic cold ejection, main ramjet OFF!
			vel.y -= 9.81 * dt
			pos += vel * dt
			m["pos"] = pos
			m["vel"] = vel
			m["speed"] = vel.length()
			m["dir"] = launch_dir
			m["up"] = -az
			m["pitch_rad"] = PI * 0.5
			m["thruster_active"] = false
			m["exhaust_active"] = false
			m["exhaust_power"] = 0.0
			_sample_missile_trail(m, pos - launch_dir * 4.2, 0.72, 0, dt)
		return

	# PHASE 3: PITCH_OVER_THRUSTERS (or Kalibr smooth booster pitchover)
	if ft < pitch_end:
		if ph != MissilePhase.PITCH_OVER_THRUSTERS:
			m["phase"] = MissilePhase.PITCH_OVER_THRUSTERS
			missile_phase_changed.emit(prof, "PITCH_OVER_THRUSTERS")
			if not GameState.cinematic_playing and AudioManager != null:
				if not is_kalibr and AudioManager.has_method("play_attitude_thruster"):
					AudioManager.play_attitude_thruster()
				elif is_kalibr and AudioManager.has_method("play_ramjet_ignition"):
					AudioManager.play_ramjet_ignition()
		var u := clampf((ft - cold_dur) / maxf(pitch_end - cold_dur, 0.05), 0.0, 1.0)
		var smooth_u := u * u * (3.0 - 2.0 * u)
		var end_pitch := -0.04 if is_kalibr else -0.14
		var pitch_rad := lerpf(PI * 0.5, end_pitch, smooth_u)
		m["pitch_rad"] = pitch_rad
		var cur_fwd := (az * cos(pitch_rad) + Vector3.UP * sin(pitch_rad)).normalized()
		var cur_up := (Vector3.UP * cos(pitch_rad) - az * sin(pitch_rad)).normalized()
		if is_kalibr:
			var spd_k := lerpf(float(m["speed"]), 122.0, clampf(dt * 3.4, 0.0, 1.0))
			var vel_k := cur_fwd * spd_k
			pos += vel_k * dt
			m["pos"] = pos
			m["vel"] = vel_k
			m["speed"] = spd_k
			m["dir"] = cur_fwd
			m["up"] = cur_up
			m["fin_deploy"] = smooth_u
			m["thruster_active"] = false
			m["exhaust_active"] = true
			m["exhaust_power"] = lerpf(1.22, 0.85, u)
			_sample_missile_trail(m, pos - cur_fwd * 4.3, 0.92, 1, dt)
		else:
			var vel: Vector3 = m["vel"] as Vector3
			vel.y = lerpf(vel.y, -2.5, clampf(dt * 3.0, 0.0, 1.0))
			vel.x = lerpf(vel.x, az.x * 18.0, clampf(dt * 2.2, 0.0, 1.0))
			vel.z = lerpf(vel.z, az.z * 18.0, clampf(dt * 2.2, 0.0, 1.0))
			pos += vel * dt
			m["pos"] = pos
			m["vel"] = vel
			m["speed"] = vel.length()
			m["dir"] = cur_fwd
			m["up"] = cur_up
			m["thruster_active"] = true
			# First 68%: main steering jet firing +cur_up (pushes nose down onto azimuth); last 32%: counter-arrest pulse!
			m["thruster_sign"] = 1.0 if u < 0.68 else -1.0
			m["exhaust_active"] = false
			m["exhaust_power"] = 0.0
			_sample_missile_trail(m, pos - cur_fwd * 4.2, 0.85, 0, dt)
		return

	# PHASE 4: NOSE_CAP_JETTISON (Bastion-P & P-800 Oniks only; Kalibr transitions straight to cruise!)
	if bool(m["has_cap_jettison"]) and ft < jettison_end:
		if ph != MissilePhase.NOSE_CAP_JETTISON:
			m["phase"] = MissilePhase.NOSE_CAP_JETTISON
			m["has_nose_cap"] = false
			m["thruster_active"] = false
			var cf: Vector3 = m["dir"] as Vector3
			var cu: Vector3 = m["up"] as Vector3
			_spawn_jettisoned_nose_cap(pos + cf * 4.45, m["vel"] as Vector3, cf, cu)
			missile_phase_changed.emit(prof, "NOSE_CAP_JETTISON")
			if not GameState.cinematic_playing and AudioManager != null and AudioManager.has_method("play_ramjet_ignition"):
				AudioManager.play_ramjet_ignition()
		var u := clampf((ft - pitch_end) / maxf(jettison_end - pitch_end, 0.05), 0.0, 1.0)
		m["fin_deploy"] = clampf(u * 1.15, 0.0, 1.0)
		var spd := lerpf(float(m["speed"]), 125.0, clampf(dt * 5.8, 0.0, 1.0))
		var cur_fwd := (az * cos(-0.16) + Vector3.UP * sin(-0.16)).normalized()
		var vel := cur_fwd * spd
		pos += vel * dt
		m["pos"] = pos
		m["vel"] = vel
		m["speed"] = spd
		m["dir"] = cur_fwd
		m["up"] = Vector3.UP
		m["thruster_active"] = false
		m["exhaust_active"] = true
		m["exhaust_power"] = lerpf(0.6, 1.35, u)
		_sample_missile_trail(m, pos - cur_fwd * 4.4, 1.15, 1, dt)
		return

	# PHASE 5: SEA_SKIMMING_CRUISE (Bastion 240 m/s, Oniks 260 m/s, Kalibr 185 m/s w/ terminal steep dive!)
	if ph != MissilePhase.SEA_SKIMMING_CRUISE:
		m["phase"] = MissilePhase.SEA_SKIMMING_CRUISE
		m["fin_deploy"] = 1.0
		m["thruster_active"] = false
		missile_phase_changed.emit(prof, "SEA_SKIMMING_CRUISE")

	var wave_y: float = OceanPhysics.sample_wave_height(pos.x, pos.z) if OceanPhysics != null else 0.0
	var prev_pos := pos
	var move_dir := az
	var spd := float(m["speed"])

	if is_kalibr:
		# Kalibr-NK / 3M-54 Klub-S: low-altitude terrain/sea-skimming cruise (~16-24m) + terminal dive/sprint!
		var in_terminal_dive := dist_xz < 240.0
		var term_spd := KLUB_S_SPRINT_SPEED if prof == "klub_s" else KALIBR_DIVE_SPEED
		var target_spd := term_spd if in_terminal_dive else cruise_spd
		spd = move_toward(spd, target_spd, 140.0 * dt)
		if in_terminal_dive:
			var aim_pt := tgt_pos if is_shore else Vector3(tgt_pos.x, maxf(wave_y + 1.0, 1.0), tgt_pos.z)
			var to_aim := aim_pt - pos
			if to_aim.length_squared() > 1.0:
				var desired_dir := to_aim.normalized()
				var blended := (m["dir"] as Vector3).lerp(desired_dir, clampf(dt * 7.5, 0.0, 1.0))
				move_dir = blended.normalized() if blended.length_squared() > 0.001 else desired_dir
			else:
				move_dir = az
		else:
			var base_skim_y := clampf(maxf(wave_y + 18.0, 20.0), KALIBR_CRUISE_ALT_MIN, maxf(KALIBR_CRUISE_ALT_MAX, wave_y + 18.0))
			var desired_y := base_skim_y
			if is_shore and dist_xz < 750.0:
				# Pop-up clearance above rugged island terrain (e.g. Dao Da Lon ~30m peaks) before terminal dive!
				var popup_t := clampf((750.0 - dist_xz) / 400.0, 0.0, 1.0)
				var ridge_clear_y := maxf(base_skim_y, tgt_pos.y + 24.0)
				desired_y = lerpf(base_skim_y, ridge_clear_y, popup_t)
			var vy_cmd := clampf((desired_y - pos.y) * 2.6, -34.0, 34.0)
			move_dir = Vector3(az.x * spd, vy_cmd, az.z * spd).normalized()
		var vel := move_dir * spd
		pos += vel * dt
		if not is_shore and not in_terminal_dive:
			var min_y_k := maxf(wave_y + 3.0, 3.2)
			if pos.y < min_y_k:
				pos.y = min_y_k
		m["pos"] = pos
		m["vel"] = vel
		m["speed"] = spd
		m["dir"] = move_dir
		m["up"] = Vector3.UP
		m["exhaust_active"] = true
		m["exhaust_power"] = 0.86 + 0.10 * sin(_sim_time * 36.0)
		_sample_missile_trail(m, pos - move_dir * 4.4, 0.82, 1, dt)

		if is_shore:
			var seg_d3 := _closest_point_dist_3d(prev_pos, pos, tgt_pos)
			var hit_xz := _closest_point_dist_xz(prev_pos, pos, tgt_pos)
			if seg_d3 <= 14.0 or (hit_xz <= 18.0 and pos.y <= tgt_pos.y + 4.5):
				_detonate_bastion_missile(slot_idx, m, tgt_pos, false)
			elif ft > max_ft:
				_detonate_bastion_missile(slot_idx, m, pos, true)
		else:
			var seg_dist_k := _closest_point_dist_xz(prev_pos, pos, tgt_pos)
			var hit_rad_k := BASTION_BARGE_HIT_RADIUS * 0.65 if bool(m["target_is_barge"]) else 16.0
			if seg_dist_k <= hit_rad_k:
				_detonate_bastion_missile(slot_idx, m, Vector3(tgt_pos.x, maxf(wave_y, 0.0), tgt_pos.z), false)
			elif ft > max_ft:
				_detonate_bastion_missile(slot_idx, m, pos, true)
		return

	# Bastion-P / Ship P-800 Oniks supersonic sea-skimming cruise
	spd = move_toward(spd, cruise_spd, 175.0 * dt)
	var sea_skim_y: float = maxf(wave_y + 7.5, 8.5)
	# Terminal waterline dive onto barge, ship VLS target, or live-fire exercise sea target inside last 155m
	var desired_y := sea_skim_y
	if (bool(m["target_is_barge"]) or bool(m["is_ship_vls"]) or str(m["target_id"]).begins_with("EX-")) and dist_xz < 155.0:
		desired_y = lerpf(maxf(wave_y + 2.8, 3.0), sea_skim_y, clampf((dist_xz - 24.0) / 131.0, 0.0, 1.0))

	var vy_cmd := clampf((desired_y - pos.y) * 2.8, -42.0, 28.0)
	move_dir = Vector3(az.x * spd, vy_cmd, az.z * spd).normalized()
	var vel := move_dir * spd
	pos += vel * dt

	# Never clip under wave surface before detonation
	var min_y := maxf(wave_y + 2.2, 2.5)
	if pos.y < min_y:
		pos.y = min_y

	m["pos"] = pos
	m["vel"] = vel
	m["speed"] = spd
	m["dir"] = move_dir
	m["up"] = Vector3.UP
	m["exhaust_active"] = true
	m["exhaust_power"] = 1.0 + 0.14 * sin(_sim_time * 42.0)
	_sample_missile_trail(m, pos - move_dir * 4.4, 0.95, 1, dt)

	# PHASE 6: IMPACT_DETONATION check (swept horizontal segment distance -> 0 tunneling at 240-260 m/s!)
	var seg_dist := _closest_point_dist_xz(prev_pos, pos, tgt_pos)
	var hit_rad := BASTION_BARGE_HIT_RADIUS * 0.65 if bool(m["target_is_barge"]) else (18.0 if bool(m["is_ship_vls"]) else BASTION_IMPACT_RADIUS)
	if seg_dist <= hit_rad:
		_detonate_bastion_missile(slot_idx, m, Vector3(tgt_pos.x, maxf(wave_y, 0.0), tgt_pos.z), false)
	elif ft > max_ft:
		_detonate_bastion_missile(slot_idx, m, pos, true)


func _detonate_bastion_missile(slot_idx: int, m: Dictionary, impact_pos: Vector3, expired_self_destruct: bool = false) -> void:
	var prof: String = str(m["profile"])
	var is_ship: bool = bool(m["is_ship_vls"])
	var is_shore: bool = bool(m["is_shore_target"])
	var src_lbl: String = str(m["source_name"])
	var tid: String = str(m["target_id"])

	m["phase"] = MissilePhase.DETONATED_LINGER
	m["linger_t"] = 0.0
	m["exhaust_active"] = false
	m["thruster_active"] = false
	m["pos"] = impact_pos

	_last_impact_pos = impact_pos
	_last_impact_timer = 5.5
	_last_impact_system = "bastion"
	_last_impact_target_id = tid
	_last_impact_was_ship_vls = is_ship

	if _ship_cam_active and _ship_cam_slot == slot_idx:
		_ship_cam_impact_pos = impact_pos
		_ship_cam_linger_timer = 2.6

	if expired_self_destruct:
		var wy_sd := OceanPhysics.sample_wave_height(impact_pos.x, impact_pos.z) if OceanPhysics != null else 0.0
		if impact_pos.y > wy_sd + 6.0:
			_spawn_vfx_event(impact_pos, "airburst", 0.95)
		else:
			_spawn_vfx_event(Vector3(impact_pos.x, wy_sd, impact_pos.z), "water_impact", 0.85)
	elif is_shore:
		_spawn_vfx_event(impact_pos, "shore_explosion", 1.25)
	else:
		_spawn_vfx_event(impact_pos, "water_impact", 1.0)
	if not GameState.cinematic_playing and AudioManager != null and AudioManager.has_method("play_missile_explosion"):
		AudioManager.play_missile_explosion()

	var hit_barge := false
	if not expired_self_destruct and not is_shore and (_barge_state == BargeState.FLOATING or (_barge_state == BargeState.SINKING and _barge_state_t < 4.5)):
		var d_barge := Vector2(impact_pos.x - _barge_xz.x, impact_pos.z - _barge_xz.y).length()
		if d_barge <= BASTION_BARGE_HIT_RADIUS:
			hit_barge = true
			if _barge_state == BargeState.FLOATING:
				_barge_state = BargeState.SINKING
				_barge_state_t = 0.0

	var ex_hit := false
	var ex_active := false
	var ex_dir := _resolve_exercise_dir()
	if ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")):
		ex_active = true
		if not expired_self_destruct and ex_dir.has_method("register_weapon_hit"):
			var ex_wpn := "Bastion-P Oniks"
			var ex_dmg := 110.0
			var ex_rad := 52.0
			if prof == "kalibr":
				ex_wpn = "Kalibr-NK"
				ex_dmg = 105.0
				ex_rad = 52.0
			elif prof == "klub_s":
				ex_wpn = "3M-54 Klub-S"
				ex_dmg = 100.0
				ex_rad = 50.0
			elif prof == "oniks":
				ex_wpn = "P-800 Oniks"
				ex_dmg = 110.0
				ex_rad = 50.0
			ex_hit = bool(ex_dir.call("register_weapon_hit", impact_pos, ex_rad, ex_dmg, ex_wpn, src_lbl))

	var hit_target := hit_barge or ex_hit
	if not expired_self_destruct and not hit_target and is_ship:
		if tid.begins_with("EX-"):
			hit_target = ex_hit
		elif is_shore:
			hit_target = not ex_active
		else:
			var c4 := _resolve_c4isr_ref()
			if c4 != null and c4.has_method("has_active_track_near") and bool(c4.call("has_active_track_near", "SEA", impact_pos, 165.0)):
				hit_target = true

	missile_phase_changed.emit(prof, "IMPACT_DETONATION")
	var summary := ""
	if expired_self_destruct:
		var msl_sd := "3M-54 Klub-S" if prof == "klub_s" else ("Kalibr-NK" if prof == "kalibr" else "P-800 Oniks")
		var src_sd := src_lbl if is_ship else "BASTION-P"
		summary = "[%s] %s hết tầm bay, tự hủy an toàn tại (%.0f, %.0f)!" % [src_sd, msl_sd, impact_pos.x, impact_pos.z]
	elif is_ship:
		var msl_nm := "3M-54 Klub-S" if prof == "klub_s" else ("Kalibr-NK" if prof == "kalibr" else "P-800 Oniks")
		if is_shore and hit_target:
			summary = "[%s] TRÚNG ĐÍCH BỜ ĐẢO! %s công phá mục tiêu tại (%.0f, %.0f · cao %.0fm)!" % [src_lbl, msl_nm, impact_pos.x, impact_pos.z, impact_pos.y]
		elif is_shore:
			summary = "[%s] %s chạm bờ đảo tại (%.0f, %.0f · cao %.0fm)!" % [src_lbl, msl_nm, impact_pos.x, impact_pos.z, impact_pos.y]
		elif hit_barge:
			summary = "[%s] TRÚNG ĐÍCH! %s đánh chìm %s tại (%.0f, %.0f) - Cột nước cao 32m!" % [src_lbl, msl_nm, _barge_label, impact_pos.x, impact_pos.z]
		elif hit_target:
			summary = "[%s] TRÚNG ĐÍCH! %s đánh trúng mục tiêu biển tại (%.0f, %.0f) - Cột nước nổ cao 32m!" % [src_lbl, msl_nm, impact_pos.x, impact_pos.z]
		else:
			summary = "[%s] %s chạm mặt biển tại (%.0f, %.0f) - Cột nước nổ cao 32m!" % [src_lbl, msl_nm, impact_pos.x, impact_pos.z]
	else:
		if hit_barge:
			summary = "[BASTION-P] TRÚNG ĐÍCH! P-800 Oniks đánh chìm %s tại (%.0f, %.0f) - Cột nước cao 32m!" % [_barge_label, impact_pos.x, impact_pos.z]
		else:
			summary = "[BASTION-P] P-800 Oniks đánh trúng tọa độ GPS (%.0f, %.0f) - Cột nước nổ cao 32m!" % [impact_pos.x, impact_pos.z]
	_c4isr_impact_announced = false
	missile_impacted.emit(prof, hit_target, impact_pos, summary)
	if not _c4isr_impact_announced and not ex_hit:
		announcement_requested.emit(summary)


func _tick_s400_missile(slot_idx: int, m: Dictionary, dt: float) -> void:
	var ft: float = float(m["flight_t"]) + dt
	m["flight_t"] = ft
	var pos: Vector3 = m["pos"] as Vector3
	m["prev_pos"] = pos
	var ph: int = int(m["phase"])
	var prof: String = str(m["profile"])
	var is_ship: bool = bool(m["is_ship_vls"])
	var cold_dur: float = float(m["cold_dur"])
	var pitch_end: float = float(m["pitch_end"])
	var intercept_spd: float = float(m["cruise_speed"])
	var pn_gain: float = float(m["pn_gain"])
	var fuse_rad: float = float(m["fuse_radius"])
	var max_ft: float = float(m["max_flight_t"])
	var boost_burn_end: float = float(m["boost_burn_end"])
	var launch_dir: Vector3 = (m["launch_dir"] as Vector3).normalized()

	# Live target position & velocity (S-400 drone, active C4ISR air track, or aimed 3D point — NEVER friendly!)
	var tgt_pos := _get_missile_target_pos(m)
	var tgt_vel := _get_missile_target_vel(m)
	var to_tgt := tgt_pos - pos
	var dist_to_tgt := to_tgt.length()
	var t_go := clampf(dist_to_tgt / maxf(intercept_spd, 120.0), 0.12, 8.0)
	var lead_pos := tgt_pos + tgt_vel * t_go * 0.72
	var lead_vec := lead_pos - pos
	var lead_dir := lead_vec.normalized() if lead_vec.length_squared() > 1.0 else Vector3(0.0, 0.25, -0.96).normalized()
	var lead_xz := Vector3(lead_dir.x, 0.0, lead_dir.z)
	if lead_xz.length_squared() > 0.001:
		m["az_dir"] = lead_xz.normalized()
	var az: Vector3 = m["az_dir"] as Vector3

	# PHASE 2: COLD_LAUNCH — vertical pneumatic ejection, booster OFF!
	if ft < cold_dur:
		var vel: Vector3 = m["vel"] as Vector3
		vel.y -= 9.81 * dt
		pos += vel * dt
		m["pos"] = pos
		m["vel"] = vel
		m["speed"] = vel.length()
		m["dir"] = launch_dir
		m["up"] = -az
		m["thruster_active"] = false
		m["exhaust_active"] = false
		m["exhaust_power"] = 0.0
		_sample_missile_trail(m, pos - launch_dir * 3.6, 0.65, 0, dt)
		return

	# PHASE 3: GAS_DYNAMIC_PITCHOVER — agile nose thrusters pitch decisively toward lead intercept!
	if ft < pitch_end:
		if ph != MissilePhase.PITCH_OVER_THRUSTERS:
			m["phase"] = MissilePhase.PITCH_OVER_THRUSTERS
			missile_phase_changed.emit(prof, "GAS_DYNAMIC_PITCHOVER")
			if not GameState.cinematic_playing and AudioManager != null and AudioManager.has_method("play_attitude_thruster"):
				AudioManager.play_attitude_thruster()
		var u := clampf((ft - cold_dur) / maxf(pitch_end - cold_dur, 0.05), 0.0, 1.0)
		var smooth_u := u * u * (3.0 - 2.0 * u)
		var target_pitch := asin(clampf(lead_dir.y, -0.25, 0.88))
		var pitch_rad := lerpf(PI * 0.5, target_pitch, smooth_u)
		m["pitch_rad"] = pitch_rad
		var cur_fwd := (az * cos(pitch_rad) + Vector3.UP * sin(pitch_rad)).normalized()
		var cur_up := (Vector3.UP * cos(pitch_rad) - az * sin(pitch_rad)).normalized()
		var vel: Vector3 = m["vel"] as Vector3
		vel.y = lerpf(vel.y, cur_fwd.y * 26.0, clampf(dt * 3.8, 0.0, 1.0))
		vel.x = lerpf(vel.x, cur_fwd.x * 26.0, clampf(dt * 3.8, 0.0, 1.0))
		vel.z = lerpf(vel.z, cur_fwd.z * 26.0, clampf(dt * 3.8, 0.0, 1.0))
		pos += vel * dt
		m["pos"] = pos
		m["vel"] = vel
		m["speed"] = vel.length()
		m["dir"] = cur_fwd
		m["up"] = cur_up
		m["thruster_active"] = true
		m["thruster_sign"] = 1.0 if u < 0.72 else -1.0
		m["exhaust_active"] = false
		m["exhaust_power"] = 0.0
		_sample_missile_trail(m, pos - cur_fwd * 3.6, 0.75, 0, dt)
		return

	# PHASE 4: BOOSTER_IGNITION_INTERCEPT — high-G 3D Proportional Navigation (S-400 N=3.8, 9M96E2 N=4.0, 9M96D N=4.2)
	if ph != MissilePhase.BOOSTER_IGNITION_INTERCEPT:
		m["phase"] = MissilePhase.BOOSTER_IGNITION_INTERCEPT
		m["thruster_active"] = false
		missile_phase_changed.emit(prof, "BOOSTER_IGNITION_INTERCEPT")
		if not GameState.cinematic_playing and AudioManager != null and AudioManager.has_method("play_ramjet_ignition"):
			AudioManager.play_ramjet_ignition()

	var accel_rate := 400.0 if prof == "9m96d" else (370.0 if prof == "9m96e2" else 340.0)
	var spd: float = move_toward(float(m["speed"]), intercept_spd, accel_rate * dt)
	var cur_dir: Vector3 = (m["dir"] as Vector3).normalized()
	var m_vel: Vector3 = cur_dir * spd

	# True 3D Proportional Navigation: a_cmd = N * V_c * (omega x vel_hat)
	var r_vec: Vector3 = tgt_pos - pos
	var r_len: float = maxf(r_vec.length(), 0.01)
	var r_sq: float = maxf(r_vec.length_squared(), 1.0)
	var v_rel: Vector3 = tgt_vel - m_vel
	var omega: Vector3 = r_vec.cross(v_rel) / r_sq
	var r_hat: Vector3 = r_vec / r_len
	var v_c: float = maxf(-r_hat.dot(v_rel), spd * 0.70)
	var a_pn: Vector3 = pn_gain * v_c * omega.cross(cur_dir)

	# Mild lead-pursuit stabilizer so high off-boresight launches curve cleanly into the PN envelope
	var pursue_perp: Vector3 = lead_dir - cur_dir * cur_dir.dot(lead_dir)
	var max_lat_g := 460.0 if prof == "9m96d" else (420.0 if prof == "9m96e2" else 310.0)
	var a_cmd: Vector3 = a_pn + pursue_perp * (82.0 if is_ship else 65.0)
	if a_cmd.length() > max_lat_g:
		a_cmd = a_cmd.normalized() * max_lat_g

	var next_dir: Vector3 = (m_vel + a_cmd * dt).normalized()
	var next_vel: Vector3 = next_dir * spd
	var prev_pos := pos
	pos += next_vel * dt

	m["pos"] = pos
	m["vel"] = next_vel
	m["speed"] = spd
	m["dir"] = next_dir
	m["up"] = Vector3.UP
	m["thruster_active"] = false
	m["exhaust_active"] = true
	var boost_mult := 1.42 if (prof == "9m96d" and ft < boost_burn_end) else (1.22 if (prof == "9m96e2" and ft < boost_burn_end) else 1.15)
	m["exhaust_power"] = boost_mult + 0.15 * sin(_sim_time * 48.0)
	_sample_missile_trail(m, pos - next_dir * 3.7, 0.90, 1, dt)

	# PHASE 5: AIRBURST_DETONATION (swept 3D segment distance < fuse_rad -> 0 tunneling at 300-360 m/s!)
	var tid_s: String = str(m["target_id"])
	var is_ex_air := tid_s.begins_with("EX-")
	var eff_fuse := (fuse_rad + 6.0) if is_ex_air else fuse_rad
	var seg_dist := _closest_point_dist_3d(prev_pos, pos, tgt_pos)
	var drone_seg_dist := _closest_point_dist_3d(prev_pos, pos, _drone_pos) if _drone_state == DroneState.FLYING else 99999.0
	if seg_dist < eff_fuse or drone_seg_dist < fuse_rad or ft > max_ft or pos.y < 5.0:
		var hit_drone := (_drone_state == DroneState.FLYING and drone_seg_dist < fuse_rad + 4.0)
		var hit_air := hit_drone
		if not hit_air and is_ex_air and seg_dist < eff_fuse:
			hit_air = true
		elif not hit_air and is_ship and seg_dist < fuse_rad:
			if not tid_s.is_empty():
				hit_air = true
			else:
				var c4 := _resolve_c4isr_ref()
				if c4 != null and c4.has_method("has_active_track_near") and bool(c4.call("has_active_track_near", "AIR", pos, 145.0)):
					hit_air = true
		var det_pos := pos.lerp(tgt_pos, 0.5) if (seg_dist < eff_fuse) else pos
		_detonate_s400_missile(slot_idx, m, det_pos, hit_air, hit_drone)


func _detonate_s400_missile(slot_idx: int, m: Dictionary, det_pos: Vector3, hit_target: bool, hit_drone: bool) -> void:
	var prof: String = str(m["profile"])
	var is_ship: bool = bool(m["is_ship_vls"])
	var src_lbl: String = str(m["source_name"])
	var tid: String = str(m["target_id"])

	m["phase"] = MissilePhase.DETONATED_LINGER
	m["linger_t"] = 0.0
	m["exhaust_active"] = false
	m["thruster_active"] = false
	m["pos"] = det_pos

	_last_impact_pos = det_pos
	_last_impact_timer = 5.5
	_last_impact_system = "s400"
	_last_impact_target_id = tid
	_last_impact_was_ship_vls = is_ship

	if _ship_cam_active and _ship_cam_slot == slot_idx:
		_ship_cam_impact_pos = det_pos
		_ship_cam_linger_timer = 2.4

	_spawn_vfx_event(det_pos, "airburst", 1.12 if prof == "9m96d" else 1.0)
	if not GameState.cinematic_playing and AudioManager != null and AudioManager.has_method("play_missile_explosion"):
		AudioManager.play_missile_explosion()

	if hit_drone and _drone_state == DroneState.FLYING:
		_drone_state = DroneState.SHOT_DOWN
		_drone_shot_t = 0.0
		_s400_locked = false

	var ex_hit := false
	var ex_dir := _resolve_exercise_dir()
	if ex_dir != null and ex_dir.has_method("is_exercise_active") and bool(ex_dir.call("is_exercise_active")) and ex_dir.has_method("register_weapon_hit"):
		var ex_wpn := "S-400 48N6E3"
		var ex_rad := 48.0
		var ex_dmg := 105.0
		if prof == "9m96d":
			ex_wpn = "9M96D Redut"
			ex_rad = 46.0
			ex_dmg = 100.0
		elif prof == "9m96e2":
			ex_wpn = "9M96E2 Redut"
			ex_rad = 44.0
			ex_dmg = 100.0
		ex_hit = bool(ex_dir.call("register_weapon_hit", det_pos, ex_rad, ex_dmg, ex_wpn, src_lbl))
		if ex_hit:
			hit_target = true
	if tid.begins_with("EX-"):
		hit_target = hit_drone or ex_hit

	missile_phase_changed.emit(prof, "AIRBURST_DETONATION")
	var summary := ""
	if is_ship:
		var msl_nm := "9M96D" if prof == "9m96d" else "9M96E2"
		if hit_drone:
			summary = "[%s] ĐÁNH CHẶN THÀNH CÔNG! %s kích nổ cận đích ở độ cao %.0fm - Máy bay bia bốc khói lao xuống biển!" % [src_lbl, msl_nm, det_pos.y]
		elif hit_target:
			summary = "[%s] ĐÁNH CHẶN THÀNH CÔNG! Tên lửa phòng không %s kích nổ cận đích ở độ cao %.0fm!" % [src_lbl, msl_nm, det_pos.y]
		else:
			summary = "[%s] Tên lửa %s kích nổ thử nghiệm trên không ở độ cao %.0fm!" % [src_lbl, msl_nm, det_pos.y]
	else:
		if hit_drone:
			summary = "[S-400] ĐÁNH CHẶN THÀNH CÔNG! 48N6E3 kích nổ cận đích ở độ cao %.0fm - Máy bay bia bốc khói lao xuống biển!" % det_pos.y
		else:
			summary = "[S-400] Tên lửa 48N6E3 tự hủy an toàn trên không ở độ cao %.0fm!" % det_pos.y
	_c4isr_impact_announced = false
	missile_impacted.emit(prof, hit_target, det_pos, summary)
	if not _c4isr_impact_announced and not ex_hit:
		announcement_requested.emit(summary)


# ==============================================================================
# POOLED CAPS, COLD RINGS, EXPLOSIONS & TRAIL HELPERS
# ==============================================================================
func _sample_missile_trail(m: Dictionary, tail_pos: Vector3, base_w: float, trail_type: int, dt: float) -> void:
	var acc: float = float(m["trail_accum"]) + dt
	if acc < TRAIL_SAMPLE_INTERVAL:
		m["trail_accum"] = acc
		return
	m["trail_accum"] = 0.0
	var pts: PackedVector3Array = m["trail_pts"]
	var ages: PackedFloat32Array = m["trail_ages"]
	var widths: PackedFloat32Array = m["trail_widths"]
	var types: PackedInt32Array = m["trail_types"]
	var head: int = int(m["trail_head"])
	var cnt: int = int(m["trail_count"])
	pts[head] = tail_pos
	ages[head] = 0.0
	widths[head] = base_w
	types[head] = trail_type
	m["trail_head"] = (head + 1) % TRAIL_MAX_PTS
	m["trail_count"] = mini(cnt + 1, TRAIL_MAX_PTS)


func _spawn_jettisoned_nose_cap(pos: Vector3, base_vel: Vector3, fwd: Vector3, up: Vector3) -> void:
	for cap: Dictionary in _caps:
		if not bool(cap["active"]):
			var side := fwd.cross(up).normalized()
			if side.length_squared() < 0.01:
				side = Vector3.RIGHT
			var kick_sign := 1.0 if _rng.randf() >= 0.5 else -1.0
			cap["active"] = true
			cap["t"] = 0.0
			cap["pos"] = pos
			cap["vel"] = base_vel + side * (16.5 * kick_sign) + up * 7.5 + fwd * 8.0
			cap["rot"] = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), 0.0)
			cap["ang_vel"] = Vector3(5.8 * kick_sign, 3.6, -4.4 * kick_sign)
			return


func _tick_jettisoned_caps(dt: float) -> void:
	for cap: Dictionary in _caps:
		if not bool(cap["active"]):
			continue
		var ct: float = float(cap["t"]) + dt
		cap["t"] = ct
		if ct >= BASTION_CAP_LIFETIME:
			cap["active"] = false
			continue
		var v: Vector3 = cap["vel"] as Vector3
		v.y -= 12.5 * dt
		cap["vel"] = v
		cap["pos"] = (cap["pos"] as Vector3) + v * dt
		cap["rot"] = (cap["rot"] as Vector3) + (cap["ang_vel"] as Vector3) * dt


func _spawn_cold_launch_ring(muzzle_pos: Vector3) -> void:
	for ring: Dictionary in _cold_rings:
		if not bool(ring["active"]):
			ring["active"] = true
			ring["t"] = 0.0
			ring["pos"] = muzzle_pos + Vector3(0.0, 0.35, 0.0)
			return


func _tick_cold_rings(dt: float) -> void:
	for ring: Dictionary in _cold_rings:
		if not bool(ring["active"]):
			continue
		var rt: float = float(ring["t"]) + dt
		ring["t"] = rt
		if rt >= 2.2:
			ring["active"] = false


func _spawn_vfx_event(pos: Vector3, kind: String, scale: float = 1.0) -> void:
	var slot: Dictionary = _vfx_events[0]
	var oldest_t := -1.0
	for ev: Dictionary in _vfx_events:
		if not bool(ev["active"]):
			slot = ev
			break
		if float(ev["t"]) > oldest_t:
			oldest_t = float(ev["t"])
			slot = ev
	slot["active"] = true
	slot["kind"] = kind # "water_impact" | "water_plume" | "shore_explosion" | "airburst" | "splash"
	slot["pos"] = pos
	slot["t"] = 0.0
	slot["scale"] = clampf(scale, 0.35, 2.5)
	if kind == "water_impact":
		slot["dur"] = 4.4
	elif kind == "water_plume":
		slot["dur"] = 3.2
	elif kind == "shore_explosion":
		slot["dur"] = 2.8
	elif kind == "airburst":
		slot["dur"] = 2.6
	else:
		slot["dur"] = 2.2


func _tick_vfx_events(dt: float) -> void:
	for ev: Dictionary in _vfx_events:
		if not bool(ev["active"]):
			continue
		var et: float = float(ev["t"]) + dt
		ev["t"] = et
		if et >= float(ev["dur"]):
			ev["active"] = false


# ==============================================================================
# 3 LIVE OBSERVATION CAMERAS (LAYER 1, CULL_MASK = 1, FAR = 11000)
# ==============================================================================
func _is_transient_camera(cam: Camera3D) -> bool:
	if cam == null or not is_instance_valid(cam):
		return true
	if cam == _cam_ground or cam == _cam_chase or cam == _cam_nose:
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


func _restore_ship_cam_or_fallback(prev_cam: Camera3D) -> void:
	var in_interior := (InteriorManager != null and InteriorManager.has_method("is_in_interior") and bool(InteriorManager.call("is_in_interior")))
	var tree := get_tree()
	if tree == null:
		return
	if in_interior and not (InteriorManager.has_method("is_external_uav_pilot_view_active") and bool(InteriorManager.call("is_external_uav_pilot_view_active"))):
		var p_in := tree.get_first_node_in_group("player")
		if p_in != null and is_instance_valid(p_in):
			var p_cam := p_in.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
			if p_cam != null and is_instance_valid(p_cam) and p_cam.is_inside_tree():
				p_cam.make_current()
				return
	var veh_candidates: Array[Node] = []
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


func _activate_ship_chase_cam(slot_idx: int) -> void:
	if _cam_chase == null or not is_instance_valid(_cam_chase):
		return
	if slot_idx < 0 or slot_idx >= _missiles.size():
		return
	if GameState != null and (GameState.cinematic_playing or GameState.title_screen_open):
		return
	if InteriorManager != null and InteriorManager.is_inside_interior and not InteriorManager.is_external_uav_pilot_view_active():
		return
	if not _ship_cam_active:
		_ship_cam_prev_camera = null
		var vp := get_viewport()
		var cur_cam := vp.get_camera_3d() if vp != null else null
		if cur_cam != null and is_instance_valid(cur_cam) and not _is_transient_camera(cur_cam):
			_ship_cam_prev_camera = cur_cam
	_ship_cam_active = true
	_ship_cam_slot = slot_idx
	_ship_cam_linger_timer = 0.0
	_cam_chase_initialized = false
	_update_ship_chase_camera(0.016, true)
	if _ship_cam_active:
		_cam_chase.make_current()


func activate_latest_ship_chase_cam() -> bool:
	if _live_obs_active:
		return false
	var chosen := -1
	if _focus_missile_slot >= 0 and _focus_missile_slot < _missiles.size():
		var fm: Dictionary = _missiles[_focus_missile_slot]
		var fph: int = int(fm["phase"])
		if bool(fm.get("active", false)) and bool(fm.get("is_ship_vls", false)) and fph != MissilePhase.IDLE and fph != MissilePhase.DETONATED_LINGER:
			chosen = _focus_missile_slot
	if chosen < 0:
		for i: int in range(_missiles.size() - 1, -1, -1):
			var m: Dictionary = _missiles[i]
			var ph: int = int(m["phase"])
			if bool(m.get("active", false)) and bool(m.get("is_ship_vls", false)) and ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
				chosen = i
				break
	if chosen < 0:
		return false
	_activate_ship_chase_cam(chosen)
	return _ship_cam_active


func _update_ship_chase_camera(dt: float, snap: bool) -> void:
	if not _ship_cam_active or _cam_chase == null or not is_instance_valid(_cam_chase):
		return
	if (GameState != null and GameState.title_screen_open) or (InteriorManager != null and InteriorManager.is_in_interior() and not InteriorManager.is_external_uav_pilot_view_active()):
		cancel_ship_missile_cam()
		return

	var c_pos := _cam_chase_smooth_pos
	var c_look := _cam_chase_smooth_look
	var c_fov := 58.0

	var valid_flight := false
	if _ship_cam_slot >= 0 and _ship_cam_slot < _missiles.size():
		var m: Dictionary = _missiles[_ship_cam_slot]
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			valid_flight = true
			var m_pos: Vector3 = m["pos"] as Vector3
			var m_dir: Vector3 = (m["dir"] as Vector3).normalized()
			var az: Vector3 = (m["az_dir"] as Vector3).normalized()
			if ph == MissilePhase.COLD_LAUNCH or ph == MissilePhase.PITCH_OVER_THRUSTERS:
				var side := az.cross(Vector3.UP)
				if side.length_squared() < 0.01:
					side = Vector3.RIGHT
				else:
					side = side.normalized()
				c_pos = m_pos - az * 13.0 + side * 9.5 + Vector3(0.0, 3.0, 0.0)
				c_look = m_pos + m_dir * 2.5
			else:
				var side := m_dir.cross(Vector3.UP)
				if side.length_squared() < 0.01:
					side = Vector3.RIGHT
				else:
					side = side.normalized()
				c_pos = m_pos - m_dir * 12.0 + Vector3(0.0, 2.8, 0.0) + side * 1.6
				c_look = m_pos + m_dir * 26.0
			var wave_c := OceanPhysics.sample_wave_height(c_pos.x, c_pos.z) if OceanPhysics != null else 0.0
			c_pos.y = maxf(c_pos.y, wave_c + 3.2)

	if not valid_flight:
		if _ship_cam_linger_timer > 0.0:
			_ship_cam_linger_timer = maxf(0.0, _ship_cam_linger_timer - dt)
			var orbit_ang := _sim_time * 0.42
			c_pos = _ship_cam_impact_pos + Vector3(cos(orbit_ang) * 56.0, 22.0, sin(orbit_ang) * 56.0)
			var wave_i := OceanPhysics.sample_wave_height(c_pos.x, c_pos.z) if OceanPhysics != null else 0.0
			c_pos.y = maxf(c_pos.y, wave_i + 4.0)
			c_look = _ship_cam_impact_pos + Vector3(0.0, 9.0, 0.0)
			if _ship_cam_linger_timer <= 0.0:
				cancel_ship_missile_cam()
				return
		else:
			cancel_ship_missile_cam()
			return

	if snap or not _cam_chase_initialized:
		_cam_chase_smooth_pos = c_pos
		_cam_chase_smooth_look = c_look
		_cam_chase_initialized = true
	else:
		_cam_chase_smooth_pos = _cam_chase_smooth_pos.lerp(c_pos, clampf(dt * 10.5, 0.0, 1.0))
		_cam_chase_smooth_look = _cam_chase_smooth_look.lerp(c_look, clampf(dt * 12.0, 0.0, 1.0))
	_cam_chase.fov = c_fov
	_safe_look_at_from(_cam_chase, _cam_chase_smooth_pos, _cam_chase_smooth_look)


func _apply_active_camera() -> void:
	if _cam_ground == null or _cam_chase == null or _cam_nose == null:
		return
	_cam_ground.current = (_cam_view == CameraView.GROUND_CAM)
	_cam_chase.current = (_cam_view == CameraView.MISSILE_CHASE_CAM)
	_cam_nose.current = (_cam_view == CameraView.MISSILE_NOSE_CAM)
	var active := get_active_camera()
	if active != null and is_instance_valid(active):
		active.make_current()


func _update_observation_cameras(dt: float, snap: bool) -> void:
	var slot := _get_primary_active_missile_slot()
	var site_id := "bastion_se" if _live_obs_system == "bastion" else _selected_s400_site
	if slot >= 0:
		site_id = str(_missiles[slot]["site_id"])

	# 1. GROUND_CAM (~24m from active launcher looking up, panning & gently zooming with missile!)
	var g_pos: Vector3 = GROUND_CAM_POSITIONS.get(site_id, Vector3(158.0, 7.8, -114.5)) as Vector3
	var g_look: Vector3 = SITE_DEFAULT_LOOK_POS.get(site_id, Vector3(178.0, 9.5, -133.5)) as Vector3
	var g_fov: float = 52.0
	if slot >= 0:
		var m: Dictionary = _missiles[slot]
		var m_pos: Vector3 = m["pos"] as Vector3
		var m_dir: Vector3 = m["dir"] as Vector3
		g_look = m_pos + m_dir * 3.0
		var dist := g_pos.distance_to(m_pos)
		g_fov = clampf(lerpf(54.0, 28.0, clampf((dist - 35.0) / 820.0, 0.0, 1.0)), 28.0, 54.0)
	elif _last_impact_timer > 0.0:
		g_look = _last_impact_pos + Vector3(0.0, 12.0, 0.0)
		g_fov = 34.0
	elif _live_obs_system == "s400" and _drone_state == DroneState.FLYING and not _has_any_pending_launch():
		# Still frame elevated launchers clearly when idle on ground cam
		g_look = SITE_DEFAULT_LOOK_POS.get(site_id, g_look) as Vector3

	if snap or not _cam_ground_initialized:
		_cam_ground_smooth_look = g_look
		_cam_ground_initialized = true
	else:
		_cam_ground_smooth_look = _cam_ground_smooth_look.lerp(g_look, clampf(dt * 8.0, 0.0, 1.0))
	if _cam_ground != null:
		_cam_ground.fov = lerpf(_cam_ground.fov, g_fov, 1.0 if snap else clampf(dt * 4.5, 0.0, 1.0))
		_safe_look_at_from(_cam_ground, g_pos, _cam_ground_smooth_look)

	# 2. MISSILE_CHASE_CAM (smooth ~11m tail follow behind missile; pulls slightly wider during vertical pitchover!)
	var c_pos := g_pos + Vector3(0.0, 6.0, 0.0)
	var c_look := g_look
	var c_fov := 58.0
	if slot >= 0:
		var m: Dictionary = _missiles[slot]
		var m_pos: Vector3 = m["pos"] as Vector3
		var m_dir: Vector3 = (m["dir"] as Vector3).normalized()
		var az: Vector3 = (m["az_dir"] as Vector3).normalized()
		var ph: int = int(m["phase"])
		if ph == MissilePhase.COLD_LAUNCH or ph == MissilePhase.PITCH_OVER_THRUSTERS:
			# Side-rear dramatic 3/4 view (~14m away) showcasing cold ejection, thruster jets & nose cap!
			var side := az.cross(Vector3.UP).normalized()
			c_pos = m_pos - az * 11.5 + side * 8.5 + Vector3(0.0, 2.2, 0.0)
			c_look = m_pos + m_dir * 2.5
		else:
			# Tight ~11m tail follow slightly above exhaust plume
			var side := m_dir.cross(Vector3.UP)
			if side.length_squared() < 0.01:
				side = Vector3.RIGHT
			else:
				side = side.normalized()
			c_pos = m_pos - m_dir * 11.2 + Vector3(0.0, 2.6, 0.0) + side * 1.4
			c_look = m_pos + m_dir * 24.0
		var wave_c := OceanPhysics.sample_wave_height(c_pos.x, c_pos.z) if OceanPhysics != null else 0.0
		c_pos.y = maxf(c_pos.y, wave_c + 3.2)
	elif _last_impact_timer > 0.0:
		var orbit_ang := _sim_time * 0.35
		c_pos = _last_impact_pos + Vector3(cos(orbit_ang) * 58.0, 22.0, sin(orbit_ang) * 58.0)
		c_look = _last_impact_pos + Vector3(0.0, 10.0, 0.0)
		if _live_obs_system == "s400" and _drone_state == DroneState.SHOT_DOWN:
			c_look = _drone_pos
			c_pos = _drone_pos + Vector3(36.0, 14.0, 36.0)
	else:
		# Standby: frame the target barge or target drone if active, else the launchers!
		if _live_obs_system == "bastion" and _barge_state != BargeState.INACTIVE:
			c_pos = _barge_pos + Vector3(-55.0, 22.0, 48.0)
			c_look = _barge_pos + Vector3(0.0, 4.0, 0.0)
		elif _live_obs_system == "s400" and _drone_state == DroneState.FLYING:
			var ddir := _drone_vel.normalized() if _drone_vel.length_squared() > 1.0 else Vector3.RIGHT
			c_pos = _drone_pos - ddir * 20.0 + Vector3(0.0, 6.0, 0.0)
			c_look = _drone_pos + ddir * 12.0

	if snap or not _cam_chase_initialized:
		_cam_chase_smooth_pos = c_pos
		_cam_chase_smooth_look = c_look
		_cam_chase_initialized = true
	else:
		_cam_chase_smooth_pos = _cam_chase_smooth_pos.lerp(c_pos, clampf(dt * 10.5, 0.0, 1.0))
		_cam_chase_smooth_look = _cam_chase_smooth_look.lerp(c_look, clampf(dt * 12.0, 0.0, 1.0))
	if _cam_chase != null:
		_cam_chase.fov = c_fov
		_safe_look_at_from(_cam_chase, _cam_chase_smooth_pos, _cam_chase_smooth_look)

	# 3. MISSILE_NOSE_CAM (seeker head view mounted at nose looking straight down target track!)
	var n_pos := c_pos
	var n_look := c_look
	var n_up := Vector3.UP
	var n_fov := 46.0
	if slot >= 0:
		var m: Dictionary = _missiles[slot]
		var m_pos: Vector3 = m["pos"] as Vector3
		var m_dir: Vector3 = (m["dir"] as Vector3).normalized()
		var is_bastion_slot := (str(m["system"]) == "bastion")
		var nose_off := (5.90 if bool(m["has_nose_cap"]) else 5.45) if is_bastion_slot else 4.05
		n_pos = m_pos + m_dir * nose_off
		n_up = m["up"] as Vector3
		var tgt := _get_missile_target_pos(m)
		var ph: int = int(m["phase"])
		if ph == MissilePhase.SEA_SKIMMING_CRUISE or ph == MissilePhase.BOOSTER_IGNITION_INTERCEPT:
			n_look = m_pos + m_dir * 80.0
			n_look = n_look.lerp(tgt, 0.35)
			n_fov = 38.0 if m_pos.distance_to(tgt) < 350.0 else 48.0
		else:
			n_look = n_pos + m_dir * 45.0
			n_fov = 52.0
	elif _last_impact_timer > 0.0:
		n_pos = _last_impact_pos + Vector3(-42.0, 34.0, 42.0)
		n_look = _last_impact_pos + Vector3(0.0, 10.0, 0.0)
	if _cam_nose != null:
		_cam_nose.fov = n_fov
		_safe_look_at_from(_cam_nose, n_pos, n_look, n_up)


func _safe_look_at_from(cam: Camera3D, pos: Vector3, target: Vector3, ref_up: Vector3 = Vector3.UP) -> void:
	var diff := target - pos
	if diff.length_squared() < 0.001:
		cam.global_position = pos
		return
	var dir := diff.normalized()
	var up := ref_up.normalized() if ref_up.length_squared() > 0.001 else Vector3.UP
	if absf(dir.dot(up)) > 0.985:
		up = Vector3.UP if absf(dir.dot(Vector3.UP)) <= 0.985 else Vector3.FORWARD
	cam.look_at_from_position(pos, target, up)


# ==============================================================================
# ULTRA-LEAN VISUAL RENDERING (< 8 DC TOTAL, 0 DYNAMIC LIGHTS!)
# ==============================================================================
func _sync_missile_multimeshes() -> void:
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0.0, -900.0, 0.0))

	var any_bastion := false
	for i: int in range(BASTION_POOL_SIZE):
		var m: Dictionary = _missiles[i]
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			any_bastion = true
			var b := _make_dir_basis(m["dir"] as Vector3, m["up"] as Vector3)
			_bastion_mm.set_instance_transform(i, Transform3D(b, m["pos"] as Vector3))
		else:
			_bastion_mm.set_instance_transform(i, hidden_xf)
	if _bastion_mm_inst != null:
		_bastion_mm_inst.visible = any_bastion

	var any_s400 := false
	for j: int in range(S400_POOL_SIZE):
		var m: Dictionary = _missiles[BASTION_POOL_SIZE + j]
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			any_s400 = true
			var b := _make_dir_basis(m["dir"] as Vector3, m["up"] as Vector3)
			_s400_mm.set_instance_transform(j, Transform3D(b, m["pos"] as Vector3))
		else:
			_s400_mm.set_instance_transform(j, hidden_xf)
	if _s400_mm_inst != null:
		_s400_mm_inst.visible = any_s400


func _rebuild_dynamic_immediate_meshes() -> void:
	var cam: Camera3D = null
	if not _live_obs_active and InteriorManager != null and InteriorManager.is_in_interior() and not InteriorManager.is_external_uav_pilot_view_active():
		var room := InteriorManager.current_room
		if room != null and is_instance_valid(room) and room.has_method("get_live_feed_camera"):
			cam = room.call("get_live_feed_camera") as Camera3D
	if cam == null or not is_instance_valid(cam) or not cam.is_inside_tree():
		cam = get_viewport().get_camera_3d() if get_viewport() != null else null
	var cam_pos := cam.global_position if (cam != null and is_instance_valid(cam)) else Vector3(158.0, 12.0, -114.0)

	# 1. Dynamic Solid Parts ImmediateMesh (Bastion deploying 4 fins + attached/jettisoned red nose caps) — 1 DC!
	_parts_mesh.clear_surfaces()
	var has_parts := false
	for i: int in range(BASTION_POOL_SIZE):
		var m: Dictionary = _missiles[i]
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			if bool(m["has_nose_cap"]) or float(m["fin_deploy"]) > 0.02:
				has_parts = true
				break
	if not has_parts:
		for cap: Dictionary in _caps:
			if bool(cap["active"]):
				has_parts = true
				break
	if has_parts:
		_parts_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_solid_vc)
		for i: int in range(BASTION_POOL_SIZE):
			var m: Dictionary = _missiles[i]
			var ph: int = int(m["phase"])
			if ph == MissilePhase.IDLE or ph == MissilePhase.DETONATED_LINGER:
				continue
			var m_pos: Vector3 = m["pos"] as Vector3
			var m_b := _make_dir_basis(m["dir"] as Vector3, m["up"] as Vector3)
			var m_xf := Transform3D(m_b, m_pos)
			# Attached aerodynamic red nose cap (before jettison!)
			if bool(m["has_nose_cap"]):
				_im_cone_xf(_parts_mesh, m_xf, Vector3(0.0, 0.0, -4.45), Vector3(0.0, 0.0, -5.60), 0.37, Color(0.84, 0.16, 0.14), 8)
			# 4 Deploying swept wings/fins after nose cap jettison!
			var deploy := float(m["fin_deploy"])
			if deploy > 0.02:
				var span := lerpf(0.28, 1.32, deploy)
				var c_fin := Color(0.24, 0.28, 0.25)
				for fi: int in range(4):
					var ang := float(fi) * PI * 0.5 + PI * 0.25
					var dir_r := Vector3(cos(ang), sin(ang), 0.0)
					var p_root_f := m_xf * (dir_r * 0.33 + Vector3(0.0, 0.0, -0.40))
					var p_root_r := m_xf * (dir_r * 0.33 + Vector3(0.0, 0.0,  1.45))
					var p_tip_f := m_xf * (dir_r * (0.33 + span) + Vector3(0.0, 0.0,  0.65))
					var p_tip_r := m_xf * (dir_r * (0.33 + span) + Vector3(0.0, 0.0,  1.65))
					_im_quad(_parts_mesh, p_root_f, p_tip_f, p_tip_r, p_root_r, c_fin)
		# Tumbling jettisoned red nose caps (2.5s)
		for cap: Dictionary in _caps:
			if not bool(cap["active"]):
				continue
			var c_xf := Transform3D(Basis.from_euler(cap["rot"] as Vector3), cap["pos"] as Vector3)
			_im_cone_xf(_parts_mesh, c_xf, Vector3(0.0, 0.0, 0.55), Vector3(0.0, 0.0, -0.60), 0.37, Color(0.86, 0.16, 0.14), 8)
		_parts_mesh.surface_end()
		_parts_mi.visible = true
	else:
		_parts_mi.visible = false

	# 2. Smoke Ribbon + Cold-Launch Rings + 32m Water Plume + Airburst Smoke Cloud — 1 DC!
	_smoke_mesh.clear_surfaces()
	var has_smoke := _has_any_smoke_content()
	if has_smoke:
		_smoke_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_smoke_ribbon)
		# Missile trails (both active and lingering)
		for m: Dictionary in _missiles:
			var cnt: int = int(m["trail_count"])
			if cnt >= 2:
				_emit_missile_smoke_ribbon(m, cam_pos)
		# Shot-down target drone burning dark smoke trail
		if _drone_trail_count >= 2:
			_emit_drone_smoke_ribbon(cam_pos)
		# Cold-launch white pneumatic gas rings at TEL canister mouth
		for ring: Dictionary in _cold_rings:
			if bool(ring["active"]):
				var rt := float(ring["t"])
				var u := clampf(rt / 2.2, 0.0, 1.0)
				var rad := lerpf(0.85, 8.2, pow(u, 0.65))
				var thick := lerpf(0.65, 2.4, u)
				var alpha := (1.0 - u) * (1.0 - u) * 0.72
				var rpos: Vector3 = (ring["pos"] as Vector3) + Vector3(0.0, rt * 1.4, 0.0)
				_im_flat_ring(_smoke_mesh, rpos, rad, rad + thick, Color(0.92, 0.95, 0.98, alpha), 14)
		# 32m/22m Water Plumes, Shore Explosions & Airburst Smoke Clouds (+0 DC!)
		for ev: Dictionary in _vfx_events:
			if not bool(ev["active"]):
				continue
			var kind: String = str(ev["kind"])
			var et: float = float(ev["t"])
			var dur: float = float(ev["dur"])
			var ep: Vector3 = ev["pos"] as Vector3
			var sc: float = float(ev.get("scale", 1.0))
			if kind == "water_impact":
				# 32m towering white-cyan ocean water column erupting vertically!
				var u := clampf(et / dur, 0.0, 1.0)
				var rise := clampf((et + 0.04) / 0.65, 0.0, 1.0)
				var fall := clampf((et - 1.5) / maxf(dur - 1.5, 0.1), 0.0, 1.0)
				var col_h := maxf(32.0 * sc * sin(rise * PI * 0.5) * (1.0 - fall * 0.62), 0.6)
				var base_r := lerpf(3.2, 13.5, pow(u, 0.55)) * sc
				var top_r := lerpf(1.8, 9.5, pow(u, 0.7)) * sc
				var alpha := clampf((1.0 - u) * 1.25, 0.0, 0.84)
				_im_plume_column(_smoke_mesh, ep, col_h, base_r, top_r, Color(0.88, 0.96, 1.0, alpha), Color(0.96, 0.99, 1.0, alpha * 0.65), 10)
				# White sea-foam splash skirt around base
				_im_flat_ring(_smoke_mesh, ep + Vector3(0.0, 0.55, 0.0), base_r * 0.6, base_r * 1.9, Color(0.92, 0.98, 1.0, alpha * 0.78), 14)
			elif kind == "water_plume":
				# 22m crisp naval shell / torpedo ocean water column + sea-foam splash skirt
				var u := clampf(et / dur, 0.0, 1.0)
				var rise := clampf((et + 0.03) / 0.50, 0.0, 1.0)
				var fall := clampf((et - 1.2) / maxf(dur - 1.2, 0.1), 0.0, 1.0)
				var col_h := maxf(22.0 * sc * sin(rise * PI * 0.5) * (1.0 - fall * 0.65), 0.5)
				var base_r := lerpf(2.4, 9.2, pow(u, 0.55)) * sc
				var top_r := lerpf(1.3, 6.2, pow(u, 0.70)) * sc
				var alpha := clampf((1.0 - u) * 1.22, 0.0, 0.82)
				_im_plume_column(_smoke_mesh, ep, col_h, base_r, top_r, Color(0.88, 0.96, 1.0, alpha), Color(0.96, 0.99, 1.0, alpha * 0.65), 10)
				_im_flat_ring(_smoke_mesh, ep + Vector3(0.0, 0.45, 0.0), base_r * 0.55, base_r * 1.85, Color(0.92, 0.98, 1.0, alpha * 0.75), 12)
			elif kind == "shore_explosion":
				# Billowing dark grey-brown dust/rock debris plume + rising mushroom smoke cap (2.8s)
				var u := clampf(et / dur, 0.0, 1.0)
				var rise := clampf((et + 0.03) / 0.55, 0.0, 1.0)
				var stem_h := maxf(22.0 * sc * sin(rise * PI * 0.5) * (1.0 - u * 0.25), 0.8)
				var r_bot := lerpf(3.0, 10.5, pow(u, 0.55)) * sc
				var r_top := lerpf(2.2, 8.8, pow(u, 0.65)) * sc
				var smoke_a := clampf((1.0 - u) * 1.22, 0.0, 0.88)
				_im_plume_column(_smoke_mesh, ep, stem_h, r_bot, r_top, Color(0.30, 0.25, 0.20, smoke_a), Color(0.18, 0.17, 0.16, smoke_a * 0.78), 10)
				var cap_pos := ep + Vector3(0.0, stem_h * 0.88, 0.0)
				var cap_r := lerpf(3.4, 14.5, pow(u, 0.52)) * sc
				_im_billboard_disc(_smoke_mesh, cap_pos, cam_pos, cap_r, Color(0.22, 0.20, 0.19, smoke_a * 0.88), 10)
				var skirt_r := lerpf(2.4, 15.5, pow(u, 0.50)) * sc
				_im_flat_ring(_smoke_mesh, ep + Vector3(0.0, 0.45, 0.0), skirt_r * 0.45, skirt_r * 1.35, Color(0.42, 0.34, 0.25, smoke_a * 0.76), 14)
				# 6 deterministic arcing dark rock debris chunks (0 alloc!)
				var chunk_r := 0.62 * sc * (1.0 - u * 0.7)
				if chunk_r > 0.12:
					for di: int in range(6):
						var ang := float(di) * (TAU / 6.0) + 0.35
						var v_rad := (11.5 + float(di % 3) * 3.4) * sc
						var v_up := (15.5 + float((di + 1) % 3) * 3.2) * sc
						var dy := v_up * et - 9.2 * et * et
						if dy > -0.6:
							var dp := ep + Vector3(cos(ang) * v_rad * et, maxf(dy, 0.1), sin(ang) * v_rad * et)
							_im_billboard_disc(_smoke_mesh, dp, cam_pos, chunk_r, Color(0.24, 0.20, 0.17, smoke_a), 4)
			elif kind == "airburst":
				# Expanding high-altitude dark-gray/white flak smoke cloud
				var u := clampf(et / dur, 0.0, 1.0)
				var r_cloud := lerpf(3.5, 21.0, pow(u, 0.55)) * sc
				var alpha := (1.0 - u) * 0.72
				_im_billboard_disc(_smoke_mesh, ep, cam_pos, r_cloud, Color(0.76, 0.78, 0.82, alpha), 10)
			elif kind == "splash":
				var u := clampf(et / dur, 0.0, 1.0)
				var col_h := maxf(16.0 * sc * sin(clampf((u + 0.03) * 2.2, 0.0, 1.0) * PI * 0.5) * (1.0 - u * 0.5), 0.5)
				var alpha := (1.0 - u) * 0.75
				_im_plume_column(_smoke_mesh, ep, col_h, lerpf(1.8, 7.5, u) * sc, lerpf(1.0, 4.5, u) * sc, Color(0.88, 0.96, 1.0, alpha), Color(0.95, 0.99, 1.0, alpha * 0.5), 8)
		_smoke_mesh.surface_end()
		_smoke_mi.visible = true
	else:
		_smoke_mi.visible = false

	# 3. Additive Glow/Flame/Thruster/Fireball/Shockwave ImmediateMesh (BLEND_MODE_ADD, 0 lights!) — 1 DC!
	_vfx_mesh.clear_surfaces()
	var has_vfx := _has_any_additive_vfx()
	if has_vfx:
		_vfx_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_additive_vfx)
		for m: Dictionary in _missiles:
			var ph: int = int(m["phase"])
			if ph == MissilePhase.IDLE or ph == MissilePhase.DETONATED_LINGER:
				continue
			var m_pos: Vector3 = m["pos"] as Vector3
			var m_dir: Vector3 = (m["dir"] as Vector3).normalized()
			var m_up: Vector3 = (m["up"] as Vector3).normalized()
			var is_bastion := (str(m["system"]) == "bastion")
			# Gas-dynamic nose attitude thruster cones (BLEND_MODE_ADD!)
			if bool(m["thruster_active"]):
				var nose_p := m_pos + m_dir * (4.45 if is_bastion else 3.55)
				var jet_dir := (m_up * float(m["thruster_sign"])).normalized()
				var side := m_dir.cross(jet_dir)
				if side.length_squared() < 0.01:
					side = Vector3.RIGHT
				else:
					side = side.normalized()
				var flick := 0.84 + 0.30 * absf(sin(_sim_time * 58.0))
				var j_len := (5.8 if is_bastion else 4.6) * flick
				# Primary lateral steering thruster cone + crisp bright nozzle core
				_im_flame_cone(_vfx_mesh, nose_p, jet_dir, 0.24, 0.95, j_len, Color(0.75, 0.95, 1.0, 0.92), Color(1.0, 0.65, 0.20, 0.0), 8)
				_im_flame_cone(_vfx_mesh, nose_p + side * 0.26, (jet_dir + side * 0.22).normalized(), 0.14, 0.52, j_len * 0.72, Color(0.95, 0.98, 1.0, 0.85), Color(0.45, 0.85, 1.0, 0.0), 6)
				_im_flame_cone(_vfx_mesh, nose_p - side * 0.26, (jet_dir - side * 0.22).normalized(), 0.14, 0.52, j_len * 0.72, Color(0.95, 0.98, 1.0, 0.85), Color(0.45, 0.85, 1.0, 0.0), 6)
			# Main ramjet / solid rocket booster exhaust plume
			if bool(m["exhaust_active"]):
				var pwr := float(m["exhaust_power"])
				var tail_p := m_pos - m_dir * (4.45 if is_bastion else 3.75)
				var ex_len := (9.5 if is_bastion else 11.2) * pwr
				var ex_r := 0.42 if is_bastion else 0.34
				# Outer blazing orange-amber supersonic plume
				_im_flame_cone(_vfx_mesh, tail_p, -m_dir, ex_r, ex_r * 1.9, ex_len, Color(1.0, 0.72, 0.24, 0.95), Color(1.0, 0.28, 0.05, 0.0), 8)
				# Inner incandescent blue-white Mach diamond core
				_im_flame_cone(_vfx_mesh, tail_p, -m_dir, ex_r * 0.58, ex_r * 0.22, ex_len * 0.55, Color(1.0, 0.98, 0.92, 0.98), Color(0.55, 0.86, 1.0, 0.0), 6)
		# Drone orange jet exhaust glow while flying
		if _drone_state == DroneState.FLYING and _drone_vel.length_squared() > 1.0:
			var dd := _drone_vel.normalized()
			_im_flame_cone(_vfx_mesh, _drone_pos - dd * 4.1, -dd, 0.28, 0.10, 3.6, Color(1.0, 0.62, 0.18, 0.90), Color(1.0, 0.20, 0.04, 0.0), 6)
		elif _drone_state == DroneState.SHOT_DOWN:
			# Burning orange fire core on stricken drone
			_im_billboard_disc(_vfx_mesh, _drone_pos, cam_pos, 3.2 + 0.8 * sin(_sim_time * 28.0), Color(1.0, 0.52, 0.14, 0.85), 8)

		# Detonation Fireballs, Shore Explosions, Airburst Flashes & Expanding Shockwave Rings!
		for ev: Dictionary in _vfx_events:
			if not bool(ev["active"]):
				continue
			var kind: String = str(ev["kind"])
			var et: float = float(ev["t"])
			var ep: Vector3 = ev["pos"] as Vector3
			var sc: float = float(ev.get("scale", 1.0))
			if kind == "water_impact":
				# Intense fireball (0..2.4s)
				if et < 2.4:
					var fu := clampf(et / 2.4, 0.0, 1.0)
					var fr := lerpf(3.0, 18.5, pow(fu, 0.42)) * sc
					var fa := (1.0 - fu) * (1.0 - fu)
					_im_billboard_disc(_vfx_mesh, ep + Vector3(0.0, (5.5 + fu * 7.5) * sc, 0.0), cam_pos, fr, Color(1.0, 0.56, 0.12, fa * 0.95), 12)
					_im_billboard_disc(_vfx_mesh, ep + Vector3(0.0, (5.0 + fu * 5.0) * sc, 0.0), cam_pos, fr * 0.58, Color(1.0, 0.94, 0.72, fa), 10)
				# Expanding ocean surface shockwave ring (0..1.8s -> 68m radius!)
				if et < 1.8:
					var su := clampf(et / 1.8, 0.0, 1.0)
					var sr := lerpf(4.0, 68.0, pow(su, 0.58)) * sc
					var sw := lerpf(3.2, 1.1, su) * sc
					var sa := (1.0 - su) * 0.88
					_im_flat_ring(_vfx_mesh, ep + Vector3(0.0, 0.75, 0.0), sr, sr + sw, Color(0.86, 0.96, 1.0, sa), 20)
			elif kind == "water_plume":
				# Compact shell / torpedo surface flash & white-cyan water shock ring
				if et < 0.85:
					var fu := clampf(et / 0.85, 0.0, 1.0)
					var fr := lerpf(2.0, 9.5, pow(fu, 0.40)) * sc
					var fa := (1.0 - fu) * (1.0 - fu)
					_im_billboard_disc(_vfx_mesh, ep + Vector3(0.0, 3.0 * sc, 0.0), cam_pos, fr, Color(1.0, 0.76, 0.34, fa * 0.85), 10)
				if et < 1.2:
					var su := clampf(et / 1.2, 0.0, 1.0)
					var sr := lerpf(2.5, 34.0, pow(su, 0.56)) * sc
					var sw := lerpf(2.0, 0.7, su) * sc
					var sa := (1.0 - su) * 0.80
					_im_flat_ring(_vfx_mesh, ep + Vector3(0.0, 0.6, 0.0), sr, sr + sw, Color(0.88, 0.96, 1.0, sa), 16)
			elif kind == "shore_explosion":
				# 1. Blazing orange-white initial detonation flash (0..0.75s)
				if et < 0.75:
					var fl_u := clampf(et / 0.75, 0.0, 1.0)
					var fl_r := lerpf(3.5, 16.5, pow(fl_u, 0.32)) * sc
					var fl_a := (1.0 - fl_u) * (1.0 - fl_u)
					_im_billboard_disc(_vfx_mesh, ep + Vector3(0.0, 2.5 * sc, 0.0), cam_pos, fl_r, Color(1.0, 0.62, 0.14, fl_a * 0.96), 12)
					_im_billboard_disc(_vfx_mesh, ep + Vector3(0.0, 2.2 * sc, 0.0), cam_pos, fl_r * 0.55, Color(1.0, 0.97, 0.84, fl_a), 10)
				# 2. Rising fiery mushroom core (0..1.85s)
				if et < 1.85:
					var mc_u := clampf(et / 1.85, 0.0, 1.0)
					var mc_h := lerpf(2.0, 17.5, pow(mc_u, 0.58)) * sc
					var mc_r := lerpf(2.8, 10.5, pow(mc_u, 0.45)) * sc
					var mc_a := (1.0 - mc_u) * (1.0 - mc_u) * 0.92
					_im_billboard_disc(_vfx_mesh, ep + Vector3(0.0, mc_h, 0.0), cam_pos, mc_r, Color(1.0, 0.42, 0.08, mc_a), 10)
					_im_billboard_disc(_vfx_mesh, ep + Vector3(0.0, mc_h * 0.85, 0.0), cam_pos, mc_r * 0.56, Color(1.0, 0.82, 0.32, mc_a * 0.95), 8)
				# 3. Ground blast shockwave ring (0..1.15s)
				if et < 1.15:
					var sr_u := clampf(et / 1.15, 0.0, 1.0)
					var sr := lerpf(2.2, 34.0, pow(sr_u, 0.52)) * sc
					var sw := lerpf(2.2, 0.8, sr_u) * sc
					var sa := (1.0 - sr_u) * 0.82
					_im_flat_ring(_vfx_mesh, ep + Vector3(0.0, 0.65, 0.0), sr, sr + sw, Color(1.0, 0.78, 0.42, sa), 18)
			elif kind == "airburst":
				# Blinding white-orange proximity-fuse airburst flash + 3D expanding shockwave ring
				if et < 1.25:
					var fu := clampf(et / 1.25, 0.0, 1.0)
					var fr := lerpf(2.8, 17.0, pow(fu, 0.35)) * sc
					var fa := (1.0 - fu) * (1.0 - fu)
					_im_billboard_disc(_vfx_mesh, ep, cam_pos, fr, Color(1.0, 0.74, 0.26, fa * 0.95), 12)
					_im_billboard_disc(_vfx_mesh, ep, cam_pos, fr * 0.55, Color(1.0, 0.98, 0.90, fa), 10)
				if et < 1.35:
					var su := clampf(et / 1.35, 0.0, 1.0)
					var sr := lerpf(2.5, 42.0, pow(su, 0.52)) * sc
					var sa := (1.0 - su) * 0.82
					_im_billboard_ring(_vfx_mesh, ep, cam_pos, sr, sr + 1.8 * sc, Color(1.0, 0.88, 0.62, sa), 18)
		_vfx_mesh.surface_end()
		_vfx_mi.visible = true
	else:
		_vfx_mi.visible = false


func _emit_missile_smoke_ribbon(m: Dictionary, cam_pos: Vector3) -> void:
	var pts: PackedVector3Array = m["trail_pts"]
	var ages: PackedFloat32Array = m["trail_ages"]
	var widths: PackedFloat32Array = m["trail_widths"]
	var types: PackedInt32Array = m["trail_types"]
	var head: int = int(m["trail_head"])
	var cnt: int = int(m["trail_count"])
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_col := Color.TRANSPARENT
	var has_prev := false

	for i: int in range(cnt):
		var idx := posmod(head - cnt + i, TRAIL_MAX_PTS)
		var age := ages[idx]
		if age >= TRAIL_MAX_AGE:
			has_prev = false
			continue
		var p := pts[idx]
		var life_u := clampf(age / TRAIL_MAX_AGE, 0.0, 1.0)
		var half_w := widths[idx] * lerpf(0.65, 2.9, pow(life_u, 0.65))
		var alpha := (1.0 - life_u) * (1.0 - life_u) * (0.64 if types[idx] == 0 else 0.72)
		var col := Color(0.92, 0.95, 0.99, alpha) if types[idx] == 0 else Color(0.86, 0.88, 0.90, alpha)

		var tang := Vector3.UP
		if i + 1 < cnt:
			var next_idx := posmod(head - cnt + i + 1, TRAIL_MAX_PTS)
			tang = (pts[next_idx] - p).normalized()
		elif i > 0:
			var prev_idx := posmod(head - cnt + i - 1, TRAIL_MAX_PTS)
			tang = (p - pts[prev_idx]).normalized()
		var to_cam := (cam_pos - p).normalized()
		var side := tang.cross(to_cam)
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()
		var cur_l := p - side * half_w
		var cur_r := p + side * half_w
		if has_prev:
			_im_quad_grad(_smoke_mesh, prev_l, prev_r, cur_r, cur_l, prev_col, col)
		prev_l = cur_l
		prev_r = cur_r
		prev_col = col
		has_prev = true


func _emit_drone_smoke_ribbon(cam_pos: Vector3) -> void:
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_col := Color.TRANSPARENT
	var has_prev := false
	for i: int in range(_drone_trail_count):
		var idx := posmod(_drone_trail_head - _drone_trail_count + i, DRONE_TRAIL_MAX_PTS)
		var age := _drone_trail_ages[idx]
		if age >= 3.8:
			has_prev = false
			continue
		var p := _drone_trail_pts[idx]
		var u := clampf(age / 3.8, 0.0, 1.0)
		var half_w := lerpf(0.75, 4.2, u)
		var col := Color(0.22, 0.20, 0.20, (1.0 - u) * 0.76)
		var tang := Vector3.DOWN
		if i + 1 < _drone_trail_count:
			var nidx := posmod(_drone_trail_head - _drone_trail_count + i + 1, DRONE_TRAIL_MAX_PTS)
			tang = (_drone_trail_pts[nidx] - p).normalized()
		var side := tang.cross((cam_pos - p).normalized())
		if side.length_squared() < 0.0001:
			side = Vector3.RIGHT
		else:
			side = side.normalized()
		var cur_l := p - side * half_w
		var cur_r := p + side * half_w
		if has_prev:
			_im_quad_grad(_smoke_mesh, prev_l, prev_r, cur_r, cur_l, prev_col, col)
		prev_l = cur_l
		prev_r = cur_r
		prev_col = col
		has_prev = true


# ==============================================================================
# RESOURCE & POOL INITIALIZATION
# ==============================================================================
func _init_materials() -> void:
	_mat_solid_vc = StandardMaterial3D.new()
	_mat_solid_vc.vertex_color_use_as_albedo = true
	_mat_solid_vc.albedo_color = Color.WHITE
	_mat_solid_vc.roughness = 0.76
	_mat_solid_vc.metallic = 0.14
	_mat_solid_vc.metallic_specular = 0.22
	_mat_solid_vc.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_smoke_ribbon = StandardMaterial3D.new()
	_mat_smoke_ribbon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_smoke_ribbon.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_smoke_ribbon.vertex_color_use_as_albedo = true
	_mat_smoke_ribbon.albedo_color = Color.WHITE
	_mat_smoke_ribbon.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_smoke_ribbon.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_smoke_ribbon.render_priority = 2

	_mat_additive_vfx = StandardMaterial3D.new()
	_mat_additive_vfx.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_additive_vfx.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_additive_vfx.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat_additive_vfx.vertex_color_use_as_albedo = true
	_mat_additive_vfx.albedo_color = Color.WHITE
	_mat_additive_vfx.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_additive_vfx.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_additive_vfx.render_priority = 3


func _init_pools() -> void:
	_drone_trail_pts.resize(DRONE_TRAIL_MAX_PTS)
	_drone_trail_ages.resize(DRONE_TRAIL_MAX_PTS)
	_drone_trail_ages.fill(99.0)

	_missiles.clear()
	for i: int in range(TOTAL_MISSILE_SLOTS):
		var pts := PackedVector3Array()
		pts.resize(TRAIL_MAX_PTS)
		var ages := PackedFloat32Array()
		ages.resize(TRAIL_MAX_PTS)
		ages.fill(99.0)
		var widths := PackedFloat32Array()
		widths.resize(TRAIL_MAX_PTS)
		widths.fill(0.8)
		var types := PackedInt32Array()
		types.resize(TRAIL_MAX_PTS)
		types.fill(0)
		_missiles.append({
			"active": false,
			"system": "bastion" if i < BASTION_POOL_SIZE else "s400",
			"profile": "bastion" if i < BASTION_POOL_SIZE else "s400",
			"site_id": "bastion_se" if i < BASTION_POOL_SIZE else "s400_nw",
			"is_ship_vls": false,
			"source_name": "",
			"target_id": "",
			"target_pos": Vector3.ZERO,
			"launch_dir": Vector3.UP,
			"is_shore_target": false,
			"has_cap_jettison": (i < BASTION_POOL_SIZE),
			"cruise_speed": BASTION_CRUISE_SPEED if i < BASTION_POOL_SIZE else S400_INTERCEPT_SPEED,
			"cold_dur": BASTION_COLD_DUR if i < BASTION_POOL_SIZE else S400_COLD_DUR,
			"pitch_end": BASTION_PITCH_END if i < BASTION_POOL_SIZE else S400_PITCH_END,
			"jettison_end": BASTION_JETTISON_END if i < BASTION_POOL_SIZE else S400_PITCH_END,
			"pn_gain": S400_PN_GAIN,
			"fuse_radius": BASTION_IMPACT_RADIUS if i < BASTION_POOL_SIZE else S400_PROXIMITY_FUSE_M,
			"max_flight_t": 28.0 if i < BASTION_POOL_SIZE else 20.0,
			"boost_burn_end": 0.0,
			"phase": MissilePhase.IDLE,
			"phase_t": 0.0,
			"flight_t": 0.0,
			"linger_t": 0.0,
			"pos": Vector3.ZERO,
			"prev_pos": Vector3.ZERO,
			"launch_pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"dir": Vector3.UP,
			"up": Vector3.FORWARD,
			"az_dir": Vector3.RIGHT,
			"pitch_rad": PI * 0.5,
			"speed": 0.0,
			"fin_deploy": 0.0,
			"has_nose_cap": false,
			"thruster_active": false,
			"thruster_sign": 1.0,
			"exhaust_active": false,
			"exhaust_power": 0.0,
			"target_is_barge": false,
			"target_xz": Vector2.ZERO,
			"target_label": "",
			"trail_pts": pts,
			"trail_ages": ages,
			"trail_widths": widths,
			"trail_types": types,
			"trail_head": 0,
			"trail_count": 0,
			"trail_accum": 0.0,
		})

	_caps.clear()
	for _i: int in range(CAP_POOL_SIZE):
		_caps.append({
			"active": false,
			"t": 0.0,
			"pos": Vector3.ZERO,
			"vel": Vector3.ZERO,
			"rot": Vector3.ZERO,
			"ang_vel": Vector3.ZERO,
		})

	_cold_rings.clear()
	for _i: int in range(COLD_RING_POOL_SIZE):
		_cold_rings.append({"active": false, "t": 0.0, "pos": Vector3.ZERO})

	_vfx_events.clear()
	for _i: int in range(VFX_EVENT_POOL_SIZE):
		_vfx_events.append({"active": false, "kind": "water_impact", "pos": Vector3.ZERO, "t": 0.0, "dur": 3.0, "scale": 1.0})


func _build_pooled_visuals() -> void:
	var wide_aabb := AABB(Vector3(-8500.0, -400.0, -8500.0), Vector3(17000.0, 3200.0, 17000.0))

	# 1. Floating 48m Target Barge (BastionTargetBarge — 1 DC!)
	_barge_mi = MeshInstance3D.new()
	_barge_mi.name = "BastionTargetBarge"
	_barge_mi.mesh = _build_target_barge_mesh()
	_barge_mi.layers = 1
	_barge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barge_mi.visible = false
	add_child(_barge_mi)

	# 2. High-Vis Orange-Red Target Practice Drone (S400TargetDrone — 1 DC!)
	_drone_mi = MeshInstance3D.new()
	_drone_mi.name = "S400TargetDrone"
	_drone_mi.mesh = _build_target_drone_mesh()
	_drone_mi.layers = 1
	_drone_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drone_mi.visible = false
	add_child(_drone_mi)

	# 3. Bastion-P / Ship UKSK (Oniks & Kalibr-NK) MultiMesh Pool (10 instances - strictly 1 DC!)
	_bastion_mm = MultiMesh.new()
	_bastion_mm.transform_format = MultiMesh.TRANSFORM_3D
	_bastion_mm.mesh = _build_bastion_missile_mesh()
	_bastion_mm.instance_count = BASTION_POOL_SIZE
	_bastion_mm_inst = MultiMeshInstance3D.new()
	_bastion_mm_inst.name = "BastionMissilesMM"
	_bastion_mm_inst.multimesh = _bastion_mm
	_bastion_mm_inst.layers = 1
	_bastion_mm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bastion_mm_inst.custom_aabb = wide_aabb
	_bastion_mm_inst.visible = false
	add_child(_bastion_mm_inst)

	# 4. S-400 / Ship Redut (9M96E2 & 9M96D) MultiMesh Pool (14 instances - strictly 1 DC!)
	_s400_mm = MultiMesh.new()
	_s400_mm.transform_format = MultiMesh.TRANSFORM_3D
	_s400_mm.mesh = _build_s400_missile_mesh()
	_s400_mm.instance_count = S400_POOL_SIZE
	_s400_mm_inst = MultiMeshInstance3D.new()
	_s400_mm_inst.name = "S400MissilesMM"
	_s400_mm_inst.multimesh = _s400_mm
	_s400_mm_inst.layers = 1
	_s400_mm_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_s400_mm_inst.custom_aabb = wide_aabb
	_s400_mm_inst.visible = false
	add_child(_s400_mm_inst)

	# 5. Dynamic Solid Parts ImmediateMesh (Bastion fins + red nose caps — 1 DC!)
	_parts_mesh = ImmediateMesh.new()
	_parts_mi = MeshInstance3D.new()
	_parts_mi.name = "MissileDynamicPartsImmediate"
	_parts_mi.mesh = _parts_mesh
	_parts_mi.layers = 1
	_parts_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_parts_mi.custom_aabb = wide_aabb
	_parts_mi.visible = false
	add_child(_parts_mi)

	# 6. Unified Smoke Ribbon + Cold Rings + 32m Water Plume ImmediateMesh (1 DC!)
	_smoke_mesh = ImmediateMesh.new()
	_smoke_mi = MeshInstance3D.new()
	_smoke_mi.name = "MissileSmokeRibbonsImmediate"
	_smoke_mi.mesh = _smoke_mesh
	_smoke_mi.layers = 1
	_smoke_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_smoke_mi.custom_aabb = wide_aabb
	_smoke_mi.visible = false
	add_child(_smoke_mi)

	# 7. Unified Additive VFX ImmediateMesh (Thrusters + Ramjet + Explosions + Shockwaves — 1 DC!)
	_vfx_mesh = ImmediateMesh.new()
	_vfx_mi = MeshInstance3D.new()
	_vfx_mi.name = "MissileAdditiveVfxImmediate"
	_vfx_mi.mesh = _vfx_mesh
	_vfx_mi.layers = 1
	_vfx_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vfx_mi.custom_aabb = wide_aabb
	_vfx_mi.visible = false
	add_child(_vfx_mi)


func _build_cameras() -> void:
	_cam_ground = Camera3D.new()
	_cam_ground.name = "DefenseGroundCam"
	_cam_ground.cull_mask = 1
	_cam_ground.fov = 52.0
	_cam_ground.near = 0.25
	_cam_ground.far = 11000.0
	_cam_ground.current = false
	add_child(_cam_ground)

	_cam_chase = Camera3D.new()
	_cam_chase.name = "DefenseMissileChaseCam"
	_cam_chase.cull_mask = 1
	_cam_chase.fov = 58.0
	_cam_chase.near = 0.25
	_cam_chase.far = 11000.0
	_cam_chase.current = false
	add_child(_cam_chase)

	_cam_nose = Camera3D.new()
	_cam_nose.name = "DefenseMissileNoseCam"
	_cam_nose.cull_mask = 1
	_cam_nose.fov = 48.0
	_cam_nose.near = 0.25
	_cam_nose.far = 11000.0
	_cam_nose.current = false
	add_child(_cam_nose)


# ==============================================================================
# PROCEDURAL MATTE PBR MESH BUILDERS (1 DC EACH, 0 EXTERNAL ASSETS!)
# ==============================================================================
func _build_target_barge_mesh() -> ArrayMesh:
	# 48m Floating Naval Target Barge with high-contrast red/white deck & towering octahedral radar reflector
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_hull_dk := Color(0.20, 0.23, 0.26)
	var c_hull_red := Color(0.84, 0.16, 0.14)
	var c_white := Color(0.92, 0.94, 0.95)
	var c_orange := Color(0.96, 0.42, 0.10)
	var c_steel := Color(0.32, 0.36, 0.40)

	# Main 48m x 13m flat-top barge pontoon hull (y in [-1.6, +2.6])
	_st_box(st, Vector3(0.0, 0.4, 0.0), Vector3(13.0, 4.0, 44.0), c_hull_dk)
	# Tapered bow & stern rakes reaching full 48m length
	_st_box(st, Vector3(0.0, 0.9, -23.0), Vector3(11.4, 3.0, 2.6), c_hull_red)
	_st_box(st, Vector3(0.0, 0.9,  23.0), Vector3(11.4, 3.0, 2.6), c_hull_red)
	# Bold high-contrast red/white vertical target stripes along port & starboard flanks
	for sz: float in [-16.0, -8.0, 0.0, 8.0, 16.0]:
		var col := c_hull_red if int(absf(sz)) % 16 == 0 else c_white
		_st_box(st, Vector3( 6.56, 1.2, sz), Vector3(0.14, 2.4, 6.2), col)
		_st_box(st, Vector3(-6.56, 1.2, sz), Vector3(0.14, 2.4, 6.2), col)
	# Main deck bullseye paint panels (red & white concentric target squares)
	_st_box(st, Vector3(0.0, 2.48, 0.0), Vector3(11.2, 0.14, 38.0), c_white)
	_st_box(st, Vector3(0.0, 2.54, 0.0), Vector3(8.6, 0.10, 14.0), c_hull_red)
	_st_box(st, Vector3(0.0, 2.58, 0.0), Vector3(4.2, 0.08, 6.8), c_white)
	# Steel deckhouse & towering 11.5m red/white corner radar reflector billboard (unmistakable at 1km!)
	_st_box(st, Vector3(0.0, 4.4, -10.5), Vector3(7.4, 3.6, 8.5), c_white)
	_st_box(st, Vector3(0.0, 6.4, -10.5), Vector3(7.8, 0.45, 8.9), c_hull_red)
	# Central lattice steel tower & large X-plane radar reflector vanes (red/white quadrants)
	_st_box(st, Vector3(0.0, 7.2, 3.5), Vector3(0.85, 9.4, 0.85), c_steel)
	_st_box(st, Vector3(0.0, 9.4, 3.5), Vector3(9.4, 5.4, 0.28), c_hull_red)
	_st_box(st, Vector3(0.0, 9.4, 3.5), Vector3(0.28, 5.4, 9.4), c_white)
	_st_box(st, Vector3(0.0, 9.4, 3.5), Vector3(4.2, 2.4, 0.36), c_white)
	_st_box(st, Vector3(0.0, 9.4, 3.5), Vector3(0.36, 2.4, 4.2), c_orange)
	# High-visibility orange top target cube
	_st_box(st, Vector3(0.0, 12.6, 3.5), Vector3(1.8, 1.8, 1.8), c_orange)

	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_solid_vc)
	return mesh


func _build_target_drone_mesh() -> ArrayMesh:
	# High-vis orange-red swept-wing jet aerial target drone (8.5m long, 7.2m span, nose -Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_orange := Color(0.96, 0.28, 0.07)
	var c_white := Color(0.95, 0.96, 0.96)
	var c_dark := Color(0.16, 0.18, 0.20)

	# Streamlined jet fuselage along Z (-4.25 nose -> +4.25 tail)
	_st_cyl(st, Vector3(0.0, 0.0, 0.4), 0.44, 0.44, 6.2, c_orange, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, -3.45), 0.05, 0.44, 1.65, c_dark, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, 3.95), 0.44, 0.30, 0.95, c_dark, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	# High-contrast white fuselage identification band
	_st_cyl(st, Vector3(0.0, 0.0, -0.6), 0.46, 0.46, 1.15, c_white, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	# Swept delta main wings (7.2m span) + white high-vis wingtips
	_st_box(st, Vector3(0.0, -0.05, 0.65), Vector3(7.2, 0.16, 1.95), c_orange)
	for sx: float in [-3.1, 3.1]:
		_st_box(st, Vector3(sx, -0.05, 0.85), Vector3(1.15, 0.18, 1.45), c_white)
	# Twin angled vertical stabilizers + ventral jet intake
	_st_box(st, Vector3(0.0, 0.95, 3.05), Vector3(0.16, 1.85, 1.55), c_orange)
	_st_box(st, Vector3(0.0, 1.55, 3.25), Vector3(0.18, 0.55, 1.05), c_white)
	_st_box(st, Vector3(0.0, 0.0, 3.25), Vector3(3.1, 0.14, 0.95), c_orange)
	_st_box(st, Vector3(0.0, -0.52, 0.2), Vector3(0.55, 0.38, 1.8), c_dark)

	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_solid_vc)
	return mesh


func _build_bastion_missile_mesh() -> ArrayMesh:
	# P-800 Oniks (8.9m supersonic cruise missile, nose -Z, tail +Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_body := Color(0.82, 0.85, 0.84)
	var c_olive := Color(0.32, 0.38, 0.30)
	var c_steel := Color(0.24, 0.27, 0.30)
	var c_red := Color(0.84, 0.16, 0.14)
	var c_gold := Color(0.92, 0.74, 0.22)

	# Main cylindrical supersonic airframe (z in [-4.45 .. +4.45])
	_st_cyl(st, Vector3(0.0, 0.0, 0.0), 0.35, 0.35, 8.2, c_body, 12, Vector3(-PI * 0.5, 0.0, 0.0))
	# Distinctive P-800 Oniks conical supersonic ramjet intake spike (revealed once red nose cap jettisons!)
	_st_cyl(st, Vector3(0.0, 0.0, -4.15), 0.30, 0.35, 0.65, c_steel, 12, Vector3(-PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, -4.65), 0.03, 0.24, 1.05, c_steel, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	# Naval tactical stripe bands & aft nozzle collar
	_st_cyl(st, Vector3(0.0, 0.0, -2.55), 0.365, 0.365, 0.42, c_red, 12, Vector3(-PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, -1.85), 0.365, 0.365, 0.26, c_gold, 12, Vector3(-PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, 2.2), 0.36, 0.36, 1.85, c_olive, 12, Vector3(-PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, 4.28), 0.34, 0.28, 0.46, c_steel, 12, Vector3(-PI * 0.5, 0.0, 0.0))

	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_solid_vc)
	return mesh


func _build_s400_missile_mesh() -> ArrayMesh:
	# S-400 48N6E3 Long-Range Air Defense Interceptor (7.5m long, nose -Z, tail +Z)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.88, 0.90, 0.92)
	var c_radome := Color(0.24, 0.27, 0.31)
	var c_red := Color(0.84, 0.18, 0.14)
	var c_steel := Color(0.28, 0.32, 0.36)

	# Main slender interceptor airframe (z in [-3.75 .. +3.75])
	_st_cyl(st, Vector3(0.0, 0.0, 0.45), 0.26, 0.26, 6.1, c_white, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	# Ogive seeker radome nose cone
	_st_cyl(st, Vector3(0.0, 0.0, -3.15), 0.03, 0.26, 1.35, c_radome, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	# Identification stripes & aft rocket nozzle
	_st_cyl(st, Vector3(0.0, 0.0, -1.75), 0.275, 0.275, 0.36, c_red, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	_st_cyl(st, Vector3(0.0, 0.0, 3.60), 0.25, 0.22, 0.38, c_steel, 10, Vector3(-PI * 0.5, 0.0, 0.0))
	# 4 Cruciform tail aerodynamic control fins
	_st_box(st, Vector3(0.0, 0.0, 3.05), Vector3(1.55, 0.07, 1.05), c_steel)
	_st_box(st, Vector3(0.0, 0.0, 3.05), Vector3(0.07, 1.55, 1.05), c_steel)

	var mesh := st.commit()
	mesh.surface_set_material(0, _mat_solid_vc)
	return mesh


# ==============================================================================
# LOW-LEVEL GEOMETRY & MATH HELPERS (ZERO HEAP ALLOCATIONS IN HOT PATH)
# ==============================================================================
func _make_dir_basis(fwd: Vector3, ref_up: Vector3 = Vector3.UP) -> Basis:
	var z_ax := -fwd.normalized()
	if z_ax.length_squared() < 0.001:
		return Basis.IDENTITY
	var up := ref_up
	if up.length_squared() < 0.001 or absf(z_ax.dot(up.normalized())) > 0.985:
		up = Vector3.RIGHT if absf(z_ax.dot(Vector3.RIGHT)) < 0.9 else Vector3.BACK
	var x_ax := up.cross(z_ax).normalized()
	var y_ax := z_ax.cross(x_ax).normalized()
	return Basis(x_ax, y_ax, z_ax)


func _closest_point_dist_3d(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return a.distance_to(p)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return (a + ab * t).distance_to(p)


func _closest_point_dist_xz(a: Vector3, b: Vector3, p: Vector3) -> float:
	var a2 := Vector2(a.x, a.z)
	var b2 := Vector2(b.x, b.z)
	var p2 := Vector2(p.x, p.z)
	var ab := b2 - a2
	var l2 := ab.length_squared()
	if l2 < 0.0001:
		return a2.distance_to(p2)
	var t := clampf((p2 - a2).dot(ab) / l2, 0.0, 1.0)
	return (a2 + ab * t).distance_to(p2)


func _resolve_c4isr_ref() -> Node:
	if _c4isr_ref != null and is_instance_valid(_c4isr_ref):
		return _c4isr_ref
	var tree := get_tree()
	if tree != null:
		_c4isr_ref = tree.get_first_node_in_group("airspace_c4isr_network")
	return _c4isr_ref


func _resolve_exercise_dir() -> Node:
	if _exercise_dir_ref != null and is_instance_valid(_exercise_dir_ref):
		return _exercise_dir_ref
	var tree := get_tree()
	if tree != null:
		_exercise_dir_ref = tree.get_first_node_in_group("live_fire_exercise_director")
	return _exercise_dir_ref


func _get_missile_target_pos(m: Dictionary) -> Vector3:
	var tid_ex: String = str(m["target_id"])
	if tid_ex.begins_with("EX-"):
		var ex_dir := _resolve_exercise_dir()
		if ex_dir != null and ex_dir.has_method("is_target_alive") and bool(ex_dir.call("is_target_alive", tid_ex)):
			var ex_p: Vector3 = ex_dir.call("get_target_live_pos", tid_ex, m["target_pos"] as Vector3) as Vector3
			m["target_pos"] = ex_p
			m["target_xz"] = Vector2(ex_p.x, ex_p.z)
			return ex_p
		return m["target_pos"] as Vector3

	if bool(m["is_ship_vls"]):
		var tid: String = str(m["target_id"])
		if str(m["system"]) == "s400":
			if tid == "drone" and _drone_state == DroneState.FLYING:
				m["target_pos"] = _drone_pos
				return _drone_pos
			if not tid.is_empty():
				var c4 := _resolve_c4isr_ref()
				if c4 != null and c4.has_method("is_track_active") and bool(c4.call("is_track_active", tid)):
					var live_p: Vector3 = c4.call("get_track_live_pos", tid, m["target_pos"] as Vector3) as Vector3
					m["target_pos"] = live_p
					return live_p
			elif _drone_state == DroneState.FLYING and (m["target_pos"] as Vector3).distance_to(_drone_pos) < 160.0:
				m["target_pos"] = _drone_pos
				return _drone_pos
			return m["target_pos"] as Vector3
		# Ship UKSK (Oniks / Kalibr)
		if bool(m["is_shore_target"]):
			return m["target_pos"] as Vector3
		if bool(m["target_is_barge"]) and _barge_state != BargeState.INACTIVE:
			return _barge_pos + Vector3(0.0, 3.0, 0.0)
		if not tid.is_empty():
			var c4s := _resolve_c4isr_ref()
			if c4s != null and c4s.has_method("is_track_active") and bool(c4s.call("is_track_active", tid)):
				var live_ps: Vector3 = c4s.call("get_track_live_pos", tid, m["target_pos"] as Vector3) as Vector3
				m["target_pos"] = live_ps
				return live_ps
		var tp: Vector3 = m["target_pos"] as Vector3
		var wy_s := OceanPhysics.sample_wave_height(tp.x, tp.z) if OceanPhysics != null else 0.0
		return Vector3(tp.x, maxf(wy_s + 1.5, tp.y), tp.z)

	if str(m["system"]) == "s400":
		return _drone_pos if _drone_state != DroneState.INACTIVE else Vector3(0.0, 210.0, -1100.0)
	if bool(m["target_is_barge"]) and _barge_state != BargeState.INACTIVE:
		return _barge_pos + Vector3(0.0, 3.0, 0.0)
	var txz: Vector2 = m["target_xz"] as Vector2
	var wy := OceanPhysics.sample_wave_height(txz.x, txz.y) if OceanPhysics != null else 0.0
	return Vector3(txz.x, wy + 1.5, txz.y)


func _get_missile_target_vel(m: Dictionary) -> Vector3:
	var tid_ex: String = str(m["target_id"])
	if tid_ex.begins_with("EX-"):
		var ex_dir := _resolve_exercise_dir()
		if ex_dir != null and ex_dir.has_method("is_target_alive") and bool(ex_dir.call("is_target_alive", tid_ex)):
			return ex_dir.call("get_target_live_vel", tid_ex) as Vector3
		return Vector3.ZERO

	if bool(m["is_ship_vls"]):
		var tid: String = str(m["target_id"])
		if str(m["system"]) == "s400":
			if tid == "drone" and _drone_state == DroneState.FLYING:
				return _drone_vel
			if not tid.is_empty():
				var c4 := _resolve_c4isr_ref()
				if c4 != null and c4.has_method("is_track_active") and bool(c4.call("is_track_active", tid)):
					return c4.call("get_track_live_vel", tid) as Vector3
			elif _drone_state == DroneState.FLYING and (m["target_pos"] as Vector3).distance_to(_drone_pos) < 160.0:
				return _drone_vel
		return Vector3.ZERO
	if str(m["system"]) == "s400":
		return _drone_vel if _drone_state == DroneState.FLYING else Vector3.ZERO
	return Vector3.ZERO


func _get_site_center_xz(site_id: String) -> Vector2:
	if site_id == "s400_nw":
		return Vector2(-221.0, -280.0)
	if site_id == "s400_ne":
		return Vector2(221.0, -278.0)
	return Vector2(169.0, -134.0)


func _get_primary_active_missile_slot() -> int:
	if _focus_missile_slot >= 0 and _focus_missile_slot < _missiles.size():
		var fm: Dictionary = _missiles[_focus_missile_slot]
		var fph: int = int(fm["phase"])
		if fph != MissilePhase.IDLE and fph != MissilePhase.DETONATED_LINGER:
			return _focus_missile_slot
	for i: int in range(_missiles.size()):
		var m: Dictionary = _missiles[i]
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			_focus_missile_slot = i
			return i
	return -1


func _has_any_active_missile() -> bool:
	for m: Dictionary in _missiles:
		if int(m["phase"]) != MissilePhase.IDLE:
			return true
	return false


func _count_free_missile_slots(sys_type: String) -> int:
	var start_i := 0 if sys_type == "bastion" else BASTION_POOL_SIZE
	var end_i := BASTION_POOL_SIZE if sys_type == "bastion" else TOTAL_MISSILE_SLOTS
	var free_n := 0
	for i: int in range(start_i, end_i):
		var ph: int = int(_missiles[i]["phase"])
		if ph == MissilePhase.IDLE or ph == MissilePhase.DETONATED_LINGER:
			free_n += 1
	return free_n


func _has_live_missile_ribbon(m: Dictionary) -> bool:
	var cnt: int = int(m["trail_count"])
	if cnt < 2:
		return false
	var ages: PackedFloat32Array = m["trail_ages"]
	var head: int = int(m["trail_head"])
	var run_len := 0
	for i: int in range(cnt):
		var idx := posmod(head - cnt + i, TRAIL_MAX_PTS)
		if ages[idx] < TRAIL_MAX_AGE:
			run_len += 1
			if run_len >= 2:
				return true
		else:
			run_len = 0
	return false


func _has_live_drone_ribbon() -> bool:
	if _drone_trail_count < 2:
		return false
	var run_len := 0
	for i: int in range(_drone_trail_count):
		var idx := posmod(_drone_trail_head - _drone_trail_count + i, DRONE_TRAIL_MAX_PTS)
		if _drone_trail_ages[idx] < 3.8:
			run_len += 1
			if run_len >= 2:
				return true
		else:
			run_len = 0
	return false


func _has_any_smoke_content() -> bool:
	if _has_live_drone_ribbon():
		return true
	for m: Dictionary in _missiles:
		if _has_live_missile_ribbon(m):
			return true
	for ring: Dictionary in _cold_rings:
		if bool(ring["active"]):
			return true
	for ev: Dictionary in _vfx_events:
		if bool(ev["active"]):
			return true
	return false


func _has_any_additive_vfx() -> bool:
	if _drone_state == DroneState.FLYING and _drone_vel.length_squared() > 1.0:
		return true
	if _drone_state == DroneState.SHOT_DOWN:
		return true
	for m: Dictionary in _missiles:
		var ph: int = int(m["phase"])
		if ph != MissilePhase.IDLE and ph != MissilePhase.DETONATED_LINGER:
			if bool(m["thruster_active"]) or bool(m["exhaust_active"]):
				return true
	for ev: Dictionary in _vfx_events:
		if not bool(ev["active"]):
			continue
		var kind: String = str(ev["kind"])
		var et: float = float(ev["t"])
		if kind == "water_impact" and et < 2.4:
			return true
		if kind == "water_plume" and et < 1.2:
			return true
		if kind == "shore_explosion" and et < 1.85:
			return true
		if kind == "airburst" and et < 1.35:
			return true
	return false


func _phase_to_id(sys_type: String, ph: int) -> String:
	if sys_type == "bastion":
		match ph:
			MissilePhase.COLD_LAUNCH:
				return "COLD_LAUNCH"
			MissilePhase.PITCH_OVER_THRUSTERS:
				return "PITCH_OVER_THRUSTERS"
			MissilePhase.NOSE_CAP_JETTISON:
				return "NOSE_CAP_JETTISON"
			MissilePhase.SEA_SKIMMING_CRUISE:
				return "SEA_SKIMMING_CRUISE"
			_:
				return "IMPACT_DETONATION"
	else:
		match ph:
			MissilePhase.COLD_LAUNCH:
				return "COLD_LAUNCH"
			MissilePhase.PITCH_OVER_THRUSTERS:
				return "GAS_DYNAMIC_PITCHOVER"
			MissilePhase.BOOSTER_IGNITION_INTERCEPT:
				return "BOOSTER_IGNITION_INTERCEPT"
			_:
				return "AIRBURST_DETONATION"


func _phase_to_vi_label(sys_type: String, ph: int) -> String:
	if sys_type == "bastion":
		match ph:
			MissilePhase.COLD_LAUNCH:
				return "1. PHÓNG LẠNH THẲNG ĐỨNG"
			MissilePhase.PITCH_OVER_THRUSTERS:
				return "2. ĐỘNG CƠ MŨI XOAY HƯỚNG"
			MissilePhase.NOSE_CAP_JETTISON:
				return "3. TÁCH CHỤP MŨI & ĐỐT RAMJET"
			MissilePhase.SEA_SKIMMING_CRUISE:
				return "4. BAY BÁM MẶT BIỂN SIÊU THANH"
			_:
				return "5. CÔNG PHÁ MỤC TIÊU"
	else:
		match ph:
			MissilePhase.COLD_LAUNCH:
				return "1. PHÓNG LẠNH ỐNG ĐỨNG"
			MissilePhase.PITCH_OVER_THRUSTERS:
				return "2. XOAY ĐÓN ĐẦU KHÍ ĐỘNG"
			MissilePhase.BOOSTER_IGNITION_INTERCEPT:
				return "3. ĐỐT TẦNG CHÍNH · DẪN ĐƯỜNG PN"
			_:
				return "4. KÍCH NỔ CẬN ĐÍCH TRÊN KHÔNG"


# ---- ImmediateMesh drawing helpers ----
func _im_quad(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	if n.length_squared() < 0.001:
		n = Vector3.UP
	im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(a)
	im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(b)
	im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(c)
	im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(a)
	im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(c)
	im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(d)


func _im_quad_grad(im: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col_ab: Color, col_cd: Color) -> void:
	im.surface_set_color(col_ab); im.surface_add_vertex(a)
	im.surface_set_color(col_ab); im.surface_add_vertex(b)
	im.surface_set_color(col_cd); im.surface_add_vertex(c)
	im.surface_set_color(col_ab); im.surface_add_vertex(a)
	im.surface_set_color(col_cd); im.surface_add_vertex(c)
	im.surface_set_color(col_cd); im.surface_add_vertex(d)


func _im_cone_xf(im: ImmediateMesh, xf: Transform3D, base_local: Vector3, tip_local: Vector3, r: float, col: Color, segs: int) -> void:
	var tip_w := xf * tip_local
	var base_w := xf * base_local
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p0 := xf * (base_local + Vector3(cos(a0) * r, sin(a0) * r, 0.0))
		var p1 := xf * (base_local + Vector3(cos(a1) * r, sin(a1) * r, 0.0))
		var n := (p1 - tip_w).cross(p0 - tip_w).normalized()
		if n.length_squared() < 0.001:
			n = Vector3.UP
		im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(tip_w)
		im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(p0)
		im.surface_set_color(col); im.surface_set_normal(n); im.surface_add_vertex(p1)
		im.surface_set_color(col.darkened(0.18)); im.surface_set_normal(-n); im.surface_add_vertex(base_w)
		im.surface_set_color(col.darkened(0.18)); im.surface_set_normal(-n); im.surface_add_vertex(p1)
		im.surface_set_color(col.darkened(0.18)); im.surface_set_normal(-n); im.surface_add_vertex(p0)


func _im_flame_cone(im: ImmediateMesh, origin: Vector3, dir: Vector3, r0: float, r1: float, length: float, c0: Color, c1: Color, segs: int) -> void:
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
		var b0 := origin + dir0 * r0
		var b1 := origin + dir1 * r0
		var t0 := tip + dir0 * r1
		var t1 := tip + dir1 * r1
		_im_quad_grad(im, b0, b1, t1, t0, c0, c1)


func _im_plume_column(im: ImmediateMesh, base_pos: Vector3, height: float, r_bot: float, r_top: float, c_bot: Color, c_top: Color, segs: int) -> void:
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


func _im_flat_ring(im: ImmediateMesh, center: Vector3, r_in: float, r_out: float, col: Color, segs: int) -> void:
	var c_edge := Color(col.r, col.g, col.b, 0.0)
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var i0 := center + Vector3(cos(a0) * r_in, 0.0, sin(a0) * r_in)
		var i1 := center + Vector3(cos(a1) * r_in, 0.0, sin(a1) * r_in)
		var o0 := center + Vector3(cos(a0) * r_out, 0.0, sin(a0) * r_out)
		var o1 := center + Vector3(cos(a1) * r_out, 0.0, sin(a1) * r_out)
		_im_quad_grad(im, i0, i1, o1, o0, col, c_edge)


func _im_billboard_disc(im: ImmediateMesh, center: Vector3, cam_pos: Vector3, r: float, col: Color, segs: int) -> void:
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


func _im_billboard_ring(im: ImmediateMesh, center: Vector3, cam_pos: Vector3, r_in: float, r_out: float, col: Color, segs: int) -> void:
	var to_cam := (cam_pos - center).normalized()
	if to_cam.length_squared() < 0.001:
		to_cam = Vector3.BACK
	var up := Vector3.UP if absf(to_cam.dot(Vector3.UP)) < 0.94 else Vector3.RIGHT
	var ax := up.cross(to_cam).normalized()
	var ay := to_cam.cross(ax).normalized()
	var c_edge := Color(col.r, col.g, col.b, 0.0)
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var d0 := ax * cos(a0) + ay * sin(a0)
		var d1 := ax * cos(a1) + ay * sin(a1)
		_im_quad_grad(im, center + d0 * r_in, center + d1 * r_in, center + d1 * r_out, center + d0 * r_out, col, c_edge)


# ---- Build-time SurfaceTool helpers (used once in _ready) ----
func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n := (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


func _st_box(st: SurfaceTool, center: Vector3, sz: Vector3, col: Color) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var v: Array[Vector3] = [
		center + Vector3(-hx, -hy, hz), center + Vector3(-hx, hy, hz),
		center + Vector3(hx, hy, hz), center + Vector3(hx, -hy, hz),
		center + Vector3(-hx, -hy, -hz), center + Vector3(-hx, hy, -hz),
		center + Vector3(hx, hy, -hz), center + Vector3(hx, -hy, -hz),
	]
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


func _st_cyl(st: SurfaceTool, center: Vector3, r_top: float, r_bot: float, height: float, col: Color, segs: int, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var cxf := Transform3D(Basis.from_euler(rot_euler), center)
	var y0 := -height * 0.5
	var y1 := height * 0.5
	var c_bot := cxf * Vector3(0.0, y0, 0.0)
	var c_top := cxf * Vector3(0.0, y1, 0.0)
	var n_bot := (cxf.basis * Vector3.DOWN).normalized()
	var n_top := (cxf.basis * Vector3.UP).normalized()
	for s: int in range(segs):
		var a0 := (float(s) / float(segs)) * TAU
		var a1 := (float(s + 1) / float(segs)) * TAU
		var p_b0 := cxf * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1 := cxf * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0 := cxf * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1 := cxf * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.001:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.001:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)
