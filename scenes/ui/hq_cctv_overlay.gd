extends CanvasLayer
class_name HQCCTVOverlay

## V8.2.0 — Fullscreen Real-Time Military Security CCTV Console (`layer = 34`):
## - Connects live to HQCommandInterior (`hq_command_interior.gd`) 8-channel SubViewport CCTV feed.
## - Responsive Safe-Area layout on iPhone 844x390 & 932x430 @ 1.30x + Desktop 1280x720 (0px overlap).
## - Shader-free Military Night Vision (NVG) green-phosphor overlay + pure _draw() scanlines & reticle
##   (0 screen/depth texture reads, 0 Metal TBDR flushes, 0 per-frame heap allocations).
## - PTZ 4-way pan/tilt + reset, x1/x2/x4 zoom, True Color / NVG toggle, 8-channel CAM-01..08 switcher.
## - Strictly 0 Unicode emojis or non-ASCII arrows; full teardown in _exit_tree() (0 ObjectDB leaks).

signal cctv_closed

const YAW_MIN_DEG: float = -45.0
const YAW_MAX_DEG: float = 45.0
const PITCH_MIN_DEG: float = -25.0
const PITCH_MAX_DEG: float = 20.0
const PTZ_TAP_YAW_DEG: float = 6.0
const PTZ_TAP_PITCH_DEG: float = 4.5
const PTZ_HOLD_YAW_SPEED: float = 38.0
const PTZ_HOLD_PITCH_SPEED: float = 28.0
const PTZ_HOLD_DELAY_SEC: float = 0.20
const ZOOM_LEVELS: Array[float] = [1.0, 2.0, 4.0]


class _CCTVReticleCanvas extends Control:
	var nvg_enabled: bool = false

	func _draw() -> void:
		var sz := size
		if sz.x < 16.0 or sz.y < 16.0:
			return
		var line_col := Color(0.24, 1.0, 0.38, 0.14) if nvg_enabled else Color(0.50, 0.88, 1.0, 0.055)
		var step_y := 4.0 if nvg_enabled else 6.0
		var y := 2.0
		while y < sz.y:
			draw_line(Vector2(0.0, y), Vector2(sz.x, y), line_col, 1.0, false)
			y += step_y

		var reticle_col := Color(0.32, 1.0, 0.44, 0.78) if nvg_enabled else Color(0.56, 0.94, 1.0, 0.56)
		var sub_col := Color(reticle_col.r, reticle_col.g, reticle_col.b, reticle_col.a * 0.55)

		# Tactical corner L-brackets
		var pad := 14.0
		var arm := clampf(minf(sz.x, sz.y) * 0.09, 14.0, 28.0)
		var x0 := pad
		var y0 := pad
		var x1 := sz.x - pad
		var y1 := sz.y - pad
		draw_line(Vector2(x0, y0), Vector2(x0 + arm, y0), reticle_col, 2.0, true)
		draw_line(Vector2(x0, y0), Vector2(x0, y0 + arm), reticle_col, 2.0, true)
		draw_line(Vector2(x1, y0), Vector2(x1 - arm, y0), reticle_col, 2.0, true)
		draw_line(Vector2(x1, y0), Vector2(x1, y0 + arm), reticle_col, 2.0, true)
		draw_line(Vector2(x0, y1), Vector2(x0 + arm, y1), reticle_col, 2.0, true)
		draw_line(Vector2(x0, y1), Vector2(x0, y1 - arm), reticle_col, 2.0, true)
		draw_line(Vector2(x1, y1), Vector2(x1 - arm, y1), reticle_col, 2.0, true)
		draw_line(Vector2(x1, y1), Vector2(x1, y1 - arm), reticle_col, 2.0, true)

		# Center military crosshair reticle with mildot graduations
		var c := sz * 0.5
		var gap := 10.0
		var span := clampf(minf(sz.x, sz.y) * 0.16, 26.0, 56.0)
		draw_line(Vector2(c.x - span, c.y), Vector2(c.x - gap, c.y), reticle_col, 1.5, true)
		draw_line(Vector2(c.x + gap, c.y), Vector2(c.x + span, c.y), reticle_col, 1.5, true)
		draw_line(Vector2(c.x, c.y - span), Vector2(c.x, c.y - gap), reticle_col, 1.5, true)
		draw_line(Vector2(c.x, c.y + gap), Vector2(c.x, c.y + span), reticle_col, 1.5, true)
		draw_circle(c, 2.0, reticle_col)
		draw_arc(c, span * 0.62, 0.0, TAU, 36, sub_col, 1.2, true)
		for step_i: int in [1, 2]:
			var off := gap + (span - gap) * (float(step_i) / 3.0)
			draw_line(Vector2(c.x - off, c.y - 4.0), Vector2(c.x - off, c.y + 4.0), sub_col, 1.2, true)
			draw_line(Vector2(c.x + off, c.y - 4.0), Vector2(c.x + off, c.y + 4.0), sub_col, 1.2, true)
			draw_line(Vector2(c.x - 4.0, c.y - off), Vector2(c.x + 4.0, c.y - off), sub_col, 1.2, true)
			draw_line(Vector2(c.x - 4.0, c.y + off), Vector2(c.x + 4.0, c.y + off), sub_col, 1.2, true)


var is_open: bool = false

var _hq_room: Node = null
var _channels: Array[Dictionary] = []
var _active_idx: int = 0
var _yaw_deg: float = 0.0
var _pitch_deg: float = 0.0
var _zoom_mult: float = 1.0
var _nvg_enabled: bool = false

var _ptz_hold_yaw: float = 0.0
var _ptz_hold_pitch: float = 0.0
var _ptz_hold_timer: float = 0.0
var _active_ptz_btn: Button = null
var _rec_blink_t: float = 0.0
var _rec_blink_on: bool = true
var _telemetry_accum: float = 0.0
var _last_sec_stamp: int = -1
var _last_day_stamp: int = -1
var _last_weather_stamp: String = ""

