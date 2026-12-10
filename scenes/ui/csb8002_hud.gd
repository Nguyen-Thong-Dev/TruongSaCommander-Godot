extends CanvasLayer
class_name CSB8002HUD

## V6.0.4 Wave 2 — Modern Naval Glass HUD + CIC Combat Stations for CSB 8002 · DN-2000
## - Unified translucent navy glass, 100% vector UIIcons (zero Unicode emojis / zero non-ASCII arrows!)
## - Top-Center HeadingTapeControl, Top-Left TelemetryPill + Flycam/RHIB Davit row, Left EOTThrottleSlider,
##   Bottom-Right RudderHelmControl, Right SurfaceRadarMini + SAR Heli cluster
## - 3 Full CIC Combat Station Overlays:
##   * 76mm Naval Gun EO/FCS vector reticle + AZM/BRG/ELV/RNG telemetry + KHAI HỎA 76MM
##   * Twin 23mm Autocannon optical reticle + press/hold BẮN 23MM
##   * Independent Port/Starboard Water Cannons (Vòi Trái | Vòi Phải | Cả 2 + Phun Trái / Phun Phải)
## - Strictly MOUSE_FILTER_IGNORE on all backdrop/layout containers; >= 48pt Safe-Area touch controls;
##   zero overlap on iPhone 13 at 1.0x, 1.15x, and 1.30x!

signal action_pressed(action_id: String)
signal throttle_selected(throttle_norm: float)
signal rudder_changed(rudder_norm: float)
signal tablet_requested(tab_idx: int)
signal photo_mode_requested
signal binoculars_requested
signal exit_vessel_pressed
signal deploy_drone_requested
signal davit_toggle_requested
signal onboard_crew_talk_requested

const COL_UKC_NORMAL := Color(0.38, 0.96, 0.90)
const COL_UKC_CAUTION := Color(1.0, 0.86, 0.28)
const COL_UKC_DANGER := Color(1.0, 0.34, 0.30)
const _EMPTY_TRACKS: Array = []

var _vessel_ref: Node = null
var _exploration_hud_ref: Node = null
var _c4isr_ref: AirspaceC4ISRNetwork = null
var _psv_ref: Node = null
var _lookup_accum: float = 1.5
var _rth_active_state: bool = false
var _safe_root: Control = null
var _top_pill: PanelContainer = null
var _lbl_speed: Label = null
var _lbl_substatus: Label = null
var _depth_ukc_row: HBoxContainer = null
var _lbl_depth: Label = null
var _lbl_ukc: Label = null
var _last_ukc_tier: int = -1
var _heading_tape: TacticalHUDWidgets.HeadingTapeControl = null
var _eot_slider: TacticalHUDWidgets.EOTThrottleSlider = null
var _rudder_helm: TacticalHUDWidgets.RudderHelmControl = null
var _surface_radar: TacticalHUDWidgets.SurfaceRadarMini = null
var _bot_bar: HBoxContainer = null
var _aux_ops_bar: HBoxContainer = null
var _btn_onboard_interact: Button = null

var _btn_cam: Button = null
var _btn_walk: Button = null
var _btn_water: Button = null
var _btn_cannon: Button = null
var _btn_flycam: Button = null
var _btn_davit: Button = null
var _btn_autopilot: Button = null
var _btn_gps_auto: Button = null
var _btn_dock_port: Button = null
var _btn_heli_patrol: Button = null
var _btn_heli_rescue: Button = null
var _btn_heli_recall: Button = null
var _btn_tablet: Button = null
var _btn_photo: Button = null
var _btn_binoculars: Button = null
var _btn_exit: Button = null
var _top_right_bar: HBoxContainer = null
var _right_stack: VBoxContainer = null
var _radar_row: HBoxContainer = null
var _nav_box: BoxContainer = null
var _nav_vb: VBoxContainer = null
var _nav_hb: HBoxContainer = null
var _heli_row1: HBoxContainer = null
var _heli_row2: HBoxContainer = null
var _has_ship_heli: bool = true
var _pack_heli_1row_cached: bool = false

# CIC Combat Station Reticle Overlay & Action Bar
var _cic_reticle: _CICReticleOverlay = null
var _cic_bar_root: VBoxContainer = null
var _cic_row_top: HBoxContainer = null
var _cic_row_bot: HBoxContainer = null
var _btn_cic_fire_76: Button = null
var _btn_cic_fire_23: Button = null
var _btn_wc_sel_left: Button = null
var _btn_wc_sel_right: Button = null
var _btn_wc_sel_both: Button = null
var _btn_wc_toggle_left: Button = null
var _btn_wc_toggle_right: Button = null
var _btn_cic_exit: Button = null

var _is_compact_w: bool = false
var _is_compact_h: bool = false
var _is_ultra_narrow: bool = false
var _is_ultra_short: bool = false
var _is_walking_state: bool = false
var _cic_station_state: String = ""
var _rhib_deployed: bool = false
var _rhib_can_hoist: bool = false
var _last_btn_visual_key: String = ""
var _was_autopilot_active: bool = false
var _fire23_touch_idx: int = -1
var _fire23_mouse_held: bool = false
var _radar_redraw_accum: float = 0.0

var _update_timer: float = 0.0

var _style_glass: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active_cyan: StyleBoxFlat = null
var _style_active_orange: StyleBoxFlat = null
var _style_gold: StyleBoxFlat = null
var _style_danger: StyleBoxFlat = null
var _style_disabled: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null
var _last_onboard_prompt: String = ""
var _onboard_crew_prompt: String = ""
var _onboard_showing_crew: bool = false
var _last_vessel_onboard_prompt: String = ""
var _last_vessel_onboard_action: String = ""
var _last_vessel_davit_dist: float = INF
var _last_vessel_crew_dist: float = INF
var _last_davit_key: String = ""
var _last_bot_bar_key: String = ""


func _ready() -> void:
	layer = 13
	visible = false
	_init_styles()
	_build_ui()
	get_viewport().size_changed.connect(_apply_safe_area)
	if GameState != null and not GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _exit_tree() -> void:
	_release_fire_23mm_hold()
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null and GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.disconnect(_apply_safe_area)
	if _btn_binoculars != null and is_instance_valid(_btn_binoculars) and _btn_binoculars.pressed.is_connected(_on_binoculars_pressed):
		_btn_binoculars.pressed.disconnect(_on_binoculars_pressed)
	_btn_binoculars = null
	_vessel_ref = null
	_exploration_hud_ref = null
	_c4isr_ref = null
	_psv_ref = null
	_rth_active_state = false


func _init_styles() -> void:
	_style_glass = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 14, 12.0, 6.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 11, 10.0, 6.0, 1
	)
	_style_active_cyan = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.34, 0.48, 0.92), Color(0.46, 0.95, 1.0, 0.96), 11, 10.0, 6.0, 1
	)
	_style_active_orange = TacticalHUDWidgets.make_glass_style(
		Color(0.42, 0.15, 0.05, 0.92), TacticalHUDWidgets.BORDER_ORANGE, 11, 10.0, 6.0, 1
	)
	_style_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.20, 0.14, 0.04, 0.92), TacticalHUDWidgets.BORDER_BRASS, 11, 10.0, 6.0, 1
	)
	_style_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.32, 0.09, 0.11, 0.90), TacticalHUDWidgets.BORDER_DANGER, 11, 10.0, 6.0, 1
	)
	_style_disabled = TacticalHUDWidgets.make_glass_style(
		Color(0.05, 0.08, 0.12, 0.62), Color(0.30, 0.42, 0.50, 0.40), 11, 10.0, 6.0, 1
	)
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.14, 0.44, 0.56, 0.96), Color(0.84, 0.98, 1.0, 0.98), 11, 10.0, 6.0, 1
	)


