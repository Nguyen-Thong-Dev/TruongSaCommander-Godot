extends CanvasLayer
class_name UAVPilotHUD

## V5.0 Wave 4 — Tactical Dual UAV-01 / Commander Flycam Pilot Cockpit HUD
## - Modern Naval Glass (<14% footprint), 100% vector UIIcons (zero emojis!)
## - Dual HUD Modes:
##   * "uav"   : UAV-01 Trinh Sát Biển Đảo (Tự Lái / Tuần Tra / Về Đảo · Exit: Rời Ghế)
##   * "drone" : Commander Personal Flycam (Tự Lái / Orbit Thủ Trưởng / Toàn Cảnh Đảo / RTH Thu Hồi · Exit: Thu Hồi)
## - Top-Center HeadingTapeControl + Electro-Optical / Infrared Crosshair Reticle
## - Compact ALT / SPD / DIST / BAT telemetry + live status pill
## - Built-in iPhone Multi-Touch Flight Controls (left floating virtual stick + right +ALT/-ALT rail + open-screen look drag)
## - Strict iPhone 19.5:9 Safe-Area & zero overlap across 844x390, 1280x720, and 1560x720

signal camera_mode_selected(mode_id: String)
signal zoom_selected(zoom_mult: float)
signal flight_mode_selected(mode_id: String)
signal photo_requested
signal tag_target_requested
signal exit_uav_pressed
signal touch_flight_input(move_xy: Vector2, vertical_input: float, look_delta_px: Vector2)