var _backdrop: ColorRect = null
var _safe_root: Control = null
var _main_vbox: VBoxContainer = null
var _top_bar: PanelContainer = null
var _rec_dot: ColorRect = null
var _ico_cam: TextureRect = null
var _lbl_cam_title: Label = null
var _lbl_telemetry: Label = null
var _btn_close: Button = null

var _middle_row: HBoxContainer = null
var _monitor_panel: PanelContainer = null
var _video_rect: TextureRect = null
var _nvg_tint_rect: ColorRect = null
var _reticle_canvas: _CCTVReticleCanvas = null
var _osd_badge: PanelContainer = null
var _lbl_osd: Label = null

var _rail_panel: PanelContainer = null
var _rail_vbox: VBoxContainer = null
var _ptz_grid: GridContainer = null
var _lbl_ptz_hdr: Label = null
var _lbl_zoom_hdr: Label = null
var _lbl_mode_hdr: Label = null
var _btn_ptz_up: Button = null
var _btn_ptz_down: Button = null
var _btn_ptz_left: Button = null
var _btn_ptz_right: Button = null
var _btn_ptz_reset: Button = null
var _zoom_btns: Array[Button] = []
var _btn_mode_color: Button = null
var _btn_mode_nvg: Button = null
var _mode_row: BoxContainer = null

var _channel_panel: PanelContainer = null
var _channel_row: HBoxContainer = null
var _channel_btns: Array[Button] = []

var _style_bar: StyleBoxFlat = null
var _style_monitor: StyleBoxFlat = null
var _style_monitor_nvg: StyleBoxFlat = null
var _style_osd: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_active: StyleBoxFlat = null
var _style_btn_nvg_active: StyleBoxFlat = null
var _style_btn_danger: StyleBoxFlat = null
var _style_btn_pressed: StyleBoxFlat = null


func _ready() -> void:
	name = "HQCCTVOverlay"
	layer = 34
	visible = false

	_init_styles()
	_build_ui()

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_layout):
		vp.size_changed.connect(_apply_layout)
	if GameState != null and not GameState.settings_changed.is_connected(_apply_layout):
		GameState.settings_changed.connect(_apply_layout)

	_apply_layout()
	set_process(false)
	set_process_input(false)
	set_process_unhandled_key_input(false)


func _exit_tree() -> void:
	if is_open:
		_restore_room_and_modal_state()
		is_open = false
	_clear_ptz_hold()

	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_layout):
		vp.size_changed.disconnect(_apply_layout)
	if GameState != null and GameState.settings_changed.is_connected(_apply_layout):
		GameState.settings_changed.disconnect(_apply_layout)

	if _video_rect != null and is_instance_valid(_video_rect):
		_video_rect.texture = null
	_hq_room = null
	_channels.clear()
	_channel_btns.clear()
	_zoom_btns.clear()


func _init_styles() -> void:
	_style_bar = StyleBoxFlat.new()
	_style_bar.bg_color = Color(0.03, 0.08, 0.14, 0.96)
	_style_bar.border_width_left = 1
	_style_bar.border_width_top = 1
	_style_bar.border_width_right = 1
	_style_bar.border_width_bottom = 1
	_style_bar.border_color = Color(0.22, 0.66, 0.84, 0.72)
	_style_bar.corner_radius_top_left = 8
	_style_bar.corner_radius_top_right = 8
	_style_bar.corner_radius_bottom_right = 8
	_style_bar.corner_radius_bottom_left = 8
	_style_bar.content_margin_left = 10.0
	_style_bar.content_margin_top = 5.0
	_style_bar.content_margin_right = 10.0
	_style_bar.content_margin_bottom = 5.0

	_style_monitor = StyleBoxFlat.new()
	_style_monitor.bg_color = Color(0.01, 0.03, 0.05, 1.0)
	_style_monitor.border_width_left = 2
	_style_monitor.border_width_top = 2
	_style_monitor.border_width_right = 2
	_style_monitor.border_width_bottom = 2
	_style_monitor.border_color = Color(0.26, 0.78, 0.94, 0.82)
	_style_monitor.corner_radius_top_left = 8
	_style_monitor.corner_radius_top_right = 8
	_style_monitor.corner_radius_bottom_right = 8
	_style_monitor.corner_radius_bottom_left = 8

	_style_monitor_nvg = _style_monitor.duplicate() as StyleBoxFlat
	_style_monitor_nvg.border_color = Color(0.24, 0.98, 0.42, 0.92)

	_style_osd = StyleBoxFlat.new()
	_style_osd.bg_color = Color(0.02, 0.07, 0.11, 0.80)
	_style_osd.border_width_left = 1
	_style_osd.border_width_top = 1
	_style_osd.border_width_right = 1
	_style_osd.border_width_bottom = 1
	_style_osd.border_color = Color(0.28, 0.78, 0.92, 0.62)
	_style_osd.corner_radius_top_left = 6
	_style_osd.corner_radius_top_right = 6
	_style_osd.corner_radius_bottom_right = 6
	_style_osd.corner_radius_bottom_left = 6
	_style_osd.content_margin_left = 8.0
	_style_osd.content_margin_top = 3.0
	_style_osd.content_margin_right = 8.0
	_style_osd.content_margin_bottom = 3.0

	_style_btn = StyleBoxFlat.new()
	_style_btn.bg_color = Color(0.06, 0.15, 0.25, 0.94)
	_style_btn.border_width_left = 1
	_style_btn.border_width_top = 1
	_style_btn.border_width_right = 1
	_style_btn.border_width_bottom = 1
	_style_btn.border_color = Color(0.26, 0.68, 0.86, 0.74)
	_style_btn.corner_radius_top_left = 7
	_style_btn.corner_radius_top_right = 7
	_style_btn.corner_radius_bottom_right = 7
	_style_btn.corner_radius_bottom_left = 7
	_style_btn.content_margin_left = 6.0
	_style_btn.content_margin_top = 4.0
	_style_btn.content_margin_right = 6.0
	_style_btn.content_margin_bottom = 4.0

	_style_btn_active = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_active.bg_color = Color(0.11, 0.34, 0.48, 0.98)
	_style_btn_active.border_width_left = 2
	_style_btn_active.border_width_top = 2
	_style_btn_active.border_width_right = 2
	_style_btn_active.border_width_bottom = 2
	_style_btn_active.border_color = Color(0.98, 0.84, 0.32, 0.96)

	_style_btn_nvg_active = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_nvg_active.bg_color = Color(0.07, 0.30, 0.14, 0.98)
	_style_btn_nvg_active.border_width_left = 2
	_style_btn_nvg_active.border_width_top = 2
	_style_btn_nvg_active.border_width_right = 2
	_style_btn_nvg_active.border_width_bottom = 2
	_style_btn_nvg_active.border_color = Color(0.26, 1.0, 0.42, 0.98)

	_style_btn_danger = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_danger.bg_color = Color(0.40, 0.10, 0.11, 0.96)
	_style_btn_danger.border_color = Color(1.0, 0.48, 0.42, 0.94)

	_style_btn_pressed = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_pressed.bg_color = Color(0.16, 0.42, 0.56, 0.98)
	_style_btn_pressed.border_color = Color(0.96, 0.98, 1.0, 0.96)


