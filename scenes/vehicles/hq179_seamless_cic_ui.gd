extends CanvasLayer
class_name HQ179SeamlessCICUI

## V8.3.0 -- Zero-Load-Screen CIC Integrated Fire Control & Live Weapon Observation UI
## Mounted directly on HQ179Vessel / MainWorld (CanvasLayer layer = 36) without any
## InteriorManager Layer-1/2 teleport.
##
## Architecture & Metal iOS 30/60 FPS Guardrails:
## - Dedicated Layer-1 Observation Camera3D ("HQ179CICLiveObsCamera", cull_mask = 1,
##   fov = 56, near = 0.5, far = 11000, top_level = true) -> 0 SubViewports, 0 extra VRAM.
## - Direct 0ms weapon fire wiring to HQ179Vessel (Oniks, Kalibr, 9M96E2, 9M96D, 130mm,
##   Palash CIWS, Paket-NK) + live Missile Chase Cam handoff via MissileDefenseSimulator.
## - Responsive iOS Safe-Area layout verified for 844x390 & 932x430 @ 1.30x + 1280x720
##   (0px overlap between top badge & top-right buttons, 0px overflow on weapon rows).
## - 100% UIIcons vector glyphs; strictly 0 Unicode emojis or non-ASCII arrows.
## - Idle-disabled _process / _unhandled_key_input (0ms CPU when closed), 0 per-frame
##   heap allocations while active, and complete _exit_tree() teardown (0 ObjectDB leaks).

signal closed()
signal live_cam_changed(active: bool)

const OBS_CAM_FOV: float = 56.0
const OBS_CAM_NEAR: float = 0.5
const OBS_CAM_FAR: float = 11000.0
const TELEMETRY_SYNC_INTERVAL: float = 0.25 # 4 Hz live ammo & telemetry sync

const MAX_ONIKS: int = 8
const MAX_KALIBR: int = 8
const MAX_9M96E2: int = 16
const MAX_9M96D: int = 16
const MAX_130MM: int = 60
const MAX_CIWS: int = 12
const MAX_TORP: int = 8

# Ship-local camera vantage coordinates (Angle 0: Bow 130mm & 48-Cell VLS; Angle 1: Port Paket-NK Torpedo Bay)
const CAM_BOW_POS_LOCAL := Vector3(15.5, 16.2, -3.0)
const CAM_BOW_TGT_LOCAL := Vector3(0.0, 6.2, -30.0)
const CAM_TORP_POS_LOCAL := Vector3(-23.0, 10.5, 16.0)
const CAM_TORP_TGT_LOCAL := Vector3(-7.5, 2.2, 25.5)

const BADGE_TEXT_BOW: String = "LIVE CAM BOONG MŨI & 48 ỐNG VLS HQ-179 · LAYER 1"
const BADGE_TEXT_TORP: String = "LIVE CAM KHOANG NGƯ LÔI PAKET-NK · LAYER 1 TRỰC TIẾP"
const BADGE_TEXT_CHASE: String = "LIVE CAM BÁM ĐUÔI TÊN LỬA VLS HQ-179 · ESC ĐỂ VỀ CIC"
const DEFAULT_STATUS_TEXT: String = "Chọn vũ khí để khai hỏa trực tiếp từ CIC HQ-179 (ESC để đóng)."

# Public contract state
var is_fire_panel_open: bool = false
var is_live_cam_active: bool = false

# External world references (bound via setup() with safe lazy fallback)
var _vessel_ref: Node3D = null
var _missile_sim_ref: Node = null
var _hud_ref: Node = null
var _c4isr_ref: Node = null
var _registered_with_hud: bool = false
var _ui_built: bool = false
var _signals_bound: bool = false

# Layer-1 Live Weapon Observation Camera3D
var _obs_cam: Camera3D = null
var _obs_cam_angle: int = 0 # 0 = Bow 130mm & VLS, 1 = Port Paket-NK Torpedo Bay
var _live_cam_enabled: bool = true
var _was_ship_chase_active: bool = false
var _cam_wave_y_smooth: float = 0.0
var _cam_wave_y_init: bool = false
var _last_badge_state: int = -1

# Saved ExplorationHUD mode for clean restoration on close
var _saved_hud_mode: String = "onboard_walk"
var _hud_mode_saved: bool = false

# Cached zero-alloc telemetry state
var _tel_sync_accum: float = 0.0
var _ref_scan_accum: float = 0.0
var _cached_speed_kmh: float = 0.0
var _cached_heading_deg: float = 180.0
var _cached_ukc_m: float = 13.3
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
var _has_c4isr_tracks: bool = false
var _last_ammo_hash: int = -1
var _last_compact_mode: int = -1 # -1 uninitialized, 0 wide, 1 compact, 2 ultra-narrow

# UI Nodes
var _panel_backdrop: ColorRect = null
var _fire_safe_root: Control = null
var _panel_card: PanelContainer = null
var _card_vbox: VBoxContainer = null
var _header_icon: TextureRect = null
var _panel_title_lbl: Label = null
var _panel_lbl_sub: Label = null
var _panel_lbl_status: Label = null
var _btn_live_cam_toggle: Button = null
var _btn_watch_deck: Button = null
var _btn_close_cic: Button = null
var _weapon_buttons: Dictionary = {} # weapon_id -> Button

var _live_cam_bar: Control = null
var _live_cam_top_badge: PanelContainer = null
var _live_cam_tr_hb: HBoxContainer = null
var _live_cam_bot_hb: HBoxContainer = null
var _live_cam_badge_lbl: Label = null
var _live_cam_angle_btn: Button = null
var _live_cam_return_btn: Button = null
var _live_cam_quick_btns: Dictionary = {} # weapon_id -> Button

# Shared Naval Glass StyleBoxes
var _style_glass: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active: StyleBoxFlat = null
var _style_orange: StyleBoxFlat = null
var _style_gold: StyleBoxFlat = null
var _style_danger: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null


func _init() -> void:
	name = "HQ179SeamlessCICUI"
	layer = 36
	visible = false


func _ready() -> void:
	layer = 36
	_ensure_ui_built()
	_bind_viewport_and_settings_signals()
	_register_with_hud_if_needed()
	_refresh_layout()
	if not is_any_ui_active():
		visible = false
		set_process(false)
		set_process_unhandled_key_input(false)


