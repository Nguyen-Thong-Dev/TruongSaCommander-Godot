extends Node3D
class_name SubmarineInterior

## Walkable 5-Compartment Project 636.1 Kilo Diesel-Electric Submarine Interior
## ("Tàu Ngầm Kilo 636 · HQ-182 Hà Nội" — building_id: "submarine_interior")
## V14.0.0 AAA Overhaul (51.6m Curved Cylindrical Pressure Hull, Visual Layer 1/2 Live Bow Cam, Metal iOS 30/60 FPS):
## - ZERO WorldEnvironment node (exposes get_camera_environment() with glow_enabled = false for Layer 1/2 isolation)
## - 5 shadowless Layer-2 OmniLight3Ds (light_cull_mask = 2, shadow_enabled = false), Z-culled by compartment
## - Curved 12-segment cylindrical pressure hull w/ dark acoustic steel cladding, arched structural steel ribs,
##   color-coded air/hydraulic/ballast piping (blue/yellow/red/green) w/ round handwheels, and Russian Kilo
##   oval-corner watertight bulkhead doorframes w/ mechanical dogging latches (BULKHEAD_Z = [+15.5, +4.5, -5.5, -15.5])
## - Compartment 1 (z in [15.5, 25.2]): Bow Torpedo Room — 6 x 533mm torpedo tube breech doors, loading racks w/
##   2 green torpedoes & 2 Klub-S (3M-54E) cruise missiles, hydraulic reload rails & overhead chain-hoist
## - Compartment 2 (z in [4.5, 15.5]): Forward-Facing CIC & Helm (+Z bow) — 2 forward-facing helm & depth-plane
##   seats at X = +-0.98, Z = +11.20 (rot_y = PI, seat_h = 0.50), split forward control consoles w/ dual aircraft
##   yokes & clear 1.20m walkway to Bulkhead #1, LIVE Bow Camera Screen (KiloBowLiveScreen, 2.08m x 0.94m,
##   384x240 @ 8 Hz Layer-1 SubViewport with 3 camera views cycled via [E] "cycle_sub_bow_cam"), aft-center
##   attack periscope & Captain's command chair, aft-port East Sea chart table, aft-starboard live CPU Sonar &
##   Klub-S console, and offset conning tower escape ladder at X = +1.35, Z = +14.00
## - Compartment 3 (z in [-5.5, 4.5]): Officers' Quarters & Wardroom — curved-hull birch cabin, Captain's bunk,
##   4-uniform military wardrobe, briefing/mess table & Brigade 189 Heritage Wall
## - Compartment 4 (z in [-15.5, -5.5]): Submarine Galley — contoured stainless-steel counter, overhead locking
##   cabinets, steaming seafood cooking pot & bolted mess booth
## - Compartment 5 (z in [-26.4, -15.5]): Diesel-Electric Engine & Battery Bay — twin 30DG diesel-electric
##   generators, stern HV electrical switchboard, checkered battery floor hatches & color-coded piping

const HULL_W: float = 4.80
const HULL_H: float = 3.10
const Z_BOW: float = 25.20
const Z_STERN: float = -26.40
const BERTH_FALLBACK_XZ := Vector2(133.5, 58.0)

const SCREEN_REDRAW_INTERVAL: float = 0.20 # 5 Hz pure CPU ImageTexture Sonar redraw
const BOW_FEED_INTERVAL: float = 0.125     # 8 Hz Layer-1 Live Bow Camera SubViewport (Comp 2 ONLY!)
const BOW_FEED_SIZE := Vector2i(384, 240)
const CIC_W: int = 512
const CIC_H: int = 256
const CULL_SYNC_INTERVAL: float = 0.12

# 7 half-profile vertices (X >= 0, Y >= 0) mirrored Port/Starboard -> 12 curved side/haunch/vault segments + crown!
const HULL_HALF_PROFILE: Array[Vector2] = [
	Vector2(2.36, 0.00),
	Vector2(2.46, 0.56),
	Vector2(2.48, 1.18),
	Vector2(2.38, 1.78),
	Vector2(2.10, 2.34),
	Vector2(1.54, 2.82),
	Vector2(0.76, 3.06),
]

const BULKHEAD_Z: Array[float] = [15.5, 4.5, -5.5, -15.5]
const BULKHEAD_LABELS: Array[String] = [
	"Khoang Ngư Lôi <-> Phòng Chỉ Huy CIC",
	"Phòng Chỉ Huy CIC <-> Khoang Sĩ Quan",
	"Khoang Sĩ Quan <-> Bếp Tàu Ngầm",
	"Bếp Tàu Ngầm <-> Khoang Máy Diesel-Điện",
]

const BOW_CAM_SHORT_LABELS: Array[String] = [
	"CAM MŨI TÀU",
	"KÍNH TIỀM VỌNG",
	"CAM ĐUÔI TÀU",
]

const FONT_5X7: Dictionary = {
	"A": [0x0E, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"B": [0x1E, 0x11, 0x11, 0x1E, 0x11, 0x11, 0x1E],
	"C": [0x0E, 0x11, 0x10, 0x10, 0x10, 0x11, 0x0E],
	"D": [0x1C, 0x12, 0x11, 0x11, 0x11, 0x12, 0x1C],
	"E": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x1F],
	"F": [0x1F, 0x10, 0x10, 0x1E, 0x10, 0x10, 0x10],
	"G": [0x0E, 0x11, 0x10, 0x17, 0x11, 0x11, 0x0F],
	"H": [0x11, 0x11, 0x11, 0x1F, 0x11, 0x11, 0x11],
	"I": [0x0E, 0x04, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"J": [0x07, 0x02, 0x02, 0x02, 0x12, 0x12, 0x0C],
	"K": [0x11, 0x12, 0x14, 0x18, 0x14, 0x12, 0x11],
	"L": [0x10, 0x10, 0x10, 0x10, 0x10, 0x10, 0x1F],
	"M": [0x11, 0x1B, 0x15, 0x15, 0x11, 0x11, 0x11],
	"N": [0x11, 0x19, 0x15, 0x13, 0x11, 0x11, 0x11],
	"O": [0x0E, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"P": [0x1E, 0x11, 0x11, 0x1E, 0x10, 0x10, 0x10],
	"Q": [0x0E, 0x11, 0x11, 0x11, 0x15, 0x12, 0x0D],
	"R": [0x1E, 0x11, 0x11, 0x1E, 0x14, 0x12, 0x11],
	"S": [0x0F, 0x10, 0x10, 0x0E, 0x01, 0x01, 0x1E],
	"T": [0x1F, 0x04, 0x04, 0x04, 0x04, 0x04, 0x04],
	"U": [0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x0E],
	"V": [0x11, 0x11, 0x11, 0x11, 0x11, 0x0A, 0x04],
	"W": [0x11, 0x11, 0x11, 0x15, 0x15, 0x1B, 0x11],
	"X": [0x11, 0x11, 0x0A, 0x04, 0x0A, 0x11, 0x11],
	"Y": [0x11, 0x11, 0x0A, 0x04, 0x04, 0x04, 0x04],
	"Z": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x10, 0x1F],
	"0": [0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E],
	"1": [0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E],
	"2": [0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F],
	"3": [0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E],
	"4": [0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02],
	"5": [0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E],
	"6": [0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E],
	"7": [0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08],
	"8": [0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E],
	"9": [0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C],
	":": [0x00, 0x04, 0x04, 0x00, 0x04, 0x04, 0x00],
	".": [0x00, 0x00, 0x00, 0x00, 0x00, 0x0C, 0x0C],
	",": [0x00, 0x00, 0x00, 0x00, 0x04, 0x04, 0x08],
	"-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
	"+": [0x00, 0x04, 0x04, 0x1F, 0x04, 0x04, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	"[": [0x0E, 0x08, 0x08, 0x08, 0x08, 0x08, 0x0E],
	"]": [0x0E, 0x02, 0x02, 0x02, 0x02, 0x02, 0x0E],
	"%": [0x19, 0x1A, 0x02, 0x04, 0x08, 0x0B, 0x13],
	"=": [0x00, 0x00, 0x1F, 0x00, 0x1F, 0x00, 0x00],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
}

var _building_id: String = "submarine_interior"
var _building_name: String = "Tàu Ngầm Kilo 636 · HQ-182 Hà Nội"
var _spawn_point: Marker3D = null
var _camera_env: Environment = null
var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []

var _game_state: Node = null
var _sub_node: Node = null
var _player_ref: Node3D = null

# Layer-1 Live Bow / Periscope / Stern Camera SubViewport (384x240 @ 8 Hz, Comp 2 CIC ONLY!)
var _bow_vp: SubViewport = null
var _bow_cam: Camera3D = null
var _bow_scr_mat: StandardMaterial3D = null
var _bow_screen_mesh: MeshInstance3D = null
var _bow_hud_label: Label3D = null
var _bow_cam_mode: int = 0 # 0 = Bow sonar dome, 1 = Periscope sail top, 2 = Stern aft cam
var _bow_feed_accum: float = 0.0
var _bow_feed_init_frames: int = 0
var _bow_hud_accum: float = 0.0
var _last_hud_mode: int = -1
var _last_hud_depth_10: int = -999
var _last_hud_spd_10: int = -999
var _last_hud_hdg: int = -999

# Pure CPU 512x256 ImageTexture CIC Sonar Display (aft-starboard Sonar / Klub-S console)
var _cic_bg: Image = null
var _cic_img: Image = null
var _cic_tex: ImageTexture = null
var _cic_scr_mat: StandardMaterial3D = null
var _cic_screen_mesh: MeshInstance3D = null
var _live_feed_paused: bool = false

# Compartment Z-Based Light Culling (5 compartments, ALL shadowless Layer-2 OmniLight3Ds!)
var _comp_lights: Array[OmniLight3D] = []
var _active_comp_idx: int = -1
var _cull_accum: float = 0.0

var _pulse_amber_mat: StandardMaterial3D = null
var _live_dot_mat: StandardMaterial3D = null
var _steam_puffs: Array[MeshInstance3D] = []
var _steam_base_pos: Vector3 = Vector3(-1.76, 1.24, -9.55)
var _anim_t: float = 0.0
var _redraw_accum: float = 0.0

# 4 Animated Watertight Bulkhead Doors (start OPEN = true so player walks all 5 compartments freely!)
var _door_open: Array[bool] = [true, true, true, true]
var _door_slide: Array[float] = [1.0, 1.0, 1.0, 1.0] # 1.0 = open, 0.0 = closed
var _door_panels: Array[Node3D] = []
var _door_colliders: Array[CollisionShape3D] = []
var _door_lamp_mats: Array[StandardMaterial3D] = []

# Shared Wave-1 Matte PBR Materials (batchable into minimal Metal draw calls!)
var _m_deck_grating: StandardMaterial3D = null
var _m_battery_hatch: StandardMaterial3D = null
var _m_hull_wall: StandardMaterial3D = null
var _m_hull_cladding: StandardMaterial3D = null
var _m_hull_rib: StandardMaterial3D = null
var _m_bulkhead: StandardMaterial3D = null
var _m_door_panel: StandardMaterial3D = null
var _m_breech_steel: StandardMaterial3D = null
var _m_torpedo_green: StandardMaterial3D = null
var _m_klub_slate: StandardMaterial3D = null
var _m_klub_red: StandardMaterial3D = null
var _m_klub_white: StandardMaterial3D = null
var _m_diesel_green: StandardMaterial3D = null
var _m_engine_iron: StandardMaterial3D = null
var _m_switchboard_grey: StandardMaterial3D = null
var _m_console_dark: StandardMaterial3D = null
var _m_brass: StandardMaterial3D = null
var _m_stainless: StandardMaterial3D = null
var _m_pipe_yellow: StandardMaterial3D = null
var _m_pipe_red: StandardMaterial3D = null
var _m_pipe_blue: StandardMaterial3D = null
var _m_pipe_green: StandardMaterial3D = null
var _m_gauge_glow: StandardMaterial3D = null
var _m_cyan_glow: StandardMaterial3D = null
var _m_lamp_green: StandardMaterial3D = null
var _m_lamp_amber: StandardMaterial3D = null
var _m_lamp_red: StandardMaterial3D = null
var _m_wood_light: StandardMaterial3D = null
var _m_bed_white: StandardMaterial3D = null
var _m_bed_navy: StandardMaterial3D = null
var _m_vinyl_navy: StandardMaterial3D = null
var _m_crimson_velvet: StandardMaterial3D = null
var _m_hazard_yellow: StandardMaterial3D = null
var _m_glass_shield: StandardMaterial3D = null
var _m_tube_lamp: StandardMaterial3D = null
var _m_cabin_lamp: StandardMaterial3D = null
var _m_engine_lamp: StandardMaterial3D = null
var _m_chart_top: StandardMaterial3D = null
var _m_steam_mat: StandardMaterial3D = null


func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	_init_materials()
	_setup_camera_environment_and_lights()
	_build_curved_pressure_hull_shell()
	_build_four_watertight_bulkhead_doors()
	_build_compartment_1_torpedo_bay()
	_build_compartment_2_cic_and_exit()
	_build_compartment_3_officers_wardroom()
	_build_compartment_4_galley()
	_build_compartment_5_diesel_electric_bay()
	WorldBuilderUtils.batch_static_meshes(self)
	_apply_compartment_culling(1) # Spawn is in Comp 1 (CIC)
	_sync_bow_live_feed(true)
	_update_cic_screen()


func get_camera_environment() -> Environment:
	return _camera_env


func set_live_feed_paused(paused: bool) -> void:
	if _live_feed_paused == paused:
		return
	_live_feed_paused = paused
	if paused:
		if _bow_vp != null and is_instance_valid(_bow_vp):
			_bow_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_redraw_accum = 0.0
		_bow_feed_accum = 0.0
		if is_inside_tree():
			if _active_comp_idx == 1:
				_sync_bow_live_feed(true)
			_update_cic_screen()


func cycle_bow_cam_mode() -> String:
	_bow_cam_mode = (_bow_cam_mode + 1) % 3
	_bow_feed_accum = 0.0
	_last_hud_mode = -1
	if is_inside_tree() and not _live_feed_paused and _active_comp_idx == 1:
		_sync_bow_live_feed(true)
	_sync_bow_cam_prompt()
	match _bow_cam_mode:
		1:
			return "Kính Tiềm Vọng (Tháp Chỉ Huy)"
		2:
			return "Camera Đuôi Tàu (Quan Sát Mạn Sau)"
		_:
			return "Camera Mũi Tàu (Sonar Mũi)"


func _exit_tree() -> void:
	if _bow_vp != null and is_instance_valid(_bow_vp):
		_bow_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _bow_cam != null and is_instance_valid(_bow_cam):
		_bow_cam.current = false
	if _bow_screen_mesh != null and is_instance_valid(_bow_screen_mesh):
		_bow_screen_mesh.material_override = null
		if _bow_screen_mesh.mesh is PrimitiveMesh:
			(_bow_screen_mesh.mesh as PrimitiveMesh).material = null
		_bow_screen_mesh.mesh = null
	_bow_screen_mesh = null
	if _bow_scr_mat != null:
		_bow_scr_mat.albedo_texture = null
		_bow_scr_mat.emission_texture = null
	_bow_scr_mat = null
	_bow_vp = null
	_bow_cam = null
	_bow_hud_label = null

	if _cic_screen_mesh != null and is_instance_valid(_cic_screen_mesh):
		_cic_screen_mesh.material_override = null
		if _cic_screen_mesh.mesh is PrimitiveMesh:
			(_cic_screen_mesh.mesh as PrimitiveMesh).material = null
		_cic_screen_mesh.mesh = null
	_cic_screen_mesh = null
	if _cic_scr_mat != null:
		_cic_scr_mat.albedo_texture = null
		_cic_scr_mat.emission_texture = null
	_cic_scr_mat = null
	_cic_bg = null
	_cic_img = null
	_cic_tex = null

	for mat: StandardMaterial3D in [
		_pulse_amber_mat, _live_dot_mat, _m_deck_grating, _m_battery_hatch, _m_hull_wall,
		_m_hull_cladding, _m_hull_rib, _m_bulkhead, _m_door_panel, _m_breech_steel,
		_m_torpedo_green, _m_klub_slate, _m_klub_red, _m_klub_white, _m_diesel_green,
		_m_engine_iron, _m_switchboard_grey, _m_console_dark, _m_wood_light, _m_bed_white,
		_m_bed_navy, _m_vinyl_navy, _m_crimson_velvet, _m_glass_shield, _m_tube_lamp,
		_m_cabin_lamp, _m_engine_lamp, _m_chart_top, _m_steam_mat, _m_cyan_glow,
	]:
		if mat != null:
			mat.albedo_texture = null
			mat.normal_texture = null
			mat.roughness_texture = null
			mat.emission_texture = null
	for dm: StandardMaterial3D in _door_lamp_mats:
		if dm != null:
			dm.albedo_texture = null
			dm.emission_texture = null
	_door_lamp_mats.clear()
	_door_panels.clear()
	_door_colliders.clear()
	_steam_puffs.clear()
	_comp_lights.clear()
	_activity_slots.clear()
	_interactables.clear()
	_camera_env = null
	_pulse_amber_mat = null
	_live_dot_mat = null
	_m_deck_grating = null
	_m_battery_hatch = null
	_m_hull_wall = null
	_m_hull_cladding = null
	_m_hull_rib = null
	_m_bulkhead = null
	_m_door_panel = null
	_m_breech_steel = null
	_m_torpedo_green = null
	_m_klub_slate = null
	_m_klub_red = null
	_m_klub_white = null
	_m_diesel_green = null
	_m_engine_iron = null
	_m_switchboard_grey = null
	_m_console_dark = null
	_m_brass = null
	_m_stainless = null
	_m_pipe_yellow = null
	_m_pipe_red = null
	_m_pipe_blue = null
	_m_pipe_green = null
	_m_gauge_glow = null
	_m_cyan_glow = null
	_m_lamp_green = null
	_m_lamp_amber = null
	_m_lamp_red = null
	_m_wood_light = null
	_m_bed_white = null
	_m_bed_navy = null
	_m_vinyl_navy = null
	_m_crimson_velvet = null
	_m_hazard_yellow = null
	_m_glass_shield = null
	_m_tube_lamp = null
	_m_cabin_lamp = null
	_m_engine_lamp = null
	_m_chart_top = null
	_m_steam_mat = null
	_spawn_point = null
	_game_state = null
	_sub_node = null
	_player_ref = null


func _resolve_player_comp_idx() -> int:
	if _player_ref == null or not is_instance_valid(_player_ref):
		var tree := get_tree()
		if tree != null:
			var p := tree.get_first_node_in_group("player")
			if p is Node3D:
				_player_ref = p as Node3D
	if _player_ref == null or not is_instance_valid(_player_ref):
		return _active_comp_idx if _active_comp_idx >= 0 else 1
	var lz := to_local(_player_ref.global_position).z
	if lz > 15.5:
		return 0
	elif lz > 4.5:
		return 1
	elif lz > -5.5:
		return 2
	elif lz > -15.5:
		return 3
	return 4


func _apply_compartment_culling(comp_idx: int) -> void:
	if comp_idx == _active_comp_idx:
		return
	var was_in_cic := (_active_comp_idx == 1)
	_active_comp_idx = comp_idx
	# Keep only current compartment + immediate neighbors lit (all shadowless Layer-2 fill lights!)
	for i: int in range(_comp_lights.size()):
		var lt := _comp_lights[i]
		if lt != null and is_instance_valid(lt):
			lt.visible = (absi(i - comp_idx) <= 1)

	# Pause Layer-1 Bow Camera SubViewport immediately when walking out of Comp 2 CIC!
	if comp_idx != 1:
		if _bow_vp != null and is_instance_valid(_bow_vp):
			_bow_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif not was_in_cic and not _live_feed_paused and is_inside_tree():
		_bow_feed_accum = 0.0
		_sync_bow_live_feed(true)


func _process(delta: float) -> void:
	var dt := minf(delta, 0.08)
	_anim_t += dt

	# Compartment Z-based light & SubViewport culling (~8 Hz, 0 allocations)
	_cull_accum += dt
	if _cull_accum >= CULL_SYNC_INTERVAL:
		_cull_accum = 0.0
		_apply_compartment_culling(_resolve_player_comp_idx())

	# Smoothly animate the 4 Watertight Bulkhead Sliding Doors & colliders (with anti-trap safety guard!)
	for i in range(4):
		var target := 1.0 if _door_open[i] else 0.0
		var cur := _door_slide[i]
		if not is_equal_approx(cur, target):
			if not _door_open[i] and cur <= 0.55 and _is_player_in_doorway(i):
				_door_open[i] = true
				_set_door_lamp_state(i, true)
				target = 1.0
			cur = move_toward(cur, target, dt * 2.2)
			_door_slide[i] = cur
			if i < _door_panels.size() and _door_panels[i] != null:
				_door_panels[i].position.x = lerpf(0.0, 1.56, cur)
			if i < _door_colliders.size() and _door_colliders[i] != null:
				_door_colliders[i].disabled = (cur > 0.35)

	# Subtle live REC indicator pulse on Bow Camera bezel (Comp 2 CIC only)
	if _live_dot_mat != null and _active_comp_idx == 1:
		_live_dot_mat.emission_energy_multiplier = 1.55 + absf(sin(_anim_t * 3.4)) * 1.15

	# Subtle organic pulse on active Diesel-Electric switchboard load indicator lamp (Comp 4/3 only)
	if _pulse_amber_mat != null and _active_comp_idx >= 3:
		_pulse_amber_mat.emission_energy_multiplier = 1.85 + sin(_anim_t * 3.1) * 0.45

	# Gentle rising steam wisps above Galley seafood cooking pot (Comp 2/3/4 only, 0 allocations!)
	if _active_comp_idx >= 2:
		for si in range(_steam_puffs.size()):
			var puff := _steam_puffs[si]
			if puff == null:
				continue
			var phase := fposmod(_anim_t * 0.42 + float(si) * 0.333, 1.0)
			var sway_x := sin(_anim_t * 1.9 + float(si) * 2.1) * 0.045
			var sway_z := cos(_anim_t * 1.5 + float(si) * 1.7) * 0.040
			puff.position = _steam_base_pos + Vector3(sway_x, phase * 0.48, sway_z)
			var sc_v := lerpf(0.55, 1.35, phase) * (1.0 - maxf(0.0, phase - 0.72) * 2.6)
			puff.scale = Vector3.ONE * maxf(sc_v, 0.05)

	# Throttled Layer-1 Live Bow Camera SubViewport (8 Hz = 0.125s, ONLY in Comp 2 CIC!)
	if not _live_feed_paused and _active_comp_idx == 1:
		_bow_feed_accum += dt
		if _bow_feed_init_frames < 3 or _bow_feed_accum >= BOW_FEED_INTERVAL:
			_bow_feed_accum = 0.0
			if _bow_feed_init_frames < 3:
				_bow_feed_init_frames += 1
			_sync_bow_live_feed(false)

		_bow_hud_accum += dt
		if _bow_hud_accum >= 0.45:
			_bow_hud_accum = 0.0
			_sync_bow_hud_telemetry(false)

	# Throttled CPU PPI Sonar Display (5 Hz, Comp 1/2/3 only)
	if not _live_feed_paused and _active_comp_idx <= 2:
		_redraw_accum += dt
		if _redraw_accum >= SCREEN_REDRAW_INTERVAL:
			_redraw_accum = 0.0
			_update_cic_screen()


func get_building_id() -> String:
	return _building_id


func get_building_name() -> String:
	return _building_name


func configure_variant(building_id: String) -> void:
	if not building_id.is_empty():
		_building_id = building_id


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null:
		return _spawn_point.transform
	return Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.08, 6.10))


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	_sync_exit_hatch_prompt()
	_sync_bow_cam_prompt()
	return _interactables