func _make_btn(label_text: String, style: StyleBox, text_col: Color = Color(0.94, 0.98, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE, icon_size: int = 15) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = label_text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.72))
	b.add_theme_stylebox_override("normal", style)
	b.add_theme_stylebox_override("hover", style)
	b.add_theme_stylebox_override("pressed", _style_btn_pressed)
	if not icon_id.is_empty() and UIIcons != null:
		UIIcons.apply_button_icon(b, icon_id, icon_size, icon_tint)
	return b


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "CCTVBackdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.015, 0.04, 0.07, 0.96)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	_safe_root = Control.new()
	_safe_root.name = "CCTVSafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	_main_vbox = VBoxContainer.new()
	_main_vbox.name = "CCTVMainVBox"
	_main_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_main_vbox.add_theme_constant_override("separation", 6)
	_safe_root.add_child(_main_vbox)

	# ------------------------------------------------------------------
	# 1. TOP MILITARY TELEMETRY BAR
	# ------------------------------------------------------------------
	_top_bar = PanelContainer.new()
	_top_bar.name = "CCTVTopBar"
	_top_bar.add_theme_stylebox_override("panel", _style_bar)
	_main_vbox.add_child(_top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 8)
	_top_bar.add_child(top_hb)

	_rec_dot = ColorRect.new()
	_rec_dot.name = "RecIndicatorSquare"
	_rec_dot.custom_minimum_size = Vector2(10.0, 10.0)
	_rec_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rec_dot.color = Color(1.0, 0.22, 0.20, 1.0)
	_rec_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(_rec_dot)

	if UIIcons != null:
		_ico_cam = UIIcons.make_icon_rect("cctv", 17, Color(0.42, 0.94, 1.0))
		_ico_cam.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top_hb.add_child(_ico_cam)

	_lbl_cam_title = Label.new()
	_lbl_cam_title.name = "LblCamTitle"
	_lbl_cam_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_cam_title.clip_text = true
	_lbl_cam_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_cam_title.add_theme_font_size_override("font_size", 14)
	_lbl_cam_title.add_theme_color_override("font_color", Color(0.98, 0.90, 0.42))
	_lbl_cam_title.text = "[REC TRỰC TIẾP] CAM-01 - Cổng Sở Chỉ Huy"
	top_hb.add_child(_lbl_cam_title)

	_lbl_telemetry = Label.new()
	_lbl_telemetry.name = "LblTelemetry"
	_lbl_telemetry.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_telemetry.add_theme_font_size_override("font_size", 12)
	_lbl_telemetry.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_lbl_telemetry.text = "T2 04/05/2026 - 06:45:00 - Biển lặng"
	top_hb.add_child(_lbl_telemetry)

	_btn_close = _make_btn("Đóng CCTV", _style_btn_danger, Color(1.0, 0.94, 0.92), "close", Color(1.0, 0.88, 0.86), 14)
	_btn_close.name = "BtnCloseCCTV"
	_btn_close.custom_minimum_size = Vector2(108.0, 44.0)
	_btn_close.pressed.connect(close_cctv)
	top_hb.add_child(_btn_close)

	# ------------------------------------------------------------------
	# 2. MIDDLE ROW: LIVE MONITOR + RIGHT TACTICAL CONTROL RAIL
	# ------------------------------------------------------------------
	_middle_row = HBoxContainer.new()
	_middle_row.name = "CCTVMiddleRow"
	_middle_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_middle_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_middle_row.add_theme_constant_override("separation", 6)
	_main_vbox.add_child(_middle_row)

	_monitor_panel = PanelContainer.new()
	_monitor_panel.name = "CCTVMonitorPanel"
	_monitor_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_monitor_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_monitor_panel.add_theme_stylebox_override("panel", _style_monitor)
	_middle_row.add_child(_monitor_panel)

	var monitor_clip := Control.new()
	monitor_clip.name = "MonitorViewportClip"
	monitor_clip.clip_contents = true
	monitor_clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	monitor_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	monitor_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monitor_panel.add_child(monitor_clip)

	_video_rect = TextureRect.new()
	_video_rect.name = "CCTVLiveFeedRect"
	_video_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_video_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_video_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_video_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	monitor_clip.add_child(_video_rect)

	_nvg_tint_rect = ColorRect.new()
	_nvg_tint_rect.name = "NVGPhosphorTint"
	_nvg_tint_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nvg_tint_rect.color = Color(0.05, 0.26, 0.09, 0.18)
	_nvg_tint_rect.visible = false
	_nvg_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	monitor_clip.add_child(_nvg_tint_rect)

	_reticle_canvas = _CCTVReticleCanvas.new()
	_reticle_canvas.name = "CCTVReticleCanvas"
	_reticle_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reticle_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	monitor_clip.add_child(_reticle_canvas)

	_osd_badge = PanelContainer.new()
	_osd_badge.name = "CCTVTelemetryOSD"
	_osd_badge.anchor_left = 0.0
	_osd_badge.anchor_top = 1.0
	_osd_badge.anchor_right = 0.0
	_osd_badge.anchor_bottom = 1.0
	_osd_badge.offset_left = 10.0
	_osd_badge.offset_top = -32.0
	_osd_badge.offset_right = 340.0
	_osd_badge.offset_bottom = -8.0
	_osd_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_osd_badge.add_theme_stylebox_override("panel", _style_osd)
	monitor_clip.add_child(_osd_badge)

	_lbl_osd = Label.new()
	_lbl_osd.name = "LblOSD"
	_lbl_osd.clip_text = true
	_lbl_osd.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_osd.add_theme_font_size_override("font_size", 11)
	_lbl_osd.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0))
	_lbl_osd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl_osd.text = "PTZ YAW +0 | PITCH +0 | ZOOM x1 | MÀU THỰC"
	_osd_badge.add_child(_lbl_osd)

	# Right Tactical Control Rail (plain ScrollContainer without TouchScrollGuard so >=36px PTZ buttons scroll on ultra-short screens with zero hold-latch!)
	_rail_panel = PanelContainer.new()
	_rail_panel.name = "CCTVTacticalRail"
	_rail_panel.custom_minimum_size = Vector2(210.0, 0.0)
	_rail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rail_panel.add_theme_stylebox_override("panel", _style_bar)
	_middle_row.add_child(_rail_panel)

	var rail_scroll := ScrollContainer.new()
	rail_scroll.name = "CCTVRailScroll"
	rail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	rail_scroll.scroll_deadzone = 18
	_rail_panel.add_child(rail_scroll)

	_rail_vbox = VBoxContainer.new()
	_rail_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rail_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rail_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_rail_vbox.add_theme_constant_override("separation", 4)
	rail_scroll.add_child(_rail_vbox)

	# PTZ Section
	_lbl_ptz_hdr = Label.new()
	_lbl_ptz_hdr.text = "ĐIỀU KHIỂN PTZ"
	_lbl_ptz_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_ptz_hdr.add_theme_font_size_override("font_size", 10)
	_lbl_ptz_hdr.add_theme_color_override("font_color", Color(0.56, 0.88, 1.0))
	_rail_vbox.add_child(_lbl_ptz_hdr)

	_ptz_grid = GridContainer.new()
	_ptz_grid.columns = 3
	_ptz_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ptz_grid.add_theme_constant_override("h_separation", 4)
	_ptz_grid.add_theme_constant_override("v_separation", 3)
	_rail_vbox.add_child(_ptz_grid)

	var sp_tl := Control.new()
	sp_tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ptz_grid.add_child(sp_tl)

	_btn_ptz_up = _make_btn("Lên", _style_btn, Color(0.94, 0.98, 1.0), "arrow_up", Color(0.58, 0.94, 1.0), 12)
	_btn_ptz_up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ptz_up.button_down.connect(_on_ptz_dir_down.bind(0.0, 1.0, _btn_ptz_up))
	_btn_ptz_up.button_up.connect(_clear_ptz_hold)
	_ptz_grid.add_child(_btn_ptz_up)

	var sp_tr := Control.new()
	sp_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ptz_grid.add_child(sp_tr)

	_btn_ptz_left = _make_btn("Trái", _style_btn, Color(0.94, 0.98, 1.0), "arrow_left", Color(0.58, 0.94, 1.0), 12)
	_btn_ptz_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ptz_left.button_down.connect(_on_ptz_dir_down.bind(-1.0, 0.0, _btn_ptz_left))
	_btn_ptz_left.button_up.connect(_clear_ptz_hold)
	_ptz_grid.add_child(_btn_ptz_left)

	_btn_ptz_reset = _make_btn("Đặt lại", _style_btn, Color(1.0, 0.90, 0.44))
	_btn_ptz_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ptz_reset.pressed.connect(_on_ptz_reset_pressed)
	_ptz_grid.add_child(_btn_ptz_reset)

	_btn_ptz_right = _make_btn("Phải", _style_btn, Color(0.94, 0.98, 1.0), "arrow_right", Color(0.58, 0.94, 1.0), 12)
	_btn_ptz_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ptz_right.button_down.connect(_on_ptz_dir_down.bind(1.0, 0.0, _btn_ptz_right))
	_btn_ptz_right.button_up.connect(_clear_ptz_hold)
	_ptz_grid.add_child(_btn_ptz_right)

	var sp_bl := Control.new()
	sp_bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ptz_grid.add_child(sp_bl)

	_btn_ptz_down = _make_btn("Xuống", _style_btn, Color(0.94, 0.98, 1.0), "arrow_down", Color(0.58, 0.94, 1.0), 12)
	_btn_ptz_down.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_ptz_down.button_down.connect(_on_ptz_dir_down.bind(0.0, -1.0, _btn_ptz_down))
	_btn_ptz_down.button_up.connect(_clear_ptz_hold)
	_ptz_grid.add_child(_btn_ptz_down)

	var sp_br := Control.new()
	sp_br.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ptz_grid.add_child(sp_br)

	# Zoom Section
	_lbl_zoom_hdr = Label.new()
	_lbl_zoom_hdr.text = "PHÓNG ĐẠI QUANG HỌC"
	_lbl_zoom_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_zoom_hdr.add_theme_font_size_override("font_size", 10)
	_lbl_zoom_hdr.add_theme_color_override("font_color", Color(0.56, 0.88, 1.0))
	_rail_vbox.add_child(_lbl_zoom_hdr)

	var zoom_hb := HBoxContainer.new()
	zoom_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zoom_hb.add_theme_constant_override("separation", 4)
	_rail_vbox.add_child(zoom_hb)

	_zoom_btns.clear()
	for zi: int in range(ZOOM_LEVELS.size()):
		var zv: float = ZOOM_LEVELS[zi]
		var zb := _make_btn("x%d" % int(round(zv)), _style_btn, Color(0.94, 0.98, 1.0))
		zb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zb.pressed.connect(_on_zoom_selected.bind(zv))
		zoom_hb.add_child(zb)
		_zoom_btns.append(zb)

	# Color / NVG Mode Section
	_lbl_mode_hdr = Label.new()
	_lbl_mode_hdr.text = "CHẾ ĐỘ MÀU"
	_lbl_mode_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_mode_hdr.add_theme_font_size_override("font_size", 10)
	_lbl_mode_hdr.add_theme_color_override("font_color", Color(0.56, 0.88, 1.0))
	_rail_vbox.add_child(_lbl_mode_hdr)

	_mode_row = HBoxContainer.new()
	_mode_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_row.add_theme_constant_override("separation", 4)
	_rail_vbox.add_child(_mode_row)

	_btn_mode_color = _make_btn("Màu Thực", _style_btn_active, Color(0.96, 0.99, 1.0))
	_btn_mode_color.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_color.size_flags_stretch_ratio = 1.0
	_btn_mode_color.pressed.connect(_set_nvg_mode.bind(false))
	_mode_row.add_child(_btn_mode_color)

	_btn_mode_nvg = _make_btn("Hồng Ngoại NVG", _style_btn, Color(0.74, 1.0, 0.78))
	_btn_mode_nvg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_mode_nvg.size_flags_stretch_ratio = 1.48
	_btn_mode_nvg.pressed.connect(_set_nvg_mode.bind(true))
	_mode_row.add_child(_btn_mode_nvg)

	# Allow vertical touch-drag scrolling through rail buttons on ultra-short viewports (812x375)
	for rail_btn: Button in [_btn_ptz_up, _btn_ptz_left, _btn_ptz_reset, _btn_ptz_right, _btn_ptz_down, _btn_mode_color, _btn_mode_nvg]:
		if rail_btn != null:
			rail_btn.mouse_filter = Control.MOUSE_FILTER_PASS
	for zb_p: Button in _zoom_btns:
		if zb_p != null:
			zb_p.mouse_filter = Control.MOUSE_FILTER_PASS

	# ------------------------------------------------------------------
	# 3. BOTTOM 8-CHANNEL SWITCHER STRIP (CAM-01..08)
	# ------------------------------------------------------------------
	_channel_panel = PanelContainer.new()
	_channel_panel.name = "CCTVChannelStrip"
	_channel_panel.add_theme_stylebox_override("panel", _style_bar)
	_main_vbox.add_child(_channel_panel)

	_channel_row = HBoxContainer.new()
	_channel_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_channel_row.add_theme_constant_override("separation", 4)
	_channel_panel.add_child(_channel_row)

	_channel_btns.clear()
	for ci: int in range(8):
		var cb := _make_btn("CAM-0%d" % (ci + 1), _style_btn, Color(0.90, 0.97, 1.0))
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.custom_minimum_size = Vector2(0.0, 44.0)
		cb.pressed.connect(_on_channel_btn_pressed.bind(ci))
		_channel_row.add_child(cb)
		_channel_btns.append(cb)


