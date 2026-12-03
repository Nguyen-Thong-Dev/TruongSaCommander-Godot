extends Node3D
class_name MarineBaseAndDefense

## Marine Brigade 147 Base (x in [148,246], z in [-245.5,-150.5]),
## 2x S-400 Triumpf Air Defense Sites (NW (-218,-286) & NE (212,-286)),
## K-300P Bastion-P Coastal Missile Battery (SE (168,-130), cleanly East of Chief's House x<=132),
## plus automated 14:00-14:30 & manual [E] Combat Readiness Trigger System.
## Strictly 0 dynamic lights (emissive beacons + lightweight welding GPUParticles3D).

signal combat_alert_changed(active: bool, source_name: String)

const GROUND_Y: float = 2.46
const PAD_Y: float = 2.48
const DRILL_START_HOUR: float = 14.0
const DRILL_END_HOUR: float = 14.5
const ELEVATE_SPEED_DEG: float = 22.0
const STOW_SPEED_DEG: float = 18.0

var occluder_boxes: Array[AABB] = []

var _launcher_cradles: Array[Node3D] = []
var _radars: Array[Node3D] = []
var _radar_speeds: PackedFloat32Array = PackedFloat32Array()
var _alert_beacon_mat: StandardMaterial3D = null
var _station_lamp_mat: StandardMaterial3D = null
var _welding_arc_mesh: MeshInstance3D = null
var _welding_particles: GPUParticles3D = null
var _game_state: Node = null

var _manual_alert_remaining: float = 0.0
var _alert_source: String = ""
var _alert_active: bool = false
var _current_elev_deg: float = 0.0
var _anim_t: float = 0.0

## Reusable PBR materials specific to military defense structures (0 per-frame allocs)
var _m_olive: StandardMaterial3D = null
var _m_olive_dark: StandardMaterial3D = null
var _m_camo: StandardMaterial3D = null
var _m_sand: StandardMaterial3D = null
var _m_weld_arc: StandardMaterial3D = null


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
	_game_state = get_node_or_null("/root/GameState")
	_init_military_materials()
	_build_marine_brigade_147_base()
	_build_s400_site("S400_Site_NW", Vector3(-218.0, GROUND_Y, -286.0), 0.0, false)
	_build_s400_site("S400_Site_NE", Vector3(212.0, GROUND_Y, -286.0), 0.0, true)
	_build_bastion_se_site()
	_register_inspection_stations()
	for r in _radars:
		if r != null:
			WorldBuilderUtils.batch_static_meshes(r, 0.0)
			r.set_meta("no_batch", true)
	for c in _launcher_cradles:
		if c != null:
			WorldBuilderUtils.batch_static_meshes(c, 0.0)
			c.set_meta("no_batch", true)
	if _welding_arc_mesh != null:
		_welding_arc_mesh.set_meta("no_batch", true)
	for dyn_name: String in ["PT76_AmphibiousTank", "BTR60PB_GarageAPC", "S400_TEL", "BastionP_TEL_1", "BastionP_TEL_2"]:
		var dn := _find_node_by_name(self, dyn_name)
		if dn != null:
			dn.set_meta("no_batch", true)
	WorldBuilderUtils.batch_static_meshes(self, 150.0)