class UAVReticleControl extends Control:
	var _corner_signs: PackedFloat32Array = PackedFloat32Array([-1.0, 1.0])
	var cam_mode: String = "tpp" # "tpp" | "eo" | "ir"
	var hud_mode: String = "uav" # "uav" | "drone"
	var zoom_mult: float = 1.0
	var alt_m: float = 65.0
	var spd_kmh: float = 0.0
	var pitch_deg: float = 0.0
	var tag_banner: String = ""
	var c4isr_net: Node = null
	var safe_left_x: float = 82.0
	var safe_right_x: float = 1100.0
	var safe_top_y: float = 64.0
	var safe_bot_y: float = 648.0
	var _caret_pts: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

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

		# Subtle IR thermal edge tint when in IR mode
		if is_ir:
			draw_rect(Rect2(0.0, 0.0, w, h), Color(0.18, 0.08, 0.01, 0.10), true)

		# Live EO/IR C4ISR Target Tracking Boxes & Off-Screen Bearing Carets (0 3D DC, zero-alloc!)
		if hud_mode == "uav" and c4isr_net != null and is_instance_valid(c4isr_net) and c4isr_net.has_method("get_c4isr_snapshot"):
			var vp := get_viewport()
			var cam := vp.get_camera_3d() if vp != null else null
			if cam != null:
				var snap_v: Variant = c4isr_net.call("get_c4isr_snapshot")
				if snap_v is Dictionary:
					var tracks_v: Variant = (snap_v as Dictionary).get("active_tracks", [])
					if tracks_v is Array:
						var cam_xf := cam.global_transform
						var cam_pos := cam_xf.origin
						var cam_fwd := -cam_xf.basis.z
						var cam_right := cam_xf.basis.x
						for tr_v: Variant in (tracks_v as Array):
							if not (tr_v is Dictionary):
								continue
							var tr := tr_v as Dictionary
							var tp: Vector3 = tr.get("pos", Vector3.ZERO) as Vector3
							var iff_s := str(tr.get("iff", "UNKNOWN"))
							var tcol := Color(1.0, 0.28, 0.22, 0.94) if iff_s == "HOSTILE" else (Color(0.30, 1.0, 0.56, 0.92) if iff_s == "CIVIL_SAFE" else Color(1.0, 0.82, 0.22, 0.94))
							var dist_m := roundi(cam_pos.distance_to(tp))
							var cs := str(tr.get("callsign", "TRK")).left(9)
							var behind := cam.is_position_behind(tp)
							var sp := cam.unproject_position(tp) if not behind else Vector2(-9999.0, -9999.0)
							var on_screen := (not behind) and sp.x >= 56.0 and sp.x <= w - 56.0 and sp.y >= 56.0 and sp.y <= h - 56.0
							if on_screen:
								var bsz := 14.0
								draw_rect(Rect2(sp - Vector2(bsz, bsz), Vector2(bsz * 2.0, bsz * 2.0)), tcol, false, 1.8)
								draw_line(sp - Vector2(bsz + 5.0, 0.0), sp - Vector2(bsz - 2.0, 0.0), tcol, 1.4)
								draw_line(sp + Vector2(bsz - 2.0, 0.0), sp + Vector2(bsz + 5.0, 0.0), tcol, 1.4)
								if font != null:
									var lbl := "%s · %dm" % [cs, dist_m]
									var lw := font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
									var box_w := maxf(96.0, ceilf(lw) + 10.0)
									var bx := clampf(sp.x - box_w * 0.5, 4.0, w - box_w - 4.0)
									draw_rect(Rect2(bx, sp.y - bsz - 18.0, box_w, 15.0), Color(0.02, 0.08, 0.14, 0.72), true)
									draw_string(font, Vector2(bx + 5.0, sp.y - bsz - 6.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, box_w - 6.0, 11, tcol)
							else:
								var to_t := (tp - cam_pos).normalized()
								var dx_r := cam_right.dot(to_t)
								var dy_u := -cam_xf.basis.y.dot(to_t)
								if cam_fwd.dot(to_t) < 0.0:
									dx_r = 1.0 if dx_r >= 0.0 else -1.0
								var dir2 := Vector2(dx_r, dy_u)
								if dir2.length_squared() < 0.001:
									dir2 = Vector2(0.0, -1.0)
								dir2 = dir2.normalized()
								var lim_l := clampf(safe_left_x, 12.0, w * 0.45)
								var lim_r := clampf(safe_right_x, w * 0.55, w - 12.0)
								var lim_t := clampf(safe_top_y, 44.0, h * 0.45)
								var lim_b := clampf(safe_bot_y, h * 0.55, h - 44.0)
								var edge_r := minf((lim_r - lim_l) * 0.42, (lim_b - lim_t) * 0.42)
								var ep := c + dir2 * edge_r
								ep.x = clampf(ep.x, lim_l + 14.0, maxf(lim_l + 14.0, lim_r - 14.0))
								ep.y = clampf(ep.y, lim_t + 12.0, maxf(lim_t + 12.0, lim_b - 28.0))
								var perp := Vector2(-dir2.y, dir2.x)
								_caret_pts[0] = ep + dir2 * 10.0
								_caret_pts[1] = ep - dir2 * 4.0 + perp * 6.0
								_caret_pts[2] = ep - dir2 * 4.0 - perp * 6.0
								draw_colored_polygon(_caret_pts, tcol)
								if font != null:
									var elbl := "%s %dm" % [cs, dist_m]
									var elw := font.get_string_size(elbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
									var ebox_w := maxf(100.0, ceilf(elw) + 10.0)
									var max_ebx := maxf(lim_l, lim_r - ebox_w)
									var ebx := clampf(ep.x - ebox_w * 0.5, lim_l, max_ebx)
									draw_rect(Rect2(ebx, ep.y + 8.0, ebox_w, 15.0), Color(0.02, 0.08, 0.14, 0.76), true)
									draw_string(font, Vector2(ebx + 5.0, ep.y + 19.0), elbl, HORIZONTAL_ALIGNMENT_LEFT, ebox_w - 6.0, 10, tcol)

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
			for sx: float in _corner_signs:
				for sy: float in _corner_signs:
					var corner := c + Vector2(sx * bw, sy * bh)
					draw_line(corner, corner - Vector2(sx * cl, 0.0), ret_col, 1.8, true)
					draw_line(corner, corner - Vector2(0.0, sy * cl), ret_col, 1.8, true)

			# Subtle pitch horizon bars
			var py_off := clampf(pitch_deg * 1.4, -36.0, 36.0)
			draw_line(c + Vector2(-58.0, py_off), c + Vector2(-34.0, py_off), Color(ret_col.r, ret_col.g, ret_col.b, 0.52), 1.2, true)
			draw_line(c + Vector2(34.0, py_off), c + Vector2(58.0, py_off), Color(ret_col.r, ret_col.g, ret_col.b, 0.52), 1.2, true)

			if font != null:
				var sensor_tag := "IR-FLIR · %.0fx" % zoom_mult if is_ir else "EO-OPT · %.0fx" % zoom_mult
				draw_rect(Rect2(c.x - bw + 3.0, c.y - bh + 3.0, 96.0, 17.0), Color(0.02, 0.08, 0.14, 0.62), true)
				draw_string(font, c + Vector2(-bw + 7.0, -bh + 15.0), sensor_tag, HORIZONTAL_ALIGNMENT_LEFT, 92.0, 12, ret_col)
				if hud_mode == "uav":
					var b_txt := tag_banner if not tag_banner.is_empty() else "[T] ĐÁNH DẤU & TRUYỀN MỤC TIÊU -> HẦM/HQ"
					var b_col := Color(0.42, 1.0, 0.68, 0.98) if not tag_banner.is_empty() else Color(1.0, 0.92, 0.46, 0.96)
					draw_rect(Rect2(c.x - bw + 3.0, c.y + bh - 19.0, bw * 2.0 - 6.0, 17.0), Color(0.02, 0.08, 0.14, 0.70), true)
					draw_string(font, c + Vector2(-bw + 8.0, bh - 6.0), b_txt, HORIZONTAL_ALIGNMENT_LEFT, bw * 2.0 - 16.0, 11, b_col)


const STICK_DEADZONE: float = 0.08
var _stick_cardinals: PackedVector2Array = PackedVector2Array([
	Vector2(0.0, -1.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0), Vector2(1.0, 0.0)
])

var _uav_ref: Node = null
var _hud_mode: String = "uav" # "uav" | "drone"
var _hud_active: bool = false
var _hidden_for_capture: bool = false

var _safe_root: Control = null
var _reticle: UAVReticleControl = null
var _touch_overlay: Control = null
var _heading_tape: TacticalHUDWidgets.HeadingTapeControl = null

var _top_left_vb: VBoxContainer = null
var _top_pill: PanelContainer = null
var _ico_callsign: TextureRect = null
var _lbl_callsign: Label = null
var _lbl_bat: Label = null
var _status_pill: PanelContainer = null
var _lbl_status: Label = null

var _top_right_hb: HBoxContainer = null
var _btn_photo: Button = null
var _btn_exit: Button = null

var _tel_panel: PanelContainer = null
var _lbl_alt: Label = null
var _lbl_spd: Label = null
var _lbl_dist: Label = null

var _right_rails_hb: HBoxContainer = null
var _alt_vb: VBoxContainer = null
var _btn_alt_up: Button = null
var _btn_alt_down: Button = null
var _btn_tag_target: Button = null
var _zoom_vb: VBoxContainer = null

var _bot_hb: HBoxContainer = null
var _cam_hb: HBoxContainer = null
var _mode_hb: HBoxContainer = null

var _cam_btns: Dictionary = {}    # "tpp"/"eo"/"ir" -> Button
var _zoom_btns: Dictionary = {}   # "1x"/"2x"/"4x" -> Button
var _mode_btns: Dictionary = {}   # mode_id -> Button

var _cur_cam_mode: String = "tpp"
var _cur_zoom: float = 1.0
var _cur_flight_mode: String = "manual"
var _is_compact_layout: bool = false
var _update_timer: float = 0.0
var _reticle_redraw_accum: float = 0.0
var _c4isr_lookup_accum: float = 1.0
var _last_hl_cam: String = ""
var _last_hl_zoom: float = -1.0
var _last_hl_mode: String = ""
var _last_hl_alt_up: bool = false
var _last_hl_alt_down: bool = false
var _hl_dirty: bool = true

# Multi-touch virtual flight stick + altitude hold + open-screen look drag state
var _stick_radius: float = 54.0
var _stick_default_center: Vector2 = Vector2(88.0, 632.0)
var _stick_origin: Vector2 = Vector2(88.0, 632.0)
var _stick_knob: Vector2 = Vector2(88.0, 632.0)
var _stick_touch_id: int = -1
var _look_touch_id: int = -1
var _alt_up_touch_id: int = -1
var _alt_down_touch_id: int = -1
var _tag_touch_id: int = -1
var _tag_last_touch_ms: int = -1000
var _c4isr_ref: Node = null
var _mouse_stick_active: bool = false
var _mouse_look_active: bool = false
var _mouse_look_pos: Vector2 = Vector2.ZERO
var _touch_seen: bool = false
var _alt_up_held: bool = false
var _alt_down_held: bool = false
var _move_xy: Vector2 = Vector2.ZERO
var _vert_input: float = 0.0

var _style_glass: StyleBoxFlat = null
var _style_status_pill: StyleBoxFlat = null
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
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.connect(_apply_safe_area)
	if GameState != null and not GameState.settings_changed.is_connected(_on_settings_changed):
		GameState.settings_changed.connect(_on_settings_changed)
	_apply_safe_area()


func _exit_tree() -> void:
	var vp := get_viewport()
	if vp != null and vp.size_changed.is_connected(_apply_safe_area):
		vp.size_changed.disconnect(_apply_safe_area)
	if GameState != null and GameState.settings_changed.is_connected(_on_settings_changed):
		GameState.settings_changed.disconnect(_on_settings_changed)
	_uav_ref = null
	_c4isr_ref = null
	if _reticle != null:
		_reticle.c4isr_net = null
	_cam_btns.clear()
	_zoom_btns.clear()
	_mode_btns.clear()


func _on_settings_changed() -> void:
	_apply_safe_area()
	_sync_touch_controls_visibility()


func _init_styles() -> void:
	_style_glass = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 12, 10.0, 5.0, 1
	)
	_style_status_pill = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG_DARK, Color(0.28, 0.88, 0.82, 0.56), 9, 8.0, 3.0, 1
	)
	_style_btn = TacticalHUDWidgets.make_glass_style(
		TacticalHUDWidgets.GLASS_BG, TacticalHUDWidgets.BORDER_CYAN, 10, 7.0, 5.0, 1
	)
	_style_active = TacticalHUDWidgets.make_glass_style(
		Color(0.06, 0.34, 0.42, 0.92), Color(0.36, 0.98, 0.86, 0.96), 10, 7.0, 5.0, 1
	)
	_style_gold = TacticalHUDWidgets.make_glass_style(
		Color(0.20, 0.14, 0.04, 0.92), TacticalHUDWidgets.BORDER_BRASS, 10, 7.0, 5.0, 1
	)
	_style_danger = TacticalHUDWidgets.make_glass_style(
		Color(0.32, 0.09, 0.11, 0.90), TacticalHUDWidgets.BORDER_DANGER, 10, 8.0, 5.0, 1
	)
	_style_pressed = TacticalHUDWidgets.make_glass_style(
		Color(0.14, 0.44, 0.56, 0.96), Color(0.84, 0.98, 1.0, 0.98), 10, 7.0, 5.0, 1
	)


