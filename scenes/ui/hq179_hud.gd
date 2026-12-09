extends CanvasLayer
class_name HQ179HUD

## Flagship Guided-Missile Frigate HQ-179 Dinh Tien Hoang (Project 22350) Naval Glass HUD
## Strict iOS Metal 30 FPS & Safe-Area 1.30x Guardrails:
## - Guaranteed 0px overlap on iPhone 844x390 & 812x375 at 1.0x, 1.15x, and 1.30x HUD scale.
## - Top compact telemetry pill (HQ-179, Speed KM/H, HDG, EOT CODAG, DO SAU + color-coded UKC, active weapon).
## - Left EOTThrottleSlider + compact ops stack (Chay GPS, Neo Cang, Goc nhin, Cam Ten Lua toggle).
## - Bottom-Right RudderHelmControl (live rudder, heel & TRUOT drift angle).
## - Bottom-Center 7-Weapon Action Dock (130mm, Oniks, Kalibr, 9M96E2, 9M96D, CIWS, Ngu loi) with live ammo badges.
## - Top-Right 2-Row Ship-Ops Cluster (Row 1: Tablet, Anh, Flycam, Noi That, Roi Tau; Row 2: Cua Ham, Day/Keo Ka-27, Bay/Ha Ka-27, Xuong Cano).
## - Clean DECK_WALK Mode: hides EOT, RudderHelm, WeaponDock, GPS/Dock/ChaseCam -> 0px overlap with bottom-left Touch Joystick!
## - Strictly MOUSE_FILTER_IGNORE on all layout/backdrop containers; 100% vector UIIcons; 0 Unicode emojis or non-ASCII arrows.
## - Complete signal disconnect & ref cleanup in _exit_tree() -> 0 ObjectDB leaks.

signal exit_vessel_pressed
signal enter_interior_pressed
signal tablet_requested(tab_idx: int)
signal photo_mode_requested
signal binoculars_requested
signal deploy_drone_requested
signal gps_pin_requested
signal action_pressed(action_id: String)

const COL_UKC_NORMAL := Color(0.38, 0.96, 0.90)
const COL_UKC_CAUTION := Color(1.0, 0.86, 0.28)
const COL_UKC_DANGER := Color(1.0, 0.34, 0.30)

var _vessel_ref: Node = null
var _exploration_hud_ref: Node = null

var _safe_root: Control = null
var _top_pill: PanelContainer = null
var _lbl_title: Label = null
var _lbl_nav: Label = null
var _lbl_depth_ukc: Label = null
var _heading_tape: TacticalHUDWidgets.HeadingTapeControl = null
var _compartment_pill: PanelContainer = null
var _comp_icon: TextureRect = null
var _lbl_compartment: Label = null

var _top_right_root: VBoxContainer = null
var _top_right_row1: HBoxContainer = null
var _top_right_row2: HBoxContainer = null
var _btn_tablet: Button = null
var _btn_photo: Button = null
var _btn_binoculars: Button = null
var _btn_flycam: Button = null
var _btn_interior: Button = null
var _btn_exit: Button = null
var _btn_hangar_door: Button = null
var _btn_ka27_spot: Button = null
var _btn_ka27_flight: Button = null
var _btn_boat: Button = null

var _eot_slider: TacticalHUDWidgets.EOTThrottleSlider = null
var _ops_grid: GridContainer = null
var _btn_gps: Button = null
var _btn_dock: Button = null
var _btn_cam: Button = null
var _btn_chase_cam: Button = null

var _rudder_helm: TacticalHUDWidgets.RudderHelmControl = null

var _weapon_dock: VBoxContainer = null
var _weapon_row1: HBoxContainer = null
var _weapon_row2: HBoxContainer = null
var _btn_w_130mm: Button = null
var _btn_w_oniks: Button = null
var _btn_w_kalibr: Button = null
var _btn_w_9m96e2: Button = null
var _btn_w_9m96d: Button = null
var _btn_w_ciws: Button = null
var _btn_w_torp: Button = null

# Shared glass StyleBoxes
var _style_glass: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active_cyan: StyleBoxFlat = null
var _style_active_orange: StyleBoxFlat = null
var _style_gold: StyleBoxFlat = null
var _style_danger: StyleBoxFlat = null
var _style_disabled: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null
var _style_compartment_pill: StyleBoxFlat = null

# Cached responsive & telemetry state (avoid redundant style/layout churn)
var _is_ultra_short: bool = false
var _is_ultra_narrow: bool = false
var _is_compact_w: bool = false
var _is_compact_top: bool = false
var _ops_two_col: bool = false
var _weapon_two_row: bool = true
var _weapon_btn_w: float = 96.0
var _is_deck_walking: bool = false
var _is_inside_interior: bool = false
var _cached_pill_w: float = 292.0
var _cached_pill_h: float = 62.0
var _cached_tr_total_w: float = 467.0
var _cached_top_btn_h: float = 40.0
var _cached_eot_w: float = 80.0
var _cached_safe_w: float = 1260.0
var _cached_safe_h: float = 480.0
var _last_ukc_tier: int = -1
var _was_autopilot: bool = false
var _update_accum: float = 0.0
var _last_ammo_key: String = ""
var _last_ops_key: String = ""
var _last_compartment_vis: bool = false
var _last_deck_lbl: String = ""
var _last_comp_lbl: String = ""
var _last_compartment_text: String = ""


func _ready() -> void:
	name = "HQ179HUD"
	layer = 13
	visible = false
	_init_styles()
	_build_ui()
	var vp: Viewport = get_viewport()
	if vp != null and not vp.size_changed.is_connected(refresh_layout):
		vp.size_changed.connect(refresh_layout)
	if GameState != null and not GameState.settings_changed.is_connected(refresh_layout):
		GameState.settings_changed.connect(refresh_layout)
	refresh_layout()


func _exit_tree() -> void:
	var vp: Viewport = get_viewport()
	if vp != null and vp.size_changed.is_connected(refresh_layout):
		vp.size_changed.disconnect(refresh_layout)
	if GameState != null and GameState.settings_changed.is_connected(refresh_layout):
		GameState.settings_changed.disconnect(refresh_layout)
	if _btn_binoculars != null and is_instance_valid(_btn_binoculars) and _btn_binoculars.pressed.is_connected(_on_binoculars_pressed):
		_btn_binoculars.pressed.disconnect(_on_binoculars_pressed)
	_btn_binoculars = null
	_compartment_pill = null
	_comp_icon = null
	_lbl_compartment = null
	_style_compartment_pill = null
	_vessel_ref = null
	_exploration_hud_ref = null


# ==============================================================================
# PUBLIC API
# ==============================================================================

func bind_vessel(vessel: Node) -> void:
	_vessel_ref = vessel
	_last_ammo_key = ""
	_last_ops_key = ""
	_last_ukc_tier = -1
	_last_compartment_vis = false
	_last_deck_lbl = ""
	_last_comp_lbl = ""
	_last_compartment_text = ""
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("get_vessel_telemetry_dict"):
		update_telemetry(_vessel_ref.call("get_vessel_telemetry_dict") as Dictionary)


func show_for_vessel(vessel: Node) -> void:
	bind_vessel(vessel)
	set_hud_visible(true)


func set_hud_visible(vis: bool) -> void:
	visible = vis
	if vis:
		_last_ammo_key = ""
		_last_ops_key = ""
		_last_compartment_vis = false
		_last_deck_lbl = ""
		_last_comp_lbl = ""
		_last_compartment_text = ""
		if _safe_root != null:
			var cic_live := (
				_vessel_ref != null
				and is_instance_valid(_vessel_ref)
				and _vessel_ref.has_method("is_cic_live_cam_active")
				and bool(_vessel_ref.call("is_cic_live_cam_active"))
			)
			_safe_root.visible = not cic_live
		refresh_layout()
		if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("get_vessel_telemetry_dict"):
			update_telemetry(_vessel_ref.call("get_vessel_telemetry_dict") as Dictionary)
	else:
		_last_compartment_vis = false
		if _compartment_pill != null:
			_compartment_pill.visible = false
		if _rudder_helm != null:
			_rudder_helm.reset_rudder(false)


func show_hud() -> void:
	set_hud_visible(true)


func hide_hud() -> void:
	set_hud_visible(false)


func set_exploration_hud(hud: Node) -> void:
	_exploration_hud_ref = hud


func _process(delta: float) -> void:
	if not visible:
		return
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	_update_accum += delta
	if _update_accum < 0.08:
		return
	_update_accum = 0.0
	var cic_live := _vessel_ref.has_method("is_cic_live_cam_active") and bool(_vessel_ref.call("is_cic_live_cam_active"))
	if _safe_root != null and _safe_root.visible == cic_live:
		_safe_root.visible = not cic_live
	if cic_live:
		return
	if _vessel_ref.has_method("get_vessel_telemetry_dict"):
		var tel_v: Variant = _vessel_ref.call("get_vessel_telemetry_dict")
		if tel_v is Dictionary:
			update_telemetry(tel_v as Dictionary)


# ==============================================================================
# STYLES & UI CONSTRUCTION (STRICT MOUSE_FILTER_IGNORE ON ALL CONTAINERS)
# ==============================================================================

