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
	_apply_safe_area()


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
	_lbl_substatus.add_theme_font_size_override("font_size", 11)
	_lbl_substatus.add_theme_color_override("font_color", Color(0.68, 0.90, 0.98))
	_lbl_substatus.text = "SAR: Đậu Sàn Đáp"
	_lbl_substatus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_vb.add_child(_lbl_substatus)

	# 2. Top-Center Scrolling Military Heading Tape (HDG + GPS Target Bearing)
	_heading_tape = TacticalHUDWidgets.HeadingTapeControl.new()
	_heading_tape.name = "HeadingTape"
	_heading_tape.accent_color = Color(0.38, 0.90, 1.0)
	_heading_tape.anchor_left = 0.5
	_heading_tape.anchor_right = 0.5
	_heading_tape.offset_left = -132.0
	_heading_tape.offset_top = 0.0
	_heading_tape.offset_right = 132.0
	_heading_tape.offset_bottom = 38.0
	_safe_root.add_child(_heading_tape)

	# 3. Top-Right Compact Bar (>= 44pt): Tablet, Photo, Tự Lái & Rời Tàu
	var top_r := HBoxContainer.new()
	top_r.name = "TopRightBar"
	top_r.anchor_left = 1.0
	top_r.anchor_right = 1.0
	top_r.offset_left = -388.0
	top_r.offset_bottom = 46.0
	top_r.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_theme_constant_override("separation", 6)
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(top_r)

	var b_tab := _make_btn("Tablet", Vector2(88, 44), _style_btn, Color(0.94, 0.99, 1.0), "tablet", Color(0.48, 0.92, 1.0))
	b_tab.pressed.connect(func() -> void: tablet_requested.emit(0))
	top_r.add_child(b_tab)

	var b_photo := _make_btn("", Vector2(46, 44), _style_btn, Color(0.94, 0.99, 1.0), "camera", Color.WHITE)
	b_photo.pressed.connect(func() -> void: photo_mode_requested.emit())
	top_r.add_child(b_photo)

	_btn_autopilot = _make_btn("Tự Lái", Vector2(108, 44), _style_btn, Color(0.94, 0.99, 1.0), "compass", Color(0.48, 0.92, 1.0))
	_btn_autopilot.pressed.connect(func() -> void: action_pressed.emit("autopilot"))
	top_r.add_child(_btn_autopilot)

	var b_exit := _make_btn("Rời Tàu", Vector2(96, 44), _style_danger, Color(1.0, 0.93, 0.90), "anchor", Color(1.0, 0.80, 0.76))
	b_exit.pressed.connect(func() -> void: exit_vessel_pressed.emit())
	top_r.add_child(b_exit)

	# 4. Contextual Onboard [E] Interact Button (shown ONLY in Walk Mode near Helm / Heli Ops / Gangway)
	_btn_onboard_interact = _make_btn("[E] Cầm Lái Tàu CSB 8002", Vector2(260, 46), _style_gold, Color(1.0, 0.96, 0.72), "helm", Color(1.0, 0.92, 0.50))
	_btn_onboard_interact.name = "OnboardInteractBtn"
	_btn_onboard_interact.anchor_left = 0.5
	_btn_onboard_interact.anchor_right = 0.5
	_btn_onboard_interact.offset_left = -150.0
	_btn_onboard_interact.offset_top = 46.0
	_btn_onboard_interact.offset_right = 150.0
	_btn_onboard_interact.offset_bottom = 92.0
	_btn_onboard_interact.visible = false
	_btn_onboard_interact.pressed.connect(func() -> void: action_pressed.emit("onboard_interact"))
	_safe_root.add_child(_btn_onboard_interact)

	# 5. Left Interactive Engine Order Telegraph (EOT) Throttle Slider (FLANK..ASTERN, hidden during walk mode!)
	_eot_slider = TacticalHUDWidgets.EOTThrottleSlider.new()
	_eot_slider.name = "EOTThrottleSlider"
	_eot_slider.accent_color = Color(0.36, 0.90, 1.0)
	_eot_slider.anchor_top = 0.5
	_eot_slider.anchor_bottom = 0.5
	_eot_slider.offset_left = 0.0
	_eot_slider.offset_top = -112.0
	_eot_slider.offset_right = 82.0
	_eot_slider.offset_bottom = 112.0
	_eot_slider.throttle_changed.connect(_on_eot_throttle_changed)
	_safe_root.add_child(_eot_slider)

	# 6. Right Column: Compact Surface Radar PPI (96x96) + 2-Row SAR Helicopter Cluster (clears Bottom-Right Helm!)
	var right_vb := VBoxContainer.new()
	right_vb.name = "RightTacticalStack"
	right_vb.anchor_left = 1.0
	right_vb.anchor_top = 0.0
	right_vb.anchor_right = 1.0
	right_vb.offset_left = -204.0
	right_vb.offset_top = 50.0
	right_vb.offset_right = 0.0
	right_vb.offset_bottom = 248.0
	right_vb.add_theme_constant_override("separation", 4)
	right_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(right_vb)

	var radar_row := HBoxContainer.new()
	radar_row.alignment = BoxContainer.ALIGNMENT_END
	radar_row.add_theme_constant_override("separation", 6)
	radar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vb.add_child(radar_row)

	# V6.0 Wave 2: Separate GPS Autopilot & One-Tap Auto-Dock buttons cleanly flanking SurfaceRadarMini
	var nav_vb := VBoxContainer.new()
	nav_vb.name = "GPSAndDockStack"
	nav_vb.add_theme_constant_override("separation", 6)
	nav_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar_row.add_child(nav_vb)

	_btn_gps_auto = _make_btn("Chạy GPS", Vector2(100, 46), _style_btn, Color(0.94, 0.99, 1.0), "gps", Color(1.0, 0.90, 0.42))
	_btn_gps_auto.name = "GPSAutopilotBtn"
	_btn_gps_auto.pressed.connect(func() -> void: action_pressed.emit("gps_auto"))
	nav_vb.add_child(_btn_gps_auto)

	_btn_dock_port = _make_btn("Neo Cảng", Vector2(100, 46), _style_btn, Color(0.94, 0.99, 1.0), "anchor", Color(0.56, 0.94, 1.0))
	_btn_dock_port.name = "AutoDockPortBtn"
	_btn_dock_port.pressed.connect(func() -> void: action_pressed.emit("autopilot_return"))
	nav_vb.add_child(_btn_dock_port)

	_surface_radar = TacticalHUDWidgets.SurfaceRadarMini.new()
	_surface_radar.name = "SurfaceRadarMini"
	_surface_radar.custom_minimum_size = Vector2(98.0, 98.0)
	radar_row.add_child(_surface_radar)

	var heli_row1 := HBoxContainer.new()
	heli_row1.alignment = BoxContainer.ALIGNMENT_END
	heli_row1.add_theme_constant_override("separation", 4)
	heli_row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vb.add_child(heli_row1)

	_btn_heli_patrol = _make_btn("Tuần Tra", Vector2(100, 44), _style_btn, Color(0.94, 0.99, 1.0), "helicopter", Color(0.48, 0.92, 1.0))
	_btn_heli_patrol.pressed.connect(func() -> void: action_pressed.emit("heli_patrol"))
	heli_row1.add_child(_btn_heli_patrol)

	_btn_heli_rescue = _make_btn("Cứu Hộ", Vector2(96, 44), _style_active_orange, Color(1.0, 0.95, 0.88), "sos", Color(1.0, 0.90, 0.65))
	_btn_heli_rescue.pressed.connect(func() -> void: action_pressed.emit("heli_rescue"))
	heli_row1.add_child(_btn_heli_rescue)

	var heli_row2 := HBoxContainer.new()
	heli_row2.alignment = BoxContainer.ALIGNMENT_END
	heli_row2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_vb.add_child(heli_row2)

	_btn_heli_recall = _make_btn("Về Tàu", Vector2(114, 44), _style_btn, Color(0.94, 0.99, 1.0), "land", Color(0.48, 0.92, 1.0))
	_btn_heli_recall.pressed.connect(func() -> void: action_pressed.emit("heli_recall"))
	heli_row2.add_child(_btn_heli_recall)

	# 7. Bottom-Right Multi-Touch Rudder Helm Control (Slider + PORT / GIỮA 0° / STBD, hidden in Walk Mode!)
	_rudder_helm = TacticalHUDWidgets.RudderHelmControl.new()
	_rudder_helm.name = "RudderHelmControl"
	_rudder_helm.max_rudder_deg = 35.0
	_rudder_helm.accent_color = Color(0.36, 0.90, 1.0)
	_rudder_helm.anchor_left = 1.0
	_rudder_helm.anchor_top = 1.0
	_rudder_helm.anchor_right = 1.0
	_rudder_helm.anchor_bottom = 1.0
	_rudder_helm.offset_left = -218.0
	_rudder_helm.offset_top = -92.0
	_rudder_helm.offset_right = 0.0
	_rudder_helm.offset_bottom = -4.0
	_rudder_helm.rudder_changed.connect(_on_rudder_helm_changed)
	_safe_root.add_child(_rudder_helm)

	# 8. Bottom-Center Tactical Action Bar (fits cleanly between EOT Slider & Bottom-Right RudderHelmControl!)
	_bot_bar = HBoxContainer.new()
	_bot_bar.name = "BottomTacticalBar"
	_bot_bar.anchor_left = 0.0
	_bot_bar.anchor_top = 1.0
	_bot_bar.anchor_right = 1.0
	_bot_bar.anchor_bottom = 1.0
	_bot_bar.offset_left = 90.0
	_bot_bar.offset_top = -52.0
	_bot_bar.offset_right = -226.0
	_bot_bar.offset_bottom = -4.0
	_bot_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_bot_bar.add_theme_constant_override("separation", 5)
	_bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_bot_bar)

	_btn_cam = _make_btn("Buồng Lái", Vector2(98, 46), _style_btn, Color(0.94, 0.99, 1.0), "eye", Color.WHITE)
	_btn_cam.pressed.connect(func() -> void: action_pressed.emit("toggle_cam"))
	_bot_bar.add_child(_btn_cam)

	_btn_walk = _make_btn("Đi Dạo", Vector2(102, 46), _style_btn, Color(0.94, 0.99, 1.0), "walk", Color(0.56, 0.94, 1.0))
	_btn_walk.pressed.connect(func() -> void: action_pressed.emit("toggle_walk"))
	_bot_bar.add_child(_btn_walk)

	_btn_water = _make_btn("Vòi Rồng", Vector2(96, 46), _style_btn, Color(0.94, 0.99, 1.0), "water_cannon", Color(0.46, 0.92, 1.0))
	_btn_water.pressed.connect(func() -> void: action_pressed.emit("water_cannon"))
	_bot_bar.add_child(_btn_water)

	_btn_cannon = _make_btn("Pháo 23mm", Vector2(106, 46), _style_active_orange, Color(1.0, 0.95, 0.88), "cannon", Color(1.0, 0.88, 0.54))
	_btn_cannon.pressed.connect(func() -> void: action_pressed.emit("autocannon"))
	_bot_bar.add_child(_btn_cannon)


