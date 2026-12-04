extends CanvasLayer
class_name CSB8002HUD

## V6.0 Wave 1 — Modern Naval Glass HUD for Tàu Cảnh Sát Biển CSB 8002 · DN-2000
## - Unified translucent navy glass (<14% screen footprint), 100% vector UIIcons (zero emojis!)
## - Top-Center HeadingTapeControl (compass + GPS bearing), Left EOTThrottleSlider (FLANK..ASTERN),
##   Bottom-Right RudderHelmControl (-35..+35 deg multi-touch slider + PORT / GIỮA 0 deg / STBD + HEEL),
##   Right SurfaceRadarMini + compact SAR Heli cluster
## - Strictly MOUSE_FILTER_IGNORE on all backdrop/layout containers; >= 44pt Safe-Area touch controls

signal action_pressed(action_id: String)
signal throttle_selected(throttle_norm: float)
signal rudder_changed(rudder_norm: float)
signal tablet_requested(tab_idx: int)
signal photo_mode_requested
signal exit_vessel_pressed

var _vessel_ref: Node = null
var _exploration_hud_ref: Node = null
var _safe_root: Control = null
var _lbl_speed: Label = null
var _lbl_substatus: Label = null
var _heading_tape: TacticalHUDWidgets.HeadingTapeControl = null
var _eot_slider: TacticalHUDWidgets.EOTThrottleSlider = null
var _rudder_helm: TacticalHUDWidgets.RudderHelmControl = null
var _surface_radar: TacticalHUDWidgets.SurfaceRadarMini = null
var _bot_bar: HBoxContainer = null
var _btn_onboard_interact: Button = null

var _btn_cam: Button = null
var _btn_walk: Button = null
var _btn_water: Button = null
var _btn_cannon: Button = null
var _btn_autopilot: Button = null
var _btn_gps_auto: Button = null
var _btn_dock_port: Button = null
var _btn_heli_patrol: Button = null
var _btn_heli_rescue: Button = null
var _btn_heli_recall: Button = null
var _btn_tablet: Button = null
var _btn_photo: Button = null
var _btn_exit: Button = null
var _top_right_bar: HBoxContainer = null
var _right_stack: VBoxContainer = null
var _heli_row1: HBoxContainer = null
var _heli_row2: HBoxContainer = null
var _nav_vb: VBoxContainer = null
var _is_compact_w: bool = false
var _is_compact_h: bool = false
var _is_walking_state: bool = false
var _last_btn_visual_key: String = ""
var _was_autopilot_active: bool = false

var _update_timer: float = 0.0

var _style_glass: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active_cyan: StyleBoxFlat = null
var _style_active_orange: StyleBoxFlat = null
var _style_gold: StyleBoxFlat = null
var _style_danger: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null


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
	if GameState != null and GameState.settings_changed.is_connected(_apply_safe_area):
		GameState.settings_changed.disconnect(_apply_safe_area)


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
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.14, 0.44, 0.56, 0.96), Color(0.84, 0.98, 1.0, 0.98), 11, 10.0, 6.0, 1
	)