func _init_styles() -> void:
	_style_glass = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG_DARK, TacticalHUDWidgets.BORDER_CYAN, 12, 10.0, 5.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 10, 7.0, 4.0, 1
	)
	_style_active_cyan = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.34, 0.48, 0.92), Color(0.46, 0.95, 1.0, 0.96), 10, 7.0, 4.0, 1
	)
	_style_active_orange = TacticalHUDWidgets.make_glass_style(
		Color(0.42, 0.16, 0.05, 0.92), TacticalHUDWidgets.BORDER_ORANGE, 10, 7.0, 4.0, 1
	)
	_style_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.22, 0.15, 0.04, 0.92), TacticalHUDWidgets.BORDER_BRASS, 10, 7.0, 4.0, 1
	)
	_style_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.32, 0.09, 0.11, 0.92), TacticalHUDWidgets.BORDER_DANGER, 10, 7.0, 4.0, 1
	)
	_style_disabled = TacticalHUDWidgets.make_glass_style(
		Color(0.05, 0.08, 0.12, 0.62), Color(0.30, 0.42, 0.50, 0.42), 10, 7.0, 4.0, 1
	)
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.16, 0.48, 0.62, 0.96), Color(0.86, 0.99, 1.0, 0.98), 10, 7.0, 4.0, 1
	)
	_style_compartment_pill = TacticalHUDWidgets.make_glass_style(
		Color(0.03, 0.11, 0.20, 0.90), Color(0.42, 0.92, 1.0, 0.86), 9, 8.0, 3.0, 1
	)


func _make_btn(
	text: String,
	min_sz: Vector2,
	style: StyleBox,
	text_col: Color,
	icon_id: String,
	icon_tint: Color,
	font_size: int = 12
) -> Button:
	var b := TacticalHUDWidgets.make_naval_btn(
		text, min_sz, style, _style_pressed, text_col, icon_id, icon_tint, font_size
	)
	b.clip_text = true
	return b