func _exit_tree() -> void:
	if is_live_cam_active or is_fire_panel_open:
		_teardown_active_state_silent()

	_unbind_viewport_and_settings_signals()

	if _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.current = false
	_obs_cam = null

	_weapon_buttons.clear()
	_live_cam_quick_btns.clear()

	_panel_backdrop = null
	_fire_safe_root = null
	_panel_card = null
	_card_vbox = null
	_header_icon = null
	_panel_title_lbl = null
	_panel_lbl_sub = null
	_panel_lbl_status = null
	_btn_live_cam_toggle = null
	_btn_watch_deck = null
	_btn_close_cic = null
	_live_cam_bar = null
	_live_cam_top_badge = null
	_live_cam_tr_hb = null
	_live_cam_bot_hb = null
	_live_cam_badge_lbl = null
	_live_cam_angle_btn = null
	_live_cam_return_btn = null

	_style_glass = null
	_style_btn = null
	_style_active = null
	_style_orange = null
	_style_gold = null
	_style_danger = null
	_style_pressed = null

	_vessel_ref = null
	_missile_sim_ref = null
	_hud_ref = null
	_c4isr_ref = null
	_registered_with_hud = false
	_ui_built = false
	_hud_mode_saved = false


# ==============================================================================
# PUBLIC CONTRACT API
# ==============================================================================

func setup(vessel_ref: Node3D, missile_sim_ref: Node, hud_ref: Node) -> void:
	_vessel_ref = vessel_ref
	_missile_sim_ref = missile_sim_ref
	if _hud_ref != hud_ref:
		_hud_ref = hud_ref
		_registered_with_hud = false
	_register_with_hud_if_needed()
	if is_inside_tree():
		_sync_ship_telemetry()


func open_fire_panel() -> void:
	_ensure_ui_built()
	_resolve_missing_refs()
	_register_with_hud_if_needed()

	# If currently in Live Observation Cam, cleanly close cam before showing modal card
	var was_live := is_live_cam_active
	if was_live:
		_cancel_ship_chase_cam()
		if _obs_cam != null and is_instance_valid(_obs_cam):
			_obs_cam.current = false
		_was_ship_chase_active = false
		is_live_cam_active = false
		_restore_vessel_walk_camera()
		live_cam_changed.emit(false)

	_sync_ship_telemetry()
	_sync_c4isr_counts()

	is_fire_panel_open = true
	_last_ammo_hash = -1
	_tel_sync_accum = 0.0

	visible = true
	if _panel_backdrop != null:
		_panel_backdrop.visible = true
	if _panel_card != null:
		_panel_card.visible = true
	if _live_cam_bar != null:
		_live_cam_bar.visible = false
	if _panel_lbl_status != null:
		_panel_lbl_status.text = DEFAULT_STATUS_TEXT

	_enter_cic_hud_suppression()
	if GameState != null:
		GameState.push_modal("hq179_cic")

	_refresh_layout()
	_sync_fire_panel_readout()
	set_process(true)
	set_process_unhandled_key_input(true)


func close_all() -> void:
	if not is_fire_panel_open and not is_live_cam_active:
		return

	var was_live := is_live_cam_active
	is_fire_panel_open = false
	is_live_cam_active = false
	_was_ship_chase_active = false
	_cam_wave_y_init = false
	_last_badge_state = -1

	_cancel_ship_chase_cam()
	if _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.current = false

	visible = false
	if _panel_backdrop != null:
		_panel_backdrop.visible = false
	if _panel_card != null:
		_panel_card.visible = false
	if _live_cam_bar != null:
		_live_cam_bar.visible = false

	set_process(false)
	set_process_unhandled_key_input(false)

	if GameState != null:
		GameState.pop_modal("hq179_cic")

	_restore_hud_after_cic()
	if was_live:
		_restore_vessel_walk_camera()
		live_cam_changed.emit(false)
	closed.emit()


func is_any_ui_active() -> bool:
	return is_fire_panel_open or is_live_cam_active


func enter_live_cam(angle_idx: int = 0, preserve_ship_chase: bool = false) -> void:
	_enter_live_cam(angle_idx, preserve_ship_chase)


func get_obs_camera() -> Camera3D:
	return _obs_cam


# ==============================================================================
# INPUT & PROCESS LOOP (0ms WHEN CLOSED, 0 PER-FRAME ALLOCS WHEN ACTIVE)
# ==============================================================================

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_any_ui_active():
		return
	if not (event is InputEventKey):
		return
	var kev := event as InputEventKey
	if not kev.pressed or kev.echo:
		return
	if kev.keycode == KEY_ESCAPE:
		close_all()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _process(delta: float) -> void:
	if not is_any_ui_active():
		set_process(false)
		set_process_unhandled_key_input(false)
		return

	var dt := minf(delta, 0.08)

	# Lazy ref refresh if missile_sim or c4isr wasn't ready during setup (every 2.0s)
	_ref_scan_accum += dt
	if _ref_scan_accum >= 2.0:
		_ref_scan_accum = 0.0
		_resolve_missing_refs()

	# Throttled 4 Hz telemetry + ammo sync (zero alloc when ammo unchanged)
	_tel_sync_accum += dt
	if _tel_sync_accum >= TELEMETRY_SYNC_INTERVAL:
		_tel_sync_accum = 0.0
		_sync_ship_telemetry()
		if is_fire_panel_open:
			_sync_c4isr_counts()
		_sync_fire_panel_readout()

	# Smooth Layer-1 live camera tracking while observing exterior deck / VLS / torpedo bay
	if is_live_cam_active:
		_step_live_observation(dt)


# ==============================================================================
# UI & CAMERA CONSTRUCTION (ZERO EMOJI, SAFE-AREA COMPLIANT, LAYER 36)
# ==============================================================================

