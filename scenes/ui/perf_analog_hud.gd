extends CanvasLayer
class_name PerfAnalogHUD

## Real-Time Naval Instrument Analog Performance Dashboard (`PerfAnalogHUD`)
## Displays 4 live smooth-needle analog dials (FPS, Frame Time ms, Draw Calls, Tex+Buf VRAM),
## a 90-sample live FPS oscilloscope waveform, and detailed engine telemetry (Tris, RAM, Objects, Physics, GPU).
## - Ultra-low Draw Call design (~4-6 DC total!): bakes all static dial plates, color-zone arcs, 36 tick marks
##   and oscilloscope grid ONCE onto a 2x supersampled ImageTexture (1 DC), then draws batched needles + waveform
##   + single-atlas text so opening the dashboard NEVER inflates the live Draw Call meter!
## - Auto-enabled when running ChayThuGame.bat (--iphone-test / --perf-panel).
## - Toggleable anytime via [F3] or Tablet Settings; draggable & collapsible with 1 click/tap.
## - Zero CPU/GPU/VRAM overhead when hidden (normal iOS production builds default OFF).

const PANEL_W: float = 440.0
const CANVAS_W: float = 424.0
const HEADER_H: float = 40.0
const GAUGE_CANVAS_H: float = 212.0
const HISTORY_LEN: int = 90

const DIAL_R: float = 44.0
const DIAL_Y: float = 48.0
const GRAPH_RECT := Rect2(4.0, 118.0, 416.0, 44.0)

var _root_panel: PanelContainer = null
var _header_bar: Control = null
var _lbl_header: Label = null
var _btn_collapse: Button = null
var _btn_close: Button = null
var _gauge_canvas: Control = null
var _compact_lbl: Label = null

var _bg_plate_tex: ImageTexture = null

var _collapsed: bool = false
var _dragging: bool = false
var _drag_touch_idx: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _user_moved: bool = false

# Live telemetry metrics
var _fps_live: float = 60.0
var _fps_low1: float = 60.0
var _fps_avg: float = 60.0
var _frame_ms: float = 16.67
var _cpu_ms: float = 0.0
var _phy_ms: float = 0.0
var _draw_calls: int = 0
var _primitives_k: float = 0.0
var _tex_mb: float = 0.0
var _buf_mb: float = 0.0
var _vram_texbuf_mb: float = 0.0
var _vram_total_mb: float = 0.0
var _ram_mb: float = 0.0
var _obj_count: int = 0
var _phy_bodies: int = 0
var _gpu_short: String = "GPU"

# Smoothly damped analog needle values (0..1 normalized dial progress)
var _needle_fps: float = 1.0
var _needle_ms: float = 0.5
var _needle_dc: float = 0.4
var _needle_vram: float = 0.5

# Rolling 90-frame history for live FPS sparkline & 1% low calculation
var _fps_hist: PackedFloat32Array = PackedFloat32Array()
var _ms_hist: PackedFloat32Array = PackedFloat32Array()
var _hist_idx: int = 0
var _hist_filled: int = 0
var _warmup_frames: int = 0
var _sample_accum: float = 0.0
var _redraw_accum: float = 0.0

var _style_panel: StyleBoxFlat = null
var _style_btn: StyleBoxFlat = null
var _style_btn_hi: StyleBoxFlat = null


func _ready() -> void:
	layer = 25
	add_to_group("perf_analog_hud")
	_fps_hist.resize(HISTORY_LEN)
	_ms_hist.resize(HISTORY_LEN)
	for i in range(HISTORY_LEN):
		_fps_hist[i] = 60.0
		_ms_hist[i] = 16.67

	_gpu_short = _shorten_gpu_name(RenderingServer.get_video_adapter_name())

	_init_styles()
	_build_ui()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_clamp_to_viewport):
		vp.size_changed.connect(_clamp_to_viewport)
	if not GameState.settings_changed.is_connected(_sync_visibility):
		GameState.settings_changed.connect(_sync_visibility)
	_sync_visibility()
	_reset_default_position()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_clamp_to_viewport):
		vp.size_changed.disconnect(_clamp_to_viewport)
	if GameState != null and GameState.settings_changed.is_connected(_sync_visibility):
		GameState.settings_changed.disconnect(_sync_visibility)
	_bg_plate_tex = null


