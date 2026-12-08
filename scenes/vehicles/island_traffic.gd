extends Node3D
class_name IslandTraffic

## Autonomous Military Ground Traffic System for Dao Truong Sa Lon (Metal 60 FPS).
## Runs 3 sleek military vehicles along closed Path3D + PathFollow3D road loops:
##   1. Kamaz 6x6 Cargo Truck: Naval Pier causeway <-> Plaza South <-> Logistics Warehouse
##      <-> Marine Base West Gate <-> Town Boulevard (E-W Spine + N-S Ave + Coastal Promenade).
##   2. Airfield Fuel Tanker Truck: Jet-A1 Fuel Farm (-146,-286) <-> North Apron Corridor
##      <-> Stand 1 (+90,-281) & Stand 2 Shelter West (+120,-284..-292) <-> CASA-212 <-> South Service Road.
##   3. BTR-60PB 8x8 Armored Vehicle: Marine Base 147 Eastern perimeter loop (4 steerable front wheels, 8 spinning).
## Zero dynamic lights (additive volumetric night cones + emissive brake/beacon lenses).
## Smart yield braking for players, NPCs, and CommanderJeep within <10m ahead along forward vector.

signal traffic_horn_honked(world_pos: Vector3, fwd_dir: Vector3, half_width: float, speed_mps: float)

const YIELD_DISTANCE_AHEAD := 10.0
const JEEP_YIELD_AHEAD_MIN := -1.5
const JEEP_YIELD_AHEAD_MAX := 12.5
const JEEP_YIELD_LATERAL_MAX := 3.6
const TRUCK_YIELD_AHEAD_MIN := -2.5
const TRUCK_YIELD_AHEAD_MAX := 14.5
const TRUCK_YIELD_LATERAL_MAX := 4.2
const AIRCRAFT_YIELD_AHEAD_MIN := -3.0
const AIRCRAFT_YIELD_AHEAD_MAX := 18.0
const AIRCRAFT_YIELD_LATERAL_MAX := 11.0
const YIELD_CHECK_INTERVAL := 1.0 / 15.0 # 15 Hz traffic yield checks
const TARGET_CACHE_RETRY_INTERVAL := 1.0
const NPC_YIELD_HORN_DELAY := 1.2
const NPC_HORN_COOLDOWN := 4.8

var _game_state: Node = null
var _audio_mgr: Node = null
var _interior_mgr: Node = null
var _shared_beam_mat: ShaderMaterial = null
var _vehicles: Array[Dictionary] = []
var _yield_targets: Array[Node3D] = []
var _yield_target_is_npc: PackedByteArray = PackedByteArray()
var _yield_target_is_jeep: PackedByteArray = PackedByteArray()
var _last_yield_npc_only: bool = false
var _targets_cached: bool = false
var _target_refresh_timer: float = 0.0
var _target_refresh_retries: int = 0
var _yield_check_accum: float = 0.0
var _anim_t: float = 0.0
var _was_paused: bool = false
var _far_idle_accum: float = 0.0
var _lights_on: bool = false
var _speed_multiplier: float = 1.0


func set_speed_multiplier(mult: float) -> void:
	_speed_multiplier = clampf(mult, 0.5, 2.0)


func _is_cctv_outdoor_live() -> bool:
	var im: Node = _interior_mgr if _interior_mgr != null else InteriorManager
	return (
		im != null
		and im.has_method("is_cctv_outdoor_view_active")
		and bool(im.call("is_cctv_outdoor_view_active"))
	)


func get_active_vehicles_kinematics(out_arr: Array) -> int:
	if not visible:
		return 0
	if InteriorManager != null and InteriorManager.is_inside_interior and not _is_cctv_outdoor_live():
		return 0
	if GameState != null and GameState.cinematic_playing:
		return 0
	var written := 0
	var cap := out_arr.size()
	for i in range(_vehicles.size()):
		if written >= cap:
			break
		var v: Dictionary = _vehicles[i]
		var pf := v.get("pf") as PathFollow3D
		if pf == null or not is_instance_valid(pf) or not pf.visible or not pf.is_inside_tree():
			continue
		var slot_v: Variant = out_arr[written]
		if not (slot_v is Dictionary):
			continue
		var entry := slot_v as Dictionary
		var fwd := -pf.global_transform.basis.z
		fwd.y = 0.0
		var flen_sq := fwd.length_squared()
		if flen_sq > 0.0001:
			fwd /= sqrt(flen_sq)
		else:
			fwd = Vector3(0.0, 0.0, -1.0)
		entry["pos"] = pf.global_position
		entry["fwd"] = fwd
		entry["speed"] = float(v["speed"])
		entry["half_len"] = float(v["half_len"])
		entry["half_width"] = float(v["half_width"])
		written += 1
	return written


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_audio_mgr = get_node_or_null("/root/AudioManager")
	_interior_mgr = get_node_or_null("/root/InteriorManager")
	_build_shared_volumetric_beam_material()
	_spawn_kamaz_6x6()
	_spawn_airfield_fuel_truck()
	_spawn_btr60pb()
	_refresh_yield_targets()
	call_deferred("_refresh_yield_targets")
	_update_night_lights(true)


func _exit_tree() -> void:
	_vehicles.clear()
	_yield_targets.clear()
	_yield_target_is_npc.clear()
	_yield_target_is_jeep.clear()
	_shared_beam_mat = null
	_game_state = null
	_audio_mgr = null
	_interior_mgr = null


func _build_shared_volumetric_beam_material() -> void:
	var beam_shader := Shader.new()
	beam_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(1.0, 0.94, 0.76, 0.24);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.75) * smoothstep(0.0, 0.06, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.45);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	_shared_beam_mat = ShaderMaterial.new()
	_shared_beam_mat.shader = beam_shader