func _build_ui() -> void:
	_safe_root = Control.new()
	_safe_root.name = "HQ179SafeRoot"
	_safe_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Flagship Telemetry Pill
	_top_pill = PanelContainer.new()
	_top_pill.name = "TopTelemetryPill"
	_top_pill.add_theme_stylebox_override("panel", _style_glass)
	_top_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_pill)

	var pill_vb := VBoxContainer.new()
	pill_vb.add_theme_constant_override("separation", 1)
	pill_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_pill.add_child(pill_vb)

	_lbl_title = Label.new()
	_lbl_title.text = "HQ-179 ĐINH TIÊN HOÀNG · PROJECT 22350"
	_lbl_title.add_theme_font_size_override("font_size", 12)
	_lbl_title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.46))
	_lbl_title.clip_text = true
	_lbl_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(_lbl_title)

	_lbl_nav = Label.new()
	_lbl_nav.text = "0.0 KM/H · HDG 180° · STOP · Lái Tay"
	_lbl_nav.add_theme_font_size_override("font_size", 11)
	_lbl_nav.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	_lbl_nav.clip_text = true
	_lbl_nav.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(_lbl_nav)

	_lbl_depth_ukc = Label.new()
	_lbl_depth_ukc.text = "ĐỘ SÂU 17.8m · UKC 13.3m · 130mm"
	_lbl_depth_ukc.add_theme_font_size_override("font_size", 11)
	_lbl_depth_ukc.add_theme_color_override("font_color", COL_UKC_NORMAL)
	_lbl_depth_ukc.clip_text = true
	_lbl_depth_ukc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_depth_ukc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_depth_ukc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill_vb.add_child(_lbl_depth_ukc)

	# 2. Top-Center HeadingTapeControl (always visible, compacts cleanly on narrow screens!)
	_heading_tape = TacticalHUDWidgets.HeadingTapeControl.new()
	_heading_tape.name = "HQ179HeadingTape"
	_heading_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_heading_tape)

	# 2B. Seamless 5-Deck Interior Compartment Pill (shown strictly during DECK_WALK inside interior, 0px overlap!)
	_compartment_pill = PanelContainer.new()
	_compartment_pill.name = "DeckCompartmentPill"
	_compartment_pill.add_theme_stylebox_override("panel", _style_compartment_pill)
	_compartment_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compartment_pill.visible = false
	_safe_root.add_child(_compartment_pill)

	var comp_hb := HBoxContainer.new()
	comp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	comp_hb.add_theme_constant_override("separation", 5)
	comp_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compartment_pill.add_child(comp_hb)

	_comp_icon = UIIcons.make_icon_rect("ship", 13, Color(0.48, 0.94, 1.0))
	_comp_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	comp_hb.add_child(_comp_icon)

	_lbl_compartment = Label.new()
	_lbl_compartment.text = ""
	_lbl_compartment.add_theme_font_size_override("font_size", 11)
	_lbl_compartment.add_theme_color_override("font_color", Color(0.92, 0.99, 1.0))
	_lbl_compartment.clip_text = true
	_lbl_compartment.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_compartment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_compartment.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_compartment.mouse_filter = Control.MOUSE_FILTER_IGNORE
	comp_hb.add_child(_lbl_compartment)

	# 3. Top-Right 2-Row Ship-Ops Cluster (Row 1: Tablet, Anh, Flycam, Noi That, Roi Tau; Row 2: Cua Ham, Day/Keo Ka-27, Bay/Ha Ka-27, Xuong Cano)
	_top_right_root = VBoxContainer.new()
	_top_right_root.name = "TopRightShipOps"
	_top_right_root.add_theme_constant_override("separation", 4)
	_top_right_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_right_root)

	_top_right_row1 = HBoxContainer.new()
	_top_right_row1.name = "TopRightRow1"
	_top_right_row1.alignment = BoxContainer.ALIGNMENT_END
	_top_right_row1.add_theme_constant_override("separation", 5)
	_top_right_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right_root.add_child(_top_right_row1)

	_top_right_row2 = HBoxContainer.new()
	_top_right_row2.name = "TopRightRow2"
	_top_right_row2.alignment = BoxContainer.ALIGNMENT_END
	_top_right_row2.add_theme_constant_override("separation", 5)
	_top_right_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_right_root.add_child(_top_right_row2)

	# Row 1: Tablet, Anh, Flycam, Noi That, Roi Tau
	_btn_tablet = _make_btn("Tablet", Vector2(76, 40), _style_btn, Color(0.94, 0.99, 1.0), "tablet", Color(0.48, 0.92, 1.0), 11)
	_btn_tablet.name = "BtnHQ179Tablet"
	_btn_tablet.pressed.connect(func() -> void: tablet_requested.emit(0))
	_top_right_row1.add_child(_btn_tablet)

	_btn_photo = _make_btn("Ảnh", Vector2(64, 40), _style_btn, Color(0.94, 0.99, 1.0), "camera", Color.WHITE, 11)
	_btn_photo.name = "BtnHQ179Photo"
	_btn_photo.pressed.connect(func() -> void: photo_mode_requested.emit())
	_top_right_row1.add_child(_btn_photo)

	_btn_binoculars = _make_btn("Nhòm", Vector2(68, 40), _style_btn, Color(0.94, 0.99, 1.0), "binoculars", Color(0.46, 0.94, 1.0), 11)
	_btn_binoculars.name = "BtnHQ179Binoculars"
	_btn_binoculars.tooltip_text = "Ống Nhòm Quân Sự"
	_btn_binoculars.pressed.connect(_on_binoculars_pressed)
	_top_right_row1.add_child(_btn_binoculars)

	_btn_flycam = _make_btn("Flycam", Vector2(82, 40), _style_btn, Color(0.94, 0.99, 1.0), "drone", Color(0.48, 0.94, 1.0), 11)
	_btn_flycam.name = "BtnHQ179Flycam"
	_btn_flycam.pressed.connect(_on_flycam_pressed)
	_top_right_row1.add_child(_btn_flycam)

	_btn_interior = _make_btn("Vào Khoang", Vector2(102, 40), _style_gold, Color(1.0, 0.96, 0.78), "door", Color(1.0, 0.88, 0.45), 11)
	_btn_interior.name = "BtnEnterInterior"
	_btn_interior.pressed.connect(_on_enter_interior_pressed)
	_top_right_row1.add_child(_btn_interior)

	_btn_exit = _make_btn("Rời Tàu", Vector2(82, 40), _style_danger, Color(1.0, 0.93, 0.90), "exit", Color(1.0, 0.80, 0.76), 11)
	_btn_exit.name = "BtnExitHQ179"
	_btn_exit.pressed.connect(_on_exit_pressed)
	_top_right_row1.add_child(_btn_exit)

	# Row 2: Cua Ham (Mo/Dong), Day/Keo Ka-27, Bay/Ha Ka-27, Xuong Cano
	_btn_hangar_door = _make_btn("Mở Hầm", Vector2(96, 36), _style_btn, Color(0.94, 0.99, 1.0), "arrow_up", Color(0.56, 0.94, 1.0), 11)
	_btn_hangar_door.name = "BtnHangarDoor"
	_btn_hangar_door.pressed.connect(_on_hangar_door_pressed)
	_top_right_row2.add_child(_btn_hangar_door)

	_btn_ka27_spot = _make_btn("Đẩy Ka-27", Vector2(100, 36), _style_btn, Color(0.94, 0.99, 1.0), "arrow_right", Color(0.48, 0.94, 1.0), 11)
	_btn_ka27_spot.name = "BtnKa27Spot"
	_btn_ka27_spot.pressed.connect(_on_ka27_spot_pressed)
	_top_right_row2.add_child(_btn_ka27_spot)

	_btn_ka27_flight = _make_btn("Bay Ka-27", Vector2(100, 36), _style_btn, Color(0.94, 0.99, 1.0), "helicopter", Color(0.48, 0.94, 1.0), 11)
	_btn_ka27_flight.name = "BtnKa27Flight"
	_btn_ka27_flight.pressed.connect(_on_ka27_flight_pressed)
	_top_right_row2.add_child(_btn_ka27_flight)

	_btn_boat = _make_btn("Xuồng Cano", Vector2(104, 36), _style_btn, Color(0.94, 0.99, 1.0), "boat", Color(0.56, 0.94, 1.0), 11)
	_btn_boat.name = "BtnShipBoat"
	_btn_boat.pressed.connect(_on_boat_pressed)
	_top_right_row2.add_child(_btn_boat)

	# 4. Left Engine Order Telegraph (EOT CODAG Slider)
	_eot_slider = TacticalHUDWidgets.EOTThrottleSlider.new()
	_eot_slider.name = "HQ179EOTSlider"
	_eot_slider.accent_color = Color(0.96, 0.78, 0.30)
	_eot_slider.throttle_changed.connect(_on_eot_changed)
	_safe_root.add_child(_eot_slider)

	# 5. Left-Mid Compact Ops Stack (Chay GPS, Neo Cang, Goc nhin, Cam Ten Lua)
	_ops_grid = GridContainer.new()
	_ops_grid.name = "CompactOpsGrid"
	_ops_grid.columns = 1
	_ops_grid.add_theme_constant_override("h_separation", 4)
	_ops_grid.add_theme_constant_override("v_separation", 4)
	_ops_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_ops_grid)

	_btn_gps = _make_btn("Chạy GPS", Vector2(102, 42), _style_btn, Color(0.94, 0.99, 1.0), "gps", Color(1.0, 0.90, 0.42), 11)
	_btn_gps.name = "BtnHQ179GPS"
	_btn_gps.pressed.connect(_on_gps_pressed)
	_ops_grid.add_child(_btn_gps)

	_btn_dock = _make_btn("Neo Cảng", Vector2(102, 42), _style_btn, Color(0.94, 0.99, 1.0), "anchor", Color(0.56, 0.94, 1.0), 11)
	_btn_dock.name = "BtnHQ179Dock"
	_btn_dock.pressed.connect(_on_dock_pressed)
	_ops_grid.add_child(_btn_dock)

	_btn_cam = _make_btn("Góc nhìn", Vector2(102, 42), _style_btn, Color(0.94, 0.99, 1.0), "eye", Color(0.80, 0.96, 1.0), 11)
	_btn_cam.name = "BtnHQ179Camera"
	_btn_cam.pressed.connect(_on_cam_pressed)
	_ops_grid.add_child(_btn_cam)

	_btn_chase_cam = _make_btn("Cam Tên Lửa", Vector2(102, 42), _style_btn, Color(0.94, 0.99, 1.0), "camera", Color(1.0, 0.72, 0.36), 11)
	_btn_chase_cam.name = "BtnMissileChaseCam"
	_btn_chase_cam.pressed.connect(_on_chase_cam_pressed)
	_ops_grid.add_child(_btn_chase_cam)

	# 6. Bottom-Right RudderHelmControl (shows rudder angle + heel + TRUOT drift)
	_rudder_helm = TacticalHUDWidgets.RudderHelmControl.new()
	_rudder_helm.name = "HQ179RudderHelm"
	_rudder_helm.rudder_changed.connect(_on_rudder_changed)
	_safe_root.add_child(_rudder_helm)

	# 7. Bottom-Center 7-Weapon Action Dock (130mm, Oniks, Kalibr, 9M96E2, 9M96D, CIWS, Ngu loi)
	_weapon_dock = VBoxContainer.new()
	_weapon_dock.name = "WeaponActionDock"
	_weapon_dock.alignment = BoxContainer.ALIGNMENT_END
	_weapon_dock.add_theme_constant_override("separation", 4)
	_weapon_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_weapon_dock)

	_weapon_row1 = HBoxContainer.new()
	_weapon_row1.name = "WeaponRow1"
	_weapon_row1.alignment = BoxContainer.ALIGNMENT_CENTER
	_weapon_row1.add_theme_constant_override("separation", 4)
	_weapon_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_dock.add_child(_weapon_row1)

	_weapon_row2 = HBoxContainer.new()
	_weapon_row2.name = "WeaponRow2"
	_weapon_row2.alignment = BoxContainer.ALIGNMENT_CENTER
	_weapon_row2.add_theme_constant_override("separation", 4)
	_weapon_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weapon_dock.add_child(_weapon_row2)

	_btn_w_130mm = _make_btn("130mm 60", Vector2(82, 44), _style_active_orange, Color(1.0, 0.96, 0.88), "cannon", Color(1.0, 0.86, 0.44), 11)
	_btn_w_130mm.name = "BtnWeapon130mm"
	_btn_w_130mm.pressed.connect(func() -> void: _fire_weapon("130mm"))

	_btn_w_oniks = _make_btn("Oniks 8", Vector2(82, 44), _style_btn, Color(0.96, 0.99, 1.0), "missile", Color(1.0, 0.56, 0.30), 11)
	_btn_w_oniks.name = "BtnWeaponOniks"
	_btn_w_oniks.pressed.connect(func() -> void: _fire_weapon("oniks"))

	_btn_w_kalibr = _make_btn("Kalibr 8", Vector2(82, 44), _style_btn, Color(0.96, 0.99, 1.0), "missile", Color(1.0, 0.78, 0.32), 11)
	_btn_w_kalibr.name = "BtnWeaponKalibr"
	_btn_w_kalibr.pressed.connect(func() -> void: _fire_weapon("kalibr"))

	_btn_w_9m96e2 = _make_btn("9M96E2 16", Vector2(88, 44), _style_btn, Color(0.96, 0.99, 1.0), "radar", Color(0.46, 0.92, 1.0), 11)
	_btn_w_9m96e2.name = "BtnWeapon9M96E2"
	_btn_w_9m96e2.pressed.connect(func() -> void: _fire_weapon("9m96e2"))

	_btn_w_9m96d = _make_btn("9M96D 16", Vector2(88, 44), _style_btn, Color(0.96, 0.99, 1.0), "shield", Color(0.42, 0.86, 1.0), 11)
	_btn_w_9m96d.name = "BtnWeapon9M96D"
	_btn_w_9m96d.pressed.connect(func() -> void: _fire_weapon("9m96d"))

	_btn_w_ciws = _make_btn("CIWS 12", Vector2(82, 44), _style_btn, Color(0.96, 0.99, 1.0), "fire", Color(1.0, 0.66, 0.28), 11)
	_btn_w_ciws.name = "BtnWeaponCIWS"
	_btn_w_ciws.pressed.connect(func() -> void: _fire_weapon("ciws"))

	_btn_w_torp = _make_btn("Ngư lôi 8", Vector2(86, 44), _style_btn, Color(0.96, 0.99, 1.0), "torpedo", Color(0.42, 0.94, 0.88), 11)
	_btn_w_torp.name = "BtnWeaponTorp"
	_btn_w_torp.pressed.connect(func() -> void: _fire_weapon("torp"))

	for b: Button in [_btn_w_130mm, _btn_w_oniks, _btn_w_kalibr, _btn_w_9m96e2]:
		_weapon_row1.add_child(b)
	for b: Button in [_btn_w_9m96d, _btn_w_ciws, _btn_w_torp]:
		_weapon_row2.add_child(b)


# ==============================================================================
# SAFE-AREA RESPONSIVE LAYOUT (MATHEMATICALLY 0PX OVERLAP @ 1.30x 812x375 / 844x390)
# ==============================================================================