func _build_ui() -> void:
	# Full-screen CIC Reticle Overlay sits underneath interactive SafeRoot buttons (MOUSE_FILTER_IGNORE!)
	_cic_reticle = _CICReticleOverlay.new()
	_cic_reticle.name = "CICReticleOverlay"
	_cic_reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cic_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cic_reticle.visible = false
	add_child(_cic_reticle)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Compact Naval Speed & Mission Pill
	_top_pill = PanelContainer.new()
	_top_pill.name = "TelemetryPill"
	_top_pill.add_theme_stylebox_override("panel", _style_glass)
	_top_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_pill)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_pill.add_child(top_hb)
	top_hb.add_child(UIIcons.make_icon_rect("csb", 20, Color(1.0, 0.72, 0.34)))

	var sp_vb := VBoxContainer.new()
	sp_vb.add_theme_constant_override("separation", 1)
	sp_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(sp_vb)

	_lbl_speed = Label.new()
	_lbl_speed.add_theme_font_size_override("font_size", 14)
	_lbl_speed.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	_lbl_speed.text = "CSB 8002 · 0.0 KM/H"
	_lbl_speed.clip_text = true
	_lbl_speed.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_speed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_lbl_speed)

	_lbl_substatus = Label.new()
	_lbl_substatus.add_theme_font_size_override("font_size", 12)
	_lbl_substatus.add_theme_color_override("font_color", Color(0.68, 0.90, 0.98))
	_lbl_substatus.text = "SAR: Đậu Sàn Đáp"
	_lbl_substatus.clip_text = true
	_lbl_substatus.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_substatus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_substatus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_lbl_substatus)

	_depth_ukc_row = HBoxContainer.new()
	_depth_ukc_row.name = "DepthUKCRow"
	_depth_ukc_row.add_theme_constant_override("separation", 6)
	_depth_ukc_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_depth_ukc_row)

	_lbl_depth = Label.new()
	_lbl_depth.name = "DepthLabel"
	_lbl_depth.add_theme_font_size_override("font_size", 11)
	_lbl_depth.add_theme_color_override("font_color", Color(0.72, 0.92, 0.98))
	_lbl_depth.text = "ĐỘ SÂU 18m"
	_lbl_depth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth_ukc_row.add_child(_lbl_depth)

	_lbl_ukc = Label.new()
	_lbl_ukc.name = "UKCLabel"
	_lbl_ukc.add_theme_font_size_override("font_size", 11)
	_lbl_ukc.add_theme_color_override("font_color", COL_UKC_NORMAL)
	_lbl_ukc.text = "UKC 14.6m"
	_lbl_ukc.clip_text = true
	_lbl_ukc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_ukc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_ukc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_depth_ukc_row.add_child(_lbl_ukc)

	# 1B. Top-Left Aux Utility Row (below TelemetryPill): Flycam & Contextual Hạ Canô / Thu Canô
	_aux_ops_bar = HBoxContainer.new()
	_aux_ops_bar.name = "AuxOpsBar"
	_aux_ops_bar.offset_left = 0.0
	_aux_ops_bar.offset_top = 52.0
	_aux_ops_bar.offset_right = 236.0
	_aux_ops_bar.offset_bottom = 102.0
	_aux_ops_bar.add_theme_constant_override("separation", 6)
	_aux_ops_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_aux_ops_bar)

	_btn_flycam = _make_btn("Flycam", Vector2(100, 48), _style_btn, Color(0.94, 0.99, 1.0), "drone", Color(0.48, 0.94, 1.0))
	_btn_flycam.name = "FlycamBtn"
	_btn_flycam.pressed.connect(func() -> void: deploy_drone_requested.emit())
	_aux_ops_bar.add_child(_btn_flycam)

	_btn_davit = _make_btn("Hạ Canô", Vector2(108, 48), _style_btn, Color(0.94, 0.99, 1.0), "boat", Color(1.0, 0.80, 0.42))
	_btn_davit.name = "DavitRhibBtn"
	_btn_davit.add_theme_stylebox_override("disabled", _style_disabled)
	_btn_davit.add_theme_color_override("font_disabled_color", Color(0.62, 0.72, 0.78, 0.72))
	_btn_davit.pressed.connect(func() -> void: davit_toggle_requested.emit())
	_aux_ops_bar.add_child(_btn_davit)

	# 2. Top-Center Scrolling Military Heading Tape (HDG + GPS Target Bearing)
	_heading_tape = TacticalHUDWidgets.HeadingTapeControl.new()
	_heading_tape.name = "HeadingTape"
	_heading_tape.accent_color = Color(0.38, 0.90, 1.0)
	_heading_tape.anchor_left = 0.5
	_heading_tape.anchor_right = 0.5
	_heading_tape.offset_left = -148.0
	_heading_tape.offset_top = 0.0
	_heading_tape.offset_right = 148.0
	_heading_tape.offset_bottom = 44.0
	_safe_root.add_child(_heading_tape)

	# 3. Top-Right Compact Bar (48-50pt height): Tablet, Photo, Tự Lái & Rời Tàu
	_top_right_bar = HBoxContainer.new()
	_top_right_bar.name = "TopRightBar"
	_top_right_bar.anchor_left = 1.0
	_top_right_bar.anchor_right = 1.0
	_top_right_bar.offset_left = -416.0
	_top_right_bar.offset_bottom = 52.0
	_top_right_bar.alignment = BoxContainer.ALIGNMENT_END
	_top_right_bar.add_theme_constant_override("separation", 6)
	_top_right_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_right_bar)

	_btn_tablet = _make_btn("Tablet", Vector2(96, 50), _style_btn, Color(0.94, 0.99, 1.0), "tablet", Color(0.48, 0.92, 1.0))
	_btn_tablet.pressed.connect(func() -> void: tablet_requested.emit(0))
	_top_right_bar.add_child(_btn_tablet)

	_btn_photo = _make_btn("", Vector2(50, 50), _style_btn, Color(0.94, 0.99, 1.0), "camera", Color.WHITE)
	_btn_photo.pressed.connect(func() -> void: photo_mode_requested.emit())
	_top_right_bar.add_child(_btn_photo)

	_btn_binoculars = _make_btn("", Vector2(50, 50), _style_btn, Color(0.94, 0.99, 1.0), "binoculars", Color(0.46, 0.94, 1.0))
	_btn_binoculars.name = "BtnCSB8002Binoculars"
	_btn_binoculars.tooltip_text = "Ống Nhòm Quân Sự"
	_btn_binoculars.pressed.connect(_on_binoculars_pressed)
	_top_right_bar.add_child(_btn_binoculars)

	_btn_autopilot = _make_btn("Tự Lái", Vector2(114, 50), _style_btn, Color(0.94, 0.99, 1.0), "compass", Color(0.48, 0.92, 1.0))
	_btn_autopilot.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("autopilot")
	)
	_top_right_bar.add_child(_btn_autopilot)

	_btn_exit = _make_btn("Rời Tàu", Vector2(104, 50), _style_danger, Color(1.0, 0.93, 0.90), "anchor", Color(1.0, 0.80, 0.76))
	_btn_exit.pressed.connect(func() -> void: exit_vessel_pressed.emit())
	_top_right_bar.add_child(_btn_exit)

	# 4. Contextual Onboard [E] Interact Button (shown ONLY in Walk Mode near Helm / CIC / Davit / Rope Ladder / Gangway)
	_btn_onboard_interact = _make_btn("[E] Cầm Lái Tàu CSB 8002", Vector2(276, 50), _style_gold, Color(1.0, 0.96, 0.72), "helm", Color(1.0, 0.92, 0.50))
	_btn_onboard_interact.name = "OnboardInteractBtn"
	_btn_onboard_interact.anchor_left = 0.5
	_btn_onboard_interact.anchor_right = 0.5
	_btn_onboard_interact.offset_left = -160.0
	_btn_onboard_interact.offset_top = 52.0
	_btn_onboard_interact.offset_right = 160.0
	_btn_onboard_interact.offset_bottom = 102.0
	_btn_onboard_interact.visible = false
	_btn_onboard_interact.pressed.connect(func() -> void:
		if _onboard_showing_crew:
			onboard_crew_talk_requested.emit()
		else:
			action_pressed.emit("onboard_interact")
	)
	_safe_root.add_child(_btn_onboard_interact)

	# 5. Left Interactive Engine Order Telegraph (EOT) Throttle Slider (hidden during Walk Mode & CIC!)
	_eot_slider = TacticalHUDWidgets.EOTThrottleSlider.new()
	_eot_slider.name = "EOTThrottleSlider"
	_eot_slider.accent_color = Color(0.36, 0.90, 1.0)
	_eot_slider.anchor_top = 0.5
	_eot_slider.anchor_bottom = 0.5
	_eot_slider.offset_left = 0.0
	_eot_slider.offset_top = -122.0
	_eot_slider.offset_right = 96.0
	_eot_slider.offset_bottom = 122.0
	_eot_slider.throttle_changed.connect(_on_eot_throttle_changed)
	_safe_root.add_child(_eot_slider)

	# 6. Right Column: Compact Surface Radar PPI + GPS/Neo Cảng + SAR Helicopter Cluster
	_right_stack = VBoxContainer.new()
	_right_stack.name = "RightTacticalStack"
	_right_stack.anchor_left = 1.0
	_right_stack.anchor_top = 0.0
	_right_stack.anchor_right = 1.0
	_right_stack.offset_left = -228.0
	_right_stack.offset_top = 56.0
	_right_stack.offset_right = 0.0
	_right_stack.offset_bottom = 278.0
	_right_stack.add_theme_constant_override("separation", 5)
	_right_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_right_stack)

	_radar_row = HBoxContainer.new()
	_radar_row.alignment = BoxContainer.ALIGNMENT_END
	_radar_row.add_theme_constant_override("separation", 6)
	_radar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_stack.add_child(_radar_row)

	_nav_vb = VBoxContainer.new()
	_nav_vb.name = "GPSAndDockStack"
	_nav_vb.add_theme_constant_override("separation", 6)
	_nav_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radar_row.add_child(_nav_vb)

	_nav_hb = HBoxContainer.new()
	_nav_hb.name = "GPSAndDockCompactRow"
	_nav_hb.alignment = BoxContainer.ALIGNMENT_END
	_nav_hb.add_theme_constant_override("separation", 4)
	_nav_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nav_hb.visible = false
	_radar_row.add_child(_nav_hb)
	_nav_box = _nav_vb

	_btn_gps_auto = _make_btn("Chạy GPS", Vector2(108, 50), _style_btn, Color(0.94, 0.99, 1.0), "gps", Color(1.0, 0.90, 0.42))
	_btn_gps_auto.name = "GPSAutopilotBtn"
	_btn_gps_auto.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("gps_auto")
	)
	_nav_vb.add_child(_btn_gps_auto)

	_btn_dock_port = _make_btn("Neo Cảng", Vector2(108, 50), _style_btn, Color(0.94, 0.99, 1.0), "anchor", Color(0.56, 0.94, 1.0))
	_btn_dock_port.name = "AutoDockPortBtn"
	_btn_dock_port.pressed.connect(_on_dock_port_pressed)
	_nav_vb.add_child(_btn_dock_port)

	_surface_radar = TacticalHUDWidgets.SurfaceRadarMini.new()
	_surface_radar.name = "SurfaceRadarMini"
	_surface_radar.custom_minimum_size = Vector2(108.0, 108.0)
	_radar_row.add_child(_surface_radar)

	_heli_row1 = HBoxContainer.new()
	_heli_row1.alignment = BoxContainer.ALIGNMENT_END
	_heli_row1.add_theme_constant_override("separation", 5)
	_heli_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_stack.add_child(_heli_row1)

	_btn_heli_patrol = _make_btn("Tuần Tra", Vector2(108, 50), _style_btn, Color(0.94, 0.99, 1.0), "helicopter", Color(0.48, 0.92, 1.0))
	_btn_heli_patrol.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("heli_patrol")
	)
	_heli_row1.add_child(_btn_heli_patrol)

	_btn_heli_rescue = _make_btn("Cứu Hộ", Vector2(104, 50), _style_active_orange, Color(1.0, 0.95, 0.88), "sos", Color(1.0, 0.90, 0.65))
	_btn_heli_rescue.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("heli_rescue")
	)
	_heli_row1.add_child(_btn_heli_rescue)

	_heli_row2 = HBoxContainer.new()
	_heli_row2.alignment = BoxContainer.ALIGNMENT_END
	_heli_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_stack.add_child(_heli_row2)

	_btn_heli_recall = _make_btn("Về Tàu", Vector2(120, 50), _style_btn, Color(0.94, 0.99, 1.0), "land", Color(0.48, 0.92, 1.0))
	_btn_heli_recall.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("heli_recall")
	)
	_heli_row2.add_child(_btn_heli_recall)

	# 7. Bottom-Right Multi-Touch Rudder Helm Control (hidden in Walk Mode & CIC!)
	_rudder_helm = TacticalHUDWidgets.RudderHelmControl.new()
	_rudder_helm.name = "RudderHelmControl"
	_rudder_helm.max_rudder_deg = 35.0
	_rudder_helm.accent_color = Color(0.36, 0.90, 1.0)
	_rudder_helm.anchor_left = 1.0
	_rudder_helm.anchor_top = 1.0
	_rudder_helm.anchor_right = 1.0
	_rudder_helm.anchor_bottom = 1.0
	_rudder_helm.offset_left = -240.0
	_rudder_helm.offset_top = -106.0
	_rudder_helm.offset_right = 0.0
	_rudder_helm.offset_bottom = -4.0
	_rudder_helm.rudder_changed.connect(_on_rudder_helm_changed)
	_safe_root.add_child(_rudder_helm)

	# 8. Bottom-Center Tactical Action Bar (fits cleanly between EOT Slider & RudderHelmControl!)
	_bot_bar = HBoxContainer.new()
	_bot_bar.name = "BottomTacticalBar"
	_bot_bar.anchor_left = 0.0
	_bot_bar.anchor_top = 1.0
	_bot_bar.anchor_right = 1.0
	_bot_bar.anchor_bottom = 1.0
	_bot_bar.offset_left = 104.0
	_bot_bar.offset_top = -56.0
	_bot_bar.offset_right = -248.0
	_bot_bar.offset_bottom = -4.0
	_bot_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bot_bar.add_theme_constant_override("separation", 6)
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_bot_bar)

	_btn_cam = _make_btn("Buồng Lái", Vector2(114, 50), _style_btn, Color(0.94, 0.99, 1.0), "eye", Color.WHITE)
	_btn_cam.clip_text = true
	_btn_cam.pressed.connect(func() -> void: action_pressed.emit("toggle_cam"))
	_bot_bar.add_child(_btn_cam)

	_btn_walk = _make_btn("Đi Trong Tàu", Vector2(138, 50), _style_btn, Color(0.94, 0.99, 1.0), "walk", Color(0.56, 0.94, 1.0))
	_btn_walk.clip_text = true
	_btn_walk.pressed.connect(func() -> void: action_pressed.emit("toggle_walk"))
	_bot_bar.add_child(_btn_walk)

	_btn_water = _make_btn("Vòi Rồng", Vector2(112, 50), _style_btn, Color(0.94, 0.99, 1.0), "water_cannon", Color(0.46, 0.92, 1.0))
	_btn_water.clip_text = true
	_btn_water.pressed.connect(func() -> void: action_pressed.emit("water_cannon"))
	_bot_bar.add_child(_btn_water)

	_btn_cannon = _make_btn("Pháo 23mm", Vector2(128, 50), _style_active_orange, Color(1.0, 0.95, 0.88), "cannon", Color(1.0, 0.88, 0.54))
	_btn_cannon.clip_text = true
	_btn_cannon.pressed.connect(func() -> void: action_pressed.emit("autocannon"))
	_bot_bar.add_child(_btn_cannon)

	# 9. Dedicated CIC Combat Station Action Bar (Bottom-Center, 1-row on desktop / 2-row on compact iPhone!)
	_cic_bar_root = VBoxContainer.new()
	_cic_bar_root.name = "CICStationActionBar"
	_cic_bar_root.anchor_left = 0.0
	_cic_bar_root.anchor_top = 1.0
	_cic_bar_root.anchor_right = 1.0
	_cic_bar_root.anchor_bottom = 1.0
	_cic_bar_root.offset_left = 8.0
	_cic_bar_root.offset_top = -110.0
	_cic_bar_root.offset_right = -8.0
	_cic_bar_root.offset_bottom = -4.0
	_cic_bar_root.alignment = BoxContainer.ALIGNMENT_END
	_cic_bar_root.add_theme_constant_override("separation", 6)
	_cic_bar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cic_bar_root.visible = false
	_safe_root.add_child(_cic_bar_root)

	_cic_row_top = HBoxContainer.new()
	_cic_row_top.name = "CICRowTop"
	_cic_row_top.alignment = BoxContainer.ALIGNMENT_CENTER
	_cic_row_top.add_theme_constant_override("separation", 6)
	_cic_row_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cic_bar_root.add_child(_cic_row_top)

	_cic_row_bot = HBoxContainer.new()
	_cic_row_bot.name = "CICRowBottom"
	_cic_row_bot.alignment = BoxContainer.ALIGNMENT_CENTER
	_cic_row_bot.add_theme_constant_override("separation", 6)
	_cic_row_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cic_bar_root.add_child(_cic_row_bot)

	_btn_cic_fire_76 = _make_btn("KHAI HỎA 76MM", Vector2(174, 52), _style_active_orange, Color(1.0, 0.96, 0.86), "cannon", Color(1.0, 0.88, 0.44))
	_btn_cic_fire_76.name = "BtnCICFire76mm"
	_btn_cic_fire_76.pressed.connect(func() -> void: action_pressed.emit("fire_76mm"))
	_cic_row_bot.add_child(_btn_cic_fire_76)

	_btn_cic_fire_23 = _make_btn("BẮN 23MM", Vector2(150, 52), _style_active_orange, Color(1.0, 0.96, 0.86), "cannon", Color(1.0, 0.88, 0.44))
	_btn_cic_fire_23.name = "BtnCICFire23mm"
	_btn_cic_fire_23.mouse_filter = Control.MOUSE_FILTER_STOP
	_cic_row_bot.add_child(_btn_cic_fire_23)

	_btn_wc_sel_left = _make_btn("Vòi Trái", Vector2(104, 48), _style_btn, Color(0.94, 0.99, 1.0), "arrow_left", Color(0.56, 0.94, 1.0))
	_btn_wc_sel_left.name = "BtnWCSelLeft"
	_btn_wc_sel_left.pressed.connect(func() -> void: action_pressed.emit("wc_select_left"))
	_cic_row_top.add_child(_btn_wc_sel_left)

	_btn_wc_sel_right = _make_btn("Vòi Phải", Vector2(104, 48), _style_btn, Color(0.94, 0.99, 1.0), "arrow_right", Color(0.56, 0.94, 1.0))
	_btn_wc_sel_right.name = "BtnWCSelRight"
	_btn_wc_sel_right.pressed.connect(func() -> void: action_pressed.emit("wc_select_right"))
	_cic_row_top.add_child(_btn_wc_sel_right)

	_btn_wc_sel_both = _make_btn("Cả 2", Vector2(88, 48), _style_gold, Color(1.0, 0.96, 0.72), "compass", Color(1.0, 0.90, 0.45))
	_btn_wc_sel_both.name = "BtnWCSelBoth"
	_btn_wc_sel_both.pressed.connect(func() -> void: action_pressed.emit("wc_select_both"))
	_cic_row_top.add_child(_btn_wc_sel_both)

	_btn_wc_toggle_left = _make_btn("Phun Trái", Vector2(116, 50), _style_btn, Color(0.94, 0.99, 1.0), "water_cannon", Color(0.46, 0.92, 1.0))
	_btn_wc_toggle_left.name = "BtnWCToggleLeft"
	_btn_wc_toggle_left.pressed.connect(func() -> void: action_pressed.emit("wc_toggle_left"))
	_cic_row_bot.add_child(_btn_wc_toggle_left)

	_btn_wc_toggle_right = _make_btn("Phun Phải", Vector2(116, 50), _style_btn, Color(0.94, 0.99, 1.0), "water_cannon", Color(0.46, 0.92, 1.0))
	_btn_wc_toggle_right.name = "BtnWCToggleRight"
	_btn_wc_toggle_right.pressed.connect(func() -> void: action_pressed.emit("wc_toggle_right"))
	_cic_row_bot.add_child(_btn_wc_toggle_right)

	_btn_cic_exit = _make_btn("Rời Ghế CIC", Vector2(134, 50), _style_danger, Color(1.0, 0.93, 0.90), "exit", Color(1.0, 0.80, 0.76))
	_btn_cic_exit.name = "BtnCICExit"
	_btn_cic_exit.pressed.connect(func() -> void: action_pressed.emit("exit_cic_station"))
	_cic_row_bot.add_child(_btn_cic_exit)

	_refresh_davit_button()