func _build_ui() -> void:
	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Compact Naval Speed & Mission Pill
	var top_p := PanelContainer.new()
	top_p.name = "TelemetryPill"
	top_p.add_theme_stylebox_override("panel", _style_glass)
	top_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(top_p)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_p.add_child(top_hb)
	top_hb.add_child(UIIcons.make_icon_rect("csb", 20, Color(1.0, 0.72, 0.34)))

	var sp_vb := VBoxContainer.new()
	sp_vb.add_theme_constant_override("separation", 1)
	sp_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(sp_vb)

	_lbl_speed = Label.new()
	_lbl_speed.add_theme_font_size_override("font_size", 14)
	_lbl_speed.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	_lbl_speed.text = "CSB 8002 · 0.0 KT"
	_lbl_speed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_lbl_speed)

	_lbl_substatus = Label.new()
	_lbl_substatus.add_theme_font_size_override("font_size", 12)
	_lbl_substatus.add_theme_color_override("font_color", Color(0.68, 0.90, 0.98))
	_lbl_substatus.text = "SAR: Đậu Sàn Đáp"
	_lbl_substatus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_lbl_substatus)

	# 2. Top-Center Scrolling Military Heading Tape (296x44, HDG + GPS Target Bearing)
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

	# 3. Top-Right Compact Bar (50pt height): Tablet, Photo, Tự Lái & Rời Tàu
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

	_btn_photo = _make_btn("", Vector2(52, 50), _style_btn, Color(0.94, 0.99, 1.0), "camera", Color.WHITE)
	_btn_photo.pressed.connect(func() -> void: photo_mode_requested.emit())
	_top_right_bar.add_child(_btn_photo)

	_btn_autopilot = _make_btn("Tự Lái", Vector2(114, 50), _style_btn, Color(0.94, 0.99, 1.0), "compass", Color(0.48, 0.92, 1.0))
	_btn_autopilot.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("autopilot")
	)
	_top_right_bar.add_child(_btn_autopilot)

	_btn_exit = _make_btn("Rời Tàu", Vector2(104, 50), _style_danger, Color(1.0, 0.93, 0.90), "anchor", Color(1.0, 0.80, 0.76))
	_btn_exit.pressed.connect(func() -> void: exit_vessel_pressed.emit())
	_top_right_bar.add_child(_btn_exit)

	# 4. Contextual Onboard [E] Interact Button (shown ONLY in Walk Mode near Helm / Heli Ops / Gangway)
	_btn_onboard_interact = _make_btn("[E] Cầm Lái Tàu CSB 8002", Vector2(276, 52), _style_gold, Color(1.0, 0.96, 0.72), "helm", Color(1.0, 0.92, 0.50))
	_btn_onboard_interact.name = "OnboardInteractBtn"
	_btn_onboard_interact.anchor_left = 0.5
	_btn_onboard_interact.anchor_right = 0.5
	_btn_onboard_interact.offset_left = -160.0
	_btn_onboard_interact.offset_top = 52.0
	_btn_onboard_interact.offset_right = 160.0
	_btn_onboard_interact.offset_bottom = 104.0
	_btn_onboard_interact.visible = false
	_btn_onboard_interact.pressed.connect(func() -> void: action_pressed.emit("onboard_interact"))
	_safe_root.add_child(_btn_onboard_interact)

	# 5. Left Interactive Engine Order Telegraph (EOT) Throttle Slider (96x244, hidden during walk mode!)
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

	# 6. Right Column: Compact Surface Radar PPI (108x108) + SAR Helicopter Cluster (clears Bottom-Right Helm!)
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

	var radar_row := HBoxContainer.new()
	radar_row.alignment = BoxContainer.ALIGNMENT_END
	radar_row.add_theme_constant_override("separation", 6)
	radar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_stack.add_child(radar_row)

	# Separate GPS Autopilot & One-Tap Auto-Dock buttons cleanly flanking SurfaceRadarMini
	_nav_vb = VBoxContainer.new()
	_nav_vb.name = "GPSAndDockStack"
	_nav_vb.add_theme_constant_override("separation", 6)
	_nav_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar_row.add_child(_nav_vb)

	_btn_gps_auto = _make_btn("Chạy GPS", Vector2(108, 50), _style_btn, Color(0.94, 0.99, 1.0), "gps", Color(1.0, 0.90, 0.42))
	_btn_gps_auto.name = "GPSAutopilotBtn"
	_btn_gps_auto.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("gps_auto")
	)
	_nav_vb.add_child(_btn_gps_auto)

	_btn_dock_port = _make_btn("Neo Cảng", Vector2(108, 50), _style_btn, Color(0.94, 0.99, 1.0), "anchor", Color(0.56, 0.94, 1.0))
	_btn_dock_port.name = "AutoDockPortBtn"
	_btn_dock_port.pressed.connect(func() -> void:
		_reset_manual_helm_and_eot()
		action_pressed.emit("autopilot_return")
	)
	_nav_vb.add_child(_btn_dock_port)

	_surface_radar = TacticalHUDWidgets.SurfaceRadarMini.new()
	_surface_radar.name = "SurfaceRadarMini"
	_surface_radar.custom_minimum_size = Vector2(108.0, 108.0)
	radar_row.add_child(_surface_radar)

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

	# 7. Bottom-Right Multi-Touch Rudder Helm Control (240x102, hidden in Walk Mode!)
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

	# 8. Bottom-Center Tactical Action Bar (50pt buttons, fits cleanly between EOT Slider & RudderHelmControl!)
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

	_btn_cam = _make_btn("Buồng Lái", Vector2(106, 50), _style_btn, Color(0.94, 0.99, 1.0), "eye", Color.WHITE)
	_btn_cam.pressed.connect(func() -> void: action_pressed.emit("toggle_cam"))
	_bot_bar.add_child(_btn_cam)

	_btn_walk = _make_btn("Đi Trong Tàu", Vector2(122, 50), _style_btn, Color(0.94, 0.99, 1.0), "walk", Color(0.56, 0.94, 1.0))
	_btn_walk.pressed.connect(func() -> void: action_pressed.emit("toggle_walk"))
	_bot_bar.add_child(_btn_walk)

	_btn_water = _make_btn("Vòi Rồng", Vector2(104, 50), _style_btn, Color(0.94, 0.99, 1.0), "water_cannon", Color(0.46, 0.92, 1.0))
	_btn_water.pressed.connect(func() -> void: action_pressed.emit("water_cannon"))
	_bot_bar.add_child(_btn_water)

	_btn_cannon = _make_btn("Pháo 23mm", Vector2(114, 50), _style_active_orange, Color(1.0, 0.95, 0.88), "cannon", Color(1.0, 0.88, 0.54))
	_btn_cannon.pressed.connect(func() -> void: action_pressed.emit("autocannon"))
	_bot_bar.add_child(_btn_cannon)


