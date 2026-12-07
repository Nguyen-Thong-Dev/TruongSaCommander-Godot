extends CanvasLayer
class_name JoystickCustomizerOverlay

## V6.0.2 Wave 3 — Live Direct-Drag Virtual Joystick Customizer Overlay (`layer = 48`)
## Openable from BOTH Main Menu Settings and In-Game CommanderTablet Tab 5:
## - Renders the dashed bottom-left safe-zone rectangle and a live 1:1 scale virtual joystick
## - Drag directly with finger or left mouse button to set GameState.joystick_offset
## - Adjust scale (75%..150%), toggle Fixed / Floating mode, Reset defaults, or Save & Done
## - Zero Unicode emojis / non-ASCII arrows; persists immediately to user://truongsa_settings.json

signal customizer_closed()

const BASE_FOOT_RADIUS: float = 68.0
const MIN_JOYSTICK_RADIUS: float = 46.0
const MAX_JOYSTICK_RADIUS: float = 96.0

var _is_open: bool = false
var _prev_modal_open: bool = false
var _scrim: ColorRect = null
var _canvas: Control = null
var _safe_root: Control = null
var _card: PanelContainer = null
var _scroll: ScrollContainer = null
var _lbl_summary: Label = null
var _btn_mode_fixed: Button = null
var _btn_mode_float: Button = null
var _lbl_scale: Label = null
var _sl_scale: HSlider = null
var _scale_preset_btns: Array[Dictionary] = []

var _dragging_mouse: bool = false
var _drag_touch_idx: int = -1
var _syncing_ui: bool = false
var _joy_center: Vector2 = Vector2(120.0, 560.0)
var _joy_radius: float = 68.0
var _safe_zone_rect: Rect2 = Rect2(16.0, 360.0, 360.0, 320.0)

var _style_card: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null


static func compute_joystick_radius(base_radius: float = BASE_FOOT_RADIUS) -> float:
	var sc := GameState.joystick_scale if GameState != null else 1.0
	return clampf(base_radius * sc, MIN_JOYSTICK_RADIUS, MAX_JOYSTICK_RADIUS)


static func compute_joystick_safe_zone(vp_size: Vector2, inset_l: float, inset_b: float) -> Rect2:
	var min_x := inset_l + 10.0
	var max_x := maxf(min_x + 140.0, vp_size.x * 0.36)
	var min_y := vp_size.y * 0.50
	var max_y := maxf(min_y + 140.0, vp_size.y - inset_b - 10.0)
	return Rect2(Vector2(min_x, min_y), Vector2(max_x - min_x, max_y - min_y))


static func compute_joystick_center(vp_size: Vector2, inset_l: float, inset_b: float, radius: float, offset_norm: Vector2) -> Vector2:
	var zone := compute_joystick_safe_zone(vp_size, inset_l, inset_b)
	var cx_min := zone.position.x + radius
	var cx_max := maxf(cx_min, zone.end.x - radius)
	var cy_min := zone.position.y + radius
	var cy_max := maxf(cy_min, zone.end.y - radius)
	var ox := clampf(offset_norm.x, 0.0, 1.0)
	var oy := clampf(offset_norm.y, 0.0, 1.0)
	# offset.x: 0 = left edge -> 1 = right limit of left quadrant
	# offset.y: 0 = bottom edge -> 1 = upper limit of lower half (natural bottom-up margin!)
	return Vector2(
		lerpf(cx_min, cx_max, ox),
		lerpf(cy_max, cy_min, oy)
	)


static func center_to_joystick_offset(center: Vector2, vp_size: Vector2, inset_l: float, inset_b: float, radius: float) -> Vector2:
	var zone := compute_joystick_safe_zone(vp_size, inset_l, inset_b)
	var cx_min := zone.position.x + radius
	var cx_max := maxf(cx_min, zone.end.x - radius)
	var cy_min := zone.position.y + radius
	var cy_max := maxf(cy_min, zone.end.y - radius)
	var ox := 0.0 if (cx_max - cx_min) <= 1.0 else clampf((center.x - cx_min) / (cx_max - cx_min), 0.0, 1.0)
	var oy := 0.0 if (cy_max - cy_min) <= 1.0 else clampf((cy_max - center.y) / (cy_max - cy_min), 0.0, 1.0)
	return Vector2(ox, oy)


