extends Node3D
class_name CQBoat

## Xuong CQ-01 High-Speed Naval Patrol RIB Craft (Metal iOS 60 FPS)
## - Moored cleanly at (106.0, 0.0, -17.6) with bow facing open NE (+X/-Z, yaw = -PI/4)
## - High-detail CQ01_Boat.glb V-hull + continuous RIB collar + transparent glass cabin
## - Emissive cyan dashboard gauges, rotating mini-radar bar, flashing blue beacon (0 dynamic lights!)
## - Articulated twin outboard engines pivoting with Newton's 3rd law steering + spinning 3-blade propellers
## - Coupled 3-DOF planing hydrodynamics (deep inward bank 14-22 deg, chine-skid drift 8-16 deg)
## - Exact 6-wave Gerstner buoyancy + persistent CurvedWakeTrail (1 DC) + high-speed roostertail plume (1 DC)
## - Smooth obstacle avoidance keeping clear of Truong Sa island, piers, breakwaters & DK1 pilings

signal boat_announcement(msg: String)
signal gps_pin_needed()

const ShipBowWaveVFXScript := preload("res://scenes/vehicles/ship_bow_wave_vfx.gd")
const BERTH_POS := Vector3(106.0, 0.0, -17.6)
const BERTH_YAW: float = -PI * 0.25
const CQ_PRE_BERTH := Vector2(116.0, -28.0)
const CQ_OUTER_GATE := Vector2(510.0, -52.0)
const CQ_BERTH_CAPTURE_R: float = 4.5
const CQ_BERTH_GLIDE_MAX_MPS: float = 2.2
const PIER_INTERACT_POS := Vector3(106.0, 2.85, -9.5)
const PIER_EXIT_POS := Vector3(106.0, 3.05, -7.5)
const DK1_CENTER := Vector2(1555.0, 1315.0)
const OIL_RIG_CENTER := Vector2(220.0, 2620.0)
const FSO_CENTER := Vector2(550.0, 2710.0)
const FSO_SPM_CENTER := Vector2(475.0, 2690.0)
const DRAFT_M: float = 0.8
const HALF_BEAM_M: float = 1.4
const OVERBOARD_SIDE_OFFSET: float = HALF_BEAM_M + 2.8
const DK1_WEST_LANDING := Vector3(1540.4, 3.35, 1317.5)
const OIL_RIG_BOAT_LANDING := Vector3(203.2, 3.35, 2620.0)
const OIL_RIG_LANDING_XZ := Vector2(203.2, 2620.0)
const SONG_TU_TAY_PIER_EXIT := Vector3(-720.0, 3.05, -1586.0)
const SONG_TU_TAY_APPROACH_XZ := Vector2(-712.2, -1584.0)
const SINH_TON_PIER_EXIT := Vector3(1320.0, 3.05, 395.0)
const SINH_TON_APPROACH_XZ := Vector2(1327.8, 397.0)
const NAM_YET_PIER_EXIT := Vector3(-1350.0, 3.05, -220.5)
const NAM_YET_APPROACH_XZ := Vector2(-1342.2, -218.5)
const DA_LON_LANDING_EXIT := Vector3(2734.0, 2.35, -2374.0)
const DA_LON_APPROACH_XZ := Vector2(2712.0, -2354.0)
const DA_TAY_LANDING_EXIT := Vector3(-2950.0, 2.15, 1512.0)
const DA_TAY_APPROACH_XZ := Vector2(-2950.0, 1534.0)
const AN_BANG_LANDING_EXIT := Vector3(3250.0, 2.10, 2096.0)
const AN_BANG_APPROACH_XZ := Vector2(3250.0, 2068.0)
const TRUONG_SA_BEACH_XZ := Vector2(116.0, -98.0)
const MAX_FORWARD_MPS: float = 18.5  # ~66.6 km/h planing speed
const MAX_REVERSE_MPS: float = 5.5
const PARAM_RT_INTENSITY: StringName = &"u_intensity"
const PARAM_RT_SCROLL: StringName = &"u_scroll"
const PARAM_RT_DAY_FACTOR: StringName = &"u_day_factor"
const PARAM_RT_SUN_COLOR: StringName = &"u_sun_color"
const PARAM_RT_STORM_FACTOR: StringName = &"u_storm_factor"
const PARAM_FLAG_WIND_DIR: StringName = &"u_wind_dir"
const PARAM_FLAG_WIND_STR: StringName = &"u_wind_strength"
const PARAM_FLAG_PHASE: StringName = &"u_flag_phase"
const PARAM_FLAG_TEX: StringName = &"u_flag_tex"
const SAT_ISLAND_ELLIPSES: Array[Vector4] = [
	Vector4(-720.0, -1650.0, 106.0, 76.0),  # Song Tu Tay
	Vector4(1320.0,   340.0,  92.0, 64.0),  # Sinh Ton
	Vector4(-1350.0, -280.0, 100.0, 70.0),  # Nam Yet
	Vector4(2850.0, -2450.0, 199.0, 149.0), # Dao Da Lon
	Vector4(-2950.0, 1450.0, 129.0,  96.0), # Dao Da Tay
	Vector4(3250.0,  2150.0, 112.0,  86.0), # Dao An Bang
]

var _is_controlling: bool = false
var _player_ref: Node3D = null
var _camera_mode: int = 0  # 0 = 3rd-person chase, 1 = 1st-person cabin helm
var _beacon_enabled: bool = true
var _auto_docking: bool = false
var _gps_autopilot: bool = false
var _gps_route: Array[Vector2] = []
var _gps_wp_idx: int = 0
var _gps_target_label: String = ""
var _dock_route: Array[Vector2] = []
var _dock_wp_idx: int = 0
var _dock_stall_timer: float = 0.0
var _dock_stall_best_dist: float = INF
var _dock_stall_wp_idx: int = -1
var _dock_wall_hit_frames: int = 0
var _dock_unstick_timer: float = 0.0
var _dock_berthing_glide: bool = false
var _last_obstacle_collided: bool = false
var _active_route_cache: PackedVector2Array = PackedVector2Array()

var _hydro: ShipHydrodynamics3DOF = null
var _has_ocean_orb_slope: bool = false
var _has_ocean_wave_forces: bool = false
var _has_ocean_calm: bool = false
var _has_seabed_depth: bool = false
var _has_ukc: bool = false
var _last_exit_was_overboard: bool = false
var _telemetry_dict: Dictionary = {}
var _active_throttle: float = 0.0
var _prev_pos_xz: Vector2 = Vector2(BERTH_POS.x, BERTH_POS.z)
var _moored_idle: bool = true

var _yaw: float = BERTH_YAW
var _speed_mps: float = 0.0
var _steer_angle: float = 0.0
var _pitch_rad: float = 0.0
var _roll_rad: float = 0.0
var _heave_vel: float = 0.0
var _pitch_vel: float = 0.0
var _roll_vel: float = 0.0
var _head_sea_chop: float = 0.0
var _bow_encounter: float = 0.0
var _prop_spin_rad: float = 0.0
var _anim_t: float = 0.0
var _roostertail_intensity: float = 0.0
var _roostertail_scroll: float = 0.0

var _touch_move: Vector2 = Vector2.ZERO
var _touch_steer: float = 0.0
var _touch_gas_pedal: float = 0.0
var _touch_brake_pedal: float = 0.0
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = -0.18
var _cabin_look_yaw: float = 0.0
var _cabin_look_pitch: float = -0.04
var _cam_idle_timer: float = 0.0
var _cam_follow_yaw: float = BERTH_YAW
var _rmb_looking: bool = false

var _hull_root: Node3D = null
var _hull_collider: CollisionShape3D = null
var _game_state: Node = null
var _ocean_physics: Node = null
var _radar_bar: Node3D = null
var _beacon_mat: StandardMaterial3D = null
var _beacon_halo: MeshInstance3D = null
var _port_engine: Node3D = null
var _stbd_engine: Node3D = null
var _port_prop: Node3D = null
var _stbd_prop: Node3D = null
var _outboards_mm: MultiMeshInstance3D = null
var _outboard_props_mm: MultiMeshInstance3D = null
var _last_outboard_yaw: float = 999.0
var _last_outboard_trim: float = 999.0
var _idle_phys_accum: float = 0.0
static var _cached_outboard_mesh: ArrayMesh = null
static var _cached_outboard_mat: StandardMaterial3D = null
static var _cached_outboard_prop_mesh: ArrayMesh = null
static var _cached_outboard_prop_mat: StandardMaterial3D = null
var _curved_wake: CurvedWakeTrail = null
var _bow_wave_vfx: ShipBowWaveVFX = null
var _roostertail_mi: MeshInstance3D = null
var _roostertail_mesh: ArrayMesh = null
var _roostertail_shader: Shader = null
var _roostertail_mat: ShaderMaterial = null
var _flag_mi: MeshInstance3D = null
var _flag_mat: ShaderMaterial = null
var _dash_gauge_mat: StandardMaterial3D = null

var _chase_pivot: Node3D = null
var _chase_cam: Camera3D = null
var _cabin_cam: Camera3D = null
var _cached_psv: Node3D = null
var _psv_lookup_t: float = 0.0

# Preallocated reusable action button list (zero allocations)
var _action_buttons: Array[Dictionary] = [
	{"id": "cam", "label": "Góc nhìn"},
	{"id": "gps_auto", "label": "Chạy GPS"},
	{"id": "dock", "label": "Neo Cảng"},
	{"id": "beacon", "label": "Đèn"},
]


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_ocean_physics = get_node_or_null("/root/OceanPhysics")
	_has_ocean_orb_slope = (_ocean_physics != null and _ocean_physics.has_method("sample_wave_orbital_and_slope"))
	_has_ocean_wave_forces = (_ocean_physics != null and _ocean_physics.has_method("sample_vessel_wave_forces_4pt"))
	_has_ocean_calm = (_ocean_physics != null and _ocean_physics.has_method("get_ocean_calm_factor"))
	_has_seabed_depth = (_ocean_physics != null and _ocean_physics.has_method("sample_seabed_depth"))
	_has_ukc = (_ocean_physics != null and _ocean_physics.has_method("sample_under_keel_clearance"))
	rotation_order = EULER_ORDER_YXZ
	add_to_group("interactable_vehicles")

	_hydro = ShipHydrodynamics3DOF.new()
	_hydro.configure({
		"displacement_tons": 3.8,
		"length_m": 9.2,
		"beam_m": 2.8,
		"rudder_arm_m": 4.2,
		"max_fwd_mps": MAX_FORWARD_MPS,
		"max_rev_mps": MAX_REVERSE_MPS,
		"max_rudder_rad": deg_to_rad(36.0),
		"rudder_slew_rps": deg_to_rad(110.0),
		"thrust_accel": 8.4,
		"drag_quad": 0.0225,
		"sway_drag_lin": 1.05,
		"sway_drag_quad": 0.72,
		"yaw_inertia_k": 0.95,
		"yaw_damp_lin": 1.15,
		"yaw_damp_quad": 2.95,
		"rudder_lift_k": 0.068,
		"prop_wash_k": 65.0,
		"heel_rudder_k": 0.015,
		"heel_centripetal_k": 0.024,
		"is_planing_hull": true,
	})

	global_position = BERTH_POS
	_prev_pos_xz = Vector2(BERTH_POS.x, BERTH_POS.z)
	_yaw = BERTH_YAW
	rotation = Vector3(0.0, _yaw, 0.0)

	_build_hull_and_parts()
	_build_cameras()
	_sync_buoyancy_and_wake(0.016)