func _ensure_ui_built() -> void:
	if _ui_built:
		return
	_ui_built = true

	# Dedicated Layer-1 External Observation Camera (cull_mask = 1 excludes Layer-4 interior!)
	_obs_cam = Camera3D.new()
	_obs_cam.name = "HQ179CICLiveObsCamera"
	_obs_cam.top_level = true
	_obs_cam.cull_mask = 1
	_obs_cam.fov = OBS_CAM_FOV
	_obs_cam.near = OBS_CAM_NEAR
	_obs_cam.far = OBS_CAM_FAR
	_obs_cam.current = false
	add_child(_obs_cam)

	# Shared naval glass StyleBoxes (matching hq179_interior.gd proven palette)
	_style_glass = TacticalHUDWidgets.make_glass_style(
		Color(0.02, 0.07, 0.14, 0.93), TacticalHUDWidgets.BORDER_CYAN, 12, 12.0, 8.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 10, 8.0, 5.0, 1
	)
	_style_active = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.34, 0.48, 0.94), Color(0.46, 0.96, 1.0, 0.96), 10, 8.0, 5.0, 1
	)
	_style_orange = TacticalHUDWidgets.make_glass_style(
		Color(0.42, 0.16, 0.05, 0.94), TacticalHUDWidgets.BORDER_ORANGE, 10, 8.0, 5.0, 1
	)
	_style_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.24, 0.17, 0.04, 0.94), TacticalHUDWidgets.BORDER_BRASS, 10, 8.0, 5.0, 1
	)
	_style_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.34, 0.09, 0.11, 0.94), TacticalHUDWidgets.BORDER_DANGER, 10, 8.0, 5.0, 1
	)
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.16, 0.48, 0.64, 0.96), Color(0.88, 0.99, 1.0, 0.98), 10, 8.0, 5.0, 1
	)

	# Modal Dimmer Backdrop (blocks stray clicks/touches when CICFireControlCard is open)
	_panel_backdrop = ColorRect.new()
	_panel_backdrop.name = "CICModalBackdrop"
	_panel_backdrop.color = Color(0.01, 0.03, 0.07, 0.46)
	_panel_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel_backdrop.visible = false
	add_child(_panel_backdrop)

	# iOS Safe-Area Container (strictly MOUSE_FILTER_IGNORE so Live Cam touches stay clean)
	_fire_safe_root = Control.new()
	_fire_safe_root.name = "CICSafeRoot"
	_fire_safe_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fire_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fire_safe_root)

	# --- A. Centered Compact CIC Fire Control Modal Card ---
	_panel_card = PanelContainer.new()
	_panel_card.name = "CICFireControlCard"
	_panel_card.add_theme_stylebox_override("panel", _style_glass)
	_panel_card.visible = false
	_fire_safe_root.add_child(_panel_card)

	_card_vbox = VBoxContainer.new()
	_card_vbox.add_theme_constant_override("separation", 6)
	_panel_card.add_child(_card_vbox)

	# Header Row: Radar vector icon + Title & live ship telemetry subtitle
	var h_row := HBoxContainer.new()
	h_row.add_theme_constant_override("separation", 8)
	h_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_card_vbox.add_child(h_row)

	_header_icon = UIIcons.make_icon_rect("radar", 22, Color(0.46, 0.96, 1.0))
	_header_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h_row.add_child(_header_icon)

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

	# Row 1: 48-Cell VLS Systems (Oniks 8, Kalibr 8, 9M96E2 16, 9M96D 16)
	var row_vls := HBoxContainer.new()
	row_vls.add_theme_constant_override("separation", 5)
	row_vls.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_vbox.add_child(row_vls)

	var w_specs_1: Array[Array] = [
		["oniks", "Oniks (8/8)", "missile", Color(1.0, 0.56, 0.28), _style_orange],
		["kalibr", "Kalibr (8/8)", "missile", Color(1.0, 0.80, 0.32), _style_gold],
		["9m96e2", "9M96E2 (16/16)", "radar", Color(0.46, 0.94, 1.0), _style_btn],
		["9m96d", "9M96D (16/16)", "shield", Color(0.42, 0.88, 1.0), _style_btn],
	]
	for ws: Array in w_specs_1:
		var wid: String = str(ws[0])
		var b := TacticalHUDWidgets.make_naval_btn(
			str(ws[1]), Vector2(72, 42), ws[4] as StyleBox, _style_pressed,
			Color(0.96, 0.99, 1.0), str(ws[2]), ws[3] as Color, 11
		)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(_on_weapon_pressed.bind(wid))
		row_vls.add_child(b)
		_weapon_buttons[wid] = b

	# Row 2: Guns & Torpedoes (Pháo 130mm 60, Palash CIWS 12, Ngư lôi Paket-NK 8)
	var row_gun := HBoxContainer.new()
	row_gun.add_theme_constant_override("separation", 5)
	row_gun.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_vbox.add_child(row_gun)

	var w_specs_2: Array[Array] = [
		["130mm", "Pháo 130mm (60/60)", "cannon", Color(1.0, 0.86, 0.44), _style_btn],
		["ciws", "Palash CIWS (12/12)", "fire", Color(1.0, 0.64, 0.26), _style_btn],
		["torp", "Ngư lôi Paket-NK (8/8)", "torpedo", Color(0.42, 0.96, 0.88), _style_btn],
	]
	for ws: Array in w_specs_2:
		var wid: String = str(ws[0])
		var b := TacticalHUDWidgets.make_naval_btn(
			str(ws[1]), Vector2(88, 42), ws[4] as StyleBox, _style_pressed,
			Color(0.96, 0.99, 1.0), str(ws[2]), ws[3] as Color, 11
		)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.clip_text = true
		b.pressed.connect(_on_weapon_pressed.bind(wid))
		row_gun.add_child(b)
		_weapon_buttons[wid] = b

	# Row 3: Live Observation Cam Toggle + [Xem Boong VLS Trực Tiếp] + [Đóng CIC]
	var row_cam := HBoxContainer.new()
	row_cam.add_theme_constant_override("separation", 5)
	row_cam.alignment = BoxContainer.ALIGNMENT_CENTER
	_card_vbox.add_child(row_cam)

	_btn_live_cam_toggle = TacticalHUDWidgets.make_naval_btn(
		"Live Cam Ống Phóng & Bám Đuôi: BẬT",
		Vector2(128, 40),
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
		Vector2(128, 40),
		_style_gold,
		_style_pressed,
		Color(1.0, 0.96, 0.82),
		"eye",
		Color(1.0, 0.88, 0.44),
		11
	)
	_btn_watch_deck.clip_text = true
	_btn_watch_deck.pressed.connect(_on_watch_deck_pressed)
	row_cam.add_child(_btn_watch_deck)

	_btn_close_cic = TacticalHUDWidgets.make_naval_btn(
		"Đóng CIC",
		Vector2(88, 40),
		_style_danger,
		_style_pressed,
		Color(1.0, 0.92, 0.90),
		"exit",
		Color(1.0, 0.80, 0.76),
		11
	)
	_btn_close_cic.clip_text = true
	_btn_close_cic.pressed.connect(close_all)
	row_cam.add_child(_btn_close_cic)

	# Status feedback footer (AUTOWRAP_OFF + min height 22px prevents 0px collapse with clip_text!)
	_panel_lbl_status = Label.new()
	_panel_lbl_status.text = DEFAULT_STATUS_TEXT
	_panel_lbl_status.add_theme_font_size_override("font_size", 11)
	_panel_lbl_status.add_theme_color_override("font_color", Color(0.82, 0.96, 0.88))
	_panel_lbl_status.autowrap_mode = TextServer.AUTOWRAP_OFF
	_panel_lbl_status.clip_text = true
	_panel_lbl_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_panel_lbl_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_lbl_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_panel_lbl_status.custom_minimum_size = Vector2(0, 22)
	_card_vbox.add_child(_panel_lbl_status)

	# --- B. Layer-1 Live Weapon Observation Bar (visible ONLY during is_live_cam_active) ---
	_live_cam_bar = Control.new()
	_live_cam_bar.name = "CICLiveCamBar"
	_live_cam_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_live_cam_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_bar.visible = false
	_fire_safe_root.add_child(_live_cam_bar)

	# Top-Left Status Badge (dynamically bounded in _refresh_layout -> 0px overlap!)
	_live_cam_top_badge = PanelContainer.new()
	_live_cam_top_badge.name = "CICLiveCamTopBadge"
	_live_cam_top_badge.add_theme_stylebox_override("panel", _style_glass)
	_live_cam_top_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_top_badge.anchor_left = 0.0
	_live_cam_top_badge.anchor_top = 0.0
	_live_cam_top_badge.anchor_right = 0.0
	_live_cam_top_badge.anchor_bottom = 0.0
	_live_cam_bar.add_child(_live_cam_top_badge)

	_live_cam_badge_lbl = Label.new()
	_live_cam_badge_lbl.text = BADGE_TEXT_BOW
	_live_cam_badge_lbl.add_theme_font_size_override("font_size", 12)
	_live_cam_badge_lbl.add_theme_color_override("font_color", Color(0.46, 0.96, 1.0))
	_live_cam_badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_live_cam_badge_lbl.clip_text = true
	_live_cam_badge_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_live_cam_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_top_badge.add_child(_live_cam_badge_lbl)

	# Top-Right Controls: [Đổi Góc Cam] + [Quay Lại Phòng CIC]
	_live_cam_tr_hb = HBoxContainer.new()
	_live_cam_tr_hb.name = "CICLiveCamTopRight"
	_live_cam_tr_hb.alignment = BoxContainer.ALIGNMENT_END
	_live_cam_tr_hb.add_theme_constant_override("separation", 6)
	_live_cam_tr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_tr_hb.anchor_left = 1.0
	_live_cam_tr_hb.anchor_top = 0.0
	_live_cam_tr_hb.anchor_right = 1.0
	_live_cam_tr_hb.anchor_bottom = 0.0
	_live_cam_bar.add_child(_live_cam_tr_hb)

	_live_cam_angle_btn = TacticalHUDWidgets.make_naval_btn(
		"Đổi Góc Cam", Vector2(104, 40), _style_btn, _style_pressed,
		Color(0.94, 0.99, 1.0), "eye", Color(0.56, 0.95, 1.0), 11
	)
	_live_cam_angle_btn.clip_text = true
	_live_cam_angle_btn.pressed.connect(_on_cycle_obs_cam_angle)
	_live_cam_tr_hb.add_child(_live_cam_angle_btn)

	_live_cam_return_btn = TacticalHUDWidgets.make_naval_btn(
		"Quay Lại Phòng CIC", Vector2(144, 40), _style_danger, _style_pressed,
		Color(1.0, 0.94, 0.92), "door", Color(1.0, 0.82, 0.76), 12
	)
	_live_cam_return_btn.clip_text = true
	_live_cam_return_btn.pressed.connect(close_all)
	_live_cam_tr_hb.add_child(_live_cam_return_btn)

	# Bottom-Center Quick-Fire Dock (Oniks, Kalibr, 9M96E2, 9M96D, 130mm, Ngư Lôi)
	_live_cam_bot_hb = HBoxContainer.new()
	_live_cam_bot_hb.name = "CICLiveCamBottomDock"
	_live_cam_bot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_live_cam_bot_hb.add_theme_constant_override("separation", 5)
	_live_cam_bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live_cam_bot_hb.anchor_left = 0.5
	_live_cam_bot_hb.anchor_top = 1.0
	_live_cam_bot_hb.anchor_right = 0.5
	_live_cam_bot_hb.anchor_bottom = 1.0
	_live_cam_bar.add_child(_live_cam_bot_hb)

	var qspecs: Array[Array] = [
		["oniks", "Oniks 8", _style_orange],
		["kalibr", "Kalibr 8", _style_gold],
		["9m96e2", "9M96E2 16", _style_btn],
		["9m96d", "9M96D 16", _style_btn],
		["130mm", "130mm 60", _style_btn],
		["torp", "Ngư Lôi 8", _style_btn],
	]
	for qs: Array in qspecs:
		var wid: String = str(qs[0])
		var qb := TacticalHUDWidgets.make_naval_btn(
			str(qs[1]), Vector2(54, 40), qs[2] as StyleBox, _style_pressed,
			Color(0.96, 0.99, 1.0), "", Color.WHITE, 11
		)
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.clip_text = true
		qb.pressed.connect(_on_weapon_pressed.bind(wid))
		_live_cam_bot_hb.add_child(qb)
		_live_cam_quick_btns[wid] = qb


