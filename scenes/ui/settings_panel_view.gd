extends ScrollContainer
class_name SettingsPanelView

## V6.0.2 Wave 3 — Shared Ergonomic Naval Settings Panel (`SettingsPanelView`)
## Single source of truth for BOTH Main Menu (`setup("main_menu")`) and CommanderTablet Tab 5 (`setup("ingame")`):
## 1. Đồ Họa & Tản Nhiệt (Quality, 3D Resolution 75/85/100%, FPS Cap 30/60, Ocean Battery Saver, Perf Analog HUD)
## 2. Giao Diện & Điều Khiển (HUD UI Scale 0.9x..1.30x, Camera Sensitivity, Joystick Toggle, Fixed/Floating,
##    Joystick Size 75%..150%, Offset X/Y, Direct Drag Customizer, Reset)
## 3. Âm Thanh (Master Volume 0..100%)
## 4. Biển & Thời Gian (7-Level Beaufort 12 Ocean Waves live behind Main Menu, Weather; + Time Speed & Save/Menu in "ingame")
## Strictly zero Unicode emojis / non-ASCII arrows; >= 48px touch buttons & 44px sliders for iPhone 13!

signal joystick_customizer_requested()
signal return_to_main_menu_requested()
signal play_cinematic_intro_requested()

const UI_SCALE_PRESETS: Array[Dictionary] = [
	{"val": 0.90, "lbl": "0.9x Nhỏ"},
	{"val": 1.00, "lbl": "1.0x Chuẩn"},
	{"val": 1.15, "lbl": "1.15x Lớn"},
	{"val": 1.30, "lbl": "1.30x Rất Lớn"},
]

const RES_3D_PRESETS: Array[Dictionary] = [
	{"val": 0.75, "lbl": "75% (Mát máy)"},
	{"val": 0.85, "lbl": "85% (Full HD+)"},
	{"val": 1.00, "lbl": "100% (Nét gốc)"},
]

var _mode: String = "ingame" # "main_menu" | "ingame"
var _syncing_ui: bool = false
var _built: bool = false

var _root_vb: VBoxContainer = null

# Section 1: Graphics & Thermal
var _lbl_gfx_val: Label = null
var _gfx_btns: Array[Button] = []
var _lbl_res_val: Label = null
var _res_btns: Array[Dictionary] = []
var _lbl_fps_val: Label = null
var _btn_fps_30: Button = null
var _btn_fps_60: Button = null
var _btn_ocean_battery: Button = null
var _btn_perf_analog: Button = null

# Section 2: UI & Controls
var _lbl_ui_scale: Label = null
var _ui_scale_btns: Array[Dictionary] = []
var _lbl_sens_val: Label = null
var _sl_sens: HSlider = null
var _btn_virtual_joystick: Button = null
var _btn_joy_fixed: Button = null
var _btn_joy_float: Button = null
var _lbl_joy_scale: Label = null
var _sl_joy_scale: HSlider = null
var _lbl_joy_x: Label = null
var _sl_joy_x: HSlider = null
var _lbl_joy_y: Label = null
var _sl_joy_y: HSlider = null

# Section 3: Audio
var _lbl_vol_val: Label = null
var _sl_vol: HSlider = null

# Section 4: Ocean & Time
var _lbl_wave_val: Label = null
var _wave_level_btns: Array[Button] = []
var _lbl_weather_val: Label = null
var _weather_btns: Array[Dictionary] = []
var _ingame_time_box: VBoxContainer = null
var _lbl_speed_val: Label = null
var _speed_btns: Array[Dictionary] = []
var _btn_pause_time: Button = null
var _btn_play_cinematic: Button = null
var _btn_auto_play_cinematic: Button = null
var _btn_return_menu: Button = null

var _style_card: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_gold: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_deadzone = 18
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not _built:
		setup(_mode)
	if GameState != null:
		if not GameState.settings_changed.is_connected(refresh_from_state):
			GameState.settings_changed.connect(refresh_from_state)
		if not GameState.weather_changed.is_connected(_on_weather_changed):
			GameState.weather_changed.connect(_on_weather_changed)