func _reset_manual_helm_and_eot() -> void:
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(false)
	if _eot_slider != null:
		_eot_slider.reset_throttle_neutral()


func _on_eot_throttle_changed(val: float) -> void:
	throttle_selected.emit(val)
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_throttle_override"):
		_vessel_ref.call("set_throttle_override", val)


func _on_rudder_helm_changed(val: float) -> void:
	rudder_changed.emit(val)
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_touch_rudder"):
		_vessel_ref.call("set_touch_rudder", val)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.94, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	return TacticalHUDWidgets.make_naval_btn(lbl, min_sz, style, _style_pressed, col, icon_id, icon_tint, 13)


func _set_btn_style(btn: Button, style: StyleBox) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


# ==============================================================================
# PUBLIC API
# ==============================================================================
func set_exploration_hud(hud: Node) -> void:
	_exploration_hud_ref = hud
	_sync_bottom_bar_layout(_is_walking_state)


func show_for_vessel(vessel: Node) -> void:
	_vessel_ref = vessel
	_last_btn_visual_key = ""
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(true)
	visible = (vessel != null)
	if visible:
		_refresh_from_vessel()


func hide_hud() -> void:
	_is_walking_state = false
	_last_btn_visual_key = ""
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(true)
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_touch_rudder"):
		_vessel_ref.call("set_touch_rudder", 0.0)
	_vessel_ref = null
	visible = false
	if _btn_onboard_interact != null:
		_btn_onboard_interact.visible = false