func is_point_inside_panel(screen_pos: Vector2) -> bool:
	if not visible or _root_panel == null or not is_instance_valid(_root_panel):
		return false
	return _root_panel.is_visible_in_tree() and _root_panel.get_global_rect().has_point(screen_pos)


func _is_blocked_by_overlay() -> bool:
	return GameState != null and (
		GameState.title_screen_open
		or GameState.tablet_open
		or GameState.modal_open
		or GameState.cinematic_playing
		or GameState.aircraft_observer_open
	)


func _shorten_gpu_name(raw: String) -> String:
	var s := raw.strip_edges()
	if s.is_empty():
		return "Mobile GPU"
	s = s.replace("NVIDIA ", "").replace("GeForce ", "").replace("AMD Radeon ", "RX ")
	if s.length() > 18:
		s = s.substr(0, 17) + "…"
	return s


func _init_styles() -> void:
	_style_panel = StyleBoxFlat.new()
	_style_panel.bg_color = Color(0.02, 0.07, 0.13, 0.86)
	_style_panel.border_width_left = 1
	_style_panel.border_width_top = 1
	_style_panel.border_width_right = 1
	_style_panel.border_width_bottom = 1
	_style_panel.border_color = Color(0.28, 0.84, 0.96, 0.72)
	_style_panel.corner_radius_top_left = 12
	_style_panel.corner_radius_top_right = 12
	_style_panel.corner_radius_bottom_right = 12
	_style_panel.corner_radius_bottom_left = 12
	_style_panel.content_margin_left = 8.0
	_style_panel.content_margin_top = 5.0
	_style_panel.content_margin_right = 8.0
	_style_panel.content_margin_bottom = 6.0

	_style_btn = StyleBoxFlat.new()
	_style_btn.bg_color = Color(0.06, 0.16, 0.28, 0.90)
	_style_btn.border_width_left = 1
	_style_btn.border_width_top = 1
	_style_btn.border_width_right = 1
	_style_btn.border_width_bottom = 1
	_style_btn.border_color = Color(0.36, 0.86, 0.98, 0.62)
	_style_btn.corner_radius_top_left = 6
	_style_btn.corner_radius_top_right = 6
	_style_btn.corner_radius_bottom_right = 6
	_style_btn.corner_radius_bottom_left = 6
	_style_btn.content_margin_left = 6.0
	_style_btn.content_margin_right = 6.0

	_style_btn_hi = _style_btn.duplicate() as StyleBoxFlat
	_style_btn_hi.bg_color = Color(0.14, 0.36, 0.52, 0.95)


func _build_ui() -> void:
	_root_panel = PanelContainer.new()
	_root_panel.name = "PerfAnalogPanel"
	_root_panel.custom_minimum_size = Vector2(PANEL_W, 0.0)
	_root_panel.add_theme_stylebox_override("panel", _style_panel)
	_root_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_panel.add_child(vbox)

	# Draggable Header Bar
	_header_bar = HBoxContainer.new()
	_header_bar.name = "HeaderDragBar"
	_header_bar.custom_minimum_size = Vector2(CANVAS_W, HEADER_H - 4.0)
	_header_bar.add_theme_constant_override("separation", 6)
	_header_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_header_bar.mouse_default_cursor_shape = Control.CURSOR_MOVE
	_header_bar.gui_input.connect(_on_header_gui_input)
	vbox.add_child(_header_bar)

	_lbl_header = Label.new()
	_lbl_header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_header.add_theme_font_size_override("font_size", 12)
	_lbl_header.add_theme_color_override("font_color", Color(0.62, 0.94, 1.0))
	_lbl_header.text = "HIỆU SUẤT ANALOG · [F3] (Kéo di chuyển)"
	_lbl_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_bar.add_child(_lbl_header)

	_btn_collapse = _make_small_btn("—", "Thu gọn / Mở rộng đồng hồ Analog")
	_btn_collapse.pressed.connect(_toggle_collapse)
	_header_bar.add_child(_btn_collapse)

	_btn_close = _make_small_btn("×", "Ẩn bảng hiệu suất (Bấm F3 để hiện lại)")
	_btn_close.pressed.connect(func() -> void:
		GameState.apply_show_perf_analog_hud(false)
	)
	_header_bar.add_child(_btn_close)

	# Compact single-line summary (shown only when collapsed)
	_compact_lbl = Label.new()
	_compact_lbl.visible = false
	_compact_lbl.add_theme_font_size_override("font_size", 12)
	_compact_lbl.add_theme_color_override("font_color", Color(0.90, 0.98, 0.94))
	_compact_lbl.text = "60 FPS · 16.7ms · 0 DC · 0 MB"
	_compact_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_compact_lbl)

	# Full 4-Dial Analog Cluster + Live FPS Oscilloscope Canvas
	_gauge_canvas = Control.new()
	_gauge_canvas.name = "AnalogGaugeCanvas"
	_gauge_canvas.custom_minimum_size = Vector2(CANVAS_W, GAUGE_CANVAS_H)
	_gauge_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge_canvas.draw.connect(_draw_analog_dashboard)
	vbox.add_child(_gauge_canvas)


