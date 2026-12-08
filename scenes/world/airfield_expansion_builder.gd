extends Node3D
class_name AirfieldExpansionBuilder

## V6.2.1 Wave 2 - Dual-Use Truong Sa Airfield Expansion Structures & Ground Support Equipment (GSE).
## Metal iOS 60 FPS Guardrails:
## - All static architectural PBR meshes batched cleanly via WorldBuilderUtils.batch_static_meshes(_static_root, 0.0)
##   using shared WorldBuilderUtils materials so MainWorld merges them into island batches (+0..2 net DC).
## - Consolidated static vertex-colored trim/props (1 DC), unshaded emissive lights/beacons (1 DC),
##   true transparent North glass curtain wall (1 DC, no_batch = true), and ONE 1024x512 RGBA8 procedural
##   Vietnamese signage atlas mesh (1 DC, cast_shadow = OFF, visibility_range_end = 220.0).
## - ONE combined StaticBody3D (collision_layer = 1, collision_mask = 0) + conservative occluder_boxes: Array[AABB].
## - STRICTLY 0 dynamic lights outdoors, 0 lightmaps, 0 subviewports, 0 Unicode emoji / non-ASCII arrows.
## - Zero per-frame allocations in _process(delta) and full resource release in _exit_tree().

const GROUND_Y: float = 2.52
const APRON_Y: float = 2.585
const FORECOURT_Y: float = 2.48
const GRASS_Y: float = 2.40
const MARKING_Y: float = 2.608
const MARKING_TOP_Y: float = 2.624

const TERMINAL_DOOR_WORLD_POS := Vector3(76.0, GROUND_Y, -260.6)
const TERMINAL_DOOR_LANDING_POS := Vector3(76.0, 2.65, -258.5)

# Movable GSE Stand 1 & Stand 2 standby <-> active service poses (zero-alloc lerp targets)
# Strictly clear of AirfieldFuelTanker corridor Z[-282.5..-279.0] (>= 2.5m clearance in both standby & active!)
const STAIRS_STANDBY_POS := Vector3(75.2, APRON_Y, -288.2)
const STAIRS_STANDBY_YAW: float = 2.3562 # +135 deg (+Z front platform faces ENE; full AABB Z[-291.6..-285.0])
const STAIRS_ACTIVE_POS := Vector3(84.4, APRON_Y, -293.8)
const STAIRS_ACTIVE_YAW: float = 1.9199 # +110 deg (front platform docks cleanly at Stand 1 port door)

const LOADER_STANDBY_POS := Vector3(104.2, APRON_Y, -288.0)
const LOADER_STANDBY_YAW: float = -2.3562 # -135 deg (+Z transfer bridge faces WNW; full AABB Z[-291.0..-285.0])
const LOADER_ACTIVE_POS := Vector3(96.6, APRON_Y, -293.0)
const LOADER_ACTIVE_YAW: float = -1.8850 # -108 deg (docks cleanly at Stand 1 starboard aft cargo bay)

const STAND2_DECK_STANDBY_POS := Vector3(155.2, APRON_Y, -296.0)
const STAND2_DECK_ACTIVE_POS := Vector3(150.4, APRON_Y, -296.0)

# Lightweight non-NavMesh Airfield Ground Crew (3 total: Stand 1 & 2 Marshallers + ARFF Firefighter)
# Active-camera < 65m distance-culled, cast_shadow = OFF, 0 dynamic lights, zero-alloc _process()
const CREW_CULL_DIST_SQ: float = 65.0 * 65.0
const MARSHALLER_BASE_YAW: float = -2.3562
const MARSHALLER_S1_POS := Vector3(83.5, APRON_Y, -308.0)
const MARSHALLER_S2_POS := Vector3(129.5, APRON_Y, -311.5)
const ARFF_PATROL_A := Vector3(52.70, GROUND_Y, -262.10)
const ARFF_PATROL_B := Vector3(52.70, GROUND_Y, -258.40)
const CREW_AIRCRAFT_TRACK_DIST_SQ: float = 160.0 * 160.0
const CREW_PLAYER_GAZE_DIST_SQ: float = 7.0 * 7.0
const CREW_PHOTO_DIST_SQ: float = 18.0 * 18.0
const CREW_PHOTO_MIN_DOT: float = 0.30

const ATLAS_W: int = 1024
const ATLAS_H: int = 768

## Hardware occluder AABBs consumed by MainWorld._build_hardware_occluder()
var occluder_boxes: Array[AABB] = []

## Runtime state (zero allocations in _process)
var _game_state: Node = null
var _alert_mode: bool = false
var _stand1_service_active: bool = false
var _stand2_service_active: bool = false
var _stand1_blend: float = 0.0
var _stand2_blend: float = 0.0
var _anim_t: float = 0.0
var _last_beacon_mode: int = -1

## Scene roots & animated vehicle pivots
var _static_root: Node3D = null
var _static_body: StaticBody3D = null
var _arff_truck_root: Node3D = null
var _follow_me_root: Node3D = null
var _stairs_truck_root: Node3D = null
var _cargo_loader_root: Node3D = null
var _baggage_train_root: Node3D = null
var _stand2_deck_root: Node3D = null

## Owned materials & procedural texture (released cleanly in _exit_tree)
var _sign_atlas_tex: ImageTexture = null
var _m_vc_static: StandardMaterial3D = null
var _m_vc_vehicle: StandardMaterial3D = null
var _m_emit_static: StandardMaterial3D = null
var _m_glass_curtain: StandardMaterial3D = null
var _m_sign_atlas: StandardMaterial3D = null
var _m_arff_red_beacon: StandardMaterial3D = null
var _m_arff_blue_beacon: StandardMaterial3D = null
var _m_gpu1_beacon: StandardMaterial3D = null
var _m_gpu2_beacon: StandardMaterial3D = null
var _m_qra_cross_beacon: StandardMaterial3D = null
var _m_qra_stop_bar: StandardMaterial3D = null
var _atc_ref: Node = null
var _last_qra_stop_red: int = -1

## Lightweight non-NavMesh Airfield Ground Crew (Stand 1/2 Marshallers + ARFF Firefighter, < 65m culled)
var _crew_root: Node3D = null
var _m1_node: Node3D = null
var _m2_node: Node3D = null
var _arff_ff_node: Node3D = null
var _m1_rig: Dictionary = {}
var _m2_rig: Dictionary = {}
var _arff_ff_rig: Dictionary = {}
var _stand1_marshaller_waving: bool = false
var _stand2_marshaller_waving: bool = false
var _stand1_auto_wave: bool = false
var _stand2_auto_wave: bool = false
var _aircraft_poll_accum: float = 0.0
var _c295_transport_ref: Node = null
var _c295_aewc_ref: Node = null
var _player_ref: Node3D = null
var _c295_transport_moving: bool = false
var _c295_transport_airborne: bool = false
var _c295_aewc_moving: bool = false
var _c295_aewc_airborne: bool = false
var _m1_look_yaw: float = 0.0
var _m1_look_pitch: float = 0.0
var _m2_look_yaw: float = 0.0
var _m2_look_pitch: float = 0.0
var _ff_look_yaw: float = 0.0
var _ff_look_pitch: float = 0.0
var _arff_patrol_t: float = 0.0

## Draw-call diagnostic breakdown
var _static_batched_dc: int = 0


# ==============================================================================
# LIFECYCLE
# ==============================================================================

func _ready() -> void:
	add_to_group("airfield_expansion")
	_game_state = get_node_or_null("/root/GameState")

	_init_materials()

	_static_body = StaticBody3D.new()
	_static_body.name = "AirfieldExpansionStaticCollider"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 0
	add_child(_static_body)

	_static_root = Node3D.new()
	_static_root.name = "AirfieldExpansionStaticArch"
	add_child(_static_root)

	var st_vc := SurfaceTool.new()
	st_vc.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_emit := SurfaceTool.new()
	st_emit.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_glass := SurfaceTool.new()
	st_glass.begin(Mesh.PRIMITIVE_TRIANGLES)

	var st_signs := SurfaceTool.new()
	st_signs.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 1. Dual-Use Air Terminal (Plot P2) & Landside Forecourt (Plot P6) + Walkway through Passenger Gate
	_build_air_terminal_and_forecourt(st_vc, st_emit, st_glass, st_signs)

	# 2. Stand 1 Markings & Stand 2 Semi-Hardened Alert Shelter (Plot P1)
	_build_stand1_and_stand2_alert_shelter(st_vc, st_emit, st_signs)

	# 3. Jet-A1 Aviation Fuel Farm (Plot P3, strictly clear of uav_barracks & tanker stop -146,-286)
	_build_jet_a1_fuel_farm(st_vc, st_emit, st_signs)

	# 4. ARFF Airport Fire Station & 6x6 Crash Tender
	_build_arff_fire_station_and_tender(st_vc, st_emit, st_signs)

	# 5. Ground Support Equipment (GSE) Park (Plot P4a) & Live Stand 1 / Stand 2 Service Cluster
	_build_gse_park_and_service_cluster(st_vc, st_emit, st_signs)

	# 6. QRA Fighter Alert Complex (Lot P-I: Bays F1/F2, Blast Wall, JBDs, Open Canopy, Gate & Crossing Beacons)
	build_qra_fighter_complex(st_vc, st_emit, st_signs)

	# Batch all static PBR architecture via pure-CPU WorldBuilderUtils (merges cleanly into island batches!)
	var b_stats: Dictionary = WorldBuilderUtils.batch_static_meshes(_static_root, 0.0, true)
	_static_batched_dc = int(b_stats.get("after", 0))

	# Commit consolidated static Matte PBR vertex-color details (1 DC, cast_shadow = OFF)
	var mi_vc := _commit_st_mesh(st_vc, _m_vc_static, "AirfieldExpStaticVC", false)
	mi_vc.set_meta("no_batch", true)
	add_child(mi_vc)

	# Commit consolidated static unshaded emissive lights/beacons (1 DC, 0 dynamic lights!)
	var mi_emit := _commit_st_mesh(st_emit, _m_emit_static, "AirfieldExpEmissive", false)
	mi_emit.set_meta("no_batch", true)
	add_child(mi_emit)

	# Commit true transparent North curtain wall glass (1 DC, STRICT no_batch = true!)
	var mi_glass := _commit_st_mesh(st_glass, _m_glass_curtain, "AirTerminalNorthGlass", false)
	mi_glass.set_meta("no_batch", true)
	add_child(mi_glass)

	# Commit ONE shared procedural Vietnamese signage atlas mesh (1 DC, vis_end = 220m, cast_shadow = OFF!)
	var mi_signs := _commit_st_mesh(st_signs, _m_sign_atlas, "AirfieldExpSignageAtlas", false)
	mi_signs.set_meta("no_batch", true)
	mi_signs.visibility_range_end = 220.0
	mi_signs.visibility_range_end_margin = 20.0
	mi_signs.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(mi_signs)

	# 6. Lightweight non-NavMesh Airfield Ground Crew (Stand 1 & 2 Marshallers + ARFF Firefighter, < 65m culled)
	_build_airfield_ground_crew()

	# Apply initial dynamic transforms, initial ground crew/ATC refs, then emissive beacon/stop-bar sync
	_apply_stand1_vehicle_poses(0.0)
	_apply_stand2_deck_pose(0.0)
	_update_airfield_ground_crew(0.0, true)
	_sync_dynamic_beacons(0.0, true)


func _exit_tree() -> void:
	_game_state = null
	_static_root = null
	_static_body = null
	_arff_truck_root = null
	_follow_me_root = null
	_stairs_truck_root = null
	_cargo_loader_root = null
	_baggage_train_root = null
	_stand2_deck_root = null
	_crew_root = null
	_m1_node = null
	_m2_node = null
	_arff_ff_node = null
	_m1_rig.clear()
	_m2_rig.clear()
	_arff_ff_rig.clear()
	_c295_transport_ref = null
	_c295_aewc_ref = null
	_player_ref = null
	if _m_sign_atlas != null:
		_m_sign_atlas.albedo_texture = null
	_sign_atlas_tex = null
	_m_vc_static = null
	_m_vc_vehicle = null
	_m_emit_static = null
	_m_glass_curtain = null
	_m_sign_atlas = null
	_m_arff_red_beacon = null
	_m_arff_blue_beacon = null
	_m_gpu1_beacon = null
	_m_gpu2_beacon = null
	_m_qra_cross_beacon = null
	_m_qra_stop_bar = null
	_atc_ref = null
	_last_qra_stop_red = -1
	occluder_boxes.clear()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var dt := minf(delta, 0.05)
	_anim_t += dt

	# 1. Smooth Stand 1 GSE docking / retraction (Stairs Truck & Cargo Pallet High-Loader)
	var target1 := 1.0 if _stand1_service_active else 0.0
	if not is_equal_approx(_stand1_blend, target1):
		_stand1_blend = move_toward(_stand1_blend, target1, dt * 0.55)
		_apply_stand1_vehicle_poses(_stand1_blend)

	# 2. Smooth Stand 2 maintenance deck staging glide
	var target2 := 1.0 if _stand2_service_active else 0.0
	if not is_equal_approx(_stand2_blend, target2):
		_stand2_blend = move_toward(_stand2_blend, target2, dt * 0.65)
		_apply_stand2_deck_pose(_stand2_blend)

	# 3. Zero-alloc ARFF alert lightbar & GPU amber beacons
	_sync_dynamic_beacons(dt, false)

	# 4. Zero-alloc Airfield Ground Crew (< 65m active-camera culled Marshallers & ARFF Firefighter)
	_update_airfield_ground_crew(dt, false)


# ==============================================================================
# PUBLIC API
# ==============================================================================

func set_alert_mode(active: bool) -> void:
	if _alert_mode == active:
		return
	_alert_mode = active
	_sync_dynamic_beacons(0.0, true)


func is_alert_mode() -> bool:
	return _alert_mode


func set_stand1_service_active(active: bool) -> void:
	if _stand1_service_active == active:
		return
	_stand1_service_active = active
	_sync_dynamic_beacons(0.0, true)


func is_stand1_service_active() -> bool:
	return _stand1_service_active


func set_stand2_service_active(active: bool) -> void:
	if _stand2_service_active == active:
		return
	_stand2_service_active = active
	_sync_dynamic_beacons(0.0, true)


func is_stand2_service_active() -> bool:
	return _stand2_service_active


func set_stand1_marshaller_waving(active: bool) -> void:
	_stand1_marshaller_waving = active


func is_stand1_marshaller_waving() -> bool:
	return _stand1_marshaller_waving or _stand1_auto_wave


func set_stand2_marshaller_waving(active: bool) -> void:
	_stand2_marshaller_waving = active


func is_stand2_marshaller_waving() -> bool:
	return _stand2_marshaller_waving or _stand2_auto_wave


func get_occluder_boxes() -> Array[AABB]:
	return occluder_boxes


func get_terminal_door_world_pos() -> Vector3:
	return TERMINAL_DOOR_WORLD_POS


func get_draw_call_estimate() -> Dictionary:
	# static_root batches merge into island batches via merge_island_static_batches()
	return {
		"static_batched_local": _static_batched_dc,
		"consolidated_layers": 4,
		"movable_vehicles": 6,
		"animated_beacons": 6,
		"estimated_net_island_dc": 16,
	}


# ==============================================================================
# DYNAMIC POSE & BEACON UPDATERS (ZERO ALLOCATIONS)
# ==============================================================================

func _apply_stand1_vehicle_poses(blend: float) -> void:
	var s := blend * blend * (3.0 - 2.0 * blend) # Smoothstep S-curve
	if _stairs_truck_root != null:
		_stairs_truck_root.position = STAIRS_STANDBY_POS.lerp(STAIRS_ACTIVE_POS, s)
		_stairs_truck_root.rotation.y = lerp_angle(STAIRS_STANDBY_YAW, STAIRS_ACTIVE_YAW, s)
	if _cargo_loader_root != null:
		_cargo_loader_root.position = LOADER_STANDBY_POS.lerp(LOADER_ACTIVE_POS, s)
		_cargo_loader_root.rotation.y = lerp_angle(LOADER_STANDBY_YAW, LOADER_ACTIVE_YAW, s)


func _apply_stand2_deck_pose(blend: float) -> void:
	var s := blend * blend * (3.0 - 2.0 * blend)
	if _stand2_deck_root != null:
		_stand2_deck_root.position = STAND2_DECK_STANDBY_POS.lerp(STAND2_DECK_ACTIVE_POS, s)


func _sync_dynamic_beacons(_dt: float, force: bool) -> void:
	var night_f: float = 0.0
	if _game_state != null:
		night_f = clampf(float(_game_state.get("night_factor")), 0.0, 1.0)

	# 1. ARFF 6x6 Crash Tender alternating Red / Blue emergency lightbar
	if _m_arff_red_beacon != null and _m_arff_blue_beacon != null:
		if _alert_mode:
			# Brisk twin-flash wig-wag alternation (~6.2 Hz)
			var cyc := fmod(_anim_t * 3.1, 1.0)
			var red_flash := (cyc < 0.14) or (cyc >= 0.22 and cyc < 0.38)
			var blue_flash := (cyc >= 0.50 and cyc < 0.64) or (cyc >= 0.72 and cyc < 0.88)
			_m_arff_red_beacon.emission_energy_multiplier = 7.4 if red_flash else 0.35
			_m_arff_blue_beacon.emission_energy_multiplier = 7.4 if blue_flash else 0.35
			_last_beacon_mode = 1
		elif force or _last_beacon_mode != 0 or night_f > 0.02:
			var idle_e := 0.35 + night_f * 0.70
			_m_arff_red_beacon.emission_energy_multiplier = idle_e
			_m_arff_blue_beacon.emission_energy_multiplier = idle_e
			_last_beacon_mode = 0

	# 2. Stand 1 GPU Amber Active Beacon
	if _m_gpu1_beacon != null:
		if _stand1_service_active:
			var p1 := 0.5 + 0.5 * sin(_anim_t * TAU * 2.1)
			_m_gpu1_beacon.emission_energy_multiplier = lerpf(1.4, 5.4, p1)
		elif force or night_f > 0.02:
			_m_gpu1_beacon.emission_energy_multiplier = 0.28 + night_f * 0.45

	# 3. Stand 2 GPU Amber Active Beacon
	if _m_gpu2_beacon != null:
		if _stand2_service_active:
			var p2 := 0.5 + 0.5 * sin(_anim_t * TAU * 2.1 + 1.4)
			_m_gpu2_beacon.emission_energy_multiplier = lerpf(1.4, 5.4, p2)
		elif force or night_f > 0.02:
			_m_gpu2_beacon.emission_energy_multiplier = 0.28 + night_f * 0.45

	# 4. QRA Jog Track Crossing Warning Beacons (amber flashing, 0 dynamic lights)
	if _m_qra_cross_beacon != null:
		if _alert_mode:
			var q_cyc := fmod(_anim_t * 2.8, 1.0)
			var q_flash := (q_cyc < 0.18) or (q_cyc >= 0.30 and q_cyc < 0.48)
			_m_qra_cross_beacon.emission_energy_multiplier = 6.6 if q_flash else 0.50
		else:
			var q_wave := 0.5 + 0.5 * sin(_anim_t * TAU * 1.25)
			_m_qra_cross_beacon.emission_energy_multiplier = lerpf(0.75 + night_f * 0.45, 3.85 + night_f * 1.35, q_wave)

	# 5. QRA North Taxiway Hold-Short Stop-Bar Light Strip (syncs Red <-> Green with AirfieldATCController)
	if _m_qra_stop_bar != null:
		var qra_red: int = 0
		if _atc_ref != null and is_instance_valid(_atc_ref) and _atc_ref.has_method("get_hold_short_red"):
			qra_red = 1 if bool(_atc_ref.call("get_hold_short_red")) else 0
		if force or qra_red != _last_qra_stop_red:
			_last_qra_stop_red = qra_red
			if qra_red == 1:
				_m_qra_stop_bar.albedo_color = Color(1.0, 0.16, 0.10)
				_m_qra_stop_bar.emission = Color(1.0, 0.14, 0.08)
				_m_qra_stop_bar.emission_energy_multiplier = 3.6
			else:
				_m_qra_stop_bar.albedo_color = Color(0.14, 0.98, 0.42)
				_m_qra_stop_bar.emission = Color(0.14, 0.98, 0.42)
				_m_qra_stop_bar.emission_energy_multiplier = 2.6


# ==============================================================================
# LIGHTWEIGHT NON-NAVMESH AIRFIELD GROUND CREW (3 TOTAL, < 65M CULLED, 0 LIGHTS)
# - Stand 1 Aircraft Marshaller (+83.5, 2.585, -308.0) facing SE toward C-295M cockpit
# - Stand 2 Aircraft Marshaller (+129.5, 2.585, -311.5) facing SE toward C-295 AEW&C cockpit
# - ARFF Firefighter patrolling beside ARFF 6x6 Crash Tender (+52.70, 2.52, -262.10..-258.40)
# ==============================================================================

func _build_airfield_ground_crew() -> void:
	_crew_root = Node3D.new()
	_crew_root.name = "AirfieldGroundCrew"
	_crew_root.set_meta("no_batch", true)
	add_child(_crew_root)

	# 1. Stand 1 Aircraft Marshaller (ahead of Stand 1 nose, facing SE toward C-295M cockpit, clear of pushback/wings)
	_m1_node = Node3D.new()
	_m1_node.name = "Stand1Marshaller"
	_m1_node.position = MARSHALLER_S1_POS
	_m1_node.rotation.y = -2.3562
	_m1_node.set_meta("no_batch", true)
	_crew_root.add_child(_m1_node)
	_m1_rig = HumanoidRigHelper.build_character_rig(_m1_node, false, "male_adult")
	if not _m1_rig.is_empty():
		_m1_rig["is_military"] = true
		HumanoidRigHelper.apply_appearance(_m1_rig, {
			"uniform_style": "air_force",
			"face_style": "male_tanned",
			"skin_tone": "tanned",
			"trousers": Color(0.14, 0.22, 0.34),
			"shoes": Color(0.10, 0.10, 0.11),
			"accent": Color(0.94, 0.42, 0.08),
			"hat": "comms_headset",
			"short_sleeves": true,
		})
		HumanoidRigHelper.set_prop(_m1_rig, "marshalling_wands")
		_apply_crew_visibility_range(_m1_node, 65.0)

	# 2. Stand 2 Aircraft Marshaller (ahead of North Shelter S2 portal, facing SE into C-295 AEW&C cockpit)
	_m2_node = Node3D.new()
	_m2_node.name = "Stand2Marshaller"
	_m2_node.position = MARSHALLER_S2_POS
	_m2_node.rotation.y = -2.3562
	_m2_node.set_meta("no_batch", true)
	_crew_root.add_child(_m2_node)
	_m2_rig = HumanoidRigHelper.build_character_rig(_m2_node, false, "male_adult")
	if not _m2_rig.is_empty():
		_m2_rig["is_military"] = true
		HumanoidRigHelper.apply_appearance(_m2_rig, {
			"uniform_style": "air_force",
			"face_style": "male_medium",
			"skin_tone": "medium",
			"trousers": Color(0.14, 0.22, 0.34),
			"shoes": Color(0.10, 0.10, 0.11),
			"accent": Color(0.94, 0.42, 0.08),
			"hat": "comms_headset",
			"short_sleeves": true,
		})
		HumanoidRigHelper.set_prop(_m2_rig, "marshalling_wands")
		_apply_crew_visibility_range(_m2_node, 65.0)

	# 3. ARFF Firefighter standing alert / patrolling right beside ARFF 6x6 Crash Tender
	_arff_ff_node = Node3D.new()
	_arff_ff_node.name = "ARFFFirefighter"
	_arff_ff_node.position = ARFF_PATROL_A
	_arff_ff_node.rotation.y = 1.25
	_arff_ff_node.set_meta("no_batch", true)
	_crew_root.add_child(_arff_ff_node)
	_arff_ff_rig = HumanoidRigHelper.build_character_rig(_arff_ff_node, false, "male_adult")
	if not _arff_ff_rig.is_empty():
		_arff_ff_rig["is_military"] = true
		HumanoidRigHelper.apply_appearance(_arff_ff_rig, {
			"uniform_style": "air_force",
			"face_style": "male_tanned",
			"skin_tone": "tanned",
			"trousers": Color(0.16, 0.18, 0.24),
			"shoes": Color(0.09, 0.09, 0.10),
			"accent": Color(0.95, 0.84, 0.14),
			"hat": "comms_headset",
			"short_sleeves": false,
		})
		HumanoidRigHelper.set_prop(_arff_ff_rig, "clipboard")
		_apply_crew_visibility_range(_arff_ff_node, 65.0)


static func _apply_crew_visibility_range(node: Node, max_dist: float) -> void:
	if node is GeometryInstance3D:
		var gi := node as GeometryInstance3D
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gi.visibility_range_end = max_dist
		gi.visibility_range_end_margin = 5.0
		gi.set_meta("no_batch", true)
	for child in node.get_children():
		_apply_crew_visibility_range(child, max_dist)


func _poll_c295_marshaller_auto_wave(dt: float, force: bool) -> void:
	_aircraft_poll_accum += dt
	if not force and _aircraft_poll_accum < 0.40:
		return
	_aircraft_poll_accum = 0.0

	var tree := get_tree()
	if tree == null:
		return

	if _player_ref == null or not is_instance_valid(_player_ref):
		var p_node := tree.get_first_node_in_group("player")
		if p_node is Node3D:
			_player_ref = p_node as Node3D

	if _atc_ref == null or not is_instance_valid(_atc_ref):
		_atc_ref = tree.get_first_node_in_group("airfield_atc_controller")

	if _c295_transport_ref == null or not is_instance_valid(_c295_transport_ref):
		_c295_transport_ref = tree.get_first_node_in_group("c295_transport")
	if _c295_transport_ref != null:
		var ph1 := int(_c295_transport_ref.get("_phase"))
		# C295TransportAviation.Phase: 1=CLOSE_RAMP_START, 2=TAXI_OUT_RWY09, 7=LANDING_ROLLOUT, 8=TAXI_IN_STAND1
		_stand1_auto_wave = (ph1 == 1 or ph1 == 2 or ph1 == 7 or ph1 == 8)
		var spd1 := float(_c295_transport_ref.get("_speed"))
		_c295_transport_moving = (ph1 == 2 or ph1 == 4 or ph1 == 5 or ph1 == 6 or ph1 == 7 or ph1 == 8 or (ph1 == 3 and spd1 > 0.5))
		var c1 := _c295_transport_ref as C295TransportAviation
		_c295_transport_airborne = c1.is_airborne() if c1 != null else (ph1 == 5 or ph1 == 6)
	else:
		_stand1_auto_wave = false
		_c295_transport_moving = false
		_c295_transport_airborne = false

	if _c295_aewc_ref == null or not is_instance_valid(_c295_aewc_ref):
		_c295_aewc_ref = tree.get_first_node_in_group("c295_aewc")
	if _c295_aewc_ref != null:
		var ph2 := int(_c295_aewc_ref.get("_phase"))
		# C295AewcAviation.Phase: 1=SPOOL_UP_SCRAMBLE, 2=TAXI_OUT_RWY09, 8=LANDING_ROLLOUT, 9=TAXI_IN_STAND2
		_stand2_auto_wave = (ph2 == 1 or ph2 == 2 or ph2 == 8 or ph2 == 9)
		var spd2 := float(_c295_aewc_ref.get("_speed"))
		_c295_aewc_moving = (ph2 == 2 or ph2 == 4 or ph2 == 5 or ph2 == 6 or ph2 == 7 or ph2 == 8 or ph2 == 9 or (ph2 == 3 and spd2 > 0.5))
		var c2 := _c295_aewc_ref as C295AewcAviation
		_c295_aewc_airborne = c2.is_airborne() if c2 != null else (ph2 == 5 or ph2 == 6 or ph2 == 7)
	else:
		_stand2_auto_wave = false
		_c295_aewc_moving = false
		_c295_aewc_airborne = false