func _reset_manual_helm_and_eot() -> void:
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(false)
	if _eot_slider != null:
		_eot_slider.reset_throttle_neutral()


func _set_fire_23mm_held(held: bool) -> void:
	if held:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
		action_pressed.emit("fire_23mm")
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_cic_23mm_trigger_held"):
		_vessel_ref.call("set_cic_23mm_trigger_held", held)


func _release_fire_23mm_hold() -> void:
	var was_held := (_fire23_touch_idx != -1) or _fire23_mouse_held
	_fire23_touch_idx = -1
	_fire23_mouse_held = false
	if was_held and _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_cic_23mm_trigger_held"):
		_vessel_ref.call("set_cic_23mm_trigger_held", false)


func _is_point_over_perf_hud(screen_pos: Vector2) -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	var perf := tree.get_first_node_in_group("perf_analog_hud")
	if perf == null and tree.current_scene != null:
		perf = tree.current_scene.get_node_or_null("PerfAnalogHUD")
	if perf == null or not is_instance_valid(perf):
		return false
	if perf.has_method("is_point_inside_panel"):
		return bool(perf.call("is_point_inside_panel", screen_pos))
	if perf is CanvasLayer and not (perf as CanvasLayer).visible:
		return false
	var panel := perf.get_node_or_null("PerfAnalogPanel") as Control
	return panel != null and panel.is_visible_in_tree() and panel.get_global_rect().has_point(screen_pos)


func _input(event: InputEvent) -> void:
	if not visible or _btn_cic_fire_23 == null or not _btn_cic_fire_23.is_visible_in_tree() or _cic_station_state != "gun_23mm":
		if _fire23_touch_idx != -1 or _fire23_mouse_held:
			_release_fire_23mm_hold()
		return
	if GameState != null and GameState.is_gameplay_input_blocked():
		if _fire23_touch_idx != -1 or _fire23_mouse_held:
			_release_fire_23mm_hold()
		return
	var rect := _btn_cic_fire_23.get_global_rect()
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _fire23_touch_idx == -1 and rect.has_point(st.position) and not _is_point_over_perf_hud(st.position):
				_fire23_touch_idx = st.index
				_set_fire_23mm_held(true)
				get_viewport().set_input_as_handled()
		elif st.index == _fire23_touch_idx:
			_fire23_touch_idx = -1
			_set_fire_23mm_held(false)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if sd.index == _fire23_touch_idx:
			if not rect.grow(36.0).has_point(sd.position):
				_fire23_touch_idx = -1
				_set_fire_23mm_held(false)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION or mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			if rect.has_point(mb.position) and not _is_point_over_perf_hud(mb.position):
				_fire23_mouse_held = true
				_set_fire_23mm_held(true)
				get_viewport().set_input_as_handled()
		elif _fire23_mouse_held:
			_fire23_mouse_held = false
			_set_fire_23mm_held(false)
			get_viewport().set_input_as_handled()


func _on_eot_throttle_changed(val: float) -> void:
	throttle_selected.emit(val)
	if throttle_selected.get_connections().is_empty() and _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_throttle_override"):
		_vessel_ref.call("set_throttle_override", val)


func _on_rudder_helm_changed(val: float) -> void:
	rudder_changed.emit(val)
	if rudder_changed.get_connections().is_empty() and _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_touch_rudder"):
		_vessel_ref.call("set_touch_rudder", val)


func _on_binoculars_pressed() -> void:
	binoculars_requested.emit()


func _is_vessel_rth_active() -> bool:
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("is_rth_active"):
		return bool(_vessel_ref.call("is_rth_active"))
	return _rth_active_state


func _on_dock_port_pressed() -> void:
	_reset_manual_helm_and_eot()
	if _is_vessel_rth_active():
		action_pressed.emit("autopilot_stop")
		if action_pressed.get_connections().is_empty() and _vessel_ref != null and is_instance_valid(_vessel_ref):
			if _vessel_ref.has_method("trigger_action"):
				_vessel_ref.call("trigger_action", "autopilot_stop")
			elif _vessel_ref.has_method("start_autopilot_patrol"):
				_vessel_ref.call("start_autopilot_patrol", "stop")
		_rth_active_state = false
		if _btn_dock_port != null:
			_btn_dock_port.text = "Neo" if _is_ultra_short else "Neo Cảng"
			_set_btn_style(_btn_dock_port, _style_btn)
	else:
		action_pressed.emit("autopilot_return")
		if action_pressed.get_connections().is_empty() and _vessel_ref != null and is_instance_valid(_vessel_ref):
			if _vessel_ref.has_method("trigger_action"):
				_vessel_ref.call("trigger_action", "autopilot_return")
			elif _vessel_ref.has_method("start_autopilot_patrol"):
				_vessel_ref.call("start_autopilot_patrol", "return")
		var rth_now := _is_vessel_rth_active()
		_rth_active_state = rth_now
		if _btn_dock_port != null and rth_now:
			_btn_dock_port.text = "Hủy" if _is_ultra_short else "Hủy Neo"
			_set_btn_style(_btn_dock_port, _style_gold)


func _refresh_surface_radar_feed() -> void:
	if _surface_radar == null:
		return
	var hq179_p := Vector2(433.0, 65.0)
	var hq561_p := Vector2(-66.0, 760.0)
	var kilo_p := GameState.sub_pos if GameState != null else Vector2(133.5, 58.0)
	var psv_p := Vector2(391.5, 72.0)
	var c4_tracks: Array = _EMPTY_TRACKS

	if IslandCommandManager != null:
		var snap := IslandCommandManager.get_fleet_snapshot()
		var hq179_v: Variant = snap.get("hq179_pos", hq179_p)
		if hq179_v is Vector2:
			hq179_p = hq179_v as Vector2
		var hq561_v: Variant = snap.get("hq561_pos", hq561_p)
		if hq561_v is Vector2:
			hq561_p = hq561_v as Vector2
		var trk_v: Variant = snap.get("c4isr_tracks", null)
		if trk_v is Array:
			c4_tracks = trk_v as Array

	if c4_tracks.is_empty():
		if (_c4isr_ref == null or not is_instance_valid(_c4isr_ref)) and _lookup_accum >= 1.5:
			var tree_c := get_tree()
			if tree_c != null:
				_c4isr_ref = tree_c.get_first_node_in_group("airspace_c4isr_network") as AirspaceC4ISRNetwork
		if _c4isr_ref != null and is_instance_valid(_c4isr_ref) and _c4isr_ref.has_method("get_active_tracks"):
			var trk2_v: Variant = _c4isr_ref.call("get_active_tracks")
			if trk2_v is Array:
				c4_tracks = trk2_v as Array

	if (_psv_ref == null or not is_instance_valid(_psv_ref)) and _lookup_accum >= 1.5:
		var tree_p := get_tree()
		if tree_p != null:
			_psv_ref = tree_p.get_first_node_in_group("psv_supply_vessel")
	if _lookup_accum >= 1.5:
		_lookup_accum = 0.0
	if _psv_ref != null and is_instance_valid(_psv_ref) and _psv_ref.has_method("get_world_pos"):
		var psv_v: Variant = _psv_ref.call("get_world_pos")
		if psv_v is Vector3:
			var p3 := psv_v as Vector3
			psv_p = Vector2(p3.x, p3.z)

	var gps_on := (GameState != null and bool(GameState.gps_active))
	var gps_xz := Vector2(GameState.gps_target.x, GameState.gps_target.z) if gps_on else Vector2.ZERO
	_surface_radar.update_tactical_feed(hq179_p, hq561_p, kilo_p, psv_p, gps_on, gps_xz, c4_tracks)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.94, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	return TacticalHUDWidgets.make_naval_btn(lbl, min_sz, style, _style_pressed, col, icon_id, icon_tint, 13)