func _make_small_btn(lbl: String, tip: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = lbl
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(38.0, 36.0)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	b.add_theme_stylebox_override("normal", _style_btn)
	b.add_theme_stylebox_override("hover", _style_btn_hi)
	b.add_theme_stylebox_override("pressed", _style_btn_hi)
	return b


func _toggle_collapse() -> void:
	_collapsed = not _collapsed
	if _gauge_canvas != null:
		_gauge_canvas.visible = not _collapsed
	if _compact_lbl != null:
		_compact_lbl.visible = _collapsed
	if _btn_collapse != null:
		_btn_collapse.text = "+" if _collapsed else "—"
	if _root_panel != null:
		_root_panel.reset_size()
	_clamp_to_viewport()


func _sync_visibility() -> void:
	var want := GameState.show_perf_analog_hud
	visible = want
	set_process(want)
	_clamp_to_viewport()
	if want:
		if _bg_plate_tex == null and DisplayServer.get_name() != "headless":
			_bake_static_dial_plate()
		if _gauge_canvas != null:
			_sample_engine_metrics()
			_gauge_canvas.queue_redraw()


func _get_safe_insets() -> Vector4:
	var vp := get_viewport()
	var il := 6.0
	var it := 6.0
	var ir := 6.0
	var ib := 6.0
	if vp == null:
		return Vector4(il, it, ir, ib)
	var vp_size := vp.get_visible_rect().size
	if OS.has_feature("mobile") and vp_size.x > 0.0 and vp_size.y > 0.0:
		var ss := Vector2(DisplayServer.screen_get_size())
		var safe := DisplayServer.get_display_safe_area()
		if ss.x > 0.0 and ss.y > 0.0 and safe.size.x > 0 and safe.size.y > 0:
			var sx := vp_size.x / ss.x
			var sy := vp_size.y / ss.y
			il += clampf(float(safe.position.x) * sx, 0.0, vp_size.x * 0.22)
			it += clampf(float(safe.position.y) * sy, 0.0, vp_size.y * 0.22)
			ir += clampf((ss.x - float(safe.end.x)) * sx, 0.0, vp_size.x * 0.22)
			ib += clampf((ss.y - float(safe.end.y)) * sy, 0.0, vp_size.y * 0.22)
	return Vector4(il, it, ir, ib)


func _reset_default_position() -> void:
	if _root_panel == null or _user_moved:
		return
	var vp := get_viewport().get_visible_rect().size
	var ins := _get_safe_insets()
	# Default position clear of notch/safe-area, Top-Left pill, Left Sub/CSB Throttle Rail & Top-Right Minimap!
	var min_x := ins.x + 6.0
	var max_x := maxf(min_x, vp.x - ins.z - PANEL_W - 6.0)
	var px := clampf(ins.x + 126.0, min_x, max_x)
	var py := clampf(ins.y + 50.0, ins.y + 4.0, maxf(ins.y + 4.0, vp.y - ins.w - 48.0))
	_root_panel.position = Vector2(px, py)


func _clamp_to_viewport() -> void:
	if _root_panel == null:
		return
	if not _user_moved:
		_reset_default_position()
		return
	var vp := get_viewport().get_visible_rect().size
	var ins := _get_safe_insets()
	var sz := _root_panel.size
	var min_x := ins.x
	var max_x := maxf(min_x, vp.x - ins.z - maxf(sz.x, PANEL_W))
	var min_y := ins.y
	var max_y := maxf(min_y, vp.y - ins.w - maxf(sz.y, 44.0))
	_root_panel.position.x = clampf(_root_panel.position.x, min_x, max_x)
	_root_panel.position.y = clampf(_root_panel.position.y, min_y, max_y)


func _is_point_on_header_buttons(pos: Vector2) -> bool:
	if _btn_collapse != null and _btn_collapse.is_visible_in_tree() and _btn_collapse.get_global_rect().has_point(pos):
		return true
	if _btn_close != null and _btn_close.is_visible_in_tree() and _btn_close.get_global_rect().has_point(pos):
		return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or _root_panel == null or _header_bar == null:
		return
	if _is_blocked_by_overlay():
		_drag_touch_idx = -1
		_dragging = false
		return
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if st.pressed:
			if _drag_touch_idx == -1 and _header_bar.is_visible_in_tree() and _header_bar.get_global_rect().has_point(st.position) and not _is_point_on_header_buttons(st.position):
				_drag_touch_idx = st.index
				_dragging = true
				_user_moved = true
				_drag_offset = st.position - _root_panel.position
				get_viewport().set_input_as_handled()
		elif st.index == _drag_touch_idx:
			_drag_touch_idx = -1
			_dragging = false
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		if sd.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if sd.index == _drag_touch_idx:
			_root_panel.position = sd.position - _drag_offset
			_clamp_to_viewport()
			get_viewport().set_input_as_handled()


func _on_header_gui_input(event: InputEvent) -> void:
	if _is_blocked_by_overlay():
		_drag_touch_idx = -1
		_dragging = false
		return
	if _drag_touch_idx != -1:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_user_moved = true
				_drag_offset = get_viewport().get_mouse_position() - _root_panel.position
			else:
				_dragging = false
			_header_bar.accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_dragging = false
		else:
			_root_panel.position = get_viewport().get_mouse_position() - _drag_offset
			_clamp_to_viewport()
		_header_bar.accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_F3:
			GameState.apply_show_perf_analog_hud(not GameState.show_perf_analog_hud)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# Skip initial scene-instantiation spike frames so startup boot load never corrupts live FPS / 1% Low!
	_warmup_frames += 1
	if _warmup_frames <= 3 and delta > 0.12:
		return

	var dt := clampf(delta, 0.001, 0.25)
	var cur_ms := dt * 1000.0
	var inst_fps := clampf(1.0 / dt, 0.0, 240.0)

	_ms_hist[_hist_idx] = cur_ms
	_fps_hist[_hist_idx] = inst_fps
	_hist_idx = (_hist_idx + 1) % HISTORY_LEN
	_hist_filled = mini(_hist_filled + 1, HISTORY_LEN)

	_frame_ms = lerpf(_frame_ms, cur_ms, clampf(dt * 10.0, 0.08, 0.45))
	var eng_fps := float(Engine.get_frames_per_second())
	var smooth_fps := clampf(1000.0 / maxf(_frame_ms, 0.5), 0.0, 240.0)
	_fps_live = eng_fps if (eng_fps >= 5.0 and _hist_filled >= 30) else smooth_fps

	_sample_accum += dt
	if _sample_accum >= 0.16:
		_sample_accum = 0.0
		_sample_engine_metrics()

	var fps_scale := 120.0 if _fps_live > 66.0 else 60.0
	var t_fps := clampf(_fps_live / fps_scale, 0.0, 1.0)
	var t_ms := clampf(_frame_ms / 33.33, 0.0, 1.0)
	var t_dc := clampf(float(_draw_calls) / 300.0, 0.0, 1.0)
	var t_vram := clampf(_vram_texbuf_mb / 300.0, 0.0, 1.0)

	var sw := clampf(dt * 9.0, 0.04, 0.42)
	_needle_fps = lerpf(_needle_fps, t_fps, sw)
	_needle_ms = lerpf(_needle_ms, t_ms, sw)
	_needle_dc = lerpf(_needle_dc, t_dc, sw)
	_needle_vram = lerpf(_needle_vram, t_vram, sw)

	_redraw_accum += dt
	if _redraw_accum >= 0.04:
		_redraw_accum = 0.0
		if _collapsed and _compact_lbl != null:
			_compact_lbl.text = "%.0f FPS (Low %.0f) · %.1fms · %d DC · %.0f MB" % [
				_fps_live, _fps_low1, _frame_ms, _draw_calls, _vram_texbuf_mb
			]
		elif _gauge_canvas != null and _gauge_canvas.visible:
			_gauge_canvas.queue_redraw()


func _sample_engine_metrics() -> void:
	_draw_calls = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_primitives_k = float(prims) / 1000.0
	_tex_mb = float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)) / 1048576.0
	_buf_mb = float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)) / 1048576.0
	_vram_texbuf_mb = _tex_mb + _buf_mb
	_vram_total_mb = float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)) / 1048576.0
	_ram_mb = float(OS.get_static_memory_usage()) / 1048576.0
	_cpu_ms = float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0
	_phy_ms = float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	_obj_count = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	_phy_bodies = int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))

	var count := maxi(_hist_filled, 1)
	var sum_ms := 0.0
	var max_ms := 0.0
	var second_ms := 0.0
	for i in range(count):
		var m := _ms_hist[i]
		sum_ms += m
		if m >= max_ms:
			second_ms = max_ms
			max_ms = m
		elif m > second_ms:
			second_ms = m
	var avg_ms := sum_ms / float(count)
	_fps_avg = clampf(1000.0 / maxf(avg_ms, 0.1), 0.0, 240.0)
	var low_ms := second_ms if count >= 10 and second_ms > 0.1 else maxf(max_ms, avg_ms)
	_fps_low1 = clampf(1000.0 / maxf(low_ms, 0.1), 0.0, 240.0)


