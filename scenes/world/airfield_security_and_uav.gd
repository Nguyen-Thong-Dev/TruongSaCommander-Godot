extends Node3D
class_name AirfieldSecurityAndUAV

## V3.0 Wave 3 — Airfield 09/27 Security Perimeter Fence, Automated Guarded Main Gate &
## UAV Battalion Complex (Operations Exterior, Vaulted Maintenance Hangar, Barracks Exterior,
## 3 Parked MALE UAVs [UAV-02..04], and Autonomous Patrol UAV-01 with Live EO/IR Camera Feed).
##
## Metal iOS 60 FPS Guardrails:
## - Strictly 0 dynamic OmniLight3D / SpotLight3D outdoors (emissive LEDs & HDR nav lights only).
## - Perimeter Fence batched via WorldBuilderUtils.batch_static_meshes -> 4 DC (< 5 DC).
## - Total module draw calls -> 17 DC (< 18 DC), keeping live island GPU well under 315 DC.
## - ONE combined StaticBody3D (Layer 1) with clean openings at Main Gate x in [+18, +30] & Heli Crew (122, -254).
## - Clean _exit_tree() stopping & nulling AudioStreamPlayer3D stream -> 0 ObjectDB leaks.

const GROUND_Y: float = 2.52
const CURB_BOTTOM_Y: float = 2.28
const GATE_CENTER := Vector3(24.0, GROUND_Y, -254.0)
const GATE_TRIGGER_RADIUS: float = 10.5
const BARRIER_OPEN_DEG: float = 76.0
const BARRIER_ARM_LEN: float = 4.80
const BARRIER_HALF_SPAN: float = 5.70
const BARRIER_PIVOT_Y: float = GROUND_Y + 0.90
const BARRIER_PIVOT_Z: float = -255.20
const BARRIER_OPEN_SPEED_DEG: float = 115.0
const BARRIER_CLOSE_SPEED_DEG: float = 85.0
const GATE_HOLD_OPEN_SEC: float = 1.25

const UAV01_HANGAR_POS := Vector3(-116.0, GROUND_Y, -274.5)
const UAV01_HANGAR_YAW: float = PI
const UAV01_ORBIT_CENTER := Vector3(0.0, 128.0, -200.0)
const UAV01_ORBIT_RX: float = 340.0
const UAV01_ORBIT_RZ: float = 250.0
const UAV01_ALTITUDE_M: float = 128.0
const UAV01_CRUISE_SPEED_MPS: float = 37.5 # 135.0 km/h
const UAV01_LOOK_TARGET := Vector3(0.0, 3.0, -210.0)
const UAV_APRON_CAM_POS := Vector3(-90.0, 14.0, -274.0)
const UAV_APRON_CAM_TARGET := Vector3(-118.0, 3.0, -296.0)
const UAV_AUDIO_SAMPLE_RATE: int = 22050
const UAV_AUDIO_FADE_SEC: float = 0.14

const PARKED_UAV_POSITIONS: Array[Vector3] = [
	Vector3(-96.0, GROUND_Y, -296.0),
	Vector3(-116.0, GROUND_Y, -296.0),
	Vector3(-136.0, GROUND_Y, -296.0),
]

## Hardware occlusion boxes consumed by MainWorld._build_hardware_occluder()
var occluder_boxes: Array[AABB] = []

## Cached references & materials
var _game_state: Node = null
var _fence_root: Node3D = null
var _buildings_root: Node3D = null
var _static_body: StaticBody3D = null

var _m_fence_steel: StandardMaterial3D = null
var _m_fence_mesh: StandardMaterial3D = null
var _m_runway_warn: StandardMaterial3D = null
var _m_vc_details: StandardMaterial3D = null
var _m_vc_uav: StandardMaterial3D = null
var _m_gate_led: StandardMaterial3D = null
var _m_uav_nav_shader: ShaderMaterial = null

## Gate animation & proximity tracking (zero runtime allocations in _process)
var _left_barrier_pivot: Node3D = null
var _right_barrier_pivot: Node3D = null
var _barriers_mm: MultiMeshInstance3D = null
var _barrier_angle_deg: float = 0.0
var _gate_hold_timer: float = 0.0
var _gate_is_open: bool = false
var _gate_led_was_open: bool = false

var _player_ref: Node3D = null
var _jeep_ref: Node3D = null
var _traffic_root: Node = null
var _traffic_followers: Array[Node3D] = []
var _target_scan_accum: float = 0.0

## Rotating UAV Ops rooftop datalink mast
var _datalink_mast_pivot: Node3D = null

## Autonomous Patrol UAV-01 state
var _uav01_root: Node3D = null
var _uav01_prop_pivot: Node3D = null
var _uav01_nav_mesh: MeshInstance3D = null
var _uav01_camera: Camera3D = null
var _uav01_audio: AudioStreamPlayer3D = null
var _uav01_prop_wav: AudioStreamWAV = null
var _is_headless: bool = false

var _uav01_active: bool = false
var _uav01_orbit_angle: float = 0.42
var _uav01_heading_deg: float = 0.0
var _uav01_speed_kmh: float = 0.0
var _uav01_live_cam_xform: Transform3D = Transform3D.IDENTITY
var _anim_t: float = 0.0

## Draw-call diagnostic breakdown
var _fence_dc_count: int = 0
var _buildings_dc_count: int = 0
var _parked_uav_xforms: Array[Transform3D] = []


func _ready() -> void:
	add_to_group("uav_airfield_system")
	_is_headless = (DisplayServer.get_name() == "headless")
	_game_state = get_node_or_null("/root/GameState")

	_init_custom_materials()

	_static_body = StaticBody3D.new()
	_static_body.name = "AirfieldStaticCollider"
	_static_body.collision_layer = 1
	_static_body.collision_mask = 0
	add_child(_static_body)

	# 1. Perimeter security fence (batched -> 4 DC)
	_build_security_perimeter_fence()

	# 2. Main Gate, Guardhouse & UAV Battalion Buildings + Interior Hangar Props + Apron Markings
	var st_details := SurfaceTool.new()
	st_details.begin(Mesh.PRIMITIVE_TRIANGLES)

	_buildings_root = Node3D.new()
	_buildings_root.name = "BuildingsStaticRoot"
	add_child(_buildings_root)

	_build_main_gate_and_guardhouse(st_details)
	_build_uav_ops_exterior(st_details)
	_build_uav_maintenance_hangar(st_details)
	_build_uav_barracks_exterior(st_details)
	_build_uav_apron_markings(st_details)

	var b_stats: Dictionary = WorldBuilderUtils.batch_static_meshes(_buildings_root, 0.0)
	_buildings_dc_count = int(b_stats.get("after", 0))

	st_details.generate_normals()
	var details_mesh: ArrayMesh = st_details.commit()
	details_mesh.surface_set_material(0, _m_vc_details)
	var details_mi := MeshInstance3D.new()
	details_mi.name = "StaticDetailsMesh"
	details_mi.mesh = details_mesh
	details_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(details_mi)

	# 3. 3 Parked MALE UAVs (UAV-02, UAV-03, UAV-04) via 1 MultiMeshInstance3D (1 DC)
	_build_parked_uavs()

	# 4. Autonomous Patrol UAV-01 + Live EO/IR Camera + Procedural 3D Prop Audio
	_build_autonomous_uav01()

	# 5. Initial discovery & state sync
	_refresh_gate_targets()
	_sync_gate_barriers(0.0, true)
	sync_uav01_state_immediate()


func _exit_tree() -> void:
	if is_instance_valid(_uav01_audio):
		_uav01_audio.stop()
		_uav01_audio.stream = null
	_uav01_prop_wav = null
	_traffic_followers.clear()


func setup_gate_targets(player_node: Node3D, jeep_node: Node3D, traffic_node: Node) -> void:
	_player_ref = player_node
	_jeep_ref = jeep_node
	_traffic_root = traffic_node
	_collect_traffic_followers()


# ==============================================================================
# REQUIRED CROSS-WORKER PUBLIC CONTRACT (Worker 2 `uav_ops` Live Feed)
# ==============================================================================

func get_uav01_live_camera_transform() -> Transform3D:
	return _uav01_live_cam_xform


func get_uav01_telemetry() -> Dictionary:
	var pos: Vector3 = _uav01_root.global_position if _uav01_root != null else UAV01_HANGAR_POS
	var alt_m: float = pos.y if _uav01_active else 0.0
	var spd_kmh: float = _uav01_speed_kmh if _uav01_active else 0.0
	var hdg: float = _uav01_heading_deg if _uav01_active else 0.0
	var mode_str: String = "PATROL" if _uav01_active else "STANDBY"
	var status_str: String = (
		"UAV-01 LIVE ● ALT %dM ● SPD %d KM/H ● TRƯỜNG SA" % [roundi(alt_m), roundi(spd_kmh)]
		if _uav01_active
		else "UAV-01 STANDBY ● SÂN ĐỖ HANGAR"
	)
	return {
		"active": _uav01_active,
		"mode": mode_str,
		"altitude_m": alt_m,
		"speed_kmh": spd_kmh,
		"heading_deg": hdg,
		"pos": pos,
		"status_text": status_str,
	}


func get_uav01_camera() -> Camera3D:
	return _uav01_camera


func get_barrier_angle_deg() -> float:
	return _barrier_angle_deg


func is_gate_open() -> bool:
	return _gate_is_open


func get_fence_draw_call_count() -> int:
	return _fence_dc_count


func get_parked_uav_transforms() -> Array[Transform3D]:
	return _parked_uav_xforms.duplicate()


func sync_uav01_state_immediate() -> void:
	_update_uav01(0.0, true)


# ==============================================================================
# RUNTIME LOOP (ZERO ALLOCATIONS)
# ==============================================================================

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_anim_t += dt

	# Refresh gate target nodes lazily if external refs were not injected
	_target_scan_accum += dt
	if _target_scan_accum >= 1.5:
		_target_scan_accum = 0.0
		if _player_ref == null or not is_instance_valid(_player_ref) or _jeep_ref == null or not is_instance_valid(_jeep_ref):
			_refresh_gate_targets()

	# 1. Automated Airfield Main Gate barriers & emissive status LED
	_sync_gate_barriers(dt, false)

	# 2. Slowly rotating UAV Operations rooftop datalink mast
	if _datalink_mast_pivot != null:
		_datalink_mast_pivot.rotation.y += dt * 0.58

	# 3. Autonomous Patrol UAV-01 orbit, banking, prop spin, nav lights & live camera
	_update_uav01(dt, false)


func _refresh_gate_targets() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _player_ref == null or not is_instance_valid(_player_ref):
		var p := tree.get_first_node_in_group("player")
		if p is Node3D:
			_player_ref = p as Node3D
	if _jeep_ref == null or not is_instance_valid(_jeep_ref):
		var vehicles := tree.get_nodes_in_group("interactable_vehicles")
		for v in vehicles:
			if v is Node3D and (v.name.contains("Jeep") or v.get_script() != null and str(v.get_script().resource_path).contains("commander_jeep")):
				_jeep_ref = v as Node3D
				break
	if _traffic_root == null or not is_instance_valid(_traffic_root):
		var scene_root := tree.current_scene
		if scene_root != null:
			_traffic_root = scene_root.get_node_or_null("IslandTraffic")
	_collect_traffic_followers()


func _collect_traffic_followers() -> void:
	_traffic_followers.clear()
	if _traffic_root == null or not is_instance_valid(_traffic_root):
		return
	for path_node in _traffic_root.get_children():
		for child in path_node.get_children():
			if child is PathFollow3D:
				_traffic_followers.append(child as Node3D)


func _is_entity_near_gate(node: Node3D) -> bool:
	if node == null or not is_instance_valid(node) or not node.visible:
		return false
	var p := node.global_position
	if absf(p.y - GROUND_Y) > 5.5:
		return false
	var dx := p.x - GATE_CENTER.x
	var dz := p.z - GATE_CENTER.z
	return (dx * dx + dz * dz) <= (GATE_TRIGGER_RADIUS * GATE_TRIGGER_RADIUS)


func _sync_gate_barriers(dt: float, force_update: bool) -> void:
	var detected := _is_entity_near_gate(_player_ref) or _is_entity_near_gate(_jeep_ref)
	if not detected:
		for i in range(_traffic_followers.size()):
			if _is_entity_near_gate(_traffic_followers[i]):
				detected = true
				break

	if detected:
		_gate_hold_timer = GATE_HOLD_OPEN_SEC
	elif _gate_hold_timer > 0.0:
		_gate_hold_timer = maxf(0.0, _gate_hold_timer - dt)

	var want_open := detected or (_gate_hold_timer > 0.0)
	_gate_is_open = want_open

	var target_deg := BARRIER_OPEN_DEG if want_open else 0.0
	var rate := BARRIER_OPEN_SPEED_DEG if target_deg > _barrier_angle_deg else BARRIER_CLOSE_SPEED_DEG
	var prev_deg := _barrier_angle_deg
	if dt > 0.0:
		_barrier_angle_deg = move_toward(_barrier_angle_deg, target_deg, rate * dt)

	if force_update or not is_equal_approx(prev_deg, _barrier_angle_deg):
		var rad := deg_to_rad(_barrier_angle_deg)
		if _left_barrier_pivot != null:
			_left_barrier_pivot.rotation.z = rad
		if _right_barrier_pivot != null:
			_right_barrier_pivot.rotation.z = -rad
		if _barriers_mm != null and _barriers_mm.multimesh != null:
			# Instance 0: Left arm at (GATE_CENTER.x - 5.70, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z), extending +X, rotating +Z upward.
			# Placed 1.20m North of archway lintel (z=-254.0) with 4.80m length & 76-deg open angle -> strictly clears archway beam in BOTH Y & Z!
			var b_left := Basis(Vector3.BACK, rad)
			var xf_left := Transform3D(b_left, Vector3(GATE_CENTER.x - BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z))
			# Instance 1: Right arm at (GATE_CENTER.x + 5.70, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z), mirrored Y=PI so boom points -X,
			# rotating around local +Z (which is world -Z) lifts tip upward!
			var b_right := Basis(Vector3.UP, PI) * Basis(Vector3.BACK, rad)
			var xf_right := Transform3D(b_right, Vector3(GATE_CENTER.x + BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z))
			_barriers_mm.multimesh.set_instance_transform(0, xf_left)
			_barriers_mm.multimesh.set_instance_transform(1, xf_right)

	# Emissive Green (Open) / Red (Closed) gate signal lamp (0 dynamic lights!)
	var led_open := want_open or (_barrier_angle_deg > 30.0)
	if _m_gate_led != null and (force_update or led_open != _gate_led_was_open):
		_gate_led_was_open = led_open
		if led_open:
			_m_gate_led.albedo_color = Color(0.14, 0.96, 0.38)
			_m_gate_led.emission = Color(0.12, 1.0, 0.36)
			_m_gate_led.emission_energy_multiplier = 3.2
		else:
			_m_gate_led.albedo_color = Color(0.96, 0.16, 0.12)
			_m_gate_led.emission = Color(1.0, 0.14, 0.10)
			_m_gate_led.emission_energy_multiplier = 2.8