func _set_btn_style(btn: Button, style: StyleBox) -> void:
	if btn == null or btn.get_theme_stylebox("normal") == style:
		return
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


# ==============================================================================
# PUBLIC API
# ==============================================================================
func set_exploration_hud(hud: Node) -> void:
	_exploration_hud_ref = hud
	_last_bot_bar_key = ""
	_sync_bottom_bar_layout(_is_walking_state)


func set_rhib_state(deployed: bool, can_hoist: bool) -> void:
	_rhib_deployed = deployed
	_rhib_can_hoist = can_hoist
	_refresh_davit_button()


func _refresh_davit_button() -> void:
	if _btn_davit == null:
		return
	var d_key := "%d_%d_%d_%d" % [1 if _rhib_deployed else 0, 1 if _rhib_can_hoist else 0, 1 if _is_compact_w else 0, 1 if _is_ultra_narrow else 0]
	if d_key == _last_davit_key:
		return
	_last_davit_key = d_key
	if _rhib_deployed:
		_btn_davit.text = "Thu" if _is_ultra_narrow else "Thu Canô"
		_btn_davit.disabled = not _rhib_can_hoist
		_set_btn_style(_btn_davit, _style_gold if _rhib_can_hoist else _style_disabled)
		UIIcons.apply_button_icon(_btn_davit, "boat", 16 if _is_compact_w else 18, Color(1.0, 0.92, 0.50) if _rhib_can_hoist else Color(0.62, 0.72, 0.78))
	else:
		_btn_davit.text = "Canô" if _is_ultra_narrow else "Hạ Canô"
		_btn_davit.disabled = false
		_set_btn_style(_btn_davit, _style_btn)
		UIIcons.apply_button_icon(_btn_davit, "boat", 16 if _is_compact_w else 18, Color(1.0, 0.80, 0.42))


func show_for_vessel(vessel: Node) -> void:
	_vessel_ref = vessel
	_last_btn_visual_key = ""
	_last_onboard_prompt = ""
	_last_vessel_onboard_prompt = ""
	_last_vessel_onboard_action = ""
	_last_vessel_davit_dist = INF
	_last_vessel_crew_dist = INF
	_last_davit_key = ""
	_last_bot_bar_key = ""
	_last_ukc_tier = -1
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(true)
	visible = (vessel != null)
	if visible:
		_refresh_from_vessel()


func hide_hud() -> void:
	_release_fire_23mm_hold()
	_is_walking_state = false
	_cic_station_state = ""
	_last_btn_visual_key = ""
	_last_ukc_tier = -1
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(true)
	if _vessel_ref != null and is_instance_valid(_vessel_ref):
		if _vessel_ref.has_method("set_touch_rudder"):
			_vessel_ref.call("set_touch_rudder", 0.0)
		if _vessel_ref.has_method("set_cic_23mm_trigger_held"):
			_vessel_ref.call("set_cic_23mm_trigger_held", false)
	_vessel_ref = null
	_rth_active_state = false
	visible = false
	if _btn_onboard_interact != null:
		_btn_onboard_interact.visible = false
	_onboard_crew_prompt = ""
	_onboard_showing_crew = false
	_last_onboard_prompt = ""
	_last_vessel_onboard_prompt = ""
	_last_vessel_onboard_action = ""
	_last_vessel_davit_dist = INF
	_last_vessel_crew_dist = INF
	if _cic_reticle != null:
		_cic_reticle.visible = false
	if _cic_bar_root != null:
		_cic_bar_root.visible = false


func _should_prefer_onboard_crew() -> bool:
	if _onboard_crew_prompt.is_empty():
		return false
	if _last_vessel_onboard_prompt.is_empty():
		return true
	if _last_vessel_onboard_action == "port_davit_panel":
		if _last_vessel_davit_dist >= 1.85:
			return true
		if _last_vessel_crew_dist < _last_vessel_davit_dist:
			return true
	return false


func _sync_onboard_interact_button() -> void:
	if _btn_onboard_interact == null:
		return
	var in_cic := not _cic_station_state.is_empty()
	var can_show := _is_walking_state and (not in_cic)
	var use_crew_ob := can_show and _should_prefer_onboard_crew()
	var eff_ob_prompt := _onboard_crew_prompt if use_crew_ob else _last_vessel_onboard_prompt
	var show_ob := can_show and (not eff_ob_prompt.is_empty())
	_onboard_showing_crew = show_ob and use_crew_ob
	if _btn_onboard_interact.visible != show_ob:
		_btn_onboard_interact.visible = show_ob
	if show_ob and eff_ob_prompt != _last_onboard_prompt:
		_last_onboard_prompt = eff_ob_prompt
		_btn_onboard_interact.text = eff_ob_prompt
		UIIcons.apply_button_icon(_btn_onboard_interact, "chat" if use_crew_ob else UIIcons.infer_icon_from_text(eff_ob_prompt), 18, Color(0.75, 1.0, 0.86) if use_crew_ob else Color(1.0, 0.92, 0.50))
	elif not show_ob:
		_last_onboard_prompt = ""


func set_onboard_crew_prompt(prompt: String) -> void:
	if _onboard_crew_prompt == prompt:
		return
	_onboard_crew_prompt = prompt
	_sync_onboard_interact_button()


func update_telemetry(tel: Dictionary) -> void:
	if tel.is_empty():
		return
	var kmh := float(tel.get("speed_kmh", absf(float(tel.get("speed_mps", 0.0))) * GameState.MPS_TO_KMH))
	var hdg := float(tel.get("heading", 180.0))
	var heli_lbl := str(tel.get("heli_status", "Đậu Sàn Đáp"))
	var ap_active := bool(tel.get("autopilot_active", false))
	var ap_mode := str(tel.get("autopilot_mode", ""))
	var walking := bool(tel.get("walking_onboard", false))
	var cic_st := str(tel.get("cic_station", ""))
	var in_cic := not cic_st.is_empty()
	var cam_mode := int(tel.get("cam_mode", 0))
	var water_on := bool(tel.get("water_cannon_on", false))
	var firing := bool(tel.get("firing_23mm", false))
	var in_eng := bool(tel.get("in_engine_room", false))
	var heli_state := str(tel.get("heli_state", "parked"))
	var onboard_prompt := str(tel.get("onboard_prompt", ""))
	var onboard_action := str(tel.get("onboard_action", ""))
	var davit_panel_dist := float(tel.get("davit_panel_dist", INF))
	var nearest_crew_dist := float(tel.get("nearest_crew_dist", INF))
	var rudder_norm := float(tel.get("rudder", 0.0))
	var heel_deg := float(tel.get("heel_deg", 0.0))
	var drift_deg := float(tel.get("drift_deg", 0.0))
	var thr_val := float(tel.get("throttle", 0.0))
	var water_depth_m := float(tel.get("water_depth_m", 18.0))
	var ukc_m := float(tel.get("ukc_m", maxf(0.0, water_depth_m - 3.4)))
	var wpos_v: Variant = tel.get("world_pos", Vector2(236.5, 58.0))
	var wpos2: Vector2 = wpos_v as Vector2 if wpos_v is Vector2 else Vector2(236.5, 58.0)

	var v_title := str(tel.get("vessel_title", "CSB 8002"))
	var v_sub := str(tel.get("vessel_subtitle", "DN-2000"))
	var has_heli := bool(tel.get("has_ship_heli", true))
	_has_ship_heli = has_heli

	if _lbl_speed != null:
		var ap_tag := " · TỰ LÁI" if ap_active else ""
		if _is_ultra_narrow:
			_lbl_speed.text = "%s · %.1f KM/H" % [v_title, kmh]
		else:
			_lbl_speed.text = "%s · %.1f KM/H%s" % [v_title, kmh, ap_tag]
	if _lbl_substatus != null:
		if in_cic:
			var cic_lbl := "CIC: Pháo 76mm" if cic_st == "gun_76mm" else ("CIC: Pháo 23mm" if cic_st == "gun_23mm" else "CIC: Vòi Rồng L/R")
			_lbl_substatus.text = cic_lbl
		elif in_eng:
			_lbl_substatus.text = "Phòng Máy · %d RPM · %d%%" % [int(tel.get("engine_rpm", 520)), int(tel.get("engine_load_pct", 12))]
		elif ap_active:
			_lbl_substatus.text = ("%s | SAR: %s" % [str(tel.get("mission_label", "Tuần tra")), heli_lbl]) if has_heli else ("%s · %s" % [v_sub, str(tel.get("mission_label", "Tuần tra"))])
		else:
			_lbl_substatus.text = ("%s | SAR: %s" % [v_sub, heli_lbl]) if has_heli else ("%s · %s" % [v_sub, heli_lbl])
	if _heli_row1 != null:
		_heli_row1.visible = has_heli
	if _heli_row2 != null:
		_heli_row2.visible = has_heli and not _pack_heli_1row_cached
	_update_depth_ukc_labels(water_depth_m, ukc_m)

	if _heading_tape != null:
		_heading_tape.set_heading_and_gps(hdg, Vector3(wpos2.x, 0.0, wpos2.y))

	if ap_active and not _was_autopilot_active:
		if _rudder_helm != null:
			_rudder_helm.reset_rudder(false)
	_was_autopilot_active = ap_active

	var show_helm_ctrls := (not walking) and (not in_cic)
	if _eot_slider != null:
		_eot_slider.visible = show_helm_ctrls
		_eot_slider.set_throttle_value(thr_val)

	if _rudder_helm != null:
		_rudder_helm.visible = show_helm_ctrls
		_rudder_helm.set_actual_rudder(rudder_norm, heel_deg, drift_deg)

	if _right_stack != null:
		_right_stack.visible = not in_cic
	if _aux_ops_bar != null:
		_aux_ops_bar.visible = not in_cic
	if _bot_bar != null:
		_bot_bar.visible = not in_cic
	if _btn_binoculars != null:
		_btn_binoculars.visible = not in_cic

	_is_walking_state = walking
	_cic_station_state = cic_st
	_sync_bottom_bar_layout(walking)
	_sync_cic_station_ui(cic_st, tel)

	if _surface_radar != null:
		_surface_radar.ship_pos = wpos2
		_surface_radar.ship_heading_deg = hdg
		_refresh_surface_radar_feed()

	_last_vessel_onboard_prompt = onboard_prompt
	_last_vessel_onboard_action = onboard_action
	_last_vessel_davit_dist = davit_panel_dist
	_last_vessel_crew_dist = nearest_crew_dist
	_sync_onboard_interact_button()

	var vis_key := "%d_%d_%d_%d" % [1 if walking else 0, cam_mode, 1 if _is_compact_w else 0, 1 if _is_ultra_narrow else 0]
	var ico_sz := 15 if _is_compact_w else 17
	if _btn_cam != null:
		var show_ext := walking or (cam_mode == 1)
		if _is_ultra_narrow and not walking:
			_btn_cam.text = "Ngoài" if show_ext else "Lái"
		else:
			_btn_cam.text = "Ngoài Tàu" if show_ext else "Buồng Lái"
		if vis_key != _last_btn_visual_key:
			var cam_ico := "camera" if walking else "eye"
			var cam_tint := Color(0.56, 0.94, 1.0) if walking else Color.WHITE
			UIIcons.apply_button_icon(_btn_cam, cam_ico, ico_sz, cam_tint)
		_set_btn_style(_btn_cam, _style_active_cyan if show_ext else _style_btn)

	if _btn_walk != null:
		if _is_ultra_narrow and not walking:
			_btn_walk.text = "Đi Bộ"
		elif _is_compact_w and not walking:
			_btn_walk.text = "Đi Tàu"
		else:
			_btn_walk.text = "Về Buồng Lái" if walking else "Đi Trong Tàu"
		if vis_key != _last_btn_visual_key:
			UIIcons.apply_button_icon(_btn_walk, "helm" if walking else "walk", ico_sz, Color(1.0, 0.92, 0.50) if walking else Color(0.56, 0.94, 1.0))
		_set_btn_style(_btn_walk, _style_gold if walking else _style_btn)
	_last_btn_visual_key = vis_key

	if _btn_water != null:
		_btn_water.visible = show_helm_ctrls
		if show_helm_ctrls:
			_btn_water.text = "Vòi" if _is_ultra_narrow else "Vòi Rồng"
			_set_btn_style(_btn_water, _style_active_cyan if water_on else _style_btn)

	if _btn_cannon != null:
		_btn_cannon.visible = show_helm_ctrls
		if show_helm_ctrls:
			var is_csb8005 := (str(tel.get("vessel_id", "")) == "csb8005") or (_vessel_ref != null and is_instance_valid(_vessel_ref) and str(_vessel_ref.get("VESSEL_ID")) == "csb8005")
			if is_csb8005:
				_btn_cannon.text = "30mm" if _is_compact_w else "Pháo 30mm"
			else:
				_btn_cannon.text = "23mm" if _is_compact_w else "Pháo 23mm"
			_set_btn_style(_btn_cannon, _style_gold if firing else _style_active_orange)

	if _btn_autopilot != null:
		if ap_active:
			var mode_short := "Tuần Tra"
			match ap_mode:
				"dk1": mode_short = "DK1/15"
				"rescue": mode_short = "Cứu Hộ"
				"return": mode_short = "Về Bến"
				"gps": mode_short = "GPS" if _is_ultra_narrow else "GPS Auto"
			_btn_autopilot.text = "Auto" if _is_ultra_narrow else mode_short
			_set_btn_style(_btn_autopilot, _style_gold)
		else:
			_btn_autopilot.text = "Auto" if _is_ultra_narrow else "Tự Lái"
			_set_btn_style(_btn_autopilot, _style_btn)

	if _btn_gps_auto != null:
		var gps_running := ap_active and ap_mode == "gps"
		var gps_pinned := GameState != null and bool(GameState.gps_active)
		_btn_gps_auto.text = "Dừng" if (gps_running and _is_ultra_short) else ("Dừng GPS" if gps_running else ("GPS" if _is_ultra_short else "Chạy GPS"))
		_set_btn_style(_btn_gps_auto, _style_gold if gps_running else (_style_active_cyan if gps_pinned else _style_btn))

	if _btn_dock_port != null:
		var dock_running := (ap_active and ap_mode == "return") or (_vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("is_rth_active") and bool(_vessel_ref.call("is_rth_active")))
		_rth_active_state = dock_running
		_btn_dock_port.text = ("Hủy" if _is_ultra_short else "Hủy Neo") if dock_running else ("Neo" if _is_ultra_short else "Neo Cảng")
		_set_btn_style(_btn_dock_port, _style_gold if dock_running else _style_btn)

	if _btn_heli_patrol != null:
		_set_btn_style(_btn_heli_patrol, _style_active_cyan if heli_state == "patrol" else _style_btn)
	if _btn_heli_rescue != null:
		var rescuing := (heli_state == "rescue_outbound" or heli_state == "rescue_hover")
		_set_btn_style(_btn_heli_rescue, _style_gold if rescuing else _style_active_orange)
	if _btn_heli_recall != null:
		var returning := (heli_state == "returning" or heli_state == "landing")
		_set_btn_style(_btn_heli_recall, _style_active_cyan if returning else _style_btn)