# ==============================================================================
# ONE-TIME 2X SUPERSAMPLED STATIC DIAL PLATE BAKER (4 Dials + Grid = 1 DC!)
# ==============================================================================
func _bake_static_dial_plate() -> void:
	const S: int = 2
	var iw := int(CANVAS_W) * S
	var ih := int(GAUGE_CANVAS_H) * S
	var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var step_x := CANVAS_W * 0.25
	var dial_specs: Array[Dictionary] = [
		{"cx": step_x * 0.5, "low_good": false, "t_mid": 0.50, "t_hi": 0.88},
		{"cx": step_x * 1.5, "low_good": true,  "t_mid": 0.52, "t_hi": 0.76},
		{"cx": step_x * 2.5, "low_good": true,  "t_mid": 0.67, "t_hi": 0.87},
		{"cx": step_x * 3.5, "low_good": true,  "t_mid": 0.62, "t_hi": 0.80},
	]
	var col_good := Color(0.22, 0.90, 0.56, 0.92)
	var col_warn := Color(0.98, 0.76, 0.22, 0.94)
	var col_crit := Color(0.98, 0.34, 0.30, 0.94)
	var col_face := Color(0.015, 0.055, 0.11, 0.95)
	var col_rim := Color(0.28, 0.72, 0.88, 0.52)

	var a_start := deg_to_rad(150.0)
	var a_span := deg_to_rad(240.0)

	for spec in dial_specs:
		var cx: float = float(spec["cx"]) * float(S)
		var cy: float = DIAL_Y * float(S)
		var r: float = DIAL_R * float(S)
		var low_good: bool = bool(spec["low_good"])
		var t_mid: float = float(spec["t_mid"])
		var t_hi: float = float(spec["t_hi"])
		var c0 := col_good if low_good else col_crit
		var c2 := col_crit if low_good else col_good

		# Rasterize crisp anti-aliased circular dial face + metallic rim + 3-zone colored scale arc
		var x0 := maxi(0, int(floorf(cx - r - 2.0)))
		var x1 := mini(iw - 1, int(ceilf(cx + r + 2.0)))
		var y0 := maxi(0, int(floorf(cy - r - 2.0)))
		var y1 := mini(ih - 1, int(ceilf(cy + r + 2.0)))
		var arc_in := (DIAL_R - 6.8) * float(S)
		var arc_out := (DIAL_R - 3.2) * float(S)
		var rim_in := (DIAL_R - 1.5) * float(S)

		for py in range(y0, y1 + 1):
			var dy := float(py) - cy
			for px in range(x0, x1 + 1):
				var dx := float(px) - cx
				var d := sqrt(dx * dx + dy * dy)
				if d > r + 1.2:
					continue
				var edge_a := clampf(r + 0.6 - d, 0.0, 1.0)
				var col := Color(col_face.r, col_face.g, col_face.b, col_face.a * edge_a)
				# Subtle radial cockpit vignette
				var vig := clampf(1.0 - (d / r) * 0.25, 0.72, 1.0)
				col.r *= vig
				col.g *= vig
				col.b *= vig

				# Outer metallic bezel rim
				if d >= rim_in - 0.8:
					var rim_cov := clampf(minf(d - (rim_in - 0.8), (r + 0.6) - d), 0.0, 1.0)
					col = _blend_col(col, col_rim, rim_cov)

				# 240-deg color-coded scale arc
				if d >= arc_in - 0.9 and d <= arc_out + 0.9:
					var ang := atan2(dy, dx)
					if ang < a_start - 0.02:
						ang += TAU
					var frac := (ang - a_start) / a_span
					if frac >= 0.0 and frac <= 1.0:
						var ac := c0 if frac < t_mid else (col_warn if frac < t_hi else c2)
						var a_cov := clampf(minf(d - (arc_in - 0.9), (arc_out + 0.9) - d), 0.0, 1.0)
						col = _blend_col(col, ac, a_cov)

				img.set_pixel(px, py, col)

		# 9 crisp radial tick marks baked directly into dial plate
		for i in range(9):
			var frac := float(i) / 8.0
			var ang := a_start + a_span * frac
			var dir := Vector2(cos(ang), sin(ang))
			var t_in := (DIAL_R - (11.5 if (i % 2 == 0) else 9.0)) * float(S)
			var t_out := (DIAL_R - 3.2) * float(S)
			var t_col := Color(0.86, 0.96, 1.0, 0.62 if (i % 2 == 0) else 0.34)
			_img_line(img, Vector2(cx, cy) + dir * t_in, Vector2(cx, cy) + dir * t_out, 1.15 if (i % 2 == 0) else 0.85, t_col)

	# Bake oscilloscope box backdrop + border + 60/30 FPS dashed reference lines
	var gx0 := int(GRAPH_RECT.position.x) * S
	var gy0 := int(GRAPH_RECT.position.y) * S
	var gx1 := int(GRAPH_RECT.end.x) * S
	var gy1 := int(GRAPH_RECT.end.y) * S
	var g_bg := Color(0.01, 0.05, 0.10, 0.92)
	var g_bd := Color(0.22, 0.62, 0.78, 0.48)
	for py in range(gy0, gy1):
		for px in range(gx0, gx1):
			var is_border := (px <= gx0 + 1 or px >= gx1 - 2 or py <= gy0 + 1 or py >= gy1 - 2)
			img.set_pixel(px, py, g_bd if is_border else g_bg)

	# 60 FPS & 30 FPS dashed reference lines inside 0..72 FPS graph
	var y60 := gy0 + int(roundf(float(gy1 - gy0) * (1.0 - 60.0 / 72.0)))
	var y30 := gy0 + int(roundf(float(gy1 - gy0) * (1.0 - 30.0 / 72.0)))
	var c60 := Color(0.24, 0.88, 0.56, 0.38)
	var c30 := Color(0.96, 0.72, 0.24, 0.32)
	for px in range(gx0 + 4, gx1 - 4):
		if ((px / 8) % 2) == 0:
			img.set_pixel(px, y60, _blend_col(img.get_pixel(px, y60), c60, 1.0))
			img.set_pixel(px, y30, _blend_col(img.get_pixel(px, y30), c30, 1.0))

	_bg_plate_tex = ImageTexture.create_from_image(img)


