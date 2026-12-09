extends Node3D
class_name MarineBaseAndDefense

## Marine Brigade 147 Base (x in [148,246], z in [-245.5,-150.5]),
## V5.0 Wave 5 Real-Scale Fortified Missile Defense Compounds:
## - S400_Site_NW: (-221, 2.46, -280), 54m x 40m, East Gate podium (-195.5, 2.48, -280.0)
## - S400_Site_NE: (221, 2.46, -278), 54m x 44m, West Gate podium (195.5, 2.48, -278.0)
## - BastionP_Site_SE: (169, 2.46, -134), 54m x 26m (strictly z <= -118.0), NW Gate podium (144.0, 2.48, -138.0)
## Automated 14:00-14:30 & manual [E] Combat Readiness Trigger System (6 elevating cradles, 5 animated radars).
## Strictly 0 dynamic lights (emissive beacons + lightweight welding GPUParticles3D), Matte PBR, < 25 DC combined.

signal combat_alert_changed(active: bool, source_name: String)

const GROUND_Y: float = 2.46
const PAD_Y: float = 2.48
const DRILL_START_HOUR: float = 14.0
const DRILL_END_HOUR: float = 14.5
const AUTO_DRILL_DUR_BALANCED_SEC: float = 35.0
const AUTO_DRILL_DUR_INTENSE_SEC: float = 45.0
const ELEVATE_SPEED_DEG: float = 22.0
const STOW_SPEED_DEG: float = 18.0

const S400_NW_POS: Vector3 = Vector3(-221.0, GROUND_Y, -280.0)
const S400_NE_POS: Vector3 = Vector3(221.0, GROUND_Y, -278.0)
const BASTION_SE_POS: Vector3 = Vector3(169.0, GROUND_Y, -134.0)
const SITE_READY_ELEV_DEG: float = 88.5
const SITE_IDS: PackedStringArray = ["s400_nw", "s400_ne", "bastion_se"]
const SITE_CRADLE_INDICES: Dictionary = {
	"s400_nw": [0, 1],
	"s400_ne": [2, 3],
	"bastion_se": [4, 5],
}
const BASTION_MUZZLES_LOCAL: Array[Vector3] = [
	Vector3(-0.640, 0.940, -8.520),
	Vector3( 0.640, 0.940, -8.520),
]
const S400_MUZZLES_LOCAL: Array[Vector3] = [
	Vector3(-0.680, 0.751, -7.913),
	Vector3( 0.680, 0.751, -7.913),
	Vector3(-0.560, 1.680, -7.913),
	Vector3( 0.560, 1.680, -7.913),
]
const BUNKER_DOOR_LED_POSITIONS: Array[Vector3] = [
	Vector3( 161.70, 5.04, -140.50), # bastion_se
	Vector3(-233.92, 5.04, -268.60), # s400_nw
	Vector3( 233.92, 5.04, -264.60), # s400_ne
]

var occluder_boxes: Array[AABB] = []

var _launcher_cradles: Array[Node3D] = []
var _radars: Array[Node3D] = []
var _radar_speeds: PackedFloat32Array = PackedFloat32Array()
var _osc_radars: Array[Node3D] = []
var _osc_base_yaws: PackedFloat32Array = PackedFloat32Array()
var _osc_phases: PackedFloat32Array = PackedFloat32Array()
var _osc_speeds: PackedFloat32Array = PackedFloat32Array()
var _osc_site_times: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _alert_beacon_mat: StandardMaterial3D = null
var _station_lamp_mat: StandardMaterial3D = null
var _bunker_led_mat: StandardMaterial3D = null
var _welding_arc_mesh: MeshInstance3D = null
var _welding_particles: GPUParticles3D = null
var _brigade_flag_cloth: Node3D = null
var _base_lamp_mat: StandardMaterial3D = null
var _game_state: Node = null

var _manual_alert_remaining: float = 0.0
var _auto_drill_remaining: float = 0.0
var _last_auto_drill_day: int = -1
var _alert_source: String = ""
var _alert_active: bool = false
var _current_elev_deg: float = 0.0
var _site_overrides: Dictionary = {
	"s400_nw": false,
	"s400_ne": false,
	"bastion_se": false,
}
var _site_elev_deg: Dictionary = {
	"s400_nw": 0.0,
	"s400_ne": 0.0,
	"bastion_se": 0.0,
}
var _anim_t: float = 0.0
var _osc_t: float = 0.0

## Reusable PBR materials specific to military defense structures (0 per-frame allocs)
var _m_olive: StandardMaterial3D = null
var _m_olive_dark: StandardMaterial3D = null
var _m_camo: StandardMaterial3D = null
var _m_sand: StandardMaterial3D = null
var _m_weld_arc: StandardMaterial3D = null

## Cached static Matte PBR defense materials & meshes shared across all 3 missile compounds (< 25 DC)
static var _m_vc_defense: StandardMaterial3D = null
static var _m_camo_net: StandardMaterial3D = null
static var _m_bigbird_mat: StandardMaterial3D = null
static var _m_signboard_mat: StandardMaterial3D = null
static var _m_brigade_atlas_mat: StandardMaterial3D = null

static var _cached_s400_chassis_mesh: ArrayMesh = null
static var _cached_s400_cradle_mesh: ArrayMesh = null
static var _cached_s400_cradle_pivot: Vector3 = Vector3(0.0, 1.88, 4.65)
static var _cached_bastion_chassis_mesh: ArrayMesh = null
static var _cached_bastion_cradle_mesh: ArrayMesh = null
static var _cached_bastion_cradle_pivot: Vector3 = Vector3(0.0, 1.92, 4.60)
static var _cached_bigbird_head_mesh: ArrayMesh = null
static var _cached_gravestone_head_mesh: ArrayMesh = null
static var _cached_monolit_head_mesh: ArrayMesh = null

var _last_base_lamp_e: float = -1.0
var _last_alert_beacon_e: float = -1.0
var _last_station_lamp_alert: int = -1


static func clear_caches() -> void:
	_m_vc_defense = null
	_m_camo_net = null
	_m_bigbird_mat = null
	_m_signboard_mat = null
	_m_brigade_atlas_mat = null
	_cached_s400_chassis_mesh = null
	_cached_s400_cradle_mesh = null
	_cached_s400_cradle_pivot = Vector3(0.0, 1.88, 4.65)
	_cached_bastion_chassis_mesh = null
	_cached_bastion_cradle_mesh = null
	_cached_bastion_cradle_pivot = Vector3(0.0, 1.92, 4.60)
	_cached_bigbird_head_mesh = null
	_cached_gravestone_head_mesh = null
	_cached_monolit_head_mesh = null

## Build-time accumulators for 1-DC cross-compound shared visual layers (released at end of _ready)
var _st_camo_all: SurfaceTool = null
var _st_signs_all: SurfaceTool = null
var _st_beacons_all: SurfaceTool = null
var _st_lamps_all: SurfaceTool = null
var _s400_chassis_xforms: Array[Transform3D] = []
var _bastion_chassis_xforms: Array[Transform3D] = []


class DefenseInspectionStation extends Node3D:
	var station_title: String = ""
	var station_world_pos: Vector3 = Vector3.ZERO
	var interact_radius: float = 5.0
	var defense_owner: MarineBaseAndDefense = null

	func _ready() -> void:
		add_to_group("interactable_stations")

	func get_interact_prompt() -> String:
		if defense_owner != null and defense_owner.is_combat_alert_active():
			return "[E] Gia hạn báo động SSCĐ · %s" % station_title
		return "[E] Kiểm tra & Báo động SSCĐ · %s" % station_title

	func get_interact_world_pos() -> Vector3:
		return station_world_pos

	func get_interact_radius() -> float:
		return interact_radius

	func trigger_interact() -> String:
		if defense_owner != null:
			defense_owner.trigger_combat_alert(38.0, station_title)
		return "BÁO ĐỘNG SSCĐ (38s): %s nâng bệ phóng 90° & bật radar tác chiến!" % station_title


func _ready() -> void:
	add_to_group("marine_base_defense")
	_game_state = get_node_or_null("/root/GameState")
	_init_military_materials()
	# Ensure shared vertex-color & procedural signboard resources exist before Brigade 147 & missile sites build
	_ensure_defense_shared_resources()
	_ensure_brigade_atlas_material()
	_build_marine_brigade_147_base()

	# Prepare cross-compound 1-DC shared builders for all 3 fortified missile defense sites
	_st_camo_all = SurfaceTool.new()
	_st_camo_all.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_signs_all = SurfaceTool.new()
	_st_signs_all.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_beacons_all = SurfaceTool.new()
	_st_beacons_all.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_lamps_all = SurfaceTool.new()
	_st_lamps_all.begin(Mesh.PRIMITIVE_TRIANGLES)
	_s400_chassis_xforms.clear()
	_bastion_chassis_xforms.clear()

	_build_s400_site("S400_Site_NW", S400_NW_POS, 54.0, 40.0, false)
	_build_s400_site("S400_Site_NE", S400_NE_POS, 54.0, 44.0, true)
	_build_bastion_se_site()
	_register_inspection_stations()
	_finalize_defense_shared_layers()

	for r in _radars:
		if r != null:
			r.set_meta("no_batch", true)
	for o in _osc_radars:
		if o != null:
			o.set_meta("no_batch", true)
	for c in _launcher_cradles:
		if c != null:
			c.set_meta("no_batch", true)
	if _welding_arc_mesh != null:
		_welding_arc_mesh.set_meta("no_batch", true)
	if _brigade_flag_cloth != null:
		_brigade_flag_cloth.set_meta("no_batch", true)
	for dyn_name: String in ["PT76_AmphibiousTank", "BTR60PB_GarageAPC", "MotorPool_UAZ469"]:
		var dn := _find_node_by_name(self, dyn_name)
		if dn != null:
			dn.set_meta("no_batch", true)
	WorldBuilderUtils.batch_static_meshes(self, 150.0, true)


func _exit_tree() -> void:
	_launcher_cradles.clear()
	_radars.clear()
	_osc_radars.clear()
	_welding_arc_mesh = null
	_welding_particles = null
	_brigade_flag_cloth = null
	_base_lamp_mat = null
	_alert_beacon_mat = null
	_station_lamp_mat = null
	_bunker_led_mat = null
	_m_olive = null
	_m_olive_dark = null
	_m_camo = null
	_m_sand = null
	_m_weld_arc = null
	_game_state = null
	_manual_alert_remaining = 0.0
	_auto_drill_remaining = 0.0
	_last_auto_drill_day = -1
	_alert_active = false
	occluder_boxes.clear()


func _process(delta: float) -> void:
	_anim_t += delta
	var cur_time: float = float(_game_state.get("time_of_day")) if _game_state != null else 6.75
	var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var cur_storm: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0

	# 1. Update combat readiness alert state (manual trigger OR paced 14:00 SSCD drill)
	if _manual_alert_remaining > 0.0:
		_manual_alert_remaining = maxf(0.0, _manual_alert_remaining - delta)
	if _auto_drill_remaining > 0.0:
		_auto_drill_remaining = maxf(0.0, _auto_drill_remaining - delta)
	var in_cinematic := (GameState != null and GameState.cinematic_playing)
	var in_title := (GameState != null and GameState.title_screen_open)
	if GameState != null and not in_cinematic and not in_title:
		var cur_day := GameState.current_day
		if cur_day < _last_auto_drill_day:
			_last_auto_drill_day = -1
			_auto_drill_remaining = 0.0
		var pacing_mode := GameState.event_pacing_mode
		if (
			pacing_mode != "relaxed"
			and not _alert_active
			and _auto_drill_remaining <= 0.0
			and cur_time >= DRILL_START_HOUR
			and cur_time < DRILL_END_HOUR
			and _last_auto_drill_day != cur_day
		):
			var day_qualifies := false
			var drill_dur := AUTO_DRILL_DUR_BALANCED_SEC
			if pacing_mode == "intense":
				day_qualifies = (cur_day >= 2 and (cur_day % 2) == 0)
				drill_dur = AUTO_DRILL_DUR_INTENSE_SEC
			else:
				day_qualifies = (cur_day >= 3 and (cur_day % 3) == 0)
				drill_dur = AUTO_DRILL_DUR_BALANCED_SEC
			if day_qualifies and GameState.can_trigger_major_event():
				_last_auto_drill_day = cur_day
				_auto_drill_remaining = drill_dur
				GameState.mark_major_event_triggered()
	var is_daily_drill := (not in_cinematic) and (_auto_drill_remaining > 0.0)
	var now_active := (_manual_alert_remaining > 0.0) or is_daily_drill
	if now_active != _alert_active:
		_alert_active = now_active
		var src := _alert_source if _manual_alert_remaining > 0.0 else "Diễn tập SSCĐ 14:00"
		if not _alert_active:
			src = "Trực ban thường xuyên"
		combat_alert_changed.emit(_alert_active, src)

	# 2. Smooth hydraulic launcher canister elevation per site (0 deg stowed <-> 90 deg vertical launch; dirty-checked!)
	var max_elev_deg: float = 0.0
	for site_id: String in SITE_IDS:
		var site_active: bool = _alert_active or bool(_site_overrides[site_id])
		var target_deg: float = 90.0 if site_active else 0.0
		var prev_deg: float = float(_site_elev_deg[site_id])
		var rate: float = ELEVATE_SPEED_DEG if target_deg > prev_deg else STOW_SPEED_DEG
		var cur_deg: float = move_toward(prev_deg, target_deg, rate * delta)
		if cur_deg > max_elev_deg:
			max_elev_deg = cur_deg
		if absf(cur_deg - prev_deg) > 0.0005:
			_site_elev_deg[site_id] = cur_deg
			var elev_rad: float = deg_to_rad(cur_deg)
			var cradle_ids: Array = SITE_CRADLE_INDICES[site_id]
			for ci_v: Variant in cradle_ids:
				var ci: int = int(ci_v)
				if ci >= 0 and ci < _launcher_cradles.size():
					var cradle := _launcher_cradles[ci]
					if cradle != null:
						cradle.rotation.x = elev_rad
	_current_elev_deg = max_elev_deg

	if not is_visible_in_tree():
		return

	# 3. Continuously spin 91N6E Big Bird & Monolit-B radars (faster during combat alert or site override)
	for i: int in range(_radars.size()):
		var rad := _radars[i]
		if rad != null:
			var r_site: String = SITE_IDS[i] if i < SITE_IDS.size() else ""
			var r_active: bool = _alert_active or (not r_site.is_empty() and bool(_site_overrides[r_site]))
			var radar_mult := 2.1 if r_active else 1.0
			rad.rotation.y += _radar_speeds[i] * radar_mult * delta

	# 3b. Automatically oscillate/sweep 92N6E Grave Stone X-band fire-control radars
	_osc_t += delta * (2.25 if _alert_active else 1.0)
	for i: int in range(_osc_radars.size()):
		var osc := _osc_radars[i]
		if osc != null:
			var o_site: String = SITE_IDS[i] if i < 2 else ""
			var o_active: bool = _alert_active or (not o_site.is_empty() and bool(_site_overrides[o_site]))
			if i < _osc_site_times.size():
				_osc_site_times[i] += delta * (2.25 if o_active else 1.0)
				osc.rotation.y = _osc_base_yaws[i] + sin(_osc_site_times[i] * _osc_speeds[i] + _osc_phases[i]) * 0.84
			else:
				osc.rotation.y = _osc_base_yaws[i] + sin(_osc_t * _osc_speeds[i] + _osc_phases[i]) * 0.84

	# 4. Flashing red combat-alert beacons (emissive only, 0 OmniLight, dirty-checked when idle!)
	if _alert_beacon_mat != null:
		var target_ab: float
		if _alert_active:
			var pulse := 0.5 + 0.5 * sin(_anim_t * TAU * 2.6)
			target_ab = lerpf(0.35, 6.2, pulse)
		else:
			target_ab = 0.28 + cur_night * 0.55
		if absf(target_ab - _last_alert_beacon_e) > 0.008:
			_last_alert_beacon_e = target_ab
			_alert_beacon_mat.emission_energy_multiplier = target_ab

	if _station_lamp_mat != null:
		var alert_i := 1 if _alert_active else 0
		if _alert_active:
			if _last_station_lamp_alert != 1:
				_last_station_lamp_alert = 1
				_station_lamp_mat.albedo_color = Color(0.95, 0.14, 0.10)
				_station_lamp_mat.emission = Color(1.0, 0.16, 0.10)
			var sp := 0.5 + 0.5 * sin(_anim_t * TAU * 2.6)
			_station_lamp_mat.emission_energy_multiplier = lerpf(1.2, 4.5, sp)
		elif _last_station_lamp_alert != alert_i:
			_last_station_lamp_alert = alert_i
			_station_lamp_mat.albedo_color = Color(0.16, 0.85, 0.36)
			_station_lamp_mat.emission = Color(0.18, 0.95, 0.42)
			_station_lamp_mat.emission_energy_multiplier = 1.4

	# 5. Intermittent garage welding arc flicker & sparks (daytime/maintenance hours)
	if _welding_arc_mesh != null and _welding_particles != null:
		var duty_hour := cur_time >= 6.0 and cur_time <= 19.5
		var burst := sin(_anim_t * 1.15) > -0.15
		var spark_on := duty_hour and burst and cur_storm < 0.7
		if _welding_particles.emitting != spark_on:
			_welding_particles.emitting = spark_on
		if _welding_arc_mesh.visible != spark_on:
			_welding_arc_mesh.visible = spark_on
		if spark_on and _m_weld_arc != null:
			var flicker := 2.5 + absf(sin(_anim_t * 43.0) * cos(_anim_t * 29.0)) * 5.5
			_m_weld_arc.emission_energy_multiplier = flicker

	# 6. Brigade 147 ceremonial flag wind sway & nocturnal emissive base lamps / searchlights (0 dynamic lights!)
	if _brigade_flag_cloth != null:
		var wind_s: float = float(_game_state.get("wind_strength")) if _game_state != null else 0.55
		var wind_mult: float = 0.7 + wind_s * 1.1
		_brigade_flag_cloth.rotation.y = sin(_anim_t * 1.18 * wind_mult + 0.9) * (0.07 + wind_s * 0.05)
	if _base_lamp_mat != null:
		var glow := clampf(cur_night * 1.15 + cur_storm * 0.30, 0.0, 1.0)
		var target_bl := lerpf(0.16, 3.85, glow)
		if absf(target_bl - _last_base_lamp_e) > 0.008:
			_last_base_lamp_e = target_bl
			_base_lamp_mat.emission_energy_multiplier = target_bl


func trigger_combat_alert(duration_sec: float = 38.0, source_name: String = "Báo động SSCĐ") -> void:
	_manual_alert_remaining = maxf(_manual_alert_remaining, maxf(duration_sec, 5.0))
	_alert_source = source_name
	if not _alert_active:
		_alert_active = true
		combat_alert_changed.emit(true, _alert_source)


func is_combat_alert_active() -> bool:
	return _alert_active


func get_launcher_elevation_deg() -> float:
	return _current_elev_deg


func _normalize_site_id(site_id: String) -> String:
	var s := site_id.strip_edges().to_lower()
	if SITE_CRADLE_INDICES.has(s):
		return s
	return ""


func set_site_combat_override(site_id: String, elevated: bool) -> void:
	var key := _normalize_site_id(site_id)
	if key.is_empty():
		return
	_site_overrides[key] = elevated


func get_site_combat_override(site_id: String) -> bool:
	var key := _normalize_site_id(site_id)
	if key.is_empty():
		return false
	return bool(_site_overrides[key])


func get_site_elevation_deg(site_id: String) -> float:
	var key := _normalize_site_id(site_id)
	if key.is_empty():
		return 0.0
	return float(_site_elev_deg[key])


func is_site_ready_to_fire(site_id: String) -> bool:
	return get_site_elevation_deg(site_id) >= SITE_READY_ELEV_DEG


func get_site_center_world_pos(site_id: String) -> Vector3:
	match _normalize_site_id(site_id):
		"bastion_se":
			return BASTION_SE_POS
		"s400_nw":
			return S400_NW_POS
		"s400_ne":
			return S400_NE_POS
		_:
			return BASTION_SE_POS


func get_tube_muzzle_world_transform(site_id: String, tel_idx: int, tube_idx: int) -> Transform3D:
	var key := _normalize_site_id(site_id)
	if key.is_empty():
		return Transform3D.IDENTITY
	var cradle_ids: Array = SITE_CRADLE_INDICES[key]
	var t_clamped: int = clampi(tel_idx, 0, cradle_ids.size() - 1)
	var c_idx: int = int(cradle_ids[t_clamped])
	if c_idx < 0 or c_idx >= _launcher_cradles.size():
		return Transform3D.IDENTITY
	var cradle := _launcher_cradles[c_idx]
	if cradle == null or not is_instance_valid(cradle):
		return Transform3D.IDENTITY
	var local_muzzle: Vector3
	if key == "bastion_se":
		local_muzzle = BASTION_MUZZLES_LOCAL[posmod(tube_idx, BASTION_MUZZLES_LOCAL.size())]
	else:
		local_muzzle = S400_MUZZLES_LOCAL[posmod(tube_idx, S400_MUZZLES_LOCAL.size())]
	var world_xf: Transform3D = cradle.global_transform if cradle.is_inside_tree() else cradle.transform
	var muzzle_origin: Vector3 = world_xf * local_muzzle
	return Transform3D(world_xf.basis.orthonormalized(), muzzle_origin)


func _init_military_materials() -> void:
	_m_olive = StandardMaterial3D.new()
	_m_olive.albedo_color = Color(0.76, 0.84, 0.68)
	_m_olive.metallic = 0.14
	WorldBuilderUtils.apply_pbr_set(_m_olive, "camo_military", Vector3(0.40, 0.40, 0.40), 0.75, 0.90)

	_m_olive_dark = StandardMaterial3D.new()
	_m_olive_dark.albedo_color = Color(0.54, 0.62, 0.50)
	_m_olive_dark.metallic = 0.22
	WorldBuilderUtils.apply_pbr_set(_m_olive_dark, "naval_steel", Vector3(0.38, 0.38, 0.38), 0.85, 0.95)

	_m_camo = WorldBuilderUtils.get_mat("camo_military").duplicate() as StandardMaterial3D
	_m_camo.cull_mode = BaseMaterial3D.CULL_DISABLED

	_m_sand = WorldBuilderUtils.get_mat("sand_beach")

	_alert_beacon_mat = StandardMaterial3D.new()
	_alert_beacon_mat.albedo_color = Color(0.95, 0.12, 0.10)
	_alert_beacon_mat.roughness = 0.74
	_alert_beacon_mat.metallic_specular = 0.22
	_alert_beacon_mat.emission_enabled = true
	_alert_beacon_mat.emission = Color(1.0, 0.12, 0.08)
	_alert_beacon_mat.emission_energy_multiplier = 0.35

	_station_lamp_mat = StandardMaterial3D.new()
	_station_lamp_mat.albedo_color = Color(0.16, 0.85, 0.36)
	_station_lamp_mat.roughness = 0.74
	_station_lamp_mat.metallic_specular = 0.22
	_station_lamp_mat.emission_enabled = true
	_station_lamp_mat.emission = Color(0.18, 0.95, 0.42)
	_station_lamp_mat.emission_energy_multiplier = 1.4

	_m_weld_arc = StandardMaterial3D.new()
	_m_weld_arc.albedo_color = Color(0.95, 0.98, 1.0)
	_m_weld_arc.emission_enabled = true
	_m_weld_arc.emission = Color(0.72, 0.88, 1.0)
	_m_weld_arc.emission_energy_multiplier = 5.0
	_m_weld_arc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_bunker_led_mat = StandardMaterial3D.new()
	_bunker_led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bunker_led_mat.albedo_color = Color(0.22, 1.15, 0.48)

	# Shared emissive warm-white lens material for Brigade 147 watchtower searchlights, gate globes & base lamps (0 lights!)
	_base_lamp_mat = StandardMaterial3D.new()
	_base_lamp_mat.albedo_color = Color(0.98, 0.94, 0.80)
	_base_lamp_mat.roughness = 0.74
	_base_lamp_mat.metallic_specular = 0.20
	_base_lamp_mat.emission_enabled = true
	_base_lamp_mat.emission = Color(1.0, 0.90, 0.62)
	_base_lamp_mat.emission_energy_multiplier = 0.20