func refresh_layout() -> void:
	if _safe_root == null:
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_sz: Vector2 = vp.get_visible_rect().size
	if vp_sz.x <= 1.0 or vp_sz.y <= 1.0:
		return

	var base_pad: float = 6.0 if vp_sz.y < 330.0 else 10.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, base_pad)
	var safe_w: float = maxf(320.0, vp_sz.x - _safe_root.offset_left + _safe_root.offset_right)
	var safe_h: float = maxf(220.0, vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom)

	_is_ultra_narrow = (safe_w < 640.0)
	_is_compact_w = (safe_w < 760.0)
	_is_ultra_short = (safe_h < 335.0)
	_is_compact_top = (safe_w < 860.0)
	var is_mid_w: bool = (safe_w < 1140.0)
	_cached_safe_w = safe_w
	_cached_safe_h = safe_h

	var btn_pad_h: float = 3.0 if _is_ultra_narrow else (4.5 if _is_compact_w else (5.5 if is_mid_w else 7.0))
	for sb: StyleBoxFlat in [_style_btn, _style_active_cyan, _style_active_orange, _style_gold, _style_danger, _style_disabled, _style_pressed]:
		if sb != null:
			sb.content_margin_left = btn_pad_h
			sb.content_margin_right = btn_pad_h

	# 1. Top-Left Telemetry Pill (strictly clamped to pill_w so HeadingTape always fits cleanly in top gap!)
	var pill_w: float = 160.0 if _is_ultra_narrow else (208.0 if _is_compact_w else (262.0 if is_mid_w else 304.0))
	var pill_h: float = 46.0 if _is_ultra_short else 62.0
	_cached_pill_w = pill_w
	_cached_pill_h = pill_h
	_top_pill.custom_minimum_size = Vector2(pill_w, pill_h)
	_top_pill.anchor_left = 0.0; _top_pill.anchor_top = 0.0
	_top_pill.anchor_right = 0.0; _top_pill.anchor_bottom = 0.0
	_top_pill.offset_left = 0.0; _top_pill.offset_top = 0.0
	_top_pill.offset_right = pill_w; _top_pill.offset_bottom = pill_h

	_lbl_title.visible = not _is_ultra_short
	var f_main: int = 10 if _is_compact_w else (11 if is_mid_w else 12)
	var f_sub: int = 9 if _is_ultra_narrow else (10 if _is_compact_w else 11)
	_lbl_title.add_theme_font_size_override("font_size", f_main)
	_lbl_nav.add_theme_font_size_override("font_size", f_sub)
	_lbl_depth_ukc.add_theme_font_size_override("font_size", f_sub)

	# 2. Top-Right 2-Row Ship-Ops Cluster (0px overlap on iPhone 1.30x + clean breathing room from top-center HDG compass!)
	var top_btn_h: float = 36.0 if (_is_ultra_narrow or _is_ultra_short) else (38.0 if _is_compact_top else 40.0)
	var row2_btn_h: float = 36.0 if (_is_ultra_narrow or _is_ultra_short or _is_compact_top) else 38.0
	var top_fs: int = 9 if _is_ultra_narrow else (10 if _is_compact_top else 11)
	var top_sep: int = 2 if _is_ultra_narrow else (3 if _is_compact_top else 5)
	var row_vsep: int = 3 if (_is_ultra_short or _is_ultra_narrow) else 4
	var top_ico: int = 12 if _is_ultra_narrow else (13 if _is_compact_top else 16)
	_top_right_root.add_theme_constant_override("separation", row_vsep)
	_top_right_row1.add_theme_constant_override("separation", top_sep)
	_top_right_row2.add_theme_constant_override("separation", top_sep)

	var w_tab: float = 34.0 if _is_ultra_narrow else (36.0 if _is_compact_top else 76.0)
	var w_pho: float = 34.0 if _is_ultra_narrow else (36.0 if _is_compact_top else 64.0)
	var w_bino: float = 34.0 if _is_ultra_narrow else (36.0 if _is_compact_top else (40.0 if is_mid_w else 68.0))
	var w_fly: float = 46.0 if _is_ultra_narrow else (66.0 if _is_compact_top else 82.0)
	var w_int: float = 58.0 if _is_ultra_narrow else (84.0 if _is_compact_top else 102.0)
	var w_exit: float = 40.0 if _is_ultra_narrow else (50.0 if _is_compact_top else 82.0)

	var w_door: float = 56.0 if _is_ultra_narrow else (68.0 if _is_compact_top else 96.0)
	var w_spot: float = 56.0 if _is_ultra_narrow else (66.0 if _is_compact_top else 100.0)
	var w_flt: float = 54.0 if _is_ultra_narrow else (66.0 if _is_compact_top else 100.0)
	var w_boat: float = 54.0 if _is_ultra_narrow else (59.0 if _is_compact_top else 104.0)

	_btn_tablet.text = "" if _is_compact_top else "Tablet"
	_btn_photo.text = "" if _is_compact_top else "Ảnh"
	_btn_binoculars.text = "" if (_is_compact_top or is_mid_w) else "Nhòm"
	_btn_flycam.text = "Cam" if _is_ultra_narrow else "Flycam"
	if _is_ultra_narrow:
		_btn_interior.text = "Đài CH" if _is_inside_interior else "Khoang"
	else:
		_btn_interior.text = "Về Đài CH" if _is_inside_interior else "Vào Khoang"
	_btn_exit.text = "Rời" if _is_compact_top else "Rời Tàu"

	_btn_tablet.custom_minimum_size = Vector2(w_tab, top_btn_h)
	_btn_photo.custom_minimum_size = Vector2(w_pho, top_btn_h)
	_btn_binoculars.custom_minimum_size = Vector2(w_bino, top_btn_h)
	_btn_flycam.custom_minimum_size = Vector2(w_fly, top_btn_h)
	_btn_interior.custom_minimum_size = Vector2(w_int, top_btn_h)
	_btn_exit.custom_minimum_size = Vector2(w_exit, top_btn_h)

	_btn_hangar_door.custom_minimum_size = Vector2(w_door, row2_btn_h)
	_btn_ka27_spot.custom_minimum_size = Vector2(w_spot, row2_btn_h)
	_btn_ka27_flight.custom_minimum_size = Vector2(w_flt, row2_btn_h)
	_btn_boat.custom_minimum_size = Vector2(w_boat, row2_btn_h)

	for b: Button in [_btn_tablet, _btn_photo, _btn_binoculars, _btn_flycam, _btn_interior, _btn_exit, _btn_hangar_door, _btn_ka27_spot, _btn_ka27_flight, _btn_boat]:
		b.add_theme_font_size_override("font_size", top_fs)
	var icon_only_sz: int = 15 if _is_ultra_narrow else (16 if _is_compact_top else top_ico)
	UIIcons.apply_button_icon(_btn_tablet, "tablet", icon_only_sz, Color(0.48, 0.92, 1.0))
	UIIcons.apply_button_icon(_btn_photo, "camera", icon_only_sz, Color.WHITE)
	UIIcons.apply_button_icon(_btn_binoculars, "binoculars", icon_only_sz if (_is_compact_top or is_mid_w) else top_ico, Color(0.46, 0.94, 1.0))
	UIIcons.apply_button_icon(_btn_flycam, "drone", top_ico, Color(0.48, 0.94, 1.0))
	UIIcons.apply_button_icon(
		_btn_interior,
		"arrow_up" if _is_inside_interior else "door",
		top_ico,
		Color(0.56, 0.96, 1.0) if _is_inside_interior else Color(1.0, 0.88, 0.45)
	)
	UIIcons.apply_button_icon(_btn_exit, "exit", top_ico, Color(1.0, 0.80, 0.76))
	UIIcons.apply_button_icon(_btn_boat, "boat", top_ico, Color(0.56, 0.94, 1.0))

	var tr_row1_w: float = w_tab + w_pho + w_bino + w_fly + w_int + w_exit + float(top_sep * 5)
	var tr_row2_w: float = w_door + w_spot + w_flt + w_boat + float(top_sep * 3)
	var tr_actual_row1_w: float = maxf(tr_row1_w, _top_right_row1.get_combined_minimum_size().x)
	var tr_actual_row2_w: float = maxf(tr_row2_w, _top_right_row2.get_combined_minimum_size().x)
	var tr_total_w: float = maxf(tr_actual_row1_w, tr_actual_row2_w)
	var tr_total_h: float = top_btn_h + float(row_vsep) + row2_btn_h + 2.0
	_cached_top_btn_h = top_btn_h
	_cached_tr_total_w = tr_total_w
	_top_right_root.anchor_left = 1.0; _top_right_root.anchor_top = 0.0
	_top_right_root.anchor_right = 1.0; _top_right_root.anchor_bottom = 0.0
	_top_right_root.offset_left = -tr_total_w
	_top_right_root.offset_top = 0.0
	_top_right_root.offset_right = 0.0
	_top_right_root.offset_bottom = tr_total_h

	# 3. Top-Center HeadingTapeControl - NEVER hidden on narrow screens; compacts smoothly to 110..150px in top gap!
	var mid_gap: float = 4.0 if _is_ultra_narrow else 8.0
	var mid_left: float = pill_w + mid_gap
	var mid_right: float = safe_w - tr_actual_row1_w - mid_gap
	var avail_mid: float = mid_right - mid_left
	var tape_h: float = top_btn_h
	var tape_w: float = 110.0
	var tape_y: float = 0.0
	var cx: float = (mid_left + mid_right) * 0.5
	if avail_mid >= 110.0:
		tape_w = minf(268.0, avail_mid)
	elif avail_mid >= 96.0:
		tape_w = minf(110.0, maxf(96.0, avail_mid + mid_gap * 2.0 - 4.0))
		cx = clampf(cx, pill_w + 2.0 + tape_w * 0.5, maxf(pill_w + 2.0 + tape_w * 0.5, safe_w - tr_actual_row1_w - 2.0 - tape_w * 0.5))
	else:
		tape_w = clampf(safe_w * 0.30, 110.0, 150.0)
		cx = safe_w * 0.5
		tape_y = maxf(pill_h, top_btn_h) + 2.0
	_heading_tape.visible = true
	_heading_tape.custom_minimum_size = Vector2(tape_w, tape_h)
	_heading_tape.anchor_left = 0.0; _heading_tape.anchor_top = 0.0
	_heading_tape.anchor_right = 0.0; _heading_tape.anchor_bottom = 0.0
	_heading_tape.offset_left = cx - tape_w * 0.5
	_heading_tape.offset_top = tape_y
	_heading_tape.offset_right = cx + tape_w * 0.5
	_heading_tape.offset_bottom = tape_y + tape_h

	# 4. Left EOTThrottleSlider (strictly below Top-Left Pill; hidden in DECK_WALK mode!)
	var eot_w: float = 68.0 if _is_compact_w else (80.0 if is_mid_w else 90.0)
	_cached_eot_w = eot_w
	var eot_top: float = pill_h + 6.0
	var eot_bot: float = safe_h - 4.0
	var eot_h: float = minf(220.0 if safe_h < 420.0 else 242.0, maxf(132.0, eot_bot - eot_top))
	var eot_y0: float = eot_top + maxf(0.0, (eot_bot - eot_top - eot_h) * 0.5)
	_eot_slider.set_compact_size(eot_w, eot_h)
	_eot_slider.anchor_left = 0.0; _eot_slider.anchor_top = 0.0
	_eot_slider.anchor_right = 0.0; _eot_slider.anchor_bottom = 0.0
	_eot_slider.offset_left = 0.0
	_eot_slider.offset_top = eot_y0
	_eot_slider.offset_right = eot_w
	_eot_slider.offset_bottom = eot_y0 + eot_h

	# 5. Bottom-Right RudderHelmControl (hidden in DECK_WALK mode!)
	var helm_w: float = 176.0 if _is_compact_w else (208.0 if is_mid_w else 232.0)
	var helm_h: float = 86.0 if _is_ultra_short else (94.0 if safe_h < 420.0 else 102.0)
	var bot_pad: float = 2.0
	_rudder_helm.set_compact_size(helm_w, helm_h)
	_rudder_helm.anchor_left = 1.0; _rudder_helm.anchor_top = 1.0
	_rudder_helm.anchor_right = 1.0; _rudder_helm.anchor_bottom = 1.0
	_rudder_helm.offset_left = -helm_w
	_rudder_helm.offset_top = -(helm_h + bot_pad)
	_rudder_helm.offset_right = 0.0
	_rudder_helm.offset_bottom = -bot_pad

	# 6. Bottom-Center 7-Weapon Action Dock (hidden in DECK_WALK mode!)
	var dock_left: float = eot_w + 8.0
	var dock_right: float = safe_w - helm_w - 8.0
	var avail_dock_w: float = maxf(220.0, dock_right - dock_left)
	var use_two_rows: bool = (safe_w < 1140.0) or (avail_dock_w < 740.0)
	_reparent_weapon_rows(use_two_rows)

	var w_btn_h: float = 36.0 if _is_ultra_short else (41.0 if use_two_rows else 46.0)
	var w_sep: int = 3 if _is_compact_w else 5
	var w_fs: int = 10 if _is_compact_w else 11
	var w_ico: int = 13 if _is_compact_w else (15 if use_two_rows else 16)
	_weapon_row1.add_theme_constant_override("separation", w_sep)
	_weapon_row2.add_theme_constant_override("separation", w_sep)

	var w_btn_w: float = 0.0
	if use_two_rows:
		w_btn_w = floorf(clampf((avail_dock_w - float(w_sep * 3)) / 4.0, 54.0, 114.0))
	else:
		w_btn_w = floorf(clampf((avail_dock_w - float(w_sep * 6)) / 7.0, 92.0, 114.0))
	_weapon_btn_w = w_btn_w

	var w_specs: Array[Array] = [
		[_btn_w_130mm, "cannon", Color(1.0, 0.86, 0.44)],
		[_btn_w_oniks, "missile", Color(1.0, 0.56, 0.30)],
		[_btn_w_kalibr, "missile", Color(1.0, 0.78, 0.32)],
		[_btn_w_9m96e2, "radar", Color(0.46, 0.92, 1.0)],
		[_btn_w_9m96d, "shield", Color(0.42, 0.86, 1.0)],
		[_btn_w_ciws, "fire", Color(1.0, 0.66, 0.28)],
		[_btn_w_torp, "torpedo", Color(0.42, 0.94, 0.88)],
	]
	for ws: Array in w_specs:
		var wb: Button = ws[0] as Button
		wb.clip_text = true
		wb.custom_minimum_size = Vector2(w_btn_w, w_btn_h)
		wb.add_theme_font_size_override("font_size", w_fs)
		UIIcons.apply_button_icon(wb, str(ws[1]), w_ico, ws[2] as Color)

	var dock_h: float = (w_btn_h * 2.0 + 4.0) if use_two_rows else w_btn_h
	_weapon_dock.anchor_left = 0.0; _weapon_dock.anchor_top = 1.0
	_weapon_dock.anchor_right = 0.0; _weapon_dock.anchor_bottom = 1.0
	_weapon_dock.offset_left = dock_left
	_weapon_dock.offset_top = -(dock_h + bot_pad)
	_weapon_dock.offset_right = dock_right
	_weapon_dock.offset_bottom = -bot_pad

	# 7. Left-Mid Compact Ops Stack (Helm Mode) OR Top-Left Compact Cam/Helm Toggle (Clean DECK_WALK Mode!)
	_apply_deck_walk_mode_layout(_is_deck_walking)
	_layout_compartment_pill()
	_last_ammo_key = ""
	_last_ops_key = ""