func _get_live_submarine() -> Node:
	if _sub_node != null and is_instance_valid(_sub_node):
		return _sub_node
	var tree := get_tree()
	if tree != null:
		var g_sub := tree.get_first_node_in_group("ssn189_submarine")
		if g_sub != null and is_instance_valid(g_sub):
			_sub_node = g_sub
			return _sub_node
		for v in tree.get_nodes_in_group("interactable_vehicles"):
			if v != null and is_instance_valid(v) and v is SSN189Submarine:
				_sub_node = v
				return _sub_node
	return null


func _get_live_sub_hull_xf() -> Transform3D:
	var sub := _get_live_submarine()
	if sub != null and is_instance_valid(sub) and sub is Node3D:
		var hull_n := sub.get_node_or_null("SubmarineHullRoot") as Node3D
		if hull_n != null and is_instance_valid(hull_n):
			return hull_n.global_transform
		return (sub as Node3D).global_transform
	return Transform3D(Basis(Vector3.UP, PI), Vector3(BERTH_FALLBACK_XZ.x, 0.0, BERTH_FALLBACK_XZ.y))


func _get_sub_depth_m() -> float:
	var sub := _get_live_submarine()
	if sub != null:
		return maxf(0.0, float(sub.get("_current_depth")))
	if _game_state != null:
		return maxf(0.0, float(_game_state.get("sub_depth")))
	return 0.0


func _get_sub_speed_kmh() -> float:
	var sub := _get_live_submarine()
	if sub != null:
		return absf(float(sub.get("_speed_mps"))) * GameState.MPS_TO_KMH
	if _game_state != null:
		return absf(float(_game_state.get("sub_speed"))) * GameState.MPS_TO_KMH
	return 0.0


func _get_sub_heading_deg() -> int:
	var sub := _get_live_submarine()
	if sub != null and sub is Node3D:
		var fwd := -(sub as Node3D).global_transform.basis.z
		return int(round(fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0))) % 360
	return 180


func _is_sub_moored_at_pier() -> bool:
	var sub := _get_live_submarine()
	if sub != null:
		if sub.has_method("is_near_berth_surface"):
			return bool(sub.call("is_near_berth_surface", 28.0, 1.5, 0.8))
		if sub.has_method("is_moored_at_berth") and bool(sub.call("is_moored_at_berth")):
			return true
		var sub3 := sub as Node3D
		var d_berth := Vector2(sub3.global_position.x - SSN189Submarine.BERTH_POS.x, sub3.global_position.z - SSN189Submarine.BERTH_POS.z).length()
		return d_berth < 28.0 and float(sub.get("_current_depth")) < 1.5 and absf(float(sub.get("_speed_mps"))) < 0.8
	if _game_state != null:
		var sp: Variant = _game_state.get("sub_pos")
		var sd := float(_game_state.get("sub_depth"))
		var spd := absf(float(_game_state.get("sub_speed")))
		if sp is Vector2:
			return (sp as Vector2).distance_to(BERTH_FALLBACK_XZ) < 28.0 and sd < 1.5 and spd < 0.8
	return true


func _sync_bow_live_feed(force_hud: bool) -> void:
	if _live_feed_paused or not is_inside_tree():
		return
	if _bow_vp == null or _bow_cam == null:
		return
	if not is_instance_valid(_bow_vp) or not is_instance_valid(_bow_cam):
		return

	var sub_xf := _get_live_sub_hull_xf()
	var cam_pos: Vector3
	var cam_tgt: Vector3
	match _bow_cam_mode:
		1:
			# Periscope vantage atop sail (-13.85 local Z, +11.40 local Y clears optical hood) looking straight forward (-Z bow)
			cam_pos = sub_xf * Vector3(0.0, 11.40, -13.85)
			cam_tgt = sub_xf * Vector3(0.0, 7.60, -155.0)
		2:
			# Stern aft observation camera (+33.90 local Z, +4.95 local Y clears towed-sonar pod <= 4.44m & upper rudder) looking astern (+Z)
			cam_pos = sub_xf * Vector3(0.0, 4.95, 33.90)
			cam_tgt = sub_xf * Vector3(0.0, 2.20, 135.0)
		_:
			# Default Bow Camera atop bow sonar dome (-31.5 local Z, +3.18 local Y clears bow deck skin 2.57m + near 0.5m)
			cam_pos = sub_xf * Vector3(0.0, 3.18, -31.5)
			cam_tgt = sub_xf * Vector3(0.0, 1.65, -135.0)

	_bow_cam.cull_mask = 1
	if cam_pos.distance_squared_to(cam_tgt) > 0.1:
		_bow_cam.global_transform = Transform3D(Basis.IDENTITY, cam_pos).looking_at(cam_tgt, Vector3.UP)
	_bow_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if force_hud:
		_sync_bow_hud_telemetry(true)


func _sync_bow_hud_telemetry(force: bool) -> void:
	if _bow_hud_label == null or not is_instance_valid(_bow_hud_label):
		return
	var dep := _get_sub_depth_m()
	var spd := _get_sub_speed_kmh()
	var hdg := _get_sub_heading_deg()
	var d10 := int(round(dep * 10.0))
	var s10 := int(round(spd * 10.0))
	if not force and _bow_cam_mode == _last_hud_mode and d10 == _last_hud_depth_10 and s10 == _last_hud_spd_10 and hdg == _last_hud_hdg:
		return
	_last_hud_mode = _bow_cam_mode
	_last_hud_depth_10 = d10
	_last_hud_spd_10 = s10
	_last_hud_hdg = hdg
	var mode_tag: String = BOW_CAM_SHORT_LABELS[clampi(_bow_cam_mode, 0, BOW_CAM_SHORT_LABELS.size() - 1)]
	_bow_hud_label.text = "[LIVE] %s · SÂU %.1fm · %.1f km/h · HDG %03d° · [E] ĐỔI GÓC" % [
		mode_tag, dep, spd, hdg
	]


func _sync_bow_cam_prompt() -> void:
	var mode_tag: String = BOW_CAM_SHORT_LABELS[clampi(_bow_cam_mode, 0, BOW_CAM_SHORT_LABELS.size() - 1)]
	for i in range(_interactables.size()):
		var entry: Dictionary = _interactables[i]
		if str(entry.get("id", "")) == "cycle_sub_bow_cam":
			entry["prompt"] = "[E] Đổi Góc Camera Quan Sát (%s · Mũi / Tiềm Vọng / Đuôi)" % mode_tag
			break


func _sync_exit_hatch_prompt() -> void:
	for i in range(_interactables.size()):
		var entry: Dictionary = _interactables[i]
		if str(entry.get("id", "")) == "exit_to_island":
			if _is_sub_moored_at_pier():
				entry["prompt"] = "[E] Lên Tháp Chỉ Huy & Boong Tàu Kilo 636"
			else:
				var dep := _get_sub_depth_m()
				if dep >= 1.5:
					entry["prompt"] = "[E] Ra Góc Nhìn Ngoài Lái Kilo 636 (Đang lặn -%.0fm)" % dep
				else:
					entry["prompt"] = "[E] Ra Góc Nhìn Ngoài Lái Kilo 636 (Đang ngoài khơi)"
			break


func _is_player_in_doorway(door_idx: int) -> bool:
	var tree := get_tree()
	if tree == null or door_idx < 0 or door_idx >= BULKHEAD_Z.size():
		return false
	var players := tree.get_nodes_in_group("player")
	for node in players:
		if node is Node3D:
			var p_local := to_local((node as Node3D).global_position)
			if absf(p_local.z - BULKHEAD_Z[door_idx]) < 0.75:
				return true
	return false


func _set_door_lamp_state(idx: int, is_open: bool) -> void:
	if idx < _door_lamp_mats.size() and _door_lamp_mats[idx] != null:
		if is_open:
			_door_lamp_mats[idx].albedo_color = Color(0.18, 0.92, 0.44)
			_door_lamp_mats[idx].emission = Color(0.16, 1.0, 0.44)
		else:
			_door_lamp_mats[idx].albedo_color = Color(0.94, 0.22, 0.16)
			_door_lamp_mats[idx].emission = Color(1.0, 0.22, 0.14)