static func _blend_col(dst: Color, src: Color, cov: float) -> Color:
	var a := clampf(src.a * cov, 0.0, 1.0)
	var out_a := a + dst.a * (1.0 - a)
	if out_a <= 0.0001:
		return Color(0.0, 0.0, 0.0, 0.0)
	return Color(
		(src.r * a + dst.r * dst.a * (1.0 - a)) / out_a,
		(src.g * a + dst.g * dst.a * (1.0 - a)) / out_a,
		(src.b * a + dst.b * dst.a * (1.0 - a)) / out_a,
		out_a
	)


static func _img_line(img: Image, p0: Vector2, p1: Vector2, half_w: float, col: Color) -> void:
	var ab := p1 - p0
	var len_sq := maxf(ab.length_squared(), 0.001)
	var pad := half_w + 1.2
	var ix0 := maxi(0, int(floorf(minf(p0.x, p1.x) - pad)))
	var ix1 := mini(img.get_width() - 1, int(ceilf(maxf(p0.x, p1.x) + pad)))
	var iy0 := maxi(0, int(floorf(minf(p0.y, p1.y) - pad)))
	var iy1 := mini(img.get_height() - 1, int(ceilf(maxf(p0.y, p1.y) + pad)))
	for y in range(iy0, iy1 + 1):
		for x in range(ix0, ix1 + 1):
			var p := Vector2(float(x), float(y))
			var t := clampf((p - p0).dot(ab) / len_sq, 0.0, 1.0)
			var d := (p - (p0 + ab * t)).length()
			var cov := clampf(half_w + 0.6 - d, 0.0, 1.0)
			if cov > 0.0:
				img.set_pixel(x, y, _blend_col(img.get_pixel(x, y), col, cov))