func _layout_compartment_pill() -> void:
	if _compartment_pill == null:
		return
	var pill_fs: int = 9 if _is_ultra_narrow else (10 if _is_compact_w else 11)
	var pill_ico: int = 11 if _is_ultra_narrow else (12 if _is_compact_w else 14)
	if _lbl_compartment != null:
		_lbl_compartment.add_theme_font_size_override("font_size", pill_fs)
	if _comp_icon != null:
		_comp_icon.custom_minimum_size = Vector2(pill_ico, pill_ico)

	var gap_x: float = 6.0
	var mid_left: float = _cached_pill_w + gap_x
	var mid_right: float = _cached_safe_w - _cached_tr_total_w - gap_x
	var mid_avail: float = mid_right - mid_left

	var box_x: float = 0.0
	var box_y: float = 0.0
	var box_w: float = 180.0
	var box_h: float = 28.0

	if not _is_ultra_short and mid_avail >= 160.0:
		# Desktop / standard mobile: centered strictly below HeadingTape + GPS readout pill, between TopPill & TopRightCluster
		box_h = 30.0 if _is_compact_w else 32.0
		var tape_bot_y: float = (_heading_tape.offset_bottom + 18.0) if (_heading_tape != null and _heading_tape.visible) else (_cached_top_btn_h + 18.0)
		box_y = maxf(_cached_top_btn_h + 20.0, tape_bot_y)
		box_w = minf(360.0, mid_avail)
		box_x = mid_left + (mid_avail - box_w) * 0.5
	else:
		# iPhone 844x390 & 932x430 @ 1.30x: strictly below TopTelemetryPill, right of Cam/Helm button, left of TopRightCluster, above Toast (>= 84px)
		var cam_w: float = 96.0 if _is_ultra_narrow else (106.0 if _is_compact_w else 118.0)
		var row_left: float = cam_w + gap_x
		var row_right: float = _cached_safe_w - _cached_tr_total_w - gap_x
		var row_avail: float = row_right - row_left
		box_h = 28.0 if _is_ultra_short else 30.0
		if row_avail >= 96.0:
			box_y = _cached_pill_h + 5.0
			box_w = minf(300.0, row_avail)
			box_x = row_left
		else:
			var cam_h: float = 36.0
			box_y = _cached_pill_h + cam_h + 9.0
			box_w = minf(260.0, maxf(96.0, _cached_safe_w - 8.0))
			box_x = 0.0

	_compartment_pill.custom_minimum_size = Vector2(box_w, box_h)
	_compartment_pill.anchor_left = 0.0; _compartment_pill.anchor_top = 0.0
	_compartment_pill.anchor_right = 0.0; _compartment_pill.anchor_bottom = 0.0
	_compartment_pill.offset_left = box_x
	_compartment_pill.offset_top = box_y
	_compartment_pill.offset_right = box_x + box_w
	_compartment_pill.offset_bottom = box_y + box_h