func _is_uav01_patrol_hour(hour: float) -> bool:
	return (hour >= 6.0 and hour < 10.5) or (hour >= 18.5 and hour < 22.0)


func _update_uav01(dt: float, _force_snap: bool) -> void:
	if _uav01_root == null:
		return

	var cur_hour: float = float(_game_state.get("time_of_day")) if _game_state != null else 6.75
	var cur_night: float = float(_game_state.get("night_factor")) if _game_state != null else 0.0
	var active := _is_uav01_patrol_hour(cur_hour)
	_uav01_active = active

	if active:
		# Advance ellipse parameter at constant ground speed 37.5 m/s (135 km/h)
		var sa := sin(_uav01_orbit_angle)
		var ca := cos(_uav01_orbit_angle)
		var dxdt_unit := -UAV01_ORBIT_RX * sa
		var dzdt_unit := -UAV01_ORBIT_RZ * ca
		var tang_len := maxf(sqrt(dxdt_unit * dxdt_unit + dzdt_unit * dzdt_unit), 1.0)
		if dt > 0.0:
			_uav01_orbit_angle = wrapf(_uav01_orbit_angle + (UAV01_CRUISE_SPEED_MPS / tang_len) * dt, 0.0, TAU)
			sa = sin(_uav01_orbit_angle)
			ca = cos(_uav01_orbit_angle)
			dxdt_unit = -UAV01_ORBIT_RX * sa
			dzdt_unit = -UAV01_ORBIT_RZ * ca
			tang_len = maxf(sqrt(dxdt_unit * dxdt_unit + dzdt_unit * dzdt_unit), 1.0)

		var pos := Vector3(
			UAV01_ORBIT_CENTER.x + UAV01_ORBIT_RX * ca,
			UAV01_ALTITUDE_M,
			UAV01_ORBIT_CENTER.z - UAV01_ORBIT_RZ * sa
		)

		# Forward tangent (+Z of UAV airframe points along velocity!)
		var fwd := Vector3(dxdt_unit / tang_len, 0.0, dzdt_unit / tang_len)
		# Aerodynamic inward bank along ellipse curvature (island is to the left/port of CCW orbit!)
		var kappa := (UAV01_ORBIT_RX * UAV01_ORBIT_RZ) / pow(tang_len, 3.0)
		var bank_rad := clampf(atan((UAV01_CRUISE_SPEED_MPS * UAV01_CRUISE_SPEED_MPS * kappa) / 9.81), deg_to_rad(13.0), deg_to_rad(22.0))

		# Build orthonormal right-handed Basis(x=port/+X, y=up/+Y, z=nose/+Z) banked smoothly inward
		var flat_port := Vector3.UP.cross(fwd).normalized()
		var up_banked := (Vector3.UP * cos(bank_rad) + flat_port * sin(bank_rad)).normalized()
		var port_banked := up_banked.cross(fwd).normalized()
		_uav01_root.transform = Transform3D(Basis(port_banked, up_banked, fwd), pos)

		_uav01_speed_kmh = UAV01_CRUISE_SPEED_MPS * 3.6
		_uav01_heading_deg = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)

		# Fast-spinning rear pusher propeller
		if _uav01_prop_pivot != null:
			_uav01_prop_pivot.rotation.z += dt * 52.0

		# Bright emissive wingtip nav lights (red port, green starboard) + periodic white tail double-strobe
		if _uav01_nav_mesh != null:
			_uav01_nav_mesh.visible = true
		if _m_uav_nav_shader != null:
			var cycle := fmod(_anim_t, 1.35)
			var strobe_on := (cycle < 0.08) or (cycle >= 0.16 and cycle < 0.24)
			var nav_energy := lerpf(2.8, 4.6, cur_night)
			_m_uav_nav_shader.set_shader_parameter("u_energy", nav_energy)
			_m_uav_nav_shader.set_shader_parameter("u_strobe", 2.1 if strobe_on else 0.06)

		# Live EO/IR gimbal camera positioned cleanly below nose turret ball (0 airframe self-occlusion!)
		var world_uav_xf := _uav01_root.global_transform if _uav01_root.is_inside_tree() else _uav01_root.transform
		var turret_world := world_uav_xf * Vector3(0.0, 0.52, 1.78)
		var cam_world_pos := turret_world + Vector3(0.0, -0.46, 0.0)
		_uav01_live_cam_xform = Transform3D(Basis.IDENTITY, cam_world_pos).looking_at(UAV01_LOOK_TARGET, Vector3.UP)
		if _uav01_camera != null and _uav01_camera.is_inside_tree():
			_uav01_camera.global_transform = _uav01_live_cam_xform

		# Soft 3D pusher-propeller buzz (skipped when headless!)
		if _uav01_audio != null and not _is_headless and not _uav01_audio.playing:
			_uav01_audio.play()
	else:
		# Standby: parked neatly inside the UAV Maintenance Hangar portal facing North (yaw = PI)
		_uav01_root.transform = Transform3D(Basis(Vector3.UP, UAV01_HANGAR_YAW), UAV01_HANGAR_POS)
		_uav01_speed_kmh = 0.0
		_uav01_heading_deg = 0.0

		if _uav01_nav_mesh != null:
			_uav01_nav_mesh.visible = false

		# Elevated exterior security overview watching UAV apron & 3 parked UAVs
		_uav01_live_cam_xform = Transform3D(Basis.IDENTITY, UAV_APRON_CAM_POS).looking_at(UAV_APRON_CAM_TARGET, Vector3.UP)
		if _uav01_camera != null and _uav01_camera.is_inside_tree():
			_uav01_camera.global_transform = _uav01_live_cam_xform

		if _uav01_audio != null and _uav01_audio.playing:
			_uav01_audio.stop()


# ==============================================================================
# MATERIALS & PROCEDURAL TEXTURES (ZERO EXTERNAL BLOAT, METAL-SAFE)
# ==============================================================================

func _init_custom_materials() -> void:
	# 1. Military-green painted steel for fence posts, rails, bars & barbed-wire outriggers
	_m_fence_steel = StandardMaterial3D.new()
	_m_fence_steel.albedo_color = Color(0.24, 0.34, 0.25)
	_m_fence_steel.metallic = 0.22
	_m_fence_steel.roughness = 0.70
	_m_fence_steel.metallic_specular = 0.28

	# 2. Procedural 64x64 tileable B40 diamond steel wire mesh (ALPHA_SCISSOR -> crisp, zero alpha-sort issues!)
	var mesh_img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var d1: int = (x + y) % 16
			var d2: int = (x - y + 64) % 16
			var e1: int = mini(d1, 16 - d1)
			var e2: int = mini(d2, 16 - d2)
			var dmin: int = mini(e1, e2)
			if dmin <= 1:
				var hi := 1.15 if dmin == 0 else 0.88
				mesh_img.set_pixel(x, y, Color(0.22 * hi, 0.34 * hi, 0.24 * hi, 1.0))
			else:
				mesh_img.set_pixel(x, y, Color(0.18, 0.28, 0.20, 0.0))
	mesh_img.generate_mipmaps()
	var mesh_tex := ImageTexture.create_from_image(mesh_img)

	_m_fence_mesh = StandardMaterial3D.new()
	_m_fence_mesh.albedo_texture = mesh_tex
	_m_fence_mesh.albedo_color = Color.WHITE
	_m_fence_mesh.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_m_fence_mesh.alpha_scissor_threshold = 0.42
	_m_fence_mesh.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m_fence_mesh.metallic = 0.20
	_m_fence_mesh.roughness = 0.68
	_m_fence_mesh.metallic_specular = 0.26
	_m_fence_mesh.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# 3. Procedural 64x64 crisp red-white diagonal reflective warning stripes for 1.8m runway-end safety fence
	var warn_img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var band: int = ((x + y) / 16) % 2
			if band == 0:
				warn_img.set_pixel(x, y, Color(0.84, 0.14, 0.12))
			else:
				warn_img.set_pixel(x, y, Color(0.94, 0.95, 0.96))
	warn_img.generate_mipmaps()
	var warn_tex := ImageTexture.create_from_image(warn_img)

	_m_runway_warn = StandardMaterial3D.new()
	_m_runway_warn.albedo_texture = warn_tex
	_m_runway_warn.albedo_color = Color(0.88, 0.88, 0.87)
	_m_runway_warn.roughness = 0.78
	_m_runway_warn.metallic = 0.02
	_m_runway_warn.metallic_specular = 0.20
	_m_runway_warn.cull_mode = BaseMaterial3D.CULL_DISABLED
	_m_runway_warn.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# 4. Shared vertex-color PBR material for architectural trim, hangar interior props, apron markings & barriers
	_m_vc_details = StandardMaterial3D.new()
	_m_vc_details.vertex_color_use_as_albedo = true
	_m_vc_details.albedo_color = Color.WHITE
	_m_vc_details.roughness = 0.84
	_m_vc_details.metallic = 0.02
	_m_vc_details.metallic_specular = 0.20

	# 5. Shared sleek composite-airframe vertex-color PBR material for MALE UAVs
	_m_vc_uav = StandardMaterial3D.new()
	_m_vc_uav.vertex_color_use_as_albedo = true
	_m_vc_uav.albedo_color = Color.WHITE
	_m_vc_uav.roughness = 0.34
	_m_vc_uav.metallic = 0.22

	# 6. Emissive Gate Status Signal Lamp (Green = Open, Red = Closed; 0 dynamic lights!)
	_m_gate_led = StandardMaterial3D.new()
	_m_gate_led.albedo_color = Color(0.96, 0.16, 0.12)
	_m_gate_led.emission_enabled = true
	_m_gate_led.emission = Color(1.0, 0.14, 0.10)
	_m_gate_led.emission_energy_multiplier = 2.8
	_m_gate_led.roughness = 0.22

	# 7. Single-DC unshaded HDR shader for UAV-01 wingtip nav lights (red port, green starboard) & pulsing white tail strobe
	var nav_sh := Shader.new()
	nav_sh.code = """shader_type spatial;
render_mode unshaded;
uniform float u_strobe = 1.0;
uniform float u_energy = 3.2;
void fragment() {
	float mask = mix(u_strobe, 1.0, COLOR.a);
	ALBEDO = COLOR.rgb * u_energy * mask;
}
"""
	_m_uav_nav_shader = ShaderMaterial.new()
	_m_uav_nav_shader.shader = nav_sh
	_m_uav_nav_shader.set_shader_parameter("u_strobe", 1.0)
	_m_uav_nav_shader.set_shader_parameter("u_energy", 3.2)


# ==============================================================================
# 1. AIRFIELD 09/27 SECURITY PERIMETER FENCE (< 5 DC via batch_static_meshes)
# ==============================================================================

func _build_security_perimeter_fence() -> void:
	_fence_root = Node3D.new()
	_fence_root.name = "PerimeterFenceRoot"
	add_child(_fence_root)

	var m_conc := WorldBuilderUtils.get_mat("concrete")

	# Verified conflict-free perimeter segments:
	# { "a": Vector2, "b": Vector2, "low_runway": bool, "outward": Vector2 }
	# Clears Jog Track (x=+-186, z=-356/-249.5), Meteo Station (-174,-257),
	# Main Gate opening x in [+18, +30] (center x=+24, pillars at 17.45 & 30.55 -> fence joins at 16.95 & 31.05),
	# 3.2m Heli Crew opening centered at (122.0, -254.0) [120.4..123.6],
	# and HelipadH concrete rim (south edge z=-254.2 -> SE Fence B shifted South to z=-253.60 for >=0.45m clearance)!
	var segments: Array[Dictionary] = [
		# North edge: z = -348.0, x in [-180.5, +180.5]
		{"a": Vector2(-180.5, -348.0), "b": Vector2(180.5, -348.0), "low": false, "out": Vector2(0.0, -1.0)},
		# East edge: x = +180.5 (split for CASA-212 Runway 27 approach safety z in [-341, -311]!)
		{"a": Vector2(180.5, -348.0), "b": Vector2(180.5, -341.0), "low": false, "out": Vector2(1.0, 0.0)},
		{"a": Vector2(180.5, -341.0), "b": Vector2(180.5, -311.0), "low": true,  "out": Vector2(1.0, 0.0)},
		{"a": Vector2(180.5, -311.0), "b": Vector2(180.5, -253.60), "low": false, "out": Vector2(1.0, 0.0)},
		# West edge: x = -180.5 (split for CASA-212 Runway 09 approach safety z in [-341, -311]!)
		{"a": Vector2(-180.5, -348.0), "b": Vector2(-180.5, -341.0), "low": false, "out": Vector2(-1.0, 0.0)},
		{"a": Vector2(-180.5, -341.0), "b": Vector2(-180.5, -311.0), "low": true,  "out": Vector2(-1.0, 0.0)},
		{"a": Vector2(-180.5, -311.0), "b": Vector2(-180.5, -263.5), "low": false, "out": Vector2(-1.0, 0.0)},
		# SW jog clearing Meteo Station (-174, -257):
		{"a": Vector2(-180.5, -263.5), "b": Vector2(-164.0, -263.5), "low": false, "out": Vector2(0.0, 1.0)},
		{"a": Vector2(-164.0, -263.5), "b": Vector2(-164.0, -254.0), "low": false, "out": Vector2(-1.0, 0.0)},
		# South-West segment: z = -254.0, x in [-164.0, +16.95] (seals old [-6,+6] opening behind AircraftHangar & joins West Gate pillar!)
		{"a": Vector2(-164.0, -254.0), "b": Vector2(16.95, -254.0), "low": false, "out": Vector2(0.0, 1.0)},
		# South-East segment A: z = -254.0, x in [+31.05, +120.4] (stops at West jamb of 3.2m Heli Crew opening)
		{"a": Vector2(31.05, -254.0), "b": Vector2(120.4, -254.0), "low": false, "out": Vector2(0.0, 1.0)},
		# South-East segment B: z = -253.60, x in [+123.6, +180.5] (shifted 0.40m South for >=0.45m clearance from HelipadH!)
		{"a": Vector2(123.6, -253.60), "b": Vector2(180.5, -253.60), "low": false, "out": Vector2(0.0, 1.0)},
	]

	for seg: Dictionary in segments:
		var a2: Vector2 = seg["a"]
		var b2: Vector2 = seg["b"]
		var is_low: bool = bool(seg["low"])
		var out2: Vector2 = seg["out"]
		_add_fence_segment(a2, b2, is_low, out2, m_conc)

	# Batch ALL perimeter fence meshes by material -> strictly 4 DC (< 5 DC)!
	var f_stats: Dictionary = WorldBuilderUtils.batch_static_meshes(_fence_root, 0.0)
	_fence_dc_count = int(f_stats.get("after", 0))


