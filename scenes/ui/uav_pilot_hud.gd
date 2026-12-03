extends CanvasLayer
class_name UAVPilotHUD

## V5.0 Wave 2 (Ready for Wave 4) — Tactical UAV / Personal Drone Pilot Cockpit HUD
## - Modern Naval Glass (<14% footprint), 100% vector UIIcons (zero emojis!)
## - Top-Center HeadingTapeControl + Electro-Optical / Infrared Crosshair Reticle
## - Compact ALT / SPD / DIST / BAT flight telemetry bars
## - Camera Mode Switcher (TPP Theo Đuôi / EO Quang Học / IR Hồng Ngoại), Zoom (1x / 2x / 4x),
##   Flight Modes (Tự Lái / Quỹ Đạo Ngắm Cảnh / RTH Về Điểm Xuất Phát), Chụp Ảnh & Rời Ghế / Thu Hồi

signal camera_mode_selected(mode_id: String)
signal zoom_selected(zoom_mult: float)
signal flight_mode_selected(mode_id: String)
signal photo_requested
signal exit_uav_pressed


class UAVReticleControl extends Control:
	var cam_mode: String = "tpp" # "tpp" | "eo" | "ir"
	var zoom_mult: float = 1.0
	var alt_m: float = 65.0
	var spd_kt: float = 0.0
	var pitch_deg: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 120.0 or h < 120.0:
			return
		var c := size * 0.5
		var font := ThemeDB.fallback_font

		var is_ir := (cam_mode == "ir")
		var is_eo := (cam_mode == "eo")
		var ret_col := Color(1.0, 0.72, 0.24, 0.86) if is_ir else (Color(0.32, 0.98, 0.76, 0.84) if is_eo else Color(0.56, 0.92, 1.0, 0.56))

		# Subtle IR thermal edge vignette when in IR mode
		if is_ir:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.18, 0.08, 0.01, 0.10), true)

		# Center EO/IR Optical Crosshair (clean open center!)
		var gap := 12.0
		var arm := 26.0 if (is_eo or is_ir) else 16.0
		draw_line(c - Vector2(gap + arm, 0.0), c - Vector2(gap, 0.0), ret_col, 1.5, true)
		draw_line(c + Vector2(gap, 0.0), c + Vector2(gap + arm, 0.0), ret_col, 1.5, true)
		draw_line(c - Vector2(0.0, gap + arm * 0.75), c - Vector2(0.0, gap), ret_col, 1.5, true)
		draw_line(c + Vector2(0.0, gap), c + Vector2(0.0, gap + arm * 0.75), ret_col, 1.5, true)
		draw_circle(c, 2.2, ret_col)

		# Corner viewfinder framing brackets for EO & IR electro-optical sensors
		if is_eo or is_ir:
			var bw := minf(w * 0.26, 170.0)
			var bh := minf(h * 0.24, 96.0)
			var cl := 18.0
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					var corner := c + Vector2(sx * bw, sy * bh)
					draw_line(corner, corner - Vector2(sx * cl, 0.0), ret_col, 1.8, true)
					draw_line(corner, corner - Vector2(0.0, sy * cl), ret_col, 1.8, true)

			# Subtle pitch horizon bars
			var py_off := clampf(pitch_deg * 1.4, -36.0, 36.0)
			draw_line(c + Vector2(-58.0, py_off), c + Vector2(-34.0, py_off), Color(ret_col.r, ret_col.g, ret_col.b, 0.52), 1.2, true)
			draw_line(c + Vector2(34.0, py_off), c + Vector2(58.0, py_off), Color(ret_col.r, ret_col.g, ret_col.b, 0.52), 1.2, true)

			if font != null:
				var sensor_tag := "IR-FLIR · %.0fx" % zoom_mult if is_ir else "EO-OPT · %.0fx" % zoom_mult
				draw_string(font, c + Vector2(-bw + 6.0, -bh + 14.0), sensor_tag, HORIZONTAL_ALIGNMENT_LEFT, 120.0, 10, ret_col)


var _uav_ref: Node = null
var _safe_root: Control = null
var _reticle: UAVReticleControl = null
var _heading_tape: TacticalHUDWidgets.HeadingTapeControl = null

var _lbl_callsign: Label = null
var _lbl_alt: Label = null
var _lbl_spd: Label = null
var _lbl_dist: Label = null
var _lbl_bat: Label = null

