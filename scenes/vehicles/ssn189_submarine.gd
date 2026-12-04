extends Node3D
class_name SSN189Submarine

## Tàu Ngầm Kilo 636 · HQ-182 Hà Nội (Project 636.1 Varshavyanka, Metal iOS 60 FPS, 0 Outdoor Dynamic Lights)
## - Procedural cached Kilo636Builder exterior (73.8m x 9.9m, matte anechoic rubber tiles, 6 bow torpedo doors,
##   articulated bow hydroplanes, 3 retractable sail masts, fold-down railings, 7-bladed skewed bronze propeller)
## - Moored rigidly at Main Naval Pier 1 (68.0, 0.0, 16.5) facing West (-X) with ZERO wave bobbing,
##   4 taut 3D mooring lines to yellow bollards & walkable boarding gangway from (58.0, 2.85, 6.0) onto dorsal deck!
## - Instant cast-off (hides ropes & gangway) into smooth 4-point ocean wave buoyancy when propulsion engages!
## - 100% API & Save compatibility: keeps node $SSN189Submarine, save key "ssn189", GameState.sub_*,
##   all public methods (enter_vehicle, exit_vehicle, launch_torpedo, launch_vls, start_autopilot_patrol, etc.)

signal submarine_announcement(msg: String)
signal gps_pin_needed()
signal interior_walk_requested()

const BERTH_POS := Vector3(68.0, 0.0, 16.5)
const BERTH_YAW: float = PI * 0.5  # Local -Z (bow) points -X (West) parallel to Main Pier 1
const PIER_INTERACT_POS := Vector3(68.0, 2.85, 5.0)
const PIER_EXIT_POS := Vector3(68.0, 3.05, 2.0)
const DK1_CENTER := Vector2(1555.0, 1315.0)

const MAX_FORWARD_MPS: float = 16.5   # ~32 knots submerged / surface flank
const MAX_REVERSE_MPS: float = 5.8    # ~11 knots astern
const MAX_DEPTH_M: float = 360.0
const MPS_TO_KNOTS: float = 1.94384

const PATROL_WAYPOINTS: Array[Vector2] = [
	Vector2(-24.0, 42.0),
	Vector2(55.0, 195.0),
	Vector2(345.0, 255.0),
	Vector2(415.0, 95.0),
	Vector2(280.0, 145.0),
	Vector2(108.0, 118.0),
	Vector2(104.0, 28.0),
	Vector2(68.0, 16.5),
]

const NORTH_PATROL_WAYPOINTS: Array[Vector2] = [
	Vector2(-24.0, 42.0),
	Vector2(-380.0, -80.0),
	Vector2(-580.0, -760.0),
	Vector2(-420.0, -1120.0),
	Vector2(180.0, -740.0),
	Vector2(420.0, -180.0),
	Vector2(108.0, 118.0),
	Vector2(104.0, 28.0),
	Vector2(68.0, 16.5),
]

const RESCUE_WAYPOINTS: Array[Vector2] = [
	Vector2(-24.0, 42.0),
	Vector2(-240.0, 115.0),
	Vector2(-520.0, 180.0),
	Vector2(-340.0, 260.0),
	Vector2(108.0, 118.0),
	Vector2(104.0, 28.0),
	Vector2(68.0, 16.5),
]

## Public state for Inspector / external UI / AI XO integration
var autopilot_mission: bool = false
var _ap_mission_label: String = "Neo Quân Cảng"
var _ap_route_id: String = "patrol"
var _ap_route: Array[Vector2] = PATROL_WAYPOINTS
var _throttle_override: float = 0.0
var _use_throttle_override: bool = false

var _is_controlling: bool = false
var _is_walking_interior: bool = false
var _is_moored_at_berth: bool = true
var _has_cleared_berth: bool = false
var _buoyancy_blend: float = 0.0
var _player_ref: Node3D = null
var _periscope_mode: bool = false
var _floodlight_manual: int = 0  # 0 = auto (on when submerged/night), 1 = forced ON, -1 = forced OFF

var _yaw: float = BERTH_YAW
var _speed_mps: float = 0.0
var _rudder: float = 0.0
var _current_depth: float = 0.0
var _target_depth: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _reactor_power_pct: float = 18.0  # Preserved internal var name; represents Diesel-Electric / Battery Load %
var _periscope_ext: float = 0.0
var _radar_mast_ext: float = 1.0
var _snorkel_mast_ext: float = 1.0
var _anim_t: float = 0.0

# AI XO autopilot patrol state machine
var _ap_phase: int = 0  # 0=idle, 1=horn_depart, 2=patrolling, 3=docking
var _ap_wp_idx: int = 0
var _ap_timer: float = 0.0
var _horn_pulse_t: float = 0.0

var _touch_move: Vector2 = Vector2.ZERO
var _touch_rudder: float = 0.0
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.18
var _cam_idle_timer: float = 0.0
var _cam_follow_yaw: float = BERTH_YAW
var _periscope_yaw: float = 0.0
var _periscope_pitch: float = 0.0
var _rmb_looking: bool = false

var _hull_root: Node3D = null
var _hull_collider: CollisionShape3D = null
var _sail_collider: CollisionShape3D = null
var _game_state: Node = null
var _ocean_physics: Node = null
var _propeller_pivot: Node3D = null
var _periscope_mast: Node3D = null
var _radar_mast: Node3D = null
var _snorkel_mast: Node3D = null
var _deck_railings: MeshInstance3D = null
var _sail_flag: MeshInstance3D = null
var _berth_mooring_root: Node3D = null
var _floodlight_cone: MeshInstance3D = null
var _floodlight_lens_mat: StandardMaterial3D = null
var _horn_ring: MeshInstance3D = null
var _horn_ring_mat: StandardMaterial3D = null
var _surface_spray: GPUParticles3D = null

var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _periscope_cam: Camera3D = null

# Reusable weapon pools (zero runtime allocations / zero GPU leaks!)
var _vls_pool: Array[Dictionary] = []
var _torp_pool: Array[Dictionary] = []
var _vls_next_idx: int = 0
var _torp_next_idx: int = 0

var _action_buttons: Array[Dictionary] = [
	{"id": "dive", "label": "Lặn -25m"},
	{"id": "surface", "label": "Nổi mặt nước"},
	{"id": "periscope", "label": "Kính tiềm vọng"},
	{"id": "vls", "label": "Phóng Klub-S"},
	{"id": "floodlight", "label": "Đèn đáy biển"},
	{"id": "autopilot", "label": "AI Tuần tra"},
]


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	add_to_group("interactable_vehicles")
	global_position = BERTH_POS
	_yaw = BERTH_YAW
	rotation = Vector3(0.0, _yaw, 0.0)
	_is_moored_at_berth = true
	_buoyancy_blend = 0.0

	_build_hull_and_subsystems()
	_build_berth_mooring_and_gangway()
	_build_weapon_pools()
	_build_cameras()
	_set_moored_at_berth(true)
	_sync_transform_and_wake(0.016)


func _build_hull_and_subsystems() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "SubmarineHullRoot"
	add_child(_hull_root)

	# Walkable dorsal deck + sail colliders when moored/surfaced and unoccupied (top of deck sits strictly at Y = 2.72m!)
	var hull_body := StaticBody3D.new()
	hull_body.name = "SSN189HullCollider"
	hull_body.collision_layer = 1
	hull_body.collision_mask = 0
	var hull_col := CollisionShape3D.new()
	var hull_box := BoxShape3D.new()
	hull_box.size = Vector3(6.6, 8.72, 66.0)
	hull_col.shape = hull_box
	hull_col.position = Vector3(0.0, -1.64, -1.0)
	hull_body.add_child(hull_col)

	var sail_col := CollisionShape3D.new()
	var sail_box := BoxShape3D.new()
	sail_box.size = Vector3(2.2, 4.95, 11.8)
	sail_col.shape = sail_box
	sail_col.position = Vector3(0.0, 5.18, Kilo636Builder.SAIL_CENTER_Z)
	hull_body.add_child(sail_col)

	_hull_root.add_child(hull_body)
	_hull_collider = hull_col
	_sail_collider = sail_col

	# 1. Procedural Vietnam People's Navy Project 636.1 Kilo-Class Exterior ("182" — HQ-182 Hà Nội)
	var refs := Kilo636Builder.spawn_kilo636(_hull_root, "182", Vector3.ZERO, 0.0, false)
	_propeller_pivot = refs.get("propeller") as Node3D
	_periscope_mast = refs.get("periscope_mast") as Node3D
	_radar_mast = refs.get("radar_mast") as Node3D
	_snorkel_mast = refs.get("snorkel_mast") as Node3D
	_deck_railings = refs.get("deck_railings") as MeshInstance3D
	_sail_flag = refs.get("flag") as MeshInstance3D

	# 2. Underwater Volumetric Bow Floodlight Cone cleanly below MGK-400 sonar grille (z = -35.98, y = -3.38; 0 SpotLight!)
	_floodlight_lens_mat = StandardMaterial3D.new()
	_floodlight_lens_mat.albedo_color = Color(0.75, 0.96, 1.0)
	_floodlight_lens_mat.emission_enabled = true
	_floodlight_lens_mat.emission = Color(0.70, 0.95, 1.0)
	_floodlight_lens_mat.emission_energy_multiplier = 3.5
	var lens_mi := WorldBuilderUtils.add_cylinder(_hull_root, Vector3(0.0, -3.38, -35.98), 0.34, 0.34, 0.18, _floodlight_lens_mat, false, false, 10)
	lens_mi.name = "SubFloodlight"
	lens_mi.rotation.x = PI * 0.5

	var cone_shader := Shader.new()
	cone_shader.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(0.45, 0.88, 1.0, 0.26);