func _add_fence_segment(
	a2: Vector2,
	b2: Vector2,
	is_low_runway: bool,
	out2: Vector2,
	m_conc: Material
) -> void:
	var diff := b2 - a2
	var seg_len := diff.length()
	if seg_len < 0.2:
		return
	var dir2 := diff / seg_len
	var mid2 := (a2 + b2) * 0.5
	var yaw := atan2(dir2.x, dir2.y) # Local +Z runs along segment a2 -> b2

	var total_h: float = 1.80 if is_low_runway else 2.80
	var curb_top: float = GROUND_Y + (0.40 if is_low_runway else 0.50)
	var curb_h: float = curb_top - CURB_BOTTOM_Y

	# 1. Combined StaticBody3D collider (Layer 1)
	var col_center := Vector3(mid2.x, GROUND_Y + total_h * 0.5, mid2.y)
	var col_size := Vector3(0.38, total_h, seg_len + 0.12)
	_add_combined_box_collider(col_center, col_size, yaw)

	# 2. Solid concrete base curb (with ground skirt down to CURB_BOTTOM_Y -> 0 gaps!)
	var seg_holder := Node3D.new()
	seg_holder.position = Vector3(mid2.x, 0.0, mid2.y)
	seg_holder.rotation.y = yaw
	_fence_root.add_child(seg_holder)

	WorldBuilderUtils.add_box(
		seg_holder,
		Vector3(0.0, CURB_BOTTOM_Y + curb_h * 0.5, 0.0),
		Vector3(0.30, curb_h, seg_len + 0.14),
		m_conc,
		false,
		false
	)

	# Determine outward local X sign for angled barbed-wire outriggers
	# Local +X in world space is (cos(yaw), 0, -sin(yaw))
	var local_x_world := Vector2(cos(yaw), -sin(yaw))
	var out_sign := 1.0 if local_x_world.dot(out2) >= 0.0 else -1.0

	if is_low_runway:
		# Lowered 1.8m CASA-212 Runway Approach Safety Fence with crisp red-white reflective warning stripes!
		var post_count := maxi(int(round(seg_len / 3.75)), 2)
		var post_h := 1.40
		var post_cy := curb_top + post_h * 0.5
		for i in range(post_count + 1):
			var pz := lerpf(-seg_len * 0.5, seg_len * 0.5, float(i) / float(post_count))
			WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, post_cy, pz), Vector3(0.11, post_h, 0.11), _m_fence_steel, false, false)

		# Horizontal top & bottom steel framing rails
		WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, curb_top + 0.06, 0.0), Vector3(0.07, 0.07, seg_len), _m_fence_steel, false, false)
		WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, GROUND_Y + 1.76, 0.0), Vector3(0.09, 0.09, seg_len), _m_fence_steel, false, false)

		# Crisp red-white striped warning panel (meter-scaled UVs via SurfaceTool + _commit_with_cpu_arrays!)
		var panel_h := 1.24
		var panel_y0 := curb_top + 0.08
		_add_uv_fence_strip(seg_holder, seg_len, panel_y0, panel_y0 + panel_h, 0.06, _m_runway_warn, 0.65)
	else:
		# Standard 2.8m Military Perimeter Fence: posts + 3 rails + B40 steel mesh + angled barbed-wire outriggers
		var spacing := 4.0
		var post_count := maxi(int(round(seg_len / spacing)), 1)
		var mesh_top := GROUND_Y + 2.40
		var post_h := mesh_top - curb_top
		var post_cy := curb_top + post_h * 0.5

		for i in range(post_count + 1):
			var pz := lerpf(-seg_len * 0.5, seg_len * 0.5, float(i) / float(post_count))
			var is_end := (i == 0 or i == post_count)
			var pw := 0.14 if is_end else 0.10
			# Upright steel post
			WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, post_cy, pz), Vector3(pw, post_h, pw), _m_fence_steel, false, false)
			# Angled 45-deg outward barbed-wire outrigger arm rising from y=2.40 to y=2.80
			var arm := WorldBuilderUtils.add_box(
				seg_holder,
				Vector3(out_sign * 0.18, mesh_top + 0.19, pz),
				Vector3(0.06, 0.54, 0.06),
				_m_fence_steel,
				false,
				false
			)
			arm.rotation.z = -out_sign * 0.72

		# Bottom, middle & top steel rails
		for ry in [curb_top + 0.06, GROUND_Y + 1.46, mesh_top - 0.04]:
			WorldBuilderUtils.add_box(seg_holder, Vector3(0.0, ry, 0.0), Vector3(0.065, 0.065, seg_len), _m_fence_steel, false, false)

		# 3 continuous taut barbed-wire strands along angled outriggers
		for bi in range(3):
			var frac := float(bi + 1) / 3.0
			var bx := out_sign * (0.04 + frac * 0.32)
			var by := mesh_top + frac * 0.38
			WorldBuilderUtils.add_box(seg_holder, Vector3(bx, by, 0.0), Vector3(0.025, 0.025, seg_len), _m_fence_steel, false, false)

		# Semi-transparent B40 diamond chain-link steel mesh panel (meter-scaled UVs!)
		_add_uv_fence_strip(seg_holder, seg_len, curb_top + 0.04, mesh_top - 0.04, 0.0, _m_fence_mesh, 1.35)


func _add_uv_fence_strip(
	parent: Node3D,
	seg_len: float,
	y0: float,
	y1: float,
	thickness_x: float,
	mat: Material,
	uv_per_meter: float
) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := seg_len * 0.5
	var u_max := seg_len * uv_per_meter
	var v_max := (y1 - y0) * uv_per_meter

	if thickness_x <= 0.001:
		# Single crisp double-sided plane (mat has CULL_DISABLED)
		var p00 := Vector3(0.0, y1, -hz)
		var p10 := Vector3(0.0, y1,  hz)
		var p11 := Vector3(0.0, y0,  hz)
		var p01 := Vector3(0.0, y0, -hz)
		_st_quad_uv(st, p00, p10, p11, p01, Vector3.RIGHT, Vector2(0.0, 0.0), Vector2(u_max, 0.0), Vector2(u_max, v_max), Vector2(0.0, v_max))
	else:
		# Solid thin slab with crisp tiled stripes on both +X and -X faces plus top cap
		var hx := thickness_x * 0.5
		_st_quad_uv(st, Vector3(hx, y1, -hz), Vector3(hx, y1, hz), Vector3(hx, y0, hz), Vector3(hx, y0, -hz), Vector3.RIGHT, Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
		_st_quad_uv(st, Vector3(-hx, y1, hz), Vector3(-hx, y1, -hz), Vector3(-hx, y0, -hz), Vector3(-hx, y0, hz), Vector3.LEFT, Vector2(0, 0), Vector2(u_max, 0), Vector2(u_max, v_max), Vector2(0, v_max))
		_st_quad_uv(st, Vector3(-hx, y1, -hz), Vector3(hx, y1, -hz), Vector3(hx, y1, hz), Vector3(-hx, y1, hz), Vector3.UP, Vector2(0, 0), Vector2(0.2, 0), Vector2(0.2, u_max), Vector2(0, u_max))

	st.generate_normals()
	var arr_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = arr_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


# ==============================================================================
# 2. AIRFIELD MAIN GATE (x in [+18,+30], z = -254) & GUARDHOUSE (32.5, 2.52, -256.2)
#    Relocated East of AircraftHangar (-14,-278) -> wide open sightline to Runway 09/27!
# ==============================================================================

func _build_main_gate_and_guardhouse(st_details: SurfaceTool) -> void:
	var gx := GATE_CENTER.x
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var c_stone := Color(0.68, 0.70, 0.72)
	var c_stone_dark := Color(0.46, 0.49, 0.52)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_crimson := Color(0.74, 0.11, 0.10)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_glass := Color(0.14, 0.27, 0.40)
	var c_wood := Color(0.56, 0.38, 0.24)
	var c_steel_dark := Color(0.24, 0.28, 0.32)

	# ---- A. Monumental 6.6m Military Archway (x in [+18.0, +30.0] strictly open!) ----
	# Overhead lintel bottom at y = GROUND_Y + 5.64m sits strictly ABOVE raised 4.8m barrier tips (5.56m)!
	for sx: float in [-1.0, 1.0]:
		var px := gx + sx * 6.55
		# Main cream stucco concrete pillar shaft (x in [16.95, 17.95] & [30.05, 31.05], z in [-254.55, -253.45])
		WorldBuilderUtils.add_box(_buildings_root, Vector3(px, GROUND_Y + 3.15, -254.0), Vector3(0.96, 6.30, 1.06), m_cream, false, true)
		_add_combined_box_collider(Vector3(px, GROUND_Y + 3.20, -254.0), Vector3(1.00, 6.40, 1.10), 0.0)
		# Stone-clad base plinth, mid stone banding & stepped capital
		_st_box(st_details, Vector3(px, GROUND_Y + 0.55, -254.0), Vector3(1.18, 1.10, 1.28), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 1.15, -254.0), Vector3(1.24, 0.12, 1.34), c_stone_dark)
		_st_box(st_details, Vector3(px, GROUND_Y + 3.10, -254.0), Vector3(1.06, 0.14, 1.16), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 5.56, -254.0), Vector3(1.22, 0.24, 1.32), c_stone)
		_st_box(st_details, Vector3(px, GROUND_Y + 6.58, -254.0), Vector3(1.30, 0.24, 1.40), c_gold)

		# Gate control/barrier stanchion box tucked cleanly 1.20m North of archway lintel (x = gx +- 5.82, z = BARRIER_PIVOT_Z)
		var bx := gx + sx * 5.82
		_st_box(st_details, Vector3(bx, GROUND_Y + 0.62, BARRIER_PIVOT_Z), Vector3(0.32, 1.24, 0.44), c_steel_dark)
		_st_box(st_details, Vector3(bx, GROUND_Y + 1.26, BARRIER_PIVOT_Z), Vector3(0.36, 0.08, 0.48), c_gold)
		# Yellow-black chevron warning band on control box
		_st_box(st_details, Vector3(bx, GROUND_Y + 0.34, BARRIER_PIVOT_Z + 0.23), Vector3(0.28, 0.26, 0.03), Color(0.92, 0.74, 0.14))

	# Overhead crimson & gold monumental lintel beam (bottom clearance = 5.64m, top = 6.72m!)
	_st_box(st_details, Vector3(gx, GROUND_Y + 6.18, -254.0), Vector3(14.80, 1.08, 0.92), c_crimson)
	_st_box(st_details, Vector3(gx, GROUND_Y + 6.74, -254.0), Vector3(15.20, 0.16, 1.12), c_gold)
	_st_box(st_details, Vector3(gx, GROUND_Y + 5.64, -254.0), Vector3(15.20, 0.14, 1.06), c_gold)
	# Central golden emblem crest atop archway
	_st_box(st_details, Vector3(gx, GROUND_Y + 7.04, -254.0), Vector3(2.40, 0.48, 0.56), c_crimson)
	_st_box(st_details, Vector3(gx, GROUND_Y + 7.30, -254.0), Vector3(2.56, 0.08, 0.64), c_gold)
	_st_star5(st_details, Vector3(gx, GROUND_Y + 7.04, -253.70), 0.20, 0.08, Vector3.BACK, c_gold)

	# Crisp Gold Signboard Text facing South toward Dai lo Truong Sa (1 DC, outline_size=0!)
	var gate_label := Label3D.new()
	gate_label.name = "GateArchSignLabel"
	gate_label.text = "SÂN BAY TRƯỜNG SA · KHU VỰC QUÂN SỰ"
	gate_label.position = Vector3(gx, GROUND_Y + 6.18, -253.50)
	gate_label.font_size = 64
	gate_label.pixel_size = 0.0082
	gate_label.outline_size = 0
	gate_label.modulate = Color(1.0, 0.90, 0.34)
	gate_label.shaded = false
	gate_label.double_sided = false
	gate_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(gate_label)

	# ---- B. 2 Automated Red-White Barrier Arms (4.80m each, 1 MultiMeshInstance3D = 1 DC!) ----
	_left_barrier_pivot = Node3D.new()
	_left_barrier_pivot.name = "LeftBarrierPivot"
	_left_barrier_pivot.position = Vector3(gx - BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)
	add_child(_left_barrier_pivot)

	_right_barrier_pivot = Node3D.new()
	_right_barrier_pivot.name = "RightBarrierPivot"
	_right_barrier_pivot.position = Vector3(gx + BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)
	add_child(_right_barrier_pivot)

	var barrier_mesh := _build_barrier_arm_mesh(BARRIER_ARM_LEN)
	var barrier_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(gx - BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)),
		Transform3D(Basis(Vector3.UP, PI), Vector3(gx + BARRIER_HALF_SPAN, BARRIER_PIVOT_Y, BARRIER_PIVOT_Z)),
	]
	_barriers_mm = WorldBuilderUtils.create_multimesh(self, "GateBarriersMultiMesh", barrier_mesh, barrier_xforms, false, 0.0)

	# Emissive Gate Status Signal Dome on East control box (1 DC, 0 dynamic lights!)
	var led_sm := SphereMesh.new()
	led_sm.radius = 0.13
	led_sm.height = 0.26
	led_sm.radial_segments = 10
	led_sm.rings = 5
	led_sm.material = _m_gate_led
	var led_mi := MeshInstance3D.new()
	led_mi.name = "GateSignalLED"
	led_mi.mesh = led_sm
	led_mi.position = Vector3(gx + 5.82, GROUND_Y + 1.42, BARRIER_PIVOT_Z + 0.12)
	led_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(led_mi)

	# ---- C. Guardhouse ("Choi gac Ve Binh") at (32.5, 2.52, -256.2) ----
	# Footprint x in [31.0, 34.0], z in [-257.6, -254.8] -> clears Guard NPC (31.2, -252.6), East Pillar & Fuel Truck (z=-261)!
	var gh := Vector3(32.5, GROUND_Y, -256.2)
	WorldBuilderUtils.add_box(_buildings_root, gh + Vector3(0.0, 1.40, 0.0), Vector3(3.0, 2.80, 2.8), m_cream, false, true)
	_add_combined_box_collider(gh + Vector3(0.0, 1.40, 0.0), Vector3(3.0, 2.80, 2.8), 0.0)
	_add_hip_roof_clean(_buildings_root, gh + Vector3(0.0, 2.80, 0.0), 3.0, 2.8, 0.92, 0.52, m_roof, st_details)

	# Guardhouse plinth, corner trim & panoramic glazed observation windows (South, West, North)
	_st_box(st_details, gh + Vector3(0.0, 0.18, 0.0), Vector3(3.16, 0.36, 2.96), c_stone)
	# South observation window
	_add_vc_window(st_details, gh + Vector3(0.0, 1.72, 1.41), 0.0, 2.10, 1.18, c_white, c_glass)
	# West gate-facing observation window
	_add_vc_window(st_details, gh + Vector3(-1.51, 1.72, 0.0), -PI * 0.5, 1.95, 1.18, c_white, c_glass)
	# North apron-facing observation window
	_add_vc_window(st_details, gh + Vector3(0.0, 1.72, -1.41), PI, 1.90, 1.18, c_white, c_glass)
	# East entry door
	_st_box(st_details, gh + Vector3(1.52, 1.10, 0.0), Vector3(0.08, 2.15, 0.96), c_wood)
	_st_box(st_details, gh + Vector3(1.55, 1.10, 0.34), Vector3(0.04, 0.22, 0.04), c_gold)

	# Framed Military Security Regulation Board on Guardhouse South-lower facade
	var brd := gh + Vector3(0.0, 0.80, 1.44)
	_st_box(st_details, brd, Vector3(1.52, 0.72, 0.05), c_gold)
	_st_box(st_details, brd + Vector3(0.0, 0.0, 0.025), Vector3(1.40, 0.60, 0.02), c_white)
	_st_box(st_details, brd + Vector3(0.0, 0.21, 0.038), Vector3(1.36, 0.14, 0.015), c_crimson)
	for li in range(4):
		var ly := 0.06 - float(li) * 0.11
		var lw := 1.12 if li % 2 == 0 else 0.96
		_st_box(st_details, brd + Vector3(-0.04, ly, 0.038), Vector3(lw, 0.035, 0.015), c_steel_dark)