func _build_hull_and_parts() -> void:
	_hull_root = Node3D.new()
	_hull_root.name = "HullVisual"
	add_child(_hull_root)

	# Basic boat hull collider when moored/unoccupied (disabled while controlled!)
	var hull_body := StaticBody3D.new()
	hull_body.name = "CQ01HullCollider"
	hull_body.collision_layer = 1
	hull_body.collision_mask = 0
	hull_body.position = Vector3(0.0, 0.85, 0.2)
	var hull_col := CollisionShape3D.new()
	var hull_box := BoxShape3D.new()
	hull_box.size = Vector3(3.1, 2.0, 9.2)
	hull_col.shape = hull_box
	hull_body.add_child(hull_col)
	_hull_root.add_child(hull_body)
	_hull_collider = hull_col

	# 1. Load Blender PBR CQ01_Boat.glb (uncompressed, single multi-material mesh, bow = -Z)
	var glb_path := "res://assets/models/CQ01_Boat.glb"
	var loaded_glb := false
	if ResourceLoader.exists(glb_path):
		var packed := load(glb_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				inst.name = "CQ01Model"
				_hull_root.add_child(inst)
				_configure_metal_meshes(inst)
				loaded_glb = true

	if not loaded_glb:
		_build_fallback_hull()

	# 2. Live Emissive Cyan Dashboard Gauges inside transparent glass cabin (0 OmniLights!)
	_dash_gauge_mat = StandardMaterial3D.new()
	_dash_gauge_mat.albedo_color = Color(0.10, 0.92, 1.0)
	_dash_gauge_mat.emission_enabled = true
	_dash_gauge_mat.emission = Color(0.12, 0.94, 1.0)
	_dash_gauge_mat.emission_energy_multiplier = 2.6
	_dash_gauge_mat.roughness = 0.25

	var dash_panel := Node3D.new()
	dash_panel.name = "CabinDashGauges"
	dash_panel.position = Vector3(0.0, 1.37, -0.64)
	dash_panel.rotation.x = -0.42
	_hull_root.add_child(dash_panel)

	var mfd_mesh := BoxMesh.new()
	mfd_mesh.size = Vector3(0.36, 0.20, 0.03)
	mfd_mesh.material = _dash_gauge_mat
	var mfd_l := MeshInstance3D.new()
	mfd_l.mesh = mfd_mesh
	mfd_l.position = Vector3(-0.34, 0.0, 0.0)
	mfd_l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dash_panel.add_child(mfd_l)

	var gauge_mesh := CylinderMesh.new()
	gauge_mesh.top_radius = 0.075
	gauge_mesh.bottom_radius = 0.075
	gauge_mesh.height = 0.025
	gauge_mesh.radial_segments = 12
	gauge_mesh.material = _dash_gauge_mat
	for gx in [0.18, 0.36, 0.52]:
		var gmi := MeshInstance3D.new()
		gmi.mesh = gauge_mesh
		gmi.position = Vector3(gx, 0.02, 0.0)
		gmi.rotation.x = PI * 0.5
		gmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dash_panel.add_child(gmi)

	# 3. Rotating Mini-Radar Bar on Radar Arch Pedestal (0, 2.86, +1.32)
	_radar_bar = Node3D.new()
	_radar_bar.name = "MiniRadarSpinner"
	_radar_bar.position = Vector3(0.0, 2.86, 1.32)
	_hull_root.add_child(_radar_bar)
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	WorldBuilderUtils.add_box(_radar_bar, Vector3(0.0, 0.0, 0.0), Vector3(0.92, 0.08, 0.14), m_white, false, false)
	WorldBuilderUtils.add_box(_radar_bar, Vector3(0.0, 0.0, 0.0), Vector3(0.20, 0.12, 0.18), m_navy, false, false)

	# 4. Flashing Blue Naval Patrol Beacon on Cabin Roof (emissive + additive glow shell, 0 lights!)
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(0.12, 0.52, 1.0)
	_beacon_mat.emission_enabled = true
	_beacon_mat.emission = Color(0.15, 0.62, 1.0)
	_beacon_mat.emission_energy_multiplier = 3.8
	_beacon_mat.roughness = 0.20

	var beacon_base := Node3D.new()
	beacon_base.name = "PatrolBeacon"
	beacon_base.position = Vector3(0.0, 2.22, -0.35)
	_hull_root.add_child(beacon_base)
	WorldBuilderUtils.add_cylinder(beacon_base, Vector3(0.0, 0.0, 0.0), 0.11, 0.13, 0.10, m_navy, false, false, 10)
	WorldBuilderUtils.add_cylinder(beacon_base, Vector3(0.0, 0.13, 0.0), 0.095, 0.105, 0.18, _beacon_mat, false, false, 12)

	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = 0.36
	halo_mesh.height = 0.72
	halo_mesh.radial_segments = 12
	halo_mesh.rings = 6
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(0.18, 0.65, 1.0, 0.32)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo_mesh.material = halo_mat
	_beacon_halo = MeshInstance3D.new()
	_beacon_halo.mesh = halo_mesh
	_beacon_halo.position = Vector3(0.0, 0.14, 0.0)
	_beacon_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beacon_base.add_child(_beacon_halo)

	# Port (Red), Starboard (Green), and Masthead (White) nav light beads
	WorldBuilderUtils.add_box(_hull_root, Vector3(-0.98, 2.10, -0.55), Vector3(0.10, 0.10, 0.16), WorldBuilderUtils.get_mat("beacon_red"), false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3( 0.98, 2.10, -0.55), Vector3(0.10, 0.10, 0.16), WorldBuilderUtils.get_mat("beacon_green"), false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3( 0.00, 2.98,  1.32), Vector3(0.09, 0.12, 0.09), WorldBuilderUtils.get_mat("beacon_white"), false, false)

	# 4B. Waving Vietnam National Flag on Port Radar-Arch Stainless Mast (apparent-wind shader, 1 DC, cast_shadow = OFF)
	_flag_mi = WorldBuilderUtils.add_vietnam_flag(_hull_root, Vector3(-0.68, 3.50, 1.64), 0.84, 0.56, false)
	if _flag_mi != null:
		_flag_mi.name = "CQ01_VietnamFlag"
		_flag_mi.rotation.y = -PI * 0.5
		_flag_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flag_mi.visibility_range_end = 340.0
		_flag_mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		_flag_mat = WorldBuilderUtils.make_vehicle_flag_mat()
		if _flag_mat != null:
			_flag_mi.material_override = _flag_mat
			_update_vehicle_flag_wind()

	# 5. Articulated Twin Outboard Engines via 2-instance MultiMeshInstance3D (16+ DCs -> 1-2 DCs!)
	_build_twin_outboards_multimesh()

	# 6. Dynamic Speed-Scaled Surface Foam Wake & Bow Spray Ribbons (zero dynamic alloc!)
	_build_dynamic_wake_meshes()

	# 7. Enforce <= 340m visibility_range_end + VISIBILITY_RANGE_FADE_DISABLED across entire _hull_root (-28 DCs!)
	_configure_metal_meshes(_hull_root)


static func _append_st_box(st: SurfaceTool, pos: Vector3, sz: Vector3, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var bm := BoxMesh.new()
	bm.size = sz
	var arrs := bm.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var b := Basis.from_euler(rot_euler)
	var xf := Transform3D(b, pos)
	for k in range(idxs.size()):
		var vi := idxs[k]
		st.set_color(col)
		st.set_normal((b * nrms[vi]).normalized())
		st.add_vertex(xf * verts[vi])


static func _append_st_cyl(st: SurfaceTool, pos: Vector3, r_top: float, r_bot: float, h: float, segs: int, col: Color, rot_euler: Vector3 = Vector3.ZERO) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	var arrs := cm.get_mesh_arrays()
	var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
	var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
	var b := Basis.from_euler(rot_euler)
	var xf := Transform3D(b, pos)
	for k in range(idxs.size()):
		var vi := idxs[k]
		st.set_color(col)
		st.set_normal((b * nrms[vi]).normalized())
		st.add_vertex(xf * verts[vi])


static func _get_or_build_outboard_mesh() -> ArrayMesh:
	if _cached_outboard_mesh != null:
		return _cached_outboard_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_dark := Color(0.11, 0.12, 0.14)
	var c_steel := Color(0.72, 0.75, 0.79)
	var c_red := Color(0.76, 0.12, 0.12)
	# Transom clamp bracket + contoured 250HP powerhead cowling + red accent + leg + cavitation plate + torpedo + skeg
	_append_st_box(st, Vector3(0.0, 0.12, -0.06), Vector3(0.24, 0.34, 0.18), c_steel)
	_append_st_box(st, Vector3(0.0, 0.34, 0.22), Vector3(0.42, 0.56, 0.68), c_dark)
	_append_st_box(st, Vector3(0.0, 0.42, 0.24), Vector3(0.44, 0.09, 0.58), c_red)
	_append_st_box(st, Vector3(0.0, -0.26, 0.14), Vector3(0.18, 0.72, 0.30), c_dark)
	_append_st_box(st, Vector3(0.0, -0.58, 0.18), Vector3(0.36, 0.05, 0.46), c_dark)
	_append_st_cyl(st, Vector3(0.0, -0.78, 0.16), 0.085, 0.075, 0.52, 10, c_dark, Vector3(PI * 0.5, 0.0, 0.0))
	_append_st_box(st, Vector3(0.0, -0.94, 0.18), Vector3(0.04, 0.24, 0.26), c_dark)
	_cached_outboard_mat = StandardMaterial3D.new()
	_cached_outboard_mat.vertex_color_use_as_albedo = true
	_cached_outboard_mat.roughness = 0.56
	_cached_outboard_mat.metallic = 0.24
	_cached_outboard_mat.metallic_specular = 0.28
	_cached_outboard_mesh = st.commit()
	if _cached_outboard_mesh != null and _cached_outboard_mesh.get_surface_count() > 0:
		_cached_outboard_mesh.surface_set_material(0, _cached_outboard_mat)
	return _cached_outboard_mesh


static func _get_or_build_outboard_prop_mesh() -> ArrayMesh:
	if _cached_outboard_prop_mesh != null:
		return _cached_outboard_prop_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_steel := Color(0.76, 0.79, 0.84)
	_append_st_cyl(st, Vector3.ZERO, 0.045, 0.055, 0.14, 8, c_steel, Vector3(PI * 0.5, 0.0, 0.0))
	for bi in range(3):
		var a := (float(bi) / 3.0) * TAU
		var holder_b := Basis(Vector3.BACK, a)
		var blade_b := holder_b * Basis(Vector3.UP, 0.42)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.09, 0.22, 0.02)
		var arrs := bm.get_mesh_arrays()
		var verts := arrs[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var nrms := arrs[Mesh.ARRAY_NORMAL] as PackedVector3Array
		var idxs := arrs[Mesh.ARRAY_INDEX] as PackedInt32Array
		var xf := Transform3D(blade_b, holder_b * Vector3(0.0, 0.14, 0.0))
		for k in range(idxs.size()):
			var vi := idxs[k]
			st.set_color(c_steel)
			st.set_normal((blade_b * nrms[vi]).normalized())
			st.add_vertex(xf * verts[vi])
	_cached_outboard_prop_mat = StandardMaterial3D.new()
	_cached_outboard_prop_mat.vertex_color_use_as_albedo = true
	_cached_outboard_prop_mat.roughness = 0.34
	_cached_outboard_prop_mat.metallic = 0.68
	_cached_outboard_prop_mesh = st.commit()
	if _cached_outboard_prop_mesh != null and _cached_outboard_prop_mesh.get_surface_count() > 0:
		_cached_outboard_prop_mesh.surface_set_material(0, _cached_outboard_prop_mat)
	return _cached_outboard_prop_mesh


func _build_twin_outboards_multimesh() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _get_or_build_outboard_mesh()
	mm.instance_count = 2
	_outboards_mm = MultiMeshInstance3D.new()
	_outboards_mm.name = "CQ01TwinOutboardsMM"
	_outboards_mm.multimesh = mm
	_outboards_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outboards_mm.visibility_range_end = 340.0
	_outboards_mm.visibility_range_end_margin = 35.0
	_outboards_mm.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_root.add_child(_outboards_mm)

	var pmm := MultiMesh.new()
	pmm.transform_format = MultiMesh.TRANSFORM_3D
	pmm.mesh = _get_or_build_outboard_prop_mesh()
	pmm.instance_count = 2
	_outboard_props_mm = MultiMeshInstance3D.new()
	_outboard_props_mm.name = "CQ01TwinOutboardPropsMM"
	_outboard_props_mm.multimesh = pmm
	_outboard_props_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_outboard_props_mm.visibility_range_end = 120.0
	_outboard_props_mm.visibility_range_end_margin = 16.0
	_outboard_props_mm.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	_hull_root.add_child(_outboard_props_mm)

	_last_outboard_yaw = 999.0
	_last_outboard_trim = 999.0
	_sync_twin_outboards_mm(0.0, 0.0, true)


func _sync_twin_outboards_mm(engine_yaw: float, engine_trim: float, force_props: bool) -> void:
	var eng_b := Basis.from_euler(Vector3(-engine_trim, engine_yaw, 0.0))
	var port_xf := Transform3D(eng_b, Vector3(-0.54, 0.56, 4.46))
	var stbd_xf := Transform3D(eng_b, Vector3( 0.54, 0.56, 4.46))
	var eng_dirty := absf(engine_yaw - _last_outboard_yaw) > 0.0005 or absf(engine_trim - _last_outboard_trim) > 0.0005
	if eng_dirty and _outboards_mm != null and _outboards_mm.multimesh != null:
		_last_outboard_yaw = engine_yaw
		_last_outboard_trim = engine_trim
		_outboards_mm.multimesh.set_instance_transform(0, port_xf)
		_outboards_mm.multimesh.set_instance_transform(1, stbd_xf)
	if (force_props or eng_dirty or not _moored_idle) and _outboard_props_mm != null and _outboard_props_mm.multimesh != null:
		_outboard_props_mm.multimesh.set_instance_transform(0, port_xf * Transform3D(Basis(Vector3.BACK, _prop_spin_rad), Vector3(0.0, -0.78, 0.44)))
		_outboard_props_mm.multimesh.set_instance_transform(1, stbd_xf * Transform3D(Basis(Vector3.BACK, -_prop_spin_rad), Vector3(0.0, -0.78, 0.44)))


func _build_dynamic_wake_meshes() -> void:
	# 1. Persistent World-Space Curved Wake Trail (1 DC, top_level = true, zero alloc, hidden when moored)
	_curved_wake = CurvedWakeTrail.new()
	_curved_wake.name = "CQ01CurvedWake"
	_curved_wake.configure(1.35, 4.6, 1.4, 7.5)
	_curved_wake.set_visibility_range(440.0)
	add_child(_curved_wake)

	# 2. Compact High-Speed Roostertail Water Plume behind twin outboards (1 DC, pure-ALU unshaded, hidden when idle)
	_build_roostertail_plume()

	# 3. Fast-Planing 3D Bow Wave Mustache + Hull Collars + 2-Tier Spray (attached to pitched/rolled _hull_root!)
	# Single consolidated bow wave & spray emitter (eliminates legacy duplicate chine-slam emitters!)
	_bow_wave_vfx = ShipBowWaveVFXScript.new()
	_bow_wave_vfx.name = "CQ01BowWaveVFX"
	_bow_wave_vfx.configure(8.5, 1.40, -4.25, 0.08, false, 0.52)
	_bow_wave_vfx.set_visibility_range(340.0, 280.0)
	_hull_root.add_child(_bow_wave_vfx)


func _build_roostertail_plume() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 5 longitudinal arch stations from twin outboard propellers (z = 0) arching aft to z = 4.8m
	var stations: Array[Vector4] = [
		# Vector4(z, y_bot, y_top, half_w)
		Vector4(0.00, -0.08, 0.28, 0.44),
		Vector4(1.15, -0.02, 0.74, 0.62),
		Vector4(2.35,  0.00, 0.82, 0.82),
		Vector4(3.55, -0.06, 0.52, 1.02),
		Vector4(4.80, -0.12, 0.08, 1.20),
	]
	var inv_last := 1.0 / float(stations.size() - 1)
	for i in range(stations.size() - 1):
		var a := stations[i]
		var b := stations[i + 1]
		var va := float(i) * inv_last
		var vb := float(i + 1) * inv_last

		# Ribbon 1: Arched horizontal foam fan canopy
		var ya_c := a.z * 0.62
		var yb_c := b.z * 0.62
		_add_rt_quad(
			st,
			Vector3(-a.w, ya_c, a.x), Vector2(0.0, va),
			Vector3( a.w, ya_c, a.x), Vector2(1.0, va),
			Vector3( b.w, yb_c, b.x), Vector2(1.0, vb),
			Vector3(-b.w, yb_c, b.x), Vector2(0.0, vb)
		)
		# Ribbon 2: Crossed starboard-rising spray crest sheet
		_add_rt_quad(
			st,
			Vector3(-a.w * 0.24, a.y, a.x), Vector2(0.08, va),
			Vector3( a.w * 0.42, a.z, a.x), Vector2(0.92, va),
			Vector3( b.w * 0.42, b.z, b.x), Vector2(0.92, vb),
			Vector3(-b.w * 0.24, b.y, b.x), Vector2(0.08, vb)
		)
		# Ribbon 3: Crossed port-rising spray crest sheet
		_add_rt_quad(
			st,
			Vector3( a.w * 0.24, a.y, a.x), Vector2(0.08, va),
			Vector3(-a.w * 0.42, a.z, a.x), Vector2(0.92, va),
			Vector3(-b.w * 0.42, b.z, b.x), Vector2(0.92, vb),
			Vector3( b.w * 0.24, b.y, b.x), Vector2(0.08, vb)
		)

	_roostertail_mesh = st.commit()
	_roostertail_shader = Shader.new()
	_roostertail_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform float u_intensity = 0.0;
uniform float u_scroll = 0.0;
uniform float u_day_factor : hint_range(0.0, 1.0) = 0.85;
uniform vec3 u_sun_color : source_color = vec3(1.0, 0.92, 0.78);
uniform float u_storm_factor : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	float edge = abs(u - 0.5) * 2.0;

	vec2 p1 = vec2(u * 6.5, v * 4.5 - u_scroll * 4.2);
	vec2 p2 = vec2(u * 13.0 + 2.3, v * 8.5 - u_scroll * 6.4);
	float spray = vnoise(p1) * 0.58 + vnoise(p2) * 0.42;

	float head_fade = smoothstep(0.0, 0.10, v);
	float tail_fade = 1.0 - smoothstep(0.32, 1.0, v);
	float side_fade = 1.0 - smoothstep(0.38, 0.98, edge);
	float droplets = smoothstep(0.22 + v * 0.24, 0.78, spray + 0.18 * (1.0 - v));

	float df = clamp(u_day_factor, 0.0, 1.0);
	float sf = clamp(u_storm_factor, 0.0, 1.0);
	vec3 aqua_day = vec3(0.42, 0.68, 0.76) * mix(vec3(1.0), u_sun_color * 0.55 + vec3(0.45), 0.40);
	vec3 aqua_night = vec3(0.014, 0.036, 0.068);
	vec3 aqua = mix(aqua_night, aqua_day, df) * (1.0 - sf * 0.28);

	vec3 white_day = mix(vec3(0.78, 0.80, 0.79), u_sun_color * 0.88 + vec3(0.08, 0.08, 0.07), 0.56);
	vec3 white_night = vec3(0.036, 0.062, 0.112) + u_sun_color * 0.022;
	vec3 storm_tint = mix(vec3(1.0), vec3(0.76, 0.82, 0.88), sf * 0.48);
	vec3 white = mix(white_night, white_day, df) * storm_tint;

	float night_alpha_mul = mix(0.76, 1.0, df);
	ALBEDO = mix(aqua, white, clamp(droplets * 0.85 + (1.0 - v) * 0.30, 0.0, 1.0));
	ALPHA = clamp(droplets * head_fade * tail_fade * side_fade * u_intensity * night_alpha_mul * 0.86, 0.0, 0.86);
}
"""
	_roostertail_mat = ShaderMaterial.new()
	_roostertail_mat.shader = _roostertail_shader
	_roostertail_mat.render_priority = 2
	_roostertail_mat.set_shader_parameter(PARAM_RT_INTENSITY, 0.0)
	_roostertail_mat.set_shader_parameter(PARAM_RT_SCROLL, 0.0)
	_roostertail_mat.set_shader_parameter(PARAM_RT_DAY_FACTOR, 0.85)
	_roostertail_mat.set_shader_parameter(PARAM_RT_SUN_COLOR, Color(1.0, 0.92, 0.78))
	_roostertail_mat.set_shader_parameter(PARAM_RT_STORM_FACTOR, 0.0)

	_roostertail_mi = MeshInstance3D.new()
	_roostertail_mi.name = "CQ01RoostertailPlume"
	_roostertail_mi.mesh = _roostertail_mesh
	_roostertail_mi.material_override = _roostertail_mat
	_roostertail_mi.position = Vector3(0.0, 0.08, 4.86)
	_roostertail_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_roostertail_mi.visibility_range_end = 260.0
	_roostertail_mi.visible = false
	_hull_root.add_child(_roostertail_mi)


static func _add_rt_quad(
	st: SurfaceTool,
	p0: Vector3, uv0: Vector2,
	p1: Vector3, uv1: Vector2,
	p2: Vector3, uv2: Vector2,
	p3: Vector3, uv3: Vector2
) -> void:
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv1); st.add_vertex(p1)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv0); st.add_vertex(p0)
	st.set_uv(uv2); st.add_vertex(p2)
	st.set_uv(uv3); st.add_vertex(p3)


func _exit_tree() -> void:
	if _rmb_looking:
		_rmb_looking = false
		if _game_state != null and _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _roostertail_mi != null and is_instance_valid(_roostertail_mi):
		_roostertail_mi.visible = false
		_roostertail_mi.mesh = null
		_roostertail_mi.material_override = null
	if _roostertail_mesh != null:
		_roostertail_mesh.clear_surfaces()
	_hydro = null
	_curved_wake = null
	_bow_wave_vfx = null
	_roostertail_mi = null
	_roostertail_mesh = null
	_roostertail_mat = null
	_roostertail_shader = null
	if _flag_mi != null and is_instance_valid(_flag_mi):
		_flag_mi.material_override = null
	if _flag_mat != null:
		_flag_mat.set_shader_parameter(PARAM_FLAG_TEX, null)
		_flag_mat.shader = null
	_flag_mi = null
	_flag_mat = null
	_telemetry_dict.clear()
	_beacon_mat = null
	_beacon_halo = null
	_dash_gauge_mat = null
	_port_engine = null
	_stbd_engine = null
	_port_prop = null
	_stbd_prop = null
	if _outboards_mm != null and is_instance_valid(_outboards_mm):
		_outboards_mm.multimesh = null
	if _outboard_props_mm != null and is_instance_valid(_outboard_props_mm):
		_outboard_props_mm.multimesh = null
	_outboards_mm = null
	_outboard_props_mm = null
	_radar_bar = null
	_hull_root = null
	_hull_collider = null
	_chase_pivot = null
	_chase_cam = null
	_cabin_cam = null
	_player_ref = null
	_cached_psv = null
	_game_state = null
	_ocean_physics = null
	_gps_route.clear()
	_dock_route.clear()
	_active_route_cache.resize(0)


func _build_fallback_hull() -> void:
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_navy := WorldBuilderUtils.get_mat("navy_steel")
	var m_rubber := WorldBuilderUtils.get_mat("rubber_black")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 0.35, 0.0), Vector3(2.8, 0.9, 8.6), m_white, false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 0.72, -0.2), Vector3(3.15, 0.42, 9.2), m_rubber, false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 0.52, -2.4), Vector3(2.88, 0.22, 1.2), m_red, false, false)
	WorldBuilderUtils.add_box(_hull_root, Vector3(0.0, 1.48, 0.2), Vector3(1.9, 1.2, 2.7), m_navy, false, false)


func _configure_metal_meshes(root: Node) -> void:
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node == _bow_wave_vfx:
			continue
		if node is GeometryInstance3D:
			var gi := node as GeometryInstance3D
			gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if gi.visibility_range_end <= 0.0 or gi.visibility_range_end > 340.0:
				gi.visibility_range_end = 340.0
			if gi.visibility_range_end_margin <= 0.0 or gi.visibility_range_end_margin > 35.0:
				gi.visibility_range_end_margin = 35.0
			gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		for child in node.get_children():
			stack.push_back(child)


func _build_cameras() -> void:
	_chase_pivot = Node3D.new()
	_chase_pivot.name = "ChaseCamPivot"
	_chase_pivot.position = Vector3(0.0, 2.6, 0.0)
	add_child(_chase_pivot)

	_chase_cam = Camera3D.new()
	_chase_cam.name = "ChaseCamera"
	_chase_cam.fov = 68.0
	_chase_cam.far = 11000.0
	_chase_cam.position = Vector3(0.0, 3.6, 12.8)
	_chase_cam.rotation.x = -0.18
	_chase_pivot.add_child(_chase_cam)

	_cabin_cam = Camera3D.new()
	_cabin_cam.name = "CabinHelmCamera"
	_cabin_cam.fov = 74.0
	_cabin_cam.far = 11000.0
	_cabin_cam.position = Vector3(0.32, 1.66, 0.12)
	_hull_root.add_child(_cabin_cam)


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
	if not _is_controlling or GameState.is_gameplay_input_blocked():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			trigger_action("cam")
		elif event.keycode == KEY_L:
			trigger_action("beacon")


func _physics_process(delta: float) -> void:
	if not _is_controlling and not _auto_docking and not _gps_autopilot and absf(_speed_mps) < 0.05:
		var in_other_interior := (
			InteriorManager != null
			and InteriorManager.is_in_interior()
			and InteriorManager.current_building_id != "commander_home"
			and not InteriorManager.is_external_uav_pilot_view_active()
		)
		var is_far := false
		if not in_other_interior:
			var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
			if cam != null and is_instance_valid(cam):
				is_far = cam.global_position.distance_squared_to(global_position) > 400.0 * 400.0
		if in_other_interior or is_far:
			_idle_phys_accum += delta
			if _idle_phys_accum < 0.33:
				return
			_anim_t += _idle_phys_accum
			_idle_phys_accum = 0.0
			delta = minf(delta, 0.05)
		else:
			_idle_phys_accum = 0.0
			_anim_t += delta
	else:
		_idle_phys_accum = 0.0
		_anim_t += delta
	var cur_xz := Vector2(global_position.x, global_position.z)

	# Save/Restore external position/speed mutation guard (keeps _hydro & _curved_wake synced!)
	if _hydro != null:
		var jumped := _prev_pos_xz.distance_squared_to(cur_xz) > 900.0
		var ext_spd_reset := absf(_speed_mps) < 0.001 and absf(_hydro.surge_mps) > 0.25
		if jumped or ext_spd_reset:
			_hydro.reset_motion(false)
			_steer_angle = 0.0
			_active_throttle = 0.0
			_cam_follow_yaw = _yaw
			if _curved_wake != null and is_instance_valid(_curved_wake):
				_curved_wake.clear_trail()
			if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
				_bow_wave_vfx.reset_vfx()

	var throttle := 0.0
	var steer_in := 0.0

	if _is_controlling and not GameState.is_gameplay_input_blocked():
		var kb_fwd := float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
			- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
		var kb_steer := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
			- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
		var pedal_thr := clampf(_touch_gas_pedal - _touch_brake_pedal, -1.0, 1.0)
		throttle = kb_fwd if absf(kb_fwd) > 0.01 else pedal_thr
		steer_in = kb_steer if absf(kb_steer) > 0.01 else _touch_steer
		if absf(throttle) > 0.01 or absf(steer_in) > 0.01:
			if _auto_docking:
				_auto_docking = false
				_reset_auto_dock_watchdog()
			if _gps_autopilot:
				_gps_autopilot = false
	elif _rmb_looking:
		_rmb_looking = false
		GameState.release_mouse_capture()

	if _auto_docking:
		_step_auto_dock(delta)
	elif _gps_autopilot:
		_step_gps_autopilot(delta)
	else:
		_step_manual_dynamics(delta, throttle, steer_in)

	_prev_pos_xz = Vector2(global_position.x, global_position.z)
	_sync_buoyancy_and_wake(delta)
	_update_animated_parts(delta)
	_update_cameras(delta)


func _step_manual_dynamics(delta: float, throttle: float, steer_in: float) -> void:
	var dt := minf(delta, 0.05)
	var cur_xz := Vector2(global_position.x, global_position.z)
	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))

	var dist_berth := Vector2(cur_xz.x - BERTH_POS.x, cur_xz.y - BERTH_POS.z).length()
	var moored_idle := (not _is_controlling) and (not _auto_docking) and (not _gps_autopilot) and absf(_speed_mps) < 0.55 and dist_berth < 12.0
	_moored_idle = moored_idle
	if moored_idle:
		_active_throttle = 0.0
		_speed_mps = 0.0
		_steer_angle = lerpf(_steer_angle, 0.0, clampf(dt * 6.0, 0.0, 1.0))
		if _hydro != null:
			_hydro.reset_motion(false)
		return

	_active_throttle = throttle if _is_controlling else 0.0
	if _hydro != null:
		if not _is_controlling:
			# Unoccupied offshore: coast smoothly to rest and stay anchored where parked (no wave drift away)
			_bow_encounter = 0.0
			_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
			_hydro.step(dt, 0.0, 0.0, fwd2, right2, Vector4.ZERO, _head_sea_chop, 1.0)
			_hydro.damp_lateral_and_yaw(dt, 4.5)
			_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 3.6 * dt)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		else:
			var raw_orb_slope := Vector4.ZERO
			var yaw_broach := 0.0
			var bow_enc := 0.0
			if _has_ocean_wave_forces:
				var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur_xz, fwd2, right2, 4.1, 1.45)
				raw_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
				yaw_broach = float(wf["yaw_broach_torque"])
				bow_enc = float(wf["bow_encounter"])
			elif _has_ocean_orb_slope:
				raw_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur_xz.x, cur_xz.y)
			var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur_xz.x, cur_xz.y)) if _has_ocean_calm else 1.0
			# Attenuate wave drift only when hovering stationary at dock; full wave interaction underway!
			var wave_interact := smoothstep(0.30, 2.2, absf(_hydro.surge_mps) + absf(throttle) * 2.0)
			_bow_encounter = 0.0 if moored_idle else bow_enc
			var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) * wave_interact) if GameState != null else Vector2.ZERO
			var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
			_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach * wave_interact, bow_enc, moored_idle or wave_interact <= 0.001, wave_h_norm)
			_hydro.step(dt, throttle, steer_in, fwd2, right2, raw_orb_slope * wave_interact, _head_sea_chop, calm_factor)
			if absf(throttle) < 0.02 and absf(_hydro.surge_mps) < 0.65 and absf(steer_in) < 0.02:
				_hydro.damp_lateral_and_yaw(dt, 4.0)
				_hydro.surge_mps = move_toward(_hydro.surge_mps, 0.0, 1.8 * dt)
				_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps

		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_steer_angle = _hydro.get_rudder_norm()
		var next_xz := cur_xz + _hydro.world_vel_xz * dt
		var safe_xz := _resolve_obstacle_avoidance(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y
	else:
		var next_xz := cur_xz + fwd2 * _speed_mps * dt
		var safe_xz := _resolve_obstacle_avoidance(cur_xz, next_xz)
		global_position.x = safe_xz.x
		global_position.z = safe_xz.y


func start_gps_autopilot(target_xz: Vector2, label: String = "") -> void:
	var cur := Vector2(global_position.x, global_position.z)
	var route: Array[Vector2] = []
	if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
		route = _ocean_physics.call("build_safe_marine_route", cur, target_xz, true)
	if route.is_empty():
		route = [target_xz]
	var final_wp := route[route.size() - 1]
	_auto_docking = false
	_reset_auto_dock_watchdog()
	_gps_autopilot = true
	_gps_route = route
	_gps_wp_idx = 0
	_gps_target_label = label
	var tag := ("[%s] " % label) if not label.is_empty() else ""
	boat_announcement.emit("[Xuồng CQ-01] Bắt đầu tự lái tới điểm định vị GPS %s(%.0f, %.0f)!" % [tag, final_wp.x, final_wp.y])


func _reset_auto_dock_watchdog() -> void:
	_dock_stall_timer = 0.0
	_dock_stall_best_dist = INF
	_dock_stall_wp_idx = -1
	_dock_wall_hit_frames = 0
	_dock_unstick_timer = 0.0
	_dock_berthing_glide = false


func _build_auto_dock_route(cur: Vector2) -> void:
	var berth := Vector2(BERTH_POS.x, BERTH_POS.z)
	_dock_route.clear()
	_dock_wp_idx = 0
	var in_cq_cove := (cur.x >= 18.0 and cur.x <= 402.0 and cur.y >= -95.0 and cur.y <= -10.0)
	if not in_cq_cove:
		if _ocean_physics != null and _ocean_physics.has_method("build_safe_marine_route"):
			var routed: Array[Vector2] = _ocean_physics.call("build_safe_marine_route", cur, CQ_OUTER_GATE, true)
			for wp in routed:
				_dock_route.append(wp)
		else:
			_dock_route.append(CQ_OUTER_GATE)
		_dock_route.append(Vector2(165.0, -52.0))
		_dock_route.append(CQ_PRE_BERTH)
		_dock_route.append(berth)
		return
	# Inside North CQ Cove: direct final berth ONLY if already very close (< 6.0 m) north of pier (Z <= -16.5)
	if cur.distance_to(berth) < 6.0 and cur.y <= -16.5:
		_dock_route.append(berth)
		return
	if cur.x > 175.0:
		_dock_route.append(Vector2(165.0, -52.0))
	if cur.distance_to(berth) > 36.0:
		_dock_route.append(Vector2(138.0, -46.0))
	_dock_route.append(CQ_PRE_BERTH)
	_dock_route.append(berth)


func start_auto_dock() -> void:
	var cur := Vector2(global_position.x, global_position.z)
	_gps_autopilot = false
	_auto_docking = true
	_reset_auto_dock_watchdog()
	_build_auto_dock_route(cur)
	boat_announcement.emit("[Xuồng CQ-01] Bắt đầu tự hành vòng tránh chướng ngại vật quay về neo Cầu Cảng!")


func _step_gps_autopilot(delta: float) -> void:
	_moored_idle = false
	if _gps_route.is_empty():
		_gps_autopilot = false
		return
	var dt := minf(delta, 0.05)
	var cur := Vector2(global_position.x, global_position.z)
	var wp := _gps_route[clampi(_gps_wp_idx, 0, _gps_route.size() - 1)]
	var to_wp := wp - cur
	var dist := to_wp.length()
	var is_last := (_gps_wp_idx >= _gps_route.size() - 1)
	var reach_r := 4.5 if (is_last and wp.distance_squared_to(OIL_RIG_CENTER) < 42.0 * 42.0) else (14.0 if is_last else 22.0)
	if dist < reach_r:
		_gps_wp_idx += 1
		if _gps_wp_idx >= _gps_route.size():
			_gps_autopilot = false
			_active_throttle = 0.0
			_speed_mps = move_toward(_speed_mps, 0.0, 9.0 * dt)
			_steer_angle = 0.0
			if _hydro != null:
				_hydro.damp_lateral_and_yaw(dt, 6.0)
				_hydro.surge_mps = _speed_mps
				_hydro.rudder_rad = 0.0
				_hydro.prop_wash_strength = 0.0
				var f_end := Vector2(-sin(_yaw), -cos(_yaw))
				var r_end := Vector2(cos(_yaw), -sin(_yaw))
				_hydro.world_vel_xz = f_end * _hydro.surge_mps + r_end * _hydro.sway_mps
			boat_announcement.emit("[Xuồng CQ-01] Đã tới điểm định vị GPS! Dừng máy giữ vị trí an toàn.")
			return
		wp = _gps_route[_gps_wp_idx]
		to_wp = wp - cur
		dist = to_wp.length()
		is_last = (_gps_wp_idx >= _gps_route.size() - 1)

	var desired_yaw := atan2(-to_wp.x, -to_wp.y)
	var yaw_err := angle_difference(_yaw, desired_yaw)
	var desired_spd := clampf(dist * 0.32, 3.0, 14.8) if (is_last and dist < 52.0) else 14.8
	if absf(yaw_err) > 0.8:
		desired_spd *= 0.45

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	if _hydro != null:
		var ap_steer := _hydro.compute_pd_rudder(yaw_err, 1.55, 0.78)
		var spd_ratio := desired_spd / maxf(_hydro.max_fwd_mps, 1.0)
		var spd_err := desired_spd - _hydro.surge_mps
		var ap_throttle := clampf(spd_ratio * spd_ratio + spd_err * 0.18, -0.45, 0.92)
		if absf(yaw_err) > 0.65 and desired_spd > 1.5:
			ap_throttle = maxf(ap_throttle, 0.25)
		_active_throttle = ap_throttle
		var wave_orb_slope := Vector4.ZERO
		var yaw_broach := 0.0
		var bow_enc := 0.0
		if _has_ocean_wave_forces:
			var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 4.1, 1.45)
			wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
			yaw_broach = float(wf["yaw_broach_torque"])
			bow_enc = float(wf["bow_encounter"])
		elif _has_ocean_orb_slope:
			wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y)
		var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) if _has_ocean_calm else 1.0
		_bow_encounter = bow_enc
		var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
		var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
		_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, is_last and dist < 35.0, wave_h_norm)
		_hydro.step(dt, ap_throttle, ap_steer, fwd2, right2, wave_orb_slope, _head_sea_chop, calm_factor)
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_steer_angle = _hydro.get_rudder_norm()
		var next_p := cur + _hydro.world_vel_xz * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y
	else:
		_steer_angle = clampf(-yaw_err * 1.4, -1.0, 1.0)
		_yaw = wrapf(_yaw + clampf(yaw_err, -1.65 * dt, 1.65 * dt), -PI, PI)
		_speed_mps = move_toward(_speed_mps, desired_spd, 8.2 * dt)
		var next_p := cur + fwd2 * _speed_mps * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y


func _step_auto_dock(delta: float) -> void:
	_moored_idle = false
	var dt := minf(delta, 0.05)
	var cur := Vector2(global_position.x, global_position.z)
	var berth := Vector2(BERTH_POS.x, BERTH_POS.z)
	var dist := cur.distance_to(berth)

	if _dock_route.is_empty():
		_build_auto_dock_route(cur)

	var on_final_leg := (_dock_wp_idx >= _dock_route.size() - 1)
	if (_dock_berthing_glide or on_final_leg) and dist <= CQ_BERTH_CAPTURE_R:
		# Smooth final berth glide (<= 2.2 m/s) to exact berth position & NE bow heading (-PI/4)
		_dock_berthing_glide = true
		_dock_stall_timer = 0.0
		_dock_wall_hit_frames = 0
		_dock_unstick_timer = 0.0
		var glide_spd := clampf(dist * 1.15, 0.45, CQ_BERTH_GLIDE_MAX_MPS)
		var next_glide := cur.move_toward(berth, glide_spd * dt)
		global_position.x = next_glide.x
		global_position.z = next_glide.y
		_yaw = lerp_angle(_yaw, BERTH_YAW, clampf(dt * 3.2, 0.0, 1.0))
		_speed_mps = move_toward(_speed_mps, minf(glide_spd, dist * 0.9), 8.0 * dt)
		_steer_angle = lerpf(_steer_angle, 0.0, clampf(dt * 6.0, 0.0, 1.0))
		_active_throttle = 0.0
		if _hydro != null:
			_hydro.damp_lateral_and_yaw(dt, 6.5)
			_hydro.surge_mps = _speed_mps
			_hydro.rudder_rad = lerpf(_hydro.rudder_rad, 0.0, clampf(dt * 6.0, 0.0, 1.0))
			_hydro.prop_wash_strength = 0.0
			_hydro.target_turn_heel_rad = lerpf(_hydro.target_turn_heel_rad, 0.0, clampf(dt * 6.0, 0.0, 1.0))
			var f_d := Vector2(-sin(_yaw), -cos(_yaw))
			var r_d := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = f_d * _hydro.surge_mps + r_d * _hydro.sway_mps
		var post_dist := next_glide.distance_to(berth)
		if post_dist < 0.35 and absf(angle_difference(_yaw, BERTH_YAW)) < 0.04:
			global_position.x = BERTH_POS.x
			global_position.z = BERTH_POS.z
			_yaw = BERTH_YAW
			_speed_mps = 0.0
			_steer_angle = 0.0
			_active_throttle = 0.0
			_auto_docking = false
			_moored_idle = true
			_dock_route.clear()
			_reset_auto_dock_watchdog()
			if _hydro != null:
				_hydro.reset_motion(false)
			if _game_state != null:
				_game_state.aux_pos = Vector2(BERTH_POS.x, BERTH_POS.z)
				_game_state.aux_dir = Vector2(-sin(BERTH_YAW), -cos(BERTH_YAW)).normalized()
				_game_state.aux_speed = 0.0
			boat_announcement.emit("Xuồng CQ-01 đã cập bến Quân Cảng an toàn.")
		return

	# Anti-Stall Watchdog unstick: inside North Cove back clear of Pier 1 (-Z/+Z); outside cove reverse along -fwd2!
	if _dock_unstick_timer > 0.0:
		_dock_unstick_timer -= dt
		var in_cove_u := (cur.x >= 18.0 and cur.x <= 402.0 and cur.y >= -95.0 and cur.y <= -10.0)
		var fwd_u := Vector2(-sin(_yaw), -cos(_yaw))
		var right_u := Vector2(cos(_yaw), -sin(_yaw))
		var esc_dir: Vector2
		if in_cove_u:
			esc_dir = Vector2(0.0, -1.0) if cur.y >= -70.0 else Vector2(0.0, 1.0)
		else:
			esc_dir = -fwd_u
		_active_throttle = -0.58
		_steer_angle = 0.0
		if _hydro != null:
			_bow_encounter = 0.0
			_hydro.set_external_wind_wave(Vector2.ZERO, 0.0, 0.0, true)
			_hydro.step(dt, -0.58, 0.0, fwd_u, right_u, Vector4.ZERO, 0.0, 1.0)
			_hydro.damp_lateral_and_yaw(dt, 4.5)
			_hydro.surge_mps = move_toward(_hydro.surge_mps, -3.4, 7.5 * dt)
			_hydro.world_vel_xz = esc_dir * 3.4
		_speed_mps = move_toward(_speed_mps, -3.4, 7.5 * dt)
		if in_cove_u:
			var to_pre_u := CQ_PRE_BERTH - cur
			if to_pre_u.length_squared() > 4.0:
				var target_pre_yaw := atan2(-to_pre_u.x, -to_pre_u.y)
				_yaw = lerp_angle(_yaw, target_pre_yaw, clampf(dt * 1.4, 0.0, 1.0))
		var unstick_safe := _resolve_obstacle_avoidance(cur, cur + esc_dir * 3.4 * dt)
		global_position.x = unstick_safe.x
		global_position.z = unstick_safe.y
		if _dock_unstick_timer <= 0.0:
			_dock_stall_timer = 0.0
			_dock_stall_best_dist = INF
			_dock_stall_wp_idx = -1
			_dock_wall_hit_frames = 0
			_speed_mps = maxf(_speed_mps, 0.0)
			if _hydro != null:
				_hydro.damp_lateral_and_yaw(dt, 6.0)
				_hydro.surge_mps = maxf(_hydro.surge_mps, 0.0)
			var in_cove_after := (unstick_safe.x >= 18.0 and unstick_safe.x <= 402.0 and unstick_safe.y >= -95.0 and unstick_safe.y <= -10.0)
			if in_cove_after:
				_dock_route.clear()
				if unstick_safe.distance_to(CQ_PRE_BERTH) >= 8.0:
					_dock_route.append(CQ_PRE_BERTH)
				_dock_route.append(berth)
				_dock_wp_idx = 0
			else:
				_build_auto_dock_route(unstick_safe)
		return

	var goal := _dock_route[clampi(_dock_wp_idx, 0, _dock_route.size() - 1)]
	var to_goal := goal - cur
	var d_goal := to_goal.length()
	var is_pre_berth := goal.distance_squared_to(CQ_PRE_BERTH) < 4.0
	var wp_reach_r := 6.5 if is_pre_berth else 18.0
	if _dock_wp_idx < _dock_route.size() - 1 and d_goal < wp_reach_r:
		_dock_wp_idx += 1
		goal = _dock_route[_dock_wp_idx]
		to_goal = goal - cur
		d_goal = to_goal.length()
		is_pre_berth = goal.distance_squared_to(CQ_PRE_BERTH) < 4.0
		on_final_leg = (_dock_wp_idx >= _dock_route.size() - 1)

	var desired_yaw := atan2(-to_goal.x, -to_goal.y)
	var yaw_err := angle_difference(_yaw, desired_yaw)
	var abs_yaw_err := absf(yaw_err)

	if _dock_wp_idx != _dock_stall_wp_idx:
		_dock_stall_wp_idx = _dock_wp_idx
		_dock_stall_best_dist = d_goal
		_dock_stall_timer = 0.0
	elif d_goal < _dock_stall_best_dist - 0.55:
		_dock_stall_best_dist = d_goal
		_dock_stall_timer = 0.0
	else:
		# Do not false-trigger stall in open water while executing an intentional low-speed pivot (> 60 deg)!
		var is_pivoting_clean := abs_yaw_err > 1.05 and _hydro != null and absf(_hydro.yaw_rate) > 0.35 and _dock_wall_hit_frames == 0
		_dock_stall_timer += dt * (0.20 if is_pivoting_clean else 1.0)
	var desired_spd: float
	if on_final_leg:
		desired_spd = clampf(d_goal * 0.28, 1.8, 5.2)
	elif is_pre_berth:
		desired_spd = clampf(d_goal * 0.35, 2.2, 8.5)
	else:
		desired_spd = clampf(d_goal * 0.45, 2.5, 14.2)
	if abs_yaw_err > 1.05:
		desired_spd = minf(desired_spd, 1.8)
	elif abs_yaw_err > 0.8:
		desired_spd *= 0.45

	var fwd2 := Vector2(-sin(_yaw), -cos(_yaw))
	var right2 := Vector2(cos(_yaw), -sin(_yaw))
	if _hydro != null:
		var ap_steer := _hydro.compute_pd_rudder(yaw_err, 1.55, 0.80)
		var need_rev_brake := (abs_yaw_err > 1.05 and _hydro.surge_mps > 2.2)
		var ap_throttle := 0.0
		if need_rev_brake:
			ap_throttle = -0.55
		elif abs_yaw_err > 1.05:
			ap_throttle = -0.25 if _hydro.surge_mps > 1.6 else 0.08
		else:
			var spd_ratio := desired_spd / maxf(_hydro.max_fwd_mps, 1.0)
			var spd_err := desired_spd - _hydro.surge_mps
			ap_throttle = clampf(spd_ratio * spd_ratio + spd_err * 0.18, -0.55, 0.90)
			if abs_yaw_err > 0.65 and desired_spd > 1.5 and _hydro.surge_mps < 3.0:
				ap_throttle = maxf(ap_throttle, 0.22)
		_active_throttle = ap_throttle
		var wave_orb_slope := Vector4.ZERO
		var yaw_broach := 0.0
		var bow_enc := 0.0
		if _has_ocean_wave_forces:
			var wf: Dictionary = _ocean_physics.sample_vessel_wave_forces_4pt(cur, fwd2, right2, 4.1, 1.45)
			wave_orb_slope = Vector4(float(wf["orb_vx"]), float(wf["orb_vz"]), float(wf["slope_x"]), float(wf["slope_z"]))
			yaw_broach = float(wf["yaw_broach_torque"])
			bow_enc = float(wf["bow_encounter"])
		elif _has_ocean_orb_slope:
			wave_orb_slope = _ocean_physics.sample_wave_orbital_and_slope(cur.x, cur.y)
		var calm_factor: float = float(_ocean_physics.get_ocean_calm_factor(cur.x, cur.y)) if _has_ocean_calm else 1.0
		_bow_encounter = bow_enc
		var disable_env: bool = on_final_leg or is_pre_berth or (dist < 42.0)
		var wind_vel_xz: Vector2 = (GameState.wind_dir_xz * (GameState.wind_speed_kmh * GameState.KMH_TO_MPS)) if GameState != null else Vector2.ZERO
		var wave_h_norm: float = clampf(GameState.wave_height / 2.2, 0.0, 2.0) if GameState != null else -1.0
		_hydro.set_external_wind_wave(wind_vel_xz, yaw_broach, bow_enc, disable_env, wave_h_norm)
		_hydro.step(dt, ap_throttle, ap_steer, fwd2, right2, wave_orb_slope, _head_sea_chop, calm_factor)
		# Low-speed pivot & braking turn assist so CQ-01 never carves an 18.5 m arc into Pier 1
		if abs_yaw_err > 1.05:
			var pivot_r := clampf(yaw_err * 1.55, -1.20, 1.20)
			_hydro.yaw_rate = move_toward(_hydro.yaw_rate, pivot_r, 3.2 * dt)
			_hydro.sway_mps *= exp(-3.5 * dt)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		elif absf(_hydro.surge_mps) < 4.5 and (on_final_leg or is_pre_berth):
			var pivot_blend := clampf(1.0 - absf(_hydro.surge_mps) / 4.5, 0.0, 1.0)
			var assist_r := clampf(yaw_err * 1.25, -0.90, 0.90)
			_hydro.yaw_rate = move_toward(_hydro.yaw_rate, assist_r, 2.2 * pivot_blend * dt)
		if on_final_leg and d_goal < 14.0:
			var align_t := 1.0 - smoothstep(CQ_BERTH_CAPTURE_R, 14.0, d_goal)
			var hdg_aligned := 1.0 - smoothstep(0.15, 0.55, abs_yaw_err)
			_hydro.sway_mps *= exp(-4.0 * align_t * dt)
			_hydro.damp_lateral_and_yaw(dt, 3.6 * align_t * hdg_aligned)
			_hydro.world_vel_xz = fwd2 * _hydro.surge_mps + right2 * _hydro.sway_mps
		_yaw = wrapf(_yaw + _hydro.yaw_rate * dt, -PI, PI)
		_speed_mps = _hydro.surge_mps
		_steer_angle = _hydro.get_rudder_norm()
		var next_p := cur + _hydro.world_vel_xz * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y
	else:
		_steer_angle = clampf(-yaw_err * 1.4, -1.0, 1.0)
		_yaw = wrapf(_yaw + clampf(yaw_err, -1.65 * dt, 1.65 * dt), -PI, PI)
		if abs_yaw_err > 1.05 and _speed_mps > 2.2:
			_speed_mps = move_toward(_speed_mps, 0.0, 9.0 * dt)
		else:
			_speed_mps = move_toward(_speed_mps, desired_spd, 7.8 * dt)
		var next_p := cur + fwd2 * _speed_mps * dt
		var safe_p := _resolve_obstacle_avoidance(cur, next_p)
		global_position.x = safe_p.x
		global_position.z = safe_p.y

	if _last_obstacle_collided:
		_dock_wall_hit_frames += 1
	else:
		_dock_wall_hit_frames = maxi(0, _dock_wall_hit_frames - 1)
	if _dock_stall_timer >= 3.0 or _dock_wall_hit_frames > 12:
		_dock_unstick_timer = 1.8
		_dock_stall_timer = 0.0
		_dock_wall_hit_frames = 0
		_dock_stall_best_dist = INF
		_dock_stall_wp_idx = -1


func _resolve_obstacle_avoidance(prev_xz: Vector2, next_xz: Vector2) -> Vector2:
	var p := next_xz
	var collided := false

	# 1. Keep clear of Truong Sa dry island & shallow tetrapod armor rim (t < 1.115; preserve dredged SW Fishing Lock basin!)
	var in_lock := p.x >= -278.0 and p.x <= -155.0 and p.y >= -115.5 and p.y <= -49.0
	if _ocean_physics != null and not in_lock:
		var island_t: float = _ocean_physics.get_normalized_island_t(p.x, p.y)
		if island_t < 1.115:
			var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
			var rel := p - island_c
			var ang := atan2(rel.y, rel.x)
			var min_r: float = _ocean_physics.truong_sa_shore_radius(ang) * 1.118
			p = island_c + rel.normalized() * min_r
			collided = true

	# 2. Keep clear of solid rectangular marine structures (piers, breakwaters, fishing lock)
	# Each AABB: [min_x, max_x, min_z, max_z] with 3.2m hull clearance margin
	# Main Naval Pier [10..126, -10..6] + CQ boarding step [101..111, -12.7..-10] -> safe z <= -14.2 or z >= 9.4
	p = _push_out_rect(p, 7.0, 127.5, -13.6, 9.2)
	# V4.0 Wave 2: Extended Naval Port Spine [126..250, -10..6]
	p = _push_out_rect(p, 124.0, 253.0, -13.2, 9.2)
	# Finger Pier 2 [142..158, 6..100] (Molniya 377 removed in v11.0.0; East slip is open water!)
	p = _push_out_rect(p, 138.8, 161.5, 6.0, 103.5)
	# Finger Pier 3 [210..226, 6..108] (Molniya 378 removed in v11.0.0; CSB 8005 at Pier 3 West (199.5, 58.0) tracked via live ship footprint!)
	p = _push_out_rect(p, 206.5, 229.5, 6.0, 111.5)
	# Zone B Heavy Technical Apron [250..354, -14..14]
	p = _push_out_rect(p, 247.0, 357.5, -17.2, 17.2)
	# Floating Drydock [292..314, 20..96] + Access Bridge [296..310, 14..20]
	p = _push_out_rect(p, 288.8, 317.5, 14.0, 99.5)
	# Expanded SE Breakwater [346..362, -14..118] + South Harbor Spur [322..362, 110..124]
	p = _push_out_rect(p, 342.8, 366.0, -17.2, 127.5)
	p = _push_out_rect(p, 318.8, 366.0, 106.8, 127.5)
	# Flagship Approach Trestle [354..402, -10..4] & Relocated Outer Deepwater Frigate Pier HQ-179 [402..420, -10..150] (x1=423.8 leaves HQ-179 berth x=433 unobstructed!)
	p = _push_out_rect(p, 350.5, 405.5, -13.5, 7.5)
	p = _push_out_rect(p, 398.5, 423.8, -13.5, 153.5)
	# South Naval Causeway [6..22, -108..-10] with hull margin
	p = _push_out_rect(p, 2.5, 25.5, -111.5, -6.5)
	# Mainland Port Quay [-110..-16.9, -48..-32], East Express Floating Pier [-16.9..-9.5, -36.5..-25.0] & West Causeway [-29..-19, -108..-48]
	p = _push_out_rect(p, -113.5, -13.4, -51.5, -28.5)
	p = _push_out_rect(p, -20.4, -6.0, -40.0, -21.5)
	p = _push_out_rect(p, -32.5, -15.5, -112.0, -45.0)
	# [M1] SW Fishing Lock 7-piece split breakwaters & quays (26m West mouth open at x=-285, z in [-88.5..-67.5]!)
	p = _push_out_rect(p, -281.5, -242.5, -141.5, -124.5)
	p = _push_out_rect(p, -293.5, -276.5, -141.5, -88.5)
	p = _push_out_rect(p, -293.5, -276.5, -67.5, -45.5)
	p = _push_out_rect(p, -293.5, -139.5, -50.5, -33.5)
	p = _push_out_rect(p, -156.5, -139.5, -120.5, -45.5)
	p = _push_out_rect(p, -247.5, -145.5, -140.5, -115.5)
	p = _push_out_rect(p, -214.8, -205.2, -118.0, -72.5)

	# 2b. Keep clear of all 6 Offshore Islands (oval shorelines + 14m shallow reef margin, zero-alloc const table!)
	for isl: Vector4 in SAT_ISLAND_ELLIPSES:
		var ic := Vector2(isl.x, isl.y)
		var irx: float = isl.z
		var irz: float = isl.w
		var d := p - ic
		var norm_e := Vector2(d.x / irx, d.y / irz)
		var el := norm_e.length()
		if el < 1.0 and el > 0.0001:
			var push_n := norm_e / el
			p = ic + Vector2(push_n.x * irx, push_n.y * irz)
			collided = true

	# 3. Keep clear of DK1/15 offshore steel-jacket pilings (Block A (1555,1315) R=24.5m + Block B (1555,1285) R=14.5m!)
	var dk_rel := p - DK1_CENTER
	var dk_dist := dk_rel.length()
	if dk_dist < 24.5 and dk_dist > 0.001:
		p = DK1_CENTER + (dk_rel / dk_dist) * 24.5
		collided = true
	var dk_b_center := Vector2(1555.0, 1285.0)
	var dk_b_rel := p - dk_b_center
	var dk_b_dist := dk_b_rel.length()
	if dk_b_dist < 14.5 and dk_b_dist > 0.001:
		p = dk_b_center + (dk_b_rel / dk_b_dist) * 14.5
		collided = true

	# 3b. Keep clear of Oil Rig Dai Hung-TS pilings (R = 24.0m -> X=196, 7.2m off Boat Landing),
	# FSO Truong Sa-01 (R = 62.0m), SPM Buoy (R = 12.0m), and dynamic PSV supply vessel (R = 22.0m)
	var rig_rel := p - OIL_RIG_CENTER
	var rig_dist := rig_rel.length()
	if rig_dist < 24.0:
		var rig_n := (rig_rel / rig_dist) if rig_dist > 0.001 else Vector2(-1.0, 0.0)
		p = OIL_RIG_CENTER + rig_n * 24.0
		collided = true
	var fso_rel := p - FSO_CENTER
	var fso_dist := fso_rel.length()
	if fso_dist < 62.0:
		var fso_n := (fso_rel / fso_dist) if fso_dist > 0.001 else Vector2(-1.0, 0.0)
		p = FSO_CENTER + fso_n * 62.0
		collided = true
	var spm_rel := p - FSO_SPM_CENTER
	var spm_dist := spm_rel.length()
	if spm_dist < 12.0:
		var spm_n := (spm_rel / spm_dist) if spm_dist > 0.001 else Vector2(-1.0, 0.0)
		p = FSO_SPM_CENTER + spm_n * 12.0
		collided = true
	var psv_xz := _get_psv_xz()
	if is_finite(psv_xz.x):
		# Capsule push-out for 62.0m x 13.5m PSV hull (seg_half=24.25m, half_beam=6.75m + 2.4m CQ-01 margin = 9.15m)
		var psv_fwd := Vector2(0.0, -1.0)
		if _cached_psv != null and is_instance_valid(_cached_psv):
			var psv_b := -_cached_psv.global_transform.basis.z
			var pf2 := Vector2(psv_b.x, psv_b.z)
			if pf2.length_squared() > 1e-6:
				psv_fwd = pf2.normalized()
		var psv_rel := p - psv_xz
		var psv_proj := clampf(psv_rel.dot(psv_fwd), -24.25, 24.25)
		var psv_closest := psv_xz + psv_fwd * psv_proj
		var psv_diff := p - psv_closest
		var psv_dist := psv_diff.length()
		if psv_dist < 9.15:
			var psv_n := (psv_diff / psv_dist) if psv_dist > 0.001 else Vector2(-psv_fwd.y, psv_fwd.x)
			p = psv_closest + psv_n * 9.20
			collided = true

	# Shared ship-to-ship collision avoidance via OceanPhysics Contract #1
	if _ocean_physics != null and _ocean_physics.has_method("push_out_other_ships"):
		var ship_p: Vector2 = _ocean_physics.push_out_other_ships("cq_boat", p, 2.2)
		if ship_p.distance_squared_to(p) > 0.0001:
			p = ship_p
			collided = true

	# 4. Soft outer world boundary (Wave 2 small-craft 5200m archipelago radius)
	var world_r := p.length()
	if world_r > 5200.0:
		p = p * (5200.0 / world_r)
		collided = true

	_last_obstacle_collided = collided or p.distance_squared_to(next_xz) > 0.0002
	if collided or p.distance_squared_to(next_xz) > 0.002:
		# Damp forward impact speed & coupled 3-DOF lateral/yaw rates gracefully so sliding feels marine & smooth
		var move_len := p.distance_to(prev_xz)
		if move_len < 0.01:
			_speed_mps *= 0.65
		else:
			_speed_mps *= 0.92
		if _hydro != null:
			_hydro.sway_mps *= 0.45
			_hydro.yaw_rate *= 0.55
			_hydro.surge_mps = _speed_mps
			var f_c := Vector2(-sin(_yaw), -cos(_yaw))
			var r_c := Vector2(cos(_yaw), -sin(_yaw))
			_hydro.world_vel_xz = f_c * _hydro.surge_mps + r_c * _hydro.sway_mps
	return p


func _get_psv_xz() -> Vector2:
	if _cached_psv == null or not is_instance_valid(_cached_psv):
		_psv_lookup_t -= 0.0167
		if _psv_lookup_t <= 0.0:
			_psv_lookup_t = 1.5
			var tree := get_tree()
			if tree != null:
				var node := tree.get_first_node_in_group("psv_supply_vessel")
				if node is Node3D:
					_cached_psv = node as Node3D
	if _cached_psv != null and is_instance_valid(_cached_psv):
		return Vector2(_cached_psv.global_position.x, _cached_psv.global_position.z)
	return Vector2(INF, INF)


func _push_out_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if p.x > x0 and p.x < x1 and p.y > z0 and p.y < z1:
		var d_left := p.x - x0
		var d_right := x1 - p.x
		var d_north := p.y - z0
		var d_south := z1 - p.y
		var m := minf(minf(d_left, d_right), minf(d_north, d_south))
		if m == d_left:
			return Vector2(x0, p.y)
		elif m == d_right:
			return Vector2(x1, p.y)
		elif m == d_north:
			return Vector2(p.x, z0)
		else:
			return Vector2(p.x, z1)
	return p


func _sync_buoyancy_and_wake(delta: float) -> void:
	var dt := minf(delta, 0.05)
	var wx := global_position.x
	var wz := global_position.z
	var fwd := Vector3(-sin(_yaw), 0.0, -cos(_yaw))
	var right := Vector3(cos(_yaw), 0.0, -sin(_yaw))
	var fwd2 := Vector2(fwd.x, fwd.z)
	var right2 := Vector2(right.x, right.z)

	# V3.0 Wave 4: True 4-Point Buoyancy (Bow, Stern, Port, Starboard) + Spring-Damper Inertia!
	var b4 := Vector4.ZERO
	if _ocean_physics != null:
		b4 = _ocean_physics.sample_vessel_buoyancy_4pt(Vector2(wx, wz), fwd2, right2, 4.1, 1.45)
	var target_wy: float = b4.x
	var wave_pitch: float = clampf(b4.y * 0.92, -0.32, 0.34)
	var wave_roll: float = clampf(b4.z * 0.88, -0.32, 0.32)
	var bow_wave_y: float = b4.w

	# V6.0.1: Berth mooring line damping when CQ-01 is unattended alongside Naval Pier berth!
	var moored_idle := (not _is_controlling) and (not _auto_docking) and (not _gps_autopilot) and absf(_speed_mps) < 0.55 and Vector2(wx - BERTH_POS.x, wz - BERTH_POS.z).length() < 12.0
	_moored_idle = moored_idle
	if moored_idle:
		target_wy *= 0.28
		wave_pitch *= 0.22
		wave_roll *= 0.22
		bow_wave_y *= 0.28
	elif OceanPhysics != null:
		var beam_dot: float = absf(right2.dot(OceanPhysics.wind_dir))
		if beam_dot > 0.65:
			var beam_t: float = clampf((beam_dot - 0.65) / 0.35, 0.0, 1.0)
			wave_roll = clampf(wave_roll * (1.0 + 0.24 * beam_t), -0.36, 0.36)

	# Hydrodynamic planing trim, V-hull wave-crest hop & head-sea chop at high speed (Level 3-4 swells!)
	var wave_h: float = float(_game_state.wave_height) if _game_state != null else 0.62
	var speed_norm := clampf(absf(_speed_mps) / MAX_FORWARD_MPS, 0.0, 1.0)
	var fwd_norm := clampf(_speed_mps / MAX_FORWARD_MPS, -0.3, 1.0)
	var crest_diff := maxf(0.0, bow_wave_y - target_wy)
	_head_sea_chop = lerpf(_head_sea_chop, crest_diff * maxf(fwd_norm, 0.0), clampf(dt * 4.5, 0.0, 1.0))

	var crest_hop := 0.0
	if speed_norm > 0.55 and wave_h > 0.85 and fwd_norm > 0.45:
		var swell_scale := clampf((wave_h - 0.72) * 0.85, 0.0, 1.65)
		crest_hop = clampf(crest_diff * (speed_norm - 0.50) * 1.35 * swell_scale, 0.0, 0.92)
		if crest_hop > 0.12 and global_position.y < target_wy + 0.65:
			_heave_vel += crest_hop * 6.8 * dt

	var plane_lift := speed_norm * speed_norm * 0.28 + crest_diff * speed_norm * 0.22 + crest_hop * 0.42
	var target_y := target_wy + plane_lift

	# 2nd-order spring-damper heave (fluid rebound off crest, cushioned splashdown on landing!)
	var heave_k := 26.0 + speed_norm * 14.0
	var heave_c := 7.6 + speed_norm * 2.2
	_heave_vel += ((target_y - global_position.y) * heave_k - _heave_vel * heave_c) * dt
	global_position.y += _heave_vel * dt

	var planing_pitch := fwd_norm * (0.115 + speed_norm * 0.055) + crest_hop * 0.14
	# Deep inward planing bank (14-22 deg) from coupled 3-DOF hydrodynamics: right turn dips starboard (-rotation.z)!
	var turn_bank := 0.0
	if not moored_idle:
		turn_bank = _hydro.target_turn_heel_rad if _hydro != null else (-_steer_angle * fwd_norm * 0.22)
	var target_pitch := clampf(wave_pitch + planing_pitch, -0.32, 0.40)
	var target_roll := clampf(wave_roll + turn_bank, -0.42, 0.42)

	var ang_k := 22.0 + speed_norm * 10.0
	var ang_c := 6.8 + speed_norm * 1.8
	_pitch_vel += ((target_pitch - _pitch_rad) * ang_k - _pitch_vel * ang_c) * dt
	_roll_vel += ((target_roll - _roll_rad) * ang_k - _roll_vel * ang_c) * dt
	_pitch_rad = clampf(_pitch_rad + _pitch_vel * dt, -0.38, 0.44)
	_roll_rad = clampf(_roll_rad + _roll_vel * dt, -0.42, 0.42)

	rotation.y = _yaw
	if _hull_root != null:
		_hull_root.rotation.x = _pitch_rad
		_hull_root.rotation.z = _roll_rad

	# Persistent world-space curved wake trail (1 DC when moving, 0 DC when moored)
	var drift_rad: float = _hydro.drift_angle_rad if _hydro != null else 0.0
	var prop_wash_pwr := maxf(_hydro.prop_wash_strength if _hydro != null else 0.0, absf(_active_throttle))
	if _curved_wake != null and is_instance_valid(_curved_wake):
		if moored_idle:
			if _curved_wake.visible:
				_curved_wake.clear_trail()
		else:
			var stern_world_xz := Vector2(wx - fwd2.x * 4.5, wz - fwd2.y * 4.5)
			_curved_wake.update_trail(dt, stern_world_xz, fwd2, right2, _speed_mps, drift_rad, prop_wash_pwr, true)

	# Fast-planing 3D Bow Wave Mustache + Hull Collars + 2-Tier Spray (0 DC when moored/stopped!)
	var fwd_speed_norm := clampf(maxf(_speed_mps, 0.0) / MAX_FORWARD_MPS, 0.0, 1.0)
	var landing_slap := maxf(0.0, -_heave_vel) * 0.26 * fwd_speed_norm
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		var slam_strength := 0.0
		if _speed_mps >= 0.0:
			var enc_boost := 0.0
			if not moored_idle and _speed_mps > 1.0 and _bow_encounter > 0.55:
				enc_boost = clampf((_bow_encounter - 0.55) / 0.45, 0.0, 1.0) * clampf(fwd_speed_norm, 0.25, 1.0) * 0.55
			slam_strength = clampf(landing_slap * 1.45 + _head_sea_chop * 0.95 + fwd_speed_norm * maxf(0.0, wave_h - 0.50) * 0.42 + enc_boost, 0.0, 1.5)
		var h_bow: float = b4.w
		var h_stern: float = b4.w - tan(clampf(b4.y, -1.2, 1.2)) * 8.2
		var h_mid: float = 2.0 * b4.x - 0.5 * (h_bow + h_stern)
		var wave_roll_slope: float = tan(clampf(b4.z, -1.2, 1.2))
		var fwd_n: Vector2 = fwd2.normalized() if fwd2.length_squared() > 1e-6 else Vector2(0.0, -1.0)
		var vfx_bow_enc: float = 0.5
		if OceanPhysics != null and OceanPhysics.wind_dir.length_squared() > 1e-6:
			vfx_bow_enc = clampf(0.5 - 0.5 * fwd_n.dot(OceanPhysics.wind_dir), 0.0, 1.0)
		var hull_y: float = global_position.y
		var pitch_sin: float = sin(_pitch_rad)
		var bow_world_y: float = hull_y + 4.1 * pitch_sin
		var stern_world_y: float = hull_y - 4.1 * pitch_sin
		var bow_submerge: float = 0.0 if moored_idle else maxf(0.0, h_bow - bow_world_y)
		var wind_side_signed: float = right2.dot(GameState.wind_dir_xz) if GameState != null else 0.0
		var vfx_clearance: float = maxf(0.0, global_position.y - target_wy)
		var roll_slope_local: float = clampf(wave_roll_slope - sin(_roll_rad), -0.45, 0.45)
		var hull_wave_profile: Vector4 = Vector4.ZERO
		if not moored_idle:
			hull_wave_profile = Vector4(
				h_bow - bow_world_y,
				h_mid - hull_y,
				h_stern - stern_world_y,
				roll_slope_local
			)
		_bow_wave_vfx.update_vfx(
			dt,
			_speed_mps,
			drift_rad,
			slam_strength,
			not moored_idle,
			vfx_bow_enc,
			bow_submerge,
			wind_side_signed,
			vfx_clearance,
			hull_wave_profile
		)

	# Update live CQ-01 position for Minimap & Radar Ops ONLY when active/moving; keep aux_speed = 0.0
	# so ocean shader never renders a conflicting straight wake underneath CurvedWakeTrail!
	if _game_state != null and (_is_controlling or _auto_docking or _gps_autopilot or absf(_speed_mps) > 0.35):
		_game_state.aux_pos = Vector2(wx, wz)
		_game_state.aux_dir = fwd2.normalized()
		_game_state.aux_speed = 0.0


func _update_vehicle_flag_wind() -> void:
	if _flag_mat == null:
		return
	var wind_dir_xz: Vector2 = GameState.wind_dir_xz if GameState != null else Vector2(-0.70710678, 0.70710678)
	var wind_mps: float = (GameState.wind_speed_kmh * GameState.KMH_TO_MPS) if GameState != null else 0.0
	var boat_vel_xz := Vector2.ZERO
	if not _moored_idle:
		if _hydro != null:
			boat_vel_xz = _hydro.world_vel_xz
		else:
			boat_vel_xz = Vector2(-sin(_yaw), -cos(_yaw)) * _speed_mps
	var apparent_w: Vector2 = wind_dir_xz * wind_mps - boat_vel_xz
	var app_spd_mps: float = apparent_w.length()
	var app_dir: Vector2 = (apparent_w / app_spd_mps) if app_spd_mps > 0.05 else wind_dir_xz
	if app_dir.length_squared() <= 1e-6:
		app_dir = Vector2(-0.70710678, 0.70710678)
	else:
		app_dir = app_dir.normalized()
	var app_str: float = GameState.wind_kmh_to_strength(app_spd_mps * 3.6) if GameState != null else 0.45
	var flag_ph: float = OceanPhysics.flag_phase if OceanPhysics != null else 0.0
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_DIR, app_dir)
	_flag_mat.set_shader_parameter(PARAM_FLAG_WIND_STR, app_str)
	_flag_mat.set_shader_parameter(PARAM_FLAG_PHASE, flag_ph)


func _update_animated_parts(delta: float) -> void:
	_update_vehicle_flag_wind()
	# 1. Continuously rotating mini-radar bar
	if _radar_bar != null:
		_radar_bar.rotation.y += delta * 4.4

	# 2. Flashing blue naval patrol beacon (double-strobe pattern, 0 OmniLight!)
	if _beacon_mat != null:
		var pulse := 0.0
		if _beacon_enabled:
			var cyc := fmod(_anim_t * 2.4, 1.0)
			if cyc < 0.16 or (cyc > 0.26 and cyc < 0.44):
				pulse = 1.0
			else:
				pulse = 0.18
		_beacon_mat.emission_energy_multiplier = 0.15 + pulse * 5.2
		if _beacon_halo != null:
			_beacon_halo.visible = _beacon_enabled and pulse > 0.5
			var hs := 0.85 + pulse * 0.45
			_beacon_halo.scale = Vector3(hs, hs, hs)

	# 3. Dashboard emissive brightness boosted smoothly at night
	if _dash_gauge_mat != null:
		var nf: float = _game_state.night_factor if _game_state != null else 0.0
		_dash_gauge_mat.emission_energy_multiplier = lerpf(2.2, 4.2, nf)

	# 4. Twin outboard engines pivot physically with steering (2-instance MultiMeshInstance3D!)
	var rud_norm: float = _hydro.get_rudder_norm() if _hydro != null else _steer_angle
	var engine_yaw := rud_norm * 0.48  # ~27.5 deg realistic outboard deflection
	var engine_trim := clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0) * 0.08
	var rpm_rate := 4.0 + absf(_speed_mps) * 2.8
	var spin_dir := -1.0 if _speed_mps < -0.1 else 1.0
	if not _moored_idle:
		_prop_spin_rad = wrapf(_prop_spin_rad + delta * rpm_rate * spin_dir, -PI, PI)
	_sync_twin_outboards_mm(engine_yaw, engine_trim, false)

	# 5. Compact high-speed roostertail plume behind twin outboards (1 DC active, 0 DC when idle/moored/reversing)
	var fwd_ratio := clampf(_speed_mps / MAX_FORWARD_MPS, 0.0, 1.0)
	var prop_wash_pwr := maxf(_hydro.prop_wash_strength if _hydro != null else 0.0, absf(_active_throttle))
	if _roostertail_mi != null and _roostertail_mat != null:
		var target_rt := 0.0
		if not _moored_idle and _speed_mps > -0.25:
			target_rt = clampf(fwd_ratio * 0.85 + maxf(_active_throttle, 0.0) * 0.35 + prop_wash_pwr * 0.15 - 0.12, 0.0, 1.0)
		_roostertail_intensity = lerpf(_roostertail_intensity, target_rt, clampf(delta * 6.5, 0.0, 1.0))
		var show_rt := (not _moored_idle) and _roostertail_intensity > 0.04
		_roostertail_mi.visible = show_rt
		if show_rt:
			_roostertail_scroll = fposmod(_roostertail_scroll + delta * (1.2 + absf(_speed_mps) * 0.26 + prop_wash_pwr * 1.4), 100.0)
			var rt_right2 := Vector2(cos(_yaw), -sin(_yaw))
			var rt_wind_side: float = rt_right2.dot(GameState.wind_dir_xz) if GameState != null else 0.0
			var rt_wind_str: float = GameState.wind_strength if GameState != null else 0.45
			var rt_cross_tilt: float = clampf(rt_wind_side * rt_wind_str * 0.16, -0.28, 0.28)
			_roostertail_mi.rotation.y = engine_yaw * 1.05 + rt_cross_tilt * 0.45
			_roostertail_mi.rotation.z = -rt_cross_tilt
			var rt_w := lerpf(0.62, 1.15, _roostertail_intensity)
			var rt_h := lerpf(0.32, 1.28, _roostertail_intensity)
			var rt_l := lerpf(0.45, 1.38, _roostertail_intensity)
			_roostertail_mi.scale = Vector3(rt_w, rt_h, rt_l)
			_roostertail_mat.set_shader_parameter(PARAM_RT_INTENSITY, _roostertail_intensity)
			_roostertail_mat.set_shader_parameter(PARAM_RT_SCROLL, _roostertail_scroll)
			var rt_day_f: float = float(_game_state.day_factor) if _game_state != null else 0.85
			var rt_sun_c: Color = _game_state.light_color if _game_state != null else Color(1.0, 0.92, 0.78)
			var rt_storm_f: float = float(_game_state.storm_factor) if _game_state != null else 0.0
			_roostertail_mat.set_shader_parameter(PARAM_RT_DAY_FACTOR, rt_day_f)
			_roostertail_mat.set_shader_parameter(PARAM_RT_SUN_COLOR, rt_sun_c)
			_roostertail_mat.set_shader_parameter(PARAM_RT_STORM_FACTOR, rt_storm_f)


func _update_cameras(delta: float) -> void:
	if _chase_pivot == null:
		return
	var is_user_looking := _rmb_looking or (_game_state != null and bool(_game_state.get("touch_look_active")))
	if _is_controlling and not GameState.is_gameplay_input_blocked():
		var kb_cam := float(Input.is_key_pressed(KEY_R)) - float(Input.is_key_pressed(KEY_Q))
		if absf(kb_cam) > 0.01:
			_cam_idle_timer = 0.0
			is_user_looking = true
			if _camera_mode == 1:
				_cabin_look_yaw = clampf(_cabin_look_yaw - kb_cam * 2.0 * delta, -1.35, 1.35)
			else:
				_orbit_yaw = wrapf(_orbit_yaw - kb_cam * 2.0 * delta, -PI, PI)
	if is_user_looking or _camera_mode != 0:
		_cam_idle_timer = 0.0
	elif _is_controlling:
		_cam_idle_timer += delta
	# Smooth auto-follow behind stern after 1.35s idle when moving or steering (lerp_angle!)
	var moving_or_steering := (absf(_speed_mps) > 0.4) or (absf(_steer_angle) > 0.04) or (absf(_touch_steer) > 0.04)
	if _is_controlling and _camera_mode == 0 and not is_user_looking and _cam_idle_timer > 1.35 and moving_or_steering:
		_orbit_yaw = lerp_angle(_orbit_yaw, 0.0, clampf(delta * 2.8, 0.0, 1.0))
		_orbit_pitch = lerpf(_orbit_pitch, -0.18, clampf(delta * 2.2, 0.0, 1.0))
	# Smooth hull-yaw chase pivot follow so sharp RIB turns glide silkily without stiff snapping!
	_cam_follow_yaw = lerp_angle(_cam_follow_yaw, _yaw, clampf(delta * 5.2, 0.0, 1.0))
	var yaw_lag := angle_difference(_yaw, _cam_follow_yaw)
	_chase_pivot.rotation.y = wrapf(yaw_lag + _orbit_yaw, -PI, PI)
	_chase_pivot.rotation.x = clampf(_orbit_pitch, -0.58, 0.28)
	# [L3] Apply interactive look yaw/pitch directly to Cabin View camera when _camera_mode == 1
	if _cabin_cam != null and is_instance_valid(_cabin_cam):
		_cabin_cam.rotation = Vector3(_cabin_look_pitch, _cabin_look_yaw, 0.0)


# ==============================================================================
# SHARED VEHICLE CONTRACT (group: "interactable_vehicles")
# ==============================================================================
func get_interact_prompt() -> String:
	return "[E] Lên Xuồng CQ-01 Tuần Tra"


func get_interact_world_pos() -> Vector3:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 16.0:
		return PIER_INTERACT_POS
	return global_position + Vector3(0.0, 1.5, 0.0)


func get_interact_radius() -> float:
	return 12.0


func _is_on_oil_rig_landing(world_pos: Vector3) -> bool:
	return world_pos.y >= 1.2 and world_pos.y <= 6.5 and Vector2(world_pos.x, world_pos.z).distance_squared_to(OIL_RIG_LANDING_XZ) <= 10.0 * 10.0


## [H5] Allow boarding CQ-01 from pier berth, Oil Rig Boat Landing (<= 22m), OR anywhere within 12m around its live hull (e.g. swimming)!
func is_player_in_boarding_zone(world_pos: Vector3) -> bool:
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 16.0 and world_pos.distance_squared_to(PIER_INTERACT_POS) <= 12.0 * 12.0:
		return true
	var hull_ref := global_position + Vector3(0.0, 1.0, 0.0)
	if _is_on_oil_rig_landing(world_pos):
		var dx := world_pos.x - global_position.x
		var dz := world_pos.z - global_position.z
		if dx * dx + dz * dz <= 22.0 * 22.0:
			return true
	return world_pos.distance_squared_to(hull_ref) <= 12.0 * 12.0


func get_boarding_distance_sq(world_pos: Vector3) -> float:
	var hull_d2 := world_pos.distance_squared_to(global_position + Vector3(0.0, 1.0, 0.0))
	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	if dist_berth < 16.0:
		return minf(world_pos.distance_squared_to(PIER_INTERACT_POS), hull_d2)
	if _is_on_oil_rig_landing(world_pos):
		var dx := world_pos.x - global_position.x
		var dz := world_pos.z - global_position.z
		if dx * dx + dz * dz <= 22.0 * 22.0:
			return minf(hull_d2, 9.0)
	return hull_d2


func enter_vehicle(player: Node3D) -> void:
	_player_ref = player
	_is_controlling = true
	_auto_docking = false
	_gps_autopilot = false
	_reset_auto_dock_watchdog()
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_orbit_yaw = 0.0
	_orbit_pitch = -0.18
	_cabin_look_yaw = 0.0
	_cabin_look_pitch = -0.04
	_cam_idle_timer = 0.0
	_cam_follow_yaw = _yaw
	if _hull_collider != null:
		_hull_collider.disabled = true
	_apply_active_camera()


func exit_vehicle() -> Vector3:
	var exiting_player := _player_ref
	_is_controlling = false
	_auto_docking = false
	_gps_autopilot = false
	_reset_auto_dock_watchdog()
	_active_throttle = 0.0
	_rmb_looking = false
	GameState.release_mouse_capture()
	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	if _hull_collider != null:
		_hull_collider.disabled = false
	if _chase_cam != null:
		_chase_cam.current = false
	if _cabin_cam != null:
		_cabin_cam.current = false
	_player_ref = null

	var disembark_pos := _find_smart_disembark_position()
	if _last_exit_was_overboard:
		# [H2] Immediately brake overboard exit speed <= 2.0 m/s so CQ-01 stays beside swimming Commander!
		_speed_mps = clampf(_speed_mps, -2.0, 2.0)
		if _hydro != null:
			_hydro.surge_mps = _speed_mps
			_hydro.sway_mps = 0.0
			_hydro.yaw_rate = 0.0
			_hydro.world_vel_xz = Vector2(-sin(_yaw), -cos(_yaw)) * _speed_mps
		if exiting_player != null and is_instance_valid(exiting_player) and exiting_player.has_method("prepare_overboard_swim"):
			exiting_player.call("prepare_overboard_swim")
		boat_announcement.emit("[Xuồng CQ-01] Thủ Trưởng nhảy xuống biển bơi tự do! Bơi lại gần xuồng và nhấn [E] để leo lên xuồng.")
	return disembark_pos


func _find_smart_disembark_position() -> Vector3:
	_last_exit_was_overboard = false
	var pos2 := Vector2(global_position.x, global_position.z)

	# 1. All 6 Offshore Island Landing Piers / Beaches (< 24m for small craft -> dry pier/beach!)
	if _dist_to_rect(pos2, -725.3, -714.7, -1604.1, -1578.1) < 24.0 or pos2.distance_to(SONG_TU_TAY_APPROACH_XZ) < 24.0:
		return SONG_TU_TAY_PIER_EXIT
	if _dist_to_rect(pos2, 1314.7, 1325.3, 377.0, 403.0) < 24.0 or pos2.distance_to(SINH_TON_APPROACH_XZ) < 24.0:
		return SINH_TON_PIER_EXIT
	if _dist_to_rect(pos2, -1355.3, -1344.7, -238.6, -212.6) < 24.0 or pos2.distance_to(NAM_YET_APPROACH_XZ) < 24.0:
		return NAM_YET_PIER_EXIT
	if pos2.distance_to(Vector2(DA_LON_LANDING_EXIT.x, DA_LON_LANDING_EXIT.z)) < 24.0 or pos2.distance_to(DA_LON_APPROACH_XZ) < 24.0:
		return DA_LON_LANDING_EXIT
	if pos2.distance_to(Vector2(DA_TAY_LANDING_EXIT.x, DA_TAY_LANDING_EXIT.z)) < 24.0 or pos2.distance_to(DA_TAY_APPROACH_XZ) < 24.0:
		return DA_TAY_LANDING_EXIT
	if pos2.distance_to(Vector2(AN_BANG_LANDING_EXIT.x, AN_BANG_LANDING_EXIT.z)) < 24.0 or pos2.distance_to(AN_BANG_APPROACH_XZ) < 24.0:
		return AN_BANG_LANDING_EXIT

	# 2. DK1/15 West Boat Landing (< 22m from landing or < 30m from Block A)
	if pos2.distance_to(Vector2(DK1_WEST_LANDING.x, DK1_WEST_LANDING.z)) < 22.0 or pos2.distance_to(DK1_CENTER) < 30.0:
		return DK1_WEST_LANDING

	# 2b. Oil Rig Dai Hung-TS West Boat Landing (< 26m from landing or < 36m from Rig center)
	if pos2.distance_to(OIL_RIG_LANDING_XZ) < 26.0 or pos2.distance_to(OIL_RIG_CENTER) < 36.0:
		return OIL_RIG_BOAT_LANDING

	# 3. Truong Sa Harbor Piers (< 22m)
	if pos2.distance_to(Vector2(BERTH_POS.x, BERTH_POS.z)) < 22.0:
		return PIER_EXIT_POS
	if _dist_to_rect(pos2, 10.0, 126.0, -12.7, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 18.0, 122.0), 3.05, -2.0)
	if _dist_to_rect(pos2, 126.0, 250.0, -10.0, 6.0) < 22.0:
		return Vector3(clampf(pos2.x, 130.0, 244.0), 3.05, -2.0)
	# [M1] Zone B Heavy Technical Apron [250..354, -14..14] (clears Maintenance Hangar [268..314, -13.5..4.5]!)
	if _dist_to_rect(pos2, 250.0, 354.0, -14.0, 14.0) < 22.0:
		var zb_x := clampf(pos2.x, 254.0, 350.0)
		if pos2.y < -12.0:
			if zb_x > 265.0 and zb_x < 317.0:
				zb_x = 262.0 if zb_x < 291.0 else 320.0
			return Vector3(zb_x, 3.05, -9.0)
		return Vector3(zb_x, 3.05, 9.5)
	if _dist_to_rect(pos2, 142.0, 158.0, 6.0, 100.0) < 22.0:
		return Vector3(150.0, 3.05, clampf(pos2.y, 12.0, 94.0))
	if _dist_to_rect(pos2, 210.0, 226.0, 6.0, 108.0) < 22.0:
		return Vector3(218.0, 3.05, clampf(pos2.y, 12.0, 102.0))
	if _dist_to_rect(pos2, 402.0, 420.0, -10.0, 150.0) < 22.0 and (pos2.x >= 394.0 or pos2.y >= 115.0 or pos2.y <= -6.0):
		return Vector3(415.0, 3.05, clampf(pos2.y, 4.0, 142.0))
	if _dist_to_rect(pos2, 354.0, 402.0, -10.0, 4.0) < 22.0:
		return Vector3(clampf(pos2.x, 358.0, 398.0), 3.05, -3.0)
	if _dist_to_rect(pos2, -110.0, -17.0, -48.0, -32.0) < 22.0:
		return Vector3(clampf(pos2.x, -104.0, -24.0), 3.05, -36.0)
	if _dist_to_rect(pos2, -214.0, -206.0, -118.0, -74.0) < 22.0:
		return Vector3(-210.0, 2.85, clampf(pos2.y, -114.0, -76.5))
	if _dist_to_rect(pos2, -245.0, -148.0, -138.0, -118.0) < 22.0:
		return Vector3(clampf(pos2.x, -240.0, -154.0), 2.85, -122.0)

	# 4. Truong Sa Sandy Beach (< 22m from waterline t = 1.08)
	if _ocean_physics != null:
		var island_c: Vector2 = _ocean_physics.ISLAND_CENTER
		var rel: Vector2 = pos2 - island_c
		var r_cur: float = rel.length()
		var ang: float = atan2(rel.y, rel.x)
		var shore_r: float = float(_ocean_physics.truong_sa_shore_radius(ang))
		var water_edge_r := shore_r * 1.08
		if (r_cur - water_edge_r) < 22.0:
			if pos2.x >= 55.0 and pos2.x <= 185.0 and pos2.y >= -135.0 and pos2.y <= -45.0:
				var by: float = float(_ocean_physics.sample_truong_sa_terrain_y(TRUONG_SA_BEACH_XZ.x, TRUONG_SA_BEACH_XZ.y))
				return Vector3(TRUONG_SA_BEACH_XZ.x, maxf(0.95, by + 0.14), TRUONG_SA_BEACH_XZ.y)
			var land_r := shore_r * 0.96
			var land_xz: Vector2 = island_c + rel.normalized() * land_r
			var ly: float = float(_ocean_physics.sample_truong_sa_terrain_y(land_xz.x, land_xz.y))
			return Vector3(land_xz.x, maxf(0.95, ly + 0.14), land_xz.y)

	# 5. Open Ocean: drop directly into the sea right beside CQ-01 hull (never teleport back to harbor!)
	_last_exit_was_overboard = true
	var right_xz := Vector2(cos(_yaw), -sin(_yaw))
	var swim_xz := pos2 + right_xz * OVERBOARD_SIDE_OFFSET
	var wy: float = float(_ocean_physics.sample_wave_height(swim_xz.x, swim_xz.y)) if _ocean_physics != null else 0.0
	return Vector3(swim_xz.x, wy - 0.55, swim_xz.y)


static func _dist_to_rect(p: Vector2, x0: float, x1: float, z0: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - p.x, p.x - x1), 0.0)
	var dz := maxf(maxf(z0 - p.y, p.y - z1), 0.0)
	return sqrt(dx * dx + dz * dz)


func is_player_controlling() -> bool:
	return _is_controlling


func set_touch_input(move_vec: Vector2, look_delta: Vector2) -> void:
	_touch_move = move_vec.limit_length(1.0)
	if look_delta.length_squared() > 0.0001:
		_cam_idle_timer = 0.0
		if _camera_mode == 1:
			_cabin_look_yaw = clampf(_cabin_look_yaw - look_delta.x * 0.0048, -1.35, 1.35)
			_cabin_look_pitch = clampf(_cabin_look_pitch - look_delta.y * 0.0040, -0.48, 0.42)
		else:
			_orbit_yaw = wrapf(_orbit_yaw - look_delta.x * 0.0055, -PI, PI)
			_orbit_pitch = clampf(_orbit_pitch - look_delta.y * 0.0045, -0.58, 0.28)


func set_touch_pedal(gas: float, brake: float) -> void:
	_touch_gas_pedal = clampf(gas, 0.0, 1.0)
	_touch_brake_pedal = clampf(brake, 0.0, 1.0)


func set_touch_steer(steer_x: float) -> void:
	_touch_steer = clampf(steer_x, -1.0, 1.0)


func is_gps_autopilot_active() -> bool:
	return _gps_autopilot


func is_auto_docking() -> bool:
	return _auto_docking


func is_rth_active() -> bool:
	return _auto_docking


func get_active_route_xz() -> PackedVector2Array:
	if _auto_docking and not _dock_route.is_empty():
		var start_d := clampi(_dock_wp_idx, 0, _dock_route.size() - 1)
		var count_d := _dock_route.size() - start_d
		if _active_route_cache.size() != count_d:
			_active_route_cache.resize(count_d)
		for i in range(count_d):
			_active_route_cache[i] = _dock_route[start_d + i]
		return _active_route_cache
	if _gps_autopilot and not _gps_route.is_empty():
		var start_g := clampi(_gps_wp_idx, 0, _gps_route.size() - 1)
		var count_g := _gps_route.size() - start_g
		if _active_route_cache.size() != count_g:
			_active_route_cache.resize(count_g)
		for i in range(count_g):
			_active_route_cache[i] = _gps_route[start_g + i]
		return _active_route_cache
	if not _active_route_cache.is_empty():
		_active_route_cache.resize(0)
	return _active_route_cache


func get_vessel_telemetry_dict() -> Dictionary:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var water_depth_m: float = float(_ocean_physics.sample_seabed_depth(global_position.x, global_position.z)) if _has_seabed_depth else 12.0
	var ukc_m: float = float(_ocean_physics.sample_under_keel_clearance(global_position.x, global_position.z, DRAFT_M)) if _has_ukc else maxf(0.0, water_depth_m - DRAFT_M)
	_telemetry_dict["speed_kmh"] = spd_kmh
	# Backward-compatible numeric key for Wave 3 HUD / CommandManager
	_telemetry_dict["knots"] = spd_kmh * 0.539957
	_telemetry_dict["speed_mps"] = _speed_mps
	_telemetry_dict["heading"] = hdg
	_telemetry_dict["water_depth_m"] = water_depth_m
	_telemetry_dict["ukc_m"] = ukc_m
	_telemetry_dict["draft_m"] = DRAFT_M
	_telemetry_dict["auto_docking"] = _auto_docking
	_telemetry_dict["gps_autopilot"] = _gps_autopilot
	return _telemetry_dict


func get_hud_telemetry() -> String:
	var spd_kmh := absf(_speed_mps) * GameState.MPS_TO_KMH
	var fwd := Vector2(-sin(_yaw), -cos(_yaw))
	var hdg := int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.y)), 360.0))) % 360
	var mode_str := "NEO CẢNG" if _auto_docking else ("TỰ LÁI GPS" if _gps_autopilot else ("CẦU LÁI" if _camera_mode == 1 else "TUẦN TRA"))
	var bcn_str := "ĐÈN XANH" if _beacon_enabled else "TẮT ĐÈN"
	return "Xuồng CQ-01 · %.1f km/h · HDG %03d° · %s · %s" % [spd_kmh, hdg, mode_str, bcn_str]


func get_action_buttons() -> Array[Dictionary]:
	return _action_buttons


func trigger_action(action_id: String) -> void:
	match action_id:
		"cam":
			_camera_mode = (_camera_mode + 1) % 2
			_apply_active_camera()
		"beacon":
			_beacon_enabled = not _beacon_enabled
		"gps_auto", "autopilot_gps":
			if _gps_autopilot:
				_gps_autopilot = false
				boat_announcement.emit("[Xuồng CQ-01] Đã tắt chế độ Tự Lái GPS.")
			elif _game_state != null and bool(_game_state.gps_active):
				var gp: Vector3 = _game_state.gps_target
				start_gps_autopilot(Vector2(gp.x, gp.z), str(_game_state.gps_label))
			else:
				gps_pin_needed.emit()
		"dock", "return_berth":
			if _auto_docking:
				# Second press while already auto-docking -> immediate crisp mooring at CQ berth
				var berth_wy: float = _ocean_physics.sample_wave_height(BERTH_POS.x, BERTH_POS.z) if _ocean_physics != null else 0.0
				global_position = Vector3(BERTH_POS.x, berth_wy, BERTH_POS.z)
				_prev_pos_xz = Vector2(BERTH_POS.x, BERTH_POS.z)
				_yaw = BERTH_YAW
				_cam_follow_yaw = BERTH_YAW
				_speed_mps = 0.0
				_steer_angle = 0.0
				_active_throttle = 0.0
				_auto_docking = false
				_moored_idle = true
				_dock_route.clear()
				_reset_auto_dock_watchdog()
				if _hydro != null:
					_hydro.reset_motion(false)
				if _curved_wake != null and is_instance_valid(_curved_wake):
					_curved_wake.clear_trail()
				if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
					_bow_wave_vfx.reset_vfx()
				if _roostertail_mi != null:
					_roostertail_mi.visible = false
				_roostertail_intensity = 0.0
				if _game_state != null:
					_game_state.aux_pos = Vector2(BERTH_POS.x, BERTH_POS.z)
					_game_state.aux_dir = Vector2(-sin(BERTH_YAW), -cos(BERTH_YAW)).normalized()
					_game_state.aux_speed = 0.0
				boat_announcement.emit("Xuồng CQ-01 đã cập bến Quân Cảng (106, -17.6).")
			else:
				start_auto_dock()


func _apply_active_camera() -> void:
	if not _is_controlling:
		return
	if _chase_cam != null:
		_chase_cam.current = (_camera_mode == 0)
	if _cabin_cam != null:
		_cabin_cam.current = (_camera_mode == 1)


func restore_save_state(data: Dictionary = {}) -> void:
	var target_pos := BERTH_POS
	var target_yaw := BERTH_YAW
	if not data.is_empty():
		var pv: Variant = data.get("pos")
		if pv is Array and (pv as Array).size() == 3:
			target_pos = Vector3(float(pv[0]), float(pv[1]), float(pv[2]))
		elif pv is Vector3:
			target_pos = pv as Vector3
		target_yaw = float(data.get("yaw", BERTH_YAW))

	global_position = target_pos
	_prev_pos_xz = Vector2(target_pos.x, target_pos.z)
	_yaw = target_yaw
	_cam_follow_yaw = target_yaw
	rotation = Vector3(0.0, _yaw, 0.0)

	_auto_docking = false
	_gps_autopilot = false
	_gps_route.clear()
	_gps_wp_idx = 0
	_gps_target_label = ""
	_dock_route.clear()
	_dock_wp_idx = 0
	_reset_auto_dock_watchdog()

	_touch_move = Vector2.ZERO
	_touch_steer = 0.0
	_touch_gas_pedal = 0.0
	_touch_brake_pedal = 0.0
	_speed_mps = 0.0
	_steer_angle = 0.0
	_active_throttle = 0.0
	_pitch_rad = 0.0
	_roll_rad = 0.0
	_heave_vel = 0.0
	_pitch_vel = 0.0
	_roll_vel = 0.0
	_head_sea_chop = 0.0
	_roostertail_intensity = 0.0
	_roostertail_scroll = 0.0

	if _hull_root != null and is_instance_valid(_hull_root):
		_hull_root.rotation = Vector3.ZERO
	if _hydro != null:
		_hydro.reset_motion(false)
	if _curved_wake != null and is_instance_valid(_curved_wake):
		_curved_wake.clear_trail()
	if _bow_wave_vfx != null and is_instance_valid(_bow_wave_vfx):
		_bow_wave_vfx.reset_vfx()
	if _roostertail_mi != null and is_instance_valid(_roostertail_mi):
		_roostertail_mi.visible = false
	if _roostertail_mat != null:
		_roostertail_mat.set_shader_parameter(PARAM_RT_INTENSITY, 0.0)

	var dist_berth := Vector2(global_position.x - BERTH_POS.x, global_position.z - BERTH_POS.z).length()
	_moored_idle = (not _is_controlling) and dist_berth < 12.0

	if _game_state == null:
		_game_state = get_node_or_null("/root/GameState")
	if _game_state != null:
		_game_state.aux_pos = Vector2(global_position.x, global_position.z)
		_game_state.aux_dir = Vector2(-sin(_yaw), -cos(_yaw)).normalized()
		_game_state.aux_speed = 0.0


func import_save_dict(data: Dictionary) -> void:
	restore_save_state(data)


func reset_for_session() -> void:
	restore_save_state({})