func _sync_cic_station_ui(cic_st: String, tel: Dictionary) -> void:
	var in_cic := not cic_st.is_empty()
	if cic_st != "gun_23mm" and (_fire23_touch_idx != -1 or _fire23_mouse_held):
		_release_fire_23mm_hold()
	if _cic_reticle != null:
		_cic_reticle.visible = in_cic
		if in_cic:
			if _cic_bar_root != null and _cic_bar_root.is_visible_in_tree():
				_cic_reticle.bottom_reserved_h = maxf(get_viewport().get_visible_rect().size.y - _cic_bar_root.get_global_rect().position.y + 6.0, 64.0)
			else:
				_cic_reticle.bottom_reserved_h = 114.0 if _is_compact_w else 68.0
			_cic_reticle.set_telemetry(cic_st, tel)
	if _cic_bar_root != null:
		_cic_bar_root.visible = in_cic
	if not in_cic:
		return

	var is_76 := (cic_st == "gun_76mm")
	var is_23 := (cic_st == "gun_23mm")
	var is_wc := (cic_st == "water_cannon")

	if _btn_cic_fire_76 != null:
		_btn_cic_fire_76.visible = is_76
		if is_76:
			var g_ready := bool(tel.get("gun76_ready", true))
			_btn_cic_fire_76.text = "KHAI HỎA 76MM" if g_ready else "ĐANG NẠP ĐẠN..."
			_set_btn_style(_btn_cic_fire_76, _style_active_orange if g_ready else _style_gold)

	if _btn_cic_fire_23 != null:
		_btn_cic_fire_23.visible = is_23
		if is_23:
			var f23 := bool(tel.get("firing_23mm", false))
			_set_btn_style(_btn_cic_fire_23, _style_gold if f23 else _style_active_orange)

	if _cic_row_top != null:
		_cic_row_top.visible = is_wc and _is_compact_w

	var wc_side := str(tel.get("wc_control_side", "both"))
	var wc_l := bool(tel.get("wc_active_l", false))
	var wc_r := bool(tel.get("wc_active_r", false))

	for b in [_btn_wc_sel_left, _btn_wc_sel_right, _btn_wc_sel_both, _btn_wc_toggle_left, _btn_wc_toggle_right]:
		if b != null:
			b.visible = is_wc

	if is_wc:
		var sel_target_row := _cic_row_top if _is_compact_w else _cic_row_bot
		var idx_insert := 0
		for sel_b in [_btn_wc_sel_left, _btn_wc_sel_right, _btn_wc_sel_both]:
			if sel_b != null:
				if sel_b.get_parent() != sel_target_row:
					sel_b.reparent(sel_target_row, false)
				if sel_target_row == _cic_row_bot:
					_cic_row_bot.move_child(sel_b, idx_insert)
				idx_insert += 1

		_set_btn_style(_btn_wc_sel_left, _style_gold if wc_side == "left" else _style_btn)
		_set_btn_style(_btn_wc_sel_right, _style_gold if wc_side == "right" else _style_btn)
		_set_btn_style(_btn_wc_sel_both, _style_gold if wc_side == "both" else _style_btn)

		if _btn_wc_toggle_left != null:
			_btn_wc_toggle_left.text = "Phun Trái: BẬT" if (wc_l and not _is_compact_w) else "Phun Trái"
			_set_btn_style(_btn_wc_toggle_left, _style_active_cyan if wc_l else _style_btn)
		if _btn_wc_toggle_right != null:
			_btn_wc_toggle_right.text = "Phun Phải: BẬT" if (wc_r and not _is_compact_w) else "Phun Phải"
			_set_btn_style(_btn_wc_toggle_right, _style_active_cyan if wc_r else _style_btn)


func _process(delta: float) -> void:
	if not visible or _vessel_ref == null or not is_instance_valid(_vessel_ref):
		if _fire23_touch_idx != -1 or _fire23_mouse_held:
			_release_fire_23mm_hold()
		return
	if GameState != null and GameState.is_gameplay_input_blocked() and (_fire23_touch_idx != -1 or _fire23_mouse_held):
		_release_fire_23mm_hold()
	_lookup_accum = minf(_lookup_accum + delta, 2.0)
	if _surface_radar != null and _surface_radar.is_visible_in_tree():
		_radar_redraw_accum += delta
		if _radar_redraw_accum >= (1.0 / 15.0):
			_surface_radar.advance_sweep(_radar_redraw_accum)
			_radar_redraw_accum = 0.0
			_surface_radar.queue_redraw()
	_update_timer += delta
	var refresh_iv := 0.05 if not _cic_station_state.is_empty() else 0.10
	if _update_timer >= refresh_iv:
		_update_timer = 0.0
		_refresh_from_vessel()


func _update_depth_ukc_labels(water_depth_m: float, ukc_m: float) -> void:
	if _lbl_depth != null:
		var d_prefix := "SÂU " if _is_ultra_narrow else "ĐỘ SÂU "
		_lbl_depth.text = ("%s%.1fm" % [d_prefix, water_depth_m]) if water_depth_m < 10.0 else ("%s%.0fm" % [d_prefix, water_depth_m])
	if _lbl_ukc != null:
		_lbl_ukc.text = ("UKC %.1fm" % ukc_m) if ukc_m < 100.0 else ("UKC %.0fm" % ukc_m)
		var tier := 2 if ukc_m < 2.0 else (1 if ukc_m < 6.0 else 0)
		if tier != _last_ukc_tier:
			_last_ukc_tier = tier
			var col := COL_UKC_DANGER if tier == 2 else (COL_UKC_CAUTION if tier == 1 else COL_UKC_NORMAL)
			_lbl_ukc.add_theme_color_override("font_color", col)


func _refresh_from_vessel() -> void:
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	if _vessel_ref.has_method("get_vessel_telemetry_dict"):
		var tel_v: Variant = _vessel_ref.call("get_vessel_telemetry_dict")
		if tel_v is Dictionary:
			update_telemetry(tel_v as Dictionary)


