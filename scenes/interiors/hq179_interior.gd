extends Node3D
class_name HQ179Interior

## Flagship Guided-Missile Frigate HQ-179 Dinh Tien Hoang (Project 22350)
## Walkable 4-Compartment Below-Deck Interior ("Ky Ham HQ-179 Dinh Tien Hoang (Noi That 4 Khoang)")
## Building ID: "hq179_interior" (#29 in InteriorManager, Visual Layer 1/2 Live-Feed Isolation)
##
## Architecture & Metal iOS 30 FPS Guardrails:
## - 4 spacious interconnected compartments (8.80m wide x 3.20m tall x 52.0m long, Z in [-28.0..+24.0]):
##   * Comp 1 (Z in [-28.0, -14.0]): Combat Information Center (CIC) - 4 Poliment AESA consoles,
##     illuminated tactical table, Live Layer-1 Deck/VLS SubViewport (384x240 @ 8 Hz, cull_mask = 1),
##     Live 2D Poliment AESA / C4ISR Display (Pure CPU 384x240 @ 4 Hz, 0 SubViewport), [E] CIC Integrated
##     Fire Control Panel (all 6 ship weapons + Live Cam), Bridge Companionway Ladder ("exit_to_bridge").
##   * Comp 2 (Z in [-14.0, -1.0]): Weapons & 48-Cell VLS Deck - catwalk flanked by 16 UKSK 3S14
##     + 32 Poliment-Redut floor-to-ceiling vertical canister trunks, LIVE 48-Cell VLS Status Light
##     Board (1 MultiMeshInstance3D DC, use_colors = true, Green = Ready / Red = Expended), spare
##     Paket-NK 324mm torpedo racks & [E] Munitions Resupply Console ("hq179_vls_reload").
##   * Comp 3 (Z in [-1.0, +12.0]): CODAG Engine Room - twin M90FR gas turbine enclosures, twin 10D49
##     cruise diesels, RO55 gearboxes, color-coded piping, 2 spinning propeller shafts driven live by
##     HQ179Vessel EOT/speed, live RPM/Temp gauge board, zero-leak procedural CODAG hum audio,
##     & [E] Engineering Control Console ("hq179_engine_check", +1 Morale once/day).
##   * Comp 4 (Z in [+12.0, +24.0]): Crew Berthing & Captain/Commander Private Cabin - 2-tier naval
##     bunks, crew lockers, mess table, wood-trimmed bulkhead doorway, East Sea chart desk, armchair
##     & hot tea ("hq179_captain_tea"), miniature Project 22350 display model, wardrobe & rest bunk
##     ("hq179_cabin_rest"), and Aft Companionway Exit Door ("exit_to_deck").
## - 6 articulated living crew members (HumanoidRigHelper, Layer 2, cast_shadow = OFF, 0 dynamic lights).
## - ZERO WorldEnvironment node (exposes get_camera_environment()); max 2 shadowless Layer-2 OmniLight3D
##   per compartment (light_cull_mask = 2, shadow_enabled = false); 0 LightmapGI; 0 per-frame allocs.
## - Complete cleanup of SubViewports, textures, CanvasLayer, audio & refs in _exit_tree() -> 0 leaks.
## - Strictly 0 Unicode emojis or non-ASCII arrows.

const ROOM_W: float = 8.80
const ROOM_H: float = 3.20
const WALL_T: float = 0.36
const Z_BOW: float = -28.0
const Z_STERN: float = 24.0

const BULKHEAD_Z: Array[float] = [-14.0, -1.0, 12.0]
const BULKHEAD_LABELS: Array[String] = [
	"Phòng Tác Chiến CIC <-> Hầm Vũ Khí 48 VLS",
	"Hầm Vũ Khí 48 VLS <-> Phòng Máy CODAG",
	"Phòng Máy CODAG <-> Phòng Nghỉ & Hạm Trưởng",
]

const LIVE_FEED_SIZE := Vector2i(384, 240)
const RADAR_W: int = 384
const RADAR_H: int = 240
const LIVE_FEED_INTERVAL: float = 0.125 # 8 Hz Metal mobile throttle (CIC compartment only)
const RADAR_INTERVAL: float = 0.25      # 4 Hz pure CPU Poliment AESA / C4ISR refresh
const TELEMETRY_SYNC_INTERVAL: float = 0.25
const CREW_ANIM_INTERVAL: float = 1.0 / 18.0 # 18 Hz crew animation throttle + compartment culling
const CULL_SYNC_INTERVAL: float = 0.12
const OBS_CAM_FAR: float = 11000.0

const RADAR_FONT_5X7: Dictionary = {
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
	"-": [0x00, 0x00, 0x00, 0x1F, 0x00, 0x00, 0x00],
	"/": [0x01, 0x02, 0x02, 0x04, 0x08, 0x08, 0x10],
	"·": [0x00, 0x00, 0x00, 0x04, 0x00, 0x00, 0x00],
}

const MAX_SPEED_KMH: float = 54.6
const MAX_ONIKS: int = 8
const MAX_KALIBR: int = 8
const MAX_9M96E2: int = 16
const MAX_9M96D: int = 16
const MAX_130MM: int = 60
const MAX_CIWS: int = 12
const MAX_TORP: int = 8

@export var default_variant: String = "hq179_interior"

var _building_id: String = "hq179_interior"
var _built_variant_id: String = ""
var _building_name: String = "Kỳ Hạm HQ-179 Đinh Tiên Hoàng (Nội Thất 4 Khoang)"

var _room_root: Node3D = null
var _spawn_point: Marker3D = null
var _camera_env: Environment = null

var _game_state: Node = null
var _hq179_ref: Node = null
var _c4isr_ref: Node = null
var _missile_sim_ref: Node = null
var _player_ref: Node = null
var _hud_ref: Node = null
var _ref_scan_timer: float = 0.0

var _activity_slots: Array[Dictionary] = []
var _interactables: Array[Dictionary] = []
var _led_mats: Array[StandardMaterial3D] = []
var _owned_materials: Array[StandardMaterial3D] = []
var _screen_mats: Array[StandardMaterial3D] = []
var _screen_meshes: Array[MeshInstance3D] = []

# 3 Openable Armored Watertight Bulkhead Doors (start OPEN = true so player walks all 4 rooms freely)
var _door_open: Array[bool] = [true, true, true]
var _door_slide: Array[float] = [1.0, 1.0, 1.0]
var _door_panels: Array[Node3D] = []
var _door_colliders: Array[CollisionShape3D] = []
var _door_lamp_mats: Array[StandardMaterial3D] = []

# Live Layer-1 Deck/VLS Wall Screen SubViewport (384x240 @ 8 Hz, cull_mask = 1)
var _live_vp: SubViewport = null
var _live_cam: Camera3D = null
var _live_feed_accum: float = 0.0
var _live_feed_init_frames: int = 0
var _live_feed_paused: bool = false
var _wall_header_label: Label3D = null
var _wall_footer_label: Label3D = null
var _wall_status_dot_mat: StandardMaterial3D = null

# Live Procedural 2D 5P-20K Poliment AESA / C4ISR Wall & Console Screen (Pure CPU 384x240 @ 4 Hz, 0 SubViewport -> -10 MB VRAM!)
var _radar_bg: Image = null
var _radar_img: Image = null
var _radar_tex: ImageTexture = null
var _radar_mat: StandardMaterial3D = null
var _radar_accum: float = 0.0
var _sandtable_sweep_arm: Node3D = null

# Compartment Z-Based Culling for Lights, Live SubViewport & 6 Living Crew (18 Hz)
var _comp_lights: Array[Array] = [] # 4 buckets x 2 OmniLight3D
var _active_comp_idx: int = -1
var _cull_accum: float = 0.0
var _crew_anim_accum: float = 0.0

# Compartment 2: 1-DC 48-Cell Live VLS Status Light Board (MultiMeshInstance3D)
var _vls_board_mm: MultiMeshInstance3D = null
var _vls_board_label: Label3D = null
var _last_vls_ammo_hash: int = -1
var _drill_reload_armed_t: float = 0.0

# Compartment 3: CODAG Spinning Propeller Shafts, Live RPM/Temp Bars & Procedural Engine Hum
var _shaft_port: Node3D = null
var _shaft_stbd: Node3D = null
var _shaft_angle: float = 0.0
var _rpm_bar_l: MeshInstance3D = null
var _rpm_bar_r: MeshInstance3D = null
var _temp_bar_l: MeshInstance3D = null
var _temp_bar_r: MeshInstance3D = null
var _codag_gauge_label: Label3D = null
var _codag_audio: AudioStreamPlayer = null
static var _cached_codag_room_wav: AudioStreamWAV = null
var _engine_check_day: int = -1
var _captain_tea_morale_day: int = -1

# 6 Articulated Living Crew Members (HumanoidRigHelper, Layer 2, cast_shadow = OFF)
var _crew_entries: Array[Dictionary] = []

# CIC Integrated Fire Control UI (CanvasLayer, layer = 36) & Layer-1 Fullscreen Observation Camera
var _obs_cam: Camera3D = null
var _obs_cam_angle: int = 0 # 0 = Bow VLS & 130mm deck, 1 = Port Paket-NK torpedo bay
var _fire_ctrl_layer: CanvasLayer = null
var _fire_safe_root: Control = null
var _panel_backdrop: ColorRect = null
var _panel_card: PanelContainer = null
var _panel_title_lbl: Label = null
var _panel_lbl_sub: Label = null
var _panel_lbl_status: Label = null
var _panel_close_btn: Button = null
var _btn_live_cam_toggle: Button = null
var _btn_watch_deck: Button = null
var _weapon_buttons: Dictionary = {} # weapon_id -> Button
var _live_cam_bar: Control = null
var _live_cam_top_badge: PanelContainer = null
var _live_cam_tr_hb: HBoxContainer = null
var _live_cam_bot_hb: HBoxContainer = null
var _live_cam_badge_lbl: Label = null
var _live_cam_angle_btn: Button = null
var _live_cam_return_btn: Button = null
var _live_cam_quick_btns: Dictionary = {}

var _fire_panel_open: bool = false
var _cic_live_cam_active: bool = false
var _cic_live_cam_enabled: bool = true
var _was_ship_chase_active: bool = false
var _saved_hud_mode: String = "foot"

var _style_glass: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active: StyleBoxFlat = null
var _style_orange: StyleBoxFlat = null
var _style_gold: StyleBoxFlat = null
var _style_danger: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null

# Cached zero-alloc telemetry values
var _anim_time: float = 0.0
var _tel_sync_accum: float = 0.0
var _cached_speed_kmh: float = 0.0
var _cached_heading_deg: float = 180.0
var _cached_eot_norm: float = 0.0
var _cached_eot_label: String = "STOP"
var _cached_ukc_m: float = 13.3
var _cached_depth_m: float = 17.8
var _cached_at_berth: bool = true
var _cached_ammo_oniks: int = MAX_ONIKS
var _cached_ammo_kalibr: int = MAX_KALIBR
var _cached_ammo_9m96e2: int = MAX_9M96E2
var _cached_ammo_9m96d: int = MAX_9M96D
var _cached_ammo_130mm: int = MAX_130MM
var _cached_ammo_ciws: int = MAX_CIWS
var _cached_ammo_torp: int = MAX_TORP
var _cached_ship_pos: Vector3 = Vector3(433.0, 0.0, 65.0)
var _cached_ship_yaw: float = PI
var _cached_air_tracks: int = 0
var _cached_sea_tracks: int = 0
var _last_btn_ammo_key: String = ""

# Shared Matte PBR Materials (minimal count -> batchable into few Metal Draw Calls!)
var _m_deck_steel: StandardMaterial3D = null
var _m_deck_catwalk: StandardMaterial3D = null
var _m_wood_floor: StandardMaterial3D = null
var _m_wall_cic: StandardMaterial3D = null
var _m_wall_tech: StandardMaterial3D = null
var _m_wall_cabin: StandardMaterial3D = null
var _m_dado_navy: StandardMaterial3D = null
var _m_rib_steel: StandardMaterial3D = null
var _m_ceiling_dark: StandardMaterial3D = null
var _m_console_body: StandardMaterial3D = null
var _m_vls_uksk: StandardMaterial3D = null
var _m_vls_redut: StandardMaterial3D = null
var _m_turbine_teal: StandardMaterial3D = null
var _m_diesel_green: StandardMaterial3D = null
var _m_iron_dark: StandardMaterial3D = null
var _m_shaft_steel: StandardMaterial3D = null
var _m_wood_mahogany: StandardMaterial3D = null
var _m_wood_birch: StandardMaterial3D = null
var _m_fabric_navy: StandardMaterial3D = null
var _m_fabric_white: StandardMaterial3D = null
var _m_leather_dark: StandardMaterial3D = null
var _m_pipe_blue: StandardMaterial3D = null
var _m_pipe_green: StandardMaterial3D = null
var _m_pipe_yellow: StandardMaterial3D = null
var _m_pipe_red: StandardMaterial3D = null
var _m_glass_clear: StandardMaterial3D = null
var _m_cyan_glow: StandardMaterial3D = null
var _m_blue_trim: StandardMaterial3D = null
var _m_green_glow: StandardMaterial3D = null
var _m_amber_glow: StandardMaterial3D = null
var _m_red_glow: StandardMaterial3D = null
var _m_led_white: StandardMaterial3D = null
var _m_led_warm: StandardMaterial3D = null
var _m_gauge_glow: StandardMaterial3D = null


# ==============================================================================
# LIFECYCLE & SHARED INTERIOR MANAGER CONTRACT
# ==============================================================================

func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")
	if _building_id.is_empty():
		_building_id = default_variant if not default_variant.is_empty() else "hq179_interior"
	if _built_variant_id.is_empty():
		_build_current_variant()
	_build_cic_obs_camera_and_ui()
	_init_codag_audio()
	_refresh_world_refs()
	_apply_compartment_culling(0, true) # Spawn is in Comp 0 (CIC)
	_sync_ship_telemetry()
	_sync_vls_board()
	_sync_live_feed(true)
	_sync_radar_display()
	set_process(true)
	set_process_unhandled_input(true)


func _exit_tree() -> void:
	# Cleanly close live cam / fire control overlay and restore Layer 2 / modal flags if needed
	if _cic_live_cam_active or _fire_panel_open:
		_force_cleanup_cic_ui_on_exit()

	_live_feed_paused = false
	_detach_viewport_resources()

	if _codag_audio != null and is_instance_valid(_codag_audio):
		_codag_audio.stop()
		_codag_audio.stream = null
	_codag_audio = null

	if _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.current = false
	_obs_cam = null

	if _fire_ctrl_layer != null and is_instance_valid(_fire_ctrl_layer):
		var vp := get_viewport()
		if vp != null and vp.size_changed.is_connected(_refresh_fire_ui_layout):
			vp.size_changed.disconnect(_refresh_fire_ui_layout)
		if _game_state != null and _game_state.has_signal("settings_changed") and _game_state.settings_changed.is_connected(_refresh_fire_ui_layout):
			_game_state.settings_changed.disconnect(_refresh_fire_ui_layout)
		_fire_ctrl_layer.queue_free()
	_fire_ctrl_layer = null
	_fire_safe_root = null
	_panel_backdrop = null
	_panel_card = null
	_panel_title_lbl = null
	_panel_lbl_sub = null
	_panel_lbl_status = null
	_panel_close_btn = null
	_btn_live_cam_toggle = null
	_btn_watch_deck = null
	_live_cam_bar = null
	_live_cam_top_badge = null
	_live_cam_tr_hb = null
	_live_cam_bot_hb = null
	_live_cam_badge_lbl = null
	_live_cam_angle_btn = null
	_live_cam_return_btn = null
	_weapon_buttons.clear()
	_live_cam_quick_btns.clear()

	if _vls_board_mm != null and is_instance_valid(_vls_board_mm):
		_vls_board_mm.multimesh = null
		_vls_board_mm.material_override = null
	_vls_board_mm = null
	_vls_board_label = null

	for mat: StandardMaterial3D in _owned_materials:
		if mat != null:
			mat.albedo_texture = null
			mat.normal_texture = null
			mat.roughness_texture = null
			mat.emission_texture = null
	_owned_materials.clear()
	_led_mats.clear()
	_door_lamp_mats.clear()
	_door_panels.clear()
	_door_colliders.clear()
	_comp_lights.clear()
	_crew_entries.clear()
	_activity_slots.clear()
	_interactables.clear()

	_camera_env = null
	_sandtable_sweep_arm = null
	_spawn_point = null
	_shaft_port = null
	_shaft_stbd = null
	_rpm_bar_l = null
	_rpm_bar_r = null
	_temp_bar_l = null
	_temp_bar_r = null
	_codag_gauge_label = null
	_live_vp = null
	_live_cam = null
	_radar_bg = null
	_radar_img = null
	_radar_tex = null
	_radar_mat = null
	_wall_header_label = null
	_wall_footer_label = null
	_wall_status_dot_mat = null

	_hq179_ref = null
	_c4isr_ref = null
	_missile_sim_ref = null
	_player_ref = null
	_hud_ref = null
	_game_state = null


func _unhandled_input(event: InputEvent) -> void:
	if not (_cic_live_cam_active or _fire_panel_open):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if kc == KEY_ESCAPE:
			if _cic_live_cam_active:
				exit_cic_live_cam()
			elif _fire_panel_open:
				_close_fire_panel()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.08)
	_anim_time += dt

	if _drill_reload_armed_t > 0.0:
		_drill_reload_armed_t = maxf(0.0, _drill_reload_armed_t - dt)

	# Periodic lazy ref cache refresh (every 2s -> 0 per-frame scene scans)
	_ref_scan_timer -= dt
	if _ref_scan_timer <= 0.0:
		_ref_scan_timer = 2.0
		_refresh_world_refs()

	# Throttled ship telemetry + 48-cell VLS + CODAG gauge sync (4 Hz, 0 heap allocs)
	_tel_sync_accum += dt
	if _tel_sync_accum >= TELEMETRY_SYNC_INTERVAL:
		_tel_sync_accum = 0.0
		_sync_ship_telemetry()
		_sync_vls_board()
		_sync_codag_gauges()
		if _fire_panel_open or _cic_live_cam_active:
			_sync_fire_panel_readout()

	# Layer-1 CIC Live Observation Camera update (follows live moving HQ-179!)
	if _cic_live_cam_active:
		_step_cic_live_observation(dt)
		_update_codag_audio(dt)
		return

	# Compartment Z-based light, SubViewport & crew culling (~8 Hz, 0 allocations)
	_cull_accum += dt
	if _cull_accum >= CULL_SYNC_INTERVAL:
		_cull_accum = 0.0
		_apply_compartment_culling(_resolve_player_comp_idx(), false)

	# Animate the 3 Openable Watertight Bulkhead Sliding Doors (with anti-trap safety guard)
	for i: int in range(3):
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
				_door_panels[i].position.x = lerpf(0.0, 1.88, cur)
			if i < _door_colliders.size() and _door_colliders[i] != null:
				_door_colliders[i].disabled = (cur > 0.35)

	# CIC Tactical Table sweep bar & server LEDs (Comp 0 CIC only)
	if _active_comp_idx == 0:
		if _sandtable_sweep_arm != null and is_instance_valid(_sandtable_sweep_arm):
			_sandtable_sweep_arm.rotation.y = fposmod(_sandtable_sweep_arm.rotation.y + dt * 1.45, TAU)
		for li: int in range(_led_mats.size()):
			var lmat := _led_mats[li]
			if lmat != null:
				var wave := 0.5 + 0.5 * sin(_anim_time * (2.2 + float(li) * 0.7) + float(li) * 1.4)
				lmat.emission_energy_multiplier = 1.10 + wave * 1.35

	# Compartment 3: Live Spinning CODAG Propeller Shafts (only while in/adjacent to Comp 2 Engine Room)
	if _active_comp_idx >= 1 and _active_comp_idx <= 3:
		var eng_load := clampf(maxf(absf(_cached_eot_norm), absf(_cached_speed_kmh) / MAX_SPEED_KMH), 0.0, 1.0)
		var shaft_rps := 0.65 + eng_load * 11.5
		var dir_sign := -1.0 if _cached_eot_norm < -0.05 else 1.0
		_shaft_angle = fposmod(_shaft_angle + dt * shaft_rps * dir_sign, TAU)
		if _shaft_port != null and is_instance_valid(_shaft_port):
			_shaft_port.rotation.z = _shaft_angle
		if _shaft_stbd != null and is_instance_valid(_shaft_stbd):
			_shaft_stbd.rotation.z = -_shaft_angle

	# Dynamic procedural CODAG Engine Room hum modulation
	_update_codag_audio(dt)

	# Animate 6 Living Naval Crew Members throttled to 18 Hz + compartment culling!
	_crew_anim_accum += dt
	if _crew_anim_accum >= CREW_ANIM_INTERVAL:
		var crew_dt := _crew_anim_accum
		_crew_anim_accum = 0.0
		for ci: int in range(_crew_entries.size()):
			var ce: Dictionary = _crew_entries[ci]
			var c_comp: int = int(ce.get("comp_idx", 0))
			if absi(c_comp - _active_comp_idx) > 1:
				continue
			var rig: Dictionary = ce["rig"] as Dictionary
			if rig.is_empty():
				continue
			var pose_name: String = str(ce["pose"])
			var phase_off: float = float(ce["phase"])
			var seat_h: float = float(ce["seat_h"])
			HumanoidRigHelper.apply_pose(rig, pose_name, _anim_time + phase_off, 0.0, 0.22, 0.0, 0.0, 0.0, 0.0, seat_h, crew_dt)

	# Throttled CIC Displays (8 Hz Layer-1 Deck SubViewport + 4 Hz CPU Poliment AESA) — ONLY while inside Comp 0 CIC!
	if not _live_feed_paused and _active_comp_idx == 0:
		_live_feed_accum += dt
		if _live_feed_init_frames < 3 or _live_feed_accum >= LIVE_FEED_INTERVAL:
			_live_feed_accum = 0.0
			if _live_feed_init_frames < 3:
				_live_feed_init_frames += 1
			_sync_live_feed(false)

		_radar_accum += dt
		if _radar_accum >= RADAR_INTERVAL:
			_radar_accum = 0.0
			_sync_radar_display()


# ==============================================================================
# MANDATORY INTERIOR MANAGER & CROSS-WORKER CONTRACT METHODS
# ==============================================================================

func configure_room(building_id: String) -> void:
	configure_variant(building_id)


func configure_variant(building_id: String) -> void:
	var norm := building_id.strip_edges().to_lower()
	if norm.is_empty():
		norm = "hq179_interior"
	_building_id = norm
	if _built_variant_id == norm and _room_root != null:
		return
	_build_current_variant()
	_apply_compartment_culling(0, true)
	if is_inside_tree():
		_sync_ship_telemetry()
		_sync_vls_board()
		_sync_live_feed(true)
		_sync_radar_display()


func get_building_id() -> String:
	return _building_id if not _building_id.is_empty() else "hq179_interior"


func get_building_name() -> String:
	return _building_name


func get_spawn_transform() -> Transform3D:
	if _spawn_point != null and is_instance_valid(_spawn_point):
		return _spawn_point.transform
	return Transform3D(Basis.IDENTITY, Vector3(-1.35, 0.08, -16.50))


func get_camera_environment() -> Environment:
	return _camera_env


func set_live_feed_paused(paused: bool) -> void:
	_live_feed_paused = paused
	if paused:
		if _live_vp != null and is_instance_valid(_live_vp):
			_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_live_feed_accum = 0.0
		_radar_accum = 0.0
		if is_inside_tree() and _active_comp_idx == 0:
			_sync_live_feed(true)
			_sync_radar_display()


func _resolve_player_comp_idx() -> int:
	if _player_ref == null or not is_instance_valid(_player_ref):
		return _active_comp_idx if _active_comp_idx >= 0 else 0
	if not (_player_ref is Node3D):
		return 0
	var lz := to_local((_player_ref as Node3D).global_position).z
	if lz < -13.5:
		return 0
	elif lz < -1.0:
		return 1
	elif lz < 12.0:
		return 2
	return 3