func trigger_room_interact(action_id: String) -> Dictionary:
	if action_id.begins_with("watertight_door_"):
		var num := int(action_id.trim_prefix("watertight_door_"))
		var idx := num - 1
		if idx >= 0 and idx < 4:
			if _door_open[idx] and _is_player_in_doorway(idx):
				return {
					"toast": "Hãy bước qua ngưỡng cửa kín nước trước khi đóng!",
					"modal": "",
					"stamina_delta": 0.0,
					"buff_name": "",
					"portal_target": "",
				}
			_door_open[idx] = not _door_open[idx]
			_set_door_lamp_state(idx, _door_open[idx])
			var state_vi := "MỞ" if _door_open[idx] else "ĐÓNG KÍN NƯỚC"
			return {
				"toast": "Cửa Kín Nước #%d (%s): Đã %s!" % [num, BULKHEAD_LABELS[idx], state_vi],
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}

	match action_id:
		"cycle_sub_bow_cam":
			var mode_label := cycle_bow_cam_mode()
			return {
				"toast": "[CIC KILO 636] Đã chuyển màn hình quan sát trực tiếp sang: %s!" % mode_label,
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"exit_to_island":
			if not _is_sub_moored_at_pier():
				var dep := _get_sub_depth_m()
				var state_str := ("đang lặn -%.0fm" % dep) if dep >= 1.5 else "đang hành trình ngoài khơi"
				return {
					"toast": "[HẠM ĐỘI] Quay lại góc nhìn ngoài điều khiển Kilo 636 · HQ-182 (%s)!" % state_str,
					"modal": "",
					"stamina_delta": 0.0,
					"buff_name": "",
					"portal_target": "pilot_kilo_636",
				}
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "exit_to_island",
			}
		"pilot_kilo_636":
			return {
				"toast": "[HẠM ĐỘI] Thủ Trưởng lên cầu chỉ huy trực tiếp cầm lái Tàu Ngầm Kilo 636 · HQ-182 Hà Nội ra khơi!",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "pilot_kilo_636",
			}
		"cic_status":
			return {
				"toast": "CIC Kilo 636 · HQ-182 Hà Nội: 6 ống 533mm & Klub-S sẵn sàng · Camera Mũi Trực Tiếp & Sonar MGK-400EM hoạt động tốt · Giàn ắc quy 98.4%!",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"sleep_bed":
			return {
				"toast": "Chọn khung giờ nghỉ ngơi tại Khoang Thuyền Trưởng Kilo 636 HQ-182...",
				"modal": "sleep_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"wardrobe_4_outfits":
			return {
				"toast": "Mở Tủ 4 Trang Phục Sĩ Quan Lữ Đoàn Tàu Ngầm 189...",
				"modal": "outfit_picker",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"cook_meal":
			return {
				"toast": "Thưởng thức nồi hải sản nóng hổi tại Bếp Tàu Ngầm Kilo 636 HQ-182! (+40 Thể lực)",
				"modal": "",
				"stamina_delta": 40.0,
				"buff_name": "Bữa ăn Thủy thủ Kilo 636 (+10% Thể lực)",
				"portal_target": "",
			}
		"reactor_check":
			return {
				"toast": "Tổ hợp 2 Máy Phát Diesel-Điện 30DG & Giàn Ắc Quy Kilo 636: Sạc đầy 98.4% · Áp suất dầu 4.8 bar · Tủ điện cao thế vận hành êm tuyệt đối!",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		_:
			return {
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}


func _init_materials() -> void:
	# Wave-1 Matte PBR Submarine Materials (ZERO plastic glare!)
	_m_deck_grating = StandardMaterial3D.new()
	_m_deck_grating.albedo_color = Color(0.76, 0.80, 0.84)
	_m_deck_grating.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_steel_grating.png")
	_m_deck_grating.metallic = 0.28
	_m_deck_grating.roughness = 0.64
	_m_deck_grating.metallic_specular = 0.24
	_m_deck_grating.uv1_triplanar = true
	_m_deck_grating.uv1_scale = Vector3(0.85, 0.85, 0.85)
	_m_deck_grating.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var steel_nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if steel_nrm != null:
		_m_deck_grating.normal_enabled = true
		_m_deck_grating.normal_texture = steel_nrm
		_m_deck_grating.normal_scale = 0.42

	_m_battery_hatch = StandardMaterial3D.new()
	_m_battery_hatch.albedo_color = Color(0.30, 0.34, 0.39)
	_m_battery_hatch.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_steel_grating.png")
	_m_battery_hatch.metallic = 0.30
	_m_battery_hatch.roughness = 0.70
	_m_battery_hatch.metallic_specular = 0.22
	_m_battery_hatch.uv1_triplanar = true
	_m_battery_hatch.uv1_scale = Vector3(1.15, 1.15, 1.15)
	_m_battery_hatch.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Dark grey acoustic steel pressure-hull cladding & structural hull ribs
	_m_hull_cladding = _make_painted_steel_mat(Color(0.30, 0.36, 0.41), 0.84, 0.14, 0.48, 0.18)
	_m_hull_wall = _make_painted_steel_mat(Color(0.46, 0.54, 0.59), 0.82, 0.12, 0.42, 0.18)
	_m_hull_rib = _make_painted_steel_mat(Color(0.24, 0.29, 0.34), 0.82, 0.18, 0.46, 0.18)
	_m_bulkhead = _make_painted_steel_mat(Color(0.40, 0.47, 0.53), 0.82, 0.15, 0.44, 0.18)
	_m_door_panel = _make_painted_steel_mat(Color(0.45, 0.53, 0.59), 0.78, 0.18, 0.42, 0.20)
	_m_console_dark = _make_painted_steel_mat(Color(0.18, 0.22, 0.27), 0.76, 0.22, 0.36, 0.22)
	_m_breech_steel = _make_painted_steel_mat(Color(0.40, 0.54, 0.68), 0.68, 0.22, 0.44, 0.24)
	_m_torpedo_green = _make_painted_steel_mat(Color(0.28, 0.58, 0.34), 0.68, 0.16, 0.36, 0.24)

	_m_klub_slate = _make_painted_steel_mat(Color(0.44, 0.49, 0.55), 0.66, 0.22, 0.38, 0.24)
	_m_klub_red = StandardMaterial3D.new()
	_m_klub_red.albedo_color = Color(0.76, 0.18, 0.16)
	_m_klub_red.roughness = 0.68
	_m_klub_red.metallic = 0.12
	_m_klub_red.metallic_specular = 0.22

	_m_klub_white = StandardMaterial3D.new()
	_m_klub_white.albedo_color = Color(0.88, 0.89, 0.87)
	_m_klub_white.roughness = 0.74
	_m_klub_white.metallic_specular = 0.20

	_m_diesel_green = _make_painted_steel_mat(Color(0.24, 0.56, 0.38), 0.68, 0.18, 0.42, 0.24)
	_m_engine_iron = _make_painted_steel_mat(Color(0.26, 0.29, 0.33), 0.72, 0.30, 0.46, 0.26)
	_m_switchboard_grey = _make_painted_steel_mat(Color(0.38, 0.44, 0.50), 0.68, 0.20, 0.38, 0.24)

	_m_brass = WorldBuilderUtils.get_mat("gold")
	_m_stainless = WorldBuilderUtils.get_mat("stainless")
	_m_wood_light = InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.84, 0.70, 0.52), Vector3(0.55, 0.55, 0.55), 0.52, 0.68)
	_m_bed_white = InteriorVisualUtils.make_fabric_mat(Color(0.92, 0.93, 0.94), 0.90)
	_m_bed_navy = InteriorVisualUtils.make_fabric_mat(Color(0.11, 0.22, 0.38), 0.88)
	_m_vinyl_navy = InteriorVisualUtils.make_fabric_mat(Color(0.14, 0.24, 0.36), 0.76)
	_m_crimson_velvet = InteriorVisualUtils.make_fabric_mat(Color(0.68, 0.10, 0.12), 0.90)
	_m_hazard_yellow = WorldBuilderUtils.get_mat("yellow_paint")

	# Color-coded pressurized piping: Blue (ballast/seawater), Yellow (high-pressure air), Red (hydraulic/fire), Green (coolant)
	_m_pipe_yellow = _make_pipe_mat(Color(0.86, 0.68, 0.16))
	_m_pipe_red = _make_pipe_mat(Color(0.78, 0.16, 0.14))
	_m_pipe_blue = _make_pipe_mat(Color(0.16, 0.46, 0.78))
	_m_pipe_green = _make_pipe_mat(Color(0.18, 0.56, 0.32))

	_m_gauge_glow = InteriorVisualUtils.make_emissive_mat(Color(0.90, 0.96, 0.90), Color(0.70, 0.92, 0.80), 1.35)
	_m_cyan_glow = InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.88, 1.0), Color(0.18, 0.82, 1.0), 1.85)
	_m_lamp_green = InteriorVisualUtils.make_emissive_mat(Color(0.14, 0.88, 0.38), Color(0.16, 1.0, 0.44), 2.10)
	_m_lamp_amber = InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.66, 0.12), Color(1.0, 0.68, 0.14), 2.05)
	_m_lamp_red = InteriorVisualUtils.make_emissive_mat(Color(0.90, 0.18, 0.14), Color(1.0, 0.20, 0.14), 2.15)
	_pulse_amber_mat = InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.70, 0.16), Color(1.0, 0.72, 0.16), 2.0)
	_live_dot_mat = InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.22, 0.18), Color(1.0, 0.24, 0.16), 2.2)

	_m_glass_shield = StandardMaterial3D.new()
	_m_glass_shield.albedo_color = Color(0.52, 0.78, 0.86, 0.20)
	_m_glass_shield.roughness = 0.12
	_m_glass_shield.metallic = 0.14
	_m_glass_shield.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	_m_tube_lamp = InteriorVisualUtils.make_emissive_mat(Color(0.92, 0.97, 1.0), Color(0.84, 0.94, 1.0), 2.10)
	_m_cabin_lamp = InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.94, 0.82), Color(1.0, 0.86, 0.58), 2.00)
	_m_engine_lamp = InteriorVisualUtils.make_emissive_mat(Color(0.98, 0.95, 0.86), Color(0.96, 0.90, 0.72), 2.10)

	var map_tex := WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")
	_m_chart_top = StandardMaterial3D.new()
	_m_chart_top.albedo_color = Color(0.92, 0.95, 0.94)
	_m_chart_top.albedo_texture = map_tex
	_m_chart_top.roughness = 0.54
	_m_chart_top.metallic_specular = 0.22
	_m_chart_top.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if map_tex != null:
		_m_chart_top.emission_enabled = true
		_m_chart_top.emission_texture = map_tex
		_m_chart_top.emission_energy_multiplier = 0.48

	_m_steam_mat = StandardMaterial3D.new()
	_m_steam_mat.albedo_color = Color(0.96, 0.97, 0.98, 0.24)
	_m_steam_mat.roughness = 1.0
	_m_steam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_m_steam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _make_painted_steel_mat(col: Color, rough: float, metal: float, nrm_scale: float = 0.40, spec: float = 0.22) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = spec
	var nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = nrm_scale
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.58, 0.58, 0.58)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _make_pipe_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.56
	m.metallic = 0.30
	m.metallic_specular = 0.26
	return m


func _add_invisible_collider(parent: Node3D, pos: Vector3, sz: Vector3, node_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = sz
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)
	return body


func _add_handwheel_valve(parent: Node3D, pos: Vector3, rot_euler: Vector3 = Vector3.ZERO, wheel_r: float = 0.11, rim_mat: Material = null) -> void:
	var mat_use: Material = rim_mat if rim_mat != null else _m_pipe_red
	var v := Node3D.new()
	v.position = pos
	v.rotation = rot_euler
	parent.add_child(v)
	InteriorVisualUtils.add_cyl(v, Vector3(0.0, 0.0, -0.04), 0.018, 0.024, 0.09, _m_brass, false, false, 8).rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(v, Vector3(0.0, 0.0, 0.008), 0.024, 0.024, 0.026, _m_brass, false, false, 8).rotation.x = PI * 0.5
	var seg_len := wheel_r * 0.80
	var tube_t := clampf(wheel_r * 0.21, 0.018, 0.028)
	for si in range(8):
		var a := float(si) * (TAU / 8.0)
		var seg := InteriorVisualUtils.add_box(v, Vector3(cos(a) * wheel_r, sin(a) * wheel_r, 0.0), Vector3(tube_t, seg_len, tube_t), mat_use, false, false)
		seg.rotation.z = a
	InteriorVisualUtils.add_box(v, Vector3.ZERO, Vector3(wheel_r * 1.85, tube_t * 0.85, tube_t * 0.80), mat_use, false, false)
	InteriorVisualUtils.add_box(v, Vector3.ZERO, Vector3(tube_t * 0.85, wheel_r * 1.85, tube_t * 0.80), mat_use, false, false)


func _add_pressure_gauge(parent: Node3D, pos: Vector3, rot_y: float, radius: float = 0.095, needle_angle: float = -0.58) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot_y
	parent.add_child(g)
	InteriorVisualUtils.add_cyl(g, Vector3(0.0, 0.0, 0.02), radius, radius * 1.05, 0.04, _m_brass, false, false, 12).rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(g, Vector3(0.0, 0.0, 0.042), radius * 0.82, radius * 0.82, 0.012, _m_gauge_glow, false, false, 12).rotation.x = PI * 0.5
	var needle := InteriorVisualUtils.add_box(g, Vector3(0.012, 0.012, 0.052), Vector3(0.011, radius * 0.72, 0.008), _m_pipe_red, false, false)
	needle.rotation.z = needle_angle


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float, seat_height: float = 0.0) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	add_child(m)
	_activity_slots.append({
		"name": slot_name,
		"activity": activity,
		"marker": m,
		"transform": m.transform,
		"seat_height": seat_height,
	})


func _register_interactable(action_id: String, prompt: String, pos: Vector3, radius: float) -> Node3D:
	var anchor := Marker3D.new()
	anchor.name = "Interact_" + action_id
	anchor.position = pos
	add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})
	return anchor


func _setup_camera_environment_and_lights() -> void:
	# ZERO WorldEnvironment node! Expose clean Camera3D Environment so Layer 1 ocean/sky stays alive for Bow Cam!
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.065, 0.095)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.76, 0.84, 0.92)
	env.ambient_light_energy = 0.52
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.0
	env.glow_enabled = false
	env.glow_normalized = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 1.08
	_camera_env = env

	# 5 shadowless Layer-2 OmniLight3Ds (1 per compartment, light_cull_mask = 2, shadow_enabled = false, Z-culled!)
	_comp_lights.clear()
	var specs: Array[Array] = [
		# Comp 0 (Bow Torpedo Room, z in [+15.5, +25.2]): Crisp naval steel light
		[Vector3(0.0, 2.66, 20.45), Color(0.88, 0.95, 1.0), 2.15, 10.8, 1.14],
		# Comp 1 (CIC Central Command, z in [+4.5, +15.5]): Crisp tactical cyan-white bridge light
		[Vector3(0.0, 2.66, 10.10), Color(0.84, 0.94, 1.0), 2.25, 11.2, 1.12],
		# Comp 2 (Officers' Quarters & Wardroom, z in [-5.5, +4.5]): Warm refined birch cabin light
		[Vector3(0.0, 2.66, -0.45), Color(1.0, 0.92, 0.78), 2.05, 10.2, 1.18],
		# Comp 3 (Submarine Galley, z in [-15.5, -5.5]): Bright warm stainless galley light
		[Vector3(0.0, 2.66, -10.50), Color(1.0, 0.95, 0.86), 2.15, 10.0, 1.18],
		# Comp 4 (Diesel-Electric Engine & Battery Bay, z in [-26.4, -15.5]): Warm industrial engine room light
		[Vector3(0.0, 2.66, -21.00), Color(0.98, 0.93, 0.82), 2.40, 11.6, 1.12],
	]
	for sp: Array in specs:
		var lt := InteriorVisualUtils.add_fill_omni_light(
			self,
			sp[0] as Vector3,
			sp[1] as Color,
			float(sp[2]),
			float(sp[3]),
			float(sp[4])
		)
		lt.light_cull_mask = 2
		lt.shadow_enabled = false
		_comp_lights.append(lt)