func _build_ui() -> void:
	# Optical crosshair spans entire viewport cleanly (MOUSE_FILTER_IGNORE)
	_reticle = UAVReticleControl.new()
	_reticle.name = "UAVReticle"
	_reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_reticle)

	# Full-viewport virtual flight stick & touch indicator overlay (MOUSE_FILTER_IGNORE)
	_touch_overlay = Control.new()
	_touch_overlay.name = "UAVTouchFlightOverlay"
	_touch_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_overlay.draw.connect(_draw_virtual_flight_stick)
	add_child(_touch_overlay)

	_safe_root = Control.new()
	_safe_root.name = "SafeRoot"
	_safe_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_root)

	# 1. Top-Left Stack: Callsign/Battery Pill + Compact Status Text Pill
	_top_left_vb = VBoxContainer.new()
	_top_left_vb.name = "TopLeftStatusStack"
	_top_left_vb.anchor_left = 0.0
	_top_left_vb.anchor_top = 0.0
	_top_left_vb.anchor_right = 0.0
	_top_left_vb.anchor_bottom = 0.0
	_top_left_vb.offset_left = 0.0
	_top_left_vb.offset_top = 0.0
	_top_left_vb.offset_right = 310.0
	_top_left_vb.offset_bottom = 68.0
	_top_left_vb.add_theme_constant_override("separation", 4)
	_top_left_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_left_vb)

	_top_pill = PanelContainer.new()
	_top_pill.name = "UAVStatusPill"
	_top_pill.add_theme_stylebox_override("panel", _style_glass)
	_top_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_top_left_vb.add_child(_top_pill)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 7)
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_pill.add_child(top_hb)

	_ico_callsign = UIIcons.make_icon_rect("uav", 18, Color(0.34, 0.98, 0.76))
	top_hb.add_child(_ico_callsign)

	_lbl_callsign = Label.new()
	_lbl_callsign.add_theme_font_size_override("font_size", 13)
	_lbl_callsign.add_theme_color_override("font_color", Color(0.94, 0.99, 1.0))
	_lbl_callsign.text = "UAV-01 · Trinh Sát Biển"
	_lbl_callsign.clip_text = true
	_lbl_callsign.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_callsign.custom_minimum_size = Vector2(138.0, 18.0)
	_lbl_callsign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(_lbl_callsign)

	top_hb.add_child(UIIcons.make_icon_rect("battery", 16, Color(0.46, 0.98, 0.68)))
	_lbl_bat = Label.new()
	_lbl_bat.add_theme_font_size_override("font_size", 13)
	_lbl_bat.add_theme_color_override("font_color", Color(0.56, 0.98, 0.74))
	_lbl_bat.text = "98%"
	_lbl_bat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(_lbl_bat)

	_status_pill = PanelContainer.new()
	_status_pill.name = "UAVStatusTextPill"
	_status_pill.add_theme_stylebox_override("panel", _style_status_pill)
	_status_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_status_pill.visible = false
	_top_left_vb.add_child(_status_pill)

	_lbl_status = Label.new()
	_lbl_status.name = "LblUAVStatusText"
	_lbl_status.add_theme_font_size_override("font_size", 12)
	_lbl_status.add_theme_color_override("font_color", Color(0.76, 0.96, 0.98))
	_lbl_status.text = ""
	_lbl_status.clip_text = true
	_lbl_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_lbl_status.custom_minimum_size = Vector2(0.0, 16.0)
	_lbl_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_pill.add_child(_lbl_status)

	# 2. Top-Center HeadingTapeControl (296x44)
	_heading_tape = TacticalHUDWidgets.HeadingTapeControl.new()
	_heading_tape.name = "HeadingTape"
	_heading_tape.accent_color = Color(0.34, 0.98, 0.76)
	_heading_tape.anchor_left = 0.5
	_heading_tape.anchor_right = 0.5
	_heading_tape.offset_left = -148.0
	_heading_tape.offset_top = 0.0
	_heading_tape.offset_right = 148.0
	_heading_tape.offset_bottom = 44.0
	_safe_root.add_child(_heading_tape)

	# 3. Top-Right: Chụp Ảnh + Rời Ghế / Thu Hồi (50pt height)
	_top_right_hb = HBoxContainer.new()
	_top_right_hb.name = "TopRightBar"
	_top_right_hb.anchor_left = 1.0
	_top_right_hb.anchor_right = 1.0
	_top_right_hb.offset_left = -260.0
	_top_right_hb.offset_bottom = 52.0
	_top_right_hb.alignment = BoxContainer.ALIGNMENT_END
	_top_right_hb.add_theme_constant_override("separation", 6)
	_top_right_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_top_right_hb)

	_btn_photo = _make_btn("Chụp Ảnh", Vector2(108, 50), _style_gold, Color(1.0, 0.96, 0.70), "photo", Color(1.0, 0.90, 0.44))
	_btn_photo.name = "BtnUAVPhoto"
	_btn_photo.pressed.connect(func() -> void: photo_requested.emit())
	_top_right_hb.add_child(_btn_photo)

	_btn_exit = _make_btn("Rời Ghế", Vector2(110, 50), _style_danger, Color(1.0, 0.94, 0.92), "exit", Color(1.0, 0.80, 0.76))
	_btn_exit.name = "BtnUAVExit"
	_btn_exit.pressed.connect(func() -> void: exit_uav_pressed.emit())
	_top_right_hb.add_child(_btn_exit)

	# 4. Left-Upper Compact Flight Telemetry Readouts (ALT / SPD / DIST, 12px legible)
	_tel_panel = PanelContainer.new()
	_tel_panel.name = "FlightTelemetryBox"
	_tel_panel.anchor_left = 0.0
	_tel_panel.anchor_top = 0.0
	_tel_panel.anchor_right = 0.0
	_tel_panel.anchor_bottom = 0.0
	_tel_panel.offset_left = 0.0
	_tel_panel.offset_top = 74.0
	_tel_panel.offset_right = 152.0
	_tel_panel.offset_bottom = 156.0
	_tel_panel.add_theme_stylebox_override("panel", _style_glass)
	_tel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_tel_panel)

	var tel_vb := VBoxContainer.new()
	tel_vb.add_theme_constant_override("separation", 4)
	tel_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tel_panel.add_child(tel_vb)

	_lbl_alt = Label.new()
	_lbl_alt.add_theme_font_size_override("font_size", 12)
	_lbl_alt.add_theme_color_override("font_color", Color(0.46, 0.98, 0.86))
	_lbl_alt.text = "ALT   65 m"
	_lbl_alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_alt)

	_lbl_spd = Label.new()
	_lbl_spd.add_theme_font_size_override("font_size", 12)
	_lbl_spd.add_theme_color_override("font_color", Color(0.86, 0.96, 1.0))
	_lbl_spd.text = "SPD  78 km/h"
	_lbl_spd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_spd)

	_lbl_dist = Label.new()
	_lbl_dist.add_theme_font_size_override("font_size", 12)
	_lbl_dist.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_lbl_dist.text = "DIST 240 m"
	_lbl_dist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tel_vb.add_child(_lbl_dist)

	# 5. Right-Center Dual Rail: Altitude (+ALT / -ALT) beside Zoom (1x / 2x / 4x), zero overlap!
	_right_rails_hb = HBoxContainer.new()
	_right_rails_hb.name = "RightFlightRails"
	_right_rails_hb.anchor_left = 1.0
	_right_rails_hb.anchor_top = 0.5
	_right_rails_hb.anchor_right = 1.0
	_right_rails_hb.anchor_bottom = 0.5
	_right_rails_hb.offset_left = -156.0
	_right_rails_hb.offset_top = -84.0
	_right_rails_hb.offset_right = 0.0
	_right_rails_hb.offset_bottom = 84.0
	_right_rails_hb.alignment = BoxContainer.ALIGNMENT_END
	_right_rails_hb.add_theme_constant_override("separation", 8)
	_right_rails_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_right_rails_hb)

	_alt_vb = VBoxContainer.new()
	_alt_vb.name = "AltitudeRail"
	_alt_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_alt_vb.add_theme_constant_override("separation", 6)
	_alt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_rails_hb.add_child(_alt_vb)

	_btn_alt_up = _make_btn("+ALT", Vector2(86, 48), _style_btn, Color(0.68, 1.0, 0.90), "arrow_up", Color(0.42, 0.98, 0.82))
	_btn_alt_up.name = "BtnAltUp"
	_btn_alt_up.button_down.connect(_on_alt_up_down)
	_btn_alt_up.button_up.connect(_on_alt_up_up)
	_alt_vb.add_child(_btn_alt_up)

	_btn_alt_down = _make_btn("-ALT", Vector2(86, 48), _style_btn, Color(1.0, 0.92, 0.66), "arrow_down", Color(1.0, 0.84, 0.42))
	_btn_alt_down.name = "BtnAltDown"
	_btn_alt_down.button_down.connect(_on_alt_down_down)
	_btn_alt_down.button_up.connect(_on_alt_down_up)
	_alt_vb.add_child(_btn_alt_down)

	_btn_tag_target = _make_btn("[T] HQ", Vector2(86, 48), _style_gold, Color(1.0, 0.96, 0.72), "radar", Color(1.0, 0.84, 0.30))
	_btn_tag_target.name = "BtnUAVTagTarget"
	_btn_tag_target.add_theme_font_size_override("font_size", 12)
	_btn_tag_target.tooltip_text = "[T] Đánh Dấu & Truyền Mục Tiêu Về Hầm P5 / HQ"
	_btn_tag_target.pressed.connect(_on_tag_target_pressed)
	_alt_vb.add_child(_btn_tag_target)

	_zoom_vb = VBoxContainer.new()
	_zoom_vb.name = "ZoomRail"
	_zoom_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_zoom_vb.add_theme_constant_override("separation", 6)
	_zoom_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_rails_hb.add_child(_zoom_vb)

	for z_def: Array in [["1x", 1.0], ["2x", 2.0], ["4x", 4.0]]:
		var z_lbl: String = str(z_def[0])
		var z_val: float = float(z_def[1])
		var bz := _make_btn(z_lbl, Vector2(58, 48), _style_btn, Color(0.94, 0.99, 1.0), "", Color.WHITE)
		bz.name = "BtnZoom_" + z_lbl
		bz.pressed.connect(func() -> void: _select_zoom(z_val))
		_zoom_vb.add_child(bz)
		_zoom_btns[z_lbl] = bz

	# 6. Bottom-Center Controls: Camera Modes (TPP/EO/IR) + Dynamic Flight Modes (50pt buttons)
	_bot_hb = HBoxContainer.new()
	_bot_hb.name = "BottomUAVControls"
	_bot_hb.anchor_left = 0.5
	_bot_hb.anchor_top = 1.0
	_bot_hb.anchor_right = 0.5
	_bot_hb.anchor_bottom = 1.0
	_bot_hb.offset_left = -390.0
	_bot_hb.offset_top = -56.0
	_bot_hb.offset_right = 390.0
	_bot_hb.offset_bottom = -4.0
	_bot_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_bot_hb.add_theme_constant_override("separation", 8)
	_bot_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_root.add_child(_bot_hb)

	_cam_hb = HBoxContainer.new()
	_cam_hb.name = "CameraModeButtons"
	_cam_hb.add_theme_constant_override("separation", 4)
	_cam_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bot_hb.add_child(_cam_hb)

	for c_def: Array in [
		["tpp", "TPP Theo Đuôi", "drone"],
		["eo", "EO Quang Học", "camera"],
		["ir", "IR Hồng Ngoại", "radar"],
	]:
		var cid: String = str(c_def[0])
		var bc := _make_btn(str(c_def[1]), Vector2(70, 50), _style_btn, Color(0.94, 0.99, 1.0), str(c_def[2]), Color(0.46, 0.96, 0.88))
		bc.name = "BtnCam_" + cid
		bc.pressed.connect(func() -> void: _select_cam_mode(cid))
		_cam_hb.add_child(bc)
		_cam_btns[cid] = bc

	_mode_hb = HBoxContainer.new()
	_mode_hb.name = "FlightModeButtons"
	_mode_hb.add_theme_constant_override("separation", 4)
	_mode_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bot_hb.add_child(_mode_hb)

	_rebuild_flight_mode_buttons("uav")
	_refresh_button_highlights()