# ==============================================================================
# 3A. UAV OPERATIONS & FLIGHT COMMAND EXTERIOR (uav_ops, interior #21)
#     Center (-84.0, 2.52, -270.0), size 16m x 11m x 5.0m
# ==============================================================================

func _build_uav_ops_exterior(st_details: SurfaceTool) -> void:
	var c := Vector3(-84.0, GROUND_Y, -270.0)
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var c_white := Color(0.92, 0.93, 0.94)
	var c_plinth := Color(0.62, 0.65, 0.68)
	var c_navy := Color(0.16, 0.28, 0.42)
	var c_glass := Color(0.12, 0.26, 0.40)
	var c_crimson := Color(0.74, 0.11, 0.10)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_ac := Color(0.84, 0.86, 0.86)

	# Main 16m x 5.0m x 11m Operations Block
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 2.50, 0.0), Vector3(16.0, 5.0, 11.0), m_cream, false, true)
	_add_combined_box_collider(c + Vector3(0.0, 2.50, 0.0), Vector3(16.0, 5.0, 11.0), 0.0)
	occluder_boxes.append(AABB(c + Vector3(-7.6, 0.0, -5.1), Vector3(15.2, 4.8, 10.2)))

	# Flat roof steel parapet coping + mechanical deck
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 5.18, 0.0), Vector3(16.4, 0.36, 11.4), m_steel, false, true)
	# Plinth, corner pilasters, tactical navy belt stripe & roof edge molding
	_st_box(st_details, c + Vector3(0.0, 0.26, 0.0), Vector3(16.22, 0.52, 11.22), c_plinth)
	_st_box(st_details, c + Vector3(0.0, 3.68, 0.0), Vector3(16.16, 0.22, 11.16), c_navy)
	for sx: float in [-8.0, 8.0]:
		for sz: float in [-5.5, 5.5]:
			_st_box(st_details, c + Vector3(sx, 2.50, sz), Vector3(0.36, 5.0, 0.36), c_white)

	# South Entrance Doorway Framing at (-84.0, 2.52, -264.5) -> keeps (-84.0, 2.65, -261.8) 100% clear!
	var d_pos := c + Vector3(0.0, 0.0, 5.50)
	_add_vc_doorway(st_details, d_pos, 2.40, 2.65, c_white, c_navy, c_glass, c_gold, c_plinth)

	# Crisp Front Signboard Backing + Gold Label3D: "TIỂU ĐOÀN UAV TRINH SÁT BIỂN ĐẢO"
	_st_box(st_details, c + Vector3(0.0, 4.30, 5.56), Vector3(10.40, 1.06, 0.12), c_gold)
	_st_box(st_details, c + Vector3(0.0, 4.30, 5.61), Vector3(10.16, 0.90, 0.06), c_crimson)

	var ops_label := Label3D.new()
	ops_label.name = "UAVOpsSignLabel"
	ops_label.text = "TIỂU ĐOÀN UAV TRINH SÁT BIỂN ĐẢO"
	ops_label.position = c + Vector3(0.0, 4.30, 5.66)
	ops_label.font_size = 56
	ops_label.pixel_size = 0.0074
	ops_label.outline_size = 0
	ops_label.modulate = Color(1.0, 0.90, 0.34)
	ops_label.shaded = false
	ops_label.double_sided = false
	ops_label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ops_label)

	# Command Windows on all 4 facades
	for wx: float in [-5.4, -2.9, 2.9, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.15, 5.52), 0.0, 1.75, 1.40, c_white, c_glass)
	for wx: float in [-5.4, -1.8, 1.8, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.25, -5.52), PI, 1.85, 1.40, c_white, c_glass)
	for wz: float in [-2.6, 2.6]:
		_add_vc_window(st_details, c + Vector3(-8.02, 2.25, wz), -PI * 0.5, 1.85, 1.40, c_white, c_glass)
		_add_vc_window(st_details, c + Vector3( 8.02, 2.25, wz),  PI * 0.5, 1.85, 1.40, c_white, c_glass)

	# Rooftop AC chiller units
	for ax: float in [-1.4, 0.4]:
		_st_box(st_details, c + Vector3(ax, 5.75, 2.4), Vector3(1.25, 0.80, 0.85), c_ac)
		_st_box(st_details, c + Vector3(ax, 5.78, 2.84), Vector3(0.65, 0.55, 0.05), Color(0.18, 0.20, 0.22))

	# ---- Rooftop Parabolic Satellite Dish Antenna (-88.5, 7.88, -271.5) ----
	var dish_base := c + Vector3(-4.5, 5.36, -1.5)
	WorldBuilderUtils.add_cylinder(_buildings_root, dish_base + Vector3(0.0, 0.75, 0.0), 0.24, 0.34, 1.50, m_steel, false, true, 10)
	_st_box(st_details, dish_base + Vector3(0.0, 0.14, 0.0), Vector3(1.40, 0.28, 1.40), c_plinth)
	# Tilted white parabolic dish bowl + feedhorn tripod aimed skyward toward South-East satcom arc
	var dish_center := dish_base + Vector3(0.0, 2.15, 0.0)
	var dish_rot := Basis.from_euler(Vector3(-0.62, 0.45, 0.0))
	_st_parabolic_dish(st_details, dish_center, dish_rot, 1.45, 0.48, 12, c_white, c_navy)

	# ---- Rooftop UAV Datalink Tower Base + Slowly Rotating Mast (-79.5, 7.88, -271.0) ----
	var mast_base := c + Vector3(4.5, 5.36, -1.0)
	WorldBuilderUtils.add_cylinder(_buildings_root, mast_base + Vector3(0.0, 1.35, 0.0), 0.16, 0.28, 2.70, m_steel, false, true, 10)
	_st_box(st_details, mast_base + Vector3(0.0, 0.16, 0.0), Vector3(1.20, 0.32, 1.20), c_plinth)
	_st_box(st_details, mast_base + Vector3(0.0, 2.68, 0.0), Vector3(0.62, 0.24, 0.62), c_navy)

	# Slowly rotating UAV datalink antenna array (1 DC)
	_datalink_mast_pivot = Node3D.new()
	_datalink_mast_pivot.name = "UAVDatalinkMastPivot"
	_datalink_mast_pivot.position = mast_base + Vector3(0.0, 2.95, 0.0)
	add_child(_datalink_mast_pivot)

	var st_mast := SurfaceTool.new()
	st_mast.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_box(st_mast, Vector3(0.0, 0.15, 0.0), Vector3(0.32, 0.42, 0.32), c_navy)
	_st_box(st_mast, Vector3(0.0, 0.36, 0.0), Vector3(2.85, 0.34, 0.24), c_white)
	_st_box(st_mast, Vector3(0.0, 0.36, 0.14), Vector3(2.55, 0.20, 0.06), c_gold)
	_st_box(st_mast, Vector3(-1.35, 0.36, 0.0), Vector3(0.18, 0.46, 0.32), c_crimson)
	_st_box(st_mast, Vector3( 1.35, 0.36, 0.0), Vector3(0.18, 0.46, 0.32), c_crimson)
	_st_cylinder(st_mast, Vector3(0.0, 0.85, 0.0), 0.10, 0.14, 0.72, c_white, 8)
	_st_sphere(st_mast, Vector3(0.0, 1.26, 0.0), 0.14, c_crimson, 8, 5)
	st_mast.generate_normals()
	var mast_mesh: ArrayMesh = st_mast.commit()
	mast_mesh.surface_set_material(0, _m_vc_details)
	var mast_mi := MeshInstance3D.new()
	mast_mi.name = "DatalinkMastMesh"
	mast_mi.mesh = mast_mesh
	mast_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_datalink_mast_pivot.add_child(mast_mi)


# ==============================================================================
# 3B. UAV MAINTENANCE HANGAR — Center (-116.0, 2.52, -272.0), 22m x 14m x 6.2m
#     Vaulted naval steel-grey-blue roof, wide-open North portal (z = -279.0),
#     walkable interior for UAV-01 parking at (-116.0, 2.52, -274.5) + props!
# ==============================================================================