func _build_curved_pressure_hull_shell() -> void:
	var shell := Node3D.new()
	shell.name = "PressureHullShell"
	add_child(shell)

	var total_len := Z_BOW - Z_STERN # 51.6m
	var mid_z := (Z_BOW + Z_STERN) * 0.5
	var wt := 0.28

	# 1. Sealed Non-Slip Perforated Steel Grating Deck Floor strictly at Y = 0.0
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, mid_z), Vector3(5.20, 0.40, total_len + wt * 2.0), _m_deck_grating, true, false, "SubDeckFloor")
	# Subtle center walkway safety border stripes
	InteriorVisualUtils.add_box(shell, Vector3(-0.62, 0.006, mid_z), Vector3(0.042, 0.010, total_len - 1.2), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 0.62, 0.006, mid_z), Vector3(0.042, 0.010, total_len - 1.2), _m_hazard_yellow, false, false)

	# 2. Airtight Invisible Physics Shell Colliders (Port/Starboard/Ceiling/Bow/Stern -> 0 visual boxes, 0 leaks!)
	_add_invisible_collider(shell, Vector3(-2.52, HULL_H * 0.5, mid_z), Vector3(0.32, HULL_H + 0.4, total_len + 0.8), "HullColPort")
	_add_invisible_collider(shell, Vector3( 2.52, HULL_H * 0.5, mid_z), Vector3(0.32, HULL_H + 0.4, total_len + 0.8), "HullColStbd")
	_add_invisible_collider(shell, Vector3( 0.00, HULL_H + 0.16, mid_z), Vector3(5.20, 0.32, total_len + 0.8), "HullColCeiling")
	# Bow & Stern curved-end pressure bulkheads (visible + solid!)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, HULL_H * 0.5, Z_BOW + wt * 0.5), Vector3(5.20, HULL_H + 0.30, wt), _m_bulkhead, true, false, "HullBow")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, HULL_H * 0.5, Z_STERN - wt * 0.5), Vector3(5.20, HULL_H + 0.30, wt), _m_bulkhead, true, false, "HullStern")

	# 3. Curved 12-Segment Cylindrical Pressure Hull Acoustic Cladding (6 Port + 6 Starboard + Crown Vault!)
	var panel_t := 0.14
	for side_x: float in [-1.0, 1.0]:
		for si in range(HULL_HALF_PROFILE.size() - 1):
			var p0_raw: Vector2 = HULL_HALF_PROFILE[si]
			var p1_raw: Vector2 = HULL_HALF_PROFILE[si + 1]
			var p0 := Vector2(side_x * p0_raw.x, p0_raw.y)
			var p1 := Vector2(side_x * p1_raw.x, p1_raw.y)
			var seg := p1 - p0
			var slen := seg.length()
			var t_dir := seg / maxf(slen, 0.001)
			var n_out := Vector2(t_dir.y, -t_dir.x) if side_x > 0.0 else Vector2(-t_dir.y, t_dir.x)
			var mid_xy := (p0 + p1) * 0.5 + n_out * (panel_t * 0.5)
			var ang := atan2(seg.y, seg.x)
			var seg_mat: Material = _m_hull_cladding if si <= 3 else _m_hull_rib
			var plank := InteriorVisualUtils.add_box(
				shell,
				Vector3(mid_xy.x, mid_xy.y, mid_z),
				Vector3(slen + 0.06, panel_t, total_len + 0.20),
				seg_mat,
				false,
				false
			)
			plank.rotation.z = ang

	# Vaulted Steel Ceiling Crown Strip connecting (-0.76, 3.06) to (+0.76, 3.06)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 3.13, mid_z), Vector3(1.66, 0.14, total_len + 0.20), _m_hull_rib, false, false, "HullVaultCrown")

	# 4. Arched Structural Cylindrical Steel Hull Ribs every 2.4m (tracing all 12 curved hull segments + crown!)
	var rib_z := Z_STERN + 1.35
	var rib_depth := 0.11
	var rib_w := 0.14
	var lamp_idx := 0
	while rib_z < Z_BOW - 0.75:
		var near_bh := false
		for bz: float in BULKHEAD_Z:
			if absf(rib_z - bz) < 0.80:
				near_bh = true
				break
		if not near_bh:
			var in_wood_cabin := (rib_z >= -4.8 and rib_z <= 3.8)
			for side_x: float in [-1.0, 1.0]:
				for si in range(HULL_HALF_PROFILE.size() - 1):
					# Keep arched upper ribs (si >= 3) visible everywhere; skip lower wall ribs behind Comp 3 wood paneling!
					if in_wood_cabin and si < 3:
						continue
					var p0_raw: Vector2 = HULL_HALF_PROFILE[si]
					var p1_raw: Vector2 = HULL_HALF_PROFILE[si + 1]
					var p0 := Vector2(side_x * p0_raw.x, p0_raw.y)
					var p1 := Vector2(side_x * p1_raw.x, p1_raw.y)
					var seg := p1 - p0
					var slen := seg.length()
					var t_dir := seg / maxf(slen, 0.001)
					var n_out := Vector2(t_dir.y, -t_dir.x) if side_x > 0.0 else Vector2(-t_dir.y, t_dir.x)
					var mid_xy := (p0 + p1) * 0.5 - n_out * (rib_depth * 0.5)
					var rib_mi := InteriorVisualUtils.add_box(
						shell,
						Vector3(mid_xy.x, mid_xy.y, rib_z),
						Vector3(slen + 0.04, rib_depth, rib_w),
						_m_hull_rib,
						false,
						false
					)
					rib_mi.rotation.z = atan2(seg.y, seg.x)
			# Crown transverse arch beam
			InteriorVisualUtils.add_box(shell, Vector3(0.0, 3.01, rib_z), Vector3(1.56, rib_depth, rib_w), _m_hull_rib, false, false)

			# Overhead Emissive Compartment Tube Light Fixtures tucked neatly in the vaulted crown
			if lamp_idx % 2 == 0 and absf((rib_z + 1.15) - 12.75) > 1.25:
				var lamp_m: Material = _m_engine_lamp if rib_z < -15.5 else (_m_cabin_lamp if (rib_z > -15.5 and rib_z < 4.5) else _m_tube_lamp)
				InteriorVisualUtils.add_box(shell, Vector3(0.0, 2.99, rib_z + 1.15), Vector3(0.24, 0.04, 1.18), _m_hull_rib, false, false)
				InteriorVisualUtils.add_box(shell, Vector3(0.0, 2.955, rib_z + 1.15), Vector3(0.15, 0.042, 1.10), lamp_m, false, false)
			lamp_idx += 1
		rib_z += 2.40

	# 5. Color-Coded Pressurized Air / Hydraulic / Ballast / Coolant Pipes hugging curved upper hull walls!
	for side_x: float in [-1.0, 1.0]:
		# Upper curved haunch pipe runs (Blue ballast, Yellow HP air, Red hydraulic, Green coolant)
		InteriorVisualUtils.add_cyl(shell, Vector3(side_x * 2.12, 2.10, mid_z), 0.044, 0.044, total_len - 0.6, _m_pipe_blue if side_x < 0.0 else _m_pipe_green, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(shell, Vector3(side_x * 1.94, 2.34, mid_z), 0.042, 0.042, total_len - 0.6, _m_pipe_yellow if side_x < 0.0 else _m_pipe_blue, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(shell, Vector3(side_x * 1.70, 2.56, mid_z), 0.036, 0.036, total_len - 0.6, _m_pipe_red if side_x < 0.0 else _m_pipe_yellow, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(shell, Vector3(side_x * 1.38, 2.76, mid_z), 0.032, 0.032, total_len - 0.6, _m_pipe_green if side_x < 0.0 else _m_pipe_red, false, false, 8).rotation.x = PI * 0.5

	# 6. Round Rotary Handwheel Valve Manifolds & Backlit Pressure Gauges along curved technical hull walls
	var valve_specs: Array[Array] = [
		[ 21.8, -1.0, _m_pipe_red],
		[ 17.6,  1.0, _m_pipe_yellow],
		[ 13.4, -1.0, _m_pipe_blue],
		[  8.8, -1.0, _m_pipe_yellow],
		[  9.2,  1.0, _m_pipe_blue],
		[ -7.6,  1.0, _m_pipe_blue],
		[-13.4, -1.0, _m_pipe_red],
		[-17.6, -1.0, _m_pipe_yellow],
		[-22.2,  1.0, _m_pipe_red],
	]
	for vs: Array in valve_specs:
		var vz: float = float(vs[0])
		var side_x: float = float(vs[1])
		var wheel_m: Material = vs[2] as Material
		var wx := side_x * 2.30
		InteriorVisualUtils.add_cyl(shell, Vector3(wx, 1.48, vz), 0.032, 0.032, 1.68, wheel_m, false, false, 8)
		_add_handwheel_valve(shell, Vector3(wx - side_x * 0.08, 1.38, vz), Vector3(0.0, -side_x * PI * 0.5, 0.0), 0.115, wheel_m)
		_add_pressure_gauge(shell, Vector3(wx - side_x * 0.02, 1.76, vz + 0.30), -side_x * PI * 0.5, 0.082, -0.45 * side_x)


func _build_four_watertight_bulkhead_doors() -> void:
	# 4 Solid Cylindrical-Fit Watertight Bulkheads at z = +15.5, +4.5, -5.5, -15.5
	# Signature Russian Kilo oval-corner bulkhead doorframes with mechanical dogging latches!
	var doors_root := Node3D.new()
	doors_root.name = "WatertightBulkheadDoors"
	add_child(doors_root)

	for i in range(4):
		var bz: float = BULKHEAD_Z[i]
		var bh := Node3D.new()
		bh.name = "WatertightBulkhead_%d" % (i + 1)
		bh.position = Vector3(0.0, 0.0, bz)
		doors_root.add_child(bh)

		# Solid Bulkhead Steel Plates spanning full curved hull cross-section (z in [-0.12, +0.12])
		InteriorVisualUtils.add_box(bh, Vector3(-1.66, HULL_H * 0.5, 0.0), Vector3(1.80, HULL_H, 0.24), _m_bulkhead, true, false)
		InteriorVisualUtils.add_box(bh, Vector3( 1.66, HULL_H * 0.5, 0.0), Vector3(1.80, HULL_H, 0.24), _m_bulkhead, true, false)
		InteriorVisualUtils.add_box(bh, Vector3( 0.00, 2.63, 0.0), Vector3(1.66, 0.94, 0.24), _m_bulkhead, true, false)

		# Recessed Pocket Shroud on Starboard (+X) face at z = +0.265 covering open door panel cleanly
		InteriorVisualUtils.add_box(bh, Vector3(1.58, 1.12, 0.265), Vector3(1.52, 2.20, 0.045), _m_hull_rib, true, false)
		# Upper & Lower Steel Sliding Door Guide Track Rails at z = +0.185
		InteriorVisualUtils.add_box(bh, Vector3(0.76, 2.23, 0.185), Vector3(3.12, 0.08, 0.14), _m_hull_rib, false, false)
		InteriorVisualUtils.add_box(bh, Vector3(0.76, 0.012, 0.185), Vector3(3.12, 0.024, 0.12), _m_hull_rib, false, false)

		# Signature Russian Kilo Oval-Corner Watertight Doorframe Coaming + Safety Yellow Trim (flush floor -> 0 snag!)
		InteriorVisualUtils.add_box(bh, Vector3(-0.79, 1.06, 0.0), Vector3(0.09, 2.12, 0.30), _m_hull_rib, false, false)
		InteriorVisualUtils.add_box(bh, Vector3( 0.79, 1.06, 0.0), Vector3(0.09, 2.12, 0.30), _m_hull_rib, false, false)
		InteriorVisualUtils.add_box(bh, Vector3( 0.00, 2.18, 0.0), Vector3(1.64, 0.09, 0.30), _m_hull_rib, false, false)
		InteriorVisualUtils.add_box(bh, Vector3(-0.84, 1.06, 0.0), Vector3(0.04, 2.12, 0.27), _m_hazard_yellow, false, false)
		InteriorVisualUtils.add_box(bh, Vector3( 0.84, 1.06, 0.0), Vector3(0.04, 2.12, 0.27), _m_hazard_yellow, false, false)
		InteriorVisualUtils.add_box(bh, Vector3( 0.00, 2.23, 0.0), Vector3(1.72, 0.04, 0.27), _m_hazard_yellow, false, false)

		# Oval-corner upper 45-deg rounded gussets (visual only, clears 1.76m player headroom cleanly!)
		for side_c: float in [-1.0, 1.0]:
			var gus_top := InteriorVisualUtils.add_box(bh, Vector3(side_c * 0.65, 2.04, 0.0), Vector3(0.32, 0.09, 0.29), _m_hull_rib, false, false)
			gus_top.rotation.z = -side_c * (PI * 0.25)
			var gus_ylw := InteriorVisualUtils.add_box(bh, Vector3(side_c * 0.68, 2.07, 0.0), Vector3(0.32, 0.035, 0.30), _m_hazard_yellow, false, false)
			gus_ylw.rotation.z = -side_c * (PI * 0.25)
			# Mechanical steel dogging latch dogs (2 per side on both faces of bulkhead coaming!)
			for dog_y: float in [0.68, 1.48]:
				for face_z: float in [-0.155, 0.155]:
					InteriorVisualUtils.add_box(bh, Vector3(side_c * 0.81, dog_y, face_z), Vector3(0.07, 0.08, 0.05), _m_brass, false, false)
					var lever := InteriorVisualUtils.add_box(bh, Vector3(side_c * 0.88, dog_y + 0.06, face_z), Vector3(0.16, 0.028, 0.028), _m_pipe_red, false, false)
					lever.rotation.z = side_c * 0.42

		# Backlit Pressure Gauges & compartment bulkhead pressure valves beside each doorway
		_add_pressure_gauge(bh, Vector3(-1.14, 1.68,  0.13), 0.0)
		_add_pressure_gauge(bh, Vector3(-1.14, 1.68, -0.13), PI)

		# Open/Closed Dynamic Emissive Status Lamp above bulkhead on both sides (marked no_batch!)
		var lamp_mat := InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.92, 0.44), Color(0.16, 1.0, 0.44), 2.3)
		_door_lamp_mats.append(lamp_mat)
		var lamp_fwd := InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.46,  0.145), Vector3(0.38, 0.10, 0.045), lamp_mat, false, false)
		lamp_fwd.set_meta("no_batch", true)
		var lamp_aft := InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.46, -0.145), Vector3(0.38, 0.10, 0.045), lamp_mat, false, false)
		lamp_aft.set_meta("no_batch", true)

		# Animated Sliding Armored Door Panel cleanly offset at z = +0.185 (marked no_batch so sliding works!)
		var panel_body := StaticBody3D.new()
		panel_body.name = "SlidingDoorPanel_%d" % (i + 1)
		panel_body.position = Vector3(1.56, 1.08, 0.185) # Starts OPEN cleanly tucked inside pocket!
		panel_body.collision_layer = 1
		panel_body.collision_mask = 0
		panel_body.set_meta("no_batch", true)
		bh.add_child(panel_body)

		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3(1.52, 2.12, 0.09)
		p_mesh.material = _m_door_panel
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = p_mesh
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel_body.add_child(p_mi)

		# Flush Armored Viewport Glass, Mechanical Central Locking Handwheel & Dogging Bars
		InteriorVisualUtils.add_cyl(panel_body, Vector3(0.0, 0.46, 0.0), 0.21, 0.21, 0.105, _m_glass_shield, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(panel_body, Vector3(-0.36, -0.05, 0.0), 0.16, 0.16, 0.115, _m_brass, false, false, 12).rotation.x = PI * 0.5
		InteriorVisualUtils.add_box(panel_body, Vector3(0.0, -0.05, 0.055), Vector3(1.18, 0.04, 0.03), _m_stainless, false, false)

		var p_col := CollisionShape3D.new()
		var p_shape := BoxShape3D.new()
		p_shape.size = Vector3(1.52, 2.12, 0.18)
		p_col.shape = p_shape
		p_col.disabled = true # Disabled while OPEN so player walks through seamlessly!
		panel_body.add_child(p_col)

		_door_panels.append(panel_body)
		_door_colliders.append(p_col)

		_register_interactable(
			"watertight_door_%d" % (i + 1),
			"[E] Đóng / Mở Cửa Kín Nước #%d" % (i + 1),
			Vector3(0.0, 1.20, bz),
			1.95
		)


func _build_compartment_1_torpedo_bay() -> void:
	# Compartment 1 — Bow Torpedo Room (z in [15.5, 25.2]):
	# 6 x 533mm Torpedo Tube Breech Doors (2x3) + Hydraulic Reload Rails + 2 Green Torpedoes + 2 Klub-S Missiles + Chain-Hoist!
	var bay := Node3D.new()
	bay.name = "Compartment1_TorpedoBay"
	add_child(bay)

	# 1. 6 x 533mm Bow Torpedo Tube Breech Doors (2 rows x 3 columns) in Naval Blue-Grey Technical Steel
	var col_xs: Array[float] = [-1.20, 0.0, 1.20]
	var row_ys: Array[float] = [0.88, 1.84]
	var tube_idx := 0
	for ty: float in row_ys:
		for tx: float in col_xs:
			InteriorVisualUtils.add_cyl(bay, Vector3(tx, ty, 24.78), 0.36, 0.38, 0.86, _m_hull_rib, true, false, 16).rotation.x = PI * 0.5
			InteriorVisualUtils.add_cyl(bay, Vector3(tx, ty, 24.30), 0.315, 0.315, 0.10, _m_breech_steel, false, false, 16).rotation.x = PI * 0.5
			InteriorVisualUtils.add_box(bay, Vector3(tx - 0.33, ty, 24.32), Vector3(0.075, 0.24, 0.12), _m_engine_iron, false, false)
			InteriorVisualUtils.add_box(bay, Vector3(tx, ty, 24.22), Vector3(0.56, 0.055, 0.045), _m_stainless, false, false)
			InteriorVisualUtils.add_box(bay, Vector3(tx, ty + 0.34, 24.33), Vector3(0.10, 0.09, 0.08), _m_brass, false, false)
			InteriorVisualUtils.add_box(bay, Vector3(tx + 0.09, ty + 0.36, 24.27), Vector3(0.14, 0.025, 0.025), _m_pipe_red, false, false)
			_add_handwheel_valve(bay, Vector3(tx, ty, 24.13), Vector3(0.0, PI, 0.0), 0.135, _m_pipe_red)
			_add_pressure_gauge(bay, Vector3(tx + 0.36, ty + 0.27, 24.44), PI, 0.068, -0.45 + float(tube_idx) * 0.14)
			InteriorVisualUtils.add_box(bay, Vector3(tx + 0.36, ty + 0.10, 24.45), Vector3(0.055, 0.055, 0.04), _m_lamp_green, false, false)
			InteriorVisualUtils.add_box(bay, Vector3(tx + 0.36, ty + 0.01, 24.45), Vector3(0.055, 0.055, 0.04), _m_lamp_amber if tube_idx >= 3 else _m_lamp_red, false, false)
			tube_idx += 1

	# Bow pneumatic firing air & hydraulic cross-manifold spanning all 6 tubes
	for row_y: float in [1.36, 2.30]:
		InteriorVisualUtils.add_cyl(bay, Vector3(0.0, row_y, 24.66), 0.036, 0.036, 3.65, _m_pipe_yellow if row_y > 1.8 else _m_pipe_red, false, false, 8).rotation.z = PI * 0.5
	InteriorVisualUtils.add_cyl(bay, Vector3(0.0, 2.38, 24.66), 0.030, 0.030, 3.50, _m_pipe_blue, false, false, 8).rotation.z = PI * 0.5

	# Deck-mounted steel torpedo reload skid rails leading straight toward center tubes
	for rail_x: float in [-0.32, 0.32]:
		InteriorVisualUtils.add_box(bay, Vector3(rail_x, 0.018, 20.55), Vector3(0.06, 0.036, 7.20), _m_stainless, false, false)

	# 2. Overhead Torpedo Loading Chain-Hoist Rail & Trolley Block inside vaulted crown (y = 2.80)
	InteriorVisualUtils.add_box(bay, Vector3(0.0, 2.82, 20.30), Vector3(0.18, 0.12, 8.20), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(bay, Vector3(0.0, 2.75, 20.30), Vector3(0.26, 0.035, 8.20), _m_engine_iron, false, false)
	for cross_z: float in [18.4, 22.0]:
		InteriorVisualUtils.add_box(bay, Vector3(0.0, 2.80, cross_z), Vector3(2.90, 0.08, 0.10), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(bay, Vector3(0.0, 2.66, 20.40), Vector3(0.34, 0.14, 0.44), _m_engine_iron, false, false)
	InteriorVisualUtils.add_cyl(bay, Vector3(0.0, 2.54, 20.40), 0.10, 0.10, 0.28, _m_hazard_yellow, false, false, 12).rotation.z = PI * 0.5
	InteriorVisualUtils.add_cyl(bay, Vector3(-0.07, 2.40, 20.40), 0.014, 0.014, 0.24, _m_stainless, false, false, 6)
	InteriorVisualUtils.add_cyl(bay, Vector3( 0.07, 2.40, 20.40), 0.014, 0.014, 0.24, _m_stainless, false, false, 6)
	InteriorVisualUtils.add_box(bay, Vector3(0.0, 2.28, 20.40), Vector3(0.18, 0.06, 0.08), _m_brass, false, false)

	# 3. Port & Starboard Storage Racks cradling 2 Green 533mm Torpedoes (lower) & 2 Klub-S (3M-54E) Missiles (upper)
	for side_x: float in [-1.0, 1.0]:
		var rx: float = side_x * 1.72
		for cz: float in [17.95, 20.25, 22.55]:
			InteriorVisualUtils.add_box(bay, Vector3(rx, 0.90, cz), Vector3(0.90, 1.80, 0.13), _m_hull_rib, true, false)
			InteriorVisualUtils.add_box(bay, Vector3(rx - side_x * 0.35, 0.52, cz), Vector3(0.18, 0.07, 0.18), _m_hazard_yellow, false, false)
			InteriorVisualUtils.add_box(bay, Vector3(rx - side_x * 0.35, 1.34, cz), Vector3(0.18, 0.07, 0.18), _m_hazard_yellow, false, false)
		# Hydraulic loading ram cylinder mounted beneath lower rack
		InteriorVisualUtils.add_cyl(bay, Vector3(rx - side_x * 0.24, 0.30, 20.25), 0.055, 0.055, 4.40, _m_pipe_red, false, false, 8).rotation.x = PI * 0.5

		# Lower Tier (y = 0.78): 533mm Green Naval Torpedo
		var torp_y := 0.78
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, torp_y, 20.25), 0.25, 0.25, 4.90, _m_torpedo_green, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, torp_y, 22.15), 0.256, 0.256, 0.22, _m_hazard_yellow, false, false, 14).rotation.x = PI * 0.5
		var t_nose := MeshInstance3D.new()
		var t_sph := SphereMesh.new()
		t_sph.radius = 0.25
		t_sph.height = 0.50
		t_sph.material = _m_brass
		t_nose.mesh = t_sph
		t_nose.position = Vector3(rx, torp_y, 22.70)
		t_nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bay.add_child(t_nose)
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, torp_y, 17.70), 0.24, 0.16, 0.34, _m_engine_iron, false, false, 12).rotation.x = PI * 0.5
		InteriorVisualUtils.add_box(bay, Vector3(rx, torp_y, 17.64), Vector3(0.46, 0.035, 0.24), _m_brass, false, false)
		InteriorVisualUtils.add_box(bay, Vector3(rx, torp_y, 17.64), Vector3(0.035, 0.46, 0.24), _m_brass, false, false)

		# Upper Tier (y = 1.62): Klub-S (3M-54E) Submarine-Launched Cruise Missile
		var klub_y := 1.62
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, klub_y, 20.05), 0.245, 0.245, 4.35, _m_klub_slate, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, klub_y, 21.75), 0.252, 0.252, 0.26, _m_klub_white, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, klub_y, 21.25), 0.252, 0.252, 0.22, _m_klub_red, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, klub_y, 18.85), 0.252, 0.252, 0.18, _m_hazard_yellow, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, klub_y, 22.58), 0.045, 0.245, 0.72, _m_klub_red, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, klub_y, 22.98), 0.015, 0.045, 0.14, _m_stainless, false, false, 10).rotation.x = PI * 0.5
		InteriorVisualUtils.add_box(bay, Vector3(rx, klub_y, 20.05), Vector3(0.56, 0.05, 1.35), _m_engine_iron, false, false)
		InteriorVisualUtils.add_cyl(bay, Vector3(rx, klub_y, 17.72), 0.23, 0.20, 0.34, _m_engine_iron, false, false, 12).rotation.x = PI * 0.5
		InteriorVisualUtils.add_box(bay, Vector3(rx, klub_y, 17.76), Vector3(0.52, 0.035, 0.28), _m_klub_red, false, false)
		InteriorVisualUtils.add_box(bay, Vector3(rx, klub_y, 17.76), Vector3(0.035, 0.52, 0.28), _m_klub_red, false, false)

	# Aft bulkhead pressure gauges & firing interlock junction boxes (z = 15.72)
	for side_g: float in [-1.42, 1.42]:
		_add_pressure_gauge(bay, Vector3(side_g, 1.72, 15.72), 0.0, 0.085, -0.35)
		_add_pressure_gauge(bay, Vector3(side_g, 1.46, 15.72), 0.0, 0.085,  0.42)

	_register_slot("torpedo_bay", "examine_med", Vector3(0.0, 0.0, 22.85), PI)
	_register_slot("sub_torpedo_port", "examine_med", Vector3(-0.74, 0.0, 19.65), PI * 0.5)
	_register_slot("sub_torpedo_stbd", "patrol_talk", Vector3(0.74, 0.0, 20.85), -PI * 0.5)