func _exit_tree() -> void:
	if GameState != null:
		if GameState.settings_changed.is_connected(refresh_from_state):
			GameState.settings_changed.disconnect(refresh_from_state)
		if GameState.weather_changed.is_connected(_on_weather_changed):
			GameState.weather_changed.disconnect(_on_weather_changed)


func _on_weather_changed(_w: String) -> void:
	refresh_from_state()


func setup(mode: String = "ingame") -> void:
	_mode = "main_menu" if mode.strip_edges().to_lower() == "main_menu" else "ingame"
	if not _built:
		_init_styles()
		_build_ui()
		_built = true
	else:
		TouchScrollGuard.refresh_children(self)
	if _ingame_time_box != null:
		_ingame_time_box.visible = (_mode == "ingame")
	if _btn_return_menu != null:
		_btn_return_menu.visible = (_mode == "ingame")
	refresh_from_state()


func _init_styles() -> void:
	_style_card = StyleBoxFlat.new()
	_style_card.bg_color = Color(0.05, 0.13, 0.23, 0.90)
	_style_card.border_color = Color(0.28, 0.70, 0.88, 0.50)
	_style_card.set_border_width_all(1)
	_style_card.set_corner_radius_all(12)
	_style_card.content_margin_left = 14.0
	_style_card.content_margin_top = 12.0
	_style_card.content_margin_right = 14.0
	_style_card.content_margin_bottom = 12.0

	_style_btn = StyleBoxFlat.new()
	_style_btn.bg_color = Color(0.06, 0.17, 0.30, 0.92)
	_style_btn.border_color = Color(0.34, 0.84, 0.98, 0.72)
	_style_btn.set_border_width_all(1)
	_style_btn.set_corner_radius_all(10)
	_style_btn.content_margin_left = 10.0
	_style_btn.content_margin_top = 6.0
	_style_btn.content_margin_right = 10.0
	_style_btn.content_margin_bottom = 6.0

	_style_btn_active = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_active.bg_color = Color(0.11, 0.38, 0.50, 0.98)
	_style_btn_active.border_color = Color(0.98, 0.84, 0.34, 0.96)
	_style_btn_active.set_border_width_all(2)

	_style_btn_gold = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_gold.bg_color = Color(0.24, 0.17, 0.04, 0.95)
	_style_btn_gold.border_color = Color(0.98, 0.82, 0.30, 0.95)
	_style_btn_gold.set_border_width_all(2)

	_style_btn_danger = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_danger.bg_color = Color(0.36, 0.10, 0.12, 0.95)
	_style_btn_danger.border_color = Color(1.0, 0.52, 0.44, 0.95)
	_style_btn_danger.set_border_width_all(2)

	_style_btn_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_pressed.bg_color = Color(0.18, 0.48, 0.64, 0.98)


func _make_btn(txt: String, min_sz: Vector2, style: StyleBox = null, col: Color = Color(0.95, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE, font_size: int = 14) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.text = txt
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", font_size)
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


func _set_btn_active(btn: Button, active: bool) -> void:
	if btn == null:
		return
	var st := _style_btn_active if active else _style_btn
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", st)


func _make_section_card(icon_id: String, title: String, icon_col: Color) -> VBoxContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _style_card)
	_root_vb.add_child(card)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := UIIcons.make_icon_label(icon_id, title, 15, Color(1.0, 0.88, 0.36), icon_col, 18)
	vb.add_child(hdr)
	return vb


func _make_slider(min_v: float, max_v: float, step_v: float) -> HSlider:
	var sl := HSlider.new()
	sl.mouse_filter = Control.MOUSE_FILTER_PASS
	sl.focus_mode = Control.FOCUS_NONE
	sl.min_value = min_v
	sl.max_value = max_v
	sl.step = step_v
	sl.custom_minimum_size = Vector2(0, 44)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sl