func _spawn_kamaz_6x6() -> void:
	# 100% asphalt obstacle-free loop (0% grass driving, preserves Plot P-D & removes SW grass shortcut):
	# Causeway (14,-26) -> Plaza SE -> Plaza East (56.5,-196) -> East Axis (72.5,-196) -> South Bypass (72.5..139.5,-175.5)
	# -> East Ring (139.5,-192..-230) -> Oil & Gas Blvd (120..44,-230) -> Plaza North Spine -> Town Blvd (-142,-196..-146)
	# -> Coastal Promenade & SW Connector (-92..-52,-145.5) -> Plaza SW -> Causeway!
	var pts: Array[Vector3] = [
		Vector3( 17.5, 2.52, -106.0), # 0:  South Naval Causeway East lane entry
		Vector3( 17.5, 2.52,  -38.0), # 1:  South Naval Causeway East lane South
		Vector3( 14.0, 2.52,  -26.0), # 2:  Causeway turnaround North of Naval Pier
		Vector3( 10.5, 2.52,  -38.0), # 3:  South Naval Causeway West lane North
		Vector3( 10.5, 2.52, -108.0), # 4:  Causeway -> Plaza South
		Vector3( 28.0, 2.52, -118.0), # 5:  Plaza SE approach
		Vector3( 54.2, 2.52, -121.0), # 6:  Plaza SE corner (strictly inside Plaza X<=57, clears East curbs X=57.1!)
		Vector3( 55.3, 2.52, -148.0), # 7:  Plaza East South (clears East lamps X=53.5 & curbs X=57.1)
		Vector3( 55.3, 2.52, -182.0), # 8:  Plaza East straight North
		Vector3( 55.3, 2.52, -196.0), # 9:  East Plaza -> East Axis junction
		Vector3( 72.5, 2.48, -196.0), # 10: East Axis -> South Bypass NW corner
		Vector3( 72.5, 2.48, -175.5), # 11: South Bypass SW corner (preserves green Plot P-D)
		Vector3(106.0, 2.48, -175.5), # 12: South Bypass mid-straight
		Vector3(139.5, 2.48, -175.5), # 13: South Bypass SE corner -> East Ring
		Vector3(139.5, 2.48, -192.0), # 14: Stop near Marine Base 147 West Gate (149.4, -192)
		Vector3(139.5, 2.48, -210.0), # 15: East Ring North (Oil & Gas HQ <-> Brigade 147)
		Vector3(139.5, 2.48, -230.0), # 16: East Ring NE corner -> Oil & Gas Blvd
		Vector3(120.0, 2.48, -230.0), # 17: Oil & Gas & Aviation Blvd (Oil & Gas HQ North Gate)
		Vector3( 76.0, 2.48, -230.0), # 18: Oil & Gas & Aviation Blvd (Air Terminal P6 junction)
		Vector3( 44.0, 2.52, -230.0), # 19: Plaza NE North corridor
		Vector3( 28.0, 2.52, -220.0), # 20: Plaza North curve
		Vector3( 24.0, 2.52, -196.0), # 21: Plaza North Spine
		Vector3(-18.0, 2.52, -196.0), # 22: Plaza Center-West Spine
		Vector3(-78.0, 2.48, -196.0), # 23: West Spine (Market)
		Vector3(-142.0, 2.48, -196.0), # 24: Town Main Crossroads
		Vector3(-142.0, 2.48, -168.0), # 25: Town N-S Boulevard past Medical Clinic
		Vector3(-142.0, 2.48, -146.0), # 26: Coastal Promenade East corner
		Vector3( -92.0, 2.48, -145.5), # 27: Coastal Promenade
		Vector3( -64.0, 2.48, -145.5), # 28: SW Coastal Promenade -> Plaza SW connector
		Vector3( -52.0, 2.52, -145.5), # 29: SW Plaza entry (no grass shortcut)
		Vector3( -24.0, 2.52, -116.0), # 30: Plaza SW
		Vector3(  12.0, 2.52, -112.0), # 31: Plaza South -> closes cleanly to 0
	]
	_create_autonomous_vehicle({
		"name": "Kamaz6x6Cargo",
		"glb": "res://assets/models/Kamaz6x6.glb",
		"body_base_y": 0.0225,
		"points": pts,
		"cruise_speed": 6.4,
		"wheel_radius": 0.56,
		"half_len": 3.9,
		"half_width": 1.30,
		"collider_size": Vector3(2.48, 2.85, 7.65),
		"collider_y": 1.62,
		"headlight_offsets": [Vector3(-0.86, 0.99, -3.93), Vector3(0.86, 0.99, -3.93)],
		"brakelight_offsets": [Vector3(-0.91, 1.02, 3.80), Vector3(0.91, 1.02, 3.80)],
		"beam_len": 15.0,
		"steer_wheels": {"Wheel_FL_0": 1.0, "Wheel_FR_0": 1.0},
		"all_wheels": ["Wheel_FL_0", "Wheel_FR_0", "Wheel_ML_1", "Wheel_MR_1", "Wheel_RL_2", "Wheel_RR_2"],
		"fallback_color": Color(0.20, 0.27, 0.14),
		"fallback_wheel_z": [-2.35, 0.95, 2.35],
		"fallback_wheel_x": 1.08,
		"start_ratio": 0.08,
		"pause_point_idx": 14,
		"pause_duration": 2.4,
		"has_amber_beacon": false,
	})


