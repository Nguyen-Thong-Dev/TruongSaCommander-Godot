extends CanvasLayer
class_name CSB8002HUD

## Dedicated Tàu Cảnh Sát Biển CSB 8002 · DN-2000 Tactical & Onboard HUD
## - >88% open ocean visibility, strict iPhone Landscape DisplayServer.get_display_safe_area() compliance
## - MOUSE_FILTER_IGNORE on all background/layout containers so touch right-drag camera & aim NEVER get blocked
## - Top slim telemetry pill + contextual onboard [E] interact button when in Seamless Walk Mode
## - Left thumb throttle rail (Hết Tốc / Nửa / Dừng / Lùi) + rudder readout (auto-hides in Walk Mode)
## - Right SAR Heli cluster (Tuần Tra / Cứu Hộ / Về Tàu)
## - Bottom compact tactical bar (Buồng Lái/Ngoài, Đi Dạo Khoang, Vòi Rồng, Pháo 23mm, Tự Lái, Rời Tàu)

signal action_pressed(action_id: String)
signal throttle_selected(throttle_norm: float)
signal tablet_requested(tab_idx: int)
signal photo_mode_requested
signal exit_vessel_pressed

var _vessel_ref: Node = null
var _safe_root: Control = null
var _lbl_telemetry: Label = null
var _lbl_rudder: Label = null
var _left_throttle_rail: VBoxContainer = null
var _btn_onboard_interact: Button = null

var _btn_cam: Button = null
var _btn_walk: Button = null
var _btn_water: Button = null
var _btn_cannon: Button = null
var _btn_autopilot: Button = null
var _btn_heli_patrol: Button = null
var _btn_heli_rescue: Button = null
var _btn_heli_recall: Button = null

var _update_timer: float = 0.0

var _style_pill: StyleBoxFlat = null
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
	_style_pill = StyleBoxFlat.new()
	_style_pill.bg_color = Color(0.03, 0.11, 0.21, 0.84)
	_style_pill.border_width_left = 1
	_style_pill.border_width_top = 1
	_style_pill.border_width_right = 1
	_style_pill.border_width_bottom = 1
	_style_pill.border_color = Color(0.35, 0.84, 0.98, 0.72)
	_style_pill.corner_radius_top_left = 16
	_style_pill.corner_radius_top_right = 16
	_style_pill.corner_radius_bottom_right = 16
	_style_pill.corner_radius_bottom_left = 16
	_style_pill.content_margin_left = 14.0
	_style_pill.content_margin_top = 7.0
	_style_pill.content_margin_right = 14.0
	_style_pill.content_margin_bottom = 7.0

	_style_btn = _style_pill.duplicate() as StyleBoxFlat
	_style_btn.corner_radius_top_left = 12
	_style_btn.corner_radius_top_right = 12
	_style_btn.corner_radius_bottom_right = 12
	_style_btn.corner_radius_bottom_left = 12
	_style_btn.content_margin_left = 10.0
	_style_btn.content_margin_right = 10.0

	_style_active_cyan = _style_btn.duplicate() as StyleBoxFlat
	_style_active_cyan.bg_color = Color(0.06, 0.34, 0.48, 0.92)
	_style_active_cyan.border_color = Color(0.46, 0.95, 1.0, 0.96)

	_style_active_orange = _style_btn.duplicate() as StyleBoxFlat
	_style_active_orange.bg_color = Color(0.46, 0.16, 0.05, 0.92)
	_style_active_orange.border_color = Color(1.0, 0.56, 0.24, 0.96)

	_style_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_gold.bg_color = Color(0.20, 0.15, 0.04, 0.92)
	_style_gold.border_color = Color(0.98, 0.82, 0.30, 0.95)

	_style_danger = _style_btn.duplicate() as StyleBoxFlat
	_style_danger.bg_color = Color(0.34, 0.09, 0.11, 0.88)
	_style_danger.border_color = Color(1.0, 0.52, 0.44, 0.92)

	_style_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_pressed.bg_color = Color(0.14, 0.44, 0.56, 0.96)