func _rebuild_flight_mode_buttons(hud_mode: String) -> void:
	_hud_mode = "drone" if hud_mode.strip_edges().to_lower() == "drone" else "uav"
	if _mode_hb != null:
		for ch in _mode_hb.get_children():
			_mode_hb.remove_child(ch)
			ch.queue_free()
	_mode_btns.clear()

	var mode_defs: Array[Array] = []
	if _hud_mode == "drone":
		mode_defs = [
			["manual", "Tự Lái", "helm"],
			["orbit_player", "Orbit Thủ Trưởng", "compass"],
			["scenic_island", "Toàn Cảnh Đảo", "island"],
			["rth", "RTH Thu Hồi", "home"],
		]
	else:
		mode_defs = [
			["manual", "Tự Lái", "helm"],
			["orbit", "Tuần Tra", "compass"],
			["rth", "Về Đảo", "home"],
		]

	for m_def: Array in mode_defs:
		var mid: String = str(m_def[0])
		var mlbl: String = str(m_def[1])
		var mico: String = str(m_def[2])
		var bm := _make_btn(mlbl, Vector2(72, 50), _style_btn, Color(0.94, 0.99, 1.0), mico, Color(1.0, 0.88, 0.44))
		bm.name = "BtnMode_" + mid
		bm.pressed.connect(func() -> void: _select_flight_mode(mid))
		_mode_hb.add_child(bm)
		_mode_btns[mid] = bm

	if _btn_exit != null:
		_btn_exit.text = "Thu Hồi" if _hud_mode == "drone" else "Rời Ghế"
		UIIcons.apply_button_icon(_btn_exit, "land" if _hud_mode == "drone" else "exit", 18, Color(1.0, 0.80, 0.76))

	if _ico_callsign != null:
		UIIcons.set_icon_rect(_ico_callsign, "drone" if _hud_mode == "drone" else "uav", Color(0.34, 0.98, 0.76))

	if _btn_tag_target != null:
		_btn_tag_target.visible = (_hud_mode == "uav")
	if _reticle != null:
		_reticle.hud_mode = _hud_mode

	_apply_responsive_bottom_labels()
	_hl_dirty = true


func _apply_responsive_bottom_labels() -> void:
	var cam_labels: Dictionary = {
		"tpp": "TPP" if _is_compact_layout else "TPP Theo Đuôi",
		"eo": "EO" if _is_compact_layout else "EO Quang Học",
		"ir": "IR" if _is_compact_layout else "IR Hồng Ngoại",
	}
	var ultra_narrow := (_safe_root != null and get_viewport() != null and (get_viewport().get_visible_rect().size.x - _safe_root.offset_left + _safe_root.offset_right) < 660.0)
	var mode_labels: Dictionary = {
		"manual": "Tự Lái",
		"orbit_player": "Orbit" if _is_compact_layout else "Orbit Thủ Trưởng",
		"scenic_island": "Cảnh" if ultra_narrow else ("Toàn Cảnh" if _is_compact_layout else "Toàn Cảnh Đảo"),
		"rth": "RTH" if (_is_compact_layout and _hud_mode == "drone") else ("RTH Thu Hồi" if _hud_mode == "drone" else "Về Đảo"),
		"orbit": "Tuần Tra",
	}
	var icon_sz := 14 if ultra_narrow else (16 if _is_compact_layout else 18)
	var font_sz := 12 if _is_compact_layout else 13
	var btn_h := 48.0 if _is_compact_layout else 50.0
	for cid: String in _cam_btns.keys():
		var bc := _cam_btns[cid] as Button
		if bc != null:
			bc.text = str(cam_labels.get(cid, cid.to_upper()))
			bc.clip_text = true
			bc.custom_minimum_size = Vector2(54.0 if ultra_narrow else (62.0 if _is_compact_layout else 102.0), btn_h)
			bc.add_theme_font_size_override("font_size", font_sz)
			bc.add_theme_constant_override("icon_max_width", icon_sz)
	for mid: String in _mode_btns.keys():
		var bm := _mode_btns[mid] as Button
		if bm != null:
			if mode_labels.has(mid):
				bm.text = str(mode_labels[mid])
			bm.clip_text = true
			bm.custom_minimum_size = Vector2(58.0 if ultra_narrow else (68.0 if _is_compact_layout else 88.0), btn_h)
			bm.add_theme_font_size_override("font_size", font_sz)
			bm.add_theme_constant_override("icon_max_width", icon_sz)