func update_telemetry(tel: Dictionary) -> void:
	if tel.is_empty():
		return
	var kts := float(tel.get("knots", 0.0))
	var hdg := float(tel.get("heading", 180.0))
	var heli_lbl := str(tel.get("heli_status", "Đậu Sàn Đáp"))
	var ap_active := bool(tel.get("autopilot_active", false))
	var ap_mode := str(tel.get("autopilot_mode", ""))
	var walking := bool(tel.get("walking_onboard", false))
	var cam_mode := int(tel.get("cam_mode", 0))
	var water_on := bool(tel.get("water_cannon_on", false))
	var firing := bool(tel.get("firing_23mm", false))
	var heli_state := str(tel.get("heli_state", "parked"))
	var onboard_prompt := str(tel.get("onboard_prompt", ""))
	var rudder_norm := float(tel.get("rudder", 0.0))
	var heel_deg := float(tel.get("heel_deg", 0.0))
	var thr_val := float(tel.get("throttle", 0.0))
	var wpos_v: Variant = tel.get("world_pos", Vector2(236.5, 58.0))
	var wpos2: Vector2 = wpos_v as Vector2 if wpos_v is Vector2 else Vector2(236.5, 58.0)

	if _lbl_speed != null:
		var ap_tag := " · TỰ LÁI" if ap_active else ""
		_lbl_speed.text = "CSB 8002 · %.1f KT%s" % [kts, ap_tag]
	if _lbl_substatus != null:
		if ap_active:
			_lbl_substatus.text = "%s | SAR: %s" % [str(tel.get("mission_label", "Tuần tra")), heli_lbl]
		else:
			_lbl_substatus.text = "DN-2000 | SAR: %s" % heli_lbl

	if _heading_tape != null:
		_heading_tape.set_heading_and_gps(hdg, Vector3(wpos2.x, 0.0, wpos2.y))

	if _eot_slider != null:
		_eot_slider.visible = not walking
		_eot_slider.set_throttle_value(thr_val)

	if ap_active and not _was_autopilot_active:
		if _rudder_helm != null:
			_rudder_helm.reset_rudder(false)
	_was_autopilot_active = ap_active

	if _rudder_helm != null:
		_rudder_helm.visible = not walking
		_rudder_helm.set_actual_rudder(rudder_norm, heel_deg)

	_is_walking_state = walking
	_sync_bottom_bar_layout(walking)

	if _surface_radar != null:
		_surface_radar.ship_pos = wpos2
		_surface_radar.ship_heading_deg = hdg

	if _btn_onboard_interact != null:
		var show_ob := walking and not onboard_prompt.is_empty()
		_btn_onboard_interact.visible = show_ob
		if show_ob:
			_btn_onboard_interact.text = onboard_prompt
			UIIcons.apply_button_icon(_btn_onboard_interact, UIIcons.infer_icon_from_text(onboard_prompt), 18, Color(1.0, 0.92, 0.50))

	var vis_key := "%d_%d_%d" % [1 if walking else 0, cam_mode, 1 if _is_compact_w else 0]
	var ico_sz := 15 if _is_compact_w else 17
	if _btn_cam != null:
		var show_ext := walking or (cam_mode == 1)
		_btn_cam.text = "Ngoài Tàu" if show_ext else "Buồng Lái"
		if vis_key != _last_btn_visual_key:
			var cam_ico := "camera" if walking else "eye"
			var cam_tint := Color(0.56, 0.94, 1.0) if walking else Color.WHITE
			UIIcons.apply_button_icon(_btn_cam, cam_ico, ico_sz, cam_tint)
		_set_btn_style(_btn_cam, _style_active_cyan if show_ext else _style_btn)

	if _btn_walk != null:
		_btn_walk.text = "Về Buồng Lái" if walking else "Đi Trong Tàu"
		if vis_key != _last_btn_visual_key:
			UIIcons.apply_button_icon(_btn_walk, "helm" if walking else "walk", ico_sz, Color(1.0, 0.92, 0.50) if walking else Color(0.56, 0.94, 1.0))
		_set_btn_style(_btn_walk, _style_gold if walking else _style_btn)
	_last_btn_visual_key = vis_key

	if _btn_water != null:
		_btn_water.visible = not walking
		if not walking:
			_btn_water.text = "Vòi Rồng"
			_set_btn_style(_btn_water, _style_active_cyan if water_on else _style_btn)

	if _btn_cannon != null:
		_btn_cannon.visible = not walking
		if not walking:
			_set_btn_style(_btn_cannon, _style_gold if firing else _style_active_orange)

	if _btn_autopilot != null:
		if ap_active:
			var mode_short := "Tuần Tra"
			match ap_mode:
				"dk1": mode_short = "DK1/15"
				"rescue": mode_short = "Cứu Hộ"
				"return": mode_short = "Về Bến"
				"gps": mode_short = "GPS Auto"
			_btn_autopilot.text = mode_short
			_set_btn_style(_btn_autopilot, _style_gold)
		else:
			_btn_autopilot.text = "Tự Lái"
			_set_btn_style(_btn_autopilot, _style_btn)

	if _btn_gps_auto != null:
		var gps_running := ap_active and ap_mode == "gps"
		var gps_pinned := GameState != null and bool(GameState.gps_active)
		_btn_gps_auto.text = "Dừng GPS" if gps_running else "Chạy GPS"
		_set_btn_style(_btn_gps_auto, _style_gold if gps_running else (_style_active_cyan if gps_pinned else _style_btn))

	if _btn_dock_port != null:
		var dock_running := ap_active and ap_mode == "return"
		_btn_dock_port.text = "Đang Neo" if dock_running else "Neo Cảng"
		_set_btn_style(_btn_dock_port, _style_gold if dock_running else _style_btn)

	if _btn_heli_patrol != null:
		_set_btn_style(_btn_heli_patrol, _style_active_cyan if heli_state == "patrol" else _style_btn)
	if _btn_heli_rescue != null:
		var rescuing := (heli_state == "rescue_outbound" or heli_state == "rescue_hover")
		_set_btn_style(_btn_heli_rescue, _style_gold if rescuing else _style_active_orange)
	if _btn_heli_recall != null:
		var returning := (heli_state == "returning" or heli_state == "landing")
		_set_btn_style(_btn_heli_recall, _style_active_cyan if returning else _style_btn)