func _spawn_airfield_fuel_truck() -> void:
	# V6.2.1 Expanded Airfield Refueling Loop (OBB-verified >=2.5m clearance from ALL buildings & GSE!):
	# Jet-A1 Fuel Farm East Loading Bay (-146,-286, 3.0s stop) -> North Apron Corridor (Z=-307.2)
	# -> Stand 1 (+90,2.585,-281) -> Stand 2 Shelter West Apron (+120.2,-284..-292) turnaround
	# -> Return West along Z=-281.0 (clearing Air Terminal -275, BaggageTrain -277, Stairs/Loader -285)
	# -> North of ATC (-284) -> CASA-212 Apron Stand (+20,-278.5) -> South Service Road (Z=-261.5)
	# -> Mid-Apron Corridor (Z=-285.5) -> Jet-A1 Loading Bay!
	var pts: Array[Vector3] = [
		Vector3(-146.0, 2.52,  -286.0), # 0: Jet-A1 Fuel Farm East loading bay (3.0s refuel stop!)
		Vector3(-146.0, 2.52,  -302.5), # 1: Straight North along Jet-A1 lane (East of gantry X=-150.1)
		Vector3(-141.5, 2.52,  -307.2), # 2: Smooth NW turn onto North Apron Service Corridor
		Vector3(-100.0, 2.52,  -307.2), # 3: North corridor clearing UAV-02..04 pads (-300) & Runway lights (-312.8)
		Vector3( -56.5, 2.52,  -307.2), # 4: West Taxiway approach (West of X=-54)
		Vector3( -52.5, 2.57,  -307.2), # 5: West Taxiway West crossing (X in [-54..-38], Y=2.570)
		Vector3( -39.5, 2.57,  -307.2), # 6: West Taxiway East crossing (X in [-54..-38], Y=2.570)
		Vector3( -36.0, 2.52,  -307.2), # 7: North corridor West of Hangar & South of West Stop Bar (-311.25)
		Vector3(  20.0, 2.52,  -307.2), # 8: North of CASA-212 Stand (-304)
		Vector3(  51.0, 2.57,  -306.6), # 9: East Taxiway apron entry (South of East Stop Bar -311.25)
		Vector3(  59.5, 2.585, -296.0), # 10: Sweep South between ATC (51.7) & Stand 1 (73.0), clearing Windsock (66,-310.5)
		Vector3(  63.0, 2.585, -281.0), # 11: Enter East Heavy Apron Service Corridor (Z=-281.0)
		Vector3(  90.0, 2.585, -281.0), # 12: Stand 1 Refueling Pass
		Vector3( 114.5, 2.585, -281.0), # 13: Clear Stand 1 SE & BaggageTrain (X[96.7..105], Z[-277..-275.4])
		Vector3( 120.2, 2.585, -284.2), # 14: Stand 2 Refueling Pass (5.8m West of Stand 2 Shelter wall X=126)
		Vector3( 120.2, 2.585, -292.0), # 15: Stand 2 Shelter West Apron
		Vector3( 116.5, 2.585, -295.8), # 16: Wide turnaround apex midway between Stand 1 (107) & Stand 2 (126)
		Vector3( 113.0, 2.585, -292.0), # 17: Turnaround West leg (clears Stand 1 Cargo Loader X<=107.2)
		Vector3( 112.8, 2.585, -283.5), # 18: Smooth exit out of Stand 2 turnaround
		Vector3( 108.5, 2.585, -281.0), # 19: Rejoin Z=-281.0 corridor before BaggageTrain
		Vector3(  90.0, 2.585, -281.0), # 20: Return West along Z=-281.0 (4m clear of BaggageTrain & Stairs/Loader)
		Vector3(  61.5, 2.585, -281.2), # 21: Clear Air Terminal North facade (Z=-275.0)
		Vector3(  53.0, 2.585, -284.0), # 22: Clear ATC Tower North wall (Z=-279.7) by 4.3m
		Vector3(  36.0, 2.52,  -283.5), # 23: Open corridor between CASA-212 (27) & ATC (40.3)
		Vector3(  31.5, 2.52,  -278.5), # 24: Smooth turn West South of CASA-212 (-284)
		Vector3(  20.0, 2.52,  -278.5), # 25: CASA-212 Refueling Apron Stand
		Vector3(  16.5, 2.52,  -273.0), # 26: Turn South clearing CASA-212 & Guardhouse (31)
		Vector3(  16.5, 2.52,  -261.5), # 27: South Service Road West of Main Gate barriers (-255.2)
		Vector3( -35.8, 2.52,  -261.5), # 28: South of Hangar (-266) & East of GSE Park P4a (-42)
		Vector3( -37.2, 2.52,  -266.0), # 29: Turn North centered between GSE Park P4a (-42) & Hangar (-29.8)
		Vector3( -37.2, 2.585, -285.5), # 30: Mid-apron corridor entry
		Vector3(-100.0, 2.52,  -285.5), # 31: Mid-apron corridor between UAV Hangar (-279.4) & Parked UAVs (-292)
		Vector3(-138.0, 2.52,  -284.5), # 32: Approach Jet-A1 East loading lane
		Vector3(-144.8, 2.52,  -282.5), # 33: Wide arc clearing Jet-A1 gantry (-150.1) & UAV Barracks (-276.5)
		Vector3(-146.0, 2.52,  -284.5), # 34: Aligned straight North into Jet-A1 loading bay (-146, -286)
	]
	_create_autonomous_vehicle({
		"name": "AirfieldFuelTanker",
		"glb": "res://assets/models/FuelTruck.glb",
		"body_base_y": 0.0222,
		"points": pts,
		"cruise_speed": 5.2,
		"wheel_radius": 0.52,
		"half_len": 3.8,
		"half_width": 1.26,
		"collider_size": Vector3(2.40, 2.70, 7.50),
		"collider_y": 1.52,
		"headlight_offsets": [Vector3(-0.82, 0.94, -3.85), Vector3(0.82, 0.94, -3.85)],
		"brakelight_offsets": [Vector3(-0.88, 0.84, 3.88), Vector3(0.88, 0.84, 3.88)],
		"beam_len": 14.0,
		"steer_wheels": {"Wheel_FL_0": 1.0, "Wheel_FR_0": 1.0},
		"all_wheels": ["Wheel_FL_0", "Wheel_FR_0", "Wheel_ML_1", "Wheel_MR_1", "Wheel_RL_2", "Wheel_RR_2"],
		"fallback_color": Color(0.88, 0.68, 0.12),
		"fallback_wheel_z": [-2.30, 0.90, 2.20],
		"fallback_wheel_x": 1.04,
		"start_ratio": 0.24,
		"pause_point_idx": 0,
		"pause_duration": 3.0,
		"has_amber_beacon": true,
	})