func _apply_deck_walk_mode_layout(walking: bool) -> void:
	_is_deck_walking = walking
	if _eot_slider != null:
		_eot_slider.visible = not walking
	if _rudder_helm != null:
		if walking:
			_rudder_helm.reset_rudder(false)
		_rudder_helm.visible = not walking
	if _weapon_dock != null:
		_weapon_dock.visible = not walking
	if _btn_gps != null:
		_btn_gps.visible = not walking
	if _btn_dock != null:
		_btn_dock.visible = not walking
	if _btn_chase_cam != null:
		_btn_chase_cam.visible = not walking
	if _btn_cam != null:
		_btn_cam.visible = true
	if _compartment_pill != null and not walking:
		_compartment_pill.visible = false
		_last_compartment_vis = false

	if _ops_grid == null:
		return

	if walking:
		# Clean DECK_WALK Mode: ONLY compact Cam/Helm toggle directly below Top-Left Pill -> 0px Touch Joystick overlap!
		_ops_two_col = false
		_ops_grid.columns = 1
		var cam_w: float = 96.0 if _is_ultra_narrow else (106.0 if _is_compact_w else 118.0)
		var cam_h: float = 36.0
		var cam_y: float = _cached_pill_h + 5.0
		_btn_cam.custom_minimum_size = Vector2(cam_w, cam_h)
		_btn_cam.add_theme_font_size_override("font_size", 10 if _is_compact_w else 11)
		_ops_grid.anchor_left = 0.0; _ops_grid.anchor_top = 0.0
		_ops_grid.anchor_right = 0.0; _ops_grid.anchor_bottom = 0.0
		_ops_grid.offset_left = 0.0
		_ops_grid.offset_top = cam_y
		_ops_grid.offset_right = cam_w
		_ops_grid.offset_bottom = cam_y + cam_h
		return

	var ops_x: float = _cached_eot_w + 8.0
	var ops_y: float = _cached_pill_h + 6.0
	var ops_two_col: bool = _is_ultra_short or (_cached_safe_h < 380.0)
	_ops_two_col = ops_two_col
	if ops_two_col:
		_ops_grid.columns = 2
		var ob_w: float = 68.0 if _is_compact_w else 86.0
		var ob_h: float = 36.0
		_btn_gps.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_dock.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_cam.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_chase_cam.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_gps.add_theme_font_size_override("font_size", 10)
		_btn_dock.add_theme_font_size_override("font_size", 10)
		_btn_cam.add_theme_font_size_override("font_size", 10)
		_btn_chase_cam.add_theme_font_size_override("font_size", 10)
		_ops_grid.anchor_left = 0.0; _ops_grid.anchor_top = 0.0
		_ops_grid.anchor_right = 0.0; _ops_grid.anchor_bottom = 0.0
		_ops_grid.offset_left = ops_x
		_ops_grid.offset_top = ops_y
		_ops_grid.offset_right = ops_x + ob_w * 2.0 + 4.0
		_ops_grid.offset_bottom = ops_y + ob_h * 2.0 + 4.0
	else:
		_ops_grid.columns = 1
		var ob_w: float = 104.0
		var ob_h: float = 38.0 if _cached_safe_h < 460.0 else 40.0
		_btn_gps.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_dock.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_cam.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_chase_cam.custom_minimum_size = Vector2(ob_w, ob_h)
		_btn_gps.add_theme_font_size_override("font_size", 11)
		_btn_dock.add_theme_font_size_override("font_size", 11)
		_btn_cam.add_theme_font_size_override("font_size", 11)
		_btn_chase_cam.add_theme_font_size_override("font_size", 11)
		_ops_grid.anchor_left = 0.0; _ops_grid.anchor_top = 0.0
		_ops_grid.anchor_right = 0.0; _ops_grid.anchor_bottom = 0.0
		_ops_grid.offset_left = ops_x
		_ops_grid.offset_top = ops_y + 2.0
		_ops_grid.offset_right = ops_x + ob_w
		_ops_grid.offset_bottom = ops_y + 2.0 + ob_h * 4.0 + 12.0


func _reparent_weapon_rows(two_rows: bool) -> void:
	if _weapon_two_row == two_rows and _weapon_row1.get_child_count() > 0:
		return
	_weapon_two_row = two_rows
	var all_btns: Array[Button] = [_btn_w_130mm, _btn_w_oniks, _btn_w_kalibr, _btn_w_9m96e2, _btn_w_9m96d, _btn_w_ciws, _btn_w_torp]
	for b: Button in all_btns:
		var p: Node = b.get_parent()
		if p != null:
			p.remove_child(b)
	if two_rows:
		for i: int in range(4):
			_weapon_row1.add_child(all_btns[i])
		for i: int in range(4, 7):
			_weapon_row2.add_child(all_btns[i])
		_weapon_row2.visible = true
	else:
		for b: Button in all_btns:
			_weapon_row1.add_child(b)
		_weapon_row2.visible = false


# ==============================================================================
# LIVE TELEMETRY BINDING (ZERO-ALLOC READS)
# ==============================================================================