func _ready() -> void:
	layer = 48
	visible = false
	_init_styles()
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	if GameState != null and not GameState.settings_changed.is_connected(_refresh_from_state):
		GameState.settings_changed.connect(_refresh_from_state)
	_apply_safe_area()


func _exit_tree() -> void:
	if _is_open and GameState != null:
		GameState.pop_modal("joystick_customizer")
		_is_open = false
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null and GameState.settings_changed.is_connected(_refresh_from_state):
		GameState.settings_changed.disconnect(_refresh_from_state)


func _init_styles() -> void:
	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.03, 0.08, 0.16, 0.94)
	_style_card.border_color = Color(0.96, 0.80, 0.30, 0.88)
	_style_card.set_border_width_all(2)
	_style_card.set_corner_radius_all(16)
	_style_card.content_margin_left = 16.0
	_style_card.content_margin_top = 14.0
	_style_card.content_margin_right = 16.0
	_style_card.content_margin_bottom = 14.0

	_style_btn = StyleBoxFlat.new()
	_style_btn.bg_color = Color(0.06, 0.16, 0.28, 0.92)
	_style_btn.border_color = Color(0.34, 0.84, 0.98, 0.72)
	_style_btn.set_border_width_all(1)
	_style_btn.set_corner_radius_all(10)
	_style_btn.content_margin_left = 10.0
	_style_btn.content_margin_top = 6.0
	_style_btn.content_margin_right = 10.0
	_style_btn.content_margin_bottom = 6.0

	_style_btn_active = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_active.bg_color = Color(0.10, 0.36, 0.48, 0.98)
	_style_btn_active.border_color = Color(0.96, 0.84, 0.34, 0.96)
	_style_btn_active.set_border_width_all(2)

	_style_btn_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_gold.bg_color = Color(0.84, 0.60, 0.12, 0.98)
	_style_btn_gold.border_color = Color(1.0, 0.90, 0.48, 0.98)
	_style_btn_gold.set_border_width_all(2)

	_style_btn_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_pressed.bg_color = Color(0.16, 0.46, 0.62, 0.98)