func _apply_safe_area() -> void:
	var vp := get_viewport()
	var base_pad := 12.0
	if vp != null and vp.get_visible_rect().size.y < 360.0:
		base_pad = 6.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, base_pad)
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if _safe_root == null or get_viewport() == null:
		return
	var vp_sz := get_viewport().get_visible_rect().size
	var safe_w := maxf(vp_sz.x - _safe_root.offset_left + _safe_root.offset_right, 320.0)
	var safe_h := maxf(vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom, 240.0)
	_is_compact_w = safe_w < 1060.0
	_is_compact_h = safe_h < 460.0
	_is_ultra_narrow = safe_w < 740.0
	_is_ultra_short = safe_h < 312.0
	var is_super_compact := safe_w < 620.0
	var pack_heli_1row := safe_h < 430.0

	var pad_h := 3.0 if is_super_compact else (5.0 if _is_ultra_narrow else (6.0 if _is_compact_w else 10.0))
	for sb in [_style_btn, _style_active_cyan, _style_active_orange, _style_gold, _style_danger, _style_disabled, _style_pressed]:
		if sb != null:
			sb.content_margin_left = pad_h
			sb.content_margin_right = pad_h

	if _style_glass != null:
		var g_pad_h := 7.0 if is_super_compact else (9.0 if _is_ultra_narrow else 12.0)
		var g_pad_v := 4.0 if _is_compact_h else 6.0
		_style_glass.content_margin_left = g_pad_h
		_style_glass.content_margin_right = g_pad_h
		_style_glass.content_margin_top = g_pad_v
		_style_glass.content_margin_bottom = g_pad_v

	if _lbl_speed != null:
		_lbl_speed.add_theme_font_size_override("font_size", 12 if _is_ultra_narrow else (13 if _is_compact_w else 14))
	if _lbl_substatus != null:
		_lbl_substatus.add_theme_font_size_override("font_size", 11 if _is_compact_h else 12)
	var du_fs := 11 if (_is_compact_w or _is_compact_h) else 12
	if _depth_ukc_row != null:
		_depth_ukc_row.add_theme_constant_override("separation", 4 if _is_compact_w else 6)
	if _lbl_depth != null:
		_lbl_depth.add_theme_font_size_override("font_size", du_fs)
	if _lbl_ukc != null:
		_lbl_ukc.add_theme_font_size_override("font_size", du_fs)

	var pill_max_w := 162.0 if is_super_compact else (184.0 if _is_ultra_narrow else (218.0 if _is_compact_w else 254.0))
	var pill_min_h := _top_pill.get_combined_minimum_size().y if _top_pill != null else 64.0
	var pill_h := maxf(64.0 if (_is_compact_h or _is_ultra_short) else 68.0, pill_min_h)
	if _top_pill != null:
		_top_pill.custom_minimum_size = Vector2(pill_max_w, pill_h)
		_top_pill.offset_left = 0.0
		_top_pill.offset_top = 0.0
		_top_pill.offset_right = pill_max_w
		_top_pill.offset_bottom = pill_h

	var btn_fs := 12 if _is_compact_w else 13
	var ico_sz := 14 if is_super_compact else (16 if _is_compact_w else 18)
	var top_btn_h := 48.0 if _is_compact_h else 50.0
	var tr_sep := 2 if is_super_compact else (3 if _is_ultra_narrow else (4 if _is_compact_w else 6))

	var w_tab := 40.0 if is_super_compact else (44.0 if _is_ultra_narrow else (64.0 if _is_compact_w else 96.0))
	var w_pho := 40.0 if is_super_compact else (44.0 if _is_ultra_narrow else (46.0 if _is_compact_w else 50.0))
	var w_bino := 40.0 if is_super_compact else (44.0 if _is_ultra_narrow else (46.0 if _is_compact_w else 50.0))
	var w_aut := 56.0 if is_super_compact else (62.0 if _is_ultra_narrow else (88.0 if _is_compact_w else 114.0))
	var w_ext := 52.0 if is_super_compact else (56.0 if _is_ultra_narrow else (82.0 if _is_compact_w else 104.0))
	var tr_total_w := w_tab + w_pho + w_bino + w_aut + w_ext + float(tr_sep * 4) + 4.0

	if _top_right_bar != null:
		_top_right_bar.add_theme_constant_override("separation", tr_sep)
		_top_right_bar.offset_left = -tr_total_w
		_top_right_bar.offset_bottom = top_btn_h + 2.0
	var top_icon_only_sz := 16 if is_super_compact else (18 if _is_compact_w else 20)
	if _btn_tablet != null:
		_btn_tablet.text = "" if _is_ultra_narrow else ("Tab" if _is_compact_w else "Tablet")
		_btn_tablet.custom_minimum_size = Vector2(w_tab, top_btn_h)
		_btn_tablet.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_tablet, "tablet", top_icon_only_sz if _is_ultra_narrow else ico_sz, Color(0.48, 0.92, 1.0))
	if _btn_photo != null:
		_btn_photo.custom_minimum_size = Vector2(w_pho, top_btn_h)
		UIIcons.apply_button_icon(_btn_photo, "camera", top_icon_only_sz, Color.WHITE)
	if _btn_binoculars != null:
		_btn_binoculars.custom_minimum_size = Vector2(w_bino, top_btn_h)
		UIIcons.apply_button_icon(_btn_binoculars, "binoculars", top_icon_only_sz, Color(0.46, 0.94, 1.0))
	if _btn_autopilot != null:
		_btn_autopilot.custom_minimum_size = Vector2(w_aut, top_btn_h)
		_btn_autopilot.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_autopilot, "compass", ico_sz, Color(0.48, 0.92, 1.0))
	if _btn_exit != null:
		_btn_exit.text = "Rời" if _is_ultra_narrow else "Rời Tàu"
		_btn_exit.custom_minimum_size = Vector2(w_ext, top_btn_h)
		_btn_exit.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_exit, "anchor", ico_sz, Color(1.0, 0.80, 0.76))

	# Top-Center HeadingTape dynamically clamped inside open interval [pill_right+6, top_right_left-6] -> 0px overlap!
	if _heading_tape != null:
		var want_tape_w := 176.0 if _is_ultra_narrow else (236.0 if _is_compact_w else 296.0)
		var tape_h := 40.0 if _is_ultra_narrow else (42.0 if _is_compact_w else 44.0)
		var pill_right_est := pill_max_w
		var tr_left := safe_w - tr_total_w
		var avail_mid := maxf(tr_left - pill_right_est - 12.0, 96.0)
		var tape_w := minf(want_tape_w, avail_mid)
		var ideal_l := (safe_w - tape_w) * 0.5
		var clamped_l := clampf(ideal_l, pill_right_est + 6.0, maxf(pill_right_est + 6.0, tr_left - tape_w - 6.0))
		_heading_tape.anchor_left = 0.0
		_heading_tape.anchor_right = 0.0
		_heading_tape.custom_minimum_size = Vector2(tape_w, tape_h)
		_heading_tape.offset_left = clamped_l
		_heading_tape.offset_right = clamped_l + tape_w
		_heading_tape.offset_top = 0.0
		_heading_tape.offset_bottom = tape_h

	# Top-Left Aux Utility Row (Flycam & Hạ Canô / Thu Canô) sitting cleanly below TelemetryPill
	var aux_h := 46.0 if _is_ultra_short else (48.0 if _is_compact_h else 50.0)
	var aux_top := pill_h + (3.0 if _is_ultra_short else 6.0)
	if _aux_ops_bar != null:
		_aux_ops_bar.add_theme_constant_override("separation", 4 if _is_compact_w else 6)
		_aux_ops_bar.offset_left = 0.0
		_aux_ops_bar.offset_top = aux_top
		_aux_ops_bar.offset_bottom = aux_top + aux_h
	if _btn_flycam != null:
		_btn_flycam.text = "Cam" if _is_ultra_narrow else "Flycam"
		_btn_flycam.custom_minimum_size = Vector2(68.0 if is_super_compact else (72.0 if _is_ultra_narrow else (88.0 if _is_compact_w else 100.0)), aux_h)
		_btn_flycam.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_flycam, "drone", ico_sz, Color(0.48, 0.94, 1.0))
	if _btn_davit != null:
		_btn_davit.custom_minimum_size = Vector2(72.0 if is_super_compact else (76.0 if _is_ultra_narrow else (94.0 if _is_compact_w else 108.0)), aux_h)
		_btn_davit.add_theme_font_size_override("font_size", btn_fs)
	_refresh_davit_button()

	# Left EOT Throttle Slider guaranteed strictly below _aux_ops_bar (top >= aux_top + aux_h + 4)!
	var eot_w := 74.0 if is_super_compact else (80.0 if _is_ultra_narrow else (88.0 if _is_compact_w else 96.0))
	if _eot_slider != null:
		var min_eot_top := aux_top + aux_h + (4.0 if _is_ultra_short else 6.0)
		var avail_eot_h := maxf(safe_h - min_eot_top - 4.0, 128.0)
		var eot_h := minf(244.0 if not _is_compact_h else 204.0, avail_eot_h)
		var ideal_top := (safe_h - eot_h) * 0.5
		var final_top := maxf(ideal_top, min_eot_top)
		var final_bot := minf(final_top + eot_h, safe_h - 2.0)
		_eot_slider.set_compact_size(eot_w, maxf(final_bot - final_top, 120.0))
		_eot_slider.anchor_top = 0.0
		_eot_slider.anchor_bottom = 0.0
		_eot_slider.offset_left = 0.0
		_eot_slider.offset_right = eot_w
		_eot_slider.offset_top = final_top
		_eot_slider.offset_bottom = final_bot

	# Bottom-Right Rudder Helm Control — strictly >= 102px height so 52pt buttons NEVER clip at bottom!
	var helm_w := 184.0 if is_super_compact else (196.0 if _is_ultra_narrow else (220.0 if _is_compact_w else 240.0))
	var helm_h := 102.0
	var helm_bot_margin := 2.0 if _is_ultra_short else 4.0
	if _rudder_helm != null:
		_rudder_helm.set_compact_size(helm_w, helm_h)
		_rudder_helm.offset_left = -helm_w
		_rudder_helm.offset_top = -(helm_h + helm_bot_margin)
		_rudder_helm.offset_bottom = -helm_bot_margin

	# Right Tactical Stack: dynamically size SurfaceRadarMini to fit cleanly above the 102px RudderHelmControl (0px overlap!)
	var rs_top := top_btn_h + 4.0
	var helm_top_y := safe_h - (helm_h + helm_bot_margin)
	var avail_rs_h := maxf(helm_top_y - rs_top - 4.0, 96.0)
	var use_nav_hb := avail_rs_h < 154.0
	var show_radar := avail_rs_h >= 124.0
	var radar_sz := 108.0
	if show_radar:
		if use_nav_hb:
			radar_sz = clampf(floorf(avail_rs_h - 54.0), 72.0, 88.0)
		elif _is_compact_h:
			radar_sz = clampf(floorf(avail_rs_h - 54.0), 82.0, 96.0)

	var target_nav_box: BoxContainer = _nav_hb if use_nav_hb else _nav_vb
	if target_nav_box != null and _nav_box != target_nav_box:
		for nb: Button in [_btn_gps_auto, _btn_dock_port]:
			if nb != null and nb.get_parent() != target_nav_box:
				nb.reparent(target_nav_box, false)
		_nav_box = target_nav_box
	if _nav_vb != null:
		_nav_vb.visible = not use_nav_hb
		_nav_vb.add_theme_constant_override("separation", 4 if _is_compact_h else 6)
	if _nav_hb != null:
		_nav_hb.visible = use_nav_hb
	if _surface_radar != null:
		_surface_radar.visible = show_radar
		_surface_radar.custom_minimum_size = Vector2(radar_sz, radar_sz)

	var rs_sep := 4 if _is_compact_h else 5
	var rs_est_h := (radar_sz if show_radar else 48.0) + float(rs_sep) + (48.0 if pack_heli_1row else 104.0)
	if not use_nav_hb:
		rs_est_h = maxf(radar_sz, 100.0) + float(rs_sep) + (48.0 if pack_heli_1row else 104.0)
	if _right_stack != null:
		_right_stack.offset_top = rs_top
		var rs_w := 248.0 if (use_nav_hb and show_radar) else (240.0 if pack_heli_1row else 228.0)
		_right_stack.offset_left = -rs_w
		_right_stack.offset_bottom = minf(rs_top + rs_est_h + 4.0, helm_top_y - 2.0)
		_right_stack.add_theme_constant_override("separation", rs_sep)

	var nav_h := 48.0 if _is_compact_h else 50.0
	var nav_w := 74.0 if (use_nav_hb and show_radar) else (80.0 if use_nav_hb else (100.0 if _is_compact_w else 108.0))
	if _btn_gps_auto != null:
		_btn_gps_auto.custom_minimum_size = Vector2(nav_w, nav_h)
		_btn_gps_auto.add_theme_font_size_override("font_size", btn_fs)
	if _btn_dock_port != null:
		_btn_dock_port.custom_minimum_size = Vector2(nav_w, nav_h)
		_btn_dock_port.add_theme_font_size_override("font_size", btn_fs)

	_pack_heli_1row_cached = pack_heli_1row
	if _btn_heli_recall != null and _heli_row1 != null and _heli_row2 != null:
		var target_row := _heli_row1 if pack_heli_1row else _heli_row2
		if _btn_heli_recall.get_parent() != target_row:
			_btn_heli_recall.reparent(target_row, false)
		_heli_row1.visible = _has_ship_heli
		_heli_row2.visible = _has_ship_heli and not pack_heli_1row
	var heli_h := 48.0 if _is_compact_h else 50.0
	if _btn_heli_patrol != null:
		_btn_heli_patrol.custom_minimum_size = Vector2(74.0 if pack_heli_1row else 108.0, heli_h)
		_btn_heli_patrol.add_theme_font_size_override("font_size", btn_fs)
	if _btn_heli_rescue != null:
		_btn_heli_rescue.custom_minimum_size = Vector2(72.0 if pack_heli_1row else 104.0, heli_h)
		_btn_heli_rescue.add_theme_font_size_override("font_size", btn_fs)
	if _btn_heli_recall != null:
		_btn_heli_recall.custom_minimum_size = Vector2(70.0 if pack_heli_1row else 120.0, heli_h)
		_btn_heli_recall.add_theme_font_size_override("font_size", btn_fs)

	# Contextual Onboard Interact Button: top-center on wide screens, cleanly above bottom bar on narrow iPhone!
	if _btn_onboard_interact != null:
		if safe_w < 880.0:
			_btn_onboard_interact.anchor_left = 0.5
			_btn_onboard_interact.anchor_right = 0.5
			_btn_onboard_interact.anchor_top = 1.0
			_btn_onboard_interact.anchor_bottom = 1.0
			var ob_w := minf(280.0, safe_w * 0.56)
			_btn_onboard_interact.offset_left = -ob_w * 0.5
			_btn_onboard_interact.offset_right = ob_w * 0.5
			_btn_onboard_interact.offset_top = -108.0
			_btn_onboard_interact.offset_bottom = -58.0
		else:
			_btn_onboard_interact.anchor_left = 0.5
			_btn_onboard_interact.anchor_right = 0.5
			_btn_onboard_interact.anchor_top = 0.0
			_btn_onboard_interact.anchor_bottom = 0.0
			_btn_onboard_interact.offset_left = -160.0
			_btn_onboard_interact.offset_right = 160.0
			_btn_onboard_interact.offset_top = 64.0
			_btn_onboard_interact.offset_bottom = 114.0

	if _bot_bar != null:
		_bot_bar.add_theme_constant_override("separation", 3 if _is_ultra_narrow else (4 if _is_compact_w else 6))
		_bot_bar.offset_top = -50.0 if _is_ultra_short else (-52.0 if _is_compact_h else -56.0)
		_bot_bar.offset_bottom = -2.0 if _is_ultra_short else -4.0

	# CIC Action Bar button sizing (>= 48pt tall, crisp 1-row desktop / 2-row compact)
	var cic_h := 48.0 if _is_compact_h else 52.0
	if _cic_bar_root != null:
		_cic_bar_root.add_theme_constant_override("separation", 4 if _is_ultra_short else (5 if _is_compact_h else 6))
		_cic_bar_root.offset_top = -(cic_h * 2.0 + 10.0)
		_cic_bar_root.offset_bottom = -2.0 if _is_ultra_short else -4.0
	for cic_cfg in [
		[_btn_cic_fire_76, 152.0 if _is_compact_w else 178.0],
		[_btn_cic_fire_23, 130.0 if _is_compact_w else 154.0],
		[_btn_wc_sel_left, 90.0 if _is_compact_w else 104.0],
		[_btn_wc_sel_right, 90.0 if _is_compact_w else 104.0],
		[_btn_wc_sel_both, 78.0 if _is_compact_w else 90.0],
		[_btn_wc_toggle_left, 102.0 if _is_compact_w else 124.0],
		[_btn_wc_toggle_right, 102.0 if _is_compact_w else 124.0],
		[_btn_cic_exit, 118.0 if _is_compact_w else 138.0],
	]:
		var cb: Button = cic_cfg[0]
		if cb != null:
			cb.custom_minimum_size = Vector2(float(cic_cfg[1]), cic_h)
			cb.add_theme_font_size_override("font_size", btn_fs)

	if _cic_reticle != null:
		var bot_inset := absf(_safe_root.offset_bottom)
		_cic_reticle.bottom_reserved_h = (cic_h * 2.0 + 14.0 if _is_compact_w else cic_h + 14.0) + bot_inset

	_last_btn_visual_key = ""
	_last_davit_key = ""
	_last_bot_bar_key = ""
	_sync_bottom_bar_layout(_is_walking_state)