func _build_uav_maintenance_hangar(st_details: SurfaceTool) -> void:
	var c := Vector3(-116.0, GROUND_Y, -272.0)
	var m_steel := WorldBuilderUtils.get_mat("navy_steel")
	var c_yellow := Color(0.92, 0.74, 0.14)
	var c_black := Color(0.14, 0.15, 0.17)
	var c_red := Color(0.76, 0.16, 0.14)
	var c_blue := Color(0.18, 0.42, 0.68)
	var c_uav_white := Color(0.86, 0.89, 0.92)
	var c_steel_mid := Color(0.46, 0.52, 0.58)
	var c_plinth := Color(0.62, 0.65, 0.68)

	# 3 Exterior Structural Walls ONLY (North portal z = -279.0 completely open!)
	# West wall (x = -126.6), East wall (x = -105.4), South back wall (z = -265.4)
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(-10.6, 2.20, 0.0), Vector3(0.80, 4.40, 14.0), m_steel, false, true)
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3( 10.6, 2.20, 0.0), Vector3(0.80, 4.40, 14.0), m_steel, false, true)
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 2.20, 6.60), Vector3(22.0, 4.40, 0.80), m_steel, false, true)

	# Walkable Hangar Wall Colliders (NO collider inside the cavity!)
	_add_combined_box_collider(c + Vector3(-10.6, 2.40, 0.0), Vector3(0.85, 4.80, 14.0), 0.0)
	_add_combined_box_collider(c + Vector3( 10.6, 2.40, 0.0), Vector3(0.85, 4.80, 14.0), 0.0)
	_add_combined_box_collider(c + Vector3(0.0, 2.40, 6.60), Vector3(22.0, 4.80, 0.85), 0.0)

	# Curved Barrel-Vaulted Naval Steel Roof (eaves y=4.30 -> crown y=6.20, 12 smooth arch segments!)
	var st_vault := SurfaceTool.new()
	st_vault.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arch_segs := 12
	var half_span := 11.40
	var half_depth := 7.35
	var eave_y := 4.30
	var rise_h := 1.90
	var thick := 0.24

	for i in range(arch_segs):
		var u0 := float(i) / float(arch_segs)
		var u1 := float(i + 1) / float(arch_segs)
		var a0 := lerpf(-PI * 0.5, PI * 0.5, u0)
		var a1 := lerpf(-PI * 0.5, PI * 0.5, u1)
		var x0 := sin(a0) * half_span
		var y0 := eave_y + cos(a0) * rise_h
		var x1 := sin(a1) * half_span
		var y1 := eave_y + cos(a1) * rise_h

		# Top outer skin
		var o0n := c + Vector3(x0, y0, -half_depth)
		var o1n := c + Vector3(x1, y1, -half_depth)
		var o1s := c + Vector3(x1, y1,  half_depth)
		var o0s := c + Vector3(x0, y0,  half_depth)
		var n_out := Vector3((x0 + x1) * 0.12, 1.0, 0.0).normalized()
		_st_quad_uv(st_vault, o0n, o1n, o1s, o0s, n_out, Vector2(u0 * 6.0, 0.0), Vector2(u1 * 6.0, 0.0), Vector2(u1 * 6.0, 4.0), Vector2(u0 * 6.0, 4.0))

		# Underside inner vault skin (visible from inside hangar!)
		var i0n := o0n - Vector3(0.0, thick, 0.0)
		var i1n := o1n - Vector3(0.0, thick, 0.0)
		var i1s := o1s - Vector3(0.0, thick, 0.0)
		var i0s := o0s - Vector3(0.0, thick, 0.0)
		_st_quad_uv(st_vault, i0s, i1s, i1n, i0n, -n_out, Vector2(u0 * 6.0, 0.0), Vector2(u1 * 6.0, 0.0), Vector2(u1 * 6.0, 4.0), Vector2(u0 * 6.0, 4.0))

		# North & South arch fascia thickness rims
		_st_quad_uv(st_vault, o0n, o1n, i1n, i0n, Vector3.FORWARD, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))
		_st_quad_uv(st_vault, o1s, o0s, i0s, i1s, Vector3.BACK, Vector2.ZERO, Vector2(1, 0), Vector2(1, 0.2), Vector2(0, 0.2))

		# South arched gable closure wall under the barrel vault
		var sb0 := c + Vector3(x0, eave_y - 0.05, 6.60)
		var sb1 := c + Vector3(x1, eave_y - 0.05, 6.60)
		var st0 := c + Vector3(x0, y0 - 0.12, 6.60)
		var st1 := c + Vector3(x1, y1 - 0.12, 6.60)
		_st_quad_uv(st_vault, st0, st1, sb1, sb0, Vector3.BACK, Vector2(u0 * 4.0, 0), Vector2(u1 * 4.0, 0), Vector2(u1 * 4.0, 1), Vector2(u0 * 4.0, 1))
		_st_quad_uv(st_vault, st1, st0, sb0, sb1, Vector3.FORWARD, Vector2(u0 * 4.0, 0), Vector2(u1 * 4.0, 0), Vector2(u1 * 4.0, 1), Vector2(u0 * 4.0, 1))

	st_vault.generate_normals()
	var vault_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st_vault, m_steel)
	var vault_mi := MeshInstance3D.new()
	vault_mi.mesh = vault_mesh
	vault_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_buildings_root.add_child(vault_mi)

	# External steel structural pilasters & open sliding hangar door pockets at North portal corners
	for hz: float in [-6.8, -3.4, 0.0, 3.4, 6.8]:
		_st_box(st_details, c + Vector3(-11.08, 2.20, hz), Vector3(0.24, 4.40, 0.34), c_steel_mid)
		_st_box(st_details, c + Vector3( 11.08, 2.20, hz), Vector3(0.24, 4.40, 0.34), c_steel_mid)
	# Folded sliding doors tucked cleanly at North portal extremes (x = +-9.4 -> 17.6m wide open clear portal!)
	_st_box(st_details, c + Vector3(-9.50, 2.15, -7.02), Vector3(1.45, 4.30, 0.22), c_steel_mid)
	_st_box(st_details, c + Vector3( 9.50, 2.15, -7.02), Vector3(1.45, 4.30, 0.22), c_steel_mid)

	# Yellow-black hazard warning header bar across North Hangar portal
	for si in range(18):
		var hx := lerpf(-8.5, 8.5, (float(si) + 0.5) / 18.0)
		var hc := c_yellow if (si % 2 == 0) else c_black
		_st_box(st_details, c + Vector3(hx, 4.26, -7.12), Vector3(0.96, 0.26, 0.14), hc)

	# ---- Hangar Interior Floor Markings (Yellow-Black Hazard Bay, Y = GROUND_Y + 0.018 -> 0 Z-fighting!) ----
	var fy := GROUND_Y + 0.018
	for si in range(12):
		var hz := lerpf(-6.6, 3.4, (float(si) + 0.5) / 12.0)
		var hc := c_yellow if (si % 2 == 0) else c_black
		_st_box(st_details, Vector3(c.x - 5.4, fy, c.z + hz), Vector3(0.22, 0.014, 0.80), hc)
		_st_box(st_details, Vector3(c.x + 5.4, fy, c.z + hz), Vector3(0.22, 0.014, 0.80), hc)
	# Center roll-out guide line leading North from Hangar to Apron
	_st_box(st_details, Vector3(c.x, fy, c.z - 2.0), Vector3(0.18, 0.014, 11.2), c_yellow)

	# ---- Hangar Interior Prop 1: Spare Wing Rack along West wall (x = -124.8, z = -273.0) ----
	var wr := Vector3(-124.8, GROUND_Y, -273.0)
	for rz: float in [-1.8, 0.0, 1.8]:
		_st_box(st_details, wr + Vector3(0.0, 1.15, rz), Vector3(0.10, 2.30, 0.10), c_blue)
		_st_box(st_details, wr + Vector3(0.35, 0.08, rz), Vector3(0.85, 0.14, 0.14), c_blue)
		_st_box(st_details, wr + Vector3(0.40, 0.85, rz), Vector3(0.76, 0.08, 0.08), c_blue)
		_st_box(st_details, wr + Vector3(0.40, 1.65, rz), Vector3(0.76, 0.08, 0.08), c_blue)
	# 2 Sleek white-grey replacement UAV wings resting on the rack
	_st_box(st_details, wr + Vector3(0.42, 0.98, 0.0), Vector3(0.58, 0.08, 4.30), c_uav_white)
	_st_box(st_details, wr + Vector3(0.42, 1.78, 0.0), Vector3(0.54, 0.08, 4.30), c_uav_white)

	# ---- Hangar Interior Prop 2: Tool Cabinets & Maintenance Benches along South back wall ----
	for tx: float in [-122.4, -120.2, -110.2, -108.0]:
		var cab_col := c_red if int(absf(tx)) % 2 == 0 else c_blue
		_st_box(st_details, Vector3(tx, GROUND_Y + 0.62, -266.65), Vector3(1.55, 1.24, 0.72), cab_col)
		_st_box(st_details, Vector3(tx, GROUND_Y + 1.26, -266.65), Vector3(1.62, 0.06, 0.78), c_plinth)
		for dy: float in [0.35, 0.68, 1.00]:
			_st_box(st_details, Vector3(tx, GROUND_Y + dy, -267.02), Vector3(1.26, 0.05, 0.04), c_steel_mid)

	# ---- Hangar Interior Prop 3: Compact Yellow Electric Tow Tractor along East bay (-108.4, -273.5) ----
	var tt := Vector3(-108.4, GROUND_Y, -273.5)
	_st_box(st_details, tt + Vector3(0.0, 0.44, 0.0), Vector3(1.25, 0.48, 2.45), c_yellow)
	_st_box(st_details, tt + Vector3(0.0, 0.76, -0.58), Vector3(1.18, 0.34, 1.05), c_yellow)
	_st_box(st_details, tt + Vector3(0.0, 0.84, 0.32), Vector3(0.54, 0.44, 0.50), c_black) # Operator seat
	_st_cylinder(st_details, tt + Vector3(0.0, 0.96, -0.14), 0.04, 0.05, 0.56, c_black, 6) # Steering column
	_st_cylinder(st_details, tt + Vector3(0.0, 1.22, -0.12), 0.19, 0.19, 0.05, c_black, 8) # Steering wheel
	_st_box(st_details, tt + Vector3(0.0, 0.24, -1.65), Vector3(0.10, 0.08, 0.95), c_red)  # Front UAV towbar
	for wx: float in [-0.62, 0.62]:
		for wz: float in [-0.78, 0.78]:
			_st_cylinder_x(st_details, tt + Vector3(wx, 0.24, wz), 0.24, 0.22, c_black, 10)


# ==============================================================================
# 3C. UAV BATTALION BARRACKS EXTERIOR (uav_barracks, interior #22)
#     Center (-146.0, 2.52, -270.0), size 16m x 11m x 4.6m
#     Matching red-tile island roof, front veranda with potted plants & bench!
# ==============================================================================

func _build_uav_barracks_exterior(st_details: SurfaceTool) -> void:
	var c := Vector3(-146.0, GROUND_Y, -270.0)
	var m_cream := WorldBuilderUtils.get_mat("stucco_cream")
	var m_roof := WorldBuilderUtils.get_mat("roof_red")
	var c_white := Color(0.92, 0.93, 0.94)
	var c_plinth := Color(0.66, 0.68, 0.70)
	var c_glass := Color(0.14, 0.27, 0.40)
	var c_shutter := Color(0.22, 0.46, 0.39)
	var c_wood := Color(0.56, 0.38, 0.24)
	var c_gold := Color(0.92, 0.76, 0.20)
	var c_pot := Color(0.68, 0.34, 0.20)
	var c_leaf := Color(0.20, 0.48, 0.24)
	var c_inox := Color(0.76, 0.80, 0.84)

	# Main 16m x 4.6m x 11m Barracks Block
	WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 2.30, 0.0), Vector3(16.0, 4.60, 11.0), m_cream, false, true)
	_add_combined_box_collider(c + Vector3(0.0, 2.30, 0.0), Vector3(16.0, 4.60, 11.0), 0.0)
	occluder_boxes.append(AABB(c + Vector3(-7.6, 0.0, -5.1), Vector3(15.2, 4.4, 10.2)))

	# Matching Vietnamese Red Clay Tile Hipped Island Roof
	_add_hip_roof_clean(_buildings_root, c + Vector3(0.0, 4.60, 0.0), 16.0, 11.0, 2.15, 0.95, m_roof, st_details)

	# Ground plinth & corner pilasters
	_st_box(st_details, c + Vector3(0.0, 0.24, 0.0), Vector3(16.20, 0.48, 11.20), c_plinth)
	for sx: float in [-8.0, 8.0]:
		for sz: float in [-5.5, 5.5]:
			_st_box(st_details, c + Vector3(sx, 2.30, sz), Vector3(0.32, 4.60, 0.32), c_white)

	# South Entrance Doorway Framing at (-146.0, 2.52, -264.5) -> keeps (-146.0, 2.65, -261.8) 100% clear!
	_add_vc_doorway(st_details, c + Vector3(0.0, 0.0, 5.50), 2.10, 2.50, c_white, c_wood, c_glass, c_gold, c_plinth)

	# Front Veranda (non-colliding low porch slab + slender columns + red-tile awning + bench + 4 potted plants!)
	_st_box(st_details, c + Vector3(0.0, 0.06, 6.28), Vector3(14.8, 0.12, 1.56), c_plinth)
	# Sloped red-tile veranda canopy roof (cast_shadow = true so it shares the roof_red PBR batch -> 0 extra DC!)
	var v_canopy := WorldBuilderUtils.add_box(_buildings_root, c + Vector3(0.0, 3.18, 6.38), Vector3(15.2, 0.14, 1.95), m_roof, false, true)
	v_canopy.rotation.x = 0.20
	# Veranda columns flanking doorway cleanly (center x in [-148.5, -143.5] wide open!)
	for cx: float in [-6.8, -2.6, 2.6, 6.8]:
		_st_cylinder(st_details, c + Vector3(cx, 1.52, 6.96), 0.11, 0.13, 2.95, c_white, 8)
		_st_box(st_details, c + Vector3(cx, 0.18, 6.96), Vector3(0.34, 0.24, 0.34), c_plinth)

	# Veranda Wooden Bench on West wing (c.x - 4.7 = -150.7, z = -263.75, strictly clear of door return!)
	var bn := c + Vector3(-4.7, 0.12, 6.18)
	_st_box(st_details, bn + Vector3(0.0, 0.44, 0.0), Vector3(2.15, 0.08, 0.50), c_wood)
	_st_box(st_details, bn + Vector3(0.0, 0.78, -0.22), Vector3(2.15, 0.38, 0.07), c_wood)
	for lx: float in [-0.88, 0.88]:
		_st_box(st_details, bn + Vector3(lx, 0.22, 0.0), Vector3(0.10, 0.44, 0.46), c_plinth)

	# 4 Terracotta Potted Plants flanking veranda posts
	for px: float in [-6.1, -2.1, 2.1, 6.1]:
		var pp := c + Vector3(px, 0.12, 6.72)
		_st_cylinder(st_details, pp + Vector3(0.0, 0.24, 0.0), 0.28, 0.20, 0.48, c_pot, 8)
		_st_sphere(st_details, pp + Vector3(0.0, 0.68, 0.0), 0.38, c_leaf, 8, 5)
		_st_sphere(st_details, pp + Vector3(0.14, 0.84, 0.06), 0.24, Color(0.26, 0.56, 0.28), 7, 4)

	# Shuttered Vietnamese coastal windows on all 4 facades
	for wx: float in [-5.4, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.05, 5.52), 0.0, 1.70, 1.35, c_white, c_glass, true, c_shutter)
	for wx: float in [-5.4, -1.8, 1.8, 5.4]:
		_add_vc_window(st_details, c + Vector3(wx, 2.15, -5.52), PI, 1.70, 1.35, c_white, c_glass, true, c_shutter)
	for wz: float in [-2.6, 2.6]:
		_add_vc_window(st_details, c + Vector3(-8.02, 2.15, wz), -PI * 0.5, 1.65, 1.35, c_white, c_glass, true, c_shutter)
		_add_vc_window(st_details, c + Vector3( 8.02, 2.15, wz),  PI * 0.5, 1.65, 1.35, c_white, c_glass, true, c_shutter)

	# Rooftop stainless water tank behind ridge (North slope side)
	_st_cylinder_x(st_details, c + Vector3(5.2, 5.18, -3.4), 0.48, 1.65, c_inox, 10)
	_st_box(st_details, c + Vector3(5.2, 4.72, -3.4), Vector3(1.20, 0.45, 0.72), c_plinth)