func _process(delta: float) -> void:
	_anim_t += delta
	var cur_time: float = float(_game_state.get("time_of_day")) if _game_state != null else 6.75
	var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var cur_storm: float = float(_game_state.get("storm_factor")) if _game_state != null else 0.0

	# 1. Update combat readiness alert state (manual trigger OR 14:00-14:30 daily drill)
	if _manual_alert_remaining > 0.0:
		_manual_alert_remaining = maxf(0.0, _manual_alert_remaining - delta)
	var is_daily_drill := (
		cur_time >= DRILL_START_HOUR
		and cur_time < DRILL_END_HOUR
	)
	var now_active := (_manual_alert_remaining > 0.0) or is_daily_drill
	if now_active != _alert_active:
		_alert_active = now_active
		var src := _alert_source if _manual_alert_remaining > 0.0 else "Diễn tập SSCĐ 14:00"
		if not _alert_active:
			src = "Trực ban thường xuyên"
		combat_alert_changed.emit(_alert_active, src)

	# 2. Smooth hydraulic launcher canister elevation (0 deg stowed <-> 90 deg vertical launch)
	var target_deg := 90.0 if _alert_active else 0.0
	var rate := ELEVATE_SPEED_DEG if target_deg > _current_elev_deg else STOW_SPEED_DEG
	_current_elev_deg = move_toward(_current_elev_deg, target_deg, rate * delta)
	var elev_rad := deg_to_rad(_current_elev_deg)
	for i in range(_launcher_cradles.size()):
		var cradle := _launcher_cradles[i]
		if cradle != null:
			cradle.rotation.x = elev_rad

	# 3. Continuously spin 91N6E & Monolit-B phased-array radars (faster during combat alert)
	var radar_mult := 2.1 if _alert_active else 1.0
	for i in range(_radars.size()):
		var rad := _radars[i]
		if rad != null:
			rad.rotation.y += _radar_speeds[i] * radar_mult * delta

	# 4. Flashing red combat-alert beacons (emissive only, 0 OmniLight!)
	if _alert_beacon_mat != null:
		if _alert_active:
			var pulse := 0.5 + 0.5 * sin(_anim_t * TAU * 2.6)
			_alert_beacon_mat.emission_energy_multiplier = lerpf(0.35, 6.2, pulse)
		else:
			_alert_beacon_mat.emission_energy_multiplier = 0.28 + cur_night * 0.55

	if _station_lamp_mat != null:
		if _alert_active:
			var sp := 0.5 + 0.5 * sin(_anim_t * TAU * 2.6)
			_station_lamp_mat.albedo_color = Color(0.95, 0.14, 0.10)
			_station_lamp_mat.emission = Color(1.0, 0.16, 0.10)
			_station_lamp_mat.emission_energy_multiplier = lerpf(1.2, 4.5, sp)
		else:
			_station_lamp_mat.albedo_color = Color(0.16, 0.85, 0.36)
			_station_lamp_mat.emission = Color(0.18, 0.95, 0.42)
			_station_lamp_mat.emission_energy_multiplier = 1.4

	# 5. Intermittent garage welding arc flicker & sparks (daytime/maintenance hours)
	if _welding_arc_mesh != null and _welding_particles != null:
		var duty_hour := cur_time >= 6.0 and cur_time <= 19.5
		var burst := sin(_anim_t * 1.15) > -0.15
		var spark_on := duty_hour and burst and cur_storm < 0.7
		_welding_particles.emitting = spark_on
		_welding_arc_mesh.visible = spark_on
		if spark_on and _m_weld_arc != null:
			var flicker := 2.5 + absf(sin(_anim_t * 43.0) * cos(_anim_t * 29.0)) * 5.5
			_m_weld_arc.emission_energy_multiplier = flicker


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
	_alert_beacon_mat.emission_enabled = true
	_alert_beacon_mat.emission = Color(1.0, 0.12, 0.08)
	_alert_beacon_mat.emission_energy_multiplier = 0.35

	_station_lamp_mat = StandardMaterial3D.new()
	_station_lamp_mat.albedo_color = Color(0.16, 0.85, 0.36)
	_station_lamp_mat.emission_enabled = true
	_station_lamp_mat.emission = Color(0.18, 0.95, 0.42)
	_station_lamp_mat.emission_energy_multiplier = 1.4

	_m_weld_arc = StandardMaterial3D.new()
	_m_weld_arc.albedo_color = Color(0.95, 0.98, 1.0)
	_m_weld_arc.emission_enabled = true
	_m_weld_arc.emission = Color(0.72, 0.88, 1.0)
	_m_weld_arc.emission_energy_multiplier = 5.0
	_m_weld_arc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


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

	# Base concrete compound apron & central East-West access lane connecting to West Gate (tiered 0.015m -> 0 Z-fighting)
	WorldBuilderUtils.add_slab(root, 148.5, 245.5, -245.0, -151.0, GROUND_Y, 0.08, m_conc, false)
	WorldBuilderUtils.add_slab(root, 148.0, 218.0, -206.0, -192.0, PAD_Y, 0.06, m_road, false)
	WorldBuilderUtils.add_slab(root, 168.0, 214.0, -219.0, -206.0, PAD_Y + 0.015, 0.06, m_conc, false)

	# Perimeter fence posts & rails via MultiMeshInstance3D (leaving wide gate z in [-197.5, -186.5] open!)
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.24, 2.35, 0.24)
	post_mesh.material = m_white
	var post_xforms: Array[Transform3D] = []

	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(1.0, 1.95, 0.10)
	panel_mesh.material = _m_olive_dark
	var panel_xforms: Array[Transform3D] = []

	# North & South fences (z = -245.5 & z = -150.5, x in [148..246])
	for fz in [-245.5, -150.5]:
		for fx in range(148, 248, 6):
			var x0 := float(fx)
			post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(x0, GROUND_Y + 1.18, fz)))
			if fx + 6 <= 246:
				panel_xforms.append(Transform3D(
					Basis.IDENTITY.scaled(Vector3(5.8, 1.0, 1.0)),
					Vector3(x0 + 3.0, GROUND_Y + 1.05, fz)
				))
	# East fence (x = 246.0, z in [-245.5..-150.5])
	for fz_i in range(-245, -149, 6):
		var z0 := float(fz_i)
		post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(246.0, GROUND_Y + 1.18, z0)))
		if fz_i + 6 <= -150:
			var b := Basis.from_euler(Vector3(0.0, PI * 0.5, 0.0)).scaled(Vector3(5.8, 1.0, 1.0))
			panel_xforms.append(Transform3D(b, Vector3(246.0, GROUND_Y + 1.05, z0 + 3.0)))
	# West fence (x = 148.5), skipping open gate span z in [-198.5, -185.5]
	for fz_i in range(-245, -149, 6):
		var z0 := float(fz_i)
		if z0 > -199.5 and z0 < -184.5:
			continue
		post_xforms.append(Transform3D(Basis.IDENTITY, Vector3(148.5, GROUND_Y + 1.18, z0)))
		var z_mid := z0 + 3.0
		if z_mid > -199.0 and z_mid < -185.0:
			continue
		if fz_i + 6 <= -150:
			var b := Basis.from_euler(Vector3(0.0, PI * 0.5, 0.0)).scaled(Vector3(5.8, 1.0, 1.0))
			panel_xforms.append(Transform3D(b, Vector3(148.5, GROUND_Y + 1.05, z_mid)))

	WorldBuilderUtils.create_multimesh(root, "MarineBaseFencePosts", post_mesh, post_xforms, false, 380.0)
	WorldBuilderUtils.create_multimesh(root, "MarineBaseFencePanels", panel_mesh, panel_xforms, false, 340.0)

	# Invisible solid static fence colliders on layer 1 (keeping gate z in [-197.5, -186.5] completely unobstructed!)
	_add_invisible_collider(root, Vector3(197.0, GROUND_Y + 1.2, -245.5), Vector3(98.0, 2.4, 0.4))
	_add_invisible_collider(root, Vector3(197.0, GROUND_Y + 1.2, -150.5), Vector3(98.0, 2.4, 0.4))
	_add_invisible_collider(root, Vector3(246.0, GROUND_Y + 1.2, -198.0), Vector3(0.4, 2.4, 95.0))
	_add_invisible_collider(root, Vector3(148.5, GROUND_Y + 1.2, -222.0), Vector3(0.4, 2.4, 47.0))
	_add_invisible_collider(root, Vector3(148.5, GROUND_Y + 1.2, -168.0), Vector3(0.4, 2.4, 35.0))

	# ---- A1. West Entrance Gate at (149.4, 2.48, -192.0) ----
	var gate := Node3D.new()
	gate.name = "WestEntranceGate"
	gate.position = Vector3(149.4, PAD_Y, -192.0)
	root.add_child(gate)
	# Wide twin naval pillars at z = +-6.4 -> 11.4m wide clear vehicle & NPC passage!
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 3.2, -6.4), Vector3(1.5, 6.4, 1.5), m_white, true, true)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 3.2,  6.4), Vector3(1.5, 6.4, 1.5), m_white, true, true)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 0.65, -6.4), Vector3(1.75, 1.3, 1.75), m_steel, false, false)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 0.65,  6.4), Vector3(1.75, 1.3, 1.75), m_steel, false, false)
	# Overhead crimson & gold Brigade 147 naval signboard arch (bottom clearance = 5.6m!)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 6.45, 0.0), Vector3(1.1, 1.7, 14.8), m_red, false, true)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 7.38, 0.0), Vector3(1.3, 0.24, 15.2), m_gold, false, false)
	WorldBuilderUtils.add_box(gate, Vector3(0.0, 5.56, 0.0), Vector3(1.3, 0.18, 15.2), m_gold, false, false)
	# Golden Naval Star crest centered atop arch + High-res Brigade 147 Signboard (West & East faces)
	WorldBuilderUtils.add_cylinder(gate, Vector3(0.0, 8.15, 0.0), 0.72, 0.72, 0.26, m_gold, false, false, 12)
	WorldBuilderUtils.add_sign_panel(gate, Vector3(-0.57, 6.45, 0.0), Vector2(6.8, 1.7), "sign_brigade_147.png", -PI * 0.5)
	WorldBuilderUtils.add_sign_panel(gate, Vector3( 0.57, 6.45, 0.0), Vector2(6.8, 1.7), "sign_brigade_147.png",  PI * 0.5)
	# Guard Booth tucked neatly North of gate clearance (z = -8.6 -> world z = -200.6, clear of BTR x=156 lane)
	WorldBuilderUtils.add_box(gate, Vector3(2.0, 1.55, -8.6), Vector3(3.0, 3.1, 3.0), m_cream, true, true)
	WorldBuilderUtils.add_hip_roof(gate, Vector3(2.0, 3.1, -8.6), 3.0, 3.0, 0.95, m_roof, 0.45, true)
	WorldBuilderUtils.add_recessed_window(gate, Vector3(0.50, 1.85, -8.6), -PI * 0.5, 1.75, 1.15, false, false)
	WorldBuilderUtils.add_recessed_window(gate, Vector3(2.0, 1.85, -7.10), 0.0, 1.75, 1.15, false, false)
	WorldBuilderUtils.add_framed_doorway(gate, Vector3(3.50, 0.0, -8.6), PI * 0.5, 1.05, 2.25, false, "wood", false, false)
	# Raised barrier arm (open upward 74 deg so vehicles roll smoothly through!)
	var bar_arm := WorldBuilderUtils.add_box(gate, Vector3(1.2, 3.6, -5.2), Vector3(0.14, 5.2, 0.14), m_red, false, false)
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
	WorldBuilderUtils.add_box(brk, Vector3(0.0, 7.95, 8.80), Vector3(9.8, 0.18, 0.08), m_gold, false, false)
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
	if not _try_instantiate_glb("res://assets/models/BTR60PB.glb", btr_anchor):
		_build_btr60_fallback(btr_anchor)
	_add_invisible_collider(btr_anchor, Vector3(0.0, 1.25, 0.0), Vector3(3.0, 2.5, 7.6))

	# Lightweight maintenance welding sparks (GPUParticles3D, 0 OmniLight!) beside PT-76 hull
	_setup_welding_sparks(gar, Vector3(-2.4, 1.35, -4.4))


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
# 2. S-400 TRIUMPF AIR DEFENSE SITES (NW (-218, -286) & NE (212, -286))
# ==============================================================================
func _build_s400_site(site_name: String, world_pos: Vector3, yaw_rad: float, mirror_east: bool) -> void:
	var site := Node3D.new()
	site.name = site_name
	site.position = world_pos
	add_child(site)

	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_win := WorldBuilderUtils.get_mat("window_glow")

	# Concrete battery pad (30m x 26m -> strictly inside x in [-233,-203] NW / [197,227] NE)
	WorldBuilderUtils.add_box(site, Vector3(0.0, 0.04, 0.0), Vector3(29.0, 0.08, 25.4), m_dark, false, false)

	# U-shaped reinforced concrete blast revetment berms around TEL launcher
	# Open side faces inward toward inspection station (+X for NW site, -X for NE site)
	var sign_x := 1.0 if mirror_east else -1.0
	var back_x := sign_x * 11.4
	WorldBuilderUtils.add_box(site, Vector3(back_x, 1.75, 0.0), Vector3(2.2, 3.5, 24.4), m_conc, true, true)
	WorldBuilderUtils.add_box(site, Vector3(0.0, 1.75, -11.4), Vector3(25.0, 3.5, 2.0), m_conc, true, true)
	WorldBuilderUtils.add_box(site, Vector3(0.0, 1.75,  11.4), Vector3(25.0, 3.5, 2.0), m_conc, true, true)
	occluder_boxes.append(AABB(
		Vector3(world_pos.x + back_x - 1.1, world_pos.y, world_pos.z - 11.5),
		Vector3(2.2, 3.4, 23.0)
	))

	# Overhead camouflage netting canopy (4 corner poles + split open-center camo panels for 90 deg missile launch!)
	var tel_x := sign_x * 4.4
	var tel_z := -1.2
	for px in [-4.2, 4.2]:
		for pz in [-6.8, 6.2]:
			WorldBuilderUtils.add_cylinder(site, Vector3(tel_x + px, 3.4, tel_z + pz), 0.14, 0.16, 6.8, m_steel, true, false, 8)
	# Twin flanking camo strips leaving central vertical launch slot clear for elevating 4 canisters
	WorldBuilderUtils.add_box(site, Vector3(tel_x - 3.1, 6.75, tel_z - 0.3), Vector3(2.4, 0.12, 13.2), _m_camo, false, false)
	WorldBuilderUtils.add_box(site, Vector3(tel_x + 3.1, 6.75, tel_z - 0.3), Vector3(2.4, 0.12, 13.2), _m_camo, false, false)
	WorldBuilderUtils.add_box(site, Vector3(tel_x, 6.75, tel_z - 5.6), Vector3(4.0, 0.12, 2.4), _m_camo, false, false)

	# S-400 8x8 TEL Launcher (S400_TEL.glb + animated 4-canister LauncherCradle), facing North toward sea
	var tel := Node3D.new()
	tel.name = "S400_TEL"
	tel.set_meta("no_batch", true)
	tel.position = Vector3(tel_x, 0.08, tel_z)
	tel.rotation.y = yaw_rad
	site.add_child(tel)
	if _try_instantiate_glb("res://assets/models/S400_TEL.glb", tel):
		var cradle := _find_node_by_name(tel, "LauncherCradle")
		if cradle != null:
			_launcher_cradles.append(cradle)
	else:
		var fb_cradle := _build_s400_fallback(tel)
		_launcher_cradles.append(fb_cradle)
	_add_invisible_collider(tel, Vector3(0.0, 1.9, 0.0), Vector3(3.4, 3.8, 12.6))

	# 91N6E "Big Bird" Continuously Spinning Phased-Array Radar Truck (cleanly offset on inner flank)
	var radar_x := -sign_x * 4.4
	var radar_z := -3.6
	_build_91n6e_radar_truck(site, Vector3(radar_x, 0.08, radar_z), 0.0)

	# 55K6E Mobile Command Post Truck parked perpendicular on South flank
	var cmd_x := -sign_x * 4.4
	var cmd_z := 6.2
	_build_command_truck(site, Vector3(cmd_x, 0.08, cmd_z), sign_x * PI * 0.5, m_win)

	# 2 Flashing Red Combat-Alert Beacons on blast-wall corner masts (0 dynamic lights!)
	var beacon_x := -sign_x * 11.4
	_add_alert_beacon_mast(site, Vector3(beacon_x, 3.5, -11.2))
	_add_alert_beacon_mast(site, Vector3(beacon_x, 3.5,  11.2))