func _update_airfield_ground_crew(dt: float, force: bool) -> void:
	_poll_c295_marshaller_auto_wave(dt, force)

	var eff_wave1 := _stand1_marshaller_waving or _stand1_auto_wave
	var eff_wave2 := _stand2_marshaller_waving or _stand2_auto_wave

	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	var has_cam := (cam != null and is_instance_valid(cam))
	var cam_pos: Vector3 = cam.global_position if has_cam else Vector3.ZERO
	var base_blend: float = 1.0 if force else 0.25
	var pose_dt: float = -1.0 if force else dt

	var vis1 := false
	if _m1_node != null:
		vis1 = (not has_cam) or (cam_pos.distance_squared_to(_m1_node.global_position) <= CREW_CULL_DIST_SQ)
		_m1_node.visible = vis1
	var vis2 := false
	if _m2_node != null:
		vis2 = (not has_cam) or (cam_pos.distance_squared_to(_m2_node.global_position) <= CREW_CULL_DIST_SQ)
		_m2_node.visible = vis2
	var vis_ff := false
	if _arff_ff_node != null:
		vis_ff = (not has_cam) or (cam_pos.distance_squared_to(_arff_ff_node.global_position) <= CREW_CULL_DIST_SQ)
		_arff_ff_node.visible = vis_ff

	if not vis1 and not vis2 and not vis_ff and not force:
		return

	# Resolve shared frame stimulus once strictly inside < 65m LOD (zero allocations!)
	var is_cin := (_game_state != null and bool(_game_state.get("cinematic_playing")))
	var photo_open := (not is_cin and _game_state != null and bool(_game_state.get("photo_mode_open")) and has_cam)
	var cam_fwd := Vector3(0.0, 0.0, -1.0)
	if photo_open:
		var raw_f := -cam.global_transform.basis.z
		var fsq := raw_f.length_squared()
		if fsq > 0.0001:
			cam_fwd = raw_f / sqrt(fsq)
		else:
			photo_open = false

	var has_player := (_player_ref != null and is_instance_valid(_player_ref))
	var player_pos := _player_ref.global_position if has_player else Vector3.ZERO

	var has_ac1 := (_c295_transport_moving and _c295_transport_ref != null and is_instance_valid(_c295_transport_ref))
	var ac1_pos := Vector3.ZERO
	if has_ac1:
		var c1_typed := _c295_transport_ref as C295TransportAviation
		ac1_pos = c1_typed.get_aircraft_world_pos() if c1_typed != null else (_c295_transport_ref as Node3D).global_position
		ac1_pos.y += 2.4

	var has_ac2 := (_c295_aewc_moving and _c295_aewc_ref != null and is_instance_valid(_c295_aewc_ref))
	var ac2_pos := Vector3.ZERO
	if has_ac2:
		var c2_typed := _c295_aewc_ref as C295AewcAviation
		ac2_pos = c2_typed.get_aircraft_world_pos() if c2_typed != null else (_c295_aewc_ref as Node3D).global_position
		ac2_pos.y += 2.4

	var gaze_alpha := 1.0 if force else clampf(dt * 7.5, 0.0, 1.0)
	var turn_alpha := 1.0 if force else clampf(dt * 6.5, 0.0, 1.0)

	# 1. Stand 1 Aircraft Marshaller (< 65m active-camera culled)
	var m1_duty_act: String = "marshall_dual_wave" if eff_wave1 else "listen_nod"
	if _m1_node != null and (vis1 or force) and not _m1_rig.is_empty():
		var m1_pos := _m1_node.global_position
		var m1_eye_y := m1_pos.y + 1.56
		var m1_photo := _is_in_photo_cone(m1_pos, m1_eye_y, photo_open, cam_pos, cam_fwd)
		var m1_ly := 0.0
		var m1_lp := 0.0
		if m1_photo:
			var dx_c := cam_pos.x - m1_pos.x
			var dy_c := cam_pos.y - m1_eye_y
			var dz_c := cam_pos.z - m1_pos.z
			var yaw_c := atan2(-dx_c, -dz_c)
			_m1_node.rotation.y = lerp_angle(_m1_node.rotation.y, yaw_c, turn_alpha)
			m1_ly = clampf(wrapf(yaw_c - _m1_node.rotation.y, -PI, PI), -0.82, 0.82)
			m1_lp = clampf(atan2(dy_c, maxf(sqrt(dx_c * dx_c + dz_c * dz_c), 0.30)), -0.30, 0.45)
			_m1_look_yaw = lerpf(_m1_look_yaw, m1_ly, gaze_alpha)
			_m1_look_pitch = lerpf(_m1_look_pitch, m1_lp, gaze_alpha)
			HumanoidRigHelper.apply_pose(_m1_rig, "photo_pose", _anim_t, 0.0, base_blend, 0.0, _m1_look_yaw, _m1_look_pitch, 0.0, 0.46, pose_dt)
			_sync_crew_prop_visibility(_m1_rig, "photo_pose", true)
		else:
			var ac_found := false
			var ac_air := false
			var ac_tgt := Vector3.ZERO
			var best_d2 := CREW_AIRCRAFT_TRACK_DIST_SQ
			if has_ac1:
				var d2_1 := m1_pos.distance_squared_to(ac1_pos)
				if d2_1 <= best_d2:
					best_d2 = d2_1
					ac_found = true
					ac_air = _c295_transport_airborne
					ac_tgt = ac1_pos
			if has_ac2:
				var d2_2 := m1_pos.distance_squared_to(ac2_pos)
				if d2_2 < best_d2:
					best_d2 = d2_2
					ac_found = true
					ac_air = _c295_aewc_airborne
					ac_tgt = ac2_pos

			if ac_found:
				var dx_a := ac_tgt.x - m1_pos.x
				var dy_a := ac_tgt.y - m1_eye_y
				var dz_a := ac_tgt.z - m1_pos.z
				var horiz_a := sqrt(dx_a * dx_a + dz_a * dz_a)
				var yaw_a := atan2(-dx_a, -dz_a)
				if not eff_wave1 and ac_air and ac_tgt.y > APRON_Y + 6.0:
					_m1_node.rotation.y = lerp_angle(_m1_node.rotation.y, yaw_a, turn_alpha * 0.85)
					m1_ly = clampf(wrapf(yaw_a - _m1_node.rotation.y, -PI, PI), -0.84, 0.84)
					m1_lp = clampf(atan2(dy_a, maxf(horiz_a, 0.40)), -0.25, 0.60)
					_m1_look_yaw = lerpf(_m1_look_yaw, m1_ly, gaze_alpha)
					_m1_look_pitch = lerpf(_m1_look_pitch, m1_lp, gaze_alpha)
					HumanoidRigHelper.apply_pose(_m1_rig, "watch_sky", _anim_t, 0.0, base_blend, 0.0, _m1_look_yaw, _m1_look_pitch, 0.0, 0.46, pose_dt)
					_sync_crew_prop_visibility(_m1_rig, "watch_sky", true)
				else:
					_m1_node.rotation.y = lerp_angle(_m1_node.rotation.y, MARSHALLER_BASE_YAW, turn_alpha)
					var rel_a := wrapf(yaw_a - _m1_node.rotation.y, -PI, PI)
					m1_ly = clampf(rel_a, -0.84, 0.84)
					m1_lp = clampf(atan2(dy_a, maxf(horiz_a, 0.40)), -0.25, 0.60)
					_m1_look_yaw = lerpf(_m1_look_yaw, m1_ly, gaze_alpha)
					_m1_look_pitch = lerpf(_m1_look_pitch, m1_lp, gaze_alpha)
					HumanoidRigHelper.apply_pose(_m1_rig, m1_duty_act, _anim_t, 0.0, base_blend, 0.0, _m1_look_yaw, _m1_look_pitch, 0.0, 0.46, pose_dt)
					_sync_crew_prop_visibility(_m1_rig, m1_duty_act, true)
			else:
				_m1_node.rotation.y = lerp_angle(_m1_node.rotation.y, MARSHALLER_BASE_YAW, turn_alpha)
				if has_player and m1_pos.distance_squared_to(player_pos) <= CREW_PLAYER_GAZE_DIST_SQ:
					var dx_p := player_pos.x - m1_pos.x
					var dz_p := player_pos.z - m1_pos.z
					var horiz_p := sqrt(dx_p * dx_p + dz_p * dz_p)
					if horiz_p > 0.30:
						var rel_p := wrapf(atan2(-dx_p, -dz_p) - _m1_node.rotation.y, -PI, PI)
						if absf(rel_p) <= 1.35:
							m1_ly = clampf(rel_p, -0.80, 0.80)
							m1_lp = clampf(atan2((player_pos.y + 1.56) - m1_eye_y, horiz_p), -0.26, 0.26)
				_m1_look_yaw = lerpf(_m1_look_yaw, m1_ly, gaze_alpha)
				_m1_look_pitch = lerpf(_m1_look_pitch, m1_lp, gaze_alpha)
				HumanoidRigHelper.apply_pose(_m1_rig, m1_duty_act, _anim_t, 0.0, base_blend, 0.0, _m1_look_yaw, _m1_look_pitch, 0.0, 0.46, pose_dt)
				_sync_crew_prop_visibility(_m1_rig, m1_duty_act, true)

	# 2. Stand 2 Aircraft Marshaller (< 65m active-camera culled)
	var m2_duty_act: String = "marshall_dual_wave" if eff_wave2 else "listen_nod"
	if _m2_node != null and (vis2 or force) and not _m2_rig.is_empty():
		var m2_pos := _m2_node.global_position
		var m2_eye_y := m2_pos.y + 1.56
		var m2_photo := _is_in_photo_cone(m2_pos, m2_eye_y, photo_open, cam_pos, cam_fwd)
		var m2_ly := 0.0
		var m2_lp := 0.0
		if m2_photo:
			var dx_c2 := cam_pos.x - m2_pos.x
			var dy_c2 := cam_pos.y - m2_eye_y
			var dz_c2 := cam_pos.z - m2_pos.z
			var yaw_c2 := atan2(-dx_c2, -dz_c2)
			_m2_node.rotation.y = lerp_angle(_m2_node.rotation.y, yaw_c2, turn_alpha)
			m2_ly = clampf(wrapf(yaw_c2 - _m2_node.rotation.y, -PI, PI), -0.82, 0.82)
			m2_lp = clampf(atan2(dy_c2, maxf(sqrt(dx_c2 * dx_c2 + dz_c2 * dz_c2), 0.30)), -0.30, 0.45)
			_m2_look_yaw = lerpf(_m2_look_yaw, m2_ly, gaze_alpha)
			_m2_look_pitch = lerpf(_m2_look_pitch, m2_lp, gaze_alpha)
			HumanoidRigHelper.apply_pose(_m2_rig, "photo_pose", _anim_t + 0.85, 0.0, base_blend, 0.0, _m2_look_yaw, _m2_look_pitch, 0.0, 0.46, pose_dt)
			_sync_crew_prop_visibility(_m2_rig, "photo_pose", true)
		else:
			var ac2_found := false
			var ac2_air := false
			var ac2_tgt := Vector3.ZERO
			var best2_d2 := CREW_AIRCRAFT_TRACK_DIST_SQ
			if has_ac2:
				var d2_a2 := m2_pos.distance_squared_to(ac2_pos)
				if d2_a2 <= best2_d2:
					best2_d2 = d2_a2
					ac2_found = true
					ac2_air = _c295_aewc_airborne
					ac2_tgt = ac2_pos
			if has_ac1:
				var d2_a1 := m2_pos.distance_squared_to(ac1_pos)
				if d2_a1 < best2_d2:
					best2_d2 = d2_a1
					ac2_found = true
					ac2_air = _c295_transport_airborne
					ac2_tgt = ac1_pos

			if ac2_found:
				var dx_a2 := ac2_tgt.x - m2_pos.x
				var dy_a2 := ac2_tgt.y - m2_eye_y
				var dz_a2 := ac2_tgt.z - m2_pos.z
				var horiz_a2 := sqrt(dx_a2 * dx_a2 + dz_a2 * dz_a2)
				var yaw_a2 := atan2(-dx_a2, -dz_a2)
				if not eff_wave2 and ac2_air and ac2_tgt.y > APRON_Y + 6.0:
					_m2_node.rotation.y = lerp_angle(_m2_node.rotation.y, yaw_a2, turn_alpha * 0.85)
					m2_ly = clampf(wrapf(yaw_a2 - _m2_node.rotation.y, -PI, PI), -0.84, 0.84)
					m2_lp = clampf(atan2(dy_a2, maxf(horiz_a2, 0.40)), -0.25, 0.60)
					_m2_look_yaw = lerpf(_m2_look_yaw, m2_ly, gaze_alpha)
					_m2_look_pitch = lerpf(_m2_look_pitch, m2_lp, gaze_alpha)
					HumanoidRigHelper.apply_pose(_m2_rig, "watch_sky", _anim_t + 0.85, 0.0, base_blend, 0.0, _m2_look_yaw, _m2_look_pitch, 0.0, 0.46, pose_dt)
					_sync_crew_prop_visibility(_m2_rig, "watch_sky", true)
				else:
					_m2_node.rotation.y = lerp_angle(_m2_node.rotation.y, MARSHALLER_BASE_YAW, turn_alpha)
					var rel_a2 := wrapf(yaw_a2 - _m2_node.rotation.y, -PI, PI)
					m2_ly = clampf(rel_a2, -0.84, 0.84)
					m2_lp = clampf(atan2(dy_a2, maxf(horiz_a2, 0.40)), -0.25, 0.60)
					_m2_look_yaw = lerpf(_m2_look_yaw, m2_ly, gaze_alpha)
					_m2_look_pitch = lerpf(_m2_look_pitch, m2_lp, gaze_alpha)
					HumanoidRigHelper.apply_pose(_m2_rig, m2_duty_act, _anim_t + 0.85, 0.0, base_blend, 0.0, _m2_look_yaw, _m2_look_pitch, 0.0, 0.46, pose_dt)
					_sync_crew_prop_visibility(_m2_rig, m2_duty_act, true)
			else:
				_m2_node.rotation.y = lerp_angle(_m2_node.rotation.y, MARSHALLER_BASE_YAW, turn_alpha)
				if has_player and m2_pos.distance_squared_to(player_pos) <= CREW_PLAYER_GAZE_DIST_SQ:
					var dx_p2 := player_pos.x - m2_pos.x
					var dz_p2 := player_pos.z - m2_pos.z
					var horiz_p2 := sqrt(dx_p2 * dx_p2 + dz_p2 * dz_p2)
					if horiz_p2 > 0.30:
						var rel_p2 := wrapf(atan2(-dx_p2, -dz_p2) - _m2_node.rotation.y, -PI, PI)
						if absf(rel_p2) <= 1.35:
							m2_ly = clampf(rel_p2, -0.80, 0.80)
							m2_lp = clampf(atan2((player_pos.y + 1.56) - m2_eye_y, horiz_p2), -0.26, 0.26)
				_m2_look_yaw = lerpf(_m2_look_yaw, m2_ly, gaze_alpha)
				_m2_look_pitch = lerpf(_m2_look_pitch, m2_lp, gaze_alpha)
				HumanoidRigHelper.apply_pose(_m2_rig, m2_duty_act, _anim_t + 0.85, 0.0, base_blend, 0.0, _m2_look_yaw, _m2_look_pitch, 0.0, 0.46, pose_dt)
				_sync_crew_prop_visibility(_m2_rig, m2_duty_act, true)

	# 3. ARFF Firefighter (patrols beside ARFF 6x6 Crash Tender or stands alert facing RWY 09/27)
	if _arff_ff_node != null and (vis_ff or force) and not _arff_ff_rig.is_empty():
		var ff_pos := _arff_ff_node.global_position
		var ff_eye_y := ff_pos.y + 1.56
		var ff_photo := _is_in_photo_cone(ff_pos, ff_eye_y, photo_open, cam_pos, cam_fwd)
		var ff_act: String = "examine_med"
		var ff_move_ratio: float = 0.0
		var ff_pose_t: float = _anim_t
		var ff_ly := 0.0
		var ff_lp := 0.0

		if ff_photo:
			var dx_cf := cam_pos.x - ff_pos.x
			var dy_cf := cam_pos.y - ff_eye_y
			var dz_cf := cam_pos.z - ff_pos.z
			var yaw_cf := atan2(-dx_cf, -dz_cf)
			_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, yaw_cf, turn_alpha)
			ff_ly = clampf(wrapf(yaw_cf - _arff_ff_node.rotation.y, -PI, PI), -0.82, 0.82)
			ff_lp = clampf(atan2(dy_cf, maxf(sqrt(dx_cf * dx_cf + dz_cf * dz_cf), 0.30)), -0.30, 0.45)
			ff_act = "photo_pose"
		else:
			var acf_found := false
			var acf_air := false
			var acf_tgt := Vector3.ZERO
			var bestf_d2 := CREW_AIRCRAFT_TRACK_DIST_SQ
			if has_ac1:
				var d2_f1 := ff_pos.distance_squared_to(ac1_pos)
				if d2_f1 <= bestf_d2:
					bestf_d2 = d2_f1
					acf_found = true
					acf_air = _c295_transport_airborne
					acf_tgt = ac1_pos
			if has_ac2:
				var d2_f2 := ff_pos.distance_squared_to(ac2_pos)
				if d2_f2 < bestf_d2:
					bestf_d2 = d2_f2
					acf_found = true
					acf_air = _c295_aewc_airborne
					acf_tgt = ac2_pos

			if not _alert_mode and acf_found and acf_air and acf_tgt.y > GROUND_Y + 6.0:
				var dx_af := acf_tgt.x - ff_pos.x
				var dy_af := acf_tgt.y - ff_eye_y
				var dz_af := acf_tgt.z - ff_pos.z
				var horiz_af := sqrt(dx_af * dx_af + dz_af * dz_af)
				var yaw_af := atan2(-dx_af, -dz_af)
				_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, yaw_af, turn_alpha * 0.85)
				ff_ly = clampf(wrapf(yaw_af - _arff_ff_node.rotation.y, -PI, PI), -0.84, 0.84)
				ff_lp = clampf(atan2(dy_af, maxf(horiz_af, 0.40)), -0.25, 0.60)
				ff_act = "watch_sky"
			else:
				if _alert_mode:
					var to_a := ARFF_PATROL_A - _arff_ff_node.position
					to_a.y = 0.0
					var dist_a := to_a.length()
					if dist_a > 0.08:
						var step := minf(dist_a, dt * 2.6)
						_arff_ff_node.position += (to_a / dist_a) * step
						_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, 0.0, minf(dt * 8.0, 1.0))
						ff_act = "run"
						ff_move_ratio = 1.0
						ff_pose_t = _anim_t * 7.8
					else:
						_arff_ff_node.position = ARFF_PATROL_A
						_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, -0.35, minf(dt * 6.0, 1.0))
						ff_act = "guard_stand"
				else:
					_arff_patrol_t = fmod(_arff_patrol_t + dt, 18.0)
					if _arff_patrol_t < 5.0:
						_arff_ff_node.position = ARFF_PATROL_A
						_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, 1.25, 1.0 if force else minf(dt * 5.0, 1.0))
						ff_act = "examine_med"
					elif _arff_patrol_t < 9.0:
						var seg_s := (_arff_patrol_t - 5.0) * 0.25
						_arff_ff_node.position = ARFF_PATROL_A.lerp(ARFF_PATROL_B, seg_s)
						_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, PI, minf(dt * 7.0, 1.0))
						ff_act = "walk"
						ff_move_ratio = 0.72
						ff_pose_t = _anim_t * 5.2
					elif _arff_patrol_t < 14.0:
						_arff_ff_node.position = ARFF_PATROL_B
						_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, 1.62, minf(dt * 5.0, 1.0))
						ff_act = "examine_med"
					else:
						var seg_n := (_arff_patrol_t - 14.0) * 0.25
						_arff_ff_node.position = ARFF_PATROL_B.lerp(ARFF_PATROL_A, seg_n)
						_arff_ff_node.rotation.y = lerp_angle(_arff_ff_node.rotation.y, 0.0, minf(dt * 7.0, 1.0))
						ff_act = "walk"
						ff_move_ratio = 0.72
						ff_pose_t = _anim_t * 5.2

				# Track moving aircraft or nearby Commander (< 7m) with smooth head/neck gaze
				var ff_cur_pos := _arff_ff_node.global_position
				if acf_found:
					var dx_ag := acf_tgt.x - ff_cur_pos.x
					var dy_ag := acf_tgt.y - (ff_cur_pos.y + 1.56)
					var dz_ag := acf_tgt.z - ff_cur_pos.z
					var horiz_ag := sqrt(dx_ag * dx_ag + dz_ag * dz_ag)
					var rel_ag := wrapf(atan2(-dx_ag, -dz_ag) - _arff_ff_node.rotation.y, -PI, PI)
					if absf(rel_ag) <= 1.55 or dy_ag > 5.0:
						ff_ly = clampf(rel_ag, -0.84, 0.84)
						ff_lp = clampf(atan2(dy_ag, maxf(horiz_ag, 0.40)), -0.25, 0.60)
				elif has_player and ff_cur_pos.distance_squared_to(player_pos) <= CREW_PLAYER_GAZE_DIST_SQ:
					var dx_pf := player_pos.x - ff_cur_pos.x
					var dz_pf := player_pos.z - ff_cur_pos.z
					var horiz_pf := sqrt(dx_pf * dx_pf + dz_pf * dz_pf)
					if horiz_pf > 0.30:
						var rel_pf := wrapf(atan2(-dx_pf, -dz_pf) - _arff_ff_node.rotation.y, -PI, PI)
						if absf(rel_pf) <= 1.35:
							ff_ly = clampf(rel_pf, -0.80, 0.80)
							ff_lp = clampf(atan2((player_pos.y + 1.56) - (ff_cur_pos.y + 1.56), horiz_pf), -0.26, 0.26)

		_ff_look_yaw = lerpf(_ff_look_yaw, ff_ly, gaze_alpha)
		_ff_look_pitch = lerpf(_ff_look_pitch, ff_lp, gaze_alpha)
		HumanoidRigHelper.apply_pose(_arff_ff_rig, ff_act, ff_pose_t, ff_move_ratio, base_blend, 0.0, _ff_look_yaw, _ff_look_pitch, 0.0, 0.46, pose_dt)
		_sync_crew_prop_visibility(_arff_ff_rig, ff_act, false)


static func _sync_crew_prop_visibility(rig: Dictionary, act: String, include_left: bool) -> void:
	if rig.is_empty() or rig.get("active_prop", "none") == "rifle":
		return
	var hide_prop := (
		act == "salute"
		or act == "photo_pose"
		or act == "watch_sky"
		or act == "wave"
		or act == "shelter_huddle"
		or act == "stretch_relax"
	)
	var want_vis := not hide_prop
	var prop_h := rig.get("prop_holder") as Node3D
	if prop_h != null and prop_h.visible != want_vis:
		prop_h.visible = want_vis
	if include_left:
		var prop_lh := rig.get("prop_l_holder") as Node3D
		if prop_lh != null and prop_lh.visible != want_vis:
			prop_lh.visible = want_vis


static func _is_in_photo_cone(
	crew_pos: Vector3,
	eye_y: float,
	photo_open: bool,
	cam_pos: Vector3,
	cam_fwd: Vector3
) -> bool:
	if not photo_open:
		return false
	var dx := crew_pos.x - cam_pos.x
	var dy := eye_y - cam_pos.y
	var dz := crew_pos.z - cam_pos.z
	var d2 := dx * dx + dy * dy + dz * dz
	if d2 > CREW_PHOTO_DIST_SQ or d2 < 0.09:
		return false
	var inv_d := 1.0 / sqrt(d2)
	var vdot := (dx * cam_fwd.x + dy * cam_fwd.y + dz * cam_fwd.z) * inv_d
	return vdot > CREW_PHOTO_MIN_DOT


# ==============================================================================
# MATERIALS & SHARED 1024x512 VIETNAMESE SIGNAGE ATLAS
# ==============================================================================

func _init_materials() -> void:
	# Matte PBR vertex-color material for static architectural trims, mullions, piping & props
	_m_vc_static = StandardMaterial3D.new()
	_m_vc_static.vertex_color_use_as_albedo = true
	_m_vc_static.albedo_color = Color.WHITE
	_m_vc_static.roughness = 0.78
	_m_vc_static.metallic = 0.08
	_m_vc_static.metallic_specular = 0.20

	# Matte PBR vertex-color material for movable GSE & ARFF vehicles (no plastic glare)
	_m_vc_vehicle = StandardMaterial3D.new()
	_m_vc_vehicle.vertex_color_use_as_albedo = true
	_m_vc_vehicle.albedo_color = Color.WHITE
	_m_vc_vehicle.roughness = 0.72
	_m_vc_vehicle.metallic = 0.12
	_m_vc_vehicle.metallic_specular = 0.22

	# Unshaded HDR emissive material for ceiling troughs, beacons & FOLLOW ME LED bar (0 dynamic lights)
	_m_emit_static = StandardMaterial3D.new()
	_m_emit_static.vertex_color_use_as_albedo = true
	_m_emit_static.albedo_color = Color(1.45, 1.45, 1.45)
	_m_emit_static.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# True transparent coastal glass curtain wall (strictly no_batch = true)
	_m_glass_curtain = StandardMaterial3D.new()
	_m_glass_curtain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_m_glass_curtain.albedo_color = Color(0.52, 0.76, 0.88, 0.34)
	_m_glass_curtain.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m_glass_curtain.roughness = 0.12
	_m_glass_curtain.metallic = 0.10
	_m_glass_curtain.metallic_specular = 0.24
	_m_glass_curtain.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	# Dynamic ARFF Emergency Lightbar Beacons (Red & Blue)
	_m_arff_red_beacon = StandardMaterial3D.new()
	_m_arff_red_beacon.albedo_color = Color(0.96, 0.14, 0.10)
	_m_arff_red_beacon.emission_enabled = true
	_m_arff_red_beacon.emission = Color(1.0, 0.14, 0.08)
	_m_arff_red_beacon.emission_energy_multiplier = 0.40
	_m_arff_red_beacon.roughness = 0.26

	_m_arff_blue_beacon = StandardMaterial3D.new()
	_m_arff_blue_beacon.albedo_color = Color(0.14, 0.42, 0.98)
	_m_arff_blue_beacon.emission_enabled = true
	_m_arff_blue_beacon.emission = Color(0.12, 0.48, 1.0)
	_m_arff_blue_beacon.emission_energy_multiplier = 0.40
	_m_arff_blue_beacon.roughness = 0.26

	# Dynamic GPU Amber Active Beacons (Stand 1 & Stand 2)
	_m_gpu1_beacon = StandardMaterial3D.new()
	_m_gpu1_beacon.albedo_color = Color(0.98, 0.68, 0.12)
	_m_gpu1_beacon.emission_enabled = true
	_m_gpu1_beacon.emission = Color(1.0, 0.66, 0.08)
	_m_gpu1_beacon.emission_energy_multiplier = 0.30
	_m_gpu1_beacon.roughness = 0.28

	_m_gpu2_beacon = StandardMaterial3D.new()
	_m_gpu2_beacon.albedo_color = Color(0.98, 0.68, 0.12)
	_m_gpu2_beacon.emission_enabled = true
	_m_gpu2_beacon.emission = Color(1.0, 0.66, 0.08)
	_m_gpu2_beacon.emission_energy_multiplier = 0.30
	_m_gpu2_beacon.roughness = 0.28

	# Dynamic QRA Jog Track Crossing Flashing Amber Beacons (1 shared DC, 0 dynamic lights)
	_m_qra_cross_beacon = StandardMaterial3D.new()
	_m_qra_cross_beacon.albedo_color = Color(1.0, 0.68, 0.08)
	_m_qra_cross_beacon.emission_enabled = true
	_m_qra_cross_beacon.emission = Color(1.0, 0.62, 0.06)
	_m_qra_cross_beacon.emission_energy_multiplier = 2.20
	_m_qra_cross_beacon.roughness = 0.24

	# Dynamic QRA North Taxiway Hold-Short Stop-Bar Light Strip (1 shared DC, 0 dynamic lights)
	_m_qra_stop_bar = StandardMaterial3D.new()
	_m_qra_stop_bar.albedo_color = Color(0.14, 0.98, 0.42)
	_m_qra_stop_bar.emission_enabled = true
	_m_qra_stop_bar.emission = Color(0.14, 0.98, 0.42)
	_m_qra_stop_bar.emission_energy_multiplier = 2.60
	_m_qra_stop_bar.roughness = 0.26

	# ONE shared 1024x768 RGBA8 Vietnamese signage atlas
	_sign_atlas_tex = _generate_signage_atlas_texture()
	_m_sign_atlas = StandardMaterial3D.new()
	_m_sign_atlas.albedo_color = Color(0.96, 0.96, 0.95)
	_m_sign_atlas.albedo_texture = _sign_atlas_tex
	_m_sign_atlas.roughness = 0.74
	_m_sign_atlas.metallic = 0.04
	_m_sign_atlas.metallic_specular = 0.20
	_m_sign_atlas.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


# ==============================================================================
# 1. DUAL-USE AIR TERMINAL (PLOT P2) & LANDSIDE FORECOURT (PLOT P6)
#    Air Terminal: X[+58.0..+94.0] (36m), Z[-275.0..-261.0] (14m), Y=2.52, H=7.5m
#    South Door: (76.0, 2.52, -260.6), Door Landing (76.0, 2.65, -258.5) 100% clear!
#    Forecourt P6: X[+64.0..+88.0], Z[-246.0..-234.0], Y=2.48 + Walkway X[72..80] North
# ==============================================================================