func _make_btn(lbl: String, min_sz: Vector2, style: StyleBox, col: Color = Color(0.94, 0.99, 1.0), icon_id: String = "", icon_tint: Color = Color.WHITE) -> Button:
	return TacticalHUDWidgets.make_naval_btn(lbl, min_sz, style, _style_pressed, col, icon_id, icon_tint, 13)


func _set_btn_style(btn: Button, style: StyleBox) -> void:
	if btn == null or btn.get_theme_stylebox("normal") == style:
		return
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_stylebox_override("hover", style)


func _on_alt_up_down() -> void:
	_alt_up_held = true
	_refresh_alt_highlights()
	_forward_flight_input(Vector2.ZERO)


func _on_alt_up_up() -> void:
	if _alt_up_touch_id != -1:
		return
	_alt_up_held = false
	_refresh_alt_highlights()
	_forward_flight_input(Vector2.ZERO)


func _on_alt_down_down() -> void:
	_alt_down_held = true
	_refresh_alt_highlights()
	_forward_flight_input(Vector2.ZERO)


func _on_alt_down_up() -> void:
	if _alt_down_touch_id != -1:
		return
	_alt_down_held = false
	_refresh_alt_highlights()
	_forward_flight_input(Vector2.ZERO)


func _on_tag_target_pressed() -> void:
	if GameState != null and (GameState.is_gameplay_input_blocked() or GameState.photo_mode_open):
		return
	if _tag_touch_id != -1 or (Time.get_ticks_msec() - _tag_last_touch_ms) < 450:
		return
	tag_target_requested.emit()


func _refresh_alt_highlights() -> void:
	_set_btn_style(_btn_alt_up, _style_active if _alt_up_held else _style_btn)
	_set_btn_style(_btn_alt_down, _style_gold if _alt_down_held else _style_btn)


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
	if not _hl_dirty and _last_hl_cam == _cur_cam_mode and is_equal_approx(_last_hl_zoom, _cur_zoom) and _last_hl_mode == _cur_flight_mode and _last_hl_alt_up == _alt_up_held and _last_hl_alt_down == _alt_down_held:
		return
	_hl_dirty = false
	_last_hl_cam = _cur_cam_mode
	_last_hl_zoom = _cur_zoom
	_last_hl_mode = _cur_flight_mode
	_last_hl_alt_up = _alt_up_held
	_last_hl_alt_down = _alt_down_held
	for k: String in _cam_btns.keys():
		_set_btn_style(_cam_btns[k] as Button, _style_active if k == _cur_cam_mode else _style_btn)
	var want := "%.0fx" % _cur_zoom
	for k: String in _zoom_btns.keys():
		_set_btn_style(_zoom_btns[k] as Button, _style_active if k == want else _style_btn)
	for k: String in _mode_btns.keys():
		_set_btn_style(_mode_btns[k] as Button, _style_gold if k == _cur_flight_mode else _style_btn)
	_refresh_alt_highlights()


# ==============================================================================
# PUBLIC API (Wave 4 Dual UAV-01 + Personal Commander Flycam)
# ==============================================================================
func show_for_uav(uav_node: Node = null, callsign: String = "UAV-01 · Trinh Sát Biển", hud_mode: String = "uav") -> void:
	_uav_ref = uav_node
	_cur_cam_mode = "tpp"
	_cur_zoom = 1.0
	_cur_flight_mode = "manual"
	_hidden_for_capture = false
	_hud_active = true
	_cancel_active_touches(false)
	_rebuild_flight_mode_buttons(hud_mode)
	if _lbl_callsign != null:
		_lbl_callsign.text = callsign
	if _lbl_status != null:
		_lbl_status.text = ""
	if _status_pill != null:
		_status_pill.visible = false
	visible = true
	_apply_safe_area()
	if _uav_ref != null and is_instance_valid(_uav_ref) and _uav_ref.has_method("get_uav_telemetry_dict"):
		var d: Variant = _uav_ref.call("get_uav_telemetry_dict")
		if d is Dictionary:
			update_telemetry(d as Dictionary)
	_refresh_button_highlights()
	_sync_touch_controls_visibility()
	if _reticle != null:
		if (_c4isr_ref == null or not is_instance_valid(_c4isr_ref)) and get_tree() != null:
			_c4isr_ref = get_tree().get_first_node_in_group("airspace_c4isr_network")
		_reticle.c4isr_net = _c4isr_ref
		_reticle.cam_mode = _cur_cam_mode
		_reticle.zoom_mult = _cur_zoom
		_reticle.queue_redraw()


func hide_hud() -> void:
	_cancel_active_touches(true)
	_uav_ref = null
	_hud_active = false
	_hidden_for_capture = false
	visible = false


func set_hidden_for_capture(hidden: bool) -> void:
	_hidden_for_capture = hidden
	visible = _hud_active and not _hidden_for_capture
	if hidden:
		_cancel_active_touches(true)


func get_hud_mode() -> String:
	return _hud_mode


func update_telemetry(data: Dictionary) -> void:
	if data.is_empty():
		return
	var hdg := float(data.get("heading_deg", 0.0))
	var alt := float(data.get("alt_m", 0.0))
	var spd_kmh := float(data.get("speed_kmh", absf(float(data.get("speed_mps", 0.0))) * GameState.MPS_TO_KMH))
	var dist := float(data.get("dist_m", 0.0))
	var bat := int(round(clampf(float(data.get("battery_pct", 100.0)), 0.0, 100.0)))
	var wpos: Vector3 = data.get("world_pos", Vector3.ZERO) as Vector3 if data.get("world_pos") is Vector3 else Vector3.ZERO
	var status_txt := str(data.get("status_text", "")).strip_edges()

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
		_lbl_spd.text = "SPD %3.0f km/h" % spd_kmh
	if _lbl_dist != null:
		if dist >= 1000.0:
			_lbl_dist.text = "DIST %.2f km" % (dist / 1000.0)
		else:
			_lbl_dist.text = "DIST %3.0f m" % dist
	if _lbl_bat != null:
		_lbl_bat.text = "%d%%" % bat
	if _lbl_status != null and _status_pill != null:
		_lbl_status.text = status_txt
		_status_pill.visible = not status_txt.is_empty()
	if _reticle != null:
		_reticle.cam_mode = _cur_cam_mode
		_reticle.hud_mode = _hud_mode
		_reticle.zoom_mult = _cur_zoom
		_reticle.alt_m = alt
		_reticle.spd_kmh = spd_kmh
		_reticle.pitch_deg = float(data.get("pitch_deg", 0.0))
		_reticle.tag_banner = str(data.get("tag_status", ""))
		_reticle.queue_redraw()
	_refresh_button_highlights()


func _process(delta: float) -> void:
	if not visible or _uav_ref == null or not is_instance_valid(_uav_ref):
		return
	if GameState != null and GameState.is_gameplay_input_blocked():
		if _has_any_active_touch():
			_cancel_active_touches(true)
	if _hud_mode == "uav" and _reticle != null:
		if _c4isr_ref == null or not is_instance_valid(_c4isr_ref):
			_c4isr_lookup_accum += delta
			if _c4isr_lookup_accum >= 1.0 and get_tree() != null:
				_c4isr_lookup_accum = 0.0
				_c4isr_ref = get_tree().get_first_node_in_group("airspace_c4isr_network")
		_reticle.c4isr_net = _c4isr_ref
		_reticle_redraw_accum += delta
		if _reticle_redraw_accum >= 0.05:
			_reticle_redraw_accum = 0.0
			_reticle.queue_redraw()
	_update_timer += delta
	if _update_timer >= 0.10:
		_update_timer = 0.0
		if _uav_ref.has_method("get_uav_telemetry_dict"):
			var d: Variant = _uav_ref.call("get_uav_telemetry_dict")
			if d is Dictionary:
				update_telemetry(d as Dictionary)