func open_cctv(hq_room: Node) -> void:
	if hq_room == null or not is_instance_valid(hq_room):
		return
	_hq_room = hq_room
	_channels.clear()
	if _hq_room.has_method("get_cctv_channels"):
		var raw: Variant = _hq_room.call("get_cctv_channels")
		if raw is Array:
			for entry in (raw as Array):
				if entry is Dictionary:
					_channels.append(entry as Dictionary)

	if _hq_room.has_method("get_active_cctv_index"):
		_active_idx = clampi(int(_hq_room.call("get_active_cctv_index")), 0, maxi(0, _channels.size() - 1))
	else:
		_active_idx = 0

	_yaw_deg = 0.0
	_pitch_deg = 0.0
	_zoom_mult = 1.0
	_clear_ptz_hold()

	if _hq_room.has_method("set_cctv_fullscreen_active"):
		_hq_room.call("set_cctv_fullscreen_active", true)
	if _hq_room.has_method("set_cctv_ptz"):
		_hq_room.call("set_cctv_ptz", _yaw_deg, _pitch_deg, _zoom_mult)
	if _hq_room.has_method("get_cctv_hero_texture") and _video_rect != null:
		_video_rect.texture = _hq_room.call("get_cctv_hero_texture") as Texture2D

	var tree := get_tree()
	if tree != null:
		var hud := tree.get_first_node_in_group("exploration_hud")
		if hud != null and is_instance_valid(hud):
			if hud.has_method("register_sibling_hud"):
				hud.call("register_sibling_hud", self)
			if hud.has_method("close_npc_dialogue"):
				hud.call("close_npc_dialogue")
			if hud.has_method("close_pet_dog_menu"):
				hud.call("close_pet_dog_menu")
			if hud.has_method("close_modal"):
				hud.call("close_modal")

	if GameState != null:
		GameState.push_modal("hq_cctv")

	is_open = true
	visible = true
	_rec_blink_t = 0.0
	_rec_blink_on = true
	_last_sec_stamp = -1
	_last_day_stamp = -1
	_last_weather_stamp = ""

	_sync_channel_buttons()
	_sync_zoom_buttons()
	_apply_nvg_visuals()
	_sync_header_and_osd()
	_refresh_telemetry_label(true)
	_apply_layout()
	set_process(true)
	set_process_input(true)
	set_process_unhandled_key_input(true)

	if AudioManager != null and AudioManager.has_method("play_cctv_switch"):
		AudioManager.call("play_cctv_switch")