func _build_air_terminal_and_forecourt(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	st_glass: SurfaceTool,
	st_signs: SurfaceTool
) -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof_blue := WorldBuilderUtils.get_mat("roof_blue")
	var m_roof_metal := WorldBuilderUtils.get_mat("roof_metal")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_granite := WorldBuilderUtils.get_mat("granite_plinth")
	var m_plaza := WorldBuilderUtils.get_mat("plaza")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")

	var c_navy := Color(0.14, 0.27, 0.44)
	var c_mullion := Color(0.20, 0.36, 0.56)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_cream_int := Color(0.90, 0.88, 0.82)
	var c_slate := Color(0.24, 0.28, 0.33)
	var c_silver := Color(0.70, 0.74, 0.78)
	var c_gold := Color(0.90, 0.74, 0.22)
	var c_yellow := Color(0.90, 0.72, 0.14)
	var c_black := Color(0.14, 0.16, 0.18)
	var c_glass_dark := Color(0.12, 0.24, 0.36)
	var c_crate_olive := Color(0.32, 0.38, 0.25)
	var c_crate_wood := Color(0.64, 0.48, 0.30)
	var c_blue_seat := Color(0.18, 0.42, 0.68)
	var c_glow_warm := Color(1.0, 0.94, 0.80)
	var c_glow_cool := Color(0.84, 0.94, 1.0)

	var cx: float = 76.0
	var cz: float = -268.0
	var base_y: float = GROUND_Y

	# ---- A. Main Passenger Concourse Block (X[58.0..84.0], Z[-275.0..-261.0]) ----
	# Solid architectural plinth & perimeter shell; North facade X[59.0..83.2] recessed for true glass curtain wall!
	WorldBuilderUtils.add_box(_static_root, Vector3(cx, base_y + 0.18, cz), Vector3(36.3, 0.36, 14.3), m_granite, false, false)

	# Solid South wall (X[58.0..84.0], Z = -261.4), West end wall (X = 58.4), and interior concourse backing behind North glass (Z = -273.0)
	WorldBuilderUtils.add_box(_static_root, Vector3(71.0, base_y + 3.05, -261.45), Vector3(26.0, 6.10, 0.90), m_white, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(58.45, base_y + 3.05, cz), Vector3(0.90, 6.10, 14.0), m_white, false, true)
	# Interior sunlit terminal hall core backing (set 1.8m behind North glass wall -> gives rich 3D depth through transparent glass!)
	WorldBuilderUtils.add_box(_static_root, Vector3(71.0, base_y + 3.05, -267.3), Vector3(24.8, 6.00, 10.8), m_cream, false, true)
	# North lower granite knee-wall sill under glass curtain wall (Y = 0..0.92m) & upper spandrel beam (Y = 5.45..6.15m)
	WorldBuilderUtils.add_box(_static_root, Vector3(71.2, base_y + 0.46, -274.82), Vector3(25.6, 0.92, 0.36), m_granite, false, false)
	WorldBuilderUtils.add_box(_static_root, Vector3(71.2, base_y + 5.80, -274.82), Vector3(25.6, 0.70, 0.42), m_white, false, true)

	# Interior visible concourse floor, ceiling soffit, check-in counter silhouettes & glowing light troughs behind North glass
	_st_box(st_vc, Vector3(71.2, base_y + 0.12, -273.75), Vector3(24.4, 0.14, 2.20), c_cream_int)
	_st_box(st_vc, Vector3(71.2, base_y + 5.36, -273.75), Vector3(24.4, 0.16, 2.20), c_white)
	for ci in range(4):
		var kx := 62.5 + float(ci) * 5.6
		_st_box(st_vc, Vector3(kx, base_y + 0.65, -273.15), Vector3(2.8, 1.05, 0.72), c_navy)
		_st_box(st_vc, Vector3(kx, base_y + 1.20, -273.15), Vector3(2.9, 0.08, 0.80), c_white)
		_st_box(st_emit, Vector3(kx, base_y + 5.24, -273.70), Vector3(3.4, 0.06, 0.24), c_glow_cool)

	# ---- B. East Wing Supply Cargo Bay (X[84.0..94.0], Z[-275.0..-261.0]) ----
	WorldBuilderUtils.add_box(_static_root, Vector3(89.0, base_y + 2.95, cz), Vector3(10.0, 5.90, 14.0), m_cream, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(89.0, base_y + 5.72, cz), Vector3(10.25, 0.52, 14.25), m_steel, false, false)
	# Naval-blue architectural fascia stripe wrapping cargo wing
	_st_box(st_vc, Vector3(89.0, base_y + 4.95, -275.04), Vector3(10.08, 0.34, 0.08), c_navy)
	_st_box(st_vc, Vector3(89.0, base_y + 4.95, -260.96), Vector3(10.08, 0.34, 0.08), c_navy)
	_st_box(st_vc, Vector3(94.04, base_y + 4.95, cz), Vector3(0.08, 0.34, 14.08), c_navy)

	# 2 Industrial Corrugated Roll-Up Cargo Doors on North Airside (X=86.8 & X=91.2, Z=-275.0) + 1 on East flank (X=94.0, Z=-268.0)
	for cdx: float in [86.8, 91.2]:
		_st_box(st_vc, Vector3(cdx, base_y + 1.95, -275.05), Vector3(3.35, 3.65, 0.14), c_slate)
		_st_box(st_vc, Vector3(cdx, base_y + 1.90, -275.10), Vector3(3.05, 3.45, 0.06), c_silver)
		for slat_i in range(7):
			var sy := base_y + 0.45 + float(slat_i) * 0.46
			_st_box(st_vc, Vector3(cdx, sy, -275.14), Vector3(3.02, 0.06, 0.03), c_slate)
		# Yellow-black corner crash bollards protecting cargo door jambs
		for bside: float in [-1.82, 1.82]:
			_st_cyl(st_vc, Vector3(cdx + bside, base_y + 0.55, -275.35), 0.11, 0.12, 1.10, c_yellow, 8)
			_st_cyl(st_vc, Vector3(cdx + bside, base_y + 0.85, -275.35), 0.115, 0.115, 0.22, c_black, 8)

	# East flank industrial roll-up cargo bay door (X=94.0, Z=-268.0) + loading dock canopy
	_st_box(st_vc, Vector3(94.05, base_y + 1.95, -268.0), Vector3(0.14, 3.65, 3.80), c_slate)
	_st_box(st_vc, Vector3(94.10, base_y + 1.90, -268.0), Vector3(0.06, 3.45, 3.50), c_silver)
	for slat_j in range(7):
		var sy2 := base_y + 0.45 + float(slat_j) * 0.46
		_st_box(st_vc, Vector3(94.14, sy2, -268.0), Vector3(0.03, 0.06, 3.46), c_slate)
	WorldBuilderUtils.add_box(_static_root, Vector3(94.90, base_y + 3.98, -268.0), Vector3(1.80, 0.16, 4.60), m_roof_blue, false, false)

	# Strapped supply cargo crates staged neatly beside East cargo wing (strictly clear of Baggage Train at +98,-277.8!)
	_st_box(st_vc, Vector3(94.95, base_y + 0.55, -264.4), Vector3(1.25, 1.10, 1.45), c_crate_wood)
	_st_box(st_vc, Vector3(94.95, base_y + 0.55, -264.4), Vector3(1.28, 0.10, 1.48), c_black)
	_st_box(st_vc, Vector3(94.95, base_y + 0.46, -262.7), Vector3(1.15, 0.92, 1.25), c_crate_olive)
	_st_box(st_vc, Vector3(94.95, base_y + 1.32, -264.4), Vector3(0.95, 0.52, 1.05), c_crate_olive)

	# ---- C. True Transparent North Glass Curtain Wall + Blue Aluminum Mullions ----
	var gw_x0: float = 59.0
	var gw_x1: float = 83.4
	var gw_y0: float = base_y + 0.92
	var gw_y1: float = base_y + 5.45
	var gw_z: float = -274.92
	_st_add_quad(
		st_glass,
		Vector3(gw_x1, gw_y1, gw_z),
		Vector3(gw_x0, gw_y1, gw_z),
		Vector3(gw_x0, gw_y0, gw_z),
		Vector3(gw_x1, gw_y0, gw_z),
		Vector3(0.0, 0.0, -1.0)
	)
	# Crisp naval-blue aluminum vertical & horizontal mullions across North curtain wall
	var mul_cols: int = 10
	for mi_c in range(mul_cols + 1):
		var mx := lerpf(gw_x0, gw_x1, float(mi_c) / float(mul_cols))
		var mw := 0.22 if (mi_c == 0 or mi_c == mul_cols or mi_c % 5 == 0) else 0.11
		_st_box(st_vc, Vector3(mx, (gw_y0 + gw_y1) * 0.5, -274.98), Vector3(mw, gw_y1 - gw_y0 + 0.08, 0.18), c_mullion)
	for my_frac: float in [0.0, 0.34, 0.68, 1.0]:
		var my := lerpf(gw_y0, gw_y1, my_frac)
		_st_box(st_vc, Vector3((gw_x0 + gw_x1) * 0.5, my, -274.98), Vector3(gw_x1 - gw_x0 + 0.14, 0.12, 0.18), c_mullion)

	# ---- D. Sweeping Coastal Gull-Wing Curved Airport Roof (Top height ~7.5m, batched into _static_root!) ----
	_build_terminal_gull_wing_roof(cx, base_y, cz, m_roof_blue, m_white, st_vc)

	# ---- E. South Passenger Entrance Porch, Canopy & Panoramic Lobby Windows ----
	# Door centered at (76.0, 2.52, -260.6), exterior landing (76.0, 2.65, -258.5) 100% clear of colliders!
	var door_x: float = 76.0
	var south_z: float = -261.0
	# Architectural entrance portal frame & automatic double sliding glass doors
	_st_box(st_vc, Vector3(door_x, base_y + 1.55, south_z + 0.10), Vector3(4.40, 3.10, 0.22), c_navy)
	_st_box(st_vc, Vector3(door_x, base_y + 1.45, south_z + 0.18), Vector3(3.60, 2.78, 0.10), c_glass_dark)
	_st_box(st_vc, Vector3(door_x, base_y + 1.45, south_z + 0.24), Vector3(0.10, 2.78, 0.06), c_silver)
	_st_box(st_vc, Vector3(door_x - 1.78, base_y + 1.45, south_z + 0.24), Vector3(0.10, 2.78, 0.06), c_silver)
	_st_box(st_vc, Vector3(door_x + 1.78, base_y + 1.45, south_z + 0.24), Vector3(0.10, 2.78, 0.06), c_silver)
	_st_box(st_vc, Vector3(door_x, base_y + 2.86, south_z + 0.24), Vector3(3.74, 0.12, 0.10), c_gold)
	# Subtle welcome threshold mat at door (flush, non-colliding)
	_st_box(st_vc, Vector3(door_x, base_y + 0.018, south_z + 0.60), Vector3(3.80, 0.016, 1.10), c_navy)

	# Sweeping South Passenger Entrance Canopy (Y = 3.65m, reaches Z = -258.0 -> 3.65m headroom above landing!)
	WorldBuilderUtils.add_box(_static_root, Vector3(door_x, base_y + 3.72, -259.45), Vector3(9.40, 0.26, 3.30), m_white, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(door_x, base_y + 3.88, -259.45), Vector3(9.60, 0.12, 3.45), m_roof_blue, false, false)
	# Twin angled naval-blue V-columns flanking wide open 7.2m entrance approach (X=72.2 & X=79.8, Z=-258.5)
	for pside: float in [-1.0, 1.0]:
		var px := door_x + pside * 3.80
		_st_box(st_vc, Vector3(px, base_y + 0.18, -258.45), Vector3(0.56, 0.36, 0.56), c_slate)
		_st_cyl(st_vc, Vector3(px, base_y + 1.92, -258.45), 0.14, 0.17, 3.48, c_navy, 10)
		_add_box_collider(Vector3(px, base_y + 1.85, -258.45), Vector3(0.46, 3.70, 0.46))
	# Overhead glowing soffit LED light strips under entrance canopy (0 dynamic lights!)
	_st_box(st_emit, Vector3(door_x, base_y + 3.57, -259.0), Vector3(6.60, 0.05, 0.22), c_glow_warm)
	_st_box(st_emit, Vector3(door_x, base_y + 3.57, -260.1), Vector3(6.60, 0.05, 0.22), c_glow_warm)

	# South facade flanking panoramic lobby windows & West flank windows
	for wx: float in [61.2, 65.4, 69.6]:
		_add_vc_framed_window(st_vc, Vector3(wx, base_y + 2.55, south_z + 0.02), 0.0, 3.40, 2.75, c_mullion, c_glass_dark)
	_add_vc_framed_window(st_vc, Vector3(82.4, base_y + 2.55, south_z + 0.02), 0.0, 2.50, 2.75, c_mullion, c_glass_dark)
	for wz_w: float in [-271.5, -268.0, -264.5]:
		_add_vc_framed_window(st_vc, Vector3(57.98, base_y + 2.75, wz_w), -PI * 0.5, 2.60, 2.40, c_mullion, c_glass_dark)

	# Main Air Terminal Signboards (Tile 1 of shared 1024x512 atlas!) on BOTH South & North fascias
	# South fascia: Y[4.08..5.96] cleanly above canopy (3.94)/windows (4.05) & below wall top (6.10)/struts/gull-wing soffit (6.39)!
	_st_box(st_vc, Vector3(door_x, base_y + 5.02, south_z + 0.06), Vector3(11.80, 1.88, 0.12), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(door_x, base_y + 5.02, south_z + 0.14), Vector2(11.50, 1.72), 0.0, 0, 0, 1024, 160)
	# North airside fascia overlooking Stand 1: Y[4.52..6.40] cleanly below gull-wing soffit dip (6.53) & 18cm ahead of roof struts!
	_st_box(st_vc, Vector3(71.2, base_y + 5.46, -275.14), Vector3(11.80, 1.88, 0.12), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(71.2, base_y + 5.46, -275.22), Vector2(11.50, 1.72), PI, 0, 0, 1024, 160)

	# Combined solid collider & conservative hardware occluder for Air Terminal main mass (X[58..94], Z[-275..-261])
	_add_box_collider(Vector3(cx, base_y + 3.75, cz), Vector3(36.0, 7.50, 14.0))
	occluder_boxes.append(AABB(Vector3(58.6, base_y + 0.1, -272.6), Vector3(34.8, 6.7, 11.2)))

	# ---- F. Landside Forecourt (Plot P6: X[64..88], Z[-246..-234], Y=2.48) & Pedestrian Walkway ----
	# Light paved granite plaza slab + beveled grass curbs (0 bump for player & Commander Jeep at (76,-240)!)
	WorldBuilderUtils.add_slab(_static_root, 64.0, 88.0, -246.0, -234.0, FORECOURT_Y, 0.14, m_plaza, false)
	_add_box_collider(Vector3(76.0, FORECOURT_Y - 0.07, -240.0), Vector3(24.0, 0.14, 12.0))
	# Beveled transition ramps around Forecourt South, West, East edges (2.40 grass -> 2.48 plaza)
	_add_bevel_ramp_collider(Vector3(76.0, GRASS_Y, -233.50), Vector3(76.0, FORECOURT_Y, -234.0), 24.0)
	_add_bevel_ramp_collider(Vector3(63.50, GRASS_Y, -240.0), Vector3(64.0, FORECOURT_Y, -240.0), 12.0)
	_add_bevel_ramp_collider(Vector3(88.50, GRASS_Y, -240.0), Vector3(88.0, FORECOURT_Y, -240.0), 12.0)

	# Decorative darker granite border & drop-off lane inlay framing central Jeep drop-off (76, -240)
	WorldBuilderUtils.add_slab(_static_root, 64.0, 88.0, -234.7, -234.0, FORECOURT_Y + 0.008, 0.03, m_conc_dark, false)
	WorldBuilderUtils.add_slab(_static_root, 64.0, 64.7, -246.0, -234.7, FORECOURT_Y + 0.008, 0.03, m_conc_dark, false)
	WorldBuilderUtils.add_slab(_static_root, 87.3, 88.0, -246.0, -234.7, FORECOURT_Y + 0.008, 0.03, m_conc_dark, false)
	_st_box(st_vc, Vector3(71.5, FORECOURT_Y + 0.010, -240.0), Vector3(0.20, 0.012, 10.6), c_yellow)
	_st_box(st_vc, Vector3(80.5, FORECOURT_Y + 0.010, -240.0), Vector3(0.20, 0.012, 10.6), c_yellow)

	# Continuous Paved Pedestrian Walkway X[72..80] leading North from Forecourt -> Jog Track -> Passenger Gate (Z=-254) -> Terminal Door!
	# Synced cleanly to straightened Jog Track (Y=2.488 at Z[-250.8..-247.2], stopped cleanly at X=72 & X=80) & Airfield Pad (Y=2.52 at Z<=-255):
	WorldBuilderUtils.add_slab(_static_root, 72.0, 80.0, -247.2, -246.0, 2.488, 0.12, m_plaza, false)
	WorldBuilderUtils.add_slab(_static_root, 72.0, 80.0, -250.8, -247.2, 2.495, 0.12, m_granite, false)
	WorldBuilderUtils.add_slab(_static_root, 72.0, 80.0, -255.0, -250.8, 2.508, 0.12, m_plaza, false)
	WorldBuilderUtils.add_slab(_static_root, 71.2, 80.8, -260.6, -255.0, 2.532, 0.04, m_granite, false)
	# Smooth flat floor collider along walkway (0 vertical walls blocking X[72..80]!)
	_add_box_collider(Vector3(76.0, 2.495 - 0.06, -250.5), Vector3(8.0, 0.12, 9.0))
	# 5 White zebra crosswalk bars across straightened Jog Track crossing (Z = -249.0, Y = 2.502 cleanly above 2.495 granite!)
	for zi in range(5):
		var zx := 73.2 + float(zi) * 1.40
		_st_box(st_vc, Vector3(zx, 2.502, -249.0), Vector3(0.65, 0.008, 2.80), c_white)

	# Twin Landside Passenger Waiting Shelter Canopies flanking West (X[65.5..70.5]) & East (X[81.5..86.5]) wings
	# Central X[71.0..81.0] stays 100% open for pedestrians & Commander Jeep!
	for side_f: float in [-1.0, 1.0]:
		var sx := 76.0 + side_f * 8.2
		var sz := -243.4
		# Blue sloped canopy roof + white steel posts
		var canopy := WorldBuilderUtils.add_box(_static_root, Vector3(sx, FORECOURT_Y + 2.82, sz), Vector3(5.20, 0.14, 2.40), m_roof_blue, false, false)
		canopy.rotation.x = 0.12
		WorldBuilderUtils.add_box(_static_root, Vector3(sx, FORECOURT_Y + 2.72, sz), Vector3(5.00, 0.10, 2.20), m_roof_metal, false, false)
		for px_off: float in [-2.15, 2.15]:
			_st_cyl(st_vc, Vector3(sx + px_off, FORECOURT_Y + 1.38, sz - 0.85), 0.08, 0.09, 2.76, c_navy, 8)
		# Shelter rear glass windbreak frame
		_st_box(st_vc, Vector3(sx, FORECOURT_Y + 1.25, sz - 0.85), Vector3(4.20, 1.65, 0.06), c_glass_dark)
		_st_box(st_vc, Vector3(sx, FORECOURT_Y + 2.10, sz - 0.85), Vector3(4.32, 0.09, 0.09), c_silver)
		# Modern coastal airport bench under shelter
		_st_box(st_vc, Vector3(sx, FORECOURT_Y + 0.46, sz - 0.15), Vector3(3.40, 0.08, 0.56), c_blue_seat)
		_st_box(st_vc, Vector3(sx, FORECOURT_Y + 0.80, sz - 0.42), Vector3(3.40, 0.42, 0.07), c_blue_seat)
		for lx_b: float in [-1.35, 0.0, 1.35]:
			_st_box(st_vc, Vector3(sx + lx_b, FORECOURT_Y + 0.23, sz - 0.15), Vector3(0.09, 0.46, 0.50), c_silver)
		# Emissive under-canopy strip (0 dynamic lights!)
		_st_box(st_emit, Vector3(sx, FORECOURT_Y + 2.66, sz), Vector3(3.60, 0.04, 0.16), c_glow_warm)
		# Compact shelter collider keeping bench footprint solid while leaving plaza wide open
		_add_box_collider(Vector3(sx, FORECOURT_Y + 1.20, sz - 0.50), Vector3(4.60, 2.40, 1.30))

	# Forecourt stainless-steel perimeter bollards (strictly outside central X[71..81] corridor!)
	for bx_f: float in [65.2, 68.0, 70.8, 81.2, 84.0, 86.8]:
		_st_cyl(st_vc, Vector3(bx_f, FORECOURT_Y + 0.44, -245.5), 0.08, 0.09, 0.88, c_silver, 8)
		_st_cyl(st_vc, Vector3(bx_f, FORECOURT_Y + 0.72, -245.5), 0.085, 0.085, 0.12, c_yellow, 8)
	for bz_f: float in [-242.0, -238.5, -235.2]:
		_st_cyl(st_vc, Vector3(64.5, FORECOURT_Y + 0.44, bz_f), 0.08, 0.09, 0.88, c_silver, 8)
		_st_cyl(st_vc, Vector3(87.5, FORECOURT_Y + 0.44, bz_f), 0.08, 0.09, 0.88, c_silver, 8)

	# Forecourt directional signboard totem at East side of walkway (post stops flush at sign box bottom 1.52 -> 0mm pole slice!)
	_st_cyl(st_vc, Vector3(81.6, FORECOURT_Y + 0.76, -245.2), 0.07, 0.08, 1.52, c_navy, 8)
	_st_box(st_vc, Vector3(81.6, FORECOURT_Y + 2.15, -245.2), Vector3(2.16, 1.26, 0.10), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(81.6, FORECOURT_Y + 2.15, -245.13), Vector2(2.04, 1.14), 0.0, 784, 344, 240, 168)