# ==============================================================================
# 1. MARINE BRIGADE 147 BASE (x in [148, 246], z in [-245.5, -150.5])
# ==============================================================================
func _build_marine_brigade_147_base() -> void:
	var root := Node3D.new()
	root.name = "MarineBrigade147Base"
	add_child(root)

	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_road := WorldBuilderUtils.get_mat("road_asphalt")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_wood := WorldBuilderUtils.get_mat("wood_brown")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# Single-DC build-time SurfaceTool packing ALL 7 Brigade 147 QĐNDVN signboards & Emulation Board (+1 DC total!)
	var st_brigade_signs := SurfaceTool.new()
	st_brigade_signs.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Base concrete compound apron (Y=2.46), West Gate flare (X[143.0..149.5]), aligned 13m internal E-W road (Z[-198.5..-185.5], matching West Gate exactly!) & Parade Apron (Y=2.495) -- all with real Layer-1 colliders!
	WorldBuilderUtils.add_slab(root, 148.5, 245.5, -245.0, -151.0, GROUND_Y, 0.08, m_conc, true)
	WorldBuilderUtils.add_slab_with_beveled_curbs(root, 143.0, 149.5, -198.5, -185.5, PAD_Y, 0.10, m_road, OceanPhysics.ISLAND_GROUND_Y, 0.45, 12)
	WorldBuilderUtils.add_slab(root, 149.5, 218.0, -198.5, -185.5, PAD_Y, 0.06, m_road, true)
	WorldBuilderUtils.add_slab(root, 168.0, 214.0, -219.0, -206.0, PAD_Y + 0.015, 0.06, m_conc, true)
	# Smooth collider-only transition ramps on Brigade 147 internal road (2.46 -> 2.48) & Parade Apron (2.46 -> 2.495)
	WorldBuilderUtils.add_collider_ramp(root, Vector3(183.75, GROUND_Y, -198.85), Vector3(183.75, PAD_Y, -198.5), 68.5, 0.10)
	WorldBuilderUtils.add_collider_ramp(root, Vector3(183.75, GROUND_Y, -185.15), Vector3(183.75, PAD_Y, -185.5), 68.5, 0.10)
	WorldBuilderUtils.add_collider_ramp(root, Vector3(191.0, GROUND_Y, -205.60), Vector3(191.0, PAD_Y + 0.015, -206.0), 46.0, 0.10)
	WorldBuilderUtils.add_collider_ramp(root, Vector3(191.0, GROUND_Y, -219.40), Vector3(191.0, PAD_Y + 0.015, -219.0), 46.0, 0.10)

	# Perimeter fence posts & rails via MultiMeshInstance3D (leaving wide gate z in [-198.5, -185.5] open!)
	# Grounded flush on OceanPhysics.ISLAND_GROUND_Y (2.40m) to close exterior/interior bottom gaps completely.
	var fence_base_y: float = OceanPhysics.ISLAND_GROUND_Y
	var post_h := 2.41
	var post_y := fence_base_y + post_h * 0.5
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.24, post_h, 0.24)
	post_mesh.material = m_white
	var post_xforms: Array[Transform3D] = []

	var panel_h := 2.04
	var panel_y := fence_base_y + panel_h * 0.5
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(1.0, panel_h, 0.10)
	panel_mesh.material = _m_olive_dark
	var panel_xforms: Array[Transform3D] = []

	# North & South fences (z = -245.5 & z = -150.5, x in [148.5..246.0], 16 uniform bays)
	var ns_spans := 16
	var ns_step := (246.0 - 148.5) / float(ns_spans)
	var ns_panel_len := ns_step - 0.16
	for fz: float in [-245.5, -150.5]:
		for i in range(ns_spans + 1):
			var px := 148.5 + float(i) * ns_step
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(px, post_y, fz)))
			if i < ns_spans:
				panel_xforms.append(Transform3D(
					Basis.IDENTITY.scaled_local(Vector3(ns_panel_len, 1.0, 1.0)),
					Vector3(px + ns_step * 0.5, panel_y, fz)
				))

	# East fence (x = 246.0, z in [-245.5..-150.5], 16 uniform bays closing cleanly into NE & SE corners)
	var east_spans := 16
	var east_step := (-150.5 - (-245.5)) / float(east_spans)
	var east_panel_len := east_step - 0.16
	var rot_ew := Basis.from_euler(Vector3(0.0, PI * 0.5, 0.0))
	for i in range(east_spans):
		var z0 := -245.5 + float(i) * east_step
		if i > 0:
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(246.0, post_y, z0)))
		var b_e := rot_ew.scaled_local(Vector3(east_panel_len, 1.0, 1.0))
		panel_xforms.append(Transform3D(b_e, Vector3(246.0, panel_y, z0 + east_step * 0.5)))

	# West-North wing (x = 148.5, z in [-245.5..-198.5], joins NW corner post to North gate pillar at Z=-198.4)
	var wn_spans := 8
	var wn_step := (-198.5 - (-245.5)) / float(wn_spans)
	var wn_panel_len := wn_step - 0.16
	for i in range(wn_spans):
		var z0 := -245.5 + float(i) * wn_step
		var b_wn := rot_ew.scaled_local(Vector3(wn_panel_len, 1.0, 1.0))
		panel_xforms.append(Transform3D(b_wn, Vector3(148.5, panel_y, z0 + wn_step * 0.5)))
		post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(148.5, post_y, z0 + wn_step)))

	# West-South wing (x = 148.5, z in [-185.5..-150.5], joins South gate pillar at Z=-185.6 to SW corner post)
	var ws_spans := 6
	var ws_step := (-150.5 - (-185.5)) / float(ws_spans)
	var ws_panel_len := ws_step - 0.16
	for i in range(ws_spans):
		var z0 := -185.5 + float(i) * ws_step
		post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(148.5, post_y, z0)))
		var b_ws := rot_ew.scaled_local(Vector3(ws_panel_len, 1.0, 1.0))
		panel_xforms.append(Transform3D(b_ws, Vector3(148.5, panel_y, z0 + ws_step * 0.5)))

	WorldBuilderUtils.create_multimesh(root, "MarineBaseFencePosts", post_mesh, post_xforms, false, 0.0)
	WorldBuilderUtils.create_multimesh(root, "MarineBaseFencePanels", panel_mesh, panel_xforms, false, 0.0)

	# Invisible solid static fence colliders on layer 1 (1:1 parity with visual panels, keeping gate z in [-198.5, -185.5] open!)
	_add_invisible_collider(root, Vector3(197.25, GROUND_Y + 1.2, -245.5), Vector3(97.5, 2.4, 0.4))
	_add_invisible_collider(root, Vector3(197.25, GROUND_Y + 1.2, -150.5), Vector3(97.5, 2.4, 0.4))
	_add_invisible_collider(root, Vector3(246.0, GROUND_Y + 1.2, -198.0), Vector3(0.4, 2.4, 95.0))
	_add_invisible_collider(root, Vector3(148.5, GROUND_Y + 1.2, -222.0), Vector3(0.4, 2.4, 47.0))
	_add_invisible_collider(root, Vector3(148.5, GROUND_Y + 1.2, -168.0), Vector3(0.4, 2.4, 35.0))

	# ---- A1. West Entrance Gate at (149.4, 2.48, -192.0) — Grand QĐNDVN Main Gate ----
	var gate := Node3D.new()
	gate.name = "WestEntranceGate"
	gate.position = Vector3(149.4, PAD_Y, -192.0)
	root.add_child(gate)
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_bush := WorldBuilderUtils.get_mat("crop_green")
	# Wide twin naval pillars at z = +-6.4 -> 11.4m wide clear vehicle & NPC passage!
	for side_z: float in [-1.0, 1.0]:
		var pz: float = side_z * 6.4
		WorldBuilderUtils.add_box(gate, Vector3(0.0, 3.2, pz), Vector3(1.5, 6.4, 1.5), m_white, true, true)
		WorldBuilderUtils.add_box(gate, Vector3(0.0, 0.65, pz), Vector3(1.75, 1.3, 1.75), m_steel, false, false)
		# Pillar cornice capital, crimson-gold collar & emissive crown lantern globe (0 dynamic lights!)
		WorldBuilderUtils.add_box(gate, Vector3(0.0, 5.42, pz), Vector3(1.70, 0.16, 1.70), m_red, false, false)
		WorldBuilderUtils.add_box(gate, Vector3(0.0, 6.46, pz), Vector3(1.86, 0.24, 1.86), m_white, false, false)
		WorldBuilderUtils.add_box(gate, Vector3(0.0, 6.62, pz), Vector3(1.94, 0.10, 1.94), m_gold, false, false)
		# Lamp pedestal & emissive crown globe seated cleanly atop overhead gold trim (beam gold top = 7.50 -> 0mm burial!)
		WorldBuilderUtils.add_box(gate, Vector3(0.0, 7.74, pz), Vector3(0.76, 0.48, 0.76), m_white, false, false)
		var globe_mi := MeshInstance3D.new()
		var gsm := SphereMesh.new()
		gsm.radius = 0.24
		gsm.height = 0.48
		gsm.radial_segments = 10
		gsm.rings = 6
		gsm.material = _base_lamp_mat
		globe_mi.mesh = gsm
		globe_mi.position = Vector3(0.0, 8.20, pz)
		globe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate.add_child(globe_mi)
		# Embossed National Emblem & Gold Star Medallion on BOTH West (outward) & East (inward) pillar faces
		for face_x: float in [-1.0, 1.0]:
			var fx: float = face_x * 0.78
			var med_g := WorldBuilderUtils.add_cylinder(gate, Vector3(fx, 3.35, pz), 0.50, 0.52, 0.06, m_gold, false, false, 14)
			med_g.rotation.z = PI * 0.5
			var med_r := WorldBuilderUtils.add_cylinder(gate, Vector3(fx + face_x * 0.032, 3.35, pz), 0.42, 0.42, 0.03, m_red, false, false, 14)
			med_r.rotation.z = PI * 0.5
			WorldBuilderUtils.add_sign_panel(
				gate,
				Vector3(fx + face_x * 0.056, 3.35, pz),
				Vector2(0.76, 0.76),
				"national_emblem.png",
				PI * 0.5 if face_x > 0.0 else -PI * 0.5,
				true
			)
			# Decorative vertical crimson-gold pillar strips below medallion
			WorldBuilderUtils.add_box(gate, Vector3(fx, 1.95, pz), Vector3(0.05, 1.15, 0.28), m_red, false, false)
			WorldBuilderUtils.add_box(gate, Vector3(fx + face_x * 0.025, 1.95, pz), Vector3(0.03, 0.96, 0.10), m_gold, false, false)

	# Overhead crimson & gold Brigade 147 naval signboard arch (bottom clearance = 5.6m!)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 6.45, 0.0), Vector3(1.1, 1.7, 14.8), m_red, false, true)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 7.38, 0.0), Vector3(1.3, 0.24, 15.2), m_gold, false, false)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 5.56, 0.0), Vector3(1.3, 0.18, 15.2), m_gold, false, false)
	# Sculpted Golden Naval Star Crest centered atop arch + High-res Brigade 147 Signboard (West & East faces)
	var crest_g := WorldBuilderUtils.add_cylinder(gate, Vector3(0.0, 8.15, 0.0), 0.74, 0.74, 0.24, m_gold, false, false, 14)
	crest_g.rotation.z = PI * 0.5
	var crest_r := WorldBuilderUtils.add_cylinder(gate, Vector3(0.0, 8.15, 0.0), 0.60, 0.60, 0.28, m_red, false, false, 14)
	crest_r.rotation.z = PI * 0.5
	WorldBuilderUtils.add_sign_panel(gate, Vector3(-0.155, 8.15, 0.0), Vector2(1.06, 1.06), "national_emblem.png", -PI * 0.5, true)
	WorldBuilderUtils.add_sign_panel(gate, Vector3( 0.155, 8.15, 0.0), Vector2(1.06, 1.06), "national_emblem.png",  PI * 0.5, true)
	WorldBuilderUtils.add_sign_panel(gate, Vector3(-0.57, 6.45, 0.0), Vector2(6.8, 1.7), "sign_brigade_147.png", -PI * 0.5)
	WorldBuilderUtils.add_sign_panel(gate, Vector3( 0.57, 6.45, 0.0), Vector2(6.8, 1.7), "sign_brigade_147.png",  PI * 0.5)

	# Symmetric Twin Guardhouses: North (150.8, -201.35) & South (150.8, -182.65), clear of pillars & >= 2.06m clear of BTR lane!
	for side_z: float in [-1.0, 1.0]:
		var gh_z: float = side_z * 9.35
		WorldBuilderUtils.add_box(gate, Vector3(1.40, 1.55, gh_z), Vector3(2.6, 3.1, 2.8), m_cream, true, true)
		WorldBuilderUtils.add_box(gate, Vector3(1.40, 0.22, gh_z), Vector3(2.74, 0.44, 2.94), m_granite, false, false)
		WorldBuilderUtils.add_box(gate, Vector3(1.40, 3.04, gh_z), Vector3(2.76, 0.16, 2.96), m_white, false, false)
		WorldBuilderUtils.add_box(gate, Vector3(1.40, 2.90, gh_z), Vector3(2.78, 0.08, 2.98), m_red, false, false)
		WorldBuilderUtils.add_hip_roof(gate, Vector3(1.40, 3.1, gh_z), 2.6, 2.8, 0.92, m_roof, 0.40, true)
		WorldBuilderUtils.add_recessed_window(gate, Vector3(0.10, 1.85, gh_z), -PI * 0.5, 1.75, 1.15, false, false)
		# Inner gate-facing observation window (North booth faces +Z, South booth faces -Z)
		WorldBuilderUtils.add_recessed_window(
			gate,
			Vector3(1.40, 1.85, gh_z - side_z * 1.40),
			0.0 if side_z < 0.0 else PI,
			1.75, 1.15, false, false
		)
		WorldBuilderUtils.add_framed_doorway(gate, Vector3(2.70, 0.0, gh_z), PI * 0.5, 1.05, 2.25, false, "wood", false, false)
		# Subtle emissive porch strip above doorway (0 dynamic lights!)
		WorldBuilderUtils.add_box(gate, Vector3(2.76, 2.52, gh_z), Vector3(0.08, 0.08, 0.72), _base_lamp_mat, false, false)

		# Ceremonial Red-Yellow Sentry Podium ("Buc Gac Tieu Binh") tucked neatly behind pillar (world x=151.05, z=-198.35/-185.65, solid top Y=2.78m)
		var pod_pos := Vector3(1.65, 0.0, side_z * 6.35)
		WorldBuilderUtils.add_box(gate, pod_pos + Vector3(0.0, 0.11, 0.0), Vector3(0.96, 0.22, 0.96), m_red, true, false)
		WorldBuilderUtils.add_box(gate, pod_pos + Vector3(0.0, 0.24, 0.0), Vector3(0.88, 0.05, 0.88), m_gold, true, false)
		WorldBuilderUtils.add_box(gate, pod_pos + Vector3(0.0, 0.28, 0.0), Vector3(0.76, 0.04, 0.76), m_white, true, false)
		# Sleek rear ceremonial sun-canopy stanchion + red-gold pyramidal sentry shade (headroom 2.38m)
		WorldBuilderUtils.add_cylinder(gate, pod_pos + Vector3(0.38, 1.24, 0.0), 0.04, 0.05, 2.28, m_gold, false, false, 8)
		WorldBuilderUtils.add_box(gate, pod_pos + Vector3(0.0, 2.40, 0.0), Vector3(1.12, 0.08, 1.12), m_gold, false, false)
		WorldBuilderUtils.add_hip_roof(gate, pod_pos + Vector3(0.0, 2.44, 0.0), 1.04, 1.04, 0.34, m_red, 0.08, false)
		WorldBuilderUtils.add_cylinder(gate, pod_pos + Vector3(0.0, 2.84, 0.0), 0.02, 0.06, 0.16, m_gold, false, false, 6)

		# Symmetric Military Flowerbed flanking outer side of each guardhouse (world x=150.8, z=-204.15/-179.85, >=2.5m clear of BTR!)
		_add_brigade_flowerbed(gate, Vector3(1.40, 0.0, side_z * 12.15), 2.50, 1.50, 0.0, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)

	# Grounded barrier housing pedestal + raised red-white striped barrier arm (open upward 74 deg -> 11m road 100% clear!)
	WorldBuilderUtils.add_box(gate, Vector3(1.2, 0.50, -5.55), Vector3(0.36, 1.00, 0.36), m_red, false, false)
	WorldBuilderUtils.add_box(gate, Vector3(1.2, 1.04, -5.55), Vector3(0.40, 0.08, 0.40), m_gold, false, false)
	var bar_arm := WorldBuilderUtils.add_box(gate, Vector3(1.2, 3.6, -4.83), Vector3(0.14, 5.2, 0.14), m_red, false, false)
	bar_arm.rotation.x = 0.28

	# ---- A2. 2-Story Marine Barracks at (196.0, 2.48, -228.0), South doorway z = -219.2 ----
	var brk := Node3D.new()
	brk.name = "MarineBarracks"
	brk.position = Vector3(196.0, PAD_Y, -228.0)
	root.add_child(brk)
	# Main 2-story concrete structure (36m x 13.6m x 9.2m) + plinth & corner pilasters
	WorldBuilderUtils.add_box(brk, Vector3(0.0, 4.6, 0.0), Vector3(36.0, 9.2, 13.6), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(brk, 36.0, 9.2, 13.6, m_white, 0.54, 4.60)
	# Authentic 4-slope Vietnamese hipped red-tile roof with overhanging eaves & ridge finials
	WorldBuilderUtils.add_hip_roof(brk, Vector3(0.0, 9.2, 0.0), 36.0, 13.6, 3.15, m_roof, 1.15, true)
	# Full-length South 2nd-floor gallery balcony with crisp balustrade railings + veranda support columns
	WorldBuilderUtils.add_balcony(brk, Vector3(0.0, 4.55, 6.8), 0.0, 35.6, 1.90, false)
	for cx in [-15.0, -9.0, -3.6, 3.6, 9.0, 15.0]:
		WorldBuilderUtils.add_box(brk, Vector3(cx, 4.6, 8.52), Vector3(0.42, 9.2, 0.42), m_white, true, false)
	# South Entrance Portico facing z = -219.2 (local z = +8.8 -> walkable low landing top Y = 2.80m!)
	WorldBuilderUtils.add_box(brk, Vector3(0.0, 0.16, 8.8), Vector3(7.6, 0.32, 3.2), m_conc, true, false)
	WorldBuilderUtils.add_box(brk, Vector3(0.0, 0.08, 10.58), Vector3(8.0, 0.16, 0.48), WorldBuilderUtils.get_mat("granite_plinth"), false, false)
	WorldBuilderUtils.add_pitched_gable_roof(brk, Vector3(0.0, 9.15, 7.95), 8.6, 2.6, 1.30, m_roof, m_white, 0.35, true, false)
	WorldBuilderUtils.add_box(brk, Vector3(0.0, 7.95, 8.68), Vector3(10.6, 1.35, 0.20), m_red, false, false)
	WorldBuilderUtils.add_box(brk, Vector3(0.0, 7.95, 8.76), Vector3(10.2, 1.24, 0.06), m_gold, false, false)
	# Slogan 1 ("TRUNG VOI DANG, HIEU VOI DAN") mounted on Barracks South portico frieze (1-DC shared atlas!)
	_append_brigade_atlas_panel(
		st_brigade_signs,
		Vector3(196.0, PAD_Y + 7.95, -228.0 + 8.81),
		0.0,
		Vector2(9.90, 1.14),
		_brigade_atlas_uv(1)
	)
	# Real recessed wooden/glass entrance doorway + 2nd-floor balcony double doors
	WorldBuilderUtils.add_framed_doorway(brk, Vector3(0.0, 0.16, 6.8), 0.0, 3.1, 2.95, true, "wood", false, false)
	WorldBuilderUtils.add_framed_doorway(brk, Vector3(0.0, 4.68, 6.8), 0.0, 2.2, 2.38, true, "glass", false, false)
	# 4-sided recessed framed shuttered windows (1st & 2nd floor, South, North, East, West)
	for wx in [-13.2, -7.8, 7.8, 13.2]:
		WorldBuilderUtils.add_recessed_window(brk, Vector3(wx, 2.35,  6.8), 0.0, 1.9, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(brk, Vector3(wx, 6.75,  6.8), 0.0, 1.9, 1.50, true, false, "shutter_green")
	for wx in [-13.5, -8.5, -3.5, 3.5, 8.5, 13.5]:
		WorldBuilderUtils.add_recessed_window(brk, Vector3(wx, 2.35, -6.8), PI,  1.9, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(brk, Vector3(wx, 6.75, -6.8), PI,  1.9, 1.50, true, false, "shutter_green")
	for wz in [-3.4, 3.4]:
		WorldBuilderUtils.add_recessed_window(brk, Vector3(-18.0, 2.35, wz), -PI * 0.5, 1.8, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(brk, Vector3(-18.0, 6.75, wz), -PI * 0.5, 1.8, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(brk, Vector3( 18.0, 2.35, wz),  PI * 0.5, 1.8, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(brk, Vector3( 18.0, 6.75, wz),  PI * 0.5, 1.8, 1.50, true, false, "shutter_green")
	# Rooftop mechanical stairwell platform + 2 stainless rooftop water tanks + wall AC units
	WorldBuilderUtils.add_box(brk, Vector3(-11.0, 10.25, -4.4), Vector3(5.6, 2.2, 3.0), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(brk, Vector3(-12.2, 11.35, -4.4), PI * 0.5, 0.95)
	WorldBuilderUtils.add_rooftop_water_tank(brk, Vector3( -9.8, 11.35, -4.4), PI * 0.5, 0.95)
	WorldBuilderUtils.add_ac_unit(brk, Vector3(-18.0, 4.2, 0.0), -PI * 0.5)
	WorldBuilderUtils.add_ac_unit(brk, Vector3( 18.0, 4.2, 0.0),  PI * 0.5)
	WorldBuilderUtils.add_ac_unit(brk, Vector3(  0.0, 4.2, -6.8), PI)
	occluder_boxes.append(AABB(Vector3(178.5, PAD_Y, -234.5), Vector3(35.0, 9.0, 13.0)))

	# ---- A3. Obstacle Training Course at (184.0, 2.46, -184.0) ----
	var obs := Node3D.new()
	obs.name = "ObstacleTrainingCourse"
	obs.position = Vector3(184.0, GROUND_Y, -184.0)
	root.add_child(obs)
	# Sandy training pit (34m x 20m, top Y = 2.54m exact WITH collider so soldiers never sink 14cm into ground!)
	WorldBuilderUtils.add_box(obs, Vector3(0.0, 0.04, 4.5), Vector3(34.0, 0.08, 20.0), _m_sand, true, false)
	WorldBuilderUtils.add_box(obs, Vector3(0.0, 0.14, -5.5), Vector3(34.4, 0.20, 0.35), m_white, false, false)
	WorldBuilderUtils.add_box(obs, Vector3(0.0, 0.14, 14.5), Vector3(34.4, 0.20, 0.35), m_white, false, false)
	# 1. Climbing wooden assault wall (2.25m high)
	WorldBuilderUtils.add_box(obs, Vector3(-11.5, 1.15, 0.5), Vector3(0.28, 2.3, 6.2), m_wood, true, true)
	WorldBuilderUtils.add_box(obs, Vector3(-11.5, 1.15, -2.7), Vector3(0.32, 2.45, 0.32), m_steel, true, false)
	WorldBuilderUtils.add_box(obs, Vector3(-11.5, 1.15,  3.7), Vector3(0.32, 2.45, 0.32), m_steel, true, false)
	# 2. Balance beam catwalk (length 9.5m)
	WorldBuilderUtils.add_box(obs, Vector3(-4.0, 0.92, -1.5), Vector3(9.5, 0.22, 0.34), m_wood, true, true)
	for bx in [-8.2, -4.0, 0.2]:
		WorldBuilderUtils.add_box(obs, Vector3(bx, 0.45, -1.5), Vector3(0.32, 0.90, 0.46), m_conc, true, false)
	WorldBuilderUtils.add_ramp(obs, Vector3(-10.2, 0.05, -1.5), Vector3(-8.6, 0.92, -1.5), 0.55, m_wood, 0.18)
	# 3. Pull-up bars (4 posts [2.25, 2.45, 2.45, 2.25] at z_local=+5.5 -> world z=-178.5; 3 flush bars at 2.10m/2.30m/2.10m above sand Y=2.54!)
	var post_heights: Array[float] = [2.25, 2.45, 2.45, 2.25]
	var bar_local_ys: Array[float] = [2.18, 2.38, 2.18]
	for pi in range(4):
		var px := -7.0 + float(pi) * 2.2
		var bh: float = post_heights[pi]
		WorldBuilderUtils.add_cylinder(obs, Vector3(px, bh * 0.5, 5.5), 0.058, 0.068, bh, m_steel, true, false, 8)
		if pi < 3:
			var by: float = bar_local_ys[pi]
			var bar := WorldBuilderUtils.add_cylinder(obs, Vector3(px + 1.1, by, 5.5), 0.032, 0.032, 2.22, m_steel, false, false, 8)
			bar.rotation.z = PI * 0.5
	# 3b. Military Parallel Bars (Xà Kép) on NE sand pit at local (7.5, 0, -1.5) -> world (191.5, 2.54, -185.5), 2 bars along X, L=3.4m, gap=0.56m, H=1.38m above sand!
	var pbars := Node3D.new()
	pbars.name = "ParallelBars"
	pbars.position = Vector3(7.5, 0.0, -1.5)
	obs.add_child(pbars)
	for sx in [-1.35, 1.35]:
		WorldBuilderUtils.add_box(pbars, Vector3(sx, 0.11, 0.0), Vector3(0.10, 0.06, 0.68), m_steel, false, false)
		for sz in [-0.28, 0.28]:
			WorldBuilderUtils.add_cylinder(pbars, Vector3(sx, 0.73, sz), 0.042, 0.048, 1.46, m_steel, true, false, 8)
	for sz in [-0.28, 0.28]:
		var rail := WorldBuilderUtils.add_cylinder(pbars, Vector3(0.0, 1.46, sz), 0.030, 0.030, 3.40, m_steel, false, false, 8)
		rail.rotation.z = PI * 0.5
	# 4. Low-crawl wire frames
	for ci in range(4):
		var cz := 2.2 + float(ci) * 1.8
		WorldBuilderUtils.add_box(obs, Vector3(3.0, 0.48, cz), Vector3(0.10, 0.96, 0.10), m_steel, false, false)
		WorldBuilderUtils.add_box(obs, Vector3(6.6, 0.48, cz), Vector3(0.10, 0.96, 0.10), m_steel, false, false)
		WorldBuilderUtils.add_box(obs, Vector3(4.8, 0.92, cz), Vector3(3.7, 0.06, 0.06), m_steel, false, false)
	# 5. Tire-agility run lane (MultiMeshInstance3D!)
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.48
	tire_mesh.bottom_radius = 0.48
	tire_mesh.height = 0.24
	tire_mesh.radial_segments = 12
	tire_mesh.material = m_rubber
	var tire_xforms: Array[Transform3D] = []
	for ti in range(10):
		var tx := -12.0 + float(ti) * 1.35
		var tz := 9.8 + (0.65 if (ti % 2 == 0) else -0.65)
		tire_xforms.append(Transform3D(Basis.IDENTITY, Vector3(tx, 0.18, tz)))
	WorldBuilderUtils.create_multimesh(obs, "ObstacleCourseTires", tire_mesh, tire_xforms, false, 220.0)
	# 6. Dry-fire shooting target silhouettes & sandbag backstop berm (East side of course)
	WorldBuilderUtils.add_box(obs, Vector3(14.8, 1.45, 4.5), Vector3(2.2, 2.9, 15.5), m_dark, true, true)
	for si in range(5):
		var sz := -0.5 + float(si) * 2.5
		WorldBuilderUtils.add_box(obs, Vector3(13.2, 0.65, sz), Vector3(0.08, 1.3, 0.08), m_wood, false, false)
		# Torso combat silhouette + head + white chest bullseye
		WorldBuilderUtils.add_box(obs, Vector3(13.15, 1.25, sz), Vector3(0.08, 0.85, 0.64), _m_olive, false, false)
		WorldBuilderUtils.add_box(obs, Vector3(13.15, 1.82, sz), Vector3(0.08, 0.30, 0.26), _m_olive, false, false)
		WorldBuilderUtils.add_box(obs, Vector3(13.09, 1.30, sz), Vector3(0.03, 0.32, 0.32), m_white, false, false)
		WorldBuilderUtils.add_box(obs, Vector3(13.06, 1.30, sz), Vector3(0.03, 0.12, 0.12), m_red, false, false)

	# ---- A4. Armored Vehicle Garage at (226.0, 2.48, -186.0) ----
	var gar := Node3D.new()
	gar.name = "ArmoredVehicleGarage"
	gar.position = Vector3(226.0, PAD_Y, -186.0)
	root.add_child(gar)
	# Concrete bay floor slab (22m x 26m, open West face for armored vehicles)
	WorldBuilderUtils.add_box(gar, Vector3(0.0, 0.05, 0.0), Vector3(22.0, 0.10, 26.0), m_dark, true, false)
	# Back East wall, North wall, South wall
	WorldBuilderUtils.add_box(gar, Vector3(10.6, 3.6, 0.0), Vector3(0.8, 7.2, 26.0), m_cream, true, true)
	WorldBuilderUtils.add_box(gar, Vector3(0.0, 3.6, -12.6), Vector3(22.0, 7.2, 0.8), m_cream, true, true)
	WorldBuilderUtils.add_box(gar, Vector3(0.0, 3.6,  12.6), Vector3(22.0, 7.2, 0.8), m_cream, true, true)
	# Open West steel support columns (leaving wide 11m vehicle bays)
	for gz in [-12.4, 0.0, 12.4]:
		WorldBuilderUtils.add_box(gar, Vector3(-10.4, 3.6, gz), Vector3(0.7, 7.2, 0.7), m_steel, true, true)
	# Pitched corrugated industrial metal gable roof & safety red-yellow fascia
	WorldBuilderUtils.add_pitched_gable_roof(gar, Vector3(0.0, 7.2, 0.0), 22.0, 26.0, 2.45, m_metal, m_cream, 0.85, true, true)
	WorldBuilderUtils.add_box(gar, Vector3(-11.1, 6.75, 0.0), Vector3(0.24, 0.95, 26.4), m_red, false, false)
	for wz in [-6.5, 0.0, 6.5]:
		WorldBuilderUtils.add_recessed_window(gar, Vector3(11.0, 5.2, wz), PI * 0.5, 3.2, 1.25, false, false)
	# Maintenance workbenches & spare tool racks along back wall
	WorldBuilderUtils.add_box(gar, Vector3(8.8, 0.55, -7.5), Vector3(1.6, 1.1, 5.2), m_steel, true, false)
	WorldBuilderUtils.add_box(gar, Vector3(8.8, 0.55,  7.5), Vector3(1.6, 1.1, 5.2), m_steel, true, false)
	occluder_boxes.append(AABB(Vector3(215.5, PAD_Y, -198.5), Vector3(21.0, 7.4, 25.0)))

	# Bay 1 (North): PT-76 Amphibious Tank (PT76_Tank.glb) facing West (-X -> rot_y = +PI/2 since GLB forward is -Z)
	var pt76_anchor := Node3D.new()
	pt76_anchor.name = "PT76_AmphibiousTank"
	pt76_anchor.position = Vector3(-0.5, 0.10, -6.5)
	pt76_anchor.rotation.y = PI * 0.5
	gar.add_child(pt76_anchor)
	if not _try_instantiate_glb("res://assets/models/PT76_Tank.glb", pt76_anchor):
		_build_pt76_fallback(pt76_anchor)
	_add_invisible_collider(pt76_anchor, Vector3(0.0, 1.25, 0.0), Vector3(3.3, 2.5, 7.4))

	# Bay 2 (South): BTR-60PB Amphibious APC (uses BTR60PB.glb if available, else procedural olive 8x8 fallback)
	var btr_anchor := Node3D.new()
	btr_anchor.name = "BTR60PB_GarageAPC"
	btr_anchor.position = Vector3(-0.5, 0.10, 6.5)
	btr_anchor.rotation.y = PI * 0.5
	gar.add_child(btr_anchor)
	if not _try_instantiate_parked_vehicle_glb("res://assets/models/BTR60PB.glb", btr_anchor, 225.0):
		_build_btr60_fallback(btr_anchor)
	_add_invisible_collider(btr_anchor, Vector3(0.0, 1.25, 0.0), Vector3(3.0, 2.5, 7.6))

	# Lightweight maintenance welding sparks (GPUParticles3D, 0 OmniLight!) beside PT-76 hull
	_setup_welding_sparks(gar, Vector3(-2.4, 1.35, -4.4))

	# ---- A5. 4 Corner Military Watchtowers (8.5m tall, >= 5.39m clear of BTR60PBPatrol!) ----
	_build_brigade_watchtowers(root)

	# ---- A6. NW Brigade 147 Command & Traditions Building (2-story, facing East +X) ----
	_build_brigade_command_traditions_building(root, st_brigade_signs)

	# ---- A7. NE Logistics Hall (Armory/Mess) & Covered Motor Pool Shelter (Kamaz6x6 + UAZ469) ----
	_build_brigade_logistics_and_motor_pool(root, st_brigade_signs)

	# ---- A8. Central Ceremonial Flagpole (16.5m) & Review Dais + Parade Ground Grid ----
	_build_brigade_flagpole_and_parade_ground(root, st_brigade_signs)

	# ---- A9. QĐNDVN Slogan Boards, Emulation Board, South Strip Bunkers, Lamps & Landscaping ----
	_build_brigade_slogans_and_south_strip(root, st_brigade_signs)

	# Commit all 7 Brigade 147 procedural Vietnamese signboards & Emulation Board as 1 single Draw Call!
	var b_sign_mesh: ArrayMesh = st_brigade_signs.commit()
	if b_sign_mesh.get_surface_count() > 0:
		b_sign_mesh.surface_set_material(0, _m_brigade_atlas_mat)
		var b_sign_mi := MeshInstance3D.new()
		b_sign_mi.name = "Brigade147SignboardsAll"
		b_sign_mi.mesh = b_sign_mesh
		b_sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b_sign_mi.visibility_range_end = 220.0
		b_sign_mi.visibility_range_end_margin = 24.0
		b_sign_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		b_sign_mi.set_meta("no_batch", true)
		root.add_child(b_sign_mi)


func _brigade_atlas_uv(slot_idx: int) -> Rect2:
	# 1024x1024 atlas with 2px bleed margin on every slot -> crisp anisotropic mipmaps, 0 border bleed!
	const INV_S := 1.0 / 1024.0
	match slot_idx:
		0: return Rect2(2.0 * INV_S,   2.0 * INV_S, 1020.0 * INV_S, 112.0 * INV_S) # Command & Traditions nameplate
		1: return Rect2(2.0 * INV_S, 118.0 * INV_S, 1020.0 * INV_S, 112.0 * INV_S) # Slogan 1 (Barracks South)
		2: return Rect2(2.0 * INV_S, 234.0 * INV_S, 1020.0 * INV_S, 112.0 * INV_S) # Slogan 2 (Garage West)
		3: return Rect2(2.0 * INV_S, 350.0 * INV_S, 1020.0 * INV_S, 112.0 * INV_S) # Slogan 3 (Obstacle Berm)
		4: return Rect2(2.0 * INV_S, 466.0 * INV_S, 1020.0 * INV_S, 112.0 * INV_S) # Slogan 4 (NE Logistics West)
		5: return Rect2(2.0 * INV_S, 582.0 * INV_S, 1020.0 * INV_S, 156.0 * INV_S) # Review Dais backdrop
		_: return Rect2(2.0 * INV_S, 742.0 * INV_S, 1020.0 * INV_S, 280.0 * INV_S) # Emulation Bulletin Board


func _append_brigade_atlas_panel(
	st: SurfaceTool,
	world_pos: Vector3,
	yaw_rad: float,
	panel_size: Vector2,
	uv_rect: Rect2
) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw_rad), world_pos)
	_st_uv_quad_xf(st, xf, panel_size.x, panel_size.y, uv_rect)


func _add_brigade_flowerbed(
	parent: Node3D,
	local_pos: Vector3,
	length_x: float,
	width_z: float,
	rot_y: float,
	m_granite: Material,
	m_white: Material,
	m_red: Material,
	m_gold: Material,
	m_soil: Material,
	m_bush: Material,
	with_collider: bool = true
) -> Node3D:
	var fb := Node3D.new()
	fb.position = local_pos
	fb.rotation.y = rot_y
	parent.add_child(fb)

	WorldBuilderUtils.add_box(fb, Vector3(0.0, 0.20, 0.0), Vector3(length_x, 0.40, width_z), m_granite, with_collider, false)
	WorldBuilderUtils.add_box(fb, Vector3(0.0, 0.42, 0.0), Vector3(length_x + 0.12, 0.06, width_z + 0.12), m_white, false, false)
	WorldBuilderUtils.add_box(fb, Vector3(0.0, 0.20, 0.0), Vector3(length_x + 0.04, 0.08, width_z + 0.04), m_red, false, false)
	WorldBuilderUtils.add_box(fb, Vector3(0.0, 0.41, 0.0), Vector3(maxf(length_x - 0.28, 0.4), 0.05, maxf(width_z - 0.28, 0.4)), m_soil, false, false)

	# Trimmed green ornamental shrubs & red-gold coastal flowers (cast_shadow = OFF!)
	var shrub_n := clampi(int(round(length_x / 1.15)), 2, 6)
	var shrub_r := clampf(minf(width_z * 0.34, 0.42), 0.24, 0.42)
	for si: int in range(shrub_n):
		var u: float = 0.5 if shrub_n == 1 else float(si) / float(shrub_n - 1)
		var sx: float = lerpf(-length_x * 0.36, length_x * 0.36, u)
		var bush_mi := MeshInstance3D.new()
		var bsm := SphereMesh.new()
		bsm.radius = shrub_r
		bsm.height = shrub_r * 1.35
		bsm.radial_segments = 8
		bsm.rings = 5
		bsm.material = m_bush
		bush_mi.mesh = bsm
		bush_mi.position = Vector3(sx, 0.42 + shrub_r * 0.55, 0.0)
		bush_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fb.add_child(bush_mi)
		for fi: int in range(3):
			var ang: float = float(fi) * (TAU / 3.0) + float(si) * 0.65
			WorldBuilderUtils.add_box(
				fb,
				Vector3(sx + cos(ang) * shrub_r * 0.58, 0.42 + shrub_r * 1.05, sin(ang) * shrub_r * 0.52),
				Vector3(0.10, 0.08, 0.10),
				m_red if ((fi + si) % 2 == 0) else m_gold,
				false,
				false
			)
	return fb


func _build_brigade_watchtowers(root: Node3D) -> void:
	# 4 Corner Military Watchtowers (8.5m total height, 3.0m x 3.0m footprint, >= 5.39m clear of BTR60PBPatrol!)
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	# Each entry: [name, world_pos, inward_yaw_rad]
	var specs: Array[Array] = [
		["Watchtower_NW", Vector3(150.5, PAD_Y, -243.5),  PI * 0.25],
		["Watchtower_NE", Vector3(244.0, PAD_Y, -243.5), -PI * 0.25],
		["Watchtower_SE", Vector3(244.0, PAD_Y, -152.5), -PI * 0.75],
		["Watchtower_SW", Vector3(150.5, PAD_Y, -152.5),  PI * 0.75],
	]

	for sp: Array in specs:
		var wt := Node3D.new()
		wt.name = sp[0] as String
		wt.position = sp[1] as Vector3
		root.add_child(wt)

		var in_yaw: float = float(sp[2])
		# Grounded 3.0m x 3.0m concrete base plinth + solid bounding collider (2.90m x 5.80m x 2.90m)
		WorldBuilderUtils.add_box(wt, Vector3(0.0, 0.12, 0.0), Vector3(3.0, 0.24, 3.0), m_dark, false, false)
		_add_invisible_collider(wt, Vector3(0.0, 2.95, 0.0), Vector3(2.90, 5.90, 2.90))

		# 4 reinforced concrete footings + steel corner legs rising to platform Y = 5.80m
		var leg_off := 1.24
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var lx: float = sx * leg_off
				var lz: float = sz * leg_off
				WorldBuilderUtils.add_box(wt, Vector3(lx, 0.56, lz), Vector3(0.42, 0.88, 0.42), m_conc, false, false)
				WorldBuilderUtils.add_box(wt, Vector3(lx, 3.02, lz), Vector3(0.24, 5.56, 0.24), m_steel, false, false)

		# Horizontal tie beams at mid-height (Y = 3.00m) & under platform (Y = 5.66m) + 2-tier X-bracing on all 4 faces
		for y_beam: float in [3.00, 5.66]:
			for sz: float in [-leg_off, leg_off]:
				WorldBuilderUtils.add_box(wt, Vector3(0.0, y_beam, sz), Vector3(leg_off * 2.0, 0.14, 0.14), m_steel, false, false)
			for sx: float in [-leg_off, leg_off]:
				WorldBuilderUtils.add_box(wt, Vector3(sx, y_beam, 0.0), Vector3(0.14, 0.14, leg_off * 2.0), m_steel, false, false)

		var tiers: Array[Vector2] = [Vector2(0.40, 2.96), Vector2(3.04, 5.64)]
		for tr: Vector2 in tiers:
			var y0: float = tr.x
			var y1: float = tr.y
			for sz: float in [-leg_off, leg_off]:
				WorldBuilderUtils._add_beam_between(wt, Vector3(-leg_off, y0, sz), Vector3( leg_off, y1, sz), 0.07, 0.07, m_steel, false)
				WorldBuilderUtils._add_beam_between(wt, Vector3( leg_off, y0, sz), Vector3(-leg_off, y1, sz), 0.07, 0.07, m_steel, false)
			for sx: float in [-leg_off, leg_off]:
				WorldBuilderUtils._add_beam_between(wt, Vector3(sx, y0, -leg_off), Vector3(sx, y1,  leg_off), 0.07, 0.07, m_steel, false)
				WorldBuilderUtils._add_beam_between(wt, Vector3(sx, y0,  leg_off), Vector3(sx, y1, -leg_off), 0.07, 0.07, m_steel, false)

		# Steel vertical access ladder inside tower frame (cast_shadow = OFF!)
		for r_x: float in [-0.24, 0.24]:
			WorldBuilderUtils.add_box(wt, Vector3(r_x, 3.00, 0.72), Vector3(0.05, 5.65, 0.05), m_steel, false, false)
		for ri: int in range(13):
			WorldBuilderUtils.add_box(wt, Vector3(0.0, 0.55 + float(ri) * 0.42, 0.72), Vector3(0.52, 0.035, 0.035), m_steel, false, false)

		# Guard Platform Deck at Y = 5.80m (3.30m x 3.30m cantilevered walkway deck)
		WorldBuilderUtils.add_box(wt, Vector3(0.0, 5.80, 0.0), Vector3(3.30, 0.22, 3.30), m_conc, false, true)
		WorldBuilderUtils.add_box(wt, Vector3(0.0, 5.93, 0.0), Vector3(3.36, 0.06, 3.36), m_white, false, false)

		# Waist-high military armored parapet (Y = 5.90..6.86m) + safety handrail (Y = 6.96m)
		var pw := 3.16
		var po := 1.50
		for sz: float in [-po, po]:
			WorldBuilderUtils.add_box(wt, Vector3(0.0, 6.38, sz), Vector3(pw, 0.92, 0.14), _m_olive_dark, false, false)
			WorldBuilderUtils.add_box(wt, Vector3(0.0, 6.88, sz), Vector3(pw + 0.08, 0.08, 0.18), m_white, false, false)
		for sx: float in [-po, po]:
			WorldBuilderUtils.add_box(wt, Vector3(sx, 6.38, 0.0), Vector3(0.14, 0.92, pw), _m_olive_dark, false, false)
			WorldBuilderUtils.add_box(wt, Vector3(sx, 6.88, 0.0), Vector3(0.18, 0.08, pw + 0.08), m_white, false, false)

		# 4 upper cabin shelter corner posts (Y = 5.90..7.72m -> 360-deg observation slits!) + crimson frieze
		for sx: float in [-1.42, 1.42]:
			for sz: float in [-1.42, 1.42]:
				WorldBuilderUtils.add_box(wt, Vector3(sx, 6.82, sz), Vector3(0.16, 1.84, 0.16), m_white, false, false)
		WorldBuilderUtils.add_box(wt, Vector3(0.0, 7.66, 0.0), Vector3(3.12, 0.18, 3.12), m_red, false, false)

		# 4-slope Red-Tile Hipped Roof (base Y = 7.75m, ridge +0.75m -> exact 8.50m total height!)
		WorldBuilderUtils.add_hip_roof(wt, Vector3(0.0, 7.75, 0.0), 3.16, 3.16, 0.75, m_roof, 0.36, true)
		WorldBuilderUtils.add_cylinder(wt, Vector3(0.0, 8.78, 0.0), 0.02, 0.04, 0.56, m_gold, false, false, 6)

		# Roof-mounted Military Searchlight facing inward over base (emissive unshaded lens, 0 dynamic lights!)
		var sl := Node3D.new()
		sl.position = Vector3(sin(in_yaw) * 1.48, 7.22, cos(in_yaw) * 1.48)
		sl.rotation.y = in_yaw
		wt.add_child(sl)
		WorldBuilderUtils.add_box(sl, Vector3(0.0, -0.14, 0.0), Vector3(0.10, 0.30, 0.10), m_steel, false, false)
		var sl_body := WorldBuilderUtils.add_cylinder(sl, Vector3(0.0, 0.08, 0.14), 0.20, 0.15, 0.38, m_steel, false, false, 10)
		sl_body.rotation.x = PI * 0.5 + 0.24
		var sl_lens := WorldBuilderUtils.add_cylinder(sl, Vector3(0.0, 0.03, 0.33), 0.18, 0.18, 0.04, _base_lamp_mat, false, false, 10)
		sl_lens.rotation.x = PI * 0.5 + 0.24


func _build_brigade_command_traditions_building(root: Node3D, st_signs: SurfaceTool) -> void:
	# NW Zone x[160.5..175.0], z[-235.5..-211.0]: 2-Story Brigade 147 Command & Traditions Building
	# Core: 11.4m(X) x 22.0m(Z) x 9.0m(H) + 2.2m East veranda = 13.6m x 22.0m, facing East (+X)!
	# World extents: x[160.5..174.1] (steps to 174.9), z[-234.2..-212.2] -> >= 4.03m clear of BTR, >= 3.1m West of Barracks!
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	var cmd := Node3D.new()
	cmd.name = "Brigade147CommandBuilding"
	cmd.position = Vector3(166.2, PAD_Y, -223.2)
	root.add_child(cmd)

	# Main 2-story solid concrete core: x_local in [-5.7..+5.7] (world 160.5..171.9), z in [-11.0..+11.0] (world -234.2..-212.2)
	WorldBuilderUtils.add_box(cmd, Vector3(0.0, 4.50, 0.0), Vector3(11.4, 9.0, 22.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(cmd, 11.4, 9.0, 22.0, m_white, 0.54, 4.55)
	WorldBuilderUtils.add_box(cmd, Vector3(0.0, 8.94, 0.0), Vector3(11.68, 0.14, 22.28), m_red, false, false)

	# Full-length East (+X) 1st & 2nd floor colonnaded corridors: x_local in [+5.7..+7.9] (world 171.9..174.1)
	WorldBuilderUtils.add_box(cmd, Vector3(6.80, 0.18, 0.0), Vector3(2.20, 0.36, 22.0), m_granite, true, false)
	WorldBuilderUtils.add_balcony(cmd, Vector3(5.70, 4.50, 0.0), PI * 0.5, 22.0, 2.20, false)
	# 1st-floor corridor white balustrade wings (leaving central z in [-2.8..+2.8] open for entrance steps!)
	for sz_wing: float in [-6.85, 6.85]:
		var wing_len := 8.10
		WorldBuilderUtils.add_box(cmd, Vector3(7.80, 1.18, sz_wing), Vector3(0.11, 0.09, wing_len), m_white, false, false)
		WorldBuilderUtils.add_box(cmd, Vector3(7.80, 0.74, sz_wing), Vector3(0.07, 0.06, wing_len), m_white, false, false)
		for pi: int in range(7):
			var pz: float = lerpf(sz_wing - wing_len * 0.46, sz_wing + wing_len * 0.46, float(pi) / 6.0)
			WorldBuilderUtils.add_box(cmd, Vector3(7.80, 0.77, pz), Vector3(0.08, 0.82, 0.08), m_white, false, false)
	# 6 crisp 2-story white corridor columns along East veranda front (x_local = +7.72)
	for cz: float in [-10.5, -6.4, -2.7, 2.7, 6.4, 10.5]:
		WorldBuilderUtils.add_box(cmd, Vector3(7.72, 0.46, cz), Vector3(0.52, 0.24, 0.52), m_granite, false, false)
		WorldBuilderUtils.add_box(cmd, Vector3(7.72, 4.64, cz), Vector3(0.40, 8.68, 0.40), m_white, true, false)
		WorldBuilderUtils.add_box(cmd, Vector3(7.72, 8.86, cz), Vector3(0.48, 0.14, 0.48), m_gold, false, false)
	# Upper veranda fascia entablature beam tying columns under roof eaves
	WorldBuilderUtils.add_box(cmd, Vector3(6.80, 8.80, 0.0), Vector3(2.24, 0.42, 22.0), m_white, false, true)
	WorldBuilderUtils.add_box(cmd, Vector3(7.92, 8.64, 0.0), Vector3(0.06, 0.12, 22.0), m_red, false, false)

	# Grand 4-slope Vietnamese Hipped Red-Tile Roof covering BOTH core & East corridor seamlessly!
	WorldBuilderUtils.add_hip_roof(cmd, Vector3(1.10, 9.00, 0.0), 13.6, 22.0, 2.85, m_roof, 0.72, true)
	# Central East Entrance Pediment Gable + National Emblem Medallion overlooking the Parade Ground
	WorldBuilderUtils.add_pitched_gable_roof(cmd, Vector3(6.75, 9.02, 0.0), 2.8, 7.6, 1.48, m_roof, m_white, 0.30, true, false)
	var cmd_med_g := WorldBuilderUtils.add_cylinder(cmd, Vector3(8.18, 9.65, 0.0), 0.56, 0.58, 0.08, m_gold, false, false, 14)
	cmd_med_g.rotation.z = PI * 0.5
	var cmd_med_r := WorldBuilderUtils.add_cylinder(cmd, Vector3(8.22, 9.65, 0.0), 0.47, 0.47, 0.04, m_red, false, false, 14)
	cmd_med_r.rotation.z = PI * 0.5
	WorldBuilderUtils.add_sign_panel(cmd, Vector3(8.26, 9.65, 0.0), Vector2(0.86, 0.86), "national_emblem.png", PI * 0.5, true)

	# Red-Yellow Formal Nameplate: "NHA CHI HUY . PHONG TRUYEN THONG LU DOAN 147" (1-DC shared atlas!)
	WorldBuilderUtils.add_box(cmd, Vector3(7.96, 8.05, 0.0), Vector3(0.14, 1.12, 7.80), m_gold, false, false)
	_append_brigade_atlas_panel(
		st_signs,
		Vector3(166.2 + 8.05, PAD_Y + 8.05, -223.2),
		PI * 0.5,
		Vector2(7.60, 0.98),
		_brigade_atlas_uv(0)
	)

	# Front East Ceremonial Granite Steps + Red Carpet Runner + Smooth Walkable Collider Ramp (x_local +7.9..+8.7)
	WorldBuilderUtils.add_box(cmd, Vector3(8.12, 0.12, 0.0), Vector3(0.46, 0.24, 5.6), m_granite, true, false)
	WorldBuilderUtils.add_box(cmd, Vector3(8.52, 0.06, 0.0), Vector3(0.42, 0.12, 6.0), m_granite, true, false)
	WorldBuilderUtils.add_collider_ramp(cmd, Vector3(8.78, 0.0, 0.0), Vector3(7.88, 0.36, 0.0), 5.4, 0.08)
	# Ceremonial red carpet runner with gold edges on steps & landing
	WorldBuilderUtils.add_box(cmd, Vector3(6.80, 0.372, 0.0), Vector3(2.18, 0.02, 2.40), m_red, false, false)
	WorldBuilderUtils.add_box(cmd, Vector3(8.12, 0.252, 0.0), Vector3(0.48, 0.02, 2.40), m_red, false, false)
	WorldBuilderUtils.add_box(cmd, Vector3(8.52, 0.132, 0.0), Vector3(0.44, 0.02, 2.40), m_red, false, false)
	for cz_e: float in [-1.14, 1.14]:
		WorldBuilderUtils.add_box(cmd, Vector3(6.80, 0.378, cz_e), Vector3(2.16, 0.018, 0.07), m_gold, false, false)
	for cz_chk: float in [-3.02, 3.02]:
		WorldBuilderUtils.add_box(cmd, Vector3(8.30, 0.28, cz_chk), Vector3(0.86, 0.56, 0.26), m_granite, true, false)
		WorldBuilderUtils.add_box(cmd, Vector3(8.30, 0.58, cz_chk), Vector3(0.92, 0.06, 0.32), m_gold, false, false)

	# Formal Framed Entrance Doors (1F wood double door, 2F glass double door facing East +X)
	WorldBuilderUtils.add_framed_doorway(cmd, Vector3(5.70, 0.36, 0.0), PI * 0.5, 2.85, 2.95, true, "wood", false, false)
	WorldBuilderUtils.add_framed_doorway(cmd, Vector3(5.70, 4.62, 0.0), PI * 0.5, 2.20, 2.38, true, "glass", false, false)

	# 4-Sided Recessed Shuttered Windows on 1st & 2nd Floors (cast_shadow = OFF!)
	for wz: float in [-8.4, -4.4, 4.4, 8.4]:
		WorldBuilderUtils.add_recessed_window(cmd, Vector3( 5.70, 2.40, wz),  PI * 0.5, 1.80, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(cmd, Vector3( 5.70, 6.70, wz),  PI * 0.5, 1.80, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(cmd, Vector3(-5.70, 2.40, wz), -PI * 0.5, 1.80, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(cmd, Vector3(-5.70, 6.70, wz), -PI * 0.5, 1.80, 1.50, true, false, "shutter_green")
	for wx: float in [-2.6, 2.6]:
		WorldBuilderUtils.add_recessed_window(cmd, Vector3(wx, 2.40, -11.0), PI,  1.75, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(cmd, Vector3(wx, 6.70, -11.0), PI,  1.75, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(cmd, Vector3(wx, 2.40,  11.0), 0.0, 1.75, 1.50, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(cmd, Vector3(wx, 6.70,  11.0), 0.0, 1.75, 1.50, true, false, "shutter_green")

	# Rooftop stainless water tanks + West/North wall split AC units
	WorldBuilderUtils.add_box(cmd, Vector3(-3.2, 9.75, -6.5), Vector3(3.6, 1.6, 4.2), m_white, false, false)
	WorldBuilderUtils.add_rooftop_water_tank(cmd, Vector3(-3.2, 10.55, -7.4), 0.0, 0.88)
	WorldBuilderUtils.add_rooftop_water_tank(cmd, Vector3(-3.2, 10.55, -5.6), 0.0, 0.88)
	WorldBuilderUtils.add_ac_unit(cmd, Vector3(-5.70, 4.20, 0.0), -PI * 0.5)
	WorldBuilderUtils.add_ac_unit(cmd, Vector3( 0.0, 4.20, -11.0), PI)

	# Hardware Occluder AABB strictly inside opaque core walls (x[160.8..171.6], z[-233.9..-212.5])
	occluder_boxes.append(AABB(Vector3(160.8, PAD_Y, -233.9), Vector3(10.8, 8.8, 21.4)))


func _build_brigade_logistics_and_motor_pool(root: Node3D, st_signs: SurfaceTool) -> void:
	# NE Zone x[217.5..236.0], z[-235.5..-204.0]:
	#   1. Armory / Equipment Warehouse & Soldiers' Mess Hall: x[219.0..235.0], z[-235.0..-221.0] (>= 4.86m clear of BTR!)
	#   2. Covered Military Motor Pool Shelter: x[218.5..235.0], z[-218.0..-205.0] (>= 6.25m clear of BTR!)
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_metal := WorldBuilderUtils.get_mat("roof_metal")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")
	var m_wood := WorldBuilderUtils.get_mat("wood_brown")

	# ---- 1. Armory / Equipment Warehouse & Soldiers' Mess Hall at (227.0, PAD_Y, -228.0) ----
	var log_hall := Node3D.new()
	log_hall.name = "Brigade147LogisticsHall"
	log_hall.position = Vector3(227.0, PAD_Y, -228.0)
	root.add_child(log_hall)

	WorldBuilderUtils.add_box(log_hall, Vector3(0.0, 0.04, 0.0), Vector3(16.8, 0.08, 14.8), m_dark, false, false)
	WorldBuilderUtils.add_box(log_hall, Vector3(0.0, 2.75, 0.0), Vector3(16.0, 5.5, 14.0), m_cream, true, true)
	WorldBuilderUtils.add_building_trim(log_hall, 16.0, 5.5, 14.0, m_white, 0.50, -1.0)
	WorldBuilderUtils.add_box(log_hall, Vector3(0.0, 5.42, 0.0), Vector3(16.24, 0.14, 14.24), m_red, false, false)
	WorldBuilderUtils.add_pitched_gable_roof(log_hall, Vector3(0.0, 5.50, 0.0), 16.0, 14.0, 2.25, m_roof, m_cream, 0.72, false, true)

	# West-facing (-X) Heavy Military Steel Armory Cargo Doors (North bay) + Soldiers' Mess Hall Double Doors (South bay)
	WorldBuilderUtils.add_framed_doorway(log_hall, Vector3(-8.0, 0.0, -3.4), -PI * 0.5, 2.90, 3.05, true, "steel", true, true, 0.45)
	WorldBuilderUtils.add_framed_doorway(log_hall, Vector3(-8.0, 0.0,  3.5), -PI * 0.5, 2.30, 2.60, true, "wood", true, true, 0.45)

	# High-level shuttered military security windows on all 4 facades
	for wz: float in [-4.0, 0.0, 4.0]:
		WorldBuilderUtils.add_recessed_window(log_hall, Vector3( 8.0, 3.45, wz),  PI * 0.5, 1.75, 1.20, true, false, "shutter_green")
	WorldBuilderUtils.add_recessed_window(log_hall, Vector3(-8.0, 3.20, 0.2), -PI * 0.5, 1.50, 1.15, true, false, "shutter_green")
	for wx: float in [-4.5, 0.0, 4.5]:
		WorldBuilderUtils.add_recessed_window(log_hall, Vector3(wx, 3.45, -7.0), PI,  1.80, 1.20, true, false, "shutter_green")
		WorldBuilderUtils.add_recessed_window(log_hall, Vector3(wx, 3.45,  7.0), 0.0, 1.80, 1.20, true, false, "shutter_green")

	# Mechanical kitchen exhaust chimney + rooftop water tank + wall AC condensers
	WorldBuilderUtils.add_cylinder(log_hall, Vector3(5.6, 6.85, 4.2), 0.24, 0.28, 2.6, m_steel, false, false, 10)
	WorldBuilderUtils.add_cylinder(log_hall, Vector3(5.6, 8.20, 4.2), 0.42, 0.36, 0.22, m_steel, false, false, 10)
	WorldBuilderUtils.add_ac_unit(log_hall, Vector3(8.0, 2.2, -1.8), PI * 0.5)
	WorldBuilderUtils.add_ac_unit(log_hall, Vector3(8.0, 2.2,  1.8), PI * 0.5)

	# Slogan 4 ("VUNG TAY SUNG BAO VE BIEN DAO TO QUOC") mounted prominently on West upper facade facing Parade Ground!
	WorldBuilderUtils.add_box(log_hall, Vector3(-8.08, 4.48, 0.0), Vector3(0.12, 1.16, 9.60), m_gold, false, false)
	_append_brigade_atlas_panel(
		st_signs,
		Vector3(227.0 - 8.16, PAD_Y + 4.48, -228.0),
		-PI * 0.5,
		Vector2(9.40, 1.04),
		_brigade_atlas_uv(4)
	)
	# Hardware Occluder AABB inside Armory/Mess Hall core
	occluder_boxes.append(AABB(Vector3(219.4, PAD_Y, -234.6), Vector3(15.2, 5.3, 13.2)))

	# ---- 2. Covered Military Motor Pool Shelter at (226.75, PAD_Y, -211.5) ----
	# Footprint: x[218.5..235.0] (16.5m), z[-218.0..-205.0] (13.0m) -> open West drive-in facing Parade Square!
	var mp := Node3D.new()
	mp.name = "Brigade147MotorPool"
	mp.position = Vector3(226.75, PAD_Y, -211.5)
	root.add_child(mp)

	# Concrete parking apron slab (top local Y = 0.10m -> world Y = 2.58m) + crisp yellow bay markings
	WorldBuilderUtils.add_box(mp, Vector3(0.0, 0.05, 0.0), Vector3(16.5, 0.10, 13.0), m_dark, true, false)
	for bz: float in [-5.4, 0.0, 5.4]:
		WorldBuilderUtils.add_box(mp, Vector3(-1.4, 0.108, bz), Vector3(12.2, 0.015, 0.14), m_yellow, false, false)

	# 8 perimeter steel support columns along North (z=-6.0) & South (z=+6.0) -> West bays 100% open & drive-through!
	for sx: float in [-7.8, -2.6, 2.6, 7.8]:
		for sz: float in [-6.0, 6.0]:
			WorldBuilderUtils.add_box(mp, Vector3(sx, 0.25, sz), Vector3(0.54, 0.30, 0.54), m_white, false, false)
			WorldBuilderUtils.add_box(mp, Vector3(sx, 2.65, sz), Vector3(0.32, 5.10, 0.32), m_steel, true, false)
	# Rear East masonry windbreak wall (height 2.8m) + upper steel bracing posts to roof eaves
	WorldBuilderUtils.add_box(mp, Vector3(7.95, 1.45, 0.0), Vector3(0.45, 2.70, 12.2), m_cream, true, true)
	WorldBuilderUtils.add_box(mp, Vector3(7.95, 2.84, 0.0), Vector3(0.52, 0.10, 12.3), m_white, false, false)
	for ez: float in [-2.4, 2.4]:
		WorldBuilderUtils.add_box(mp, Vector3(7.95, 4.00, ez), Vector3(0.24, 2.40, 0.24), m_steel, false, false)

	# Overhead steel perimeter beams & diagonal knee braces (cast_shadow = OFF!)
	for sz: float in [-6.0, 6.0]:
		WorldBuilderUtils.add_box(mp, Vector3(0.0, 5.12, sz), Vector3(16.2, 0.26, 0.26), m_steel, false, false)
	for sx: float in [-7.8, -2.6, 2.6, 7.8]:
		WorldBuilderUtils.add_box(mp, Vector3(sx, 5.12, 0.0), Vector3(0.22, 0.24, 12.2), m_steel, false, false)
		WorldBuilderUtils._add_beam_between(mp, Vector3(sx, 4.10, -6.0), Vector3(sx, 5.10, -4.9), 0.08, 0.08, m_steel, false)
		WorldBuilderUtils._add_beam_between(mp, Vector3(sx, 4.10,  6.0), Vector3(sx, 5.10,  4.9), 0.08, 0.08, m_steel, false)

	# Pitched military corrugated steel canopy roof + crimson-gold West entrance safety fascia
	WorldBuilderUtils.add_pitched_gable_roof(mp, Vector3(0.0, 5.24, 0.0), 16.5, 13.0, 1.45, m_metal, m_steel, 0.50, true, true)
	WorldBuilderUtils.add_box(mp, Vector3(-8.28, 4.92, 0.0), Vector3(0.18, 0.62, 13.2), m_red, false, false)
	WorldBuilderUtils.add_box(mp, Vector3(-8.36, 4.92, 0.0), Vector3(0.05, 0.10, 12.8), m_gold, false, false)

	# Bay 1 (North) at world (225.65, 2.58, -214.20) is cleared for the live drivable KamAZ65224 6x6 truck!
	# (Static MotorPool_Kamaz6x6 removed -> reclaims ~31 DC and keeps Bay 1 collider-free.)

	# Bay 2 (South): Parked UAZ-469 Military Command Jeep facing West (-X -> rot_y = +PI/2)
	var uaz_anchor := Node3D.new()
	uaz_anchor.name = "MotorPool_UAZ469"
	uaz_anchor.position = Vector3(-1.60, 0.10, 2.70)
	uaz_anchor.rotation.y = PI * 0.5
	uaz_anchor.set_meta("no_batch", true)
	mp.add_child(uaz_anchor)
	if not _try_instantiate_parked_vehicle_glb("res://assets/models/UAZ469_Jeep.glb", uaz_anchor, 260.0):
		_build_uaz469_fallback(uaz_anchor)
	_add_invisible_collider(uaz_anchor, Vector3(0.0, 1.00, 0.0), Vector3(1.90, 2.00, 4.10))

	# Fuel Drum & Spare Supply Rack neatly tucked along East back wall (x_local in [+5.6..+7.4])
	# 1. 2-Tier Heavy Steel Supply Rack (North-East rear corner)
	WorldBuilderUtils.add_box(mp, Vector3(6.65, 0.95, -3.4), Vector3(1.30, 0.08, 4.40), m_steel, false, false)
	WorldBuilderUtils.add_box(mp, Vector3(6.65, 1.85, -3.4), Vector3(1.30, 0.08, 4.40), m_steel, false, false)
	for rx: float in [6.05, 7.25]:
		for rz: float in [-5.5, -3.4, -1.3]:
			WorldBuilderUtils.add_box(mp, Vector3(rx, 1.15, rz), Vector3(0.08, 2.10, 0.08), m_steel, false, false)
	_add_invisible_collider(mp, Vector3(6.65, 1.05, -3.4), Vector3(1.35, 2.10, 4.50))
	# Military ammo boxes & wooden spare-parts crates on rack shelves
	for cz: float in [-4.8, -3.4, -2.0]:
		WorldBuilderUtils.add_box(mp, Vector3(6.65, 0.44, cz), Vector3(0.95, 0.68, 1.05), m_wood, false, false)
		WorldBuilderUtils.add_box(mp, Vector3(6.65, 1.30, cz), Vector3(0.88, 0.60, 0.95), _m_olive, false, false)
		WorldBuilderUtils.add_box(mp, Vector3(6.65, 2.16, cz), Vector3(0.82, 0.52, 0.88), _m_olive_dark, false, false)
	# 2. Military Fuel Drum Depot + Fire Safety Post (South-East rear corner)
	WorldBuilderUtils.add_box(mp, Vector3(6.55, 0.16, 3.0), Vector3(1.80, 0.12, 4.40), m_white, true, false)
	for di: int in range(6):
		var col_i: int = di % 2
		var row_i: int = di / 2
		var dx: float = 6.10 + float(col_i) * 0.82
		var dz: float = 1.65 + float(row_i) * 1.15
		var d_mat: Material = m_red if (di % 3 == 0) else _m_olive_dark
		WorldBuilderUtils.add_cylinder(mp, Vector3(dx, 0.67, dz), 0.30, 0.30, 0.90, d_mat, false, false, 10)
		WorldBuilderUtils.add_cylinder(mp, Vector3(dx, 0.67, dz), 0.315, 0.315, 0.05, m_steel, false, false, 10)
	_add_invisible_collider(mp, Vector3(6.55, 0.68, 2.80), Vector3(1.75, 1.15, 3.30))
	# Red Fire-Safety Equipment Post ("Tieu Lenh PCCC")
	WorldBuilderUtils.add_box(mp, Vector3(7.45, 0.62, 5.20), Vector3(0.32, 1.05, 0.85), m_red, false, false)
	WorldBuilderUtils.add_cylinder(mp, Vector3(7.20, 0.44, 5.05), 0.09, 0.09, 0.58, m_red, false, false, 8)
	WorldBuilderUtils.add_cylinder(mp, Vector3(7.20, 0.44, 5.35), 0.09, 0.09, 0.58, m_red, false, false, 8)


func _build_brigade_flagpole_and_parade_ground(root: Node3D, st_signs: SurfaceTool) -> void:
	# Central Ceremonial Flagpole (16.5m) & Review Dais at (181.0, 2.48, -209.5) — 15m West of marine_barracks door!
	# Footprint: 7.5m (X) x 4.6m (Z) -> x[177.25..184.75], z[-211.8..-207.2] (1.2m clear North of asphalt road!)
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_inox := WorldBuilderUtils.get_mat("stainless")

	var dais := Node3D.new()
	dais.name = "Brigade147FlagpoleDais"
	dais.position = Vector3(181.0, PAD_Y, -209.5)
	root.add_child(dais)

	# 3-Step Grey-Red Ceremonial Stone Dais (7.50m x 4.60m -> 6.70m x 3.90m -> 5.90m x 3.20m, top Y = +0.62m)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.10, 0.0), Vector3(7.50, 0.20, 4.60), m_granite, true, false)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.21, 0.0), Vector3(7.56, 0.04, 4.66), m_red, false, false)

	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.30, 0.0), Vector3(6.70, 0.20, 3.90), m_granite, true, false)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.41, 0.0), Vector3(6.76, 0.04, 3.96), m_red, false, false)

	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.51, 0.0), Vector3(5.90, 0.22, 3.20), m_white, true, false)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.63, 0.0), Vector3(5.98, 0.04, 3.28), m_gold, false, false)

	# Smooth walkable South ceremonial stair entry + red carpet runner (width 2.40m, centered at x=0, 12mm proud of gold trim)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.662, 0.30), Vector3(2.40, 0.02, 2.60), m_red, false, false)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.442, 1.78), Vector3(2.40, 0.02, 0.40), m_red, false, false)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.242, 2.12), Vector3(2.40, 0.02, 0.40), m_red, false, false)
	WorldBuilderUtils.add_collider_ramp(dais, Vector3(0.0, 0.0, 2.38), Vector3(0.0, 0.62, 1.54), 2.36, 0.10)

	# White-Red Ceremonial Balustrade Railing wrapping West, East & South wings (leaving 2.4m stair opening!)
	var rail_y := 0.62
	var rail_h := 0.86
	# West & East return railings (x = +-2.86, z in [-1.48..+1.48])
	for sx: float in [-2.86, 2.86]:
		WorldBuilderUtils.add_box(dais, Vector3(sx, rail_y + rail_h, 0.0), Vector3(0.11, 0.09, 3.04), m_red, false, false)
		WorldBuilderUtils.add_box(dais, Vector3(sx, rail_y + rail_h * 0.50, 0.0), Vector3(0.07, 0.06, 3.00), m_white, false, false)
		for pi: int in range(5):
			var pz: float = lerpf(-1.46, 1.46, float(pi) / 4.0)
			var is_end := (pi == 0 or pi == 4)
			var ps := 0.15 if is_end else 0.075
			WorldBuilderUtils.add_box(dais, Vector3(sx, rail_y + rail_h * 0.5, pz), Vector3(ps, rail_h, ps), m_white, false, false)
			if is_end:
				WorldBuilderUtils.add_box(dais, Vector3(sx, rail_y + rail_h + 0.08, pz), Vector3(0.18, 0.08, 0.18), m_gold, false, false)
	# South flank railing wings (z = +1.48, x in [-2.86..-1.30] and [+1.30..+2.86])
	for side_x: float in [-1.0, 1.0]:
		var wx_c: float = side_x * 2.08
		WorldBuilderUtils.add_box(dais, Vector3(wx_c, rail_y + rail_h, 1.48), Vector3(1.56, 0.09, 0.11), m_red, false, false)
		WorldBuilderUtils.add_box(dais, Vector3(wx_c, rail_y + rail_h * 0.50, 1.48), Vector3(1.52, 0.06, 0.07), m_white, false, false)
		for px: float in [side_x * 1.32, side_x * 2.08]:
			var is_gate := absf(px) < 1.5
			var ps := 0.15 if is_gate else 0.075
			WorldBuilderUtils.add_box(dais, Vector3(px, rail_y + rail_h * 0.5, 1.48), Vector3(ps, rail_h, ps), m_white, false, false)
			if is_gate:
				WorldBuilderUtils.add_box(dais, Vector3(px, rail_y + rail_h + 0.08, 1.48), Vector3(0.18, 0.08, 0.18), m_gold, false, false)

	# Red Ceremonial Review Backdrop Wall at North side of Dais (z_local = -1.24, y = 0.62..3.06m)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 1.84, -1.24), Vector3(5.50, 2.44, 0.34), m_red, true, true)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 3.12, -1.24), Vector3(5.80, 0.14, 0.44), m_gold, false, false)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.70, -1.24), Vector3(5.68, 0.16, 0.42), m_white, false, false)
	for px: float in [-2.74, 2.74]:
		WorldBuilderUtils.add_box(dais, Vector3(px, 1.88, -1.24), Vector3(0.32, 2.52, 0.42), m_white, false, false)
		WorldBuilderUtils.add_box(dais, Vector3(px, 3.22, -1.24), Vector3(0.36, 0.10, 0.46), m_gold, false, false)
	# Backdrop Signboard: "QUYET CHIEN . QUYET THANG" (1-DC shared atlas!)
	_append_brigade_atlas_panel(
		st_signs,
		Vector3(181.0, PAD_Y + 2.04, -209.5 - 1.055),
		0.0,
		Vector2(5.04, 1.18),
		_brigade_atlas_uv(5)
	)
	# Central commander review lectern podium on dais deck
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 1.16, 0.48), Vector3(0.76, 1.08, 0.56), m_red, false, false)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 1.72, 0.48), Vector3(0.84, 0.08, 0.64), m_gold, false, false)

	# 16.5m Tapered Stainless Steel Flagpole rising cleanly behind the backdrop center (z_local = -1.78)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 0.72, -1.78), Vector3(1.18, 1.44, 1.04), m_granite, true, true)
	WorldBuilderUtils.add_box(dais, Vector3(0.0, 1.48, -1.78), Vector3(1.26, 0.10, 1.12), m_gold, false, false)
	WorldBuilderUtils.add_cylinder(dais, Vector3(0.0, 8.95, -1.78), 0.078, 0.185, 15.0, m_inox, true, true, 12)
	for cy: float in [5.4, 9.8, 13.8]:
		var cr: float = lerpf(0.185, 0.078, (cy - 1.45) / 15.0) + 0.022
		WorldBuilderUtils.add_cylinder(dais, Vector3(0.0, cy, -1.78), cr, cr, 0.12, m_gold, false, false, 10)
	# Golden apex orb at exact Y = 16.50m + halyard pulley & line
	WorldBuilderUtils.add_cylinder(dais, Vector3(0.0, 16.46, -1.78), 0.16, 0.13, 0.16, m_gold, false, false, 10)
	var orb_mi := MeshInstance3D.new()
	var orb_sm := SphereMesh.new()
	orb_sm.radius = 0.20
	orb_sm.height = 0.40
	orb_sm.radial_segments = 10
	orb_sm.rings = 6
	orb_sm.material = m_gold
	orb_mi.mesh = orb_sm
	orb_mi.position = Vector3(0.0, 16.70, -1.78)
	orb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dais.add_child(orb_mi)
	WorldBuilderUtils.add_cylinder(dais, Vector3(0.28, 8.90, -1.78), 0.010, 0.010, 14.8, m_white, false, false, 6)

	# National Flag using flag_wind.gdshader (no_batch = true, exact 2:3 ratio: 3.9m x 2.6m)
	var flag_pivot := Node3D.new()
	flag_pivot.name = "Brigade147FlagCloth"
	flag_pivot.position = Vector3(0.0, 14.85, -1.78)
	flag_pivot.set_meta("no_batch", true)
	dais.add_child(flag_pivot)
	WorldBuilderUtils.add_vietnam_flag(flag_pivot, Vector3(2.04, 0.0, 0.0), 3.9, 2.6, false)
	_brigade_flag_cloth = flag_pivot

	# ---- Crisp White Parade Formation Grid Markings on Central Square x[175.8..210], z[-214..-206.75] ----
	# Concrete parade apron top is PAD_Y + 0.015 = 2.495m -> lines sit at Y = 2.508m (0 Z-fighting, 0 colliders!)
	var line_y := PAD_Y + 0.028
	var line_t := 0.014
	var line_w := 0.11
	# Outer perimeter border lines (North z=-214.0, South z=-206.75, West x=175.8, East x=210.0)
	WorldBuilderUtils.add_box(root, Vector3(192.9, line_y, -214.0), Vector3(34.2, line_t, line_w), m_white, false, false)
	WorldBuilderUtils.add_box(root, Vector3(192.9, line_y, -206.75), Vector3(34.2, line_t, line_w), m_white, false, false)
	WorldBuilderUtils.add_box(root, Vector3(175.8, line_y, -210.375), Vector3(line_w, line_t, 7.35), m_white, false, false)
	WorldBuilderUtils.add_box(root, Vector3(210.0, line_y, -210.375), Vector3(line_w, line_t, 7.35), m_white, false, false)
	# Crisp platoon formation grid across the open East parade sector x[186.5..209.5], z[-213.6..-206.9] (clear of Dais!)
	for gz: float in [-212.2, -210.3, -208.4]:
		WorldBuilderUtils.add_box(root, Vector3(198.0, line_y, gz), Vector3(23.0, line_t, 0.08), m_white, false, false)
	for gx: float in [186.5, 192.25, 198.0, 203.75]:
		WorldBuilderUtils.add_box(root, Vector3(gx, line_y, -210.375), Vector3(0.08, line_t, 7.20), m_white, false, false)
	# Platoon commander front-rank alignment cross ticks (x in [188..208])
	for px: float in [189.4, 195.1, 200.9, 206.6]:
		WorldBuilderUtils.add_box(root, Vector3(px, line_y, -207.4), Vector3(0.55, line_t, 0.12), m_gold, false, false)
	# West flank ceremonial alignment stripe (x=176.5, skipping Command Building, flowerbeds & Flagpole Dais cleanly!)
	WorldBuilderUtils.add_box(root, Vector3(176.5, line_y, -210.375), Vector3(0.08, line_t, 7.20), m_white, false, false)


func _build_brigade_slogans_and_south_strip(root: Node3D, st_signs: SurfaceTool) -> void:
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_soil := WorldBuilderUtils.get_mat("soil_dark")
	var m_bush := WorldBuilderUtils.get_mat("crop_green")

	# 1. Slogan 2 ("KY LUAT LA SUC MANH CUA QUAN DOI") mounted cleanly on Armored Vehicle Garage West fascia (-X)!
	#    Garage center is (226.0, PAD_Y, -186.0), crimson fascia outer face is at x = 226.0 - 11.22 = 214.78
	WorldBuilderUtils.add_box(root, Vector3(214.80, PAD_Y + 6.75, -186.0), Vector3(0.08, 0.92, 10.60), m_gold, false, false)
	_append_brigade_atlas_panel(
		st_signs,
		Vector3(214.74, PAD_Y + 6.75, -186.0),
		-PI * 0.5,
		Vector2(10.40, 0.84),
		_brigade_atlas_uv(2)
	)

	# 2. Slogan 3 ("THAO TRUONG DO MO HOI, CHIEN TRUONG BOT DO MAU") framed billboard atop Obstacle Course East berm (-X)!
	#    Berm center is at world (184.0 + 14.8, 2.46 + 1.45, -184.0 + 4.5) = (198.8, 3.91, -179.5), top Y = 2.46 + 2.90 = 5.36
	var sl3_pos := Vector3(198.8, GROUND_Y + 2.90, -179.5)
	for sz_p: float in [-3.9, 3.9]:
		WorldBuilderUtils.add_box(root, sl3_pos + Vector3(0.0, 0.72, sz_p), Vector3(0.18, 1.44, 0.18), m_steel, false, false)
	WorldBuilderUtils.add_box(root, sl3_pos + Vector3(0.0, 1.02, 0.0), Vector3(0.18, 1.32, 9.80), m_red, false, false)
	WorldBuilderUtils.add_box(root, sl3_pos + Vector3(-0.08, 1.02, 0.0), Vector3(0.06, 1.24, 9.64), m_gold, false, false)
	_append_brigade_atlas_panel(
		st_signs,
		sl3_pos + Vector3(-0.125, 1.02, 0.0),
		-PI * 0.5,
		Vector2(9.45, 1.12),
		_brigade_atlas_uv(3)
	)

	# 3. Emulation Bulletin Board ("Bang Tin Thi Dua Quyet Thang") with Red-Yellow Canopy at (184.0, 2.48, -164.5)
	#    Faces North (-Z) toward Obstacle Course & Parade Ground (>= 6.20m clear of BTR!)
	var emu := Node3D.new()
	emu.name = "Brigade147EmulationBoard"
	emu.position = Vector3(184.0, PAD_Y, -164.5)
	root.add_child(emu)
	# Granite stepped display base + twin white masonry pillars with red-gold bands
	WorldBuilderUtils.add_box(emu, Vector3(0.0, 0.12, 0.0), Vector3(6.60, 0.24, 1.56), m_granite, true, false)
	WorldBuilderUtils.add_box(emu, Vector3(0.0, 0.26, 0.0), Vector3(6.68, 0.05, 1.64), m_white, false, false)
	for sx: float in [-2.96, 2.96]:
		WorldBuilderUtils.add_box(emu, Vector3(sx, 1.72, 0.0), Vector3(0.42, 2.96, 0.42), m_white, true, false)
		WorldBuilderUtils.add_box(emu, Vector3(sx, 0.55, 0.0), Vector3(0.48, 0.54, 0.48), m_granite, false, false)
		WorldBuilderUtils.add_box(emu, Vector3(sx, 3.12, 0.0), Vector3(0.48, 0.14, 0.48), m_red, false, false)
		WorldBuilderUtils.add_box(emu, Vector3(sx, 3.22, 0.0), Vector3(0.52, 0.08, 0.52), m_gold, false, false)
	# Framed crimson-gold bulletin cabinet body (width 5.64m, height 1.90m, y = 1.05..2.95m)
	WorldBuilderUtils.add_box(emu, Vector3(0.0, 2.00, 0.0), Vector3(5.64, 1.90, 0.26), m_red, true, false)
	WorldBuilderUtils.add_box(emu, Vector3(0.0, 2.00, -0.14), Vector3(5.54, 1.80, 0.04), m_gold, false, false)
	WorldBuilderUtils.add_box(emu, Vector3(0.0, 2.00,  0.14), Vector3(5.54, 1.80, 0.04), m_gold, false, false)
	# Emulation Board graphic face on BOTH North (facing Obstacle Course) & South (facing BTR lane) -> 1-DC shared atlas!
	_append_brigade_atlas_panel(
		st_signs,
		Vector3(184.0, PAD_Y + 2.00, -164.5 - 0.175),
		PI,
		Vector2(5.38, 1.66),
		_brigade_atlas_uv(6)
	)
	_append_brigade_atlas_panel(
		st_signs,
		Vector3(184.0, PAD_Y + 2.00, -164.5 + 0.175),
		0.0,
		Vector2(5.38, 1.66),
		_brigade_atlas_uv(6)
	)
	# Red-Yellow Pitched Ceremonial Canopy Roof + Golden Apex Star Finial + Emissive Cabinet Hood Strip (0 lights!)
	WorldBuilderUtils.add_pitched_gable_roof(emu, Vector3(0.0, 3.26, 0.0), 6.60, 1.72, 0.72, m_roof, m_gold, 0.34, true, false)
	WorldBuilderUtils.add_box(emu, Vector3(0.0, 3.16, -0.52), Vector3(4.80, 0.05, 0.10), _base_lamp_mat, false, false)
	WorldBuilderUtils.add_cylinder(emu, Vector3(0.0, 4.18, 0.0), 0.12, 0.20, 0.24, m_gold, false, false, 8)

	# 4. 2 Combat-Readiness Sandbag Emplacements / Bunkers at (170.0, 2.48, -164.5) & (204.0, 2.48, -164.5)
	#    Merged into 1 single vertex-color SurfaceTool mesh using _m_vc_defense (+1 DC total, >= 5.07m clear of BTR!)
	var st_fort := SurfaceTool.new()
	st_fort.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b_center: Vector3 in [Vector3(170.0, PAD_Y, -164.5), Vector3(204.0, PAD_Y, -164.5)]:
		_append_brigade_sandbag_bunker(st_fort, root, b_center)
	var fort_mesh: ArrayMesh = st_fort.commit()
	if fort_mesh.get_surface_count() > 0:
		fort_mesh.surface_set_material(0, _m_vc_defense)
		var fort_mi := MeshInstance3D.new()
		fort_mi.name = "Brigade147Fortifications"
		fort_mi.mesh = fort_mesh
		fort_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fort_mi.visibility_range_end = 220.0
		fort_mi.visibility_range_end_margin = 24.0
		fort_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		fort_mi.set_meta("no_batch", true)
		root.add_child(fort_mi)

	# 5. Base Lamp Post Row along Central Axis & South Strip (emissive lenses only, STRICTLY 0 dynamic lights!)
	#    Every post verified >= 4.5m clear of BTR corridor & clear of roads/walkways!
	var lamp_specs: Array[Array] = [
		# North shoulder of E-W road (arms pointing South +Z over asphalt road, skipping Flagpole Dais!)
		[Vector3(161.5, PAD_Y, -206.3), 0.0],
		[Vector3(171.5, PAD_Y, -206.3), 0.0],
		[Vector3(190.5, PAD_Y, -206.3), 0.0],
		[Vector3(200.5, PAD_Y, -206.3), 0.0],
		[Vector3(210.5, PAD_Y, -206.3), 0.0],
		# South shoulder of E-W road (arms pointing North -Z over asphalt road, 2.0m clear of Obstacle Course!)
		[Vector3(161.5, PAD_Y, -191.5), PI],
		[Vector3(172.0, PAD_Y, -191.5), PI],
		[Vector3(184.0, PAD_Y, -191.5), PI],
		[Vector3(196.0, PAD_Y, -191.5), PI],
		[Vector3(208.0, PAD_Y, -191.5), PI],
		# South Strip promenade lamps (arms pointing North -Z toward Obstacle Course & Emulation Board!)
		[Vector3(173.8, PAD_Y, -164.5), PI],
		[Vector3(189.4, PAD_Y, -164.5), PI],
		[Vector3(198.2, PAD_Y, -164.5), PI],
	]
	for lsp: Array in lamp_specs:
		var lp: Vector3 = lsp[0] as Vector3
		var lyaw: float = float(lsp[1])
		var lnode := Node3D.new()
		lnode.position = lp
		lnode.rotation.y = lyaw
		root.add_child(lnode)
		WorldBuilderUtils.add_box(lnode, Vector3(0.0, 0.24, 0.0), Vector3(0.38, 0.48, 0.38), m_white, true, false)
		WorldBuilderUtils.add_cylinder(lnode, Vector3(0.0, 2.95, 0.0), 0.065, 0.10, 5.45, m_steel, false, false, 8)
		WorldBuilderUtils.add_box(lnode, Vector3(0.0, 5.56, 0.58), Vector3(0.08, 0.08, 1.24), m_steel, false, false)
		WorldBuilderUtils.add_box(lnode, Vector3(0.0, 5.52, 1.14), Vector3(0.34, 0.12, 0.58), m_steel, false, false)
		WorldBuilderUtils.add_box(lnode, Vector3(0.0, 5.44, 1.14), Vector3(0.26, 0.04, 0.48), _base_lamp_mat, false, false)

	# 6. Trimmed Military Flowerbeds & Ornamental Shrubs (Parade Ground, Command Building & South Strip)
	# Flanking front East veranda of NW Command & Traditions Building (leaving 2.65m walkway to Barracks!)
	_add_brigade_flowerbed(root, Vector3(174.90, PAD_Y, -216.5), 4.40, 0.88, PI * 0.5, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)
	_add_brigade_flowerbed(root, Vector3(174.90, PAD_Y, -229.9), 4.40, 0.88, PI * 0.5, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)
	# South forecourt planters framing NW Command Building approach
	_add_brigade_flowerbed(root, Vector3(163.50, PAD_Y, -209.5), 3.40, 1.56, 0.0, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)
	_add_brigade_flowerbed(root, Vector3(170.50, PAD_Y, -209.5), 3.40, 1.56, 0.0, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)
	# Symmetric Parade Ground & Marine Barracks wing flowerbeds (8.5m clear of marine_barracks door & exit!)
	_add_brigade_flowerbed(root, Vector3(184.50, PAD_Y, -217.0), 6.00, 1.28, 0.0, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)
	_add_brigade_flowerbed(root, Vector3(207.50, PAD_Y, -217.0), 6.00, 1.28, 0.0, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)
	# South Strip ornamental flowerbeds framing Emulation Board & Sandbag Emplacements
	_add_brigade_flowerbed(root, Vector3(176.60, PAD_Y, -164.5), 3.60, 1.48, 0.0, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)
	_add_brigade_flowerbed(root, Vector3(193.20, PAD_Y, -164.5), 3.60, 1.48, 0.0, m_granite, m_white, m_red, m_gold, m_soil, m_bush, true)


func _append_brigade_sandbag_bunker(st: SurfaceTool, parent: Node3D, world_center: Vector3) -> void:
	# U-shaped combat-readiness sandbag emplacement facing South (+Z) with timber overhead cover & open North entry!
	# Footprint: 5.4m (X) x 4.2m (Z) -> strictly >= 5.07m clear of BTR60PBPatrol South lane!
	var xf := Transform3D(Basis.IDENTITY, world_center)
	var c_bag1 := Color(0.68, 0.62, 0.46)
	var c_bag2 := Color(0.60, 0.55, 0.41)
	var c_wood := Color(0.36, 0.27, 0.18)
	var c_olive := Color(0.27, 0.34, 0.22)
	var c_conc := Color(0.48, 0.50, 0.49)

	# Concrete floor pad & timber duckboard interior
	_st_box_xf(st, xf, Vector3(0.0, 0.04, 0.0), Vector3(5.2, 0.08, 4.0), c_conc)
	for di: int in range(6):
		_st_box_xf(st, xf, Vector3(0.0, 0.10, -1.25 + float(di) * 0.50), Vector3(3.4, 0.05, 0.34), c_wood)

	# Front South sandbag firing wall (5 courses below firing slit, z_local = +1.72, x in [-2.3..+2.3])
	for row: int in range(5):
		var ry: float = 0.14 + float(row) * 0.22
		var stagger: float = 0.20 if (row % 2 == 1) else 0.0
		for bi: int in range(6):
			var bx: float = -2.05 + float(bi) * 0.82 + stagger * (0.0 if (bi == 0 or bi == 5) else 1.0)
			var bcol: Color = c_bag1 if ((bi + row) % 2 == 0) else c_bag2
			_st_sandbag_xf(st, xf, Vector3(bx, ry, 1.72), 0.78, 0.22, 0.44, bcol)
			if row < 3:
				_st_sandbag_xf(st, xf, Vector3(bx, ry, 1.28), 0.78, 0.22, 0.42, c_bag2 if bcol == c_bag1 else c_bag1)

	# Flanking West & East sandbag blast walls (6 courses, x_local = +-2.35, z in [-1.5..+1.5])
	for side_x: float in [-1.0, 1.0]:
		var wx: float = side_x * 2.32
		for row: int in range(6):
			var ry: float = 0.14 + float(row) * 0.22
			for bi: int in range(4):
				var bz: float = -1.25 + float(bi) * 0.84
				var bcol: Color = c_bag1 if ((bi + row) % 2 == 0) else c_bag2
				_st_sandbag_xf(st, xf, Vector3(wx, ry, bz), 0.46, 0.22, 0.80, bcol)

	# 4 Sturdy Timber Corner Support Posts + Overhead Log-and-Sandbag Splinter-Proof Roof (clear headroom 2.05m!)
	for px: float in [-2.05, 2.05]:
		for pz: float in [-1.45, 1.45]:
			_st_box_xf(st, xf, Vector3(px, 1.08, pz), Vector3(0.20, 2.16, 0.20), c_wood)
	# Overhead heavy timber roof beams + corrugated olive blast sheet
	for gz: float in [-1.45, -0.72, 0.0, 0.72, 1.45]:
		_st_box_xf(st, xf, Vector3(0.0, 2.18, gz), Vector3(4.90, 0.16, 0.22), c_wood)
	_st_box_xf(st, xf, Vector3(0.0, 2.30, 0.0), Vector3(5.05, 0.08, 3.60), c_olive)
	# 2-course sandbag top overhead armor layer on roof (Y = 2.44..2.66m)
	for row_r: int in range(2):
		var ry: float = 2.44 + float(row_r) * 0.21
		for bi: int in range(5):
			var bx: float = -1.70 + float(bi) * 0.85
			for bz: float in [-1.10, 0.0, 1.10]:
				var bcol: Color = c_bag1 if ((bi + row_r) % 2 == 0) else c_bag2
				_st_sandbag_xf(st, xf, Vector3(bx, ry, bz), 0.82, 0.20, 0.96, bcol)

	# Interior olive ammo crate stack tucked against East flank wall
	_st_box_xf(st, xf, Vector3(1.55, 0.34, 0.25), Vector3(0.68, 0.46, 0.96), c_olive)
	_st_box_xf(st, xf, Vector3(1.55, 0.76, 0.25), Vector3(0.58, 0.38, 0.84), c_olive.lightened(0.08))

	# Clean U-shaped colliders on South, West, and East walls (leaving North entry open to walk inside!)
	_add_invisible_collider(parent, world_center + Vector3(0.0, 0.65, 1.60), Vector3(5.20, 1.30, 0.85))
	_add_invisible_collider(parent, world_center + Vector3(-2.32, 1.05, 0.0), Vector3(0.60, 2.10, 3.60))
	_add_invisible_collider(parent, world_center + Vector3( 2.32, 1.05, 0.0), Vector3(0.60, 2.10, 3.60))


func _setup_welding_sparks(parent: Node3D, local_pos: Vector3) -> void:
	# Tiny flickering emissive blue-white arc core (no dynamic light!)
	var arc_mesh := MeshInstance3D.new()
	arc_mesh.name = "WeldingArcCore"
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = _m_weld_arc
	arc_mesh.mesh = sm
	arc_mesh.position = local_pos
	arc_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(arc_mesh)
	_welding_arc_mesh = arc_mesh

	var p := GPUParticles3D.new()
	p.name = "MaintenanceWeldingSparks"
	p.position = local_pos
	p.amount = 28
	p.lifetime = 0.65
	p.explosiveness = 0.18
	p.emitting = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 120.0
	p.visibility_aabb = AABB(Vector3(-3.0, -2.5, -3.0), Vector3(6.0, 5.0, 6.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(-0.35, 0.55, 0.75).normalized()
	pmat.spread = 52.0
	pmat.initial_velocity_min = 2.4
	pmat.initial_velocity_max = 5.4
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	pmat.scale_min = 0.6
	pmat.scale_max = 1.3
	p.process_material = pmat

	var spark := BoxMesh.new()
	spark.size = Vector3(0.035, 0.035, 0.12)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.84, 0.35)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.68, 0.18)
	smat.emission_energy_multiplier = 4.2
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.material = smat
	p.draw_pass_1 = spark

	parent.add_child(p)
	_welding_particles = p


# ==============================================================================
# 2. V5.0 WAVE 5 FORTIFIED S-400 AIR DEFENSE SITES (NW & NE)
#    S400_Site_NW: center (-221, 2.46, -280), 54m x 40m, East Gate (-195.5, -280.0)
#    S400_Site_NE: center ( 221, 2.46, -278), 54m x 44m, West Gate ( 195.5, -278.0)
# ==============================================================================
func _build_s400_site(
	site_name: String,
	world_pos: Vector3,
	size_x: float,
	size_z: float,
	mirror_east: bool
) -> void:
	var site := Node3D.new()
	site.name = site_name
	site.position = world_pos
	add_child(site)

	var hx: float = size_x * 0.5
	var hz: float = size_z * 0.5
	var sign_x: float = 1.0 if mirror_east else -1.0
	var gate_side: float = -sign_x
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")

	# Reinforced combat apron concrete pad (top Y = 2.54m with real Layer-1 collider + gate bevel ramp, 0 added DC!)
	WorldBuilderUtils.add_box(
		site,
		Vector3(0.0, 0.04, 0.0),
		Vector3(size_x - 1.6, 0.08, size_z - 1.6),
		m_dark,
		true,
		false
	)
	WorldBuilderUtils.add_collider_ramp(
		site,
		Vector3(gate_side * (hx - 0.35), 0.02, 0.5),
		Vector3(gate_side * (hx - 0.80), 0.08, 0.5),
		20.6,
		0.12
	)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Sloped Trapezoidal Earthen + Precast Ribbed Concrete Revetment Berms w/ Sandbag Parapets & Barbed Wire
	var berm_h: float = 3.25
	var berm_bw: float = 3.2
	var berm_tw: float = 1.15
	# Inset berm center by 2.15m so outer earthen toe (2.11m) stays strictly inside 54m x (40m/44m) compound bounds!
	var bx_back: float = sign_x * (hx - 2.15)
	var bx_gate: float = gate_side * (hx - 2.15)
	var bz_n: float = -(hz - 2.15)
	var bz_s: float = (hz - 2.15)

	# Outer back berm (full N-S length)
	_append_trapezoidal_berm(
		st, site, world_pos,
		Vector3(bx_back, 0.0, bz_n), Vector3(bx_back, 0.0, bz_s),
		Vector3(sign_x, 0.0, 0.0), berm_h, berm_bw, berm_tw, true, true
	)
	# North & South perimeter berms (full E-W length)
	_append_trapezoidal_berm(
		st, site, world_pos,
		Vector3(-(hx - 2.15), 0.0, bz_n), Vector3((hx - 2.15), 0.0, bz_n),
		Vector3(0.0, 0.0, -1.0), berm_h, berm_bw, berm_tw, true, true
	)
	_append_trapezoidal_berm(
		st, site, world_pos,
		Vector3(-(hx - 2.15), 0.0, bz_s), Vector3((hx - 2.15), 0.0, bz_s),
		Vector3(0.0, 0.0, 1.0), berm_h, berm_bw, berm_tw, true, true
	)
	# Gate-side wing berms leaving clean checkpoint opening (z in [-9.8, +10.8]) for booth, boom, podium & signboard
	_append_trapezoidal_berm(
		st, site, world_pos,
		Vector3(bx_gate, 0.0, bz_n), Vector3(bx_gate, 0.0, -9.8),
		Vector3(gate_side, 0.0, 0.0), berm_h, berm_bw, berm_tw, true, false
	)
	_append_trapezoidal_berm(
		st, site, world_pos,
		Vector3(bx_gate, 0.0, 10.8), Vector3(bx_gate, 0.0, bz_s),
		Vector3(gate_side, 0.0, 0.0), berm_h, berm_bw, berm_tw, true, false
	)

	# 2. Sentry Guardhouse, Open Red-White Barrier Boom & Procedural Compound Signboard
	var gate_face_yaw: float = -PI * 0.5 if mirror_east else PI * 0.5
	var booth_pos := Vector3(gate_side * (hx - 3.2), 0.08, -7.8)
	var boom_pos := Vector3(gate_side * (hx - 2.4), 0.08, -5.2)
	var sign_pos := Vector3(gate_side * (hx - 1.5), 0.08, 8.2)
	_append_sentry_guardhouse_and_gate(
		st, _st_signs_all, site, world_pos,
		booth_pos, gate_face_yaw,
		boom_pos, gate_face_yaw,
		sign_pos, gate_face_yaw,
		false
	)

	# 3. Semi-Buried Combat Command Bunker + Sandbag-Rimmed Communication Trench
	var bunker_z: float = hz - 8.6
	var bunker_pos := Vector3(sign_x * 16.0, 0.08, bunker_z)
	var bunker_yaw: float = -PI * 0.5 if mirror_east else PI * 0.5
	var trench_pts: Array[Vector3] = [
		Vector3(sign_x * 11.4, 0.08, bunker_z),
		Vector3(sign_x * 5.2, 0.08, bunker_z - 0.6),
		Vector3(sign_x * 5.2, 0.08, bunker_z - 4.8),
	]
	_append_command_bunker_and_trench(
		st, site, world_pos,
		bunker_pos, bunker_yaw, Vector3(8.4, 3.0, 5.8), trench_pts
	)

	# 4. 2x 5P85TE2 S-400 TEL Launchers (facing North toward open sea, 11.5m apart, both elevate 0 -> 90 deg!)
	var tel1_x: float = sign_x * 16.0
	var tel2_x: float = sign_x * 4.5
	var tel_z: float = -2.0
	var tel_xs: Array[float] = [tel1_x, tel2_x]
	for ti: int in range(tel_xs.size()):
		var tel_pos := Vector3(tel_xs[ti], 0.08, tel_z)
		_spawn_s400_tel(site, world_pos, "S400_TEL_%d" % (ti + 1), tel_pos, 0.0)

	# 5. Cross-Braced Military Camouflage Netting Gantry over TEL Forward/Flank Bays
	#    STRICTLY leaves wide vertical launch slots directly over BOTH TEL canister arcs (0 -> 90 deg clear!)
	var g_x0: float = minf(tel1_x, tel2_x) - 4.2
	var g_x1: float = maxf(tel1_x, tel2_x) + 4.2
	var launch_slots: Array[Rect2] = [
		Rect2(tel1_x - 2.45, tel_z - 4.6, 4.9, 11.6),
		Rect2(tel2_x - 2.45, tel_z - 4.6, 4.9, 11.6),
	]
	_append_camo_gantry(
		st, _st_camo_all, site, world_pos,
		Rect2(g_x0, tel_z - 9.0, g_x1 - g_x0, 15.2),
		6.35, launch_slots
	)

	# 6. 91N6E "Big Bird" Early-Warning Surveillance Radar (5.6m x 2.6m spinning phased array + IFF bar)
	var bigbird_pos := Vector3(gate_side * 9.5, 0.08, -hz + 11.2)
	_build_91n6e_bigbird_unit(site, st, bigbird_pos, 0.0)

	# 7. 92N6E "Grave Stone" Fire-Control Engagement Radar (oscillating angled X-band faceted dish + feed horn)
	var grave_pos := Vector3(gate_side * 17.2, 0.08, -hz + 11.0)
	var grave_yaw: float = gate_side * 0.25
	_build_92n6e_gravestone_unit(site, st, grave_pos, grave_yaw, 1.35 if mirror_east else 0.0)

	# 8. 55K6E Command Post Vehicle + Mobile Diesel Power Generator Trailer + Camo Canopy
	var cmd_z: float = hz - 9.8
	var cmd_pos := Vector3(gate_side * 9.8, 0.08, cmd_z)
	var cmd_yaw: float = -PI * 0.5 if mirror_east else PI * 0.5
	_append_55k6e_command_truck(st, _st_lamps_all, _st_beacons_all, site, world_pos, cmd_pos, cmd_yaw)

	var gen_pos := Vector3(gate_side * 0.4, 0.08, cmd_z + 0.3)
	_append_generator_trailer(st, site, gen_pos, cmd_yaw)

	# [H8] Secondary low camo netting canopy over Generator & front/mid 55K6E shelter (+1.2m wider Z & 0 end posts -> 0 pole/truck overlap!)
	var cg_x0: float = (cmd_pos.x - 1.4) if mirror_east else (gen_pos.x - 4.0)
	var cg_x1: float = (gen_pos.x + 4.0) if mirror_east else (cmd_pos.x + 1.4)
	_append_camo_gantry(
		st, _st_camo_all, site, world_pos,
		Rect2(cg_x0, cmd_z - 4.0, cg_x1 - cg_x0, 8.0),
		4.85, []
	)

	# 9. Thick Black Armored Power/Data Cable Runs on Concrete Apron linking Generator/55K6E to TELs, Radars & Bunker
	var gen_hub := Vector3(gen_pos.x, 0.09, gen_pos.z - 1.5)
	_append_cable_run(st, [gen_hub, Vector3(tel2_x, 0.09, gen_hub.z - 1.2), Vector3(tel2_x, 0.09, tel_z + 5.6)], true)
	_append_cable_run(st, [gen_hub, Vector3(tel1_x, 0.09, gen_hub.z - 1.6), Vector3(tel1_x, 0.09, tel_z + 5.6)], true)
	_append_cable_run(st, [gen_hub, Vector3(cmd_pos.x, 0.09, cmd_z - 1.5)], false)
	_append_cable_run(st, [gen_hub, Vector3(bigbird_pos.x - gate_side * 1.4, 0.09, 1.8), Vector3(bigbird_pos.x, 0.09, bigbird_pos.z + 4.8)], true)
	_append_cable_run(st, [Vector3(bigbird_pos.x, 0.09, 1.8), Vector3(grave_pos.x, 0.09, 1.8), Vector3(grave_pos.x, 0.09, grave_pos.z + 4.6)], true)
	_append_cable_run(st, [gen_hub, Vector3(sign_x * 11.4, 0.09, bunker_z)], false)

	# 10. 2 Perimeter Flashing Red Combat-Alert Beacon Masts (emissive only, 0 dynamic lights!)
	_append_alert_beacon_mast(st, _st_beacons_all, world_pos, Vector3(bx_gate, berm_h, bz_n + 0.6))
	_append_alert_beacon_mast(st, _st_beacons_all, world_pos, Vector3(bx_gate, berm_h, bz_s - 0.6))

	# 11. Gate Inspection Podium Visuals (merged into site StaticGeo + shared lamp mesh = 0 extra DC!)
	var pod_local := Vector3(gate_side * (hx - 1.5), 0.02, 0.0)
	_append_inspection_podium_visuals(st, _st_lamps_all, world_pos, pod_local, gate_face_yaw)

	_commit_site_static_mesh(site, site_name + "_StaticGeo", st)


# ==============================================================================
# 3. V5.0 WAVE 5 K-300P BASTION-P COASTAL MISSILE BATTERY
#    Center (169, 2.46, -134), 54m x 26m (x in [142, 196], z in [-147, -121] <= -118!)
# ==============================================================================
func _build_bastion_se_site() -> void:
	var site := Node3D.new()
	site.name = "BastionP_Site_SE"
	site.position = BASTION_SE_POS
	add_child(site)

	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")

	# Coastal reinforced concrete firing pad (52.4m x 24.4m -> world x in [142.8, 195.2], z in [-146.2, -121.8] <= -118!, top Y = 2.54m with real Layer-1 collider + NW gate bevel ramp!)
	WorldBuilderUtils.add_box(site, Vector3(0.0, 0.04, 0.0), Vector3(52.4, 0.08, 24.4), m_dark, true, false)
	WorldBuilderUtils.add_collider_ramp(site, Vector3(-26.65, 0.02, -2.7), Vector3(-26.20, 0.08, -2.7), 14.6, 0.12)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Fortified Revetment Berms (North, East, West-South wing) + Low Seaward Sandbag Breastwork (z <= -121.6 <= -118!)
	var berm_h: float = 2.95
	var berm_bw: float = 2.6
	var berm_tw: float = 1.0
	# Inset by 1.75m so outer earthen toes (1.716m) stay strictly inside x in [142, 196], z in [-147, -121]!
	_append_trapezoidal_berm(
		st, site, BASTION_SE_POS,
		Vector3(-25.25, 0.0, -11.25), Vector3(25.25, 0.0, -11.25),
		Vector3(0.0, 0.0, -1.0), berm_h, berm_bw, berm_tw, true, true
	)
	_append_trapezoidal_berm(
		st, site, BASTION_SE_POS,
		Vector3(25.25, 0.0, -11.25), Vector3(25.25, 0.0, 11.2),
		Vector3(1.0, 0.0, 0.0), berm_h, berm_bw, berm_tw, true, true
	)
	# West berm South wing leaving NW checkpoint opening z in [-10.0, +4.6] completely open
	_append_trapezoidal_berm(
		st, site, BASTION_SE_POS,
		Vector3(-25.25, 0.0, 4.6), Vector3(-25.25, 0.0, 11.2),
		Vector3(-1.0, 0.0, 0.0), berm_h, berm_bw, berm_tw, true, false
	)
	# Low coastal seaward sandbag breastwork (South edge z_local = +11.6, outer toe +12.38 -> world z = -121.62 <= -118.0!)
	_append_sandbag_breastwork(
		st, site,
		Vector3(-24.2, 0.0, 11.6), Vector3(24.2, 0.0, 11.6),
		Vector3(0.0, 0.0, 1.0), 1.15, 1.55
	)

	# 2. NW Sentry Guardhouse, Open Red-White Barrier Boom & Procedural Bastion-P Signboard
	var gate_yaw: float = -PI * 0.5
	_append_sentry_guardhouse_and_gate(
		st, _st_signs_all, site, BASTION_SE_POS,
		Vector3(-24.0, 0.08, 2.6), gate_yaw,
		Vector3(-24.6, 0.08, 0.4), gate_yaw,
		Vector3(-25.4, 0.08, -7.8), gate_yaw,
		true
	)

	# 3. Semi-Buried Coastal Fire-Control Command Bunker + Communication Trench
	var bunker_pos := Vector3(-4.6, 0.08, -6.5)
	var trench_pts: Array[Vector3] = [
		Vector3(-8.4, 0.08, -6.5),
		Vector3(-11.4, 0.08, -6.5),
		Vector3(-11.4, 0.08, -2.8),
	]
	_append_command_bunker_and_trench(
		st, site, BASTION_SE_POS,
		bunker_pos, -PI * 0.5, Vector3(6.8, 2.75, 4.8), trench_pts
	)

	# 4. 2x K-340P Bastion-P Launchers (aimed SSE out to East Sea, both elevate 2x P-800 Oniks 0 -> 90 deg!)
	var btel_positions: Array[Vector3] = [
		Vector3(5.2, 0.08, 0.5),
		Vector3(17.2, 0.08, 0.5),
	]
	for ti: int in range(btel_positions.size()):
		_spawn_bastion_tel(site, BASTION_SE_POS, "BastionP_TEL_%d" % (ti + 1), btel_positions[ti], PI * 0.86)

	# 5. Monolit-B Over-the-Horizon Coastal Radar (SW coastal vantage, 5.5m elevated telescopic mast + spinning radome)
	var mono_pos := Vector3(-18.0, 0.08, 7.2)
	_build_monolit_b_unit(site, st, mono_pos, -PI * 0.5)

	# 6. K-342P Transloader / Reloader Truck (2 spare P-800 Oniks canisters + folding hydraulic jib crane + ammo crates)
	var reload_pos := Vector3(-6.2, 0.08, 5.4)
	var crates_pos := Vector3(-6.2, 0.08, 8.7)
	_append_k342p_reloader_and_crates(st, site, reload_pos, -PI * 0.5, crates_pos)

	# 7. Compact Mobile Diesel Power Generator Trailer tucked NW of Bunker
	var gen_pos := Vector3(-15.0, 0.08, -7.8)
	_append_generator_trailer(st, site, gen_pos, PI * 0.5)

	# 8. [H8] Camouflage Netting Gantry over K-342P Reload & Munitions Bay (+1.6m wider X, posts ONLY along N/S flanks -> 0 truck/crate intersection!)
	_append_camo_gantry(
		st, _st_camo_all, site, BASTION_SE_POS,
		Rect2(-12.6, 2.5, 12.8, 7.9),
		5.0, []
	)

	# 9. Thick Black Armored Power/Data Cable Runs linking Generator & Bunker to Launchers and Monolit-B
	var gen_hub := Vector3(gen_pos.x + 1.2, 0.09, -6.2)
	_append_cable_run(st, [gen_hub, Vector3(-8.4, 0.09, -6.2)], false)
	_append_cable_run(st, [Vector3(-4.6, 0.09, -3.9), Vector3(3.0, 0.09, -3.9), Vector3(3.6, 0.09, -3.2)], true)
	_append_cable_run(st, [Vector3(3.0, 0.09, -3.9), Vector3(15.2, 0.09, -3.9), Vector3(15.6, 0.09, -3.2)], true)
	_append_cable_run(st, [gen_hub, Vector3(-17.8, 0.09, -2.0), Vector3(-17.8, 0.09, 5.4)], true)

	# 10. 2 Perimeter Flashing Red Combat-Alert Beacons on North Berm Corners (0 dynamic lights!)
	_append_alert_beacon_mast(st, _st_beacons_all, BASTION_SE_POS, Vector3(-24.2, berm_h, -11.2))
	_append_alert_beacon_mast(st, _st_beacons_all, BASTION_SE_POS, Vector3(24.6, berm_h, -11.2))

	# 11. NW Gate Inspection Podium Visuals at exact local (-25.0, 0.02, -4.0) -> world (144.0, PAD_Y, -138.0)
	_append_inspection_podium_visuals(st, _st_lamps_all, BASTION_SE_POS, Vector3(-25.0, 0.02, -4.0), gate_yaw)

	_commit_site_static_mesh(site, "BastionP_Site_SE_StaticGeo", st)


# ==============================================================================
# 4. COMBAT READINESS [E] INSPECTION STATIONS (Group: "interactable_stations")
# ==============================================================================
func _register_inspection_stations() -> void:
	var specs: Array[Array] = [
		["InspectStation_S400_NW", "Trận địa S-400 Tây Bắc", Vector3(-195.5, PAD_Y, -280.0), PI * 0.5],
		["InspectStation_S400_NE", "Trận địa S-400 Đông Bắc", Vector3(195.5, PAD_Y, -278.0), -PI * 0.5],
		["InspectStation_Bastion_SE", "Trận địa Bastion-P Đông Nam", Vector3(144.0, PAD_Y, -138.0), -PI * 0.5],
	]

	for sp: Array in specs:
		var stn := DefenseInspectionStation.new()
		stn.name = sp[0] as String
		stn.station_title = sp[1] as String
		stn.station_world_pos = sp[2] as Vector3
		stn.interact_radius = 5.0
		stn.defense_owner = self
		stn.position = sp[2] as Vector3
		stn.rotation.y = float(sp[3])
		add_child(stn)
		_add_invisible_collider(stn, Vector3(0.0, 0.62, 0.0), Vector3(1.05, 1.24, 0.82))


# ==============================================================================
# 5. SHARED MATTE PBR RESOURCES, GLB BAKING & CROSS-COMPOUND LAYER FINALIZATION
# ==============================================================================
func _ensure_defense_shared_resources() -> void:
	if _m_vc_defense == null:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color.WHITE
		m.roughness = 0.80
		m.metallic = 0.08
		m.metallic_specular = 0.20
		var nrm: Texture2D = WorldBuilderUtils.load_tex("naval_steel_normal.png")
		if nrm != null:
			m.normal_enabled = true
			m.normal_texture = nrm
			m.normal_scale = 0.18
			m.uv1_scale = Vector3(0.28, 0.28, 0.28)
			m.uv1_triplanar = true
			m.uv1_triplanar_sharpness = 4.5
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_m_vc_defense = m

	if _m_camo_net == null:
		var m_cn := StandardMaterial3D.new()
		m_cn.albedo_color = Color.WHITE
		m_cn.albedo_texture = _build_camo_net_texture()
		m_cn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m_cn.alpha_scissor_threshold = 0.42
		m_cn.cull_mode = BaseMaterial3D.CULL_DISABLED
		m_cn.roughness = 0.84
		m_cn.metallic = 0.0
		m_cn.metallic_specular = 0.18
		m_cn.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_m_camo_net = m_cn

	if _m_bigbird_mat == null:
		var m_bb := StandardMaterial3D.new()
		m_bb.albedo_color = Color.WHITE
		m_bb.albedo_texture = _build_bigbird_radar_texture()
		m_bb.roughness = 0.76
		m_bb.metallic = 0.12
		m_bb.metallic_specular = 0.22
		m_bb.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_m_bigbird_mat = m_bb

	if _m_signboard_mat == null:
		var m_sg := StandardMaterial3D.new()
		m_sg.albedo_color = Color.WHITE
		m_sg.albedo_texture = _build_signboard_atlas_texture()
		m_sg.roughness = 0.76
		m_sg.metallic = 0.04
		m_sg.metallic_specular = 0.20
		m_sg.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_m_signboard_mat = m_sg

	if _cached_s400_chassis_mesh == null or _cached_s400_cradle_mesh == null:
		_build_cached_s400_meshes()
	if _cached_bastion_chassis_mesh == null or _cached_bastion_cradle_mesh == null:
		_build_cached_bastion_meshes()
	if _cached_bigbird_head_mesh == null:
		_cached_bigbird_head_mesh = _build_bigbird_head_mesh()
	if _cached_gravestone_head_mesh == null:
		_cached_gravestone_head_mesh = _build_gravestone_head_mesh()
	if _cached_monolit_head_mesh == null:
		_cached_monolit_head_mesh = _build_monolit_head_mesh()


func _finalize_defense_shared_layers() -> void:
	var shared := Node3D.new()
	shared.name = "DefenseCompoundsShared"
	shared.set_meta("no_batch", true)
	add_child(shared)

	# 1. MultiMeshInstance3D for all 4 S-400 TEL static chassis + outriggers + ladders (1 DC!)
	if not _s400_chassis_xforms.is_empty() and _cached_s400_chassis_mesh != null:
		WorldBuilderUtils.create_multimesh(
			shared, "S400_TEL_Chassis_MM", _cached_s400_chassis_mesh, _s400_chassis_xforms, false, 0.0
		)

	# 2. MultiMeshInstance3D for both Bastion-P TEL static chassis + outriggers + open clamshell doors (1 DC!)
	if not _bastion_chassis_xforms.is_empty() and _cached_bastion_chassis_mesh != null:
		WorldBuilderUtils.create_multimesh(
			shared, "BastionP_TEL_Chassis_MM", _cached_bastion_chassis_mesh, _bastion_chassis_xforms, false, 0.0
		)

	# 3. Single-DC combined Camouflage Netting canopies across all 3 compounds (1 DC!)
	var camo_mesh: ArrayMesh = _st_camo_all.commit()
	if camo_mesh.get_surface_count() > 0:
		camo_mesh.surface_set_material(0, _m_camo_net)
		var camo_mi := MeshInstance3D.new()
		camo_mi.name = "DefenseCamoNettingAll"
		camo_mi.mesh = camo_mesh
		camo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camo_mi.set_meta("no_batch", true)
		shared.add_child(camo_mi)

	# 4. Single-DC combined Compound Signboards across all 3 compounds (1 DC!)
	var sign_mesh: ArrayMesh = _st_signs_all.commit()
	if sign_mesh.get_surface_count() > 0:
		sign_mesh.surface_set_material(0, _m_signboard_mat)
		var sign_mi := MeshInstance3D.new()
		sign_mi.name = "DefenseSignboardsAll"
		sign_mi.mesh = sign_mesh
		sign_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sign_mi.set_meta("no_batch", true)
		shared.add_child(sign_mi)

	# 5. Single-DC combined Flashing Red Alert Beacons across all 3 compounds (1 DC!)
	var beacon_mesh: ArrayMesh = _st_beacons_all.commit()
	if beacon_mesh.get_surface_count() > 0:
		beacon_mesh.surface_set_material(0, _alert_beacon_mat)
		var beacon_mi := MeshInstance3D.new()
		beacon_mi.name = "DefenseAlertBeaconsAll"
		beacon_mi.mesh = beacon_mesh
		beacon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beacon_mi.set_meta("no_batch", true)
		shared.add_child(beacon_mi)

	# 6. Single-DC combined Live Green/Red Readiness & Podium Lamps across all 3 compounds (1 DC!)
	var lamp_mesh: ArrayMesh = _st_lamps_all.commit()
	if lamp_mesh.get_surface_count() > 0:
		lamp_mesh.surface_set_material(0, _station_lamp_mat)
		var lamp_mi := MeshInstance3D.new()
		lamp_mi.name = "DefenseReadinessLampsAll"
		lamp_mi.mesh = lamp_mesh
		lamp_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp_mi.set_meta("no_batch", true)
		shared.add_child(lamp_mi)

	# 7. Single-DC unshaded green emissive LED strips above the steel doors of all 3 command bunkers (0 lights, 0 colliders!)
	var st_led := SurfaceTool.new()
	st_led.begin(Mesh.PRIMITIVE_TRIANGLES)
	for led_pos: Vector3 in BUNKER_DOOR_LED_POSITIONS:
		_st_box(st_led, led_pos, Vector3(0.14, 0.14, 1.48), Color.WHITE)
	var led_mesh: ArrayMesh = st_led.commit()
	if led_mesh.get_surface_count() > 0:
		led_mesh.surface_set_material(0, _bunker_led_mat)
		var led_mi := MeshInstance3D.new()
		led_mi.name = "BunkerDoorGreenLEDs"
		led_mi.mesh = led_mesh
		led_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		led_mi.set_meta("no_batch", true)
		shared.add_child(led_mi)

	_st_camo_all = null
	_st_signs_all = null
	_st_beacons_all = null
	_st_lamps_all = null


func _commit_site_static_mesh(site: Node3D, mesh_name: String, st: SurfaceTool) -> void:
	var arr_mesh: ArrayMesh = st.commit()
	if arr_mesh.get_surface_count() == 0:
		return
	arr_mesh.surface_set_material(0, _m_vc_defense)
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = arr_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_batch", true)
	site.add_child(mi)


func _spawn_s400_tel(site: Node3D, site_world_pos: Vector3, tel_name: String, local_pos: Vector3, yaw_rad: float) -> void:
	var tel := Node3D.new()
	tel.name = tel_name
	tel.set_meta("no_batch", true)
	tel.position = local_pos
	tel.rotation.y = yaw_rad
	site.add_child(tel)

	var world_xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), site_world_pos + local_pos)
	_s400_chassis_xforms.append(world_xf)

	var cradle := MeshInstance3D.new()
	cradle.name = "LauncherCradle"
	cradle.mesh = _cached_s400_cradle_mesh
	cradle.position = _cached_s400_cradle_pivot
	cradle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cradle.visibility_range_end = 220.0
	cradle.visibility_range_end_margin = 24.0
	cradle.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	cradle.set_meta("no_batch", true)
	tel.add_child(cradle)
	_launcher_cradles.append(cradle)

	_add_invisible_collider(tel, Vector3(0.0, 2.0, 0.0), Vector3(4.6, 4.0, 12.8))