void fragment() {
	float along = clamp(1.0 - UV.y, 0.0, 1.0);
	float len_fade = pow(along, 1.55) * smoothstep(0.0, 0.07, UV.y);
	float edge_fade = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.35);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * len_fade * edge_fade;
}
"""
	var cone_mat := ShaderMaterial.new()
	cone_mat.shader = cone_shader
	var cone := CylinderMesh.new()
	cone.top_radius = 0.55
	cone.bottom_radius = 17.5
	cone.height = 95.0
	cone.radial_segments = 18
	cone.rings = 4
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = cone_mat

	_floodlight_cone = MeshInstance3D.new()
	_floodlight_cone.name = "UnderwaterBowFloodlightCone"
	_floodlight_cone.mesh = cone
	_floodlight_cone.position = Vector3(0.0, -5.2, -83.4)
	_floodlight_cone.rotation.x = PI * 0.5 - 0.04
	_floodlight_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_floodlight_cone.visible = false
	_hull_root.add_child(_floodlight_cone)

	# 4. Lightweight Acoustic Departure Horn Pulse Ring above Kilo sail (reused, zero alloc!)
	_horn_ring_mat = StandardMaterial3D.new()
	_horn_ring_mat.albedo_color = Color(0.28, 0.88, 1.0, 0.0)
	_horn_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_horn_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_horn_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_horn_ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_horn_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 3.6
	ring_mesh.bottom_radius = 3.6
	ring_mesh.height = 0.32
	ring_mesh.radial_segments = 24
	ring_mesh.cap_top = false
	ring_mesh.cap_bottom = false
	ring_mesh.material = _horn_ring_mat

	_horn_ring = MeshInstance3D.new()
	_horn_ring.name = "DepartureHornRing"
	_horn_ring.mesh = ring_mesh
	_horn_ring.position = Vector3(0.0, 8.85, Kilo636Builder.SAIL_CENTER_Z)
	_horn_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_horn_ring.visible = false
	_hull_root.add_child(_horn_ring)

	# 5. V6.0 Wave 2: Bow & Sail-Base Surface Wave Spray GPUParticles3D (34 <= 36 particles, 0 shadows, 0 lights!)
	_surface_spray = GPUParticles3D.new()
	_surface_spray.name = "KiloSurfaceSpray"
	_surface_spray.position = Vector3(0.0, 1.35, -22.5)
	_surface_spray.amount = 34
	_surface_spray.lifetime = 0.78
	_surface_spray.emitting = false
	_surface_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_surface_spray.visibility_aabb = AABB(Vector3(-9.0, -3.0, -18.0), Vector3(18.0, 9.0, 36.0))

	var sp_pmat := ParticleProcessMaterial.new()
	sp_pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sp_pmat.emission_box_extents = Vector3(3.4, 0.75, 12.5)
	sp_pmat.direction = Vector3(0.0, 0.78, 0.62).normalized()
	sp_pmat.spread = 38.0
	sp_pmat.initial_velocity_min = 2.4
	sp_pmat.initial_velocity_max = 5.6
	sp_pmat.gravity = Vector3(0.0, -8.8, 0.0)
	sp_pmat.scale_min = 0.75
	sp_pmat.scale_max = 1.65
	var sp_ramp := Gradient.new()
	sp_ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.74, 1.0])
	sp_ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(0.96, 0.99, 1.0, 0.80),
		Color(0.94, 0.98, 1.0, 0.36),
		Color(0.92, 0.98, 1.0, 0.0),
	])
	var sp_ramp_tex := GradientTexture1D.new()
	sp_ramp_tex.gradient = sp_ramp
	sp_pmat.color_ramp = sp_ramp_tex
	_surface_spray.process_material = sp_pmat

	var sp_quad := QuadMesh.new()
	sp_quad.size = Vector2(1.35, 1.35)
	var sp_mat := StandardMaterial3D.new()
	sp_mat.albedo_color = Color(0.96, 0.99, 1.0, 0.78)
	sp_mat.albedo_texture = WorldBuilderUtils.get_soft_particle_tex()
	sp_mat.vertex_color_use_as_albedo = true
	sp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sp_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sp_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sp_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sp_mat.render_priority = 2
	sp_quad.material = sp_mat
	_surface_spray.draw_pass_1 = sp_quad
	_surface_spray.visible = false
	_hull_root.add_child(_surface_spray)


func _exit_tree() -> void:
	if _surface_spray != null and is_instance_valid(_surface_spray):
		_surface_spray.emitting = false
		_surface_spray.visible = false


func _build_berth_mooring_and_gangway() -> void:
	# Fixed in world space (top_level = true) at Main Pier 1; hidden & colliders disabled the instant HQ-182 departs!
	var py := OceanPhysics.ISLAND_PIER_Y  # 2.85m
	var bol_y := py + 0.42
	# Exact yellow bollards along Main Pier 1 south edge (z = 5.1, range(18, 124, 11) -> 29, 40, 84, 106)
	# Leaves generous clear zone around the walkable boarding gangway at x = 58.0!
	var bollards: Array[Vector3] = [
		Vector3( 29.0, bol_y, 5.1), # Bow line
		Vector3( 40.0, bol_y, 5.1), # Forward spring
		Vector3( 84.0, bol_y, 5.1), # Aft spring
		Vector3(106.0, bol_y, 5.1), # Stern line
	]
	_berth_mooring_root = Kilo636Builder.build_berth_mooring_and_gangway(
		self,
		"HQ182_BerthMooringAndGangway",
		BERTH_POS,
		BERTH_YAW,
		1.0,  # Starboard (+X local) faces Main Pier 1 (-Z world) when yaw = PI/2
		bollards,
		Vector3(58.0, py, 6.0),
		-10.0,  # Maps directly to world x = 58.0 right at the submarine interior boarding entrance!
		true
	)
	_berth_mooring_root.top_level = true
	_berth_mooring_root.global_position = Vector3.ZERO
	_berth_mooring_root.global_rotation = Vector3.ZERO


func _set_moored_at_berth(moored: bool) -> void:
	var changed := (_is_moored_at_berth != moored)
	_is_moored_at_berth = moored
	if moored:
		_has_cleared_berth = false
		_buoyancy_blend = 0.0
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		_pitch_rad = 0.0
		_roll_rad = 0.0
		global_position = BERTH_POS
		_yaw = BERTH_YAW
		rotation = Vector3(0.0, BERTH_YAW, 0.0)
		if _hull_root != null:
			_hull_root.rotation = Vector3.ZERO
	Kilo636Builder.set_mooring_active(_berth_mooring_root, moored)
	if changed and not moored:
		_has_cleared_berth = false
		_buoyancy_blend = 0.0


func _build_weapon_pools() -> void:
	# Preallocate 4 reusable Klub-S (3M-54E) cruise missiles + 2 reusable 533mm heavyweight torpedoes (0 runtime alloc!)
	var m_body := WorldBuilderUtils.get_mat("white_paint")
	var m_band := WorldBuilderUtils.get_mat("navy_steel")
	var m_nose := WorldBuilderUtils.get_mat("red_crimson")
	var m_torp := WorldBuilderUtils.get_mat("navy_steel")

	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.62, 0.16, 0.88)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.55, 0.12)
	flame_mat.emission_energy_multiplier = 4.5
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var bubble_mat := StandardMaterial3D.new()
	bubble_mat.albedo_color = Color(0.55, 0.94, 1.0, 0.52)
	bubble_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bubble_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bubble_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(4):
		var m_root := Node3D.new()
		m_root.name = "KlubS_Missile_%d" % i
		m_root.top_level = true
		m_root.visible = false
		add_child(m_root)
		# Authentic banded Klub-S (3M-54E) 533mm submarine-launched cruise missile silhouette
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, 0.0, 0.0), 0.25, 0.25, 5.4, m_body, false, false, 10)
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, -1.65, 0.0), 0.27, 0.27, 1.2, m_band, false, false, 10)
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, 3.25, 0.0), 0.03, 0.25, 1.15, m_nose, false, false, 10)
		WorldBuilderUtils.add_cylinder(m_root, Vector3(0.0, -4.6, 0.0), 0.12, 0.68, 4.4, flame_mat, false, false, 10)
		_vls_pool.append({
			"node": m_root,
			"active": false,
			"age": 0.0,
			"pos": Vector3.ZERO,
			"dir": Vector3.UP,
			"horiz_dir": Vector3.FORWARD,
			"speed": 0.0,
		})

	for i in range(2):
		var t_root := Node3D.new()
		t_root.name = "BowTorpedo_%d" % i
		t_root.top_level = true
		t_root.visible = false
		add_child(t_root)
		var cyl := WorldBuilderUtils.add_cylinder(t_root, Vector3(0.0, 0.0, 0.0), 0.26, 0.26, 6.2, m_torp, false, false, 10)
		cyl.rotation.x = PI * 0.5
		var tip := WorldBuilderUtils.add_cylinder(t_root, Vector3(0.0, 0.0, -3.45), 0.05, 0.26, 0.75, m_nose, false, false, 10)
		tip.rotation.x = -PI * 0.5
		var wake := WorldBuilderUtils.add_cylinder(t_root, Vector3(0.0, 0.0, 9.2), 0.16, 0.72, 12.4, bubble_mat, false, false, 10)
		wake.rotation.x = -PI * 0.5
		_torp_pool.append({
			"node": t_root,
			"active": false,
			"age": 0.0,
			"pos": Vector3.ZERO,
			"dir": Vector3.FORWARD,
			"speed": 34.0,
		})


func _build_cameras() -> void:
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "SubChasePivot"
	_chase_pivot.position = Vector3(0.0, 8.5, -3.0)
	add_child(_chase_pivot)

	_chase_cam = Camera3D.new()
	_chase_cam.name = "SubChaseCamera"
	_chase_cam.fov = 66.0
	_chase_cam.far = 9500.0
	_chase_cam.position = Vector3(0.0, 12.5, 56.0)
	_chase_cam.rotation.x = -0.18
	_chase_pivot.add_child(_chase_cam)

	_periscope_cam = Camera3D.new()
	_periscope_cam.name = "PeriscopeCamera"
	_periscope_cam.fov = 48.0
	_periscope_cam.far = 9500.0
	_periscope_cam.position = Vector3(0.0, 3.60, -0.46)
	if _periscope_mast != null:
		_periscope_mast.add_child(_periscope_cam)
	else:
		_hull_root.add_child(_periscope_cam)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_controlling:
		return
	if GameState.is_gameplay_input_blocked():
		if _rmb_looking:
			_rmb_looking = false
			GameState.release_mouse_capture()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_rmb_looking = mb.pressed
			if _rmb_looking:
				_cam_idle_timer = 0.0
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			else:
				GameState.release_mouse_capture()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _rmb_looking:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_cam_idle_timer = 0.0
		set_touch_input(_touch_move, mm.relative * GameState.touch_sensitivity)
		get_viewport().set_input_as_handled()


func _unhandled_key_input(event: InputEvent) -> void:
	if not _is_controlling or GameState.is_gameplay_input_blocked() or InteriorManager.is_transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			trigger_action("periscope")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F or event.keycode == KEY_SPACE:
			trigger_action("vls")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_L:
			trigger_action("floodlight")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_P:
			trigger_action("autopilot")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_C:
			interior_walk_requested.emit()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	_anim_t += delta

	var throttle := 0.0
	var steer_in := 0.0
	var manual_override := false

	if _is_controlling and not GameState.is_gameplay_input_blocked():
		var kb_fwd := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
			- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var kb_steer := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var kb_depth := float(Input.is_key_pressed(KEY_Z) or Input.is_key_pressed(KEY_PAGEDOWN)) \
			- float(Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_PAGEUP))

		# Independent rudder steering (PC A/D or RudderHelmControl) & EOT throttle (PC W/S or EOT Slider ONLY!)
		# Turning the rudder NEVER resets _throttle_override!
		if absf(kb_steer) > 0.01:
			steer_in = kb_steer
			manual_override = true
		elif absf(_touch_rudder) > 0.01:
			steer_in = _touch_rudder
			manual_override = true

		if absf(kb_fwd) > 0.01:
			throttle = kb_fwd
			_use_throttle_override = false
			_throttle_override = 0.0
			manual_override = true
		elif _use_throttle_override:
			throttle = _throttle_override
			manual_override = true

		if absf(kb_depth) > 0.01:
			_target_depth = clampf(_target_depth + kb_depth * 18.0 * delta, 0.0, MAX_DEPTH_M)
			manual_override = true

		if manual_override and autopilot_mission:
			autopilot_mission = false
			_ap_phase = 0
			submarine_announcement.emit("Chỉ Huy Trưởng tiếp quản quyền lái Kilo 636 HQ-182 Hà Nội trực tiếp.")
	elif _is_walking_interior and not autopilot_mission and _use_throttle_override:
		throttle = _throttle_override
	elif _rmb_looking:
		_rmb_looking = false
		GameState.release_mouse_capture()

	# Cast off mooring ropes & retract gangway the instant player engages propulsion or dive!
	if _is_moored_at_berth and not autopilot_mission:
		if absf(throttle) > 0.02 or _target_depth > 0.5:
			_set_moored_at_berth(false)
			submarine_announcement.emit("Tháo dây neo & thu cầu lên tàu — Kilo 636 HQ-182 Hà Nội rời cầu cảng!")

	if autopilot_mission:
		_step_ai_autopilot(delta)
	else:
		_step_manual_dynamics(delta, throttle, steer_in)

	_step_ballast_and_propulsion(delta, throttle)
	_sync_transform_and_wake(delta)
	_update_subsystems(delta, throttle)
	_update_weapons(delta)
	_update_cameras(delta)


func _step_manual_dynamics(delta: float, throttle: float, steer_in: float) -> void:
	if _is_moored_at_berth:
		_speed_mps = 0.0
		_rudder = lerpf(_rudder, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		return

	var target_spd := 0.0
	if throttle > 0.02:
		target_spd = throttle * MAX_FORWARD_MPS
	elif throttle < -0.02:
		target_spd = throttle * MAX_REVERSE_MPS

	var accel := 3.6 if absf(target_spd) > absf(_speed_mps) else 2.8
	if not _is_controlling and absf(throttle) < 0.01:
		accel = 2.0
	_speed_mps = move_toward(_speed_mps, target_spd, accel * delta)

	_rudder = lerpf(_rudder, clampf(steer_in, -1.0, 1.0), clampf(delta * 4.5, 0.0, 1.0))

	# Smooth submarine helm turn rate
	var spd_norm := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var turn_rate := 0.22 + spd_norm * 0.42
	if absf(_speed_mps) > 0.12 or absf(throttle) > 0.08:
		var dir_sign := -1.0 if _speed_mps < -0.2 else 1.0
		_yaw = wrapf(_yaw - _rudder * turn_rate * dir_sign * delta, -PI, PI)

	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var next_xz := Vector2(global_position.x + fwd.x * _speed_mps * delta, global_position.z + fwd.z * _speed_mps * delta)
	var safe_xz := _resolve_nav_boundaries(Vector2(global_position.x, global_position.z), next_xz)
	global_position.x = safe_xz.x
	global_position.z = safe_xz.y

	# Track departure clearance and auto-secure mooring lines once player returns & stops at Main Pier 1 berth
	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if d_berth > 7.0:
		_has_cleared_berth = true
	elif _has_cleared_berth and absf(throttle) < 0.02 and absf(_speed_mps) < 0.30 and _current_depth < 0.5 and _target_depth < 0.5:
		if d_berth < 3.8 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.24:
			_speed_mps = 0.0
			_current_depth = 0.0
			_set_moored_at_berth(true)
			submarine_announcement.emit("Kilo 636 HQ-182 Hà Nội đã cố định dây neo & hạ cầu lên tàu tại Cầu Cảng 1!")


func _step_ai_autopilot(delta: float) -> void:
	if _ap_phase == 1:
		# Departure horn & line-handling check pause before slipping lines
		_ap_timer += delta
		_speed_mps = move_toward(_speed_mps, 0.0, 3.0 * delta)
		if _ap_route_id != "gps":
			_target_depth = 0.0
		var wait_dur := 1.4 if _ap_route_id == "gps" else 2.0
		if _ap_timer >= wait_dur:
			_ap_phase = 2
			if _ap_route_id == "gps" or _ap_route_id == "return":
				_ap_wp_idx = 0
			else:
				_ap_wp_idx = _pick_starting_waypoint(_ap_route if not _ap_route.is_empty() else PATROL_WAYPOINTS)
			if _is_moored_at_berth:
				_set_moored_at_berth(false)
			if _ap_route_id == "gps":
				submarine_announcement.emit("[Kilo 636] Tháo dây neo rời Quân Cảng, bắt đầu hải trình tự lái GPS!")
			else:
				submarine_announcement.emit("Kilo 636 HQ-182 Hà Nội tháo dây neo rời Quân Cảng, bắt đầu hải trình tuần tra Trường Sa!")
		return

	if _ap_phase == 2:
		if _is_moored_at_berth:
			_set_moored_at_berth(false)
		var route := _ap_route if not _ap_route.is_empty() else PATROL_WAYPOINTS
		var cur := Vector2(global_position.x, global_position.z)
		var wp := route[clampi(_ap_wp_idx, 0, route.size() - 1)]
		var to_wp := wp - cur
		var dist := to_wp.length()

		# Depth trim: preserve user's chosen depth during GPS autopilot (works surfaced OR submerged!),
		# force surface (0m) for auto-docking ("return"), and showcase shallow trim on patrol routes.
		if _ap_route_id == "return":
			_target_depth = 0.0
		elif _ap_route_id != "gps":
			if _ap_wp_idx >= 2 and _ap_wp_idx <= 3:
				_target_depth = 2.0
			else:
				_target_depth = 0.0

		var is_last := (_ap_wp_idx >= route.size() - 1)
		var is_pre_berth := (_ap_route_id == "return" and _ap_wp_idx == route.size() - 2)
		var reach_r := 18.0 if (_ap_route_id == "gps" and is_last) else (10.0 if (_ap_route_id == "return" and is_last) else (14.0 if is_pre_berth else (24.0 if _ap_wp_idx < route.size() - 1 else 6.0)))
		if dist < reach_r:
			_ap_wp_idx += 1
			if _ap_route_id != "gps" and _ap_route_id != "return":
				if _ap_wp_idx == 2:
					submarine_announcement.emit("Kilo 636 HQ-182 (%s) đang hoạt động trên vùng biển Trường Sa." % _ap_mission_label)
				elif _ap_wp_idx == route.size() - 3:
					submarine_announcement.emit("Kilo 636 HQ-182 hoàn thành nhiệm vụ %s, đang quay về neo cầu cảng (68, 16.5)." % _ap_mission_label)
			if _ap_wp_idx >= route.size():
				if _ap_route_id == "gps":
					_ap_phase = 4
					_ap_mission_label = "Giữ Vị Trí GPS"
					submarine_announcement.emit("[Kilo 636] Đã tới điểm định vị GPS! Tàu giữ vị trí 0 kt, sẵn sàng chờ lệnh Thủ Trưởng.")
				else:
					_ap_phase = 3
				return
			wp = route[_ap_wp_idx]
			to_wp = wp - cur
			dist = to_wp.length()
			is_last = (_ap_wp_idx >= route.size() - 1)

		var desired_yaw := atan2(-to_wp.x, -to_wp.y)
		var yaw_err := angle_difference(_yaw, desired_yaw)
		_rudder = clampf(-yaw_err * 1.1, -1.0, 1.0)
		_yaw = wrapf(_yaw + clampf(yaw_err, -0.52 * delta, 0.52 * delta), -PI, PI)

		var cruise_spd := 12.5
		if _ap_route_id == "gps":
			cruise_spd = clampf(dist * 0.16, 2.4, 11.8) if (is_last and dist < 90.0) else 11.8
		elif _ap_wp_idx >= route.size() - 2:
			cruise_spd = clampf(dist * 0.25, 3.2, 8.5)
		if absf(yaw_err) > 0.85:
			cruise_spd *= 0.45
		_speed_mps = move_toward(_speed_mps, cruise_spd, 3.2 * delta)

		var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
		var next_xz := cur + Vector2(fwd.x, fwd.z) * _speed_mps * delta
		var safe_xz := _resolve_nav_boundaries(cur, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
		return

	if _ap_phase == 4:
		# Holding station cleanly at arrived GPS coordinate (preserves current surfaced/submerged depth!)
		_speed_mps = move_toward(_speed_mps, 0.0, 3.0 * delta)
		_rudder = lerpf(_rudder, 0.0, clampf(delta * 3.5, 0.0, 1.0))
		return

	if _ap_phase == 3:
		# Smooth final mooring alignment back to exact Main Pier 1 berth (68.0, 0.0, 16.5) without ever clipping Pier 1!
		_target_depth = 0.0
		global_position.x = lerpf(global_position.x, BERTH_POS.x, clampf(delta * 1.8, 0.0, 1.0))
		global_position.z = maxf(lerpf(global_position.z, BERTH_POS.z, clampf(delta * 1.8, 0.0, 1.0)), BERTH_POS.z)
		_yaw = lerp_angle(_yaw, BERTH_YAW, clampf(delta * 2.2, 0.0, 1.0))
		_speed_mps = move_toward(_speed_mps, 0.0, 4.0 * delta)
		_rudder = lerpf(_rudder, 0.0, clampf(delta * 4.0, 0.0, 1.0))

		var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
		if d_berth < 0.45 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.03 and _current_depth < 0.25:
			_speed_mps = 0.0
			_current_depth = 0.0
			autopilot_mission = false
			_ap_phase = 0
			_ap_route_id = "patrol"
			_ap_mission_label = "Neo Quân Cảng"
			_set_moored_at_berth(true)
			submarine_announcement.emit("Kilo 636 HQ-182 Hà Nội đã cập Cầu Cảng 1 an toàn, cố định dây neo & hạ cầu lên tàu.")


func _step_ballast_and_propulsion(delta: float, throttle: float) -> void:
	# Prevent deep diving directly over shallow coastal shelf near Truong Sa piers
	var island_t: float = _ocean_physics.get_normalized_island_t(global_position.x, global_position.z) if _ocean_physics != null else 2.0
	var max_safe_depth := MAX_DEPTH_M
	if island_t < 1.38:
		max_safe_depth = clampf((island_t - 1.12) * 140.0, 0.0, 28.0)
	var clamped_target := 0.0 if _is_moored_at_berth else clampf(_target_depth, 0.0, max_safe_depth)

	var dive_rate := 4.4 + clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0) * 5.6
	_current_depth = move_toward(_current_depth, clamped_target, dive_rate * delta)

	# Smooth Diesel-Electric / Main Battery propulsion output % responding to speed, throttle & ballast pumps
	var spd_load := (absf(_speed_mps) / MAX_FORWARD_MPS) * 66.0
	var throt_load := absf(throttle) * 14.0
	var dive_load := 12.0 if absf(clamped_target - _current_depth) > 0.6 else 0.0
	var target_pwr := clampf(18.0 + spd_load + throt_load + dive_load, 18.0, 100.0)
	_reactor_power_pct = lerpf(_reactor_power_pct, target_pwr, clampf(delta * 2.2, 0.0, 1.0))


func _resolve_nav_boundaries(prev_xz: Vector2, next_xz: Vector2) -> Vector2:
	var p := next_xz
	# 1. Keep clear of Truong Sa island reef & shelf (t < 1.16)
	if _ocean_physics != null:
		var island_t: float = _ocean_physics.get_normalized_island_t(p.x, p.y)
		if island_t < 1.16:
			var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
			var rel := p - island_c
			var ang := atan2(rel.y, rel.x)
			var min_r: float = _ocean_physics.truong_sa_shore_radius(ang) * 1.165
			p = island_c + rel.normalized() * min_r

	# 2. Keep 73.8m x 9.9m Kilo hull cleanly clear of piers, HQ-183, Molniya squadron, Drydock & SE Breakwater
	# Main Naval Pier 1 [10..126, -10..6] -> keep z >= 15.5 when x in [2..134]
	p = _push_out_rect(p, 2.0, 134.0, -18.0, 15.5)
	# Extended Naval Port Spine [126..250, -10..6]
	p = _push_out_rect(p, 124.0, 258.0, -18.0, 15.5)
	# Finger Pier 2 + Kilo 636 HQ-183 (West at 133.5, 58.0) + Molniya 377 (East) [124..180, 6..108]
	p = _push_out_rect(p, 124.0, 180.0, 6.0, 108.0)
	# Finger Pier 3 + Molniya 378 [196..226, 6..108]
	p = _push_out_rect(p, 188.0, 234.0, 6.0, 116.0)
	# Zone B Heavy Technical Apron [250..354, -14..14]
	p = _push_out_rect(p, 246.0, 362.0, -22.0, 22.0)
	# Floating Drydock [292..314, 14..96]
	p = _push_out_rect(p, 284.0, 322.0, 14.0, 104.0)
	# Expanded SE Breakwater [346..362, -14..118] + South Harbor Spur [322..362, 110..124]
	p = _push_out_rect(p, 338.0, 372.0, -22.0, 132.0)
	p = _push_out_rect(p, 314.0, 372.0, 102.0, 132.0)
	# South Naval Causeway [6..22, -108..-10] with submarine beam margin
	p = _push_out_rect(p, -2.0, 30.0, -116.0, -4.0)
	# Mainland Port [-118..-12, -56..-22]
	p = _push_out_rect(p, -118.0, -12.0, -56.0, -22.0)
	# SW Fishing Lock [-298..-138, -144..-30]
	p = _push_out_rect(p, -298.0, -138.0, -144.0, -30.0)

	# 2b. Keep clear of 3 Satellite Islands (oval shorelines + 28m deep draft margin)
	for isl in [
		[Vector2(-720.0, -1650.0), 120.0, 90.0],  # Song Tu Tay
		[Vector2(1320.0, 340.0), 106.0, 78.0],    # Sinh Ton
		[Vector2(-1350.0, -280.0), 114.0, 84.0],  # Nam Yet
	]:
		var ic: Vector2 = isl[0]
		var irx: float = isl[1]
		var irz: float = isl[2]
		var d := p - ic
		var norm_e := Vector2(d.x / irx, d.y / irz)
		var el := norm_e.length()
		if el < 1.0 and el > 0.0001:
			var push_n := norm_e / el
			p = ic + Vector2(push_n.x * irx, push_n.y * irz)

	# 3. Keep clear of DK1/15 offshore pilings (radius 48m around (1555, 1315))
	var dk_rel := p - DK1_CENTER
	var dk_dist := dk_rel.length()
	if dk_dist < 48.0 and dk_dist > 0.001:
		p = DK1_CENTER + (dk_rel / dk_dist) * 48.0

	# 4. World outer patrol limit (3400m)
	var r := p.length()
	if r > 3400.0:
		p = p * (3400.0 / r)

	if p.distance_squared_to(next_xz) > 0.005:
		var moved := p.distance_to(prev_xz)
		if moved < 0.02:
			_speed_mps *= 0.72
	return p


func _push_out_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1:
		var dl := p.x - x0
		var dr := x1 - p.x
		var dn := p.y - z0
		var ds := z1 - p.y
		var m := minf(minf(dl, dr), minf(dn, ds))
		if m == dl:
			return Vector2(x0, p.y)
		elif m == dr:
			return Vector2(x1, p.y)
		elif m == dn:
			return Vector2(p.x, z0)
		else:
			return Vector2(p.x, z1)
	return p


func _sync_transform_and_wake(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var wx := global_position.x
	var wz := global_position.z
	# V6.0 Wave 2: 100% calm from surface waves once submerged below -10m!
	var surf_factor := clampf(1.0 - _current_depth / 10.0, 0.0, 1.0)
	var wave_h: float = float(_game_state.wave_height) if _game_state != null else 0.62
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var fwd2 := Vector2(fwd.x, fwd.z)
	var right2 := Vector2(right.x, right.z)
	var bow_slam := 0.0

	if _is_moored_at_berth:
		# STRICT MOORED STABILITY LOCK: ZERO wave bobbing, pitch, or roll while tied to Main Pier 1!
		global_position = BERTH_POS
		_yaw = BERTH_YAW
		rotation = Vector3(0.0, BERTH_YAW, 0.0)
		_pitch_rad = 0.0
		_roll_rad = 0.0
		_heave_vel = 0.0
		_pitch_vel = 0.0
		_roll_vel = 0.0
		if _hull_root != null:
			_hull_root.rotation = Vector3.ZERO
	else:
		# Smooth ramp from rigid berth lock into 4-Point Buoyancy (73.8m x 9.9m baseline: half_len=31.0, half_beam=4.4!)
		_buoyancy_blend = move_toward(_buoyancy_blend, 1.0, dt * 0.85)
		var b4 := Vector4.ZERO
		if _ocean_physics != null and surf_factor > 0.001:
			b4 = _ocean_physics.sample_vessel_buoyancy_4pt(Vector2(wx, wz), fwd2, right2, 31.0, 4.4)
		var wave_blend := surf_factor * _buoyancy_blend
		var target_y := b4.x * wave_blend - _current_depth
		_heave_vel += ((target_y - global_position.y) * 9.5 - _heave_vel * 5.2) * dt
		global_position.y += _heave_vel * dt

		# Heavy semi-submerged cylindrical hull roll when surfaced (< 3.0m), fading cleanly to 0 below -10m!
		var shallow_surf := 1.0 - smoothstep(1.5, 3.2, _current_depth)
		var cyl_roll_gain := lerpf(0.50, 0.96 + clampf((wave_h - 0.55) * 0.24, 0.0, 0.44), shallow_surf)
		var cyl_sway := sin(_anim_t * 1.12 + wx * 0.025) * clampf((wave_h - 0.32) * 0.028, 0.0, 0.056) * shallow_surf * wave_blend
		var wave_pitch := clampf(b4.y * 0.68 * wave_blend, -0.125, 0.125)
		var wave_roll := clampf(b4.z * cyl_roll_gain * wave_blend + cyl_sway, -0.185, 0.185)
		bow_slam = maxf(0.0, b4.w - b4.x) * clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0) * shallow_surf * _buoyancy_blend

		# Hydroplane dive/surface pitch & depth-blended turning roll:
		# - Surfaced (surf_factor -> 1.0): outward heel (+_rudder * 0.095 -> right turn heels port down +rotation.z!)
		# - Deeply submerged (surf_factor -> 0.0): smoothly blends to inward bank (-_rudder * 0.075)
		var depth_diff := _target_depth - _current_depth
		var dive_pitch := clampf(-depth_diff * 0.032, -0.28, 0.28)
		var fwd_norm := clampf(_speed_mps / MAX_FORWARD_MPS, -0.35, 1.0)
		var turn_roll_coeff := lerpf(-0.075, 0.095, surf_factor)
		var turn_roll := _rudder * fwd_norm * turn_roll_coeff
		var target_pitch := wave_pitch + dive_pitch
		var target_roll := wave_roll + turn_roll

		var roll_k := lerpf(10.0, 7.6, shallow_surf)
		var roll_c := lerpf(5.6, 4.4, shallow_surf)
		_pitch_vel += ((target_pitch - _pitch_rad) * 9.5 - _pitch_vel * 5.4) * dt
		_roll_vel += ((target_roll - _roll_rad) * roll_k - _roll_vel * roll_c) * dt
		_pitch_rad = clampf(_pitch_rad + _pitch_vel * dt, -0.34, 0.34)
		_roll_rad = clampf(_roll_rad + _roll_vel * dt, -0.24, 0.24)

		rotation.y = _yaw
		if _hull_root != null:
			_hull_root.rotation.x = _pitch_rad
			_hull_root.rotation.z = _roll_rad

	# Bow & sail-base surface foam spray (active ONLY when running surfaced, OFF when submerged or moored!)
	if _surface_spray != null:
		var spd_abs := absf(_speed_mps)
		var spd_norm := clampf(spd_abs / MAX_FORWARD_MPS, 0.0, 1.0)
		var surf_spray_on := (not _is_moored_at_berth) and (_current_depth < 3.0) and (spd_abs > 1.8 or (wave_h > 1.15 and spd_abs > 0.5))
		_surface_spray.emitting = surf_spray_on
		_surface_spray.visible = (not _is_moored_at_berth) and (_current_depth < 3.4) and (surf_spray_on or spd_abs > 0.8)
		if surf_spray_on:
			var intensity := clampf(spd_norm * (0.40 + wave_h * 0.55) + bow_slam * 0.85, 0.0, 1.40)
			_surface_spray.amount_ratio = clampf(intensity, 0.22, 1.0)
			_surface_spray.speed_scale = lerpf(0.85, 1.75, clampf(intensity / 1.35, 0.0, 1.0))

	# Live Ocean Shader Kelvin V-wake telemetry (fades out cleanly when diving!)
	if _game_state != null:
		_game_state.sub_pos = Vector2(global_position.x, global_position.z)
		_game_state.sub_dir = fwd2.normalized()
		_game_state.sub_speed = absf(_speed_mps)
		_game_state.sub_surf = surf_factor
		_game_state.sub_depth = _current_depth


func _update_subsystems(delta: float, throttle: float) -> void:
	# 1. 7-Bladed Skewed Bronze Propeller spin proportional to propulsion speed & throttle
	if _propeller_pivot != null and not _is_moored_at_berth:
		var drive_rate := _speed_mps * 0.85 + throttle * 2.2
		if absf(drive_rate) > 0.02:
			_propeller_pivot.rotation.z = wrapf(_propeller_pivot.rotation.z + drive_rate * delta, -PI, PI)

	# 2. Three Retractable Sail Masts (Attack Periscope, Surface Search Radar, Diesel Snorkel)
	# Keep attack periscope stowed (0 DC) unless periscope mode is active -> 4-6 active DCs in every state!
	var desired_peri := 1.0 if _periscope_mode else 0.0
	_periscope_ext = lerpf(_periscope_ext, desired_peri, clampf(delta * 3.0, 0.0, 1.0))
	if _periscope_mast != null:
		_periscope_mast.position.y = lerpf(4.20, 7.80, _periscope_ext)
		_periscope_mast.rotation.y = _periscope_yaw if _periscope_mode else lerp_angle(_periscope_mast.rotation.y, 0.0, clampf(delta * 3.0, 0.0, 1.0))
		_periscope_mast.visible = (_periscope_ext > 0.04) or _periscope_mode

	var desired_radar := 1.0 if _current_depth < 3.5 else 0.0
	_radar_mast_ext = lerpf(_radar_mast_ext, desired_radar, clampf(delta * 2.4, 0.0, 1.0))
	if _radar_mast != null:
		_radar_mast.position.y = lerpf(4.15, 7.55, _radar_mast_ext)
		_radar_mast.visible = (_radar_mast_ext > 0.04)
		if _radar_mast.visible and (not _is_moored_at_berth or _is_controlling):
			_radar_mast.rotation.y = wrapf(_radar_mast.rotation.y + delta * 0.85, -PI, PI)

	var desired_snorkel := 1.0 if _current_depth <= 12.5 else 0.0
	_snorkel_mast_ext = lerpf(_snorkel_mast_ext, desired_snorkel, clampf(delta * 2.2, 0.0, 1.0))
	if _snorkel_mast != null:
		_snorkel_mast.position.y = lerpf(4.15, 7.15, _snorkel_mast_ext)
		_snorkel_mast.visible = (_snorkel_mast_ext > 0.04)

	# 3. Fold-down Dorsal Safety Railings & Aft Sail Vietnam National Flag (tuck/hide when diving!)
	var surfaced_trim := (_current_depth < 1.2)
	if _deck_railings != null:
		_deck_railings.visible = surfaced_trim
	if _sail_flag != null:
		_sail_flag.visible = surfaced_trim

	# 4. Underwater Volumetric Bow Floodlight Cone (auto on when submerged > 6m or night, overrideable!)
	var nf: float = _game_state.night_factor if _game_state != null else 0.0
	var auto_on := _current_depth > 6.0 or nf > 0.55
	var flood_on := (_floodlight_manual == 1) or (_floodlight_manual == 0 and auto_on)
	if _floodlight_cone != null:
		_floodlight_cone.visible = flood_on
	if _floodlight_lens_mat != null:
		_floodlight_lens_mat.emission_energy_multiplier = 4.2 if flood_on else 0.2

	var disable_col := _is_controlling or _current_depth >= 6.0
	if _hull_collider != null:
		_hull_collider.disabled = disable_col
	if _sail_collider != null:
		_sail_collider.disabled = disable_col

	# 5. Departure horn acoustic pulse ring animation
	if _horn_pulse_t > 0.0:
		_horn_pulse_t = maxf(0.0, _horn_pulse_t - delta)
		var u := 1.0 - (_horn_pulse_t / 2.2)
		if _horn_ring != null:
			_horn_ring.visible = _horn_pulse_t > 0.01
			var s := 1.0 + u * 8.5
			_horn_ring.scale = Vector3(s, 1.0 + u * 2.0, s)
		if _horn_ring_mat != null:
			_horn_ring_mat.albedo_color.a = (1.0 - u) * 0.65
	elif _horn_ring != null and _horn_ring.visible:
		_horn_ring.visible = false


func _update_weapons(delta: float) -> void:
	# Update active Klub-S (3M-54E) cruise missiles (clean water/launch breach -> smooth pitchover -> supersonic cruise)
	for entry in _vls_pool:
		if not entry["active"]:
			continue
		var age: float = entry["age"] + delta
		entry["age"] = age
		var node: Node3D = entry["node"]
		if age >= 6.5:
			entry["active"] = false
			node.visible = false
			continue

		var pos: Vector3 = entry["pos"]
		var hdir: Vector3 = entry["horiz_dir"]
		var dir: Vector3 = Vector3.UP
		if age < 1.35:
			dir = Vector3.UP
			entry["speed"] = lerpf(18.0, 58.0, age / 1.35)
		else:
			var t := clampf((age - 1.35) / 1.45, 0.0, 1.0)
			dir = Vector3.UP.lerp((hdir + Vector3(0.0, 0.24, 0.0)).normalized(), t).normalized()
			entry["speed"] = minf(185.0, float(entry["speed"]) + 65.0 * delta)

		pos += dir * float(entry["speed"]) * delta
		entry["pos"] = pos
		entry["dir"] = dir
		node.global_position = pos
		# Cylinder mesh points along +Y, align +Y with velocity vector `dir`
		var up_axis := dir.normalized()
		var side_ref := Vector3.RIGHT if absf(up_axis.x) < 0.9 else Vector3.FORWARD
		var x_axis := side_ref.cross(up_axis).normalized()
		var z_axis := x_axis.cross(up_axis).normalized()
		node.basis = Basis(x_axis, up_axis, z_axis)

	# Update active 533mm heavyweight bow torpedoes
	for entry in _torp_pool:
		if not entry["active"]:
			continue
		var age: float = entry["age"] + delta
		entry["age"] = age
		var node: Node3D = entry["node"]
		if age >= 6.0:
			entry["active"] = false
			node.visible = false
			continue
		var pos: Vector3 = entry["pos"]
		var dir: Vector3 = entry["dir"]
		pos += dir * float(entry["speed"]) * delta
		entry["pos"] = pos
		node.global_position = pos


func _update_cameras(delta: float) -> void:
	if _chase_pivot != null:
		var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
		if is_user_looking or _periscope_mode:
			_cam_idle_timer = 0.0
		elif _is_controlling:
			_cam_idle_timer += delta
		var moving_or_steering := (absf(_speed_mps) > 0.4) or (absf(_rudder) > 0.04) or (absf(_touch_rudder) > 0.04)
		if _is_controlling and not _periscope_mode and not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
			_orbit_yaw = lerp_angle(_orbit_yaw, 0.0, clampf(delta * 2.3, 0.0, 1.0))
			_orbit_pitch = lerpf(_orbit_pitch, -0.18, clampf(delta * 2.0, 0.0, 1.0))
		# Smooth hull-yaw chase pivot lag so submarine rudder turns glide gracefully behind stern!
		_cam_follow_yaw = lerp_angle(_cam_follow_yaw, _yaw, clampf(delta * 3.8, 0.0, 1.0))
		var yaw_lag := angle_difference(_yaw, _cam_follow_yaw)
		_chase_pivot.rotation.y = wrapf(yaw_lag + _orbit_yaw, -PI, PI)
		_chase_pivot.rotation.x = clampf(_orbit_pitch, -0.58, 0.32)
	if _periscope_cam != null:
		_periscope_cam.rotation.x = clampf(_periscope_pitch, -0.35, 0.35)


func _pick_starting_waypoint(route: Array[Vector2]) -> int:
	if route.size() <= 1:
		return 0
	var cur := Vector2(global_position.x, global_position.z)
	if cur.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0:
		return 0
	var best_idx := 0
	var best_d := INF
	for i in range(route.size() - 1):
		var d := cur.distance_to(route[i])
		if d < best_d:
			best_d = d
			best_idx = i
	if best_d < 35.0 and best_idx + 1 < route.size():
		best_idx += 1
	return best_idx


func _route_from_id(route_id: String) -> Array[Vector2]:
	match route_id:
		"north": return NORTH_PATROL_WAYPOINTS
		"rescue": return RESCUE_WAYPOINTS
		_: return PATROL_WAYPOINTS


# ==============================================================================
# PUBLIC TACTICAL & AI XO AUTOPILOT APIs (callable from Island, HUD, or Aboard!)
# ==============================================================================
func start_autopilot_patrol() -> void:
	_ap_route_id = "patrol"
	_ap_route = PATROL_WAYPOINTS
	_ap_mission_label = "Tuần tra AI"
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	var near_berth := Vector2(global_position.x, global_position.z).distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0
	_ap_phase = 1 if near_berth else 2
	_ap_wp_idx = _pick_starting_waypoint(_ap_route)
	_ap_timer = 0.0
	_horn_pulse_t = 2.2
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Kéo còi rời bến! Kilo 636 HQ-182 Hà Nội xuất kích tuần tra Trường Sa!")


func start_north_patrol() -> void:
	_ap_route_id = "north"
	_ap_route = NORTH_PATROL_WAYPOINTS
	_ap_mission_label = "Tuần tra Tuyến Bắc"
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	var near_berth := Vector2(global_position.x, global_position.z).distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0
	_ap_phase = 1 if near_berth else 2
	_ap_wp_idx = _pick_starting_waypoint(_ap_route)
	_ap_timer = 0.0
	_horn_pulse_t = 2.6
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Kéo còi rời cầu cảng! Kilo 636 HQ-182 xuất kích tuần tra Tuyến Bắc hướng Song Tử Tây!")


func start_rescue_mission() -> void:
	_ap_route_id = "rescue"
	_ap_route = RESCUE_WAYPOINTS
	_ap_mission_label = "Cứu hộ ngoài khơi"
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	var near_berth := Vector2(global_position.x, global_position.z).distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 75.0
	_ap_phase = 1 if near_berth else 2
	_ap_wp_idx = _pick_starting_waypoint(_ap_route)
	_ap_timer = 0.0
	_horn_pulse_t = 2.6
	_floodlight_manual = 1
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Kilo 636 HQ-182 bật đèn hiệu xuất kích cứu hộ ngư dân ngoài khơi và sẽ tự quay về neo cầu cảng!")


func start_gps_autopilot(target_xz: Vector2, label: String = "") -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var route: Array[Vector2] = []
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, target_xz, false)
	if route.is_empty():
		route = [target_xz]
	var final_wp := route[route.size() - 1]
	_ap_route_id = "gps"
	_ap_route = route
	_ap_mission_label = "Tự Lái GPS" if label.is_empty() else ("GPS: " + label)
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	_ap_phase = 1 if _is_moored_at_berth else 2
	_ap_wp_idx = 0
	_ap_timer = 0.0
	_horn_pulse_t = 2.0 if _is_moored_at_berth else 0.0
	var tag := ("[%s] " % label) if not label.is_empty() else ""
	var depth_note := " (nổi mặt nước)" if _target_depth < 1.0 else (" (giữ độ sâu -%.0fm)" % _target_depth)
	submarine_announcement.emit("[Kilo 636] Phó Thuyền Trưởng AI: Bắt đầu tự hành tới điểm GPS %s(%.0f, %.0f)%s!" % [tag, final_wp.x, final_wp.y, depth_note])


func _build_safe_return_route(cur: Vector2) -> Array[Vector2]:
	var wps: Array[Vector2] = []
	# V6.0.1: Approach strictly from East parallel to Main Pier 1: (108, 118) -> (104, 28) -> (68, 16.5)
	# so bow enters heading West (yaw ~ PI/2) cleanly alongside Pier 1 with zero concrete clipping!
	var gate := Vector2(108.0, 118.0)
	var east_turn := Vector2(104.0, 28.0)
	var berth := Vector2(BERTH_POS.x, BERTH_POS.z)
	if cur.x >= 84.0 and cur.x <= 120.0 and cur.y >= 16.0 and cur.y <= 52.0:
		if cur.distance_to(east_turn) > 14.0:
			wps.append(east_turn)
		wps.append(berth)
		return wps
	if cur.distance_to(gate) > 45.0 and _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		var routed: Array[Vector2] = _ocean_physics.call("build_safe_marine_route", cur, gate, false)
		for wp in routed:
			wps.append(wp)
	if wps.is_empty() or wps[wps.size() - 1].distance_to(gate) > 8.0:
		wps.append(gate)
	wps.append(east_turn)
	wps.append(berth)
	return wps


func recall_to_berth() -> void:
	if _is_moored_at_berth:
		autopilot_mission = false
		_ap_phase = 0
		_ap_mission_label = "Neo Quân Cảng"
		submarine_announcement.emit("[Kilo 636] Tàu ngầm HQ-182 Hà Nội hiện đã neo đậu an toàn tại Cầu Cảng 1.")
		return
	var cur := Vector2(global_position.x, global_position.z)
	_ap_route_id = "return"
	_ap_route = _build_safe_return_route(cur)
	_ap_mission_label = "Tự Động Neo Cảng"
	_target_depth = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	autopilot_mission = true
	_ap_wp_idx = 0
	_ap_timer = 0.0
	if cur.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 22.0 and cur.y >= 15.5 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.65:
		_ap_phase = 3
	else:
		_ap_phase = 2
	submarine_announcement.emit("Phó Thuyền Trưởng AI: Nhận lệnh Neo Cảng! Kilo 636 HQ-182 nổi mặt nước & tiếp cận song song về Cầu Cảng 1 (68, 16.5).")


func get_autopilot_save_state() -> Dictionary:
	return {
		"autopilot": autopilot_mission,
		"ap_phase": _ap_phase,
		"ap_wp_idx": _ap_wp_idx,
		"ap_route_id": _ap_route_id,
		"ap_mission_label": _ap_mission_label,
	}


func restore_autopilot_state(st: Dictionary) -> void:
	_ap_route_id = str(st.get("ap_route_id", "patrol"))
	_ap_mission_label = str(st.get("ap_mission_label", "Neo Quân Cảng"))
	autopilot_mission = bool(st.get("autopilot", false))
	_ap_phase = int(st.get("ap_phase", 2 if autopilot_mission else 0))
	var rebuilt_dynamic_route := false
	if _ap_route_id == "return":
		_ap_route = _build_safe_return_route(Vector2(global_position.x, global_position.z))
		rebuilt_dynamic_route = true
	elif _ap_route_id == "gps":
		if _game_state != null and bool(_game_state.gps_active):
			var gp: Vector3 = _game_state.gps_target
			_ap_route = _ocean_physics.call("build_safe_marine_route", Vector2(global_position.x, global_position.z), Vector2(gp.x, gp.z), false) if (_ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route")) else [Vector2(gp.x, gp.z)]
			rebuilt_dynamic_route = true
		else:
			autopilot_mission = false
			_ap_phase = 0
			_ap_route_id = "patrol"
			_ap_route = PATROL_WAYPOINTS
	else:
		_ap_route = _route_from_id(_ap_route_id)
	_ap_wp_idx = 0 if rebuilt_dynamic_route else clampi(int(st.get("ap_wp_idx", 0)), 0, maxi(0, _ap_route.size() - 1))
	_ap_timer = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0
	_cam_follow_yaw = _yaw

	# Re-evaluate moored state cleanly (also migrates legacy (68.0, 18.0) moored saves onto (68.0, 16.5)!)
	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	var near_berth := (not autopilot_mission) and (_current_depth < 0.5) and (d_berth < 2.2) and (absf(angle_difference(_yaw, BERTH_YAW)) < 0.20)
	if near_berth:
		_set_moored_at_berth(true)
	else:
		_set_moored_at_berth(false)
		_buoyancy_blend = 1.0


func set_target_depth(depth_m: float) -> void:
	if autopilot_mission:
		autopilot_mission = false
		_ap_phase = 0
	_target_depth = clampf(depth_m, 0.0, MAX_DEPTH_M)
	if _target_depth > 0.5 and _is_moored_at_berth:
		_set_moored_at_berth(false)


func set_throttle_override(throttle_norm: float) -> void:
	_throttle_override = clampf(throttle_norm, -1.0, 1.0)
	_use_throttle_override = absf(_throttle_override) > 0.02
	if autopilot_mission:
		autopilot_mission = false
		_ap_phase = 0
		_ap_mission_label = "Thủ Trưởng Trực Tiếp Lái"
		submarine_announcement.emit("Chỉ Huy Trưởng chuyển sang lái trực tiếp (EOT) tàu ngầm Kilo 636 HQ-182!")
	if _use_throttle_override and _is_moored_at_berth:
		_set_moored_at_berth(false)
		submarine_announcement.emit("Tháo dây neo & thu cầu lên tàu — Kilo 636 HQ-182 Hà Nội rời cầu cảng!")


func set_touch_rudder(rudder_in: float) -> void:
	_touch_rudder = clampf(rudder_in, -1.0, 1.0)


func get_sub_telemetry_dict() -> Dictionary:
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var nf: float = _game_state.night_factor if _game_state != null else 0.0
	var flood_on := (_floodlight_manual == 1) or (_floodlight_manual == 0 and (_current_depth > 6.0 or nf > 0.55))
	return {
		"knots": absf(_speed_mps) * MPS_TO_KNOTS,
		"speed_mps": _speed_mps,
		"depth": _current_depth,
		"target_depth": _target_depth,
		"heading": hdg,
		"pwr_pct": _reactor_power_pct,
		"rudder": _rudder,
		"heel_deg": rad_to_deg(_roll_rad),
		"throttle": _throttle_override if _use_throttle_override else (clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0) if _speed_mps < 0.0 else clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)),
		"floodlight_on": flood_on,
		"periscope_on": _periscope_mode,
		"cam_mode": 1 if _periscope_mode else 0,
		"autopilot_active": autopilot_mission,
		"autopilot_mode": _ap_route_id if autopilot_mission else "",
		"moored": _is_moored_at_berth,
		"walking_interior": _is_walking_interior,
		"mission_label": _ap_mission_label if autopilot_mission else ("Đang đi trong khoang" if _is_walking_interior else ("Đang trực tiếp lái" if _is_controlling else "Neo Cầu Cảng 1 (HQ-182)")),
	}


func is_autopilot_active() -> bool:
	return autopilot_mission


func is_moored_at_berth() -> bool:
	return _is_moored_at_berth


func is_walking_interior() -> bool:
	return _is_walking_interior


func is_near_berth_surface(max_dist_m: float = 28.0, max_depth_m: float = 1.5, max_speed_mps: float = 0.8) -> bool:
	if _is_moored_at_berth:
		return true
	var d_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	return d_berth < max_dist_m and _current_depth < max_depth_m and absf(_speed_mps) < max_speed_mps


func clear_interior_walk_and_throttle() -> void:
	_is_walking_interior = false
	_use_throttle_override = false
	_throttle_override = 0.0
	_touch_rudder = 0.0


func enter_interior_walk_mode() -> void:
	_is_controlling = false
	_is_walking_interior = true
	_rmb_looking = false
	GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	if _chase_cam != null:
		_chase_cam.current = false
	if _periscope_cam != null:
		_periscope_cam.current = false
	if not autopilot_mission and absf(_speed_mps) > 0.45 and not _use_throttle_override:
		if _speed_mps < 0.0:
			_throttle_override = clampf(_speed_mps / MAX_REVERSE_MPS, -1.0, 0.0)
		else:
			_throttle_override = clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
		_use_throttle_override = true


func exit_interior_walk_mode(player: Node3D = null) -> void:
	_is_walking_interior = false
	if player != null and is_instance_valid(player):
		_player_ref = player
		player.global_position = global_position + Vector3(0.0, 4.0, 0.0)
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = Vector3.ZERO
	_is_controlling = true
	_rmb_looking = false
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	_apply_active_camera()


func launch_vls() -> void:
	# Authentic Kilo 636 Klub-S (3M-54E) cruise missile launch breaching cleanly from bow/forward launch zone!
	var entry := _vls_pool[_vls_next_idx]
	var slot := _vls_next_idx
	_vls_next_idx = (_vls_next_idx + 1) % _vls_pool.size()
	var side_x := -1.25 if (slot % 2 == 0) else 1.25
	var local_y := 1.4 if _current_depth < 3.0 else -0.6
	var launch_pos := _hull_root.to_global(Vector3(side_x, local_y, -33.5))
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()

	var node: Node3D = entry["node"]
	entry["active"] = true
	entry["age"] = 0.0
	entry["pos"] = launch_pos
	entry["dir"] = Vector3.UP
	entry["horiz_dir"] = fwd
	entry["speed"] = 20.0
	node.global_position = launch_pos
	node.basis = Basis.IDENTITY
	node.visible = true
	if AudioManager != null and AudioManager.has_method("play_vls_launch"):
		AudioManager.call("play_vls_launch")
	submarine_announcement.emit("Phóng tên lửa hành trình Klub-S (3M-54E) từ tàu ngầm Kilo 636 HQ-182!")


func launch_torpedo() -> void:
	var entry := _torp_pool[_torp_next_idx]
	var slot := _torp_next_idx
	_torp_next_idx = (_torp_next_idx + 1) % _torp_pool.size()
	var side_x := -1.3 if (slot % 2 == 0) else 1.3
	var launch_pos := _hull_root.to_global(Vector3(side_x, -1.6, -36.5))
	var fwd := (-_hull_root.global_transform.basis.z).normalized()

	var node: Node3D = entry["node"]
	entry["active"] = true
	entry["age"] = 0.0
	entry["pos"] = launch_pos
	entry["dir"] = fwd
	entry["speed"] = 36.0
	node.global_position = launch_pos
	node.look_at(launch_pos + fwd * 20.0, Vector3.UP)
	node.visible = true
	if AudioManager != null and AudioManager.has_method("play_torpedo_launch"):
		AudioManager.call("play_torpedo_launch")
	submarine_announcement.emit("Phóng ngư lôi hạng nặng 533mm từ ống phóng mũi Kilo 636 HQ-182!")


# ==============================================================================
# SHARED VEHICLE CONTRACT (group: "interactable_vehicles")
# ==============================================================================
func get_interact_prompt() -> String:
	return "[E] Cầm Lái Tàu Ngầm Kilo 636 · HQ-182"


func get_interact_world_pos() -> Vector3:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 28.0 and _current_depth < 6.0:
		return PIER_INTERACT_POS
	return global_position + Vector3(0.0, 4.5, 0.0)


func get_interact_radius() -> float:
	return 24.0


## Expanded multi-zone boarding check: Pier gangway/center/starboard, dorsal deck, OR swimming beside surfaced hull!
func is_player_in_boarding_zone(ppos: Vector3) -> bool:
	if _current_depth > 8.0:
		return false
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 28.0:
		# Pier boarding apron (x in [54..84], z in [-3..9], y >= 1.5) — clears gangway door cleanly at x>=61.5!
		if ppos.x >= 54.0 and ppos.x <= 84.0 and ppos.z >= -3.0 and ppos.z <= 9.0 and ppos.y >= 1.5:
			return true
	# Dorsal deck or swimming close alongside the 73.8m x 9.9m Kilo 636 hull in local hull space
	var local_p := to_local(ppos)
	if absf(local_p.x) <= 13.5 and absf(local_p.z) <= 40.0 and local_p.y >= -3.5 and local_p.y <= 9.5:
		return true
	return ppos.distance_squared_to(get_interact_world_pos()) <= 20.0 * 20.0


func get_boarding_distance_sq(ppos: Vector3) -> float:
	# Return a tight virtual distance when on the right pier apron (x>=61.5), dorsal deck, or swimming beside hull!
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 28.0 and ppos.x >= 61.5 and ppos.x <= 84.0 and ppos.z >= -3.0 and ppos.z <= 9.0 and ppos.y >= 1.5:
		return 1.2
	var local_p := to_local(ppos)
	if absf(local_p.x) <= 13.5 and absf(local_p.z) <= 40.0 and local_p.y >= -3.5 and local_p.y <= 9.5:
		return 1.5
	return ppos.distance_squared_to(get_interact_world_pos())


func enter_vehicle(player: Node3D) -> void:
	_player_ref = player
	if not _is_walking_interior:
		clear_interior_walk_and_throttle()
	else:
		_is_walking_interior = false
	if player != null and is_instance_valid(player):
		player.global_position = global_position + Vector3(0.0, 4.0, 0.0)
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity = Vector3.ZERO
	_is_controlling = true
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.18
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	_apply_active_camera()


func exit_vehicle() -> Vector3:
	_is_controlling = false
	_is_walking_interior = false
	_rmb_looking = false
	GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_rudder = 0.0
	_use_throttle_override = false
	_throttle_override = 0.0
	_periscope_mode = false
	if _chase_cam != null:
		_chase_cam.current = false
	if _periscope_cam != null:
		_periscope_cam.current = false
	_player_ref = null

	var pos2 := Vector2(global_position.x, global_position.z)
	# If exiting close to Main Pier 1 berth while surfaced and idle, secure mooring lines & gangway cleanly!
	if not autopilot_mission and _current_depth < 1.0 and pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 6.5:
		_speed_mps = 0.0
		_current_depth = 0.0
		_target_depth = 0.0
		_set_moored_at_berth(true)

	if pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 55.0:
		return PIER_EXIT_POS
	if pos2.x >= 8.0 and pos2.x <= 128.0 and pos2.y >= -20.0 and pos2.y <= 35.0:
		return Vector3(clampf(pos2.x, 18.0, 120.0), 3.05, 2.0)
	if pos2.x >= -114.0 and pos2.x <= -14.0 and pos2.y >= -58.0 and pos2.y <= 15.0:
		return Vector3(clampf(pos2.x, -102.0, -24.0), 3.05, -36.0)
	if pos2.distance_to(DK1_CENTER) < 75.0:
		return Vector3(1541.2, 3.35, 1320.0)
	return PIER_EXIT_POS


func is_player_controlling() -> bool:
	return _is_controlling


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	_touch_move = move_vec.limit_length(1.0)
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
		if _periscope_mode:
			_periscope_yaw = wrapf(_periscope_yaw - look_delta.x * 0.0045, -PI, PI)
			_periscope_pitch = clampf(_periscope_pitch - look_delta.y * 0.0038, -0.35, 0.35)
		else:
			_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * 0.0052, -PI, PI)
			_orbit_pitch = clampf(_orbit_pitch - look_delta.y * 0.0042, -0.58, 0.32)


func get_hud_telemetry() -> String:
	var knots := absf(_speed_mps) * MPS_TO_KNOTS
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var mode_tag := "AI TUẦN TRA" if autopilot_mission else ("KÍNH TIỀM VỌNG" if _periscope_mode else "CHỈ HUY")
	var pwr_label := "Ắc Quy" if _current_depth > 12.0 else "Diesel-Điện"
	return "Tàu Ngầm Kilo 636 · HQ-182 Hà Nội · %.1f kt · Sâu %.0fm · %s %d%% · HDG %03d° · %s" % [
		knots,
		_current_depth,
		pwr_label,
		int(round(_reactor_power_pct)),
		hdg,
		mode_tag,
	]


func get_action_buttons() -> Array[Dictionary]:
	return _action_buttons


func trigger_action(action_id: String) -> void:
	match action_id:
		"dive":
			if autopilot_mission:
				autopilot_mission = false
				_ap_phase = 0
			_target_depth = clampf(_target_depth + 25.0, 0.0, MAX_DEPTH_M)
			if _is_moored_at_berth:
				_set_moored_at_berth(false)
			submarine_announcement.emit("Bơm két dằn: Lặn xuống độ sâu mục tiêu -%.0fm!" % _target_depth)
		"surface":
			if autopilot_mission:
				autopilot_mission = false
				_ap_phase = 0
			_target_depth = 0.0
			submarine_announcement.emit("Xả khí nén két dằn: Nổi lên mặt nước!")
		"periscope":
			_periscope_mode = not _periscope_mode
			if _periscope_mode:
				_periscope_yaw = 0.0
				_periscope_pitch = 0.0
				if _current_depth > 18.0:
					_target_depth = 12.5
				submarine_announcement.emit("Nâng kính tiềm vọng tiến công Kilo 636!")
			_apply_active_camera()
		"vls":
			launch_vls()
		"torpedo":
			launch_torpedo()
		"sonar_ping":
			if _game_state != null and _game_state.has_method("trigger_radar_long_scan"):
				_game_state.call("trigger_radar_long_scan", 30.0)
			submarine_announcement.emit("Sonar MGK-400 Kilo 636 HQ-182: Phát xung quét 360° phát hiện mục tiêu & sinh vật biển!")
		"depth_up":
			set_target_depth(_target_depth - 20.0)
			submarine_announcement.emit("Tăng độ nổi: Mục tiêu -%.0fm" % _target_depth)
		"depth_down":
			set_target_depth(_target_depth + 20.0)
			submarine_announcement.emit("Bơm két dằn lặn sâu: Mục tiêu -%.0fm" % _target_depth)
		"depth_abyss":
			set_target_depth(182.0)
			_floodlight_manual = 1
			submarine_announcement.emit("Lặn thám hiểm Rãnh Đại Dương (-182m) & bật đèn pha đáy biển!")
		"floodlight":
			if _floodlight_manual == 1:
				_floodlight_manual = -1
			else:
				_floodlight_manual = 1
			submarine_announcement.emit("Đèn pha đáy biển Kilo 636 HQ-182: %s" % ("BẬT" if _floodlight_manual == 1 else "TẮT"))
		"autopilot":
			if autopilot_mission:
				recall_to_berth()
			else:
				start_autopilot_patrol()
		"gps_auto", "autopilot_gps":
			if autopilot_mission and _ap_route_id == "gps":
				autopilot_mission = false
				_ap_phase = 0
				_ap_route_id = "patrol"
				_ap_mission_label = "Thủ Trưởng Trực Tiếp Lái"
				submarine_announcement.emit("[Kilo 636] Đã tắt chế độ Tự Lái GPS.")
			elif _game_state != null and bool(_game_state.gps_active):
				var gp: Vector3 = _game_state.gps_target
				start_gps_autopilot(Vector2(gp.x, gp.z), str(_game_state.gps_label))
			else:
				gps_pin_needed.emit()
		"return_berth", "dock":
			recall_to_berth()
		"interior_walk", "enter_interior":
			interior_walk_requested.emit()


func _apply_active_camera() -> void:
	if not _is_controlling:
		return
	if _chase_cam != null:
		_chase_cam.current = not _periscope_mode
		if not _periscope_mode:
			_chase_cam.make_current()
	if _periscope_cam != null:
		_periscope_cam.current = _periscope_mode
		if _periscope_mode:
			_periscope_cam.make_current()