func _build_terminal_gull_wing_roof(
	cx: float,
	base_y: float,
	cz: float,
	m_roof_blue: Material,
	m_white: Material,
	st_vc: SurfaceTool
) -> void:
	# Sweeping coastal gull-wing curved airport roof spanning X[cx-19.0..cx+19.0], Z[cz-8.4..cz+8.4]
	# Profile lifts gracefully from central dip (6.35m) toward soaring gull-wing peaks (7.52m)!
	var st_top := SurfaceTool.new()
	st_top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_bot := SurfaceTool.new()
	st_bot.begin(Mesh.PRIMITIVE_TRIANGLES)

	var segs_x: int = 16
	var half_x: float = 19.0
	var half_z: float = 8.40
	var thick: float = 0.28
	var c_strut := Color(0.20, 0.36, 0.56)

	for i in range(segs_x):
		var u0 := float(i) / float(segs_x)
		var u1 := float(i + 1) / float(segs_x)
		var lx0 := lerpf(-half_x, half_x, u0)
		var lx1 := lerpf(-half_x, half_x, u1)
		var y0 := base_y + _gull_wing_y(u0)
		var y1 := base_y + _gull_wing_y(u1)

		# Gentle transverse coastal wave lift on North airside eaves (+0.38m) for modern terminal silhouette
		var p0n := Vector3(cx + lx0, y0 + 0.36, cz - half_z)
		var p1n := Vector3(cx + lx1, y1 + 0.36, cz - half_z)
		var p1s := Vector3(cx + lx1, y1, cz + half_z)
		var p0s := Vector3(cx + lx0, y0, cz + half_z)

		var n_up := (p1n - p0n).cross(p0s - p0n)
		if n_up.y < 0.0:
			n_up = -n_up
		n_up = n_up.normalized()

		# Upper blue standing-seam roof skin
		_st_add_uv_quad(
			st_top, p0n, p1n, p1s, p0s, n_up,
			Vector2(u0 * 10.0, 0.0), Vector2(u1 * 10.0, 0.0),
			Vector2(u1 * 10.0, 4.5), Vector2(u0 * 10.0, 4.5)
		)

		# Lower crisp white coastal soffit + fascia edge bands
		var b0n := p0n - Vector3(0.0, thick, 0.0)
		var b1n := p1n - Vector3(0.0, thick, 0.0)
		var b1s := p1s - Vector3(0.0, thick, 0.0)
		var b0s := p0s - Vector3(0.0, thick, 0.0)
		_st_add_uv_quad(
			st_bot, b0s, b1s, b1n, b0n, -n_up,
			Vector2(u0 * 6.0, 0.0), Vector2(u1 * 6.0, 0.0),
			Vector2(u1 * 6.0, 3.0), Vector2(u0 * 6.0, 3.0)
		)
		# North & South fascia rims
		_st_add_uv_quad(st_bot, p0n, p1n, b1n, b0n, Vector3(0.0, 0.0, -1.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
		_st_add_uv_quad(st_bot, p1s, p0s, b0s, b1s, Vector3(0.0, 0.0, 1.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))

		if i == 0:
			_st_add_uv_quad(st_bot, p0s, p0n, b0n, b0s, Vector3(-1.0, 0.0, 0.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
		if i == segs_x - 1:
			_st_add_uv_quad(st_bot, p1n, p1s, b1s, b1n, Vector3(1.0, 0.0, 0.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))

	st_top.generate_normals()
	var top_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_top, m_roof_blue)
	var top_mi := MeshInstance3D.new()
	top_mi.mesh = top_mesh
	top_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_static_root.add_child(top_mi)

	st_bot.generate_normals()
	var bot_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_bot, m_white)
	var bot_mi := MeshInstance3D.new()
	bot_mi.mesh = bot_mesh
	bot_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(bot_mi)

	# Exposed coastal architectural steel roof struts set cleanly atop North spandrel (Z=-274.78) & South wall (Z=-261.22),
	# strictly behind both signboard faces (>=12cm South, >=18cm North -> 0mm penetration through either signboard!)
	for si in range(7):
		var uf := float(si) / 6.0
		var sx := cx + lerpf(-16.5, 16.5, uf)
		var ry := _gull_wing_y(lerpf(0.06, 0.94, uf))
		var strut_h_n := maxf((ry + 0.08) - 6.08, 0.35)
		var strut_h_s := maxf((ry - 0.22) - 6.06, 0.28)
		_st_box(st_vc, Vector3(sx, base_y + 6.08 + strut_h_n * 0.5, cz - 6.78), Vector3(0.22, strut_h_n, 0.24), c_strut)
		_st_box(st_vc, Vector3(sx, base_y + 6.06 + strut_h_s * 0.5, cz + 6.78), Vector3(0.22, strut_h_s, 0.24), c_strut)


static func _gull_wing_y(u: float) -> float:
	# Smooth symmetric gull-wing wave across u in [0..1]:
	# Wingtips soar to 7.45m, sweeping down gracefully to 6.42m near mid-spans and lifting to 7.22m at center crown!
	var d := absf(u - 0.5) * 2.0 # 0 at center, 1 at wingtips
	var wave := cos(d * PI * 2.0) * 0.42
	var tip_lift := pow(d, 1.8) * 0.62
	return 6.72 + wave + tip_lift


# ==============================================================================
# 2. STAND 1 MARKINGS (+90,-296) & STAND 2 ALERT SHELTER (+142,-296) [PLOT P1]
#    Stand 1 markings raised cleanly at Y=2.608 / 2.624 (0 Z-fighting!)
#    Stand 2 Shelter: X[126..158] (32m), Z[-309..-283] (26m), clear height 11.85m (>10.4m Rotodome!)
#    Open facing North (-Z toward RWY 09/27), South jet-blast deflector at Z=-283 (5.2m clear of HelipadH!)
# ==============================================================================

func _build_stand1_and_stand2_alert_shelter(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	st_signs: SurfaceTool
) -> void:
	var m_roof_blue := WorldBuilderUtils.get_mat("roof_blue")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")

	var c_yellow := Color(0.92, 0.74, 0.14)
	var c_red := Color(0.84, 0.14, 0.12)
	var c_white := Color(0.93, 0.94, 0.95)
	var c_slate := Color(0.16, 0.18, 0.22)
	var c_navy := Color(0.16, 0.28, 0.44)
	var c_steel_mid := Color(0.34, 0.42, 0.52)
	var c_black := Color(0.12, 0.13, 0.15)
	var c_amber_glow := Color(1.0, 0.74, 0.14)
	var c_led_bay := Color(0.86, 0.95, 1.0)

	# ---- A. STAND 1 (+90.0, 2.585, -296.0) Enhanced Ground Markings, Safety Perimeter & Guide Posts ----
	var s1x: float = 90.0
	# Dark-slate rectangular apron stencil pad + bold yellow "S1" at SW entrance of stand (clear of existing "1" at X=93)
	_st_box(st_vc, Vector3(s1x - 5.2, MARKING_Y - 0.004, -287.8), Vector3(4.20, 0.010, 3.20), c_slate)
	_append_ground_letter_s(st_vc, s1x - 6.1, MARKING_Y + 0.004, -287.8, c_yellow)
	_append_ground_digit_1(st_vc, s1x - 4.1, MARKING_Y + 0.004, -287.8, c_yellow)

	# Enhanced C-295M nose-wheel stop bar accents & dual tire alignment ticks (Y = MARKING_TOP_Y above 2.606 line!)
	_st_box(st_vc, Vector3(s1x, MARKING_TOP_Y, -305.5), Vector3(5.40, 0.012, 0.42), c_yellow)
	_st_box(st_vc, Vector3(s1x, MARKING_TOP_Y, -304.2), Vector3(3.20, 0.012, 0.22), c_white)
	for tick_x: float in [-2.6, 2.6]:
		_st_box(st_vc, Vector3(s1x + tick_x, MARKING_TOP_Y, -305.5), Vector3(0.32, 0.014, 1.15), c_red)

	# Alternating Red-White safety perimeter dashed hazard blocks around Stand 1 (inside yellow box at X=73.8..106.2)
	for pi in range(11):
		var pz := lerpf(-307.6, -284.4, float(pi) / 10.0)
		var pcol := c_red if (pi % 2 == 0) else c_white
		_st_box(st_vc, Vector3(s1x - 16.0, MARKING_Y, pz), Vector3(0.36, 0.014, 1.50), pcol)
		_st_box(st_vc, Vector3(s1x + 16.0, MARKING_Y, pz), Vector3(0.36, 0.014, 1.50), pcol)
	for pj in range(13):
		var px := lerpf(s1x - 14.8, s1x + 14.8, float(pj) / 12.0)
		if absf(px - s1x) < 1.6:
			continue
		var pcol2 := c_red if (pj % 2 == 0) else c_white
		_st_box(st_vc, Vector3(px, MARKING_Y, -308.0), Vector3(1.50, 0.014, 0.36), pcol2)
		_st_box(st_vc, Vector3(px, MARKING_Y, -284.0), Vector3(1.50, 0.014, 0.36), pcol2)

	# Stand 1 Lead-In Guide Posts (6 corner/flank marshalling bollards with reflective bands & emissive amber caps)
	var guide_posts: Array[Vector3] = [
		Vector3(74.2, APRON_Y, -308.4),
		Vector3(105.8, APRON_Y, -308.4),
		Vector3(74.2, APRON_Y, -296.0),
		Vector3(105.8, APRON_Y, -296.0),
		Vector3(74.2, APRON_Y, -283.6),
		Vector3(105.8, APRON_Y, -283.6),
	]
	for gp: Vector3 in guide_posts:
		_st_cyl(st_vc, gp + Vector3(0.0, 0.07, 0.0), 0.22, 0.26, 0.14, c_black, 8)
		_st_cyl(st_vc, gp + Vector3(0.0, 0.56, 0.0), 0.085, 0.095, 0.90, c_yellow, 8)
		_st_cyl(st_vc, gp + Vector3(0.0, 0.72, 0.0), 0.092, 0.092, 0.16, c_red, 8)
		_st_cyl(st_vc, gp + Vector3(0.0, 0.42, 0.0), 0.092, 0.092, 0.16, c_white, 8)
		_st_cyl(st_emit, gp + Vector3(0.0, 1.06, 0.0), 0.075, 0.085, 0.12, c_amber_glow, 8)

	# Visual Docking Sight Pole at North nose-stop edge of Stand 1 (90.0, 2.585, -308.4)
	_st_cyl(st_vc, Vector3(s1x, APRON_Y + 1.15, -308.4), 0.07, 0.09, 2.30, c_navy, 8)
	_st_box(st_vc, Vector3(s1x, APRON_Y + 2.15, -308.4), Vector3(0.95, 0.52, 0.14), c_slate)
	_st_box(st_emit, Vector3(s1x, APRON_Y + 2.15, -308.32), Vector3(0.66, 0.16, 0.04), c_amber_glow)

	# ---- B. STAND 2 (+142.0, 2.585, -296.0) Semi-Hardened Alert Shelter (32m x 26m, H_clear = 11.85m!) ----
	var s2x: float = 142.0
	var s2z: float = -296.0
	var s2y: float = APRON_Y
	var half_w: float = 16.0 # X[126.0..158.0]
	var half_d: float = 13.0 # Z[-309.0..-283.0]
	var wall_h: float = 7.20
	var arch_rise: float = 5.15 # Inner crown soffit = 7.20 + 5.15 - 0.45 = 11.90m (>= 11.8m -> clears 10.4m Rotodome!)

	# Reinforced Matte Concrete Lower Blast Walls (Y = 0..3.0m) + Naval-Blue Steel Upper Side Walls (Y = 3.0..7.2m)
	for side_s: float in [-1.0, 1.0]:
		var wx := s2x + side_s * (half_w - 0.40) # 126.4 & 157.6
		WorldBuilderUtils.add_box(_static_root, Vector3(wx, s2y + 1.50, s2z), Vector3(0.80, 3.00, 26.0), m_conc, false, true)
		WorldBuilderUtils.add_box(_static_root, Vector3(wx, s2y + 5.10, s2z), Vector3(0.68, 4.20, 26.0), m_steel, false, true)
		# Exterior vertical reinforced concrete buttresses every 4.2m along West & East flanks
		for bi in range(7):
			var bz := lerpf(-308.5, -283.5, float(bi) / 6.0)
			WorldBuilderUtils.add_box(_static_root, Vector3(wx + side_s * 0.48, s2y + 3.40, bz), Vector3(0.55, 6.80, 0.72), m_conc_dark, false, false)
		# Wall collider + conservative occluder box
		_add_box_collider(Vector3(wx, s2y + wall_h * 0.5, s2z), Vector3(0.95, wall_h, 26.0))
	occluder_boxes.append(AABB(Vector3(126.1, s2y + 0.1, -308.5), Vector3(0.60, 6.8, 25.0)))
	occluder_boxes.append(AABB(Vector3(157.3, s2y + 0.1, -308.5), Vector3(0.60, 6.8, 25.0)))

	# 7 Curved Naval-Blue Steel Portal Arch Frames + Corrugated Metal Arched Barrel Roof (batched into _static_root!)
	_build_stand2_arched_roof_and_frames(s2x, s2y, s2z, half_w, half_d, wall_h, arch_rise, m_roof_blue, m_steel, st_vc, st_emit)

	# South Jet-Blast Deflector Wall at Z = -283.0 (5.2m clear North of HelipadH Z = -277.8!)
	# Solid vertical blast core (Y=0..2.4m) + 38-deg upward angled exhaust deflector ramp + rear vented louver gable
	WorldBuilderUtils.add_box(_static_root, Vector3(s2x, s2y + 1.20, -283.25), Vector3(31.8, 2.40, 0.85), m_conc_dark, false, true)
	var deflector := WorldBuilderUtils.add_box(_static_root, Vector3(s2x, s2y + 3.35, -283.65), Vector3(31.2, 3.20, 0.42), m_steel, false, true)
	deflector.rotation.x = deg_to_rad(-34.0)
	# Rear diagonal steel blast buttresses behind South wall (staying strictly inside Z <= -282.4 -> >=4.6m clear of HelipadH!)
	for di in range(7):
		var dx := lerpf(s2x - 13.5, s2x + 13.5, float(di) / 6.0)
		_st_box(st_vc, Vector3(dx, s2y + 2.20, -282.65), Vector3(0.36, 4.40, 0.65), c_steel_mid)
	# Horizontal storm-louver slats above jet-blast deflector closing South arch (Y = 4.6..7.2m)
	for li in range(5):
		var ly := s2y + 4.90 + float(li) * 0.52
		_st_box(st_vc, Vector3(s2x, ly, -283.18), Vector3(30.4, 0.22, 0.34), c_navy, Vector3(0.35, 0.0, 0.0))
	_add_box_collider(Vector3(s2x, s2y + 2.80, -283.25), Vector3(32.0, 5.60, 1.20))
	occluder_boxes.append(AABB(Vector3(126.5, s2y + 0.1, -283.6), Vector3(31.0, 4.4, 0.80)))

	# North Open Portal Safety Hazard Striping (Red-White chevron pillars + crown signboard Tile 5!)
	for side_p: float in [-1.0, 1.0]:
		var px_p := s2x + side_p * (half_w - 0.55)
		for hi in range(6):
			var hy := s2y + 0.60 + float(hi) * 1.05
			var hcol := c_red if (hi % 2 == 0) else c_white
			_st_box(st_vc, Vector3(px_p, hy, -309.05), Vector3(0.68, 0.95, 0.12), hcol)

	# Stand 2 Signboard Tile 5 ("VỊ TRÍ ĐỖ S2 · TRỰC CHIẾN / NHÀ VÒM BẢO VỆ C-295 AEW") high on North crown facing Runway!
	var crown_y := s2y + wall_h + arch_rise - 0.52
	_st_box(st_vc, Vector3(s2x, crown_y, -309.20), Vector3(6.60, 1.75, 0.14), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(s2x, crown_y, -309.29), Vector2(6.30, 1.56), PI, 520, 344, 256, 168)

	# Stand 2 Interior Floor Markings (Yellow "S2", nose stop bar & red-white interior wingtip clearance borders)
	_st_box(st_vc, Vector3(s2x - 5.2, MARKING_Y - 0.004, -287.8), Vector3(4.20, 0.010, 3.20), c_slate)
	_append_ground_letter_s(st_vc, s2x - 6.1, MARKING_Y + 0.004, -287.8, c_yellow)
	_append_ground_digit_2(st_vc, s2x - 4.1, MARKING_Y + 0.004, -287.8, c_yellow)
	_st_box(st_vc, Vector3(s2x, MARKING_TOP_Y, -305.5), Vector3(5.40, 0.012, 0.42), c_yellow)
	_st_box(st_vc, Vector3(s2x, MARKING_TOP_Y, -304.2), Vector3(3.20, 0.012, 0.22), c_white)
	for qi in range(10):
		var qz := lerpf(-307.2, -285.2, float(qi) / 9.0)
		var qcol := c_red if (qi % 2 == 0) else c_white
		_st_box(st_vc, Vector3(s2x - 14.3, MARKING_Y, qz), Vector3(0.32, 0.014, 1.45), qcol)
		_st_box(st_vc, Vector3(s2x + 14.3, MARKING_Y, qz), Vector3(0.32, 0.014, 1.45), qcol)

	# Overhead Emissive Ceiling Strip Lights inside Stand 2 Alert Shelter (0 dynamic lights!)
	for strip_x: float in [s2x - 5.2, s2x + 5.2]:
		var arch_u := clampf(absf(strip_x - s2x) / half_w, 0.0, 0.95)
		var strip_y := s2y + wall_h + cos(asin(arch_u)) * arch_rise - 0.56
		for si_l in range(4):
			var sz_l := lerpf(-305.5, -287.5, float(si_l) / 3.0)
			_st_box(st_vc, Vector3(strip_x, strip_y + 0.08, sz_l), Vector3(0.42, 0.10, 3.60), c_slate)
			_st_box(st_emit, Vector3(strip_x, strip_y, sz_l), Vector3(0.30, 0.06, 3.40), c_led_bay)


func _build_stand2_arched_roof_and_frames(
	cx: float,
	base_y: float,
	cz: float,
	half_w: float,
	half_d: float,
	wall_h: float,
	arch_rise: float,
	m_roof_blue: Material,
	m_steel: Material,
	st_vc: SurfaceTool,
	st_emit: SurfaceTool
) -> void:
	var st_roof := SurfaceTool.new()
	st_roof.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_frames := SurfaceTool.new()
	st_frames.begin(Mesh.PRIMITIVE_TRIANGLES)

	var arch_segs: int = 16
	var roof_thick: float = 0.28
	var roof_hz: float = half_d + 0.45
	var c_frame := Color(0.15, 0.27, 0.42)
	var c_red_obst := Color(1.0, 0.16, 0.10)

	for i in range(arch_segs):
		var u0 := float(i) / float(arch_segs)
		var u1 := float(i + 1) / float(arch_segs)
		var a0 := lerpf(-PI * 0.5, PI * 0.5, u0)
		var a1 := lerpf(-PI * 0.5, PI * 0.5, u1)
		var x0 := sin(a0) * (half_w + 0.35)
		var y0 := base_y + wall_h + cos(a0) * arch_rise
		var x1 := sin(a1) * (half_w + 0.35)
		var y1 := base_y + wall_h + cos(a1) * arch_rise

		var o0n := Vector3(cx + x0, y0, cz - roof_hz)
		var o1n := Vector3(cx + x1, y1, cz - roof_hz)
		var o1s := Vector3(cx + x1, y1, cz + roof_hz)
		var o0s := Vector3(cx + x0, y0, cz + roof_hz)
		var n_out := Vector3(sin((a0 + a1) * 0.5) * 0.45, maxf(cos((a0 + a1) * 0.5), 0.18), 0.0).normalized()

		# Outer corrugated naval-blue roof skin
		_st_add_uv_quad(
			st_roof, o0n, o1n, o1s, o0s, n_out,
			Vector2(u0 * 9.0, 0.0), Vector2(u1 * 9.0, 0.0),
			Vector2(u1 * 9.0, 6.0), Vector2(u0 * 9.0, 6.0)
		)
		# Inner arched roof ceiling soffit (visible from interior!)
		var i0n := o0n - n_out * roof_thick
		var i1n := o1n - n_out * roof_thick
		var i1s := o1s - n_out * roof_thick
		var i0s := o0s - n_out * roof_thick
		_st_add_uv_quad(
			st_roof, i0s, i1s, i1n, i0n, -n_out,
			Vector2(u0 * 9.0, 0.0), Vector2(u1 * 9.0, 0.0),
			Vector2(u1 * 9.0, 6.0), Vector2(u0 * 9.0, 6.0)
		)
		# North & South arched fascia thickness edge
		_st_add_uv_quad(st_roof, o0n, o1n, i1n, i0n, Vector3(0.0, 0.0, -1.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
		_st_add_uv_quad(st_roof, o1s, o0s, i0s, i1s, Vector3(0.0, 0.0, 1.0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))

		# South arched rear gable closure above louvers (Z = cz + half_d - 0.15)
		var gz := cz + half_d - 0.15
		var g_bot0 := Vector3(cx + x0 * 0.96, base_y + wall_h - 0.08, gz)
		var g_bot1 := Vector3(cx + x1 * 0.96, base_y + wall_h - 0.08, gz)
		var g_top0 := Vector3(cx + x0 * 0.96, y0 - 0.12, gz)
		var g_top1 := Vector3(cx + x1 * 0.96, y1 - 0.12, gz)
		_st_add_uv_quad(st_frames, g_top0, g_top1, g_bot1, g_bot0, Vector3(0.0, 0.0, 1.0), Vector2(u0 * 6.0, 0), Vector2(u1 * 6.0, 0), Vector2(u1 * 6.0, 2.0), Vector2(u0 * 6.0, 2.0))
		_st_add_uv_quad(st_frames, g_top1, g_top0, g_bot0, g_bot1, Vector3(0.0, 0.0, -1.0), Vector2(u0 * 6.0, 0), Vector2(u1 * 6.0, 0), Vector2(u1 * 6.0, 2.0), Vector2(u0 * 6.0, 2.0))

		# 7 Structural Naval-Blue Steel Arch Portal Ribs inside & along roof curve
		var seg_mid := Vector3(cx + (x0 + x1) * 0.5, (y0 + y1) * 0.5, 0.0)
		var seg_vec := Vector3(x1 - x0, y1 - y0, 0.0)
		var seg_len := seg_vec.length()
		var seg_roll := atan2(seg_vec.y, seg_vec.x)
		for ri in range(7):
			var rz := lerpf(cz - half_d + 0.4, cz + half_d - 0.4, float(ri) / 6.0)
			var rib_pos := Vector3(seg_mid.x, seg_mid.y, rz) - n_out * 0.34
			_st_box(st_vc, rib_pos, Vector3(seg_len + 0.10, 0.34, 0.38), c_frame, Vector3(0.0, 0.0, seg_roll))

	st_roof.generate_normals()
	var roof_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_roof, m_roof_blue)
	var roof_mi := MeshInstance3D.new()
	roof_mi.mesh = roof_mesh
	roof_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_static_root.add_child(roof_mi)

	st_frames.generate_normals()
	var frame_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_frames, m_steel)
	var frame_mi := MeshInstance3D.new()
	frame_mi.mesh = frame_mesh
	frame_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_static_root.add_child(frame_mi)

	# Dual Emissive Red Aviation Obstruction Beacons atop Shelter Crown (North & South ridge tips, 0 dynamic lights!)
	var peak_y := base_y + wall_h + arch_rise + 0.25
	for bz_o: float in [cz - half_d + 0.2, cz + half_d - 0.2]:
		_st_cyl(st_vc, Vector3(cx, peak_y - 0.05, bz_o), 0.06, 0.08, 0.42, c_frame, 6)
		_st_sphere(st_emit, Vector3(cx, peak_y + 0.22, bz_o), 0.16, c_red_obst, 8, 5)


# ==============================================================================
# 3. JET-A1 AVIATION FUEL FARM (PLOT P3: X[-176..-150], Z[-304..-268], Y=2.52)
#    Strictly L-shaped so SE corner X[-155..-150], Z[-277..-268] stays >=2.55m
#    clear of uav_barracks (X[-154.95..-137.05], Z[-276.45..-263.55])!
#    East Loading Gantry at (-152.6, 2.52, -286.0) faces Tanker stop (-146, -286).
# ==============================================================================

func _build_jet_a1_fuel_farm(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	st_signs: SurfaceTool
) -> void:
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_green := WorldBuilderUtils.get_mat("shutter_green")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_yellow := WorldBuilderUtils.get_mat("yellow_paint")

	var c_white := Color(0.92, 0.93, 0.94)
	var c_red := Color(0.84, 0.14, 0.12)
	var c_yellow := Color(0.92, 0.76, 0.14)
	var c_black := Color(0.14, 0.16, 0.18)
	var c_steel := Color(0.32, 0.38, 0.44)
	var c_pipe_gold := Color(0.86, 0.68, 0.16)
	var c_pipe_silver := Color(0.72, 0.76, 0.80)
	var c_copper := Color(0.76, 0.44, 0.24)
	var c_green_pump := Color(0.18, 0.46, 0.30)
	var c_red_obst := Color(1.0, 0.16, 0.10)
	var base_y: float = GROUND_Y

	# ---- A. Containment Bund Pad & Low Concrete Bund Walls (X[-175.2..-157.8], Z[-303.2..-281.8]) ----
	var bx0: float = -175.2
	var bx1: float = -157.8
	var bz0: float = -303.2
	var bz1: float = -281.8
	var bcx := (bx0 + bx1) * 0.5 # -166.5
	var bcz := (bz0 + bz1) * 0.5 # -292.5
	var bw := bx1 - bx0 # 17.4m
	var bd := bz1 - bz0 # 21.4m
	var bund_h: float = 1.15

	WorldBuilderUtils.add_slab(_static_root, bx0, bx1, bz0, bz1, base_y + 0.04, 0.08, m_conc_dark, false)
	# 4 Containment bund walls with yellow-black safety top coping
	WorldBuilderUtils.add_box(_static_root, Vector3(bcx, base_y + bund_h * 0.5, bz0), Vector3(bw, bund_h, 0.42), m_conc, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(bcx, base_y + bund_h * 0.5, bz1), Vector3(bw, bund_h, 0.42), m_conc, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(bx0, base_y + bund_h * 0.5, bcz), Vector3(0.42, bund_h, bd), m_conc, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(bx1, base_y + bund_h * 0.5, bcz), Vector3(0.42, bund_h, bd), m_conc, false, true)
	# Yellow top coping bands on bund perimeter
	_st_box(st_vc, Vector3(bcx, base_y + bund_h + 0.04, bz0), Vector3(bw + 0.10, 0.08, 0.48), c_yellow)
	_st_box(st_vc, Vector3(bcx, base_y + bund_h + 0.04, bz1), Vector3(bw + 0.10, 0.08, 0.48), c_yellow)
	_st_box(st_vc, Vector3(bx0, base_y + bund_h + 0.04, bcz), Vector3(0.48, 0.08, bd + 0.10), c_yellow)
	_st_box(st_vc, Vector3(bx1, base_y + bund_h + 0.04, bcz), Vector3(0.48, 0.08, bd + 0.10), c_yellow)
	# Bund wall colliders
	_add_box_collider(Vector3(bcx, base_y + bund_h * 0.5, bz0), Vector3(bw, bund_h, 0.50))
	_add_box_collider(Vector3(bcx, base_y + bund_h * 0.5, bz1), Vector3(bw, bund_h, 0.50))
	_add_box_collider(Vector3(bx0, base_y + bund_h * 0.5, bcz), Vector3(0.50, bund_h, bd))
	_add_box_collider(Vector3(bx1, base_y + bund_h * 0.5, bcz), Vector3(0.50, bund_h, bd))

	# Compact steel bund crossover maintenance steps on South wall (-166.5, -281.8)
	for st_i in range(4):
		var sy := base_y + 0.25 + float(st_i) * 0.28
		var sz_out := bz1 + 1.05 - float(st_i) * 0.28
		var sz_in := bz1 - 1.05 + float(st_i) * 0.28
		_st_box(st_vc, Vector3(bcx, sy, sz_out), Vector3(1.15, 0.06, 0.26), c_steel)
		_st_box(st_vc, Vector3(bcx, sy, sz_in), Vector3(1.15, 0.06, 0.26), c_steel)
	_st_box(st_vc, Vector3(bcx, base_y + bund_h + 0.12, bz1), Vector3(1.20, 0.08, 0.65), c_steel)

	# ---- B. Three Horizontal Cylindrical Steel Jet-A1 Fuel Tanks (L = 10.0m, R = 1.6m) ----
	var tank_zs: Array[float] = [-299.0, -292.5, -286.0]
	var tank_y: float = base_y + 2.45
	var tank_len: float = 10.0
	var tank_r: float = 1.60

	for tz: float in tank_zs:
		# 3 Heavy concrete saddle cradles per tank
		for cx_c: float in [bcx - 3.6, bcx, bcx + 3.6]:
			WorldBuilderUtils.add_box(_static_root, Vector3(cx_c, base_y + 0.72, tz), Vector3(0.58, 1.44, 2.85), m_conc, false, true)
		# Main horizontal white steel cylinder (CylinderMesh rotated Z=PI*0.5 -> aligned along X!)
		var cyl_main := WorldBuilderUtils.add_cylinder(_static_root, Vector3(bcx, tank_y, tz), tank_r, tank_r, tank_len, m_white, false, true, 16)
		cyl_main.rotation.z = PI * 0.5
		# Red & aviation-yellow circumferential Jet-A1 identification bands
		var band_y1 := WorldBuilderUtils.add_cylinder(_static_root, Vector3(bcx - 2.2, tank_y, tz), tank_r + 0.03, tank_r + 0.03, 0.68, m_yellow, false, false, 16)
		band_y1.rotation.z = PI * 0.5
		var band_r1 := WorldBuilderUtils.add_cylinder(_static_root, Vector3(bcx - 1.45, tank_y, tz), tank_r + 0.03, tank_r + 0.03, 0.52, m_red, false, false, 16)
		band_r1.rotation.z = PI * 0.5
		var band_y2 := WorldBuilderUtils.add_cylinder(_static_root, Vector3(bcx + 2.2, tank_y, tz), tank_r + 0.03, tank_r + 0.03, 0.68, m_yellow, false, false, 16)
		band_y2.rotation.z = PI * 0.5
		var band_r2 := WorldBuilderUtils.add_cylinder(_static_root, Vector3(bcx + 1.45, tank_y, tz), tank_r + 0.03, tank_r + 0.03, 0.52, m_red, false, false, 16)
		band_r2.rotation.z = PI * 0.5
		# Domed steel end caps + top inspection hatch, pressure-relief vent & safety handrail catwalk
		_st_cyl_x(st_vc, Vector3(bcx - tank_len * 0.5 - 0.14, tank_y, tz), tank_r * 0.90, 0.30, c_white, 12)
		_st_cyl_x(st_vc, Vector3(bcx + tank_len * 0.5 + 0.14, tank_y, tz), tank_r * 0.90, 0.30, c_white, 12)
		_st_cyl(st_vc, Vector3(bcx, tank_y + tank_r + 0.20, tz), 0.36, 0.40, 0.36, c_red, 10)
		_st_cyl(st_vc, Vector3(bcx + 2.8, tank_y + tank_r + 0.42, tz), 0.10, 0.12, 0.80, c_pipe_silver, 8)
		_st_box(st_vc, Vector3(bcx, tank_y + tank_r + 0.12, tz), Vector3(7.4, 0.08, 0.85), c_steel)
		for rx_h: float in [-3.5, 0.0, 3.5]:
			_st_box(st_vc, Vector3(bcx + rx_h, tank_y + tank_r + 0.62, tz - 0.40), Vector3(0.06, 0.96, 0.06), c_yellow)
			_st_box(st_vc, Vector3(bcx + rx_h, tank_y + tank_r + 0.62, tz + 0.40), Vector3(0.06, 0.96, 0.06), c_yellow)
		_st_box(st_vc, Vector3(bcx, tank_y + tank_r + 1.08, tz - 0.40), Vector3(7.1, 0.06, 0.06), c_yellow)
		_st_box(st_vc, Vector3(bcx, tank_y + tank_r + 1.08, tz + 0.40), Vector3(7.1, 0.06, 0.06), c_yellow)

		# Feed manifold pipe linking East end of tank to main collector pipe (X = -159.2)
		_st_cyl_x(st_vc, Vector3(-160.2, base_y + 1.45, tz), 0.14, 2.60, c_pipe_gold, 8)
		# Tank collider
		_add_box_collider(Vector3(bcx, tank_y, tz), Vector3(tank_len + 0.6, tank_r * 2.1, tank_r * 2.1))

	# Main N-S fuel collector manifold pipe inside East edge of bund (-159.2, Z[-299..-286]) + pipe bridge to Pump House & Gantry
	_st_cyl_z(st_vc, Vector3(-159.2, base_y + 1.45, -292.5), 0.17, 13.4, c_pipe_gold, 8)
	# Overhead steel fuel transfer pipe rack linking Bund (-159.2) -> Loading Gantry (-152.6) at Y = +4.25m
	_st_cyl(st_vc, Vector3(-159.2, base_y + 2.85, -286.0), 0.15, 0.15, 2.80, c_pipe_gold, 8)
	_st_cyl_x(st_vc, Vector3(-155.9, base_y + 4.25, -286.0), 0.15, 6.80, c_pipe_gold, 8)
	_st_cyl_x(st_vc, Vector3(-155.9, base_y + 4.25, -285.5), 0.11, 6.80, c_red, 8) # Fire-suppression foam header
	# South transfer pipe linking Bund -> Pump House (-169.0, -277.0)
	_st_cyl_z(st_vc, Vector3(-168.5, base_y + 1.45, -279.5), 0.15, 5.40, c_pipe_gold, 8)
	_st_cyl_z(st_vc, Vector3(-167.8, base_y + 1.45, -279.5), 0.12, 5.40, c_pipe_silver, 8)

	# ---- C. Green Corrugated-Roof Pump House (X[-174..-164], Z[-277..-270] -> 9.05m clear West of uav_barracks!) ----
	var ph_c := Vector3(-169.0, base_y, -273.5)
	WorldBuilderUtils.add_box(_static_root, ph_c + Vector3(0.0, 1.90, 0.0), Vector3(10.0, 3.80, 7.0), m_cream, false, true)
	WorldBuilderUtils.add_box(_static_root, ph_c + Vector3(0.0, 0.22, 0.0), Vector3(10.25, 0.44, 7.25), m_conc_dark, false, false)
	# Green corrugated pitched roof (2 sloped panels -> Matte PBR shutter_green!)
	var ph_roof_n := WorldBuilderUtils.add_box(_static_root, ph_c + Vector3(0.0, 4.24, -1.95), Vector3(10.9, 0.16, 4.35), m_green, false, true)
	ph_roof_n.rotation.x = -0.22
	var ph_roof_s := WorldBuilderUtils.add_box(_static_root, ph_c + Vector3(0.0, 4.24,  1.95), Vector3(10.9, 0.16, 4.35), m_green, false, true)
	ph_roof_s.rotation.x = 0.22
	WorldBuilderUtils.add_box(_static_root, ph_c + Vector3(0.0, 4.72, 0.0), Vector3(11.0, 0.18, 0.34), m_green, false, false)
	# Gable infill triangles approximated cleanly with tapered ridge blocks
	WorldBuilderUtils.add_box(_static_root, ph_c + Vector3(0.0, 4.18, 0.0), Vector3(9.95, 0.78, 3.40), m_cream, false, false)

	# Industrial double steel doors, ventilation louvers, red fire-safety stripe & exterior fuel filter-separator skids
	_st_box(st_vc, ph_c + Vector3(0.0, 1.30, 3.55), Vector3(2.20, 2.40, 0.10), c_steel)
	_st_box(st_vc, ph_c + Vector3(0.0, 1.30, 3.60), Vector3(0.08, 2.32, 0.04), c_yellow)
	for lx_p: float in [-3.4, 3.4]:
		_st_box(st_vc, ph_c + Vector3(lx_p, 2.35, 3.54), Vector3(1.55, 0.92, 0.08), c_steel)
		_st_box(st_vc, ph_c + Vector3(lx_p, 2.35, -3.54), Vector3(1.55, 0.92, 0.08), c_steel)
	_st_box(st_vc, ph_c + Vector3(0.0, 3.45, 3.54), Vector3(10.08, 0.26, 0.06), c_red)
	_st_box(st_vc, ph_c + Vector3(5.04, 3.45, 0.0), Vector3(0.06, 0.26, 7.08), c_red)
	# Exterior horizontal filter-separator vessels & red fire-extinguisher cabinet on North/East pump house pad
	_st_cyl_x(st_vc, ph_c + Vector3(2.6, 0.88, -4.25), 0.42, 2.40, c_green_pump, 10)
	_st_box(st_vc, ph_c + Vector3(-2.4, 0.72, -4.15), Vector3(1.65, 1.10, 0.95), c_steel)
	_st_box(st_vc, ph_c + Vector3(5.22, 0.95, 2.15), Vector3(0.40, 1.25, 0.85), c_red)

	_add_box_collider(ph_c + Vector3(0.0, 2.00, 0.0), Vector3(10.0, 4.00, 7.0))
	occluder_boxes.append(AABB(Vector3(-173.6, base_y + 0.1, -276.6), Vector3(9.2, 3.6, 6.2)))

	# ---- D. Fuel Tanker Loading Gantry on East Edge (X[-155.6..-150.2], Z[-290.8..-281.2] facing -146,-286!) ----
	var gc := Vector3(-153.0, base_y, -286.0)
	WorldBuilderUtils.add_slab(_static_root, -155.8, -150.2, -291.2, -280.8, base_y + 0.08, 0.10, m_conc_dark, false)
	# 4 Naval-Steel Gantry Columns + Elevated Canopy Roof (4.65m clear height)
	for gcx_off: float in [-2.0, 1.6]:
		for gcz_off: float in [-4.2, 4.2]:
			var gp := gc + Vector3(gcx_off, 2.45, gcz_off)
			WorldBuilderUtils.add_box(_static_root, gp, Vector3(0.32, 4.90, 0.32), m_steel, false, true)
			_st_box(st_vc, gc + Vector3(gcx_off, 0.55, gcz_off), Vector3(0.40, 1.10, 0.40), c_yellow)
			_add_box_collider(gp, Vector3(0.40, 4.90, 0.40))
	WorldBuilderUtils.add_box(_static_root, gc + Vector3(0.20, 5.02, 0.0), Vector3(5.20, 0.36, 9.80), m_steel, false, true)
	WorldBuilderUtils.add_box(_static_root, gc + Vector3(0.20, 5.26, 0.0), Vector3(5.36, 0.14, 10.0), m_yellow, false, false)
	# Articulated Jet-A1 Fueling Arms, Flow Metering Console & Emergency Shut-Off Post facing East (+X toward tanker!)
	_st_box(st_vc, gc + Vector3(0.40, 1.15, 0.0), Vector3(0.95, 1.85, 2.20), c_white)
	_st_box(st_vc, gc + Vector3(0.92, 1.45, 0.0), Vector3(0.08, 0.65, 1.55), c_black)
	_st_cyl(st_vc, gc + Vector3(0.40, 3.20, -1.4), 0.11, 0.11, 2.40, c_pipe_gold, 8)
	_st_cyl_x(st_vc, gc + Vector3(1.55, 3.85, -1.4), 0.10, 2.30, c_pipe_gold, 8)
	_st_cyl(st_vc, gc + Vector3(2.60, 2.75, -1.4), 0.08, 0.09, 2.20, c_yellow, 8)
	_st_cyl(st_vc, gc + Vector3(0.40, 3.20,  1.4), 0.11, 0.11, 2.40, c_pipe_gold, 8)
	_st_cyl_x(st_vc, gc + Vector3(1.55, 3.85,  1.4), 0.10, 2.30, c_pipe_gold, 8)
	_st_cyl(st_vc, gc + Vector3(2.60, 2.75,  1.4), 0.08, 0.09, 2.20, c_yellow, 8)
	# Red Emergency Shutoff Pedestal + Under-Canopy Emissive Work Lights (0 dynamic lights!)
	_st_box(st_vc, gc + Vector3(1.65, 0.68, 3.0), Vector3(0.32, 1.36, 0.32), c_red)
	_st_box(st_emit, gc + Vector3(0.30, 4.82, -2.2), Vector3(0.28, 0.06, 2.80), Color(1.0, 0.95, 0.82))
	_st_box(st_emit, gc + Vector3(0.30, 4.82,  2.2), Vector3(0.28, 0.06, 2.80), Color(1.0, 0.95, 0.82))

	# ---- E. Two Tall Red-White Striped Lightning Protection Masts (H = 16.0m, emissive top beacons!) ----
	var mast_pts: Array[Vector3] = [
		Vector3(-175.6, base_y, -303.6),
		Vector3(-175.6, base_y, -268.6),
	]
	for mp: Vector3 in mast_pts:
		WorldBuilderUtils.add_box(_static_root, mp + Vector3(0.0, 0.35, 0.0), Vector3(0.92, 0.70, 0.92), m_conc, false, false)
		for seg_m in range(8):
			var sy_m := 0.70 + float(seg_m) * 1.85 + 0.925
			var r_bot := lerpf(0.24, 0.09, float(seg_m) / 8.0)
			var r_top := lerpf(0.24, 0.09, float(seg_m + 1) / 8.0)
			var smat := m_red if (seg_m % 2 == 0) else m_white
			WorldBuilderUtils.add_cylinder(_static_root, mp + Vector3(0.0, sy_m, 0.0), r_top, r_bot, 1.85, smat, false, false, 8)
		# Copper tri-prong lightning arrestor rod + HDR red aviation obstruction beacon
		_st_cyl(st_vc, mp + Vector3(0.0, 15.95, 0.0), 0.025, 0.055, 1.15, c_copper, 6)
		_st_sphere(st_emit, mp + Vector3(0.0, 15.62, 0.0), 0.16, c_red_obst, 8, 5)
		_add_box_collider(mp + Vector3(0.0, 1.20, 0.0), Vector3(0.95, 2.40, 0.95))

	# ---- F. Jet-A1 Fuel Farm Signboard (Tile 2) & Fire-Safety / No-Smoking Plaque (Tile 3) ----
	# Tile 2 on East Gantry Fascia facing Tanker stop (-146, -286) AND on Pump House South facade
	_st_box(st_vc, gc + Vector3(2.85, 5.10, 0.0), Vector3(0.10, 1.48, 4.90), c_red)
	_add_atlas_sign_quad(st_signs, gc + Vector3(2.93, 5.10, 0.0), Vector2(4.70, 1.36), PI * 0.5, 0, 168, 512, 168)
	_st_box(st_vc, ph_c + Vector3(0.0, 3.05, 3.56), Vector3(4.80, 1.38, 0.10), c_red)
	_add_atlas_sign_quad(st_signs, ph_c + Vector3(0.0, 3.05, 3.64), Vector2(4.60, 1.28), 0.0, 0, 168, 512, 168)

	# Tile 3 ("CẤM LỬA - CẤM HÚT THUỐC / NGUY HIỂM CHÁY NỔ") on East Bund Wall & Pump House East Wall
	_st_box(st_vc, Vector3(bx1 + 0.26, base_y + 1.55, bcz), Vector3(0.10, 1.32, 3.70), c_white)
	_st_cyl(st_vc, Vector3(bx1 + 0.26, base_y + 0.78, bcz - 1.4), 0.06, 0.06, 1.56, c_steel, 6)
	_st_cyl(st_vc, Vector3(bx1 + 0.26, base_y + 0.78, bcz + 1.4), 0.06, 0.06, 1.56, c_steel, 6)
	_add_atlas_sign_quad(st_signs, Vector3(bx1 + 0.34, base_y + 1.55, bcz), Vector2(3.52, 1.20), PI * 0.5, 520, 168, 504, 168)
	_st_box(st_vc, ph_c + Vector3(5.06, 2.25, -0.40), Vector3(0.10, 1.26, 3.50), c_white)
	_add_atlas_sign_quad(st_signs, ph_c + Vector3(5.14, 2.25, -0.40), Vector2(3.34, 1.14), PI * 0.5, 520, 168, 504, 168)


# ==============================================================================
# 4. ARFF AIRPORT FIRE STATION (X[+42..+52], Z[-264..-256.5], Y=2.52)
#    Open East/North drive-out bay + Procedural 6x6 Red-Yellow ARFF Crash Tender
#    with alternating Red/Blue roof emergency lightbar driven by set_alert_mode()!
# ==============================================================================

func _build_arff_fire_station_and_tender(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	st_signs: SurfaceTool
) -> void:
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")

	var c_red := Color(0.84, 0.13, 0.11)
	var c_yellow := Color(0.94, 0.84, 0.14)
	var c_white := Color(0.93, 0.94, 0.95)
	var c_slate := Color(0.20, 0.24, 0.28)
	var c_glass := Color(0.12, 0.26, 0.38)
	var c_silver := Color(0.72, 0.76, 0.80)
	var c_glow := Color(0.96, 0.98, 1.0)
	var base_y: float = GROUND_Y

	# Firehouse footprint: X[42.0..52.0] (10.0m), Z[-264.0..-256.5] (7.5m), H = 4.9m
	# West Enclosed Crew & Foam Room: X[42.0..45.2], Z[-264.0..-256.5]
	WorldBuilderUtils.add_box(_static_root, Vector3(43.6, base_y + 2.35, -260.25), Vector3(3.20, 4.70, 7.50), m_cream, false, true)
	# South Solid Back Wall across open apparatus bay: X[45.2..52.0], Z = -256.75
	WorldBuilderUtils.add_box(_static_root, Vector3(48.6, base_y + 2.35, -256.75), Vector3(6.80, 4.70, 0.50), m_cream, false, true)
	# NE Corner Steel Roof Column (leaves BOTH North Z=-264 & East X=52 bay faces wide open!)
	WorldBuilderUtils.add_box(_static_root, Vector3(51.78, base_y + 2.20, -263.78), Vector3(0.44, 4.40, 0.44), m_steel, false, true)
	# Flat Reinforced Firehouse Roof Canopy & Bold Red-White Aviation Fire Fascia
	WorldBuilderUtils.add_box(_static_root, Vector3(47.0, base_y + 4.62, -260.25), Vector3(10.50, 0.48, 8.00), m_red, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(47.0, base_y + 4.94, -260.25), Vector3(10.65, 0.16, 8.15), m_white, false, false)
	WorldBuilderUtils.add_slab(_static_root, 45.2, 52.0, -264.0, -257.0, base_y + 0.03, 0.06, m_conc_dark, false)

	# Crew Room Window, Rescue Door, Hose Cabinet, Floor Bay Stripes & Ceiling Bay Light Strips
	_add_vc_framed_window(st_vc, Vector3(43.6, base_y + 2.25, -264.02), PI, 2.00, 1.35, c_white, c_glass)
	_st_box(st_vc, Vector3(45.24, base_y + 1.15, -258.4), Vector3(0.08, 2.20, 1.05), c_red)
	_st_box(st_vc, Vector3(48.5, base_y + 1.05, -257.20), Vector3(1.65, 1.85, 0.48), c_red)
	_st_box(st_vc, Vector3(48.5, base_y + 1.35, -257.46), Vector3(1.30, 0.85, 0.05), c_white)
	# High-visibility red-white bay lintel trim & yellow parking lines on apparatus floor
	for si_a in range(7):
		var sx_a := lerpf(45.8, 51.3, float(si_a) / 6.0)
		_st_box(st_vc, Vector3(sx_a, base_y + 4.28, -264.05), Vector3(0.78, 0.24, 0.12), c_red if (si_a % 2 == 0) else c_white)
	_st_box(st_vc, Vector3(46.0, base_y + 0.038, -260.6), Vector3(0.18, 0.012, 6.20), c_yellow)
	_st_box(st_vc, Vector3(51.1, base_y + 0.038, -260.6), Vector3(0.18, 0.012, 6.20), c_yellow)
	# Emissive bay ceiling strip lights (0 dynamic lights!)
	_st_box(st_emit, Vector3(47.2, base_y + 4.35, -260.4), Vector3(0.24, 0.06, 4.80), c_glow)
	_st_box(st_emit, Vector3(50.2, base_y + 4.35, -260.4), Vector3(0.24, 0.06, 4.80), c_glow)
	# Rooftop fire alarm siren dome & whip mast (non-colliding trim)
	_st_cyl(st_vc, Vector3(43.2, base_y + 5.55, -261.8), 0.12, 0.24, 1.05, c_silver, 8)
	_st_cyl(st_vc, Vector3(43.2, base_y + 6.45, -261.8), 0.03, 0.04, 1.20, c_slate, 6)

	# Tile 4 Signboard ("TRẠM CỨU HỎA SÂN BAY · ARFF") on North fascia (facing ATC/Apron) & East fascia (facing Terminal)
	_st_box(st_vc, Vector3(47.0, base_y + 4.72, -264.28), Vector3(6.10, 1.24, 0.10), c_red)
	_add_atlas_sign_quad(st_signs, Vector3(47.0, base_y + 4.72, -264.35), Vector2(5.90, 1.12), PI, 0, 344, 512, 168)
	_st_box(st_vc, Vector3(52.28, base_y + 4.72, -260.25), Vector3(0.10, 1.24, 5.20), c_red)
	_add_atlas_sign_quad(st_signs, Vector3(52.35, base_y + 4.72, -260.25), Vector2(5.00, 1.12), PI * 0.5, 0, 344, 512, 168)

	# ARFF Firehouse Colliders & Conservative Occluders (keep open bay un-occluded!)
	_add_box_collider(Vector3(43.6, base_y + 2.40, -260.25), Vector3(3.20, 4.80, 7.50))
	_add_box_collider(Vector3(48.6, base_y + 2.40, -256.75), Vector3(6.80, 4.80, 0.55))
	_add_box_collider(Vector3(51.78, base_y + 2.25, -263.78), Vector3(0.52, 4.50, 0.52))
	occluder_boxes.append(AABB(Vector3(42.3, base_y + 0.1, -263.6), Vector3(2.6, 4.3, 6.8)))
	occluder_boxes.append(AABB(Vector3(45.2, base_y + 0.1, -257.0), Vector3(6.4, 4.3, 0.45)))

	# ---- Procedural 6x6 Red-Yellow Airport Crash Tender (ARFF Fire Truck) ----
	# Parked inside/nose-out facing North-East (yaw = -26 deg) ready to scramble onto Apron & Runway!
	var arff_pos := Vector3(48.75, base_y + 0.03, -260.55)
	var arff_yaw := deg_to_rad(-26.0)
	_arff_truck_root = _build_arff_6x6_crash_tender(arff_pos, arff_yaw)
	add_child(_arff_truck_root)
	_add_box_collider(arff_pos + Vector3(0.0, 1.50, 0.0), Vector3(2.85, 3.00, 6.75), arff_yaw)


func _build_arff_6x6_crash_tender(world_pos: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.name = "ARFFCrashTender6x6"
	root.position = world_pos
	root.rotation.y = yaw
	root.set_meta("no_batch", true)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_fire_red := Color(0.84, 0.12, 0.10)
	var c_lime_yel := Color(0.92, 0.86, 0.14)
	var c_white := Color(0.93, 0.94, 0.95)
	var c_dark := Color(0.14, 0.15, 0.17)
	var c_tire := Color(0.11, 0.12, 0.13)
	var c_hub := Color(0.62, 0.66, 0.70)
	var c_glass := Color(0.10, 0.22, 0.34)
	var c_chrome := Color(0.76, 0.80, 0.84)
	var c_turret := Color(0.24, 0.28, 0.32)

	# Local -Z = Front Nose, +Z = Rear!
	# Heavy 6x6 armored chassis frame & front bumper
	_st_box(st, Vector3(0.0, 0.68, 0.05), Vector3(2.42, 0.44, 6.45), c_dark)
	_st_box(st, Vector3(0.0, 0.74, -3.22), Vector3(2.62, 0.46, 0.42), c_lime_yel)
	_st_box(st, Vector3(0.0, 0.62, 3.24), Vector3(2.54, 0.36, 0.26), c_lime_yel)

	# Forward sloped panoramic Airport Crash Tender cab (Z in [-3.12..-1.05])
	_st_box(st, Vector3(0.0, 1.56, -1.96), Vector3(2.58, 1.48, 2.05), c_fire_red)
	_st_box(st, Vector3(0.0, 2.48, -1.86), Vector3(2.46, 0.42, 1.72), c_white)
	# Sloped front nose & wide panoramic armored windshield
	_st_box(st, Vector3(0.0, 1.18, -2.98), Vector3(2.52, 0.72, 0.34), c_fire_red, Vector3(0.24, 0.0, 0.0))
	_st_box(st, Vector3(0.0, 1.98, -2.86), Vector3(2.34, 0.82, 0.16), c_glass, Vector3(-0.26, 0.0, 0.0))
	# Side cab windows & reflective lime-yellow speed chevrons
	for sx: float in [-1.30, 1.30]:
		_st_box(st, Vector3(sx, 1.96, -1.95), Vector3(0.06, 0.68, 1.38), c_glass)
		_st_box(st, Vector3(sx, 1.24, 0.15), Vector3(0.08, 0.30, 5.80), c_lime_yel)
		_st_box(st, Vector3(sx, 1.52, 0.15), Vector3(0.08, 0.12, 5.80), c_white)

	# Rear High-Capacity Water/Foam Tank Body & Roll-Up Chrome Equipment Lockers (Z in [-0.95..+3.18])
	_st_box(st, Vector3(0.0, 1.82, 1.10), Vector3(2.56, 1.86, 4.10), c_fire_red)
	_st_box(st, Vector3(0.0, 2.78, 1.10), Vector3(2.42, 0.14, 3.92), c_white)
	for sx_l: float in [-1.29, 1.29]:
		for lz: float in [-0.25, 1.05, 2.35]:
			_st_box(st, Vector3(sx_l, 1.96, lz), Vector3(0.06, 1.10, 1.05), c_chrome)
	# Rear red-yellow high-visibility chevron stripes & stainless access ladder
	for ci in range(4):
		var cy_r := 1.05 + float(ci) * 0.42
		_st_box(st, Vector3(0.0, cy_r, 3.17), Vector3(2.38, 0.18, 0.05), c_lime_yel if (ci % 2 == 0) else c_fire_red)
	for lx_r: float in [0.72, 1.04]:
		_st_cyl(st, Vector3(lx_r, 1.80, 3.24), 0.03, 0.03, 2.05, c_chrome, 6)
	for ri_r in range(6):
		_st_box(st, Vector3(0.88, 0.96 + float(ri_r) * 0.34, 3.24), Vector3(0.32, 0.04, 0.04), c_chrome)

	# 6 Rugged Off-Road 6x6 Tires (3 Axles: Front -2.05, Mid +0.92, Rear +2.25) + Wheel Arch Flares
	var axle_zs: Array[float] = [-2.05, 0.92, 2.25]
	for az: float in axle_zs:
		for wx: float in [-1.22, 1.22]:
			_st_cyl_x(st, Vector3(wx, 0.56, az), 0.56, 0.44, c_tire, 12)
			_st_cyl_x(st, Vector3(wx + signf(wx) * 0.04, 0.56, az), 0.30, 0.40, c_hub, 10)
			# Wheel arch flare above tire
			_st_box(st, Vector3(wx + signf(wx) * 0.08, 1.18, az), Vector3(0.24, 0.14, 1.24), c_dark)

	# Articulated Roof Water/Foam Turret Monitor (main cannon) + Front Bumper Sweeper Turret
	_st_cyl(st, Vector3(0.0, 2.86, -1.65), 0.24, 0.30, 0.38, c_turret, 10)
	_st_box(st, Vector3(0.0, 3.12, -1.65), Vector3(0.34, 0.30, 0.42), c_lime_yel)
	_st_cyl_z(st, Vector3(0.0, 3.22, -2.32), 0.10, 1.28, c_chrome, 8)
	_st_cyl_z(st, Vector3(0.0, 3.22, -2.98), 0.14, 0.24, c_turret, 8)
	# Front bumper mini-turret nozzle
	_st_cyl(st, Vector3(0.0, 1.04, -3.30), 0.10, 0.12, 0.24, c_turret, 8)
	_st_cyl_z(st, Vector3(0.0, 1.14, -3.52), 0.055, 0.42, c_chrome, 6)

	# Headlights (front lower bumper lenses)
	for hx: float in [-0.95, 0.95]:
		_st_box(st, Vector3(hx, 0.80, -3.44), Vector3(0.32, 0.16, 0.04), c_white)

	var body_mi := _commit_st_mesh(st, _m_vc_vehicle, "ARFFBodyVC", false)
	body_mi.set_meta("no_batch", true)
	root.add_child(body_mi)

	# Twin Emissive Red (port) & Blue (starboard) Roof Lightbars + Rear Corner Beacons (no_batch = true, 0 lights!)
	var st_red := SurfaceTool.new()
	st_red.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_red, Vector3(-0.62, 2.82, -2.35), Vector3(0.82, 0.24, 0.30), Color.WHITE)
	_st_cyl(st_red, Vector3(-1.05, 2.98, 2.95), 0.11, 0.13, 0.24, Color.WHITE, 8)
	var red_mi := _commit_st_mesh(st_red, _m_arff_red_beacon, "ARFFRedBeacons", false)
	red_mi.set_meta("no_batch", true)
	red_mi.visibility_range_end = 340.0
	root.add_child(red_mi)

	var st_blue := SurfaceTool.new()
	st_blue.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_blue, Vector3(0.62, 2.82, -2.35), Vector3(0.82, 0.24, 0.30), Color.WHITE)
	_st_cyl(st_blue, Vector3(1.05, 2.98, 2.95), 0.11, 0.13, 0.24, Color.WHITE, 8)
	var blue_mi := _commit_st_mesh(st_blue, _m_arff_blue_beacon, "ARFFBlueBeacons", false)
	blue_mi.set_meta("no_batch", true)
	blue_mi.visibility_range_end = 340.0
	root.add_child(blue_mi)

	return root


# ==============================================================================
# 5. GROUND SUPPORT EQUIPMENT (GSE) PARK [PLOT P4a: X[-72..-42], Z[-280..-266]]
#    & LIVE SERVICE GSE CLUSTER AT STAND 1 / STAND 2
# ==============================================================================

func _build_gse_park_and_service_cluster(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	st_signs: SurfaceTool
) -> void:
	var c_yellow := Color(0.92, 0.74, 0.14)
	var c_black := Color(0.14, 0.15, 0.17)
	var c_red := Color(0.84, 0.16, 0.12)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_navy := Color(0.16, 0.28, 0.44)
	var c_orange := Color(0.94, 0.36, 0.10)
	var c_steel := Color(0.36, 0.42, 0.48)
	var base_y: float = GROUND_Y

	# ---- A. Plot P4a GSE Park Markings, Wheel Stops, Cones & Spare Equipment (X[-72..-42], Z[-280..-266]) ----
	var p4_y := base_y + 0.018
	# Perimeter yellow GSE parking box (29.2m x 13.2m, strictly North of Z=-266 -> 5.5m clear of Tanker corridor Z=-260.5!)
	_st_box(st_vc, Vector3(-57.0, p4_y, -279.6), Vector3(29.2, 0.014, 0.22), c_yellow)
	_st_box(st_vc, Vector3(-57.0, p4_y, -266.4), Vector3(29.2, 0.014, 0.22), c_yellow)
	_st_box(st_vc, Vector3(-71.6, p4_y, -273.0), Vector3(0.22, 0.014, 13.2), c_yellow)
	_st_box(st_vc, Vector3(-42.4, p4_y, -273.0), Vector3(0.22, 0.014, 13.2), c_yellow)
	# 4 Equipment bay dividers & concrete wheel stops
	for div_x: float in [-64.3, -57.0, -49.7]:
		_st_box(st_vc, Vector3(div_x, p4_y, -273.0), Vector3(0.18, 0.014, 12.8), c_yellow)
	for bay_x: float in [-67.8, -60.6, -53.4, -46.0]:
		_st_box(st_vc, Vector3(bay_x, base_y + 0.11, -267.6), Vector3(2.80, 0.22, 0.28), c_black)
		_st_box(st_vc, Vector3(bay_x, base_y + 0.23, -267.6), Vector3(2.60, 0.04, 0.24), c_yellow)

	# GSE Park Directional Signboard Post at SE corner of P4a (post stops flush at sign box bottom 1.52 -> 0mm pole slice!)
	_st_cyl(st_vc, Vector3(-43.2, base_y + 0.76, -267.2), 0.07, 0.08, 1.52, c_navy, 8)
	_st_box(st_vc, Vector3(-43.2, base_y + 2.18, -267.2), Vector3(2.20, 1.32, 0.10), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(-43.2, base_y + 2.18, -267.13), Vector2(2.08, 1.20), 0.0, 784, 344, 240, 168)

	# Safety cones & spare aircraft towbar / chock rack in Bay 4 (-46.0, -273.0) -> 0 extra DC!
	for ci_c in range(5):
		var cz_c := -278.0 + float(ci_c) * 2.4
		_st_cyl(st_vc, Vector3(-44.0, base_y + 0.30, cz_c), 0.06, 0.22, 0.60, c_orange, 8)
		_st_cyl(st_vc, Vector3(-44.0, base_y + 0.34, cz_c), 0.12, 0.15, 0.14, c_white, 8)
	# Spare aircraft pushback towbars & cargo pallet dolly in Bay 3 (-53.4, -273.0) & Bay 2 (-60.6, -273.0)
	_append_cargo_dolly_static(st_vc, Vector3(-53.4, base_y, -273.0))
	_append_cargo_dolly_static(st_vc, Vector3(-46.8, base_y, -273.5))
	_add_box_collider(Vector3(-53.4, base_y + 0.55, -273.0), Vector3(2.40, 1.10, 3.60))
	_add_box_collider(Vector3(-46.8, base_y + 0.55, -273.5), Vector3(2.40, 1.10, 3.60))
	# Spare compact cargo high-loader parked cleanly in P4a Bay 2 (-60.6, 2.52, -273.0)
	_append_cargo_loader_geometry(st_vc, Vector3(-60.6, base_y, -273.0), PI)
	_add_box_collider(Vector3(-60.6, base_y + 1.05, -273.0), Vector3(2.70, 2.10, 5.40))

	# ---- B. Follow-Me UAZ Vehicle in Plot P4a Bay 1 (-67.6, 2.52, -273.0) [1 DC no_batch + glowing yellow LED bar!] ----
	var fm_pos := Vector3(-67.6, base_y, -273.0)
	_follow_me_root = _build_follow_me_uaz(fm_pos, PI, st_emit)
	add_child(_follow_me_root)
	_add_box_collider(fm_pos + Vector3(0.0, 0.98, 0.0), Vector3(1.90, 1.96, 4.15))

	# ---- C. Movable Passenger Boarding Stairs Truck near Stand 1 (1 DC, no_batch = true, smooth lerp!) ----
	_stairs_truck_root = _build_boarding_stairs_truck(STAIRS_STANDBY_POS, STAIRS_STANDBY_YAW)
	add_child(_stairs_truck_root)

	# ---- D. Movable Cargo Pallet High-Loader at Stand 1 (1 DC, no_batch = true, smooth lerp!) ----
	_cargo_loader_root = _build_cargo_pallet_high_loader(LOADER_STANDBY_POS, LOADER_STANDBY_YAW)
	add_child(_cargo_loader_root)

	# ---- E. Baggage Tow Tractor + 2 Loaded Carts near Stand 1 & Terminal Cargo Bay (+99.8, 2.52, -276.2) ----
	# Strictly South of Tanker corridor Z[-282.5..-279.0] (full AABB X[96.7..105.0], Z[-277.0..-275.4] -> >=2.7m clear!)
	var bag_pos := Vector3(99.8, base_y, -276.2)
	var bag_yaw := deg_to_rad(-90.0) # Tractor facing West (-X) toward Terminal, carts trailing East!
	_baggage_train_root = _build_baggage_tow_train(bag_pos, bag_yaw)
	add_child(_baggage_train_root)
	_add_box_collider(bag_pos + Vector3(1.05, 0.76, 0.0), Vector3(8.35, 1.52, 1.66))

	# ---- F. GPU Ground Power Units at Stand 1 (+83.8, 2.585, -305.2) & Stand 2 (+130.6, 2.585, -305.0) ----
	_build_gpu_unit(st_vc, Vector3(83.8, APRON_Y, -305.2), deg_to_rad(25.0), _m_gpu1_beacon, "GPU_Stand1_Beacon")
	_build_gpu_unit(st_vc, Vector3(130.6, APRON_Y, -305.0), deg_to_rad(18.0), _m_gpu2_beacon, "GPU_Stand2_Beacon")

	# ---- G. Stand 2 Mobile Aircraft Maintenance Deck Staging (1 DC, no_batch = true, glides on Stand 2 service!) ----
	_stand2_deck_root = _build_stand2_maintenance_deck(STAND2_DECK_STANDBY_POS)
	add_child(_stand2_deck_root)
	# Compact yellow-red ground tool cart along Stand 2 East shelter wall (static VC, 0 extra DC!)
	_st_box(st_vc, Vector3(156.1, APRON_Y + 0.56, -288.5), Vector3(1.05, 1.12, 1.85), c_red)
	_st_box(st_vc, Vector3(156.1, APRON_Y + 1.14, -288.5), Vector3(1.10, 0.06, 1.90), c_steel)


func _build_follow_me_uaz(world_pos: Vector3, yaw: float, st_emit: SurfaceTool) -> Node3D:
	var root := Node3D.new()
	root.name = "GSE_FollowMeUAZ"
	root.position = world_pos
	root.rotation.y = yaw
	root.set_meta("no_batch", true)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_yel := Color(0.95, 0.78, 0.10)
	var c_blk := Color(0.13, 0.14, 0.16)
	var c_tire := Color(0.11, 0.12, 0.13)
	var c_hub := Color(0.55, 0.58, 0.62)
	var c_glass := Color(0.12, 0.24, 0.36)
	var c_white := Color(0.94, 0.94, 0.92)
	var c_red := Color(0.84, 0.14, 0.12)

	# Local -Z = Front Nose, +Z = Rear (so yaw = PI faces North -Z!)
	# Actually with Basis(UP, PI), local -Z maps to world +Z and local +Z maps to world -Z!
	# Let's build local +Z as Front Nose so yaw=PI points North (-Z) consistently with UAV & Jeep!
	_st_box(st, Vector3(0.0, 0.66, 0.0), Vector3(1.76, 0.54, 3.88), c_yel)
	_st_box(st, Vector3(0.0, 0.44, 1.98), Vector3(1.80, 0.20, 0.22), c_blk)
	_st_box(st, Vector3(0.0, 0.44, -1.98), Vector3(1.80, 0.20, 0.22), c_blk)
	# Hood + Front grille
	_st_box(st, Vector3(0.0, 1.04, 1.24), Vector3(1.66, 0.34, 1.28), c_yel)
	_st_box(st, Vector3(0.0, 0.92, 1.90), Vector3(1.20, 0.42, 0.08), c_blk)
	for hx: float in [-0.66, 0.66]:
		_st_cyl_z(st, Vector3(hx, 0.96, 1.92), 0.11, 0.08, c_white, 8)
		_st_box(st, Vector3(hx, 0.78, -1.94), Vector3(0.24, 0.12, 0.06), c_red)

	# Checkered black-yellow airfield Follow-Me side & hood squares!
	for ci in range(6):
		var cz_q := -1.35 + float(ci) * 0.54
		var qcol := c_blk if (ci % 2 == 0) else c_yel
		_st_box(st, Vector3(-0.89, 0.74, cz_q), Vector3(0.04, 0.26, 0.48), qcol)
		_st_box(st, Vector3( 0.89, 0.74, cz_q), Vector3(0.04, 0.26, 0.48), qcol)
	for hi in range(4):
		var hx_q := -0.54 + float(hi) * 0.36
		_st_box(st, Vector3(hx_q, 1.22, 1.24), Vector3(0.32, 0.03, 0.38), c_blk if (hi % 2 == 0) else c_yel)

	# UAZ cabin superstructure & windshield + roof
	_st_box(st, Vector3(0.0, 1.48, -0.35), Vector3(1.68, 0.92, 2.22), c_yel)
	_st_box(st, Vector3(0.0, 1.96, -0.35), Vector3(1.70, 0.12, 2.28), c_blk)
	_st_box(st, Vector3(0.0, 1.54, 0.76), Vector3(1.48, 0.58, 0.10), c_glass, Vector3(0.18, 0.0, 0.0))
	for sx: float in [-0.85, 0.85]:
		_st_box(st, Vector3(sx, 1.54, -0.35), Vector3(0.05, 0.52, 1.82), c_glass)
	# Rear spare wheel & whip antenna
	_st_cyl_z(st, Vector3(0.0, 1.05, -2.06), 0.38, 0.24, c_tire, 10)
	_st_cyl_z(st, Vector3(0.0, 1.05, -2.14), 0.18, 0.12, c_yel, 8)
	# 4 Off-road wheels
	for wx: float in [-0.84, 0.84]:
		for wz: float in [-1.22, 1.24]:
			_st_cyl_x(st, Vector3(wx, 0.39, wz), 0.39, 0.28, c_tire, 10)
			_st_cyl_x(st, Vector3(wx + signf(wx) * 0.03, 0.39, wz), 0.20, 0.26, c_hub, 8)

	# Roof "FOLLOW ME" LED Signboard Housing Frame
	_st_box(st, Vector3(0.0, 2.18, -0.18), Vector3(1.38, 0.32, 0.24), c_blk)

	var mi := _commit_st_mesh(st, _m_vc_vehicle, "FollowMeUAZMesh", false)
	mi.set_meta("no_batch", true)
	root.add_child(mi)

	# Glowing yellow "FOLLOW ME" roof LED bar (merged cleanly into consolidated static emissive mesh -> 0 extra DC!)
	var led_xf := Transform3D(Basis(Vector3.UP, yaw), world_pos)
	var led_col := Color(1.0, 0.86, 0.10)
	_st_box_xf(st_emit, led_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.18, -0.04)), Vector3(1.24, 0.20, 0.06), led_col)
	_st_box_xf(st_emit, led_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.18, -0.32)), Vector3(1.24, 0.20, 0.06), led_col)
	_st_box_xf(st_emit, led_xf * Transform3D(Basis.IDENTITY, Vector3(-0.66, 2.38, -0.18)), Vector3(0.22, 0.14, 0.20), Color(1.0, 0.68, 0.08))
	_st_box_xf(st_emit, led_xf * Transform3D(Basis.IDENTITY, Vector3( 0.66, 2.38, -0.18)), Vector3(0.22, 0.14, 0.20), Color(1.0, 0.68, 0.08))

	return root