# ==============================================================================
# ULTRA-LIGHTWEIGHT PER-FRAME DRAW (~4-6 DRAW CALLS TOTAL!)
# ==============================================================================
func _draw_analog_dashboard() -> void:
	if _gauge_canvas == null:
		return
	var c := _gauge_canvas
	var w := c.size.x
	var font := ThemeDB.fallback_font
	if font == null:
		return

	var step_x := CANVAS_W * 0.25
	var c0 := Vector2(step_x * 0.5, DIAL_Y)
	var c1 := Vector2(step_x * 1.5, DIAL_Y)
	var c2 := Vector2(step_x * 2.5, DIAL_Y)
	var c3 := Vector2(step_x * 3.5, DIAL_Y)

	var fps_max := 120.0 if _fps_live > 66.0 else 60.0
	var fps_col := _grade_color_high(_fps_live, 54.0, 32.0)
	var ms_col := _grade_color_low(_frame_ms, 17.5, 25.0)
	var dc_col := _grade_color_low(float(_draw_calls), 210.0, 265.0)
	var vram_col := _grade_color_low(_vram_texbuf_mb, 185.0, 240.0)

	# 1. Pre-baked 2x static dial plate + oscilloscope grid (1 Draw Call!)
	if _bg_plate_tex != null:
		c.draw_texture_rect(_bg_plate_tex, Rect2(0.0, 0.0, CANVAS_W, GAUGE_CANVAS_H), false)

	# 2. All 4 Analog Needles + Hub Caps batched with non-AA polygons (1 Draw Call!)
	_draw_needle_quad(c, c0, _needle_fps, fps_col)
	_draw_needle_quad(c, c1, _needle_ms, ms_col)
	_draw_needle_quad(c, c2, _needle_dc, dc_col)
	_draw_needle_quad(c, c3, _needle_vram, vram_col)

	# 3. Live 90-Sample FPS Oscilloscope Polyline (1 Draw Call!)
	var g_max_fps := 72.0
	var pts := PackedVector2Array()
	var gx0 := GRAPH_RECT.position.x + 2.0
	var gw := GRAPH_RECT.size.x - 4.0
	var gy_bot := GRAPH_RECT.end.y - 2.0
	var gh := GRAPH_RECT.size.y - 4.0
	for i in range(HISTORY_LEN):
		var ring_i := (_hist_idx + i) % HISTORY_LEN
		var val := clampf(_fps_hist[ring_i] / g_max_fps, 0.0, 1.0)
		pts.append(Vector2(gx0 + (float(i) / float(HISTORY_LEN - 1)) * gw, gy_bot - val * gh))
	if pts.size() >= 2:
		c.draw_polyline(pts, fps_col, 1.8, false)

	# 4. Single-Atlas Text Pass (ZERO emoji font-atlas switches -> ~1-2 Draw Calls!)
	_draw_dial_labels(c, font, c0, "FPS", "%.0f" % _fps_live, "L%.0f/%.0f" % [_fps_low1, fps_max], fps_col)
	_draw_dial_labels(c, font, c1, "FRAME", "%.1f" % _frame_ms, "ms·%.0f%%" % clampf((_frame_ms / 16.67) * 100.0, 0.0, 999.0), ms_col)
	_draw_dial_labels(c, font, c2, "DRAW", "%d" % _draw_calls, "/300 DC", dc_col)
	_draw_dial_labels(c, font, c3, "VRAM", "%.0f" % _vram_texbuf_mb, "MB/240", vram_col)

	var wave_lbl := "FPS · Avg %.1f · 1%%Low %.0f · CPU %.1fms · Phy %.1fms" % [_fps_avg, _fps_low1, _cpu_ms, _phy_ms]
	c.draw_string(font, Vector2(6.0, 112.0), wave_lbl, HORIZONTAL_ALIGNMENT_LEFT, int(w - 10.0), 12, Color(0.84, 0.94, 1.0, 0.92))
	c.draw_string(font, Vector2(GRAPH_RECT.position.x + 4.0, GRAPH_RECT.position.y + 13.0), "60", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.42, 0.96, 0.68, 0.84))
	c.draw_string(font, Vector2(GRAPH_RECT.position.x + 4.0, GRAPH_RECT.position.y + 30.0), "30", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.98, 0.80, 0.36, 0.78))

	var line1 := "TRIS %.0fK | RAM %.0f MB | OBJ %d | PHY %d" % [
		_primitives_k, _ram_mb, _obj_count, _phy_bodies
	]
	c.draw_string(font, Vector2(6.0, 182.0), line1, HORIZONTAL_ALIGNMENT_LEFT, int(w - 10.0), 12, Color(0.86, 0.95, 0.99, 0.95))

	var touch_tag := "[iPhone]" if GameState.iphone_test_mode else ("[Mobile]" if OS.has_feature("mobile") else "[PC]")
	var line2 := "GPU %s · Tex %.0f / Buf %.0f MB | %s" % [_gpu_short, _tex_mb, _buf_mb, touch_tag]
	c.draw_string(font, Vector2(6.0, 202.0), line2, HORIZONTAL_ALIGNMENT_LEFT, int(w - 10.0), 12, Color(0.56, 0.88, 0.98, 0.94))