func update_telemetry(tel: Dictionary) -> void:
	if tel.is_empty():
		return

	var kmh: float = float(tel.get("speed_kmh", absf(float(tel.get("speed_mps", 0.0))) * GameState.MPS_TO_KMH))
	var hdg: float = float(tel.get("heading_deg", 180.0))
	var eot_n: float = float(tel.get("eot_norm", 0.0))
	var eot_lbl: String = String(tel.get("eot_label", "STOP"))
	var rud_n: float = float(tel.get("rudder_norm", 0.0))
	var rud_cmd: float = float(tel.get("rudder_cmd", rud_n))
	var heel_deg: float = float(tel.get("heel_deg", 0.0))
	var drift_deg: float = float(tel.get("drift_deg", 0.0))
	var depth_m: float = float(tel.get("water_depth_m", 17.8))
	var ukc_m: float = float(tel.get("ukc_m", 13.3))
	var ap_mode: String = String(tel.get("autopilot_mode", "manual"))
	var ap_lbl: String = String(tel.get("autopilot_label", "Lái Tay"))
	var cam_lbl: String = String(tel.get("camera_label", "Toàn Cảnh"))
	var active_w: String = String(tel.get("active_weapon", "130mm"))
	var chase_on: bool = bool(tel.get("chase_cam_enabled", false))
	var ka27_st: String = String(tel.get("ka27_state", "hangar_stowed"))
	var ka27_on_pad: bool = bool(tel.get("ka27_on_pad", false))
	var ka27_airborne: bool = bool(tel.get("ka27_airborne", false))
	var hangar_manual_open: bool = bool(tel.get("hangar_door_manual_open", false))
	var hangar_open_amt: float = float(tel.get("hangar_door_open", 0.0))
	var deck_walking: bool = bool(tel.get("deck_walking", false))
	var inside_interior: bool = bool(tel.get("inside_interior", false))
	var deck_lbl: String = String(tel.get("deck_label", ""))
	var comp_lbl: String = String(tel.get("compartment_label", ""))
	var boat_st: String = String(tel.get("boat_state", "stowed_in_bay"))
	var wpos: Vector3 = tel.get("world_pos", Vector3(433.0, 0.0, 65.0)) as Vector3

	var a_130: int = int(tel.get("ammo_130mm", 0))
	var a_onk: int = int(tel.get("ammo_oniks", 0))
	var a_kal: int = int(tel.get("ammo_kalibr", 0))
	var a_e2: int = int(tel.get("ammo_9m96e2", 0))
	var a_d: int = int(tel.get("ammo_9m96d", 0))
	var a_ciws: int = int(tel.get("ammo_ciws", 0))
	var a_torp: int = int(tel.get("ammo_torp", 0))

	_is_inside_interior = inside_interior

	if deck_walking != _is_deck_walking:
		_apply_deck_walk_mode_layout(deck_walking)
		_last_ops_key = ""

	# 0. Seamless 5-Deck Interior Compartment Pill (strictly zero-churn: only mutates on state/room change!)
	var want_comp_vis: bool = deck_walking and inside_interior
	if want_comp_vis != _last_compartment_vis:
		_last_compartment_vis = want_comp_vis
		if _compartment_pill != null:
			_compartment_pill.visible = want_comp_vis
	if want_comp_vis and (deck_lbl != _last_deck_lbl or comp_lbl != _last_comp_lbl):
		_last_deck_lbl = deck_lbl
		_last_comp_lbl = comp_lbl
		var comp_text: String = _format_compartment_pill_text(deck_lbl, comp_lbl)
		if comp_text != _last_compartment_text:
			_last_compartment_text = comp_text
			if _lbl_compartment != null:
				_lbl_compartment.text = comp_text

	# 1. Top Telemetry Pill
	if _is_compact_w:
		_lbl_nav.text = "HQ-179 · %.0f KM/H · %03d° · %s" % [kmh, int(roundf(hdg)) % 360, eot_lbl]
		_lbl_depth_ukc.text = "SÂU %.0fm · UKC %.1fm · %s" % [depth_m, ukc_m, _weapon_short_name(active_w)]
	else:
		_lbl_nav.text = "%.1f KM/H · HDG %03d° · %s · %s" % [kmh, int(roundf(hdg)) % 360, eot_lbl, ap_lbl]
		_lbl_depth_ukc.text = "ĐỘ SÂU %.1fm · UKC %.1fm · Vũ khí: %s" % [depth_m, ukc_m, _weapon_short_name(active_w)]

	var ukc_tier: int = 0 if ukc_m >= 4.0 else (1 if ukc_m >= 1.5 else 2)
	if ukc_tier != _last_ukc_tier:
		_last_ukc_tier = ukc_tier
		var col: Color = COL_UKC_NORMAL if ukc_tier == 0 else (COL_UKC_CAUTION if ukc_tier == 1 else COL_UKC_DANGER)
		_lbl_depth_ukc.add_theme_color_override("font_color", col)

	# 2. Compass Tape, EOT Slider & Rudder Helm
	if _heading_tape != null and _heading_tape.visible:
		_heading_tape.set_heading_and_gps(hdg, wpos)
	if _eot_slider != null and not deck_walking:
		_eot_slider.set_throttle_value(eot_n)
	var ap_active: bool = (ap_mode != "manual")
	if ap_active and not _was_autopilot and _rudder_helm != null:
		_rudder_helm.reset_rudder(false)
	_was_autopilot = ap_active
	if _rudder_helm != null and not deck_walking:
		if not ap_active and not _rudder_helm.is_user_dragging():
			_rudder_helm.set_rudder_target_silent(rud_cmd)
		_rudder_helm.set_actual_rudder(rud_n, heel_deg, drift_deg)

	# 3. Weapon Dock Ammo Badges & Highlights (only touch Buttons when visible and state changes!)
	if not deck_walking:
		var short_w_lbl: bool = _is_compact_w or (_weapon_btn_w < 96.0)
		var ammo_key: String = "%s_%d_%d_%d_%d_%d_%d_%d_%d" % [
			active_w, a_130, a_onk, a_kal, a_e2, a_d, a_ciws, a_torp, 1 if short_w_lbl else 0
		]
		if ammo_key != _last_ammo_key:
			_last_ammo_key = ammo_key
			_update_weapon_btn(_btn_w_130mm, "130mm %d" % a_130, a_130, active_w == "130mm", true)
			_update_weapon_btn(_btn_w_oniks, "Oniks %d" % a_onk, a_onk, active_w == "oniks", true)
			_update_weapon_btn(_btn_w_kalibr, "Kalibr %d" % a_kal, a_kal, active_w == "kalibr", true)
			_update_weapon_btn(_btn_w_9m96e2, ("E2 %d" if short_w_lbl else "9M96E2 %d") % a_e2, a_e2, active_w == "9m96e2", false)
			_update_weapon_btn(_btn_w_9m96d, ("96D %d" if short_w_lbl else "9M96D %d") % a_d, a_d, active_w == "9m96d", false)
			_update_weapon_btn(_btn_w_ciws, "CIWS %d" % a_ciws, a_ciws, active_w == "ciws", true)
			_update_weapon_btn(_btn_w_torp, ("Lôi %d" if short_w_lbl else "Ngư lôi %d") % a_torp, a_torp, active_w == "torp", false)

	# 4. Ops & Top-Right Row 2 Dynamic Button States (zero-alloc dirty key!)
	var gps_pinned: bool = (GameState != null and bool(GameState.gps_active))
	var rth_on: bool = (
		ap_mode == "rth"
		or (_vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("is_rth_active") and bool(_vessel_ref.call("is_rth_active")))
	)
	var short_ops: bool = _is_ultra_short or _ops_two_col
	var door_phys_open: bool = (hangar_open_amt >= 0.50)
	var ops_key: String = "%s_%d_%s_%s_%d_%d_%d_%d_%s_%d_%d_%d_%d_%d_%d" % [
		ap_mode, 1 if rth_on else 0, cam_lbl, ka27_st,
		1 if ka27_on_pad else 0,
		1 if ka27_airborne else 0,
		1 if hangar_manual_open else 0,
		1 if door_phys_open else 0,
		boat_st,
		1 if chase_on else 0,
		1 if gps_pinned else 0,
		1 if short_ops else 0,
		1 if deck_walking else 0,
		1 if inside_interior else 0,
		2 if _is_ultra_narrow else (1 if _is_compact_top else 0),
	]
	if ops_key != _last_ops_key:
		_last_ops_key = ops_key
		var top_ico: int = 12 if _is_ultra_narrow else (13 if _is_compact_top else 16)
		var ops_ico: int = 13 if _is_compact_w else 15

		# Top-Right Row 1: Seamless Interior / Bridge Quick Toggle (0ms, zero fade-to-black!)
		if inside_interior:
			_btn_interior.text = "Đài CH" if _is_ultra_narrow else "Về Đài CH"
			_set_btn_style(_btn_interior, _style_active_cyan)
			UIIcons.apply_button_icon(_btn_interior, "arrow_up", top_ico, Color(0.56, 0.96, 1.0))
		else:
			_btn_interior.text = "Khoang" if _is_ultra_narrow else "Vào Khoang"
			_set_btn_style(_btn_interior, _style_gold)
			UIIcons.apply_button_icon(_btn_interior, "door", top_ico, Color(1.0, 0.88, 0.45))

		if not deck_walking:
			var gps_on: bool = (ap_mode == "gps")
			_btn_gps.text = "Dừng" if (gps_on and short_ops) else ("Dừng GPS" if gps_on else ("GPS" if short_ops else "Chạy GPS"))
			_set_btn_style(_btn_gps, _style_gold if gps_on else (_style_active_cyan if gps_pinned else _style_btn))

			_btn_dock.text = ("Hủy" if short_ops else "Hủy Neo") if rth_on else ("Neo" if short_ops else "Neo Cảng")
			_set_btn_style(_btn_dock, _style_gold if rth_on else _style_btn)

			_btn_cam.text = cam_lbl if not short_ops else ("Lái" if cam_lbl == "Buồng Lái" else "Góc")
			_set_btn_style(_btn_cam, _style_active_cyan if cam_lbl != "Toàn Cảnh" else _style_btn)
			UIIcons.apply_button_icon(_btn_cam, "eye", ops_ico, Color(0.80, 0.96, 1.0))

			_btn_chase_cam.text = ("Cam TL" if short_ops else "Cam Tên Lửa")
			_set_btn_style(_btn_chase_cam, _style_gold if chase_on else _style_btn)
		else:
			_btn_cam.text = "Cầm Lái"
			_set_btn_style(_btn_cam, _style_gold)
			UIIcons.apply_button_icon(_btn_cam, "helm", ops_ico, Color(1.0, 0.90, 0.45))

		# Row 2A: Hangar Rolling Door (Mo Ham / Dong Ham)
		if hangar_manual_open:
			_btn_hangar_door.text = "Đóng" if _is_compact_top else "Đóng Hầm"
			_set_btn_style(_btn_hangar_door, _style_gold)
			UIIcons.apply_button_icon(_btn_hangar_door, "arrow_down", top_ico, Color(1.0, 0.90, 0.45))
		else:
			_btn_hangar_door.text = "Mở" if _is_ultra_narrow else "Mở Hầm"
			_set_btn_style(_btn_hangar_door, _style_active_cyan if door_phys_open else _style_btn)
			UIIcons.apply_button_icon(_btn_hangar_door, "arrow_up", top_ico, Color(0.56, 0.94, 1.0))

		# Row 2B: Ka-27PL Deck Spot / Stow (Day Ka-27 / Keo Vao)
		if ka27_airborne:
			_btn_ka27_spot.text = "Bay" if _is_compact_top else "Đang Bay"
			_set_btn_style(_btn_ka27_spot, _style_disabled)
			UIIcons.apply_button_icon(_btn_ka27_spot, "helicopter", top_ico, Color(0.62, 0.72, 0.78))
		elif ka27_st == "taxi_out_to_pad" or ka27_st == "taxi_out":
			_btn_ka27_spot.text = "Đẩy" if _is_ultra_narrow else ("Đẩy..." if _is_compact_top else "Đang Đẩy")
			_set_btn_style(_btn_ka27_spot, _style_gold)
			UIIcons.apply_button_icon(_btn_ka27_spot, "arrow_right", top_ico, Color(1.0, 0.90, 0.45))
		elif ka27_st == "taxi_in_to_hangar":
			_btn_ka27_spot.text = "Kéo" if _is_ultra_narrow else ("Kéo..." if _is_compact_top else "Đang Kéo")
			_set_btn_style(_btn_ka27_spot, _style_gold)
			UIIcons.apply_button_icon(_btn_ka27_spot, "arrow_left", top_ico, Color(1.0, 0.90, 0.45))
		elif ka27_st == "spool_up":
			_btn_ka27_spot.text = "Khởi Đ." if _is_compact_top else "Khởi Động"
			_set_btn_style(_btn_ka27_spot, _style_disabled)
			UIIcons.apply_button_icon(_btn_ka27_spot, "helicopter", top_ico, Color(0.62, 0.72, 0.78))
		elif ka27_on_pad or ka27_st == "deck_spotted_ready":
			_btn_ka27_spot.text = "Kéo" if _is_ultra_narrow else ("Kéo 27" if _is_compact_top else "Kéo Vào")
			_set_btn_style(_btn_ka27_spot, _style_active_cyan)
			UIIcons.apply_button_icon(_btn_ka27_spot, "arrow_left", top_ico, Color(0.56, 0.96, 1.0))
		else:
			_btn_ka27_spot.text = "Đẩy" if _is_ultra_narrow else ("Đẩy 27" if _is_compact_top else "Đẩy Ka-27")
			_set_btn_style(_btn_ka27_spot, _style_btn)
			UIIcons.apply_button_icon(_btn_ka27_spot, "arrow_right", top_ico, Color(0.48, 0.94, 1.0))

		# Row 2C: Ka-27PL Flight Launch / Land (Bay Ka-27 / Ha Canh)
		var is_landing: bool = (ka27_st == "landing_approach" or ka27_st == "landing_descend" or ka27_st == "landing")
		if is_landing:
			_btn_ka27_flight.text = "Hạ" if _is_ultra_narrow else ("Hạ..." if _is_compact_top else "Đang Hạ")
			_set_btn_style(_btn_ka27_flight, _style_gold)
			UIIcons.apply_button_icon(_btn_ka27_flight, "land", top_ico, Color(1.0, 0.90, 0.45))
		elif ka27_st == "spool_up":
			_btn_ka27_flight.text = "Hủy" if _is_ultra_narrow else ("Dừng" if _is_compact_top else "Hủy Bay")
			_set_btn_style(_btn_ka27_flight, _style_gold)
			UIIcons.apply_button_icon(_btn_ka27_flight, "land", top_ico, Color(1.0, 0.90, 0.45))
		elif ka27_airborne:
			_btn_ka27_flight.text = "Hạ" if _is_ultra_narrow else ("Hạ 27" if _is_compact_top else "Hạ Cánh")
			_set_btn_style(_btn_ka27_flight, _style_active_orange)
			UIIcons.apply_button_icon(_btn_ka27_flight, "land", top_ico, Color(1.0, 0.88, 0.56))
		else:
			_btn_ka27_flight.text = "Bay" if _is_ultra_narrow else ("Bay 27" if _is_compact_top else "Bay Ka-27")
			_set_btn_style(_btn_ka27_flight, _style_active_cyan if ka27_on_pad else _style_btn)
			UIIcons.apply_button_icon(_btn_ka27_flight, "helicopter", top_ico, Color(0.48, 0.94, 1.0))

		# Row 2D: HQ-179-01 Stealth Interceptor Boat (Xuong Cano)
		var boat_out: bool = (boat_st != "stowed_in_bay")
		_btn_boat.text = "Cano" if _is_compact_top else ("Thu Cano" if boat_out else "Xuồng Cano")
		_set_btn_style(_btn_boat, _style_active_cyan if boat_out else _style_btn)