func _build_boarding_stairs_truck(world_pos: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.name = "GSE_StairsTruck"
	root.position = world_pos
	root.rotation.y = yaw
	root.set_meta("no_batch", true)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_white := Color(0.92, 0.94, 0.96)
	var c_navy := Color(0.16, 0.34, 0.58)
	var c_yel := Color(0.92, 0.74, 0.14)
	var c_dark := Color(0.16, 0.18, 0.21)
	var c_tire := Color(0.11, 0.12, 0.13)
	var c_hub := Color(0.60, 0.64, 0.68)
	var c_glass := Color(0.12, 0.24, 0.36)
	var c_step := Color(0.46, 0.50, 0.55)

	# Local +Z = Front docking end toward aircraft door!
	# Heavy airport truck chassis & yellow stabilizer jacks
	_st_box(st, Vector3(0.0, 0.62, 0.0), Vector3(2.22, 0.42, 6.20), c_dark)
	_st_box(st, Vector3(0.0, 0.88, -0.55), Vector3(2.26, 0.32, 4.90), c_white)
	for jx: float in [-1.14, 1.14]:
		for jz: float in [-2.35, 2.35]:
			_st_box(st, Vector3(jx, 0.34, jz), Vector3(0.16, 0.62, 0.16), c_yel)

	# Low forward driver cab tucked beside/under stair flight (starboard-front offset)
	_st_box(st, Vector3(0.56, 1.38, 1.98), Vector3(1.08, 1.24, 1.80), c_white)
	_st_box(st, Vector3(0.56, 1.54, 2.90), Vector3(0.94, 0.62, 0.08), c_glass)
	_st_box(st, Vector3(0.56, 0.96, 2.92), Vector3(1.06, 0.24, 0.12), c_navy)

	# 4 Truck Wheels
	for wx: float in [-1.06, 1.06]:
		for wz: float in [-2.05, 1.95]:
			_st_cyl_x(st, Vector3(wx, 0.42, wz), 0.42, 0.30, c_tire, 10)
			_st_cyl_x(st, Vector3(wx + signf(wx) * 0.03, 0.42, wz), 0.22, 0.28, c_hub, 8)

	# Sloped Enclosed Passenger Boarding Stair Flight rising from rear (Z=-3.2, Y=0.35) to front docking platform (Z=+2.2, Y=3.05)
	var steps_n: int = 12
	for si in range(steps_n):
		var tf := float(si) / float(steps_n)
		var sy := lerpf(0.32, 2.96, tf)
		var sz := lerpf(-3.25, 1.75, tf)
		_st_box(st, Vector3(0.0, sy, sz), Vector3(1.48, 0.10, 0.42), c_step)

	# Sleek naval-blue & white enclosed stair side balustrades
	var stair_angle := atan2(2.64, 5.00) # ~27.8 deg
	for sx: float in [-0.78, 0.78]:
		_st_box(st, Vector3(sx, 2.08, -0.75), Vector3(0.10, 1.12, 5.72), c_white, Vector3(-stair_angle, 0.0, 0.0))
		_st_box(st, Vector3(sx, 2.50, -0.75), Vector3(0.12, 0.22, 5.72), c_navy, Vector3(-stair_angle, 0.0, 0.0))
		_st_box(st, Vector3(sx, 2.74, -0.75), Vector3(0.07, 0.07, 5.72), c_yel, Vector3(-stair_angle, 0.0, 0.0))

	# Upper Aircraft Docking Platform & Protective Rubber Bumper Canopy (Z in [+1.75..+3.35], Y = 3.05m)
	_st_box(st, Vector3(0.0, 3.02, 2.55), Vector3(1.92, 0.14, 1.65), c_step)
	for sx_p: float in [-0.92, 0.92]:
		_st_box(st, Vector3(sx_p, 3.55, 2.55), Vector3(0.09, 1.05, 1.60), c_white)
		_st_box(st, Vector3(sx_p, 4.10, 2.55), Vector3(0.10, 0.10, 1.65), c_navy)
	# Curved weather canopy hood & rubber aircraft-fuselage cushion bumper at front (+Z)
	_st_box(st, Vector3(0.0, 4.48, 2.55), Vector3(2.04, 0.14, 1.75), c_navy)
	_st_box(st, Vector3(0.0, 3.45, 3.38), Vector3(1.98, 0.22, 0.14), c_dark)

	var mi := _commit_st_mesh(st, _m_vc_vehicle, "StairsTruckMesh", false)
	mi.set_meta("no_batch", true)
	root.add_child(mi)
	return root


func _build_cargo_pallet_high_loader(world_pos: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.name = "GSE_CargoLoader"
	root.position = world_pos
	root.rotation.y = yaw
	root.set_meta("no_batch", true)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_cargo_loader_geometry(st, Vector3.ZERO, 0.0)

	var mi := _commit_st_mesh(st, _m_vc_vehicle, "CargoLoaderMesh", false)
	mi.set_meta("no_batch", true)
	root.add_child(mi)
	return root


func _append_cargo_loader_geometry(st: SurfaceTool, origin_pos: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), origin_pos)
	var c_yel := Color(0.92, 0.74, 0.14)
	var c_steel := Color(0.36, 0.42, 0.48)
	var c_dark := Color(0.14, 0.16, 0.18)
	var c_silver := Color(0.74, 0.78, 0.82)
	var c_crate := Color(0.62, 0.47, 0.30)
	var c_olive := Color(0.32, 0.40, 0.26)
	var c_red := Color(0.84, 0.14, 0.12)

	# Lower heavy steel chassis deck + 4 solid rubber industrial tires
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46, 0.0)), Vector3(2.48, 0.38, 5.20), c_yel)
	for wx: float in [-1.14, 1.14]:
		for wz: float in [-1.85, 1.85]:
			_st_cyl_xf(st, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(wx, 0.32, wz)), 0.32, 0.32, 0.26, c_dark, 10)

	# Scissor-lift X-struts raising main roller platform to Y = 1.48m
	for sx: float in [-0.98, 0.98]:
		_st_box_xf(st, xf * Transform3D(Basis.from_euler(Vector3(0.36, 0.0, 0.0)), Vector3(sx, 0.98, -0.35)), Vector3(0.12, 0.14, 2.50), c_steel)
		_st_box_xf(st, xf * Transform3D(Basis.from_euler(Vector3(-0.36, 0.0, 0.0)), Vector3(sx, 0.98, -0.35)), Vector3(0.12, 0.14, 2.50), c_steel)

	# Elevated Main Roller Bed & Front Transfer Bridge (Y = 1.48m)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.48, -0.40)), Vector3(2.58, 0.18, 3.60), c_steel)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.62, 2.02)), Vector3(2.44, 0.16, 1.35), c_yel)
	# Metallic cargo transfer rollers across deck
	for ri in range(6):
		var rz := -1.85 + float(ri) * 0.58
		_st_cyl_xf(st, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 1.59, rz)), 0.06, 0.06, 2.26, c_silver, 6)
	# Side yellow safety guardrails + operator control station on port-front corner
	for gx: float in [-1.26, 1.26]:
		_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(gx, 1.98, -0.40)), Vector3(0.07, 0.07, 3.55), c_yel)
		for gz_p: float in [-2.10, -0.40, 1.30]:
			_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(gx, 1.74, gz_p)), Vector3(0.07, 0.48, 0.07), c_yel)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-1.12, 1.35, 1.95)), Vector3(0.56, 0.98, 0.72), c_dark)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-1.12, 1.86, 1.95)), Vector3(0.50, 0.12, 0.62), c_red)

	# Strapped Air-Cargo Pallet sitting atop the high-loader roller bed!
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.68, -0.35)), Vector3(2.05, 0.10, 2.35), c_silver)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(-0.42, 2.18, -0.35)), Vector3(0.95, 0.90, 1.85), c_crate)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3( 0.50, 2.10, -0.35)), Vector3(0.84, 0.74, 1.75), c_olive)