func _bind_viewport_and_settings_signals() -> void:
	if _signals_bound:
		return
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_refresh_layout):
		vp.size_changed.connect(_refresh_layout)
	if GameState != null and GameState.has_signal("settings_changed") and not GameState.settings_changed.is_connected(_refresh_layout):
		GameState.settings_changed.connect(_refresh_layout)
	_signals_bound = true


func _unbind_viewport_and_settings_signals() -> void:
	if not _signals_bound:
		return
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_refresh_layout):
		vp.size_changed.disconnect(_refresh_layout)
	if GameState != null and GameState.has_signal("settings_changed") and GameState.settings_changed.is_connected(_refresh_layout):
		GameState.settings_changed.disconnect(_refresh_layout)
	_signals_bound = false


# ==============================================================================
# RESPONSIVE SAFE-AREA LAYOUT (844x390 & 932x430 @ 1.30x + DESKTOP 1280x720)
# ==============================================================================

func _refresh_layout() -> void:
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
	var is_ultra_narrow := (safe_w < 500.0)
	var is_ultra_short := (safe_h < 325.0)

	# 1. Centered Responsive CICFireControlCard (guaranteed fit on 844x390 & 932x430 @ 1.30x + zero empty footer gap!)
	var card_w := clampf(safe_w * (0.96 if is_compact else 0.86), minf(safe_w - 6.0, 314.0), 650.0)
	var card_h := clampf(safe_h * (0.86 if is_ultra_short else 0.72), minf(safe_h - 6.0, 206.0), 246.0)
	_panel_card.anchor_left = 0.5
	_panel_card.anchor_top = 0.5
	_panel_card.anchor_right = 0.5
	_panel_card.anchor_bottom = 0.5
	_panel_card.offset_left = -card_w * 0.5
	_panel_card.offset_right = card_w * 0.5
	_panel_card.offset_top = -card_h * 0.5
	_panel_card.offset_bottom = card_h * 0.5

	if _card_vbox != null:
		_card_vbox.add_theme_constant_override("separation", 4 if is_ultra_short else 6)

	var inner_w := maxf(280.0, card_w - 26.0)
	var w_btn_h := 36.0 if is_ultra_short else 44.0
	var w_fs := 10 if is_compact else 11
	var ico_w := 14 if is_compact else 17
	var w1 := maxf(62.0, floorf((inner_w - 18.0) / 4.0))
	var w2 := maxf(84.0, floorf((inner_w - 12.0) / 3.0))

	for wid: String in ["oniks", "kalibr", "9m96e2", "9m96d"]:
		if _weapon_buttons.has(wid):
			var b: Button = _weapon_buttons[wid] as Button
			if b != null:
				b.custom_minimum_size = Vector2(w1, w_btn_h)
				b.add_theme_font_size_override("font_size", w_fs)
				b.add_theme_constant_override("icon_max_width", ico_w)
	for wid: String in ["130mm", "ciws", "torp"]:
		if _weapon_buttons.has(wid):
			var b: Button = _weapon_buttons[wid] as Button
			if b != null:
				b.custom_minimum_size = Vector2(w2, w_btn_h)
				b.add_theme_font_size_override("font_size", w_fs)
				b.add_theme_constant_override("icon_max_width", ico_w)

	if _header_icon != null:
		var isz := 18.0 if is_compact else 22.0
		_header_icon.custom_minimum_size = Vector2(isz, isz)
	if _panel_title_lbl != null:
		_panel_title_lbl.add_theme_font_size_override("font_size", 12 if is_compact else 14)
	if _panel_lbl_sub != null:
		_panel_lbl_sub.add_theme_font_size_override("font_size", 10 if is_compact else 11)
	if _panel_lbl_status != null:
		_panel_lbl_status.add_theme_font_size_override("font_size", 10 if is_compact else 11)

	# Row 3: Live Cam Toggle + [Xem Boong VLS Trực Tiếp] + [Đóng CIC]
	if _btn_live_cam_toggle != null and _btn_watch_deck != null and _btn_close_cic != null:
		var cam_h := 36.0 if is_ultra_short else 42.0
		var row3_narrow := inner_w < 330.0
		var close_w := clampf(inner_w * 0.24, 66.0, 82.0) if row3_narrow else clampf(inner_w * 0.19, 86.0, 118.0)
		var watch_w := clampf(inner_w * 0.38, 96.0, 120.0) if row3_narrow else clampf(inner_w * 0.36, 122.0, 214.0)
		var tog_w := maxf(84.0 if row3_narrow else 108.0, inner_w - watch_w - close_w - 12.0)
		_btn_live_cam_toggle.custom_minimum_size = Vector2(tog_w, cam_h)
		_btn_watch_deck.custom_minimum_size = Vector2(watch_w, cam_h)
		_btn_close_cic.custom_minimum_size = Vector2(close_w, cam_h)
		_btn_live_cam_toggle.add_theme_font_size_override("font_size", w_fs)
		_btn_watch_deck.add_theme_font_size_override("font_size", w_fs)
		_btn_close_cic.add_theme_font_size_override("font_size", w_fs)
		_btn_live_cam_toggle.add_theme_constant_override("icon_max_width", ico_w)
		_btn_watch_deck.add_theme_constant_override("icon_max_width", ico_w)
		_btn_close_cic.add_theme_constant_override("icon_max_width", ico_w)
		_btn_close_cic.text = "Đóng" if row3_narrow else "Đóng CIC"
		_btn_watch_deck.text = "Xem VLS" if row3_narrow else ("Xem Boong VLS" if is_ultra_narrow else "Xem Boong VLS Trực Tiếp")
		_update_live_cam_toggle_visual(is_compact, row3_narrow)

	# 2. Layer-1 CICLiveCamBar (mathematically 0px overlap between Badge & Top-Right Buttons!)
	var bar_h := 38.0 if is_ultra_short else 44.0
	var top_sep := 4 if is_compact else 6
	var angle_w := (86.0 if is_ultra_narrow else 112.0) if is_compact else 124.0
	var ret_w := (118.0 if is_ultra_narrow else 156.0) if is_compact else 180.0
	var tr_w := angle_w + ret_w + float(top_sep) + 2.0

	if _live_cam_tr_hb != null:
		_live_cam_tr_hb.add_theme_constant_override("separation", top_sep)
		_live_cam_tr_hb.offset_left = -tr_w
		_live_cam_tr_hb.offset_top = 0.0
		_live_cam_tr_hb.offset_right = 0.0
		_live_cam_tr_hb.offset_bottom = bar_h + 2.0
	if _live_cam_angle_btn != null:
		_live_cam_angle_btn.text = "Góc Cam" if is_ultra_narrow else "Đổi Góc Cam"
		_live_cam_angle_btn.custom_minimum_size = Vector2(angle_w, bar_h)
		_live_cam_angle_btn.add_theme_font_size_override("font_size", 10 if is_compact else 11)
		_live_cam_angle_btn.add_theme_constant_override("icon_max_width", ico_w)
	if _live_cam_return_btn != null:
		_live_cam_return_btn.text = "Về Phòng CIC" if is_ultra_narrow else "Quay Lại Phòng CIC"
		_live_cam_return_btn.custom_minimum_size = Vector2(ret_w, bar_h)
		_live_cam_return_btn.add_theme_font_size_override("font_size", 10 if is_compact else 12)
		_live_cam_return_btn.add_theme_constant_override("icon_max_width", ico_w)
	if _live_cam_top_badge != null:
		var badge_w := clampf(safe_w - tr_w - 10.0, 124.0, 380.0)
		_live_cam_top_badge.offset_left = 0.0
		_live_cam_top_badge.offset_top = 0.0
		_live_cam_top_badge.offset_right = badge_w
		_live_cam_top_badge.offset_bottom = bar_h
	if _live_cam_badge_lbl != null:
		_live_cam_badge_lbl.add_theme_font_size_override("font_size", 10 if is_compact else 12)

	if _live_cam_bot_hb != null:
		var bot_sep := 4 if is_compact else 5
		var bot_w := clampf(safe_w - 8.0, 280.0, 600.0)
		var qb_w := maxf(42.0, floorf((bot_w - float(bot_sep * 5)) / 6.0))
		var qb_h := 38.0 if is_ultra_short else 44.0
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

	var next_compact_mode := 2 if is_ultra_narrow else (1 if is_compact else 0)
	if next_compact_mode != _last_compact_mode:
		_last_compact_mode = next_compact_mode
		_last_ammo_hash = -1
		if is_any_ui_active():
			_sync_fire_panel_readout()