func _apply_compartment_culling(comp_idx: int, force_now: bool) -> void:
	var changed := (comp_idx != _active_comp_idx)
	if not changed and not force_now:
		return
	var was_in_cic := (_active_comp_idx == 0)
	_active_comp_idx = comp_idx

	# Cull OmniLight3Ds by compartment Z (2 lights in active compartment + 1 nearest border light across open bulkhead)
	for ci: int in range(_comp_lights.size()):
		var bucket: Array = _comp_lights[ci]
		for li: int in range(bucket.size()):
			var lt: OmniLight3D = bucket[li] as OmniLight3D
			if lt == null or not is_instance_valid(lt):
				continue
			var on := false
			if ci == comp_idx:
				on = true
			elif ci == comp_idx - 1 and li == 1:
				var d_idx := comp_idx - 1
				on = (d_idx < 0 or d_idx >= _door_open.size() or _door_open[d_idx])
			elif ci == comp_idx + 1 and li == 0:
				var d_idx := comp_idx
				on = (d_idx < 0 or d_idx >= _door_open.size() or _door_open[d_idx])
			lt.visible = on

	# Cull distant crew rigs outside current + adjacent compartments (0 DC for unseen crew!)
	for ce: Dictionary in _crew_entries:
		var c_node: Node3D = ce.get("node", null) as Node3D
		if c_node != null and is_instance_valid(c_node):
			c_node.visible = (absi(int(ce.get("comp_idx", 0)) - comp_idx) <= 1)

	# Pause Layer-1 3D live deck SubViewport immediately when walking out of CIC!
	if comp_idx != 0:
		if _live_vp != null and is_instance_valid(_live_vp):
			_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif not was_in_cic and not _live_feed_paused and is_inside_tree():
		_live_feed_accum = 0.0
		_radar_accum = 0.0
		_sync_live_feed(true)
		_sync_radar_display()


func get_activity_slots() -> Array[Dictionary]:
	return _activity_slots


func get_interactables() -> Array[Dictionary]:
	return _interactables


func is_cic_live_cam_active() -> bool:
	return _cic_live_cam_active or _fire_panel_open


func exit_cic_live_cam() -> void:
	if not _cic_live_cam_active and not _fire_panel_open:
		return
	var was_live := _cic_live_cam_active
	_cic_live_cam_active = false
	_fire_panel_open = false
	_was_ship_chase_active = false

	# Cancel any active ship VLS missile chase cam cleanly
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("cancel_ship_missile_cam"):
		_missile_sim_ref.call("cancel_ship_missile_cam")

	if _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.current = false

	if _fire_ctrl_layer != null and is_instance_valid(_fire_ctrl_layer):
		_fire_ctrl_layer.visible = false
	if _panel_backdrop != null:
		_panel_backdrop.visible = false
	if _panel_card != null:
		_panel_card.visible = false
	if _live_cam_bar != null:
		_live_cam_bar.visible = false

	if _game_state != null:
		if _game_state.has_method("pop_modal"):
			_game_state.call("pop_modal", "hq179_int_fire")
		else:
			_game_state.set("modal_open", false)

	if was_live:
		var im := get_node_or_null("/root/InteriorManager")
		if im != null and im.has_method("set_external_uav_pilot_view"):
			im.call("set_external_uav_pilot_view", false)
		if _player_ref != null and is_instance_valid(_player_ref):
			_player_ref.set("suppress_weather_hotkey_g", false)
			if _player_ref.has_method("set_player_active"):
				_player_ref.call("set_player_active", true)
		if _hud_ref != null and is_instance_valid(_hud_ref):
			if _hud_ref.has_method("set_hud_mode"):
				_hud_ref.call("set_hud_mode", _saved_hud_mode if not _saved_hud_mode.is_empty() else "foot")
			if _hud_ref.has_method("set_interior_mode"):
				_hud_ref.call("set_interior_mode", true)
		set_live_feed_paused(false)


func interact(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func perform_interaction(action_id: String) -> Dictionary:
	return trigger_room_interact(action_id)


func trigger_room_interact(action_id: String) -> Dictionary:
	if action_id.begins_with("watertight_door_"):
		var num := int(action_id.trim_prefix("watertight_door_"))
		var idx := num - 1
		if idx >= 0 and idx < 3:
			if _door_open[idx] and _is_player_in_doorway(idx):
				return _make_interact_res("Hãy bước qua ngưỡng cửa kín nước trước khi đóng!")
			_door_open[idx] = not _door_open[idx]
			_set_door_lamp_state(idx, _door_open[idx])
			_apply_compartment_culling(_active_comp_idx if _active_comp_idx >= 0 else 0, true)
			if AudioManager != null and AudioManager.has_method("play_door_sound"):
				AudioManager.call("play_door_sound", _door_open[idx])
			var state_vi := "MỞ" if _door_open[idx] else "ĐÓNG KÍN NƯỚC"
			return _make_interact_res("Cửa Kín Nước #%d (%s): Đã %s!" % [num, BULKHEAD_LABELS[idx], state_vi])

	match action_id:
		"exit_to_bridge":
			exit_cic_live_cam()
			return {
				"action": "exit_hq179_interior",
				"return_spot": "bridge",
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"morale_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"exit_to_deck":
			exit_cic_live_cam()
			return {
				"action": "exit_hq179_interior",
				"return_spot": "deck",
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"morale_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"exit_to_island":
			exit_cic_live_cam()
			return {
				"action": "exit_hq179_interior",
				"return_spot": "bridge",
				"toast": "",
				"modal": "",
				"stamina_delta": 0.0,
				"morale_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"hq179_cic_fire_control":
			_open_fire_panel()
			return _make_interact_res("")
		"hq179_vls_reload":
			return _handle_vls_reload()
		"hq179_engine_check":
			return _handle_engine_check()
		"hq179_captain_tea":
			return _handle_captain_tea()
		"hq179_cabin_rest":
			return {
				"action": "",
				"toast": "Chọn khung giờ nghỉ ngơi tại Phòng Riêng Hạm Trưởng HQ-179...",
				"modal": "sleep_picker",
				"stamina_delta": 0.0,
				"morale_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		"hq179_cabin_wardrobe":
			return {
				"action": "",
				"toast": "Mở Tủ Quân Phục Sĩ Quan Kỳ Hạm HQ-179 Đinh Tiên Hoàng...",
				"modal": "outfit_picker",
				"stamina_delta": 0.0,
				"morale_delta": 0.0,
				"buff_name": "",
				"portal_target": "",
			}
		_:
			return _make_interact_res("Đã kiểm tra khu vực tác chiến Kỳ Hạm HQ-179 Đinh Tiên Hoàng.")


func _make_interact_res(toast_msg: String) -> Dictionary:
	return {
		"action": "",
		"toast": toast_msg,
		"modal": "",
		"stamina_delta": 0.0,
		"morale_delta": 0.0,
		"buff_name": "",
		"portal_target": "",
	}


# ==============================================================================
# INTERACTABLE ACTION HANDLERS (VLS RESUPPLY, CODAG CHECK, CAPTAIN TEA)
# ==============================================================================

func _handle_vls_reload() -> Dictionary:
	_refresh_world_refs()
	_sync_ship_telemetry()
	if _hq179_ref == null or not is_instance_valid(_hq179_ref):
		return _make_interact_res("[HẦM VLS] Không kết nối được bảng đạn dược Kỳ Hạm HQ-179.")

	var full_now := (
		_cached_ammo_oniks >= MAX_ONIKS
		and _cached_ammo_kalibr >= MAX_KALIBR
		and _cached_ammo_9m96e2 >= MAX_9M96E2
		and _cached_ammo_9m96d >= MAX_9M96D
		and _cached_ammo_130mm >= MAX_130MM
		and _cached_ammo_ciws >= MAX_CIWS
		and _cached_ammo_torp >= MAX_TORP
	)
	if full_now:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
		return _make_interact_res("[HẦM VLS HQ-179] Toàn bộ 48 ống VLS (8 Oniks · 8 Kalibr · 32 Redut), 60 đạn 130mm, 12 CIWS & 8 ngư lôi Paket-NK đang ĐẦY CƠ SỐ SẴN SÀNG!")

	var pier_dist := Vector2(_cached_ship_pos.x - 433.0, _cached_ship_pos.z - 65.0).length()
	if _cached_at_berth or pier_dist <= 125.0:
		if _hq179_ref.has_method("reload_all_weapons"):
			_hq179_ref.call("reload_all_weapons", true)
		_drill_reload_armed_t = 0.0
		_sync_ship_telemetry()
		_sync_vls_board()
		if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
			AudioManager.call("play_radar_lock_tone")
		return _make_interact_res("[HẬU CẦN CẢNG] Cần cẩu Cầu Cảng Kỳ Hạm HQ-179 đã tái nạp đầy 48 ống VLS, 60 đạn 130mm, 12 CIWS & 8 ngư lôi Paket-NK!")

	if _drill_reload_armed_t > 0.0:
		_drill_reload_armed_t = 0.0
		if _hq179_ref.has_method("reload_all_weapons"):
			_hq179_ref.call("reload_all_weapons", true)
		_sync_ship_telemetry()
		_sync_vls_board()
		if AudioManager != null and AudioManager.has_method("play_radar_lock_tone"):
			AudioManager.call("play_radar_lock_tone")
		return _make_interact_res("[DIỄN TẬP VLS] Đã tái nạp cơ số diễn tập nhanh ngoài khơi (48/48 VLS · 60 130mm · 12 CIWS · 8 Paket-NK)!")

	_drill_reload_armed_t = 12.0
	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")
	var pier_dist_txt: String = GameState.format_distance_metric(pier_dist) if (GameState != null and GameState.has_method("format_distance_metric")) else ("%.0f m" % pier_dist)
	return _make_interact_res("[HẬU CẦN VLS] Tàu đang ngoài khơi (cách Cầu Cảng Kỳ Hạm %s) — cần cập Cầu Cảng HQ-179 để cẩu nạp chính quy. Nhấn [E] lần nữa trong 12s để tái nạp diễn tập nhanh!" % pier_dist_txt)


func _handle_engine_check() -> Dictionary:
	_refresh_world_refs()
	_sync_ship_telemetry()
	var load_f := clampf(maxf(absf(_cached_eot_norm), absf(_cached_speed_kmh) / MAX_SPEED_KMH), 0.0, 1.0)
	var diesel_rpm := int(round(480.0 + minf(load_f, 0.55) * 920.0))
	var turbine_active := load_f > 0.42
	var turbine_rpm := int(round(lerpf(0.0, 3600.0, clampf((load_f - 0.35) / 0.65, 0.0, 1.0)))) if turbine_active else 0
	var exhaust_c := int(round(lerpf(215.0, 565.0, load_f)))
	var shaft_mw := lerpf(1.2, 48.0, load_f * load_f)

	var dc_v: Variant = _game_state.get("day_count") if _game_state != null else 1
	var cur_day: int = int(dc_v) if dc_v != null else 1
	var m_delta := 0.0
	var bonus_str := ""
	if _engine_check_day != cur_day:
		_engine_check_day = cur_day
		m_delta = 1.0
		bonus_str = " (+1 Tinh thần)"

	if AudioManager != null and AudioManager.has_method("play_ui_click"):
		AudioManager.call("play_ui_click")

	var mode_txt := "CODAG HỖN HỢP (2x M90FR + 2x 10D49)" if turbine_active else "HÀNH TRÌNH DIESEL (2x 10D49)"
	var msg := "[PHÒNG MÁY CODAG] %s · M90FR: %d RPM · 10D49: %d RPM · Khí xả: %d C · Trục chân vịt: %.1f MW (%.1f km/h).%s" % [
		mode_txt, turbine_rpm, diesel_rpm, exhaust_c, shaft_mw, _cached_speed_kmh, bonus_str
	]
	return {
		"action": "",
		"toast": msg,
		"modal": "",
		"stamina_delta": 0.0,
		"morale_delta": m_delta,
		"buff_name": "",
		"portal_target": "",
	}


func _handle_captain_tea() -> Dictionary:
	var dc_v: Variant = _game_state.get("day_count") if _game_state != null else 1
	var cur_day: int = int(dc_v) if dc_v != null else 1
	var m_delta := 0.0
	var bonus_txt := "+35 Thể lực"
	if _captain_tea_morale_day != cur_day:
		_captain_tea_morale_day = cur_day
		m_delta = 3.0
		bonus_txt = "+35 Thể lực · +3 Tinh thần"
	return {
		"action": "",
		"toast": "[PHÒNG HẠM TRƯỞNG HQ-179] Thủ Trưởng thưởng trà nóng ngắm hải đồ Biển Đông! (%s)" % bonus_txt,
		"modal": "",
		"stamina_delta": 35.0,
		"morale_delta": m_delta,
		"buff_name": "Trà Nóng Kỳ Hạm HQ-179 (+10% Thể lực)",
		"portal_target": "",
	}


# ==============================================================================
# CLEAN BUILD & RESOURCE TEARDOWN
# ==============================================================================

func _detach_viewport_resources() -> void:
	if _live_vp != null and is_instance_valid(_live_vp):
		_live_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _radar_mat != null:
		_radar_mat.albedo_texture = null
		_radar_mat.emission_texture = null
	for mat: StandardMaterial3D in _screen_mats:
		if mat != null:
			mat.albedo_texture = null
			mat.emission_texture = null
	_screen_mats.clear()
	for mi: MeshInstance3D in _screen_meshes:
		if mi != null and is_instance_valid(mi):
			mi.material_override = null
			if mi.mesh is PrimitiveMesh:
				(mi.mesh as PrimitiveMesh).material = null
			mi.mesh = null
	_screen_meshes.clear()
	_radar_bg = null
	_radar_img = null
	_radar_tex = null
	_radar_mat = null


func _clear_previous_room() -> void:
	_live_feed_paused = false
	_detach_viewport_resources()
	_activity_slots.clear()
	_interactables.clear()
	_led_mats.clear()
	_door_lamp_mats.clear()
	_door_panels.clear()
	_door_colliders.clear()
	_comp_lights.clear()
	_crew_entries.clear()
	_active_comp_idx = -1
	_door_open = [true, true, true]
	_door_slide = [1.0, 1.0, 1.0]
	_spawn_point = null
	_sandtable_sweep_arm = null
	_vls_board_mm = null
	_vls_board_label = null
	_shaft_port = null
	_shaft_stbd = null
	_rpm_bar_l = null
	_rpm_bar_r = null
	_temp_bar_l = null
	_temp_bar_r = null
	_codag_gauge_label = null
	_camera_env = null
	_live_vp = null
	_live_cam = null
	_wall_header_label = null
	_wall_footer_label = null
	_wall_status_dot_mat = null
	_live_feed_init_frames = 0
	_last_vls_ammo_hash = -1
	if _room_root != null and is_instance_valid(_room_root):
		if _room_root.get_parent() == self:
			remove_child(_room_root)
		_room_root.queue_free()
	_room_root = null


func _build_current_variant() -> void:
	_clear_previous_room()
	if _building_id.is_empty():
		_building_id = "hq179_interior"
	_built_variant_id = _building_id
	_building_name = "Kỳ Hạm HQ-179 Đinh Tiên Hoàng (Nội Thất 4 Khoang)"

	_room_root = Node3D.new()
	_room_root.name = "RoomRoot_hq179_interior"
	add_child(_room_root)

	_init_materials()
	_setup_camera_environment_and_lights()
	_build_hull_shell_and_ceiling()
	_build_three_watertight_bulkhead_doors()
	_build_comp1_cic()
	_build_comp2_vls_weapons_bay()
	_build_comp3_codag_engine_room()
	_build_comp4_crew_and_captain_cabin()
	_spawn_six_living_crew()

	WorldBuilderUtils.batch_static_meshes(_room_root)
	_enforce_layer2_and_no_shadows(_room_root)


func _enforce_layer2_and_no_shadows(node: Node) -> void:
	if node == null or not is_instance_valid(node) or node is SubViewport:
		return
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = 2
	if node is Light3D:
		var l := node as Light3D
		l.light_cull_mask = 2
		l.shadow_enabled = false
	for c: Node in node.get_children():
		_enforce_layer2_and_no_shadows(c)


func _reg_mat(m: StandardMaterial3D) -> StandardMaterial3D:
	_owned_materials.append(m)
	return m


func _make_painted_steel(col: Color, rough: float = 0.78, metal: float = 0.16, nrm_scale: float = 0.38) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.22
	var nrm := WorldBuilderUtils.load_tex("naval_steel_normal.png")
	if nrm != null:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = nrm_scale
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.55, 0.55, 0.55)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _reg_mat(m)


func _make_pipe_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.56
	m.metallic = 0.28
	m.metallic_specular = 0.24
	return _reg_mat(m)


func _init_materials() -> void:
	_m_deck_steel = _reg_mat(InteriorVisualUtils.make_pbr_mat("concrete_plaza", Color(0.28, 0.34, 0.42), Vector3(0.55, 0.55, 0.55), 0.35, 0.68, 0.18))
	_m_deck_catwalk = StandardMaterial3D.new()
	_m_deck_catwalk.albedo_color = Color(0.76, 0.80, 0.85)
	_m_deck_catwalk.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_steel_grating.png")
	_m_deck_catwalk.metallic = 0.30
	_m_deck_catwalk.roughness = 0.64
	_m_deck_catwalk.metallic_specular = 0.24
	_m_deck_catwalk.uv1_triplanar = true
	_m_deck_catwalk.uv1_scale = Vector3(0.85, 0.85, 0.85)
	_m_deck_catwalk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_reg_mat(_m_deck_catwalk)

	_m_wood_floor = _reg_mat(InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.66, 0.48, 0.32), Vector3(0.50, 0.50, 0.50), 0.45, 0.66, 0.02))
	_m_wall_cic = _make_painted_steel(Color(0.22, 0.28, 0.36), 0.80, 0.14, 0.34)
	_m_wall_tech = _make_painted_steel(Color(0.46, 0.52, 0.58), 0.82, 0.16, 0.40)
	_m_wall_cabin = _reg_mat(InteriorVisualUtils.make_pbr_mat("stucco_cream", Color(0.88, 0.85, 0.78), Vector3(0.45, 0.45, 0.45), 0.24, 0.82, 0.0))
	_m_dado_navy = _make_painted_steel(Color(0.18, 0.27, 0.38), 0.76, 0.20, 0.38)
	_m_rib_steel = _make_painted_steel(Color(0.30, 0.37, 0.44), 0.78, 0.22, 0.42)
	_m_ceiling_dark = _make_painted_steel(Color(0.24, 0.29, 0.35), 0.84, 0.14, 0.30)
	_m_console_body = _make_painted_steel(Color(0.20, 0.26, 0.33), 0.72, 0.24, 0.36)
	_m_vls_uksk = _make_painted_steel(Color(0.32, 0.40, 0.48), 0.72, 0.26, 0.44)
	_m_vls_redut = _make_painted_steel(Color(0.40, 0.47, 0.53), 0.74, 0.24, 0.40)
	_m_turbine_teal = _make_painted_steel(Color(0.26, 0.44, 0.48), 0.70, 0.24, 0.42)
	_m_diesel_green = _make_painted_steel(Color(0.24, 0.50, 0.34), 0.72, 0.20, 0.42)
	_m_iron_dark = _make_painted_steel(Color(0.22, 0.24, 0.27), 0.70, 0.34, 0.45)
	_m_shaft_steel = _make_painted_steel(Color(0.62, 0.66, 0.70), 0.42, 0.62, 0.22)
	_m_wood_mahogany = _reg_mat(InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.52, 0.31, 0.19), Vector3(0.55, 0.55, 0.55), 0.48, 0.58, 0.04))
	_m_wood_birch = _reg_mat(InteriorVisualUtils.make_pbr_mat("wood_interior", Color(0.84, 0.70, 0.52), Vector3(0.55, 0.55, 0.55), 0.46, 0.68, 0.02))
	_m_fabric_navy = _reg_mat(InteriorVisualUtils.make_fabric_mat(Color(0.11, 0.22, 0.38), 0.88))
	_m_fabric_white = _reg_mat(InteriorVisualUtils.make_fabric_mat(Color(0.92, 0.93, 0.95), 0.90))
	_m_leather_dark = _reg_mat(InteriorVisualUtils.make_fabric_mat(Color(0.16, 0.19, 0.24), 0.62))

	_m_pipe_blue = _make_pipe_mat(Color(0.16, 0.46, 0.76))
	_m_pipe_green = _make_pipe_mat(Color(0.18, 0.56, 0.32))
	_m_pipe_yellow = _make_pipe_mat(Color(0.86, 0.68, 0.16))
	_m_pipe_red = _make_pipe_mat(Color(0.78, 0.18, 0.16))

	_m_glass_clear = StandardMaterial3D.new()
	_m_glass_clear.albedo_color = Color(0.60, 0.84, 0.94, 0.22)
	_m_glass_clear.roughness = 0.12
	_m_glass_clear.metallic = 0.12
	_m_glass_clear.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_reg_mat(_m_glass_clear)

	_m_cyan_glow = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.24, 0.92, 1.0), Color(0.18, 0.86, 1.0), 1.90))
	_m_blue_trim = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.54, 0.96), Color(0.14, 0.48, 1.0), 1.55))
	_m_green_glow = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.50), Color(0.16, 0.96, 0.46), 2.05))
	_m_amber_glow = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.76, 0.22), Color(1.0, 0.70, 0.16), 1.95))
	_m_red_glow = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.96, 0.24, 0.18), Color(1.0, 0.22, 0.14), 2.05))
	_m_led_white = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.95, 0.98, 1.0), Color(0.88, 0.95, 1.0), 2.10))
	_m_led_warm = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(1.0, 0.94, 0.82), Color(1.0, 0.86, 0.62), 2.05))
	_m_gauge_glow = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.90, 0.96, 0.92), Color(0.68, 0.92, 0.82), 1.30))


func _setup_camera_environment_and_lights() -> void:
	# ZERO WorldEnvironment node! Expose clean Camera3D Environment so Layer 1 ocean/sky stays alive!
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.12, 0.18)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.84, 0.91, 0.98)
	env.ambient_light_energy = 0.54
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 6.0
	env.glow_enabled = false
	env.glow_normalized = true
	env.glow_intensity = 0.28
	env.glow_bloom = 0.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 1.08
	_camera_env = env

	# Strictly max 2 shadowless Layer-2 OmniLight3Ds per compartment, Z-culled by active compartment!
	_comp_lights = [[], [], [], []]
	var light_specs: Array[Array] = [
		# Comp 0 CIC (tactical navy-blue crisp illumination)
		[0, Vector3(0.0, 2.86, -24.2), Color(0.76, 0.90, 1.0), 1.32, 12.8],
		[0, Vector3(0.0, 2.86, -17.2), Color(0.86, 0.94, 1.0), 1.24, 12.2],
		# Comp 1 Weapons & 48-Cell VLS Deck (crisp technical lighting)
		[1, Vector3(0.0, 2.86, -10.5), Color(0.90, 0.96, 1.0), 1.34, 12.0],
		[1, Vector3(0.0, 2.86,  -4.2), Color(0.96, 0.95, 0.90), 1.32, 12.0],
		# Comp 2 CODAG Engine Room (warm industrial illumination)
		[2, Vector3(0.0, 2.86,   2.6), Color(1.00, 0.94, 0.82), 1.36, 12.2],
		[2, Vector3(0.0, 2.86,   8.8), Color(1.00, 0.92, 0.80), 1.34, 12.2],
		# Comp 3 Crew Berthing & Captain Cabin (warm residential lighting)
		[3, Vector3(0.0, 2.86,  14.9), Color(1.00, 0.93, 0.80), 1.28, 11.4],
		[3, Vector3(0.0, 2.86,  21.0), Color(1.00, 0.90, 0.74), 1.34, 11.4],
	]
	for ls: Array in light_specs:
		var c_idx: int = int(ls[0])
		var fl := InteriorVisualUtils.add_fill_omni_light(_room_root, ls[1] as Vector3, ls[2] as Color, float(ls[3]), float(ls[4]), 1.08)
		fl.light_cull_mask = 2
		fl.shadow_enabled = false
		(_comp_lights[c_idx] as Array).append(fl)