func _spawn_btr60pb() -> void:
	# Marine Base 147 Eastern Perimeter Patrol Loop (cleanly inside fence x[148,246], z[-245.5,-150.5],
	# clearing Barracks (196,-228), Obstacle Course (184,-184), Armored Garage (226,-186))!
	var pts: Array[Vector3] = [
		Vector3(156.0, 2.48, -162.0),
		Vector3(156.0, 2.48, -192.0), # Visible right through Marine Base West Gate (149.4,-192)
		Vector3(156.0, 2.48, -236.0),
		Vector3(164.0, 2.48, -241.0),
		Vector3(234.0, 2.48, -241.0),
		Vector3(241.0, 2.48, -234.0),
		Vector3(241.0, 2.48, -164.0),
		Vector3(233.0, 2.48, -157.0),
		Vector3(164.0, 2.48, -157.0),
	]
	_create_autonomous_vehicle({
		"name": "BTR60PBPatrol",
		"glb": "res://assets/models/BTR60PB.glb",
		"body_base_y": 0.0222,
		"points": pts,
		"cruise_speed": 6.0,
		"wheel_radius": 0.52,
		"half_len": 3.8,
		"half_width": 1.44,
		"collider_size": Vector3(2.80, 2.15, 7.45),
		"collider_y": 1.25,
		"headlight_offsets": [Vector3(-0.90, 1.38, -3.08), Vector3(0.90, 1.38, -3.08)],
		"brakelight_offsets": [Vector3(-0.86, 1.26, 3.74), Vector3(0.86, 1.26, 3.74)],
		"beam_len": 16.0,
		"steer_wheels": {
			"Wheel_FL_0": 1.0,
			"Wheel_FR_0": 1.0,
			"Wheel_FL_1": 0.62,
			"Wheel_FR_1": 0.62,
		},
		"all_wheels": [
			"Wheel_FL_0", "Wheel_FR_0",
			"Wheel_FL_1", "Wheel_FR_1",
			"Wheel_RL_2", "Wheel_RR_2",
			"Wheel_RL_3", "Wheel_RR_3",
		],
		"fallback_color": Color(0.17, 0.24, 0.16),
		"fallback_wheel_z": [-2.15, -0.72, 0.78, 2.18],
		"fallback_wheel_x": 1.18,
		"start_ratio": 0.15,
		"pause_point_idx": -1,
		"pause_duration": 0.0,
		"has_amber_beacon": false,
	})


func _build_smooth_closed_curve(points: Array[Vector3]) -> Curve3D:
	var curve := Curve3D.new()
	curve.bake_interval = 0.65
	var n := points.size()
	for i in range(n):
		var prev_p := points[(i - 1 + n) % n]
		var curr_p := points[i]
		var next_p := points[(i + 1) % n]
		var d_prev := curr_p.distance_to(prev_p)
		var d_next := next_p.distance_to(curr_p)
		var tangent := (next_p - prev_p).normalized()
		# Clamp handles smoothly so tight road corners never overshoot into buildings/curbs
		var in_len := minf(d_prev * 0.28, 4.2)
		var out_len := minf(d_next * 0.28, 4.2)
		curve.add_point(curr_p, -tangent * in_len, tangent * out_len)
	# Close loop smoothly back to point 0
	var p0 := points[0]
	var prev0 := points[n - 1]
	var next0 := points[1]
	var tan0 := (next0 - prev0).normalized()
	curve.add_point(p0, -tan0 * minf(p0.distance_to(prev0) * 0.28, 4.2), Vector3.ZERO)
	return curve


func _create_autonomous_vehicle(cfg: Dictionary) -> void:
	var vname: String = cfg["name"]
	var pts: Array[Vector3] = cfg["points"]
	var curve := _build_smooth_closed_curve(pts)

	var path := Path3D.new()
	path.name = vname + "Path"
	path.curve = curve
	add_child(path)

	var pf := PathFollow3D.new()
	pf.name = vname + "Follow"
	pf.loop = true
	pf.cubic_interp = true
	pf.rotation_mode = PathFollow3D.ROTATION_ORIENTED
	pf.tilt_enabled = false
	path.add_child(pf)

	var path_len := maxf(curve.get_baked_length(), 1.0)
	pf.progress = path_len * float(cfg["start_ratio"])

	# Lightweight moving RVO avoidance obstacle so walking NPCs naturally steer around traffic
	var nav_obs := NavigationObstacle3D.new()
	nav_obs.name = "TrafficNavObstacle"
	nav_obs.avoidance_enabled = true
	nav_obs.affect_navigation_mesh = false
	nav_obs.radius = maxf(float(cfg["half_width"]) + 0.6, 1.8)
	nav_obs.height = 2.6
	pf.add_child(nav_obs)

	var body_pivot := Node3D.new()
	body_pivot.name = "BodyPivot"
	pf.add_child(body_pivot)

	# Solid moving collision hull (Player & CommanderJeep collide cleanly against traffic)
	var solid := AnimatableBody3D.new()
	solid.name = "SolidHull"
	solid.sync_to_physics = false
	solid.collision_layer = 1
	solid.collision_mask = 0
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = cfg["collider_size"]
	col.shape = box
	col.position = Vector3(0.0, float(cfg["collider_y"]), 0.0)
	solid.add_child(col)
	body_pivot.add_child(solid)

	var spin_wheels: Array[Node3D] = []
	var steer_pivots: Array[Node3D] = []
	var steer_scales: PackedFloat32Array = PackedFloat32Array()

	# Load Blender PBR GLB model (or crisp fallback if not yet imported)
	var loaded := false
	var glb_path: String = cfg["glb"]
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = vname + "Model"
				body_pivot.add_child(inst)
				_apply_lod_and_shadows(inst)
				_rig_vehicle_wheels(inst, cfg, spin_wheels, steer_pivots, steer_scales)
				loaded = true

	if not loaded:
		_build_fallback_vehicle_visuals(body_pivot, cfg, spin_wheels, steer_pivots, steer_scales)

	var body_base_y: float = float(cfg.get("body_base_y", 0.0)) if loaded else 0.0
	body_pivot.position.y = body_base_y

	# Volumetric Night Headlights + Emissive Brake Lights (0 dynamic lights!)
	var headlight_beams := Node3D.new()
	headlight_beams.name = "NightHeadlightBeams"
	body_pivot.add_child(headlight_beams)

	var hl_lens_mat := StandardMaterial3D.new()
	hl_lens_mat.albedo_color = Color(1.0, 0.98, 0.88)
	hl_lens_mat.emission_enabled = true
	hl_lens_mat.emission = Color(1.0, 0.95, 0.78)
	hl_lens_mat.emission_energy_multiplier = 0.25

	var beam_len: float = float(cfg["beam_len"])
	var hl_offsets: Array = cfg["headlight_offsets"]
	for off_v in hl_offsets:
		var off: Vector3 = off_v
		# Emissive lens plate
		var lm := BoxMesh.new()
		lm.size = Vector3(0.24, 0.14, 0.025)
		lm.material = hl_lens_mat
		var lmi := MeshInstance3D.new()
		lmi.mesh = lm
		lmi.position = off
		lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body_pivot.add_child(lmi)

		# Additive volumetric cone pointing forward along -Z angling gently downward
		var cone := CylinderMesh.new()
		cone.top_radius = 0.12
		cone.bottom_radius = 2.30
		cone.height = beam_len
		cone.radial_segments = 12
		cone.rings = 2
		cone.cap_top = false
		cone.cap_bottom = false
		cone.material = _shared_beam_mat
		var cmi := MeshInstance3D.new()
		cmi.mesh = cone
		cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cmi.position = Vector3(off.x, off.y - beam_len * 0.022, off.z - beam_len * 0.5)
		cmi.rotation.x = PI * 0.5 - 0.045
		headlight_beams.add_child(cmi)

	var brake_mat := StandardMaterial3D.new()
	brake_mat.albedo_color = Color(0.84, 0.08, 0.06)
	brake_mat.emission_enabled = true
	brake_mat.emission = Color(1.0, 0.12, 0.08)
	brake_mat.emission_energy_multiplier = 0.25

	var bl_offsets: Array = cfg["brakelight_offsets"]
	for boff_v in bl_offsets:
		var boff: Vector3 = boff_v
		var bm := BoxMesh.new()
		bm.size = Vector3(0.28, 0.12, 0.03)
		bm.material = brake_mat
		var bmi := MeshInstance3D.new()
		bmi.mesh = bm
		bmi.position = boff
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body_pivot.add_child(bmi)

	var beacon_mat: StandardMaterial3D = null
	if bool(cfg["has_amber_beacon"]):
		beacon_mat = StandardMaterial3D.new()
		beacon_mat.albedo_color = Color(1.0, 0.65, 0.10)
		beacon_mat.emission_enabled = true
		beacon_mat.emission = Color(1.0, 0.62, 0.08)
		beacon_mat.emission_energy_multiplier = 2.4
		for sx in [-0.42, 0.42]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.10
			cyl.bottom_radius = 0.12
			cyl.height = 0.18
			cyl.radial_segments = 10
			cyl.material = beacon_mat
			var bcm := MeshInstance3D.new()
			bcm.mesh = cyl
			bcm.position = Vector3(sx, 2.82, -2.86)
			bcm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			body_pivot.add_child(bcm)

	# Compute exact curve progress for optional logistics/refueling pause stop
	var pause_progress := -1.0
	var pause_idx: int = int(cfg["pause_point_idx"])
	if pause_idx >= 0 and pause_idx < pts.size():
		pause_progress = curve.get_closest_offset(pts[pause_idx])

	var initial_fwd := -pf.global_transform.basis.z
	var init_yaw := atan2(initial_fwd.x, initial_fwd.z)

	_vehicles.append({
		"name": vname,
		"pf": pf,
		"nav_obstacle": nav_obs,
		"body_pivot": body_pivot,
		"body_base_y": body_base_y,
		"path_len": path_len,
		"cruise_speed": float(cfg["cruise_speed"]),
		"speed": float(cfg["cruise_speed"]),
		"wheel_radius": float(cfg["wheel_radius"]),
		"half_len": float(cfg["half_len"]),
		"half_width": float(cfg["half_width"]),
		"spin_wheels": spin_wheels,
		"steer_pivots": steer_pivots,
		"steer_scales": steer_scales,
		"headlight_beams": headlight_beams,
		"hl_lens_mat": hl_lens_mat,
		"brake_mat": brake_mat,
		"beacon_mat": beacon_mat,
		"prev_yaw": init_yaw,
		"steer_angle": 0.0,
		"pitch_angle": 0.0,
		"pause_progress": pause_progress,
		"pause_duration": float(cfg["pause_duration"]),
		"pause_timer": 0.0,
		"pause_cooldown": 0.0,
		"yielding": false,
		"npc_blocked": false,
		"npc_yield_timer": 0.0,
		"npc_horn_cd": 0.0,
		"phase_offset": float(_vehicles.size()) * 2.1,
	})