func _process(delta: float) -> void:
	if not visible or _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	if _surface_radar != null:
		_surface_radar.sweep_ang = fposmod(_surface_radar.sweep_ang + delta * 1.8, TAU)
		_surface_radar.queue_redraw()
	_update_timer += delta
	if _update_timer >= 0.10:
		_update_timer = 0.0
		_refresh_from_vessel()


func _refresh_from_vessel() -> void:
	if _vessel_ref == null or not is_instance_valid(_vessel_ref):
		return
	if _vessel_ref.has_method("get_vessel_telemetry_dict"):
		var tel_v: Variant = _vessel_ref.call("get_vessel_telemetry_dict")
		if tel_v is Dictionary:
			update_telemetry(tel_v as Dictionary)


func _apply_safe_area() -> void:
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, get_viewport(), 12.0)
	_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if _safe_root == null or get_viewport() == null:
		return
	var vp_sz := get_viewport().get_visible_rect().size
	var safe_w := maxf(vp_sz.x - _safe_root.offset_left + _safe_root.offset_right, 320.0)
	var safe_h := maxf(vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom, 260.0)
	_is_compact_w = safe_w < 1080.0
	_is_compact_h = safe_h < 460.0
	var ultra_narrow := safe_w < 860.0
	var pack_heli_1row := safe_h < 430.0

	var pad_h := 6.0 if _is_compact_w else 10.0
	for sb in [_style_btn, _style_active_cyan, _style_active_orange, _style_gold, _style_danger, _style_pressed]:
		if sb != null:
			sb.content_margin_left = pad_h
			sb.content_margin_right = pad_h

	if _lbl_speed != null:
		_lbl_speed.add_theme_font_size_override("font_size", 13 if _is_compact_w else 14)
	if _lbl_substatus != null:
		_lbl_substatus.add_theme_font_size_override("font_size", 12)

	if _heading_tape != null:
		var tape_w := 204.0 if ultra_narrow else (236.0 if _is_compact_w else 296.0)
		var tape_h := 40.0 if ultra_narrow else (42.0 if _is_compact_w else 44.0)
		_heading_tape.custom_minimum_size = Vector2(tape_w, tape_h)
		_heading_tape.offset_left = -tape_w * 0.5
		_heading_tape.offset_right = tape_w * 0.5
		_heading_tape.offset_bottom = tape_h

	var btn_fs := 12 if _is_compact_w else 13
	var ico_sz := 16 if _is_compact_w else 18
	if _top_right_bar != null:
		_top_right_bar.add_theme_constant_override("separation", 4 if _is_compact_w else 6)
		_top_right_bar.offset_left = -268.0 if ultra_narrow else (-332.0 if _is_compact_w else -416.0)
		_top_right_bar.offset_bottom = 52.0
	if _btn_tablet != null:
		_btn_tablet.text = "" if ultra_narrow else ("Tab" if _is_compact_w else "Tablet")
		_btn_tablet.custom_minimum_size = Vector2(48.0 if ultra_narrow else (70.0 if _is_compact_w else 96.0), 50.0)
		_btn_tablet.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_tablet, "tablet", 20 if ultra_narrow else ico_sz, Color(0.48, 0.92, 1.0))
	if _btn_photo != null:
		_btn_photo.custom_minimum_size = Vector2(48.0 if _is_compact_w else 52.0, 50.0)
	if _btn_autopilot != null:
		_btn_autopilot.custom_minimum_size = Vector2(76.0 if ultra_narrow else (92.0 if _is_compact_w else 114.0), 50.0)
		_btn_autopilot.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_autopilot, "compass", ico_sz, Color(0.48, 0.92, 1.0))
	if _btn_exit != null:
		_btn_exit.text = "Rời" if ultra_narrow else "Rời Tàu"
		_btn_exit.custom_minimum_size = Vector2(68.0 if ultra_narrow else (88.0 if _is_compact_w else 104.0), 50.0)
		_btn_exit.add_theme_font_size_override("font_size", btn_fs)
		UIIcons.apply_button_icon(_btn_exit, "anchor", ico_sz, Color(1.0, 0.80, 0.76))

	if _eot_slider != null:
		var eot_w := 88.0 if _is_compact_w else 96.0
		var eot_hh := 102.0 if _is_compact_h else 122.0
		_eot_slider.offset_right = eot_w
		_eot_slider.offset_top = -eot_hh
		_eot_slider.offset_bottom = eot_hh

	if _rudder_helm != null:
		var helm_w := 220.0 if _is_compact_w else 240.0
		var helm_h := 96.0 if _is_compact_h else 102.0
		_rudder_helm.custom_minimum_size = Vector2(helm_w, helm_h)
		_rudder_helm.offset_left = -helm_w
		_rudder_helm.offset_top = -(helm_h + 4.0)
		_rudder_helm.offset_bottom = -4.0

	if _right_stack != null:
		_right_stack.offset_top = 56.0
		_right_stack.offset_left = -246.0 if pack_heli_1row else -228.0
		_right_stack.offset_bottom = 224.0 if pack_heli_1row else 278.0
		_right_stack.add_theme_constant_override("separation", 4 if _is_compact_h else 5)
	if _nav_vb != null:
		_nav_vb.add_theme_constant_override("separation", 4 if _is_compact_h else 6)
	if _surface_radar != null:
		var rsz := 94.0 if _is_compact_h else 108.0
		_surface_radar.custom_minimum_size = Vector2(rsz, rsz)
	if _btn_gps_auto != null:
		_btn_gps_auto.custom_minimum_size = Vector2(102.0 if _is_compact_w else 108.0, 48.0 if _is_compact_h else 50.0)
		_btn_gps_auto.add_theme_font_size_override("font_size", btn_fs)
	if _btn_dock_port != null:
		_btn_dock_port.custom_minimum_size = Vector2(102.0 if _is_compact_w else 108.0, 48.0 if _is_compact_h else 50.0)
		_btn_dock_port.add_theme_font_size_override("font_size", btn_fs)

	if _btn_heli_recall != null and _heli_row1 != null and _heli_row2 != null:
		var target_row := _heli_row1 if pack_heli_1row else _heli_row2
		if _btn_heli_recall.get_parent() != target_row:
			_btn_heli_recall.reparent(target_row, false)
		_heli_row2.visible = not pack_heli_1row
	var heli_h := 48.0 if _is_compact_h else 50.0
	if _btn_heli_patrol != null:
		_btn_heli_patrol.custom_minimum_size = Vector2(82.0 if pack_heli_1row else 108.0, heli_h)
		_btn_heli_patrol.add_theme_font_size_override("font_size", btn_fs)
	if _btn_heli_rescue != null:
		_btn_heli_rescue.custom_minimum_size = Vector2(78.0 if pack_heli_1row else 104.0, heli_h)
		_btn_heli_rescue.add_theme_font_size_override("font_size", btn_fs)
	if _btn_heli_recall != null:
		_btn_heli_recall.custom_minimum_size = Vector2(76.0 if pack_heli_1row else 120.0, heli_h)
		_btn_heli_recall.add_theme_font_size_override("font_size", btn_fs)

	if _bot_bar != null:
		_bot_bar.add_theme_constant_override("separation", 4 if _is_compact_w else 6)
		_bot_bar.offset_top = -54.0 if _is_compact_h else -56.0
		_bot_bar.offset_bottom = -4.0
	_last_btn_visual_key = ""
	_sync_bottom_bar_layout(_is_walking_state)