# ==============================================================================
# BUILT-IN iPHONE MULTI-TOUCH FLIGHT STICK, +ALT/-ALT RAIL & OPEN-SCREEN LOOK DRAG
# ==============================================================================
func _should_show_virtual_stick() -> bool:
	if not visible or _hidden_for_capture:
		return false
	if GameState != null and GameState.is_gameplay_input_blocked():
		return false
	var pref_show := (GameState != null and GameState.show_virtual_joystick)
	return pref_show or _touch_seen or _stick_touch_id != -1 or _mouse_stick_active


func _sync_touch_controls_visibility() -> void:
	if _touch_overlay != null:
		_touch_overlay.visible = _should_show_virtual_stick() or _mouse_look_active
		_touch_overlay.queue_redraw()


func _has_any_active_touch() -> bool:
	return (
		_stick_touch_id != -1
		or _look_touch_id != -1
		or _alt_up_touch_id != -1
		or _alt_down_touch_id != -1
		or _tag_touch_id != -1
		or _mouse_stick_active
		or _mouse_look_active
		or _alt_up_held
		or _alt_down_held
	)


func _cancel_active_touches(forward_zero: bool = true) -> void:
	if _tag_touch_id != -1:
		_tag_last_touch_ms = Time.get_ticks_msec()
	_stick_touch_id = -1
	_look_touch_id = -1
	_alt_up_touch_id = -1
	_alt_down_touch_id = -1
	_tag_touch_id = -1
	_mouse_stick_active = false
	_mouse_look_active = false
	_alt_up_held = false
	_alt_down_held = false
	_move_xy = Vector2.ZERO
	_vert_input = 0.0
	_stick_origin = _stick_default_center
	_stick_knob = _stick_default_center
	_refresh_alt_highlights()
	if forward_zero:
		_forward_flight_input(Vector2.ZERO)
	_sync_touch_controls_visibility()


func _forward_flight_input(look_delta_px: Vector2 = Vector2.ZERO) -> void:
	_vert_input = (1.0 if _alt_up_held else 0.0) - (1.0 if _alt_down_held else 0.0)
	touch_flight_input.emit(_move_xy, _vert_input, look_delta_px)
	if _uav_ref != null and is_instance_valid(_uav_ref) and _uav_ref.has_method("set_touch_flight_input"):
		_uav_ref.call("set_touch_flight_input", _move_xy, _vert_input, look_delta_px)


func _update_stick_from_pos(pos: Vector2) -> void:
	var offset := pos - _stick_origin
	var clamped := offset.limit_length(_stick_radius)
	_stick_knob = _stick_origin + clamped
	var norm := clamped / maxf(_stick_radius, 1.0)
	if norm.length() < STICK_DEADZONE:
		norm = Vector2.ZERO
	_move_xy = norm
	_forward_flight_input(Vector2.ZERO)
	if _touch_overlay != null:
		_touch_overlay.queue_redraw()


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