func _add_invisible_collider(parent: Node3D, pos: Vector3, sz: Vector3, node_name: String) -> StaticBody3D:
	# Pure physics collider with ZERO MeshInstance3D so WorldBuilderUtils.batch_static_meshes never bakes an opaque box!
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


func _register_slot(slot_name: String, activity: String, pos: Vector3, rot_y: float, seat_height: float = 0.0) -> void:
	var m := Marker3D.new()
	m.name = "ActivitySlot_" + slot_name
	m.position = pos
	m.rotation.y = rot_y
	_room_root.add_child(m)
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
	_room_root.add_child(anchor)
	_interactables.append({
		"id": action_id,
		"prompt": prompt,
		"node": anchor,
		"radius": radius,
	})
	return anchor


# ==============================================================================
# STRUCTURAL HULL SHELL, OVERHEAD PIPING & 3 WATERTIGHT BULKHEAD DOORS
# ==============================================================================

func _build_hull_shell_and_ceiling() -> void:
	var shell := Node3D.new()
	shell.name = "HQ179HullShell"
	_room_root.add_child(shell)

	var total_len := Z_STERN - Z_BOW # 52.0m
	var mid_z := (Z_BOW + Z_STERN) * 0.5 # -2.0m
	var hw := ROOM_W * 0.5 # 4.40m
	var wt := WALL_T

	# Continuous sealed walk floor collider at Y = 0.0 + distinct compartment visual floor finishes
	InteriorVisualUtils.add_box(shell, Vector3(0.0, -0.20, mid_z), Vector3(ROOM_W + wt * 2.0, 0.40, total_len + wt * 2.0), _m_deck_steel, true, false, "MainDeckFloor")
	# Comp 2 & 3 steel grating catwalk overlays (Z in [-13.8..+11.8])
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.005, -1.0), Vector3(ROOM_W - 0.10, 0.010, 25.6), _m_deck_catwalk, false, false)
	# Comp 4 warm wooden shipboard deck finish (Z in [+12.15..+23.9])
	InteriorVisualUtils.add_box(shell, Vector3(0.0, 0.006, 18.0), Vector3(ROOM_W - 0.08, 0.012, 11.75), _m_wood_floor, false, false)

	# Sealed overhead deckhead ceiling at Y = ROOM_H (3.20m)
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H + 0.18, mid_z), Vector3(ROOM_W + wt * 2.0, 0.36, total_len + wt * 2.0), _m_ceiling_dark, true, false, "DeckheadCeiling")

	# Outer sealed hull bulkheads (Port, Starboard, Bow, Stern)
	# Side walls segmented by compartment finish for authentic naval interiors!
	# Comp 1 CIC walls (Z in [-28..-14])
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, -21.0), Vector3(wt, ROOM_H, 14.4), _m_wall_cic, true, false, "PortWallCIC")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, -21.0), Vector3(wt, ROOM_H, 14.4), _m_wall_cic, true, false, "StbdWallCIC")
	# Comp 2 & 3 Technical steel walls (Z in [-14..+12])
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, -1.0), Vector3(wt, ROOM_H, 26.2), _m_wall_tech, true, false, "PortWallTech")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, -1.0), Vector3(wt, ROOM_H, 26.2), _m_wall_tech, true, false, "StbdWallTech")
	# Comp 4 Warm residential walls (Z in [+12..+24])
	InteriorVisualUtils.add_box(shell, Vector3(-hw - wt * 0.5, ROOM_H * 0.5, 18.0), Vector3(wt, ROOM_H, 12.4), _m_wall_cabin, true, false, "PortWallCabin")
	InteriorVisualUtils.add_box(shell, Vector3( hw + wt * 0.5, ROOM_H * 0.5, 18.0), Vector3(wt, ROOM_H, 12.4), _m_wall_cabin, true, false, "StbdWallCabin")

	# Bow & Stern end bulkheads
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, Z_BOW - wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cic, true, false, "BowBulkhead")
	InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H * 0.5, Z_STERN + wt * 0.5), Vector3(ROOM_W + wt * 2.0, ROOM_H, wt), _m_wall_cabin, true, false, "SternBulkhead")

	# Armored dado panels & backlit trim lines across Comp 1..3 + mahogany wainscoting in Comp 4
	for sx: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_box(shell, Vector3(sx * (hw - 0.03), 0.54, -21.0), Vector3(0.06, 1.08, 13.8), _m_dado_navy, false, false)
		InteriorVisualUtils.add_box(shell, Vector3(sx * (hw - 0.04), 1.10, -21.0), Vector3(0.03, 0.032, 13.6), _m_blue_trim, false, false)
		InteriorVisualUtils.add_box(shell, Vector3(sx * (hw - 0.03), 0.54, -1.0), Vector3(0.06, 1.08, 25.6), _m_dado_navy, false, false)
		InteriorVisualUtils.add_box(shell, Vector3(sx * (hw - 0.03), 0.52, 18.0), Vector3(0.06, 1.04, 11.7), _m_wood_mahogany, false, false)

	# Structural Frigate Deckhead Ribs & Overhead Emissive Light Troughs
	var rib_z: float = Z_BOW + 2.0
	var rib_idx: int = 0
	while rib_z <= Z_STERN - 1.5:
		var near_bh := false
		for bz: float in BULKHEAD_Z:
			if absf(rib_z - bz) < 1.1:
				near_bh = true
				break
		if absf(rib_z - 17.8) < 1.0:
			near_bh = true
		if not near_bh:
			var rib_mat: Material = _m_wood_mahogany if rib_z > 12.0 else _m_rib_steel
			InteriorVisualUtils.add_box(shell, Vector3(-hw + 0.10, ROOM_H * 0.5, rib_z), Vector3(0.18, ROOM_H, 0.20), rib_mat, false, false)
			InteriorVisualUtils.add_box(shell, Vector3( hw - 0.10, ROOM_H * 0.5, rib_z), Vector3(0.18, ROOM_H, 0.20), rib_mat, false, false)
			InteriorVisualUtils.add_box(shell, Vector3(0.0, ROOM_H - 0.11, rib_z), Vector3(ROOM_W - 0.10, 0.22, 0.20), rib_mat, false, false)
			if rib_idx % 2 == 0:
				var lm: Material = _m_led_warm if rib_z > 12.0 else (_m_led_white if rib_z > -14.0 else _m_cyan_glow)
				for lx: float in [-1.95, 1.95]:
					InteriorVisualUtils.add_box(shell, Vector3(lx, ROOM_H - 0.04, rib_z + 1.15), Vector3(0.32, 0.05, 1.55), _m_rib_steel, false, false)
					InteriorVisualUtils.add_box(shell, Vector3(lx, ROOM_H - 0.075, rib_z + 1.15), Vector3(0.20, 0.032, 1.42), lm, false, false)
			rib_idx += 1
		rib_z += 2.6

	# Overhead color-coded naval utility trunking across Comp 2 & 3 (Z in [-13.6..+11.6])
	for sx: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_cyl(shell, Vector3(sx * 1.35, ROOM_H - 0.26, -1.0), 0.048, 0.048, 25.2, _m_pipe_blue if sx < 0.0 else _m_pipe_green, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(shell, Vector3(sx * 1.55, ROOM_H - 0.30, -1.0), 0.040, 0.040, 25.2, _m_pipe_yellow if sx < 0.0 else _m_pipe_red, false, false, 8).rotation.x = PI * 0.5

	# Subtle safety aisle runner strips through Comp 2 & 3 catwalk
	var m_haz := WorldBuilderUtils.get_mat("yellow_paint")
	InteriorVisualUtils.add_box(shell, Vector3(-1.26, 0.012, -1.0), Vector3(0.055, 0.008, 25.0), m_haz, false, false)
	InteriorVisualUtils.add_box(shell, Vector3( 1.26, 0.012, -1.0), Vector3(0.055, 0.008, 25.0), m_haz, false, false)


func _build_three_watertight_bulkhead_doors() -> void:
	var doors_root := Node3D.new()
	doors_root.name = "WatertightBulkheads"
	_room_root.add_child(doors_root)

	var m_haz := WorldBuilderUtils.get_mat("yellow_paint")
	var hw := ROOM_W * 0.5 # 4.40m
	var door_hw := 0.92    # 1.84m wide clear passage!
	var side_w := hw - door_hw # 3.48m

	for i: int in range(3):
		var bz: float = BULKHEAD_Z[i]
		var bh := Node3D.new()
		bh.name = "WatertightBulkhead_%d" % (i + 1)
		bh.position = Vector3(0.0, 0.0, bz)
		doors_root.add_child(bh)

		# Solid flanking bulkhead walls + transom header (clear opening X in [-0.92, +0.92], Y in [0, 2.28])
		InteriorVisualUtils.add_box(bh, Vector3(-(door_hw + side_w * 0.5), ROOM_H * 0.5, 0.0), Vector3(side_w, ROOM_H, 0.28), _m_wall_tech, true, false)
		InteriorVisualUtils.add_box(bh, Vector3( (door_hw + side_w * 0.5), ROOM_H * 0.5, 0.0), Vector3(side_w, ROOM_H, 0.28), _m_wall_tech, true, false)
		InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.74, 0.0), Vector3(door_hw * 2.0 + 0.04, ROOM_H - 2.28, 0.28), _m_wall_tech, true, false)

		# Recessed door pocket shroud on +X face (z = +0.28) + guide rail tracks (z = +0.20)
		InteriorVisualUtils.add_box(bh, Vector3(1.88, 1.14, 0.285), Vector3(1.84, 2.28, 0.045), _m_rib_steel, true, false)
		InteriorVisualUtils.add_box(bh, Vector3(0.92, 2.31, 0.20), Vector3(3.76, 0.08, 0.14), _m_rib_steel, false, false)

		# Yellow naval safety frame trim
		InteriorVisualUtils.add_box(bh, Vector3(-door_hw, 1.14, 0.0), Vector3(0.08, 2.28, 0.32), m_haz, false, false)
		InteriorVisualUtils.add_box(bh, Vector3( door_hw, 1.14, 0.0), Vector3(0.08, 2.28, 0.32), m_haz, false, false)
		InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.29, 0.0), Vector3(door_hw * 2.0 + 0.08, 0.08, 0.32), m_haz, false, false)

		# Dynamic open/closed status lamp above doorway (no_batch!)
		var lmat := _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.18, 0.94, 0.46), Color(0.16, 1.0, 0.44), 2.2))
		_door_lamp_mats.append(lmat)
		var l_fwd := InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.52, -0.165), Vector3(0.46, 0.10, 0.04), lmat, false, false)
		l_fwd.set_meta("no_batch", true)
		var l_aft := InteriorVisualUtils.add_box(bh, Vector3(0.0, 2.52,  0.165), Vector3(0.46, 0.10, 0.04), lmat, false, false)
		l_aft.set_meta("no_batch", true)

		# Animated Sliding Armored Door Panel (starts OPEN at x = +1.88 inside pocket!)
		var panel_body := StaticBody3D.new()
		panel_body.name = "WatertightDoorPanel_%d" % (i + 1)
		panel_body.position = Vector3(1.88, 1.14, 0.20)
		panel_body.collision_layer = 1
		panel_body.collision_mask = 0
		panel_body.set_meta("no_batch", true)
		bh.add_child(panel_body)

		var p_mesh := BoxMesh.new()
		p_mesh.size = Vector3(1.80, 2.24, 0.09)
		p_mesh.material = _m_rib_steel
		var p_mi := MeshInstance3D.new()
		p_mi.mesh = p_mesh
		p_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		panel_body.add_child(p_mi)

		var p_col := CollisionShape3D.new()
		var p_shape := BoxShape3D.new()
		p_shape.size = Vector3(1.80, 2.24, 0.14)
		p_col.shape = p_shape
		p_col.disabled = true # Starts OPEN!
		panel_body.add_child(p_col)

		_door_panels.append(panel_body)
		_door_colliders.append(p_col)

		# Bulkhead doorway signage
		var lbl_f := Label3D.new()
		lbl_f.position = Vector3(0.0, 2.74, -0.165)
		lbl_f.rotation.y = PI
		lbl_f.text = BULKHEAD_LABELS[i]
		lbl_f.font_size = 18
		lbl_f.pixel_size = 0.0024
		lbl_f.modulate = Color(0.84, 0.96, 1.0)
		lbl_f.outline_size = 4
		lbl_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bh.add_child(lbl_f)

		var lbl_a := Label3D.new()
		lbl_a.position = Vector3(0.0, 2.74, 0.165)
		lbl_a.text = BULKHEAD_LABELS[i]
		lbl_a.font_size = 18
		lbl_a.pixel_size = 0.0024
		lbl_a.modulate = Color(0.84, 0.96, 1.0)
		lbl_a.outline_size = 4
		lbl_a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bh.add_child(lbl_a)

		_register_interactable(
			"watertight_door_%d" % (i + 1),
			"[E] Đóng / Mở Cửa Kín Nước #%d" % (i + 1),
			Vector3(-1.15, 1.15, bz),
			2.10
		)


func _is_player_in_doorway(door_idx: int) -> bool:
	var tree := get_tree()
	if tree == null or door_idx < 0 or door_idx >= BULKHEAD_Z.size():
		return false
	for node: Node in tree.get_nodes_in_group("player"):
		if node is Node3D:
			var p_local := to_local((node as Node3D).global_position)
			if absf(p_local.z - BULKHEAD_Z[door_idx]) < 0.80 and absf(p_local.x) < 1.15:
				return true
	return false


func _set_door_lamp_state(idx: int, is_open: bool) -> void:
	if idx < _door_lamp_mats.size() and _door_lamp_mats[idx] != null:
		if is_open:
			_door_lamp_mats[idx].albedo_color = Color(0.18, 0.94, 0.46)
			_door_lamp_mats[idx].emission = Color(0.16, 1.0, 0.44)
		else:
			_door_lamp_mats[idx].albedo_color = Color(0.96, 0.22, 0.16)
			_door_lamp_mats[idx].emission = Color(1.0, 0.20, 0.14)


# ==============================================================================
# COMPARTMENT 1: PHONG TAC CHIEN TRUNG TAM (CIC, Z IN [-28.0, -14.0])
# ==============================================================================

func _build_comp1_cic() -> void:
	var cic := Node3D.new()
	cic.name = "Comp1_CIC"
	_room_root.add_child(cic)

	var m_dark := WorldBuilderUtils.get_mat("rubber_black")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_haz := WorldBuilderUtils.get_mat("yellow_paint")

	# 1. Spawn Point inside CIC near Bridge Companionway Ladder, facing -Z toward Live Wall & Tactical Table
	_spawn_point = Marker3D.new()
	_spawn_point.name = "SpawnPoint"
	_spawn_point.position = Vector3(-1.35, 0.08, -16.50)
	_spawn_point.rotation = Vector3.ZERO
	_room_root.add_child(_spawn_point)

	# 2. Dual Live CIC Wall Screens on Bow Bulkhead (Z = -27.78, facing +Z)
	_build_cic_live_wall_screens(cic)

	# 3. Master Fire-Control Lectern facing Live Wall -> [E] CIC Integrated Fire Control Panel
	var lectern := Node3D.new()
	lectern.name = "CICMasterFireLectern"
	lectern.position = Vector3(0.0, 0.0, -23.75)
	cic.add_child(lectern)
	InteriorVisualUtils.add_box(lectern, Vector3(0.0, 0.48, 0.0), Vector3(1.36, 0.96, 0.56), _m_console_body, true, false)
	var ltop := InteriorVisualUtils.add_box(lectern, Vector3(0.0, 1.00, 0.04), Vector3(1.42, 0.06, 0.62), _m_rib_steel, false, false)
	ltop.rotation.x = 0.22
	InteriorVisualUtils.add_box(lectern, Vector3(-0.22, 1.05, 0.05), Vector3(0.68, 0.03, 0.24), m_dark, false, false)
	InteriorVisualUtils.add_box(lectern, Vector3( 0.38, 1.06, 0.04), Vector3(0.18, 0.055, 0.14), m_red, false, false)
	InteriorVisualUtils.add_box(lectern, Vector3(-0.48, 1.05, -0.10), Vector3(0.20, 0.03, 0.07), _m_green_glow, false, false)
	InteriorVisualUtils.add_box(lectern, Vector3( 0.02, 1.05, -0.10), Vector3(0.36, 0.03, 0.07), _m_cyan_glow, false, false)

	var lec_lbl := Label3D.new()
	lec_lbl.position = Vector3(0.0, 1.38, 0.06)
	lec_lbl.text = "ĐÀI HỎA LỰC TÍCH HỢP HQ-179\n[E] 48 VLS · 130mm · CIWS · PAKET-NK"
	lec_lbl.font_size = 18
	lec_lbl.pixel_size = 0.0022
	lec_lbl.modulate = Color(0.38, 0.96, 1.0)
	lec_lbl.outline_size = 4
	lec_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lectern.add_child(lec_lbl)

	_register_interactable(
		"hq179_cic_fire_control",
		"[E] Mở Đài Hỏa Lực Tích Hợp CIC HQ-179 (6 Vũ Khí & Live Cam)",
		Vector3(0.0, 1.12, -23.00),
		2.85
	)

	# 4. 4 x 5P-20K Poliment AESA Operator Consoles in 2 Curved Rows (sharing 1 _radar_mat!)
	var m_scr_aux := _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.04, 0.18, 0.30), Color(0.14, 0.70, 0.96), 1.30))
	var con_specs: Array[Array] = [
		["cic_aesa_1", Vector3(-2.55, 0.0, -24.15), -0.18],
		["cic_aesa_2", Vector3( 2.55, 0.0, -24.15),  0.18],
		["cic_aesa_3", Vector3(-3.00, 0.0, -20.55), -0.26],
		["cic_aesa_4", Vector3( 3.00, 0.0, -20.55),  0.26],
	]
	for ci: int in range(con_specs.size()):
		var sname: String = str(con_specs[ci][0])
		var cpos: Vector3 = con_specs[ci][1] as Vector3
		var cyaw: float = float(con_specs[ci][2])
		var con := Node3D.new()
		con.name = "PolimentConsole_%d" % (ci + 1)
		con.position = cpos
		con.rotation.y = cyaw
		cic.add_child(con)

		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.42, 0.0), Vector3(1.92, 0.84, 0.88), _m_console_body, true, false)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.86, 0.06), Vector3(1.98, 0.06, 0.96), _m_rib_steel, false, false)

		for side: float in [-1.0, 1.0]:
			var mp := Node3D.new()
			mp.position = Vector3(side * 0.45, 1.22, -0.18)
			mp.rotation.y = -side * 0.12
			con.add_child(mp)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, -0.24, -0.04), Vector3(0.08, 0.24, 0.08), m_dark, false, false)
			InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.0), Vector3(0.80, 0.50, 0.05), m_dark, false, false)
			if side < 0.0 and _radar_mat != null:
				var cqm := QuadMesh.new()
				cqm.size = Vector2(0.73, 0.43)
				cqm.material = _radar_mat
				var cmi := MeshInstance3D.new()
				cmi.set_meta("no_batch", true)
				cmi.mesh = cqm
				cmi.position = Vector3(0.0, 0.0, 0.032)
				cmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mp.add_child(cmi)
				_screen_meshes.append(cmi)
			else:
				InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.0, 0.032), Vector3(0.73, 0.43, 0.012), m_scr_aux, false, false)
				InteriorVisualUtils.add_box(mp, Vector3(0.0, 0.16, 0.040), Vector3(0.64, 0.035, 0.008), _m_cyan_glow if ci % 2 == 0 else _m_amber_glow, false, false)

		# Keyboard & tactical trackball
		var kb := InteriorVisualUtils.add_box(con, Vector3(-0.10, 0.91, 0.22), Vector3(0.68, 0.032, 0.22), m_dark, false, false)
		kb.rotation.x = 0.14
		InteriorVisualUtils.add_box(con, Vector3(0.48, 0.91, 0.22), Vector3(0.16, 0.04, 0.16), m_dark, false, false)
		InteriorVisualUtils.add_box(con, Vector3(-0.62, 0.90, 0.05), Vector3(0.16, 0.025, 0.06), _m_green_glow, false, false)

		# Swivel operator chair (seat top Y = 0.525m)
		InteriorVisualUtils.add_cyl(con, Vector3(0.0, 0.22, 0.98), 0.045, 0.25, 0.44, m_dark, true, false, 10)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.47, 0.98), Vector3(0.52, 0.11, 0.50), _m_leather_dark, false, false)
		InteriorVisualUtils.add_box(con, Vector3(0.0, 0.85, 1.20), Vector3(0.50, 0.66, 0.09), _m_leather_dark, false, false)

		var slot_p := cpos + Vector3(sin(cyaw) * 0.98, 0.0, cos(cyaw) * 0.98)
		_register_slot(sname, "type_radar" if ci < 2 else "type_console", slot_p, cyaw, 0.525)

	# 5. Central Illuminated Maritime Tactical Table (X = 0.0, Z = -20.20)
	var tbl := Node3D.new()
	tbl.name = "CICTacticalTable"
	tbl.position = Vector3(0.0, 0.0, -20.20)
	cic.add_child(tbl)
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.42, 0.0), Vector3(1.86, 0.84, 1.06), _m_console_body, true, false)
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.88, 0.0), Vector3(2.26, 0.09, 1.30), _m_rib_steel, true, false)

	var m_map := StandardMaterial3D.new()
	m_map.albedo_color = Color(0.84, 0.96, 1.0)
	m_map.roughness = 0.26
	m_map.emission_enabled = true
	m_map.emission = Color(0.12, 0.56, 0.78)
	m_map.emission_energy_multiplier = 1.05
	var map_tex := WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")
	if map_tex != null:
		m_map.albedo_texture = map_tex
		m_map.emission_texture = map_tex
	_reg_mat(m_map)
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.935, 0.0), Vector3(2.00, 0.022, 1.06), m_map, false, false)

	var ring_mi := MeshInstance3D.new()
	var ring_m := TorusMesh.new()
	ring_m.inner_radius = 0.34
	ring_m.outer_radius = 0.365
	ring_m.rings = 18
	ring_m.ring_segments = 8
	ring_m.material = _m_cyan_glow
	ring_mi.mesh = ring_m
	ring_mi.scale = Vector3(1.42, 0.45, 1.0)
	ring_mi.position = Vector3(0.0, 0.965, 0.0)
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tbl.add_child(ring_mi)

	# Glowing miniature flagship & C4ISR surface markers
	InteriorVisualUtils.add_box(tbl, Vector3(0.0, 0.975, 0.0), Vector3(0.16, 0.04, 0.045), _m_amber_glow, false, false)
	InteriorVisualUtils.add_cyl(tbl, Vector3(-0.36, 0.97, -0.10), 0.045, 0.075, 0.04, _m_green_glow, false, false, 8)
	InteriorVisualUtils.add_box(tbl, Vector3(0.56, 0.975, -0.18), Vector3(0.10, 0.035, 0.04), _m_red_glow, false, false)

	var sweep := Node3D.new()
	sweep.name = "CICSweepArm"
	sweep.set_meta("no_batch", true)
	sweep.position = Vector3(0.0, 0.985, 0.0)
	tbl.add_child(sweep)
	InteriorVisualUtils.add_box(sweep, Vector3(0.0, 0.0, -0.22), Vector3(0.020, 0.012, 0.44), _m_cyan_glow, false, false)
	_sandtable_sweep_arm = sweep

	# 6. Bridge Companionway Inclined Steel Ladder (Port-Aft CIC at X = -3.45, Z = -16.20 -> "exit_to_bridge")
	var ladder := Node3D.new()
	ladder.name = "BridgeCompanionwayLadder"
	ladder.position = Vector3(-3.45, 0.0, -16.20)
	cic.add_child(ladder)
	# Overhead illuminated Bridge Hatch Coaming
	InteriorVisualUtils.add_box(ladder, Vector3(0.0, 3.06, -0.35), Vector3(1.26, 0.24, 1.56), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(ladder, Vector3(0.0, 2.96, -0.35), Vector3(0.98, 0.04, 1.24), _m_green_glow, false, false)
	# Twin angled steel stringers & 10 rungs rising from Y=0.20 (Z=+0.75) to Y=2.90 (Z=-0.45)
	for sx: float in [-0.36, 0.36]:
		var strg := InteriorVisualUtils.add_box(ladder, Vector3(sx, 1.54, 0.15), Vector3(0.06, 3.06, 0.14), _m_rib_steel, true, false)
		strg.rotation.x = -0.38
		var rail := InteriorVisualUtils.add_cyl(ladder, Vector3(sx, 1.72, 0.42), 0.024, 0.024, 2.86, m_gold, false, false, 8)
		rail.rotation.x = -0.38
	for ri: int in range(10):
		var frac := (float(ri) + 0.5) / 10.0
		var ry := lerpf(0.24, 2.86, frac)
		var rz := lerpf(0.72, -0.38, frac)
		InteriorVisualUtils.add_box(ladder, Vector3(0.0, ry, rz), Vector3(0.70, 0.04, 0.18), _m_deck_catwalk, false, false)
	# Safety floor marking pad + signage
	InteriorVisualUtils.add_box(ladder, Vector3(0.0, 0.015, 0.92), Vector3(1.18, 0.02, 0.45), m_haz, false, false)
	var br_lbl := Label3D.new()
	br_lbl.position = Vector3(0.48, 2.38, 0.55)
	br_lbl.rotation.y = PI * 0.5
	br_lbl.text = "CẦU THANG LÊN ĐÀI CHỈ HUY KÍNH\n[E] LÊN BUỒNG LÁI & BOONG HQ-179"
	br_lbl.font_size = 18
	br_lbl.pixel_size = 0.0023
	br_lbl.modulate = Color(0.28, 1.0, 0.58)
	br_lbl.outline_size = 4
	br_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ladder.add_child(br_lbl)

	_register_interactable(
		"exit_to_bridge",
		"[E] Lên Đài Chỉ Huy Kính & Boong HQ-179",
		Vector3(-2.65, 1.15, -15.90),
		2.55
	)

	# 7. Side-wall Encrypted Server Racks (Starboard-Aft CIC) & National Flag
	var led_a := _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.20, 0.94, 1.0), Color(0.16, 0.90, 1.0), 1.8))
	var led_b := _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.52), Color(0.16, 0.96, 0.48), 1.8))
	_led_mats.append(led_a)
	_led_mats.append(led_b)
	for rz: float in [-16.9, -15.5]:
		InteriorVisualUtils.add_box(cic, Vector3(3.86, 1.12, rz), Vector3(0.76, 2.24, 1.02), _m_console_body, true, false)
		for li: int in range(5):
			var ly := 0.46 + float(li) * 0.34
			InteriorVisualUtils.add_box(cic, Vector3(3.46, ly, rz - 0.16), Vector3(0.025, 0.04, 0.36), led_a if li % 2 == 0 else led_b, false, false)

	InteriorVisualUtils.add_framed_artwork(cic, Vector3(-4.26, 2.02, -19.2), PI * 0.5, Vector2(1.40, 0.92), "vn_flag.png", m_gold, 0.06)
	InteriorVisualUtils.add_framed_artwork(cic, Vector3( 4.26, 2.02, -19.2), -PI * 0.5, Vector2(1.85, 1.08), "interiors/military/art_airspace_status.png", _m_rib_steel, 0.25)