func _sync_bottom_bar_layout(walking: bool) -> void:
	if _bot_bar != null:
		var eot_r := 94.0 if _is_compact_w else 104.0
		var helm_l := -226.0 if _is_compact_w else -248.0
		if walking:
			var joy_left := 168.0
			if _exploration_hud_ref != null and is_instance_valid(_exploration_hud_ref) and _exploration_hud_ref.has_method("get_joystick_right_edge_px"):
				var joy_right_global := float(_exploration_hud_ref.call("get_joystick_right_edge_px"))
				var safe_l := _safe_root.offset_left if _safe_root != null else 12.0
				joy_left = maxf(12.0, joy_right_global - safe_l + 14.0)
			_bot_bar.offset_left = joy_left
			_bot_bar.offset_right = -12.0
		else:
			_bot_bar.offset_left = eot_r
			_bot_bar.offset_right = helm_l

	var btn_h := 48.0 if _is_compact_h else 50.0
	var btn_fs := 12 if _is_compact_w else 13
	var cam_w := (112.0 if _is_compact_w else 124.0) if walking else (96.0 if _is_compact_w else 106.0)
	var walk_w := (124.0 if _is_compact_w else 142.0) if walking else (108.0 if _is_compact_w else 122.0)
	for b_cfg in [
		[_btn_cam, cam_w],
		[_btn_walk, walk_w],
		[_btn_water, 90.0 if _is_compact_w else 104.0],
		[_btn_cannon, 98.0 if _is_compact_w else 114.0],
	]:
		var btn: Button = b_cfg[0]
		if btn != null:
			btn.custom_minimum_size = Vector2(float(b_cfg[1]), btn_h)
			btn.add_theme_font_size_override("font_size", btn_fs)