func _build_compartment_2_cic_and_exit() -> void:
	# Compartment 2 — Forward-Facing Central Command & Control CIC (z in [4.5, 15.5]):
	# - 2 Forward-Facing Helm & Depth-Plane Control Seats (X = -0.98 & +0.98, Z = +11.20, rot_y = PI, seat_h = 0.50)
	# - Split Angled Forward Control Consoles (Z = +12.15) w/ Dual Aircraft Control Yokes & 1.20m clear central aisle!
	# - LIVE Bow Camera Screen (KiloBowLiveScreen, 2.08m x 0.94m, Layer-1 SubViewport 384x240 @ 8 Hz, 3 camera views!)
	# - Central Attack Periscope Mast & Captain's Command Chair (Z = +8.80..9.05)
	# - Aft-Port East Sea Nautical Chart Table + Aft-Starboard MGK-400EM Live Sonar & Klub-S Console (Z = +7.15)
	# - Offset Conning Tower Escape Hatch & Vertical Steel Ladder at X = +1.35, Z = +14.00!
	var cic := Node3D.new()
	cic.name = "Compartment2_CIC"
	add_child(cic)

	# SpawnPoint faces straight forward (+Z bow) showcasing Periscope, Dual Forward Helm & LIVE Bow Camera Screen!
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(0.0, 0.08, 6.10)
	_spawn_point.rotation = Vector3(0.0, PI, 0.0)
	add_child(_spawn_point)

	# ==========================================================================
	# 1. FORWARD-FACING DUAL HELM & DEPTH-PLANE CONTROL STATIONS (Z = +11.20..+12.50)
	#    Clear 1.20m central walkway (X in [-0.60..+0.60]) straight to Bulkhead #1 (Z = +15.5)!
	# ==========================================================================
	for side_x: float in [-1.0, 1.0]:
		var seat_x: float = side_x * 0.98
		var cons_x: float = side_x * 1.24 # Spans |X| in [0.60..1.88] -> 1.20m clear aisle!

		# Forward-facing Helm / Depth-Plane Swivel Chair (seat top strictly Y = 0.50m, faces +Z bow!)
		_build_forward_cic_chair(cic, Vector3(seat_x, 0.0, 11.20), 0.50)

		# Split Angled Forward Control Console Body (knee-well recessed on aft -Z side, solid collider at Z = 12.30)
		InteriorVisualUtils.add_box(cic, Vector3(cons_x, 0.44, 12.30), Vector3(1.28, 0.88, 0.46), _m_console_dark, true, false, "ForwardHelmConsole_%s" % ("Port" if side_x < 0.0 else "Stbd"))
		# Aft sloped control desk lip projecting cleanly over operator knees (Z = 11.96..12.32, Y = 0.86)
		var desk_top := InteriorVisualUtils.add_box(cic, Vector3(cons_x, 0.88, 12.08), Vector3(1.28, 0.07, 0.54), _m_hull_rib, false, false)
		desk_top.rotation.x = 0.14
		# Upper angled gauge cowling hood (Y = 1.08, stays cleanly below live bow screen!)
		var cowl := InteriorVisualUtils.add_box(cic, Vector3(cons_x, 1.10, 12.24), Vector3(1.26, 0.34, 0.36), _m_console_dark, false, false)
		cowl.rotation.x = 0.32
		# Trim cyan backlit strip along desk lip
		InteriorVisualUtils.add_box(cic, Vector3(cons_x, 0.92, 11.83), Vector3(1.16, 0.026, 0.026), _m_cyan_glow, false, false)

		# Aircraft-Style Dual-Grip Control Yoke protruding aft toward seated operator (Z = 11.78, Y = 0.94)
		InteriorVisualUtils.add_cyl(cic, Vector3(seat_x, 0.93, 11.92), 0.036, 0.042, 0.32, _m_stainless, false, false, 10).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(cic, Vector3(seat_x, 0.93, 11.77), 0.056, 0.056, 0.055, _m_engine_iron, false, false, 10).rotation.x = PI * 0.5
		# U-shaped crossbar + twin vertical ergonomic pilot horns + brass autopilot thumb-switch
		InteriorVisualUtils.add_box(cic, Vector3(seat_x, 0.90, 11.76), Vector3(0.42, 0.044, 0.038), _m_engine_iron, false, false)
		InteriorVisualUtils.add_cyl(cic, Vector3(seat_x - 0.20, 1.00, 11.75), 0.022, 0.024, 0.22, _m_engine_iron, false, false, 8)
		InteriorVisualUtils.add_cyl(cic, Vector3(seat_x + 0.20, 1.00, 11.75), 0.022, 0.024, 0.22, _m_engine_iron, false, false, 8)
		InteriorVisualUtils.add_box(cic, Vector3(seat_x - 0.20, 1.11, 11.75), Vector3(0.032, 0.024, 0.032), _m_pipe_red, false, false)
		InteriorVisualUtils.add_box(cic, Vector3(seat_x + 0.20, 1.11, 11.75), Vector3(0.032, 0.024, 0.032), _m_brass, false, false)

		# Glowing Depth / Pitch / Compass / Ballast Instrument Gauges on angled forward bezel (facing -Z!)
		InteriorVisualUtils.add_box(cic, Vector3(seat_x, 1.12, 12.06), Vector3(0.42, 0.20, 0.03), _m_lamp_green if side_x < 0.0 else _m_cyan_glow, false, false)
		InteriorVisualUtils.add_box(cic, Vector3(cons_x + side_x * 0.34, 1.12, 12.06), Vector3(0.32, 0.16, 0.03), _m_lamp_amber, false, false)
		_add_pressure_gauge(cic, Vector3(seat_x - 0.16, 1.30, 12.14), PI, 0.072, -0.42 if side_x < 0.0 else 0.36)
		_add_pressure_gauge(cic, Vector3(seat_x + 0.16, 1.30, 12.14), PI, 0.072,  0.34 if side_x < 0.0 else -0.28)
		# Brass EOT / Ballast control lever quadrant outboard of each seat
		InteriorVisualUtils.add_box(cic, Vector3(cons_x + side_x * 0.40, 0.94, 11.92), Vector3(0.14, 0.06, 0.22), _m_engine_iron, false, false)
		InteriorVisualUtils.add_cyl(cic, Vector3(cons_x + side_x * 0.40, 1.03, 11.92), 0.014, 0.014, 0.16, _m_stainless, false, false, 6).rotation.x = -0.24
		InteriorVisualUtils.add_cyl(cic, Vector3(cons_x + side_x * 0.40, 1.10, 11.90), 0.030, 0.030, 0.09, _m_pipe_red if side_x < 0.0 else _m_brass, false, false, 8).rotation.z = PI * 0.5

	# ==========================================================================
	# 2. LIVE BOW CAMERA SCREEN ("KiloBowLiveScreen", 2.08m x 0.94m, Layer-1 384x240 @ 8 Hz!)
	#    Centered at (0.0, 2.38, +12.75) tilted 0.10 rad toward CIC: bottom housing sits at Y = 1.823m
	#    (+24.3cm above 1.58m FPP eye height & > 0.12m near plane) with full ceiling vault clearance!
	# ==========================================================================
	_build_live_bow_camera_screen(cic)

	# ==========================================================================
	# 3. CENTRAL OPTICAL ATTACK PERISCOPE MAST & CAPTAIN'S COMMAND CHAIR (Z = +8.80..9.05)
	# ==========================================================================
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 1.55, 8.80), 0.175, 0.19, 3.10, _m_stainless, true, false, 16)
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 0.15, 8.80), 0.34, 0.38, 0.30, _m_hull_rib, true, false, 16)
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 0.014, 8.80), 0.54, 0.54, 0.02, _m_brass, false, false, 18)
	InteriorVisualUtils.add_cyl(cic, Vector3(0.0, 1.78, 8.80), 0.22, 0.22, 0.11, _m_brass, false, false, 16)
	InteriorVisualUtils.add_box(cic, Vector3(0.0, 1.60, 8.56), Vector3(0.32, 0.20, 0.24), _m_engine_iron, false, false)
	# Twin rubberized binocular viewing eyepieces facing aft (-Z toward sub_cic_periscope at Z = 8.20!)
	InteriorVisualUtils.add_cyl(cic, Vector3(-0.06, 1.61, 8.42), 0.032, 0.036, 0.10, _m_engine_iron, false, false, 10).rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(cic, Vector3( 0.06, 1.61, 8.42), 0.032, 0.036, 0.10, _m_engine_iron, false, false, 10).rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(cic, Vector3(-0.06, 1.61, 8.36), 0.024, 0.024, 0.02, _m_gauge_glow, false, false, 8).rotation.x = PI * 0.5
	InteriorVisualUtils.add_cyl(cic, Vector3( 0.06, 1.61, 8.36), 0.024, 0.024, 0.02, _m_gauge_glow, false, false, 8).rotation.x = PI * 0.5
	for side_h: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_box(cic, Vector3(side_h * 0.26, 1.54, 8.54), Vector3(0.22, 0.036, 0.036), _m_brass, false, false)
		InteriorVisualUtils.add_cyl(cic, Vector3(side_h * 0.36, 1.45, 8.54), 0.022, 0.024, 0.20, _m_engine_iron, false, false, 8)
		InteriorVisualUtils.add_cyl(cic, Vector3(side_h * 0.36, 1.56, 8.54), 0.026, 0.026, 0.03, _m_brass, false, false, 8)

	# Captain's Command Swivel Chair right beside Periscope Mast (+0.74, 0.0, 9.05), facing +Z bow!
	_build_forward_cic_chair(cic, Vector3(0.74, 0.0, 9.05), 0.52)

	# ==========================================================================
	# 4. AFT-PORT EAST SEA NAUTICAL CHART TABLE & BALLAST GAUGE WALL (X = -1.48, Z = +7.15)
	# ==========================================================================
	InteriorVisualUtils.add_box(cic, Vector3(-1.48, 0.42, 7.15), Vector3(1.16, 0.84, 0.88), _m_hull_rib, true, false, "EastSeaChartTable")
	InteriorVisualUtils.add_box(cic, Vector3(-1.48, 0.86, 7.15), Vector3(1.22, 0.055, 0.94), _m_stainless, false, false)
	var chart_quad := QuadMesh.new()
	chart_quad.size = Vector2(1.08, 0.80)
	chart_quad.material = _m_chart_top
	var chart_mi := MeshInstance3D.new()
	chart_mi.mesh = chart_quad
	chart_mi.position = Vector3(-1.48, 0.896, 7.15)
	chart_mi.rotation.x = -PI * 0.5
	chart_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cic.add_child(chart_mi)
	InteriorVisualUtils.add_box(cic, Vector3(-1.58, 0.91, 7.05), Vector3(0.36, 0.016, 0.042), _m_brass, false, false).rotation.y = 0.32
	InteriorVisualUtils.add_cyl(cic, Vector3(-1.12, 0.93, 7.36), 0.052, 0.058, 0.055, _m_brass, false, false, 10)
	InteriorVisualUtils.add_box(cic, Vector3(-1.52, 1.48, 7.15), Vector3(0.84, 0.05, 0.26), _m_hull_rib, false, false)
	InteriorVisualUtils.add_box(cic, Vector3(-1.52, 1.445, 7.15), Vector3(0.76, 0.024, 0.16), _m_cabin_lamp, false, false)

	# Curved Port Ballast & Compressed-Air Gauge Panel (X = -2.28, Z = 5.4..7.6)
	InteriorVisualUtils.add_box(cic, Vector3(-2.30, 1.38, 6.20), Vector3(0.12, 1.42, 1.95), _m_switchboard_grey, false, false)
	for gz_i in range(3):
		var gz := 5.55 + float(gz_i) * 0.65
		_add_pressure_gauge(cic, Vector3(-2.22, 1.82, gz), PI * 0.5, 0.088, -0.60 + float(gz_i) * 0.52)
		_add_pressure_gauge(cic, Vector3(-2.22, 1.48, gz), PI * 0.5, 0.082,  0.44 - float(gz_i) * 0.38)
		_add_handwheel_valve(cic, Vector3(-2.14, 1.06, gz), Vector3(0.0, PI * 0.5, 0.0), 0.105, _m_pipe_yellow if gz_i == 1 else _m_pipe_blue)

	# ==========================================================================
	# 5. AFT-STARBOARD MGK-400EM LIVE SONAR & KLUB-S FIRE CONTROL CONSOLE (X = +1.48, Z = +7.15)
	# ==========================================================================
	_cic_bg = _build_cic_sonar_bg()
	_cic_img = Image.create(CIC_W, CIC_H, false, Image.FORMAT_RGBA8)
	_cic_img.copy_from(_cic_bg)
	_cic_tex = ImageTexture.create_from_image(_cic_img)

	InteriorVisualUtils.add_box(cic, Vector3(1.48, 0.48, 7.22), Vector3(1.36, 0.96, 0.72), _m_console_dark, true, false, "CICSonarKlubSConsole")
	InteriorVisualUtils.add_box(cic, Vector3(1.48, 1.44, 7.36), Vector3(1.36, 0.96, 0.42), _m_hull_rib, true, false)
	InteriorVisualUtils.add_box(cic, Vector3(1.48, 0.95, 6.96), Vector3(1.28, 0.055, 0.30), _m_engine_iron, false, false)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_color = Color.WHITE
	scr_mat.albedo_texture = _cic_tex
	scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_cic_scr_mat = scr_mat
	var qm := QuadMesh.new()
	qm.size = Vector2(1.22, 0.62)
	qm.material = scr_mat
	var smi := MeshInstance3D.new()
	smi.name = "LiveCICSonarScreen"
	smi.mesh = qm
	smi.position = Vector3(1.48, 1.46, 7.13)
	smi.rotation.y = PI # Faces -Z aft into CIC!
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smi.set_meta("no_batch", true)
	cic.add_child(smi)
	_cic_screen_mesh = smi

	# Klub-S 6-Tube Fire Control Ready Lamps below Sonar PPI screen
	for ti in range(6):
		var lx := 1.04 + float(ti) * 0.175
		InteriorVisualUtils.add_box(cic, Vector3(lx, 1.07, 7.13), Vector3(0.075, 0.055, 0.03), _m_lamp_green if ti < 4 else _m_lamp_red, false, false)

	# Framed East Sea Strategic Wall Chart mounted cleanly on Starboard curved wall (Z = 5.75)
	InteriorVisualUtils.add_framed_artwork(
		cic,
		Vector3(2.26, 1.66, 5.75),
		-PI * 0.5,
		Vector2(1.36, 0.72),
		"interiors/military/art_tactical_east_sea_map.png",
		_m_hull_rib,
		0.22
	)

	# ==========================================================================
	# 6. OFFSET CONNING TOWER ESCAPE HATCH & VERTICAL STEEL LADDER (X = +1.35, Z = +14.00)
	#    Keeps central walkway & KiloBowLiveScreen sightline 100% unobstructed!
	# ==========================================================================
	var lx_esc := 1.35
	var lz_esc := 14.00
	InteriorVisualUtils.add_cyl(cic, Vector3(lx_esc, 2.74, lz_esc), 0.46, 0.50, 0.36, _m_hull_rib, false, false, 16)
	InteriorVisualUtils.add_cyl(cic, Vector3(lx_esc, 2.86, lz_esc), 0.38, 0.38, 0.05, _m_tube_lamp, false, false, 14)
	_add_handwheel_valve(cic, Vector3(lx_esc, 2.80, lz_esc), Vector3(PI * 0.5, 0.0, 0.0), 0.14, _m_brass)
	InteriorVisualUtils.add_box(cic, Vector3(lx_esc - 0.21, 1.40, lz_esc + 0.32), Vector3(0.045, 2.78, 0.045), _m_stainless, true, false)
	InteriorVisualUtils.add_box(cic, Vector3(lx_esc + 0.21, 1.40, lz_esc + 0.32), Vector3(0.045, 2.78, 0.045), _m_stainless, true, false)
	for rung_i in range(9):
		InteriorVisualUtils.add_box(cic, Vector3(lx_esc, 0.28 + float(rung_i) * 0.29, lz_esc + 0.32), Vector3(0.42, 0.032, 0.036), _m_hazard_yellow, false, false)

	# ==========================================================================
	# 7. COMPARTMENT 2 INTERACTABLES & SUB CREW ACTIVITY SLOTS
	# ==========================================================================
	_register_interactable("cycle_sub_bow_cam", "[E] Đổi Góc Camera Quan Sát (Mũi / Tiềm Vọng / Đuôi)", Vector3(0.0, 1.35, 11.95), 2.25)
	_register_interactable("pilot_kilo_636", "[E] Cầm Lái Tàu Ngầm Kilo 636 · HQ-182 Ra Khơi", Vector3(-1.15, 1.05, 10.45), 2.15)
	_register_interactable("cic_status", "[E] Kiểm Tra Bảng Điều Khiển CIC & Sonar Kilo 636", Vector3(1.35, 1.15, 6.45), 2.35)
	_register_interactable("exit_to_island", "[E] Lên Tháp Chỉ Huy & Boong Tàu Kilo 636", Vector3(1.35, 1.25, 13.85), 2.15)

	_register_slot("sub_cic_helm", "type_console", Vector3(-0.98, 0.0, 11.20), PI, 0.50)
	_register_slot("sub_cic_sonar", "type_console", Vector3(0.98, 0.0, 11.20), PI, 0.50)
	_register_slot("sub_cic_periscope", "examine_med", Vector3(0.0, 0.0, 8.20), PI, 0.0)
	_register_slot("sub_cic_chart", "examine_med", Vector3(-1.18, 0.0, 6.40), PI, 0.0)