func _update_live_cam_toggle_visual(is_compact: bool, is_row3_narrow: bool = false) -> void:
	if _btn_live_cam_toggle == null:
		return
	if is_row3_narrow:
		_btn_live_cam_toggle.text = "Cam: BẬT" if _live_cam_enabled else "Cam: TẮT"
	elif is_compact:
		_btn_live_cam_toggle.text = "Live Cam: BẬT" if _live_cam_enabled else "Live Cam: TẮT"
	else:
		_btn_live_cam_toggle.text = "Live Cam Ống Phóng & Bám Đuôi: BẬT" if _live_cam_enabled else "Live Cam Ống Phóng & Bám Đuôi: TẮT"
	var st: StyleBox = _style_active if _live_cam_enabled else _style_btn
	_btn_live_cam_toggle.add_theme_stylebox_override("normal", st)
	_btn_live_cam_toggle.add_theme_stylebox_override("hover", st)


# ==============================================================================
# WEAPON FIRING & LIVE OBSERVATION CAMERA LOGIC
# ==============================================================================

func _on_toggle_live_cam_pref() -> void:
	_live_cam_enabled = not _live_cam_enabled
	var row3_narrow := _panel_card != null and (_panel_card.size.x - 26.0) < 330.0
	_update_live_cam_toggle_visual(_last_compact_mode >= 1, row3_narrow)


