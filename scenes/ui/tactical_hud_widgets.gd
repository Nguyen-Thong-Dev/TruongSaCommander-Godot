extends RefCounted
class_name TacticalHUDWidgets

## V5.0 Wave 2 — Modern Naval Glass Tactical HUD Widgets (iOS Metal 60 FPS, Zero Emoji)
## Reusable compact controls styled in translucent tactical navy glass:
## - HeadingTapeControl: Top-center scrolling compass tape (N/NE/E/SE/S/SW/W/NW + HDG deg + GPS bearing arrow)
## - EOTThrottleSlider:  Engine Order Telegraph marine throttle (FLANK +100%..ASTERN -50%, touch drag + click detents)
## - RudderArcGauge:     Semicircular rudder angle gauge (-35..+35 deg) + vessel outward heel indicator (HEEL +/-X.X deg)
## - RudderHelmControl:  Multi-touch naval helm slider + 3 quick-touch buttons (PORT / MID 0 deg / STBD) for CSB 8002 & Kilo 636
## - SurfaceRadarMini:   Compact 116x116 surface radar PPI for CSB 8002 (Island, DK1, HQ-561, Kilo 636, fishing boats, rescue)

const GLASS_BG := Color(0.03, 0.09, 0.16, 0.84)
const GLASS_BG_DARK := Color(0.02, 0.07, 0.13, 0.88)
const BORDER_CYAN := Color(0.32, 0.86, 0.98, 0.72)
const BORDER_TEAL := Color(0.24, 0.90, 0.78, 0.76)
const BORDER_BRASS := Color(0.96, 0.78, 0.30, 0.90)
const BORDER_ORANGE := Color(1.0, 0.56, 0.24, 0.94)
const BORDER_DANGER := Color(1.0, 0.48, 0.42, 0.92)
const NM_METERS: float = 1852.0


static func format_gps_distance(dist_m: float) -> String:
	var d := maxf(dist_m, 0.0)
	if d >= 1000.0:
		var nm := d / NM_METERS
		return ("%.1f NM" % nm) if nm >= 1.0 else ("%.2f NM" % nm)
	return "%dm" % int(round(d))


static func format_gps_short_name(raw_label: String, max_chars: int = 16) -> String:
	var s := raw_label.strip_edges()
	if s.is_empty():
		return "Điểm GPS"
	if s.length() > max_chars:
		return s.substr(0, maxi(max_chars - 2, 1)).strip_edges() + ".."
	return s


static func format_gps_readout(raw_label: String, dist_m: float, max_name_chars: int = 16) -> String:
	return "GPS: %s · %s" % [format_gps_short_name(raw_label, max_name_chars), format_gps_distance(dist_m)]