# ==============================================================================
# 3D. UAV APRON MARKINGS & 3 PARKED MALE UAVs (UAV-02, UAV-03, UAV-04)
# ==============================================================================

func _build_uav_apron_markings(st_details: SurfaceTool) -> void:
	var c_yellow := Color(0.92, 0.76, 0.16)
	var c_white := Color(0.90, 0.91, 0.92)
	var my := GROUND_Y + 0.018

	# Horizontal taxiway stripe connecting all 3 UAV parking pads + Hangar lead-in
	_st_box(st_details, Vector3(-116.0, my, -304.2), Vector3(48.0, 0.014, 0.24), c_yellow)
	# Link from Apron East end (-92, -304.2) toward West Runway Taxiway (-54)
	_st_box(st_details, Vector3(-73.0, my, -304.2), Vector3(38.0, 0.014, 0.24), c_yellow)

	# 3 Marked Yellow U/H Parking Pads at (-96, -296), (-116, -296), (-136, -296)
	for pad_pos: Vector3 in PARKED_UAV_POSITIONS:
		var px := pad_pos.x
		var pz := pad_pos.z
		# Outer pad boundary frame (10.6m x 8.0m)
		_st_box(st_details, Vector3(px, my, pz - 4.0), Vector3(10.6, 0.014, 0.22), c_yellow)
		_st_box(st_details, Vector3(px, my, pz + 4.0), Vector3(10.6, 0.014, 0.22), c_yellow)
		_st_box(st_details, Vector3(px - 5.3, my, pz), Vector3(0.22, 0.014, 8.0), c_yellow)
		_st_box(st_details, Vector3(px + 5.3, my, pz), Vector3(0.22, 0.014, 8.0), c_yellow)
		# Bold yellow 'U' (UAV Stand) marking in pad center + North nose-wheel stop T-bar
		_st_box(st_details, Vector3(px - 1.35, my, pz + 0.2), Vector3(0.42, 0.016, 3.2), c_yellow)
		_st_box(st_details, Vector3(px + 1.35, my, pz + 0.2), Vector3(0.42, 0.016, 3.2), c_yellow)
		_st_box(st_details, Vector3(px, my, pz + 1.65), Vector3(3.12, 0.016, 0.42), c_yellow)
		# White nose-gear stop line & lead-out centerline to North taxi lane
		_st_box(st_details, Vector3(px, my, pz - 1.85), Vector3(1.80, 0.016, 0.20), c_white)
		_st_box(st_details, Vector3(px, my, pz - 6.10), Vector3(0.18, 0.014, 4.2), c_yellow)


func _build_parked_uavs() -> void:
	# Sleek MALE Reconnaissance UAV mesh WITH yellow wheel chocks & static 3-blade rear pusher prop
	var parked_mesh := _build_male_uav_mesh(true, true)
	_parked_uav_xforms.clear()
	var rot_north := Basis(Vector3.UP, PI) # Local +Z nose -> World -Z (North toward runway!)
	for p: Vector3 in PARKED_UAV_POSITIONS:
		_parked_uav_xforms.append(Transform3D(rot_north, p))
	WorldBuilderUtils.create_multimesh(self, "ParkedUAVsMultiMesh", parked_mesh, _parked_uav_xforms, true, 0.0)


# ==============================================================================
# 3E. AUTONOMOUS PATROL UAV-01 + LIVE CAMERA + 3D PROCEDURAL PROP AUDIO
# ==============================================================================

func _build_autonomous_uav01() -> void:
	_uav01_root = Node3D.new()
	_uav01_root.name = "PatrolUAV01"
	_uav01_root.position = UAV01_HANGAR_POS
	_uav01_root.rotation.y = UAV01_HANGAR_YAW
	add_child(_uav01_root)

	# 1. Airframe (1 DC, cast_shadow = OFF per Metal 60 FPS guardrail for airborne UAV-01!)
	var airframe_mesh := _build_male_uav_mesh(false, false)
	var airframe_mi := MeshInstance3D.new()
	airframe_mi.name = "UAV01Airframe"
	airframe_mi.mesh = airframe_mesh
	airframe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_uav01_root.add_child(airframe_mi)

	# 2. Fast-Spinning Rear 3-Blade Pusher Propeller (1 DC, cast_shadow = OFF)
	_uav01_prop_pivot = Node3D.new()
	_uav01_prop_pivot.name = "UAV01PropPivot"
	_uav01_prop_pivot.position = Vector3(0.0, 1.00, -2.72)
	_uav01_root.add_child(_uav01_prop_pivot)

	var st_prop := SurfaceTool.new()
	st_prop.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_uav_pusher_prop(st_prop, Vector3.ZERO)
	st_prop.generate_normals()
	var prop_mesh: ArrayMesh = st_prop.commit()
	prop_mesh.surface_set_material(0, _m_vc_uav)
	var prop_mi := MeshInstance3D.new()
	prop_mi.name = "UAV01Prop"
	prop_mi.mesh = prop_mesh
	prop_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_uav01_prop_pivot.add_child(prop_mi)

	# 3. Emissive Wingtip Nav Lights + Tail White Strobe (ALL 3 in 1 DC via HDR shader, 0 dynamic lights!)
	# Local nose is +Z, +Y up => Port (left) is +X, Starboard (right) is -X!
	var st_nav := SurfaceTool.new()
	st_nav.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_sphere(st_nav, Vector3( 4.42, 1.38, -0.22), 0.14, Color(1.0, 0.14, 0.10, 1.0), 8, 5) # Port RED (alpha=1 steady)
	_st_sphere(st_nav, Vector3(-4.42, 1.38, -0.22), 0.14, Color(0.10, 1.0, 0.34, 1.0), 8, 5) # Starboard GREEN (alpha=1 steady)
	_st_sphere(st_nav, Vector3( 0.00, 1.56, -2.52), 0.15, Color(1.0, 0.98, 0.92, 0.0), 8, 5) # Tail WHITE STROBE (alpha=0 strobed)
	st_nav.generate_normals()
	var nav_mesh: ArrayMesh = st_nav.commit()
	nav_mesh.surface_set_material(0, _m_uav_nav_shader)
	_uav01_nav_mesh = MeshInstance3D.new()
	_uav01_nav_mesh.name = "UAV01NavLights"
	_uav01_nav_mesh.mesh = nav_mesh
	_uav01_nav_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_uav01_root.add_child(_uav01_nav_mesh)

	# 4. UAVLiveCamera attached under EO/IR gimbal turret (current = false, Layer 1!)
	_uav01_camera = Camera3D.new()
	_uav01_camera.name = "UAVLiveCamera"
	_uav01_camera.current = false
	_uav01_camera.fov = 58.0
	_uav01_camera.near = 0.25
	_uav01_camera.far = 2000.0
	_uav01_camera.cull_mask = 1
	_uav01_camera.position = Vector3(0.0, 0.10, 1.78)
	_uav01_root.add_child(_uav01_camera)

	# 5. Soft Procedural 3D UAV Pusher-Propeller Buzz (AudioStreamPlayer3D, max_distance = 220m, skipped headless)
	_uav01_audio = AudioStreamPlayer3D.new()
	_uav01_audio.name = "UAV01PropAudio3D"
	_uav01_audio.max_distance = 220.0
	_uav01_audio.unit_size = 24.0
	_uav01_audio.volume_db = -14.0
	_uav01_audio.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	if not _is_headless:
		_uav01_prop_wav = _gen_uav_prop_buzz_wav(1.25)
		_uav01_audio.stream = _uav01_prop_wav
	_uav01_root.add_child(_uav01_audio)


# ==============================================================================
# SLEEK MALE RECONNAISSANCE UAV PROCEDURAL SCULPTOR
# Length = 5.4m (z in [-2.70, +2.70], nose +Z), Wingspan = 8.8m (x in [-4.40, +4.40]),
# V-Tail, Rear Pusher Prop, Spherical EO/IR Nose Turret, Tricycle Gear + Red/Gold-Star Roundels!
# ==============================================================================