func _build_live_bow_camera_screen(cic: Node3D) -> void:
	# 1. Lightweight Metal iOS Layer-1 SubViewport (384x240 @ 8 Hz, MSAA_DISABLED, shadow_atlas = 0!)
	var vp := SubViewport.new()
	vp.name = "KiloBowLiveViewport"
	vp.size = BOW_FEED_SIZE
	vp.own_world_3d = false
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.mesh_lod_threshold = 4.0
	vp.use_occlusion_culling = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	_bow_vp = vp

	var cam := Camera3D.new()
	cam.name = "KiloBowLiveCamera"
	cam.cull_mask = 1 # Visual Layer 1 ONLY (ocean waves, piers, ships, offshore islands, seabed!)
	cam.fov = 66.0
	cam.near = 0.5
	cam.far = 5500.0
	cam.current = true
	vp.add_child(cam)
	_bow_cam = cam

	# 2. Overhead Panoramic Bridge Display Mount centered at (0.0, 2.38, +12.75), tilted 0.10 rad toward CIC!
	#    Bottom back-housing clears 1.823m (+24.3cm over 1.58m FPP eye height) & stays cleanly under 3.06m vault!
	var scr_w := 2.08
	var scr_h := 0.94
	var mount := Node3D.new()
	mount.name = "KiloBowScreenMount"
	mount.position = Vector3(0.0, 2.38, 12.75)
	# rotation.y = PI faces -Z (back into CIC); positive local X rotation tilts screen normal slightly downward!
	mount.rotation = Vector3(0.10, PI, 0.0)
	cic.add_child(mount)

	# Heavy dark-steel wrap bezel & overhead twin suspension struts (0 collider -> unobstructed central aisle!)
	InteriorVisualUtils.add_box(mount, Vector3(0.0, 0.0, -0.055), Vector3(scr_w + 0.16, scr_h + 0.18, 0.08), _m_console_dark, false, false)
	InteriorVisualUtils.add_box(mount, Vector3(0.0,  scr_h * 0.5 + 0.055, 0.012), Vector3(scr_w + 0.16, 0.088, 0.05), _m_hull_rib, false, false)
	InteriorVisualUtils.add_box(mount, Vector3(0.0, -scr_h * 0.5 - 0.032, 0.012), Vector3(scr_w + 0.16, 0.055, 0.05), _m_hull_rib, false, false)
	InteriorVisualUtils.add_box(mount, Vector3(-scr_w * 0.5 - 0.045, 0.0, 0.012), Vector3(0.07, scr_h + 0.08, 0.05), _m_hull_rib, false, false)
	InteriorVisualUtils.add_box(mount, Vector3( scr_w * 0.5 + 0.045, 0.0, 0.012), Vector3(0.07, scr_h + 0.08, 0.05), _m_hull_rib, false, false)
	# Twin vertical ceiling suspension brackets into curved steel vault crown (Y in [2.91..3.07], clear of screen quad!)
	for sx_st: float in [-0.68, 0.68]:
		InteriorVisualUtils.add_box(cic, Vector3(sx_st, 2.99, 12.76), Vector3(0.08, 0.16, 0.08), _m_hull_rib, false, false)

	# Glowing LIVE red indicator dot + cyan tactical corner pips on upper bezel
	var dot_mi := InteriorVisualUtils.add_box(mount, Vector3(-scr_w * 0.5 + 0.08, scr_h * 0.5 + 0.055, 0.044), Vector3(0.050, 0.050, 0.02), _live_dot_mat, false, false)
	dot_mi.set_meta("no_batch", true)
	InteriorVisualUtils.add_box(mount, Vector3(scr_w * 0.5 - 0.08, scr_h * 0.5 + 0.055, 0.044), Vector3(0.13, 0.026, 0.02), _m_cyan_glow, false, false)

	# Live Feed QuadMesh (2.08m x 0.94m, unshaded ViewportTexture, marked no_batch!)
	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_color = Color.WHITE
	scr_mat.albedo_texture = vp.get_texture()
	scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_bow_scr_mat = scr_mat

	var qm := QuadMesh.new()
	qm.size = Vector2(scr_w, scr_h)
	qm.material = scr_mat
	var smi := MeshInstance3D.new()
	smi.name = "KiloBowLiveScreen"
	smi.mesh = qm
	smi.position = Vector3(0.0, 0.0, 0.012)
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smi.set_meta("no_batch", true)
	mount.add_child(smi)
	_bow_screen_mesh = smi

	# Clean Telemetry Header on upper bezel (mode, depth, speed, heading — updated low-Hz, 0 alloc!)
	var lbl := Label3D.new()
	lbl.name = "KiloBowTelemetryLabel"
	lbl.text = "[LIVE] CAM MŨI TÀU · SÂU 0.0m · 0.0 km/h · HDG 180° · [E] ĐỔI GÓC"
	lbl.position = Vector3(0.02, scr_h * 0.5 + 0.055, 0.045)
	lbl.font_size = 28
	lbl.pixel_size = 0.00185
	lbl.outline_size = 5
	lbl.modulate = Color(0.76, 0.98, 1.0)
	lbl.outline_modulate = Color(0.03, 0.07, 0.12)
	lbl.shaded = false
	lbl.double_sided = false
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mount.add_child(lbl)
	_bow_hud_label = lbl


func _build_forward_cic_chair(parent: Node3D, base_pos: Vector3, seat_h: float = 0.50) -> void:
	# Forward-facing naval swivel chair (faces +Z bow; backrest positioned aft at -Z!)
	var ped_h := maxf(0.30, seat_h - 0.09)
	InteriorVisualUtils.add_cyl(parent, base_pos + Vector3(0.0, ped_h * 0.5, 0.0), 0.048, 0.18, ped_h, _m_engine_iron, true, false, 10)
	InteriorVisualUtils.add_box(parent, base_pos + Vector3(0.0, seat_h - 0.045, 0.0), Vector3(0.42, 0.09, 0.42), _m_vinyl_navy, false, false)
	InteriorVisualUtils.add_box(parent, base_pos + Vector3(0.0, seat_h + 0.27, -0.19), Vector3(0.40, 0.54, 0.085), _m_vinyl_navy, false, false)
	for arm_x: float in [-0.20, 0.20]:
		InteriorVisualUtils.add_box(parent, base_pos + Vector3(arm_x, seat_h + 0.14, -0.02), Vector3(0.045, 0.04, 0.32), _m_engine_iron, false, false)