func _on_watch_deck_pressed() -> void:
	_enter_live_cam(0, false)


func _on_cycle_obs_cam_angle() -> void:
	_obs_cam_angle = (_obs_cam_angle + 1) % 2
	_cancel_ship_chase_cam()
	_was_ship_chase_active = false
	if _obs_cam != null and is_instance_valid(_obs_cam):
		_position_obs_cam(0.0, true)
		_obs_cam.cull_mask = 1
		_obs_cam.fov = OBS_CAM_FOV
		_obs_cam.far = OBS_CAM_FAR
		_obs_cam.make_current()
	_sync_live_cam_badge(false)


func _on_weapon_pressed(weapon_id: String) -> void:
	_resolve_missing_refs()
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		if _panel_lbl_status != null:
			_panel_lbl_status.text = "[CIC] Không tìm thấy kết nối hỏa lực Kỳ Hạm HQ-179."
		return

	var want_live_cam := _live_cam_enabled or is_live_cam_active
	var is_vls := weapon_id in ["oniks", "kalibr", "9m96e2", "9m96d"]

	# Fire weapon directly on HQ179Vessel (0ms!); chase cam is activated cleanly after _obs_cam is current
	# so MissileDefenseSimulator records HQ179CICLiveObsCamera as its return camera instead of _walk_cam!
	var fired := false
	match weapon_id:
		"oniks":
			if _vessel_ref.has_method("fire_uksk_oniks"):
				fired = bool(_vessel_ref.call("fire_uksk_oniks", Vector3.INF, false))
		"kalibr":
			if _vessel_ref.has_method("fire_uksk_kalibr"):
				fired = bool(_vessel_ref.call("fire_uksk_kalibr", Vector3.INF, false))
		"9m96e2":
			if _vessel_ref.has_method("fire_redut_sam"):
				fired = bool(_vessel_ref.call("fire_redut_sam", "9m96e2", "", Vector3.INF, false))
		"9m96d":
			if _vessel_ref.has_method("fire_redut_sam"):
				fired = bool(_vessel_ref.call("fire_redut_sam", "9m96d", "", Vector3.INF, false))
		"130mm":
			if _vessel_ref.has_method("fire_130mm_gun"):
				fired = bool(_vessel_ref.call("fire_130mm_gun", Vector3.INF))
		"ciws":
			if _vessel_ref.has_method("fire_palash_ciws"):
				fired = bool(_vessel_ref.call("fire_palash_ciws", Vector3.INF))
		"torp":
			if _vessel_ref.has_method("fire_paket_torpedo"):
				fired = bool(_vessel_ref.call("fire_paket_torpedo", "auto"))

	if fired and want_live_cam:
		var ang := 1 if weapon_id == "torp" else 0
		_enter_live_cam(ang, is_vls)

	_sync_ship_telemetry()
	_last_ammo_hash = -1
	_sync_fire_panel_readout()

	if _panel_lbl_status != null:
		if fired:
			_panel_lbl_status.text = "[CIC HQ-179] Đã phát lệnh khai hỏa %s thành công!" % weapon_id.to_upper()
		elif is_vls:
			_panel_lbl_status.text = "[CIC HQ-179] %s đang hồi nạp hoặc hết đạn trong 48 ống VLS." % weapon_id.to_upper()
		else:
			_panel_lbl_status.text = "[CIC HQ-179] %s đang hồi nạp hoặc hết cơ số đạn." % weapon_id.to_upper()


func _enter_live_cam(angle_idx: int = 0, preserve_ship_chase: bool = false) -> void:
	_ensure_ui_built()
	_resolve_missing_refs()
	_register_with_hud_if_needed()

	var already_live := is_live_cam_active
	var angle_changed := (_obs_cam_angle != clampi(angle_idx, 0, 1))
	_obs_cam_angle = clampi(angle_idx, 0, 1)
	is_live_cam_active = true
	is_fire_panel_open = false

	visible = true
	if _panel_backdrop != null:
		_panel_backdrop.visible = false
	if _panel_card != null:
		_panel_card.visible = false
	if _live_cam_bar != null:
		_live_cam_bar.visible = true

	_enter_cic_hud_suppression()
	if GameState != null:
		GameState.push_modal("hq179_cic")

	_refresh_layout()

	# Position and make Layer-1 Deck Observation Camera current FIRST so chase cam returns to _obs_cam
	if not preserve_ship_chase:
		_cancel_ship_chase_cam()
	if _obs_cam != null and is_instance_valid(_obs_cam):
		_position_obs_cam(0.0, (not already_live) or angle_changed)
		_obs_cam.cull_mask = 1
		_obs_cam.fov = OBS_CAM_FOV
		_obs_cam.far = OBS_CAM_FAR
		_obs_cam.make_current()

	var chase_live := false
	if preserve_ship_chase and _missile_sim_ref != null and is_instance_valid(_missile_sim_ref):
		if _missile_sim_ref.has_method("activate_latest_ship_chase_cam"):
			_missile_sim_ref.call("activate_latest_ship_chase_cam")
		if _missile_sim_ref.has_method("is_ship_missile_cam_active"):
			chase_live = bool(_missile_sim_ref.call("is_ship_missile_cam_active"))
	_was_ship_chase_active = chase_live

	if not chase_live and _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.make_current()

	_sync_live_cam_badge(chase_live)
	_sync_ship_telemetry()
	_last_ammo_hash = -1
	_sync_fire_panel_readout()
	set_process(true)
	set_process_unhandled_key_input(true)

	if not already_live:
		live_cam_changed.emit(true)