func _build_male_uav_mesh(include_chocks: bool, include_static_prop: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var c_body := Color(0.86, 0.89, 0.92)      # Sleek naval white-grey composite
	var c_belly := Color(0.56, 0.61, 0.66)     # Tactical grey belly & trim
	var c_dark := Color(0.16, 0.19, 0.22)      # EO/IR turret housing, tires, intake
	var c_lens := Color(0.08, 0.22, 0.36)      # Glossy sapphire EO/IR optics
	var c_red := Color(0.82, 0.12, 0.11)       # Vietnamese Air/Naval insignia red
	var c_gold := Color(0.96, 0.80, 0.18)      # 5-pointed gold star
	var c_chock := Color(0.95, 0.78, 0.12)     # Yellow wheel chocks
	var c_strut := Color(0.36, 0.40, 0.44)     # Landing gear steel struts

	# 1. Streamlined 8-station lofted MALE fuselage (length = 5.40m: z = +2.70 nose -> -2.70 tail)
	# Each station: [z, rx_half_width, y_bottom, y_top]
	var stations: Array[Array] = [
		[ 2.70, 0.04, 0.94, 1.00], # Pointed nose tip
		[ 2.30, 0.24, 0.82, 1.18], # Nose cone flare
		[ 1.65, 0.36, 0.76, 1.46], # Bulbous forward SATCOM radome hump!
		[ 0.85, 0.35, 0.76, 1.38], # Mid-forward avionics bay
		[ 0.00, 0.32, 0.78, 1.24], # Wing root fairing
		[-1.05, 0.25, 0.82, 1.16], # Tapered aft fuselage
		[-2.20, 0.18, 0.86, 1.12], # Engine nacelle
		[-2.70, 0.08, 0.94, 1.06], # Rear pusher spinner housing
	]
	var ring_segs := 10
	var rings: Array[Array] = []
	for s_arr: Array in stations:
		var sz: float = float(s_arr[0])
		var rx: float = float(s_arr[1])
		var yb: float = float(s_arr[2])
		var yt: float = float(s_arr[3])
		var ym := (yb + yt) * 0.5
		var ry := (yt - yb) * 0.5
		var ring: Array[Vector3] = []
		for ri in range(ring_segs):
			var a := (float(ri) / float(ring_segs)) * TAU
			ring.append(Vector3(cos(a) * rx, ym + sin(a) * ry, sz))
		rings.append(ring)

	for si in range(rings.size() - 1):
		var r0: Array = rings[si]
		var r1: Array = rings[si + 1]
		var cz := (float(stations[si][0]) + float(stations[si + 1][0])) * 0.5
		for ri in range(ring_segs):
			var rn := (ri + 1) % ring_segs
			var a0: Vector3 = r0[ri]
			var a1: Vector3 = r0[rn]
			var b1: Vector3 = r1[rn]
			var b0: Vector3 = r1[ri]
			var mid := (a0 + a1 + b0 + b1) * 0.25
			var hint := Vector3(mid.x, mid.y - 1.0, mid.z - cz).normalized()
			var col := c_belly if mid.y < 0.90 else c_body
			_st_quad_col(st, a0, a1, b1, b0, hint, col)

	# Nose & tail caps
	var nose_tip := Vector3(0.0, 0.97, 2.74)
	var tail_tip := Vector3(0.0, 1.00, -2.72)
	for ri in range(ring_segs):
		var rn := (ri + 1) % ring_segs
		_st_tri_col(st, nose_tip, rings[0][rn], rings[0][ri], Vector3.BACK, c_dark)
		_st_tri_col(st, tail_tip, rings[rings.size() - 1][ri], rings[rings.size() - 1][rn], Vector3.FORWARD, c_dark)

	# Dorsal turbo-airscoop intake behind wing root
	_st_box(st, Vector3(0.0, 1.24, -1.35), Vector3(0.24, 0.16, 0.72), c_belly)
	_st_box(st, Vector3(0.0, 1.24, -0.98), Vector3(0.20, 0.12, 0.04), c_dark)

	# 2. High-Aspect-Ratio 8.8m Tapered Wings (x in [-4.40, +4.40]) + Canted Winglets
	for side: float in [-1.0, 1.0]:
		var x_root := side * 0.26
		var x_tip := side * 4.40
		var y_root := 0.94
		var y_tip := 1.12 # Graceful subtle dihedral
		# Root chord [z_le=+0.45, z_te=-0.42], Tip chord [z_le=-0.02, z_te=-0.38]
		var r_le_t := Vector3(x_root, y_root + 0.06,  0.45)
		var r_te_t := Vector3(x_root, y_root + 0.03, -0.42)
		var r_le_b := Vector3(x_root, y_root - 0.04,  0.45)
		var r_te_b := Vector3(x_root, y_root - 0.02, -0.42)

		var t_le_t := Vector3(x_tip, y_tip + 0.035, -0.02)
		var t_te_t := Vector3(x_tip, y_tip + 0.020, -0.38)
		var t_le_b := Vector3(x_tip, y_tip - 0.025, -0.02)
		var t_te_b := Vector3(x_tip, y_tip - 0.015, -0.38)

		# Upper wing skin, lower wing skin, leading edge, trailing edge
		_st_quad_col(st, r_le_t, t_le_t, t_te_t, r_te_t, Vector3.UP, c_body)
		_st_quad_col(st, r_le_b, r_te_b, t_te_b, t_le_b, Vector3.DOWN, c_belly)
		_st_quad_col(st, r_le_t, r_le_b, t_le_b, t_le_t, Vector3.BACK, c_belly)
		_st_quad_col(st, r_te_t, t_te_t, t_te_b, r_te_b, Vector3.FORWARD, c_belly)

		# Upturned canted wingtip winglet (rises +0.34m)
		var wl_le := Vector3(x_tip + side * 0.06, y_tip + 0.34, -0.14)
		var wl_te := Vector3(x_tip + side * 0.06, y_tip + 0.32, -0.42)
		_st_quad_col(st, t_le_t, wl_le, wl_te, t_te_t, Vector3(side, 0.2, 0.0), c_body)
		_st_quad_col(st, t_te_t, wl_te, wl_le, t_le_t, Vector3(-side, 0.2, 0.0), c_belly)

		# Crisp Vietnamese Air/Naval Red Roundel + 5-Pointed Gold Star on upper wing surface!
		var frac_ins := 0.54
		var ix := lerpf(x_root, x_tip, frac_ins)
		var iy := lerpf(y_root + 0.055, y_tip + 0.035, frac_ins) + 0.012
		var iz := lerpf(0.02, -0.20, frac_ins)
		_st_disc(st, Vector3(ix, iy, iz), 0.23, Vector3.UP, c_red, 12)
		_st_star5(st, Vector3(ix, iy + 0.008, iz), 0.16, 0.065, Vector3.UP, c_gold)

	# Fuselage flank insignia stars (Port +X and Starboard -X)
	for side: float in [-1.0, 1.0]:
		var n_side := Vector3(side, 0.0, 0.0)
		_st_disc(st, Vector3(side * 0.34, 1.06, 0.65), 0.13, n_side, c_red, 10)
		_st_star5(st, Vector3(side * 0.348, 1.06, 0.65), 0.095, 0.038, n_side, c_gold)

	# 3. Sleek Upward V-Tail Stabilizers (span 2.2m, canted 40 deg) + Ventral Tail Fin
	for side: float in [-1.0, 1.0]:
		var vr0 := Vector3(side * 0.12, 1.04, -1.96)
		var vr1 := Vector3(side * 0.10, 1.04, -2.56)
		var vt0 := Vector3(side * 1.12, 1.82, -2.28)
		var vt1 := Vector3(side * 1.12, 1.80, -2.62)
		var th := Vector3(0.0, 0.045, 0.0)
		_st_quad_col(st, vr0 + th, vt0 + th, vt1 + th, vr1 + th, Vector3(-side * 0.6, 0.8, 0.0), c_body)
		_st_quad_col(st, vr0, vr1, vt1, vt0, Vector3(side * 0.6, -0.8, 0.0), c_belly)
		_st_quad_col(st, vr0 + th, vr0, vt0, vt0 + th, Vector3.BACK, c_red)
		_st_quad_col(st, vt0 + th, vt0, vt1, vt1 + th, Vector3(side, 0.4, 0.0), c_belly)
	# Ventral prop-guard tail fin
	_st_box(st, Vector3(0.0, 0.70, -2.30), Vector3(0.05, 0.42, 0.56), c_belly)

	# 4. Spherical EO/IR Electro-Optical Sensor Turret under the forward nose
	_st_cylinder(st, Vector3(0.0, 0.72, 1.78), 0.11, 0.13, 0.18, c_strut, 8)
	_st_sphere(st, Vector3(0.0, 0.52, 1.78), 0.21, c_dark, 10, 6)
	# Forward sapphire optical lens dome protruding gently at +Z
	_st_sphere(st, Vector3(0.0, 0.50, 1.94), 0.09, c_lens, 8, 4)

	# 5. Tricycle Landing Gear (resting cleanly flush at y = 0.0!)
	# Nose gear strut + wheel
	_st_cylinder(st, Vector3(0.0, 0.44, 1.32), 0.032, 0.032, 0.66, c_strut, 6)
	_st_cylinder_x(st, Vector3(0.0, 0.13, 1.32), 0.13, 0.11, c_dark, 10)
	# Main twin gear struts + wheels
	for side: float in [-1.0, 1.0]:
		var top_p := Vector3(side * 0.26, 0.82, -0.34)
		var bot_p := Vector3(side * 0.82, 0.15, -0.34)
		_st_beam(st, top_p, bot_p, 0.055, 0.065, c_strut)
		_st_cylinder_x(st, Vector3(side * 0.86, 0.15, -0.34), 0.15, 0.14, c_dark, 10)

	# Optional yellow wheel chocks (fore & aft of main & nose tires on parked UAV-02/03/04!)
	if include_chocks:
		for ch_z: float in [1.14, 1.50]:
			_st_box(st, Vector3(0.0, 0.045, ch_z), Vector3(0.22, 0.09, 0.10), c_chock)
		for side: float in [-1.0, 1.0]:
			for ch_z: float in [-0.54, -0.14]:
				_st_box(st, Vector3(side * 0.86, 0.05, ch_z), Vector3(0.26, 0.10, 0.11), c_chock)

	# Optional static 3-blade rear pusher propeller (parked UAVs)
	if include_static_prop:
		_append_uav_pusher_prop(st, Vector3(0.0, 1.00, -2.72))

	st.generate_normals()
	var arr_mesh: ArrayMesh = st.commit()
	arr_mesh.surface_set_material(0, _m_vc_uav)
	return arr_mesh


func _append_uav_pusher_prop(st: SurfaceTool, center: Vector3) -> void:
	var c_hub := Color(0.20, 0.22, 0.25)
	var c_blade := Color(0.14, 0.16, 0.18)
	var c_tip := Color(0.96, 0.78, 0.14)
	# Spinner cone facing -Z
	_st_sphere(st, center + Vector3(0.0, 0.0, -0.04), 0.11, c_hub, 8, 5)
	for bi in range(3):
		var ang := (float(bi) / 3.0) * TAU + 0.35
		var dir := Vector3(cos(ang), sin(ang), 0.0)
		var perp := Vector3(-sin(ang), cos(ang), 0.0)
		var b_mid := center + dir * 0.30
		var b_tip := center + dir * 0.54
		_st_beam_oriented(st, center + dir * 0.06, b_mid + dir * 0.18, perp * 0.052, Vector3(0.0, 0.0, 0.018), c_blade)
		_st_beam_oriented(st, b_mid + dir * 0.18, b_tip, perp * 0.040, Vector3(0.0, 0.0, 0.015), c_tip)


func _build_barrier_arm_mesh(arm_length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_red := Color(0.84, 0.14, 0.12)
	var c_white := Color(0.95, 0.96, 0.97)
	var c_dark := Color(0.22, 0.25, 0.28)
	var c_yellow := Color(0.94, 0.78, 0.14)

	# Counterweight block behind pivot (-X)
	_st_box(st, Vector3(-0.42, 0.0, 0.0), Vector3(0.74, 0.16, 0.14), c_dark)
	_st_box(st, Vector3(-0.72, 0.0, 0.0), Vector3(0.22, 0.22, 0.18), c_yellow)
	# Alternating crisp red-white barrier boom extending along +X from 0 to arm_length
	var stripe_n := 10
	var seg_w := arm_length / float(stripe_n)
	for i in range(stripe_n):
		var sx := (float(i) + 0.5) * seg_w
		var col := c_red if (i % 2 == 0) else c_white
		_st_box(st, Vector3(sx, 0.0, 0.0), Vector3(seg_w + 0.005, 0.11, 0.065), col)
	# End bumper cap
	_st_box(st, Vector3(arm_length + 0.04, 0.0, 0.0), Vector3(0.08, 0.13, 0.08), c_red)

	st.generate_normals()
	var arr_mesh: ArrayMesh = st.commit()
	arr_mesh.surface_set_material(0, _m_vc_details)
	return arr_mesh


# ==============================================================================
# PROCEDURAL 16-BIT PCM 3D UAV PUSHER-PROPELLER AUDIO (ZERO EXTERNAL FILES)
# ==============================================================================

func _gen_uav_prop_buzz_wav(duration: float) -> AudioStreamWAV:
	var fade_n := int(UAV_AUDIO_FADE_SEC * float(UAV_AUDIO_SAMPLE_RATE))
	var base_n := int(duration * float(UAV_AUDIO_SAMPLE_RATE))
	var n := base_n + fade_n
	var samples := PackedFloat32Array()
	samples.resize(n)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20260901
	var lp := 0.0
	for i in range(n):
		var t := float(i) / float(UAV_AUDIO_SAMPLE_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.14
		# Soft high-RPM pusher-prop buzz (136Hz fundamental + 272Hz + 408Hz + airy prop wash)
		var buzz := (
			sin(TAU * 136.0 * t) * 0.28
			+ sin(TAU * 272.0 * t) * 0.22
			+ sin(TAU * 408.0 * t) * 0.10
			+ sin(TAU * 544.0 * t) * 0.05
		)
		var mod := 0.86 + 0.14 * sin(TAU * (3.0 / duration) * t)
		samples[i] = clampf((buzz + lp * 0.24) * mod * 0.44, -0.82, 0.82)

	# Seamless cosine crossfade tail -> head (zero loop clicks!)
	var out_n := base_n
	var buf := PackedByteArray()
	buf.resize(out_n * 2)
	for i in range(out_n):
		var s := samples[i]
		if i < fade_n:
			var u := float(i) / float(fade_n)
			var w_in := 0.5 - 0.5 * cos(PI * u)
			s = samples[i] * w_in + samples[out_n + i] * (1.0 - w_in)
		var v := clampi(int(roundf(s * 32767.0)), -32767, 32767)
		buf[i * 2] = v & 0xFF
		buf[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = UAV_AUDIO_SAMPLE_RATE
	wav.stereo = false
	wav.data = buf
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = out_n
	return wav


# ==============================================================================
# COMBINED COLLIDER & CLEAN ARCHITECTURAL GEOMETRY HELPERS
# ==============================================================================

func _add_combined_box_collider(world_pos: Vector3, box_size: Vector3, rot_y: float) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	col.position = world_pos
	col.rotation.y = rot_y
	_static_body.add_child(col)


func _add_hip_roof_clean(
	pbr_parent: Node3D,
	pos: Vector3,
	width: float,
	depth: float,
	ridge_h: float,
	overhang: float,
	roof_mat: Material,
	st_details: SurfaceTool
) -> void:
	var hx := width * 0.5 + overhang
	var hz := depth * 0.5 + overhang
	var rx := maxf(hx - hz * 0.85, 0.30)
	var eave_y := -0.05

	var rw := pos + Vector3(-rx, ridge_h, 0.0)
	var re := pos + Vector3( rx, ridge_h, 0.0)
	var c_nw := pos + Vector3(-hx, eave_y, -hz)
	var c_ne := pos + Vector3( hx, eave_y, -hz)
	var c_se := pos + Vector3( hx, eave_y,  hz)
	var c_sw := pos + Vector3(-hx, eave_y,  hz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st_quad_uv(st, rw, re, c_se, c_sw, Vector3(0.0, hz,  ridge_h), Vector2(0, 0), Vector2(hx * 0.4, 0), Vector2(hx * 0.4, hz * 0.4), Vector2(0, hz * 0.4))
	_st_quad_uv(st, re, rw, c_nw, c_ne, Vector3(0.0, hz, -ridge_h), Vector2(0, 0), Vector2(hx * 0.4, 0), Vector2(hx * 0.4, hz * 0.4), Vector2(0, hz * 0.4))
	_st_tri_uv(st, re, c_ne, c_se, Vector3( ridge_h, hx - rx, 0.0))
	_st_tri_uv(st, rw, c_sw, c_nw, Vector3(-ridge_h, hx - rx, 0.0))
	st.generate_normals()

	var roof_mesh := WorldBuilderUtils._commit_with_cpu_arrays(st, roof_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = roof_mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pbr_parent.add_child(mi)

	# White soffit slab + terracotta ridge cap & hip ribs folded into StaticDetailsMesh (0 extra DC!)
	var c_white := Color(0.92, 0.93, 0.94)
	var c_terra := Color(0.60, 0.21, 0.14)
	_st_box(st_details, pos + Vector3(0.0, eave_y - 0.07, 0.0), Vector3(hx * 2.0 - 0.04, 0.14, hz * 2.0 - 0.04), c_white)
	_st_box(st_details, pos + Vector3(0.0, ridge_h + 0.06, 0.0), Vector3(rx * 2.0 + 0.24, 0.20, 0.26), c_terra)
	_st_beam(st_details, rw + Vector3(0.0, 0.05, 0.0), c_sw + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)
	_st_beam(st_details, rw + Vector3(0.0, 0.05, 0.0), c_nw + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)
	_st_beam(st_details, re + Vector3(0.0, 0.05, 0.0), c_se + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)
	_st_beam(st_details, re + Vector3(0.0, 0.05, 0.0), c_ne + Vector3(0.0, 0.05, 0.0), 0.16, 0.14, c_terra)


func _add_vc_window(
	st: SurfaceTool,
	pos: Vector3,
	rot_y: float,
	w: float,
	h: float,
	c_frame: Color,
	c_glass: Color,
	with_shutters: bool = false,
	c_shutter: Color = Color(0.22, 0.46, 0.39)
) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	_st_box_xf(st, xf, Vector3(0.0, -h * 0.5 - 0.05, 0.08), Vector3(w + 0.22, 0.10, 0.18), c_frame)
	_st_box_xf(st, xf, Vector3(0.0,  h * 0.5 + 0.05, 0.07), Vector3(w + 0.18, 0.10, 0.15), c_frame)
	_st_box_xf(st, xf, Vector3(-w * 0.5 - 0.04, 0.0, 0.06), Vector3(0.08, h, 0.12), c_frame)
	_st_box_xf(st, xf, Vector3( w * 0.5 + 0.04, 0.0, 0.06), Vector3(0.08, h, 0.12), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, 0.0, 0.03), Vector3(w - 0.02, h - 0.02, 0.04), c_glass)
	_st_box_xf(st, xf, Vector3(0.0, 0.0, 0.06), Vector3(0.05, h - 0.02, 0.04), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, h * 0.14, 0.06), Vector3(w - 0.02, 0.05, 0.04), c_frame)
	if with_shutters:
		var sw := clampf(w * 0.32, 0.36, 0.56)
		for sx: float in [-1.0, 1.0]:
			var sh_x := sx * (w * 0.5 + 0.08 + sw * 0.5 + 0.02)
			_st_box_xf(st, xf, Vector3(sh_x, 0.0, 0.055), Vector3(sw, h - 0.04, 0.05), c_shutter)


func _add_vc_doorway(
	st: SurfaceTool,
	pos: Vector3,
	w: float,
	h: float,
	c_frame: Color,
	c_leaf: Color,
	c_glass: Color,
	c_gold: Color,
	c_step: Color
) -> void:
	# Flush on south exterior wall (+Z outward), projecting <= 0.55m -> door return spot 100% clear!
	var xf := Transform3D(Basis.IDENTITY, pos)
	var base_y := 0.10
	var leaf_h := h - 0.32
	_st_box_xf(st, xf, Vector3(-w * 0.5 - 0.07, base_y + h * 0.5, 0.08), Vector3(0.14, h, 0.16), c_frame)
	_st_box_xf(st, xf, Vector3( w * 0.5 + 0.07, base_y + h * 0.5, 0.08), Vector3(0.14, h, 0.16), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, base_y + h + 0.09, 0.10), Vector3(w + 0.42, 0.18, 0.22), c_frame)
	_st_box_xf(st, xf, Vector3(0.0, base_y + leaf_h + 0.18, 0.05), Vector3(w - 0.06, 0.24, 0.04), c_glass)
	var lw := w * 0.5 - 0.03
	for sx: float in [-1.0, 1.0]:
		var lx := sx * (w * 0.25)
		_st_box_xf(st, xf, Vector3(lx, base_y + leaf_h * 0.5, 0.055), Vector3(lw, leaf_h, 0.055), c_leaf)
		_st_box_xf(st, xf, Vector3(lx, base_y + leaf_h * 0.66, 0.090), Vector3(lw * 0.58, leaf_h * 0.36, 0.025), c_glass)
		_st_box_xf(st, xf, Vector3(sx * 0.11, base_y + 1.02, 0.115), Vector3(0.04, 0.26, 0.05), c_gold)
	# Compact 2-tier visual entry steps (projects only 0.52m!)
	_st_box_xf(st, xf, Vector3(0.0, 0.08, 0.20), Vector3(w + 0.52, 0.16, 0.40), c_step)
	_st_box_xf(st, xf, Vector3(0.0, 0.04, 0.42), Vector3(w + 0.78, 0.08, 0.24), c_step)
	# Overhead flat protective canopy lintel (y > 2.8m)
	_st_box_xf(st, xf, Vector3(0.0, base_y + h + 0.26, 0.48), Vector3(w + 0.90, 0.14, 0.96), c_leaf)


func _st_parabolic_dish(
	st: SurfaceTool,
	center: Vector3,
	rot: Basis,
	radius: float,
	depth: float,
	segs: int,
	c_dish: Color,
	c_feed: Color
) -> void:
	var xf := Transform3D(rot, center)
	var rings := 3
	var pts: Array[Array] = []
	for ri in range(rings + 1):
		var frac := float(ri) / float(rings)
		var r := radius * frac
		var z_off := depth * frac * frac
		var ring: Array[Vector3] = []
		for si in range(segs):
			var a := (float(si) / float(segs)) * TAU
			ring.append(xf * Vector3(cos(a) * r, sin(a) * r, z_off))
		pts.append(ring)

	var fwd_w := (rot * Vector3.BACK).normalized()
	for ri in range(rings):
		for si in range(segs):
			var sn := (si + 1) % segs
			var a0: Vector3 = pts[ri][si]
			var a1: Vector3 = pts[ri][sn]
			var b1: Vector3 = pts[ri + 1][sn]
			var b0: Vector3 = pts[ri + 1][si]
			_st_quad_col(st, a0, a1, b1, b0, fwd_w, c_dish)
			_st_quad_col(st, a1, a0, b0, b1, -fwd_w, c_feed)

	# Feedhorn tripod struts + receiver cap
	var feed_p := xf * Vector3(0.0, 0.0, depth * 1.85)
	_st_sphere(st, feed_p, 0.14, c_feed, 8, 4)
	for ti in range(3):
		var a := (float(ti) / 3.0) * TAU
		var rim_p := xf * Vector3(cos(a) * radius * 0.78, sin(a) * radius * 0.78, depth * 0.62)
		_st_beam(st, rim_p, feed_p, 0.035, 0.035, c_feed)


# ==============================================================================
# LOW-LEVEL SURFACETOOL VERTEX-COLOR PRIMITIVES (OUTWARD WINDING GUARANTEED)
# ==============================================================================

func _st_tri_uv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(hint) >= 0.0:
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(c)
	else:
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a)
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(c)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b)


func _st_quad_uv(
	st: SurfaceTool,
	p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3,
	hint: Vector3,
	uv00: Vector2, uv10: Vector2, uv11: Vector2, uv01: Vector2
) -> void:
	var n := (p11 - p00).cross(p10 - p00)
	if n.dot(hint) >= 0.0:
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv10); st.add_vertex(p10)
		st.set_uv(uv11); st.add_vertex(p11)
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv11); st.add_vertex(p11)
		st.set_uv(uv01); st.add_vertex(p01)
	else:
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv11); st.add_vertex(p11)
		st.set_uv(uv10); st.add_vertex(p10)
		st.set_uv(uv00); st.add_vertex(p00)
		st.set_uv(uv01); st.add_vertex(p01)
		st.set_uv(uv11); st.add_vertex(p11)