func _build_91n6e_radar_truck(parent: Node3D, local_pos: Vector3, yaw_rad: float) -> void:
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")

	var trk := Node3D.new()
	trk.name = "Radar91N6E"
	trk.position = local_pos
	trk.rotation.y = yaw_rad
	parent.add_child(trk)

	# 8x8 heavy chassis + cab + radar generator cabin
	WorldBuilderUtils.add_box(trk, Vector3(0.0, 1.35, 0.0), Vector3(2.85, 0.72, 9.6), _m_olive_dark, true, true)
	WorldBuilderUtils.add_box(trk, Vector3(0.0, 2.35, -3.4), Vector3(2.8, 1.55, 2.4), _m_olive, true, true)
	WorldBuilderUtils.add_box(trk, Vector3(0.0, 2.45, 1.2), Vector3(2.75, 1.65, 5.2), _m_olive, true, true)
	for wz in [-3.4, -1.6, 1.6, 3.4]:
		for sx in [-1.35, 1.35]:
			var wh := WorldBuilderUtils.add_cylinder(trk, Vector3(sx, 0.66, wz), 0.66, 0.66, 0.48, m_rubber, false, false, 12)
			wh.rotation.z = PI * 0.5
	# Rotating 91N6E double-sided phased-array billboard radar
	WorldBuilderUtils.add_cylinder(trk, Vector3(0.0, 3.85, 1.2), 0.55, 0.75, 1.25, m_steel, false, false, 10)
	var spin_pivot := Node3D.new()
	spin_pivot.name = "Radar91N6EPivot"
	spin_pivot.position = Vector3(0.0, 5.55, 1.2)
	trk.add_child(spin_pivot)
	WorldBuilderUtils.add_box(spin_pivot, Vector3(0.0, 0.0, 0.0), Vector3(5.4, 2.35, 0.55), _m_olive, false, true)
	WorldBuilderUtils.add_box(spin_pivot, Vector3(0.0, 0.0, 0.30), Vector3(4.8, 1.95, 0.08), m_white, false, false)
	WorldBuilderUtils.add_box(spin_pivot, Vector3(0.0, 0.0, -0.30), Vector3(4.8, 1.95, 0.08), m_steel, false, false)
	WorldBuilderUtils.add_box(spin_pivot, Vector3(0.0, 1.48, 0.0), Vector3(2.8, 0.28, 0.22), m_steel, false, false)
	_radars.append(spin_pivot)
	_radar_speeds.append(1.15)