func _apply_scroll_pass_filters(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		if not (ctrl is ScrollBar):
			ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
	for child in node.get_children():
		_apply_scroll_pass_filters(child)


func _build_ui() -> void:
	_root_vb = VBoxContainer.new()
	_root_vb.name = "SettingsSections"
	_root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vb.add_theme_constant_override("separation", 12)
	add_child(_root_vb)

	# ==========================================================================
	# 1. ĐỒ HỌA & TẢN NHIỆT
	# ==========================================================================
	var v1 := _make_section_card("settings", "1. ĐỒ HỌA & TẢN NHIỆT (METALFX / VULKAN)", Color(0.48, 0.94, 1.0))

	_lbl_gfx_val = Label.new()
	_lbl_gfx_val.add_theme_font_size_override("font_size", 14)
	_lbl_gfx_val.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	v1.add_child(_lbl_gfx_val)

	var r_gfx := HBoxContainer.new()
	r_gfx.add_theme_constant_override("separation", 8)
	v1.add_child(r_gfx)
	_gfx_btns.clear()
	var gfx_names := ["Mượt (Pin lâu)", "Cao (Mặc định)", "Tối Đa (Nét cao)"]
	for gi in range(3):
		var g_idx := gi
		var b := _make_btn(gfx_names[gi], Vector2(0, 48))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			GameState.apply_graphics_quality(g_idx)
		)
		r_gfx.add_child(b)
		_gfx_btns.append(b)

	_lbl_res_val = Label.new()
	_lbl_res_val.add_theme_font_size_override("font_size", 14)
	_lbl_res_val.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	v1.add_child(_lbl_res_val)

	var r_res := HBoxContainer.new()
	r_res.add_theme_constant_override("separation", 8)
	v1.add_child(r_res)
	_res_btns.clear()
	for rp in RES_3D_PRESETS:
		var rv := float(rp["val"])
		var b := _make_btn(str(rp["lbl"]), Vector2(0, 48))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			GameState.apply_resolution_3d_scale(rv)
		)
		r_res.add_child(b)
		_res_btns.append({"btn": b, "val": rv})

	_lbl_fps_val = Label.new()
	_lbl_fps_val.add_theme_font_size_override("font_size", 14)
	_lbl_fps_val.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	_lbl_fps_val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v1.add_child(_lbl_fps_val)

	var r_fps := HBoxContainer.new()
	r_fps.mouse_filter = Control.MOUSE_FILTER_PASS
	r_fps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_fps.add_theme_constant_override("separation", 8)
	v1.add_child(r_fps)
	_btn_fps_30 = _make_btn("30 FPS (Đồ Họa Cao · Khuyên Dùng)", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "battery", Color(0.48, 0.98, 0.72), 13)
	_btn_fps_30.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fps_30.size_flags_stretch_ratio = 1.45
	_btn_fps_30.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_fps_30.pressed.connect(func() -> void: GameState.apply_fps_cap(30))
	r_fps.add_child(_btn_fps_30)

	_btn_fps_60 = _make_btn("60 FPS (Siêu Mượt)", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "bolt", Color(0.46, 0.94, 1.0), 13)
	_btn_fps_60.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_fps_60.size_flags_stretch_ratio = 1.0
	_btn_fps_60.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_btn_fps_60.pressed.connect(func() -> void: GameState.apply_fps_cap(60))
	r_fps.add_child(_btn_fps_60)

	_btn_ocean_battery = _make_btn("Biển Tiết Kiệm Pin iOS", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "battery", Color(0.45, 0.96, 0.70))
	_btn_ocean_battery.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ocean_battery.pressed.connect(func() -> void:
		GameState.apply_ocean_battery_saver(not GameState.ocean_battery_saver)
	)
	v1.add_child(_btn_ocean_battery)

	_btn_perf_analog = _make_btn("Đồng Hồ Hiệu Suất FPS / DC / VRAM", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "chart", Color(1.0, 0.88, 0.42))
	_btn_perf_analog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_perf_analog.pressed.connect(func() -> void:
		GameState.apply_show_perf_analog_hud(not GameState.show_perf_analog_hud)
	)
	v1.add_child(_btn_perf_analog)

	# ==========================================================================
	# 2. GIAO DIỆN & ĐIỀU KHIỂN (UI SCALE + FIXED/CUSTOMIZABLE JOYSTICK)
	# ==========================================================================
	var v2 := _make_section_card("joystick", "2. GIAO DIỆN & ĐIỀU KHIỂN (IPHONE / PC)", Color(0.56, 0.96, 0.88))

	_lbl_ui_scale = Label.new()
	_lbl_ui_scale.add_theme_font_size_override("font_size", 14)
	_lbl_ui_scale.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	v2.add_child(_lbl_ui_scale)

	var r_ui := HBoxContainer.new()
	r_ui.add_theme_constant_override("separation", 6)
	v2.add_child(r_ui)
	_ui_scale_btns.clear()
	for sp in UI_SCALE_PRESETS:
		var sv := float(sp["val"])
		var b := _make_btn(str(sp["lbl"]), Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "", Color.WHITE, 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			GameState.apply_hud_ui_scale(sv)
		)
		r_ui.add_child(b)
		_ui_scale_btns.append({"btn": b, "val": sv})

	_lbl_sens_val = Label.new()
	_lbl_sens_val.add_theme_font_size_override("font_size", 14)
	_lbl_sens_val.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	v2.add_child(_lbl_sens_val)

	_sl_sens = _make_slider(0.4, 2.0, 0.1)
	_sl_sens.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		GameState.apply_touch_sensitivity(v, true, false)
	)
	_sl_sens.drag_ended.connect(func(_changed: bool) -> void:
		GameState.save_settings()
	)
	v2.add_child(_sl_sens)

	_btn_virtual_joystick = _make_btn("Joystick Ảo Trên Màn Hình", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "joystick", Color(0.48, 0.92, 1.0))
	_btn_virtual_joystick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_virtual_joystick.pressed.connect(func() -> void:
		GameState.apply_show_virtual_joystick(not GameState.show_virtual_joystick)
	)
	v2.add_child(_btn_virtual_joystick)

	var r_jmode := HBoxContainer.new()
	r_jmode.add_theme_constant_override("separation", 8)
	v2.add_child(r_jmode)
	_btn_joy_fixed = _make_btn("Joystick: Cố Định", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "anchor", Color(0.48, 0.96, 0.86))
	_btn_joy_fixed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_joy_fixed.pressed.connect(func() -> void: GameState.apply_joystick_fixed(true))
	r_jmode.add_child(_btn_joy_fixed)

	_btn_joy_float = _make_btn("Joystick: Di Động", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "compass", Color(0.62, 0.88, 1.0))
	_btn_joy_float.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_joy_float.pressed.connect(func() -> void: GameState.apply_joystick_fixed(false))
	r_jmode.add_child(_btn_joy_float)

	_lbl_joy_scale = Label.new()
	_lbl_joy_scale.add_theme_font_size_override("font_size", 14)
	_lbl_joy_scale.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	v2.add_child(_lbl_joy_scale)

	_sl_joy_scale = _make_slider(0.75, 1.50, 0.05)
	_sl_joy_scale.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		GameState.apply_joystick_scale(v, true, false)
	)
	_sl_joy_scale.drag_ended.connect(func(_changed: bool) -> void:
		GameState.save_settings()
	)
	v2.add_child(_sl_joy_scale)

	var pos_grid := GridContainer.new()
	pos_grid.columns = 2
	pos_grid.add_theme_constant_override("h_separation", 12)
	pos_grid.add_theme_constant_override("v_separation", 4)
	v2.add_child(pos_grid)

	var x_box := VBoxContainer.new()
	x_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_grid.add_child(x_box)
	_lbl_joy_x = Label.new()
	_lbl_joy_x.add_theme_font_size_override("font_size", 13)
	_lbl_joy_x.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	x_box.add_child(_lbl_joy_x)
	_sl_joy_x = _make_slider(0.0, 1.0, 0.02)
	_sl_joy_x.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		GameState.apply_joystick_offset(Vector2(v, GameState.joystick_offset.y), true, false)
	)
	_sl_joy_x.drag_ended.connect(func(_changed: bool) -> void:
		GameState.save_settings()
	)
	x_box.add_child(_sl_joy_x)

	var y_box := VBoxContainer.new()
	y_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_grid.add_child(y_box)
	_lbl_joy_y = Label.new()
	_lbl_joy_y.add_theme_font_size_override("font_size", 13)
	_lbl_joy_y.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	y_box.add_child(_lbl_joy_y)
	_sl_joy_y = _make_slider(0.0, 1.0, 0.02)
	_sl_joy_y.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		GameState.apply_joystick_offset(Vector2(GameState.joystick_offset.x, v), true, false)
	)
	_sl_joy_y.drag_ended.connect(func(_changed: bool) -> void:
		GameState.save_settings()
	)
	y_box.add_child(_sl_joy_y)

	var r_jact := HBoxContainer.new()
	r_jact.add_theme_constant_override("separation", 8)
	v2.add_child(r_jact)
	var btn_drag_joy := _make_btn("Kéo Chỉnh Trực Tiếp", Vector2(0, 50), _style_btn_gold, Color(1.0, 0.95, 0.64), "joystick", Color(1.0, 0.88, 0.42))
	btn_drag_joy.name = "BtnDirectDragJoystick"
	btn_drag_joy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_drag_joy.pressed.connect(func() -> void: joystick_customizer_requested.emit())
	r_jact.add_child(btn_drag_joy)

	var btn_reset_joy := _make_btn("Đặt Lại", Vector2(132, 50), _style_btn, Color(0.95, 0.99, 1.0), "compass", Color(0.68, 0.92, 1.0))
	btn_reset_joy.pressed.connect(func() -> void: GameState.reset_joystick_defaults())
	r_jact.add_child(btn_reset_joy)

	# ==========================================================================
	# 3. ÂM THANH
	# ==========================================================================
	var v3 := _make_section_card("sound", "3. ÂM THANH HỆ THỐNG", Color(1.0, 0.88, 0.42))
	_lbl_vol_val = Label.new()
	_lbl_vol_val.add_theme_font_size_override("font_size", 14)
	_lbl_vol_val.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	v3.add_child(_lbl_vol_val)

	_sl_vol = _make_slider(0.0, 1.0, 0.05)
	_sl_vol.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		GameState.apply_master_volume(v, true, false)
	)
	_sl_vol.drag_ended.connect(func(_changed: bool) -> void:
		GameState.save_settings()
	)
	v3.add_child(_sl_vol)

	# ==========================================================================
	# 4. BIỂN & THỜI GIAN
	# ==========================================================================
	var v4 := _make_section_card("swim", "4. BIỂN & THỜI GIAN TRƯỜNG SA", Color(0.45, 0.92, 1.0))

	_lbl_wave_val = Label.new()
	_lbl_wave_val.add_theme_font_size_override("font_size", 14)
	_lbl_wave_val.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	_lbl_wave_val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v4.add_child(_lbl_wave_val)

	var wave_rows_vb := VBoxContainer.new()
	wave_rows_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	wave_rows_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wave_rows_vb.add_theme_constant_override("separation", 6)
	v4.add_child(wave_rows_vb)

	var r_wave_top := HBoxContainer.new()
	r_wave_top.mouse_filter = Control.MOUSE_FILTER_PASS
	r_wave_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_wave_top.add_theme_constant_override("separation", 6)
	wave_rows_vb.add_child(r_wave_top)

	var r_wave_bot := HBoxContainer.new()
	r_wave_bot.mouse_filter = Control.MOUSE_FILTER_PASS
	r_wave_bot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_wave_bot.add_theme_constant_override("separation", 6)
	wave_rows_vb.add_child(r_wave_bot)

	_wave_level_btns.clear()
	var wave_cols: Array[Color] = [
		Color(0.42, 0.96, 0.94), # Cap 1 Em A (calm cyan)
		Color(0.42, 0.94, 0.66), # Cap 3 Song Nhe (emerald)
		Color(0.46, 0.84, 1.00), # Cap 5 Tieu Chuan (sky)
		Color(1.00, 0.86, 0.36), # Cap 7 Bien Dong (amber)
		Color(1.00, 0.58, 0.26), # Cap 9 Bao Manh (orange)
		Color(0.98, 0.30, 0.34), # Cap 11 Cuong Phong (crimson)
		Color(0.86, 0.22, 0.56), # Cap 12 Sieu Bao 14m (deep violet/red)
	]
	for wi in range(GameState.WAVE_LEVEL_SHORT_LABELS.size()):
		var w_idx := wi
		var w_ico := "storm" if wi >= 4 else "swim"
		var w_col := wave_cols[mini(wi, wave_cols.size() - 1)]
		var b_wave := _make_btn(GameState.WAVE_LEVEL_SHORT_LABELS[wi], Vector2(0, 48), null, Color(0.95, 0.99, 1.0), w_ico, w_col, 13)
		b_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_wave.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_wave.pressed.connect(func() -> void:
			GameState.set_wave_scale_level(w_idx, false)
		)
		if wi < 4:
			r_wave_top.add_child(b_wave)
		else:
			r_wave_bot.add_child(b_wave)
		_wave_level_btns.append(b_wave)

	_lbl_weather_val = Label.new()
	_lbl_weather_val.add_theme_font_size_override("font_size", 14)
	_lbl_weather_val.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	v4.add_child(_lbl_weather_val)

	var r_weather := HBoxContainer.new()
	r_weather.add_theme_constant_override("separation", 8)
	v4.add_child(r_weather)
	_weather_btns.clear()
	for wd in [
		{"id": "calm", "lbl": "Biển Lặng", "ico": "sun", "col": Color(1.0, 0.88, 0.42)},
		{"id": "rain", "lbl": "Mưa Rào", "ico": "rain", "col": Color(0.48, 0.88, 1.0)},
		{"id": "storm", "lbl": "Bão Biển", "ico": "storm", "col": Color(1.0, 0.60, 0.36)},
	]:
		var wid := str(wd["id"])
		var bw := _make_btn(str(wd["lbl"]), Vector2(0, 48), null, Color(0.95, 0.99, 1.0), str(wd["ico"]), wd["col"])
		bw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bw.pressed.connect(func() -> void:
			GameState.set_weather(wid, false)
		)
		r_weather.add_child(bw)
		_weather_btns.append({"btn": bw, "id": wid})

	# In-game only: Time speed controls + Save & Return to Main Menu
	_ingame_time_box = VBoxContainer.new()
	_ingame_time_box.add_theme_constant_override("separation", 8)
	v4.add_child(_ingame_time_box)

	_ingame_time_box.add_child(HSeparator.new())
	_lbl_speed_val = Label.new()
	_lbl_speed_val.add_theme_font_size_override("font_size", 14)
	_lbl_speed_val.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	_ingame_time_box.add_child(_lbl_speed_val)

	var r_spd := HBoxContainer.new()
	r_spd.add_theme_constant_override("separation", 6)
	_ingame_time_box.add_child(r_spd)
	_speed_btns.clear()
	for spd: float in [1.0, 2.0, 5.0, 10.0]:
		var sv := spd
		var bs := _make_btn("%.0fx" % sv, Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "fast_forward", Color(0.54, 0.94, 1.0), 13)
		bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bs.pressed.connect(func() -> void:
			GameState.time_paused = false
			GameState.set_time_speed_multiplier(sv)
		)
		r_spd.add_child(bs)
		_speed_btns.append({"btn": bs, "val": sv})

	var r_tact := HBoxContainer.new()
	r_tact.add_theme_constant_override("separation", 8)
	_ingame_time_box.add_child(r_tact)
	_btn_pause_time = _make_btn("Tạm Dừng Thời Gian", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "pause", Color(0.84, 0.94, 1.0))
	_btn_pause_time.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_pause_time.pressed.connect(func() -> void:
		GameState.time_paused = not GameState.time_paused
		refresh_from_state()
	)
	r_tact.add_child(_btn_pause_time)

	var bt2 := _make_btn("+2 Giờ", Vector2(126, 48), _style_btn_gold, Color(1.0, 0.94, 0.56), "clock", Color(1.0, 0.88, 0.42))
	bt2.pressed.connect(func() -> void:
		GameState.advance_time_hours(2.0)
		refresh_from_state()
	)
	r_tact.add_child(bt2)

	# ==========================================================================
	# 5. ĐOẠN GIỚI THIỆU ĐIỆN ẢNH (AAA TRAILER · 3 PHÚT)
	# ==========================================================================
	var v5 := _make_section_card("camera", "5. ĐOẠN GIỚI THIỆU ĐIỆN ẢNH (AAA TRAILER · 3 PHÚT)", Color(1.0, 0.86, 0.36))

	var lbl_cin_desc := Label.new()
	lbl_cin_desc.text = "Phim thời gian thực 12 Hồi · 26 Cú Máy toàn cảnh Đảo Trường Sa Lớn, hạm đội tàu ngầm & tàu mặt nước, sân bay 09/27, C4ISR, S-400 và Nhà Giàn DK1/15 kèm nhạc giao hưởng 5 chương."
	lbl_cin_desc.add_theme_font_size_override("font_size", 13)
	lbl_cin_desc.add_theme_color_override("font_color", Color(0.84, 0.94, 1.0))
	lbl_cin_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v5.add_child(lbl_cin_desc)

	_btn_play_cinematic = _make_btn("Phát Đoạn Giới Thiệu Toàn Đảo (180s)", Vector2(0, 52), _style_btn_gold, Color(1.0, 0.96, 0.72), "play", Color(1.0, 0.88, 0.38), 15)
	_btn_play_cinematic.name = "BtnPlayCinematicIntro"
	_btn_play_cinematic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_play_cinematic.pressed.connect(func() -> void: play_cinematic_intro_requested.emit())
	v5.add_child(_btn_play_cinematic)

	_btn_auto_play_cinematic = _make_btn("Tự động phát khi mở game: BẬT", Vector2(0, 48), null, Color(0.95, 0.99, 1.0), "star", Color(1.0, 0.88, 0.42))
	_btn_auto_play_cinematic.name = "BtnToggleAutoPlayCinematic"
	_btn_auto_play_cinematic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_auto_play_cinematic.pressed.connect(func() -> void:
		GameState.apply_auto_play_intro_cinematic(not GameState.auto_play_intro_cinematic)
	)
	v5.add_child(_btn_auto_play_cinematic)

	_btn_return_menu = _make_btn("Lưu & Về Menu Chính", Vector2(0, 52), _style_btn_danger, Color(1.0, 0.95, 0.92), "home", Color(1.0, 0.86, 0.80), 15)
	_btn_return_menu.name = "BtnSaveAndMainMenu"
	_btn_return_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_return_menu.pressed.connect(func() -> void: return_to_main_menu_requested.emit())
	_root_vb.add_child(_btn_return_menu)

	_apply_scroll_pass_filters(_root_vb)
	TouchScrollGuard.install(self)
	TouchScrollGuard.refresh_children(self)