func close_cctv() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	_clear_ptz_hold()
	set_process(false)
	set_process_input(false)
	set_process_unhandled_key_input(false)
	_restore_room_and_modal_state()
	cctv_closed.emit()


func _restore_room_and_modal_state() -> void:
	if _hq_room != null and is_instance_valid(_hq_room) and _hq_room.has_method("set_cctv_fullscreen_active"):
		_hq_room.call("set_cctv_fullscreen_active", false)
	if _video_rect != null and is_instance_valid(_video_rect):
		_video_rect.texture = null
	_hq_room = null

	if GameState != null:
		GameState.pop_modal("hq_cctv")


func _process(delta: float) -> void:
	if not is_open:
		return
	if _hq_room == null or not is_instance_valid(_hq_room):
		close_cctv()
		return

	# Blinking REC square (zero allocations)
	_rec_blink_t += delta
	if _rec_blink_t >= 0.55:
		_rec_blink_t = 0.0
		_rec_blink_on = not _rec_blink_on
		if _rec_dot != null:
			_rec_dot.color = Color(1.0, 0.22, 0.20, 1.0 if _rec_blink_on else 0.25)

	# Smooth hold-to-pan PTZ (defensively clear if button no longer pressed to prevent hold latch!)
	if _ptz_hold_yaw != 0.0 or _ptz_hold_pitch != 0.0:
		if _active_ptz_btn == null or not is_instance_valid(_active_ptz_btn) or not _active_ptz_btn.button_pressed:
			_clear_ptz_hold()
		else:
			_ptz_hold_timer += delta
			if _ptz_hold_timer >= PTZ_HOLD_DELAY_SEC:
				var next_yaw := clampf(_yaw_deg + _ptz_hold_yaw * PTZ_HOLD_YAW_SPEED * delta, YAW_MIN_DEG, YAW_MAX_DEG)
				var next_pitch := clampf(_pitch_deg + _ptz_hold_pitch * PTZ_HOLD_PITCH_SPEED * delta, PITCH_MIN_DEG, PITCH_MAX_DEG)
				if not is_equal_approx(next_yaw, _yaw_deg) or not is_equal_approx(next_pitch, _pitch_deg):
					_yaw_deg = next_yaw
					_pitch_deg = next_pitch
					_push_ptz_to_room()
					_sync_header_and_osd()

	# 2 Hz telemetry clock refresh
	_telemetry_accum += delta
	if _telemetry_accum >= 0.50:
		_telemetry_accum = 0.0
		_refresh_telemetry_label(false)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if _ptz_hold_yaw != 0.0 or _ptz_hold_pitch != 0.0:
		if event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed:
			_clear_ptz_hold()
		elif event is InputEventMouseButton and not (event as InputEventMouseButton).pressed:
			_clear_ptz_hold()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_open:
		return
	if not (event is InputEventKey):
		return
	var kev := event as InputEventKey
	if not kev.pressed or kev.echo:
		return
	if kev.keycode == KEY_ESCAPE:
		close_cctv()
		get_viewport().set_input_as_handled()
		return
	match kev.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
			_on_channel_btn_pressed(int(kev.keycode - KEY_1))
			get_viewport().set_input_as_handled()
		KEY_LEFT, KEY_A:
			_nudge_ptz(-PTZ_TAP_YAW_DEG, 0.0)
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_D:
			_nudge_ptz(PTZ_TAP_YAW_DEG, 0.0)
			get_viewport().set_input_as_handled()
		KEY_UP, KEY_W:
			_nudge_ptz(0.0, PTZ_TAP_PITCH_DEG)
			get_viewport().set_input_as_handled()
		KEY_DOWN, KEY_S:
			_nudge_ptz(0.0, -PTZ_TAP_PITCH_DEG)
			get_viewport().set_input_as_handled()
		KEY_R:
			_on_ptz_reset_pressed()
			get_viewport().set_input_as_handled()
		KEY_N:
			_set_nvg_mode(not _nvg_enabled)
			get_viewport().set_input_as_handled()
		KEY_Z:
			var next_z := 2.0 if is_equal_approx(_zoom_mult, 1.0) else (4.0 if is_equal_approx(_zoom_mult, 2.0) else 1.0)
			_on_zoom_selected(next_z)
			get_viewport().set_input_as_handled()