func _build_cic_live_wall_screens(cic: Node3D) -> void:
	# A. Live Layer-1 Deck/VLS Camera SubViewport (384x240 @ 8 Hz, MSAA_DISABLED, shadow_atlas=0, cull_mask=1)
	var vp := SubViewport.new()
	vp.name = "HQ179LiveDeckViewport"
	vp.size = LIVE_FEED_SIZE
	vp.own_world_3d = false
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.positional_shadow_atlas_size = 0
	vp.mesh_lod_threshold = 4.0
	vp.use_occlusion_culling = true
	vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_room_root.add_child(vp)
	_live_vp = vp

	var cam := Camera3D.new()
	cam.name = "HQ179LiveDeckCamera"
	cam.cull_mask = 1 # Visual Layer 1 ONLY (real ocean, waves, moving HQ-179, 48 VLS cells!)
	cam.fov = 54.0
	cam.near = 0.5
	cam.far = 2800.0
	cam.current = true
	vp.add_child(cam)
	_live_cam = cam

	# B. Pure CPU 384x240 5P-20K Poliment AESA / C4ISR Display (0 SubViewport -> -10 MB Metal RT VRAM!)
	_radar_bg = _build_poliment_radar_bg()
	_radar_img = Image.create(RADAR_W, RADAR_H, false, Image.FORMAT_RGBA8)
	_radar_img.copy_from(_radar_bg)
	_radar_tex = ImageTexture.create_from_image(_radar_img)
	var rad_mat := StandardMaterial3D.new()
	rad_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rad_mat.albedo_color = Color.WHITE
	rad_mat.albedo_texture = _radar_tex
	rad_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_radar_mat = rad_mat
	_screen_mats.append(rad_mat)

	var wall_z := Z_BOW + 0.18
	var scr_w := 3.30
	var scr_h := 1.88

	# Left Wall Screen: Live Layer-1 Deck/VLS Camera
	var live_root := Node3D.new()
	live_root.name = "CICLiveDeckScreen"
	live_root.position = Vector3(-1.92, 1.88, wall_z)
	cic.add_child(live_root)

	InteriorVisualUtils.add_box(live_root, Vector3(0.0, 0.0, -0.05), Vector3(scr_w + 0.24, scr_h + 0.28, 0.10), _m_console_body, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3(0.0,  scr_h * 0.5 + 0.09, 0.02), Vector3(scr_w + 0.24, 0.11, 0.07), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3(0.0, -scr_h * 0.5 - 0.09, 0.02), Vector3(scr_w + 0.24, 0.11, 0.07), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3(-scr_w * 0.5 - 0.06, 0.0, 0.02), Vector3(0.11, scr_h + 0.10, 0.07), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(live_root, Vector3( scr_w * 0.5 + 0.06, 0.0, 0.02), Vector3(0.11, scr_h + 0.10, 0.07), _m_rib_steel, false, false)

	var scr_mat := StandardMaterial3D.new()
	scr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scr_mat.albedo_color = Color.WHITE
	scr_mat.albedo_texture = vp.get_texture()
	scr_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_screen_mats.append(scr_mat)

	var qm := QuadMesh.new()
	qm.size = Vector2(scr_w, scr_h)
	qm.material = scr_mat
	var scr_mi := MeshInstance3D.new()
	scr_mi.name = "CICLiveDeckMesh"
	scr_mi.set_meta("no_batch", true)
	scr_mi.mesh = qm
	scr_mi.position = Vector3(0.0, 0.0, 0.022)
	scr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(scr_mi)
	_screen_meshes.append(scr_mi)

	# Corner brackets + pulsing live dot + header/footer labels
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cx := sx * (scr_w * 0.5 - 0.13)
			var cy := sy * (scr_h * 0.5 - 0.10)
			InteriorVisualUtils.add_box(live_root, Vector3(cx, cy + sy * 0.045, 0.032), Vector3(0.20, 0.018, 0.006), _m_cyan_glow, false, false)
			InteriorVisualUtils.add_box(live_root, Vector3(cx + sx * 0.09, cy - sy * 0.03, 0.032), Vector3(0.018, 0.17, 0.006), _m_cyan_glow, false, false)

	_wall_status_dot_mat = _reg_mat(InteriorVisualUtils.make_emissive_mat(Color(0.20, 1.0, 0.48), Color(0.16, 1.0, 0.44), 2.5))
	var dot_mi := InteriorVisualUtils.add_box(live_root, Vector3(-scr_w * 0.5 + 0.08, scr_h * 0.5 + 0.09, 0.062), Vector3(0.08, 0.05, 0.02), _wall_status_dot_mat, false, false)
	dot_mi.set_meta("no_batch", true)

	var hdr := Label3D.new()
	hdr.position = Vector3(0.08, scr_h * 0.5 + 0.09, 0.068)
	hdr.text = "LIVE CAM BOONG MŨI & 48 ỐNG VLS · HQ-179"
	hdr.font_size = 20
	hdr.pixel_size = 0.0024
	hdr.outline_size = 4
	hdr.modulate = Color(0.36, 0.96, 1.0)
	hdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(hdr)
	_wall_header_label = hdr

	var ftr := Label3D.new()
	ftr.position = Vector3(0.0, -scr_h * 0.5 - 0.09, 0.068)
	ftr.text = "0.0 KM/H · HDG 180 DEG · VLS: 48/48 · [E] ĐÀI HỎA LỰC"
	ftr.font_size = 17
	ftr.pixel_size = 0.0022
	ftr.outline_size = 4
	ftr.modulate = Color(0.86, 0.98, 0.94)
	ftr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	live_root.add_child(ftr)
	_wall_footer_label = ftr

	# Right Wall Screen: Pure CPU 384x240 5P-20K Poliment AESA / C4ISR Tactical Display (shared _radar_mat!)
	var rad_root := Node3D.new()
	rad_root.name = "CICPolimentAESAScreen"
	rad_root.position = Vector3(1.92, 1.88, wall_z)
	cic.add_child(rad_root)

	InteriorVisualUtils.add_box(rad_root, Vector3(0.0, 0.0, -0.05), Vector3(scr_w + 0.24, scr_h + 0.28, 0.10), _m_console_body, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0,  scr_h * 0.5 + 0.09, 0.02), Vector3(scr_w + 0.24, 0.11, 0.07), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0, -scr_h * 0.5 - 0.09, 0.02), Vector3(scr_w + 0.24, 0.11, 0.07), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(rad_root, Vector3(0.0,  scr_h * 0.5 + 0.09, 0.062), Vector3(scr_w * 0.72, 0.03, 0.015), _m_cyan_glow, false, false)

	var rqm := QuadMesh.new()
	rqm.size = Vector2(scr_w, scr_h)
	rqm.material = _radar_mat
	var rad_mi := MeshInstance3D.new()
	rad_mi.name = "CICPolimentAESAMesh"
	rad_mi.set_meta("no_batch", true)
	rad_mi.mesh = rqm
	rad_mi.position = Vector3(0.0, 0.0, 0.022)
	rad_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rad_root.add_child(rad_mi)
	_screen_meshes.append(rad_mi)


# ==============================================================================
# COMPARTMENT 2: PHONG DIEU KHIEN VU KHI & HAM 48 ONG VLS (Z IN [-14.0, -1.0])
# ==============================================================================