func _spawn_bastion_tel(site: Node3D, site_world_pos: Vector3, tel_name: String, local_pos: Vector3, yaw_rad: float) -> void:
	var tel := Node3D.new()
	tel.name = tel_name
	tel.set_meta("no_batch", true)
	tel.position = local_pos
	tel.rotation.y = yaw_rad
	site.add_child(tel)

	var world_xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), site_world_pos + local_pos)
	_bastion_chassis_xforms.append(world_xf)

	var cradle := MeshInstance3D.new()
	cradle.name = "LauncherCradle"
	cradle.mesh = _cached_bastion_cradle_mesh
	cradle.position = _cached_bastion_cradle_pivot
	cradle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cradle.visibility_range_end = 220.0
	cradle.visibility_range_end_margin = 24.0
	cradle.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	cradle.set_meta("no_batch", true)
	tel.add_child(cradle)
	_launcher_cradles.append(cradle)

	_add_invisible_collider(tel, Vector3(0.0, 1.9, 0.0), Vector3(4.6, 3.8, 12.7))


func _calibrate_glb_surface_color(mat: Material, is_chassis: bool) -> Color:
	var col := Color(0.32, 0.37, 0.28)
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		col = sm.albedo_color
		# Calibrate GLB untextured colors into crisp, rich Matte PBR military contrast
		if is_chassis and sm.roughness >= 0.85 and col.r < 0.40 and absf(col.r - col.g) < 0.05:
			return Color(0.13, 0.14, 0.15)  # Deep vulcanized tire rubber
		if is_chassis and sm.roughness <= 0.20:
			return Color(0.14, 0.23, 0.29)  # Armored tinted windscreen glass
		if sm.metallic >= 0.45:
			return Color(0.34, 0.37, 0.39)  # Gunmetal hydraulic steel
		if col.r > 0.72 and col.g < 0.55:
			return Color(0.76, 0.22, 0.18)  # Matte warning red nose cap
		if col.r > 0.78 and col.g > 0.70 and col.b < 0.50:
			return Color(0.82, 0.68, 0.22)  # Matte hazard gold band
		return Color(col.r * 0.76, col.g * 0.78, col.b * 0.74)
	return col