func _build_baggage_tow_train(world_pos: Vector3, yaw: float) -> Node3D:
	var root := Node3D.new()
	root.name = "GSE_BaggageTrain"
	root.position = world_pos
	root.rotation.y = yaw
	root.set_meta("no_batch", true)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_yel := Color(0.94, 0.76, 0.14)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_navy := Color(0.18, 0.34, 0.56)
	var c_dark := Color(0.14, 0.15, 0.17)
	var c_silver := Color(0.72, 0.76, 0.80)
	var c_suit_blue := Color(0.18, 0.44, 0.74)
	var c_suit_red := Color(0.78, 0.18, 0.16)
	var c_suit_olive := Color(0.32, 0.42, 0.28)
	var c_suit_tan := Color(0.74, 0.58, 0.36)

	# Local +Z = Front Tractor; Carts trail along -Z (with yaw = -90 deg, tractor is West, carts extend East!)
	# 1. Airport Baggage Tow Tractor (Z in [+0.6..+3.1])
	_st_box(st, Vector3(0.0, 0.56, 1.85), Vector3(1.42, 0.58, 2.48), c_yel)
	_st_box(st, Vector3(0.0, 0.96, 2.38), Vector3(1.36, 0.34, 1.12), c_white)
	_st_box(st, Vector3(0.0, 1.24, 1.40), Vector3(1.30, 0.90, 1.15), c_navy)
	_st_box(st, Vector3(0.0, 1.74, 1.40), Vector3(1.36, 0.10, 1.24), c_white)
	for wx: float in [-0.70, 0.70]:
		for wz: float in [1.05, 2.55]:
			_st_cyl_x(st, Vector3(wx, 0.28, wz), 0.28, 0.22, c_dark, 8)
	# Tow hitch bar to Cart 1
	_st_box(st, Vector3(0.0, 0.36, 0.25), Vector3(0.10, 0.08, 0.92), c_dark)

	# 2. Two Linked Covered Baggage Carts (Z = -1.15 & Z = -4.05) loaded with suitcases & military duffels
	var cart_zs: Array[float] = [-1.15, -4.05]
	for ci in range(cart_zs.size()):
		var cz_c: float = cart_zs[ci]
		_st_box(st, Vector3(0.0, 0.42, cz_c), Vector3(1.56, 0.14, 2.25), c_silver)
		_st_box(st, Vector3(0.0, 1.48, cz_c), Vector3(1.62, 0.10, 2.30), c_white)
		for cx_p: float in [-0.74, 0.74]:
			for cz_p: float in [-1.06, 1.06]:
				_st_box(st, Vector3(cx_p, 0.96, cz_c + cz_p), Vector3(0.07, 1.04, 0.07), c_navy)
		_st_box(st, Vector3(0.0, 0.96, cz_c + 1.08), Vector3(1.50, 0.92, 0.06), c_navy)
		_st_box(st, Vector3(0.0, 0.96, cz_c - 1.08), Vector3(1.50, 0.92, 0.06), c_navy)
		for wx_c: float in [-0.74, 0.74]:
			for wz_c: float in [-0.76, 0.76]:
				_st_cyl_x(st, Vector3(wx_c, 0.22, cz_c + wz_c), 0.22, 0.18, c_dark, 8)
		# Luggage & military cargo bags inside cart
		_st_box(st, Vector3(-0.34, 0.70, cz_c + 0.42), Vector3(0.58, 0.42, 0.72), c_suit_blue if ci == 0 else c_suit_olive)
		_st_box(st, Vector3( 0.34, 0.68, cz_c + 0.35), Vector3(0.54, 0.38, 0.68), c_suit_red if ci == 0 else c_suit_tan)
		_st_box(st, Vector3(-0.28, 0.72, cz_c - 0.42), Vector3(0.62, 0.46, 0.70), c_suit_olive)
		_st_box(st, Vector3( 0.36, 0.68, cz_c - 0.40), Vector3(0.50, 0.38, 0.66), c_suit_tan if ci == 0 else c_suit_blue)
		_st_box(st, Vector3( 0.00, 1.06, cz_c + 0.05), Vector3(0.82, 0.34, 0.95), c_suit_red if ci == 1 else c_suit_olive)
		if ci == 0:
			_st_box(st, Vector3(0.0, 0.36, cz_c - 1.48), Vector3(0.10, 0.08, 0.86), c_dark)

	var mi := _commit_st_mesh(st, _m_vc_vehicle, "BaggageTrainMesh", false)
	mi.set_meta("no_batch", true)
	root.add_child(mi)
	return root


func _build_gpu_unit(
	st_vc: SurfaceTool,
	world_pos: Vector3,
	yaw: float,
	beacon_mat: StandardMaterial3D,
	beacon_name: String
) -> void:
	# Compact Airport Diesel GPU (Ground Power Unit) Trailer + Emissive Amber Active Beacon!
	var xf := Transform3D(Basis(Vector3.UP, yaw), world_pos)
	var c_yel := Color(0.92, 0.74, 0.14)
	var c_navy := Color(0.16, 0.28, 0.44)
	var c_dark := Color(0.14, 0.15, 0.17)
	var c_silver := Color(0.66, 0.70, 0.74)

	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)), Vector3(1.36, 0.22, 2.38), c_dark)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.98, -0.08)), Vector3(1.28, 0.92, 2.04), c_yel)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.46, -0.08)), Vector3(1.32, 0.09, 2.10), c_navy)
	# Cooling grille & coiled black 400Hz aircraft umbilical power cable
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.65, 1.02, -0.08)), Vector3(0.05, 0.56, 1.25), c_dark)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(-0.65, 1.02, -0.08)), Vector3(0.05, 0.56, 1.25), c_dark)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 1.56)), Vector3(0.10, 0.08, 0.95), c_silver)
	_st_cyl_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.58, 1.05)), 0.26, 0.26, 0.16, c_dark, 10)
	for wx: float in [-0.66, 0.66]:
		for wz: float in [-0.74, 0.74]:
			_st_cyl_xf(st_vc, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(wx, 0.25, wz)), 0.25, 0.25, 0.20, c_dark, 8)
	# Beacon stanchion mast
	_st_cyl_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.66, -0.68)), 0.04, 0.05, 0.34, c_silver, 6)
	_add_box_collider(world_pos + Vector3(0.0, 0.78, 0.0), Vector3(1.45, 1.56, 2.50), yaw)

	# Emissive Amber Active Beacon Dome (1 tiny DC driven by stand service state!)
	var bm := CylinderMesh.new()
	bm.top_radius = 0.09
	bm.bottom_radius = 0.11
	bm.height = 0.20
	bm.radial_segments = 8
	bm.material = beacon_mat
	var bmi := MeshInstance3D.new()
	bmi.name = beacon_name
	bmi.mesh = bm
	bmi.position = xf * Vector3(0.0, 1.90, -0.68)
	bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bmi.visibility_range_end = 260.0
	bmi.set_meta("no_batch", true)
	add_child(bmi)


func _build_stand2_maintenance_deck(world_pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "GSE_Stand2MaintDeck"
	root.position = world_pos
	root.set_meta("no_batch", true)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_navy := Color(0.16, 0.34, 0.58)
	var c_yel := Color(0.92, 0.74, 0.14)
	var c_silver := Color(0.74, 0.78, 0.82)
	var c_dark := Color(0.14, 0.16, 0.18)

	# Wheeled Mobile Aircraft Maintenance Workstand (L=4.6m along Z, W=1.6m along X, deck H=2.35m)
	for lx: float in [-0.72, 0.72]:
		for lz: float in [-2.05, 0.0, 2.05]:
			_st_box(st, Vector3(lx, 1.24, lz), Vector3(0.10, 2.28, 0.10), c_navy)
			if absf(lz) > 0.5:
				_st_cyl_x(st, Vector3(lx, 0.14, lz), 0.14, 0.12, c_dark, 8)
	# Cross-bracing & work platform deck
	_st_box(st, Vector3(0.0, 0.34, 0.0), Vector3(1.52, 0.10, 4.20), c_navy)
	_st_box(st, Vector3(0.0, 2.38, 0.0), Vector3(1.68, 0.12, 4.50), c_silver)
	# Yellow safety guardrails on East/North/South sides (West side open toward aircraft!)
	for gz: float in [-2.18, 2.18]:
		_st_box(st, Vector3(0.0, 2.94, gz), Vector3(1.66, 0.07, 0.07), c_yel)
		_st_box(st, Vector3(0.0, 3.38, gz), Vector3(1.66, 0.07, 0.07), c_yel)
	_st_box(st, Vector3(0.80, 2.94, 0.0), Vector3(0.07, 0.07, 4.44), c_yel)
	_st_box(st, Vector3(0.80, 3.38, 0.0), Vector3(0.07, 0.07, 4.44), c_yel)
	for gz_p: float in [-2.18, 0.0, 2.18]:
		_st_box(st, Vector3(0.80, 2.92, gz_p), Vector3(0.07, 1.02, 0.07), c_yel)
	# South access step flight
	for si in range(7):
		var sy := 0.32 + float(si) * 0.31
		var sz := 3.45 - float(si) * 0.20
		_st_box(st, Vector3(0.0, sy, sz), Vector3(0.95, 0.06, 0.24), c_silver)

	var mi := _commit_st_mesh(st, _m_vc_vehicle, "Stand2MaintDeckMesh", false)
	mi.set_meta("no_batch", true)
	root.add_child(mi)
	return root


func _append_cargo_dolly_static(st_vc: SurfaceTool, pos: Vector3) -> void:
	var c_silver := Color(0.72, 0.76, 0.80)
	var c_yel := Color(0.90, 0.72, 0.14)
	var c_dark := Color(0.14, 0.15, 0.17)
	var c_olive := Color(0.32, 0.40, 0.26)
	_st_box(st_vc, pos + Vector3(0.0, 0.44, 0.0), Vector3(2.15, 0.16, 3.10), c_silver)
	_st_box(st_vc, pos + Vector3(0.0, 0.44, 1.56), Vector3(2.20, 0.18, 0.12), c_yel)
	_st_box(st_vc, pos + Vector3(0.0, 0.44, -1.56), Vector3(2.20, 0.18, 0.12), c_yel)
	for wx: float in [-0.95, 0.95]:
		for wz: float in [-1.10, 1.10]:
			_st_cyl_x(st_vc, pos + Vector3(wx, 0.20, wz), 0.20, 0.18, c_dark, 8)
	_st_box(st_vc, pos + Vector3(0.0, 0.88, 0.0), Vector3(1.65, 0.74, 2.20), c_olive)


# ==============================================================================
# 6. QRA FIGHTER ALERT COMPLEX [LOT P-I: X[+28..+90], Z[-390.5..-360.5], Y=2.585]
#    - North B40 perimeter gate posts (49.6, -348.0) & (70.4, -348.0) + 2 open sliding leaves
#    - Bays F1 (+43,-378, 155 deg SSE) & F2 (+77,-378, 205 deg SSW) w/ smooth yellow guide lines
#    - Central Fragment Dividing Wall X[58.8..61.2], Z[-390.5..-377.0], H=3.8m (1 collider)
#    - 2 North Jet Blast Deflectors (JBD) at Z=-389.05 (F1 X[31..55], F2 X[66..88], 45 deg UP-North)
#    - Open Steel QRA Canopy (H_clear=8.4m, apex<=9.4m, columns at X=29.2, 60.0, 89.2)
#    - Hold-Short at Z=-341.0 + Stop-Bar at Z=-341.70 (+1 DC), 2 Amber Crossing Beacons (+1 DC)
#    - 2 GPU Carts (30.8, -386.2) & (88.2, -386.2), 2 Red Fire Extinguisher Carts (57.8/62.2, -378.6)
#    Net draw calls added: strictly +2 DC (<= +4 target), 0 dynamic lights!
# ==============================================================================

func build_qra_fighter_complex(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	st_signs: SurfaceTool
) -> void:
	var m_conc := WorldBuilderUtils.get_mat("concrete")
	var m_conc_dark := WorldBuilderUtils.get_mat("concrete_dark")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var m_roof_blue := WorldBuilderUtils.get_mat("roof_blue")
	var m_roof_metal := WorldBuilderUtils.get_mat("roof_metal")

	var c_yellow := Color(0.94, 0.76, 0.12)
	var c_red := Color(0.84, 0.14, 0.12)
	var c_white := Color(0.93, 0.94, 0.95)
	var c_black := Color(0.13, 0.14, 0.16)
	var c_slate := Color(0.18, 0.21, 0.25)
	var c_navy := Color(0.15, 0.26, 0.42)
	var c_steel_mid := Color(0.32, 0.37, 0.43)
	var c_jbd_grey := Color(0.28, 0.31, 0.35)
	var c_jbd_orange := Color(0.88, 0.36, 0.10)
	var c_silver := Color(0.70, 0.74, 0.78)
	var c_led_bay := Color(0.88, 0.96, 1.0)
	var c_red_obst := Color(1.0, 0.16, 0.10)
	var c_amber := Color(1.0, 0.72, 0.12)

	var ay: float = APRON_Y # 2.585m
	var qra_mark_y: float = ay + 0.009 # 2.594m -> bottom 2.587m (+2mm flush above 2.585m QRA apron!)
	var qra_top_y: float = ay + 0.024 # 2.609m -> bottom 2.602m (+1mm clear above 2.601m guide line!)
	var twy_mark_y: float = 2.579 # bottom 2.572m (+2mm flush above 2.570m taxiway!)
	var rwy_mark_y: float = 2.632 # crisp above 2.600m runway across split North edge stripe X[+52..+68]

	# ---- A. North B40 Perimeter Fence Gate Posts (49.6, -348) & (70.4, -348) + 2 Open Sliding Leaves ----
	var gate_z: float = -348.0
	var gate_base_y: float = GROUND_Y # 2.52m (airfield pad boundary)
	for g_side: int in range(2):
		var gx: float = 49.6 if g_side == 0 else 70.4
		var collar_x: float = 49.32 if g_side == 0 else 70.68
		# Grounded concrete plinth spanning grass (2.40) -> pad (2.52) -> 0 floating gap
		_st_box(st_vc, Vector3(gx, gate_base_y + 0.08, gate_z), Vector3(0.68, 0.44, 0.68), c_slate)
		# Red-white striped military steel gate pillar (H = 3.18m above pad)
		for seg_g: int in range(6):
			var gy_seg := gate_base_y + 0.52 + float(seg_g) * 0.46
			var g_col := c_red if (seg_g % 2 == 0) else c_white
			_st_box(st_vc, Vector3(gx, gy_seg, gate_z), Vector3(0.44, 0.46, 0.44), g_col)
		# Top cap plate + emissive red gate marker beacon (0 dynamic lights)
		_st_box(st_vc, Vector3(gx, gate_base_y + 3.10, gate_z), Vector3(0.54, 0.10, 0.54), c_navy)
		_st_sphere(st_emit, Vector3(gx, gate_base_y + 3.28, gate_z), 0.12, c_red_obst, 8, 5)
		# Steel tie-in rails bridging post (49.6 / 70.4) cleanly outward to B40 fence end (49.25 / 70.75)
		for rail_y: float in [gate_base_y + 0.56, gate_base_y + 1.46, gate_base_y + 2.36]:
			_st_box(st_vc, Vector3(collar_x, rail_y, gate_z), Vector3(0.28, 0.09, 0.09), c_navy)
		_add_box_collider(Vector3(gx, gate_base_y + 1.60, gate_z), Vector3(0.62, 3.20, 0.62))

		# Parked-open sliding military gate leaf on outer North side (Z = -348.62, clear of X[50..70] opening!)
		var leaf_x0: float = 39.8 if g_side == 0 else 71.0
		var leaf_x1: float = 49.0 if g_side == 0 else 80.2
		var leaf_cx: float = (leaf_x0 + leaf_x1) * 0.5
		var leaf_len: float = leaf_x1 - leaf_x0 # 9.2m
		var leaf_z: float = -348.62
		var leaf_y: float = GRASS_Y # 2.40m grass verge just North of airfield pad
		# Ground slide track rail & twin steel bottom roller wheels
		_st_box(st_vc, Vector3(leaf_cx, leaf_y + 0.04, leaf_z), Vector3(leaf_len + 0.40, 0.08, 0.18), c_steel_mid)
		for r_off: float in [-3.4, 3.4]:
			_st_cyl_z(st_vc, Vector3(leaf_cx + r_off, leaf_y + 0.16, leaf_z), 0.12, 0.12, c_black, 8)
		# Gate leaf outer steel frame (bottom, mid, top rails + end stiles)
		_st_box(st_vc, Vector3(leaf_cx, leaf_y + 0.30, leaf_z), Vector3(leaf_len, 0.10, 0.12), c_navy)
		_st_box(st_vc, Vector3(leaf_cx, leaf_y + 2.52, leaf_z), Vector3(leaf_len, 0.12, 0.12), c_navy)
		_st_box(st_vc, Vector3(leaf_x0 + 0.06, leaf_y + 1.41, leaf_z), Vector3(0.12, 2.28, 0.12), c_navy)
		_st_box(st_vc, Vector3(leaf_x1 - 0.06, leaf_y + 1.41, leaf_z), Vector3(0.12, 2.28, 0.12), c_navy)
		# Vertical steel pickets + alternating red-white reflective center hazard bar
		for pk_i: int in range(13):
			var pk_x := lerpf(leaf_x0 + 0.42, leaf_x1 - 0.42, float(pk_i) / 12.0)
			_st_box(st_vc, Vector3(pk_x, leaf_y + 1.41, leaf_z), Vector3(0.06, 2.16, 0.06), c_steel_mid)
		for hb_i: int in range(10):
			var hb_x := lerpf(leaf_x0 + 0.50, leaf_x1 - 0.50, float(hb_i) / 9.0)
			var hb_col := c_red if (hb_i % 2 == 0) else c_white
			_st_box(st_vc, Vector3(hb_x, leaf_y + 1.42, leaf_z), Vector3(0.86, 0.24, 0.14), hb_col)
		_add_box_collider(Vector3(leaf_cx, leaf_y + 1.32, leaf_z), Vector3(leaf_len + 0.10, 2.64, 0.34))

	# ---- B. Hold-Short Line at Z = -341.0 & Emissive Stop-Bar Light Strip at Z = -341.70 (+1 DC) ----
	# Pattern-A Hold-Short spanning X[52.4..67.6] (15.2m wide on 16m North QRA Connecting Taxiway, raised +4mm -> 0 Z-fighting!)
	var hs_mark_y: float = twy_mark_y + 0.004
	_st_box(st_vc, Vector3(60.0, hs_mark_y, -341.35), Vector3(15.2, 0.014, 0.24), c_yellow)
	_st_box(st_vc, Vector3(60.0, hs_mark_y, -340.95), Vector3(15.2, 0.014, 0.24), c_yellow)
	var hs_x: float = 53.3
	while hs_x <= 66.8:
		_st_box(st_vc, Vector3(hs_x, hs_mark_y, -340.55), Vector3(1.50, 0.014, 0.24), c_yellow)
		_st_box(st_vc, Vector3(hs_x, hs_mark_y, -340.15), Vector3(1.50, 0.014, 0.24), c_yellow)
		hs_x += 2.80

	var st_stop := SurfaceTool.new()
	st_stop.begin(Mesh.PRIMITIVE_TRIANGLES)
	for sb_i: int in range(7):
		var sbx: float = 53.4 + float(sb_i) * 2.20
		# Seated cleanly North of Hold-Short Solid Line 1 (Z=-341.35) at Z = -341.70 -> zero overlap!
		_st_cyl(st_vc, Vector3(sbx, 2.582, -341.70), 0.19, 0.22, 0.024, c_slate, 8)
		_st_cyl(st_stop, Vector3(sbx, 2.598, -341.70), 0.14, 0.17, 0.036, Color.WHITE, 8)
	var stop_mi := _commit_st_mesh(st_stop, _m_qra_stop_bar, "QRAHoldShortStopBar", false)
	stop_mi.set_meta("no_batch", true)
	stop_mi.visibility_range_end = 520.0
	stop_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(stop_mi)

	# ---- C. 2 Amber Flashing Jog Track Crossing Warning Beacons at (48.8, -358.05) & (71.2, -358.05) (+1 DC) ----
	# Flush glowing threshold LED bars on flat Jog Track outside granite ramps (48.8 & 71.2, Z=-356.0),
	# paired with yellow-black warning stanchions on North verge Z = -358.05 (clear of joggers & Su-30MK2 wing sweep!)
	var st_cross := SurfaceTool.new()
	st_cross.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bc_x: float in [48.8, 71.2]:
		# Flush recessed warning threshold bezel + amber flashing LED strip on flat Jog Track (Y=2.488)
		_st_box(st_vc, Vector3(bc_x, 2.495, -356.0), Vector3(0.30, 0.012, 2.76), c_black)
		_st_box(st_cross, Vector3(bc_x, 2.504, -356.0), Vector3(0.18, 0.006, 2.60), Color.WHITE)
		# Roadside striped warning beacon post cleanly off the track on North verge (Z = -358.05)
		var post_z: float = -358.05
		_st_box(st_vc, Vector3(bc_x, GRASS_Y + 0.14, post_z), Vector3(0.42, 0.28, 0.42), c_slate)
		for b_seg: int in range(5):
			var b_y := GRASS_Y + 0.46 + float(b_seg) * 0.36
			_st_cyl(st_vc, Vector3(bc_x, b_y, post_z), 0.075, 0.082, 0.36, c_yellow if (b_seg % 2 == 0) else c_black, 8)
		# Warning beacon housing & visor atop post + twin flashing amber domes (0 dynamic lights!)
		_st_box(st_vc, Vector3(bc_x, GRASS_Y + 2.26, post_z), Vector3(0.28, 0.38, 0.28), c_black)
		_st_cyl(st_cross, Vector3(bc_x, GRASS_Y + 2.54, post_z), 0.13, 0.15, 0.24, Color.WHITE, 10)
		_st_box(st_cross, Vector3(bc_x, GRASS_Y + 2.26, post_z + 0.16), Vector3(0.22, 0.22, 0.06), Color.WHITE)
		_st_box(st_cross, Vector3(bc_x, GRASS_Y + 2.26, post_z - 0.16), Vector3(0.22, 0.22, 0.06), Color.WHITE)
		_add_box_collider(Vector3(bc_x, GRASS_Y + 1.20, post_z), Vector3(0.38, 2.40, 0.38))

	var cross_mi := _commit_st_mesh(st_cross, _m_qra_cross_beacon, "QRACrossingBeacons", false)
	cross_mi.set_meta("no_batch", true)
	cross_mi.visibility_range_end = 260.0
	cross_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(cross_mi)

	# ---- D. Bay F1 (+43,-378, 155 deg SSE) & Bay F2 (+77,-378, 205 deg SSW) Markings & Smooth Yellow Guide Lines ----
	# Bay F1 yellow guide line: straight 155 deg SSE from tail stem through (43,-378) & nosewheel stop (45.2,-373.3)
	# to (48.5,-366.2), then smooth straight lead to (60.0,-359.5) split cleanly at apron/taxiway step Z=-360.5!
	_append_ground_stripe_2d(st_vc, Vector2(41.2, -381.9), Vector2(48.5, -366.2), qra_mark_y, 0.30, c_yellow)
	_append_ground_stripe_2d(st_vc, Vector2(48.5, -366.2), Vector2(58.28, -360.5), qra_mark_y, 0.30, c_yellow)
	_append_ground_stripe_2d(st_vc, Vector2(58.28, -360.5), Vector2(60.0, -359.5), twy_mark_y, 0.30, c_yellow)
	# Perpendicular nosewheel stop bar for Bay F1 (155 deg SSE -> perp right vector (-0.9063, 0.4226))
	var f1_nose := Vector2(45.2, -373.3)
	var f1_perp := Vector2(-0.9063, 0.4226)
	_append_ground_stripe_2d(st_vc, f1_nose - f1_perp * 1.55, f1_nose + f1_perp * 1.55, qra_top_y, 0.34, c_yellow)
	_append_ground_stripe_2d(st_vc, f1_nose - f1_perp * 1.95, f1_nose - f1_perp * 1.55, qra_top_y, 0.85, c_red)
	_append_ground_stripe_2d(st_vc, f1_nose + f1_perp * 1.55, f1_nose + f1_perp * 1.95, qra_top_y, 0.85, c_red)

	# Bay F2 yellow guide line: symmetric 205 deg SSW through (77,-378) & (74.8,-373.3) to (71.5,-366.2) -> (60.0,-359.5)
	_append_ground_stripe_2d(st_vc, Vector2(78.8, -381.9), Vector2(71.5, -366.2), qra_mark_y, 0.30, c_yellow)
	_append_ground_stripe_2d(st_vc, Vector2(71.5, -366.2), Vector2(61.72, -360.5), qra_mark_y, 0.30, c_yellow)
	_append_ground_stripe_2d(st_vc, Vector2(61.72, -360.5), Vector2(60.0, -359.5), twy_mark_y, 0.30, c_yellow)
	# Perpendicular nosewheel stop bar for Bay F2 (205 deg SSW -> perp vector (-0.9063, -0.4226))
	var f2_nose := Vector2(74.8, -373.3)
	var f2_perp := Vector2(-0.9063, -0.4226)
	_append_ground_stripe_2d(st_vc, f2_nose - f2_perp * 1.55, f2_nose + f2_perp * 1.55, qra_top_y, 0.34, c_yellow)
	_append_ground_stripe_2d(st_vc, f2_nose - f2_perp * 1.95, f2_nose - f2_perp * 1.55, qra_top_y, 0.85, c_red)
	_append_ground_stripe_2d(st_vc, f2_nose + f2_perp * 1.55, f2_nose + f2_perp * 1.95, qra_top_y, 0.85, c_red)

	# Shared yellow taxiway centerline: (60.0, -359.5) -> (60.0, -326.0)
	# Cleanly skips Jog Track crossing Z[-357.8..-354.2] & Stop-Bar/Hold-Short block Z[-342.00..-339.95] -> 0 Z-fighting!
	_append_ground_stripe_2d(st_vc, Vector2(60.0, -359.5), Vector2(60.0, -357.85), twy_mark_y, 0.30, c_yellow)
	_append_ground_stripe_2d(st_vc, Vector2(60.0, -354.15), Vector2(60.0, -342.00), twy_mark_y, 0.30, c_yellow)
	_append_ground_stripe_2d(st_vc, Vector2(60.0, -339.95), Vector2(60.0, -338.05), twy_mark_y, 0.30, c_yellow)
	_append_ground_stripe_2d(st_vc, Vector2(60.0, -338.0), Vector2(60.0, -326.0), rwy_mark_y, 0.30, c_yellow)

	# Painted Ground Bay Markings "F1 - 8581" & "F2 - 8582" (verified upright from South looking North; flush bottom 2.587m!)
	_st_box(st_vc, Vector3(40.2, ay + 0.006, -363.6), Vector3(12.2, 0.008, 2.40), c_slate)
	_append_ground_label(st_vc, "F1 - 8581", 40.2, ay + 0.015, -363.6, 1.05, 1.76, c_yellow)
	_st_box(st_vc, Vector3(79.8, ay + 0.006, -363.6), Vector3(12.2, 0.008, 2.40), c_slate)
	_append_ground_label(st_vc, "F2 - 8582", 79.8, ay + 0.015, -363.6, 1.05, 1.76, c_yellow)

	# Alternating Red-White Safety Perimeter Boxes framing Bay F1 (X[31.2..57.4]) & Bay F2 (X[62.6..86.8])
	for bay_idx: int in range(2):
		var bx0: float = 31.2 if bay_idx == 0 else 62.6
		var bx1: float = 57.4 if bay_idx == 0 else 86.8
		var bz0: float = -387.8
		var bz1: float = -366.6
		# West & East sides
		for si_z: int in range(11):
			var pz := lerpf(bz0 + 0.8, bz1 - 0.8, float(si_z) / 10.0)
			var pcol := c_red if (si_z % 2 == 0) else c_white
			_st_box(st_vc, Vector3(bx0, qra_mark_y, pz), Vector3(0.32, 0.014, 1.45), pcol)
			_st_box(st_vc, Vector3(bx1, qra_mark_y, pz), Vector3(0.32, 0.014, 1.45), pcol)
		# North & South sides (leave taxiway V-exit mouth open on inner South corner!)
		for si_x: int in range(11):
			var px := lerpf(bx0 + 0.9, bx1 - 0.9, float(si_x) / 10.0)
			var pcol2 := c_red if (si_x % 2 == 0) else c_white
			_st_box(st_vc, Vector3(px, qra_mark_y, bz0), Vector3(1.55, 0.014, 0.32), pcol2)
			var in_exit: bool = (bay_idx == 0 and px > 49.0) or (bay_idx == 1 and px < 71.0)
			if not in_exit:
				_st_box(st_vc, Vector3(px, qra_mark_y, bz1), Vector3(1.55, 0.014, 0.32), pcol2)

	# ---- E. Central Fragment Dividing Wall: X[+58.8..+61.2], Z[-390.5..-377.0], H = 3.8m (1 collider) ----
	var wall_h: float = 3.80
	var wall_len: float = 13.50 # Z[-390.5..-377.0] -> 100% clear of Su-30MK2 taxi turn-out sweep South of Z=-377.0!
	var wall_cz: float = -383.75
	WorldBuilderUtils.add_box(_static_root, Vector3(60.0, ay + wall_h * 0.5, wall_cz), Vector3(2.40, wall_h, wall_len), m_conc, false, true)
	WorldBuilderUtils.add_box(_static_root, Vector3(60.0, ay + wall_h + 0.11, wall_cz), Vector3(2.58, 0.22, wall_len + 0.16), m_conc_dark, false, false)
	# Side concrete reinforcement buttress ribs aligned with center canopy columns (strictly Z <= -377.0)
	for pil_z: float in [-389.2, -383.3, -377.4]:
		WorldBuilderUtils.add_box(_static_root, Vector3(58.72, ay + wall_h * 0.5, pil_z), Vector3(0.24, wall_h, 0.66), m_conc_dark, false, false)
		WorldBuilderUtils.add_box(_static_root, Vector3(61.28, ay + wall_h * 0.5, pil_z), Vector3(0.24, wall_h, 0.66), m_conc_dark, false, false)
	# Yellow-black aviation warning stripes on South nose end of central wall (Z = -377.0)
	for ws_i: int in range(6):
		var wy := ay + 0.38 + float(ws_i) * 0.58
		_st_box(st_vc, Vector3(60.0, wy, -376.95), Vector3(2.36, 0.44, 0.10), c_yellow if (ws_i % 2 == 0) else c_black)
	# Single box collider & conservative hardware occluder box
	_add_box_collider(Vector3(60.0, ay + wall_h * 0.5, wall_cz), Vector3(2.40, wall_h, wall_len))
	occluder_boxes.append(AABB(Vector3(59.0, ay + 0.1, -390.0), Vector3(2.0, 3.5, 12.6)))

	# ---- F. 2 North Jet Blast Deflectors (JBD) at Z = -389.05 behind F1 X[31..55] & F2 X[66..88] ----
	# Tilted 45 deg upward toward North (rotation.x = -45 deg -> vents South->North exhaust UP & NORTH out to sea!)
	var jbd_specs: Array[Array] = [
		[31.0, 55.0], # Behind Bay F1 (24m wide, center 43.0)
		[66.0, 88.0], # Behind Bay F2 (22m wide, centered symmetrically on Bay F2 X=77.0!)
	]
	var jbd_tilt := deg_to_rad(-45.0)
	var jbd_basis := Basis(Vector3.RIGHT, jbd_tilt)
	for js: Array in jbd_specs:
		var jx0: float = float(js[0])
		var jx1: float = float(js[1])
		var jcx: float = (jx0 + jx1) * 0.5
		var jw: float = jx1 - jx0
		var jz: float = -389.05 # Shifted South so all rear struts & collider stay cleanly inside apron Z >= -390.50!
		# Ground concrete anchor plinth
		WorldBuilderUtils.add_box(_static_root, Vector3(jcx, ay + 0.28, jz + 0.40), Vector3(jw, 0.56, 1.65), m_conc_dark, false, true)
		# Main 45-deg tilted heavy steel blast plate (batched into _static_root!)
		var jbd_plate := WorldBuilderUtils.add_box(_static_root, Vector3(jcx, ay + 1.92, jz), Vector3(jw, 4.10, 0.24), m_steel, false, true)
		jbd_plate.rotation.x = jbd_tilt
		# Grey-orange heat-resistant steel structural ribs & corrugated exhaust louvers on South blast face (st_vc)
		var rib_count: int = int(round(jw / 2.0))
		var strut_bot_y: float = 2.38 # Embedded cleanly into apron concrete/soil (0 floating struts!)
		var strut_top_y: float = ay + 2.88
		var strut_h: float = strut_top_y - strut_bot_y
		var strut_cy: float = (strut_bot_y + strut_top_y) * 0.5
		for ri: int in range(rib_count + 1):
			var rx := lerpf(jx0 + 0.45, jx1 - 0.45, float(ri) / float(rib_count))
			var rib_col := c_jbd_orange if (ri % 2 == 0) else c_jbd_grey
			var rib_xf := Transform3D(jbd_basis, Vector3(rx, ay + 1.98, jz + 0.14))
			_st_box_xf(st_vc, rib_xf, Vector3(0.24, 3.96, 0.22), rib_col)
			# Rear North steel support strut strictly inside Z >= -390.10 & anchored down to Y = 2.38m
			_st_box(st_vc, Vector3(rx, strut_cy, jz - 0.92), Vector3(0.18, strut_h, 0.24), c_jbd_grey)
			_st_box(st_vc, Vector3(rx, ay + 0.92, jz - 0.36), Vector3(0.16, 0.18, 1.25), c_jbd_grey)
		# Horizontal heat-resistant orange/grey blast deflection louvers across tilted face
		for lv_i: int in range(5):
			var lv_off := lerpf(-1.45, 1.45, float(lv_i) / 4.0)
			var lv_pos := Vector3(jcx, ay + 1.92, jz) + jbd_basis * Vector3(0.0, lv_off, 0.20)
			var lv_col := c_jbd_orange if (lv_i == 0 or lv_i == 4) else c_jbd_grey
			_st_box_xf(st_vc, Transform3D(jbd_basis, lv_pos), Vector3(jw - 0.30, 0.28, 0.12), lv_col)
		# Warning signboard "CANH BAO LUONG PHAN LUC" (Tile 8) mounted on twin uprights cleanly above 45-deg top lip (ay + 3.37m)
		var sign_top_y: float = ay + 4.10
		var sign_z: float = jz - 0.92
		_st_box(st_vc, Vector3(jcx - 1.9, ay + 3.45, sign_z), Vector3(0.14, 0.95, 0.14), c_jbd_grey)
		_st_box(st_vc, Vector3(jcx + 1.9, ay + 3.45, sign_z), Vector3(0.14, 0.95, 0.14), c_jbd_grey)
		_st_box(st_vc, Vector3(jcx, sign_top_y, sign_z), Vector3(5.10, 1.32, 0.12), c_yellow)
		_add_atlas_sign_quad(st_signs, Vector3(jcx, sign_top_y, sign_z + 0.08), Vector2(4.86, 1.18), 0.0, 520, 520, 504, 168)
		_add_atlas_sign_quad(st_signs, Vector3(jcx, sign_top_y, sign_z - 0.08), Vector2(4.86, 1.18), PI, 520, 520, 504, 168)
		# Single clean box collider strictly inside apron Z[-390.40..-387.90] (Z >= -390.45!)
		_add_box_collider(Vector3(jcx, ay + 1.80, -389.15), Vector3(jw, 3.60, 2.50))

	# ---- G. Open Steel QRA Sun/Rain Shelter Canopy (H_clear = 8.4m, apex <= 9.4m) ----
	# Outer West (29.2) & East (89.2) columns at 4 Z rows [-389.2..-371.2]; center row at exact X=60.0 ONLY on wall [-389.2, -383.3, -377.4]!
	# Strictly NO center columns South of Z = -377.0 -> 100% unobstructed clear-span portal for 14.7m wingspan taxi turn-out!
	var col_zs: Array[float] = [-389.2, -383.2, -377.2, -371.2]
	var center_col_zs: Array[float] = [-389.2, -383.3, -377.4]
	var col_xs: Array[float] = [29.2, 60.0, 89.2]
	var h_clear: float = 8.40 # Bottom truss soffit at APRON_Y + 8.40m (2.04m clear above 6.36m Su-30MK2 tail!)
	var h_eave: float = 8.60
	var h_apex: float = 9.26  # Ridge cap top = 9.35m, strictly <= 9.40m!

	# Center row rises cleanly from top of shortened Central Fragment Dividing Wall (X=60.0, Z <= -377.4)
	var mid_h: float = h_apex - wall_h - 0.12
	for c_cz: float in center_col_zs:
		WorldBuilderUtils.add_box(_static_root, Vector3(60.0, ay + wall_h + mid_h * 0.5, c_cz), Vector3(0.42, mid_h, 0.42), m_steel, false, true)

	for cz_r: float in col_zs:
		for cx_r: float in [29.2, 89.2]:
			# Outer West (29.2) & East (89.2) steel H-columns with concrete impact pedestals & caution collars
			WorldBuilderUtils.add_box(_static_root, Vector3(cx_r, ay + 0.44, cz_r), Vector3(0.76, 0.88, 0.76), m_conc_dark, false, true)
			WorldBuilderUtils.add_box(_static_root, Vector3(cx_r, ay + 4.74, cz_r), Vector3(0.42, 7.76, 0.42), m_steel, false, true)
			_st_box(st_vc, Vector3(cx_r, ay + 1.05, cz_r), Vector3(0.50, 0.28, 0.50), c_yellow)
			_st_box(st_vc, Vector3(cx_r, ay + 1.33, cz_r), Vector3(0.50, 0.28, 0.50), c_black)
			_add_box_collider(Vector3(cx_r, ay + 4.30, cz_r), Vector3(0.78, 8.60, 0.78))

		# Open steel Pratt truss spanning West (29.0 -> 60.0) & East (60.0 -> 89.4) bays at each Z row
		# Lower horizontal chord soffit strictly at ay + 8.40m (center ay + 8.48, height 0.16)
		_st_box(st_vc, Vector3(59.2, ay + h_clear + 0.08, cz_r), Vector3(60.4, 0.16, 0.26), c_navy)
		# Sloped upper truss chords (West eave 8.60 -> Ridge 9.16 at X=60.0 -> East eave 8.60)
		var west_span: float = 31.0
		var east_span: float = 29.4
		var west_slope: float = atan2(h_apex - 0.10 - h_eave, west_span)
		var east_slope: float = atan2(h_apex - 0.10 - h_eave, east_span)
		_st_box(st_vc, Vector3(44.5, ay + (h_eave + h_apex - 0.10) * 0.5, cz_r), Vector3(west_span, 0.16, 0.26), c_navy, Vector3(0.0, 0.0, west_slope))
		_st_box(st_vc, Vector3(74.7, ay + (h_eave + h_apex - 0.10) * 0.5, cz_r), Vector3(east_span, 0.16, 0.26), c_navy, Vector3(0.0, 0.0, -east_slope))
		# Vertical truss web posts between bottom & top chords
		for ti: int in range(1, 10):
			var tx: float = lerpf(29.2, 89.2, float(ti) / 10.0)
			var half_span_x: float = 30.8 if tx < 60.0 else 29.2
			var t_frac: float = 1.0 - clampf(absf(tx - 60.0) / half_span_x, 0.0, 1.0)
			var top_y: float = lerpf(h_eave, h_apex - 0.10, t_frac)
			var web_h: float = maxf(top_y - (h_clear + 0.10), 0.16)
			_st_box(st_vc, Vector3(tx, ay + h_clear + 0.10 + web_h * 0.5, cz_r), Vector3(0.12, web_h, 0.14), c_steel_mid)

	# Longitudinal steel tie beams along X = 29.2, 60.0, 89.2 connecting all 4 Z truss rows (ridge cantilevers South portal!)
	for lx_beam: float in col_xs:
		var beam_y: float = (h_apex - 0.14) if absf(lx_beam - 60.0) < 0.5 else (h_clear + 0.14)
		_st_box(st_vc, Vector3(lx_beam, ay + beam_y, -380.2), Vector3(0.24, 0.22, 19.2), c_navy)

	# Pitched Naval-Blue Corrugated Shelter Roof Deck (West X[28.6..60.0] & East X[60.0..89.8], apex = 9.32m <= 9.4m!)
	var roof_d: float = 19.6 # Z[-390.0..-370.4]
	var roof_cz: float = -380.2
	var roof_w_span: float = 31.4
	var roof_e_span: float = 29.8
	var roof_w_ang: float = atan2(h_apex - h_eave, roof_w_span)
	var roof_e_ang: float = atan2(h_apex - h_eave, roof_e_span)
	var roof_mid_y: float = ay + (h_eave + h_apex) * 0.5

	var r_west_top := WorldBuilderUtils.add_box(_static_root, Vector3(44.3, roof_mid_y + 0.07, roof_cz), Vector3(roof_w_span + 0.15, 0.12, roof_d), m_roof_blue, false, true)
	r_west_top.rotation.z = roof_w_ang
	var r_west_bot := WorldBuilderUtils.add_box(_static_root, Vector3(44.3, roof_mid_y - 0.05, roof_cz), Vector3(roof_w_span, 0.08, roof_d - 0.2), m_roof_metal, false, false)
	r_west_bot.rotation.z = roof_w_ang

	var r_east_top := WorldBuilderUtils.add_box(_static_root, Vector3(74.9, roof_mid_y + 0.07, roof_cz), Vector3(roof_e_span + 0.15, 0.12, roof_d), m_roof_blue, false, true)
	r_east_top.rotation.z = -roof_e_ang
	var r_east_bot := WorldBuilderUtils.add_box(_static_root, Vector3(74.9, roof_mid_y - 0.05, roof_cz), Vector3(roof_e_span, 0.08, roof_d - 0.2), m_roof_metal, false, false)
	r_east_bot.rotation.z = -roof_e_ang

	# Ridge cap flashing strictly at X = 60.0, Y = ay + 9.34m (<= 9.40m!)
	WorldBuilderUtils.add_box(_static_root, Vector3(60.0, ay + h_apex + 0.04, roof_cz), Vector3(0.64, 0.10, roof_d + 0.10), m_steel, false, false)

	# South Portal Aviation Fascia Trim & High-Visibility Corner Hazard Bands (Z = -370.42)
	_st_box(st_vc, Vector3(59.2, ay + h_clear + 0.28, -370.42), Vector3(60.8, 0.52, 0.14), c_navy)
	for f_x: float in [29.6, 30.8, 87.6, 88.8]:
		_st_box(st_vc, Vector3(f_x, ay + h_clear + 0.28, -370.34), Vector3(0.58, 0.44, 0.06), c_red)
		_st_box(st_vc, Vector3(f_x + 0.58, ay + h_clear + 0.28, -370.34), Vector3(0.58, 0.44, 0.06), c_white)

	# Overhead Emissive LED Bay Strip Lights under canopy (0 dynamic lights!) + 4 Red Corner Obstruction Lights
	for bay_lx: float in [37.5, 48.5, 71.5, 82.5]:
		for bay_lz: float in [-386.2, -380.2, -374.2]:
			_st_box(st_vc, Vector3(bay_lx, ay + h_clear + 0.06, bay_lz), Vector3(0.38, 0.08, 3.60), c_slate)
			_st_box(st_emit, Vector3(bay_lx, ay + h_clear, bay_lz), Vector3(0.26, 0.05, 3.40), c_led_bay)
	for ox_c: float in [29.0, 89.4]:
		for oz_c: float in [-389.6, -370.8]:
			_st_sphere(st_emit, Vector3(ox_c, ay + h_eave + 0.30, oz_c), 0.14, c_red_obst, 8, 5)

	# Main QRA Fascia Signboard "SAN DO TIEM KICH QRA - SU-30MK2" (Tile 7, raised +0.10m -> bottom ay+8.41m >= 8.40m!) + Bay Plaques F1/F2
	_st_box(st_vc, Vector3(60.0, ay + 8.94, -370.30), Vector3(11.60, 1.06, 0.12), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(60.0, ay + 8.94, -370.22), Vector2(11.30, 0.96), 0.0, 0, 520, 512, 168)
	_st_box(st_vc, Vector3(43.0, ay + 8.80, -370.30), Vector3(3.96, 0.78, 0.12), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(43.0, ay + 8.80, -370.22), Vector2(3.76, 0.68), 0.0, 0, 696, 512, 68)
	_st_box(st_vc, Vector3(77.0, ay + 8.80, -370.30), Vector3(3.96, 0.78, 0.12), c_navy)
	_add_atlas_sign_quad(st_signs, Vector3(77.0, ay + 8.80, -370.22), Vector2(3.76, 0.68), 0.0, 520, 696, 504, 68)

	# ---- H. 2 GPU Carts tucked in outer North corners (30.8, -386.2) & (88.2, -386.2) + 2 Red Fire Extinguisher Carts beside central wall ----
	_append_qra_gpu_cart_static(st_vc, st_emit, Vector3(30.8, ay, -386.2), 0.0, c_yellow, c_navy, c_black, c_silver, c_amber)
	_append_qra_gpu_cart_static(st_vc, st_emit, Vector3(88.2, ay, -386.2), 0.0, c_yellow, c_navy, c_black, c_silver, c_amber)

	_append_qra_fire_extinguisher_cart(st_vc, Vector3(57.8, ay, -378.6), 0.0, c_red, c_yellow, c_black, c_silver)
	_append_qra_fire_extinguisher_cart(st_vc, Vector3(62.2, ay, -378.6), 0.0, c_red, c_yellow, c_black, c_silver)


func _append_qra_gpu_cart_static(
	st_vc: SurfaceTool,
	st_emit: SurfaceTool,
	world_pos: Vector3,
	yaw: float,
	c_yel: Color,
	c_navy: Color,
	c_dark: Color,
	c_silver: Color,
	c_amber: Color
) -> void:
	# Compact QRA 400Hz Diesel GPU Trailer (batched in st_vc + st_emit -> +0 extra DC, 0 lights!)
	var xf := Transform3D(Basis(Vector3.UP, yaw), world_pos)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)), Vector3(1.36, 0.22, 2.38), c_dark)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.98, -0.08)), Vector3(1.28, 0.92, 2.04), c_yel)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.46, -0.08)), Vector3(1.32, 0.09, 2.10), c_navy)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.65, 1.02, -0.08)), Vector3(0.05, 0.56, 1.25), c_dark)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(-0.65, 1.02, -0.08)), Vector3(0.05, 0.56, 1.25), c_dark)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 1.56)), Vector3(0.10, 0.08, 0.95), c_silver)
	_st_cyl_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.58, 1.05)), 0.26, 0.26, 0.16, c_dark, 10)
	for wx: float in [-0.66, 0.66]:
		for wz: float in [-0.74, 0.74]:
			_st_cyl_xf(st_vc, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(wx, 0.25, wz)), 0.25, 0.25, 0.20, c_dark, 8)
	_st_cyl_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.66, -0.68)), 0.04, 0.05, 0.34, c_silver, 6)
	_st_cyl_xf(st_emit, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.90, -0.68)), 0.09, 0.11, 0.20, c_amber, 8)
	_add_box_collider(world_pos + Vector3(0.0, 0.78, 0.0), Vector3(1.45, 1.56, 2.50), yaw)