func _build_comp2_vls_weapons_bay() -> void:
	var bay := Node3D.new()
	bay.name = "Comp2_WeaponsVLSBay"
	_room_root.add_child(bay)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_haz := WorldBuilderUtils.get_mat("yellow_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_olive := _make_painted_steel(Color(0.28, 0.52, 0.34), 0.68, 0.18, 0.34)
	var m_orange := _make_painted_steel(Color(0.86, 0.44, 0.14), 0.66, 0.14, 0.28)
	var m_teal_band := _make_painted_steel(Color(0.16, 0.62, 0.78), 0.66, 0.14, 0.28)

	# Protective tubular steel catwalk guardrails along X = +-1.58 (Z in [-12.2..-3.6])
	for sx: float in [-1.0, 1.0]:
		InteriorVisualUtils.add_box(bay, Vector3(sx * 1.58, 0.96, -7.80), Vector3(0.05, 0.05, 8.60), m_haz, true, false)
		InteriorVisualUtils.add_box(bay, Vector3(sx * 1.58, 0.52, -7.80), Vector3(0.04, 0.04, 8.60), _m_rib_steel, false, false)
		for pz: float in [-12.0, -9.9, -7.8, -5.7, -3.6]:
			InteriorVisualUtils.add_cyl(bay, Vector3(sx * 1.58, 0.49, pz), 0.028, 0.028, 0.98, _m_rib_steel, false, false, 8)

	# 1. Port Side (X in [-3.95..-2.15]): 16 UKSK 3S14 Vertical Launch Canister Trunks (2 cols x 8 rows)
	# Floor-to-ceiling vertical technical steel tubes with Oniks (rows 0..3) & Kalibr (rows 4..7) collars!
	var uksk_xs: Array[float] = [-3.52, -2.42]
	for r: int in range(8):
		var cz: float = -11.90 + float(r) * 1.12
		var band_m: Material = m_orange if r < 4 else m_gold
		for c: int in range(2):
			var cx: float = uksk_xs[c]
			InteriorVisualUtils.add_cyl(bay, Vector3(cx, ROOM_H * 0.5, cz), 0.36, 0.36, ROOM_H - 0.08, _m_vls_uksk, false, false, 10)
			# Upper & lower steel clamping rings + weapon-type identification collar
			InteriorVisualUtils.add_cyl(bay, Vector3(cx, 0.55, cz), 0.40, 0.40, 0.14, _m_rib_steel, false, false, 10)
			InteriorVisualUtils.add_cyl(bay, Vector3(cx, 2.55, cz), 0.40, 0.40, 0.14, _m_rib_steel, false, false, 10)
			InteriorVisualUtils.add_cyl(bay, Vector3(cx, 1.56, cz), 0.378, 0.378, 0.16, band_m, false, false, 10)
	# Solid box collider wrapping Port UKSK bank (1 pure collider, 0 MeshInstance3D -> ultra-fast Jolt!)
	_add_invisible_collider(bay, Vector3(-2.98, 1.55, -7.95), Vector3(2.20, 3.10, 8.90), "UKSKBankCol")
	# Heavy UKSK gas-exhaust plenum trunk running along port overhead
	InteriorVisualUtils.add_box(bay, Vector3(-2.98, 2.94, -7.95), Vector3(1.90, 0.32, 8.80), _m_rib_steel, false, false)

	# 2. Starboard Side (X in [+2.05..+4.10]): 32 Poliment-Redut Vertical SAM Canister Trunks (4 cols x 8 rows)
	var redut_xs: Array[float] = [2.15, 2.75, 3.35, 3.95]
	for r: int in range(8):
		var cz: float = -11.90 + float(r) * 1.12
		var band_m: Material = _m_cyan_glow if r < 4 else m_teal_band
		for c: int in range(4):
			var cx: float = redut_xs[c]
			InteriorVisualUtils.add_cyl(bay, Vector3(cx, ROOM_H * 0.5, cz), 0.19, 0.19, ROOM_H - 0.08, _m_vls_redut, false, false, 8)
			InteriorVisualUtils.add_cyl(bay, Vector3(cx, 1.52, cz), 0.205, 0.205, 0.12, band_m, false, false, 8)
	# Solid box collider wrapping Starboard Redut 32-cell bank (pure collider, 0 MeshInstance3D!)
	_add_invisible_collider(bay, Vector3(3.05, 1.55, -7.95), Vector3(2.30, 3.10, 8.90), "RedutBankCol")
	InteriorVisualUtils.add_box(bay, Vector3(3.05, 2.94, -7.95), Vector3(2.10, 0.32, 8.80), _m_rib_steel, false, false)

	# Bay identification stencil signs facing catwalk
	var lbl_u := Label3D.new()
	lbl_u.position = Vector3(-1.75, 2.66, -7.95)
	lbl_u.rotation.y = PI * 0.5
	lbl_u.text = "16 ỐNG PHÓNG UKSK 3S14\nP-800 ONIKS (8) · KALIBR-NK (8)"
	lbl_u.font_size = 20
	lbl_u.pixel_size = 0.0028
	lbl_u.modulate = Color(1.0, 0.84, 0.34)
	lbl_u.outline_size = 4
	lbl_u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bay.add_child(lbl_u)

	var lbl_r := Label3D.new()
	lbl_r.position = Vector3(1.75, 2.66, -7.95)
	lbl_r.rotation.y = -PI * 0.5
	lbl_r.text = "32 ỐNG PHÓNG POLIMENT-REDUT\n9M96E2 (16) · 9M96D TẦM XA (16)"
	lbl_r.font_size = 20
	lbl_r.pixel_size = 0.0028
	lbl_r.modulate = Color(0.36, 0.96, 1.0)
	lbl_r.outline_size = 4
	lbl_r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bay.add_child(lbl_r)

	# 3. LIVE 48-Cell VLS Status Light Board (1 MultiMeshInstance3D DC, use_colors = true!)
	# Placed prominently on Aft-Port Bulkhead (X = -2.65, Z = -1.26, facing -Z toward catwalk!)
	var board_root := Node3D.new()
	board_root.name = "VLS48StatusBoard"
	board_root.position = Vector3(-2.65, 1.66, -1.26)
	bay.add_child(board_root)

	InteriorVisualUtils.add_box(board_root, Vector3(0.0, 0.0, 0.04), Vector3(2.36, 1.24, 0.08), _m_console_body, false, false)
	InteriorVisualUtils.add_box(board_root, Vector3(0.0,  0.60, -0.01), Vector3(2.38, 0.06, 0.06), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(board_root, Vector3(0.0, -0.60, -0.01), Vector3(2.38, 0.06, 0.06), _m_rib_steel, false, false)
	# Console desk base below board
	InteriorVisualUtils.add_box(board_root, Vector3(0.0, -1.22, -0.26), Vector3(2.10, 0.88, 0.56), _m_console_body, true, false)
	InteriorVisualUtils.add_box(board_root, Vector3(0.0, -0.76, -0.26), Vector3(2.16, 0.05, 0.62), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(board_root, Vector3(-0.62, -0.72, -0.34), Vector3(0.36, 0.04, 0.16), _m_green_glow, false, false)
	InteriorVisualUtils.add_box(board_root, Vector3( 0.62, -0.72, -0.34), Vector3(0.36, 0.04, 0.16), _m_amber_glow, false, false)

	# 48-Cell MultiMeshInstance3D (strictly 1 Draw Call, Green = Ready, Red = Expended)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = 48
	var cell_mesh := BoxMesh.new()
	cell_mesh.size = Vector3(0.082, 0.082, 0.022)
	var cell_mat := StandardMaterial3D.new()
	cell_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cell_mat.vertex_color_use_as_albedo = true
	cell_mat.albedo_color = Color.WHITE
	_reg_mat(cell_mat)
	cell_mesh.material = cell_mat
	mm.mesh = cell_mesh

	# Layout: Left block (indices 0..15 = UKSK 4 cols x 4 rows), Right block (indices 16..47 = Redut 8 cols x 4 rows)
	# Remember board faces -Z so local +X goes LEFT-to-RIGHT when viewed from -Z? Let's check!
	# Viewer at Z = -3 looking toward +Z (board at Z = -1.26): viewer's RIGHT is -X, viewer's LEFT is +X!
	# So from viewer's left-to-right, X goes from +1.02 down to -1.02!
	var ready_col := Color(0.18, 1.0, 0.46, 1.0)
	for idx: int in range(16):
		var row: int = idx / 4       # 0..1 = Oniks (0..7), 2..3 = Kalibr (8..15)
		var col: int = idx % 4
		var px: float = 0.94 - float(col) * 0.135
		var py: float = 0.22 - float(row) * 0.155
		mm.set_instance_transform(idx, Transform3D(Basis.IDENTITY, Vector3(px, py, -0.015)))
		mm.set_instance_color(idx, ready_col)

	for ridx: int in range(32):
		var row: int = ridx / 8      # 0..1 = 9M96E2 (16..31), 2..3 = 9M96D (32..47)
		var col: int = ridx % 8
		var px: float = 0.24 - float(col) * 0.135
		var py: float = 0.22 - float(row) * 0.155
		mm.set_instance_transform(16 + ridx, Transform3D(Basis.IDENTITY, Vector3(px, py, -0.015)))
		mm.set_instance_color(16 + ridx, ready_col)

	var vls_mmi := MultiMeshInstance3D.new()
	vls_mmi.name = "VLS48StatusMultiMesh"
	vls_mmi.set_meta("no_batch", true)
	vls_mmi.multimesh = mm
	vls_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vls_mmi.layers = 2
	board_root.add_child(vls_mmi)
	_vls_board_mm = vls_mmi

	var bhdr := Label3D.new()
	bhdr.position = Vector3(0.0, 0.47, -0.025)
	bhdr.rotation.y = PI
	bhdr.text = "BẢNG TRẠNG THÁI 48 ỐNG VLS · XANH: SẴN SÀNG · ĐỎ: ĐÃ PHÓNG"
	bhdr.font_size = 17
	bhdr.pixel_size = 0.0021
	bhdr.modulate = Color(0.36, 0.96, 1.0)
	bhdr.outline_size = 4
	bhdr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board_root.add_child(bhdr)

	var bsub := Label3D.new()
	bsub.position = Vector3(0.0, -0.45, -0.025)
	bsub.rotation.y = PI
	bsub.text = "UKSK: 8/8 ONIKS · 8/8 KALIBR | REDUT: 16/16 E2 · 16/16 D"
	bsub.font_size = 16
	bsub.pixel_size = 0.0020
	bsub.modulate = Color(0.86, 0.98, 0.90)
	bsub.outline_size = 4
	bsub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board_root.add_child(bsub)
	_vls_board_label = bsub

	_register_interactable(
		"hq179_vls_reload",
		"[E] Bảng Tái Nạp Đạn Dược 48 VLS & Ngư Lôi HQ-179",
		Vector3(-2.35, 1.15, -2.20),
		2.75
	)

	# 4. Spare Paket-NK 324mm Anti-Submarine Torpedo Storage Rack (Starboard-Aft Bay X = +2.75, Z = -2.15)
	var trk := Node3D.new()
	trk.name = "PaketNKTorpedoRack"
	trk.position = Vector3(2.80, 0.0, -2.15)
	bay.add_child(trk)
	# Steel cradle uprights
	for tx: float in [-0.95, 0.95]:
		InteriorVisualUtils.add_box(trk, Vector3(tx, 0.88, 0.0), Vector3(0.10, 1.76, 0.72), _m_rib_steel, true, false)
	# 2 stacked Paket-NK 324mm torpedoes (3.2m long, 0.324m dia, olive body + red warhead band + brass prop)
	for tier: int in range(2):
		var ty := 0.56 + float(tier) * 0.68
		var tbody := InteriorVisualUtils.add_cyl(trk, Vector3(0.0, ty, 0.0), 0.162, 0.162, 2.75, m_olive, false, false, 12)
		tbody.rotation.z = PI * 0.5
		var tnose := InteriorVisualUtils.add_cyl(trk, Vector3(-1.38, ty, 0.0), 0.07, 0.162, 0.32, m_red, false, false, 10)
		tnose.rotation.z = PI * 0.5
		var tband := InteriorVisualUtils.add_cyl(trk, Vector3(-0.75, ty, 0.0), 0.168, 0.168, 0.14, m_haz, false, false, 10)
		tband.rotation.z = PI * 0.5
		var tprop := InteriorVisualUtils.add_cyl(trk, Vector3(1.44, ty, 0.0), 0.13, 0.09, 0.16, m_gold, false, false, 10)
		tprop.rotation.z = PI * 0.5
	# Overhead torpedo chain hoist rail
	InteriorVisualUtils.add_box(trk, Vector3(0.0, 2.74, 0.0), Vector3(2.80, 0.12, 0.14), m_haz, false, false)

	var tlbl := Label3D.new()
	tlbl.position = Vector3(0.0, 2.15, -0.45)
	tlbl.rotation.y = PI
	tlbl.text = "GIÁ NGƯ LÔI DỰ BỊ PAKET-NK 324mm"
	tlbl.font_size = 18
	tlbl.pixel_size = 0.0022
	tlbl.modulate = Color(1.0, 0.88, 0.42)
	tlbl.outline_size = 4
	tlbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trk.add_child(tlbl)


# ==============================================================================
# COMPARTMENT 3: PHONG MAY CODAG (ENGINE ROOM, Z IN [-1.0, +12.0])
# ==============================================================================

func _build_comp3_codag_engine_room() -> void:
	var eng := Node3D.new()
	eng.name = "Comp3_CODAGEngineRoom"
	_room_root.add_child(eng)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_stainless := WorldBuilderUtils.get_mat("stainless")
	var m_haz := WorldBuilderUtils.get_mat("yellow_paint")

	# 1. Twin M90FR Gas Turbine Acoustic Enclosures (Port & Starboard Forward: X = +-2.82, Z = +2.35)
	for sx: float in [-1.0, 1.0]:
		var gt := Node3D.new()
		gt.name = "M90FRGasTurbine_%s" % ("Port" if sx < 0.0 else "Stbd")
		gt.position = Vector3(sx * 2.82, 0.0, 2.35)
		eng.add_child(gt)

		# Heavy mounting plinth + armored acoustic enclosure
		InteriorVisualUtils.add_box(gt, Vector3(0.0, 0.16, 0.0), Vector3(2.15, 0.32, 4.40), _m_iron_dark, true, false)
		InteriorVisualUtils.add_box(gt, Vector3(0.0, 1.24, 0.0), Vector3(1.94, 1.88, 4.10), _m_turbine_teal, true, false)
		# Acoustic door panels & safety trim
		InteriorVisualUtils.add_box(gt, Vector3(-sx * 0.99, 1.28, -0.85), Vector3(0.04, 1.32, 0.82), _m_rib_steel, false, false)
		InteriorVisualUtils.add_box(gt, Vector3(-sx * 0.99, 1.28,  0.85), Vector3(0.04, 1.32, 0.82), _m_rib_steel, false, false)
		InteriorVisualUtils.add_box(gt, Vector3(-sx * 0.99, 0.42,  0.00), Vector3(0.04, 0.10, 3.85), m_haz, false, false)
		# Overhead stainless insulated exhaust uptake trunk + brass thermal clamp bands
		InteriorVisualUtils.add_cyl(gt, Vector3(0.0, 2.66, 0.45), 0.46, 0.52, 1.04, m_stainless, false, false, 12)
		InteriorVisualUtils.add_cyl(gt, Vector3(0.0, 2.42, 0.45), 0.55, 0.55, 0.09, m_gold, false, false, 12)
		InteriorVisualUtils.add_cyl(gt, Vector3(0.0, 2.82, 0.45), 0.51, 0.51, 0.09, m_gold, false, false, 12)
		# Forward air intake plenum
		InteriorVisualUtils.add_box(gt, Vector3(0.0, 2.64, -1.25), Vector3(1.15, 0.96, 1.10), _m_rib_steel, false, false)
		# Pressure gauges & indicator lamp on aisle face
		InteriorVisualUtils.add_cyl(gt, Vector3(-sx * 1.01, 1.66, -0.05), 0.10, 0.10, 0.04, m_gold, false, false, 10).rotation.z = PI * 0.5
		InteriorVisualUtils.add_cyl(gt, Vector3(-sx * 1.03, 1.66, -0.05), 0.08, 0.08, 0.02, _m_gauge_glow, false, false, 10).rotation.z = PI * 0.5
		InteriorVisualUtils.add_box(gt, Vector3(-sx * 1.01, 1.94, -0.05), Vector3(0.03, 0.08, 0.24), _m_green_glow, false, false)

		# RO55 CODAG Reduction Gearbox behind each M90FR (Z = +5.15)
		InteriorVisualUtils.add_box(eng, Vector3(sx * 2.25, 0.88, 5.15), Vector3(1.38, 1.56, 1.24), _m_iron_dark, true, false)
		InteriorVisualUtils.add_box(eng, Vector3(sx * 2.25, 1.72, 5.15), Vector3(1.10, 0.18, 0.96), _m_rib_steel, false, false)

	# 2. Twin 10D49 V16 Cruise Diesel Engines (Port & Starboard Aft: X = +-2.88, Z = +7.85)
	for sx: float in [-1.0, 1.0]:
		var dsl := Node3D.new()
		dsl.name = "Diesel10D49_%s" % ("Port" if sx < 0.0 else "Stbd")
		dsl.position = Vector3(sx * 2.88, 0.0, 7.85)
		eng.add_child(dsl)

		InteriorVisualUtils.add_box(dsl, Vector3(0.0, 0.14, 0.0), Vector3(1.86, 0.28, 3.40), _m_iron_dark, true, false)
		InteriorVisualUtils.add_box(dsl, Vector3(0.0, 0.86, 0.0), Vector3(1.56, 1.24, 3.05), _m_diesel_green, true, false)
		# V16 angled twin cylinder head banks
		for bank_s: float in [-1.0, 1.0]:
			var bank := InteriorVisualUtils.add_box(dsl, Vector3(bank_s * 0.42, 1.56, 0.0), Vector3(0.46, 0.42, 2.72), _m_iron_dark, false, false)
			bank.rotation.z = -bank_s * 0.36
		# Turbocharger drum & exhaust manifold piping
		InteriorVisualUtils.add_cyl(dsl, Vector3(0.0, 1.88, -1.05), 0.34, 0.34, 0.72, m_stainless, false, false, 10).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(dsl, Vector3(0.0, 1.88,  0.45), 0.16, 0.16, 2.30, _m_pipe_red, false, false, 8).rotation.x = PI * 0.5
		# Color-coded lube / coolant / fuel feeder pipes along hull side
		InteriorVisualUtils.add_cyl(dsl, Vector3(sx * 0.96, 1.15, 0.0), 0.055, 0.055, 3.20, _m_pipe_yellow, false, false, 8).rotation.x = PI * 0.5
		InteriorVisualUtils.add_cyl(dsl, Vector3(sx * 0.96, 1.45, 0.0), 0.055, 0.055, 3.20, _m_pipe_blue, false, false, 8).rotation.x = PI * 0.5

	# 3. Twin Real Spinning Propeller Shafts (X = +-1.48, Y = 0.52, Z in [+5.4..+11.5], no_batch!)
	for si: int in range(2):
		var sx: float = -1.48 if si == 0 else 1.48
		var shaft_root := Node3D.new()
		shaft_root.name = "PropellerShaft_%s" % ("Port" if si == 0 else "Stbd")
		shaft_root.position = Vector3(sx, 0.52, 8.45)
		shaft_root.set_meta("no_batch", true)
		eng.add_child(shaft_root)

		var main_rod := InteriorVisualUtils.add_cyl(shaft_root, Vector3.ZERO, 0.15, 0.15, 6.10, _m_shaft_steel, false, false, 12)
		main_rod.rotation.x = PI * 0.5
		# Coupling flanges + rotating high-contrast spin indicator bars (makes rotation visually unmistakable!)
		for fz: float in [-2.0, 0.0, 2.0]:
			var flg := InteriorVisualUtils.add_cyl(shaft_root, Vector3(0.0, 0.0, fz), 0.24, 0.24, 0.14, _m_iron_dark, false, false, 12)
			flg.rotation.x = PI * 0.5
			InteriorVisualUtils.add_box(shaft_root, Vector3(0.0, 0.0, fz + 0.35), Vector3(0.34, 0.05, 0.22), m_haz, false, false)
			InteriorVisualUtils.add_box(shaft_root, Vector3(0.0, 0.0, fz - 0.35), Vector3(0.05, 0.34, 0.22), _m_pipe_red, false, false)

		# Static pillow-block bearing pedestals & low safety cage rails flanking the spinning shaft
		for bz_off: float in [-2.3, 0.0, 2.3]:
			InteriorVisualUtils.add_box(eng, Vector3(sx, 0.24, 8.45 + bz_off), Vector3(0.42, 0.48, 0.24), _m_iron_dark, true, false)
		InteriorVisualUtils.add_box(eng, Vector3(sx * 0.80, 0.92, 8.45), Vector3(0.04, 0.04, 5.80), m_haz, true, false)

		if si == 0:
			_shaft_port = shaft_root
		else:
			_shaft_stbd = shaft_root

	# Engine room overhead plaques
	var eng_lbl := Label3D.new()
	eng_lbl.position = Vector3(0.0, 2.74, 2.35)
	eng_lbl.rotation.y = PI
	eng_lbl.text = "TỔ HỢP ĐỘNG LỰC CODAG M55R\n2x TUA-BIN KHÍ M90FR · 2x DIESEL 10D49"
	eng_lbl.font_size = 22
	eng_lbl.pixel_size = 0.0028
	eng_lbl.modulate = Color(1.0, 0.86, 0.38)
	eng_lbl.outline_size = 4
	eng_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eng.add_child(eng_lbl)

	# 4. CODAG Engineering Control Console & Live RPM / Turbine Temperature Gauge Wall
	# Located on Aft-Port Bulkhead (X = -2.75, Z = +11.40, facing -Z) -> wide clear aisle X in [-1.2..+1.2]!
	var ctrl := Node3D.new()
	ctrl.name = "CODAGControlConsole"
	ctrl.position = Vector3(-2.75, 0.0, 11.40)
	eng.add_child(ctrl)

	InteriorVisualUtils.add_box(ctrl, Vector3(0.0, 0.45, -0.18), Vector3(2.25, 0.90, 0.58), _m_console_body, true, false)
	InteriorVisualUtils.add_box(ctrl, Vector3(0.0, 0.92, -0.18), Vector3(2.30, 0.05, 0.64), _m_rib_steel, false, false)
	# Backlit Gauge Wall Panel above desk
	InteriorVisualUtils.add_box(ctrl, Vector3(0.0, 1.68, 0.14), Vector3(2.32, 1.20, 0.10), _m_console_body, false, false)
	InteriorVisualUtils.add_box(ctrl, Vector3(0.0, 2.26, 0.08), Vector3(2.34, 0.06, 0.06), _m_rib_steel, false, false)

	# 4 Live Animated Emissive Telemetry Bar Meters (Port/Stbd RPM + Port/Stbd Exhaust Temp, no_batch!)
	var bar_xs: Array[float] = [-0.82, -0.52, 0.52, 0.82]
	for bi: int in range(4):
		var bx: float = bar_xs[bi]
		InteriorVisualUtils.add_box(ctrl, Vector3(bx, 1.56, 0.08), Vector3(0.16, 0.68, 0.02), _m_iron_dark, false, false)
		var b_mat: Material = _m_cyan_glow if bi < 2 else _m_amber_glow
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.60, 0.025)
		bm.material = b_mat
		var bmi := MeshInstance3D.new()
		bmi.set_meta("no_batch", true)
		bmi.mesh = bm
		bmi.position = Vector3(bx, 1.32, 0.065)
		bmi.scale = Vector3(1.0, 0.22, 1.0)
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ctrl.add_child(bmi)
		match bi:
			0: _rpm_bar_l = bmi
			1: _rpm_bar_r = bmi
			2: _temp_bar_l = bmi
			3: _temp_bar_r = bmi

	var glbl := Label3D.new()
	glbl.position = Vector3(0.0, 1.72, 0.06)
	glbl.rotation.y = PI
	glbl.text = "CODAG M55R LIVE\nM90FR: 0 RPM\n10D49: 480 RPM\nKHÍ XẢ: 215 C\nEOT: STOP · 0.0 KM/H"
	glbl.font_size = 17
	glbl.pixel_size = 0.0020
	glbl.modulate = Color(0.86, 0.98, 1.0)
	glbl.outline_size = 4
	glbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ctrl.add_child(glbl)
	_codag_gauge_label = glbl

	# Engineering operator stool at left end of console (X = -3.35, Z = +10.42)
	InteriorVisualUtils.add_cyl(eng, Vector3(-3.35, 0.26, 10.42), 0.04, 0.22, 0.52, _m_iron_dark, true, false, 10)
	InteriorVisualUtils.add_cyl(eng, Vector3(-3.35, 0.53, 10.42), 0.21, 0.21, 0.07, _m_leather_dark, false, false, 12)
	_register_slot("codag_console_eng", "type_console", Vector3(-3.35, 0.0, 10.42), PI, 0.525)

	_register_interactable(
		"hq179_engine_check",
		"[E] Kiểm Tra Tổ Hợp Máy CODAG M90FR / 10D49",
		Vector3(-2.15, 1.15, 10.45),
		2.75
	)


# ==============================================================================
# COMPARTMENT 4: CREW BERTHING & CAPTAIN / COMMANDER PRIVATE CABIN (Z [+12..+24])
# ==============================================================================

func _build_comp4_crew_and_captain_cabin() -> void:
	var qtr := Node3D.new()
	qtr.name = "Comp4_CrewAndCaptainCabin"
	_room_root.add_child(qtr)

	var m_gold := WorldBuilderUtils.get_mat("gold")
	var m_haz := WorldBuilderUtils.get_mat("yellow_paint")
	var m_red := WorldBuilderUtils.get_mat("red_crimson")
	var m_ceramic := _reg_mat(InteriorVisualUtils.make_pbr_mat("stucco_white", Color(0.95, 0.96, 0.98), Vector3(0.5, 0.5, 0.5), 0.14, 0.30, 0.05))
	var m_hull_mini := _make_painted_steel(Color(0.52, 0.57, 0.62), 0.72, 0.22, 0.20)

	# --------------------------------------------------------------------------
	# FORWARD HALF: KHU NGHI THUY THU DOAN (Z in [+12.0, +17.8])
	# --------------------------------------------------------------------------
	# 2-Tier Naval Bunk Beds on Port & Starboard (X = +-3.32, Z = +14.95)
	for sx: float in [-1.0, 1.0]:
		var bk := Node3D.new()
		bk.name = "NavalBunk_%s" % ("Port" if sx < 0.0 else "Stbd")
		bk.position = Vector3(sx * 3.35, 0.0, 14.95)
		qtr.add_child(bk)

		# 4 tubular steel posts
		for px: float in [-0.52, 0.52]:
			for pz: float in [-1.05, 1.05]:
				InteriorVisualUtils.add_box(bk, Vector3(px, 1.08, pz), Vector3(0.06, 2.16, 0.06), _m_rib_steel, false, false)
		# Lower & Upper bunk frames, mattresses, white sheets, navy blankets & pillows
		for tier: int in range(2):
			var by: float = 0.44 + float(tier) * 1.06
			InteriorVisualUtils.add_box(bk, Vector3(0.0, by, 0.0), Vector3(1.06, 0.09, 2.12), _m_rib_steel, tier == 0, false)
			InteriorVisualUtils.add_box(bk, Vector3(0.0, by + 0.10, 0.0), Vector3(0.98, 0.14, 2.02), _m_fabric_white, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(0.0, by + 0.18, 0.26), Vector3(0.96, 0.05, 1.38), _m_fabric_navy, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(0.0, by + 0.20, -0.74), Vector3(0.66, 0.11, 0.34), _m_fabric_white, false, false)
			# Guard rail & small reading lamp
			InteriorVisualUtils.add_box(bk, Vector3(-sx * 0.51, by + 0.26, 0.0), Vector3(0.03, 0.12, 1.30), _m_rib_steel, false, false)
			InteriorVisualUtils.add_box(bk, Vector3(sx * 0.48, by + 0.48, -0.82), Vector3(0.06, 0.06, 0.16), _m_led_warm, false, false)
		# Pure footprint collider (0 MeshInstance3D -> preserves full 2-tier bunk visibility!)
		_add_invisible_collider(bk, Vector3(0.0, 1.05, 0.0), Vector3(1.12, 2.10, 2.16), "BunkFootprintCol")

		# Steel Crew Lockers flanking each bunk (Z = +12.95 & Z = +16.90)
		for lz: float in [12.95, 16.90]:
			InteriorVisualUtils.add_box(qtr, Vector3(sx * 3.85, 1.02, lz), Vector3(0.72, 2.04, 0.96), _m_dado_navy, true, false)
			InteriorVisualUtils.add_box(qtr, Vector3(sx * 3.47, 1.15, lz), Vector3(0.03, 0.22, 0.05), m_gold, false, false)

	# Compact Crew Mess / Recreation Table (X = 0.0, Z = +15.05) — wide 1.8m clearance on both sides!
	var mess := Node3D.new()
	mess.name = "CrewMessTable"
	mess.position = Vector3(0.0, 0.0, 15.05)
	qtr.add_child(mess)
	InteriorVisualUtils.add_box(mess, Vector3(0.0, 0.38, 0.0), Vector3(1.26, 0.74, 0.44), _m_rib_steel, true, false)
	InteriorVisualUtils.add_box(mess, Vector3(0.0, 0.78, 0.0), Vector3(1.56, 0.07, 0.88), _m_wood_birch, true, false)
	# Two naval mess benches
	for bz: float in [-0.74, 0.74]:
		InteriorVisualUtils.add_box(mess, Vector3(0.0, 0.24, bz), Vector3(1.26, 0.46, 0.28), _m_rib_steel, true, false)
		InteriorVisualUtils.add_box(mess, Vector3(0.0, 0.49, bz), Vector3(1.36, 0.06, 0.34), _m_fabric_navy, false, false)
	# Thermos & ceramic mugs
	InteriorVisualUtils.add_cyl(mess, Vector3(-0.34, 0.94, 0.05), 0.065, 0.070, 0.26, WorldBuilderUtils.get_mat("stainless"), false, false, 10)
	InteriorVisualUtils.add_cyl(mess, Vector3( 0.18, 0.87, -0.14), 0.042, 0.038, 0.10, m_ceramic, false, false, 8)
	InteriorVisualUtils.add_cyl(mess, Vector3( 0.36, 0.87,  0.14), 0.042, 0.038, 0.10, m_ceramic, false, false, 8)
	# Seated opposite duty_petty_officer (+0.42, Z=14.31, PI) on the South Crew Mess bench (-0.42, Z=15.79, 0.0)
	_register_slot("crew_mess_bench", "read_book", Vector3(-0.42, 0.0, 15.79), 0.0, 0.52)

	# --------------------------------------------------------------------------
	# WOOD-TRIMMED PARTITION BULKHEAD WITH WIDE OPEN ARCHWAY (Z = +17.80)
	# --------------------------------------------------------------------------
	var part := Node3D.new()
	part.name = "CaptainCabinPartition"
	part.position = Vector3(0.0, 0.0, 17.80)
	qtr.add_child(part)
	# Wide 2.10m permanently open doorway (X in [-1.05, +1.05])
	InteriorVisualUtils.add_box(part, Vector3(-2.725, ROOM_H * 0.5, 0.0), Vector3(3.35, ROOM_H, 0.22), _m_wall_cabin, true, false)
	InteriorVisualUtils.add_box(part, Vector3( 2.725, ROOM_H * 0.5, 0.0), Vector3(3.35, ROOM_H, 0.22), _m_wall_cabin, true, false)
	InteriorVisualUtils.add_box(part, Vector3(0.0, 2.75, 0.0), Vector3(2.14, ROOM_H - 2.30, 0.22), _m_wall_cabin, true, false)
	# Varnished mahogany archway casing + brass nameplate
	InteriorVisualUtils.add_box(part, Vector3(-1.06, 1.15, 0.0), Vector3(0.10, 2.30, 0.28), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(part, Vector3( 1.06, 1.15, 0.0), Vector3(0.10, 2.30, 0.28), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(part, Vector3(0.0, 2.31, 0.0), Vector3(2.24, 0.10, 0.28), _m_wood_mahogany, false, false)
	InteriorVisualUtils.add_box(part, Vector3(0.0, 2.54, -0.13), Vector3(1.10, 0.22, 0.03), m_gold, false, false)
	var cap_sign := Label3D.new()
	cap_sign.position = Vector3(0.0, 2.54, -0.155)
	cap_sign.rotation.y = PI
	cap_sign.text = "PHÒNG RIÊNG HẠM TRƯỞNG / THỦ TRƯỞNG"
	cap_sign.font_size = 16
	cap_sign.pixel_size = 0.0020
	cap_sign.modulate = Color(0.12, 0.08, 0.04)
	cap_sign.outline_size = 0
	cap_sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.add_child(cap_sign)

	# --------------------------------------------------------------------------
	# AFT HALF: PHONG RIENG HAM TRUONG / THU TRUONG (Z in [+17.80, +24.0])
	# --------------------------------------------------------------------------
	# Woven Naval Cabin Carpet
	var m_rug := StandardMaterial3D.new()
	m_rug.albedo_color = Color(0.92, 0.90, 0.86)
	m_rug.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_rug_pattern.png")
	m_rug.roughness = 0.90
	_reg_mat(m_rug)
	InteriorVisualUtils.add_box(qtr, Vector3(0.0, 0.015, 20.85), Vector3(3.60, 0.014, 4.10), m_rug, false, false)

	# 1. East Sea Nautical Chart Desk (Port Side X = -3.05, Z = +20.20)
	var desk := Node3D.new()
	desk.name = "CaptainChartDesk"
	desk.position = Vector3(-3.05, 0.0, 20.20)
	qtr.add_child(desk)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.39, -0.68), Vector3(0.92, 0.78, 0.44), _m_wood_mahogany, true, false)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.39,  0.68), Vector3(0.92, 0.78, 0.44), _m_wood_mahogany, true, false)
	InteriorVisualUtils.add_box(desk, Vector3(0.0, 0.81,  0.00), Vector3(1.06, 0.07, 1.96), _m_wood_mahogany, true, false)
	# Backlit East Sea nautical chart sheet on desk
	var m_cchart := StandardMaterial3D.new()
	m_cchart.albedo_texture = WorldBuilderUtils.load_tex("interiors/military/art_tactical_east_sea_map.png")
	m_cchart.albedo_color = Color(0.94, 0.96, 0.94)
	m_cchart.roughness = 0.48
	_reg_mat(m_cchart)
	InteriorVisualUtils.add_box(desk, Vector3(0.04, 0.852, 0.0), Vector3(0.74, 0.010, 1.24), m_cchart, false, false)
	# Brass captain's desk lamp (emissive)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.32, 0.92, -0.68), 0.08, 0.11, 0.14, m_gold, false, false, 10)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.32, 1.12, -0.68), 0.02, 0.02, 0.30, m_gold, false, false, 8)
	InteriorVisualUtils.add_cyl(desk, Vector3(-0.26, 1.26, -0.68), 0.08, 0.16, 0.16, _m_led_warm, false, false, 10)
	# Executive swivel chair beside desk
	InteriorVisualUtils.add_cyl(desk, Vector3(0.95, 0.22, 0.0), 0.045, 0.25, 0.44, _m_iron_dark, true, false, 10)
	InteriorVisualUtils.add_box(desk, Vector3(0.95, 0.48, 0.0), Vector3(0.54, 0.11, 0.54), _m_leather_dark, false, false)
	InteriorVisualUtils.add_box(desk, Vector3(1.18, 0.88, 0.0), Vector3(0.10, 0.72, 0.52), _m_leather_dark, false, false)

	# 2. Glass Display Case with Miniature Project 22350 HQ-179 Frigate Model (Port-Aft X = -2.85, Z = +23.22)
	var showcase := Node3D.new()
	showcase.name = "MiniHQ179Showcase"
	showcase.position = Vector3(-2.75, 0.0, 23.18)
	qtr.add_child(showcase)
	InteriorVisualUtils.add_box(showcase, Vector3(0.0, 0.48, 0.0), Vector3(1.78, 0.96, 0.62), _m_wood_mahogany, true, false)
	InteriorVisualUtils.add_box(showcase, Vector3(0.0, 0.98, 0.0), Vector3(1.84, 0.05, 0.68), m_gold, false, false)
	# Miniature Project 22350 Frigate Hull + Pyramidal Poliment Mast + Bow 130mm Turret + Helideck
	InteriorVisualUtils.add_box(showcase, Vector3(0.0, 1.07, 0.0), Vector3(1.42, 0.11, 0.19), m_hull_mini, false, false)
	InteriorVisualUtils.add_box(showcase, Vector3(-0.68, 1.08, 0.0), Vector3(0.24, 0.10, 0.11), m_hull_mini, false, false)
	InteriorVisualUtils.add_box(showcase, Vector3(-0.46, 1.15, 0.0), Vector3(0.10, 0.06, 0.08), m_hull_mini, false, false) # 130mm
	InteriorVisualUtils.add_box(showcase, Vector3(-0.18, 1.19, 0.0), Vector3(0.34, 0.14, 0.16), m_hull_mini, false, false) # Bridge
	InteriorVisualUtils.add_cyl(showcase, Vector3(-0.12, 1.38, 0.0), 0.02, 0.08, 0.28, m_hull_mini, false, false, 4)       # Poliment Mast
	InteriorVisualUtils.add_box(showcase, Vector3(0.28, 1.16, 0.0), Vector3(0.32, 0.10, 0.15), m_hull_mini, false, false)  # Hangar
	InteriorVisualUtils.add_box(showcase, Vector3(0.0, 1.01, 0.0), Vector3(1.44, 0.03, 0.20), m_red, false, false)         # Waterline
	# Glass display hood
	InteriorVisualUtils.add_box(showcase, Vector3(0.0, 1.32, 0.0), Vector3(1.66, 0.64, 0.52), _m_glass_clear, false, false)

	var mini_lbl := Label3D.new()
	mini_lbl.position = Vector3(0.0, 0.72, -0.34)
	mini_lbl.rotation.y = PI
	mini_lbl.text = "MÔ HÌNH KỲ HẠM HQ-179 ĐINH TIÊN HOÀNG · PROJECT 22350"
	mini_lbl.font_size = 14
	mini_lbl.pixel_size = 0.0018
	mini_lbl.modulate = Color(1.0, 0.88, 0.42)
	mini_lbl.outline_size = 3
	mini_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	showcase.add_child(mini_lbl)

	# 3. Cozy Armchair & Hot Tea Service (Starboard-Forward Cabin X = +2.85, Z = +19.55 -> "hq179_captain_tea")
	var tea := Node3D.new()
	tea.name = "CaptainTeaCorner"
	tea.position = Vector3(2.85, 0.0, 19.55)
	qtr.add_child(tea)
	# Armchair facing inward (-X)
	InteriorVisualUtils.add_box(tea, Vector3(0.55, 0.24, 0.0), Vector3(0.76, 0.48, 0.82), _m_fabric_navy, true, false)
	InteriorVisualUtils.add_box(tea, Vector3(0.86, 0.66, 0.0), Vector3(0.18, 0.74, 0.82), _m_fabric_navy, false, false)
	InteriorVisualUtils.add_box(tea, Vector3(0.55, 0.56, -0.37), Vector3(0.72, 0.22, 0.12), _m_fabric_navy, false, false)
	InteriorVisualUtils.add_box(tea, Vector3(0.55, 0.56,  0.37), Vector3(0.72, 0.22, 0.12), _m_fabric_navy, false, false)
	# Low teak tea table + ceramic teapot + 2 tea cups
	InteriorVisualUtils.add_box(tea, Vector3(-0.36, 0.28, 0.0), Vector3(0.68, 0.54, 0.78), _m_wood_mahogany, true, false)
	InteriorVisualUtils.add_box(tea, Vector3(-0.36, 0.57, 0.0), Vector3(0.76, 0.05, 0.86), _m_wood_birch, false, false)
	InteriorVisualUtils.add_cyl(tea, Vector3(-0.36, 0.67, -0.05), 0.085, 0.10, 0.16, m_ceramic, false, false, 10)
	InteriorVisualUtils.add_cyl(tea, Vector3(-0.22, 0.64,  0.20), 0.04, 0.036, 0.08, m_ceramic, false, false, 8)
	InteriorVisualUtils.add_cyl(tea, Vector3(-0.48, 0.64,  0.20), 0.04, 0.036, 0.08, m_ceramic, false, false, 8)

	_register_interactable(
		"hq179_captain_tea",
		"[E] Thưởng Trà Nóng Tại Phòng Hạm Trưởng (+35 Thể lực · +3 Tinh thần)",
		Vector3(2.35, 1.05, 19.55),
		2.45
	)

	# 4. Captain's Rest Bunk & Naval Dress Uniform Wardrobe (Starboard-Aft X = +3.18, Z = +22.25)
	var bed := Node3D.new()
	bed.name = "CaptainRestBunk"
	bed.position = Vector3(3.15, 0.0, 22.35)
	qtr.add_child(bed)
	InteriorVisualUtils.add_box(bed, Vector3(0.0, 0.28, 0.0), Vector3(1.24, 0.56, 2.16), _m_wood_mahogany, true, false)
	InteriorVisualUtils.add_box(bed, Vector3(0.0, 0.63, 0.0), Vector3(1.16, 0.16, 2.04), _m_fabric_white, false, false)
	InteriorVisualUtils.add_box(bed, Vector3(0.0, 0.72, 0.25), Vector3(1.14, 0.06, 1.44), _m_fabric_navy, false, false)
	InteriorVisualUtils.add_box(bed, Vector3(0.0, 0.75, -0.74), Vector3(0.76, 0.14, 0.36), _m_fabric_white, false, false)
	InteriorVisualUtils.add_box(bed, Vector3(0.0, 0.84, -1.06), Vector3(1.26, 0.78, 0.08), _m_wood_mahogany, false, false)

	_register_interactable(
		"hq179_cabin_rest",
		"[E] Nghỉ Ngơi Tại Phòng Riêng Hạm Trưởng HQ-179",
		Vector3(2.35, 1.05, 22.25),
		2.35
	)

	# Naval Wardrobe beside tea corner (X = +3.82, Z = +20.85)
	InteriorVisualUtils.add_box(qtr, Vector3(3.86, 1.06, 20.85), Vector3(0.74, 2.12, 1.02), _m_wood_mahogany, true, false)
	InteriorVisualUtils.add_box(qtr, Vector3(3.47, 1.15, 20.72), Vector3(0.03, 0.24, 0.04), m_gold, false, false)
	InteriorVisualUtils.add_box(qtr, Vector3(3.47, 1.15, 20.98), Vector3(0.03, 0.24, 0.04), m_gold, false, false)

	_register_interactable(
		"hq179_cabin_wardrobe",
		"[E] Mở Tủ Quân Phục Sĩ Quan Kỳ Hạm HQ-179",
		Vector3(3.05, 1.10, 20.85),
		1.95
	)

	# Framed Truong Sa Sunrise Painting & National Flag in Captain's Cabin
	InteriorVisualUtils.add_framed_artwork(qtr, Vector3(-4.26, 1.98, 20.20), PI * 0.5, Vector2(1.72, 1.04), "interiors/military/art_truong_sa_sunrise.png", m_gold, 0.14)
	InteriorVisualUtils.add_framed_artwork(qtr, Vector3( 4.26, 1.98, 22.35), -PI * 0.5, Vector2(1.26, 0.84), "vn_flag.png", m_gold, 0.06)

	# 5. Aft Companionway Exit Door on Stern Bulkhead (X = 0.0, Z = +23.82 -> "exit_to_deck")
	var exit_d := Node3D.new()
	exit_d.name = "AftDeckCompanionwayDoor"
	exit_d.position = Vector3(0.0, 0.0, Z_STERN - 0.12)
	qtr.add_child(exit_d)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.24, 0.0), Vector3(2.08, 2.48, 0.20), _m_rib_steel, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 1.18, -0.07), Vector3(1.56, 2.24, 0.10), _m_dado_navy, false, false)
	InteriorVisualUtils.add_cyl(exit_d, Vector3(0.42, 1.14, -0.15), 0.17, 0.17, 0.05, m_gold, false, false, 12).rotation.x = PI * 0.5
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 2.55, -0.08), Vector3(1.02, 0.10, 0.06), _m_green_glow, false, false)
	InteriorVisualUtils.add_box(exit_d, Vector3(0.0, 0.02, -0.18), Vector3(1.80, 0.03, 0.26), m_haz, false, false)

	var aft_lbl := Label3D.new()
	aft_lbl.position = Vector3(0.0, 2.76, -0.12)
	aft_lbl.rotation.y = PI
	aft_lbl.text = "CỬA LÊN BOONG THƯỢNG TẦNG HQ-179"
	aft_lbl.font_size = 18
	aft_lbl.pixel_size = 0.0023
	aft_lbl.modulate = Color(0.28, 1.0, 0.56)
	aft_lbl.outline_size = 4
	aft_lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	exit_d.add_child(aft_lbl)

	_register_interactable(
		"exit_to_deck",
		"[E] Lên Boong Thượng Tầng HQ-179",
		Vector3(0.0, 1.15, 23.10),
		2.65
	)