func _on_channel_btn_pressed(idx: int) -> void:
	if not is_open:
		return
	var max_idx := maxi(0, (_channels.size() if not _channels.is_empty() else 8) - 1)
	var clamped := clampi(idx, 0, max_idx)
	var changed := (clamped != _active_idx)
	_active_idx = clamped
	_yaw_deg = 0.0
	_pitch_deg = 0.0
	_zoom_mult = 1.0
	_clear_ptz_hold()

	var room_played_audio := false
	if _hq_room != null and is_instance_valid(_hq_room):
		if _hq_room.has_method("select_cctv_channel"):
			_hq_room.call("select_cctv_channel", _active_idx)
			room_played_audio = changed
		if _hq_room.has_method("get_cctv_hero_texture") and _video_rect != null:
			_video_rect.texture = _hq_room.call("get_cctv_hero_texture") as Texture2D

	if not room_played_audio and AudioManager != null and AudioManager.has_method("play_cctv_switch"):
		AudioManager.call("play_cctv_switch")

	_sync_channel_buttons()
	_sync_zoom_buttons()
	_sync_header_and_osd()


func _on_ptz_dir_down(yaw_dir: float, pitch_dir: float, btn: Button = null) -> void:
	_active_ptz_btn = btn
	_ptz_hold_yaw = yaw_dir
	_ptz_hold_pitch = pitch_dir
	_ptz_hold_timer = 0.0
	_nudge_ptz(yaw_dir * PTZ_TAP_YAW_DEG, pitch_dir * PTZ_TAP_PITCH_DEG)