func _build_compartment_3_officers_wardroom() -> void:
	# Compartment 3 — Officers' Quarters & Wardroom (z in [-5.5, 4.5]):
	# Curved-hull birch lower paneling, Captain's cabin & bunk, 4-uniform wardrobe, briefing table & Brigade 189 Heritage Wall!
	var cabin := Node3D.new()
	cabin.name = "Compartment3_OfficersWardroom"
	add_child(cabin)

	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_khaki := InteriorVisualUtils.make_fabric_mat(Color(0.70, 0.62, 0.44), 0.84)
	var m_camo := InteriorVisualUtils.make_pbr_mat("camo_military", Color.WHITE, Vector3(1.2, 1.2, 1.2), 0.35, 0.88)
	var m_polo := InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.42, 0.66), 0.84)

	# Warm Light-Wood Lower Dado Wall Paneling (Y = 0..2.02 so curved steel pressure-hull arch stays visible overhead!)
	InteriorVisualUtils.add_box(cabin, Vector3(-2.30, 1.01, -0.50), Vector3(0.06, 2.02, 8.80), _m_wood_light, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3( 2.30, 1.01, -0.50), Vector3(0.06, 2.02, 8.80), _m_wood_light, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3(-2.26, 2.04, -0.50), Vector3(0.08, 0.05, 8.80), _m_brass, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3( 2.26, 2.04, -0.50), Vector3(0.08, 0.05, 8.80), _m_brass, false, false)

	# 1. Compact Refined Captain's Cabin Alcove & Built-In Bunk on Port-Aft (x = -1.70, z = -1.75)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.70, 1.02, 0.35), Vector3(1.18, 2.04, 0.08), _m_wood_light, true, false, "CaptainCabinDivider")
	InteriorVisualUtils.add_box(cabin, Vector3(-1.70, 0.30, -1.75), Vector3(1.18, 0.60, 2.18), _m_wood_light, true, false, "CaptainBunk")
	InteriorVisualUtils.add_box(cabin, Vector3(-1.70, 0.67, -1.75), Vector3(1.08, 0.16, 2.06), _m_bed_white, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.70, 0.77, -2.05), Vector3(1.10, 0.07, 1.38), _m_bed_navy, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.70, 0.80, -0.92), Vector3(0.60, 0.13, 0.40), _m_bed_white, false, false)
	# Warm brass reading sconce, under-bunk brass locker drawers & Truong Sa sunrise artwork
	for dz_dr: float in [-2.35, -1.75, -1.15]:
		InteriorVisualUtils.add_box(cabin, Vector3(-1.09, 0.30, dz_dr), Vector3(0.03, 0.06, 0.22), _m_brass, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3(-2.22, 1.50, -0.95), Vector3(0.10, 0.16, 0.24), _m_cabin_lamp, false, false)
	InteriorVisualUtils.add_framed_artwork(cabin, Vector3(-2.25, 1.58, -2.05), PI * 0.5, Vector2(1.10, 0.54), "interiors/military/art_truong_sa_sunrise.png", _m_brass, 0.06)

	# 2. Officers' Wardroom Light-Wood Briefing & Mess Table on Port-Forward (x = -1.60, z = +2.15)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.60, 0.76, 2.15), Vector3(1.04, 0.07, 1.84), _m_wood_light, true, false, "WardroomBriefingTable")
	InteriorVisualUtils.add_cyl(cabin, Vector3(-1.60, 0.37, 1.55), 0.065, 0.11, 0.74, _m_stainless, true, false, 10)
	InteriorVisualUtils.add_cyl(cabin, Vector3(-1.60, 0.37, 2.75), 0.065, 0.11, 0.74, _m_stainless, true, false, 10)
	InteriorVisualUtils.add_box(cabin, Vector3(-1.52, 0.812, 2.25), Vector3(0.36, 0.035, 0.48), m_white, false, false)
	InteriorVisualUtils.add_cyl(cabin, Vector3(-1.88, 0.84, 1.65), 0.095, 0.105, 0.075, _m_brass, false, false, 12)
	InteriorVisualUtils.add_cyl(cabin, Vector3(-1.44, 0.85, 1.72), 0.065, 0.052, 0.11, m_white, false, false, 10)
	InteriorVisualUtils.add_cyl(cabin, Vector3(-1.30, 0.835, 1.90), 0.034, 0.028, 0.065, m_white, false, false, 10)
	for cz: float in [1.72, 2.58]:
		InteriorVisualUtils.add_cyl(cabin, Vector3(-0.78, 0.21, cz), 0.04, 0.14, 0.42, _m_engine_iron, true, false, 8)
		InteriorVisualUtils.add_box(cabin, Vector3(-0.78, 0.445, cz), Vector3(0.42, 0.07, 0.42), _m_vinyl_navy, false, false)
		InteriorVisualUtils.add_box(cabin, Vector3(-0.59, 0.72, cz), Vector3(0.07, 0.48, 0.40), _m_vinyl_navy, false, false)

	# 3. 4-Uniform Military Wardrobe on Starboard-Aft (x = +1.84, z = -1.75, tucked cleanly inside curved hull!)
	InteriorVisualUtils.add_box(cabin, Vector3(1.84, 1.04, -1.75), Vector3(0.72, 2.08, 2.20), _m_wood_light, true, false, "SubUniformLocker")
	var outfit_mats: Array[Material] = [m_white, m_khaki, m_camo, m_polo]
	for oi in range(4):
		var oz := -2.52 + float(oi) * 0.51
		InteriorVisualUtils.add_box(cabin, Vector3(1.48, 1.30, oz), Vector3(0.10, 0.74, 0.32), outfit_mats[oi], false, false)
	InteriorVisualUtils.add_box(cabin, Vector3(1.44, 1.14, -1.75), Vector3(0.02, 1.56, 2.02), _m_glass_shield, false, false)

	# 4. Brigade 189 Ceremonial Heritage Wall on Starboard-Forward (x = +2.24, z in [0.4, 3.6])
	InteriorVisualUtils.add_framed_artwork(
		cabin,
		Vector3(2.24, 1.56, 2.00),
		-PI * 0.5,
		Vector2(0.70, 0.92),
		"interiors/civilian/portrait_bac_ho.png",
		_m_brass,
		0.08
	)
	InteriorVisualUtils.add_framed_artwork(
		cabin,
		Vector3(2.24, 1.58, 3.12),
		-PI * 0.5,
		Vector2(0.80, 0.54),
		"vn_flag.png",
		_m_brass,
		0.05
	)

	var flag_root := Node3D.new()
	flag_root.name = "Brigade189CeremonialFlag"
	flag_root.position = Vector3(2.22, 1.54, 0.86)
	flag_root.rotation.y = -PI * 0.5
	cabin.add_child(flag_root)
	InteriorVisualUtils.add_cyl(flag_root, Vector3(0.0, 0.48, 0.03), 0.018, 0.018, 0.92, _m_brass, false, false, 10).rotation.z = PI * 0.5
	InteriorVisualUtils.add_cyl(flag_root, Vector3(-0.48, 0.48, 0.03), 0.028, 0.016, 0.07, _m_brass, false, false, 8).rotation.z = PI * 0.5
	InteriorVisualUtils.add_cyl(flag_root, Vector3( 0.48, 0.48, 0.03), 0.028, 0.016, 0.07, _m_brass, false, false, 8).rotation.z = -PI * 0.5
	InteriorVisualUtils.add_box(flag_root, Vector3(0.0, 0.02, 0.016), Vector3(0.80, 0.88, 0.022), _m_crimson_velvet, false, false)
	InteriorVisualUtils.add_box(flag_root, Vector3(0.0, 0.45, 0.030), Vector3(0.82, 0.030, 0.012), _m_brass, false, false)
	InteriorVisualUtils.add_box(flag_root, Vector3(0.0, -0.41, 0.030), Vector3(0.82, 0.052, 0.016), _m_brass, false, false)
	InteriorVisualUtils.add_box(flag_root, Vector3(-0.395, 0.02, 0.030), Vector3(0.028, 0.88, 0.012), _m_brass, false, false)
	InteriorVisualUtils.add_box(flag_root, Vector3( 0.395, 0.02, 0.030), Vector3(0.028, 0.88, 0.012), _m_brass, false, false)
	InteriorVisualUtils.add_cyl(flag_root, Vector3(0.0, 0.24, 0.034), 0.080, 0.080, 0.014, _m_brass, false, false, 5).rotation.x = PI * 0.5
	var flag_lbl := Label3D.new()
	flag_lbl.name = "Brigade189FlagText"
	flag_lbl.text = "LỮ ĐOÀN TÀU NGẦM 189\nHẢI QUÂN NHÂN DÂN VIỆT NAM\nKILO 636 · HQ-182 HÀ NỘI"
	flag_lbl.position = Vector3(0.0, -0.09, 0.036)
	flag_lbl.font_size = 24
	flag_lbl.pixel_size = 0.0016
	flag_lbl.outline_size = 5
	flag_lbl.modulate = Color(1.0, 0.88, 0.34)
	flag_lbl.outline_modulate = Color(0.28, 0.04, 0.04)
	flag_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag_root.add_child(flag_lbl)

	# Ceremonial credenza beneath Heritage Wall + brass ship's bell + honor logbook
	InteriorVisualUtils.add_box(cabin, Vector3(1.98, 0.40, 2.00), Vector3(0.54, 0.80, 2.36), _m_wood_light, true, false, "WardroomCredenza")
	InteriorVisualUtils.add_cyl(cabin, Vector3(1.94, 0.90, 2.00), 0.045, 0.11, 0.18, _m_brass, false, false, 12)
	InteriorVisualUtils.add_box(cabin, Vector3(1.94, 0.83, 1.32), Vector3(0.28, 0.04, 0.38), _m_crimson_velvet, false, false)
	InteriorVisualUtils.add_box(cabin, Vector3(1.94, 0.86, 2.68), Vector3(0.24, 0.10, 0.42), _m_brass, false, false)

	_register_interactable("sleep_bed", "[E] Nghỉ ngơi (Chọn 5 khung giờ)", Vector3(-0.90, 0.85, -1.75), 2.6)
	_register_interactable("wardrobe_4_outfits", "[E] Thay Trang Phục (4 bộ)", Vector3(1.15, 1.15, -1.75), 2.6)
	_register_slot("sub_captain_desk", "read_book", Vector3(-0.78, 0.0, 1.72), PI * 0.5, 0.48)