func _draw_needle_quad(c: Control, center: Vector2, norm_val: float, accent: Color) -> void:
	var ang := deg_to_rad(150.0) + deg_to_rad(240.0) * clampf(norm_val, 0.0, 1.0)
	var dir := Vector2(cos(ang), sin(ang))
	var perp := Vector2(-dir.y, dir.x)
	var tail := center - dir * 6.5
	var tip := center + dir * (DIAL_R - 7.5)
	# Soft accent glow backing quad + crisp white needle pointer + small center hub
	var glow_poly := PackedVector2Array([
		tail + perp * 2.6,
		tip + perp * 1.1,
		tip - perp * 1.1,
		tail - perp * 2.6,
	])
	c.draw_colored_polygon(glow_poly, Color(accent.r, accent.g, accent.b, 0.35))
	var ptr_poly := PackedVector2Array([
		tail + perp * 1.35,
		tip + perp * 0.45,
		tip - perp * 0.45,
		tail - perp * 1.35,
	])
	c.draw_colored_polygon(ptr_poly, Color(1.0, 0.98, 0.92, 0.96))
	# Octagonal hub cap (batched as plain polygon!)
	var hub := PackedVector2Array([
		center + Vector2(3.4, 0.0), center + Vector2(2.4, 2.4),
		center + Vector2(0.0, 3.4), center + Vector2(-2.4, 2.4),
		center + Vector2(-3.4, 0.0), center + Vector2(-2.4, -2.4),
		center + Vector2(0.0, -3.4), center + Vector2(2.4, -2.4),
	])
	c.draw_colored_polygon(hub, accent)