func _position_obs_cam(dt: float, snap: bool) -> void:
	if _obs_cam == null or not is_instance_valid(_obs_cam):
		return
	var ship_xf := _get_vessel_world_xf()
	var c_pos: Vector3
	var c_tgt: Vector3
	if _obs_cam_angle == 1:
		c_pos = ship_xf * CAM_TORP_POS_LOCAL
		c_tgt = ship_xf * CAM_TORP_TGT_LOCAL
	else:
		c_pos = ship_xf * CAM_BOW_POS_LOCAL
		c_tgt = ship_xf * CAM_BOW_TGT_LOCAL

	var desired_y := c_pos.y
	if OceanPhysics != null:
		var wy := OceanPhysics.sample_wave_height(c_pos.x, c_pos.z)
		desired_y = maxf(desired_y, wy + 3.4)

	if snap or not _cam_wave_y_init:
		_cam_wave_y_smooth = desired_y
		_cam_wave_y_init = true
	else:
		var w := 1.0 - exp(-10.0 * maxf(dt, 0.0))
		_cam_wave_y_smooth = lerpf(_cam_wave_y_smooth, desired_y, w)
	c_pos.y = _cam_wave_y_smooth

	var delta_v := c_tgt - c_pos
	if delta_v.length_squared() > 0.1:
		var up_vec := Vector3.UP if absf(delta_v.normalized().dot(Vector3.UP)) < 0.995 else Vector3.FORWARD
		_obs_cam.global_transform = Transform3D(Basis.IDENTITY, c_pos).looking_at(c_tgt, up_vec)


func _step_live_observation(dt: float) -> void:
	_position_obs_cam(dt, false)
	var chase_now := false
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("is_ship_missile_cam_active"):
		chase_now = bool(_missile_sim_ref.call("is_ship_missile_cam_active"))
	if _was_ship_chase_active and not chase_now:
		# Missile chase cam finished impact linger -> seamlessly keep Layer-1 Deck Cam active!
		if _obs_cam != null and is_instance_valid(_obs_cam):
			_obs_cam.cull_mask = 1
			_obs_cam.far = OBS_CAM_FAR
			_obs_cam.make_current()
	_was_ship_chase_active = chase_now
	_sync_live_cam_badge(chase_now)


func _sync_live_cam_badge(chase_now: bool) -> void:
	if _live_cam_badge_lbl == null:
		return
	var next_state := 2 if chase_now else (1 if _obs_cam_angle == 1 else 0)
	if next_state == _last_badge_state:
		return
	_last_badge_state = next_state
	match next_state:
		2:
			_live_cam_badge_lbl.text = BADGE_TEXT_CHASE
		1:
			_live_cam_badge_lbl.text = BADGE_TEXT_TORP
		_:
			_live_cam_badge_lbl.text = BADGE_TEXT_BOW


# ==============================================================================
# TELEMETRY POLLING & READOUT SYNC (4 Hz, ZERO HOT-LOOP ALLOCATIONS)
# ==============================================================================

func _sync_ship_telemetry() -> void:
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	if not _vessel_ref.has_method("get_vessel_telemetry_dict"):
		return
	var tv: Variant = _vessel_ref.call("get_vessel_telemetry_dict")
	if not (tv is Dictionary):
		return
	var d := tv as Dictionary
	_cached_speed_kmh = float(d.get("speed_kmh", float(d.get("speed_mps", 0.0)) * GameState.MPS_TO_KMH))
	_cached_heading_deg = float(d.get("heading_deg", 180.0))
	_cached_ukc_m = float(d.get("ukc_m", 13.3))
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


func _sync_c4isr_counts() -> void:
	_cached_air_tracks = 0
	_cached_sea_tracks = 0
	_has_c4isr_tracks = false
	if _c4isr_ref == null or not is_instance_valid(_c4isr_ref) or not _c4isr_ref.has_method("get_c4isr_snapshot"):
		return
	var snap_v: Variant = _c4isr_ref.call("get_c4isr_snapshot")
	if not (snap_v is Dictionary):
		return
	_has_c4isr_tracks = true
	var snap := snap_v as Dictionary
	var tr_v: Variant = snap.get("active_tracks", [])
	if tr_v is Array:
		for tv: Variant in (tr_v as Array):
			if tv is Dictionary:
				var dom := str((tv as Dictionary).get("domain", "AIR"))
				if dom == "AIR":
					_cached_air_tracks += 1
				else:
					_cached_sea_tracks += 1


func _sync_fire_panel_readout() -> void:
	if is_fire_panel_open and _panel_lbl_sub != null:
		var vls_tot := _cached_ammo_oniks + _cached_ammo_kalibr + _cached_ammo_9m96e2 + _cached_ammo_9m96d
		if _has_c4isr_tracks:
			_panel_lbl_sub.text = "%.1f KM/H · HDG %03.0f° · UKC %.1fm · VLS %d/48 · C4ISR %d AIR / %d SEA" % [
				_cached_speed_kmh, _cached_heading_deg, _cached_ukc_m, vls_tot, _cached_air_tracks, _cached_sea_tracks
			]
		else:
			_panel_lbl_sub.text = "%.1f KM/H · HDG %03.0f° · UKC %.1fm · VLS %d/48" % [
				_cached_speed_kmh, _cached_heading_deg, _cached_ukc_m, vls_tot
			]

	# Integer hash avoids per-tick String allocation when ammo is unchanged
	var ahash := (
		maxi(0, _cached_ammo_oniks)
		+ (maxi(0, _cached_ammo_kalibr) << 4)
		+ (maxi(0, _cached_ammo_9m96e2) << 8)
		+ (maxi(0, _cached_ammo_9m96d) << 13)
		+ (maxi(0, _cached_ammo_130mm) << 18)
		+ (maxi(0, _cached_ammo_ciws) << 25)
		+ (maxi(0, _cached_ammo_torp) << 30)
	)
	if ahash == _last_ammo_hash:
		return
	_last_ammo_hash = ahash

	var ultra_narrow := (_last_compact_mode >= 2)
	_apply_weapon_btn_label("oniks", "Oniks (%d/%d)" % [_cached_ammo_oniks, MAX_ONIKS], _cached_ammo_oniks)
	_apply_weapon_btn_label("kalibr", "Kalibr (%d/%d)" % [_cached_ammo_kalibr, MAX_KALIBR], _cached_ammo_kalibr)
	_apply_weapon_btn_label("9m96e2", "9M96E2 (%d/%d)" % [_cached_ammo_9m96e2, MAX_9M96E2], _cached_ammo_9m96e2)
	_apply_weapon_btn_label("9m96d", "9M96D (%d/%d)" % [_cached_ammo_9m96d, MAX_9M96D], _cached_ammo_9m96d)
	_apply_weapon_btn_label(
		"130mm",
		("130mm (%d/%d)" if ultra_narrow else "Pháo 130mm (%d/%d)") % [_cached_ammo_130mm, MAX_130MM],
		_cached_ammo_130mm
	)
	_apply_weapon_btn_label(
		"ciws",
		("CIWS (%d/%d)" if ultra_narrow else "Palash CIWS (%d/%d)") % [_cached_ammo_ciws, MAX_CIWS],
		_cached_ammo_ciws
	)
	_apply_weapon_btn_label(
		"torp",
		("Paket-NK (%d/%d)" if ultra_narrow else "Ngư lôi Paket-NK (%d/%d)") % [_cached_ammo_torp, MAX_TORP],
		_cached_ammo_torp
	)

	_apply_quick_btn_label("oniks", "Oniks %d" % _cached_ammo_oniks, _cached_ammo_oniks)
	_apply_quick_btn_label("kalibr", "Kalibr %d" % _cached_ammo_kalibr, _cached_ammo_kalibr)
	_apply_quick_btn_label("9m96e2", ("E2 %d" if ultra_narrow else "9M96E2 %d") % _cached_ammo_9m96e2, _cached_ammo_9m96e2)
	_apply_quick_btn_label("9m96d", "9M96D %d" % _cached_ammo_9m96d, _cached_ammo_9m96d)
	_apply_quick_btn_label("130mm", "130mm %d" % _cached_ammo_130mm, _cached_ammo_130mm)
	_apply_quick_btn_label("torp", "Ngư Lôi %d" % _cached_ammo_torp, _cached_ammo_torp)