func _build_ui() -> void:
	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Slim Telemetry Pill
	var top_p := PanelContainer.new()
	top_p.name = "TelemetryPill"
	top_p.add_theme_stylebox_override("panel", _style_pill)
	top_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(top_p)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 7)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_p.add_child(top_hb)
	top_hb.add_child(UIIcons.make_icon_rect("csb", 18, Color(1.0, 0.72, 0.34)))

	_lbl_telemetry = Label.new()
	_lbl_telemetry.add_theme_font_size_override("font_size", 13)
	_lbl_telemetry.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	_lbl_telemetry.text = "CSB 8002 · DN-2000 | 0.0 kt | HDG 180° | SAR: Đậu Sàn Đáp"
	_lbl_telemetry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(_lbl_telemetry)

	# 2. Top-Right Compact Bar (>= 44pt iOS Safe-Area): Tablet, Photo, Tự Lái & Rời Tàu
	var top_r := HBoxContainer.new()
	top_r.name = "TopRightBar"
	top_r.anchor_left = 1.0
	top_r.anchor_right = 1.0
	top_r.offset_left = -420.0
	top_r.offset_bottom = 46.0
	top_r.alignment = BoxContainer.ALIGNMENT_END
	top_r.add_theme_constant_override("separation", 6)
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(top_r)

	var b_tab := _make_btn("Tablet", Vector2(92, 44), _style_btn, Color(0.94, 0.99, 1.0), "tablet", Color(0.48, 0.92, 1.0))
	b_tab.pressed.connect(func() -> void: tablet_requested.emit(0))
	top_r.add_child(b_tab)

	var b_photo := _make_btn("", Vector2(46, 44), _style_btn, Color(0.94, 0.99, 1.0), "camera", Color.WHITE)
	b_photo.pressed.connect(func() -> void: photo_mode_requested.emit())
	top_r.add_child(b_photo)

	_btn_autopilot = _make_btn("Tự Lái", Vector2(118, 44), _style_btn, Color(0.94, 0.99, 1.0), "compass", Color(0.48, 0.92, 1.0))
	_btn_autopilot.pressed.connect(func() -> void: action_pressed.emit("autopilot"))
	top_r.add_child(_btn_autopilot)

	var b_exit := _make_btn("Rời Tàu", Vector2(102, 44), _style_danger, Color(1.0, 0.93, 0.90), "anchor", Color(1.0, 0.80, 0.76))
	b_exit.pressed.connect(func() -> void: exit_vessel_pressed.emit())
	top_r.add_child(b_exit)

	# 3. Top-Center Contextual Onboard [E] Interact Button (shown ONLY in Walk Mode near Helm / Heli Ops / Gangway)
	_btn_onboard_interact = _make_btn("[E] Cầm Lái Tàu CSB 8002", Vector2(260, 46), _style_gold, Color(1.0, 0.96, 0.72), "helm", Color(1.0, 0.92, 0.50))
	_btn_onboard_interact.name = "OnboardInteractBtn"
	_btn_onboard_interact.anchor_left = 0.5
	_btn_onboard_interact.anchor_right = 0.5
	_btn_onboard_interact.offset_left = -150.0
	_btn_onboard_interact.offset_top = 50.0
	_btn_onboard_interact.offset_right = 150.0
	_btn_onboard_interact.offset_bottom = 96.0
	_btn_onboard_interact.visible = false
	_btn_onboard_interact.pressed.connect(func() -> void: action_pressed.emit("onboard_interact"))
	_safe_root.add_child(_btn_onboard_interact)

	# 4. Left Thumb Throttle Rail (shifted up above mobile virtual joystick zone)
	_left_throttle_rail = VBoxContainer.new()
	_left_throttle_rail.name = "ThrottleRail"
	_left_throttle_rail.anchor_top = 0.5
	_left_throttle_rail.anchor_bottom = 0.5
	_left_throttle_rail.offset_top = -176.0
	_left_throttle_rail.offset_right = 104.0
	_left_throttle_rail.offset_bottom = 44.0
	_left_throttle_rail.add_theme_constant_override("separation", 6)
	_left_throttle_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_left_throttle_rail)

	for th in [
		["Hết Tốc", 1.0, "throttle_full", "arrow_up"],
		["Nửa", 0.55, "throttle_half", "arrow_up"],
		["Dừng", 0.0, "throttle_stop", "pause"],
		["Lùi", -0.55, "throttle_rev", "arrow_down"],
	]:
		var val: float = float(th[1])
		var act: String = str(th[2])
		var bt := _make_btn(str(th[0]), Vector2(98, 44), _style_btn, Color(0.94, 0.99, 1.0), str(th[3]), Color(0.48, 0.92, 1.0))
		bt.pressed.connect(func() -> void:
			throttle_selected.emit(val)
			action_pressed.emit(act)
		)
		_left_throttle_rail.add_child(bt)

	var rud_p := PanelContainer.new()
	rud_p.add_theme_stylebox_override("panel", _style_pill)
	rud_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_throttle_rail.add_child(rud_p)

	_lbl_rudder = Label.new()
	_lbl_rudder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_rudder.add_theme_font_size_override("font_size", 11)
	_lbl_rudder.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	_lbl_rudder.text = "Lái: 0°"
	_lbl_rudder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rud_p.add_child(_lbl_rudder)

	# 5. Right Compact SAR Helicopter Operations Stack (3 clear pills >= 44pt)
	var heli_vb := VBoxContainer.new()
	heli_vb.name = "SarHeliRail"
	heli_vb.anchor_left = 1.0
	heli_vb.anchor_top = 0.5
	heli_vb.anchor_right = 1.0
	heli_vb.anchor_bottom = 0.5
	heli_vb.offset_left = -128.0
	heli_vb.offset_top = -96.0
	heli_vb.offset_bottom = 60.0
	heli_vb.add_theme_constant_override("separation", 6)
	heli_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(heli_vb)

	_btn_heli_patrol = _make_btn("Tuần Tra", Vector2(124, 44), _style_btn, Color(0.94, 0.99, 1.0), "helicopter", Color(0.48, 0.92, 1.0))
	_btn_heli_patrol.pressed.connect(func() -> void: action_pressed.emit("heli_patrol"))
	heli_vb.add_child(_btn_heli_patrol)

	_btn_heli_rescue = _make_btn("Cứu Hộ", Vector2(124, 44), _style_active_orange, Color(1.0, 0.95, 0.88), "sos", Color(1.0, 0.90, 0.65))
	_btn_heli_rescue.pressed.connect(func() -> void: action_pressed.emit("heli_rescue"))
	heli_vb.add_child(_btn_heli_rescue)

	_btn_heli_recall = _make_btn("Về Tàu", Vector2(124, 44), _style_btn, Color(0.94, 0.99, 1.0), "land", Color(0.48, 0.92, 1.0))
	_btn_heli_recall.pressed.connect(func() -> void: action_pressed.emit("heli_recall"))
	heli_vb.add_child(_btn_heli_recall)

	# 6. Bottom-Center Compact Tactical Cluster (Camera, Walk Onboard, Water Cannons, 23mm Autocannons)
	var bot_hb := HBoxContainer.new()
	bot_hb.name = "BottomTacticalBar"
	bot_hb.anchor_left = 0.5
	bot_hb.anchor_top = 1.0
	bot_hb.anchor_right = 0.5
	bot_hb.anchor_bottom = 1.0
	bot_hb.offset_left = -300.0
	bot_hb.offset_top = -58.0
	bot_hb.offset_right = 300.0
	bot_hb.offset_bottom = -8.0
	bot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_hb.add_theme_constant_override("separation", 8)
	bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(bot_hb)

	_btn_cam = _make_btn("Buồng Lái", Vector2(120, 46), _style_btn, Color(0.94, 0.99, 1.0), "eye", Color.WHITE)
	_btn_cam.pressed.connect(func() -> void: action_pressed.emit("toggle_cam"))
	bot_hb.add_child(_btn_cam)

	_btn_walk = _make_btn("Đi Dạo Khoang", Vector2(146, 46), _style_btn, Color(0.94, 0.99, 1.0), "walk", Color(0.56, 0.94, 1.0))
	_btn_walk.pressed.connect(func() -> void: action_pressed.emit("toggle_walk"))
	bot_hb.add_child(_btn_walk)

	_btn_water = _make_btn("Vòi Rồng", Vector2(118, 46), _style_btn, Color(0.94, 0.99, 1.0), "water_cannon", Color(0.46, 0.92, 1.0))
	_btn_water.pressed.connect(func() -> void: action_pressed.emit("water_cannon"))
	bot_hb.add_child(_btn_water)

	_btn_cannon = _make_btn("Pháo 23mm", Vector2(126, 46), _style_active_orange, Color(1.0, 0.95, 0.88), "cannon", Color(1.0, 0.88, 0.54))
	_btn_cannon.pressed.connect(func() -> void: action_pressed.emit("autocannon"))
	bot_hb.add_child(_btn_cannon)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.94, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = lbl
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", col)
	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_stylebox_override("pressed", _style_pressed)
	if not icon_id.is_empty():
		UIIcons.apply_button_icon(b, icon_id, 17 if not lbl.is_empty() else 20, icon_tint)
	b.pressed.connect(func() -> void:
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_ui_click"):
			am.call("play_ui_click")
	)
	return b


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
	visible = (vessel != null)
	if visible:
		_refresh_from_vessel()