func _append_glb_mesh_to_st(st: SurfaceTool, src_mesh: Mesh, is_chassis: bool) -> void:
	for si: int in range(src_mesh.get_surface_count()):
		var arrs: Array = src_mesh.surface_get_arrays(si)
		if arrs.size() < Mesh.ARRAY_MAX:
			continue
		var verts_v: Variant = arrs[Mesh.ARRAY_VERTEX]
		if not (verts_v is PackedVector3Array):
			continue
		var verts: PackedVector3Array = verts_v as PackedVector3Array
		if verts.size() < 3:
			continue
		var nrms_v: Variant = arrs[Mesh.ARRAY_NORMAL]
		var has_nrm: bool = (nrms_v is PackedVector3Array) and (nrms_v as PackedVector3Array).size() == verts.size()
		var nrms: PackedVector3Array = (nrms_v as PackedVector3Array) if has_nrm else PackedVector3Array()
		var idxs_v: Variant = arrs[Mesh.ARRAY_INDEX]
		var has_idx: bool = (idxs_v is PackedInt32Array) and not (idxs_v as PackedInt32Array).is_empty()
		var idxs: PackedInt32Array = (idxs_v as PackedInt32Array) if has_idx else PackedInt32Array()

		var base_col: Color = _calibrate_glb_surface_color(src_mesh.surface_get_material(si), is_chassis)
		if has_idx:
			var icount: int = idxs.size()
			var t: int = 0
			while t + 2 < icount:
				for k: int in range(3):
					var vi: int = idxs[t + k]
					var vp: Vector3 = verts[vi]
					var ao: float = clampf(0.76 + vp.y * 0.14, 0.76, 1.0) if is_chassis else 1.0
					st.set_color(Color(base_col.r * ao, base_col.g * ao, base_col.b * ao))
					st.set_normal(nrms[vi] if has_nrm else Vector3.UP)
					st.add_vertex(vp)
				t += 3
		else:
			var t: int = 0
			while t + 2 < verts.size():
				for k: int in range(3):
					var vi: int = t + k
					var vp: Vector3 = verts[vi]
					var ao: float = clampf(0.76 + vp.y * 0.14, 0.76, 1.0) if is_chassis else 1.0
					st.set_color(Color(base_col.r * ao, base_col.g * ao, base_col.b * ao))
					st.set_normal(nrms[vi] if has_nrm else Vector3.UP)
					st.add_vertex(vp)
				t += 3