var _cam_btns: Dictionary = {}    # "tpp"/"eo"/"ir" -> Button
var _zoom_btns: Dictionary = {}   # "1"/"2"/"4" -> Button
var _mode_btns: Dictionary = {}   # "manual"/"orbit"/"rth" -> Button

var _cur_cam_mode: String = "tpp"
var _cur_zoom: float = 1.0
var _cur_flight_mode: String = "manual"
var _update_timer: float = 0.0

var _style_glass: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_active: StyleBoxFlat = null
var _style_gold: StyleBoxFlat = null
var _style_danger: StyleBoxFlat = null
var _style_pressed: StyleBoxFlat = null


func _ready() -> void:
	layer = 14
	visible = false
	_init_styles()
	_build_ui()
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _init_styles() -> void:
	_style_glass = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 12, 10.0, 5.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 10, 9.0, 5.0, 1
	)
	_style_active = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.34, 0.42, 0.92), Color(0.36, 0.98, 0.86, 0.96), 10, 9.0, 5.0, 1
	)
	_style_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.20, 0.14, 0.04, 0.92), TacticalHUDWidgets.BORDER_BRASS, 10, 9.0, 5.0, 1
	)
	_style_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.32, 0.09, 0.11, 0.90), TacticalHUDWidgets.BORDER_DANGER, 10, 9.0, 5.0, 1
	)
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.14, 0.44, 0.56, 0.96), Color(0.84, 0.98, 1.0, 0.98), 10, 9.0, 5.0, 1
	)