func _rig_vehicle_wheels(
	model_root: Node3D,
	cfg: Dictionary,
	spin_wheels: Array[Node3D],
	steer_pivots: Array[Node3D],
	steer_scales: PackedFloat32Array
) -> void:
	var steer_map: Dictionary = cfg["steer_wheels"]
	var all_names: Array = cfg["all_wheels"]
	for wn_v in all_names:
		var wn: String = wn_v
		var w_node := model_root.find_child(wn, true, false) as Node3D
		if w_node == null:
			continue
		if steer_map.has(wn):
			# Wrap steerable wheel in a pivot at hub center so Y-steering & X-rolling stay clean
			var parent_node := w_node.get_parent()
			var pivot := Node3D.new()
			pivot.name = wn + "_SteerPivot"
			pivot.position = w_node.position
			parent_node.add_child(pivot)
			parent_node.remove_child(w_node)
			w_node.position = Vector3.ZERO
			pivot.add_child(w_node)
			steer_pivots.append(pivot)
			steer_scales.append(float(steer_map[wn]))
		spin_wheels.append(w_node)


func _build_fallback_vehicle_visuals(
	parent: Node3D,
	cfg: Dictionary,
	spin_wheels: Array[Node3D],
	steer_pivots: Array[Node3D],
	steer_scales: PackedFloat32Array
) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cfg["fallback_color"]
	mat.roughness = 0.62
	mat.metallic = 0.16

	var csize: Vector3 = cfg["collider_size"]
	WorldBuilderUtils.add_box(parent, Vector3(0.0, float(cfg["collider_y"]), 0.0), csize * Vector3(0.95, 0.80, 0.96), mat, false, true)

	var w_rad: float = float(cfg["wheel_radius"])
	var w_x: float = float(cfg["fallback_wheel_x"])
	var w_zs: Array = cfg["fallback_wheel_z"]
	var steer_count := 2 if w_zs.size() == 4 else 1

	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = w_rad
	tire_mesh.bottom_radius = w_rad
	tire_mesh.height = 0.34
	tire_mesh.radial_segments = 14
	tire_mesh.material = WorldBuilderUtils.get_mat("rubber_black")

	for ai in range(w_zs.size()):
		var wz: float = float(w_zs[ai])
		for sx in [-w_x, w_x]:
			var holder := Node3D.new()
			holder.position = Vector3(sx, w_rad, wz)
			parent.add_child(holder)

			var spinner := Node3D.new()
			holder.add_child(spinner)
			var wmi := MeshInstance3D.new()
			wmi.mesh = tire_mesh
			wmi.rotation.z = PI * 0.5
			spinner.add_child(wmi)

			spin_wheels.append(spinner)
			if ai < steer_count:
				steer_pivots.append(holder)
				steer_scales.append(1.0 if ai == 0 else 0.62)