func _build_cached_s400_meshes() -> void:
	var st_ch := SurfaceTool.new()
	st_ch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)

	var loaded_glb: bool = false
	if ResourceLoader.exists("res://assets/models/S400_TEL.glb"):
		var packed := load("res://assets/models/S400_TEL.glb") as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				var ch_mi := _find_node_by_name(inst, "S400_Chassis") as MeshInstance3D
				var cr_mi := _find_node_by_name(inst, "LauncherCradle") as MeshInstance3D
				if ch_mi != null and ch_mi.mesh != null and cr_mi != null and cr_mi.mesh != null:
					_append_glb_mesh_to_st(st_ch, ch_mi.mesh, true)
					_append_glb_mesh_to_st(st_cr, cr_mi.mesh, false)
					_cached_s400_cradle_pivot = cr_mi.position
					loaded_glb = true
				inst.free()

	if not loaded_glb:
		_append_s400_procedural_fallback_to_st(st_ch, st_cr)
		_cached_s400_cradle_pivot = Vector3(0.0, 1.88, 4.65)

	# Enhance S-400 Chassis: 4 extended grounded hydraulic leveling outrigger jacks, side ladder & control cabinet!
	_append_tel_outriggers(st_ch, -2.15, 4.40, 1.48, 2.52)
	var c_steel := Color(0.28, 0.31, 0.33)
	var c_olive_dk := Color(0.25, 0.30, 0.22)
	var c_hazard := Color(0.80, 0.64, 0.16)
	var c_red := Color(0.76, 0.20, 0.16)
	# Right-side steel access ladder & deck handrail
	for lz: float in [-1.52, -0.82]:
		_st_box(st_ch, Vector3(1.58, 1.25, lz), Vector3(0.06, 1.65, 0.06), c_steel)
	for rung_i: int in range(5):
		var ry: float = 0.56 + float(rung_i) * 0.32
		_st_box(st_ch, Vector3(1.60, ry, -1.17), Vector3(0.05, 0.04, 0.72), c_steel)
	# Left-side hydraulic launch-control cabinet box w/ recessed gauge bezel & red stop switch
	_st_box(st_ch, Vector3(-1.58, 1.68, -1.15), Vector3(0.32, 0.78, 0.92), c_olive_dk)
	_st_box(st_ch, Vector3(-1.75, 1.76, -1.15), Vector3(0.04, 0.38, 0.56), Color(0.14, 0.17, 0.19))
	_st_box(st_ch, Vector3(-1.76, 1.50, -1.36), Vector3(0.06, 0.10, 0.10), c_red)
	_st_box(st_ch, Vector3(-1.76, 1.50, -0.96), Vector3(0.05, 0.08, 0.24), c_hazard)

	# Enhance S-400 LauncherCradle: 3 heavy riveted steel reinforcement rib collars & rear blast flanges!
	for rz: float in [-1.45, -3.70, -5.95]:
		_st_box(st_cr, Vector3(0.0, 1.18, rz), Vector3(2.74, 0.18, 0.22), c_steel)
		_st_box(st_cr, Vector3(0.0, 2.04, rz), Vector3(2.44, 0.14, 0.20), c_steel)
		for sx: float in [-1.32, 1.32]:
			_st_box(st_cr, Vector3(sx, 1.20, rz), Vector3(0.14, 1.72, 0.22), c_olive_dk)
	# Twin heavy rear hydraulic lift trunnion brackets & canister aft blast-seal rings
	for sx: float in [-0.95, 0.95]:
		_st_box(st_cr, Vector3(sx, 0.24, -0.15), Vector3(0.24, 0.42, 0.78), c_steel)
		_st_cyl(st_cr, Vector3(sx * 0.68, 0.74, 0.22), 0.48, 0.48, 0.14, c_steel, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_cr, Vector3(sx * 0.62, 1.64, 0.22), 0.48, 0.48, 0.14, c_steel, 10, Vector3(PI * 0.5, 0.0, 0.0))

	var ch_mesh: ArrayMesh = st_ch.commit()
	ch_mesh.surface_set_material(0, _m_vc_defense)
	_cached_s400_chassis_mesh = ch_mesh

	var cr_mesh: ArrayMesh = st_cr.commit()
	cr_mesh.surface_set_material(0, _m_vc_defense)
	_cached_s400_cradle_mesh = cr_mesh


func _build_cached_bastion_meshes() -> void:
	var st_ch := SurfaceTool.new()
	st_ch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)

	var loaded_glb: bool = false
	if ResourceLoader.exists("res://assets/models/BastionP_TEL.glb"):
		var packed := load("res://assets/models/BastionP_TEL.glb") as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				var ch_mi := _find_node_by_name(inst, "BastionP_Chassis") as MeshInstance3D
				var cr_mi := _find_node_by_name(inst, "LauncherCradle") as MeshInstance3D
				if ch_mi != null and ch_mi.mesh != null and cr_mi != null and cr_mi.mesh != null:
					_append_glb_mesh_to_st(st_ch, ch_mi.mesh, true)
					_append_glb_mesh_to_st(st_cr, cr_mi.mesh, false)
					_cached_bastion_cradle_pivot = cr_mi.position
					loaded_glb = true
				inst.free()

	if not loaded_glb:
		_append_bastion_procedural_fallback_to_st(st_ch, st_cr)
		_cached_bastion_cradle_pivot = Vector3(0.0, 1.92, 4.60)

	# Enhance Bastion-P Chassis: 4 extended grounded outrigger jacks + OPEN TWIN CLAMSHELL STEALTH ROOF DOORS!
	_append_tel_outriggers(st_ch, -2.05, 4.55, 1.48, 2.52)
	var c_olive := Color(0.30, 0.36, 0.28)
	var c_olive_dk := Color(0.22, 0.27, 0.21)
	var c_steel := Color(0.28, 0.31, 0.34)
	var c_band := Color(0.76, 0.64, 0.20)
	# Iconic K-340P split clamshell stealth roof doors swung outward 112 deg flanking launch bay (central slot 100% clear!)
	for sx: float in [-1.0, 1.0]:
		var hinge_x: float = sx * 1.48
		var door_rot_z: float = -sx * 1.24  # Swung cleanly outward past vertical
		var door_xf := Transform3D(Basis.from_euler(Vector3(0.0, 0.0, door_rot_z)), Vector3(hinge_x, 2.78, 0.15))
		# Outer armored stealth slab + inner dark-steel reinforcing ribs
		_st_box_xf(st_ch, door_xf, Vector3(sx * 0.68, 0.06, 0.0), Vector3(1.32, 0.12, 7.65), c_olive)
		_st_box_xf(st_ch, door_xf, Vector3(sx * 0.68, -0.02, 0.0), Vector3(1.22, 0.06, 7.45), c_olive_dk)
		for rib_z: float in [-3.1, -1.55, 0.0, 1.55, 3.1]:
			_st_box_xf(st_ch, door_xf, Vector3(sx * 0.68, -0.06, rib_z), Vector3(1.18, 0.08, 0.10), c_steel)
		# Hydraulic clamshell opener rams at front & rear of bay
		for hz: float in [-3.2, 3.2]:
			_st_strut(st_ch, Vector3(sx * 1.46, 2.08, hz), Vector3(sx * 1.98, 2.56, hz), 0.045, c_steel)

	# Enhance Bastion-P LauncherCradle: visible P-800 Oniks 8.9m canister reinforcement banding & aft blast collars!
	for cx: float in [-0.62, 0.62]:
		for bz: float in [-1.25, -3.45, -5.65, -7.25]:
			_st_cyl(st_cr, Vector3(cx, 0.94, bz), 0.50, 0.50, 0.14, c_steel, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_cr, Vector3(cx, 0.94, -7.55), 0.49, 0.49, 0.12, c_band, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_cr, Vector3(cx, 0.94, 0.24), 0.51, 0.51, 0.16, c_steel, 12, Vector3(PI * 0.5, 0.0, 0.0))

	var ch_mesh: ArrayMesh = st_ch.commit()
	ch_mesh.surface_set_material(0, _m_vc_defense)
	_cached_bastion_chassis_mesh = ch_mesh

	var cr_mesh: ArrayMesh = st_cr.commit()
	cr_mesh.surface_set_material(0, _m_vc_defense)
	_cached_bastion_cradle_mesh = cr_mesh


func _append_tel_outriggers(st: SurfaceTool, z_front: float, z_rear: float, x_in: float, x_out: float) -> void:
	var c_steel := Color(0.28, 0.31, 0.33)
	var c_piston := Color(0.64, 0.68, 0.70)
	var c_olive := Color(0.26, 0.32, 0.24)
	var c_pad := Color(0.42, 0.44, 0.43)
	var c_warn := Color(0.82, 0.65, 0.16)
	var span_x: float = x_out - x_in
	var mid_x: float = (x_in + x_out) * 0.5
	for oz: float in [z_front, z_rear]:
		for sx: float in [-1.0, 1.0]:
			# Heavy square outrigger box beam extending cleanly outboard from chassis
			_st_box(st, Vector3(sx * mid_x, 1.18, oz), Vector3(span_x + 0.25, 0.34, 0.42), c_olive)
			_st_box(st, Vector3(sx * (x_out - 0.12), 1.38, oz), Vector3(0.26, 0.06, 0.44), c_warn)
			# Vertical hydraulic leveling jack barrel + gleaming piston rod
			_st_cyl(st, Vector3(sx * x_out, 0.96, oz), 0.15, 0.16, 0.92, c_steel, 8)
			_st_cyl(st, Vector3(sx * x_out, 0.34, oz), 0.09, 0.09, 0.48, c_piston, 8)
			# Heavy bolted octagonal steel/concrete leveling footpad planted squarely at y=0.00..0.16
			_st_cyl(st, Vector3(sx * x_out, 0.08, oz), 0.44, 0.50, 0.16, c_pad, 8)
			_st_box(st, Vector3(sx * x_out, 0.18, oz), Vector3(0.46, 0.06, 0.46), c_steel)


# ==============================================================================
# 6. FORTIFIED COMBAT ARCHITECTURE BUILDERS (BERMS, BUNKERS, TRENCHES, CAMO, GATES)
# ==============================================================================
func _append_trapezoidal_berm(
	st: SurfaceTool,
	site: Node3D,
	site_world_pos: Vector3,
	p0: Vector3,
	p1: Vector3,
	outward_dir: Vector3,
	height: float,
	base_w: float,
	top_w: float,
	add_barbed_wire: bool,
	add_occluder: bool
) -> void:
	var diff: Vector3 = p1 - p0
	var length: float = diff.length()
	if length < 0.8:
		return
	var tangent: Vector3 = diff / length
	var out_n: Vector3 = Vector3(outward_dir.x, 0.0, outward_dir.z).normalized()
	var in_n: Vector3 = -out_n

	var c_grass_hi := Color(0.31, 0.39, 0.21)
	var c_earth_lo := Color(0.32, 0.26, 0.18)
	var c_earth_top := Color(0.38, 0.33, 0.22)
	var c_conc := Color(0.55, 0.56, 0.54)
	var c_conc_rib := Color(0.47, 0.48, 0.47)
	var c_conc_dk := Color(0.36, 0.38, 0.37)
	var c_bag1 := Color(0.56, 0.51, 0.38)
	var c_bag2 := Color(0.50, 0.45, 0.33)
	var c_steel := Color(0.28, 0.31, 0.32)

	# Cross-section offsets: inner concrete wall steep (0.28m batter), outer grass/earth slope gentle!
	var in_bot: float = base_w * 0.34
	var in_top: float = in_bot - 0.26
	var out_top: float = top_w - in_top
	var out_bot: float = base_w - in_bot
	var mid_h: float = height * 0.44
	var out_mid: float = lerpf(out_bot, out_top, 0.44)

	var a_ib: Vector3 = p0 + in_n * in_bot
	var b_ib: Vector3 = p1 + in_n * in_bot
	var a_it: Vector3 = p0 + in_n * in_top + Vector3(0.0, height, 0.0)
	var b_it: Vector3 = p1 + in_n * in_top + Vector3(0.0, height, 0.0)

	var a_ot: Vector3 = p0 + out_n * out_top + Vector3(0.0, height, 0.0)
	var b_ot: Vector3 = p1 + out_n * out_top + Vector3(0.0, height, 0.0)
	var a_om: Vector3 = p0 + out_n * out_mid + Vector3(0.0, mid_h, 0.0)
	var b_om: Vector3 = p1 + out_n * out_mid + Vector3(0.0, mid_h, 0.0)
	var a_ob: Vector3 = p0 + out_n * out_bot
	var b_ob: Vector3 = p1 + out_n * out_bot

	# Inner precast concrete blast face
	_st_quad_outward(st, a_ib, a_it, b_it, b_ib, in_n + Vector3(0.0, 0.12, 0.0), c_conc)
	# Flat packed-earth crest
	_st_quad_outward(st, a_it, a_ot, b_ot, b_it, Vector3.UP, c_earth_top)
	# Outer 2-band earthen-to-coastal-grass slope
	_st_quad_outward(st, a_ot, a_om, b_om, b_ot, out_n + Vector3(0.0, 0.65, 0.0), c_grass_hi)
	_st_quad_outward(st, a_om, a_ob, b_ob, b_om, out_n + Vector3(0.0, 0.65, 0.0), c_earth_lo)
	# Solid end retaining faces (concrete wing end-caps)
	_st_quad_outward(st, a_ob, a_om, a_it, a_ib, -tangent, c_conc_rib)
	_st_tri_outward(st, a_om, a_ot, a_it, -tangent, c_earth_lo)
	_st_quad_outward(st, b_ib, b_it, b_om, b_ob, tangent, c_conc_rib)
	_st_tri_outward(st, b_it, b_ot, b_om, tangent, c_earth_lo)

	# Concrete apron toe footing beam + vertical precast anti-shrapnel ribs every 2.6m on inner blast face
	var seg_xf := _make_line_xf(p0, p1, out_n)
	_st_box_xf(st, seg_xf, Vector3(0.0, 0.14, -(in_bot + 0.12)), Vector3(length, 0.28, 0.28), c_conc_dk)
	_st_box_xf(st, seg_xf, Vector3(0.0, height - 0.10, -(in_top + 0.06)), Vector3(length, 0.20, 0.16), c_conc_dk)
	var rib_count: int = maxi(int(floor(length / 2.6)), 2)
	for ri: int in range(rib_count + 1):
		var rx: float = lerpf(-length * 0.5 + 0.35, length * 0.5 - 0.35, float(ri) / float(rib_count))
		_st_box_xf(st, seg_xf, Vector3(rx, height * 0.5, -(in_top + 0.18)), Vector3(0.24, height - 0.16, 0.26), c_conc_rib)

	# 2 staggered courses of fighting sandbags crowning the inner crest
	var bag_len: float = 0.86
	var bag_n: int = maxi(int(floor((length - 0.4) / bag_len)), 2)
	for row_i: int in range(2):
		var ry: float = height + 0.11 + float(row_i) * 0.20
		var rz: float = -(in_top - 0.22) + (0.04 if row_i == 1 else 0.0)
		var stag: float = 0.36 if row_i == 1 else 0.0
		for bi: int in range(bag_n):
			var bx: float = -length * 0.5 + 0.55 + float(bi) * bag_len + stag
			if bx > length * 0.5 - 0.45:
				continue
			var bcol: Color = c_bag1 if ((bi + row_i) % 2 == 0) else c_bag2
			_st_sandbag_xf(st, seg_xf, Vector3(bx, ry, rz), 0.78, 0.21, 0.40, bcol)

	# Angled barbed-wire perimeter stakes + 3 taut wire strands along outer crest edge
	if add_barbed_wire and length >= 3.2:
		var stake_count: int = maxi(int(floor(length / 3.4)), 2)
		var wire_z_base: float = out_top - 0.08
		var prev_w1 := Vector3.ZERO
		var prev_w2 := Vector3.ZERO
		var prev_w3 := Vector3.ZERO
		for si: int in range(stake_count + 1):
			var sx_pos: float = lerpf(-length * 0.5 + 0.5, length * 0.5 - 0.5, float(si) / float(stake_count))
			var s_base: Vector3 = seg_xf * Vector3(sx_pos, height - 0.05, wire_z_base)
			var s_mid: Vector3 = seg_xf * Vector3(sx_pos, height + 0.52, wire_z_base + 0.05)
			var s_tip: Vector3 = seg_xf * Vector3(sx_pos, height + 1.05, wire_z_base + 0.48)
			_st_strut(st, s_base, s_mid, 0.032, c_steel)
			_st_strut(st, s_mid, s_tip, 0.028, c_steel)
			var w1: Vector3 = s_mid.lerp(s_tip, 0.25)
			var w2: Vector3 = s_mid.lerp(s_tip, 0.62)
			var w3: Vector3 = s_mid.lerp(s_tip, 0.96)
			if si > 0:
				_st_strut(st, prev_w1, w1, 0.011, c_steel)
				_st_strut(st, prev_w2, w2, 0.011, c_steel)
				_st_strut(st, prev_w3, w3, 0.011, c_steel)
			prev_w1 = w1
			prev_w2 = w2
			prev_w3 = w3

	# Solid StaticBody3D collider aligned with berm
	var col_body := StaticBody3D.new()
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	var mid_center: Vector3 = (p0 + p1) * 0.5 + out_n * ((out_bot - in_bot) * 0.25) + Vector3(0.0, height * 0.5, 0.0)
	col_body.transform = Transform3D(seg_xf.basis, mid_center)
	var col_sh := CollisionShape3D.new()
	var box_sh := BoxShape3D.new()
	box_sh.size = Vector3(length, height + 0.4, base_w * 0.78)
	col_sh.shape = box_sh
	col_body.add_child(col_sh)
	site.add_child(col_body)

	if add_occluder:
		var w_min := Vector3(INF, INF, INF)
		var w_max := Vector3(-INF, -INF, -INF)
		for cp: Vector3 in [a_ib, b_ib, a_ob, b_ob, a_it, b_it, a_ot, b_ot]:
			var wp: Vector3 = site_world_pos + cp
			w_min = w_min.min(wp)
			w_max = w_max.max(wp)
		occluder_boxes.append(AABB(w_min, (w_max - w_min).max(Vector3(0.5, 0.5, 0.5))))


func _append_sandbag_breastwork(
	st: SurfaceTool,
	site: Node3D,
	p0: Vector3,
	p1: Vector3,
	outward_dir: Vector3,
	height: float,
	width: float
) -> void:
	var diff: Vector3 = p1 - p0
	var length: float = diff.length()
	if length < 0.8:
		return
	var out_n: Vector3 = Vector3(outward_dir.x, 0.0, outward_dir.z).normalized()
	var seg_xf := _make_line_xf(p0, p1, out_n)
	var c_conc := Color(0.46, 0.47, 0.46)
	var c_bag1 := Color(0.56, 0.51, 0.38)
	var c_bag2 := Color(0.49, 0.44, 0.32)

	# Reinforced concrete coastal curb + 4 staggered courses of heavy sandbags (open seaward firing sightlines!)
	_st_box_xf(st, seg_xf, Vector3(0.0, 0.14, 0.0), Vector3(length, 0.28, width), c_conc)
	var bag_len: float = 0.92
	var bag_n: int = maxi(int(floor((length - 0.3) / bag_len)), 2)
	for row_i: int in range(4):
		var ry: float = 0.37 + float(row_i) * 0.21
		var stag: float = 0.42 if (row_i % 2 == 1) else 0.0
		var z_cols: Array[float] = [-0.28, 0.28]
		if row_i >= 2:
			z_cols = [0.0]
		for zc: float in z_cols:
			for bi: int in range(bag_n):
				var bx: float = -length * 0.5 + 0.50 + float(bi) * bag_len + stag
				if bx > length * 0.5 - 0.42:
					continue
				var bcol: Color = c_bag1 if ((bi + row_i) % 2 == 0) else c_bag2
				_st_sandbag_xf(st, seg_xf, Vector3(bx, ry, zc), 0.84, 0.22, 0.52, bcol)

	var col_body := StaticBody3D.new()
	col_body.collision_layer = 1
	col_body.collision_mask = 0
	col_body.transform = Transform3D(seg_xf.basis, (p0 + p1) * 0.5 + Vector3(0.0, height * 0.5, 0.0))
	var col_sh := CollisionShape3D.new()
	var box_sh := BoxShape3D.new()
	box_sh.size = Vector3(length, height, width)
	col_sh.shape = box_sh
	col_body.add_child(col_sh)
	site.add_child(col_body)


func _append_sentry_guardhouse_and_gate(
	st: SurfaceTool,
	st_sign: SurfaceTool,
	site: Node3D,
	site_world_pos: Vector3,
	booth_pos: Vector3,
	booth_yaw: float,
	boom_pos: Vector3,
	boom_yaw: float,
	sign_pos: Vector3,
	sign_yaw: float,
	is_bastion: bool
) -> void:
	var c_olive := Color(0.28, 0.34, 0.24)
	var c_cream := Color(0.76, 0.74, 0.67)
	var c_conc := Color(0.50, 0.51, 0.49)
	var c_roof := Color(0.32, 0.36, 0.31)
	var c_steel := Color(0.24, 0.27, 0.29)
	var c_glass := Color(0.14, 0.22, 0.27)
	var c_red := Color(0.78, 0.16, 0.14)
	var c_white := Color(0.86, 0.87, 0.85)
	var c_yellow := Color(0.84, 0.66, 0.16)
	var c_bag := Color(0.54, 0.49, 0.36)

	# 1. Roofed Military Sentry Guardhouse (local +Z faces outward toward incoming road)
	var bxf := Transform3D(Basis.from_euler(Vector3(0.0, booth_yaw, 0.0)), booth_pos)
	_st_box_xf(st, bxf, Vector3(0.0, 0.10, 0.0), Vector3(2.85, 0.20, 2.65), c_conc)
	_st_box_xf(st, bxf, Vector3(0.0, 1.42, 0.0), Vector3(2.45, 2.46, 2.25), c_cream)
	_st_box_xf(st, bxf, Vector3(0.0, 0.65, 0.0), Vector3(2.54, 0.92, 2.34), c_olive)
	# Sandbag blast skirt around lower front & sides of booth
	for sx: float in [-0.75, 0.0, 0.75]:
		_st_sandbag_xf(st, bxf, Vector3(sx, 0.34, 1.28), 0.72, 0.22, 0.34, c_bag)
		_st_sandbag_xf(st, bxf, Vector3(sx, 0.56, 1.28), 0.72, 0.22, 0.34, c_bag.darkened(0.08))
	# Wraparound dark tinted observation windows + steel mullions
	_st_box_xf(st, bxf, Vector3(0.0, 1.82, 1.14), Vector3(1.88, 0.82, 0.06), c_glass)
	_st_box_xf(st, bxf, Vector3(0.0, 1.82, 1.17), Vector3(0.06, 0.84, 0.04), c_steel)
	_st_box_xf(st, bxf, Vector3(1.24, 1.82, 0.0), Vector3(0.06, 0.82, 1.45), c_glass)
	_st_box_xf(st, bxf, Vector3(-1.24, 1.82, 0.0), Vector3(0.06, 0.82, 1.45), c_glass)
	# Rear steel access door
	_st_box_xf(st, bxf, Vector3(0.0, 1.18, -1.14), Vector3(0.92, 1.98, 0.08), c_steel)
	# Sloped overhanging corrugated roof + fascia + whip antenna
	var rxf := bxf * Transform3D(Basis.from_euler(Vector3(-0.14, 0.0, 0.0)), Vector3(0.0, 2.80, 0.0))
	_st_box_xf(st, rxf, Vector3(0.0, 0.0, 0.0), Vector3(3.30, 0.16, 3.10), c_roof)
	_st_box_xf(st, rxf, Vector3(0.0, -0.09, 0.0), Vector3(3.16, 0.08, 2.96), c_white)
	_st_cyl_xf(st, bxf, Vector3(-0.95, 3.65, -0.75), 0.02, 0.03, 1.65, c_steel, 6)
	_add_invisible_collider(site, booth_pos + Vector3(0.0, 1.4, 0.0), Vector3(2.8, 2.8, 2.7))

	# 2. Checkpoint Barrier Boom Pedestal + Red-White Striped Boom Raised Open at 74 deg!
	var pxf := Transform3D(Basis.from_euler(Vector3(0.0, boom_yaw, 0.0)), boom_pos)
	_st_box_xf(st, pxf, Vector3(0.0, 0.56, 0.0), Vector3(0.46, 1.12, 0.46), c_yellow)
	_st_box_xf(st, pxf, Vector3(0.0, 0.28, 0.0), Vector3(0.50, 0.18, 0.50), c_steel)
	_st_box_xf(st, pxf, Vector3(0.0, 0.84, 0.0), Vector3(0.50, 0.18, 0.50), c_steel)
	# Boom arm pitched upward 74 deg toward open sky (+74 deg around local Z -> swings cleanly out of vehicle lane!)
	var arm_xf := pxf * Transform3D(Basis.from_euler(Vector3(0.0, 0.0, deg_to_rad(74.0))), Vector3(0.0, 0.96, 0.0))
	for si: int in range(8):
		var seg_x: float = 0.25 + float(si) * 0.58
		var scol: Color = c_red if (si % 2 == 0) else c_white
		_st_box_xf(st, arm_xf, Vector3(seg_x, 0.0, 0.0), Vector3(0.58, 0.11, 0.11), scol)
	# Rear counterweight block on boom pivot
	_st_box_xf(st, arm_xf, Vector3(-0.48, 0.0, 0.0), Vector3(0.52, 0.26, 0.24), c_red)

	# 3. Framed Procedural Vietnamese Compound Signboard on Twin Olive Steel H-Posts
	#    H-posts mounted behind backing plate (Z = -0.155, front -0.085 vs quad +0.025 -> 0mm text penetration!)
	var sxf := Transform3D(Basis.from_euler(Vector3(0.0, sign_yaw, 0.0)), sign_pos)
	var sign_w: float = 4.6
	var sign_h: float = 1.95
	var sign_cy: float = 2.45
	for px: float in [-sign_w * 0.42, sign_w * 0.42]:
		_st_box_xf(st, sxf, Vector3(px, 0.16, -0.155), Vector3(0.46, 0.32, 0.46), c_conc)
		_st_box_xf(st, sxf, Vector3(px, 1.68, -0.155), Vector3(0.14, 3.36, 0.14), c_olive)
	# Solid olive steel bezel & backing plate
	_st_box_xf(st, sxf, Vector3(0.0, sign_cy, -0.04), Vector3(sign_w + 0.18, sign_h + 0.18, 0.10), c_olive)
	_st_box_xf(st, sxf, Vector3(0.0, sign_cy + sign_h * 0.5 + 0.11, 0.0), Vector3(sign_w + 0.26, 0.08, 0.18), c_yellow)
	_st_box_xf(st, sxf, Vector3(0.0, sign_cy - sign_h * 0.5 - 0.11, 0.0), Vector3(sign_w + 0.26, 0.08, 0.18), c_yellow)

	# UV-mapped front face into cross-compound 1-DC signboard atlas!
	var world_sxf := Transform3D(Basis.from_euler(Vector3(0.0, sign_yaw, 0.0)), site_world_pos + sign_pos)
	var uv_rect := Rect2(0.01, 0.51, 0.98, 0.48) if is_bastion else Rect2(0.01, 0.01, 0.98, 0.48)
	_st_uv_quad_xf(st_sign, world_sxf * Transform3D(Basis.IDENTITY, Vector3(0.0, sign_cy, 0.025)), sign_w, sign_h, uv_rect)


func _append_command_bunker_and_trench(
	st: SurfaceTool,
	site: Node3D,
	site_world_pos: Vector3,
	bunker_pos: Vector3,
	bunker_yaw: float,
	bunker_size: Vector3,
	trench_pts: Array[Vector3]
) -> void:
	var c_conc := Color(0.52, 0.53, 0.51)
	var c_conc_dk := Color(0.37, 0.39, 0.38)
	var c_grass := Color(0.30, 0.38, 0.20)
	var c_earth := Color(0.33, 0.27, 0.19)
	var c_steel := Color(0.25, 0.29, 0.32)
	var c_steel_lt := Color(0.46, 0.50, 0.52)
	var c_bag1 := Color(0.56, 0.51, 0.38)
	var c_bag2 := Color(0.49, 0.44, 0.32)
	var c_warn := Color(0.82, 0.64, 0.16)
	var c_wood := Color(0.44, 0.34, 0.23)

	var bw: float = bunker_size.x
	var bh: float = bunker_size.y
	var bd: float = bunker_size.z
	var bxf := Transform3D(Basis.from_euler(Vector3(0.0, bunker_yaw, 0.0)), bunker_pos)

	# Core reinforced concrete semi-buried bunker vault (+Z faces front blast entrance!)
	_st_box_xf(st, bxf, Vector3(0.0, bh * 0.5, 0.0), Vector3(bw * 0.72, bh, bd * 0.76), c_conc)
	_st_box_xf(st, bxf, Vector3(0.0, bh + 0.14, 0.0), Vector3(bw * 0.76, 0.28, bd * 0.80), c_conc_dk)

	# Sloped earth-and-grass protective blast embankments mounded onto Back (-Z), Left (-X), Right (+X)
	var hx_in: float = bw * 0.36
	var hz_in: float = bd * 0.38
	var hx_out: float = bw * 0.54
	var hz_out: float = bd * 0.54
	var m_top_y: float = bh - 0.18
	var fl_t: Vector3 = bxf * Vector3(-hx_in, m_top_y, hz_in)
	var fr_t: Vector3 = bxf * Vector3(hx_in, m_top_y, hz_in)
	var bl_t: Vector3 = bxf * Vector3(-hx_in, m_top_y, -hz_in)
	var br_t: Vector3 = bxf * Vector3(hx_in, m_top_y, -hz_in)
	var fl_b: Vector3 = bxf * Vector3(-hx_out, 0.0, hz_in * 0.85)
	var fr_b: Vector3 = bxf * Vector3(hx_out, 0.0, hz_in * 0.85)
	var bl_b: Vector3 = bxf * Vector3(-hx_out, 0.0, -hz_out)
	var br_b: Vector3 = bxf * Vector3(hx_out, 0.0, -hz_out)
	_st_quad_outward(st, br_t, bl_t, bl_b, br_b, bxf.basis * Vector3(0.0, 0.6, -1.0), c_grass)
	_st_quad_outward(st, bl_t, fl_t, fl_b, bl_b, bxf.basis * Vector3(-1.0, 0.6, 0.0), c_grass)
	_st_quad_outward(st, fr_t, br_t, br_b, fr_b, bxf.basis * Vector3(1.0, 0.6, 0.0), c_grass)
	# Front retaining wing-walls framing recessed blast doorway
	_st_tri_outward(st, fl_t, bxf * Vector3(-hx_in, 0.0, hz_in), fl_b, bxf.basis * Vector3(0.0, 0.0, 1.0), c_earth)
	_st_tri_outward(st, fr_t, fr_b, bxf * Vector3(hx_in, 0.0, hz_in), bxf.basis * Vector3(0.0, 0.0, 1.0), c_earth)

	# Recessed Blast Vestibule + Airtight Riveted Steel Blast Door + Handwheel Lock
	var fz: float = hz_in
	_st_box_xf(st, bxf, Vector3(-1.05, 1.28, fz + 0.36), Vector3(0.42, 2.56, 0.78), c_conc_dk)
	_st_box_xf(st, bxf, Vector3(1.05, 1.28, fz + 0.36), Vector3(0.42, 2.56, 0.78), c_conc_dk)
	_st_box_xf(st, bxf, Vector3(0.0, 2.50, fz + 0.38), Vector3(2.58, 0.34, 0.86), c_conc_dk)
	_st_box_xf(st, bxf, Vector3(0.0, 1.15, fz + 0.04), Vector3(1.42, 2.18, 0.14), c_steel)
	_st_box_xf(st, bxf, Vector3(0.0, 0.09, fz + 0.24), Vector3(1.62, 0.14, 0.36), c_warn)
	# Heavy blast-door locking dog-wheel & twin hinge lugs
	_st_cyl_xf(st, bxf, Vector3(0.28, 1.16, fz + 0.16), 0.24, 0.24, 0.08, c_steel_lt, 10, Vector3(PI * 0.5, 0.0, 0.0))
	for hy: float in [0.58, 1.72]:
		_st_box_xf(st, bxf, Vector3(-0.66, hy, fz + 0.13), Vector3(0.16, 0.22, 0.10), c_steel_lt)

	# Double-row sandbag roof reinforcement parapet on concrete roof deck
	var roof_y: float = bh + 0.38
	var rx_lim: float = bw * 0.33
	var rz_lim: float = bd * 0.34
	var nx_bags: int = maxi(int(floor((rx_lim * 2.0) / 0.85)), 3)
	for bi: int in range(nx_bags):
		var bx: float = lerpf(-rx_lim + 0.35, rx_lim - 0.35, float(bi) / float(maxi(nx_bags - 1, 1)))
		_st_sandbag_xf(st, bxf, Vector3(bx, roof_y, rz_lim), 0.78, 0.22, 0.38, c_bag1 if bi % 2 == 0 else c_bag2)
		_st_sandbag_xf(st, bxf, Vector3(bx, roof_y, -rz_lim), 0.78, 0.22, 0.38, c_bag2 if bi % 2 == 0 else c_bag1)
		_st_sandbag_xf(st, bxf, Vector3(bx, roof_y + 0.20, rz_lim), 0.74, 0.20, 0.36, c_bag2)

	# Twin Curved Gooseneck Ventilation Pipes (air-intake snorkels on roof!)
	for vx: float in [-1.15, 1.15]:
		_st_cyl_xf(st, bxf, Vector3(vx, bh + 0.72, -0.55), 0.13, 0.15, 0.96, c_steel_lt, 8)
		_st_box_xf(st, bxf, Vector3(vx, bh + 1.24, -0.32), Vector3(0.28, 0.24, 0.62), c_steel_lt)
		_st_cyl_xf(st, bxf, Vector3(vx, bh + 1.06, -0.06), 0.17, 0.13, 0.34, c_steel, 8)

	# Rooftop Tactical Comms Antenna Mast (5.2m)
	var mast_base := Vector3(0.0, bh + 0.28, -0.95)
	_st_cyl_xf(st, bxf, mast_base + Vector3(0.0, 2.55, 0.0), 0.04, 0.09, 5.1, c_steel_lt, 8)
	_st_box_xf(st, bxf, mast_base + Vector3(0.0, 4.45, 0.0), Vector3(1.65, 0.06, 0.06), c_steel_lt)
	_st_box_xf(st, bxf, mast_base + Vector3(0.0, 4.90, 0.0), Vector3(0.06, 0.06, 1.25), c_steel_lt)

	# Solid bunker collider & occluder AABB
	var col_b := StaticBody3D.new()
	col_b.collision_layer = 1
	col_b.collision_mask = 0
	col_b.transform = Transform3D(bxf.basis, bunker_pos + Vector3(0.0, bh * 0.5, 0.0))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(bw * 0.88, bh + 0.3, bd * 0.88)
	cs.shape = bs
	col_b.add_child(cs)
	site.add_child(col_b)
	var occ_ext := Vector3(maxf(bw, bd) * 0.72, bh, maxf(bw, bd) * 0.72)
	occluder_boxes.append(AABB(site_world_pos + bunker_pos - Vector3(occ_ext.x * 0.5, 0.0, occ_ext.z * 0.5), occ_ext))

	# Sandbag-Rimmed Communication Trench with Timber Duckboard Slats
	for ti: int in range(trench_pts.size() - 1):
		var tp0: Vector3 = trench_pts[ti]
		var tp1: Vector3 = trench_pts[ti + 1]
		var seg_l: float = tp0.distance_to(tp1)
		if seg_l < 0.6:
			continue
		var t_dir: Vector3 = (tp1 - tp0).normalized()
		var t_side: Vector3 = Vector3(-t_dir.z, 0.0, t_dir.x).normalized()
		var txf := _make_line_xf(tp0, tp1, t_side)
		# Weathered wooden duckboard floor walkway
		_st_box_xf(st, txf, Vector3(0.0, 0.04, 0.0), Vector3(seg_l, 0.06, 1.15), c_wood)
		# Flanking timber shoring & 3-course sandbag parapet walls (0.85m high)
		var b_count: int = maxi(int(floor(seg_l / 0.88)), 2)
		for side_s: float in [-1.0, 1.0]:
			_st_box_xf(st, txf, Vector3(0.0, 0.34, side_s * 0.64), Vector3(seg_l, 0.68, 0.08), c_wood.darkened(0.18))
			for row_j: int in range(3):
				var ry: float = 0.14 + float(row_j) * 0.22
				for bi: int in range(b_count):
					var bx: float = lerpf(-seg_l * 0.5 + 0.44, seg_l * 0.5 - 0.44, float(bi) / float(maxi(b_count - 1, 1)))
					var bcol: Color = c_bag1 if ((bi + row_j) % 2 == 0) else c_bag2
					_st_sandbag_xf(st, txf, Vector3(bx, ry, side_s * 0.88), 0.78, 0.22, 0.40, bcol)