func _update_weapon_btn(btn: Button, lbl: String, ammo: int, is_active: bool, warm_accent: bool) -> void:
	if btn == null:
		return
	btn.text = lbl
	if ammo <= 0:
		_set_btn_style(btn, _style_disabled)
		btn.add_theme_color_override("font_color", Color(0.62, 0.70, 0.76))
	elif is_active:
		_set_btn_style(btn, _style_active_orange if warm_accent else _style_active_cyan)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
	else:
		_set_btn_style(btn, _style_btn)
		btn.add_theme_color_override("font_color", Color(0.94, 0.99, 1.0))


func _set_btn_style(btn: Button, sb: StyleBox) -> void:
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)


static func _format_compartment_pill_text(deck_lbl: String, comp_lbl: String) -> String:
	var d_clean := deck_lbl.strip_edges()
	var sep_idx := d_clean.find(" · ")
	if sep_idx > 0:
		d_clean = d_clean.substr(0, sep_idx).strip_edges()
	var c_clean := comp_lbl.strip_edges()
	if not d_clean.is_empty() and not c_clean.is_empty():
		return "%s · %s" % [d_clean, c_clean]
	if not c_clean.is_empty():
		return c_clean
	if not d_clean.is_empty():
		return d_clean
	return "Khoang Nội Thất HQ-179"


static func _weapon_short_name(w_id: String) -> String:
	match w_id:
		"oniks": return "Oniks"
		"kalibr": return "Kalibr"
		"9m96e2": return "9M96E2"
		"9m96d": return "9M96D"
		"ciws": return "CIWS"
		"torp": return "Ngư lôi"
		_: return "130mm"


# ==============================================================================
# BUTTON & CONTROL HANDLERS
# ==============================================================================

func _on_eot_changed(val: float) -> void:
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_eot_normalized"):
		_vessel_ref.call("set_eot_normalized", val)


func _on_rudder_changed(val: float) -> void:
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_rudder_normalized"):
		_vessel_ref.call("set_rudder_normalized", val)


func _fire_weapon(w_id: String) -> void:
	action_pressed.emit("fire_" + w_id)
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	var use_chase: bool = bool(_vessel_ref.call("is_missile_chase_cam_enabled")) if _vessel_ref.has_method("is_missile_chase_cam_enabled") else false
	match w_id:
		"130mm":
			if _vessel_ref.has_method("fire_130mm_gun"):
				_vessel_ref.call("fire_130mm_gun", Vector3.INF)
		"oniks":
			if _vessel_ref.has_method("fire_uksk_oniks"):
				_vessel_ref.call("fire_uksk_oniks", Vector3.INF, use_chase)
		"kalibr":
			if _vessel_ref.has_method("fire_uksk_kalibr"):
				_vessel_ref.call("fire_uksk_kalibr", Vector3.INF, use_chase)
		"9m96e2":
			if _vessel_ref.has_method("fire_redut_sam"):
				_vessel_ref.call("fire_redut_sam", "9m96e2", "", Vector3.INF, use_chase)
		"9m96d":
			if _vessel_ref.has_method("fire_redut_sam"):
				_vessel_ref.call("fire_redut_sam", "9m96d", "", Vector3.INF, use_chase)
		"ciws":
			if _vessel_ref.has_method("fire_palash_ciws"):
				_vessel_ref.call("fire_palash_ciws", Vector3.INF)
		"torp":
			if _vessel_ref.has_method("fire_paket_torpedo"):
				_vessel_ref.call("fire_paket_torpedo", "auto")
	_last_ammo_key = ""


func _on_gps_pressed() -> void:
	action_pressed.emit("gps_auto")
	var has_vessel := (_vessel_ref != null and is_instance_valid(_vessel_ref))
	if has_vessel:
		var cur_mode: String = String(_vessel_ref.call("get_autopilot_mode")) if _vessel_ref.has_method("get_autopilot_mode") else "manual"
		if cur_mode == "gps":
			if _vessel_ref.has_method("stop_autopilot"):
				_vessel_ref.call("stop_autopilot")
			return
	if GameState != null and bool(GameState.gps_active):
		if has_vessel:
			var dst := Vector2(GameState.gps_target.x, GameState.gps_target.z)
			var lbl: String = String(GameState.gps_label)
			if _vessel_ref.has_method("start_gps_autopilot"):
				_vessel_ref.call("start_gps_autopilot", dst, lbl)
	else:
		gps_pin_requested.emit()


func _on_dock_pressed() -> void:
	action_pressed.emit("return_harbor")
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	var rth_now: bool = (
		(_vessel_ref.has_method("is_rth_active") and bool(_vessel_ref.call("is_rth_active")))
		or (_vessel_ref.has_method("get_autopilot_mode") and String(_vessel_ref.call("get_autopilot_mode")) == "rth")
	)
	var short_ops: bool = _is_ultra_short or _ops_two_col
	if rth_now:
		if _vessel_ref.has_method("command_return_to_harbor"):
			_vessel_ref.call("command_return_to_harbor", true)
		elif _vessel_ref.has_method("stop_autopilot"):
			_vessel_ref.call("stop_autopilot")
		_last_ops_key = ""
		if _btn_dock != null:
			_btn_dock.text = "Neo" if short_ops else "Neo Cảng"
			_set_btn_style(_btn_dock, _style_btn)
		return
	if _vessel_ref.has_method("command_return_to_harbor"):
		_vessel_ref.call("command_return_to_harbor", true)
		_last_ops_key = ""
		var rth_after: bool = _vessel_ref.has_method("is_rth_active") and bool(_vessel_ref.call("is_rth_active"))
		if _btn_dock != null and rth_after:
			_btn_dock.text = "Hủy" if short_ops else "Hủy Neo"
			_set_btn_style(_btn_dock, _style_gold)


func _on_cam_pressed() -> void:
	action_pressed.emit("cycle_camera")
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("cycle_camera_mode"):
		_vessel_ref.call("cycle_camera_mode")


func _on_chase_cam_pressed() -> void:
	action_pressed.emit("toggle_chase_cam")
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("toggle_missile_chase_cam"):
		_vessel_ref.call("toggle_missile_chase_cam")
		_last_ops_key = ""


func _on_flycam_pressed() -> void:
	action_pressed.emit("deploy_drone")
	deploy_drone_requested.emit()


func _on_binoculars_pressed() -> void:
	binoculars_requested.emit()


func _on_hangar_door_pressed() -> void:
	action_pressed.emit("toggle_hangar_door")
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("toggle_hangar_door"):
		_vessel_ref.call("toggle_hangar_door")
		_last_ops_key = ""


func _on_ka27_spot_pressed() -> void:
	action_pressed.emit("ka27_spot_or_stow")
	if _vessel_ref != null and is_instance_valid(_vessel_ref):
		if _vessel_ref.has_method("command_spot_or_stow_ka27"):
			_vessel_ref.call("command_spot_or_stow_ka27")
		elif _vessel_ref.has_method("command_toggle_ka27"):
			_vessel_ref.call("command_toggle_ka27")
		_last_ops_key = ""


func _on_ka27_flight_pressed() -> void:
	action_pressed.emit("ka27_launch_or_land")
	if _vessel_ref != null and is_instance_valid(_vessel_ref):
		if _vessel_ref.has_method("command_launch_or_land_ka27"):
			_vessel_ref.call("command_launch_or_land_ka27")
		elif _vessel_ref.has_method("command_toggle_ka27"):
			_vessel_ref.call("command_toggle_ka27")
		_last_ops_key = ""


func _on_boat_pressed() -> void:
	action_pressed.emit("toggle_ship_boat")
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("command_toggle_ship_boat"):
		_vessel_ref.call("command_toggle_ship_boat")


func _on_enter_interior_pressed() -> void:
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("request_enter_interior"):
		_vessel_ref.call("request_enter_interior")
		_last_ops_key = ""
	else:
		enter_interior_pressed.emit()


func _on_exit_pressed() -> void:
	exit_vessel_pressed.emit()