static func make_glass_style(
	bg: Color = GLASS_BG,
	border: Color = BORDER_CYAN,
	radius: int = 12,
	pad_h: float = 10.0,
	pad_v: float = 6.0,
	border_w: int = 1
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.border_color = border
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_right = radius
	sb.corner_radius_bottom_left = radius
	sb.content_margin_left = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_right = pad_h
	sb.content_margin_bottom = pad_v
	return sb


static func make_naval_btn(
	label_text: String,
	min_sz: Vector2,
	style_normal: StyleBox,
	style_pressed: StyleBox,
	text_col: Color = Color(0.94, 0.99, 1.0),
	icon_id: String = "",
	icon_tint: Color = Color.WHITE,
	font_size: int = 12
) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = label_text
	b.custom_minimum_size = min_sz
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_stylebox_override("normal", style_normal)
	b.add_theme_stylebox_override("hover", style_normal)
	b.add_theme_stylebox_override("pressed", style_pressed)
	if not icon_id.is_empty():
		var isz := 17 if not label_text.is_empty() else 20
		UIIcons.apply_button_icon(b, icon_id, isz, icon_tint)
	b.pressed.connect(func() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")
	)
	return b


static func apply_ios_safe_area(safe_root: Control, vp: Viewport, base_pad: float = 12.0) -> void:
	if safe_root == null or vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var il := base_pad
	var it := base_pad
	var ir := base_pad
	var ib := base_pad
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
	safe_root.offset_left = il
	safe_root.offset_top = it
	safe_root.offset_right = -ir
	safe_root.offset_bottom = -ib


static func compute_gps_bearing_deg(from_world_pos: Vector3) -> float:
	if GameState == null or not GameState.gps_active:
		return 0.0
	var target: Vector3 = GameState.gps_target
	var dx: float = target.x - from_world_pos.x
	var dz: float = target.z - from_world_pos.z
	if dx * dx + dz * dz < 0.01:
		return 0.0
	return fposmod(rad_to_deg(atan2(dx, -dz)), 360.0)


# ==============================================================================
# 1. HEADING TAPE CONTROL (Top-Center Scrolling Military Compass Ribbon)
# ==============================================================================
class HeadingTapeControl extends Control:
	const CARDINALS: Dictionary = {
		0: "N", 45: "NE", 90: "E", 135: "SE",
		180: "S", 225: "SW", 270: "W", 315: "NW",
	}
	const COMPASS_POIS: Array[Dictionary] = [
		{"name": "Đảo Trường Sa", "pos": Vector2(0.0, -240.0), "col": Color(0.36, 0.96, 0.56, 0.90), "min_dist": 280.0, "max_dist": 8500.0},
		{"name": "Song Tử Tây", "pos": Vector2(-720.0, -1650.0), "col": Color(0.42, 0.94, 0.64, 0.88), "min_dist": 80.0, "max_dist": 8500.0},
		{"name": "Sinh Tồn", "pos": Vector2(1320.0, 340.0), "col": Color(0.42, 0.94, 0.64, 0.88), "min_dist": 80.0, "max_dist": 8500.0},
		{"name": "Nam Yết", "pos": Vector2(-1350.0, -280.0), "col": Color(0.42, 0.94, 0.64, 0.88), "min_dist": 80.0, "max_dist": 8500.0},
		{"name": "Đá Lớn", "pos": Vector2(2850.0, -2450.0), "col": Color(0.96, 0.68, 0.34, 0.88), "min_dist": 120.0, "max_dist": 8500.0},
		{"name": "Đá Tây", "pos": Vector2(-2950.0, 1450.0), "col": Color(0.32, 0.94, 0.86, 0.88), "min_dist": 100.0, "max_dist": 8500.0},
		{"name": "An Bang", "pos": Vector2(3250.0, 2150.0), "col": Color(1.0, 0.88, 0.38, 0.88), "min_dist": 90.0, "max_dist": 8500.0},
		{"name": "DK1/15", "pos": Vector2(1555.0, 1315.0), "col": Color(1.0, 0.84, 0.26, 0.88), "min_dist": 35.0, "max_dist": 8500.0},
		{"name": "Đại Hùng-TS", "pos": Vector2(220.0, 2620.0), "col": Color(1.0, 0.56, 0.20, 0.92), "min_dist": 45.0, "max_dist": 8500.0},
		{"name": "Trụ Sở Dầu Khí", "pos": Vector2(120.0, -215.0), "col": Color(1.0, 0.72, 0.30, 0.84), "min_dist": 35.0, "max_dist": 750.0},
	]

	var heading_deg: float = 0.0
	var gps_active: bool = false
	var gps_bearing_deg: float = 0.0
	var gps_readout_text: String = ""
	var accent_color: Color = Color(0.36, 0.92, 1.0)
	var half_fov_deg: float = 55.0

	var _viewer_pos: Vector3 = Vector3.ZERO
	var _last_drawn_hdg: float = -999.0
	var _last_drawn_gps: bool = false
	var _last_drawn_gps_brg: float = -999.0
	var _last_drawn_gps_text: String = ""
	var _last_drawn_pos: Vector2 = Vector2(99999.0, 99999.0)
	var _poi_diamond: PackedVector2Array = PackedVector2Array()
	var _gps_tri: PackedVector2Array = PackedVector2Array()
	var _lubber_tri: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		custom_minimum_size = Vector2(296.0, 44.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_poi_diamond.resize(4)
		_gps_tri.resize(3)
		_lubber_tri.resize(3)

	func set_heading_and_gps(hdg_deg: float, viewer_pos: Vector3) -> void:
		heading_deg = fposmod(hdg_deg, 360.0)
		_viewer_pos = viewer_pos
		var g_act := (GameState != null and GameState.gps_active)
		var g_brg := TacticalHUDWidgets.compute_gps_bearing_deg(viewer_pos) if g_act else 0.0
		var g_txt := ""
		if g_act:
			var dx_g := GameState.gps_target.x - viewer_pos.x
			var dz_g := GameState.gps_target.z - viewer_pos.z
			var dist_g := sqrt(dx_g * dx_g + dz_g * dz_g)
			g_txt = TacticalHUDWidgets.format_gps_readout(GameState.gps_label, dist_g, 14)
		gps_active = g_act
		gps_bearing_deg = g_brg
		gps_readout_text = g_txt
		var v2 := Vector2(viewer_pos.x, viewer_pos.z)
		var moved_far := v2.distance_squared_to(_last_drawn_pos) >= 144.0
		if absf(heading_deg - _last_drawn_hdg) >= 0.25 or gps_active != _last_drawn_gps or (gps_active and (absf(gps_bearing_deg - _last_drawn_gps_brg) >= 0.5 or gps_readout_text != _last_drawn_gps_text)) or moved_far:
			_last_drawn_hdg = heading_deg
			_last_drawn_gps = gps_active
			_last_drawn_gps_brg = gps_bearing_deg
			_last_drawn_gps_text = gps_readout_text
			_last_drawn_pos = v2
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 40.0 or h < 18.0:
			return
		var cx := w * 0.5
		var font := ThemeDB.fallback_font
		var compact_tape := w < 148.0
		var box_w := 68.0 if compact_tape else 78.0
		var center_clear := box_w * 0.5 + 4.0

		# Glass strip backdrop + crisp 1px naval border
		var bg_rect := Rect2(0.0, 0.0, w, h)
		draw_rect(bg_rect, TacticalHUDWidgets.GLASS_BG, true)
		draw_rect(bg_rect, Color(accent_color.r, accent_color.g, accent_color.b, 0.62), false, 1.0)

		# Subtle top edge accent line
		draw_line(Vector2(10.0, 1.5), Vector2(w - 10.0, 1.5), Color(accent_color.r, accent_color.g, accent_color.b, 0.28), 1.0)

		var px_per_deg := (w - 20.0) / (half_fov_deg * 2.0)
		var start_tick := int(floor((heading_deg - half_fov_deg) / 5.0)) * 5
		var end_tick := int(ceil((heading_deg + half_fov_deg) / 5.0)) * 5

		for deg_i in range(start_tick, end_tick + 5, 5):
			var rel := float(deg_i) - heading_deg
			var tx := cx + rel * px_per_deg
			if tx < 10.0 or tx > w - 10.0:
				continue
			var norm_deg := posmod(deg_i, 360)
			var is_cardinal := CARDINALS.has(norm_deg)
			var is_major := (norm_deg % 15 == 0)
			var edge_fade := clampf(1.0 - absf(tx - cx) / maxf(w * 0.48, 1.0) * 0.65, 0.22, 1.0)
			var tick_h := 9.0 if is_cardinal else (6.5 if is_major else 4.0)
			var tick_col := Color(0.98, 0.84, 0.34, 0.92 * edge_fade) if norm_deg == 0 else Color(0.76, 0.94, 1.0, (0.85 if is_cardinal else 0.48) * edge_fade)
			draw_line(Vector2(tx, h - 2.0), Vector2(tx, h - 2.0 - tick_h), tick_col, 1.5 if is_cardinal else 1.0, true)

			# Skip labels directly underneath center HDG readout badge
			if absf(tx - cx) < center_clear:
				continue
			if font != null:
				if is_cardinal:
					var lbl: String = str(CARDINALS[norm_deg])
					var lc := Color(1.0, 0.86, 0.36, 0.96 * edge_fade) if norm_deg == 0 else Color(0.90, 0.98, 1.0, 0.92 * edge_fade)
					draw_string(font, Vector2(tx - 12.0, 19.0), lbl, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 11 if compact_tape else 12, lc)
				elif norm_deg % 30 == 0 and not compact_tape:
					var num_s := "%02d" % int(norm_deg / 10)
					draw_string(font, Vector2(tx - 12.0, 19.0), num_s, HORIZONTAL_ALIGNMENT_CENTER, 24.0, 12, Color(0.64, 0.84, 0.94, 0.72 * edge_fade))

		# Strategic regional archipelago & offshore compass bearing pips (zero heap allocations!)
		for poi_d in COMPASS_POIS:
			var p_xz: Vector2 = poi_d["pos"]
			var dx_p := p_xz.x - _viewer_pos.x
			var dz_p := p_xz.y - _viewer_pos.z
			var dist_sq := dx_p * dx_p + dz_p * dz_p
			var min_d := float(poi_d.get("min_dist", 35.0))
			var max_d := float(poi_d["max_dist"])
			if dist_sq < min_d * min_d or dist_sq > max_d * max_d:
				continue
			var p_brg := fposmod(rad_to_deg(atan2(dx_p, -dz_p)), 360.0)
			var p_diff := fposmod(p_brg - heading_deg + 180.0, 360.0) - 180.0
			if absf(p_diff) > half_fov_deg - 2.0:
				continue
			var px := cx + p_diff * px_per_deg
			if px < 12.0 or px > w - 12.0 or absf(px - cx) < (center_clear - 2.0):
				continue
			var pcol: Color = poi_d["col"]
			var py := h - 6.0
			_poi_diamond[0] = Vector2(px, py - 3.2)
			_poi_diamond[1] = Vector2(px + 2.8, py)
			_poi_diamond[2] = Vector2(px, py + 3.2)
			_poi_diamond[3] = Vector2(px - 2.8, py)
			draw_colored_polygon(_poi_diamond, pcol)

		# GPS Target Bearing Marker (golden chevron, zero-alloc cached polygon)
		if gps_active:
			var diff := fposmod(gps_bearing_deg - heading_deg + 180.0, 360.0) - 180.0
			var clamped := clampf(diff, -half_fov_deg + 2.0, half_fov_deg - 2.0)
			var gx := clampf(cx + clamped * px_per_deg, 12.0, w - 12.0)
			var gcol := Color(1.0, 0.86, 0.28, 0.98)
			if absf(diff) > half_fov_deg - 2.0:
				var sgn := 1.0 if diff > 0.0 else -1.0
				var edge_x := w - 7.0 if sgn > 0.0 else 7.0
				_gps_tri[0] = Vector2(edge_x + sgn * 4.0, h * 0.5)
				_gps_tri[1] = Vector2(edge_x - sgn * 3.0, h * 0.5 - 5.0)
				_gps_tri[2] = Vector2(edge_x - sgn * 3.0, h * 0.5 + 5.0)
				draw_colored_polygon(_gps_tri, gcol)
			else:
				_gps_tri[0] = Vector2(gx, h - 10.0)
				_gps_tri[1] = Vector2(gx - 5.0, h - 2.0)
				_gps_tri[2] = Vector2(gx + 5.0, h - 2.0)
				draw_colored_polygon(_gps_tri, gcol)

		# Center HDG Readout Pill + Lubber Triangle (zero-alloc cached polygon)
		var box_h := 22.0
		var bx := cx - box_w * 0.5
		draw_rect(Rect2(bx, 3.0, box_w, box_h), Color(0.02, 0.06, 0.12, 0.96), true)
		draw_rect(Rect2(bx, 3.0, box_w, box_h), accent_color, false, 1.2)
		_lubber_tri[0] = Vector2(cx, 31.0)
		_lubber_tri[1] = Vector2(cx - 5.0, 25.0)
		_lubber_tri[2] = Vector2(cx + 5.0, 25.0)
		draw_colored_polygon(_lubber_tri, accent_color)
		if font != null:
			var hdg_i := int(round(heading_deg)) % 360
			draw_string(font, Vector2(bx, 18.5), "HDG %03d°" % hdg_i, HORIZONTAL_ALIGNMENT_CENTER, box_w, 11 if compact_tape else 12, Color(0.95, 0.99, 1.0))

		# Compact yellow GPS target & distance readout strictly clamped inside Control width w (zero horizontal bleed!)
		if gps_active and not gps_readout_text.is_empty() and font != null:
			var g_fs := 9 if compact_tape else 10
			var disp_txt := gps_readout_text
			if compact_tape and disp_txt.length() > 16:
				var dot_idx := disp_txt.rfind("·")
				if dot_idx >= 0:
					disp_txt = "GPS " + disp_txt.substr(dot_idx + 1).strip_edges()
				else:
					disp_txt = disp_txt.substr(0, 15)
			var txt_w := font.get_string_size(disp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, g_fs).x
			var g_pill_w := minf(maxf(txt_w + 12.0, 84.0), w)
			var g_pill_h := 15.0
			var g_px := cx - g_pill_w * 0.5
			var g_py := h + 1.0
			draw_rect(Rect2(g_px, g_py, g_pill_w, g_pill_h), Color(0.02, 0.06, 0.12, 0.92), true)
			draw_rect(Rect2(g_px, g_py, g_pill_w, g_pill_h), Color(1.0, 0.84, 0.28, 0.78), false, 1.0)
			draw_string(font, Vector2(g_px + 3.0, g_py + 11.5), disp_txt, HORIZONTAL_ALIGNMENT_CENTER, g_pill_w - 6.0, g_fs, Color(1.0, 0.90, 0.36, 0.98))


# ==============================================================================
# 2. ENGINE ORDER TELEGRAPH (EOT) THROTTLE SLIDER (Continuous + 6 Detents)
# ==============================================================================
class EOTThrottleSlider extends Control:
	signal throttle_changed(norm: float)

	const DETENTS: Array[Dictionary] = [
		{"val": 1.00,  "code": "FLANK", "short": "FLK", "pct": "+100%", "col": Color(1.00, 0.60, 0.24)},
		{"val": 0.75,  "code": "FULL",  "short": "FUL", "pct": "+75%",  "col": Color(0.32, 0.96, 0.72)},
		{"val": 0.50,  "code": "HALF",  "short": "HLF", "pct": "+50%",  "col": Color(0.34, 0.88, 1.00)},
		{"val": 0.25,  "code": "SLOW",  "short": "SLW", "pct": "+25%",  "col": Color(0.56, 0.84, 0.98)},
		{"val": 0.00,  "code": "STOP",  "short": "STP", "pct": "0%",    "col": Color(0.96, 0.84, 0.36)},
		{"val": -0.50, "code": "ASTRN", "short": "AST", "pct": "-50%",  "col": Color(1.00, 0.44, 0.40)},
	]
	const PAD_TOP: float = 30.0
	const PAD_BOT: float = 30.0

	var throttle_norm: float = 0.0
	var accent_color: Color = Color(0.34, 0.90, 1.0)
	var _dragging: bool = false
	var _mouse_dragging: bool = false
	var _drag_touch_idx: int = -1
	var _last_emitted: float = -99.0

	func _init() -> void:
		custom_minimum_size = Vector2(96.0, 244.0)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func set_compact_size(w: float, h: float) -> void:
		custom_minimum_size = Vector2(maxf(w, 56.0), maxf(h, 120.0))
		queue_redraw()

	func _get_pad_v() -> float:
		return 22.0 if size.y < 185.0 else PAD_TOP

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_dragging = false
			_mouse_dragging = false
			_drag_touch_idx = -1

	func reset_throttle_neutral() -> void:
		_dragging = false
		_mouse_dragging = false
		_drag_touch_idx = -1
		throttle_norm = 0.0
		_last_emitted = 0.0
		queue_redraw()

	func set_throttle_value(val: float) -> void:
		if _dragging:
			return
		var clamped := clampf(val, -0.5, 1.0)
		if absf(clamped - throttle_norm) >= 0.01:
			throttle_norm = clamped
			queue_redraw()

	func _val_to_y(v: float) -> float:
		var pad_v := _get_pad_v()
		var track_h := maxf(size.y - pad_v * 2.0, 20.0)
		var t := clampf((1.0 - v) / 1.5, 0.0, 1.0)
		return pad_v + t * track_h

	func _y_to_val(local_y: float, snap_detent: bool) -> float:
		var pad_v := _get_pad_v()
		var track_h := maxf(size.y - pad_v * 2.0, 20.0)
		var t := clampf((local_y - pad_v) / track_h, 0.0, 1.0)
		var raw := 1.0 - t * 1.5
		if snap_detent:
			var best_v := raw
			var best_d := 0.14
			for d in DETENTS:
				var dv: float = float(d["val"])
				var dist := absf(raw - dv)
				if dist < best_d:
					best_d = dist
					best_v = dv
			return clampf(best_v, -0.5, 1.0)
		# Gentle magnetic pull around STOP (0.0) during smooth drag
		if absf(raw) < 0.06:
			return 0.0
		return clampf(raw, -0.5, 1.0)

	func _apply_drag_y(local_y: float, snap_detent: bool) -> void:
		var nv := _y_to_val(local_y, snap_detent)
		throttle_norm = nv
		if snap_detent or absf(nv - _last_emitted) >= 0.015 or (nv == 0.0 and _last_emitted != 0.0):
			_last_emitted = nv
			throttle_changed.emit(nv)
		queue_redraw()

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if GameState != null and GameState.is_gameplay_input_blocked():
			if _dragging or _mouse_dragging or _drag_touch_idx != -1:
				_dragging = false
				_mouse_dragging = false
				_drag_touch_idx = -1
			return
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.device == InputEvent.DEVICE_ID_EMULATION:
				return
			var rect := get_global_rect()
			if st.pressed:
				if _drag_touch_idx == -1 and rect.has_point(st.position):
					_drag_touch_idx = st.index
					_dragging = true
					_apply_drag_y(st.position.y - rect.position.y, true)
					if AudioManager != null and AudioManager.has_method("play_ui_click"):
						AudioManager.call("play_ui_click")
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
				_apply_drag_y(sd.position.y - get_global_rect().position.y, false)
				get_viewport().set_input_as_handled()
		elif _mouse_dragging and event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device != InputEvent.DEVICE_ID_EMULATION and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_mouse_dragging = false
				_dragging = false
				get_viewport().set_input_as_handled()
		elif _mouse_dragging and event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != InputEvent.DEVICE_ID_EMULATION:
				if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
					_apply_drag_y(mm.position.y - get_global_rect().position.y, false)
					get_viewport().set_input_as_handled()
				else:
					_mouse_dragging = false
					_dragging = false

	func _gui_input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if GameState != null and GameState.is_gameplay_input_blocked():
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_mouse_dragging = true
					_dragging = true
					_apply_drag_y(mb.position.y, true)
					if AudioManager != null and AudioManager.has_method("play_ui_click"):
						AudioManager.call("play_ui_click")
				else:
					_mouse_dragging = false
					_dragging = false
				accept_event()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 44.0 or h < 90.0:
			return
		var font := ThemeDB.fallback_font
		var compact_w := w < 84.0
		var narrow_w := w < 78.0
		var pad_v := _get_pad_v()

		# Glass pill container
		draw_rect(Rect2(0.0, 0.0, w, h), TacticalHUDWidgets.GLASS_BG, true)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(accent_color.r, accent_color.g, accent_color.b, 0.68), false, 1.0)

		var hdr_fs := 10 if narrow_w else 12
		if font != null:
			draw_string(font, Vector2(0.0, 13.0 if pad_v < 26.0 else 14.5), "EOT", HORIZONTAL_ALIGNMENT_CENTER, w, hdr_fs, Color(0.72, 0.92, 1.0, 0.92))

		var track_x := clampf(w * 0.27, 15.0, 24.0) if compact_w else 24.0
		var track_w := 10.0 if compact_w else 12.0
		var y_top := pad_v
		var y_bot := h - pad_v
		var y_zero := _val_to_y(0.0)
		var y_cur := _val_to_y(throttle_norm)

		# Recessed groove track
		draw_rect(Rect2(track_x - track_w * 0.5, y_top, track_w, y_bot - y_top), Color(0.01, 0.04, 0.08, 0.92), true)
		draw_rect(Rect2(track_x - track_w * 0.5, y_top, track_w, y_bot - y_top), Color(0.32, 0.72, 0.86, 0.36), false, 1.0)

		# Active power fill bar from STOP (0.0) to current handle
		var fill_col := Color(1.0, 0.44, 0.40, 0.88) if throttle_norm < -0.02 else (Color(1.0, 0.62, 0.24, 0.90) if throttle_norm > 0.85 else Color(accent_color.r, accent_color.g, accent_color.b, 0.86))
		if absf(y_cur - y_zero) > 1.5:
			var fy0 := minf(y_cur, y_zero)
			var fy1 := maxf(y_cur, y_zero)
			var bar_hw := 3.0 if compact_w else 4.0
			draw_rect(Rect2(track_x - bar_hw, fy0, bar_hw * 2.0, fy1 - fy0), fill_col, true)

		# Detent ticks & adaptive labels (zero right overflow even at w = 66px!)
		var tick_x0 := track_x + (6.0 if compact_w else 7.0)
		var tick_x1 := track_x + (11.0 if compact_w else 15.0)
		var lbl_x := tick_x1 + (2.5 if compact_w else 4.0)
		var lbl_max_w := maxf(w - lbl_x - 2.0, 18.0)
		var lbl_fs := 10 if narrow_w else (11 if compact_w else 12)
		var lbl_y_off := 3.5 if lbl_fs <= 10 else 4.5
		for d in DETENTS:
			var dv: float = float(d["val"])
			var dy := _val_to_y(dv)
			var dc: Color = d["col"]
			var is_near := absf(throttle_norm - dv) < 0.09
			var tick_col := dc if is_near else Color(0.72, 0.88, 0.96, 0.45)
			draw_line(Vector2(tick_x0, dy), Vector2(tick_x1, dy), tick_col, 2.0 if is_near else 1.0)
			if font != null:
				var lbl_col := dc if is_near else Color(0.78, 0.90, 0.96, 0.78)
				var code_txt := str(d["short"]) if narrow_w else str(d["code"])
				draw_string(font, Vector2(lbl_x, dy + lbl_y_off), code_txt, HORIZONTAL_ALIGNMENT_LEFT, lbl_max_w, lbl_fs, lbl_col)

		# Knurled Brass/Cyan Telegraph Lever Handle (scaled smoothly to width/height)
		var handle_w := clampf(track_x * 1.55, 22.0, 36.0) if compact_w else 36.0
		var handle_h := 14.0 if pad_v < 26.0 else 18.0
		var handle_x := maxf(3.0, track_x - handle_w * 0.5)
		var h_rect := Rect2(handle_x, y_cur - handle_h * 0.5, handle_w, handle_h)
		draw_rect(h_rect, Color(0.08, 0.22, 0.34, 0.96), true)
		draw_rect(h_rect, fill_col, false, 1.8)
		draw_line(Vector2(handle_x + 4.0, y_cur), Vector2(handle_x + handle_w - 4.0, y_cur), Color(0.96, 0.99, 1.0, 0.92), 1.8)

		# Bottom percentage readout
		if font != null:
			var pct_i := int(round(throttle_norm * 100.0))
			var pct_s := "STOP" if pct_i == 0 else "%+d%%" % pct_i
			var bot_y := h - (5.0 if pad_v < 26.0 else 7.0)
			draw_string(font, Vector2(0.0, bot_y), pct_s, HORIZONTAL_ALIGNMENT_CENTER, w, hdr_fs, fill_col if pct_i != 0 else Color(0.96, 0.86, 0.42))


# ==============================================================================
# 3. RUDDER ARC GAUGE (-35 deg Port <- 0 -> +35 deg Stbd + HEEL +/-X.X deg)
# ==============================================================================
class RudderArcGauge extends Control:
	var rudder_deg: float = 0.0
	var heel_deg: float = 0.0
	var max_rudder_deg: float = 35.0
	var accent_color: Color = Color(0.34, 0.92, 1.0)

	var _last_rud: float = -999.0
	var _last_heel: float = -999.0

	func _init() -> void:
		custom_minimum_size = Vector2(154.0, 56.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(rud_d: float, heel_d: float) -> void:
		var cr := clampf(rud_d, -max_rudder_deg, max_rudder_deg)
		var ch := clampf(heel_d, -25.0, 25.0)
		if absf(cr - _last_rud) >= 0.15 or absf(ch - _last_heel) >= 0.10:
			rudder_deg = cr
			heel_deg = ch
			_last_rud = cr
			_last_heel = ch
			queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font

		draw_rect(Rect2(0.0, 0.0, w, h), TacticalHUDWidgets.GLASS_BG, true)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(accent_color.r, accent_color.g, accent_color.b, 0.65), false, 1.0)

		var cx := w * 0.5
		var cy := h - 14.0
		var rad := minf(w * 0.36, h - 18.0)
		var a_start := -PI * 0.5 - deg_to_rad(62.0)
		var a_end := -PI * 0.5 + deg_to_rad(62.0)
		var a_mid := -PI * 0.5

		# Base semicircular rudder scale (Port red-amber left, Stbd emerald-cyan right)
		draw_arc(Vector2(cx, cy), rad, a_start, a_mid, 14, Color(1.0, 0.42, 0.36, 0.48), 2.4, true)
		draw_arc(Vector2(cx, cy), rad, a_mid, a_end, 14, Color(0.28, 0.92, 0.68, 0.48), 2.4, true)

		# Scale ticks (-35, -17.5, 0, +17.5, +35)
		for frac: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var a: float = a_mid + frac * deg_to_rad(62.0)
			var d := Vector2(cos(a), sin(a))
			draw_line(Vector2(cx, cy) + d * (rad - 4.0), Vector2(cx, cy) + d * (rad + 2.5), Color(0.84, 0.96, 1.0, 0.72), 1.4 if frac == 0.0 else 1.0, true)

		# Live rudder sweep & needle
		var r_frac := clampf(rudder_deg / maxf(max_rudder_deg, 1.0), -1.0, 1.0)
		var a_cur := a_mid + r_frac * deg_to_rad(62.0)
		var needle_col := Color(0.95, 0.98, 1.0) if absf(rudder_deg) < 1.0 else (Color(1.0, 0.50, 0.40) if rudder_deg < 0.0 else Color(0.32, 0.96, 0.72))
		if absf(r_frac) > 0.02:
			draw_arc(Vector2(cx, cy), rad, minf(a_mid, a_cur), maxf(a_mid, a_cur), 12, needle_col, 3.4, true)
		var tip := Vector2(cx, cy) + Vector2(cos(a_cur), sin(a_cur)) * (rad - 2.0)
		draw_line(Vector2(cx, cy), tip, needle_col, 2.0, true)
		draw_circle(Vector2(cx, cy), 3.0, accent_color)

		# Compact bottom telemetry: Rudder & Outward Heel readout
		if font != null:
			var rud_s := "MID 0°"
			if rudder_deg <= -1.0:
				rud_s = "P%02d°" % int(round(absf(rudder_deg)))
			elif rudder_deg >= 1.0:
				rud_s = "S%02d°" % int(round(absf(rudder_deg)))
			draw_string(font, Vector2(6.0, h - 4.0), rud_s, HORIZONTAL_ALIGNMENT_LEFT, 64.0, 12, needle_col)
			var heel_col := Color(1.0, 0.84, 0.36) if absf(heel_deg) >= 1.2 else Color(0.68, 0.88, 0.96, 0.85)
			draw_string(font, Vector2(w - 84.0, h - 4.0), "HEEL %+.1f°" % heel_deg, HORIZONTAL_ALIGNMENT_RIGHT, 78.0, 12, heel_col)


# ==============================================================================
# 4. MINI SURFACE RADAR PPI (CSB 8002 Tactical Surface Scope)
# ==============================================================================
class SurfaceRadarMini extends Control:
	const RING_SCALES: PackedFloat32Array = [0.33, 0.66, 1.0]
	const CONTACT_COLORS: PackedColorArray = [
		Color(0.32, 0.96, 0.52),
		Color(1.0, 0.84, 0.26),
		Color(1.0, 0.76, 0.38),
		Color(0.26, 0.95, 0.88),
		Color(0.46, 0.82, 1.0),
		Color(1.0, 0.42, 0.22),
		Color(1.0, 0.56, 0.20),
		Color(1.0, 0.72, 0.30),
		Color(0.98, 0.68, 0.28),
		Color(1.0, 0.64, 0.28),
		Color(1.0, 0.88, 0.36),
	]
	const CONTACT_RADII: PackedFloat32Array = [4.2, 3.4, 3.0, 3.2, 2.4, 3.4, 3.8, 2.8, 3.0, 2.8, 3.8]
	const CONTACT_LABELS: PackedStringArray = ["TS", "DK1", "571", "182", "", "SAR", "ĐH", "DKH", "FSO", "PSV", "HQ-179"]
	const SAT_ISLAND_POS: PackedVector2Array = [
		Vector2(-720.0, -1650.0),  # Song Tử Tây
		Vector2(1320.0, 340.0),    # Sinh Tồn
		Vector2(-1350.0, -280.0),  # Nam Yết
		Vector2(2850.0, -2450.0),  # Đá Lớn
		Vector2(-2950.0, 1450.0),  # Đá Tây
		Vector2(3250.0, 2150.0),   # An Bang
	]
	const SAT_ISLAND_LABELS: PackedStringArray = ["STT", "ST", "NY", "ĐL", "ĐT", "AB"]
	const HEX_UNIT: PackedVector2Array = [
		Vector2(1.0, 0.0),
		Vector2(0.5, 0.866025),
		Vector2(-0.5, 0.866025),
		Vector2(-1.0, 0.0),
		Vector2(-0.5, -0.866025),
		Vector2(0.5, -0.866025),
	]
	const MAX_INTRUDER_BLIPS: int = 16

	var ship_pos: Vector2 = Vector2(236.5, 58.0)
	var ship_heading_deg: float = 180.0
	var sweep_ang: float = 0.0
	var range_m: float = 2200.0
	var gps_active: bool = false
	var gps_pos: Vector2 = Vector2.ZERO
	var _pulse_time: float = 0.0
	var _external_feed_active: bool = false
	var _psv_ref: Node = null
	var _contact_positions: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, -210.0),
		Vector2(1555.0, 1315.0),
		Vector2(-66.0, 760.0),
		Vector2(68.0, 16.5),
		Vector2(-210.0, -90.0),
		Vector2(-480.0, 140.0),
		Vector2(220.0, 2620.0),   # Giàn Khoan ĐẠI HÙNG-TS
		Vector2(120.0, -215.0),   # Trụ Sở Điều Hành Dầu Khí
		Vector2(550.0, 2710.0),   # Tàu FSO Trường Sa-01
		Vector2(391.5, 72.0),     # Tàu PSV Trường Sa-09 (live)
		Vector2(433.0, 65.0),     # Kỳ Hạm HQ-179 Đinh Tiên Hoàng (live)
	])
	var _hex_scratch: PackedVector2Array = PackedVector2Array()
	var _gps_arrow: PackedVector2Array = PackedVector2Array()
	var _air_tri: PackedVector2Array = PackedVector2Array()
	var _intruder_positions: PackedVector2Array = PackedVector2Array()
	var _intruder_is_air: PackedByteArray = PackedByteArray()
	var _intruder_count: int = 0

	func _init() -> void:
		custom_minimum_size = Vector2(108.0, 108.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hex_scratch.resize(6)
		_gps_arrow.resize(3)
		_air_tri.resize(3)
		_intruder_positions.resize(MAX_INTRUDER_BLIPS)
		_intruder_is_air.resize(MAX_INTRUDER_BLIPS)

	func _exit_tree() -> void:
		_psv_ref = null

	func advance_sweep(delta: float) -> void:
		sweep_ang = fposmod(sweep_ang + delta * 1.8, TAU)
		_pulse_time += delta

	func set_hq179_pos(pos_xz: Vector2) -> void:
		_contact_positions[10] = pos_xz

	func set_gps_target(active: bool, pos_xz: Vector2) -> void:
		gps_active = active
		gps_pos = pos_xz

	func set_c4isr_tracks(tracks: Array) -> void:
		_intruder_count = 0
		var n := tracks.size()
		for i: int in range(n):
			if _intruder_count >= MAX_INTRUDER_BLIPS:
				break
			var tv: Variant = tracks[i]
			if not (tv is Dictionary):
				continue
			var tr := tv as Dictionary
			if not bool(tr.get("active", true)) or not bool(tr.get("detected", true)):
				continue
			var ttype := str(tr.get("type", ""))
			var iff_s := str(tr.get("iff", ""))
			var is_intruder := (ttype == "BOGEY-SEA" or ttype == "BOGEY-AIR" or ttype == "BOGEY-RIG" or ttype.begins_with("BOGEY-") or iff_s == "HOSTILE")
			if not is_intruder:
				continue
			var pv: Variant = tr.get("pos", Vector3.ZERO)
			var pxz := Vector2.ZERO
			if pv is Vector3:
				var p3 := pv as Vector3
				pxz = Vector2(p3.x, p3.z)
			elif pv is Vector2:
				pxz = pv as Vector2
			else:
				continue
			_intruder_positions[_intruder_count] = pxz
			_intruder_is_air[_intruder_count] = 1 if (ttype == "BOGEY-AIR" or str(tr.get("domain", "")) == "AIR") else 0
			_intruder_count += 1

	func update_tactical_feed(
		hq179_xz: Vector2,
		hq561_xz: Vector2,
		kilo_xz: Vector2,
		psv_xz: Vector2,
		gps_on: bool,
		gps_xz: Vector2,
		c4_tracks: Array
	) -> void:
		_external_feed_active = true
		_contact_positions[2] = hq561_xz
		_contact_positions[3] = kilo_xz
		_contact_positions[9] = psv_xz
		_contact_positions[10] = hq179_xz
		gps_active = gps_on
		gps_pos = gps_xz
		set_c4isr_tracks(c4_tracks)

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5 - 3.0
		var c := size * 0.5
		if r < 14.0:
			return
		var sc := r / maxf(range_m, 100.0)
		var font := ThemeDB.fallback_font

		# Circular tactical naval radar background
		draw_circle(c, r, Color(0.02, 0.08, 0.14, 0.88))
		for k in RING_SCALES:
			draw_arc(c, r * k, 0.0, TAU, 36, Color(0.24, 0.78, 0.96, 0.30), 1.0, true)
		draw_line(c - Vector2(r, 0.0), c + Vector2(r, 0.0), Color(0.24, 0.78, 0.96, 0.22), 1.0)
		draw_line(c - Vector2(0.0, r), c + Vector2(0.0, r), Color(0.24, 0.78, 0.96, 0.22), 1.0)

		# Rotating radar sweep beam
		var sw := Vector2(cos(sweep_ang), sin(sweep_ang)) * r
		draw_line(c, c + sw, Color(0.36, 0.94, 1.0, 0.88), 1.8, true)

		# Standalone fallback refresh if CSB8002HUD has not pushed an external feed yet
		if not _external_feed_active:
			var hq561_p := Vector2(-66.0, 760.0)
			var hq179_p := Vector2(433.0, 65.0)
			if IslandCommandManager != null:
				var snap := IslandCommandManager.get_fleet_snapshot()
				var hq561_v: Variant = snap.get("hq561_pos", hq561_p)
				if hq561_v is Vector2:
					hq561_p = hq561_v as Vector2
				var hq179_v: Variant = snap.get("hq179_pos", hq179_p)
				if hq179_v is Vector2:
					hq179_p = hq179_v as Vector2
				var trk_v: Variant = snap.get("c4isr_tracks", null)
				if trk_v is Array:
					set_c4isr_tracks(trk_v as Array)
			var kilo_p: Vector2 = GameState.sub_pos if GameState != null else Vector2(68.0, 16.5)
			_contact_positions[2] = hq561_p
			_contact_positions[3] = kilo_p
			_contact_positions[10] = hq179_p
			if _psv_ref == null or not is_instance_valid(_psv_ref):
				var tree := get_tree()
				if tree != null:
					_psv_ref = tree.get_first_node_in_group("psv_supply_vessel")
			if _psv_ref != null and is_instance_valid(_psv_ref) and _psv_ref.has_method("get_world_pos"):
				var psv_v: Variant = _psv_ref.call("get_world_pos")
				if psv_v is Vector3:
					var psv3 := psv_v as Vector3
					_contact_positions[9] = Vector2(psv3.x, psv3.z)
			if GameState != null:
				gps_active = GameState.gps_active
				if gps_active:
					gps_pos = Vector2(GameState.gps_target.x, GameState.gps_target.z)

		# 6 Satellite Islands inside 2200m radar range (small green hexagon + short label, 0 heap allocs!)
		var sat_max_r := r - 5.0
		var sat_max_r_sq := sat_max_r * sat_max_r
		for si: int in range(SAT_ISLAND_POS.size()):
			var off_s := (SAT_ISLAND_POS[si] - ship_pos) * sc
			if off_s.length_squared() <= sat_max_r_sq:
				var pt_s := c + off_s
				for vi: int in range(6):
					_hex_scratch[vi] = pt_s + HEX_UNIT[vi] * 4.2
				draw_colored_polygon(_hex_scratch, Color(0.22, 0.80, 0.44, 0.86))
				draw_polyline(_hex_scratch, Color(0.72, 0.96, 0.78, 0.85), 1.0, true)
				draw_line(_hex_scratch[5], _hex_scratch[0], Color(0.72, 0.96, 0.78, 0.85), 1.0, true)
				if font != null:
					var slx := clampf(pt_s.x + 5.0 if pt_s.x <= c.x + 12.0 else pt_s.x - 24.0, 5.0, maxf(5.0, size.x - 26.0))
					var sly := clampf(pt_s.y + 3.5, 11.0, maxf(11.0, size.y - 5.0))
					draw_string(font, Vector2(slx, sly), SAT_ISLAND_LABELS[si], HORIZONTAL_ALIGNMENT_LEFT, 26.0, 9, Color(0.56, 0.98, 0.68, 0.94))

		# Live maritime contacts (Island, DK1/15, HQ-571, Kilo 636, Fishing Lock, SAR, Rig, Oil HQ, FSO, PSV, HQ-179)
		for i in range(_contact_positions.size()):
			var wp: Vector2 = _contact_positions[i]
			var off := (wp - ship_pos) * sc
			if off.length() <= r - 4.0:
				var pt := c + off
				var col: Color = CONTACT_COLORS[i]
				draw_circle(pt, CONTACT_RADII[i], col)
				if i == 10:
					draw_arc(pt, CONTACT_RADII[i] + 1.8, 0.0, TAU, 16, Color(1.0, 0.94, 0.56, 0.86), 1.1, true)
				var lbl: String = CONTACT_LABELS[i]
				if not lbl.is_empty() and font != null:
					var lbl_w := 40.0 if i == 10 else 32.0
					var lx := clampf(pt.x + 4.0 if pt.x <= c.x + 10.0 else pt.x - lbl_w * 0.78, 5.0, maxf(5.0, size.x - lbl_w))
					var ly := clampf(pt.y + 3.5, 12.0, maxf(12.0, size.y - 5.0))
					draw_string(font, Vector2(lx, ly), lbl, HORIZONTAL_ALIGNMENT_LEFT, lbl_w, 10, col)

		# Yellow GPS Pin (edge-clamped with directional arrow when outside 2200m radar range!)
		if gps_active:
			var g_off := (gps_pos - ship_pos) * sc
			var g_len := g_off.length()
			var g_col := Color(1.0, 0.88, 0.24, 0.98)
			if g_len <= r - 5.0:
				var gpt := c + g_off
				draw_line(c, gpt, Color(1.0, 0.86, 0.24, 0.42), 1.1, true)
				draw_circle(gpt, 3.4, g_col)
				draw_arc(gpt, 5.4, 0.0, TAU, 16, Color(1.0, 0.95, 0.62, 0.85), 1.2, true)
			elif g_len > 0.001:
				var g_dir := g_off / g_len
				var g_perp := Vector2(-g_dir.y, g_dir.x)
				var tip := c + g_dir * (r - 1.5)
				var base_c := c + g_dir * (r - 8.5)
				_gps_arrow[0] = tip
				_gps_arrow[1] = base_c + g_perp * 3.8
				_gps_arrow[2] = base_c - g_perp * 3.8
				draw_colored_polygon(_gps_arrow, g_col)

		# C4ISR Intrusion Targets (BOGEY-SEA / BOGEY-AIR / BOGEY-RIG) as pulsing red blips!
		if _intruder_count > 0:
			var pulse_phase := _pulse_time if _pulse_time > 0.0 else (sweep_ang * 4.0)
			var pulse := 0.52 + 0.48 * sin(pulse_phase * 7.5)
			var red_fill := Color(1.0, 0.20, 0.16, 0.68 + 0.32 * pulse)
			var red_halo := Color(1.0, 0.36, 0.28, 0.80 * (1.0 - pulse * 0.45))
			for ii: int in range(_intruder_count):
				var ioff := (_intruder_positions[ii] - ship_pos) * sc
				var ilen := ioff.length()
				var is_air := (_intruder_is_air[ii] == 1)
				if ilen <= r - 4.5:
					var ipt := c + ioff
					if is_air:
						var s := 3.6 + 0.8 * pulse
						_air_tri[0] = ipt + Vector2(0.0, -s)
						_air_tri[1] = ipt + Vector2(s * 0.9, s * 0.75)
						_air_tri[2] = ipt + Vector2(-s * 0.9, s * 0.75)
						draw_colored_polygon(_air_tri, red_fill)
					else:
						draw_circle(ipt, 3.0 + 0.9 * pulse, red_fill)
					draw_arc(ipt, 5.2 + 2.0 * (1.0 - pulse), 0.0, TAU, 14, red_halo, 1.2, true)
				elif ilen > 0.001:
					var idir := ioff / ilen
					var ept := c + idir * (r - 4.0)
					draw_circle(ept, 2.8 + 0.7 * pulse, red_fill)
					draw_arc(ept, 4.6 + 1.4 * (1.0 - pulse), 0.0, TAU, 12, red_halo, 1.1, true)

		# Own-ship center marker + heading vector tick
		var h_rad := deg_to_rad(ship_heading_deg)
		var h_dir := Vector2(sin(h_rad), -cos(h_rad))
		draw_line(c, c + h_dir * 12.0, Color(1.0, 0.90, 0.46, 0.95), 1.8, true)
		draw_circle(c, 3.2, Color(0.98, 0.99, 1.0))
		draw_arc(c, r, 0.0, TAU, 44, Color(0.32, 0.86, 0.98, 0.84), 1.8, true)


# ==============================================================================
# 5. RUDDER HELM CONTROL (Multi-Touch Slider + PORT / GIỮA 0° / STBD Quick Helm)
# ==============================================================================
class RudderHelmControl extends Control:
	signal rudder_changed(rudder_norm: float)

	var rudder_target: float = 0.0    # Commanded helm in [-1.0 (Port -35 deg) .. +1.0 (Stbd +35 deg)]
	var rudder_actual: float = 0.0    # Live smoothed vessel rudder for feedback bar
	var heel_deg: float = 0.0
	var drift_deg: float = 0.0
	var max_rudder_deg: float = 35.0
	var accent_color: Color = Color(0.34, 0.92, 1.0)

	var _active_touch_idx: int = -1
	var _mouse_active: bool = false
	var _hold_zone: int = 0           # -1 = PORT btn, 0 = none/center, +1 = STBD btn, 2 = slider drag
	var _last_emitted: float = 0.0
	var _last_drawn_actual: float = -999.0
	var _last_drawn_heel: float = -999.0
	var _last_drawn_drift: float = -999.0
	var _tri_left: PackedVector2Array = PackedVector2Array()
	var _tri_right: PackedVector2Array = PackedVector2Array()

	func _init() -> void:
		custom_minimum_size = Vector2(240.0, 102.0)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_tri_left.resize(3)
		_tri_right.resize(3)

	func set_compact_size(w: float, h: float) -> void:
		custom_minimum_size = Vector2(maxf(w, 152.0), maxf(h, 78.0))
		queue_redraw()

	func is_user_dragging() -> bool:
		return _active_touch_idx != -1 or _mouse_active or _hold_zone != 0

	func set_rudder_target_silent(val: float) -> void:
		if is_user_dragging():
			return
		var clamped := clampf(val, -1.0, 1.0)
		if absf(clamped - rudder_target) >= 0.005:
			rudder_target = clamped
			_last_emitted = clamped
			queue_redraw()

	func _slider_split_y() -> float:
		return 34.0 if size.y < 96.0 else 44.0

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			reset_rudder(true)

	func reset_rudder(emit_zero: bool = true) -> void:
		_active_touch_idx = -1
		_mouse_active = false
		_hold_zone = 0
		rudder_target = 0.0
		if emit_zero and absf(_last_emitted) > 0.001:
			_last_emitted = 0.0
			rudder_changed.emit(0.0)
		else:
			_last_emitted = 0.0
		queue_redraw()

	func set_actual_rudder(actual_norm: float, live_heel_deg: float = 0.0, live_drift_deg: float = 0.0) -> void:
		var cr := clampf(actual_norm, -1.0, 1.0)
		var ch := clampf(live_heel_deg, -25.0, 25.0)
		var cd := clampf(live_drift_deg, -45.0, 45.0)
		var drift_vis_changed := (absf(cd) >= 1.5) != (absf(_last_drawn_drift) >= 1.5)
		if absf(cr - _last_drawn_actual) >= 0.01 or absf(ch - _last_drawn_heel) >= 0.10 or absf(cd - _last_drawn_drift) >= 0.25 or drift_vis_changed:
			rudder_actual = cr
			heel_deg = ch
			drift_deg = cd
			_last_drawn_actual = cr
			_last_drawn_heel = ch
			_last_drawn_drift = cd
			queue_redraw()

	func _emit_if_changed(force: bool = false) -> void:
		if force or absf(rudder_target - _last_emitted) >= 0.01 or (rudder_target == 0.0 and _last_emitted != 0.0):
			_last_emitted = rudder_target
			rudder_changed.emit(rudder_target)

	func _x_to_slider_val(local_x: float) -> float:
		var track_l := 12.0
		var track_r := maxf(size.x - 12.0, track_l + 20.0)
		var norm := clampf(((local_x - track_l) / (track_r - track_l)) * 2.0 - 1.0, -1.0, 1.0)
		if absf(norm) < 0.07:
			return 0.0
		return norm

	func _play_click() -> void:
		if AudioManager != null and AudioManager.has_method("play_ui_click"):
			AudioManager.call("play_ui_click")

	func _begin_pointer(local_pos: Vector2) -> void:
		var w := maxf(size.x, 120.0)
		var b_split_l := w * 0.35
		var b_split_r := w * 0.65
		var split_y := _slider_split_y()
		if local_pos.y <= split_y:
			_hold_zone = 2
			rudder_target = _x_to_slider_val(local_pos.x)
			_emit_if_changed(true)
			_play_click()
		elif local_pos.x < b_split_l:
			_hold_zone = -1
			rudder_target = clampf(rudder_target - 0.16, -1.0, 1.0)
			_emit_if_changed(true)
			_play_click()
		elif local_pos.x <= b_split_r:
			_hold_zone = 0
			rudder_target = 0.0
			_emit_if_changed(true)
			_play_click()
		else:
			_hold_zone = 1
			rudder_target = clampf(rudder_target + 0.16, -1.0, 1.0)
			_emit_if_changed(true)
			_play_click()
		queue_redraw()

	func _move_pointer(local_pos: Vector2) -> void:
		if _hold_zone == 2:
			rudder_target = _x_to_slider_val(local_pos.x)
			_emit_if_changed(false)
			queue_redraw()
			return
		var w := maxf(size.x, 120.0)
		var b_split_l := w * 0.35
		var b_split_r := w * 0.65
		var split_y := _slider_split_y()
		if local_pos.y <= split_y and local_pos.y >= -18.0:
			_hold_zone = 2
			rudder_target = _x_to_slider_val(local_pos.x)
			_emit_if_changed(false)
			queue_redraw()
		elif local_pos.x < b_split_l:
			_hold_zone = -1
			queue_redraw()
		elif local_pos.x <= b_split_r:
			if _hold_zone != 0:
				_hold_zone = 0
				rudder_target = 0.0
				_emit_if_changed(true)
				queue_redraw()
		else:
			_hold_zone = 1
			queue_redraw()

	func _end_pointer() -> void:
		_hold_zone = 0
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		if GameState != null and GameState.is_gameplay_input_blocked():
			if _active_touch_idx != -1 or _mouse_active or _hold_zone != 0:
				_active_touch_idx = -1
				_mouse_active = false
				_hold_zone = 0
				queue_redraw()
			return
		if _hold_zone == -1 or _hold_zone == 1:
			var next_v := clampf(rudder_target + float(_hold_zone) * 1.35 * delta, -1.0, 1.0)
			if absf(next_v - rudder_target) > 0.0001:
				rudder_target = next_v
				_emit_if_changed(false)
				queue_redraw()

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if GameState != null and GameState.is_gameplay_input_blocked():
			return
		if event is InputEventScreenTouch:
			var st := event as InputEventScreenTouch
			if st.device == InputEvent.DEVICE_ID_EMULATION:
				return
			var rect := get_global_rect()
			if st.pressed:
				if _active_touch_idx == -1 and rect.has_point(st.position):
					_active_touch_idx = st.index
					_begin_pointer(st.position - rect.position)
					get_viewport().set_input_as_handled()
			elif st.index == _active_touch_idx:
				_active_touch_idx = -1
				_end_pointer()
				get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag:
			var sd := event as InputEventScreenDrag
			if sd.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if sd.index == _active_touch_idx:
				_move_pointer(sd.position - get_global_rect().position)
				get_viewport().set_input_as_handled()
		elif _mouse_active and event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device != InputEvent.DEVICE_ID_EMULATION and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_mouse_active = false
				_end_pointer()
				get_viewport().set_input_as_handled()
		elif _mouse_active and event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != InputEvent.DEVICE_ID_EMULATION:
				if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
					_mouse_active = false
					_end_pointer()
				else:
					_move_pointer(mm.position - get_global_rect().position)
					get_viewport().set_input_as_handled()

	func _gui_input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			return
		if GameState != null and GameState.is_gameplay_input_blocked():
			return
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.device == InputEvent.DEVICE_ID_EMULATION:
				return
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_mouse_active = true
				_begin_pointer(mb.position)
				accept_event()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 100.0 or h < 60.0:
			return
		var font := ThemeDB.fallback_font
		var compact_h := h < 96.0
		var compact_w := w < 200.0
		var hdr_fs := 10 if compact_w else 12
		var hdr_y := 13.0 if compact_h else 15.0

		# Main translucent naval glass panel
		draw_rect(Rect2(0.0, 0.0, w, h), TacticalHUDWidgets.GLASS_BG, true)
		draw_rect(Rect2(0.0, 0.0, w, h), Color(accent_color.r, accent_color.g, accent_color.b, 0.72), false, 1.0)

		# Top telemetry header: Rudder Angle (-35..+35 deg) & Vessel Heel
		var disp_val := rudder_target if absf(rudder_target) > 0.01 else rudder_actual
		var deg_val := disp_val * max_rudder_deg
		var col_port := Color(1.0, 0.48, 0.38)
		var col_stbd := Color(0.30, 0.96, 0.72)
		var col_mid := Color(0.96, 0.99, 1.0)
		var angle_col := col_mid if absf(deg_val) < 1.0 else (col_port if deg_val < 0.0 else col_stbd)

		if font != null:
			var show_drift := absf(drift_deg) >= 1.5
			var drift_s := ("TR %d°" if w < 192.0 else "TRƯỢT %d°") % int(round(absf(drift_deg)))
			var left_s := drift_s if show_drift else ("LÁI" if w < 228.0 else "BÁNH LÁI")
			var left_col := (Color(1.0, 0.84, 0.36) if absf(drift_deg) >= 8.0 else Color(0.46, 0.96, 1.0)) if show_drift else Color(0.72, 0.92, 1.0, 0.90)
			var heel_s := "%+.1f°" % heel_deg if w < 228.0 else "NGH %+.1f°" % heel_deg
			var heel_col := Color(1.0, 0.86, 0.38) if absf(heel_deg) >= 1.2 else Color(0.72, 0.90, 0.98, 0.85)

			var ang_txt := "GIỮA 0°"
			if deg_val <= -1.0:
				ang_txt = "TRÁI -%02d°" % int(round(absf(deg_val)))
			elif deg_val >= 1.0:
				ang_txt = "PHẢI +%02d°" % int(round(absf(deg_val)))

			var left_w := font.get_string_size(left_s, HORIZONTAL_ALIGNMENT_LEFT, -1, hdr_fs).x
			var right_w := font.get_string_size(heel_s, HORIZONTAL_ALIGNMENT_LEFT, -1, hdr_fs).x
			var mid_x := 6.0 + left_w + 4.0
			var mid_w := (w - 6.0 - right_w - 4.0) - mid_x
			if mid_w >= 24.0 and font.get_string_size(ang_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, hdr_fs).x > mid_w:
				if deg_val <= -1.0:
					ang_txt = "T-%02d°" % int(round(absf(deg_val)))
				elif deg_val >= 1.0:
					ang_txt = "P+%02d°" % int(round(absf(deg_val)))
				else:
					ang_txt = "0°"

			draw_string(font, Vector2(6.0, hdr_y), left_s, HORIZONTAL_ALIGNMENT_LEFT, left_w + 4.0, hdr_fs, left_col)
			if mid_w >= 24.0:
				draw_string(font, Vector2(mid_x, hdr_y), ang_txt, HORIZONTAL_ALIGNMENT_CENTER, mid_w, hdr_fs, angle_col)
			draw_string(font, Vector2(w - 6.0 - right_w - 2.0, hdr_y), heel_s, HORIZONTAL_ALIGNMENT_RIGHT, right_w + 2.0, hdr_fs, heel_col)

		# Interactive horizontal Rudder Slider Track (adapts cleanly to compact height)
		var track_l := 10.0 if compact_w else 12.0
		var track_r := w - track_l
		var track_w := maxf(track_r - track_l, 20.0)
		var track_cx := track_l + track_w * 0.5
		var track_y := 20.0 if compact_h else 25.0
		var track_h := 8.0 if compact_h else 10.0

		draw_rect(Rect2(track_l, track_y, track_w, track_h), Color(0.01, 0.04, 0.08, 0.94), true)
		draw_rect(Rect2(track_l, track_y, track_w * 0.5, track_h), Color(1.0, 0.42, 0.36, 0.20), true)
		draw_rect(Rect2(track_cx, track_y, track_w * 0.5, track_h), Color(0.28, 0.94, 0.68, 0.20), true)
		draw_rect(Rect2(track_l, track_y, track_w, track_h), Color(0.34, 0.76, 0.90, 0.42), false, 1.0)

		# Live actual rudder sweep bar from center
		var actual_x := track_cx + rudder_actual * (track_w * 0.5)
		if absf(actual_x - track_cx) > 1.0:
			var fill_c := col_port if rudder_actual < 0.0 else col_stbd
			draw_rect(Rect2(minf(track_cx, actual_x), track_y + 1.5, absf(actual_x - track_cx), track_h - 3.0), Color(fill_c.r, fill_c.g, fill_c.b, 0.85), true)

		# Tick marks (-35, -17.5, 0, +17.5, +35)
		for frac: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var tx := track_cx + frac * (track_w * 0.5)
			var is_zero := (frac == 0.0)
			draw_line(Vector2(tx, track_y - 2.0), Vector2(tx, track_y + track_h + 2.0), Color(0.95, 0.99, 1.0, 0.85 if is_zero else 0.40), 1.6 if is_zero else 1.0)

		# Draggable brass/cyan rudder command thumb
		var target_x := track_cx + rudder_target * (track_w * 0.5)
		var thumb_hw := 6.0 if compact_w else 7.0
		var thumb_rect := Rect2(target_x - thumb_hw, track_y - 3.0, thumb_hw * 2.0, track_h + 6.0)
		var thumb_col := Color(0.98, 0.86, 0.38) if _hold_zone == 2 else angle_col
		draw_rect(thumb_rect, Color(0.06, 0.18, 0.28, 0.98), true)
		draw_rect(thumb_rect, thumb_col, false, 1.8)
		draw_line(Vector2(target_x, track_y - 1.0), Vector2(target_x, track_y + track_h + 1.0), Color(0.98, 0.99, 1.0, 0.92), 1.5)

		# Bottom row: 3 quick-touch buttons (TRÁI PORT | GIỮA 0° | PHẢI STBD) — strictly bounded inside h (0px overflow!)
		var pad := 4.0
		var gap := 3.0 if compact_w else 4.0
		var btn_y := (track_y + track_h + 7.0) if compact_h else 46.0
		var btn_h := maxf(h - btn_y - pad, 34.0)
		var usable_w := w - pad * 2.0 - gap * 2.0
		var w_side := usable_w * 0.35
		var w_mid := usable_w - w_side * 2.0

		var r_left := Rect2(pad, btn_y, w_side, btn_h)
		var r_mid := Rect2(pad + w_side + gap, btn_y, w_mid, btn_h)
		var r_right := Rect2(pad + w_side + gap + w_mid + gap, btn_y, w_side, btn_h)

		var btn_fs := 10 if (compact_w or compact_h) else 12
		var sub_fs := 10 if (compact_w or compact_h) else 11
		var y_l1 := btn_y + btn_h * 0.44
		var y_l2 := btn_y + btn_h * 0.82
		var tri_h := 4.0 if compact_w else 5.0
		var tri_in := 8.0 if compact_w else 11.0
		var txt_in := 14.0 if compact_w else 18.0

		# Left Button: PORT / TRÁI
		var l_active := (_hold_zone == -1) or (rudder_target < -0.05)
		draw_rect(r_left, Color(0.34, 0.11, 0.12, 0.92) if _hold_zone == -1 else Color(0.14, 0.08, 0.10, 0.88), true)
		draw_rect(r_left, col_port if l_active else Color(col_port.r, col_port.g, col_port.b, 0.55), false, 1.6 if _hold_zone == -1 else 1.0)
		var la_cy := r_left.position.y + btn_h * 0.35
		var la_x := r_left.position.x + tri_in
		_tri_left[0] = Vector2(la_x - tri_h * 0.9, la_cy)
		_tri_left[1] = Vector2(la_x + tri_h * 0.7, la_cy - tri_h)
		_tri_left[2] = Vector2(la_x + tri_h * 0.7, la_cy + tri_h)
		draw_colored_polygon(_tri_left, col_port)
		if font != null:
			draw_string(font, Vector2(r_left.position.x + txt_in, y_l1), "TRÁI", HORIZONTAL_ALIGNMENT_LEFT, maxf(w_side - txt_in - 2.0, 16.0), btn_fs, Color(1.0, 0.94, 0.92))
			draw_string(font, Vector2(r_left.position.x, y_l2), "PORT", HORIZONTAL_ALIGNMENT_CENTER, w_side, sub_fs, Color(1.0, 0.72, 0.64, 0.90))

		# Center Button: GIỮA 0° (instant midships!)
		var m_centered := absf(rudder_target) < 0.02
		draw_rect(r_mid, Color(0.18, 0.15, 0.05, 0.92) if m_centered else Color(0.05, 0.14, 0.22, 0.90), true)
		draw_rect(r_mid, TacticalHUDWidgets.BORDER_BRASS if m_centered else Color(accent_color.r, accent_color.g, accent_color.b, 0.65), false, 1.5 if m_centered else 1.0)
		if font != null:
			draw_string(font, Vector2(r_mid.position.x, y_l1), "GIỮA", HORIZONTAL_ALIGNMENT_CENTER, w_mid, btn_fs, Color(1.0, 0.94, 0.64) if m_centered else Color(0.92, 0.98, 1.0))
			draw_string(font, Vector2(r_mid.position.x, y_l2), "0°", HORIZONTAL_ALIGNMENT_CENTER, w_mid, sub_fs, Color(1.0, 0.88, 0.42) if m_centered else Color(0.68, 0.90, 0.98))

		# Right Button: STBD / PHẢI
		var r_active := (_hold_zone == 1) or (rudder_target > 0.05)
		draw_rect(r_right, Color(0.06, 0.30, 0.24, 0.92) if _hold_zone == 1 else Color(0.05, 0.16, 0.16, 0.88), true)
		draw_rect(r_right, col_stbd if r_active else Color(col_stbd.r, col_stbd.g, col_stbd.b, 0.55), false, 1.6 if _hold_zone == 1 else 1.0)
		var ra_cy := r_right.position.y + btn_h * 0.35
		var ra_x := r_right.position.x + r_right.size.x - tri_in
		_tri_right[0] = Vector2(ra_x + tri_h * 0.9, ra_cy)
		_tri_right[1] = Vector2(ra_x - tri_h * 0.7, ra_cy - tri_h)
		_tri_right[2] = Vector2(ra_x - tri_h * 0.7, ra_cy + tri_h)
		draw_colored_polygon(_tri_right, col_stbd)
		if font != null:
			draw_string(font, Vector2(r_right.position.x + 2.0, y_l1), "PHẢI", HORIZONTAL_ALIGNMENT_RIGHT, maxf(w_side - txt_in - 2.0, 16.0), btn_fs, Color(0.92, 1.0, 0.96))
			draw_string(font, Vector2(r_right.position.x, y_l2), "STBD", HORIZONTAL_ALIGNMENT_CENTER, w_side, sub_fs, Color(0.56, 0.98, 0.82, 0.90))