func _build_ui() -> void:
	# Optical crosshair spans entire viewport cleanly (MOUSE_FILTER_IGNORE)
	_reticle = UAVReticleControl.new()
	_reticle.name = "UAVReticle"
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_reticle)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left UAV Callsign & Battery Pill
	var top_p := PanelContainer.new()
	top_p.name = "UAVStatusPill"
	top_p.add_theme_stylebox_override("panel", _style_glass)
	top_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(top_p)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 7)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_p.add_child(top_hb)
	top_hb.add_child(UIIcons.make_icon_rect("uav", 18, Color(0.34, 0.98, 0.76)))

	_lbl_callsign = Label.new()
	_lbl_callsign.add_theme_font_size_override("font_size", 13)
	_lbl_callsign.add_theme_color_override("font_color", Color(0.94, 0.99, 1.0))
	_lbl_callsign.text = "UAV-01 · Trinh Sát Biển"
	_lbl_callsign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(_lbl_callsign)

	top_hb.add_child(UIIcons.make_icon_rect("battery", 15, Color(0.46, 0.98, 0.68)))
	_lbl_bat = Label.new()
	_lbl_bat.add_theme_font_size_override("font_size", 12)
	_lbl_bat.add_theme_color_override("font_color", Color(0.56, 0.98, 0.74))
	_lbl_bat.text = "98%"
	_lbl_bat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(_lbl_bat)

	# 2. Top-Center HeadingTapeControl
	_heading_tape = TacticalHUDWidgets.HeadingTapeControl.new()
	_heading_tape.name = "HeadingTape"
	_heading_tape.accent_color = Color(0.34, 0.98, 0.76)
	_heading_tape.anchor_left = 0.5
	_heading_tape.anchor_right = 0.5
	_heading_tape.offset_left = -132.0
	_heading_tape.offset_top = 0.0
	_heading_tape.offset_right = 132.0
	_heading_tape.offset_bottom = 38.0
	_safe_root.add_child(_heading_tape)

	# 3. Top-Right: Chụp Ảnh + Rời Ghế / Thu Hồi (>= 44pt)
	var top_r := HBoxContainer.new()
	top_r.name = "TopRightBar"
	top_r.anchor_left = 1.0
	top_r.anchor_right = 1.0
	top_r.offset_left = -280.0
	top_r.offset_bottom = 46.0
	top_r.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_theme_constant_override("separation", 6)
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(top_r)

	var b_photo := _make_btn("Chụp Ảnh", Vector2(106, 44), _style_gold, Color(1.0, 0.96, 0.70), "photo", Color(1.0, 0.90, 0.44))
	b_photo.pressed.connect(func() -> void: photo_requested.emit())
	top_r.add_child(b_photo)

	var b_exit := _make_btn("Rời Ghế / Thu Hồi", Vector2(150, 44), _style_danger, Color(1.0, 0.94, 0.92), "exit", Color(1.0, 0.80, 0.76))
	b_exit.pressed.connect(func() -> void: exit_uav_pressed.emit())
	top_r.add_child(b_exit)

	# 4. Left-Center Compact Flight Telemetry Readouts (ALT / SPD / DIST)
	var tel_panel := PanelContainer.new()
	tel_panel.name = "FlightTelemetryBox"
	tel_panel.anchor_top = 0.5
	tel_panel.anchor_bottom = 0.5
	tel_panel.offset_left = 0.0
	tel_panel.offset_top = -126.0
	tel_panel.offset_right = 114.0
	tel_panel.offset_bottom = -20.0
	tel_panel.add_theme_stylebox_override("panel", _style_glass)
	tel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(tel_panel)

	var tel_vb := VBoxContainer.new()
	tel_vb.add_theme_constant_override("separation", 5)
	tel_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_panel.add_child(tel_vb)

	_lbl_alt = Label.new()
	_lbl_alt.add_theme_font_size_override("font_size", 12)
	_lbl_alt.add_theme_color_override("font_color", Color(0.46, 0.98, 0.86))
	_lbl_alt.text = "ALT   65 m"
	_lbl_alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_alt)

	_lbl_spd = Label.new()
	_lbl_spd.add_theme_font_size_override("font_size", 12)
	_lbl_spd.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0))
	_lbl_spd.text = "SPD   42 kt"
	_lbl_spd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_spd)

	_lbl_dist = Label.new()
	_lbl_dist.add_theme_font_size_override("font_size", 12)
	_lbl_dist.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_lbl_dist.text = "DIST 240 m"
	_lbl_dist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_dist)

	# 5. Right-Center Zoom Controls (1x / 2x / 4x)
	var zoom_vb := VBoxContainer.new()
	zoom_vb.name = "ZoomRail"
	zoom_vb.anchor_left = 1.0
	zoom_vb.anchor_top = 0.5
	zoom_vb.anchor_right = 1.0
	zoom_vb.anchor_bottom = 0.5
	zoom_vb.offset_left = -64.0
	zoom_vb.offset_top = -76.0
	zoom_vb.offset_right = 0.0
	zoom_vb.offset_bottom = 76.0
	zoom_vb.add_theme_constant_override("separation", 6)
	zoom_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(zoom_vb)

	for z_def in [["1x", 1.0], ["2x", 2.0], ["4x", 4.0]]:
		var z_lbl: String = str(z_def[0])
		var z_val: float = float(z_def[1])
		var bz := _make_btn(z_lbl, Vector2(60, 44), _style_btn, Color(0.94, 0.99, 1.0), "", Color.WHITE)
		bz.pressed.connect(func() -> void: _select_zoom(z_val))
		zoom_vb.add_child(bz)
		_zoom_btns[z_lbl] = bz

	# 6. Bottom-Center Controls: Camera Modes (TPP/EO/IR) + Flight Modes (Tự Lái / Quỹ Đạo / RTH)
	var bot_hb := HBoxContainer.new()
	bot_hb.name = "BottomUAVControls"
	bot_hb.anchor_left = 0.5
	bot_hb.anchor_top = 1.0
	bot_hb.anchor_right = 0.5
	bot_hb.anchor_bottom = 1.0
	bot_hb.offset_left = -380.0
	bot_hb.offset_top = -56.0
	bot_hb.offset_right = 380.0
	bot_hb.offset_bottom = -8.0
	bot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_hb.add_theme_constant_override("separation", 6)
	bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(bot_hb)

	for c_def in [
		["tpp", "TPP Theo Đuôi", "drone"],
		["eo", "EO Quang Học", "camera"],
		["ir", "IR Hồng Ngoại", "radar"],
	]:
		var cid: String = str(c_def[0])
		var bc := _make_btn(str(c_def[1]), Vector2(114, 44), _style_btn, Color(0.94, 0.99, 1.0), str(c_def[2]), Color(0.46, 0.96, 0.88))
		bc.pressed.connect(func() -> void: _select_cam_mode(cid))
		bot_hb.add_child(bc)
		_cam_btns[cid] = bc

	for m_def in [
		["manual", "Tự Lái", "helm"],
		["orbit", "Quỹ Đạo", "compass"],
		["rth", "RTH Về Đảo", "home"],
	]:
		var mid: String = str(m_def[0])
		var bm := _make_btn(str(m_def[1]), Vector2(102, 44), _style_btn, Color(0.94, 0.99, 1.0), str(m_def[2]), Color(1.0, 0.88, 0.44))
		bm.pressed.connect(func() -> void: _select_flight_mode(mid))
		bot_hb.add_child(bm)
		_mode_btns[mid] = bm

	_refresh_button_highlights()


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.94, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	return TacticalHUDWidgets.make_naval_btn(lbl, min_sz, style, _style_pressed, col, icon_id, icon_tint, 11)