func _append_qra_fire_extinguisher_cart(
	st_vc: SurfaceTool,
	world_pos: Vector3,
	yaw: float,
	c_red: Color,
	c_yel: Color,
	c_dark: Color,
	c_silver: Color
) -> void:
	# Wheeled Twin-Bottle Airfield Halon/CO2 Flightline Fire Extinguisher Cart (+0 DC!)
	var xf := Transform3D(Basis(Vector3.UP, yaw), world_pos)
	# Steel tubular cart chassis & push handle
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, 0.0)), Vector3(0.82, 0.10, 0.96), c_dark)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(-0.36, 0.72, -0.44)), Vector3(0.06, 0.88, 0.06), c_yel)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3( 0.36, 0.72, -0.44)), Vector3(0.06, 0.88, 0.06), c_yel)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3( 0.00, 1.14, -0.44)), Vector3(0.78, 0.06, 0.06), c_yel)
	# Twin red pressurized extinguisher cylinders + brass/silver discharge valves
	for cx_c: float in [-0.20, 0.20]:
		_st_cyl_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(cx_c, 0.76, 0.06)), 0.17, 0.17, 0.92, c_red, 10)
		_st_cyl_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(cx_c, 1.28, 0.06)), 0.06, 0.12, 0.16, c_silver, 8)
	# Coiled black discharge hose drum & nozzle horn
	_st_cyl_xf(st_vc, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.74, -0.34)), 0.22, 0.22, 0.14, c_dark, 10)
	_st_cyl_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.36, 0.92, 0.26)), 0.07, 0.03, 0.34, c_dark, 8)
	# 2 Main rubber wheels + front support foot
	for wx: float in [-0.46, 0.46]:
		_st_cyl_xf(st_vc, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(wx, 0.24, -0.18)), 0.24, 0.24, 0.10, c_dark, 10)
		_st_cyl_xf(st_vc, xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(wx, 0.24, -0.18)), 0.12, 0.12, 0.12, c_yel, 8)
	_st_box_xf(st_vc, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.38)), Vector3(0.54, 0.24, 0.08), c_dark)
	_add_box_collider(world_pos + Vector3(0.0, 0.64, 0.0), Vector3(0.95, 1.28, 1.15), yaw)


func _append_ground_stripe_2d(
	st: SurfaceTool,
	p0: Vector2,
	p1: Vector2,
	y: float,
	width: float,
	col: Color
) -> void:
	var diff := p1 - p0
	var seg_len := diff.length()
	if seg_len < 0.02:
		return
	var mid := (p0 + p1) * 0.5
	var yaw := atan2(diff.x, diff.y) # Local +Z aligns along p0 -> p1
	_st_box_xf(st, Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, y, mid.y)), Vector3(width, 0.014, seg_len), col)


func _append_ground_label(
	st: SurfaceTool,
	text: String,
	center_x: float,
	y: float,
	center_z: float,
	char_w: float,
	char_h: float,
	col: Color
) -> void:
	# Crisp flat painted apron stencil glyphs oriented upright for viewer looking North (-Z = top, +Z = bottom)
	var gap := char_w * 0.28
	var total_w := 0.0
	for mi_l: int in range(text.length()):
		var mc := text.substr(mi_l, 1)
		total_w += (char_w * 0.42) if mc == " " else char_w
		if mi_l < text.length() - 1:
			total_w += gap
	var cur_x := center_x - total_w * 0.5
	var sw := char_w * 0.24
	var hh := char_h * 0.5
	var hw := char_w * 0.5
	for i: int in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cur_x += char_w * 0.42 + gap
			continue
		var gx := cur_x + hw
		match ch:
			"F":
				_st_box(st, Vector3(gx - hw + sw * 0.5, y, center_z), Vector3(sw, 0.008, char_h), col)
				_st_box(st, Vector3(gx, y, center_z - hh + sw * 0.5), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx - hw * 0.12, y, center_z - hh * 0.04), Vector3(char_w * 0.76, 0.008, sw), col)
			"1":
				_st_box(st, Vector3(gx, y, center_z), Vector3(sw, 0.008, char_h), col)
				_st_box(st, Vector3(gx - hw * 0.38, y, center_z - hh + sw * 1.15), Vector3(char_w * 0.46, 0.008, sw), col)
				_st_box(st, Vector3(gx, y, center_z + hh - sw * 0.5), Vector3(char_w * 0.88, 0.008, sw), col)
			"2":
				_st_box(st, Vector3(gx, y, center_z - hh + sw * 0.5), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx, y, center_z), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx, y, center_z + hh - sw * 0.5), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx + hw - sw * 0.5, y, center_z - hh * 0.5), Vector3(sw, 0.008, hh), col)
				_st_box(st, Vector3(gx - hw + sw * 0.5, y, center_z + hh * 0.5), Vector3(sw, 0.008, hh), col)
			"5":
				_st_box(st, Vector3(gx, y, center_z - hh + sw * 0.5), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx, y, center_z), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx, y, center_z + hh - sw * 0.5), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx - hw + sw * 0.5, y, center_z - hh * 0.5), Vector3(sw, 0.008, hh), col)
				_st_box(st, Vector3(gx + hw - sw * 0.5, y, center_z + hh * 0.5), Vector3(sw, 0.008, hh), col)
			"8":
				_st_box(st, Vector3(gx, y, center_z - hh + sw * 0.5), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx, y, center_z), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx, y, center_z + hh - sw * 0.5), Vector3(char_w, 0.008, sw), col)
				_st_box(st, Vector3(gx - hw + sw * 0.5, y, center_z), Vector3(sw, 0.008, char_h), col)
				_st_box(st, Vector3(gx + hw - sw * 0.5, y, center_z), Vector3(sw, 0.008, char_h), col)
			"-":
				_st_box(st, Vector3(gx, y, center_z), Vector3(char_w * 0.68, 0.008, sw), col)
		cur_x += char_w + gap


# ==============================================================================
# GROUND MARKING GLYPHS ("S", "1", "2") & ARCHITECTURAL WINDOW HELPER
# ==============================================================================

func _append_ground_letter_s(st: SurfaceTool, cx: float, y: float, cz: float, col: Color) -> void:
	# Bold 1.5m x 2.4m painted yellow 'S' on apron
	_st_box(st, Vector3(cx, y, cz - 1.02), Vector3(1.48, 0.014, 0.34), col)
	_st_box(st, Vector3(cx, y, cz), Vector3(1.48, 0.014, 0.34), col)
	_st_box(st, Vector3(cx, y, cz + 1.02), Vector3(1.48, 0.014, 0.34), col)
	_st_box(st, Vector3(cx - 0.57, y, cz - 0.51), Vector3(0.34, 0.014, 1.02), col)
	_st_box(st, Vector3(cx + 0.57, y, cz + 0.51), Vector3(0.34, 0.014, 1.02), col)


func _append_ground_digit_1(st: SurfaceTool, cx: float, y: float, cz: float, col: Color) -> void:
	_st_box(st, Vector3(cx, y, cz), Vector3(0.38, 0.014, 2.38), col)
	_st_box(st, Vector3(cx - 0.32, y, cz - 0.82), Vector3(0.56, 0.014, 0.34), col)
	_st_box(st, Vector3(cx, y, cz + 1.02), Vector3(1.30, 0.014, 0.34), col)


func _append_ground_digit_2(st: SurfaceTool, cx: float, y: float, cz: float, col: Color) -> void:
	_st_box(st, Vector3(cx, y, cz - 1.02), Vector3(1.48, 0.014, 0.34), col)
	_st_box(st, Vector3(cx, y, cz), Vector3(1.48, 0.014, 0.34), col)
	_st_box(st, Vector3(cx, y, cz + 1.02), Vector3(1.48, 0.014, 0.34), col)
	_st_box(st, Vector3(cx + 0.57, y, cz - 0.51), Vector3(0.34, 0.014, 1.02), col)
	_st_box(st, Vector3(cx - 0.57, y, cz + 0.51), Vector3(0.34, 0.014, 1.02), col)


func _add_vc_framed_window(
	st: SurfaceTool,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	frame_col: Color,
	glass_col: Color
) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.03)), Vector3(w, h, 0.06), frame_col)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.06)), Vector3(w - 0.20, h - 0.20, 0.04), glass_col)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.08)), Vector3(0.08, h - 0.16, 0.04), frame_col)
	_st_box_xf(st, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -h * 0.5 - 0.04, 0.08)), Vector3(w + 0.14, 0.08, 0.16), frame_col)


# ==============================================================================
# COMBINED STATICBODY3D COLLIDER HELPERS (LAYER 1, MASK 0)
# ==============================================================================

func _add_box_collider(center: Vector3, size: Vector3, yaw: float = 0.0) -> void:
	if _static_body == null:
		return
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = size
	col.shape = shp
	col.position = center
	if absf(yaw) > 0.0001:
		col.rotation.y = yaw
	_static_body.add_child(col)


func _add_bevel_ramp_collider(low_pos: Vector3, high_pos: Vector3, width: float) -> void:
	if _static_body == null:
		return
	var diff := high_pos - low_pos
	var horiz_len := Vector2(diff.x, diff.z).length()
	var slope_len := diff.length()
	if horiz_len < 0.02 or width < 0.05:
		return
	var mid := (low_pos + high_pos) * 0.5
	var yaw := atan2(diff.x, diff.z)
	var pitch := -atan2(diff.y, horiz_len)
	var thickness: float = 0.14
	var b := Basis.from_euler(Vector3(pitch, yaw, 0.0))

	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(width, thickness, slope_len + 0.08)
	col.shape = shp
	col.basis = b
	col.position = mid - b.y * (thickness * 0.5)
	_static_body.add_child(col)


# ==============================================================================
# SIGNAGE ATLAS QUAD & PROCEDURAL 1024x512 VIETNAMESE TEXTURE GENERATOR
# ==============================================================================

func _add_atlas_sign_quad(
	st: SurfaceTool,
	center: Vector3,
	panel_size: Vector2,
	rot_y: float,
	px_x: int,
	px_y: int,
	px_w: int,
	px_h: int
) -> void:
	# Inset UVs by 1.5 px to guarantee zero mipmap edge bleeding between atlas tiles!
	var u0 := (float(px_x) + 1.5) / float(ATLAS_W)
	var v0 := (float(px_y) + 1.5) / float(ATLAS_H)
	var u1 := (float(px_x + px_w) - 1.5) / float(ATLAS_W)
	var v1 := (float(px_y + px_h) - 1.5) / float(ATLAS_H)

	var b := Basis(Vector3.UP, rot_y)
	var hw := panel_size.x * 0.5
	var hh := panel_size.y * 0.5
	var p_tl := center + b * Vector3(-hw,  hh, 0.0)
	var p_tr := center + b * Vector3( hw,  hh, 0.0)
	var p_br := center + b * Vector3( hw, -hh, 0.0)
	var p_bl := center + b * Vector3(-hw, -hh, 0.0)
	var n := (b * Vector3(0.0, 0.0, 1.0)).normalized()

	_st_add_uv_quad(
		st,
		p_tl, p_tr, p_br, p_bl,
		n,
		Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)
	)