func _append_cable_run(st: SurfaceTool, pts: Array[Vector3], with_crossing_ramps: bool) -> void:
	var c_cable := Color(0.11, 0.12, 0.13)
	var c_ramp_y := Color(0.80, 0.64, 0.14)
	var c_ramp_b := Color(0.16, 0.17, 0.18)
	for i: int in range(pts.size() - 1):
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d: Vector3 = b - a
		var l: float = d.length()
		if l < 0.25:
			continue
		var dir: Vector3 = d / l
		var side: Vector3 = Vector3(-dir.z, 0.0, dir.x).normalized()
		# Twin parallel thick armored umbilical trunks (power + fiber-optic)
		for off: float in [-0.11, 0.11]:
			_st_strut(st, a + side * off + Vector3(0.0, 0.055, 0.0), b + side * off + Vector3(0.0, 0.055, 0.0), 0.052, c_cable)
		# Drive-over yellow/black heavy rubber cable-protector ramps across open vehicle aisles
		if with_crossing_ramps and l >= 5.0:
			var cxf := _make_line_xf(a, b, side)
			_st_box_xf(st, cxf, Vector3(0.0, 0.075, 0.0), Vector3(2.4, 0.11, 0.58), c_ramp_b)
			for stripe_x: float in [-0.75, 0.0, 0.75]:
				_st_box_xf(st, cxf, Vector3(stripe_x, 0.135, 0.0), Vector3(0.32, 0.025, 0.54), c_ramp_y)


func _append_camo_gantry(
	st_frame: SurfaceTool,
	st_camo: SurfaceTool,
	site: Node3D,
	site_world_pos: Vector3,
	rect: Rect2,
	height: float,
	open_slots: Array[Rect2]
) -> void:
	var c_pipe := Color(0.27, 0.33, 0.24)
	var c_base := Color(0.24, 0.26, 0.27)
	var x0: float = rect.position.x
	var x1: float = rect.end.x
	var z0: float = rect.position.y
	var z1: float = rect.end.y

	# Determine column grid lines along X and Z (keeps clear spans while supporting pipe trusses)
	var x_lines: Array[float] = [x0]
	var nx: int = maxi(int(round((x1 - x0) / 5.5)), 2)
	for ix: int in range(1, nx):
		x_lines.append(lerpf(x0, x1, float(ix) / float(nx)))
	x_lines.append(x1)

	var z_lines: Array[float] = [z0]
	var nz: int = maxi(int(round((z1 - z0) / 4.8)), 2)
	for iz: int in range(1, nz):
		z_lines.append(lerpf(z0, z1, float(iz) / float(nz)))
	z_lines.append(z1)

	# [H8] Perimeter steel pipe posts ONLY on the 2 open-drive-through flanking sides + 4 outer corners!
	# - TEL bays (open_slots non-empty, vehicles along Z): posts strictly on West/East flanks (ix==0 or ix==last) -> North/South drive lanes 100% clear!
	# - Command/Reloader bays (vehicles along X): posts strictly on North/South flanks (iz==0 or iz==last) -> West/East vehicle front/rear 100% clear!
	var flank_along_z := (not open_slots.is_empty()) or (rect.size.y > rect.size.x)
	for ix: int in range(x_lines.size()):
		for iz: int in range(z_lines.size()):
			var place_post: bool = (ix == 0 or ix == x_lines.size() - 1) if flank_along_z else (iz == 0 or iz == z_lines.size() - 1)
			if not place_post:
				continue
			var px: float = x_lines[ix]
			var pz: float = z_lines[iz]
			# Skip interior gate/bay posts if right inside an open TEL slot
			var blocked: bool = false
			for slot: Rect2 in open_slots:
				if slot.grow(0.45).has_point(Vector2(px, pz)):
					blocked = true
					break
			if blocked:
				continue
			_st_box(st_frame, Vector3(px, 0.11, pz), Vector3(0.42, 0.08, 0.42), c_base)
			_st_cyl(st_frame, Vector3(px, height * 0.5, pz), 0.095, 0.105, height, c_pipe, 8)
			_add_invisible_collider(site, Vector3(px, height * 0.5, pz), Vector3(0.32, height, 0.32))
			# Diagonal knee braces along X & Z perimeter top chords
			if ix < x_lines.size() - 1:
				var nx_p: float = x_lines[ix + 1]
				if not _segment_hits_slot(Vector2(px, pz), Vector2(nx_p, pz), open_slots):
					_st_strut(st_frame, Vector3(px, height - 1.05, pz), Vector3(px + 1.05, height, pz), 0.042, c_pipe)
			if iz < z_lines.size() - 1:
				var nz_p: float = z_lines[iz + 1]
				if not _segment_hits_slot(Vector2(px, pz), Vector2(px, nz_p), open_slots):
					_st_strut(st_frame, Vector3(px, height - 1.05, pz), Vector3(px, height, pz + 1.05), 0.042, c_pipe)

	# Overhead top truss girders & cross-braced purlins (strictly skipping open TEL vertical launch slots!)
	for iz: int in range(z_lines.size()):
		var pz: float = z_lines[iz]
		for ix: int in range(x_lines.size() - 1):
			var xa: float = x_lines[ix]
			var xb: float = x_lines[ix + 1]
			if not _segment_hits_slot(Vector2(xa, pz), Vector2(xb, pz), open_slots):
				_st_strut(st_frame, Vector3(xa, height, pz), Vector3(xb, height, pz), 0.065, c_pipe)
				if iz == 0 or iz == z_lines.size() - 1:
					_st_strut(st_frame, Vector3(xa, height - 0.42, pz), Vector3(xb, height - 0.42, pz), 0.045, c_pipe)
					_st_strut(st_frame, Vector3(xa, height - 0.42, pz), Vector3(xb, height, pz), 0.032, c_pipe)

	for ix: int in range(x_lines.size()):
		var px: float = x_lines[ix]
		for iz: int in range(z_lines.size() - 1):
			var za: float = z_lines[iz]
			var zb: float = z_lines[iz + 1]
			if not _segment_hits_slot(Vector2(px, za), Vector2(px, zb), open_slots):
				_st_strut(st_frame, Vector3(px, height, za), Vector3(px, height, zb), 0.065, c_pipe)

	# Naturally sagged faceted camouflage netting panels (UV-mapped into cross-compound 1-DC camo mesh!)
	var cell_step: float = 2.4
	var cols: int = maxi(int(round((x1 - x0) / cell_step)), 2)
	var rows: int = maxi(int(round((z1 - z0) / cell_step)), 2)
	for ix: int in range(cols):
		var cx0: float = lerpf(x0, x1, float(ix) / float(cols))
		var cx1: float = lerpf(x0, x1, float(ix + 1) / float(cols))
		for iz: int in range(rows):
			var cz0: float = lerpf(z0, z1, float(iz) / float(rows))
			var cz1: float = lerpf(z0, z1, float(iz + 1) / float(rows))
			var cell_rect := Rect2(cx0, cz0, cx1 - cx0, cz1 - cz0)
			var skip: bool = false
			for slot: Rect2 in open_slots:
				if slot.intersects(cell_rect):
					skip = true
					break
			if skip:
				continue
			# 2x2 sub-grid per cell with parabolic fabric droop in center!
			var cmx: float = (cx0 + cx1) * 0.5
			var cmz: float = (cz0 + cz1) * 0.5
			var sag: float = 0.34
			var ys: float = height + 0.04
			var p00 := site_world_pos + Vector3(cx0, ys, cz0)
			var p10 := site_world_pos + Vector3(cmx, ys - sag * 0.55, cz0)
			var p20 := site_world_pos + Vector3(cx1, ys, cz0)
			var p01 := site_world_pos + Vector3(cx0, ys - sag * 0.55, cmz)
			var p11 := site_world_pos + Vector3(cmx, ys - sag, cmz)
			var p21 := site_world_pos + Vector3(cx1, ys - sag * 0.55, cmz)
			var p02 := site_world_pos + Vector3(cx0, ys, cz1)
			var p12 := site_world_pos + Vector3(cmx, ys - sag * 0.55, cz1)
			var p22 := site_world_pos + Vector3(cx1, ys, cz1)
			var uv_s: float = 0.28
			_st_camo_quad(st_camo, p00, p20, p21, p01, p10, p11, uv_s)
			_st_camo_quad(st_camo, p01, p21, p22, p02, p11, p12, uv_s)

			# Scalloped draped side valances along outer perimeter eaves (0.95m hang)
			if iz == 0:
				_st_uv_quad(
					st_camo,
					p00, p20, p20 + Vector3(0.0, -0.92, -0.22), p00 + Vector3(0.0, -0.92, -0.22),
					Vector2(cx0 * uv_s, 0.0), Vector2(cx1 * uv_s, 0.0), Vector2(cx1 * uv_s, 0.42), Vector2(cx0 * uv_s, 0.42)
				)
			if ix == 0:
				_st_uv_quad(
					st_camo,
					p02, p00, p00 + Vector3(-0.22, -0.92, 0.0), p02 + Vector3(-0.22, -0.92, 0.0),
					Vector2(cz1 * uv_s, 0.0), Vector2(cz0 * uv_s, 0.0), Vector2(cz0 * uv_s, 0.42), Vector2(cz1 * uv_s, 0.42)
				)
			if ix == cols - 1:
				_st_uv_quad(
					st_camo,
					p20, p22, p22 + Vector3(0.22, -0.92, 0.0), p20 + Vector3(0.22, -0.92, 0.0),
					Vector2(cz0 * uv_s, 0.0), Vector2(cz1 * uv_s, 0.0), Vector2(cz1 * uv_s, 0.42), Vector2(cz0 * uv_s, 0.42)
				)


func _segment_hits_slot(a: Vector2, b: Vector2, slots: Array[Rect2]) -> bool:
	var seg_r := Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), Vector2(absf(b.x - a.x) + 0.02, absf(b.y - a.y) + 0.02))
	for slot: Rect2 in slots:
		if slot.intersects(seg_r):
			return true
	return false


func _st_camo_quad(
	st: SurfaceTool,
	pa: Vector3,
	pb: Vector3,
	pc: Vector3,
	pd: Vector3,
	pm_top: Vector3,
	pm_bot: Vector3,
	uv_s: float
) -> void:
	_st_uv_quad(
		st, pa, pm_top, pm_bot, pd,
		Vector2(pa.x * uv_s, pa.z * uv_s), Vector2(pm_top.x * uv_s, pm_top.z * uv_s),
		Vector2(pm_bot.x * uv_s, pm_bot.z * uv_s), Vector2(pd.x * uv_s, pd.z * uv_s)
	)
	_st_uv_quad(
		st, pm_top, pb, pc, pm_bot,
		Vector2(pm_top.x * uv_s, pm_top.z * uv_s), Vector2(pb.x * uv_s, pb.z * uv_s),
		Vector2(pc.x * uv_s, pc.z * uv_s), Vector2(pm_bot.x * uv_s, pm_bot.z * uv_s)
	)


# ==============================================================================
# 7. ULTRA-DETAILED MILITARY SUPPORT HARDWARE (MZKT 8x8, RADARS, 55K6E, K-342P)
# ==============================================================================
func _append_mzkt_8x8_chassis(st: SurfaceTool, xf: Transform3D, length: float, width: float) -> void:
	var c_olive := Color(0.31, 0.37, 0.27)
	var c_olive_dk := Color(0.22, 0.27, 0.20)
	var c_steel := Color(0.26, 0.29, 0.31)
	var c_rubber := Color(0.13, 0.14, 0.15)
	var c_hub := Color(0.30, 0.34, 0.26)
	var c_glass := Color(0.14, 0.23, 0.29)
	var c_lamp := Color(0.84, 0.82, 0.72)

	var hl: float = length * 0.5
	var hw: float = width * 0.5

	# Heavy steel longitudinal chassis rail frame + underbody armor skid plate
	_st_box_xf(st, xf, Vector3(0.0, 1.24, 0.15), Vector3(width * 0.88, 0.52, length * 0.94), c_olive_dk)
	_st_box_xf(st, xf, Vector3(0.0, 1.02, -hl + 0.18), Vector3(width + 0.12, 0.34, 0.36), c_steel)
	# Twin front headlights & tow shackles on heavy steel bumper
	for sx: float in [-1.0, 1.0]:
		_st_box_xf(st, xf, Vector3(sx * (hw - 0.30), 1.12, -hl - 0.01), Vector3(0.24, 0.16, 0.06), c_lamp)
		_st_box_xf(st, xf, Vector3(sx * 0.56, 0.98, -hl - 0.04), Vector3(0.12, 0.16, 0.14), c_steel)

	# Sloped MZKT Armored Split-Cab (iconic wide low-profile twin-windscreen heavy military cab!)
	var cab_z: float = -hl + 1.48
	_st_box_xf(st, xf, Vector3(0.0, 2.02, cab_z + 0.15), Vector3(width, 1.28, 2.35), c_olive)
	# Sloped front nose hood / radiator grille
	var nose_xf := xf * Transform3D(Basis.from_euler(Vector3(0.34, 0.0, 0.0)), Vector3(0.0, 1.62, cab_z - 1.10))
	_st_box_xf(st, nose_xf, Vector3(0.0, 0.0, 0.0), Vector3(width * 0.96, 0.78, 0.42), c_olive_dk)
	# Dual recessed armored windscreens + steel protective mesh guard bars!
	for sx: float in [-0.66, 0.66]:
		_st_box_xf(st, xf, Vector3(sx, 2.26, cab_z - 1.04), Vector3(1.02, 0.58, 0.08), c_glass)
		for g_bar: float in [-0.18, 0.0, 0.18]:
			_st_box_xf(st, xf, Vector3(sx, 2.26 + g_bar, cab_z - 1.09), Vector3(1.06, 0.025, 0.03), c_steel)
		_st_box_xf(st, xf, Vector3(sx, 2.26, cab_z - 1.09), Vector3(0.03, 0.60, 0.03), c_steel)
		# Side wing mirrors & cab doors
		_st_box_xf(st, xf, Vector3(sx * (hw + 0.18) / 0.66, 2.28, cab_z - 0.55), Vector3(0.08, 0.36, 0.16), c_steel)
		_st_box_xf(st, xf, Vector3(sx * (hw + 0.02) / 0.66, 2.26, cab_z + 0.10), Vector3(0.04, 0.50, 0.78), c_glass)
	# Armored roof hatch & brush guard rail
	_st_box_xf(st, xf, Vector3(-0.55, 2.70, cab_z + 0.25), Vector3(0.62, 0.10, 0.62), c_olive_dk)
	_st_box_xf(st, xf, Vector3(0.55, 2.70, cab_z + 0.25), Vector3(0.62, 0.10, 0.62), c_olive_dk)

	# 8 Deep-Tread Heavy Off-Road Wheels w/ Hubcaps & Angled Armored Wheel Arches / Fenders!
	var axles: Array[float] = [-hl + 1.55, -hl + 3.45, hl - 3.25, hl - 1.35]
	for wz: float in axles:
		for sx: float in [-1.0, 1.0]:
			var wx: float = sx * (hw - 0.08)
			_st_cyl_xf(st, xf, Vector3(wx, 0.68, wz), 0.68, 0.68, 0.52, c_rubber, 12, Vector3(0.0, 0.0, PI * 0.5))
			_st_cyl_xf(st, xf, Vector3(wx + sx * 0.14, 0.68, wz), 0.34, 0.34, 0.28, c_hub, 10, Vector3(0.0, 0.0, PI * 0.5))
			_st_cyl_xf(st, xf, Vector3(wx + sx * 0.24, 0.68, wz), 0.14, 0.14, 0.12, c_steel, 8, Vector3(0.0, 0.0, PI * 0.5))
			# Raised armored wheel arch fender over each wheel
			_st_box_xf(st, xf, Vector3(wx, 1.48, wz), Vector3(0.56, 0.08, 1.48), c_olive_dk)

	# Twin Cylindrical Side Diesel Fuel Tanks + Air Reservoirs slung between axles 2 and 3
	var tank_z: float = (axles[1] + axles[2]) * 0.5
	for sx: float in [-1.0, 1.0]:
		_st_cyl_xf(st, xf, Vector3(sx * (hw - 0.12), 1.06, tank_z), 0.30, 0.30, 1.45, c_olive_dk, 10, Vector3(PI * 0.5, 0.0, 0.0))
		_st_box_xf(st, xf, Vector3(sx * (hw - 0.12), 1.06, tank_z - 0.42), Vector3(0.64, 0.64, 0.06), c_steel)
		_st_box_xf(st, xf, Vector3(sx * (hw - 0.12), 1.06, tank_z + 0.42), Vector3(0.64, 0.64, 0.06), c_steel)

	# Rear steel climb ladder on back of chassis
	for lx: float in [-0.26, 0.26]:
		_st_box_xf(st, xf, Vector3(lx, 1.75, hl - 0.02), Vector3(0.05, 2.25, 0.05), c_steel)
	for ri: int in range(6):
		_st_box_xf(st, xf, Vector3(0.0, 0.85 + float(ri) * 0.34, hl), Vector3(0.54, 0.04, 0.05), c_steel)


func _build_91n6e_bigbird_unit(site: Node3D, st: SurfaceTool, pos: Vector3, yaw_rad: float) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), pos)
	var c_olive := Color(0.32, 0.38, 0.28)
	var c_olive_dk := Color(0.24, 0.29, 0.21)
	var c_steel := Color(0.28, 0.31, 0.34)
	var c_grille := Color(0.15, 0.17, 0.18)

	_append_mzkt_8x8_chassis(st, xf, 10.6, 2.95)
	# Heavy radar power-generator & transceiver equipment shelter + side cooling louvers + exhaust muffler
	_st_box_xf(st, xf, Vector3(0.0, 2.38, 1.25), Vector3(2.86, 1.78, 6.20), c_olive)
	_st_box_xf(st, xf, Vector3(0.0, 3.30, 1.25), Vector3(2.74, 0.12, 6.05), c_olive_dk)
	for sx: float in [-1.45, 1.45]:
		_st_box_xf(st, xf, Vector3(sx, 2.48, -0.55), Vector3(0.06, 0.74, 1.65), c_grille)
		_st_box_xf(st, xf, Vector3(sx, 2.48, 2.65), Vector3(0.06, 0.74, 1.45), c_grille)
	# Heavy hydraulic turntable mast pedestal supporting the 5.6m x 2.6m spinning phased array
	_st_cyl_xf(st, xf, Vector3(0.0, 3.85, 1.40), 0.78, 0.98, 1.15, c_olive_dk, 12)
	_st_cyl_xf(st, xf, Vector3(0.0, 4.60, 1.40), 0.56, 0.68, 0.52, c_steel, 12)
	# 4 grounded stabilizer jacks planted beneath shelter
	for jz: float in [-1.6, 4.2]:
		for sx: float in [-1.65, 1.65]:
			_st_cyl_xf(st, xf, Vector3(sx, 0.58, jz), 0.11, 0.12, 1.16, c_steel, 8)
			_st_cyl_xf(st, xf, Vector3(sx, 0.06, jz), 0.32, 0.36, 0.12, Color(0.42, 0.44, 0.43), 8)

	# Rotating 91N6E Big Bird Phased-Array Billboard Head (cached 1-DC textured ArrayMesh!)
	var pivot := Node3D.new()
	pivot.name = "Radar91N6EPivot"
	pivot.set_meta("no_batch", true)
	pivot.position = xf * Vector3(0.0, 6.05, 1.40)
	pivot.rotation.y = yaw_rad
	site.add_child(pivot)

	var head_mi := MeshInstance3D.new()
	head_mi.name = "BigBirdHead"
	head_mi.mesh = _cached_bigbird_head_mesh
	head_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_mi.set_meta("no_batch", true)
	pivot.add_child(head_mi)

	_radars.append(pivot)
	_radar_speeds.append(1.15)
	_add_invisible_collider(site, pos + Vector3(0.0, 1.9, 0.0), Vector3(3.6, 3.8, 10.8))


func _build_92n6e_gravestone_unit(site: Node3D, st: SurfaceTool, pos: Vector3, yaw_rad: float, phase_offset: float) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), pos)
	var c_olive := Color(0.31, 0.37, 0.27)
	var c_olive_dk := Color(0.23, 0.28, 0.20)
	var c_steel := Color(0.28, 0.32, 0.34)
	var c_grille := Color(0.15, 0.17, 0.18)

	_append_mzkt_8x8_chassis(st, xf, 9.8, 2.90)
	# Engagement fire-control electronics shelter + cooling grilles
	_st_box_xf(st, xf, Vector3(0.0, 2.38, 1.15), Vector3(2.80, 1.72, 5.45), c_olive)
	for sx: float in [-1.42, 1.42]:
		_st_box_xf(st, xf, Vector3(sx, 2.42, 0.65), Vector3(0.06, 0.72, 1.85), c_grille)
	# Elevated heavy hydraulic engagement mast column (reaches y = 4.95m!)
	_st_box_xf(st, xf, Vector3(0.0, 3.55, 1.55), Vector3(1.55, 0.72, 1.75), c_olive_dk)
	_st_cyl_xf(st, xf, Vector3(0.0, 4.42, 1.55), 0.42, 0.56, 1.35, c_steel, 12)
	for jz: float in [-1.5, 3.9]:
		for sx: float in [-1.62, 1.62]:
			_st_cyl_xf(st, xf, Vector3(sx, 0.58, jz), 0.11, 0.12, 1.16, c_steel, 8)
			_st_cyl_xf(st, xf, Vector3(sx, 0.06, jz), 0.30, 0.34, 0.12, Color(0.42, 0.44, 0.43), 8)

	# Oscillating 92N6E Grave Stone Angled X-Band Phased-Array Dish + Tripod Feed Horn!
	var pivot := Node3D.new()
	pivot.name = "Radar92N6EPivot"
	pivot.set_meta("no_batch", true)
	pivot.position = xf * Vector3(0.0, 5.85, 1.55)
	pivot.rotation.y = yaw_rad
	site.add_child(pivot)

	var head_mi := MeshInstance3D.new()
	head_mi.name = "GraveStoneHead"
	head_mi.mesh = _cached_gravestone_head_mesh
	head_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_mi.set_meta("no_batch", true)
	pivot.add_child(head_mi)

	_osc_radars.append(pivot)
	_osc_base_yaws.append(yaw_rad)
	_osc_phases.append(phase_offset)
	_osc_speeds.append(0.72)
	_add_invisible_collider(site, pos + Vector3(0.0, 1.9, 0.0), Vector3(3.6, 3.8, 10.0))


func _append_55k6e_command_truck(
	st: SurfaceTool,
	st_lamps: SurfaceTool,
	st_beacons: SurfaceTool,
	site: Node3D,
	site_world_pos: Vector3,
	pos: Vector3,
	yaw_rad: float
) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), pos)
	var c_olive := Color(0.30, 0.36, 0.26)
	var c_olive_dk := Color(0.22, 0.27, 0.20)
	var c_steel := Color(0.28, 0.31, 0.33)
	var c_steel_lt := Color(0.48, 0.51, 0.54)
	var c_rubber := Color(0.13, 0.14, 0.15)
	var c_glass := Color(0.14, 0.24, 0.30)
	var c_ac := Color(0.68, 0.70, 0.68)
	var c_grille := Color(0.15, 0.17, 0.19)

	# Heavy 6x6/8x8 Armored Military Command Truck Chassis + Cab
	_st_box_xf(st, xf, Vector3(0.0, 1.18, 0.0), Vector3(2.65, 0.48, 8.8), c_olive_dk)
	_st_box_xf(st, xf, Vector3(0.0, 2.18, -3.05), Vector3(2.62, 1.56, 2.35), c_olive)
	_st_box_xf(st, xf, Vector3(0.0, 2.32, -4.24), Vector3(2.15, 0.62, 0.06), c_glass)
	_st_box_xf(st, xf, Vector3(0.0, 1.62, -4.24), Vector3(1.85, 0.48, 0.08), c_grille)
	for wz: float in [-3.1, 0.85, 2.45, 3.85]:
		for sx: float in [-1.28, 1.28]:
			_st_cyl_xf(st, xf, Vector3(sx, 0.60, wz), 0.60, 0.60, 0.46, c_rubber, 10, Vector3(0.0, 0.0, PI * 0.5))
			_st_cyl_xf(st, xf, Vector3(sx + signf(sx) * 0.12, 0.60, wz), 0.30, 0.30, 0.26, c_olive_dk, 8, Vector3(0.0, 0.0, PI * 0.5))

	# High-Roof Armored C2 Shelter Cabin (5.6m long) w/ beveled roof, tactical shuttered side window & cable junction box
	_st_box_xf(st, xf, Vector3(0.0, 2.68, 1.35), Vector3(2.74, 2.34, 5.65), c_olive)
	_st_box_xf(st, xf, Vector3(0.0, 3.92, 1.35), Vector3(2.58, 0.16, 5.45), c_olive_dk)
	for sx: float in [-1.39, 1.39]:
		_st_box_xf(st, xf, Vector3(sx, 2.86, 1.15), Vector3(0.06, 0.64, 1.55), c_glass)
		_st_box_xf(st, xf, Vector3(sx, 3.24, 1.15), Vector3(0.14, 0.08, 1.68), c_olive_dk)
	# Rear entry door + fold-down steel steps & side handrails!
	_st_box_xf(st, xf, Vector3(0.0, 2.52, 4.20), Vector3(0.92, 1.84, 0.08), c_steel)
	for step_i: int in range(4):
		var sy: float = 0.34 + float(step_i) * 0.34
		var sz: float = 5.10 - float(step_i) * 0.24
		_st_box_xf(st, xf, Vector3(0.0, sy, sz), Vector3(0.96, 0.06, 0.24), c_steel_lt)
	for sx: float in [-0.48, 0.48]:
		_st_strut(st, xf * Vector3(sx, 0.22, 5.20), xf * Vector3(sx, 1.52, 4.22), 0.032, c_steel)
		_st_strut(st, xf * Vector3(sx, 1.05, 5.20), xf * Vector3(sx, 2.30, 4.22), 0.028, c_steel_lt)

	# Twin Rooftop Military AC Condenser Units
	for az: float in [-0.45, 0.95]:
		_st_box_xf(st, xf, Vector3(-0.32, 4.28, az), Vector3(1.15, 0.56, 0.92), c_ac)
		_st_box_xf(st, xf, Vector3(-0.32, 4.28, az + 0.47), Vector3(0.86, 0.38, 0.04), c_grille)

	# 8.0m Tapered Steel Lattice Comms Mast mounted on rear shelter roof (reaches y = 11.8m!)
	var mx: float = 0.85
	var mz: float = 3.25
	var m_bot: float = 3.92
	var m_top: float = 11.85
	var stages: int = 7
	for si: int in range(stages):
		var t0: float = float(si) / float(stages)
		var t1: float = float(si + 1) / float(stages)
		var y0: float = lerpf(m_bot, m_top, t0)
		var y1: float = lerpf(m_bot, m_top, t1)
		var r0: float = lerpf(0.32, 0.11, t0)
		var r1: float = lerpf(0.32, 0.11, t1)
		var c0: Array[Vector3] = [
			xf * Vector3(mx - r0, y0, mz - r0), xf * Vector3(mx + r0, y0, mz - r0),
			xf * Vector3(mx + r0, y0, mz + r0), xf * Vector3(mx - r0, y0, mz + r0),
		]
		var c1: Array[Vector3] = [
			xf * Vector3(mx - r1, y1, mz - r1), xf * Vector3(mx + r1, y1, mz - r1),
			xf * Vector3(mx + r1, y1, mz + r1), xf * Vector3(mx - r1, y1, mz + r1),
		]
		for k: int in range(4):
			var kn: int = (k + 1) % 4
			_st_strut(st, c0[k], c1[k], 0.028, c_steel_lt)
			_st_strut(st, c1[k], c1[kn], 0.020, c_steel_lt)
			_st_strut(st, c0[k], c1[kn], 0.016, c_steel)
	# Cross-arm UHF dipoles & microwave telemetry dish atop 8m comms mast
	_st_box_xf(st, xf, Vector3(mx, 10.75, mz), Vector3(2.10, 0.06, 0.06), c_steel_lt)
	_st_box_xf(st, xf, Vector3(mx, 11.40, mz), Vector3(0.06, 0.06, 1.65), c_steel_lt)
	_st_cyl_xf(st, xf, Vector3(mx, 9.65, mz - 0.34), 0.42, 0.14, 0.22, Color(0.82, 0.84, 0.82), 10, Vector3(PI * 0.5, 0.0, 0.0))

	# Emissive Green/Red Combat Readiness Indicator Beacon on shelter corner + Mast Red Warning Beacon (0 dynamic lights!)
	var world_xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), site_world_pos + pos)
	_st_sphere(st_lamps, world_xf * Vector3(-1.12, 4.22, 3.85), 0.18, Color.WHITE, 8, 5)
	_st_sphere(st_beacons, world_xf * Vector3(mx, m_top + 0.16, mz), 0.18, Color.WHITE, 8, 5)

	var col_b := StaticBody3D.new()
	col_b.collision_layer = 1
	col_b.collision_mask = 0
	col_b.transform = Transform3D(xf.basis, pos + Vector3(0.0, 1.9, 0.0))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.1, 3.8, 9.2)
	cs.shape = bs
	col_b.add_child(cs)
	site.add_child(col_b)


func _append_generator_trailer(st: SurfaceTool, site: Node3D, pos: Vector3, yaw_rad: float) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), pos)
	var c_olive := Color(0.28, 0.34, 0.24)
	var c_olive_dk := Color(0.21, 0.26, 0.19)
	var c_steel := Color(0.26, 0.29, 0.31)
	var c_rubber := Color(0.13, 0.14, 0.15)
	var c_grille := Color(0.14, 0.16, 0.18)
	var c_wood := Color(0.48, 0.37, 0.24)
	var c_cable := Color(0.11, 0.12, 0.13)

	# Heavy dual-axle towed diesel power generator trailer (4.6m x 2.25m)
	_st_box_xf(st, xf, Vector3(0.0, 0.96, 0.0), Vector3(2.20, 0.28, 4.45), c_olive_dk)
	_st_box_xf(st, xf, Vector3(0.0, 1.82, 0.10), Vector3(2.14, 1.48, 3.95), c_olive)
	_st_box_xf(st, xf, Vector3(0.0, 2.60, 0.10), Vector3(2.04, 0.10, 3.85), c_olive_dk)
	for sx: float in [-1.09, 1.09]:
		_st_box_xf(st, xf, Vector3(sx, 1.84, -0.55), Vector3(0.05, 0.88, 1.25), c_grille)
		_st_box_xf(st, xf, Vector3(sx, 1.84, 1.05), Vector3(0.05, 0.88, 1.15), c_grille)
	# Twin vertical steel diesel exhaust stacks w/ angled weather caps
	for ex: float in [-0.42, 0.42]:
		_st_cyl_xf(st, xf, Vector3(ex, 3.08, -1.10), 0.08, 0.09, 0.96, c_steel, 8)
		_st_box_xf(st, xf, Vector3(ex, 3.58, -1.16), Vector3(0.22, 0.05, 0.24), c_steel)
	# Dual-axle tires + front A-frame tow drawbar & jack leg
	for wz: float in [-1.05, 1.15]:
		for sx: float in [-1.14, 1.14]:
			_st_cyl_xf(st, xf, Vector3(sx, 0.50, wz), 0.50, 0.50, 0.36, c_rubber, 10, Vector3(0.0, 0.0, PI * 0.5))
	_st_strut(st, xf * Vector3(-0.72, 0.92, -2.20), xf * Vector3(0.0, 0.65, -3.15), 0.055, c_steel)
	_st_strut(st, xf * Vector3(0.72, 0.92, -2.20), xf * Vector3(0.0, 0.65, -3.15), 0.055, c_steel)
	_st_cyl_xf(st, xf, Vector3(0.0, 0.32, -2.85), 0.05, 0.06, 0.64, c_steel, 6)

	# 3 Armored Cable-Reel Drums wound with thick black umbilical cable parked right behind/beside trailer!
	var drum_pts: Array[Vector3] = [Vector3(-0.62, 0.48, 2.75), Vector3(0.62, 0.48, 2.75), Vector3(1.62, 0.48, 1.75)]
	for dp: Vector3 in drum_pts:
		_st_cyl_xf(st, xf, dp, 0.36, 0.36, 0.44, c_cable, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl_xf(st, xf, dp + Vector3(-0.24, 0.0, 0.0), 0.48, 0.48, 0.06, c_wood, 10, Vector3(0.0, 0.0, PI * 0.5))
		_st_cyl_xf(st, xf, dp + Vector3(0.24, 0.0, 0.0), 0.48, 0.48, 0.06, c_wood, 10, Vector3(0.0, 0.0, PI * 0.5))

	var col_b := StaticBody3D.new()
	col_b.collision_layer = 1
	col_b.collision_mask = 0
	col_b.transform = Transform3D(xf.basis, pos + Vector3(0.0, 1.35, 0.0))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.6, 2.7, 5.2)
	cs.shape = bs
	col_b.add_child(cs)
	site.add_child(col_b)