func _is_point_over_interactive_ui(pos: Vector2) -> bool:
	if _is_point_over_perf_hud(pos):
		return true
	for ctrl: Control in [_btn_photo, _btn_exit, _btn_alt_up, _btn_alt_down, _btn_tag_target]:
		if ctrl != null and ctrl.is_visible_in_tree() and ctrl.get_global_rect().has_point(pos):
			return true
	for b_v in _zoom_btns.values():
		var b := b_v as Control
		if b != null and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return true
	for b_v in _cam_btns.values():
		var b := b_v as Control
		if b != null and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return true
	for b_v in _mode_btns.values():
		var b := b_v as Control
		if b != null and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			return true
	var vp := get_viewport()
	if vp != null:
		var hovered := vp.gui_get_hovered_control()
		if hovered != null and hovered != _reticle and hovered != _touch_overlay and hovered.is_visible_in_tree() and hovered.get_global_rect().has_point(pos):
			if hovered is BaseButton or hovered is Range or hovered is LineEdit or hovered is TextEdit or hovered.mouse_filter == Control.MOUSE_FILTER_STOP:
				return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or _hidden_for_capture:
		return
	if GameState != null and GameState.is_gameplay_input_blocked():
		if _has_any_active_touch():
			_cancel_active_touches(true)
		return

	# Active virtual mouse flight stick tracking
	if _mouse_stick_active:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_mouse_stick_active = false
				_stick_origin = _stick_default_center
				_stick_knob = _stick_default_center
				_move_xy = Vector2.ZERO
				_forward_flight_input(Vector2.ZERO)
				_sync_touch_controls_visibility()
				return
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != InputEvent.DEVICE_ID_EMULATION:
				if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
					_mouse_stick_active = false
					_stick_origin = _stick_default_center
					_stick_knob = _stick_default_center
					_move_xy = Vector2.ZERO
					_forward_flight_input(Vector2.ZERO)
					_sync_touch_controls_visibility()
				else:
					_update_stick_from_pos(mm.position)
				return

	# Active iPhone-test-mode LMB camera look tracking
	if _mouse_look_active:
		if event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_mouse_look_active = false
				_sync_touch_controls_visibility()
				get_viewport().set_input_as_handled()
				return
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if mm.device != InputEvent.DEVICE_ID_EMULATION:
				if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
					_mouse_look_active = false
					_sync_touch_controls_visibility()
				else:
					_mouse_look_pos = mm.position
					var sens := GameState.touch_sensitivity if GameState != null else 1.0
					_forward_flight_input(mm.relative * sens)
					if _touch_overlay != null:
						_touch_overlay.queue_redraw()
					get_viewport().set_input_as_handled()
				return

	# True multi-touch finger tracking (iOS / touchscreen, skipping mouse-emulated touch!)
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.device == InputEvent.DEVICE_ID_EMULATION:
			return
		_touch_seen = true
		if touch.pressed:
			if _is_point_over_perf_hud(touch.position):
				return
			# Direct multi-touch capture for +ALT / -ALT hold buttons so right thumb climbs while left thumb flies!
			if _btn_alt_up != null and _btn_alt_up.is_visible_in_tree() and _btn_alt_up.get_global_rect().has_point(touch.position) and _alt_up_touch_id == -1:
				_alt_up_touch_id = touch.index
				_alt_up_held = true
				_refresh_alt_highlights()
				_forward_flight_input(Vector2.ZERO)
				get_viewport().set_input_as_handled()
				return
			if _btn_alt_down != null and _btn_alt_down.is_visible_in_tree() and _btn_alt_down.get_global_rect().has_point(touch.position) and _alt_down_touch_id == -1:
				_alt_down_touch_id = touch.index
				_alt_down_held = true
				_refresh_alt_highlights()
				_forward_flight_input(Vector2.ZERO)
				get_viewport().set_input_as_handled()
				return
			# Direct multi-touch tap for [T] HQ target designation so right thumb tags while left thumb flies!
			if not (GameState != null and GameState.photo_mode_open) and _btn_tag_target != null and _btn_tag_target.is_visible_in_tree() and _btn_tag_target.get_global_rect().has_point(touch.position) and _tag_touch_id == -1:
				_tag_touch_id = touch.index
				_tag_last_touch_ms = Time.get_ticks_msec()
				if AudioManager != null and AudioManager.has_method("play_ui_click"):
					AudioManager.call("play_ui_click")
				tag_target_requested.emit()
				get_viewport().set_input_as_handled()
				return
		else:
			if touch.index == _tag_touch_id:
				_tag_touch_id = -1
				_tag_last_touch_ms = Time.get_ticks_msec()
				return
			if touch.index == _alt_up_touch_id:
				_alt_up_touch_id = -1
				_alt_up_held = false
				_refresh_alt_highlights()
				_forward_flight_input(Vector2.ZERO)
				return
			if touch.index == _alt_down_touch_id:
				_alt_down_touch_id = -1
				_alt_down_held = false
				_refresh_alt_highlights()
				_forward_flight_input(Vector2.ZERO)
				return
			if touch.index == _stick_touch_id:
				_stick_touch_id = -1
				_stick_origin = _stick_default_center
				_stick_knob = _stick_default_center
				_move_xy = Vector2.ZERO
				_forward_flight_input(Vector2.ZERO)
				_sync_touch_controls_visibility()
			elif touch.index == _look_touch_id:
				_look_touch_id = -1
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if drag.index == _stick_touch_id:
			_update_stick_from_pos(drag.position)
		elif drag.index == _look_touch_id:
			var sens := GameState.touch_sensitivity if GameState != null else 1.0
			_forward_flight_input(drag.relative * sens)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _hidden_for_capture:
		return
	if GameState != null and GameState.is_gameplay_input_blocked():
		return

	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	var split_x := vp_size.x * 0.45

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _is_point_over_interactive_ui(mb.position):
				return
			var is_iphone_test := (GameState != null and GameState.iphone_test_mode)
			var is_fixed := (GameState == null or GameState.joystick_fixed)
			if is_iphone_test:
				var hit_fixed := is_fixed and _stick_touch_id == -1 and not _mouse_stick_active and mb.position.distance_to(_stick_default_center) <= _stick_radius * 1.45
				var hit_float := (not is_fixed) and mb.position.x < split_x and _stick_touch_id == -1 and not _mouse_stick_active
				if hit_fixed:
					_mouse_stick_active = true
					_stick_origin = _stick_default_center
					_update_stick_from_pos(mb.position)
					_sync_touch_controls_visibility()
					vp.set_input_as_handled()
				elif hit_float:
					_mouse_stick_active = true
					if mb.position.distance_to(_stick_default_center) <= _stick_radius * 1.35:
						_stick_origin = _stick_default_center
						_update_stick_from_pos(mb.position)
					else:
						_stick_origin = _clamp_stick_origin(mb.position, vp_size, split_x)
						_stick_knob = _stick_origin
						_move_xy = Vector2.ZERO
						_forward_flight_input(Vector2.ZERO)
					_sync_touch_controls_visibility()
					vp.set_input_as_handled()
				elif not _mouse_look_active and _look_touch_id == -1:
					_mouse_look_active = true
					_mouse_look_pos = mb.position
					_sync_touch_controls_visibility()
					vp.set_input_as_handled()
			elif _should_show_virtual_stick() and _stick_touch_id == -1 and not _mouse_stick_active:
				if mb.position.distance_to(_stick_default_center) <= _stick_radius * 1.45:
					_mouse_stick_active = true
					_stick_origin = _stick_default_center
					_update_stick_from_pos(mb.position)
					_sync_touch_controls_visibility()
					vp.set_input_as_handled()
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.device == InputEvent.DEVICE_ID_EMULATION or not touch.pressed:
			return
		_touch_seen = true
		if _is_point_over_interactive_ui(touch.position):
			return
		var is_fixed := (GameState == null or GameState.joystick_fixed)
		var hit_fixed := is_fixed and _stick_touch_id == -1 and touch.position.distance_to(_stick_default_center) <= _stick_radius * 1.45
		var hit_float := (not is_fixed) and touch.position.x < split_x and _stick_touch_id == -1
		if hit_fixed:
			_stick_touch_id = touch.index
			_stick_origin = _stick_default_center
			_update_stick_from_pos(touch.position)
			_sync_touch_controls_visibility()
		elif hit_float:
			_stick_touch_id = touch.index
			if touch.position.distance_to(_stick_default_center) <= _stick_radius * 1.35:
				_stick_origin = _stick_default_center
				_update_stick_from_pos(touch.position)
			else:
				_stick_origin = _clamp_stick_origin(touch.position, vp_size, split_x)
				_stick_knob = _stick_origin
				_move_xy = Vector2.ZERO
				_forward_flight_input(Vector2.ZERO)
			_sync_touch_controls_visibility()
		elif _look_touch_id == -1:
			_look_touch_id = touch.index
			_sync_touch_controls_visibility()


func _clamp_stick_origin(raw_pos: Vector2, vp_size: Vector2, split_x: float) -> Vector2:
	var tel_bot := 156.0
	if _safe_root != null and _tel_panel != null:
		tel_bot = _safe_root.offset_top + _tel_panel.offset_bottom
	var min_y := maxf(tel_bot + _stick_radius + 6.0, _stick_radius + 76.0)
	var max_y := vp_size.y - _stick_radius - (62.0 if vp_size.y <= 480.0 else 18.0)
	if max_y < min_y:
		max_y = min_y
	return Vector2(
		clampf(raw_pos.x, _stick_radius + 14.0, maxf(_stick_radius + 14.0, split_x - 20.0)),
		clampf(raw_pos.y, min_y, max_y)
	)


func _draw_virtual_flight_stick() -> void:
	if _touch_overlay == null:
		return
	if _should_show_virtual_stick():
		var active := (_stick_touch_id != -1) or _mouse_stick_active
		var full_push := active and _move_xy.length() > 0.90
		var ring_fill := Color(0.02, 0.11, 0.20, 0.46 if active else 0.28)
		var ring_border := Color(1.0, 0.86, 0.34, 0.94) if full_push else Color(0.32, 0.94, 0.98, 0.92 if active else 0.62)
		var knob_fill := Color(1.0, 0.88, 0.38, 0.94) if full_push else Color(0.34, 0.96, 0.90, 0.92 if active else 0.66)

		_touch_overlay.draw_circle(_stick_origin, _stick_radius, ring_fill)
		_touch_overlay.draw_arc(_stick_origin, _stick_radius, 0.0, TAU, 40, ring_border, 2.4 if active else 2.0, true)
		_touch_overlay.draw_arc(_stick_origin, _stick_radius * 0.88, 0.0, TAU, 32, Color(ring_border.r, ring_border.g, ring_border.b, 0.22), 1.0, true)

		# Crisp cardinal ticks inside flight stick rim
		var tick_col := Color(0.74, 0.96, 1.0, 0.56 if active else 0.34)
		for dir: Vector2 in _stick_cardinals:
			var p0: Vector2 = _stick_origin + dir * (_stick_radius - 10.0)
			var p1: Vector2 = _stick_origin + dir * (_stick_radius - 3.5)
			_touch_overlay.draw_line(p0, p1, tick_col, 2.0, true)

		# Glowing thumb knob + specular center
		var knob_r := _stick_radius * 0.36
		_touch_overlay.draw_circle(_stick_knob, knob_r + 4.0, Color(knob_fill.r, knob_fill.g, knob_fill.b, 0.24 if active else 0.12))
		_touch_overlay.draw_circle(_stick_knob, knob_r, knob_fill)
		_touch_overlay.draw_arc(_stick_knob, knob_r, 0.0, TAU, 24, Color(0.95, 0.99, 1.0, 0.84), 1.4, true)
		_touch_overlay.draw_circle(_stick_knob + Vector2(-knob_r * 0.22, -knob_r * 0.24), knob_r * 0.28, Color(1.0, 1.0, 1.0, 0.34))

	if _mouse_look_active and GameState != null and GameState.iphone_test_mode:
		_touch_overlay.draw_circle(_mouse_look_pos, 22.0, Color(0.28, 0.92, 1.0, 0.14))
		_touch_overlay.draw_arc(_mouse_look_pos, 22.0, 0.0, TAU, 28, Color(0.42, 0.96, 1.0, 0.74), 1.8, true)
		_touch_overlay.draw_circle(_mouse_look_pos, 5.0, Color(0.92, 0.99, 1.0, 0.84))