func _build_command_truck(parent: Node3D, local_pos: Vector3, yaw_rad: float, m_win: Material) -> void:
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")

	var cmd := Node3D.new()
	cmd.name = "CommandTruck55K6E"
	cmd.position = local_pos
	cmd.rotation.y = yaw_rad
	parent.add_child(cmd)

	WorldBuilderUtils.add_box(cmd, Vector3(0.0, 1.2, 0.0), Vector3(2.6, 0.55, 7.6), _m_olive_dark, true, true)
	WorldBuilderUtils.add_box(cmd, Vector3(0.0, 2.15, -2.5), Vector3(2.5, 1.45, 2.1), _m_olive, true, true)
	WorldBuilderUtils.add_box(cmd, Vector3(0.0, 2.55, 1.2), Vector3(2.65, 2.15, 4.6), _m_olive, true, true)
	WorldBuilderUtils.add_box(cmd, Vector3(1.35, 2.65, 1.2), Vector3(0.08, 0.65, 1.8), m_win, false, false)
	# Telescopic comms mast on shelter roof
	WorldBuilderUtils.add_cylinder(cmd, Vector3(0.6, 5.2, 2.6), 0.06, 0.10, 3.6, m_steel, false, false, 8)
	WorldBuilderUtils.add_box(cmd, Vector3(0.6, 6.9, 2.6), Vector3(1.2, 0.12, 0.12), m_steel, false, false)
	for wz in [-2.5, 0.8, 2.5]:
		for sx in [-1.22, 1.22]:
			var wh := WorldBuilderUtils.add_cylinder(cmd, Vector3(sx, 0.58, wz), 0.58, 0.58, 0.42, m_rubber, false, false, 10)
			wh.rotation.z = PI * 0.5