func _apply_lod_and_shadows(root_node: Node) -> void:
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var is_major := mi.mesh != null and mi.get_aabb().size.length() >= 3.0
			mi.cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				if is_major
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)
			mi.visibility_range_end = 260.0 if is_major else 145.0
			mi.visibility_range_end_margin = 35.0
			mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for c in n.get_children():
			stack.push_back(c)


func register_yield_vehicle(veh: Node3D) -> void:
	if veh == null or not is_instance_valid(veh):
		return
	var tier := _classify_vehicle_yield_tier(veh)
	for i in range(_yield_targets.size()):
		if _yield_targets[i] == veh:
			if i < _yield_target_is_jeep.size():
				_yield_target_is_jeep[i] = maxi(_yield_target_is_jeep[i], tier)
			return
	_yield_targets.append(veh)
	_yield_target_is_npc.append(0)
	_yield_target_is_jeep.append(tier)


func _classify_vehicle_yield_tier(n3: Node3D) -> int:
	if n3 == null:
		return 0
	if n3.is_in_group("airfield_aircraft") or n3.has_method("get_aircraft_world_pos"):
		return 3
	if n3 is KamAZ65224 or n3.name == "KamAZ65224" or n3.name.contains("KamAZ") or n3.name.contains("Kamaz"):
		return 2
	if n3 is VehicleBody3D or n3 is CommanderJeep or n3.name == "CommanderJeep":
		return 1
	return 0


func _refresh_yield_targets() -> void:
	_yield_targets.clear()
	_yield_target_is_npc.clear()
	_yield_target_is_jeep.clear()
	var tree := get_tree()
	if tree == null:
		return

	var has_player := false
	var has_jeep := false
	var has_kamaz := false
	var npc_count := 0
	var aircraft_count := 0
	for grp: String in ["player", "island_npcs", "interactable_vehicles", "airfield_aircraft"]:
		var is_npc_grp: bool = (grp == "island_npcs")
		var is_aircraft_grp: bool = (grp == "airfield_aircraft")
		var nodes := tree.get_nodes_in_group(grp)
		for n in nodes:
			if n is Node3D and is_instance_valid(n):
				var n3 := n as Node3D
				if _yield_targets.has(n3):
					continue
				var veh_tier := 3 if is_aircraft_grp else _classify_vehicle_yield_tier(n3)
				if grp == "player":
					has_player = true
				elif is_npc_grp:
					npc_count += 1
				if veh_tier == 3:
					aircraft_count += 1
				elif veh_tier == 2:
					has_kamaz = true
				elif veh_tier == 1:
					has_jeep = true
				_yield_targets.append(n3)
				_yield_target_is_npc.append(1 if is_npc_grp else 0)
				_yield_target_is_jeep.append(veh_tier)

	# Fallback scan on current scene root for Player and ALL VehicleBody3D vehicles (Jeep, KamAZ-65224, etc.)
	var root_node := tree.current_scene
	if root_node != null:
		if not has_player:
			var p := root_node.get_node_or_null("Player") as Node3D
			if p != null and is_instance_valid(p) and not _yield_targets.has(p):
				has_player = true
				_yield_targets.append(p)
				_yield_target_is_npc.append(0)
				_yield_target_is_jeep.append(0)
		for child in root_node.get_children():
			if child is VehicleBody3D and is_instance_valid(child):
				var v3 := child as Node3D
				var v_tier := _classify_vehicle_yield_tier(v3)
				if v_tier == 2:
					has_kamaz = true
				elif v_tier == 1:
					has_jeep = true
				if not _yield_targets.has(v3):
					_yield_targets.append(v3)
					_yield_target_is_npc.append(0)
					_yield_target_is_jeep.append(v_tier)
		if not has_jeep:
			var j := root_node.get_node_or_null("CommanderJeep") as Node3D
			if j != null and is_instance_valid(j) and not _yield_targets.has(j):
				has_jeep = true
				_yield_targets.append(j)
				_yield_target_is_npc.append(0)
				_yield_target_is_jeep.append(1)
		if not has_kamaz:
			var k := root_node.get_node_or_null("KamAZ65224") as Node3D
			if k != null and is_instance_valid(k) and not _yield_targets.has(k):
				has_kamaz = true
				_yield_targets.append(k)
				_yield_target_is_npc.append(0)
				_yield_target_is_jeep.append(2)

	if has_player and has_jeep and npc_count > 0:
		if (has_kamaz and aircraft_count > 0) or _target_refresh_retries >= 6:
			_targets_cached = true
		else:
			_target_refresh_retries += 1