func refresh_from_state() -> void:
	if not _built or GameState == null:
		return
	_syncing_ui = true

	var g_labels := ["Mượt", "Cao", "Tối Đa"]
	if _lbl_gfx_val != null:
		_lbl_gfx_val.text = "Chất lượng đồ họa: %s" % g_labels[clampi(GameState.graphics_quality, 0, 2)]
	for i in range(_gfx_btns.size()):
		_set_btn_active(_gfx_btns[i], i == GameState.graphics_quality)

	if _lbl_res_val != null:
		_lbl_res_val.text = "Độ phân giải dựng 3D: %d%%" % int(round(GameState.resolution_3d_scale * 100.0))
	for rp in _res_btns:
		var b := rp["btn"] as Button
		var rv := float(rp["val"])
		_set_btn_active(b, absf(GameState.resolution_3d_scale - rv) <= 0.052)

	if _lbl_fps_val != null:
		_lbl_fps_val.text = "Giới hạn khung hình (Tản nhiệt iPhone): %d FPS" % GameState.fps_cap
	_set_btn_active(_btn_fps_30, GameState.fps_cap <= 35)
	_set_btn_active(_btn_fps_60, GameState.fps_cap > 35)

	if _btn_ocean_battery != null:
		var bs_on := GameState.ocean_battery_saver
		_btn_ocean_battery.text = "Biển Tiết Kiệm Pin iOS: %s" % ("BẬT (Mát máy, nhẹ GPU)" if bs_on else "TẮT (Khúc xạ đáy biển)")
		_set_btn_active(_btn_ocean_battery, bs_on)

	if _btn_perf_analog != null:
		var perf_on := GameState.show_perf_analog_hud
		_btn_perf_analog.text = "Đồng Hồ Hiệu Suất FPS / DC / VRAM: %s" % ("BẬT" if perf_on else "TẮT")
		_set_btn_active(_btn_perf_analog, perf_on)

	if _lbl_ui_scale != null:
		_lbl_ui_scale.text = "Cỡ Giao Diện HUD (Nút bấm & Chữ): %.2fx" % GameState.hud_ui_scale
	for sp in _ui_scale_btns:
		var b := sp["btn"] as Button
		var sv := float(sp["val"])
		_set_btn_active(b, absf(GameState.hud_ui_scale - sv) < 0.04)

	if _lbl_sens_val != null:
		_lbl_sens_val.text = "Độ nhạy xoay Camera cảm ứng: %.1fx" % GameState.touch_sensitivity
	if _sl_sens != null:
		_sl_sens.value = GameState.touch_sensitivity

	if _btn_virtual_joystick != null:
		var joy_on := GameState.show_virtual_joystick
		_btn_virtual_joystick.text = "Joystick Ảo Trên Màn Hình: %s" % ("BẬT" if joy_on else "TẮT")
		_set_btn_active(_btn_virtual_joystick, joy_on)

	_set_btn_active(_btn_joy_fixed, GameState.joystick_fixed)
	_set_btn_active(_btn_joy_float, not GameState.joystick_fixed)

	if _lbl_joy_scale != null:
		_lbl_joy_scale.text = "Kích thước Joystick: %d%%" % int(round(GameState.joystick_scale * 100.0))
	if _sl_joy_scale != null:
		_sl_joy_scale.value = GameState.joystick_scale

	if _lbl_joy_x != null:
		_lbl_joy_x.text = "Vị trí Ngang X: %d%%" % int(round(GameState.joystick_offset.x * 100.0))
	if _sl_joy_x != null:
		_sl_joy_x.value = GameState.joystick_offset.x

	if _lbl_joy_y != null:
		_lbl_joy_y.text = "Vị trí Dọc Y: %d%%" % int(round(GameState.joystick_offset.y * 100.0))
	if _sl_joy_y != null:
		_sl_joy_y.value = GameState.joystick_offset.y

	if _lbl_vol_val != null:
		_lbl_vol_val.text = "Âm lượng hệ thống: %d%%" % int(round(GameState.master_volume * 100.0))
	if _sl_vol != null:
		_sl_vol.value = GameState.master_volume

	if _lbl_wave_val != null:
		var est_wave_h := GameState._target_wave_height * 2.1
		_lbl_wave_val.text = "Thang Sóng Beaufort: %s (%.2fx · Cao sóng ~%.1fm)" % [
			GameState.get_wave_level_label(),
			GameState.get_wave_level_scale(),
			est_wave_h,
		]
	for wi in range(_wave_level_btns.size()):
		_set_btn_active(_wave_level_btns[wi], wi == GameState.wave_scale_level)

	if _lbl_weather_val != null:
		_lbl_weather_val.text = "Thời tiết Trường Sa: %s" % GameState.get_weather_label_vi()
	for wb in _weather_btns:
		_set_btn_active(wb["btn"] as Button, str(wb["id"]) == GameState.weather)

	if _lbl_speed_val != null:
		var p_txt := "ĐANG TẠM DỪNG" if GameState.time_paused else ("%.0fx" % GameState.time_speed_minutes_per_sec)
		_lbl_speed_val.text = "Tốc độ thời gian: %s  |  Giờ đảo: %s" % [p_txt, GameState.get_time_string()]
	for sb in _speed_btns:
		var b := sb["btn"] as Button
		var sv := float(sb["val"])
		_set_btn_active(b, (not GameState.time_paused) and absf(GameState.time_speed_minutes_per_sec - sv) < 0.25)
	if _btn_pause_time != null:
		_btn_pause_time.text = "Tiếp Tục Thời Gian" if GameState.time_paused else "Tạm Dừng Thời Gian"
		_set_btn_active(_btn_pause_time, GameState.time_paused)

	if _btn_auto_play_cinematic != null:
		var auto_cin := GameState.auto_play_intro_cinematic
		_btn_auto_play_cinematic.text = "Tự động phát khi mở game: %s" % ("BẬT" if auto_cin else "TẮT")
		_set_btn_active(_btn_auto_play_cinematic, auto_cin)

	_syncing_ui = false