# ==============================================================================
# 3. K-300P BASTION-P COASTAL MISSILE BATTERY (SE (168, 2.46, -130), East of x=132)
# ==============================================================================
func _build_bastion_se_site() -> void:
	var site := Node3D.new()
	site.name = "BastionP_Site_SE"
	site.position = Vector3(168.0, GROUND_Y, -130.0)
	add_child(site)

	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")

	# Coastal concrete firing pad (30m x 26m -> x in [153, 183], z in [-143, -117], >=21m East of Chief's House x<=132!)
	WorldBuilderUtils.add_box(site, Vector3(0.0, 0.04, 0.0), Vector3(30.0, 0.08, 26.0), m_dark, false, false)

	# Protective North & West concrete blast walls (open SE toward East Sea!)
	WorldBuilderUtils.add_box(site, Vector3(0.0, 1.65, -12.0), Vector3(28.0, 3.3, 1.8), m_conc, true, true)
	WorldBuilderUtils.add_box(site, Vector3(-13.8, 1.65, 1.0), Vector3(1.8, 3.3, 24.0), m_conc, true, true)
	occluder_boxes.append(AABB(Vector3(154.2, GROUND_Y, -142.8), Vector3(27.0, 3.2, 1.8)))

	# 2x MZKT-7930 Bastion-P TEL Launchers facing South-East out to sea (each elevates 2x P-800 Oniks 0° -> 90°)
	var tel_offsets: Array[Vector3] = [
		Vector3(-4.8, 0.08, 3.2),
		Vector3( 4.8, 0.08, 3.2),
	]
	for ti in range(tel_offsets.size()):
		var btel := Node3D.new()
		btel.name = "BastionP_TEL_%d" % (ti + 1)
		btel.position = tel_offsets[ti]
		btel.rotation.y = PI * 0.90  # Nose aimed SSE toward open ocean
		site.add_child(btel)
		if _try_instantiate_glb("res://assets/models/BastionP_TEL.glb", btel):
			var cradle := _find_node_by_name(btel, "LauncherCradle")
			if cradle != null:
				_launcher_cradles.append(cradle)
		else:
			var fb_cradle := _build_bastion_fallback(btel)
			_launcher_cradles.append(fb_cradle)
		_add_invisible_collider(btel, Vector3(0.0, 1.9, 0.0), Vector3(3.4, 3.8, 12.6))

	# Monolit-B Coastal Over-the-Horizon Radar Truck (NW quadrant of Bastion pad, aligned E-W clear of TELs)
	var mono := Node3D.new()
	mono.name = "MonolitB_RadarTruck"
	mono.position = Vector3(-6.8, 0.08, -7.8)
	mono.rotation.y = PI * 0.5
	site.add_child(mono)
	WorldBuilderUtils.add_box(mono, Vector3(0.0, 1.25, 0.0), Vector3(2.7, 0.62, 8.6), _m_olive_dark, true, true)
	WorldBuilderUtils.add_box(mono, Vector3(0.0, 2.25, -2.9), Vector3(2.65, 1.5, 2.2), _m_olive, true, true)
	WorldBuilderUtils.add_box(mono, Vector3(0.0, 2.45, 1.3), Vector3(2.65, 1.85, 4.6), _m_olive, true, true)
	WorldBuilderUtils.add_cylinder(mono, Vector3(0.0, 4.2, 1.5), 0.72, 0.85, 1.8, _m_olive_dark, false, false, 12)
	var mono_pivot := Node3D.new()
	mono_pivot.name = "MonolitB_RadarPivot"
	mono_pivot.position = Vector3(0.0, 5.55, 1.5)
	mono.add_child(mono_pivot)
	# Iconic Monolit-B dome + dual passive/active coastal radar bar
	WorldBuilderUtils.add_cylinder(mono_pivot, Vector3(0.0, 0.0, 0.0), 1.35, 1.45, 1.4, m_white, false, true, 14)
	WorldBuilderUtils.add_box(mono_pivot, Vector3(0.0, 1.05, 0.0), Vector3(4.2, 0.42, 0.35), m_steel, false, false)
	_radars.append(mono_pivot)
	_radar_speeds.append(1.42)
	for wz in [-2.8, -1.0, 1.4, 3.0]:
		for sx in [-1.28, 1.28]:
			var wh := WorldBuilderUtils.add_cylinder(mono, Vector3(sx, 0.62, wz), 0.62, 0.62, 0.44, m_rubber, false, false, 10)
			wh.rotation.z = PI * 0.5

	# K-342P Transloader / Reloader Truck (NE quadrant of Bastion pad, aligned E-W cleanly separated from Monolit-B)
	var reloader := Node3D.new()
	reloader.name = "K342P_ReloaderTruck"
	reloader.position = Vector3(6.4, 0.08, -7.8)
	reloader.rotation.y = -PI * 0.5
	site.add_child(reloader)
	WorldBuilderUtils.add_box(reloader, Vector3(0.0, 1.25, 0.0), Vector3(2.8, 0.62, 10.8), _m_olive_dark, true, true)
	WorldBuilderUtils.add_box(reloader, Vector3(0.0, 2.2, -3.9), Vector3(2.8, 1.45, 2.4), _m_olive, true, true)
	# Twin spare Oniks transport canisters + hydraulic reload jib crane
	for cx in [-0.62, 0.62]:
		var tube := WorldBuilderUtils.add_cylinder(reloader, Vector3(cx, 2.25, 1.1), 0.44, 0.44, 7.2, _m_olive, false, true, 12)
		tube.rotation.x = PI * 0.5
	var jib := WorldBuilderUtils.add_box(reloader, Vector3(1.15, 3.6, -1.8), Vector3(0.32, 0.32, 4.8), m_steel, false, false)
	jib.rotation.x = 0.45
	for wz in [-3.8, -2.0, 1.6, 3.4]:
		for sx in [-1.32, 1.32]:
			var wh := WorldBuilderUtils.add_cylinder(reloader, Vector3(sx, 0.68, wz), 0.68, 0.68, 0.48, m_rubber, false, false, 10)
			wh.rotation.z = PI * 0.5

	# Flashing red combat-alert beacons on Bastion-P blast walls
	_add_alert_beacon_mast(site, Vector3(-13.6, 3.3, -11.8))
	_add_alert_beacon_mast(site, Vector3( 13.2, 3.3, -11.8))