func _make_btn(txt: String, min_sz: Vector2, style: StyleBox = null, col: Color = Color(0.95, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", col)
	var st := style if style != null else _style_btn
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if not icon_id.is_empty() and UIIcons != null:
		UIIcons.apply_button_icon(b, icon_id, 18, icon_tint)
	b.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return b


func _build_ui() -> void:
	_scrim = ColorRect.new()
	_scrim.name = "CustomizerScrim"
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.color = Color(0.01, 0.04, 0.09, 0.50)
	_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_scrim)

	_canvas = Control.new()
	_canvas.name = "JoystickPreviewCanvas"
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_preview)
	add_child(_canvas)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# Top-right compact floating control card (keeps bottom-left quadrant 100% open for direct finger dragging!)
	_card = PanelContainer.new()
	_card.name = "JoystickCustomizerCard"
	_card.anchor_left = 1.0
	_card.anchor_top = 0.0
	_card.anchor_right = 1.0
	_card.anchor_bottom = 0.0
	_card.offset_left = -430.0
	_card.offset_top = 8.0
	_card.offset_right = -6.0
	_card.offset_bottom = 342.0
	_card.add_theme_stylebox_override("panel", _style_card)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_safe_root.add_child(_card)

	var scroll := ScrollContainer.new()
	scroll.scroll_deadzone = 18
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_card.add_child(scroll)
	_scroll = scroll

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	scroll.add_child(vb)

	var hdr := UIIcons.make_icon_label("joystick", "TÙY CHỈNH JOYSTICK TRỰC TIẾP", 15, Color(1.0, 0.88, 0.36), Color(0.45, 0.94, 1.0), 20)
	vb.add_child(hdr)

	var guide := Label.new()
	guide.text = "Chạm và kéo vòng tròn Joystick ở góc dưới-trái để đặt đúng tầm ngón cái."
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide.add_theme_font_size_override("font_size", 13)
	guide.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	vb.add_child(guide)

	_lbl_summary = Label.new()
	_lbl_summary.add_theme_font_size_override("font_size", 13)
	_lbl_summary.add_theme_color_override("font_color", Color(0.56, 0.96, 0.86))
	vb.add_child(_lbl_summary)

	# Fixed vs Floating toggle row
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	vb.add_child(mode_row)

	_btn_mode_fixed = _make_btn("Cố Định (Khuyên dùng)", Vector2(0, 48), _style_btn_active, Color(0.96, 0.99, 1.0), "anchor", Color(0.48, 0.96, 0.86))
	_btn_mode_fixed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_fixed.pressed.connect(func() -> void:
		GameState.apply_joystick_fixed(true)
	)
	mode_row.add_child(_btn_mode_fixed)

	_btn_mode_float = _make_btn("Di Động", Vector2(0, 48), _style_btn, Color(0.96, 0.99, 1.0), "compass", Color(0.62, 0.88, 1.0))
	_btn_mode_float.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_float.pressed.connect(func() -> void:
		GameState.apply_joystick_fixed(false)
	)
	mode_row.add_child(_btn_mode_float)

	# Size slider + quick chips (75%..150%)
	_lbl_scale = Label.new()
	_lbl_scale.add_theme_font_size_override("font_size", 14)
	_lbl_scale.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	vb.add_child(_lbl_scale)

	_sl_scale = HSlider.new()
	_sl_scale.mouse_filter = Control.MOUSE_FILTER_PASS
	_sl_scale.focus_mode = Control.FOCUS_NONE
	_sl_scale.min_value = 0.75
	_sl_scale.max_value = 1.50
	_sl_scale.step = 0.05
	_sl_scale.custom_minimum_size = Vector2(0, 44)
	_sl_scale.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		GameState.apply_joystick_scale(v, true, false)
	)
	_sl_scale.drag_ended.connect(func(_changed: bool) -> void:
		GameState.save_settings()
	)
	vb.add_child(_sl_scale)

	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 6)
	vb.add_child(preset_row)
	_scale_preset_btns.clear()
	for sc_v: float in [0.85, 1.0, 1.20, 1.40]:
		var sv := sc_v
		var bp := _make_btn("%d%%" % int(round(sv * 100.0)), Vector2(0, 44))
		bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bp.pressed.connect(func() -> void:
			GameState.apply_joystick_scale(sv)
		)
		preset_row.add_child(bp)
		_scale_preset_btns.append({"btn": bp, "val": sv})

	# Reset & Done buttons
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	vb.add_child(act_row)

	var btn_reset := _make_btn("Đặt Lại", Vector2(0, 50), _style_btn, Color(0.96, 0.99, 1.0), "compass", Color(0.68, 0.92, 1.0))
	btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_reset.pressed.connect(func() -> void:
		GameState.reset_joystick_defaults()
	)
	act_row.add_child(btn_reset)

	var btn_done := _make_btn("Xong", Vector2(0, 50), _style_btn_gold, Color(0.05, 0.08, 0.14), "check", Color(0.05, 0.08, 0.14))
	btn_done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_done.pressed.connect(close_customizer)
	act_row.add_child(btn_done)

	TouchScrollGuard.install(scroll)
	TouchScrollGuard.refresh_children(scroll)


func open_customizer() -> void:
	if not _is_open and GameState != null:
		_prev_modal_open = GameState.modal_open
		GameState.push_modal("joystick_customizer")
	_is_open = true
	_dragging_mouse = false
	_drag_touch_idx = -1
	visible = true
	GameState.release_mouse_capture()
	if _scroll != null:
		TouchScrollGuard.refresh_children(_scroll)
	_apply_safe_area()
	_refresh_from_state()


func close_customizer() -> void:
	if not _is_open:
		return
	_is_open = false
	_dragging_mouse = false
	_drag_touch_idx = -1
	visible = false
	if GameState != null:
		GameState.pop_modal("joystick_customizer")
	GameState.save_settings()
	customizer_closed.emit()


func is_customizer_open() -> bool:
	return _is_open


func _apply_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, 12.0)
	var vp_sz := vp.get_visible_rect().size
	var safe_w := maxf(320.0, vp_sz.x - _safe_root.offset_left + _safe_root.offset_right)
	var safe_h := maxf(260.0, vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom)
	if _card != null:
		var card_w := clampf(safe_w * 0.48, 320.0, 444.0)
		var card_h := minf(436.0, safe_h - 16.0)
		_card.offset_left = -card_w - 4.0
		_card.offset_right = -4.0
		_card.offset_top = 6.0
		_card.offset_bottom = 6.0 + card_h
	_recompute_preview_geometry()