# ==============================================================================
# 6 ARTICULATED LIVING NAVAL CREW MEMBERS (HUMANOIDRIGHELPER, LAYER 2, 0 SHADOWS)
# ==============================================================================

func _spawn_six_living_crew() -> void:
	var holder := Node3D.new()
	holder.name = "HQ179InteriorCrew"
	holder.set_meta("no_batch", true)
	_room_root.add_child(holder)

	var c_navy_tr := Color(0.08, 0.14, 0.26)
	var c_white := Color(0.95, 0.96, 0.98)
	var c_gold := Color(0.92, 0.76, 0.22)
	var c_eng_blue := Color(0.16, 0.34, 0.56)

	var l_con_pos := Vector3(-2.55, 0.0, -24.15) + Vector3(sin(-0.18) * 0.98, 0.0, cos(-0.18) * 0.98)
	var r_con_pos := Vector3( 2.55, 0.0, -24.15) + Vector3(sin( 0.18) * 0.98, 0.0, cos( 0.18) * 0.98)

	var specs: Array[Dictionary] = [
		# 1. CIC Radar / 5P-20K Poliment AESA Officer (seated at Front-Left console)
		{
			"role": "cic_radar_officer",
			"pos": l_con_pos,
			"yaw": -0.18,
			"pose": "type_radar",
			"seat_h": 0.525,
			"phase": 0.0,
			"prop": "none",
			"appearance": {
				"face_style": "male_fair",
				"skin_tone": "fair",
				"shirt": c_white,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "ceremonial_white",
				"gear": "officer_k08",
				"hat": "peaked_cap",
				"hat_color": c_white,
			},
		},
		# 2. CIC Weapons / Fire Control Officer (seated at Front-Right console)
		{
			"role": "cic_weapons_officer",
			"pos": r_con_pos,
			"yaw": 0.18,
			"pose": "type_console",
			"seat_h": 0.525,
			"phase": 1.3,
			"prop": "none",
			"appearance": {
				"face_style": "male_medium",
				"skin_tone": "medium",
				"shirt": Color(0.14, 0.24, 0.38),
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "navy_k82",
				"gear": "officer_k08",
				"hat": "comms_headset",
			},
		},
		# 3. Comp 2 VLS Weapons Technician (standing inspecting 48-Cell VLS Status Board)
		{
			"role": "vls_weapons_tech",
			"pos": Vector3(-3.35, 0.0, -2.65),
			"yaw": PI + 0.42,
			"pose": "inspect_cargo",
			"seat_h": 0.46,
			"phase": 2.4,
			"prop": "clipboard",
			"appearance": {
				"face_style": "male_tanned",
				"skin_tone": "tanned",
				"shirt": c_white,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "sailor_stripe",
				"gear": "none",
				"hat": "sailor_cap",
				"hat_color": c_white,
			},
		},
		# 4. Comp 3 CODAG Engine Room Mechanic #1 (inspecting Port M90FR Gas Turbine)
		{
			"role": "codag_engineer_1",
			"pos": Vector3(-1.42, 0.0, 2.85),
			"yaw": PI * 0.5,
			"pose": "repair_weld",
			"seat_h": 0.46,
			"phase": 3.7,
			"prop": "wrench",
			"appearance": {
				"face_style": "male_tanned",
				"skin_tone": "tanned",
				"shirt": Color(0.14, 0.24, 0.38),
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": false,
				"uniform_style": "navy_k82",
				"gear": "none",
				"hat": "sailor_cap",
				"hat_color": c_white,
			},
		},
		# 5. Comp 3 CODAG Chief Machinery Engineer #2 (seated monitoring CODAG Control Console)
		{
			"role": "codag_engineer_2",
			"pos": Vector3(-3.35, 0.0, 10.42),
			"yaw": PI,
			"pose": "type_console",
			"seat_h": 0.525,
			"phase": 4.9,
			"prop": "none",
			"appearance": {
				"face_style": "male_medium",
				"skin_tone": "medium",
				"shirt": c_eng_blue,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": false,
				"uniform_style": "navy_k82",
				"gear": "none",
				"hat": "field_cap",
				"hat_color": Color(0.10, 0.18, 0.32),
			},
		},
		# 6. Comp 4 Watch / Duty Petty Officer (seated at Crew Mess reading duty logbook)
		{
			"role": "duty_petty_officer",
			"pos": Vector3(0.42, 0.0, 14.31),
			"yaw": PI,
			"pose": "read_book_2hand",
			"seat_h": 0.52,
			"phase": 5.8,
			"prop": "open_book",
			"appearance": {
				"face_style": "male_medium",
				"skin_tone": "medium",
				"shirt": c_white,
				"trousers": c_navy_tr,
				"accent": c_gold,
				"short_sleeves": true,
				"uniform_style": "sailor_stripe",
				"gear": "none",
				"hat": "none",
			},
		},
	]

	for sp: Dictionary in specs:
		var role_id: String = str(sp["role"])
		var npc_node := Node3D.new()
		npc_node.name = "HQ179Crew_%s" % role_id
		npc_node.position = sp["pos"] as Vector3
		npc_node.rotation.y = float(sp["yaw"])
		holder.add_child(npc_node)

		var rig: Dictionary = HumanoidRigHelper.build_character_rig(npc_node, false, "male_adult")
		if not rig.is_empty():
			HumanoidRigHelper.apply_appearance(rig, sp["appearance"] as Dictionary)
			var pkind := str(sp["prop"])
			if pkind != "none":
				HumanoidRigHelper.set_prop(rig, pkind)
			HumanoidRigHelper.apply_pose(
				rig,
				str(sp["pose"]),
				float(sp["phase"]),
				0.0,
				1.0,
				0.0,
				0.0,
				0.0,
				0.0,
				float(sp["seat_h"])
			)
		var crew_pos: Vector3 = sp["pos"] as Vector3
		var crew_comp: int = 0 if crew_pos.z < -13.5 else (1 if crew_pos.z < -1.0 else (2 if crew_pos.z < 12.0 else 3))
		_crew_entries.append({
			"role": role_id,
			"node": npc_node,
			"rig": rig,
			"pose": str(sp["pose"]),
			"seat_h": float(sp["seat_h"]),
			"phase": float(sp["phase"]),
			"comp_idx": crew_comp,
		})


# ==============================================================================
# PROCEDURAL ZERO-LEAK CODAG ENGINE ROOM AUDIO (SKIPPED IN HEADLESS!)
# ==============================================================================

func _init_codag_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _cached_codag_room_wav == null:
		_cached_codag_room_wav = _build_codag_room_hum_wav()
	_codag_audio = AudioStreamPlayer.new()
	_codag_audio.name = "HQ179CodagRoomHum"
	_codag_audio.stream = _cached_codag_room_wav
	_codag_audio.volume_db = -30.0
	_codag_audio.pitch_scale = 0.85
	add_child(_codag_audio)
	_codag_audio.play()