func _clear_ptz_hold() -> void:
	_active_ptz_btn = null
	_ptz_hold_yaw = 0.0
	_ptz_hold_pitch = 0.0
	_ptz_hold_timer = 0.0


func _nudge_ptz(dyaw: float, dpitch: float) -> void:
	_yaw_deg = clampf(_yaw_deg + dyaw, YAW_MIN_DEG, YAW_MAX_DEG)
	_pitch_deg = clampf(_pitch_deg + dpitch, PITCH_MIN_DEG, PITCH_MAX_DEG)
	_push_ptz_to_room()
	_sync_header_and_osd()


func _on_ptz_reset_pressed() -> void:
	_clear_ptz_hold()
	_yaw_deg = 0.0
	_pitch_deg = 0.0
	_zoom_mult = 1.0
	_push_ptz_to_room()
	_sync_zoom_buttons()
	_sync_header_and_osd()
	if AudioManager != null and AudioManager.has_method("play_cctv_switch"):
		AudioManager.call("play_cctv_switch")


func _on_zoom_selected(z_mult: float) -> void:
	_zoom_mult = clampf(z_mult, 1.0, 4.0)
	_push_ptz_to_room()
	_sync_zoom_buttons()
	_sync_header_and_osd()
	if AudioManager != null and AudioManager.has_method("play_cctv_switch"):
		AudioManager.call("play_cctv_switch")


func _set_nvg_mode(enable_nvg: bool) -> void:
	if _nvg_enabled == enable_nvg:
		return
	_nvg_enabled = enable_nvg
	_apply_nvg_visuals()
	_sync_header_and_osd()
	if AudioManager != null and AudioManager.has_method("play_cctv_switch"):
		AudioManager.call("play_cctv_switch")


func _push_ptz_to_room() -> void:
	if _hq_room != null and is_instance_valid(_hq_room) and _hq_room.has_method("set_cctv_ptz"):
		_hq_room.call("set_cctv_ptz", _yaw_deg, _pitch_deg, _zoom_mult)


func _apply_nvg_visuals() -> void:
	if _video_rect != null:
		_video_rect.modulate = Color(0.18, 1.0, 0.32, 1.0) if _nvg_enabled else Color.WHITE
	if _nvg_tint_rect != null:
		_nvg_tint_rect.visible = _nvg_enabled
	if _monitor_panel != null:
		_monitor_panel.add_theme_stylebox_override("panel", _style_monitor_nvg if _nvg_enabled else _style_monitor)
	if _reticle_canvas != null:
		_reticle_canvas.nvg_enabled = _nvg_enabled
		_reticle_canvas.queue_redraw()
	if _lbl_osd != null:
		_lbl_osd.add_theme_color_override("font_color", Color(0.46, 1.0, 0.56) if _nvg_enabled else Color(0.76, 0.96, 1.0))
	if _btn_mode_color != null:
		var st_c := _style_btn_active if not _nvg_enabled else _style_btn
		_btn_mode_color.add_theme_stylebox_override("normal", st_c)
		_btn_mode_color.add_theme_stylebox_override("hover", st_c)
		_btn_mode_color.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72) if not _nvg_enabled else Color(0.82, 0.92, 0.98))
	if _btn_mode_nvg != null:
		var st_n := _style_btn_nvg_active if _nvg_enabled else _style_btn
		_btn_mode_nvg.add_theme_stylebox_override("normal", st_n)
		_btn_mode_nvg.add_theme_stylebox_override("hover", st_n)
		_btn_mode_nvg.add_theme_color_override("font_color", Color(0.56, 1.0, 0.64) if _nvg_enabled else Color(0.74, 0.94, 0.80))


func _sync_channel_buttons() -> void:
	for i: int in range(_channel_btns.size()):
		var b := _channel_btns[i]
		if b == null:
			continue
		var cam_id := "CAM-0%d" % (i + 1)
		var cam_name := ""
		if i < _channels.size():
			cam_id = str(_channels[i].get("id", cam_id))
			cam_name = str(_channels[i].get("name", ""))
		b.text = cam_id
		b.tooltip_text = "%s - %s" % [cam_id, cam_name] if not cam_name.is_empty() else cam_id
		var active := (i == _active_idx)
		var st := _style_btn_active if active else _style_btn
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56) if active else Color(0.84, 0.94, 1.0))


func _sync_zoom_buttons() -> void:
	for i: int in range(_zoom_btns.size()):
		var b := _zoom_btns[i]
		if b == null:
			continue
		var active := is_equal_approx(_zoom_mult, ZOOM_LEVELS[i])
		var st := _style_btn_active if active else _style_btn
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56) if active else Color(0.86, 0.95, 1.0))


func _sync_header_and_osd() -> void:
	var cam_id := "CAM-0%d" % (_active_idx + 1)
	var cam_name := "Khu Vực Đảo Trường Sa"
	if _active_idx >= 0 and _active_idx < _channels.size():
		cam_id = str(_channels[_active_idx].get("id", cam_id))
		cam_name = str(_channels[_active_idx].get("name", cam_name))
	if _lbl_cam_title != null:
		_lbl_cam_title.text = "[REC TRỰC TIẾP] %s - %s" % [cam_id, cam_name]
	if _lbl_osd != null:
		var mode_txt := "HỒNG NGOẠI NVG" if _nvg_enabled else "MÀU THỰC"
		_lbl_osd.text = "PTZ YAW %+d | PITCH %+d | ZOOM x%d | %s" % [
			roundi(_yaw_deg),
			roundi(_pitch_deg),
			int(round(_zoom_mult)),
			mode_txt,
		]