static func _generate_signage_atlas_texture() -> ImageTexture:
	var img := Image.create(ATLAS_W, ATLAS_H, false, Image.FORMAT_RGBA8)
	var c_navy := Color(0.07, 0.16, 0.30, 1.0)
	var c_navy_light := Color(0.11, 0.24, 0.44, 1.0)
	var c_crimson := Color(0.68, 0.10, 0.10, 1.0)
	var c_red := Color(0.84, 0.12, 0.10, 1.0)
	var c_gold := Color(0.98, 0.84, 0.22, 1.0)
	var c_yellow := Color(0.98, 0.86, 0.14, 1.0)
	var c_white := Color(0.97, 0.98, 0.99, 1.0)
	var c_ink := Color(0.08, 0.14, 0.22, 1.0)
	var c_blue_air := Color(0.10, 0.28, 0.50, 1.0)

	img.fill(c_navy)

	# ---- TILE 1 [0..1024, 0..160]: Dual-Use Air Terminal Main Fascia Signboard ----
	img.fill_rect(Rect2i(0, 0, 1024, 160), c_navy)
	img.fill_rect(Rect2i(0, 0, 1024, 10), c_gold)
	img.fill_rect(Rect2i(0, 150, 1024, 10), c_gold)
	img.fill_rect(Rect2i(10, 14, 1004, 4), c_white)
	img.fill_rect(Rect2i(10, 142, 1004, 4), c_white)
	_px_fill_star5(img, 54.0, 80.0, 24.0, 10.0, c_gold)
	_px_fill_star5(img, 970.0, 80.0, 24.0, 10.0, c_gold)
	_px_draw_text_fit(img, "NHÀ GA HÀNG KHÔNG TRƯỜNG SA", 512.0, 34.0, 840.0, 24.0, 44.0, 5.5, 5.2, c_gold)
	_px_draw_text_fit(img, "DÂN SỰ - QUÂN SỰ · CẢNG HÀNG KHÔNG LƯỠNG DỤNG", 512.0, 102.0, 860.0, 13.5, 24.0, 3.6, 2.8, c_white)

	# ---- TILE 2 [0..512, 168..336]: Jet-A1 Aviation Fuel Farm Main Signboard ----
	img.fill_rect(Rect2i(0, 168, 512, 168), c_crimson)
	img.fill_rect(Rect2i(0, 168, 512, 12), c_yellow)
	img.fill_rect(Rect2i(0, 324, 512, 12), c_yellow)
	img.fill_rect(Rect2i(8, 184, 496, 4), c_white)
	img.fill_rect(Rect2i(8, 316, 496, 4), c_white)
	_px_draw_text_fit(img, "KHO XĂNG DẦU HÀNG KHÔNG JET-A1", 256.0, 212.0, 468.0, 16.0, 34.0, 3.8, 3.8, c_yellow)
	_px_draw_text_fit(img, "KHU VỰC DỄ CHÁY NỔ · TIẾP NHIÊN LIỆU", 256.0, 268.0, 468.0, 11.5, 22.0, 3.0, 2.5, c_white)

	# ---- TILE 3 [520..1024, 168..336]: Jet-A1 Fire-Safety & No-Smoking Warning Plaque ----
	img.fill_rect(Rect2i(520, 168, 504, 168), c_white)
	img.fill_rect(Rect2i(520, 168, 504, 10), c_red)
	img.fill_rect(Rect2i(520, 326, 504, 10), c_red)
	img.fill_rect(Rect2i(520, 168, 10, 168), c_red)
	img.fill_rect(Rect2i(1014, 168, 10, 168), c_red)
	# Prohibition No-Fire / No-Smoking Icon on left (cx=582, cy=252, r=40)
	_px_fill_circle(img, 582.0, 252.0, 42.0, c_red)
	_px_fill_circle(img, 582.0, 252.0, 31.0, c_white)
	# Cigarette / flame graphic inside circle + bold red diagonal prohibition slash
	img.fill_rect(Rect2i(560, 248, 44, 10), c_ink)
	img.fill_rect(Rect2i(596, 248, 8, 10), c_red)
	_px_thick_line(img, 558.0, 228.0, 606.0, 276.0, 4.6, c_red)
	_px_draw_text_fit(img, "CẤM LỬA - CẤM HÚT THUỐC", 820.0, 194.0, 360.0, 14.5, 30.0, 3.2, 3.6, c_red)
	_px_draw_text_fit(img, "NGUY HIỂM CHÁY NỔ · JET-A1", 820.0, 244.0, 360.0, 12.5, 24.0, 3.0, 3.0, c_ink)
	_px_draw_text_fit(img, "CHỈ NHÂN VIÊN CÓ NHIỆM VỤ", 820.0, 286.0, 360.0, 11.0, 20.0, 2.8, 2.5, c_red)

	# ---- TILE 4 [0..512, 344..512]: ARFF Airport Fire Station Signboard ----
	img.fill_rect(Rect2i(0, 344, 512, 168), c_red)
	img.fill_rect(Rect2i(0, 344, 512, 14), c_yellow)
	img.fill_rect(Rect2i(0, 498, 512, 14), c_yellow)
	img.fill_rect(Rect2i(10, 362, 492, 4), c_white)
	img.fill_rect(Rect2i(10, 490, 492, 4), c_white)
	_px_draw_text_fit(img, "TRẠM CỨU HỎA SÂN BAY · ARFF", 256.0, 388.0, 468.0, 17.5, 36.0, 4.0, 4.2, c_yellow)
	_px_draw_text_fit(img, "TRỰC CHIẾN 24/24 · CỨU NẠN HÀNG KHÔNG", 256.0, 446.0, 468.0, 11.5, 22.0, 2.8, 2.6, c_white)

	# ---- TILE 5 [520..776, 344..512]: Stand 2 Alert Shelter Signboard ----
	img.fill_rect(Rect2i(520, 344, 256, 168), c_navy_light)
	img.fill_rect(Rect2i(520, 344, 256, 10), c_gold)
	img.fill_rect(Rect2i(520, 502, 256, 10), c_gold)
	_px_draw_text_fit(img, "VỊ TRÍ ĐỖ S2 · TRỰC CHIẾN", 648.0, 386.0, 234.0, 12.0, 28.0, 2.6, 3.0, c_gold)
	_px_draw_text_fit(img, "NHÀ VÒM BẢO VỆ C-295 AEW", 648.0, 444.0, 234.0, 10.5, 22.0, 2.4, 2.4, c_white)

	# ---- TILE 6 [784..1024, 344..512]: Landside Forecourt & GSE Park Signboard ----
	img.fill_rect(Rect2i(784, 344, 240, 168), c_blue_air)
	img.fill_rect(Rect2i(784, 344, 240, 10), c_white)
	img.fill_rect(Rect2i(784, 502, 240, 10), c_yellow)
	_px_draw_text_fit(img, "SẢNH ĐÓN KHÁCH · GSE", 904.0, 388.0, 218.0, 11.5, 26.0, 2.6, 2.8, c_white)
	_px_draw_text_fit(img, "KHU THIẾT BỊ MẶT ĐẤT", 904.0, 444.0, 218.0, 10.5, 22.0, 2.4, 2.4, c_yellow)

	# ---- TILE 7 [0..512, 520..688]: QRA Fighter Alert Complex Main Fascia Signboard ----
	img.fill_rect(Rect2i(0, 520, 512, 168), c_navy)
	img.fill_rect(Rect2i(0, 520, 512, 12), c_gold)
	img.fill_rect(Rect2i(0, 676, 512, 12), c_gold)
	img.fill_rect(Rect2i(8, 536, 496, 4), c_white)
	img.fill_rect(Rect2i(8, 668, 496, 4), c_white)
	_px_fill_star5(img, 36.0, 604.0, 18.0, 7.5, c_gold)
	_px_fill_star5(img, 476.0, 604.0, 18.0, 7.5, c_gold)
	_px_draw_text_fit(img, "SÂN ĐỖ TIÊM KÍCH QRA - SU-30MK2", 256.0, 558.0, 404.0, 15.5, 34.0, 3.4, 3.6, c_gold)
	_px_draw_text_fit(img, "TRỰC CHIẾN PHÒNG KHÔNG - ĐẢO TRƯỜNG SA", 256.0, 616.0, 404.0, 11.0, 22.0, 2.6, 2.4, c_white)

	# ---- TILE 8 [520..1024, 520..688]: Jet Blast Deflector (JBD) Warning Signboard ----
	img.fill_rect(Rect2i(520, 520, 504, 168), c_yellow)
	img.fill_rect(Rect2i(520, 520, 504, 14), c_ink)
	img.fill_rect(Rect2i(520, 674, 504, 14), c_ink)
	img.fill_rect(Rect2i(520, 520, 12, 168), c_ink)
	img.fill_rect(Rect2i(1012, 520, 12, 168), c_ink)
	# Warning triangle icon on left (cx=576, cy=604)
	_px_thick_line(img, 576.0, 560.0, 542.0, 642.0, 4.2, c_red)
	_px_thick_line(img, 576.0, 560.0, 610.0, 642.0, 4.2, c_red)
	_px_thick_line(img, 542.0, 642.0, 610.0, 642.0, 4.2, c_red)
	_px_thick_line(img, 576.0, 584.0, 576.0, 616.0, 3.8, c_ink)
	_px_fill_circle(img, 576.0, 629.0, 4.8, c_ink)
	_px_draw_text_fit(img, "CẢNH BÁO LUỒNG PHẢN LỰC", 814.0, 558.0, 366.0, 15.5, 34.0, 3.2, 3.8, c_red)
	_px_draw_text_fit(img, "NGUY HIỂM NHIỆT ĐỘ CAO - GIỮ KHOẢNG CÁCH", 814.0, 618.0, 366.0, 10.5, 22.0, 2.4, 2.6, c_ink)

	# ---- TILE 9 [0..512, 696..764]: QRA Bay F1 Fascia Plaque ----
	img.fill_rect(Rect2i(0, 696, 512, 68), c_navy_light)
	img.fill_rect(Rect2i(0, 696, 512, 6), c_gold)
	img.fill_rect(Rect2i(0, 758, 512, 6), c_gold)
	_px_draw_text_fit(img, "F1 - 8581", 256.0, 712.0, 460.0, 28.0, 36.0, 8.0, 5.2, c_yellow)

	# ---- TILE 10 [520..1024, 696..764]: QRA Bay F2 Fascia Plaque ----
	img.fill_rect(Rect2i(520, 696, 504, 68), c_navy_light)
	img.fill_rect(Rect2i(520, 696, 504, 6), c_gold)
	img.fill_rect(Rect2i(520, 758, 504, 6), c_gold)
	_px_draw_text_fit(img, "F2 - 8582", 772.0, 712.0, 452.0, 28.0, 36.0, 8.0, 5.2, c_yellow)

	img.resize(img.get_width() >> 1, img.get_height() >> 1, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ==============================================================================
# PURE-CPU SURFACETOOL GEOMETRY HELPERS (OUTWARD CW WINDING GUARANTEED!)
# ==============================================================================

static func _commit_st_mesh(st: SurfaceTool, mat: Material, node_name: String, cast_shadow: bool) -> MeshInstance3D:
	var mesh := st.commit()
	if mesh != null and mesh.get_surface_count() > 0:
		mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	return mi


static func _st_add_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	out_normal: Vector3
) -> void:
	var n := out_normal.normalized()
	if (p1 - p0).cross(p2 - p0).dot(n) < 0.0:
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p3)
	else:
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p3)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p1)


static func _st_add_uv_quad(
	st: SurfaceTool,
	p0: Vector3,
	p1: Vector3,
	p2: Vector3,
	p3: Vector3,
	out_normal: Vector3,
	uv0: Vector2,
	uv1: Vector2,
	uv2: Vector2,
	uv3: Vector2
) -> void:
	var n := out_normal.normalized()
	if (p1 - p0).cross(p2 - p0).dot(n) < 0.0:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
	else:
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv3); st.add_vertex(p3)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv0); st.add_vertex(p0)
		st.set_normal(n); st.set_uv(uv2); st.add_vertex(p2)
		st.set_normal(n); st.set_uv(uv1); st.add_vertex(p1)


static func _st_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	_st_box_xf(st, Transform3D(Basis.from_euler(rot_euler), pos), sz, col)


static func _st_box_xf(st: SurfaceTool, xf: Transform3D, sz: Vector3, col: Color) -> void:
	var hx := sz.x * 0.5
	var hy := sz.y * 0.5
	var hz := sz.z * 0.5
	var b := xf.basis
	var o := xf.origin
	var faces: Array[Array] = [
		[Vector3(-hx,  hy,  hz), Vector3( hx,  hy,  hz), Vector3( hx, -hy,  hz), Vector3(-hx, -hy,  hz), Vector3( 0,  0,  1)],
		[Vector3( hx,  hy, -hz), Vector3(-hx,  hy, -hz), Vector3(-hx, -hy, -hz), Vector3( hx, -hy, -hz), Vector3( 0,  0, -1)],
		[Vector3( hx,  hy,  hz), Vector3( hx,  hy, -hz), Vector3( hx, -hy, -hz), Vector3( hx, -hy,  hz), Vector3( 1,  0,  0)],
		[Vector3(-hx,  hy, -hz), Vector3(-hx,  hy,  hz), Vector3(-hx, -hy,  hz), Vector3(-hx, -hy, -hz), Vector3(-1,  0,  0)],
		[Vector3(-hx,  hy, -hz), Vector3( hx,  hy, -hz), Vector3( hx,  hy,  hz), Vector3(-hx,  hy,  hz), Vector3( 0,  1,  0)],
		[Vector3(-hx, -hy,  hz), Vector3( hx, -hy,  hz), Vector3( hx, -hy, -hz), Vector3(-hx, -hy, -hz), Vector3( 0, -1,  0)],
	]
	for f: Array in faces:
		var v0 := o + b * (f[0] as Vector3)
		var v1 := o + b * (f[1] as Vector3)
		var v2 := o + b * (f[2] as Vector3)
		var v3 := o + b * (f[3] as Vector3)
		var n := (b * (f[4] as Vector3)).normalized()
		st.set_color(col); st.set_normal(n); st.add_vertex(v0)
		st.set_color(col); st.set_normal(n); st.add_vertex(v1)
		st.set_color(col); st.set_normal(n); st.add_vertex(v2)
		st.set_color(col); st.set_normal(n); st.add_vertex(v0)
		st.set_color(col); st.set_normal(n); st.add_vertex(v2)
		st.set_color(col); st.set_normal(n); st.add_vertex(v3)


static func _st_cyl(
	st: SurfaceTool,
	pos: Vector3,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 8
) -> void:
	_st_cyl_xf(st, Transform3D(Basis.IDENTITY, pos), top_r, bot_r, h, col, segs)


static func _st_cyl_x(st: SurfaceTool, pos: Vector3, radius: float, length: float, col: Color, segs: int = 10) -> void:
	_st_cyl_xf(st, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), pos), radius, radius, length, col, segs)


static func _st_cyl_z(st: SurfaceTool, pos: Vector3, radius: float, length: float, col: Color, segs: int = 10) -> void:
	_st_cyl_xf(st, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pos), radius, radius, length, col, segs)


static func _st_cyl_xf(
	st: SurfaceTool,
	xf: Transform3D,
	top_r: float,
	bot_r: float,
	h: float,
	col: Color,
	segs: int = 8
) -> void:
	var s := maxi(segs, 4)
	var hh := h * 0.5
	var b := xf.basis
	var o := xf.origin
	var slope_y := (bot_r - top_r) / maxf(h, 0.001)
	var top_c := o + b * Vector3(0.0, hh, 0.0)
	var bot_c := o + b * Vector3(0.0, -hh, 0.0)
	var n_up := (b * Vector3.UP).normalized()
	var n_dn := (b * Vector3.DOWN).normalized()

	for i in range(s):
		var a0 := (float(i) / float(s)) * TAU
		var a1 := (float(i + 1) / float(s)) * TAU
		var c0 := cos(a0); var s0 := sin(a0)
		var c1 := cos(a1); var s1 := sin(a1)
		var t0 := o + b * Vector3(top_r * c0,  hh, top_r * s0)
		var t1 := o + b * Vector3(top_r * c1,  hh, top_r * s1)
		var b0 := o + b * Vector3(bot_r * c0, -hh, bot_r * s0)
		var b1 := o + b * Vector3(bot_r * c1, -hh, bot_r * s1)
		var n0 := (b * Vector3(c0, slope_y, s0)).normalized()
		var n1 := (b * Vector3(c1, slope_y, s1)).normalized()
		# Side quad (CW outward)
		st.set_color(col); st.set_normal(n0); st.add_vertex(t0)
		st.set_color(col); st.set_normal(n0); st.add_vertex(b0)
		st.set_color(col); st.set_normal(n1); st.add_vertex(t1)
		st.set_color(col); st.set_normal(n1); st.add_vertex(t1)
		st.set_color(col); st.set_normal(n0); st.add_vertex(b0)
		st.set_color(col); st.set_normal(n1); st.add_vertex(b1)
		if top_r > 0.001:
			st.set_color(col); st.set_normal(n_up); st.add_vertex(top_c)
			st.set_color(col); st.set_normal(n_up); st.add_vertex(t0)
			st.set_color(col); st.set_normal(n_up); st.add_vertex(t1)
		if bot_r > 0.001:
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(bot_c)
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(b1)
			st.set_color(col); st.set_normal(n_dn); st.add_vertex(b0)


static func _st_sphere(st: SurfaceTool, pos: Vector3, rad: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	var s := maxi(segs, 6)
	var r := maxi(rings, 3)
	for yi in range(r):
		var phi0 := (float(yi) / float(r)) * PI
		var phi1 := (float(yi + 1) / float(r)) * PI
		var sp0 := sin(phi0); var cp0 := cos(phi0)
		var sp1 := sin(phi1); var cp1 := cos(phi1)
		for xi in range(s):
			var a0 := (float(xi) / float(s)) * TAU
			var a1 := (float(xi + 1) / float(s)) * TAU
			var d00 := Vector3(cos(a0) * sp0, cp0, sin(a0) * sp0)
			var d10 := Vector3(cos(a1) * sp0, cp0, sin(a1) * sp0)
			var d01 := Vector3(cos(a0) * sp1, cp1, sin(a0) * sp1)
			var d11 := Vector3(cos(a1) * sp1, cp1, sin(a1) * sp1)
			if yi > 0:
				st.set_color(col); st.set_normal(d00); st.add_vertex(pos + d00 * rad)
				st.set_color(col); st.set_normal(d01); st.add_vertex(pos + d01 * rad)
				st.set_color(col); st.set_normal(d10); st.add_vertex(pos + d10 * rad)
			if yi < r - 1:
				st.set_color(col); st.set_normal(d10); st.add_vertex(pos + d10 * rad)
				st.set_color(col); st.set_normal(d01); st.add_vertex(pos + d01 * rad)
				st.set_color(col); st.set_normal(d11); st.add_vertex(pos + d11 * rad)


# ==============================================================================
# ANTI-ALIASED VIETNAMESE UPPERCASE STROKE FONT RENDERER (FULL DIACRITICS)
# ==============================================================================

static func _px_blend(img: Image, x: int, y: int, col: Color, cov: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var a := clampf(col.a * cov, 0.0, 1.0)
	if a <= 0.01:
		return
	if a >= 0.98:
		img.set_pixel(x, y, Color(col.r, col.g, col.b, 1.0))
		return
	var dst := img.get_pixel(x, y)
	img.set_pixel(x, y, dst.lerp(Color(col.r, col.g, col.b, 1.0), a))


static func _px_fill_circle(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var ix0 := maxi(0, int(floorf(cx - r - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r + 1.0)))
	var max_d := r + 0.65
	var max_d2 := max_d * max_d
	for y in range(iy0, iy1 + 1):
		var dy := float(y) - cy
		var dy2 := dy * dy
		for x in range(ix0, ix1 + 1):
			var dx := float(x) - cx
			var d2 := dx * dx + dy2
			if d2 < max_d2:
				_px_blend(img, x, y, col, clampf(max_d - sqrt(d2), 0.0, 1.0))


static func _px_thick_line(img: Image, x0: float, y0: float, x1: float, y1: float, half_t: float, col: Color) -> void:
	var abx := x1 - x0
	var aby := y1 - y0
	var inv_len_sq := 1.0 / maxf(abx * abx + aby * aby, 0.0001)
	var rad := half_t + 0.55
	var rad2 := rad * rad
	var pad := half_t + 1.2
	var ix0 := maxi(0, int(floorf(minf(x0, x1) - pad)))
	var iy0 := maxi(0, int(floorf(minf(y0, y1) - pad)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(x0, x1) + pad)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(y0, y1) + pad)))
	for y in range(iy0, iy1 + 1):
		var py := float(y) - y0
		for x in range(ix0, ix1 + 1):
			var px := float(x) - x0
			var t := clampf((px * abx + py * aby) * inv_len_sq, 0.0, 1.0)
			var dx := px - abx * t
			var dy := py - aby * t
			var d2 := dx * dx + dy * dy
			if d2 < rad2:
				_px_blend(img, x, y, col, clampf(rad - sqrt(d2), 0.0, 1.0))


static func _px_fill_star5(img: Image, cx: float, cy: float, r_outer: float, r_inner: float, col: Color) -> void:
	var poly := PackedVector2Array()
	for i in range(10):
		var ang := -PI * 0.5 + float(i) * (TAU / 10.0)
		var rr := r_outer if (i % 2 == 0) else r_inner
		poly.append(Vector2(cx + cos(ang) * rr, cy + sin(ang) * rr))
	var ix0 := maxi(0, int(floorf(cx - r_outer - 1.0)))
	var iy0 := maxi(0, int(floorf(cy - r_outer - 1.0)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(cx + r_outer + 1.0)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(cy + r_outer + 1.0)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x), float(y)), poly):
				img.set_pixel(x, y, col)


static func _px_decompose_vn_char(ch: String) -> Array:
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


static func _px_char_width_scale(base_ch: String) -> float:
	if base_ch == "I" or base_ch == ":" or base_ch == "." or base_ch == "·":
		return 0.42
	if base_ch == "(" or base_ch == ")" or base_ch == "/" or base_ch == "-":
		return 0.65
	if base_ch == "1":
		return 0.68
	return 1.0


static func _px_measure_text_width(text: String, char_w: float, gap: float) -> float:
	var total := 0.0
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			total += char_w * 0.56
			continue
		var info := _px_decompose_vn_char(ch)
		total += char_w * _px_char_width_scale(str(info[0])) + gap
	return maxf(0.0, total - gap)


static func _px_draw_text_fit(
	img: Image,
	text: String,
	center_x: float,
	start_y: float,
	max_w: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	var tw := _px_measure_text_width(text, char_w, gap)
	var cw := char_w
	var gp := gap
	var sw := stroke_w
	if tw > max_w and tw > 1.0:
		var ratio := max_w / tw
		cw *= ratio
		gp *= ratio
		sw = maxf(stroke_w * sqrt(ratio), 1.8)
		tw = _px_measure_text_width(text, cw, gp)
	_px_draw_text_left(img, text, center_x - tw * 0.5, start_y, cw, char_h, gp, sw, col)


static func _px_draw_text_left(
	img: Image,
	text: String,
	start_x: float,
	start_y: float,
	char_w: float,
	char_h: float,
	gap: float,
	stroke_w: float,
	col: Color
) -> void:
	var cx := start_x
	var ht := stroke_w * 0.5
	for i in range(text.length()):
		var ch := text.substr(i, 1)
		if ch == " ":
			cx += char_w * 0.56
			continue
		var info := _px_decompose_vn_char(ch)
		var base_ch := str(info[0])
		var mod := str(info[1])
		var tone := str(info[2])
		var w := char_w * _px_char_width_scale(base_ch)

		_px_draw_glyph_strokes(img, base_ch, cx, start_y, w, char_h, ht, col)

		var mx := cx + w * 0.5
		var ah := char_h * 0.19
		var tone_y := start_y - ah * 0.35

		if mod == "bar":
			_px_thick_line(img, cx - w * 0.14, start_y + char_h * 0.50, cx + w * 0.54, start_y + char_h * 0.50, ht * 0.85, col)
		elif mod == "circ":
			_px_thick_line(img, mx - w * 0.28, start_y - ah * 0.28, mx, start_y - ah * 1.05, ht * 0.72, col)
			_px_thick_line(img, mx, start_y - ah * 1.05, mx + w * 0.28, start_y - ah * 0.28, ht * 0.72, col)
			tone_y = start_y - ah * 1.18
		elif mod == "breve":
			_px_thick_line(img, mx - w * 0.26, start_y - ah * 0.92, mx, start_y - ah * 0.30, ht * 0.72, col)
			_px_thick_line(img, mx, start_y - ah * 0.30, mx + w * 0.26, start_y - ah * 0.92, ht * 0.72, col)
			tone_y = start_y - ah * 1.12
		elif mod == "horn":
			_px_thick_line(img, cx + w * 0.88, start_y + char_h * 0.10, cx + w * 1.12, start_y - ah * 0.25, ht * 0.72, col)
			_px_thick_line(img, cx + w * 1.12, start_y - ah * 0.25, cx + w * 1.04, start_y + char_h * 0.24, ht * 0.65, col)

		if tone == "acute":
			var tx := mx + (w * 0.20 if mod == "circ" else 0.0)
			_px_thick_line(img, tx - w * 0.10, tone_y, tx + w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "grave":
			var tx := mx - (w * 0.20 if mod == "circ" else 0.0)
			_px_thick_line(img, tx + w * 0.10, tone_y, tx - w * 0.22, tone_y - ah * 0.95, ht * 0.72, col)
		elif tone == "hook":
			var tx := mx + (w * 0.18 if mod == "circ" else 0.0)
			_px_thick_line(img, tx - w * 0.12, tone_y - ah * 0.85, tx + w * 0.14, tone_y - ah * 0.95, ht * 0.65, col)
			_px_thick_line(img, tx + w * 0.14, tone_y - ah * 0.95, tx + w * 0.04, tone_y - ah * 0.10, ht * 0.65, col)
		elif tone == "tilde":
			var tx := mx
			_px_thick_line(img, tx - w * 0.26, tone_y - ah * 0.20, tx - w * 0.06, tone_y - ah * 0.78, ht * 0.66, col)
			_px_thick_line(img, tx - w * 0.06, tone_y - ah * 0.78, tx + w * 0.08, tone_y - ah * 0.26, ht * 0.66, col)
			_px_thick_line(img, tx + w * 0.08, tone_y - ah * 0.26, tx + w * 0.26, tone_y - ah * 0.82, ht * 0.66, col)
		elif tone == "dot":
			_px_fill_circle(img, mx, start_y + char_h + ah * 0.72, ht * 0.92, col)

		cx += w + gap


static func _px_draw_glyph_strokes(img: Image, ch: String, x: float, y: float, w: float, h: float, ht: float, col: Color) -> void:
	if ch == "·":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.50, ht * 1.45, col)
		return
	if ch == ":":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.30, ht * 1.15, col)
		_px_fill_circle(img, x + w * 0.5, y + h * 0.74, ht * 1.15, col)
		return
	if ch == ".":
		_px_fill_circle(img, x + w * 0.5, y + h * 0.92, ht * 1.15, col)
		return

	var segs: Array[Array] = []
	match ch:
		"A":
			segs = [[0.0, 1.0, 0.48, 0.0], [0.52, 0.0, 1.0, 1.0], [0.18, 0.68, 0.82, 0.68]]
		"B":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.76, 0.0], [0.76, 0.0, 0.94, 0.16], [0.94, 0.16, 0.94, 0.36],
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
			segs = [[0.50, 0.0, 0.50, 1.0]]
		"J":
			segs = [[0.84, 0.0, 0.84, 0.80], [0.84, 0.80, 0.64, 1.0], [0.64, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.82]]
		"K":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.96, 0.0, 0.06, 0.52], [0.28, 0.42, 1.0, 1.0]]
		"L":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 1.0, 0.96, 1.0]]
		"M":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 0.50, 0.68], [0.50, 0.68, 1.0, 0.0], [1.0, 0.0, 1.0, 1.0]]
		"N":
			segs = [[0.0, 1.0, 0.0, 0.0], [0.0, 0.0, 1.0, 1.0], [1.0, 1.0, 1.0, 0.0]]
		"O":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"P":
			segs = [[0.0, 0.0, 0.0, 1.0], [0.0, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.16], [0.98, 0.16, 0.98, 0.38],
				[0.98, 0.38, 0.78, 0.54], [0.78, 0.54, 0.0, 0.54]]
		"Q":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0],
				[0.64, 0.72, 1.04, 1.04]]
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
		"W":
			segs = [[0.0, 0.0, 0.22, 1.0], [0.22, 1.0, 0.50, 0.38], [0.50, 0.38, 0.78, 1.0], [0.78, 1.0, 1.0, 0.0]]
		"X":
			segs = [[0.0, 0.0, 1.0, 1.0], [1.0, 0.0, 0.0, 1.0]]
		"Y":
			segs = [[0.0, 0.0, 0.50, 0.52], [1.0, 0.0, 0.50, 0.52], [0.50, 0.52, 0.50, 1.0]]
		"Z":
			segs = [[0.0, 0.0, 1.0, 0.0], [1.0, 0.0, 0.0, 1.0], [0.0, 1.0, 1.0, 1.0]]
		"0":
			segs = [[0.20, 0.0, 0.80, 0.0], [0.80, 0.0, 1.0, 0.20], [1.0, 0.20, 1.0, 0.80], [1.0, 0.80, 0.80, 1.0],
				[0.80, 1.0, 0.20, 1.0], [0.20, 1.0, 0.0, 0.80], [0.0, 0.80, 0.0, 0.20], [0.0, 0.20, 0.20, 0.0]]
		"1":
			segs = [[0.18, 0.22, 0.55, 0.0], [0.55, 0.0, 0.55, 1.0], [0.15, 1.0, 0.92, 1.0]]
		"2":
			segs = [[0.06, 0.22, 0.24, 0.0], [0.24, 0.0, 0.78, 0.0], [0.78, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.38],
				[0.98, 0.38, 0.04, 1.0], [0.04, 1.0, 1.0, 1.0]]
		"3":
			segs = [[0.08, 0.14, 0.26, 0.0], [0.26, 0.0, 0.80, 0.0], [0.80, 0.0, 0.98, 0.18], [0.98, 0.18, 0.98, 0.36],
				[0.98, 0.36, 0.76, 0.48], [0.36, 0.48, 0.78, 0.48], [0.78, 0.48, 1.0, 0.64], [1.0, 0.64, 1.0, 0.84],
				[1.0, 0.84, 0.80, 1.0], [0.80, 1.0, 0.24, 1.0], [0.24, 1.0, 0.06, 0.84]]
		"4":
			segs = [[0.76, 1.0, 0.76, 0.0], [0.76, 0.0, 0.04, 0.68], [0.04, 0.68, 1.0, 0.68]]
		"5":
			segs = [[0.94, 0.0, 0.08, 0.0], [0.08, 0.0, 0.06, 0.44], [0.06, 0.44, 0.78, 0.44], [0.78, 0.44, 0.98, 0.60],
				[0.98, 0.60, 0.98, 0.84], [0.98, 0.84, 0.78, 1.0], [0.78, 1.0, 0.20, 1.0], [0.20, 1.0, 0.04, 0.84]]
		"6":
			segs = [[0.90, 0.12, 0.72, 0.0], [0.72, 0.0, 0.24, 0.0], [0.24, 0.0, 0.04, 0.22], [0.04, 0.22, 0.04, 0.82],
				[0.04, 0.82, 0.24, 1.0], [0.24, 1.0, 0.78, 1.0], [0.78, 1.0, 0.98, 0.82], [0.98, 0.82, 0.98, 0.60],
				[0.98, 0.60, 0.78, 0.46], [0.78, 0.46, 0.04, 0.46]]
		"7":
			segs = [[0.04, 0.0, 0.98, 0.0], [0.98, 0.0, 0.34, 1.0]]
		"8":
			segs = [[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.16], [0.96, 0.16, 0.96, 0.34], [0.96, 0.34, 0.78, 0.48],
				[0.78, 0.48, 0.22, 0.48], [0.22, 0.48, 0.04, 0.34], [0.04, 0.34, 0.04, 0.16], [0.04, 0.16, 0.22, 0.0],
				[0.22, 0.48, 0.02, 0.64], [0.02, 0.64, 0.02, 0.84], [0.02, 0.84, 0.22, 1.0], [0.22, 1.0, 0.78, 1.0],
				[0.78, 1.0, 0.98, 0.84], [0.98, 0.84, 0.98, 0.64], [0.98, 0.64, 0.78, 0.48]]
		"9":
			segs = [[0.96, 0.52, 0.22, 0.52], [0.22, 0.52, 0.02, 0.36], [0.02, 0.36, 0.02, 0.16], [0.02, 0.16, 0.22, 0.0],
				[0.22, 0.0, 0.78, 0.0], [0.78, 0.0, 0.96, 0.18], [0.96, 0.18, 0.96, 0.82], [0.96, 0.82, 0.76, 1.0],
				[0.76, 1.0, 0.16, 1.0]]
		"-":
			segs = [[0.14, 0.50, 0.86, 0.50]]
		"/":
			segs = [[0.88, 0.0, 0.12, 1.0]]
		"(":
			segs = [[0.76, 0.0, 0.32, 0.26], [0.32, 0.26, 0.32, 0.74], [0.32, 0.74, 0.76, 1.0]]
		")":
			segs = [[0.24, 0.0, 0.68, 0.26], [0.68, 0.26, 0.68, 0.74], [0.68, 0.74, 0.24, 1.0]]
	for sg: Array in segs:
		_px_thick_line(
			img,
			x + float(sg[0]) * w, y + float(sg[1]) * h,
			x + float(sg[2]) * w, y + float(sg[3]) * h,
			ht, col
		)