static func _build_codag_room_hum_wav() -> AudioStreamWAV:
	const SR: int = 11025
	const DUR: float = 1.6
	var n: int = int(SR * DUR)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i: int in range(n):
		var t: float = float(i) / float(SR)
		var ph: float = TAU * t
		# Deep 10D49 diesel fundamental + M90FR gas turbine smooth whine overtone
		var s: float = (
			sin(ph * 45.0) * 0.34
			+ sin(ph * 90.0) * 0.22
			+ sin(ph * 135.0) * 0.12
			+ sin(ph * 270.0) * 0.055
			+ sin(ph * 420.0) * 0.025
		)
		var v: int = clampi(int(s * 14500.0), -32767, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav


func _update_codag_audio(_dt: float) -> void:
	if _codag_audio == null or not is_instance_valid(_codag_audio):
		return
	var mv_v: Variant = _game_state.get("master_volume") if _game_state != null else 1.0
	var muted_global := AudioServer.is_bus_mute(0) or (mv_v != null and float(mv_v) <= 0.01)
	if _cic_live_cam_active or muted_global:
		if _codag_audio.playing:
			_codag_audio.stream_paused = true
		return
	if _codag_audio.stream_paused:
		_codag_audio.stream_paused = false
	elif not _codag_audio.playing:
		_codag_audio.play()

	var eng_load := clampf(maxf(absf(_cached_eot_norm), absf(_cached_speed_kmh) / MAX_SPEED_KMH), 0.0, 1.0)
	# Proximity attenuation centered on Compartment 3 Engine Room (local Z = +5.5)
	var dist_eng: float = 18.0
	if _player_ref != null and is_instance_valid(_player_ref) and _player_ref is Node3D:
		var pl := to_local((_player_ref as Node3D).global_position)
		dist_eng = absf(pl.z - 5.5)
	var room_prox := clampf(1.0 - maxf(0.0, dist_eng - 6.0) / 20.0, 0.18, 1.0)
	_codag_audio.pitch_scale = lerpf(0.78, 1.50, eng_load)
	var base_db := lerpf(-24.0, -11.5, eng_load)
	var atten_db := lerpf(-13.0, 0.0, room_prox)
	_codag_audio.volume_db = clampf(base_db + atten_db, -38.0, -10.5)


# ==============================================================================
# LIVE TELEMETRY, 48-CELL VLS BOARD, CODAG GAUGES & CIC SUBVIEWPORTS
# ==============================================================================

func _refresh_world_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _hq179_ref == null or not is_instance_valid(_hq179_ref):
		_hq179_ref = tree.get_first_node_in_group("hq179_vessel")
	if _c4isr_ref == null or not is_instance_valid(_c4isr_ref):
		_c4isr_ref = tree.get_first_node_in_group("airspace_c4isr_network")
	if _missile_sim_ref == null or not is_instance_valid(_missile_sim_ref):
		_missile_sim_ref = tree.get_first_node_in_group("missile_defense_simulator")
	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = tree.get_first_node_in_group("player")
	if _hud_ref == null or not is_instance_valid(_hud_ref):
		var main_n := tree.root.get_node_or_null("Main")
		if main_n != null:
			_hud_ref = main_n.get_node_or_null("ExplorationHUD")


func _sync_ship_telemetry() -> void:
	if _hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref.has_method("get_vessel_telemetry_dict"):
		var tv: Variant = _hq179_ref.call("get_vessel_telemetry_dict")
		if tv is Dictionary:
			var d := tv as Dictionary
			if d.has("speed_kmh"):
				_cached_speed_kmh = float(d.get("speed_kmh", 0.0))
			else:
				var mps_to_kmh: float = GameState.MPS_TO_KMH if GameState != null else 3.6
				_cached_speed_kmh = float(d.get("speed_mps", 0.0)) * mps_to_kmh
			_cached_heading_deg = float(d.get("heading_deg", 180.0))
			_cached_eot_norm = float(d.get("eot_norm", 0.0))
			_cached_eot_label = str(d.get("eot_label", "STOP"))
			_cached_ukc_m = float(d.get("ukc_m", 13.3))
			_cached_depth_m = float(d.get("water_depth_m", 17.8))
			_cached_at_berth = bool(d.get("at_home_berth", true))
			_cached_ammo_oniks = int(d.get("ammo_oniks", MAX_ONIKS))
			_cached_ammo_kalibr = int(d.get("ammo_kalibr", MAX_KALIBR))
			_cached_ammo_9m96e2 = int(d.get("ammo_9m96e2", MAX_9M96E2))
			_cached_ammo_9m96d = int(d.get("ammo_9m96d", MAX_9M96D))
			_cached_ammo_130mm = int(d.get("ammo_130mm", MAX_130MM))
			_cached_ammo_ciws = int(d.get("ammo_ciws", MAX_CIWS))
			_cached_ammo_torp = int(d.get("ammo_torp", MAX_TORP))
			var wp_v: Variant = d.get("world_pos", _cached_ship_pos)
			if wp_v is Vector3:
				_cached_ship_pos = wp_v as Vector3
			_cached_ship_yaw = float(d.get("yaw", PI))


func _sync_vls_board() -> void:
	if _vls_board_mm == null or not is_instance_valid(_vls_board_mm) or _vls_board_mm.multimesh == null:
		return
	var ammo_hash := (
		_cached_ammo_oniks
		+ (_cached_ammo_kalibr << 4)
		+ (_cached_ammo_9m96e2 << 8)
		+ (_cached_ammo_9m96d << 13)
	)
	if ammo_hash == _last_vls_ammo_hash:
		return
	_last_vls_ammo_hash = ammo_hash

	var mm := _vls_board_mm.multimesh
	var col_ready := Color(0.18, 1.0, 0.46, 1.0)
	var col_spent := Color(1.0, 0.22, 0.16, 1.0)

	# UKSK Oniks: cells 0..7 (fired cells start from 0 upward matching HQ179Vessel cursor!)
	var oniks_fired := MAX_ONIKS - clampi(_cached_ammo_oniks, 0, MAX_ONIKS)
	for i: int in range(MAX_ONIKS):
		mm.set_instance_color(i, col_spent if i < oniks_fired else col_ready)

	# UKSK Kalibr: cells 8..15
	var kalibr_fired := MAX_KALIBR - clampi(_cached_ammo_kalibr, 0, MAX_KALIBR)
	for i: int in range(MAX_KALIBR):
		mm.set_instance_color(8 + i, col_spent if i < kalibr_fired else col_ready)

	# Redut 9M96E2: cells 16..31
	var e2_fired := MAX_9M96E2 - clampi(_cached_ammo_9m96e2, 0, MAX_9M96E2)
	for i: int in range(MAX_9M96E2):
		mm.set_instance_color(16 + i, col_spent if i < e2_fired else col_ready)

	# Redut 9M96D: cells 32..47
	var d_fired := MAX_9M96D - clampi(_cached_ammo_9m96d, 0, MAX_9M96D)
	for i: int in range(MAX_9M96D):
		mm.set_instance_color(32 + i, col_spent if i < d_fired else col_ready)

	if _vls_board_label != null and is_instance_valid(_vls_board_label):
		_vls_board_label.text = "UKSK: %d/8 ONIKS · %d/8 KALIBR | REDUT: %d/16 E2 · %d/16 D" % [
			_cached_ammo_oniks, _cached_ammo_kalibr, _cached_ammo_9m96e2, _cached_ammo_9m96d
		]


func _sync_codag_gauges() -> void:
	var load_f := clampf(maxf(absf(_cached_eot_norm), absf(_cached_speed_kmh) / MAX_SPEED_KMH), 0.0, 1.0)
	var rpm_scale := clampf(0.14 + load_f * 0.86, 0.14, 1.0)
	var tmp_scale := clampf(0.24 + load_f * 0.72, 0.24, 0.98)

	if _rpm_bar_l != null:
		_rpm_bar_l.scale.y = rpm_scale
		_rpm_bar_l.position.y = 1.24 + rpm_scale * 0.30
	if _rpm_bar_r != null:
		_rpm_bar_r.scale.y = rpm_scale
		_rpm_bar_r.position.y = 1.24 + rpm_scale * 0.30
	if _temp_bar_l != null:
		_temp_bar_l.scale.y = tmp_scale
		_temp_bar_l.position.y = 1.24 + tmp_scale * 0.30
	if _temp_bar_r != null:
		_temp_bar_r.scale.y = tmp_scale
		_temp_bar_r.position.y = 1.24 + tmp_scale * 0.30

	if _codag_gauge_label != null and is_instance_valid(_codag_gauge_label):
		var diesel_rpm := int(round(480.0 + minf(load_f, 0.55) * 920.0))
		var turb_rpm := int(round(lerpf(0.0, 3600.0, clampf((load_f - 0.35) / 0.65, 0.0, 1.0)))) if load_f > 0.42 else 0
		var exhaust_c := int(round(lerpf(215.0, 565.0, load_f)))
		_codag_gauge_label.text = "CODAG M55R LIVE\nM90FR: %d RPM\n10D49: %d RPM\nKHÍ XẢ: %d C\nEOT: %s · %.1f KM/H" % [
			turb_rpm, diesel_rpm, exhaust_c, _cached_eot_label, _cached_speed_kmh
		]


func _get_hq179_world_xf() -> Transform3D:
	if _hq179_ref != null and is_instance_valid(_hq179_ref) and _hq179_ref is Node3D:
		return (_hq179_ref as Node3D).global_transform
	return Transform3D(Basis(Vector3.UP, _cached_ship_yaw), _cached_ship_pos)


func _sync_live_feed(_force: bool) -> void:
	if _live_feed_paused or not is_inside_tree():
		return
	if _live_vp == null or _live_cam == null:
		return
	if not is_instance_valid(_live_vp) or not is_instance_valid(_live_cam):
		return

	var ship_xf := _get_hq179_world_xf()
	var cam_pos := ship_xf * Vector3(14.0, 15.0, -4.0)
	var cam_tgt := ship_xf * Vector3(0.0, 6.5, -28.0)
	if OceanPhysics != null:
		var wy := OceanPhysics.sample_wave_height(cam_pos.x, cam_pos.z)
		cam_pos.y = maxf(cam_pos.y, wy + 3.2)

	_live_cam.cull_mask = 1
	if cam_pos.distance_squared_to(cam_tgt) > 0.1:
		_live_cam.global_transform = Transform3D(Basis.IDENTITY, cam_pos).looking_at(cam_tgt, Vector3.UP)
	_live_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

	var vls_tot := _cached_ammo_oniks + _cached_ammo_kalibr + _cached_ammo_9m96e2 + _cached_ammo_9m96d
	if _wall_footer_label != null and is_instance_valid(_wall_footer_label):
		_wall_footer_label.text = "%.1f KM/H · HDG %03.0f DEG · UKC %.1fm · VLS: %d/48 · [E] HỎA LỰC" % [
			_cached_speed_kmh, _cached_heading_deg, _cached_ukc_m, vls_tot
		]
	if _wall_status_dot_mat != null:
		var pulse := 1.4 + 1.4 * absf(sin(_anim_time * 4.0))
		var dot_col := Color(1.0, 0.30, 0.22) if (_cached_air_tracks + _cached_sea_tracks) > 0 else Color(0.18, 1.0, 0.48)
		_wall_status_dot_mat.albedo_color = dot_col
		_wall_status_dot_mat.emission = dot_col
		_wall_status_dot_mat.emission_energy_multiplier = pulse


func _build_poliment_radar_bg() -> Image:
	var img := Image.create(RADAR_W, RADAR_H, false, Image.FORMAT_RGBA8)
	var bg := Color(0.012, 0.036, 0.078, 1.0)
	var cyan := Color(0.24, 0.92, 1.0, 1.0)
	var ring_c := Color(0.10, 0.36, 0.54, 1.0)
	var spoke_c := Color(0.06, 0.22, 0.36, 1.0)
	var green := Color(0.20, 1.0, 0.54, 1.0)
	img.fill(bg)

	# Left circular 5P-20K Poliment AESA 360-deg radar scope (center 114, 128, max_r 86)
	var cx := 114
	var cy := 128
	var max_r := 86
	for si: int in range(8):
		var a := (float(si) / 8.0) * TAU
		_r_draw_line(img, cx, cy, cx + int(round(cos(a) * float(max_r))), cy + int(round(sin(a) * float(max_r))), spoke_c, 1)
	for rr: int in [22, 43, 64, 86]:
		_r_draw_circle_outline(img, cx, cy, rr, ring_c)

	# Top Header Bar
	img.fill_rect(Rect2i(0, 0, RADAR_W, 24), Color(0.02, 0.10, 0.22, 1.0))
	_r_draw_text_5x7(img, "5P-20K POLIMENT AESA · HQ-179 C4ISR", 8, 9, cyan)

	# Right Telemetry & 48-Cell VLS Summary Column
	var rx := 212
	var rw := RADAR_W - rx - 8
	img.fill_rect(Rect2i(rx, 30, rw, RADAR_H - 38), Color(0.018, 0.072, 0.145, 1.0))
	_r_draw_rect_outline(img, rx, 30, rw, RADAR_H - 38, Color(0.14, 0.54, 0.72, 1.0), 1)
	img.fill_rect(Rect2i(rx + 6, 86, rw - 12, 1), Color(0.12, 0.44, 0.62, 1.0))
	img.fill_rect(Rect2i(rx + 6, 158, rw - 12, 1), Color(0.12, 0.44, 0.62, 1.0))
	_r_draw_text_5x7(img, "POLIMENT AESA 3.6 KM", rx + 7, 186, cyan)
	_r_draw_text_5x7(img, "CODAG M55R · SSCD 24/7", rx + 7, 204, green)

	_r_draw_rect_outline(img, 1, 1, RADAR_W - 2, RADAR_H - 2, cyan, 2)
	return img


func _sync_radar_display() -> void:
	if _live_feed_paused or not is_inside_tree():
		return
	if _radar_tex == null or _radar_img == null or _radar_bg == null:
		return

	_radar_img.copy_from(_radar_bg)
	var cyan := Color(0.24, 0.92, 1.0, 1.0)
	var green := Color(0.20, 1.0, 0.54, 1.0)
	var amber := Color(1.0, 0.80, 0.26, 1.0)
	var red := Color(1.0, 0.30, 0.24, 1.0)
	var txt_w := Color(0.88, 0.96, 1.0, 1.0)

	var cx := 114
	var cy := 128
	var max_r := 86.0
	var sweep_rad := fposmod(_anim_time * 1.55, TAU)
	var ship_xz := Vector2(_cached_ship_pos.x, _cached_ship_pos.z)

	# 4-face AESA phased-array phosphor sweep
	for ti: int in range(5):
		var frac := (1.0 - float(ti) / 5.0) * 0.55
		var a := sweep_rad - float(ti) * 0.08
		var tcol := Color(0.04 + cyan.r * frac, 0.14 + cyan.g * frac, 0.22 + cyan.b * frac, 1.0)
		_r_draw_line(_radar_img, cx, cy, cx + int(round(cos(a) * max_r)), cy + int(round(sin(a) * max_r)), tcol, 1)
	_r_draw_line(_radar_img, cx, cy, cx + int(round(cos(sweep_rad) * max_r)), cy + int(round(sin(sweep_rad) * max_r)), cyan.lightened(0.35), 2)

	# Own-ship HQ-179 marker + heading vector at PPI center
	var h_rad := deg_to_rad(_cached_heading_deg)
	_r_draw_line(_radar_img, cx, cy, cx + int(round(sin(h_rad) * 18.0)), cy - int(round(cos(h_rad) * 18.0)), amber, 2)
	_r_fill_circle(_radar_img, cx, cy, 4, amber)
	_r_draw_circle_outline(_radar_img, cx, cy, 8, cyan)

	# Scale 3600m Poliment AESA dome -> max_r
	var scale_m := max_r / 3600.0
	var ts_ofs := (Vector2(0.0, -180.0) - ship_xz) * scale_m
	if ts_ofs.length() <= max_r * 0.92:
		_r_draw_circle_outline(_radar_img, cx + int(round(ts_ofs.x)), cy + int(round(ts_ofs.y)), 6, Color(0.28, 0.86, 0.56, 1.0))

	# Friendly units & live C4ISR tracks directly from snapshot (zero-alloc)
	_cached_air_tracks = 0
	_cached_sea_tracks = 0
	if _c4isr_ref != null and is_instance_valid(_c4isr_ref) and _c4isr_ref.has_method("get_c4isr_snapshot"):
		var snap_v: Variant = _c4isr_ref.call("get_c4isr_snapshot")
		if snap_v is Dictionary:
			var snap := snap_v as Dictionary
			var fu_v: Variant = snap.get("friendly_units", [])
			if fu_v is Array:
				var f_drawn := 0
				for uv: Variant in (fu_v as Array):
					if f_drawn >= 20:
						break
					if uv is Dictionary:
						var ud := uv as Dictionary
						if str(ud.get("id", "")) == "hq179":
							continue
						var up: Vector3 = ud.get("pos", Vector3.ZERO) as Vector3
						var ofs := (Vector2(up.x, up.z) - ship_xz) * scale_m
						if ofs.length() <= max_r * 0.90:
							var fcol := cyan if str(ud.get("domain", "SEA")) == "AIR" else green
							_r_fill_circle(_radar_img, cx + int(round(ofs.x)), cy + int(round(ofs.y)), 2, fcol)
						f_drawn += 1

			var tr_v: Variant = snap.get("active_tracks", [])
			if tr_v is Array:
				var t_drawn := 0
				for tv: Variant in (tr_v as Array):
					if t_drawn >= 8:
						break
					if tv is Dictionary:
						var td := tv as Dictionary
						var tp: Vector3 = td.get("pos", Vector3.ZERO) as Vector3
						var dom := str(td.get("domain", "AIR"))
						if dom == "AIR":
							_cached_air_tracks += 1
						else:
							_cached_sea_tracks += 1
						var tofs := (Vector2(tp.x, tp.z) - ship_xz) * scale_m
						if tofs.length() > max_r * 0.90:
							tofs = tofs.normalized() * (max_r * 0.90)
						var tpx := cx + int(round(tofs.x))
						var tpy := cy + int(round(tofs.y))
						var iff_s := str(td.get("iff", "UNKNOWN"))
						var tcol := red if iff_s == "HOSTILE" else (green if iff_s == "CIVIL_SAFE" else amber)
						if dom == "AIR":
							_r_draw_diamond_outline(_radar_img, tpx, tpy, 4, tcol)
						else:
							_r_draw_rect_outline(_radar_img, tpx - 3, tpy - 3, 7, 7, tcol, 1)
						_r_draw_text_5x7(_radar_img, str(td.get("callsign", "TRK")).left(7), mini(tpx + 6, 166), clampi(tpy - 3, 28, RADAR_H - 12), tcol)
						t_drawn += 1

	# Top right clock
	var clock_str := str(_game_state.call("get_time_string")) if (_game_state != null and _game_state.has_method("get_time_string")) else "06:45"
	_r_draw_text_5x7(_radar_img, clock_str, RADAR_W - 42, 9, txt_w)

	# Right Telemetry & 48-Cell VLS Summary Column
	var rx := 212
	_r_draw_text_5x7(_radar_img, "TOC DO: %.1f KM/H" % _cached_speed_kmh, rx + 7, 38, txt_w)
	_r_draw_text_5x7(_radar_img, "HDG:%03.0f · %s" % [_cached_heading_deg, _cached_eot_label.left(8)], rx + 7, 54, cyan)
	var ukc_col := green if _cached_ukc_m >= 5.0 else (amber if _cached_ukc_m >= 2.2 else red)
	_r_draw_text_5x7(_radar_img, "UKC   : %.1f M" % _cached_ukc_m, rx + 7, 70, ukc_col)

	var vls_tot := _cached_ammo_oniks + _cached_ammo_kalibr + _cached_ammo_9m96e2 + _cached_ammo_9m96d
	_r_draw_text_5x7(_radar_img, "VLS 48 ONG: %d/48" % vls_tot, rx + 7, 94, green if vls_tot > 0 else red)
	_r_draw_text_5x7(_radar_img, "ONIKS %d/8 KAL %d/8" % [_cached_ammo_oniks, _cached_ammo_kalibr], rx + 7, 110, amber)
	_r_draw_text_5x7(_radar_img, "E2 %d/16 96D %d/16" % [_cached_ammo_9m96e2, _cached_ammo_9m96d], rx + 7, 126, cyan)
	_r_draw_text_5x7(_radar_img, "130:%d CIWS:%d NL:%d" % [_cached_ammo_130mm, _cached_ammo_ciws, _cached_ammo_torp], rx + 7, 142, txt_w)

	var tr_col := red if (_cached_air_tracks + _cached_sea_tracks) > 0 else green
	_r_draw_text_5x7(_radar_img, "C4ISR: %d AIR %d SEA" % [_cached_air_tracks, _cached_sea_tracks], rx + 7, 168, tr_col)

	_radar_tex.update(_radar_img)


static func _r_put_px(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, col)


static func _r_fill_circle(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var r2 := r * r
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				_r_put_px(img, cx + dx, cy + dy, col)


static func _r_draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var steps := clampi(r * 4, 24, 120)
	for i in range(steps):
		var a := float(i) * (TAU / float(steps))
		_r_put_px(img, cx + int(round(cos(a) * float(r))), cy + int(round(sin(a) * float(r))), col)


static func _r_draw_diamond_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	_r_draw_line(img, cx, cy - r, cx + r, cy, col, 1)
	_r_draw_line(img, cx + r, cy, cx, cy + r, col, 1)
	_r_draw_line(img, cx, cy + r, cx - r, cy, col, 1)
	_r_draw_line(img, cx - r, cy, cx, cy - r, col, 1)


static func _r_draw_rect_outline(img: Image, x: int, y: int, w: int, h: int, col: Color, thick: int = 1) -> void:
	img.fill_rect(Rect2i(x, y, w, thick), col)
	img.fill_rect(Rect2i(x, y + h - thick, w, thick), col)
	img.fill_rect(Rect2i(x, y, thick, h), col)
	img.fill_rect(Rect2i(x + w - thick, y, thick, h), col)


static func _r_draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color, thick: int = 1) -> void:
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
		_r_put_px(img, cx, cy, col)
		if thick > 1:
			_r_put_px(img, cx + 1, cy, col)
			_r_put_px(img, cx, cy + 1, col)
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


static func _r_draw_text_5x7(img: Image, raw_text: String, x0: int, y0: int, col: Color) -> void:
	var cx := x0
	var up := raw_text.to_upper()
	var n := up.length()
	for i in range(n):
		var ch := up.substr(i, 1)
		if ch == " ":
			cx += 4
			continue
		var rows_v: Variant = RADAR_FONT_5X7.get(ch, null)
		if rows_v is Array:
			var rows := rows_v as Array
			for r in range(7):
				var bits: int = int(rows[r])
				if bits == 0:
					continue
				for c in range(5):
					if (bits & (1 << (4 - c))) != 0:
						_r_put_px(img, cx + c, y0 + r, col)
		cx += 6


# ==============================================================================
# CIC INTEGRATED FIRE CONTROL OVERLAY (CANVASLAYER 36) & LAYER-1 LIVE WEAPON CAM
# ==============================================================================

func _build_cic_obs_camera_and_ui() -> void:
	# Layer-1 Fullscreen Observation Camera (strictly cull_mask = 1, far = 11000, top_level = true)
	_obs_cam = Camera3D.new()
	_obs_cam.name = "HQ179CICLiveObsCamera"
	_obs_cam.top_level = true
	_obs_cam.cull_mask = 1
	_obs_cam.fov = 56.0
	_obs_cam.near = 0.5
	_obs_cam.far = OBS_CAM_FAR
	_obs_cam.current = false
	add_child(_obs_cam)

	# Shared naval glass styles (0 emojis, touch-safe >= 44px)
	_style_glass = TacticalHUDWidgets.make_glass_style(Color(0.02, 0.07, 0.14, 0.93), TacticalHUDWidgets.BORDER_CYAN, 12, 12.0, 8.0, 1)
	_style_btn = TacticalHUDWidgets.make_glass_style(TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 10, 8.0, 5.0, 1)
	_style_active = TacticalHUDWidgets.make_glass_style(Color(0.06, 0.34, 0.48, 0.94), Color(0.46, 0.96, 1.0, 0.96), 10, 8.0, 5.0, 1)
	_style_orange = TacticalHUDWidgets.make_glass_style(Color(0.42, 0.16, 0.05, 0.94), TacticalHUDWidgets.BORDER_ORANGE, 10, 8.0, 5.0, 1)
	_style_gold = TacticalHUDWidgets.make_glass_style(Color(0.24, 0.17, 0.04, 0.94), TacticalHUDWidgets.BORDER_BRASS, 10, 8.0, 5.0, 1)
	_style_danger = TacticalHUDWidgets.make_glass_style(Color(0.34, 0.09, 0.11, 0.94), TacticalHUDWidgets.BORDER_DANGER, 10, 8.0, 5.0, 1)
	_style_pressed = TacticalHUDWidgets.make_glass_style(Color(0.16, 0.48, 0.64, 0.96), Color(0.88, 0.99, 1.0, 0.98), 10, 8.0, 5.0, 1)

	_fire_ctrl_layer = CanvasLayer.new()
	_fire_ctrl_layer.name = "HQ179CICFireControlLayer"
	_fire_ctrl_layer.layer = 36
	_fire_ctrl_layer.visible = false
	add_child(_fire_ctrl_layer)

	_panel_backdrop = ColorRect.new()
	_panel_backdrop.name = "CICModalBackdrop"
	_panel_backdrop.color = Color(0.01, 0.03, 0.07, 0.46)
	_panel_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel_backdrop.visible = false
	_fire_ctrl_layer.add_child(_panel_backdrop)

	_fire_safe_root = Control.new()
	_fire_safe_root.name = "CICSafeRoot"
	_fire_safe_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fire_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fire_ctrl_layer.add_child(_fire_safe_root)

	# --- A. Centered Compact CIC Fire Control Modal Card ---
	_panel_card = PanelContainer.new()
	_panel_card.name = "CICFireControlCard"
	_panel_card.add_theme_stylebox_override("panel", _style_glass)
	_panel_card.visible = false
	_fire_safe_root.add_child(_panel_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_panel_card.add_child(vb)

	# Header row
	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 8)
	vb.add_child(h_row)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	h_row.add_child(title_vb)

	_panel_title_lbl = Label.new()
	_panel_title_lbl.text = "ĐÀI HỎA LỰC TÍCH HỢP CIC · HQ-179 ĐINH TIÊN HOÀNG"
	_panel_title_lbl.add_theme_font_size_override("font_size", 14)
	_panel_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.44))
	_panel_title_lbl.clip_text = true
	_panel_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_vb.add_child(_panel_title_lbl)

	_panel_lbl_sub = Label.new()
	_panel_lbl_sub.text = "0.0 KM/H · HDG 180° · UKC 13.3m · VLS 48/48"
	_panel_lbl_sub.add_theme_font_size_override("font_size", 11)
	_panel_lbl_sub.add_theme_color_override("font_color", Color(0.68, 0.92, 1.0))
	_panel_lbl_sub.clip_text = true
	_panel_lbl_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_vb.add_child(_panel_lbl_sub)

	_panel_close_btn = TacticalHUDWidgets.make_naval_btn("Đóng", Vector2(68, 38), _style_danger, _style_pressed, Color(1.0, 0.92, 0.90), "exit", Color(1.0, 0.80, 0.76), 12)
	_panel_close_btn.clip_text = true
	_panel_close_btn.pressed.connect(_close_fire_panel)
	h_row.add_child(_panel_close_btn)

	# Row 1: 4 VLS Missile Systems (Oniks, Kalibr, 9M96E2, 9M96D)
	var row_vls := HBoxContainer.new()
	row_vls.add_theme_constant_override("separation", 5)
	row_vls.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row_vls)

	var w_specs_1: Array[Array] = [
		["oniks", "Oniks (8/8)", "missile", Color(1.0, 0.56, 0.28), _style_orange],
		["kalibr", "Kalibr (8/8)", "missile", Color(1.0, 0.80, 0.32), _style_gold],
		["9m96e2", "9M96E2 (16/16)", "radar", Color(0.46, 0.94, 1.0), _style_btn],
		["9m96d", "9M96D (16/16)", "shield", Color(0.42, 0.88, 1.0), _style_btn],
	]
	for ws: Array in w_specs_1:
		var wid: String = str(ws[0])
		var b := TacticalHUDWidgets.make_naval_btn(str(ws[1]), Vector2(72, 42), ws[4] as StyleBox, _style_pressed, Color(0.96, 0.99, 1.0), str(ws[2]), ws[3] as Color, 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(_on_cic_weapon_pressed.bind(wid))
		row_vls.add_child(b)
		_weapon_buttons[wid] = b

	# Row 2: 130mm Naval Gun, Palash CIWS, Paket-NK Torpedoes
	var row_gun := HBoxContainer.new()
	row_gun.add_theme_constant_override("separation", 5)
	row_gun.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row_gun)

	var w_specs_2: Array[Array] = [
		["130mm", "Pháo 130mm (60/60)", "cannon", Color(1.0, 0.86, 0.44), _style_btn],
		["ciws", "Palash CIWS (12/12)", "fire", Color(1.0, 0.64, 0.26), _style_btn],
		["torp", "Paket-NK (8/8)", "torpedo", Color(0.42, 0.96, 0.88), _style_btn],
	]
	for ws: Array in w_specs_2:
		var wid: String = str(ws[0])
		var b := TacticalHUDWidgets.make_naval_btn(str(ws[1]), Vector2(88, 42), ws[4] as StyleBox, _style_pressed, Color(0.96, 0.99, 1.0), str(ws[2]), ws[3] as Color, 11)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(_on_cic_weapon_pressed.bind(wid))
		row_gun.add_child(b)
		_weapon_buttons[wid] = b

	# Row 3: Live Cam Toggle + Direct Watch Bow VLS Deck Button
	var row_cam := HBoxContainer.new()
	row_cam.add_theme_constant_override("separation", 5)
	vb.add_child(row_cam)

	_btn_live_cam_toggle = TacticalHUDWidgets.make_naval_btn(
		"Live Cam Ống Phóng & Bám Đuôi: BẬT",
		Vector2(140, 40),
		_style_active,
		_style_pressed,
		Color(0.94, 1.0, 1.0),
		"camera",
		Color(0.46, 0.96, 1.0),
		11
	)
	_btn_live_cam_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_live_cam_toggle.clip_text = true
	_btn_live_cam_toggle.pressed.connect(_on_toggle_live_cam_pref)
	row_cam.add_child(_btn_live_cam_toggle)

	_btn_watch_deck = TacticalHUDWidgets.make_naval_btn(
		"Xem Boong VLS Trực Tiếp",
		Vector2(124, 40),
		_style_gold,
		_style_pressed,
		Color(1.0, 0.96, 0.82),
		"eye",
		Color(1.0, 0.88, 0.44),
		11
	)
	_btn_watch_deck.clip_text = true
	_btn_watch_deck.pressed.connect(func() -> void: _enter_cic_live_cam(0, false))
	row_cam.add_child(_btn_watch_deck)

	_panel_lbl_status = Label.new()
	_panel_lbl_status.text = "Chọn vũ khí để khai hỏa trực tiếp từ CIC HQ-179 (ESC để đóng)."
	_panel_lbl_status.add_theme_font_size_override("font_size", 11)
	_panel_lbl_status.add_theme_color_override("font_color", Color(0.82, 0.96, 0.88))
	_panel_lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_panel_lbl_status)

	# --- B. Layer-1 Live Cam Floating Bar (visible ONLY during _cic_live_cam_active, 100% responsive!) ---
	_live_cam_bar = Control.new()
	_live_cam_bar.name = "CICLiveCamBar"
	_live_cam_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_live_cam_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_bar.visible = false
	_fire_safe_root.add_child(_live_cam_bar)

	# Top-Left Status Badge (dynamically bounded in _refresh_fire_ui_layout -> 0px overlap!)
	_live_cam_top_badge = PanelContainer.new()
	_live_cam_top_badge.add_theme_stylebox_override("panel", _style_glass)
	_live_cam_top_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_top_badge.anchor_left = 0.0; _live_cam_top_badge.anchor_top = 0.0
	_live_cam_top_badge.anchor_right = 0.0; _live_cam_top_badge.anchor_bottom = 0.0
	_live_cam_bar.add_child(_live_cam_top_badge)

	_live_cam_badge_lbl = Label.new()
	_live_cam_badge_lbl.text = "LIVE CAM BOONG VLS HQ-179 · LAYER 1 TRỰC TIẾP"
	_live_cam_badge_lbl.add_theme_font_size_override("font_size", 12)
	_live_cam_badge_lbl.add_theme_color_override("font_color", Color(0.46, 0.96, 1.0))
	_live_cam_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_live_cam_badge_lbl.clip_text = true
	_live_cam_badge_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_live_cam_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_top_badge.add_child(_live_cam_badge_lbl)

	# Top-Right Controls: Switch Cam Angle + [Quay Lai Phong CIC]
	_live_cam_tr_hb = HBoxContainer.new()
	_live_cam_tr_hb.alignment = BoxContainer.ALIGNMENT_END
	_live_cam_tr_hb.add_theme_constant_override("separation", 6)
	_live_cam_tr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_tr_hb.anchor_left = 1.0; _live_cam_tr_hb.anchor_top = 0.0
	_live_cam_tr_hb.anchor_right = 1.0; _live_cam_tr_hb.anchor_bottom = 0.0
	_live_cam_bar.add_child(_live_cam_tr_hb)

	_live_cam_angle_btn = TacticalHUDWidgets.make_naval_btn("Đổi Góc Cam", Vector2(96, 40), _style_btn, _style_pressed, Color(0.94, 0.99, 1.0), "eye", Color(0.56, 0.95, 1.0), 11)
	_live_cam_angle_btn.clip_text = true
	_live_cam_angle_btn.pressed.connect(_on_cycle_obs_cam_angle)
	_live_cam_tr_hb.add_child(_live_cam_angle_btn)

	_live_cam_return_btn = TacticalHUDWidgets.make_naval_btn("[Quay Lại Phòng CIC]", Vector2(128, 40), _style_danger, _style_pressed, Color(1.0, 0.94, 0.92), "door", Color(1.0, 0.82, 0.76), 12)
	_live_cam_return_btn.clip_text = true
	_live_cam_return_btn.pressed.connect(exit_cic_live_cam)
	_live_cam_tr_hb.add_child(_live_cam_return_btn)

	# Bottom-Center Quick-Fire Dock while watching Layer-1 Deck Cam (responsive width <= safe_w!)
	_live_cam_bot_hb = HBoxContainer.new()
	_live_cam_bot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_live_cam_bot_hb.add_theme_constant_override("separation", 5)
	_live_cam_bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_bot_hb.anchor_left = 0.5; _live_cam_bot_hb.anchor_top = 1.0
	_live_cam_bot_hb.anchor_right = 0.5; _live_cam_bot_hb.anchor_bottom = 1.0
	_live_cam_bar.add_child(_live_cam_bot_hb)

	var qspecs: Array[Array] = [
		["oniks", "Oniks", _style_orange],
		["kalibr", "Kalibr", _style_gold],
		["9m96e2", "9M96E2", _style_btn],
		["9m96d", "9M96D", _style_btn],
		["130mm", "130mm", _style_btn],
		["torp", "Paket-NK", _style_btn],
	]
	for qs: Array in qspecs:
		var wid: String = str(qs[0])
		var qb := TacticalHUDWidgets.make_naval_btn(str(qs[1]), Vector2(54, 40), qs[2] as StyleBox, _style_pressed, Color(0.96, 0.99, 1.0), "", Color.WHITE, 11)
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.clip_text = true
		qb.pressed.connect(_on_cic_weapon_pressed.bind(wid))
		_live_cam_bot_hb.add_child(qb)
		_live_cam_quick_btns[wid] = qb

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_refresh_fire_ui_layout):
		vp.size_changed.connect(_refresh_fire_ui_layout)
	if _game_state != null and _game_state.has_signal("settings_changed") and not _game_state.settings_changed.is_connected(_refresh_fire_ui_layout):
		_game_state.settings_changed.connect(_refresh_fire_ui_layout)
	_refresh_fire_ui_layout()