func _recompute_preview_geometry() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_sz := vp.get_visible_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		return
	var inset_l := _safe_root.offset_left
	var inset_b := -_safe_root.offset_bottom
	_joy_radius = compute_joystick_radius(BASE_FOOT_RADIUS)
	_safe_zone_rect = compute_joystick_safe_zone(vp_sz, inset_l, inset_b)
	_joy_center = compute_joystick_center(vp_sz, inset_l, inset_b, _joy_radius, GameState.joystick_offset)
	if _canvas != null:
		_canvas.queue_redraw()


func _refresh_from_state() -> void:
	_syncing_ui = true
	var fixed := GameState.joystick_fixed
	if _btn_mode_fixed != null:
		var st_f := _style_btn_active if fixed else _style_btn
		_btn_mode_fixed.add_theme_stylebox_override("normal", st_f)
		_btn_mode_fixed.add_theme_stylebox_override("hover", st_f)
	if _btn_mode_float != null:
		var st_m := _style_btn_active if not fixed else _style_btn
		_btn_mode_float.add_theme_stylebox_override("normal", st_m)
		_btn_mode_float.add_theme_stylebox_override("hover", st_m)
	var pct := int(round(GameState.joystick_scale * 100.0))
	if _lbl_scale != null:
		_lbl_scale.text = "Kích thước Joystick: %d%% (Bán kính %.0f px)" % [pct, compute_joystick_radius(BASE_FOOT_RADIUS)]
	if _sl_scale != null:
		_sl_scale.value = GameState.joystick_scale
	for p in _scale_preset_btns:
		var bp := p["btn"] as Button
		var sv := float(p["val"])
		if bp != null:
			var pst := _style_btn_active if absf(GameState.joystick_scale - sv) < 0.03 else _style_btn
			bp.add_theme_stylebox_override("normal", pst)
			bp.add_theme_stylebox_override("hover", pst)
	if _lbl_summary != null:
		_lbl_summary.text = "Chế độ: %s · Vị trí X %d%% · Y %d%%" % [
			"CỐ ĐỊNH" if fixed else "DI ĐỘNG",
			int(round(GameState.joystick_offset.x * 100.0)),
			int(round(GameState.joystick_offset.y * 100.0)),
		]
	_syncing_ui = false
	_recompute_preview_geometry()


func _apply_drag_point(pos: Vector2) -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var inset_l := _safe_root.offset_left
	var inset_b := -_safe_root.offset_bottom
	var next_off := center_to_joystick_offset(pos, vp_sz, inset_l, inset_b, _joy_radius)
	GameState.apply_joystick_offset(next_off, false)
	_refresh_from_state()


func _is_point_on_card(pos: Vector2) -> bool:
	return _card != null and _card.is_visible_in_tree() and _card.get_global_rect().has_point(pos)


func _can_start_drag(pos: Vector2) -> bool:
	if _is_point_on_card(pos):
		return false
	return pos.distance_to(_joy_center) <= _joy_radius * 1.55 or _safe_zone_rect.grow(20.0).has_point(pos)


func _input(event: InputEvent) -> void:
	if not _is_open or not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_customizer()
			get_viewport().set_input_as_handled()
			return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _drag_touch_idx == -1 and _can_start_drag(st.position):
				_drag_touch_idx = st.index
				_apply_drag_point(st.position)
				get_viewport().set_input_as_handled()
			elif not _is_point_on_card(st.position):
				get_viewport().set_input_as_handled()
		elif st.index == _drag_touch_idx:
			_drag_touch_idx = -1
			GameState.apply_joystick_offset(GameState.joystick_offset, true, true)
			get_viewport().set_input_as_handled()
		elif not _is_point_on_card(st.position):
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if sd.index == _drag_touch_idx:
			_apply_drag_point(sd.position)
			get_viewport().set_input_as_handled()
		elif not _is_point_on_card(sd.position):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _can_start_drag(mb.position):
					_dragging_mouse = true
					_apply_drag_point(mb.position)
					get_viewport().set_input_as_handled()
				elif not _is_point_on_card(mb.position):
					get_viewport().set_input_as_handled()
			elif _dragging_mouse:
				_dragging_mouse = false
				GameState.apply_joystick_offset(GameState.joystick_offset, true, true)
				get_viewport().set_input_as_handled()
			elif not _is_point_on_card(mb.position):
				get_viewport().set_input_as_handled()
		elif not _is_point_on_card(mb.position):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging_mouse:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_dragging_mouse = false
			GameState.apply_joystick_offset(GameState.joystick_offset, true, true)
		else:
			_apply_drag_point(mm.position)
			get_viewport().set_input_as_handled()