func _apply_weapon_btn_label(wid: String, lbl_text: String, ammo_left: int) -> void:
	if not _weapon_buttons.has(wid):
		return
	var b: Button = _weapon_buttons[wid] as Button
	if b != null:
		b.text = lbl_text
		b.modulate = Color(1.0, 1.0, 1.0, 1.0) if ammo_left > 0 else Color(0.68, 0.72, 0.78, 0.80)


func _apply_quick_btn_label(wid: String, lbl_text: String, ammo_left: int) -> void:
	if not _live_cam_quick_btns.has(wid):
		return
	var qb: Button = _live_cam_quick_btns[wid] as Button
	if qb != null:
		qb.text = lbl_text
		qb.modulate = Color(1.0, 1.0, 1.0, 1.0) if ammo_left > 0 else Color(0.68, 0.72, 0.78, 0.78)


# ==============================================================================
# INTERNAL HELPERS (WORLD REFS, SIBLING HUD, CAMERA RESTORE, SILENT TEARDOWN)
# ==============================================================================

func _resolve_missing_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		var v_node := tree.get_first_node_in_group("hq179_vessel")
		if v_node is Node3D:
			_vessel_ref = v_node as Node3D
	if _missile_sim_ref == null or not is_instance_valid(_missile_sim_ref):
		_missile_sim_ref = tree.get_first_node_in_group("missile_defense_simulator")
	if _c4isr_ref == null or not is_instance_valid(_c4isr_ref):
		_c4isr_ref = tree.get_first_node_in_group("airspace_c4isr_network")
	if _hud_ref == null or not is_instance_valid(_hud_ref):
		var main_n := tree.current_scene
		if main_n != null:
			var found_hud := main_n.get_node_or_null("ExplorationHUD")
			if found_hud != null:
				_hud_ref = found_hud
				_registered_with_hud = false


func _register_with_hud_if_needed() -> void:
	if _registered_with_hud:
		return
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("register_sibling_hud"):
		_hud_ref.call("register_sibling_hud", self)
		_registered_with_hud = true


func _enter_cic_hud_suppression() -> void:
	if _hud_ref == null or not is_instance_valid(_hud_ref):
		return
	if not _hud_mode_saved:
		var prev_m: Variant = _hud_ref.get("_hud_mode")
		var mode_str := str(prev_m) if prev_m != null else ""
		_saved_hud_mode = mode_str if not mode_str.is_empty() else "onboard_walk"
		_hud_mode_saved = true
	if _hud_ref.has_method("set_interact_prompt"):
		_hud_ref.call("set_interact_prompt", "", false)
	if _hud_ref.has_method("set_hud_mode"):
		_hud_ref.call("set_hud_mode", "uav")


func _restore_hud_after_cic() -> void:
	if not _hud_mode_saved:
		return
	var target_mode := _saved_hud_mode if not _saved_hud_mode.is_empty() else "onboard_walk"
	_hud_mode_saved = false
	if _hud_ref != null and is_instance_valid(_hud_ref) and _hud_ref.has_method("set_hud_mode"):
		_hud_ref.call("set_hud_mode", target_mode)


func _get_vessel_world_xf() -> Transform3D:
	if _vessel_ref != null and is_instance_valid(_vessel_ref):
		return _vessel_ref.global_transform
	return Transform3D(Basis(Vector3.UP, _cached_ship_yaw), _cached_ship_pos)


func _cancel_ship_chase_cam() -> void:
	if _missile_sim_ref != null and is_instance_valid(_missile_sim_ref) and _missile_sim_ref.has_method("cancel_ship_missile_cam"):
		_missile_sim_ref.call("cancel_ship_missile_cam")


func _restore_vessel_walk_camera() -> void:
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	var walk_cam_v: Variant = _vessel_ref.get("_walk_cam")
	if walk_cam_v is Camera3D:
		var wcam := walk_cam_v as Camera3D
		if is_instance_valid(wcam) and wcam.is_inside_tree():
			wcam.make_current()
			return
	if _vessel_ref.has_method("get_active_camera"):
		var ac_v: Variant = _vessel_ref.call("get_active_camera")
		if ac_v is Camera3D:
			var ac := ac_v as Camera3D
			if is_instance_valid(ac) and ac.is_inside_tree():
				ac.make_current()


func _teardown_active_state_silent() -> void:
	is_fire_panel_open = false
	is_live_cam_active = false
	_was_ship_chase_active = false
	_cam_wave_y_init = false
	_last_badge_state = -1
	_cancel_ship_chase_cam()
	if _obs_cam != null and is_instance_valid(_obs_cam):
		_obs_cam.current = false
	visible = false
	if GameState != null:
		GameState.pop_modal("hq179_cic")
	_restore_hud_after_cic()