func _sync_bottom_bar_layout(walking: bool) -> void:
	var vp_sz := get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280.0, 720.0)
	var safe_w := maxf(vp_sz.x - _safe_root.offset_left + _safe_root.offset_right, 320.0) if _safe_root != null else vp_sz.x
	var walk_joy_left := 168.0
	if walking and _exploration_hud_ref != null and is_instance_valid(_exploration_hud_ref) and _exploration_hud_ref.has_method("get_joystick_right_edge_px"):
		var joy_right_global := float(_exploration_hud_ref.call("get_joystick_right_edge_px"))
		var safe_l := _safe_root.offset_left if _safe_root != null else 12.0
		walk_joy_left = maxf(12.0, joy_right_global - safe_l + 14.0)
	var bot_key := "%d_%d_%d_%d_%d_%d" % [1 if walking else 0, int(round(safe_w)), 1 if _is_compact_w else 0, 1 if _is_compact_h else 0, 1 if _is_ultra_narrow else 0, int(round(walk_joy_left))]
	if bot_key == _last_bot_bar_key:
		return
	_last_bot_bar_key = bot_key
	var is_super_compact := safe_w < 620.0
	var eot_r := 78.0 if is_super_compact else (84.0 if _is_ultra_narrow else (94.0 if _is_compact_w else 104.0))
	var helm_l := -188.0 if is_super_compact else (-202.0 if _is_ultra_narrow else (-226.0 if _is_compact_w else -248.0))
	var sep := 3 if _is_ultra_narrow else (4 if _is_compact_w else 6)
	if _bot_bar != null:
		if walking:
			_bot_bar.offset_left = walk_joy_left
			_bot_bar.offset_right = -72.0
		else:
			_bot_bar.offset_left = eot_r
			_bot_bar.offset_right = helm_l

	var btn_h := 48.0 if _is_compact_h else 50.0
	var btn_fs := 12 if _is_compact_w else 13
	var avail_bot_w := maxf(safe_w - eot_r - absf(helm_l), 180.0)
	var max_each := floorf((avail_bot_w - float(sep * 3)) / 4.0)
	var avail_walk_w := maxf(safe_w - walk_joy_left - 72.0, 120.0)
	var max_walk_each := floorf((avail_walk_w - float(sep)) * 0.5)
	var cam_w := minf(114.0 if _is_compact_w else 130.0, max_walk_each) if walking else minf(68.0 if _is_ultra_narrow else (98.0 if _is_compact_w else 114.0), max_each)
	var walk_w := minf(128.0 if _is_compact_w else 152.0, max_walk_each) if walking else minf(74.0 if _is_ultra_narrow else (108.0 if _is_compact_w else 138.0), max_each)
	var water_w := minf(64.0 if _is_ultra_narrow else (94.0 if _is_compact_w else 112.0), max_each)
	var cannon_w := minf(70.0 if _is_ultra_narrow else (96.0 if _is_compact_w else 128.0), max_each)
	for b_cfg in [
		[_btn_cam, cam_w],
		[_btn_walk, walk_w],
		[_btn_water, water_w],
		[_btn_cannon, cannon_w],
	]:
		var btn: Button = b_cfg[0]
		if btn != null:
			btn.custom_minimum_size = Vector2(maxf(float(b_cfg[1]), 48.0), btn_h)
			btn.add_theme_font_size_override("font_size", btn_fs)