func _set_btn_style(btn: Button, style: StyleBox) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


func _select_cam_mode(mode_id: String) -> void:
	_cur_cam_mode = mode_id
	if _reticle != null:
		_reticle.cam_mode = mode_id
		_reticle.queue_redraw()
	_refresh_button_highlights()
	camera_mode_selected.emit(mode_id)


func _select_zoom(mult: float) -> void:
	_cur_zoom = mult
	if _reticle != null:
		_reticle.zoom_mult = mult
		_reticle.queue_redraw()
	_refresh_button_highlights()
	zoom_selected.emit(mult)


func _select_flight_mode(mode_id: String) -> void:
	_cur_flight_mode = mode_id
	_refresh_button_highlights()
	flight_mode_selected.emit(mode_id)


func _refresh_button_highlights() -> void:
	for k: String in _cam_btns.keys():
		_set_btn_style(_cam_btns[k] as Button, _style_active if k == _cur_cam_mode else _style_btn)
	for k: String in _zoom_btns.keys():
		var want := "%.0fx" % _cur_zoom
		_set_btn_style(_zoom_btns[k] as Button, _style_active if k == want else _style_btn)
	for k: String in _mode_btns.keys():
		_set_btn_style(_mode_btns[k] as Button, _style_gold if k == _cur_flight_mode else _style_btn)


# ==============================================================================
# PUBLIC API (Wave 4 Plug-and-Play Ready)
# ==============================================================================
func show_for_uav(uav_node: Node = null, callsign: String = "UAV-01 · Trinh Sát Biển") -> void:
	_uav_ref = uav_node
	if _lbl_callsign != null:
		_lbl_callsign.text = callsign
	visible = true
	_refresh_button_highlights()
	if _reticle != null:
		_reticle.queue_redraw()


func hide_hud() -> void:
	_uav_ref = null
	visible = false


func update_telemetry(data: Dictionary) -> void:
	if data.is_empty():
		return
	var hdg := float(data.get("heading_deg", 0.0))
	var alt := float(data.get("alt_m", 0.0))
	var spd_mps := float(data.get("speed_mps", 0.0))
	var spd_kt := spd_mps * 1.94384
	var dist := float(data.get("dist_m", 0.0))
	var bat := int(round(clampf(float(data.get("battery_pct", 100.0)), 0.0, 100.0)))
	var wpos: Vector3 = data.get("world_pos", Vector3.ZERO) as Vector3 if data.get("world_pos") is Vector3 else Vector3.ZERO

	if data.has("cam_mode"):
		_cur_cam_mode = str(data["cam_mode"])
	if data.has("zoom"):
		_cur_zoom = float(data["zoom"])
	if data.has("flight_mode"):
		_cur_flight_mode = str(data["flight_mode"])

	if _heading_tape != null:
		_heading_tape.set_heading_and_gps(hdg, wpos)
	if _lbl_alt != null:
		_lbl_alt.text = "ALT  %3.0f m" % alt
	if _lbl_spd != null:
		_lbl_spd.text = "SPD  %3.0f kt" % spd_kt
	if _lbl_dist != null:
		if dist >= 1000.0:
			_lbl_dist.text = "DIST %.2f km" % (dist / 1000.0)
		else:
			_lbl_dist.text = "DIST %3.0f m" % dist
	if _lbl_bat != null:
		_lbl_bat.text = "%d%%" % bat
	if _reticle != null:
		_reticle.cam_mode = _cur_cam_mode
		_reticle.zoom_mult = _cur_zoom
		_reticle.alt_m = alt
		_reticle.spd_kt = spd_kt
		_reticle.pitch_deg = float(data.get("pitch_deg", 0.0))
		_reticle.queue_redraw()
	_refresh_button_highlights()


func _process(delta: float) -> void:
	if not visible or _uav_ref == null or not is_instance_valid(_uav_ref):
		return
	_update_timer += delta
	if _update_timer >= 0.10:
		_update_timer = 0.0
		if _uav_ref.has_method("get_uav_telemetry_dict"):
			var d: Variant = _uav_ref.call("get_uav_telemetry_dict")
			if d is Dictionary:
				update_telemetry(d as Dictionary)


func _apply_safe_area() -> void:
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, get_viewport(), 12.0)