func _draw_dial_labels(
	c: Control,
	font: Font,
	center: Vector2,
	title: String,
	val_str: String,
	sub_str: String,
	accent: Color
) -> void:
	var title_sz := font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
	c.draw_string(font, Vector2(center.x - title_sz.x * 0.5, center.y - 14.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.72, 0.90, 0.98, 0.94))

	var val_sz := font.get_string_size(val_str, HORIZONTAL_ALIGNMENT_CENTER, -1, 14)
	c.draw_string(font, Vector2(center.x - val_sz.x * 0.5, center.y + 19.0), val_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, accent)

	var sub_sz := font.get_string_size(sub_str, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
	c.draw_string(font, Vector2(center.x - sub_sz.x * 0.5, center.y + 33.0), sub_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.78, 0.90, 0.96, 0.90))


func _grade_color_high(val: float, good_min: float, warn_min: float) -> Color:
	if val >= good_min:
		return Color(0.32, 0.96, 0.64)
	if val >= warn_min:
		return Color(1.0, 0.82, 0.30)
	return Color(1.0, 0.42, 0.36)


func _grade_color_low(val: float, good_max: float, warn_max: float) -> Color:
	if val <= good_max:
		return Color(0.32, 0.96, 0.64)
	if val <= warn_max:
		return Color(1.0, 0.82, 0.30)
	return Color(1.0, 0.42, 0.36)