func _draw_dashed_rect(r: Rect2, col: Color, width: float = 2.0, dash: float = 10.0, gap: float = 6.0) -> void:
	var corners: Array[Vector2] = [
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
	]
	for i in range(4):
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var seg := b - a
		var total := seg.length()
		if total <= 1.0:
			continue
		var dir := seg / total
		var d := 0.0
		while d < total:
			var d_end := minf(d + dash, total)
			_canvas.draw_line(a + dir * d, a + dir * d_end, col, width, true)
			d += dash + gap


func _draw_preview() -> void:
	if _canvas == null or not _is_open:
		return
	var font := ThemeDB.fallback_font
	var active := _dragging_mouse or (_drag_touch_idx != -1)

	# 1. Dashed bottom-left safe zone frame
	_canvas.draw_rect(_safe_zone_rect, Color(0.06, 0.24, 0.36, 0.24), true)
	_draw_dashed_rect(_safe_zone_rect, Color(0.42, 0.92, 1.0, 0.85), 2.0, 10.0, 6.0)
	if font != null:
		_canvas.draw_string(
			font,
			_safe_zone_rect.position + Vector2(10.0, 20.0),
			"VÙNG AN TOÀN JOYSTICK (Kéo vòng tròn bên dưới)",
			HORIZONTAL_ALIGNMENT_LEFT,
			_safe_zone_rect.size.x - 16.0,
			12,
			Color(0.76, 0.96, 1.0, 0.92)
		)

	# 2. Capture radius hint when Fixed mode is active (1.45 * r)
	if GameState.joystick_fixed:
		_canvas.draw_arc(_joy_center, _joy_radius * 1.45, 0.0, TAU, 48, Color(1.0, 0.86, 0.36, 0.36), 1.4, true)

	# 3. 1:1 Live Virtual Joystick preview
	var ring_fill := Color(0.04, 0.14, 0.24, 0.56 if active else 0.40)
	var ring_border := Color(1.0, 0.88, 0.36, 0.96) if active else Color(0.34, 0.90, 1.0, 0.92)
	var knob_fill := Color(1.0, 0.88, 0.38, 0.96) if active else Color(0.38, 0.90, 1.0, 0.88)

	_canvas.draw_circle(_joy_center, _joy_radius, ring_fill)
	_canvas.draw_arc(_joy_center, _joy_radius, 0.0, TAU, 44, ring_border, 2.8 if active else 2.2, true)
	_canvas.draw_arc(_joy_center, _joy_radius * 0.88, 0.0, TAU, 36, Color(ring_border.r, ring_border.g, ring_border.b, 0.28), 1.2, true)

	for dir: Vector2 in [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]:
		var p0 := _joy_center + dir * (_joy_radius - 12.0)
		var p1 := _joy_center + dir * (_joy_radius - 4.0)
		_canvas.draw_line(p0, p1, Color(0.84, 0.96, 1.0, 0.72), 2.2, true)

	var knob_r := _joy_radius * 0.36
	_canvas.draw_circle(_joy_center, knob_r + 4.0, Color(knob_fill.r, knob_fill.g, knob_fill.b, 0.24))
	_canvas.draw_circle(_joy_center, knob_r, knob_fill)
	_canvas.draw_arc(_joy_center, knob_r, 0.0, TAU, 24, Color(0.96, 0.99, 1.0, 0.90), 1.6, true)

	if font != null:
		var tag := "CỐ ĐỊNH · %d%%" % int(round(GameState.joystick_scale * 100.0)) if GameState.joystick_fixed else "DI ĐỘNG · %d%%" % int(round(GameState.joystick_scale * 100.0))
		_canvas.draw_string(
			font,
			Vector2(_joy_center.x - 90.0, _joy_center.y - _joy_radius - 10.0),
			tag,
			HORIZONTAL_ALIGNMENT_CENTER,
			180.0,
			13,
			Color(1.0, 0.94, 0.62)
		)