func _refresh_telemetry_label(force: bool) -> void:
	if _lbl_telemetry == null:
		return
	var day_num: int = GameState.day_count if GameState != null else 1
	var tod: float = GameState.time_of_day if GameState != null else 6.75
	var total_sec: int = int(floor(fposmod(tod, 24.0) * 3600.0))
	var weather_vi: String = "Biển êm"
	if GameState != null and GameState.has_method("get_weather_label_vi"):
		weather_vi = str(GameState.call("get_weather_label_vi"))
	if not force and total_sec == _last_sec_stamp and day_num == _last_day_stamp and weather_vi == _last_weather_stamp:
		return
	_last_sec_stamp = total_sec
	_last_day_stamp = day_num
	_last_weather_stamp = weather_vi
	var hh: int = (total_sec / 3600) % 24
	var mm: int = (total_sec / 60) % 60
	var ss: int = total_sec % 60
	var wk_short: String = "T2"
	var date_full: String = "04/05/2026"
	if GameState != null and GameState.has_method("get_calendar_date"):
		var cal_v: Variant = GameState.call("get_calendar_date", day_num)
		if cal_v is Dictionary:
			var cal: Dictionary = cal_v as Dictionary
			wk_short = str(cal.get("weekday_short", wk_short))
			date_full = str(cal.get("date_full", date_full))
	_lbl_telemetry.text = "%s %s - %02d:%02d:%02d - %s" % [wk_short, date_full, hh, mm, ss, weather_vi]


func _apply_layout() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_sz := vp.get_visible_rect().size
	if vp_sz.x <= 0.0 or vp_sz.y <= 0.0:
		return
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, 8.0)
	var safe_w := maxf(320.0, vp_sz.x - _safe_root.offset_left + _safe_root.offset_right)
	var safe_h := maxf(240.0, vp_sz.y - _safe_root.offset_top + _safe_root.offset_bottom)

	var compact_h := safe_h < 420.0
	var ultra_h := safe_h < 330.0
	var narrow_w := safe_w < 740.0

	if _style_bar != null:
		var bar_v := 3.0 if ultra_h else 5.0
		var bar_h := 6.0 if narrow_w else 10.0
		_style_bar.content_margin_left = bar_h
		_style_bar.content_margin_right = bar_h
		_style_bar.content_margin_top = bar_v
		_style_bar.content_margin_bottom = bar_v
	var btn_pad_h := 4.0 if narrow_w else 8.0
	for sb in [_style_btn, _style_btn_active, _style_btn_nvg_active, _style_btn_danger, _style_btn_pressed]:
		if sb != null:
			sb.content_margin_left = btn_pad_h
			sb.content_margin_right = btn_pad_h

	if _main_vbox != null:
		_main_vbox.add_theme_constant_override("separation", 3 if ultra_h else (4 if compact_h else 6))
	if _lbl_cam_title != null:
		_lbl_cam_title.add_theme_font_size_override("font_size", 12 if narrow_w else 14)
	if _lbl_telemetry != null:
		_lbl_telemetry.add_theme_font_size_override("font_size", 11 if narrow_w else 12)
	if _btn_close != null:
		_btn_close.custom_minimum_size = Vector2(96.0 if narrow_w else 114.0, 36.0 if ultra_h else (38.0 if compact_h else 44.0))
		_btn_close.add_theme_font_size_override("font_size", 11 if narrow_w else 12)

	var rail_w := 208.0 if narrow_w else 232.0
	if _rail_panel != null:
		_rail_panel.custom_minimum_size = Vector2(rail_w, 0.0)
	if _rail_vbox != null:
		_rail_vbox.add_theme_constant_override("separation", 2 if ultra_h else (4 if compact_h else 6))
	if _ptz_grid != null:
		_ptz_grid.add_theme_constant_override("v_separation", 2 if ultra_h else (3 if compact_h else 4))

	var ptz_h := 36.0 if ultra_h else (38.0 if compact_h else 42.0)
	var aux_h := 36.0 if ultra_h else (38.0 if compact_h else 40.0)
	var btn_fs := 10 if ultra_h else (11 if compact_h or narrow_w else 12)
	var hdr_fs := 9 if ultra_h else (10 if compact_h else 11)
	for hdr in [_lbl_ptz_hdr, _lbl_zoom_hdr, _lbl_mode_hdr]:
		if hdr != null:
			hdr.add_theme_font_size_override("font_size", hdr_fs)
	for pb in [_btn_ptz_up, _btn_ptz_down, _btn_ptz_left, _btn_ptz_right, _btn_ptz_reset]:
		if pb != null:
			pb.custom_minimum_size = Vector2(0.0, ptz_h)
			pb.add_theme_font_size_override("font_size", btn_fs)
	for zb in _zoom_btns:
		if zb != null:
			zb.custom_minimum_size = Vector2(0.0, aux_h)
			zb.add_theme_font_size_override("font_size", btn_fs)
	if _btn_mode_nvg != null:
		_btn_mode_nvg.text = "NVG" if narrow_w else "Hồng Ngoại NVG"
		_btn_mode_nvg.size_flags_stretch_ratio = 1.0 if narrow_w else 1.48
	for mb in [_btn_mode_color, _btn_mode_nvg]:
		if mb != null:
			mb.custom_minimum_size = Vector2(0.0, aux_h)
			mb.add_theme_font_size_override("font_size", 10 if (narrow_w or ultra_h) else 11)

	var ch_h := 36.0 if ultra_h else (38.0 if compact_h else 46.0)
	var ch_fs := 10 if ultra_h else (11 if narrow_w else 12)
	for cb: Button in _channel_btns:
		if cb != null:
			cb.custom_minimum_size = Vector2(0.0, ch_h)
			cb.add_theme_font_size_override("font_size", ch_fs)

	if _lbl_osd != null:
		_lbl_osd.clip_text = true
		_lbl_osd.add_theme_font_size_override("font_size", 10 if narrow_w else 11)
	if _osd_badge != null:
		var osd_w := clampf(safe_w - rail_w - 36.0, 180.0, 340.0)
		_osd_badge.offset_right = 10.0 + osd_w
	if _reticle_canvas != null and is_open:
		_reticle_canvas.queue_redraw()