func _should_yield_ahead(pf: PathFollow3D, half_len: float, half_width: float) -> bool:
	_last_yield_npc_only = false
	var v_pos := pf.global_position
	var fwd := -pf.global_transform.basis.z
	fwd.y = 0.0
	var fwd_len_sq := fwd.length_squared()
	if fwd_len_sq < 0.0001:
		return false
	fwd /= sqrt(fwd_len_sq)
	var right := Vector3(-fwd.z, 0.0, fwd.x)

	var corridor_half_w := half_width + 1.85
	var jeep_corridor_half_w := maxf(corridor_half_w, JEEP_YIELD_LATERAL_MAX)
	var truck_corridor_half_w := maxf(corridor_half_w, TRUCK_YIELD_LATERAL_MAX)
	var hit_npc := false
	var hit_other := false
	var is_npc_size := _yield_target_is_npc.size()
	var is_jeep_size := _yield_target_is_jeep.size()
	for i in range(_yield_targets.size()):
		var target := _yield_targets[i]
		if target == null or not is_instance_valid(target):
			continue
		var veh_tier := int(_yield_target_is_jeep[i]) if i < is_jeep_size else 0
		if veh_tier == 3:
			# Yield cleanly to every parked or taxiing airfield aircraft (CASA-212, C-295M, C-295 AEW&C)
			var apos: Vector3 = target.call("get_aircraft_world_pos") as Vector3 if target.has_method("get_aircraft_world_pos") else target.global_position
			if not apos.is_finite():
				continue
			var adiff := apos - v_pos
			if absf(adiff.y) > 5.0:
				continue
			adiff.y = 0.0
			var a_ahead := adiff.dot(fwd)
			var a_bumper := a_ahead - half_len
			if a_bumper >= AIRCRAFT_YIELD_AHEAD_MIN and a_bumper <= AIRCRAFT_YIELD_AHEAD_MAX:
				var a_lat := absf(adiff.dot(right))
				if a_lat <= AIRCRAFT_YIELD_LATERAL_MAX:
					hit_other = true
					break
			continue
		if veh_tier > 0:
			# Always yield to all VehicleBody3D nodes (CommanderJeep & KamAZ65224) even if hidden during interior visit!
			var jpos := target.global_position
			if not jpos.is_finite():
				continue
			var jdiff := jpos - v_pos
			if absf(jdiff.y) > 4.5:
				continue
			jdiff.y = 0.0
			var j_ahead := jdiff.dot(fwd)
			var j_bumper := j_ahead - half_len
			var ahead_min := TRUCK_YIELD_AHEAD_MIN if veh_tier == 2 else JEEP_YIELD_AHEAD_MIN
			var ahead_max := TRUCK_YIELD_AHEAD_MAX if veh_tier == 2 else JEEP_YIELD_AHEAD_MAX
			var lat_max := truck_corridor_half_w if veh_tier == 2 else jeep_corridor_half_w
			if j_bumper >= ahead_min and j_bumper <= ahead_max:
				var j_lat := absf(jdiff.dot(right))
				if j_lat <= lat_max:
					hit_other = true
					break
			continue

		if not target.visible:
			continue
		if target.has_method("is_physically_outdoors") and not bool(target.call("is_physically_outdoors")):
			continue
		var diff := target.global_position - v_pos
		if absf(diff.y) > 3.5:
			continue
		diff.y = 0.0
		var ahead_dist := diff.dot(fwd)
		var bumper_dist := ahead_dist - half_len
		if bumper_dist > -0.8 and bumper_dist < YIELD_DISTANCE_AHEAD:
			var lat_dist := absf(diff.dot(right))
			if lat_dist < corridor_half_w:
				if i < is_npc_size and _yield_target_is_npc[i] == 1:
					hit_npc = true
				else:
					hit_other = true
					break
	if hit_other:
		return true
	if hit_npc:
		_last_yield_npc_only = true
		return true
	return false


func _play_subtle_traffic_horn(world_pos: Vector3) -> void:
	if _game_state != null and (bool(_game_state.get("cinematic_playing")) or bool(_game_state.get("title_screen_open"))):
		return
	# Keep road vehicle horns muted indoors (including during HQ CCTV live monitoring!)
	if _interior_mgr != null and bool(_interior_mgr.get("is_inside_interior")):
		if not (_interior_mgr.has_method("is_external_uav_pilot_view_active") and bool(_interior_mgr.call("is_external_uav_pilot_view_active"))):
			return
	var vp := get_viewport()
	var cam := vp.get_camera_3d() if vp != null else null
	if cam != null and is_instance_valid(cam):
		if cam.global_position.distance_squared_to(world_pos) > 58.0 * 58.0:
			return
	if _audio_mgr != null and _audio_mgr.has_method("play_jeep_horn"):
		_audio_mgr.call("play_jeep_horn")


func _update_night_lights(force_update: bool) -> void:
	var want_lights := false
	if _game_state != null:
		var nf: float = float(_game_state.get("night_factor"))
		var sf: float = float(_game_state.get("storm_factor"))
		want_lights = (nf > 0.35 or sf > 0.45)

	if want_lights != _lights_on or force_update:
		_lights_on = want_lights
		for i in range(_vehicles.size()):
			var v := _vehicles[i]
			var beams: Node3D = v["headlight_beams"]
			if beams != null:
				beams.visible = _lights_on
			var hl_mat: StandardMaterial3D = v["hl_lens_mat"]
			if hl_mat != null:
				hl_mat.emission_energy_multiplier = 4.0 if _lights_on else 0.22


func _zero_traffic_obstacle_velocities() -> void:
	for i in range(_vehicles.size()):
		var nav_obs := _vehicles[i]["nav_obstacle"] as NavigationObstacle3D
		if nav_obs != null and is_instance_valid(nav_obs) and nav_obs.velocity != Vector3.ZERO:
			nav_obs.velocity = Vector3.ZERO