func _st_tri_col(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, col: Color) -> void:
	var n := (c - a).cross(b - a)
	st.set_color(col)
	if n.dot(hint) >= 0.0:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
	else:
		st.add_vertex(a)
		st.add_vertex(c)
		st.add_vertex(b)


func _st_quad_col(
	st: SurfaceTool,
	p00: Vector3, p10: Vector3, p11: Vector3, p01: Vector3,
	hint: Vector3,
	col: Color
) -> void:
	_st_tri_col(st, p00, p10, p11, hint, col)
	_st_tri_col(st, p00, p11, p01, hint, col)


func _st_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	_st_box_xf(st, Transform3D.IDENTITY, center, size, col)


func _st_box_xf(st: SurfaceTool, xf: Transform3D, local_center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var b := xf.basis
	var c := xf * local_center
	var dx := b * Vector3(hx, 0.0, 0.0)
	var dy := b * Vector3(0.0, hy, 0.0)
	var dz := b * Vector3(0.0, 0.0, hz)

	var p000 := c - dx - dy - dz
	var p100 := c + dx - dy - dz
	var p110 := c + dx + dy - dz
	var p010 := c - dx + dy - dz
	var p001 := c - dx - dy + dz
	var p101 := c + dx - dy + dz
	var p111 := c + dx + dy + dz
	var p011 := c - dx + dy + dz

	_st_quad_col(st, p011, p111, p101, p001,  dz, col) # +Z
	_st_quad_col(st, p110, p010, p000, p100, -dz, col) # -Z
	_st_quad_col(st, p111, p110, p100, p101,  dx, col) # +X
	_st_quad_col(st, p010, p011, p001, p000, -dx, col) # -X
	_st_quad_col(st, p010, p110, p111, p011,  dy, col) # +Y
	_st_quad_col(st, p001, p101, p100, p000, -dy, col) # -Y


func _st_beam(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, col: Color) -> void:
	var diff := b - a
	var length := diff.length()
	if length < 0.005:
		return
	var dir := diff / length
	var up_ref := Vector3.RIGHT if absf(dir.y) > 0.95 else Vector3.UP
	var rx := up_ref.cross(dir).normalized()
	var ry := dir.cross(rx).normalized()
	var xf := Transform3D(Basis(rx, ry, dir), (a + b) * 0.5)
	_st_box_xf(st, xf, Vector3.ZERO, Vector3(w, h, length), col)


func _st_beam_oriented(st: SurfaceTool, a: Vector3, b: Vector3, half_w_vec: Vector3, half_t_vec: Vector3, col: Color) -> void:
	var a0 := a - half_w_vec + half_t_vec
	var a1 := a + half_w_vec + half_t_vec
	var b1 := b + half_w_vec + half_t_vec
	var b0 := b - half_w_vec + half_t_vec
	var a0d := a - half_w_vec - half_t_vec
	var a1d := a + half_w_vec - half_t_vec
	var b1d := b + half_w_vec - half_t_vec
	var b0d := b - half_w_vec - half_t_vec
	_st_quad_col(st, a0, a1, b1, b0,  half_t_vec, col)
	_st_quad_col(st, a1d, a0d, b0d, b1d, -half_t_vec, col)
	_st_quad_col(st, a1, a1d, b1d, b1,  half_w_vec, col)
	_st_quad_col(st, a0d, a0, b0, b0d, -half_w_vec, col)


func _st_cylinder(st: SurfaceTool, center: Vector3, top_r: float, bot_r: float, height: float, col: Color, segs: int = 8) -> void:
	var hh := height * 0.5
	var top_c := center + Vector3(0.0, hh, 0.0)
	var bot_c := center - Vector3(0.0, hh, 0.0)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var t0 := top_c + d0 * top_r
		var t1 := top_c + d1 * top_r
		var b0 := bot_c + d0 * bot_r
		var b1 := bot_c + d1 * bot_r
		_st_quad_col(st, t0, t1, b1, b0, (d0 + d1).normalized(), col)
		_st_tri_col(st, top_c, t1, t0, Vector3.UP, col)
		_st_tri_col(st, bot_c, b0, b1, Vector3.DOWN, col)


func _st_cylinder_x(st: SurfaceTool, center: Vector3, rad: float, width_x: float, col: Color, segs: int = 10) -> void:
	var hx := width_x * 0.5
	var rc := center + Vector3(hx, 0.0, 0.0)
	var lc := center - Vector3(hx, 0.0, 0.0)
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var d0 := Vector3(0.0, cos(a0), sin(a0))
		var d1 := Vector3(0.0, cos(a1), sin(a1))
		var r0 := rc + d0 * rad
		var r1 := rc + d1 * rad
		var l0 := lc + d0 * rad
		var l1 := lc + d1 * rad
		_st_quad_col(st, r0, r1, l1, l0, (d0 + d1).normalized(), col)
		_st_tri_col(st, rc, r0, r1, Vector3.RIGHT, col)
		_st_tri_col(st, lc, l1, l0, Vector3.LEFT, col)


func _st_sphere(st: SurfaceTool, center: Vector3, rad: float, col: Color, segs: int = 8, rings: int = 5) -> void:
	for ri in range(rings):
		var p0 := (float(ri) / float(rings)) * PI
		var p1 := (float(ri + 1) / float(rings)) * PI
		var y0 := cos(p0) * rad
		var r0 := sin(p0) * rad
		var y1 := cos(p1) * rad
		var r1 := sin(p1) * rad
		for si in range(segs):
			var a0 := (float(si) / float(segs)) * TAU
			var a1 := (float(si + 1) / float(segs)) * TAU
			var v00 := center + Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var v10 := center + Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var v11 := center + Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			var v01 := center + Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var hint := ((v00 + v10 + v11 + v01) * 0.25 - center).normalized()
			if ri == 0:
				_st_tri_col(st, v00, v11, v01, hint, col)
			elif ri == rings - 1:
				_st_tri_col(st, v00, v10, v01, hint, col)
			else:
				_st_quad_col(st, v00, v10, v11, v01, hint, col)


func _st_disc(st: SurfaceTool, center: Vector3, rad: float, normal: Vector3, col: Color, segs: int = 10) -> void:
	var n := normal.normalized()
	var ref := Vector3.FORWARD if absf(n.y) > 0.9 else Vector3.UP
	var u := ref.cross(n).normalized()
	var v := n.cross(u).normalized()
	for i in range(segs):
		var a0 := (float(i) / float(segs)) * TAU
		var a1 := (float(i + 1) / float(segs)) * TAU
		var p0 := center + (u * cos(a0) + v * sin(a0)) * rad
		var p1 := center + (u * cos(a1) + v * sin(a1)) * rad
		_st_tri_col(st, center, p0, p1, n, col)


func _st_star5(st: SurfaceTool, center: Vector3, outer_r: float, inner_r: float, normal: Vector3, col: Color) -> void:
	var n := normal.normalized()
	var ref := Vector3.FORWARD if absf(n.y) > 0.9 else Vector3.UP
	var u := ref.cross(n).normalized()
	var v := n.cross(u).normalized()
	for i in range(10):
		var a0 := (float(i) / 10.0) * TAU + PI * 0.5
		var a1 := (float(i + 1) / 10.0) * TAU + PI * 0.5
		var r0 := outer_r if (i % 2 == 0) else inner_r
		var r1 := outer_r if ((i + 1) % 2 == 0) else inner_r
		var p0 := center + (u * cos(a0) + v * sin(a0)) * r0
		var p1 := center + (u * cos(a1) + v * sin(a1)) * r1
		_st_tri_col(st, center, p0, p1, n, col)