func _add_alert_beacon_mast(parent: Node3D, base_pos: Vector3) -> void:
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	WorldBuilderUtils.add_cylinder(parent, base_pos + Vector3(0.0, 1.35, 0.0), 0.08, 0.11, 2.7, m_steel, false, false, 8)
	var dome := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	sm.radial_segments = 10
	sm.rings = 6
	sm.material = _alert_beacon_mat
	dome.mesh = sm
	dome.position = base_pos + Vector3(0.0, 2.85, 0.0)
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(dome)


# ==============================================================================
# 4. COMBAT READINESS [E] INSPECTION STATIONS (Group: "interactable_stations")
# ==============================================================================
func _register_inspection_stations() -> void:
	var specs: Array[Array] = [
		["InspectStation_S400_NW", "Trận địa S-400 Tây Bắc", Vector3(-203.4, PAD_Y, -285.5), PI * 0.5],
		["InspectStation_S400_NE", "Trận địa S-400 Đông Bắc", Vector3(197.4, PAD_Y, -286.5), -PI * 0.5],
		["InspectStation_Bastion_SE", "Trận địa Bastion-P Đông Nam", Vector3(159.9, PAD_Y, -138.1), PI * 0.25],
	]
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")

	for sp in specs:
		var stn := DefenseInspectionStation.new()
		stn.name = sp[0]
		stn.station_title = sp[1]
		stn.station_world_pos = sp[2]
		stn.interact_radius = 5.0
		stn.defense_owner = self
		stn.position = sp[2]
		stn.rotation.y = sp[3]
		add_child(stn)

		# Visible tactical inspection podium + glowing status beacon lamp
		WorldBuilderUtils.add_box(stn, Vector3(0.0, 0.55, 0.0), Vector3(0.95, 1.1, 0.72), m_conc, true, true)
		var desk := WorldBuilderUtils.add_box(stn, Vector3(0.0, 1.18, 0.04), Vector3(0.88, 0.14, 0.62), m_steel, false, false)
		desk.rotation.x = 0.35
		WorldBuilderUtils.add_box(stn, Vector3(0.0, 1.24, 0.06), Vector3(0.36, 0.08, 0.24), m_red, false, false)
		WorldBuilderUtils.add_box(stn, Vector3(0.0, 0.65, 0.38), Vector3(0.70, 0.42, 0.04), m_red, false, false)
		WorldBuilderUtils.add_box(stn, Vector3(0.0, 0.65, 0.41), Vector3(0.58, 0.10, 0.03), m_gold, false, false)
		# Tall corner indicator post with live green/flashing-red lamp
		WorldBuilderUtils.add_cylinder(stn, Vector3(0.42, 1.65, -0.25), 0.045, 0.055, 1.2, m_steel, false, false, 8)
		WorldBuilderUtils.add_cylinder(stn, Vector3(0.42, 2.32, -0.25), 0.14, 0.14, 0.24, _station_lamp_mat, false, false, 10)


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
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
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
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.35, 0.0), Vector3(2.9, 0.85, 11.8), _m_olive_dark, false, true)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 2.35, -4.6), Vector3(2.85, 1.5, 2.6), _m_olive, false, true)
	for wz in [-4.4, -2.6, 1.8, 3.6]:
		for sx in [-1.32, 1.32]:
			var wh := WorldBuilderUtils.add_cylinder(parent, Vector3(sx, 0.72, wz), 0.72, 0.72, 0.5, m_rubber, false, false, 12)
			wh.rotation.z = PI * 0.5
	var cradle := Node3D.new()
	cradle.name = "LauncherCradle"
	cradle.position = Vector3(0.0, 1.88, 4.65)
	parent.add_child(cradle)
	for ofs in [Vector2(-0.65, 0.75), Vector2(0.65, 0.75), Vector2(-0.55, 1.65), Vector2(0.55, 1.65)]:
		var tube := WorldBuilderUtils.add_cylinder(cradle, Vector3(ofs.x, ofs.y, -3.8), 0.44, 0.44, 7.8, _m_olive, false, true, 12)
		tube.rotation.x = PI * 0.5
	WorldBuilderUtils.add_box(cradle, Vector3(0.0, 0.35, -3.6), Vector3(2.2, 0.25, 7.0), m_steel, false, false)
	return cradle