func _refresh_fire_ui_layout() -> void:
	if _fire_safe_root == null or _panel_card == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vs := vp.get_visible_rect().size
	if vs.x < 10.0 or vs.y < 10.0:
		return
	var pad := 6.0 if vs.y < 360.0 else 10.0
	TacticalHUDWidgets.apply_ios_safe_area(_fire_safe_root, vp, pad)
	var safe_w := maxf(320.0, vs.x - _fire_safe_root.offset_left + _fire_safe_root.offset_right)
	var safe_h := maxf(220.0, vs.y - _fire_safe_root.offset_top + _fire_safe_root.offset_bottom)
	var is_compact := (safe_w < 700.0)
	var is_ultra_short := (safe_h < 335.0)

	# 1. Centered Responsive CIC Fire Control Card (strictly fits iPhone 1.30x safe-area!)
	var card_w := clampf(safe_w * (0.96 if is_compact else 0.88), minf(safe_w - 6.0, 316.0), 620.0)
	var card_h := clampf(safe_h * (0.94 if is_ultra_short else 0.86), minf(safe_h - 6.0, 214.0), 296.0)
	_panel_card.anchor_left = 0.5; _panel_card.anchor_top = 0.5
	_panel_card.anchor_right = 0.5; _panel_card.anchor_bottom = 0.5
	_panel_card.offset_left = -card_w * 0.5
	_panel_card.offset_right = card_w * 0.5
	_panel_card.offset_top = -card_h * 0.5
	_panel_card.offset_bottom = card_h * 0.5

	var inner_w := maxf(280.0, card_w - 28.0)
	var w_btn_h := 36.0 if is_ultra_short else 44.0
	var w_fs := 10 if is_compact else 11
	var w1 := maxf(62.0, floorf((inner_w - 18.0) / 4.0))
	var w2 := maxf(84.0, floorf((inner_w - 12.0) / 3.0))
	for wid: String in ["oniks", "kalibr", "9m96e2", "9m96d"]:
		if _weapon_buttons.has(wid):
			var b: Button = _weapon_buttons[wid] as Button
			if b != null:
				b.custom_minimum_size = Vector2(w1, w_btn_h)
				b.add_theme_font_size_override("font_size", w_fs)
	for wid: String in ["130mm", "ciws", "torp"]:
		if _weapon_buttons.has(wid):
			var b: Button = _weapon_buttons[wid] as Button
			if b != null:
				b.custom_minimum_size = Vector2(w2, w_btn_h)
				b.add_theme_font_size_override("font_size", w_fs)
	if _panel_title_lbl != null:
		_panel_title_lbl.add_theme_font_size_override("font_size", 12 if is_compact else 14)
	if _panel_lbl_sub != null:
		_panel_lbl_sub.add_theme_font_size_override("font_size", 10 if is_compact else 11)
	if _panel_lbl_status != null:
		_panel_lbl_status.add_theme_font_size_override("font_size", 10 if is_compact else 11)
	if _panel_close_btn != null:
		_panel_close_btn.custom_minimum_size = Vector2(62.0 if is_compact else 72.0, 34.0 if is_ultra_short else 40.0)
		_panel_close_btn.add_theme_font_size_override("font_size", 11 if is_compact else 12)
	if _btn_watch_deck != null and _btn_live_cam_toggle != null:
		var watch_w := clampf(inner_w * 0.40, 118.0, 184.0)
		var tog_w := maxf(136.0, inner_w - watch_w - 8.0)
		var cam_h := 36.0 if is_ultra_short else 42.0
		_btn_live_cam_toggle.custom_minimum_size = Vector2(tog_w, cam_h)
		_btn_watch_deck.custom_minimum_size = Vector2(watch_w, cam_h)
		_btn_live_cam_toggle.add_theme_font_size_override("font_size", w_fs)
		_btn_watch_deck.add_theme_font_size_override("font_size", w_fs)

	# 2. Layer-1 Live Cam Bar (mathematically 0px overlap between Top-Left Badge & Top-Right Buttons, 0px overflow on Bottom Dock!)
	var bar_h := 38.0 if is_ultra_short else 44.0
	var top_sep := 4 if is_compact else 6
	var angle_w := 90.0 if is_compact else 116.0
	var ret_w := 120.0 if is_compact else 174.0
	var tr_w := angle_w + ret_w + float(top_sep) + 2.0
	if _live_cam_tr_hb != null:
		_live_cam_tr_hb.add_theme_constant_override("separation", top_sep)
		_live_cam_tr_hb.offset_left = -tr_w
		_live_cam_tr_hb.offset_top = 0.0
		_live_cam_tr_hb.offset_right = 0.0
		_live_cam_tr_hb.offset_bottom = bar_h + 2.0
	if _live_cam_angle_btn != null:
		_live_cam_angle_btn.text = "Góc Cam" if is_compact else "Đổi Góc Cam"
		_live_cam_angle_btn.custom_minimum_size = Vector2(angle_w, bar_h)
		_live_cam_angle_btn.add_theme_font_size_override("font_size", 10 if is_compact else 11)
	if _live_cam_return_btn != null:
		_live_cam_return_btn.text = "Về Phòng CIC" if is_compact else "[Quay Lại Phòng CIC]"
		_live_cam_return_btn.custom_minimum_size = Vector2(ret_w, bar_h)
		_live_cam_return_btn.add_theme_font_size_override("font_size", 10 if is_compact else 12)
	if _live_cam_top_badge != null:
		var badge_w := clampf(safe_w - tr_w - 10.0, 128.0, 340.0)
		_live_cam_top_badge.offset_left = 0.0
		_live_cam_top_badge.offset_top = 0.0
		_live_cam_top_badge.offset_right = badge_w
		_live_cam_top_badge.offset_bottom = bar_h
	if _live_cam_badge_lbl != null:
		_live_cam_badge_lbl.add_theme_font_size_override("font_size", 10 if is_compact else 12)

	if _live_cam_bot_hb != null:
		var bot_sep := 4 if is_compact else 5
		var bot_w := clampf(safe_w - 8.0, 280.0, 580.0)
		var qb_w := maxf(42.0, floorf((bot_w - float(bot_sep * 5)) / 6.0))
		var qb_h := 36.0 if is_ultra_short else 42.0
		_live_cam_bot_hb.add_theme_constant_override("separation", bot_sep)
		_live_cam_bot_hb.offset_left = -bot_w * 0.5
		_live_cam_bot_hb.offset_right = bot_w * 0.5
		_live_cam_bot_hb.offset_top = -(qb_h + 4.0)
		_live_cam_bot_hb.offset_bottom = 0.0
		for k: String in _live_cam_quick_btns.keys():
			var qb: Button = _live_cam_quick_btns[k] as Button
			if qb != null:
				qb.custom_minimum_size = Vector2(qb_w, qb_h)
				qb.add_theme_font_size_override("font_size", 10 if is_compact else 11)


func _open_fire_panel() -> void:
	_refresh_world_refs()
	_sync_ship_telemetry()
	_fire_panel_open = true
	_last_btn_ammo_key = ""
	if _fire_ctrl_layer != null:
		_fire_ctrl_layer.visible = true
	if _panel_backdrop != null:
		_panel_backdrop.visible = true
	if _panel_card != null:
		_panel_card.visible = true
	if _live_cam_bar != null:
		_live_cam_bar.visible = false
	if _game_state != null:
		if _game_state.has_method("push_modal"):
			_game_state.call("push_modal", "hq179_int_fire")
		else:
			_game_state.set("modal_open", true)
			if _game_state.has_method("release_mouse_capture"):
				_game_state.call("release_mouse_capture")
	_refresh_fire_ui_layout()
	_sync_fire_panel_readout()


func _close_fire_panel() -> void:
	if _cic_live_cam_active:
		exit_cic_live_cam()
		return
	_fire_panel_open = false
	if _fire_ctrl_layer != null:
		_fire_ctrl_layer.visible = false
	if _panel_backdrop != null:
		_panel_backdrop.visible = false
	if _panel_card != null:
		_panel_card.visible = false
	if _game_state != null:
		if _game_state.has_method("pop_modal"):
			_game_state.call("pop_modal", "hq179_int_fire")
		else:
			_game_state.set("modal_open", false)


func _on_toggle_live_cam_pref() -> void:
	_cic_live_cam_enabled = not _cic_live_cam_enabled
	if _btn_live_cam_toggle != null:
		_btn_live_cam_toggle.text = "Live Cam Ống Phóng & Bám Đuôi: BẬT" if _cic_live_cam_enabled else "Live Cam Ống Phóng & Bám Đuôi: TẮT"
		var st: StyleBox = _style_active if _cic_live_cam_enabled else _style_btn
		_btn_live_cam_toggle.add_theme_stylebox_override("normal", st)
		_btn_live_cam_toggle.add_theme_stylebox_override("hover", st)


func _on_cycle_obs_cam_angle() -> void:
	_obs_cam_angle = (_obs_cam_angle + 1) % 2
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("cancel_ship_missile_cam"):
		_missile_sim_ref.call("cancel_ship_missile_cam")
	if _obs_cam != null and is_instance_valid(_obs_cam):
		_position_obs_cam()
		_obs_cam.make_current()


func _enter_cic_live_cam(angle_idx: int = 0, preserve_ship_chase: bool = false) -> void:
	_refresh_world_refs()
	_obs_cam_angle = clampi(angle_idx, 0, 1)
	var already_live := _cic_live_cam_active
	_cic_live_cam_active = true
	_fire_panel_open = false

	set_live_feed_paused(true)
	if _fire_ctrl_layer != null:
		_fire_ctrl_layer.visible = true
	if _panel_backdrop != null:
		_panel_backdrop.visible = false
	if _panel_card != null:
		_panel_card.visible = false
	if _live_cam_bar != null:
		_live_cam_bar.visible = true
	_refresh_fire_ui_layout()

	if _game_state != null:
		if _game_state.has_method("pop_modal"):
			_game_state.call("pop_modal", "hq179_int_fire")
		else:
			_game_state.set("modal_open", false)
		if _game_state.has_method("release_mouse_capture"):
			_game_state.call("release_mouse_capture")

	if not already_live:
		if _player_ref != null and is_instance_valid(_player_ref):
			_player_ref.set("suppress_weather_hotkey_g", true)
			if _player_ref.has_method("set_player_active"):
				_player_ref.call("set_player_active", false)
		if _hud_ref != null and is_instance_valid(_hud_ref):
			var prev_m: Variant = _hud_ref.get("_hud_mode")
			_saved_hud_mode = str(prev_m) if prev_m != null and not str(prev_m).is_empty() else "foot"
			if _hud_ref.has_method("set_interact_prompt"):
				_hud_ref.call("set_interact_prompt", "", false)
			if _hud_ref.has_method("set_hud_mode"):
				_hud_ref.call("set_hud_mode", "uav")

		# Switch to Layer 1 real ocean/sky/ship & restore outdoor AudioManager ambience!
		var im := get_node_or_null("/root/InteriorManager")
		if im != null and im.has_method("set_external_uav_pilot_view"):
			im.call("set_external_uav_pilot_view", true)

		if preserve_ship_chase and _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("activate_latest_ship_chase_cam"):
			_missile_sim_ref.call("activate_latest_ship_chase_cam")

	_position_obs_cam()
	var chase_live := false
	if preserve_ship_chase and _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("is_ship_missile_cam_active"):
		chase_live = bool(_missile_sim_ref.call("is_ship_missile_cam_active"))
	_was_ship_chase_active = chase_live
	if not chase_live and _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.cull_mask = 1
		_obs_cam.far = OBS_CAM_FAR
		_obs_cam.make_current()
	_sync_fire_panel_readout()


func _position_obs_cam() -> void:
	if _obs_cam == null or not is_instance_valid(_obs_cam):
		return
	var ship_xf := _get_hq179_world_xf()
	var c_pos: Vector3
	var c_tgt: Vector3
	if _obs_cam_angle == 1:
		# Port midship view over Paket-NK 324mm torpedo bay & surface wake
		c_pos = ship_xf * Vector3(-23.0, 10.5, 16.0)
		c_tgt = ship_xf * Vector3(-7.5, 2.2, 25.5)
	else:
		# Starboard-quarter overlook of Bow 130mm gun & all 48 UKSK/Redut VLS hatches
		c_pos = ship_xf * Vector3(15.5, 16.2, -3.0)
		c_tgt = ship_xf * Vector3(0.0, 6.2, -30.0)
	if OceanPhysics != null:
		var wy := OceanPhysics.sample_wave_height(c_pos.x, c_pos.z)
		c_pos.y = maxf(c_pos.y, wy + 3.4)
	if c_pos.distance_squared_to(c_tgt) > 0.1:
		_obs_cam.global_transform = Transform3D(Basis.IDENTITY, c_pos).looking_at(c_tgt, Vector3.UP)


func _step_cic_live_observation(_dt: float) -> void:
	_position_obs_cam()
	var chase_now := false
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("is_ship_missile_cam_active"):
		chase_now = bool(_missile_sim_ref.call("is_ship_missile_cam_active"))
	if _was_ship_chase_active and not chase_now:
		# Missile chase cam finished impact linger -> ensure our Layer-1 Deck Cam stays cleanly active!
		if _obs_cam != null and is_instance_valid(_obs_cam):
			_obs_cam.make_current()
	_was_ship_chase_active = chase_now
	if _live_cam_badge_lbl != null:
		if chase_now:
			_live_cam_badge_lbl.text = "LIVE CAM BÁM ĐUÔI TÊN LỬA VLS HQ-179 · ESC ĐỂ VỀ CIC"
		elif _obs_cam_angle == 1:
			_live_cam_badge_lbl.text = "LIVE CAM KHOANG NGƯ LÔI PAKET-NK · LAYER 1 TRỰC TIẾP"
		else:
			_live_cam_badge_lbl.text = "LIVE CAM BOONG MŨI & 48 ỐNG VLS HQ-179 · LAYER 1"


func _on_cic_weapon_pressed(weapon_id: String) -> void:
	_refresh_world_refs()
	if _hq179_ref == null or not is_instance_valid(_hq179_ref):
		if _panel_lbl_status != null:
			_panel_lbl_status.text = "[CIC] Không tìm thấy kết nối hỏa lực Kỳ Hạm HQ-179."
		return

	var want_live_cam := _cic_live_cam_enabled or _cic_live_cam_active
	var pass_chase_cam := want_live_cam and _cic_live_cam_active
	var is_vls := weapon_id in ["oniks", "kalibr", "9m96e2", "9m96d"]

	# Fire weapon FIRST, and ONLY enter Layer-1 CIC Live Cam AFTER fired == true!
	var fired := false
	match weapon_id:
		"oniks":
			if _hq179_ref.has_method("fire_uksk_oniks"):
				fired = bool(_hq179_ref.call("fire_uksk_oniks", Vector3.INF, pass_chase_cam))
		"kalibr":
			if _hq179_ref.has_method("fire_uksk_kalibr"):
				fired = bool(_hq179_ref.call("fire_uksk_kalibr", Vector3.INF, pass_chase_cam))
		"9m96e2":
			if _hq179_ref.has_method("fire_redut_sam"):
				fired = bool(_hq179_ref.call("fire_redut_sam", "9m96e2", "", Vector3.INF, pass_chase_cam))
		"9m96d":
			if _hq179_ref.has_method("fire_redut_sam"):
				fired = bool(_hq179_ref.call("fire_redut_sam", "9m96d", "", Vector3.INF, pass_chase_cam))
		"130mm":
			if _hq179_ref.has_method("fire_130mm_gun"):
				fired = bool(_hq179_ref.call("fire_130mm_gun", Vector3.INF))
		"ciws":
			if _hq179_ref.has_method("fire_palash_ciws"):
				fired = bool(_hq179_ref.call("fire_palash_ciws", Vector3.INF))
		"torp":
			if _hq179_ref.has_method("fire_paket_torpedo"):
				fired = bool(_hq179_ref.call("fire_paket_torpedo", "auto"))

	if fired and want_live_cam:
		var ang := 1 if weapon_id == "torp" else 0
		_enter_cic_live_cam(ang, is_vls)

	_sync_ship_telemetry()
	_sync_vls_board()
	_sync_fire_panel_readout()
	if _panel_lbl_status != null:
		if fired:
			_panel_lbl_status.text = "[CIC HQ-179] Đã phát lệnh khai hỏa %s thành công! Quan sát trực tiếp qua màn hình Boong VLS." % weapon_id.to_upper()
		elif is_vls:
			_panel_lbl_status.text = "[CIC HQ-179] %s đang hồi nạp hoặc hết đạn — kiểm tra bảng trạng thái 48 VLS (Khoang 2)." % weapon_id.to_upper()
		else:
			_panel_lbl_status.text = "[CIC HQ-179] %s đang hồi nạp hoặc hết cơ số đạn." % weapon_id.to_upper()


func _sync_fire_panel_readout() -> void:
	if _panel_lbl_sub != null:
		var vls_tot := _cached_ammo_oniks + _cached_ammo_kalibr + _cached_ammo_9m96e2 + _cached_ammo_9m96d
		_panel_lbl_sub.text = "%.1f KM/H · HDG %03.0f° · UKC %.1fm · VLS %d/48 · C4ISR %d AIR / %d SEA" % [
			_cached_speed_kmh, _cached_heading_deg, _cached_ukc_m, vls_tot, _cached_air_tracks, _cached_sea_tracks
		]

	var akey := "%d_%d_%d_%d_%d_%d_%d" % [
		_cached_ammo_oniks, _cached_ammo_kalibr, _cached_ammo_9m96e2,
		_cached_ammo_9m96d, _cached_ammo_130mm, _cached_ammo_ciws, _cached_ammo_torp
	]
	if akey == _last_btn_ammo_key:
		return
	_last_btn_ammo_key = akey

	var labels_full: Dictionary = {
		"oniks": "Oniks (%d/%d)" % [_cached_ammo_oniks, MAX_ONIKS],
		"kalibr": "Kalibr (%d/%d)" % [_cached_ammo_kalibr, MAX_KALIBR],
		"9m96e2": "9M96E2 (%d/%d)" % [_cached_ammo_9m96e2, MAX_9M96E2],
		"9m96d": "9M96D (%d/%d)" % [_cached_ammo_9m96d, MAX_9M96D],
		"130mm": "Pháo 130mm (%d/%d)" % [_cached_ammo_130mm, MAX_130MM],
		"ciws": "Palash CIWS (%d/%d)" % [_cached_ammo_ciws, MAX_CIWS],
		"torp": "Paket-NK (%d/%d)" % [_cached_ammo_torp, MAX_TORP],
	}
	var labels_short: Dictionary = {
		"oniks": "Oniks %d" % _cached_ammo_oniks,
		"kalibr": "Kalibr %d" % _cached_ammo_kalibr,
		"9m96e2": "E2 %d" % _cached_ammo_9m96e2,
		"9m96d": "9M96D %d" % _cached_ammo_9m96d,
		"130mm": "130mm %d" % _cached_ammo_130mm,
		"torp": "Ngư lôi %d" % _cached_ammo_torp,
	}
	for k: String in labels_full.keys():
		if _weapon_buttons.has(k):
			var b: Button = _weapon_buttons[k] as Button
			if b != null:
				b.text = str(labels_full[k])
	for k: String in labels_short.keys():
		if _live_cam_quick_btns.has(k):
			var qb: Button = _live_cam_quick_btns[k] as Button
			if qb != null:
				qb.text = str(labels_short[k])


func _force_cleanup_cic_ui_on_exit() -> void:
	var was_live := _cic_live_cam_active
	_cic_live_cam_active = false
	_fire_panel_open = false
	_was_ship_chase_active = false
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("cancel_ship_missile_cam"):
		_missile_sim_ref.call("cancel_ship_missile_cam")
	if _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.current = false
	if _fire_ctrl_layer != null and is_instance_valid(_fire_ctrl_layer):
		_fire_ctrl_layer.visible = false
	if _panel_backdrop != null and is_instance_valid(_panel_backdrop):
		_panel_backdrop.visible = false
	if _panel_card != null and is_instance_valid(_panel_card):
		_panel_card.visible = false
	if _live_cam_bar != null and is_instance_valid(_live_cam_bar):
		_live_cam_bar.visible = false
	if _game_state != null:
		if _game_state.has_method("pop_modal"):
			_game_state.call("pop_modal", "hq179_int_fire")
		else:
			_game_state.set("modal_open", false)
	if was_live:
		var im := get_node_or_null("/root/InteriorManager")
		if im == null and InteriorManager != null:
			im = InteriorManager
		if im != null and im.has_method("set_external_uav_pilot_view"):
			im.call("set_external_uav_pilot_view", false)
		if _player_ref != null and is_instance_valid(_player_ref):
			_player_ref.set("suppress_weather_hotkey_g", false)
			if _player_ref.has_method("set_player_active"):
				_player_ref.call("set_player_active", true)
		if _hud_ref != null and is_instance_valid(_hud_ref):
			if _hud_ref.has_method("set_hud_mode"):
				_hud_ref.call("set_hud_mode", _saved_hud_mode if not _saved_hud_mode.is_empty() else "foot")