func _build_monolit_b_unit(site: Node3D, st: SurfaceTool, pos: Vector3, yaw_rad: float) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), pos)
	var c_olive := Color(0.31, 0.37, 0.27)
	var c_olive_dk := Color(0.23, 0.28, 0.20)
	var c_steel := Color(0.28, 0.31, 0.34)
	var c_steel_lt := Color(0.50, 0.53, 0.55)
	var c_grille := Color(0.15, 0.17, 0.18)

	_append_mzkt_8x8_chassis(st, xf, 9.2, 2.85)
	# Coastal OTH electronic shelter cabin + side louver vents
	_st_box_xf(st, xf, Vector3(0.0, 2.40, 1.15), Vector3(2.74, 1.82, 5.15), c_olive)
	for sx: float in [-1.39, 1.39]:
		_st_box_xf(st, xf, Vector3(sx, 2.48, 0.85), Vector3(0.05, 0.72, 1.75), c_grille)

	# 5.5m Elevated Telescopic Hydraulic Mast (3 nested tapered sections from roof y=3.30 up to y=6.55!)
	var mast_z: float = 1.65
	_st_cyl_xf(st, xf, Vector3(0.0, 3.95, mast_z), 0.74, 0.88, 1.35, c_olive_dk, 12)
	_st_cyl_xf(st, xf, Vector3(0.0, 5.15, mast_z), 0.52, 0.64, 1.25, c_steel, 12)
	_st_cyl_xf(st, xf, Vector3(0.0, 6.08, mast_z), 0.38, 0.46, 0.82, c_steel_lt, 12)
	for ry: float in [4.58, 5.72]:
		_st_cyl_xf(st, xf, Vector3(0.0, ry, mast_z), 0.68, 0.68, 0.12, c_olive_dk, 12)
	# Twin hydraulic mast elevation struts flanking base
	for sx: float in [-0.72, 0.72]:
		_st_strut(st, xf * Vector3(sx, 3.25, mast_z - 0.85), xf * Vector3(sx * 0.65, 5.05, mast_z), 0.055, c_steel_lt)

	# Spinning Monolit-B Faceted White Radar Radome + Dual Passive/Active Antenna Bars!
	var pivot := Node3D.new()
	pivot.name = "MonolitB_RadarPivot"
	pivot.set_meta("no_batch", true)
	pivot.position = xf * Vector3(0.0, 7.10, mast_z)
	pivot.rotation.y = yaw_rad
	site.add_child(pivot)

	var head_mi := MeshInstance3D.new()
	head_mi.name = "MonolitBHead"
	head_mi.mesh = _cached_monolit_head_mesh
	head_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head_mi.set_meta("no_batch", true)
	pivot.add_child(head_mi)

	_radars.append(pivot)
	_radar_speeds.append(1.42)
	var col_b := StaticBody3D.new()
	col_b.collision_layer = 1
	col_b.collision_mask = 0
	col_b.transform = Transform3D(xf.basis, pos + Vector3(0.0, 1.9, 0.0))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.2, 3.8, 9.5)
	cs.shape = bs
	col_b.add_child(cs)
	site.add_child(col_b)


func _append_k342p_reloader_and_crates(
	st: SurfaceTool,
	site: Node3D,
	pos: Vector3,
	yaw_rad: float,
	crates_pos: Vector3
) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), pos)
	var c_olive := Color(0.31, 0.37, 0.27)
	var c_olive_dk := Color(0.22, 0.27, 0.20)
	var c_steel := Color(0.28, 0.31, 0.34)
	var c_piston := Color(0.66, 0.70, 0.72)
	var c_red := Color(0.76, 0.20, 0.16)
	var c_band := Color(0.80, 0.66, 0.18)
	var c_wood := Color(0.50, 0.39, 0.25)

	_append_mzkt_8x8_chassis(st, xf, 10.8, 2.95)

	# Steel transport cradles & 2 spare P-800 Oniks transport canisters (8.2m long!)
	for sz: float in [-1.6, 1.4, 4.1]:
		_st_box_xf(st, xf, Vector3(0.0, 1.66, sz), Vector3(2.45, 0.26, 0.36), c_steel)
	for cx: float in [-0.66, 0.66]:
		_st_cyl_xf(st, xf, Vector3(cx, 2.26, 1.35), 0.45, 0.45, 8.15, c_olive, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl_xf(st, xf, Vector3(cx, 2.26, -2.76), 0.43, 0.45, 0.22, c_red, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl_xf(st, xf, Vector3(cx, 2.26, 5.45), 0.46, 0.46, 0.18, c_steel, 12, Vector3(PI * 0.5, 0.0, 0.0))
		for rz: float in [-2.25, -0.35, 1.55, 3.65]:
			_st_cyl_xf(st, xf, Vector3(cx, 2.26, rz), 0.48, 0.48, 0.12, c_steel, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl_xf(st, xf, Vector3(cx, 2.26, -2.42), 0.47, 0.47, 0.14, c_band, 12, Vector3(PI * 0.5, 0.0, 0.0))

	# Articulated Hydraulic Folding Jib Crane mounted behind cab (turntable + primary boom + knuckle jib + pistons + spreader!)
	var crane_base := Vector3(1.12, 1.68, -2.65)
	_st_cyl_xf(st, xf, crane_base + Vector3(0.0, 0.42, 0.0), 0.36, 0.42, 0.84, c_olive_dk, 10)
	var p_shoulder := xf * (crane_base + Vector3(0.0, 0.82, 0.0))
	var p_elbow := xf * Vector3(1.18, 4.18, -0.45)
	var p_tip := xf * Vector3(0.72, 3.62, 2.65)
	_st_strut(st, p_shoulder, p_elbow, 0.16, c_olive_dk)
	_st_strut(st, p_elbow, p_tip, 0.12, c_steel)
	# Hydraulic lift cylinder pistons
	_st_strut(st, xf * (crane_base + Vector3(0.0, 0.42, 0.38)), p_shoulder.lerp(p_elbow, 0.55), 0.065, c_piston)
	_st_strut(st, p_shoulder.lerp(p_elbow, 0.72), p_elbow.lerp(p_tip, 0.40), 0.055, c_piston)
	# Lifting hook & yellow steel canister spreader beam
	_st_strut(st, p_tip, p_tip + Vector3(0.0, -0.68, 0.0), 0.032, c_steel)
	_st_box_xf(st, xf, Vector3(0.72, 2.90, 2.65), Vector3(0.28, 0.18, 1.35), c_band)

	# Stacked Olive Military Ammo / Spare-Parts Crates & Wooden Transport Cradles right beside reloader!
	var crxf := Transform3D(Basis.IDENTITY, crates_pos)
	# Wooden pallet & spare canister cradles
	_st_box_xf(st, crxf, Vector3(-1.45, 0.10, 0.0), Vector3(2.4, 0.20, 1.5), c_wood)
	_st_box_xf(st, crxf, Vector3(-1.85, 0.48, 0.0), Vector3(1.15, 0.58, 0.92), c_olive)
	_st_box_xf(st, crxf, Vector3(-0.72, 0.44, 0.12), Vector3(0.95, 0.50, 0.84), c_olive_dk)
	_st_box_xf(st, crxf, Vector3(-1.48, 0.98, 0.02), Vector3(1.02, 0.44, 0.76), c_olive)
	# Long timber missile handling cradles + spare parts locker box
	for cz: float in [-0.42, 0.42]:
		_st_box_xf(st, crxf, Vector3(1.35, 0.22, cz), Vector3(2.6, 0.38, 0.28), c_wood)
	_st_box_xf(st, crxf, Vector3(1.35, 0.64, 0.0), Vector3(1.85, 0.56, 0.98), c_olive_dk)
	_st_box_xf(st, crxf, Vector3(1.35, 0.64, 0.51), Vector3(0.65, 0.12, 0.04), c_band)

	var col_r := StaticBody3D.new()
	col_r.collision_layer = 1
	col_r.collision_mask = 0
	col_r.transform = Transform3D(xf.basis, pos + Vector3(0.0, 1.8, 0.0))
	var csr := CollisionShape3D.new()
	var bsr := BoxShape3D.new()
	bsr.size = Vector3(3.2, 3.6, 11.2)
	csr.shape = bsr
	col_r.add_child(csr)
	site.add_child(col_r)
	_add_invisible_collider(site, crates_pos + Vector3(0.0, 0.65, 0.0), Vector3(5.6, 1.3, 1.8))


func _append_alert_beacon_mast(st: SurfaceTool, st_beacons: SurfaceTool, site_world_pos: Vector3, base_pos: Vector3) -> void:
	var c_steel := Color(0.28, 0.31, 0.34)
	_st_cyl(st, base_pos + Vector3(0.0, 1.35, 0.0), 0.075, 0.105, 2.7, c_steel, 8)
	_st_box(st, base_pos + Vector3(0.0, 2.66, 0.0), Vector3(0.36, 0.08, 0.36), c_steel)
	_st_sphere(st_beacons, site_world_pos + base_pos + Vector3(0.0, 2.92, 0.0), 0.26, Color.WHITE, 10, 6)


func _append_inspection_podium_visuals(
	st: SurfaceTool,
	st_lamps: SurfaceTool,
	site_world_pos: Vector3,
	local_pos: Vector3,
	yaw_rad: float
) -> void:
	var pxf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), local_pos)
	var c_conc := Color(0.56, 0.57, 0.55)
	var c_steel := Color(0.24, 0.28, 0.32)
	var c_red := Color(0.74, 0.14, 0.13)
	var c_gold := Color(0.86, 0.68, 0.18)

	_st_box_xf(st, pxf, Vector3(0.0, 0.08, 0.0), Vector3(1.16, 0.16, 0.92), c_conc.darkened(0.14))
	_st_box_xf(st, pxf, Vector3(0.0, 0.60, 0.0), Vector3(0.95, 1.04, 0.72), c_conc)
	var desk_xf := pxf * Transform3D(Basis.from_euler(Vector3(0.35, 0.0, 0.0)), Vector3(0.0, 1.18, 0.04))
	_st_box_xf(st, desk_xf, Vector3(0.0, 0.0, 0.0), Vector3(0.88, 0.14, 0.62), c_steel)
	_st_box_xf(st, desk_xf, Vector3(0.0, 0.08, 0.02), Vector3(0.38, 0.06, 0.24), c_red)
	_st_box_xf(st, pxf, Vector3(0.0, 0.66, 0.38), Vector3(0.70, 0.42, 0.04), c_red)
	_st_box_xf(st, pxf, Vector3(0.0, 0.66, 0.41), Vector3(0.56, 0.10, 0.03), c_gold)
	_st_cyl_xf(st, pxf, Vector3(0.42, 1.66, -0.25), 0.045, 0.055, 1.24, c_steel, 8)

	var world_pxf := Transform3D(Basis.from_euler(Vector3(0.0, yaw_rad, 0.0)), site_world_pos + local_pos)
	_st_cyl_xf(st_lamps, world_pxf, Vector3(0.42, 2.34, -0.25), 0.14, 0.14, 0.24, Color.WHITE, 10)


# ==============================================================================
# 8. CACHED 1-DC ANIMATED RADAR HEAD MESHES (BIG BIRD, GRAVE STONE, MONOLIT-B)
# ==============================================================================
func _build_bigbird_head_mesh() -> ArrayMesh:
	# 91N6E Big Bird: large 5.6m x 2.6m double-sided phased-array billboard + emitter grid + top IFF linear bar (1 DC!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Atlas UV swatches: emitter array face [0.02..0.98, 0.04..0.72], olive [0.04..0.24, 0.80..0.96],
	# dark steel [0.30..0.50, 0.80..0.96], light radome [0.56..0.76, 0.80..0.96], warning [0.80..0.96, 0.80..0.96]
	var uv_face := Rect2(0.02, 0.04, 0.96, 0.68)
	var uv_olive := Rect2(0.05, 0.82, 0.16, 0.12)
	var uv_steel := Rect2(0.32, 0.82, 0.16, 0.12)
	var uv_iff := Rect2(0.58, 0.82, 0.16, 0.12)

	# Main armored 5.6m x 2.6m billboard housing body
	_st_uv_box(st, Vector3(0.0, 0.0, 0.0), Vector3(5.6, 2.6, 0.56), uv_olive)
	# Chamfered outer side cheek fairings
	for sx: float in [-2.94, 2.94]:
		_st_uv_box(st, Vector3(sx, 0.0, 0.0), Vector3(0.28, 2.15, 0.42), uv_steel)
	# Crisp front (+Z) & back (-Z) emitter-grid phased-array faces!
	_st_uv_quad_xf(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.295)), 5.25, 2.28, uv_face)
	_st_uv_quad_xf(st, Transform3D(Basis.from_euler(Vector3(0.0, PI, 0.0)), Vector3(0.0, 0.0, -0.295)), 5.25, 2.28, uv_face)
	# Twin hydraulic support cradle arms under panel
	for sx: float in [-1.35, 1.35]:
		_st_uv_box(st, Vector3(sx, -1.42, 0.0), Vector3(0.34, 0.48, 0.52), uv_steel)
	_st_uv_box(st, Vector3(0.0, -1.56, 0.0), Vector3(3.15, 0.26, 0.64), uv_steel)
	# Top IFF linear interrogator dipole bar on twin stanchions
	for sx: float in [-1.05, 1.05]:
		_st_uv_box(st, Vector3(sx, 1.48, 0.0), Vector3(0.14, 0.40, 0.16), uv_steel)
	_st_uv_box(st, Vector3(0.0, 1.72, 0.0), Vector3(3.55, 0.26, 0.24), uv_iff)
	_st_uv_box(st, Vector3(0.0, 1.72, 0.13), Vector3(3.30, 0.14, 0.04), uv_steel)

	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _m_bigbird_mat)
	return mesh


func _build_gravestone_head_mesh() -> ArrayMesh:
	# 92N6E Grave Stone: iconic angled X-band faceted phased-array dish (2.4m x 2.1m) + 3-strut feed horn!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_olive := Color(0.31, 0.37, 0.27)
	var c_olive_dk := Color(0.22, 0.27, 0.20)
	var c_steel := Color(0.28, 0.31, 0.34)
	var c_dish := Color(0.70, 0.72, 0.68)
	var c_horn := Color(0.56, 0.58, 0.56)

	# Swivel yoke & twin elevation trunnion cheeks
	_st_box(st, Vector3(0.0, -0.82, 0.0), Vector3(1.45, 0.34, 1.15), c_steel)
	for sx: float in [-0.76, 0.76]:
		_st_box(st, Vector3(sx, -0.22, 0.0), Vector3(0.18, 1.10, 0.72), c_olive_dk)

	# Dish assembly tilted upward ~24 deg facing local -Z (forward sea azimuth)
	var dish_xf := Transform3D(Basis.from_euler(Vector3(0.42, 0.0, 0.0)), Vector3(0.0, 0.22, -0.05))
	# Main octagonal/faceted armored housing + rear counterweight block
	_st_box_xf(st, dish_xf, Vector3(0.0, 0.0, 0.22), Vector3(2.42, 2.08, 0.44), c_olive)
	_st_box_xf(st, dish_xf, Vector3(0.0, 0.0, 0.58), Vector3(1.62, 1.42, 0.46), c_olive_dk)
	# Faceted X-band transmissive emitter aperture face
	_st_cyl_xf(st, dish_xf, Vector3(0.0, 0.0, -0.04), 1.08, 1.16, 0.14, c_dish, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_cyl_xf(st, dish_xf, Vector3(0.0, 0.0, -0.12), 0.88, 0.94, 0.06, Color(0.56, 0.58, 0.55), 8, Vector3(PI * 0.5, 0.0, 0.0))
	# Secondary central feed-horn assembly supported on 3-legged tripod boom projecting forward (-Z)!
	var horn_pt: Vector3 = dish_xf * Vector3(0.0, 0.0, -1.28)
	_st_cyl_xf(st, dish_xf, Vector3(0.0, 0.0, -1.24), 0.24, 0.15, 0.42, c_horn, 8, Vector3(PI * 0.5, 0.0, 0.0))
	_st_box_xf(st, dish_xf, Vector3(0.0, 0.0, -1.46), Vector3(0.32, 0.24, 0.12), c_steel)
	var tripod_roots: Array[Vector3] = [
		dish_xf * Vector3(0.0, 0.92, -0.02),
		dish_xf * Vector3(-0.88, -0.68, -0.02),
		dish_xf * Vector3(0.88, -0.68, -0.02),
	]
	for tr: Vector3 in tripod_roots:
		_st_strut(st, tr, horn_pt, 0.042, c_steel)

	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _m_vc_defense)
	return mesh


func _build_monolit_head_mesh() -> ArrayMesh:
	# Monolit-B: faceted white coastal OTH radome + dual active/passive spinning antenna bars (1 DC!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_radome := Color(0.84, 0.86, 0.84)
	var c_radome_cap := Color(0.80, 0.82, 0.80)
	var c_olive_dk := Color(0.24, 0.29, 0.21)
	var c_steel := Color(0.30, 0.34, 0.36)
	var c_tip := Color(0.76, 0.22, 0.18)

	# Armored turntable ring collar
	_st_cyl(st, Vector3(0.0, -0.68, 0.0), 1.38, 1.24, 0.34, c_olive_dk, 12)
	# Faceted 12-sided white composite radome drum + tapered dome cap
	_st_cyl(st, Vector3(0.0, 0.05, 0.0), 1.38, 1.44, 1.18, c_radome, 12)
	_st_cyl(st, Vector3(0.0, 0.80, 0.0), 0.86, 1.38, 0.36, c_radome_cap, 12)
	_st_cyl(st, Vector3(0.0, 1.06, 0.0), 0.24, 0.86, 0.18, c_radome_cap, 12)
	# Primary upper active coastal search radar bar (4.4m wide) on pedestal
	_st_cyl(st, Vector3(0.0, 1.26, 0.0), 0.18, 0.24, 0.30, c_steel, 8)
	_st_box(st, Vector3(0.0, 1.50, 0.0), Vector3(4.40, 0.36, 0.34), c_steel)
	_st_box(st, Vector3(0.0, 1.50, 0.19), Vector3(4.15, 0.22, 0.04), c_radome)
	# Secondary lower passive ESM dipole cross-bar flanking radome
	_st_box(st, Vector3(0.0, 0.22, 0.0), Vector3(3.85, 0.16, 0.16), c_steel)
	for sx: float in [-1.92, 1.92]:
		_st_box(st, Vector3(sx, 0.22, 0.0), Vector3(0.14, 0.44, 0.22), c_tip)

	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, _m_vc_defense)
	return mesh


# ==============================================================================
# 9. PROCEDURAL TEXTURES (CAMO NETTING, BIG BIRD EMITTER GRID, VN SIGNBOARDS)
# ==============================================================================
func _build_camo_net_texture() -> ImageTexture:
	var w: int = 256
	var h: int = 256
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var pal: Array[Color] = [
		Color(0.24, 0.32, 0.18, 1.0),
		Color(0.32, 0.39, 0.22, 1.0),
		Color(0.45, 0.42, 0.28, 1.0),
		Color(0.16, 0.21, 0.13, 1.0),
	]
	for y: int in range(h):
		var v: float = float(y) / float(h) * TAU
		for x: int in range(w):
			var u: float = float(x) / float(w) * TAU
			# Periodic multi-octave scalloped camouflage leaf pattern + diamond net cord weave
			var f1: float = sin(u * 3.0 + cos(v * 2.0) * 1.4) + cos(v * 3.0 - sin(u * 2.0) * 1.2)
			var f2: float = sin(u * 7.0 + v * 5.0) * 0.55 + cos(u * 5.0 - v * 8.0) * 0.45
			var hole_val: float = sin(u * 6.0 + cos(v * 6.0)) * 0.5 + cos(v * 7.0 - sin(u * 5.0)) * 0.5
			var cord: bool = ((x + y) % 16 <= 1) or ((x - y + 256) % 16 <= 1)
			if hole_val < -0.34 and not cord:
				img.set_pixel(x, y, Color(0.20, 0.25, 0.16, 0.0))
			else:
				var tone: float = f1 * 0.55 + f2 * 0.45
				var col: Color
				if tone > 0.65:
					col = pal[2]
				elif tone > 0.05:
					col = pal[1]
				elif tone > -0.55:
					col = pal[0]
				else:
					col = pal[3]
				if cord:
					col = col.darkened(0.16)
				img.set_pixel(x, y, col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_bigbird_radar_texture() -> ImageTexture:
	var w: int = 512
	var h: int = 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var c_olive := Color(0.30, 0.36, 0.26)
	var c_steel := Color(0.26, 0.30, 0.33)
	var c_bg := Color(0.20, 0.24, 0.26)
	var c_cell := Color(0.62, 0.66, 0.64)
	var c_cell_hi := Color(0.76, 0.78, 0.74)
	var c_iff := Color(0.76, 0.78, 0.75)
	var c_warn := Color(0.82, 0.62, 0.16)

	img.fill(c_olive)
	# Main active phased-array aperture region (y in [8..184], x in [10..502])
	_img_fill_rect(img, 10, 8, 492, 176, c_steel)
	_img_fill_rect(img, 20, 18, 472, 156, c_bg)

	# Elliptical/hexagonal phase-shifter dipole emitter matrix (authentic 91N6E Big Bird face!)
	var cx: float = 256.0
	var cy: float = 96.0
	for gy: int in range(26, 168, 8):
		var row_off: int = 4 if (((gy - 26) / 8) % 2 == 1) else 0
		for gx: int in range(32 + row_off, 480, 10):
			var nx: float = (float(gx) - cx) / 216.0
			var ny: float = (float(gy) - cy) / 68.0
			var r2: float = nx * nx + ny * ny
			if r2 <= 1.0:
				var col: Color = c_cell_hi if r2 < 0.42 else c_cell
				_img_fill_rect(img, gx - 2, gy - 2, 5, 4, col)
	# Crisp cross-calibration aperture dividers & outer olive frame trim
	_img_fill_rect(img, 254, 18, 4, 156, c_steel)
	_img_fill_rect(img, 20, 94, 472, 4, c_steel)
	for corner_x: int in [26, 466]:
		_img_fill_rect(img, corner_x, 24, 20, 8, c_warn)
		_img_fill_rect(img, corner_x, 160, 20, 8, c_warn)

	# Bottom solid material swatches (y in [196..255]) for housing, steel frame & IFF bar -> 1 DC!
	_img_fill_rect(img, 0, 196, 140, 60, c_olive)
	_img_fill_rect(img, 140, 196, 140, 60, c_steel)
	_img_fill_rect(img, 280, 196, 130, 60, c_iff)
	_img_fill_rect(img, 410, 196, 102, 60, c_warn)

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _ensure_brigade_atlas_material() -> void:
	if _m_brigade_atlas_mat != null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE
	m.albedo_texture = _build_brigade_signboard_atlas_texture()
	m.roughness = 0.76
	m.metallic = 0.04
	m.metallic_specular = 0.20
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_m_brigade_atlas_mat = m


func _build_brigade_signboard_atlas_texture() -> ImageTexture:
	# 1024 x 1024 procedural QĐNDVN Vietnamese signboard & Emulation Board atlas for Brigade 147 (+1 DC total, 0 Emojis!)
	var w: int = 1024
	var h: int = 1024
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color(0.56, 0.09, 0.09))

	# Slots 0..4: Red-Yellow QĐNDVN Command Nameplate & 4 Slogan Banners (each 1024 x 116)
	_draw_brigade_slogan_banner(img,   0, 116, "NHÀ CHỈ HUY · PHÒNG TRUYỀN THỐNG LỮ ĐOÀN 147", 14.5, 44.0, 3.6)
	_draw_brigade_slogan_banner(img, 116, 116, "TRUNG VỚI ĐẢNG, HIẾU VỚI DÂN", 21.0, 48.0, 5.2)
	_draw_brigade_slogan_banner(img, 232, 116, "KỶ LUẬT LÀ SỨC MẠNH CỦA QUÂN ĐỘI", 19.0, 46.0, 4.6)
	_draw_brigade_slogan_banner(img, 348, 116, "THAO TRƯỜNG ĐỔ MỒ HÔI, CHIẾN TRƯỜNG BỚT ĐỔ MÁU", 13.8, 42.0, 3.4)
	_draw_brigade_slogan_banner(img, 464, 116, "VỮNG TAY SÚNG BẢO VỆ BIỂN ĐẢO TỔ QUỐC", 16.8, 44.0, 4.0)

	# Slot 5 (y: 580..740, 1024 x 160): Ceremonial Review Dais Backdrop ("QUYET CHIEN . QUYET THANG")
	_draw_brigade_dais_backdrop(img, 580, 160)

	# Slot 6 (y: 740..1024, 1024 x 284): Emulation Bulletin Board ("BANG TIN THI DUA QUYET THANG")
	_draw_brigade_emulation_board(img, 740, 284)

	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _draw_brigade_slogan_banner(
	img: Image,
	y0: int,
	ph: int,
	text: String,
	char_w: float,
	char_h: float,
	gap: float
) -> void:
	var pw: int = img.get_width()
	var c_crimson := Color(0.64, 0.09, 0.09)
	var c_dark_red := Color(0.48, 0.06, 0.07)
	var c_gold := Color(0.98, 0.84, 0.22)

	_img_fill_rect(img, 0, y0, pw, ph, c_crimson)
	_img_fill_rect(img, 0, y0, pw, 8, c_dark_red)
	_img_fill_rect(img, 0, y0 + ph - 8, pw, 8, c_dark_red)
	_img_stroke_rect(img, 6, y0 + 6, pw - 12, ph - 12, 4, c_gold)
	_img_stroke_rect(img, 14, y0 + 13, pw - 28, ph - 26, 2, c_gold.darkened(0.12))

	_img_draw_star(img, 46.0, float(y0) + float(ph) * 0.5, 19.0, 7.8, c_gold)
	_img_draw_star(img, float(pw) - 46.0, float(y0) + float(ph) * 0.5, 19.0, 7.8, c_gold)

	var text_y: float = float(y0) + (float(ph) - char_h) * 0.5 + 3.0
	var ht: float = clampf(char_w * 0.145, 2.0, 3.0)
	_img_draw_text_centered(img, text, float(pw) * 0.5, text_y, char_w, char_h, gap, ht, c_gold)


func _draw_brigade_dais_backdrop(img: Image, y0: int, ph: int) -> void:
	var pw: int = img.get_width()
	var c_crimson := Color(0.62, 0.08, 0.09)
	var c_deep := Color(0.45, 0.05, 0.06)
	var c_gold := Color(0.98, 0.85, 0.24)
	var c_cream := Color(0.97, 0.94, 0.84)

	_img_fill_rect(img, 0, y0, pw, ph, c_crimson)
	_img_fill_rect(img, 0, y0, pw, 12, c_deep)
	_img_fill_rect(img, 0, y0 + ph - 12, pw, 12, c_deep)
	_img_stroke_rect(img, 8, y0 + 8, pw - 16, ph - 16, 4, c_gold)
	_img_stroke_rect(img, 16, y0 + 16, pw - 32, ph - 32, 2, c_gold)
	_img_fill_rect(img, 140, y0 + 104, pw - 280, 3, c_gold)

	_img_draw_star(img, 62.0, float(y0) + 64.0, 28.0, 11.4, c_gold)
	_img_draw_star(img, float(pw) - 62.0, float(y0) + 64.0, 28.0, 11.4, c_gold)

	_img_draw_text_centered(img, "QUYẾT CHIẾN · QUYẾT THẮNG", float(pw) * 0.5, float(y0) + 34.0, 24.0, 54.0, 6.0, 3.2, c_gold)
	_img_draw_text_centered(img, "LỮ ĐOÀN HẢI QUÂN ĐÁNH BỘ 147", float(pw) * 0.5, float(y0) + 116.0, 15.0, 24.0, 4.0, 2.0, c_cream)


func _draw_brigade_emulation_board(img: Image, y0: int, ph: int) -> void:
	var pw: int = img.get_width()
	var c_bg := Color(0.12, 0.23, 0.15)
	var c_crimson := Color(0.64, 0.09, 0.09)
	var c_gold := Color(0.97, 0.83, 0.22)
	var c_paper := Color(0.95, 0.93, 0.87)
	var c_ink := Color(0.18, 0.20, 0.22)
	var c_ink_lt := Color(0.46, 0.48, 0.46)
	var c_green := Color(0.18, 0.54, 0.26)

	_img_fill_rect(img, 0, y0, pw, ph, c_bg)
	_img_stroke_rect(img, 6, y0 + 6, pw - 12, ph - 12, 4, c_gold)
	# Top Crimson Emulation Banner
	_img_fill_rect(img, 12, y0 + 12, pw - 24, 62, c_crimson)
	_img_fill_rect(img, 12, y0 + 74, pw - 24, 3, c_gold)
	_img_draw_star(img, 48.0, float(y0) + 43.0, 19.0, 7.8, c_gold)
	_img_draw_star(img, float(pw) - 48.0, float(y0) + 43.0, 19.0, 7.8, c_gold)
	_img_draw_text_centered(img, "BẢNG TIN THI ĐUA QUYẾT THẮNG", float(pw) * 0.5, float(y0) + 25.0, 20.0, 36.0, 4.8, 2.6, c_gold)

	# Sub-header band
	_img_draw_text_centered(
		img,
		"LỮ ĐOÀN HẢI QUÂN ĐÁNH BỘ 147 - ĐẢO TRƯỜNG SA LỚN",
		float(pw) * 0.5, float(y0) + 84.0, 11.0, 17.0, 3.0, 1.4, Color(0.96, 0.95, 0.90)
	)

	# 3 Structured Military Bulletin Paper Columns
	var cols: Array[Array] = [
		[22, 308, "GƯƠNG ĐIỂN HÌNH"],
		[350, 324, "HUẤN LUYỆN SSCĐ"],
		[694, 308, "LỊCH CÔNG TÁC"],
	]
	for ci: int in range(cols.size()):
		var cx0: int = int(cols[ci][0])
		var cw: int = int(cols[ci][1])
		var title: String = str(cols[ci][2])
		var cy0: int = y0 + 112
		var ch: int = ph - 128
		_img_fill_rect(img, cx0, cy0, cw, ch, c_paper)
		_img_stroke_rect(img, cx0, cy0, cw, ch, 2, c_gold.darkened(0.20))
		_img_fill_rect(img, cx0 + 2, cy0 + 2, cw - 4, 28, c_crimson)
		_img_draw_text_centered(img, title, float(cx0) + float(cw) * 0.5, float(cy0) + 8.0, 10.5, 16.0, 2.6, 1.35, c_gold)

		if ci == 0:
			# Commendation photo frame + gold star badge + citation lines
			_img_fill_rect(img, cx0 + 14, cy0 + 40, 82, 92, Color(0.20, 0.34, 0.24))
			_img_stroke_rect(img, cx0 + 14, cy0 + 40, 82, 92, 2, c_gold)
			_img_draw_star(img, float(cx0) + 55.0, float(cy0) + 86.0, 24.0, 9.8, c_gold)
			for li: int in range(6):
				var lw: int = cw - 122 if (li % 2 == 0) else cw - 148
				_img_fill_rect(img, cx0 + 108, cy0 + 44 + li * 15, lw, 6, c_ink if li == 0 else c_ink_lt)
			_img_fill_rect(img, cx0 + 14, cy0 + 140, cw - 28, 7, c_crimson)
		elif ci == 1:
			# Combat Readiness Bar Chart (100% KPI bars for Infantry, Armor, Missile, Physical)
			var bar_fracs: Array[float] = [0.96, 0.92, 0.98, 0.90]
			var bar_cols: Array[Color] = [c_crimson, c_green, c_gold.darkened(0.12), c_green]
			for bi: int in range(bar_fracs.size()):
				var by: int = cy0 + 42 + bi * 28
				_img_fill_rect(img, cx0 + 14, by, 72, 12, c_ink)
				_img_fill_rect(img, cx0 + 96, by - 2, cw - 112, 16, Color(0.84, 0.82, 0.76))
				var fill_w: int = int(float(cw - 116) * bar_fracs[bi])
				_img_fill_rect(img, cx0 + 98, by, fill_w, 12, bar_cols[bi])
		else:
			# Weekly Duty Schedule Grid Table
			for ri: int in range(5):
				var ry: int = cy0 + 38 + ri * 23
				_img_fill_rect(img, cx0 + 12, ry, cw - 24, 18, Color(0.88, 0.86, 0.80) if (ri % 2 == 0) else c_paper)
				_img_fill_rect(img, cx0 + 16, ry + 5, 48, 7, c_crimson if ri == 0 else c_ink)
				_img_fill_rect(img, cx0 + 76, ry + 5, cw - 100, 6, c_ink_lt)


func _build_signboard_atlas_texture() -> ImageTexture:
	# 1024 x 512 procedural Vietnamese military signboard atlas (Top = S-400, Bottom = Bastion-P, 0 Emojis!)
	var w: int = 1024
	var h: int = 512
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	_draw_military_plaque(
		img, 0, 256,
		"QUÂN ĐỘI NHÂN DÂN VIỆT NAM",
		"TRẬN ĐỊA TÊN LỬA PHÒNG KHÔNG S-400",
		"KHU VỰC QUÂN SỰ - CẤM VÀO"
	)
	_draw_military_plaque(
		img, 256, 256,
		"HẢI QUÂN NHÂN DÂN VIỆT NAM",
		"TRẬN ĐỊA TÊN LỬA BỜ BASTION-P",
		"KHU VỰC QUÂN SỰ - CẤM VÀO"
	)
	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _draw_military_plaque(
	img: Image,
	y0: int,
	ph: int,
	header_txt: String,
	main_txt: String,
	sub_txt: String
) -> void:
	var pw: int = img.get_width()
	var c_bg := Color(0.11, 0.24, 0.14)
	var c_crimson := Color(0.64, 0.11, 0.10)
	var c_gold := Color(0.95, 0.80, 0.22)
	var c_white := Color(0.94, 0.95, 0.92)

	_img_fill_rect(img, 0, y0, pw, ph, c_bg)
	# Crimson military top header band
	_img_fill_rect(img, 14, y0 + 14, pw - 28, 62, c_crimson)
	# Crisp double golden border frame
	_img_stroke_rect(img, 6, y0 + 6, pw - 12, ph - 12, 5, c_gold)
	_img_stroke_rect(img, 14, y0 + 14, pw - 28, ph - 28, 2, c_gold)
	_img_fill_rect(img, 14, y0 + 76, pw - 28, 3, c_gold)
	_img_fill_rect(img, 60, y0 + 186, pw - 120, 2, c_gold.darkened(0.15))

	# Crisp 5-pointed golden military star emblems flanking the crimson banner
	_img_draw_star(img, 58.0, float(y0) + 45.0, 21.0, 8.4, c_gold)
	_img_draw_star(img, float(pw) - 58.0, float(y0) + 45.0, 21.0, 8.4, c_gold)

	# Centered Vietnamese military typography (crisp antialiased stroke glyphs + full diacritics!)
	_img_draw_text_centered(img, header_txt, float(pw) * 0.5, float(y0) + 33.0, 20.0, 28.0, 5.0, 2.2, c_white)
	var main_cw: float = 20.5 if main_txt.length() > 30 else 23.0
	var main_gap: float = 4.8 if main_txt.length() > 30 else 5.4
	_img_draw_text_centered(img, main_txt, float(pw) * 0.5, float(y0) + 114.0, main_cw, 44.0, main_gap, 3.0, c_gold)
	_img_draw_text_centered(img, sub_txt, float(pw) * 0.5, float(y0) + 204.0, 18.0, 26.0, 5.0, 2.1, c_white)