func _on_eot_throttle_changed(val: float) -> void:
	throttle_selected.emit(val)
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_throttle_override"):
		_vessel_ref.call("set_throttle_override", val)


func _on_rudder_helm_changed(val: float) -> void:
	rudder_changed.emit(val)
	if _vessel_ref != null and is_instance_valid(_vessel_ref) and _vessel_ref.has_method("set_touch_rudder"):
		_vessel_ref.call("set_touch_rudder", val)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.94, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	return TacticalHUDWidgets.make_naval_btn(lbl, min_sz, style, _style_pressed, col, icon_id, icon_tint, 12)


func _set_btn_style(btn: Button, style: StyleBox) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


# ==============================================================================
# PUBLIC API
# ==============================================================================
func show_for_vessel(vessel: Node) -> void:
	_vessel_ref = vessel
	if _rudder_helm != null:
		_rudder_helm.reset_rudder(true)
	visible = (vessel != null)
	if visible:
		_refresh_from_vessel()


func hide_hud() -> void:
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

	if _rudder_helm != null:
		_rudder_helm.visible = not walking
		_rudder_helm.set_actual_rudder(rudder_norm, heel_deg)

	if _bot_bar != null:
		_bot_bar.offset_left = 152.0 if walking else 90.0
		_bot_bar.offset_right = -12.0 if walking else -226.0

	if _surface_radar != null:
		_surface_radar.ship_pos = wpos2
		_surface_radar.ship_heading_deg = hdg

	if _btn_onboard_interact != null:
		var show_ob := walking and not onboard_prompt.is_empty()
		_btn_onboard_interact.visible = show_ob
		if show_ob:
			_btn_onboard_interact.text = onboard_prompt
			UIIcons.apply_button_icon(_btn_onboard_interact, UIIcons.infer_icon_from_text(onboard_prompt), 18, Color(1.0, 0.92, 0.50))

	if _btn_cam != null:
		_btn_cam.text = "Ngoài Tàu" if (cam_mode == 1 and not walking) else "Buồng Lái"
		_set_btn_style(_btn_cam, _style_active_cyan if (cam_mode == 1 and not walking) else _style_btn)

	if _btn_walk != null:
		_btn_walk.text = "Về Lái" if walking else "Đi Dạo"
		UIIcons.apply_button_icon(_btn_walk, "helm" if walking else "walk", 17, Color(1.0, 0.92, 0.50) if walking else Color(0.56, 0.94, 1.0))
		_set_btn_style(_btn_walk, _style_gold if walking else _style_btn)

	if _btn_water != null:
		_btn_water.text = "Tắt Vòi Rồng" if water_on else "Vòi Rồng"
		_set_btn_style(_btn_water, _style_active_cyan if water_on else _style_btn)

	if _btn_cannon != null:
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