func _build_compartment_4_galley() -> void:
	# Compartment 4 — Submarine Galley (z in [-15.5, -5.5]):
	# Curved-hull marine stainless-steel galley counter, overhead locking cabinets, steaming seafood pot & mess booth!
	var gal := Node3D.new()
	gal.name = "Compartment4_Galley"
	add_child(gal)

	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_white := WorldBuilderUtils.get_mat("white_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_seafood_broth := InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.92, 0.58, 0.24), Vector3(1.5, 1.5, 1.5), 0.25, 0.44)

	# Port Side: Brushed Marine Stainless-Steel Galley Counter contoured inside curved hull
	InteriorVisualUtils.add_box(gal, Vector3(-1.78, 0.44, -10.50), Vector3(0.96, 0.88, 4.44), _m_stainless, true, false, "GalleyCounter")
	InteriorVisualUtils.add_box(gal, Vector3(-1.78, 0.90, -10.50), Vector3(1.02, 0.05, 4.50), _m_stainless, false, false)
	InteriorVisualUtils.add_cyl(gal, Vector3(-1.30, 0.965, -10.50), 0.012, 0.012, 4.38, _m_brass, false, false, 6).rotation.x = PI * 0.5
	# Overhead locking marine stainless cabinets contoured cleanly inside curved hull shoulder (x = -1.86, width = 0.46)
	InteriorVisualUtils.add_box(gal, Vector3(-1.86, 1.96, -10.50), Vector3(0.46, 0.58, 4.20), _m_stainless, false, false)
	InteriorVisualUtils.add_box(gal, Vector3(-1.62, 1.92, -10.50), Vector3(0.03, 0.04, 3.86), _m_brass, false, false)
	InteriorVisualUtils.add_box(gal, Vector3(-1.76, 1.655, -10.50), Vector3(0.06, 0.025, 3.80), _m_cabin_lamp, false, false)
	InteriorVisualUtils.add_box(gal, Vector3(-1.42, 1.64, -9.85), Vector3(0.30, 0.03, 1.25), _m_engine_iron, false, false)
	for ui in range(4):
		InteriorVisualUtils.add_cyl(gal, Vector3(-1.42, 1.50, -10.30 + float(ui) * 0.30), 0.010, 0.014, 0.24, _m_stainless, false, false, 6)

	# Recessed sink & marine gooseneck faucet
	InteriorVisualUtils.add_box(gal, Vector3(-1.76, 0.93, -12.05), Vector3(0.54, 0.02, 0.62), m_dark, false, false)
	InteriorVisualUtils.add_cyl(gal, Vector3(-2.08, 1.10, -12.05), 0.016, 0.020, 0.32, _m_stainless, false, false, 8)
	InteriorVisualUtils.add_cyl(gal, Vector3(-2.00, 1.25, -12.05), 0.014, 0.014, 0.16, _m_stainless, false, false, 8).rotation.z = PI * 0.5

	# 2-Burner Marine Range + Steaming Seafood Cooking Pot + Coffee Urn
	InteriorVisualUtils.add_box(gal, Vector3(-1.76, 0.95, -9.75), Vector3(0.68, 0.06, 1.05), m_dark, false, false)
	InteriorVisualUtils.add_cyl(gal, Vector3(-1.76, 1.10, -9.55), 0.19, 0.18, 0.24, _m_stainless, false, false, 14)
	InteriorVisualUtils.add_cyl(gal, Vector3(-1.76, 1.215, -9.55), 0.165, 0.165, 0.02, m_seafood_broth, false, false, 12)
	InteriorVisualUtils.add_cyl(gal, Vector3(-1.76, 1.09, -11.20), 0.13, 0.14, 0.32, _m_stainless, false, false, 12)
	InteriorVisualUtils.add_box(gal, Vector3(-1.62, 1.06, -11.20), Vector3(0.05, 0.06, 0.05), m_red, false, false)

	# Animated soft rising steam wisps above seafood pot (marked no_batch!)
	_steam_puffs.clear()
	_steam_base_pos = Vector3(-1.76, 1.26, -9.55)
	for si in range(3):
		var sm := SphereMesh.new()
		sm.radius = 0.085
		sm.height = 0.14
		sm.radial_segments = 8
		sm.rings = 6
		sm.material = _m_steam_mat
		var pmi := MeshInstance3D.new()
		pmi.name = "SeafoodSteamPuff_%d" % si
		pmi.mesh = sm
		pmi.position = _steam_base_pos + Vector3(0.0, float(si) * 0.15, 0.0)
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pmi.set_meta("no_batch", true)
		gal.add_child(pmi)
		_steam_puffs.append(pmi)

	# Starboard Side: Compact Bolted Submarine Dining Table & Cushioned Booths (x = +1.64, z = -10.50)
	InteriorVisualUtils.add_box(gal, Vector3(1.64, 0.76, -10.50), Vector3(1.10, 0.07, 2.12), _m_wood_light, true, false, "SubMessTable")
	InteriorVisualUtils.add_box(gal, Vector3(1.10, 0.79, -10.50), Vector3(0.03, 0.04, 2.14), _m_stainless, false, false)
	InteriorVisualUtils.add_cyl(gal, Vector3(1.64, 0.37, -10.50), 0.10, 0.16, 0.74, _m_stainless, true, false, 12)
	for bz: float in [-8.75, -12.25]:
		InteriorVisualUtils.add_box(gal, Vector3(1.66, 0.24, bz), Vector3(1.14, 0.48, 0.64), _m_vinyl_navy, true, false)
		var back_z := bz + (0.28 if bz > -10.5 else -0.28)
		InteriorVisualUtils.add_box(gal, Vector3(1.66, 0.72, back_z), Vector3(1.14, 0.56, 0.12), _m_vinyl_navy, false, false)
	for tz: float in [-10.95, -10.05]:
		InteriorVisualUtils.add_box(gal, Vector3(1.56, 0.81, tz), Vector3(0.42, 0.03, 0.34), _m_stainless, false, false)
		InteriorVisualUtils.add_cyl(gal, Vector3(1.52, 0.86, tz), 0.095, 0.075, 0.07, m_white, false, false, 10)
		InteriorVisualUtils.add_cyl(gal, Vector3(1.52, 0.88, tz), 0.08, 0.08, 0.02, m_seafood_broth, false, false, 10)
		InteriorVisualUtils.add_cyl(gal, Vector3(1.88, 0.85, tz), 0.04, 0.04, 0.09, m_white, false, false, 10)

	_register_interactable("cook_meal", "[E] Dùng Bữa Hải Sản Nóng Bếp Tàu Ngầm (+40 Thể lực)", Vector3(-0.95, 1.05, -10.50), 2.8)
	_register_slot("sub_galley_cook", "cook", Vector3(-0.98, 0.0, -9.65), PI * 0.5)
	_register_slot("sub_galley_prep", "patrol_talk", Vector3(-0.98, 0.0, -11.95), PI * 0.5)
	_register_slot("sub_galley_serve", "patrol_talk", Vector3(0.72, 0.0, -10.50), -PI * 0.5)
	_register_slot("sub_galley_mess", "eat_meal", Vector3(1.64, 0.0, -8.82), 0.0, 0.48)


func _build_compartment_5_diesel_electric_bay() -> void:
	# Compartment 5 — Diesel-Electric Engine & Battery Bay (z in [-26.4, -15.5]):
	# Twin 30DG Diesel-Electric Generators + Stern High-Voltage Switchboard + Color-Coded Piping + Battery Hatches!
	var eng := Node3D.new()
	eng.name = "Compartment5_DieselElectricBay"
	add_child(eng)

	# 1. Checkered Battery-Compartment Floor Hatches along center aisle (z = -17.4 .. -24.0)
	for hz: float in [-17.40, -19.55, -21.70, -23.85]:
		InteriorVisualUtils.add_box(eng, Vector3(0.0, 0.012, hz), Vector3(1.22, 0.022, 1.72), _m_battery_hatch, false, false)
		InteriorVisualUtils.add_box(eng, Vector3(0.0, 0.015, hz + 0.84), Vector3(1.24, 0.024, 0.055), _m_hazard_yellow, false, false)
		InteriorVisualUtils.add_box(eng, Vector3(0.0, 0.015, hz - 0.84), Vector3(1.24, 0.024, 0.055), _m_hazard_yellow, false, false)
		InteriorVisualUtils.add_box(eng, Vector3(0.0, 0.026, hz + 0.62), Vector3(0.18, 0.018, 0.045), _m_brass, false, false)
		InteriorVisualUtils.add_box(eng, Vector3(0.0, 0.026, hz - 0.62), Vector3(0.18, 0.018, 0.045), _m_brass, false, false)

	# 2. Twin Industrial-Green 30DG Diesel-Electric Generator Units (Port & Starboard: x = +-1.50, z in [-23.4, -17.8])
	for side_x: float in [-1.0, 1.0]:
		var gx := side_x * 1.50
		var inner_face_x := gx - side_x * 0.60
		var face_yaw := PI * 0.5 if side_x < 0.0 else -PI * 0.5

		InteriorVisualUtils.add_box(eng, Vector3(gx, 0.14, -20.60), Vector3(1.20, 0.28, 5.56), _m_engine_iron, true, false, "DieselBedplate_%s" % ("Port" if side_x < 0.0 else "Stbd"))
		InteriorVisualUtils.add_box(eng, Vector3(gx, 0.78, -19.52), Vector3(1.08, 1.00, 3.24), _m_diesel_green, true, false, "DieselBlock_%s" % ("Port" if side_x < 0.0 else "Stbd"))
		for di in range(4):
			var dz := -18.38 - float(di) * 0.76
			InteriorVisualUtils.add_box(eng, Vector3(inner_face_x + side_x * 0.05, 0.68, dz), Vector3(0.06, 0.44, 0.54), _m_engine_iron, false, false)
			InteriorVisualUtils.add_box(eng, Vector3(inner_face_x + side_x * 0.02, 0.68, dz), Vector3(0.04, 0.08, 0.14), _m_brass, false, false)

		for ci in range(6):
			var cz := -18.22 - float(ci) * 0.52
			InteriorVisualUtils.add_box(eng, Vector3(gx, 1.40, cz), Vector3(0.82, 0.24, 0.36), _m_engine_iron, false, false)
			InteriorVisualUtils.add_cyl(eng, Vector3(gx - side_x * 0.18, 1.56, cz), 0.06, 0.06, 0.14, _m_brass, false, false, 8)
		InteriorVisualUtils.add_cyl(eng, Vector3(gx + side_x * 0.36, 1.56, -19.52), 0.11, 0.11, 3.20, _m_engine_iron, false, false, 12).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(gx + side_x * 0.34, 2.08, -21.02), 0.115, 0.115, 1.05, _m_engine_iron, false, false, 12)
		InteriorVisualUtils.add_cyl(eng, Vector3(gx + side_x * 0.22, 1.58, -21.06), 0.22, 0.22, 0.30, _m_engine_iron, false, false, 12).rotation.z = PI * 0.5

		InteriorVisualUtils.add_cyl(eng, Vector3(gx, 0.86, -21.38), 0.56, 0.56, 0.30, _m_engine_iron, false, false, 16).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(gx, 0.86, -22.36), 0.50, 0.50, 1.66, _m_diesel_green, true, false, 16).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(gx, 0.86, -23.26), 0.48, 0.42, 0.22, _m_engine_iron, false, false, 14).rotation.x = PI * 0.5
		InteriorVisualUtils.add_box(eng, Vector3(gx, 1.46, -22.36), Vector3(0.40, 0.24, 0.60), _m_switchboard_grey, false, false)
		InteriorVisualUtils.add_box(eng, Vector3(gx, 1.60, -22.36), Vector3(0.30, 0.04, 0.50), _m_hazard_yellow, false, false)

		InteriorVisualUtils.add_box(eng, Vector3(inner_face_x + side_x * 0.02, 1.24, -19.85), Vector3(0.08, 0.34, 0.78), _m_switchboard_grey, false, false)
		_add_pressure_gauge(eng, Vector3(inner_face_x - side_x * 0.02, 1.28, -19.62), face_yaw, 0.072, -0.45)
		_add_pressure_gauge(eng, Vector3(inner_face_x - side_x * 0.02, 1.28, -19.85), face_yaw, 0.072,  0.22)
		_add_pressure_gauge(eng, Vector3(inner_face_x - side_x * 0.02, 1.28, -20.08), face_yaw, 0.072, -0.18)
		InteriorVisualUtils.add_box(eng, Vector3(inner_face_x - side_x * 0.03, 1.13, -19.72), Vector3(0.04, 0.06, 0.12), _m_lamp_green, false, false)
		InteriorVisualUtils.add_box(eng, Vector3(inner_face_x - side_x * 0.03, 1.13, -19.98), Vector3(0.04, 0.06, 0.12), _m_lamp_amber, false, false)
		_add_handwheel_valve(eng, Vector3(inner_face_x - side_x * 0.06, 1.02, -18.55), Vector3(0.0, face_yaw, 0.0), 0.125, _m_pipe_red)

		var wall_x := side_x * 2.22
		InteriorVisualUtils.add_cyl(eng, Vector3(wall_x, 1.94, -20.60), 0.044, 0.044, 8.80, _m_pipe_blue, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(wall_x, 1.78, -20.60), 0.040, 0.040, 8.80, _m_pipe_green, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(wall_x, 1.62, -20.60), 0.036, 0.036, 8.80, _m_pipe_yellow, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(wall_x, 1.46, -20.60), 0.032, 0.032, 8.80, _m_pipe_red, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(gx + side_x * 0.34, 1.78, -18.50), 0.034, 0.034, 0.78, _m_pipe_green, false, false, 8).rotation.z = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(gx + side_x * 0.34, 1.62, -19.20), 0.032, 0.032, 0.78, _m_pipe_yellow, false, false, 8).rotation.z = PI * 0.5
		InteriorVisualUtils.add_cyl(eng, Vector3(gx + side_x * 0.34, 1.94, -22.20), 0.038, 0.038, 0.78, _m_pipe_blue, false, false, 8).rotation.z = PI * 0.5

	# 3. Stern High-Voltage Main Electrical Switchboard Cabinet (x = 0.0, z = -25.60, facing +Z forward!)
	InteriorVisualUtils.add_box(eng, Vector3(0.0, 1.08, -25.60), Vector3(3.36, 2.16, 0.72), _m_switchboard_grey, true, false, "HighVoltageSwitchboard")
	InteriorVisualUtils.add_box(eng, Vector3(0.0, 0.06, -25.22), Vector3(3.38, 0.12, 0.08), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(eng, Vector3(0.0, 2.14, -25.22), Vector3(3.38, 0.08, 0.08), _m_hazard_yellow, false, false)
	InteriorVisualUtils.add_box(eng, Vector3(0.0, 0.008, -24.75), Vector3(2.86, 0.016, 0.88), WorldBuilderUtils.get_mat("rubber_black"), false, false)

	for bay_i in range(3):
		var bx := -1.04 + float(bay_i) * 1.04
		InteriorVisualUtils.add_box(eng, Vector3(bx, 1.52, -25.23), Vector3(0.88, 0.94, 0.04), _m_engine_iron, false, false)
		InteriorVisualUtils.add_box(eng, Vector3(bx, 0.60, -25.23), Vector3(0.88, 0.74, 0.04), _m_hull_rib, false, false)
		_add_pressure_gauge(eng, Vector3(bx - 0.22, 1.78, -25.21), 0.0, 0.088, -0.35 + float(bay_i) * 0.25)
		_add_pressure_gauge(eng, Vector3(bx + 0.22, 1.78, -25.21), 0.0, 0.088,  0.42 - float(bay_i) * 0.20)
		for li in range(4):
			var lx := bx - 0.28 + float(li) * 0.185
			var use_amber := (bay_i == 1 and (li == 1 or li == 2)) or (li == 3)
			var lmat: Material = _pulse_amber_mat if (bay_i == 1 and li == 1) else (_m_lamp_amber if use_amber else _m_lamp_green)
			var lamp_box := InteriorVisualUtils.add_box(eng, Vector3(lx, 1.44, -25.20), Vector3(0.085, 0.072, 0.04), lmat, false, false)
			if lmat == _pulse_amber_mat:
				lamp_box.set_meta("no_batch", true)
		for si in range(3):
			var sx := bx - 0.24 + float(si) * 0.24
			InteriorVisualUtils.add_box(eng, Vector3(sx, 1.20, -25.18), Vector3(0.06, 0.14, 0.08), _m_brass if si == 1 else _m_pipe_red, false, false)
		InteriorVisualUtils.add_cyl(eng, Vector3(bx, 2.54, -24.55), 0.040, 0.040, 1.95, _m_brass, false, false, 8).rotation.x = PI * 0.5

	_register_interactable("reactor_check", "[E] Kiểm Tra Máy Phát Diesel-Điện & Giàn Ắc Quy Kilo 636", Vector3(0.0, 1.15, -21.40), 3.6)
	_register_slot("sub_reactor_watch", "examine_med", Vector3(-0.46, 0.0, -19.85), PI * 0.5)
	_register_slot("sub_diesel_stbd", "examine_med", Vector3(0.46, 0.0, -19.85), -PI * 0.5)
	_register_slot("sub_switchboard_check", "patrol_talk", Vector3(0.0, 0.0, -24.15), 0.0)


func _build_cic_sonar_bg() -> Image:
	var img := Image.create(CIC_W, CIC_H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.015, 0.055, 0.085, 1.0))
	_draw_rect_outline(img, 4, 4, CIC_W - 8, CIC_H - 8, Color(0.16, 0.72, 0.82, 1.0), 2)
	img.fill_rect(Rect2i(8, 8, CIC_W - 16, 28), Color(0.04, 0.18, 0.26, 1.0))
	_draw_text_5x7(img, "KILO 636 · HQ-182 HA NOI · CIC SONAR MGK-400EM", 14, 19, Color(0.42, 0.96, 0.92, 1.0))

	var scx := 118
	var scy := 144
	var sr := 78
	_fill_circle(img, scx, scy, sr, Color(0.01, 0.085, 0.065, 1.0))
	var ring_c := Color(0.12, 0.58, 0.42, 1.0)
	_draw_circle_outline(img, scx, scy, 26, ring_c)
	_draw_circle_outline(img, scx, scy, 52, ring_c)
	_draw_circle_outline(img, scx, scy, sr, ring_c)
	img.fill_rect(Rect2i(scx - sr, scy, sr * 2, 1), Color(0.10, 0.44, 0.34, 1.0))
	img.fill_rect(Rect2i(scx, scy - sr, 1, sr * 2), Color(0.10, 0.44, 0.34, 1.0))

	_draw_text_5x7(img, "AC QUY  : 98.4% [DIESEL-DIEN 30DG]", 212, 108, Color(0.34, 0.96, 0.58, 1.0))
	_draw_text_5x7(img, "VU KHI  : 6 ONG 533MM + KLUB-S [SAN SANG]", 212, 130, Color(0.98, 0.86, 0.36, 1.0))
	_draw_text_5x7(img, "AP SUAT : 1.01 ATM · KHI NEN 200 BAR", 212, 152, Color(0.76, 0.90, 0.94, 1.0))
	return img


func _update_cic_screen() -> void:
	if _cic_tex == null or _cic_img == null or _cic_bg == null:
		return
	_cic_img.copy_from(_cic_bg)

	var clock_str := "06:45"
	var sub_pos := BERTH_FALLBACK_XZ
	var sub_depth := _get_sub_depth_m()
	var live_sub := _get_live_submarine()
	if live_sub != null and live_sub is Node3D:
		var gp := (live_sub as Node3D).global_position
		sub_pos = Vector2(gp.x, gp.z)
	elif _game_state != null:
		var sp: Variant = _game_state.get("sub_pos")
		if sp is Vector2:
			sub_pos = sp as Vector2
	if _game_state != null and _game_state.has_method("get_time_string"):
		clock_str = str(_game_state.call("get_time_string"))

	_draw_text_5x7(_cic_img, clock_str, CIC_W - 44, 19, Color(1.0, 0.92, 0.50, 1.0))

	var scx := 118
	var scy := 144
	var sr := 76.0
	var ang := fposmod(_anim_t * 1.35, TAU)
	for ti in range(5):
		var a := ang - float(ti) * 0.075
		var f := (1.0 - float(ti) / 5.0) * 0.55
		var tcol := Color(0.02 + 0.16 * f, 0.14 + 0.72 * f, 0.10 + 0.45 * f, 1.0)
		_draw_line_px(_cic_img, scx, scy, scx + int(round(cos(a) * sr)), scy + int(round(sin(a) * sr)), tcol, 1)
	_draw_line_px(_cic_img, scx, scy, scx + int(round(cos(ang) * sr)), scy + int(round(sin(ang) * sr)), Color(0.50, 1.0, 0.80, 1.0), 2)

	_fill_circle(_cic_img, scx + 36, scy - 28, 3, Color(0.28, 1.0, 0.58, 1.0))
	_fill_circle(_cic_img, scx - 40, scy + 24, 3, Color(1.0, 0.80, 0.25, 1.0))
	_fill_circle(_cic_img, scx + 18, scy + 44, 3, Color(0.32, 0.90, 1.0, 1.0))

	var at_berth := sub_pos.distance_to(BERTH_FALLBACK_XZ) < 28.0
	var depth_tag := "[NOI BEN TAY C2]" if (sub_depth < 1.5 and at_berth) else ("[HAI TRINH NOI]" if sub_depth < 1.5 else "[LAN TUAN TRA]")
	_draw_text_5x7(_cic_img, "VI TRI  : X=%.1f  Z=%.1f" % [sub_pos.x, sub_pos.y], 212, 62, Color(0.86, 0.96, 1.0, 1.0))
	_draw_text_5x7(_cic_img, "DO SAU  : %.1f M  %s" % [sub_depth, depth_tag], 212, 85, Color(0.38, 0.96, 0.94, 1.0))

	for i in range(19):
		var bh := int(round(7.0 + absf(sin(_anim_t * 3.8 + float(i) * 0.52)) * 28.0))
		var col := Color(0.18, 0.88, 0.62, 1.0) if i % 4 != 0 else Color(0.96, 0.78, 0.24, 1.0)
		_cic_img.fill_rect(Rect2i(214 + i * 15, 228 - bh, 10, bh), col)

	_cic_tex.update(_cic_img)


static func _put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_put_px(img, cx + dx, cy + dy, col)


static func _draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var steps := clampi(r * 4, 24, 140)
	for i in range(steps):
		var a := float(i) * (TAU / float(steps))
		_put_px(img, cx + int(round(cos(a) * float(r))), cy + int(round(sin(a) * float(r))), col)


static func _draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color, thick: int = 1) -> void:
	img.fill_rect(Rect2i(x, y, w, thick), col)
	img.fill_rect(Rect2i(x, y + h - thick, w, thick), col)
	img.fill_rect(Rect2i(x, y, thick, h), col)
	img.fill_rect(Rect2i(x + w - thick, y, thick, h), col)


static func _draw_line_px(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int = 1) -> void:
	var dx := absi(x1 - x0)
	var dy := absi(y1 - y0)
	var sx := 1 if x0 < x1 else -1
	var sy := 1 if y0 < y1 else -1
	var err := dx - dy
	var cx := x0
	var cy := y0
	var steps := 0
	var max_steps := dx + dy + 2
	while steps < max_steps:
		_put_px(img, cx, cy, col)
		if thick > 1:
			_put_px(img, cx + 1, cy, col)
			_put_px(img, cx, cy + 1, col)
		if cx == x1 and cy == y1:
			break
		var e2 := err * 2
		if e2 > -dy:
			err -= dy
			cx += sx
		if e2 < dx:
			err += dx
			cy += sy
		steps += 1


static func _draw_text_5x7(img: Image, raw_text: String, x0: int, y0: int, col: Color) -> void:
	var cx := x0
	var up := raw_text.to_upper()
	var n := up.length()
	for i in range(n):
		var ch := up.substr(i, 1)
		if ch == " ":
			cx += 4
			continue
		var rows_v: Variant = FONT_5X7.get(ch, null)
		if rows_v is Array:
			var rows := rows_v as Array
			for r in range(7):
				var bits: int = int(rows[r])
				if bits == 0:
					continue
				for c in range(5):
					if (bits & (1 << (4 - c))) != 0:
						_put_px(img, cx + c, y0 + r, col)
		cx += 6