func _img_fill_rect(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var ax: int = clampi(x0, 0, iw)
	var bx: int = clampi(x0 + rw, 0, iw)
	var ay: int = clampi(y0, 0, ih)
	var by: int = clampi(y0 + rh, 0, ih)
	for y: int in range(ay, by):
		for x: int in range(ax, bx):
			img.set_pixel(x, y, col)


func _img_stroke_rect(img: Image, x0: int, y0: int, rw: int, rh: int, thick: int, col: Color) -> void:
	_img_fill_rect(img, x0, y0, rw, thick, col)
	_img_fill_rect(img, x0, y0 + rh - thick, rw, thick, col)
	_img_fill_rect(img, x0, y0, thick, rh, col)
	_img_fill_rect(img, x0 + rw - thick, y0, thick, rh, col)


func _img_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var x0: int = clampi(int(floor(cx - r - 1.0)), 0, iw - 1)
	var x1: int = clampi(int(ceil(cx + r + 1.0)), 0, iw - 1)
	var y0: int = clampi(int(floor(cy - r - 1.0)), 0, ih - 1)
	var y1: int = clampi(int(ceil(cy + r + 1.0)), 0, ih - 1)
	var r2: float = r * r
	for y: int in range(y0, y1 + 1):
		var dy: float = float(y) - cy
		for x: int in range(x0, x1 + 1):
			var dx: float = float(x) - cx
			if dx * dx + dy * dy <= r2:
				img.set_pixel(x, y, col)


func _img_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, ht: float, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var pad: float = ht + 1.0
	var ax: int = clampi(int(floor(minf(x0, x1) - pad)), 0, iw - 1)
	var bx: int = clampi(int(ceil(maxf(x0, x1) + pad)), 0, iw - 1)
	var ay: int = clampi(int(floor(minf(y0, y1) - pad)), 0, ih - 1)
	var by: int = clampi(int(ceil(maxf(y0, y1) + pad)), 0, ih - 1)
	var dx: float = x1 - x0
	var dy: float = y1 - y0
	var l2: float = maxf(dx * dx + dy * dy, 0.0001)
	var ht2: float = ht * ht
	for y: int in range(ay, by + 1):
		for x: int in range(ax, bx + 1):
			var t: float = clampf(((float(x) - x0) * dx + (float(y) - y0) * dy) / l2, 0.0, 1.0)
			var px: float = x0 + t * dx
			var py: float = y0 + t * dy
			var ddx: float = float(x) - px
			var ddy: float = float(y) - py
			if ddx * ddx + ddy * ddy <= ht2:
				img.set_pixel(x, y, col)


func _img_draw_star(img: Image, cx: float, cy: float, r_out: float, r_in: float, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var ax: int = clampi(int(floor(cx - r_out - 1.0)), 0, iw - 1)
	var bx: int = clampi(int(ceil(cx + r_out + 1.0)), 0, iw - 1)
	var ay: int = clampi(int(floor(cy - r_out - 1.0)), 0, ih - 1)
	var by: int = clampi(int(ceil(cy + r_out + 1.0)), 0, ih - 1)
	for y: int in range(ay, by + 1):
		for x: int in range(ax, bx + 1):
			var dx: float = float(x) - cx
			var dy: float = float(y) - cy
			var r: float = sqrt(dx * dx + dy * dy)
			if r <= r_out:
				var ang: float = fposmod(atan2(dy, dx) + PI * 0.5, TAU)
				var sec: float = fmod(ang, TAU / 5.0)
				var hsec: float = PI / 5.0
				var frac: float = absf(sec - hsec) / hsec
				var edge_r: float = (r_out * r_in) / (r_in * frac + r_out * (1.0 - frac))
				if r <= edge_r:
					img.set_pixel(x, y, col)


func _vn_decompose_char(ch: String) -> Array:
	match ch:
		"Á": return ["A", "", "acute"]
		"À": return ["A", "", "grave"]
		"Ả": return ["A", "", "hook"]
		"Ã": return ["A", "", "tilde"]
		"Ạ": return ["A", "", "dot"]
		"Ă": return ["A", "breve", ""]
		"Ắ": return ["A", "breve", "acute"]
		"Ằ": return ["A", "breve", "grave"]
		"Ẳ": return ["A", "breve", "hook"]
		"Ẵ": return ["A", "breve", "tilde"]
		"Ặ": return ["A", "breve", "dot"]
		"Â": return ["A", "circ", ""]
		"Ấ": return ["A", "circ", "acute"]
		"Ầ": return ["A", "circ", "grave"]
		"Ẩ": return ["A", "circ", "hook"]
		"Ẫ": return ["A", "circ", "tilde"]
		"Ậ": return ["A", "circ", "dot"]
		"Đ": return ["D", "bar", ""]
		"É": return ["E", "", "acute"]
		"È": return ["E", "", "grave"]
		"Ẻ": return ["E", "", "hook"]
		"Ẽ": return ["E", "", "tilde"]
		"Ẹ": return ["E", "", "dot"]
		"Ê": return ["E", "circ", ""]
		"Ế": return ["E", "circ", "acute"]
		"Ề": return ["E", "circ", "grave"]
		"Ể": return ["E", "circ", "hook"]
		"Ễ": return ["E", "circ", "tilde"]
		"Ệ": return ["E", "circ", "dot"]
		"Í": return ["I", "", "acute"]
		"Ì": return ["I", "", "grave"]
		"Ỉ": return ["I", "", "hook"]
		"Ĩ": return ["I", "", "tilde"]
		"Ị": return ["I", "", "dot"]
		"Ó": return ["O", "", "acute"]
		"Ò": return ["O", "", "grave"]
		"Ỏ": return ["O", "", "hook"]
		"Õ": return ["O", "", "tilde"]
		"Ọ": return ["O", "", "dot"]
		"Ô": return ["O", "circ", ""]
		"Ố": return ["O", "circ", "acute"]
		"Ồ": return ["O", "circ", "grave"]
		"Ổ": return ["O", "circ", "hook"]
		"Ỗ": return ["O", "circ", "tilde"]
		"Ộ": return ["O", "circ", "dot"]
		"Ơ": return ["O", "horn", ""]
		"Ớ": return ["O", "horn", "acute"]
		"Ờ": return ["O", "horn", "grave"]
		"Ở": return ["O", "horn", "hook"]
		"Ỡ": return ["O", "horn", "tilde"]
		"Ợ": return ["O", "horn", "dot"]
		"Ú": return ["U", "", "acute"]
		"Ù": return ["U", "", "grave"]
		"Ủ": return ["U", "", "hook"]
		"Ũ": return ["U", "", "tilde"]
		"Ụ": return ["U", "", "dot"]
		"Ư": return ["U", "horn", ""]
		"Ứ": return ["U", "horn", "acute"]
		"Ừ": return ["U", "horn", "grave"]
		"Ử": return ["U", "horn", "hook"]
		"Ữ": return ["U", "horn", "tilde"]
		"Ự": return ["U", "horn", "dot"]
		"Ý": return ["Y", "", "acute"]
		"Ỳ": return ["Y", "", "grave"]
		"Ỷ": return ["Y", "", "hook"]
		"Ỹ": return ["Y", "", "tilde"]
		"Ỵ": return ["Y", "", "dot"]
		_: return [ch, "", ""]


func _sign_char_width_scale(base_ch: String) -> float:
	if base_ch == "I":
		return 0.52
	if base_ch == "," or base_ch == "." or base_ch == "·":
		return 0.44
	if base_ch == "1":
		return 0.70
	return 1.0


func _img_draw_text_centered(
	img: Image,
	text: String,
	center_x: float,
	start_y: float,
	char_w: float,
	char_h: float,
	gap: float,
	ht: float,
	col: Color
) -> void:
	var total_w: float = 0.0
	for i: int in range(text.length()):
		var ch: String = text.substr(i, 1)
		if ch == " ":
			total_w += char_w * 0.52
		else:
			var info: Array = _vn_decompose_char(ch)
			total_w += char_w * _sign_char_width_scale(str(info[0]))
		if i < text.length() - 1:
			total_w += gap
	var cx: float = center_x - total_w * 0.5
	for i: int in range(text.length()):
		var ch: String = text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.52 + gap
			continue
		var info: Array = _vn_decompose_char(ch)
		var base_ch: String = str(info[0])
		var mod: String = str(info[1])
		var tone: String = str(info[2])
		var w: float = char_w * _sign_char_width_scale(base_ch)
		_draw_sign_glyph(img, base_ch, cx, start_y, w, char_h, ht, col)
		if not mod.is_empty() or not tone.is_empty():
			_draw_vn_diacritics(img, mod, tone, cx, start_y, w, char_h, ht, col)
		cx += w + gap


func _draw_vn_diacritics(
	img: Image,
	mod: String,
	tone: String,
	x: float,
	y: float,
	w: float,
	h: float,
	ht: float,
	col: Color
) -> void:
	var mx: float = x + w * 0.5
	var ah: float = h * 0.21
	var aht: float = maxf(ht * 0.72, 1.0)
	var tone_y: float = y - ah * 0.34

	if mod == "bar":
		_img_thick_line(img, x - w * 0.16, y + h * 0.50, x + w * 0.54, y + h * 0.50, aht, col)
	elif mod == "circ":
		_img_thick_line(img, mx - w * 0.28, y - ah * 0.26, mx, y - ah * 1.02, aht, col)
		_img_thick_line(img, mx, y - ah * 1.02, mx + w * 0.28, y - ah * 0.26, aht, col)
		tone_y = y - ah * 1.16
	elif mod == "breve":
		_img_thick_line(img, mx - w * 0.26, y - ah * 0.92, mx, y - ah * 0.30, aht, col)
		_img_thick_line(img, mx, y - ah * 0.30, mx + w * 0.26, y - ah * 0.92, aht, col)
		tone_y = y - ah * 1.12
	elif mod == "horn":
		_img_thick_line(img, x + w * 0.90, y + h * 0.14, x + w * 1.16, y - ah * 0.18, aht * 0.9, col)
		_img_thick_line(img, x + w * 1.16, y - ah * 0.18, x + w * 1.08, y + h * 0.24, aht * 0.82, col)

	if tone == "acute":
		var tx: float = mx + (w * 0.20 if mod == "circ" else 0.0)
		_img_thick_line(img, tx - w * 0.10, tone_y, tx + w * 0.22, tone_y - ah * 0.95, aht, col)
	elif tone == "grave":
		var tx: float = mx - (w * 0.20 if mod == "circ" else 0.0)
		_img_thick_line(img, tx + w * 0.10, tone_y, tx - w * 0.22, tone_y - ah * 0.95, aht, col)
	elif tone == "hook":
		var tx: float = mx + (w * 0.18 if mod == "circ" else 0.0)
		_img_thick_line(img, tx - w * 0.12, tone_y - ah * 0.85, tx + w * 0.14, tone_y - ah * 0.95, aht * 0.9, col)
		_img_thick_line(img, tx + w * 0.14, tone_y - ah * 0.95, tx + w * 0.04, tone_y - ah * 0.10, aht * 0.9, col)
	elif tone == "tilde":
		_img_thick_line(img, mx - w * 0.26, tone_y - ah * 0.20, mx - w * 0.06, tone_y - ah * 0.78, aht * 0.9, col)
		_img_thick_line(img, mx - w * 0.06, tone_y - ah * 0.78, mx + w * 0.08, tone_y - ah * 0.26, aht * 0.9, col)
		_img_thick_line(img, mx + w * 0.08, tone_y - ah * 0.26, mx + w * 0.26, tone_y - ah * 0.82, aht * 0.9, col)
	elif tone == "dot":
		_img_fill_circle(img, mx, y + h + ah * 0.65, maxf(ht * 0.85, 1.2), col)


func _draw_sign_glyph(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	if ch == "·":
		_img_fill_circle(img, x + w * 0.5, y + h * 0.50, maxf(ht * 1.15, 2.0), col)
		return
	if ch == ".":
		_img_fill_circle(img, x + w * 0.5, y + h * 0.92, maxf(ht * 1.0, 1.6), col)
		return
	var segs: Array[Array] = []
	match ch:
		"0":
			segs = [[0.18, 0.0, 0.82, 0.0], [0.82, 0.0, 1.0, 0.18], [1.0, 0.18, 1.0, 0.82], [1.0, 0.82, 0.82, 1.0],
				[0.82, 1.0, 0.18, 1.0], [0.18, 1.0, 0.0, 0.82], [0.0, 0.82, 0.0, 0.18], [0.0, 0.18, 0.18, 0.0]]
		"1":
			segs = [[0.18, 0.22, 0.56, 0.0], [0.56, 0.0, 0.56, 1.0], [0.16, 1.0, 0.92, 1.0]]
		"2":
			segs = [[0.06, 0.22, 0.24, 0.0], [0.24, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.40],
				[0.98, 0.40, 0.04, 1.0], [0.04, 1.0, 1.0, 1.0]]
		"3":
			segs = [[0.08, 0.14, 0.26, 0.0], [0.26, 0.0, 0.80, 0.0], [0.80, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.36],
				[0.98, 0.36, 0.76, 0.48], [0.36, 0.48, 0.78, 0.48], [0.78, 0.48, 1.0, 0.64], [1.0, 0.64, 1.0, 0.84],
				[1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.84]]
		"4":
			segs = [[0.76, 1.0, 0.76, 0.0], [0.76, 0.0, 0.0, 0.66], [0.0, 0.66, 1.0, 0.66]]
		"5":
			segs = [[0.94, 0.0, 0.08, 0.0], [0.08, 0.0, 0.06, 0.44], [0.06, 0.44, 0.78, 0.44], [0.78, 0.44, 0.98, 0.60],
				[0.98, 0.60, 0.98, 0.84], [0.98, 0.84, 0.78, 1.0], [0.78, 1.0, 0.20, 1.0], [0.20, 1.0, 0.04, 0.84]]
		"6":
			segs = [[0.86, 0.08, 0.70, 0.0], [0.70, 0.0, 0.22, 0.0], [0.22, 0.0, 0.04, 0.22], [0.04, 0.22, 0.04, 0.82],
				[0.04, 0.82, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0], [0.78, 1.0, 0.98, 0.82], [0.98, 0.82, 0.98, 0.60],
				[0.98, 0.60, 0.78, 0.46], [0.78, 0.46, 0.06, 0.46]]
		"7":
			segs = [[0.04, 0.0, 0.98, 0.0], [0.98, 0.0, 0.36, 1.0]]
		"8":
			segs = [[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.16], [0.96, 0.16, 0.96, 0.34], [0.96, 0.34, 0.78, 0.48],
				[0.78, 0.48, 0.22, 0.48], [0.22, 0.48, 0.04, 0.34], [0.04, 0.34, 0.04, 0.16], [0.04, 0.16, 0.22, 0.0],
				[0.22, 0.48, 0.02, 0.64], [0.02, 0.64, 0.02, 0.84], [0.02, 0.84, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0],
				[0.78, 1.0, 0.98, 0.84], [0.98, 0.84, 0.98, 0.64], [0.98, 0.64, 0.78, 0.48]]
		"9":
			segs = [[0.96, 0.52, 0.22, 0.52], [0.22, 0.52, 0.04, 0.36], [0.04, 0.36, 0.04, 0.16], [0.04, 0.16, 0.22, 0.0],
				[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.18], [0.96, 0.18, 0.96, 0.82], [0.96, 0.82, 0.76, 1.0],
				[0.76, 1.0, 0.16, 1.0]]
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"B":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.76, 0.0], [0.76, 0.0, 0.94, 0.14], [0.94, 0.14, 0.94, 0.36],
				[0.94, 0.36, 0.76, 0.48], [0.0, 0.48, 0.82, 0.48], [0.82, 0.48, 1.0, 0.62], [1.0, 0.62, 1.0, 0.86],
				[1.0, 0.86, 0.82, 1.0], [0.82, 1.0, 0.0, 1.0]]
		"C":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0], [0.78, 1.0, 0.96, 0.82]]
		"D":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.68, 0.0], [0.68, 0.0, 1.0, 0.24], [1.0, 0.24, 1.0, 0.76],
				[1.0, 0.76, 0.68, 1.0], [0.68, 1.0, 0.0, 1.0]]
		"E":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.82, 0.48], [0.0, 1.0, 0.98, 1.0]]
		"F":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.96, 0.0], [0.0, 0.48, 0.80, 0.48]]
		"G":
			segs = [[0.96, 0.18, 0.78, 0.0], [0.78, 0.0, 0.22, 0.0], [0.22, 0.0, 0.0, 0.20], [0.0, 0.20, 0.0, 0.80],
				[0.0, 0.80, 0.22, 1.0], [0.22, 1.0, 0.84, 1.0], [0.84, 1.0, 1.0, 0.84], [1.0, 0.84, 1.0, 0.52],
				[1.0, 0.52, 0.52, 0.52]]
		"H":
			segs = [[0.0, 0.0, 0.0, 1.0], [1.0, 0.0, 1.0, 1.0], [0.0, 0.48, 1.0, 0.48]]
		"I":
			segs = [[0.5, 0.0, 0.5, 1.0], [0.20, 0.0, 0.80, 0.0], [0.20, 1.0, 0.80, 1.0]]
		"K":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.96, 0.0, 0.06, 0.52], [0.28, 0.42, 1.0, 1.0]]
		"L":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.96, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.66], [0.50, 0.66, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"P":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52]]
		"Q":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.78], [1.0, 0.78, 0.78, 1.0],
				[0.78, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0],
				[0.62, 0.74, 1.02, 1.04]]
		"R":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.52], [0.78, 0.52, 0.0, 0.52], [0.56, 0.52, 1.0, 1.0]]
		"S":
			segs = [[0.94, 0.14, 0.78, 0.0], [0.78, 0.0, 0.20, 0.0], [0.20, 0.0, 0.02, 0.16], [0.02, 0.16, 0.02, 0.34],
				[0.02, 0.34, 0.20, 0.46], [0.20, 0.46, 0.80, 0.54], [0.80, 0.54, 0.98, 0.68], [0.98, 0.68, 0.98, 0.84],
				[0.98, 0.84, 0.80, 1.0], [0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.02, 0.84]]
		"T":
			segs = [[0.0, 0.0, 1.0, 0.0], [0.50, 0.0, 0.50, 1.0]]
		"U":
			segs = [[0.0, 0.0, 0.0, 0.80], [0.0, 0.80, 0.20, 1.0], [0.20, 1.0, 0.80, 1.0], [0.80, 1.0, 1.0, 0.80], [1.0, 0.80, 1.0, 0.0]]
		"V":
			segs = [[0.0, 0.0, 0.50, 1.0], [0.50, 1.0, 1.0, 0.0]]
		"X":
			segs = [[0.0, 0.0, 1.0, 1.0], [1.0, 0.0, 0.0, 1.0]]
		"Y":
			segs = [[0.0, 0.0, 0.50, 0.52], [1.0, 0.0, 0.50, 0.52], [0.50, 0.52, 0.50, 1.0]]
		"-":
			segs = [[0.10, 0.50, 0.90, 0.50]]
		",":
			segs = [[0.56, 0.82, 0.34, 1.12]]
	for sg: Array in segs:
		_img_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)


# ==============================================================================
# 10. SURFACETOOL GEOMETRY PRIMITIVES (STRICT OUTWARD CW GODOT WINDING!)
# ==============================================================================
func _make_line_xf(p0: Vector3, p1: Vector3, z_out: Vector3) -> Transform3D:
	var x_ax: Vector3 = (p1 - p0).normalized()
	var z_ax: Vector3 = Vector3(z_out.x, 0.0, z_out.z).normalized()
	var y_ax: Vector3 = z_ax.cross(x_ax).normalized()
	if y_ax.y < 0.0:
		x_ax = -x_ax
		y_ax = -y_ax
	return Transform3D(Basis(x_ax, y_ax, z_ax), (p0 + p1) * 0.5)


func _st_tri_outward(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_hint: Vector3, col: Color) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	if n.dot(outward_hint) >= 0.0:
		n = n.normalized()
		st.set_color(col); st.set_normal(n); st.add_vertex(a)
		st.set_color(col); st.set_normal(n); st.add_vertex(b)
		st.set_color(col); st.set_normal(n); st.add_vertex(c)
	else:
		n = (-n).normalized()
		st.set_color(col); st.set_normal(n); st.add_vertex(a)
		st.set_color(col); st.set_normal(n); st.add_vertex(c)
		st.set_color(col); st.set_normal(n); st.add_vertex(b)


func _st_quad_outward(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	outward_hint: Vector3,
	col: Color
) -> void:
	_st_tri_outward(st, p0, p1, p2, outward_hint, col)
	_st_tri_outward(st, p0, p2, p3, outward_hint, col)


func _st_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, col: Color) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p1)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p0)
	st.set_color(col); st.set_normal(n); st.add_vertex(p2)
	st.set_color(col); st.set_normal(n); st.add_vertex(p3)


func _st_uv_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	uv3: Vector2
) -> void:
	var n: Vector3 = (p2 - p0).cross(p1 - p0).normalized()
	if n.length_squared() < 0.0001:
		n = Vector3.UP
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
	st.set_color(Color.WHITE); st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)


func _st_uv_quad_xf(st: SurfaceTool, xf: Transform3D, w: float, h: float, uv_rect: Rect2) -> void:
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var p0: Vector3 = xf * Vector3(-hw, -hh, 0.0)
	var p1: Vector3 = xf * Vector3(-hw, hh, 0.0)
	var p2: Vector3 = xf * Vector3(hw, hh, 0.0)
	var p3: Vector3 = xf * Vector3(hw, -hh, 0.0)
	_st_uv_quad(
		st, p0, p1, p2, p3,
		Vector2(uv_rect.position.x, uv_rect.end.y),
		Vector2(uv_rect.position.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.position.y),
		Vector2(uv_rect.end.x, uv_rect.end.y)
	)


func _st_uv_box(st: SurfaceTool, center: Vector3, size: Vector3, uv_rect: Rect2) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var u0 := Vector2(uv_rect.position.x, uv_rect.end.y)
	var u1 := Vector2(uv_rect.position.x, uv_rect.position.y)
	var u2 := Vector2(uv_rect.end.x, uv_rect.position.y)
	var u3 := Vector2(uv_rect.end.x, uv_rect.end.y)
	var v: Array[Vector3] = [
		center + Vector3(-hx, -hy, hz), center + Vector3(-hx, hy, hz),
		center + Vector3(hx, hy, hz), center + Vector3(hx, -hy, hz),
		center + Vector3(-hx, -hy, -hz), center + Vector3(-hx, hy, -hz),
		center + Vector3(hx, hy, -hz), center + Vector3(hx, -hy, -hz),
	]
	_st_uv_quad(st, v[0], v[1], v[2], v[3], u0, u1, u2, u3)
	_st_uv_quad(st, v[7], v[6], v[5], v[4], u0, u1, u2, u3)
	_st_uv_quad(st, v[3], v[2], v[6], v[7], u0, u1, u2, u3)
	_st_uv_quad(st, v[4], v[5], v[1], v[0], u0, u1, u2, u3)
	_st_uv_quad(st, v[1], v[5], v[6], v[2], u0, u1, u2, u3)
	_st_uv_quad(st, v[4], v[0], v[3], v[7], u0, u1, u2, u3)


func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_box_xf(st, Transform3D(Basis.from_euler(rot_euler), center), Vector3.ZERO, size, col)


func _st_box_xf(st: SurfaceTool, xf: Transform3D, local_center: Vector3, size: Vector3, col: Color) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var v: Array[Vector3] = [
		xf * (local_center + Vector3(-hx, -hy, hz)),
		xf * (local_center + Vector3(-hx, hy, hz)),
		xf * (local_center + Vector3(hx, hy, hz)),
		xf * (local_center + Vector3(hx, -hy, hz)),
		xf * (local_center + Vector3(-hx, -hy, -hz)),
		xf * (local_center + Vector3(-hx, hy, -hz)),
		xf * (local_center + Vector3(hx, hy, -hz)),
		xf * (local_center + Vector3(hx, -hy, -hz)),
	]
	_st_quad(st, v[0], v[1], v[2], v[3], col)
	_st_quad(st, v[7], v[6], v[5], v[4], col)
	_st_quad(st, v[3], v[2], v[6], v[7], col)
	_st_quad(st, v[4], v[5], v[1], v[0], col)
	_st_quad(st, v[1], v[5], v[6], v[2], col)
	_st_quad(st, v[4], v[0], v[3], v[7], col)


func _st_sandbag_xf(st: SurfaceTool, xf: Transform3D, c: Vector3, sx: float, sy: float, sz: float, col: Color) -> void:
	# Pillowed chamfered burlap sandbag (top narrower than belly -> organic military fortification look!)
	var bx: float = sx * 0.5
	var by: float = sy * 0.5
	var bz: float = sz * 0.5
	var tx: float = bx * 0.82
	var tz: float = bz * 0.78
	var b0: Vector3 = xf * (c + Vector3(-bx, -by, bz))
	var b1: Vector3 = xf * (c + Vector3(bx, -by, bz))
	var b2: Vector3 = xf * (c + Vector3(bx, -by, -bz))
	var b3: Vector3 = xf * (c + Vector3(-bx, -by, -bz))
	var t0: Vector3 = xf * (c + Vector3(-tx, by, tz))
	var t1: Vector3 = xf * (c + Vector3(tx, by, tz))
	var t2: Vector3 = xf * (c + Vector3(tx, by, -tz))
	var t3: Vector3 = xf * (c + Vector3(-tx, by, -tz))
	var col_top: Color = col.lightened(0.06)
	var col_side: Color = col.darkened(0.06)
	_st_quad_outward(st, t0, t3, t2, t1, xf.basis * Vector3.UP, col_top)
	_st_quad_outward(st, b0, t0, t1, b1, xf.basis * Vector3(0.0, 0.3, 1.0), col_side)
	_st_quad_outward(st, b2, t2, t3, b3, xf.basis * Vector3(0.0, 0.3, -1.0), col_side)
	_st_quad_outward(st, b1, t1, t2, b2, xf.basis * Vector3(1.0, 0.3, 0.0), col)
	_st_quad_outward(st, b3, t3, t0, b0, xf.basis * Vector3(-1.0, 0.3, 0.0), col)


func _st_cyl(
	st: SurfaceTool,
	center: Vector3,
	r_top: float,
	r_bot: float,
	height: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	_st_cyl_xf(st, Transform3D.IDENTITY, center, r_top, r_bot, height, col, segs, rot_euler)


func _st_cyl_xf(
	st: SurfaceTool,
	xf: Transform3D,
	local_center: Vector3,
	r_top: float,
	r_bot: float,
	height: float,
	col: Color,
	segs: int = 10,
	rot_euler: Vector3 = Vector3.ZERO
) -> void:
	var cxf := xf * Transform3D(Basis.from_euler(rot_euler), local_center)
	var y0: float = -height * 0.5
	var y1: float = height * 0.5
	var c_bot: Vector3 = cxf * Vector3(0.0, y0, 0.0)
	var c_top: Vector3 = cxf * Vector3(0.0, y1, 0.0)
	var n_bot: Vector3 = (cxf.basis * Vector3.DOWN).normalized()
	var n_top: Vector3 = (cxf.basis * Vector3.UP).normalized()
	for s: int in range(segs):
		var a0: float = (float(s) / float(segs)) * TAU
		var a1: float = (float(s + 1) / float(segs)) * TAU
		var p_b0: Vector3 = cxf * Vector3(cos(a0) * r_bot, y0, sin(a0) * r_bot)
		var p_b1: Vector3 = cxf * Vector3(cos(a1) * r_bot, y0, sin(a1) * r_bot)
		var p_t0: Vector3 = cxf * Vector3(cos(a0) * r_top, y1, sin(a0) * r_top)
		var p_t1: Vector3 = cxf * Vector3(cos(a1) * r_top, y1, sin(a1) * r_top)
		_st_quad(st, p_b1, p_t1, p_t0, p_b0, col)
		if r_top > 0.001:
			st.set_color(col); st.set_normal(n_top); st.add_vertex(c_top)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t0)
			st.set_color(col); st.set_normal(n_top); st.add_vertex(p_t1)
		if r_bot > 0.001:
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(c_bot)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b1)
			st.set_color(col); st.set_normal(n_bot); st.add_vertex(p_b0)


func _st_sphere(st: SurfaceTool, center: Vector3, radius: float, col: Color, segs: int = 10, rings: int = 6) -> void:
	for ri: int in range(rings):
		var p0: float = -PI * 0.5 + (float(ri) / float(rings)) * PI
		var p1: float = -PI * 0.5 + (float(ri + 1) / float(rings)) * PI
		var y0: float = sin(p0) * radius
		var r0: float = cos(p0) * radius
		var y1: float = sin(p1) * radius
		var r1: float = cos(p1) * radius
		for si: int in range(segs):
			var a0: float = (float(si) / float(segs)) * TAU
			var a1: float = (float(si + 1) / float(segs)) * TAU
			var v00: Vector3 = center + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var v10: Vector3 = center + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var v11: Vector3 = center + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var v01: Vector3 = center + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			_st_quad(st, v10, v11, v01, v00, col)


func _st_strut(st: SurfaceTool, a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var diff: Vector3 = b - a
	var seg_len: float = diff.length()
	if seg_len < 0.005:
		return
	var dir: Vector3 = diff / seg_len
	var up_ref: Vector3 = Vector3.RIGHT if absf(dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
	var x_ax: Vector3 = up_ref.cross(dir).normalized() * half_w
	var z_ax: Vector3 = dir.cross(x_ax).normalized() * half_w
	var a0: Vector3 = a - x_ax - z_ax
	var a1: Vector3 = a + x_ax - z_ax
	var a2: Vector3 = a + x_ax + z_ax
	var a3: Vector3 = a - x_ax + z_ax
	var b0: Vector3 = b - x_ax - z_ax
	var b1: Vector3 = b + x_ax - z_ax
	var b2: Vector3 = b + x_ax + z_ax
	var b3: Vector3 = b - x_ax + z_ax
	_st_quad(st, a0, b0, b1, a1, col)
	_st_quad(st, a1, b1, b2, a2, col)
	_st_quad(st, a2, b2, b3, a3, col)
	_st_quad(st, a3, b3, b0, a0, col)


func _append_s400_procedural_fallback_to_st(st_ch: SurfaceTool, st_cr: SurfaceTool) -> void:
	_append_mzkt_8x8_chassis(st_ch, Transform3D.IDENTITY, 12.2, 3.0)
	var c_olive := Color(0.32, 0.38, 0.28)
	var c_steel := Color(0.28, 0.31, 0.34)
	var c_red := Color(0.76, 0.22, 0.18)
	_st_box(st_cr, Vector3(0.0, 0.35, -3.6), Vector3(2.2, 0.26, 7.0), c_steel)
	for ofs: Vector2 in [Vector2(-0.65, 0.75), Vector2(0.65, 0.75), Vector2(-0.55, 1.65), Vector2(0.55, 1.65)]:
		_st_cyl(st_cr, Vector3(ofs.x, ofs.y, -3.8), 0.44, 0.44, 7.8, c_olive, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_cr, Vector3(ofs.x, ofs.y, -7.72), 0.42, 0.44, 0.18, c_red, 12, Vector3(PI * 0.5, 0.0, 0.0))


func _append_bastion_procedural_fallback_to_st(st_ch: SurfaceTool, st_cr: SurfaceTool) -> void:
	_append_mzkt_8x8_chassis(st_ch, Transform3D.IDENTITY, 12.2, 3.0)
	var c_olive := Color(0.30, 0.36, 0.28)
	var c_steel := Color(0.28, 0.31, 0.34)
	var c_red := Color(0.76, 0.22, 0.18)
	_st_box(st_cr, Vector3(0.0, 0.28, -3.9), Vector3(2.15, 0.28, 7.6), c_steel)
	for cx: float in [-0.62, 0.62]:
		_st_cyl(st_cr, Vector3(cx, 0.94, -4.1), 0.46, 0.46, 8.6, c_olive, 12, Vector3(PI * 0.5, 0.0, 0.0))
		_st_cyl(st_cr, Vector3(cx, 0.94, -8.42), 0.44, 0.46, 0.18, c_red, 12, Vector3(PI * 0.5, 0.0, 0.0))


# ==============================================================================
# HELPERS & CRISP FALLBACK BUILDERS (Metal-Safe PBR, Shadow OFF on high-poly GLB)
# ==============================================================================
func _try_instantiate_glb(res_path: String, parent: Node3D) -> bool:
	if not ResourceLoader.exists(res_path):
		return false
	var packed := load(res_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false
	parent.add_child(inst)
	_apply_metal_safe_mesh_flags(inst)
	return true


func _try_instantiate_parked_vehicle_glb(res_path: String, parent: Node3D, vis_end: float = 260.0) -> bool:
	if not ResourceLoader.exists(res_path):
		return false
	var packed := load(res_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false
	inst.set_meta("no_batch", true)
	parent.add_child(inst)

	# Compute exact minimum local Y across all mesh descendants so tires rest flush on parking slab (0 floating/sinking!)
	var min_y: float = INF
	var stack: Array[Array] = [[inst, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0] as Node
		var xf: Transform3D = item[1] as Transform3D
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = vis_end
			mi.visibility_range_end_margin = 30.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			mi.set_meta("no_batch", true)
			if mi.mesh != null:
				var aabb: AABB = mi.mesh.get_aabb()
				for ci: int in range(8):
					var corner: Vector3 = xf * aabb.get_endpoint(ci)
					if corner.y < min_y:
						min_y = corner.y
		for c in n.get_children():
			var next_xf: Transform3D = xf * (c as Node3D).transform if (c is Node3D) else xf
			stack.push_back([c, next_xf])

	if min_y < INF and absf(min_y) > 0.01 and absf(min_y) < 1.5:
		inst.position.y = -min_y
	return true


func _build_uaz469_fallback(parent: Node3D) -> void:
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_glass := WorldBuilderUtils.get_mat("glass_navy")
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 0.92, 0.15), Vector3(1.68, 0.68, 3.65), _m_olive, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.52, 0.45), Vector3(1.56, 0.62, 2.25), _m_olive_dark, false, false)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.48, -0.72), Vector3(1.44, 0.48, 0.05), m_glass, false, false)
	for wz: float in [-1.22, 1.22]:
		for sx: float in [-0.82, 0.82]:
			var wh := WorldBuilderUtils.add_cylinder(parent, Vector3(sx, 0.40, wz), 0.40, 0.40, 0.28, m_rubber, false, false, 10)
			wh.rotation.z = PI * 0.5


func _apply_metal_safe_mesh_flags(root_node: Node) -> void:
	# S-400, Bastion-P, PT-76 & BTR-60PB GLBs: shadows on primary hulls/tubes, tight LOD culling for distant town views!
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var is_major := mi.mesh != null and mi.get_aabb().size.length() >= 1.8
			mi.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if is_major
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			mi.visibility_range_end = 225.0 if is_major else 145.0
			mi.visibility_range_end_margin = 28.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for c in n.get_children():
			stack.push_back(c)


func _find_node_by_name(root_node: Node, target: String) -> Node3D:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and n.name == target:
			return n as Node3D
		for c in n.get_children():
			stack.push_back(c)
	return null


func _add_invisible_collider(parent: Node3D, local_pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = local_pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


func _build_s400_fallback(parent: Node3D) -> Node3D:
	_ensure_defense_shared_resources()
	var st_ch := SurfaceTool.new()
	st_ch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_s400_procedural_fallback_to_st(st_ch, st_cr)
	_append_tel_outriggers(st_ch, -2.15, 4.40, 1.48, 2.52)
	var ch_mesh: ArrayMesh = st_ch.commit()
	ch_mesh.surface_set_material(0, _m_vc_defense)
	var ch_mi := MeshInstance3D.new()
	ch_mi.name = "S400_FallbackChassis"
	ch_mi.mesh = ch_mesh
	ch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ch_mi.set_meta("no_batch", true)
	parent.add_child(ch_mi)

	var cr_mesh: ArrayMesh = st_cr.commit()
	cr_mesh.surface_set_material(0, _m_vc_defense)
	var cradle := MeshInstance3D.new()
	cradle.name = "LauncherCradle"
	cradle.mesh = cr_mesh
	cradle.position = Vector3(0.0, 1.88, 4.65)
	cradle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cradle.set_meta("no_batch", true)
	parent.add_child(cradle)
	return cradle


func _build_bastion_fallback(parent: Node3D) -> Node3D:
	_ensure_defense_shared_resources()
	var st_ch := SurfaceTool.new()
	st_ch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_cr := SurfaceTool.new()
	st_cr.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_bastion_procedural_fallback_to_st(st_ch, st_cr)
	_append_tel_outriggers(st_ch, -2.05, 4.55, 1.48, 2.52)
	var ch_mesh: ArrayMesh = st_ch.commit()
	ch_mesh.surface_set_material(0, _m_vc_defense)
	var ch_mi := MeshInstance3D.new()
	ch_mi.name = "BastionP_FallbackChassis"
	ch_mi.mesh = ch_mesh
	ch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ch_mi.set_meta("no_batch", true)
	parent.add_child(ch_mi)

	var cr_mesh: ArrayMesh = st_cr.commit()
	cr_mesh.surface_set_material(0, _m_vc_defense)
	var cradle := MeshInstance3D.new()
	cradle.name = "LauncherCradle"
	cradle.mesh = cr_mesh
	cradle.position = Vector3(0.0, 1.92, 4.60)
	cradle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cradle.set_meta("no_batch", true)
	parent.add_child(cradle)
	return cradle


func _build_pt76_fallback(parent: Node3D) -> void:
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.02, 0.0), Vector3(3.1, 0.92, 6.8), _m_olive, false, true)
	WorldBuilderUtils.add_box(parent, Vector3(-1.35, 0.45, 0.0), Vector3(0.48, 0.9, 5.8), m_rubber, false, false)
	WorldBuilderUtils.add_box(parent, Vector3( 1.35, 0.45, 0.0), Vector3(0.48, 0.9, 5.8), m_rubber, false, false)
	WorldBuilderUtils.add_cylinder(parent, Vector3(0.0, 1.85, -0.4), 0.92, 1.24, 0.72, _m_olive, false, true, 14)
	var gun := WorldBuilderUtils.add_cylinder(parent, Vector3(0.0, 1.90, -3.4), 0.08, 0.09, 4.2, m_steel, false, false, 10)
	gun.rotation.x = PI * 0.5


func _build_btr60_fallback(parent: Node3D) -> void:
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.32, 0.0), Vector3(2.8, 1.25, 7.3), _m_olive, false, true)
	WorldBuilderUtils.add_cylinder(parent, Vector3(0.0, 2.22, -0.9), 0.58, 0.72, 0.55, _m_olive_dark, false, true, 12)
	var gun := WorldBuilderUtils.add_cylinder(parent, Vector3(0.0, 2.25, -2.35), 0.05, 0.06, 2.2, m_steel, false, false, 8)
	gun.rotation.x = PI * 0.5
	for wz in [-2.35, -0.82, 0.82, 2.35]:
		for sx in [-1.35, 1.35]:
			var wh := WorldBuilderUtils.add_cylinder(parent, Vector3(sx, 0.62, wz), 0.62, 0.62, 0.42, m_rubber, false, false, 12)
			wh.rotation.z = PI * 0.5