# ==============================================================================
# VECTOR EO/FCS RETICLE & TELEMETRY OVERLAY FOR ALL 3 CIC COMBAT STATIONS
# ==============================================================================
class _CICReticleOverlay extends Control:
	var _station: String = ""
	var _tel: Dictionary = {}
	var bottom_reserved_h: float = 114.0

	func set_telemetry(station: String, tel: Dictionary) -> void:
		_station = station
		_tel = tel.duplicate()
		queue_redraw()

	func _draw() -> void:
		if _station.is_empty():
			return
		var sz := size
		if sz.x < 120.0 or sz.y < 120.0:
			return
		var c := sz * 0.5
		var font := ThemeDB.fallback_font
		var compact := sz.x < 860.0 or sz.y < 360.0
		var fs_title := 12 if sz.y < 330.0 else (13 if compact else 14)
		var fs_data := 12 if compact else 13
		var max_bot_y := maxf(sz.y - bottom_reserved_h - 6.0, c.y + 34.0)

		if _station == "gun_76mm":
			_draw_76mm_fcs(c, sz, max_bot_y, font, fs_title, fs_data, compact)
		elif _station == "gun_23mm":
			_draw_23mm_sight(c, sz, max_bot_y, font, fs_title, fs_data, compact)
		elif _station == "water_cannon":
			_draw_water_cannon_sight(c, sz, max_bot_y, font, fs_title, fs_data, compact)

	func _draw_76mm_fcs(c: Vector2, _sz: Vector2, max_bot_y: float, font: Font, fs_title: int, fs_data: int, compact: bool) -> void:
		var g_ready := bool(_tel.get("gun76_ready", true))
		var cd_pct := clampf(float(_tel.get("gun76_cooldown_pct", 1.0)), 0.0, 1.0)
		var azm := float(_tel.get("gun76_azimuth_deg", 0.0))
		var brg := int(_tel.get("gun76_bearing_deg", 0))
		var elv := float(_tel.get("gun76_elev_deg", 0.0))
		var rng_m := float(_tel.get("gun76_range_m", 0.0))

		var col_main := Color(0.28, 0.96, 0.86, 0.90) if g_ready else Color(1.0, 0.78, 0.24, 0.92)
		var col_dim := Color(0.28, 0.92, 0.96, 0.45)
		var col_bg := Color(0.02, 0.08, 0.14, 0.68)
		var br_r := 40.0 if _sz.y < 330.0 else (52.0 if compact else 68.0)
		var br_l := 12.0 if _sz.y < 330.0 else (14.0 if compact else 18.0)

		# Outer EO/FCS optical corner brackets
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var corner := c + Vector2(sx * br_r, sy * br_r)
				draw_line(corner, corner - Vector2(sx * br_l, 0.0), col_main, 2.0, true)
				draw_line(corner, corner - Vector2(0.0, sy * br_l), col_main, 2.0, true)

		# Precision crosshairs + ballistic mil-drop ticks
		var gap := 12.0
		var arm := br_r - 6.0
		draw_line(c + Vector2(-arm, 0.0), c + Vector2(-gap, 0.0), col_main, 1.6, true)
		draw_line(c + Vector2(gap, 0.0), c + Vector2(arm, 0.0), col_main, 1.6, true)
		draw_line(c + Vector2(0.0, -arm), c + Vector2(0.0, -gap), col_main, 1.6, true)
		draw_line(c + Vector2(0.0, gap), c + Vector2(0.0, arm + 8.0), col_main, 1.6, true)
		for ti: int in [1, 2, 3]:
			var ty := c.y + gap + float(ti) * (8.5 if _sz.y < 330.0 else 11.0)
			var hw := 9.0 - float(ti) * 1.8
			draw_line(Vector2(c.x - hw, ty), Vector2(c.x + hw, ty), col_dim, 1.4, true)
		draw_circle(c, 2.8, col_main)

		# Reload cycle progress arc around reticle center
		var arc_r := 18.0 if _sz.y < 330.0 else (22.0 if compact else 26.0)
		draw_arc(c, arc_r, 0.0, TAU, 36, col_dim, 1.5, true)
		if cd_pct > 0.01:
			draw_arc(c, arc_r, -PI * 0.5, -PI * 0.5 + TAU * cd_pct, 36, col_main, 2.6, true)

		# Crisp flanking FCS telemetry cards (zero overlap with center sight or bottom bar)
		var title := "PHÁO HẠM 76MM · EO/FCS"
		var title_w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_title).x
		var title_y := maxf(c.y - br_r - 28.0, 56.0)
		var title_rect := Rect2(c.x - title_w * 0.5 - 10.0, title_y, title_w + 20.0, 22.0)
		draw_rect(title_rect, col_bg, true)
		draw_rect(title_rect, col_dim, false, 1.0)
		draw_string(font, Vector2(c.x - title_w * 0.5, title_rect.position.y + 16.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_title, col_main)

		var side_off := br_r + (10.0 if compact else 18.0)
		var box_w := 122.0 if compact else 136.0
		var box_h := 44.0

		var left_box := Rect2(c.x - side_off - box_w, c.y - box_h * 0.5, box_w, box_h)
		draw_rect(left_box, col_bg, true)
		draw_rect(left_box, col_dim, false, 1.0)
		draw_string(font, left_box.position + Vector2(8.0, 17.0), "AZM %+04.0f DEG" % azm, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data, Color(0.92, 0.99, 1.0))
		draw_string(font, left_box.position + Vector2(8.0, 35.0), "BRG %03d DEG" % brg, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data, Color(0.68, 0.94, 1.0))

		var right_box := Rect2(c.x + side_off, c.y - box_h * 0.5, box_w, box_h)
		draw_rect(right_box, col_bg, true)
		draw_rect(right_box, col_dim, false, 1.0)
		draw_string(font, right_box.position + Vector2(8.0, 17.0), "ELV %+04.1f DEG" % elv, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data, Color(0.92, 0.99, 1.0))
		draw_string(font, right_box.position + Vector2(8.0, 35.0), "RNG %4d M" % roundi(rng_m), HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data, Color(1.0, 0.88, 0.44))

		var st_txt := "SẴN SÀNG KHAI HỎA" if g_ready else ("NẠP ĐẠN... %d%%" % roundi(cd_pct * 100.0))
		var st_w := font.get_string_size(st_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x
		var st_y := minf(c.y + br_r + 10.0, max_bot_y - 22.0)
		var st_rect := Rect2(c.x - st_w * 0.5 - 10.0, st_y, st_w + 20.0, 22.0)
		draw_rect(st_rect, col_bg, true)
		draw_rect(st_rect, col_main, false, 1.0)
		draw_string(font, Vector2(c.x - st_w * 0.5, st_rect.position.y + 16.0), st_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data, col_main)

	func _draw_23mm_sight(c: Vector2, _sz: Vector2, max_bot_y: float, font: Font, fs_title: int, fs_data: int, compact: bool) -> void:
		var firing := bool(_tel.get("firing_23mm", false))
		var azm := float(_tel.get("gun23_azimuth_deg", 0.0))
		var elv := float(_tel.get("gun23_elev_deg", 0.0))
		var col := Color(1.0, 0.64, 0.24, 0.94) if firing else Color(0.36, 0.92, 1.0, 0.88)
		var col_bg := Color(0.02, 0.08, 0.14, 0.66)
		var r := 26.0 if _sz.y < 330.0 else (34.0 if compact else 44.0)

		draw_arc(c, r, 0.0, TAU, 40, col, 2.0, true)
		draw_arc(c, r * 0.45, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.45), 1.2, true)
		for ang_deg: float in [0.0, 90.0, 180.0, 270.0]:
			var rad := deg_to_rad(ang_deg)
			var d := Vector2(cos(rad), sin(rad))
			draw_line(c + d * (r * 0.55), c + d * (r + 10.0), col, 1.8, true)
		draw_circle(c, 2.6, col)

		var title := "PHÁO HẢI QUÂN 23MM ĐÔI · CIC"
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_title).x
		var ty := maxf(c.y - r - 30.0, 56.0)
		var trect := Rect2(c.x - tw * 0.5 - 10.0, ty, tw + 20.0, 22.0)
		draw_rect(trect, col_bg, true)
		draw_rect(trect, col, false, 1.0)
		draw_string(font, Vector2(c.x - tw * 0.5, trect.position.y + 16.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_title, col)

		var info := "AZM %+04.0f DEG | ELV %+04.1f DEG | %s" % [azm, elv, "ĐANG KHAI HỎA" if firing else "SẴN SÀNG"]
		var iw := font.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x
		var iy := minf(c.y + r + 12.0, max_bot_y - 22.0)
		var irect := Rect2(c.x - iw * 0.5 - 10.0, iy, iw + 20.0, 22.0)
		draw_rect(irect, col_bg, true)
		draw_rect(irect, Color(col.r, col.g, col.b, 0.55), false, 1.0)
		draw_string(font, Vector2(c.x - iw * 0.5, irect.position.y + 16.0), info, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data, Color(0.94, 0.99, 1.0))

	func _draw_water_cannon_sight(c: Vector2, sz: Vector2, max_bot_y: float, font: Font, fs_title: int, fs_data: int, compact: bool) -> void:
		var side := str(_tel.get("wc_control_side", "both"))
		var on_l := bool(_tel.get("wc_active_l", false))
		var on_r := bool(_tel.get("wc_active_r", false))
		var yaw_l := float(_tel.get("wc_yaw_l_deg", 0.0))
		var pit_l := float(_tel.get("wc_pitch_l_deg", 0.0))
		var yaw_r := float(_tel.get("wc_yaw_r_deg", 0.0))
		var pit_r := float(_tel.get("wc_pitch_r_deg", 0.0))

		var col_c := Color(0.42, 0.94, 1.0, 0.90)
		var col_gold := Color(1.0, 0.88, 0.36, 0.95)
		var col_bg := Color(0.02, 0.08, 0.14, 0.70)
		var r := 22.0 if sz.y < 330.0 else (28.0 if compact else 36.0)

		draw_arc(c, r, -PI * 0.85, -PI * 0.15, 24, col_c, 2.0, true)
		draw_arc(c, r, PI * 0.15, PI * 0.85, 24, col_c, 2.0, true)
		draw_line(c + Vector2(-14.0, 0.0), c + Vector2(14.0, 0.0), col_c, 1.5, true)
		draw_line(c + Vector2(0.0, -14.0), c + Vector2(0.0, 14.0), col_c, 1.5, true)
		draw_circle(c, 2.4, col_gold)

		var mode_str := "ĐIỀU KHIỂN VÒI TRÁI" if side == "left" else ("ĐIỀU KHIỂN VÒI PHẢI" if side == "right" else "ĐIỀU KHIỂN CẢ 2 VÒI RỒNG")
		var mw := font.get_string_size(mode_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_title).x
		var my := maxf(c.y - r - 28.0, 56.0)
		var mrect := Rect2(c.x - mw * 0.5 - 10.0, my, mw + 20.0, 22.0)
		draw_rect(mrect, col_bg, true)
		draw_rect(mrect, col_gold, false, 1.0)
		draw_string(font, Vector2(c.x - mw * 0.5, mrect.position.y + 16.0), mode_str, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_title, col_gold)

		var l_col := col_c if on_l else Color(0.72, 0.82, 0.88, 0.85)
		var r_col := col_c if on_r else Color(0.72, 0.82, 0.88, 0.85)
		var l_bdr := col_gold if (side == "left" or side == "both") else Color(0.32, 0.64, 0.78, 0.50)
		var r_bdr := col_gold if (side == "right" or side == "both") else Color(0.32, 0.64, 0.78, 0.50)

		# Place status cards flanking the reticle on compact/short screens so they NEVER collide with 2-row CIC bar or clip horizontally!
		var use_flank := compact or (c.y + r + 36.0 > max_bot_y)
		if use_flank:
			var l_l1 := "TRÁI: %s" % ("PHUN" if on_l else "TẮT")
			var l_l2 := "AZM %+03.0f | ELV %02.0f" % [yaw_l, pit_l]
			var r_l1 := "PHẢI: %s" % ("PHUN" if on_r else "TẮT")
			var r_l2 := "AZM %+03.0f | ELV %02.0f" % [yaw_r, pit_r]
			var need_w := maxf(
				maxf(font.get_string_size(l_l1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x, font.get_string_size(l_l2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x),
				maxf(font.get_string_size(r_l1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x, font.get_string_size(r_l2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x)
			) + 18.0
			var side_off := r + 10.0
			var max_side_w := maxf(c.x - side_off - 12.0, 118.0)
			var bw := clampf(need_w, 118.0, max_side_w)
			var bh := 40.0
			var by := clampf(c.y - bh * 0.5, my + 26.0, maxf(my + 26.0, max_bot_y - bh))
			var lrect := Rect2(c.x - side_off - bw, by, bw, bh)
			var rrect := Rect2(c.x + side_off, by, bw, bh)
			draw_rect(lrect, col_bg, true)
			draw_rect(lrect, l_bdr, false, 1.2)
			draw_string(font, lrect.position + Vector2(8.0, 16.0), l_l1, HORIZONTAL_ALIGNMENT_LEFT, bw - 14.0, fs_data, l_col)
			draw_string(font, lrect.position + Vector2(8.0, 33.0), l_l2, HORIZONTAL_ALIGNMENT_LEFT, bw - 14.0, fs_data, Color(0.86, 0.96, 1.0, 0.92))

			draw_rect(rrect, col_bg, true)
			draw_rect(rrect, r_bdr, false, 1.2)
			draw_string(font, rrect.position + Vector2(8.0, 16.0), r_l1, HORIZONTAL_ALIGNMENT_LEFT, bw - 14.0, fs_data, r_col)
			draw_string(font, rrect.position + Vector2(8.0, 33.0), r_l2, HORIZONTAL_ALIGNMENT_LEFT, bw - 14.0, fs_data, Color(0.86, 0.96, 1.0, 0.92))
		else:
			var l_txt := "TRÁI: %s (AZM %+03.0f | ELV %02.0f)" % ["PHUN" if on_l else "TẮT", yaw_l, pit_l]
			var r_txt := "PHẢI: %s (AZM %+03.0f | ELV %02.0f)" % ["PHUN" if on_r else "TẮT", yaw_r, pit_r]
			var need_w := maxf(
				font.get_string_size(l_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x,
				font.get_string_size(r_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_data).x
			) + 18.0
			var bw := clampf(need_w, 206.0, maxf(206.0, (sz.x - 36.0) * 0.5))
			var bh := 24.0
			var py := minf(c.y + r + 12.0, max_bot_y - bh)
			var lrect := Rect2(c.x - bw - 6.0, py, bw, bh)
			var rrect := Rect2(c.x + 6.0, py, bw, bh)
			draw_rect(lrect, col_bg, true)
			draw_rect(lrect, l_bdr, false, 1.2)
			draw_string(font, lrect.position + Vector2(8.0, 17.0), l_txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 14.0, fs_data, l_col)

			draw_rect(rrect, col_bg, true)
			draw_rect(rrect, r_bdr, false, 1.2)
			draw_string(font, rrect.position + Vector2(8.0, 17.0), r_txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 14.0, fs_data, r_col)