func hide_hud() -> void:
	_vessel_ref = null
	visible = false
	if _btn_onboard_interact != null:
		_btn_onboard_interact.visible = false


func update_telemetry(tel: Dictionary) -> void:
	if tel.is_empty():
		return
	var kts := float(tel.get("knots", 0.0))
	var hdg := int(tel.get("heading", 180))
	var heli_lbl := str(tel.get("heli_status", "Đậu Sàn Đáp"))
	var ap_active := bool(tel.get("autopilot_active", false))
	var ap_mode := str(tel.get("autopilot_mode", ""))
	var walking := bool(tel.get("walking_onboard", false))
	var cam_mode := int(tel.get("cam_mode", 0))
	var water_on := bool(tel.get("water_cannon_on", false))
	var firing := bool(tel.get("firing_23mm", false))
	var heli_state := str(tel.get("heli_state", "parked"))
	var onboard_prompt := str(tel.get("onboard_prompt", ""))

	if _lbl_telemetry != null:
		var ap_tag := ""
		if ap_active:
			ap_tag = " | Tự Lái: %s" % str(tel.get("mission_label", "Tự Lái"))
		_lbl_telemetry.text = "CSB 8002 · DN-2000 | %.1f kt | HDG %03d° | SAR: %s%s" % [kts, hdg, heli_lbl, ap_tag]

	if _lbl_rudder != null:
		var r_deg := int(round(float(tel.get("rudder", 0.0)) * 32.0))
		_lbl_rudder.text = "Lái: %+d°" % r_deg

	if _left_throttle_rail != null:
		_left_throttle_rail.visible = not walking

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
		_btn_walk.text = "Về Buồng Lái" if walking else "Đi Dạo Khoang"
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
			_btn_autopilot.text = mode_short
			_set_btn_style(_btn_autopilot, _style_gold)
		else:
			_btn_autopilot.text = "Tự Lái"
			_set_btn_style(_btn_autopilot, _style_btn)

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
	_update_timer += delta
	if _update_timer >= 0.12:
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
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0 or _safe_root == null:
		return
	var pad := 12.0
	var il := pad
	var it := pad
	var ir := pad
	var ib := pad
	if OS.has_feature("mobile"):
		var ss := Vector2(DisplayServer.screen_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if ss.x > 0.0 and ss.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
			var sx := vp_size.x / ss.x
			var sy := vp_size.y / ss.y
			il += clampf(float(safe.position.x) * sx, 0.0, vp_size.x * 0.22)
			it += clampf(float(safe.position.y) * sy, 0.0, vp_size.y * 0.22)
			ir += clampf((ss.x - float(safe.end.x)) * sx, 0.0, vp_size.x * 0.22)
			ib += clampf((ss.y - float(safe.end.y)) * sy, 0.0, vp_size.y * 0.22)
	_safe_root.offset_left = il
	_safe_root.offset_top = it
	_safe_root.offset_right = -ir
	_safe_root.offset_bottom = -ib