# ==============================================================================
# RESPONSIVE iPHONE 19.5:9 SAFE-AREA LAYOUT (ZERO OVERLAP 844x390 .. 1560x720)
# ==============================================================================
func _apply_safe_area() -> void:
	var vp := get_viewport()
	if vp == null or _safe_root == null:
		return
	var vp_size := vp.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	var base_pad := 6.0 if vp_size.y < 360.0 else 12.0
	TacticalHUDWidgets.apply_ios_safe_area(_safe_root, vp, base_pad)

	var inset_l := _safe_root.offset_left
	var inset_b := -_safe_root.offset_bottom
	var safe_w := maxf(320.0, vp_size.x - inset_l - (-_safe_root.offset_right))
	var safe_h := maxf(240.0, vp_size.y - _safe_root.offset_top - inset_b)

	_is_compact_layout = (safe_w < 1220.0)
	var ultra_narrow := safe_w < 680.0
	_apply_responsive_bottom_labels()
	_hl_dirty = true

	# Compact top-right Photo + Exit bar on narrow iPhone 1.30x screens so HeadingTape stays cleanly centered!
	var top_h := 48.0 if safe_h < 360.0 else 50.0
	var tr_sep := 4 if ultra_narrow else 6
	var w_photo := 74.0 if ultra_narrow else (94.0 if safe_w < 860.0 else 108.0)
	var w_exit := 82.0 if ultra_narrow else (96.0 if safe_w < 860.0 else 110.0)
	var tr_total_w := w_photo + w_exit + float(tr_sep) + 2.0
	if _top_right_hb != null:
		_top_right_hb.add_theme_constant_override("separation", tr_sep)
		_top_right_hb.offset_left = -tr_total_w
		_top_right_hb.offset_bottom = top_h + 2.0
	if _btn_photo != null:
		_btn_photo.text = "Chụp" if ultra_narrow else "Chụp Ảnh"
		_btn_photo.custom_minimum_size = Vector2(w_photo, top_h)
		_btn_photo.add_theme_font_size_override("font_size", 12 if ultra_narrow else 13)
	if _btn_exit != null:
		_btn_exit.text = ("Thu Hồi" if _hud_mode == "drone" else "Rời") if ultra_narrow else ("Thu Hồi" if _hud_mode == "drone" else "Rời Ghế")
		_btn_exit.custom_minimum_size = Vector2(w_exit, top_h)
		_btn_exit.add_theme_font_size_override("font_size", 12 if ultra_narrow else 13)

	# Heading tape half-width scales down smoothly for 812x375 @ 1.30x so 0px overlap on BOTH left callsign & right bar!
	var tape_hw := 74.0 if safe_w < 660.0 else (96.0 if safe_w < 840.0 else (124.0 if safe_w < 1060.0 else 148.0))
	var tr_left := safe_w - tr_total_w
	var tape_w := minf(tape_hw * 2.0, maxf(tr_left - 144.0, 112.0))
	var tape_l := clampf((safe_w - tape_w) * 0.5, 132.0, maxf(132.0, tr_left - tape_w - 6.0))
	if _heading_tape != null:
		_heading_tape.anchor_left = 0.0
		_heading_tape.anchor_right = 0.0
		_heading_tape.offset_left = tape_l
		_heading_tape.offset_right = tape_l + tape_w
		_heading_tape.offset_top = 0.0
		_heading_tape.offset_bottom = 40.0 if ultra_narrow else (42.0 if safe_w < 1060.0 else 44.0)

	# Clamp top-left status pill & callsign strictly to left of HeadingTape -> 0px overlap at 812x375 @ 1.30x!
	var max_left_w := clampf(tape_l - 8.0, 124.0, 240.0)
	if _top_left_vb != null:
		_top_left_vb.offset_right = max_left_w
	if _lbl_callsign != null:
		_lbl_callsign.add_theme_font_size_override("font_size", 12 if ultra_narrow else 13)
		_lbl_callsign.custom_minimum_size = Vector2(clampf(max_left_w - 86.0, 48.0, 146.0), 18.0)
	if _lbl_status != null:
		_lbl_status.custom_minimum_size = Vector2(maxf(48.0, minf(max_left_w - 16.0, 210.0)), 16.0)

	# Bottom bar width stays strictly inside safe_w and centered
	var bot_hw := minf(safe_w * 0.49, 310.0 if _is_compact_layout else 450.0)
	if _bot_hb != null:
		_bot_hb.add_theme_constant_override("separation", 3 if ultra_narrow else 5)
		_bot_hb.offset_left = -bot_hw
		_bot_hb.offset_right = bot_hw
		_bot_hb.offset_top = -52.0 if ultra_narrow else (-54.0 if _is_compact_layout else -56.0)
		_bot_hb.offset_bottom = -2.0 if ultra_narrow else -4.0

	# Telemetry box clears top-left status pill vertically
	var inset_t := _safe_root.offset_top
	var is_short_vp := safe_h <= 340.0
	var tel_bot := 146.0
	if _tel_panel != null:
		var tel_top := 74.0 if safe_h >= 420.0 else (58.0 if is_short_vp else 64.0)
		var tel_h := 66.0 if is_short_vp else 82.0
		_tel_panel.offset_top = tel_top
		_tel_panel.offset_bottom = tel_top + tel_h
		tel_bot = _tel_panel.offset_bottom
		var tel_fs := 11 if is_short_vp else 12
		for tl: Label in [_lbl_alt, _lbl_spd, _lbl_dist]:
			if tl != null:
				tl.add_theme_font_size_override("font_size", tel_fs)

	# Virtual Flight Stick synced with GameState.joystick_scale & joystick_offset (clears both _tel_panel & bottom bar!)
	var base_stick_r := 42.0 if is_short_vp else (52.0 if safe_h <= 520.0 else 60.0)
	_stick_radius = JoystickCustomizerOverlay.compute_joystick_radius(base_stick_r)
	var tel_bot_vp := inset_t + tel_bot
	var bot_top_vp := vp_size.y - inset_b - 58.0
	if is_short_vp:
		var max_r_short := maxf(34.0, (bot_top_vp - tel_bot_vp - 8.0) * 0.5)
		_stick_radius = minf(_stick_radius, max_r_short)
	var joy_off := GameState.joystick_offset if GameState != null else Vector2(0.12, 0.12)
	_stick_default_center = JoystickCustomizerOverlay.compute_joystick_center(vp_size, inset_l, inset_b, _stick_radius, joy_off)
	var bot_left_x := vp_size.x * 0.5 - bot_hw
	var min_stick_y := tel_bot_vp + _stick_radius + 6.0
	if _stick_default_center.x + _stick_radius > bot_left_x - 8.0:
		var shifted_y := minf(_stick_default_center.y, bot_top_vp - _stick_radius)
		_stick_default_center.y = maxf(min_stick_y, shifted_y) if is_short_vp else shifted_y
	if _stick_default_center.x - _stick_radius < inset_l + 156.0:
		_stick_default_center.y = maxf(min_stick_y, _stick_default_center.y)
	if _stick_touch_id == -1 and not _mouse_stick_active:
		_stick_origin = _stick_default_center
		_stick_knob = _stick_default_center
	elif GameState != null and GameState.joystick_fixed:
		_stick_origin = _stick_default_center
	if _reticle != null:
		var inset_r := -_safe_root.offset_right
		_reticle.safe_left_x = inset_l + 14.0
		_reticle.safe_right_x = vp_size.x - inset_r - 164.0
		_reticle.safe_top_y = inset_t + 56.0
		_reticle.safe_bot_y = vp_size.y - inset_b - 60.0
	_sync_touch_controls_visibility()