func _process(delta: float) -> void:
	if delta <= 0.00001:
		return
	var cctv_live := _is_cctv_outdoor_live()
	var paused := (
		not visible
		or (InteriorManager != null and InteriorManager.is_inside_interior and not cctv_live)
		or (GameState != null and GameState.cinematic_playing)
	)
	if paused:
		if not _was_paused:
			_was_paused = true
			_zero_traffic_obstacle_velocities()
		return
	_was_paused = false
	if not cctv_live:
		var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
		if cam != null and is_instance_valid(cam):
			var d_sq := cam.global_position.distance_squared_to(Vector3(0.0, 2.5, -200.0))
			if d_sq > 1200.0 * 1200.0:
				_far_idle_accum += delta
				if _far_idle_accum < 0.35:
					return
				delta = minf(_far_idle_accum, 0.35)
				_far_idle_accum = 0.0
			else:
				_far_idle_accum = 0.0
	else:
		_far_idle_accum = 0.0
	_anim_t += delta
	if not _targets_cached:
		_target_refresh_timer += delta
		if _target_refresh_timer >= TARGET_CACHE_RETRY_INTERVAL:
			_target_refresh_timer = 0.0
			_refresh_yield_targets()

	_yield_check_accum += delta
	var run_yield_check := false
	if _yield_check_accum >= YIELD_CHECK_INTERVAL:
		_yield_check_accum = 0.0
		run_yield_check = true

	_update_night_lights(false)

	for i in range(_vehicles.size()):
		var v := _vehicles[i]
		var pf: PathFollow3D = v["pf"]
		var body_pivot: Node3D = v["body_pivot"]
		var cruise_speed: float = v["cruise_speed"]
		var cur_speed: float = v["speed"]
		var half_len: float = v["half_len"]
		var half_width: float = v["half_width"]
		var path_len: float = v["path_len"]

		# Periodic logistics / refueling stop handling
		var pause_timer: float = v["pause_timer"]
		var pause_cooldown: float = maxf(float(v["pause_cooldown"]) - delta, 0.0)
		var pause_prog: float = v["pause_progress"]
		if pause_timer > 0.0:
			pause_timer = maxf(pause_timer - delta, 0.0)
		elif pause_prog >= 0.0 and pause_cooldown <= 0.0:
			var raw_stop_d := absf(pf.progress - pause_prog)
			var dist_to_stop := minf(raw_stop_d, path_len - raw_stop_d)
			if dist_to_stop < 1.2:
				pause_timer = float(v["pause_duration"])
				pause_cooldown = 28.0
		v["pause_timer"] = pause_timer
		v["pause_cooldown"] = pause_cooldown

		# Smart yield check for player / NPCs / CommanderJeep within <10m ahead (15 Hz)
		if run_yield_check:
			v["yielding"] = _should_yield_ahead(pf, half_len, half_width)
			v["npc_blocked"] = _last_yield_npc_only
		var yielding: bool = bool(v["yielding"])
		var npc_blocked: bool = bool(v["npc_blocked"])
		var want_stop := yielding or (pause_timer > 0.0)

		# Track outdoor-NPC road-block wait timer -> gentle horn after > 1.2s (cooldown >= 4.5s)
		var npc_horn_cd: float = maxf(float(v["npc_horn_cd"]) - delta, 0.0)
		var npc_yield_timer: float = float(v["npc_yield_timer"])
		if yielding and npc_blocked and pause_timer <= 0.0:
			npc_yield_timer += delta
			if npc_yield_timer > NPC_YIELD_HORN_DELAY and npc_horn_cd <= 0.0:
				npc_horn_cd = NPC_HORN_COOLDOWN
				npc_yield_timer = 0.0
				var h_fwd := -pf.global_transform.basis.z
				h_fwd.y = 0.0
				var h_len_sq := h_fwd.length_squared()
				if h_len_sq > 0.0001:
					h_fwd /= sqrt(h_len_sq)
				else:
					h_fwd = Vector3(0.0, 0.0, -1.0)
				traffic_horn_honked.emit(pf.global_position, h_fwd, half_width, cur_speed)
				_play_subtle_traffic_horn(pf.global_position)
		else:
			npc_yield_timer = 0.0
		v["npc_yield_timer"] = npc_yield_timer
		v["npc_horn_cd"] = npc_horn_cd

		var target_speed := 0.0 if want_stop else (cruise_speed * _speed_multiplier)
		var prev_speed := cur_speed
		if target_speed < cur_speed:
			cur_speed = move_toward(cur_speed, target_speed, 9.2 * delta)
		else:
			cur_speed = move_toward(cur_speed, target_speed, 2.7 * delta)
		v["speed"] = cur_speed

		var delta_dist := cur_speed * delta
		if delta_dist > 0.0:
			pf.progress = fposmod(pf.progress + delta_dist, path_len)

		# Compute smooth path curvature steering angle from yaw rate
		var fwd := -pf.global_transform.basis.z
		var nav_obs := v["nav_obstacle"] as NavigationObstacle3D
		if nav_obs != null:
			var fx := fwd.x
			var fz := fwd.z
			var fsq := fx * fx + fz * fz
			if fsq > 0.0001 and cur_speed > 0.05:
				var inv_f := cur_speed / sqrt(fsq)
				nav_obs.velocity = Vector3(fx * inv_f, 0.0, fz * inv_f)
			else:
				nav_obs.velocity = Vector3.ZERO
		var cur_yaw := atan2(fwd.x, fwd.z)
		var prev_yaw: float = v["prev_yaw"]
		var dyaw := wrapf(cur_yaw - prev_yaw, -PI, PI)
		v["prev_yaw"] = cur_yaw

		var raw_steer := 0.0
		if delta_dist > 0.005:
			var curvature := dyaw / delta_dist
			raw_steer = clampf(curvature * 4.2, -0.44, 0.44)
		var steer_angle := lerpf(float(v["steer_angle"]), raw_steer, clampf(delta * 7.5, 0.0, 1.0))
		v["steer_angle"] = steer_angle

		# Spin all wheels strictly proportional to ground travel distance (forward -Z -> -X rotation)
		var wheel_rad: float = v["wheel_radius"]
		var spin_delta := delta_dist / maxf(wheel_rad, 0.1)
		var spin_wheels: Array[Node3D] = v["spin_wheels"]
		for wi in range(spin_wheels.size()):
			spin_wheels[wi].rotation.x -= spin_delta

		# Turn steerable front axles (2 front wheels on trucks, 4 front wheels on BTR-60PB!)
		var steer_pivots: Array[Node3D] = v["steer_pivots"]
		var steer_scales: PackedFloat32Array = v["steer_scales"]
		for si in range(steer_pivots.size()):
			steer_pivots[si].rotation.y = steer_angle * steer_scales[si]

		# Gentle suspension pitch (brake nose-dive / acceleration squat + micro rolling heave)
		var accel := (cur_speed - prev_speed) / delta
		var target_pitch := clampf(accel * 0.0065, -0.045, 0.030)
		var pitch_angle := lerpf(float(v["pitch_angle"]), target_pitch, clampf(delta * 6.0, 0.0, 1.0))
		v["pitch_angle"] = pitch_angle
		var roll_bob := sin(_anim_t * 5.2 + float(v["phase_offset"])) * 0.007 * clampf(cur_speed / maxf(cruise_speed, 0.1), 0.0, 1.0)
		body_pivot.rotation.x = pitch_angle + roll_bob
		body_pivot.position.y = float(v["body_base_y"]) + absf(roll_bob) * 1.4

		# Brake lights brighten sharply when braking/yielding/stopped
		var brake_mat: StandardMaterial3D = v["brake_mat"]
		if brake_mat != null:
			var is_braking := want_stop or (accel < -0.5)
			if is_braking:
				brake_mat.emission_energy_multiplier = 4.2
			elif _lights_on:
				brake_mat.emission_energy_multiplier = 1.0
			else:
				brake_mat.emission_energy_multiplier = 0.22

		# Fuel Truck roof amber safety warning beacons (pulsing emissive, 0 OmniLight!)
		var beacon_mat: StandardMaterial3D = v["beacon_mat"]
		if beacon_mat != null:
			var pulse := 0.5 + 0.5 * sin(_anim_t * 7.8)
			beacon_mat.emission_energy_multiplier = lerpf(0.6, 4.4, pulse)