func _build_bastion_fallback(parent: Node3D) -> Node3D:
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 1.35, 0.0), Vector3(2.95, 0.85, 12.0), _m_olive_dark, false, true)
	WorldBuilderUtils.add_box(parent, Vector3(0.0, 2.25, -4.5), Vector3(2.9, 1.38, 2.6), _m_olive, false, true)
	for wz in [-4.4, -2.6, 1.8, 3.6]:
		for sx in [-1.34, 1.34]:
			var wh := WorldBuilderUtils.add_cylinder(parent, Vector3(sx, 0.74, wz), 0.74, 0.74, 0.52, m_rubber, false, false, 12)
			wh.rotation.z = PI * 0.5
	var cradle := Node3D.new()
	cradle.name = "LauncherCradle"
	cradle.position = Vector3(0.0, 1.92, 4.60)
	parent.add_child(cradle)
	for cx in [-0.64, 0.64]:
		var tube := WorldBuilderUtils.add_cylinder(cradle, Vector3(cx, 0.92, -4.0), 0.46, 0.46, 8.3, _m_olive, false, true, 12)
		tube.rotation.x = PI * 0.5
	WorldBuilderUtils.add_box(cradle, Vector3(0.0, 0.28, -3.9), Vector3(2.15, 0.28, 7.6), m_steel, false, false)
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
